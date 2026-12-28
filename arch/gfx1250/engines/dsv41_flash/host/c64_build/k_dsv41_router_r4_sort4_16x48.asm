; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT
; BF16 router, 16 x 48 tile, tasks sorted in four classes.
; LDS 308240 B, kernarg 96 B, code 57572 B.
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
    dd 0xbfa20e59    ; 00058: s_cbranch_scc1 3673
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
    dd 0xbfa40e4c    ; 0008c: s_cbranch_vccnz 3660
    dd 0x8103c73e    ; 00090: s_add_co_i32 s3, s62, -7
    dd 0xbf8704c9    ; 00094: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_3) | instid1(SALU_CYCLE_1)
    dd 0xbf0ac603    ; 00098: s_cmp_lt_u32 s3, -6
    dd 0x980380c1    ; 0009c: s_cselect_b32 s3, -1, 0
    dd 0xbf04813f    ; 000a0: s_cmp_lt_i32 s63, 1
    dd 0x980480c1    ; 000a4: s_cselect_b32 s4, -1, 0
    dd 0x8c030403    ; 000a8: s_or_b32 s3, s3, s4
    dd 0xbf870009    ; 000ac: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b037e03    ; 000b0: s_and_b32 s3, s3, exec_lo
    dd 0xbfa20e42    ; 000b4: s_cbranch_scc1 3650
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
    dd 0xbfa234d8    ; 00104: s_cbranch_scc1 13528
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
    dd 0xbfa3172b    ; 001f0: s_cbranch_vccz 5931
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
    dd 0xbfa11418    ; 00e40: s_cbranch_scc0 5144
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
    dd 0xbfa42bd5    ; 02510: s_cbranch_vccnz 11221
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
    dd 0xbfa50046    ; 03290: s_cbranch_execz 70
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
    dd 0xcf108103, 0x00020109, 0x1a000002    ; 032f8: v_dual_add_f32 v2, v3, v2 :: v_dual_mov_b32 v26, v9
    dd 0xbf880f9f    ; 03304: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d86200, 0x0300000a    ; 03308: ds_load_b32 v3, v10 offset:25088
    dd 0x06040504    ; 03310: v_add_f32_e32 v2, v4, v2
    dd 0x06040505    ; 03314: v_add_f32_e32 v2, v5, v2
    dd 0xbf870091    ; 03318: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06040506    ; 0331c: v_add_f32_e32 v2, v6, v2
    dd 0x06040507    ; 03320: v_add_f32_e32 v2, v7, v2
    dd 0xbfc60000    ; 03324: s_wait_dscnt 0x0
    dd 0xd6100001, 0x04050103    ; 03328: v_bfe_u32 v1, v3, 0, v1
    dd 0xbf870112    ; 03330: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x060404ff, 0x1e3ce508    ; 03334: v_add_f32_e32 v2, 0x1e3ce508, v2
    dd 0xd71e001b, 0x02010101    ; 0333c: v_bcnt_u32_b32 v27, v1, 0
    dd 0xbf870122    ; 03344: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xd6fc7c01, 0x04220502    ; 03348: v_div_scale_f32 v1, null, v2, v2, v8
    dd 0xd6fc6a03, 0x04220508    ; 03350: v_div_scale_f32 v3, vcc_lo, v8, v2, v8
    dd 0x7e085501    ; 03358: v_rcp_f32_e32 v4, v1
    dd 0x7e000000    ; 0335c: v_nop
    dd 0xbf870095    ; 03360: s_delay_alu instid0(TRANS32_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6130005, 0x23ca0901    ; 03364: v_fma_f32 v5, -v1, v4, 1.0
    dd 0x56080905    ; 0336c: v_fmac_f32_e32 v4, v5, v4
    dd 0xbf870091    ; 03370: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x100a0903    ; 03374: v_mul_f32_e32 v5, v3, v4
    dd 0xd6130006, 0x240e0b01    ; 03378: v_fma_f32 v6, -v1, v5, v3
    dd 0xbf870091    ; 03380: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x560a0906    ; 03384: v_fmac_f32_e32 v5, v6, v4
    dd 0xd6130001, 0x240e0b01    ; 03388: v_fma_f32 v1, -v1, v5, v3
    dd 0xbf870091    ; 03390: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6370001, 0x04160901    ; 03394: v_div_fmas_f32 v1, v1, v4, v5
    dd 0xd6270001, 0x04220501    ; 0339c: v_div_fixup_f32 v1, v1, v2, v8
    dd 0xbf870001    ; 033a4: s_delay_alu instid0(VALU_DEP_1)
    dd 0x103c0247    ; 033a8: v_mul_f32_e32 v30, s71, v1
    dd 0x8c7e037e    ; 033ac: s_or_b32 exec_lo, exec_lo, s3
    dd 0xbfc10000    ; 033b0: s_wait_storecnt 0x0
    dd 0xbe804ec1    ; 033b4: s_barrier_signal -1
    dd 0x7e060500    ; 033b8: v_readfirstlane_b32 s3, v0
    dd 0xbf089f03    ; 033bc: s_cmp_gt_u32 s3, 31
    dd 0xbf94ffff    ; 033c0: s_barrier_wait 0xffff
    dd 0xbfa209ec    ; 033c4: s_cbranch_scc1 2540
    dd 0xbf08903c    ; 033c8: s_cmp_gt_u32 s60, 16
    dd 0x980380c1    ; 033cc: s_cselect_b32 s3, -1, 0
    dd 0xbf870499    ; 033d0: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8b040300    ; 033d4: s_and_b32 s4, s0, s3
    dd 0x8d04c104    ; 033d8: s_xor_b32 s4, s4, -1
    dd 0xbf870499    ; 033dc: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0xbe852004    ; 033e0: s_and_saveexec_b32 s5, s4
    dd 0x8d04057e    ; 033e4: s_xor_b32 s4, exec_lo, s5
    dd 0xbfa6018c    ; 033e8: s_cbranch_execnz 396
    dd 0xbe843004    ; 033ec: s_and_not1_saveexec_b32 s4, s4
    dd 0xbfa60191    ; 033f0: s_cbranch_execnz 401
    dd 0x8c7e047e    ; 033f4: s_or_b32 exec_lo, exec_lo, s4
    dd 0xbf88ff83    ; 033f8: s_wait_alu depctr_vm_vsrc(0)
    dd 0x160200ff, 0x00000060    ; 033fc: v_mul_u32_u24_e32 v1, 0x60, v0
    dd 0xbf08ff3c, 0x00000180    ; 03404: s_cmp_gt_u32 s60, 0x180
    dd 0xbfa201bb    ; 0340c: s_cbranch_scc1 443
    dd 0xbf870001    ; 03410: s_delay_alu instid0(VALU_DEP_1)
    dd 0xca220080, 0x07060282    ; 03414: v_dual_mov_b32 v7, 0 :: v_dual_lshlrev_b32 v6, 2, v1
    dd 0xbf08ff3c, 0x000000c0    ; 0341c: s_cmp_gt_u32 s60, 0xc0
    dd 0xbf880f9f    ; 03424: s_wait_alu depctr_va_vdst(0)
    dd 0xee05c032, 0x00000002, 0x00002006    ; 03428: global_load_b128 v[2:5], v6, s[50:51] offset:32
    dd 0xbfc50000    ; 03434: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 03438: s_wait_alu depctr_vm_vsrc(0)
    dd 0x500c0c32    ; 0343c: v_add_nc_u64_e32 v[6:7], s[50:51], v[6:7]
    dd 0xbfa2046e    ; 03440: s_cbranch_scc1 1134
    dd 0xbf880f9f    ; 03444: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850007    ; 03448: s_clause 0x7
    dd 0xee05c07c, 0x00000008, 0x0000a006    ; 0344c: global_load_b128 v[8:11], v[6:7], off offset:160
    dd 0xee05c07c, 0x0000000c, 0x00008006    ; 03458: global_load_b128 v[12:15], v[6:7], off offset:128
    dd 0xee05c07c, 0x00000010, 0x00009006    ; 03464: global_load_b128 v[16:19], v[6:7], off offset:144
    dd 0xee05c07c, 0x00000014, 0x00012006    ; 03470: global_load_b128 v[20:23], v[6:7], off offset:288
    dd 0xee05c07c, 0x00000020, 0x00010006    ; 0347c: global_load_b128 v[32:35], v[6:7], off offset:256
    dd 0xee05c07c, 0x00000024, 0x00011006    ; 03488: global_load_b128 v[36:39], v[6:7], off offset:272
    dd 0xee05c07c, 0x00000028, 0x00000006    ; 03494: global_load_b128 v[40:43], v[6:7], off
    dd 0xee05c07c, 0x0000002c, 0x00001006    ; 034a0: global_load_b128 v[44:47], v[6:7], off offset:16
    dd 0xbf028744    ; 034ac: s_cmp_gt_i32 s68, 7
    dd 0x986a80c1    ; 034b0: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf028644    ; 034b4: s_cmp_gt_i32 s68, 6
    dd 0x980480c1    ; 034b8: s_cselect_b32 s4, -1, 0
    dd 0xbf028544    ; 034bc: s_cmp_gt_i32 s68, 5
    dd 0x980580c1    ; 034c0: s_cselect_b32 s5, -1, 0
    dd 0xbf028444    ; 034c4: s_cmp_gt_i32 s68, 4
    dd 0x980680c1    ; 034c8: s_cselect_b32 s6, -1, 0
    dd 0xbf028344    ; 034cc: s_cmp_gt_i32 s68, 3
    dd 0x980780c1    ; 034d0: s_cselect_b32 s7, -1, 0
    dd 0xbf028244    ; 034d4: s_cmp_gt_i32 s68, 2
    dd 0x980880c1    ; 034d8: s_cselect_b32 s8, -1, 0
    dd 0xbf028144    ; 034dc: s_cmp_gt_i32 s68, 1
    dd 0x980980c1    ; 034e0: s_cselect_b32 s9, -1, 0
    dd 0xbf028044    ; 034e4: s_cmp_gt_i32 s68, 0
    dd 0x980a80c1    ; 034e8: s_cselect_b32 s10, -1, 0
    dd 0xbf08ff3c, 0x00000070    ; 034ec: s_cmp_gt_u32 s60, 0x70
    dd 0x980b80c1    ; 034f4: s_cselect_b32 s11, -1, 0
    dd 0xbf08ff3c, 0x00000060    ; 034f8: s_cmp_gt_u32 s60, 0x60
    dd 0x980c80c1    ; 03500: s_cselect_b32 s12, -1, 0
    dd 0xbf08ff3c, 0x00000050    ; 03504: s_cmp_gt_u32 s60, 0x50
    dd 0x980d80c1    ; 0350c: s_cselect_b32 s13, -1, 0
    dd 0xbf08c03c    ; 03510: s_cmp_gt_u32 s60, 64
    dd 0x980e80c1    ; 03514: s_cselect_b32 s14, -1, 0
    dd 0xbf08b03c    ; 03518: s_cmp_gt_u32 s60, 48
    dd 0x980f80c1    ; 0351c: s_cselect_b32 s15, -1, 0
    dd 0xbf08a03c    ; 03520: s_cmp_gt_u32 s60, 32
    dd 0x981080c1    ; 03524: s_cselect_b32 s16, -1, 0
    dd 0xbf028b44    ; 03528: s_cmp_gt_i32 s68, 11
    dd 0x981180c1    ; 0352c: s_cselect_b32 s17, -1, 0
    dd 0xbf028a44    ; 03530: s_cmp_gt_i32 s68, 10
    dd 0xbfc00008    ; 03534: s_wait_loadcnt 0x8
    dd 0xd5010001, 0x00460a80    ; 03538: v_cndmask_b32_e64 v1, 0, v5, s17
    dd 0x981280c1    ; 03540: s_cselect_b32 s18, -1, 0
    dd 0xbf028944    ; 03544: s_cmp_gt_i32 s68, 9
    dd 0xbfc50000    ; 03548: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 0354c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd5010006, 0x004a0880    ; 03550: v_cndmask_b32_e64 v6, 0, v4, s18
    dd 0x981380c1    ; 03558: s_cselect_b32 s19, -1, 0
    dd 0xbf028844    ; 0355c: s_cmp_gt_i32 s68, 8
    dd 0xd5010007, 0x004e0680    ; 03560: v_cndmask_b32_e64 v7, 0, v3, s19
    dd 0x981480c1    ; 03568: s_cselect_b32 s20, -1, 0
    dd 0xbf068c4a    ; 0356c: s_cmp_eq_u32 s74, 12
    dd 0xd5010018, 0x00520480    ; 03570: v_cndmask_b32_e64 v24, 0, v2, s20
    dd 0x981580c1    ; 03578: s_cselect_b32 s21, -1, 0
    dd 0xbf08ff3c, 0x000000a0    ; 0357c: s_cmp_gt_u32 s60, 0xa0
    dd 0xd5010005, 0x00560a80    ; 03584: v_cndmask_b32_e64 v5, 0, v5, s21
    dd 0x981680c1    ; 0358c: s_cselect_b32 s22, -1, 0
    dd 0x4a0e3107    ; 03590: v_add_nc_u32_e32 v7, v7, v24
    dd 0xd5010004, 0x005a0880    ; 03594: v_cndmask_b32_e64 v4, 0, v4, s22
    dd 0xbf08ff3c, 0x00000090    ; 0359c: s_cmp_gt_u32 s60, 0x90
    dd 0x981780c1    ; 035a4: s_cselect_b32 s23, -1, 0
    dd 0xbf8704d2    ; 035a8: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_4) | instid1(SALU_CYCLE_1)
    dd 0xd6550001, 0x04060d07    ; 035ac: v_add3_u32 v1, v7, v6, v1
    dd 0xd5010003, 0x005e0680    ; 035b4: v_cndmask_b32_e64 v3, 0, v3, s23
    dd 0xbf08ff3c, 0x00000080    ; 035bc: s_cmp_gt_u32 s60, 0x80
    dd 0x981880c1    ; 035c4: s_cselect_b32 s24, -1, 0
    dd 0xbe9900ff, 0x00ff00ff    ; 035c8: s_mov_b32 s25, 0xff00ff
    dd 0xcf252080, 0x18020019, 0x06400102    ; 035d0: v_dual_cndmask_b32 v2, 0, v2, s24 :: v_dual_bitop2_b32 v6, s25, v1 bitop3:0x40
    dd 0xbf870091    ; 035dc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf550088, 0x00010103, 0x02000201    ; 035e0: v_dual_lshrrev_b32 v1, 8, v1 :: v_dual_add_nc_u32 v2, v3, v2
    dd 0x360602ff, 0x00ff00ff    ; 035ec: v_and_b32_e32 v3, 0xff00ff, v1
    dd 0xbf870092    ; 035f4: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6550001, 0x04160902    ; 035f8: v_add3_u32 v1, v2, v4, v5
    dd 0x360402ff, 0x00ff00ff    ; 03600: v_and_b32_e32 v2, 0xff00ff, v1
    dd 0x32020288    ; 03608: v_lshrrev_b32_e32 v1, 8, v1
    dd 0xbe9900ff, 0x00ff00ff    ; 0360c: s_mov_b32 s25, 0xff00ff
    dd 0xbfc00007    ; 03614: s_wait_loadcnt 0x7
    dd 0xbf870001    ; 03618: s_delay_alu instid0(VALU_DEP_1)
    dd 0xcf252080, 0x110b0019, 0x04400101    ; 0361c: v_dual_cndmask_b32 v1, 0, v11, s17 :: v_dual_bitop2_b32 v4, s25, v1 bitop3:0x40
    dd 0xbfc00006    ; 03628: s_wait_loadcnt 0x6
    dd 0xd5010005, 0x001e1e80    ; 0362c: v_cndmask_b32_e64 v5, 0, v15, s7
    dd 0xbfc00005    ; 03634: s_wait_loadcnt 0x5
    dd 0xcf249080, 0x6a130080, 0x18041207    ; 03638: v_dual_cndmask_b32 v7, 0, v19, vcc_lo :: v_dual_cndmask_b32 v24, 0, v18, s4
    dd 0xcf249080, 0x05110080, 0x1c061019    ; 03644: v_dual_cndmask_b32 v25, 0, v17, s5 :: v_dual_cndmask_b32 v28, 0, v16, s6
    dd 0xbfc00001    ; 03650: s_wait_loadcnt 0x1
    dd 0xd501001d, 0x001e5680    ; 03654: v_cndmask_b32_e64 v29, 0, v43, s7
    dd 0xbfc00000    ; 0365c: s_wait_loadcnt 0x0
    dd 0xcf249080, 0x6a2f0080, 0x30042e1f    ; 03660: v_dual_cndmask_b32 v31, 0, v47, vcc_lo :: v_dual_cndmask_b32 v48, 0, v46, s4
    dd 0xcf249080, 0x052d0080, 0x32062c31    ; 0366c: v_dual_cndmask_b32 v49, 0, v45, s5 :: v_dual_cndmask_b32 v50, 0, v44, s6
    dd 0xcf249080, 0x082a0080, 0x34092933    ; 03678: v_dual_cndmask_b32 v51, 0, v42, s8 :: v_dual_cndmask_b32 v52, 0, v41, s9
    dd 0xcf249080, 0x0a280080, 0x2f0b2f35    ; 03684: v_dual_cndmask_b32 v53, 0, v40, s10 :: v_dual_cndmask_b32 v47, 0, v47, s11
    dd 0xcf249080, 0x0c2e0080, 0x2d0d2d2e    ; 03690: v_dual_cndmask_b32 v46, 0, v46, s12 :: v_dual_cndmask_b32 v45, 0, v45, s13
    dd 0xcf249080, 0x0e2c0080, 0x2b0f2b2c    ; 0369c: v_dual_cndmask_b32 v44, 0, v44, s14 :: v_dual_cndmask_b32 v43, 0, v43, s15
    dd 0xcf249080, 0x102a0080, 0x2903292a    ; 036a8: v_dual_cndmask_b32 v42, 0, v42, s16 :: v_dual_cndmask_b32 v41, 0, v41, s3
    dd 0xcf249080, 0x080e0080, 0x37090d36    ; 036b4: v_dual_cndmask_b32 v54, 0, v14, s8 :: v_dual_cndmask_b32 v55, 0, v13, s9
    dd 0xcf249080, 0x0a0c0080, 0x130b1338    ; 036c0: v_dual_cndmask_b32 v56, 0, v12, s10 :: v_dual_cndmask_b32 v19, 0, v19, s11
    dd 0xcf249080, 0x0c120080, 0x110d1112    ; 036cc: v_dual_cndmask_b32 v18, 0, v18, s12 :: v_dual_cndmask_b32 v17, 0, v17, s13
    dd 0xcf249080, 0x0e100080, 0x0f0f0f10    ; 036d8: v_dual_cndmask_b32 v16, 0, v16, s14 :: v_dual_cndmask_b32 v15, 0, v15, s15
    dd 0xcf249080, 0x100e0080, 0x0d030d0e    ; 036e4: v_dual_cndmask_b32 v14, 0, v14, s16 :: v_dual_cndmask_b32 v13, 0, v13, s3
    dd 0xcf249080, 0x120a0080, 0x3a130939    ; 036f0: v_dual_cndmask_b32 v57, 0, v10, s18 :: v_dual_cndmask_b32 v58, 0, v9, s19
    dd 0xcf249080, 0x14080080, 0x0b150b3b    ; 036fc: v_dual_cndmask_b32 v59, 0, v8, s20 :: v_dual_cndmask_b32 v11, 0, v11, s21
    dd 0xcf249080, 0x160a0080, 0x0917090a    ; 03708: v_dual_cndmask_b32 v10, 0, v10, s22 :: v_dual_cndmask_b32 v9, 0, v9, s23
    dd 0xcf249080, 0x18080080, 0x3c6a2708    ; 03714: v_dual_cndmask_b32 v8, 0, v8, s24 :: v_dual_cndmask_b32 v60, 0, v39, vcc_lo
    dd 0xcf249080, 0x04260080, 0x3e05253d    ; 03720: v_dual_cndmask_b32 v61, 0, v38, s4 :: v_dual_cndmask_b32 v62, 0, v37, s5
    dd 0xcf249080, 0x06240080, 0x4007233f    ; 0372c: v_dual_cndmask_b32 v63, 0, v36, s6 :: v_dual_cndmask_b32 v64, 0, v35, s7
    dd 0xcf249080, 0x08220080, 0x42092141    ; 03738: v_dual_cndmask_b32 v65, 0, v34, s8 :: v_dual_cndmask_b32 v66, 0, v33, s9
    dd 0xcf249080, 0x0a200080, 0x270b2743    ; 03744: v_dual_cndmask_b32 v67, 0, v32, s10 :: v_dual_cndmask_b32 v39, 0, v39, s11
    dd 0xcf249080, 0x0c260080, 0x250d2526    ; 03750: v_dual_cndmask_b32 v38, 0, v38, s12 :: v_dual_cndmask_b32 v37, 0, v37, s13
    dd 0xcf249080, 0x0e240080, 0x230f2324    ; 0375c: v_dual_cndmask_b32 v36, 0, v36, s14 :: v_dual_cndmask_b32 v35, 0, v35, s15
    dd 0xcf249080, 0x10220080, 0x21032122    ; 03768: v_dual_cndmask_b32 v34, 0, v34, s16 :: v_dual_cndmask_b32 v33, 0, v33, s3
    dd 0xcf249080, 0x11170080, 0x45121644    ; 03774: v_dual_cndmask_b32 v68, 0, v23, s17 :: v_dual_cndmask_b32 v69, 0, v22, s18
    dd 0xcf249080, 0x13150080, 0x47141446    ; 03780: v_dual_cndmask_b32 v70, 0, v21, s19 :: v_dual_cndmask_b32 v71, 0, v20, s20
    dd 0xcf249080, 0x15170080, 0x16161617    ; 0378c: v_dual_cndmask_b32 v23, 0, v23, s21 :: v_dual_cndmask_b32 v22, 0, v22, s22
    dd 0xcf249080, 0x17150080, 0x14181415    ; 03798: v_dual_cndmask_b32 v21, 0, v21, s23 :: v_dual_cndmask_b32 v20, 0, v20, s24
    dd 0x4a626531    ; 037a4: v_add_nc_u32_e32 v49, v49, v50
    dd 0x4a58592d    ; 037a8: v_add_nc_u32_e32 v44, v45, v44
    dd 0x4a5a7137    ; 037ac: v_add_nc_u32_e32 v45, v55, v56
    dd 0xcf41010d, 0x000c013a, 0x0d003b0c    ; 037b0: v_dual_add_nc_u32 v12, v13, v12 :: v_dual_add_nc_u32 v13, v58, v59
    dd 0xcf410109, 0x00080142, 0x09004308    ; 037bc: v_dual_add_nc_u32 v8, v9, v8 :: v_dual_add_nc_u32 v9, v66, v67
    dd 0xcf410121, 0x00200146, 0x21004720    ; 037c8: v_dual_add_nc_u32 v32, v33, v32 :: v_dual_add_nc_u32 v33, v70, v71
    dd 0x4a282915    ; 037d4: v_add_nc_u32_e32 v20, v21, v20
    dd 0xd6550015, 0x047e6131    ; 037d8: v_add3_u32 v21, v49, v48, v31
    dd 0xd655001f, 0x04be5d2c    ; 037e0: v_add3_u32 v31, v44, v46, v47
    dd 0xd6550005, 0x04166d2d    ; 037e8: v_add3_u32 v5, v45, v54, v5
    dd 0xd655000c, 0x043e1d0c    ; 037f0: v_add3_u32 v12, v12, v14, v15
    dd 0xd655000d, 0x0406730d    ; 037f8: v_add3_u32 v13, v13, v57, v1
    dd 0xd6550008, 0x042e1508    ; 03800: v_add3_u32 v8, v8, v10, v11
    dd 0xd6550009, 0x05028309    ; 03808: v_add3_u32 v9, v9, v65, v64
    dd 0xd655000a, 0x048e4520    ; 03810: v_add3_u32 v10, v32, v34, v35
    dd 0xd6550001, 0x05128b21    ; 03818: v_add3_u32 v1, v33, v69, v68
    dd 0xd655002d, 0x045e2d14    ; 03820: v_add3_u32 v45, v20, v22, v23
    dd 0xd655000b, 0x04d26b15    ; 03828: v_add3_u32 v11, v21, v53, v52
    dd 0xd655000e, 0x04a6511f    ; 03830: v_add3_u32 v14, v31, v40, v41
    dd 0xd6550005, 0x04663905    ; 03838: v_add3_u32 v5, v5, v28, v25
    dd 0xd655000c, 0x0446210c    ; 03840: v_add3_u32 v12, v12, v16, v17
    dd 0x361e10ff, 0x00ff00ff    ; 03848: v_and_b32_e32 v15, 0xff00ff, v8
    dd 0xbe8300ff, 0x00ff00ff    ; 03850: s_mov_b32 s3, 0xff00ff
    dd 0xbf870009    ; 03858: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf552088, 0x00080003, 0x10400d08    ; 0385c: v_dual_lshrrev_b32 v8, 8, v8 :: v_dual_bitop2_b32 v16, s3, v13 bitop3:0x40
    dd 0x321a1a88    ; 03868: v_lshrrev_b32_e32 v13, 8, v13
    dd 0xd6550009, 0x04fa7f09    ; 0386c: v_add3_u32 v9, v9, v63, v62
    dd 0xd655000a, 0x0496490a    ; 03874: v_add3_u32 v10, v10, v36, v37
    dd 0xd655000b, 0x0476670b    ; 0387c: v_add3_u32 v11, v11, v51, v29
    dd 0xd655000e, 0x04ae550e    ; 03884: v_add3_u32 v14, v14, v42, v43
    dd 0xd6550005, 0x041e3105    ; 0388c: v_add3_u32 v5, v5, v24, v7
    dd 0xd6550007, 0x044e250c    ; 03894: v_add3_u32 v7, v12, v18, v19
    dd 0x361010ff, 0x00ff00ff    ; 0389c: v_and_b32_e32 v8, 0xff00ff, v8
    dd 0x36181aff, 0x00ff00ff    ; 038a4: v_and_b32_e32 v12, 0xff00ff, v13
    dd 0xd6550009, 0x04f27b09    ; 038ac: v_add3_u32 v9, v9, v61, v60
    dd 0xd655000a, 0x049e4d0a    ; 038b4: v_add3_u32 v10, v10, v38, v39
    dd 0x361a1cff, 0x00ff00ff    ; 038bc: v_and_b32_e32 v13, 0xff00ff, v14
    dd 0xbe8300ff, 0x00ff00ff    ; 038c4: s_mov_b32 s3, 0xff00ff
    dd 0xbf8704c9    ; 038cc: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_3) | instid1(SALU_CYCLE_1)
    dd 0xcf552088, 0x000e0003, 0x11400b0e    ; 038d0: v_dual_lshrrev_b32 v14, 8, v14 :: v_dual_bitop2_b32 v17, s3, v11 bitop3:0x40
    dd 0x32161688    ; 038dc: v_lshrrev_b32_e32 v11, 8, v11
    dd 0x36240eff, 0x00ff00ff    ; 038e0: v_and_b32_e32 v18, 0xff00ff, v7
    dd 0xbe8300ff, 0x00ff00ff    ; 038e8: s_mov_b32 s3, 0xff00ff
    dd 0xcf552088, 0x00070003, 0x13400507    ; 038f0: v_dual_lshrrev_b32 v7, 8, v7 :: v_dual_bitop2_b32 v19, s3, v5 bitop3:0x40
    dd 0xbe8300ff, 0x00ff00ff    ; 038fc: s_mov_b32 s3, 0xff00ff
    dd 0xbf8704a9    ; 03904: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf552088, 0x00050003, 0x2f400a05    ; 03908: v_dual_lshrrev_b32 v5, 8, v5 :: v_dual_bitop2_b32 v47, s3, v10 bitop3:0x40
    dd 0xbe8300ff, 0x00ff00ff    ; 03914: s_mov_b32 s3, 0xff00ff
    dd 0xcf552088, 0x000a0003, 0x2040090a    ; 0391c: v_dual_lshrrev_b32 v10, 8, v10 :: v_dual_bitop2_b32 v32, s3, v9 bitop3:0x40
    dd 0xbe8300ff, 0x00ff00ff    ; 03928: s_mov_b32 s3, 0xff00ff
    dd 0xbf8704a9    ; 03930: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf552088, 0x00090003, 0x0e400e09    ; 03934: v_dual_lshrrev_b32 v9, 8, v9 :: v_dual_bitop2_b32 v14, s3, v14 bitop3:0x40
    dd 0xbe8300ff, 0x00ff00ff    ; 03940: s_mov_b32 s3, 0xff00ff
    dd 0xcf41210d, 0x00020003, 0x0b400b1c    ; 03948: v_dual_add_nc_u32 v28, v13, v2 :: v_dual_bitop2_b32 v11, s3, v11 bitop3:0x40
    dd 0xbe8300ff, 0x00ff00ff    ; 03954: s_mov_b32 s3, 0xff00ff
    dd 0xbf8704a9    ; 0395c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf412111, 0x00060003, 0x0240071f    ; 03960: v_dual_add_nc_u32 v31, v17, v6 :: v_dual_bitop2_b32 v2, s3, v7 bitop3:0x40
    dd 0xbe8300ff, 0x00ff00ff    ; 0396c: s_mov_b32 s3, 0xff00ff
    dd 0xcf412112, 0x000f0003, 0x0540051d    ; 03974: v_dual_add_nc_u32 v29, v18, v15 :: v_dual_bitop2_b32 v5, s3, v5 bitop3:0x40
    dd 0xbe8300ff, 0x00ff00ff    ; 03980: s_mov_b32 s3, 0xff00ff
    dd 0xbf8704a9    ; 03988: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf412113, 0x00100003, 0x2e400a21    ; 0398c: v_dual_add_nc_u32 v33, v19, v16 :: v_dual_bitop2_b32 v46, s3, v10 bitop3:0x40
    dd 0xbe8300ff, 0x00ff00ff    ; 03998: s_mov_b32 s3, 0xff00ff
    dd 0xcf41210e, 0x00040003, 0x24400923    ; 039a0: v_dual_add_nc_u32 v35, v14, v4 :: v_dual_bitop2_b32 v36, s3, v9 bitop3:0x40
    dd 0xcf41010b, 0x00030102, 0x25000827    ; 039ac: v_dual_add_nc_u32 v39, v11, v3 :: v_dual_add_nc_u32 v37, v2, v8
    dd 0x4a501905    ; 039b8: v_add_nc_u32_e32 v40, v5, v12
    dd 0xbfa0053a    ; 039bc: s_branch 1338
    dd 0x8b008f72    ; 039c0: s_and_b32 s0, ttmp6, 15
    dd 0x9301ff72, 0x0004000c    ; 039c4: s_bfe_u32 s1, ttmp6, 0x4000c
    dd 0xbf870499    ; 039cc: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x81018101    ; 039d0: s_add_co_i32 s1, s1, 1
    dd 0x96010175    ; 039d4: s_mul_i32 s1, ttmp9, s1
    dd 0xbf8704b9    ; 039d8: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0x81000100    ; 039dc: s_add_co_i32 s0, s0, s1
    dd 0xbf068002    ; 039e0: s_cmp_eq_u32 s2, 0
    dd 0x98000075    ; 039e4: s_cselect_b32 s0, ttmp9, s0
    dd 0x38000000    ; 039e8: v_or_b32_e32 v0, s0, v0
    dd 0xbe80007e    ; 039ec: s_mov_b32 s0, exec_lo
    dd 0xbf870001    ; 039f0: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d940080    ; 039f4: v_cmpx_eq_u32_e32 0, v0
    dd 0xbfa5269b    ; 039f8: s_cbranch_execz 9883
    dd 0xca100080, 0x000000c1    ; 039fc: v_dual_mov_b32 v0, 0 :: v_dual_mov_b32 v1, -1
    dd 0xbf880f9f    ; 03a04: s_wait_alu depctr_va_vdst(0)
    dd 0xee068040, 0x00800000, 0x00000000    ; 03a08: global_store_b32 v0, v1, s[64:65]
    dd 0xbfb60003    ; 03a14: s_sendmsg sendmsg(MSG_DEALLOC_VGPRS)
    dd 0xbfb00000    ; 03a18: s_endpgm
    dd 0xbfc10000    ; 03a1c: s_wait_storecnt 0x0
    dd 0xee0ac07c, 0x00040000, 0x00000000    ; 03a20: global_inv scope:SCOPE_SE
    dd 0xbfc00000    ; 03a2c: s_wait_loadcnt 0x0
    dd 0xbe843004    ; 03a30: s_and_not1_saveexec_b32 s4, s4
    dd 0xbfa5fe6f    ; 03a34: s_cbranch_execz 65135
    dd 0xbf88ff83    ; 03a38: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e020280    ; 03a3c: v_mov_b32_e32 v1, 0
    dd 0x8705c14a    ; 03a40: s_lshl1_add_u32 s5, s74, -1
    dd 0x8106c14a    ; 03a44: s_add_co_i32 s6, s74, -1
    dd 0x7e040205    ; 03a48: v_mov_b32_e32 v2, s5
    dd 0xbf880f9f    ; 03a4c: s_wait_alu depctr_va_vdst(0)
    dd 0xee0fc034, 0x01180002, 0x00000001    ; 03a50: global_atomic_inc_u32 v2, v1, v2, s[52:53] th:TH_ATOMIC_RETURN scope:SCOPE_DEV
    dd 0xbfc00000    ; 03a5c: s_wait_loadcnt 0x0
    dd 0x7c9a0406    ; 03a60: v_cmp_ne_u32_e32 vcc_lo, s6, v2
    dd 0xbfc50000    ; 03a64: s_wait_xcnt 0x0
    dd 0xbe86206a    ; 03a68: s_and_saveexec_b32 s6, vcc_lo
    dd 0xbfa50010    ; 03a6c: s_cbranch_execz 16
    dd 0xbf880f83    ; 03a70: s_wait_alu depctr_va_vdst(0) depctr_vm_vsrc(0)
    dd 0xee050034, 0x00080002, 0x00000001    ; 03a74: global_load_b32 v2, v1, s[52:53] scope:SCOPE_DEV
    dd 0xbfc00000    ; 03a80: s_wait_loadcnt 0x0
    dd 0x7c96044a    ; 03a84: v_cmp_le_u32_e32 vcc_lo, s74, v2
    dd 0xbfa40009    ; 03a88: s_cbranch_vccnz 9
    dd 0x7e040280    ; 03a8c: v_mov_b32_e32 v2, 0
    dd 0xbf830000    ; 03a90: s_sleep 0
    dd 0xbf880f9f    ; 03a94: s_wait_alu depctr_va_vdst(0)
    dd 0xee050034, 0x00080003, 0x00000002    ; 03a98: global_load_b32 v3, v2, s[52:53] scope:SCOPE_DEV
    dd 0xbfc00000    ; 03aa4: s_wait_loadcnt 0x0
    dd 0x7c98064a    ; 03aa8: v_cmp_gt_u32_e32 vcc_lo, s74, v3
    dd 0xbfa4fff8    ; 03aac: s_cbranch_vccnz 65528
    dd 0x8c7e067e    ; 03ab0: s_or_b32 exec_lo, exec_lo, s6
    dd 0xbfc10000    ; 03ab4: s_wait_storecnt 0x0
    dd 0xee0ac07c, 0x00040000, 0x00000000    ; 03ab8: global_inv scope:SCOPE_SE
    dd 0xbfc00000    ; 03ac4: s_wait_loadcnt 0x0
    dd 0x7e040205    ; 03ac8: v_mov_b32_e32 v2, s5
    dd 0xbf880f9f    ; 03acc: s_wait_alu depctr_va_vdst(0)
    dd 0xee0fc034, 0x01080000, 0x00000001    ; 03ad0: global_atomic_inc_u32 v1, v2, s[52:53] scope:SCOPE_DEV
    dd 0xbfc50000    ; 03adc: s_wait_xcnt 0x0
    dd 0x8c7e047e    ; 03ae0: s_or_b32 exec_lo, exec_lo, s4
    dd 0xbf88ff83    ; 03ae4: s_wait_alu depctr_vm_vsrc(0)
    dd 0x160200ff, 0x00000060    ; 03ae8: v_mul_u32_u24_e32 v1, 0x60, v0
    dd 0xbf08ff3c, 0x00000180    ; 03af0: s_cmp_gt_u32 s60, 0x180
    dd 0xbfa1fe45    ; 03af8: s_cbranch_scc0 65093
    dd 0xbf870001    ; 03afc: s_delay_alu instid0(VALU_DEP_1)
    dd 0x30020282    ; 03b00: v_lshlrev_b32_e32 v1, 2, v1
    dd 0xbf028744    ; 03b04: s_cmp_gt_i32 s68, 7
    dd 0x986a80c1    ; 03b08: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf028644    ; 03b0c: s_cmp_gt_i32 s68, 6
    dd 0xbf880f9f    ; 03b10: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850017    ; 03b14: s_clause 0x17
    dd 0xee05c032, 0x00000002, 0x00002001    ; 03b18: global_load_b128 v[2:5], v1, s[50:51] offset:32
    dd 0xee05c032, 0x00000006, 0x00003001    ; 03b24: global_load_b128 v[6:9], v1, s[50:51] offset:48
    dd 0xee05c032, 0x0000000a, 0x00000001    ; 03b30: global_load_b128 v[10:13], v1, s[50:51]
    dd 0xee05c032, 0x0000000e, 0x00001001    ; 03b3c: global_load_b128 v[14:17], v1, s[50:51] offset:16
    dd 0xee05c032, 0x00000012, 0x00006001    ; 03b48: global_load_b128 v[18:21], v1, s[50:51] offset:96
    dd 0xee05c032, 0x00000016, 0x00007001    ; 03b54: global_load_b128 v[22:25], v1, s[50:51] offset:112
    dd 0xee05c032, 0x00000020, 0x00004001    ; 03b60: global_load_b128 v[32:35], v1, s[50:51] offset:64
    dd 0xee05c032, 0x00000024, 0x00005001    ; 03b6c: global_load_b128 v[36:39], v1, s[50:51] offset:80
    dd 0xee05c032, 0x00000028, 0x0000a001    ; 03b78: global_load_b128 v[40:43], v1, s[50:51] offset:160
    dd 0xee05c032, 0x0000002c, 0x0000b001    ; 03b84: global_load_b128 v[44:47], v1, s[50:51] offset:176
    dd 0xee05c032, 0x00000030, 0x00008001    ; 03b90: global_load_b128 v[48:51], v1, s[50:51] offset:128
    dd 0xee05c032, 0x00000034, 0x00009001    ; 03b9c: global_load_b128 v[52:55], v1, s[50:51] offset:144
    dd 0xee05c032, 0x00000038, 0x0000e001    ; 03ba8: global_load_b128 v[56:59], v1, s[50:51] offset:224
    dd 0xee05c032, 0x0000003c, 0x0000f001    ; 03bb4: global_load_b128 v[60:63], v1, s[50:51] offset:240
    dd 0xee05c032, 0x00000040, 0x0000c001    ; 03bc0: global_load_b128 v[64:67], v1, s[50:51] offset:192
    dd 0xee05c032, 0x00000044, 0x0000d001    ; 03bcc: global_load_b128 v[68:71], v1, s[50:51] offset:208
    dd 0xee05c032, 0x00000048, 0x00012001    ; 03bd8: global_load_b128 v[72:75], v1, s[50:51] offset:288
    dd 0xee05c032, 0x0000004c, 0x00013001    ; 03be4: global_load_b128 v[76:79], v1, s[50:51] offset:304
    dd 0xee05c032, 0x00000050, 0x00010001    ; 03bf0: global_load_b128 v[80:83], v1, s[50:51] offset:256
    dd 0xee05c032, 0x00000054, 0x00011001    ; 03bfc: global_load_b128 v[84:87], v1, s[50:51] offset:272
    dd 0xee05c032, 0x00000058, 0x00016001    ; 03c08: global_load_b128 v[88:91], v1, s[50:51] offset:352
    dd 0xee05c032, 0x0000005c, 0x00017001    ; 03c14: global_load_b128 v[92:95], v1, s[50:51] offset:368
    dd 0xee05c032, 0x00000060, 0x00014001    ; 03c20: global_load_b128 v[96:99], v1, s[50:51] offset:320
    dd 0xee05c032, 0x00000064, 0x00015001    ; 03c2c: global_load_b128 v[100:103], v1, s[50:51] offset:336
    dd 0x980380c1    ; 03c38: s_cselect_b32 s3, -1, 0
    dd 0xbf028544    ; 03c3c: s_cmp_gt_i32 s68, 5
    dd 0x980480c1    ; 03c40: s_cselect_b32 s4, -1, 0
    dd 0xbf028444    ; 03c44: s_cmp_gt_i32 s68, 4
    dd 0x980580c1    ; 03c48: s_cselect_b32 s5, -1, 0
    dd 0xbf028344    ; 03c4c: s_cmp_gt_i32 s68, 3
    dd 0x980680c1    ; 03c50: s_cselect_b32 s6, -1, 0
    dd 0xbf028244    ; 03c54: s_cmp_gt_i32 s68, 2
    dd 0x980780c1    ; 03c58: s_cselect_b32 s7, -1, 0
    dd 0xbf028144    ; 03c5c: s_cmp_gt_i32 s68, 1
    dd 0x980880c1    ; 03c60: s_cselect_b32 s8, -1, 0
    dd 0xbf028044    ; 03c64: s_cmp_gt_i32 s68, 0
    dd 0x980980c1    ; 03c68: s_cselect_b32 s9, -1, 0
    dd 0xbf028f44    ; 03c6c: s_cmp_gt_i32 s68, 15
    dd 0x980a80c1    ; 03c70: s_cselect_b32 s10, -1, 0
    dd 0xbf028e44    ; 03c74: s_cmp_gt_i32 s68, 14
    dd 0x980b80c1    ; 03c78: s_cselect_b32 s11, -1, 0
    dd 0xbf028d44    ; 03c7c: s_cmp_gt_i32 s68, 13
    dd 0x980c80c1    ; 03c80: s_cselect_b32 s12, -1, 0
    dd 0xbf028c44    ; 03c84: s_cmp_gt_i32 s68, 12
    dd 0x980d80c1    ; 03c88: s_cselect_b32 s13, -1, 0
    dd 0xbf028b44    ; 03c8c: s_cmp_gt_i32 s68, 11
    dd 0x980e80c1    ; 03c90: s_cselect_b32 s14, -1, 0
    dd 0xbf028a44    ; 03c94: s_cmp_gt_i32 s68, 10
    dd 0x980f80c1    ; 03c98: s_cselect_b32 s15, -1, 0
    dd 0xbf028944    ; 03c9c: s_cmp_gt_i32 s68, 9
    dd 0x981080c1    ; 03ca0: s_cselect_b32 s16, -1, 0
    dd 0xbf028844    ; 03ca4: s_cmp_gt_i32 s68, 8
    dd 0x981180c1    ; 03ca8: s_cselect_b32 s17, -1, 0
    dd 0xbf029744    ; 03cac: s_cmp_gt_i32 s68, 23
    dd 0x981280c1    ; 03cb0: s_cselect_b32 s18, -1, 0
    dd 0xbf029644    ; 03cb4: s_cmp_gt_i32 s68, 22
    dd 0x981380c1    ; 03cb8: s_cselect_b32 s19, -1, 0
    dd 0xbf029544    ; 03cbc: s_cmp_gt_i32 s68, 21
    dd 0x981480c1    ; 03cc0: s_cselect_b32 s20, -1, 0
    dd 0xbf029444    ; 03cc4: s_cmp_gt_i32 s68, 20
    dd 0x981580c1    ; 03cc8: s_cselect_b32 s21, -1, 0
    dd 0xbf029344    ; 03ccc: s_cmp_gt_i32 s68, 19
    dd 0x981680c1    ; 03cd0: s_cselect_b32 s22, -1, 0
    dd 0xbf029244    ; 03cd4: s_cmp_gt_i32 s68, 18
    dd 0x981780c1    ; 03cd8: s_cselect_b32 s23, -1, 0
    dd 0xbf029144    ; 03cdc: s_cmp_gt_i32 s68, 17
    dd 0x981880c1    ; 03ce0: s_cselect_b32 s24, -1, 0
    dd 0xbf029044    ; 03ce4: s_cmp_gt_i32 s68, 16
    dd 0x981980c1    ; 03ce8: s_cselect_b32 s25, -1, 0
    dd 0xbf029f44    ; 03cec: s_cmp_gt_i32 s68, 31
    dd 0x981a80c1    ; 03cf0: s_cselect_b32 s26, -1, 0
    dd 0xbf029e44    ; 03cf4: s_cmp_gt_i32 s68, 30
    dd 0x981b80c1    ; 03cf8: s_cselect_b32 s27, -1, 0
    dd 0xbf029d44    ; 03cfc: s_cmp_gt_i32 s68, 29
    dd 0x981c80c1    ; 03d00: s_cselect_b32 s28, -1, 0
    dd 0xbf029c44    ; 03d04: s_cmp_gt_i32 s68, 28
    dd 0x981d80c1    ; 03d08: s_cselect_b32 s29, -1, 0
    dd 0xbf029b44    ; 03d0c: s_cmp_gt_i32 s68, 27
    dd 0x981e80c1    ; 03d10: s_cselect_b32 s30, -1, 0
    dd 0xbf029a44    ; 03d14: s_cmp_gt_i32 s68, 26
    dd 0x981f80c1    ; 03d18: s_cselect_b32 s31, -1, 0
    dd 0xbf029944    ; 03d1c: s_cmp_gt_i32 s68, 25
    dd 0x982180c1    ; 03d20: s_cselect_b32 s33, -1, 0
    dd 0xbf029844    ; 03d24: s_cmp_gt_i32 s68, 24
    dd 0x982280c1    ; 03d28: s_cselect_b32 s34, -1, 0
    dd 0xbf08ff3c, 0x000001f0    ; 03d2c: s_cmp_gt_u32 s60, 0x1f0
    dd 0x982380c1    ; 03d34: s_cselect_b32 s35, -1, 0
    dd 0xbf08ff3c, 0x000001e0    ; 03d38: s_cmp_gt_u32 s60, 0x1e0
    dd 0x982480c1    ; 03d40: s_cselect_b32 s36, -1, 0
    dd 0xbf08ff3c, 0x000001d0    ; 03d44: s_cmp_gt_u32 s60, 0x1d0
    dd 0x982580c1    ; 03d4c: s_cselect_b32 s37, -1, 0
    dd 0xbf08ff3c, 0x000001c0    ; 03d50: s_cmp_gt_u32 s60, 0x1c0
    dd 0x982680c1    ; 03d58: s_cselect_b32 s38, -1, 0
    dd 0xbf08ff3c, 0x000001b0    ; 03d5c: s_cmp_gt_u32 s60, 0x1b0
    dd 0x982780c1    ; 03d64: s_cselect_b32 s39, -1, 0
    dd 0xbf08ff3c, 0x000001a0    ; 03d68: s_cmp_gt_u32 s60, 0x1a0
    dd 0x982880c1    ; 03d70: s_cselect_b32 s40, -1, 0
    dd 0xbf06994a    ; 03d74: s_cmp_eq_u32 s74, 25
    dd 0x982980c1    ; 03d78: s_cselect_b32 s41, -1, 0
    dd 0xbfc00017    ; 03d7c: s_wait_loadcnt 0x17
    dd 0xbfc50000    ; 03d80: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 03d84: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd5010001, 0x003a0a80    ; 03d88: v_cndmask_b32_e64 v1, 0, v5, s14
    dd 0xbfc00016    ; 03d90: s_wait_loadcnt 0x16
    dd 0xd501001c, 0x002a1280    ; 03d94: v_cndmask_b32_e64 v28, 0, v9, s10
    dd 0xbfc00015    ; 03d9c: s_wait_loadcnt 0x15
    dd 0xd501001d, 0x001a1a80    ; 03da0: v_cndmask_b32_e64 v29, 0, v13, s6
    dd 0xbfc00014    ; 03da8: s_wait_loadcnt 0x14
    dd 0xcf249080, 0x6a110080, 0x6803101f    ; 03dac: v_dual_cndmask_b32 v31, 0, v17, vcc_lo :: v_dual_cndmask_b32 v104, 0, v16, s3
    dd 0xcf249080, 0x040f0080, 0x6a050e69    ; 03db8: v_dual_cndmask_b32 v105, 0, v15, s4 :: v_dual_cndmask_b32 v106, 0, v14, s5
    dd 0xcf249080, 0x070c0080, 0x6c080b6b    ; 03dc4: v_dual_cndmask_b32 v107, 0, v12, s7 :: v_dual_cndmask_b32 v108, 0, v11, s8
    dd 0xd501006d, 0x00261480    ; 03dd0: v_cndmask_b32_e64 v109, 0, v10, s9
    dd 0xcf40910f, 0x000e0080, 0x0f0b080e    ; 03dd8: v_dual_add_nc_u32 v14, v15, v14 :: v_dual_cndmask_b32 v15, 0, v8, s11
    dd 0xcf249080, 0x0c070080, 0x6f0d066e    ; 03de4: v_dual_cndmask_b32 v110, 0, v7, s12 :: v_dual_cndmask_b32 v111, 0, v6, s13
    dd 0xcf249080, 0x0f040080, 0x71100370    ; 03df0: v_dual_cndmask_b32 v112, 0, v4, s15 :: v_dual_cndmask_b32 v113, 0, v3, s16
    dd 0xcf250080, 0x11020103, 0x02000272    ; 03dfc: v_dual_cndmask_b32 v114, 0, v2, s17 :: v_dual_add_nc_u32 v2, v3, v2
    dd 0xbfc00010    ; 03e08: s_wait_loadcnt 0x10
    dd 0xcf249080, 0x12270080, 0x73132603    ; 03e0c: v_dual_cndmask_b32 v3, 0, v39, s18 :: v_dual_cndmask_b32 v115, 0, v38, s19
    dd 0xcf249080, 0x14250080, 0x75152474    ; 03e18: v_dual_cndmask_b32 v116, 0, v37, s20 :: v_dual_cndmask_b32 v117, 0, v36, s21
    dd 0xcf249080, 0x16230080, 0x77172276    ; 03e24: v_dual_cndmask_b32 v118, 0, v35, s22 :: v_dual_cndmask_b32 v119, 0, v34, s23
    dd 0xcf249080, 0x18210080, 0x79192078    ; 03e30: v_dual_cndmask_b32 v120, 0, v33, s24 :: v_dual_cndmask_b32 v121, 0, v32, s25
    dd 0xcf409121, 0x00200080, 0x211a1920    ; 03e3c: v_dual_add_nc_u32 v32, v33, v32 :: v_dual_cndmask_b32 v33, 0, v25, s26
    dd 0xcf249080, 0x1b180080, 0x7b1c177a    ; 03e48: v_dual_cndmask_b32 v122, 0, v24, s27 :: v_dual_cndmask_b32 v123, 0, v23, s28
    dd 0xcf249080, 0x1d160080, 0x7d1e157c    ; 03e54: v_dual_cndmask_b32 v124, 0, v22, s29 :: v_dual_cndmask_b32 v125, 0, v21, s30
    dd 0xcf249080, 0x1f140080, 0x7f21137e    ; 03e60: v_dual_cndmask_b32 v126, 0, v20, s31 :: v_dual_cndmask_b32 v127, 0, v19, s33
    dd 0xcf249080, 0x22120080, 0x19231980    ; 03e6c: v_dual_cndmask_b32 v128, 0, v18, s34 :: v_dual_cndmask_b32 v25, 0, v25, s35
    dd 0xcf249080, 0x24180080, 0x17251718    ; 03e78: v_dual_cndmask_b32 v24, 0, v24, s36 :: v_dual_cndmask_b32 v23, 0, v23, s37
    dd 0xcf249080, 0x26160080, 0x15271516    ; 03e84: v_dual_cndmask_b32 v22, 0, v22, s38 :: v_dual_cndmask_b32 v21, 0, v21, s39
    dd 0xd5010014, 0x00a22880    ; 03e90: v_cndmask_b32_e64 v20, 0, v20, s40
    dd 0xd5010013, 0x00a50113    ; 03e98: v_cndmask_b32_e64 v19, v19, 0, s41
    dd 0xbfc0000c    ; 03ea0: s_wait_loadcnt 0xc
    dd 0xcf249080, 0x6a370080, 0x82033681    ; 03ea4: v_dual_cndmask_b32 v129, 0, v55, vcc_lo :: v_dual_cndmask_b32 v130, 0, v54, s3
    dd 0xcf249080, 0x04350080, 0x84053483    ; 03eb0: v_dual_cndmask_b32 v131, 0, v53, s4 :: v_dual_cndmask_b32 v132, 0, v52, s5
    dd 0xcf249080, 0x06330080, 0x86073285    ; 03ebc: v_dual_cndmask_b32 v133, 0, v51, s6 :: v_dual_cndmask_b32 v134, 0, v50, s7
    dd 0xcf249080, 0x08310080, 0x88093087    ; 03ec8: v_dual_cndmask_b32 v135, 0, v49, s8 :: v_dual_cndmask_b32 v136, 0, v48, s9
    dd 0xcf409131, 0x00300080, 0x310a2f30    ; 03ed4: v_dual_add_nc_u32 v48, v49, v48 :: v_dual_cndmask_b32 v49, 0, v47, s10
    dd 0xcf249080, 0x0b2e0080, 0x8a0c2d89    ; 03ee0: v_dual_cndmask_b32 v137, 0, v46, s11 :: v_dual_cndmask_b32 v138, 0, v45, s12
    dd 0xcf249080, 0x0d2c0080, 0x8c0e2b8b    ; 03eec: v_dual_cndmask_b32 v139, 0, v44, s13 :: v_dual_cndmask_b32 v140, 0, v43, s14
    dd 0xcf249080, 0x0f2a0080, 0x8e10298d    ; 03ef8: v_dual_cndmask_b32 v141, 0, v42, s15 :: v_dual_cndmask_b32 v142, 0, v41, s16
    dd 0xcf250080, 0x11280129, 0x2800288f    ; 03f04: v_dual_cndmask_b32 v143, 0, v40, s17 :: v_dual_add_nc_u32 v40, v41, v40
    dd 0xbfc00008    ; 03f10: s_wait_loadcnt 0x8
    dd 0xcf249080, 0x12470080, 0x90134629    ; 03f14: v_dual_cndmask_b32 v41, 0, v71, s18 :: v_dual_cndmask_b32 v144, 0, v70, s19
    dd 0xcf249080, 0x14450080, 0x92154491    ; 03f20: v_dual_cndmask_b32 v145, 0, v69, s20 :: v_dual_cndmask_b32 v146, 0, v68, s21
    dd 0xcf249080, 0x16430080, 0x94174293    ; 03f2c: v_dual_cndmask_b32 v147, 0, v67, s22 :: v_dual_cndmask_b32 v148, 0, v66, s23
    dd 0xcf249080, 0x18410080, 0x96194095    ; 03f38: v_dual_cndmask_b32 v149, 0, v65, s24 :: v_dual_cndmask_b32 v150, 0, v64, s25
    dd 0xcf409141, 0x00400080, 0x411a3f40    ; 03f44: v_dual_add_nc_u32 v64, v65, v64 :: v_dual_cndmask_b32 v65, 0, v63, s26
    dd 0xcf249080, 0x1b3e0080, 0x981c3d97    ; 03f50: v_dual_cndmask_b32 v151, 0, v62, s27 :: v_dual_cndmask_b32 v152, 0, v61, s28
    dd 0xcf249080, 0x1d3c0080, 0x9a1e3b99    ; 03f5c: v_dual_cndmask_b32 v153, 0, v60, s29 :: v_dual_cndmask_b32 v154, 0, v59, s30
    dd 0xcf249080, 0x1f3a0080, 0x9c21399b    ; 03f68: v_dual_cndmask_b32 v155, 0, v58, s31 :: v_dual_cndmask_b32 v156, 0, v57, s33
    dd 0xcf249080, 0x22380080, 0x3f233f9d    ; 03f74: v_dual_cndmask_b32 v157, 0, v56, s34 :: v_dual_cndmask_b32 v63, 0, v63, s35
    dd 0xcf249080, 0x243e0080, 0x3d253d3e    ; 03f80: v_dual_cndmask_b32 v62, 0, v62, s36 :: v_dual_cndmask_b32 v61, 0, v61, s37
    dd 0xcf249080, 0x263c0080, 0x3b273b3c    ; 03f8c: v_dual_cndmask_b32 v60, 0, v60, s38 :: v_dual_cndmask_b32 v59, 0, v59, s39
    dd 0xd501003a, 0x00a27480    ; 03f98: v_cndmask_b32_e64 v58, 0, v58, s40
    dd 0xd5010039, 0x00a50139    ; 03fa0: v_cndmask_b32_e64 v57, v57, 0, s41
    dd 0xbfc00004    ; 03fa8: s_wait_loadcnt 0x4
    dd 0xcf249080, 0x6a570080, 0x9f03569e    ; 03fac: v_dual_cndmask_b32 v158, 0, v87, vcc_lo :: v_dual_cndmask_b32 v159, 0, v86, s3
    dd 0xcf249080, 0x04550080, 0xa10554a0    ; 03fb8: v_dual_cndmask_b32 v160, 0, v85, s4 :: v_dual_cndmask_b32 v161, 0, v84, s5
    dd 0xcf249080, 0x06530080, 0xa30752a2    ; 03fc4: v_dual_cndmask_b32 v162, 0, v83, s6 :: v_dual_cndmask_b32 v163, 0, v82, s7
    dd 0xcf249080, 0x08510080, 0xa50950a4    ; 03fd0: v_dual_cndmask_b32 v164, 0, v81, s8 :: v_dual_cndmask_b32 v165, 0, v80, s9
    dd 0xcf409151, 0x00500080, 0x510a4f50    ; 03fdc: v_dual_add_nc_u32 v80, v81, v80 :: v_dual_cndmask_b32 v81, 0, v79, s10
    dd 0xcf249080, 0x0b4e0080, 0xa70c4da6    ; 03fe8: v_dual_cndmask_b32 v166, 0, v78, s11 :: v_dual_cndmask_b32 v167, 0, v77, s12
    dd 0xcf249080, 0x0d4c0080, 0xa90e4ba8    ; 03ff4: v_dual_cndmask_b32 v168, 0, v76, s13 :: v_dual_cndmask_b32 v169, 0, v75, s14
    dd 0xcf249080, 0x0f4a0080, 0xab1049aa    ; 04000: v_dual_cndmask_b32 v170, 0, v74, s15 :: v_dual_cndmask_b32 v171, 0, v73, s16
    dd 0xcf250080, 0x11480149, 0x480048ac    ; 0400c: v_dual_cndmask_b32 v172, 0, v72, s17 :: v_dual_add_nc_u32 v72, v73, v72
    dd 0xbfc00000    ; 04018: s_wait_loadcnt 0x0
    dd 0xcf249080, 0x12670080, 0xad136649    ; 0401c: v_dual_cndmask_b32 v73, 0, v103, s18 :: v_dual_cndmask_b32 v173, 0, v102, s19
    dd 0xcf249080, 0x14650080, 0xaf1564ae    ; 04028: v_dual_cndmask_b32 v174, 0, v101, s20 :: v_dual_cndmask_b32 v175, 0, v100, s21
    dd 0xcf249080, 0x16630080, 0xb11762b0    ; 04034: v_dual_cndmask_b32 v176, 0, v99, s22 :: v_dual_cndmask_b32 v177, 0, v98, s23
    dd 0xcf249080, 0x18610080, 0xb31960b2    ; 04040: v_dual_cndmask_b32 v178, 0, v97, s24 :: v_dual_cndmask_b32 v179, 0, v96, s25
    dd 0xcf409161, 0x00600080, 0x611a5f60    ; 0404c: v_dual_add_nc_u32 v96, v97, v96 :: v_dual_cndmask_b32 v97, 0, v95, s26
    dd 0xcf249080, 0x1b5e0080, 0xb51c5db4    ; 04058: v_dual_cndmask_b32 v180, 0, v94, s27 :: v_dual_cndmask_b32 v181, 0, v93, s28
    dd 0xcf249080, 0x1d5c0080, 0xb71e5bb6    ; 04064: v_dual_cndmask_b32 v182, 0, v92, s29 :: v_dual_cndmask_b32 v183, 0, v91, s30
    dd 0xcf249080, 0x1f5a0080, 0xb92159b8    ; 04070: v_dual_cndmask_b32 v184, 0, v90, s31 :: v_dual_cndmask_b32 v185, 0, v89, s33
    dd 0xcf249080, 0x22580080, 0x5f235fba    ; 0407c: v_dual_cndmask_b32 v186, 0, v88, s34 :: v_dual_cndmask_b32 v95, 0, v95, s35
    dd 0xcf249080, 0x245e0080, 0x5d255d5e    ; 04088: v_dual_cndmask_b32 v94, 0, v94, s36 :: v_dual_cndmask_b32 v93, 0, v93, s37
    dd 0xcf249080, 0x265c0080, 0x5b275b5c    ; 04094: v_dual_cndmask_b32 v92, 0, v92, s38 :: v_dual_cndmask_b32 v91, 0, v91, s39
    dd 0xd501005a, 0x00a2b480    ; 040a0: v_cndmask_b32_e64 v90, 0, v90, s40
    dd 0xd5010059, 0x00a50159    ; 040a8: v_cndmask_b32_e64 v89, v89, 0, s41
    dd 0x4ad2d569    ; 040b0: v_add_nc_u32_e32 v105, v105, v106
    dd 0xd655000e, 0x0446210e    ; 040b4: v_add3_u32 v14, v14, v16, v17
    dd 0x4a20e571    ; 040bc: v_add_nc_u32_e32 v16, v113, v114
    dd 0xd6550002, 0x04160902    ; 040c0: v_add3_u32 v2, v2, v4, v5
    dd 0x4a08f378    ; 040c8: v_add_nc_u32_e32 v4, v120, v121
    dd 0xd6550005, 0x048e4520    ; 040cc: v_add3_u32 v5, v32, v34, v35
    dd 0x4a23017f    ; 040d4: v_add_nc_u32_e32 v17, v127, v128
    dd 0x4a242513    ; 040d8: v_add_nc_u32_e32 v18, v19, v18
    dd 0x4a271187    ; 040dc: v_add_nc_u32_e32 v19, v135, v136
    dd 0xd6550020, 0x04ce6530    ; 040e0: v_add3_u32 v32, v48, v50, v51
    dd 0x4a451f8e    ; 040e8: v_add_nc_u32_e32 v34, v142, v143
    dd 0xd6550023, 0x04ae5528    ; 040ec: v_add3_u32 v35, v40, v42, v43
    dd 0x4a512d95    ; 040f4: v_add_nc_u32_e32 v40, v149, v150
    dd 0xd655002a, 0x050e8540    ; 040f8: v_add3_u32 v42, v64, v66, v67
    dd 0xcf41019c, 0x009d0139, 0x3000382b    ; 04100: v_dual_add_nc_u32 v43, v156, v157 :: v_dual_add_nc_u32 v48, v57, v56
    dd 0x4a654ba4    ; 0410c: v_add_nc_u32_e32 v50, v164, v165
    dd 0xd6550033, 0x054ea550    ; 04110: v_add3_u32 v51, v80, v82, v83
    dd 0x4a7159ab    ; 04118: v_add_nc_u32_e32 v56, v171, v172
    dd 0xd6550039, 0x052e9548    ; 0411c: v_add3_u32 v57, v72, v74, v75
    dd 0x4a8167b2    ; 04124: v_add_nc_u32_e32 v64, v178, v179
    dd 0xd6550042, 0x058ec560    ; 04128: v_add3_u32 v66, v96, v98, v99
    dd 0x4a8775b9    ; 04130: v_add_nc_u32_e32 v67, v185, v186
    dd 0x4a90b159    ; 04134: v_add_nc_u32_e32 v72, v89, v88
    dd 0xd655001f, 0x047ed169    ; 04138: v_add3_u32 v31, v105, v104, v31
    dd 0xd655000a, 0x042e150e    ; 04140: v_add3_u32 v10, v14, v10, v11
    dd 0xd6550001, 0x0406e110    ; 04148: v_add3_u32 v1, v16, v112, v1
    dd 0xd6550002, 0x041e0d02    ; 04150: v_add3_u32 v2, v2, v6, v7
    dd 0xd6550004, 0x05daef04    ; 04158: v_add3_u32 v4, v4, v119, v118
    dd 0xd6550005, 0x04964905    ; 04160: v_add3_u32 v5, v5, v36, v37
    dd 0xd6550006, 0x05f6fd11    ; 04168: v_add3_u32 v6, v17, v126, v125
    dd 0xd6550007, 0x04562912    ; 04170: v_add3_u32 v7, v18, v20, v21
    dd 0xd655000b, 0x06170d13    ; 04178: v_add3_u32 v11, v19, v134, v133
    dd 0xd655000e, 0x04d66920    ; 04180: v_add3_u32 v14, v32, v52, v53
    dd 0xd6550010, 0x06331b22    ; 04188: v_add3_u32 v16, v34, v141, v140
    dd 0xd6550011, 0x04b65923    ; 04190: v_add3_u32 v17, v35, v44, v45
    dd 0xd6550012, 0x064f2928    ; 04198: v_add3_u32 v18, v40, v148, v147
    dd 0xd6550013, 0x0516892a    ; 041a0: v_add3_u32 v19, v42, v68, v69
    dd 0xd6550014, 0x066b372b    ; 041a8: v_add3_u32 v20, v43, v155, v154
    dd 0xd6550015, 0x04ee7530    ; 041b0: v_add3_u32 v21, v48, v58, v59
    dd 0xd6550020, 0x068b4732    ; 041b8: v_add3_u32 v32, v50, v163, v162
    dd 0xd6550022, 0x0556a933    ; 041c0: v_add3_u32 v34, v51, v84, v85
    dd 0xd6550023, 0x06a75538    ; 041c8: v_add3_u32 v35, v56, v170, v169
    dd 0xd6550024, 0x05369939    ; 041d0: v_add3_u32 v36, v57, v76, v77
    dd 0xd6550025, 0x06c36340    ; 041d8: v_add3_u32 v37, v64, v177, v176
    dd 0xd6550028, 0x0596c942    ; 041e0: v_add3_u32 v40, v66, v100, v101
    dd 0xd655002a, 0x06df7143    ; 041e8: v_add3_u32 v42, v67, v184, v183
    dd 0xd655002b, 0x056eb548    ; 041f0: v_add3_u32 v43, v72, v90, v91
    dd 0xd655001f, 0x05b2db1f    ; 041f8: v_add3_u32 v31, v31, v109, v108
    dd 0xd655000a, 0x0436190a    ; 04200: v_add3_u32 v10, v10, v12, v13
    dd 0xd6550001, 0x05badf01    ; 04208: v_add3_u32 v1, v1, v111, v110
    dd 0xd6550002, 0x04261102    ; 04210: v_add3_u32 v2, v2, v8, v9
    dd 0xd6550004, 0x05d2eb04    ; 04218: v_add3_u32 v4, v4, v117, v116
    dd 0xd6550005, 0x049e4d05    ; 04220: v_add3_u32 v5, v5, v38, v39
    dd 0xd6550006, 0x05eef906    ; 04228: v_add3_u32 v6, v6, v124, v123
    dd 0xd6550007, 0x045e2d07    ; 04230: v_add3_u32 v7, v7, v22, v23
    dd 0xd6550008, 0x060f090b    ; 04238: v_add3_u32 v8, v11, v132, v131
    dd 0xd6550009, 0x04de6d0e    ; 04240: v_add3_u32 v9, v14, v54, v55
    dd 0xd655000b, 0x062b1710    ; 04248: v_add3_u32 v11, v16, v139, v138
    dd 0xd655000c, 0x04be5d11    ; 04250: v_add3_u32 v12, v17, v46, v47
    dd 0xd655000d, 0x06472512    ; 04258: v_add3_u32 v13, v18, v146, v145
    dd 0xd655000e, 0x051e8d13    ; 04260: v_add3_u32 v14, v19, v70, v71
    dd 0xd6550010, 0x06633314    ; 04268: v_add3_u32 v16, v20, v153, v152
    dd 0xd6550011, 0x04f67915    ; 04270: v_add3_u32 v17, v21, v60, v61
    dd 0xd6550012, 0x06834320    ; 04278: v_add3_u32 v18, v32, v161, v160
    dd 0xd6550013, 0x055ead22    ; 04280: v_add3_u32 v19, v34, v86, v87
    dd 0xd6550014, 0x069f5123    ; 04288: v_add3_u32 v20, v35, v168, v167
    dd 0xd6550015, 0x053e9d24    ; 04290: v_add3_u32 v21, v36, v78, v79
    dd 0xd6550016, 0x06bb5f25    ; 04298: v_add3_u32 v22, v37, v175, v174
    dd 0xd6550017, 0x059ecd28    ; 042a0: v_add3_u32 v23, v40, v102, v103
    dd 0xd6550020, 0x06d76d2a    ; 042a8: v_add3_u32 v32, v42, v182, v181
    dd 0xd6550022, 0x0576b92b    ; 042b0: v_add3_u32 v34, v43, v92, v93
    dd 0xd655001d, 0x0476d71f    ; 042b8: v_add3_u32 v29, v31, v107, v29
    dd 0x363e14ff, 0x00ff00ff    ; 042c0: v_and_b32_e32 v31, 0xff00ff, v10
    dd 0x32141488    ; 042c8: v_lshrrev_b32_e32 v10, 8, v10
    dd 0xd655000f, 0x04721f01    ; 042cc: v_add3_u32 v15, v1, v15, v28
    dd 0x363804ff, 0x00ff00ff    ; 042d4: v_and_b32_e32 v28, 0xff00ff, v2
    dd 0x32040488    ; 042dc: v_lshrrev_b32_e32 v2, 8, v2
    dd 0xd6550003, 0x040ee704    ; 042e0: v_add3_u32 v3, v4, v115, v3
    dd 0x36080aff, 0x00ff00ff    ; 042e8: v_and_b32_e32 v4, 0xff00ff, v5
    dd 0x320a0a88    ; 042f0: v_lshrrev_b32_e32 v5, 8, v5
    dd 0xd6550006, 0x0486f506    ; 042f4: v_add3_u32 v6, v6, v122, v33
    dd 0xd6550007, 0x04663107    ; 042fc: v_add3_u32 v7, v7, v24, v25
    dd 0xd6550008, 0x06070508    ; 04304: v_add3_u32 v8, v8, v130, v129
    dd 0x363012ff, 0x00ff00ff    ; 0430c: v_and_b32_e32 v24, 0xff00ff, v9
    dd 0x32121288    ; 04314: v_lshrrev_b32_e32 v9, 8, v9
    dd 0xd655000b, 0x04c7130b    ; 04318: v_add3_u32 v11, v11, v137, v49
    dd 0x363218ff, 0x00ff00ff    ; 04320: v_and_b32_e32 v25, 0xff00ff, v12
    dd 0x32181888    ; 04328: v_lshrrev_b32_e32 v12, 8, v12
    dd 0xd655000d, 0x04a7210d    ; 0432c: v_add3_u32 v13, v13, v144, v41
    dd 0x36421cff, 0x00ff00ff    ; 04334: v_and_b32_e32 v33, 0xff00ff, v14
    dd 0x321c1c88    ; 0433c: v_lshrrev_b32_e32 v14, 8, v14
    dd 0xd6550010, 0x05072f10    ; 04340: v_add3_u32 v16, v16, v151, v65
    dd 0xd6550011, 0x04fe7d11    ; 04348: v_add3_u32 v17, v17, v62, v63
    dd 0xd6550012, 0x067b3f12    ; 04350: v_add3_u32 v18, v18, v159, v158
    dd 0x364626ff, 0x00ff00ff    ; 04358: v_and_b32_e32 v35, 0xff00ff, v19
    dd 0x32262688    ; 04360: v_lshrrev_b32_e32 v19, 8, v19
    dd 0xd6550014, 0x05474d14    ; 04364: v_add3_u32 v20, v20, v166, v81
    dd 0x36482aff, 0x00ff00ff    ; 0436c: v_and_b32_e32 v36, 0xff00ff, v21
    dd 0x322a2a88    ; 04374: v_lshrrev_b32_e32 v21, 8, v21
    dd 0xd6550016, 0x05275b16    ; 04378: v_add3_u32 v22, v22, v173, v73
    dd 0x364a2eff, 0x00ff00ff    ; 04380: v_and_b32_e32 v37, 0xff00ff, v23
    dd 0x322e2e88    ; 04388: v_lshrrev_b32_e32 v23, 8, v23
    dd 0xd6550001, 0x05876920    ; 0438c: v_add3_u32 v1, v32, v180, v97
    dd 0xd655002d, 0x057ebd22    ; 04394: v_add3_u32 v45, v34, v94, v95
    dd 0x361414ff, 0x00ff00ff    ; 0439c: v_and_b32_e32 v10, 0xff00ff, v10
    dd 0x36443aff, 0x00ff00ff    ; 043a4: v_and_b32_e32 v34, 0xff00ff, v29
    dd 0xbe8300ff, 0x00ff00ff    ; 043ac: s_mov_b32 s3, 0xff00ff
    dd 0xbf8704b9    ; 043b4: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf552088, 0x001d0003, 0x0240021d    ; 043b8: v_dual_lshrrev_b32 v29, 8, v29 :: v_dual_bitop2_b32 v2, s3, v2 bitop3:0x40
    dd 0x36401eff, 0x00ff00ff    ; 043c4: v_and_b32_e32 v32, 0xff00ff, v15
    dd 0xbe8300ff, 0x00ff00ff    ; 043cc: s_mov_b32 s3, 0xff00ff
    dd 0xcf552088, 0x000f0003, 0x0540050f    ; 043d4: v_dual_lshrrev_b32 v15, 8, v15 :: v_dual_bitop2_b32 v5, s3, v5 bitop3:0x40
    dd 0x364c06ff, 0x00ff00ff    ; 043e0: v_and_b32_e32 v38, 0xff00ff, v3
    dd 0x32060688    ; 043e8: v_lshrrev_b32_e32 v3, 8, v3
    dd 0xbe8300ff, 0x00ff00ff    ; 043ec: s_mov_b32 s3, 0xff00ff
    dd 0xbf8704a9    ; 043f4: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf412104, 0x001c0003, 0x27400704    ; 043f8: v_dual_add_nc_u32 v4, v4, v28 :: v_dual_bitop2_b32 v39, s3, v7 bitop3:0x40
    dd 0xbe8300ff, 0x00ff00ff    ; 04404: s_mov_b32 s3, 0xff00ff
    dd 0xcf552088, 0x00070003, 0x28400607    ; 0440c: v_dual_lshrrev_b32 v7, 8, v7 :: v_dual_bitop2_b32 v40, s3, v6 bitop3:0x40
    dd 0xbe8300ff, 0x00ff00ff    ; 04418: s_mov_b32 s3, 0xff00ff
    dd 0xbf870009    ; 04420: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf552088, 0x00060003, 0x09400906    ; 04424: v_dual_lshrrev_b32 v6, 8, v6 :: v_dual_bitop2_b32 v9, s3, v9 bitop3:0x40
    dd 0x365210ff, 0x00ff00ff    ; 04430: v_and_b32_e32 v41, 0xff00ff, v8
    dd 0x32101088    ; 04438: v_lshrrev_b32_e32 v8, 8, v8
    dd 0x4a303119    ; 0443c: v_add_nc_u32_e32 v24, v25, v24
    dd 0x361818ff, 0x00ff00ff    ; 04440: v_and_b32_e32 v12, 0xff00ff, v12
    dd 0x363216ff, 0x00ff00ff    ; 04448: v_and_b32_e32 v25, 0xff00ff, v11
    dd 0xbe8300ff, 0x00ff00ff    ; 04450: s_mov_b32 s3, 0xff00ff
    dd 0xbf8704d9    ; 04458: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_4) | instid1(SALU_CYCLE_1)
    dd 0xcf552088, 0x000b0003, 0x0e400e0b    ; 0445c: v_dual_lshrrev_b32 v11, 8, v11 :: v_dual_bitop2_b32 v14, s3, v14 bitop3:0x40
    dd 0x36541aff, 0x00ff00ff    ; 04468: v_and_b32_e32 v42, 0xff00ff, v13
    dd 0x321a1a88    ; 04470: v_lshrrev_b32_e32 v13, 8, v13
    dd 0x365622ff, 0x00ff00ff    ; 04474: v_and_b32_e32 v43, 0xff00ff, v17
    dd 0xbe8300ff, 0x00ff00ff    ; 0447c: s_mov_b32 s3, 0xff00ff
    dd 0xcf552088, 0x00110003, 0x2c401011    ; 04484: v_dual_lshrrev_b32 v17, 8, v17 :: v_dual_bitop2_b32 v44, s3, v16 bitop3:0x40
    dd 0xbe8300ff, 0x00ff00ff    ; 04490: s_mov_b32 s3, 0xff00ff
    dd 0xbf8704b9    ; 04498: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf552088, 0x00100003, 0x13401310    ; 0449c: v_dual_lshrrev_b32 v16, 8, v16 :: v_dual_bitop2_b32 v19, s3, v19 bitop3:0x40
    dd 0x366024ff, 0x00ff00ff    ; 044a8: v_and_b32_e32 v48, 0xff00ff, v18
    dd 0xbe8300ff, 0x00ff00ff    ; 044b0: s_mov_b32 s3, 0xff00ff
    dd 0xcf552088, 0x00120003, 0x15401512    ; 044b8: v_dual_lshrrev_b32 v18, 8, v18 :: v_dual_bitop2_b32 v21, s3, v21 bitop3:0x40
    dd 0x366228ff, 0x00ff00ff    ; 044c4: v_and_b32_e32 v49, 0xff00ff, v20
    dd 0x32282888    ; 044cc: v_lshrrev_b32_e32 v20, 8, v20
    dd 0xd655002f, 0x04964724    ; 044d0: v_add3_u32 v47, v36, v35, v37
    dd 0x362e2eff, 0x00ff00ff    ; 044d8: v_and_b32_e32 v23, 0xff00ff, v23
    dd 0x36462cff, 0x00ff00ff    ; 044e0: v_and_b32_e32 v35, 0xff00ff, v22
    dd 0xbe8300ff, 0x00ff00ff    ; 044e8: s_mov_b32 s3, 0xff00ff
    dd 0xbf8704d9    ; 044f0: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_4) | instid1(SALU_CYCLE_1)
    dd 0xcf552088, 0x00160003, 0x32401d16    ; 044f4: v_dual_lshrrev_b32 v22, 8, v22 :: v_dual_bitop2_b32 v50, s3, v29 bitop3:0x40
    dd 0x361e1eff, 0x00ff00ff    ; 04500: v_and_b32_e32 v15, 0xff00ff, v15
    dd 0x360606ff, 0x00ff00ff    ; 04508: v_and_b32_e32 v3, 0xff00ff, v3
    dd 0xd655001c, 0x047e4f04    ; 04510: v_add3_u32 v28, v4, v39, v31
    dd 0xbe8300ff, 0x00ff00ff    ; 04518: s_mov_b32 s3, 0xff00ff
    dd 0xcf412105, 0x00020003, 0x04400702    ; 04520: v_dual_add_nc_u32 v2, v5, v2 :: v_dual_bitop2_b32 v4, s3, v7 bitop3:0x40
    dd 0xbe8300ff, 0x00ff00ff    ; 0452c: s_mov_b32 s3, 0xff00ff
    dd 0xbf8704a9    ; 04534: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf412126, 0x00200003, 0x06400605    ; 04538: v_dual_add_nc_u32 v5, v38, v32 :: v_dual_bitop2_b32 v6, s3, v6 bitop3:0x40
    dd 0xbe8300ff, 0x00ff00ff    ; 04544: s_mov_b32 s3, 0xff00ff
    dd 0xcf41210c, 0x00090003, 0x07400808    ; 0454c: v_dual_add_nc_u32 v8, v12, v9 :: v_dual_bitop2_b32 v7, s3, v8 bitop3:0x40
    dd 0xbe8300ff, 0x00ff00ff    ; 04558: s_mov_b32 s3, 0xff00ff
    dd 0xbf870009    ; 04560: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf412119, 0x00290003, 0x0b400b09    ; 04564: v_dual_add_nc_u32 v9, v25, v41 :: v_dual_bitop2_b32 v11, s3, v11 bitop3:0x40
    dd 0x36181aff, 0x00ff00ff    ; 04570: v_and_b32_e32 v12, 0xff00ff, v13
    dd 0xd655001d, 0x04ae4318    ; 04578: v_add3_u32 v29, v24, v33, v43
    dd 0x361a22ff, 0x00ff00ff    ; 04580: v_and_b32_e32 v13, 0xff00ff, v17
    dd 0x362020ff, 0x00ff00ff    ; 04588: v_and_b32_e32 v16, 0xff00ff, v16
    dd 0x362224ff, 0x00ff00ff    ; 04590: v_and_b32_e32 v17, 0xff00ff, v18
    dd 0x362428ff, 0x00ff00ff    ; 04598: v_and_b32_e32 v18, 0xff00ff, v20
    dd 0xd655002e, 0x045e2715    ; 045a0: v_add3_u32 v46, v21, v19, v23
    dd 0xd6550020, 0x048e6131    ; 045a8: v_add3_u32 v32, v49, v48, v35
    dd 0x36262cff, 0x00ff00ff    ; 045b0: v_and_b32_e32 v19, 0xff00ff, v22
    dd 0xd6550023, 0x042a0902    ; 045b8: v_add3_u32 v35, v2, v4, v10
    dd 0xd655001f, 0x048a5105    ; 045c0: v_add3_u32 v31, v5, v40, v34
    dd 0x4a041f03    ; 045c8: v_add_nc_u32_e32 v2, v3, v15
    dd 0x4a060f0b    ; 045cc: v_add_nc_u32_e32 v3, v11, v7
    dd 0xd6550025, 0x04361d08    ; 045d0: v_add3_u32 v37, v8, v14, v13
    dd 0xd6550021, 0x04b25509    ; 045d8: v_add3_u32 v33, v9, v42, v44
    dd 0xd6550024, 0x044e2312    ; 045e0: v_add3_u32 v36, v18, v17, v19
    dd 0xd6550027, 0x04ca0d02    ; 045e8: v_add3_u32 v39, v2, v6, v50
    dd 0xd6550028, 0x04421903    ; 045f0: v_add3_u32 v40, v3, v12, v16
    dd 0xbfa0022b    ; 045f8: s_branch 555
    dd 0xbf880f9f    ; 045fc: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850010    ; 04600: s_clause 0x10
    dd 0xee05c07c, 0x00000008, 0x00004006    ; 04604: global_load_b128 v[8:11], v[6:7], off offset:64
    dd 0xee05c07c, 0x0000000c, 0x00005006    ; 04610: global_load_b128 v[12:15], v[6:7], off offset:80
    dd 0xee05c07c, 0x00000010, 0x00003006    ; 0461c: global_load_b128 v[16:19], v[6:7], off offset:48
    dd 0xee05c07c, 0x00000014, 0x0000a006    ; 04628: global_load_b128 v[20:23], v[6:7], off offset:160
    dd 0xee05c07c, 0x00000020, 0x0000b006    ; 04634: global_load_b128 v[32:35], v[6:7], off offset:176
    dd 0xee05c07c, 0x00000024, 0x00008006    ; 04640: global_load_b128 v[36:39], v[6:7], off offset:128
    dd 0xee05c07c, 0x00000028, 0x00009006    ; 0464c: global_load_b128 v[40:43], v[6:7], off offset:144
    dd 0xee05c07c, 0x0000002c, 0x0000c006    ; 04658: global_load_b128 v[44:47], v[6:7], off offset:192
    dd 0xee05c07c, 0x00000030, 0x0000d006    ; 04664: global_load_b128 v[48:51], v[6:7], off offset:208
    dd 0xee05c07c, 0x00000034, 0x00012006    ; 04670: global_load_b128 v[52:55], v[6:7], off offset:288
    dd 0xee05c07c, 0x00000038, 0x00013006    ; 0467c: global_load_b128 v[56:59], v[6:7], off offset:304
    dd 0xee05c07c, 0x0000003c, 0x00010006    ; 04688: global_load_b128 v[60:63], v[6:7], off offset:256
    dd 0xee05c07c, 0x00000040, 0x00011006    ; 04694: global_load_b128 v[64:67], v[6:7], off offset:272
    dd 0xee05c07c, 0x00000044, 0x00014006    ; 046a0: global_load_b128 v[68:71], v[6:7], off offset:320
    dd 0xee05c07c, 0x00000048, 0x00015006    ; 046ac: global_load_b128 v[72:75], v[6:7], off offset:336
    dd 0xee05c07c, 0x0000004c, 0x00000006    ; 046b8: global_load_b128 v[76:79], v[6:7], off
    dd 0xee05c07c, 0x00000050, 0x00001006    ; 046c4: global_load_b128 v[80:83], v[6:7], off offset:16
    dd 0xbfc00011    ; 046d0: s_wait_loadcnt 0x11
    dd 0x4a020503    ; 046d4: v_add_nc_u32_e32 v1, v3, v2
    dd 0xbf028744    ; 046d8: s_cmp_gt_i32 s68, 7
    dd 0x986a80c1    ; 046dc: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf028644    ; 046e0: s_cmp_gt_i32 s68, 6
    dd 0xbf870001    ; 046e4: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd6550001, 0x04160901    ; 046e8: v_add3_u32 v1, v1, v4, v5
    dd 0x980380c1    ; 046f0: s_cselect_b32 s3, -1, 0
    dd 0xbf028544    ; 046f4: s_cmp_gt_i32 s68, 5
    dd 0x980480c1    ; 046f8: s_cselect_b32 s4, -1, 0
    dd 0xbf028444    ; 046fc: s_cmp_gt_i32 s68, 4
    dd 0x980580c1    ; 04700: s_cselect_b32 s5, -1, 0
    dd 0xbf028344    ; 04704: s_cmp_gt_i32 s68, 3
    dd 0x980680c1    ; 04708: s_cselect_b32 s6, -1, 0
    dd 0xbf028244    ; 0470c: s_cmp_gt_i32 s68, 2
    dd 0x980780c1    ; 04710: s_cselect_b32 s7, -1, 0
    dd 0xbf028144    ; 04714: s_cmp_gt_i32 s68, 1
    dd 0x980880c1    ; 04718: s_cselect_b32 s8, -1, 0
    dd 0xbf028044    ; 0471c: s_cmp_gt_i32 s68, 0
    dd 0x980980c1    ; 04720: s_cselect_b32 s9, -1, 0
    dd 0xbf028f44    ; 04724: s_cmp_gt_i32 s68, 15
    dd 0x980a80c1    ; 04728: s_cselect_b32 s10, -1, 0
    dd 0xbf028e44    ; 0472c: s_cmp_gt_i32 s68, 14
    dd 0x980b80c1    ; 04730: s_cselect_b32 s11, -1, 0
    dd 0xbf028d44    ; 04734: s_cmp_gt_i32 s68, 13
    dd 0x980c80c1    ; 04738: s_cselect_b32 s12, -1, 0
    dd 0xbf028c44    ; 0473c: s_cmp_gt_i32 s68, 12
    dd 0x980d80c1    ; 04740: s_cselect_b32 s13, -1, 0
    dd 0xbf028b44    ; 04744: s_cmp_gt_i32 s68, 11
    dd 0x980e80c1    ; 04748: s_cselect_b32 s14, -1, 0
    dd 0xbf028a44    ; 0474c: s_cmp_gt_i32 s68, 10
    dd 0xd5010005, 0x003a0a80    ; 04750: v_cndmask_b32_e64 v5, 0, v5, s14
    dd 0x980f80c1    ; 04758: s_cselect_b32 s15, -1, 0
    dd 0xbf028944    ; 0475c: s_cmp_gt_i32 s68, 9
    dd 0xd5010004, 0x003e0880    ; 04760: v_cndmask_b32_e64 v4, 0, v4, s15
    dd 0x981080c1    ; 04768: s_cselect_b32 s16, -1, 0
    dd 0xbf028844    ; 0476c: s_cmp_gt_i32 s68, 8
    dd 0xd5010003, 0x00420680    ; 04770: v_cndmask_b32_e64 v3, 0, v3, s16
    dd 0x981180c1    ; 04778: s_cselect_b32 s17, -1, 0
    dd 0xbf08ff3c, 0x000000f0    ; 0477c: s_cmp_gt_u32 s60, 0xf0
    dd 0xd5010002, 0x00460480    ; 04784: v_cndmask_b32_e64 v2, 0, v2, s17
    dd 0x981280c1    ; 0478c: s_cselect_b32 s18, -1, 0
    dd 0xbf08ff3c, 0x000000e0    ; 04790: s_cmp_gt_u32 s60, 0xe0
    dd 0x981380c1    ; 04798: s_cselect_b32 s19, -1, 0
    dd 0xbf8700c1    ; 0479c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_1)
    dd 0x4a040503    ; 047a0: v_add_nc_u32_e32 v2, v3, v2
    dd 0xbf068d4a    ; 047a4: s_cmp_eq_u32 s74, 13
    dd 0x982580c1    ; 047a8: s_cselect_b32 s37, -1, 0
    dd 0xbf029744    ; 047ac: s_cmp_gt_i32 s68, 23
    dd 0xd6550002, 0x04160902    ; 047b0: v_add3_u32 v2, v2, v4, v5
    dd 0x981480c1    ; 047b8: s_cselect_b32 s20, -1, 0
    dd 0xbf029644    ; 047bc: s_cmp_gt_i32 s68, 22
    dd 0x981580c1    ; 047c0: s_cselect_b32 s21, -1, 0
    dd 0xbf029544    ; 047c4: s_cmp_gt_i32 s68, 21
    dd 0x981680c1    ; 047c8: s_cselect_b32 s22, -1, 0
    dd 0xbf029444    ; 047cc: s_cmp_gt_i32 s68, 20
    dd 0x981780c1    ; 047d0: s_cselect_b32 s23, -1, 0
    dd 0xbf029344    ; 047d4: s_cmp_gt_i32 s68, 19
    dd 0x981880c1    ; 047d8: s_cselect_b32 s24, -1, 0
    dd 0xbf029244    ; 047dc: s_cmp_gt_i32 s68, 18
    dd 0x981980c1    ; 047e0: s_cselect_b32 s25, -1, 0
    dd 0xbf029144    ; 047e4: s_cmp_gt_i32 s68, 17
    dd 0x981a80c1    ; 047e8: s_cselect_b32 s26, -1, 0
    dd 0xbf029044    ; 047ec: s_cmp_gt_i32 s68, 16
    dd 0x981b80c1    ; 047f0: s_cselect_b32 s27, -1, 0
    dd 0xbf08ff3c, 0x00000170    ; 047f4: s_cmp_gt_u32 s60, 0x170
    dd 0x981c80c1    ; 047fc: s_cselect_b32 s28, -1, 0
    dd 0xbf08ff3c, 0x00000160    ; 04800: s_cmp_gt_u32 s60, 0x160
    dd 0x981d80c1    ; 04808: s_cselect_b32 s29, -1, 0
    dd 0xbf08ff3c, 0x00000150    ; 0480c: s_cmp_gt_u32 s60, 0x150
    dd 0x981e80c1    ; 04814: s_cselect_b32 s30, -1, 0
    dd 0xbf08ff3c, 0x00000140    ; 04818: s_cmp_gt_u32 s60, 0x140
    dd 0x981f80c1    ; 04820: s_cselect_b32 s31, -1, 0
    dd 0xbf08ff3c, 0x00000130    ; 04824: s_cmp_gt_u32 s60, 0x130
    dd 0x982180c1    ; 0482c: s_cselect_b32 s33, -1, 0
    dd 0xbf08ff3c, 0x00000120    ; 04830: s_cmp_gt_u32 s60, 0x120
    dd 0x982280c1    ; 04838: s_cselect_b32 s34, -1, 0
    dd 0xbf08ff3c, 0x00000110    ; 0483c: s_cmp_gt_u32 s60, 0x110
    dd 0x982380c1    ; 04844: s_cselect_b32 s35, -1, 0
    dd 0xbf08ff3c, 0x00000100    ; 04848: s_cmp_gt_u32 s60, 0x100
    dd 0x982480c1    ; 04850: s_cselect_b32 s36, -1, 0
    dd 0xbfc00010    ; 04854: s_wait_loadcnt 0x10
    dd 0xd5010003, 0x00621680    ; 04858: v_cndmask_b32_e64 v3, 0, v11, s24
    dd 0xbfc0000f    ; 04860: s_wait_loadcnt 0xf
    dd 0xd5010004, 0x00521e80    ; 04864: v_cndmask_b32_e64 v4, 0, v15, s20
    dd 0xbfc0000e    ; 0486c: s_wait_loadcnt 0xe
    dd 0xbfc50000    ; 04870: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 04874: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf249080, 0x0a130080, 0x060b1205    ; 04878: v_dual_cndmask_b32 v5, 0, v19, s10 :: v_dual_cndmask_b32 v6, 0, v18, s11
    dd 0xcf249080, 0x0c110080, 0x180d1007    ; 04884: v_dual_cndmask_b32 v7, 0, v17, s12 :: v_dual_cndmask_b32 v24, 0, v16, s13
    dd 0xcf249080, 0x12130080, 0x12131213    ; 04890: v_dual_cndmask_b32 v19, 0, v19, s18 :: v_dual_cndmask_b32 v18, 0, v18, s19
    dd 0xd5010011, 0x00950111    ; 0489c: v_cndmask_b32_e64 v17, v17, 0, s37
    dd 0xcf249080, 0x150e0080, 0x1c160d19    ; 048a4: v_dual_cndmask_b32 v25, 0, v14, s21 :: v_dual_cndmask_b32 v28, 0, v13, s22
    dd 0xcf249080, 0x170c0080, 0x1f190a1d    ; 048b0: v_dual_cndmask_b32 v29, 0, v12, s23 :: v_dual_cndmask_b32 v31, 0, v10, s25
    dd 0xcf249080, 0x1a090080, 0x551b0854    ; 048bc: v_dual_cndmask_b32 v84, 0, v9, s26 :: v_dual_cndmask_b32 v85, 0, v8, s27
    dd 0xbfc00001    ; 048c8: s_wait_loadcnt 0x1
    dd 0xd5010056, 0x001a9e80    ; 048cc: v_cndmask_b32_e64 v86, 0, v79, s6
    dd 0xbfc00000    ; 048d4: s_wait_loadcnt 0x0
    dd 0xcf249080, 0x6a530080, 0x58035257    ; 048d8: v_dual_cndmask_b32 v87, 0, v83, vcc_lo :: v_dual_cndmask_b32 v88, 0, v82, s3
    dd 0xcf249080, 0x04510080, 0x5a055059    ; 048e4: v_dual_cndmask_b32 v89, 0, v81, s4 :: v_dual_cndmask_b32 v90, 0, v80, s5
    dd 0xcf249080, 0x074e0080, 0x5c084d5b    ; 048f0: v_dual_cndmask_b32 v91, 0, v78, s7 :: v_dual_cndmask_b32 v92, 0, v77, s8
    dd 0xd501005d, 0x00269880    ; 048fc: v_cndmask_b32_e64 v93, 0, v76, s9
    dd 0xcf409151, 0x00500080, 0x0f1c0f50    ; 04904: v_dual_add_nc_u32 v80, v81, v80 :: v_dual_cndmask_b32 v15, 0, v15, s28
    dd 0xcf249080, 0x1d0e0080, 0x0d1e0d0e    ; 04910: v_dual_cndmask_b32 v14, 0, v14, s29 :: v_dual_cndmask_b32 v13, 0, v13, s30
    dd 0xcf249080, 0x1f0c0080, 0x0b210b0c    ; 0491c: v_dual_cndmask_b32 v12, 0, v12, s31 :: v_dual_cndmask_b32 v11, 0, v11, s33
    dd 0xcf249080, 0x220a0080, 0x0923090a    ; 04928: v_dual_cndmask_b32 v10, 0, v10, s34 :: v_dual_cndmask_b32 v9, 0, v9, s35
    dd 0xcf249080, 0x24080080, 0x516a2b08    ; 04934: v_dual_cndmask_b32 v8, 0, v8, s36 :: v_dual_cndmask_b32 v81, 0, v43, vcc_lo
    dd 0xcf249080, 0x032a0080, 0x5f04295e    ; 04940: v_dual_cndmask_b32 v94, 0, v42, s3 :: v_dual_cndmask_b32 v95, 0, v41, s4
    dd 0xcf249080, 0x05280080, 0x61062760    ; 0494c: v_dual_cndmask_b32 v96, 0, v40, s5 :: v_dual_cndmask_b32 v97, 0, v39, s6
    dd 0xcf249080, 0x07260080, 0x63082562    ; 04958: v_dual_cndmask_b32 v98, 0, v38, s7 :: v_dual_cndmask_b32 v99, 0, v37, s8
    dd 0xcf250080, 0x09240125, 0x24002464    ; 04964: v_dual_cndmask_b32 v100, 0, v36, s9 :: v_dual_add_nc_u32 v36, v37, v36
    dd 0xcf249080, 0x0a230080, 0x650b2225    ; 04970: v_dual_cndmask_b32 v37, 0, v35, s10 :: v_dual_cndmask_b32 v101, 0, v34, s11
    dd 0xcf249080, 0x0c210080, 0x670d2066    ; 0497c: v_dual_cndmask_b32 v102, 0, v33, s12 :: v_dual_cndmask_b32 v103, 0, v32, s13
    dd 0xcf249080, 0x0e170080, 0x690f1668    ; 04988: v_dual_cndmask_b32 v104, 0, v23, s14 :: v_dual_cndmask_b32 v105, 0, v22, s15
    dd 0xcf249080, 0x10150080, 0x6b11146a    ; 04994: v_dual_cndmask_b32 v106, 0, v21, s16 :: v_dual_cndmask_b32 v107, 0, v20, s17
    dd 0xcf249080, 0x12230080, 0x22132223    ; 049a0: v_dual_cndmask_b32 v35, 0, v35, s18 :: v_dual_cndmask_b32 v34, 0, v34, s19
    dd 0xd5010021, 0x00950121    ; 049ac: v_cndmask_b32_e64 v33, v33, 0, s37
    dd 0xcf409115, 0x00140080, 0x15143314    ; 049b4: v_dual_add_nc_u32 v20, v21, v20 :: v_dual_cndmask_b32 v21, 0, v51, s20
    dd 0xcf249080, 0x15320080, 0x6d16316c    ; 049c0: v_dual_cndmask_b32 v108, 0, v50, s21 :: v_dual_cndmask_b32 v109, 0, v49, s22
    dd 0xcf249080, 0x17300080, 0x6f182f6e    ; 049cc: v_dual_cndmask_b32 v110, 0, v48, s23 :: v_dual_cndmask_b32 v111, 0, v47, s24
    dd 0xcf249080, 0x192e0080, 0x711a2d70    ; 049d8: v_dual_cndmask_b32 v112, 0, v46, s25 :: v_dual_cndmask_b32 v113, 0, v45, s26
    dd 0xcf249080, 0x1b2c0080, 0x331c3372    ; 049e4: v_dual_cndmask_b32 v114, 0, v44, s27 :: v_dual_cndmask_b32 v51, 0, v51, s28
    dd 0xcf249080, 0x1d320080, 0x311e3132    ; 049f0: v_dual_cndmask_b32 v50, 0, v50, s29 :: v_dual_cndmask_b32 v49, 0, v49, s30
    dd 0xcf249080, 0x1f300080, 0x2f212f30    ; 049fc: v_dual_cndmask_b32 v48, 0, v48, s31 :: v_dual_cndmask_b32 v47, 0, v47, s33
    dd 0xcf249080, 0x222e0080, 0x2d232d2e    ; 04a08: v_dual_cndmask_b32 v46, 0, v46, s34 :: v_dual_cndmask_b32 v45, 0, v45, s35
    dd 0xcf249080, 0x242c0080, 0x736a432c    ; 04a14: v_dual_cndmask_b32 v44, 0, v44, s36 :: v_dual_cndmask_b32 v115, 0, v67, vcc_lo
    dd 0xcf249080, 0x03420080, 0x75044174    ; 04a20: v_dual_cndmask_b32 v116, 0, v66, s3 :: v_dual_cndmask_b32 v117, 0, v65, s4
    dd 0xcf249080, 0x05400080, 0x77063f76    ; 04a2c: v_dual_cndmask_b32 v118, 0, v64, s5 :: v_dual_cndmask_b32 v119, 0, v63, s6
    dd 0xcf249080, 0x073e0080, 0x79083d78    ; 04a38: v_dual_cndmask_b32 v120, 0, v62, s7 :: v_dual_cndmask_b32 v121, 0, v61, s8
    dd 0xcf250080, 0x093c013d, 0x3c003c7a    ; 04a44: v_dual_cndmask_b32 v122, 0, v60, s9 :: v_dual_add_nc_u32 v60, v61, v60
    dd 0xcf249080, 0x0a3b0080, 0x7b0b3a3d    ; 04a50: v_dual_cndmask_b32 v61, 0, v59, s10 :: v_dual_cndmask_b32 v123, 0, v58, s11
    dd 0xcf249080, 0x0c390080, 0x7d0d387c    ; 04a5c: v_dual_cndmask_b32 v124, 0, v57, s12 :: v_dual_cndmask_b32 v125, 0, v56, s13
    dd 0xcf249080, 0x0e370080, 0x7f0f367e    ; 04a68: v_dual_cndmask_b32 v126, 0, v55, s14 :: v_dual_cndmask_b32 v127, 0, v54, s15
    dd 0xcf249080, 0x10350080, 0x81113480    ; 04a74: v_dual_cndmask_b32 v128, 0, v53, s16 :: v_dual_cndmask_b32 v129, 0, v52, s17
    dd 0xcf249080, 0x123b0080, 0x3a133a3b    ; 04a80: v_dual_cndmask_b32 v59, 0, v59, s18 :: v_dual_cndmask_b32 v58, 0, v58, s19
    dd 0xd5010039, 0x00950139    ; 04a8c: v_cndmask_b32_e64 v57, v57, 0, s37
    dd 0xcf409135, 0x00340080, 0x35144b34    ; 04a94: v_dual_add_nc_u32 v52, v53, v52 :: v_dual_cndmask_b32 v53, 0, v75, s20
    dd 0xcf249080, 0x154a0080, 0x83164982    ; 04aa0: v_dual_cndmask_b32 v130, 0, v74, s21 :: v_dual_cndmask_b32 v131, 0, v73, s22
    dd 0xcf249080, 0x17480080, 0x85184784    ; 04aac: v_dual_cndmask_b32 v132, 0, v72, s23 :: v_dual_cndmask_b32 v133, 0, v71, s24
    dd 0xcf249080, 0x19460080, 0x871a4586    ; 04ab8: v_dual_cndmask_b32 v134, 0, v70, s25 :: v_dual_cndmask_b32 v135, 0, v69, s26
    dd 0xcf249080, 0x1b440080, 0x4b1c4b88    ; 04ac4: v_dual_cndmask_b32 v136, 0, v68, s27 :: v_dual_cndmask_b32 v75, 0, v75, s28
    dd 0xcf249080, 0x1d4a0080, 0x491e494a    ; 04ad0: v_dual_cndmask_b32 v74, 0, v74, s29 :: v_dual_cndmask_b32 v73, 0, v73, s30
    dd 0xcf249080, 0x1f480080, 0x47214748    ; 04adc: v_dual_cndmask_b32 v72, 0, v72, s31 :: v_dual_cndmask_b32 v71, 0, v71, s33
    dd 0xcf249080, 0x22460080, 0x45234546    ; 04ae8: v_dual_cndmask_b32 v70, 0, v70, s34 :: v_dual_cndmask_b32 v69, 0, v69, s35
    dd 0xcf250080, 0x24440159, 0x59005a44    ; 04af4: v_dual_cndmask_b32 v68, 0, v68, s36 :: v_dual_add_nc_u32 v89, v89, v90
    dd 0xd6550050, 0x054ea550    ; 04b00: v_add3_u32 v80, v80, v82, v83
    dd 0xd6550002, 0x041e3102    ; 04b08: v_add3_u32 v2, v2, v24, v7
    dd 0xd6550001, 0x04462101    ; 04b10: v_add3_u32 v1, v1, v16, v17
    dd 0xcf410154, 0x00550109, 0x08000807    ; 04b18: v_dual_add_nc_u32 v7, v84, v85 :: v_dual_add_nc_u32 v8, v9, v8
    dd 0x4a12c963    ; 04b24: v_add_nc_u32_e32 v9, v99, v100
    dd 0xd6550010, 0x049e4d24    ; 04b28: v_add3_u32 v16, v36, v38, v39
    dd 0x4a22d76a    ; 04b30: v_add_nc_u32_e32 v17, v106, v107
    dd 0xd6550014, 0x045e2d14    ; 04b34: v_add3_u32 v20, v20, v22, v23
    dd 0x4a2ce571    ; 04b3c: v_add_nc_u32_e32 v22, v113, v114
    dd 0x4a2e592d    ; 04b40: v_add_nc_u32_e32 v23, v45, v44
    dd 0x4a30f579    ; 04b44: v_add_nc_u32_e32 v24, v121, v122
    dd 0xd6550024, 0x04fe7d3c    ; 04b48: v_add3_u32 v36, v60, v62, v63
    dd 0x4a4d0380    ; 04b50: v_add_nc_u32_e32 v38, v128, v129
    dd 0xd6550027, 0x04de6d34    ; 04b54: v_add3_u32 v39, v52, v54, v55
    dd 0x4a591187    ; 04b5c: v_add_nc_u32_e32 v44, v135, v136
    dd 0x4a5a8945    ; 04b60: v_add_nc_u32_e32 v45, v69, v68
    dd 0xd6550034, 0x055eb159    ; 04b64: v_add3_u32 v52, v89, v88, v87
    dd 0xd6550036, 0x05369950    ; 04b6c: v_add3_u32 v54, v80, v76, v77
    dd 0xd6550002, 0x04160d02    ; 04b74: v_add3_u32 v2, v2, v6, v5
    dd 0xd6550001, 0x044e2501    ; 04b7c: v_add3_u32 v1, v1, v18, v19
    dd 0xd6550003, 0x040e3f07    ; 04b84: v_add3_u32 v3, v7, v31, v3
    dd 0xd6550005, 0x042e1508    ; 04b8c: v_add3_u32 v5, v8, v10, v11
    dd 0xd6550006, 0x0586c509    ; 04b94: v_add3_u32 v6, v9, v98, v97
    dd 0xd6550007, 0x04a65110    ; 04b9c: v_add3_u32 v7, v16, v40, v41
    dd 0xd6550008, 0x05a2d311    ; 04ba4: v_add3_u32 v8, v17, v105, v104
    dd 0xd6550009, 0x04864114    ; 04bac: v_add3_u32 v9, v20, v32, v33
    dd 0xd655000a, 0x05bee116    ; 04bb4: v_add3_u32 v10, v22, v112, v111
    dd 0xd655000b, 0x04be5d17    ; 04bbc: v_add3_u32 v11, v23, v46, v47
    dd 0xd6550010, 0x05def118    ; 04bc4: v_add3_u32 v16, v24, v120, v119
    dd 0xd6550011, 0x05068124    ; 04bcc: v_add3_u32 v17, v36, v64, v65
    dd 0xd6550012, 0x05faff26    ; 04bd4: v_add3_u32 v18, v38, v127, v126
    dd 0xd6550013, 0x04e67127    ; 04bdc: v_add3_u32 v19, v39, v56, v57
    dd 0xd6550014, 0x06170d2c    ; 04be4: v_add3_u32 v20, v44, v134, v133
    dd 0xd6550016, 0x051e8d2d    ; 04bec: v_add3_u32 v22, v45, v70, v71
    dd 0xd6550017, 0x0572bb34    ; 04bf4: v_add3_u32 v23, v52, v93, v92
    dd 0xd6550018, 0x053e9d36    ; 04bfc: v_add3_u32 v24, v54, v78, v79
    dd 0x363e02ff, 0x00ff00ff    ; 04c04: v_and_b32_e32 v31, 0xff00ff, v1
    dd 0xbe8300ff, 0x00ff00ff    ; 04c0c: s_mov_b32 s3, 0xff00ff
    dd 0xbf870009    ; 04c14: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf552088, 0x00010003, 0x20400201    ; 04c18: v_dual_lshrrev_b32 v1, 8, v1 :: v_dual_bitop2_b32 v32, s3, v2 bitop3:0x40
    dd 0x32040488    ; 04c24: v_lshrrev_b32_e32 v2, 8, v2
    dd 0xd6550003, 0x04723b03    ; 04c28: v_add3_u32 v3, v3, v29, v28
    dd 0xd6550005, 0x04361905    ; 04c30: v_add3_u32 v5, v5, v12, v13
    dd 0xd6550006, 0x057ec106    ; 04c38: v_add3_u32 v6, v6, v96, v95
    dd 0xd6550007, 0x04ae5507    ; 04c40: v_add3_u32 v7, v7, v42, v43
    dd 0xd6550008, 0x059acf08    ; 04c48: v_add3_u32 v8, v8, v103, v102
    dd 0xd6550009, 0x048e4509    ; 04c50: v_add3_u32 v9, v9, v34, v35
    dd 0xd655000a, 0x05b6dd0a    ; 04c58: v_add3_u32 v10, v10, v110, v109
    dd 0xd655000b, 0x04c6610b    ; 04c60: v_add3_u32 v11, v11, v48, v49
    dd 0xd655000c, 0x05d6ed10    ; 04c68: v_add3_u32 v12, v16, v118, v117
    dd 0xd655000d, 0x050e8511    ; 04c70: v_add3_u32 v13, v17, v66, v67
    dd 0xd6550010, 0x05f2fb12    ; 04c78: v_add3_u32 v16, v18, v125, v124
    dd 0xd6550011, 0x04ee7513    ; 04c80: v_add3_u32 v17, v19, v58, v59
    dd 0xd6550012, 0x060f0914    ; 04c88: v_add3_u32 v18, v20, v132, v131
    dd 0xd6550013, 0x05269116    ; 04c90: v_add3_u32 v19, v22, v72, v73
    dd 0xd6550014, 0x055ab717    ; 04c98: v_add3_u32 v20, v23, v91, v86
    dd 0xbe8300ff, 0x00ff00ff    ; 04ca0: s_mov_b32 s3, 0xff00ff
    dd 0xbf870009    ; 04ca8: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf552088, 0x00180003, 0x16401817    ; 04cac: v_dual_lshrrev_b32 v23, 8, v24 :: v_dual_bitop2_b32 v22, s3, v24 bitop3:0x40
    dd 0x363002ff, 0x00ff00ff    ; 04cb8: v_and_b32_e32 v24, 0xff00ff, v1
    dd 0x360404ff, 0x00ff00ff    ; 04cc0: v_and_b32_e32 v2, 0xff00ff, v2
    dd 0xd6550003, 0x04123303    ; 04cc8: v_add3_u32 v3, v3, v25, v4
    dd 0xd6550004, 0x043e1d05    ; 04cd0: v_add3_u32 v4, v5, v14, v15
    dd 0xd6550005, 0x0546bd06    ; 04cd8: v_add3_u32 v5, v6, v94, v81
    dd 0x360c0eff, 0x00ff00ff    ; 04ce0: v_and_b32_e32 v6, 0xff00ff, v7
    dd 0x320e0e88    ; 04ce8: v_lshrrev_b32_e32 v7, 8, v7
    dd 0xd6550008, 0x0496cb08    ; 04cec: v_add3_u32 v8, v8, v101, v37
    dd 0x361c12ff, 0x00ff00ff    ; 04cf4: v_and_b32_e32 v14, 0xff00ff, v9
    dd 0x32121288    ; 04cfc: v_lshrrev_b32_e32 v9, 8, v9
    dd 0xd655000a, 0x0456d90a    ; 04d00: v_add3_u32 v10, v10, v108, v21
    dd 0xd655000b, 0x04ce650b    ; 04d08: v_add3_u32 v11, v11, v50, v51
    dd 0xd655000c, 0x05cee90c    ; 04d10: v_add3_u32 v12, v12, v116, v115
    dd 0x361e1aff, 0x00ff00ff    ; 04d18: v_and_b32_e32 v15, 0xff00ff, v13
    dd 0x321a1a88    ; 04d20: v_lshrrev_b32_e32 v13, 8, v13
    dd 0xd6550010, 0x04f6f710    ; 04d24: v_add3_u32 v16, v16, v123, v61
    dd 0x362a22ff, 0x00ff00ff    ; 04d2c: v_and_b32_e32 v21, 0xff00ff, v17
    dd 0x32222288    ; 04d34: v_lshrrev_b32_e32 v17, 8, v17
    dd 0xd6550001, 0x04d70512    ; 04d38: v_add3_u32 v1, v18, v130, v53
    dd 0xd655002d, 0x052e9513    ; 04d40: v_add3_u32 v45, v19, v74, v75
    dd 0x36242eff, 0x00ff00ff    ; 04d48: v_and_b32_e32 v18, 0xff00ff, v23
    dd 0x362628ff, 0x00ff00ff    ; 04d50: v_and_b32_e32 v19, 0xff00ff, v20
    dd 0x32282888    ; 04d58: v_lshrrev_b32_e32 v20, 8, v20
    dd 0x362e08ff, 0x00ff00ff    ; 04d5c: v_and_b32_e32 v23, 0xff00ff, v4
    dd 0xbe8300ff, 0x00ff00ff    ; 04d64: s_mov_b32 s3, 0xff00ff
    dd 0xbf870009    ; 04d6c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf552088, 0x00040003, 0x19400304    ; 04d70: v_dual_lshrrev_b32 v4, 8, v4 :: v_dual_bitop2_b32 v25, s3, v3 bitop3:0x40
    dd 0x32060688    ; 04d7c: v_lshrrev_b32_e32 v3, 8, v3
    dd 0x360e0eff, 0x00ff00ff    ; 04d80: v_and_b32_e32 v7, 0xff00ff, v7
    dd 0x36420aff, 0x00ff00ff    ; 04d88: v_and_b32_e32 v33, 0xff00ff, v5
    dd 0x320a0a88    ; 04d90: v_lshrrev_b32_e32 v5, 8, v5
    dd 0x361212ff, 0x00ff00ff    ; 04d94: v_and_b32_e32 v9, 0xff00ff, v9
    dd 0x364410ff, 0x00ff00ff    ; 04d9c: v_and_b32_e32 v34, 0xff00ff, v8
    dd 0xbe8300ff, 0x00ff00ff    ; 04da4: s_mov_b32 s3, 0xff00ff
    dd 0xbf8704a9    ; 04dac: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf552088, 0x00080003, 0x1d400b08    ; 04db0: v_dual_lshrrev_b32 v8, 8, v8 :: v_dual_bitop2_b32 v29, s3, v11 bitop3:0x40
    dd 0xbe8300ff, 0x00ff00ff    ; 04dbc: s_mov_b32 s3, 0xff00ff
    dd 0xcf552088, 0x000b0003, 0x23400a0b    ; 04dc4: v_dual_lshrrev_b32 v11, 8, v11 :: v_dual_bitop2_b32 v35, s3, v10 bitop3:0x40
    dd 0xbe8300ff, 0x00ff00ff    ; 04dd0: s_mov_b32 s3, 0xff00ff
    dd 0xbf870009    ; 04dd8: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf552088, 0x000a0003, 0x0d400d0a    ; 04ddc: v_dual_lshrrev_b32 v10, 8, v10 :: v_dual_bitop2_b32 v13, s3, v13 bitop3:0x40
    dd 0x364818ff, 0x00ff00ff    ; 04de8: v_and_b32_e32 v36, 0xff00ff, v12
    dd 0xcf550088, 0x000c0115, 0x2f000f0c    ; 04df0: v_dual_lshrrev_b32 v12, 8, v12 :: v_dual_add_nc_u32 v47, v21, v15
    dd 0x361e22ff, 0x00ff00ff    ; 04dfc: v_and_b32_e32 v15, 0xff00ff, v17
    dd 0x362220ff, 0x00ff00ff    ; 04e04: v_and_b32_e32 v17, 0xff00ff, v16
    dd 0x32202088    ; 04e0c: v_lshrrev_b32_e32 v16, 8, v16
    dd 0x362828ff, 0x00ff00ff    ; 04e10: v_and_b32_e32 v20, 0xff00ff, v20
    dd 0xd655001c, 0x045a3f17    ; 04e18: v_add3_u32 v28, v23, v31, v22
    dd 0x360808ff, 0x00ff00ff    ; 04e20: v_and_b32_e32 v4, 0xff00ff, v4
    dd 0xd655001f, 0x044e4119    ; 04e28: v_add3_u32 v31, v25, v32, v19
    dd 0x360606ff, 0x00ff00ff    ; 04e30: v_and_b32_e32 v3, 0xff00ff, v3
    dd 0x360a0aff, 0x00ff00ff    ; 04e38: v_and_b32_e32 v5, 0xff00ff, v5
    dd 0x361010ff, 0x00ff00ff    ; 04e40: v_and_b32_e32 v8, 0xff00ff, v8
    dd 0xd655001d, 0x04760d0e    ; 04e48: v_add3_u32 v29, v14, v6, v29
    dd 0x360c16ff, 0x00ff00ff    ; 04e50: v_and_b32_e32 v6, 0xff00ff, v11
    dd 0xd6550021, 0x048e4322    ; 04e58: v_add3_u32 v33, v34, v33, v35
    dd 0x361414ff, 0x00ff00ff    ; 04e60: v_and_b32_e32 v10, 0xff00ff, v10
    dd 0x361618ff, 0x00ff00ff    ; 04e68: v_and_b32_e32 v11, 0xff00ff, v12
    dd 0xcf41010f, 0x000d0111, 0x2000242e    ; 04e70: v_dual_add_nc_u32 v46, v15, v13 :: v_dual_add_nc_u32 v32, v17, v36
    dd 0x361820ff, 0x00ff00ff    ; 04e7c: v_and_b32_e32 v12, 0xff00ff, v16
    dd 0xd6550023, 0x044a3104    ; 04e84: v_add3_u32 v35, v4, v24, v18
    dd 0xd6550027, 0x04520503    ; 04e8c: v_add3_u32 v39, v3, v2, v20
    dd 0xd6550025, 0x041a0f09    ; 04e94: v_add3_u32 v37, v9, v7, v6
    dd 0xd6550028, 0x042a0b08    ; 04e9c: v_add3_u32 v40, v8, v5, v10
    dd 0x4a48170c    ; 04ea4: v_add_nc_u32_e32 v36, v12, v11
    dd 0x365238ff, 0x0000ffff    ; 04ea8: v_and_b32_e32 v41, 0xffff, v28
    dd 0xcf208080, 0x00000080, 0x22000026    ; 04eb0: v_dual_mov_b32 v38, 0 :: v_dual_mov_b32 v34, 0
    dd 0xbf870122    ; 04ebc: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xca200080, 0x0302528f    ; 04ec0: v_dual_mov_b32 v3, 0 :: v_dual_add_nc_u32 v2, 15, v41
    dd 0x7c9252ff, 0x00000070    ; 04ec8: v_cmp_lt_u32_e32 vcc_lo, 0x70, v41
    dd 0x32040484    ; 04ed0: v_lshrrev_b32_e32 v2, 4, v2
    dd 0xbe84007e    ; 04ed4: s_mov_b32 s4, exec_lo
    dd 0x7d9852ff, 0x00000071    ; 04ed8: v_cmpx_gt_u32_e32 0x71, v41
    dd 0xbfa50011    ; 04ee0: s_cbranch_execz 17
    dd 0xca100080, 0x03220080    ; 04ee4: v_dual_mov_b32 v3, 0 :: v_dual_mov_b32 v34, 0
    dd 0xbe85007e    ; 04eec: s_mov_b32 s5, exec_lo
    dd 0x7d9852b1    ; 04ef0: v_cmpx_gt_u32_e32 49, v41
    dd 0xd4490003, 0x02025290    ; 04ef4: v_cmp_lt_u32_e64 s3, 16, v41
    dd 0xbf870001    ; 04efc: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd5010022, 0x000e0480    ; 04f00: v_cndmask_b32_e64 v34, 0, v2, s3
    dd 0xd5010003, 0x000d0102    ; 04f08: v_cndmask_b32_e64 v3, v2, 0, s3
    dd 0x7e040280    ; 04f10: v_mov_b32_e32 v2, 0
    dd 0x8c7e057e    ; 04f14: s_or_b32 exec_lo, exec_lo, s5
    dd 0xbf870001    ; 04f18: s_delay_alu instid0(VALU_DEP_1)
    dd 0xcf208102, 0x00000080, 0x02000026    ; 04f1c: v_dual_mov_b32 v38, v2 :: v_dual_mov_b32 v2, 0
    dd 0x8c7e047e    ; 04f28: s_or_b32 exec_lo, exec_lo, s4
    dd 0x365446ff, 0x0000ffff    ; 04f2c: v_and_b32_e32 v42, 0xffff, v35
    dd 0xbf870121    ; 04f34: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x4a08548f    ; 04f38: v_add_nc_u32_e32 v4, 15, v42
    dd 0xd4490003, 0x020254ff, 0x00000070    ; 04f3c: v_cmp_lt_u32_e64 s3, 0x70, v42
    dd 0x32080884    ; 04f48: v_lshrrev_b32_e32 v4, 4, v4
    dd 0xbe85007e    ; 04f4c: s_mov_b32 s5, exec_lo
    dd 0x7d9854ff, 0x00000071    ; 04f50: v_cmpx_gt_u32_e32 0x71, v42
    dd 0x8d05057e    ; 04f58: s_xor_b32 s5, exec_lo, s5
    dd 0xbfa50016    ; 04f5c: s_cbranch_execz 22
    dd 0xbe86007e    ; 04f60: s_mov_b32 s6, exec_lo
    dd 0x7d9854b1    ; 04f64: v_cmpx_gt_u32_e32 49, v42
    dd 0x8d06067e    ; 04f68: s_xor_b32 s6, exec_lo, s6
    dd 0xbfa5000d    ; 04f6c: s_cbranch_execz 13
    dd 0xd44c0004, 0x02025491    ; 04f70: v_cmp_gt_u32_e64 s4, 17, v42
    dd 0xbe872004    ; 04f78: s_and_saveexec_b32 s7, s4
    dd 0xbf870009    ; 04f7c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8d04077e    ; 04f80: s_xor_b32 s4, exec_lo, s7
    dd 0x4a200903    ; 04f84: v_add_nc_u32_e32 v16, v3, v4
    dd 0xbe842204    ; 04f88: s_or_saveexec_b32 s4, s4
    dd 0x7e1e0303    ; 04f8c: v_mov_b32_e32 v15, v3
    dd 0x8d7e047e    ; 04f90: s_xor_b32 exec_lo, exec_lo, s4
    dd 0xca100122, 0x0f100103    ; 04f94: v_dual_mov_b32 v15, v34 :: v_dual_mov_b32 v16, v3
    dd 0x4a440922    ; 04f9c: v_add_nc_u32_e32 v34, v34, v4
    dd 0x8c7e047e    ; 04fa0: s_or_b32 exec_lo, exec_lo, s4
    dd 0xbe843006    ; 04fa4: s_and_not1_saveexec_b32 s4, s6
    dd 0xca100126, 0x0f100103    ; 04fa8: v_dual_mov_b32 v15, v38 :: v_dual_mov_b32 v16, v3
    dd 0x4a4c0926    ; 04fb0: v_add_nc_u32_e32 v38, v38, v4
    dd 0x8c7e047e    ; 04fb4: s_or_b32 exec_lo, exec_lo, s4
    dd 0xbe842205    ; 04fb8: s_or_saveexec_b32 s4, s5
    dd 0x7e560302    ; 04fbc: v_mov_b32_e32 v43, v2
    dd 0x8d7e047e    ; 04fc0: s_xor_b32 exec_lo, exec_lo, s4
    dd 0xca200103, 0x102a0902    ; 04fc4: v_dual_mov_b32 v16, v3 :: v_dual_add_nc_u32 v43, v2, v4
    dd 0x7e1e0302    ; 04fcc: v_mov_b32_e32 v15, v2
    dd 0x8c7e047e    ; 04fd0: s_or_b32 exec_lo, exec_lo, s4
    dd 0xca2a0080, 0x0e103890    ; 04fd4: v_dual_mov_b32 v14, 0 :: v_dual_lshrrev_b32 v17, 16, v28
    dd 0xd4490004, 0x020238ff, 0x0070ffff    ; 04fdc: v_cmp_lt_u32_e64 s4, 0x70ffff, v28
    dd 0xbf870092    ; 04fe8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a22228f    ; 04fec: v_add_nc_u32_e32 v17, 15, v17
    dd 0x32602284    ; 04ff0: v_lshrrev_b32_e32 v48, 4, v17
    dd 0xbe86007e    ; 04ff4: s_mov_b32 s6, exec_lo
    dd 0x7d9838ff, 0x00710000    ; 04ff8: v_cmpx_gt_u32_e32 0x710000, v28
    dd 0x8d06067e    ; 05000: s_xor_b32 s6, exec_lo, s6
    dd 0xbfa5002d    ; 05004: s_cbranch_execz 45
    dd 0xbe87007e    ; 05008: s_mov_b32 s7, exec_lo
    dd 0x7d9838ff, 0x00310000    ; 0500c: v_cmpx_gt_u32_e32 0x310000, v28
    dd 0x8d07077e    ; 05014: s_xor_b32 s7, exec_lo, s7
    dd 0xbfa5001b    ; 05018: s_cbranch_execz 27
    dd 0xd44c0005, 0x020238ff, 0x00110000    ; 0501c: v_cmp_gt_u32_e64 s5, 0x110000, v28
    dd 0xbe882005    ; 05028: s_and_saveexec_b32 s8, s5
    dd 0xbf870009    ; 0502c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8d05087e    ; 05030: s_xor_b32 s5, exec_lo, s8
    dd 0xbfa50007    ; 05034: s_cbranch_execz 7
    dd 0x4a586110    ; 05038: v_add_nc_u32_e32 v44, v16, v48
    dd 0x7e043b0e    ; 0503c: v_mov_b64_e32 v[2:3], v[14:15]
    dd 0x7e083b10    ; 05040: v_mov_b64_e32 v[4:5], v[16:17]
    dd 0x7e0c3b12    ; 05044: v_mov_b64_e32 v[6:7], v[18:19]
    dd 0x7e103b14    ; 05048: v_mov_b64_e32 v[8:9], v[20:21]
    dd 0x7e143b16    ; 0504c: v_mov_b64_e32 v[10:11], v[22:23]
    dd 0x7e183b18    ; 05050: v_mov_b64_e32 v[12:13], v[24:25]
    dd 0xbe853005    ; 05054: s_and_not1_saveexec_b32 s5, s5
    dd 0xbfa5000a    ; 05058: s_cbranch_execz 10
    dd 0x7e043b0e    ; 0505c: v_mov_b64_e32 v[2:3], v[14:15]
    dd 0x7e083b10    ; 05060: v_mov_b64_e32 v[4:5], v[16:17]
    dd 0x7e0c3b12    ; 05064: v_mov_b64_e32 v[6:7], v[18:19]
    dd 0x7e103b14    ; 05068: v_mov_b64_e32 v[8:9], v[20:21]
    dd 0x7e143b16    ; 0506c: v_mov_b64_e32 v[10:11], v[22:23]
    dd 0x7e183b18    ; 05070: v_mov_b64_e32 v[12:13], v[24:25]
    dd 0xcf208110, 0x00000122, 0x0400002c    ; 05074: v_dual_mov_b32 v44, v16 :: v_dual_mov_b32 v4, v34
    dd 0x4a446122    ; 05080: v_add_nc_u32_e32 v34, v34, v48
    dd 0x8c7e057e    ; 05084: s_or_b32 exec_lo, exec_lo, s5
    dd 0xbe853007    ; 05088: s_and_not1_saveexec_b32 s5, s7
    dd 0xbfa5000a    ; 0508c: s_cbranch_execz 10
    dd 0x7e043b0e    ; 05090: v_mov_b64_e32 v[2:3], v[14:15]
    dd 0x7e083b10    ; 05094: v_mov_b64_e32 v[4:5], v[16:17]
    dd 0x7e0c3b12    ; 05098: v_mov_b64_e32 v[6:7], v[18:19]
    dd 0x7e103b14    ; 0509c: v_mov_b64_e32 v[8:9], v[20:21]
    dd 0x7e143b16    ; 050a0: v_mov_b64_e32 v[10:11], v[22:23]
    dd 0x7e183b18    ; 050a4: v_mov_b64_e32 v[12:13], v[24:25]
    dd 0xcf208110, 0x00000126, 0x0400002c    ; 050a8: v_dual_mov_b32 v44, v16 :: v_dual_mov_b32 v4, v38
    dd 0x4a4c6126    ; 050b4: v_add_nc_u32_e32 v38, v38, v48
    dd 0x8c7e057e    ; 050b8: s_or_b32 exec_lo, exec_lo, s5
    dd 0xbe853006    ; 050bc: s_and_not1_saveexec_b32 s5, s6
    dd 0xbfa5000a    ; 050c0: s_cbranch_execz 10
    dd 0x7e043b0e    ; 050c4: v_mov_b64_e32 v[2:3], v[14:15]
    dd 0x7e083b10    ; 050c8: v_mov_b64_e32 v[4:5], v[16:17]
    dd 0x7e0c3b12    ; 050cc: v_mov_b64_e32 v[6:7], v[18:19]
    dd 0x7e103b14    ; 050d0: v_mov_b64_e32 v[8:9], v[20:21]
    dd 0x7e143b16    ; 050d4: v_mov_b64_e32 v[10:11], v[22:23]
    dd 0x7e183b18    ; 050d8: v_mov_b64_e32 v[12:13], v[24:25]
    dd 0xcf208110, 0x0000012b, 0x0400002c    ; 050dc: v_dual_mov_b32 v44, v16 :: v_dual_mov_b32 v4, v43
    dd 0x4a56612b    ; 050e8: v_add_nc_u32_e32 v43, v43, v48
    dd 0x8c7e057e    ; 050ec: s_or_b32 exec_lo, exec_lo, s5
    dd 0x321c4690    ; 050f0: v_lshrrev_b32_e32 v14, 16, v35
    dd 0xd4490005, 0x020246ff, 0x0070ffff    ; 050f4: v_cmp_lt_u32_e64 s5, 0x70ffff, v35
    dd 0xbf870092    ; 05100: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a1c1c8f    ; 05104: v_add_nc_u32_e32 v14, 15, v14
    dd 0x321c1c84    ; 05108: v_lshrrev_b32_e32 v14, 4, v14
    dd 0xbe87007e    ; 0510c: s_mov_b32 s7, exec_lo
    dd 0x7d9846ff, 0x00710000    ; 05110: v_cmpx_gt_u32_e32 0x710000, v35
    dd 0x8d07077e    ; 05118: s_xor_b32 s7, exec_lo, s7
    dd 0xbfa50015    ; 0511c: s_cbranch_execz 21
    dd 0xbe88007e    ; 05120: s_mov_b32 s8, exec_lo
    dd 0x7d9846ff, 0x00310000    ; 05124: v_cmpx_gt_u32_e32 0x310000, v35
    dd 0x8d08087e    ; 0512c: s_xor_b32 s8, exec_lo, s8
    dd 0xbfa5000c    ; 05130: s_cbranch_execz 12
    dd 0xd44c0006, 0x020246ff, 0x00110000    ; 05134: v_cmp_gt_u32_e64 s6, 0x110000, v35
    dd 0xbe892006    ; 05140: s_and_saveexec_b32 s9, s6
    dd 0xbf870009    ; 05144: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8d06097e    ; 05148: s_xor_b32 s6, exec_lo, s9
    dd 0xca20012c, 0x052c1d2c    ; 0514c: v_dual_mov_b32 v5, v44 :: v_dual_add_nc_u32 v44, v44, v14
    dd 0xbe863006    ; 05154: s_and_not1_saveexec_b32 s6, s6
    dd 0xca200122, 0x05221d22    ; 05158: v_dual_mov_b32 v5, v34 :: v_dual_add_nc_u32 v34, v34, v14
    dd 0x8c7e067e    ; 05160: s_or_b32 exec_lo, exec_lo, s6
    dd 0xbe863008    ; 05164: s_and_not1_saveexec_b32 s6, s8
    dd 0xca200126, 0x05261d26    ; 05168: v_dual_mov_b32 v5, v38 :: v_dual_add_nc_u32 v38, v38, v14
    dd 0x8c7e067e    ; 05170: s_or_b32 exec_lo, exec_lo, s6
    dd 0xbe863007    ; 05174: s_and_not1_saveexec_b32 s6, s7
    dd 0xcf21012b, 0x0000012b, 0x2b000e05    ; 05178: v_dual_mov_b32 v5, v43 :: v_dual_add_nc_u32 v43, v43, v14
    dd 0x8c7e067e    ; 05184: s_or_b32 exec_lo, exec_lo, s6
    dd 0x361c3aff, 0x0000ffff    ; 05188: v_and_b32_e32 v14, 0xffff, v29
    dd 0xbf870121    ; 05190: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x4a1e1c8f    ; 05194: v_add_nc_u32_e32 v15, 15, v14
    dd 0xd4490006, 0x02021cff, 0x00000070    ; 05198: v_cmp_lt_u32_e64 s6, 0x70, v14
    dd 0x321e1e84    ; 051a4: v_lshrrev_b32_e32 v15, 4, v15
    dd 0xbe88007e    ; 051a8: s_mov_b32 s8, exec_lo
    dd 0x7d981cff, 0x00000071    ; 051ac: v_cmpx_gt_u32_e32 0x71, v14
    dd 0x8d08087e    ; 051b4: s_xor_b32 s8, exec_lo, s8
    dd 0xbfa50016    ; 051b8: s_cbranch_execz 22
    dd 0xbe89007e    ; 051bc: s_mov_b32 s9, exec_lo
    dd 0x7d981cb1    ; 051c0: v_cmpx_gt_u32_e32 49, v14
    dd 0x8d09097e    ; 051c4: s_xor_b32 s9, exec_lo, s9
    dd 0xbfa5000d    ; 051c8: s_cbranch_execz 13
    dd 0xd44c0007, 0x02021c91    ; 051cc: v_cmp_gt_u32_e64 s7, 17, v14
    dd 0xbe8a2007    ; 051d4: s_and_saveexec_b32 s10, s7
    dd 0xbf870009    ; 051d8: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8d070a7e    ; 051dc: s_xor_b32 s7, exec_lo, s10
    dd 0xcf21012c, 0x0000012c, 0x2c000f06    ; 051e0: v_dual_mov_b32 v6, v44 :: v_dual_add_nc_u32 v44, v44, v15
    dd 0xbe873007    ; 051ec: s_and_not1_saveexec_b32 s7, s7
    dd 0xcf210122, 0x00000122, 0x22000f06    ; 051f0: v_dual_mov_b32 v6, v34 :: v_dual_add_nc_u32 v34, v34, v15
    dd 0x8c7e077e    ; 051fc: s_or_b32 exec_lo, exec_lo, s7
    dd 0xbe873009    ; 05200: s_and_not1_saveexec_b32 s7, s9
    dd 0xcf210126, 0x00000126, 0x26000f06    ; 05204: v_dual_mov_b32 v6, v38 :: v_dual_add_nc_u32 v38, v38, v15
    dd 0x8c7e077e    ; 05210: s_or_b32 exec_lo, exec_lo, s7
    dd 0xbe873008    ; 05214: s_and_not1_saveexec_b32 s7, s8
    dd 0xca20012b, 0x062a1f2b    ; 05218: v_dual_mov_b32 v6, v43 :: v_dual_add_nc_u32 v43, v43, v15
    dd 0x8c7e077e    ; 05220: s_or_b32 exec_lo, exec_lo, s7
    dd 0x361e4aff, 0x0000ffff    ; 05224: v_and_b32_e32 v15, 0xffff, v37
    dd 0xbf870121    ; 0522c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x4a201e8f    ; 05230: v_add_nc_u32_e32 v16, 15, v15
    dd 0xd4490007, 0x02021eff, 0x00000070    ; 05234: v_cmp_lt_u32_e64 s7, 0x70, v15
    dd 0x32202084    ; 05240: v_lshrrev_b32_e32 v16, 4, v16
    dd 0xbe89007e    ; 05244: s_mov_b32 s9, exec_lo
    dd 0x7d981eff, 0x00000071    ; 05248: v_cmpx_gt_u32_e32 0x71, v15
    dd 0x8d09097e    ; 05250: s_xor_b32 s9, exec_lo, s9
    dd 0xbfa50013    ; 05254: s_cbranch_execz 19
    dd 0xbe8a007e    ; 05258: s_mov_b32 s10, exec_lo
    dd 0x7d981eb1    ; 0525c: v_cmpx_gt_u32_e32 49, v15
    dd 0x8d0a0a7e    ; 05260: s_xor_b32 s10, exec_lo, s10
    dd 0xbfa5000b    ; 05264: s_cbranch_execz 11
    dd 0xd44c0008, 0x02021e91    ; 05268: v_cmp_gt_u32_e64 s8, 17, v15
    dd 0xbe8b2008    ; 05270: s_and_saveexec_b32 s11, s8
    dd 0xbf870009    ; 05274: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8d080b7e    ; 05278: s_xor_b32 s8, exec_lo, s11
    dd 0xca20012c, 0x072c212c    ; 0527c: v_dual_mov_b32 v7, v44 :: v_dual_add_nc_u32 v44, v44, v16
    dd 0xbe883008    ; 05284: s_and_not1_saveexec_b32 s8, s8
    dd 0xca200122, 0x07222122    ; 05288: v_dual_mov_b32 v7, v34 :: v_dual_add_nc_u32 v34, v34, v16
    dd 0x8c7e087e    ; 05290: s_or_b32 exec_lo, exec_lo, s8
    dd 0xbe88300a    ; 05294: s_and_not1_saveexec_b32 s8, s10
    dd 0xca200126, 0x07262126    ; 05298: v_dual_mov_b32 v7, v38 :: v_dual_add_nc_u32 v38, v38, v16
    dd 0x8c7e087e    ; 052a0: s_or_b32 exec_lo, exec_lo, s8
    dd 0xbe883009    ; 052a4: s_and_not1_saveexec_b32 s8, s9
    dd 0xcf21012b, 0x0000012b, 0x2b001007    ; 052a8: v_dual_mov_b32 v7, v43 :: v_dual_add_nc_u32 v43, v43, v16
    dd 0x8c7e087e    ; 052b4: s_or_b32 exec_lo, exec_lo, s8
    dd 0x32203a90    ; 052b8: v_lshrrev_b32_e32 v16, 16, v29
    dd 0xd4490008, 0x02023aff, 0x0070ffff    ; 052bc: v_cmp_lt_u32_e64 s8, 0x70ffff, v29
    dd 0xbf870092    ; 052c8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a20208f    ; 052cc: v_add_nc_u32_e32 v16, 15, v16
    dd 0x32202084    ; 052d0: v_lshrrev_b32_e32 v16, 4, v16
    dd 0xbe8a007e    ; 052d4: s_mov_b32 s10, exec_lo
    dd 0x7d983aff, 0x00710000    ; 052d8: v_cmpx_gt_u32_e32 0x710000, v29
    dd 0x8d0a0a7e    ; 052e0: s_xor_b32 s10, exec_lo, s10
    dd 0xbfa50018    ; 052e4: s_cbranch_execz 24
    dd 0xbe8b007e    ; 052e8: s_mov_b32 s11, exec_lo
    dd 0x7d983aff, 0x00310000    ; 052ec: v_cmpx_gt_u32_e32 0x310000, v29
    dd 0x8d0b0b7e    ; 052f4: s_xor_b32 s11, exec_lo, s11
    dd 0xbfa5000e    ; 052f8: s_cbranch_execz 14
    dd 0xd44c0009, 0x02023aff, 0x00110000    ; 052fc: v_cmp_gt_u32_e64 s9, 0x110000, v29
    dd 0xbe8c2009    ; 05308: s_and_saveexec_b32 s12, s9
    dd 0xbf870009    ; 0530c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8d090c7e    ; 05310: s_xor_b32 s9, exec_lo, s12
    dd 0xcf21012c, 0x0000012c, 0x2c001008    ; 05314: v_dual_mov_b32 v8, v44 :: v_dual_add_nc_u32 v44, v44, v16
    dd 0xbe893009    ; 05320: s_and_not1_saveexec_b32 s9, s9
    dd 0xcf210122, 0x00000122, 0x22001008    ; 05324: v_dual_mov_b32 v8, v34 :: v_dual_add_nc_u32 v34, v34, v16
    dd 0x8c7e097e    ; 05330: s_or_b32 exec_lo, exec_lo, s9
    dd 0xbe89300b    ; 05334: s_and_not1_saveexec_b32 s9, s11
    dd 0xcf210126, 0x00000126, 0x26001008    ; 05338: v_dual_mov_b32 v8, v38 :: v_dual_add_nc_u32 v38, v38, v16
    dd 0x8c7e097e    ; 05344: s_or_b32 exec_lo, exec_lo, s9
    dd 0xbe89300a    ; 05348: s_and_not1_saveexec_b32 s9, s10
    dd 0xca20012b, 0x082a212b    ; 0534c: v_dual_mov_b32 v8, v43 :: v_dual_add_nc_u32 v43, v43, v16
    dd 0x8c7e097e    ; 05354: s_or_b32 exec_lo, exec_lo, s9
    dd 0x32204a90    ; 05358: v_lshrrev_b32_e32 v16, 16, v37
    dd 0xd4490009, 0x02024aff, 0x0070ffff    ; 0535c: v_cmp_lt_u32_e64 s9, 0x70ffff, v37
    dd 0xbf870092    ; 05368: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a20208f    ; 0536c: v_add_nc_u32_e32 v16, 15, v16
    dd 0x32202084    ; 05370: v_lshrrev_b32_e32 v16, 4, v16
    dd 0xbe8b007e    ; 05374: s_mov_b32 s11, exec_lo
    dd 0x7d984aff, 0x00710000    ; 05378: v_cmpx_gt_u32_e32 0x710000, v37
    dd 0x8d0b0b7e    ; 05380: s_xor_b32 s11, exec_lo, s11
    dd 0xbfa50015    ; 05384: s_cbranch_execz 21
    dd 0xbe8c007e    ; 05388: s_mov_b32 s12, exec_lo
    dd 0x7d984aff, 0x00310000    ; 0538c: v_cmpx_gt_u32_e32 0x310000, v37
    dd 0x8d0c0c7e    ; 05394: s_xor_b32 s12, exec_lo, s12
    dd 0xbfa5000c    ; 05398: s_cbranch_execz 12
    dd 0xd44c000a, 0x02024aff, 0x00110000    ; 0539c: v_cmp_gt_u32_e64 s10, 0x110000, v37
    dd 0xbe8d200a    ; 053a8: s_and_saveexec_b32 s13, s10
    dd 0xbf870009    ; 053ac: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8d0a0d7e    ; 053b0: s_xor_b32 s10, exec_lo, s13
    dd 0xca20012c, 0x092c212c    ; 053b4: v_dual_mov_b32 v9, v44 :: v_dual_add_nc_u32 v44, v44, v16
    dd 0xbe8a300a    ; 053bc: s_and_not1_saveexec_b32 s10, s10
    dd 0xca200122, 0x09222122    ; 053c0: v_dual_mov_b32 v9, v34 :: v_dual_add_nc_u32 v34, v34, v16
    dd 0x8c7e0a7e    ; 053c8: s_or_b32 exec_lo, exec_lo, s10
    dd 0xbe8a300c    ; 053cc: s_and_not1_saveexec_b32 s10, s12
    dd 0xca200126, 0x09262126    ; 053d0: v_dual_mov_b32 v9, v38 :: v_dual_add_nc_u32 v38, v38, v16
    dd 0x8c7e0a7e    ; 053d8: s_or_b32 exec_lo, exec_lo, s10
    dd 0xbe8a300b    ; 053dc: s_and_not1_saveexec_b32 s10, s11
    dd 0xcf21012b, 0x0000012b, 0x2b001009    ; 053e0: v_dual_mov_b32 v9, v43 :: v_dual_add_nc_u32 v43, v43, v16
    dd 0x8c7e0a7e    ; 053ec: s_or_b32 exec_lo, exec_lo, s10
    dd 0x36205aff, 0x00ff00ff    ; 053f0: v_and_b32_e32 v16, 0xff00ff, v45
    dd 0xbf870091    ; 053f8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a20212f    ; 053fc: v_add_nc_u32_e32 v16, v47, v16
    dd 0x362220ff, 0x0000ffff    ; 05400: v_and_b32_e32 v17, 0xffff, v16
    dd 0xbf870121    ; 05408: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x4a24228f    ; 0540c: v_add_nc_u32_e32 v18, 15, v17
    dd 0xd449000a, 0x020222ff, 0x00000070    ; 05410: v_cmp_lt_u32_e64 s10, 0x70, v17
    dd 0x32242484    ; 0541c: v_lshrrev_b32_e32 v18, 4, v18
    dd 0xbe8c007e    ; 05420: s_mov_b32 s12, exec_lo
    dd 0x7d9822ff, 0x00000071    ; 05424: v_cmpx_gt_u32_e32 0x71, v17
    dd 0x8d0c0c7e    ; 0542c: s_xor_b32 s12, exec_lo, s12
    dd 0xbfa50016    ; 05430: s_cbranch_execz 22
    dd 0xbe8d007e    ; 05434: s_mov_b32 s13, exec_lo
    dd 0x7d9822b1    ; 05438: v_cmpx_gt_u32_e32 49, v17
    dd 0x8d0d0d7e    ; 0543c: s_xor_b32 s13, exec_lo, s13
    dd 0xbfa5000d    ; 05440: s_cbranch_execz 13
    dd 0xd44c000b, 0x02022291    ; 05444: v_cmp_gt_u32_e64 s11, 17, v17
    dd 0xbe8e200b    ; 0544c: s_and_saveexec_b32 s14, s11
    dd 0xbf870009    ; 05450: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8d0b0e7e    ; 05454: s_xor_b32 s11, exec_lo, s14
    dd 0xcf21012c, 0x0000012c, 0x2c00120a    ; 05458: v_dual_mov_b32 v10, v44 :: v_dual_add_nc_u32 v44, v44, v18
    dd 0xbe8b300b    ; 05464: s_and_not1_saveexec_b32 s11, s11
    dd 0xcf210122, 0x00000122, 0x2200120a    ; 05468: v_dual_mov_b32 v10, v34 :: v_dual_add_nc_u32 v34, v34, v18
    dd 0x8c7e0b7e    ; 05474: s_or_b32 exec_lo, exec_lo, s11
    dd 0xbe8b300d    ; 05478: s_and_not1_saveexec_b32 s11, s13
    dd 0xcf210126, 0x00000126, 0x2600120a    ; 0547c: v_dual_mov_b32 v10, v38 :: v_dual_add_nc_u32 v38, v38, v18
    dd 0x8c7e0b7e    ; 05488: s_or_b32 exec_lo, exec_lo, s11
    dd 0xbe8b300c    ; 0548c: s_and_not1_saveexec_b32 s11, s12
    dd 0xca20012b, 0x0a2a252b    ; 05490: v_dual_mov_b32 v10, v43 :: v_dual_add_nc_u32 v43, v43, v18
    dd 0x8c7e0b7e    ; 05498: s_or_b32 exec_lo, exec_lo, s11
    dd 0x32245a88    ; 0549c: v_lshrrev_b32_e32 v18, 8, v45
    dd 0xbf870091    ; 054a0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x362424ff, 0x00ff00ff    ; 054a4: v_and_b32_e32 v18, 0xff00ff, v18
    dd 0x4a24252e    ; 054ac: v_add_nc_u32_e32 v18, v46, v18
    dd 0xbf870091    ; 054b0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x362624ff, 0x0000ffff    ; 054b4: v_and_b32_e32 v19, 0xffff, v18
    dd 0x4a28268f    ; 054bc: v_add_nc_u32_e32 v20, 15, v19
    dd 0xd449000b, 0x020226ff, 0x00000070    ; 054c0: v_cmp_lt_u32_e64 s11, 0x70, v19
    dd 0xbf870002    ; 054cc: s_delay_alu instid0(VALU_DEP_2)
    dd 0x32282884    ; 054d0: v_lshrrev_b32_e32 v20, 4, v20
    dd 0xbe8d007e    ; 054d4: s_mov_b32 s13, exec_lo
    dd 0x7d9826ff, 0x00000071    ; 054d8: v_cmpx_gt_u32_e32 0x71, v19
    dd 0x8d0d0d7e    ; 054e0: s_xor_b32 s13, exec_lo, s13
    dd 0xbfa50013    ; 054e4: s_cbranch_execz 19
    dd 0xbe8e007e    ; 054e8: s_mov_b32 s14, exec_lo
    dd 0x7d9826b1    ; 054ec: v_cmpx_gt_u32_e32 49, v19
    dd 0x8d0e0e7e    ; 054f0: s_xor_b32 s14, exec_lo, s14
    dd 0xbfa5000b    ; 054f4: s_cbranch_execz 11
    dd 0xd44c000c, 0x02022691    ; 054f8: v_cmp_gt_u32_e64 s12, 17, v19
    dd 0xbe8f200c    ; 05500: s_and_saveexec_b32 s15, s12
    dd 0xbf870009    ; 05504: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8d0c0f7e    ; 05508: s_xor_b32 s12, exec_lo, s15
    dd 0xca20012c, 0x0b2c292c    ; 0550c: v_dual_mov_b32 v11, v44 :: v_dual_add_nc_u32 v44, v44, v20
    dd 0xbe8c300c    ; 05514: s_and_not1_saveexec_b32 s12, s12
    dd 0xca200122, 0x0b222922    ; 05518: v_dual_mov_b32 v11, v34 :: v_dual_add_nc_u32 v34, v34, v20
    dd 0x8c7e0c7e    ; 05520: s_or_b32 exec_lo, exec_lo, s12
    dd 0xbe8c300e    ; 05524: s_and_not1_saveexec_b32 s12, s14
    dd 0xca200126, 0x0b262926    ; 05528: v_dual_mov_b32 v11, v38 :: v_dual_add_nc_u32 v38, v38, v20
    dd 0x8c7e0c7e    ; 05530: s_or_b32 exec_lo, exec_lo, s12
    dd 0xbe8c300d    ; 05534: s_and_not1_saveexec_b32 s12, s13
    dd 0xcf21012b, 0x0000012b, 0x2b00140b    ; 05538: v_dual_mov_b32 v11, v43 :: v_dual_add_nc_u32 v43, v43, v20
    dd 0x8c7e0c7e    ; 05544: s_or_b32 exec_lo, exec_lo, s12
    dd 0x32282090    ; 05548: v_lshrrev_b32_e32 v20, 16, v16
    dd 0xd449000c, 0x020220ff, 0x0070ffff    ; 0554c: v_cmp_lt_u32_e64 s12, 0x70ffff, v16
    dd 0xbf870092    ; 05558: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a28288f    ; 0555c: v_add_nc_u32_e32 v20, 15, v20
    dd 0x32282884    ; 05560: v_lshrrev_b32_e32 v20, 4, v20
    dd 0xbe8e007e    ; 05564: s_mov_b32 s14, exec_lo
    dd 0x7d9820ff, 0x00710000    ; 05568: v_cmpx_gt_u32_e32 0x710000, v16
    dd 0x8d0e0e7e    ; 05570: s_xor_b32 s14, exec_lo, s14
    dd 0xbfa50018    ; 05574: s_cbranch_execz 24
    dd 0xbe8f007e    ; 05578: s_mov_b32 s15, exec_lo
    dd 0x7d9820ff, 0x00310000    ; 0557c: v_cmpx_gt_u32_e32 0x310000, v16
    dd 0x8d0f0f7e    ; 05584: s_xor_b32 s15, exec_lo, s15
    dd 0xbfa5000e    ; 05588: s_cbranch_execz 14
    dd 0xd44c000d, 0x020220ff, 0x00110000    ; 0558c: v_cmp_gt_u32_e64 s13, 0x110000, v16
    dd 0xbe90200d    ; 05598: s_and_saveexec_b32 s16, s13
    dd 0xbf870009    ; 0559c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8d0d107e    ; 055a0: s_xor_b32 s13, exec_lo, s16
    dd 0xcf21012c, 0x0000012c, 0x2c00140c    ; 055a4: v_dual_mov_b32 v12, v44 :: v_dual_add_nc_u32 v44, v44, v20
    dd 0xbe8d300d    ; 055b0: s_and_not1_saveexec_b32 s13, s13
    dd 0xcf210122, 0x00000122, 0x2200140c    ; 055b4: v_dual_mov_b32 v12, v34 :: v_dual_add_nc_u32 v34, v34, v20
    dd 0x8c7e0d7e    ; 055c0: s_or_b32 exec_lo, exec_lo, s13
    dd 0xbe8d300f    ; 055c4: s_and_not1_saveexec_b32 s13, s15
    dd 0xcf210126, 0x00000126, 0x2600140c    ; 055c8: v_dual_mov_b32 v12, v38 :: v_dual_add_nc_u32 v38, v38, v20
    dd 0x8c7e0d7e    ; 055d4: s_or_b32 exec_lo, exec_lo, s13
    dd 0xbe8d300e    ; 055d8: s_and_not1_saveexec_b32 s13, s14
    dd 0xca20012b, 0x0c2a292b    ; 055dc: v_dual_mov_b32 v12, v43 :: v_dual_add_nc_u32 v43, v43, v20
    dd 0x8c7e0d7e    ; 055e4: s_or_b32 exec_lo, exec_lo, s13
    dd 0x32282490    ; 055e8: v_lshrrev_b32_e32 v20, 16, v18
    dd 0xd449000d, 0x020224ff, 0x0070ffff    ; 055ec: v_cmp_lt_u32_e64 s13, 0x70ffff, v18
    dd 0xbf870092    ; 055f8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a28288f    ; 055fc: v_add_nc_u32_e32 v20, 15, v20
    dd 0x32282884    ; 05600: v_lshrrev_b32_e32 v20, 4, v20
    dd 0xbe8f007e    ; 05604: s_mov_b32 s15, exec_lo
    dd 0x7d9824ff, 0x00710000    ; 05608: v_cmpx_gt_u32_e32 0x710000, v18
    dd 0x8d0f0f7e    ; 05610: s_xor_b32 s15, exec_lo, s15
    dd 0xbfa50015    ; 05614: s_cbranch_execz 21
    dd 0xbe90007e    ; 05618: s_mov_b32 s16, exec_lo
    dd 0x7d9824ff, 0x00310000    ; 0561c: v_cmpx_gt_u32_e32 0x310000, v18
    dd 0x8d10107e    ; 05624: s_xor_b32 s16, exec_lo, s16
    dd 0xbfa5000c    ; 05628: s_cbranch_execz 12
    dd 0xd44c000e, 0x020224ff, 0x00110000    ; 0562c: v_cmp_gt_u32_e64 s14, 0x110000, v18
    dd 0xbe91200e    ; 05638: s_and_saveexec_b32 s17, s14
    dd 0xbf870009    ; 0563c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8d0e117e    ; 05640: s_xor_b32 s14, exec_lo, s17
    dd 0xca20012c, 0x0d2c292c    ; 05644: v_dual_mov_b32 v13, v44 :: v_dual_add_nc_u32 v44, v44, v20
    dd 0xbe8e300e    ; 0564c: s_and_not1_saveexec_b32 s14, s14
    dd 0xca200122, 0x0d222922    ; 05650: v_dual_mov_b32 v13, v34 :: v_dual_add_nc_u32 v34, v34, v20
    dd 0x8c7e0e7e    ; 05658: s_or_b32 exec_lo, exec_lo, s14
    dd 0xbe8e3010    ; 0565c: s_and_not1_saveexec_b32 s14, s16
    dd 0xca200126, 0x0d262926    ; 05660: v_dual_mov_b32 v13, v38 :: v_dual_add_nc_u32 v38, v38, v20
    dd 0x8c7e0e7e    ; 05668: s_or_b32 exec_lo, exec_lo, s14
    dd 0xbe8e300f    ; 0566c: s_and_not1_saveexec_b32 s14, s15
    dd 0xcf21012b, 0x0000012b, 0x2b00140d    ; 05670: v_dual_mov_b32 v13, v43 :: v_dual_add_nc_u32 v43, v43, v20
    dd 0x8c7e0e7e    ; 0567c: s_or_b32 exec_lo, exec_lo, s14
    dd 0xbf870001    ; 05680: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4a2856fa, 0xff09112b    ; 05684: v_add_nc_u32_dpp v20, v43, v43 row_shr:1 row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0x4a2a4cfa, 0xff091126    ; 0568c: v_add_nc_u32_dpp v21, v38, v38 row_shr:1 row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0x4a2c44fa, 0xff091122    ; 05694: v_add_nc_u32_dpp v22, v34, v34 row_shr:1 row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0x4a2e58fa, 0xff09112c    ; 0569c: v_add_nc_u32_dpp v23, v44, v44 row_shr:1 row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0x363002ff, 0x00ff00ff    ; 056a4: v_and_b32_e32 v24, 0xff00ff, v1
    dd 0x4a2828fa, 0xff091214    ; 056ac: v_add_nc_u32_dpp v20, v20, v20 row_shr:2 row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0x4a2a2afa, 0xff091215    ; 056b4: v_add_nc_u32_dpp v21, v21, v21 row_shr:2 row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0x4a2c2cfa, 0xff091216    ; 056bc: v_add_nc_u32_dpp v22, v22, v22 row_shr:2 row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0x4a2e2efa, 0xff091217    ; 056c4: v_add_nc_u32_dpp v23, v23, v23 row_shr:2 row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0x32320288    ; 056cc: v_lshrrev_b32_e32 v25, 8, v1
    dd 0x4a2828fa, 0xff091414    ; 056d0: v_add_nc_u32_dpp v20, v20, v20 row_shr:4 row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0x4a2a2afa, 0xff091415    ; 056d8: v_add_nc_u32_dpp v21, v21, v21 row_shr:4 row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0x4a2c2cfa, 0xff091416    ; 056e0: v_add_nc_u32_dpp v22, v22, v22 row_shr:4 row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0x4a2e2efa, 0xff091417    ; 056e8: v_add_nc_u32_dpp v23, v23, v23 row_shr:4 row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0x7e020280    ; 056f0: v_mov_b32_e32 v1, 0
    dd 0x4a5a28fa, 0xff091814    ; 056f4: v_add_nc_u32_dpp v45, v20, v20 row_shr:8 row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0x4a2a2afa, 0xff091815    ; 056fc: v_add_nc_u32_dpp v21, v21, v21 row_shr:8 row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0x4a5e2cfa, 0xff091816    ; 05704: v_add_nc_u32_dpp v47, v22, v22 row_shr:8 row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0x4a2e2efa, 0xff091817    ; 0570c: v_add_nc_u32_dpp v23, v23, v23 row_shr:8 row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0xd449000e, 0x0202008f    ; 05714: v_cmp_lt_u32_e64 s14, 15, v0
    dd 0x305c0083    ; 0571c: v_lshlrev_b32_e32 v46, 3, v0
    dd 0xd449000f, 0x020252b0    ; 05720: v_cmp_lt_u32_e64 s15, 48, v41
    dd 0xd4490010, 0x02025290    ; 05728: v_cmp_lt_u32_e64 s16, 16, v41
    dd 0x30285290    ; 05730: v_lshlrev_b32_e32 v20, 16, v41
    dd 0xd4490011, 0x020254b0    ; 05734: v_cmp_lt_u32_e64 s17, 48, v42
    dd 0xd4490012, 0x02025490    ; 0573c: v_cmp_lt_u32_e64 s18, 16, v42
    dd 0xcf455090, 0x002a0090, 0x29001f16    ; 05744: v_dual_lshlrev_b32 v22, 16, v42 :: v_dual_lshrrev_b32 v41, 16, v31
    dd 0xd4490013, 0x020238ff, 0x0030ffff    ; 05750: v_cmp_lt_u32_e64 s19, 0x30ffff, v28
    dd 0xd4490014, 0x020238ff, 0x0010ffff    ; 0575c: v_cmp_lt_u32_e64 s20, 0x10ffff, v28
    dd 0x32544e90    ; 05768: v_lshrrev_b32_e32 v42, 16, v39
    dd 0xd4490015, 0x020246ff, 0x0030ffff    ; 0576c: v_cmp_lt_u32_e64 s21, 0x30ffff, v35
    dd 0xd4490016, 0x020246ff, 0x0010ffff    ; 05778: v_cmp_lt_u32_e64 s22, 0x10ffff, v35
    dd 0xd4490017, 0x02021cb0    ; 05784: v_cmp_lt_u32_e64 s23, 48, v14
    dd 0xd4490018, 0x02021c90    ; 0578c: v_cmp_lt_u32_e64 s24, 16, v14
    dd 0x30601c90    ; 05794: v_lshlrev_b32_e32 v48, 16, v14
    dd 0xd4490019, 0x02021eb0    ; 05798: v_cmp_lt_u32_e64 s25, 48, v15
    dd 0xd449001a, 0x02021e90    ; 057a0: v_cmp_lt_u32_e64 s26, 16, v15
    dd 0xcf455090, 0x000f0090, 0x3100210f    ; 057a8: v_dual_lshlrev_b32 v15, 16, v15 :: v_dual_lshrrev_b32 v49, 16, v33
    dd 0xd449001b, 0x02023aff, 0x0030ffff    ; 057b4: v_cmp_lt_u32_e64 s27, 0x30ffff, v29
    dd 0xd449001c, 0x02023aff, 0x0010ffff    ; 057c0: v_cmp_lt_u32_e64 s28, 0x10ffff, v29
    dd 0x32645090    ; 057cc: v_lshrrev_b32_e32 v50, 16, v40
    dd 0xd449001d, 0x02024aff, 0x0030ffff    ; 057d0: v_cmp_lt_u32_e64 s29, 0x30ffff, v37
    dd 0xd449001e, 0x02024aff, 0x0010ffff    ; 057dc: v_cmp_lt_u32_e64 s30, 0x10ffff, v37
    dd 0xd449001f, 0x020222b0    ; 057e8: v_cmp_lt_u32_e64 s31, 48, v17
    dd 0xd4490021, 0x02022290    ; 057f0: v_cmp_lt_u32_e64 s33, 16, v17
    dd 0x30222290    ; 057f8: v_lshlrev_b32_e32 v17, 16, v17
    dd 0xd4490022, 0x020226b0    ; 057fc: v_cmp_lt_u32_e64 s34, 48, v19
    dd 0xd4490023, 0x02022690    ; 05804: v_cmp_lt_u32_e64 s35, 16, v19
    dd 0x30262690    ; 0580c: v_lshlrev_b32_e32 v19, 16, v19
    dd 0xd4490024, 0x020220ff, 0x0030ffff    ; 05810: v_cmp_lt_u32_e64 s36, 0x30ffff, v16
    dd 0xd4490025, 0x020220ff, 0x0010ffff    ; 0581c: v_cmp_lt_u32_e64 s37, 0x10ffff, v16
    dd 0xd4490026, 0x020224ff, 0x0030ffff    ; 05828: v_cmp_lt_u32_e64 s38, 0x30ffff, v18
    dd 0xd4490027, 0x020224ff, 0x0010ffff    ; 05834: v_cmp_lt_u32_e64 s39, 0x10ffff, v18
    dd 0xbea800ff, 0x00ff00ff    ; 05840: s_mov_b32 s40, 0xff00ff
    dd 0xbf870009    ; 05848: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf412120, 0x00180028, 0x19401933    ; 0584c: v_dual_add_nc_u32 v51, v32, v24 :: v_dual_bitop2_b32 v25, s40, v25 bitop3:0x40
    dd 0xd657000e, 0x0451ff1f, 0x0000ffff    ; 05858: v_and_or_b32 v14, v31, 0xffff, v20
    dd 0xd6570014, 0x0459ff27, 0x0000ffff    ; 05864: v_and_or_b32 v20, v39, 0xffff, v22
    dd 0x4a3e5cff, 0x00007800    ; 05870: v_add_nc_u32_e32 v31, 0x7800, v46
    dd 0xd6570016, 0x04a5ff1c, 0x07ff0000    ; 05878: v_and_or_b32 v22, v28, 0x7ff0000, v41
    dd 0xd6570018, 0x04a9ff23, 0x07ff0000    ; 05884: v_and_or_b32 v24, v35, 0x7ff0000, v42
    dd 0xd657001c, 0x04c1ff21, 0x0000ffff    ; 05890: v_and_or_b32 v28, v33, 0xffff, v48
    dd 0xd6570020, 0x043dff28, 0x0000ffff    ; 0589c: v_and_or_b32 v32, v40, 0xffff, v15
    dd 0xd6570028, 0x04c5ff1d, 0x07ff0000    ; 058a8: v_and_or_b32 v40, v29, 0x7ff0000, v49
    dd 0xd657002a, 0x04c9ff25, 0x07ff0000    ; 058b4: v_and_or_b32 v42, v37, 0x7ff0000, v50
    dd 0xbea800ff, 0x00008000    ; 058c0: s_mov_b32 s40, 0x8000
    dd 0xbf870009    ; 058c8: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf410028, 0x002e0124, 0x0f001923    ; 058cc: v_dual_add_nc_u32 v35, s40, v46 :: v_dual_add_nc_u32 v15, v36, v25
    dd 0xd6570024, 0x0445ff33, 0x0000ffff    ; 058d8: v_and_or_b32 v36, v51, 0xffff, v17
    dd 0x32226690    ; 058e4: v_lshrrev_b32_e32 v17, 16, v51
    dd 0xd7600028, 0x02011f2d    ; 058e8: v_readlane_b32 s40, v45, 15
    dd 0xd7600029, 0x02011f15    ; 058f0: v_readlane_b32 s41, v21, 15
    dd 0xd657002e, 0x044dff0f, 0x0000ffff    ; 058f8: v_and_or_b32 v46, v15, 0xffff, v19
    dd 0x321e1e90    ; 05904: v_lshrrev_b32_e32 v15, 16, v15
    dd 0xd6570010, 0x0445ff10, 0x07ff0000    ; 05908: v_and_or_b32 v16, v16, 0x7ff0000, v17
    dd 0xd760002a, 0x02011f2f    ; 05914: v_readlane_b32 s42, v47, 15
    dd 0xd760002b, 0x02011f17    ; 0591c: v_readlane_b32 s43, v23, 15
    dd 0xd5010011, 0x00385080    ; 05924: v_cndmask_b32_e64 v17, 0, s40, s14
    dd 0xd6570012, 0x043dff12, 0x07ff0000    ; 0592c: v_and_or_b32 v18, v18, 0x7ff0000, v15
    dd 0xd501000f, 0x00385280    ; 05938: v_cndmask_b32_e64 v15, 0, s41, s14
    dd 0xd5010013, 0x00385480    ; 05940: v_cndmask_b32_e64 v19, 0, s42, s14
    dd 0xd5010019, 0x00385680    ; 05948: v_cndmask_b32_e64 v25, 0, s43, s14
    dd 0x4a225b11    ; 05950: v_add_nc_u32_e32 v17, v17, v45
    dd 0xbf870214    ; 05954: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x4a1e2b0f    ; 05958: v_add_nc_u32_e32 v15, v15, v21
    dd 0x4a265f13    ; 0595c: v_add_nc_u32_e32 v19, v19, v47
    dd 0xbf870214    ; 05960: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x4a2a2f19    ; 05964: v_add_nc_u32_e32 v21, v25, v23
    dd 0xd7600028, 0x02013f11    ; 05968: v_readlane_b32 s40, v17, 31
    dd 0x4c225711    ; 05970: v_sub_nc_u32_e32 v17, v17, v43
    dd 0xd7600029, 0x02013f0f    ; 05974: v_readlane_b32 s41, v15, 31
    dd 0xd760002a, 0x02013f13    ; 0597c: v_readlane_b32 s42, v19, 31
    dd 0xd760000e, 0x02013f15    ; 05984: v_readlane_b32 s14, v21, 31
    dd 0x4c2e4c28    ; 0598c: v_sub_nc_u32_e32 v23, s40, v38
    dd 0x81292829    ; 05990: s_add_co_i32 s41, s41, s40
    dd 0xbf870481    ; 05994: s_delay_alu instid0(VALU_DEP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf510029, 0x0022010f, 0x0f001719    ; 05998: v_dual_sub_nc_u32 v25, s41, v34 :: v_dual_add_nc_u32 v15, v15, v23
    dd 0x8128292a    ; 059a4: s_add_co_i32 s40, s42, s41
    dd 0xbf870481    ; 059a8: s_delay_alu instid0(VALU_DEP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf510028, 0x002c0113, 0x13001917    ; 059ac: v_dual_sub_nc_u32 v23, s40, v44 :: v_dual_add_nc_u32 v19, v19, v25
    dd 0xbf870091    ; 059b8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a2a2f15    ; 059bc: v_add_nc_u32_e32 v21, v21, v23
    dd 0xcf249115, 0x10130115, 0x19121317    ; 059c0: v_dual_cndmask_b32 v23, v21, v19, s16 :: v_dual_cndmask_b32 v25, v21, v19, s18
    dd 0xcf249115, 0x14130115, 0x2116131d    ; 059cc: v_dual_cndmask_b32 v29, v21, v19, s20 :: v_dual_cndmask_b32 v33, v21, v19, s22
    dd 0xcf249115, 0x18130115, 0x251a1322    ; 059d8: v_dual_cndmask_b32 v34, v21, v19, s24 :: v_dual_cndmask_b32 v37, v21, v19, s26
    dd 0xcf249115, 0x1c130115, 0x271e1326    ; 059e4: v_dual_cndmask_b32 v38, v21, v19, s28 :: v_dual_cndmask_b32 v39, v21, v19, s30
    dd 0xcf249115, 0x21130115, 0x2b231329    ; 059f0: v_dual_cndmask_b32 v41, v21, v19, s33 :: v_dual_cndmask_b32 v43, v21, v19, s35
    dd 0xcf249115, 0x25130115, 0x1327132c    ; 059fc: v_dual_cndmask_b32 v44, v21, v19, s37 :: v_dual_cndmask_b32 v19, v21, v19, s39
    dd 0xcf249117, 0x0f0f0119, 0x17110f15    ; 05a08: v_dual_cndmask_b32 v21, v23, v15, s15 :: v_dual_cndmask_b32 v23, v25, v15, s17
    dd 0xd5010019, 0x004e1f1d    ; 05a14: v_cndmask_b32_e64 v25, v29, v15, s19
    dd 0xcf249121, 0x150f0122, 0x21170f1d    ; 05a1c: v_dual_cndmask_b32 v29, v33, v15, s21 :: v_dual_cndmask_b32 v33, v34, v15, s23
    dd 0xcf249125, 0x190f0126, 0x251b0f22    ; 05a28: v_dual_cndmask_b32 v34, v37, v15, s25 :: v_dual_cndmask_b32 v37, v38, v15, s27
    dd 0xcf249127, 0x1d0f0129, 0x271f0f26    ; 05a34: v_dual_cndmask_b32 v38, v39, v15, s29 :: v_dual_cndmask_b32 v39, v41, v15, s31
    dd 0xcf24912b, 0x220f012c, 0x2b240f29    ; 05a40: v_dual_cndmask_b32 v41, v43, v15, s34 :: v_dual_cndmask_b32 v43, v44, v15, s36
    dd 0xcf249113, 0x260f0115, 0x136a110f    ; 05a4c: v_dual_cndmask_b32 v15, v19, v15, s38 :: v_dual_cndmask_b32 v19, v21, v17, vcc_lo
    dd 0xcf249117, 0x03110119, 0x17041115    ; 05a58: v_dual_cndmask_b32 v21, v23, v17, s3 :: v_dual_cndmask_b32 v23, v25, v17, s4
    dd 0xd5010019, 0x0016231d    ; 05a64: v_cndmask_b32_e64 v25, v29, v17, s5
    dd 0xcf249121, 0x06110122, 0x2107111d    ; 05a6c: v_dual_cndmask_b32 v29, v33, v17, s6 :: v_dual_cndmask_b32 v33, v34, v17, s7
    dd 0xcf249125, 0x08110126, 0x25091122    ; 05a78: v_dual_cndmask_b32 v34, v37, v17, s8 :: v_dual_cndmask_b32 v37, v38, v17, s9
    dd 0xcf249127, 0x0a110129, 0x270b1126    ; 05a84: v_dual_cndmask_b32 v38, v39, v17, s10 :: v_dual_cndmask_b32 v39, v41, v17, s11
    dd 0xd501002c, 0x0032232b    ; 05a90: v_cndmask_b32_e64 v44, v43, v17, s12
    dd 0xd501002d, 0x0036230f    ; 05a98: v_cndmask_b32_e64 v45, v15, v17, s13
    dd 0xcf410113, 0x00020115, 0x1500030f    ; 05aa0: v_dual_add_nc_u32 v15, v19, v2 :: v_dual_add_nc_u32 v21, v21, v3
    dd 0xcf410117, 0x00040119, 0x19000517    ; 05aac: v_dual_add_nc_u32 v23, v23, v4 :: v_dual_add_nc_u32 v25, v25, v5
    dd 0x4a3a0d1d    ; 05ab8: v_add_nc_u32_e32 v29, v29, v6
    dd 0x4a420f21    ; 05abc: v_add_nc_u32_e32 v33, v33, v7
    dd 0xbf883f9f    ; 05ac0: s_wait_alu depctr_va_vdst(3)
    dd 0xd9382000, 0x00140e1f    ; 05ac4: ds_store_2addr_b64 v31, v[14:15], v[20:21] offset1:32
    dd 0x4a521122    ; 05acc: v_add_nc_u32_e32 v41, v34, v8
    dd 0xbf883f9f    ; 05ad0: s_wait_alu depctr_va_vdst(3)
    dd 0xd9386040, 0x0018161f    ; 05ad4: ds_store_2addr_b64 v31, v[22:23], v[24:25] offset0:64 offset1:96
    dd 0x4a561325    ; 05adc: v_add_nc_u32_e32 v43, v37, v9
    dd 0xbf882f9f    ; 05ae0: s_wait_alu depctr_va_vdst(2)
    dd 0xd938a080, 0x00201c1f    ; 05ae4: ds_store_2addr_b64 v31, v[28:29], v[32:33] offset0:128 offset1:160
    dd 0xcf410126, 0x000a0127, 0x2f000b25    ; 05aec: v_dual_add_nc_u32 v37, v38, v10 :: v_dual_add_nc_u32 v47, v39, v11
    dd 0x4a22192c    ; 05af8: v_add_nc_u32_e32 v17, v44, v12
    dd 0xbf882f9f    ; 05afc: s_wait_alu depctr_va_vdst(2)
    dd 0xd938e0c0, 0x002a281f    ; 05b00: ds_store_2addr_b64 v31, v[40:41], v[42:43] offset0:192 offset1:224
    dd 0x4a261b2d    ; 05b08: v_add_nc_u32_e32 v19, v45, v13
    dd 0xbf882f9f    ; 05b0c: s_wait_alu depctr_va_vdst(2)
    dd 0xd9382000, 0x002e2423    ; 05b10: ds_store_2addr_b64 v35, v[36:37], v[46:47] offset1:32
    dd 0xbf880f9f    ; 05b18: s_wait_alu depctr_va_vdst(0)
    dd 0xd9386040, 0x00121023    ; 05b1c: ds_store_2addr_b64 v35, v[16:17], v[18:19] offset0:64 offset1:96
    dd 0xbe832000    ; 05b24: s_and_saveexec_b32 s3, s0
    dd 0xbfa50011    ; 05b28: s_cbranch_execz 17
    dd 0x8100280e    ; 05b2c: s_add_co_i32 s0, s14, s40
    dd 0xbf078044    ; 05b30: s_cmp_lg_u32 s68, 0
    dd 0x7e040200    ; 05b34: v_mov_b32_e32 v2, s0
    dd 0xbf880f9f    ; 05b38: s_wait_alu depctr_va_vdst(0)
    dd 0xd8348400, 0x00000201    ; 05b3c: ds_store_b32 v1, v2 offset:33792
    dd 0xbfa2000a    ; 05b44: s_cbranch_scc1 10
    dd 0xbf0b3f00    ; 05b48: s_cmp_le_u32 s0, s63
    dd 0xbf88ff83    ; 05b4c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e020280    ; 05b50: v_mov_b32_e32 v1, 0
    dd 0x9800c100    ; 05b54: s_cselect_b32 s0, s0, -1
    dd 0xbf870009    ; 05b58: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x7e040200    ; 05b5c: v_mov_b32_e32 v2, s0
    dd 0xbf880f9f    ; 05b60: s_wait_alu depctr_va_vdst(0)
    dd 0xee068040, 0x01000000, 0x00000001    ; 05b64: global_store_b32 v1, v2, s[64:65]
    dd 0xbfc50000    ; 05b70: s_wait_xcnt 0x0
    dd 0x8c7e037e    ; 05b74: s_or_b32 exec_lo, exec_lo, s3
    dd 0xbe802002    ; 05b78: s_and_saveexec_b32 s0, s2
    dd 0xbfa50010    ; 05b7c: s_cbranch_execz 16
    dd 0xbf88ff83    ; 05b80: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e020280    ; 05b84: v_mov_b32_e32 v1, 0
    dd 0xbf870091    ; 05b88: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6fb0002, 0x04010c42    ; 05b8c: v_mad_nc_i64_i32 v[2:3], s66, 6, v[0:1]
    dd 0x3e040482    ; 05b94: v_lshlrev_b64_e32 v[2:3], 2, v[2:3]
    dd 0xbf870001    ; 05b98: s_delay_alu instid0(VALU_DEP_1)
    dd 0x50080436    ; 05b9c: v_add_nc_u64_e32 v[4:5], s[54:55], v[2:3]
    dd 0x50040438    ; 05ba0: v_add_nc_u64_e32 v[2:3], s[56:57], v[2:3]
    dd 0xbf880f9f    ; 05ba4: s_wait_alu depctr_va_vdst(0)
    dd 0xee06807c, 0x0d000000, 0x00000004    ; 05ba8: global_store_b32 v[4:5], v26, off
    dd 0xee06807c, 0x0f000000, 0x00000002    ; 05bb4: global_store_b32 v[2:3], v30, off
    dd 0xbfc50000    ; 05bc0: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 05bc4: s_or_b32 exec_lo, exec_lo, s0
    dd 0xbfc60000    ; 05bc8: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 05bcc: s_barrier_signal -1
    dd 0xbf88ff83    ; 05bd0: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e020280    ; 05bd4: v_mov_b32_e32 v1, 0
    dd 0xbf94ffff    ; 05bd8: s_barrier_wait 0xffff
    dd 0xbf880f9f    ; 05bdc: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d88400, 0x01000001    ; 05be0: ds_load_b32 v1, v1 offset:33792
    dd 0xbfc60000    ; 05be8: s_wait_dscnt 0x0
    dd 0x7e000501    ; 05bec: v_readfirstlane_b32 s0, v1
    dd 0xbf0b3f00    ; 05bf0: s_cmp_le_u32 s0, s63
    dd 0x980080c1    ; 05bf4: s_cselect_b32 s0, -1, 0
    dd 0x8d01c101    ; 05bf8: s_xor_b32 s1, s1, -1
    dd 0xbf870499    ; 05bfc: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8b000001    ; 05c00: s_and_b32 s0, s1, s0
    dd 0xbe812000    ; 05c04: s_and_saveexec_b32 s1, s0
    dd 0xbfa51e17    ; 05c08: s_cbranch_execz 7703
    dd 0xbf88ff83    ; 05c0c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd72c0001, 0x0201ff1a, 0x000000ab    ; 05c10: v_mul_lo_u32 v1, v26, 0xab
    dd 0xd635000c, 0x0401fe44, 0x00000060    ; 05c1c: v_mad_u32 v12, s68, 0x60, v0
    dd 0xbf870112    ; 05c28: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x3200028b    ; 05c2c: v_lshrrev_b32_e32 v0, 11, v1
    dd 0xd72c0001, 0x0201ff0c, 0x00005556    ; 05c30: v_mul_lo_u32 v1, v12, 0x5556
    dd 0xbf870112    ; 05c3c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd60b0002, 0x0469ff00, 0x00fffff4    ; 05c40: v_mad_u32_u24 v2, v0, 0xfffff4, v26
    dd 0xcf455083, 0x00000091, 0x00000103    ; 05c4c: v_dual_lshlrev_b32 v3, 3, v0 :: v_dual_lshrrev_b32 v0, 17, v1
    dd 0xbf870001    ; 05c58: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd6460001, 0x040d1102    ; 05c5c: v_lshl_add_u32 v1, v2, 8, v3
    dd 0xbf880f9f    ; 05c64: s_wait_alu depctr_va_vdst(0)
    dd 0xd9d87800, 0x02000001    ; 05c68: ds_load_b64 v[2:3], v1 offset:30720
    dd 0xbfc60000    ; 05c70: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 05c74: s_wait_alu depctr_vm_vsrc(0)
    dd 0x360204ff, 0x0000ffff    ; 05c78: v_and_b32_e32 v1, 0xffff, v2
    dd 0xbf870091    ; 05c80: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a023701    ; 05c84: v_add_nc_u32_e32 v1, v1, v27
    dd 0xcf552084, 0x0001008f, 0x0d400104    ; 05c88: v_dual_lshrrev_b32 v4, 4, v1 :: v_dual_bitop2_b32 v13, 15, v1 bitop3:0x40
    dd 0xbf870091    ; 05c94: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a380704    ; 05c98: v_add_nc_u32_e32 v28, v4, v3
    dd 0xd6fa0008, 0x00e9ff1c, 0x000000d0    ; 05c9c: v_mad_nc_u64_u32 v[8:9], v28, 0xd0, s[58:59]
    dd 0xbe84007e    ; 05ca8: s_mov_b32 s4, exec_lo
    dd 0xbf870003    ; 05cac: s_delay_alu instid0(VALU_DEP_3)
    dd 0x7d941a80    ; 05cb0: v_cmpx_eq_u32_e32 0, v13
    dd 0xbfa50068    ; 05cb4: s_cbranch_execz 104
    dd 0xca2a0080, 0x1d020490    ; 05cb8: v_dual_mov_b32 v29, 0 :: v_dual_lshrrev_b32 v2, 16, v2
    dd 0xbf870091    ; 05cc0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4c0c0302    ; 05cc4: v_sub_nc_u32_e32 v6, v2, v1
    dd 0x7c980c90    ; 05cc8: v_cmp_gt_u32_e32 vcc_lo, 16, v6
    dd 0x26360c90    ; 05ccc: v_min_u32_e32 v27, 16, v6
    dd 0xbf880f9f    ; 05cd0: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x0d000000, 0x00000008    ; 05cd4: global_store_b128 v[8:9], v[26:29], off
    dd 0xbfc50000    ; 05ce0: s_wait_xcnt 0x0
    dd 0x8b7e6a7e    ; 05ce4: s_and_b32 exec_lo, exec_lo, vcc_lo
    dd 0xbfa5005b    ; 05ce8: s_cbranch_execz 91
    dd 0x4a023683    ; 05cec: v_add_nc_u32_e32 v1, 3, v27
    dd 0xbf8700a1    ; 05cf0: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x360e029c    ; 05cf4: v_and_b32_e32 v7, 28, v1
    dd 0xbe80007e    ; 05cf8: s_mov_b32 s0, exec_lo
    dd 0x7d920f1b    ; 05cfc: v_cmpx_lt_u32_e32 v27, v7
    dd 0xbfa50022    ; 05d00: s_cbranch_execz 34
    dd 0x4c020f1b    ; 05d04: v_sub_nc_u32_e32 v1, v27, v7
    dd 0x7c980c90    ; 05d08: v_cmp_gt_u32_e32 vcc_lo, 16, v6
    dd 0x7e060280    ; 05d0c: v_mov_b32_e32 v3, 0
    dd 0xbe810080    ; 05d10: s_mov_b32 s1, 0
    dd 0x02040c90    ; 05d14: v_cndmask_b32_e32 v2, 16, v6, vcc_lo
    dd 0xbf870091    ; 05d18: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x30040482    ; 05d1c: v_lshlrev_b32_e32 v2, 2, v2
    dd 0xd6fa0004, 0x0409ff1c, 0x000000d0    ; 05d20: v_mad_nc_u64_u32 v[4:5], v28, 0xd0, v[2:3]
    dd 0xbf870091    ; 05d2c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x5008083a    ; 05d30: v_add_nc_u64_e32 v[4:5], s[58:59], v[4:5]
    dd 0x500808ff, 0x00000050    ; 05d34: v_add_nc_u64_e32 v[4:5], 0x50, v[4:5]
    dd 0xbf880f9f    ; 05d3c: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850002    ; 05d40: s_clause 0x2
    dd 0xee06807c, 0x00000000, 0xffffc004    ; 05d44: global_store_b32 v[4:5], v0, off offset:-64
    dd 0xee06807c, 0x01800000, 0x00000004    ; 05d50: global_store_b32 v[4:5], v3, off
    dd 0xee06807c, 0x01800000, 0x00004004    ; 05d5c: global_store_b32 v[4:5], v3, off offset:64
    dd 0xbfc50000    ; 05d68: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 05d6c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x50080884    ; 05d70: v_add_nc_u64_e32 v[4:5], 4, v[4:5]
    dd 0xd7000201, 0x02010301    ; 05d74: v_add_co_u32 v1, s2, v1, 1
    dd 0x8c010102    ; 05d7c: s_or_b32 s1, s2, s1
    dd 0xbf870009    ; 05d80: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x917e017e    ; 05d84: s_and_not1_b32 exec_lo, exec_lo, s1
    dd 0xbfa6ffec    ; 05d88: s_cbranch_execnz 65516
    dd 0x8c7e007e    ; 05d8c: s_or_b32 exec_lo, exec_lo, s0
    dd 0x7c980e90    ; 05d90: v_cmp_gt_u32_e32 vcc_lo, 16, v7
    dd 0x8b7e6a7e    ; 05d94: s_and_b32 exec_lo, exec_lo, vcc_lo
    dd 0xbfa5002f    ; 05d98: s_cbranch_execz 47
    dd 0xca200100, 0x010e0ec4    ; 05d9c: v_dual_mov_b32 v1, v0 :: v_dual_add_nc_u32 v14, -4, v7
    dd 0x7e040300    ; 05da4: v_mov_b32_e32 v2, v0
    dd 0x7c980c90    ; 05da8: v_cmp_gt_u32_e32 vcc_lo, 16, v6
    dd 0xcf208100, 0x00000080, 0x0b000003    ; 05dac: v_dual_mov_b32 v3, v0 :: v_dual_mov_b32 v11, 0
    dd 0xbe800080    ; 05db8: s_mov_b32 s0, 0
    dd 0xbf8704c9    ; 05dbc: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_3) | instid1(SALU_CYCLE_1)
    dd 0xbe810000    ; 05dc0: s_mov_b32 s1, s0
    dd 0x02140c90    ; 05dc4: v_cndmask_b32_e32 v10, 16, v6, vcc_lo
    dd 0xbe820000    ; 05dc8: s_mov_b32 s2, s0
    dd 0xbe830000    ; 05dcc: s_mov_b32 s3, s0
    dd 0x7e0c3a02    ; 05dd0: v_mov_b64_e32 v[6:7], s[2:3]
    dd 0x7e083a00    ; 05dd4: v_mov_b64_e32 v[4:5], s[0:1]
    dd 0xd646000a, 0x0231050a    ; 05dd8: v_lshl_add_u32 v10, v10, 2, 12
    dd 0xbf870091    ; 05de0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x361414ff, 0x000000f0    ; 05de4: v_and_b32_e32 v10, 0xf0, v10
    dd 0xd6fa000a, 0x0429ff1c, 0x000000d0    ; 05dec: v_mad_nc_u64_u32 v[10:11], v28, 0xd0, v[10:11]
    dd 0xbf870091    ; 05df8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x5014143a    ; 05dfc: v_add_nc_u64_e32 v[10:11], s[58:59], v[10:11]
    dd 0x501414ff, 0x00000050    ; 05e00: v_add_nc_u64_e32 v[10:11], 0x50, v[10:11]
    dd 0xbf880f9f    ; 05e08: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850002    ; 05e0c: s_clause 0x2
    dd 0xee07407c, 0x00000000, 0xffffc00a    ; 05e10: global_store_b128 v[10:11], v[0:3], off offset:-64
    dd 0xee07407c, 0x02000000, 0x0000000a    ; 05e1c: global_store_b128 v[10:11], v[4:7], off
    dd 0xee07407c, 0x02000000, 0x0000400a    ; 05e28: global_store_b128 v[10:11], v[4:7], off offset:64
    dd 0xbfc50000    ; 05e34: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 05e38: s_wait_alu depctr_vm_vsrc(0)
    dd 0x50141490    ; 05e3c: v_add_nc_u64_e32 v[10:11], 16, v[10:11]
    dd 0x4a1c1c84    ; 05e40: v_add_nc_u32_e32 v14, 4, v14
    dd 0xbf8704a1    ; 05e44: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x7c921c8b    ; 05e48: v_cmp_lt_u32_e32 vcc_lo, 11, v14
    dd 0x8c00006a    ; 05e4c: s_or_b32 s0, vcc_lo, s0
    dd 0x917e007e    ; 05e50: s_and_not1_b32 exec_lo, exec_lo, s0
    dd 0xbfa6ffec    ; 05e54: s_cbranch_execnz 65516
    dd 0x8c7e047e    ; 05e58: s_or_b32 exec_lo, exec_lo, s4
    dd 0xca220080, 0x03021a82    ; 05e5c: v_dual_mov_b32 v3, 0 :: v_dual_lshlrev_b32 v2, 2, v13
    dd 0xbf870001    ; 05e64: s_delay_alu instid0(VALU_DEP_1)
    dd 0x50040508    ; 05e68: v_add_nc_u64_e32 v[2:3], v[8:9], v[2:3]
    dd 0xbf880f9f    ; 05e6c: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850002    ; 05e70: s_clause 0x2
    dd 0xee06807c, 0x00000000, 0x00001002    ; 05e74: global_store_b32 v[2:3], v0, off offset:16
    dd 0xee06807c, 0x0f000000, 0x00005002    ; 05e80: global_store_b32 v[2:3], v30, off offset:80
    dd 0xee06807c, 0x06000000, 0x00009002    ; 05e8c: global_store_b32 v[2:3], v12, off offset:144
    dd 0xbfb60003    ; 05e98: s_sendmsg sendmsg(MSG_DEALLOC_VGPRS)
    dd 0xbfb00000    ; 05e9c: s_endpgm
    dd 0xbfa0e8e0    ; 05ea0: s_branch 59616
    dd 0xbf88ff83    ; 05ea4: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf552085, 0x0000009f, 0x01400033    ; 05ea8: v_dual_lshrrev_b32 v51, 5, v0 :: v_dual_bitop2_b32 v1, 31, v0 bitop3:0x40
    dd 0xbf42f246    ; 05eb4: s_cmp_eq_f32 s70, 1.0
    dd 0xbf8701a1    ; 05eb8: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0x4a186642    ; 05ebc: v_add_nc_u32_e32 v12, s66, v51
    dd 0x160866ff, 0x000000c4    ; 05ec0: v_mul_u32_u24_e32 v4, 0xc4, v51
    dd 0x4a040222    ; 05ec8: v_add_nc_u32_e32 v2, s34, v1
    dd 0x980080c1    ; 05ecc: s_cselect_b32 s0, -1, 0
    dd 0xbe84007e    ; 05ed0: s_mov_b32 s4, exec_lo
    dd 0x7d88183c    ; 05ed4: v_cmpx_gt_i32_e32 s60, v12
    dd 0xbfa501a5    ; 05ed8: s_cbranch_execz 421
    dd 0x340a189f    ; 05edc: v_ashrrev_i32_e32 v5, 31, v12
    dd 0xbe85007e    ; 05ee0: s_mov_b32 s5, exec_lo
    dd 0x7d88043d    ; 05ee4: v_cmpx_gt_i32_e32 s61, v2
    dd 0xbfa500cb    ; 05ee8: s_cbranch_execz 203
    dd 0xd6460003, 0x04110501    ; 05eec: v_lshl_add_u32 v3, v1, 2, v4
    dd 0xbfc00000    ; 05ef4: s_wait_loadcnt 0x0
    dd 0xbf880f9f    ; 05ef8: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d80000, 0x06000003    ; 05efc: ds_load_b32 v6, v3
    dd 0xd8d80c40, 0x07000003    ; 05f04: ds_load_b32 v7, v3 offset:3136
    dd 0xd8d81880, 0x08000003    ; 05f0c: ds_load_b32 v8, v3 offset:6272
    dd 0xd8d824c0, 0x09000003    ; 05f14: ds_load_b32 v9, v3 offset:9408
    dd 0xd8d83100, 0x0a000003    ; 05f1c: ds_load_b32 v10, v3 offset:12544
    dd 0xd8d83d40, 0x0b000003    ; 05f24: ds_load_b32 v11, v3 offset:15680
    dd 0xd8d84980, 0x0d000003    ; 05f2c: ds_load_b32 v13, v3 offset:18816
    dd 0xbf88ff83    ; 05f34: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd8d855c0, 0x03000003    ; 05f38: ds_load_b32 v3, v3 offset:21952
    dd 0xbfc60007    ; 05f40: s_wait_dscnt 0x7
    dd 0x060c0c80    ; 05f44: v_add_f32_e32 v6, 0, v6
    dd 0xbfc60006    ; 05f48: s_wait_dscnt 0x6
    dd 0xbf8700a1    ; 05f4c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x060c0f06    ; 05f50: v_add_f32_e32 v6, v6, v7
    dd 0xbfc60005    ; 05f54: s_wait_dscnt 0x5
    dd 0x060c1106    ; 05f58: v_add_f32_e32 v6, v6, v8
    dd 0xbfc60004    ; 05f5c: s_wait_dscnt 0x4
    dd 0xbf8700a1    ; 05f60: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x060c1306    ; 05f64: v_add_f32_e32 v6, v6, v9
    dd 0xbfc60003    ; 05f68: s_wait_dscnt 0x3
    dd 0x060c1506    ; 05f6c: v_add_f32_e32 v6, v6, v10
    dd 0xbfc60002    ; 05f70: s_wait_dscnt 0x2
    dd 0xbf8700a1    ; 05f74: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x060c1706    ; 05f78: v_add_f32_e32 v6, v6, v11
    dd 0xbfc60001    ; 05f7c: s_wait_dscnt 0x1
    dd 0x060c1b06    ; 05f80: v_add_f32_e32 v6, v6, v13
    dd 0xbfc60000    ; 05f84: s_wait_dscnt 0x0
    dd 0xbf870091    ; 05f88: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06060706    ; 05f8c: v_add_f32_e32 v3, v6, v3
    dd 0xd6fc7c06, 0x040c8c46    ; 05f90: v_div_scale_f32 v6, null, s70, s70, v3
    dd 0xd6fc6a07, 0x040c8d03    ; 05f98: v_div_scale_f32 v7, vcc_lo, v3, s70, v3
    dd 0xbf8702a2    ; 05fa0: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(TRANS32_DEP_1)
    dd 0x7e105506    ; 05fa4: v_rcp_f32_e32 v8, v6
    dd 0x7e000000    ; 05fa8: v_nop
    dd 0xd6130009, 0x23ca1106    ; 05fac: v_fma_f32 v9, -v6, v8, 1.0
    dd 0xbf870091    ; 05fb4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x56101109    ; 05fb8: v_fmac_f32_e32 v8, v9, v8
    dd 0x10121107    ; 05fbc: v_mul_f32_e32 v9, v7, v8
    dd 0xbf870091    ; 05fc0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd613000a, 0x241e1306    ; 05fc4: v_fma_f32 v10, -v6, v9, v7
    dd 0x5612110a    ; 05fcc: v_fmac_f32_e32 v9, v10, v8
    dd 0xbf870091    ; 05fd0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6130006, 0x241e1306    ; 05fd4: v_fma_f32 v6, -v6, v9, v7
    dd 0xd6370006, 0x04261106    ; 05fdc: v_div_fmas_f32 v6, v6, v8, v9
    dd 0xbf870091    ; 05fe4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6270006, 0x040c8d06    ; 05fe8: v_div_fixup_f32 v6, v6, s70, v3
    dd 0xd5010006, 0x00020706    ; 05ff0: v_cndmask_b32_e64 v6, v6, v3, s0
    dd 0xbe82007e    ; 05ff8: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 05ffc: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d3c0cff, 0x41a00000    ; 06000: v_cmpx_nlt_f32_e32 0x41a00000, v6
    dd 0xbfa50051    ; 06008: s_cbranch_execz 81
    dd 0xbf88ff83    ; 0600c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd5080103, 0x0201ff06, 0xbfb8aa3b    ; 06010: v_mul_f32_e64 v3, |v6|, 0xbfb8aa3b
    dd 0xd41b016a, 0x0201ff06, 0x42ce8ed0    ; 0601c: v_cmp_ngt_f32_e64 vcc_lo, |v6|, 0x42ce8ed0
    dd 0xd41e0101, 0x0201ff06, 0xc2b17218    ; 06028: v_cmp_nlt_f32_e64 s1, |v6|, 0xc2b17218
    dd 0xbf870123    ; 06034: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x7e104703    ; 06038: v_rndne_f32_e32 v8, v3
    dd 0xd6130109, 0x840dff06, 0xbfb8aa3b    ; 0603c: v_fma_f32 v9, |v6|, 0xbfb8aa3b, -v3
    dd 0x08061103    ; 06048: v_sub_f32_e32 v3, v3, v8
    dd 0xbf870122    ; 0604c: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xd6130109, 0x0425ff06, 0xb2a5705f    ; 06050: v_fma_f32 v9, |v6|, 0xb2a5705f, v9
    dd 0x7e101108    ; 0605c: v_cvt_i32_f32_e32 v8, v8
    dd 0x06061303    ; 06060: v_add_f32_e32 v3, v3, v9
    dd 0xbf8702a1    ; 06064: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(TRANS32_DEP_1)
    dd 0x7e064b03    ; 06068: v_exp_f32_e32 v3, v3
    dd 0x7e000000    ; 0606c: v_nop
    dd 0xd71c0003, 0x02021103    ; 06070: v_ldexp_f32 v3, v3, v8
    dd 0xbf870091    ; 06078: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x02060680    ; 0607c: v_cndmask_b32_e32 v3, 0, v3, vcc_lo
    dd 0xd5010003, 0x000606ff, 0x7f800000    ; 06080: v_cndmask_b32_e64 v3, 0x7f800000, v3, s1
    dd 0xbe81007e    ; 0608c: s_mov_b32 s1, exec_lo
    dd 0xbf870001    ; 06090: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d3606ff, 0x3c23d70a    ; 06094: v_cmpx_ngt_f32_e32 0x3c23d70a, v3
    dd 0x8d01017e    ; 0609c: s_xor_b32 s1, exec_lo, s1
    dd 0xbfa5001e    ; 060a0: s_cbranch_execz 30
    dd 0x060e06f2    ; 060a4: v_add_f32_e32 v7, 1.0, v3
    dd 0xbf870131    ; 060a8: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0x7c280eff, 0x00800000    ; 060ac: v_cmp_gt_f32_e32 vcc_lo, 0x800000, v7
    dd 0xd5010008, 0x01a94080    ; 060b4: v_cndmask_b32_e64 v8, 0, 32, vcc_lo
    dd 0xd5010009, 0x01a9fe80, 0x41b17218    ; 060bc: v_cndmask_b32_e64 v9, 0, 0x41b17218, vcc_lo
    dd 0xd71c0007, 0x02021107    ; 060c8: v_ldexp_f32 v7, v7, v8
    dd 0xbf8702a1    ; 060d0: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(TRANS32_DEP_1)
    dd 0x7e0e4f07    ; 060d4: v_log_f32_e32 v7, v7
    dd 0x7e000000    ; 060d8: v_nop
    dd 0x10100eff, 0x3f317217    ; 060dc: v_mul_f32_e32 v8, 0x3f317217, v7
    dd 0xd411016a, 0x0201ff07, 0x7f800000    ; 060e4: v_cmp_lt_f32_e64 vcc_lo, |v7|, 0x7f800000
    dd 0xbf870092    ; 060f0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd613000a, 0x8421ff07, 0x3f317217    ; 060f4: v_fma_f32 v10, v7, 0x3f317217, -v8
    dd 0x58141507, 0x3377d1cf    ; 06100: v_fmamk_f32 v10, v7, 0x3377d1cf, v10
    dd 0xbf870091    ; 06108: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06101508    ; 0610c: v_add_f32_e32 v8, v8, v10
    dd 0x020e1107    ; 06110: v_cndmask_b32_e32 v7, v7, v8, vcc_lo
    dd 0xbf870001    ; 06114: s_delay_alu instid0(VALU_DEP_1)
    dd 0x080e1307    ; 06118: v_sub_f32_e32 v7, v7, v9
    dd 0xbe813001    ; 0611c: s_and_not1_saveexec_b32 s1, s1
    dd 0x100e06ff, 0xbeaaaaab    ; 06120: v_mul_f32_e32 v7, 0xbeaaaaab, v3
    dd 0xbf870091    ; 06128: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x060e0ef0    ; 0612c: v_add_f32_e32 v7, 0.5, v7
    dd 0x100e0f03    ; 06130: v_mul_f32_e32 v7, v3, v7
    dd 0xbf870091    ; 06134: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x080e0ef2    ; 06138: v_sub_f32_e32 v7, 1.0, v7
    dd 0x100e0f03    ; 0613c: v_mul_f32_e32 v7, v3, v7
    dd 0x8c7e017e    ; 06140: s_or_b32 exec_lo, exec_lo, s1
    dd 0x2c060c80    ; 06144: v_max_num_f32_e32 v3, 0, v6
    dd 0xbf870001    ; 06148: s_delay_alu instid0(VALU_DEP_1)
    dd 0x060c0f03    ; 0614c: v_add_f32_e32 v6, v3, v7
    dd 0x8c7e027e    ; 06150: s_or_b32 exec_lo, exec_lo, s2
    dd 0xd6fa0008, 0x02007b0c    ; 06154: v_mad_nc_u64_u32 v[8:9], v12, s61, 0
    dd 0xbf88ff83    ; 0615c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x3406049f    ; 06160: v_ashrrev_i32_e32 v3, 31, v2
    dd 0x7c280cff, 0x0f800000    ; 06164: v_cmp_gt_f32_e32 vcc_lo, 0xf800000, v6
    dd 0x100e0cff, 0x4f800000    ; 0616c: v_mul_f32_e32 v7, 0x4f800000, v6
    dd 0xbf870114    ; 06174: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd6350009, 0x04247b05    ; 06178: v_mad_u32 v9, v5, s61, v9
    dd 0x02140f06    ; 06180: v_cndmask_b32_e32 v10, v6, v7, vcc_lo
    dd 0xbf8701a1    ; 06184: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0x7e16670a    ; 06188: v_sqrt_f32_e32 v11, v10
    dd 0xd47e0001, 0x0201ff0a, 0x00000260    ; 0618c: v_cmp_class_f32_e64 s1, v10, 0x260
    dd 0xd6520006, 0x00c90508    ; 06198: v_lshl_add_u64 v[6:7], v[8:9], 2, s[50:51]
    dd 0xbf870291    ; 061a0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(TRANS32_DEP_1)
    dd 0xd6520006, 0x04190502    ; 061a4: v_lshl_add_u64 v[6:7], v[2:3], 2, v[6:7]
    dd 0xcf4100c1, 0x000b0081, 0x08000b03    ; 061ac: v_dual_add_nc_u32 v3, -1, v11 :: v_dual_add_nc_u32 v8, 1, v11
    dd 0xbf870091    ; 061b8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf4d3103, 0x0a0b1308, 0x0d0a0b09    ; 061bc: v_dual_fma_f32 v9, -v3, v11, v10 :: v_dual_fma_f32 v13, -v8, v11, v10
    dd 0xd4160002, 0x02021280    ; 061c8: v_cmp_ge_f32_e64 s2, 0, v9
    dd 0xbf870112    ; 061d0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd4110003, 0x02021a80    ; 061d4: v_cmp_lt_f32_e64 s3, 0, v13
    dd 0xd5010003, 0x000a070b    ; 061dc: v_cndmask_b32_e64 v3, v11, v3, s2
    dd 0xbf870091    ; 061e4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010003, 0x000e1103    ; 061e8: v_cndmask_b32_e64 v3, v3, v8, s3
    dd 0x101006ff, 0x37800000    ; 061f0: v_mul_f32_e32 v8, 0x37800000, v3
    dd 0xbf870091    ; 061f8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x02061103    ; 061fc: v_cndmask_b32_e32 v3, v3, v8, vcc_lo
    dd 0xd5010003, 0x00061503    ; 06200: v_cndmask_b32_e64 v3, v3, v10, s1
    dd 0xbf880f9f    ; 06208: s_wait_alu depctr_va_vdst(0)
    dd 0xee06807c, 0x01880000, 0x00000006    ; 0620c: global_store_b32 v[6:7], v3, off scope:SCOPE_DEV
    dd 0xbfc50000    ; 06218: s_wait_xcnt 0x0
    dd 0x8c7e057e    ; 0621c: s_or_b32 exec_lo, exec_lo, s5
    dd 0x7c980290    ; 06220: v_cmp_gt_u32_e32 vcc_lo, 16, v1
    dd 0x8b7e6a7e    ; 06224: s_and_b32 exec_lo, exec_lo, vcc_lo
    dd 0xbfa500d1    ; 06228: s_cbranch_execz 209
    dd 0xbf88ff83    ; 0622c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a0604a0    ; 06230: v_add_nc_u32_e32 v3, 32, v2
    dd 0xbf870001    ; 06234: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7c88063d    ; 06238: v_cmp_gt_i32_e32 vcc_lo, s61, v3
    dd 0x8b7e6a7e    ; 0623c: s_and_b32 exec_lo, exec_lo, vcc_lo
    dd 0xbfa500cb    ; 06240: s_cbranch_execz 203
    dd 0xd6460003, 0x04110501    ; 06244: v_lshl_add_u32 v3, v1, 2, v4
    dd 0xbfc00000    ; 0624c: s_wait_loadcnt 0x0
    dd 0xbf880f9f    ; 06250: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d80080, 0x06000003    ; 06254: ds_load_b32 v6, v3 offset:128
    dd 0xd8d80cc0, 0x07000003    ; 0625c: ds_load_b32 v7, v3 offset:3264
    dd 0xd8d81900, 0x08000003    ; 06264: ds_load_b32 v8, v3 offset:6400
    dd 0xd8d82540, 0x09000003    ; 0626c: ds_load_b32 v9, v3 offset:9536
    dd 0xd8d83180, 0x0a000003    ; 06274: ds_load_b32 v10, v3 offset:12672
    dd 0xd8d83dc0, 0x0b000003    ; 0627c: ds_load_b32 v11, v3 offset:15808
    dd 0xd8d84a00, 0x0d000003    ; 06284: ds_load_b32 v13, v3 offset:18944
    dd 0xbf88ff83    ; 0628c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd8d85640, 0x03000003    ; 06290: ds_load_b32 v3, v3 offset:22080
    dd 0xbfc60007    ; 06298: s_wait_dscnt 0x7
    dd 0x060c0c80    ; 0629c: v_add_f32_e32 v6, 0, v6
    dd 0xbfc60006    ; 062a0: s_wait_dscnt 0x6
    dd 0xbf8700a1    ; 062a4: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x060c0f06    ; 062a8: v_add_f32_e32 v6, v6, v7
    dd 0xbfc60005    ; 062ac: s_wait_dscnt 0x5
    dd 0x060c1106    ; 062b0: v_add_f32_e32 v6, v6, v8
    dd 0xbfc60004    ; 062b4: s_wait_dscnt 0x4
    dd 0xbf8700a1    ; 062b8: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x060c1306    ; 062bc: v_add_f32_e32 v6, v6, v9
    dd 0xbfc60003    ; 062c0: s_wait_dscnt 0x3
    dd 0x060c1506    ; 062c4: v_add_f32_e32 v6, v6, v10
    dd 0xbfc60002    ; 062c8: s_wait_dscnt 0x2
    dd 0xbf8700a1    ; 062cc: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x060c1706    ; 062d0: v_add_f32_e32 v6, v6, v11
    dd 0xbfc60001    ; 062d4: s_wait_dscnt 0x1
    dd 0x060c1b06    ; 062d8: v_add_f32_e32 v6, v6, v13
    dd 0xbfc60000    ; 062dc: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 062e0: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870091    ; 062e4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06060706    ; 062e8: v_add_f32_e32 v3, v6, v3
    dd 0xd6fc7c06, 0x040c8c46    ; 062ec: v_div_scale_f32 v6, null, s70, s70, v3
    dd 0xd6fc6a07, 0x040c8d03    ; 062f4: v_div_scale_f32 v7, vcc_lo, v3, s70, v3
    dd 0xbf8702a2    ; 062fc: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(TRANS32_DEP_1)
    dd 0x7e105506    ; 06300: v_rcp_f32_e32 v8, v6
    dd 0x7e000000    ; 06304: v_nop
    dd 0xd6130009, 0x23ca1106    ; 06308: v_fma_f32 v9, -v6, v8, 1.0
    dd 0xbf870091    ; 06310: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x56101109    ; 06314: v_fmac_f32_e32 v8, v9, v8
    dd 0x10121107    ; 06318: v_mul_f32_e32 v9, v7, v8
    dd 0xbf870091    ; 0631c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd613000a, 0x241e1306    ; 06320: v_fma_f32 v10, -v6, v9, v7
    dd 0x5612110a    ; 06328: v_fmac_f32_e32 v9, v10, v8
    dd 0xbf870091    ; 0632c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6130006, 0x241e1306    ; 06330: v_fma_f32 v6, -v6, v9, v7
    dd 0xd6370006, 0x04261106    ; 06338: v_div_fmas_f32 v6, v6, v8, v9
    dd 0xbf870091    ; 06340: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6270006, 0x040c8d06    ; 06344: v_div_fixup_f32 v6, v6, s70, v3
    dd 0xd5010006, 0x00020706    ; 0634c: v_cndmask_b32_e64 v6, v6, v3, s0
    dd 0xbe82007e    ; 06354: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 06358: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d3c0cff, 0x41a00000    ; 0635c: v_cmpx_nlt_f32_e32 0x41a00000, v6
    dd 0xbfa50050    ; 06364: s_cbranch_execz 80
    dd 0xd5080103, 0x0201ff06, 0xbfb8aa3b    ; 06368: v_mul_f32_e64 v3, |v6|, 0xbfb8aa3b
    dd 0xd41b016a, 0x0201ff06, 0x42ce8ed0    ; 06374: v_cmp_ngt_f32_e64 vcc_lo, |v6|, 0x42ce8ed0
    dd 0xd41e0101, 0x0201ff06, 0xc2b17218    ; 06380: v_cmp_nlt_f32_e64 s1, |v6|, 0xc2b17218
    dd 0xbf870123    ; 0638c: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x7e104703    ; 06390: v_rndne_f32_e32 v8, v3
    dd 0xd6130109, 0x840dff06, 0xbfb8aa3b    ; 06394: v_fma_f32 v9, |v6|, 0xbfb8aa3b, -v3
    dd 0x08061103    ; 063a0: v_sub_f32_e32 v3, v3, v8
    dd 0xbf870122    ; 063a4: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xd6130109, 0x0425ff06, 0xb2a5705f    ; 063a8: v_fma_f32 v9, |v6|, 0xb2a5705f, v9
    dd 0x7e101108    ; 063b4: v_cvt_i32_f32_e32 v8, v8
    dd 0x06061303    ; 063b8: v_add_f32_e32 v3, v3, v9
    dd 0xbf8702a1    ; 063bc: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(TRANS32_DEP_1)
    dd 0x7e064b03    ; 063c0: v_exp_f32_e32 v3, v3
    dd 0x7e000000    ; 063c4: v_nop
    dd 0xd71c0003, 0x02021103    ; 063c8: v_ldexp_f32 v3, v3, v8
    dd 0xbf870091    ; 063d0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x02060680    ; 063d4: v_cndmask_b32_e32 v3, 0, v3, vcc_lo
    dd 0xd5010003, 0x000606ff, 0x7f800000    ; 063d8: v_cndmask_b32_e64 v3, 0x7f800000, v3, s1
    dd 0xbe81007e    ; 063e4: s_mov_b32 s1, exec_lo
    dd 0xbf870001    ; 063e8: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d3606ff, 0x3c23d70a    ; 063ec: v_cmpx_ngt_f32_e32 0x3c23d70a, v3
    dd 0x8d01017e    ; 063f4: s_xor_b32 s1, exec_lo, s1
    dd 0xbfa5001e    ; 063f8: s_cbranch_execz 30
    dd 0x060e06f2    ; 063fc: v_add_f32_e32 v7, 1.0, v3
    dd 0xbf870131    ; 06400: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0x7c280eff, 0x00800000    ; 06404: v_cmp_gt_f32_e32 vcc_lo, 0x800000, v7
    dd 0xd5010008, 0x01a94080    ; 0640c: v_cndmask_b32_e64 v8, 0, 32, vcc_lo
    dd 0xd5010009, 0x01a9fe80, 0x41b17218    ; 06414: v_cndmask_b32_e64 v9, 0, 0x41b17218, vcc_lo
    dd 0xd71c0007, 0x02021107    ; 06420: v_ldexp_f32 v7, v7, v8
    dd 0xbf8702a1    ; 06428: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(TRANS32_DEP_1)
    dd 0x7e0e4f07    ; 0642c: v_log_f32_e32 v7, v7
    dd 0x7e000000    ; 06430: v_nop
    dd 0x10100eff, 0x3f317217    ; 06434: v_mul_f32_e32 v8, 0x3f317217, v7
    dd 0xd411016a, 0x0201ff07, 0x7f800000    ; 0643c: v_cmp_lt_f32_e64 vcc_lo, |v7|, 0x7f800000
    dd 0xbf870092    ; 06448: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd613000a, 0x8421ff07, 0x3f317217    ; 0644c: v_fma_f32 v10, v7, 0x3f317217, -v8
    dd 0x58141507, 0x3377d1cf    ; 06458: v_fmamk_f32 v10, v7, 0x3377d1cf, v10
    dd 0xbf870091    ; 06460: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06101508    ; 06464: v_add_f32_e32 v8, v8, v10
    dd 0x020e1107    ; 06468: v_cndmask_b32_e32 v7, v7, v8, vcc_lo
    dd 0xbf870001    ; 0646c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x080e1307    ; 06470: v_sub_f32_e32 v7, v7, v9
    dd 0xbe813001    ; 06474: s_and_not1_saveexec_b32 s1, s1
    dd 0x100e06ff, 0xbeaaaaab    ; 06478: v_mul_f32_e32 v7, 0xbeaaaaab, v3
    dd 0xbf870091    ; 06480: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x060e0ef0    ; 06484: v_add_f32_e32 v7, 0.5, v7
    dd 0x100e0f03    ; 06488: v_mul_f32_e32 v7, v3, v7
    dd 0xbf870091    ; 0648c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x080e0ef2    ; 06490: v_sub_f32_e32 v7, 1.0, v7
    dd 0x100e0f03    ; 06494: v_mul_f32_e32 v7, v3, v7
    dd 0x8c7e017e    ; 06498: s_or_b32 exec_lo, exec_lo, s1
    dd 0x2c060c80    ; 0649c: v_max_num_f32_e32 v3, 0, v6
    dd 0xbf870001    ; 064a0: s_delay_alu instid0(VALU_DEP_1)
    dd 0x060c0f03    ; 064a4: v_add_f32_e32 v6, v3, v7
    dd 0x8c7e027e    ; 064a8: s_or_b32 exec_lo, exec_lo, s2
    dd 0xd6fa0008, 0x02007b0c    ; 064ac: v_mad_nc_u64_u32 v[8:9], v12, s61, 0
    dd 0x3406049f    ; 064b4: v_ashrrev_i32_e32 v3, 31, v2
    dd 0xbf870223    ; 064b8: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0x7c280cff, 0x0f800000    ; 064bc: v_cmp_gt_f32_e32 vcc_lo, 0xf800000, v6
    dd 0x100e0cff, 0x4f800000    ; 064c4: v_mul_f32_e32 v7, 0x4f800000, v6
    dd 0xd6350009, 0x04247b05    ; 064cc: v_mad_u32 v9, v5, s61, v9
    dd 0xbf870092    ; 064d4: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x020a0f06    ; 064d8: v_cndmask_b32_e32 v5, v6, v7, vcc_lo
    dd 0x7e146705    ; 064dc: v_sqrt_f32_e32 v10, v5
    dd 0xd47e0001, 0x0201ff05, 0x00000260    ; 064e0: v_cmp_class_f32_e64 s1, v5, 0x260
    dd 0xbf870093    ; 064ec: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6520006, 0x00c90508    ; 064f0: v_lshl_add_u64 v[6:7], v[8:9], 2, s[50:51]
    dd 0xd6520006, 0x04190502    ; 064f8: v_lshl_add_u64 v[6:7], v[2:3], 2, v[6:7]
    dd 0xbf870095    ; 06500: s_delay_alu instid0(TRANS32_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf4100c1, 0x000a0081, 0x08000a03    ; 06504: v_dual_add_nc_u32 v3, -1, v10 :: v_dual_add_nc_u32 v8, 1, v10
    dd 0xcf4d3103, 0x050a1308, 0x0b050a09    ; 06510: v_dual_fma_f32 v9, -v3, v10, v5 :: v_dual_fma_f32 v11, -v8, v10, v5
    dd 0xbf870111    ; 0651c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd4160002, 0x02021280    ; 06520: v_cmp_ge_f32_e64 s2, 0, v9
    dd 0xd4110003, 0x02021680    ; 06528: v_cmp_lt_f32_e64 s3, 0, v11
    dd 0xbf870092    ; 06530: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010003, 0x000a070a    ; 06534: v_cndmask_b32_e64 v3, v10, v3, s2
    dd 0xd5010003, 0x000e1103    ; 0653c: v_cndmask_b32_e64 v3, v3, v8, s3
    dd 0xbf870091    ; 06544: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x101006ff, 0x37800000    ; 06548: v_mul_f32_e32 v8, 0x37800000, v3
    dd 0x02061103    ; 06550: v_cndmask_b32_e32 v3, v3, v8, vcc_lo
    dd 0xbf870001    ; 06554: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd5010003, 0x00060b03    ; 06558: v_cndmask_b32_e64 v3, v3, v5, s1
    dd 0xbf880f9f    ; 06560: s_wait_alu depctr_va_vdst(0)
    dd 0xee06807c, 0x01880000, 0x00008006    ; 06564: global_store_b32 v[6:7], v3, off offset:128 scope:SCOPE_DEV
    dd 0xbfc50000    ; 06570: s_wait_xcnt 0x0
    dd 0x8c7e047e    ; 06574: s_or_b32 exec_lo, exec_lo, s4
    dd 0x4a0a1888    ; 06578: v_add_nc_u32_e32 v5, 8, v12
    dd 0xbe84007e    ; 0657c: s_mov_b32 s4, exec_lo
    dd 0xbf870001    ; 06580: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d880a3c    ; 06584: v_cmpx_gt_i32_e32 s60, v5
    dd 0xbfa501a6    ; 06588: s_cbranch_execz 422
    dd 0xbfc00000    ; 0658c: s_wait_loadcnt 0x0
    dd 0xbf88ff83    ; 06590: s_wait_alu depctr_vm_vsrc(0)
    dd 0x340c0a9f    ; 06594: v_ashrrev_i32_e32 v6, 31, v5
    dd 0xbe85007e    ; 06598: s_mov_b32 s5, exec_lo
    dd 0x7d88043d    ; 0659c: v_cmpx_gt_i32_e32 s61, v2
    dd 0xbfa500cb    ; 065a0: s_cbranch_execz 203
    dd 0xd6460003, 0x04110501    ; 065a4: v_lshl_add_u32 v3, v1, 2, v4
    dd 0xbf880f9f    ; 065ac: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d80620, 0x07000003    ; 065b0: ds_load_b32 v7, v3 offset:1568
    dd 0xd8d81260, 0x08000003    ; 065b8: ds_load_b32 v8, v3 offset:4704
    dd 0xd8d81ea0, 0x09000003    ; 065c0: ds_load_b32 v9, v3 offset:7840
    dd 0xd8d82ae0, 0x0a000003    ; 065c8: ds_load_b32 v10, v3 offset:10976
    dd 0xd8d83720, 0x0b000003    ; 065d0: ds_load_b32 v11, v3 offset:14112
    dd 0xd8d84360, 0x0d000003    ; 065d8: ds_load_b32 v13, v3 offset:17248
    dd 0xd8d84fa0, 0x0e000003    ; 065e0: ds_load_b32 v14, v3 offset:20384
    dd 0xbf88ff83    ; 065e8: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd8d85be0, 0x03000003    ; 065ec: ds_load_b32 v3, v3 offset:23520
    dd 0xbfc60007    ; 065f4: s_wait_dscnt 0x7
    dd 0x060e0e80    ; 065f8: v_add_f32_e32 v7, 0, v7
    dd 0xbfc60006    ; 065fc: s_wait_dscnt 0x6
    dd 0xbf8700a1    ; 06600: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x060e1107    ; 06604: v_add_f32_e32 v7, v7, v8
    dd 0xbfc60005    ; 06608: s_wait_dscnt 0x5
    dd 0x060e1307    ; 0660c: v_add_f32_e32 v7, v7, v9
    dd 0xbfc60004    ; 06610: s_wait_dscnt 0x4
    dd 0xbf8700a1    ; 06614: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x060e1507    ; 06618: v_add_f32_e32 v7, v7, v10
    dd 0xbfc60003    ; 0661c: s_wait_dscnt 0x3
    dd 0x060e1707    ; 06620: v_add_f32_e32 v7, v7, v11
    dd 0xbfc60002    ; 06624: s_wait_dscnt 0x2
    dd 0xbf8700a1    ; 06628: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x060e1b07    ; 0662c: v_add_f32_e32 v7, v7, v13
    dd 0xbfc60001    ; 06630: s_wait_dscnt 0x1
    dd 0x060e1d07    ; 06634: v_add_f32_e32 v7, v7, v14
    dd 0xbfc60000    ; 06638: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 0663c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870091    ; 06640: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06060707    ; 06644: v_add_f32_e32 v3, v7, v3
    dd 0xd6fc7c07, 0x040c8c46    ; 06648: v_div_scale_f32 v7, null, s70, s70, v3
    dd 0xd6fc6a08, 0x040c8d03    ; 06650: v_div_scale_f32 v8, vcc_lo, v3, s70, v3
    dd 0xbf8702a2    ; 06658: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(TRANS32_DEP_1)
    dd 0x7e125507    ; 0665c: v_rcp_f32_e32 v9, v7
    dd 0x7e000000    ; 06660: v_nop
    dd 0xd613000a, 0x23ca1307    ; 06664: v_fma_f32 v10, -v7, v9, 1.0
    dd 0xbf870091    ; 0666c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x5612130a    ; 06670: v_fmac_f32_e32 v9, v10, v9
    dd 0x10141308    ; 06674: v_mul_f32_e32 v10, v8, v9
    dd 0xbf870091    ; 06678: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd613000b, 0x24221507    ; 0667c: v_fma_f32 v11, -v7, v10, v8
    dd 0x5614130b    ; 06684: v_fmac_f32_e32 v10, v11, v9
    dd 0xbf870091    ; 06688: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6130007, 0x24221507    ; 0668c: v_fma_f32 v7, -v7, v10, v8
    dd 0xd6370007, 0x042a1307    ; 06694: v_div_fmas_f32 v7, v7, v9, v10
    dd 0xbf870091    ; 0669c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6270007, 0x040c8d07    ; 066a0: v_div_fixup_f32 v7, v7, s70, v3
    dd 0xd5010007, 0x00020707    ; 066a8: v_cndmask_b32_e64 v7, v7, v3, s0
    dd 0xbe82007e    ; 066b0: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 066b4: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d3c0eff, 0x41a00000    ; 066b8: v_cmpx_nlt_f32_e32 0x41a00000, v7
    dd 0xbfa50050    ; 066c0: s_cbranch_execz 80
    dd 0xd5080103, 0x0201ff07, 0xbfb8aa3b    ; 066c4: v_mul_f32_e64 v3, |v7|, 0xbfb8aa3b
    dd 0xd41b016a, 0x0201ff07, 0x42ce8ed0    ; 066d0: v_cmp_ngt_f32_e64 vcc_lo, |v7|, 0x42ce8ed0
    dd 0xd41e0101, 0x0201ff07, 0xc2b17218    ; 066dc: v_cmp_nlt_f32_e64 s1, |v7|, 0xc2b17218
    dd 0xbf870123    ; 066e8: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x7e124703    ; 066ec: v_rndne_f32_e32 v9, v3
    dd 0xd613010a, 0x840dff07, 0xbfb8aa3b    ; 066f0: v_fma_f32 v10, |v7|, 0xbfb8aa3b, -v3
    dd 0x08061303    ; 066fc: v_sub_f32_e32 v3, v3, v9
    dd 0xbf870122    ; 06700: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xd613010a, 0x0429ff07, 0xb2a5705f    ; 06704: v_fma_f32 v10, |v7|, 0xb2a5705f, v10
    dd 0x7e121109    ; 06710: v_cvt_i32_f32_e32 v9, v9
    dd 0x06061503    ; 06714: v_add_f32_e32 v3, v3, v10
    dd 0xbf8702a1    ; 06718: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(TRANS32_DEP_1)
    dd 0x7e064b03    ; 0671c: v_exp_f32_e32 v3, v3
    dd 0x7e000000    ; 06720: v_nop
    dd 0xd71c0003, 0x02021303    ; 06724: v_ldexp_f32 v3, v3, v9
    dd 0xbf870091    ; 0672c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x02060680    ; 06730: v_cndmask_b32_e32 v3, 0, v3, vcc_lo
    dd 0xd5010003, 0x000606ff, 0x7f800000    ; 06734: v_cndmask_b32_e64 v3, 0x7f800000, v3, s1
    dd 0xbe81007e    ; 06740: s_mov_b32 s1, exec_lo
    dd 0xbf870001    ; 06744: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d3606ff, 0x3c23d70a    ; 06748: v_cmpx_ngt_f32_e32 0x3c23d70a, v3
    dd 0x8d01017e    ; 06750: s_xor_b32 s1, exec_lo, s1
    dd 0xbfa5001e    ; 06754: s_cbranch_execz 30
    dd 0x061006f2    ; 06758: v_add_f32_e32 v8, 1.0, v3
    dd 0xbf870131    ; 0675c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0x7c2810ff, 0x00800000    ; 06760: v_cmp_gt_f32_e32 vcc_lo, 0x800000, v8
    dd 0xd5010009, 0x01a94080    ; 06768: v_cndmask_b32_e64 v9, 0, 32, vcc_lo
    dd 0xd501000a, 0x01a9fe80, 0x41b17218    ; 06770: v_cndmask_b32_e64 v10, 0, 0x41b17218, vcc_lo
    dd 0xd71c0008, 0x02021308    ; 0677c: v_ldexp_f32 v8, v8, v9
    dd 0xbf8702a1    ; 06784: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(TRANS32_DEP_1)
    dd 0x7e104f08    ; 06788: v_log_f32_e32 v8, v8
    dd 0x7e000000    ; 0678c: v_nop
    dd 0x101210ff, 0x3f317217    ; 06790: v_mul_f32_e32 v9, 0x3f317217, v8
    dd 0xd411016a, 0x0201ff08, 0x7f800000    ; 06798: v_cmp_lt_f32_e64 vcc_lo, |v8|, 0x7f800000
    dd 0xbf870092    ; 067a4: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd613000b, 0x8425ff08, 0x3f317217    ; 067a8: v_fma_f32 v11, v8, 0x3f317217, -v9
    dd 0x58161708, 0x3377d1cf    ; 067b4: v_fmamk_f32 v11, v8, 0x3377d1cf, v11
    dd 0xbf870091    ; 067bc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06121709    ; 067c0: v_add_f32_e32 v9, v9, v11
    dd 0x02101308    ; 067c4: v_cndmask_b32_e32 v8, v8, v9, vcc_lo
    dd 0xbf870001    ; 067c8: s_delay_alu instid0(VALU_DEP_1)
    dd 0x08101508    ; 067cc: v_sub_f32_e32 v8, v8, v10
    dd 0xbe813001    ; 067d0: s_and_not1_saveexec_b32 s1, s1
    dd 0x101006ff, 0xbeaaaaab    ; 067d4: v_mul_f32_e32 v8, 0xbeaaaaab, v3
    dd 0xbf870091    ; 067dc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x061010f0    ; 067e0: v_add_f32_e32 v8, 0.5, v8
    dd 0x10101103    ; 067e4: v_mul_f32_e32 v8, v3, v8
    dd 0xbf870091    ; 067e8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x081010f2    ; 067ec: v_sub_f32_e32 v8, 1.0, v8
    dd 0x10101103    ; 067f0: v_mul_f32_e32 v8, v3, v8
    dd 0x8c7e017e    ; 067f4: s_or_b32 exec_lo, exec_lo, s1
    dd 0x2c060e80    ; 067f8: v_max_num_f32_e32 v3, 0, v7
    dd 0xbf870001    ; 067fc: s_delay_alu instid0(VALU_DEP_1)
    dd 0x060e1103    ; 06800: v_add_f32_e32 v7, v3, v8
    dd 0x8c7e027e    ; 06804: s_or_b32 exec_lo, exec_lo, s2
    dd 0xd6fa0008, 0x02007b05    ; 06808: v_mad_nc_u64_u32 v[8:9], v5, s61, 0
    dd 0x3406049f    ; 06810: v_ashrrev_i32_e32 v3, 31, v2
    dd 0xbf870223    ; 06814: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0x7c280eff, 0x0f800000    ; 06818: v_cmp_gt_f32_e32 vcc_lo, 0xf800000, v7
    dd 0x10140eff, 0x4f800000    ; 06820: v_mul_f32_e32 v10, 0x4f800000, v7
    dd 0xd6350009, 0x04247b06    ; 06828: v_mad_u32 v9, v6, s61, v9
    dd 0xbf870092    ; 06830: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x020e1507    ; 06834: v_cndmask_b32_e32 v7, v7, v10, vcc_lo
    dd 0x7e146707    ; 06838: v_sqrt_f32_e32 v10, v7
    dd 0xd47e0001, 0x0201ff07, 0x00000260    ; 0683c: v_cmp_class_f32_e64 s1, v7, 0x260
    dd 0xbf870093    ; 06848: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6520008, 0x00c90508    ; 0684c: v_lshl_add_u64 v[8:9], v[8:9], 2, s[50:51]
    dd 0xd6520008, 0x04210502    ; 06854: v_lshl_add_u64 v[8:9], v[2:3], 2, v[8:9]
    dd 0xbf870095    ; 0685c: s_delay_alu instid0(TRANS32_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf4100c1, 0x000a0081, 0x0b000a03    ; 06860: v_dual_add_nc_u32 v3, -1, v10 :: v_dual_add_nc_u32 v11, 1, v10
    dd 0xd613000d, 0x241e1503    ; 0686c: v_fma_f32 v13, -v3, v10, v7
    dd 0xbf870112    ; 06874: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd613000e, 0x241e150b    ; 06878: v_fma_f32 v14, -v11, v10, v7
    dd 0xd4160002, 0x02021a80    ; 06880: v_cmp_ge_f32_e64 s2, 0, v13
    dd 0xbf870112    ; 06888: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd4110003, 0x02021c80    ; 0688c: v_cmp_lt_f32_e64 s3, 0, v14
    dd 0xd5010003, 0x000a070a    ; 06894: v_cndmask_b32_e64 v3, v10, v3, s2
    dd 0xbf870091    ; 0689c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010003, 0x000e1703    ; 068a0: v_cndmask_b32_e64 v3, v3, v11, s3
    dd 0x101406ff, 0x37800000    ; 068a8: v_mul_f32_e32 v10, 0x37800000, v3
    dd 0xbf870091    ; 068b0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x02061503    ; 068b4: v_cndmask_b32_e32 v3, v3, v10, vcc_lo
    dd 0xd5010003, 0x00060f03    ; 068b8: v_cndmask_b32_e64 v3, v3, v7, s1
    dd 0xbf880f9f    ; 068c0: s_wait_alu depctr_va_vdst(0)
    dd 0xee06807c, 0x01880000, 0x00000008    ; 068c4: global_store_b32 v[8:9], v3, off scope:SCOPE_DEV
    dd 0xbfc50000    ; 068d0: s_wait_xcnt 0x0
    dd 0x8c7e057e    ; 068d4: s_or_b32 exec_lo, exec_lo, s5
    dd 0x7c980290    ; 068d8: v_cmp_gt_u32_e32 vcc_lo, 16, v1
    dd 0x8b7e6a7e    ; 068dc: s_and_b32 exec_lo, exec_lo, vcc_lo
    dd 0xbfa500d0    ; 068e0: s_cbranch_execz 208
    dd 0xbf88ff83    ; 068e4: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a0604a0    ; 068e8: v_add_nc_u32_e32 v3, 32, v2
    dd 0xbf870001    ; 068ec: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7c88063d    ; 068f0: v_cmp_gt_i32_e32 vcc_lo, s61, v3
    dd 0x8b7e6a7e    ; 068f4: s_and_b32 exec_lo, exec_lo, vcc_lo
    dd 0xbfa500ca    ; 068f8: s_cbranch_execz 202
    dd 0xd6460003, 0x04110501    ; 068fc: v_lshl_add_u32 v3, v1, 2, v4
    dd 0xbf880f9f    ; 06904: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d806a0, 0x04000003    ; 06908: ds_load_b32 v4, v3 offset:1696
    dd 0xd8d812e0, 0x07000003    ; 06910: ds_load_b32 v7, v3 offset:4832
    dd 0xd8d81f20, 0x08000003    ; 06918: ds_load_b32 v8, v3 offset:7968
    dd 0xd8d82b60, 0x09000003    ; 06920: ds_load_b32 v9, v3 offset:11104
    dd 0xd8d837a0, 0x0a000003    ; 06928: ds_load_b32 v10, v3 offset:14240
    dd 0xd8d843e0, 0x0b000003    ; 06930: ds_load_b32 v11, v3 offset:17376
    dd 0xd8d85020, 0x0d000003    ; 06938: ds_load_b32 v13, v3 offset:20512
    dd 0xbf88ff83    ; 06940: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd8d85c60, 0x03000003    ; 06944: ds_load_b32 v3, v3 offset:23648
    dd 0xbfc60007    ; 0694c: s_wait_dscnt 0x7
    dd 0x06080880    ; 06950: v_add_f32_e32 v4, 0, v4
    dd 0xbfc60006    ; 06954: s_wait_dscnt 0x6
    dd 0xbf8700a1    ; 06958: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x06080f04    ; 0695c: v_add_f32_e32 v4, v4, v7
    dd 0xbfc60005    ; 06960: s_wait_dscnt 0x5
    dd 0x06081104    ; 06964: v_add_f32_e32 v4, v4, v8
    dd 0xbfc60004    ; 06968: s_wait_dscnt 0x4
    dd 0xbf8700a1    ; 0696c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x06081304    ; 06970: v_add_f32_e32 v4, v4, v9
    dd 0xbfc60003    ; 06974: s_wait_dscnt 0x3
    dd 0x06081504    ; 06978: v_add_f32_e32 v4, v4, v10
    dd 0xbfc60002    ; 0697c: s_wait_dscnt 0x2
    dd 0xbf8700a1    ; 06980: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x06081704    ; 06984: v_add_f32_e32 v4, v4, v11
    dd 0xbfc60001    ; 06988: s_wait_dscnt 0x1
    dd 0x06081b04    ; 0698c: v_add_f32_e32 v4, v4, v13
    dd 0xbfc60000    ; 06990: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 06994: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870091    ; 06998: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06060704    ; 0699c: v_add_f32_e32 v3, v4, v3
    dd 0xd6fc7c04, 0x040c8c46    ; 069a0: v_div_scale_f32 v4, null, s70, s70, v3
    dd 0xd6fc6a07, 0x040c8d03    ; 069a8: v_div_scale_f32 v7, vcc_lo, v3, s70, v3
    dd 0xbf8702a2    ; 069b0: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(TRANS32_DEP_1)
    dd 0x7e105504    ; 069b4: v_rcp_f32_e32 v8, v4
    dd 0x7e000000    ; 069b8: v_nop
    dd 0xd6130009, 0x23ca1104    ; 069bc: v_fma_f32 v9, -v4, v8, 1.0
    dd 0xbf870091    ; 069c4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x56101109    ; 069c8: v_fmac_f32_e32 v8, v9, v8
    dd 0x10121107    ; 069cc: v_mul_f32_e32 v9, v7, v8
    dd 0xbf870091    ; 069d0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd613000a, 0x241e1304    ; 069d4: v_fma_f32 v10, -v4, v9, v7
    dd 0x5612110a    ; 069dc: v_fmac_f32_e32 v9, v10, v8
    dd 0xbf870091    ; 069e0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6130004, 0x241e1304    ; 069e4: v_fma_f32 v4, -v4, v9, v7
    dd 0xd6370004, 0x04261104    ; 069ec: v_div_fmas_f32 v4, v4, v8, v9
    dd 0xbf870091    ; 069f4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6270004, 0x040c8d04    ; 069f8: v_div_fixup_f32 v4, v4, s70, v3
    dd 0xd5010004, 0x00020704    ; 06a00: v_cndmask_b32_e64 v4, v4, v3, s0
    dd 0xbe81007e    ; 06a08: s_mov_b32 s1, exec_lo
    dd 0xbf870001    ; 06a0c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d3c08ff, 0x41a00000    ; 06a10: v_cmpx_nlt_f32_e32 0x41a00000, v4
    dd 0xbfa50050    ; 06a18: s_cbranch_execz 80
    dd 0xd5080103, 0x0201ff04, 0xbfb8aa3b    ; 06a1c: v_mul_f32_e64 v3, |v4|, 0xbfb8aa3b
    dd 0xd41b016a, 0x0201ff04, 0x42ce8ed0    ; 06a28: v_cmp_ngt_f32_e64 vcc_lo, |v4|, 0x42ce8ed0
    dd 0xd41e0100, 0x0201ff04, 0xc2b17218    ; 06a34: v_cmp_nlt_f32_e64 s0, |v4|, 0xc2b17218
    dd 0xbf870123    ; 06a40: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x7e104703    ; 06a44: v_rndne_f32_e32 v8, v3
    dd 0xd6130109, 0x840dff04, 0xbfb8aa3b    ; 06a48: v_fma_f32 v9, |v4|, 0xbfb8aa3b, -v3
    dd 0x08061103    ; 06a54: v_sub_f32_e32 v3, v3, v8
    dd 0xbf870122    ; 06a58: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xd6130109, 0x0425ff04, 0xb2a5705f    ; 06a5c: v_fma_f32 v9, |v4|, 0xb2a5705f, v9
    dd 0x7e101108    ; 06a68: v_cvt_i32_f32_e32 v8, v8
    dd 0x06061303    ; 06a6c: v_add_f32_e32 v3, v3, v9
    dd 0xbf8702a1    ; 06a70: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(TRANS32_DEP_1)
    dd 0x7e064b03    ; 06a74: v_exp_f32_e32 v3, v3
    dd 0x7e000000    ; 06a78: v_nop
    dd 0xd71c0003, 0x02021103    ; 06a7c: v_ldexp_f32 v3, v3, v8
    dd 0xbf870091    ; 06a84: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x02060680    ; 06a88: v_cndmask_b32_e32 v3, 0, v3, vcc_lo
    dd 0xd5010003, 0x000206ff, 0x7f800000    ; 06a8c: v_cndmask_b32_e64 v3, 0x7f800000, v3, s0
    dd 0xbe80007e    ; 06a98: s_mov_b32 s0, exec_lo
    dd 0xbf870001    ; 06a9c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d3606ff, 0x3c23d70a    ; 06aa0: v_cmpx_ngt_f32_e32 0x3c23d70a, v3
    dd 0x8d00007e    ; 06aa8: s_xor_b32 s0, exec_lo, s0
    dd 0xbfa5001e    ; 06aac: s_cbranch_execz 30
    dd 0x060e06f2    ; 06ab0: v_add_f32_e32 v7, 1.0, v3
    dd 0xbf870131    ; 06ab4: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0x7c280eff, 0x00800000    ; 06ab8: v_cmp_gt_f32_e32 vcc_lo, 0x800000, v7
    dd 0xd5010008, 0x01a94080    ; 06ac0: v_cndmask_b32_e64 v8, 0, 32, vcc_lo
    dd 0xd5010009, 0x01a9fe80, 0x41b17218    ; 06ac8: v_cndmask_b32_e64 v9, 0, 0x41b17218, vcc_lo
    dd 0xd71c0007, 0x02021107    ; 06ad4: v_ldexp_f32 v7, v7, v8
    dd 0xbf8702a1    ; 06adc: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(TRANS32_DEP_1)
    dd 0x7e0e4f07    ; 06ae0: v_log_f32_e32 v7, v7
    dd 0x7e000000    ; 06ae4: v_nop
    dd 0x10100eff, 0x3f317217    ; 06ae8: v_mul_f32_e32 v8, 0x3f317217, v7
    dd 0xd411016a, 0x0201ff07, 0x7f800000    ; 06af0: v_cmp_lt_f32_e64 vcc_lo, |v7|, 0x7f800000
    dd 0xbf870092    ; 06afc: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd613000a, 0x8421ff07, 0x3f317217    ; 06b00: v_fma_f32 v10, v7, 0x3f317217, -v8
    dd 0x58141507, 0x3377d1cf    ; 06b0c: v_fmamk_f32 v10, v7, 0x3377d1cf, v10
    dd 0xbf870091    ; 06b14: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06101508    ; 06b18: v_add_f32_e32 v8, v8, v10
    dd 0x020e1107    ; 06b1c: v_cndmask_b32_e32 v7, v7, v8, vcc_lo
    dd 0xbf870001    ; 06b20: s_delay_alu instid0(VALU_DEP_1)
    dd 0x080e1307    ; 06b24: v_sub_f32_e32 v7, v7, v9
    dd 0xbe803000    ; 06b28: s_and_not1_saveexec_b32 s0, s0
    dd 0x100e06ff, 0xbeaaaaab    ; 06b2c: v_mul_f32_e32 v7, 0xbeaaaaab, v3
    dd 0xbf870091    ; 06b34: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x060e0ef0    ; 06b38: v_add_f32_e32 v7, 0.5, v7
    dd 0x100e0f03    ; 06b3c: v_mul_f32_e32 v7, v3, v7
    dd 0xbf870091    ; 06b40: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x080e0ef2    ; 06b44: v_sub_f32_e32 v7, 1.0, v7
    dd 0x100e0f03    ; 06b48: v_mul_f32_e32 v7, v3, v7
    dd 0x8c7e007e    ; 06b4c: s_or_b32 exec_lo, exec_lo, s0
    dd 0x2c060880    ; 06b50: v_max_num_f32_e32 v3, 0, v4
    dd 0xbf870001    ; 06b54: s_delay_alu instid0(VALU_DEP_1)
    dd 0x06080f03    ; 06b58: v_add_f32_e32 v4, v3, v7
    dd 0x8c7e017e    ; 06b5c: s_or_b32 exec_lo, exec_lo, s1
    dd 0xd6fa0008, 0x02007b05    ; 06b60: v_mad_nc_u64_u32 v[8:9], v5, s61, 0
    dd 0x3406049f    ; 06b68: v_ashrrev_i32_e32 v3, 31, v2
    dd 0xbf870223    ; 06b6c: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0x7c2808ff, 0x0f800000    ; 06b70: v_cmp_gt_f32_e32 vcc_lo, 0xf800000, v4
    dd 0x100a08ff, 0x4f800000    ; 06b78: v_mul_f32_e32 v5, 0x4f800000, v4
    dd 0xd6350009, 0x04247b06    ; 06b80: v_mad_u32 v9, v6, s61, v9
    dd 0xbf870092    ; 06b88: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x020c0b04    ; 06b8c: v_cndmask_b32_e32 v6, v4, v5, vcc_lo
    dd 0x7e0e6706    ; 06b90: v_sqrt_f32_e32 v7, v6
    dd 0xd47e0000, 0x0201ff06, 0x00000260    ; 06b94: v_cmp_class_f32_e64 s0, v6, 0x260
    dd 0xbf870093    ; 06ba0: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6520004, 0x00c90508    ; 06ba4: v_lshl_add_u64 v[4:5], v[8:9], 2, s[50:51]
    dd 0xd6520002, 0x04110502    ; 06bac: v_lshl_add_u64 v[2:3], v[2:3], 2, v[4:5]
    dd 0xbf870095    ; 06bb4: s_delay_alu instid0(TRANS32_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf4100c1, 0x00070081, 0x05000704    ; 06bb8: v_dual_add_nc_u32 v4, -1, v7 :: v_dual_add_nc_u32 v5, 1, v7
    dd 0xcf4d3104, 0x06071305, 0x09060708    ; 06bc4: v_dual_fma_f32 v8, -v4, v7, v6 :: v_dual_fma_f32 v9, -v5, v7, v6
    dd 0xbf870111    ; 06bd0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd4160001, 0x02021080    ; 06bd4: v_cmp_ge_f32_e64 s1, 0, v8
    dd 0xd4110002, 0x02021280    ; 06bdc: v_cmp_lt_f32_e64 s2, 0, v9
    dd 0xbf870092    ; 06be4: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010004, 0x00060907    ; 06be8: v_cndmask_b32_e64 v4, v7, v4, s1
    dd 0xd5010004, 0x000a0b04    ; 06bf0: v_cndmask_b32_e64 v4, v4, v5, s2
    dd 0xbf870091    ; 06bf8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x100a08ff, 0x37800000    ; 06bfc: v_mul_f32_e32 v5, 0x37800000, v4
    dd 0x02080b04    ; 06c04: v_cndmask_b32_e32 v4, v4, v5, vcc_lo
    dd 0xbf870001    ; 06c08: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd5010004, 0x00020d04    ; 06c0c: v_cndmask_b32_e64 v4, v4, v6, s0
    dd 0xbf880f9f    ; 06c14: s_wait_alu depctr_va_vdst(0)
    dd 0xee06807c, 0x02080000, 0x00008002    ; 06c18: global_store_b32 v[2:3], v4, off offset:128 scope:SCOPE_DEV
    dd 0xbfc50000    ; 06c24: s_wait_xcnt 0x0
    dd 0x8c7e047e    ; 06c28: s_or_b32 exec_lo, exec_lo, s4
    dd 0xbfc10000    ; 06c2c: s_wait_storecnt 0x0
    dd 0xbe804ec1    ; 06c30: s_barrier_signal -1
    dd 0xd44a0000, 0x02020080    ; 06c34: v_cmp_eq_u32_e64 s0, 0, v0
    dd 0xbf94ffff    ; 06c3c: s_barrier_wait 0xffff
    dd 0xbe812000    ; 06c40: s_and_saveexec_b32 s1, s0
    dd 0xbfa50014    ; 06c44: s_cbranch_execz 20
    dd 0xbf88ff83    ; 06c48: s_wait_alu depctr_vm_vsrc(0)
    dd 0xca1000ff, 0x02020044, 0x0004b400    ; 06c4c: v_dual_mov_b32 v2, 0x4b400 :: v_dual_mov_b32 v3, s68
    dd 0x8102c14c    ; 06c58: s_add_co_i32 s2, s76, -1
    dd 0xbf870009    ; 06c5c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x7e080202    ; 06c60: v_mov_b32_e32 v4, s2
    dd 0xbf880f9f    ; 06c64: s_wait_alu depctr_va_vdst(0)
    dd 0xee0fc034, 0x02190003, 0x00000403    ; 06c68: global_atomic_inc_u32 v3, v3, v4, s[52:53] offset:4 scale_offset th:TH_ATOMIC_RETURN scope:SCOPE_DEV
    dd 0xbfc00000    ; 06c74: s_wait_loadcnt 0x0
    dd 0x7c940602    ; 06c78: v_cmp_eq_u32_e32 vcc_lo, s2, v3
    dd 0xbfc50000    ; 06c7c: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 06c80: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd5010003, 0x01a90280    ; 06c84: v_cndmask_b32_e64 v3, 0, 1, vcc_lo
    dd 0xbf880f9f    ; 06c8c: s_wait_alu depctr_va_vdst(0)
    dd 0xd8340000, 0x00000302    ; 06c90: ds_store_b32 v2, v3
    dd 0x8c7e017e    ; 06c98: s_or_b32 exec_lo, exec_lo, s1
    dd 0xbfc60000    ; 06c9c: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 06ca0: s_barrier_signal -1
    dd 0xbf88ff83    ; 06ca4: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e0402ff, 0x0004b400    ; 06ca8: v_mov_b32_e32 v2, 0x4b400
    dd 0xbf94ffff    ; 06cb0: s_barrier_wait 0xffff
    dd 0xbf880f9f    ; 06cb4: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d80000, 0x02000002    ; 06cb8: ds_load_b32 v2, v2
    dd 0xbfc60000    ; 06cc0: s_wait_dscnt 0x0
    dd 0x7c940480    ; 06cc4: v_cmp_eq_u32_e32 vcc_lo, 0, v2
    dd 0xbfa419e7    ; 06cc8: s_cbranch_vccnz 6631
    dd 0xbfc00000    ; 06ccc: s_wait_loadcnt 0x0
    dd 0xbfc10000    ; 06cd0: s_wait_storecnt 0x0
    dd 0xee0ac07c, 0x00040000, 0x00000000    ; 06cd4: global_inv scope:SCOPE_SE
    dd 0xbfc00000    ; 06ce0: s_wait_loadcnt 0x0
    dd 0xbf06ff3d, 0x00000080    ; 06ce4: s_cmp_eq_u32 s61, 0x80
    dd 0x980180c1    ; 06cec: s_cselect_b32 s1, -1, 0
    dd 0xbf06833e    ; 06cf0: s_cmp_eq_u32 s62, 3
    dd 0x980280c1    ; 06cf4: s_cselect_b32 s2, -1, 0
    dd 0xbf870499    ; 06cf8: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8b010201    ; 06cfc: s_and_b32 s1, s1, s2
    dd 0x8f1a012b    ; 06d00: s_nor_b32 s26, s43, s1
    dd 0xbf870009    ; 06d04: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b6a1a7e    ; 06d08: s_and_b32 vcc_lo, exec_lo, s26
    dd 0xbfa411eb    ; 06d0c: s_cbranch_vccnz 4587
    dd 0xcf452082, 0x00010088, 0x34543335    ; 06d10: v_dual_lshlrev_b32 v53, 2, v1 :: v_dual_bitop2_b32 v52, 8, v51 bitop3:0x54
    dd 0x8b6a2a7e    ; 06d1c: s_and_b32 vcc_lo, exec_lo, s42
    dd 0xbfa414f0    ; 06d20: s_cbranch_vccnz 5360
    dd 0xbe8900c1    ; 06d24: s_mov_b32 s9, -1
    dd 0xbe980080    ; 06d28: s_mov_b32 s24, 0
    dd 0x8b6a097e    ; 06d2c: s_and_b32 vcc_lo, exec_lo, s9
    dd 0xbfa30a7a    ; 06d30: s_cbranch_vccz 2682
    dd 0xbe99007e    ; 06d34: s_mov_b32 s25, exec_lo
    dd 0x7d88664b    ; 06d38: v_cmpx_gt_i32_e32 s75, v51
    dd 0xbfa50a76    ; 06d3c: s_cbranch_execz 2678
    dd 0xbf88ff83    ; 06d40: s_wait_alu depctr_vm_vsrc(0)
    dd 0xca220080, 0x03026a82    ; 06d44: v_dual_mov_b32 v3, 0 :: v_dual_lshlrev_b32 v2, 2, v53
    dd 0xd4440001, 0x0202684b    ; 06d4c: v_cmp_gt_i32_e64 s1, s75, v52
    dd 0x3a6c6ac0    ; 06d54: v_xor_b32_e32 v54, 64, v53
    dd 0xbf882f9f    ; 06d58: s_wait_alu depctr_va_vdst(2)
    dd 0xee05c030, 0x00000022, 0x00040002    ; 06d5c: global_load_b128 v[34:37], v2, s[48:49] offset:1024
    dd 0x50080432    ; 06d68: v_add_nc_u64_e32 v[4:5], s[50:51], v[2:3]
    dd 0xbf850001    ; 06d6c: s_clause 0x1
    dd 0xee05c030, 0x0000001c, 0x00020002    ; 06d70: global_load_b128 v[28:31], v2, s[48:49] offset:512
    dd 0xee05c030, 0x00000038, 0x00000002    ; 06d7c: global_load_b128 v[56:59], v2, s[48:49]
    dd 0xbfc50000    ; 06d88: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 06d8c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd5010002, 0x00066880    ; 06d90: v_cndmask_b32_e64 v2, 0, v52, s1
    dd 0xd6fb001a, 0x0411ff0c, 0x00000600    ; 06d98: v_mad_nc_i64_i32 v[26:27], v12, 0x600, v[4:5]
    dd 0xbf870092    ; 06da4: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a040442    ; 06da8: v_add_nc_u32_e32 v2, s66, v2
    dd 0xd6fb0020, 0x0411ff02, 0x00000600    ; 06dac: v_mad_nc_i64_i32 v[32:33], v2, 0x600, v[4:5]
    dd 0xbf882f9f    ; 06db8: s_wait_alu depctr_va_vdst(2)
    dd 0xbf850002    ; 06dbc: s_clause 0x2
    dd 0xee05c07c, 0x00000016, 0x0004001a    ; 06dc0: global_load_b128 v[22:25], v[26:27], off offset:1024
    dd 0xee05c07c, 0x00000012, 0x0002001a    ; 06dcc: global_load_b128 v[18:21], v[26:27], off offset:512
    dd 0xee05c07c, 0x0000000e, 0x0000001a    ; 06dd8: global_load_b128 v[14:17], v[26:27], off
    dd 0xbf880f9f    ; 06de4: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850002    ; 06de8: s_clause 0x2
    dd 0xee05c07c, 0x00000002, 0x00000020    ; 06dec: global_load_b128 v[2:5], v[32:33], off
    dd 0xee05c07c, 0x00000006, 0x00020020    ; 06df8: global_load_b128 v[6:9], v[32:33], off offset:512
    dd 0xee05c07c, 0x0000000a, 0x00040020    ; 06e04: global_load_b128 v[10:13], v[32:33], off offset:1024
    dd 0xbfc00005    ; 06e10: s_wait_loadcnt 0x5
    dd 0xcc294026, 0x1a024918    ; 06e14: v_pk_add_f32 v[38:39], v[24:25], v[36:37]
    dd 0xbfc00004    ; 06e1c: s_wait_loadcnt 0x4
    dd 0xcc29402e, 0x1a023d14    ; 06e20: v_pk_add_f32 v[46:47], v[20:21], v[30:31]
    dd 0xbfc00003    ; 06e28: s_wait_loadcnt 0x3
    dd 0xcc29402a, 0x1a027510    ; 06e2c: v_pk_add_f32 v[42:43], v[16:17], v[58:59]
    dd 0xcc294030, 0x1a023912    ; 06e34: v_pk_add_f32 v[48:49], v[18:19], v[28:29]
    dd 0xcc29402c, 0x1a02710e    ; 06e3c: v_pk_add_f32 v[44:45], v[14:15], v[56:57]
    dd 0xcc294028, 0x1a024516    ; 06e44: v_pk_add_f32 v[40:41], v[22:23], v[34:35]
    dd 0xbfc00002    ; 06e4c: s_wait_loadcnt 0x2
    dd 0xbfc50003    ; 06e50: s_wait_xcnt 0x3
    dd 0xbf88ff8f    ; 06e54: s_wait_alu depctr_vm_vsrc(3)
    dd 0xcc29401a, 0x1a027504    ; 06e58: v_pk_add_f32 v[26:27], v[4:5], v[58:59]
    dd 0xbfc00001    ; 06e60: s_wait_loadcnt 0x1
    dd 0xbfc50000    ; 06e64: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 06e68: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcc294020, 0x1a023d08    ; 06e6c: v_pk_add_f32 v[32:33], v[8:9], v[30:31]
    dd 0xcc29401e, 0x1a023906    ; 06e74: v_pk_add_f32 v[30:31], v[6:7], v[28:29]
    dd 0xcc29401c, 0x1a027102    ; 06e7c: v_pk_add_f32 v[28:29], v[2:3], v[56:57]
    dd 0xbfc00000    ; 06e84: s_wait_loadcnt 0x0
    dd 0xcc294024, 0x1a02490c    ; 06e88: v_pk_add_f32 v[36:37], v[12:13], v[36:37]
    dd 0xcc294022, 0x1a02450a    ; 06e90: v_pk_add_f32 v[34:35], v[10:11], v[34:35]
    dd 0xd62a0037, 0x04aa5b2c    ; 06e98: v_max3_num_f32 v55, v44, v45, v42
    dd 0xd62a0038, 0x04ba6330    ; 06ea0: v_max3_num_f32 v56, v48, v49, v46
    dd 0xd62a0039, 0x049a5328    ; 06ea8: v_max3_num_f32 v57, v40, v41, v38
    dd 0xd62a003a, 0x046a3b1c    ; 06eb0: v_max3_num_f32 v58, v28, v29, v26
    dd 0xd62a003b, 0x04823f1e    ; 06eb8: v_max3_num_f32 v59, v30, v31, v32
    dd 0xd62a003c, 0x04924722    ; 06ec0: v_max3_num_f32 v60, v34, v35, v36
    dd 0xd62a0037, 0x04e25737    ; 06ec8: v_max3_num_f32 v55, v55, v43, v56
    dd 0xbf870113    ; 06ed0: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd62a0038, 0x04ee373a    ; 06ed4: v_max3_num_f32 v56, v58, v27, v59
    dd 0xd62a0037, 0x04e65f37    ; 06edc: v_max3_num_f32 v55, v55, v47, v57
    dd 0xbf870092    ; 06ee4: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd62a0038, 0x04f24338    ; 06ee8: v_max3_num_f32 v56, v56, v33, v60
    dd 0xcf28a137, 0x00270138, 0x3700253b    ; 06ef0: v_dual_max_num_f32 v59, v55, v39 :: v_dual_max_num_f32 v55, v56, v37
    dd 0xbf870111    ; 06efc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x7e7002fa, 0xff01613b    ; 06f00: v_mov_b32_dpp v56, v59 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0x7e7202fa, 0xff016137    ; 06f08: v_mov_b32_dpp v57, v55 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf870112    ; 06f10: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x2c70713b    ; 06f14: v_max_num_f32_e32 v56, v59, v56
    dd 0x2c727337    ; 06f18: v_max_num_f32_e32 v57, v55, v57
    dd 0xbf870112    ; 06f1c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x7e7402fa, 0xff016238    ; 06f20: v_mov_b32_dpp v58, v56 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0x7e7802fa, 0xff016239    ; 06f28: v_mov_b32_dpp v60, v57 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 06f30: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xca947538, 0x38387939    ; 06f34: v_dual_max_num_f32 v56, v56, v58 :: v_dual_max_num_f32 v57, v57, v60
    dd 0x7e7402fa, 0xff016438    ; 06f3c: v_mov_b32_dpp v58, v56 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870092    ; 06f44: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x7e7802fa, 0xff016439    ; 06f48: v_mov_b32_dpp v60, v57 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xca947538, 0x38387939    ; 06f50: v_dual_max_num_f32 v56, v56, v58 :: v_dual_max_num_f32 v57, v57, v60
    dd 0xbf870111    ; 06f58: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x7e7402fa, 0xff016838    ; 06f5c: v_mov_b32_dpp v58, v56 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0x7e7802fa, 0xff016839    ; 06f64: v_mov_b32_dpp v60, v57 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf870001    ; 06f6c: s_delay_alu instid0(VALU_DEP_1)
    dd 0xca947538, 0x38387939    ; 06f70: v_dual_max_num_f32 v56, v56, v58 :: v_dual_max_num_f32 v57, v57, v60
    dd 0xbf880f9f    ; 06f78: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x3c003836    ; 06f7c: ds_bpermute_b32 v60, v54, v56
    dd 0xdacc0000, 0x3a003936    ; 06f84: ds_bpermute_b32 v58, v54, v57
    dd 0xbfc60001    ; 06f8c: s_wait_dscnt 0x1
    dd 0xbf88ff87    ; 06f90: s_wait_alu depctr_vm_vsrc(1)
    dd 0x2c707938    ; 06f94: v_max_num_f32_e32 v56, v56, v60
    dd 0xbf870001    ; 06f98: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd412000d, 0x0202713b    ; 06f9c: v_cmp_eq_f32_e64 s13, v59, v56
    dd 0xd412000c, 0x02027127    ; 06fa4: v_cmp_eq_f32_e64 s12, v39, v56
    dd 0xd412000b, 0x02027126    ; 06fac: v_cmp_eq_f32_e64 s11, v38, v56
    dd 0xd412000a, 0x02027129    ; 06fb4: v_cmp_eq_f32_e64 s10, v41, v56
    dd 0xd4120009, 0x02027128    ; 06fbc: v_cmp_eq_f32_e64 s9, v40, v56
    dd 0xd4120008, 0x0202712f    ; 06fc4: v_cmp_eq_f32_e64 s8, v47, v56
    dd 0xd4120007, 0x0202712e    ; 06fcc: v_cmp_eq_f32_e64 s7, v46, v56
    dd 0xd4120006, 0x02027131    ; 06fd4: v_cmp_eq_f32_e64 s6, v49, v56
    dd 0xd4120005, 0x02027130    ; 06fdc: v_cmp_eq_f32_e64 s5, v48, v56
    dd 0xd4120004, 0x0202712b    ; 06fe4: v_cmp_eq_f32_e64 s4, v43, v56
    dd 0xd4120003, 0x0202712a    ; 06fec: v_cmp_eq_f32_e64 s3, v42, v56
    dd 0xd4120002, 0x0202712d    ; 06ff4: v_cmp_eq_f32_e64 s2, v45, v56
    dd 0x7c24712c    ; 06ffc: v_cmp_eq_f32_e32 vcc_lo, v44, v56
    dd 0xd5010038, 0x00311680    ; 07000: v_cndmask_b32_e64 v56, 0, 11, s12
    dd 0xbe8f080d    ; 07008: s_ctz_i32_b32 s15, s13
    dd 0xbf07800d    ; 0700c: s_cmp_lg_u32 s13, 0
    dd 0x981f800f    ; 07010: s_cselect_b32 s31, s15, 0
    dd 0xbf8704a1    ; 07014: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xd5010038, 0x002d1538    ; 07018: v_cndmask_b32_e64 v56, v56, 10, s11
    dd 0x810ec10d    ; 07020: s_add_co_i32 s14, s13, -1
    dd 0x8b0e0e0d    ; 07024: s_and_b32 s14, s13, s14
    dd 0xbf870091    ; 07028: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010038, 0x00291338    ; 0702c: v_cndmask_b32_e64 v56, v56, 9, s10
    dd 0xd5010038, 0x00251138    ; 07034: v_cndmask_b32_e64 v56, v56, 8, s9
    dd 0xbf870091    ; 0703c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010038, 0x00210f38    ; 07040: v_cndmask_b32_e64 v56, v56, 7, s8
    dd 0xd5010038, 0x001d0d38    ; 07048: v_cndmask_b32_e64 v56, v56, 6, s7
    dd 0xbf870091    ; 07050: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010038, 0x00190b38    ; 07054: v_cndmask_b32_e64 v56, v56, 5, s6
    dd 0xd5010038, 0x00150938    ; 0705c: v_cndmask_b32_e64 v56, v56, 4, s5
    dd 0xbf870091    ; 07064: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010038, 0x00110738    ; 07068: v_cndmask_b32_e64 v56, v56, 3, s4
    dd 0xd5010038, 0x000d0538    ; 07070: v_cndmask_b32_e64 v56, v56, 2, s3
    dd 0xbf870091    ; 07078: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010038, 0x00090338    ; 0707c: v_cndmask_b32_e64 v56, v56, 1, s2
    dd 0xd5010038, 0x01a90138    ; 07084: v_cndmask_b32_e64 v56, v56, 0, vcc_lo
    dd 0xbf870091    ; 0708c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf452085, 0x00380083, 0x3c40383b    ; 07090: v_dual_lshlrev_b32 v59, 5, v56 :: v_dual_bitop2_b32 v60, 3, v56 bitop3:0x40
    dd 0x367676ff, 0x7fffff80    ; 0709c: v_and_b32_e32 v59, 0x7fffff80, v59
    dd 0xbf870001    ; 070a4: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd658003b, 0x04d6773c    ; 070a8: v_or3_b32 v59, v60, v59, v53
    dd 0xbfa218ef    ; 070b0: s_cbranch_scc1 6383
    dd 0xbfc60000    ; 070b4: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 070b8: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf289139, 0x003a010e, 0x3a0c1939    ; 070bc: v_dual_max_num_f32 v57, v57, v58 :: v_dual_cndmask_b32 v58, v14, v25, s12
    dd 0xd760001d, 0x02003f3b    ; 070c8: v_readlane_b32 s29, v59, s31
    dd 0xbf870192    ; 070d0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd4120017, 0x02027337    ; 070d4: v_cmp_eq_f32_e64 s23, v55, v57
    dd 0xd501003a, 0x002e313a    ; 070dc: v_cndmask_b32_e64 v58, v58, v24, s11
    dd 0xd4120016, 0x02027325    ; 070e4: v_cmp_eq_f32_e64 s22, v37, v57
    dd 0xd412000b, 0x02027324    ; 070ec: v_cmp_eq_f32_e64 s11, v36, v57
    dd 0xd412000c, 0x02027323    ; 070f4: v_cmp_eq_f32_e64 s12, v35, v57
    dd 0xd412000d, 0x02027322    ; 070fc: v_cmp_eq_f32_e64 s13, v34, v57
    dd 0xd412000e, 0x02027321    ; 07104: v_cmp_eq_f32_e64 s14, v33, v57
    dd 0xd412000f, 0x02027320    ; 0710c: v_cmp_eq_f32_e64 s15, v32, v57
    dd 0xd4120010, 0x0202731f    ; 07114: v_cmp_eq_f32_e64 s16, v31, v57
    dd 0xd4120011, 0x0202731e    ; 0711c: v_cmp_eq_f32_e64 s17, v30, v57
    dd 0xd4120012, 0x0202731b    ; 07124: v_cmp_eq_f32_e64 s18, v27, v57
    dd 0xd4120013, 0x0202731a    ; 0712c: v_cmp_eq_f32_e64 s19, v26, v57
    dd 0xd4120014, 0x0202731d    ; 07134: v_cmp_eq_f32_e64 s20, v29, v57
    dd 0xd4120015, 0x0202731c    ; 0713c: v_cmp_eq_f32_e64 s21, v28, v57
    dd 0xd5010039, 0x002a2f3a    ; 07144: v_cndmask_b32_e64 v57, v58, v23, s10
    dd 0xd501003a, 0x00591680    ; 0714c: v_cndmask_b32_e64 v58, 0, 11, s22
    dd 0xbe8a0817    ; 07154: s_ctz_i32_b32 s10, s23
    dd 0xbf078017    ; 07158: s_cmp_lg_u32 s23, 0
    dd 0xbf870112    ; 0715c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x00262d39    ; 07160: v_cndmask_b32_e64 v57, v57, v22, s9
    dd 0xd501003a, 0x002d153a    ; 07168: v_cndmask_b32_e64 v58, v58, 10, s11
    dd 0x9809800a    ; 07170: s_cselect_b32 s9, s10, 0
    dd 0x811bc117    ; 07174: s_add_co_i32 s27, s23, -1
    dd 0xbf870112    ; 07178: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x00222b39    ; 0717c: v_cndmask_b32_e64 v57, v57, v21, s8
    dd 0xd501003a, 0x0031133a    ; 07184: v_cndmask_b32_e64 v58, v58, 9, s12
    dd 0x8b081b17    ; 0718c: s_and_b32 s8, s23, s27
    dd 0xbf870112    ; 07190: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x001e2939    ; 07194: v_cndmask_b32_e64 v57, v57, v20, s7
    dd 0xd501003a, 0x0035113a    ; 0719c: v_cndmask_b32_e64 v58, v58, 8, s13
    dd 0xbf870112    ; 071a4: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x001a2739    ; 071a8: v_cndmask_b32_e64 v57, v57, v19, s6
    dd 0xd501003a, 0x00390f3a    ; 071b0: v_cndmask_b32_e64 v58, v58, 7, s14
    dd 0xbf870112    ; 071b8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x00162539    ; 071bc: v_cndmask_b32_e64 v57, v57, v18, s5
    dd 0xd501003a, 0x003d0d3a    ; 071c4: v_cndmask_b32_e64 v58, v58, 6, s15
    dd 0xbf870112    ; 071cc: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x00122339    ; 071d0: v_cndmask_b32_e64 v57, v57, v17, s4
    dd 0xd501003a, 0x00410b3a    ; 071d8: v_cndmask_b32_e64 v58, v58, 5, s16
    dd 0xbf870112    ; 071e0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x000e2139    ; 071e4: v_cndmask_b32_e64 v57, v57, v16, s3
    dd 0xd501003a, 0x0045093a    ; 071ec: v_cndmask_b32_e64 v58, v58, 4, s17
    dd 0xbf870112    ; 071f4: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x000a1f39    ; 071f8: v_cndmask_b32_e64 v57, v57, v15, s2
    dd 0xd501003a, 0x0049073a    ; 07200: v_cndmask_b32_e64 v58, v58, 3, s18
    dd 0xbf870112    ; 07208: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x02721d39    ; 0720c: v_cndmask_b32_e32 v57, v57, v14, vcc_lo
    dd 0xd501003a, 0x004d053a    ; 07210: v_cndmask_b32_e64 v58, v58, 2, s19
    dd 0xbf870112    ; 07218: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd760001c, 0x02003f39    ; 0721c: v_readlane_b32 s28, v57, s31
    dd 0xd5010039, 0x0051033a    ; 07224: v_cndmask_b32_e64 v57, v58, 1, s20
    dd 0xbf870091    ; 0722c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010039, 0x00550139    ; 07230: v_cndmask_b32_e64 v57, v57, 0, s21
    dd 0xcf452085, 0x00390083, 0x3b40393a    ; 07238: v_dual_lshlrev_b32 v58, 5, v57 :: v_dual_bitop2_b32 v59, 3, v57 bitop3:0x40
    dd 0xbf870091    ; 07244: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x367474ff, 0x7fffff80    ; 07248: v_and_b32_e32 v58, 0x7fffff80, v58
    dd 0xd658003a, 0x04d6753b    ; 07250: v_or3_b32 v58, v59, v58, v53
    dd 0xbfa218ac    ; 07258: s_cbranch_scc1 6316
    dd 0xd501003b, 0x005a1b02    ; 0725c: v_cndmask_b32_e64 v59, v2, v13, s22
    dd 0xbf870112    ; 07264: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd760001e, 0x0200133a    ; 07268: v_readlane_b32 s30, v58, s9
    dd 0xd501003a, 0x002e193b    ; 07270: v_cndmask_b32_e64 v58, v59, v12, s11
    dd 0xbf870091    ; 07278: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003a, 0x0032173a    ; 0727c: v_cndmask_b32_e64 v58, v58, v11, s12
    dd 0xd501003a, 0x0036153a    ; 07284: v_cndmask_b32_e64 v58, v58, v10, s13
    dd 0xbf870091    ; 0728c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003a, 0x003a133a    ; 07290: v_cndmask_b32_e64 v58, v58, v9, s14
    dd 0xd501003a, 0x003e113a    ; 07298: v_cndmask_b32_e64 v58, v58, v8, s15
    dd 0xbf870091    ; 072a0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003a, 0x00420f3a    ; 072a4: v_cndmask_b32_e64 v58, v58, v7, s16
    dd 0xd501003a, 0x00460d3a    ; 072ac: v_cndmask_b32_e64 v58, v58, v6, s17
    dd 0xbf870091    ; 072b4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003a, 0x004a0b3a    ; 072b8: v_cndmask_b32_e64 v58, v58, v5, s18
    dd 0xd501003a, 0x004e093a    ; 072c0: v_cndmask_b32_e64 v58, v58, v4, s19
    dd 0xbf870091    ; 072c8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003a, 0x0052073a    ; 072cc: v_cndmask_b32_e64 v58, v58, v3, s20
    dd 0xd501003a, 0x0056053a    ; 072d4: v_cndmask_b32_e64 v58, v58, v2, s21
    dd 0xbf870001    ; 072dc: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd760001b, 0x0200133a    ; 072e0: v_readlane_b32 s27, v58, s9
    dd 0xbe8d007e    ; 072e8: s_mov_b32 s13, exec_lo
    dd 0x7d940209    ; 072ec: v_cmpx_eq_u32_e32 s9, v1
    dd 0xbfa50047    ; 072f0: s_cbranch_execz 71
    dd 0x7c9a7287    ; 072f4: v_cmp_ne_u32_e32 vcc_lo, 7, v57
    dd 0xd44d0002, 0x02027286    ; 072f8: v_cmp_ne_u32_e64 s2, 6, v57
    dd 0xd44d0003, 0x02027285    ; 07300: v_cmp_ne_u32_e64 s3, 5, v57
    dd 0xd44d0004, 0x02027284    ; 07308: v_cmp_ne_u32_e64 s4, 4, v57
    dd 0xd44d0005, 0x02027283    ; 07310: v_cmp_ne_u32_e64 s5, 3, v57
    dd 0xd44d0006, 0x02027282    ; 07318: v_cmp_ne_u32_e64 s6, 2, v57
    dd 0xd44d0007, 0x02027281    ; 07320: v_cmp_ne_u32_e64 s7, 1, v57
    dd 0xd44d0008, 0x02027280    ; 07328: v_cmp_ne_u32_e64 s8, 0, v57
    dd 0xd44d0009, 0x0202728b    ; 07330: v_cmp_ne_u32_e64 s9, 11, v57
    dd 0xd44d000a, 0x0202728a    ; 07338: v_cmp_ne_u32_e64 s10, 10, v57
    dd 0xd44d000b, 0x02027289    ; 07340: v_cmp_ne_u32_e64 s11, 9, v57
    dd 0xd44d000c, 0x02027288    ; 07348: v_cmp_ne_u32_e64 s12, 8, v57
    dd 0x024242ff, 0xff800000    ; 07350: v_cndmask_b32_e32 v33, 0xff800000, v33, vcc_lo
    dd 0xd5010020, 0x000a40ff, 0xff800000    ; 07358: v_cndmask_b32_e64 v32, 0xff800000, v32, s2
    dd 0xd501001f, 0x000e3eff, 0xff800000    ; 07364: v_cndmask_b32_e64 v31, 0xff800000, v31, s3
    dd 0xd501001e, 0x00123cff, 0xff800000    ; 07370: v_cndmask_b32_e64 v30, 0xff800000, v30, s4
    dd 0xd501001b, 0x001636ff, 0xff800000    ; 0737c: v_cndmask_b32_e64 v27, 0xff800000, v27, s5
    dd 0xd501001a, 0x001a34ff, 0xff800000    ; 07388: v_cndmask_b32_e64 v26, 0xff800000, v26, s6
    dd 0xd501001d, 0x001e3aff, 0xff800000    ; 07394: v_cndmask_b32_e64 v29, 0xff800000, v29, s7
    dd 0xd501001c, 0x002238ff, 0xff800000    ; 073a0: v_cndmask_b32_e64 v28, 0xff800000, v28, s8
    dd 0xd5010025, 0x00264aff, 0xff800000    ; 073ac: v_cndmask_b32_e64 v37, 0xff800000, v37, s9
    dd 0xd5010024, 0x002a48ff, 0xff800000    ; 073b8: v_cndmask_b32_e64 v36, 0xff800000, v36, s10
    dd 0xd5010023, 0x002e46ff, 0xff800000    ; 073c4: v_cndmask_b32_e64 v35, 0xff800000, v35, s11
    dd 0xd5010022, 0x003244ff, 0xff800000    ; 073d0: v_cndmask_b32_e64 v34, 0xff800000, v34, s12
    dd 0xd62a0037, 0x046a3b1c    ; 073dc: v_max3_num_f32 v55, v28, v29, v26
    dd 0xd62a0039, 0x04823f1e    ; 073e4: v_max3_num_f32 v57, v30, v31, v32
    dd 0xbf870113    ; 073ec: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd62a003a, 0x04924722    ; 073f0: v_max3_num_f32 v58, v34, v35, v36
    dd 0xd62a0037, 0x04e63737    ; 073f8: v_max3_num_f32 v55, v55, v27, v57
    dd 0xbf870091    ; 07400: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd62a0037, 0x04ea4337    ; 07404: v_max3_num_f32 v55, v55, v33, v58
    dd 0x2c6e4b37    ; 0740c: v_max_num_f32_e32 v55, v55, v37
    dd 0x8c7e0d7e    ; 07410: s_or_b32 exec_lo, exec_lo, s13
    dd 0xbf870001    ; 07414: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7e7202fa, 0xff016137    ; 07418: v_mov_b32_dpp v57, v55 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0x7c94021f    ; 07420: v_cmp_eq_u32_e32 vcc_lo, s31, v1
    dd 0xd44d0002, 0x02027080    ; 07424: v_cmp_ne_u32_e64 s2, 0, v56
    dd 0xd44d0003, 0x02027081    ; 0742c: v_cmp_ne_u32_e64 s3, 1, v56
    dd 0xd44d0004, 0x02027082    ; 07434: v_cmp_ne_u32_e64 s4, 2, v56
    dd 0xd44d0005, 0x02027083    ; 0743c: v_cmp_ne_u32_e64 s5, 3, v56
    dd 0xd44d0006, 0x02027084    ; 07444: v_cmp_ne_u32_e64 s6, 4, v56
    dd 0xd44d0007, 0x02027085    ; 0744c: v_cmp_ne_u32_e64 s7, 5, v56
    dd 0xd44d0008, 0x02027086    ; 07454: v_cmp_ne_u32_e64 s8, 6, v56
    dd 0xd44d0009, 0x02027087    ; 0745c: v_cmp_ne_u32_e64 s9, 7, v56
    dd 0xd44d000a, 0x02027088    ; 07464: v_cmp_ne_u32_e64 s10, 8, v56
    dd 0xd44d000b, 0x02027089    ; 0746c: v_cmp_ne_u32_e64 s11, 9, v56
    dd 0xd44d000c, 0x0202708a    ; 07474: v_cmp_ne_u32_e64 s12, 10, v56
    dd 0xd44d000d, 0x0202708b    ; 0747c: v_cmp_ne_u32_e64 s13, 11, v56
    dd 0xd5010038, 0x000a58ff, 0xff800000    ; 07484: v_cndmask_b32_e64 v56, 0xff800000, v44, s2
    dd 0xd501003a, 0x000e5aff, 0xff800000    ; 07490: v_cndmask_b32_e64 v58, 0xff800000, v45, s3
    dd 0xd501003b, 0x001254ff, 0xff800000    ; 0749c: v_cndmask_b32_e64 v59, 0xff800000, v42, s4
    dd 0xd501003c, 0x001656ff, 0xff800000    ; 074a8: v_cndmask_b32_e64 v60, 0xff800000, v43, s5
    dd 0xd501003d, 0x001a60ff, 0xff800000    ; 074b4: v_cndmask_b32_e64 v61, 0xff800000, v48, s6
    dd 0xd501003e, 0x001e62ff, 0xff800000    ; 074c0: v_cndmask_b32_e64 v62, 0xff800000, v49, s7
    dd 0xd501003f, 0x00225cff, 0xff800000    ; 074cc: v_cndmask_b32_e64 v63, 0xff800000, v46, s8
    dd 0xd5010040, 0x00265eff, 0xff800000    ; 074d8: v_cndmask_b32_e64 v64, 0xff800000, v47, s9
    dd 0xd5010041, 0x002a50ff, 0xff800000    ; 074e4: v_cndmask_b32_e64 v65, 0xff800000, v40, s10
    dd 0xd5010042, 0x002e52ff, 0xff800000    ; 074f0: v_cndmask_b32_e64 v66, 0xff800000, v41, s11
    dd 0xd5010043, 0x00324cff, 0xff800000    ; 074fc: v_cndmask_b32_e64 v67, 0xff800000, v38, s12
    dd 0xbe8200ff, 0xff800000    ; 07508: s_mov_b32 s2, 0xff800000
    dd 0xbf8701b9    ; 07510: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(VALU_DEP_3)
    dd 0xcf24a002, 0x0d270137, 0x39003944    ; 07514: v_dual_cndmask_b32 v68, s2, v39, s13 :: v_dual_max_num_f32 v57, v55, v57
    dd 0xca52812f, 0x2f2e7f2e    ; 07520: v_dual_cndmask_b32 v47, v47, v64 :: v_dual_cndmask_b32 v46, v46, v63
    dd 0xca527d31, 0x31307b30    ; 07528: v_dual_cndmask_b32 v49, v49, v62 :: v_dual_cndmask_b32 v48, v48, v61
    dd 0x7e7a02fa, 0xff016239    ; 07530: v_mov_b32_dpp v61, v57 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xca52792b, 0x2b2a772a    ; 07538: v_dual_cndmask_b32 v43, v43, v60 :: v_dual_cndmask_b32 v42, v42, v59
    dd 0xca52752d, 0x2d2c712c    ; 07540: v_dual_cndmask_b32 v45, v45, v58 :: v_dual_cndmask_b32 v44, v44, v56
    dd 0xca528927, 0x27268726    ; 07548: v_dual_cndmask_b32 v39, v39, v68 :: v_dual_cndmask_b32 v38, v38, v67
    dd 0xca528529, 0x29288328    ; 07550: v_dual_cndmask_b32 v41, v41, v66 :: v_dual_cndmask_b32 v40, v40, v65
    dd 0xbf870233    ; 07558: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(VALU_DEP_4)
    dd 0xd62a0038, 0x04aa5b2c    ; 0755c: v_max3_num_f32 v56, v44, v45, v42
    dd 0xd62a003a, 0x04ba6330    ; 07564: v_max3_num_f32 v58, v48, v49, v46
    dd 0x2c727b39    ; 0756c: v_max_num_f32_e32 v57, v57, v61
    dd 0xd62a003b, 0x049a5328    ; 07570: v_max3_num_f32 v59, v40, v41, v38
    dd 0xbf870193    ; 07578: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd62a0038, 0x04ea5738    ; 0757c: v_max3_num_f32 v56, v56, v43, v58
    dd 0x7e7402fa, 0xff016439    ; 07584: v_mov_b32_dpp v58, v57 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870092    ; 0758c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd62a0038, 0x04ee5f38    ; 07590: v_max3_num_f32 v56, v56, v47, v59
    dd 0xca947539, 0x39384f38    ; 07598: v_dual_max_num_f32 v57, v57, v58 :: v_dual_max_num_f32 v56, v56, v39
    dd 0xbf870111    ; 075a0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x7e7402fa, 0xff016839    ; 075a4: v_mov_b32_dpp v58, v57 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0x7e7602fa, 0xff016138    ; 075ac: v_mov_b32_dpp v59, v56 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf8700c1    ; 075b4: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_1)
    dd 0xcf28a139, 0x003a0138, 0x3b003b39    ; 075b8: v_dual_max_num_f32 v57, v57, v58 :: v_dual_max_num_f32 v59, v56, v59
    dd 0xbf880f9f    ; 075c4: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x3a003936    ; 075c8: ds_bpermute_b32 v58, v54, v57
    dd 0x7e7802fa, 0xff01623b    ; 075d0: v_mov_b32_dpp v60, v59 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0x2c76793b    ; 075d8: v_max_num_f32_e32 v59, v59, v60
    dd 0xbf870091    ; 075dc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x7e7802fa, 0xff01643b    ; 075e0: v_mov_b32_dpp v60, v59 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0x2c76793b    ; 075e8: v_max_num_f32_e32 v59, v59, v60
    dd 0xbf870091    ; 075ec: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x7e7802fa, 0xff01683b    ; 075f0: v_mov_b32_dpp v60, v59 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0x2c76793b    ; 075f8: v_max_num_f32_e32 v59, v59, v60
    dd 0xbf880f9f    ; 075fc: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x3c003b36    ; 07600: ds_bpermute_b32 v60, v54, v59
    dd 0xbfc60000    ; 07608: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 0760c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x2c76793b    ; 07610: v_max_num_f32_e32 v59, v59, v60
    dd 0xbf870001    ; 07614: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd412000d, 0x02027738    ; 07618: v_cmp_eq_f32_e64 s13, v56, v59
    dd 0xd412000c, 0x02027727    ; 07620: v_cmp_eq_f32_e64 s12, v39, v59
    dd 0xd412000b, 0x02027726    ; 07628: v_cmp_eq_f32_e64 s11, v38, v59
    dd 0xd412000a, 0x02027729    ; 07630: v_cmp_eq_f32_e64 s10, v41, v59
    dd 0xd4120009, 0x02027728    ; 07638: v_cmp_eq_f32_e64 s9, v40, v59
    dd 0xd4120008, 0x0202772f    ; 07640: v_cmp_eq_f32_e64 s8, v47, v59
    dd 0xd4120007, 0x0202772e    ; 07648: v_cmp_eq_f32_e64 s7, v46, v59
    dd 0xd4120006, 0x02027731    ; 07650: v_cmp_eq_f32_e64 s6, v49, v59
    dd 0xd4120005, 0x02027730    ; 07658: v_cmp_eq_f32_e64 s5, v48, v59
    dd 0xd4120004, 0x0202772b    ; 07660: v_cmp_eq_f32_e64 s4, v43, v59
    dd 0xd4120003, 0x0202772a    ; 07668: v_cmp_eq_f32_e64 s3, v42, v59
    dd 0xd4120002, 0x0202772d    ; 07670: v_cmp_eq_f32_e64 s2, v45, v59
    dd 0x7c24772c    ; 07678: v_cmp_eq_f32_e32 vcc_lo, v44, v59
    dd 0xd5010038, 0x00311680    ; 0767c: v_cndmask_b32_e64 v56, 0, 11, s12
    dd 0xbe8f080d    ; 07684: s_ctz_i32_b32 s15, s13
    dd 0xbf07800d    ; 07688: s_cmp_lg_u32 s13, 0
    dd 0x9825800f    ; 0768c: s_cselect_b32 s37, s15, 0
    dd 0xbf8704a1    ; 07690: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xd5010038, 0x002d1538    ; 07694: v_cndmask_b32_e64 v56, v56, 10, s11
    dd 0x810ec10d    ; 0769c: s_add_co_i32 s14, s13, -1
    dd 0x8b0e0e0d    ; 076a0: s_and_b32 s14, s13, s14
    dd 0xbf870091    ; 076a4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010038, 0x00291338    ; 076a8: v_cndmask_b32_e64 v56, v56, 9, s10
    dd 0xd5010038, 0x00251138    ; 076b0: v_cndmask_b32_e64 v56, v56, 8, s9
    dd 0xbf870091    ; 076b8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010038, 0x00210f38    ; 076bc: v_cndmask_b32_e64 v56, v56, 7, s8
    dd 0xd5010038, 0x001d0d38    ; 076c4: v_cndmask_b32_e64 v56, v56, 6, s7
    dd 0xbf870091    ; 076cc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010038, 0x00190b38    ; 076d0: v_cndmask_b32_e64 v56, v56, 5, s6
    dd 0xd5010038, 0x00150938    ; 076d8: v_cndmask_b32_e64 v56, v56, 4, s5
    dd 0xbf870091    ; 076e0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010038, 0x00110738    ; 076e4: v_cndmask_b32_e64 v56, v56, 3, s4
    dd 0xd5010038, 0x000d0538    ; 076ec: v_cndmask_b32_e64 v56, v56, 2, s3
    dd 0xbf870091    ; 076f4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010038, 0x00090338    ; 076f8: v_cndmask_b32_e64 v56, v56, 1, s2
    dd 0xd5010038, 0x01a90138    ; 07700: v_cndmask_b32_e64 v56, v56, 0, vcc_lo
    dd 0xbf870091    ; 07708: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf452085, 0x00380083, 0x3c40383b    ; 0770c: v_dual_lshlrev_b32 v59, 5, v56 :: v_dual_bitop2_b32 v60, 3, v56 bitop3:0x40
    dd 0x367676ff, 0x7fffff80    ; 07718: v_and_b32_e32 v59, 0x7fffff80, v59
    dd 0xbf870001    ; 07720: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd658003b, 0x04d6773c    ; 07724: v_or3_b32 v59, v60, v59, v53
    dd 0xbfa2179c    ; 0772c: s_cbranch_scc1 6044
    dd 0xcf289139, 0x003a010e, 0x3a0c1939    ; 07730: v_dual_max_num_f32 v57, v57, v58 :: v_dual_cndmask_b32 v58, v14, v25, s12
    dd 0xbf870112    ; 0773c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd7600023, 0x02004b3b    ; 07740: v_readlane_b32 s35, v59, s37
    dd 0xd4120017, 0x02027337    ; 07748: v_cmp_eq_f32_e64 s23, v55, v57
    dd 0xbf870003    ; 07750: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd501003a, 0x002e313a    ; 07754: v_cndmask_b32_e64 v58, v58, v24, s11
    dd 0xd4120016, 0x02027325    ; 0775c: v_cmp_eq_f32_e64 s22, v37, v57
    dd 0xd412000b, 0x02027324    ; 07764: v_cmp_eq_f32_e64 s11, v36, v57
    dd 0xd412000c, 0x02027323    ; 0776c: v_cmp_eq_f32_e64 s12, v35, v57
    dd 0xd412000d, 0x02027322    ; 07774: v_cmp_eq_f32_e64 s13, v34, v57
    dd 0xd412000e, 0x02027321    ; 0777c: v_cmp_eq_f32_e64 s14, v33, v57
    dd 0xd412000f, 0x02027320    ; 07784: v_cmp_eq_f32_e64 s15, v32, v57
    dd 0xd4120010, 0x0202731f    ; 0778c: v_cmp_eq_f32_e64 s16, v31, v57
    dd 0xd4120011, 0x0202731e    ; 07794: v_cmp_eq_f32_e64 s17, v30, v57
    dd 0xd4120012, 0x0202731b    ; 0779c: v_cmp_eq_f32_e64 s18, v27, v57
    dd 0xd4120013, 0x0202731a    ; 077a4: v_cmp_eq_f32_e64 s19, v26, v57
    dd 0xd4120014, 0x0202731d    ; 077ac: v_cmp_eq_f32_e64 s20, v29, v57
    dd 0xd4120015, 0x0202731c    ; 077b4: v_cmp_eq_f32_e64 s21, v28, v57
    dd 0xd5010039, 0x002a2f3a    ; 077bc: v_cndmask_b32_e64 v57, v58, v23, s10
    dd 0xd501003a, 0x00591680    ; 077c4: v_cndmask_b32_e64 v58, 0, 11, s22
    dd 0xbe8a0817    ; 077cc: s_ctz_i32_b32 s10, s23
    dd 0xbf078017    ; 077d0: s_cmp_lg_u32 s23, 0
    dd 0xbf870112    ; 077d4: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x00262d39    ; 077d8: v_cndmask_b32_e64 v57, v57, v22, s9
    dd 0xd501003a, 0x002d153a    ; 077e0: v_cndmask_b32_e64 v58, v58, 10, s11
    dd 0x9809800a    ; 077e8: s_cselect_b32 s9, s10, 0
    dd 0x811fc117    ; 077ec: s_add_co_i32 s31, s23, -1
    dd 0xbf870112    ; 077f0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x00222b39    ; 077f4: v_cndmask_b32_e64 v57, v57, v21, s8
    dd 0xd501003a, 0x0031133a    ; 077fc: v_cndmask_b32_e64 v58, v58, 9, s12
    dd 0x8b081f17    ; 07804: s_and_b32 s8, s23, s31
    dd 0xbf870112    ; 07808: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x001e2939    ; 0780c: v_cndmask_b32_e64 v57, v57, v20, s7
    dd 0xd501003a, 0x0035113a    ; 07814: v_cndmask_b32_e64 v58, v58, 8, s13
    dd 0xbf870112    ; 0781c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x001a2739    ; 07820: v_cndmask_b32_e64 v57, v57, v19, s6
    dd 0xd501003a, 0x00390f3a    ; 07828: v_cndmask_b32_e64 v58, v58, 7, s14
    dd 0xbf870112    ; 07830: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x00162539    ; 07834: v_cndmask_b32_e64 v57, v57, v18, s5
    dd 0xd501003a, 0x003d0d3a    ; 0783c: v_cndmask_b32_e64 v58, v58, 6, s15
    dd 0xbf870112    ; 07844: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x00122339    ; 07848: v_cndmask_b32_e64 v57, v57, v17, s4
    dd 0xd501003a, 0x00410b3a    ; 07850: v_cndmask_b32_e64 v58, v58, 5, s16
    dd 0xbf870112    ; 07858: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x000e2139    ; 0785c: v_cndmask_b32_e64 v57, v57, v16, s3
    dd 0xd501003a, 0x0045093a    ; 07864: v_cndmask_b32_e64 v58, v58, 4, s17
    dd 0xbf870112    ; 0786c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x000a1f39    ; 07870: v_cndmask_b32_e64 v57, v57, v15, s2
    dd 0xd501003a, 0x0049073a    ; 07878: v_cndmask_b32_e64 v58, v58, 3, s18
    dd 0xbf870112    ; 07880: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x02721d39    ; 07884: v_cndmask_b32_e32 v57, v57, v14, vcc_lo
    dd 0xd501003a, 0x004d053a    ; 07888: v_cndmask_b32_e64 v58, v58, 2, s19
    dd 0xbf870112    ; 07890: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd7600022, 0x02004b39    ; 07894: v_readlane_b32 s34, v57, s37
    dd 0xd5010039, 0x0051033a    ; 0789c: v_cndmask_b32_e64 v57, v58, 1, s20
    dd 0xbf870091    ; 078a4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010039, 0x00550139    ; 078a8: v_cndmask_b32_e64 v57, v57, 0, s21
    dd 0xcf452085, 0x00390083, 0x3b40393a    ; 078b0: v_dual_lshlrev_b32 v58, 5, v57 :: v_dual_bitop2_b32 v59, 3, v57 bitop3:0x40
    dd 0xbf870091    ; 078bc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x367474ff, 0x7fffff80    ; 078c0: v_and_b32_e32 v58, 0x7fffff80, v58
    dd 0xd658003a, 0x04d6753b    ; 078c8: v_or3_b32 v58, v59, v58, v53
    dd 0xbfa2175a    ; 078d0: s_cbranch_scc1 5978
    dd 0xd501003b, 0x005a1b02    ; 078d4: v_cndmask_b32_e64 v59, v2, v13, s22
    dd 0xbf870112    ; 078dc: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd7600024, 0x0200133a    ; 078e0: v_readlane_b32 s36, v58, s9
    dd 0xd501003a, 0x002e193b    ; 078e8: v_cndmask_b32_e64 v58, v59, v12, s11
    dd 0xbf870091    ; 078f0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003a, 0x0032173a    ; 078f4: v_cndmask_b32_e64 v58, v58, v11, s12
    dd 0xd501003a, 0x0036153a    ; 078fc: v_cndmask_b32_e64 v58, v58, v10, s13
    dd 0xbf870091    ; 07904: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003a, 0x003a133a    ; 07908: v_cndmask_b32_e64 v58, v58, v9, s14
    dd 0xd501003a, 0x003e113a    ; 07910: v_cndmask_b32_e64 v58, v58, v8, s15
    dd 0xbf870091    ; 07918: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003a, 0x00420f3a    ; 0791c: v_cndmask_b32_e64 v58, v58, v7, s16
    dd 0xd501003a, 0x00460d3a    ; 07924: v_cndmask_b32_e64 v58, v58, v6, s17
    dd 0xbf870091    ; 0792c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003a, 0x004a0b3a    ; 07930: v_cndmask_b32_e64 v58, v58, v5, s18
    dd 0xd501003a, 0x004e093a    ; 07938: v_cndmask_b32_e64 v58, v58, v4, s19
    dd 0xbf870091    ; 07940: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003a, 0x0052073a    ; 07944: v_cndmask_b32_e64 v58, v58, v3, s20
    dd 0xd501003a, 0x0056053a    ; 0794c: v_cndmask_b32_e64 v58, v58, v2, s21
    dd 0xbf870001    ; 07954: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd760001f, 0x0200133a    ; 07958: v_readlane_b32 s31, v58, s9
    dd 0xbe8d007e    ; 07960: s_mov_b32 s13, exec_lo
    dd 0x7d940209    ; 07964: v_cmpx_eq_u32_e32 s9, v1
    dd 0xbfa50047    ; 07968: s_cbranch_execz 71
    dd 0x7c9a7287    ; 0796c: v_cmp_ne_u32_e32 vcc_lo, 7, v57
    dd 0xd44d0002, 0x02027286    ; 07970: v_cmp_ne_u32_e64 s2, 6, v57
    dd 0xd44d0003, 0x02027285    ; 07978: v_cmp_ne_u32_e64 s3, 5, v57
    dd 0xd44d0004, 0x02027284    ; 07980: v_cmp_ne_u32_e64 s4, 4, v57
    dd 0xd44d0005, 0x02027283    ; 07988: v_cmp_ne_u32_e64 s5, 3, v57
    dd 0xd44d0006, 0x02027282    ; 07990: v_cmp_ne_u32_e64 s6, 2, v57
    dd 0xd44d0007, 0x02027281    ; 07998: v_cmp_ne_u32_e64 s7, 1, v57
    dd 0xd44d0008, 0x02027280    ; 079a0: v_cmp_ne_u32_e64 s8, 0, v57
    dd 0xd44d0009, 0x0202728b    ; 079a8: v_cmp_ne_u32_e64 s9, 11, v57
    dd 0xd44d000a, 0x0202728a    ; 079b0: v_cmp_ne_u32_e64 s10, 10, v57
    dd 0xd44d000b, 0x02027289    ; 079b8: v_cmp_ne_u32_e64 s11, 9, v57
    dd 0xd44d000c, 0x02027288    ; 079c0: v_cmp_ne_u32_e64 s12, 8, v57
    dd 0x024242ff, 0xff800000    ; 079c8: v_cndmask_b32_e32 v33, 0xff800000, v33, vcc_lo
    dd 0xd5010020, 0x000a40ff, 0xff800000    ; 079d0: v_cndmask_b32_e64 v32, 0xff800000, v32, s2
    dd 0xd501001f, 0x000e3eff, 0xff800000    ; 079dc: v_cndmask_b32_e64 v31, 0xff800000, v31, s3
    dd 0xd501001e, 0x00123cff, 0xff800000    ; 079e8: v_cndmask_b32_e64 v30, 0xff800000, v30, s4
    dd 0xd501001b, 0x001636ff, 0xff800000    ; 079f4: v_cndmask_b32_e64 v27, 0xff800000, v27, s5
    dd 0xd501001a, 0x001a34ff, 0xff800000    ; 07a00: v_cndmask_b32_e64 v26, 0xff800000, v26, s6
    dd 0xd501001d, 0x001e3aff, 0xff800000    ; 07a0c: v_cndmask_b32_e64 v29, 0xff800000, v29, s7
    dd 0xd501001c, 0x002238ff, 0xff800000    ; 07a18: v_cndmask_b32_e64 v28, 0xff800000, v28, s8
    dd 0xd5010025, 0x00264aff, 0xff800000    ; 07a24: v_cndmask_b32_e64 v37, 0xff800000, v37, s9
    dd 0xd5010024, 0x002a48ff, 0xff800000    ; 07a30: v_cndmask_b32_e64 v36, 0xff800000, v36, s10
    dd 0xd5010023, 0x002e46ff, 0xff800000    ; 07a3c: v_cndmask_b32_e64 v35, 0xff800000, v35, s11
    dd 0xd5010022, 0x003244ff, 0xff800000    ; 07a48: v_cndmask_b32_e64 v34, 0xff800000, v34, s12
    dd 0xd62a0037, 0x046a3b1c    ; 07a54: v_max3_num_f32 v55, v28, v29, v26
    dd 0xd62a0039, 0x04823f1e    ; 07a5c: v_max3_num_f32 v57, v30, v31, v32
    dd 0xbf870113    ; 07a64: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd62a003a, 0x04924722    ; 07a68: v_max3_num_f32 v58, v34, v35, v36
    dd 0xd62a0037, 0x04e63737    ; 07a70: v_max3_num_f32 v55, v55, v27, v57
    dd 0xbf870091    ; 07a78: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd62a0037, 0x04ea4337    ; 07a7c: v_max3_num_f32 v55, v55, v33, v58
    dd 0x2c6e4b37    ; 07a84: v_max_num_f32_e32 v55, v55, v37
    dd 0x8c7e0d7e    ; 07a88: s_or_b32 exec_lo, exec_lo, s13
    dd 0xbf870001    ; 07a8c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7e7202fa, 0xff016137    ; 07a90: v_mov_b32_dpp v57, v55 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0x7c940225    ; 07a98: v_cmp_eq_u32_e32 vcc_lo, s37, v1
    dd 0xd44d0002, 0x02027080    ; 07a9c: v_cmp_ne_u32_e64 s2, 0, v56
    dd 0xd44d0003, 0x02027081    ; 07aa4: v_cmp_ne_u32_e64 s3, 1, v56
    dd 0xd44d0004, 0x02027082    ; 07aac: v_cmp_ne_u32_e64 s4, 2, v56
    dd 0xd44d0005, 0x02027083    ; 07ab4: v_cmp_ne_u32_e64 s5, 3, v56
    dd 0xd44d0006, 0x02027084    ; 07abc: v_cmp_ne_u32_e64 s6, 4, v56
    dd 0xd44d0007, 0x02027085    ; 07ac4: v_cmp_ne_u32_e64 s7, 5, v56
    dd 0xd44d0008, 0x02027086    ; 07acc: v_cmp_ne_u32_e64 s8, 6, v56
    dd 0xd44d0009, 0x02027087    ; 07ad4: v_cmp_ne_u32_e64 s9, 7, v56
    dd 0xd44d000a, 0x02027088    ; 07adc: v_cmp_ne_u32_e64 s10, 8, v56
    dd 0xd44d000b, 0x02027089    ; 07ae4: v_cmp_ne_u32_e64 s11, 9, v56
    dd 0xd44d000c, 0x0202708a    ; 07aec: v_cmp_ne_u32_e64 s12, 10, v56
    dd 0xd44d000d, 0x0202708b    ; 07af4: v_cmp_ne_u32_e64 s13, 11, v56
    dd 0xd5010038, 0x000a58ff, 0xff800000    ; 07afc: v_cndmask_b32_e64 v56, 0xff800000, v44, s2
    dd 0xd501003a, 0x000e5aff, 0xff800000    ; 07b08: v_cndmask_b32_e64 v58, 0xff800000, v45, s3
    dd 0xd501003b, 0x001254ff, 0xff800000    ; 07b14: v_cndmask_b32_e64 v59, 0xff800000, v42, s4
    dd 0xd501003c, 0x001656ff, 0xff800000    ; 07b20: v_cndmask_b32_e64 v60, 0xff800000, v43, s5
    dd 0xd501003d, 0x001a60ff, 0xff800000    ; 07b2c: v_cndmask_b32_e64 v61, 0xff800000, v48, s6
    dd 0xd501003e, 0x001e62ff, 0xff800000    ; 07b38: v_cndmask_b32_e64 v62, 0xff800000, v49, s7
    dd 0xd501003f, 0x00225cff, 0xff800000    ; 07b44: v_cndmask_b32_e64 v63, 0xff800000, v46, s8
    dd 0xd5010040, 0x00265eff, 0xff800000    ; 07b50: v_cndmask_b32_e64 v64, 0xff800000, v47, s9
    dd 0xd5010041, 0x002a50ff, 0xff800000    ; 07b5c: v_cndmask_b32_e64 v65, 0xff800000, v40, s10
    dd 0xd5010042, 0x002e52ff, 0xff800000    ; 07b68: v_cndmask_b32_e64 v66, 0xff800000, v41, s11
    dd 0xd5010043, 0x00324cff, 0xff800000    ; 07b74: v_cndmask_b32_e64 v67, 0xff800000, v38, s12
    dd 0xbe8200ff, 0xff800000    ; 07b80: s_mov_b32 s2, 0xff800000
    dd 0xbf8701b9    ; 07b88: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(VALU_DEP_3)
    dd 0xcf24a002, 0x0d270137, 0x39003944    ; 07b8c: v_dual_cndmask_b32 v68, s2, v39, s13 :: v_dual_max_num_f32 v57, v55, v57
    dd 0xca52812f, 0x2f2e7f2e    ; 07b98: v_dual_cndmask_b32 v47, v47, v64 :: v_dual_cndmask_b32 v46, v46, v63
    dd 0xca527d31, 0x31307b30    ; 07ba0: v_dual_cndmask_b32 v49, v49, v62 :: v_dual_cndmask_b32 v48, v48, v61
    dd 0x7e7a02fa, 0xff016239    ; 07ba8: v_mov_b32_dpp v61, v57 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xca52792b, 0x2b2a772a    ; 07bb0: v_dual_cndmask_b32 v43, v43, v60 :: v_dual_cndmask_b32 v42, v42, v59
    dd 0xca52752d, 0x2d2c712c    ; 07bb8: v_dual_cndmask_b32 v45, v45, v58 :: v_dual_cndmask_b32 v44, v44, v56
    dd 0xca528927, 0x27268726    ; 07bc0: v_dual_cndmask_b32 v39, v39, v68 :: v_dual_cndmask_b32 v38, v38, v67
    dd 0xca528529, 0x29288328    ; 07bc8: v_dual_cndmask_b32 v41, v41, v66 :: v_dual_cndmask_b32 v40, v40, v65
    dd 0xbf870233    ; 07bd0: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(VALU_DEP_4)
    dd 0xd62a0038, 0x04aa5b2c    ; 07bd4: v_max3_num_f32 v56, v44, v45, v42
    dd 0xd62a003a, 0x04ba6330    ; 07bdc: v_max3_num_f32 v58, v48, v49, v46
    dd 0x2c727b39    ; 07be4: v_max_num_f32_e32 v57, v57, v61
    dd 0xd62a003b, 0x049a5328    ; 07be8: v_max3_num_f32 v59, v40, v41, v38
    dd 0xbf870193    ; 07bf0: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd62a0038, 0x04ea5738    ; 07bf4: v_max3_num_f32 v56, v56, v43, v58
    dd 0x7e7402fa, 0xff016439    ; 07bfc: v_mov_b32_dpp v58, v57 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870092    ; 07c04: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd62a0038, 0x04ee5f38    ; 07c08: v_max3_num_f32 v56, v56, v47, v59
    dd 0xca947539, 0x39384f38    ; 07c10: v_dual_max_num_f32 v57, v57, v58 :: v_dual_max_num_f32 v56, v56, v39
    dd 0xbf870111    ; 07c18: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x7e7402fa, 0xff016839    ; 07c1c: v_mov_b32_dpp v58, v57 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0x7e7602fa, 0xff016138    ; 07c24: v_mov_b32_dpp v59, v56 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf8700c1    ; 07c2c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_1)
    dd 0xcf28a139, 0x003a0138, 0x3b003b39    ; 07c30: v_dual_max_num_f32 v57, v57, v58 :: v_dual_max_num_f32 v59, v56, v59
    dd 0xbf880f9f    ; 07c3c: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x3a003936    ; 07c40: ds_bpermute_b32 v58, v54, v57
    dd 0x7e7802fa, 0xff01623b    ; 07c48: v_mov_b32_dpp v60, v59 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0x2c76793b    ; 07c50: v_max_num_f32_e32 v59, v59, v60
    dd 0xbf870091    ; 07c54: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x7e7802fa, 0xff01643b    ; 07c58: v_mov_b32_dpp v60, v59 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0x2c76793b    ; 07c60: v_max_num_f32_e32 v59, v59, v60
    dd 0xbf870091    ; 07c64: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x7e7802fa, 0xff01683b    ; 07c68: v_mov_b32_dpp v60, v59 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0x2c76793b    ; 07c70: v_max_num_f32_e32 v59, v59, v60
    dd 0xbf880f9f    ; 07c74: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x3c003b36    ; 07c78: ds_bpermute_b32 v60, v54, v59
    dd 0xbfc60000    ; 07c80: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 07c84: s_wait_alu depctr_vm_vsrc(0)
    dd 0x2c76793b    ; 07c88: v_max_num_f32_e32 v59, v59, v60
    dd 0xbf870001    ; 07c8c: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd412000d, 0x02027738    ; 07c90: v_cmp_eq_f32_e64 s13, v56, v59
    dd 0xd412000c, 0x02027727    ; 07c98: v_cmp_eq_f32_e64 s12, v39, v59
    dd 0xd412000b, 0x02027726    ; 07ca0: v_cmp_eq_f32_e64 s11, v38, v59
    dd 0xd412000a, 0x02027729    ; 07ca8: v_cmp_eq_f32_e64 s10, v41, v59
    dd 0xd4120009, 0x02027728    ; 07cb0: v_cmp_eq_f32_e64 s9, v40, v59
    dd 0xd4120008, 0x0202772f    ; 07cb8: v_cmp_eq_f32_e64 s8, v47, v59
    dd 0xd4120007, 0x0202772e    ; 07cc0: v_cmp_eq_f32_e64 s7, v46, v59
    dd 0xd4120006, 0x02027731    ; 07cc8: v_cmp_eq_f32_e64 s6, v49, v59
    dd 0xd4120005, 0x02027730    ; 07cd0: v_cmp_eq_f32_e64 s5, v48, v59
    dd 0xd4120004, 0x0202772b    ; 07cd8: v_cmp_eq_f32_e64 s4, v43, v59
    dd 0xd4120003, 0x0202772a    ; 07ce0: v_cmp_eq_f32_e64 s3, v42, v59
    dd 0xd4120002, 0x0202772d    ; 07ce8: v_cmp_eq_f32_e64 s2, v45, v59
    dd 0x7c24772c    ; 07cf0: v_cmp_eq_f32_e32 vcc_lo, v44, v59
    dd 0xd5010038, 0x00311680    ; 07cf4: v_cndmask_b32_e64 v56, 0, 11, s12
    dd 0xbe8f080d    ; 07cfc: s_ctz_i32_b32 s15, s13
    dd 0xbf07800d    ; 07d00: s_cmp_lg_u32 s13, 0
    dd 0x9829800f    ; 07d04: s_cselect_b32 s41, s15, 0
    dd 0xbf8704a1    ; 07d08: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xd5010038, 0x002d1538    ; 07d0c: v_cndmask_b32_e64 v56, v56, 10, s11
    dd 0x810ec10d    ; 07d14: s_add_co_i32 s14, s13, -1
    dd 0x8b0e0e0d    ; 07d18: s_and_b32 s14, s13, s14
    dd 0xbf870091    ; 07d1c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010038, 0x00291338    ; 07d20: v_cndmask_b32_e64 v56, v56, 9, s10
    dd 0xd5010038, 0x00251138    ; 07d28: v_cndmask_b32_e64 v56, v56, 8, s9
    dd 0xbf870091    ; 07d30: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010038, 0x00210f38    ; 07d34: v_cndmask_b32_e64 v56, v56, 7, s8
    dd 0xd5010038, 0x001d0d38    ; 07d3c: v_cndmask_b32_e64 v56, v56, 6, s7
    dd 0xbf870091    ; 07d44: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010038, 0x00190b38    ; 07d48: v_cndmask_b32_e64 v56, v56, 5, s6
    dd 0xd5010038, 0x00150938    ; 07d50: v_cndmask_b32_e64 v56, v56, 4, s5
    dd 0xbf870091    ; 07d58: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010038, 0x00110738    ; 07d5c: v_cndmask_b32_e64 v56, v56, 3, s4
    dd 0xd5010038, 0x000d0538    ; 07d64: v_cndmask_b32_e64 v56, v56, 2, s3
    dd 0xbf870091    ; 07d6c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010038, 0x00090338    ; 07d70: v_cndmask_b32_e64 v56, v56, 1, s2
    dd 0xd5010038, 0x01a90138    ; 07d78: v_cndmask_b32_e64 v56, v56, 0, vcc_lo
    dd 0xbf870091    ; 07d80: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf452085, 0x00380083, 0x3c40383b    ; 07d84: v_dual_lshlrev_b32 v59, 5, v56 :: v_dual_bitop2_b32 v60, 3, v56 bitop3:0x40
    dd 0x367676ff, 0x7fffff80    ; 07d90: v_and_b32_e32 v59, 0x7fffff80, v59
    dd 0xbf870001    ; 07d98: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd658003b, 0x04d6773c    ; 07d9c: v_or3_b32 v59, v60, v59, v53
    dd 0xbfa2164a    ; 07da4: s_cbranch_scc1 5706
    dd 0xcf289139, 0x003a010e, 0x3a0c1939    ; 07da8: v_dual_max_num_f32 v57, v57, v58 :: v_dual_cndmask_b32 v58, v14, v25, s12
    dd 0xbf870112    ; 07db4: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd7600026, 0x0200533b    ; 07db8: v_readlane_b32 s38, v59, s41
    dd 0xd4120017, 0x02027337    ; 07dc0: v_cmp_eq_f32_e64 s23, v55, v57
    dd 0xbf870003    ; 07dc8: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd501003a, 0x002e313a    ; 07dcc: v_cndmask_b32_e64 v58, v58, v24, s11
    dd 0xd4120016, 0x02027325    ; 07dd4: v_cmp_eq_f32_e64 s22, v37, v57
    dd 0xd412000b, 0x02027324    ; 07ddc: v_cmp_eq_f32_e64 s11, v36, v57
    dd 0xd412000c, 0x02027323    ; 07de4: v_cmp_eq_f32_e64 s12, v35, v57
    dd 0xd412000d, 0x02027322    ; 07dec: v_cmp_eq_f32_e64 s13, v34, v57
    dd 0xd412000e, 0x02027321    ; 07df4: v_cmp_eq_f32_e64 s14, v33, v57
    dd 0xd412000f, 0x02027320    ; 07dfc: v_cmp_eq_f32_e64 s15, v32, v57
    dd 0xd4120010, 0x0202731f    ; 07e04: v_cmp_eq_f32_e64 s16, v31, v57
    dd 0xd4120011, 0x0202731e    ; 07e0c: v_cmp_eq_f32_e64 s17, v30, v57
    dd 0xd4120012, 0x0202731b    ; 07e14: v_cmp_eq_f32_e64 s18, v27, v57
    dd 0xd4120013, 0x0202731a    ; 07e1c: v_cmp_eq_f32_e64 s19, v26, v57
    dd 0xd4120014, 0x0202731d    ; 07e24: v_cmp_eq_f32_e64 s20, v29, v57
    dd 0xd4120015, 0x0202731c    ; 07e2c: v_cmp_eq_f32_e64 s21, v28, v57
    dd 0xd5010039, 0x002a2f3a    ; 07e34: v_cndmask_b32_e64 v57, v58, v23, s10
    dd 0xd501003a, 0x00591680    ; 07e3c: v_cndmask_b32_e64 v58, 0, 11, s22
    dd 0xbe8a0817    ; 07e44: s_ctz_i32_b32 s10, s23
    dd 0xbf078017    ; 07e48: s_cmp_lg_u32 s23, 0
    dd 0xbf870112    ; 07e4c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x00262d39    ; 07e50: v_cndmask_b32_e64 v57, v57, v22, s9
    dd 0xd501003a, 0x002d153a    ; 07e58: v_cndmask_b32_e64 v58, v58, 10, s11
    dd 0x9809800a    ; 07e60: s_cselect_b32 s9, s10, 0
    dd 0x8125c117    ; 07e64: s_add_co_i32 s37, s23, -1
    dd 0xbf870112    ; 07e68: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x00222b39    ; 07e6c: v_cndmask_b32_e64 v57, v57, v21, s8
    dd 0xd501003a, 0x0031133a    ; 07e74: v_cndmask_b32_e64 v58, v58, 9, s12
    dd 0x8b082517    ; 07e7c: s_and_b32 s8, s23, s37
    dd 0xbf870112    ; 07e80: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x001e2939    ; 07e84: v_cndmask_b32_e64 v57, v57, v20, s7
    dd 0xd501003a, 0x0035113a    ; 07e8c: v_cndmask_b32_e64 v58, v58, 8, s13
    dd 0xbf870112    ; 07e94: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x001a2739    ; 07e98: v_cndmask_b32_e64 v57, v57, v19, s6
    dd 0xd501003a, 0x00390f3a    ; 07ea0: v_cndmask_b32_e64 v58, v58, 7, s14
    dd 0xbf870112    ; 07ea8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x00162539    ; 07eac: v_cndmask_b32_e64 v57, v57, v18, s5
    dd 0xd501003a, 0x003d0d3a    ; 07eb4: v_cndmask_b32_e64 v58, v58, 6, s15
    dd 0xbf870112    ; 07ebc: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x00122339    ; 07ec0: v_cndmask_b32_e64 v57, v57, v17, s4
    dd 0xd501003a, 0x00410b3a    ; 07ec8: v_cndmask_b32_e64 v58, v58, 5, s16
    dd 0xbf870112    ; 07ed0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x000e2139    ; 07ed4: v_cndmask_b32_e64 v57, v57, v16, s3
    dd 0xd501003a, 0x0045093a    ; 07edc: v_cndmask_b32_e64 v58, v58, 4, s17
    dd 0xbf870112    ; 07ee4: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x000a1f39    ; 07ee8: v_cndmask_b32_e64 v57, v57, v15, s2
    dd 0xd501003a, 0x0049073a    ; 07ef0: v_cndmask_b32_e64 v58, v58, 3, s18
    dd 0xbf870112    ; 07ef8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x02721d39    ; 07efc: v_cndmask_b32_e32 v57, v57, v14, vcc_lo
    dd 0xd501003a, 0x004d053a    ; 07f00: v_cndmask_b32_e64 v58, v58, 2, s19
    dd 0xbf870112    ; 07f08: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd7600027, 0x02005339    ; 07f0c: v_readlane_b32 s39, v57, s41
    dd 0xd5010039, 0x0051033a    ; 07f14: v_cndmask_b32_e64 v57, v58, 1, s20
    dd 0xbf870091    ; 07f1c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010039, 0x00550139    ; 07f20: v_cndmask_b32_e64 v57, v57, 0, s21
    dd 0xcf452085, 0x00390083, 0x3b40393a    ; 07f28: v_dual_lshlrev_b32 v58, 5, v57 :: v_dual_bitop2_b32 v59, 3, v57 bitop3:0x40
    dd 0xbf870091    ; 07f34: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x367474ff, 0x7fffff80    ; 07f38: v_and_b32_e32 v58, 0x7fffff80, v58
    dd 0xd658003a, 0x04d6753b    ; 07f40: v_or3_b32 v58, v59, v58, v53
    dd 0xbfa21608    ; 07f48: s_cbranch_scc1 5640
    dd 0xd501003b, 0x005a1b02    ; 07f4c: v_cndmask_b32_e64 v59, v2, v13, s22
    dd 0xbf870112    ; 07f54: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd7600028, 0x0200133a    ; 07f58: v_readlane_b32 s40, v58, s9
    dd 0xd501003a, 0x002e193b    ; 07f60: v_cndmask_b32_e64 v58, v59, v12, s11
    dd 0xbf870091    ; 07f68: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003a, 0x0032173a    ; 07f6c: v_cndmask_b32_e64 v58, v58, v11, s12
    dd 0xd501003a, 0x0036153a    ; 07f74: v_cndmask_b32_e64 v58, v58, v10, s13
    dd 0xbf870091    ; 07f7c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003a, 0x003a133a    ; 07f80: v_cndmask_b32_e64 v58, v58, v9, s14
    dd 0xd501003a, 0x003e113a    ; 07f88: v_cndmask_b32_e64 v58, v58, v8, s15
    dd 0xbf870091    ; 07f90: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003a, 0x00420f3a    ; 07f94: v_cndmask_b32_e64 v58, v58, v7, s16
    dd 0xd501003a, 0x00460d3a    ; 07f9c: v_cndmask_b32_e64 v58, v58, v6, s17
    dd 0xbf870091    ; 07fa4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003a, 0x004a0b3a    ; 07fa8: v_cndmask_b32_e64 v58, v58, v5, s18
    dd 0xd501003a, 0x004e093a    ; 07fb0: v_cndmask_b32_e64 v58, v58, v4, s19
    dd 0xbf870091    ; 07fb8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003a, 0x0052073a    ; 07fbc: v_cndmask_b32_e64 v58, v58, v3, s20
    dd 0xd501003a, 0x0056053a    ; 07fc4: v_cndmask_b32_e64 v58, v58, v2, s21
    dd 0xbf870001    ; 07fcc: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd7600025, 0x0200133a    ; 07fd0: v_readlane_b32 s37, v58, s9
    dd 0xbe8d007e    ; 07fd8: s_mov_b32 s13, exec_lo
    dd 0x7d940209    ; 07fdc: v_cmpx_eq_u32_e32 s9, v1
    dd 0xbfa50047    ; 07fe0: s_cbranch_execz 71
    dd 0x7c9a7287    ; 07fe4: v_cmp_ne_u32_e32 vcc_lo, 7, v57
    dd 0xd44d0002, 0x02027286    ; 07fe8: v_cmp_ne_u32_e64 s2, 6, v57
    dd 0xd44d0003, 0x02027285    ; 07ff0: v_cmp_ne_u32_e64 s3, 5, v57
    dd 0xd44d0004, 0x02027284    ; 07ff8: v_cmp_ne_u32_e64 s4, 4, v57
    dd 0xd44d0005, 0x02027283    ; 08000: v_cmp_ne_u32_e64 s5, 3, v57
    dd 0xd44d0006, 0x02027282    ; 08008: v_cmp_ne_u32_e64 s6, 2, v57
    dd 0xd44d0007, 0x02027281    ; 08010: v_cmp_ne_u32_e64 s7, 1, v57
    dd 0xd44d0008, 0x02027280    ; 08018: v_cmp_ne_u32_e64 s8, 0, v57
    dd 0xd44d0009, 0x0202728b    ; 08020: v_cmp_ne_u32_e64 s9, 11, v57
    dd 0xd44d000a, 0x0202728a    ; 08028: v_cmp_ne_u32_e64 s10, 10, v57
    dd 0xd44d000b, 0x02027289    ; 08030: v_cmp_ne_u32_e64 s11, 9, v57
    dd 0xd44d000c, 0x02027288    ; 08038: v_cmp_ne_u32_e64 s12, 8, v57
    dd 0x024242ff, 0xff800000    ; 08040: v_cndmask_b32_e32 v33, 0xff800000, v33, vcc_lo
    dd 0xd5010020, 0x000a40ff, 0xff800000    ; 08048: v_cndmask_b32_e64 v32, 0xff800000, v32, s2
    dd 0xd501001f, 0x000e3eff, 0xff800000    ; 08054: v_cndmask_b32_e64 v31, 0xff800000, v31, s3
    dd 0xd501001e, 0x00123cff, 0xff800000    ; 08060: v_cndmask_b32_e64 v30, 0xff800000, v30, s4
    dd 0xd501001b, 0x001636ff, 0xff800000    ; 0806c: v_cndmask_b32_e64 v27, 0xff800000, v27, s5
    dd 0xd501001a, 0x001a34ff, 0xff800000    ; 08078: v_cndmask_b32_e64 v26, 0xff800000, v26, s6
    dd 0xd501001d, 0x001e3aff, 0xff800000    ; 08084: v_cndmask_b32_e64 v29, 0xff800000, v29, s7
    dd 0xd501001c, 0x002238ff, 0xff800000    ; 08090: v_cndmask_b32_e64 v28, 0xff800000, v28, s8
    dd 0xd5010025, 0x00264aff, 0xff800000    ; 0809c: v_cndmask_b32_e64 v37, 0xff800000, v37, s9
    dd 0xd5010024, 0x002a48ff, 0xff800000    ; 080a8: v_cndmask_b32_e64 v36, 0xff800000, v36, s10
    dd 0xd5010023, 0x002e46ff, 0xff800000    ; 080b4: v_cndmask_b32_e64 v35, 0xff800000, v35, s11
    dd 0xd5010022, 0x003244ff, 0xff800000    ; 080c0: v_cndmask_b32_e64 v34, 0xff800000, v34, s12
    dd 0xd62a0037, 0x046a3b1c    ; 080cc: v_max3_num_f32 v55, v28, v29, v26
    dd 0xd62a0039, 0x04823f1e    ; 080d4: v_max3_num_f32 v57, v30, v31, v32
    dd 0xbf870113    ; 080dc: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd62a003a, 0x04924722    ; 080e0: v_max3_num_f32 v58, v34, v35, v36
    dd 0xd62a0037, 0x04e63737    ; 080e8: v_max3_num_f32 v55, v55, v27, v57
    dd 0xbf870091    ; 080f0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd62a0037, 0x04ea4337    ; 080f4: v_max3_num_f32 v55, v55, v33, v58
    dd 0x2c6e4b37    ; 080fc: v_max_num_f32_e32 v55, v55, v37
    dd 0x8c7e0d7e    ; 08100: s_or_b32 exec_lo, exec_lo, s13
    dd 0xbf870001    ; 08104: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7e7202fa, 0xff016137    ; 08108: v_mov_b32_dpp v57, v55 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0x7c940229    ; 08110: v_cmp_eq_u32_e32 vcc_lo, s41, v1
    dd 0xd44d0002, 0x02027080    ; 08114: v_cmp_ne_u32_e64 s2, 0, v56
    dd 0xd44d0003, 0x02027081    ; 0811c: v_cmp_ne_u32_e64 s3, 1, v56
    dd 0xd44d0004, 0x02027082    ; 08124: v_cmp_ne_u32_e64 s4, 2, v56
    dd 0xd44d0005, 0x02027083    ; 0812c: v_cmp_ne_u32_e64 s5, 3, v56
    dd 0xd44d0006, 0x02027084    ; 08134: v_cmp_ne_u32_e64 s6, 4, v56
    dd 0xd44d0007, 0x02027085    ; 0813c: v_cmp_ne_u32_e64 s7, 5, v56
    dd 0xd44d0008, 0x02027086    ; 08144: v_cmp_ne_u32_e64 s8, 6, v56
    dd 0xd44d0009, 0x02027087    ; 0814c: v_cmp_ne_u32_e64 s9, 7, v56
    dd 0xd44d000a, 0x02027088    ; 08154: v_cmp_ne_u32_e64 s10, 8, v56
    dd 0xd44d000b, 0x02027089    ; 0815c: v_cmp_ne_u32_e64 s11, 9, v56
    dd 0xd44d000c, 0x0202708a    ; 08164: v_cmp_ne_u32_e64 s12, 10, v56
    dd 0xd44d000d, 0x0202708b    ; 0816c: v_cmp_ne_u32_e64 s13, 11, v56
    dd 0xd5010038, 0x000a58ff, 0xff800000    ; 08174: v_cndmask_b32_e64 v56, 0xff800000, v44, s2
    dd 0xd501003a, 0x000e5aff, 0xff800000    ; 08180: v_cndmask_b32_e64 v58, 0xff800000, v45, s3
    dd 0xd501003b, 0x001254ff, 0xff800000    ; 0818c: v_cndmask_b32_e64 v59, 0xff800000, v42, s4
    dd 0xd501003c, 0x001656ff, 0xff800000    ; 08198: v_cndmask_b32_e64 v60, 0xff800000, v43, s5
    dd 0xd501003d, 0x001a60ff, 0xff800000    ; 081a4: v_cndmask_b32_e64 v61, 0xff800000, v48, s6
    dd 0xd501003e, 0x001e62ff, 0xff800000    ; 081b0: v_cndmask_b32_e64 v62, 0xff800000, v49, s7
    dd 0xd501003f, 0x00225cff, 0xff800000    ; 081bc: v_cndmask_b32_e64 v63, 0xff800000, v46, s8
    dd 0xd5010040, 0x00265eff, 0xff800000    ; 081c8: v_cndmask_b32_e64 v64, 0xff800000, v47, s9
    dd 0xd5010041, 0x002a50ff, 0xff800000    ; 081d4: v_cndmask_b32_e64 v65, 0xff800000, v40, s10
    dd 0xd5010042, 0x002e52ff, 0xff800000    ; 081e0: v_cndmask_b32_e64 v66, 0xff800000, v41, s11
    dd 0xd5010043, 0x00324cff, 0xff800000    ; 081ec: v_cndmask_b32_e64 v67, 0xff800000, v38, s12
    dd 0xbe8200ff, 0xff800000    ; 081f8: s_mov_b32 s2, 0xff800000
    dd 0xbf8701b9    ; 08200: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(VALU_DEP_3)
    dd 0xcf24a002, 0x0d270137, 0x45003944    ; 08204: v_dual_cndmask_b32 v68, s2, v39, s13 :: v_dual_max_num_f32 v69, v55, v57
    dd 0xca52812f, 0x2f2e7f2e    ; 08210: v_dual_cndmask_b32 v47, v47, v64 :: v_dual_cndmask_b32 v46, v46, v63
    dd 0xca527d31, 0x31307b30    ; 08218: v_dual_cndmask_b32 v49, v49, v62 :: v_dual_cndmask_b32 v48, v48, v61
    dd 0x7e7a02fa, 0xff016245    ; 08220: v_mov_b32_dpp v61, v69 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xca52792b, 0x2b2a772a    ; 08228: v_dual_cndmask_b32 v43, v43, v60 :: v_dual_cndmask_b32 v42, v42, v59
    dd 0xca52752d, 0x2d2c712c    ; 08230: v_dual_cndmask_b32 v45, v45, v58 :: v_dual_cndmask_b32 v44, v44, v56
    dd 0xca528927, 0x38388726    ; 08238: v_dual_cndmask_b32 v56, v39, v68 :: v_dual_cndmask_b32 v57, v38, v67
    dd 0xca528529, 0x293a8328    ; 08240: v_dual_cndmask_b32 v41, v41, v66 :: v_dual_cndmask_b32 v58, v40, v65
    dd 0xbf870233    ; 08248: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(VALU_DEP_4)
    dd 0xd62a0026, 0x04aa5b2c    ; 0824c: v_max3_num_f32 v38, v44, v45, v42
    dd 0xd62a0027, 0x04ba6330    ; 08254: v_max3_num_f32 v39, v48, v49, v46
    dd 0x2c507b45    ; 0825c: v_max_num_f32_e32 v40, v69, v61
    dd 0xd62a003b, 0x04e6533a    ; 08260: v_max3_num_f32 v59, v58, v41, v57
    dd 0xbf870193    ; 08268: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd62a0026, 0x049e5726    ; 0826c: v_max3_num_f32 v38, v38, v43, v39
    dd 0x7e4e02fa, 0xff016428    ; 08274: v_mov_b32_dpp v39, v40 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870092    ; 0827c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd62a0026, 0x04ee5f26    ; 08280: v_max3_num_f32 v38, v38, v47, v59
    dd 0xca944f28, 0x27267126    ; 08288: v_dual_max_num_f32 v39, v40, v39 :: v_dual_max_num_f32 v38, v38, v56
    dd 0xbf870111    ; 08290: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x7e5002fa, 0xff016827    ; 08294: v_mov_b32_dpp v40, v39 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0x7e7602fa, 0xff016126    ; 0829c: v_mov_b32_dpp v59, v38 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf8700c1    ; 082a4: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_1)
    dd 0xcf28a127, 0x00280126, 0x3b003b27    ; 082a8: v_dual_max_num_f32 v39, v39, v40 :: v_dual_max_num_f32 v59, v38, v59
    dd 0xbf880f9f    ; 082b4: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x28002736    ; 082b8: ds_bpermute_b32 v40, v54, v39
    dd 0x7e7802fa, 0xff01623b    ; 082c0: v_mov_b32_dpp v60, v59 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0x2c76793b    ; 082c8: v_max_num_f32_e32 v59, v59, v60
    dd 0xbf870091    ; 082cc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x7e7802fa, 0xff01643b    ; 082d0: v_mov_b32_dpp v60, v59 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0x2c76793b    ; 082d8: v_max_num_f32_e32 v59, v59, v60
    dd 0xbf870091    ; 082dc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x7e7802fa, 0xff01683b    ; 082e0: v_mov_b32_dpp v60, v59 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0x2c76793b    ; 082e8: v_max_num_f32_e32 v59, v59, v60
    dd 0xbf880f9f    ; 082ec: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x3c003b36    ; 082f0: ds_bpermute_b32 v60, v54, v59
    dd 0xbfc60000    ; 082f8: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 082fc: s_wait_alu depctr_vm_vsrc(0)
    dd 0x2c76793b    ; 08300: v_max_num_f32_e32 v59, v59, v60
    dd 0xbf870001    ; 08304: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd412000d, 0x02027726    ; 08308: v_cmp_eq_f32_e64 s13, v38, v59
    dd 0xd412000c, 0x02027738    ; 08310: v_cmp_eq_f32_e64 s12, v56, v59
    dd 0xd412000b, 0x02027739    ; 08318: v_cmp_eq_f32_e64 s11, v57, v59
    dd 0xd412000a, 0x02027729    ; 08320: v_cmp_eq_f32_e64 s10, v41, v59
    dd 0xd4120009, 0x0202773a    ; 08328: v_cmp_eq_f32_e64 s9, v58, v59
    dd 0xd4120008, 0x0202772f    ; 08330: v_cmp_eq_f32_e64 s8, v47, v59
    dd 0xd4120007, 0x0202772e    ; 08338: v_cmp_eq_f32_e64 s7, v46, v59
    dd 0xd4120006, 0x02027731    ; 08340: v_cmp_eq_f32_e64 s6, v49, v59
    dd 0xd4120005, 0x02027730    ; 08348: v_cmp_eq_f32_e64 s5, v48, v59
    dd 0xd4120004, 0x0202772b    ; 08350: v_cmp_eq_f32_e64 s4, v43, v59
    dd 0xd4120003, 0x0202772a    ; 08358: v_cmp_eq_f32_e64 s3, v42, v59
    dd 0xd4120002, 0x0202772d    ; 08360: v_cmp_eq_f32_e64 s2, v45, v59
    dd 0x7c24772c    ; 08368: v_cmp_eq_f32_e32 vcc_lo, v44, v59
    dd 0xd5010026, 0x00311680    ; 0836c: v_cndmask_b32_e64 v38, 0, 11, s12
    dd 0xbe8f080d    ; 08374: s_ctz_i32_b32 s15, s13
    dd 0xbf07800d    ; 08378: s_cmp_lg_u32 s13, 0
    dd 0x982e800f    ; 0837c: s_cselect_b32 s46, s15, 0
    dd 0xbf8704a1    ; 08380: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xd5010026, 0x002d1526    ; 08384: v_cndmask_b32_e64 v38, v38, 10, s11
    dd 0x810ec10d    ; 0838c: s_add_co_i32 s14, s13, -1
    dd 0x8b0e0e0d    ; 08390: s_and_b32 s14, s13, s14
    dd 0xbf870091    ; 08394: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010026, 0x00291326    ; 08398: v_cndmask_b32_e64 v38, v38, 9, s10
    dd 0xd5010026, 0x00251126    ; 083a0: v_cndmask_b32_e64 v38, v38, 8, s9
    dd 0xbf870091    ; 083a8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010026, 0x00210f26    ; 083ac: v_cndmask_b32_e64 v38, v38, 7, s8
    dd 0xd5010026, 0x001d0d26    ; 083b4: v_cndmask_b32_e64 v38, v38, 6, s7
    dd 0xbf870091    ; 083bc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010026, 0x00190b26    ; 083c0: v_cndmask_b32_e64 v38, v38, 5, s6
    dd 0xd5010026, 0x00150926    ; 083c8: v_cndmask_b32_e64 v38, v38, 4, s5
    dd 0xbf870091    ; 083d0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010026, 0x00110726    ; 083d4: v_cndmask_b32_e64 v38, v38, 3, s4
    dd 0xd5010026, 0x000d0526    ; 083dc: v_cndmask_b32_e64 v38, v38, 2, s3
    dd 0xbf870091    ; 083e4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010026, 0x00090326    ; 083e8: v_cndmask_b32_e64 v38, v38, 1, s2
    dd 0xd5010026, 0x01a90126    ; 083f0: v_cndmask_b32_e64 v38, v38, 0, vcc_lo
    dd 0xbf870091    ; 083f8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf452085, 0x00260083, 0x3c40263b    ; 083fc: v_dual_lshlrev_b32 v59, 5, v38 :: v_dual_bitop2_b32 v60, 3, v38 bitop3:0x40
    dd 0x367676ff, 0x7fffff80    ; 08408: v_and_b32_e32 v59, 0x7fffff80, v59
    dd 0xbf870001    ; 08410: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd658003b, 0x04d6773c    ; 08414: v_or3_b32 v59, v60, v59, v53
    dd 0xbfa214f8    ; 0841c: s_cbranch_scc1 5368
    dd 0xcf289127, 0x0028010e, 0x280c1927    ; 08420: v_dual_max_num_f32 v39, v39, v40 :: v_dual_cndmask_b32 v40, v14, v25, s12
    dd 0xbf870112    ; 0842c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd760002b, 0x02005d3b    ; 08430: v_readlane_b32 s43, v59, s46
    dd 0xd4120017, 0x02024f37    ; 08438: v_cmp_eq_f32_e64 s23, v55, v39
    dd 0xbf870003    ; 08440: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd5010028, 0x002e3128    ; 08444: v_cndmask_b32_e64 v40, v40, v24, s11
    dd 0xd4120016, 0x02024f25    ; 0844c: v_cmp_eq_f32_e64 s22, v37, v39
    dd 0xd412000b, 0x02024f24    ; 08454: v_cmp_eq_f32_e64 s11, v36, v39
    dd 0xd412000c, 0x02024f23    ; 0845c: v_cmp_eq_f32_e64 s12, v35, v39
    dd 0xd412000d, 0x02024f22    ; 08464: v_cmp_eq_f32_e64 s13, v34, v39
    dd 0xd412000e, 0x02024f21    ; 0846c: v_cmp_eq_f32_e64 s14, v33, v39
    dd 0xd412000f, 0x02024f20    ; 08474: v_cmp_eq_f32_e64 s15, v32, v39
    dd 0xd4120010, 0x02024f1f    ; 0847c: v_cmp_eq_f32_e64 s16, v31, v39
    dd 0xd4120011, 0x02024f1e    ; 08484: v_cmp_eq_f32_e64 s17, v30, v39
    dd 0xd4120012, 0x02024f1b    ; 0848c: v_cmp_eq_f32_e64 s18, v27, v39
    dd 0xd4120013, 0x02024f1a    ; 08494: v_cmp_eq_f32_e64 s19, v26, v39
    dd 0xd4120014, 0x02024f1d    ; 0849c: v_cmp_eq_f32_e64 s20, v29, v39
    dd 0xd4120015, 0x02024f1c    ; 084a4: v_cmp_eq_f32_e64 s21, v28, v39
    dd 0xd5010027, 0x002a2f28    ; 084ac: v_cndmask_b32_e64 v39, v40, v23, s10
    dd 0xd5010028, 0x00591680    ; 084b4: v_cndmask_b32_e64 v40, 0, 11, s22
    dd 0xbe8a0817    ; 084bc: s_ctz_i32_b32 s10, s23
    dd 0xbf078017    ; 084c0: s_cmp_lg_u32 s23, 0
    dd 0xbf870112    ; 084c4: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010027, 0x00262d27    ; 084c8: v_cndmask_b32_e64 v39, v39, v22, s9
    dd 0xd5010028, 0x002d1528    ; 084d0: v_cndmask_b32_e64 v40, v40, 10, s11
    dd 0x9809800a    ; 084d8: s_cselect_b32 s9, s10, 0
    dd 0x8129c117    ; 084dc: s_add_co_i32 s41, s23, -1
    dd 0xbf870112    ; 084e0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010027, 0x00222b27    ; 084e4: v_cndmask_b32_e64 v39, v39, v21, s8
    dd 0xd5010028, 0x00311328    ; 084ec: v_cndmask_b32_e64 v40, v40, 9, s12
    dd 0x8b082917    ; 084f4: s_and_b32 s8, s23, s41
    dd 0xbf870112    ; 084f8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010027, 0x001e2927    ; 084fc: v_cndmask_b32_e64 v39, v39, v20, s7
    dd 0xd5010028, 0x00351128    ; 08504: v_cndmask_b32_e64 v40, v40, 8, s13
    dd 0xbf870112    ; 0850c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010027, 0x001a2727    ; 08510: v_cndmask_b32_e64 v39, v39, v19, s6
    dd 0xd5010028, 0x00390f28    ; 08518: v_cndmask_b32_e64 v40, v40, 7, s14
    dd 0xbf870112    ; 08520: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010027, 0x00162527    ; 08524: v_cndmask_b32_e64 v39, v39, v18, s5
    dd 0xd5010028, 0x003d0d28    ; 0852c: v_cndmask_b32_e64 v40, v40, 6, s15
    dd 0xbf870112    ; 08534: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010027, 0x00122327    ; 08538: v_cndmask_b32_e64 v39, v39, v17, s4
    dd 0xd5010028, 0x00410b28    ; 08540: v_cndmask_b32_e64 v40, v40, 5, s16
    dd 0xbf870112    ; 08548: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010027, 0x000e2127    ; 0854c: v_cndmask_b32_e64 v39, v39, v16, s3
    dd 0xd5010028, 0x00450928    ; 08554: v_cndmask_b32_e64 v40, v40, 4, s17
    dd 0xbf870112    ; 0855c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010027, 0x000a1f27    ; 08560: v_cndmask_b32_e64 v39, v39, v15, s2
    dd 0xd5010028, 0x00490728    ; 08568: v_cndmask_b32_e64 v40, v40, 3, s18
    dd 0xbf870112    ; 08570: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x024e1d27    ; 08574: v_cndmask_b32_e32 v39, v39, v14, vcc_lo
    dd 0xd5010028, 0x004d0528    ; 08578: v_cndmask_b32_e64 v40, v40, 2, s19
    dd 0xbf870112    ; 08580: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd760002c, 0x02005d27    ; 08584: v_readlane_b32 s44, v39, s46
    dd 0xd5010027, 0x00510328    ; 0858c: v_cndmask_b32_e64 v39, v40, 1, s20
    dd 0xbf870091    ; 08594: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010027, 0x00550127    ; 08598: v_cndmask_b32_e64 v39, v39, 0, s21
    dd 0xcf452085, 0x00270083, 0x3b402728    ; 085a0: v_dual_lshlrev_b32 v40, 5, v39 :: v_dual_bitop2_b32 v59, 3, v39 bitop3:0x40
    dd 0xbf870091    ; 085ac: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x365050ff, 0x7fffff80    ; 085b0: v_and_b32_e32 v40, 0x7fffff80, v40
    dd 0xd6580028, 0x04d6513b    ; 085b8: v_or3_b32 v40, v59, v40, v53
    dd 0xbfa214b6    ; 085c0: s_cbranch_scc1 5302
    dd 0xd501003b, 0x005a1b02    ; 085c4: v_cndmask_b32_e64 v59, v2, v13, s22
    dd 0xbf870112    ; 085cc: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd760002d, 0x02001328    ; 085d0: v_readlane_b32 s45, v40, s9
    dd 0xd5010028, 0x002e193b    ; 085d8: v_cndmask_b32_e64 v40, v59, v12, s11
    dd 0xbf870091    ; 085e0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010028, 0x00321728    ; 085e4: v_cndmask_b32_e64 v40, v40, v11, s12
    dd 0xd5010028, 0x00361528    ; 085ec: v_cndmask_b32_e64 v40, v40, v10, s13
    dd 0xbf870091    ; 085f4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010028, 0x003a1328    ; 085f8: v_cndmask_b32_e64 v40, v40, v9, s14
    dd 0xd5010028, 0x003e1128    ; 08600: v_cndmask_b32_e64 v40, v40, v8, s15
    dd 0xbf870091    ; 08608: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010028, 0x00420f28    ; 0860c: v_cndmask_b32_e64 v40, v40, v7, s16
    dd 0xd5010028, 0x00460d28    ; 08614: v_cndmask_b32_e64 v40, v40, v6, s17
    dd 0xbf870091    ; 0861c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010028, 0x004a0b28    ; 08620: v_cndmask_b32_e64 v40, v40, v5, s18
    dd 0xd5010028, 0x004e0928    ; 08628: v_cndmask_b32_e64 v40, v40, v4, s19
    dd 0xbf870091    ; 08630: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010028, 0x00520728    ; 08634: v_cndmask_b32_e64 v40, v40, v3, s20
    dd 0xd5010028, 0x00560528    ; 0863c: v_cndmask_b32_e64 v40, v40, v2, s21
    dd 0xbf870001    ; 08644: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd7600029, 0x02001328    ; 08648: v_readlane_b32 s41, v40, s9
    dd 0xbe8d007e    ; 08650: s_mov_b32 s13, exec_lo
    dd 0x7d940209    ; 08654: v_cmpx_eq_u32_e32 s9, v1
    dd 0xbfa50047    ; 08658: s_cbranch_execz 71
    dd 0x7c9a4e87    ; 0865c: v_cmp_ne_u32_e32 vcc_lo, 7, v39
    dd 0xd44d0002, 0x02024e86    ; 08660: v_cmp_ne_u32_e64 s2, 6, v39
    dd 0xd44d0003, 0x02024e85    ; 08668: v_cmp_ne_u32_e64 s3, 5, v39
    dd 0xd44d0004, 0x02024e84    ; 08670: v_cmp_ne_u32_e64 s4, 4, v39
    dd 0xd44d0005, 0x02024e83    ; 08678: v_cmp_ne_u32_e64 s5, 3, v39
    dd 0xd44d0006, 0x02024e82    ; 08680: v_cmp_ne_u32_e64 s6, 2, v39
    dd 0xd44d0007, 0x02024e81    ; 08688: v_cmp_ne_u32_e64 s7, 1, v39
    dd 0xd44d0008, 0x02024e80    ; 08690: v_cmp_ne_u32_e64 s8, 0, v39
    dd 0xd44d0009, 0x02024e8b    ; 08698: v_cmp_ne_u32_e64 s9, 11, v39
    dd 0xd44d000a, 0x02024e8a    ; 086a0: v_cmp_ne_u32_e64 s10, 10, v39
    dd 0xd44d000b, 0x02024e89    ; 086a8: v_cmp_ne_u32_e64 s11, 9, v39
    dd 0xd44d000c, 0x02024e88    ; 086b0: v_cmp_ne_u32_e64 s12, 8, v39
    dd 0x024242ff, 0xff800000    ; 086b8: v_cndmask_b32_e32 v33, 0xff800000, v33, vcc_lo
    dd 0xd5010020, 0x000a40ff, 0xff800000    ; 086c0: v_cndmask_b32_e64 v32, 0xff800000, v32, s2
    dd 0xd501001f, 0x000e3eff, 0xff800000    ; 086cc: v_cndmask_b32_e64 v31, 0xff800000, v31, s3
    dd 0xd501001e, 0x00123cff, 0xff800000    ; 086d8: v_cndmask_b32_e64 v30, 0xff800000, v30, s4
    dd 0xd501001b, 0x001636ff, 0xff800000    ; 086e4: v_cndmask_b32_e64 v27, 0xff800000, v27, s5
    dd 0xd501001a, 0x001a34ff, 0xff800000    ; 086f0: v_cndmask_b32_e64 v26, 0xff800000, v26, s6
    dd 0xd501001d, 0x001e3aff, 0xff800000    ; 086fc: v_cndmask_b32_e64 v29, 0xff800000, v29, s7
    dd 0xd501001c, 0x002238ff, 0xff800000    ; 08708: v_cndmask_b32_e64 v28, 0xff800000, v28, s8
    dd 0xd5010025, 0x00264aff, 0xff800000    ; 08714: v_cndmask_b32_e64 v37, 0xff800000, v37, s9
    dd 0xd5010024, 0x002a48ff, 0xff800000    ; 08720: v_cndmask_b32_e64 v36, 0xff800000, v36, s10
    dd 0xd5010023, 0x002e46ff, 0xff800000    ; 0872c: v_cndmask_b32_e64 v35, 0xff800000, v35, s11
    dd 0xd5010022, 0x003244ff, 0xff800000    ; 08738: v_cndmask_b32_e64 v34, 0xff800000, v34, s12
    dd 0xd62a0027, 0x046a3b1c    ; 08744: v_max3_num_f32 v39, v28, v29, v26
    dd 0xd62a0028, 0x04823f1e    ; 0874c: v_max3_num_f32 v40, v30, v31, v32
    dd 0xbf870113    ; 08754: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd62a0037, 0x04924722    ; 08758: v_max3_num_f32 v55, v34, v35, v36
    dd 0xd62a0027, 0x04a23727    ; 08760: v_max3_num_f32 v39, v39, v27, v40
    dd 0xbf870091    ; 08768: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd62a0027, 0x04de4327    ; 0876c: v_max3_num_f32 v39, v39, v33, v55
    dd 0x2c6e4b27    ; 08774: v_max_num_f32_e32 v55, v39, v37
    dd 0x8c7e0d7e    ; 08778: s_or_b32 exec_lo, exec_lo, s13
    dd 0xbf870001    ; 0877c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7e4e02fa, 0xff016137    ; 08780: v_mov_b32_dpp v39, v55 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0x7c94022e    ; 08788: v_cmp_eq_u32_e32 vcc_lo, s46, v1
    dd 0xd44d0002, 0x02024c80    ; 0878c: v_cmp_ne_u32_e64 s2, 0, v38
    dd 0xd44d0003, 0x02024c81    ; 08794: v_cmp_ne_u32_e64 s3, 1, v38
    dd 0xd44d0004, 0x02024c82    ; 0879c: v_cmp_ne_u32_e64 s4, 2, v38
    dd 0xd44d0005, 0x02024c83    ; 087a4: v_cmp_ne_u32_e64 s5, 3, v38
    dd 0xd44d0006, 0x02024c84    ; 087ac: v_cmp_ne_u32_e64 s6, 4, v38
    dd 0xd44d0007, 0x02024c85    ; 087b4: v_cmp_ne_u32_e64 s7, 5, v38
    dd 0xd44d0008, 0x02024c86    ; 087bc: v_cmp_ne_u32_e64 s8, 6, v38
    dd 0xd44d0009, 0x02024c87    ; 087c4: v_cmp_ne_u32_e64 s9, 7, v38
    dd 0xd44d000a, 0x02024c88    ; 087cc: v_cmp_ne_u32_e64 s10, 8, v38
    dd 0xd44d000b, 0x02024c89    ; 087d4: v_cmp_ne_u32_e64 s11, 9, v38
    dd 0xd44d000c, 0x02024c8a    ; 087dc: v_cmp_ne_u32_e64 s12, 10, v38
    dd 0xd44d000d, 0x02024c8b    ; 087e4: v_cmp_ne_u32_e64 s13, 11, v38
    dd 0xd501003b, 0x000a58ff, 0xff800000    ; 087ec: v_cndmask_b32_e64 v59, 0xff800000, v44, s2
    dd 0xd501003c, 0x000e5aff, 0xff800000    ; 087f8: v_cndmask_b32_e64 v60, 0xff800000, v45, s3
    dd 0xd501003d, 0x001254ff, 0xff800000    ; 08804: v_cndmask_b32_e64 v61, 0xff800000, v42, s4
    dd 0xd501003e, 0x001656ff, 0xff800000    ; 08810: v_cndmask_b32_e64 v62, 0xff800000, v43, s5
    dd 0xd5010026, 0x001a60ff, 0xff800000    ; 0881c: v_cndmask_b32_e64 v38, 0xff800000, v48, s6
    dd 0xd5010028, 0x001e62ff, 0xff800000    ; 08828: v_cndmask_b32_e64 v40, 0xff800000, v49, s7
    dd 0xd501003f, 0x00225cff, 0xff800000    ; 08834: v_cndmask_b32_e64 v63, 0xff800000, v46, s8
    dd 0xd5010040, 0x00265eff, 0xff800000    ; 08840: v_cndmask_b32_e64 v64, 0xff800000, v47, s9
    dd 0xd5010041, 0x002a74ff, 0xff800000    ; 0884c: v_cndmask_b32_e64 v65, 0xff800000, v58, s10
    dd 0xd5010042, 0x002e52ff, 0xff800000    ; 08858: v_cndmask_b32_e64 v66, 0xff800000, v41, s11
    dd 0xd5010043, 0x003272ff, 0xff800000    ; 08864: v_cndmask_b32_e64 v67, 0xff800000, v57, s12
    dd 0xbe8200ff, 0xff800000    ; 08870: s_mov_b32 s2, 0xff800000
    dd 0xbf8701b9    ; 08878: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(VALU_DEP_3)
    dd 0xcf24a002, 0x0d380137, 0x45002744    ; 0887c: v_dual_cndmask_b32 v68, s2, v56, s13 :: v_dual_max_num_f32 v69, v55, v39
    dd 0xcf24912f, 0x6a40012e, 0x276a3f2f    ; 08888: v_dual_cndmask_b32 v47, v47, v64, vcc_lo :: v_dual_cndmask_b32 v39, v46, v63, vcc_lo
    dd 0xcf249131, 0x6a280130, 0x266a2628    ; 08894: v_dual_cndmask_b32 v40, v49, v40, vcc_lo :: v_dual_cndmask_b32 v38, v48, v38, vcc_lo
    dd 0x7e7e02fa, 0xff016245    ; 088a0: v_mov_b32_dpp v63, v69 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xca527d2b, 0x312a7b2a    ; 088a8: v_dual_cndmask_b32 v49, v43, v62 :: v_dual_cndmask_b32 v42, v42, v61
    dd 0xca52792d, 0x2b2c772c    ; 088b0: v_dual_cndmask_b32 v43, v45, v60 :: v_dual_cndmask_b32 v44, v44, v59
    dd 0xca528938, 0x2d2e8739    ; 088b8: v_dual_cndmask_b32 v45, v56, v68 :: v_dual_cndmask_b32 v46, v57, v67
    dd 0xca528529, 0x2930833a    ; 088c0: v_dual_cndmask_b32 v41, v41, v66 :: v_dual_cndmask_b32 v48, v58, v65
    dd 0xbf870233    ; 088c8: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(VALU_DEP_4)
    dd 0xd62a0038, 0x04aa572c    ; 088cc: v_max3_num_f32 v56, v44, v43, v42
    dd 0xd62a0039, 0x049e5126    ; 088d4: v_max3_num_f32 v57, v38, v40, v39
    dd 0x2c747f45    ; 088dc: v_max_num_f32_e32 v58, v69, v63
    dd 0xd62a003b, 0x04ba5330    ; 088e0: v_max3_num_f32 v59, v48, v41, v46
    dd 0xbf870193    ; 088e8: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd62a0038, 0x04e66338    ; 088ec: v_max3_num_f32 v56, v56, v49, v57
    dd 0x7e7202fa, 0xff01643a    ; 088f4: v_mov_b32_dpp v57, v58 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870112    ; 088fc: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd62a0038, 0x04ee5f38    ; 08900: v_max3_num_f32 v56, v56, v47, v59
    dd 0x2c72733a    ; 08908: v_max_num_f32_e32 v57, v58, v57
    dd 0xbf870112    ; 0890c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x2c705b38    ; 08910: v_max_num_f32_e32 v56, v56, v45
    dd 0x7e7402fa, 0xff016839    ; 08914: v_mov_b32_dpp v58, v57 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf870092    ; 0891c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x7e7602fa, 0xff016138    ; 08920: v_mov_b32_dpp v59, v56 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xcf28a139, 0x003a0138, 0x3b003b39    ; 08928: v_dual_max_num_f32 v57, v57, v58 :: v_dual_max_num_f32 v59, v56, v59
    dd 0xbf880f9f    ; 08934: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x3a003936    ; 08938: ds_bpermute_b32 v58, v54, v57
    dd 0x7e7802fa, 0xff01623b    ; 08940: v_mov_b32_dpp v60, v59 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 08948: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2c76793b    ; 0894c: v_max_num_f32_e32 v59, v59, v60
    dd 0x7e7802fa, 0xff01643b    ; 08950: v_mov_b32_dpp v60, v59 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 08958: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2c76793b    ; 0895c: v_max_num_f32_e32 v59, v59, v60
    dd 0x7e7802fa, 0xff01683b    ; 08960: v_mov_b32_dpp v60, v59 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf870001    ; 08968: s_delay_alu instid0(VALU_DEP_1)
    dd 0x2c76793b    ; 0896c: v_max_num_f32_e32 v59, v59, v60
    dd 0xbf880f9f    ; 08970: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x3c003b36    ; 08974: ds_bpermute_b32 v60, v54, v59
    dd 0xbfc60000    ; 0897c: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 08980: s_wait_alu depctr_vm_vsrc(0)
    dd 0x2c76793b    ; 08984: v_max_num_f32_e32 v59, v59, v60
    dd 0xbf870001    ; 08988: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd412000d, 0x02027738    ; 0898c: v_cmp_eq_f32_e64 s13, v56, v59
    dd 0xd412000c, 0x0202772d    ; 08994: v_cmp_eq_f32_e64 s12, v45, v59
    dd 0xd412000b, 0x0202772e    ; 0899c: v_cmp_eq_f32_e64 s11, v46, v59
    dd 0xd412000a, 0x02027729    ; 089a4: v_cmp_eq_f32_e64 s10, v41, v59
    dd 0xd4120009, 0x02027730    ; 089ac: v_cmp_eq_f32_e64 s9, v48, v59
    dd 0xd4120008, 0x0202772f    ; 089b4: v_cmp_eq_f32_e64 s8, v47, v59
    dd 0xd4120007, 0x02027727    ; 089bc: v_cmp_eq_f32_e64 s7, v39, v59
    dd 0xd4120006, 0x02027728    ; 089c4: v_cmp_eq_f32_e64 s6, v40, v59
    dd 0xd4120005, 0x02027726    ; 089cc: v_cmp_eq_f32_e64 s5, v38, v59
    dd 0xd4120004, 0x02027731    ; 089d4: v_cmp_eq_f32_e64 s4, v49, v59
    dd 0xd4120003, 0x0202772a    ; 089dc: v_cmp_eq_f32_e64 s3, v42, v59
    dd 0xd4120002, 0x0202772b    ; 089e4: v_cmp_eq_f32_e64 s2, v43, v59
    dd 0x7c24772c    ; 089ec: v_cmp_eq_f32_e32 vcc_lo, v44, v59
    dd 0xd5010038, 0x00311680    ; 089f0: v_cndmask_b32_e64 v56, 0, 11, s12
    dd 0xbe8f080d    ; 089f8: s_ctz_i32_b32 s15, s13
    dd 0xbf07800d    ; 089fc: s_cmp_lg_u32 s13, 0
    dd 0x9845800f    ; 08a00: s_cselect_b32 s69, s15, 0
    dd 0xbf8704a1    ; 08a04: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xd5010038, 0x002d1538    ; 08a08: v_cndmask_b32_e64 v56, v56, 10, s11
    dd 0x810ec10d    ; 08a10: s_add_co_i32 s14, s13, -1
    dd 0x8b0e0e0d    ; 08a14: s_and_b32 s14, s13, s14
    dd 0xbf870091    ; 08a18: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010038, 0x00291338    ; 08a1c: v_cndmask_b32_e64 v56, v56, 9, s10
    dd 0xd5010038, 0x00251138    ; 08a24: v_cndmask_b32_e64 v56, v56, 8, s9
    dd 0xbf870091    ; 08a2c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010038, 0x00210f38    ; 08a30: v_cndmask_b32_e64 v56, v56, 7, s8
    dd 0xd5010038, 0x001d0d38    ; 08a38: v_cndmask_b32_e64 v56, v56, 6, s7
    dd 0xbf870091    ; 08a40: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010038, 0x00190b38    ; 08a44: v_cndmask_b32_e64 v56, v56, 5, s6
    dd 0xd5010038, 0x00150938    ; 08a4c: v_cndmask_b32_e64 v56, v56, 4, s5
    dd 0xbf870091    ; 08a54: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010038, 0x00110738    ; 08a58: v_cndmask_b32_e64 v56, v56, 3, s4
    dd 0xd5010038, 0x000d0538    ; 08a60: v_cndmask_b32_e64 v56, v56, 2, s3
    dd 0xbf870091    ; 08a68: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010038, 0x00090338    ; 08a6c: v_cndmask_b32_e64 v56, v56, 1, s2
    dd 0xd5010038, 0x01a90138    ; 08a74: v_cndmask_b32_e64 v56, v56, 0, vcc_lo
    dd 0xbf870091    ; 08a7c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf452085, 0x00380083, 0x3c40383b    ; 08a80: v_dual_lshlrev_b32 v59, 5, v56 :: v_dual_bitop2_b32 v60, 3, v56 bitop3:0x40
    dd 0x367676ff, 0x7fffff80    ; 08a8c: v_and_b32_e32 v59, 0x7fffff80, v59
    dd 0xbf870001    ; 08a94: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd658003b, 0x04d6773c    ; 08a98: v_or3_b32 v59, v60, v59, v53
    dd 0xbfa213a3    ; 08aa0: s_cbranch_scc1 5027
    dd 0xcf289139, 0x003a010e, 0x3a0c1939    ; 08aa4: v_dual_max_num_f32 v57, v57, v58 :: v_dual_cndmask_b32 v58, v14, v25, s12
    dd 0xbf870112    ; 08ab0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd760002f, 0x02008b3b    ; 08ab4: v_readlane_b32 s47, v59, s69
    dd 0xd4120017, 0x02027337    ; 08abc: v_cmp_eq_f32_e64 s23, v55, v57
    dd 0xbf870003    ; 08ac4: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd501003a, 0x002e313a    ; 08ac8: v_cndmask_b32_e64 v58, v58, v24, s11
    dd 0xd4120016, 0x02027325    ; 08ad0: v_cmp_eq_f32_e64 s22, v37, v57
    dd 0xd412000b, 0x02027324    ; 08ad8: v_cmp_eq_f32_e64 s11, v36, v57
    dd 0xd412000c, 0x02027323    ; 08ae0: v_cmp_eq_f32_e64 s12, v35, v57
    dd 0xd412000d, 0x02027322    ; 08ae8: v_cmp_eq_f32_e64 s13, v34, v57
    dd 0xd412000e, 0x02027321    ; 08af0: v_cmp_eq_f32_e64 s14, v33, v57
    dd 0xd412000f, 0x02027320    ; 08af8: v_cmp_eq_f32_e64 s15, v32, v57
    dd 0xd4120010, 0x0202731f    ; 08b00: v_cmp_eq_f32_e64 s16, v31, v57
    dd 0xd4120011, 0x0202731e    ; 08b08: v_cmp_eq_f32_e64 s17, v30, v57
    dd 0xd4120012, 0x0202731b    ; 08b10: v_cmp_eq_f32_e64 s18, v27, v57
    dd 0xd4120013, 0x0202731a    ; 08b18: v_cmp_eq_f32_e64 s19, v26, v57
    dd 0xd4120014, 0x0202731d    ; 08b20: v_cmp_eq_f32_e64 s20, v29, v57
    dd 0xd4120015, 0x0202731c    ; 08b28: v_cmp_eq_f32_e64 s21, v28, v57
    dd 0xd5010039, 0x002a2f3a    ; 08b30: v_cndmask_b32_e64 v57, v58, v23, s10
    dd 0xd501003a, 0x00591680    ; 08b38: v_cndmask_b32_e64 v58, 0, 11, s22
    dd 0xbe8a0817    ; 08b40: s_ctz_i32_b32 s10, s23
    dd 0xbf078017    ; 08b44: s_cmp_lg_u32 s23, 0
    dd 0xbf870112    ; 08b48: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x00262d39    ; 08b4c: v_cndmask_b32_e64 v57, v57, v22, s9
    dd 0xd501003a, 0x002d153a    ; 08b54: v_cndmask_b32_e64 v58, v58, 10, s11
    dd 0x9809800a    ; 08b5c: s_cselect_b32 s9, s10, 0
    dd 0x812ec117    ; 08b60: s_add_co_i32 s46, s23, -1
    dd 0xbf870112    ; 08b64: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x00222b39    ; 08b68: v_cndmask_b32_e64 v57, v57, v21, s8
    dd 0xd501003a, 0x0031133a    ; 08b70: v_cndmask_b32_e64 v58, v58, 9, s12
    dd 0x8b082e17    ; 08b78: s_and_b32 s8, s23, s46
    dd 0xbf870112    ; 08b7c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x001e2939    ; 08b80: v_cndmask_b32_e64 v57, v57, v20, s7
    dd 0xd501003a, 0x0035113a    ; 08b88: v_cndmask_b32_e64 v58, v58, 8, s13
    dd 0xbf870112    ; 08b90: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x001a2739    ; 08b94: v_cndmask_b32_e64 v57, v57, v19, s6
    dd 0xd501003a, 0x00390f3a    ; 08b9c: v_cndmask_b32_e64 v58, v58, 7, s14
    dd 0xbf870112    ; 08ba4: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x00162539    ; 08ba8: v_cndmask_b32_e64 v57, v57, v18, s5
    dd 0xd501003a, 0x003d0d3a    ; 08bb0: v_cndmask_b32_e64 v58, v58, 6, s15
    dd 0xbf870112    ; 08bb8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x00122339    ; 08bbc: v_cndmask_b32_e64 v57, v57, v17, s4
    dd 0xd501003a, 0x00410b3a    ; 08bc4: v_cndmask_b32_e64 v58, v58, 5, s16
    dd 0xbf870112    ; 08bcc: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x000e2139    ; 08bd0: v_cndmask_b32_e64 v57, v57, v16, s3
    dd 0xd501003a, 0x0045093a    ; 08bd8: v_cndmask_b32_e64 v58, v58, 4, s17
    dd 0xbf870112    ; 08be0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x000a1f39    ; 08be4: v_cndmask_b32_e64 v57, v57, v15, s2
    dd 0xd501003a, 0x0049073a    ; 08bec: v_cndmask_b32_e64 v58, v58, 3, s18
    dd 0xbf870112    ; 08bf4: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x02721d39    ; 08bf8: v_cndmask_b32_e32 v57, v57, v14, vcc_lo
    dd 0xd501003a, 0x004d053a    ; 08bfc: v_cndmask_b32_e64 v58, v58, 2, s19
    dd 0xbf870112    ; 08c04: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd7600030, 0x02008b39    ; 08c08: v_readlane_b32 s48, v57, s69
    dd 0xd5010039, 0x0051033a    ; 08c10: v_cndmask_b32_e64 v57, v58, 1, s20
    dd 0xbf870091    ; 08c18: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010039, 0x00550139    ; 08c1c: v_cndmask_b32_e64 v57, v57, 0, s21
    dd 0xcf452085, 0x00390083, 0x3b40393a    ; 08c24: v_dual_lshlrev_b32 v58, 5, v57 :: v_dual_bitop2_b32 v59, 3, v57 bitop3:0x40
    dd 0xbf870091    ; 08c30: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x367474ff, 0x7fffff80    ; 08c34: v_and_b32_e32 v58, 0x7fffff80, v58
    dd 0xd658003a, 0x04d6753b    ; 08c3c: v_or3_b32 v58, v59, v58, v53
    dd 0xbfa21361    ; 08c44: s_cbranch_scc1 4961
    dd 0xd501003b, 0x005a1b02    ; 08c48: v_cndmask_b32_e64 v59, v2, v13, s22
    dd 0xbf870112    ; 08c50: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd7600031, 0x0200133a    ; 08c54: v_readlane_b32 s49, v58, s9
    dd 0xd501003a, 0x002e193b    ; 08c5c: v_cndmask_b32_e64 v58, v59, v12, s11
    dd 0xbf870091    ; 08c64: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003a, 0x0032173a    ; 08c68: v_cndmask_b32_e64 v58, v58, v11, s12
    dd 0xd501003a, 0x0036153a    ; 08c70: v_cndmask_b32_e64 v58, v58, v10, s13
    dd 0xbf870091    ; 08c78: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003a, 0x003a133a    ; 08c7c: v_cndmask_b32_e64 v58, v58, v9, s14
    dd 0xd501003a, 0x003e113a    ; 08c84: v_cndmask_b32_e64 v58, v58, v8, s15
    dd 0xbf870091    ; 08c8c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003a, 0x00420f3a    ; 08c90: v_cndmask_b32_e64 v58, v58, v7, s16
    dd 0xd501003a, 0x00460d3a    ; 08c98: v_cndmask_b32_e64 v58, v58, v6, s17
    dd 0xbf870091    ; 08ca0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003a, 0x004a0b3a    ; 08ca4: v_cndmask_b32_e64 v58, v58, v5, s18
    dd 0xd501003a, 0x004e093a    ; 08cac: v_cndmask_b32_e64 v58, v58, v4, s19
    dd 0xbf870091    ; 08cb4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003a, 0x0052073a    ; 08cb8: v_cndmask_b32_e64 v58, v58, v3, s20
    dd 0xd501003a, 0x0056053a    ; 08cc0: v_cndmask_b32_e64 v58, v58, v2, s21
    dd 0xbf870001    ; 08cc8: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd760002e, 0x0200133a    ; 08ccc: v_readlane_b32 s46, v58, s9
    dd 0xbe8d007e    ; 08cd4: s_mov_b32 s13, exec_lo
    dd 0x7d940209    ; 08cd8: v_cmpx_eq_u32_e32 s9, v1
    dd 0xbfa50047    ; 08cdc: s_cbranch_execz 71
    dd 0x7c9a7287    ; 08ce0: v_cmp_ne_u32_e32 vcc_lo, 7, v57
    dd 0xd44d0002, 0x02027283    ; 08ce4: v_cmp_ne_u32_e64 s2, 3, v57
    dd 0xd44d0003, 0x02027284    ; 08cec: v_cmp_ne_u32_e64 s3, 4, v57
    dd 0xd44d0004, 0x02027285    ; 08cf4: v_cmp_ne_u32_e64 s4, 5, v57
    dd 0xd44d0005, 0x02027286    ; 08cfc: v_cmp_ne_u32_e64 s5, 6, v57
    dd 0xd44d0006, 0x02027280    ; 08d04: v_cmp_ne_u32_e64 s6, 0, v57
    dd 0xd44d0007, 0x02027281    ; 08d0c: v_cmp_ne_u32_e64 s7, 1, v57
    dd 0xd44d0008, 0x02027282    ; 08d14: v_cmp_ne_u32_e64 s8, 2, v57
    dd 0xd44d0009, 0x0202728b    ; 08d1c: v_cmp_ne_u32_e64 s9, 11, v57
    dd 0xd44d000a, 0x02027288    ; 08d24: v_cmp_ne_u32_e64 s10, 8, v57
    dd 0xd44d000b, 0x02027289    ; 08d2c: v_cmp_ne_u32_e64 s11, 9, v57
    dd 0xd44d000c, 0x0202728a    ; 08d34: v_cmp_ne_u32_e64 s12, 10, v57
    dd 0x024242ff, 0xff800000    ; 08d3c: v_cndmask_b32_e32 v33, 0xff800000, v33, vcc_lo
    dd 0xd501001b, 0x000a36ff, 0xff800000    ; 08d44: v_cndmask_b32_e64 v27, 0xff800000, v27, s2
    dd 0xd501001e, 0x000e3cff, 0xff800000    ; 08d50: v_cndmask_b32_e64 v30, 0xff800000, v30, s3
    dd 0xd501001f, 0x00123eff, 0xff800000    ; 08d5c: v_cndmask_b32_e64 v31, 0xff800000, v31, s4
    dd 0xd5010020, 0x001640ff, 0xff800000    ; 08d68: v_cndmask_b32_e64 v32, 0xff800000, v32, s5
    dd 0xd501001c, 0x001a38ff, 0xff800000    ; 08d74: v_cndmask_b32_e64 v28, 0xff800000, v28, s6
    dd 0xd501001d, 0x001e3aff, 0xff800000    ; 08d80: v_cndmask_b32_e64 v29, 0xff800000, v29, s7
    dd 0xd501001a, 0x002234ff, 0xff800000    ; 08d8c: v_cndmask_b32_e64 v26, 0xff800000, v26, s8
    dd 0xd5010025, 0x00264aff, 0xff800000    ; 08d98: v_cndmask_b32_e64 v37, 0xff800000, v37, s9
    dd 0xd5010022, 0x002a44ff, 0xff800000    ; 08da4: v_cndmask_b32_e64 v34, 0xff800000, v34, s10
    dd 0xd5010023, 0x002e46ff, 0xff800000    ; 08db0: v_cndmask_b32_e64 v35, 0xff800000, v35, s11
    dd 0xd5010024, 0x003248ff, 0xff800000    ; 08dbc: v_cndmask_b32_e64 v36, 0xff800000, v36, s12
    dd 0xd62a0037, 0x046a3b1c    ; 08dc8: v_max3_num_f32 v55, v28, v29, v26
    dd 0xd62a0039, 0x04823f1e    ; 08dd0: v_max3_num_f32 v57, v30, v31, v32
    dd 0xbf870113    ; 08dd8: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd62a003a, 0x04924722    ; 08ddc: v_max3_num_f32 v58, v34, v35, v36
    dd 0xd62a0037, 0x04e63737    ; 08de4: v_max3_num_f32 v55, v55, v27, v57
    dd 0xbf870091    ; 08dec: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd62a0037, 0x04ea4337    ; 08df0: v_max3_num_f32 v55, v55, v33, v58
    dd 0x2c6e4b37    ; 08df8: v_max_num_f32_e32 v55, v55, v37
    dd 0x8c7e0d7e    ; 08dfc: s_or_b32 exec_lo, exec_lo, s13
    dd 0xbf870001    ; 08e00: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7e7202fa, 0xff016137    ; 08e04: v_mov_b32_dpp v57, v55 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0x7c940245    ; 08e0c: v_cmp_eq_u32_e32 vcc_lo, s69, v1
    dd 0xd44d0002, 0x02027080    ; 08e10: v_cmp_ne_u32_e64 s2, 0, v56
    dd 0xd44d0003, 0x02027081    ; 08e18: v_cmp_ne_u32_e64 s3, 1, v56
    dd 0xd44d0004, 0x02027082    ; 08e20: v_cmp_ne_u32_e64 s4, 2, v56
    dd 0xd44d0005, 0x02027084    ; 08e28: v_cmp_ne_u32_e64 s5, 4, v56
    dd 0xd44d0006, 0x02027085    ; 08e30: v_cmp_ne_u32_e64 s6, 5, v56
    dd 0xd44d0007, 0x02027086    ; 08e38: v_cmp_ne_u32_e64 s7, 6, v56
    dd 0xd44d0008, 0x02027083    ; 08e40: v_cmp_ne_u32_e64 s8, 3, v56
    dd 0xd44d0009, 0x02027087    ; 08e48: v_cmp_ne_u32_e64 s9, 7, v56
    dd 0xd44d000a, 0x02027088    ; 08e50: v_cmp_ne_u32_e64 s10, 8, v56
    dd 0xd44d000b, 0x02027089    ; 08e58: v_cmp_ne_u32_e64 s11, 9, v56
    dd 0xd44d000c, 0x0202708a    ; 08e60: v_cmp_ne_u32_e64 s12, 10, v56
    dd 0xd44d000d, 0x0202708b    ; 08e68: v_cmp_ne_u32_e64 s13, 11, v56
    dd 0xd5010038, 0x000a58ff, 0xff800000    ; 08e70: v_cndmask_b32_e64 v56, 0xff800000, v44, s2
    dd 0xd501003a, 0x000e56ff, 0xff800000    ; 08e7c: v_cndmask_b32_e64 v58, 0xff800000, v43, s3
    dd 0xd501003b, 0x001254ff, 0xff800000    ; 08e88: v_cndmask_b32_e64 v59, 0xff800000, v42, s4
    dd 0xd501003c, 0x00164cff, 0xff800000    ; 08e94: v_cndmask_b32_e64 v60, 0xff800000, v38, s5
    dd 0xd501003d, 0x001a50ff, 0xff800000    ; 08ea0: v_cndmask_b32_e64 v61, 0xff800000, v40, s6
    dd 0xd501003e, 0x001e4eff, 0xff800000    ; 08eac: v_cndmask_b32_e64 v62, 0xff800000, v39, s7
    dd 0xd501003f, 0x002262ff, 0xff800000    ; 08eb8: v_cndmask_b32_e64 v63, 0xff800000, v49, s8
    dd 0xd5010040, 0x00265eff, 0xff800000    ; 08ec4: v_cndmask_b32_e64 v64, 0xff800000, v47, s9
    dd 0xd5010041, 0x002a60ff, 0xff800000    ; 08ed0: v_cndmask_b32_e64 v65, 0xff800000, v48, s10
    dd 0xd5010042, 0x002e52ff, 0xff800000    ; 08edc: v_cndmask_b32_e64 v66, 0xff800000, v41, s11
    dd 0xd5010043, 0x00325cff, 0xff800000    ; 08ee8: v_cndmask_b32_e64 v67, 0xff800000, v46, s12
    dd 0xd5010044, 0x00365aff, 0xff800000    ; 08ef4: v_cndmask_b32_e64 v68, 0xff800000, v45, s13
    dd 0x2c727337    ; 08f00: v_max_num_f32_e32 v57, v55, v57
    dd 0xcf24912f, 0x6a400131, 0x316a3f2f    ; 08f04: v_dual_cndmask_b32 v47, v47, v64, vcc_lo :: v_dual_cndmask_b32 v49, v49, v63, vcc_lo
    dd 0xcf249127, 0x6a3e0128, 0x286a3d3e    ; 08f10: v_dual_cndmask_b32 v62, v39, v62, vcc_lo :: v_dual_cndmask_b32 v40, v40, v61, vcc_lo
    dd 0xbf870003    ; 08f1c: s_delay_alu instid0(VALU_DEP_3)
    dd 0x7e4e02fa, 0xff016239    ; 08f20: v_mov_b32_dpp v39, v57 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0x02787926    ; 08f28: v_cndmask_b32_e32 v60, v38, v60, vcc_lo
    dd 0xca52772a, 0x2a2a752b    ; 08f2c: v_dual_cndmask_b32 v42, v42, v59 :: v_dual_cndmask_b32 v43, v43, v58
    dd 0x0258712c    ; 08f34: v_cndmask_b32_e32 v44, v44, v56, vcc_lo
    dd 0xca52892d, 0x2d2e872e    ; 08f38: v_dual_cndmask_b32 v45, v45, v68 :: v_dual_cndmask_b32 v46, v46, v67
    dd 0xca528529, 0x29308330    ; 08f40: v_dual_cndmask_b32 v41, v41, v66 :: v_dual_cndmask_b32 v48, v48, v65
    dd 0xbf870233    ; 08f48: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(VALU_DEP_4)
    dd 0xd62a0026, 0x04aa572c    ; 08f4c: v_max3_num_f32 v38, v44, v43, v42
    dd 0xd62a0038, 0x04fa513c    ; 08f54: v_max3_num_f32 v56, v60, v40, v62
    dd 0x2c4e4f39    ; 08f5c: v_max_num_f32_e32 v39, v57, v39
    dd 0xd62a0039, 0x04ba5330    ; 08f60: v_max3_num_f32 v57, v48, v41, v46
    dd 0xbf870193    ; 08f68: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd62a0026, 0x04e26326    ; 08f6c: v_max3_num_f32 v38, v38, v49, v56
    dd 0x7e7002fa, 0xff016427    ; 08f74: v_mov_b32_dpp v56, v39 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870092    ; 08f7c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd62a0026, 0x04e65f26    ; 08f80: v_max3_num_f32 v38, v38, v47, v57
    dd 0xca947127, 0x27385b26    ; 08f88: v_dual_max_num_f32 v39, v39, v56 :: v_dual_max_num_f32 v56, v38, v45
    dd 0xbf870111    ; 08f90: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x7e4c02fa, 0xff016827    ; 08f94: v_mov_b32_dpp v38, v39 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0x7e7202fa, 0xff016138    ; 08f9c: v_mov_b32_dpp v57, v56 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf8700c1    ; 08fa4: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_1)
    dd 0xca944d27, 0x26387338    ; 08fa8: v_dual_max_num_f32 v38, v39, v38 :: v_dual_max_num_f32 v57, v56, v57
    dd 0xbf880f9f    ; 08fb0: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x27002636    ; 08fb4: ds_bpermute_b32 v39, v54, v38
    dd 0x7e7402fa, 0xff016239    ; 08fbc: v_mov_b32_dpp v58, v57 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0x2c727539    ; 08fc4: v_max_num_f32_e32 v57, v57, v58
    dd 0xbf870091    ; 08fc8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x7e7402fa, 0xff016439    ; 08fcc: v_mov_b32_dpp v58, v57 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0x2c727539    ; 08fd4: v_max_num_f32_e32 v57, v57, v58
    dd 0xbf870091    ; 08fd8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x7e7402fa, 0xff016839    ; 08fdc: v_mov_b32_dpp v58, v57 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0x2c727539    ; 08fe4: v_max_num_f32_e32 v57, v57, v58
    dd 0xbf880f9f    ; 08fe8: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x3a003936    ; 08fec: ds_bpermute_b32 v58, v54, v57
    dd 0xbfc60000    ; 08ff4: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 08ff8: s_wait_alu depctr_vm_vsrc(0)
    dd 0x2c727539    ; 08ffc: v_max_num_f32_e32 v57, v57, v58
    dd 0xbf870001    ; 09000: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd4120003, 0x02027338    ; 09004: v_cmp_eq_f32_e64 s3, v56, v57
    dd 0xd4120002, 0x0202732d    ; 0900c: v_cmp_eq_f32_e64 s2, v45, v57
    dd 0x7c24732e    ; 09014: v_cmp_eq_f32_e32 vcc_lo, v46, v57
    dd 0xd4120016, 0x02027329    ; 09018: v_cmp_eq_f32_e64 s22, v41, v57
    dd 0xd4120014, 0x02027330    ; 09020: v_cmp_eq_f32_e64 s20, v48, v57
    dd 0xd4120013, 0x0202732f    ; 09028: v_cmp_eq_f32_e64 s19, v47, v57
    dd 0xd4120011, 0x0202733e    ; 09030: v_cmp_eq_f32_e64 s17, v62, v57
    dd 0xd4120010, 0x02027328    ; 09038: v_cmp_eq_f32_e64 s16, v40, v57
    dd 0xd412000f, 0x0202733c    ; 09040: v_cmp_eq_f32_e64 s15, v60, v57
    dd 0xd412000e, 0x02027331    ; 09048: v_cmp_eq_f32_e64 s14, v49, v57
    dd 0xd412000c, 0x0202732a    ; 09050: v_cmp_eq_f32_e64 s12, v42, v57
    dd 0xd412000b, 0x0202732b    ; 09058: v_cmp_eq_f32_e64 s11, v43, v57
    dd 0xd4120007, 0x0202732c    ; 09060: v_cmp_eq_f32_e64 s7, v44, v57
    dd 0xd5010028, 0x00091680    ; 09068: v_cndmask_b32_e64 v40, 0, 11, s2
    dd 0xbe850803    ; 09070: s_ctz_i32_b32 s5, s3
    dd 0xbf078003    ; 09074: s_cmp_lg_u32 s3, 0
    dd 0x98468005    ; 09078: s_cselect_b32 s70, s5, 0
    dd 0xbf8704a1    ; 0907c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xd5010028, 0x01a91528    ; 09080: v_cndmask_b32_e64 v40, v40, 10, vcc_lo
    dd 0x8104c103    ; 09088: s_add_co_i32 s4, s3, -1
    dd 0x8b040403    ; 0908c: s_and_b32 s4, s3, s4
    dd 0xbf870091    ; 09090: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010028, 0x00591328    ; 09094: v_cndmask_b32_e64 v40, v40, 9, s22
    dd 0xd5010028, 0x00511128    ; 0909c: v_cndmask_b32_e64 v40, v40, 8, s20
    dd 0xbf870091    ; 090a4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010028, 0x004d0f28    ; 090a8: v_cndmask_b32_e64 v40, v40, 7, s19
    dd 0xd5010028, 0x00450d28    ; 090b0: v_cndmask_b32_e64 v40, v40, 6, s17
    dd 0xbf870091    ; 090b8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010028, 0x00410b28    ; 090bc: v_cndmask_b32_e64 v40, v40, 5, s16
    dd 0xd5010028, 0x003d0928    ; 090c4: v_cndmask_b32_e64 v40, v40, 4, s15
    dd 0xbf870091    ; 090cc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010028, 0x00390728    ; 090d0: v_cndmask_b32_e64 v40, v40, 3, s14
    dd 0xd5010028, 0x00310528    ; 090d8: v_cndmask_b32_e64 v40, v40, 2, s12
    dd 0xbf870091    ; 090e0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010028, 0x002d0328    ; 090e4: v_cndmask_b32_e64 v40, v40, 1, s11
    dd 0xd5010028, 0x001d0128    ; 090ec: v_cndmask_b32_e64 v40, v40, 0, s7
    dd 0xbf870091    ; 090f4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf452085, 0x00280083, 0x28402829    ; 090f8: v_dual_lshlrev_b32 v41, 5, v40 :: v_dual_bitop2_b32 v40, 3, v40 bitop3:0x40
    dd 0x365252ff, 0x7fffff80    ; 09104: v_and_b32_e32 v41, 0x7fffff80, v41
    dd 0xbf870001    ; 0910c: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd6580028, 0x04d65328    ; 09110: v_or3_b32 v40, v40, v41, v53
    dd 0xbfa21251    ; 09118: s_cbranch_scc1 4689
    dd 0x2c4c4f26    ; 0911c: v_max_num_f32_e32 v38, v38, v39
    dd 0xd5010019, 0x000a330e    ; 09120: v_cndmask_b32_e64 v25, v14, v25, s2
    dd 0xbf870193    ; 09128: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd7600045, 0x02008d28    ; 0912c: v_readlane_b32 s69, v40, s70
    dd 0xd4120017, 0x02024d37    ; 09134: v_cmp_eq_f32_e64 s23, v55, v38
    dd 0xbf870003    ; 0913c: s_delay_alu instid0(VALU_DEP_3)
    dd 0x02303119    ; 09140: v_cndmask_b32_e32 v24, v25, v24, vcc_lo
    dd 0xd4120015, 0x02024d25    ; 09144: v_cmp_eq_f32_e64 s21, v37, v38
    dd 0xd4120012, 0x02024d24    ; 0914c: v_cmp_eq_f32_e64 s18, v36, v38
    dd 0xd412000d, 0x02024d23    ; 09154: v_cmp_eq_f32_e64 s13, v35, v38
    dd 0xd412000a, 0x02024d22    ; 0915c: v_cmp_eq_f32_e64 s10, v34, v38
    dd 0xd4120009, 0x02024d21    ; 09164: v_cmp_eq_f32_e64 s9, v33, v38
    dd 0xd4120008, 0x02024d20    ; 0916c: v_cmp_eq_f32_e64 s8, v32, v38
    dd 0x7c244d1f    ; 09174: v_cmp_eq_f32_e32 vcc_lo, v31, v38
    dd 0xd4120002, 0x02024d1e    ; 09178: v_cmp_eq_f32_e64 s2, v30, v38
    dd 0xd4120003, 0x02024d1b    ; 09180: v_cmp_eq_f32_e64 s3, v27, v38
    dd 0xd4120004, 0x02024d1a    ; 09188: v_cmp_eq_f32_e64 s4, v26, v38
    dd 0xd4120005, 0x02024d1d    ; 09190: v_cmp_eq_f32_e64 s5, v29, v38
    dd 0xd4120006, 0x02024d1c    ; 09198: v_cmp_eq_f32_e64 s6, v28, v38
    dd 0xd5010017, 0x005a2f18    ; 091a0: v_cndmask_b32_e64 v23, v24, v23, s22
    dd 0xd5010018, 0x00551680    ; 091a8: v_cndmask_b32_e64 v24, 0, 11, s21
    dd 0xbe960817    ; 091b0: s_ctz_i32_b32 s22, s23
    dd 0xbf078017    ; 091b4: s_cmp_lg_u32 s23, 0
    dd 0xbf870112    ; 091b8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010016, 0x00522d17    ; 091bc: v_cndmask_b32_e64 v22, v23, v22, s20
    dd 0xd5010017, 0x00491518    ; 091c4: v_cndmask_b32_e64 v23, v24, 10, s18
    dd 0x98148016    ; 091cc: s_cselect_b32 s20, s22, 0
    dd 0x8148c117    ; 091d0: s_add_co_i32 s72, s23, -1
    dd 0xbf870112    ; 091d4: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010015, 0x004e2b16    ; 091d8: v_cndmask_b32_e64 v21, v22, v21, s19
    dd 0xd5010016, 0x00351317    ; 091e0: v_cndmask_b32_e64 v22, v23, 9, s13
    dd 0x8b134817    ; 091e8: s_and_b32 s19, s23, s72
    dd 0xbf870112    ; 091ec: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010014, 0x00462915    ; 091f0: v_cndmask_b32_e64 v20, v21, v20, s17
    dd 0xd5010015, 0x00291116    ; 091f8: v_cndmask_b32_e64 v21, v22, 8, s10
    dd 0xbf870112    ; 09200: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010013, 0x00422714    ; 09204: v_cndmask_b32_e64 v19, v20, v19, s16
    dd 0xd5010014, 0x00250f15    ; 0920c: v_cndmask_b32_e64 v20, v21, 7, s9
    dd 0xbf870112    ; 09214: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010012, 0x003e2513    ; 09218: v_cndmask_b32_e64 v18, v19, v18, s15
    dd 0xd5010013, 0x00210d14    ; 09220: v_cndmask_b32_e64 v19, v20, 6, s8
    dd 0xbf870112    ; 09228: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010011, 0x003a2312    ; 0922c: v_cndmask_b32_e64 v17, v18, v17, s14
    dd 0xd5010012, 0x01a90b13    ; 09234: v_cndmask_b32_e64 v18, v19, 5, vcc_lo
    dd 0xbf870112    ; 0923c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010010, 0x00322111    ; 09240: v_cndmask_b32_e64 v16, v17, v16, s12
    dd 0xd5010011, 0x00090912    ; 09248: v_cndmask_b32_e64 v17, v18, 4, s2
    dd 0xbf870112    ; 09250: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd501000f, 0x002e1f10    ; 09254: v_cndmask_b32_e64 v15, v16, v15, s11
    dd 0xd5010010, 0x000d0711    ; 0925c: v_cndmask_b32_e64 v16, v17, 3, s3
    dd 0xbf870112    ; 09264: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd501000e, 0x001e1d0f    ; 09268: v_cndmask_b32_e64 v14, v15, v14, s7
    dd 0xd501000f, 0x00110510    ; 09270: v_cndmask_b32_e64 v15, v16, 2, s4
    dd 0xbf870112    ; 09278: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd7600013, 0x02008d0e    ; 0927c: v_readlane_b32 s19, v14, s70
    dd 0xd501000e, 0x0015030f    ; 09284: v_cndmask_b32_e64 v14, v15, 1, s5
    dd 0xbf870091    ; 0928c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501000e, 0x0019010e    ; 09290: v_cndmask_b32_e64 v14, v14, 0, s6
    dd 0xcf452085, 0x000e0083, 0x0e400e0f    ; 09298: v_dual_lshlrev_b32 v15, 5, v14 :: v_dual_bitop2_b32 v14, 3, v14 bitop3:0x40
    dd 0xbf870091    ; 092a4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x361e1eff, 0x7fffff80    ; 092a8: v_and_b32_e32 v15, 0x7fffff80, v15
    dd 0xd658000e, 0x04d61f0e    ; 092b0: v_or3_b32 v14, v14, v15, v53
    dd 0xbfa21210    ; 092b8: s_cbranch_scc1 4624
    dd 0xd44a000b, 0x02020280    ; 092bc: v_cmp_eq_u32_e64 s11, 0, v1
    dd 0xd44a000c, 0x02020281    ; 092c4: v_cmp_eq_u32_e64 s12, 1, v1
    dd 0xd44a000e, 0x02020282    ; 092cc: v_cmp_eq_u32_e64 s14, 2, v1
    dd 0xd44a000f, 0x02020283    ; 092d4: v_cmp_eq_u32_e64 s15, 3, v1
    dd 0xd44a0010, 0x02020284    ; 092dc: v_cmp_eq_u32_e64 s16, 4, v1
    dd 0xd44a0011, 0x02020285    ; 092e4: v_cmp_eq_u32_e64 s17, 5, v1
    dd 0xd501000d, 0x00561b02    ; 092ec: v_cndmask_b32_e64 v13, v2, v13, s21
    dd 0xd7600015, 0x0200290e    ; 092f4: v_readlane_b32 s21, v14, s20
    dd 0xd44c0007, 0x02020286    ; 092fc: v_cmp_gt_u32_e64 s7, 6, v1
    dd 0xd501000e, 0x002c3880    ; 09304: v_cndmask_b32_e64 v14, 0, s28, s11
    dd 0xd501000f, 0x002c3680    ; 0930c: v_cndmask_b32_e64 v15, 0, s27, s11
    dd 0xd5010010, 0x002c3a80    ; 09314: v_cndmask_b32_e64 v16, 0, s29, s11
    dd 0xd5010011, 0x002c3c80    ; 0931c: v_cndmask_b32_e64 v17, 0, s30, s11
    dd 0xd501000c, 0x004a190d    ; 09324: v_cndmask_b32_e64 v12, v13, v12, s18
    dd 0xd501000d, 0x0030450e    ; 0932c: v_cndmask_b32_e64 v13, v14, s34, s12
    dd 0xd501000e, 0x00303f0f    ; 09334: v_cndmask_b32_e64 v14, v15, s31, s12
    dd 0xd501000f, 0x00304710    ; 0933c: v_cndmask_b32_e64 v15, v16, s35, s12
    dd 0xd5010010, 0x00304911    ; 09344: v_cndmask_b32_e64 v16, v17, s36, s12
    dd 0xd501000b, 0x0036170c    ; 0934c: v_cndmask_b32_e64 v11, v12, v11, s13
    dd 0xd501000c, 0x00384f0d    ; 09354: v_cndmask_b32_e64 v12, v13, s39, s14
    dd 0xd501000d, 0x00384b0e    ; 0935c: v_cndmask_b32_e64 v13, v14, s37, s14
    dd 0xd501000e, 0x00384d0f    ; 09364: v_cndmask_b32_e64 v14, v15, s38, s14
    dd 0xd501000f, 0x00385110    ; 0936c: v_cndmask_b32_e64 v15, v16, s40, s14
    dd 0xd501000a, 0x002a150b    ; 09374: v_cndmask_b32_e64 v10, v11, v10, s10
    dd 0xd501000b, 0x003c590c    ; 0937c: v_cndmask_b32_e64 v11, v12, s44, s15
    dd 0xd501000c, 0x003c530d    ; 09384: v_cndmask_b32_e64 v12, v13, s41, s15
    dd 0xd501000d, 0x003c570e    ; 0938c: v_cndmask_b32_e64 v13, v14, s43, s15
    dd 0xd501000e, 0x003c5b0f    ; 09394: v_cndmask_b32_e64 v14, v15, s45, s15
    dd 0xd5010009, 0x0026130a    ; 0939c: v_cndmask_b32_e64 v9, v10, v9, s9
    dd 0xd501000a, 0x0040610b    ; 093a4: v_cndmask_b32_e64 v10, v11, s48, s16
    dd 0xd501000c, 0x00405d0c    ; 093ac: v_cndmask_b32_e64 v12, v12, s46, s16
    dd 0xd501000d, 0x00405f0d    ; 093b4: v_cndmask_b32_e64 v13, v13, s47, s16
    dd 0xd501000e, 0x0040630e    ; 093bc: v_cndmask_b32_e64 v14, v14, s49, s16
    dd 0xd5010009, 0x00221109    ; 093c4: v_cndmask_b32_e64 v9, v9, v8, s8
    dd 0xd501000b, 0x0044270a    ; 093cc: v_cndmask_b32_e64 v11, v10, s19, s17
    dd 0xaa888642    ; 093d4: s_mul_u64 s[8:9], s[66:67], 6
    dd 0xd501000a, 0x00448b0d    ; 093d8: v_cndmask_b32_e64 v10, v13, s69, s17
    dd 0xd5010008, 0x00442b0e    ; 093e0: v_cndmask_b32_e64 v8, v14, s21, s17
    dd 0x020e0f09    ; 093e8: v_cndmask_b32_e32 v7, v9, v7, vcc_lo
    dd 0xbf870091    ; 093ec: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010006, 0x000a0d07    ; 093f0: v_cndmask_b32_e64 v6, v7, v6, s2
    dd 0xd5010005, 0x000e0b06    ; 093f8: v_cndmask_b32_e64 v5, v6, v5, s3
    dd 0xbf870091    ; 09400: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010004, 0x00120905    ; 09404: v_cndmask_b32_e64 v4, v5, v4, s4
    dd 0xd5010003, 0x00160704    ; 0940c: v_cndmask_b32_e64 v3, v4, v3, s5
    dd 0xbf870091    ; 09414: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010002, 0x001a0503    ; 09418: v_cndmask_b32_e64 v2, v3, v2, s6
    dd 0xd7600002, 0x02002902    ; 09420: v_readlane_b32 s2, v2, s20
    dd 0xbf870001    ; 09428: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd5010009, 0x0044050c    ; 0942c: v_cndmask_b32_e64 v9, v12, s2, s17
    dd 0xbe832007    ; 09434: s_and_saveexec_b32 s3, s7
    dd 0xbfa5005a    ; 09438: s_cbranch_execz 90
    dd 0xd60b0002, 0x04050d33    ; 0943c: v_mad_u32_u24 v2, v51, 6, v1
    dd 0x7e060280    ; 09444: v_mov_b32_e32 v3, 0
    dd 0xa004801c    ; 09448: s_add_f32 s4, s28, 0
    dd 0x8b057e21    ; 0944c: s_and_b32 s5, s33, exec_lo
    dd 0xbf870112    ; 09450: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x30180482    ; 09454: v_lshlrev_b32_e32 v12, 2, v2
    dd 0x50080408    ; 09458: v_add_nc_u64_e32 v[4:5], s[8:9], v[2:3]
    dd 0xa0042204    ; 0945c: s_add_f32 s4, s4, s34
    dd 0xbf881f9f    ; 09460: s_wait_alu depctr_va_vdst(1)
    dd 0xd8347400, 0x00000a0c    ; 09464: ds_store_b32 v12, v10 offset:29696
    dd 0xa0042704    ; 0946c: s_add_f32 s4, s4, s39
    dd 0x3e080882    ; 09470: v_lshlrev_b64_e32 v[4:5], 2, v[4:5]
    dd 0xbf87009a    ; 09474: s_delay_alu instid0(SALU_CYCLE_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xa0042c04    ; 09478: s_add_f32 s4, s4, s44
    dd 0x500c0836    ; 0947c: v_add_nc_u64_e32 v[6:7], s[54:55], v[4:5]
    dd 0x50080838    ; 09480: v_add_nc_u64_e32 v[4:5], s[56:57], v[4:5]
    dd 0xbf870599    ; 09484: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_3)
    dd 0xa0043004    ; 09488: s_add_f32 s4, s4, s48
    dd 0xa0041304    ; 0948c: s_add_f32 s4, s4, s19
    dd 0xbf87059b    ; 09490: s_delay_alu instid0(SALU_CYCLE_3) | instskip(NEXT) | instid1(SALU_CYCLE_3)
    dd 0xa004ff04, 0x1e3ce508    ; 09494: s_add_f32 s4, s4, 0x1e3ce508
    dd 0xd6fc7c03, 0x042c0804    ; 0949c: v_div_scale_f32 v3, null, s4, s4, v11
    dd 0xd6fc6a0d, 0x042c090b    ; 094a4: v_div_scale_f32 v13, vcc_lo, v11, s4, v11
    dd 0xbf8702a2    ; 094ac: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(TRANS32_DEP_1)
    dd 0x7e1c5503    ; 094b0: v_rcp_f32_e32 v14, v3
    dd 0x7e000000    ; 094b4: v_nop
    dd 0xd613000f, 0x23ca1d03    ; 094b8: v_fma_f32 v15, -v3, v14, 1.0
    dd 0xbf870091    ; 094c0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x561c1d0f    ; 094c4: v_fmac_f32_e32 v14, v15, v14
    dd 0x101e1d0d    ; 094c8: v_mul_f32_e32 v15, v13, v14
    dd 0xbf870091    ; 094cc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6130010, 0x24361f03    ; 094d0: v_fma_f32 v16, -v3, v15, v13
    dd 0x561e1d10    ; 094d8: v_fmac_f32_e32 v15, v16, v14
    dd 0xbf870091    ; 094dc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6130003, 0x24361f03    ; 094e0: v_fma_f32 v3, -v3, v15, v13
    dd 0xd6370003, 0x043e1d03    ; 094e8: v_div_fmas_f32 v3, v3, v14, v15
    dd 0xbf870091    ; 094f0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6270003, 0x042c0903    ; 094f4: v_div_fixup_f32 v3, v3, s4, v11
    dd 0x10060647    ; 094fc: v_mul_f32_e32 v3, s71, v3
    dd 0xbfa10014    ; 09500: s_cbranch_scc0 20
    dd 0xbf880f9f    ; 09504: s_wait_alu depctr_va_vdst(0)
    dd 0xee06807c, 0x05000000, 0x00000006    ; 09508: global_store_b32 v[6:7], v10, off
    dd 0xee06807c, 0x01800000, 0x00000004    ; 09514: global_store_b32 v[4:5], v3, off
    dd 0xbfc50000    ; 09520: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 09524: s_wait_alu depctr_vm_vsrc(0)
    dd 0x380818ff, 0x00011c00    ; 09528: v_or_b32_e32 v4, 0x11c00, v12
    dd 0x4a0a18ff, 0x00011d80    ; 09530: v_add_nc_u32_e32 v5, 0x11d80, v12
    dd 0xbf881f9f    ; 09538: s_wait_alu depctr_va_vdst(1)
    dd 0xd8340000, 0x00000a04    ; 0953c: ds_store_b32 v4, v10
    dd 0xbf880f9f    ; 09544: s_wait_alu depctr_va_vdst(0)
    dd 0xd8340000, 0x00000305    ; 09548: ds_store_b32 v5, v3
    dd 0xbfa00008    ; 09550: s_branch 8
    dd 0xbf880f9f    ; 09554: s_wait_alu depctr_va_vdst(0)
    dd 0xee06807c, 0x05080000, 0x00000006    ; 09558: global_store_b32 v[6:7], v10, off scope:SCOPE_DEV
    dd 0xbfc50000    ; 09564: s_wait_xcnt 0x0
    dd 0xee06807c, 0x01880000, 0x00000004    ; 09568: global_store_b32 v[4:5], v3, off scope:SCOPE_DEV
    dd 0xbfc50000    ; 09574: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 09578: s_wait_alu depctr_vm_vsrc(0)
    dd 0x32060483    ; 0957c: v_lshrrev_b32_e32 v3, 3, v2
    dd 0xd5180002, 0x02010302    ; 09580: v_lshlrev_b32_e64 v2, v2, 1
    dd 0xbf870092    ; 09588: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x3606068c    ; 0958c: v_and_b32_e32 v3, 12, v3
    dd 0xd6350003, 0x040d190a    ; 09590: v_mad_u32 v3, v10, 12, v3
    dd 0xbf880f9f    ; 09598: s_wait_alu depctr_va_vdst(0)
    dd 0xd8286200, 0x00000203    ; 0959c: ds_or_b32 v3, v2 offset:25088
    dd 0x8c7e037e    ; 095a4: s_or_b32 exec_lo, exec_lo, s3
    dd 0x8b040107    ; 095a8: s_and_b32 s4, s7, s1
    dd 0xbe810018    ; 095ac: s_mov_b32 s1, s24
    dd 0xbe832004    ; 095b0: s_and_saveexec_b32 s3, s4
    dd 0xbfa50052    ; 095b4: s_cbranch_execz 82
    dd 0xbf88ff83    ; 095b8: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd60b0002, 0x04050d34    ; 095bc: v_mad_u32_u24 v2, v52, 6, v1
    dd 0x7e060280    ; 095c4: v_mov_b32_e32 v3, 0
    dd 0xa004801b    ; 095c8: s_add_f32 s4, s27, 0
    dd 0x8b01217e    ; 095cc: s_and_b32 s1, exec_lo, s33
    dd 0xbf870112    ; 095d0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x30140482    ; 095d4: v_lshlrev_b32_e32 v10, 2, v2
    dd 0x50080408    ; 095d8: v_add_nc_u64_e32 v[4:5], s[8:9], v[2:3]
    dd 0xa0041f04    ; 095dc: s_add_f32 s4, s4, s31
    dd 0xbf881f9f    ; 095e0: s_wait_alu depctr_va_vdst(1)
    dd 0xd8347400, 0x0000080a    ; 095e4: ds_store_b32 v10, v8 offset:29696
    dd 0xa0042504    ; 095ec: s_add_f32 s4, s4, s37
    dd 0x3e080882    ; 095f0: v_lshlrev_b64_e32 v[4:5], 2, v[4:5]
    dd 0xbf87009a    ; 095f4: s_delay_alu instid0(SALU_CYCLE_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xa0042904    ; 095f8: s_add_f32 s4, s4, s41
    dd 0x500c0836    ; 095fc: v_add_nc_u64_e32 v[6:7], s[54:55], v[4:5]
    dd 0x50080838    ; 09600: v_add_nc_u64_e32 v[4:5], s[56:57], v[4:5]
    dd 0xbf870599    ; 09604: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_3)
    dd 0xa0042e04    ; 09608: s_add_f32 s4, s4, s46
    dd 0xa0020204    ; 0960c: s_add_f32 s2, s4, s2
    dd 0xbf87059b    ; 09610: s_delay_alu instid0(SALU_CYCLE_3) | instskip(NEXT) | instid1(SALU_CYCLE_3)
    dd 0xa002ff02, 0x1e3ce508    ; 09614: s_add_f32 s2, s2, 0x1e3ce508
    dd 0xd6fc7c03, 0x04240402    ; 0961c: v_div_scale_f32 v3, null, s2, s2, v9
    dd 0xd6fc6a0b, 0x04240509    ; 09624: v_div_scale_f32 v11, vcc_lo, v9, s2, v9
    dd 0xbf8702a2    ; 0962c: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(TRANS32_DEP_1)
    dd 0x7e185503    ; 09630: v_rcp_f32_e32 v12, v3
    dd 0x7e000000    ; 09634: v_nop
    dd 0xd613000d, 0x23ca1903    ; 09638: v_fma_f32 v13, -v3, v12, 1.0
    dd 0xbf870091    ; 09640: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x5618190d    ; 09644: v_fmac_f32_e32 v12, v13, v12
    dd 0x101a190b    ; 09648: v_mul_f32_e32 v13, v11, v12
    dd 0xbf870091    ; 0964c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd613000e, 0x242e1b03    ; 09650: v_fma_f32 v14, -v3, v13, v11
    dd 0x561a190e    ; 09658: v_fmac_f32_e32 v13, v14, v12
    dd 0xbf870091    ; 0965c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6130003, 0x242e1b03    ; 09660: v_fma_f32 v3, -v3, v13, v11
    dd 0xd6370003, 0x04361903    ; 09668: v_div_fmas_f32 v3, v3, v12, v13
    dd 0xbf870091    ; 09670: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6270003, 0x04240503    ; 09674: v_div_fixup_f32 v3, v3, s2, v9
    dd 0x10060647    ; 0967c: v_mul_f32_e32 v3, s71, v3
    dd 0xbeea0001    ; 09680: s_mov_b32 vcc_lo, s1
    dd 0xbfa30015    ; 09684: s_cbranch_vccz 21
    dd 0xbf880f9f    ; 09688: s_wait_alu depctr_va_vdst(0)
    dd 0xee06807c, 0x04000000, 0x00000006    ; 0968c: global_store_b32 v[6:7], v8, off
    dd 0xee06807c, 0x01800000, 0x00000004    ; 09698: global_store_b32 v[4:5], v3, off
    dd 0xbfc50000    ; 096a4: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 096a8: s_wait_alu depctr_vm_vsrc(0)
    dd 0x380814ff, 0x00011c00    ; 096ac: v_or_b32_e32 v4, 0x11c00, v10
    dd 0x4a0a14ff, 0x00011d80    ; 096b4: v_add_nc_u32_e32 v5, 0x11d80, v10
    dd 0x8c017e18    ; 096bc: s_or_b32 s1, s24, exec_lo
    dd 0xbf881f9f    ; 096c0: s_wait_alu depctr_va_vdst(1)
    dd 0xd8340000, 0x00000804    ; 096c4: ds_store_b32 v4, v8
    dd 0xbf880f9f    ; 096cc: s_wait_alu depctr_va_vdst(0)
    dd 0xd8340000, 0x00000305    ; 096d0: ds_store_b32 v5, v3
    dd 0xbfa00009    ; 096d8: s_branch 9
    dd 0xbf880f9f    ; 096dc: s_wait_alu depctr_va_vdst(0)
    dd 0xee06807c, 0x04080000, 0x00000006    ; 096e0: global_store_b32 v[6:7], v8, off scope:SCOPE_DEV
    dd 0xbfc50000    ; 096ec: s_wait_xcnt 0x0
    dd 0xee06807c, 0x01880000, 0x00000004    ; 096f0: global_store_b32 v[4:5], v3, off scope:SCOPE_DEV
    dd 0x8c017e18    ; 096fc: s_or_b32 s1, s24, exec_lo
    dd 0xbfc50000    ; 09700: s_wait_xcnt 0x0
    dd 0x8c7e037e    ; 09704: s_or_b32 exec_lo, exec_lo, s3
    dd 0xbf8704a9    ; 09708: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x91027e18    ; 0970c: s_and_not1_b32 s2, s24, exec_lo
    dd 0x8b017e01    ; 09710: s_and_b32 s1, s1, exec_lo
    dd 0x8c180102    ; 09714: s_or_b32 s24, s2, s1
    dd 0x8c7e197e    ; 09718: s_or_b32 exec_lo, exec_lo, s25
    dd 0xbe812018    ; 0971c: s_and_saveexec_b32 s1, s24
    dd 0xbfa5000c    ; 09720: s_cbranch_execz 12
    dd 0xbf88ff83    ; 09724: s_wait_alu depctr_vm_vsrc(0)
    dd 0x32060483    ; 09728: v_lshrrev_b32_e32 v3, 3, v2
    dd 0xd5180002, 0x02010302    ; 0972c: v_lshlrev_b32_e64 v2, v2, 1
    dd 0xbf870092    ; 09734: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x360606ff, 0x1ffffffc    ; 09738: v_and_b32_e32 v3, 0x1ffffffc, v3
    dd 0xd6350003, 0x040d1908    ; 09740: v_mad_u32 v3, v8, 12, v3
    dd 0xbf880f9f    ; 09748: s_wait_alu depctr_va_vdst(0)
    dd 0xd8286200, 0x00000203    ; 0974c: ds_or_b32 v3, v2 offset:25088
    dd 0x8c7e017e    ; 09754: s_or_b32 exec_lo, exec_lo, s1
    dd 0xbfc60000    ; 09758: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 0975c: s_barrier_signal -1
    dd 0x8502823d    ; 09760: s_lshr_b32 s2, s61, 2
    dd 0x96043c3d    ; 09764: s_mul_i32 s4, s61, s60
    dd 0xbf94ffff    ; 09768: s_barrier_wait 0xffff
    dd 0xbe81007e    ; 0976c: s_mov_b32 s1, exec_lo
    dd 0x7d980002    ; 09770: v_cmpx_gt_u32_e32 s2, v0
    dd 0xbfa50047    ; 09774: s_cbranch_execz 71
    dd 0xbf88ff83    ; 09778: s_wait_alu depctr_vm_vsrc(0)
    dd 0x161400b0    ; 0977c: v_mul_u32_u24_e32 v10, 48, v0
    dd 0xbe850080    ; 09780: s_mov_b32 s5, 0
    dd 0x86459f44    ; 09784: s_ashr_i32 s69, s68, 31
    dd 0x84868204    ; 09788: s_lshl_b64 s[6:7], s[4:5], 2
    dd 0xbe830005    ; 0978c: s_mov_b32 s3, s5
    dd 0xa9860632    ; 09790: s_add_nc_u64 s[6:7], s[50:51], s[6:7]
    dd 0xbf880f9f    ; 09794: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc6200, 0x0200000a    ; 09798: ds_load_b128 v[2:5], v10 offset:25088
    dd 0xdbfc6210, 0x0600000a    ; 097a0: ds_load_b128 v[6:9], v10 offset:25104
    dd 0xbf88ff83    ; 097a8: s_wait_alu depctr_vm_vsrc(0)
    dd 0xdbfc6220, 0x0a00000a    ; 097ac: ds_load_b128 v[10:13], v10 offset:25120
    dd 0xaa820244    ; 097b4: s_mul_u64 s[2:3], s[68:69], s[2:3]
    dd 0xbf870499    ; 097b8: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x84828202    ; 097bc: s_lshl_b64 s[2:3], s[2:3], 2
    dd 0xa9820206    ; 097c0: s_add_nc_u64 s[2:3], s[6:7], s[2:3]
    dd 0xbfc60002    ; 097c4: s_wait_dscnt 0x2
    dd 0xd71e0005, 0x02010105    ; 097c8: v_bcnt_u32_b32 v5, v5, 0
    dd 0xbfc60001    ; 097d0: s_wait_dscnt 0x1
    dd 0xd71e0008, 0x02010108    ; 097d4: v_bcnt_u32_b32 v8, v8, 0
    dd 0xbfc60000    ; 097dc: s_wait_dscnt 0x0
    dd 0xd71e000b, 0x0201010b    ; 097e0: v_bcnt_u32_b32 v11, v11, 0
    dd 0xd71e0002, 0x02010102    ; 097e8: v_bcnt_u32_b32 v2, v2, 0
    dd 0xd71e000c, 0x0201010c    ; 097f0: v_bcnt_u32_b32 v12, v12, 0
    dd 0xd71e0009, 0x02010109    ; 097f8: v_bcnt_u32_b32 v9, v9, 0
    dd 0xd71e0006, 0x02010106    ; 09800: v_bcnt_u32_b32 v6, v6, 0
    dd 0xd71e0003, 0x02010103    ; 09808: v_bcnt_u32_b32 v3, v3, 0
    dd 0xd71e000d, 0x0201010d    ; 09810: v_bcnt_u32_b32 v13, v13, 0
    dd 0xbf88ff83    ; 09818: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd71e000a, 0x0201010a    ; 0981c: v_bcnt_u32_b32 v10, v10, 0
    dd 0xd71e0007, 0x02010107    ; 09824: v_bcnt_u32_b32 v7, v7, 0
    dd 0xd71e0004, 0x02010104    ; 0982c: v_bcnt_u32_b32 v4, v4, 0
    dd 0xd655000b, 0x0436170c    ; 09834: v_add3_u32 v11, v12, v11, v13
    dd 0xbf870214    ; 0983c: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd6550008, 0x042a1109    ; 09840: v_add3_u32 v8, v9, v8, v10
    dd 0xd6550005, 0x041e0b06    ; 09848: v_add3_u32 v5, v6, v5, v7
    dd 0xbf870214    ; 09850: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd6550003, 0x04120503    ; 09854: v_add3_u32 v3, v3, v2, v4
    dd 0xd7380002, 0x02021688    ; 0985c: v_lshlrev_b16 v2.l, 8, v11.l
    dd 0xbf870113    ; 09864: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd7384002, 0x02020a88    ; 09868: v_lshlrev_b16 v2.h, 8, v5.l op_sel:[0,0,1]
    dd 0xd7634003, 0x02020508    ; 09870: v_or_b16 v3.h, v8.l, v2.l op_sel:[0,0,1]
    dd 0xbf870002    ; 09878: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd7631003, 0x02020503    ; 0987c: v_or_b16 v3.l, v3.l, v2.h op_sel:[0,1,0]
    dd 0xbf880f9f    ; 09884: s_wait_alu depctr_va_vdst(0)
    dd 0xee068002, 0x01890000, 0x00000000    ; 09888: global_store_b32 v0, v3, s[2:3] scale_offset scope:SCOPE_DEV
    dd 0xbfc50000    ; 09894: s_wait_xcnt 0x0
    dd 0x8c7e017e    ; 09898: s_or_b32 exec_lo, exec_lo, s1
    dd 0x964b3e4b    ; 0989c: s_mul_i32 s75, s75, s62
    dd 0xbf870009    ; 098a0: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xd4430001, 0x0202004b    ; 098a4: v_cmp_le_i32_e64 s1, s75, v0
    dd 0xbe82007e    ; 098ac: s_mov_b32 s2, exec_lo
    dd 0x7d88004b    ; 098b0: v_cmpx_gt_i32_e32 s75, v0
    dd 0xbfa50077    ; 098b4: s_cbranch_execz 119
    dd 0xbf88ff83    ; 098b8: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf448082, 0x00000080, 0x04000002    ; 098bc: v_dual_lshlrev_b32 v2, 2, v0 :: v_dual_mov_b32 v4, 0
    dd 0xbf880f9f    ; 098c8: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d87400, 0x03000002    ; 098cc: ds_load_b32 v3, v2 offset:29696
    dd 0xbe83007e    ; 098d4: s_mov_b32 s3, exec_lo
    dd 0x7d9a6680    ; 098d8: v_cmpx_ne_u32_e32 0, v51
    dd 0xbfa50044    ; 098dc: s_cbranch_execz 68
    dd 0xca100080, 0x04040080    ; 098e0: v_dual_mov_b32 v4, 0 :: v_dual_mov_b32 v5, 0
    dd 0xbe8600c1    ; 098e8: s_mov_b32 s6, -1
    dd 0xbe85007e    ; 098ec: s_mov_b32 s5, exec_lo
    dd 0x7d9a6681    ; 098f0: v_cmpx_ne_u32_e32 1, v51
    dd 0xbfa50022    ; 098f4: s_cbranch_execz 34
    dd 0xbfc60000    ; 098f8: s_wait_dscnt 0x0
    dd 0xd72c0006, 0x02011903    ; 098fc: v_mul_lo_u32 v6, v3, 12
    dd 0xcf212080, 0x00000086, 0x05403304    ; 09904: v_dual_mov_b32 v4, 0 :: v_dual_bitop2_b32 v5, 6, v51 bitop3:0x40
    dd 0x7e0e0280    ; 09910: v_mov_b32_e32 v7, 0
    dd 0xbe860080    ; 09914: s_mov_b32 s6, 0
    dd 0xbf870002    ; 09918: s_delay_alu instid0(VALU_DEP_2)
    dd 0x7e100305    ; 0991c: v_mov_b32_e32 v8, v5
    dd 0xbf88ff83    ; 09920: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870114    ; 09924: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x4a120cff, 0x00006200    ; 09928: v_add_nc_u32_e32 v9, 0x6200, v6
    dd 0xcf410088, 0x000600c2, 0x08000806    ; 09930: v_dual_add_nc_u32 v6, 8, v6 :: v_dual_add_nc_u32 v8, -2, v8
    dd 0xbf881f9f    ; 0993c: s_wait_alu depctr_va_vdst(1)
    dd 0xd8dc0100, 0x0a000009    ; 09940: ds_load_2addr_b32 v[10:11], v9 offset1:1
    dd 0x7c941080    ; 09948: v_cmp_eq_u32_e32 vcc_lo, 0, v8
    dd 0x8c06066a    ; 0994c: s_or_b32 s6, vcc_lo, s6
    dd 0xbfc60000    ; 09950: s_wait_dscnt 0x0
    dd 0xd71e0007, 0x02020f0b    ; 09954: v_bcnt_u32_b32 v7, v11, v7
    dd 0xd71e0004, 0x0202090a    ; 0995c: v_bcnt_u32_b32 v4, v10, v4
    dd 0x917e067e    ; 09964: s_and_not1_b32 exec_lo, exec_lo, s6
    dd 0xbfa6ffed    ; 09968: s_cbranch_execnz 65517
    dd 0x8c7e067e    ; 0996c: s_or_b32 exec_lo, exec_lo, s6
    dd 0xbf870001    ; 09970: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4a080f04    ; 09974: v_add_nc_u32_e32 v4, v4, v7
    dd 0x7c9a0b33    ; 09978: v_cmp_ne_u32_e32 vcc_lo, v51, v5
    dd 0x92067e6a    ; 0997c: s_or_not1_b32 s6, vcc_lo, exec_lo
    dd 0x8c7e057e    ; 09980: s_or_b32 exec_lo, exec_lo, s5
    dd 0xbe852006    ; 09984: s_and_saveexec_b32 s5, s6
    dd 0xbfa50017    ; 09988: s_cbranch_execz 23
    dd 0xcf454082, 0x00050133, 0x05000506    ; 0998c: v_dual_lshlrev_b32 v6, 2, v5 :: v_dual_sub_nc_u32 v5, v51, v5
    dd 0xbe860080    ; 09998: s_mov_b32 s6, 0
    dd 0xbfc60000    ; 0999c: s_wait_dscnt 0x0
    dd 0xbf870001    ; 099a0: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd6350006, 0x04191903    ; 099a4: v_mad_u32 v6, v3, 12, v6
    dd 0xbf870002    ; 099ac: s_delay_alu instid0(VALU_DEP_2)
    dd 0x4a0a0ac1    ; 099b0: v_add_nc_u32_e32 v5, -1, v5
    dd 0xbf881f9f    ; 099b4: s_wait_alu depctr_va_vdst(1)
    dd 0xd8d86200, 0x07000006    ; 099b8: ds_load_b32 v7, v6 offset:25088
    dd 0xbf88ff83    ; 099c0: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a0c0c84    ; 099c4: v_add_nc_u32_e32 v6, 4, v6
    dd 0x7c940a80    ; 099c8: v_cmp_eq_u32_e32 vcc_lo, 0, v5
    dd 0x8c06066a    ; 099cc: s_or_b32 s6, vcc_lo, s6
    dd 0xbfc60000    ; 099d0: s_wait_dscnt 0x0
    dd 0xd71e0004, 0x02020907    ; 099d4: v_bcnt_u32_b32 v4, v7, v4
    dd 0x917e067e    ; 099dc: s_and_not1_b32 exec_lo, exec_lo, s6
    dd 0xbfa6fff2    ; 099e0: s_cbranch_execnz 65522
    dd 0x8c7e067e    ; 099e4: s_or_b32 exec_lo, exec_lo, s6
    dd 0xbf870009    ; 099e8: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8c7e057e    ; 099ec: s_or_b32 exec_lo, exec_lo, s5
    dd 0xbf8700c9    ; 099f0: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_3) | instid1(VALU_DEP_1)
    dd 0x8c7e037e    ; 099f4: s_or_b32 exec_lo, exec_lo, s3
    dd 0x300a6682    ; 099f8: v_lshlrev_b32_e32 v5, 2, v51
    dd 0x8b6a217e    ; 099fc: s_and_b32 vcc_lo, exec_lo, s33
    dd 0xbfc60000    ; 09a00: s_wait_dscnt 0x0
    dd 0xd6350003, 0x04151903    ; 09a04: v_mad_u32 v3, v3, 12, v5
    dd 0xbf880f9f    ; 09a0c: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d86200, 0x03000003    ; 09a10: ds_load_b32 v3, v3 offset:25088
    dd 0xbfc60000    ; 09a18: s_wait_dscnt 0x0
    dd 0xd6100001, 0x04050103    ; 09a1c: v_bfe_u32 v1, v3, 0, v1
    dd 0xbf870001    ; 09a24: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd71e0001, 0x02020901    ; 09a28: v_bcnt_u32_b32 v1, v1, v4
    dd 0xbfa30007    ; 09a30: s_cbranch_vccz 7
    dd 0xbf88ff87    ; 09a34: s_wait_alu depctr_vm_vsrc(1)
    dd 0x4a0404ff, 0x00011f00    ; 09a38: v_add_nc_u32_e32 v2, 0x11f00, v2
    dd 0xbf880f9f    ; 09a40: s_wait_alu depctr_va_vdst(0)
    dd 0xd8340000, 0x00000102    ; 09a44: ds_store_b32 v2, v1
    dd 0xbfa00011    ; 09a4c: s_branch 17
    dd 0xbe850080    ; 09a50: s_mov_b32 s5, 0
    dd 0x96063d4a    ; 09a54: s_mul_i32 s6, s74, s61
    dd 0x84888204    ; 09a58: s_lshl_b64 s[8:9], s[4:5], 2
    dd 0xbe8a003e    ; 09a5c: s_mov_b32 s10, s62
    dd 0xa9880832    ; 09a60: s_add_nc_u64 s[8:9], s[50:51], s[8:9]
    dd 0xbe870005    ; 09a64: s_mov_b32 s7, s5
    dd 0xbe8b0005    ; 09a68: s_mov_b32 s11, s5
    dd 0x84868206    ; 09a6c: s_lshl_b64 s[6:7], s[6:7], 2
    dd 0xaa8a0a42    ; 09a70: s_mul_u64 s[10:11], s[66:67], s[10:11]
    dd 0xa9860608    ; 09a74: s_add_nc_u64 s[6:7], s[8:9], s[6:7]
    dd 0x8488820a    ; 09a78: s_lshl_b64 s[8:9], s[10:11], 2
    dd 0xbf870009    ; 09a7c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xa9860806    ; 09a80: s_add_nc_u64 s[6:7], s[6:7], s[8:9]
    dd 0xbf880f9f    ; 09a84: s_wait_alu depctr_va_vdst(0)
    dd 0xee068006, 0x00890000, 0x00000000    ; 09a88: global_store_b32 v0, v1, s[6:7] scale_offset scope:SCOPE_DEV
    dd 0xbfc50000    ; 09a94: s_wait_xcnt 0x0
    dd 0x8c7e027e    ; 09a98: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbfc10000    ; 09a9c: s_wait_storecnt 0x0
    dd 0xbe804ec1    ; 09aa0: s_barrier_signal -1
    dd 0x8b027e21    ; 09aa4: s_and_b32 s2, s33, exec_lo
    dd 0xbf94ffff    ; 09aa8: s_barrier_wait 0xffff
    dd 0xbfa10787    ; 09aac: s_cbranch_scc0 1927
    dd 0xbf08903c    ; 09ab0: s_cmp_gt_u32 s60, 16
    dd 0x980280c1    ; 09ab4: s_cselect_b32 s2, -1, 0
    dd 0xbf870499    ; 09ab8: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8b030200    ; 09abc: s_and_b32 s3, s0, s2
    dd 0xbe822003    ; 09ac0: s_and_saveexec_b32 s2, s3
    dd 0xbfa5001f    ; 09ac4: s_cbranch_execz 31
    dd 0xbf88ff83    ; 09ac8: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e020280    ; 09acc: v_mov_b32_e32 v1, 0
    dd 0x8703c14a    ; 09ad0: s_lshl1_add_u32 s3, s74, -1
    dd 0x8105c14a    ; 09ad4: s_add_co_i32 s5, s74, -1
    dd 0x7e040203    ; 09ad8: v_mov_b32_e32 v2, s3
    dd 0xbf880f9f    ; 09adc: s_wait_alu depctr_va_vdst(0)
    dd 0xee0fc034, 0x01180002, 0x00000001    ; 09ae0: global_atomic_inc_u32 v2, v1, v2, s[52:53] th:TH_ATOMIC_RETURN scope:SCOPE_DEV
    dd 0xbfc00000    ; 09aec: s_wait_loadcnt 0x0
    dd 0x7c9a0405    ; 09af0: v_cmp_ne_u32_e32 vcc_lo, s5, v2
    dd 0xbfc50000    ; 09af4: s_wait_xcnt 0x0
    dd 0x8b7e6a7e    ; 09af8: s_and_b32 exec_lo, exec_lo, vcc_lo
    dd 0xbfa50011    ; 09afc: s_cbranch_execz 17
    dd 0xbf88ff83    ; 09b00: s_wait_alu depctr_vm_vsrc(0)
    dd 0xee050034, 0x00080001, 0x00000001    ; 09b04: global_load_b32 v1, v1, s[52:53] scope:SCOPE_DEV
    dd 0xbfc00000    ; 09b10: s_wait_loadcnt 0x0
    dd 0x7c96024a    ; 09b14: v_cmp_le_u32_e32 vcc_lo, s74, v1
    dd 0xbfa4000a    ; 09b18: s_cbranch_vccnz 10
    dd 0xbf88ff83    ; 09b1c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e020280    ; 09b20: v_mov_b32_e32 v1, 0
    dd 0xbf830000    ; 09b24: s_sleep 0
    dd 0xbf880f9f    ; 09b28: s_wait_alu depctr_va_vdst(0)
    dd 0xee050034, 0x00080002, 0x00000001    ; 09b2c: global_load_b32 v2, v1, s[52:53] scope:SCOPE_DEV
    dd 0xbfc00000    ; 09b38: s_wait_loadcnt 0x0
    dd 0x7c98044a    ; 09b3c: v_cmp_gt_u32_e32 vcc_lo, s74, v2
    dd 0xbfa4fff8    ; 09b40: s_cbranch_vccnz 65528
    dd 0x8c7e027e    ; 09b44: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbfc60000    ; 09b48: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 09b4c: s_barrier_signal -1
    dd 0xbf94ffff    ; 09b50: s_barrier_wait 0xffff
    dd 0xbfc10000    ; 09b54: s_wait_storecnt 0x0
    dd 0xee0ac07c, 0x00040000, 0x00000000    ; 09b58: global_inv scope:SCOPE_SE
    dd 0xbfc00000    ; 09b64: s_wait_loadcnt 0x0
    dd 0xbf08903c    ; 09b68: s_cmp_gt_u32 s60, 16
    dd 0x980280c1    ; 09b6c: s_cselect_b32 s2, -1, 0
    dd 0xbf870499    ; 09b70: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8b022102    ; 09b74: s_and_b32 s2, s2, s33
    dd 0x8b030200    ; 09b78: s_and_b32 s3, s0, s2
    dd 0xbf870009    ; 09b7c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe822003    ; 09b80: s_and_saveexec_b32 s2, s3
    dd 0xbfa50009    ; 09b84: s_cbranch_execz 9
    dd 0xbf88ff83    ; 09b88: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e020280    ; 09b8c: v_mov_b32_e32 v1, 0
    dd 0x8703c14a    ; 09b90: s_lshl1_add_u32 s3, s74, -1
    dd 0xbf870009    ; 09b94: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x7e040203    ; 09b98: v_mov_b32_e32 v2, s3
    dd 0xbf880f9f    ; 09b9c: s_wait_alu depctr_va_vdst(0)
    dd 0xee0fc034, 0x01080000, 0x00000001    ; 09ba0: global_atomic_inc_u32 v1, v2, s[52:53] scope:SCOPE_DEV
    dd 0xbfc50000    ; 09bac: s_wait_xcnt 0x0
    dd 0x8c7e027e    ; 09bb0: s_or_b32 exec_lo, exec_lo, s2
    dd 0x850c843d    ; 09bb4: s_lshr_b32 s12, s61, 4
    dd 0x8102874a    ; 09bb8: s_add_co_i32 s2, s74, 7
    dd 0xbe850080    ; 09bbc: s_mov_b32 s5, 0
    dd 0x960d4a0c    ; 09bc0: s_mul_i32 s13, s12, s74
    dd 0x8b0eff02, 0x000001f8    ; 09bc4: s_and_b32 s14, s2, 0x1f8
    dd 0x84888204    ; 09bcc: s_lshl_b64 s[8:9], s[4:5], 2
    dd 0x960e0c0e    ; 09bd0: s_mul_i32 s14, s14, s12
    dd 0xa98a0832    ; 09bd4: s_add_nc_u64 s[10:11], s[50:51], s[8:9]
    dd 0xbf08ff0e, 0x00000100    ; 09bd8: s_cmp_gt_u32 s14, 0x100
    dd 0xbfa10222    ; 09be0: s_cbranch_scc0 546
    dd 0xbf08ff0e, 0x00000200    ; 09be4: s_cmp_gt_u32 s14, 0x200
    dd 0xbfa10221    ; 09bec: s_cbranch_scc0 545
    dd 0xbe8200c1    ; 09bf0: s_mov_b32 s2, -1
    dd 0xbf08ff0e, 0x00000300    ; 09bf4: s_cmp_gt_u32 s14, 0x300
    dd 0xbfa1009d    ; 09bfc: s_cbranch_scc0 157
    dd 0xbe8f007e    ; 09c00: s_mov_b32 s15, exec_lo
    dd 0x7d98000e    ; 09c04: v_cmpx_gt_u32_e32 s14, v0
    dd 0xbfa50098    ; 09c08: s_cbranch_execz 152
    dd 0xbe82650c    ; 09c0c: s_cvt_f32_u32 s2, s12
    dd 0x81900c80    ; 09c10: s_sub_co_i32 s16, 0, s12
    dd 0x8403850c    ; 09c14: s_lshl_b32 s3, s12, 5
    dd 0xbf8702d9    ; 09c18: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_4) | instid1(TRANS32_DEP_1)
    dd 0xd6840002, 0x02010002    ; 09c1c: v_s_rcp_f32 s2, s2
    dd 0x819103ff, 0x00000300    ; 09c24: s_sub_co_i32 s17, 0x300, s3
    dd 0xbf88ff83    ; 09c2c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf451082, 0x00000085, 0x06000001    ; 09c30: v_dual_lshlrev_b32 v1, 2, v0 :: v_dual_lshlrev_b32 v6, 5, v0
    dd 0xcf208080, 0x00000100, 0x07000003    ; 09c3c: v_dual_mov_b32 v3, 0 :: v_dual_mov_b32 v7, v0
    dd 0xa202ff02, 0x4f7ffffe    ; 09c48: s_mul_f32 s2, s2, 0x4f7ffffe
    dd 0xbf87059b    ; 09c50: s_delay_alu instid0(SALU_CYCLE_3) | instskip(NEXT) | instid1(SALU_CYCLE_3)
    dd 0xbe826702    ; 09c54: s_cvt_u32_f32 s2, s2
    dd 0x96030210    ; 09c58: s_mul_i32 s3, s16, s2
    dd 0xbf870499    ; 09c5c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x96830302    ; 09c60: s_mul_hi_u32 s3, s2, s3
    dd 0x81040302    ; 09c64: s_add_co_i32 s4, s2, s3
    dd 0xbf870009    ; 09c68: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xd6fa0004, 0x02000900    ; 09c6c: v_mad_nc_u64_u32 v[4:5], v0, s4, 0
    dd 0x84868804    ; 09c74: s_lshl_b64 s[6:7], s[4:5], 8
    dd 0xbf88ff83    ; 09c78: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf8701c1    ; 09c7c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_3)
    dd 0xd635000c, 0x041e0a10    ; 09c80: v_mad_u32 v12, s16, v5, v7
    dd 0x7e046f05    ; 09c88: v_not_b32_e32 v2, v5
    dd 0x7c980e0d    ; 09c8c: v_cmp_gt_u32_e32 vcc_lo, s13, v7
    dd 0x4a140a81    ; 09c90: v_add_nc_u32_e32 v10, 1, v5
    dd 0xd635000d, 0x041e040c    ; 09c94: v_mad_u32 v13, s12, v2, v7
    dd 0xca600280, 0x02060eff, 0x00000100    ; 09c9c: v_dual_cndmask_b32 v2, 0, v1 :: v_dual_add_nc_u32 v7, 0x100, v7
    dd 0x4a0202ff, 0x00000400    ; 09ca8: v_add_nc_u32_e32 v1, 0x400, v1
    dd 0xd44b0002, 0x0202180c    ; 09cb0: v_cmp_le_u32_e64 s2, s12, v12
    dd 0xbf870213    ; 09cb8: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd6520008, 0x00290502    ; 09cbc: v_lshl_add_u64 v[8:9], v[2:3], 2, s[10:11]
    dd 0xd44b0003, 0x02020e0e    ; 09cc4: v_cmp_le_u32_e64 s3, s14, v7
    dd 0xbf870003    ; 09ccc: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd5010002, 0x000a1505    ; 09cd0: v_cndmask_b32_e64 v2, v5, v10, s2
    dd 0x50080806    ; 09cd8: v_add_nc_u64_e32 v[4:5], s[6:7], v[4:5]
    dd 0xbf880f9f    ; 09cdc: s_wait_alu depctr_va_vdst(0)
    dd 0xee05c07c, 0x00000008, 0x00000008    ; 09ce0: global_load_b128 v[8:11], v[8:9], off
    dd 0xd501000c, 0x000a1b0c    ; 09cec: v_cndmask_b32_e64 v12, v12, v13, s2
    dd 0x8c050503    ; 09cf4: s_or_b32 s5, s3, s5
    dd 0x4a1a0481    ; 09cf8: v_add_nc_u32_e32 v13, 1, v2
    dd 0xbf870092    ; 09cfc: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd44b0002, 0x0202180c    ; 09d00: v_cmp_le_u32_e64 s2, s12, v12
    dd 0xd5010002, 0x000a1b02    ; 09d08: v_cndmask_b32_e64 v2, v2, v13, s2
    dd 0xbf870001    ; 09d10: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd6350002, 0x041a0411    ; 09d14: v_mad_u32 v2, s17, v2, v6
    dd 0xbe8200ff, 0x00002000    ; 09d1c: s_mov_b32 s2, 0x2000
    dd 0xbfc00000    ; 09d24: s_wait_loadcnt 0x0
    dd 0xbfc50000    ; 09d28: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 09d2c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf409002, 0x00060080, 0x086a0806    ; 09d30: v_dual_add_nc_u32 v6, s2, v6 :: v_dual_cndmask_b32 v8, 0, v8, vcc_lo
    dd 0xca521280, 0x090a1480    ; 09d3c: v_dual_cndmask_b32 v9, 0, v9 :: v_dual_cndmask_b32 v10, 0, v10
    dd 0xbf870002    ; 09d44: s_delay_alu instid0(VALU_DEP_2)
    dd 0xca6a1680, 0x0b0c1088    ; 09d48: v_dual_cndmask_b32 v11, 0, v11 :: v_dual_lshrrev_b32 v12, 8, v8
    dd 0xcf455088, 0x00080090, 0x0f00080d    ; 09d50: v_dual_lshlrev_b32 v13, 8, v8 :: v_dual_lshrrev_b32 v15, 16, v8
    dd 0xbe8200ff, 0x000000ff    ; 09d5c: s_mov_b32 s2, 0xff
    dd 0xbf870483    ; 09d64: s_delay_alu instid0(VALU_DEP_3) | instid1(SALU_CYCLE_1)
    dd 0xcf552088, 0x00090002, 0x0840080e    ; 09d68: v_dual_lshrrev_b32 v14, 8, v9 :: v_dual_bitop2_b32 v8, s2, v8 bitop3:0x40
    dd 0xcf455088, 0x00090090, 0x11000910    ; 09d74: v_dual_lshlrev_b32 v16, 8, v9 :: v_dual_lshrrev_b32 v17, 16, v9
    dd 0xbe8200ff, 0x000000ff    ; 09d80: s_mov_b32 s2, 0xff
    dd 0xbf8704b9    ; 09d88: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf552088, 0x000a0002, 0x09400912    ; 09d8c: v_dual_lshrrev_b32 v18, 8, v10 :: v_dual_bitop2_b32 v9, s2, v9 bitop3:0x40
    dd 0xcf455088, 0x000a0090, 0x14000a13    ; 09d98: v_dual_lshlrev_b32 v19, 8, v10 :: v_dual_lshrrev_b32 v20, 16, v10
    dd 0xbe8200ff, 0x000000ff    ; 09da4: s_mov_b32 s2, 0xff
    dd 0xcf552088, 0x000b0002, 0x15400a16    ; 09dac: v_dual_lshrrev_b32 v22, 8, v11 :: v_dual_bitop2_b32 v21, s2, v10 bitop3:0x40
    dd 0xcf455088, 0x000b0090, 0x18000b17    ; 09db8: v_dual_lshlrev_b32 v23, 8, v11 :: v_dual_lshrrev_b32 v24, 16, v11
    dd 0x361616ff, 0x000000ff    ; 09dc4: v_and_b32_e32 v11, 0xff, v11
    dd 0x363218ff, 0x00ff0000    ; 09dcc: v_and_b32_e32 v25, 0xff0000, v12
    dd 0xd6570008, 0x0421ff0d, 0x00ff0000    ; 09dd4: v_and_or_b32 v8, v13, 0xff0000, v8
    dd 0x361a1cff, 0x00ff0000    ; 09de0: v_and_b32_e32 v13, 0xff0000, v14
    dd 0xd657000a, 0x0425ff10, 0x00ff0000    ; 09de8: v_and_or_b32 v10, v16, 0xff0000, v9
    dd 0x362024ff, 0x00ff0000    ; 09df4: v_and_b32_e32 v16, 0xff0000, v18
    dd 0xd657000c, 0x0455ff13, 0x00ff0000    ; 09dfc: v_and_or_b32 v12, v19, 0xff0000, v21
    dd 0x36242cff, 0x00ff0000    ; 09e08: v_and_b32_e32 v18, 0xff0000, v22
    dd 0xd657000e, 0x042dff17, 0x00ff0000    ; 09e10: v_and_or_b32 v14, v23, 0xff0000, v11
    dd 0xd6570009, 0x0465ff0f, 0x000000ff    ; 09e1c: v_and_or_b32 v9, v15, 0xff, v25
    dd 0xd657000b, 0x0435ff11, 0x000000ff    ; 09e28: v_and_or_b32 v11, v17, 0xff, v13
    dd 0xd657000d, 0x0441ff14, 0x000000ff    ; 09e34: v_and_or_b32 v13, v20, 0xff, v16
    dd 0xd657000f, 0x0449ff18, 0x000000ff    ; 09e40: v_and_or_b32 v15, v24, 0xff, v18
    dd 0xbf882f9f    ; 09e4c: s_wait_alu depctr_va_vdst(2)
    dd 0xdb7c7400, 0x00000802    ; 09e50: ds_store_b128 v2, v[8:11] offset:29696
    dd 0xbf880f9f    ; 09e58: s_wait_alu depctr_va_vdst(0)
    dd 0xdb7c7410, 0x00000c02    ; 09e5c: ds_store_b128 v2, v[12:15] offset:29712
    dd 0x917e057e    ; 09e64: s_and_not1_b32 exec_lo, exec_lo, s5
    dd 0xbfa6ff83    ; 09e68: s_cbranch_execnz 65411
    dd 0x8c7e0f7e    ; 09e6c: s_or_b32 exec_lo, exec_lo, s15
    dd 0xbe820080    ; 09e70: s_mov_b32 s2, 0
    dd 0xbe860080    ; 09e74: s_mov_b32 s6, 0
    dd 0x8b027e02    ; 09e78: s_and_b32 s2, s2, exec_lo
    dd 0xbfa1017f    ; 09e7c: s_cbranch_scc0 383
    dd 0xbf88ff83    ; 09e80: s_wait_alu depctr_vm_vsrc(0)
    dd 0x380200ff, 0x00000100    ; 09e84: v_or_b32_e32 v1, 0x100, v0
    dd 0x380e00ff, 0x00000200    ; 09e8c: v_or_b32_e32 v7, 0x200, v0
    dd 0xd44c0002, 0x0202000d    ; 09e94: v_cmp_gt_u32_e64 s2, s13, v0
    dd 0x30040082    ; 09e9c: v_lshlrev_b32_e32 v2, 2, v0
    dd 0xbe850080    ; 09ea0: s_mov_b32 s5, 0
    dd 0xd44c0003, 0x0202020e    ; 09ea4: v_cmp_gt_u32_e64 s3, s14, v1
    dd 0x7c980e0d    ; 09eac: v_cmp_gt_u32_e32 vcc_lo, s13, v7
    dd 0xbf8700b3    ; 09eb0: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(VALU_DEP_1)
    dd 0xcf449082, 0x00070080, 0x02020203    ; 09eb4: v_dual_lshlrev_b32 v3, 2, v7 :: v_dual_cndmask_b32 v2, 0, v2, s2
    dd 0xbe84650c    ; 09ec0: s_cvt_f32_u32 s4, s12
    dd 0x81870c80    ; 09ec4: s_sub_co_i32 s7, 0, s12
    dd 0x02060680    ; 09ec8: v_cndmask_b32_e32 v3, 0, v3, vcc_lo
    dd 0xbf870099    ; 09ecc: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6840004, 0x02010004    ; 09ed0: v_s_rcp_f32 s4, s4
    dd 0xcf451082, 0x00020082, 0x03000302    ; 09ed8: v_dual_lshlrev_b32 v2, 2, v2 :: v_dual_lshlrev_b32 v3, 2, v3
    dd 0xbf880f9f    ; 09ee4: s_wait_alu depctr_va_vdst(0)
    dd 0xee05c00a, 0x00000008, 0x00000002    ; 09ee8: global_load_b128 v[8:11], v2, s[10:11]
    dd 0xa204ff04, 0x4f7ffffe    ; 09ef4: s_mul_f32 s4, s4, 0x4f7ffffe
    dd 0xbf88ff83    ; 09efc: s_wait_alu depctr_vm_vsrc(0)
    dd 0xee05c00a, 0x00000002, 0x00000003    ; 09f00: global_load_b128 v[2:5], v3, s[10:11]
    dd 0xbe846704    ; 09f0c: s_cvt_u32_f32 s4, s4
    dd 0xbf87049b    ; 09f10: s_delay_alu instid0(SALU_CYCLE_3) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x96070407    ; 09f14: s_mul_i32 s7, s7, s4
    dd 0x96870704    ; 09f18: s_mul_hi_u32 s7, s4, s7
    dd 0xbf870499    ; 09f1c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x81070704    ; 09f20: s_add_co_i32 s7, s4, s7
    dd 0xd72d0006, 0x02000f00    ; 09f24: v_mul_hi_u32 v6, v0, s7
    dd 0xbf870091    ; 09f2c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd72c000c, 0x02001906    ; 09f30: v_mul_lo_u32 v12, v6, s12
    dd 0xcf414081, 0x00060100, 0x0c000c0d    ; 09f38: v_dual_add_nc_u32 v13, 1, v6 :: v_dual_sub_nc_u32 v12, v0, v12
    dd 0xbf8700a1    ; 09f44: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd44b0004, 0x0202180c    ; 09f48: v_cmp_le_u32_e64 s4, s12, v12
    dd 0x4e1c180c    ; 09f50: v_subrev_nc_u32_e32 v14, s12, v12
    dd 0xcf249106, 0x040d010c, 0x0c040e06    ; 09f54: v_dual_cndmask_b32 v6, v6, v13, s4 :: v_dual_cndmask_b32 v12, v12, v14, s4
    dd 0xbf870111    ; 09f60: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x4a1a0c81    ; 09f64: v_add_nc_u32_e32 v13, 1, v6
    dd 0xd44b0004, 0x0202180c    ; 09f68: v_cmp_le_u32_e64 s4, s12, v12
    dd 0xbf870091    ; 09f70: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010006, 0x00121b06    ; 09f74: v_cndmask_b32_e64 v6, v6, v13, s4
    dd 0xd72c000c, 0x02001906    ; 09f7c: v_mul_lo_u32 v12, v6, s12
    dd 0xbf870091    ; 09f84: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4c181900    ; 09f88: v_sub_nc_u32_e32 v12, v0, v12
    dd 0x30181885    ; 09f8c: v_lshlrev_b32_e32 v12, 5, v12
    dd 0xbf870141    ; 09f90: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_2)
    dd 0xd60b0006, 0x0431ff06, 0x00000300    ; 09f94: v_mad_u32_u24 v6, v6, 0x300, v12
    dd 0xbfc00001    ; 09fa0: s_wait_loadcnt 0x1
    dd 0xcf249080, 0x02080080, 0x09020908    ; 09fa4: v_dual_cndmask_b32 v8, 0, v8, s2 :: v_dual_cndmask_b32 v9, 0, v9, s2
    dd 0xcf249080, 0x020a0080, 0x0b020b0a    ; 09fb0: v_dual_cndmask_b32 v10, 0, v10, s2 :: v_dual_cndmask_b32 v11, 0, v11, s2
    dd 0xcf551088, 0x00080088, 0x0d00080c    ; 09fbc: v_dual_lshrrev_b32 v12, 8, v8 :: v_dual_lshlrev_b32 v13, 8, v8
    dd 0xbe8200ff, 0x000000ff    ; 09fc8: s_mov_b32 s2, 0xff
    dd 0xbf8704b9    ; 09fd0: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf552090, 0x00080002, 0x0840080f    ; 09fd4: v_dual_lshrrev_b32 v15, 16, v8 :: v_dual_bitop2_b32 v8, s2, v8 bitop3:0x40
    dd 0xcf551088, 0x00090088, 0x1000090e    ; 09fe0: v_dual_lshrrev_b32 v14, 8, v9 :: v_dual_lshlrev_b32 v16, 8, v9
    dd 0xbe8200ff, 0x000000ff    ; 09fec: s_mov_b32 s2, 0xff
    dd 0xcf552090, 0x00090002, 0x09400911    ; 09ff4: v_dual_lshrrev_b32 v17, 16, v9 :: v_dual_bitop2_b32 v9, s2, v9 bitop3:0x40
    dd 0xcf551088, 0x000a0088, 0x13000a12    ; 0a000: v_dual_lshrrev_b32 v18, 8, v10 :: v_dual_lshlrev_b32 v19, 8, v10
    dd 0xbe8200ff, 0x000000ff    ; 0a00c: s_mov_b32 s2, 0xff
    dd 0xbf8704b9    ; 0a014: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf552090, 0x000a0002, 0x15400a14    ; 0a018: v_dual_lshrrev_b32 v20, 16, v10 :: v_dual_bitop2_b32 v21, s2, v10 bitop3:0x40
    dd 0xcf551088, 0x000b0088, 0x17000b16    ; 0a024: v_dual_lshrrev_b32 v22, 8, v11 :: v_dual_lshlrev_b32 v23, 8, v11
    dd 0xbe8200ff, 0x000000ff    ; 0a030: s_mov_b32 s2, 0xff
    dd 0xcf552090, 0x000b0002, 0x0b400b18    ; 0a038: v_dual_lshrrev_b32 v24, 16, v11 :: v_dual_bitop2_b32 v11, s2, v11 bitop3:0x40
    dd 0x363218ff, 0x00ff0000    ; 0a044: v_and_b32_e32 v25, 0xff0000, v12
    dd 0xd6570008, 0x0421ff0d, 0x00ff0000    ; 0a04c: v_and_or_b32 v8, v13, 0xff0000, v8
    dd 0x361a1cff, 0x00ff0000    ; 0a058: v_and_b32_e32 v13, 0xff0000, v14
    dd 0xd657000a, 0x0425ff10, 0x00ff0000    ; 0a060: v_and_or_b32 v10, v16, 0xff0000, v9
    dd 0x362024ff, 0x00ff0000    ; 0a06c: v_and_b32_e32 v16, 0xff0000, v18
    dd 0xd657000c, 0x0455ff13, 0x00ff0000    ; 0a074: v_and_or_b32 v12, v19, 0xff0000, v21
    dd 0x36242cff, 0x00ff0000    ; 0a080: v_and_b32_e32 v18, 0xff0000, v22
    dd 0xd657000e, 0x042dff17, 0x00ff0000    ; 0a088: v_and_or_b32 v14, v23, 0xff0000, v11
    dd 0xd6570009, 0x0465ff0f, 0x000000ff    ; 0a094: v_and_or_b32 v9, v15, 0xff, v25
    dd 0xd657000b, 0x0435ff11, 0x000000ff    ; 0a0a0: v_and_or_b32 v11, v17, 0xff, v13
    dd 0xd657000d, 0x0441ff14, 0x000000ff    ; 0a0ac: v_and_or_b32 v13, v20, 0xff, v16
    dd 0xd657000f, 0x0449ff18, 0x000000ff    ; 0a0b8: v_and_or_b32 v15, v24, 0xff, v18
    dd 0xbf882f9f    ; 0a0c4: s_wait_alu depctr_va_vdst(2)
    dd 0xdb7c7400, 0x00000806    ; 0a0c8: ds_store_b128 v6, v[8:11] offset:29696
    dd 0xbf880f9f    ; 0a0d0: s_wait_alu depctr_va_vdst(0)
    dd 0xdb7c7410, 0x00000c06    ; 0a0d4: ds_store_b128 v6, v[12:15] offset:29712
    dd 0xbfc50000    ; 0a0dc: s_wait_xcnt 0x0
    dd 0xbe842003    ; 0a0e0: s_and_saveexec_b32 s4, s3
    dd 0xbfa5007c    ; 0a0e4: s_cbranch_execz 124
    dd 0xbf88ff83    ; 0a0e8: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd72d0006, 0x02000f01    ; 0a0ec: v_mul_hi_u32 v6, v1, s7
    dd 0xd44c0002, 0x0202020d    ; 0a0f4: v_cmp_gt_u32_e64 s2, s13, v1
    dd 0x30100282    ; 0a0fc: v_lshlrev_b32_e32 v8, 2, v1
    dd 0xbf870211    ; 0a100: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd5010008, 0x000a1080    ; 0a104: v_cndmask_b32_e64 v8, 0, v8, s2
    dd 0xd72c0009, 0x02001906    ; 0a10c: v_mul_lo_u32 v9, v6, s12
    dd 0xbf870112    ; 0a114: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcf411081, 0x00060082, 0x0800080c    ; 0a118: v_dual_add_nc_u32 v12, 1, v6 :: v_dual_lshlrev_b32 v8, 2, v8
    dd 0x4c1a1301    ; 0a124: v_sub_nc_u32_e32 v13, v1, v9
    dd 0xbf880f9f    ; 0a128: s_wait_alu depctr_va_vdst(0)
    dd 0xee05c00a, 0x00000008, 0x00000008    ; 0a12c: global_load_b128 v[8:11], v8, s[10:11]
    dd 0xd44b0003, 0x02021a0c    ; 0a138: v_cmp_le_u32_e64 s3, s12, v13
    dd 0x4e1c1a0c    ; 0a140: v_subrev_nc_u32_e32 v14, s12, v13
    dd 0xbf870091    ; 0a144: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf249106, 0x030c010d, 0x0c030e06    ; 0a148: v_dual_cndmask_b32 v6, v6, v12, s3 :: v_dual_cndmask_b32 v12, v13, v14, s3
    dd 0x4a1a0c81    ; 0a154: v_add_nc_u32_e32 v13, 1, v6
    dd 0xbf870092    ; 0a158: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd44b0003, 0x0202180c    ; 0a15c: v_cmp_le_u32_e64 s3, s12, v12
    dd 0xd5010006, 0x000e1b06    ; 0a164: v_cndmask_b32_e64 v6, v6, v13, s3
    dd 0xbf870091    ; 0a16c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd72c000c, 0x02001906    ; 0a170: v_mul_lo_u32 v12, v6, s12
    dd 0x4c021901    ; 0a178: v_sub_nc_u32_e32 v1, v1, v12
    dd 0xbf870091    ; 0a17c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x30020285    ; 0a180: v_lshlrev_b32_e32 v1, 5, v1
    dd 0xd60b0001, 0x0405ff06, 0x00000300    ; 0a184: v_mad_u32_u24 v1, v6, 0x300, v1
    dd 0xbfc00000    ; 0a190: s_wait_loadcnt 0x0
    dd 0xbfc50000    ; 0a194: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 0a198: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf249080, 0x02080080, 0x08020906    ; 0a19c: v_dual_cndmask_b32 v6, 0, v8, s2 :: v_dual_cndmask_b32 v8, 0, v9, s2
    dd 0xcf249080, 0x020a0080, 0x0a020b09    ; 0a1a8: v_dual_cndmask_b32 v9, 0, v10, s2 :: v_dual_cndmask_b32 v10, 0, v11, s2
    dd 0xbf8704a2    ; 0a1b4: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf551088, 0x00060088, 0x0c00060b    ; 0a1b8: v_dual_lshrrev_b32 v11, 8, v6 :: v_dual_lshlrev_b32 v12, 8, v6
    dd 0xbe8200ff, 0x000000ff    ; 0a1c4: s_mov_b32 s2, 0xff
    dd 0xcf552090, 0x00060002, 0x0640060d    ; 0a1cc: v_dual_lshrrev_b32 v13, 16, v6 :: v_dual_bitop2_b32 v6, s2, v6 bitop3:0x40
    dd 0xcf551088, 0x00080088, 0x0f00080e    ; 0a1d8: v_dual_lshrrev_b32 v14, 8, v8 :: v_dual_lshlrev_b32 v15, 8, v8
    dd 0xbe8200ff, 0x000000ff    ; 0a1e4: s_mov_b32 s2, 0xff
    dd 0xbf8704b9    ; 0a1ec: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf552090, 0x00080002, 0x11400810    ; 0a1f0: v_dual_lshrrev_b32 v16, 16, v8 :: v_dual_bitop2_b32 v17, s2, v8 bitop3:0x40
    dd 0xcf551088, 0x00090088, 0x13000912    ; 0a1fc: v_dual_lshrrev_b32 v18, 8, v9 :: v_dual_lshlrev_b32 v19, 8, v9
    dd 0xbe8200ff, 0x000000ff    ; 0a208: s_mov_b32 s2, 0xff
    dd 0xcf552090, 0x00090002, 0x09400914    ; 0a210: v_dual_lshrrev_b32 v20, 16, v9 :: v_dual_bitop2_b32 v9, s2, v9 bitop3:0x40
    dd 0xcf551088, 0x000a0088, 0x16000a15    ; 0a21c: v_dual_lshrrev_b32 v21, 8, v10 :: v_dual_lshlrev_b32 v22, 8, v10
    dd 0xbe8200ff, 0x000000ff    ; 0a228: s_mov_b32 s2, 0xff
    dd 0xbf870009    ; 0a230: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf552090, 0x000a0002, 0x18400a17    ; 0a234: v_dual_lshrrev_b32 v23, 16, v10 :: v_dual_bitop2_b32 v24, s2, v10 bitop3:0x40
    dd 0x361616ff, 0x00ff0000    ; 0a240: v_and_b32_e32 v11, 0xff0000, v11
    dd 0xd6570008, 0x0419ff0c, 0x00ff0000    ; 0a248: v_and_or_b32 v8, v12, 0xff0000, v6
    dd 0x360c1cff, 0x00ff0000    ; 0a254: v_and_b32_e32 v6, 0xff0000, v14
    dd 0xd657000a, 0x0445ff0f, 0x00ff0000    ; 0a25c: v_and_or_b32 v10, v15, 0xff0000, v17
    dd 0x361e24ff, 0x00ff0000    ; 0a268: v_and_b32_e32 v15, 0xff0000, v18
    dd 0xd657000c, 0x0425ff13, 0x00ff0000    ; 0a270: v_and_or_b32 v12, v19, 0xff0000, v9
    dd 0x36222aff, 0x00ff0000    ; 0a27c: v_and_b32_e32 v17, 0xff0000, v21
    dd 0xd657000e, 0x0461ff16, 0x00ff0000    ; 0a284: v_and_or_b32 v14, v22, 0xff0000, v24
    dd 0xd6570009, 0x042dff0d, 0x000000ff    ; 0a290: v_and_or_b32 v9, v13, 0xff, v11
    dd 0xd657000b, 0x0419ff10, 0x000000ff    ; 0a29c: v_and_or_b32 v11, v16, 0xff, v6
    dd 0xd657000d, 0x043dff14, 0x000000ff    ; 0a2a8: v_and_or_b32 v13, v20, 0xff, v15
    dd 0xd657000f, 0x0445ff17, 0x000000ff    ; 0a2b4: v_and_or_b32 v15, v23, 0xff, v17
    dd 0xbf882f9f    ; 0a2c0: s_wait_alu depctr_va_vdst(2)
    dd 0xdb7c7400, 0x00000801    ; 0a2c4: ds_store_b128 v1, v[8:11] offset:29696
    dd 0xbf880f9f    ; 0a2cc: s_wait_alu depctr_va_vdst(0)
    dd 0xdb7c7410, 0x00000c01    ; 0a2d0: ds_store_b128 v1, v[12:15] offset:29712
    dd 0x8c7e047e    ; 0a2d8: s_or_b32 exec_lo, exec_lo, s4
    dd 0xd44c0002, 0x02020e0e    ; 0a2dc: v_cmp_gt_u32_e64 s2, s14, v7
    dd 0xbe832002    ; 0a2e4: s_and_saveexec_b32 s3, s2
    dd 0xbf870009    ; 0a2e8: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8d02037e    ; 0a2ec: s_xor_b32 s2, exec_lo, s3
    dd 0xbfa5005c    ; 0a2f0: s_cbranch_execz 92
    dd 0xbe85007e    ; 0a2f4: s_mov_b32 s5, exec_lo
    dd 0xbf88ff83    ; 0a2f8: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd72d0006, 0x02000f07    ; 0a2fc: v_mul_hi_u32 v6, v7, s7
    dd 0xbfc00000    ; 0a304: s_wait_loadcnt 0x0
    dd 0xca520480, 0x02020680    ; 0a308: v_dual_cndmask_b32 v2, 0, v2 :: v_dual_cndmask_b32 v3, 0, v3
    dd 0xca520880, 0x04000a80    ; 0a310: v_dual_cndmask_b32 v4, 0, v4 :: v_dual_cndmask_b32 v1, 0, v5
    dd 0xbf870212    ; 0a318: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xcf551088, 0x00020088, 0x08000205    ; 0a31c: v_dual_lshrrev_b32 v5, 8, v2 :: v_dual_lshlrev_b32 v8, 8, v2
    dd 0xd72c0009, 0x02001906    ; 0a328: v_mul_lo_u32 v9, v6, s12
    dd 0xbe8300ff, 0x000000ff    ; 0a330: s_mov_b32 s3, 0xff
    dd 0xbf8704b9    ; 0a338: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf552090, 0x00020003, 0x0240020a    ; 0a33c: v_dual_lshrrev_b32 v10, 16, v2 :: v_dual_bitop2_b32 v2, s3, v2 bitop3:0x40
    dd 0xcf551088, 0x00030088, 0x0c00030b    ; 0a348: v_dual_lshrrev_b32 v11, 8, v3 :: v_dual_lshlrev_b32 v12, 8, v3
    dd 0xbe8300ff, 0x000000ff    ; 0a354: s_mov_b32 s3, 0xff
    dd 0xcf552090, 0x00030003, 0x0340030d    ; 0a35c: v_dual_lshrrev_b32 v13, 16, v3 :: v_dual_bitop2_b32 v3, s3, v3 bitop3:0x40
    dd 0xcf551088, 0x00040088, 0x0f00040e    ; 0a368: v_dual_lshrrev_b32 v14, 8, v4 :: v_dual_lshlrev_b32 v15, 8, v4
    dd 0xbe8300ff, 0x000000ff    ; 0a374: s_mov_b32 s3, 0xff
    dd 0xbf8704a9    ; 0a37c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf552090, 0x00040003, 0x11400410    ; 0a380: v_dual_lshrrev_b32 v16, 16, v4 :: v_dual_bitop2_b32 v17, s3, v4 bitop3:0x40
    dd 0xbe8300ff, 0x00ff0000    ; 0a38c: s_mov_b32 s3, 0xff0000
    dd 0xcf412081, 0x00060003, 0x05400512    ; 0a394: v_dual_add_nc_u32 v18, 1, v6 :: v_dual_bitop2_b32 v5, s3, v5 bitop3:0x40
    dd 0xd6570002, 0x0409ff08, 0x00ff0000    ; 0a3a0: v_and_or_b32 v2, v8, 0xff0000, v2
    dd 0x361616ff, 0x00ff0000    ; 0a3ac: v_and_b32_e32 v11, 0xff0000, v11
    dd 0xd6570004, 0x040dff0c, 0x00ff0000    ; 0a3b4: v_and_or_b32 v4, v12, 0xff0000, v3
    dd 0x36181cff, 0x00ff0000    ; 0a3c0: v_and_b32_e32 v12, 0xff0000, v14
    dd 0xd6570008, 0x0445ff0f, 0x00ff0000    ; 0a3c8: v_and_or_b32 v8, v15, 0xff0000, v17
    dd 0xd6570003, 0x0415ff0a, 0x000000ff    ; 0a3d4: v_and_or_b32 v3, v10, 0xff, v5
    dd 0xd6570005, 0x042dff0d, 0x000000ff    ; 0a3e0: v_and_or_b32 v5, v13, 0xff, v11
    dd 0x4c141307    ; 0a3ec: v_sub_nc_u32_e32 v10, v7, v9
    dd 0xd6570009, 0x0431ff10, 0x000000ff    ; 0a3f0: v_and_or_b32 v9, v16, 0xff, v12
    dd 0xbf8700b2    ; 0a3fc: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(VALU_DEP_1)
    dd 0x7c96140c    ; 0a400: v_cmp_le_u32_e32 vcc_lo, s12, v10
    dd 0x4e16140c    ; 0a404: v_subrev_nc_u32_e32 v11, s12, v10
    dd 0x020c2506    ; 0a408: v_cndmask_b32_e32 v6, v6, v18, vcc_lo
    dd 0xca60170a, 0x0a0a0c81    ; 0a40c: v_dual_cndmask_b32 v10, v10, v11 :: v_dual_add_nc_u32 v11, 1, v6
    dd 0xbf870111    ; 0a414: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x7c96140c    ; 0a418: v_cmp_le_u32_e32 vcc_lo, s12, v10
    dd 0x020c1706    ; 0a41c: v_cndmask_b32_e32 v6, v6, v11, vcc_lo
    dd 0xbf870091    ; 0a420: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd72c000a, 0x02001906    ; 0a424: v_mul_lo_u32 v10, v6, s12
    dd 0x4c0e1507    ; 0a42c: v_sub_nc_u32_e32 v7, v7, v10
    dd 0xbf870091    ; 0a430: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x300e0e85    ; 0a434: v_lshlrev_b32_e32 v7, 5, v7
    dd 0xd60b0006, 0x041dff06, 0x00000300    ; 0a438: v_mad_u32_u24 v6, v6, 0x300, v7
    dd 0xbf880f9f    ; 0a444: s_wait_alu depctr_va_vdst(0)
    dd 0xdb7c7400, 0x00000206    ; 0a448: ds_store_b128 v6, v[2:5] offset:29696
    dd 0xd9347410, 0x00000806    ; 0a450: ds_store_b64 v6, v[8:9] offset:29712
    dd 0xbf88ff83    ; 0a458: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a0c0cff, 0x00007400    ; 0a45c: v_add_nc_u32_e32 v6, 0x7400, v6
    dd 0x8c7e027e    ; 0a464: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbfa00005    ; 0a468: s_branch 5
    dd 0xbe8200c1    ; 0a46c: s_mov_b32 s2, -1
    dd 0xbfa00109    ; 0a470: s_branch 265
    dd 0xbe8600c1    ; 0a474: s_mov_b32 s6, -1
    dd 0xbfa00001    ; 0a478: s_branch 1
    dd 0xbe850080    ; 0a47c: s_mov_b32 s5, 0
    dd 0x8b6a067e    ; 0a480: s_and_b32 vcc_lo, exec_lo, s6
    dd 0xbfa30103    ; 0a484: s_cbranch_vccz 259
    dd 0xbfc00000    ; 0a488: s_wait_loadcnt 0x0
    dd 0xbf88ff83    ; 0a48c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x380400ff, 0x00000100    ; 0a490: v_or_b32_e32 v2, 0x100, v0
    dd 0x7c98000d    ; 0a498: v_cmp_gt_u32_e32 vcc_lo, s13, v0
    dd 0x30060082    ; 0a49c: v_lshlrev_b32_e32 v3, 2, v0
    dd 0xbe86650c    ; 0a4a0: s_cvt_f32_u32 s6, s12
    dd 0x81840c80    ; 0a4a4: s_sub_co_i32 s4, 0, s12
    dd 0xd44c0002, 0x0202040e    ; 0a4a8: v_cmp_gt_u32_e64 s2, s14, v2
    dd 0xbf8700a9    ; 0a4b0: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd6840003, 0x02010006    ; 0a4b4: v_s_rcp_f32 s3, s6
    dd 0x02060680    ; 0a4bc: v_cndmask_b32_e32 v3, 0, v3, vcc_lo
    dd 0x30060682    ; 0a4c0: v_lshlrev_b32_e32 v3, 2, v3
    dd 0xbf8705c5    ; 0a4c4: s_delay_alu instid0(TRANS32_DEP_1) | instskip(SKIP_3) | instid1(SALU_CYCLE_3)
    dd 0xa203ff03, 0x4f7ffffe    ; 0a4c8: s_mul_f32 s3, s3, 0x4f7ffffe
    dd 0xbf880f9f    ; 0a4d0: s_wait_alu depctr_va_vdst(0)
    dd 0xee05c00a, 0x00000008, 0x00000003    ; 0a4d4: global_load_b128 v[8:11], v3, s[10:11]
    dd 0xbe836703    ; 0a4e0: s_cvt_u32_f32 s3, s3
    dd 0x96070304    ; 0a4e4: s_mul_i32 s7, s4, s3
    dd 0xbf870499    ; 0a4e8: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x96870703    ; 0a4ec: s_mul_hi_u32 s7, s3, s7
    dd 0x81030703    ; 0a4f0: s_add_co_i32 s3, s3, s7
    dd 0xbfc50000    ; 0a4f4: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 0a4f8: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd72d0003, 0x02000700    ; 0a4fc: v_mul_hi_u32 v3, v0, s3
    dd 0xbf870091    ; 0a504: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd72c0004, 0x02001903    ; 0a508: v_mul_lo_u32 v4, v3, s12
    dd 0xcf414081, 0x00030100, 0x04000405    ; 0a510: v_dual_add_nc_u32 v5, 1, v3 :: v_dual_sub_nc_u32 v4, v0, v4
    dd 0xbf8700a1    ; 0a51c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd44b0003, 0x0202080c    ; 0a520: v_cmp_le_u32_e64 s3, s12, v4
    dd 0x4e0e080c    ; 0a528: v_subrev_nc_u32_e32 v7, s12, v4
    dd 0xcf249103, 0x03050104, 0x04030703    ; 0a52c: v_dual_cndmask_b32 v3, v3, v5, s3 :: v_dual_cndmask_b32 v4, v4, v7, s3
    dd 0xbf870111    ; 0a538: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x4a0a0681    ; 0a53c: v_add_nc_u32_e32 v5, 1, v3
    dd 0xd44b0003, 0x0202080c    ; 0a540: v_cmp_le_u32_e64 s3, s12, v4
    dd 0x4e0e080c    ; 0a548: v_subrev_nc_u32_e32 v7, s12, v4
    dd 0xbf870091    ; 0a54c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf249103, 0x03050104, 0x04030703    ; 0a550: v_dual_cndmask_b32 v3, v3, v5, s3 :: v_dual_cndmask_b32 v4, v4, v7, s3
    dd 0x30080885    ; 0a55c: v_lshlrev_b32_e32 v4, 5, v4
    dd 0xbf870141    ; 0a560: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_2)
    dd 0xd60b0003, 0x0411ff03, 0x00000300    ; 0a564: v_mad_u32_u24 v3, v3, 0x300, v4
    dd 0xbfc00000    ; 0a570: s_wait_loadcnt 0x0
    dd 0xca521080, 0x04041280    ; 0a574: v_dual_cndmask_b32 v4, 0, v8 :: v_dual_cndmask_b32 v5, 0, v9
    dd 0xca521480, 0x07081680    ; 0a57c: v_dual_cndmask_b32 v7, 0, v10 :: v_dual_cndmask_b32 v8, 0, v11
    dd 0xcf551088, 0x00040088, 0x0a000409    ; 0a584: v_dual_lshrrev_b32 v9, 8, v4 :: v_dual_lshlrev_b32 v10, 8, v4
    dd 0xbe8300ff, 0x000000ff    ; 0a590: s_mov_b32 s3, 0xff
    dd 0xbf8704b9    ; 0a598: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf552090, 0x00040003, 0x0440040b    ; 0a59c: v_dual_lshrrev_b32 v11, 16, v4 :: v_dual_bitop2_b32 v4, s3, v4 bitop3:0x40
    dd 0xcf551088, 0x00050088, 0x0d00050c    ; 0a5a8: v_dual_lshrrev_b32 v12, 8, v5 :: v_dual_lshlrev_b32 v13, 8, v5
    dd 0xbe8300ff, 0x000000ff    ; 0a5b4: s_mov_b32 s3, 0xff
    dd 0xcf552090, 0x00050003, 0x0540050f    ; 0a5bc: v_dual_lshrrev_b32 v15, 16, v5 :: v_dual_bitop2_b32 v5, s3, v5 bitop3:0x40
    dd 0xcf551088, 0x00070088, 0x1000070e    ; 0a5c8: v_dual_lshrrev_b32 v14, 8, v7 :: v_dual_lshlrev_b32 v16, 8, v7
    dd 0xbe8300ff, 0x000000ff    ; 0a5d4: s_mov_b32 s3, 0xff
    dd 0xbf8704b9    ; 0a5dc: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf552090, 0x00070003, 0x07400711    ; 0a5e0: v_dual_lshrrev_b32 v17, 16, v7 :: v_dual_bitop2_b32 v7, s3, v7 bitop3:0x40
    dd 0xcf551088, 0x00080088, 0x13000812    ; 0a5ec: v_dual_lshrrev_b32 v18, 8, v8 :: v_dual_lshlrev_b32 v19, 8, v8
    dd 0xbe8300ff, 0x000000ff    ; 0a5f8: s_mov_b32 s3, 0xff
    dd 0xcf552090, 0x00080003, 0x15400814    ; 0a600: v_dual_lshrrev_b32 v20, 16, v8 :: v_dual_bitop2_b32 v21, s3, v8 bitop3:0x40
    dd 0x361212ff, 0x00ff0000    ; 0a60c: v_and_b32_e32 v9, 0xff0000, v9
    dd 0xd6570008, 0x0411ff0a, 0x00ff0000    ; 0a614: v_and_or_b32 v8, v10, 0xff0000, v4
    dd 0x360818ff, 0x00ff0000    ; 0a620: v_and_b32_e32 v4, 0xff0000, v12
    dd 0xd657000a, 0x0415ff0d, 0x00ff0000    ; 0a628: v_and_or_b32 v10, v13, 0xff0000, v5
    dd 0x360a1cff, 0x00ff0000    ; 0a634: v_and_b32_e32 v5, 0xff0000, v14
    dd 0xd657000c, 0x041dff10, 0x00ff0000    ; 0a63c: v_and_or_b32 v12, v16, 0xff0000, v7
    dd 0x360e24ff, 0x00ff0000    ; 0a648: v_and_b32_e32 v7, 0xff0000, v18
    dd 0xd657000e, 0x0455ff13, 0x00ff0000    ; 0a650: v_and_or_b32 v14, v19, 0xff0000, v21
    dd 0xd6570009, 0x0425ff0b, 0x000000ff    ; 0a65c: v_and_or_b32 v9, v11, 0xff, v9
    dd 0xd657000b, 0x0411ff0f, 0x000000ff    ; 0a668: v_and_or_b32 v11, v15, 0xff, v4
    dd 0xd657000d, 0x0415ff11, 0x000000ff    ; 0a674: v_and_or_b32 v13, v17, 0xff, v5
    dd 0xd657000f, 0x041dff14, 0x000000ff    ; 0a680: v_and_or_b32 v15, v20, 0xff, v7
    dd 0xbf882f9f    ; 0a68c: s_wait_alu depctr_va_vdst(2)
    dd 0xdb7c7400, 0x00000803    ; 0a690: ds_store_b128 v3, v[8:11] offset:29696
    dd 0xbf880f9f    ; 0a698: s_wait_alu depctr_va_vdst(0)
    dd 0xdb7c7410, 0x00000c03    ; 0a69c: ds_store_b128 v3, v[12:15] offset:29712
    dd 0xbe832002    ; 0a6a4: s_and_saveexec_b32 s3, s2
    dd 0xbf870009    ; 0a6a8: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8d03037e    ; 0a6ac: s_xor_b32 s3, exec_lo, s3
    dd 0xbfa50077    ; 0a6b0: s_cbranch_execz 119
    dd 0xd6840002, 0x02010006    ; 0a6b4: v_s_rcp_f32 s2, s6
    dd 0x7c98040d    ; 0a6bc: v_cmp_gt_u32_e32 vcc_lo, s13, v2
    dd 0x30020482    ; 0a6c0: v_lshlrev_b32_e32 v1, 2, v2
    dd 0x8c057e05    ; 0a6c4: s_or_b32 s5, s5, exec_lo
    dd 0xbf870291    ; 0a6c8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(TRANS32_DEP_1)
    dd 0x02020280    ; 0a6cc: v_cndmask_b32_e32 v1, 0, v1, vcc_lo
    dd 0xa202ff02, 0x4f7ffffe    ; 0a6d0: s_mul_f32 s2, s2, 0x4f7ffffe
    dd 0xbf870511    ; 0a6d8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(SALU_CYCLE_2)
    dd 0x30020282    ; 0a6dc: v_lshlrev_b32_e32 v1, 2, v1
    dd 0xbe826702    ; 0a6e0: s_cvt_u32_f32 s2, s2
    dd 0xbf880f87    ; 0a6e4: s_wait_alu depctr_va_vdst(0) depctr_vm_vsrc(1)
    dd 0xee05c00a, 0x00000008, 0x00000001    ; 0a6e8: global_load_b128 v[8:11], v1, s[10:11]
    dd 0x96040204    ; 0a6f4: s_mul_i32 s4, s4, s2
    dd 0xbf870499    ; 0a6f8: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x96840402    ; 0a6fc: s_mul_hi_u32 s4, s2, s4
    dd 0x81020402    ; 0a700: s_add_co_i32 s2, s2, s4
    dd 0xbfc50000    ; 0a704: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 0a708: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd72d0001, 0x02000502    ; 0a70c: v_mul_hi_u32 v1, v2, s2
    dd 0xbf870091    ; 0a714: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd72c0003, 0x02001901    ; 0a718: v_mul_lo_u32 v3, v1, s12
    dd 0xcf414081, 0x00010102, 0x03000304    ; 0a720: v_dual_add_nc_u32 v4, 1, v1 :: v_dual_sub_nc_u32 v3, v2, v3
    dd 0xbf8700a1    ; 0a72c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd44b0002, 0x0202060c    ; 0a730: v_cmp_le_u32_e64 s2, s12, v3
    dd 0x4e0a060c    ; 0a738: v_subrev_nc_u32_e32 v5, s12, v3
    dd 0xcf249101, 0x02040103, 0x03020501    ; 0a73c: v_dual_cndmask_b32 v1, v1, v4, s2 :: v_dual_cndmask_b32 v3, v3, v5, s2
    dd 0xbf870111    ; 0a748: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x4a080281    ; 0a74c: v_add_nc_u32_e32 v4, 1, v1
    dd 0xd44b0002, 0x0202060c    ; 0a750: v_cmp_le_u32_e64 s2, s12, v3
    dd 0xbf870091    ; 0a758: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010001, 0x000a0901    ; 0a75c: v_cndmask_b32_e64 v1, v1, v4, s2
    dd 0xd72c0003, 0x02001901    ; 0a764: v_mul_lo_u32 v3, v1, s12
    dd 0xbf870091    ; 0a76c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4c040702    ; 0a770: v_sub_nc_u32_e32 v2, v2, v3
    dd 0x30040485    ; 0a774: v_lshlrev_b32_e32 v2, 5, v2
    dd 0xbf8700b1    ; 0a778: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_1)
    dd 0xd60b0007, 0x0409ff01, 0x00000300    ; 0a77c: v_mad_u32_u24 v7, v1, 0x300, v2
    dd 0xbe8200ff, 0x00007400    ; 0a788: s_mov_b32 s2, 0x7400
    dd 0xbfc00000    ; 0a790: s_wait_loadcnt 0x0
    dd 0xcf409002, 0x00070080, 0x026a0806    ; 0a794: v_dual_add_nc_u32 v6, s2, v7 :: v_dual_cndmask_b32 v2, 0, v8, vcc_lo
    dd 0xca521280, 0x03041480    ; 0a7a0: v_dual_cndmask_b32 v3, 0, v9 :: v_dual_cndmask_b32 v4, 0, v10
    dd 0xbf870002    ; 0a7a8: s_delay_alu instid0(VALU_DEP_2)
    dd 0xcf255080, 0x6a0b0088, 0x05000201    ; 0a7ac: v_dual_cndmask_b32 v1, 0, v11, vcc_lo :: v_dual_lshrrev_b32 v5, 8, v2
    dd 0xcf455088, 0x00020090, 0x09000208    ; 0a7b8: v_dual_lshlrev_b32 v8, 8, v2 :: v_dual_lshrrev_b32 v9, 16, v2
    dd 0xbe8200ff, 0x000000ff    ; 0a7c4: s_mov_b32 s2, 0xff
    dd 0xbf870483    ; 0a7cc: s_delay_alu instid0(VALU_DEP_3) | instid1(SALU_CYCLE_1)
    dd 0xcf552088, 0x00030002, 0x0240020a    ; 0a7d0: v_dual_lshrrev_b32 v10, 8, v3 :: v_dual_bitop2_b32 v2, s2, v2 bitop3:0x40
    dd 0xcf455088, 0x00030090, 0x0c00030b    ; 0a7dc: v_dual_lshlrev_b32 v11, 8, v3 :: v_dual_lshrrev_b32 v12, 16, v3
    dd 0xbe8200ff, 0x000000ff    ; 0a7e8: s_mov_b32 s2, 0xff
    dd 0xbf870009    ; 0a7f0: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf552088, 0x00040002, 0x0340030d    ; 0a7f4: v_dual_lshrrev_b32 v13, 8, v4 :: v_dual_bitop2_b32 v3, s2, v3 bitop3:0x40
    dd 0xcf455088, 0x00040090, 0x0f00040e    ; 0a800: v_dual_lshlrev_b32 v14, 8, v4 :: v_dual_lshrrev_b32 v15, 16, v4
    dd 0x362008ff, 0x000000ff    ; 0a80c: v_and_b32_e32 v16, 0xff, v4
    dd 0x360a0aff, 0x00ff0000    ; 0a814: v_and_b32_e32 v5, 0xff0000, v5
    dd 0xd6570002, 0x0409ff08, 0x00ff0000    ; 0a81c: v_and_or_b32 v2, v8, 0xff0000, v2
    dd 0x361414ff, 0x00ff0000    ; 0a828: v_and_b32_e32 v10, 0xff0000, v10
    dd 0xd6570004, 0x040dff0b, 0x00ff0000    ; 0a830: v_and_or_b32 v4, v11, 0xff0000, v3
    dd 0x36161aff, 0x00ff0000    ; 0a83c: v_and_b32_e32 v11, 0xff0000, v13
    dd 0xd6570008, 0x0441ff0e, 0x00ff0000    ; 0a844: v_and_or_b32 v8, v14, 0xff0000, v16
    dd 0xd6570003, 0x0415ff09, 0x000000ff    ; 0a850: v_and_or_b32 v3, v9, 0xff, v5
    dd 0xd6570005, 0x0429ff0c, 0x000000ff    ; 0a85c: v_and_or_b32 v5, v12, 0xff, v10
    dd 0xbf870004    ; 0a868: s_delay_alu instid0(VALU_DEP_4)
    dd 0xd6570009, 0x042dff0f, 0x000000ff    ; 0a86c: v_and_or_b32 v9, v15, 0xff, v11
    dd 0xbf881f9f    ; 0a878: s_wait_alu depctr_va_vdst(1)
    dd 0xdb7c7400, 0x00000207    ; 0a87c: ds_store_b128 v7, v[2:5] offset:29696
    dd 0xbf880f9f    ; 0a884: s_wait_alu depctr_va_vdst(0)
    dd 0xd9347410, 0x00000807    ; 0a888: ds_store_b64 v7, v[8:9] offset:29712
    dd 0x8c7e037e    ; 0a890: s_or_b32 exec_lo, exec_lo, s3
    dd 0xbe820080    ; 0a894: s_mov_b32 s2, 0
    dd 0xbf870009    ; 0a898: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b6a027e    ; 0a89c: s_and_b32 vcc_lo, exec_lo, s2
    dd 0xbfa3007d    ; 0a8a0: s_cbranch_vccz 125
    dd 0xbe83007e    ; 0a8a4: s_mov_b32 s3, exec_lo
    dd 0x7d98000e    ; 0a8a8: v_cmpx_gt_u32_e32 s14, v0
    dd 0xbfa50079    ; 0a8ac: s_cbranch_execz 121
    dd 0x7c98000d    ; 0a8b0: v_cmp_gt_u32_e32 vcc_lo, s13, v0
    dd 0xbf88ff83    ; 0a8b4: s_wait_alu depctr_vm_vsrc(0)
    dd 0x30020082    ; 0a8b8: v_lshlrev_b32_e32 v1, 2, v0
    dd 0xbe82650c    ; 0a8bc: s_cvt_f32_u32 s2, s12
    dd 0x81840c80    ; 0a8c0: s_sub_co_i32 s4, 0, s12
    dd 0x8c057e05    ; 0a8c4: s_or_b32 s5, s5, exec_lo
    dd 0xbf8700a9    ; 0a8c8: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd6840002, 0x02010002    ; 0a8cc: v_s_rcp_f32 s2, s2
    dd 0x02020280    ; 0a8d4: v_cndmask_b32_e32 v1, 0, v1, vcc_lo
    dd 0x30020282    ; 0a8d8: v_lshlrev_b32_e32 v1, 2, v1
    dd 0xbf8705d5    ; 0a8dc: s_delay_alu instid0(TRANS32_DEP_1) | instskip(SKIP_4) | instid1(SALU_CYCLE_3)
    dd 0xa202ff02, 0x4f7ffffe    ; 0a8e0: s_mul_f32 s2, s2, 0x4f7ffffe
    dd 0xbfc00000    ; 0a8e8: s_wait_loadcnt 0x0
    dd 0xbf880f9f    ; 0a8ec: s_wait_alu depctr_va_vdst(0)
    dd 0xee05c00a, 0x00000002, 0x00000001    ; 0a8f0: global_load_b128 v[2:5], v1, s[10:11]
    dd 0xbe826702    ; 0a8fc: s_cvt_u32_f32 s2, s2
    dd 0x96040204    ; 0a900: s_mul_i32 s4, s4, s2
    dd 0xbf870499    ; 0a904: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x96840402    ; 0a908: s_mul_hi_u32 s4, s2, s4
    dd 0x81020402    ; 0a90c: s_add_co_i32 s2, s2, s4
    dd 0xbfc50000    ; 0a910: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 0a914: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd72d0001, 0x02000500    ; 0a918: v_mul_hi_u32 v1, v0, s2
    dd 0xbf870091    ; 0a920: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd72c0006, 0x02001901    ; 0a924: v_mul_lo_u32 v6, v1, s12
    dd 0xcf414081, 0x00010100, 0x06000607    ; 0a92c: v_dual_add_nc_u32 v7, 1, v1 :: v_dual_sub_nc_u32 v6, v0, v6
    dd 0xbf8700a1    ; 0a938: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd44b0002, 0x02020c0c    ; 0a93c: v_cmp_le_u32_e64 s2, s12, v6
    dd 0x4e100c0c    ; 0a944: v_subrev_nc_u32_e32 v8, s12, v6
    dd 0xcf249101, 0x02070106, 0x06020801    ; 0a948: v_dual_cndmask_b32 v1, v1, v7, s2 :: v_dual_cndmask_b32 v6, v6, v8, s2
    dd 0xbf870111    ; 0a954: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x4a0e0281    ; 0a958: v_add_nc_u32_e32 v7, 1, v1
    dd 0xd44b0002, 0x02020c0c    ; 0a95c: v_cmp_le_u32_e64 s2, s12, v6
    dd 0x4e100c0c    ; 0a964: v_subrev_nc_u32_e32 v8, s12, v6
    dd 0xbf870091    ; 0a968: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf249101, 0x02070106, 0x06020801    ; 0a96c: v_dual_cndmask_b32 v1, v1, v7, s2 :: v_dual_cndmask_b32 v6, v6, v8, s2
    dd 0x300c0c85    ; 0a978: v_lshlrev_b32_e32 v6, 5, v6
    dd 0xbf8700b1    ; 0a97c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_1)
    dd 0xd60b0007, 0x0419ff01, 0x00000300    ; 0a980: v_mad_u32_u24 v7, v1, 0x300, v6
    dd 0xbe8200ff, 0x00007400    ; 0a98c: s_mov_b32 s2, 0x7400
    dd 0xbfc00000    ; 0a994: s_wait_loadcnt 0x0
    dd 0xcf409002, 0x00070080, 0x026a0206    ; 0a998: v_dual_add_nc_u32 v6, s2, v7 :: v_dual_cndmask_b32 v2, 0, v2, vcc_lo
    dd 0xca520680, 0x03040880    ; 0a9a4: v_dual_cndmask_b32 v3, 0, v3 :: v_dual_cndmask_b32 v4, 0, v4
    dd 0xbf870002    ; 0a9ac: s_delay_alu instid0(VALU_DEP_2)
    dd 0xcf255080, 0x6a050088, 0x05000201    ; 0a9b0: v_dual_cndmask_b32 v1, 0, v5, vcc_lo :: v_dual_lshrrev_b32 v5, 8, v2
    dd 0xcf455088, 0x00020090, 0x09000208    ; 0a9bc: v_dual_lshlrev_b32 v8, 8, v2 :: v_dual_lshrrev_b32 v9, 16, v2
    dd 0xbe8200ff, 0x000000ff    ; 0a9c8: s_mov_b32 s2, 0xff
    dd 0xbf870483    ; 0a9d0: s_delay_alu instid0(VALU_DEP_3) | instid1(SALU_CYCLE_1)
    dd 0xcf552088, 0x00030002, 0x0240020a    ; 0a9d4: v_dual_lshrrev_b32 v10, 8, v3 :: v_dual_bitop2_b32 v2, s2, v2 bitop3:0x40
    dd 0xcf455088, 0x00030090, 0x0c00030b    ; 0a9e0: v_dual_lshlrev_b32 v11, 8, v3 :: v_dual_lshrrev_b32 v12, 16, v3
    dd 0xbe8200ff, 0x000000ff    ; 0a9ec: s_mov_b32 s2, 0xff
    dd 0xbf870009    ; 0a9f4: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf552088, 0x00040002, 0x0340030d    ; 0a9f8: v_dual_lshrrev_b32 v13, 8, v4 :: v_dual_bitop2_b32 v3, s2, v3 bitop3:0x40
    dd 0xcf455088, 0x00040090, 0x0f00040e    ; 0aa04: v_dual_lshlrev_b32 v14, 8, v4 :: v_dual_lshrrev_b32 v15, 16, v4
    dd 0x362008ff, 0x000000ff    ; 0aa10: v_and_b32_e32 v16, 0xff, v4
    dd 0x360a0aff, 0x00ff0000    ; 0aa18: v_and_b32_e32 v5, 0xff0000, v5
    dd 0xd6570002, 0x0409ff08, 0x00ff0000    ; 0aa20: v_and_or_b32 v2, v8, 0xff0000, v2
    dd 0x361414ff, 0x00ff0000    ; 0aa2c: v_and_b32_e32 v10, 0xff0000, v10
    dd 0xd6570004, 0x040dff0b, 0x00ff0000    ; 0aa34: v_and_or_b32 v4, v11, 0xff0000, v3
    dd 0x36161aff, 0x00ff0000    ; 0aa40: v_and_b32_e32 v11, 0xff0000, v13
    dd 0xd6570008, 0x0441ff0e, 0x00ff0000    ; 0aa48: v_and_or_b32 v8, v14, 0xff0000, v16
    dd 0xd6570003, 0x0415ff09, 0x000000ff    ; 0aa54: v_and_or_b32 v3, v9, 0xff, v5
    dd 0xd6570005, 0x0429ff0c, 0x000000ff    ; 0aa60: v_and_or_b32 v5, v12, 0xff, v10
    dd 0xbf870004    ; 0aa6c: s_delay_alu instid0(VALU_DEP_4)
    dd 0xd6570009, 0x042dff0f, 0x000000ff    ; 0aa70: v_and_or_b32 v9, v15, 0xff, v11
    dd 0xbf881f9f    ; 0aa7c: s_wait_alu depctr_va_vdst(1)
    dd 0xdb7c7400, 0x00000207    ; 0aa80: ds_store_b128 v7, v[2:5] offset:29696
    dd 0xbf880f9f    ; 0aa88: s_wait_alu depctr_va_vdst(0)
    dd 0xd9347410, 0x00000807    ; 0aa8c: ds_store_b64 v7, v[8:9] offset:29712
    dd 0x8c7e037e    ; 0aa94: s_or_b32 exec_lo, exec_lo, s3
    dd 0xbe822005    ; 0aa98: s_and_saveexec_b32 s2, s5
    dd 0xbfa50017    ; 0aa9c: s_cbranch_execz 23
    dd 0xbfc00000    ; 0aaa0: s_wait_loadcnt 0x0
    dd 0xbf88ff83    ; 0aaa4: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf455088, 0x00010090, 0x03000102    ; 0aaa8: v_dual_lshlrev_b32 v2, 8, v1 :: v_dual_lshrrev_b32 v3, 16, v1
    dd 0xbe8300ff, 0x000000ff    ; 0aab4: s_mov_b32 s3, 0xff
    dd 0xbf870099    ; 0aabc: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf552088, 0x00010003, 0x01400104    ; 0aac0: v_dual_lshrrev_b32 v4, 8, v1 :: v_dual_bitop2_b32 v1, s3, v1 bitop3:0x40
    dd 0x360808ff, 0x00ff0000    ; 0aacc: v_and_b32_e32 v4, 0xff0000, v4
    dd 0xbf870112    ; 0aad4: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd6570001, 0x0405ff02, 0x00ff0000    ; 0aad8: v_and_or_b32 v1, v2, 0xff0000, v1
    dd 0xd6570002, 0x0411ff03, 0x000000ff    ; 0aae4: v_and_or_b32 v2, v3, 0xff, v4
    dd 0xbf880f9f    ; 0aaf0: s_wait_alu depctr_va_vdst(0)
    dd 0xd8380706, 0x00020106    ; 0aaf4: ds_store_2addr_b32 v6, v1, v2 offset0:6 offset1:7
    dd 0x8c7e027e    ; 0aafc: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbfc60000    ; 0ab00: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 0ab04: s_barrier_signal -1
    dd 0x8502813d    ; 0ab08: s_lshr_b32 s2, s61, 1
    dd 0xbf94ffff    ; 0ab0c: s_barrier_wait 0xffff
    dd 0xbe8c007e    ; 0ab10: s_mov_b32 s12, exec_lo
    dd 0x7d980002    ; 0ab14: v_cmpx_gt_u32_e32 s2, v0
    dd 0xbfa500ad    ; 0ab18: s_cbranch_execz 173
    dd 0xbf02803c    ; 0ab1c: s_cmp_gt_i32 s60, 0
    dd 0xbf88ff83    ; 0ab20: s_wait_alu depctr_vm_vsrc(0)
    dd 0x30020082    ; 0ab24: v_lshlrev_b32_e32 v1, 2, v0
    dd 0x980280c1    ; 0ab28: s_cselect_b32 s2, -1, 0
    dd 0x8b6a217e    ; 0ab2c: s_and_b32 vcc_lo, exec_lo, s33
    dd 0xbfa3004e    ; 0ab30: s_cbranch_vccz 78
    dd 0x8b027e02    ; 0ab34: s_and_b32 s2, s2, exec_lo
    dd 0xbfa10081    ; 0ab38: s_cbranch_scc0 129
    dd 0x810dc744    ; 0ab3c: s_add_co_i32 s13, s68, -7
    dd 0x810ec644    ; 0ab40: s_add_co_i32 s14, s68, -6
    dd 0x810fc544    ; 0ab44: s_add_co_i32 s15, s68, -5
    dd 0x8110c444    ; 0ab48: s_add_co_i32 s16, s68, -4
    dd 0x8111c344    ; 0ab4c: s_add_co_i32 s17, s68, -3
    dd 0x8112c244    ; 0ab50: s_add_co_i32 s18, s68, -2
    dd 0xbfc00000    ; 0ab54: s_wait_loadcnt 0x0
    dd 0x7e080280    ; 0ab58: v_mov_b32_e32 v4, 0
    dd 0x8113c144    ; 0ab5c: s_add_co_i32 s19, s68, -1
    dd 0x7e040280    ; 0ab60: v_mov_b32_e32 v2, 0
    dd 0xbe940080    ; 0ab64: s_mov_b32 s20, 0
    dd 0x7e060301    ; 0ab68: v_mov_b32_e32 v3, v1
    dd 0xbf061444    ; 0ab6c: s_cmp_eq_u32 s68, s20
    dd 0xbf880f9f    ; 0ab70: s_wait_alu depctr_va_vdst(0)
    dd 0xd8e07774, 0x06000003    ; 0ab74: ds_load_2addr_stride64_b32 v[6:7], v3 offset0:116 offset1:119
    dd 0x986a80c1    ; 0ab7c: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf061413    ; 0ab80: s_cmp_eq_u32 s19, s20
    dd 0x02180504    ; 0ab84: v_cndmask_b32_e32 v12, v4, v2, vcc_lo
    dd 0x986a80c1    ; 0ab88: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf061412    ; 0ab8c: s_cmp_eq_u32 s18, s20
    dd 0xbf880f9f    ; 0ab90: s_wait_alu depctr_va_vdst(0)
    dd 0xd8e07d7a, 0x04000003    ; 0ab94: ds_load_2addr_stride64_b32 v[4:5], v3 offset0:122 offset1:125
    dd 0x980280c1    ; 0ab9c: s_cselect_b32 s2, -1, 0
    dd 0xbf061411    ; 0aba0: s_cmp_eq_u32 s17, s20
    dd 0xd8e08380, 0x08000003    ; 0aba4: ds_load_2addr_stride64_b32 v[8:9], v3 offset0:128 offset1:131
    dd 0x980380c1    ; 0abac: s_cselect_b32 s3, -1, 0
    dd 0xbf061410    ; 0abb0: s_cmp_eq_u32 s16, s20
    dd 0xd8e08986, 0x0a000003    ; 0abb4: ds_load_2addr_stride64_b32 v[10:11], v3 offset0:134 offset1:137
    dd 0xbf88ff83    ; 0abbc: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a0606ff, 0x00001800    ; 0abc0: v_add_nc_u32_e32 v3, 0x1800, v3
    dd 0x980480c1    ; 0abc8: s_cselect_b32 s4, -1, 0
    dd 0xbf06140f    ; 0abcc: s_cmp_eq_u32 s15, s20
    dd 0x980580c1    ; 0abd0: s_cselect_b32 s5, -1, 0
    dd 0xbf06140e    ; 0abd4: s_cmp_eq_u32 s14, s20
    dd 0xbfc60003    ; 0abd8: s_wait_dscnt 0x3
    dd 0x4a040506    ; 0abdc: v_add_nc_u32_e32 v2, v6, v2
    dd 0x980680c1    ; 0abe0: s_cselect_b32 s6, -1, 0
    dd 0xbf06140d    ; 0abe4: s_cmp_eq_u32 s13, s20
    dd 0x980780c1    ; 0abe8: s_cselect_b32 s7, -1, 0
    dd 0xbf8704a1    ; 0abec: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf25010c, 0x6a020107, 0x02000206    ; 0abf0: v_dual_cndmask_b32 v6, v12, v2, vcc_lo :: v_dual_add_nc_u32 v2, v7, v2
    dd 0x81148814    ; 0abfc: s_add_co_i32 s20, s20, 8
    dd 0xbf0a4a14    ; 0ac00: s_cmp_lt_u32 s20, s74
    dd 0xbfc60002    ; 0ac04: s_wait_dscnt 0x2
    dd 0xbf870091    ; 0ac08: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf250106, 0x02020104, 0x02000206    ; 0ac0c: v_dual_cndmask_b32 v6, v6, v2, s2 :: v_dual_add_nc_u32 v2, v4, v2
    dd 0xcf250106, 0x03020105, 0x02000204    ; 0ac18: v_dual_cndmask_b32 v4, v6, v2, s3 :: v_dual_add_nc_u32 v2, v5, v2
    dd 0xbf8700b1    ; 0ac24: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_1)
    dd 0xd5010004, 0x00120504    ; 0ac28: v_cndmask_b32_e64 v4, v4, v2, s4
    dd 0xbfc60001    ; 0ac30: s_wait_dscnt 0x1
    dd 0x4a040508    ; 0ac34: v_add_nc_u32_e32 v2, v8, v2
    dd 0xcf250104, 0x05020109, 0x02000204    ; 0ac38: v_dual_cndmask_b32 v4, v4, v2, s5 :: v_dual_add_nc_u32 v2, v9, v2
    dd 0xbfc60000    ; 0ac44: s_wait_dscnt 0x0
    dd 0xbf870091    ; 0ac48: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf250104, 0x0602010a, 0x02000204    ; 0ac4c: v_dual_cndmask_b32 v4, v4, v2, s6 :: v_dual_add_nc_u32 v2, v10, v2
    dd 0xcf250104, 0x0702010b, 0x02000204    ; 0ac58: v_dual_cndmask_b32 v4, v4, v2, s7 :: v_dual_add_nc_u32 v2, v11, v2
    dd 0xbfa2ffc1    ; 0ac64: s_cbranch_scc1 65473
    dd 0xbfa00039    ; 0ac68: s_branch 57
    dd 0xbfc00000    ; 0ac6c: s_wait_loadcnt 0x0
    dd 0x7e040280    ; 0ac70: v_mov_b32_e32 v2, 0
    dd 0x8b027e02    ; 0ac74: s_and_b32 s2, s2, exec_lo
    dd 0xbfa10038    ; 0ac78: s_cbranch_scc0 56
    dd 0xbe820080    ; 0ac7c: s_mov_b32 s2, 0
    dd 0xbf8704a9    ; 0ac80: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xd6350003, 0x0405fe02, 0x00000300    ; 0ac84: v_mad_u32 v3, s2, 0x300, v1
    dd 0x81028802    ; 0ac90: s_add_co_i32 s2, s2, 8
    dd 0xbf0a4a02    ; 0ac94: s_cmp_lt_u32 s2, s74
    dd 0xbf880f9f    ; 0ac98: s_wait_alu depctr_va_vdst(0)
    dd 0xd8e07774, 0x04000003    ; 0ac9c: ds_load_2addr_stride64_b32 v[4:5], v3 offset0:116 offset1:119
    dd 0xd8e07d7a, 0x06000003    ; 0aca4: ds_load_2addr_stride64_b32 v[6:7], v3 offset0:122 offset1:125
    dd 0xd8e08380, 0x08000003    ; 0acac: ds_load_2addr_stride64_b32 v[8:9], v3 offset0:128 offset1:131
    dd 0xd8e08986, 0x0a000003    ; 0acb4: ds_load_2addr_stride64_b32 v[10:11], v3 offset0:134 offset1:137
    dd 0xbfc60003    ; 0acbc: s_wait_dscnt 0x3
    dd 0x4a080504    ; 0acc0: v_add_nc_u32_e32 v4, v4, v2
    dd 0xbf880f9f    ; 0acc4: s_wait_alu depctr_va_vdst(0)
    dd 0xd83c7774, 0x00040203    ; 0acc8: ds_store_2addr_stride64_b32 v3, v2, v4 offset0:116 offset1:119
    dd 0xbf88ff83    ; 0acd0: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a040905    ; 0acd4: v_add_nc_u32_e32 v2, v5, v4
    dd 0xbfc60003    ; 0acd8: s_wait_dscnt 0x3
    dd 0xbf870001    ; 0acdc: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4a080506    ; 0ace0: v_add_nc_u32_e32 v4, v6, v2
    dd 0xbf880f9f    ; 0ace4: s_wait_alu depctr_va_vdst(0)
    dd 0xd83c7d7a, 0x00040203    ; 0ace8: ds_store_2addr_stride64_b32 v3, v2, v4 offset0:122 offset1:125
    dd 0xbf88ff83    ; 0acf0: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a040907    ; 0acf4: v_add_nc_u32_e32 v2, v7, v4
    dd 0xbfc60003    ; 0acf8: s_wait_dscnt 0x3
    dd 0xbf870001    ; 0acfc: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4a080508    ; 0ad00: v_add_nc_u32_e32 v4, v8, v2
    dd 0xbf880f9f    ; 0ad04: s_wait_alu depctr_va_vdst(0)
    dd 0xd83c8380, 0x00040203    ; 0ad08: ds_store_2addr_stride64_b32 v3, v2, v4 offset0:128 offset1:131
    dd 0xbf88ff83    ; 0ad10: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a040909    ; 0ad14: v_add_nc_u32_e32 v2, v9, v4
    dd 0xbfc60003    ; 0ad18: s_wait_dscnt 0x3
    dd 0xbf870001    ; 0ad1c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4a08050a    ; 0ad20: v_add_nc_u32_e32 v4, v10, v2
    dd 0xbf880f9f    ; 0ad24: s_wait_alu depctr_va_vdst(0)
    dd 0xd83c8986, 0x00040203    ; 0ad28: ds_store_2addr_stride64_b32 v3, v2, v4 offset0:134 offset1:137
    dd 0xbf88ff83    ; 0ad30: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a04090b    ; 0ad34: v_add_nc_u32_e32 v2, v11, v4
    dd 0xbfa2ffd1    ; 0ad38: s_cbranch_scc1 65489
    dd 0xbfa00007    ; 0ad3c: s_branch 7
    dd 0xbfc00000    ; 0ad40: s_wait_loadcnt 0x0
    dd 0xcf208080, 0x00000080, 0x04000002    ; 0ad44: v_dual_mov_b32 v2, 0 :: v_dual_mov_b32 v4, 0
    dd 0xbf880f9f    ; 0ad50: s_wait_alu depctr_va_vdst(0)
    dd 0xd8347400, 0x00000401    ; 0ad54: ds_store_b32 v1, v4 offset:29696
    dd 0xbe8200ff, 0x0000ffff    ; 0ad5c: s_mov_b32 s2, 0xffff
    dd 0xbf88ff83    ; 0ad64: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf452082, 0x00000002, 0x03400201    ; 0ad68: v_dual_lshlrev_b32 v1, 2, v0 :: v_dual_bitop2_b32 v3, s2, v2 bitop3:0x40
    dd 0xbe8200ff, 0x00013400    ; 0ad74: s_mov_b32 s2, 0x13400
    dd 0xbf870481    ; 0ad7c: s_delay_alu instid0(VALU_DEP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf552090, 0x00020002, 0x05540104    ; 0ad80: v_dual_lshrrev_b32 v4, 16, v2 :: v_dual_bitop2_b32 v5, s2, v1 bitop3:0x54
    dd 0x4a0202ff, 0x00013700    ; 0ad8c: v_add_nc_u32_e32 v1, 0x13700, v1
    dd 0xbf8700d2    ; 0ad94: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_4) | instid1(VALU_DEP_1)
    dd 0xcf41008f, 0x0004008f, 0x03000304    ; 0ad98: v_dual_add_nc_u32 v4, 15, v4 :: v_dual_add_nc_u32 v3, 15, v3
    dd 0xbf882f9f    ; 0ada4: s_wait_alu depctr_va_vdst(2)
    dd 0xd8340000, 0x00000205    ; 0ada8: ds_store_b32 v5, v2
    dd 0xbf88ff83    ; 0adb0: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf555084, 0x00040084, 0x03000302    ; 0adb4: v_dual_lshrrev_b32 v2, 4, v4 :: v_dual_lshrrev_b32 v3, 4, v3
    dd 0x7f063902    ; 0adc0: v_mov_b16_e32 v3.h, v2.l
    dd 0xbf880f9f    ; 0adc4: s_wait_alu depctr_va_vdst(0)
    dd 0xd8340000, 0x00000301    ; 0adc8: ds_store_b32 v1, v3
    dd 0x8c7e0c7e    ; 0add0: s_or_b32 exec_lo, exec_lo, s12
    dd 0xbfc60000    ; 0add4: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 0add8: s_barrier_signal -1
    dd 0xbe870080    ; 0addc: s_mov_b32 s7, 0
    dd 0xbf068044    ; 0ade0: s_cmp_eq_u32 s68, 0
    dd 0xbe8200c1    ; 0ade4: s_mov_b32 s2, -1
    dd 0x980380c1    ; 0ade8: s_cselect_b32 s3, -1, 0
    dd 0x8d04c121    ; 0adec: s_xor_b32 s4, s33, -1
    dd 0x8b6a1a7e    ; 0adf0: s_and_b32 vcc_lo, exec_lo, s26
    dd 0x8c0c0403    ; 0adf4: s_or_b32 s12, s3, s4
    dd 0xbf94ffff    ; 0adf8: s_barrier_wait 0xffff
    dd 0xbfa402e3    ; 0adfc: s_cbranch_vccnz 739
    dd 0x8b6a027e    ; 0ae00: s_and_b32 vcc_lo, exec_lo, s2
    dd 0xbfa300b1    ; 0ae04: s_cbranch_vccz 177
    dd 0xd44c0002, 0x020200a0    ; 0ae08: v_cmp_gt_u32_e64 s2, 32, v0
    dd 0x8b6a2a7e    ; 0ae10: s_and_b32 vcc_lo, exec_lo, s42
    dd 0xbfa407e5    ; 0ae14: s_cbranch_vccnz 2021
    dd 0xbfa500ac    ; 0ae18: s_cbranch_execz 172
    dd 0xbe862002    ; 0ae1c: s_and_saveexec_b32 s6, s2
    dd 0xbfa500a9    ; 0ae20: s_cbranch_execz 169
    dd 0xbf88ff83    ; 0ae24: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd60b0001, 0x03fd3100, 0x00013700    ; 0ae28: v_mad_u32_u24 v1, v0, 24, 0x13700
    dd 0xbfc00000    ; 0ae34: s_wait_loadcnt 0x0
    dd 0x30040082    ; 0ae38: v_lshlrev_b32_e32 v2, 2, v0
    dd 0x7c920081    ; 0ae3c: v_cmp_lt_u32_e32 vcc_lo, 1, v0
    dd 0xd4490002, 0x02020083    ; 0ae40: v_cmp_lt_u32_e64 s2, 3, v0
    dd 0xd4490003, 0x02020087    ; 0ae48: v_cmp_lt_u32_e64 s3, 7, v0
    dd 0xd4490004, 0x0202008f    ; 0ae50: v_cmp_lt_u32_e64 s4, 15, v0
    dd 0xd60b0008, 0x03fd3100, 0x00013a00    ; 0ae58: v_mad_u32_u24 v8, v0, 24, 0x13a00
    dd 0xd44a0005, 0x0202009f    ; 0ae64: v_cmp_eq_u32_e64 s5, 31, v0
    dd 0x4a0604ff, 0x0000007c    ; 0ae6c: v_add_nc_u32_e32 v3, 0x7c, v2
    dd 0x4a0804ff, 0x00000078    ; 0ae74: v_add_nc_u32_e32 v4, 0x78, v2
    dd 0x4a0a04ff, 0x00000070    ; 0ae7c: v_add_nc_u32_e32 v5, 0x70, v2
    dd 0xbe8d00ff, 0x00000060    ; 0ae84: s_mov_b32 s13, 0x60
    dd 0xbf870249    ; 0ae8c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_3) | instid1(VALU_DEP_4)
    dd 0xcf41200d, 0x000200c0, 0x09140206    ; 0ae90: v_dual_add_nc_u32 v6, s13, v2 :: v_dual_bitop2_b32 v9, 64, v2 bitop3:0x14
    dd 0x361406ff, 0x0000007c    ; 0ae9c: v_and_b32_e32 v10, 0x7c, v3
    dd 0x361608ff, 0x0000007c    ; 0aea4: v_and_b32_e32 v11, 0x7c, v4
    dd 0x36180aff, 0x0000007c    ; 0aeac: v_and_b32_e32 v12, 0x7c, v5
    dd 0x361a0cff, 0x0000007c    ; 0aeb4: v_and_b32_e32 v13, 0x7c, v6
    dd 0xbf881f9f    ; 0aebc: s_wait_alu depctr_va_vdst(1)
    dd 0xd9dc0100, 0x02000001    ; 0aec0: ds_load_2addr_b64 v[2:5], v1 offset1:1
    dd 0xbf880f9f    ; 0aec8: s_wait_alu depctr_va_vdst(0)
    dd 0xd9d80010, 0x06000001    ; 0aecc: ds_load_b64 v[6:7], v1 offset:16
    dd 0x91077e07    ; 0aed4: s_and_not1_b32 s7, s7, exec_lo
    dd 0x8b050c05    ; 0aed8: s_and_b32 s5, s5, s12
    dd 0xbf870009    ; 0aedc: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8c070507    ; 0aee0: s_or_b32 s7, s7, s5
    dd 0xbfc60001    ; 0aee4: s_wait_dscnt 0x1
    dd 0xbf88ff83    ; 0aee8: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf555090, 0x00020090, 0x0e000301    ; 0aeec: v_dual_lshrrev_b32 v1, 16, v2 :: v_dual_lshrrev_b32 v14, 16, v3
    dd 0xcf555090, 0x00040090, 0x1000050f    ; 0aef8: v_dual_lshrrev_b32 v15, 16, v4 :: v_dual_lshrrev_b32 v16, 16, v5
    dd 0x362204ff, 0x0000ffff    ; 0af04: v_and_b32_e32 v17, 0xffff, v2
    dd 0x360606ff, 0x0000ffff    ; 0af0c: v_and_b32_e32 v3, 0xffff, v3
    dd 0x360808ff, 0x0000ffff    ; 0af14: v_and_b32_e32 v4, 0xffff, v4
    dd 0xbe8500ff, 0x0000ffff    ; 0af1c: s_mov_b32 s5, 0xffff
    dd 0xbfc60000    ; 0af24: s_wait_dscnt 0x0
    dd 0xcf552090, 0x00060005, 0x05400512    ; 0af28: v_dual_lshrrev_b32 v18, 16, v6 :: v_dual_bitop2_b32 v5, s5, v5 bitop3:0x40
    dd 0xbe8500ff, 0x0000ffff    ; 0af34: s_mov_b32 s5, 0xffff
    dd 0xbf8704a9    ; 0af3c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf552090, 0x00070005, 0x06400613    ; 0af40: v_dual_lshrrev_b32 v19, 16, v7 :: v_dual_bitop2_b32 v6, s5, v6 bitop3:0x40
    dd 0xbe8500ff, 0x0000ffff    ; 0af4c: s_mov_b32 s5, 0xffff
    dd 0xcf412101, 0x00110005, 0x07400711    ; 0af54: v_dual_add_nc_u32 v17, v1, v17 :: v_dual_bitop2_b32 v7, s5, v7 bitop3:0x40
    dd 0xbf870091    ; 0af60: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a060711    ; 0af64: v_add_nc_u32_e32 v3, v17, v3
    dd 0x4a1c1d03    ; 0af68: v_add_nc_u32_e32 v14, v3, v14
    dd 0xbf870091    ; 0af6c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a08090e    ; 0af70: v_add_nc_u32_e32 v4, v14, v4
    dd 0x4a1e1f04    ; 0af74: v_add_nc_u32_e32 v15, v4, v15
    dd 0xbf870091    ; 0af78: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a0a0b0f    ; 0af7c: v_add_nc_u32_e32 v5, v15, v5
    dd 0x4a202105    ; 0af80: v_add_nc_u32_e32 v16, v5, v16
    dd 0xbf870091    ; 0af84: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a0c0d10    ; 0af88: v_add_nc_u32_e32 v6, v16, v6
    dd 0x4a242506    ; 0af8c: v_add_nc_u32_e32 v18, v6, v18
    dd 0xbf870091    ; 0af90: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a0e0f12    ; 0af94: v_add_nc_u32_e32 v7, v18, v7
    dd 0x4a262707    ; 0af98: v_add_nc_u32_e32 v19, v7, v19
    dd 0xbf880f9f    ; 0af9c: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x0100130a    ; 0afa0: ds_bpermute_b32 v1, v10, v19
    dd 0xbfc60000    ; 0afa8: s_wait_dscnt 0x0
    dd 0xd5010001, 0x00010101    ; 0afac: v_cndmask_b32_e64 v1, v1, 0, s0
    dd 0xbf870001    ; 0afb4: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4a022701    ; 0afb8: v_add_nc_u32_e32 v1, v1, v19
    dd 0xbf880f83    ; 0afbc: s_wait_alu depctr_va_vdst(0) depctr_vm_vsrc(0)
    dd 0xdacc0000, 0x0a00010b    ; 0afc0: ds_bpermute_b32 v10, v11, v1
    dd 0xbfc60000    ; 0afc8: s_wait_dscnt 0x0
    dd 0x02141480    ; 0afcc: v_cndmask_b32_e32 v10, 0, v10, vcc_lo
    dd 0xbf88ff83    ; 0afd0: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870001    ; 0afd4: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4a02030a    ; 0afd8: v_add_nc_u32_e32 v1, v10, v1
    dd 0xbf880f9f    ; 0afdc: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x0a00010c    ; 0afe0: ds_bpermute_b32 v10, v12, v1
    dd 0xbfc60000    ; 0afe8: s_wait_dscnt 0x0
    dd 0xd501000a, 0x000a1480    ; 0afec: v_cndmask_b32_e64 v10, 0, v10, s2
    dd 0xbf88ff83    ; 0aff4: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870001    ; 0aff8: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4a02030a    ; 0affc: v_add_nc_u32_e32 v1, v10, v1
    dd 0xbf880f9f    ; 0b000: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x0a00010d    ; 0b004: ds_bpermute_b32 v10, v13, v1
    dd 0xbfc60000    ; 0b00c: s_wait_dscnt 0x0
    dd 0xd501000a, 0x000e1480    ; 0b010: v_cndmask_b32_e64 v10, 0, v10, s3
    dd 0xbf88ff83    ; 0b018: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870001    ; 0b01c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4a02030a    ; 0b020: v_add_nc_u32_e32 v1, v10, v1
    dd 0xbf880f9f    ; 0b024: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x09000109    ; 0b028: ds_bpermute_b32 v9, v9, v1
    dd 0xbfc60000    ; 0b030: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 0b034: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd5010009, 0x00121280    ; 0b038: v_cndmask_b32_e64 v9, 0, v9, s4
    dd 0xbf870091    ; 0b040: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a020309    ; 0b044: v_add_nc_u32_e32 v1, v9, v1
    dd 0x4c122701    ; 0b048: v_sub_nc_u32_e32 v9, v1, v19
    dd 0xbf870111    ; 0b04c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd7034002, 0x02021302    ; 0b050: v_add_nc_u16 v2.h, v2.l, v9.l op_sel:[0,0,1]
    dd 0xcf410109, 0x00110109, 0x0300030a    ; 0b058: v_dual_add_nc_u32 v10, v9, v17 :: v_dual_add_nc_u32 v3, v9, v3
    dd 0xcf410109, 0x000e0109, 0x0400040b    ; 0b064: v_dual_add_nc_u32 v11, v9, v14 :: v_dual_add_nc_u32 v4, v9, v4
    dd 0x4a181f09    ; 0b070: v_add_nc_u32_e32 v12, v9, v15
    dd 0x7e043909    ; 0b074: v_mov_b16_e32 v2.l, v9.l
    dd 0x4a0a0b09    ; 0b078: v_add_nc_u32_e32 v5, v9, v5
    dd 0x7f143903    ; 0b07c: v_mov_b16_e32 v10.h, v3.l
    dd 0x4a062109    ; 0b080: v_add_nc_u32_e32 v3, v9, v16
    dd 0x7f163904    ; 0b084: v_mov_b16_e32 v11.h, v4.l
    dd 0x4a080d09    ; 0b088: v_add_nc_u32_e32 v4, v9, v6
    dd 0x7f183905    ; 0b08c: v_mov_b16_e32 v12.h, v5.l
    dd 0xcf410109, 0x00120109, 0x06000705    ; 0b090: v_dual_add_nc_u32 v5, v9, v18 :: v_dual_add_nc_u32 v6, v9, v7
    dd 0xbf883f9f    ; 0b09c: s_wait_alu depctr_va_vdst(3)
    dd 0xd8380201, 0x000b0a08    ; 0b0a0: ds_store_2addr_b32 v8, v10, v11 offset0:1 offset1:2
    dd 0x7f063904    ; 0b0a8: v_mov_b16_e32 v3.h, v4.l
    dd 0x7f0a3906    ; 0b0ac: v_mov_b16_e32 v5.h, v6.l
    dd 0xbf881f9f    ; 0b0b0: s_wait_alu depctr_va_vdst(1)
    dd 0xd8380403, 0x00030c08    ; 0b0b4: ds_store_2addr_b32 v8, v12, v3 offset0:3 offset1:4
    dd 0xbf880f9f    ; 0b0bc: s_wait_alu depctr_va_vdst(0)
    dd 0xd8380500, 0x00050208    ; 0b0c0: ds_store_2addr_b32 v8, v2, v5 offset1:5
    dd 0x8c7e067e    ; 0b0c8: s_or_b32 exec_lo, exec_lo, s6
    dd 0xbe822007    ; 0b0cc: s_and_saveexec_b32 s2, s7
    dd 0xbfa50009    ; 0b0d0: s_cbranch_execz 9
    dd 0xbfc00000    ; 0b0d4: s_wait_loadcnt 0x0
    dd 0xbf88ff83    ; 0b0d8: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e040280    ; 0b0dc: v_mov_b32_e32 v2, 0
    dd 0x7c9c023f    ; 0b0e0: v_cmp_ge_u32_e32 vcc_lo, s63, v1
    dd 0x020202c1    ; 0b0e4: v_cndmask_b32_e32 v1, -1, v1, vcc_lo
    dd 0xbf880f9f    ; 0b0e8: s_wait_alu depctr_va_vdst(0)
    dd 0xee068040, 0x00800000, 0x00000002    ; 0b0ec: global_store_b32 v2, v1, s[64:65]
    dd 0xbfc50000    ; 0b0f8: s_wait_xcnt 0x0
    dd 0x8c7e027e    ; 0b0fc: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbfc60000    ; 0b100: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 0b104: s_barrier_signal -1
    dd 0x8405813d    ; 0b108: s_lshl_b32 s5, s61, 1
    dd 0xbf870009    ; 0b10c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8104ff05, 0x000139fe    ; 0b110: s_add_co_i32 s4, s5, 0x139fe
    dd 0x8105ff05, 0x000136fe    ; 0b118: s_add_co_i32 s5, s5, 0x136fe
    dd 0xbfc00000    ; 0b120: s_wait_loadcnt 0x0
    dd 0xbf88ff83    ; 0b124: s_wait_alu depctr_vm_vsrc(0)
    dd 0xca100004, 0x01020005    ; 0b128: v_dual_mov_b32 v1, s4 :: v_dual_mov_b32 v2, s5
    dd 0xbf94ffff    ; 0b130: s_barrier_wait 0xffff
    dd 0xbf880f9f    ; 0b134: s_wait_alu depctr_va_vdst(0)
    dd 0xd8f00000, 0x02000002    ; 0b138: ds_load_u16 v2, v2
    dd 0xd8f00000, 0x01000001    ; 0b140: ds_load_u16 v1, v1
    dd 0xbfc60001    ; 0b148: s_wait_dscnt 0x1
    dd 0x7e040502    ; 0b14c: v_readfirstlane_b32 s2, v2
    dd 0xbfc60000    ; 0b150: s_wait_dscnt 0x0
    dd 0x7e060501    ; 0b154: v_readfirstlane_b32 s3, v1
    dd 0x81020302    ; 0b158: s_add_co_i32 s2, s2, s3
    dd 0xbf870009    ; 0b15c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbf083f02    ; 0b160: s_cmp_gt_u32 s2, s63
    dd 0x980380c1    ; 0b164: s_cselect_b32 s3, -1, 0
    dd 0x8b067e21    ; 0b168: s_and_b32 s6, s33, exec_lo
    dd 0xbfa10223    ; 0b16c: s_cbranch_scc0 547
    dd 0x8f000301    ; 0b170: s_nor_b32 s0, s1, s3
    dd 0xbf870009    ; 0b174: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe812000    ; 0b178: s_and_saveexec_b32 s1, s0
    dd 0xbfa508ba    ; 0b17c: s_cbranch_execz 2234
    dd 0xd635000e, 0x04007c42    ; 0b180: v_mad_u32 v14, s66, s62, v0
    dd 0x8100ff3e, 0x0001ffff    ; 0b188: s_add_co_i32 s0, s62, 0x1ffff
    dd 0xbe81653e    ; 0b190: s_cvt_f32_u32 s1, s62
    dd 0x81823e80    ; 0b194: s_sub_co_i32 s2, 0, s62
    dd 0xca220080, 0x03000082    ; 0b198: v_dual_mov_b32 v3, 0 :: v_dual_lshlrev_b32 v0, 2, v0
    dd 0xbf8700a9    ; 0b1a0: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd6840001, 0x02010001    ; 0b1a4: v_s_rcp_f32 s1, s1
    dd 0xbf88ff83    ; 0b1ac: s_wait_alu depctr_vm_vsrc(0)
    dd 0x380200ff, 0x00011c00    ; 0b1b0: v_or_b32_e32 v1, 0x11c00, v0
    dd 0x4a0400ff, 0x00011f00    ; 0b1b8: v_add_nc_u32_e32 v2, 0x11f00, v0
    dd 0x4a0800ff, 0x00011d80    ; 0b1c0: v_add_nc_u32_e32 v4, 0x11d80, v0
    dd 0xbf870005    ; 0b1c8: s_delay_alu instid0(TRANS32_DEP_1)
    dd 0xa201ff01, 0x4f7ffffe    ; 0b1cc: s_mul_f32 s1, s1, 0x4f7ffffe
    dd 0xbf880f9f    ; 0b1d4: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d80000, 0x00000001    ; 0b1d8: ds_load_b32 v0, v1
    dd 0xd8d80000, 0x02000002    ; 0b1e0: ds_load_b32 v2, v2
    dd 0xd8d80000, 0x0f000004    ; 0b1e8: ds_load_b32 v15, v4
    dd 0xbe816701    ; 0b1f0: s_cvt_u32_f32 s1, s1
    dd 0xbf87049b    ; 0b1f4: s_delay_alu instid0(SALU_CYCLE_3) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x96020102    ; 0b1f8: s_mul_i32 s2, s2, s1
    dd 0x96820201    ; 0b1fc: s_mul_hi_u32 s2, s1, s2
    dd 0xbf870499    ; 0b200: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x81010201    ; 0b204: s_add_co_i32 s1, s1, s2
    dd 0x96810100    ; 0b208: s_mul_hi_u32 s1, s0, s1
    dd 0xbf8704b9    ; 0b20c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0x96023e01    ; 0b210: s_mul_i32 s2, s1, s62
    dd 0x81038101    ; 0b214: s_add_co_i32 s3, s1, 1
    dd 0x81800200    ; 0b218: s_sub_co_i32 s0, s0, s2
    dd 0x81823e00    ; 0b21c: s_sub_co_i32 s2, s0, s62
    dd 0xbfc60002    ; 0b220: s_wait_dscnt 0x2
    dd 0xbf88ff8b    ; 0b224: s_wait_alu depctr_vm_vsrc(2)
    dd 0x30020081    ; 0b228: v_lshlrev_b32_e32 v1, 1, v0
    dd 0xbf093e00    ; 0b22c: s_cmp_ge_u32 s0, s62
    dd 0x98010103    ; 0b230: s_cselect_b32 s1, s3, s1
    dd 0x98000002    ; 0b234: s_cselect_b32 s0, s2, s0
    dd 0xbf88ff83    ; 0b238: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a0802ff, 0x00013a00    ; 0b23c: v_add_nc_u32_e32 v4, 0x13a00, v1
    dd 0xbf881f9f    ; 0b244: s_wait_alu depctr_va_vdst(1)
    dd 0xd8f07400, 0x05000001    ; 0b248: ds_load_u16 v5, v1 offset:29696
    dd 0x81028101    ; 0b250: s_add_co_i32 s2, s1, 1
    dd 0xbf093e00    ; 0b254: s_cmp_ge_u32 s0, s62
    dd 0xbf880f9f    ; 0b258: s_wait_alu depctr_va_vdst(0)
    dd 0xd8f00000, 0x06000004    ; 0b25c: ds_load_u16 v6, v4
    dd 0x98000102    ; 0b264: s_cselect_b32 s0, s2, s1
    dd 0xbf88ff83    ; 0b268: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd72c0004, 0x02021c00    ; 0b26c: v_mul_lo_u32 v4, s0, v14
    dd 0xbfc60001    ; 0b274: s_wait_dscnt 0x1
    dd 0xbf870091    ; 0b278: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf550091, 0x00040102, 0x05000504    ; 0b27c: v_dual_lshrrev_b32 v4, 17, v4 :: v_dual_add_nc_u32 v5, v2, v5
    dd 0xcf552084, 0x0005008f, 0x10400502    ; 0b288: v_dual_lshrrev_b32 v2, 4, v5 :: v_dual_bitop2_b32 v16, 15, v5 bitop3:0x40
    dd 0xbfc60000    ; 0b294: s_wait_dscnt 0x0
    dd 0xbf870091    ; 0b298: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a040d02    ; 0b29c: v_add_nc_u32_e32 v2, v2, v6
    dd 0xd6fa000c, 0x00e9ff02, 0x000000d0    ; 0b2a0: v_mad_nc_u64_u32 v[12:13], v2, 0xd0, s[58:59]
    dd 0xbe84007e    ; 0b2ac: s_mov_b32 s4, exec_lo
    dd 0x7d942080    ; 0b2b0: v_cmpx_eq_u32_e32 0, v16
    dd 0xbfa5006f    ; 0b2b4: s_cbranch_execz 111
    dd 0x4a0202ff, 0x00013400    ; 0b2b8: v_add_nc_u32_e32 v1, 0x13400, v1
    dd 0xbf880f9f    ; 0b2c0: s_wait_alu depctr_va_vdst(0)
    dd 0xd8f00000, 0x01000001    ; 0b2c4: ds_load_u16 v1, v1
    dd 0xbfc60000    ; 0b2cc: s_wait_dscnt 0x0
    dd 0x4c100b01    ; 0b2d0: v_sub_nc_u32_e32 v8, v1, v5
    dd 0xbf870001    ; 0b2d4: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7c981090    ; 0b2d8: v_cmp_gt_u32_e32 vcc_lo, 16, v8
    dd 0xbf88ff83    ; 0b2dc: s_wait_alu depctr_vm_vsrc(0)
    dd 0x26021090    ; 0b2e0: v_min_u32_e32 v1, 16, v8
    dd 0xbf880f9f    ; 0b2e4: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x00000000, 0x0000000c    ; 0b2e8: global_store_b128 v[12:13], v[0:3], off
    dd 0xbfc50000    ; 0b2f4: s_wait_xcnt 0x0
    dd 0x8b7e6a7e    ; 0b2f8: s_and_b32 exec_lo, exec_lo, vcc_lo
    dd 0xbfa5005d    ; 0b2fc: s_cbranch_execz 93
    dd 0xbf88ff83    ; 0b300: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a000283    ; 0b304: v_add_nc_u32_e32 v0, 3, v1
    dd 0xbf8700a1    ; 0b308: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x3612009c    ; 0b30c: v_and_b32_e32 v9, 28, v0
    dd 0xbe80007e    ; 0b310: s_mov_b32 s0, exec_lo
    dd 0x7d980309    ; 0b314: v_cmpx_gt_u32_e32 v9, v1
    dd 0xbfa50022    ; 0b318: s_cbranch_execz 34
    dd 0x4c0a0309    ; 0b31c: v_sub_nc_u32_e32 v5, v9, v1
    dd 0x7c981090    ; 0b320: v_cmp_gt_u32_e32 vcc_lo, 16, v8
    dd 0x7e020280    ; 0b324: v_mov_b32_e32 v1, 0
    dd 0xbe810080    ; 0b328: s_mov_b32 s1, 0
    dd 0x02001090    ; 0b32c: v_cndmask_b32_e32 v0, 16, v8, vcc_lo
    dd 0xbf870091    ; 0b330: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x30000082    ; 0b334: v_lshlrev_b32_e32 v0, 2, v0
    dd 0xd6fa0006, 0x0401ff02, 0x000000d0    ; 0b338: v_mad_nc_u64_u32 v[6:7], v2, 0xd0, v[0:1]
    dd 0xbf870091    ; 0b344: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x500c0c3a    ; 0b348: v_add_nc_u64_e32 v[6:7], s[58:59], v[6:7]
    dd 0x500c0cff, 0x00000050    ; 0b34c: v_add_nc_u64_e32 v[6:7], 0x50, v[6:7]
    dd 0xbf880f9f    ; 0b354: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850002    ; 0b358: s_clause 0x2
    dd 0xee06807c, 0x02000000, 0xffffc006    ; 0b35c: global_store_b32 v[6:7], v4, off offset:-64
    dd 0xee06807c, 0x00800000, 0x00000006    ; 0b368: global_store_b32 v[6:7], v1, off
    dd 0xee06807c, 0x00800000, 0x00004006    ; 0b374: global_store_b32 v[6:7], v1, off offset:64
    dd 0xbfc50000    ; 0b380: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 0b384: s_wait_alu depctr_vm_vsrc(0)
    dd 0x500c0c84    ; 0b388: v_add_nc_u64_e32 v[6:7], 4, v[6:7]
    dd 0x4a0a0ac1    ; 0b38c: v_add_nc_u32_e32 v5, -1, v5
    dd 0xbf8704a1    ; 0b390: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x7c940a80    ; 0b394: v_cmp_eq_u32_e32 vcc_lo, 0, v5
    dd 0x8c01016a    ; 0b398: s_or_b32 s1, vcc_lo, s1
    dd 0x917e017e    ; 0b39c: s_and_not1_b32 exec_lo, exec_lo, s1
    dd 0xbfa6ffec    ; 0b3a0: s_cbranch_execnz 65516
    dd 0x8c7e007e    ; 0b3a4: s_or_b32 exec_lo, exec_lo, s0
    dd 0x7c981290    ; 0b3a8: v_cmp_gt_u32_e32 vcc_lo, 16, v9
    dd 0x8b7e6a7e    ; 0b3ac: s_and_b32 exec_lo, exec_lo, vcc_lo
    dd 0xbfa50030    ; 0b3b0: s_cbranch_execz 48
    dd 0xcf210104, 0x000000c4, 0x11000905    ; 0b3b4: v_dual_mov_b32 v5, v4 :: v_dual_add_nc_u32 v17, -4, v9
    dd 0x7e0c0304    ; 0b3c0: v_mov_b32_e32 v6, v4
    dd 0x7c981090    ; 0b3c4: v_cmp_gt_u32_e32 vcc_lo, 16, v8
    dd 0xcf208104, 0x00000080, 0x01000007    ; 0b3c8: v_dual_mov_b32 v7, v4 :: v_dual_mov_b32 v1, 0
    dd 0xbe800080    ; 0b3d4: s_mov_b32 s0, 0
    dd 0xbf8704c9    ; 0b3d8: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_3) | instid1(SALU_CYCLE_1)
    dd 0xbe810000    ; 0b3dc: s_mov_b32 s1, s0
    dd 0x02001090    ; 0b3e0: v_cndmask_b32_e32 v0, 16, v8, vcc_lo
    dd 0xbe820000    ; 0b3e4: s_mov_b32 s2, s0
    dd 0xbe830000    ; 0b3e8: s_mov_b32 s3, s0
    dd 0x7e143a02    ; 0b3ec: v_mov_b64_e32 v[10:11], s[2:3]
    dd 0x7e103a00    ; 0b3f0: v_mov_b64_e32 v[8:9], s[0:1]
    dd 0xd6460000, 0x02310500    ; 0b3f4: v_lshl_add_u32 v0, v0, 2, 12
    dd 0xbf870091    ; 0b3fc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x360000ff, 0x000000f0    ; 0b400: v_and_b32_e32 v0, 0xf0, v0
    dd 0xd6fa0000, 0x0401ff02, 0x000000d0    ; 0b408: v_mad_nc_u64_u32 v[0:1], v2, 0xd0, v[0:1]
    dd 0xbf870091    ; 0b414: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x5000003a    ; 0b418: v_add_nc_u64_e32 v[0:1], s[58:59], v[0:1]
    dd 0x500000ff, 0x00000050    ; 0b41c: v_add_nc_u64_e32 v[0:1], 0x50, v[0:1]
    dd 0xbf880f9f    ; 0b424: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850002    ; 0b428: s_clause 0x2
    dd 0xee07407c, 0x02000000, 0xffffc000    ; 0b42c: global_store_b128 v[0:1], v[4:7], off offset:-64
    dd 0xee07407c, 0x04000000, 0x00000000    ; 0b438: global_store_b128 v[0:1], v[8:11], off
    dd 0xee07407c, 0x04000000, 0x00004000    ; 0b444: global_store_b128 v[0:1], v[8:11], off offset:64
    dd 0xbfc50000    ; 0b450: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 0b454: s_wait_alu depctr_vm_vsrc(0)
    dd 0x50000090    ; 0b458: v_add_nc_u64_e32 v[0:1], 16, v[0:1]
    dd 0x4a222284    ; 0b45c: v_add_nc_u32_e32 v17, 4, v17
    dd 0xbf8704a1    ; 0b460: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x7c92228b    ; 0b464: v_cmp_lt_u32_e32 vcc_lo, 11, v17
    dd 0x8c00006a    ; 0b468: s_or_b32 s0, vcc_lo, s0
    dd 0x917e007e    ; 0b46c: s_and_not1_b32 exec_lo, exec_lo, s0
    dd 0xbfa6ffec    ; 0b470: s_cbranch_execnz 65516
    dd 0x8c7e047e    ; 0b474: s_or_b32 exec_lo, exec_lo, s4
    dd 0xbf88ff83    ; 0b478: s_wait_alu depctr_vm_vsrc(0)
    dd 0x30042082    ; 0b47c: v_lshlrev_b32_e32 v2, 2, v16
    dd 0xbf870001    ; 0b480: s_delay_alu instid0(VALU_DEP_1)
    dd 0x5000050c    ; 0b484: v_add_nc_u64_e32 v[0:1], v[12:13], v[2:3]
    dd 0xbf880f9f    ; 0b488: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850002    ; 0b48c: s_clause 0x2
    dd 0xee06807c, 0x02000000, 0x00001000    ; 0b490: global_store_b32 v[0:1], v4, off offset:16
    dd 0xee06807c, 0x07800000, 0x00005000    ; 0b49c: global_store_b32 v[0:1], v15, off offset:80
    dd 0xee06807c, 0x07000000, 0x00009000    ; 0b4a8: global_store_b32 v[0:1], v14, off offset:144
    dd 0xbfb60003    ; 0b4b4: s_sendmsg sendmsg(MSG_DEALLOC_VGPRS)
    dd 0xbfb00000    ; 0b4b8: s_endpgm
    dd 0xbe804ec1    ; 0b4bc: s_barrier_signal -1
    dd 0xbf94ffff    ; 0b4c0: s_barrier_wait 0xffff
    dd 0xbe92007e    ; 0b4c4: s_mov_b32 s18, exec_lo
    dd 0x7d88004b    ; 0b4c8: v_cmpx_gt_i32_e32 s75, v0
    dd 0xbfa50635    ; 0b4cc: s_cbranch_execz 1589
    dd 0xbf88ff83    ; 0b4d0: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf408042, 0x00000080, 0x10000002    ; 0b4d4: v_dual_add_nc_u32 v2, s66, v0 :: v_dual_mov_b32 v16, 0
    dd 0x7e220280    ; 0b4e0: v_mov_b32_e32 v17, 0
    dd 0xbe950080    ; 0b4e4: s_mov_b32 s21, 0
    dd 0xbf870002    ; 0b4e8: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd6fa000e, 0x02007b02    ; 0b4ec: v_mad_nc_u64_u32 v[14:15], v2, s61, 0
    dd 0xbe940015    ; 0b4f4: s_mov_b32 s20, s21
    dd 0xbe960015    ; 0b4f8: s_mov_b32 s22, s21
    dd 0xbe970015    ; 0b4fc: s_mov_b32 s23, s21
    dd 0xbe980015    ; 0b500: s_mov_b32 s24, s21
    dd 0xbe990015    ; 0b504: s_mov_b32 s25, s21
    dd 0x3410049f    ; 0b508: v_ashrrev_i32_e32 v8, 31, v2
    dd 0x7e043a14    ; 0b50c: v_mov_b64_e32 v[2:3], s[20:21]
    dd 0x7e083a16    ; 0b510: v_mov_b64_e32 v[4:5], s[22:23]
    dd 0x7e0c3a18    ; 0b514: v_mov_b64_e32 v[6:7], s[24:25]
    dd 0xbf870114    ; 0b518: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd635000f, 0x043c7b08    ; 0b51c: v_mad_u32 v15, v8, s61, v15
    dd 0x7e183b06    ; 0b524: v_mov_b64_e32 v[12:13], v[6:7]
    dd 0xbf870224    ; 0b528: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0x7e143b04    ; 0b52c: v_mov_b64_e32 v[10:11], v[4:5]
    dd 0x7e103b02    ; 0b530: v_mov_b64_e32 v[8:9], v[2:3]
    dd 0xd652000e, 0x00c9050e    ; 0b534: v_lshl_add_u64 v[14:15], v[14:15], 2, s[50:51]
    dd 0xbfa0002a    ; 0b53c: s_branch 42
    dd 0x8c7e167e    ; 0b540: s_or_b32 exec_lo, exec_lo, s22
    dd 0xd5010014, 0x01a90280    ; 0b544: v_cndmask_b32_e64 v20, 0, 1, vcc_lo
    dd 0x7c942685    ; 0b54c: v_cmp_eq_u32_e32 vcc_lo, 5, v19
    dd 0xd44a0001, 0x02022684    ; 0b550: v_cmp_eq_u32_e64 s1, 4, v19
    dd 0xd44a0002, 0x02022683    ; 0b558: v_cmp_eq_u32_e64 s2, 3, v19
    dd 0xd44a0003, 0x02022682    ; 0b560: v_cmp_eq_u32_e64 s3, 2, v19
    dd 0xd44a0004, 0x02022681    ; 0b568: v_cmp_eq_u32_e64 s4, 1, v19
    dd 0xd44a0005, 0x02022680    ; 0b570: v_cmp_eq_u32_e64 s5, 0, v19
    dd 0x4a262911    ; 0b578: v_add_nc_u32_e32 v19, v17, v20
    dd 0xcf24910d, 0x6a12010c, 0x0c01120d    ; 0b57c: v_dual_cndmask_b32 v13, v13, v18, vcc_lo :: v_dual_cndmask_b32 v12, v12, v18, s1
    dd 0xcf24910b, 0x0212010a, 0x0a03120b    ; 0b588: v_dual_cndmask_b32 v11, v11, v18, s2 :: v_dual_cndmask_b32 v10, v10, v18, s3
    dd 0xbf870004    ; 0b594: s_delay_alu instid0(VALU_DEP_4)
    dd 0xcf249109, 0x04120108, 0x08051209    ; 0b598: v_dual_cndmask_b32 v9, v9, v18, s4 :: v_dual_cndmask_b32 v8, v8, v18, s5
    dd 0xd5010007, 0x01a82907    ; 0b5a4: v_cndmask_b32_e64 v7, v7, s20, vcc_lo
    dd 0xd5010006, 0x00042906    ; 0b5ac: v_cndmask_b32_e64 v6, v6, s20, s1
    dd 0xd5010005, 0x00082905    ; 0b5b4: v_cndmask_b32_e64 v5, v5, s20, s2
    dd 0xd5010004, 0x000c2904    ; 0b5bc: v_cndmask_b32_e64 v4, v4, s20, s3
    dd 0xd5010003, 0x00102903    ; 0b5c4: v_cndmask_b32_e64 v3, v3, s20, s4
    dd 0xd5010002, 0x00142902    ; 0b5cc: v_cndmask_b32_e64 v2, v2, s20, s5
    dd 0x8c7e137e    ; 0b5d4: s_or_b32 exec_lo, exec_lo, s19
    dd 0x81148114    ; 0b5d8: s_add_co_i32 s20, s20, 1
    dd 0x7e220313    ; 0b5dc: v_mov_b32_e32 v17, v19
    dd 0xbf073d14    ; 0b5e0: s_cmp_lg_u32 s20, s61
    dd 0xbfa10545    ; 0b5e4: s_cbranch_scc0 1349
    dd 0xbf870001    ; 0b5e8: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7c9a223e    ; 0b5ec: v_cmp_ne_u32_e32 vcc_lo, s62, v17
    dd 0x4a2422c1    ; 0b5f0: v_add_nc_u32_e32 v18, -1, v17
    dd 0x84828214    ; 0b5f4: s_lshl_b64 s[2:3], s[20:21], 2
    dd 0x7e26023e    ; 0b5f8: v_mov_b32_e32 v19, s62
    dd 0xbf88ff83    ; 0b5fc: s_wait_alu depctr_vm_vsrc(0)
    dd 0x50281c02    ; 0b600: v_add_nc_u64_e32 v[20:21], s[2:3], v[14:15]
    dd 0xa9820230    ; 0b604: s_add_nc_u64 s[2:3], s[48:49], s[2:3]
    dd 0xd44a0001, 0x02022481    ; 0b608: v_cmp_eq_u32_e64 s1, 1, v18
    dd 0xbf887f9f    ; 0b610: s_wait_alu depctr_va_vdst(7)
    dd 0xee050002, 0x00000016, 0x00000010    ; 0b614: global_load_b32 v22, v16, s[2:3]
    dd 0xbfc50000    ; 0b620: s_wait_xcnt 0x0
    dd 0xd44a0002, 0x02022482    ; 0b624: v_cmp_eq_u32_e64 s2, 2, v18
    dd 0xd44a0003, 0x02022483    ; 0b62c: v_cmp_eq_u32_e64 s3, 3, v18
    dd 0xbf883f9f    ; 0b634: s_wait_alu depctr_va_vdst(3)
    dd 0xee05007c, 0x00000014, 0x00000014    ; 0b638: global_load_b32 v20, v[20:21], off
    dd 0xd44a0004, 0x02022484    ; 0b644: v_cmp_eq_u32_e64 s4, 4, v18
    dd 0xd44a0005, 0x02022485    ; 0b64c: v_cmp_eq_u32_e64 s5, 5, v18
    dd 0xd5010012, 0x00061308    ; 0b654: v_cndmask_b32_e64 v18, v8, v9, s1
    dd 0xbf870091    ; 0b65c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010012, 0x000a1512    ; 0b660: v_cndmask_b32_e64 v18, v18, v10, s2
    dd 0xd5010012, 0x000e1712    ; 0b668: v_cndmask_b32_e64 v18, v18, v11, s3
    dd 0xbf8700a1    ; 0b670: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd5010012, 0x00121912    ; 0b674: v_cndmask_b32_e64 v18, v18, v12, s4
    dd 0xbfc00000    ; 0b67c: s_wait_loadcnt 0x0
    dd 0xcf244112, 0x050d0114, 0x12001615    ; 0b680: v_dual_cndmask_b32 v21, v18, v13, s5 :: v_dual_add_f32 v18, v20, v22
    dd 0xbf8704a1    ; 0b68c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xd4140001, 0x02022b12    ; 0b690: v_cmp_gt_f32_e64 s1, v18, v21
    dd 0x8c01016a    ; 0b698: s_or_b32 s1, vcc_lo, s1
    dd 0xbe932001    ; 0b69c: s_and_saveexec_b32 s19, s1
    dd 0xbfa5ffcc    ; 0b6a0: s_cbranch_execz 65484
    dd 0x7c88223e    ; 0b6a4: v_cmp_gt_i32_e32 vcc_lo, s62, v17
    dd 0xd4430001, 0x0202223e    ; 0b6a8: v_cmp_le_i32_e64 s1, s62, v17
    dd 0xbf870091    ; 0b6b0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5227c13, 0x00062280    ; 0b6b4: v_subrev_co_ci_u32_e64 v19, null, 0, v17, s1
    dd 0xd4410001, 0x02022680    ; 0b6bc: v_cmp_lt_i32_e64 s1, 0, v19
    dd 0xbf88ff83    ; 0b6c4: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a2826c1    ; 0b6c8: v_add_nc_u32_e32 v20, -1, v19
    dd 0xbf870001    ; 0b6cc: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd44a0002, 0x02022881    ; 0b6d0: v_cmp_eq_u32_e64 s2, 1, v20
    dd 0xd44a0003, 0x02022882    ; 0b6d8: v_cmp_eq_u32_e64 s3, 2, v20
    dd 0xd44a0004, 0x02022883    ; 0b6e0: v_cmp_eq_u32_e64 s4, 3, v20
    dd 0xd44a0005, 0x02022884    ; 0b6e8: v_cmp_eq_u32_e64 s5, 4, v20
    dd 0xd44a0006, 0x02022885    ; 0b6f0: v_cmp_eq_u32_e64 s6, 5, v20
    dd 0xd5010014, 0x000a1308    ; 0b6f8: v_cndmask_b32_e64 v20, v8, v9, s2
    dd 0xbf870091    ; 0b700: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010014, 0x000e1514    ; 0b704: v_cndmask_b32_e64 v20, v20, v10, s3
    dd 0xd5010014, 0x00121714    ; 0b70c: v_cndmask_b32_e64 v20, v20, v11, s4
    dd 0xbf870091    ; 0b714: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010014, 0x00161914    ; 0b718: v_cndmask_b32_e64 v20, v20, v12, s5
    dd 0xd5010014, 0x001a1b14    ; 0b720: v_cndmask_b32_e64 v20, v20, v13, s6
    dd 0xbf8704a1    ; 0b728: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xd4140002, 0x02022912    ; 0b72c: v_cmp_gt_f32_e64 s2, v18, v20
    dd 0x8b010201    ; 0b734: s_and_b32 s1, s1, s2
    dd 0xbe962001    ; 0b738: s_and_saveexec_b32 s22, s1
    dd 0xbfa5ff80    ; 0b73c: s_cbranch_execz 65408
    dd 0xbe970080    ; 0b740: s_mov_b32 s23, 0
    dd 0x7e280313    ; 0b744: v_mov_b32_e32 v20, v19
    dd 0xbf870001    ; 0b748: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4a2628c1    ; 0b74c: v_add_nc_u32_e32 v19, -1, v20
    dd 0xd44a0001, 0x02022885    ; 0b750: v_cmp_eq_u32_e64 s1, 5, v20
    dd 0xd44a0002, 0x02022884    ; 0b758: v_cmp_eq_u32_e64 s2, 4, v20
    dd 0xd44a0003, 0x02022883    ; 0b760: v_cmp_eq_u32_e64 s3, 3, v20
    dd 0xd44a0004, 0x02022882    ; 0b768: v_cmp_eq_u32_e64 s4, 2, v20
    dd 0xd44a0005, 0x02022881    ; 0b770: v_cmp_eq_u32_e64 s5, 1, v20
    dd 0xd44a0006, 0x02022880    ; 0b778: v_cmp_eq_u32_e64 s6, 0, v20
    dd 0xd44c0007, 0x02022882    ; 0b780: v_cmp_gt_u32_e64 s7, 2, v20
    dd 0x4a2828c2    ; 0b788: v_add_nc_u32_e32 v20, -2, v20
    dd 0xd44a0008, 0x02022681    ; 0b78c: v_cmp_eq_u32_e64 s8, 1, v19
    dd 0xd44a0009, 0x02022682    ; 0b794: v_cmp_eq_u32_e64 s9, 2, v19
    dd 0xd44a000a, 0x02022683    ; 0b79c: v_cmp_eq_u32_e64 s10, 3, v19
    dd 0xd44a000b, 0x02022684    ; 0b7a4: v_cmp_eq_u32_e64 s11, 4, v19
    dd 0xd44a000c, 0x02022685    ; 0b7ac: v_cmp_eq_u32_e64 s12, 5, v19
    dd 0xd44a000d, 0x02022881    ; 0b7b4: v_cmp_eq_u32_e64 s13, 1, v20
    dd 0xd44a000e, 0x02022882    ; 0b7bc: v_cmp_eq_u32_e64 s14, 2, v20
    dd 0xd44a000f, 0x02022883    ; 0b7c4: v_cmp_eq_u32_e64 s15, 3, v20
    dd 0xd44a0010, 0x02022884    ; 0b7cc: v_cmp_eq_u32_e64 s16, 4, v20
    dd 0xd44a0011, 0x02022885    ; 0b7d4: v_cmp_eq_u32_e64 s17, 5, v20
    dd 0xcf249108, 0x08090102, 0x15080314    ; 0b7dc: v_dual_cndmask_b32 v20, v8, v9, s8 :: v_dual_cndmask_b32 v21, v2, v3, s8
    dd 0xbf870091    ; 0b7e8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf249114, 0x090a0115, 0x15090414    ; 0b7ec: v_dual_cndmask_b32 v20, v20, v10, s9 :: v_dual_cndmask_b32 v21, v21, v4, s9
    dd 0xcf249114, 0x0a0b0115, 0x150a0514    ; 0b7f8: v_dual_cndmask_b32 v20, v20, v11, s10 :: v_dual_cndmask_b32 v21, v21, v5, s10
    dd 0xbf870091    ; 0b804: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf249114, 0x0b0c0115, 0x150b0614    ; 0b808: v_dual_cndmask_b32 v20, v20, v12, s11 :: v_dual_cndmask_b32 v21, v21, v6, s11
    dd 0xcf249114, 0x0c0d0115, 0x150c0714    ; 0b814: v_dual_cndmask_b32 v20, v20, v13, s12 :: v_dual_cndmask_b32 v21, v21, v7, s12
    dd 0xbf870231    ; 0b820: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_4)
    dd 0xcf24910d, 0x0114010c, 0x0c02140d    ; 0b824: v_dual_cndmask_b32 v13, v13, v20, s1 :: v_dual_cndmask_b32 v12, v12, v20, s2
    dd 0xcf24910b, 0x0314010a, 0x0a04140b    ; 0b830: v_dual_cndmask_b32 v11, v11, v20, s3 :: v_dual_cndmask_b32 v10, v10, v20, s4
    dd 0xcf249109, 0x05140108, 0x08061409    ; 0b83c: v_dual_cndmask_b32 v9, v9, v20, s5 :: v_dual_cndmask_b32 v8, v8, v20, s6
    dd 0xcf249107, 0x01150106, 0x06021507    ; 0b848: v_dual_cndmask_b32 v7, v7, v21, s1 :: v_dual_cndmask_b32 v6, v6, v21, s2
    dd 0xcf249105, 0x03150104, 0x04041505    ; 0b854: v_dual_cndmask_b32 v5, v5, v21, s3 :: v_dual_cndmask_b32 v4, v4, v21, s4
    dd 0xcf249103, 0x05150102, 0x02061503    ; 0b860: v_dual_cndmask_b32 v3, v3, v21, s5 :: v_dual_cndmask_b32 v2, v2, v21, s6
    dd 0xbf870094    ; 0b86c: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010014, 0x00361308    ; 0b870: v_cndmask_b32_e64 v20, v8, v9, s13
    dd 0xd5010014, 0x003a1514    ; 0b878: v_cndmask_b32_e64 v20, v20, v10, s14
    dd 0xbf870091    ; 0b880: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010014, 0x003e1714    ; 0b884: v_cndmask_b32_e64 v20, v20, v11, s15
    dd 0xd5010014, 0x00421914    ; 0b88c: v_cndmask_b32_e64 v20, v20, v12, s16
    dd 0xbf870091    ; 0b894: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010014, 0x00461b14    ; 0b898: v_cndmask_b32_e64 v20, v20, v13, s17
    dd 0xd41b0001, 0x02022912    ; 0b8a0: v_cmp_ngt_f32_e64 s1, v18, v20
    dd 0x8c010107    ; 0b8a8: s_or_b32 s1, s7, s1
    dd 0xbf870499    ; 0b8ac: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8b01017e    ; 0b8b0: s_and_b32 s1, exec_lo, s1
    dd 0x8c171701    ; 0b8b4: s_or_b32 s23, s1, s23
    dd 0xbf870009    ; 0b8b8: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x917e177e    ; 0b8bc: s_and_not1_b32 exec_lo, exec_lo, s23
    dd 0xbfa6ffa0    ; 0b8c0: s_cbranch_execnz 65440
    dd 0x8c7e177e    ; 0b8c4: s_or_b32 exec_lo, exec_lo, s23
    dd 0xbfa0ff1d    ; 0b8c8: s_branch 65309
    dd 0xbe822000    ; 0b8cc: s_and_saveexec_b32 s2, s0
    dd 0xbfa50020    ; 0b8d0: s_cbranch_execz 32
    dd 0xbf88ff83    ; 0b8d4: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd71f0001, 0x0201007e    ; 0b8d8: v_mbcnt_lo_u32_b32 v1, exec_lo, 0
    dd 0xbe85007e    ; 0b8e0: s_mov_b32 s5, exec_lo
    dd 0xbe83007e    ; 0b8e4: s_mov_b32 s3, exec_lo
    dd 0xbf870001    ; 0b8e8: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d940280    ; 0b8ec: v_cmpx_eq_u32_e32 0, v1
    dd 0xbfa50008    ; 0b8f0: s_cbranch_execz 8
    dd 0x7e040280    ; 0b8f4: v_mov_b32_e32 v2, 0
    dd 0xbe851805    ; 0b8f8: s_bcnt1_i32_b32 s5, s5
    dd 0xbf870009    ; 0b8fc: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x7e060205    ; 0b900: v_mov_b32_e32 v3, s5
    dd 0xbf880f9f    ; 0b904: s_wait_alu depctr_va_vdst(0)
    dd 0xee0d4034, 0x01980002, 0x00000002    ; 0b908: global_atomic_add_u32 v2, v2, v3, s[52:53] th:TH_ATOMIC_RETURN scope:SCOPE_DEV
    dd 0xbfc50000    ; 0b914: s_wait_xcnt 0x0
    dd 0x8c7e037e    ; 0b918: s_or_b32 exec_lo, exec_lo, s3
    dd 0xbfc00000    ; 0b91c: s_wait_loadcnt 0x0
    dd 0x7e060502    ; 0b920: v_readfirstlane_b32 s3, v2
    dd 0xbf88ff83    ; 0b924: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e0402ff, 0x0004b400    ; 0b928: v_mov_b32_e32 v2, 0x4b400
    dd 0x8105c14a    ; 0b930: s_add_co_i32 s5, s74, -1
    dd 0x4a020203    ; 0b934: v_add_nc_u32_e32 v1, s3, v1
    dd 0xbf870001    ; 0b938: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7c940205    ; 0b93c: v_cmp_eq_u32_e32 vcc_lo, s5, v1
    dd 0xd5010001, 0x01a90280    ; 0b940: v_cndmask_b32_e64 v1, 0, 1, vcc_lo
    dd 0xbf880f9f    ; 0b948: s_wait_alu depctr_va_vdst(0)
    dd 0xd8340000, 0x00000102    ; 0b94c: ds_store_b32 v2, v1
    dd 0x8c7e027e    ; 0b954: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbfc90000    ; 0b958: s_wait_storecnt_dscnt 0x0
    dd 0xbe804ec1    ; 0b95c: s_barrier_signal -1
    dd 0xbf88ff83    ; 0b960: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e0202ff, 0x0004b400    ; 0b964: v_mov_b32_e32 v1, 0x4b400
    dd 0xbf94ffff    ; 0b96c: s_barrier_wait 0xffff
    dd 0xbf880f9f    ; 0b970: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d80000, 0x01000001    ; 0b974: ds_load_b32 v1, v1
    dd 0xbfc60000    ; 0b97c: s_wait_dscnt 0x0
    dd 0x7c940280    ; 0b980: v_cmp_eq_u32_e32 vcc_lo, 0, v1
    dd 0xbfa3f873    ; 0b984: s_cbranch_vccz 63603
    dd 0xbfa006b7    ; 0b988: s_branch 1719
    dd 0xbe820080    ; 0b98c: s_mov_b32 s2, 0
    dd 0xbe832000    ; 0b990: s_and_saveexec_b32 s3, s0
    dd 0xbfa5057d    ; 0b994: s_cbranch_execz 1405
    dd 0xbf88ff83    ; 0b998: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e020280    ; 0b99c: v_mov_b32_e32 v1, 0
    dd 0xbf04813d    ; 0b9a0: s_cmp_lt_i32 s61, 1
    dd 0xbfa20012    ; 0b9a4: s_cbranch_scc1 18
    dd 0xbe8400ff, 0x00013700    ; 0b9a8: s_mov_b32 s4, 0x13700
    dd 0xbe85003d    ; 0b9b0: s_mov_b32 s5, s61
    dd 0xbf870009    ; 0b9b4: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8105c105    ; 0b9b8: s_add_co_i32 s5, s5, -1
    dd 0xbfc00000    ; 0b9bc: s_wait_loadcnt 0x0
    dd 0x7e040204    ; 0b9c0: v_mov_b32_e32 v2, s4
    dd 0x81048204    ; 0b9c4: s_add_co_i32 s4, s4, 2
    dd 0xbf068005    ; 0b9c8: s_cmp_eq_u32 s5, 0
    dd 0xbf880f9f    ; 0b9cc: s_wait_alu depctr_va_vdst(0)
    dd 0xd8f00000, 0x03000002    ; 0b9d0: ds_load_u16 v3, v2
    dd 0xd87c0300, 0x00000102    ; 0b9d8: ds_store_b16 v2, v1 offset:768
    dd 0xbfc60001    ; 0b9e0: s_wait_dscnt 0x1
    dd 0xbf88ff83    ; 0b9e4: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a020701    ; 0b9e8: v_add_nc_u32_e32 v1, v1, v3
    dd 0xbfa1fff1    ; 0b9ec: s_cbranch_scc0 65521
    dd 0x8b077e0c    ; 0b9f0: s_and_b32 s7, s12, exec_lo
    dd 0x8c7e037e    ; 0b9f4: s_or_b32 exec_lo, exec_lo, s3
    dd 0xbfa0fd01    ; 0b9f8: s_branch 64769
    dd 0x8b6a037e    ; 0b9fc: s_and_b32 vcc_lo, exec_lo, s3
    dd 0xbfa40691    ; 0ba00: s_cbranch_vccnz 1681
    dd 0xbf0aff3c, 0x00000101    ; 0ba04: s_cmp_lt_u32 s60, 0x101
    dd 0x960d3c3e    ; 0ba0c: s_mul_i32 s13, s62, s60
    dd 0x96063d4a    ; 0ba10: s_mul_i32 s6, s74, s61
    dd 0xbe870080    ; 0ba14: s_mov_b32 s7, 0
    dd 0xbe81653e    ; 0ba18: s_cvt_f32_u32 s1, s62
    dd 0x980380c1    ; 0ba1c: s_cselect_b32 s3, -1, 0
    dd 0xbf0aff02, 0x000001c9    ; 0ba20: s_cmp_lt_u32 s2, 0x1c9
    dd 0xbf8704a9    ; 0ba28: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xd6840001, 0x02010001    ; 0ba2c: v_s_rcp_f32 s1, s1
    dd 0x980280c1    ; 0ba34: s_cselect_b32 s2, -1, 0
    dd 0x8b0c0203    ; 0ba38: s_and_b32 s12, s3, s2
    dd 0xbf04ff0d, 0x00000601    ; 0ba3c: s_cmp_lt_i32 s13, 0x601
    dd 0x980e80c1    ; 0ba44: s_cselect_b32 s14, -1, 0
    dd 0x84828206    ; 0ba48: s_lshl_b64 s[2:3], s[6:7], 2
    dd 0x8106ff3e, 0x0001ffff    ; 0ba4c: s_add_co_i32 s6, s62, 0x1ffff
    dd 0x81873e80    ; 0ba54: s_sub_co_i32 s7, 0, s62
    dd 0x8b0e0e0c    ; 0ba58: s_and_b32 s14, s12, s14
    dd 0xa98a020a    ; 0ba5c: s_add_nc_u64 s[10:11], s[10:11], s[2:3]
    dd 0xa201ff01, 0x4f7ffffe    ; 0ba60: s_mul_f32 s1, s1, 0x4f7ffffe
    dd 0xbf87059b    ; 0ba68: s_delay_alu instid0(SALU_CYCLE_3) | instskip(NEXT) | instid1(SALU_CYCLE_3)
    dd 0xbe816701    ; 0ba6c: s_cvt_u32_f32 s1, s1
    dd 0x96070107    ; 0ba70: s_mul_i32 s7, s7, s1
    dd 0xbf870499    ; 0ba74: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x96870701    ; 0ba78: s_mul_hi_u32 s7, s1, s7
    dd 0x81010701    ; 0ba7c: s_add_co_i32 s1, s1, s7
    dd 0xbf870499    ; 0ba80: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x96810106    ; 0ba84: s_mul_hi_u32 s1, s6, s1
    dd 0x96073e01    ; 0ba88: s_mul_i32 s7, s1, s62
    dd 0x810c8101    ; 0ba8c: s_add_co_i32 s12, s1, 1
    dd 0x81860706    ; 0ba90: s_sub_co_i32 s6, s6, s7
    dd 0xbf870009    ; 0ba94: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x81873e06    ; 0ba98: s_sub_co_i32 s7, s6, s62
    dd 0xbf093e06    ; 0ba9c: s_cmp_ge_u32 s6, s62
    dd 0x9801010c    ; 0baa0: s_cselect_b32 s1, s12, s1
    dd 0x98060607    ; 0baa4: s_cselect_b32 s6, s7, s6
    dd 0x81078101    ; 0baa8: s_add_co_i32 s7, s1, 1
    dd 0xbf093e06    ; 0baac: s_cmp_ge_u32 s6, s62
    dd 0x980c0107    ; 0bab0: s_cselect_b32 s12, s7, s1
    dd 0x8b017e0e    ; 0bab4: s_and_b32 s1, s14, exec_lo
    dd 0xbfa10538    ; 0bab8: s_cbranch_scc0 1336
    dd 0xbf04810d    ; 0babc: s_cmp_lt_i32 s13, 1
    dd 0xbfa205fa    ; 0bac0: s_cbranch_scc1 1530
    dd 0xbf88ff83    ; 0bac4: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd72c0001, 0x0202000c    ; 0bac8: v_mul_lo_u32 v1, s12, v0
    dd 0x30040082    ; 0bad0: v_lshlrev_b32_e32 v2, 2, v0
    dd 0xa9820232    ; 0bad4: s_add_nc_u64 s[2:3], s[50:51], s[2:3]
    dd 0x7e060280    ; 0bad8: v_mov_b32_e32 v3, 0
    dd 0x84068a0c    ; 0badc: s_lshl_b32 s6, s12, 10
    dd 0x381000ff, 0x00000300    ; 0bae0: v_or_b32_e32 v8, 0x300, v0
    dd 0xbe870080    ; 0bae8: s_mov_b32 s7, 0
    dd 0x381200ff, 0x00000200    ; 0baec: v_or_b32_e32 v9, 0x200, v0
    dd 0x50080436    ; 0baf4: v_add_nc_u64_e32 v[4:5], s[54:55], v[2:3]
    dd 0x500c0438    ; 0baf8: v_add_nc_u64_e32 v[6:7], s[56:57], v[2:3]
    dd 0xd72c000a, 0x0202100c    ; 0bafc: v_mul_lo_u32 v10, s12, v8
    dd 0xbe8e0080    ; 0bb04: s_mov_b32 s14, 0
    dd 0xd72c000b, 0x0202120c    ; 0bb08: v_mul_lo_u32 v11, s12, v9
    dd 0x381a00ff, 0x00000100    ; 0bb10: v_or_b32_e32 v13, 0x100, v0
    dd 0xa9820802    ; 0bb18: s_add_nc_u64 s[2:3], s[2:3], s[8:9]
    dd 0x7e180302    ; 0bb1c: v_mov_b32_e32 v12, v2
    dd 0x50100402    ; 0bb20: v_add_nc_u64_e32 v[8:9], s[2:3], v[2:3]
    dd 0xbf870003    ; 0bb24: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd72c000d, 0x02021a0c    ; 0bb28: v_mul_lo_u32 v13, s12, v13
    dd 0xbfa0000d    ; 0bb30: s_branch 13
    dd 0x8c7e017e    ; 0bb34: s_or_b32 exec_lo, exec_lo, s1
    dd 0x500808ff, 0x00001000    ; 0bb38: v_add_nc_u64_e32 v[4:5], 0x1000, v[4:5]
    dd 0x500c0cff, 0x00001000    ; 0bb40: v_add_nc_u64_e32 v[6:7], 0x1000, v[6:7]
    dd 0x501010ff, 0x00001000    ; 0bb48: v_add_nc_u64_e32 v[8:9], 0x1000, v[8:9]
    dd 0xb78e0400    ; 0bb50: s_addk_co_i32 s14, 0x400
    dd 0x81070607    ; 0bb54: s_add_co_i32 s7, s7, s6
    dd 0x4a1818ff, 0x00001000    ; 0bb58: v_add_nc_u32_e32 v12, 0x1000, v12
    dd 0xbf040d0e    ; 0bb60: s_cmp_lt_i32 s14, s13
    dd 0xbfa105d1    ; 0bb64: s_cbranch_scc0 1489
    dd 0xbf88ff83    ; 0bb68: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a32000e    ; 0bb6c: v_add_nc_u32_e32 v25, s14, v0
    dd 0xbf8701c1    ; 0bb70: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_3)
    dd 0xd4440003, 0x0202320d    ; 0bb74: v_cmp_gt_i32_e64 s3, s13, v25
    dd 0x4a2832ff, 0x00000100    ; 0bb7c: v_add_nc_u32_e32 v20, 0x100, v25
    dd 0x4a1e32ff, 0x00000200    ; 0bb84: v_add_nc_u32_e32 v15, 0x200, v25
    dd 0x4a1c32ff, 0x00000300    ; 0bb8c: v_add_nc_u32_e32 v14, 0x300, v25
    dd 0xd4440002, 0x0202280d    ; 0bb94: v_cmp_gt_i32_e64 s2, s13, v20
    dd 0xbf870193    ; 0bb9c: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd4440001, 0x02021e0d    ; 0bba0: v_cmp_gt_i32_e64 s1, s13, v15
    dd 0x7c881c0d    ; 0bba8: v_cmp_gt_i32_e32 vcc_lo, s13, v14
    dd 0xbfc00002    ; 0bbac: s_wait_loadcnt 0x2
    dd 0xbf8700a3    ; 0bbb0: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd5010002, 0x000a2880    ; 0bbb4: v_cndmask_b32_e64 v2, 0, v20, s2
    dd 0xbfc00000    ; 0bbbc: s_wait_loadcnt 0x0
    dd 0x3e200482    ; 0bbc0: v_lshlrev_b64_e32 v[16:17], 2, v[2:3]
    dd 0xd5010002, 0x00061e80    ; 0bbc4: v_cndmask_b32_e64 v2, 0, v15, s1
    dd 0xbf870191    ; 0bbcc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x3e240482    ; 0bbd0: v_lshlrev_b64_e32 v[18:19], 2, v[2:3]
    dd 0x50342036    ; 0bbd4: v_add_nc_u64_e32 v[26:27], s[54:55], v[16:17]
    dd 0xbfc60002    ; 0bbd8: s_wait_dscnt 0x2
    dd 0x5038200a    ; 0bbdc: v_add_nc_u64_e32 v[28:29], s[10:11], v[16:17]
    dd 0x50202038    ; 0bbe0: v_add_nc_u64_e32 v[16:17], s[56:57], v[16:17]
    dd 0x02041c80    ; 0bbe4: v_cndmask_b32_e32 v2, 0, v14, vcc_lo
    dd 0x503c2436    ; 0bbe8: v_add_nc_u64_e32 v[30:31], s[54:55], v[18:19]
    dd 0x5040240a    ; 0bbec: v_add_nc_u64_e32 v[32:33], s[10:11], v[18:19]
    dd 0x50442438    ; 0bbf0: v_add_nc_u64_e32 v[34:35], s[56:57], v[18:19]
    dd 0xbf870004    ; 0bbf4: s_delay_alu instid0(VALU_DEP_4)
    dd 0x3e480482    ; 0bbf8: v_lshlrev_b64_e32 v[36:37], 2, v[2:3]
    dd 0xbf880f9f    ; 0bbfc: s_wait_alu depctr_va_vdst(0)
    dd 0xee05007c, 0x00000016, 0x0000001a    ; 0bc00: global_load_b32 v22, v[26:27], off
    dd 0xee05007c, 0x00000017, 0x0000001c    ; 0bc0c: global_load_b32 v23, v[28:29], off
    dd 0xee05007c, 0x00000018, 0x00000010    ; 0bc18: global_load_b32 v24, v[16:17], off
    dd 0xee05007c, 0x00000012, 0x0000001e    ; 0bc24: global_load_b32 v18, v[30:31], off
    dd 0xee05007c, 0x00000013, 0x00000020    ; 0bc30: global_load_b32 v19, v[32:33], off
    dd 0xbfc50004    ; 0bc3c: s_wait_xcnt 0x4
    dd 0xbf88ff93    ; 0bc40: s_wait_alu depctr_vm_vsrc(4)
    dd 0x50344836    ; 0bc44: v_add_nc_u64_e32 v[26:27], s[54:55], v[36:37]
    dd 0xbfc50003    ; 0bc48: s_wait_xcnt 0x3
    dd 0xbf88ff8f    ; 0bc4c: s_wait_alu depctr_vm_vsrc(3)
    dd 0x5038480a    ; 0bc50: v_add_nc_u64_e32 v[28:29], s[10:11], v[36:37]
    dd 0xbfc50001    ; 0bc54: s_wait_xcnt 0x1
    dd 0xbf88ff87    ; 0bc58: s_wait_alu depctr_vm_vsrc(1)
    dd 0x503c4838    ; 0bc5c: v_add_nc_u64_e32 v[30:31], s[56:57], v[36:37]
    dd 0xee05007c, 0x00000015, 0x00000022    ; 0bc60: global_load_b32 v21, v[34:35], off
    dd 0xbf882f9f    ; 0bc6c: s_wait_alu depctr_va_vdst(2)
    dd 0xee05007c, 0x00000002, 0x0000001a    ; 0bc70: global_load_b32 v2, v[26:27], off
    dd 0xbf881f9f    ; 0bc7c: s_wait_alu depctr_va_vdst(1)
    dd 0xee05007c, 0x00000010, 0x0000001c    ; 0bc80: global_load_b32 v16, v[28:29], off
    dd 0xbf880f9f    ; 0bc8c: s_wait_alu depctr_va_vdst(0)
    dd 0xee05007c, 0x00000011, 0x0000001e    ; 0bc90: global_load_b32 v17, v[30:31], off
    dd 0xbfc50000    ; 0bc9c: s_wait_xcnt 0x0
    dd 0xbe882003    ; 0bca0: s_and_saveexec_b32 s8, s3
    dd 0xbfa5004b    ; 0bca4: s_cbranch_execz 75
    dd 0xbf88ff8b    ; 0bca8: s_wait_alu depctr_vm_vsrc(2)
    dd 0xee05007c, 0x0000001a, 0x00000004    ; 0bcac: global_load_b32 v26, v[4:5], off
    dd 0xee05007c, 0x0000001b, 0x00000006    ; 0bcb8: global_load_b32 v27, v[6:7], off
    dd 0xbf88ff8f    ; 0bcc4: s_wait_alu depctr_vm_vsrc(3)
    dd 0xee05007c, 0x0000001d, 0x00000008    ; 0bcc8: global_load_b32 v29, v[8:9], off
    dd 0x4a380207    ; 0bcd4: v_add_nc_u32_e32 v28, s7, v1
    dd 0xbfc00002    ; 0bcd8: s_wait_loadcnt 0x2
    dd 0xbf88ff8f    ; 0bcdc: s_wait_alu depctr_vm_vsrc(3)
    dd 0xbf870091    ; 0bce0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf551095, 0x001c0081, 0x1e001a1c    ; 0bce4: v_dual_lshrrev_b32 v28, 21, v28 :: v_dual_lshlrev_b32 v30, 1, v26
    dd 0xd60b001c, 0x0479ff1c, 0x00000300    ; 0bcf0: v_mad_u32_u24 v28, v28, 0x300, v30
    dd 0x4a3c3cff, 0x00013400    ; 0bcfc: v_add_nc_u32_e32 v30, 0x13400, v30
    dd 0xbf881f9f    ; 0bd04: s_wait_alu depctr_va_vdst(1)
    dd 0xd8f07400, 0x1f00001c    ; 0bd08: ds_load_u16 v31, v28 offset:29696
    dd 0xbf880f9f    ; 0bd10: s_wait_alu depctr_va_vdst(0)
    dd 0xd8f00600, 0x2000001e    ; 0bd14: ds_load_u16 v32, v30 offset:1536
    dd 0xbf88ff83    ; 0bd1c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd8f00000, 0x1c00001e    ; 0bd20: ds_load_u16 v28, v30
    dd 0xbfc00001    ; 0bd28: s_wait_loadcnt 0x1
    dd 0xd834e420, 0x00001b0c    ; 0bd2c: ds_store_b32 v12, v27 offset:58400
    dd 0xbfc80003    ; 0bd34: s_wait_loadcnt_dscnt 0x3
    dd 0xbf88ff83    ; 0bd38: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a363f1d    ; 0bd3c: v_add_nc_u32_e32 v27, v29, v31
    dd 0xbf8700a1    ; 0bd40: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xcf552084, 0x001b008f, 0x21401b1d    ; 0bd44: v_dual_lshrrev_b32 v29, 4, v27 :: v_dual_bitop2_b32 v33, 15, v27 bitop3:0x40
    dd 0xbfc60002    ; 0bd50: s_wait_dscnt 0x2
    dd 0x4a3c411d    ; 0bd54: v_add_nc_u32_e32 v30, v29, v32
    dd 0xbf870112    ; 0bd58: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd44a0003, 0x02024280    ; 0bd5c: v_cmp_eq_u32_e64 s3, 0, v33
    dd 0x303e3c85    ; 0bd64: v_lshlrev_b32_e32 v31, 5, v30
    dd 0xbf870001    ; 0bd68: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd6560020, 0x047d0321    ; 0bd6c: v_lshl_or_b32 v32, v33, 1, v31
    dd 0xbf880f9f    ; 0bd74: s_wait_alu depctr_va_vdst(0)
    dd 0xd87ca400, 0x00001920    ; 0bd78: ds_store_b16 v32, v25 offset:41984
    dd 0xbfc50000    ; 0bd80: s_wait_xcnt 0x0
    dd 0x8b7e037e    ; 0bd84: s_and_b32 exec_lo, exec_lo, s3
    dd 0xbfa50012    ; 0bd88: s_cbranch_execz 18
    dd 0xbf88ff83    ; 0bd8c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd6350019, 0x047dff1e, 0xffffffe4    ; 0bd90: v_mad_u32 v25, v30, 0xffffffe4, v31
    dd 0xbfc60002    ; 0bd9c: s_wait_dscnt 0x2
    dd 0x7e38d71c    ; 0bda0: v_cvt_u32_u16_e32 v28, v28.l
    dd 0xbf870091    ; 0bda4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf45408c, 0x001d011c, 0x1b001b1d    ; 0bda8: v_dual_lshlrev_b32 v29, 12, v29 :: v_dual_sub_nc_u32 v27, v28, v27
    dd 0x26363690    ; 0bdb4: v_min_u32_e32 v27, 16, v27
    dd 0xbf870091    ; 0bdb8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x30363698    ; 0bdbc: v_lshlrev_b32_e32 v27, 24, v27
    dd 0xd658001a, 0x046a371d    ; 0bdc0: v_or3_b32 v26, v29, v27, v26
    dd 0xbf880f9f    ; 0bdc8: s_wait_alu depctr_va_vdst(0)
    dd 0xd834dd00, 0x00001a19    ; 0bdcc: ds_store_b32 v25, v26 offset:56576
    dd 0x8c7e087e    ; 0bdd4: s_or_b32 exec_lo, exec_lo, s8
    dd 0xbe832002    ; 0bdd8: s_and_saveexec_b32 s3, s2
    dd 0xbfa5003f    ; 0bddc: s_cbranch_execz 63
    dd 0xbfc00008    ; 0bde0: s_wait_loadcnt 0x8
    dd 0xbf88ff83    ; 0bde4: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf411007, 0x000d0081, 0x1a001619    ; 0bde8: v_dual_add_nc_u32 v25, s7, v13 :: v_dual_lshlrev_b32 v26, 1, v22
    dd 0xbe8200ff, 0x00013400    ; 0bdf4: s_mov_b32 s2, 0x13400
    dd 0xbf870481    ; 0bdfc: s_delay_alu instid0(VALU_DEP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf550095, 0x00190002, 0x1b001a19    ; 0be00: v_dual_lshrrev_b32 v25, 21, v25 :: v_dual_add_nc_u32 v27, s2, v26
    dd 0xbf870001    ; 0be0c: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd60b001a, 0x0469ff19, 0x00000300    ; 0be10: v_mad_u32_u24 v26, v25, 0x300, v26
    dd 0xbf880f9f    ; 0be1c: s_wait_alu depctr_va_vdst(0)
    dd 0xd8f00000, 0x1900001b    ; 0be20: ds_load_u16 v25, v27
    dd 0xbf88ff83    ; 0be28: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd8f00600, 0x1b00001b    ; 0be2c: ds_load_u16 v27, v27 offset:1536
    dd 0xd8f07400, 0x1a00001a    ; 0be34: ds_load_u16 v26, v26 offset:29696
    dd 0xbfc00006    ; 0be3c: s_wait_loadcnt 0x6
    dd 0xd834e820, 0x0000180c    ; 0be40: ds_store_b32 v12, v24 offset:59424
    dd 0xbfc60001    ; 0be48: s_wait_dscnt 0x1
    dd 0x4a2e3517    ; 0be4c: v_add_nc_u32_e32 v23, v23, v26
    dd 0xbf88ff83    ; 0be50: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870091    ; 0be54: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf552084, 0x0017008f, 0x1c401718    ; 0be58: v_dual_lshrrev_b32 v24, 4, v23 :: v_dual_bitop2_b32 v28, 15, v23 bitop3:0x40
    dd 0x4a343718    ; 0be64: v_add_nc_u32_e32 v26, v24, v27
    dd 0xbf870112    ; 0be68: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd44a0002, 0x02023880    ; 0be6c: v_cmp_eq_u32_e64 s2, 0, v28
    dd 0x30363485    ; 0be74: v_lshlrev_b32_e32 v27, 5, v26
    dd 0xbf870001    ; 0be78: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd656001c, 0x046d031c    ; 0be7c: v_lshl_or_b32 v28, v28, 1, v27
    dd 0xbf880f9f    ; 0be84: s_wait_alu depctr_va_vdst(0)
    dd 0xd87ca400, 0x0000141c    ; 0be88: ds_store_b16 v28, v20 offset:41984
    dd 0x8b7e027e    ; 0be90: s_and_b32 exec_lo, exec_lo, s2
    dd 0xbfa50011    ; 0be94: s_cbranch_execz 17
    dd 0xbf88ff83    ; 0be98: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd6350014, 0x046dff1a, 0xffffffe4    ; 0be9c: v_mad_u32 v20, v26, 0xffffffe4, v27
    dd 0x7e32d719    ; 0bea8: v_cvt_u32_u16_e32 v25, v25.l
    dd 0xbf870091    ; 0beac: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf45408c, 0x00180119, 0x17001718    ; 0beb0: v_dual_lshlrev_b32 v24, 12, v24 :: v_dual_sub_nc_u32 v23, v25, v23
    dd 0x262e2e90    ; 0bebc: v_min_u32_e32 v23, 16, v23
    dd 0xbf870091    ; 0bec0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x302e2e98    ; 0bec4: v_lshlrev_b32_e32 v23, 24, v23
    dd 0xd6580016, 0x045a2f18    ; 0bec8: v_or3_b32 v22, v24, v23, v22
    dd 0xbf880f9f    ; 0bed0: s_wait_alu depctr_va_vdst(0)
    dd 0xd834dd00, 0x00001614    ; 0bed4: ds_store_b32 v20, v22 offset:56576
    dd 0x8c7e037e    ; 0bedc: s_or_b32 exec_lo, exec_lo, s3
    dd 0xbe822001    ; 0bee0: s_and_saveexec_b32 s2, s1
    dd 0xbfa5003f    ; 0bee4: s_cbranch_execz 63
    dd 0xbfc00005    ; 0bee8: s_wait_loadcnt 0x5
    dd 0xbf88ff83    ; 0beec: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf411007, 0x000b0081, 0x16001214    ; 0bef0: v_dual_add_nc_u32 v20, s7, v11 :: v_dual_lshlrev_b32 v22, 1, v18
    dd 0xbe8100ff, 0x00013400    ; 0befc: s_mov_b32 s1, 0x13400
    dd 0xbf870481    ; 0bf04: s_delay_alu instid0(VALU_DEP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf550095, 0x00140001, 0x17001614    ; 0bf08: v_dual_lshrrev_b32 v20, 21, v20 :: v_dual_add_nc_u32 v23, s1, v22
    dd 0xbf870001    ; 0bf14: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd60b0016, 0x0459ff14, 0x00000300    ; 0bf18: v_mad_u32_u24 v22, v20, 0x300, v22
    dd 0xbf880f9f    ; 0bf24: s_wait_alu depctr_va_vdst(0)
    dd 0xd8f00000, 0x14000017    ; 0bf28: ds_load_u16 v20, v23
    dd 0xbf88ff83    ; 0bf30: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd8f00600, 0x17000017    ; 0bf34: ds_load_u16 v23, v23 offset:1536
    dd 0xd8f07400, 0x16000016    ; 0bf3c: ds_load_u16 v22, v22 offset:29696
    dd 0xbfc00003    ; 0bf44: s_wait_loadcnt 0x3
    dd 0xd834ec20, 0x0000150c    ; 0bf48: ds_store_b32 v12, v21 offset:60448
    dd 0xbfc60001    ; 0bf50: s_wait_dscnt 0x1
    dd 0x4a262d13    ; 0bf54: v_add_nc_u32_e32 v19, v19, v22
    dd 0xbf88ff83    ; 0bf58: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870091    ; 0bf5c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf552084, 0x0013008f, 0x18401315    ; 0bf60: v_dual_lshrrev_b32 v21, 4, v19 :: v_dual_bitop2_b32 v24, 15, v19 bitop3:0x40
    dd 0x4a2c2f15    ; 0bf6c: v_add_nc_u32_e32 v22, v21, v23
    dd 0xbf870112    ; 0bf70: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd44a0001, 0x02023080    ; 0bf74: v_cmp_eq_u32_e64 s1, 0, v24
    dd 0x302e2c85    ; 0bf7c: v_lshlrev_b32_e32 v23, 5, v22
    dd 0xbf870001    ; 0bf80: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd6560018, 0x045d0318    ; 0bf84: v_lshl_or_b32 v24, v24, 1, v23
    dd 0xbf880f9f    ; 0bf8c: s_wait_alu depctr_va_vdst(0)
    dd 0xd87ca400, 0x00000f18    ; 0bf90: ds_store_b16 v24, v15 offset:41984
    dd 0x8b7e017e    ; 0bf98: s_and_b32 exec_lo, exec_lo, s1
    dd 0xbfa50011    ; 0bf9c: s_cbranch_execz 17
    dd 0xbf88ff83    ; 0bfa0: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd635000f, 0x045dff16, 0xffffffe4    ; 0bfa4: v_mad_u32 v15, v22, 0xffffffe4, v23
    dd 0x7e28d714    ; 0bfb0: v_cvt_u32_u16_e32 v20, v20.l
    dd 0xbf870091    ; 0bfb4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf45408c, 0x00150114, 0x13001315    ; 0bfb8: v_dual_lshlrev_b32 v21, 12, v21 :: v_dual_sub_nc_u32 v19, v20, v19
    dd 0x26262690    ; 0bfc4: v_min_u32_e32 v19, 16, v19
    dd 0xbf870091    ; 0bfc8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x30262698    ; 0bfcc: v_lshlrev_b32_e32 v19, 24, v19
    dd 0xd6580012, 0x044a2715    ; 0bfd0: v_or3_b32 v18, v21, v19, v18
    dd 0xbf880f9f    ; 0bfd8: s_wait_alu depctr_va_vdst(0)
    dd 0xd834dd00, 0x0000120f    ; 0bfdc: ds_store_b32 v15, v18 offset:56576
    dd 0x8c7e027e    ; 0bfe4: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbe81206a    ; 0bfe8: s_and_saveexec_b32 s1, vcc_lo
    dd 0xbfa5fed1    ; 0bfec: s_cbranch_execz 65233
    dd 0xbf88ff83    ; 0bff0: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a1e1407    ; 0bff4: v_add_nc_u32_e32 v15, s7, v10
    dd 0xbfc00002    ; 0bff8: s_wait_loadcnt 0x2
    dd 0xbf870091    ; 0bffc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf455081, 0x00020095, 0x0f000f12    ; 0c000: v_dual_lshlrev_b32 v18, 1, v2 :: v_dual_lshrrev_b32 v15, 21, v15
    dd 0x4a2624ff, 0x00013400    ; 0c00c: v_add_nc_u32_e32 v19, 0x13400, v18
    dd 0xbf870002    ; 0c014: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd60b0012, 0x0449ff0f, 0x00000300    ; 0c018: v_mad_u32_u24 v18, v15, 0x300, v18
    dd 0xbf880f9f    ; 0c024: s_wait_alu depctr_va_vdst(0)
    dd 0xd8f00000, 0x0f000013    ; 0c028: ds_load_u16 v15, v19
    dd 0xbf88ff83    ; 0c030: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd8f00600, 0x13000013    ; 0c034: ds_load_u16 v19, v19 offset:1536
    dd 0xd8f07400, 0x12000012    ; 0c03c: ds_load_u16 v18, v18 offset:29696
    dd 0xbfc00000    ; 0c044: s_wait_loadcnt 0x0
    dd 0xd834f020, 0x0000110c    ; 0c048: ds_store_b32 v12, v17 offset:61472
    dd 0xbfc60001    ; 0c050: s_wait_dscnt 0x1
    dd 0x4a202510    ; 0c054: v_add_nc_u32_e32 v16, v16, v18
    dd 0xbf88ff83    ; 0c058: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870091    ; 0c05c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf552084, 0x0010008f, 0x14401011    ; 0c060: v_dual_lshrrev_b32 v17, 4, v16 :: v_dual_bitop2_b32 v20, 15, v16 bitop3:0x40
    dd 0x4a242711    ; 0c06c: v_add_nc_u32_e32 v18, v17, v19
    dd 0xbf870112    ; 0c070: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x7c942880    ; 0c074: v_cmp_eq_u32_e32 vcc_lo, 0, v20
    dd 0x30262485    ; 0c078: v_lshlrev_b32_e32 v19, 5, v18
    dd 0xbf870001    ; 0c07c: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd6560014, 0x044d0314    ; 0c080: v_lshl_or_b32 v20, v20, 1, v19
    dd 0xbf880f9f    ; 0c088: s_wait_alu depctr_va_vdst(0)
    dd 0xd87ca400, 0x00000e14    ; 0c08c: ds_store_b16 v20, v14 offset:41984
    dd 0x8b7e6a7e    ; 0c094: s_and_b32 exec_lo, exec_lo, vcc_lo
    dd 0xbfa5fea6    ; 0c098: s_cbranch_execz 65190
    dd 0xbf88ff83    ; 0c09c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd635000e, 0x044dff12, 0xffffffe4    ; 0c0a0: v_mad_u32 v14, v18, 0xffffffe4, v19
    dd 0x7e1ed70f    ; 0c0ac: v_cvt_u32_u16_e32 v15, v15.l
    dd 0xbf870091    ; 0c0b0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf45408c, 0x0011010f, 0x0f001011    ; 0c0b4: v_dual_lshlrev_b32 v17, 12, v17 :: v_dual_sub_nc_u32 v15, v15, v16
    dd 0x261e1e90    ; 0c0c0: v_min_u32_e32 v15, 16, v15
    dd 0xbf870091    ; 0c0c4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x301e1e98    ; 0c0c8: v_lshlrev_b32_e32 v15, 24, v15
    dd 0xd6580002, 0x040a1f11    ; 0c0cc: v_or3_b32 v2, v17, v15, v2
    dd 0xbf880f9f    ; 0c0d4: s_wait_alu depctr_va_vdst(0)
    dd 0xd834dd00, 0x0000020e    ; 0c0d8: ds_store_b32 v14, v2 offset:56576
    dd 0xbfa0fe94    ; 0c0e0: s_branch 65172
    dd 0xbe890080    ; 0c0e4: s_mov_b32 s9, 0
    dd 0xbe980080    ; 0c0e8: s_mov_b32 s24, 0
    dd 0xbe8a007e    ; 0c0ec: s_mov_b32 s10, exec_lo
    dd 0x7d88664b    ; 0c0f0: v_cmpx_gt_i32_e32 s75, v51
    dd 0xbfa503a7    ; 0c0f4: s_cbranch_execz 935
    dd 0xbf88ff83    ; 0c0f8: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd6fa0002, 0x02007b0c    ; 0c0fc: v_mad_nc_u64_u32 v[2:3], v12, s61, 0
    dd 0xca220080, 0x05046a82    ; 0c104: v_dual_mov_b32 v5, 0 :: v_dual_lshlrev_b32 v4, 2, v53
    dd 0xd4440001, 0x0202684b    ; 0c10c: v_cmp_gt_i32_e64 s1, s75, v52
    dd 0xcf59209f, 0x000c00c0, 0x0d143506    ; 0c114: v_dual_ashrrev_i32 v6, 31, v12 :: v_dual_bitop2_b32 v13, 64, v53 bitop3:0x14
    dd 0xbf882f9f    ; 0c120: s_wait_alu depctr_va_vdst(2)
    dd 0xee05c030, 0x0000000e, 0x00000004    ; 0c124: global_load_b128 v[14:17], v4, s[48:49]
    dd 0xbfc50000    ; 0c130: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 0c134: s_wait_alu depctr_vm_vsrc(0)
    dd 0x50080832    ; 0c138: v_add_nc_u64_e32 v[4:5], s[50:51], v[4:5]
    dd 0xd5010007, 0x00066880    ; 0c13c: v_cndmask_b32_e64 v7, 0, v52, s1
    dd 0xd6350003, 0x040c7b06    ; 0c144: v_mad_u32 v3, v6, s61, v3
    dd 0xbf870112    ; 0c14c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x4a0c0e42    ; 0c150: v_add_nc_u32_e32 v6, s66, v7
    dd 0xd6520002, 0x04110502    ; 0c154: v_lshl_add_u64 v[2:3], v[2:3], 2, v[4:5]
    dd 0xbf870002    ; 0c15c: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd6fa000a, 0x02007b06    ; 0c160: v_mad_nc_u64_u32 v[10:11], v6, s61, 0
    dd 0x34240c9f    ; 0c168: v_ashrrev_i32_e32 v18, 31, v6
    dd 0xbf880f9f    ; 0c16c: s_wait_alu depctr_va_vdst(0)
    dd 0xee05c07c, 0x00000006, 0x00000002    ; 0c170: global_load_b128 v[6:9], v[2:3], off
    dd 0xd635000b, 0x042c7b12    ; 0c17c: v_mad_u32 v11, v18, s61, v11
    dd 0xbfc50000    ; 0c184: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 0c188: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870001    ; 0c18c: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd6520002, 0x0411050a    ; 0c190: v_lshl_add_u64 v[2:3], v[10:11], 2, v[4:5]
    dd 0xbf880f9f    ; 0c198: s_wait_alu depctr_va_vdst(0)
    dd 0xee05c07c, 0x00000002, 0x00000002    ; 0c19c: global_load_b128 v[2:5], v[2:3], off
    dd 0xbfc00001    ; 0c1a8: s_wait_loadcnt 0x1
    dd 0xc9081d06, 0x13141f07    ; 0c1ac: v_dual_add_f32 v19, v6, v14 :: v_dual_add_f32 v20, v7, v15
    dd 0xcc29400a, 0x1a022108    ; 0c1b4: v_pk_add_f32 v[10:11], v[8:9], v[16:17]
    dd 0xbf870091    ; 0c1bc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd62a0012, 0x042a2913    ; 0c1c0: v_max3_num_f32 v18, v19, v20, v10
    dd 0x2c2e1712    ; 0c1c8: v_max_num_f32_e32 v23, v18, v11
    dd 0xbf8701c1    ; 0c1cc: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_3)
    dd 0x7e2402fa, 0xff016117    ; 0c1d0: v_mov_b32_dpp v18, v23 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbfc00000    ; 0c1d8: s_wait_loadcnt 0x0
    dd 0xc9081d02, 0x0e0e1f03    ; 0c1dc: v_dual_add_f32 v14, v2, v14 :: v_dual_add_f32 v15, v3, v15
    dd 0xc9082104, 0x10102305    ; 0c1e4: v_dual_add_f32 v16, v4, v16 :: v_dual_add_f32 v17, v5, v17
    dd 0x2c2a2517    ; 0c1ec: v_max_num_f32_e32 v21, v23, v18
    dd 0xbf870112    ; 0c1f0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd62a0012, 0x04421f0e    ; 0c1f4: v_max3_num_f32 v18, v14, v15, v16
    dd 0x7e2c02fa, 0xff016215    ; 0c1fc: v_mov_b32_dpp v22, v21 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0c204: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xca942312, 0x12142d15    ; 0c208: v_dual_max_num_f32 v18, v18, v17 :: v_dual_max_num_f32 v21, v21, v22
    dd 0x7e2c02fa, 0xff016112    ; 0c210: v_mov_b32_dpp v22, v18 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf870092    ; 0c218: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x7e3002fa, 0xff016415    ; 0c21c: v_mov_b32_dpp v24, v21 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xca942d12, 0x16143115    ; 0c224: v_dual_max_num_f32 v22, v18, v22 :: v_dual_max_num_f32 v21, v21, v24
    dd 0xbf870111    ; 0c22c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x7e3002fa, 0xff016216    ; 0c230: v_mov_b32_dpp v24, v22 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0x7e3202fa, 0xff016815    ; 0c238: v_mov_b32_dpp v25, v21 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0c240: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf28a116, 0x00180115, 0x18001916    ; 0c244: v_dual_max_num_f32 v22, v22, v24 :: v_dual_max_num_f32 v24, v21, v25
    dd 0x7e2a02fa, 0xff016416    ; 0c250: v_mov_b32_dpp v21, v22 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf881f9f    ; 0c258: s_wait_alu depctr_va_vdst(1)
    dd 0xdacc0000, 0x1900180d    ; 0c25c: ds_bpermute_b32 v25, v13, v24
    dd 0x2c2a2b16    ; 0c264: v_max_num_f32_e32 v21, v22, v21
    dd 0xbf870091    ; 0c268: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x7e2c02fa, 0xff016815    ; 0c26c: v_mov_b32_dpp v22, v21 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0x2c2a2d15    ; 0c274: v_max_num_f32_e32 v21, v21, v22
    dd 0xbf880f9f    ; 0c278: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x1600150d    ; 0c27c: ds_bpermute_b32 v22, v13, v21
    dd 0xbfc60001    ; 0c284: s_wait_dscnt 0x1
    dd 0xbf88ff83    ; 0c288: s_wait_alu depctr_vm_vsrc(0)
    dd 0x2c303318    ; 0c28c: v_max_num_f32_e32 v24, v24, v25
    dd 0xbf870001    ; 0c290: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd4120005, 0x02023117    ; 0c294: v_cmp_eq_f32_e64 s5, v23, v24
    dd 0xd4120004, 0x0202310b    ; 0c29c: v_cmp_eq_f32_e64 s4, v11, v24
    dd 0xd4120003, 0x0202310a    ; 0c2a4: v_cmp_eq_f32_e64 s3, v10, v24
    dd 0x7c243114    ; 0c2ac: v_cmp_eq_f32_e32 vcc_lo, v20, v24
    dd 0xd41d0002, 0x02023113    ; 0c2b0: v_cmp_neq_f32_e64 s2, v19, v24
    dd 0xbe870805    ; 0c2b8: s_ctz_i32_b32 s7, s5
    dd 0xd5010017, 0x00110680    ; 0c2bc: v_cndmask_b32_e64 v23, 0, 3, s4
    dd 0xbf078005    ; 0c2c4: s_cmp_lg_u32 s5, 0
    dd 0x98068007    ; 0c2c8: s_cselect_b32 s6, s7, 0
    dd 0x8108c105    ; 0c2cc: s_add_co_i32 s8, s5, -1
    dd 0xbf8700a1    ; 0c2d0: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd5010017, 0x000d0517    ; 0c2d4: v_cndmask_b32_e64 v23, v23, 2, s3
    dd 0x8b080805    ; 0c2dc: s_and_b32 s8, s5, s8
    dd 0xd5010017, 0x01a90317    ; 0c2e0: v_cndmask_b32_e64 v23, v23, 1, vcc_lo
    dd 0xbf870091    ; 0c2e8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010017, 0x000a2e80    ; 0c2ec: v_cndmask_b32_e64 v23, 0, v23, s2
    dd 0x38306b17    ; 0c2f4: v_or_b32_e32 v24, v23, v53
    dd 0xbfa20696    ; 0c2f8: s_cbranch_scc1 1686
    dd 0xd5010019, 0x00121306    ; 0c2fc: v_cndmask_b32_e64 v25, v6, v9, s4
    dd 0xbf8701a2    ; 0c304: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xd760000d, 0x02000d18    ; 0c308: v_readlane_b32 s13, v24, s6
    dd 0xd44a0004, 0x02020206    ; 0c310: v_cmp_eq_u32_e64 s4, s6, v1
    dd 0xd5010018, 0x000e1119    ; 0c318: v_cndmask_b32_e64 v24, v25, v8, s3
    dd 0xbf870091    ; 0c320: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x02300f18    ; 0c324: v_cndmask_b32_e32 v24, v24, v7, vcc_lo
    dd 0xd5010018, 0x000a3106    ; 0c328: v_cndmask_b32_e64 v24, v6, v24, s2
    dd 0xbf870001    ; 0c330: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd760000b, 0x02000d18    ; 0c334: v_readlane_b32 s11, v24, s6
    dd 0xbe862004    ; 0c33c: s_and_saveexec_b32 s6, s4
    dd 0xbfa50014    ; 0c340: s_cbranch_execz 20
    dd 0xd44d0003, 0x02022e80    ; 0c344: v_cmp_ne_u32_e64 s3, 0, v23
    dd 0xd44d0004, 0x02022e83    ; 0c34c: v_cmp_ne_u32_e64 s4, 3, v23
    dd 0xd44d0005, 0x02022e82    ; 0c354: v_cmp_ne_u32_e64 s5, 2, v23
    dd 0x8b026a02    ; 0c35c: s_and_b32 s2, s2, vcc_lo
    dd 0xbf870009    ; 0c360: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xd5010014, 0x0009ff14, 0xff800000    ; 0c364: v_cndmask_b32_e64 v20, v20, 0xff800000, s2
    dd 0xd5010013, 0x000e26ff, 0xff800000    ; 0c370: v_cndmask_b32_e64 v19, 0xff800000, v19, s3
    dd 0xd501000b, 0x001216ff, 0xff800000    ; 0c37c: v_cndmask_b32_e64 v11, 0xff800000, v11, s4
    dd 0xd501000a, 0x001614ff, 0xff800000    ; 0c388: v_cndmask_b32_e64 v10, 0xff800000, v10, s5
    dd 0x8c7e067e    ; 0c394: s_or_b32 exec_lo, exec_lo, s6
    dd 0xbfc60000    ; 0c398: s_wait_dscnt 0x0
    dd 0x2c2a2d15    ; 0c39c: v_max_num_f32_e32 v21, v21, v22
    dd 0xbf870001    ; 0c3a0: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd4120005, 0x02022b12    ; 0c3a4: v_cmp_eq_f32_e64 s5, v18, v21
    dd 0xd4120004, 0x02022b11    ; 0c3ac: v_cmp_eq_f32_e64 s4, v17, v21
    dd 0xd4120003, 0x02022b10    ; 0c3b4: v_cmp_eq_f32_e64 s3, v16, v21
    dd 0x7c242b0f    ; 0c3bc: v_cmp_eq_f32_e32 vcc_lo, v15, v21
    dd 0xd41d0002, 0x02022b0e    ; 0c3c0: v_cmp_neq_f32_e64 s2, v14, v21
    dd 0xbe870805    ; 0c3c8: s_ctz_i32_b32 s7, s5
    dd 0xd5010015, 0x00110680    ; 0c3cc: v_cndmask_b32_e64 v21, 0, 3, s4
    dd 0xbf078005    ; 0c3d4: s_cmp_lg_u32 s5, 0
    dd 0x98068007    ; 0c3d8: s_cselect_b32 s6, s7, 0
    dd 0x8108c105    ; 0c3dc: s_add_co_i32 s8, s5, -1
    dd 0xbf8700a1    ; 0c3e0: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd5010015, 0x000d0515    ; 0c3e4: v_cndmask_b32_e64 v21, v21, 2, s3
    dd 0x8b080805    ; 0c3ec: s_and_b32 s8, s5, s8
    dd 0xd5010015, 0x01a90315    ; 0c3f0: v_cndmask_b32_e64 v21, v21, 1, vcc_lo
    dd 0xbf870091    ; 0c3f8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010015, 0x000a2a80    ; 0c3fc: v_cndmask_b32_e64 v21, 0, v21, s2
    dd 0x382c6b15    ; 0c404: v_or_b32_e32 v22, v21, v53
    dd 0xbfa20678    ; 0c408: s_cbranch_scc1 1656
    dd 0xd5010017, 0x00120b02    ; 0c40c: v_cndmask_b32_e64 v23, v2, v5, s4
    dd 0xbf8701a2    ; 0c414: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xd760000e, 0x02000d16    ; 0c418: v_readlane_b32 s14, v22, s6
    dd 0xd44a0004, 0x02020206    ; 0c420: v_cmp_eq_u32_e64 s4, s6, v1
    dd 0xd5010016, 0x000e0917    ; 0c428: v_cndmask_b32_e64 v22, v23, v4, s3
    dd 0xbf870091    ; 0c430: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x022c0716    ; 0c434: v_cndmask_b32_e32 v22, v22, v3, vcc_lo
    dd 0xd5010016, 0x000a2d02    ; 0c438: v_cndmask_b32_e64 v22, v2, v22, s2
    dd 0xbf870001    ; 0c440: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd760000c, 0x02000d16    ; 0c444: v_readlane_b32 s12, v22, s6
    dd 0xbe862004    ; 0c44c: s_and_saveexec_b32 s6, s4
    dd 0xbfa50018    ; 0c450: s_cbranch_execz 24
    dd 0xd44d0003, 0x02022a80    ; 0c454: v_cmp_ne_u32_e64 s3, 0, v21
    dd 0xd44d0004, 0x02022a82    ; 0c45c: v_cmp_ne_u32_e64 s4, 2, v21
    dd 0xd44d0005, 0x02022a83    ; 0c464: v_cmp_ne_u32_e64 s5, 3, v21
    dd 0x8b026a02    ; 0c46c: s_and_b32 s2, s2, vcc_lo
    dd 0xbf870149    ; 0c470: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_3) | instid1(VALU_DEP_2)
    dd 0xd501000f, 0x0009ff0f, 0xff800000    ; 0c474: v_cndmask_b32_e64 v15, v15, 0xff800000, s2
    dd 0xd501000e, 0x000e1cff, 0xff800000    ; 0c480: v_cndmask_b32_e64 v14, 0xff800000, v14, s3
    dd 0xd5010010, 0x001220ff, 0xff800000    ; 0c48c: v_cndmask_b32_e64 v16, 0xff800000, v16, s4
    dd 0xd5010011, 0x001622ff, 0xff800000    ; 0c498: v_cndmask_b32_e64 v17, 0xff800000, v17, s5
    dd 0xd62a0012, 0x04421f0e    ; 0c4a4: v_max3_num_f32 v18, v14, v15, v16
    dd 0xbf870001    ; 0c4ac: s_delay_alu instid0(VALU_DEP_1)
    dd 0x2c242312    ; 0c4b0: v_max_num_f32_e32 v18, v18, v17
    dd 0x8c7e067e    ; 0c4b4: s_or_b32 exec_lo, exec_lo, s6
    dd 0xbf870121    ; 0c4b8: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x7e2a02fa, 0xff016112    ; 0c4bc: v_mov_b32_dpp v21, v18 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xd62a0016, 0x042a2913    ; 0c4c4: v_max3_num_f32 v22, v19, v20, v10
    dd 0x2c2a2b12    ; 0c4cc: v_max_num_f32_e32 v21, v18, v21
    dd 0xbf870112    ; 0c4d0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x2c2e1716    ; 0c4d4: v_max_num_f32_e32 v23, v22, v11
    dd 0x7e2c02fa, 0xff016215    ; 0c4d8: v_mov_b32_dpp v22, v21 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870092    ; 0c4e0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x7e3002fa, 0xff016117    ; 0c4e4: v_mov_b32_dpp v24, v23 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xca942d15, 0x15163117    ; 0c4ec: v_dual_max_num_f32 v21, v21, v22 :: v_dual_max_num_f32 v22, v23, v24
    dd 0xbf870111    ; 0c4f4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x7e3002fa, 0xff016415    ; 0c4f8: v_mov_b32_dpp v24, v21 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0x7e3202fa, 0xff016216    ; 0c500: v_mov_b32_dpp v25, v22 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0c508: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xca943115, 0x15163316    ; 0c50c: v_dual_max_num_f32 v21, v21, v24 :: v_dual_max_num_f32 v22, v22, v25
    dd 0x7e3002fa, 0xff016815    ; 0c514: v_mov_b32_dpp v24, v21 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf870092    ; 0c51c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x7e3202fa, 0xff016416    ; 0c520: v_mov_b32_dpp v25, v22 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xca943115, 0x15183316    ; 0c528: v_dual_max_num_f32 v21, v21, v24 :: v_dual_max_num_f32 v24, v22, v25
    dd 0xbf880f9f    ; 0c530: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x1600150d    ; 0c534: ds_bpermute_b32 v22, v13, v21
    dd 0x7e3202fa, 0xff016818    ; 0c53c: v_mov_b32_dpp v25, v24 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf8700d1    ; 0c544: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_4) | instid1(VALU_DEP_1)
    dd 0x2c303318    ; 0c548: v_max_num_f32_e32 v24, v24, v25
    dd 0xbf880f9f    ; 0c54c: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x1900180d    ; 0c550: ds_bpermute_b32 v25, v13, v24
    dd 0xbfc60000    ; 0c558: s_wait_dscnt 0x0
    dd 0x2c303318    ; 0c55c: v_max_num_f32_e32 v24, v24, v25
    dd 0xd4120005, 0x02023117    ; 0c560: v_cmp_eq_f32_e64 s5, v23, v24
    dd 0xd4120004, 0x0202310b    ; 0c568: v_cmp_eq_f32_e64 s4, v11, v24
    dd 0xd4120003, 0x0202310a    ; 0c570: v_cmp_eq_f32_e64 s3, v10, v24
    dd 0x7c243114    ; 0c578: v_cmp_eq_f32_e32 vcc_lo, v20, v24
    dd 0xd41d0002, 0x02023113    ; 0c57c: v_cmp_neq_f32_e64 s2, v19, v24
    dd 0xbe870805    ; 0c584: s_ctz_i32_b32 s7, s5
    dd 0xd5010017, 0x00110680    ; 0c588: v_cndmask_b32_e64 v23, 0, 3, s4
    dd 0xbf078005    ; 0c590: s_cmp_lg_u32 s5, 0
    dd 0x98068007    ; 0c594: s_cselect_b32 s6, s7, 0
    dd 0x8108c105    ; 0c598: s_add_co_i32 s8, s5, -1
    dd 0xbf8700a1    ; 0c59c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd5010017, 0x000d0517    ; 0c5a0: v_cndmask_b32_e64 v23, v23, 2, s3
    dd 0x8b080805    ; 0c5a8: s_and_b32 s8, s5, s8
    dd 0xd5010017, 0x01a90317    ; 0c5ac: v_cndmask_b32_e64 v23, v23, 1, vcc_lo
    dd 0xbf8700a1    ; 0c5b4: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd5010017, 0x000a2e80    ; 0c5b8: v_cndmask_b32_e64 v23, 0, v23, s2
    dd 0xbf88ff83    ; 0c5c0: s_wait_alu depctr_vm_vsrc(0)
    dd 0x38306b17    ; 0c5c4: v_or_b32_e32 v24, v23, v53
    dd 0xbfa2062e    ; 0c5c8: s_cbranch_scc1 1582
    dd 0xd5010019, 0x00121306    ; 0c5cc: v_cndmask_b32_e64 v25, v6, v9, s4
    dd 0xbf8701a2    ; 0c5d4: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xd7600011, 0x02000d18    ; 0c5d8: v_readlane_b32 s17, v24, s6
    dd 0xd44a0004, 0x02020206    ; 0c5e0: v_cmp_eq_u32_e64 s4, s6, v1
    dd 0xd5010018, 0x000e1119    ; 0c5e8: v_cndmask_b32_e64 v24, v25, v8, s3
    dd 0xbf870091    ; 0c5f0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x02300f18    ; 0c5f4: v_cndmask_b32_e32 v24, v24, v7, vcc_lo
    dd 0xd5010018, 0x000a3106    ; 0c5f8: v_cndmask_b32_e64 v24, v6, v24, s2
    dd 0xbf870001    ; 0c600: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd760000f, 0x02000d18    ; 0c604: v_readlane_b32 s15, v24, s6
    dd 0xbe862004    ; 0c60c: s_and_saveexec_b32 s6, s4
    dd 0xbfa50014    ; 0c610: s_cbranch_execz 20
    dd 0xd44d0003, 0x02022e80    ; 0c614: v_cmp_ne_u32_e64 s3, 0, v23
    dd 0xd44d0004, 0x02022e82    ; 0c61c: v_cmp_ne_u32_e64 s4, 2, v23
    dd 0xd44d0005, 0x02022e83    ; 0c624: v_cmp_ne_u32_e64 s5, 3, v23
    dd 0x8b026a02    ; 0c62c: s_and_b32 s2, s2, vcc_lo
    dd 0xbf870009    ; 0c630: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xd5010014, 0x0009ff14, 0xff800000    ; 0c634: v_cndmask_b32_e64 v20, v20, 0xff800000, s2
    dd 0xd5010013, 0x000e26ff, 0xff800000    ; 0c640: v_cndmask_b32_e64 v19, 0xff800000, v19, s3
    dd 0xd501000a, 0x001214ff, 0xff800000    ; 0c64c: v_cndmask_b32_e64 v10, 0xff800000, v10, s4
    dd 0xd501000b, 0x001616ff, 0xff800000    ; 0c658: v_cndmask_b32_e64 v11, 0xff800000, v11, s5
    dd 0x8c7e067e    ; 0c664: s_or_b32 exec_lo, exec_lo, s6
    dd 0x2c2a2d15    ; 0c668: v_max_num_f32_e32 v21, v21, v22
    dd 0xbf870001    ; 0c66c: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd4120005, 0x02022b12    ; 0c670: v_cmp_eq_f32_e64 s5, v18, v21
    dd 0xd4120004, 0x02022b11    ; 0c678: v_cmp_eq_f32_e64 s4, v17, v21
    dd 0xd4120003, 0x02022b10    ; 0c680: v_cmp_eq_f32_e64 s3, v16, v21
    dd 0x7c242b0f    ; 0c688: v_cmp_eq_f32_e32 vcc_lo, v15, v21
    dd 0xd41d0002, 0x02022b0e    ; 0c68c: v_cmp_neq_f32_e64 s2, v14, v21
    dd 0xbe870805    ; 0c694: s_ctz_i32_b32 s7, s5
    dd 0xd5010015, 0x00110680    ; 0c698: v_cndmask_b32_e64 v21, 0, 3, s4
    dd 0xbf078005    ; 0c6a0: s_cmp_lg_u32 s5, 0
    dd 0x98068007    ; 0c6a4: s_cselect_b32 s6, s7, 0
    dd 0x8108c105    ; 0c6a8: s_add_co_i32 s8, s5, -1
    dd 0xbf8700a1    ; 0c6ac: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd5010015, 0x000d0515    ; 0c6b0: v_cndmask_b32_e64 v21, v21, 2, s3
    dd 0x8b080805    ; 0c6b8: s_and_b32 s8, s5, s8
    dd 0xd5010015, 0x01a90315    ; 0c6bc: v_cndmask_b32_e64 v21, v21, 1, vcc_lo
    dd 0xbf870091    ; 0c6c4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010015, 0x000a2a80    ; 0c6c8: v_cndmask_b32_e64 v21, 0, v21, s2
    dd 0x382c6b15    ; 0c6d0: v_or_b32_e32 v22, v21, v53
    dd 0xbfa20611    ; 0c6d4: s_cbranch_scc1 1553
    dd 0xd5010017, 0x00120b02    ; 0c6d8: v_cndmask_b32_e64 v23, v2, v5, s4
    dd 0xbf8701a2    ; 0c6e0: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xd7600012, 0x02000d16    ; 0c6e4: v_readlane_b32 s18, v22, s6
    dd 0xd44a0004, 0x02020206    ; 0c6ec: v_cmp_eq_u32_e64 s4, s6, v1
    dd 0xd5010016, 0x000e0917    ; 0c6f4: v_cndmask_b32_e64 v22, v23, v4, s3
    dd 0xbf870091    ; 0c6fc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x022c0716    ; 0c700: v_cndmask_b32_e32 v22, v22, v3, vcc_lo
    dd 0xd5010016, 0x000a2d02    ; 0c704: v_cndmask_b32_e64 v22, v2, v22, s2
    dd 0xbf870001    ; 0c70c: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd7600010, 0x02000d16    ; 0c710: v_readlane_b32 s16, v22, s6
    dd 0xbe862004    ; 0c718: s_and_saveexec_b32 s6, s4
    dd 0xbfa50018    ; 0c71c: s_cbranch_execz 24
    dd 0xd44d0003, 0x02022a80    ; 0c720: v_cmp_ne_u32_e64 s3, 0, v21
    dd 0xd44d0004, 0x02022a82    ; 0c728: v_cmp_ne_u32_e64 s4, 2, v21
    dd 0xd44d0005, 0x02022a83    ; 0c730: v_cmp_ne_u32_e64 s5, 3, v21
    dd 0x8b026a02    ; 0c738: s_and_b32 s2, s2, vcc_lo
    dd 0xbf870149    ; 0c73c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_3) | instid1(VALU_DEP_2)
    dd 0xd501000f, 0x0009ff0f, 0xff800000    ; 0c740: v_cndmask_b32_e64 v15, v15, 0xff800000, s2
    dd 0xd501000e, 0x000e1cff, 0xff800000    ; 0c74c: v_cndmask_b32_e64 v14, 0xff800000, v14, s3
    dd 0xd5010010, 0x001220ff, 0xff800000    ; 0c758: v_cndmask_b32_e64 v16, 0xff800000, v16, s4
    dd 0xd5010011, 0x001622ff, 0xff800000    ; 0c764: v_cndmask_b32_e64 v17, 0xff800000, v17, s5
    dd 0xd62a0012, 0x04421f0e    ; 0c770: v_max3_num_f32 v18, v14, v15, v16
    dd 0xbf870001    ; 0c778: s_delay_alu instid0(VALU_DEP_1)
    dd 0x2c242312    ; 0c77c: v_max_num_f32_e32 v18, v18, v17
    dd 0x8c7e067e    ; 0c780: s_or_b32 exec_lo, exec_lo, s6
    dd 0xbf870121    ; 0c784: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x7e2a02fa, 0xff016112    ; 0c788: v_mov_b32_dpp v21, v18 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xd62a0016, 0x042a2913    ; 0c790: v_max3_num_f32 v22, v19, v20, v10
    dd 0x2c2a2b12    ; 0c798: v_max_num_f32_e32 v21, v18, v21
    dd 0xbf870112    ; 0c79c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x2c2e1716    ; 0c7a0: v_max_num_f32_e32 v23, v22, v11
    dd 0x7e2c02fa, 0xff016215    ; 0c7a4: v_mov_b32_dpp v22, v21 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870092    ; 0c7ac: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x7e3002fa, 0xff016117    ; 0c7b0: v_mov_b32_dpp v24, v23 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xca942d15, 0x15163117    ; 0c7b8: v_dual_max_num_f32 v21, v21, v22 :: v_dual_max_num_f32 v22, v23, v24
    dd 0xbf870111    ; 0c7c0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x7e3002fa, 0xff016415    ; 0c7c4: v_mov_b32_dpp v24, v21 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0x7e3202fa, 0xff016216    ; 0c7cc: v_mov_b32_dpp v25, v22 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0c7d4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xca943115, 0x15163316    ; 0c7d8: v_dual_max_num_f32 v21, v21, v24 :: v_dual_max_num_f32 v22, v22, v25
    dd 0x7e3002fa, 0xff016815    ; 0c7e0: v_mov_b32_dpp v24, v21 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf870092    ; 0c7e8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x7e3202fa, 0xff016416    ; 0c7ec: v_mov_b32_dpp v25, v22 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xca943115, 0x15183316    ; 0c7f4: v_dual_max_num_f32 v21, v21, v24 :: v_dual_max_num_f32 v24, v22, v25
    dd 0xbf880f9f    ; 0c7fc: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x1600150d    ; 0c800: ds_bpermute_b32 v22, v13, v21
    dd 0x7e3202fa, 0xff016818    ; 0c808: v_mov_b32_dpp v25, v24 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf8700d1    ; 0c810: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_4) | instid1(VALU_DEP_1)
    dd 0x2c303318    ; 0c814: v_max_num_f32_e32 v24, v24, v25
    dd 0xbf880f9f    ; 0c818: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x1900180d    ; 0c81c: ds_bpermute_b32 v25, v13, v24
    dd 0xbfc60000    ; 0c824: s_wait_dscnt 0x0
    dd 0x2c303318    ; 0c828: v_max_num_f32_e32 v24, v24, v25
    dd 0xd4120004, 0x02023117    ; 0c82c: v_cmp_eq_f32_e64 s4, v23, v24
    dd 0xd4120003, 0x0202310b    ; 0c834: v_cmp_eq_f32_e64 s3, v11, v24
    dd 0x7c24310a    ; 0c83c: v_cmp_eq_f32_e32 vcc_lo, v10, v24
    dd 0xd4120005, 0x02023114    ; 0c840: v_cmp_eq_f32_e64 s5, v20, v24
    dd 0xd4120002, 0x02023113    ; 0c848: v_cmp_eq_f32_e64 s2, v19, v24
    dd 0xbe870804    ; 0c850: s_ctz_i32_b32 s7, s4
    dd 0xd501000a, 0x000d0680    ; 0c854: v_cndmask_b32_e64 v10, 0, 3, s3
    dd 0xbf078004    ; 0c85c: s_cmp_lg_u32 s4, 0
    dd 0x98088007    ; 0c860: s_cselect_b32 s8, s7, 0
    dd 0x8106c104    ; 0c864: s_add_co_i32 s6, s4, -1
    dd 0xbf8700a1    ; 0c868: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd501000a, 0x01a9050a    ; 0c86c: v_cndmask_b32_e64 v10, v10, 2, vcc_lo
    dd 0x8b060604    ; 0c874: s_and_b32 s6, s4, s6
    dd 0xd501000a, 0x0015030a    ; 0c878: v_cndmask_b32_e64 v10, v10, 1, s5
    dd 0xbf870091    ; 0c880: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501000a, 0x0009010a    ; 0c884: v_cndmask_b32_e64 v10, v10, 0, s2
    dd 0x38146b0a    ; 0c88c: v_or_b32_e32 v10, v10, v53
    dd 0xbfa205c8    ; 0c890: s_cbranch_scc1 1480
    dd 0xcf289115, 0x00160106, 0x0903090b    ; 0c894: v_dual_max_num_f32 v11, v21, v22 :: v_dual_cndmask_b32 v9, v6, v9, s3
    dd 0xbf870112    ; 0c8a0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd7600014, 0x0200110a    ; 0c8a4: v_readlane_b32 s20, v10, s8
    dd 0xd4120007, 0x02021712    ; 0c8ac: v_cmp_eq_f32_e64 s7, v18, v11
    dd 0xbf870003    ; 0c8b4: s_delay_alu instid0(VALU_DEP_3)
    dd 0x02101109    ; 0c8b8: v_cndmask_b32_e32 v8, v9, v8, vcc_lo
    dd 0xd4120006, 0x02021711    ; 0c8bc: v_cmp_eq_f32_e64 s6, v17, v11
    dd 0xd4120004, 0x02021710    ; 0c8c4: v_cmp_eq_f32_e64 s4, v16, v11
    dd 0xd4120003, 0x0202170f    ; 0c8cc: v_cmp_eq_f32_e64 s3, v15, v11
    dd 0x7c24170e    ; 0c8d4: v_cmp_eq_f32_e32 vcc_lo, v14, v11
    dd 0xd5010007, 0x00160f08    ; 0c8d8: v_cndmask_b32_e64 v7, v8, v7, s5
    dd 0xd5010008, 0x00190680    ; 0c8e0: v_cndmask_b32_e64 v8, 0, 3, s6
    dd 0xbe850807    ; 0c8e8: s_ctz_i32_b32 s5, s7
    dd 0xbf078007    ; 0c8ec: s_cmp_lg_u32 s7, 0
    dd 0xbf870112    ; 0c8f0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010006, 0x000a0d07    ; 0c8f4: v_cndmask_b32_e64 v6, v7, v6, s2
    dd 0xd5010007, 0x00110508    ; 0c8fc: v_cndmask_b32_e64 v7, v8, 2, s4
    dd 0x98158005    ; 0c904: s_cselect_b32 s21, s5, 0
    dd 0x8102c107    ; 0c908: s_add_co_i32 s2, s7, -1
    dd 0xbf870112    ; 0c90c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd7600013, 0x02001106    ; 0c910: v_readlane_b32 s19, v6, s8
    dd 0xd5010006, 0x000d0307    ; 0c918: v_cndmask_b32_e64 v6, v7, 1, s3
    dd 0x8b020207    ; 0c920: s_and_b32 s2, s7, s2
    dd 0xbf870091    ; 0c924: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010006, 0x01a90106    ; 0c928: v_cndmask_b32_e64 v6, v6, 0, vcc_lo
    dd 0x380c6b06    ; 0c930: v_or_b32_e32 v6, v6, v53
    dd 0xbfa205c5    ; 0c934: s_cbranch_scc1 1477
    dd 0xd44a0005, 0x02020280    ; 0c938: v_cmp_eq_u32_e64 s5, 0, v1
    dd 0xd44a0007, 0x02020281    ; 0c940: v_cmp_eq_u32_e64 s7, 1, v1
    dd 0xd44a0008, 0x02020282    ; 0c948: v_cmp_eq_u32_e64 s8, 2, v1
    dd 0xd5010005, 0x001a0b02    ; 0c950: v_cndmask_b32_e64 v5, v2, v5, s6
    dd 0xd7600006, 0x02002b06    ; 0c958: v_readlane_b32 s6, v6, s21
    dd 0xd44c0002, 0x02020283    ; 0c960: v_cmp_gt_u32_e64 s2, 3, v1
    dd 0xd5010006, 0x00141880    ; 0c968: v_cndmask_b32_e64 v6, 0, s12, s5
    dd 0xd5010007, 0x00141680    ; 0c970: v_cndmask_b32_e64 v7, 0, s11, s5
    dd 0xd5010008, 0x00141c80    ; 0c978: v_cndmask_b32_e64 v8, 0, s14, s5
    dd 0xd5010009, 0x00141a80    ; 0c980: v_cndmask_b32_e64 v9, 0, s13, s5
    dd 0xd5010004, 0x00120905    ; 0c988: v_cndmask_b32_e64 v4, v5, v4, s4
    dd 0xd5010005, 0x001c2106    ; 0c990: v_cndmask_b32_e64 v5, v6, s16, s7
    dd 0xd5010006, 0x001c1f07    ; 0c998: v_cndmask_b32_e64 v6, v7, s15, s7
    dd 0xd5010007, 0x001c2508    ; 0c9a0: v_cndmask_b32_e64 v7, v8, s18, s7
    dd 0xd5010009, 0x001c2309    ; 0c9a8: v_cndmask_b32_e64 v9, v9, s17, s7
    dd 0xd5010003, 0x000e0704    ; 0c9b0: v_cndmask_b32_e64 v3, v4, v3, s3
    dd 0xaa848342    ; 0c9b8: s_mul_u64 s[4:5], s[66:67], 3
    dd 0xd501000b, 0x00202706    ; 0c9bc: v_cndmask_b32_e64 v11, v6, s19, s8
    dd 0xd5010008, 0x00200d07    ; 0c9c4: v_cndmask_b32_e64 v8, v7, s6, s8
    dd 0xd501000a, 0x00202909    ; 0c9cc: v_cndmask_b32_e64 v10, v9, s20, s8
    dd 0x02040503    ; 0c9d4: v_cndmask_b32_e32 v2, v3, v2, vcc_lo
    dd 0xbf870091    ; 0c9d8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd7600003, 0x02002b02    ; 0c9dc: v_readlane_b32 s3, v2, s21
    dd 0xd5010009, 0x00200705    ; 0c9e4: v_cndmask_b32_e64 v9, v5, s3, s8
    dd 0xbe862002    ; 0c9ec: s_and_saveexec_b32 s6, s2
    dd 0xbfa5047d    ; 0c9f0: s_cbranch_execz 1149
    dd 0xd60b0002, 0x04050733    ; 0c9f4: v_mad_u32_u24 v2, v51, 3, v1
    dd 0x7e060280    ; 0c9fc: v_mov_b32_e32 v3, 0
    dd 0xa007800b    ; 0ca00: s_add_f32 s7, s11, 0
    dd 0x8b087e21    ; 0ca04: s_and_b32 s8, s33, exec_lo
    dd 0xbf88ff83    ; 0ca08: s_wait_alu depctr_vm_vsrc(0)
    dd 0x301a0482    ; 0ca0c: v_lshlrev_b32_e32 v13, 2, v2
    dd 0x50080404    ; 0ca10: v_add_nc_u64_e32 v[4:5], s[4:5], v[2:3]
    dd 0xa0070f07    ; 0ca14: s_add_f32 s7, s7, s15
    dd 0xbf881f9f    ; 0ca18: s_wait_alu depctr_va_vdst(1)
    dd 0xd8347400, 0x00000a0d    ; 0ca1c: ds_store_b32 v13, v10 offset:29696
    dd 0xa0071307    ; 0ca24: s_add_f32 s7, s7, s19
    dd 0x3e080882    ; 0ca28: v_lshlrev_b64_e32 v[4:5], 2, v[4:5]
    dd 0xbf87009a    ; 0ca2c: s_delay_alu instid0(SALU_CYCLE_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xa007ff07, 0x1e3ce508    ; 0ca30: s_add_f32 s7, s7, 0x1e3ce508
    dd 0x500c0836    ; 0ca38: v_add_nc_u64_e32 v[6:7], s[54:55], v[4:5]
    dd 0x50080838    ; 0ca3c: v_add_nc_u64_e32 v[4:5], s[56:57], v[4:5]
    dd 0xbf870129    ; 0ca40: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xd6fc7c03, 0x042c0e07    ; 0ca44: v_div_scale_f32 v3, null, s7, s7, v11
    dd 0xd6fc6a0e, 0x042c0f0b    ; 0ca4c: v_div_scale_f32 v14, vcc_lo, v11, s7, v11
    dd 0x7e1e5503    ; 0ca54: v_rcp_f32_e32 v15, v3
    dd 0x7e000000    ; 0ca58: v_nop
    dd 0xbf870095    ; 0ca5c: s_delay_alu instid0(TRANS32_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6130010, 0x23ca1f03    ; 0ca60: v_fma_f32 v16, -v3, v15, 1.0
    dd 0x561e1f10    ; 0ca68: v_fmac_f32_e32 v15, v16, v15
    dd 0xbf870091    ; 0ca6c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x10201f0e    ; 0ca70: v_mul_f32_e32 v16, v14, v15
    dd 0xd6130011, 0x243a2103    ; 0ca74: v_fma_f32 v17, -v3, v16, v14
    dd 0xbf870091    ; 0ca7c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x56201f11    ; 0ca80: v_fmac_f32_e32 v16, v17, v15
    dd 0xd6130003, 0x243a2103    ; 0ca84: v_fma_f32 v3, -v3, v16, v14
    dd 0xbf870091    ; 0ca8c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6370003, 0x04421f03    ; 0ca90: v_div_fmas_f32 v3, v3, v15, v16
    dd 0xd6270003, 0x042c0f03    ; 0ca98: v_div_fixup_f32 v3, v3, s7, v11
    dd 0xbf870001    ; 0caa0: s_delay_alu instid0(VALU_DEP_1)
    dd 0x10060647    ; 0caa4: v_mul_f32_e32 v3, s71, v3
    dd 0xbfa1043b    ; 0caa8: s_cbranch_scc0 1083
    dd 0xbf880f9f    ; 0caac: s_wait_alu depctr_va_vdst(0)
    dd 0xee06807c, 0x05000000, 0x00000006    ; 0cab0: global_store_b32 v[6:7], v10, off
    dd 0xee06807c, 0x01800000, 0x00000004    ; 0cabc: global_store_b32 v[4:5], v3, off
    dd 0xbfc50000    ; 0cac8: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 0cacc: s_wait_alu depctr_vm_vsrc(0)
    dd 0x38081aff, 0x00011c00    ; 0cad0: v_or_b32_e32 v4, 0x11c00, v13
    dd 0x4a0a1aff, 0x00011d80    ; 0cad8: v_add_nc_u32_e32 v5, 0x11d80, v13
    dd 0xbf881f9f    ; 0cae0: s_wait_alu depctr_va_vdst(1)
    dd 0xd8340000, 0x00000a04    ; 0cae4: ds_store_b32 v4, v10
    dd 0xbf880f9f    ; 0caec: s_wait_alu depctr_va_vdst(0)
    dd 0xd8340000, 0x00000305    ; 0caf0: ds_store_b32 v5, v3
    dd 0xbfa0042f    ; 0caf8: s_branch 1071
    dd 0x7e120280    ; 0cafc: v_mov_b32_e32 v9, 0
    dd 0xbe820080    ; 0cb00: s_mov_b32 s2, 0
    dd 0xbf870009    ; 0cb04: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbf068102    ; 0cb08: s_cmp_eq_u32 s2, 1
    dd 0x986a80c1    ; 0cb0c: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf068202    ; 0cb10: s_cmp_eq_u32 s2, 2
    dd 0x02100702    ; 0cb14: v_cndmask_b32_e32 v8, v2, v3, vcc_lo
    dd 0x986a80c1    ; 0cb18: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf068302    ; 0cb1c: s_cmp_eq_u32 s2, 3
    dd 0x980180c1    ; 0cb20: s_cselect_b32 s1, -1, 0
    dd 0xbf8700c1    ; 0cb24: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_1)
    dd 0x02100908    ; 0cb28: v_cndmask_b32_e32 v8, v8, v4, vcc_lo
    dd 0xbf068402    ; 0cb2c: s_cmp_eq_u32 s2, 4
    dd 0x986a80c1    ; 0cb30: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf068502    ; 0cb34: s_cmp_eq_u32 s2, 5
    dd 0xd5010008, 0x00060b08    ; 0cb38: v_cndmask_b32_e64 v8, v8, v5, s1
    dd 0x980180c1    ; 0cb40: s_cselect_b32 s1, -1, 0
    dd 0x81028102    ; 0cb44: s_add_co_i32 s2, s2, 1
    dd 0xbf870099    ; 0cb48: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xbf06023e    ; 0cb4c: s_cmp_eq_u32 s62, s2
    dd 0x02100d08    ; 0cb50: v_cndmask_b32_e32 v8, v8, v6, vcc_lo
    dd 0xbf88ff83    ; 0cb54: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870091    ; 0cb58: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501000a, 0x00060f08    ; 0cb5c: v_cndmask_b32_e64 v10, v8, v7, s1
    dd 0x3416149f    ; 0cb64: v_ashrrev_i32_e32 v11, 31, v10
    dd 0xbf870001    ; 0cb68: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd652000a, 0x0439050a    ; 0cb6c: v_lshl_add_u64 v[10:11], v[10:11], 2, v[14:15]
    dd 0xbf880f9f    ; 0cb74: s_wait_alu depctr_va_vdst(0)
    dd 0xee05007c, 0x00000008, 0x0000000a    ; 0cb78: global_load_b32 v8, v[10:11], off
    dd 0xbfc00000    ; 0cb84: s_wait_loadcnt 0x0
    dd 0x06121109    ; 0cb88: v_add_f32_e32 v9, v9, v8
    dd 0xbfa1ffdd    ; 0cb8c: s_cbranch_scc0 65501
    dd 0xd72c0008, 0x02007d00    ; 0cb90: v_mul_lo_u32 v8, v0, s62
    dd 0xbf06813e    ; 0cb98: s_cmp_eq_u32 s62, 1
    dd 0xbf8701d2    ; 0cb9c: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_4) | instid1(VALU_DEP_3)
    dd 0x062412ff, 0x1e3ce508    ; 0cba0: v_add_f32_e32 v18, 0x1e3ce508, v9
    dd 0xbe830080    ; 0cba8: s_mov_b32 s3, 0
    dd 0x7e120280    ; 0cbac: v_mov_b32_e32 v9, 0
    dd 0x980180c1    ; 0cbb0: s_cselect_b32 s1, -1, 0
    dd 0xbe82003e    ; 0cbb4: s_mov_b32 s2, s62
    dd 0x30261082    ; 0cbb8: v_lshlrev_b32_e32 v19, 2, v8
    dd 0xbf88ff83    ; 0cbbc: s_wait_alu depctr_vm_vsrc(0)
    dd 0x3e141082    ; 0cbc0: v_lshlrev_b64_e32 v[10:11], 2, v[8:9]
    dd 0xaa840242    ; 0cbc4: s_mul_u64 s[4:5], s[66:67], s[2:3]
    dd 0xbf870481    ; 0cbc8: s_delay_alu instid0(VALU_DEP_1) | instid1(SALU_CYCLE_1)
    dd 0xd652000c, 0x04290404    ; 0cbcc: v_lshl_add_u64 v[12:13], s[4:5], 2, v[10:11]
    dd 0xbf870001    ; 0cbd4: s_delay_alu instid0(VALU_DEP_1)
    dd 0x50141836    ; 0cbd8: v_add_nc_u64_e32 v[10:11], s[54:55], v[12:13]
    dd 0x50181838    ; 0cbdc: v_add_nc_u64_e32 v[12:13], s[56:57], v[12:13]
    dd 0xbfa0001e    ; 0cbe0: s_branch 30
    dd 0xee06807c, 0x08080000, 0x0000000a    ; 0cbe4: global_store_b32 v[10:11], v16, off scope:SCOPE_DEV
    dd 0xbfc50000    ; 0cbf0: s_wait_xcnt 0x0
    dd 0xbf880f9f    ; 0cbf4: s_wait_alu depctr_va_vdst(0)
    dd 0xee06807c, 0x04880000, 0x0000000c    ; 0cbf8: global_store_b32 v[12:13], v9, off scope:SCOPE_DEV
    dd 0xbf88ff83    ; 0cc04: s_wait_alu depctr_vm_vsrc(0)
    dd 0x50141484    ; 0cc08: v_add_nc_u64_e32 v[10:11], 4, v[10:11]
    dd 0xbfc50000    ; 0cc0c: s_wait_xcnt 0x0
    dd 0x50181884    ; 0cc10: v_add_nc_u64_e32 v[12:13], 4, v[12:13]
    dd 0xcf410003, 0x00080084, 0x13001309    ; 0cc14: v_dual_add_nc_u32 v9, s3, v8 :: v_dual_add_nc_u32 v19, 4, v19
    dd 0x81038103    ; 0cc20: s_add_co_i32 s3, s3, 1
    dd 0xbf870099    ; 0cc24: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xbf06033e    ; 0cc28: s_cmp_eq_u32 s62, s3
    dd 0x32221283    ; 0cc2c: v_lshrrev_b32_e32 v17, 3, v9
    dd 0xd5180009, 0x02010309    ; 0cc30: v_lshlrev_b32_e64 v9, v9, 1
    dd 0xbf870092    ; 0cc38: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x362222ff, 0x1ffffffc    ; 0cc3c: v_and_b32_e32 v17, 0x1ffffffc, v17
    dd 0xd6350010, 0x04451910    ; 0cc44: v_mad_u32 v16, v16, 12, v17
    dd 0xbf880f9f    ; 0cc4c: s_wait_alu depctr_va_vdst(0)
    dd 0xd8286200, 0x00000910    ; 0cc50: ds_or_b32 v16, v9 offset:25088
    dd 0xbfa20052    ; 0cc58: s_cbranch_scc1 82
    dd 0xbf068103    ; 0cc5c: s_cmp_eq_u32 s3, 1
    dd 0x986a80c1    ; 0cc60: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf068203    ; 0cc64: s_cmp_eq_u32 s3, 2
    dd 0xbf88ff83    ; 0cc68: s_wait_alu depctr_vm_vsrc(0)
    dd 0x02120702    ; 0cc6c: v_cndmask_b32_e32 v9, v2, v3, vcc_lo
    dd 0x986a80c1    ; 0cc70: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf068303    ; 0cc74: s_cmp_eq_u32 s3, 3
    dd 0x980280c1    ; 0cc78: s_cselect_b32 s2, -1, 0
    dd 0xbf8700c1    ; 0cc7c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_1)
    dd 0x02120909    ; 0cc80: v_cndmask_b32_e32 v9, v9, v4, vcc_lo
    dd 0xbf068403    ; 0cc84: s_cmp_eq_u32 s3, 4
    dd 0x986a80c1    ; 0cc88: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf068503    ; 0cc8c: s_cmp_eq_u32 s3, 5
    dd 0xd5010009, 0x000a0b09    ; 0cc90: v_cndmask_b32_e64 v9, v9, v5, s2
    dd 0x980280c1    ; 0cc98: s_cselect_b32 s2, -1, 0
    dd 0x8b047e21    ; 0cc9c: s_and_b32 s4, s33, exec_lo
    dd 0xbf870091    ; 0cca0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x02120d09    ; 0cca4: v_cndmask_b32_e32 v9, v9, v6, vcc_lo
    dd 0xd5010010, 0x000a0f09    ; 0cca8: v_cndmask_b32_e64 v16, v9, v7, s2
    dd 0xbf870001    ; 0ccb0: s_delay_alu instid0(VALU_DEP_1)
    dd 0x3422209f    ; 0ccb4: v_ashrrev_i32_e32 v17, 31, v16
    dd 0xbf881f9f    ; 0ccb8: s_wait_alu depctr_va_vdst(1)
    dd 0xd8347400, 0x00001013    ; 0ccbc: ds_store_b32 v19, v16 offset:29696
    dd 0xd6520014, 0x04390510    ; 0ccc4: v_lshl_add_u64 v[20:21], v[16:17], 2, v[14:15]
    dd 0xbf880f9f    ; 0cccc: s_wait_alu depctr_va_vdst(0)
    dd 0xee05007c, 0x00000009, 0x00000014    ; 0ccd0: global_load_b32 v9, v[20:21], off
    dd 0xbfc00000    ; 0ccdc: s_wait_loadcnt 0x0
    dd 0xd6fc7c11, 0x04262512    ; 0cce0: v_div_scale_f32 v17, null, v18, v18, v9
    dd 0xbf88ff83    ; 0cce8: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbfc50000    ; 0ccec: s_wait_xcnt 0x0
    dd 0xd6fc6a14, 0x04262509    ; 0ccf0: v_div_scale_f32 v20, vcc_lo, v9, v18, v9
    dd 0xbf8702a2    ; 0ccf8: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(TRANS32_DEP_1)
    dd 0x7e2a5511    ; 0ccfc: v_rcp_f32_e32 v21, v17
    dd 0x7e000000    ; 0cd00: v_nop
    dd 0xd6130016, 0x23ca2b11    ; 0cd04: v_fma_f32 v22, -v17, v21, 1.0
    dd 0xbf870091    ; 0cd0c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x562a2b16    ; 0cd10: v_fmac_f32_e32 v21, v22, v21
    dd 0x102c2b14    ; 0cd14: v_mul_f32_e32 v22, v20, v21
    dd 0xbf870091    ; 0cd18: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6130017, 0x24522d11    ; 0cd1c: v_fma_f32 v23, -v17, v22, v20
    dd 0x562c2b17    ; 0cd24: v_fmac_f32_e32 v22, v23, v21
    dd 0xbf870091    ; 0cd28: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6130011, 0x24522d11    ; 0cd2c: v_fma_f32 v17, -v17, v22, v20
    dd 0xd6370011, 0x045a2b11    ; 0cd34: v_div_fmas_f32 v17, v17, v21, v22
    dd 0xbf870091    ; 0cd3c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6270011, 0x04262511    ; 0cd40: v_div_fixup_f32 v17, v17, v18, v9
    dd 0xd5010009, 0x00061311    ; 0cd48: v_cndmask_b32_e64 v9, v17, v9, s1
    dd 0xbf870001    ; 0cd50: s_delay_alu instid0(VALU_DEP_1)
    dd 0x10121247    ; 0cd54: v_mul_f32_e32 v9, s71, v9
    dd 0xbfa1ffa2    ; 0cd58: s_cbranch_scc0 65442
    dd 0xee06807c, 0x08000000, 0x0000000a    ; 0cd5c: global_store_b32 v[10:11], v16, off
    dd 0xbf880f9f    ; 0cd68: s_wait_alu depctr_va_vdst(0)
    dd 0xee06807c, 0x04800000, 0x0000000c    ; 0cd6c: global_store_b32 v[12:13], v9, off
    dd 0x4a2226ff, 0x00011c00    ; 0cd78: v_add_nc_u32_e32 v17, 0x11c00, v19
    dd 0x4a2826ff, 0x00011d80    ; 0cd80: v_add_nc_u32_e32 v20, 0x11d80, v19
    dd 0xbf881f9f    ; 0cd88: s_wait_alu depctr_va_vdst(1)
    dd 0xd8340000, 0x00001011    ; 0cd8c: ds_store_b32 v17, v16
    dd 0xbf880f9f    ; 0cd94: s_wait_alu depctr_va_vdst(0)
    dd 0xd8340000, 0x00000914    ; 0cd98: ds_store_b32 v20, v9
    dd 0xbfa0ff98    ; 0cda0: s_branch 65432
    dd 0x8c7e127e    ; 0cda4: s_or_b32 exec_lo, exec_lo, s18
    dd 0xbfa0f26b    ; 0cda8: s_branch 62059
    dd 0xbe832002    ; 0cdac: s_and_saveexec_b32 s3, s2
    dd 0xbf870009    ; 0cdb0: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8d0d037e    ; 0cdb4: s_xor_b32 s13, exec_lo, s3
    dd 0xbfa50072    ; 0cdb8: s_cbranch_execz 114
    dd 0xbfc00000    ; 0cdbc: s_wait_loadcnt 0x0
    dd 0xbf88ff83    ; 0cdc0: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf451083, 0x00000082, 0x02000001    ; 0cdc4: v_dual_lshlrev_b32 v1, 3, v0 :: v_dual_lshlrev_b32 v2, 2, v0
    dd 0x7c920081    ; 0cdd0: v_cmp_lt_u32_e32 vcc_lo, 1, v0
    dd 0xd4490003, 0x02020083    ; 0cdd4: v_cmp_lt_u32_e64 s3, 3, v0
    dd 0xd4490004, 0x02020087    ; 0cddc: v_cmp_lt_u32_e64 s4, 7, v0
    dd 0xd4490005, 0x0202008f    ; 0cde4: v_cmp_lt_u32_e64 s5, 15, v0
    dd 0xd44a0006, 0x0202009f    ; 0cdec: v_cmp_eq_u32_e64 s6, 31, v0
    dd 0x4a0602ff, 0x00013700    ; 0cdf4: v_add_nc_u32_e32 v3, 0x13700, v1
    dd 0x4a0804ff, 0x0000007c    ; 0cdfc: v_add_nc_u32_e32 v4, 0x7c, v2
    dd 0x4a0a04ff, 0x00000078    ; 0ce04: v_add_nc_u32_e32 v5, 0x78, v2
    dd 0x4a0c04ff, 0x00000070    ; 0ce0c: v_add_nc_u32_e32 v6, 0x70, v2
    dd 0xbe8e00ff, 0x00000060    ; 0ce14: s_mov_b32 s14, 0x60
    dd 0xbf870009    ; 0ce1c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf41200e, 0x000200c0, 0x08140207    ; 0ce20: v_dual_add_nc_u32 v7, s14, v2 :: v_dual_bitop2_b32 v8, 64, v2 bitop3:0x14
    dd 0x4a1202ff, 0x00013a00    ; 0ce2c: v_add_nc_u32_e32 v9, 0x13a00, v1
    dd 0x360208ff, 0x0000007c    ; 0ce34: v_and_b32_e32 v1, 0x7c, v4
    dd 0x36080aff, 0x0000007c    ; 0ce3c: v_and_b32_e32 v4, 0x7c, v5
    dd 0x360a0cff, 0x0000007c    ; 0ce44: v_and_b32_e32 v5, 0x7c, v6
    dd 0x360c0eff, 0x0000007c    ; 0ce4c: v_and_b32_e32 v6, 0x7c, v7
    dd 0x91077e07    ; 0ce54: s_and_not1_b32 s7, s7, exec_lo
    dd 0x8b060c06    ; 0ce58: s_and_b32 s6, s6, s12
    dd 0xbf885f9f    ; 0ce5c: s_wait_alu depctr_va_vdst(5)
    dd 0xd9d80000, 0x02000003    ; 0ce60: ds_load_b64 v[2:3], v3
    dd 0x8c070607    ; 0ce68: s_or_b32 s7, s7, s6
    dd 0xbfc60000    ; 0ce6c: s_wait_dscnt 0x0
    dd 0xcf555090, 0x00020090, 0x0a000307    ; 0ce70: v_dual_lshrrev_b32 v7, 16, v2 :: v_dual_lshrrev_b32 v10, 16, v3
    dd 0x361604ff, 0x0000ffff    ; 0ce7c: v_and_b32_e32 v11, 0xffff, v2
    dd 0xbf88ff83    ; 0ce84: s_wait_alu depctr_vm_vsrc(0)
    dd 0x360606ff, 0x0000ffff    ; 0ce88: v_and_b32_e32 v3, 0xffff, v3
    dd 0xbf870092    ; 0ce90: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf450090, 0x00020107, 0x07000b02    ; 0ce94: v_dual_lshlrev_b32 v2, 16, v2 :: v_dual_add_nc_u32 v7, v7, v11
    dd 0x4a160707    ; 0cea0: v_add_nc_u32_e32 v11, v7, v3
    dd 0xbf870001    ; 0cea4: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4a06150b    ; 0cea8: v_add_nc_u32_e32 v3, v11, v10
    dd 0xbf880f9f    ; 0ceac: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x01000301    ; 0ceb0: ds_bpermute_b32 v1, v1, v3
    dd 0xbfc60000    ; 0ceb8: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 0cebc: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd5010001, 0x00010101    ; 0cec0: v_cndmask_b32_e64 v1, v1, 0, s0
    dd 0xbf870001    ; 0cec8: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4a020701    ; 0cecc: v_add_nc_u32_e32 v1, v1, v3
    dd 0xbf880f9f    ; 0ced0: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x04000104    ; 0ced4: ds_bpermute_b32 v4, v4, v1
    dd 0xbfc60000    ; 0cedc: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 0cee0: s_wait_alu depctr_vm_vsrc(0)
    dd 0x02080880    ; 0cee4: v_cndmask_b32_e32 v4, 0, v4, vcc_lo
    dd 0xbf870001    ; 0cee8: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4a020304    ; 0ceec: v_add_nc_u32_e32 v1, v4, v1
    dd 0xbf880f9f    ; 0cef0: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x04000105    ; 0cef4: ds_bpermute_b32 v4, v5, v1
    dd 0xbfc60000    ; 0cefc: s_wait_dscnt 0x0
    dd 0xd5010004, 0x000e0880    ; 0cf00: v_cndmask_b32_e64 v4, 0, v4, s3
    dd 0xbf88ff83    ; 0cf08: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870001    ; 0cf0c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4a020304    ; 0cf10: v_add_nc_u32_e32 v1, v4, v1
    dd 0xbf880f9f    ; 0cf14: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x04000106    ; 0cf18: ds_bpermute_b32 v4, v6, v1
    dd 0xbfc60000    ; 0cf20: s_wait_dscnt 0x0
    dd 0xd5010004, 0x00120880    ; 0cf24: v_cndmask_b32_e64 v4, 0, v4, s4
    dd 0xbf88ff83    ; 0cf2c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870001    ; 0cf30: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4a020304    ; 0cf34: v_add_nc_u32_e32 v1, v4, v1
    dd 0xbf880f9f    ; 0cf38: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x04000108    ; 0cf3c: ds_bpermute_b32 v4, v8, v1
    dd 0xbfc60000    ; 0cf44: s_wait_dscnt 0x0
    dd 0xd5010004, 0x00160880    ; 0cf48: v_cndmask_b32_e64 v4, 0, v4, s5
    dd 0xbf88ff83    ; 0cf50: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870091    ; 0cf54: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a020304    ; 0cf58: v_add_nc_u32_e32 v1, v4, v1
    dd 0x4c080701    ; 0cf5c: v_sub_nc_u32_e32 v4, v1, v3
    dd 0xbf870131    ; 0cf60: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0x4a060f04    ; 0cf64: v_add_nc_u32_e32 v3, v4, v7
    dd 0x4a0a1704    ; 0cf68: v_add_nc_u32_e32 v5, v4, v11
    dd 0xcc0a4002, 0x0a020902    ; 0cf6c: v_pk_add_u16 v2, v2, v4 op_sel_hi:[1,0]
    dd 0x7f063905    ; 0cf74: v_mov_b16_e32 v3.h, v5.l
    dd 0xbf880f9f    ; 0cf78: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340000, 0x00000209    ; 0cf7c: ds_store_b64 v9, v[2:3]
    dd 0x8c7e0d7e    ; 0cf84: s_or_b32 exec_lo, exec_lo, s13
    dd 0xbfa0f850    ; 0cf88: s_branch 63568
    dd 0x8c7e037e    ; 0cf8c: s_or_b32 exec_lo, exec_lo, s3
    dd 0xbfa0f79b    ; 0cf90: s_branch 63387
    dd 0x8c7e0a7e    ; 0cf94: s_or_b32 exec_lo, exec_lo, s10
    dd 0xbfa0e764    ; 0cf98: s_branch 59236
    dd 0xbe81007e    ; 0cf9c: s_mov_b32 s1, exec_lo
    dd 0x7d88000d    ; 0cfa0: v_cmpx_gt_i32_e32 s13, v0
    dd 0xbfa50125    ; 0cfa4: s_cbranch_execz 293
    dd 0xa982ff3a, 0x00000050    ; 0cfa8: s_add_nc_u64 s[2:3], s[58:59], 0x50
    dd 0xbe840080    ; 0cfb0: s_mov_b32 s4, 0
    dd 0x7e0a0280    ; 0cfb4: v_mov_b32_e32 v5, 0
    dd 0xbe880080    ; 0cfb8: s_mov_b32 s8, 0
    dd 0xbfa0001a    ; 0cfbc: s_branch 26
    dd 0x8c7e097e    ; 0cfc0: s_or_b32 exec_lo, exec_lo, s9
    dd 0xbf88ff83    ; 0cfc4: s_wait_alu depctr_vm_vsrc(0)
    dd 0x30082082    ; 0cfc8: v_lshlrev_b32_e32 v4, 2, v16
    dd 0xbf870001    ; 0cfcc: s_delay_alu instid0(VALU_DEP_1)
    dd 0x5004090e    ; 0cfd0: v_add_nc_u64_e32 v[2:3], v[14:15], v[4:5]
    dd 0xbf880f9f    ; 0cfd4: s_wait_alu depctr_va_vdst(0)
    dd 0xee06807c, 0x03000000, 0x00001002    ; 0cfd8: global_store_b32 v[2:3], v6, off offset:16
    dd 0xbfc00000    ; 0cfe4: s_wait_loadcnt 0x0
    dd 0xbf850001    ; 0cfe8: s_clause 0x1
    dd 0xee06807c, 0x00800000, 0x00005002    ; 0cfec: global_store_b32 v[2:3], v1, off offset:80
    dd 0xee06807c, 0x00000000, 0x00009002    ; 0cff8: global_store_b32 v[2:3], v0, off offset:144
    dd 0xbfc50000    ; 0d004: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 0d008: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a0000ff, 0x00000100    ; 0d00c: v_add_nc_u32_e32 v0, 0x100, v0
    dd 0xbf8704a1    ; 0d014: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x7c86000d    ; 0d018: v_cmp_le_i32_e32 vcc_lo, s13, v0
    dd 0x8c08086a    ; 0d01c: s_or_b32 s8, vcc_lo, s8
    dd 0x917e087e    ; 0d020: s_and_not1_b32 exec_lo, exec_lo, s8
    dd 0xbfa50105    ; 0d024: s_cbranch_execz 261
    dd 0xd72c0004, 0x02001900    ; 0d028: v_mul_lo_u32 v4, v0, s12
    dd 0xbf88ff83    ; 0d030: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e020305    ; 0d034: v_mov_b32_e32 v1, v5
    dd 0xbf870191    ; 0d038: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x3e040082    ; 0d03c: v_lshlrev_b64_e32 v[2:3], 2, v[0:1]
    dd 0xcf555091, 0x00040095, 0x04000406    ; 0d040: v_dual_lshrrev_b32 v6, 17, v4 :: v_dual_lshrrev_b32 v4, 21, v4
    dd 0xbf870002    ; 0d04c: s_delay_alu instid0(VALU_DEP_2)
    dd 0x50100436    ; 0d050: v_add_nc_u64_e32 v[8:9], s[54:55], v[2:3]
    dd 0x5014040a    ; 0d054: v_add_nc_u64_e32 v[10:11], s[10:11], v[2:3]
    dd 0x50180438    ; 0d058: v_add_nc_u64_e32 v[12:13], s[56:57], v[2:3]
    dd 0xbf880f9f    ; 0d05c: s_wait_alu depctr_va_vdst(0)
    dd 0xee05007c, 0x00000002, 0x00000008    ; 0d060: global_load_b32 v2, v[8:9], off
    dd 0xee05007c, 0x00000007, 0x0000000a    ; 0d06c: global_load_b32 v7, v[10:11], off
    dd 0xee05007c, 0x00000001, 0x0000000c    ; 0d078: global_load_b32 v1, v[12:13], off
    dd 0xbfc00002    ; 0d084: s_wait_loadcnt 0x2
    dd 0x30060481    ; 0d088: v_lshlrev_b32_e32 v3, 1, v2
    dd 0xbf870001    ; 0d08c: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd60b0004, 0x040dff04, 0x00000300    ; 0d090: v_mad_u32_u24 v4, v4, 0x300, v3
    dd 0x4a0606ff, 0x00013a00    ; 0d09c: v_add_nc_u32_e32 v3, 0x13a00, v3
    dd 0xbf881f9f    ; 0d0a4: s_wait_alu depctr_va_vdst(1)
    dd 0xd8f07400, 0x04000004    ; 0d0a8: ds_load_u16 v4, v4 offset:29696
    dd 0xbfc50002    ; 0d0b0: s_wait_xcnt 0x2
    dd 0xbf880f83    ; 0d0b4: s_wait_alu depctr_va_vdst(0) depctr_vm_vsrc(0)
    dd 0xd8f00000, 0x08000003    ; 0d0b8: ds_load_u16 v8, v3
    dd 0xbfc80101    ; 0d0c0: s_wait_loadcnt_dscnt 0x101
    dd 0x4a0e0907    ; 0d0c4: v_add_nc_u32_e32 v7, v7, v4
    dd 0xbf8700a1    ; 0d0c8: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xcf552084, 0x0007008f, 0x10400704    ; 0d0cc: v_dual_lshrrev_b32 v4, 4, v7 :: v_dual_bitop2_b32 v16, 15, v7 bitop3:0x40
    dd 0xbfc60000    ; 0d0d8: s_wait_dscnt 0x0
    dd 0x4a081104    ; 0d0dc: v_add_nc_u32_e32 v4, v4, v8
    dd 0xbf870001    ; 0d0e0: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd6fa000e, 0x00e9ff04, 0x000000d0    ; 0d0e4: v_mad_nc_u64_u32 v[14:15], v4, 0xd0, s[58:59]
    dd 0xbe89007e    ; 0d0f0: s_mov_b32 s9, exec_lo
    dd 0xbfc50000    ; 0d0f4: s_wait_xcnt 0x0
    dd 0x7d942080    ; 0d0f8: v_cmpx_eq_u32_e32 0, v16
    dd 0xbfa5ffb0    ; 0d0fc: s_cbranch_execz 65456
    dd 0xbf88ff83    ; 0d100: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a0606ff, 0xfffffa00    ; 0d104: v_add_nc_u32_e32 v3, 0xfffffa00, v3
    dd 0xbf880f9f    ; 0d10c: s_wait_alu depctr_va_vdst(0)
    dd 0xd8f00000, 0x03000003    ; 0d110: ds_load_u16 v3, v3
    dd 0xbfc60000    ; 0d118: s_wait_dscnt 0x0
    dd 0x4c140f03    ; 0d11c: v_sub_nc_u32_e32 v10, v3, v7
    dd 0xbf870001    ; 0d120: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7c981490    ; 0d124: v_cmp_gt_u32_e32 vcc_lo, 16, v10
    dd 0xbf88ff83    ; 0d128: s_wait_alu depctr_vm_vsrc(0)
    dd 0x26061490    ; 0d12c: v_min_u32_e32 v3, 16, v10
    dd 0xbf880f9f    ; 0d130: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x01000000, 0x0000000e    ; 0d134: global_store_b128 v[14:15], v[2:5], off
    dd 0xbfc50000    ; 0d140: s_wait_xcnt 0x0
    dd 0x8b7e6a7e    ; 0d144: s_and_b32 exec_lo, exec_lo, vcc_lo
    dd 0xbfa5ff9d    ; 0d148: s_cbranch_execz 65437
    dd 0xbf88ff83    ; 0d14c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a040683    ; 0d150: v_add_nc_u32_e32 v2, 3, v3
    dd 0xbf8700a1    ; 0d154: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x3616049c    ; 0d158: v_and_b32_e32 v11, 28, v2
    dd 0xbe85007e    ; 0d15c: s_mov_b32 s5, exec_lo
    dd 0x7d98070b    ; 0d160: v_cmpx_gt_u32_e32 v11, v3
    dd 0xbfa50020    ; 0d164: s_cbranch_execz 32
    dd 0x4c0e070b    ; 0d168: v_sub_nc_u32_e32 v7, v11, v3
    dd 0x7c981490    ; 0d16c: v_cmp_gt_u32_e32 vcc_lo, 16, v10
    dd 0xbe860080    ; 0d170: s_mov_b32 s6, 0
    dd 0xca120105, 0x03021490    ; 0d174: v_dual_mov_b32 v3, v5 :: v_dual_cndmask_b32 v2, 16, v10
    dd 0xbf870091    ; 0d17c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x30040482    ; 0d180: v_lshlrev_b32_e32 v2, 2, v2
    dd 0xd6fa0002, 0x0409ff04, 0x000000d0    ; 0d184: v_mad_nc_u64_u32 v[2:3], v4, 0xd0, v[2:3]
    dd 0xbf870001    ; 0d190: s_delay_alu instid0(VALU_DEP_1)
    dd 0x50040402    ; 0d194: v_add_nc_u64_e32 v[2:3], s[2:3], v[2:3]
    dd 0xbf880f9f    ; 0d198: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850002    ; 0d19c: s_clause 0x2
    dd 0xee06807c, 0x03000000, 0xffffc002    ; 0d1a0: global_store_b32 v[2:3], v6, off offset:-64
    dd 0xee06807c, 0x02800000, 0x00000002    ; 0d1ac: global_store_b32 v[2:3], v5, off
    dd 0xee06807c, 0x02800000, 0x00004002    ; 0d1b8: global_store_b32 v[2:3], v5, off offset:64
    dd 0xbfc50000    ; 0d1c4: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 0d1c8: s_wait_alu depctr_vm_vsrc(0)
    dd 0x50040484    ; 0d1cc: v_add_nc_u64_e32 v[2:3], 4, v[2:3]
    dd 0x4a0e0ec1    ; 0d1d0: v_add_nc_u32_e32 v7, -1, v7
    dd 0xbf8704a1    ; 0d1d4: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x7c940e80    ; 0d1d8: v_cmp_eq_u32_e32 vcc_lo, 0, v7
    dd 0x8c06066a    ; 0d1dc: s_or_b32 s6, vcc_lo, s6
    dd 0x917e067e    ; 0d1e0: s_and_not1_b32 exec_lo, exec_lo, s6
    dd 0xbfa6ffec    ; 0d1e4: s_cbranch_execnz 65516
    dd 0x8c7e057e    ; 0d1e8: s_or_b32 exec_lo, exec_lo, s5
    dd 0x7c981690    ; 0d1ec: v_cmp_gt_u32_e32 vcc_lo, 16, v11
    dd 0x8b7e6a7e    ; 0d1f0: s_and_b32 exec_lo, exec_lo, vcc_lo
    dd 0xbfa5ff72    ; 0d1f4: s_cbranch_execz 65394
    dd 0xca100106, 0x07080106    ; 0d1f8: v_dual_mov_b32 v7, v6 :: v_dual_mov_b32 v8, v6
    dd 0xcf210106, 0x000000c4, 0x11000b09    ; 0d200: v_dual_mov_b32 v9, v6 :: v_dual_add_nc_u32 v17, -4, v11
    dd 0x7e060305    ; 0d20c: v_mov_b32_e32 v3, v5
    dd 0x7c981490    ; 0d210: v_cmp_gt_u32_e32 vcc_lo, 16, v10
    dd 0xbe850004    ; 0d214: s_mov_b32 s5, s4
    dd 0xbe860004    ; 0d218: s_mov_b32 s6, s4
    dd 0xbe870004    ; 0d21c: s_mov_b32 s7, s4
    dd 0xbe8e0080    ; 0d220: s_mov_b32 s14, 0
    dd 0x02041490    ; 0d224: v_cndmask_b32_e32 v2, 16, v10, vcc_lo
    dd 0x7e183a06    ; 0d228: v_mov_b64_e32 v[12:13], s[6:7]
    dd 0x7e143a04    ; 0d22c: v_mov_b64_e32 v[10:11], s[4:5]
    dd 0xbf870093    ; 0d230: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6460002, 0x02310502    ; 0d234: v_lshl_add_u32 v2, v2, 2, 12
    dd 0x360404ff, 0x000000f0    ; 0d23c: v_and_b32_e32 v2, 0xf0, v2
    dd 0xbf870091    ; 0d244: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6fa0002, 0x0409ff04, 0x000000d0    ; 0d248: v_mad_nc_u64_u32 v[2:3], v4, 0xd0, v[2:3]
    dd 0x50040402    ; 0d254: v_add_nc_u64_e32 v[2:3], s[2:3], v[2:3]
    dd 0xbf880f9f    ; 0d258: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850002    ; 0d25c: s_clause 0x2
    dd 0xee07407c, 0x03000000, 0xffffc002    ; 0d260: global_store_b128 v[2:3], v[6:9], off offset:-64
    dd 0xee07407c, 0x05000000, 0x00000002    ; 0d26c: global_store_b128 v[2:3], v[10:13], off
    dd 0xee07407c, 0x05000000, 0x00004002    ; 0d278: global_store_b128 v[2:3], v[10:13], off offset:64
    dd 0xbfc50000    ; 0d284: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 0d288: s_wait_alu depctr_vm_vsrc(0)
    dd 0x50040490    ; 0d28c: v_add_nc_u64_e32 v[2:3], 16, v[2:3]
    dd 0x4a222284    ; 0d290: v_add_nc_u32_e32 v17, 4, v17
    dd 0xbf8704a1    ; 0d294: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x7c92228b    ; 0d298: v_cmp_lt_u32_e32 vcc_lo, 11, v17
    dd 0x8c0e0e6a    ; 0d29c: s_or_b32 s14, vcc_lo, s14
    dd 0x917e0e7e    ; 0d2a0: s_and_not1_b32 exec_lo, exec_lo, s14
    dd 0xbfa6ffec    ; 0d2a4: s_cbranch_execnz 65516
    dd 0xbfa0ff45    ; 0d2a8: s_branch 65349
    dd 0xbfc60000    ; 0d2ac: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 0d2b0: s_barrier_signal -1
    dd 0xbfc00002    ; 0d2b4: s_wait_loadcnt 0x2
    dd 0xbf88ff83    ; 0d2b8: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf548084, 0x00000004, 0x00000002    ; 0d2bc: v_dual_lshrrev_b32 v2, 4, v0 :: v_dual_mov_b32 v0, s4
    dd 0x7e020205    ; 0d2c8: v_mov_b32_e32 v1, s5
    dd 0xbf94ffff    ; 0d2cc: s_barrier_wait 0xffff
    dd 0xbf880f9f    ; 0d2d0: s_wait_alu depctr_va_vdst(0)
    dd 0xd8f00000, 0x01000001    ; 0d2d4: ds_load_u16 v1, v1
    dd 0xd8f00000, 0x00000000    ; 0d2dc: ds_load_u16 v0, v0
    dd 0xbfc60000    ; 0d2e4: s_wait_dscnt 0x0
    dd 0x4a100101    ; 0d2e8: v_add_nc_u32_e32 v8, v1, v0
    dd 0xbe82007e    ; 0d2ec: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 0d2f0: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d921102    ; 0d2f4: v_cmpx_lt_u32_e32 v2, v8
    dd 0xbfa50052    ; 0d2f8: s_cbranch_execz 82
    dd 0x7c946480    ; 0d2fc: v_cmp_eq_u32_e32 vcc_lo, 0, v50
    dd 0xca220080, 0x03046482    ; 0d300: v_dual_mov_b32 v3, 0 :: v_dual_lshlrev_b32 v4, 2, v50
    dd 0xbe830080    ; 0d308: s_mov_b32 s3, 0
    dd 0xbf870001    ; 0d30c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7e0a0303    ; 0d310: v_mov_b32_e32 v5, v3
    dd 0xbfa0001b    ; 0d314: s_branch 27
    dd 0x8c7e017e    ; 0d318: s_or_b32 exec_lo, exec_lo, s1
    dd 0xbfc60000    ; 0d31c: s_wait_dscnt 0x0
    dd 0xd72c000b, 0x0202160c    ; 0d320: v_mul_lo_u32 v11, s12, v11
    dd 0xbf88ff83    ; 0d328: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870002    ; 0d32c: s_delay_alu instid0(VALU_DEP_2)
    dd 0x50000906    ; 0d330: v_add_nc_u64_e32 v[0:1], v[6:7], v[4:5]
    dd 0x4a040490    ; 0d334: v_add_nc_u32_e32 v2, 16, v2
    dd 0xbf881f9f    ; 0d338: s_wait_alu depctr_va_vdst(1)
    dd 0xbf850001    ; 0d33c: s_clause 0x1
    dd 0xee06807c, 0x05000000, 0x00005000    ; 0d340: global_store_b32 v[0:1], v10, off offset:80
    dd 0xee06807c, 0x04800000, 0x00009000    ; 0d34c: global_store_b32 v[0:1], v9, off offset:144
    dd 0xd44e0001, 0x02021102    ; 0d358: v_cmp_ge_u32_e64 s1, v2, v8
    dd 0x320c1691    ; 0d360: v_lshrrev_b32_e32 v6, 17, v11
    dd 0x8c030301    ; 0d364: s_or_b32 s3, s1, s3
    dd 0xbf880f9f    ; 0d368: s_wait_alu depctr_va_vdst(0)
    dd 0xee06807c, 0x03000000, 0x00001000    ; 0d36c: global_store_b32 v[0:1], v6, off offset:16
    dd 0xbfc50000    ; 0d378: s_wait_xcnt 0x0
    dd 0x917e037e    ; 0d37c: s_and_not1_b32 exec_lo, exec_lo, s3
    dd 0xbfa50030    ; 0d380: s_cbranch_execz 48
    dd 0xbf88ff83    ; 0d384: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd72c0006, 0x02013902    ; 0d388: v_mul_lo_u32 v6, v2, 28
    dd 0xca220080, 0x0a060482    ; 0d390: v_dual_mov_b32 v10, 0 :: v_dual_lshlrev_b32 v7, 2, v2
    dd 0x7e120280    ; 0d398: v_mov_b32_e32 v9, 0
    dd 0xbf881f9f    ; 0d39c: s_wait_alu depctr_va_vdst(1)
    dd 0xd8d8dd00, 0x00000007    ; 0d3a0: ds_load_b32 v0, v7 offset:56576
    dd 0xbfc60000    ; 0d3a8: s_wait_dscnt 0x0
    dd 0x32020098    ; 0d3ac: v_lshrrev_b32_e32 v1, 24, v0
    dd 0xbf870091    ; 0d3b0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd4490001, 0x02020332    ; 0d3b4: v_cmp_lt_u32_e64 s1, v50, v1
    dd 0xd501000b, 0x00066480    ; 0d3bc: v_cndmask_b32_e64 v11, 0, v50, s1
    dd 0xbf870091    ; 0d3c4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x30161681    ; 0d3c8: v_lshlrev_b32_e32 v11, 1, v11
    dd 0xd6550006, 0x042e0d07    ; 0d3cc: v_add3_u32 v6, v7, v6, v11
    dd 0xbf880f9f    ; 0d3d4: s_wait_alu depctr_va_vdst(0)
    dd 0xd8f0a400, 0x0b000006    ; 0d3d8: ds_load_u16 v11, v6 offset:41984
    dd 0xbe842001    ; 0d3e0: s_and_saveexec_b32 s4, s1
    dd 0xbfa50007    ; 0d3e4: s_cbranch_execz 7
    dd 0xbfc60000    ; 0d3e8: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 0d3ec: s_wait_alu depctr_vm_vsrc(0)
    dd 0xca22010b, 0x09061682    ; 0d3f0: v_dual_mov_b32 v9, v11 :: v_dual_lshlrev_b32 v6, 2, v11
    dd 0xbf880f9f    ; 0d3f8: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d8e420, 0x0a000006    ; 0d3fc: ds_load_b32 v10, v6 offset:58400
    dd 0x8c7e047e    ; 0d404: s_or_b32 exec_lo, exec_lo, s4
    dd 0xbf88ff83    ; 0d408: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd6fa0006, 0x00e9ff02, 0x000000d0    ; 0d40c: v_mad_nc_u64_u32 v[6:7], v2, 0xd0, s[58:59]
    dd 0xbe81206a    ; 0d418: s_and_saveexec_b32 s1, vcc_lo
    dd 0xbfa5ffbe    ; 0d41c: s_cbranch_execz 65470
    dd 0x360000ff, 0x00000fff    ; 0d420: v_and_b32_e32 v0, 0xfff, v0
    dd 0xbf880f9f    ; 0d428: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x00000000, 0x00000006    ; 0d42c: global_store_b128 v[6:7], v[0:3], off
    dd 0xbfa0ffb7    ; 0d438: s_branch 65463
    dd 0x8c7e017e    ; 0d43c: s_or_b32 exec_lo, exec_lo, s1
    dd 0xbfa00001    ; 0d440: s_branch 1
    dd 0x8c7e027e    ; 0d444: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbe812000    ; 0d448: s_and_saveexec_b32 s1, s0
    dd 0xbfa50006    ; 0d44c: s_cbranch_execz 6
    dd 0xbf88ff83    ; 0d450: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e000280    ; 0d454: v_mov_b32_e32 v0, 0
    dd 0xbf880f9f    ; 0d458: s_wait_alu depctr_va_vdst(0)
    dd 0xee068034, 0x00080000, 0x00000000    ; 0d45c: global_store_b32 v0, v0, s[52:53] scope:SCOPE_DEV
    dd 0xbfb60003    ; 0d468: s_sendmsg sendmsg(MSG_DEALLOC_VGPRS)
    dd 0xbfb00000    ; 0d46c: s_endpgm
    dd 0xbf870091    ; 0d470: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003c, 0x003676ff, 0x7fffffff    ; 0d474: v_cndmask_b32_e64 v60, 0x7fffffff, v59, s13
    dd 0x7e7a02fa, 0xff01613c    ; 0d480: v_mov_b32_dpp v61, v60 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0d488: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x22787b3c    ; 0d48c: v_min_i32_e32 v60, v60, v61
    dd 0x7e7a02fa, 0xff01623c    ; 0d490: v_mov_b32_dpp v61, v60 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0d498: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x22787b3c    ; 0d49c: v_min_i32_e32 v60, v60, v61
    dd 0x7e7a02fa, 0xff01643c    ; 0d4a0: v_mov_b32_dpp v61, v60 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0d4a8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x22787b3c    ; 0d4ac: v_min_i32_e32 v60, v60, v61
    dd 0x7e7a02fa, 0xff01683c    ; 0d4b0: v_mov_b32_dpp v61, v60 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf870001    ; 0d4b8: s_delay_alu instid0(VALU_DEP_1)
    dd 0x22787b3c    ; 0d4bc: v_min_i32_e32 v60, v60, v61
    dd 0xbf880f9f    ; 0d4c0: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x3d003c36    ; 0d4c4: ds_bpermute_b32 v61, v54, v60
    dd 0xbfc60000    ; 0d4cc: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 0d4d0: s_wait_alu depctr_vm_vsrc(0)
    dd 0x22787b3c    ; 0d4d4: v_min_i32_e32 v60, v60, v61
    dd 0xbf8704a1    ; 0d4d8: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xd44a000e, 0x0202793b    ; 0d4dc: v_cmp_eq_u32_e64 s14, v59, v60
    dd 0x8b0d0e0d    ; 0d4e4: s_and_b32 s13, s13, s14
    dd 0xd501003c, 0x00350280    ; 0d4e8: v_cndmask_b32_e64 v60, 0, 1, s13
    dd 0xbf8704b1    ; 0d4f0: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xd44d000d, 0x02027880    ; 0d4f4: v_cmp_ne_u32_e64 s13, 0, v60
    dd 0xbf06800d    ; 0d4fc: s_cmp_eq_u32 s13, 0
    dd 0xbe8d080d    ; 0d500: s_ctz_i32_b32 s13, s13
    dd 0x981f0d0f    ; 0d504: s_cselect_b32 s31, s15, s13
    dd 0xbfa0e6ea    ; 0d508: s_branch 59114
    dd 0xbf870091    ; 0d50c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003b, 0x005e74ff, 0x7fffffff    ; 0d510: v_cndmask_b32_e64 v59, 0x7fffffff, v58, s23
    dd 0x7e7802fa, 0xff01613b    ; 0d51c: v_mov_b32_dpp v60, v59 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0d524: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2276793b    ; 0d528: v_min_i32_e32 v59, v59, v60
    dd 0x7e7802fa, 0xff01623b    ; 0d52c: v_mov_b32_dpp v60, v59 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0d534: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2276793b    ; 0d538: v_min_i32_e32 v59, v59, v60
    dd 0x7e7802fa, 0xff01643b    ; 0d53c: v_mov_b32_dpp v60, v59 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0d544: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2276793b    ; 0d548: v_min_i32_e32 v59, v59, v60
    dd 0x7e7802fa, 0xff01683b    ; 0d54c: v_mov_b32_dpp v60, v59 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf870001    ; 0d554: s_delay_alu instid0(VALU_DEP_1)
    dd 0x2276793b    ; 0d558: v_min_i32_e32 v59, v59, v60
    dd 0xbf880f9f    ; 0d55c: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x3c003b36    ; 0d560: ds_bpermute_b32 v60, v54, v59
    dd 0xbfc60000    ; 0d568: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 0d56c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x2276793b    ; 0d570: v_min_i32_e32 v59, v59, v60
    dd 0xbf8704a1    ; 0d574: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x7c94773a    ; 0d578: v_cmp_eq_u32_e32 vcc_lo, v58, v59
    dd 0x8b026a17    ; 0d57c: s_and_b32 s2, s23, vcc_lo
    dd 0xd501003b, 0x00090280    ; 0d580: v_cndmask_b32_e64 v59, 0, 1, s2
    dd 0xbf8704b1    ; 0d588: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0x7c9a7680    ; 0d58c: v_cmp_ne_u32_e32 vcc_lo, 0, v59
    dd 0xbf06806a    ; 0d590: s_cmp_eq_u32 vcc_lo, 0
    dd 0xbe82086a    ; 0d594: s_ctz_i32_b32 s2, vcc_lo
    dd 0x9809020a    ; 0d598: s_cselect_b32 s9, s10, s2
    dd 0xbfa0e72f    ; 0d59c: s_branch 59183
    dd 0xbf870091    ; 0d5a0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003c, 0x003676ff, 0x7fffffff    ; 0d5a4: v_cndmask_b32_e64 v60, 0x7fffffff, v59, s13
    dd 0x7e7a02fa, 0xff01613c    ; 0d5b0: v_mov_b32_dpp v61, v60 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0d5b8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x22787b3c    ; 0d5bc: v_min_i32_e32 v60, v60, v61
    dd 0x7e7a02fa, 0xff01623c    ; 0d5c0: v_mov_b32_dpp v61, v60 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0d5c8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x22787b3c    ; 0d5cc: v_min_i32_e32 v60, v60, v61
    dd 0x7e7a02fa, 0xff01643c    ; 0d5d0: v_mov_b32_dpp v61, v60 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0d5d8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x22787b3c    ; 0d5dc: v_min_i32_e32 v60, v60, v61
    dd 0x7e7a02fa, 0xff01683c    ; 0d5e0: v_mov_b32_dpp v61, v60 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf870001    ; 0d5e8: s_delay_alu instid0(VALU_DEP_1)
    dd 0x22787b3c    ; 0d5ec: v_min_i32_e32 v60, v60, v61
    dd 0xbf880f9f    ; 0d5f0: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x3d003c36    ; 0d5f4: ds_bpermute_b32 v61, v54, v60
    dd 0xbfc60000    ; 0d5fc: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 0d600: s_wait_alu depctr_vm_vsrc(0)
    dd 0x22787b3c    ; 0d604: v_min_i32_e32 v60, v60, v61
    dd 0xbf8704a1    ; 0d608: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xd44a000e, 0x0202793b    ; 0d60c: v_cmp_eq_u32_e64 s14, v59, v60
    dd 0x8b0d0e0d    ; 0d614: s_and_b32 s13, s13, s14
    dd 0xd501003c, 0x00350280    ; 0d618: v_cndmask_b32_e64 v60, 0, 1, s13
    dd 0xbf8704b1    ; 0d620: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xd44d000d, 0x02027880    ; 0d624: v_cmp_ne_u32_e64 s13, 0, v60
    dd 0xbf06800d    ; 0d62c: s_cmp_eq_u32 s13, 0
    dd 0xbe8d080d    ; 0d630: s_ctz_i32_b32 s13, s13
    dd 0x98250d0f    ; 0d634: s_cselect_b32 s37, s15, s13
    dd 0xbfa0e83d    ; 0d638: s_branch 59453
    dd 0xbf870091    ; 0d63c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003b, 0x005e74ff, 0x7fffffff    ; 0d640: v_cndmask_b32_e64 v59, 0x7fffffff, v58, s23
    dd 0x7e7802fa, 0xff01613b    ; 0d64c: v_mov_b32_dpp v60, v59 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0d654: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2276793b    ; 0d658: v_min_i32_e32 v59, v59, v60
    dd 0x7e7802fa, 0xff01623b    ; 0d65c: v_mov_b32_dpp v60, v59 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0d664: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2276793b    ; 0d668: v_min_i32_e32 v59, v59, v60
    dd 0x7e7802fa, 0xff01643b    ; 0d66c: v_mov_b32_dpp v60, v59 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0d674: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2276793b    ; 0d678: v_min_i32_e32 v59, v59, v60
    dd 0x7e7802fa, 0xff01683b    ; 0d67c: v_mov_b32_dpp v60, v59 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf870001    ; 0d684: s_delay_alu instid0(VALU_DEP_1)
    dd 0x2276793b    ; 0d688: v_min_i32_e32 v59, v59, v60
    dd 0xbf880f9f    ; 0d68c: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x3c003b36    ; 0d690: ds_bpermute_b32 v60, v54, v59
    dd 0xbfc60000    ; 0d698: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 0d69c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x2276793b    ; 0d6a0: v_min_i32_e32 v59, v59, v60
    dd 0xbf8704a1    ; 0d6a4: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x7c94773a    ; 0d6a8: v_cmp_eq_u32_e32 vcc_lo, v58, v59
    dd 0x8b026a17    ; 0d6ac: s_and_b32 s2, s23, vcc_lo
    dd 0xd501003b, 0x00090280    ; 0d6b0: v_cndmask_b32_e64 v59, 0, 1, s2
    dd 0xbf8704b1    ; 0d6b8: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0x7c9a7680    ; 0d6bc: v_cmp_ne_u32_e32 vcc_lo, 0, v59
    dd 0xbf06806a    ; 0d6c0: s_cmp_eq_u32 vcc_lo, 0
    dd 0xbe82086a    ; 0d6c4: s_ctz_i32_b32 s2, vcc_lo
    dd 0x9809020a    ; 0d6c8: s_cselect_b32 s9, s10, s2
    dd 0xbfa0e881    ; 0d6cc: s_branch 59521
    dd 0xbf870091    ; 0d6d0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003c, 0x003676ff, 0x7fffffff    ; 0d6d4: v_cndmask_b32_e64 v60, 0x7fffffff, v59, s13
    dd 0x7e7a02fa, 0xff01613c    ; 0d6e0: v_mov_b32_dpp v61, v60 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0d6e8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x22787b3c    ; 0d6ec: v_min_i32_e32 v60, v60, v61
    dd 0x7e7a02fa, 0xff01623c    ; 0d6f0: v_mov_b32_dpp v61, v60 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0d6f8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x22787b3c    ; 0d6fc: v_min_i32_e32 v60, v60, v61
    dd 0x7e7a02fa, 0xff01643c    ; 0d700: v_mov_b32_dpp v61, v60 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0d708: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x22787b3c    ; 0d70c: v_min_i32_e32 v60, v60, v61
    dd 0x7e7a02fa, 0xff01683c    ; 0d710: v_mov_b32_dpp v61, v60 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf870001    ; 0d718: s_delay_alu instid0(VALU_DEP_1)
    dd 0x22787b3c    ; 0d71c: v_min_i32_e32 v60, v60, v61
    dd 0xbf880f9f    ; 0d720: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x3d003c36    ; 0d724: ds_bpermute_b32 v61, v54, v60
    dd 0xbfc60000    ; 0d72c: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 0d730: s_wait_alu depctr_vm_vsrc(0)
    dd 0x22787b3c    ; 0d734: v_min_i32_e32 v60, v60, v61
    dd 0xbf8704a1    ; 0d738: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xd44a000e, 0x0202793b    ; 0d73c: v_cmp_eq_u32_e64 s14, v59, v60
    dd 0x8b0d0e0d    ; 0d744: s_and_b32 s13, s13, s14
    dd 0xd501003c, 0x00350280    ; 0d748: v_cndmask_b32_e64 v60, 0, 1, s13
    dd 0xbf8704b1    ; 0d750: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xd44d000d, 0x02027880    ; 0d754: v_cmp_ne_u32_e64 s13, 0, v60
    dd 0xbf06800d    ; 0d75c: s_cmp_eq_u32 s13, 0
    dd 0xbe8d080d    ; 0d760: s_ctz_i32_b32 s13, s13
    dd 0x98290d0f    ; 0d764: s_cselect_b32 s41, s15, s13
    dd 0xbfa0e98f    ; 0d768: s_branch 59791
    dd 0xbf870091    ; 0d76c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003b, 0x005e74ff, 0x7fffffff    ; 0d770: v_cndmask_b32_e64 v59, 0x7fffffff, v58, s23
    dd 0x7e7802fa, 0xff01613b    ; 0d77c: v_mov_b32_dpp v60, v59 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0d784: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2276793b    ; 0d788: v_min_i32_e32 v59, v59, v60
    dd 0x7e7802fa, 0xff01623b    ; 0d78c: v_mov_b32_dpp v60, v59 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0d794: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2276793b    ; 0d798: v_min_i32_e32 v59, v59, v60
    dd 0x7e7802fa, 0xff01643b    ; 0d79c: v_mov_b32_dpp v60, v59 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0d7a4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2276793b    ; 0d7a8: v_min_i32_e32 v59, v59, v60
    dd 0x7e7802fa, 0xff01683b    ; 0d7ac: v_mov_b32_dpp v60, v59 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf870001    ; 0d7b4: s_delay_alu instid0(VALU_DEP_1)
    dd 0x2276793b    ; 0d7b8: v_min_i32_e32 v59, v59, v60
    dd 0xbf880f9f    ; 0d7bc: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x3c003b36    ; 0d7c0: ds_bpermute_b32 v60, v54, v59
    dd 0xbfc60000    ; 0d7c8: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 0d7cc: s_wait_alu depctr_vm_vsrc(0)
    dd 0x2276793b    ; 0d7d0: v_min_i32_e32 v59, v59, v60
    dd 0xbf8704a1    ; 0d7d4: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x7c94773a    ; 0d7d8: v_cmp_eq_u32_e32 vcc_lo, v58, v59
    dd 0x8b026a17    ; 0d7dc: s_and_b32 s2, s23, vcc_lo
    dd 0xd501003b, 0x00090280    ; 0d7e0: v_cndmask_b32_e64 v59, 0, 1, s2
    dd 0xbf8704b1    ; 0d7e8: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0x7c9a7680    ; 0d7ec: v_cmp_ne_u32_e32 vcc_lo, 0, v59
    dd 0xbf06806a    ; 0d7f0: s_cmp_eq_u32 vcc_lo, 0
    dd 0xbe82086a    ; 0d7f4: s_ctz_i32_b32 s2, vcc_lo
    dd 0x9809020a    ; 0d7f8: s_cselect_b32 s9, s10, s2
    dd 0xbfa0e9d3    ; 0d7fc: s_branch 59859
    dd 0xbf870091    ; 0d800: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003c, 0x003676ff, 0x7fffffff    ; 0d804: v_cndmask_b32_e64 v60, 0x7fffffff, v59, s13
    dd 0x7e7a02fa, 0xff01613c    ; 0d810: v_mov_b32_dpp v61, v60 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0d818: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x22787b3c    ; 0d81c: v_min_i32_e32 v60, v60, v61
    dd 0x7e7a02fa, 0xff01623c    ; 0d820: v_mov_b32_dpp v61, v60 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0d828: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x22787b3c    ; 0d82c: v_min_i32_e32 v60, v60, v61
    dd 0x7e7a02fa, 0xff01643c    ; 0d830: v_mov_b32_dpp v61, v60 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0d838: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x22787b3c    ; 0d83c: v_min_i32_e32 v60, v60, v61
    dd 0x7e7a02fa, 0xff01683c    ; 0d840: v_mov_b32_dpp v61, v60 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf870001    ; 0d848: s_delay_alu instid0(VALU_DEP_1)
    dd 0x22787b3c    ; 0d84c: v_min_i32_e32 v60, v60, v61
    dd 0xbf880f9f    ; 0d850: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x3d003c36    ; 0d854: ds_bpermute_b32 v61, v54, v60
    dd 0xbfc60000    ; 0d85c: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 0d860: s_wait_alu depctr_vm_vsrc(0)
    dd 0x22787b3c    ; 0d864: v_min_i32_e32 v60, v60, v61
    dd 0xbf8704a1    ; 0d868: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xd44a000e, 0x0202793b    ; 0d86c: v_cmp_eq_u32_e64 s14, v59, v60
    dd 0x8b0d0e0d    ; 0d874: s_and_b32 s13, s13, s14
    dd 0xd501003c, 0x00350280    ; 0d878: v_cndmask_b32_e64 v60, 0, 1, s13
    dd 0xbf8704b1    ; 0d880: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xd44d000d, 0x02027880    ; 0d884: v_cmp_ne_u32_e64 s13, 0, v60
    dd 0xbf06800d    ; 0d88c: s_cmp_eq_u32 s13, 0
    dd 0xbe8d080d    ; 0d890: s_ctz_i32_b32 s13, s13
    dd 0x982e0d0f    ; 0d894: s_cselect_b32 s46, s15, s13
    dd 0xbfa0eae1    ; 0d898: s_branch 60129
    dd 0xbf870091    ; 0d89c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003b, 0x005e50ff, 0x7fffffff    ; 0d8a0: v_cndmask_b32_e64 v59, 0x7fffffff, v40, s23
    dd 0x7e7802fa, 0xff01613b    ; 0d8ac: v_mov_b32_dpp v60, v59 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0d8b4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2276793b    ; 0d8b8: v_min_i32_e32 v59, v59, v60
    dd 0x7e7802fa, 0xff01623b    ; 0d8bc: v_mov_b32_dpp v60, v59 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0d8c4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2276793b    ; 0d8c8: v_min_i32_e32 v59, v59, v60
    dd 0x7e7802fa, 0xff01643b    ; 0d8cc: v_mov_b32_dpp v60, v59 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0d8d4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2276793b    ; 0d8d8: v_min_i32_e32 v59, v59, v60
    dd 0x7e7802fa, 0xff01683b    ; 0d8dc: v_mov_b32_dpp v60, v59 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf870001    ; 0d8e4: s_delay_alu instid0(VALU_DEP_1)
    dd 0x2276793b    ; 0d8e8: v_min_i32_e32 v59, v59, v60
    dd 0xbf880f9f    ; 0d8ec: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x3c003b36    ; 0d8f0: ds_bpermute_b32 v60, v54, v59
    dd 0xbfc60000    ; 0d8f8: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 0d8fc: s_wait_alu depctr_vm_vsrc(0)
    dd 0x2276793b    ; 0d900: v_min_i32_e32 v59, v59, v60
    dd 0xbf8704a1    ; 0d904: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x7c947728    ; 0d908: v_cmp_eq_u32_e32 vcc_lo, v40, v59
    dd 0x8b026a17    ; 0d90c: s_and_b32 s2, s23, vcc_lo
    dd 0xd501003b, 0x00090280    ; 0d910: v_cndmask_b32_e64 v59, 0, 1, s2
    dd 0xbf8704b1    ; 0d918: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0x7c9a7680    ; 0d91c: v_cmp_ne_u32_e32 vcc_lo, 0, v59
    dd 0xbf06806a    ; 0d920: s_cmp_eq_u32 vcc_lo, 0
    dd 0xbe82086a    ; 0d924: s_ctz_i32_b32 s2, vcc_lo
    dd 0x9809020a    ; 0d928: s_cselect_b32 s9, s10, s2
    dd 0xbfa0eb25    ; 0d92c: s_branch 60197
    dd 0xbf870091    ; 0d930: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003c, 0x003676ff, 0x7fffffff    ; 0d934: v_cndmask_b32_e64 v60, 0x7fffffff, v59, s13
    dd 0x7e7a02fa, 0xff01613c    ; 0d940: v_mov_b32_dpp v61, v60 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0d948: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x22787b3c    ; 0d94c: v_min_i32_e32 v60, v60, v61
    dd 0x7e7a02fa, 0xff01623c    ; 0d950: v_mov_b32_dpp v61, v60 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0d958: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x22787b3c    ; 0d95c: v_min_i32_e32 v60, v60, v61
    dd 0x7e7a02fa, 0xff01643c    ; 0d960: v_mov_b32_dpp v61, v60 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0d968: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x22787b3c    ; 0d96c: v_min_i32_e32 v60, v60, v61
    dd 0x7e7a02fa, 0xff01683c    ; 0d970: v_mov_b32_dpp v61, v60 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf870001    ; 0d978: s_delay_alu instid0(VALU_DEP_1)
    dd 0x22787b3c    ; 0d97c: v_min_i32_e32 v60, v60, v61
    dd 0xbf880f9f    ; 0d980: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x3d003c36    ; 0d984: ds_bpermute_b32 v61, v54, v60
    dd 0xbfc60000    ; 0d98c: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 0d990: s_wait_alu depctr_vm_vsrc(0)
    dd 0x22787b3c    ; 0d994: v_min_i32_e32 v60, v60, v61
    dd 0xbf8704a1    ; 0d998: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xd44a000e, 0x0202793b    ; 0d99c: v_cmp_eq_u32_e64 s14, v59, v60
    dd 0x8b0d0e0d    ; 0d9a4: s_and_b32 s13, s13, s14
    dd 0xd501003c, 0x00350280    ; 0d9a8: v_cndmask_b32_e64 v60, 0, 1, s13
    dd 0xbf8704b1    ; 0d9b0: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xd44d000d, 0x02027880    ; 0d9b4: v_cmp_ne_u32_e64 s13, 0, v60
    dd 0xbf06800d    ; 0d9bc: s_cmp_eq_u32 s13, 0
    dd 0xbe8d080d    ; 0d9c0: s_ctz_i32_b32 s13, s13
    dd 0x98450d0f    ; 0d9c4: s_cselect_b32 s69, s15, s13
    dd 0xbfa0ec36    ; 0d9c8: s_branch 60470
    dd 0xbf870091    ; 0d9cc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003b, 0x005e74ff, 0x7fffffff    ; 0d9d0: v_cndmask_b32_e64 v59, 0x7fffffff, v58, s23
    dd 0x7e7802fa, 0xff01613b    ; 0d9dc: v_mov_b32_dpp v60, v59 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0d9e4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2276793b    ; 0d9e8: v_min_i32_e32 v59, v59, v60
    dd 0x7e7802fa, 0xff01623b    ; 0d9ec: v_mov_b32_dpp v60, v59 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0d9f4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2276793b    ; 0d9f8: v_min_i32_e32 v59, v59, v60
    dd 0x7e7802fa, 0xff01643b    ; 0d9fc: v_mov_b32_dpp v60, v59 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0da04: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2276793b    ; 0da08: v_min_i32_e32 v59, v59, v60
    dd 0x7e7802fa, 0xff01683b    ; 0da0c: v_mov_b32_dpp v60, v59 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf870001    ; 0da14: s_delay_alu instid0(VALU_DEP_1)
    dd 0x2276793b    ; 0da18: v_min_i32_e32 v59, v59, v60
    dd 0xbf880f9f    ; 0da1c: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x3c003b36    ; 0da20: ds_bpermute_b32 v60, v54, v59
    dd 0xbfc60000    ; 0da28: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 0da2c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x2276793b    ; 0da30: v_min_i32_e32 v59, v59, v60
    dd 0xbf8704a1    ; 0da34: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x7c94773a    ; 0da38: v_cmp_eq_u32_e32 vcc_lo, v58, v59
    dd 0x8b026a17    ; 0da3c: s_and_b32 s2, s23, vcc_lo
    dd 0xd501003b, 0x00090280    ; 0da40: v_cndmask_b32_e64 v59, 0, 1, s2
    dd 0xbf8704b1    ; 0da48: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0x7c9a7680    ; 0da4c: v_cmp_ne_u32_e32 vcc_lo, 0, v59
    dd 0xbf06806a    ; 0da50: s_cmp_eq_u32 vcc_lo, 0
    dd 0xbe82086a    ; 0da54: s_ctz_i32_b32 s2, vcc_lo
    dd 0x9809020a    ; 0da58: s_cselect_b32 s9, s10, s2
    dd 0xbfa0ec7a    ; 0da5c: s_branch 60538
    dd 0xbf870091    ; 0da60: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010029, 0x000e50ff, 0x7fffffff    ; 0da64: v_cndmask_b32_e64 v41, 0x7fffffff, v40, s3
    dd 0x7e5402fa, 0xff016129    ; 0da70: v_mov_b32_dpp v42, v41 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0da78: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x22525529    ; 0da7c: v_min_i32_e32 v41, v41, v42
    dd 0x7e5402fa, 0xff016229    ; 0da80: v_mov_b32_dpp v42, v41 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0da88: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x22525529    ; 0da8c: v_min_i32_e32 v41, v41, v42
    dd 0x7e5402fa, 0xff016429    ; 0da90: v_mov_b32_dpp v42, v41 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0da98: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x22525529    ; 0da9c: v_min_i32_e32 v41, v41, v42
    dd 0x7e5402fa, 0xff016829    ; 0daa0: v_mov_b32_dpp v42, v41 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf870001    ; 0daa8: s_delay_alu instid0(VALU_DEP_1)
    dd 0x22525529    ; 0daac: v_min_i32_e32 v41, v41, v42
    dd 0xbf880f9f    ; 0dab0: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x2a002936    ; 0dab4: ds_bpermute_b32 v42, v54, v41
    dd 0xbfc60000    ; 0dabc: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 0dac0: s_wait_alu depctr_vm_vsrc(0)
    dd 0x22525529    ; 0dac4: v_min_i32_e32 v41, v41, v42
    dd 0xbf8704a1    ; 0dac8: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xd44a0004, 0x02025328    ; 0dacc: v_cmp_eq_u32_e64 s4, v40, v41
    dd 0x8b030403    ; 0dad4: s_and_b32 s3, s3, s4
    dd 0xd5010029, 0x000d0280    ; 0dad8: v_cndmask_b32_e64 v41, 0, 1, s3
    dd 0xbf8704b1    ; 0dae0: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xd44d0003, 0x02025280    ; 0dae4: v_cmp_ne_u32_e64 s3, 0, v41
    dd 0xbf068003    ; 0daec: s_cmp_eq_u32 s3, 0
    dd 0xbe830803    ; 0daf0: s_ctz_i32_b32 s3, s3
    dd 0x98460305    ; 0daf4: s_cselect_b32 s70, s5, s3
    dd 0xbfa0ed88    ; 0daf8: s_branch 60808
    dd 0xbf870091    ; 0dafc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501000f, 0x005e1cff, 0x7fffffff    ; 0db00: v_cndmask_b32_e64 v15, 0x7fffffff, v14, s23
    dd 0x7e2002fa, 0xff01610f    ; 0db0c: v_mov_b32_dpp v16, v15 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0db14: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x221e210f    ; 0db18: v_min_i32_e32 v15, v15, v16
    dd 0x7e2002fa, 0xff01620f    ; 0db1c: v_mov_b32_dpp v16, v15 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0db24: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x221e210f    ; 0db28: v_min_i32_e32 v15, v15, v16
    dd 0x7e2002fa, 0xff01640f    ; 0db2c: v_mov_b32_dpp v16, v15 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0db34: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x221e210f    ; 0db38: v_min_i32_e32 v15, v15, v16
    dd 0x7e2002fa, 0xff01680f    ; 0db3c: v_mov_b32_dpp v16, v15 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf870001    ; 0db44: s_delay_alu instid0(VALU_DEP_1)
    dd 0x221e210f    ; 0db48: v_min_i32_e32 v15, v15, v16
    dd 0xbf880f9f    ; 0db4c: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x10000f36    ; 0db50: ds_bpermute_b32 v16, v54, v15
    dd 0xbfc60000    ; 0db58: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 0db5c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x221e210f    ; 0db60: v_min_i32_e32 v15, v15, v16
    dd 0xbf8704a1    ; 0db64: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xd44a0007, 0x02021f0e    ; 0db68: v_cmp_eq_u32_e64 s7, v14, v15
    dd 0x8b070717    ; 0db70: s_and_b32 s7, s23, s7
    dd 0xd501000f, 0x001d0280    ; 0db74: v_cndmask_b32_e64 v15, 0, 1, s7
    dd 0xbf8704b1    ; 0db7c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xd44d0007, 0x02021e80    ; 0db80: v_cmp_ne_u32_e64 s7, 0, v15
    dd 0xbf068007    ; 0db88: s_cmp_eq_u32 s7, 0
    dd 0xbe870807    ; 0db8c: s_ctz_i32_b32 s7, s7
    dd 0x98140716    ; 0db90: s_cselect_b32 s20, s22, s7
    dd 0xbfa0edc9    ; 0db94: s_branch 60873
    dd 0xbf880f9f    ; 0db98: s_wait_alu depctr_va_vdst(0)
    dd 0xee06807c, 0x05080000, 0x00000006    ; 0db9c: global_store_b32 v[6:7], v10, off scope:SCOPE_DEV
    dd 0xbfc50000    ; 0dba8: s_wait_xcnt 0x0
    dd 0xee06807c, 0x01880000, 0x00000004    ; 0dbac: global_store_b32 v[4:5], v3, off scope:SCOPE_DEV
    dd 0xbfc50000    ; 0dbb8: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 0dbbc: s_wait_alu depctr_vm_vsrc(0)
    dd 0x32060483    ; 0dbc0: v_lshrrev_b32_e32 v3, 3, v2
    dd 0xd5180002, 0x02010302    ; 0dbc4: v_lshlrev_b32_e64 v2, v2, 1
    dd 0xbf870092    ; 0dbcc: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x36060684    ; 0dbd0: v_and_b32_e32 v3, 4, v3
    dd 0xd60b0003, 0x040d190a    ; 0dbd4: v_mad_u32_u24 v3, v10, 12, v3
    dd 0xbf880f9f    ; 0dbdc: s_wait_alu depctr_va_vdst(0)
    dd 0xd8286200, 0x00000203    ; 0dbe0: ds_or_b32 v3, v2 offset:25088
    dd 0x8c7e067e    ; 0dbe8: s_or_b32 exec_lo, exec_lo, s6
    dd 0x8b020102    ; 0dbec: s_and_b32 s2, s2, s1
    dd 0xbe810080    ; 0dbf0: s_mov_b32 s1, 0
    dd 0xbe862002    ; 0dbf4: s_and_saveexec_b32 s6, s2
    dd 0xbf870009    ; 0dbf8: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8d02067e    ; 0dbfc: s_xor_b32 s2, exec_lo, s6
    dd 0xbfa5004e    ; 0dc00: s_cbranch_execz 78
    dd 0xbf88ff83    ; 0dc04: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd60b0002, 0x04050734    ; 0dc08: v_mad_u32_u24 v2, v52, 3, v1
    dd 0x7e060280    ; 0dc10: v_mov_b32_e32 v3, 0
    dd 0xa006800c    ; 0dc14: s_add_f32 s6, s12, 0
    dd 0x8b01217e    ; 0dc18: s_and_b32 s1, exec_lo, s33
    dd 0xbf870112    ; 0dc1c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x30140482    ; 0dc20: v_lshlrev_b32_e32 v10, 2, v2
    dd 0x50080404    ; 0dc24: v_add_nc_u64_e32 v[4:5], s[4:5], v[2:3]
    dd 0xa0041006    ; 0dc28: s_add_f32 s4, s6, s16
    dd 0xbf881f9f    ; 0dc2c: s_wait_alu depctr_va_vdst(1)
    dd 0xd8347400, 0x0000080a    ; 0dc30: ds_store_b32 v10, v8 offset:29696
    dd 0xa0030304    ; 0dc38: s_add_f32 s3, s4, s3
    dd 0x3e080882    ; 0dc3c: v_lshlrev_b64_e32 v[4:5], 2, v[4:5]
    dd 0xbf87009a    ; 0dc40: s_delay_alu instid0(SALU_CYCLE_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xa003ff03, 0x1e3ce508    ; 0dc44: s_add_f32 s3, s3, 0x1e3ce508
    dd 0x500c0836    ; 0dc4c: v_add_nc_u64_e32 v[6:7], s[54:55], v[4:5]
    dd 0x50080838    ; 0dc50: v_add_nc_u64_e32 v[4:5], s[56:57], v[4:5]
    dd 0xbf870129    ; 0dc54: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xd6fc7c03, 0x04240603    ; 0dc58: v_div_scale_f32 v3, null, s3, s3, v9
    dd 0xd6fc6a0b, 0x04240709    ; 0dc60: v_div_scale_f32 v11, vcc_lo, v9, s3, v9
    dd 0x7e1a5503    ; 0dc68: v_rcp_f32_e32 v13, v3
    dd 0x7e000000    ; 0dc6c: v_nop
    dd 0xbf870095    ; 0dc70: s_delay_alu instid0(TRANS32_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd613000e, 0x23ca1b03    ; 0dc74: v_fma_f32 v14, -v3, v13, 1.0
    dd 0x561a1b0e    ; 0dc7c: v_fmac_f32_e32 v13, v14, v13
    dd 0xbf870091    ; 0dc80: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x101c1b0b    ; 0dc84: v_mul_f32_e32 v14, v11, v13
    dd 0xd613000f, 0x242e1d03    ; 0dc88: v_fma_f32 v15, -v3, v14, v11
    dd 0xbf870091    ; 0dc90: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x561c1b0f    ; 0dc94: v_fmac_f32_e32 v14, v15, v13
    dd 0xd6130003, 0x242e1d03    ; 0dc98: v_fma_f32 v3, -v3, v14, v11
    dd 0xbf870091    ; 0dca0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6370003, 0x043a1b03    ; 0dca4: v_div_fmas_f32 v3, v3, v13, v14
    dd 0xd6270003, 0x04240703    ; 0dcac: v_div_fixup_f32 v3, v3, s3, v9
    dd 0xbf870001    ; 0dcb4: s_delay_alu instid0(VALU_DEP_1)
    dd 0x10060647    ; 0dcb8: v_mul_f32_e32 v3, s71, v3
    dd 0xbeea0001    ; 0dcbc: s_mov_b32 vcc_lo, s1
    dd 0xbfa30015    ; 0dcc0: s_cbranch_vccz 21
    dd 0xbe81007e    ; 0dcc4: s_mov_b32 s1, exec_lo
    dd 0xbf880f9f    ; 0dcc8: s_wait_alu depctr_va_vdst(0)
    dd 0xee06807c, 0x04000000, 0x00000006    ; 0dccc: global_store_b32 v[6:7], v8, off
    dd 0xee06807c, 0x01800000, 0x00000004    ; 0dcd8: global_store_b32 v[4:5], v3, off
    dd 0xbfc50000    ; 0dce4: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 0dce8: s_wait_alu depctr_vm_vsrc(0)
    dd 0x380814ff, 0x00011c00    ; 0dcec: v_or_b32_e32 v4, 0x11c00, v10
    dd 0x4a0a14ff, 0x00011d80    ; 0dcf4: v_add_nc_u32_e32 v5, 0x11d80, v10
    dd 0xbf881f9f    ; 0dcfc: s_wait_alu depctr_va_vdst(1)
    dd 0xd8340000, 0x00000804    ; 0dd00: ds_store_b32 v4, v8
    dd 0xbf880f9f    ; 0dd08: s_wait_alu depctr_va_vdst(0)
    dd 0xd8340000, 0x00000305    ; 0dd0c: ds_store_b32 v5, v3
    dd 0xbfa00009    ; 0dd14: s_branch 9
    dd 0xbe81007e    ; 0dd18: s_mov_b32 s1, exec_lo
    dd 0xbf880f9f    ; 0dd1c: s_wait_alu depctr_va_vdst(0)
    dd 0xee06807c, 0x04080000, 0x00000006    ; 0dd20: global_store_b32 v[6:7], v8, off scope:SCOPE_DEV
    dd 0xbfc50000    ; 0dd2c: s_wait_xcnt 0x0
    dd 0xee06807c, 0x01880000, 0x00000004    ; 0dd30: global_store_b32 v[4:5], v3, off scope:SCOPE_DEV
    dd 0xbfc50000    ; 0dd3c: s_wait_xcnt 0x0
    dd 0x8c7e027e    ; 0dd40: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbf870009    ; 0dd44: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b187e01    ; 0dd48: s_and_b32 s24, s1, exec_lo
    dd 0x8c7e0a7e    ; 0dd4c: s_or_b32 exec_lo, exec_lo, s10
    dd 0xbfa0e3f6    ; 0dd50: s_branch 58358
    dd 0xbf870091    ; 0dd54: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010019, 0x001630ff, 0x7fffffff    ; 0dd58: v_cndmask_b32_e64 v25, 0x7fffffff, v24, s5
    dd 0x7e3402fa, 0xff016119    ; 0dd64: v_mov_b32_dpp v26, v25 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0dd6c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x22323519    ; 0dd70: v_min_i32_e32 v25, v25, v26
    dd 0x7e3402fa, 0xff016219    ; 0dd74: v_mov_b32_dpp v26, v25 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0dd7c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x22323519    ; 0dd80: v_min_i32_e32 v25, v25, v26
    dd 0x7e3402fa, 0xff016419    ; 0dd84: v_mov_b32_dpp v26, v25 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0dd8c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x22323519    ; 0dd90: v_min_i32_e32 v25, v25, v26
    dd 0x7e3402fa, 0xff016819    ; 0dd94: v_mov_b32_dpp v26, v25 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf8700d1    ; 0dd9c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_4) | instid1(VALU_DEP_1)
    dd 0x22323519    ; 0dda0: v_min_i32_e32 v25, v25, v26
    dd 0xbf880f9f    ; 0dda4: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x1a00190d    ; 0dda8: ds_bpermute_b32 v26, v13, v25
    dd 0xbfc60000    ; 0ddb0: s_wait_dscnt 0x0
    dd 0x22323519    ; 0ddb4: v_min_i32_e32 v25, v25, v26
    dd 0xd44a0006, 0x02023318    ; 0ddb8: v_cmp_eq_u32_e64 s6, v24, v25
    dd 0x8b050605    ; 0ddc0: s_and_b32 s5, s5, s6
    dd 0xbf88ff83    ; 0ddc4: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd5010019, 0x00150280    ; 0ddc8: v_cndmask_b32_e64 v25, 0, 1, s5
    dd 0xbf8704b1    ; 0ddd0: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xd44d0005, 0x02023280    ; 0ddd4: v_cmp_ne_u32_e64 s5, 0, v25
    dd 0xbf068005    ; 0dddc: s_cmp_eq_u32 s5, 0
    dd 0xbe850805    ; 0dde0: s_ctz_i32_b32 s5, s5
    dd 0x98060507    ; 0dde4: s_cselect_b32 s6, s7, s5
    dd 0xbfa0f944    ; 0dde8: s_branch 63812
    dd 0xbf870091    ; 0ddec: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010017, 0x00162cff, 0x7fffffff    ; 0ddf0: v_cndmask_b32_e64 v23, 0x7fffffff, v22, s5
    dd 0x7e3002fa, 0xff016117    ; 0ddfc: v_mov_b32_dpp v24, v23 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0de04: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x222e3117    ; 0de08: v_min_i32_e32 v23, v23, v24
    dd 0x7e3002fa, 0xff016217    ; 0de0c: v_mov_b32_dpp v24, v23 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0de14: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x222e3117    ; 0de18: v_min_i32_e32 v23, v23, v24
    dd 0x7e3002fa, 0xff016417    ; 0de1c: v_mov_b32_dpp v24, v23 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0de24: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x222e3117    ; 0de28: v_min_i32_e32 v23, v23, v24
    dd 0x7e3002fa, 0xff016817    ; 0de2c: v_mov_b32_dpp v24, v23 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf8700d1    ; 0de34: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_4) | instid1(VALU_DEP_1)
    dd 0x222e3117    ; 0de38: v_min_i32_e32 v23, v23, v24
    dd 0xbf880f9f    ; 0de3c: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x1800170d    ; 0de40: ds_bpermute_b32 v24, v13, v23
    dd 0xbfc60000    ; 0de48: s_wait_dscnt 0x0
    dd 0x222e3117    ; 0de4c: v_min_i32_e32 v23, v23, v24
    dd 0xd44a0006, 0x02022f16    ; 0de50: v_cmp_eq_u32_e64 s6, v22, v23
    dd 0x8b050605    ; 0de58: s_and_b32 s5, s5, s6
    dd 0xbf88ff83    ; 0de5c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd5010017, 0x00150280    ; 0de60: v_cndmask_b32_e64 v23, 0, 1, s5
    dd 0xbf8704b1    ; 0de68: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xd44d0005, 0x02022e80    ; 0de6c: v_cmp_ne_u32_e64 s5, 0, v23
    dd 0xbf068005    ; 0de74: s_cmp_eq_u32 s5, 0
    dd 0xbe850805    ; 0de78: s_ctz_i32_b32 s5, s5
    dd 0x98060507    ; 0de7c: s_cselect_b32 s6, s7, s5
    dd 0xbfa0f962    ; 0de80: s_branch 63842
    dd 0xbf870091    ; 0de84: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010019, 0x001630ff, 0x7fffffff    ; 0de88: v_cndmask_b32_e64 v25, 0x7fffffff, v24, s5
    dd 0x7e3402fa, 0xff016119    ; 0de94: v_mov_b32_dpp v26, v25 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0de9c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x22323519    ; 0dea0: v_min_i32_e32 v25, v25, v26
    dd 0x7e3402fa, 0xff016219    ; 0dea4: v_mov_b32_dpp v26, v25 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0deac: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x22323519    ; 0deb0: v_min_i32_e32 v25, v25, v26
    dd 0x7e3402fa, 0xff016419    ; 0deb4: v_mov_b32_dpp v26, v25 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0debc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x22323519    ; 0dec0: v_min_i32_e32 v25, v25, v26
    dd 0x7e3402fa, 0xff016819    ; 0dec4: v_mov_b32_dpp v26, v25 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf8700d1    ; 0decc: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_4) | instid1(VALU_DEP_1)
    dd 0x22323519    ; 0ded0: v_min_i32_e32 v25, v25, v26
    dd 0xbf880f9f    ; 0ded4: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x1a00190d    ; 0ded8: ds_bpermute_b32 v26, v13, v25
    dd 0xbfc60000    ; 0dee0: s_wait_dscnt 0x0
    dd 0x22323519    ; 0dee4: v_min_i32_e32 v25, v25, v26
    dd 0xd44a0006, 0x02023318    ; 0dee8: v_cmp_eq_u32_e64 s6, v24, v25
    dd 0x8b050605    ; 0def0: s_and_b32 s5, s5, s6
    dd 0xbf88ff83    ; 0def4: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd5010019, 0x00150280    ; 0def8: v_cndmask_b32_e64 v25, 0, 1, s5
    dd 0xbf8704b1    ; 0df00: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xd44d0005, 0x02023280    ; 0df04: v_cmp_ne_u32_e64 s5, 0, v25
    dd 0xbf068005    ; 0df0c: s_cmp_eq_u32 s5, 0
    dd 0xbe850805    ; 0df10: s_ctz_i32_b32 s5, s5
    dd 0x98060507    ; 0df14: s_cselect_b32 s6, s7, s5
    dd 0xbfa0f9ac    ; 0df18: s_branch 63916
    dd 0xbf870091    ; 0df1c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010017, 0x00162cff, 0x7fffffff    ; 0df20: v_cndmask_b32_e64 v23, 0x7fffffff, v22, s5
    dd 0x7e3002fa, 0xff016117    ; 0df2c: v_mov_b32_dpp v24, v23 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0df34: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x222e3117    ; 0df38: v_min_i32_e32 v23, v23, v24
    dd 0x7e3002fa, 0xff016217    ; 0df3c: v_mov_b32_dpp v24, v23 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0df44: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x222e3117    ; 0df48: v_min_i32_e32 v23, v23, v24
    dd 0x7e3002fa, 0xff016417    ; 0df4c: v_mov_b32_dpp v24, v23 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0df54: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x222e3117    ; 0df58: v_min_i32_e32 v23, v23, v24
    dd 0x7e3002fa, 0xff016817    ; 0df5c: v_mov_b32_dpp v24, v23 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf8700d1    ; 0df64: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_4) | instid1(VALU_DEP_1)
    dd 0x222e3117    ; 0df68: v_min_i32_e32 v23, v23, v24
    dd 0xbf880f9f    ; 0df6c: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x1800170d    ; 0df70: ds_bpermute_b32 v24, v13, v23
    dd 0xbfc60000    ; 0df78: s_wait_dscnt 0x0
    dd 0x222e3117    ; 0df7c: v_min_i32_e32 v23, v23, v24
    dd 0xd44a0006, 0x02022f16    ; 0df80: v_cmp_eq_u32_e64 s6, v22, v23
    dd 0x8b050605    ; 0df88: s_and_b32 s5, s5, s6
    dd 0xbf88ff83    ; 0df8c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd5010017, 0x00150280    ; 0df90: v_cndmask_b32_e64 v23, 0, 1, s5
    dd 0xbf8704b1    ; 0df98: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xd44d0005, 0x02022e80    ; 0df9c: v_cmp_ne_u32_e64 s5, 0, v23
    dd 0xbf068005    ; 0dfa4: s_cmp_eq_u32 s5, 0
    dd 0xbe850805    ; 0dfa8: s_ctz_i32_b32 s5, s5
    dd 0x98060507    ; 0dfac: s_cselect_b32 s6, s7, s5
    dd 0xbfa0f9c9    ; 0dfb0: s_branch 63945
    dd 0xbf870091    ; 0dfb4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501000b, 0x001214ff, 0x7fffffff    ; 0dfb8: v_cndmask_b32_e64 v11, 0x7fffffff, v10, s4
    dd 0x7e2602fa, 0xff01610b    ; 0dfc4: v_mov_b32_dpp v19, v11 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0dfcc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2216270b    ; 0dfd0: v_min_i32_e32 v11, v11, v19
    dd 0x7e2602fa, 0xff01620b    ; 0dfd4: v_mov_b32_dpp v19, v11 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0dfdc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2216270b    ; 0dfe0: v_min_i32_e32 v11, v11, v19
    dd 0x7e2602fa, 0xff01640b    ; 0dfe4: v_mov_b32_dpp v19, v11 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0dfec: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2216270b    ; 0dff0: v_min_i32_e32 v11, v11, v19
    dd 0x7e2602fa, 0xff01680b    ; 0dff4: v_mov_b32_dpp v19, v11 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf8700d1    ; 0dffc: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_4) | instid1(VALU_DEP_1)
    dd 0x2216270b    ; 0e000: v_min_i32_e32 v11, v11, v19
    dd 0xbf880f9f    ; 0e004: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x13000b0d    ; 0e008: ds_bpermute_b32 v19, v13, v11
    dd 0xbfc60000    ; 0e010: s_wait_dscnt 0x0
    dd 0x2216270b    ; 0e014: v_min_i32_e32 v11, v11, v19
    dd 0xd44a0006, 0x0202170a    ; 0e018: v_cmp_eq_u32_e64 s6, v10, v11
    dd 0x8b040604    ; 0e020: s_and_b32 s4, s4, s6
    dd 0xbf88ff83    ; 0e024: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd501000b, 0x00110280    ; 0e028: v_cndmask_b32_e64 v11, 0, 1, s4
    dd 0xbf8704b1    ; 0e030: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xd44d0004, 0x02021680    ; 0e034: v_cmp_ne_u32_e64 s4, 0, v11
    dd 0xbf068004    ; 0e03c: s_cmp_eq_u32 s4, 0
    dd 0xbe840804    ; 0e040: s_ctz_i32_b32 s4, s4
    dd 0x98080407    ; 0e044: s_cselect_b32 s8, s7, s4
    dd 0xbfa0fa12    ; 0e048: s_branch 64018
    dd 0xbf870091    ; 0e04c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010007, 0x001e0cff, 0x7fffffff    ; 0e050: v_cndmask_b32_e64 v7, 0x7fffffff, v6, s7
    dd 0x7e1002fa, 0xff016107    ; 0e05c: v_mov_b32_dpp v8, v7 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0e064: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x220e1107    ; 0e068: v_min_i32_e32 v7, v7, v8
    dd 0x7e1002fa, 0xff016207    ; 0e06c: v_mov_b32_dpp v8, v7 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0e074: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x220e1107    ; 0e078: v_min_i32_e32 v7, v7, v8
    dd 0x7e1002fa, 0xff016407    ; 0e07c: v_mov_b32_dpp v8, v7 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0e084: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x220e1107    ; 0e088: v_min_i32_e32 v7, v7, v8
    dd 0x7e1002fa, 0xff016807    ; 0e08c: v_mov_b32_dpp v8, v7 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf8700d1    ; 0e094: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_4) | instid1(VALU_DEP_1)
    dd 0x220e1107    ; 0e098: v_min_i32_e32 v7, v7, v8
    dd 0xbf880f9f    ; 0e09c: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x0800070d    ; 0e0a0: ds_bpermute_b32 v8, v13, v7
    dd 0xbfc60000    ; 0e0a8: s_wait_dscnt 0x0
    dd 0x220e1107    ; 0e0ac: v_min_i32_e32 v7, v7, v8
    dd 0xd44a0002, 0x02020f06    ; 0e0b0: v_cmp_eq_u32_e64 s2, v6, v7
    dd 0x8b020207    ; 0e0b8: s_and_b32 s2, s7, s2
    dd 0xbf88ff83    ; 0e0bc: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd5010007, 0x00090280    ; 0e0c0: v_cndmask_b32_e64 v7, 0, 1, s2
    dd 0xbf8704b1    ; 0e0c8: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xd44d0002, 0x02020e80    ; 0e0cc: v_cmp_ne_u32_e64 s2, 0, v7
    dd 0xbf068002    ; 0e0d4: s_cmp_eq_u32 s2, 0
    dd 0xbe820802    ; 0e0d8: s_ctz_i32_b32 s2, s2
    dd 0x98150205    ; 0e0dc: s_cselect_b32 s21, s5, s2
    dd 0xbfa0fa15    ; 0e0e0: s_branch 64021
