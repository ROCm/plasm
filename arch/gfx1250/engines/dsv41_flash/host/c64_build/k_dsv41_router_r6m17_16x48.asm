; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT
; BF16 router, 16 x 48 tile, 17..96 rows.
; LDS 308240 B, kernarg 96 B, code 54188 B.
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
    dd 0xbfa21093    ; 00058: s_cbranch_scc1 4243
    dd 0xf4103100, 0xf8000058    ; 0005c: s_load_b64 s[68:69], s[0:1], 0x58 nv
    dd 0x8183a03d    ; 00064: s_sub_co_i32 s3, s61, 32
    dd 0xbf8704c9    ; 00068: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_3) | instid1(SALU_CYCLE_1)
    dd 0xbf08ff03, 0x00000160    ; 0006c: s_cmp_gt_u32 s3, 0x160
    dd 0x980380c1    ; 00074: s_cselect_b32 s3, -1, 0
    dd 0x8b049f3d    ; 00078: s_and_b32 s4, s61, 31
    dd 0x980480c1    ; 0007c: s_cselect_b32 s4, -1, 0
    dd 0x8c030403    ; 00080: s_or_b32 s3, s3, s4
    dd 0xbf870009    ; 00084: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b6a037e    ; 00088: s_and_b32 vcc_lo, exec_lo, s3
    dd 0xbfa41086    ; 0008c: s_cbranch_vccnz 4230
    dd 0x8103c73e    ; 00090: s_add_co_i32 s3, s62, -7
    dd 0xbf8704c9    ; 00094: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_3) | instid1(SALU_CYCLE_1)
    dd 0xbf0ac603    ; 00098: s_cmp_lt_u32 s3, -6
    dd 0x980380c1    ; 0009c: s_cselect_b32 s3, -1, 0
    dd 0xbf04813f    ; 000a0: s_cmp_lt_i32 s63, 1
    dd 0x980480c1    ; 000a4: s_cselect_b32 s4, -1, 0
    dd 0x8c030403    ; 000a8: s_or_b32 s3, s3, s4
    dd 0xbf870009    ; 000ac: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b037e03    ; 000b0: s_and_b32 s3, s3, exec_lo
    dd 0xbfa2107c    ; 000b4: s_cbranch_scc1 4220
    dd 0x8103a03d    ; 000b8: s_add_co_i32 s3, s61, 32
    dd 0x81048f3c    ; 000bc: s_add_co_i32 s4, s60, 15
    dd 0x8b058f72    ; 000c0: s_and_b32 s5, ttmp6, 15
    dd 0x9306ff72, 0x0004000c    ; 000c4: s_bfe_u32 s6, ttmp6, 0x4000c
    dd 0xbea70080    ; 000cc: s_mov_b32 s39, 0
    dd 0x8b03ff03, 0x0000ffff    ; 000d0: s_and_b32 s3, s3, 0xffff
    dd 0x85218404    ; 000d8: s_lshr_b32 s33, s4, 4
    dd 0x81068106    ; 000dc: s_add_co_i32 s6, s6, 1
    dd 0x9603ff03, 0x0000aaab    ; 000e0: s_mul_i32 s3, s3, 0xaaab
    dd 0x96040675    ; 000e8: s_mul_i32 s4, ttmp9, s6
    dd 0x85439503    ; 000ec: s_lshr_b32 s67, s3, 21
    dd 0x81050405    ; 000f0: s_add_co_i32 s5, s5, s4
    dd 0xbf068002    ; 000f4: s_cmp_eq_u32 s2, 0
    dd 0x96044321    ; 000f8: s_mul_i32 s4, s33, s67
    dd 0x98050575    ; 000fc: s_cselect_b32 s5, ttmp9, s5
    dd 0xbf870009    ; 00100: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbf030405    ; 00104: s_cmp_ge_i32 s5, s4
    dd 0xbfa23189    ; 00108: s_cbranch_scc1 12681
    dd 0x86069f05    ; 0010c: s_ashr_i32 s6, s5, 31
    dd 0xbea61505    ; 00110: s_abs_i32 s38, s5
    dd 0xbe826543    ; 00114: s_cvt_f32_u32 s2, s67
    dd 0x81874380    ; 00118: s_sub_co_i32 s7, 0, s67
    dd 0xbe830027    ; 0011c: s_mov_b32 s3, s39
    dd 0xbf870299    ; 00120: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(TRANS32_DEP_1)
    dd 0xd6840002, 0x02010002    ; 00124: v_s_rcp_f32 s2, s2
    dd 0xa202ff02, 0x4f7ffffe    ; 0012c: s_mul_f32 s2, s2, 0x4f7ffffe
    dd 0xbf87059b    ; 00134: s_delay_alu instid0(SALU_CYCLE_3) | instskip(NEXT) | instid1(SALU_CYCLE_3)
    dd 0xbe826702    ; 00138: s_cvt_u32_f32 s2, s2
    dd 0x96070207    ; 0013c: s_mul_i32 s7, s7, s2
    dd 0xbf870499    ; 00140: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x96870702    ; 00144: s_mul_hi_u32 s7, s2, s7
    dd 0x81020702    ; 00148: s_add_co_i32 s2, s2, s7
    dd 0xbf0aff3c, 0x00000201    ; 0014c: s_cmp_lt_u32 s60, 0x201
    dd 0xaa820226    ; 00154: s_mul_u64 s[2:3], s[38:39], s[2:3]
    dd 0x980280c1    ; 00158: s_cselect_b32 s2, -1, 0
    dd 0xbf0aff04, 0x00000101    ; 0015c: s_cmp_lt_u32 s4, 0x101
    dd 0x980480c1    ; 00164: s_cselect_b32 s4, -1, 0
    dd 0xbf8704d9    ; 00168: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_4) | instid1(SALU_CYCLE_1)
    dd 0x8b460402    ; 0016c: s_and_b32 s70, s2, s4
    dd 0xbf06ff3d, 0x00000180    ; 00170: s_cmp_eq_u32 s61, 0x180
    dd 0x984a80c1    ; 00178: s_cselect_b32 s74, -1, 0
    dd 0xbf07ff3d, 0x00000180    ; 0017c: s_cmp_lg_u32 s61, 0x180
    dd 0x984780c1    ; 00184: s_cselect_b32 s71, -1, 0
    dd 0x8b6a477e    ; 00188: s_and_b32 vcc_lo, exec_lo, s71
    dd 0xbfa40009    ; 0018c: s_cbranch_vccnz 9
    dd 0xbf06863e    ; 00190: s_cmp_eq_u32 s62, 6
    dd 0x980280c1    ; 00194: s_cselect_b32 s2, -1, 0
    dd 0x8184913c    ; 00198: s_sub_co_i32 s4, s60, 17
    dd 0x8b024602    ; 0019c: s_and_b32 s2, s2, s70
    dd 0xbf0aff04, 0x00000170    ; 001a0: s_cmp_lt_u32 s4, 0x170
    dd 0x980480c1    ; 001a8: s_cselect_b32 s4, -1, 0
    dd 0xbf870009    ; 001ac: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b270402    ; 001b0: s_and_b32 s39, s2, s4
    dd 0xf4108b00, 0xf8000000    ; 001b4: s_load_b512 s[44:59], s[0:1], 0x0 nv
    dd 0xbfc50000    ; 001bc: s_wait_xcnt 0x0
    dd 0x96004303    ; 001c0: s_mul_i32 s0, s3, s67
    dd 0xbe900081    ; 001c4: s_mov_b32 s16, 1
    dd 0x81018103    ; 001c8: s_add_co_i32 s1, s3, 1
    dd 0xbe8400b0    ; 001cc: s_mov_b32 s4, 48
    dd 0x81800026    ; 001d0: s_sub_co_i32 s0, s38, s0
    dd 0x3664008f    ; 001d4: v_and_b32_e32 v50, 15, v0
    dd 0x81824300    ; 001d8: s_sub_co_i32 s2, s0, s67
    dd 0xbf094300    ; 001dc: s_cmp_ge_u32 s0, s67
    dd 0x7e043a80    ; 001e0: v_mov_b64_e32 v[2:3], 0
    dd 0x98010301    ; 001e4: s_cselect_b32 s1, s1, s3
    dd 0x98000002    ; 001e8: s_cselect_b32 s0, s2, s0
    dd 0x81028101    ; 001ec: s_add_co_i32 s2, s1, 1
    dd 0xbf094300    ; 001f0: s_cmp_ge_u32 s0, s67
    dd 0x98000102    ; 001f4: s_cselect_b32 s0, s2, s1
    dd 0xbf870499    ; 001f8: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8d000600    ; 001fc: s_xor_b32 s0, s0, s6
    dd 0x81c20600    ; 00200: s_sub_co_i32 s66, s0, s6
    dd 0xbf870499    ; 00204: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x96004342    ; 00208: s_mul_i32 s0, s66, s67
    dd 0x81c90005    ; 0020c: s_sub_co_i32 s73, s5, s0
    dd 0x8b007e27    ; 00210: s_and_b32 s0, s39, exec_lo
    dd 0x9624b049    ; 00214: s_mul_i32 s36, s73, 48
    dd 0xbfa10004    ; 00218: s_cbranch_scc0 4
    dd 0xd60b0002, 0x00910732    ; 0021c: v_mad_u32_u24 v2, v50, 3, s36
    dd 0xbf870001    ; 00224: s_delay_alu instid0(VALU_DEP_1)
    dd 0x3406049f    ; 00228: v_ashrrev_i32_e32 v3, 31, v2
    dd 0xbfc70000    ; 0022c: s_wait_kmcnt 0x0
    dd 0xbf870001    ; 00230: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd6520002, 0x00c10502    ; 00234: v_lshl_add_u64 v[2:3], v[2:3], 2, s[48:49]
    dd 0x84228442    ; 0023c: s_lshl_b32 s34, s66, 4
    dd 0xbe8c0090    ; 00240: s_mov_b32 s12, 16
    dd 0xbea90080    ; 00244: s_mov_b32 s41, 0
    dd 0x8180243d    ; 00248: s_sub_co_i32 s0, s61, s36
    dd 0xbf880f9f    ; 0024c: s_wait_alu depctr_va_vdst(0)
    dd 0xee05807c, 0x00000008, 0x00000002    ; 00250: global_load_b96 v[8:10], v[2:3], off
    dd 0x86259f24    ; 0025c: s_ashr_i32 s37, s36, 31
    dd 0xbe8e00ff, 0x00010000    ; 00260: s_mov_b32 s14, 0x10000
    dd 0xb00d2800    ; 00268: s_movk_i32 s13, 0x2800
    dd 0xbe8900ff, 0x01000000    ; 0026c: s_mov_b32 s9, 0x1000000
    dd 0xbe8800ff, 0x07500000    ; 00274: s_mov_b32 s8, 0x7500000
    dd 0x8182223c    ; 0027c: s_sub_co_i32 s2, s60, s34
    dd 0x8903b000    ; 00280: s_min_i32 s3, s0, 48
    dd 0x86239f22    ; 00284: s_ashr_i32 s35, s34, 31
    dd 0xaa80ff24, 0x00002800    ; 00288: s_mul_u64 s[0:1], s[36:37], 0x2800
    dd 0x89489002    ; 00290: s_min_i32 s72, s2, 16
    dd 0xaa86ff22, 0x00002800    ; 00294: s_mul_u64 s[6:7], s[34:35], 0x2800
    dd 0x84029003    ; 0029c: s_lshl_b32 s2, s3, 16
    dd 0x840a9048    ; 002a0: s_lshl_b32 s10, s72, 16
    dd 0xa992002e    ; 002a4: s_add_nc_u64 s[18:19], s[46:47], s[0:1]
    dd 0xbe940010    ; 002a8: s_mov_b32 s20, s16
    dd 0xa996062c    ; 002ac: s_add_nc_u64 s[22:23], s[44:45], s[6:7]
    dd 0xbe980010    ; 002b0: s_mov_b32 s24, s16
    dd 0xbe9c0010    ; 002b4: s_mov_b32 s28, s16
    dd 0xbe8b0009    ; 002b8: s_mov_b32 s11, s9
    dd 0xbe8f0029    ; 002bc: s_mov_b32 s15, s41
    dd 0xbe800008    ; 002c0: s_mov_b32 s0, s8
    dd 0xbe810009    ; 002c4: s_mov_b32 s1, s9
    dd 0xbe830009    ; 002c8: s_mov_b32 s3, s9
    dd 0xbe85000d    ; 002cc: s_mov_b32 s5, s13
    dd 0xbe86000e    ; 002d0: s_mov_b32 s6, s14
    dd 0xbe870029    ; 002d4: s_mov_b32 s7, s41
    dd 0x7e220500    ; 002d8: v_readfirstlane_b32 s17, v0
    dd 0x36020090    ; 002dc: v_and_b32_e32 v1, 16, v0
    dd 0xbfc50000    ; 002e0: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 002e4: s_wait_alu depctr_vm_vsrc(0)
    dd 0x160464ff, 0x00000110    ; 002e8: v_mul_u32_u24_e32 v2, 0x110, v50
    dd 0x85288511    ; 002f0: s_lshr_b32 s40, s17, 5
    dd 0x30020281    ; 002f4: v_lshlrev_b32_e32 v1, 1, v1
    dd 0x9625ff28, 0x00002200    ; 002f8: s_mul_i32 s37, s40, 0x2200
    dd 0x961dff28, 0x00006600    ; 00300: s_mul_i32 s29, s40, 0x6600
    dd 0xaa9aff28, 0x00000500    ; 00308: s_mul_u64 s[26:27], s[40:41], 0x500
    dd 0x8111ff25, 0x00007400    ; 00310: s_add_co_i32 s17, s37, 0x7400
    dd 0x8115ff1d, 0x00018400    ; 00318: s_add_co_i32 s21, s29, 0x18400
    dd 0x8119ff25, 0x00008500    ; 00320: s_add_co_i32 s25, s37, 0x8500
    dd 0x811dff1d, 0x0001b700    ; 00328: s_add_co_i32 s29, s29, 0x1b700
    dd 0xa9ac1a16    ; 00330: s_add_nc_u64 s[44:45], s[22:23], s[26:27]
    dd 0xa9aa1a12    ; 00334: s_add_nc_u64 s[42:43], s[18:19], s[26:27]
    dd 0x8b13ff2d, 0x01ffffff    ; 00338: s_and_b32 s19, s45, 0x1ffffff
    dd 0x8b17ff2b, 0x01ffffff    ; 00340: s_and_b32 s23, s43, 0x1ffffff
    dd 0xa99aff2c, 0x00000100    ; 00348: s_add_nc_u64 s[26:27], s[44:45], 0x100
    dd 0xa99eff2a, 0x00000100    ; 00350: s_add_nc_u64 s[30:31], s[42:43], 0x100
    dd 0xbe92002c    ; 00358: s_mov_b32 s18, s44
    dd 0xbe93129f    ; 0035c: s_bitset1_b32 s19, 31
    dd 0xbe96002a    ; 00360: s_mov_b32 s22, s42
    dd 0xd0710001, 0x7c000000, 0x7c7c0810    ; 00364: tensor_load_to_lds s[16:19], s[8:15]
    dd 0x7e000000    ; 00370: v_nop
    dd 0xbe97129f    ; 00374: s_bitset1_b32 s23, 31
    dd 0x8b12ff1b, 0x01ffffff    ; 00378: s_and_b32 s18, s27, 0x1ffffff
    dd 0xbfcb000a    ; 00380: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c100000, 0x7c7c0014    ; 00384: tensor_load_to_lds s[20:23], s[0:7] th:TH_LOAD_NT
    dd 0x7e000000    ; 00390: v_nop
    dd 0x8b13ff1f, 0x01ffffff    ; 00394: s_and_b32 s19, s31, 0x1ffffff
    dd 0xd6550003, 0x04060425    ; 0039c: v_add3_u32 v3, s37, v2, v1
    dd 0x8c1bff12, 0x80000000    ; 003a4: s_or_b32 s27, s18, 0x80000000
    dd 0xd6550001, 0x04060415    ; 003ac: v_add3_u32 v1, s21, v2, v1
    dd 0xbfcb000a    ; 003b4: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x7c7c0818    ; 003b8: tensor_load_to_lds s[24:27], s[8:15]
    dd 0x7e000000    ; 003c4: v_nop
    dd 0x8c1fff13, 0x80000000    ; 003c8: s_or_b32 s31, s19, 0x80000000
    dd 0xbfcb000a    ; 003d0: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c100000, 0x7c7c001c    ; 003d4: tensor_load_to_lds s[28:31], s[0:7] th:TH_LOAD_NT
    dd 0x7e000000    ; 003e0: v_nop
    dd 0xbfcb0002    ; 003e4: s_wait_tensorcnt 0x2
    dd 0xbf880f9f    ; 003e8: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc0010, 0x10000001    ; 003ec: ds_load_b128 v[16:19], v1 offset:16
    dd 0xdbfc7400, 0x14000003    ; 003f4: ds_load_b128 v[20:23], v3 offset:29696
    dd 0xdbfc7410, 0x18000003    ; 003fc: ds_load_b128 v[24:27], v3 offset:29712
    dd 0xdbfc0000, 0x0c000001    ; 00404: ds_load_b128 v[12:15], v1
    dd 0xdbfc1100, 0x1c000001    ; 0040c: ds_load_b128 v[28:31], v1 offset:4352
    dd 0xdbfc1110, 0x20000001    ; 00414: ds_load_b128 v[32:35], v1 offset:4368
    dd 0xdbfc2200, 0x24000001    ; 0041c: ds_load_b128 v[36:39], v1 offset:8704
    dd 0xdbfc2210, 0x28000001    ; 00424: ds_load_b128 v[40:43], v1 offset:8720
    dd 0xdbfc0040, 0x34000001    ; 0042c: ds_load_b128 v[52:55], v1 offset:64
    dd 0xdbfc0050, 0x38000001    ; 00434: ds_load_b128 v[56:59], v1 offset:80
    dd 0xdbfc7440, 0x3c000003    ; 0043c: ds_load_b128 v[60:63], v3 offset:29760
    dd 0xdbfc7450, 0x40000003    ; 00444: ds_load_b128 v[64:67], v3 offset:29776
    dd 0xdbfc1150, 0x48000001    ; 0044c: ds_load_b128 v[72:75], v1 offset:4432
    dd 0xdbfc1140, 0x44000001    ; 00454: ds_load_b128 v[68:71], v1 offset:4416
    dd 0xdbfc2250, 0x50000001    ; 0045c: ds_load_b128 v[80:83], v1 offset:8784
    dd 0xdbfc2240, 0x4c000001    ; 00464: ds_load_b128 v[76:79], v1 offset:8768
    dd 0xdbfc7490, 0x58000003    ; 0046c: ds_load_b128 v[88:91], v3 offset:29840
    dd 0xdbfc7480, 0x54000003    ; 00474: ds_load_b128 v[84:87], v3 offset:29824
    dd 0xdbfc0090, 0x60000001    ; 0047c: ds_load_b128 v[96:99], v1 offset:144
    dd 0xbfc6000f    ; 00484: s_wait_dscnt 0xf
    dd 0xcc620064, 0x1a02290c    ; 00488: v_wmma_f32_16x16x32_bf16 v[100:107], v[12:19], v[20:27], 0
    dd 0xdbfc0080, 0x5c000001    ; 00490: ds_load_b128 v[92:95], v1 offset:128
    dd 0xbf880f9f    ; 00498: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc1190, 0x10000001    ; 0049c: ds_load_b128 v[16:19], v1 offset:4496
    dd 0xdbfc1180, 0x0c000001    ; 004a4: ds_load_b128 v[12:15], v1 offset:4480
    dd 0xdbfc2290, 0x70000001    ; 004ac: ds_load_b128 v[112:115], v1 offset:8848
    dd 0xdbfc2280, 0x6c000001    ; 004b4: ds_load_b128 v[108:111], v1 offset:8832
    dd 0xdbfc74d0, 0x78000003    ; 004bc: ds_load_b128 v[120:123], v3 offset:29904
    dd 0xdbfc74c0, 0x74000003    ; 004c4: ds_load_b128 v[116:119], v3 offset:29888
    dd 0xbfc60014    ; 004cc: s_wait_dscnt 0x14
    dd 0xcc62007c, 0x1a02291c    ; 004d0: v_wmma_f32_16x16x32_bf16 v[124:131], v[28:35], v[20:27], 0
    dd 0xdbfc00d0, 0x88000001    ; 004d8: ds_load_b128 v[136:139], v1 offset:208
    dd 0xdbfc00c0, 0x84000001    ; 004e0: ds_load_b128 v[132:135], v1 offset:192
    dd 0xbf880f9f    ; 004e8: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc11d0, 0x20000001    ; 004ec: ds_load_b128 v[32:35], v1 offset:4560
    dd 0xdbfc11c0, 0x1c000001    ; 004f4: ds_load_b128 v[28:31], v1 offset:4544
    dd 0xdbfc22d0, 0x90000001    ; 004fc: ds_load_b128 v[144:147], v1 offset:8912
    dd 0xdbfc22c0, 0x8c000001    ; 00504: ds_load_b128 v[140:143], v1 offset:8896
    dd 0xbfc60018    ; 0050c: s_wait_dscnt 0x18
    dd 0xcc620094, 0x1a022924    ; 00510: v_wmma_f32_16x16x32_bf16 v[148:155], v[36:43], v[20:27], 0
    dd 0xbfc60014    ; 00518: s_wait_dscnt 0x14
    dd 0xcc620064, 0x1d927934    ; 0051c: v_wmma_f32_16x16x32_bf16 v[100:107], v[52:59], v[60:67], v[100:107]
    dd 0xbfc60012    ; 00524: s_wait_dscnt 0x12
    dd 0xcc62007c, 0x1df27944    ; 00528: v_wmma_f32_16x16x32_bf16 v[124:131], v[68:75], v[60:67], v[124:131]
    dd 0xbfc60010    ; 00530: s_wait_dscnt 0x10
    dd 0xbf8703a7    ; 00534: s_delay_alu instid0(TRANS32_DEP_3) | instskip(SKIP_1) | instid1(TRANS32_DEP_3)
    dd 0xcc620094, 0x1e52794c    ; 00538: v_wmma_f32_16x16x32_bf16 v[148:155], v[76:83], v[60:67], v[148:155]
    dd 0xbfc6000c    ; 00540: s_wait_dscnt 0xc
    dd 0xcc620064, 0x1d92a95c    ; 00544: v_wmma_f32_16x16x32_bf16 v[100:107], v[92:99], v[84:91], v[100:107]
    dd 0xbfc6000a    ; 0054c: s_wait_dscnt 0xa
    dd 0xbf8703a7    ; 00550: s_delay_alu instid0(TRANS32_DEP_3) | instskip(SKIP_1) | instid1(TRANS32_DEP_3)
    dd 0xcc62007c, 0x1df2a90c    ; 00554: v_wmma_f32_16x16x32_bf16 v[124:131], v[12:19], v[84:91], v[124:131]
    dd 0xbfc60008    ; 0055c: s_wait_dscnt 0x8
    dd 0xcc620094, 0x1e52a96c    ; 00560: v_wmma_f32_16x16x32_bf16 v[148:155], v[108:115], v[84:91], v[148:155]
    dd 0xbfc60004    ; 00568: s_wait_dscnt 0x4
    dd 0xbf8703a7    ; 0056c: s_delay_alu instid0(TRANS32_DEP_3) | instskip(SKIP_1) | instid1(TRANS32_DEP_3)
    dd 0xcc620064, 0x1d92e984    ; 00570: v_wmma_f32_16x16x32_bf16 v[100:107], v[132:139], v[116:123], v[100:107]
    dd 0xbfc60002    ; 00578: s_wait_dscnt 0x2
    dd 0xcc62007c, 0x1df2e91c    ; 0057c: v_wmma_f32_16x16x32_bf16 v[124:131], v[28:35], v[116:123], v[124:131]
    dd 0xbfc60000    ; 00584: s_wait_dscnt 0x0
    dd 0xbf870007    ; 00588: s_delay_alu instid0(TRANS32_DEP_3)
    dd 0xcc620094, 0x1e52e98c    ; 0058c: v_wmma_f32_16x16x32_bf16 v[148:155], v[140:147], v[116:123], v[148:155]
    dd 0xbfc60000    ; 00594: s_wait_dscnt 0x0
    dd 0xa992ff2c, 0x00000200    ; 00598: s_add_nc_u64 s[18:19], s[44:45], 0x200
    dd 0xa996ff2a, 0x00000200    ; 005a0: s_add_nc_u64 s[22:23], s[42:43], 0x200
    dd 0x8b13ff13, 0x01ffffff    ; 005a8: s_and_b32 s19, s19, 0x1ffffff
    dd 0x8b17ff17, 0x01ffffff    ; 005b0: s_and_b32 s23, s23, 0x1ffffff
    dd 0xbe93129f    ; 005b8: s_bitset1_b32 s19, 31
    dd 0xbe97129f    ; 005bc: s_bitset1_b32 s23, 31
    dd 0xd0710001, 0x7c000000, 0x7c7c0810    ; 005c0: tensor_load_to_lds s[16:19], s[8:15]
    dd 0x7e000000    ; 005cc: v_nop
    dd 0xbfcb000a    ; 005d0: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c100000, 0x7c7c0014    ; 005d4: tensor_load_to_lds s[20:23], s[0:7] th:TH_LOAD_NT
    dd 0x7e000000    ; 005e0: v_nop
    dd 0xbfcb0002    ; 005e4: s_wait_tensorcnt 0x2
    dd 0xbf884f9f    ; 005e8: s_wait_alu depctr_va_vdst(4)
    dd 0xdbfc3310, 0x10000001    ; 005ec: ds_load_b128 v[16:19], v1 offset:13072
    dd 0xdbfc8500, 0x14000003    ; 005f4: ds_load_b128 v[20:23], v3 offset:34048
    dd 0xdbfc8510, 0x18000003    ; 005fc: ds_load_b128 v[24:27], v3 offset:34064
    dd 0xdbfc3300, 0x0c000001    ; 00604: ds_load_b128 v[12:15], v1 offset:13056
    dd 0xbf881f9f    ; 0060c: s_wait_alu depctr_va_vdst(1)
    dd 0xdbfc4400, 0x1c000001    ; 00610: ds_load_b128 v[28:31], v1 offset:17408
    dd 0xdbfc4410, 0x20000001    ; 00618: ds_load_b128 v[32:35], v1 offset:17424
    dd 0xdbfc5500, 0x24000001    ; 00620: ds_load_b128 v[36:39], v1 offset:21760
    dd 0xdbfc5510, 0x28000001    ; 00628: ds_load_b128 v[40:43], v1 offset:21776
    dd 0xdbfc3340, 0x34000001    ; 00630: ds_load_b128 v[52:55], v1 offset:13120
    dd 0xdbfc3350, 0x38000001    ; 00638: ds_load_b128 v[56:59], v1 offset:13136
    dd 0xdbfc8540, 0x3c000003    ; 00640: ds_load_b128 v[60:63], v3 offset:34112
    dd 0xdbfc8550, 0x40000003    ; 00648: ds_load_b128 v[64:67], v3 offset:34128
    dd 0xdbfc4450, 0x48000001    ; 00650: ds_load_b128 v[72:75], v1 offset:17488
    dd 0xdbfc4440, 0x44000001    ; 00658: ds_load_b128 v[68:71], v1 offset:17472
    dd 0xdbfc5550, 0x50000001    ; 00660: ds_load_b128 v[80:83], v1 offset:21840
    dd 0xdbfc5540, 0x4c000001    ; 00668: ds_load_b128 v[76:79], v1 offset:21824
    dd 0xdbfc8590, 0x58000003    ; 00670: ds_load_b128 v[88:91], v3 offset:34192
    dd 0xdbfc8580, 0x54000003    ; 00678: ds_load_b128 v[84:87], v3 offset:34176
    dd 0xdbfc3390, 0x60000001    ; 00680: ds_load_b128 v[96:99], v1 offset:13200
    dd 0xbfc6000f    ; 00688: s_wait_dscnt 0xf
    dd 0xcc620064, 0x1d92290c    ; 0068c: v_wmma_f32_16x16x32_bf16 v[100:107], v[12:19], v[20:27], v[100:107]
    dd 0xdbfc3380, 0x5c000001    ; 00694: ds_load_b128 v[92:95], v1 offset:13184
    dd 0xbf880f9f    ; 0069c: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc4490, 0x10000001    ; 006a0: ds_load_b128 v[16:19], v1 offset:17552
    dd 0xdbfc4480, 0x0c000001    ; 006a8: ds_load_b128 v[12:15], v1 offset:17536
    dd 0xdbfc5590, 0x70000001    ; 006b0: ds_load_b128 v[112:115], v1 offset:21904
    dd 0xdbfc5580, 0x6c000001    ; 006b8: ds_load_b128 v[108:111], v1 offset:21888
    dd 0xdbfc85d0, 0x78000003    ; 006c0: ds_load_b128 v[120:123], v3 offset:34256
    dd 0xdbfc85c0, 0x74000003    ; 006c8: ds_load_b128 v[116:119], v3 offset:34240
    dd 0xbfc60014    ; 006d0: s_wait_dscnt 0x14
    dd 0xcc62007c, 0x1df2291c    ; 006d4: v_wmma_f32_16x16x32_bf16 v[124:131], v[28:35], v[20:27], v[124:131]
    dd 0xbf880f9f    ; 006dc: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc33d0, 0x20000001    ; 006e0: ds_load_b128 v[32:35], v1 offset:13264
    dd 0xdbfc33c0, 0x1c000001    ; 006e8: ds_load_b128 v[28:31], v1 offset:13248
    dd 0xdbfc44d0, 0x88000001    ; 006f0: ds_load_b128 v[136:139], v1 offset:17616
    dd 0xdbfc44c0, 0x84000001    ; 006f8: ds_load_b128 v[132:135], v1 offset:17600
    dd 0xdbfc55d0, 0x90000001    ; 00700: ds_load_b128 v[144:147], v1 offset:21968
    dd 0xdbfc55c0, 0x8c000001    ; 00708: ds_load_b128 v[140:143], v1 offset:21952
    dd 0xbfc60018    ; 00710: s_wait_dscnt 0x18
    dd 0xcc620094, 0x1e522924    ; 00714: v_wmma_f32_16x16x32_bf16 v[148:155], v[36:43], v[20:27], v[148:155]
    dd 0xbfc60014    ; 0071c: s_wait_dscnt 0x14
    dd 0xcc620064, 0x1d927934    ; 00720: v_wmma_f32_16x16x32_bf16 v[100:107], v[52:59], v[60:67], v[100:107]
    dd 0xbfc60012    ; 00728: s_wait_dscnt 0x12
    dd 0xcc62007c, 0x1df27944    ; 0072c: v_wmma_f32_16x16x32_bf16 v[124:131], v[68:75], v[60:67], v[124:131]
    dd 0xbfc60010    ; 00734: s_wait_dscnt 0x10
    dd 0xbf8703a7    ; 00738: s_delay_alu instid0(TRANS32_DEP_3) | instskip(SKIP_1) | instid1(TRANS32_DEP_3)
    dd 0xcc620094, 0x1e52794c    ; 0073c: v_wmma_f32_16x16x32_bf16 v[148:155], v[76:83], v[60:67], v[148:155]
    dd 0xbfc6000c    ; 00744: s_wait_dscnt 0xc
    dd 0xcc620064, 0x1d92a95c    ; 00748: v_wmma_f32_16x16x32_bf16 v[100:107], v[92:99], v[84:91], v[100:107]
    dd 0xbfc6000a    ; 00750: s_wait_dscnt 0xa
    dd 0xbf8703a7    ; 00754: s_delay_alu instid0(TRANS32_DEP_3) | instskip(SKIP_1) | instid1(TRANS32_DEP_3)
    dd 0xcc62007c, 0x1df2a90c    ; 00758: v_wmma_f32_16x16x32_bf16 v[124:131], v[12:19], v[84:91], v[124:131]
    dd 0xbfc60008    ; 00760: s_wait_dscnt 0x8
    dd 0xcc620094, 0x1e52a96c    ; 00764: v_wmma_f32_16x16x32_bf16 v[148:155], v[108:115], v[84:91], v[148:155]
    dd 0xbfc60004    ; 0076c: s_wait_dscnt 0x4
    dd 0xbf8703a7    ; 00770: s_delay_alu instid0(TRANS32_DEP_3) | instskip(SKIP_1) | instid1(TRANS32_DEP_3)
    dd 0xcc620064, 0x1d92e91c    ; 00774: v_wmma_f32_16x16x32_bf16 v[100:107], v[28:35], v[116:123], v[100:107]
    dd 0xbfc60002    ; 0077c: s_wait_dscnt 0x2
    dd 0xcc62007c, 0x1df2e984    ; 00780: v_wmma_f32_16x16x32_bf16 v[124:131], v[132:139], v[116:123], v[124:131]
    dd 0xbfc60000    ; 00788: s_wait_dscnt 0x0
    dd 0xbf870007    ; 0078c: s_delay_alu instid0(TRANS32_DEP_3)
    dd 0xcc620094, 0x1e52e98c    ; 00790: v_wmma_f32_16x16x32_bf16 v[148:155], v[140:147], v[116:123], v[148:155]
    dd 0xbfc60000    ; 00798: s_wait_dscnt 0x0
    dd 0xa99aff2c, 0x00000300    ; 0079c: s_add_nc_u64 s[26:27], s[44:45], 0x300
    dd 0xa99eff2a, 0x00000300    ; 007a4: s_add_nc_u64 s[30:31], s[42:43], 0x300
    dd 0x8b12ff1b, 0x01ffffff    ; 007ac: s_and_b32 s18, s27, 0x1ffffff
    dd 0x8b13ff1f, 0x01ffffff    ; 007b4: s_and_b32 s19, s31, 0x1ffffff
    dd 0x8c1bff12, 0x80000000    ; 007bc: s_or_b32 s27, s18, 0x80000000
    dd 0x8c1fff13, 0x80000000    ; 007c4: s_or_b32 s31, s19, 0x80000000
    dd 0xd0710001, 0x7c000000, 0x7c7c0818    ; 007cc: tensor_load_to_lds s[24:27], s[8:15]
    dd 0x7e000000    ; 007d8: v_nop
    dd 0xbfcb000a    ; 007dc: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c100000, 0x7c7c001c    ; 007e0: tensor_load_to_lds s[28:31], s[0:7] th:TH_LOAD_NT
    dd 0x7e000000    ; 007ec: v_nop
    dd 0xbfcb0002    ; 007f0: s_wait_tensorcnt 0x2
    dd 0xbf884f9f    ; 007f4: s_wait_alu depctr_va_vdst(4)
    dd 0xdbfc0010, 0x10000001    ; 007f8: ds_load_b128 v[16:19], v1 offset:16
    dd 0xdbfc7400, 0x14000003    ; 00800: ds_load_b128 v[20:23], v3 offset:29696
    dd 0xdbfc7410, 0x18000003    ; 00808: ds_load_b128 v[24:27], v3 offset:29712
    dd 0xdbfc0000, 0x0c000001    ; 00810: ds_load_b128 v[12:15], v1
    dd 0xbf882f9f    ; 00818: s_wait_alu depctr_va_vdst(2)
    dd 0xdbfc1100, 0x1c000001    ; 0081c: ds_load_b128 v[28:31], v1 offset:4352
    dd 0xdbfc1110, 0x20000001    ; 00824: ds_load_b128 v[32:35], v1 offset:4368
    dd 0xdbfc2200, 0x24000001    ; 0082c: ds_load_b128 v[36:39], v1 offset:8704
    dd 0xdbfc2210, 0x28000001    ; 00834: ds_load_b128 v[40:43], v1 offset:8720
    dd 0xdbfc0040, 0x34000001    ; 0083c: ds_load_b128 v[52:55], v1 offset:64
    dd 0xdbfc0050, 0x38000001    ; 00844: ds_load_b128 v[56:59], v1 offset:80
    dd 0xdbfc7440, 0x3c000003    ; 0084c: ds_load_b128 v[60:63], v3 offset:29760
    dd 0xdbfc7450, 0x40000003    ; 00854: ds_load_b128 v[64:67], v3 offset:29776
    dd 0xdbfc1150, 0x48000001    ; 0085c: ds_load_b128 v[72:75], v1 offset:4432
    dd 0xdbfc1140, 0x44000001    ; 00864: ds_load_b128 v[68:71], v1 offset:4416
    dd 0xdbfc2250, 0x50000001    ; 0086c: ds_load_b128 v[80:83], v1 offset:8784
    dd 0xdbfc2240, 0x4c000001    ; 00874: ds_load_b128 v[76:79], v1 offset:8768
    dd 0xdbfc7490, 0x58000003    ; 0087c: ds_load_b128 v[88:91], v3 offset:29840
    dd 0xdbfc7480, 0x54000003    ; 00884: ds_load_b128 v[84:87], v3 offset:29824
    dd 0xdbfc0090, 0x60000001    ; 0088c: ds_load_b128 v[96:99], v1 offset:144
    dd 0xbfc6000f    ; 00894: s_wait_dscnt 0xf
    dd 0xcc620064, 0x1d92290c    ; 00898: v_wmma_f32_16x16x32_bf16 v[100:107], v[12:19], v[20:27], v[100:107]
    dd 0xdbfc0080, 0x5c000001    ; 008a0: ds_load_b128 v[92:95], v1 offset:128
    dd 0xbf880f9f    ; 008a8: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc1190, 0x10000001    ; 008ac: ds_load_b128 v[16:19], v1 offset:4496
    dd 0xdbfc1180, 0x0c000001    ; 008b4: ds_load_b128 v[12:15], v1 offset:4480
    dd 0xdbfc2290, 0x70000001    ; 008bc: ds_load_b128 v[112:115], v1 offset:8848
    dd 0xdbfc2280, 0x6c000001    ; 008c4: ds_load_b128 v[108:111], v1 offset:8832
    dd 0xdbfc74d0, 0x78000003    ; 008cc: ds_load_b128 v[120:123], v3 offset:29904
    dd 0xdbfc74c0, 0x74000003    ; 008d4: ds_load_b128 v[116:119], v3 offset:29888
    dd 0xbfc60014    ; 008dc: s_wait_dscnt 0x14
    dd 0xcc62007c, 0x1df2291c    ; 008e0: v_wmma_f32_16x16x32_bf16 v[124:131], v[28:35], v[20:27], v[124:131]
    dd 0xbf880f9f    ; 008e8: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc00d0, 0x20000001    ; 008ec: ds_load_b128 v[32:35], v1 offset:208
    dd 0xdbfc00c0, 0x1c000001    ; 008f4: ds_load_b128 v[28:31], v1 offset:192
    dd 0xdbfc11d0, 0x88000001    ; 008fc: ds_load_b128 v[136:139], v1 offset:4560
    dd 0xdbfc11c0, 0x84000001    ; 00904: ds_load_b128 v[132:135], v1 offset:4544
    dd 0xdbfc22d0, 0x90000001    ; 0090c: ds_load_b128 v[144:147], v1 offset:8912
    dd 0xdbfc22c0, 0x8c000001    ; 00914: ds_load_b128 v[140:143], v1 offset:8896
    dd 0xbfc60018    ; 0091c: s_wait_dscnt 0x18
    dd 0xcc620094, 0x1e522924    ; 00920: v_wmma_f32_16x16x32_bf16 v[148:155], v[36:43], v[20:27], v[148:155]
    dd 0xbfc60014    ; 00928: s_wait_dscnt 0x14
    dd 0xcc620064, 0x1d927934    ; 0092c: v_wmma_f32_16x16x32_bf16 v[100:107], v[52:59], v[60:67], v[100:107]
    dd 0xbfc60012    ; 00934: s_wait_dscnt 0x12
    dd 0xcc62007c, 0x1df27944    ; 00938: v_wmma_f32_16x16x32_bf16 v[124:131], v[68:75], v[60:67], v[124:131]
    dd 0xbfc60010    ; 00940: s_wait_dscnt 0x10
    dd 0xbf8703a7    ; 00944: s_delay_alu instid0(TRANS32_DEP_3) | instskip(SKIP_1) | instid1(TRANS32_DEP_3)
    dd 0xcc620094, 0x1e52794c    ; 00948: v_wmma_f32_16x16x32_bf16 v[148:155], v[76:83], v[60:67], v[148:155]
    dd 0xbfc6000c    ; 00950: s_wait_dscnt 0xc
    dd 0xcc620064, 0x1d92a95c    ; 00954: v_wmma_f32_16x16x32_bf16 v[100:107], v[92:99], v[84:91], v[100:107]
    dd 0xbfc6000a    ; 0095c: s_wait_dscnt 0xa
    dd 0xbf8703a7    ; 00960: s_delay_alu instid0(TRANS32_DEP_3) | instskip(SKIP_1) | instid1(TRANS32_DEP_3)
    dd 0xcc62007c, 0x1df2a90c    ; 00964: v_wmma_f32_16x16x32_bf16 v[124:131], v[12:19], v[84:91], v[124:131]
    dd 0xbfc60008    ; 0096c: s_wait_dscnt 0x8
    dd 0xcc620094, 0x1e52a96c    ; 00970: v_wmma_f32_16x16x32_bf16 v[148:155], v[108:115], v[84:91], v[148:155]
    dd 0xbfc60004    ; 00978: s_wait_dscnt 0x4
    dd 0xbf8703a7    ; 0097c: s_delay_alu instid0(TRANS32_DEP_3) | instskip(SKIP_1) | instid1(TRANS32_DEP_3)
    dd 0xcc620064, 0x1d92e91c    ; 00980: v_wmma_f32_16x16x32_bf16 v[100:107], v[28:35], v[116:123], v[100:107]
    dd 0xbfc60002    ; 00988: s_wait_dscnt 0x2
    dd 0xcc62007c, 0x1df2e984    ; 0098c: v_wmma_f32_16x16x32_bf16 v[124:131], v[132:139], v[116:123], v[124:131]
    dd 0xbfc60000    ; 00994: s_wait_dscnt 0x0
    dd 0xbf8704b7    ; 00998: s_delay_alu instid0(TRANS32_DEP_3) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xcc620094, 0x1e52e98c    ; 0099c: v_wmma_f32_16x16x32_bf16 v[148:155], v[140:147], v[116:123], v[148:155]
    dd 0xbfc60000    ; 009a4: s_wait_dscnt 0x0
    dd 0xa992ff2c, 0x00000400    ; 009a8: s_add_nc_u64 s[18:19], s[44:45], 0x400
    dd 0x8b13ff13, 0x01ffffff    ; 009b0: s_and_b32 s19, s19, 0x1ffffff
    dd 0xbf870499    ; 009b8: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0xbe93129f    ; 009bc: s_bitset1_b32 s19, 31
    dd 0xd0710001, 0x7c000000, 0x7c7c0810    ; 009c0: tensor_load_to_lds s[16:19], s[8:15]
    dd 0x7e000000    ; 009cc: v_nop
    dd 0xbe910015    ; 009d0: s_mov_b32 s17, s21
    dd 0xa992ff2a, 0x00000400    ; 009d4: s_add_nc_u64 s[18:19], s[42:43], 0x400
    dd 0xbf870499    ; 009dc: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8b08ff13, 0x01ffffff    ; 009e0: s_and_b32 s8, s19, 0x1ffffff
    dd 0x8c13ff08, 0x80000000    ; 009e8: s_or_b32 s19, s8, 0x80000000
    dd 0xbfcb000a    ; 009f0: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c100000, 0x7c7c0010    ; 009f4: tensor_load_to_lds s[16:19], s[0:7] th:TH_LOAD_NT
    dd 0x7e000000    ; 00a00: v_nop
    dd 0xbfcb0002    ; 00a04: s_wait_tensorcnt 0x2
    dd 0xbf884f9f    ; 00a08: s_wait_alu depctr_va_vdst(4)
    dd 0xdbfc3310, 0x10000001    ; 00a0c: ds_load_b128 v[16:19], v1 offset:13072
    dd 0xdbfc8500, 0x14000003    ; 00a14: ds_load_b128 v[20:23], v3 offset:34048
    dd 0xdbfc8510, 0x18000003    ; 00a1c: ds_load_b128 v[24:27], v3 offset:34064
    dd 0xdbfc3300, 0x0c000001    ; 00a24: ds_load_b128 v[12:15], v1 offset:13056
    dd 0xbf882f9f    ; 00a2c: s_wait_alu depctr_va_vdst(2)
    dd 0xdbfc4400, 0x1c000001    ; 00a30: ds_load_b128 v[28:31], v1 offset:17408
    dd 0xdbfc4410, 0x20000001    ; 00a38: ds_load_b128 v[32:35], v1 offset:17424
    dd 0xdbfc5500, 0x24000001    ; 00a40: ds_load_b128 v[36:39], v1 offset:21760
    dd 0xdbfc5510, 0x28000001    ; 00a48: ds_load_b128 v[40:43], v1 offset:21776
    dd 0xdbfc3340, 0x34000001    ; 00a50: ds_load_b128 v[52:55], v1 offset:13120
    dd 0xdbfc3350, 0x38000001    ; 00a58: ds_load_b128 v[56:59], v1 offset:13136
    dd 0xdbfc8540, 0x3c000003    ; 00a60: ds_load_b128 v[60:63], v3 offset:34112
    dd 0xdbfc8550, 0x40000003    ; 00a68: ds_load_b128 v[64:67], v3 offset:34128
    dd 0xdbfc4450, 0x48000001    ; 00a70: ds_load_b128 v[72:75], v1 offset:17488
    dd 0xdbfc4440, 0x44000001    ; 00a78: ds_load_b128 v[68:71], v1 offset:17472
    dd 0xdbfc5550, 0x50000001    ; 00a80: ds_load_b128 v[80:83], v1 offset:21840
    dd 0xdbfc5540, 0x4c000001    ; 00a88: ds_load_b128 v[76:79], v1 offset:21824
    dd 0xdbfc8590, 0x58000003    ; 00a90: ds_load_b128 v[88:91], v3 offset:34192
    dd 0xdbfc8580, 0x54000003    ; 00a98: ds_load_b128 v[84:87], v3 offset:34176
    dd 0xdbfc3390, 0x60000001    ; 00aa0: ds_load_b128 v[96:99], v1 offset:13200
    dd 0xbfc6000f    ; 00aa8: s_wait_dscnt 0xf
    dd 0xcc620064, 0x1d92290c    ; 00aac: v_wmma_f32_16x16x32_bf16 v[100:107], v[12:19], v[20:27], v[100:107]
    dd 0xdbfc3380, 0x5c000001    ; 00ab4: ds_load_b128 v[92:95], v1 offset:13184
    dd 0xbf880f9f    ; 00abc: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc4490, 0x10000001    ; 00ac0: ds_load_b128 v[16:19], v1 offset:17552
    dd 0xdbfc4480, 0x0c000001    ; 00ac8: ds_load_b128 v[12:15], v1 offset:17536
    dd 0xdbfc5590, 0x70000001    ; 00ad0: ds_load_b128 v[112:115], v1 offset:21904
    dd 0xdbfc5580, 0x6c000001    ; 00ad8: ds_load_b128 v[108:111], v1 offset:21888
    dd 0xdbfc85d0, 0x78000003    ; 00ae0: ds_load_b128 v[120:123], v3 offset:34256
    dd 0xdbfc85c0, 0x74000003    ; 00ae8: ds_load_b128 v[116:119], v3 offset:34240
    dd 0xbfc60014    ; 00af0: s_wait_dscnt 0x14
    dd 0xcc62007c, 0x1df2291c    ; 00af4: v_wmma_f32_16x16x32_bf16 v[124:131], v[28:35], v[20:27], v[124:131]
    dd 0xbf880f9f    ; 00afc: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc33d0, 0x20000001    ; 00b00: ds_load_b128 v[32:35], v1 offset:13264
    dd 0xdbfc33c0, 0x1c000001    ; 00b08: ds_load_b128 v[28:31], v1 offset:13248
    dd 0xdbfc44d0, 0x88000001    ; 00b10: ds_load_b128 v[136:139], v1 offset:17616
    dd 0xdbfc44c0, 0x84000001    ; 00b18: ds_load_b128 v[132:135], v1 offset:17600
    dd 0xdbfc55d0, 0x90000001    ; 00b20: ds_load_b128 v[144:147], v1 offset:21968
    dd 0xdbfc55c0, 0x8c000001    ; 00b28: ds_load_b128 v[140:143], v1 offset:21952
    dd 0xbfc60018    ; 00b30: s_wait_dscnt 0x18
    dd 0xcc620094, 0x1e522924    ; 00b34: v_wmma_f32_16x16x32_bf16 v[148:155], v[36:43], v[20:27], v[148:155]
    dd 0xbfc60014    ; 00b3c: s_wait_dscnt 0x14
    dd 0xcc620064, 0x1d927934    ; 00b40: v_wmma_f32_16x16x32_bf16 v[100:107], v[52:59], v[60:67], v[100:107]
    dd 0xbfc60012    ; 00b48: s_wait_dscnt 0x12
    dd 0xcc62007c, 0x1df27944    ; 00b4c: v_wmma_f32_16x16x32_bf16 v[124:131], v[68:75], v[60:67], v[124:131]
    dd 0xbfc60010    ; 00b54: s_wait_dscnt 0x10
    dd 0xbf8703a7    ; 00b58: s_delay_alu instid0(TRANS32_DEP_3) | instskip(SKIP_1) | instid1(TRANS32_DEP_3)
    dd 0xcc620094, 0x1e52794c    ; 00b5c: v_wmma_f32_16x16x32_bf16 v[148:155], v[76:83], v[60:67], v[148:155]
    dd 0xbfc6000c    ; 00b64: s_wait_dscnt 0xc
    dd 0xcc620064, 0x1d92a95c    ; 00b68: v_wmma_f32_16x16x32_bf16 v[100:107], v[92:99], v[84:91], v[100:107]
    dd 0xbfc6000a    ; 00b70: s_wait_dscnt 0xa
    dd 0xbf8703a7    ; 00b74: s_delay_alu instid0(TRANS32_DEP_3) | instskip(SKIP_1) | instid1(TRANS32_DEP_3)
    dd 0xcc62007c, 0x1df2a90c    ; 00b78: v_wmma_f32_16x16x32_bf16 v[124:131], v[12:19], v[84:91], v[124:131]
    dd 0xbfc60008    ; 00b80: s_wait_dscnt 0x8
    dd 0xcc620094, 0x1e52a96c    ; 00b84: v_wmma_f32_16x16x32_bf16 v[148:155], v[108:115], v[84:91], v[148:155]
    dd 0xbfc60004    ; 00b8c: s_wait_dscnt 0x4
    dd 0xbf8703a7    ; 00b90: s_delay_alu instid0(TRANS32_DEP_3) | instskip(SKIP_1) | instid1(TRANS32_DEP_3)
    dd 0xcc620064, 0x1d92e91c    ; 00b94: v_wmma_f32_16x16x32_bf16 v[100:107], v[28:35], v[116:123], v[100:107]
    dd 0xbfc60002    ; 00b9c: s_wait_dscnt 0x2
    dd 0xcc62007c, 0x1df2e984    ; 00ba0: v_wmma_f32_16x16x32_bf16 v[124:131], v[132:139], v[116:123], v[124:131]
    dd 0xbfc60000    ; 00ba8: s_wait_dscnt 0x0
    dd 0xbf870007    ; 00bac: s_delay_alu instid0(TRANS32_DEP_3)
    dd 0xcc620094, 0x1e52e98c    ; 00bb0: v_wmma_f32_16x16x32_bf16 v[148:155], v[140:147], v[116:123], v[148:155]
    dd 0xbfcb0000    ; 00bb8: s_wait_tensorcnt 0x0
    dd 0xbf884f9f    ; 00bbc: s_wait_alu depctr_va_vdst(4)
    dd 0xdbfc0010, 0x10000001    ; 00bc0: ds_load_b128 v[16:19], v1 offset:16
    dd 0xdbfc7400, 0x14000003    ; 00bc8: ds_load_b128 v[20:23], v3 offset:29696
    dd 0xdbfc7410, 0x18000003    ; 00bd0: ds_load_b128 v[24:27], v3 offset:29712
    dd 0xdbfc0000, 0x0c000001    ; 00bd8: ds_load_b128 v[12:15], v1
    dd 0xbf882f9f    ; 00be0: s_wait_alu depctr_va_vdst(2)
    dd 0xdbfc1100, 0x1c000001    ; 00be4: ds_load_b128 v[28:31], v1 offset:4352
    dd 0xdbfc1110, 0x20000001    ; 00bec: ds_load_b128 v[32:35], v1 offset:4368
    dd 0xdbfc2200, 0x24000001    ; 00bf4: ds_load_b128 v[36:39], v1 offset:8704
    dd 0xdbfc2210, 0x28000001    ; 00bfc: ds_load_b128 v[40:43], v1 offset:8720
    dd 0xdbfc0040, 0x34000001    ; 00c04: ds_load_b128 v[52:55], v1 offset:64
    dd 0xdbfc0050, 0x38000001    ; 00c0c: ds_load_b128 v[56:59], v1 offset:80
    dd 0xdbfc7440, 0x3c000003    ; 00c14: ds_load_b128 v[60:63], v3 offset:29760
    dd 0xdbfc7450, 0x40000003    ; 00c1c: ds_load_b128 v[64:67], v3 offset:29776
    dd 0xdbfc1150, 0x48000001    ; 00c24: ds_load_b128 v[72:75], v1 offset:4432
    dd 0xdbfc1140, 0x44000001    ; 00c2c: ds_load_b128 v[68:71], v1 offset:4416
    dd 0xdbfc2250, 0x50000001    ; 00c34: ds_load_b128 v[80:83], v1 offset:8784
    dd 0xdbfc2240, 0x4c000001    ; 00c3c: ds_load_b128 v[76:79], v1 offset:8768
    dd 0xdbfc7490, 0x58000003    ; 00c44: ds_load_b128 v[88:91], v3 offset:29840
    dd 0xdbfc7480, 0x54000003    ; 00c4c: ds_load_b128 v[84:87], v3 offset:29824
    dd 0xdbfc0090, 0x60000001    ; 00c54: ds_load_b128 v[96:99], v1 offset:144
    dd 0xbfc6000f    ; 00c5c: s_wait_dscnt 0xf
    dd 0xcc620064, 0x1d92290c    ; 00c60: v_wmma_f32_16x16x32_bf16 v[100:107], v[12:19], v[20:27], v[100:107]
    dd 0xdbfc0080, 0x5c000001    ; 00c68: ds_load_b128 v[92:95], v1 offset:128
    dd 0xbf880f9f    ; 00c70: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc1190, 0x10000001    ; 00c74: ds_load_b128 v[16:19], v1 offset:4496
    dd 0xdbfc1180, 0x0c000001    ; 00c7c: ds_load_b128 v[12:15], v1 offset:4480
    dd 0xdbfc2290, 0x70000001    ; 00c84: ds_load_b128 v[112:115], v1 offset:8848
    dd 0xdbfc2280, 0x6c000001    ; 00c8c: ds_load_b128 v[108:111], v1 offset:8832
    dd 0xdbfc74d0, 0x78000003    ; 00c94: ds_load_b128 v[120:123], v3 offset:29904
    dd 0xdbfc74c0, 0x74000003    ; 00c9c: ds_load_b128 v[116:119], v3 offset:29888
    dd 0xbfc60014    ; 00ca4: s_wait_dscnt 0x14
    dd 0xcc62007c, 0x1df2291c    ; 00ca8: v_wmma_f32_16x16x32_bf16 v[124:131], v[28:35], v[20:27], v[124:131]
    dd 0xbf880f9f    ; 00cb0: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc00d0, 0x20000001    ; 00cb4: ds_load_b128 v[32:35], v1 offset:208
    dd 0xdbfc00c0, 0x1c000001    ; 00cbc: ds_load_b128 v[28:31], v1 offset:192
    dd 0xdbfc11d0, 0x88000001    ; 00cc4: ds_load_b128 v[136:139], v1 offset:4560
    dd 0xdbfc11c0, 0x84000001    ; 00ccc: ds_load_b128 v[132:135], v1 offset:4544
    dd 0xdbfc22d0, 0x90000001    ; 00cd4: ds_load_b128 v[144:147], v1 offset:8912
    dd 0xdbfc22c0, 0x8c000001    ; 00cdc: ds_load_b128 v[140:143], v1 offset:8896
    dd 0xbfc60018    ; 00ce4: s_wait_dscnt 0x18
    dd 0xcc620094, 0x1e522924    ; 00ce8: v_wmma_f32_16x16x32_bf16 v[148:155], v[36:43], v[20:27], v[148:155]
    dd 0xbfc60014    ; 00cf0: s_wait_dscnt 0x14
    dd 0xcc620064, 0x1d927934    ; 00cf4: v_wmma_f32_16x16x32_bf16 v[100:107], v[52:59], v[60:67], v[100:107]
    dd 0xbfc60012    ; 00cfc: s_wait_dscnt 0x12
    dd 0xcc62007c, 0x1df27944    ; 00d00: v_wmma_f32_16x16x32_bf16 v[124:131], v[68:75], v[60:67], v[124:131]
    dd 0xbfc60010    ; 00d08: s_wait_dscnt 0x10
    dd 0xbf8703a7    ; 00d0c: s_delay_alu instid0(TRANS32_DEP_3) | instskip(SKIP_1) | instid1(TRANS32_DEP_3)
    dd 0xcc620094, 0x1e52794c    ; 00d10: v_wmma_f32_16x16x32_bf16 v[148:155], v[76:83], v[60:67], v[148:155]
    dd 0xbfc6000c    ; 00d18: s_wait_dscnt 0xc
    dd 0xcc620064, 0x1d92a95c    ; 00d1c: v_wmma_f32_16x16x32_bf16 v[100:107], v[92:99], v[84:91], v[100:107]
    dd 0xbfc6000a    ; 00d24: s_wait_dscnt 0xa
    dd 0xbf8703a7    ; 00d28: s_delay_alu instid0(TRANS32_DEP_3) | instskip(SKIP_1) | instid1(TRANS32_DEP_3)
    dd 0xcc62007c, 0x1df2a90c    ; 00d2c: v_wmma_f32_16x16x32_bf16 v[124:131], v[12:19], v[84:91], v[124:131]
    dd 0xbfc60008    ; 00d34: s_wait_dscnt 0x8
    dd 0xcc620094, 0x1e52a96c    ; 00d38: v_wmma_f32_16x16x32_bf16 v[148:155], v[108:115], v[84:91], v[148:155]
    dd 0xbfc60004    ; 00d40: s_wait_dscnt 0x4
    dd 0xbf8703a7    ; 00d44: s_delay_alu instid0(TRANS32_DEP_3) | instskip(SKIP_1) | instid1(TRANS32_DEP_3)
    dd 0xcc620064, 0x1d92e91c    ; 00d48: v_wmma_f32_16x16x32_bf16 v[100:107], v[28:35], v[116:123], v[100:107]
    dd 0xbfc60002    ; 00d50: s_wait_dscnt 0x2
    dd 0xcc62007c, 0x1df2e984    ; 00d54: v_wmma_f32_16x16x32_bf16 v[124:131], v[132:139], v[116:123], v[124:131]
    dd 0xbfc60000    ; 00d5c: s_wait_dscnt 0x0
    dd 0xbf8704d7    ; 00d60: s_delay_alu instid0(TRANS32_DEP_3) | instskip(SKIP_4) | instid1(SALU_CYCLE_1)
    dd 0xcc620094, 0x1e52e98c    ; 00d64: v_wmma_f32_16x16x32_bf16 v[148:155], v[140:147], v[116:123], v[148:155]
    dd 0xbf88ff83    ; 00d6c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x160264ff, 0x000000c4    ; 00d70: v_mul_u32_u24_e32 v1, 0xc4, v50
    dd 0x30040081    ; 00d78: v_lshlrev_b32_e32 v2, 1, v0
    dd 0x9600ff28, 0xffffea40    ; 00d7c: s_mul_i32 s0, s40, 0xffffea40
    dd 0x81250025    ; 00d84: s_add_co_i32 s37, s37, s0
    dd 0xbf870091    ; 00d88: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x360404a0    ; 00d8c: v_and_b32_e32 v2, 32, v2
    dd 0xd6550001, 0x040a0225    ; 00d90: v_add3_u32 v1, s37, v1, v2
    dd 0xbf880f9f    ; 00d98: s_wait_alu depctr_va_vdst(0)
    dd 0xd8380100, 0x00656401    ; 00d9c: ds_store_2addr_b32 v1, v100, v101 offset1:1
    dd 0xd8380302, 0x00676601    ; 00da4: ds_store_2addr_b32 v1, v102, v103 offset0:2 offset1:3
    dd 0xd8380504, 0x00696801    ; 00dac: ds_store_2addr_b32 v1, v104, v105 offset0:4 offset1:5
    dd 0xd8380706, 0x006b6a01    ; 00db4: ds_store_2addr_b32 v1, v106, v107 offset0:6 offset1:7
    dd 0xd8381110, 0x007d7c01    ; 00dbc: ds_store_2addr_b32 v1, v124, v125 offset0:16 offset1:17
    dd 0xd8381312, 0x007f7e01    ; 00dc4: ds_store_2addr_b32 v1, v126, v127 offset0:18 offset1:19
    dd 0xd8381514, 0x00818001    ; 00dcc: ds_store_2addr_b32 v1, v128, v129 offset0:20 offset1:21
    dd 0xd8381716, 0x00838201    ; 00dd4: ds_store_2addr_b32 v1, v130, v131 offset0:22 offset1:23
    dd 0xd8382120, 0x00959401    ; 00ddc: ds_store_2addr_b32 v1, v148, v149 offset0:32 offset1:33
    dd 0xd8382322, 0x00979601    ; 00de4: ds_store_2addr_b32 v1, v150, v151 offset0:34 offset1:35
    dd 0xd8382524, 0x00999801    ; 00dec: ds_store_2addr_b32 v1, v152, v153 offset0:36 offset1:37
    dd 0xd8382726, 0x009b9a01    ; 00df4: ds_store_2addr_b32 v1, v154, v155 offset0:38 offset1:39
    dd 0xbe80007e    ; 00dfc: s_mov_b32 s0, exec_lo
    dd 0x7d9800ff, 0x00000120    ; 00e00: v_cmpx_gt_u32_e32 0x120, v0
    dd 0xbfa5000e    ; 00e08: s_cbranch_execz 14
    dd 0xbf88ff83    ; 00e0c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xca220080, 0x02000084    ; 00e10: v_dual_mov_b32 v2, 0 :: v_dual_lshlrev_b32 v1, 4, v0
    dd 0x7c9800a0    ; 00e18: v_cmp_gt_u32_e32 vcc_lo, 32, v0
    dd 0xbf870002    ; 00e1c: s_delay_alu instid0(VALU_DEP_2)
    dd 0xca100102, 0x03040102    ; 00e20: v_dual_mov_b32 v3, v2 :: v_dual_mov_b32 v4, v2
    dd 0x7e0a0302    ; 00e28: v_mov_b32_e32 v5, v2
    dd 0xbf880f9f    ; 00e2c: s_wait_alu depctr_va_vdst(0)
    dd 0xdb7c6200, 0x00000201    ; 00e30: ds_store_b128 v1, v[2:5] offset:25088
    dd 0x8b7e6a7e    ; 00e38: s_and_b32 exec_lo, exec_lo, vcc_lo
    dd 0xdb7c7200, 0x00000201    ; 00e3c: ds_store_b128 v1, v[2:5] offset:29184
    dd 0x8c7e007e    ; 00e44: s_or_b32 exec_lo, exec_lo, s0
    dd 0xbfc60000    ; 00e48: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 00e4c: s_barrier_signal -1
    dd 0x8b007e27    ; 00e50: s_and_b32 s0, s39, exec_lo
    dd 0xbf94ffff    ; 00e54: s_barrier_wait 0xffff
    dd 0xbfa1106d    ; 00e58: s_cbranch_scc0 4205
    dd 0xbf88ff83    ; 00e5c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x32020084    ; 00e60: v_lshrrev_b32_e32 v1, 4, v0
    dd 0x16166483    ; 00e64: v_mul_u32_u24_e32 v11, 3, v50
    dd 0xbf42f244    ; 00e68: s_cmp_eq_f32 s68, 1.0
    dd 0xbf870091    ; 00e6c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x30041682    ; 00e70: v_lshlrev_b32_e32 v2, 2, v11
    dd 0xd60b000e, 0x0409ff01, 0x000000c4    ; 00e74: v_mad_u32_u24 v14, v1, 0xc4, v2
    dd 0xbf870001    ; 00e80: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4a081cff, 0x00000c40    ; 00e84: v_add_nc_u32_e32 v4, 0xc40, v14
    dd 0x4a0c1cff, 0x00001880    ; 00e8c: v_add_nc_u32_e32 v6, 0x1880, v14
    dd 0x4a181cff, 0x000024c0    ; 00e94: v_add_nc_u32_e32 v12, 0x24c0, v14
    dd 0xbf883f9f    ; 00e9c: s_wait_alu depctr_va_vdst(3)
    dd 0xd8d80008, 0x1600000e    ; 00ea0: ds_load_b32 v22, v14 offset:8
    dd 0xd8d80c48, 0x1700000e    ; 00ea8: ds_load_b32 v23, v14 offset:3144
    dd 0xd8d81888, 0x1800000e    ; 00eb0: ds_load_b32 v24, v14 offset:6280
    dd 0xd8d824c8, 0x1900000e    ; 00eb8: ds_load_b32 v25, v14 offset:9416
    dd 0xd8d83108, 0x1a00000e    ; 00ec0: ds_load_b32 v26, v14 offset:12552
    dd 0xd8d83d48, 0x1b00000e    ; 00ec8: ds_load_b32 v27, v14 offset:15688
    dd 0xd8d84988, 0x1c00000e    ; 00ed0: ds_load_b32 v28, v14 offset:18824
    dd 0xd8dc0100, 0x0200000e    ; 00ed8: ds_load_2addr_b32 v[2:3], v14 offset1:1
    dd 0xd8d855c8, 0x1d00000e    ; 00ee0: ds_load_b32 v29, v14 offset:21960
    dd 0xbf882f9f    ; 00ee8: s_wait_alu depctr_va_vdst(2)
    dd 0xd8dc0100, 0x04000004    ; 00eec: ds_load_2addr_b32 v[4:5], v4 offset1:1
    dd 0xbf881f9f    ; 00ef4: s_wait_alu depctr_va_vdst(1)
    dd 0xd8dc0100, 0x06000006    ; 00ef8: ds_load_2addr_b32 v[6:7], v6 offset1:1
    dd 0xbf880f9f    ; 00f00: s_wait_alu depctr_va_vdst(0)
    dd 0xd8dc0100, 0x0c00000c    ; 00f04: ds_load_2addr_b32 v[12:13], v12 offset1:1
    dd 0x4a1e1cff, 0x00003100    ; 00f0c: v_add_nc_u32_e32 v15, 0x3100, v14
    dd 0x4a201cff, 0x00003d40    ; 00f14: v_add_nc_u32_e32 v16, 0x3d40, v14
    dd 0x4a241cff, 0x00004980    ; 00f1c: v_add_nc_u32_e32 v18, 0x4980, v14
    dd 0x4a281cff, 0x000055c0    ; 00f24: v_add_nc_u32_e32 v20, 0x55c0, v14
    dd 0xbf880f8f    ; 00f2c: s_wait_alu depctr_va_vdst(0) depctr_vm_vsrc(3)
    dd 0xd8dc0100, 0x0e00000f    ; 00f30: ds_load_2addr_b32 v[14:15], v15 offset1:1
    dd 0xd8dc0100, 0x10000010    ; 00f38: ds_load_2addr_b32 v[16:17], v16 offset1:1
    dd 0xd8dc0100, 0x12000012    ; 00f40: ds_load_2addr_b32 v[18:19], v18 offset1:1
    dd 0xd8dc0100, 0x14000014    ; 00f48: ds_load_2addr_b32 v[20:21], v20 offset1:1
    dd 0xbfc6000f    ; 00f50: s_wait_dscnt 0xf
    dd 0x062c2c80    ; 00f54: v_add_f32_e32 v22, 0, v22
    dd 0xbfc6000e    ; 00f58: s_wait_dscnt 0xe
    dd 0xbf870131    ; 00f5c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0x062c2f16    ; 00f60: v_add_f32_e32 v22, v22, v23
    dd 0xbfc60008    ; 00f64: s_wait_dscnt 0x8
    dd 0xcc294002, 0x0a010102    ; 00f68: v_pk_add_f32 v[2:3], v[2:3], 0 op_sel_hi:[1,0]
    dd 0x062c3116    ; 00f70: v_add_f32_e32 v22, v22, v24
    dd 0xbfc60006    ; 00f74: s_wait_dscnt 0x6
    dd 0xbf870122    ; 00f78: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xcc294002, 0x1a020902    ; 00f7c: v_pk_add_f32 v[2:3], v[2:3], v[4:5]
    dd 0xbf88ff9b    ; 00f84: s_wait_alu depctr_vm_vsrc(6)
    dd 0x06083316    ; 00f88: v_add_f32_e32 v4, v22, v25
    dd 0xbfc60005    ; 00f8c: s_wait_dscnt 0x5
    dd 0xbf870112    ; 00f90: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc294002, 0x1a020d02    ; 00f94: v_pk_add_f32 v[2:3], v[2:3], v[6:7]
    dd 0x06083504    ; 00f9c: v_add_f32_e32 v4, v4, v26
    dd 0xbfc60004    ; 00fa0: s_wait_dscnt 0x4
    dd 0xbf870112    ; 00fa4: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc294002, 0x1a021902    ; 00fa8: v_pk_add_f32 v[2:3], v[2:3], v[12:13]
    dd 0x06083704    ; 00fb0: v_add_f32_e32 v4, v4, v27
    dd 0xbfc60003    ; 00fb4: s_wait_dscnt 0x3
    dd 0xbf870112    ; 00fb8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc294002, 0x1a021d02    ; 00fbc: v_pk_add_f32 v[2:3], v[2:3], v[14:15]
    dd 0x06083904    ; 00fc4: v_add_f32_e32 v4, v4, v28
    dd 0xbfc60002    ; 00fc8: s_wait_dscnt 0x2
    dd 0xbf870112    ; 00fcc: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc294002, 0x1a022102    ; 00fd0: v_pk_add_f32 v[2:3], v[2:3], v[16:17]
    dd 0x060a3b04    ; 00fd8: v_add_f32_e32 v5, v4, v29
    dd 0xbfc60001    ; 00fdc: s_wait_dscnt 0x1
    dd 0xbf8700a2    ; 00fe0: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xcc294002, 0x1a022502    ; 00fe4: v_pk_add_f32 v[2:3], v[2:3], v[18:19]
    dd 0xbfc60000    ; 00fec: s_wait_dscnt 0x0
    dd 0xcc294002, 0x1a022902    ; 00ff0: v_pk_add_f32 v[2:3], v[2:3], v[20:21]
    dd 0xbfa11db7    ; 00ff8: s_cbranch_scc0 7607
    dd 0xbf870001    ; 00ffc: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd5080104, 0x0201ff02, 0xbfb8aa3b    ; 01000: v_mul_f32_e64 v4, |v2|, 0xbfb8aa3b
    dd 0xd41b016a, 0x0201ff02, 0x42ce8ed0    ; 0100c: v_cmp_ngt_f32_e64 vcc_lo, |v2|, 0x42ce8ed0
    dd 0xd41e0100, 0x0201ff02, 0xc2b17218    ; 01018: v_cmp_nlt_f32_e64 s0, |v2|, 0xc2b17218
    dd 0xbf88ff87    ; 01024: s_wait_alu depctr_vm_vsrc(1)
    dd 0x2c240480    ; 01028: v_max_num_f32_e32 v18, 0, v2
    dd 0xd4110001, 0x020204ff, 0x41a00000    ; 0102c: v_cmp_lt_f32_e64 s1, 0x41a00000, v2
    dd 0xd508010c, 0x0201ff05, 0xbfb8aa3b    ; 01038: v_mul_f32_e64 v12, |v5|, 0xbfb8aa3b
    dd 0xd41b0102, 0x0201ff05, 0x42ce8ed0    ; 01044: v_cmp_ngt_f32_e64 s2, |v5|, 0x42ce8ed0
    dd 0xd41e0103, 0x0201ff05, 0xc2b17218    ; 01050: v_cmp_nlt_f32_e64 s3, |v5|, 0xc2b17218
    dd 0xd508010d, 0x0201ff03, 0xbfb8aa3b    ; 0105c: v_mul_f32_e64 v13, |v3|, 0xbfb8aa3b
    dd 0xd41b0105, 0x0201ff03, 0x42ce8ed0    ; 01068: v_cmp_ngt_f32_e64 s5, |v3|, 0x42ce8ed0
    dd 0xd41e0106, 0x0201ff03, 0xc2b17218    ; 01074: v_cmp_nlt_f32_e64 s6, |v3|, 0xc2b17218
    dd 0xd4110007, 0x020206ff, 0x41a00000    ; 01080: v_cmp_lt_f32_e64 s7, 0x41a00000, v3
    dd 0xca940a80, 0x07060680    ; 0108c: v_dual_max_num_f32 v7, 0, v5 :: v_dual_max_num_f32 v6, 0, v3
    dd 0xd4110008, 0x02020aff, 0x41a00000    ; 01094: v_cmp_lt_f32_e64 s8, 0x41a00000, v5
    dd 0xd4440004, 0x02020248    ; 010a0: v_cmp_gt_i32_e64 s4, s72, v1
    dd 0xd4430009, 0x02020248    ; 010a8: v_cmp_le_i32_e64 s9, s72, v1
    dd 0x7e1c4704    ; 010b0: v_rndne_f32_e32 v14, v4
    dd 0xd613010f, 0x8411ff02, 0xbfb8aa3b    ; 010b4: v_fma_f32 v15, |v2|, 0xbfb8aa3b, -v4
    dd 0x7e20470c    ; 010c0: v_rndne_f32_e32 v16, v12
    dd 0xd6130111, 0x8431ff05, 0xbfb8aa3b    ; 010c4: v_fma_f32 v17, |v5|, 0xbfb8aa3b, -v12
    dd 0x7e26470d    ; 010d0: v_rndne_f32_e32 v19, v13
    dd 0xbf88ff83    ; 010d4: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd6130114, 0x8435ff03, 0xbfb8aa3b    ; 010d8: v_fma_f32 v20, |v3|, 0xbfb8aa3b, -v13
    dd 0x08081d04    ; 010e4: v_sub_f32_e32 v4, v4, v14
    dd 0xd613010f, 0x043dff02, 0xb2a5705f    ; 010e8: v_fma_f32 v15, |v2|, 0xb2a5705f, v15
    dd 0x7e1c110e    ; 010f4: v_cvt_i32_f32_e32 v14, v14
    dd 0x0818210c    ; 010f8: v_sub_f32_e32 v12, v12, v16
    dd 0xd6130111, 0x0445ff05, 0xb2a5705f    ; 010fc: v_fma_f32 v17, |v5|, 0xb2a5705f, v17
    dd 0x7e201110    ; 01108: v_cvt_i32_f32_e32 v16, v16
    dd 0x081a270d    ; 0110c: v_sub_f32_e32 v13, v13, v19
    dd 0xd6130114, 0x0451ff03, 0xb2a5705f    ; 01110: v_fma_f32 v20, |v3|, 0xb2a5705f, v20
    dd 0x7e261113    ; 0111c: v_cvt_i32_f32_e32 v19, v19
    dd 0x061e1f04    ; 01120: v_add_f32_e32 v15, v4, v15
    dd 0x0618230c    ; 01124: v_add_f32_e32 v12, v12, v17
    dd 0xbe8a00ff, 0xbeaaaaab    ; 01128: s_mov_b32 s10, 0xbeaaaaab
    dd 0x061a290d    ; 01130: v_add_f32_e32 v13, v13, v20
    dd 0xbf870113    ; 01134: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x7e1e4b0f    ; 01138: v_exp_f32_e32 v15, v15
    dd 0x7e184b0c    ; 0113c: v_exp_f32_e32 v12, v12
    dd 0xbf870391    ; 01140: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(TRANS32_DEP_3)
    dd 0x7e1a4b0d    ; 01144: v_exp_f32_e32 v13, v13
    dd 0xd71c000e, 0x02021d0f    ; 01148: v_ldexp_f32 v14, v15, v14
    dd 0xbf870296    ; 01150: s_delay_alu instid0(TRANS32_DEP_2) | instskip(NEXT) | instid1(TRANS32_DEP_1)
    dd 0xd71c000c, 0x0202210c    ; 01154: v_ldexp_f32 v12, v12, v16
    dd 0xd71c000d, 0x0202270d    ; 0115c: v_ldexp_f32 v13, v13, v19
    dd 0xbf870112    ; 01164: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcf249080, 0x6a0e0080, 0x0c020c0e    ; 01168: v_dual_cndmask_b32 v14, 0, v14, vcc_lo :: v_dual_cndmask_b32 v12, 0, v12, s2
    dd 0xd501000f, 0x00161a80    ; 01174: v_cndmask_b32_e64 v15, 0, v13, s5
    dd 0xbf870192    ; 0117c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd5010013, 0x00021cff, 0x7f800000    ; 01180: v_cndmask_b32_e64 v19, 0x7f800000, v14, s0
    dd 0xd501000d, 0x000e18ff, 0x7f800000    ; 0118c: v_cndmask_b32_e64 v13, 0x7f800000, v12, s3
    dd 0xbf870193    ; 01198: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd501000c, 0x001a1eff, 0x7f800000    ; 0119c: v_cndmask_b32_e64 v12, 0x7f800000, v15, s6
    dd 0xc90626f2, 0x141426ff, 0xbeaaaaab    ; 011a8: v_dual_add_f32 v20, 1.0, v19 :: v_dual_mul_f32 v21, 0xbeaaaaab, v19
    dd 0x7c2826ff, 0x3c23d70a    ; 011b4: v_cmp_gt_f32_e32 vcc_lo, 0x3c23d70a, v19
    dd 0xbf870214    ; 011bc: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd4140000, 0x02021aff, 0x3c23d70a    ; 011c0: v_cmp_gt_f32_e64 s0, 0x3c23d70a, v13
    dd 0xcc29400e, 0x0a01e50c    ; 011cc: v_pk_add_f32 v[14:15], v[12:13], 1.0 op_sel_hi:[1,0]
    dd 0xcc284010, 0x0a00150c    ; 011d4: v_pk_mul_f32 v[16:17], v[12:13], s[10:11] op_sel_hi:[1,0]
    dd 0xd4140002, 0x020218ff, 0x3c23d70a    ; 011dc: v_cmp_gt_f32_e64 s2, 0x3c23d70a, v12
    dd 0xd4140003, 0x020228ff, 0x00800000    ; 011e8: v_cmp_gt_f32_e64 s3, 0x800000, v20
    dd 0x062a2af0    ; 011f4: v_add_f32_e32 v21, 0.5, v21
    dd 0xd4140005, 0x02021cff, 0x00800000    ; 011f8: v_cmp_gt_f32_e64 s5, 0x800000, v14
    dd 0xd4140006, 0x02021eff, 0x00800000    ; 01204: v_cmp_gt_f32_e64 s6, 0x800000, v15
    dd 0xcc294010, 0x0a01e110    ; 01210: v_pk_add_f32 v[16:17], v[16:17], 0.5 op_sel_hi:[1,0]
    dd 0xd5010016, 0x000d4080    ; 01218: v_cndmask_b32_e64 v22, 0, 32, s3
    dd 0xd5010017, 0x000dfe80, 0x41b17218    ; 01220: v_cndmask_b32_e64 v23, 0, 0x41b17218, s3
    dd 0x102a2b13    ; 0122c: v_mul_f32_e32 v21, v19, v21
    dd 0xd5010018, 0x00154080    ; 01230: v_cndmask_b32_e64 v24, 0, 32, s5
    dd 0xd5010019, 0x0015fe80, 0x41b17218    ; 01238: v_cndmask_b32_e64 v25, 0, 0x41b17218, s5
    dd 0xd501001a, 0x00194080    ; 01244: v_cndmask_b32_e64 v26, 0, 32, s6
    dd 0xd501001b, 0x0019fe80, 0x41b17218    ; 0124c: v_cndmask_b32_e64 v27, 0, 0x41b17218, s6
    dd 0xcc284210, 0x5a02210c    ; 01258: v_pk_mul_f32 v[16:17], v[12:13], v[16:17] neg_lo:[0,1] neg_hi:[0,1]
    dd 0xd71c0014, 0x02022d14    ; 01260: v_ldexp_f32 v20, v20, v22
    dd 0x082a2af2    ; 01268: v_sub_f32_e32 v21, 1.0, v21
    dd 0xd71c0016, 0x0202310e    ; 0126c: v_ldexp_f32 v22, v14, v24
    dd 0xd71c0018, 0x0202350f    ; 01274: v_ldexp_f32 v24, v15, v26
    dd 0xcc29400e, 0x0a01e510    ; 0127c: v_pk_add_f32 v[14:15], v[16:17], 1.0 op_sel_hi:[1,0]
    dd 0x7e204f14    ; 01284: v_log_f32_e32 v16, v20
    dd 0x10222b13    ; 01288: v_mul_f32_e32 v17, v19, v21
    dd 0x7e264f16    ; 0128c: v_log_f32_e32 v19, v22
    dd 0x7e284f18    ; 01290: v_log_f32_e32 v20, v24
    dd 0xcc28400c, 0x1a021d0c    ; 01294: v_pk_mul_f32 v[12:13], v[12:13], v[14:15]
    dd 0xbf870327    ; 0129c: s_delay_alu instid0(TRANS32_DEP_3) | instskip(SKIP_1) | instid1(TRANS32_DEP_2)
    dd 0x101c20ff, 0x3f317217    ; 012a0: v_mul_f32_e32 v14, 0x3f317217, v16
    dd 0xd4110103, 0x0201ff10, 0x7f800000    ; 012a8: v_cmp_lt_f32_e64 s3, |v16|, 0x7f800000
    dd 0x101e26ff, 0x3f317217    ; 012b4: v_mul_f32_e32 v15, 0x3f317217, v19
    dd 0xd4110105, 0x0201ff13, 0x7f800000    ; 012bc: v_cmp_lt_f32_e64 s5, |v19|, 0x7f800000
    dd 0xbf870245    ; 012c8: s_delay_alu instid0(TRANS32_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_4)
    dd 0x102a28ff, 0x3f317217    ; 012cc: v_mul_f32_e32 v21, 0x3f317217, v20
    dd 0xd4110106, 0x0201ff14, 0x7f800000    ; 012d4: v_cmp_lt_f32_e64 s6, |v20|, 0x7f800000
    dd 0xd6130016, 0x8439ff10, 0x3f317217    ; 012e0: v_fma_f32 v22, v16, 0x3f317217, -v14
    dd 0xd6130018, 0x843dff13, 0x3f317217    ; 012ec: v_fma_f32 v24, v19, 0x3f317217, -v15
    dd 0xd613001a, 0x8455ff14, 0x3f317217    ; 012f8: v_fma_f32 v26, v20, 0x3f317217, -v21
    dd 0xbe8a00ff, 0x3377d1cf    ; 01304: s_mov_b32 s10, 0x3377d1cf
    dd 0xbf870482    ; 0130c: s_delay_alu instid0(VALU_DEP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf00000a, 0x0010000a, 0x18001316    ; 01310: v_dual_fmac_f32 v22, s10, v16 :: v_dual_fmac_f32 v24, s10, v19
    dd 0xbe8a00ff, 0x3377d1cf    ; 0131c: s_mov_b32 s10, 0x3377d1cf
    dd 0xbf870481    ; 01324: s_delay_alu instid0(VALU_DEP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf00400a, 0x0014010e, 0x0e00161a    ; 01328: v_dual_fmac_f32 v26, s10, v20 :: v_dual_add_f32 v14, v14, v22
    dd 0xbf870091    ; 01334: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf10410f, 0x00180115, 0x15001a0f    ; 01338: v_dual_add_f32 v15, v15, v24 :: v_dual_add_f32 v21, v21, v26
    dd 0xcf249110, 0x030e0113, 0x0f050f0e    ; 01344: v_dual_cndmask_b32 v14, v16, v14, s3 :: v_dual_cndmask_b32 v15, v19, v15, s5
    dd 0xbf870091    ; 01350: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf245114, 0x0615010e, 0x0e001710    ; 01354: v_dual_cndmask_b32 v16, v20, v21, s6 :: v_dual_sub_f32 v14, v14, v23
    dd 0xc94a330f, 0x0f103710    ; 01360: v_dual_sub_f32 v15, v15, v25 :: v_dual_sub_f32 v16, v16, v27
    dd 0xbf870091    ; 01368: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf24910e, 0x6a11010f, 0x0c020c0e    ; 0136c: v_dual_cndmask_b32 v14, v14, v17, vcc_lo :: v_dual_cndmask_b32 v12, v15, v12, s2
    dd 0xcf244110, 0x000d0112, 0x0e000e0d    ; 01378: v_dual_cndmask_b32 v13, v16, v13, s0 :: v_dual_add_f32 v14, v18, v14
    dd 0xbf870111    ; 01384: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc294006, 0x1a021906    ; 01388: v_pk_add_f32 v[6:7], v[6:7], v[12:13]
    dd 0xd5010002, 0x0006050e    ; 01390: v_cndmask_b32_e64 v2, v14, v2, s1
    dd 0xbf870112    ; 01398: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcf249106, 0x07030107, 0x05080503    ; 0139c: v_dual_cndmask_b32 v3, v6, v3, s7 :: v_dual_cndmask_b32 v5, v7, v5, s8
    dd 0xd4140000, 0x020204ff, 0x0f800000    ; 013a8: v_cmp_gt_f32_e64 s0, 0xf800000, v2
    dd 0x100c04ff, 0x4f800000    ; 013b4: v_mul_f32_e32 v6, 0x4f800000, v2
    dd 0xbf870213    ; 013bc: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd4140001, 0x020206ff, 0x0f800000    ; 013c0: v_cmp_gt_f32_e64 s1, 0xf800000, v3
    dd 0xd4140002, 0x02020aff, 0x0f800000    ; 013cc: v_cmp_gt_f32_e64 s2, 0xf800000, v5
    dd 0xc8c60aff, 0x070c06ff, 0x4f800000    ; 013d8: v_dual_mul_f32 v7, 0x4f800000, v5 :: v_dual_mul_f32 v12, 0x4f800000, v3
    dd 0xbf870111    ; 013e4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcf249102, 0x00060105, 0x05020702    ; 013e8: v_dual_cndmask_b32 v2, v2, v6, s0 :: v_dual_cndmask_b32 v5, v5, v7, s2
    dd 0xd5010006, 0x00061903    ; 013f4: v_cndmask_b32_e64 v6, v3, v12, s1
    dd 0xbf8701a2    ; 013fc: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0x7e066702    ; 01400: v_sqrt_f32_e32 v3, v2
    dd 0xd47e006a, 0x0201ff02, 0x00000260    ; 01404: v_cmp_class_f32_e64 vcc_lo, v2, 0x260
    dd 0x7e0e6705    ; 01410: v_sqrt_f32_e32 v7, v5
    dd 0xd47e0003, 0x0201ff05, 0x00000260    ; 01414: v_cmp_class_f32_e64 s3, v5, 0x260
    dd 0x7e186706    ; 01420: v_sqrt_f32_e32 v12, v6
    dd 0xd47e0005, 0x0201ff06, 0x00000260    ; 01424: v_cmp_class_f32_e64 s5, v6, 0x260
    dd 0xbf870317    ; 01430: s_delay_alu instid0(TRANS32_DEP_3) | instskip(NEXT) | instid1(TRANS32_DEP_2)
    dd 0xcf4100c1, 0x00030081, 0x0e00030d    ; 01434: v_dual_add_nc_u32 v13, -1, v3 :: v_dual_add_nc_u32 v14, 1, v3
    dd 0xcf4100c1, 0x00070081, 0x1000070f    ; 01440: v_dual_add_nc_u32 v15, -1, v7 :: v_dual_add_nc_u32 v16, 1, v7
    dd 0xbf870195    ; 0144c: s_delay_alu instid0(TRANS32_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf4100c1, 0x000c0081, 0x12000c11    ; 01450: v_dual_add_nc_u32 v17, -1, v12 :: v_dual_add_nc_u32 v18, 1, v12
    dd 0xcf4d310d, 0x0203130e, 0x14020313    ; 0145c: v_dual_fma_f32 v19, -v13, v3, v2 :: v_dual_fma_f32 v20, -v14, v3, v2
    dd 0xbf870193    ; 01468: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf4d310f, 0x05071310, 0x16050715    ; 0146c: v_dual_fma_f32 v21, -v15, v7, v5 :: v_dual_fma_f32 v22, -v16, v7, v5
    dd 0xcf4d3111, 0x060c1312, 0x18060c17    ; 01478: v_dual_fma_f32 v23, -v17, v12, v6 :: v_dual_fma_f32 v24, -v18, v12, v6
    dd 0xbf870213    ; 01484: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd4160006, 0x02022680    ; 01488: v_cmp_ge_f32_e64 s6, 0, v19
    dd 0xd4110007, 0x02022880    ; 01490: v_cmp_lt_f32_e64 s7, 0, v20
    dd 0xbf8701d4    ; 01498: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_4) | instid1(VALU_DEP_3)
    dd 0xd4160008, 0x02022a80    ; 0149c: v_cmp_ge_f32_e64 s8, 0, v21
    dd 0xd411000a, 0x02022c80    ; 014a4: v_cmp_lt_f32_e64 s10, 0, v22
    dd 0xd416000b, 0x02022e80    ; 014ac: v_cmp_ge_f32_e64 s11, 0, v23
    dd 0xd411000c, 0x02023080    ; 014b4: v_cmp_lt_f32_e64 s12, 0, v24
    dd 0xd5010003, 0x001a1b03    ; 014bc: v_cndmask_b32_e64 v3, v3, v13, s6
    dd 0xcf249107, 0x080f010c, 0x0c0b1107    ; 014c4: v_dual_cndmask_b32 v7, v7, v15, s8 :: v_dual_cndmask_b32 v12, v12, v17, s11
    dd 0xbf870112    ; 014d0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010003, 0x001e1d03    ; 014d4: v_cndmask_b32_e64 v3, v3, v14, s7
    dd 0xcf249107, 0x0a10010c, 0x0c0c1207    ; 014dc: v_dual_cndmask_b32 v7, v7, v16, s10 :: v_dual_cndmask_b32 v12, v12, v18, s12
    dd 0xbf870112    ; 014e8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x101a06ff, 0x37800000    ; 014ec: v_mul_f32_e32 v13, 0x37800000, v3
    dd 0xc8c60eff, 0x0e0e18ff, 0x37800000    ; 014f4: v_dual_mul_f32 v14, 0x37800000, v7 :: v_dual_mul_f32 v15, 0x37800000, v12
    dd 0xbf870112    ; 01500: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010003, 0x00021b03    ; 01504: v_cndmask_b32_e64 v3, v3, v13, s0
    dd 0xcf249107, 0x020e010c, 0x0c010f07    ; 0150c: v_dual_cndmask_b32 v7, v7, v14, s2 :: v_dual_cndmask_b32 v12, v12, v15, s1
    dd 0xbf8704a1    ; 01518: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf249107, 0x0305010c, 0x06050607    ; 0151c: v_dual_cndmask_b32 v7, v7, v5, s3 :: v_dual_cndmask_b32 v6, v12, v6, s5
    dd 0xbe802009    ; 01528: s_and_saveexec_b32 s0, s9
    dd 0x8d00007e    ; 0152c: s_xor_b32 s0, exec_lo, s0
    dd 0x4a081624    ; 01530: v_add_nc_u32_e32 v4, s36, v11
    dd 0xbe802200    ; 01534: s_or_saveexec_b32 s0, s0
    dd 0x02060503    ; 01538: v_cndmask_b32_e32 v3, v3, v2, vcc_lo
    dd 0x8d7e007e    ; 0153c: s_xor_b32 exec_lo, exec_lo, s0
    dd 0xbfa50015    ; 01540: s_cbranch_execz 21
    dd 0xbf8700b1    ; 01544: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_1)
    dd 0xca100103, 0x0c0c0106    ; 01548: v_dual_mov_b32 v12, v3 :: v_dual_mov_b32 v13, v6
    dd 0xcf210107, 0x00000022, 0x0200010e    ; 01550: v_dual_mov_b32 v14, v7 :: v_dual_add_nc_u32 v2, s34, v1
    dd 0xca200080, 0x11041624    ; 0155c: v_dual_mov_b32 v17, 0 :: v_dual_add_nc_u32 v4, s36, v11
    dd 0xd6350010, 0x0411ff02, 0x00000180    ; 01564: v_mad_u32 v16, v2, 0x180, v4
    dd 0xbf870001    ; 01570: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd6520010, 0x00c90510    ; 01574: v_lshl_add_u64 v[16:17], v[16:17], 2, s[50:51]
    dd 0xbf880f9f    ; 0157c: s_wait_alu depctr_va_vdst(0)
    dd 0xbf880f9f    ; 01580: s_wait_alu depctr_va_vdst(0)
    dd 0xee07007c, 0x06080000, 0x00000010    ; 01584: global_store_b96 v[16:17], v[12:14], off scope:SCOPE_DEV
    dd 0xbfc50000    ; 01590: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 01594: s_wait_alu depctr_vm_vsrc(0)
    dd 0x8c7e007e    ; 01598: s_or_b32 exec_lo, exec_lo, s0
    dd 0xbfc00000    ; 0159c: s_wait_loadcnt 0x0
    dd 0xcf110108, 0x00030081, 0x0e000402    ; 015a0: v_dual_add_f32 v2, v8, v3 :: v_dual_add_nc_u32 v14, 1, v4
    dd 0x4a100882    ; 015ac: v_add_nc_u32_e32 v8, 2, v4
    dd 0xcf212080, 0x00000081, 0x0c400005    ; 015b0: v_dual_mov_b32 v5, 0 :: v_dual_bitop2_b32 v12, 1, v0 bitop3:0x40
    dd 0xbf870003    ; 015bc: s_delay_alu instid0(VALU_DEP_3)
    dd 0x7e1e02fa, 0xff016102    ; 015c0: v_mov_b32_dpp v15, v2 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0x7e2402fa, 0xff016202    ; 015c8: v_mov_b32_dpp v18, v2 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0x7e2602fa, 0xff016302    ; 015d0: v_mov_b32_dpp v19, v2 row_xmask:3 row_mask:0xf bank_mask:0xf
    dd 0x361a0082    ; 015d8: v_and_b32_e32 v13, 2, v0
    dd 0x36200084    ; 015dc: v_and_b32_e32 v16, 4, v0
    dd 0x36220088    ; 015e0: v_and_b32_e32 v17, 8, v0
    dd 0xd44a0001, 0x02021880    ; 015e4: v_cmp_eq_u32_e64 s1, 0, v12
    dd 0x7c8204c1    ; 015ec: v_cmp_lt_i32_e32 vcc_lo, -1, v2
    dd 0xd41d0000, 0x02020480    ; 015f0: v_cmp_neq_f32_e64 s0, 0, v2
    dd 0xd44a0002, 0x02021a80    ; 015f8: v_cmp_eq_u32_e64 s2, 0, v13
    dd 0xd44a0003, 0x02022080    ; 01600: v_cmp_eq_u32_e64 s3, 0, v16
    dd 0xd44a0005, 0x02022280    ; 01608: v_cmp_eq_u32_e64 s5, 0, v17
    dd 0xd5010010, 0x01a98281    ; 01610: v_cndmask_b32_e64 v16, 1, -1, vcc_lo
    dd 0xca100109, 0x0c0c010a    ; 01618: v_dual_mov_b32 v12, v9 :: v_dual_mov_b32 v13, v10
    dd 0xbf870112    ; 01620: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x4a120510    ; 01624: v_add_nc_u32_e32 v9, v16, v2
    dd 0xcc294010, 0x1a020d0c    ; 01628: v_pk_add_f32 v[16:17], v[12:13], v[6:7]
    dd 0xbf870112    ; 01630: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010009, 0x000212ff, 0x80000001    ; 01634: v_cndmask_b32_e64 v9, 0x80000001, v9, s0
    dd 0x7e1402fa, 0xff016110    ; 01640: v_mov_b32_dpp v10, v16 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf870003    ; 01648: s_delay_alu instid0(VALU_DEP_3)
    dd 0x7e1802fa, 0xff016111    ; 0164c: v_mov_b32_dpp v12, v17 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0x7e1a02fa, 0xff016210    ; 01654: v_mov_b32_dpp v13, v16 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0x7e2802fa, 0xff016211    ; 0165c: v_mov_b32_dpp v20, v17 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0x7e2a02fa, 0xff016310    ; 01664: v_mov_b32_dpp v21, v16 row_xmask:3 row_mask:0xf bank_mask:0xf
    dd 0x7e2c02fa, 0xff016311    ; 0166c: v_mov_b32_dpp v22, v17 row_xmask:3 row_mask:0xf bank_mask:0xf
    dd 0x7c8220c1    ; 01674: v_cmp_lt_i32_e32 vcc_lo, -1, v16
    dd 0xd41d0000, 0x02022080    ; 01678: v_cmp_neq_f32_e64 s0, 0, v16
    dd 0xd4410006, 0x020222c1    ; 01680: v_cmp_lt_i32_e64 s6, -1, v17
    dd 0xd41d0007, 0x02022280    ; 01688: v_cmp_neq_f32_e64 s7, 0, v17
    dd 0xd4140008, 0x02020510    ; 01690: v_cmp_gt_f32_e64 s8, v16, v2
    dd 0xd4140009, 0x02020511    ; 01698: v_cmp_gt_f32_e64 s9, v17, v2
    dd 0xd416000a, 0x02022102    ; 016a0: v_cmp_ge_f32_e64 s10, v2, v16
    dd 0xd414000b, 0x02022111    ; 016a8: v_cmp_gt_f32_e64 s11, v17, v16
    dd 0xd416000c, 0x02022302    ; 016b0: v_cmp_ge_f32_e64 s12, v2, v17
    dd 0xd416000d, 0x02022310    ; 016b8: v_cmp_ge_f32_e64 s13, v16, v17
    dd 0xd5010017, 0x01a98281    ; 016c0: v_cndmask_b32_e64 v23, 1, -1, vcc_lo
    dd 0xd5010018, 0x00198281    ; 016c8: v_cndmask_b32_e64 v24, 1, -1, s6
    dd 0xd5010019, 0x00210280    ; 016d0: v_cndmask_b32_e64 v25, 0, 1, s8
    dd 0xd501001a, 0x00250280    ; 016d8: v_cndmask_b32_e64 v26, 0, 1, s9
    dd 0xd501001b, 0x00290280    ; 016e0: v_cndmask_b32_e64 v27, 0, 1, s10
    dd 0xd501001c, 0x002d0280    ; 016e8: v_cndmask_b32_e64 v28, 0, 1, s11
    dd 0xd501001d, 0x00310280    ; 016f0: v_cndmask_b32_e64 v29, 0, 1, s12
    dd 0xd501001e, 0x00350280    ; 016f8: v_cndmask_b32_e64 v30, 0, 1, s13
    dd 0xcf410117, 0x00100118, 0x18001117    ; 01700: v_dual_add_nc_u32 v23, v23, v16 :: v_dual_add_nc_u32 v24, v24, v17
    dd 0xcf249109, 0x01020109, 0x2002021f    ; 0170c: v_dual_cndmask_b32 v31, v9, v2, s1 :: v_dual_cndmask_b32 v32, v9, v2, s2
    dd 0xcf249109, 0x03020109, 0x09050221    ; 01718: v_dual_cndmask_b32 v33, v9, v2, s3 :: v_dual_cndmask_b32 v9, v9, v2, s5
    dd 0xbf870213    ; 01724: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd5010017, 0x00022eff, 0x80000001    ; 01728: v_cndmask_b32_e64 v23, 0x80000001, v23, s0
    dd 0xd5010018, 0x001e30ff, 0x80000001    ; 01734: v_cndmask_b32_e64 v24, 0x80000001, v24, s7
    dd 0xbf870004    ; 01740: s_delay_alu instid0(VALU_DEP_4)
    dd 0x7c221f1f    ; 01744: v_cmp_lt_f32_e32 vcc_lo, v31, v15
    dd 0xd4110000, 0x0202151f    ; 01748: v_cmp_lt_f32_e64 s0, v31, v10
    dd 0xd4110006, 0x0202191f    ; 01750: v_cmp_lt_f32_e64 s6, v31, v12
    dd 0xcf249117, 0x01100117, 0x2202101f    ; 01758: v_dual_cndmask_b32 v31, v23, v16, s1 :: v_dual_cndmask_b32 v34, v23, v16, s2
    dd 0xcf249117, 0x03100117, 0x17051023    ; 01764: v_dual_cndmask_b32 v35, v23, v16, s3 :: v_dual_cndmask_b32 v23, v23, v16, s5
    dd 0xcf249118, 0x01110118, 0x25021124    ; 01770: v_dual_cndmask_b32 v36, v24, v17, s1 :: v_dual_cndmask_b32 v37, v24, v17, s2
    dd 0xcf249118, 0x03110118, 0x18051126    ; 0177c: v_dual_cndmask_b32 v38, v24, v17, s3 :: v_dual_cndmask_b32 v24, v24, v17, s5
    dd 0xd4110007, 0x02022520    ; 01788: v_cmp_lt_f32_e64 s7, v32, v18
    dd 0xd4110008, 0x02021b20    ; 01790: v_cmp_lt_f32_e64 s8, v32, v13
    dd 0xd4110009, 0x02022920    ; 01798: v_cmp_lt_f32_e64 s9, v32, v20
    dd 0xd411000a, 0x02022720    ; 017a0: v_cmp_lt_f32_e64 s10, v32, v19
    dd 0xd411000b, 0x02022b20    ; 017a8: v_cmp_lt_f32_e64 s11, v32, v21
    dd 0xd411000c, 0x02022d20    ; 017b0: v_cmp_lt_f32_e64 s12, v32, v22
    dd 0xd5207c19, 0x01aa331a    ; 017b8: v_add_co_ci_u32_e64 v25, null, v26, v25, vcc_lo
    dd 0x7c221f1f    ; 017c0: v_cmp_lt_f32_e32 vcc_lo, v31, v15
    dd 0xd411000d, 0x02021f24    ; 017c4: v_cmp_lt_f32_e64 s13, v36, v15
    dd 0xd501000f, 0x00010280    ; 017cc: v_cndmask_b32_e64 v15, 0, 1, s0
    dd 0xd4110000, 0x0202151f    ; 017d4: v_cmp_lt_f32_e64 s0, v31, v10
    dd 0xd411000e, 0x02021524    ; 017dc: v_cmp_lt_f32_e64 s14, v36, v10
    dd 0xd411000f, 0x0202191f    ; 017e4: v_cmp_lt_f32_e64 s15, v31, v12
    dd 0xd4110010, 0x02021924    ; 017ec: v_cmp_lt_f32_e64 s16, v36, v12
    dd 0xd501000a, 0x001d0280    ; 017f4: v_cndmask_b32_e64 v10, 0, 1, s7
    dd 0xd4110007, 0x02022522    ; 017fc: v_cmp_lt_f32_e64 s7, v34, v18
    dd 0xd4110011, 0x02022525    ; 01804: v_cmp_lt_f32_e64 s17, v37, v18
    dd 0xd4110012, 0x02021b22    ; 0180c: v_cmp_lt_f32_e64 s18, v34, v13
    dd 0xd4110013, 0x02021b25    ; 01814: v_cmp_lt_f32_e64 s19, v37, v13
    dd 0xd501000c, 0x00250280    ; 0181c: v_cndmask_b32_e64 v12, 0, 1, s9
    dd 0xd4110009, 0x02022922    ; 01824: v_cmp_lt_f32_e64 s9, v34, v20
    dd 0xd4110014, 0x02022925    ; 0182c: v_cmp_lt_f32_e64 s20, v37, v20
    dd 0xd4110015, 0x02022722    ; 01834: v_cmp_lt_f32_e64 s21, v34, v19
    dd 0xd4110016, 0x02022725    ; 0183c: v_cmp_lt_f32_e64 s22, v37, v19
    dd 0xd501000d, 0x002d0280    ; 01844: v_cndmask_b32_e64 v13, 0, 1, s11
    dd 0xd411000b, 0x02022b22    ; 0184c: v_cmp_lt_f32_e64 s11, v34, v21
    dd 0xd4110017, 0x02022b25    ; 01854: v_cmp_lt_f32_e64 s23, v37, v21
    dd 0xd4110018, 0x02022d22    ; 0185c: v_cmp_lt_f32_e64 s24, v34, v22
    dd 0xd4110019, 0x02022d25    ; 01864: v_cmp_lt_f32_e64 s25, v37, v22
    dd 0xd5207c12, 0x01aa371c    ; 0186c: v_add_co_ci_u32_e64 v18, null, v28, v27, vcc_lo
    dd 0xd5207c13, 0x00363d1d    ; 01874: v_add_co_ci_u32_e64 v19, null, v29, v30, s13
    dd 0xd5010014, 0x00010280    ; 0187c: v_cndmask_b32_e64 v20, 0, 1, s0
    dd 0xd5010015, 0x00390280    ; 01884: v_cndmask_b32_e64 v21, 0, 1, s14
    dd 0xd5207c0f, 0x001a1f19    ; 0188c: v_add_co_ci_u32_e64 v15, null, v25, v15, s6
    dd 0xd5010016, 0x001d0280    ; 01894: v_cndmask_b32_e64 v22, 0, 1, s7
    dd 0xd5010019, 0x00450280    ; 0189c: v_cndmask_b32_e64 v25, 0, 1, s17
    dd 0xd501001a, 0x00250280    ; 018a4: v_cndmask_b32_e64 v26, 0, 1, s9
    dd 0xd501001b, 0x00510280    ; 018ac: v_cndmask_b32_e64 v27, 0, 1, s20
    dd 0xd501001c, 0x002d0280    ; 018b4: v_cndmask_b32_e64 v28, 0, 1, s11
    dd 0xd501001d, 0x005d0280    ; 018bc: v_cndmask_b32_e64 v29, 0, 1, s23
    dd 0xd5207c12, 0x003e2912    ; 018c4: v_add_co_ci_u32_e64 v18, null, v18, v20, s15
    dd 0xd5207c13, 0x00422b13    ; 018cc: v_add_co_ci_u32_e64 v19, null, v19, v21, s16
    dd 0xd5207c0a, 0x0022150f    ; 018d4: v_add_co_ci_u32_e64 v10, null, v15, v10, s8
    dd 0xbf870193    ; 018dc: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd5207c0f, 0x004a2d12    ; 018e0: v_add_co_ci_u32_e64 v15, null, v18, v22, s18
    dd 0xd5207c12, 0x004e3313    ; 018e8: v_add_co_ci_u32_e64 v18, null, v19, v25, s19
    dd 0xbf870193    ; 018f0: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd5207c0a, 0x002a190a    ; 018f4: v_add_co_ci_u32_e64 v10, null, v10, v12, s10
    dd 0xd5207c0c, 0x0056350f    ; 018fc: v_add_co_ci_u32_e64 v12, null, v15, v26, s21
    dd 0xbf870193    ; 01904: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd5207c0f, 0x005a3712    ; 01908: v_add_co_ci_u32_e64 v15, null, v18, v27, s22
    dd 0xd5207c0a, 0x00321b0a    ; 01910: v_add_co_ci_u32_e64 v10, null, v10, v13, s12
    dd 0xbf870193    ; 01918: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd5207c0c, 0x0062390c    ; 0191c: v_add_co_ci_u32_e64 v12, null, v12, v28, s24
    dd 0xd5207c0d, 0x00663b0f    ; 01924: v_add_co_ci_u32_e64 v13, null, v15, v29, s25
    dd 0x7e1e02fa, 0xff016402    ; 0192c: v_mov_b32_dpp v15, v2 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0x7e2402fa, 0xff016410    ; 01934: v_mov_b32_dpp v18, v16 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0x7e2602fa, 0xff016411    ; 0193c: v_mov_b32_dpp v19, v17 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0x7e2802fa, 0xff016502    ; 01944: v_mov_b32_dpp v20, v2 row_xmask:5 row_mask:0xf bank_mask:0xf
    dd 0x7e2a02fa, 0xff016510    ; 0194c: v_mov_b32_dpp v21, v16 row_xmask:5 row_mask:0xf bank_mask:0xf
    dd 0x7e2c02fa, 0xff016511    ; 01954: v_mov_b32_dpp v22, v17 row_xmask:5 row_mask:0xf bank_mask:0xf
    dd 0x7e3202fa, 0xff016602    ; 0195c: v_mov_b32_dpp v25, v2 row_xmask:6 row_mask:0xf bank_mask:0xf
    dd 0x7e3402fa, 0xff016610    ; 01964: v_mov_b32_dpp v26, v16 row_xmask:6 row_mask:0xf bank_mask:0xf
    dd 0x7e3602fa, 0xff016611    ; 0196c: v_mov_b32_dpp v27, v17 row_xmask:6 row_mask:0xf bank_mask:0xf
    dd 0x7e3802fa, 0xff016702    ; 01974: v_mov_b32_dpp v28, v2 row_xmask:7 row_mask:0xf bank_mask:0xf
    dd 0x7e3a02fa, 0xff016710    ; 0197c: v_mov_b32_dpp v29, v16 row_xmask:7 row_mask:0xf bank_mask:0xf
    dd 0x7e3c02fa, 0xff016711    ; 01984: v_mov_b32_dpp v30, v17 row_xmask:7 row_mask:0xf bank_mask:0xf
    dd 0x7c221f21    ; 0198c: v_cmp_lt_f32_e32 vcc_lo, v33, v15
    dd 0xd4110000, 0x02021f23    ; 01990: v_cmp_lt_f32_e64 s0, v35, v15
    dd 0xd4110006, 0x02021f26    ; 01998: v_cmp_lt_f32_e64 s6, v38, v15
    dd 0xd4110007, 0x02022521    ; 019a0: v_cmp_lt_f32_e64 s7, v33, v18
    dd 0xd4110008, 0x02022523    ; 019a8: v_cmp_lt_f32_e64 s8, v35, v18
    dd 0xd4110009, 0x02022526    ; 019b0: v_cmp_lt_f32_e64 s9, v38, v18
    dd 0xd411000a, 0x02022721    ; 019b8: v_cmp_lt_f32_e64 s10, v33, v19
    dd 0xd411000b, 0x02022723    ; 019c0: v_cmp_lt_f32_e64 s11, v35, v19
    dd 0xd411000c, 0x02022726    ; 019c8: v_cmp_lt_f32_e64 s12, v38, v19
    dd 0xd411000d, 0x02022921    ; 019d0: v_cmp_lt_f32_e64 s13, v33, v20
    dd 0xd411000e, 0x02022923    ; 019d8: v_cmp_lt_f32_e64 s14, v35, v20
    dd 0xd411000f, 0x02022926    ; 019e0: v_cmp_lt_f32_e64 s15, v38, v20
    dd 0xd4110010, 0x02022b21    ; 019e8: v_cmp_lt_f32_e64 s16, v33, v21
    dd 0xd4110011, 0x02022b23    ; 019f0: v_cmp_lt_f32_e64 s17, v35, v21
    dd 0xd4110012, 0x02022b26    ; 019f8: v_cmp_lt_f32_e64 s18, v38, v21
    dd 0xd4110013, 0x02022d21    ; 01a00: v_cmp_lt_f32_e64 s19, v33, v22
    dd 0xd4110014, 0x02022d23    ; 01a08: v_cmp_lt_f32_e64 s20, v35, v22
    dd 0xd4110015, 0x02022d26    ; 01a10: v_cmp_lt_f32_e64 s21, v38, v22
    dd 0xd4110016, 0x02023321    ; 01a18: v_cmp_lt_f32_e64 s22, v33, v25
    dd 0xd4110017, 0x02023323    ; 01a20: v_cmp_lt_f32_e64 s23, v35, v25
    dd 0xd4110018, 0x02023326    ; 01a28: v_cmp_lt_f32_e64 s24, v38, v25
    dd 0xd4110019, 0x02023521    ; 01a30: v_cmp_lt_f32_e64 s25, v33, v26
    dd 0xd411001a, 0x02023523    ; 01a38: v_cmp_lt_f32_e64 s26, v35, v26
    dd 0xd411001b, 0x02023526    ; 01a40: v_cmp_lt_f32_e64 s27, v38, v26
    dd 0xd411001c, 0x02023721    ; 01a48: v_cmp_lt_f32_e64 s28, v33, v27
    dd 0xd411001d, 0x02023723    ; 01a50: v_cmp_lt_f32_e64 s29, v35, v27
    dd 0xd411001e, 0x02023726    ; 01a58: v_cmp_lt_f32_e64 s30, v38, v27
    dd 0xd411001f, 0x02023921    ; 01a60: v_cmp_lt_f32_e64 s31, v33, v28
    dd 0xd4110021, 0x02023923    ; 01a68: v_cmp_lt_f32_e64 s33, v35, v28
    dd 0xd4110022, 0x02023926    ; 01a70: v_cmp_lt_f32_e64 s34, v38, v28
    dd 0xd4110023, 0x02023b21    ; 01a78: v_cmp_lt_f32_e64 s35, v33, v29
    dd 0xd4110024, 0x02023b23    ; 01a80: v_cmp_lt_f32_e64 s36, v35, v29
    dd 0xd4110025, 0x02023b26    ; 01a88: v_cmp_lt_f32_e64 s37, v38, v29
    dd 0xd4110026, 0x02023d21    ; 01a90: v_cmp_lt_f32_e64 s38, v33, v30
    dd 0xd4110027, 0x02023d23    ; 01a98: v_cmp_lt_f32_e64 s39, v35, v30
    dd 0xd4110028, 0x02023d26    ; 01aa0: v_cmp_lt_f32_e64 s40, v38, v30
    dd 0xd501000f, 0x01a90280    ; 01aa8: v_cndmask_b32_e64 v15, 0, 1, vcc_lo
    dd 0xd5010012, 0x00010280    ; 01ab0: v_cndmask_b32_e64 v18, 0, 1, s0
    dd 0xd5010013, 0x00190280    ; 01ab8: v_cndmask_b32_e64 v19, 0, 1, s6
    dd 0xd5010014, 0x00290280    ; 01ac0: v_cndmask_b32_e64 v20, 0, 1, s10
    dd 0xd5010015, 0x002d0280    ; 01ac8: v_cndmask_b32_e64 v21, 0, 1, s11
    dd 0xd5010016, 0x00310280    ; 01ad0: v_cndmask_b32_e64 v22, 0, 1, s12
    dd 0xd5010019, 0x00410280    ; 01ad8: v_cndmask_b32_e64 v25, 0, 1, s16
    dd 0xd501001a, 0x00450280    ; 01ae0: v_cndmask_b32_e64 v26, 0, 1, s17
    dd 0xd501001b, 0x00490280    ; 01ae8: v_cndmask_b32_e64 v27, 0, 1, s18
    dd 0xd501001c, 0x00590280    ; 01af0: v_cndmask_b32_e64 v28, 0, 1, s22
    dd 0xd501001d, 0x005d0280    ; 01af8: v_cndmask_b32_e64 v29, 0, 1, s23
    dd 0xd501001e, 0x00610280    ; 01b00: v_cndmask_b32_e64 v30, 0, 1, s24
    dd 0xd501001f, 0x00710280    ; 01b08: v_cndmask_b32_e64 v31, 0, 1, s28
    dd 0xd5010020, 0x00750280    ; 01b10: v_cndmask_b32_e64 v32, 0, 1, s29
    dd 0xd5010021, 0x00790280    ; 01b18: v_cndmask_b32_e64 v33, 0, 1, s30
    dd 0xd5010022, 0x008d0280    ; 01b20: v_cndmask_b32_e64 v34, 0, 1, s35
    dd 0xd5010023, 0x00910280    ; 01b28: v_cndmask_b32_e64 v35, 0, 1, s36
    dd 0xd5010024, 0x00950280    ; 01b30: v_cndmask_b32_e64 v36, 0, 1, s37
    dd 0xd5207c0a, 0x001e1f0a    ; 01b38: v_add_co_ci_u32_e64 v10, null, v10, v15, s7
    dd 0xd5207c0c, 0x0022250c    ; 01b40: v_add_co_ci_u32_e64 v12, null, v12, v18, s8
    dd 0xd5207c0d, 0x0026270d    ; 01b48: v_add_co_ci_u32_e64 v13, null, v13, v19, s9
    dd 0xbf870193    ; 01b50: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd5207c0a, 0x0036290a    ; 01b54: v_add_co_ci_u32_e64 v10, null, v10, v20, s13
    dd 0xd5207c0c, 0x003a2b0c    ; 01b5c: v_add_co_ci_u32_e64 v12, null, v12, v21, s14
    dd 0xbf870193    ; 01b64: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd5207c0d, 0x003e2d0d    ; 01b68: v_add_co_ci_u32_e64 v13, null, v13, v22, s15
    dd 0xd5207c0a, 0x004e330a    ; 01b70: v_add_co_ci_u32_e64 v10, null, v10, v25, s19
    dd 0xbf870193    ; 01b78: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd5207c0c, 0x0052350c    ; 01b7c: v_add_co_ci_u32_e64 v12, null, v12, v26, s20
    dd 0xd5207c0d, 0x0056370d    ; 01b84: v_add_co_ci_u32_e64 v13, null, v13, v27, s21
    dd 0xbf870193    ; 01b8c: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd5207c0a, 0x0066390a    ; 01b90: v_add_co_ci_u32_e64 v10, null, v10, v28, s25
    dd 0xd5207c0c, 0x006a3b0c    ; 01b98: v_add_co_ci_u32_e64 v12, null, v12, v29, s26
    dd 0xbf870193    ; 01ba0: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd5207c0d, 0x006e3d0d    ; 01ba4: v_add_co_ci_u32_e64 v13, null, v13, v30, s27
    dd 0xd5207c0a, 0x007e3f0a    ; 01bac: v_add_co_ci_u32_e64 v10, null, v10, v31, s31
    dd 0xbf870193    ; 01bb4: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd5207c0c, 0x0086410c    ; 01bb8: v_add_co_ci_u32_e64 v12, null, v12, v32, s33
    dd 0xd5207c0d, 0x008a430d    ; 01bc0: v_add_co_ci_u32_e64 v13, null, v13, v33, s34
    dd 0xbf870193    ; 01bc8: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd5207c0a, 0x009a450a    ; 01bcc: v_add_co_ci_u32_e64 v10, null, v10, v34, s38
    dd 0xd5207c0c, 0x009e470c    ; 01bd4: v_add_co_ci_u32_e64 v12, null, v12, v35, s39
    dd 0xbf870003    ; 01bdc: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd5207c0d, 0x00a2490d    ; 01be0: v_add_co_ci_u32_e64 v13, null, v13, v36, s40
    dd 0x7e1e02fa, 0xff016802    ; 01be8: v_mov_b32_dpp v15, v2 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0x7e2402fa, 0xff016810    ; 01bf0: v_mov_b32_dpp v18, v16 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0x7e2602fa, 0xff016811    ; 01bf8: v_mov_b32_dpp v19, v17 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0x7e2802fa, 0xff016902    ; 01c00: v_mov_b32_dpp v20, v2 row_xmask:9 row_mask:0xf bank_mask:0xf
    dd 0x7e2a02fa, 0xff016910    ; 01c08: v_mov_b32_dpp v21, v16 row_xmask:9 row_mask:0xf bank_mask:0xf
    dd 0x7e2c02fa, 0xff016911    ; 01c10: v_mov_b32_dpp v22, v17 row_xmask:9 row_mask:0xf bank_mask:0xf
    dd 0x7e3202fa, 0xff016a02    ; 01c18: v_mov_b32_dpp v25, v2 row_xmask:10 row_mask:0xf bank_mask:0xf
    dd 0x7e3402fa, 0xff016a10    ; 01c20: v_mov_b32_dpp v26, v16 row_xmask:10 row_mask:0xf bank_mask:0xf
    dd 0x7e3602fa, 0xff016a11    ; 01c28: v_mov_b32_dpp v27, v17 row_xmask:10 row_mask:0xf bank_mask:0xf
    dd 0x7e3802fa, 0xff016b02    ; 01c30: v_mov_b32_dpp v28, v2 row_xmask:11 row_mask:0xf bank_mask:0xf
    dd 0x7e3a02fa, 0xff016b10    ; 01c38: v_mov_b32_dpp v29, v16 row_xmask:11 row_mask:0xf bank_mask:0xf
    dd 0x7e3c02fa, 0xff016b11    ; 01c40: v_mov_b32_dpp v30, v17 row_xmask:11 row_mask:0xf bank_mask:0xf
    dd 0x7c221f09    ; 01c48: v_cmp_lt_f32_e32 vcc_lo, v9, v15
    dd 0xd4110000, 0x02021f17    ; 01c4c: v_cmp_lt_f32_e64 s0, v23, v15
    dd 0xd4110006, 0x02021f18    ; 01c54: v_cmp_lt_f32_e64 s6, v24, v15
    dd 0xd4110007, 0x02022509    ; 01c5c: v_cmp_lt_f32_e64 s7, v9, v18
    dd 0xd4110008, 0x02022517    ; 01c64: v_cmp_lt_f32_e64 s8, v23, v18
    dd 0xd4110009, 0x02022518    ; 01c6c: v_cmp_lt_f32_e64 s9, v24, v18
    dd 0xd411000a, 0x02022709    ; 01c74: v_cmp_lt_f32_e64 s10, v9, v19
    dd 0xd411000b, 0x02022717    ; 01c7c: v_cmp_lt_f32_e64 s11, v23, v19
    dd 0xd411000c, 0x02022718    ; 01c84: v_cmp_lt_f32_e64 s12, v24, v19
    dd 0xd411000d, 0x02022909    ; 01c8c: v_cmp_lt_f32_e64 s13, v9, v20
    dd 0xd411000e, 0x02022917    ; 01c94: v_cmp_lt_f32_e64 s14, v23, v20
    dd 0xd411000f, 0x02022918    ; 01c9c: v_cmp_lt_f32_e64 s15, v24, v20
    dd 0xd4110010, 0x02022b09    ; 01ca4: v_cmp_lt_f32_e64 s16, v9, v21
    dd 0xd4110011, 0x02022b17    ; 01cac: v_cmp_lt_f32_e64 s17, v23, v21
    dd 0xd4110012, 0x02022b18    ; 01cb4: v_cmp_lt_f32_e64 s18, v24, v21
    dd 0xd4110013, 0x02022d09    ; 01cbc: v_cmp_lt_f32_e64 s19, v9, v22
    dd 0xd4110014, 0x02022d17    ; 01cc4: v_cmp_lt_f32_e64 s20, v23, v22
    dd 0xd4110015, 0x02022d18    ; 01ccc: v_cmp_lt_f32_e64 s21, v24, v22
    dd 0xd4110016, 0x02023309    ; 01cd4: v_cmp_lt_f32_e64 s22, v9, v25
    dd 0xd4110017, 0x02023317    ; 01cdc: v_cmp_lt_f32_e64 s23, v23, v25
    dd 0xd4110018, 0x02023318    ; 01ce4: v_cmp_lt_f32_e64 s24, v24, v25
    dd 0xd4110019, 0x02023509    ; 01cec: v_cmp_lt_f32_e64 s25, v9, v26
    dd 0xd411001a, 0x02023517    ; 01cf4: v_cmp_lt_f32_e64 s26, v23, v26
    dd 0xd411001b, 0x02023518    ; 01cfc: v_cmp_lt_f32_e64 s27, v24, v26
    dd 0xd411001c, 0x02023709    ; 01d04: v_cmp_lt_f32_e64 s28, v9, v27
    dd 0xd411001d, 0x02023717    ; 01d0c: v_cmp_lt_f32_e64 s29, v23, v27
    dd 0xd411001e, 0x02023718    ; 01d14: v_cmp_lt_f32_e64 s30, v24, v27
    dd 0xd411001f, 0x02023909    ; 01d1c: v_cmp_lt_f32_e64 s31, v9, v28
    dd 0xd4110021, 0x02023917    ; 01d24: v_cmp_lt_f32_e64 s33, v23, v28
    dd 0xd4110022, 0x02023918    ; 01d2c: v_cmp_lt_f32_e64 s34, v24, v28
    dd 0xd4110023, 0x02023b09    ; 01d34: v_cmp_lt_f32_e64 s35, v9, v29
    dd 0xd4110024, 0x02023b17    ; 01d3c: v_cmp_lt_f32_e64 s36, v23, v29
    dd 0xd4110025, 0x02023b18    ; 01d44: v_cmp_lt_f32_e64 s37, v24, v29
    dd 0xd4110026, 0x02023d09    ; 01d4c: v_cmp_lt_f32_e64 s38, v9, v30
    dd 0xd4110027, 0x02023d17    ; 01d54: v_cmp_lt_f32_e64 s39, v23, v30
    dd 0xd4110028, 0x02023d18    ; 01d5c: v_cmp_lt_f32_e64 s40, v24, v30
    dd 0xd501000f, 0x01a90280    ; 01d64: v_cndmask_b32_e64 v15, 0, 1, vcc_lo
    dd 0xd5010012, 0x00010280    ; 01d6c: v_cndmask_b32_e64 v18, 0, 1, s0
    dd 0xd5010013, 0x00190280    ; 01d74: v_cndmask_b32_e64 v19, 0, 1, s6
    dd 0xd5010014, 0x00290280    ; 01d7c: v_cndmask_b32_e64 v20, 0, 1, s10
    dd 0xd5010015, 0x002d0280    ; 01d84: v_cndmask_b32_e64 v21, 0, 1, s11
    dd 0xd5010016, 0x00310280    ; 01d8c: v_cndmask_b32_e64 v22, 0, 1, s12
    dd 0xd5010019, 0x00410280    ; 01d94: v_cndmask_b32_e64 v25, 0, 1, s16
    dd 0xd501001a, 0x00450280    ; 01d9c: v_cndmask_b32_e64 v26, 0, 1, s17
    dd 0xd501001b, 0x00490280    ; 01da4: v_cndmask_b32_e64 v27, 0, 1, s18
    dd 0xd501001c, 0x00590280    ; 01dac: v_cndmask_b32_e64 v28, 0, 1, s22
    dd 0xd501001d, 0x005d0280    ; 01db4: v_cndmask_b32_e64 v29, 0, 1, s23
    dd 0xd501001e, 0x00610280    ; 01dbc: v_cndmask_b32_e64 v30, 0, 1, s24
    dd 0xd501001f, 0x00710280    ; 01dc4: v_cndmask_b32_e64 v31, 0, 1, s28
    dd 0xd5010020, 0x00750280    ; 01dcc: v_cndmask_b32_e64 v32, 0, 1, s29
    dd 0xd5010021, 0x00790280    ; 01dd4: v_cndmask_b32_e64 v33, 0, 1, s30
    dd 0xd5010022, 0x008d0280    ; 01ddc: v_cndmask_b32_e64 v34, 0, 1, s35
    dd 0xd5010023, 0x00910280    ; 01de4: v_cndmask_b32_e64 v35, 0, 1, s36
    dd 0xd5010024, 0x00950280    ; 01dec: v_cndmask_b32_e64 v36, 0, 1, s37
    dd 0xd5207c0a, 0x001e1f0a    ; 01df4: v_add_co_ci_u32_e64 v10, null, v10, v15, s7
    dd 0xd5207c0c, 0x0022250c    ; 01dfc: v_add_co_ci_u32_e64 v12, null, v12, v18, s8
    dd 0xd5207c0d, 0x0026270d    ; 01e04: v_add_co_ci_u32_e64 v13, null, v13, v19, s9
    dd 0xbf870193    ; 01e0c: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd5207c0a, 0x0036290a    ; 01e10: v_add_co_ci_u32_e64 v10, null, v10, v20, s13
    dd 0xd5207c0c, 0x003a2b0c    ; 01e18: v_add_co_ci_u32_e64 v12, null, v12, v21, s14
    dd 0xbf870193    ; 01e20: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd5207c0d, 0x003e2d0d    ; 01e24: v_add_co_ci_u32_e64 v13, null, v13, v22, s15
    dd 0xd5207c0a, 0x004e330a    ; 01e2c: v_add_co_ci_u32_e64 v10, null, v10, v25, s19
    dd 0xbf870193    ; 01e34: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd5207c0c, 0x0052350c    ; 01e38: v_add_co_ci_u32_e64 v12, null, v12, v26, s20
    dd 0xd5207c0d, 0x0056370d    ; 01e40: v_add_co_ci_u32_e64 v13, null, v13, v27, s21
    dd 0xbf870193    ; 01e48: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd5207c0a, 0x0066390a    ; 01e4c: v_add_co_ci_u32_e64 v10, null, v10, v28, s25
    dd 0xd5207c0c, 0x006a3b0c    ; 01e54: v_add_co_ci_u32_e64 v12, null, v12, v29, s26
    dd 0xbf870193    ; 01e5c: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd5207c0d, 0x006e3d0d    ; 01e60: v_add_co_ci_u32_e64 v13, null, v13, v30, s27
    dd 0xd5207c0a, 0x007e3f0a    ; 01e68: v_add_co_ci_u32_e64 v10, null, v10, v31, s31
    dd 0xbf870193    ; 01e70: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd5207c0c, 0x0086410c    ; 01e74: v_add_co_ci_u32_e64 v12, null, v12, v32, s33
    dd 0xd5207c0d, 0x008a430d    ; 01e7c: v_add_co_ci_u32_e64 v13, null, v13, v33, s34
    dd 0xbf870193    ; 01e84: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd5207c0a, 0x009a450a    ; 01e88: v_add_co_ci_u32_e64 v10, null, v10, v34, s38
    dd 0xd5207c0c, 0x009e470c    ; 01e90: v_add_co_ci_u32_e64 v12, null, v12, v35, s39
    dd 0xbf870003    ; 01e98: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd5207c0d, 0x00a2490d    ; 01e9c: v_add_co_ci_u32_e64 v13, null, v13, v36, s40
    dd 0x7e1e02fa, 0xff016c02    ; 01ea4: v_mov_b32_dpp v15, v2 row_xmask:12 row_mask:0xf bank_mask:0xf
    dd 0x7e2402fa, 0xff016c10    ; 01eac: v_mov_b32_dpp v18, v16 row_xmask:12 row_mask:0xf bank_mask:0xf
    dd 0x7e2602fa, 0xff016c11    ; 01eb4: v_mov_b32_dpp v19, v17 row_xmask:12 row_mask:0xf bank_mask:0xf
    dd 0x7e2802fa, 0xff016d02    ; 01ebc: v_mov_b32_dpp v20, v2 row_xmask:13 row_mask:0xf bank_mask:0xf
    dd 0x7e2a02fa, 0xff016d10    ; 01ec4: v_mov_b32_dpp v21, v16 row_xmask:13 row_mask:0xf bank_mask:0xf
    dd 0x7e2c02fa, 0xff016d11    ; 01ecc: v_mov_b32_dpp v22, v17 row_xmask:13 row_mask:0xf bank_mask:0xf
    dd 0x7e3202fa, 0xff016e02    ; 01ed4: v_mov_b32_dpp v25, v2 row_xmask:14 row_mask:0xf bank_mask:0xf
    dd 0x7e3402fa, 0xff016e10    ; 01edc: v_mov_b32_dpp v26, v16 row_xmask:14 row_mask:0xf bank_mask:0xf
    dd 0x7e3602fa, 0xff016e11    ; 01ee4: v_mov_b32_dpp v27, v17 row_xmask:14 row_mask:0xf bank_mask:0xf
    dd 0x7e3802fa, 0xff016f02    ; 01eec: v_mov_b32_dpp v28, v2 row_xmask:15 row_mask:0xf bank_mask:0xf
    dd 0x7e3a02fa, 0xff016f10    ; 01ef4: v_mov_b32_dpp v29, v16 row_xmask:15 row_mask:0xf bank_mask:0xf
    dd 0x7e3c02fa, 0xff016f11    ; 01efc: v_mov_b32_dpp v30, v17 row_xmask:15 row_mask:0xf bank_mask:0xf
    dd 0x7c221f09    ; 01f04: v_cmp_lt_f32_e32 vcc_lo, v9, v15
    dd 0xd4110000, 0x02021f17    ; 01f08: v_cmp_lt_f32_e64 s0, v23, v15
    dd 0xd4110006, 0x02021f18    ; 01f10: v_cmp_lt_f32_e64 s6, v24, v15
    dd 0xd4110007, 0x02022509    ; 01f18: v_cmp_lt_f32_e64 s7, v9, v18
    dd 0xd4110008, 0x02022517    ; 01f20: v_cmp_lt_f32_e64 s8, v23, v18
    dd 0xd4110009, 0x02022518    ; 01f28: v_cmp_lt_f32_e64 s9, v24, v18
    dd 0xd411000a, 0x02022709    ; 01f30: v_cmp_lt_f32_e64 s10, v9, v19
    dd 0xd411000b, 0x02022717    ; 01f38: v_cmp_lt_f32_e64 s11, v23, v19
    dd 0xd411000c, 0x02022718    ; 01f40: v_cmp_lt_f32_e64 s12, v24, v19
    dd 0xd411000d, 0x02022909    ; 01f48: v_cmp_lt_f32_e64 s13, v9, v20
    dd 0xd411000e, 0x02022917    ; 01f50: v_cmp_lt_f32_e64 s14, v23, v20
    dd 0xd411000f, 0x02022918    ; 01f58: v_cmp_lt_f32_e64 s15, v24, v20
    dd 0xd4110010, 0x02022b09    ; 01f60: v_cmp_lt_f32_e64 s16, v9, v21
    dd 0xd4110011, 0x02022b17    ; 01f68: v_cmp_lt_f32_e64 s17, v23, v21
    dd 0xd4110012, 0x02022b18    ; 01f70: v_cmp_lt_f32_e64 s18, v24, v21
    dd 0xd4110013, 0x02022d09    ; 01f78: v_cmp_lt_f32_e64 s19, v9, v22
    dd 0xd4110014, 0x02022d17    ; 01f80: v_cmp_lt_f32_e64 s20, v23, v22
    dd 0xd4110015, 0x02022d18    ; 01f88: v_cmp_lt_f32_e64 s21, v24, v22
    dd 0xd4110016, 0x02023309    ; 01f90: v_cmp_lt_f32_e64 s22, v9, v25
    dd 0xd4110017, 0x02023317    ; 01f98: v_cmp_lt_f32_e64 s23, v23, v25
    dd 0xd4110018, 0x02023318    ; 01fa0: v_cmp_lt_f32_e64 s24, v24, v25
    dd 0xd4110019, 0x02023509    ; 01fa8: v_cmp_lt_f32_e64 s25, v9, v26
    dd 0xd411001a, 0x02023517    ; 01fb0: v_cmp_lt_f32_e64 s26, v23, v26
    dd 0xd411001b, 0x02023518    ; 01fb8: v_cmp_lt_f32_e64 s27, v24, v26
    dd 0xd411001c, 0x02023709    ; 01fc0: v_cmp_lt_f32_e64 s28, v9, v27
    dd 0xd411001d, 0x02023717    ; 01fc8: v_cmp_lt_f32_e64 s29, v23, v27
    dd 0xd411001e, 0x02023718    ; 01fd0: v_cmp_lt_f32_e64 s30, v24, v27
    dd 0xd411001f, 0x02023909    ; 01fd8: v_cmp_lt_f32_e64 s31, v9, v28
    dd 0xd4110021, 0x02023917    ; 01fe0: v_cmp_lt_f32_e64 s33, v23, v28
    dd 0xd4110022, 0x02023918    ; 01fe8: v_cmp_lt_f32_e64 s34, v24, v28
    dd 0xd4110023, 0x02023b09    ; 01ff0: v_cmp_lt_f32_e64 s35, v9, v29
    dd 0xd4110024, 0x02023b17    ; 01ff8: v_cmp_lt_f32_e64 s36, v23, v29
    dd 0xd4110025, 0x02023b18    ; 02000: v_cmp_lt_f32_e64 s37, v24, v29
    dd 0xd4110026, 0x02023d09    ; 02008: v_cmp_lt_f32_e64 s38, v9, v30
    dd 0xd4110027, 0x02023d17    ; 02010: v_cmp_lt_f32_e64 s39, v23, v30
    dd 0xd4110028, 0x02023d18    ; 02018: v_cmp_lt_f32_e64 s40, v24, v30
    dd 0xd5010009, 0x01a90280    ; 02020: v_cndmask_b32_e64 v9, 0, 1, vcc_lo
    dd 0xd501000f, 0x00010280    ; 02028: v_cndmask_b32_e64 v15, 0, 1, s0
    dd 0xd5010012, 0x00190280    ; 02030: v_cndmask_b32_e64 v18, 0, 1, s6
    dd 0xd5010013, 0x00290280    ; 02038: v_cndmask_b32_e64 v19, 0, 1, s10
    dd 0xd5010014, 0x002d0280    ; 02040: v_cndmask_b32_e64 v20, 0, 1, s11
    dd 0xd5010015, 0x00310280    ; 02048: v_cndmask_b32_e64 v21, 0, 1, s12
    dd 0xd5010016, 0x00410280    ; 02050: v_cndmask_b32_e64 v22, 0, 1, s16
    dd 0xd5010017, 0x00450280    ; 02058: v_cndmask_b32_e64 v23, 0, 1, s17
    dd 0xd5010018, 0x00490280    ; 02060: v_cndmask_b32_e64 v24, 0, 1, s18
    dd 0xd5010019, 0x00590280    ; 02068: v_cndmask_b32_e64 v25, 0, 1, s22
    dd 0xd501001a, 0x005d0280    ; 02070: v_cndmask_b32_e64 v26, 0, 1, s23
    dd 0xd501001b, 0x00610280    ; 02078: v_cndmask_b32_e64 v27, 0, 1, s24
    dd 0xd501001c, 0x00710280    ; 02080: v_cndmask_b32_e64 v28, 0, 1, s28
    dd 0xd501001d, 0x00750280    ; 02088: v_cndmask_b32_e64 v29, 0, 1, s29
    dd 0xd501001e, 0x00790280    ; 02090: v_cndmask_b32_e64 v30, 0, 1, s30
    dd 0xd501001f, 0x008d0280    ; 02098: v_cndmask_b32_e64 v31, 0, 1, s35
    dd 0xd5010020, 0x00910280    ; 020a0: v_cndmask_b32_e64 v32, 0, 1, s36
    dd 0xd5010021, 0x00950280    ; 020a8: v_cndmask_b32_e64 v33, 0, 1, s37
    dd 0xd5207c09, 0x001e130a    ; 020b0: v_add_co_ci_u32_e64 v9, null, v10, v9, s7
    dd 0xd5207c0a, 0x00221f0c    ; 020b8: v_add_co_ci_u32_e64 v10, null, v12, v15, s8
    dd 0xd5207c0c, 0x0026250d    ; 020c0: v_add_co_ci_u32_e64 v12, null, v13, v18, s9
    dd 0xbf870193    ; 020c8: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd5207c09, 0x00362709    ; 020cc: v_add_co_ci_u32_e64 v9, null, v9, v19, s13
    dd 0xd5207c0a, 0x003a290a    ; 020d4: v_add_co_ci_u32_e64 v10, null, v10, v20, s14
    dd 0xbf870193    ; 020dc: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd5207c0c, 0x003e2b0c    ; 020e0: v_add_co_ci_u32_e64 v12, null, v12, v21, s15
    dd 0xd5207c09, 0x004e2d09    ; 020e8: v_add_co_ci_u32_e64 v9, null, v9, v22, s19
    dd 0xbf870193    ; 020f0: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd5207c0a, 0x00522f0a    ; 020f4: v_add_co_ci_u32_e64 v10, null, v10, v23, s20
    dd 0xd5207c0c, 0x0056310c    ; 020fc: v_add_co_ci_u32_e64 v12, null, v12, v24, s21
    dd 0xbf870193    ; 02104: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd5207c09, 0x00663309    ; 02108: v_add_co_ci_u32_e64 v9, null, v9, v25, s25
    dd 0xd5207c0a, 0x006a350a    ; 02110: v_add_co_ci_u32_e64 v10, null, v10, v26, s26
    dd 0xbf870193    ; 02118: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd5207c0c, 0x006e370c    ; 0211c: v_add_co_ci_u32_e64 v12, null, v12, v27, s27
    dd 0xd5207c09, 0x007e3909    ; 02124: v_add_co_ci_u32_e64 v9, null, v9, v28, s31
    dd 0xbf870193    ; 0212c: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd5207c0a, 0x00863b0a    ; 02130: v_add_co_ci_u32_e64 v10, null, v10, v29, s33
    dd 0xd5207c0c, 0x008a3d0c    ; 02138: v_add_co_ci_u32_e64 v12, null, v12, v30, s34
    dd 0xbf870193    ; 02140: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd5207c09, 0x009a3f09    ; 02144: v_add_co_ci_u32_e64 v9, null, v9, v31, s38
    dd 0xd5207c0a, 0x009e410a    ; 0214c: v_add_co_ci_u32_e64 v10, null, v10, v32, s39
    dd 0xbf870223    ; 02154: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0xd5207c0c, 0x00a2430c    ; 02158: v_add_co_ci_u32_e64 v12, null, v12, v33, s40
    dd 0x4a1a00ff, 0x00000060    ; 02160: v_add_nc_u32_e32 v13, 0x60, v0
    dd 0x7c981286    ; 02168: v_cmp_gt_u32_e32 vcc_lo, 6, v9
    dd 0xd60b0009, 0x04250d01    ; 0216c: v_mad_u32_u24 v9, v1, 6, v9
    dd 0xd44c0000, 0x02021486    ; 02174: v_cmp_gt_u32_e64 s0, 6, v10
    dd 0xd60b000a, 0x04290d01    ; 0217c: v_mad_u32_u24 v10, v1, 6, v10
    dd 0x4a1e00ff, 0x00000160    ; 02184: v_add_nc_u32_e32 v15, 0x160, v0
    dd 0xd44c0007, 0x02021886    ; 0218c: v_cmp_gt_u32_e64 s7, 6, v12
    dd 0xd60b0012, 0x04310d01    ; 02194: v_mad_u32_u24 v18, v1, 6, v12
    dd 0x4a2600ff, 0x00000260    ; 0219c: v_add_nc_u32_e32 v19, 0x260, v0
    dd 0xd44c0006, 0x020200ff, 0x00000060    ; 021a4: v_cmp_gt_u32_e64 s6, 0x60, v0
    dd 0xcf24910d, 0x6a09010f, 0x0a000a09    ; 021b0: v_dual_cndmask_b32 v9, v13, v9, vcc_lo :: v_dual_cndmask_b32 v10, v15, v10, s0
    dd 0xbf870113    ; 021bc: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcf209110, 0x00000113, 0x1007120c    ; 021c0: v_dual_mov_b32 v12, v16 :: v_dual_cndmask_b32 v16, v19, v18, s7
    dd 0xcf211106, 0x00000084, 0x0900090d    ; 021cc: v_dual_mov_b32 v13, v6 :: v_dual_lshlrev_b32 v9, 4, v9
    dd 0xbf870003    ; 021d8: s_delay_alu instid0(VALU_DEP_3)
    dd 0xca220105, 0x0f0a1484    ; 021dc: v_dual_mov_b32 v15, v5 :: v_dual_lshlrev_b32 v10, 4, v10
    dd 0x9628ff3c, 0x00000180    ; 021e4: s_mul_i32 s40, s60, 0x180
    dd 0x7e0c0311    ; 021ec: v_mov_b32_e32 v6, v17
    dd 0xbf880f9f    ; 021f0: s_wait_alu depctr_va_vdst(0)
    dd 0xdb7c7400, 0x00000209    ; 021f4: ds_store_b128 v9, v[2:5] offset:29696
    dd 0xbf88ff83    ; 021fc: s_wait_alu depctr_vm_vsrc(0)
    dd 0x30042084    ; 02200: v_lshlrev_b32_e32 v2, 4, v16
    dd 0xdb7c7400, 0x00000c0a    ; 02204: ds_store_b128 v10, v[12:15] offset:29696
    dd 0x9608ff42, 0x00000c00    ; 0220c: s_mul_i32 s8, s66, 0xc00
    dd 0x7e120305    ; 02214: v_mov_b32_e32 v9, v5
    dd 0xbf880f9f    ; 02218: s_wait_alu depctr_va_vdst(0)
    dd 0xdb7c7400, 0x00000602    ; 0221c: ds_store_b128 v2, v[6:9] offset:29696
    dd 0xbfc60000    ; 02224: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 02228: s_barrier_signal -1
    dd 0xbf94ffff    ; 0222c: s_barrier_wait 0xffff
    dd 0xbe802006    ; 02230: s_and_saveexec_b32 s0, s6
    dd 0xbfa5001b    ; 02234: s_cbranch_execz 27
    dd 0xbe890029    ; 02238: s_mov_b32 s9, s41
    dd 0x848a8228    ; 0223c: s_lshl_b64 s[10:11], s[40:41], 2
    dd 0xb8490060    ; 02240: s_mulk_i32 s73, 0x60
    dd 0xbf88ff83    ; 02244: s_wait_alu depctr_vm_vsrc(0)
    dd 0x30040084    ; 02248: v_lshlrev_b32_e32 v2, 4, v0
    dd 0xa98a0a32    ; 0224c: s_add_nc_u64 s[10:11], s[50:51], s[10:11]
    dd 0xd6470006, 0x020a0049    ; 02250: v_add_lshl_u32 v6, s73, v0, 2
    dd 0x848c8208    ; 02258: s_lshl_b64 s[12:13], s[8:9], 2
    dd 0xbf881f9f    ; 0225c: s_wait_alu depctr_va_vdst(1)
    dd 0xdbfc7400, 0x02000002    ; 02260: ds_load_b128 v[2:5], v2 offset:29696
    dd 0xa98a0c0a    ; 02268: s_add_nc_u64 s[10:11], s[10:11], s[12:13]
    dd 0x340e0c9f    ; 0226c: v_ashrrev_i32_e32 v7, 31, v6
    dd 0xbf870091    ; 02270: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6520006, 0x00290506    ; 02274: v_lshl_add_u64 v[6:7], v[6:7], 2, s[10:11]
    dd 0x500c0cff, 0x00003000    ; 0227c: v_add_nc_u64_e32 v[6:7], 0x3000, v[6:7]
    dd 0xbfc60000    ; 02284: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 02288: s_wait_alu depctr_va_vdst(0)
    dd 0xbf880f9f    ; 0228c: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x01080000, 0x00000006    ; 02290: global_store_b128 v[6:7], v[2:5], off scope:SCOPE_DEV
    dd 0xbfc50000    ; 0229c: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 022a0: s_wait_alu depctr_vm_vsrc(0)
    dd 0x8c7e007e    ; 022a4: s_or_b32 exec_lo, exec_lo, s0
    dd 0xbfc10000    ; 022a8: s_wait_storecnt 0x0
    dd 0xbe804ec1    ; 022ac: s_barrier_signal -1
    dd 0xd44a0000, 0x02020080    ; 022b0: v_cmp_eq_u32_e64 s0, 0, v0
    dd 0xbf94ffff    ; 022b8: s_barrier_wait 0xffff
    dd 0xbe872000    ; 022bc: s_and_saveexec_b32 s7, s0
    dd 0xbfa50013    ; 022c0: s_cbranch_execz 19
    dd 0xbf88ff83    ; 022c4: s_wait_alu depctr_vm_vsrc(0)
    dd 0xca1000ff, 0x02020042, 0x0004b400    ; 022c8: v_dual_mov_b32 v2, 0x4b400 :: v_dual_mov_b32 v3, s66
    dd 0x8109c143    ; 022d4: s_add_co_i32 s9, s67, -1
    dd 0xbf870009    ; 022d8: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x7e080209    ; 022dc: v_mov_b32_e32 v4, s9
    dd 0xbf880f9f    ; 022e0: s_wait_alu depctr_va_vdst(0)
    dd 0xee0fc034, 0x02190003, 0x00000403    ; 022e4: global_atomic_inc_u32 v3, v3, v4, s[52:53] offset:4 scale_offset th:TH_ATOMIC_RETURN scope:SCOPE_DEV
    dd 0xbfc00000    ; 022f0: s_wait_loadcnt 0x0
    dd 0x7c940609    ; 022f4: v_cmp_eq_u32_e32 vcc_lo, s9, v3
    dd 0xbf88ff83    ; 022f8: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd5010003, 0x01a90280    ; 022fc: v_cndmask_b32_e64 v3, 0, 1, vcc_lo
    dd 0xbf880f9f    ; 02304: s_wait_alu depctr_va_vdst(0)
    dd 0xd8340000, 0x00000302    ; 02308: ds_store_b32 v2, v3
    dd 0x8c7e077e    ; 02310: s_or_b32 exec_lo, exec_lo, s7
    dd 0xbfc60000    ; 02314: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 02318: s_barrier_signal -1
    dd 0xbf88ff83    ; 0231c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e0402ff, 0x0004b400    ; 02320: v_mov_b32_e32 v2, 0x4b400
    dd 0xbf94ffff    ; 02328: s_barrier_wait 0xffff
    dd 0xbf880f9f    ; 0232c: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d80000, 0x02000002    ; 02330: ds_load_b32 v2, v2
    dd 0xbfc60000    ; 02338: s_wait_dscnt 0x0
    dd 0x7c940480    ; 0233c: v_cmp_eq_u32_e32 vcc_lo, 0, v2
    dd 0xbfa428fb    ; 02340: s_cbranch_vccnz 10491
    dd 0xee0ac07c, 0x00040000, 0x00000000    ; 02344: global_inv scope:SCOPE_SE
    dd 0xbfc00000    ; 02350: s_wait_loadcnt 0x0
    dd 0x16040298    ; 02354: v_mul_u32_u24_e32 v2, 24, v1
    dd 0x7e060280    ; 02358: v_mov_b32_e32 v3, 0
    dd 0x160864ff, 0x00000081    ; 0235c: v_mul_u32_u24_e32 v4, 0x81, v50
    dd 0x4a101681    ; 02364: v_add_nc_u32_e32 v8, 1, v11
    dd 0x848a8228    ; 02368: s_lshl_b64 s[10:11], s[40:41], 2
    dd 0xbf88ff83    ; 0236c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd5010002, 0x00120480    ; 02370: v_cndmask_b32_e64 v2, 0, v2, s4
    dd 0xa9c60a32    ; 02378: s_add_nc_u64 s[70:71], s[50:51], s[10:11]
    dd 0x32080888    ; 0237c: v_lshrrev_b32_e32 v4, 8, v4
    dd 0x160a10ab    ; 02380: v_mul_u32_u24_e32 v5, 43, v8
    dd 0xd60b0006, 0x02ad5708    ; 02384: v_mad_u32_u24 v6, v8, 43, 43
    dd 0x30040482    ; 0238c: v_lshlrev_b32_e32 v2, 2, v2
    dd 0x160e08ff, 0x0000005a    ; 02390: v_mul_u32_u24_e32 v7, 0x5a, v4
    dd 0xbf8704a3    ; 02398: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf555088, 0x00050088, 0x05000604    ; 0239c: v_dual_lshrrev_b32 v4, 8, v5 :: v_dual_lshrrev_b32 v5, 8, v6
    dd 0xbe890029    ; 023a8: s_mov_b32 s9, s41
    dd 0x84888208    ; 023ac: s_lshl_b64 s[8:9], s[8:9], 2
    dd 0xbf870111    ; 023b0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x161208ff, 0x0000005a    ; 023b4: v_mul_u32_u24_e32 v9, 0x5a, v4
    dd 0xd60b000c, 0x0421ff05, 0x0000005a    ; 023bc: v_mad_u32_u24 v12, v5, 0x5a, v8
    dd 0xa9880846    ; 023c8: s_add_nc_u64 s[8:9], s[70:71], s[8:9]
    dd 0xbf8700a9    ; 023cc: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x50080408    ; 023d0: v_add_nc_u64_e32 v[4:5], s[8:9], v[2:3]
    dd 0xd6470002, 0x02121707    ; 023d4: v_add_lshl_u32 v2, v7, v11, 4
    dd 0x500c0504    ; 023dc: v_add_nc_u64_e32 v[6:7], v[4:5], v[2:3]
    dd 0xd6470002, 0x020a1109    ; 023e0: v_add_lshl_u32 v2, v9, v8, 2
    dd 0xbf870001    ; 023e8: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd652000a, 0x04110502    ; 023ec: v_lshl_add_u64 v[10:11], v[2:3], 2, v[4:5]
    dd 0xbf881f9f    ; 023f4: s_wait_alu depctr_va_vdst(1)
    dd 0xee05c07c, 0x00000006, 0x00300006    ; 023f8: global_load_b128 v[6:9], v[6:7], off offset:12288
    dd 0xd6460002, 0x0211050c    ; 02404: v_lshl_add_u32 v2, v12, 2, 4
    dd 0xbf880f9f    ; 0240c: s_wait_alu depctr_va_vdst(0)
    dd 0xee05c07c, 0x0000000a, 0x0030000a    ; 02410: global_load_b128 v[10:13], v[10:11], off offset:12288
    dd 0xd6520002, 0x04110502    ; 0241c: v_lshl_add_u64 v[2:3], v[2:3], 2, v[4:5]
    dd 0xbf880f9f    ; 02424: s_wait_alu depctr_va_vdst(0)
    dd 0xee05c07c, 0x00000002, 0x00300002    ; 02428: global_load_b128 v[2:5], v[2:3], off offset:12288
    dd 0xbfc00002    ; 02434: s_wait_loadcnt 0x2
    dd 0x7e2402fa, 0xff016106    ; 02438: v_mov_b32_dpp v18, v6 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0x7e2202fa, 0xff016206    ; 02440: v_mov_b32_dpp v17, v6 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0x7e2002fa, 0xff016306    ; 02448: v_mov_b32_dpp v16, v6 row_xmask:3 row_mask:0xf bank_mask:0xf
    dd 0x7e1e02fa, 0xff016406    ; 02450: v_mov_b32_dpp v15, v6 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0x7e1c02fa, 0xff016506    ; 02458: v_mov_b32_dpp v14, v6 row_xmask:5 row_mask:0xf bank_mask:0xf
    dd 0xbfc00001    ; 02460: s_wait_loadcnt 0x1
    dd 0x7e1a02fa, 0xff016606    ; 02464: v_mov_b32_dpp v13, v6 row_xmask:6 row_mask:0xf bank_mask:0xf
    dd 0x7e1202fa, 0xff016706    ; 0246c: v_mov_b32_dpp v9, v6 row_xmask:7 row_mask:0xf bank_mask:0xf
    dd 0x7e5002fa, 0xff016806    ; 02474: v_mov_b32_dpp v40, v6 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0x7e4e02fa, 0xff016906    ; 0247c: v_mov_b32_dpp v39, v6 row_xmask:9 row_mask:0xf bank_mask:0xf
    dd 0x7e4c02fa, 0xff016a06    ; 02484: v_mov_b32_dpp v38, v6 row_xmask:10 row_mask:0xf bank_mask:0xf
    dd 0x7e4a02fa, 0xff016b06    ; 0248c: v_mov_b32_dpp v37, v6 row_xmask:11 row_mask:0xf bank_mask:0xf
    dd 0x7e4802fa, 0xff016c06    ; 02494: v_mov_b32_dpp v36, v6 row_xmask:12 row_mask:0xf bank_mask:0xf
    dd 0x7e4602fa, 0xff016d06    ; 0249c: v_mov_b32_dpp v35, v6 row_xmask:13 row_mask:0xf bank_mask:0xf
    dd 0x7e4402fa, 0xff016e06    ; 024a4: v_mov_b32_dpp v34, v6 row_xmask:14 row_mask:0xf bank_mask:0xf
    dd 0x7e4202fa, 0xff016f06    ; 024ac: v_mov_b32_dpp v33, v6 row_xmask:15 row_mask:0xf bank_mask:0xf
    dd 0x7e3e02fa, 0xff01610a    ; 024b4: v_mov_b32_dpp v31, v10 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbfc00000    ; 024bc: s_wait_loadcnt 0x0
    dd 0x7e4002fa, 0xff016102    ; 024c0: v_mov_b32_dpp v32, v2 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0x7e3a02fa, 0xff01620a    ; 024c8: v_mov_b32_dpp v29, v10 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0x7e3c02fa, 0xff016202    ; 024d0: v_mov_b32_dpp v30, v2 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0x7e3602fa, 0xff01630a    ; 024d8: v_mov_b32_dpp v27, v10 row_xmask:3 row_mask:0xf bank_mask:0xf
    dd 0x7e3802fa, 0xff016302    ; 024e0: v_mov_b32_dpp v28, v2 row_xmask:3 row_mask:0xf bank_mask:0xf
    dd 0x7e3202fa, 0xff01640a    ; 024e8: v_mov_b32_dpp v25, v10 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0x7e3402fa, 0xff016402    ; 024f0: v_mov_b32_dpp v26, v2 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0x7e2e02fa, 0xff01650a    ; 024f8: v_mov_b32_dpp v23, v10 row_xmask:5 row_mask:0xf bank_mask:0xf
    dd 0x7e3002fa, 0xff016502    ; 02500: v_mov_b32_dpp v24, v2 row_xmask:5 row_mask:0xf bank_mask:0xf
    dd 0x7e2a02fa, 0xff01660a    ; 02508: v_mov_b32_dpp v21, v10 row_xmask:6 row_mask:0xf bank_mask:0xf
    dd 0x7e2c02fa, 0xff016602    ; 02510: v_mov_b32_dpp v22, v2 row_xmask:6 row_mask:0xf bank_mask:0xf
    dd 0x7e2602fa, 0xff01670a    ; 02518: v_mov_b32_dpp v19, v10 row_xmask:7 row_mask:0xf bank_mask:0xf
    dd 0x7e2802fa, 0xff016702    ; 02520: v_mov_b32_dpp v20, v2 row_xmask:7 row_mask:0xf bank_mask:0xf
    dd 0x7e6c02fa, 0xff01680a    ; 02528: v_mov_b32_dpp v54, v10 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0x7e6e02fa, 0xff016802    ; 02530: v_mov_b32_dpp v55, v2 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0x7e6802fa, 0xff01690a    ; 02538: v_mov_b32_dpp v52, v10 row_xmask:9 row_mask:0xf bank_mask:0xf
    dd 0x7e6a02fa, 0xff016902    ; 02540: v_mov_b32_dpp v53, v2 row_xmask:9 row_mask:0xf bank_mask:0xf
    dd 0x7e6402fa, 0xff016a0a    ; 02548: v_mov_b32_dpp v50, v10 row_xmask:10 row_mask:0xf bank_mask:0xf
    dd 0x7e6602fa, 0xff016a02    ; 02550: v_mov_b32_dpp v51, v2 row_xmask:10 row_mask:0xf bank_mask:0xf
    dd 0x7e6002fa, 0xff016b0a    ; 02558: v_mov_b32_dpp v48, v10 row_xmask:11 row_mask:0xf bank_mask:0xf
    dd 0x7e6202fa, 0xff016b02    ; 02560: v_mov_b32_dpp v49, v2 row_xmask:11 row_mask:0xf bank_mask:0xf
    dd 0x7e5c02fa, 0xff016c0a    ; 02568: v_mov_b32_dpp v46, v10 row_xmask:12 row_mask:0xf bank_mask:0xf
    dd 0x7e5e02fa, 0xff016c02    ; 02570: v_mov_b32_dpp v47, v2 row_xmask:12 row_mask:0xf bank_mask:0xf
    dd 0x7e5802fa, 0xff016d0a    ; 02578: v_mov_b32_dpp v44, v10 row_xmask:13 row_mask:0xf bank_mask:0xf
    dd 0x7e5a02fa, 0xff016d02    ; 02580: v_mov_b32_dpp v45, v2 row_xmask:13 row_mask:0xf bank_mask:0xf
    dd 0x7e5402fa, 0xff016e0a    ; 02588: v_mov_b32_dpp v42, v10 row_xmask:14 row_mask:0xf bank_mask:0xf
    dd 0x7e5602fa, 0xff016e02    ; 02590: v_mov_b32_dpp v43, v2 row_xmask:14 row_mask:0xf bank_mask:0xf
    dd 0x7e7002fa, 0xff016f0a    ; 02598: v_mov_b32_dpp v56, v10 row_xmask:15 row_mask:0xf bank_mask:0xf
    dd 0x7e5202fa, 0xff016f02    ; 025a0: v_mov_b32_dpp v41, v2 row_xmask:15 row_mask:0xf bank_mask:0xf
    dd 0xbeb32004    ; 025a8: s_and_saveexec_b32 s51, s4
    dd 0xbfa502b5    ; 025ac: s_cbranch_execz 693
    dd 0x167202ff, 0x000000c4    ; 025b0: v_mul_u32_u24_e32 v57, 0xc4, v1
    dd 0x7c280d02    ; 025b8: v_cmp_gt_f32_e32 vcc_lo, v2, v6
    dd 0xd4140004, 0x02020d0a    ; 025bc: v_cmp_gt_f32_e64 s4, v10, v6
    dd 0xd4410007, 0x02020cc1    ; 025c4: v_cmp_lt_i32_e64 s7, -1, v6
    dd 0xd41d0008, 0x02020c80    ; 025cc: v_cmp_neq_f32_e64 s8, 0, v6
    dd 0xd5180005, 0x02010301    ; 025d4: v_lshlrev_b32_e64 v5, v1, 1
    dd 0xd501003a, 0x01a90280    ; 025dc: v_cndmask_b32_e64 v58, 0, 1, vcc_lo
    dd 0xd501003b, 0x00110280    ; 025e4: v_cndmask_b32_e64 v59, 0, 1, s4
    dd 0xd501003c, 0x001d8281    ; 025ec: v_cndmask_b32_e64 v60, 1, -1, s7
    dd 0xd60a0001, 0x04e5ff01, 0xffffff5c    ; 025f4: v_mad_i32_i24 v1, v1, 0xffffff5c, v57
    dd 0xbf870092    ; 02600: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a720d3c    ; 02604: v_add_nc_u32_e32 v57, v60, v6
    dd 0xd5010039, 0x002272ff, 0x80000001    ; 02608: v_cndmask_b32_e64 v57, 0x80000001, v57, s8
    dd 0xbf870121    ; 02614: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xcf249139, 0x01060139, 0x3d02063c    ; 02618: v_dual_cndmask_b32 v60, v57, v6, s1 :: v_dual_cndmask_b32 v61, v57, v6, s2
    dd 0xcf249139, 0x03060139, 0x3905063e    ; 02624: v_dual_cndmask_b32 v62, v57, v6, s3 :: v_dual_cndmask_b32 v57, v57, v6, s5
    dd 0x7c22253c    ; 02630: v_cmp_lt_f32_e32 vcc_lo, v60, v18
    dd 0xd4110004, 0x02023f3c    ; 02634: v_cmp_lt_f32_e64 s4, v60, v31
    dd 0xd4110007, 0x0202413c    ; 0263c: v_cmp_lt_f32_e64 s7, v60, v32
    dd 0xd4110008, 0x0202233d    ; 02644: v_cmp_lt_f32_e64 s8, v61, v17
    dd 0xd4110009, 0x02023b3d    ; 0264c: v_cmp_lt_f32_e64 s9, v61, v29
    dd 0xd411000a, 0x02023d3d    ; 02654: v_cmp_lt_f32_e64 s10, v61, v30
    dd 0xd411000b, 0x0202213d    ; 0265c: v_cmp_lt_f32_e64 s11, v61, v16
    dd 0xd411000c, 0x0202373d    ; 02664: v_cmp_lt_f32_e64 s12, v61, v27
    dd 0xd411000d, 0x0202393d    ; 0266c: v_cmp_lt_f32_e64 s13, v61, v28
    dd 0xd411000e, 0x02021f3e    ; 02674: v_cmp_lt_f32_e64 s14, v62, v15
    dd 0xd411000f, 0x0202333e    ; 0267c: v_cmp_lt_f32_e64 s15, v62, v25
    dd 0xd4110010, 0x0202353e    ; 02684: v_cmp_lt_f32_e64 s16, v62, v26
    dd 0xd4110011, 0x02021d3e    ; 0268c: v_cmp_lt_f32_e64 s17, v62, v14
    dd 0xd4110012, 0x02022f3e    ; 02694: v_cmp_lt_f32_e64 s18, v62, v23
    dd 0xd4110013, 0x0202313e    ; 0269c: v_cmp_lt_f32_e64 s19, v62, v24
    dd 0xd4110014, 0x02021b3e    ; 026a4: v_cmp_lt_f32_e64 s20, v62, v13
    dd 0xd4110015, 0x02022b3e    ; 026ac: v_cmp_lt_f32_e64 s21, v62, v21
    dd 0xd4110016, 0x02022d3e    ; 026b4: v_cmp_lt_f32_e64 s22, v62, v22
    dd 0xd4110017, 0x0202133e    ; 026bc: v_cmp_lt_f32_e64 s23, v62, v9
    dd 0xd4110018, 0x0202273e    ; 026c4: v_cmp_lt_f32_e64 s24, v62, v19
    dd 0xd4110019, 0x0202293e    ; 026cc: v_cmp_lt_f32_e64 s25, v62, v20
    dd 0xd411001a, 0x02025139    ; 026d4: v_cmp_lt_f32_e64 s26, v57, v40
    dd 0xd411001b, 0x02026d39    ; 026dc: v_cmp_lt_f32_e64 s27, v57, v54
    dd 0xd411001c, 0x02026f39    ; 026e4: v_cmp_lt_f32_e64 s28, v57, v55
    dd 0xd411001d, 0x02024f39    ; 026ec: v_cmp_lt_f32_e64 s29, v57, v39
    dd 0xd411001e, 0x02026939    ; 026f4: v_cmp_lt_f32_e64 s30, v57, v52
    dd 0xd411001f, 0x02026b39    ; 026fc: v_cmp_lt_f32_e64 s31, v57, v53
    dd 0xd4110021, 0x02024d39    ; 02704: v_cmp_lt_f32_e64 s33, v57, v38
    dd 0xd4110022, 0x02026539    ; 0270c: v_cmp_lt_f32_e64 s34, v57, v50
    dd 0xd4110023, 0x02026739    ; 02714: v_cmp_lt_f32_e64 s35, v57, v51
    dd 0xd4110024, 0x02024b39    ; 0271c: v_cmp_lt_f32_e64 s36, v57, v37
    dd 0xd4110025, 0x02026139    ; 02724: v_cmp_lt_f32_e64 s37, v57, v48
    dd 0xd4110026, 0x02026339    ; 0272c: v_cmp_lt_f32_e64 s38, v57, v49
    dd 0xd4110027, 0x02024939    ; 02734: v_cmp_lt_f32_e64 s39, v57, v36
    dd 0xd4110028, 0x02025d39    ; 0273c: v_cmp_lt_f32_e64 s40, v57, v46
    dd 0xd4110029, 0x02025f39    ; 02744: v_cmp_lt_f32_e64 s41, v57, v47
    dd 0xd411002a, 0x02024739    ; 0274c: v_cmp_lt_f32_e64 s42, v57, v35
    dd 0xd411002b, 0x02025939    ; 02754: v_cmp_lt_f32_e64 s43, v57, v44
    dd 0xd411002c, 0x02025b39    ; 0275c: v_cmp_lt_f32_e64 s44, v57, v45
    dd 0xd411002d, 0x02024539    ; 02764: v_cmp_lt_f32_e64 s45, v57, v34
    dd 0xd411002e, 0x02025539    ; 0276c: v_cmp_lt_f32_e64 s46, v57, v42
    dd 0xd411002f, 0x02025739    ; 02774: v_cmp_lt_f32_e64 s47, v57, v43
    dd 0xd4110030, 0x02024339    ; 0277c: v_cmp_lt_f32_e64 s48, v57, v33
    dd 0xd4110031, 0x02027139    ; 02784: v_cmp_lt_f32_e64 s49, v57, v56
    dd 0xd4110032, 0x02025339    ; 0278c: v_cmp_lt_f32_e64 s50, v57, v41
    dd 0xd5207c39, 0x01aa773a    ; 02794: v_add_co_ci_u32_e64 v57, null, v58, v59, vcc_lo
    dd 0xd501003a, 0x00110280    ; 0279c: v_cndmask_b32_e64 v58, 0, 1, s4
    dd 0xd501003b, 0x00210280    ; 027a4: v_cndmask_b32_e64 v59, 0, 1, s8
    dd 0xd501003c, 0x00290280    ; 027ac: v_cndmask_b32_e64 v60, 0, 1, s10
    dd 0xd501003d, 0x00310280    ; 027b4: v_cndmask_b32_e64 v61, 0, 1, s12
    dd 0xd501003e, 0x00390280    ; 027bc: v_cndmask_b32_e64 v62, 0, 1, s14
    dd 0xd501003f, 0x00410280    ; 027c4: v_cndmask_b32_e64 v63, 0, 1, s16
    dd 0xd5010040, 0x00490280    ; 027cc: v_cndmask_b32_e64 v64, 0, 1, s18
    dd 0xd5010041, 0x00510280    ; 027d4: v_cndmask_b32_e64 v65, 0, 1, s20
    dd 0xd5010042, 0x00590280    ; 027dc: v_cndmask_b32_e64 v66, 0, 1, s22
    dd 0xd5010043, 0x00610280    ; 027e4: v_cndmask_b32_e64 v67, 0, 1, s24
    dd 0xd5010044, 0x00690280    ; 027ec: v_cndmask_b32_e64 v68, 0, 1, s26
    dd 0xd5010045, 0x00710280    ; 027f4: v_cndmask_b32_e64 v69, 0, 1, s28
    dd 0xd5010046, 0x00790280    ; 027fc: v_cndmask_b32_e64 v70, 0, 1, s30
    dd 0xd5010047, 0x00850280    ; 02804: v_cndmask_b32_e64 v71, 0, 1, s33
    dd 0xd5010048, 0x008d0280    ; 0280c: v_cndmask_b32_e64 v72, 0, 1, s35
    dd 0xd5010049, 0x00950280    ; 02814: v_cndmask_b32_e64 v73, 0, 1, s37
    dd 0xd501004a, 0x009d0280    ; 0281c: v_cndmask_b32_e64 v74, 0, 1, s39
    dd 0xd501004b, 0x00a50280    ; 02824: v_cndmask_b32_e64 v75, 0, 1, s41
    dd 0xd501004c, 0x00ad0280    ; 0282c: v_cndmask_b32_e64 v76, 0, 1, s43
    dd 0xd501004d, 0x00b50280    ; 02834: v_cndmask_b32_e64 v77, 0, 1, s45
    dd 0xd501004e, 0x00bd0280    ; 0283c: v_cndmask_b32_e64 v78, 0, 1, s47
    dd 0xd501004f, 0x00c50280    ; 02844: v_cndmask_b32_e64 v79, 0, 1, s49
    dd 0xd5207c39, 0x001e7539    ; 0284c: v_add_co_ci_u32_e64 v57, null, v57, v58, s7
    dd 0xbf870091    ; 02854: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c39, 0x00267739    ; 02858: v_add_co_ci_u32_e64 v57, null, v57, v59, s9
    dd 0xd5207c39, 0x002e7939    ; 02860: v_add_co_ci_u32_e64 v57, null, v57, v60, s11
    dd 0xbf870091    ; 02868: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c39, 0x00367b39    ; 0286c: v_add_co_ci_u32_e64 v57, null, v57, v61, s13
    dd 0xd5207c39, 0x003e7d39    ; 02874: v_add_co_ci_u32_e64 v57, null, v57, v62, s15
    dd 0xbf870091    ; 0287c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c39, 0x00467f39    ; 02880: v_add_co_ci_u32_e64 v57, null, v57, v63, s17
    dd 0xd5207c39, 0x004e8139    ; 02888: v_add_co_ci_u32_e64 v57, null, v57, v64, s19
    dd 0xbf870091    ; 02890: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c39, 0x00568339    ; 02894: v_add_co_ci_u32_e64 v57, null, v57, v65, s21
    dd 0xd5207c39, 0x005e8539    ; 0289c: v_add_co_ci_u32_e64 v57, null, v57, v66, s23
    dd 0xbf870091    ; 028a4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c39, 0x00668739    ; 028a8: v_add_co_ci_u32_e64 v57, null, v57, v67, s25
    dd 0xd5207c39, 0x006e8939    ; 028b0: v_add_co_ci_u32_e64 v57, null, v57, v68, s27
    dd 0xbf870091    ; 028b8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c39, 0x00768b39    ; 028bc: v_add_co_ci_u32_e64 v57, null, v57, v69, s29
    dd 0xd5207c39, 0x007e8d39    ; 028c4: v_add_co_ci_u32_e64 v57, null, v57, v70, s31
    dd 0xbf870091    ; 028cc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c39, 0x008a8f39    ; 028d0: v_add_co_ci_u32_e64 v57, null, v57, v71, s34
    dd 0xd5207c39, 0x00929139    ; 028d8: v_add_co_ci_u32_e64 v57, null, v57, v72, s36
    dd 0xbf870091    ; 028e0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c39, 0x009a9339    ; 028e4: v_add_co_ci_u32_e64 v57, null, v57, v73, s38
    dd 0xd5207c39, 0x00a29539    ; 028ec: v_add_co_ci_u32_e64 v57, null, v57, v74, s40
    dd 0xbf870091    ; 028f4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c39, 0x00aa9739    ; 028f8: v_add_co_ci_u32_e64 v57, null, v57, v75, s42
    dd 0xd5207c39, 0x00b29939    ; 02900: v_add_co_ci_u32_e64 v57, null, v57, v76, s44
    dd 0xbf870091    ; 02908: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c39, 0x00ba9b39    ; 0290c: v_add_co_ci_u32_e64 v57, null, v57, v77, s46
    dd 0xd5207c39, 0x00c29d39    ; 02914: v_add_co_ci_u32_e64 v57, null, v57, v78, s48
    dd 0xbf870001    ; 0291c: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd5207c39, 0x00ca9f39    ; 02920: v_add_co_ci_u32_e64 v57, null, v57, v79, s50
    dd 0xbe84007e    ; 02928: s_mov_b32 s4, exec_lo
    dd 0x7d987286    ; 0292c: v_cmpx_gt_u32_e32 6, v57
    dd 0xbfa50008    ; 02930: s_cbranch_execz 8
    dd 0x30741082    ; 02934: v_lshlrev_b32_e32 v58, 2, v8
    dd 0xd6460039, 0x04050539    ; 02938: v_lshl_add_u32 v57, v57, 2, v1
    dd 0xbf880f9f    ; 02940: s_wait_alu depctr_va_vdst(0)
    dd 0xd83cacaa, 0x00080739    ; 02944: ds_store_2addr_stride64_b32 v57, v7, v8 offset0:170 offset1:172
    dd 0xd8286200, 0x0000053a    ; 0294c: ds_or_b32 v58, v5 offset:25088
    dd 0x8c7e047e    ; 02954: s_or_b32 exec_lo, exec_lo, s4
    dd 0x7c2c1506    ; 02958: v_cmp_ge_f32_e32 vcc_lo, v6, v10
    dd 0xd4140004, 0x02021502    ; 0295c: v_cmp_gt_f32_e64 s4, v2, v10
    dd 0xd4410007, 0x020214c1    ; 02964: v_cmp_lt_i32_e64 s7, -1, v10
    dd 0xd4410008, 0x020204c1    ; 0296c: v_cmp_lt_i32_e64 s8, -1, v2
    dd 0xd41d0009, 0x02020480    ; 02974: v_cmp_neq_f32_e64 s9, 0, v2
    dd 0xd41d000a, 0x02021480    ; 0297c: v_cmp_neq_f32_e64 s10, 0, v10
    dd 0xbf88ff83    ; 02984: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd5010039, 0x01a90280    ; 02988: v_cndmask_b32_e64 v57, 0, 1, vcc_lo
    dd 0xd501003a, 0x00110280    ; 02990: v_cndmask_b32_e64 v58, 0, 1, s4
    dd 0xd5010007, 0x00218281    ; 02998: v_cndmask_b32_e64 v7, 1, -1, s8
    dd 0xd5010008, 0x001d8281    ; 029a0: v_cndmask_b32_e64 v8, 1, -1, s7
    dd 0xbf870002    ; 029a8: s_delay_alu instid0(VALU_DEP_2)
    dd 0x4a0e0507    ; 029ac: v_add_nc_u32_e32 v7, v7, v2
    dd 0xbe8400ff, 0x80000001    ; 029b0: s_mov_b32 s4, 0x80000001
    dd 0xbf870481    ; 029b8: s_delay_alu instid0(VALU_DEP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf409108, 0x000a0004, 0x0809073b    ; 029bc: v_dual_add_nc_u32 v59, v8, v10 :: v_dual_cndmask_b32 v8, s4, v7, s9
    dd 0xbf870111    ; 029c8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd501003b, 0x002a76ff, 0x80000001    ; 029cc: v_cndmask_b32_e64 v59, 0x80000001, v59, s10
    dd 0xd5010007, 0x00160508    ; 029d8: v_cndmask_b32_e64 v7, v8, v2, s5
    dd 0xbf8701a2    ; 029e0: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xcf24913b, 0x010a013b, 0x3d020a3c    ; 029e4: v_dual_cndmask_b32 v60, v59, v10, s1 :: v_dual_cndmask_b32 v61, v59, v10, s2
    dd 0xcf24913b, 0x030a013b, 0x3b050a3e    ; 029f0: v_dual_cndmask_b32 v62, v59, v10, s3 :: v_dual_cndmask_b32 v59, v59, v10, s5
    dd 0x7c227107    ; 029fc: v_cmp_lt_f32_e32 vcc_lo, v7, v56
    dd 0xbf870003    ; 02a00: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd4110004, 0x0202253c    ; 02a04: v_cmp_lt_f32_e64 s4, v60, v18
    dd 0xd4110005, 0x02023f3c    ; 02a0c: v_cmp_lt_f32_e64 s5, v60, v31
    dd 0xd4110007, 0x0202413c    ; 02a14: v_cmp_lt_f32_e64 s7, v60, v32
    dd 0xd4110008, 0x0202233d    ; 02a1c: v_cmp_lt_f32_e64 s8, v61, v17
    dd 0xd4110009, 0x02023b3d    ; 02a24: v_cmp_lt_f32_e64 s9, v61, v29
    dd 0xd411000a, 0x02023d3d    ; 02a2c: v_cmp_lt_f32_e64 s10, v61, v30
    dd 0xd411000b, 0x0202213d    ; 02a34: v_cmp_lt_f32_e64 s11, v61, v16
    dd 0xd411000c, 0x0202373d    ; 02a3c: v_cmp_lt_f32_e64 s12, v61, v27
    dd 0xd411000d, 0x0202393d    ; 02a44: v_cmp_lt_f32_e64 s13, v61, v28
    dd 0xd411000e, 0x02021f3e    ; 02a4c: v_cmp_lt_f32_e64 s14, v62, v15
    dd 0xd411000f, 0x0202333e    ; 02a54: v_cmp_lt_f32_e64 s15, v62, v25
    dd 0xd4110010, 0x0202353e    ; 02a5c: v_cmp_lt_f32_e64 s16, v62, v26
    dd 0xd4110011, 0x02021d3e    ; 02a64: v_cmp_lt_f32_e64 s17, v62, v14
    dd 0xd4110012, 0x02022f3e    ; 02a6c: v_cmp_lt_f32_e64 s18, v62, v23
    dd 0xd4110013, 0x0202313e    ; 02a74: v_cmp_lt_f32_e64 s19, v62, v24
    dd 0xd4110014, 0x02021b3e    ; 02a7c: v_cmp_lt_f32_e64 s20, v62, v13
    dd 0xd4110015, 0x02022b3e    ; 02a84: v_cmp_lt_f32_e64 s21, v62, v21
    dd 0xd4110016, 0x02022d3e    ; 02a8c: v_cmp_lt_f32_e64 s22, v62, v22
    dd 0xd4110017, 0x0202133e    ; 02a94: v_cmp_lt_f32_e64 s23, v62, v9
    dd 0xd4110018, 0x0202273e    ; 02a9c: v_cmp_lt_f32_e64 s24, v62, v19
    dd 0xd4110019, 0x0202293e    ; 02aa4: v_cmp_lt_f32_e64 s25, v62, v20
    dd 0xd411001a, 0x0202513b    ; 02aac: v_cmp_lt_f32_e64 s26, v59, v40
    dd 0xd411001b, 0x02026d3b    ; 02ab4: v_cmp_lt_f32_e64 s27, v59, v54
    dd 0xd411001c, 0x02026f3b    ; 02abc: v_cmp_lt_f32_e64 s28, v59, v55
    dd 0xd411001d, 0x02024f3b    ; 02ac4: v_cmp_lt_f32_e64 s29, v59, v39
    dd 0xd411001e, 0x0202693b    ; 02acc: v_cmp_lt_f32_e64 s30, v59, v52
    dd 0xd411001f, 0x02026b3b    ; 02ad4: v_cmp_lt_f32_e64 s31, v59, v53
    dd 0xd4110021, 0x02024d3b    ; 02adc: v_cmp_lt_f32_e64 s33, v59, v38
    dd 0xd4110022, 0x0202653b    ; 02ae4: v_cmp_lt_f32_e64 s34, v59, v50
    dd 0xd4110023, 0x0202673b    ; 02aec: v_cmp_lt_f32_e64 s35, v59, v51
    dd 0xd4110024, 0x02024b3b    ; 02af4: v_cmp_lt_f32_e64 s36, v59, v37
    dd 0xd4110025, 0x0202613b    ; 02afc: v_cmp_lt_f32_e64 s37, v59, v48
    dd 0xd4110026, 0x0202633b    ; 02b04: v_cmp_lt_f32_e64 s38, v59, v49
    dd 0xd4110027, 0x0202493b    ; 02b0c: v_cmp_lt_f32_e64 s39, v59, v36
    dd 0xd4110028, 0x02025d3b    ; 02b14: v_cmp_lt_f32_e64 s40, v59, v46
    dd 0xd4110029, 0x02025f3b    ; 02b1c: v_cmp_lt_f32_e64 s41, v59, v47
    dd 0xd411002a, 0x0202473b    ; 02b24: v_cmp_lt_f32_e64 s42, v59, v35
    dd 0xd411002b, 0x0202593b    ; 02b2c: v_cmp_lt_f32_e64 s43, v59, v44
    dd 0xd411002c, 0x02025b3b    ; 02b34: v_cmp_lt_f32_e64 s44, v59, v45
    dd 0xd411002d, 0x0202453b    ; 02b3c: v_cmp_lt_f32_e64 s45, v59, v34
    dd 0xd411002e, 0x0202553b    ; 02b44: v_cmp_lt_f32_e64 s46, v59, v42
    dd 0xd411002f, 0x0202573b    ; 02b4c: v_cmp_lt_f32_e64 s47, v59, v43
    dd 0xd4110030, 0x0202433b    ; 02b54: v_cmp_lt_f32_e64 s48, v59, v33
    dd 0xd4110031, 0x0202713b    ; 02b5c: v_cmp_lt_f32_e64 s49, v59, v56
    dd 0xd4110032, 0x0202533b    ; 02b64: v_cmp_lt_f32_e64 s50, v59, v41
    dd 0xd5207c38, 0x0012733a    ; 02b6c: v_add_co_ci_u32_e64 v56, null, v58, v57, s4
    dd 0xd5010039, 0x00150280    ; 02b74: v_cndmask_b32_e64 v57, 0, 1, s5
    dd 0xd501003a, 0x00210280    ; 02b7c: v_cndmask_b32_e64 v58, 0, 1, s8
    dd 0xd501003b, 0x00290280    ; 02b84: v_cndmask_b32_e64 v59, 0, 1, s10
    dd 0xd501003c, 0x00310280    ; 02b8c: v_cndmask_b32_e64 v60, 0, 1, s12
    dd 0xd501003d, 0x00390280    ; 02b94: v_cndmask_b32_e64 v61, 0, 1, s14
    dd 0xd501003e, 0x00410280    ; 02b9c: v_cndmask_b32_e64 v62, 0, 1, s16
    dd 0xd501003f, 0x00490280    ; 02ba4: v_cndmask_b32_e64 v63, 0, 1, s18
    dd 0xd5010040, 0x00510280    ; 02bac: v_cndmask_b32_e64 v64, 0, 1, s20
    dd 0xd5010041, 0x00590280    ; 02bb4: v_cndmask_b32_e64 v65, 0, 1, s22
    dd 0xd5010042, 0x00610280    ; 02bbc: v_cndmask_b32_e64 v66, 0, 1, s24
    dd 0xd5010043, 0x00690280    ; 02bc4: v_cndmask_b32_e64 v67, 0, 1, s26
    dd 0xd5010044, 0x00710280    ; 02bcc: v_cndmask_b32_e64 v68, 0, 1, s28
    dd 0xd5010045, 0x00790280    ; 02bd4: v_cndmask_b32_e64 v69, 0, 1, s30
    dd 0xd5010046, 0x00850280    ; 02bdc: v_cndmask_b32_e64 v70, 0, 1, s33
    dd 0xd5010047, 0x008d0280    ; 02be4: v_cndmask_b32_e64 v71, 0, 1, s35
    dd 0xd5010048, 0x00950280    ; 02bec: v_cndmask_b32_e64 v72, 0, 1, s37
    dd 0xd5010049, 0x009d0280    ; 02bf4: v_cndmask_b32_e64 v73, 0, 1, s39
    dd 0xd501004a, 0x00a50280    ; 02bfc: v_cndmask_b32_e64 v74, 0, 1, s41
    dd 0xd501004b, 0x00ad0280    ; 02c04: v_cndmask_b32_e64 v75, 0, 1, s43
    dd 0xd501004c, 0x00b50280    ; 02c0c: v_cndmask_b32_e64 v76, 0, 1, s45
    dd 0xd501004d, 0x00bd0280    ; 02c14: v_cndmask_b32_e64 v77, 0, 1, s47
    dd 0xd501004e, 0x00c50280    ; 02c1c: v_cndmask_b32_e64 v78, 0, 1, s49
    dd 0xd5207c38, 0x001e7338    ; 02c24: v_add_co_ci_u32_e64 v56, null, v56, v57, s7
    dd 0xbf870091    ; 02c2c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c38, 0x00267538    ; 02c30: v_add_co_ci_u32_e64 v56, null, v56, v58, s9
    dd 0xd5207c38, 0x002e7738    ; 02c38: v_add_co_ci_u32_e64 v56, null, v56, v59, s11
    dd 0xbf870091    ; 02c40: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c38, 0x00367938    ; 02c44: v_add_co_ci_u32_e64 v56, null, v56, v60, s13
    dd 0xd5207c38, 0x003e7b38    ; 02c4c: v_add_co_ci_u32_e64 v56, null, v56, v61, s15
    dd 0xbf870091    ; 02c54: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c38, 0x00467d38    ; 02c58: v_add_co_ci_u32_e64 v56, null, v56, v62, s17
    dd 0xd5207c38, 0x004e7f38    ; 02c60: v_add_co_ci_u32_e64 v56, null, v56, v63, s19
    dd 0xbf870091    ; 02c68: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c38, 0x00568138    ; 02c6c: v_add_co_ci_u32_e64 v56, null, v56, v64, s21
    dd 0xd5207c38, 0x005e8338    ; 02c74: v_add_co_ci_u32_e64 v56, null, v56, v65, s23
    dd 0xbf870091    ; 02c7c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c38, 0x00668538    ; 02c80: v_add_co_ci_u32_e64 v56, null, v56, v66, s25
    dd 0xd5207c38, 0x006e8738    ; 02c88: v_add_co_ci_u32_e64 v56, null, v56, v67, s27
    dd 0xbf870091    ; 02c90: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c38, 0x00768938    ; 02c94: v_add_co_ci_u32_e64 v56, null, v56, v68, s29
    dd 0xd5207c38, 0x007e8b38    ; 02c9c: v_add_co_ci_u32_e64 v56, null, v56, v69, s31
    dd 0xbf870091    ; 02ca4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c38, 0x008a8d38    ; 02ca8: v_add_co_ci_u32_e64 v56, null, v56, v70, s34
    dd 0xd5207c38, 0x00928f38    ; 02cb0: v_add_co_ci_u32_e64 v56, null, v56, v71, s36
    dd 0xbf870091    ; 02cb8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c38, 0x009a9138    ; 02cbc: v_add_co_ci_u32_e64 v56, null, v56, v72, s38
    dd 0xd5207c38, 0x00a29338    ; 02cc4: v_add_co_ci_u32_e64 v56, null, v56, v73, s40
    dd 0xbf870091    ; 02ccc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c38, 0x00aa9538    ; 02cd0: v_add_co_ci_u32_e64 v56, null, v56, v74, s42
    dd 0xd5207c38, 0x00b29738    ; 02cd8: v_add_co_ci_u32_e64 v56, null, v56, v75, s44
    dd 0xbf870091    ; 02ce0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c38, 0x00ba9938    ; 02ce4: v_add_co_ci_u32_e64 v56, null, v56, v76, s46
    dd 0xd5207c38, 0x00c29b38    ; 02cec: v_add_co_ci_u32_e64 v56, null, v56, v77, s48
    dd 0xbf870001    ; 02cf4: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd5207c38, 0x00ca9d38    ; 02cf8: v_add_co_ci_u32_e64 v56, null, v56, v78, s50
    dd 0xbe85007e    ; 02d00: s_mov_b32 s5, exec_lo
    dd 0x7d987086    ; 02d04: v_cmpx_gt_u32_e32 6, v56
    dd 0xbfa50008    ; 02d08: s_cbranch_execz 8
    dd 0x30721882    ; 02d0c: v_lshlrev_b32_e32 v57, 2, v12
    dd 0xd6460038, 0x04050538    ; 02d10: v_lshl_add_u32 v56, v56, 2, v1
    dd 0xbf880f9f    ; 02d18: s_wait_alu depctr_va_vdst(0)
    dd 0xd83cacaa, 0x000c0b38    ; 02d1c: ds_store_2addr_stride64_b32 v56, v11, v12 offset0:170 offset1:172
    dd 0xd8286200, 0x00000539    ; 02d24: ds_or_b32 v57, v5 offset:25088
    dd 0x8c7e057e    ; 02d2c: s_or_b32 exec_lo, exec_lo, s5
    dd 0xd4160004, 0x02020506    ; 02d30: v_cmp_ge_f32_e64 s4, v6, v2
    dd 0xd4160005, 0x0202050a    ; 02d38: v_cmp_ge_f32_e64 s5, v10, v2
    dd 0xcf249108, 0x01020108, 0x0a020206    ; 02d40: v_dual_cndmask_b32 v6, v8, v2, s1 :: v_dual_cndmask_b32 v10, v8, v2, s2
    dd 0xd5010002, 0x000e0508    ; 02d4c: v_cndmask_b32_e64 v2, v8, v2, s3
    dd 0xd4110001, 0x02025107    ; 02d54: v_cmp_lt_f32_e64 s1, v7, v40
    dd 0xd4110002, 0x02026d07    ; 02d5c: v_cmp_lt_f32_e64 s2, v7, v54
    dd 0xd4110003, 0x02026f07    ; 02d64: v_cmp_lt_f32_e64 s3, v7, v55
    dd 0xd4110007, 0x02024f07    ; 02d6c: v_cmp_lt_f32_e64 s7, v7, v39
    dd 0xd4110008, 0x02026907    ; 02d74: v_cmp_lt_f32_e64 s8, v7, v52
    dd 0xd4110009, 0x02026b07    ; 02d7c: v_cmp_lt_f32_e64 s9, v7, v53
    dd 0xd411000a, 0x02024d07    ; 02d84: v_cmp_lt_f32_e64 s10, v7, v38
    dd 0xd411000b, 0x02026507    ; 02d8c: v_cmp_lt_f32_e64 s11, v7, v50
    dd 0xd411000c, 0x02026707    ; 02d94: v_cmp_lt_f32_e64 s12, v7, v51
    dd 0xd411000d, 0x02024b07    ; 02d9c: v_cmp_lt_f32_e64 s13, v7, v37
    dd 0xd411000e, 0x02026107    ; 02da4: v_cmp_lt_f32_e64 s14, v7, v48
    dd 0xd411000f, 0x02026307    ; 02dac: v_cmp_lt_f32_e64 s15, v7, v49
    dd 0xd4110010, 0x02024907    ; 02db4: v_cmp_lt_f32_e64 s16, v7, v36
    dd 0xd4110011, 0x02025d07    ; 02dbc: v_cmp_lt_f32_e64 s17, v7, v46
    dd 0xd4110012, 0x02025f07    ; 02dc4: v_cmp_lt_f32_e64 s18, v7, v47
    dd 0xd4110013, 0x02024707    ; 02dcc: v_cmp_lt_f32_e64 s19, v7, v35
    dd 0xd4110014, 0x02025907    ; 02dd4: v_cmp_lt_f32_e64 s20, v7, v44
    dd 0xd4110015, 0x02025b07    ; 02ddc: v_cmp_lt_f32_e64 s21, v7, v45
    dd 0xd4110016, 0x02024507    ; 02de4: v_cmp_lt_f32_e64 s22, v7, v34
    dd 0xd4110017, 0x02025507    ; 02dec: v_cmp_lt_f32_e64 s23, v7, v42
    dd 0xd4110018, 0x02025707    ; 02df4: v_cmp_lt_f32_e64 s24, v7, v43
    dd 0xd4110019, 0x02024307    ; 02dfc: v_cmp_lt_f32_e64 s25, v7, v33
    dd 0xd5010008, 0x01a90280    ; 02e04: v_cndmask_b32_e64 v8, 0, 1, vcc_lo
    dd 0x7c225307    ; 02e0c: v_cmp_lt_f32_e32 vcc_lo, v7, v41
    dd 0xd5010007, 0x00110280    ; 02e10: v_cndmask_b32_e64 v7, 0, 1, s4
    dd 0xbf88ff87    ; 02e18: s_wait_alu depctr_vm_vsrc(1)
    dd 0xd501000b, 0x00150280    ; 02e1c: v_cndmask_b32_e64 v11, 0, 1, s5
    dd 0xd4110004, 0x02022506    ; 02e24: v_cmp_lt_f32_e64 s4, v6, v18
    dd 0xd4110005, 0x02023f06    ; 02e2c: v_cmp_lt_f32_e64 s5, v6, v31
    dd 0xd411001a, 0x02024106    ; 02e34: v_cmp_lt_f32_e64 s26, v6, v32
    dd 0xd411001b, 0x0202230a    ; 02e3c: v_cmp_lt_f32_e64 s27, v10, v17
    dd 0xd411001c, 0x02023b0a    ; 02e44: v_cmp_lt_f32_e64 s28, v10, v29
    dd 0xd411001d, 0x02023d0a    ; 02e4c: v_cmp_lt_f32_e64 s29, v10, v30
    dd 0xd411001e, 0x0202210a    ; 02e54: v_cmp_lt_f32_e64 s30, v10, v16
    dd 0xd411001f, 0x0202370a    ; 02e5c: v_cmp_lt_f32_e64 s31, v10, v27
    dd 0xd4110021, 0x0202390a    ; 02e64: v_cmp_lt_f32_e64 s33, v10, v28
    dd 0xd4110022, 0x02021f02    ; 02e6c: v_cmp_lt_f32_e64 s34, v2, v15
    dd 0xd4110023, 0x02023302    ; 02e74: v_cmp_lt_f32_e64 s35, v2, v25
    dd 0xd4110024, 0x02023502    ; 02e7c: v_cmp_lt_f32_e64 s36, v2, v26
    dd 0xd4110025, 0x02021d02    ; 02e84: v_cmp_lt_f32_e64 s37, v2, v14
    dd 0xd4110026, 0x02022f02    ; 02e8c: v_cmp_lt_f32_e64 s38, v2, v23
    dd 0xd4110027, 0x02023102    ; 02e94: v_cmp_lt_f32_e64 s39, v2, v24
    dd 0xd4110028, 0x02021b02    ; 02e9c: v_cmp_lt_f32_e64 s40, v2, v13
    dd 0xd4110029, 0x02022b02    ; 02ea4: v_cmp_lt_f32_e64 s41, v2, v21
    dd 0xd411002a, 0x02022d02    ; 02eac: v_cmp_lt_f32_e64 s42, v2, v22
    dd 0xd411002b, 0x02021302    ; 02eb4: v_cmp_lt_f32_e64 s43, v2, v9
    dd 0xd411002c, 0x02022702    ; 02ebc: v_cmp_lt_f32_e64 s44, v2, v19
    dd 0xd411002d, 0x02022902    ; 02ec4: v_cmp_lt_f32_e64 s45, v2, v20
    dd 0xd5010002, 0x00050280    ; 02ecc: v_cndmask_b32_e64 v2, 0, 1, s1
    dd 0xd5010006, 0x000d0280    ; 02ed4: v_cndmask_b32_e64 v6, 0, 1, s3
    dd 0xd5010009, 0x00210280    ; 02edc: v_cndmask_b32_e64 v9, 0, 1, s8
    dd 0xd501000a, 0x00290280    ; 02ee4: v_cndmask_b32_e64 v10, 0, 1, s10
    dd 0xd501000c, 0x00310280    ; 02eec: v_cndmask_b32_e64 v12, 0, 1, s12
    dd 0xd501000d, 0x00390280    ; 02ef4: v_cndmask_b32_e64 v13, 0, 1, s14
    dd 0xd501000e, 0x00410280    ; 02efc: v_cndmask_b32_e64 v14, 0, 1, s16
    dd 0xd501000f, 0x00490280    ; 02f04: v_cndmask_b32_e64 v15, 0, 1, s18
    dd 0xd5010010, 0x00510280    ; 02f0c: v_cndmask_b32_e64 v16, 0, 1, s20
    dd 0xd5010011, 0x00590280    ; 02f14: v_cndmask_b32_e64 v17, 0, 1, s22
    dd 0xd5010012, 0x00610280    ; 02f1c: v_cndmask_b32_e64 v18, 0, 1, s24
    dd 0xd5207c07, 0x00121707    ; 02f24: v_add_co_ci_u32_e64 v7, null, v7, v11, s4
    dd 0xd501000b, 0x00150280    ; 02f2c: v_cndmask_b32_e64 v11, 0, 1, s5
    dd 0xd5010013, 0x006d0280    ; 02f34: v_cndmask_b32_e64 v19, 0, 1, s27
    dd 0xd5010014, 0x00750280    ; 02f3c: v_cndmask_b32_e64 v20, 0, 1, s29
    dd 0xd5010015, 0x007d0280    ; 02f44: v_cndmask_b32_e64 v21, 0, 1, s31
    dd 0xd5010016, 0x00890280    ; 02f4c: v_cndmask_b32_e64 v22, 0, 1, s34
    dd 0xd5010017, 0x00910280    ; 02f54: v_cndmask_b32_e64 v23, 0, 1, s36
    dd 0xd5010018, 0x00990280    ; 02f5c: v_cndmask_b32_e64 v24, 0, 1, s38
    dd 0xd5010019, 0x00a10280    ; 02f64: v_cndmask_b32_e64 v25, 0, 1, s40
    dd 0xd501001a, 0x00a90280    ; 02f6c: v_cndmask_b32_e64 v26, 0, 1, s42
    dd 0xd501001b, 0x00b10280    ; 02f74: v_cndmask_b32_e64 v27, 0, 1, s44
    dd 0xd5207c07, 0x006a1707    ; 02f7c: v_add_co_ci_u32_e64 v7, null, v7, v11, s26
    dd 0xbf870091    ; 02f84: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c07, 0x00722707    ; 02f88: v_add_co_ci_u32_e64 v7, null, v7, v19, s28
    dd 0xd5207c07, 0x007a2907    ; 02f90: v_add_co_ci_u32_e64 v7, null, v7, v20, s30
    dd 0xbf870091    ; 02f98: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c07, 0x00862b07    ; 02f9c: v_add_co_ci_u32_e64 v7, null, v7, v21, s33
    dd 0xd5207c07, 0x008e2d07    ; 02fa4: v_add_co_ci_u32_e64 v7, null, v7, v22, s35
    dd 0xbf870091    ; 02fac: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c07, 0x00962f07    ; 02fb0: v_add_co_ci_u32_e64 v7, null, v7, v23, s37
    dd 0xd5207c07, 0x009e3107    ; 02fb8: v_add_co_ci_u32_e64 v7, null, v7, v24, s39
    dd 0xbf870091    ; 02fc0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c07, 0x00a63307    ; 02fc4: v_add_co_ci_u32_e64 v7, null, v7, v25, s41
    dd 0xd5207c07, 0x00ae3507    ; 02fcc: v_add_co_ci_u32_e64 v7, null, v7, v26, s43
    dd 0xbf870091    ; 02fd4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c07, 0x00b63707    ; 02fd8: v_add_co_ci_u32_e64 v7, null, v7, v27, s45
    dd 0xd5207c02, 0x000a0507    ; 02fe0: v_add_co_ci_u32_e64 v2, null, v7, v2, s2
    dd 0xbf870091    ; 02fe8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c02, 0x001e0d02    ; 02fec: v_add_co_ci_u32_e64 v2, null, v2, v6, s7
    dd 0xd5207c02, 0x00261302    ; 02ff4: v_add_co_ci_u32_e64 v2, null, v2, v9, s9
    dd 0xbf870091    ; 02ffc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c02, 0x002e1502    ; 03000: v_add_co_ci_u32_e64 v2, null, v2, v10, s11
    dd 0xd5207c02, 0x00361902    ; 03008: v_add_co_ci_u32_e64 v2, null, v2, v12, s13
    dd 0xbf870091    ; 03010: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c02, 0x003e1b02    ; 03014: v_add_co_ci_u32_e64 v2, null, v2, v13, s15
    dd 0xd5207c02, 0x00461d02    ; 0301c: v_add_co_ci_u32_e64 v2, null, v2, v14, s17
    dd 0xbf870091    ; 03024: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c02, 0x004e1f02    ; 03028: v_add_co_ci_u32_e64 v2, null, v2, v15, s19
    dd 0xd5207c02, 0x00562102    ; 03030: v_add_co_ci_u32_e64 v2, null, v2, v16, s21
    dd 0xbf870091    ; 03038: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c02, 0x005e2302    ; 0303c: v_add_co_ci_u32_e64 v2, null, v2, v17, s23
    dd 0xd5207c02, 0x00662502    ; 03044: v_add_co_ci_u32_e64 v2, null, v2, v18, s25
    dd 0xbf870091    ; 0304c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c02, 0x01aa1102    ; 03050: v_add_co_ci_u32_e64 v2, null, v2, v8, vcc_lo
    dd 0x7c980486    ; 03058: v_cmp_gt_u32_e32 vcc_lo, 6, v2
    dd 0x8b7e6a7e    ; 0305c: s_and_b32 exec_lo, exec_lo, vcc_lo
    dd 0xbfa50008    ; 03060: s_cbranch_execz 8
    dd 0x300c0882    ; 03064: v_lshlrev_b32_e32 v6, 2, v4
    dd 0xd6460001, 0x04050502    ; 03068: v_lshl_add_u32 v1, v2, 2, v1
    dd 0xbf880f9f    ; 03070: s_wait_alu depctr_va_vdst(0)
    dd 0xd83cacaa, 0x00040301    ; 03074: ds_store_2addr_stride64_b32 v1, v3, v4 offset0:170 offset1:172
    dd 0xd8286200, 0x00000506    ; 0307c: ds_or_b32 v6, v5 offset:25088
    dd 0x8c7e337e    ; 03084: s_or_b32 exec_lo, exec_lo, s51
    dd 0xbfc60000    ; 03088: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 0308c: s_barrier_signal -1
    dd 0xbf94ffff    ; 03090: s_barrier_wait 0xffff
    dd 0xbe812006    ; 03094: s_and_saveexec_b32 s1, s6
    dd 0xbfa5001f    ; 03098: s_cbranch_execz 31
    dd 0xbf88ff83    ; 0309c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd6350001, 0x0401fe42, 0x00000060    ; 030a0: v_mad_u32 v1, s66, 0x60, v0
    dd 0x30040084    ; 030ac: v_lshlrev_b32_e32 v2, 4, v0
    dd 0xbf880f9f    ; 030b0: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc6200, 0x02000002    ; 030b4: ds_load_b128 v[2:5], v2 offset:25088
    dd 0xbfc60000    ; 030bc: s_wait_dscnt 0x0
    dd 0xd71e0002, 0x02010102    ; 030c0: v_bcnt_u32_b32 v2, v2, 0
    dd 0xd71e0003, 0x02010103    ; 030c8: v_bcnt_u32_b32 v3, v3, 0
    dd 0xd71e0004, 0x02010104    ; 030d0: v_bcnt_u32_b32 v4, v4, 0
    dd 0xd71e0005, 0x02010105    ; 030d8: v_bcnt_u32_b32 v5, v5, 0
    dd 0xbf88ff83    ; 030e0: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870113    ; 030e4: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd6560002, 0x04091103    ; 030e8: v_lshl_or_b32 v2, v3, 8, v2
    dd 0xcf451090, 0x00040098, 0x04000503    ; 030f0: v_dual_lshlrev_b32 v3, 16, v4 :: v_dual_lshlrev_b32 v4, 24, v5
    dd 0xbf870001    ; 030fc: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd6580002, 0x04120702    ; 03100: v_or3_b32 v2, v2, v3, v4
    dd 0xbf880f9f    ; 03108: s_wait_alu depctr_va_vdst(0)
    dd 0xee068046, 0x01090000, 0x00000001    ; 0310c: global_store_b32 v1, v2, s[70:71] scale_offset scope:SCOPE_DEV
    dd 0xbfc50000    ; 03118: s_wait_xcnt 0x0
    dd 0x8c7e017e    ; 0311c: s_or_b32 exec_lo, exec_lo, s1
    dd 0x96488648    ; 03120: s_mul_i32 s72, s72, 6
    dd 0xbf870009    ; 03124: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xd4430001, 0x02020048    ; 03128: v_cmp_le_i32_e64 s1, s72, v0
    dd 0xd4440002, 0x02020048    ; 03130: v_cmp_gt_i32_e64 s2, s72, v0
    dd 0xbe832002    ; 03138: s_and_saveexec_b32 s3, s2
    dd 0xbfa50045    ; 0313c: s_cbranch_execz 69
    dd 0xbf88ff83    ; 03140: s_wait_alu depctr_vm_vsrc(0)
    dd 0x160200ab    ; 03144: v_mul_u32_u24_e32 v1, 43, v0
    dd 0xbf870091    ; 03148: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x32020288    ; 0314c: v_lshrrev_b32_e32 v1, 8, v1
    dd 0xd60a0002, 0x04018d01    ; 03150: v_mad_i32_i24 v2, v1, -6, v0
    dd 0x300c0285    ; 03158: v_lshlrev_b32_e32 v6, 5, v1
    dd 0xbf870001    ; 0315c: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd646000a, 0x04190502    ; 03160: v_lshl_add_u32 v10, v2, 2, v6
    dd 0xbf880f9f    ; 03168: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfcaa00, 0x02000006    ; 0316c: ds_load_b128 v[2:5], v6 offset:43520
    dd 0xbf88ff83    ; 03174: s_wait_alu depctr_vm_vsrc(0)
    dd 0xdbfcaa10, 0x06000006    ; 03178: ds_load_b128 v[6:9], v6 offset:43536
    dd 0xbfc60000    ; 03180: s_wait_dscnt 0x0
    dd 0xd8e0acaa, 0x0800000a    ; 03184: ds_load_2addr_stride64_b32 v[8:9], v10 offset0:170 offset1:172
    dd 0xbfc60000    ; 0318c: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 03190: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf111080, 0x00020082, 0x0a000902    ; 03194: v_dual_add_f32 v2, 0, v2 :: v_dual_lshlrev_b32 v10, 2, v9
    dd 0xbf8700c1    ; 031a0: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_1)
    dd 0xc9100503, 0x03020109    ; 031a4: v_dual_add_f32 v3, v3, v2 :: v_dual_mov_b32 v2, v9
    dd 0xbf880f9f    ; 031ac: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d86200, 0x0900000a    ; 031b0: ds_load_b32 v9, v10 offset:25088
    dd 0x06060704    ; 031b8: v_add_f32_e32 v3, v4, v3
    dd 0x06060705    ; 031bc: v_add_f32_e32 v3, v5, v3
    dd 0xbf870091    ; 031c0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06060706    ; 031c4: v_add_f32_e32 v3, v6, v3
    dd 0x06060707    ; 031c8: v_add_f32_e32 v3, v7, v3
    dd 0xbfc60000    ; 031cc: s_wait_dscnt 0x0
    dd 0xd6100001, 0x04050109    ; 031d0: v_bfe_u32 v1, v9, 0, v1
    dd 0xbf870112    ; 031d8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x060606ff, 0x1e3ce508    ; 031dc: v_add_f32_e32 v3, 0x1e3ce508, v3
    dd 0xd71e0001, 0x02010101    ; 031e4: v_bcnt_u32_b32 v1, v1, 0
    dd 0xbf870122    ; 031ec: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xd6fc7c04, 0x04220703    ; 031f0: v_div_scale_f32 v4, null, v3, v3, v8
    dd 0xd6fc6a05, 0x04220708    ; 031f8: v_div_scale_f32 v5, vcc_lo, v8, v3, v8
    dd 0x7e0c5504    ; 03200: v_rcp_f32_e32 v6, v4
    dd 0x7e000000    ; 03204: v_nop
    dd 0xbf870095    ; 03208: s_delay_alu instid0(TRANS32_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6130007, 0x23ca0d04    ; 0320c: v_fma_f32 v7, -v4, v6, 1.0
    dd 0x560c0d07    ; 03214: v_fmac_f32_e32 v6, v7, v6
    dd 0xbf870091    ; 03218: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x100e0d05    ; 0321c: v_mul_f32_e32 v7, v5, v6
    dd 0xd6130009, 0x24160f04    ; 03220: v_fma_f32 v9, -v4, v7, v5
    dd 0xbf870091    ; 03228: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x560e0d09    ; 0322c: v_fmac_f32_e32 v7, v9, v6
    dd 0xd6130004, 0x24160f04    ; 03230: v_fma_f32 v4, -v4, v7, v5
    dd 0xbf870091    ; 03238: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6370004, 0x041e0d04    ; 0323c: v_div_fmas_f32 v4, v4, v6, v7
    dd 0xd6270003, 0x04220704    ; 03244: v_div_fixup_f32 v3, v4, v3, v8
    dd 0xbf870001    ; 0324c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x101e0645    ; 03250: v_mul_f32_e32 v15, s69, v3
    dd 0x8c7e037e    ; 03254: s_or_b32 exec_lo, exec_lo, s3
    dd 0xbfc10000    ; 03258: s_wait_storecnt 0x0
    dd 0xbe804ec1    ; 0325c: s_barrier_signal -1
    dd 0x7e060500    ; 03260: v_readfirstlane_b32 s3, v0
    dd 0xbf089f03    ; 03264: s_cmp_gt_u32 s3, 31
    dd 0xbf94ffff    ; 03268: s_barrier_wait 0xffff
    dd 0xbfa20698    ; 0326c: s_cbranch_scc1 1688
    dd 0x81048f3c    ; 03270: s_add_co_i32 s4, s60, 15
    dd 0xbf870499    ; 03274: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x86039f04    ; 03278: s_ashr_i32 s3, s4, 31
    dd 0x85039c03    ; 0327c: s_lshr_b32 s3, s3, 28
    dd 0xbf8704c9    ; 03280: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_3) | instid1(SALU_CYCLE_1)
    dd 0x81040304    ; 03284: s_add_co_i32 s4, s4, s3
    dd 0xbf04913c    ; 03288: s_cmp_lt_i32 s60, 17
    dd 0x980380c1    ; 0328c: s_cselect_b32 s3, -1, 0
    dd 0x8d05c100    ; 03290: s_xor_b32 s5, s0, -1
    dd 0x8c030305    ; 03294: s_or_b32 s3, s5, s3
    dd 0xbf870499    ; 03298: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0xbe852003    ; 0329c: s_and_saveexec_b32 s5, s3
    dd 0x8d03057e    ; 032a0: s_xor_b32 s3, exec_lo, s5
    dd 0xbfa50005    ; 032a4: s_cbranch_execz 5
    dd 0xbfc10000    ; 032a8: s_wait_storecnt 0x0
    dd 0xee0ac07c, 0x00040000, 0x00000000    ; 032ac: global_inv scope:SCOPE_SE
    dd 0xbfc00000    ; 032b8: s_wait_loadcnt 0x0
    dd 0xbe832203    ; 032bc: s_or_saveexec_b32 s3, s3
    dd 0x862d8404    ; 032c0: s_ashr_i32 s45, s4, 4
    dd 0x8d7e037e    ; 032c4: s_xor_b32 exec_lo, exec_lo, s3
    dd 0xbfa50029    ; 032c8: s_cbranch_execz 41
    dd 0xbf88ff83    ; 032cc: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e060280    ; 032d0: v_mov_b32_e32 v3, 0
    dd 0x8704c12d    ; 032d4: s_lshl1_add_u32 s4, s45, -1
    dd 0x8105c12d    ; 032d8: s_add_co_i32 s5, s45, -1
    dd 0x7e080204    ; 032dc: v_mov_b32_e32 v4, s4
    dd 0xbf880f9f    ; 032e0: s_wait_alu depctr_va_vdst(0)
    dd 0xee0fc034, 0x02180004, 0x00000003    ; 032e4: global_atomic_inc_u32 v4, v3, v4, s[52:53] th:TH_ATOMIC_RETURN scope:SCOPE_DEV
    dd 0xbfc00000    ; 032f0: s_wait_loadcnt 0x0
    dd 0x7c9a0805    ; 032f4: v_cmp_ne_u32_e32 vcc_lo, s5, v4
    dd 0xbfc50000    ; 032f8: s_wait_xcnt 0x0
    dd 0xbe85206a    ; 032fc: s_and_saveexec_b32 s5, vcc_lo
    dd 0xbfa50010    ; 03300: s_cbranch_execz 16
    dd 0xbf880f83    ; 03304: s_wait_alu depctr_va_vdst(0) depctr_vm_vsrc(0)
    dd 0xee050034, 0x00080004, 0x00000003    ; 03308: global_load_b32 v4, v3, s[52:53] scope:SCOPE_DEV
    dd 0xbfc00000    ; 03314: s_wait_loadcnt 0x0
    dd 0x7c96082d    ; 03318: v_cmp_le_u32_e32 vcc_lo, s45, v4
    dd 0xbfa40009    ; 0331c: s_cbranch_vccnz 9
    dd 0x7e080280    ; 03320: v_mov_b32_e32 v4, 0
    dd 0xbf830000    ; 03324: s_sleep 0
    dd 0xbf880f9f    ; 03328: s_wait_alu depctr_va_vdst(0)
    dd 0xee050034, 0x00080005, 0x00000004    ; 0332c: global_load_b32 v5, v4, s[52:53] scope:SCOPE_DEV
    dd 0xbfc00000    ; 03338: s_wait_loadcnt 0x0
    dd 0x7c980a2d    ; 0333c: v_cmp_gt_u32_e32 vcc_lo, s45, v5
    dd 0xbfa4fff8    ; 03340: s_cbranch_vccnz 65528
    dd 0x8c7e057e    ; 03344: s_or_b32 exec_lo, exec_lo, s5
    dd 0xbfc10000    ; 03348: s_wait_storecnt 0x0
    dd 0xee0ac07c, 0x00040000, 0x00000000    ; 0334c: global_inv scope:SCOPE_SE
    dd 0xbfc00000    ; 03358: s_wait_loadcnt 0x0
    dd 0x7e080204    ; 0335c: v_mov_b32_e32 v4, s4
    dd 0xbf880f9f    ; 03360: s_wait_alu depctr_va_vdst(0)
    dd 0xee0fc034, 0x02080000, 0x00000003    ; 03364: global_atomic_inc_u32 v3, v4, s[52:53] scope:SCOPE_DEV
    dd 0xbfc50000    ; 03370: s_wait_xcnt 0x0
    dd 0x8c7e037e    ; 03374: s_or_b32 exec_lo, exec_lo, s3
    dd 0xbf88ff83    ; 03378: s_wait_alu depctr_vm_vsrc(0)
    dd 0x16060083    ; 0337c: v_mul_u32_u24_e32 v3, 3, v0
    dd 0x7e4e0280    ; 03380: v_mov_b32_e32 v39, 0
    dd 0xbf02ff3c, 0x000000c0    ; 03384: s_cmp_gt_i32 s60, 0xc0
    dd 0xbf870092    ; 0338c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x304c0682    ; 03390: v_lshlrev_b32_e32 v38, 2, v3
    dd 0x50484c46    ; 03394: v_add_nc_u64_e32 v[36:37], s[70:71], v[38:39]
    dd 0xbf880f9f    ; 03398: s_wait_alu depctr_va_vdst(0)
    dd 0xbf85000b    ; 0339c: s_clause 0xb
    dd 0xee054046, 0x00000014, 0x00000426    ; 033a0: global_load_b64 v[20:21], v38, s[70:71] offset:4
    dd 0xee054046, 0x00000016, 0x00018426    ; 033ac: global_load_b64 v[22:23], v38, s[70:71] offset:388
    dd 0xee054046, 0x00000018, 0x00030426    ; 033b8: global_load_b64 v[24:25], v38, s[70:71] offset:772
    dd 0xee054046, 0x0000001a, 0x00048426    ; 033c4: global_load_b64 v[26:27], v38, s[70:71] offset:1156
    dd 0xee054046, 0x0000001c, 0x00060426    ; 033d0: global_load_b64 v[28:29], v38, s[70:71] offset:1540
    dd 0xee054046, 0x0000001e, 0x00078426    ; 033dc: global_load_b64 v[30:31], v38, s[70:71] offset:1924
    dd 0xee054046, 0x00000020, 0x00090426    ; 033e8: global_load_b64 v[32:33], v38, s[70:71] offset:2308
    dd 0xee054046, 0x00000022, 0x000a8426    ; 033f4: global_load_b64 v[34:35], v38, s[70:71] offset:2692
    dd 0xee058046, 0x00000004, 0x000c0026    ; 03400: global_load_b96 v[4:6], v38, s[70:71] offset:3072
    dd 0xee058046, 0x00000008, 0x000d8026    ; 0340c: global_load_b96 v[8:10], v38, s[70:71] offset:3456
    dd 0xee058046, 0x0000000c, 0x000f0026    ; 03418: global_load_b96 v[12:14], v38, s[70:71] offset:3840
    dd 0xee058046, 0x00000010, 0x00108026    ; 03424: global_load_b96 v[16:18], v38, s[70:71] offset:4224
    dd 0xbfa103b4    ; 03430: s_cbranch_scc0 948
    dd 0xbf88ff83    ; 03434: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf850012    ; 03438: s_clause 0x12
    dd 0xee05807c, 0x00000026, 0x00120024    ; 0343c: global_load_b96 v[38:40], v[36:37], off offset:4608
    dd 0xee05807c, 0x0000002a, 0x00138024    ; 03448: global_load_b96 v[42:44], v[36:37], off offset:4992
    dd 0xee05807c, 0x0000002e, 0x00150024    ; 03454: global_load_b96 v[46:48], v[36:37], off offset:5376
    dd 0xee05807c, 0x00000032, 0x00168024    ; 03460: global_load_b96 v[50:52], v[36:37], off offset:5760
    dd 0xee05807c, 0x00000036, 0x00180024    ; 0346c: global_load_b96 v[54:56], v[36:37], off offset:6144
    dd 0xee05807c, 0x0000003a, 0x00198024    ; 03478: global_load_b96 v[58:60], v[36:37], off offset:6528
    dd 0xee05807c, 0x0000003e, 0x001b0024    ; 03484: global_load_b96 v[62:64], v[36:37], off offset:6912
    dd 0xee05807c, 0x00000042, 0x001c8024    ; 03490: global_load_b96 v[66:68], v[36:37], off offset:7296
    dd 0xee05807c, 0x00000046, 0x001e0024    ; 0349c: global_load_b96 v[70:72], v[36:37], off offset:7680
    dd 0xee05807c, 0x0000004a, 0x001f8024    ; 034a8: global_load_b96 v[74:76], v[36:37], off offset:8064
    dd 0xee05807c, 0x0000004e, 0x00210024    ; 034b4: global_load_b96 v[78:80], v[36:37], off offset:8448
    dd 0xee05807c, 0x00000052, 0x00228024    ; 034c0: global_load_b96 v[82:84], v[36:37], off offset:8832
    dd 0xee05007c, 0x00000003, 0x000a8024    ; 034cc: global_load_b32 v3, v[36:37], off offset:2688
    dd 0xee05007c, 0x00000007, 0x00090024    ; 034d8: global_load_b32 v7, v[36:37], off offset:2304
    dd 0xee05007c, 0x0000000b, 0x00078024    ; 034e4: global_load_b32 v11, v[36:37], off offset:1920
    dd 0xee05007c, 0x00000013, 0x00060024    ; 034f0: global_load_b32 v19, v[36:37], off offset:1536
    dd 0xee05007c, 0x00000029, 0x00048024    ; 034fc: global_load_b32 v41, v[36:37], off offset:1152
    dd 0xee05007c, 0x0000002d, 0x00030024    ; 03508: global_load_b32 v45, v[36:37], off offset:768
    dd 0xee05007c, 0x00000031, 0x00018024    ; 03514: global_load_b32 v49, v[36:37], off offset:384
    dd 0x7c92008f    ; 03520: v_cmp_lt_u32_e32 vcc_lo, 15, v0
    dd 0x306a0083    ; 03524: v_lshlrev_b32_e32 v53, 3, v0
    dd 0xee05007c, 0x00000039, 0x00000024    ; 03528: global_load_b32 v57, v[36:37], off
    dd 0x842b2dc1    ; 03534: s_lshl_b32 s43, -1, s45
    dd 0x842342c1    ; 03538: s_lshl_b32 s35, -1, s66
    dd 0xbeae0080    ; 0353c: s_mov_b32 s46, 0
    dd 0x4a7a6aff, 0x0000a800    ; 03540: v_add_nc_u32_e32 v61, 0xa800, v53
    dd 0x4a826aff, 0x0000b000    ; 03548: v_add_nc_u32_e32 v65, 0xb000, v53
    dd 0x4a8a6aff, 0x0000b800    ; 03550: v_add_nc_u32_e32 v69, 0xb800, v53
    dd 0xbeac0080    ; 03558: s_mov_b32 s44, 0
    dd 0xbf0c8723    ; 0355c: s_bitcmp0_b32 s35, 7
    dd 0x980380c1    ; 03560: s_cselect_b32 s3, -1, 0
    dd 0xbf0c8623    ; 03564: s_bitcmp0_b32 s35, 6
    dd 0xbfc00018    ; 03568: s_wait_loadcnt 0x18
    dd 0xcf249080, 0x03220080, 0x49032335    ; 0356c: v_dual_cndmask_b32 v53, 0, v34, s3 :: v_dual_cndmask_b32 v73, 0, v35, s3
    dd 0x980480c1    ; 03578: s_cselect_b32 s4, -1, 0
    dd 0xbf0c8523    ; 0357c: s_bitcmp0_b32 s35, 5
    dd 0xcf249080, 0x04200080, 0x5104214d    ; 03580: v_dual_cndmask_b32 v77, 0, v32, s4 :: v_dual_cndmask_b32 v81, 0, v33, s4
    dd 0x980580c1    ; 0358c: s_cselect_b32 s5, -1, 0
    dd 0xbf0c8423    ; 03590: s_bitcmp0_b32 s35, 4
    dd 0xcf249080, 0x051e0080, 0x56051f55    ; 03594: v_dual_cndmask_b32 v85, 0, v30, s5 :: v_dual_cndmask_b32 v86, 0, v31, s5
    dd 0x980680c1    ; 035a0: s_cselect_b32 s6, -1, 0
    dd 0xbf0c8323    ; 035a4: s_bitcmp0_b32 s35, 3
    dd 0xcf249080, 0x061c0080, 0x58061d57    ; 035a8: v_dual_cndmask_b32 v87, 0, v28, s6 :: v_dual_cndmask_b32 v88, 0, v29, s6
    dd 0x980780c1    ; 035b4: s_cselect_b32 s7, -1, 0
    dd 0xbf0c8223    ; 035b8: s_bitcmp0_b32 s35, 2
    dd 0xcf249080, 0x071a0080, 0x5a071b59    ; 035bc: v_dual_cndmask_b32 v89, 0, v26, s7 :: v_dual_cndmask_b32 v90, 0, v27, s7
    dd 0x980880c1    ; 035c8: s_cselect_b32 s8, -1, 0
    dd 0xbf0c8123    ; 035cc: s_bitcmp0_b32 s35, 1
    dd 0xcf249080, 0x08180080, 0x5c08195b    ; 035d0: v_dual_cndmask_b32 v91, 0, v24, s8 :: v_dual_cndmask_b32 v92, 0, v25, s8
    dd 0x980980c1    ; 035dc: s_cselect_b32 s9, -1, 0
    dd 0xbf0c8023    ; 035e0: s_bitcmp0_b32 s35, 0
    dd 0xcf249080, 0x09160080, 0x5e09175d    ; 035e4: v_dual_cndmask_b32 v93, 0, v22, s9 :: v_dual_cndmask_b32 v94, 0, v23, s9
    dd 0x980a80c1    ; 035f0: s_cselect_b32 s10, -1, 0
    dd 0xbf0c872b    ; 035f4: s_bitcmp0_b32 s43, 7
    dd 0xcf249080, 0x0a140080, 0x600a155f    ; 035f8: v_dual_cndmask_b32 v95, 0, v20, s10 :: v_dual_cndmask_b32 v96, 0, v21, s10
    dd 0x980b80c1    ; 03604: s_cselect_b32 s11, -1, 0
    dd 0xbf0c862b    ; 03608: s_bitcmp0_b32 s43, 6
    dd 0xcf249080, 0x0b220080, 0x620b2361    ; 0360c: v_dual_cndmask_b32 v97, 0, v34, s11 :: v_dual_cndmask_b32 v98, 0, v35, s11
    dd 0xbf870142    ; 03618: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_3) | instid1(VALU_DEP_2)
    dd 0xcf41015d, 0x005f015e, 0x5e00605d    ; 0361c: v_dual_add_nc_u32 v93, v93, v95 :: v_dual_add_nc_u32 v94, v94, v96
    dd 0x980c80c1    ; 03628: s_cselect_b32 s12, -1, 0
    dd 0xbf0c852b    ; 0362c: s_bitcmp0_b32 s43, 5
    dd 0xcf249080, 0x0c200080, 0x600c215f    ; 03630: v_dual_cndmask_b32 v95, 0, v32, s12 :: v_dual_cndmask_b32 v96, 0, v33, s12
    dd 0xd6550059, 0x0566b75d    ; 0363c: v_add3_u32 v89, v93, v91, v89
    dd 0xd655005a, 0x056ab95e    ; 03644: v_add3_u32 v90, v94, v92, v90
    dd 0x980d80c1    ; 0364c: s_cselect_b32 s13, -1, 0
    dd 0xbf0c842b    ; 03650: s_bitcmp0_b32 s43, 4
    dd 0xcf249080, 0x0d1e0080, 0x5c0d1f5b    ; 03654: v_dual_cndmask_b32 v91, 0, v30, s13 :: v_dual_cndmask_b32 v92, 0, v31, s13
    dd 0xd6550055, 0x0556af59    ; 03660: v_add3_u32 v85, v89, v87, v85
    dd 0xd6550056, 0x055ab15a    ; 03668: v_add3_u32 v86, v90, v88, v86
    dd 0x980e80c1    ; 03670: s_cselect_b32 s14, -1, 0
    dd 0xbf0c832b    ; 03674: s_bitcmp0_b32 s43, 3
    dd 0xcf249080, 0x0e1c0080, 0x580e1d57    ; 03678: v_dual_cndmask_b32 v87, 0, v28, s14 :: v_dual_cndmask_b32 v88, 0, v29, s14
    dd 0xd6550035, 0x04d69b55    ; 03684: v_add3_u32 v53, v85, v77, v53
    dd 0xd6550049, 0x0526a356    ; 0368c: v_add3_u32 v73, v86, v81, v73
    dd 0x980f80c1    ; 03694: s_cselect_b32 s15, -1, 0
    dd 0xbf0c822b    ; 03698: s_bitcmp0_b32 s43, 2
    dd 0xcf249080, 0x0f1a0080, 0x510f1b4d    ; 0369c: v_dual_cndmask_b32 v77, 0, v26, s15 :: v_dual_cndmask_b32 v81, 0, v27, s15
    dd 0x36aa6aff, 0x00ff00ff    ; 036a8: v_and_b32_e32 v85, 0xff00ff, v53
    dd 0x326a6a88    ; 036b0: v_lshrrev_b32_e32 v53, 8, v53
    dd 0x36ac92ff, 0x00ff00ff    ; 036b4: v_and_b32_e32 v86, 0xff00ff, v73
    dd 0x32929288    ; 036bc: v_lshrrev_b32_e32 v73, 8, v73
    dd 0x981080c1    ; 036c0: s_cselect_b32 s16, -1, 0
    dd 0xbf0c812b    ; 036c4: s_bitcmp0_b32 s43, 1
    dd 0xcf249080, 0x10180080, 0x5a101959    ; 036c8: v_dual_cndmask_b32 v89, 0, v24, s16 :: v_dual_cndmask_b32 v90, 0, v25, s16
    dd 0x366a6aff, 0x00ff00ff    ; 036d4: v_and_b32_e32 v53, 0xff00ff, v53
    dd 0x369292ff, 0x00ff00ff    ; 036dc: v_and_b32_e32 v73, 0xff00ff, v73
    dd 0x981180c1    ; 036e4: s_cselect_b32 s17, -1, 0
    dd 0xbf0c802b    ; 036e8: s_bitcmp0_b32 s43, 0
    dd 0xcf249080, 0x11160080, 0x5e11175d    ; 036ec: v_dual_cndmask_b32 v93, 0, v22, s17 :: v_dual_cndmask_b32 v94, 0, v23, s17
    dd 0x981280c1    ; 036f8: s_cselect_b32 s18, -1, 0
    dd 0xbf0c8f23    ; 036fc: s_bitcmp0_b32 s35, 15
    dd 0xcf249080, 0x12140080, 0x64121563    ; 03700: v_dual_cndmask_b32 v99, 0, v20, s18 :: v_dual_cndmask_b32 v100, 0, v21, s18
    dd 0x981380c1    ; 0370c: s_cselect_b32 s19, -1, 0
    dd 0xbf0c8e23    ; 03710: s_bitcmp0_b32 s35, 14
    dd 0xbf8700b1    ; 03714: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_1)
    dd 0xcf41015d, 0x0063015e, 0x5e00645d    ; 03718: v_dual_add_nc_u32 v93, v93, v99 :: v_dual_add_nc_u32 v94, v94, v100
    dd 0x981480c1    ; 03724: s_cselect_b32 s20, -1, 0
    dd 0xbf0c8d23    ; 03728: s_bitcmp0_b32 s35, 13
    dd 0xd655004d, 0x0536b35d    ; 0372c: v_add3_u32 v77, v93, v89, v77
    dd 0xbf870132    ; 03734: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0xd6550051, 0x0546b55e    ; 03738: v_add3_u32 v81, v94, v90, v81
    dd 0x981580c1    ; 03740: s_cselect_b32 s21, -1, 0
    dd 0xbf0c8c23    ; 03744: s_bitcmp0_b32 s35, 12
    dd 0xd655004d, 0x056eaf4d    ; 03748: v_add3_u32 v77, v77, v87, v91
    dd 0xbf870132    ; 03750: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0xd6550051, 0x0572b151    ; 03754: v_add3_u32 v81, v81, v88, v92
    dd 0x981680c1    ; 0375c: s_cselect_b32 s22, -1, 0
    dd 0xbf0c8b23    ; 03760: s_bitcmp0_b32 s35, 11
    dd 0xd655004d, 0x0586bf4d    ; 03764: v_add3_u32 v77, v77, v95, v97
    dd 0xbf870002    ; 0376c: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd6550051, 0x058ac151    ; 03770: v_add3_u32 v81, v81, v96, v98
    dd 0x981780c1    ; 03778: s_cselect_b32 s23, -1, 0
    dd 0xbf0c8a23    ; 0377c: s_bitcmp0_b32 s35, 10
    dd 0xbfc00014    ; 03780: s_wait_loadcnt 0x14
    dd 0xcf249080, 0x17100080, 0x58171157    ; 03784: v_dual_cndmask_b32 v87, 0, v16, s23 :: v_dual_cndmask_b32 v88, 0, v17, s23
    dd 0xbe9800ff, 0x00ff00ff    ; 03790: s_mov_b32 s24, 0xff00ff
    dd 0xbf870009    ; 03798: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf252080, 0x17120018, 0x5a404d59    ; 0379c: v_dual_cndmask_b32 v89, 0, v18, s23 :: v_dual_bitop2_b32 v90, s24, v77 bitop3:0x40
    dd 0x329a9a88    ; 037a8: v_lshrrev_b32_e32 v77, 8, v77
    dd 0x36b6a2ff, 0x00ff00ff    ; 037ac: v_and_b32_e32 v91, 0xff00ff, v81
    dd 0x32a2a288    ; 037b4: v_lshrrev_b32_e32 v81, 8, v81
    dd 0x981780c1    ; 037b8: s_cselect_b32 s23, -1, 0
    dd 0xbf0c8923    ; 037bc: s_bitcmp0_b32 s35, 9
    dd 0xcf249080, 0x170c0080, 0x5d170d5c    ; 037c0: v_dual_cndmask_b32 v92, 0, v12, s23 :: v_dual_cndmask_b32 v93, 0, v13, s23
    dd 0xbe9800ff, 0x00ff00ff    ; 037cc: s_mov_b32 s24, 0xff00ff
    dd 0xbf870009    ; 037d4: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf252080, 0x170e0018, 0x4d404d5e    ; 037d8: v_dual_cndmask_b32 v94, 0, v14, s23 :: v_dual_bitop2_b32 v77, s24, v77 bitop3:0x40
    dd 0x36a2a2ff, 0x00ff00ff    ; 037e4: v_and_b32_e32 v81, 0xff00ff, v81
    dd 0x981780c1    ; 037ec: s_cselect_b32 s23, -1, 0
    dd 0xbf0c8823    ; 037f0: s_bitcmp0_b32 s35, 8
    dd 0xcf249080, 0x17080080, 0x6017095f    ; 037f4: v_dual_cndmask_b32 v95, 0, v8, s23 :: v_dual_cndmask_b32 v96, 0, v9, s23
    dd 0xd5010061, 0x005e1480    ; 03800: v_cndmask_b32_e64 v97, 0, v10, s23
    dd 0x981780c1    ; 03808: s_cselect_b32 s23, -1, 0
    dd 0xbf0c8f2b    ; 0380c: s_bitcmp0_b32 s43, 15
    dd 0xcf249080, 0x17040080, 0x63170562    ; 03810: v_dual_cndmask_b32 v98, 0, v4, s23 :: v_dual_cndmask_b32 v99, 0, v5, s23
    dd 0xd5010064, 0x005e0c80    ; 0381c: v_cndmask_b32_e64 v100, 0, v6, s23
    dd 0x981780c1    ; 03824: s_cselect_b32 s23, -1, 0
    dd 0xbf0c8e2b    ; 03828: s_bitcmp0_b32 s43, 14
    dd 0xbf870112    ; 0382c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcf41015f, 0x00620160, 0x6000635f    ; 03830: v_dual_add_nc_u32 v95, v95, v98 :: v_dual_add_nc_u32 v96, v96, v99
    dd 0x4ac2c961    ; 0383c: v_add_nc_u32_e32 v97, v97, v100
    dd 0x981880c1    ; 03840: s_cselect_b32 s24, -1, 0
    dd 0xbf0c8d2b    ; 03844: s_bitcmp0_b32 s43, 13
    dd 0xbf870002    ; 03848: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd6550057, 0x055eb95f    ; 0384c: v_add3_u32 v87, v95, v92, v87
    dd 0xd6550058, 0x0562bb60    ; 03854: v_add3_u32 v88, v96, v93, v88
    dd 0xd6550059, 0x0566bd61    ; 0385c: v_add3_u32 v89, v97, v94, v89
    dd 0x981980c1    ; 03864: s_cselect_b32 s25, -1, 0
    dd 0xbf0c8c2b    ; 03868: s_bitcmp0_b32 s43, 12
    dd 0x981a80c1    ; 0386c: s_cselect_b32 s26, -1, 0
    dd 0xbf0c8b2b    ; 03870: s_bitcmp0_b32 s43, 11
    dd 0x981b80c1    ; 03874: s_cselect_b32 s27, -1, 0
    dd 0xbf0c8a2b    ; 03878: s_bitcmp0_b32 s43, 10
    dd 0xcf249080, 0x1b100080, 0x5d1b115c    ; 0387c: v_dual_cndmask_b32 v92, 0, v16, s27 :: v_dual_cndmask_b32 v93, 0, v17, s27
    dd 0xd501005e, 0x006e2480    ; 03888: v_cndmask_b32_e64 v94, 0, v18, s27
    dd 0x981b80c1    ; 03890: s_cselect_b32 s27, -1, 0
    dd 0xbf0c892b    ; 03894: s_bitcmp0_b32 s43, 9
    dd 0xcf249080, 0x1b0c0080, 0x601b0d5f    ; 03898: v_dual_cndmask_b32 v95, 0, v12, s27 :: v_dual_cndmask_b32 v96, 0, v13, s27
    dd 0xd5010061, 0x006e1c80    ; 038a4: v_cndmask_b32_e64 v97, 0, v14, s27
    dd 0x981b80c1    ; 038ac: s_cselect_b32 s27, -1, 0
    dd 0xbf0c882b    ; 038b0: s_bitcmp0_b32 s43, 8
    dd 0xcf249080, 0x1b080080, 0x631b0962    ; 038b4: v_dual_cndmask_b32 v98, 0, v8, s27 :: v_dual_cndmask_b32 v99, 0, v9, s27
    dd 0xd5010064, 0x006e1480    ; 038c0: v_cndmask_b32_e64 v100, 0, v10, s27
    dd 0x981b80c1    ; 038c8: s_cselect_b32 s27, -1, 0
    dd 0xbf0c9723    ; 038cc: s_bitcmp0_b32 s35, 23
    dd 0xcf249080, 0x1b040080, 0x661b0565    ; 038d0: v_dual_cndmask_b32 v101, 0, v4, s27 :: v_dual_cndmask_b32 v102, 0, v5, s27
    dd 0xd5010067, 0x006e0c80    ; 038dc: v_cndmask_b32_e64 v103, 0, v6, s27
    dd 0x981b80c1    ; 038e4: s_cselect_b32 s27, -1, 0
    dd 0xbf0c9623    ; 038e8: s_bitcmp0_b32 s35, 22
    dd 0xbf870112    ; 038ec: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcf410162, 0x00650163, 0x63006662    ; 038f0: v_dual_add_nc_u32 v98, v98, v101 :: v_dual_add_nc_u32 v99, v99, v102
    dd 0x4ac8cf64    ; 038fc: v_add_nc_u32_e32 v100, v100, v103
    dd 0x981c80c1    ; 03900: s_cselect_b32 s28, -1, 0
    dd 0xbf0c9523    ; 03904: s_bitcmp0_b32 s35, 21
    dd 0xbf870002    ; 03908: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd655005c, 0x0572bf62    ; 0390c: v_add3_u32 v92, v98, v95, v92
    dd 0xd655005d, 0x0576c163    ; 03914: v_add3_u32 v93, v99, v96, v93
    dd 0xd655005e, 0x057ac364    ; 0391c: v_add3_u32 v94, v100, v97, v94
    dd 0x981d80c1    ; 03924: s_cselect_b32 s29, -1, 0
    dd 0xbf0c9423    ; 03928: s_bitcmp0_b32 s35, 20
    dd 0x981e80c1    ; 0392c: s_cselect_b32 s30, -1, 0
    dd 0xbf0c9323    ; 03930: s_bitcmp0_b32 s35, 19
    dd 0x981f80c1    ; 03934: s_cselect_b32 s31, -1, 0
    dd 0xbf0c9223    ; 03938: s_bitcmp0_b32 s35, 18
    dd 0x982180c1    ; 0393c: s_cselect_b32 s33, -1, 0
    dd 0xbf0c9123    ; 03940: s_bitcmp0_b32 s35, 17
    dd 0x982280c1    ; 03944: s_cselect_b32 s34, -1, 0
    dd 0xbf0c9023    ; 03948: s_bitcmp0_b32 s35, 16
    dd 0x982380c1    ; 0394c: s_cselect_b32 s35, -1, 0
    dd 0xbf0c972b    ; 03950: s_bitcmp0_b32 s43, 23
    dd 0x982480c1    ; 03954: s_cselect_b32 s36, -1, 0
    dd 0xbf0c962b    ; 03958: s_bitcmp0_b32 s43, 22
    dd 0x982580c1    ; 0395c: s_cselect_b32 s37, -1, 0
    dd 0xbf0c952b    ; 03960: s_bitcmp0_b32 s43, 21
    dd 0x982680c1    ; 03964: s_cselect_b32 s38, -1, 0
    dd 0xbf0c942b    ; 03968: s_bitcmp0_b32 s43, 20
    dd 0x982780c1    ; 0396c: s_cselect_b32 s39, -1, 0
    dd 0xbf0c932b    ; 03970: s_bitcmp0_b32 s43, 19
    dd 0x982880c1    ; 03974: s_cselect_b32 s40, -1, 0
    dd 0xbf0c922b    ; 03978: s_bitcmp0_b32 s43, 18
    dd 0x982980c1    ; 0397c: s_cselect_b32 s41, -1, 0
    dd 0xbf0c912b    ; 03980: s_bitcmp0_b32 s43, 17
    dd 0x982a80c1    ; 03984: s_cselect_b32 s42, -1, 0
    dd 0xbf0c902b    ; 03988: s_bitcmp0_b32 s43, 16
    dd 0x982b80c1    ; 0398c: s_cselect_b32 s43, -1, 0
    dd 0xbfc00013    ; 03990: s_wait_loadcnt 0x13
    dd 0xd501005f, 0x005a4c80    ; 03994: v_cndmask_b32_e64 v95, 0, v38, s22
    dd 0xbfc00012    ; 0399c: s_wait_loadcnt 0x12
    dd 0xd5010060, 0x00565480    ; 039a0: v_cndmask_b32_e64 v96, 0, v42, s21
    dd 0xbfc00011    ; 039a8: s_wait_loadcnt 0x11
    dd 0xd5010061, 0x00525c80    ; 039ac: v_cndmask_b32_e64 v97, 0, v46, s20
    dd 0xbfc00010    ; 039b4: s_wait_loadcnt 0x10
    dd 0xcf249080, 0x13320080, 0x32173262    ; 039b8: v_dual_cndmask_b32 v98, 0, v50, s19 :: v_dual_cndmask_b32 v50, 0, v50, s23
    dd 0xd501002e, 0x00625c80    ; 039c4: v_cndmask_b32_e64 v46, 0, v46, s24
    dd 0xd501002a, 0x00665480    ; 039cc: v_cndmask_b32_e64 v42, 0, v42, s25
    dd 0xd5010026, 0x006a4c80    ; 039d4: v_cndmask_b32_e64 v38, 0, v38, s26
    dd 0xbfc0000b    ; 039dc: s_wait_loadcnt 0xb
    dd 0xd5010063, 0x007a8c80    ; 039e0: v_cndmask_b32_e64 v99, 0, v70, s30
    dd 0xbfc0000a    ; 039e8: s_wait_loadcnt 0xa
    dd 0xd5010064, 0x00769480    ; 039ec: v_cndmask_b32_e64 v100, 0, v74, s29
    dd 0xbfc00009    ; 039f4: s_wait_loadcnt 0x9
    dd 0xd5010065, 0x00729c80    ; 039f8: v_cndmask_b32_e64 v101, 0, v78, s28
    dd 0xbfc00007    ; 03a00: s_wait_loadcnt 0x7
    dd 0xcf249080, 0x1b520080, 0x67030366    ; 03a04: v_dual_cndmask_b32 v102, 0, v82, s27 :: v_dual_cndmask_b32 v103, 0, v3, s3
    dd 0xbfc00006    ; 03a10: s_wait_loadcnt 0x6
    dd 0xd5010068, 0x00120e80    ; 03a14: v_cndmask_b32_e64 v104, 0, v7, s4
    dd 0xbfc00005    ; 03a1c: s_wait_loadcnt 0x5
    dd 0xd5010069, 0x00161680    ; 03a20: v_cndmask_b32_e64 v105, 0, v11, s5
    dd 0xbfc00003    ; 03a28: s_wait_loadcnt 0x3
    dd 0xcf249080, 0x06130080, 0x6b07296a    ; 03a2c: v_dual_cndmask_b32 v106, 0, v19, s6 :: v_dual_cndmask_b32 v107, 0, v41, s7
    dd 0xbfc00002    ; 03a38: s_wait_loadcnt 0x2
    dd 0xd501006c, 0x00225a80    ; 03a3c: v_cndmask_b32_e64 v108, 0, v45, s8
    dd 0xbfc00001    ; 03a44: s_wait_loadcnt 0x1
    dd 0xcf249080, 0x09310080, 0x030b036d    ; 03a48: v_dual_cndmask_b32 v109, 0, v49, s9 :: v_dual_cndmask_b32 v3, 0, v3, s11
    dd 0xbfc00000    ; 03a54: s_wait_loadcnt 0x0
    dd 0xcf249080, 0x0c070080, 0x6e0a3907    ; 03a58: v_dual_cndmask_b32 v7, 0, v7, s12 :: v_dual_cndmask_b32 v110, 0, v57, s10
    dd 0xd501000b, 0x00361680    ; 03a64: v_cndmask_b32_e64 v11, 0, v11, s13
    dd 0xcf249080, 0x0e130080, 0x290f2913    ; 03a6c: v_dual_cndmask_b32 v19, 0, v19, s14 :: v_dual_cndmask_b32 v41, 0, v41, s15
    dd 0xd501002d, 0x00425a80    ; 03a78: v_cndmask_b32_e64 v45, 0, v45, s16
    dd 0xd5010031, 0x00466280    ; 03a80: v_cndmask_b32_e64 v49, 0, v49, s17
    dd 0xcf249080, 0x12390080, 0x6f1f4239    ; 03a88: v_dual_cndmask_b32 v57, 0, v57, s18 :: v_dual_cndmask_b32 v111, 0, v66, s31
    dd 0xd5010070, 0x00867c80    ; 03a94: v_cndmask_b32_e64 v112, 0, v62, s33
    dd 0xd5010071, 0x008a7480    ; 03a9c: v_cndmask_b32_e64 v113, 0, v58, s34
    dd 0xd5010072, 0x008e6c80    ; 03aa4: v_cndmask_b32_e64 v114, 0, v54, s35
    dd 0xd5010052, 0x0092a480    ; 03aac: v_cndmask_b32_e64 v82, 0, v82, s36
    dd 0xd501004e, 0x00969c80    ; 03ab4: v_cndmask_b32_e64 v78, 0, v78, s37
    dd 0xd501004a, 0x009a9480    ; 03abc: v_cndmask_b32_e64 v74, 0, v74, s38
    dd 0xd5010046, 0x009e8c80    ; 03ac4: v_cndmask_b32_e64 v70, 0, v70, s39
    dd 0xd5010042, 0x00a28480    ; 03acc: v_cndmask_b32_e64 v66, 0, v66, s40
    dd 0xd501003e, 0x00a67c80    ; 03ad4: v_cndmask_b32_e64 v62, 0, v62, s41
    dd 0xd501003a, 0x00aa7480    ; 03adc: v_cndmask_b32_e64 v58, 0, v58, s42
    dd 0xcf249080, 0x2b360080, 0x73133336    ; 03ae4: v_dual_cndmask_b32 v54, 0, v54, s43 :: v_dual_cndmask_b32 v115, 0, v51, s19
    dd 0xd5010074, 0x00525e80    ; 03af0: v_cndmask_b32_e64 v116, 0, v47, s20
    dd 0xd5010075, 0x00565680    ; 03af8: v_cndmask_b32_e64 v117, 0, v43, s21
    dd 0xd5010076, 0x005a4e80    ; 03b00: v_cndmask_b32_e64 v118, 0, v39, s22
    dd 0xd5010033, 0x005e6680    ; 03b08: v_cndmask_b32_e64 v51, 0, v51, s23
    dd 0xd501002f, 0x00625e80    ; 03b10: v_cndmask_b32_e64 v47, 0, v47, s24
    dd 0xd501002b, 0x00665680    ; 03b18: v_cndmask_b32_e64 v43, 0, v43, s25
    dd 0xd5010027, 0x006a4e80    ; 03b20: v_cndmask_b32_e64 v39, 0, v39, s26
    dd 0xd5010077, 0x006ea680    ; 03b28: v_cndmask_b32_e64 v119, 0, v83, s27
    dd 0xd5010078, 0x00729e80    ; 03b30: v_cndmask_b32_e64 v120, 0, v79, s28
    dd 0xd5010079, 0x00769680    ; 03b38: v_cndmask_b32_e64 v121, 0, v75, s29
    dd 0xd501007a, 0x007a8e80    ; 03b40: v_cndmask_b32_e64 v122, 0, v71, s30
    dd 0xd501007b, 0x007e8680    ; 03b48: v_cndmask_b32_e64 v123, 0, v67, s31
    dd 0xd501007c, 0x00867e80    ; 03b50: v_cndmask_b32_e64 v124, 0, v63, s33
    dd 0xd501007d, 0x008a7680    ; 03b58: v_cndmask_b32_e64 v125, 0, v59, s34
    dd 0xd501007e, 0x008e6e80    ; 03b60: v_cndmask_b32_e64 v126, 0, v55, s35
    dd 0xd5010053, 0x0092a680    ; 03b68: v_cndmask_b32_e64 v83, 0, v83, s36
    dd 0xd501004f, 0x00969e80    ; 03b70: v_cndmask_b32_e64 v79, 0, v79, s37
    dd 0xd501004b, 0x009a9680    ; 03b78: v_cndmask_b32_e64 v75, 0, v75, s38
    dd 0xd5010047, 0x009e8e80    ; 03b80: v_cndmask_b32_e64 v71, 0, v71, s39
    dd 0xd5010043, 0x00a28680    ; 03b88: v_cndmask_b32_e64 v67, 0, v67, s40
    dd 0xd501003f, 0x00a67e80    ; 03b90: v_cndmask_b32_e64 v63, 0, v63, s41
    dd 0xd501003b, 0x00aa7680    ; 03b98: v_cndmask_b32_e64 v59, 0, v59, s42
    dd 0xcf249080, 0x2b370080, 0x7f133437    ; 03ba0: v_dual_cndmask_b32 v55, 0, v55, s43 :: v_dual_cndmask_b32 v127, 0, v52, s19
    dd 0xd5010080, 0x00526080    ; 03bac: v_cndmask_b32_e64 v128, 0, v48, s20
    dd 0xd5010081, 0x00565880    ; 03bb4: v_cndmask_b32_e64 v129, 0, v44, s21
    dd 0xd5010082, 0x005a5080    ; 03bbc: v_cndmask_b32_e64 v130, 0, v40, s22
    dd 0xd5010034, 0x005e6880    ; 03bc4: v_cndmask_b32_e64 v52, 0, v52, s23
    dd 0xd5010030, 0x00626080    ; 03bcc: v_cndmask_b32_e64 v48, 0, v48, s24
    dd 0xd501002c, 0x00665880    ; 03bd4: v_cndmask_b32_e64 v44, 0, v44, s25
    dd 0xd5010028, 0x006a5080    ; 03bdc: v_cndmask_b32_e64 v40, 0, v40, s26
    dd 0xd5010083, 0x006ea880    ; 03be4: v_cndmask_b32_e64 v131, 0, v84, s27
    dd 0xd5010084, 0x0072a080    ; 03bec: v_cndmask_b32_e64 v132, 0, v80, s28
    dd 0xd5010085, 0x00769880    ; 03bf4: v_cndmask_b32_e64 v133, 0, v76, s29
    dd 0xd5010086, 0x007a9080    ; 03bfc: v_cndmask_b32_e64 v134, 0, v72, s30
    dd 0xd5010087, 0x007e8880    ; 03c04: v_cndmask_b32_e64 v135, 0, v68, s31
    dd 0xd5010088, 0x00868080    ; 03c0c: v_cndmask_b32_e64 v136, 0, v64, s33
    dd 0xd5010089, 0x008a7880    ; 03c14: v_cndmask_b32_e64 v137, 0, v60, s34
    dd 0xd501008a, 0x008e7080    ; 03c1c: v_cndmask_b32_e64 v138, 0, v56, s35
    dd 0xd5010054, 0x0092a880    ; 03c24: v_cndmask_b32_e64 v84, 0, v84, s36
    dd 0xd5010050, 0x0096a080    ; 03c2c: v_cndmask_b32_e64 v80, 0, v80, s37
    dd 0xd501004c, 0x009a9880    ; 03c34: v_cndmask_b32_e64 v76, 0, v76, s38
    dd 0xd5010048, 0x009e9080    ; 03c3c: v_cndmask_b32_e64 v72, 0, v72, s39
    dd 0xd5010044, 0x00a28880    ; 03c44: v_cndmask_b32_e64 v68, 0, v68, s40
    dd 0xd5010040, 0x00a68080    ; 03c4c: v_cndmask_b32_e64 v64, 0, v64, s41
    dd 0xd501003c, 0x00aa7880    ; 03c54: v_cndmask_b32_e64 v60, 0, v60, s42
    dd 0xcf250080, 0x2b380168, 0x67006738    ; 03c5c: v_dual_cndmask_b32 v56, 0, v56, s43 :: v_dual_add_nc_u32 v103, v104, v103
    dd 0x4a060707    ; 03c68: v_add_nc_u32_e32 v3, v7, v3
    dd 0xd6550007, 0x0582bf57    ; 03c6c: v_add3_u32 v7, v87, v95, v96
    dd 0xd6550026, 0x04aa4d5c    ; 03c74: v_add3_u32 v38, v92, v38, v42
    dd 0x4a54e571    ; 03c7c: v_add_nc_u32_e32 v42, v113, v114
    dd 0x4a6c6d3a    ; 03c80: v_add_nc_u32_e32 v54, v58, v54
    dd 0xd655003a, 0x05d6ed58    ; 03c84: v_add3_u32 v58, v88, v118, v117
    dd 0xd6550027, 0x04ae4f5d    ; 03c8c: v_add3_u32 v39, v93, v39, v43
    dd 0xcf41017d, 0x007e013b, 0x3700372b    ; 03c94: v_dual_add_nc_u32 v43, v125, v126 :: v_dual_add_nc_u32 v55, v59, v55
    dd 0xd655003b, 0x06070559    ; 03ca0: v_add3_u32 v59, v89, v130, v129
    dd 0xd6550028, 0x04b2515e    ; 03ca8: v_add3_u32 v40, v94, v40, v44
    dd 0xcf410189, 0x008a013c, 0x3800382c    ; 03cb0: v_dual_add_nc_u32 v44, v137, v138 :: v_dual_add_nc_u32 v56, v60, v56
    dd 0xd655003c, 0x05aad367    ; 03cbc: v_add3_u32 v60, v103, v105, v106
    dd 0xd6550003, 0x044e1703    ; 03cc4: v_add3_u32 v3, v3, v11, v19
    dd 0xd6550007, 0x058ac307    ; 03ccc: v_add3_u32 v7, v7, v97, v98
    dd 0xd655000b, 0x04ca5d26    ; 03cd4: v_add3_u32 v11, v38, v46, v50
    dd 0xd6550013, 0x05bee12a    ; 03cdc: v_add3_u32 v19, v42, v112, v111
    dd 0xd6550026, 0x050a7d36    ; 03ce4: v_add3_u32 v38, v54, v62, v66
    dd 0xd655002a, 0x05cee93a    ; 03cec: v_add3_u32 v42, v58, v116, v115
    dd 0xd6550027, 0x04ce5f27    ; 03cf4: v_add3_u32 v39, v39, v47, v51
    dd 0xd655002b, 0x05eef92b    ; 03cfc: v_add3_u32 v43, v43, v124, v123
    dd 0xd655002e, 0x050e7f37    ; 03d04: v_add3_u32 v46, v55, v63, v67
    dd 0xd655002f, 0x05ff013b    ; 03d0c: v_add3_u32 v47, v59, v128, v127
    dd 0xd6550028, 0x04d26128    ; 03d14: v_add3_u32 v40, v40, v48, v52
    dd 0xd655002c, 0x061f112c    ; 03d1c: v_add3_u32 v44, v44, v136, v135
    dd 0xd6550030, 0x05128138    ; 03d24: v_add3_u32 v48, v56, v64, v68
    dd 0xd6550032, 0x05b2d73c    ; 03d2c: v_add3_u32 v50, v60, v107, v108
    dd 0xd6550003, 0x04b65303    ; 03d34: v_add3_u32 v3, v3, v41, v45
    dd 0x365216ff, 0x00ff00ff    ; 03d3c: v_and_b32_e32 v41, 0xff00ff, v11
    dd 0x32161688    ; 03d44: v_lshrrev_b32_e32 v11, 8, v11
    dd 0x365a0eff, 0x00ff00ff    ; 03d48: v_and_b32_e32 v45, 0xff00ff, v7
    dd 0x320e0e88    ; 03d50: v_lshrrev_b32_e32 v7, 8, v7
    dd 0xd6550013, 0x0592c713    ; 03d54: v_add3_u32 v19, v19, v99, v100
    dd 0xd6550026, 0x052a8d26    ; 03d5c: v_add3_u32 v38, v38, v70, v74
    dd 0x36664eff, 0x00ff00ff    ; 03d64: v_and_b32_e32 v51, 0xff00ff, v39
    dd 0xbe8300ff, 0x00ff00ff    ; 03d6c: s_mov_b32 s3, 0xff00ff
    dd 0xbf870009    ; 03d74: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf552088, 0x00270003, 0x34402a27    ; 03d78: v_dual_lshrrev_b32 v39, 8, v39 :: v_dual_bitop2_b32 v52, s3, v42 bitop3:0x40
    dd 0x32545488    ; 03d84: v_lshrrev_b32_e32 v42, 8, v42
    dd 0xd655002b, 0x05e6f52b    ; 03d88: v_add3_u32 v43, v43, v122, v121
    dd 0xd655002e, 0x052e8f2e    ; 03d90: v_add3_u32 v46, v46, v71, v75
    dd 0x366c50ff, 0x00ff00ff    ; 03d98: v_and_b32_e32 v54, 0xff00ff, v40
    dd 0xbe8300ff, 0x00ff00ff    ; 03da0: s_mov_b32 s3, 0xff00ff
    dd 0xbf870009    ; 03da8: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf552088, 0x00280003, 0x37402f28    ; 03dac: v_dual_lshrrev_b32 v40, 8, v40 :: v_dual_bitop2_b32 v55, s3, v47 bitop3:0x40
    dd 0x325e5e88    ; 03db8: v_lshrrev_b32_e32 v47, 8, v47
    dd 0xd655002c, 0x06170d2c    ; 03dbc: v_add3_u32 v44, v44, v134, v133
    dd 0xd6550030, 0x05329130    ; 03dc4: v_add3_u32 v48, v48, v72, v76
    dd 0xd6550032, 0x05badb32    ; 03dcc: v_add3_u32 v50, v50, v109, v110
    dd 0xd6550003, 0x04e66303    ; 03dd4: v_add3_u32 v3, v3, v49, v57
    dd 0x361616ff, 0x00ff00ff    ; 03ddc: v_and_b32_e32 v11, 0xff00ff, v11
    dd 0x360e0eff, 0x00ff00ff    ; 03de4: v_and_b32_e32 v7, 0xff00ff, v7
    dd 0xd6550013, 0x059acb13    ; 03dec: v_add3_u32 v19, v19, v101, v102
    dd 0xd6550026, 0x054a9d26    ; 03df4: v_add3_u32 v38, v38, v78, v82
    dd 0x364e4eff, 0x00ff00ff    ; 03dfc: v_and_b32_e32 v39, 0xff00ff, v39
    dd 0x365454ff, 0x00ff00ff    ; 03e04: v_and_b32_e32 v42, 0xff00ff, v42
    dd 0xd655002b, 0x05def12b    ; 03e0c: v_add3_u32 v43, v43, v120, v119
    dd 0xd655002e, 0x054e9f2e    ; 03e14: v_add3_u32 v46, v46, v79, v83
    dd 0x365050ff, 0x00ff00ff    ; 03e1c: v_and_b32_e32 v40, 0xff00ff, v40
    dd 0x365e5eff, 0x00ff00ff    ; 03e24: v_and_b32_e32 v47, 0xff00ff, v47
    dd 0xd655002c, 0x060f092c    ; 03e2c: v_add3_u32 v44, v44, v132, v131
    dd 0xd6550030, 0x0552a130    ; 03e34: v_add3_u32 v48, v48, v80, v84
    dd 0x366206ff, 0x00ff00ff    ; 03e3c: v_and_b32_e32 v49, 0xff00ff, v3
    dd 0xbe8300ff, 0x00ff00ff    ; 03e44: s_mov_b32 s3, 0xff00ff
    dd 0xbf8704c9    ; 03e4c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_3) | instid1(SALU_CYCLE_1)
    dd 0xcf552088, 0x00030003, 0x38403203    ; 03e50: v_dual_lshrrev_b32 v3, 8, v3 :: v_dual_bitop2_b32 v56, s3, v50 bitop3:0x40
    dd 0x32646488    ; 03e5c: v_lshrrev_b32_e32 v50, 8, v50
    dd 0x36724cff, 0x00ff00ff    ; 03e60: v_and_b32_e32 v57, 0xff00ff, v38
    dd 0xbe8300ff, 0x00ff00ff    ; 03e68: s_mov_b32 s3, 0xff00ff
    dd 0xcf552088, 0x00260003, 0x3a401326    ; 03e70: v_dual_lshrrev_b32 v38, 8, v38 :: v_dual_bitop2_b32 v58, s3, v19 bitop3:0x40
    dd 0xbe8300ff, 0x00ff00ff    ; 03e7c: s_mov_b32 s3, 0xff00ff
    dd 0xbf8704a9    ; 03e84: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf552088, 0x00130003, 0x3b402e13    ; 03e88: v_dual_lshrrev_b32 v19, 8, v19 :: v_dual_bitop2_b32 v59, s3, v46 bitop3:0x40
    dd 0xbe8300ff, 0x00ff00ff    ; 03e94: s_mov_b32 s3, 0xff00ff
    dd 0xcf552088, 0x002e0003, 0x3c402b2e    ; 03e9c: v_dual_lshrrev_b32 v46, 8, v46 :: v_dual_bitop2_b32 v60, s3, v43 bitop3:0x40
    dd 0xbe8300ff, 0x00ff00ff    ; 03ea8: s_mov_b32 s3, 0xff00ff
    dd 0xbf8704c9    ; 03eb0: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_3) | instid1(SALU_CYCLE_1)
    dd 0xcf552088, 0x002b0003, 0x3e40302b    ; 03eb4: v_dual_lshrrev_b32 v43, 8, v43 :: v_dual_bitop2_b32 v62, s3, v48 bitop3:0x40
    dd 0x32606088    ; 03ec0: v_lshrrev_b32_e32 v48, 8, v48
    dd 0x367e58ff, 0x00ff00ff    ; 03ec4: v_and_b32_e32 v63, 0xff00ff, v44
    dd 0xbe8300ff, 0x00ff00ff    ; 03ecc: s_mov_b32 s3, 0xff00ff
    dd 0xcf552088, 0x002c0003, 0x0340032c    ; 03ed4: v_dual_lshrrev_b32 v44, 8, v44 :: v_dual_bitop2_b32 v3, s3, v3 bitop3:0x40
    dd 0x366464ff, 0x00ff00ff    ; 03ee0: v_and_b32_e32 v50, 0xff00ff, v50
    dd 0xd6550029, 0x04c65339    ; 03ee8: v_add3_u32 v41, v57, v41, v49
    dd 0x364c4cff, 0x00ff00ff    ; 03ef0: v_and_b32_e32 v38, 0xff00ff, v38
    dd 0xd655002d, 0x04e25b3a    ; 03ef8: v_add3_u32 v45, v58, v45, v56
    dd 0x362626ff, 0x00ff00ff    ; 03f00: v_and_b32_e32 v19, 0xff00ff, v19
    dd 0xd6550031, 0x04eeb533    ; 03f08: v_add3_u32 v49, v51, v90, v59
    dd 0x365c5cff, 0x00ff00ff    ; 03f10: v_and_b32_e32 v46, 0xff00ff, v46
    dd 0xd6550033, 0x04f2ab34    ; 03f18: v_add3_u32 v51, v52, v85, v60
    dd 0x365656ff, 0x00ff00ff    ; 03f20: v_and_b32_e32 v43, 0xff00ff, v43
    dd 0xd6550034, 0x04fab736    ; 03f28: v_add3_u32 v52, v54, v91, v62
    dd 0x366060ff, 0x00ff00ff    ; 03f30: v_and_b32_e32 v48, 0xff00ff, v48
    dd 0xd6550036, 0x04fead37    ; 03f38: v_add3_u32 v54, v55, v86, v63
    dd 0x365858ff, 0x00ff00ff    ; 03f40: v_and_b32_e32 v44, 0xff00ff, v44
    dd 0xd6550003, 0x040e1726    ; 03f48: v_add3_u32 v3, v38, v11, v3
    dd 0xd6550007, 0x04ca0f13    ; 03f50: v_add3_u32 v7, v19, v7, v50
    dd 0xd655000b, 0x04ba9b27    ; 03f58: v_add3_u32 v11, v39, v77, v46
    dd 0xd6550013, 0x04ae6b2a    ; 03f60: v_add3_u32 v19, v42, v53, v43
    dd 0xd6550027, 0x04c2a328    ; 03f68: v_add3_u32 v39, v40, v81, v48
    dd 0xd655002b, 0x04b2932f    ; 03f70: v_add3_u32 v43, v47, v73, v44
    dd 0xbe8300ff, 0x000003ff    ; 03f78: s_mov_b32 s3, 0x3ff
    dd 0xbf8704a9    ; 03f80: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf552090, 0x00290003, 0x26402928    ; 03f84: v_dual_lshrrev_b32 v40, 16, v41 :: v_dual_bitop2_b32 v38, s3, v41 bitop3:0x40
    dd 0xbe8300ff, 0x000003ff    ; 03f90: s_mov_b32 s3, 0x3ff
    dd 0xcf552090, 0x00310003, 0x2a40312c    ; 03f98: v_dual_lshrrev_b32 v44, 16, v49 :: v_dual_bitop2_b32 v42, s3, v49 bitop3:0x40
    dd 0xbe8300ff, 0x000003ff    ; 03fa4: s_mov_b32 s3, 0x3ff
    dd 0xbf8704b9    ; 03fac: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf552090, 0x00340003, 0x2e40342f    ; 03fb0: v_dual_lshrrev_b32 v47, 16, v52 :: v_dual_bitop2_b32 v46, s3, v52 bitop3:0x40
    dd 0x36605aff, 0x000003ff    ; 03fbc: v_and_b32_e32 v48, 0x3ff, v45
    dd 0xbe8300ff, 0x000003ff    ; 03fc4: s_mov_b32 s3, 0x3ff
    dd 0xcf552090, 0x002d0003, 0x3240332d    ; 03fcc: v_dual_lshrrev_b32 v45, 16, v45 :: v_dual_bitop2_b32 v50, s3, v51 bitop3:0x40
    dd 0xbe8300ff, 0x000003ff    ; 03fd8: s_mov_b32 s3, 0x3ff
    dd 0xbf8704b9    ; 03fe0: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf552090, 0x00330003, 0x35403633    ; 03fe4: v_dual_lshrrev_b32 v51, 16, v51 :: v_dual_bitop2_b32 v53, s3, v54 bitop3:0x40
    dd 0x326c6c90    ; 03ff0: v_lshrrev_b32_e32 v54, 16, v54
    dd 0xbe8300ff, 0x000003ff    ; 03ff4: s_mov_b32 s3, 0x3ff
    dd 0xcf41208f, 0x00260003, 0x38400337    ; 03ffc: v_dual_add_nc_u32 v55, 15, v38 :: v_dual_bitop2_b32 v56, s3, v3 bitop3:0x40
    dd 0xcf41508f, 0x00280090, 0x3a000339    ; 04008: v_dual_add_nc_u32 v57, 15, v40 :: v_dual_lshrrev_b32 v58, 16, v3
    dd 0xbe8300ff, 0x000003ff    ; 04014: s_mov_b32 s3, 0x3ff
    dd 0xbf8704b9    ; 0401c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf41208f, 0x002a0003, 0x3c400b3b    ; 04020: v_dual_add_nc_u32 v59, 15, v42 :: v_dual_bitop2_b32 v60, s3, v11 bitop3:0x40
    dd 0xcf41508f, 0x002c0090, 0x3f000b3e    ; 0402c: v_dual_add_nc_u32 v62, 15, v44 :: v_dual_lshrrev_b32 v63, 16, v11
    dd 0xbe8300ff, 0x000003ff    ; 04038: s_mov_b32 s3, 0x3ff
    dd 0xcf41208f, 0x002e0003, 0x42402740    ; 04040: v_dual_add_nc_u32 v64, 15, v46 :: v_dual_bitop2_b32 v66, s3, v39 bitop3:0x40
    dd 0x4a5e5e8f    ; 0404c: v_add_nc_u32_e32 v47, 15, v47
    dd 0x32864e90    ; 04050: v_lshrrev_b32_e32 v67, 16, v39
    dd 0xd6560026, 0x04c12129    ; 04054: v_lshl_or_b32 v38, v41, 16, v48
    dd 0x36880eff, 0x000003ff    ; 0405c: v_and_b32_e32 v68, 0x3ff, v7
    dd 0xd6570028, 0x04b5ff29, 0x03ff0000    ; 04064: v_and_or_b32 v40, v41, 0x3ff0000, v45
    dd 0x320e0e90    ; 04070: v_lshrrev_b32_e32 v7, 16, v7
    dd 0xd656002a, 0x04c92131    ; 04074: v_lshl_or_b32 v42, v49, 16, v50
    dd 0x365226ff, 0x000003ff    ; 0407c: v_and_b32_e32 v41, 0x3ff, v19
    dd 0xd657002c, 0x04cdff31, 0x03ff0000    ; 04084: v_and_or_b32 v44, v49, 0x3ff0000, v51
    dd 0x32262690    ; 04090: v_lshrrev_b32_e32 v19, 16, v19
    dd 0xd656002e, 0x04d52134    ; 04094: v_lshl_or_b32 v46, v52, 16, v53
    dd 0x365a56ff, 0x000003ff    ; 0409c: v_and_b32_e32 v45, 0x3ff, v43
    dd 0xd6570030, 0x04d9ff34, 0x03ff0000    ; 040a4: v_and_or_b32 v48, v52, 0x3ff0000, v54
    dd 0x32565690    ; 040b0: v_lshrrev_b32_e32 v43, 16, v43
    dd 0xcf550084, 0x0037008f, 0x33003831    ; 040b4: v_dual_lshrrev_b32 v49, 4, v55 :: v_dual_add_nc_u32 v51, 15, v56
    dd 0xcf550084, 0x0039008f, 0x37003a35    ; 040c0: v_dual_lshrrev_b32 v53, 4, v57 :: v_dual_add_nc_u32 v55, 15, v58
    dd 0xcf550084, 0x003b008f, 0x3b003c39    ; 040cc: v_dual_lshrrev_b32 v57, 4, v59 :: v_dual_add_nc_u32 v59, 15, v60
    dd 0xcf550084, 0x003e008f, 0x3f003f3e    ; 040d8: v_dual_lshrrev_b32 v62, 4, v62 :: v_dual_add_nc_u32 v63, 15, v63
    dd 0xcf550084, 0x0040008f, 0x42004240    ; 040e4: v_dual_lshrrev_b32 v64, 4, v64 :: v_dual_add_nc_u32 v66, 15, v66
    dd 0x328c5e84    ; 040f0: v_lshrrev_b32_e32 v70, 4, v47
    dd 0x4a5e868f    ; 040f4: v_add_nc_u32_e32 v47, 15, v67
    dd 0xd6560032, 0x05112103    ; 040f8: v_lshl_or_b32 v50, v3, 16, v68
    dd 0xd6570034, 0x041dff03, 0x03ff0000    ; 04100: v_and_or_b32 v52, v3, 0x3ff0000, v7
    dd 0xd6560036, 0x04a5210b    ; 0410c: v_lshl_or_b32 v54, v11, 16, v41
    dd 0xd6570038, 0x044dff0b, 0x03ff0000    ; 04114: v_and_or_b32 v56, v11, 0x3ff0000, v19
    dd 0xd656003a, 0x04b52127    ; 04120: v_lshl_or_b32 v58, v39, 16, v45
    dd 0xd657003c, 0x04adff27, 0x03ff0000    ; 04128: v_and_or_b32 v60, v39, 0x3ff0000, v43
    dd 0x32066684    ; 04134: v_lshrrev_b32_e32 v3, 4, v51
    dd 0x320e6e84    ; 04138: v_lshrrev_b32_e32 v7, 4, v55
    dd 0x32167684    ; 0413c: v_lshrrev_b32_e32 v11, 4, v59
    dd 0xcf555084, 0x003f0084, 0x27004213    ; 04140: v_dual_lshrrev_b32 v19, 4, v63 :: v_dual_lshrrev_b32 v39, 4, v66
    dd 0xbf870094    ; 0414c: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf550084, 0x002f0103, 0x03003129    ; 04150: v_dual_lshrrev_b32 v41, 4, v47 :: v_dual_add_nc_u32 v3, v3, v49
    dd 0x4a566b03    ; 0415c: v_add_nc_u32_e32 v43, v3, v53
    dd 0xbf870091    ; 04160: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a0e0f2b    ; 04164: v_add_nc_u32_e32 v7, v43, v7
    dd 0x4a5a7307    ; 04168: v_add_nc_u32_e32 v45, v7, v57
    dd 0xbf870091    ; 0416c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a16172d    ; 04170: v_add_nc_u32_e32 v11, v45, v11
    dd 0x4a5e7d0b    ; 04174: v_add_nc_u32_e32 v47, v11, v62
    dd 0xbf870091    ; 04178: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a26272f    ; 0417c: v_add_nc_u32_e32 v19, v47, v19
    dd 0x4a768113    ; 04180: v_add_nc_u32_e32 v59, v19, v64
    dd 0xbf870091    ; 04184: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a7c4f3b    ; 04188: v_add_nc_u32_e32 v62, v59, v39
    dd 0xd6550027, 0x04a68d3e    ; 0418c: v_add3_u32 v39, v62, v70, v41
    dd 0xbf870091    ; 04194: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a524efa, 0xff091127    ; 04198: v_add_nc_u32_dpp v41, v39, v39 row_shr:1 row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0x4a5252fa, 0xff091229    ; 041a0: v_add_nc_u32_dpp v41, v41, v41 row_shr:2 row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0xbf870091    ; 041a8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a5252fa, 0xff091429    ; 041ac: v_add_nc_u32_dpp v41, v41, v41 row_shr:4 row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0x4a5252fa, 0xff091829    ; 041b4: v_add_nc_u32_dpp v41, v41, v41 row_shr:8 row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0xbf870091    ; 041bc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd7600003, 0x02011f29    ; 041c0: v_readlane_b32 s3, v41, 15
    dd 0xd5010033, 0x01a80680    ; 041c8: v_cndmask_b32_e64 v51, 0, s3, vcc_lo
    dd 0xbf870091    ; 041d0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a526729    ; 041d4: v_add_nc_u32_e32 v41, v41, v51
    dd 0x4c4e4f29    ; 041d8: v_sub_nc_u32_e32 v39, v41, v39
    dd 0xd7600003, 0x02013f29    ; 041dc: v_readlane_b32 s3, v41, 31
    dd 0xbf870002    ; 041e4: s_delay_alu instid0(VALU_DEP_2)
    dd 0xcf410127, 0x00310127, 0x29000333    ; 041e8: v_dual_add_nc_u32 v51, v39, v49 :: v_dual_add_nc_u32 v41, v39, v3
    dd 0x4a6a5727    ; 041f4: v_add_nc_u32_e32 v53, v39, v43
    dd 0xcf410127, 0x00070127, 0x37002d2b    ; 041f8: v_dual_add_nc_u32 v43, v39, v7 :: v_dual_add_nc_u32 v55, v39, v45
    dd 0xbf882f9f    ; 04204: s_wait_alu depctr_va_vdst(2)
    dd 0xd938e0c0, 0x0032263d    ; 04208: ds_store_2addr_b64 v61, v[38:39], v[50:51] offset0:192 offset1:224
    dd 0x4a5a1727    ; 04210: v_add_nc_u32_e32 v45, v39, v11
    dd 0xbf882f9f    ; 04214: s_wait_alu depctr_va_vdst(2)
    dd 0xd9382000, 0x00342841    ; 04218: ds_store_2addr_b64 v65, v[40:41], v[52:53] offset1:32
    dd 0x4a725f27    ; 04220: v_add_nc_u32_e32 v57, v39, v47
    dd 0xbf882f9f    ; 04224: s_wait_alu depctr_va_vdst(2)
    dd 0xd9386040, 0x00362a41    ; 04228: ds_store_2addr_b64 v65, v[42:43], v[54:55] offset0:64 offset1:96
    dd 0x4a5e2727    ; 04230: v_add_nc_u32_e32 v47, v39, v19
    dd 0xcf410127, 0x003b0127, 0x31003e3b    ; 04234: v_dual_add_nc_u32 v59, v39, v59 :: v_dual_add_nc_u32 v49, v39, v62
    dd 0xbf882f9f    ; 04240: s_wait_alu depctr_va_vdst(2)
    dd 0xd938a080, 0x00382c41    ; 04244: ds_store_2addr_b64 v65, v[44:45], v[56:57] offset0:128 offset1:160
    dd 0xbf880f9f    ; 0424c: s_wait_alu depctr_va_vdst(0)
    dd 0xd938e0c0, 0x003a2e41    ; 04250: ds_store_2addr_b64 v65, v[46:47], v[58:59] offset0:192 offset1:224
    dd 0xbf88ff83    ; 04258: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a7a8d31    ; 0425c: v_add_nc_u32_e32 v61, v49, v70
    dd 0xbf880f9f    ; 04260: s_wait_alu depctr_va_vdst(0)
    dd 0xd9382000, 0x003c3045    ; 04264: ds_store_2addr_b64 v69, v[48:49], v[60:61] offset1:32
    dd 0xbfc50000    ; 0426c: s_wait_xcnt 0x0
    dd 0xbe842000    ; 04270: s_and_saveexec_b32 s4, s0
    dd 0xbf870009    ; 04274: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8d04047e    ; 04278: s_xor_b32 s4, exec_lo, s4
    dd 0xbfa50008    ; 0427c: s_cbranch_execz 8
    dd 0xbf068042    ; 04280: s_cmp_eq_u32 s66, 0
    dd 0x7e060280    ; 04284: v_mov_b32_e32 v3, 0
    dd 0x980580c1    ; 04288: s_cselect_b32 s5, -1, 0
    dd 0x7e0e0203    ; 0428c: v_mov_b32_e32 v7, s3
    dd 0x8b2c7e05    ; 04290: s_and_b32 s44, s5, exec_lo
    dd 0xbf880f9f    ; 04294: s_wait_alu depctr_va_vdst(0)
    dd 0xd834ba00, 0x00000703    ; 04298: ds_store_b32 v3, v7 offset:47616
    dd 0x8c7e047e    ; 042a0: s_or_b32 exec_lo, exec_lo, s4
    dd 0xbfa00019    ; 042a4: s_branch 25
    dd 0x8b008f72    ; 042a8: s_and_b32 s0, ttmp6, 15
    dd 0x9301ff72, 0x0004000c    ; 042ac: s_bfe_u32 s1, ttmp6, 0x4000c
    dd 0xbf870499    ; 042b4: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x81018101    ; 042b8: s_add_co_i32 s1, s1, 1
    dd 0x96010175    ; 042bc: s_mul_i32 s1, ttmp9, s1
    dd 0xbf8704b9    ; 042c0: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0x81000100    ; 042c4: s_add_co_i32 s0, s0, s1
    dd 0xbf068002    ; 042c8: s_cmp_eq_u32 s2, 0
    dd 0x98000075    ; 042cc: s_cselect_b32 s0, ttmp9, s0
    dd 0x38000000    ; 042d0: v_or_b32_e32 v0, s0, v0
    dd 0xbe80007e    ; 042d4: s_mov_b32 s0, exec_lo
    dd 0xbf870001    ; 042d8: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d940080    ; 042dc: v_cmpx_eq_u32_e32 0, v0
    dd 0xbfa52113    ; 042e0: s_cbranch_execz 8467
    dd 0xca100080, 0x000000c1    ; 042e4: v_dual_mov_b32 v0, 0 :: v_dual_mov_b32 v1, -1
    dd 0xbf880f9f    ; 042ec: s_wait_alu depctr_va_vdst(0)
    dd 0xee068040, 0x00800000, 0x00000000    ; 042f0: global_store_b32 v0, v1, s[64:65]
    dd 0xbfb60003    ; 042fc: s_sendmsg sendmsg(MSG_DEALLOC_VGPRS)
    dd 0xbfb00000    ; 04300: s_endpgm
    dd 0xbeae00c1    ; 04304: s_mov_b32 s46, -1
    dd 0xbeac0080    ; 04308: s_mov_b32 s44, 0
    dd 0x8b6a2e7e    ; 0430c: s_and_b32 vcc_lo, exec_lo, s46
    dd 0xbfa30261    ; 04310: s_cbranch_vccz 609
    dd 0xbf88ff83    ; 04314: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf850007    ; 04318: s_clause 0x7
    dd 0xee05007c, 0x00000003, 0x000a8024    ; 0431c: global_load_b32 v3, v[36:37], off offset:2688
    dd 0xee05007c, 0x00000007, 0x00090024    ; 04328: global_load_b32 v7, v[36:37], off offset:2304
    dd 0xee05007c, 0x0000000b, 0x00078024    ; 04334: global_load_b32 v11, v[36:37], off offset:1920
    dd 0xee05007c, 0x00000013, 0x00060024    ; 04340: global_load_b32 v19, v[36:37], off offset:1536
    dd 0xee05007c, 0x00000026, 0x00048024    ; 0434c: global_load_b32 v38, v[36:37], off offset:1152
    dd 0xee05007c, 0x00000027, 0x00030024    ; 04358: global_load_b32 v39, v[36:37], off offset:768
    dd 0xee05007c, 0x00000028, 0x00018024    ; 04364: global_load_b32 v40, v[36:37], off offset:384
    dd 0xee05007c, 0x00000029, 0x00000024    ; 04370: global_load_b32 v41, v[36:37], off
    dd 0x7c92008f    ; 0437c: v_cmp_lt_u32_e32 vcc_lo, 15, v0
    dd 0xbfc50000    ; 04380: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 04384: s_wait_alu depctr_vm_vsrc(0)
    dd 0x30480083    ; 04388: v_lshlrev_b32_e32 v36, 3, v0
    dd 0x84142dc1    ; 0438c: s_lshl_b32 s20, -1, s45
    dd 0x841542c1    ; 04390: s_lshl_b32 s21, -1, s66
    dd 0xbf870099    ; 04394: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xbf0c8715    ; 04398: s_bitcmp0_b32 s21, 7
    dd 0x4a4a48ff, 0x0000a800    ; 0439c: v_add_nc_u32_e32 v37, 0xa800, v36
    dd 0x4a5448ff, 0x0000b000    ; 043a4: v_add_nc_u32_e32 v42, 0xb000, v36
    dd 0x4a4848ff, 0x0000b800    ; 043ac: v_add_nc_u32_e32 v36, 0xb800, v36
    dd 0x980380c1    ; 043b4: s_cselect_b32 s3, -1, 0
    dd 0xbf0c8615    ; 043b8: s_bitcmp0_b32 s21, 6
    dd 0xbfc0000c    ; 043bc: s_wait_loadcnt 0xc
    dd 0xcf249080, 0x03220080, 0x2c03232b    ; 043c0: v_dual_cndmask_b32 v43, 0, v34, s3 :: v_dual_cndmask_b32 v44, 0, v35, s3
    dd 0x980480c1    ; 043cc: s_cselect_b32 s4, -1, 0
    dd 0xbf0c8515    ; 043d0: s_bitcmp0_b32 s21, 5
    dd 0xcf249080, 0x04200080, 0x2e04212d    ; 043d4: v_dual_cndmask_b32 v45, 0, v32, s4 :: v_dual_cndmask_b32 v46, 0, v33, s4
    dd 0x980580c1    ; 043e0: s_cselect_b32 s5, -1, 0
    dd 0xbf0c8415    ; 043e4: s_bitcmp0_b32 s21, 4
    dd 0xcf249080, 0x051e0080, 0x30051f2f    ; 043e8: v_dual_cndmask_b32 v47, 0, v30, s5 :: v_dual_cndmask_b32 v48, 0, v31, s5
    dd 0x980680c1    ; 043f4: s_cselect_b32 s6, -1, 0
    dd 0xbf0c8315    ; 043f8: s_bitcmp0_b32 s21, 3
    dd 0xcf249080, 0x061c0080, 0x32061d31    ; 043fc: v_dual_cndmask_b32 v49, 0, v28, s6 :: v_dual_cndmask_b32 v50, 0, v29, s6
    dd 0x980780c1    ; 04408: s_cselect_b32 s7, -1, 0
    dd 0xbf0c8215    ; 0440c: s_bitcmp0_b32 s21, 2
    dd 0xcf249080, 0x071a0080, 0x34071b33    ; 04410: v_dual_cndmask_b32 v51, 0, v26, s7 :: v_dual_cndmask_b32 v52, 0, v27, s7
    dd 0x980880c1    ; 0441c: s_cselect_b32 s8, -1, 0
    dd 0xbf0c8115    ; 04420: s_bitcmp0_b32 s21, 1
    dd 0xcf249080, 0x08180080, 0x36081935    ; 04424: v_dual_cndmask_b32 v53, 0, v24, s8 :: v_dual_cndmask_b32 v54, 0, v25, s8
    dd 0x980980c1    ; 04430: s_cselect_b32 s9, -1, 0
    dd 0xbf0c8015    ; 04434: s_bitcmp0_b32 s21, 0
    dd 0xcf249080, 0x09160080, 0x38091737    ; 04438: v_dual_cndmask_b32 v55, 0, v22, s9 :: v_dual_cndmask_b32 v56, 0, v23, s9
    dd 0x980a80c1    ; 04444: s_cselect_b32 s10, -1, 0
    dd 0xbf0c8714    ; 04448: s_bitcmp0_b32 s20, 7
    dd 0xcf249080, 0x0a140080, 0x3a0a1539    ; 0444c: v_dual_cndmask_b32 v57, 0, v20, s10 :: v_dual_cndmask_b32 v58, 0, v21, s10
    dd 0x980b80c1    ; 04458: s_cselect_b32 s11, -1, 0
    dd 0xbf0c8614    ; 0445c: s_bitcmp0_b32 s20, 6
    dd 0xcf249080, 0x0b220080, 0x230b2322    ; 04460: v_dual_cndmask_b32 v34, 0, v34, s11 :: v_dual_cndmask_b32 v35, 0, v35, s11
    dd 0xbf870142    ; 0446c: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_3) | instid1(VALU_DEP_2)
    dd 0xcf410137, 0x00390138, 0x38003a37    ; 04470: v_dual_add_nc_u32 v55, v55, v57 :: v_dual_add_nc_u32 v56, v56, v58
    dd 0x980c80c1    ; 0447c: s_cselect_b32 s12, -1, 0
    dd 0xbf0c8514    ; 04480: s_bitcmp0_b32 s20, 5
    dd 0xcf249080, 0x0c200080, 0x210c2120    ; 04484: v_dual_cndmask_b32 v32, 0, v32, s12 :: v_dual_cndmask_b32 v33, 0, v33, s12
    dd 0xd6550033, 0x04ce6b37    ; 04490: v_add3_u32 v51, v55, v53, v51
    dd 0xd6550034, 0x04d26d38    ; 04498: v_add3_u32 v52, v56, v54, v52
    dd 0x980d80c1    ; 044a0: s_cselect_b32 s13, -1, 0
    dd 0xbf0c8414    ; 044a4: s_bitcmp0_b32 s20, 4
    dd 0xcf249080, 0x0d1e0080, 0x1f0d1f1e    ; 044a8: v_dual_cndmask_b32 v30, 0, v30, s13 :: v_dual_cndmask_b32 v31, 0, v31, s13
    dd 0xd655002f, 0x04be6333    ; 044b4: v_add3_u32 v47, v51, v49, v47
    dd 0xd6550030, 0x04c26534    ; 044bc: v_add3_u32 v48, v52, v50, v48
    dd 0x980e80c1    ; 044c4: s_cselect_b32 s14, -1, 0
    dd 0xbf0c8314    ; 044c8: s_bitcmp0_b32 s20, 3
    dd 0xcf249080, 0x0e1c0080, 0x1d0e1d1c    ; 044cc: v_dual_cndmask_b32 v28, 0, v28, s14 :: v_dual_cndmask_b32 v29, 0, v29, s14
    dd 0xd655002b, 0x04ae5b2f    ; 044d8: v_add3_u32 v43, v47, v45, v43
    dd 0xd655002c, 0x04b25d30    ; 044e0: v_add3_u32 v44, v48, v46, v44
    dd 0x980f80c1    ; 044e8: s_cselect_b32 s15, -1, 0
    dd 0xbf0c8214    ; 044ec: s_bitcmp0_b32 s20, 2
    dd 0xcf249080, 0x0f1a0080, 0x1b0f1b1a    ; 044f0: v_dual_cndmask_b32 v26, 0, v26, s15 :: v_dual_cndmask_b32 v27, 0, v27, s15
    dd 0x365a56ff, 0x00ff00ff    ; 044fc: v_and_b32_e32 v45, 0xff00ff, v43
    dd 0xbe9000ff, 0x00ff00ff    ; 04504: s_mov_b32 s16, 0xff00ff
    dd 0xbf870009    ; 0450c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf552088, 0x002b0010, 0x2e402c2b    ; 04510: v_dual_lshrrev_b32 v43, 8, v43 :: v_dual_bitop2_b32 v46, s16, v44 bitop3:0x40
    dd 0x32585888    ; 0451c: v_lshrrev_b32_e32 v44, 8, v44
    dd 0x981080c1    ; 04520: s_cselect_b32 s16, -1, 0
    dd 0xbf0c8114    ; 04524: s_bitcmp0_b32 s20, 1
    dd 0xcf249080, 0x10180080, 0x19101918    ; 04528: v_dual_cndmask_b32 v24, 0, v24, s16 :: v_dual_cndmask_b32 v25, 0, v25, s16
    dd 0x365656ff, 0x00ff00ff    ; 04534: v_and_b32_e32 v43, 0xff00ff, v43
    dd 0x365858ff, 0x00ff00ff    ; 0453c: v_and_b32_e32 v44, 0xff00ff, v44
    dd 0x981180c1    ; 04544: s_cselect_b32 s17, -1, 0
    dd 0xbf0c8014    ; 04548: s_bitcmp0_b32 s20, 0
    dd 0xcf249080, 0x11160080, 0x17111716    ; 0454c: v_dual_cndmask_b32 v22, 0, v22, s17 :: v_dual_cndmask_b32 v23, 0, v23, s17
    dd 0x981280c1    ; 04558: s_cselect_b32 s18, -1, 0
    dd 0xbf0c8b15    ; 0455c: s_bitcmp0_b32 s21, 11
    dd 0xcf249080, 0x12140080, 0x15121514    ; 04560: v_dual_cndmask_b32 v20, 0, v20, s18 :: v_dual_cndmask_b32 v21, 0, v21, s18
    dd 0x981380c1    ; 0456c: s_cselect_b32 s19, -1, 0
    dd 0xbf0c8a15    ; 04570: s_bitcmp0_b32 s21, 10
    dd 0xbfc00008    ; 04574: s_wait_loadcnt 0x8
    dd 0xcf249080, 0x13100080, 0x3013112f    ; 04578: v_dual_cndmask_b32 v47, 0, v16, s19 :: v_dual_cndmask_b32 v48, 0, v17, s19
    dd 0xcf250080, 0x13120116, 0x14001431    ; 04584: v_dual_cndmask_b32 v49, 0, v18, s19 :: v_dual_add_nc_u32 v20, v22, v20
    dd 0x4a2a2b17    ; 04590: v_add_nc_u32_e32 v21, v23, v21
    dd 0x981380c1    ; 04594: s_cselect_b32 s19, -1, 0
    dd 0xbf0c8915    ; 04598: s_bitcmp0_b32 s21, 9
    dd 0xcf249080, 0x130c0080, 0x17130d16    ; 0459c: v_dual_cndmask_b32 v22, 0, v12, s19 :: v_dual_cndmask_b32 v23, 0, v13, s19
    dd 0xd5010032, 0x004e1c80    ; 045a8: v_cndmask_b32_e64 v50, 0, v14, s19
    dd 0xd6550014, 0x046a3114    ; 045b0: v_add3_u32 v20, v20, v24, v26
    dd 0xd6550015, 0x046e3315    ; 045b8: v_add3_u32 v21, v21, v25, v27
    dd 0x981380c1    ; 045c0: s_cselect_b32 s19, -1, 0
    dd 0xbf0c8815    ; 045c4: s_bitcmp0_b32 s21, 8
    dd 0xcf249080, 0x13080080, 0x19130918    ; 045c8: v_dual_cndmask_b32 v24, 0, v8, s19 :: v_dual_cndmask_b32 v25, 0, v9, s19
    dd 0xd501001a, 0x004e1480    ; 045d4: v_cndmask_b32_e64 v26, 0, v10, s19
    dd 0xd6550014, 0x047a3914    ; 045dc: v_add3_u32 v20, v20, v28, v30
    dd 0xd6550015, 0x047e3b15    ; 045e4: v_add3_u32 v21, v21, v29, v31
    dd 0x981380c1    ; 045ec: s_cselect_b32 s19, -1, 0
    dd 0xbf0c8b14    ; 045f0: s_bitcmp0_b32 s20, 11
    dd 0xcf249080, 0x13040080, 0x1c13051b    ; 045f4: v_dual_cndmask_b32 v27, 0, v4, s19 :: v_dual_cndmask_b32 v28, 0, v5, s19
    dd 0xd501001d, 0x004e0c80    ; 04600: v_cndmask_b32_e64 v29, 0, v6, s19
    dd 0xd6550014, 0x048a4114    ; 04608: v_add3_u32 v20, v20, v32, v34
    dd 0xd6550015, 0x048e4315    ; 04610: v_add3_u32 v21, v21, v33, v35
    dd 0xbf870004    ; 04618: s_delay_alu instid0(VALU_DEP_4)
    dd 0xcf410118, 0x001b0119, 0x19001c18    ; 0461c: v_dual_add_nc_u32 v24, v24, v27 :: v_dual_add_nc_u32 v25, v25, v28
    dd 0xbe9300ff, 0x00ff00ff    ; 04628: s_mov_b32 s19, 0xff00ff
    dd 0xbf870483    ; 04630: s_delay_alu instid0(VALU_DEP_3) | instid1(SALU_CYCLE_1)
    dd 0xcf41211a, 0x001d0013, 0x1b40141a    ; 04634: v_dual_add_nc_u32 v26, v26, v29 :: v_dual_bitop2_b32 v27, s19, v20 bitop3:0x40
    dd 0xbe9300ff, 0x00ff00ff    ; 04640: s_mov_b32 s19, 0xff00ff
    dd 0xbf870249    ; 04648: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_3) | instid1(VALU_DEP_4)
    dd 0xcf552088, 0x00140013, 0x1c401514    ; 0464c: v_dual_lshrrev_b32 v20, 8, v20 :: v_dual_bitop2_b32 v28, s19, v21 bitop3:0x40
    dd 0x322a2a88    ; 04658: v_lshrrev_b32_e32 v21, 8, v21
    dd 0xd6550016, 0x04be2d18    ; 0465c: v_add3_u32 v22, v24, v22, v47
    dd 0xd6550017, 0x04c22f19    ; 04664: v_add3_u32 v23, v25, v23, v48
    dd 0x362828ff, 0x00ff00ff    ; 0466c: v_and_b32_e32 v20, 0xff00ff, v20
    dd 0xd6550018, 0x04c6651a    ; 04674: v_add3_u32 v24, v26, v50, v49
    dd 0xbe9300ff, 0x00ff00ff    ; 0467c: s_mov_b32 s19, 0xff00ff
    dd 0xbf8704c9    ; 04684: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_3) | instid1(SALU_CYCLE_1)
    dd 0xcf552088, 0x00160013, 0x15401519    ; 04688: v_dual_lshrrev_b32 v25, 8, v22 :: v_dual_bitop2_b32 v21, s19, v21 bitop3:0x40
    dd 0x362c2cff, 0x00ff00ff    ; 04694: v_and_b32_e32 v22, 0xff00ff, v22
    dd 0x36342eff, 0x00ff00ff    ; 0469c: v_and_b32_e32 v26, 0xff00ff, v23
    dd 0xbe9300ff, 0x00ff00ff    ; 046a4: s_mov_b32 s19, 0xff00ff
    dd 0xcf552088, 0x00170013, 0x1d401817    ; 046ac: v_dual_lshrrev_b32 v23, 8, v23 :: v_dual_bitop2_b32 v29, s19, v24 bitop3:0x40
    dd 0x363232ff, 0x00ff00ff    ; 046b8: v_and_b32_e32 v25, 0xff00ff, v25
    dd 0xbf870003    ; 046c0: s_delay_alu instid0(VALU_DEP_3)
    dd 0xcf550088, 0x0018011a, 0x1a002d18    ; 046c4: v_dual_lshrrev_b32 v24, 8, v24 :: v_dual_add_nc_u32 v26, v26, v45
    dd 0xbe9300ff, 0x00ff00ff    ; 046d0: s_mov_b32 s19, 0xff00ff
    dd 0xbf870483    ; 046d8: s_delay_alu instid0(VALU_DEP_3) | instid1(SALU_CYCLE_1)
    dd 0xcf41211d, 0x002e0013, 0x1740171d    ; 046dc: v_dual_add_nc_u32 v29, v29, v46 :: v_dual_bitop2_b32 v23, s19, v23 bitop3:0x40
    dd 0x981380c1    ; 046e8: s_cselect_b32 s19, -1, 0
    dd 0xbf8701a2    ; 046ec: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0x363030ff, 0x00ff00ff    ; 046f0: v_and_b32_e32 v24, 0xff00ff, v24
    dd 0xcf249080, 0x13100080, 0x11131110    ; 046f8: v_dual_cndmask_b32 v16, 0, v16, s19 :: v_dual_cndmask_b32 v17, 0, v17, s19
    dd 0xcf250080, 0x13120117, 0x17002b12    ; 04704: v_dual_cndmask_b32 v18, 0, v18, s19 :: v_dual_add_nc_u32 v23, v23, v43
    dd 0xbe9300ff, 0x000001ff    ; 04710: s_mov_b32 s19, 0x1ff
    dd 0xbf870483    ; 04718: s_delay_alu instid0(VALU_DEP_3) | instid1(SALU_CYCLE_1)
    dd 0xcf412118, 0x002c0013, 0x1e401a18    ; 0471c: v_dual_add_nc_u32 v24, v24, v44 :: v_dual_bitop2_b32 v30, s19, v26 bitop3:0x40
    dd 0xbe9300ff, 0x000001ff    ; 04728: s_mov_b32 s19, 0x1ff
    dd 0xbf8704b9    ; 04730: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf552090, 0x001a0013, 0x1f401d1a    ; 04734: v_dual_lshrrev_b32 v26, 16, v26 :: v_dual_bitop2_b32 v31, s19, v29 bitop3:0x40
    dd 0x36402eff, 0x000001ff    ; 04740: v_and_b32_e32 v32, 0x1ff, v23
    dd 0xbe9300ff, 0x000001ff    ; 04748: s_mov_b32 s19, 0x1ff
    dd 0xcf552090, 0x00170013, 0x21401817    ; 04750: v_dual_lshrrev_b32 v23, 16, v23 :: v_dual_bitop2_b32 v33, s19, v24 bitop3:0x40
    dd 0xcf555090, 0x001d0090, 0x1800181d    ; 0475c: v_dual_lshrrev_b32 v29, 16, v29 :: v_dual_lshrrev_b32 v24, 16, v24
    dd 0xbf0c8a14    ; 04768: s_bitcmp0_b32 s20, 10
    dd 0x981380c1    ; 0476c: s_cselect_b32 s19, -1, 0
    dd 0xbf0c8914    ; 04770: s_bitcmp0_b32 s20, 9
    dd 0xcf249080, 0x130c0080, 0x0d130d0c    ; 04774: v_dual_cndmask_b32 v12, 0, v12, s19 :: v_dual_cndmask_b32 v13, 0, v13, s19
    dd 0xd501000e, 0x004e1c80    ; 04780: v_cndmask_b32_e64 v14, 0, v14, s19
    dd 0x981380c1    ; 04788: s_cselect_b32 s19, -1, 0
    dd 0xbf0c8814    ; 0478c: s_bitcmp0_b32 s20, 8
    dd 0xcf249080, 0x13080080, 0x09130908    ; 04790: v_dual_cndmask_b32 v8, 0, v8, s19 :: v_dual_cndmask_b32 v9, 0, v9, s19
    dd 0xd501000a, 0x004e1480    ; 0479c: v_cndmask_b32_e64 v10, 0, v10, s19
    dd 0x981380c1    ; 047a4: s_cselect_b32 s19, -1, 0
    dd 0xbf870099    ; 047a8: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf249080, 0x13040080, 0x05130504    ; 047ac: v_dual_cndmask_b32 v4, 0, v4, s19 :: v_dual_cndmask_b32 v5, 0, v5, s19
    dd 0xcf250080, 0x13060108, 0x04000406    ; 047b8: v_dual_cndmask_b32 v6, 0, v6, s19 :: v_dual_add_nc_u32 v4, v8, v4
    dd 0xbf870111    ; 047c4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcf410109, 0x0005010a, 0x06000605    ; 047c8: v_dual_add_nc_u32 v5, v9, v5 :: v_dual_add_nc_u32 v6, v10, v6
    dd 0xd6550004, 0x04421904    ; 047d4: v_add3_u32 v4, v4, v12, v16
    dd 0xbf870192    ; 047dc: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd6550005, 0x04461b05    ; 047e0: v_add3_u32 v5, v5, v13, v17
    dd 0xd6550006, 0x044a1d06    ; 047e8: v_add3_u32 v6, v6, v14, v18
    dd 0xbf870003    ; 047f0: s_delay_alu instid0(VALU_DEP_3)
    dd 0x361208ff, 0x00ff00ff    ; 047f4: v_and_b32_e32 v9, 0xff00ff, v4
    dd 0xbe9300ff, 0x00ff00ff    ; 047fc: s_mov_b32 s19, 0xff00ff
    dd 0xbf870483    ; 04804: s_delay_alu instid0(VALU_DEP_3) | instid1(SALU_CYCLE_1)
    dd 0xcf552088, 0x00040013, 0x08400504    ; 04808: v_dual_lshrrev_b32 v4, 8, v4 :: v_dual_bitop2_b32 v8, s19, v5 bitop3:0x40
    dd 0xbe9300ff, 0x00ff00ff    ; 04814: s_mov_b32 s19, 0xff00ff
    dd 0xbf870009    ; 0481c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf552088, 0x00050013, 0x0a400605    ; 04820: v_dual_lshrrev_b32 v5, 8, v5 :: v_dual_bitop2_b32 v10, s19, v6 bitop3:0x40
    dd 0xbe9300ff, 0x00ff00ff    ; 0482c: s_mov_b32 s19, 0xff00ff
    dd 0xbf870482    ; 04834: s_delay_alu instid0(VALU_DEP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf552088, 0x00060013, 0x0d400406    ; 04838: v_dual_lshrrev_b32 v6, 8, v6 :: v_dual_bitop2_b32 v13, s19, v4 bitop3:0x40
    dd 0xbe9300ff, 0x00ff00ff    ; 04844: s_mov_b32 s19, 0xff00ff
    dd 0xbf870482    ; 0484c: s_delay_alu instid0(VALU_DEP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf412108, 0x001b0013, 0x04400508    ; 04850: v_dual_add_nc_u32 v8, v8, v27 :: v_dual_bitop2_b32 v4, s19, v5 bitop3:0x40
    dd 0xbe9300ff, 0x00ff00ff    ; 0485c: s_mov_b32 s19, 0xff00ff
    dd 0xbf870482    ; 04864: s_delay_alu instid0(VALU_DEP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf41210a, 0x001c0013, 0x06400605    ; 04868: v_dual_add_nc_u32 v5, v10, v28 :: v_dual_bitop2_b32 v6, s19, v6 bitop3:0x40
    dd 0xbf870192    ; 04874: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x361810ff, 0x000001ff    ; 04878: v_and_b32_e32 v12, 0x1ff, v8
    dd 0x4a1c2904    ; 04880: v_add_nc_u32_e32 v14, v4, v20
    dd 0xbf8704a3    ; 04884: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf550090, 0x00080106, 0x11001510    ; 04888: v_dual_lshrrev_b32 v16, 16, v8 :: v_dual_add_nc_u32 v17, v6, v21
    dd 0xbe9300ff, 0x000001ff    ; 04894: s_mov_b32 s19, 0x1ff
    dd 0xcf552090, 0x00050013, 0x12400514    ; 0489c: v_dual_lshrrev_b32 v20, 16, v5 :: v_dual_bitop2_b32 v18, s19, v5 bitop3:0x40
    dd 0xd6560004, 0x04792108    ; 048a8: v_lshl_or_b32 v4, v8, 16, v30
    dd 0xd6570006, 0x0469ff08, 0x01ff0000    ; 048b0: v_and_or_b32 v6, v8, 0x1ff0000, v26
    dd 0xd6560008, 0x047d2105    ; 048bc: v_lshl_or_b32 v8, v5, 16, v31
    dd 0xd657000a, 0x0475ff05, 0x01ff0000    ; 048c4: v_and_or_b32 v10, v5, 0x1ff0000, v29
    dd 0xbe9300ff, 0x000001ff    ; 048d0: s_mov_b32 s19, 0x1ff
    dd 0xbf8704b9    ; 048d8: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf41208f, 0x000c0013, 0x15400e05    ; 048dc: v_dual_add_nc_u32 v5, 15, v12 :: v_dual_bitop2_b32 v21, s19, v14 bitop3:0x40
    dd 0xcf41508f, 0x00100090, 0x1b000e1a    ; 048e8: v_dual_add_nc_u32 v26, 15, v16 :: v_dual_lshrrev_b32 v27, 16, v14
    dd 0xbe9300ff, 0x000001ff    ; 048f4: s_mov_b32 s19, 0x1ff
    dd 0xcf41208f, 0x00120013, 0x1d40111c    ; 048fc: v_dual_add_nc_u32 v28, 15, v18 :: v_dual_bitop2_b32 v29, s19, v17 bitop3:0x40
    dd 0xcf41508f, 0x00140090, 0x1f00111e    ; 04908: v_dual_add_nc_u32 v30, 15, v20 :: v_dual_lshrrev_b32 v31, 16, v17
    dd 0xd656000c, 0x0481210e    ; 04914: v_lshl_or_b32 v12, v14, 16, v32
    dd 0xd6570010, 0x045dff0e, 0x01ff0000    ; 0491c: v_and_or_b32 v16, v14, 0x1ff0000, v23
    dd 0xd6560012, 0x04852111    ; 04928: v_lshl_or_b32 v18, v17, 16, v33
    dd 0xd6570014, 0x0461ff11, 0x01ff0000    ; 04930: v_and_or_b32 v20, v17, 0x1ff0000, v24
    dd 0x320a0a84    ; 0493c: v_lshrrev_b32_e32 v5, 4, v5
    dd 0xcf41508f, 0x00150084, 0x11001a0e    ; 04940: v_dual_add_nc_u32 v14, 15, v21 :: v_dual_lshrrev_b32 v17, 4, v26
    dd 0xcf41508f, 0x001b0084, 0x17001c15    ; 0494c: v_dual_add_nc_u32 v21, 15, v27 :: v_dual_lshrrev_b32 v23, 4, v28
    dd 0xcf41508f, 0x001d0084, 0x1e001e18    ; 04958: v_dual_add_nc_u32 v24, 15, v29 :: v_dual_lshrrev_b32 v30, 4, v30
    dd 0xbf870113    ; 04964: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcf41508f, 0x001f0084, 0x0e000e1a    ; 04968: v_dual_add_nc_u32 v26, 15, v31 :: v_dual_lshrrev_b32 v14, 4, v14
    dd 0xcf555084, 0x00150084, 0x1b001815    ; 04974: v_dual_lshrrev_b32 v21, 4, v21 :: v_dual_lshrrev_b32 v27, 4, v24
    dd 0xbfc00007    ; 04980: s_wait_loadcnt 0x7
    dd 0xbf870002    ; 04984: s_delay_alu instid0(VALU_DEP_2)
    dd 0xcf549084, 0x001a0080, 0x1803031d    ; 04988: v_dual_lshrrev_b32 v29, 4, v26 :: v_dual_cndmask_b32 v24, 0, v3, s3
    dd 0xbfc00006    ; 04994: s_wait_loadcnt 0x6
    dd 0xd501001a, 0x00120e80    ; 04998: v_cndmask_b32_e64 v26, 0, v7, s4
    dd 0xbfc00005    ; 049a0: s_wait_loadcnt 0x5
    dd 0xd501001c, 0x00161680    ; 049a4: v_cndmask_b32_e64 v28, 0, v11, s5
    dd 0xbfc00003    ; 049ac: s_wait_loadcnt 0x3
    dd 0xcf249080, 0x06130080, 0x2007261f    ; 049b0: v_dual_cndmask_b32 v31, 0, v19, s6 :: v_dual_cndmask_b32 v32, 0, v38, s7
    dd 0xbfc00001    ; 049bc: s_wait_loadcnt 0x1
    dd 0xcf249080, 0x08270080, 0x22092821    ; 049c0: v_dual_cndmask_b32 v33, 0, v39, s8 :: v_dual_cndmask_b32 v34, 0, v40, s9
    dd 0xbfc00000    ; 049cc: s_wait_loadcnt 0x0
    dd 0xcf249080, 0x0a290080, 0x030b0323    ; 049d0: v_dual_cndmask_b32 v35, 0, v41, s10 :: v_dual_cndmask_b32 v3, 0, v3, s11
    dd 0xd5010007, 0x00320e80    ; 049dc: v_cndmask_b32_e64 v7, 0, v7, s12
    dd 0xd501000b, 0x00361680    ; 049e4: v_cndmask_b32_e64 v11, 0, v11, s13
    dd 0xcf249080, 0x0e130080, 0x260f2613    ; 049ec: v_dual_cndmask_b32 v19, 0, v19, s14 :: v_dual_cndmask_b32 v38, 0, v38, s15
    dd 0xcf249080, 0x10270080, 0x28112827    ; 049f8: v_dual_cndmask_b32 v39, 0, v39, s16 :: v_dual_cndmask_b32 v40, 0, v40, s17
    dd 0xcf250080, 0x1229011a, 0x18001829    ; 04a04: v_dual_cndmask_b32 v41, 0, v41, s18 :: v_dual_add_nc_u32 v24, v26, v24
    dd 0x4a060707    ; 04a10: v_add_nc_u32_e32 v3, v7, v3
    dd 0xbf870112    ; 04a14: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd6550007, 0x047e3918    ; 04a18: v_add3_u32 v7, v24, v28, v31
    dd 0xd6550003, 0x044e1703    ; 04a20: v_add3_u32 v3, v3, v11, v19
    dd 0xbf870112    ; 04a28: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd6550007, 0x04864107    ; 04a2c: v_add3_u32 v7, v7, v32, v33
    dd 0xd6550003, 0x049e4d03    ; 04a34: v_add3_u32 v3, v3, v38, v39
    dd 0xbf870112    ; 04a3c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd6550007, 0x048e4507    ; 04a40: v_add3_u32 v7, v7, v34, v35
    dd 0xd6550003, 0x04a65103    ; 04a48: v_add3_u32 v3, v3, v40, v41
    dd 0xbf870112    ; 04a50: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x36160eff, 0x00ff00ff    ; 04a54: v_and_b32_e32 v11, 0xff00ff, v7
    dd 0x362606ff, 0x00ff00ff    ; 04a5c: v_and_b32_e32 v19, 0xff00ff, v3
    dd 0x32060688    ; 04a64: v_lshrrev_b32_e32 v3, 8, v3
    dd 0xbf870003    ; 04a68: s_delay_alu instid0(VALU_DEP_3)
    dd 0xcf550088, 0x0007010b, 0x0b001607    ; 04a6c: v_dual_lshrrev_b32 v7, 8, v7 :: v_dual_add_nc_u32 v11, v11, v22
    dd 0xbe8300ff, 0x00ff00ff    ; 04a78: s_mov_b32 s3, 0xff00ff
    dd 0xbf870482    ; 04a80: s_delay_alu instid0(VALU_DEP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf412113, 0x00090003, 0x03400309    ; 04a84: v_dual_add_nc_u32 v9, v19, v9 :: v_dual_bitop2_b32 v3, s3, v3 bitop3:0x40
    dd 0xbf870192    ; 04a90: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x360e0eff, 0x00ff00ff    ; 04a94: v_and_b32_e32 v7, 0xff00ff, v7
    dd 0x362616ff, 0x000001ff    ; 04a9c: v_and_b32_e32 v19, 0x1ff, v11
    dd 0xbf870213    ; 04aa4: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x362c12ff, 0x000001ff    ; 04aa8: v_and_b32_e32 v22, 0x1ff, v9
    dd 0x4a061b03    ; 04ab0: v_add_nc_u32_e32 v3, v3, v13
    dd 0xbf870004    ; 04ab4: s_delay_alu instid0(VALU_DEP_4)
    dd 0x4a0e3307    ; 04ab8: v_add_nc_u32_e32 v7, v7, v25
    dd 0xcf555090, 0x00090090, 0x0b000b0d    ; 04abc: v_dual_lshrrev_b32 v13, 16, v9 :: v_dual_lshrrev_b32 v11, 16, v11
    dd 0xbe8300ff, 0x000001ff    ; 04ac8: s_mov_b32 s3, 0x1ff
    dd 0xbf870483    ; 04ad0: s_delay_alu instid0(VALU_DEP_3) | instid1(SALU_CYCLE_1)
    dd 0xcf41208f, 0x00160003, 0x1a400319    ; 04ad4: v_dual_add_nc_u32 v25, 15, v22 :: v_dual_bitop2_b32 v26, s3, v3 bitop3:0x40
    dd 0xbf870002    ; 04ae0: s_delay_alu instid0(VALU_DEP_2)
    dd 0xcf550090, 0x0003008f, 0x0d000d1c    ; 04ae4: v_dual_lshrrev_b32 v28, 16, v3 :: v_dual_add_nc_u32 v13, 15, v13
    dd 0xd6560016, 0x044d2109    ; 04af0: v_lshl_or_b32 v22, v9, 16, v19
    dd 0x36260eff, 0x000001ff    ; 04af8: v_and_b32_e32 v19, 0x1ff, v7
    dd 0xd6570018, 0x042dff09, 0x01ff0000    ; 04b00: v_and_or_b32 v24, v9, 0x1ff0000, v11
    dd 0xcf555090, 0x00070084, 0x09001907    ; 04b0c: v_dual_lshrrev_b32 v7, 16, v7 :: v_dual_lshrrev_b32 v9, 4, v25
    dd 0xcf41508f, 0x001a0084, 0x0d000d0b    ; 04b18: v_dual_add_nc_u32 v11, 15, v26 :: v_dual_lshrrev_b32 v13, 4, v13
    dd 0x4a32388f    ; 04b24: v_add_nc_u32_e32 v25, 15, v28
    dd 0xd656001a, 0x044d2103    ; 04b28: v_lshl_or_b32 v26, v3, 16, v19
    dd 0xbf870194    ; 04b30: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd657001c, 0x041dff03, 0x01ff0000    ; 04b34: v_and_or_b32 v28, v3, 0x1ff0000, v7
    dd 0xcf555084, 0x000b0084, 0x07001903    ; 04b40: v_dual_lshrrev_b32 v3, 4, v11 :: v_dual_lshrrev_b32 v7, 4, v25
    dd 0xbf870091    ; 04b4c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a061303    ; 04b50: v_add_nc_u32_e32 v3, v3, v9
    dd 0x4a161b03    ; 04b54: v_add_nc_u32_e32 v11, v3, v13
    dd 0xbf870091    ; 04b58: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a0e0f0b    ; 04b5c: v_add_nc_u32_e32 v7, v11, v7
    dd 0x4a1a0b07    ; 04b60: v_add_nc_u32_e32 v13, v7, v5
    dd 0xbf870091    ; 04b64: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a1c1d0d    ; 04b68: v_add_nc_u32_e32 v14, v13, v14
    dd 0x4a22230e    ; 04b6c: v_add_nc_u32_e32 v17, v14, v17
    dd 0xbf870091    ; 04b70: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a262b11    ; 04b74: v_add_nc_u32_e32 v19, v17, v21
    dd 0x4a2a2f13    ; 04b78: v_add_nc_u32_e32 v21, v19, v23
    dd 0xbf870091    ; 04b7c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a3e3715    ; 04b80: v_add_nc_u32_e32 v31, v21, v27
    dd 0xd6550005, 0x04763d1f    ; 04b84: v_add3_u32 v5, v31, v30, v29
    dd 0xbf870091    ; 04b8c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a2e0afa, 0xff091105    ; 04b90: v_add_nc_u32_dpp v23, v5, v5 row_shr:1 row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0x4a2e2efa, 0xff091217    ; 04b98: v_add_nc_u32_dpp v23, v23, v23 row_shr:2 row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0xbf870091    ; 04ba0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a2e2efa, 0xff091417    ; 04ba4: v_add_nc_u32_dpp v23, v23, v23 row_shr:4 row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0x4a2e2efa, 0xff091817    ; 04bac: v_add_nc_u32_dpp v23, v23, v23 row_shr:8 row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0xbf870091    ; 04bb4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd7600003, 0x02011f17    ; 04bb8: v_readlane_b32 s3, v23, 15
    dd 0xd5010019, 0x01a80680    ; 04bc0: v_cndmask_b32_e64 v25, 0, s3, vcc_lo
    dd 0xbf870091    ; 04bc8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a323317    ; 04bcc: v_add_nc_u32_e32 v25, v23, v25
    dd 0x4c2e0b19    ; 04bd0: v_sub_nc_u32_e32 v23, v25, v5
    dd 0xd7600003, 0x02013f19    ; 04bd4: v_readlane_b32 s3, v25, 31
    dd 0xbf870002    ; 04bdc: s_delay_alu instid0(VALU_DEP_2)
    dd 0xcf410117, 0x00090117, 0x1900031b    ; 04be0: v_dual_add_nc_u32 v27, v23, v9 :: v_dual_add_nc_u32 v25, v23, v3
    dd 0x4a3a1717    ; 04bec: v_add_nc_u32_e32 v29, v23, v11
    dd 0xcf410117, 0x00070117, 0x0d000d05    ; 04bf0: v_dual_add_nc_u32 v5, v23, v7 :: v_dual_add_nc_u32 v13, v23, v13
    dd 0xbf882f9f    ; 04bfc: s_wait_alu depctr_va_vdst(2)
    dd 0xd938e0c0, 0x001a1625    ; 04c00: ds_store_2addr_b64 v37, v[22:23], v[26:27] offset0:192 offset1:224
    dd 0x4a0e1d17    ; 04c08: v_add_nc_u32_e32 v7, v23, v14
    dd 0xbf882f9f    ; 04c0c: s_wait_alu depctr_va_vdst(2)
    dd 0xd9382000, 0x001c182a    ; 04c10: ds_store_2addr_b64 v42, v[24:25], v[28:29] offset1:32
    dd 0x4a222317    ; 04c18: v_add_nc_u32_e32 v17, v23, v17
    dd 0xbf882f9f    ; 04c1c: s_wait_alu depctr_va_vdst(2)
    dd 0xd9386040, 0x000c042a    ; 04c20: ds_store_2addr_b64 v42, v[4:5], v[12:13] offset0:64 offset1:96
    dd 0xcf410117, 0x00130117, 0x13001509    ; 04c28: v_dual_add_nc_u32 v9, v23, v19 :: v_dual_add_nc_u32 v19, v23, v21
    dd 0x4a163f17    ; 04c34: v_add_nc_u32_e32 v11, v23, v31
    dd 0xbf882f9f    ; 04c38: s_wait_alu depctr_va_vdst(2)
    dd 0xd938a080, 0x0010062a    ; 04c3c: ds_store_2addr_b64 v42, v[6:7], v[16:17] offset0:128 offset1:160
    dd 0xbf881f9f    ; 04c44: s_wait_alu depctr_va_vdst(1)
    dd 0xd938e0c0, 0x0012082a    ; 04c48: ds_store_2addr_b64 v42, v[8:9], v[18:19] offset0:192 offset1:224
    dd 0x4a2a3d0b    ; 04c50: v_add_nc_u32_e32 v21, v11, v30
    dd 0xbf880f9f    ; 04c54: s_wait_alu depctr_va_vdst(0)
    dd 0xd9382000, 0x00140a24    ; 04c58: ds_store_2addr_b64 v36, v[10:11], v[20:21] offset1:32
    dd 0xbe842000    ; 04c60: s_and_saveexec_b32 s4, s0
    dd 0xbfa5000b    ; 04c64: s_cbranch_execz 11
    dd 0xbf068042    ; 04c68: s_cmp_eq_u32 s66, 0
    dd 0x7e060280    ; 04c6c: v_mov_b32_e32 v3, 0
    dd 0x980080c1    ; 04c70: s_cselect_b32 s0, -1, 0
    dd 0x91057e2c    ; 04c74: s_and_not1_b32 s5, s44, exec_lo
    dd 0x8b007e00    ; 04c78: s_and_b32 s0, s0, exec_lo
    dd 0xbf88ff8f    ; 04c7c: s_wait_alu depctr_vm_vsrc(3)
    dd 0x7e080203    ; 04c80: v_mov_b32_e32 v4, s3
    dd 0x8c2c0005    ; 04c84: s_or_b32 s44, s5, s0
    dd 0xbf880f9f    ; 04c88: s_wait_alu depctr_va_vdst(0)
    dd 0xd834ba00, 0x00000403    ; 04c8c: ds_store_b32 v3, v4 offset:47616
    dd 0x8c7e047e    ; 04c94: s_or_b32 exec_lo, exec_lo, s4
    dd 0xbe80202c    ; 04c98: s_and_saveexec_b32 s0, s44
    dd 0xbfa5000a    ; 04c9c: s_cbranch_execz 10
    dd 0xbf0b3f03    ; 04ca0: s_cmp_le_u32 s3, s63
    dd 0xbf88ff83    ; 04ca4: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e060280    ; 04ca8: v_mov_b32_e32 v3, 0
    dd 0x9803c103    ; 04cac: s_cselect_b32 s3, s3, -1
    dd 0xbfc00003    ; 04cb0: s_wait_loadcnt 0x3
    dd 0x7e080203    ; 04cb4: v_mov_b32_e32 v4, s3
    dd 0xbf880f9f    ; 04cb8: s_wait_alu depctr_va_vdst(0)
    dd 0xee068040, 0x02000000, 0x00000003    ; 04cbc: global_store_b32 v3, v4, s[64:65]
    dd 0xbfc50000    ; 04cc8: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 04ccc: s_or_b32 exec_lo, exec_lo, s0
    dd 0xbe802002    ; 04cd0: s_and_saveexec_b32 s0, s2
    dd 0xbfa50011    ; 04cd4: s_cbranch_execz 17
    dd 0xbfc00003    ; 04cd8: s_wait_loadcnt 0x3
    dd 0xbf88ff83    ; 04cdc: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd6350004, 0x0401fe42, 0x00000060    ; 04ce0: v_mad_u32 v4, s66, 0x60, v0
    dd 0x7e0a0280    ; 04cec: v_mov_b32_e32 v5, 0
    dd 0xbf870091    ; 04cf0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x3e080882    ; 04cf4: v_lshlrev_b64_e32 v[4:5], 2, v[4:5]
    dd 0x500c0836    ; 04cf8: v_add_nc_u64_e32 v[6:7], s[54:55], v[4:5]
    dd 0x50080838    ; 04cfc: v_add_nc_u64_e32 v[4:5], s[56:57], v[4:5]
    dd 0xbf880f9f    ; 04d00: s_wait_alu depctr_va_vdst(0)
    dd 0xee06807c, 0x01000000, 0x00000006    ; 04d04: global_store_b32 v[6:7], v2, off
    dd 0xee06807c, 0x07800000, 0x00000004    ; 04d10: global_store_b32 v[4:5], v15, off
    dd 0xbfc50000    ; 04d1c: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 04d20: s_or_b32 exec_lo, exec_lo, s0
    dd 0xbfc60000    ; 04d24: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 04d28: s_barrier_signal -1
    dd 0xbf88ff83    ; 04d2c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e060280    ; 04d30: v_mov_b32_e32 v3, 0
    dd 0xbf94ffff    ; 04d34: s_barrier_wait 0xffff
    dd 0xbf880f9f    ; 04d38: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d8ba00, 0x03000003    ; 04d3c: ds_load_b32 v3, v3 offset:47616
    dd 0xbfc60000    ; 04d44: s_wait_dscnt 0x0
    dd 0x7e000503    ; 04d48: v_readfirstlane_b32 s0, v3
    dd 0xbf0b3f00    ; 04d4c: s_cmp_le_u32 s0, s63
    dd 0x980080c1    ; 04d50: s_cselect_b32 s0, -1, 0
    dd 0x8d01c101    ; 04d54: s_xor_b32 s1, s1, -1
    dd 0xbf870499    ; 04d58: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8b000001    ; 04d5c: s_and_b32 s0, s1, s0
    dd 0xbe812000    ; 04d60: s_and_saveexec_b32 s1, s0
    dd 0xbfa51e72    ; 04d64: s_cbranch_execz 7794
    dd 0xbf88ff83    ; 04d68: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd72c0003, 0x0201ff02, 0x000000ab    ; 04d6c: v_mul_lo_u32 v3, v2, 0xab
    dd 0xbfc00001    ; 04d78: s_wait_loadcnt 0x1
    dd 0xd635000c, 0x0401fe42, 0x00000060    ; 04d7c: v_mad_u32 v12, s66, 0x60, v0
    dd 0xbf870112    ; 04d88: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x3200068b    ; 04d8c: v_lshrrev_b32_e32 v0, 11, v3
    dd 0xd72c0003, 0x0201ff0c, 0x00005556    ; 04d90: v_mul_lo_u32 v3, v12, 0x5556
    dd 0xbf870112    ; 04d9c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd60b0004, 0x0409ff00, 0x00fffff4    ; 04da0: v_mad_u32_u24 v4, v0, 0xfffff4, v2
    dd 0xcf455083, 0x00000091, 0x00000305    ; 04dac: v_dual_lshlrev_b32 v5, 3, v0 :: v_dual_lshrrev_b32 v0, 17, v3
    dd 0xbf870001    ; 04db8: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd6460003, 0x04151104    ; 04dbc: v_lshl_add_u32 v3, v4, 8, v5
    dd 0xbf880f9f    ; 04dc4: s_wait_alu depctr_va_vdst(0)
    dd 0xd9d8ae00, 0x06000003    ; 04dc8: ds_load_b64 v[6:7], v3 offset:44544
    dd 0xbfc60000    ; 04dd0: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 04dd4: s_wait_alu depctr_vm_vsrc(0)
    dd 0x36060cff, 0x0000ffff    ; 04dd8: v_and_b32_e32 v3, 0xffff, v6
    dd 0xbf870091    ; 04de0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a020303    ; 04de4: v_add_nc_u32_e32 v1, v3, v1
    dd 0xcf552084, 0x0001008f, 0x0d400103    ; 04de8: v_dual_lshrrev_b32 v3, 4, v1 :: v_dual_bitop2_b32 v13, 15, v1 bitop3:0x40
    dd 0xbf870091    ; 04df4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a080f03    ; 04df8: v_add_nc_u32_e32 v4, v3, v7
    dd 0xd6fa000a, 0x00e9ff04, 0x000000d0    ; 04dfc: v_mad_nc_u64_u32 v[10:11], v4, 0xd0, s[58:59]
    dd 0xbe84007e    ; 04e08: s_mov_b32 s4, exec_lo
    dd 0xbf870003    ; 04e0c: s_delay_alu instid0(VALU_DEP_3)
    dd 0x7d941a80    ; 04e10: v_cmpx_eq_u32_e32 0, v13
    dd 0xbfa5006b    ; 04e14: s_cbranch_execz 107
    dd 0xcf548090, 0x00060080, 0x05000003    ; 04e18: v_dual_lshrrev_b32 v3, 16, v6 :: v_dual_mov_b32 v5, 0
    dd 0xbf870091    ; 04e24: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4c100303    ; 04e28: v_sub_nc_u32_e32 v8, v3, v1
    dd 0x7c981090    ; 04e2c: v_cmp_gt_u32_e32 vcc_lo, 16, v8
    dd 0x26061090    ; 04e30: v_min_u32_e32 v3, 16, v8
    dd 0xbf880f9f    ; 04e34: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x01000000, 0x0000000a    ; 04e38: global_store_b128 v[10:11], v[2:5], off
    dd 0xbfc50000    ; 04e44: s_wait_xcnt 0x0
    dd 0x8b7e6a7e    ; 04e48: s_and_b32 exec_lo, exec_lo, vcc_lo
    dd 0xbfa5005d    ; 04e4c: s_cbranch_execz 93
    dd 0x4a020683    ; 04e50: v_add_nc_u32_e32 v1, 3, v3
    dd 0xbf88ff83    ; 04e54: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf8700a1    ; 04e58: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x360a029c    ; 04e5c: v_and_b32_e32 v5, 28, v1
    dd 0xbe80007e    ; 04e60: s_mov_b32 s0, exec_lo
    dd 0x7d920b03    ; 04e64: v_cmpx_lt_u32_e32 v3, v5
    dd 0xbfa50022    ; 04e68: s_cbranch_execz 34
    dd 0x4c020b03    ; 04e6c: v_sub_nc_u32_e32 v1, v3, v5
    dd 0x7c981090    ; 04e70: v_cmp_gt_u32_e32 vcc_lo, 16, v8
    dd 0x7e060280    ; 04e74: v_mov_b32_e32 v3, 0
    dd 0xbe810080    ; 04e78: s_mov_b32 s1, 0
    dd 0x02041090    ; 04e7c: v_cndmask_b32_e32 v2, 16, v8, vcc_lo
    dd 0xbf870091    ; 04e80: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x30040482    ; 04e84: v_lshlrev_b32_e32 v2, 2, v2
    dd 0xd6fa0006, 0x0409ff04, 0x000000d0    ; 04e88: v_mad_nc_u64_u32 v[6:7], v4, 0xd0, v[2:3]
    dd 0xbf870091    ; 04e94: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x500c0c3a    ; 04e98: v_add_nc_u64_e32 v[6:7], s[58:59], v[6:7]
    dd 0x500c0cff, 0x00000050    ; 04e9c: v_add_nc_u64_e32 v[6:7], 0x50, v[6:7]
    dd 0xbf880f9f    ; 04ea4: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850002    ; 04ea8: s_clause 0x2
    dd 0xee06807c, 0x00000000, 0xffffc006    ; 04eac: global_store_b32 v[6:7], v0, off offset:-64
    dd 0xee06807c, 0x01800000, 0x00000006    ; 04eb8: global_store_b32 v[6:7], v3, off
    dd 0xee06807c, 0x01800000, 0x00004006    ; 04ec4: global_store_b32 v[6:7], v3, off offset:64
    dd 0xbfc50000    ; 04ed0: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 04ed4: s_wait_alu depctr_vm_vsrc(0)
    dd 0x500c0c84    ; 04ed8: v_add_nc_u64_e32 v[6:7], 4, v[6:7]
    dd 0xd7000201, 0x02010301    ; 04edc: v_add_co_u32 v1, s2, v1, 1
    dd 0x8c010102    ; 04ee4: s_or_b32 s1, s2, s1
    dd 0xbf870009    ; 04ee8: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x917e017e    ; 04eec: s_and_not1_b32 exec_lo, exec_lo, s1
    dd 0xbfa6ffec    ; 04ef0: s_cbranch_execnz 65516
    dd 0x8c7e007e    ; 04ef4: s_or_b32 exec_lo, exec_lo, s0
    dd 0x7c980a90    ; 04ef8: v_cmp_gt_u32_e32 vcc_lo, 16, v5
    dd 0x8b7e6a7e    ; 04efc: s_and_b32 exec_lo, exec_lo, vcc_lo
    dd 0xbfa50030    ; 04f00: s_cbranch_execz 48
    dd 0xca200100, 0x010e0ac4    ; 04f04: v_dual_mov_b32 v1, v0 :: v_dual_add_nc_u32 v14, -4, v5
    dd 0x7e040300    ; 04f0c: v_mov_b32_e32 v2, v0
    dd 0x7c981090    ; 04f10: v_cmp_gt_u32_e32 vcc_lo, 16, v8
    dd 0xbfc00000    ; 04f14: s_wait_loadcnt 0x0
    dd 0xcf208100, 0x00000080, 0x11000003    ; 04f18: v_dual_mov_b32 v3, v0 :: v_dual_mov_b32 v17, 0
    dd 0xbe800080    ; 04f24: s_mov_b32 s0, 0
    dd 0xbf8704c9    ; 04f28: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_3) | instid1(SALU_CYCLE_1)
    dd 0xbe810000    ; 04f2c: s_mov_b32 s1, s0
    dd 0x020a1090    ; 04f30: v_cndmask_b32_e32 v5, 16, v8, vcc_lo
    dd 0xbe820000    ; 04f34: s_mov_b32 s2, s0
    dd 0xbe830000    ; 04f38: s_mov_b32 s3, s0
    dd 0x7e103a02    ; 04f3c: v_mov_b64_e32 v[8:9], s[2:3]
    dd 0x7e0c3a00    ; 04f40: v_mov_b64_e32 v[6:7], s[0:1]
    dd 0xd6460005, 0x02310505    ; 04f44: v_lshl_add_u32 v5, v5, 2, 12
    dd 0xbf870091    ; 04f4c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x36200aff, 0x000000f0    ; 04f50: v_and_b32_e32 v16, 0xf0, v5
    dd 0xd6fa0004, 0x0441ff04, 0x000000d0    ; 04f58: v_mad_nc_u64_u32 v[4:5], v4, 0xd0, v[16:17]
    dd 0xbf870091    ; 04f64: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x5008083a    ; 04f68: v_add_nc_u64_e32 v[4:5], s[58:59], v[4:5]
    dd 0x500808ff, 0x00000050    ; 04f6c: v_add_nc_u64_e32 v[4:5], 0x50, v[4:5]
    dd 0xbf880f9f    ; 04f74: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850002    ; 04f78: s_clause 0x2
    dd 0xee07407c, 0x00000000, 0xffffc004    ; 04f7c: global_store_b128 v[4:5], v[0:3], off offset:-64
    dd 0xee07407c, 0x03000000, 0x00000004    ; 04f88: global_store_b128 v[4:5], v[6:9], off
    dd 0xee07407c, 0x03000000, 0x00004004    ; 04f94: global_store_b128 v[4:5], v[6:9], off offset:64
    dd 0xbfc50000    ; 04fa0: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 04fa4: s_wait_alu depctr_vm_vsrc(0)
    dd 0x50080890    ; 04fa8: v_add_nc_u64_e32 v[4:5], 16, v[4:5]
    dd 0x4a1c1c84    ; 04fac: v_add_nc_u32_e32 v14, 4, v14
    dd 0xbf8704a1    ; 04fb0: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x7c921c8b    ; 04fb4: v_cmp_lt_u32_e32 vcc_lo, 11, v14
    dd 0x8c00006a    ; 04fb8: s_or_b32 s0, vcc_lo, s0
    dd 0x917e007e    ; 04fbc: s_and_not1_b32 exec_lo, exec_lo, s0
    dd 0xbfa6ffec    ; 04fc0: s_cbranch_execnz 65516
    dd 0x8c7e047e    ; 04fc4: s_or_b32 exec_lo, exec_lo, s4
    dd 0xbf88ff83    ; 04fc8: s_wait_alu depctr_vm_vsrc(0)
    dd 0xca220080, 0x03021a82    ; 04fcc: v_dual_mov_b32 v3, 0 :: v_dual_lshlrev_b32 v2, 2, v13
    dd 0xbf870001    ; 04fd4: s_delay_alu instid0(VALU_DEP_1)
    dd 0x5004050a    ; 04fd8: v_add_nc_u64_e32 v[2:3], v[10:11], v[2:3]
    dd 0xbf880f9f    ; 04fdc: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850002    ; 04fe0: s_clause 0x2
    dd 0xee06807c, 0x00000000, 0x00001002    ; 04fe4: global_store_b32 v[2:3], v0, off offset:16
    dd 0xee06807c, 0x07800000, 0x00005002    ; 04ff0: global_store_b32 v[2:3], v15, off offset:80
    dd 0xee06807c, 0x06000000, 0x00009002    ; 04ffc: global_store_b32 v[2:3], v12, off offset:144
    dd 0xbfb60003    ; 05008: s_sendmsg sendmsg(MSG_DEALLOC_VGPRS)
    dd 0xbfb00000    ; 0500c: s_endpgm
    dd 0xbf88ff83    ; 05010: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf552085, 0x0000009f, 0x01400033    ; 05014: v_dual_lshrrev_b32 v51, 5, v0 :: v_dual_bitop2_b32 v1, 31, v0 bitop3:0x40
    dd 0xbf42f244    ; 05020: s_cmp_eq_f32 s68, 1.0
    dd 0xbe9a003c    ; 05024: s_mov_b32 s26, s60
    dd 0xbf870001    ; 05028: s_delay_alu instid0(VALU_DEP_1)
    dd 0xcf410022, 0x00330024, 0x0200010c    ; 0502c: v_dual_add_nc_u32 v12, s34, v51 :: v_dual_add_nc_u32 v2, s36, v1
    dd 0x160866ff, 0x000000c4    ; 05038: v_mul_u32_u24_e32 v4, 0xc4, v51
    dd 0x980080c1    ; 05040: s_cselect_b32 s0, -1, 0
    dd 0xbe84007e    ; 05044: s_mov_b32 s4, exec_lo
    dd 0x7d88183c    ; 05048: v_cmpx_gt_i32_e32 s60, v12
    dd 0xbfa501a5    ; 0504c: s_cbranch_execz 421
    dd 0x340a189f    ; 05050: v_ashrrev_i32_e32 v5, 31, v12
    dd 0xbe85007e    ; 05054: s_mov_b32 s5, exec_lo
    dd 0x7d88043d    ; 05058: v_cmpx_gt_i32_e32 s61, v2
    dd 0xbfa500cb    ; 0505c: s_cbranch_execz 203
    dd 0xd6460003, 0x04110501    ; 05060: v_lshl_add_u32 v3, v1, 2, v4
    dd 0xbf880f9f    ; 05068: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d80000, 0x06000003    ; 0506c: ds_load_b32 v6, v3
    dd 0xd8d80c40, 0x07000003    ; 05074: ds_load_b32 v7, v3 offset:3136
    dd 0xbfc00000    ; 0507c: s_wait_loadcnt 0x0
    dd 0xd8d81880, 0x08000003    ; 05080: ds_load_b32 v8, v3 offset:6272
    dd 0xd8d824c0, 0x09000003    ; 05088: ds_load_b32 v9, v3 offset:9408
    dd 0xd8d83100, 0x0a000003    ; 05090: ds_load_b32 v10, v3 offset:12544
    dd 0xd8d83d40, 0x0b000003    ; 05098: ds_load_b32 v11, v3 offset:15680
    dd 0xd8d84980, 0x0d000003    ; 050a0: ds_load_b32 v13, v3 offset:18816
    dd 0xbf88ff83    ; 050a8: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd8d855c0, 0x03000003    ; 050ac: ds_load_b32 v3, v3 offset:21952
    dd 0xbfc60007    ; 050b4: s_wait_dscnt 0x7
    dd 0x060c0c80    ; 050b8: v_add_f32_e32 v6, 0, v6
    dd 0xbfc60006    ; 050bc: s_wait_dscnt 0x6
    dd 0xbf8700a1    ; 050c0: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x060c0f06    ; 050c4: v_add_f32_e32 v6, v6, v7
    dd 0xbfc60005    ; 050c8: s_wait_dscnt 0x5
    dd 0x060c1106    ; 050cc: v_add_f32_e32 v6, v6, v8
    dd 0xbfc60004    ; 050d0: s_wait_dscnt 0x4
    dd 0xbf8700a1    ; 050d4: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x060c1306    ; 050d8: v_add_f32_e32 v6, v6, v9
    dd 0xbfc60003    ; 050dc: s_wait_dscnt 0x3
    dd 0x060c1506    ; 050e0: v_add_f32_e32 v6, v6, v10
    dd 0xbfc60002    ; 050e4: s_wait_dscnt 0x2
    dd 0xbf8700a1    ; 050e8: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x060c1706    ; 050ec: v_add_f32_e32 v6, v6, v11
    dd 0xbfc60001    ; 050f0: s_wait_dscnt 0x1
    dd 0x060c1b06    ; 050f4: v_add_f32_e32 v6, v6, v13
    dd 0xbfc60000    ; 050f8: s_wait_dscnt 0x0
    dd 0xbf870091    ; 050fc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06060706    ; 05100: v_add_f32_e32 v3, v6, v3
    dd 0xd6fc7c06, 0x040c8844    ; 05104: v_div_scale_f32 v6, null, s68, s68, v3
    dd 0xd6fc6a07, 0x040c8903    ; 0510c: v_div_scale_f32 v7, vcc_lo, v3, s68, v3
    dd 0xbf8702a2    ; 05114: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(TRANS32_DEP_1)
    dd 0x7e105506    ; 05118: v_rcp_f32_e32 v8, v6
    dd 0x7e000000    ; 0511c: v_nop
    dd 0xd6130009, 0x23ca1106    ; 05120: v_fma_f32 v9, -v6, v8, 1.0
    dd 0xbf870091    ; 05128: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x56101109    ; 0512c: v_fmac_f32_e32 v8, v9, v8
    dd 0x10121107    ; 05130: v_mul_f32_e32 v9, v7, v8
    dd 0xbf870091    ; 05134: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd613000a, 0x241e1306    ; 05138: v_fma_f32 v10, -v6, v9, v7
    dd 0x5612110a    ; 05140: v_fmac_f32_e32 v9, v10, v8
    dd 0xbf870091    ; 05144: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6130006, 0x241e1306    ; 05148: v_fma_f32 v6, -v6, v9, v7
    dd 0xd6370006, 0x04261106    ; 05150: v_div_fmas_f32 v6, v6, v8, v9
    dd 0xbf870091    ; 05158: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6270006, 0x040c8906    ; 0515c: v_div_fixup_f32 v6, v6, s68, v3
    dd 0xd5010006, 0x00020706    ; 05164: v_cndmask_b32_e64 v6, v6, v3, s0
    dd 0xbe82007e    ; 0516c: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 05170: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d3c0cff, 0x41a00000    ; 05174: v_cmpx_nlt_f32_e32 0x41a00000, v6
    dd 0xbfa50051    ; 0517c: s_cbranch_execz 81
    dd 0xbf88ff83    ; 05180: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd5080103, 0x0201ff06, 0xbfb8aa3b    ; 05184: v_mul_f32_e64 v3, |v6|, 0xbfb8aa3b
    dd 0xd41b016a, 0x0201ff06, 0x42ce8ed0    ; 05190: v_cmp_ngt_f32_e64 vcc_lo, |v6|, 0x42ce8ed0
    dd 0xd41e0101, 0x0201ff06, 0xc2b17218    ; 0519c: v_cmp_nlt_f32_e64 s1, |v6|, 0xc2b17218
    dd 0xbf870123    ; 051a8: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x7e104703    ; 051ac: v_rndne_f32_e32 v8, v3
    dd 0xd6130109, 0x840dff06, 0xbfb8aa3b    ; 051b0: v_fma_f32 v9, |v6|, 0xbfb8aa3b, -v3
    dd 0x08061103    ; 051bc: v_sub_f32_e32 v3, v3, v8
    dd 0xbf870122    ; 051c0: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xd6130109, 0x0425ff06, 0xb2a5705f    ; 051c4: v_fma_f32 v9, |v6|, 0xb2a5705f, v9
    dd 0x7e101108    ; 051d0: v_cvt_i32_f32_e32 v8, v8
    dd 0x06061303    ; 051d4: v_add_f32_e32 v3, v3, v9
    dd 0xbf8702a1    ; 051d8: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(TRANS32_DEP_1)
    dd 0x7e064b03    ; 051dc: v_exp_f32_e32 v3, v3
    dd 0x7e000000    ; 051e0: v_nop
    dd 0xd71c0003, 0x02021103    ; 051e4: v_ldexp_f32 v3, v3, v8
    dd 0xbf870091    ; 051ec: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x02060680    ; 051f0: v_cndmask_b32_e32 v3, 0, v3, vcc_lo
    dd 0xd5010003, 0x000606ff, 0x7f800000    ; 051f4: v_cndmask_b32_e64 v3, 0x7f800000, v3, s1
    dd 0xbe81007e    ; 05200: s_mov_b32 s1, exec_lo
    dd 0xbf870001    ; 05204: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d3606ff, 0x3c23d70a    ; 05208: v_cmpx_ngt_f32_e32 0x3c23d70a, v3
    dd 0x8d01017e    ; 05210: s_xor_b32 s1, exec_lo, s1
    dd 0xbfa5001e    ; 05214: s_cbranch_execz 30
    dd 0x060e06f2    ; 05218: v_add_f32_e32 v7, 1.0, v3
    dd 0xbf870131    ; 0521c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0x7c280eff, 0x00800000    ; 05220: v_cmp_gt_f32_e32 vcc_lo, 0x800000, v7
    dd 0xd5010008, 0x01a94080    ; 05228: v_cndmask_b32_e64 v8, 0, 32, vcc_lo
    dd 0xd5010009, 0x01a9fe80, 0x41b17218    ; 05230: v_cndmask_b32_e64 v9, 0, 0x41b17218, vcc_lo
    dd 0xd71c0007, 0x02021107    ; 0523c: v_ldexp_f32 v7, v7, v8
    dd 0xbf8702a1    ; 05244: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(TRANS32_DEP_1)
    dd 0x7e0e4f07    ; 05248: v_log_f32_e32 v7, v7
    dd 0x7e000000    ; 0524c: v_nop
    dd 0x10100eff, 0x3f317217    ; 05250: v_mul_f32_e32 v8, 0x3f317217, v7
    dd 0xd411016a, 0x0201ff07, 0x7f800000    ; 05258: v_cmp_lt_f32_e64 vcc_lo, |v7|, 0x7f800000
    dd 0xbf870092    ; 05264: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd613000a, 0x8421ff07, 0x3f317217    ; 05268: v_fma_f32 v10, v7, 0x3f317217, -v8
    dd 0x58141507, 0x3377d1cf    ; 05274: v_fmamk_f32 v10, v7, 0x3377d1cf, v10
    dd 0xbf870091    ; 0527c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06101508    ; 05280: v_add_f32_e32 v8, v8, v10
    dd 0x020e1107    ; 05284: v_cndmask_b32_e32 v7, v7, v8, vcc_lo
    dd 0xbf870001    ; 05288: s_delay_alu instid0(VALU_DEP_1)
    dd 0x080e1307    ; 0528c: v_sub_f32_e32 v7, v7, v9
    dd 0xbe813001    ; 05290: s_and_not1_saveexec_b32 s1, s1
    dd 0x100e06ff, 0xbeaaaaab    ; 05294: v_mul_f32_e32 v7, 0xbeaaaaab, v3
    dd 0xbf870091    ; 0529c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x060e0ef0    ; 052a0: v_add_f32_e32 v7, 0.5, v7
    dd 0x100e0f03    ; 052a4: v_mul_f32_e32 v7, v3, v7
    dd 0xbf870091    ; 052a8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x080e0ef2    ; 052ac: v_sub_f32_e32 v7, 1.0, v7
    dd 0x100e0f03    ; 052b0: v_mul_f32_e32 v7, v3, v7
    dd 0x8c7e017e    ; 052b4: s_or_b32 exec_lo, exec_lo, s1
    dd 0x2c060c80    ; 052b8: v_max_num_f32_e32 v3, 0, v6
    dd 0xbf870001    ; 052bc: s_delay_alu instid0(VALU_DEP_1)
    dd 0x060c0f03    ; 052c0: v_add_f32_e32 v6, v3, v7
    dd 0x8c7e027e    ; 052c4: s_or_b32 exec_lo, exec_lo, s2
    dd 0xd6fa0008, 0x02007b0c    ; 052c8: v_mad_nc_u64_u32 v[8:9], v12, s61, 0
    dd 0xbf88ff83    ; 052d0: s_wait_alu depctr_vm_vsrc(0)
    dd 0x3406049f    ; 052d4: v_ashrrev_i32_e32 v3, 31, v2
    dd 0x7c280cff, 0x0f800000    ; 052d8: v_cmp_gt_f32_e32 vcc_lo, 0xf800000, v6
    dd 0x100e0cff, 0x4f800000    ; 052e0: v_mul_f32_e32 v7, 0x4f800000, v6
    dd 0xbf870114    ; 052e8: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd6350009, 0x04247b05    ; 052ec: v_mad_u32 v9, v5, s61, v9
    dd 0x02140f06    ; 052f4: v_cndmask_b32_e32 v10, v6, v7, vcc_lo
    dd 0xbf8701a1    ; 052f8: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0x7e16670a    ; 052fc: v_sqrt_f32_e32 v11, v10
    dd 0xd47e0001, 0x0201ff0a, 0x00000260    ; 05300: v_cmp_class_f32_e64 s1, v10, 0x260
    dd 0xd6520006, 0x00c90508    ; 0530c: v_lshl_add_u64 v[6:7], v[8:9], 2, s[50:51]
    dd 0xbf870291    ; 05314: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(TRANS32_DEP_1)
    dd 0xd6520006, 0x04190502    ; 05318: v_lshl_add_u64 v[6:7], v[2:3], 2, v[6:7]
    dd 0xcf4100c1, 0x000b0081, 0x08000b03    ; 05320: v_dual_add_nc_u32 v3, -1, v11 :: v_dual_add_nc_u32 v8, 1, v11
    dd 0xbf870091    ; 0532c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf4d3103, 0x0a0b1308, 0x0d0a0b09    ; 05330: v_dual_fma_f32 v9, -v3, v11, v10 :: v_dual_fma_f32 v13, -v8, v11, v10
    dd 0xd4160002, 0x02021280    ; 0533c: v_cmp_ge_f32_e64 s2, 0, v9
    dd 0xbf870112    ; 05344: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd4110003, 0x02021a80    ; 05348: v_cmp_lt_f32_e64 s3, 0, v13
    dd 0xd5010003, 0x000a070b    ; 05350: v_cndmask_b32_e64 v3, v11, v3, s2
    dd 0xbf870091    ; 05358: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010003, 0x000e1103    ; 0535c: v_cndmask_b32_e64 v3, v3, v8, s3
    dd 0x101006ff, 0x37800000    ; 05364: v_mul_f32_e32 v8, 0x37800000, v3
    dd 0xbf870091    ; 0536c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x02061103    ; 05370: v_cndmask_b32_e32 v3, v3, v8, vcc_lo
    dd 0xd5010003, 0x00061503    ; 05374: v_cndmask_b32_e64 v3, v3, v10, s1
    dd 0xbf880f9f    ; 0537c: s_wait_alu depctr_va_vdst(0)
    dd 0xee06807c, 0x01880000, 0x00000006    ; 05380: global_store_b32 v[6:7], v3, off scope:SCOPE_DEV
    dd 0xbfc50000    ; 0538c: s_wait_xcnt 0x0
    dd 0x8c7e057e    ; 05390: s_or_b32 exec_lo, exec_lo, s5
    dd 0x7c980290    ; 05394: v_cmp_gt_u32_e32 vcc_lo, 16, v1
    dd 0x8b7e6a7e    ; 05398: s_and_b32 exec_lo, exec_lo, vcc_lo
    dd 0xbfa500d1    ; 0539c: s_cbranch_execz 209
    dd 0xbf88ff83    ; 053a0: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a0604a0    ; 053a4: v_add_nc_u32_e32 v3, 32, v2
    dd 0xbf870001    ; 053a8: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7c88063d    ; 053ac: v_cmp_gt_i32_e32 vcc_lo, s61, v3
    dd 0x8b7e6a7e    ; 053b0: s_and_b32 exec_lo, exec_lo, vcc_lo
    dd 0xbfa500cb    ; 053b4: s_cbranch_execz 203
    dd 0xd6460003, 0x04110501    ; 053b8: v_lshl_add_u32 v3, v1, 2, v4
    dd 0xbf880f9f    ; 053c0: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d80080, 0x06000003    ; 053c4: ds_load_b32 v6, v3 offset:128
    dd 0xd8d80cc0, 0x07000003    ; 053cc: ds_load_b32 v7, v3 offset:3264
    dd 0xbfc00000    ; 053d4: s_wait_loadcnt 0x0
    dd 0xd8d81900, 0x08000003    ; 053d8: ds_load_b32 v8, v3 offset:6400
    dd 0xd8d82540, 0x09000003    ; 053e0: ds_load_b32 v9, v3 offset:9536
    dd 0xd8d83180, 0x0a000003    ; 053e8: ds_load_b32 v10, v3 offset:12672
    dd 0xd8d83dc0, 0x0b000003    ; 053f0: ds_load_b32 v11, v3 offset:15808
    dd 0xd8d84a00, 0x0d000003    ; 053f8: ds_load_b32 v13, v3 offset:18944
    dd 0xbf88ff83    ; 05400: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd8d85640, 0x03000003    ; 05404: ds_load_b32 v3, v3 offset:22080
    dd 0xbfc60007    ; 0540c: s_wait_dscnt 0x7
    dd 0x060c0c80    ; 05410: v_add_f32_e32 v6, 0, v6
    dd 0xbfc60006    ; 05414: s_wait_dscnt 0x6
    dd 0xbf8700a1    ; 05418: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x060c0f06    ; 0541c: v_add_f32_e32 v6, v6, v7
    dd 0xbfc60005    ; 05420: s_wait_dscnt 0x5
    dd 0x060c1106    ; 05424: v_add_f32_e32 v6, v6, v8
    dd 0xbfc60004    ; 05428: s_wait_dscnt 0x4
    dd 0xbf8700a1    ; 0542c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x060c1306    ; 05430: v_add_f32_e32 v6, v6, v9
    dd 0xbfc60003    ; 05434: s_wait_dscnt 0x3
    dd 0x060c1506    ; 05438: v_add_f32_e32 v6, v6, v10
    dd 0xbfc60002    ; 0543c: s_wait_dscnt 0x2
    dd 0xbf8700a1    ; 05440: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x060c1706    ; 05444: v_add_f32_e32 v6, v6, v11
    dd 0xbfc60001    ; 05448: s_wait_dscnt 0x1
    dd 0x060c1b06    ; 0544c: v_add_f32_e32 v6, v6, v13
    dd 0xbfc60000    ; 05450: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 05454: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870091    ; 05458: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06060706    ; 0545c: v_add_f32_e32 v3, v6, v3
    dd 0xd6fc7c06, 0x040c8844    ; 05460: v_div_scale_f32 v6, null, s68, s68, v3
    dd 0xd6fc6a07, 0x040c8903    ; 05468: v_div_scale_f32 v7, vcc_lo, v3, s68, v3
    dd 0xbf8702a2    ; 05470: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(TRANS32_DEP_1)
    dd 0x7e105506    ; 05474: v_rcp_f32_e32 v8, v6
    dd 0x7e000000    ; 05478: v_nop
    dd 0xd6130009, 0x23ca1106    ; 0547c: v_fma_f32 v9, -v6, v8, 1.0
    dd 0xbf870091    ; 05484: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x56101109    ; 05488: v_fmac_f32_e32 v8, v9, v8
    dd 0x10121107    ; 0548c: v_mul_f32_e32 v9, v7, v8
    dd 0xbf870091    ; 05490: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd613000a, 0x241e1306    ; 05494: v_fma_f32 v10, -v6, v9, v7
    dd 0x5612110a    ; 0549c: v_fmac_f32_e32 v9, v10, v8
    dd 0xbf870091    ; 054a0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6130006, 0x241e1306    ; 054a4: v_fma_f32 v6, -v6, v9, v7
    dd 0xd6370006, 0x04261106    ; 054ac: v_div_fmas_f32 v6, v6, v8, v9
    dd 0xbf870091    ; 054b4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6270006, 0x040c8906    ; 054b8: v_div_fixup_f32 v6, v6, s68, v3
    dd 0xd5010006, 0x00020706    ; 054c0: v_cndmask_b32_e64 v6, v6, v3, s0
    dd 0xbe82007e    ; 054c8: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 054cc: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d3c0cff, 0x41a00000    ; 054d0: v_cmpx_nlt_f32_e32 0x41a00000, v6
    dd 0xbfa50050    ; 054d8: s_cbranch_execz 80
    dd 0xd5080103, 0x0201ff06, 0xbfb8aa3b    ; 054dc: v_mul_f32_e64 v3, |v6|, 0xbfb8aa3b
    dd 0xd41b016a, 0x0201ff06, 0x42ce8ed0    ; 054e8: v_cmp_ngt_f32_e64 vcc_lo, |v6|, 0x42ce8ed0
    dd 0xd41e0101, 0x0201ff06, 0xc2b17218    ; 054f4: v_cmp_nlt_f32_e64 s1, |v6|, 0xc2b17218
    dd 0xbf870123    ; 05500: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x7e104703    ; 05504: v_rndne_f32_e32 v8, v3
    dd 0xd6130109, 0x840dff06, 0xbfb8aa3b    ; 05508: v_fma_f32 v9, |v6|, 0xbfb8aa3b, -v3
    dd 0x08061103    ; 05514: v_sub_f32_e32 v3, v3, v8
    dd 0xbf870122    ; 05518: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xd6130109, 0x0425ff06, 0xb2a5705f    ; 0551c: v_fma_f32 v9, |v6|, 0xb2a5705f, v9
    dd 0x7e101108    ; 05528: v_cvt_i32_f32_e32 v8, v8
    dd 0x06061303    ; 0552c: v_add_f32_e32 v3, v3, v9
    dd 0xbf8702a1    ; 05530: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(TRANS32_DEP_1)
    dd 0x7e064b03    ; 05534: v_exp_f32_e32 v3, v3
    dd 0x7e000000    ; 05538: v_nop
    dd 0xd71c0003, 0x02021103    ; 0553c: v_ldexp_f32 v3, v3, v8
    dd 0xbf870091    ; 05544: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x02060680    ; 05548: v_cndmask_b32_e32 v3, 0, v3, vcc_lo
    dd 0xd5010003, 0x000606ff, 0x7f800000    ; 0554c: v_cndmask_b32_e64 v3, 0x7f800000, v3, s1
    dd 0xbe81007e    ; 05558: s_mov_b32 s1, exec_lo
    dd 0xbf870001    ; 0555c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d3606ff, 0x3c23d70a    ; 05560: v_cmpx_ngt_f32_e32 0x3c23d70a, v3
    dd 0x8d01017e    ; 05568: s_xor_b32 s1, exec_lo, s1
    dd 0xbfa5001e    ; 0556c: s_cbranch_execz 30
    dd 0x060e06f2    ; 05570: v_add_f32_e32 v7, 1.0, v3
    dd 0xbf870131    ; 05574: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0x7c280eff, 0x00800000    ; 05578: v_cmp_gt_f32_e32 vcc_lo, 0x800000, v7
    dd 0xd5010008, 0x01a94080    ; 05580: v_cndmask_b32_e64 v8, 0, 32, vcc_lo
    dd 0xd5010009, 0x01a9fe80, 0x41b17218    ; 05588: v_cndmask_b32_e64 v9, 0, 0x41b17218, vcc_lo
    dd 0xd71c0007, 0x02021107    ; 05594: v_ldexp_f32 v7, v7, v8
    dd 0xbf8702a1    ; 0559c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(TRANS32_DEP_1)
    dd 0x7e0e4f07    ; 055a0: v_log_f32_e32 v7, v7
    dd 0x7e000000    ; 055a4: v_nop
    dd 0x10100eff, 0x3f317217    ; 055a8: v_mul_f32_e32 v8, 0x3f317217, v7
    dd 0xd411016a, 0x0201ff07, 0x7f800000    ; 055b0: v_cmp_lt_f32_e64 vcc_lo, |v7|, 0x7f800000
    dd 0xbf870092    ; 055bc: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd613000a, 0x8421ff07, 0x3f317217    ; 055c0: v_fma_f32 v10, v7, 0x3f317217, -v8
    dd 0x58141507, 0x3377d1cf    ; 055cc: v_fmamk_f32 v10, v7, 0x3377d1cf, v10
    dd 0xbf870091    ; 055d4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06101508    ; 055d8: v_add_f32_e32 v8, v8, v10
    dd 0x020e1107    ; 055dc: v_cndmask_b32_e32 v7, v7, v8, vcc_lo
    dd 0xbf870001    ; 055e0: s_delay_alu instid0(VALU_DEP_1)
    dd 0x080e1307    ; 055e4: v_sub_f32_e32 v7, v7, v9
    dd 0xbe813001    ; 055e8: s_and_not1_saveexec_b32 s1, s1
    dd 0x100e06ff, 0xbeaaaaab    ; 055ec: v_mul_f32_e32 v7, 0xbeaaaaab, v3
    dd 0xbf870091    ; 055f4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x060e0ef0    ; 055f8: v_add_f32_e32 v7, 0.5, v7
    dd 0x100e0f03    ; 055fc: v_mul_f32_e32 v7, v3, v7
    dd 0xbf870091    ; 05600: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x080e0ef2    ; 05604: v_sub_f32_e32 v7, 1.0, v7
    dd 0x100e0f03    ; 05608: v_mul_f32_e32 v7, v3, v7
    dd 0x8c7e017e    ; 0560c: s_or_b32 exec_lo, exec_lo, s1
    dd 0x2c060c80    ; 05610: v_max_num_f32_e32 v3, 0, v6
    dd 0xbf870001    ; 05614: s_delay_alu instid0(VALU_DEP_1)
    dd 0x060c0f03    ; 05618: v_add_f32_e32 v6, v3, v7
    dd 0x8c7e027e    ; 0561c: s_or_b32 exec_lo, exec_lo, s2
    dd 0xd6fa0008, 0x02007b0c    ; 05620: v_mad_nc_u64_u32 v[8:9], v12, s61, 0
    dd 0x3406049f    ; 05628: v_ashrrev_i32_e32 v3, 31, v2
    dd 0xbf870223    ; 0562c: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0x7c280cff, 0x0f800000    ; 05630: v_cmp_gt_f32_e32 vcc_lo, 0xf800000, v6
    dd 0x100e0cff, 0x4f800000    ; 05638: v_mul_f32_e32 v7, 0x4f800000, v6
    dd 0xd6350009, 0x04247b05    ; 05640: v_mad_u32 v9, v5, s61, v9
    dd 0xbf870092    ; 05648: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x020a0f06    ; 0564c: v_cndmask_b32_e32 v5, v6, v7, vcc_lo
    dd 0x7e146705    ; 05650: v_sqrt_f32_e32 v10, v5
    dd 0xd47e0001, 0x0201ff05, 0x00000260    ; 05654: v_cmp_class_f32_e64 s1, v5, 0x260
    dd 0xbf870093    ; 05660: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6520006, 0x00c90508    ; 05664: v_lshl_add_u64 v[6:7], v[8:9], 2, s[50:51]
    dd 0xd6520006, 0x04190502    ; 0566c: v_lshl_add_u64 v[6:7], v[2:3], 2, v[6:7]
    dd 0xbf870095    ; 05674: s_delay_alu instid0(TRANS32_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf4100c1, 0x000a0081, 0x08000a03    ; 05678: v_dual_add_nc_u32 v3, -1, v10 :: v_dual_add_nc_u32 v8, 1, v10
    dd 0xcf4d3103, 0x050a1308, 0x0b050a09    ; 05684: v_dual_fma_f32 v9, -v3, v10, v5 :: v_dual_fma_f32 v11, -v8, v10, v5
    dd 0xbf870111    ; 05690: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd4160002, 0x02021280    ; 05694: v_cmp_ge_f32_e64 s2, 0, v9
    dd 0xd4110003, 0x02021680    ; 0569c: v_cmp_lt_f32_e64 s3, 0, v11
    dd 0xbf870092    ; 056a4: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010003, 0x000a070a    ; 056a8: v_cndmask_b32_e64 v3, v10, v3, s2
    dd 0xd5010003, 0x000e1103    ; 056b0: v_cndmask_b32_e64 v3, v3, v8, s3
    dd 0xbf870091    ; 056b8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x101006ff, 0x37800000    ; 056bc: v_mul_f32_e32 v8, 0x37800000, v3
    dd 0x02061103    ; 056c4: v_cndmask_b32_e32 v3, v3, v8, vcc_lo
    dd 0xbf870001    ; 056c8: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd5010003, 0x00060b03    ; 056cc: v_cndmask_b32_e64 v3, v3, v5, s1
    dd 0xbf880f9f    ; 056d4: s_wait_alu depctr_va_vdst(0)
    dd 0xee06807c, 0x01880000, 0x00008006    ; 056d8: global_store_b32 v[6:7], v3, off offset:128 scope:SCOPE_DEV
    dd 0xbfc50000    ; 056e4: s_wait_xcnt 0x0
    dd 0x8c7e047e    ; 056e8: s_or_b32 exec_lo, exec_lo, s4
    dd 0x4a0a1888    ; 056ec: v_add_nc_u32_e32 v5, 8, v12
    dd 0xbe84007e    ; 056f0: s_mov_b32 s4, exec_lo
    dd 0xbf870001    ; 056f4: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d880a3c    ; 056f8: v_cmpx_gt_i32_e32 s60, v5
    dd 0xbfa501a7    ; 056fc: s_cbranch_execz 423
    dd 0xbf88ff83    ; 05700: s_wait_alu depctr_vm_vsrc(0)
    dd 0x340c0a9f    ; 05704: v_ashrrev_i32_e32 v6, 31, v5
    dd 0xbe85007e    ; 05708: s_mov_b32 s5, exec_lo
    dd 0x7d88043d    ; 0570c: v_cmpx_gt_i32_e32 s61, v2
    dd 0xbfa500cc    ; 05710: s_cbranch_execz 204
    dd 0xd6460003, 0x04110501    ; 05714: v_lshl_add_u32 v3, v1, 2, v4
    dd 0xbf880f9f    ; 0571c: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d80620, 0x07000003    ; 05720: ds_load_b32 v7, v3 offset:1568
    dd 0xbfc00000    ; 05728: s_wait_loadcnt 0x0
    dd 0xd8d81260, 0x08000003    ; 0572c: ds_load_b32 v8, v3 offset:4704
    dd 0xd8d81ea0, 0x09000003    ; 05734: ds_load_b32 v9, v3 offset:7840
    dd 0xd8d82ae0, 0x0a000003    ; 0573c: ds_load_b32 v10, v3 offset:10976
    dd 0xd8d83720, 0x0b000003    ; 05744: ds_load_b32 v11, v3 offset:14112
    dd 0xd8d84360, 0x0d000003    ; 0574c: ds_load_b32 v13, v3 offset:17248
    dd 0xd8d84fa0, 0x0e000003    ; 05754: ds_load_b32 v14, v3 offset:20384
    dd 0xbf88ff83    ; 0575c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd8d85be0, 0x03000003    ; 05760: ds_load_b32 v3, v3 offset:23520
    dd 0xbfc60007    ; 05768: s_wait_dscnt 0x7
    dd 0x060e0e80    ; 0576c: v_add_f32_e32 v7, 0, v7
    dd 0xbfc60006    ; 05770: s_wait_dscnt 0x6
    dd 0xbf8700a1    ; 05774: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x060e1107    ; 05778: v_add_f32_e32 v7, v7, v8
    dd 0xbfc60005    ; 0577c: s_wait_dscnt 0x5
    dd 0x060e1307    ; 05780: v_add_f32_e32 v7, v7, v9
    dd 0xbfc60004    ; 05784: s_wait_dscnt 0x4
    dd 0xbf8700a1    ; 05788: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x060e1507    ; 0578c: v_add_f32_e32 v7, v7, v10
    dd 0xbfc60003    ; 05790: s_wait_dscnt 0x3
    dd 0x060e1707    ; 05794: v_add_f32_e32 v7, v7, v11
    dd 0xbfc60002    ; 05798: s_wait_dscnt 0x2
    dd 0xbf8700a1    ; 0579c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x060e1b07    ; 057a0: v_add_f32_e32 v7, v7, v13
    dd 0xbfc60001    ; 057a4: s_wait_dscnt 0x1
    dd 0x060e1d07    ; 057a8: v_add_f32_e32 v7, v7, v14
    dd 0xbfc60000    ; 057ac: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 057b0: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870091    ; 057b4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06060707    ; 057b8: v_add_f32_e32 v3, v7, v3
    dd 0xd6fc7c07, 0x040c8844    ; 057bc: v_div_scale_f32 v7, null, s68, s68, v3
    dd 0xd6fc6a08, 0x040c8903    ; 057c4: v_div_scale_f32 v8, vcc_lo, v3, s68, v3
    dd 0xbf8702a2    ; 057cc: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(TRANS32_DEP_1)
    dd 0x7e125507    ; 057d0: v_rcp_f32_e32 v9, v7
    dd 0x7e000000    ; 057d4: v_nop
    dd 0xd613000a, 0x23ca1307    ; 057d8: v_fma_f32 v10, -v7, v9, 1.0
    dd 0xbf870091    ; 057e0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x5612130a    ; 057e4: v_fmac_f32_e32 v9, v10, v9
    dd 0x10141308    ; 057e8: v_mul_f32_e32 v10, v8, v9
    dd 0xbf870091    ; 057ec: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd613000b, 0x24221507    ; 057f0: v_fma_f32 v11, -v7, v10, v8
    dd 0x5614130b    ; 057f8: v_fmac_f32_e32 v10, v11, v9
    dd 0xbf870091    ; 057fc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6130007, 0x24221507    ; 05800: v_fma_f32 v7, -v7, v10, v8
    dd 0xd6370007, 0x042a1307    ; 05808: v_div_fmas_f32 v7, v7, v9, v10
    dd 0xbf870091    ; 05810: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6270007, 0x040c8907    ; 05814: v_div_fixup_f32 v7, v7, s68, v3
    dd 0xd5010007, 0x00020707    ; 0581c: v_cndmask_b32_e64 v7, v7, v3, s0
    dd 0xbe82007e    ; 05824: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 05828: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d3c0eff, 0x41a00000    ; 0582c: v_cmpx_nlt_f32_e32 0x41a00000, v7
    dd 0xbfa50050    ; 05834: s_cbranch_execz 80
    dd 0xd5080103, 0x0201ff07, 0xbfb8aa3b    ; 05838: v_mul_f32_e64 v3, |v7|, 0xbfb8aa3b
    dd 0xd41b016a, 0x0201ff07, 0x42ce8ed0    ; 05844: v_cmp_ngt_f32_e64 vcc_lo, |v7|, 0x42ce8ed0
    dd 0xd41e0101, 0x0201ff07, 0xc2b17218    ; 05850: v_cmp_nlt_f32_e64 s1, |v7|, 0xc2b17218
    dd 0xbf870123    ; 0585c: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x7e124703    ; 05860: v_rndne_f32_e32 v9, v3
    dd 0xd613010a, 0x840dff07, 0xbfb8aa3b    ; 05864: v_fma_f32 v10, |v7|, 0xbfb8aa3b, -v3
    dd 0x08061303    ; 05870: v_sub_f32_e32 v3, v3, v9
    dd 0xbf870122    ; 05874: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xd613010a, 0x0429ff07, 0xb2a5705f    ; 05878: v_fma_f32 v10, |v7|, 0xb2a5705f, v10
    dd 0x7e121109    ; 05884: v_cvt_i32_f32_e32 v9, v9
    dd 0x06061503    ; 05888: v_add_f32_e32 v3, v3, v10
    dd 0xbf8702a1    ; 0588c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(TRANS32_DEP_1)
    dd 0x7e064b03    ; 05890: v_exp_f32_e32 v3, v3
    dd 0x7e000000    ; 05894: v_nop
    dd 0xd71c0003, 0x02021303    ; 05898: v_ldexp_f32 v3, v3, v9
    dd 0xbf870091    ; 058a0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x02060680    ; 058a4: v_cndmask_b32_e32 v3, 0, v3, vcc_lo
    dd 0xd5010003, 0x000606ff, 0x7f800000    ; 058a8: v_cndmask_b32_e64 v3, 0x7f800000, v3, s1
    dd 0xbe81007e    ; 058b4: s_mov_b32 s1, exec_lo
    dd 0xbf870001    ; 058b8: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d3606ff, 0x3c23d70a    ; 058bc: v_cmpx_ngt_f32_e32 0x3c23d70a, v3
    dd 0x8d01017e    ; 058c4: s_xor_b32 s1, exec_lo, s1
    dd 0xbfa5001e    ; 058c8: s_cbranch_execz 30
    dd 0x061006f2    ; 058cc: v_add_f32_e32 v8, 1.0, v3
    dd 0xbf870131    ; 058d0: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0x7c2810ff, 0x00800000    ; 058d4: v_cmp_gt_f32_e32 vcc_lo, 0x800000, v8
    dd 0xd5010009, 0x01a94080    ; 058dc: v_cndmask_b32_e64 v9, 0, 32, vcc_lo
    dd 0xd501000a, 0x01a9fe80, 0x41b17218    ; 058e4: v_cndmask_b32_e64 v10, 0, 0x41b17218, vcc_lo
    dd 0xd71c0008, 0x02021308    ; 058f0: v_ldexp_f32 v8, v8, v9
    dd 0xbf8702a1    ; 058f8: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(TRANS32_DEP_1)
    dd 0x7e104f08    ; 058fc: v_log_f32_e32 v8, v8
    dd 0x7e000000    ; 05900: v_nop
    dd 0x101210ff, 0x3f317217    ; 05904: v_mul_f32_e32 v9, 0x3f317217, v8
    dd 0xd411016a, 0x0201ff08, 0x7f800000    ; 0590c: v_cmp_lt_f32_e64 vcc_lo, |v8|, 0x7f800000
    dd 0xbf870092    ; 05918: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd613000b, 0x8425ff08, 0x3f317217    ; 0591c: v_fma_f32 v11, v8, 0x3f317217, -v9
    dd 0x58161708, 0x3377d1cf    ; 05928: v_fmamk_f32 v11, v8, 0x3377d1cf, v11
    dd 0xbf870091    ; 05930: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06121709    ; 05934: v_add_f32_e32 v9, v9, v11
    dd 0x02101308    ; 05938: v_cndmask_b32_e32 v8, v8, v9, vcc_lo
    dd 0xbf870001    ; 0593c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x08101508    ; 05940: v_sub_f32_e32 v8, v8, v10
    dd 0xbe813001    ; 05944: s_and_not1_saveexec_b32 s1, s1
    dd 0x101006ff, 0xbeaaaaab    ; 05948: v_mul_f32_e32 v8, 0xbeaaaaab, v3
    dd 0xbf870091    ; 05950: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x061010f0    ; 05954: v_add_f32_e32 v8, 0.5, v8
    dd 0x10101103    ; 05958: v_mul_f32_e32 v8, v3, v8
    dd 0xbf870091    ; 0595c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x081010f2    ; 05960: v_sub_f32_e32 v8, 1.0, v8
    dd 0x10101103    ; 05964: v_mul_f32_e32 v8, v3, v8
    dd 0x8c7e017e    ; 05968: s_or_b32 exec_lo, exec_lo, s1
    dd 0x2c060e80    ; 0596c: v_max_num_f32_e32 v3, 0, v7
    dd 0xbf870001    ; 05970: s_delay_alu instid0(VALU_DEP_1)
    dd 0x060e1103    ; 05974: v_add_f32_e32 v7, v3, v8
    dd 0x8c7e027e    ; 05978: s_or_b32 exec_lo, exec_lo, s2
    dd 0xd6fa0008, 0x02007b05    ; 0597c: v_mad_nc_u64_u32 v[8:9], v5, s61, 0
    dd 0x3406049f    ; 05984: v_ashrrev_i32_e32 v3, 31, v2
    dd 0xbf870223    ; 05988: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0x7c280eff, 0x0f800000    ; 0598c: v_cmp_gt_f32_e32 vcc_lo, 0xf800000, v7
    dd 0x10140eff, 0x4f800000    ; 05994: v_mul_f32_e32 v10, 0x4f800000, v7
    dd 0xd6350009, 0x04247b06    ; 0599c: v_mad_u32 v9, v6, s61, v9
    dd 0xbf870092    ; 059a4: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x020e1507    ; 059a8: v_cndmask_b32_e32 v7, v7, v10, vcc_lo
    dd 0x7e146707    ; 059ac: v_sqrt_f32_e32 v10, v7
    dd 0xd47e0001, 0x0201ff07, 0x00000260    ; 059b0: v_cmp_class_f32_e64 s1, v7, 0x260
    dd 0xbf870093    ; 059bc: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6520008, 0x00c90508    ; 059c0: v_lshl_add_u64 v[8:9], v[8:9], 2, s[50:51]
    dd 0xd6520008, 0x04210502    ; 059c8: v_lshl_add_u64 v[8:9], v[2:3], 2, v[8:9]
    dd 0xbf870095    ; 059d0: s_delay_alu instid0(TRANS32_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf4100c1, 0x000a0081, 0x0b000a03    ; 059d4: v_dual_add_nc_u32 v3, -1, v10 :: v_dual_add_nc_u32 v11, 1, v10
    dd 0xd613000d, 0x241e1503    ; 059e0: v_fma_f32 v13, -v3, v10, v7
    dd 0xbf870112    ; 059e8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd613000e, 0x241e150b    ; 059ec: v_fma_f32 v14, -v11, v10, v7
    dd 0xd4160002, 0x02021a80    ; 059f4: v_cmp_ge_f32_e64 s2, 0, v13
    dd 0xbf870112    ; 059fc: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd4110003, 0x02021c80    ; 05a00: v_cmp_lt_f32_e64 s3, 0, v14
    dd 0xd5010003, 0x000a070a    ; 05a08: v_cndmask_b32_e64 v3, v10, v3, s2
    dd 0xbf870091    ; 05a10: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010003, 0x000e1703    ; 05a14: v_cndmask_b32_e64 v3, v3, v11, s3
    dd 0x101406ff, 0x37800000    ; 05a1c: v_mul_f32_e32 v10, 0x37800000, v3
    dd 0xbf870091    ; 05a24: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x02061503    ; 05a28: v_cndmask_b32_e32 v3, v3, v10, vcc_lo
    dd 0xd5010003, 0x00060f03    ; 05a2c: v_cndmask_b32_e64 v3, v3, v7, s1
    dd 0xbf880f9f    ; 05a34: s_wait_alu depctr_va_vdst(0)
    dd 0xee06807c, 0x01880000, 0x00000008    ; 05a38: global_store_b32 v[8:9], v3, off scope:SCOPE_DEV
    dd 0xbfc50000    ; 05a44: s_wait_xcnt 0x0
    dd 0x8c7e057e    ; 05a48: s_or_b32 exec_lo, exec_lo, s5
    dd 0x7c980290    ; 05a4c: v_cmp_gt_u32_e32 vcc_lo, 16, v1
    dd 0x8b7e6a7e    ; 05a50: s_and_b32 exec_lo, exec_lo, vcc_lo
    dd 0xbfa500d1    ; 05a54: s_cbranch_execz 209
    dd 0xbf88ff83    ; 05a58: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a0604a0    ; 05a5c: v_add_nc_u32_e32 v3, 32, v2
    dd 0xbf870001    ; 05a60: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7c88063d    ; 05a64: v_cmp_gt_i32_e32 vcc_lo, s61, v3
    dd 0x8b7e6a7e    ; 05a68: s_and_b32 exec_lo, exec_lo, vcc_lo
    dd 0xbfa500cb    ; 05a6c: s_cbranch_execz 203
    dd 0xd6460003, 0x04110501    ; 05a70: v_lshl_add_u32 v3, v1, 2, v4
    dd 0xbf880f9f    ; 05a78: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d806a0, 0x04000003    ; 05a7c: ds_load_b32 v4, v3 offset:1696
    dd 0xd8d812e0, 0x07000003    ; 05a84: ds_load_b32 v7, v3 offset:4832
    dd 0xbfc00000    ; 05a8c: s_wait_loadcnt 0x0
    dd 0xd8d81f20, 0x08000003    ; 05a90: ds_load_b32 v8, v3 offset:7968
    dd 0xd8d82b60, 0x09000003    ; 05a98: ds_load_b32 v9, v3 offset:11104
    dd 0xd8d837a0, 0x0a000003    ; 05aa0: ds_load_b32 v10, v3 offset:14240
    dd 0xd8d843e0, 0x0b000003    ; 05aa8: ds_load_b32 v11, v3 offset:17376
    dd 0xd8d85020, 0x0d000003    ; 05ab0: ds_load_b32 v13, v3 offset:20512
    dd 0xbf88ff83    ; 05ab8: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd8d85c60, 0x03000003    ; 05abc: ds_load_b32 v3, v3 offset:23648
    dd 0xbfc60007    ; 05ac4: s_wait_dscnt 0x7
    dd 0x06080880    ; 05ac8: v_add_f32_e32 v4, 0, v4
    dd 0xbfc60006    ; 05acc: s_wait_dscnt 0x6
    dd 0xbf8700a1    ; 05ad0: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x06080f04    ; 05ad4: v_add_f32_e32 v4, v4, v7
    dd 0xbfc60005    ; 05ad8: s_wait_dscnt 0x5
    dd 0x06081104    ; 05adc: v_add_f32_e32 v4, v4, v8
    dd 0xbfc60004    ; 05ae0: s_wait_dscnt 0x4
    dd 0xbf8700a1    ; 05ae4: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x06081304    ; 05ae8: v_add_f32_e32 v4, v4, v9
    dd 0xbfc60003    ; 05aec: s_wait_dscnt 0x3
    dd 0x06081504    ; 05af0: v_add_f32_e32 v4, v4, v10
    dd 0xbfc60002    ; 05af4: s_wait_dscnt 0x2
    dd 0xbf8700a1    ; 05af8: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x06081704    ; 05afc: v_add_f32_e32 v4, v4, v11
    dd 0xbfc60001    ; 05b00: s_wait_dscnt 0x1
    dd 0x06081b04    ; 05b04: v_add_f32_e32 v4, v4, v13
    dd 0xbfc60000    ; 05b08: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 05b0c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870091    ; 05b10: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06060704    ; 05b14: v_add_f32_e32 v3, v4, v3
    dd 0xd6fc7c04, 0x040c8844    ; 05b18: v_div_scale_f32 v4, null, s68, s68, v3
    dd 0xd6fc6a07, 0x040c8903    ; 05b20: v_div_scale_f32 v7, vcc_lo, v3, s68, v3
    dd 0xbf8702a2    ; 05b28: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(TRANS32_DEP_1)
    dd 0x7e105504    ; 05b2c: v_rcp_f32_e32 v8, v4
    dd 0x7e000000    ; 05b30: v_nop
    dd 0xd6130009, 0x23ca1104    ; 05b34: v_fma_f32 v9, -v4, v8, 1.0
    dd 0xbf870091    ; 05b3c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x56101109    ; 05b40: v_fmac_f32_e32 v8, v9, v8
    dd 0x10121107    ; 05b44: v_mul_f32_e32 v9, v7, v8
    dd 0xbf870091    ; 05b48: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd613000a, 0x241e1304    ; 05b4c: v_fma_f32 v10, -v4, v9, v7
    dd 0x5612110a    ; 05b54: v_fmac_f32_e32 v9, v10, v8
    dd 0xbf870091    ; 05b58: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6130004, 0x241e1304    ; 05b5c: v_fma_f32 v4, -v4, v9, v7
    dd 0xd6370004, 0x04261104    ; 05b64: v_div_fmas_f32 v4, v4, v8, v9
    dd 0xbf870091    ; 05b6c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6270004, 0x040c8904    ; 05b70: v_div_fixup_f32 v4, v4, s68, v3
    dd 0xd5010004, 0x00020704    ; 05b78: v_cndmask_b32_e64 v4, v4, v3, s0
    dd 0xbe81007e    ; 05b80: s_mov_b32 s1, exec_lo
    dd 0xbf870001    ; 05b84: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d3c08ff, 0x41a00000    ; 05b88: v_cmpx_nlt_f32_e32 0x41a00000, v4
    dd 0xbfa50050    ; 05b90: s_cbranch_execz 80
    dd 0xd5080103, 0x0201ff04, 0xbfb8aa3b    ; 05b94: v_mul_f32_e64 v3, |v4|, 0xbfb8aa3b
    dd 0xd41b016a, 0x0201ff04, 0x42ce8ed0    ; 05ba0: v_cmp_ngt_f32_e64 vcc_lo, |v4|, 0x42ce8ed0
    dd 0xd41e0100, 0x0201ff04, 0xc2b17218    ; 05bac: v_cmp_nlt_f32_e64 s0, |v4|, 0xc2b17218
    dd 0xbf870123    ; 05bb8: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x7e104703    ; 05bbc: v_rndne_f32_e32 v8, v3
    dd 0xd6130109, 0x840dff04, 0xbfb8aa3b    ; 05bc0: v_fma_f32 v9, |v4|, 0xbfb8aa3b, -v3
    dd 0x08061103    ; 05bcc: v_sub_f32_e32 v3, v3, v8
    dd 0xbf870122    ; 05bd0: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xd6130109, 0x0425ff04, 0xb2a5705f    ; 05bd4: v_fma_f32 v9, |v4|, 0xb2a5705f, v9
    dd 0x7e101108    ; 05be0: v_cvt_i32_f32_e32 v8, v8
    dd 0x06061303    ; 05be4: v_add_f32_e32 v3, v3, v9
    dd 0xbf8702a1    ; 05be8: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(TRANS32_DEP_1)
    dd 0x7e064b03    ; 05bec: v_exp_f32_e32 v3, v3
    dd 0x7e000000    ; 05bf0: v_nop
    dd 0xd71c0003, 0x02021103    ; 05bf4: v_ldexp_f32 v3, v3, v8
    dd 0xbf870091    ; 05bfc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x02060680    ; 05c00: v_cndmask_b32_e32 v3, 0, v3, vcc_lo
    dd 0xd5010003, 0x000206ff, 0x7f800000    ; 05c04: v_cndmask_b32_e64 v3, 0x7f800000, v3, s0
    dd 0xbe80007e    ; 05c10: s_mov_b32 s0, exec_lo
    dd 0xbf870001    ; 05c14: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d3606ff, 0x3c23d70a    ; 05c18: v_cmpx_ngt_f32_e32 0x3c23d70a, v3
    dd 0x8d00007e    ; 05c20: s_xor_b32 s0, exec_lo, s0
    dd 0xbfa5001e    ; 05c24: s_cbranch_execz 30
    dd 0x060e06f2    ; 05c28: v_add_f32_e32 v7, 1.0, v3
    dd 0xbf870131    ; 05c2c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0x7c280eff, 0x00800000    ; 05c30: v_cmp_gt_f32_e32 vcc_lo, 0x800000, v7
    dd 0xd5010008, 0x01a94080    ; 05c38: v_cndmask_b32_e64 v8, 0, 32, vcc_lo
    dd 0xd5010009, 0x01a9fe80, 0x41b17218    ; 05c40: v_cndmask_b32_e64 v9, 0, 0x41b17218, vcc_lo
    dd 0xd71c0007, 0x02021107    ; 05c4c: v_ldexp_f32 v7, v7, v8
    dd 0xbf8702a1    ; 05c54: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(TRANS32_DEP_1)
    dd 0x7e0e4f07    ; 05c58: v_log_f32_e32 v7, v7
    dd 0x7e000000    ; 05c5c: v_nop
    dd 0x10100eff, 0x3f317217    ; 05c60: v_mul_f32_e32 v8, 0x3f317217, v7
    dd 0xd411016a, 0x0201ff07, 0x7f800000    ; 05c68: v_cmp_lt_f32_e64 vcc_lo, |v7|, 0x7f800000
    dd 0xbf870092    ; 05c74: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd613000a, 0x8421ff07, 0x3f317217    ; 05c78: v_fma_f32 v10, v7, 0x3f317217, -v8
    dd 0x58141507, 0x3377d1cf    ; 05c84: v_fmamk_f32 v10, v7, 0x3377d1cf, v10
    dd 0xbf870091    ; 05c8c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06101508    ; 05c90: v_add_f32_e32 v8, v8, v10
    dd 0x020e1107    ; 05c94: v_cndmask_b32_e32 v7, v7, v8, vcc_lo
    dd 0xbf870001    ; 05c98: s_delay_alu instid0(VALU_DEP_1)
    dd 0x080e1307    ; 05c9c: v_sub_f32_e32 v7, v7, v9
    dd 0xbe803000    ; 05ca0: s_and_not1_saveexec_b32 s0, s0
    dd 0x100e06ff, 0xbeaaaaab    ; 05ca4: v_mul_f32_e32 v7, 0xbeaaaaab, v3
    dd 0xbf870091    ; 05cac: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x060e0ef0    ; 05cb0: v_add_f32_e32 v7, 0.5, v7
    dd 0x100e0f03    ; 05cb4: v_mul_f32_e32 v7, v3, v7
    dd 0xbf870091    ; 05cb8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x080e0ef2    ; 05cbc: v_sub_f32_e32 v7, 1.0, v7
    dd 0x100e0f03    ; 05cc0: v_mul_f32_e32 v7, v3, v7
    dd 0x8c7e007e    ; 05cc4: s_or_b32 exec_lo, exec_lo, s0
    dd 0x2c060880    ; 05cc8: v_max_num_f32_e32 v3, 0, v4
    dd 0xbf870001    ; 05ccc: s_delay_alu instid0(VALU_DEP_1)
    dd 0x06080f03    ; 05cd0: v_add_f32_e32 v4, v3, v7
    dd 0x8c7e017e    ; 05cd4: s_or_b32 exec_lo, exec_lo, s1
    dd 0xd6fa0008, 0x02007b05    ; 05cd8: v_mad_nc_u64_u32 v[8:9], v5, s61, 0
    dd 0x3406049f    ; 05ce0: v_ashrrev_i32_e32 v3, 31, v2
    dd 0xbf870223    ; 05ce4: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0x7c2808ff, 0x0f800000    ; 05ce8: v_cmp_gt_f32_e32 vcc_lo, 0xf800000, v4
    dd 0x100a08ff, 0x4f800000    ; 05cf0: v_mul_f32_e32 v5, 0x4f800000, v4
    dd 0xd6350009, 0x04247b06    ; 05cf8: v_mad_u32 v9, v6, s61, v9
    dd 0xbf870092    ; 05d00: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x020c0b04    ; 05d04: v_cndmask_b32_e32 v6, v4, v5, vcc_lo
    dd 0x7e0e6706    ; 05d08: v_sqrt_f32_e32 v7, v6
    dd 0xd47e0000, 0x0201ff06, 0x00000260    ; 05d0c: v_cmp_class_f32_e64 s0, v6, 0x260
    dd 0xbf870093    ; 05d18: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6520004, 0x00c90508    ; 05d1c: v_lshl_add_u64 v[4:5], v[8:9], 2, s[50:51]
    dd 0xd6520002, 0x04110502    ; 05d24: v_lshl_add_u64 v[2:3], v[2:3], 2, v[4:5]
    dd 0xbf870095    ; 05d2c: s_delay_alu instid0(TRANS32_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf4100c1, 0x00070081, 0x05000704    ; 05d30: v_dual_add_nc_u32 v4, -1, v7 :: v_dual_add_nc_u32 v5, 1, v7
    dd 0xcf4d3104, 0x06071305, 0x09060708    ; 05d3c: v_dual_fma_f32 v8, -v4, v7, v6 :: v_dual_fma_f32 v9, -v5, v7, v6
    dd 0xbf870111    ; 05d48: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd4160001, 0x02021080    ; 05d4c: v_cmp_ge_f32_e64 s1, 0, v8
    dd 0xd4110002, 0x02021280    ; 05d54: v_cmp_lt_f32_e64 s2, 0, v9
    dd 0xbf870092    ; 05d5c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010004, 0x00060907    ; 05d60: v_cndmask_b32_e64 v4, v7, v4, s1
    dd 0xd5010004, 0x000a0b04    ; 05d68: v_cndmask_b32_e64 v4, v4, v5, s2
    dd 0xbf870091    ; 05d70: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x100a08ff, 0x37800000    ; 05d74: v_mul_f32_e32 v5, 0x37800000, v4
    dd 0x02080b04    ; 05d7c: v_cndmask_b32_e32 v4, v4, v5, vcc_lo
    dd 0xbf870001    ; 05d80: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd5010004, 0x00020d04    ; 05d84: v_cndmask_b32_e64 v4, v4, v6, s0
    dd 0xbf880f9f    ; 05d8c: s_wait_alu depctr_va_vdst(0)
    dd 0xee06807c, 0x02080000, 0x00008002    ; 05d90: global_store_b32 v[2:3], v4, off offset:128 scope:SCOPE_DEV
    dd 0xbfc50000    ; 05d9c: s_wait_xcnt 0x0
    dd 0x8c7e047e    ; 05da0: s_or_b32 exec_lo, exec_lo, s4
    dd 0xbfc10000    ; 05da4: s_wait_storecnt 0x0
    dd 0xbe804ec1    ; 05da8: s_barrier_signal -1
    dd 0xd44a0000, 0x02020080    ; 05dac: v_cmp_eq_u32_e64 s0, 0, v0
    dd 0xbf94ffff    ; 05db4: s_barrier_wait 0xffff
    dd 0xbe812000    ; 05db8: s_and_saveexec_b32 s1, s0
    dd 0xbfa50014    ; 05dbc: s_cbranch_execz 20
    dd 0xbf88ff83    ; 05dc0: s_wait_alu depctr_vm_vsrc(0)
    dd 0xca1000ff, 0x02020042, 0x0004b400    ; 05dc4: v_dual_mov_b32 v2, 0x4b400 :: v_dual_mov_b32 v3, s66
    dd 0x8102c143    ; 05dd0: s_add_co_i32 s2, s67, -1
    dd 0xbf870009    ; 05dd4: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x7e080202    ; 05dd8: v_mov_b32_e32 v4, s2
    dd 0xbf880f9f    ; 05ddc: s_wait_alu depctr_va_vdst(0)
    dd 0xee0fc034, 0x02190003, 0x00000403    ; 05de0: global_atomic_inc_u32 v3, v3, v4, s[52:53] offset:4 scale_offset th:TH_ATOMIC_RETURN scope:SCOPE_DEV
    dd 0xbfc00000    ; 05dec: s_wait_loadcnt 0x0
    dd 0x7c940602    ; 05df0: v_cmp_eq_u32_e32 vcc_lo, s2, v3
    dd 0xbfc50000    ; 05df4: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 05df8: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd5010003, 0x01a90280    ; 05dfc: v_cndmask_b32_e64 v3, 0, 1, vcc_lo
    dd 0xbf880f9f    ; 05e04: s_wait_alu depctr_va_vdst(0)
    dd 0xd8340000, 0x00000302    ; 05e08: ds_store_b32 v2, v3
    dd 0x8c7e017e    ; 05e10: s_or_b32 exec_lo, exec_lo, s1
    dd 0xbfc60000    ; 05e14: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 05e18: s_barrier_signal -1
    dd 0xbf88ff83    ; 05e1c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e0402ff, 0x0004b400    ; 05e20: v_mov_b32_e32 v2, 0x4b400
    dd 0xbf94ffff    ; 05e28: s_barrier_wait 0xffff
    dd 0xbf880f9f    ; 05e2c: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d80000, 0x02000002    ; 05e30: ds_load_b32 v2, v2
    dd 0xbfc60000    ; 05e38: s_wait_dscnt 0x0
    dd 0x7c940480    ; 05e3c: v_cmp_eq_u32_e32 vcc_lo, 0, v2
    dd 0xbfa41a3b    ; 05e40: s_cbranch_vccnz 6715
    dd 0xbfc00000    ; 05e44: s_wait_loadcnt 0x0
    dd 0xbfc10000    ; 05e48: s_wait_storecnt 0x0
    dd 0xee0ac07c, 0x00040000, 0x00000000    ; 05e4c: global_inv scope:SCOPE_SE
    dd 0xbfc00000    ; 05e58: s_wait_loadcnt 0x0
    dd 0xbf06863e    ; 05e5c: s_cmp_eq_u32 s62, 6
    dd 0x980180c1    ; 05e60: s_cselect_b32 s1, -1, 0
    dd 0xbf8704d9    ; 05e64: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_4) | instid1(SALU_CYCLE_1)
    dd 0x8b01014a    ; 05e68: s_and_b32 s1, s74, s1
    dd 0xbf06ff3d, 0x00000080    ; 05e6c: s_cmp_eq_u32 s61, 0x80
    dd 0x980280c1    ; 05e74: s_cselect_b32 s2, -1, 0
    dd 0xbf06833e    ; 05e78: s_cmp_eq_u32 s62, 3
    dd 0x980380c1    ; 05e7c: s_cselect_b32 s3, -1, 0
    dd 0x8b020302    ; 05e80: s_and_b32 s2, s2, s3
    dd 0xbf870499    ; 05e84: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8f1b0201    ; 05e88: s_nor_b32 s27, s1, s2
    dd 0x8b6a1b7e    ; 05e8c: s_and_b32 vcc_lo, exec_lo, s27
    dd 0xbfa4123c    ; 05e90: s_cbranch_vccnz 4668
    dd 0xcf452082, 0x00010088, 0x34543335    ; 05e94: v_dual_lshlrev_b32 v53, 2, v1 :: v_dual_bitop2_b32 v52, 8, v51 bitop3:0x54
    dd 0x8b6a477e    ; 05ea0: s_and_b32 vcc_lo, exec_lo, s71
    dd 0xbfa41541    ; 05ea4: s_cbranch_vccnz 5441
    dd 0xbe8900c1    ; 05ea8: s_mov_b32 s9, -1
    dd 0xbe980080    ; 05eac: s_mov_b32 s24, 0
    dd 0x8b6a097e    ; 05eb0: s_and_b32 vcc_lo, exec_lo, s9
    dd 0xbfa30ac4    ; 05eb4: s_cbranch_vccz 2756
    dd 0xbe99007e    ; 05eb8: s_mov_b32 s25, exec_lo
    dd 0x7d886648    ; 05ebc: v_cmpx_gt_i32_e32 s72, v51
    dd 0xbfa50ac0    ; 05ec0: s_cbranch_execz 2752
    dd 0xbf88ff83    ; 05ec4: s_wait_alu depctr_vm_vsrc(0)
    dd 0xca220080, 0x03026a82    ; 05ec8: v_dual_mov_b32 v3, 0 :: v_dual_lshlrev_b32 v2, 2, v53
    dd 0xd4440001, 0x02026848    ; 05ed0: v_cmp_gt_i32_e64 s1, s72, v52
    dd 0x3a6c6ac0    ; 05ed8: v_xor_b32_e32 v54, 64, v53
    dd 0xbf882f9f    ; 05edc: s_wait_alu depctr_va_vdst(2)
    dd 0xee05c030, 0x00000022, 0x00040002    ; 05ee0: global_load_b128 v[34:37], v2, s[48:49] offset:1024
    dd 0x50080432    ; 05eec: v_add_nc_u64_e32 v[4:5], s[50:51], v[2:3]
    dd 0xbf850001    ; 05ef0: s_clause 0x1
    dd 0xee05c030, 0x0000001c, 0x00020002    ; 05ef4: global_load_b128 v[28:31], v2, s[48:49] offset:512
    dd 0xee05c030, 0x00000038, 0x00000002    ; 05f00: global_load_b128 v[56:59], v2, s[48:49]
    dd 0xbfc50000    ; 05f0c: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 05f10: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd5010002, 0x00066880    ; 05f14: v_cndmask_b32_e64 v2, 0, v52, s1
    dd 0xd6fb001a, 0x0411ff0c, 0x00000600    ; 05f1c: v_mad_nc_i64_i32 v[26:27], v12, 0x600, v[4:5]
    dd 0xbf870092    ; 05f28: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a040422    ; 05f2c: v_add_nc_u32_e32 v2, s34, v2
    dd 0xd6fb0020, 0x0411ff02, 0x00000600    ; 05f30: v_mad_nc_i64_i32 v[32:33], v2, 0x600, v[4:5]
    dd 0xbf882f9f    ; 05f3c: s_wait_alu depctr_va_vdst(2)
    dd 0xbf850002    ; 05f40: s_clause 0x2
    dd 0xee05c07c, 0x00000016, 0x0004001a    ; 05f44: global_load_b128 v[22:25], v[26:27], off offset:1024
    dd 0xee05c07c, 0x00000012, 0x0002001a    ; 05f50: global_load_b128 v[18:21], v[26:27], off offset:512
    dd 0xee05c07c, 0x0000000e, 0x0000001a    ; 05f5c: global_load_b128 v[14:17], v[26:27], off
    dd 0xbf880f9f    ; 05f68: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850002    ; 05f6c: s_clause 0x2
    dd 0xee05c07c, 0x00000002, 0x00000020    ; 05f70: global_load_b128 v[2:5], v[32:33], off
    dd 0xee05c07c, 0x00000006, 0x00020020    ; 05f7c: global_load_b128 v[6:9], v[32:33], off offset:512
    dd 0xee05c07c, 0x0000000a, 0x00040020    ; 05f88: global_load_b128 v[10:13], v[32:33], off offset:1024
    dd 0xbfc00005    ; 05f94: s_wait_loadcnt 0x5
    dd 0xcc294026, 0x1a024918    ; 05f98: v_pk_add_f32 v[38:39], v[24:25], v[36:37]
    dd 0xbfc00004    ; 05fa0: s_wait_loadcnt 0x4
    dd 0xcc29402e, 0x1a023d14    ; 05fa4: v_pk_add_f32 v[46:47], v[20:21], v[30:31]
    dd 0xbfc00003    ; 05fac: s_wait_loadcnt 0x3
    dd 0xcc29402a, 0x1a027510    ; 05fb0: v_pk_add_f32 v[42:43], v[16:17], v[58:59]
    dd 0xcc294030, 0x1a023912    ; 05fb8: v_pk_add_f32 v[48:49], v[18:19], v[28:29]
    dd 0xcc29402c, 0x1a02710e    ; 05fc0: v_pk_add_f32 v[44:45], v[14:15], v[56:57]
    dd 0xcc294028, 0x1a024516    ; 05fc8: v_pk_add_f32 v[40:41], v[22:23], v[34:35]
    dd 0xbfc00002    ; 05fd0: s_wait_loadcnt 0x2
    dd 0xbfc50003    ; 05fd4: s_wait_xcnt 0x3
    dd 0xbf88ff8f    ; 05fd8: s_wait_alu depctr_vm_vsrc(3)
    dd 0xcc29401a, 0x1a027504    ; 05fdc: v_pk_add_f32 v[26:27], v[4:5], v[58:59]
    dd 0xbfc00001    ; 05fe4: s_wait_loadcnt 0x1
    dd 0xbfc50000    ; 05fe8: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 05fec: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcc294020, 0x1a023d08    ; 05ff0: v_pk_add_f32 v[32:33], v[8:9], v[30:31]
    dd 0xcc29401e, 0x1a023906    ; 05ff8: v_pk_add_f32 v[30:31], v[6:7], v[28:29]
    dd 0xcc29401c, 0x1a027102    ; 06000: v_pk_add_f32 v[28:29], v[2:3], v[56:57]
    dd 0xbfc00000    ; 06008: s_wait_loadcnt 0x0
    dd 0xcc294024, 0x1a02490c    ; 0600c: v_pk_add_f32 v[36:37], v[12:13], v[36:37]
    dd 0xcc294022, 0x1a02450a    ; 06014: v_pk_add_f32 v[34:35], v[10:11], v[34:35]
    dd 0xd62a0037, 0x04aa5b2c    ; 0601c: v_max3_num_f32 v55, v44, v45, v42
    dd 0xd62a0038, 0x04ba6330    ; 06024: v_max3_num_f32 v56, v48, v49, v46
    dd 0xd62a0039, 0x049a5328    ; 0602c: v_max3_num_f32 v57, v40, v41, v38
    dd 0xd62a003a, 0x046a3b1c    ; 06034: v_max3_num_f32 v58, v28, v29, v26
    dd 0xd62a003b, 0x04823f1e    ; 0603c: v_max3_num_f32 v59, v30, v31, v32
    dd 0xd62a003c, 0x04924722    ; 06044: v_max3_num_f32 v60, v34, v35, v36
    dd 0xd62a0037, 0x04e25737    ; 0604c: v_max3_num_f32 v55, v55, v43, v56
    dd 0xbf870113    ; 06054: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd62a0038, 0x04ee373a    ; 06058: v_max3_num_f32 v56, v58, v27, v59
    dd 0xd62a0037, 0x04e65f37    ; 06060: v_max3_num_f32 v55, v55, v47, v57
    dd 0xbf870092    ; 06068: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd62a0038, 0x04f24338    ; 0606c: v_max3_num_f32 v56, v56, v33, v60
    dd 0xcf28a137, 0x00270138, 0x3700253b    ; 06074: v_dual_max_num_f32 v59, v55, v39 :: v_dual_max_num_f32 v55, v56, v37
    dd 0xbf870111    ; 06080: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x7e7002fa, 0xff01613b    ; 06084: v_mov_b32_dpp v56, v59 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0x7e7202fa, 0xff016137    ; 0608c: v_mov_b32_dpp v57, v55 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf870112    ; 06094: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x2c70713b    ; 06098: v_max_num_f32_e32 v56, v59, v56
    dd 0x2c727337    ; 0609c: v_max_num_f32_e32 v57, v55, v57
    dd 0xbf870112    ; 060a0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x7e7402fa, 0xff016238    ; 060a4: v_mov_b32_dpp v58, v56 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0x7e7802fa, 0xff016239    ; 060ac: v_mov_b32_dpp v60, v57 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 060b4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xca947538, 0x38387939    ; 060b8: v_dual_max_num_f32 v56, v56, v58 :: v_dual_max_num_f32 v57, v57, v60
    dd 0x7e7402fa, 0xff016438    ; 060c0: v_mov_b32_dpp v58, v56 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870092    ; 060c8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x7e7802fa, 0xff016439    ; 060cc: v_mov_b32_dpp v60, v57 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xca947538, 0x38387939    ; 060d4: v_dual_max_num_f32 v56, v56, v58 :: v_dual_max_num_f32 v57, v57, v60
    dd 0xbf870111    ; 060dc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x7e7402fa, 0xff016838    ; 060e0: v_mov_b32_dpp v58, v56 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0x7e7802fa, 0xff016839    ; 060e8: v_mov_b32_dpp v60, v57 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf870001    ; 060f0: s_delay_alu instid0(VALU_DEP_1)
    dd 0xca947538, 0x38387939    ; 060f4: v_dual_max_num_f32 v56, v56, v58 :: v_dual_max_num_f32 v57, v57, v60
    dd 0xbf880f9f    ; 060fc: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x3c003836    ; 06100: ds_bpermute_b32 v60, v54, v56
    dd 0xdacc0000, 0x3a003936    ; 06108: ds_bpermute_b32 v58, v54, v57
    dd 0xbfc60001    ; 06110: s_wait_dscnt 0x1
    dd 0xbf88ff87    ; 06114: s_wait_alu depctr_vm_vsrc(1)
    dd 0x2c707938    ; 06118: v_max_num_f32_e32 v56, v56, v60
    dd 0xbf870001    ; 0611c: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd412000d, 0x0202713b    ; 06120: v_cmp_eq_f32_e64 s13, v59, v56
    dd 0xd412000c, 0x02027127    ; 06128: v_cmp_eq_f32_e64 s12, v39, v56
    dd 0xd412000b, 0x02027126    ; 06130: v_cmp_eq_f32_e64 s11, v38, v56
    dd 0xd412000a, 0x02027129    ; 06138: v_cmp_eq_f32_e64 s10, v41, v56
    dd 0xd4120009, 0x02027128    ; 06140: v_cmp_eq_f32_e64 s9, v40, v56
    dd 0xd4120008, 0x0202712f    ; 06148: v_cmp_eq_f32_e64 s8, v47, v56
    dd 0xd4120007, 0x0202712e    ; 06150: v_cmp_eq_f32_e64 s7, v46, v56
    dd 0xd4120006, 0x02027131    ; 06158: v_cmp_eq_f32_e64 s6, v49, v56
    dd 0xd4120005, 0x02027130    ; 06160: v_cmp_eq_f32_e64 s5, v48, v56
    dd 0xd4120004, 0x0202712b    ; 06168: v_cmp_eq_f32_e64 s4, v43, v56
    dd 0xd4120003, 0x0202712a    ; 06170: v_cmp_eq_f32_e64 s3, v42, v56
    dd 0xd4120002, 0x0202712d    ; 06178: v_cmp_eq_f32_e64 s2, v45, v56
    dd 0x7c24712c    ; 06180: v_cmp_eq_f32_e32 vcc_lo, v44, v56
    dd 0xd5010038, 0x00311680    ; 06184: v_cndmask_b32_e64 v56, 0, 11, s12
    dd 0xbe8f080d    ; 0618c: s_ctz_i32_b32 s15, s13
    dd 0xbf07800d    ; 06190: s_cmp_lg_u32 s13, 0
    dd 0x9824800f    ; 06194: s_cselect_b32 s36, s15, 0
    dd 0xbf8704a1    ; 06198: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xd5010038, 0x002d1538    ; 0619c: v_cndmask_b32_e64 v56, v56, 10, s11
    dd 0x810ec10d    ; 061a4: s_add_co_i32 s14, s13, -1
    dd 0x8b0e0e0d    ; 061a8: s_and_b32 s14, s13, s14
    dd 0xbf870091    ; 061ac: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010038, 0x00291338    ; 061b0: v_cndmask_b32_e64 v56, v56, 9, s10
    dd 0xd5010038, 0x00251138    ; 061b8: v_cndmask_b32_e64 v56, v56, 8, s9
    dd 0xbf870091    ; 061c0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010038, 0x00210f38    ; 061c4: v_cndmask_b32_e64 v56, v56, 7, s8
    dd 0xd5010038, 0x001d0d38    ; 061cc: v_cndmask_b32_e64 v56, v56, 6, s7
    dd 0xbf870091    ; 061d4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010038, 0x00190b38    ; 061d8: v_cndmask_b32_e64 v56, v56, 5, s6
    dd 0xd5010038, 0x00150938    ; 061e0: v_cndmask_b32_e64 v56, v56, 4, s5
    dd 0xbf870091    ; 061e8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010038, 0x00110738    ; 061ec: v_cndmask_b32_e64 v56, v56, 3, s4
    dd 0xd5010038, 0x000d0538    ; 061f4: v_cndmask_b32_e64 v56, v56, 2, s3
    dd 0xbf870091    ; 061fc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010038, 0x00090338    ; 06200: v_cndmask_b32_e64 v56, v56, 1, s2
    dd 0xd5010038, 0x01a90138    ; 06208: v_cndmask_b32_e64 v56, v56, 0, vcc_lo
    dd 0xbf870091    ; 06210: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf452085, 0x00380083, 0x3c40383b    ; 06214: v_dual_lshlrev_b32 v59, 5, v56 :: v_dual_bitop2_b32 v60, 3, v56 bitop3:0x40
    dd 0x367676ff, 0x7fffff80    ; 06220: v_and_b32_e32 v59, 0x7fffff80, v59
    dd 0xbf870001    ; 06228: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd658003b, 0x04d6773c    ; 0622c: v_or3_b32 v59, v60, v59, v53
    dd 0xbfa21940    ; 06234: s_cbranch_scc1 6464
    dd 0xbfc60000    ; 06238: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 0623c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf289139, 0x003a010e, 0x3a0c1939    ; 06240: v_dual_max_num_f32 v57, v57, v58 :: v_dual_cndmask_b32 v58, v14, v25, s12
    dd 0xd760001e, 0x0200493b    ; 0624c: v_readlane_b32 s30, v59, s36
    dd 0xbf870192    ; 06254: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd4120017, 0x02027337    ; 06258: v_cmp_eq_f32_e64 s23, v55, v57
    dd 0xd501003a, 0x002e313a    ; 06260: v_cndmask_b32_e64 v58, v58, v24, s11
    dd 0xd4120016, 0x02027325    ; 06268: v_cmp_eq_f32_e64 s22, v37, v57
    dd 0xd412000b, 0x02027324    ; 06270: v_cmp_eq_f32_e64 s11, v36, v57
    dd 0xd412000c, 0x02027323    ; 06278: v_cmp_eq_f32_e64 s12, v35, v57
    dd 0xd412000d, 0x02027322    ; 06280: v_cmp_eq_f32_e64 s13, v34, v57
    dd 0xd412000e, 0x02027321    ; 06288: v_cmp_eq_f32_e64 s14, v33, v57
    dd 0xd412000f, 0x02027320    ; 06290: v_cmp_eq_f32_e64 s15, v32, v57
    dd 0xd4120010, 0x0202731f    ; 06298: v_cmp_eq_f32_e64 s16, v31, v57
    dd 0xd4120011, 0x0202731e    ; 062a0: v_cmp_eq_f32_e64 s17, v30, v57
    dd 0xd4120012, 0x0202731b    ; 062a8: v_cmp_eq_f32_e64 s18, v27, v57
    dd 0xd4120013, 0x0202731a    ; 062b0: v_cmp_eq_f32_e64 s19, v26, v57
    dd 0xd4120014, 0x0202731d    ; 062b8: v_cmp_eq_f32_e64 s20, v29, v57
    dd 0xd4120015, 0x0202731c    ; 062c0: v_cmp_eq_f32_e64 s21, v28, v57
    dd 0xd5010039, 0x002a2f3a    ; 062c8: v_cndmask_b32_e64 v57, v58, v23, s10
    dd 0xd501003a, 0x00591680    ; 062d0: v_cndmask_b32_e64 v58, 0, 11, s22
    dd 0xbe8a0817    ; 062d8: s_ctz_i32_b32 s10, s23
    dd 0xbf078017    ; 062dc: s_cmp_lg_u32 s23, 0
    dd 0xbf870112    ; 062e0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x00262d39    ; 062e4: v_cndmask_b32_e64 v57, v57, v22, s9
    dd 0xd501003a, 0x002d153a    ; 062ec: v_cndmask_b32_e64 v58, v58, 10, s11
    dd 0x9809800a    ; 062f4: s_cselect_b32 s9, s10, 0
    dd 0x811cc117    ; 062f8: s_add_co_i32 s28, s23, -1
    dd 0xbf870112    ; 062fc: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x00222b39    ; 06300: v_cndmask_b32_e64 v57, v57, v21, s8
    dd 0xd501003a, 0x0031133a    ; 06308: v_cndmask_b32_e64 v58, v58, 9, s12
    dd 0x8b081c17    ; 06310: s_and_b32 s8, s23, s28
    dd 0xbf870112    ; 06314: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x001e2939    ; 06318: v_cndmask_b32_e64 v57, v57, v20, s7
    dd 0xd501003a, 0x0035113a    ; 06320: v_cndmask_b32_e64 v58, v58, 8, s13
    dd 0xbf870112    ; 06328: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x001a2739    ; 0632c: v_cndmask_b32_e64 v57, v57, v19, s6
    dd 0xd501003a, 0x00390f3a    ; 06334: v_cndmask_b32_e64 v58, v58, 7, s14
    dd 0xbf870112    ; 0633c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x00162539    ; 06340: v_cndmask_b32_e64 v57, v57, v18, s5
    dd 0xd501003a, 0x003d0d3a    ; 06348: v_cndmask_b32_e64 v58, v58, 6, s15
    dd 0xbf870112    ; 06350: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x00122339    ; 06354: v_cndmask_b32_e64 v57, v57, v17, s4
    dd 0xd501003a, 0x00410b3a    ; 0635c: v_cndmask_b32_e64 v58, v58, 5, s16
    dd 0xbf870112    ; 06364: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x000e2139    ; 06368: v_cndmask_b32_e64 v57, v57, v16, s3
    dd 0xd501003a, 0x0045093a    ; 06370: v_cndmask_b32_e64 v58, v58, 4, s17
    dd 0xbf870112    ; 06378: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x000a1f39    ; 0637c: v_cndmask_b32_e64 v57, v57, v15, s2
    dd 0xd501003a, 0x0049073a    ; 06384: v_cndmask_b32_e64 v58, v58, 3, s18
    dd 0xbf870112    ; 0638c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x02721d39    ; 06390: v_cndmask_b32_e32 v57, v57, v14, vcc_lo
    dd 0xd501003a, 0x004d053a    ; 06394: v_cndmask_b32_e64 v58, v58, 2, s19
    dd 0xbf870112    ; 0639c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd760001d, 0x02004939    ; 063a0: v_readlane_b32 s29, v57, s36
    dd 0xd5010039, 0x0051033a    ; 063a8: v_cndmask_b32_e64 v57, v58, 1, s20
    dd 0xbf870091    ; 063b0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010039, 0x00550139    ; 063b4: v_cndmask_b32_e64 v57, v57, 0, s21
    dd 0xcf452085, 0x00390083, 0x3b40393a    ; 063bc: v_dual_lshlrev_b32 v58, 5, v57 :: v_dual_bitop2_b32 v59, 3, v57 bitop3:0x40
    dd 0xbf870091    ; 063c8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x367474ff, 0x7fffff80    ; 063cc: v_and_b32_e32 v58, 0x7fffff80, v58
    dd 0xd658003a, 0x04d6753b    ; 063d4: v_or3_b32 v58, v59, v58, v53
    dd 0xbfa218fd    ; 063dc: s_cbranch_scc1 6397
    dd 0xd501003b, 0x005a1b02    ; 063e0: v_cndmask_b32_e64 v59, v2, v13, s22
    dd 0xbf870112    ; 063e8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd760001f, 0x0200133a    ; 063ec: v_readlane_b32 s31, v58, s9
    dd 0xd501003a, 0x002e193b    ; 063f4: v_cndmask_b32_e64 v58, v59, v12, s11
    dd 0xbf870091    ; 063fc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003a, 0x0032173a    ; 06400: v_cndmask_b32_e64 v58, v58, v11, s12
    dd 0xd501003a, 0x0036153a    ; 06408: v_cndmask_b32_e64 v58, v58, v10, s13
    dd 0xbf870091    ; 06410: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003a, 0x003a133a    ; 06414: v_cndmask_b32_e64 v58, v58, v9, s14
    dd 0xd501003a, 0x003e113a    ; 0641c: v_cndmask_b32_e64 v58, v58, v8, s15
    dd 0xbf870091    ; 06424: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003a, 0x00420f3a    ; 06428: v_cndmask_b32_e64 v58, v58, v7, s16
    dd 0xd501003a, 0x00460d3a    ; 06430: v_cndmask_b32_e64 v58, v58, v6, s17
    dd 0xbf870091    ; 06438: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003a, 0x004a0b3a    ; 0643c: v_cndmask_b32_e64 v58, v58, v5, s18
    dd 0xd501003a, 0x004e093a    ; 06444: v_cndmask_b32_e64 v58, v58, v4, s19
    dd 0xbf870091    ; 0644c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003a, 0x0052073a    ; 06450: v_cndmask_b32_e64 v58, v58, v3, s20
    dd 0xd501003a, 0x0056053a    ; 06458: v_cndmask_b32_e64 v58, v58, v2, s21
    dd 0xbf870001    ; 06460: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd760001c, 0x0200133a    ; 06464: v_readlane_b32 s28, v58, s9
    dd 0xbe8d007e    ; 0646c: s_mov_b32 s13, exec_lo
    dd 0x7d940209    ; 06470: v_cmpx_eq_u32_e32 s9, v1
    dd 0xbfa50047    ; 06474: s_cbranch_execz 71
    dd 0x7c9a7287    ; 06478: v_cmp_ne_u32_e32 vcc_lo, 7, v57
    dd 0xd44d0002, 0x02027286    ; 0647c: v_cmp_ne_u32_e64 s2, 6, v57
    dd 0xd44d0003, 0x02027285    ; 06484: v_cmp_ne_u32_e64 s3, 5, v57
    dd 0xd44d0004, 0x02027284    ; 0648c: v_cmp_ne_u32_e64 s4, 4, v57
    dd 0xd44d0005, 0x02027283    ; 06494: v_cmp_ne_u32_e64 s5, 3, v57
    dd 0xd44d0006, 0x02027282    ; 0649c: v_cmp_ne_u32_e64 s6, 2, v57
    dd 0xd44d0007, 0x02027281    ; 064a4: v_cmp_ne_u32_e64 s7, 1, v57
    dd 0xd44d0008, 0x02027280    ; 064ac: v_cmp_ne_u32_e64 s8, 0, v57
    dd 0xd44d0009, 0x0202728b    ; 064b4: v_cmp_ne_u32_e64 s9, 11, v57
    dd 0xd44d000a, 0x0202728a    ; 064bc: v_cmp_ne_u32_e64 s10, 10, v57
    dd 0xd44d000b, 0x02027289    ; 064c4: v_cmp_ne_u32_e64 s11, 9, v57
    dd 0xd44d000c, 0x02027288    ; 064cc: v_cmp_ne_u32_e64 s12, 8, v57
    dd 0x024242ff, 0xff800000    ; 064d4: v_cndmask_b32_e32 v33, 0xff800000, v33, vcc_lo
    dd 0xd5010020, 0x000a40ff, 0xff800000    ; 064dc: v_cndmask_b32_e64 v32, 0xff800000, v32, s2
    dd 0xd501001f, 0x000e3eff, 0xff800000    ; 064e8: v_cndmask_b32_e64 v31, 0xff800000, v31, s3
    dd 0xd501001e, 0x00123cff, 0xff800000    ; 064f4: v_cndmask_b32_e64 v30, 0xff800000, v30, s4
    dd 0xd501001b, 0x001636ff, 0xff800000    ; 06500: v_cndmask_b32_e64 v27, 0xff800000, v27, s5
    dd 0xd501001a, 0x001a34ff, 0xff800000    ; 0650c: v_cndmask_b32_e64 v26, 0xff800000, v26, s6
    dd 0xd501001d, 0x001e3aff, 0xff800000    ; 06518: v_cndmask_b32_e64 v29, 0xff800000, v29, s7
    dd 0xd501001c, 0x002238ff, 0xff800000    ; 06524: v_cndmask_b32_e64 v28, 0xff800000, v28, s8
    dd 0xd5010025, 0x00264aff, 0xff800000    ; 06530: v_cndmask_b32_e64 v37, 0xff800000, v37, s9
    dd 0xd5010024, 0x002a48ff, 0xff800000    ; 0653c: v_cndmask_b32_e64 v36, 0xff800000, v36, s10
    dd 0xd5010023, 0x002e46ff, 0xff800000    ; 06548: v_cndmask_b32_e64 v35, 0xff800000, v35, s11
    dd 0xd5010022, 0x003244ff, 0xff800000    ; 06554: v_cndmask_b32_e64 v34, 0xff800000, v34, s12
    dd 0xd62a0037, 0x046a3b1c    ; 06560: v_max3_num_f32 v55, v28, v29, v26
    dd 0xd62a0039, 0x04823f1e    ; 06568: v_max3_num_f32 v57, v30, v31, v32
    dd 0xbf870113    ; 06570: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd62a003a, 0x04924722    ; 06574: v_max3_num_f32 v58, v34, v35, v36
    dd 0xd62a0037, 0x04e63737    ; 0657c: v_max3_num_f32 v55, v55, v27, v57
    dd 0xbf870091    ; 06584: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd62a0037, 0x04ea4337    ; 06588: v_max3_num_f32 v55, v55, v33, v58
    dd 0x2c6e4b37    ; 06590: v_max_num_f32_e32 v55, v55, v37
    dd 0x8c7e0d7e    ; 06594: s_or_b32 exec_lo, exec_lo, s13
    dd 0xbf870001    ; 06598: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7e7202fa, 0xff016137    ; 0659c: v_mov_b32_dpp v57, v55 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0x7c940224    ; 065a4: v_cmp_eq_u32_e32 vcc_lo, s36, v1
    dd 0xd44d0002, 0x02027080    ; 065a8: v_cmp_ne_u32_e64 s2, 0, v56
    dd 0xd44d0003, 0x02027081    ; 065b0: v_cmp_ne_u32_e64 s3, 1, v56
    dd 0xd44d0004, 0x02027082    ; 065b8: v_cmp_ne_u32_e64 s4, 2, v56
    dd 0xd44d0005, 0x02027083    ; 065c0: v_cmp_ne_u32_e64 s5, 3, v56
    dd 0xd44d0006, 0x02027084    ; 065c8: v_cmp_ne_u32_e64 s6, 4, v56
    dd 0xd44d0007, 0x02027085    ; 065d0: v_cmp_ne_u32_e64 s7, 5, v56
    dd 0xd44d0008, 0x02027086    ; 065d8: v_cmp_ne_u32_e64 s8, 6, v56
    dd 0xd44d0009, 0x02027087    ; 065e0: v_cmp_ne_u32_e64 s9, 7, v56
    dd 0xd44d000a, 0x02027088    ; 065e8: v_cmp_ne_u32_e64 s10, 8, v56
    dd 0xd44d000b, 0x02027089    ; 065f0: v_cmp_ne_u32_e64 s11, 9, v56
    dd 0xd44d000c, 0x0202708a    ; 065f8: v_cmp_ne_u32_e64 s12, 10, v56
    dd 0xd44d000d, 0x0202708b    ; 06600: v_cmp_ne_u32_e64 s13, 11, v56
    dd 0xd5010038, 0x000a58ff, 0xff800000    ; 06608: v_cndmask_b32_e64 v56, 0xff800000, v44, s2
    dd 0xd501003a, 0x000e5aff, 0xff800000    ; 06614: v_cndmask_b32_e64 v58, 0xff800000, v45, s3
    dd 0xd501003b, 0x001254ff, 0xff800000    ; 06620: v_cndmask_b32_e64 v59, 0xff800000, v42, s4
    dd 0xd501003c, 0x001656ff, 0xff800000    ; 0662c: v_cndmask_b32_e64 v60, 0xff800000, v43, s5
    dd 0xd501003d, 0x001a60ff, 0xff800000    ; 06638: v_cndmask_b32_e64 v61, 0xff800000, v48, s6
    dd 0xd501003e, 0x001e62ff, 0xff800000    ; 06644: v_cndmask_b32_e64 v62, 0xff800000, v49, s7
    dd 0xd501003f, 0x00225cff, 0xff800000    ; 06650: v_cndmask_b32_e64 v63, 0xff800000, v46, s8
    dd 0xd5010040, 0x00265eff, 0xff800000    ; 0665c: v_cndmask_b32_e64 v64, 0xff800000, v47, s9
    dd 0xd5010041, 0x002a50ff, 0xff800000    ; 06668: v_cndmask_b32_e64 v65, 0xff800000, v40, s10
    dd 0xd5010042, 0x002e52ff, 0xff800000    ; 06674: v_cndmask_b32_e64 v66, 0xff800000, v41, s11
    dd 0xd5010043, 0x00324cff, 0xff800000    ; 06680: v_cndmask_b32_e64 v67, 0xff800000, v38, s12
    dd 0xbe8200ff, 0xff800000    ; 0668c: s_mov_b32 s2, 0xff800000
    dd 0xbf8701b9    ; 06694: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(VALU_DEP_3)
    dd 0xcf24a002, 0x0d270137, 0x39003944    ; 06698: v_dual_cndmask_b32 v68, s2, v39, s13 :: v_dual_max_num_f32 v57, v55, v57
    dd 0xca52812f, 0x2f2e7f2e    ; 066a4: v_dual_cndmask_b32 v47, v47, v64 :: v_dual_cndmask_b32 v46, v46, v63
    dd 0xca527d31, 0x31307b30    ; 066ac: v_dual_cndmask_b32 v49, v49, v62 :: v_dual_cndmask_b32 v48, v48, v61
    dd 0x7e7a02fa, 0xff016239    ; 066b4: v_mov_b32_dpp v61, v57 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xca52792b, 0x2b2a772a    ; 066bc: v_dual_cndmask_b32 v43, v43, v60 :: v_dual_cndmask_b32 v42, v42, v59
    dd 0xca52752d, 0x2d2c712c    ; 066c4: v_dual_cndmask_b32 v45, v45, v58 :: v_dual_cndmask_b32 v44, v44, v56
    dd 0xca528927, 0x27268726    ; 066cc: v_dual_cndmask_b32 v39, v39, v68 :: v_dual_cndmask_b32 v38, v38, v67
    dd 0xca528529, 0x29288328    ; 066d4: v_dual_cndmask_b32 v41, v41, v66 :: v_dual_cndmask_b32 v40, v40, v65
    dd 0xbf870233    ; 066dc: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(VALU_DEP_4)
    dd 0xd62a0038, 0x04aa5b2c    ; 066e0: v_max3_num_f32 v56, v44, v45, v42
    dd 0xd62a003a, 0x04ba6330    ; 066e8: v_max3_num_f32 v58, v48, v49, v46
    dd 0x2c727b39    ; 066f0: v_max_num_f32_e32 v57, v57, v61
    dd 0xd62a003b, 0x049a5328    ; 066f4: v_max3_num_f32 v59, v40, v41, v38
    dd 0xbf870193    ; 066fc: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd62a0038, 0x04ea5738    ; 06700: v_max3_num_f32 v56, v56, v43, v58
    dd 0x7e7402fa, 0xff016439    ; 06708: v_mov_b32_dpp v58, v57 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870092    ; 06710: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd62a0038, 0x04ee5f38    ; 06714: v_max3_num_f32 v56, v56, v47, v59
    dd 0xca947539, 0x39384f38    ; 0671c: v_dual_max_num_f32 v57, v57, v58 :: v_dual_max_num_f32 v56, v56, v39
    dd 0xbf870111    ; 06724: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x7e7402fa, 0xff016839    ; 06728: v_mov_b32_dpp v58, v57 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0x7e7602fa, 0xff016138    ; 06730: v_mov_b32_dpp v59, v56 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf8700c1    ; 06738: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_1)
    dd 0xcf28a139, 0x003a0138, 0x3b003b39    ; 0673c: v_dual_max_num_f32 v57, v57, v58 :: v_dual_max_num_f32 v59, v56, v59
    dd 0xbf880f9f    ; 06748: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x3a003936    ; 0674c: ds_bpermute_b32 v58, v54, v57
    dd 0x7e7802fa, 0xff01623b    ; 06754: v_mov_b32_dpp v60, v59 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0x2c76793b    ; 0675c: v_max_num_f32_e32 v59, v59, v60
    dd 0xbf870091    ; 06760: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x7e7802fa, 0xff01643b    ; 06764: v_mov_b32_dpp v60, v59 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0x2c76793b    ; 0676c: v_max_num_f32_e32 v59, v59, v60
    dd 0xbf870091    ; 06770: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x7e7802fa, 0xff01683b    ; 06774: v_mov_b32_dpp v60, v59 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0x2c76793b    ; 0677c: v_max_num_f32_e32 v59, v59, v60
    dd 0xbf880f9f    ; 06780: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x3c003b36    ; 06784: ds_bpermute_b32 v60, v54, v59
    dd 0xbfc60000    ; 0678c: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 06790: s_wait_alu depctr_vm_vsrc(0)
    dd 0x2c76793b    ; 06794: v_max_num_f32_e32 v59, v59, v60
    dd 0xbf870001    ; 06798: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd412000d, 0x02027738    ; 0679c: v_cmp_eq_f32_e64 s13, v56, v59
    dd 0xd412000c, 0x02027727    ; 067a4: v_cmp_eq_f32_e64 s12, v39, v59
    dd 0xd412000b, 0x02027726    ; 067ac: v_cmp_eq_f32_e64 s11, v38, v59
    dd 0xd412000a, 0x02027729    ; 067b4: v_cmp_eq_f32_e64 s10, v41, v59
    dd 0xd4120009, 0x02027728    ; 067bc: v_cmp_eq_f32_e64 s9, v40, v59
    dd 0xd4120008, 0x0202772f    ; 067c4: v_cmp_eq_f32_e64 s8, v47, v59
    dd 0xd4120007, 0x0202772e    ; 067cc: v_cmp_eq_f32_e64 s7, v46, v59
    dd 0xd4120006, 0x02027731    ; 067d4: v_cmp_eq_f32_e64 s6, v49, v59
    dd 0xd4120005, 0x02027730    ; 067dc: v_cmp_eq_f32_e64 s5, v48, v59
    dd 0xd4120004, 0x0202772b    ; 067e4: v_cmp_eq_f32_e64 s4, v43, v59
    dd 0xd4120003, 0x0202772a    ; 067ec: v_cmp_eq_f32_e64 s3, v42, v59
    dd 0xd4120002, 0x0202772d    ; 067f4: v_cmp_eq_f32_e64 s2, v45, v59
    dd 0x7c24772c    ; 067fc: v_cmp_eq_f32_e32 vcc_lo, v44, v59
    dd 0xd5010038, 0x00311680    ; 06800: v_cndmask_b32_e64 v56, 0, 11, s12
    dd 0xbe8f080d    ; 06808: s_ctz_i32_b32 s15, s13
    dd 0xbf07800d    ; 0680c: s_cmp_lg_u32 s13, 0
    dd 0x9828800f    ; 06810: s_cselect_b32 s40, s15, 0
    dd 0xbf8704a1    ; 06814: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xd5010038, 0x002d1538    ; 06818: v_cndmask_b32_e64 v56, v56, 10, s11
    dd 0x810ec10d    ; 06820: s_add_co_i32 s14, s13, -1
    dd 0x8b0e0e0d    ; 06824: s_and_b32 s14, s13, s14
    dd 0xbf870091    ; 06828: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010038, 0x00291338    ; 0682c: v_cndmask_b32_e64 v56, v56, 9, s10
    dd 0xd5010038, 0x00251138    ; 06834: v_cndmask_b32_e64 v56, v56, 8, s9
    dd 0xbf870091    ; 0683c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010038, 0x00210f38    ; 06840: v_cndmask_b32_e64 v56, v56, 7, s8
    dd 0xd5010038, 0x001d0d38    ; 06848: v_cndmask_b32_e64 v56, v56, 6, s7
    dd 0xbf870091    ; 06850: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010038, 0x00190b38    ; 06854: v_cndmask_b32_e64 v56, v56, 5, s6
    dd 0xd5010038, 0x00150938    ; 0685c: v_cndmask_b32_e64 v56, v56, 4, s5
    dd 0xbf870091    ; 06864: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010038, 0x00110738    ; 06868: v_cndmask_b32_e64 v56, v56, 3, s4
    dd 0xd5010038, 0x000d0538    ; 06870: v_cndmask_b32_e64 v56, v56, 2, s3
    dd 0xbf870091    ; 06878: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010038, 0x00090338    ; 0687c: v_cndmask_b32_e64 v56, v56, 1, s2
    dd 0xd5010038, 0x01a90138    ; 06884: v_cndmask_b32_e64 v56, v56, 0, vcc_lo
    dd 0xbf870091    ; 0688c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf452085, 0x00380083, 0x3c40383b    ; 06890: v_dual_lshlrev_b32 v59, 5, v56 :: v_dual_bitop2_b32 v60, 3, v56 bitop3:0x40
    dd 0x367676ff, 0x7fffff80    ; 0689c: v_and_b32_e32 v59, 0x7fffff80, v59
    dd 0xbf870001    ; 068a4: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd658003b, 0x04d6773c    ; 068a8: v_or3_b32 v59, v60, v59, v53
    dd 0xbfa217ed    ; 068b0: s_cbranch_scc1 6125
    dd 0xcf289139, 0x003a010e, 0x3a0c1939    ; 068b4: v_dual_max_num_f32 v57, v57, v58 :: v_dual_cndmask_b32 v58, v14, v25, s12
    dd 0xbf870112    ; 068c0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd7600026, 0x0200513b    ; 068c4: v_readlane_b32 s38, v59, s40
    dd 0xd4120017, 0x02027337    ; 068cc: v_cmp_eq_f32_e64 s23, v55, v57
    dd 0xbf870003    ; 068d4: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd501003a, 0x002e313a    ; 068d8: v_cndmask_b32_e64 v58, v58, v24, s11
    dd 0xd4120016, 0x02027325    ; 068e0: v_cmp_eq_f32_e64 s22, v37, v57
    dd 0xd412000b, 0x02027324    ; 068e8: v_cmp_eq_f32_e64 s11, v36, v57
    dd 0xd412000c, 0x02027323    ; 068f0: v_cmp_eq_f32_e64 s12, v35, v57
    dd 0xd412000d, 0x02027322    ; 068f8: v_cmp_eq_f32_e64 s13, v34, v57
    dd 0xd412000e, 0x02027321    ; 06900: v_cmp_eq_f32_e64 s14, v33, v57
    dd 0xd412000f, 0x02027320    ; 06908: v_cmp_eq_f32_e64 s15, v32, v57
    dd 0xd4120010, 0x0202731f    ; 06910: v_cmp_eq_f32_e64 s16, v31, v57
    dd 0xd4120011, 0x0202731e    ; 06918: v_cmp_eq_f32_e64 s17, v30, v57
    dd 0xd4120012, 0x0202731b    ; 06920: v_cmp_eq_f32_e64 s18, v27, v57
    dd 0xd4120013, 0x0202731a    ; 06928: v_cmp_eq_f32_e64 s19, v26, v57
    dd 0xd4120014, 0x0202731d    ; 06930: v_cmp_eq_f32_e64 s20, v29, v57
    dd 0xd4120015, 0x0202731c    ; 06938: v_cmp_eq_f32_e64 s21, v28, v57
    dd 0xd5010039, 0x002a2f3a    ; 06940: v_cndmask_b32_e64 v57, v58, v23, s10
    dd 0xd501003a, 0x00591680    ; 06948: v_cndmask_b32_e64 v58, 0, 11, s22
    dd 0xbe8a0817    ; 06950: s_ctz_i32_b32 s10, s23
    dd 0xbf078017    ; 06954: s_cmp_lg_u32 s23, 0
    dd 0xbf870112    ; 06958: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x00262d39    ; 0695c: v_cndmask_b32_e64 v57, v57, v22, s9
    dd 0xd501003a, 0x002d153a    ; 06964: v_cndmask_b32_e64 v58, v58, 10, s11
    dd 0x9809800a    ; 0696c: s_cselect_b32 s9, s10, 0
    dd 0x8124c117    ; 06970: s_add_co_i32 s36, s23, -1
    dd 0xbf870112    ; 06974: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x00222b39    ; 06978: v_cndmask_b32_e64 v57, v57, v21, s8
    dd 0xd501003a, 0x0031133a    ; 06980: v_cndmask_b32_e64 v58, v58, 9, s12
    dd 0x8b082417    ; 06988: s_and_b32 s8, s23, s36
    dd 0xbf870112    ; 0698c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x001e2939    ; 06990: v_cndmask_b32_e64 v57, v57, v20, s7
    dd 0xd501003a, 0x0035113a    ; 06998: v_cndmask_b32_e64 v58, v58, 8, s13
    dd 0xbf870112    ; 069a0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x001a2739    ; 069a4: v_cndmask_b32_e64 v57, v57, v19, s6
    dd 0xd501003a, 0x00390f3a    ; 069ac: v_cndmask_b32_e64 v58, v58, 7, s14
    dd 0xbf870112    ; 069b4: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x00162539    ; 069b8: v_cndmask_b32_e64 v57, v57, v18, s5
    dd 0xd501003a, 0x003d0d3a    ; 069c0: v_cndmask_b32_e64 v58, v58, 6, s15
    dd 0xbf870112    ; 069c8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x00122339    ; 069cc: v_cndmask_b32_e64 v57, v57, v17, s4
    dd 0xd501003a, 0x00410b3a    ; 069d4: v_cndmask_b32_e64 v58, v58, 5, s16
    dd 0xbf870112    ; 069dc: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x000e2139    ; 069e0: v_cndmask_b32_e64 v57, v57, v16, s3
    dd 0xd501003a, 0x0045093a    ; 069e8: v_cndmask_b32_e64 v58, v58, 4, s17
    dd 0xbf870112    ; 069f0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x000a1f39    ; 069f4: v_cndmask_b32_e64 v57, v57, v15, s2
    dd 0xd501003a, 0x0049073a    ; 069fc: v_cndmask_b32_e64 v58, v58, 3, s18
    dd 0xbf870112    ; 06a04: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x02721d39    ; 06a08: v_cndmask_b32_e32 v57, v57, v14, vcc_lo
    dd 0xd501003a, 0x004d053a    ; 06a0c: v_cndmask_b32_e64 v58, v58, 2, s19
    dd 0xbf870112    ; 06a14: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd7600025, 0x02005139    ; 06a18: v_readlane_b32 s37, v57, s40
    dd 0xd5010039, 0x0051033a    ; 06a20: v_cndmask_b32_e64 v57, v58, 1, s20
    dd 0xbf870091    ; 06a28: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010039, 0x00550139    ; 06a2c: v_cndmask_b32_e64 v57, v57, 0, s21
    dd 0xcf452085, 0x00390083, 0x3b40393a    ; 06a34: v_dual_lshlrev_b32 v58, 5, v57 :: v_dual_bitop2_b32 v59, 3, v57 bitop3:0x40
    dd 0xbf870091    ; 06a40: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x367474ff, 0x7fffff80    ; 06a44: v_and_b32_e32 v58, 0x7fffff80, v58
    dd 0xd658003a, 0x04d6753b    ; 06a4c: v_or3_b32 v58, v59, v58, v53
    dd 0xbfa217ab    ; 06a54: s_cbranch_scc1 6059
    dd 0xd501003b, 0x005a1b02    ; 06a58: v_cndmask_b32_e64 v59, v2, v13, s22
    dd 0xbf870112    ; 06a60: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd7600027, 0x0200133a    ; 06a64: v_readlane_b32 s39, v58, s9
    dd 0xd501003a, 0x002e193b    ; 06a6c: v_cndmask_b32_e64 v58, v59, v12, s11
    dd 0xbf870091    ; 06a74: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003a, 0x0032173a    ; 06a78: v_cndmask_b32_e64 v58, v58, v11, s12
    dd 0xd501003a, 0x0036153a    ; 06a80: v_cndmask_b32_e64 v58, v58, v10, s13
    dd 0xbf870091    ; 06a88: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003a, 0x003a133a    ; 06a8c: v_cndmask_b32_e64 v58, v58, v9, s14
    dd 0xd501003a, 0x003e113a    ; 06a94: v_cndmask_b32_e64 v58, v58, v8, s15
    dd 0xbf870091    ; 06a9c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003a, 0x00420f3a    ; 06aa0: v_cndmask_b32_e64 v58, v58, v7, s16
    dd 0xd501003a, 0x00460d3a    ; 06aa8: v_cndmask_b32_e64 v58, v58, v6, s17
    dd 0xbf870091    ; 06ab0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003a, 0x004a0b3a    ; 06ab4: v_cndmask_b32_e64 v58, v58, v5, s18
    dd 0xd501003a, 0x004e093a    ; 06abc: v_cndmask_b32_e64 v58, v58, v4, s19
    dd 0xbf870091    ; 06ac4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003a, 0x0052073a    ; 06ac8: v_cndmask_b32_e64 v58, v58, v3, s20
    dd 0xd501003a, 0x0056053a    ; 06ad0: v_cndmask_b32_e64 v58, v58, v2, s21
    dd 0xbf870001    ; 06ad8: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd7600024, 0x0200133a    ; 06adc: v_readlane_b32 s36, v58, s9
    dd 0xbe8d007e    ; 06ae4: s_mov_b32 s13, exec_lo
    dd 0x7d940209    ; 06ae8: v_cmpx_eq_u32_e32 s9, v1
    dd 0xbfa50047    ; 06aec: s_cbranch_execz 71
    dd 0x7c9a7287    ; 06af0: v_cmp_ne_u32_e32 vcc_lo, 7, v57
    dd 0xd44d0002, 0x02027286    ; 06af4: v_cmp_ne_u32_e64 s2, 6, v57
    dd 0xd44d0003, 0x02027285    ; 06afc: v_cmp_ne_u32_e64 s3, 5, v57
    dd 0xd44d0004, 0x02027284    ; 06b04: v_cmp_ne_u32_e64 s4, 4, v57
    dd 0xd44d0005, 0x02027283    ; 06b0c: v_cmp_ne_u32_e64 s5, 3, v57
    dd 0xd44d0006, 0x02027282    ; 06b14: v_cmp_ne_u32_e64 s6, 2, v57
    dd 0xd44d0007, 0x02027281    ; 06b1c: v_cmp_ne_u32_e64 s7, 1, v57
    dd 0xd44d0008, 0x02027280    ; 06b24: v_cmp_ne_u32_e64 s8, 0, v57
    dd 0xd44d0009, 0x0202728b    ; 06b2c: v_cmp_ne_u32_e64 s9, 11, v57
    dd 0xd44d000a, 0x0202728a    ; 06b34: v_cmp_ne_u32_e64 s10, 10, v57
    dd 0xd44d000b, 0x02027289    ; 06b3c: v_cmp_ne_u32_e64 s11, 9, v57
    dd 0xd44d000c, 0x02027288    ; 06b44: v_cmp_ne_u32_e64 s12, 8, v57
    dd 0x024242ff, 0xff800000    ; 06b4c: v_cndmask_b32_e32 v33, 0xff800000, v33, vcc_lo
    dd 0xd5010020, 0x000a40ff, 0xff800000    ; 06b54: v_cndmask_b32_e64 v32, 0xff800000, v32, s2
    dd 0xd501001f, 0x000e3eff, 0xff800000    ; 06b60: v_cndmask_b32_e64 v31, 0xff800000, v31, s3
    dd 0xd501001e, 0x00123cff, 0xff800000    ; 06b6c: v_cndmask_b32_e64 v30, 0xff800000, v30, s4
    dd 0xd501001b, 0x001636ff, 0xff800000    ; 06b78: v_cndmask_b32_e64 v27, 0xff800000, v27, s5
    dd 0xd501001a, 0x001a34ff, 0xff800000    ; 06b84: v_cndmask_b32_e64 v26, 0xff800000, v26, s6
    dd 0xd501001d, 0x001e3aff, 0xff800000    ; 06b90: v_cndmask_b32_e64 v29, 0xff800000, v29, s7
    dd 0xd501001c, 0x002238ff, 0xff800000    ; 06b9c: v_cndmask_b32_e64 v28, 0xff800000, v28, s8
    dd 0xd5010025, 0x00264aff, 0xff800000    ; 06ba8: v_cndmask_b32_e64 v37, 0xff800000, v37, s9
    dd 0xd5010024, 0x002a48ff, 0xff800000    ; 06bb4: v_cndmask_b32_e64 v36, 0xff800000, v36, s10
    dd 0xd5010023, 0x002e46ff, 0xff800000    ; 06bc0: v_cndmask_b32_e64 v35, 0xff800000, v35, s11
    dd 0xd5010022, 0x003244ff, 0xff800000    ; 06bcc: v_cndmask_b32_e64 v34, 0xff800000, v34, s12
    dd 0xd62a0037, 0x046a3b1c    ; 06bd8: v_max3_num_f32 v55, v28, v29, v26
    dd 0xd62a0039, 0x04823f1e    ; 06be0: v_max3_num_f32 v57, v30, v31, v32
    dd 0xbf870113    ; 06be8: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd62a003a, 0x04924722    ; 06bec: v_max3_num_f32 v58, v34, v35, v36
    dd 0xd62a0037, 0x04e63737    ; 06bf4: v_max3_num_f32 v55, v55, v27, v57
    dd 0xbf870091    ; 06bfc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd62a0037, 0x04ea4337    ; 06c00: v_max3_num_f32 v55, v55, v33, v58
    dd 0x2c6e4b37    ; 06c08: v_max_num_f32_e32 v55, v55, v37
    dd 0x8c7e0d7e    ; 06c0c: s_or_b32 exec_lo, exec_lo, s13
    dd 0xbf870001    ; 06c10: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7e7202fa, 0xff016137    ; 06c14: v_mov_b32_dpp v57, v55 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0x7c940228    ; 06c1c: v_cmp_eq_u32_e32 vcc_lo, s40, v1
    dd 0xd44d0002, 0x02027080    ; 06c20: v_cmp_ne_u32_e64 s2, 0, v56
    dd 0xd44d0003, 0x02027081    ; 06c28: v_cmp_ne_u32_e64 s3, 1, v56
    dd 0xd44d0004, 0x02027082    ; 06c30: v_cmp_ne_u32_e64 s4, 2, v56
    dd 0xd44d0005, 0x02027083    ; 06c38: v_cmp_ne_u32_e64 s5, 3, v56
    dd 0xd44d0006, 0x02027084    ; 06c40: v_cmp_ne_u32_e64 s6, 4, v56
    dd 0xd44d0007, 0x02027085    ; 06c48: v_cmp_ne_u32_e64 s7, 5, v56
    dd 0xd44d0008, 0x02027086    ; 06c50: v_cmp_ne_u32_e64 s8, 6, v56
    dd 0xd44d0009, 0x02027087    ; 06c58: v_cmp_ne_u32_e64 s9, 7, v56
    dd 0xd44d000a, 0x02027088    ; 06c60: v_cmp_ne_u32_e64 s10, 8, v56
    dd 0xd44d000b, 0x02027089    ; 06c68: v_cmp_ne_u32_e64 s11, 9, v56
    dd 0xd44d000c, 0x0202708a    ; 06c70: v_cmp_ne_u32_e64 s12, 10, v56
    dd 0xd44d000d, 0x0202708b    ; 06c78: v_cmp_ne_u32_e64 s13, 11, v56
    dd 0xd5010038, 0x000a58ff, 0xff800000    ; 06c80: v_cndmask_b32_e64 v56, 0xff800000, v44, s2
    dd 0xd501003a, 0x000e5aff, 0xff800000    ; 06c8c: v_cndmask_b32_e64 v58, 0xff800000, v45, s3
    dd 0xd501003b, 0x001254ff, 0xff800000    ; 06c98: v_cndmask_b32_e64 v59, 0xff800000, v42, s4
    dd 0xd501003c, 0x001656ff, 0xff800000    ; 06ca4: v_cndmask_b32_e64 v60, 0xff800000, v43, s5
    dd 0xd501003d, 0x001a60ff, 0xff800000    ; 06cb0: v_cndmask_b32_e64 v61, 0xff800000, v48, s6
    dd 0xd501003e, 0x001e62ff, 0xff800000    ; 06cbc: v_cndmask_b32_e64 v62, 0xff800000, v49, s7
    dd 0xd501003f, 0x00225cff, 0xff800000    ; 06cc8: v_cndmask_b32_e64 v63, 0xff800000, v46, s8
    dd 0xd5010040, 0x00265eff, 0xff800000    ; 06cd4: v_cndmask_b32_e64 v64, 0xff800000, v47, s9
    dd 0xd5010041, 0x002a50ff, 0xff800000    ; 06ce0: v_cndmask_b32_e64 v65, 0xff800000, v40, s10
    dd 0xd5010042, 0x002e52ff, 0xff800000    ; 06cec: v_cndmask_b32_e64 v66, 0xff800000, v41, s11
    dd 0xd5010043, 0x00324cff, 0xff800000    ; 06cf8: v_cndmask_b32_e64 v67, 0xff800000, v38, s12
    dd 0xbe8200ff, 0xff800000    ; 06d04: s_mov_b32 s2, 0xff800000
    dd 0xbf8701b9    ; 06d0c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(VALU_DEP_3)
    dd 0xcf24a002, 0x0d270137, 0x39003944    ; 06d10: v_dual_cndmask_b32 v68, s2, v39, s13 :: v_dual_max_num_f32 v57, v55, v57
    dd 0xca52812f, 0x2f2e7f2e    ; 06d1c: v_dual_cndmask_b32 v47, v47, v64 :: v_dual_cndmask_b32 v46, v46, v63
    dd 0xca527d31, 0x31307b30    ; 06d24: v_dual_cndmask_b32 v49, v49, v62 :: v_dual_cndmask_b32 v48, v48, v61
    dd 0x7e7a02fa, 0xff016239    ; 06d2c: v_mov_b32_dpp v61, v57 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xca52792b, 0x2b2a772a    ; 06d34: v_dual_cndmask_b32 v43, v43, v60 :: v_dual_cndmask_b32 v42, v42, v59
    dd 0xca52752d, 0x2d2c712c    ; 06d3c: v_dual_cndmask_b32 v45, v45, v58 :: v_dual_cndmask_b32 v44, v44, v56
    dd 0xca528927, 0x27268726    ; 06d44: v_dual_cndmask_b32 v39, v39, v68 :: v_dual_cndmask_b32 v38, v38, v67
    dd 0xca528529, 0x29288328    ; 06d4c: v_dual_cndmask_b32 v41, v41, v66 :: v_dual_cndmask_b32 v40, v40, v65
    dd 0xbf870233    ; 06d54: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(VALU_DEP_4)
    dd 0xd62a0038, 0x04aa5b2c    ; 06d58: v_max3_num_f32 v56, v44, v45, v42
    dd 0xd62a003a, 0x04ba6330    ; 06d60: v_max3_num_f32 v58, v48, v49, v46
    dd 0x2c727b39    ; 06d68: v_max_num_f32_e32 v57, v57, v61
    dd 0xd62a003b, 0x049a5328    ; 06d6c: v_max3_num_f32 v59, v40, v41, v38
    dd 0xbf870193    ; 06d74: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd62a0038, 0x04ea5738    ; 06d78: v_max3_num_f32 v56, v56, v43, v58
    dd 0x7e7402fa, 0xff016439    ; 06d80: v_mov_b32_dpp v58, v57 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870092    ; 06d88: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd62a0038, 0x04ee5f38    ; 06d8c: v_max3_num_f32 v56, v56, v47, v59
    dd 0xca947539, 0x39384f38    ; 06d94: v_dual_max_num_f32 v57, v57, v58 :: v_dual_max_num_f32 v56, v56, v39
    dd 0xbf870111    ; 06d9c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x7e7402fa, 0xff016839    ; 06da0: v_mov_b32_dpp v58, v57 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0x7e7602fa, 0xff016138    ; 06da8: v_mov_b32_dpp v59, v56 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf8700c1    ; 06db0: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_1)
    dd 0xcf28a139, 0x003a0138, 0x3b003b39    ; 06db4: v_dual_max_num_f32 v57, v57, v58 :: v_dual_max_num_f32 v59, v56, v59
    dd 0xbf880f9f    ; 06dc0: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x3a003936    ; 06dc4: ds_bpermute_b32 v58, v54, v57
    dd 0x7e7802fa, 0xff01623b    ; 06dcc: v_mov_b32_dpp v60, v59 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0x2c76793b    ; 06dd4: v_max_num_f32_e32 v59, v59, v60
    dd 0xbf870091    ; 06dd8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x7e7802fa, 0xff01643b    ; 06ddc: v_mov_b32_dpp v60, v59 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0x2c76793b    ; 06de4: v_max_num_f32_e32 v59, v59, v60
    dd 0xbf870091    ; 06de8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x7e7802fa, 0xff01683b    ; 06dec: v_mov_b32_dpp v60, v59 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0x2c76793b    ; 06df4: v_max_num_f32_e32 v59, v59, v60
    dd 0xbf880f9f    ; 06df8: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x3c003b36    ; 06dfc: ds_bpermute_b32 v60, v54, v59
    dd 0xbfc60000    ; 06e04: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 06e08: s_wait_alu depctr_vm_vsrc(0)
    dd 0x2c76793b    ; 06e0c: v_max_num_f32_e32 v59, v59, v60
    dd 0xbf870001    ; 06e10: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd412000d, 0x02027738    ; 06e14: v_cmp_eq_f32_e64 s13, v56, v59
    dd 0xd412000c, 0x02027727    ; 06e1c: v_cmp_eq_f32_e64 s12, v39, v59
    dd 0xd412000b, 0x02027726    ; 06e24: v_cmp_eq_f32_e64 s11, v38, v59
    dd 0xd412000a, 0x02027729    ; 06e2c: v_cmp_eq_f32_e64 s10, v41, v59
    dd 0xd4120009, 0x02027728    ; 06e34: v_cmp_eq_f32_e64 s9, v40, v59
    dd 0xd4120008, 0x0202772f    ; 06e3c: v_cmp_eq_f32_e64 s8, v47, v59
    dd 0xd4120007, 0x0202772e    ; 06e44: v_cmp_eq_f32_e64 s7, v46, v59
    dd 0xd4120006, 0x02027731    ; 06e4c: v_cmp_eq_f32_e64 s6, v49, v59
    dd 0xd4120005, 0x02027730    ; 06e54: v_cmp_eq_f32_e64 s5, v48, v59
    dd 0xd4120004, 0x0202772b    ; 06e5c: v_cmp_eq_f32_e64 s4, v43, v59
    dd 0xd4120003, 0x0202772a    ; 06e64: v_cmp_eq_f32_e64 s3, v42, v59
    dd 0xd4120002, 0x0202772d    ; 06e6c: v_cmp_eq_f32_e64 s2, v45, v59
    dd 0x7c24772c    ; 06e74: v_cmp_eq_f32_e32 vcc_lo, v44, v59
    dd 0xd5010038, 0x00311680    ; 06e78: v_cndmask_b32_e64 v56, 0, 11, s12
    dd 0xbe8f080d    ; 06e80: s_ctz_i32_b32 s15, s13
    dd 0xbf07800d    ; 06e84: s_cmp_lg_u32 s13, 0
    dd 0x982c800f    ; 06e88: s_cselect_b32 s44, s15, 0
    dd 0xbf8704a1    ; 06e8c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xd5010038, 0x002d1538    ; 06e90: v_cndmask_b32_e64 v56, v56, 10, s11
    dd 0x810ec10d    ; 06e98: s_add_co_i32 s14, s13, -1
    dd 0x8b0e0e0d    ; 06e9c: s_and_b32 s14, s13, s14
    dd 0xbf870091    ; 06ea0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010038, 0x00291338    ; 06ea4: v_cndmask_b32_e64 v56, v56, 9, s10
    dd 0xd5010038, 0x00251138    ; 06eac: v_cndmask_b32_e64 v56, v56, 8, s9
    dd 0xbf870091    ; 06eb4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010038, 0x00210f38    ; 06eb8: v_cndmask_b32_e64 v56, v56, 7, s8
    dd 0xd5010038, 0x001d0d38    ; 06ec0: v_cndmask_b32_e64 v56, v56, 6, s7
    dd 0xbf870091    ; 06ec8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010038, 0x00190b38    ; 06ecc: v_cndmask_b32_e64 v56, v56, 5, s6
    dd 0xd5010038, 0x00150938    ; 06ed4: v_cndmask_b32_e64 v56, v56, 4, s5
    dd 0xbf870091    ; 06edc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010038, 0x00110738    ; 06ee0: v_cndmask_b32_e64 v56, v56, 3, s4
    dd 0xd5010038, 0x000d0538    ; 06ee8: v_cndmask_b32_e64 v56, v56, 2, s3
    dd 0xbf870091    ; 06ef0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010038, 0x00090338    ; 06ef4: v_cndmask_b32_e64 v56, v56, 1, s2
    dd 0xd5010038, 0x01a90138    ; 06efc: v_cndmask_b32_e64 v56, v56, 0, vcc_lo
    dd 0xbf870091    ; 06f04: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf452085, 0x00380083, 0x3c40383b    ; 06f08: v_dual_lshlrev_b32 v59, 5, v56 :: v_dual_bitop2_b32 v60, 3, v56 bitop3:0x40
    dd 0x367676ff, 0x7fffff80    ; 06f14: v_and_b32_e32 v59, 0x7fffff80, v59
    dd 0xbf870001    ; 06f1c: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd658003b, 0x04d6773c    ; 06f20: v_or3_b32 v59, v60, v59, v53
    dd 0xbfa2169b    ; 06f28: s_cbranch_scc1 5787
    dd 0xcf289139, 0x003a010e, 0x3a0c1939    ; 06f2c: v_dual_max_num_f32 v57, v57, v58 :: v_dual_cndmask_b32 v58, v14, v25, s12
    dd 0xbf870112    ; 06f38: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd7600029, 0x0200593b    ; 06f3c: v_readlane_b32 s41, v59, s44
    dd 0xd4120017, 0x02027337    ; 06f44: v_cmp_eq_f32_e64 s23, v55, v57
    dd 0xbf870003    ; 06f4c: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd501003a, 0x002e313a    ; 06f50: v_cndmask_b32_e64 v58, v58, v24, s11
    dd 0xd4120016, 0x02027325    ; 06f58: v_cmp_eq_f32_e64 s22, v37, v57
    dd 0xd412000b, 0x02027324    ; 06f60: v_cmp_eq_f32_e64 s11, v36, v57
    dd 0xd412000c, 0x02027323    ; 06f68: v_cmp_eq_f32_e64 s12, v35, v57
    dd 0xd412000d, 0x02027322    ; 06f70: v_cmp_eq_f32_e64 s13, v34, v57
    dd 0xd412000e, 0x02027321    ; 06f78: v_cmp_eq_f32_e64 s14, v33, v57
    dd 0xd412000f, 0x02027320    ; 06f80: v_cmp_eq_f32_e64 s15, v32, v57
    dd 0xd4120010, 0x0202731f    ; 06f88: v_cmp_eq_f32_e64 s16, v31, v57
    dd 0xd4120011, 0x0202731e    ; 06f90: v_cmp_eq_f32_e64 s17, v30, v57
    dd 0xd4120012, 0x0202731b    ; 06f98: v_cmp_eq_f32_e64 s18, v27, v57
    dd 0xd4120013, 0x0202731a    ; 06fa0: v_cmp_eq_f32_e64 s19, v26, v57
    dd 0xd4120014, 0x0202731d    ; 06fa8: v_cmp_eq_f32_e64 s20, v29, v57
    dd 0xd4120015, 0x0202731c    ; 06fb0: v_cmp_eq_f32_e64 s21, v28, v57
    dd 0xd5010039, 0x002a2f3a    ; 06fb8: v_cndmask_b32_e64 v57, v58, v23, s10
    dd 0xd501003a, 0x00591680    ; 06fc0: v_cndmask_b32_e64 v58, 0, 11, s22
    dd 0xbe8a0817    ; 06fc8: s_ctz_i32_b32 s10, s23
    dd 0xbf078017    ; 06fcc: s_cmp_lg_u32 s23, 0
    dd 0xbf870112    ; 06fd0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x00262d39    ; 06fd4: v_cndmask_b32_e64 v57, v57, v22, s9
    dd 0xd501003a, 0x002d153a    ; 06fdc: v_cndmask_b32_e64 v58, v58, 10, s11
    dd 0x9809800a    ; 06fe4: s_cselect_b32 s9, s10, 0
    dd 0x8128c117    ; 06fe8: s_add_co_i32 s40, s23, -1
    dd 0xbf870112    ; 06fec: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x00222b39    ; 06ff0: v_cndmask_b32_e64 v57, v57, v21, s8
    dd 0xd501003a, 0x0031133a    ; 06ff8: v_cndmask_b32_e64 v58, v58, 9, s12
    dd 0x8b082817    ; 07000: s_and_b32 s8, s23, s40
    dd 0xbf870112    ; 07004: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x001e2939    ; 07008: v_cndmask_b32_e64 v57, v57, v20, s7
    dd 0xd501003a, 0x0035113a    ; 07010: v_cndmask_b32_e64 v58, v58, 8, s13
    dd 0xbf870112    ; 07018: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x001a2739    ; 0701c: v_cndmask_b32_e64 v57, v57, v19, s6
    dd 0xd501003a, 0x00390f3a    ; 07024: v_cndmask_b32_e64 v58, v58, 7, s14
    dd 0xbf870112    ; 0702c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x00162539    ; 07030: v_cndmask_b32_e64 v57, v57, v18, s5
    dd 0xd501003a, 0x003d0d3a    ; 07038: v_cndmask_b32_e64 v58, v58, 6, s15
    dd 0xbf870112    ; 07040: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x00122339    ; 07044: v_cndmask_b32_e64 v57, v57, v17, s4
    dd 0xd501003a, 0x00410b3a    ; 0704c: v_cndmask_b32_e64 v58, v58, 5, s16
    dd 0xbf870112    ; 07054: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x000e2139    ; 07058: v_cndmask_b32_e64 v57, v57, v16, s3
    dd 0xd501003a, 0x0045093a    ; 07060: v_cndmask_b32_e64 v58, v58, 4, s17
    dd 0xbf870112    ; 07068: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x000a1f39    ; 0706c: v_cndmask_b32_e64 v57, v57, v15, s2
    dd 0xd501003a, 0x0049073a    ; 07074: v_cndmask_b32_e64 v58, v58, 3, s18
    dd 0xbf870112    ; 0707c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x02721d39    ; 07080: v_cndmask_b32_e32 v57, v57, v14, vcc_lo
    dd 0xd501003a, 0x004d053a    ; 07084: v_cndmask_b32_e64 v58, v58, 2, s19
    dd 0xbf870112    ; 0708c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd760002a, 0x02005939    ; 07090: v_readlane_b32 s42, v57, s44
    dd 0xd5010039, 0x0051033a    ; 07098: v_cndmask_b32_e64 v57, v58, 1, s20
    dd 0xbf870091    ; 070a0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010039, 0x00550139    ; 070a4: v_cndmask_b32_e64 v57, v57, 0, s21
    dd 0xcf452085, 0x00390083, 0x3b40393a    ; 070ac: v_dual_lshlrev_b32 v58, 5, v57 :: v_dual_bitop2_b32 v59, 3, v57 bitop3:0x40
    dd 0xbf870091    ; 070b8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x367474ff, 0x7fffff80    ; 070bc: v_and_b32_e32 v58, 0x7fffff80, v58
    dd 0xd658003a, 0x04d6753b    ; 070c4: v_or3_b32 v58, v59, v58, v53
    dd 0xbfa21659    ; 070cc: s_cbranch_scc1 5721
    dd 0xd501003b, 0x005a1b02    ; 070d0: v_cndmask_b32_e64 v59, v2, v13, s22
    dd 0xbf870112    ; 070d8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd760002b, 0x0200133a    ; 070dc: v_readlane_b32 s43, v58, s9
    dd 0xd501003a, 0x002e193b    ; 070e4: v_cndmask_b32_e64 v58, v59, v12, s11
    dd 0xbf870091    ; 070ec: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003a, 0x0032173a    ; 070f0: v_cndmask_b32_e64 v58, v58, v11, s12
    dd 0xd501003a, 0x0036153a    ; 070f8: v_cndmask_b32_e64 v58, v58, v10, s13
    dd 0xbf870091    ; 07100: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003a, 0x003a133a    ; 07104: v_cndmask_b32_e64 v58, v58, v9, s14
    dd 0xd501003a, 0x003e113a    ; 0710c: v_cndmask_b32_e64 v58, v58, v8, s15
    dd 0xbf870091    ; 07114: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003a, 0x00420f3a    ; 07118: v_cndmask_b32_e64 v58, v58, v7, s16
    dd 0xd501003a, 0x00460d3a    ; 07120: v_cndmask_b32_e64 v58, v58, v6, s17
    dd 0xbf870091    ; 07128: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003a, 0x004a0b3a    ; 0712c: v_cndmask_b32_e64 v58, v58, v5, s18
    dd 0xd501003a, 0x004e093a    ; 07134: v_cndmask_b32_e64 v58, v58, v4, s19
    dd 0xbf870091    ; 0713c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003a, 0x0052073a    ; 07140: v_cndmask_b32_e64 v58, v58, v3, s20
    dd 0xd501003a, 0x0056053a    ; 07148: v_cndmask_b32_e64 v58, v58, v2, s21
    dd 0xbf870001    ; 07150: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd7600028, 0x0200133a    ; 07154: v_readlane_b32 s40, v58, s9
    dd 0xbe8d007e    ; 0715c: s_mov_b32 s13, exec_lo
    dd 0x7d940209    ; 07160: v_cmpx_eq_u32_e32 s9, v1
    dd 0xbfa50047    ; 07164: s_cbranch_execz 71
    dd 0x7c9a7287    ; 07168: v_cmp_ne_u32_e32 vcc_lo, 7, v57
    dd 0xd44d0002, 0x02027286    ; 0716c: v_cmp_ne_u32_e64 s2, 6, v57
    dd 0xd44d0003, 0x02027285    ; 07174: v_cmp_ne_u32_e64 s3, 5, v57
    dd 0xd44d0004, 0x02027284    ; 0717c: v_cmp_ne_u32_e64 s4, 4, v57
    dd 0xd44d0005, 0x02027283    ; 07184: v_cmp_ne_u32_e64 s5, 3, v57
    dd 0xd44d0006, 0x02027282    ; 0718c: v_cmp_ne_u32_e64 s6, 2, v57
    dd 0xd44d0007, 0x02027281    ; 07194: v_cmp_ne_u32_e64 s7, 1, v57
    dd 0xd44d0008, 0x02027280    ; 0719c: v_cmp_ne_u32_e64 s8, 0, v57
    dd 0xd44d0009, 0x0202728b    ; 071a4: v_cmp_ne_u32_e64 s9, 11, v57
    dd 0xd44d000a, 0x0202728a    ; 071ac: v_cmp_ne_u32_e64 s10, 10, v57
    dd 0xd44d000b, 0x02027289    ; 071b4: v_cmp_ne_u32_e64 s11, 9, v57
    dd 0xd44d000c, 0x02027288    ; 071bc: v_cmp_ne_u32_e64 s12, 8, v57
    dd 0x024242ff, 0xff800000    ; 071c4: v_cndmask_b32_e32 v33, 0xff800000, v33, vcc_lo
    dd 0xd5010020, 0x000a40ff, 0xff800000    ; 071cc: v_cndmask_b32_e64 v32, 0xff800000, v32, s2
    dd 0xd501001f, 0x000e3eff, 0xff800000    ; 071d8: v_cndmask_b32_e64 v31, 0xff800000, v31, s3
    dd 0xd501001e, 0x00123cff, 0xff800000    ; 071e4: v_cndmask_b32_e64 v30, 0xff800000, v30, s4
    dd 0xd501001b, 0x001636ff, 0xff800000    ; 071f0: v_cndmask_b32_e64 v27, 0xff800000, v27, s5
    dd 0xd501001a, 0x001a34ff, 0xff800000    ; 071fc: v_cndmask_b32_e64 v26, 0xff800000, v26, s6
    dd 0xd501001d, 0x001e3aff, 0xff800000    ; 07208: v_cndmask_b32_e64 v29, 0xff800000, v29, s7
    dd 0xd501001c, 0x002238ff, 0xff800000    ; 07214: v_cndmask_b32_e64 v28, 0xff800000, v28, s8
    dd 0xd5010025, 0x00264aff, 0xff800000    ; 07220: v_cndmask_b32_e64 v37, 0xff800000, v37, s9
    dd 0xd5010024, 0x002a48ff, 0xff800000    ; 0722c: v_cndmask_b32_e64 v36, 0xff800000, v36, s10
    dd 0xd5010023, 0x002e46ff, 0xff800000    ; 07238: v_cndmask_b32_e64 v35, 0xff800000, v35, s11
    dd 0xd5010022, 0x003244ff, 0xff800000    ; 07244: v_cndmask_b32_e64 v34, 0xff800000, v34, s12
    dd 0xd62a0037, 0x046a3b1c    ; 07250: v_max3_num_f32 v55, v28, v29, v26
    dd 0xd62a0039, 0x04823f1e    ; 07258: v_max3_num_f32 v57, v30, v31, v32
    dd 0xbf870113    ; 07260: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd62a003a, 0x04924722    ; 07264: v_max3_num_f32 v58, v34, v35, v36
    dd 0xd62a0037, 0x04e63737    ; 0726c: v_max3_num_f32 v55, v55, v27, v57
    dd 0xbf870091    ; 07274: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd62a0037, 0x04ea4337    ; 07278: v_max3_num_f32 v55, v55, v33, v58
    dd 0x2c6e4b37    ; 07280: v_max_num_f32_e32 v55, v55, v37
    dd 0x8c7e0d7e    ; 07284: s_or_b32 exec_lo, exec_lo, s13
    dd 0xbf870001    ; 07288: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7e7202fa, 0xff016137    ; 0728c: v_mov_b32_dpp v57, v55 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0x7c94022c    ; 07294: v_cmp_eq_u32_e32 vcc_lo, s44, v1
    dd 0xd44d0002, 0x02027080    ; 07298: v_cmp_ne_u32_e64 s2, 0, v56
    dd 0xd44d0003, 0x02027081    ; 072a0: v_cmp_ne_u32_e64 s3, 1, v56
    dd 0xd44d0004, 0x02027082    ; 072a8: v_cmp_ne_u32_e64 s4, 2, v56
    dd 0xd44d0005, 0x02027083    ; 072b0: v_cmp_ne_u32_e64 s5, 3, v56
    dd 0xd44d0006, 0x02027084    ; 072b8: v_cmp_ne_u32_e64 s6, 4, v56
    dd 0xd44d0007, 0x02027085    ; 072c0: v_cmp_ne_u32_e64 s7, 5, v56
    dd 0xd44d0008, 0x02027086    ; 072c8: v_cmp_ne_u32_e64 s8, 6, v56
    dd 0xd44d0009, 0x02027087    ; 072d0: v_cmp_ne_u32_e64 s9, 7, v56
    dd 0xd44d000a, 0x02027088    ; 072d8: v_cmp_ne_u32_e64 s10, 8, v56
    dd 0xd44d000b, 0x02027089    ; 072e0: v_cmp_ne_u32_e64 s11, 9, v56
    dd 0xd44d000c, 0x0202708a    ; 072e8: v_cmp_ne_u32_e64 s12, 10, v56
    dd 0xd44d000d, 0x0202708b    ; 072f0: v_cmp_ne_u32_e64 s13, 11, v56
    dd 0xd5010038, 0x000a58ff, 0xff800000    ; 072f8: v_cndmask_b32_e64 v56, 0xff800000, v44, s2
    dd 0xd501003a, 0x000e5aff, 0xff800000    ; 07304: v_cndmask_b32_e64 v58, 0xff800000, v45, s3
    dd 0xd501003b, 0x001254ff, 0xff800000    ; 07310: v_cndmask_b32_e64 v59, 0xff800000, v42, s4
    dd 0xd501003c, 0x001656ff, 0xff800000    ; 0731c: v_cndmask_b32_e64 v60, 0xff800000, v43, s5
    dd 0xd501003d, 0x001a60ff, 0xff800000    ; 07328: v_cndmask_b32_e64 v61, 0xff800000, v48, s6
    dd 0xd501003e, 0x001e62ff, 0xff800000    ; 07334: v_cndmask_b32_e64 v62, 0xff800000, v49, s7
    dd 0xd501003f, 0x00225cff, 0xff800000    ; 07340: v_cndmask_b32_e64 v63, 0xff800000, v46, s8
    dd 0xd5010040, 0x00265eff, 0xff800000    ; 0734c: v_cndmask_b32_e64 v64, 0xff800000, v47, s9
    dd 0xd5010041, 0x002a50ff, 0xff800000    ; 07358: v_cndmask_b32_e64 v65, 0xff800000, v40, s10
    dd 0xd5010042, 0x002e52ff, 0xff800000    ; 07364: v_cndmask_b32_e64 v66, 0xff800000, v41, s11
    dd 0xd5010043, 0x00324cff, 0xff800000    ; 07370: v_cndmask_b32_e64 v67, 0xff800000, v38, s12
    dd 0xbe8200ff, 0xff800000    ; 0737c: s_mov_b32 s2, 0xff800000
    dd 0xbf8701b9    ; 07384: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(VALU_DEP_3)
    dd 0xcf24a002, 0x0d270137, 0x45003944    ; 07388: v_dual_cndmask_b32 v68, s2, v39, s13 :: v_dual_max_num_f32 v69, v55, v57
    dd 0xca52812f, 0x2f2e7f2e    ; 07394: v_dual_cndmask_b32 v47, v47, v64 :: v_dual_cndmask_b32 v46, v46, v63
    dd 0xca527d31, 0x31307b30    ; 0739c: v_dual_cndmask_b32 v49, v49, v62 :: v_dual_cndmask_b32 v48, v48, v61
    dd 0x7e7a02fa, 0xff016245    ; 073a4: v_mov_b32_dpp v61, v69 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xca52792b, 0x2b2a772a    ; 073ac: v_dual_cndmask_b32 v43, v43, v60 :: v_dual_cndmask_b32 v42, v42, v59
    dd 0xca52752d, 0x2d2c712c    ; 073b4: v_dual_cndmask_b32 v45, v45, v58 :: v_dual_cndmask_b32 v44, v44, v56
    dd 0xca528927, 0x38388726    ; 073bc: v_dual_cndmask_b32 v56, v39, v68 :: v_dual_cndmask_b32 v57, v38, v67
    dd 0xca528529, 0x293a8328    ; 073c4: v_dual_cndmask_b32 v41, v41, v66 :: v_dual_cndmask_b32 v58, v40, v65
    dd 0xbf870233    ; 073cc: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(VALU_DEP_4)
    dd 0xd62a0026, 0x04aa5b2c    ; 073d0: v_max3_num_f32 v38, v44, v45, v42
    dd 0xd62a0027, 0x04ba6330    ; 073d8: v_max3_num_f32 v39, v48, v49, v46
    dd 0x2c507b45    ; 073e0: v_max_num_f32_e32 v40, v69, v61
    dd 0xd62a003b, 0x04e6533a    ; 073e4: v_max3_num_f32 v59, v58, v41, v57
    dd 0xbf870193    ; 073ec: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd62a0026, 0x049e5726    ; 073f0: v_max3_num_f32 v38, v38, v43, v39
    dd 0x7e4e02fa, 0xff016428    ; 073f8: v_mov_b32_dpp v39, v40 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870092    ; 07400: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd62a0026, 0x04ee5f26    ; 07404: v_max3_num_f32 v38, v38, v47, v59
    dd 0xca944f28, 0x27267126    ; 0740c: v_dual_max_num_f32 v39, v40, v39 :: v_dual_max_num_f32 v38, v38, v56
    dd 0xbf870111    ; 07414: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x7e5002fa, 0xff016827    ; 07418: v_mov_b32_dpp v40, v39 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0x7e7602fa, 0xff016126    ; 07420: v_mov_b32_dpp v59, v38 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf8700c1    ; 07428: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_1)
    dd 0xcf28a127, 0x00280126, 0x3b003b27    ; 0742c: v_dual_max_num_f32 v39, v39, v40 :: v_dual_max_num_f32 v59, v38, v59
    dd 0xbf880f9f    ; 07438: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x28002736    ; 0743c: ds_bpermute_b32 v40, v54, v39
    dd 0x7e7802fa, 0xff01623b    ; 07444: v_mov_b32_dpp v60, v59 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0x2c76793b    ; 0744c: v_max_num_f32_e32 v59, v59, v60
    dd 0xbf870091    ; 07450: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x7e7802fa, 0xff01643b    ; 07454: v_mov_b32_dpp v60, v59 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0x2c76793b    ; 0745c: v_max_num_f32_e32 v59, v59, v60
    dd 0xbf870091    ; 07460: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x7e7802fa, 0xff01683b    ; 07464: v_mov_b32_dpp v60, v59 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0x2c76793b    ; 0746c: v_max_num_f32_e32 v59, v59, v60
    dd 0xbf880f9f    ; 07470: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x3c003b36    ; 07474: ds_bpermute_b32 v60, v54, v59
    dd 0xbfc60000    ; 0747c: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 07480: s_wait_alu depctr_vm_vsrc(0)
    dd 0x2c76793b    ; 07484: v_max_num_f32_e32 v59, v59, v60
    dd 0xbf870001    ; 07488: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd412000d, 0x02027726    ; 0748c: v_cmp_eq_f32_e64 s13, v38, v59
    dd 0xd412000c, 0x02027738    ; 07494: v_cmp_eq_f32_e64 s12, v56, v59
    dd 0xd412000b, 0x02027739    ; 0749c: v_cmp_eq_f32_e64 s11, v57, v59
    dd 0xd412000a, 0x02027729    ; 074a4: v_cmp_eq_f32_e64 s10, v41, v59
    dd 0xd4120009, 0x0202773a    ; 074ac: v_cmp_eq_f32_e64 s9, v58, v59
    dd 0xd4120008, 0x0202772f    ; 074b4: v_cmp_eq_f32_e64 s8, v47, v59
    dd 0xd4120007, 0x0202772e    ; 074bc: v_cmp_eq_f32_e64 s7, v46, v59
    dd 0xd4120006, 0x02027731    ; 074c4: v_cmp_eq_f32_e64 s6, v49, v59
    dd 0xd4120005, 0x02027730    ; 074cc: v_cmp_eq_f32_e64 s5, v48, v59
    dd 0xd4120004, 0x0202772b    ; 074d4: v_cmp_eq_f32_e64 s4, v43, v59
    dd 0xd4120003, 0x0202772a    ; 074dc: v_cmp_eq_f32_e64 s3, v42, v59
    dd 0xd4120002, 0x0202772d    ; 074e4: v_cmp_eq_f32_e64 s2, v45, v59
    dd 0x7c24772c    ; 074ec: v_cmp_eq_f32_e32 vcc_lo, v44, v59
    dd 0xd5010026, 0x00311680    ; 074f0: v_cndmask_b32_e64 v38, 0, 11, s12
    dd 0xbe8f080d    ; 074f8: s_ctz_i32_b32 s15, s13
    dd 0xbf07800d    ; 074fc: s_cmp_lg_u32 s13, 0
    dd 0x9830800f    ; 07500: s_cselect_b32 s48, s15, 0
    dd 0xbf8704a1    ; 07504: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xd5010026, 0x002d1526    ; 07508: v_cndmask_b32_e64 v38, v38, 10, s11
    dd 0x810ec10d    ; 07510: s_add_co_i32 s14, s13, -1
    dd 0x8b0e0e0d    ; 07514: s_and_b32 s14, s13, s14
    dd 0xbf870091    ; 07518: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010026, 0x00291326    ; 0751c: v_cndmask_b32_e64 v38, v38, 9, s10
    dd 0xd5010026, 0x00251126    ; 07524: v_cndmask_b32_e64 v38, v38, 8, s9
    dd 0xbf870091    ; 0752c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010026, 0x00210f26    ; 07530: v_cndmask_b32_e64 v38, v38, 7, s8
    dd 0xd5010026, 0x001d0d26    ; 07538: v_cndmask_b32_e64 v38, v38, 6, s7
    dd 0xbf870091    ; 07540: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010026, 0x00190b26    ; 07544: v_cndmask_b32_e64 v38, v38, 5, s6
    dd 0xd5010026, 0x00150926    ; 0754c: v_cndmask_b32_e64 v38, v38, 4, s5
    dd 0xbf870091    ; 07554: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010026, 0x00110726    ; 07558: v_cndmask_b32_e64 v38, v38, 3, s4
    dd 0xd5010026, 0x000d0526    ; 07560: v_cndmask_b32_e64 v38, v38, 2, s3
    dd 0xbf870091    ; 07568: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010026, 0x00090326    ; 0756c: v_cndmask_b32_e64 v38, v38, 1, s2
    dd 0xd5010026, 0x01a90126    ; 07574: v_cndmask_b32_e64 v38, v38, 0, vcc_lo
    dd 0xbf870091    ; 0757c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf452085, 0x00260083, 0x3c40263b    ; 07580: v_dual_lshlrev_b32 v59, 5, v38 :: v_dual_bitop2_b32 v60, 3, v38 bitop3:0x40
    dd 0x367676ff, 0x7fffff80    ; 0758c: v_and_b32_e32 v59, 0x7fffff80, v59
    dd 0xbf870001    ; 07594: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd658003b, 0x04d6773c    ; 07598: v_or3_b32 v59, v60, v59, v53
    dd 0xbfa21549    ; 075a0: s_cbranch_scc1 5449
    dd 0xcf289127, 0x0028010e, 0x280c1927    ; 075a4: v_dual_max_num_f32 v39, v39, v40 :: v_dual_cndmask_b32 v40, v14, v25, s12
    dd 0xbf870112    ; 075b0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd760002d, 0x0200613b    ; 075b4: v_readlane_b32 s45, v59, s48
    dd 0xd4120017, 0x02024f37    ; 075bc: v_cmp_eq_f32_e64 s23, v55, v39
    dd 0xbf870003    ; 075c4: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd5010028, 0x002e3128    ; 075c8: v_cndmask_b32_e64 v40, v40, v24, s11
    dd 0xd4120016, 0x02024f25    ; 075d0: v_cmp_eq_f32_e64 s22, v37, v39
    dd 0xd412000b, 0x02024f24    ; 075d8: v_cmp_eq_f32_e64 s11, v36, v39
    dd 0xd412000c, 0x02024f23    ; 075e0: v_cmp_eq_f32_e64 s12, v35, v39
    dd 0xd412000d, 0x02024f22    ; 075e8: v_cmp_eq_f32_e64 s13, v34, v39
    dd 0xd412000e, 0x02024f21    ; 075f0: v_cmp_eq_f32_e64 s14, v33, v39
    dd 0xd412000f, 0x02024f20    ; 075f8: v_cmp_eq_f32_e64 s15, v32, v39
    dd 0xd4120010, 0x02024f1f    ; 07600: v_cmp_eq_f32_e64 s16, v31, v39
    dd 0xd4120011, 0x02024f1e    ; 07608: v_cmp_eq_f32_e64 s17, v30, v39
    dd 0xd4120012, 0x02024f1b    ; 07610: v_cmp_eq_f32_e64 s18, v27, v39
    dd 0xd4120013, 0x02024f1a    ; 07618: v_cmp_eq_f32_e64 s19, v26, v39
    dd 0xd4120014, 0x02024f1d    ; 07620: v_cmp_eq_f32_e64 s20, v29, v39
    dd 0xd4120015, 0x02024f1c    ; 07628: v_cmp_eq_f32_e64 s21, v28, v39
    dd 0xd5010027, 0x002a2f28    ; 07630: v_cndmask_b32_e64 v39, v40, v23, s10
    dd 0xd5010028, 0x00591680    ; 07638: v_cndmask_b32_e64 v40, 0, 11, s22
    dd 0xbe8a0817    ; 07640: s_ctz_i32_b32 s10, s23
    dd 0xbf078017    ; 07644: s_cmp_lg_u32 s23, 0
    dd 0xbf870112    ; 07648: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010027, 0x00262d27    ; 0764c: v_cndmask_b32_e64 v39, v39, v22, s9
    dd 0xd5010028, 0x002d1528    ; 07654: v_cndmask_b32_e64 v40, v40, 10, s11
    dd 0x9809800a    ; 0765c: s_cselect_b32 s9, s10, 0
    dd 0x812cc117    ; 07660: s_add_co_i32 s44, s23, -1
    dd 0xbf870112    ; 07664: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010027, 0x00222b27    ; 07668: v_cndmask_b32_e64 v39, v39, v21, s8
    dd 0xd5010028, 0x00311328    ; 07670: v_cndmask_b32_e64 v40, v40, 9, s12
    dd 0x8b082c17    ; 07678: s_and_b32 s8, s23, s44
    dd 0xbf870112    ; 0767c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010027, 0x001e2927    ; 07680: v_cndmask_b32_e64 v39, v39, v20, s7
    dd 0xd5010028, 0x00351128    ; 07688: v_cndmask_b32_e64 v40, v40, 8, s13
    dd 0xbf870112    ; 07690: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010027, 0x001a2727    ; 07694: v_cndmask_b32_e64 v39, v39, v19, s6
    dd 0xd5010028, 0x00390f28    ; 0769c: v_cndmask_b32_e64 v40, v40, 7, s14
    dd 0xbf870112    ; 076a4: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010027, 0x00162527    ; 076a8: v_cndmask_b32_e64 v39, v39, v18, s5
    dd 0xd5010028, 0x003d0d28    ; 076b0: v_cndmask_b32_e64 v40, v40, 6, s15
    dd 0xbf870112    ; 076b8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010027, 0x00122327    ; 076bc: v_cndmask_b32_e64 v39, v39, v17, s4
    dd 0xd5010028, 0x00410b28    ; 076c4: v_cndmask_b32_e64 v40, v40, 5, s16
    dd 0xbf870112    ; 076cc: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010027, 0x000e2127    ; 076d0: v_cndmask_b32_e64 v39, v39, v16, s3
    dd 0xd5010028, 0x00450928    ; 076d8: v_cndmask_b32_e64 v40, v40, 4, s17
    dd 0xbf870112    ; 076e0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010027, 0x000a1f27    ; 076e4: v_cndmask_b32_e64 v39, v39, v15, s2
    dd 0xd5010028, 0x00490728    ; 076ec: v_cndmask_b32_e64 v40, v40, 3, s18
    dd 0xbf870112    ; 076f4: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x024e1d27    ; 076f8: v_cndmask_b32_e32 v39, v39, v14, vcc_lo
    dd 0xd5010028, 0x004d0528    ; 076fc: v_cndmask_b32_e64 v40, v40, 2, s19
    dd 0xbf870112    ; 07704: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd760002e, 0x02006127    ; 07708: v_readlane_b32 s46, v39, s48
    dd 0xd5010027, 0x00510328    ; 07710: v_cndmask_b32_e64 v39, v40, 1, s20
    dd 0xbf870091    ; 07718: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010027, 0x00550127    ; 0771c: v_cndmask_b32_e64 v39, v39, 0, s21
    dd 0xcf452085, 0x00270083, 0x3b402728    ; 07724: v_dual_lshlrev_b32 v40, 5, v39 :: v_dual_bitop2_b32 v59, 3, v39 bitop3:0x40
    dd 0xbf870091    ; 07730: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x365050ff, 0x7fffff80    ; 07734: v_and_b32_e32 v40, 0x7fffff80, v40
    dd 0xd6580028, 0x04d6513b    ; 0773c: v_or3_b32 v40, v59, v40, v53
    dd 0xbfa21507    ; 07744: s_cbranch_scc1 5383
    dd 0xd501003b, 0x005a1b02    ; 07748: v_cndmask_b32_e64 v59, v2, v13, s22
    dd 0xbf870112    ; 07750: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd760002f, 0x02001328    ; 07754: v_readlane_b32 s47, v40, s9
    dd 0xd5010028, 0x002e193b    ; 0775c: v_cndmask_b32_e64 v40, v59, v12, s11
    dd 0xbf870091    ; 07764: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010028, 0x00321728    ; 07768: v_cndmask_b32_e64 v40, v40, v11, s12
    dd 0xd5010028, 0x00361528    ; 07770: v_cndmask_b32_e64 v40, v40, v10, s13
    dd 0xbf870091    ; 07778: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010028, 0x003a1328    ; 0777c: v_cndmask_b32_e64 v40, v40, v9, s14
    dd 0xd5010028, 0x003e1128    ; 07784: v_cndmask_b32_e64 v40, v40, v8, s15
    dd 0xbf870091    ; 0778c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010028, 0x00420f28    ; 07790: v_cndmask_b32_e64 v40, v40, v7, s16
    dd 0xd5010028, 0x00460d28    ; 07798: v_cndmask_b32_e64 v40, v40, v6, s17
    dd 0xbf870091    ; 077a0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010028, 0x004a0b28    ; 077a4: v_cndmask_b32_e64 v40, v40, v5, s18
    dd 0xd5010028, 0x004e0928    ; 077ac: v_cndmask_b32_e64 v40, v40, v4, s19
    dd 0xbf870091    ; 077b4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010028, 0x00520728    ; 077b8: v_cndmask_b32_e64 v40, v40, v3, s20
    dd 0xd5010028, 0x00560528    ; 077c0: v_cndmask_b32_e64 v40, v40, v2, s21
    dd 0xbf870001    ; 077c8: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd760002c, 0x02001328    ; 077cc: v_readlane_b32 s44, v40, s9
    dd 0xbe8d007e    ; 077d4: s_mov_b32 s13, exec_lo
    dd 0x7d940209    ; 077d8: v_cmpx_eq_u32_e32 s9, v1
    dd 0xbfa50047    ; 077dc: s_cbranch_execz 71
    dd 0x7c9a4e87    ; 077e0: v_cmp_ne_u32_e32 vcc_lo, 7, v39
    dd 0xd44d0002, 0x02024e86    ; 077e4: v_cmp_ne_u32_e64 s2, 6, v39
    dd 0xd44d0003, 0x02024e85    ; 077ec: v_cmp_ne_u32_e64 s3, 5, v39
    dd 0xd44d0004, 0x02024e84    ; 077f4: v_cmp_ne_u32_e64 s4, 4, v39
    dd 0xd44d0005, 0x02024e83    ; 077fc: v_cmp_ne_u32_e64 s5, 3, v39
    dd 0xd44d0006, 0x02024e82    ; 07804: v_cmp_ne_u32_e64 s6, 2, v39
    dd 0xd44d0007, 0x02024e81    ; 0780c: v_cmp_ne_u32_e64 s7, 1, v39
    dd 0xd44d0008, 0x02024e80    ; 07814: v_cmp_ne_u32_e64 s8, 0, v39
    dd 0xd44d0009, 0x02024e8b    ; 0781c: v_cmp_ne_u32_e64 s9, 11, v39
    dd 0xd44d000a, 0x02024e8a    ; 07824: v_cmp_ne_u32_e64 s10, 10, v39
    dd 0xd44d000b, 0x02024e89    ; 0782c: v_cmp_ne_u32_e64 s11, 9, v39
    dd 0xd44d000c, 0x02024e88    ; 07834: v_cmp_ne_u32_e64 s12, 8, v39
    dd 0x024242ff, 0xff800000    ; 0783c: v_cndmask_b32_e32 v33, 0xff800000, v33, vcc_lo
    dd 0xd5010020, 0x000a40ff, 0xff800000    ; 07844: v_cndmask_b32_e64 v32, 0xff800000, v32, s2
    dd 0xd501001f, 0x000e3eff, 0xff800000    ; 07850: v_cndmask_b32_e64 v31, 0xff800000, v31, s3
    dd 0xd501001e, 0x00123cff, 0xff800000    ; 0785c: v_cndmask_b32_e64 v30, 0xff800000, v30, s4
    dd 0xd501001b, 0x001636ff, 0xff800000    ; 07868: v_cndmask_b32_e64 v27, 0xff800000, v27, s5
    dd 0xd501001a, 0x001a34ff, 0xff800000    ; 07874: v_cndmask_b32_e64 v26, 0xff800000, v26, s6
    dd 0xd501001d, 0x001e3aff, 0xff800000    ; 07880: v_cndmask_b32_e64 v29, 0xff800000, v29, s7
    dd 0xd501001c, 0x002238ff, 0xff800000    ; 0788c: v_cndmask_b32_e64 v28, 0xff800000, v28, s8
    dd 0xd5010025, 0x00264aff, 0xff800000    ; 07898: v_cndmask_b32_e64 v37, 0xff800000, v37, s9
    dd 0xd5010024, 0x002a48ff, 0xff800000    ; 078a4: v_cndmask_b32_e64 v36, 0xff800000, v36, s10
    dd 0xd5010023, 0x002e46ff, 0xff800000    ; 078b0: v_cndmask_b32_e64 v35, 0xff800000, v35, s11
    dd 0xd5010022, 0x003244ff, 0xff800000    ; 078bc: v_cndmask_b32_e64 v34, 0xff800000, v34, s12
    dd 0xd62a0027, 0x046a3b1c    ; 078c8: v_max3_num_f32 v39, v28, v29, v26
    dd 0xd62a0028, 0x04823f1e    ; 078d0: v_max3_num_f32 v40, v30, v31, v32
    dd 0xbf870113    ; 078d8: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd62a0037, 0x04924722    ; 078dc: v_max3_num_f32 v55, v34, v35, v36
    dd 0xd62a0027, 0x04a23727    ; 078e4: v_max3_num_f32 v39, v39, v27, v40
    dd 0xbf870091    ; 078ec: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd62a0027, 0x04de4327    ; 078f0: v_max3_num_f32 v39, v39, v33, v55
    dd 0x2c6e4b27    ; 078f8: v_max_num_f32_e32 v55, v39, v37
    dd 0x8c7e0d7e    ; 078fc: s_or_b32 exec_lo, exec_lo, s13
    dd 0xbf870001    ; 07900: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7e4e02fa, 0xff016137    ; 07904: v_mov_b32_dpp v39, v55 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0x7c940230    ; 0790c: v_cmp_eq_u32_e32 vcc_lo, s48, v1
    dd 0xd44d0002, 0x02024c80    ; 07910: v_cmp_ne_u32_e64 s2, 0, v38
    dd 0xd44d0003, 0x02024c81    ; 07918: v_cmp_ne_u32_e64 s3, 1, v38
    dd 0xd44d0004, 0x02024c82    ; 07920: v_cmp_ne_u32_e64 s4, 2, v38
    dd 0xd44d0005, 0x02024c83    ; 07928: v_cmp_ne_u32_e64 s5, 3, v38
    dd 0xd44d0006, 0x02024c84    ; 07930: v_cmp_ne_u32_e64 s6, 4, v38
    dd 0xd44d0007, 0x02024c85    ; 07938: v_cmp_ne_u32_e64 s7, 5, v38
    dd 0xd44d0008, 0x02024c86    ; 07940: v_cmp_ne_u32_e64 s8, 6, v38
    dd 0xd44d0009, 0x02024c87    ; 07948: v_cmp_ne_u32_e64 s9, 7, v38
    dd 0xd44d000a, 0x02024c88    ; 07950: v_cmp_ne_u32_e64 s10, 8, v38
    dd 0xd44d000b, 0x02024c89    ; 07958: v_cmp_ne_u32_e64 s11, 9, v38
    dd 0xd44d000c, 0x02024c8a    ; 07960: v_cmp_ne_u32_e64 s12, 10, v38
    dd 0xd44d000d, 0x02024c8b    ; 07968: v_cmp_ne_u32_e64 s13, 11, v38
    dd 0xd501003b, 0x000a58ff, 0xff800000    ; 07970: v_cndmask_b32_e64 v59, 0xff800000, v44, s2
    dd 0xd501003c, 0x000e5aff, 0xff800000    ; 0797c: v_cndmask_b32_e64 v60, 0xff800000, v45, s3
    dd 0xd501003d, 0x001254ff, 0xff800000    ; 07988: v_cndmask_b32_e64 v61, 0xff800000, v42, s4
    dd 0xd501003e, 0x001656ff, 0xff800000    ; 07994: v_cndmask_b32_e64 v62, 0xff800000, v43, s5
    dd 0xd5010026, 0x001a60ff, 0xff800000    ; 079a0: v_cndmask_b32_e64 v38, 0xff800000, v48, s6
    dd 0xd5010028, 0x001e62ff, 0xff800000    ; 079ac: v_cndmask_b32_e64 v40, 0xff800000, v49, s7
    dd 0xd501003f, 0x00225cff, 0xff800000    ; 079b8: v_cndmask_b32_e64 v63, 0xff800000, v46, s8
    dd 0xd5010040, 0x00265eff, 0xff800000    ; 079c4: v_cndmask_b32_e64 v64, 0xff800000, v47, s9
    dd 0xd5010041, 0x002a74ff, 0xff800000    ; 079d0: v_cndmask_b32_e64 v65, 0xff800000, v58, s10
    dd 0xd5010042, 0x002e52ff, 0xff800000    ; 079dc: v_cndmask_b32_e64 v66, 0xff800000, v41, s11
    dd 0xd5010043, 0x003272ff, 0xff800000    ; 079e8: v_cndmask_b32_e64 v67, 0xff800000, v57, s12
    dd 0xbe8200ff, 0xff800000    ; 079f4: s_mov_b32 s2, 0xff800000
    dd 0xbf8701b9    ; 079fc: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(VALU_DEP_3)
    dd 0xcf24a002, 0x0d380137, 0x45002744    ; 07a00: v_dual_cndmask_b32 v68, s2, v56, s13 :: v_dual_max_num_f32 v69, v55, v39
    dd 0xcf24912f, 0x6a40012e, 0x276a3f2f    ; 07a0c: v_dual_cndmask_b32 v47, v47, v64, vcc_lo :: v_dual_cndmask_b32 v39, v46, v63, vcc_lo
    dd 0xcf249131, 0x6a280130, 0x266a2628    ; 07a18: v_dual_cndmask_b32 v40, v49, v40, vcc_lo :: v_dual_cndmask_b32 v38, v48, v38, vcc_lo
    dd 0x7e7e02fa, 0xff016245    ; 07a24: v_mov_b32_dpp v63, v69 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xca527d2b, 0x312a7b2a    ; 07a2c: v_dual_cndmask_b32 v49, v43, v62 :: v_dual_cndmask_b32 v42, v42, v61
    dd 0xca52792d, 0x2b2c772c    ; 07a34: v_dual_cndmask_b32 v43, v45, v60 :: v_dual_cndmask_b32 v44, v44, v59
    dd 0xca528938, 0x2d2e8739    ; 07a3c: v_dual_cndmask_b32 v45, v56, v68 :: v_dual_cndmask_b32 v46, v57, v67
    dd 0xca528529, 0x2930833a    ; 07a44: v_dual_cndmask_b32 v41, v41, v66 :: v_dual_cndmask_b32 v48, v58, v65
    dd 0xbf870233    ; 07a4c: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(VALU_DEP_4)
    dd 0xd62a0038, 0x04aa572c    ; 07a50: v_max3_num_f32 v56, v44, v43, v42
    dd 0xd62a0039, 0x049e5126    ; 07a58: v_max3_num_f32 v57, v38, v40, v39
    dd 0x2c747f45    ; 07a60: v_max_num_f32_e32 v58, v69, v63
    dd 0xd62a003b, 0x04ba5330    ; 07a64: v_max3_num_f32 v59, v48, v41, v46
    dd 0xbf870193    ; 07a6c: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd62a0038, 0x04e66338    ; 07a70: v_max3_num_f32 v56, v56, v49, v57
    dd 0x7e7202fa, 0xff01643a    ; 07a78: v_mov_b32_dpp v57, v58 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870112    ; 07a80: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd62a0038, 0x04ee5f38    ; 07a84: v_max3_num_f32 v56, v56, v47, v59
    dd 0x2c72733a    ; 07a8c: v_max_num_f32_e32 v57, v58, v57
    dd 0xbf870112    ; 07a90: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x2c705b38    ; 07a94: v_max_num_f32_e32 v56, v56, v45
    dd 0x7e7402fa, 0xff016839    ; 07a98: v_mov_b32_dpp v58, v57 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf870092    ; 07aa0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x7e7602fa, 0xff016138    ; 07aa4: v_mov_b32_dpp v59, v56 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xcf28a139, 0x003a0138, 0x3b003b39    ; 07aac: v_dual_max_num_f32 v57, v57, v58 :: v_dual_max_num_f32 v59, v56, v59
    dd 0xbf880f9f    ; 07ab8: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x3a003936    ; 07abc: ds_bpermute_b32 v58, v54, v57
    dd 0x7e7802fa, 0xff01623b    ; 07ac4: v_mov_b32_dpp v60, v59 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 07acc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2c76793b    ; 07ad0: v_max_num_f32_e32 v59, v59, v60
    dd 0x7e7802fa, 0xff01643b    ; 07ad4: v_mov_b32_dpp v60, v59 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 07adc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2c76793b    ; 07ae0: v_max_num_f32_e32 v59, v59, v60
    dd 0x7e7802fa, 0xff01683b    ; 07ae4: v_mov_b32_dpp v60, v59 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf870001    ; 07aec: s_delay_alu instid0(VALU_DEP_1)
    dd 0x2c76793b    ; 07af0: v_max_num_f32_e32 v59, v59, v60
    dd 0xbf880f9f    ; 07af4: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x3c003b36    ; 07af8: ds_bpermute_b32 v60, v54, v59
    dd 0xbfc60000    ; 07b00: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 07b04: s_wait_alu depctr_vm_vsrc(0)
    dd 0x2c76793b    ; 07b08: v_max_num_f32_e32 v59, v59, v60
    dd 0xbf870001    ; 07b0c: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd412000d, 0x02027738    ; 07b10: v_cmp_eq_f32_e64 s13, v56, v59
    dd 0xd412000c, 0x0202772d    ; 07b18: v_cmp_eq_f32_e64 s12, v45, v59
    dd 0xd412000b, 0x0202772e    ; 07b20: v_cmp_eq_f32_e64 s11, v46, v59
    dd 0xd412000a, 0x02027729    ; 07b28: v_cmp_eq_f32_e64 s10, v41, v59
    dd 0xd4120009, 0x02027730    ; 07b30: v_cmp_eq_f32_e64 s9, v48, v59
    dd 0xd4120008, 0x0202772f    ; 07b38: v_cmp_eq_f32_e64 s8, v47, v59
    dd 0xd4120007, 0x02027727    ; 07b40: v_cmp_eq_f32_e64 s7, v39, v59
    dd 0xd4120006, 0x02027728    ; 07b48: v_cmp_eq_f32_e64 s6, v40, v59
    dd 0xd4120005, 0x02027726    ; 07b50: v_cmp_eq_f32_e64 s5, v38, v59
    dd 0xd4120004, 0x02027731    ; 07b58: v_cmp_eq_f32_e64 s4, v49, v59
    dd 0xd4120003, 0x0202772a    ; 07b60: v_cmp_eq_f32_e64 s3, v42, v59
    dd 0xd4120002, 0x0202772b    ; 07b68: v_cmp_eq_f32_e64 s2, v43, v59
    dd 0x7c24772c    ; 07b70: v_cmp_eq_f32_e32 vcc_lo, v44, v59
    dd 0xd5010038, 0x00311680    ; 07b74: v_cndmask_b32_e64 v56, 0, 11, s12
    dd 0xbe8f080d    ; 07b7c: s_ctz_i32_b32 s15, s13
    dd 0xbf07800d    ; 07b80: s_cmp_lg_u32 s13, 0
    dd 0x9849800f    ; 07b84: s_cselect_b32 s73, s15, 0
    dd 0xbf8704a1    ; 07b88: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xd5010038, 0x002d1538    ; 07b8c: v_cndmask_b32_e64 v56, v56, 10, s11
    dd 0x810ec10d    ; 07b94: s_add_co_i32 s14, s13, -1
    dd 0x8b0e0e0d    ; 07b98: s_and_b32 s14, s13, s14
    dd 0xbf870091    ; 07b9c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010038, 0x00291338    ; 07ba0: v_cndmask_b32_e64 v56, v56, 9, s10
    dd 0xd5010038, 0x00251138    ; 07ba8: v_cndmask_b32_e64 v56, v56, 8, s9
    dd 0xbf870091    ; 07bb0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010038, 0x00210f38    ; 07bb4: v_cndmask_b32_e64 v56, v56, 7, s8
    dd 0xd5010038, 0x001d0d38    ; 07bbc: v_cndmask_b32_e64 v56, v56, 6, s7
    dd 0xbf870091    ; 07bc4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010038, 0x00190b38    ; 07bc8: v_cndmask_b32_e64 v56, v56, 5, s6
    dd 0xd5010038, 0x00150938    ; 07bd0: v_cndmask_b32_e64 v56, v56, 4, s5
    dd 0xbf870091    ; 07bd8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010038, 0x00110738    ; 07bdc: v_cndmask_b32_e64 v56, v56, 3, s4
    dd 0xd5010038, 0x000d0538    ; 07be4: v_cndmask_b32_e64 v56, v56, 2, s3
    dd 0xbf870091    ; 07bec: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010038, 0x00090338    ; 07bf0: v_cndmask_b32_e64 v56, v56, 1, s2
    dd 0xd5010038, 0x01a90138    ; 07bf8: v_cndmask_b32_e64 v56, v56, 0, vcc_lo
    dd 0xbf870091    ; 07c00: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf452085, 0x00380083, 0x3c40383b    ; 07c04: v_dual_lshlrev_b32 v59, 5, v56 :: v_dual_bitop2_b32 v60, 3, v56 bitop3:0x40
    dd 0x367676ff, 0x7fffff80    ; 07c10: v_and_b32_e32 v59, 0x7fffff80, v59
    dd 0xbf870001    ; 07c18: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd658003b, 0x04d6773c    ; 07c1c: v_or3_b32 v59, v60, v59, v53
    dd 0xbfa213f4    ; 07c24: s_cbranch_scc1 5108
    dd 0xcf289139, 0x003a010e, 0x3a0c1939    ; 07c28: v_dual_max_num_f32 v57, v57, v58 :: v_dual_cndmask_b32 v58, v14, v25, s12
    dd 0xbf870112    ; 07c34: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd7600031, 0x0200933b    ; 07c38: v_readlane_b32 s49, v59, s73
    dd 0xd4120017, 0x02027337    ; 07c40: v_cmp_eq_f32_e64 s23, v55, v57
    dd 0xbf870003    ; 07c48: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd501003a, 0x002e313a    ; 07c4c: v_cndmask_b32_e64 v58, v58, v24, s11
    dd 0xd4120016, 0x02027325    ; 07c54: v_cmp_eq_f32_e64 s22, v37, v57
    dd 0xd412000b, 0x02027324    ; 07c5c: v_cmp_eq_f32_e64 s11, v36, v57
    dd 0xd412000c, 0x02027323    ; 07c64: v_cmp_eq_f32_e64 s12, v35, v57
    dd 0xd412000d, 0x02027322    ; 07c6c: v_cmp_eq_f32_e64 s13, v34, v57
    dd 0xd412000e, 0x02027321    ; 07c74: v_cmp_eq_f32_e64 s14, v33, v57
    dd 0xd412000f, 0x02027320    ; 07c7c: v_cmp_eq_f32_e64 s15, v32, v57
    dd 0xd4120010, 0x0202731f    ; 07c84: v_cmp_eq_f32_e64 s16, v31, v57
    dd 0xd4120011, 0x0202731e    ; 07c8c: v_cmp_eq_f32_e64 s17, v30, v57
    dd 0xd4120012, 0x0202731b    ; 07c94: v_cmp_eq_f32_e64 s18, v27, v57
    dd 0xd4120013, 0x0202731a    ; 07c9c: v_cmp_eq_f32_e64 s19, v26, v57
    dd 0xd4120014, 0x0202731d    ; 07ca4: v_cmp_eq_f32_e64 s20, v29, v57
    dd 0xd4120015, 0x0202731c    ; 07cac: v_cmp_eq_f32_e64 s21, v28, v57
    dd 0xd5010039, 0x002a2f3a    ; 07cb4: v_cndmask_b32_e64 v57, v58, v23, s10
    dd 0xd501003a, 0x00591680    ; 07cbc: v_cndmask_b32_e64 v58, 0, 11, s22
    dd 0xbe8a0817    ; 07cc4: s_ctz_i32_b32 s10, s23
    dd 0xbf078017    ; 07cc8: s_cmp_lg_u32 s23, 0
    dd 0xbf870112    ; 07ccc: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x00262d39    ; 07cd0: v_cndmask_b32_e64 v57, v57, v22, s9
    dd 0xd501003a, 0x002d153a    ; 07cd8: v_cndmask_b32_e64 v58, v58, 10, s11
    dd 0x9809800a    ; 07ce0: s_cselect_b32 s9, s10, 0
    dd 0x8130c117    ; 07ce4: s_add_co_i32 s48, s23, -1
    dd 0xbf870112    ; 07ce8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x00222b39    ; 07cec: v_cndmask_b32_e64 v57, v57, v21, s8
    dd 0xd501003a, 0x0031133a    ; 07cf4: v_cndmask_b32_e64 v58, v58, 9, s12
    dd 0x8b083017    ; 07cfc: s_and_b32 s8, s23, s48
    dd 0xbf870112    ; 07d00: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x001e2939    ; 07d04: v_cndmask_b32_e64 v57, v57, v20, s7
    dd 0xd501003a, 0x0035113a    ; 07d0c: v_cndmask_b32_e64 v58, v58, 8, s13
    dd 0xbf870112    ; 07d14: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x001a2739    ; 07d18: v_cndmask_b32_e64 v57, v57, v19, s6
    dd 0xd501003a, 0x00390f3a    ; 07d20: v_cndmask_b32_e64 v58, v58, 7, s14
    dd 0xbf870112    ; 07d28: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x00162539    ; 07d2c: v_cndmask_b32_e64 v57, v57, v18, s5
    dd 0xd501003a, 0x003d0d3a    ; 07d34: v_cndmask_b32_e64 v58, v58, 6, s15
    dd 0xbf870112    ; 07d3c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x00122339    ; 07d40: v_cndmask_b32_e64 v57, v57, v17, s4
    dd 0xd501003a, 0x00410b3a    ; 07d48: v_cndmask_b32_e64 v58, v58, 5, s16
    dd 0xbf870112    ; 07d50: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x000e2139    ; 07d54: v_cndmask_b32_e64 v57, v57, v16, s3
    dd 0xd501003a, 0x0045093a    ; 07d5c: v_cndmask_b32_e64 v58, v58, 4, s17
    dd 0xbf870112    ; 07d64: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x000a1f39    ; 07d68: v_cndmask_b32_e64 v57, v57, v15, s2
    dd 0xd501003a, 0x0049073a    ; 07d70: v_cndmask_b32_e64 v58, v58, 3, s18
    dd 0xbf870112    ; 07d78: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x02721d39    ; 07d7c: v_cndmask_b32_e32 v57, v57, v14, vcc_lo
    dd 0xd501003a, 0x004d053a    ; 07d80: v_cndmask_b32_e64 v58, v58, 2, s19
    dd 0xbf870112    ; 07d88: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd7600043, 0x02009339    ; 07d8c: v_readlane_b32 s67, v57, s73
    dd 0xd5010039, 0x0051033a    ; 07d94: v_cndmask_b32_e64 v57, v58, 1, s20
    dd 0xbf870091    ; 07d9c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010039, 0x00550139    ; 07da0: v_cndmask_b32_e64 v57, v57, 0, s21
    dd 0xcf452085, 0x00390083, 0x3b40393a    ; 07da8: v_dual_lshlrev_b32 v58, 5, v57 :: v_dual_bitop2_b32 v59, 3, v57 bitop3:0x40
    dd 0xbf870091    ; 07db4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x367474ff, 0x7fffff80    ; 07db8: v_and_b32_e32 v58, 0x7fffff80, v58
    dd 0xd658003a, 0x04d6753b    ; 07dc0: v_or3_b32 v58, v59, v58, v53
    dd 0xbfa213b2    ; 07dc8: s_cbranch_scc1 5042
    dd 0xd501003b, 0x005a1b02    ; 07dcc: v_cndmask_b32_e64 v59, v2, v13, s22
    dd 0xbf870112    ; 07dd4: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd7600044, 0x0200133a    ; 07dd8: v_readlane_b32 s68, v58, s9
    dd 0xd501003a, 0x002e193b    ; 07de0: v_cndmask_b32_e64 v58, v59, v12, s11
    dd 0xbf870091    ; 07de8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003a, 0x0032173a    ; 07dec: v_cndmask_b32_e64 v58, v58, v11, s12
    dd 0xd501003a, 0x0036153a    ; 07df4: v_cndmask_b32_e64 v58, v58, v10, s13
    dd 0xbf870091    ; 07dfc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003a, 0x003a133a    ; 07e00: v_cndmask_b32_e64 v58, v58, v9, s14
    dd 0xd501003a, 0x003e113a    ; 07e08: v_cndmask_b32_e64 v58, v58, v8, s15
    dd 0xbf870091    ; 07e10: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003a, 0x00420f3a    ; 07e14: v_cndmask_b32_e64 v58, v58, v7, s16
    dd 0xd501003a, 0x00460d3a    ; 07e1c: v_cndmask_b32_e64 v58, v58, v6, s17
    dd 0xbf870091    ; 07e24: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003a, 0x004a0b3a    ; 07e28: v_cndmask_b32_e64 v58, v58, v5, s18
    dd 0xd501003a, 0x004e093a    ; 07e30: v_cndmask_b32_e64 v58, v58, v4, s19
    dd 0xbf870091    ; 07e38: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003a, 0x0052073a    ; 07e3c: v_cndmask_b32_e64 v58, v58, v3, s20
    dd 0xd501003a, 0x0056053a    ; 07e44: v_cndmask_b32_e64 v58, v58, v2, s21
    dd 0xbf870001    ; 07e4c: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd7600030, 0x0200133a    ; 07e50: v_readlane_b32 s48, v58, s9
    dd 0xbe8d007e    ; 07e58: s_mov_b32 s13, exec_lo
    dd 0x7d940209    ; 07e5c: v_cmpx_eq_u32_e32 s9, v1
    dd 0xbfa50047    ; 07e60: s_cbranch_execz 71
    dd 0x7c9a7287    ; 07e64: v_cmp_ne_u32_e32 vcc_lo, 7, v57
    dd 0xd44d0002, 0x02027283    ; 07e68: v_cmp_ne_u32_e64 s2, 3, v57
    dd 0xd44d0003, 0x02027284    ; 07e70: v_cmp_ne_u32_e64 s3, 4, v57
    dd 0xd44d0004, 0x02027285    ; 07e78: v_cmp_ne_u32_e64 s4, 5, v57
    dd 0xd44d0005, 0x02027286    ; 07e80: v_cmp_ne_u32_e64 s5, 6, v57
    dd 0xd44d0006, 0x02027280    ; 07e88: v_cmp_ne_u32_e64 s6, 0, v57
    dd 0xd44d0007, 0x02027281    ; 07e90: v_cmp_ne_u32_e64 s7, 1, v57
    dd 0xd44d0008, 0x02027282    ; 07e98: v_cmp_ne_u32_e64 s8, 2, v57
    dd 0xd44d0009, 0x0202728b    ; 07ea0: v_cmp_ne_u32_e64 s9, 11, v57
    dd 0xd44d000a, 0x02027288    ; 07ea8: v_cmp_ne_u32_e64 s10, 8, v57
    dd 0xd44d000b, 0x02027289    ; 07eb0: v_cmp_ne_u32_e64 s11, 9, v57
    dd 0xd44d000c, 0x0202728a    ; 07eb8: v_cmp_ne_u32_e64 s12, 10, v57
    dd 0x024242ff, 0xff800000    ; 07ec0: v_cndmask_b32_e32 v33, 0xff800000, v33, vcc_lo
    dd 0xd501001b, 0x000a36ff, 0xff800000    ; 07ec8: v_cndmask_b32_e64 v27, 0xff800000, v27, s2
    dd 0xd501001e, 0x000e3cff, 0xff800000    ; 07ed4: v_cndmask_b32_e64 v30, 0xff800000, v30, s3
    dd 0xd501001f, 0x00123eff, 0xff800000    ; 07ee0: v_cndmask_b32_e64 v31, 0xff800000, v31, s4
    dd 0xd5010020, 0x001640ff, 0xff800000    ; 07eec: v_cndmask_b32_e64 v32, 0xff800000, v32, s5
    dd 0xd501001c, 0x001a38ff, 0xff800000    ; 07ef8: v_cndmask_b32_e64 v28, 0xff800000, v28, s6
    dd 0xd501001d, 0x001e3aff, 0xff800000    ; 07f04: v_cndmask_b32_e64 v29, 0xff800000, v29, s7
    dd 0xd501001a, 0x002234ff, 0xff800000    ; 07f10: v_cndmask_b32_e64 v26, 0xff800000, v26, s8
    dd 0xd5010025, 0x00264aff, 0xff800000    ; 07f1c: v_cndmask_b32_e64 v37, 0xff800000, v37, s9
    dd 0xd5010022, 0x002a44ff, 0xff800000    ; 07f28: v_cndmask_b32_e64 v34, 0xff800000, v34, s10
    dd 0xd5010023, 0x002e46ff, 0xff800000    ; 07f34: v_cndmask_b32_e64 v35, 0xff800000, v35, s11
    dd 0xd5010024, 0x003248ff, 0xff800000    ; 07f40: v_cndmask_b32_e64 v36, 0xff800000, v36, s12
    dd 0xd62a0037, 0x046a3b1c    ; 07f4c: v_max3_num_f32 v55, v28, v29, v26
    dd 0xd62a0039, 0x04823f1e    ; 07f54: v_max3_num_f32 v57, v30, v31, v32
    dd 0xbf870113    ; 07f5c: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd62a003a, 0x04924722    ; 07f60: v_max3_num_f32 v58, v34, v35, v36
    dd 0xd62a0037, 0x04e63737    ; 07f68: v_max3_num_f32 v55, v55, v27, v57
    dd 0xbf870091    ; 07f70: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd62a0037, 0x04ea4337    ; 07f74: v_max3_num_f32 v55, v55, v33, v58
    dd 0x2c6e4b37    ; 07f7c: v_max_num_f32_e32 v55, v55, v37
    dd 0x8c7e0d7e    ; 07f80: s_or_b32 exec_lo, exec_lo, s13
    dd 0xbf870001    ; 07f84: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7e7202fa, 0xff016137    ; 07f88: v_mov_b32_dpp v57, v55 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0x7c940249    ; 07f90: v_cmp_eq_u32_e32 vcc_lo, s73, v1
    dd 0xd44d0002, 0x02027080    ; 07f94: v_cmp_ne_u32_e64 s2, 0, v56
    dd 0xd44d0003, 0x02027081    ; 07f9c: v_cmp_ne_u32_e64 s3, 1, v56
    dd 0xd44d0004, 0x02027082    ; 07fa4: v_cmp_ne_u32_e64 s4, 2, v56
    dd 0xd44d0005, 0x02027084    ; 07fac: v_cmp_ne_u32_e64 s5, 4, v56
    dd 0xd44d0006, 0x02027085    ; 07fb4: v_cmp_ne_u32_e64 s6, 5, v56
    dd 0xd44d0007, 0x02027086    ; 07fbc: v_cmp_ne_u32_e64 s7, 6, v56
    dd 0xd44d0008, 0x02027083    ; 07fc4: v_cmp_ne_u32_e64 s8, 3, v56
    dd 0xd44d0009, 0x02027087    ; 07fcc: v_cmp_ne_u32_e64 s9, 7, v56
    dd 0xd44d000a, 0x02027088    ; 07fd4: v_cmp_ne_u32_e64 s10, 8, v56
    dd 0xd44d000b, 0x02027089    ; 07fdc: v_cmp_ne_u32_e64 s11, 9, v56
    dd 0xd44d000c, 0x0202708a    ; 07fe4: v_cmp_ne_u32_e64 s12, 10, v56
    dd 0xd44d000d, 0x0202708b    ; 07fec: v_cmp_ne_u32_e64 s13, 11, v56
    dd 0xd5010038, 0x000a58ff, 0xff800000    ; 07ff4: v_cndmask_b32_e64 v56, 0xff800000, v44, s2
    dd 0xd501003a, 0x000e56ff, 0xff800000    ; 08000: v_cndmask_b32_e64 v58, 0xff800000, v43, s3
    dd 0xd501003b, 0x001254ff, 0xff800000    ; 0800c: v_cndmask_b32_e64 v59, 0xff800000, v42, s4
    dd 0xd501003c, 0x00164cff, 0xff800000    ; 08018: v_cndmask_b32_e64 v60, 0xff800000, v38, s5
    dd 0xd501003d, 0x001a50ff, 0xff800000    ; 08024: v_cndmask_b32_e64 v61, 0xff800000, v40, s6
    dd 0xd501003e, 0x001e4eff, 0xff800000    ; 08030: v_cndmask_b32_e64 v62, 0xff800000, v39, s7
    dd 0xd501003f, 0x002262ff, 0xff800000    ; 0803c: v_cndmask_b32_e64 v63, 0xff800000, v49, s8
    dd 0xd5010040, 0x00265eff, 0xff800000    ; 08048: v_cndmask_b32_e64 v64, 0xff800000, v47, s9
    dd 0xd5010041, 0x002a60ff, 0xff800000    ; 08054: v_cndmask_b32_e64 v65, 0xff800000, v48, s10
    dd 0xd5010042, 0x002e52ff, 0xff800000    ; 08060: v_cndmask_b32_e64 v66, 0xff800000, v41, s11
    dd 0xd5010043, 0x00325cff, 0xff800000    ; 0806c: v_cndmask_b32_e64 v67, 0xff800000, v46, s12
    dd 0xd5010044, 0x00365aff, 0xff800000    ; 08078: v_cndmask_b32_e64 v68, 0xff800000, v45, s13
    dd 0x2c727337    ; 08084: v_max_num_f32_e32 v57, v55, v57
    dd 0xcf24912f, 0x6a400131, 0x316a3f2f    ; 08088: v_dual_cndmask_b32 v47, v47, v64, vcc_lo :: v_dual_cndmask_b32 v49, v49, v63, vcc_lo
    dd 0xcf249127, 0x6a3e0128, 0x286a3d3e    ; 08094: v_dual_cndmask_b32 v62, v39, v62, vcc_lo :: v_dual_cndmask_b32 v40, v40, v61, vcc_lo
    dd 0xbf870003    ; 080a0: s_delay_alu instid0(VALU_DEP_3)
    dd 0x7e4e02fa, 0xff016239    ; 080a4: v_mov_b32_dpp v39, v57 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0x02787926    ; 080ac: v_cndmask_b32_e32 v60, v38, v60, vcc_lo
    dd 0xca52772a, 0x2a2a752b    ; 080b0: v_dual_cndmask_b32 v42, v42, v59 :: v_dual_cndmask_b32 v43, v43, v58
    dd 0x0258712c    ; 080b8: v_cndmask_b32_e32 v44, v44, v56, vcc_lo
    dd 0xca52892d, 0x2d2e872e    ; 080bc: v_dual_cndmask_b32 v45, v45, v68 :: v_dual_cndmask_b32 v46, v46, v67
    dd 0xca528529, 0x29308330    ; 080c4: v_dual_cndmask_b32 v41, v41, v66 :: v_dual_cndmask_b32 v48, v48, v65
    dd 0xbf870233    ; 080cc: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(VALU_DEP_4)
    dd 0xd62a0026, 0x04aa572c    ; 080d0: v_max3_num_f32 v38, v44, v43, v42
    dd 0xd62a0038, 0x04fa513c    ; 080d8: v_max3_num_f32 v56, v60, v40, v62
    dd 0x2c4e4f39    ; 080e0: v_max_num_f32_e32 v39, v57, v39
    dd 0xd62a0039, 0x04ba5330    ; 080e4: v_max3_num_f32 v57, v48, v41, v46
    dd 0xbf870193    ; 080ec: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd62a0026, 0x04e26326    ; 080f0: v_max3_num_f32 v38, v38, v49, v56
    dd 0x7e7002fa, 0xff016427    ; 080f8: v_mov_b32_dpp v56, v39 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870092    ; 08100: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd62a0026, 0x04e65f26    ; 08104: v_max3_num_f32 v38, v38, v47, v57
    dd 0xca947127, 0x27385b26    ; 0810c: v_dual_max_num_f32 v39, v39, v56 :: v_dual_max_num_f32 v56, v38, v45
    dd 0xbf870111    ; 08114: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x7e4c02fa, 0xff016827    ; 08118: v_mov_b32_dpp v38, v39 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0x7e7202fa, 0xff016138    ; 08120: v_mov_b32_dpp v57, v56 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf8700c1    ; 08128: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_1)
    dd 0xca944d27, 0x26387338    ; 0812c: v_dual_max_num_f32 v38, v39, v38 :: v_dual_max_num_f32 v57, v56, v57
    dd 0xbf880f9f    ; 08134: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x27002636    ; 08138: ds_bpermute_b32 v39, v54, v38
    dd 0x7e7402fa, 0xff016239    ; 08140: v_mov_b32_dpp v58, v57 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0x2c727539    ; 08148: v_max_num_f32_e32 v57, v57, v58
    dd 0xbf870091    ; 0814c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x7e7402fa, 0xff016439    ; 08150: v_mov_b32_dpp v58, v57 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0x2c727539    ; 08158: v_max_num_f32_e32 v57, v57, v58
    dd 0xbf870091    ; 0815c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x7e7402fa, 0xff016839    ; 08160: v_mov_b32_dpp v58, v57 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0x2c727539    ; 08168: v_max_num_f32_e32 v57, v57, v58
    dd 0xbf880f9f    ; 0816c: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x3a003936    ; 08170: ds_bpermute_b32 v58, v54, v57
    dd 0xbfc60000    ; 08178: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 0817c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x2c727539    ; 08180: v_max_num_f32_e32 v57, v57, v58
    dd 0xbf870001    ; 08184: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd4120003, 0x02027338    ; 08188: v_cmp_eq_f32_e64 s3, v56, v57
    dd 0xd4120002, 0x0202732d    ; 08190: v_cmp_eq_f32_e64 s2, v45, v57
    dd 0x7c24732e    ; 08198: v_cmp_eq_f32_e32 vcc_lo, v46, v57
    dd 0xd4120016, 0x02027329    ; 0819c: v_cmp_eq_f32_e64 s22, v41, v57
    dd 0xd4120014, 0x02027330    ; 081a4: v_cmp_eq_f32_e64 s20, v48, v57
    dd 0xd4120013, 0x0202732f    ; 081ac: v_cmp_eq_f32_e64 s19, v47, v57
    dd 0xd4120011, 0x0202733e    ; 081b4: v_cmp_eq_f32_e64 s17, v62, v57
    dd 0xd4120010, 0x02027328    ; 081bc: v_cmp_eq_f32_e64 s16, v40, v57
    dd 0xd412000f, 0x0202733c    ; 081c4: v_cmp_eq_f32_e64 s15, v60, v57
    dd 0xd412000e, 0x02027331    ; 081cc: v_cmp_eq_f32_e64 s14, v49, v57
    dd 0xd412000c, 0x0202732a    ; 081d4: v_cmp_eq_f32_e64 s12, v42, v57
    dd 0xd412000b, 0x0202732b    ; 081dc: v_cmp_eq_f32_e64 s11, v43, v57
    dd 0xd4120007, 0x0202732c    ; 081e4: v_cmp_eq_f32_e64 s7, v44, v57
    dd 0xd5010028, 0x00091680    ; 081ec: v_cndmask_b32_e64 v40, 0, 11, s2
    dd 0xbe850803    ; 081f4: s_ctz_i32_b32 s5, s3
    dd 0xbf078003    ; 081f8: s_cmp_lg_u32 s3, 0
    dd 0x984a8005    ; 081fc: s_cselect_b32 s74, s5, 0
    dd 0xbf8704a1    ; 08200: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xd5010028, 0x01a91528    ; 08204: v_cndmask_b32_e64 v40, v40, 10, vcc_lo
    dd 0x8104c103    ; 0820c: s_add_co_i32 s4, s3, -1
    dd 0x8b040403    ; 08210: s_and_b32 s4, s3, s4
    dd 0xbf870091    ; 08214: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010028, 0x00591328    ; 08218: v_cndmask_b32_e64 v40, v40, 9, s22
    dd 0xd5010028, 0x00511128    ; 08220: v_cndmask_b32_e64 v40, v40, 8, s20
    dd 0xbf870091    ; 08228: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010028, 0x004d0f28    ; 0822c: v_cndmask_b32_e64 v40, v40, 7, s19
    dd 0xd5010028, 0x00450d28    ; 08234: v_cndmask_b32_e64 v40, v40, 6, s17
    dd 0xbf870091    ; 0823c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010028, 0x00410b28    ; 08240: v_cndmask_b32_e64 v40, v40, 5, s16
    dd 0xd5010028, 0x003d0928    ; 08248: v_cndmask_b32_e64 v40, v40, 4, s15
    dd 0xbf870091    ; 08250: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010028, 0x00390728    ; 08254: v_cndmask_b32_e64 v40, v40, 3, s14
    dd 0xd5010028, 0x00310528    ; 0825c: v_cndmask_b32_e64 v40, v40, 2, s12
    dd 0xbf870091    ; 08264: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010028, 0x002d0328    ; 08268: v_cndmask_b32_e64 v40, v40, 1, s11
    dd 0xd5010028, 0x001d0128    ; 08270: v_cndmask_b32_e64 v40, v40, 0, s7
    dd 0xbf870091    ; 08278: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf452085, 0x00280083, 0x28402829    ; 0827c: v_dual_lshlrev_b32 v41, 5, v40 :: v_dual_bitop2_b32 v40, 3, v40 bitop3:0x40
    dd 0x365252ff, 0x7fffff80    ; 08288: v_and_b32_e32 v41, 0x7fffff80, v41
    dd 0xbf870001    ; 08290: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd6580028, 0x04d65328    ; 08294: v_or3_b32 v40, v40, v41, v53
    dd 0xbfa212a2    ; 0829c: s_cbranch_scc1 4770
    dd 0x2c4c4f26    ; 082a0: v_max_num_f32_e32 v38, v38, v39
    dd 0xd5010019, 0x000a330e    ; 082a4: v_cndmask_b32_e64 v25, v14, v25, s2
    dd 0xbf870193    ; 082ac: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd7600049, 0x02009528    ; 082b0: v_readlane_b32 s73, v40, s74
    dd 0xd4120017, 0x02024d37    ; 082b8: v_cmp_eq_f32_e64 s23, v55, v38
    dd 0xbf870003    ; 082c0: s_delay_alu instid0(VALU_DEP_3)
    dd 0x02303119    ; 082c4: v_cndmask_b32_e32 v24, v25, v24, vcc_lo
    dd 0xd4120015, 0x02024d25    ; 082c8: v_cmp_eq_f32_e64 s21, v37, v38
    dd 0xd4120012, 0x02024d24    ; 082d0: v_cmp_eq_f32_e64 s18, v36, v38
    dd 0xd412000d, 0x02024d23    ; 082d8: v_cmp_eq_f32_e64 s13, v35, v38
    dd 0xd412000a, 0x02024d22    ; 082e0: v_cmp_eq_f32_e64 s10, v34, v38
    dd 0xd4120009, 0x02024d21    ; 082e8: v_cmp_eq_f32_e64 s9, v33, v38
    dd 0xd4120008, 0x02024d20    ; 082f0: v_cmp_eq_f32_e64 s8, v32, v38
    dd 0x7c244d1f    ; 082f8: v_cmp_eq_f32_e32 vcc_lo, v31, v38
    dd 0xd4120002, 0x02024d1e    ; 082fc: v_cmp_eq_f32_e64 s2, v30, v38
    dd 0xd4120003, 0x02024d1b    ; 08304: v_cmp_eq_f32_e64 s3, v27, v38
    dd 0xd4120004, 0x02024d1a    ; 0830c: v_cmp_eq_f32_e64 s4, v26, v38
    dd 0xd4120005, 0x02024d1d    ; 08314: v_cmp_eq_f32_e64 s5, v29, v38
    dd 0xd4120006, 0x02024d1c    ; 0831c: v_cmp_eq_f32_e64 s6, v28, v38
    dd 0xd5010017, 0x005a2f18    ; 08324: v_cndmask_b32_e64 v23, v24, v23, s22
    dd 0xd5010018, 0x00551680    ; 0832c: v_cndmask_b32_e64 v24, 0, 11, s21
    dd 0xbe960817    ; 08334: s_ctz_i32_b32 s22, s23
    dd 0xbf078017    ; 08338: s_cmp_lg_u32 s23, 0
    dd 0xbf870112    ; 0833c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010016, 0x00522d17    ; 08340: v_cndmask_b32_e64 v22, v23, v22, s20
    dd 0xd5010017, 0x00491518    ; 08348: v_cndmask_b32_e64 v23, v24, 10, s18
    dd 0x98148016    ; 08350: s_cselect_b32 s20, s22, 0
    dd 0x814bc117    ; 08354: s_add_co_i32 s75, s23, -1
    dd 0xbf870112    ; 08358: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010015, 0x004e2b16    ; 0835c: v_cndmask_b32_e64 v21, v22, v21, s19
    dd 0xd5010016, 0x00351317    ; 08364: v_cndmask_b32_e64 v22, v23, 9, s13
    dd 0x8b134b17    ; 0836c: s_and_b32 s19, s23, s75
    dd 0xbf870112    ; 08370: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010014, 0x00462915    ; 08374: v_cndmask_b32_e64 v20, v21, v20, s17
    dd 0xd5010015, 0x00291116    ; 0837c: v_cndmask_b32_e64 v21, v22, 8, s10
    dd 0xbf870112    ; 08384: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010013, 0x00422714    ; 08388: v_cndmask_b32_e64 v19, v20, v19, s16
    dd 0xd5010014, 0x00250f15    ; 08390: v_cndmask_b32_e64 v20, v21, 7, s9
    dd 0xbf870112    ; 08398: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010012, 0x003e2513    ; 0839c: v_cndmask_b32_e64 v18, v19, v18, s15
    dd 0xd5010013, 0x00210d14    ; 083a4: v_cndmask_b32_e64 v19, v20, 6, s8
    dd 0xbf870112    ; 083ac: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010011, 0x003a2312    ; 083b0: v_cndmask_b32_e64 v17, v18, v17, s14
    dd 0xd5010012, 0x01a90b13    ; 083b8: v_cndmask_b32_e64 v18, v19, 5, vcc_lo
    dd 0xbf870112    ; 083c0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010010, 0x00322111    ; 083c4: v_cndmask_b32_e64 v16, v17, v16, s12
    dd 0xd5010011, 0x00090912    ; 083cc: v_cndmask_b32_e64 v17, v18, 4, s2
    dd 0xbf870112    ; 083d4: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd501000f, 0x002e1f10    ; 083d8: v_cndmask_b32_e64 v15, v16, v15, s11
    dd 0xd5010010, 0x000d0711    ; 083e0: v_cndmask_b32_e64 v16, v17, 3, s3
    dd 0xbf870112    ; 083e8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd501000e, 0x001e1d0f    ; 083ec: v_cndmask_b32_e64 v14, v15, v14, s7
    dd 0xd501000f, 0x00110510    ; 083f4: v_cndmask_b32_e64 v15, v16, 2, s4
    dd 0xbf870112    ; 083fc: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd7600013, 0x0200950e    ; 08400: v_readlane_b32 s19, v14, s74
    dd 0xd501000e, 0x0015030f    ; 08408: v_cndmask_b32_e64 v14, v15, 1, s5
    dd 0xbf870091    ; 08410: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501000e, 0x0019010e    ; 08414: v_cndmask_b32_e64 v14, v14, 0, s6
    dd 0xcf452085, 0x000e0083, 0x0e400e0f    ; 0841c: v_dual_lshlrev_b32 v15, 5, v14 :: v_dual_bitop2_b32 v14, 3, v14 bitop3:0x40
    dd 0xbf870091    ; 08428: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x361e1eff, 0x7fffff80    ; 0842c: v_and_b32_e32 v15, 0x7fffff80, v15
    dd 0xd658000e, 0x04d61f0e    ; 08434: v_or3_b32 v14, v14, v15, v53
    dd 0xbfa21261    ; 0843c: s_cbranch_scc1 4705
    dd 0xd44a000b, 0x02020280    ; 08440: v_cmp_eq_u32_e64 s11, 0, v1
    dd 0xd44a000c, 0x02020281    ; 08448: v_cmp_eq_u32_e64 s12, 1, v1
    dd 0xd44a000e, 0x02020282    ; 08450: v_cmp_eq_u32_e64 s14, 2, v1
    dd 0xd44a000f, 0x02020283    ; 08458: v_cmp_eq_u32_e64 s15, 3, v1
    dd 0xd44a0010, 0x02020284    ; 08460: v_cmp_eq_u32_e64 s16, 4, v1
    dd 0xd44a0011, 0x02020285    ; 08468: v_cmp_eq_u32_e64 s17, 5, v1
    dd 0xd501000d, 0x00561b02    ; 08470: v_cndmask_b32_e64 v13, v2, v13, s21
    dd 0xd7600015, 0x0200290e    ; 08478: v_readlane_b32 s21, v14, s20
    dd 0xd44c0007, 0x02020286    ; 08480: v_cmp_gt_u32_e64 s7, 6, v1
    dd 0xd501000e, 0x002c3a80    ; 08488: v_cndmask_b32_e64 v14, 0, s29, s11
    dd 0xd501000f, 0x002c3880    ; 08490: v_cndmask_b32_e64 v15, 0, s28, s11
    dd 0xd5010010, 0x002c3c80    ; 08498: v_cndmask_b32_e64 v16, 0, s30, s11
    dd 0xd5010011, 0x002c3e80    ; 084a0: v_cndmask_b32_e64 v17, 0, s31, s11
    dd 0xd501000c, 0x004a190d    ; 084a8: v_cndmask_b32_e64 v12, v13, v12, s18
    dd 0xd501000d, 0x00304b0e    ; 084b0: v_cndmask_b32_e64 v13, v14, s37, s12
    dd 0xd501000e, 0x0030490f    ; 084b8: v_cndmask_b32_e64 v14, v15, s36, s12
    dd 0xd501000f, 0x00304d10    ; 084c0: v_cndmask_b32_e64 v15, v16, s38, s12
    dd 0xd5010010, 0x00304f11    ; 084c8: v_cndmask_b32_e64 v16, v17, s39, s12
    dd 0xd501000b, 0x0036170c    ; 084d0: v_cndmask_b32_e64 v11, v12, v11, s13
    dd 0xd501000c, 0x0038550d    ; 084d8: v_cndmask_b32_e64 v12, v13, s42, s14
    dd 0xd501000d, 0x0038510e    ; 084e0: v_cndmask_b32_e64 v13, v14, s40, s14
    dd 0xd501000e, 0x0038530f    ; 084e8: v_cndmask_b32_e64 v14, v15, s41, s14
    dd 0xd501000f, 0x00385710    ; 084f0: v_cndmask_b32_e64 v15, v16, s43, s14
    dd 0xd501000a, 0x002a150b    ; 084f8: v_cndmask_b32_e64 v10, v11, v10, s10
    dd 0xd501000b, 0x003c5d0c    ; 08500: v_cndmask_b32_e64 v11, v12, s46, s15
    dd 0xd501000c, 0x003c590d    ; 08508: v_cndmask_b32_e64 v12, v13, s44, s15
    dd 0xd501000d, 0x003c5b0e    ; 08510: v_cndmask_b32_e64 v13, v14, s45, s15
    dd 0xd501000e, 0x003c5f0f    ; 08518: v_cndmask_b32_e64 v14, v15, s47, s15
    dd 0xd5010009, 0x0026130a    ; 08520: v_cndmask_b32_e64 v9, v10, v9, s9
    dd 0xd501000a, 0x0040870b    ; 08528: v_cndmask_b32_e64 v10, v11, s67, s16
    dd 0xd501000c, 0x0040610c    ; 08530: v_cndmask_b32_e64 v12, v12, s48, s16
    dd 0xd501000d, 0x0040630d    ; 08538: v_cndmask_b32_e64 v13, v13, s49, s16
    dd 0xd501000e, 0x0040890e    ; 08540: v_cndmask_b32_e64 v14, v14, s68, s16
    dd 0xd5010009, 0x00221109    ; 08548: v_cndmask_b32_e64 v9, v9, v8, s8
    dd 0xd501000b, 0x0044270a    ; 08550: v_cndmask_b32_e64 v11, v10, s19, s17
    dd 0xaa888622    ; 08558: s_mul_u64 s[8:9], s[34:35], 6
    dd 0xd501000a, 0x0044930d    ; 0855c: v_cndmask_b32_e64 v10, v13, s73, s17
    dd 0xd5010008, 0x00442b0e    ; 08564: v_cndmask_b32_e64 v8, v14, s21, s17
    dd 0x020e0f09    ; 0856c: v_cndmask_b32_e32 v7, v9, v7, vcc_lo
    dd 0xbf870091    ; 08570: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010006, 0x000a0d07    ; 08574: v_cndmask_b32_e64 v6, v7, v6, s2
    dd 0xd5010005, 0x000e0b06    ; 0857c: v_cndmask_b32_e64 v5, v6, v5, s3
    dd 0xbf870091    ; 08584: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010004, 0x00120905    ; 08588: v_cndmask_b32_e64 v4, v5, v4, s4
    dd 0xd5010003, 0x00160704    ; 08590: v_cndmask_b32_e64 v3, v4, v3, s5
    dd 0xbf870091    ; 08598: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010002, 0x001a0503    ; 0859c: v_cndmask_b32_e64 v2, v3, v2, s6
    dd 0xd7600002, 0x02002902    ; 085a4: v_readlane_b32 s2, v2, s20
    dd 0xbf870001    ; 085ac: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd5010009, 0x0044050c    ; 085b0: v_cndmask_b32_e64 v9, v12, s2, s17
    dd 0xbe832007    ; 085b8: s_and_saveexec_b32 s3, s7
    dd 0xbfa500a4    ; 085bc: s_cbranch_execz 164
    dd 0xd60b0002, 0x04050d33    ; 085c0: v_mad_u32_u24 v2, v51, 6, v1
    dd 0x7e060280    ; 085c8: v_mov_b32_e32 v3, 0
    dd 0xa004801d    ; 085cc: s_add_f32 s4, s29, 0
    dd 0x8b057e46    ; 085d0: s_and_b32 s5, s70, exec_lo
    dd 0xbf870112    ; 085d4: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x30180482    ; 085d8: v_lshlrev_b32_e32 v12, 2, v2
    dd 0x50080408    ; 085dc: v_add_nc_u64_e32 v[4:5], s[8:9], v[2:3]
    dd 0xa0042504    ; 085e0: s_add_f32 s4, s4, s37
    dd 0xbf881f9f    ; 085e4: s_wait_alu depctr_va_vdst(1)
    dd 0xd8347400, 0x00000a0c    ; 085e8: ds_store_b32 v12, v10 offset:29696
    dd 0xa0042a04    ; 085f0: s_add_f32 s4, s4, s42
    dd 0x3e080882    ; 085f4: v_lshlrev_b64_e32 v[4:5], 2, v[4:5]
    dd 0xbf87009a    ; 085f8: s_delay_alu instid0(SALU_CYCLE_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xa0042e04    ; 085fc: s_add_f32 s4, s4, s46
    dd 0x500c0836    ; 08600: v_add_nc_u64_e32 v[6:7], s[54:55], v[4:5]
    dd 0x50080838    ; 08604: v_add_nc_u64_e32 v[4:5], s[56:57], v[4:5]
    dd 0xbf870599    ; 08608: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_3)
    dd 0xa0044304    ; 0860c: s_add_f32 s4, s4, s67
    dd 0xa0041304    ; 08610: s_add_f32 s4, s4, s19
    dd 0xbf87059b    ; 08614: s_delay_alu instid0(SALU_CYCLE_3) | instskip(NEXT) | instid1(SALU_CYCLE_3)
    dd 0xa004ff04, 0x1e3ce508    ; 08618: s_add_f32 s4, s4, 0x1e3ce508
    dd 0xd6fc7c03, 0x042c0804    ; 08620: v_div_scale_f32 v3, null, s4, s4, v11
    dd 0xd6fc6a0d, 0x042c090b    ; 08628: v_div_scale_f32 v13, vcc_lo, v11, s4, v11
    dd 0xbf8702a2    ; 08630: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(TRANS32_DEP_1)
    dd 0x7e1c5503    ; 08634: v_rcp_f32_e32 v14, v3
    dd 0x7e000000    ; 08638: v_nop
    dd 0xd613000f, 0x23ca1d03    ; 0863c: v_fma_f32 v15, -v3, v14, 1.0
    dd 0xbf870091    ; 08644: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x561c1d0f    ; 08648: v_fmac_f32_e32 v14, v15, v14
    dd 0x101e1d0d    ; 0864c: v_mul_f32_e32 v15, v13, v14
    dd 0xbf870091    ; 08650: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6130010, 0x24361f03    ; 08654: v_fma_f32 v16, -v3, v15, v13
    dd 0x561e1d10    ; 0865c: v_fmac_f32_e32 v15, v16, v14
    dd 0xbf870091    ; 08660: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6130003, 0x24361f03    ; 08664: v_fma_f32 v3, -v3, v15, v13
    dd 0xd6370003, 0x043e1d03    ; 0866c: v_div_fmas_f32 v3, v3, v14, v15
    dd 0xbf870091    ; 08674: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6270003, 0x042c0903    ; 08678: v_div_fixup_f32 v3, v3, s4, v11
    dd 0x10060645    ; 08680: v_mul_f32_e32 v3, s69, v3
    dd 0xbfa1005e    ; 08684: s_cbranch_scc0 94
    dd 0xbf880f9f    ; 08688: s_wait_alu depctr_va_vdst(0)
    dd 0xee06807c, 0x05000000, 0x00000006    ; 0868c: global_store_b32 v[6:7], v10, off
    dd 0xee06807c, 0x01800000, 0x00000004    ; 08698: global_store_b32 v[4:5], v3, off
    dd 0xbfc50000    ; 086a4: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 086a8: s_wait_alu depctr_vm_vsrc(0)
    dd 0x380818ff, 0x00011c00    ; 086ac: v_or_b32_e32 v4, 0x11c00, v12
    dd 0x4a0a18ff, 0x00011d80    ; 086b4: v_add_nc_u32_e32 v5, 0x11d80, v12
    dd 0xbf881f9f    ; 086bc: s_wait_alu depctr_va_vdst(1)
    dd 0xd8340000, 0x00000a04    ; 086c0: ds_store_b32 v4, v10
    dd 0xbf880f9f    ; 086c8: s_wait_alu depctr_va_vdst(0)
    dd 0xd8340000, 0x00000305    ; 086cc: ds_store_b32 v5, v3
    dd 0xbfa00052    ; 086d4: s_branch 82
    dd 0xbf870001    ; 086d8: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd6fc7c04, 0x04088844    ; 086dc: v_div_scale_f32 v4, null, s68, s68, v2
    dd 0xbf88ff97    ; 086e4: s_wait_alu depctr_vm_vsrc(5)
    dd 0xd6fc6a06, 0x04088902    ; 086e8: v_div_scale_f32 v6, vcc_lo, v2, s68, v2
    dd 0xd6fc7c07, 0x040c8844    ; 086f0: v_div_scale_f32 v7, null, s68, s68, v3
    dd 0xbf88ff93    ; 086f8: s_wait_alu depctr_vm_vsrc(4)
    dd 0x7e185504    ; 086fc: v_rcp_f32_e32 v12, v4
    dd 0xd6fc000d, 0x040c8903    ; 08700: v_div_scale_f32 v13, s0, v3, s68, v3
    dd 0xd6fc7c0e, 0x04148844    ; 08708: v_div_scale_f32 v14, null, s68, s68, v5
    dd 0xbf88ff8f    ; 08710: s_wait_alu depctr_vm_vsrc(3)
    dd 0xd6fc010f, 0x04148905    ; 08714: v_div_scale_f32 v15, s1, v5, s68, v5
    dd 0xbf88ff8b    ; 0871c: s_wait_alu depctr_vm_vsrc(2)
    dd 0x7e205507    ; 08720: v_rcp_f32_e32 v16, v7
    dd 0x7e22550e    ; 08724: v_rcp_f32_e32 v17, v14
    dd 0xbf88ff87    ; 08728: s_wait_alu depctr_vm_vsrc(1)
    dd 0xd6130012, 0x23ca1904    ; 0872c: v_fma_f32 v18, -v4, v12, 1.0
    dd 0xbf870116    ; 08734: s_delay_alu instid0(TRANS32_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd6130013, 0x23ca2107    ; 08738: v_fma_f32 v19, -v7, v16, 1.0
    dd 0x56181912    ; 08740: v_fmac_f32_e32 v12, v18, v12
    dd 0xbf870195    ; 08744: s_delay_alu instid0(TRANS32_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd6130012, 0x23ca230e    ; 08748: v_fma_f32 v18, -v14, v17, 1.0
    dd 0x56202113    ; 08750: v_fmac_f32_e32 v16, v19, v16
    dd 0xbf870113    ; 08754: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x10261906    ; 08758: v_mul_f32_e32 v19, v6, v12
    dd 0xc8062312, 0x1112210d    ; 0875c: v_dual_fmac_f32 v17, v18, v17 :: v_dual_mul_f32 v18, v13, v16
    dd 0xbf88ff83    ; 08764: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870091    ; 08768: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf4c3104, 0x0613030f, 0x15001114    ; 0876c: v_dual_fma_f32 v20, -v4, v19, v6 :: v_dual_mul_f32 v21, v15, v17
    dd 0xcf4c0107, 0x0d120314, 0x13000c16    ; 08778: v_dual_fma_f32 v22, -v7, v18, v13 :: v_dual_fmac_f32 v19, v20, v12
    dd 0xbf870112    ; 08784: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd6130014, 0x243e2b0e    ; 08788: v_fma_f32 v20, -v14, v21, v15
    dd 0x56242116    ; 08790: v_fmac_f32_e32 v18, v22, v16
    dd 0xbf870193    ; 08794: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd6130004, 0x241a2704    ; 08798: v_fma_f32 v4, -v4, v19, v6
    dd 0x562a2314    ; 087a0: v_fmac_f32_e32 v21, v20, v17
    dd 0xbf870193    ; 087a4: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd6130006, 0x24362507    ; 087a8: v_fma_f32 v6, -v7, v18, v13
    dd 0xd6370004, 0x044e1904    ; 087b0: v_div_fmas_f32 v4, v4, v12, v19
    dd 0xbeea0000    ; 087b8: s_mov_b32 vcc_lo, s0
    dd 0xbf870193    ; 087bc: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd6130007, 0x243e2b0e    ; 087c0: v_fma_f32 v7, -v14, v21, v15
    dd 0xd6370006, 0x044a2106    ; 087c8: v_div_fmas_f32 v6, v6, v16, v18
    dd 0xbf8701a3    ; 087d0: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xd6270002, 0x04088904    ; 087d4: v_div_fixup_f32 v2, v4, s68, v2
    dd 0xbeea0001    ; 087dc: s_mov_b32 vcc_lo, s1
    dd 0xd6370004, 0x04562307    ; 087e0: v_div_fmas_f32 v4, v7, v17, v21
    dd 0xbf870113    ; 087e8: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd6270003, 0x040c8906    ; 087ec: v_div_fixup_f32 v3, v6, s68, v3
    dd 0xd6270005, 0x04148904    ; 087f4: v_div_fixup_f32 v5, v4, s68, v5
    dd 0xbfa0e1ff    ; 087fc: s_branch 57855
    dd 0xbf880f9f    ; 08800: s_wait_alu depctr_va_vdst(0)
    dd 0xee06807c, 0x05080000, 0x00000006    ; 08804: global_store_b32 v[6:7], v10, off scope:SCOPE_DEV
    dd 0xbfc50000    ; 08810: s_wait_xcnt 0x0
    dd 0xee06807c, 0x01880000, 0x00000004    ; 08814: global_store_b32 v[4:5], v3, off scope:SCOPE_DEV
    dd 0xbfc50000    ; 08820: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 08824: s_wait_alu depctr_vm_vsrc(0)
    dd 0x32060483    ; 08828: v_lshrrev_b32_e32 v3, 3, v2
    dd 0xd5180002, 0x02010302    ; 0882c: v_lshlrev_b32_e64 v2, v2, 1
    dd 0xbf870092    ; 08834: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x3606068c    ; 08838: v_and_b32_e32 v3, 12, v3
    dd 0xd6350003, 0x040d190a    ; 0883c: v_mad_u32 v3, v10, 12, v3
    dd 0xbf880f9f    ; 08844: s_wait_alu depctr_va_vdst(0)
    dd 0xd8286200, 0x00000203    ; 08848: ds_or_b32 v3, v2 offset:25088
    dd 0x8c7e037e    ; 08850: s_or_b32 exec_lo, exec_lo, s3
    dd 0x8b040107    ; 08854: s_and_b32 s4, s7, s1
    dd 0xbe810018    ; 08858: s_mov_b32 s1, s24
    dd 0xbe832004    ; 0885c: s_and_saveexec_b32 s3, s4
    dd 0xbfa50052    ; 08860: s_cbranch_execz 82
    dd 0xbf88ff83    ; 08864: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd60b0002, 0x04050d34    ; 08868: v_mad_u32_u24 v2, v52, 6, v1
    dd 0x7e060280    ; 08870: v_mov_b32_e32 v3, 0
    dd 0xa004801c    ; 08874: s_add_f32 s4, s28, 0
    dd 0x8b01467e    ; 08878: s_and_b32 s1, exec_lo, s70
    dd 0xbf870112    ; 0887c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x30140482    ; 08880: v_lshlrev_b32_e32 v10, 2, v2
    dd 0x50080408    ; 08884: v_add_nc_u64_e32 v[4:5], s[8:9], v[2:3]
    dd 0xa0042404    ; 08888: s_add_f32 s4, s4, s36
    dd 0xbf881f9f    ; 0888c: s_wait_alu depctr_va_vdst(1)
    dd 0xd8347400, 0x0000080a    ; 08890: ds_store_b32 v10, v8 offset:29696
    dd 0xa0042804    ; 08898: s_add_f32 s4, s4, s40
    dd 0x3e080882    ; 0889c: v_lshlrev_b64_e32 v[4:5], 2, v[4:5]
    dd 0xbf87009a    ; 088a0: s_delay_alu instid0(SALU_CYCLE_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xa0042c04    ; 088a4: s_add_f32 s4, s4, s44
    dd 0x500c0836    ; 088a8: v_add_nc_u64_e32 v[6:7], s[54:55], v[4:5]
    dd 0x50080838    ; 088ac: v_add_nc_u64_e32 v[4:5], s[56:57], v[4:5]
    dd 0xbf870599    ; 088b0: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_3)
    dd 0xa0043004    ; 088b4: s_add_f32 s4, s4, s48
    dd 0xa0020204    ; 088b8: s_add_f32 s2, s4, s2
    dd 0xbf87059b    ; 088bc: s_delay_alu instid0(SALU_CYCLE_3) | instskip(NEXT) | instid1(SALU_CYCLE_3)
    dd 0xa002ff02, 0x1e3ce508    ; 088c0: s_add_f32 s2, s2, 0x1e3ce508
    dd 0xd6fc7c03, 0x04240402    ; 088c8: v_div_scale_f32 v3, null, s2, s2, v9
    dd 0xd6fc6a0b, 0x04240509    ; 088d0: v_div_scale_f32 v11, vcc_lo, v9, s2, v9
    dd 0xbf8702a2    ; 088d8: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(TRANS32_DEP_1)
    dd 0x7e185503    ; 088dc: v_rcp_f32_e32 v12, v3
    dd 0x7e000000    ; 088e0: v_nop
    dd 0xd613000d, 0x23ca1903    ; 088e4: v_fma_f32 v13, -v3, v12, 1.0
    dd 0xbf870091    ; 088ec: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x5618190d    ; 088f0: v_fmac_f32_e32 v12, v13, v12
    dd 0x101a190b    ; 088f4: v_mul_f32_e32 v13, v11, v12
    dd 0xbf870091    ; 088f8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd613000e, 0x242e1b03    ; 088fc: v_fma_f32 v14, -v3, v13, v11
    dd 0x561a190e    ; 08904: v_fmac_f32_e32 v13, v14, v12
    dd 0xbf870091    ; 08908: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6130003, 0x242e1b03    ; 0890c: v_fma_f32 v3, -v3, v13, v11
    dd 0xd6370003, 0x04361903    ; 08914: v_div_fmas_f32 v3, v3, v12, v13
    dd 0xbf870091    ; 0891c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6270003, 0x04240503    ; 08920: v_div_fixup_f32 v3, v3, s2, v9
    dd 0x10060645    ; 08928: v_mul_f32_e32 v3, s69, v3
    dd 0xbeea0001    ; 0892c: s_mov_b32 vcc_lo, s1
    dd 0xbfa30015    ; 08930: s_cbranch_vccz 21
    dd 0xbf880f9f    ; 08934: s_wait_alu depctr_va_vdst(0)
    dd 0xee06807c, 0x04000000, 0x00000006    ; 08938: global_store_b32 v[6:7], v8, off
    dd 0xee06807c, 0x01800000, 0x00000004    ; 08944: global_store_b32 v[4:5], v3, off
    dd 0xbfc50000    ; 08950: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 08954: s_wait_alu depctr_vm_vsrc(0)
    dd 0x380814ff, 0x00011c00    ; 08958: v_or_b32_e32 v4, 0x11c00, v10
    dd 0x4a0a14ff, 0x00011d80    ; 08960: v_add_nc_u32_e32 v5, 0x11d80, v10
    dd 0x8c017e18    ; 08968: s_or_b32 s1, s24, exec_lo
    dd 0xbf881f9f    ; 0896c: s_wait_alu depctr_va_vdst(1)
    dd 0xd8340000, 0x00000804    ; 08970: ds_store_b32 v4, v8
    dd 0xbf880f9f    ; 08978: s_wait_alu depctr_va_vdst(0)
    dd 0xd8340000, 0x00000305    ; 0897c: ds_store_b32 v5, v3
    dd 0xbfa00009    ; 08984: s_branch 9
    dd 0xbf880f9f    ; 08988: s_wait_alu depctr_va_vdst(0)
    dd 0xee06807c, 0x04080000, 0x00000006    ; 0898c: global_store_b32 v[6:7], v8, off scope:SCOPE_DEV
    dd 0xbfc50000    ; 08998: s_wait_xcnt 0x0
    dd 0xee06807c, 0x01880000, 0x00000004    ; 0899c: global_store_b32 v[4:5], v3, off scope:SCOPE_DEV
    dd 0x8c017e18    ; 089a8: s_or_b32 s1, s24, exec_lo
    dd 0xbfc50000    ; 089ac: s_wait_xcnt 0x0
    dd 0x8c7e037e    ; 089b0: s_or_b32 exec_lo, exec_lo, s3
    dd 0xbf8704a9    ; 089b4: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x91027e18    ; 089b8: s_and_not1_b32 s2, s24, exec_lo
    dd 0x8b017e01    ; 089bc: s_and_b32 s1, s1, exec_lo
    dd 0x8c180102    ; 089c0: s_or_b32 s24, s2, s1
    dd 0x8c7e197e    ; 089c4: s_or_b32 exec_lo, exec_lo, s25
    dd 0xbe812018    ; 089c8: s_and_saveexec_b32 s1, s24
    dd 0xbfa5000c    ; 089cc: s_cbranch_execz 12
    dd 0xbf88ff83    ; 089d0: s_wait_alu depctr_vm_vsrc(0)
    dd 0x32060483    ; 089d4: v_lshrrev_b32_e32 v3, 3, v2
    dd 0xd5180002, 0x02010302    ; 089d8: v_lshlrev_b32_e64 v2, v2, 1
    dd 0xbf870092    ; 089e0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x360606ff, 0x1ffffffc    ; 089e4: v_and_b32_e32 v3, 0x1ffffffc, v3
    dd 0xd6350003, 0x040d1908    ; 089ec: v_mad_u32 v3, v8, 12, v3
    dd 0xbf880f9f    ; 089f4: s_wait_alu depctr_va_vdst(0)
    dd 0xd8286200, 0x00000203    ; 089f8: ds_or_b32 v3, v2 offset:25088
    dd 0x8c7e017e    ; 08a00: s_or_b32 exec_lo, exec_lo, s1
    dd 0xbfc60000    ; 08a04: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 08a08: s_barrier_signal -1
    dd 0x8502823d    ; 08a0c: s_lshr_b32 s2, s61, 2
    dd 0x96043c3d    ; 08a10: s_mul_i32 s4, s61, s60
    dd 0xbf94ffff    ; 08a14: s_barrier_wait 0xffff
    dd 0xbe81007e    ; 08a18: s_mov_b32 s1, exec_lo
    dd 0x7d980002    ; 08a1c: v_cmpx_gt_u32_e32 s2, v0
    dd 0xbfa50047    ; 08a20: s_cbranch_execz 71
    dd 0xbf88ff83    ; 08a24: s_wait_alu depctr_vm_vsrc(0)
    dd 0x161400b0    ; 08a28: v_mul_u32_u24_e32 v10, 48, v0
    dd 0xbe850080    ; 08a2c: s_mov_b32 s5, 0
    dd 0x86439f42    ; 08a30: s_ashr_i32 s67, s66, 31
    dd 0x84868204    ; 08a34: s_lshl_b64 s[6:7], s[4:5], 2
    dd 0xbe830005    ; 08a38: s_mov_b32 s3, s5
    dd 0xa9860632    ; 08a3c: s_add_nc_u64 s[6:7], s[50:51], s[6:7]
    dd 0xbf880f9f    ; 08a40: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc6200, 0x0200000a    ; 08a44: ds_load_b128 v[2:5], v10 offset:25088
    dd 0xdbfc6210, 0x0600000a    ; 08a4c: ds_load_b128 v[6:9], v10 offset:25104
    dd 0xbf88ff83    ; 08a54: s_wait_alu depctr_vm_vsrc(0)
    dd 0xdbfc6220, 0x0a00000a    ; 08a58: ds_load_b128 v[10:13], v10 offset:25120
    dd 0xaa820242    ; 08a60: s_mul_u64 s[2:3], s[66:67], s[2:3]
    dd 0xbf870499    ; 08a64: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x84828202    ; 08a68: s_lshl_b64 s[2:3], s[2:3], 2
    dd 0xa9820206    ; 08a6c: s_add_nc_u64 s[2:3], s[6:7], s[2:3]
    dd 0xbfc60002    ; 08a70: s_wait_dscnt 0x2
    dd 0xd71e0005, 0x02010105    ; 08a74: v_bcnt_u32_b32 v5, v5, 0
    dd 0xbfc60001    ; 08a7c: s_wait_dscnt 0x1
    dd 0xd71e0008, 0x02010108    ; 08a80: v_bcnt_u32_b32 v8, v8, 0
    dd 0xbfc60000    ; 08a88: s_wait_dscnt 0x0
    dd 0xd71e000b, 0x0201010b    ; 08a8c: v_bcnt_u32_b32 v11, v11, 0
    dd 0xd71e0002, 0x02010102    ; 08a94: v_bcnt_u32_b32 v2, v2, 0
    dd 0xd71e000c, 0x0201010c    ; 08a9c: v_bcnt_u32_b32 v12, v12, 0
    dd 0xd71e0009, 0x02010109    ; 08aa4: v_bcnt_u32_b32 v9, v9, 0
    dd 0xd71e0006, 0x02010106    ; 08aac: v_bcnt_u32_b32 v6, v6, 0
    dd 0xd71e0003, 0x02010103    ; 08ab4: v_bcnt_u32_b32 v3, v3, 0
    dd 0xd71e000d, 0x0201010d    ; 08abc: v_bcnt_u32_b32 v13, v13, 0
    dd 0xbf88ff83    ; 08ac4: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd71e000a, 0x0201010a    ; 08ac8: v_bcnt_u32_b32 v10, v10, 0
    dd 0xd71e0007, 0x02010107    ; 08ad0: v_bcnt_u32_b32 v7, v7, 0
    dd 0xd71e0004, 0x02010104    ; 08ad8: v_bcnt_u32_b32 v4, v4, 0
    dd 0xd655000b, 0x0436170c    ; 08ae0: v_add3_u32 v11, v12, v11, v13
    dd 0xbf870214    ; 08ae8: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd6550008, 0x042a1109    ; 08aec: v_add3_u32 v8, v9, v8, v10
    dd 0xd6550005, 0x041e0b06    ; 08af4: v_add3_u32 v5, v6, v5, v7
    dd 0xbf870214    ; 08afc: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd6550003, 0x04120503    ; 08b00: v_add3_u32 v3, v3, v2, v4
    dd 0xd7380002, 0x02021688    ; 08b08: v_lshlrev_b16 v2.l, 8, v11.l
    dd 0xbf870113    ; 08b10: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd7384002, 0x02020a88    ; 08b14: v_lshlrev_b16 v2.h, 8, v5.l op_sel:[0,0,1]
    dd 0xd7634003, 0x02020508    ; 08b1c: v_or_b16 v3.h, v8.l, v2.l op_sel:[0,0,1]
    dd 0xbf870002    ; 08b24: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd7631003, 0x02020503    ; 08b28: v_or_b16 v3.l, v3.l, v2.h op_sel:[0,1,0]
    dd 0xbf880f9f    ; 08b30: s_wait_alu depctr_va_vdst(0)
    dd 0xee068002, 0x01890000, 0x00000000    ; 08b34: global_store_b32 v0, v3, s[2:3] scale_offset scope:SCOPE_DEV
    dd 0xbfc50000    ; 08b40: s_wait_xcnt 0x0
    dd 0x8c7e017e    ; 08b44: s_or_b32 exec_lo, exec_lo, s1
    dd 0x96483e48    ; 08b48: s_mul_i32 s72, s72, s62
    dd 0xbf870009    ; 08b4c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xd4430001, 0x02020048    ; 08b50: v_cmp_le_i32_e64 s1, s72, v0
    dd 0xbe82007e    ; 08b58: s_mov_b32 s2, exec_lo
    dd 0x7d880048    ; 08b5c: v_cmpx_gt_i32_e32 s72, v0
    dd 0xbfa50077    ; 08b60: s_cbranch_execz 119
    dd 0xbf88ff83    ; 08b64: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf448082, 0x00000080, 0x04000002    ; 08b68: v_dual_lshlrev_b32 v2, 2, v0 :: v_dual_mov_b32 v4, 0
    dd 0xbf880f9f    ; 08b74: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d87400, 0x03000002    ; 08b78: ds_load_b32 v3, v2 offset:29696
    dd 0xbe83007e    ; 08b80: s_mov_b32 s3, exec_lo
    dd 0x7d9a6680    ; 08b84: v_cmpx_ne_u32_e32 0, v51
    dd 0xbfa50044    ; 08b88: s_cbranch_execz 68
    dd 0xca100080, 0x04040080    ; 08b8c: v_dual_mov_b32 v4, 0 :: v_dual_mov_b32 v5, 0
    dd 0xbe8600c1    ; 08b94: s_mov_b32 s6, -1
    dd 0xbe85007e    ; 08b98: s_mov_b32 s5, exec_lo
    dd 0x7d9a6681    ; 08b9c: v_cmpx_ne_u32_e32 1, v51
    dd 0xbfa50022    ; 08ba0: s_cbranch_execz 34
    dd 0xbfc60000    ; 08ba4: s_wait_dscnt 0x0
    dd 0xd72c0006, 0x02011903    ; 08ba8: v_mul_lo_u32 v6, v3, 12
    dd 0xcf212080, 0x00000086, 0x05403304    ; 08bb0: v_dual_mov_b32 v4, 0 :: v_dual_bitop2_b32 v5, 6, v51 bitop3:0x40
    dd 0x7e0e0280    ; 08bbc: v_mov_b32_e32 v7, 0
    dd 0xbe860080    ; 08bc0: s_mov_b32 s6, 0
    dd 0xbf870002    ; 08bc4: s_delay_alu instid0(VALU_DEP_2)
    dd 0x7e100305    ; 08bc8: v_mov_b32_e32 v8, v5
    dd 0xbf88ff83    ; 08bcc: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870114    ; 08bd0: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x4a120cff, 0x00006200    ; 08bd4: v_add_nc_u32_e32 v9, 0x6200, v6
    dd 0xcf410088, 0x000600c2, 0x08000806    ; 08bdc: v_dual_add_nc_u32 v6, 8, v6 :: v_dual_add_nc_u32 v8, -2, v8
    dd 0xbf881f9f    ; 08be8: s_wait_alu depctr_va_vdst(1)
    dd 0xd8dc0100, 0x0a000009    ; 08bec: ds_load_2addr_b32 v[10:11], v9 offset1:1
    dd 0x7c941080    ; 08bf4: v_cmp_eq_u32_e32 vcc_lo, 0, v8
    dd 0x8c06066a    ; 08bf8: s_or_b32 s6, vcc_lo, s6
    dd 0xbfc60000    ; 08bfc: s_wait_dscnt 0x0
    dd 0xd71e0007, 0x02020f0b    ; 08c00: v_bcnt_u32_b32 v7, v11, v7
    dd 0xd71e0004, 0x0202090a    ; 08c08: v_bcnt_u32_b32 v4, v10, v4
    dd 0x917e067e    ; 08c10: s_and_not1_b32 exec_lo, exec_lo, s6
    dd 0xbfa6ffed    ; 08c14: s_cbranch_execnz 65517
    dd 0x8c7e067e    ; 08c18: s_or_b32 exec_lo, exec_lo, s6
    dd 0xbf870001    ; 08c1c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4a080f04    ; 08c20: v_add_nc_u32_e32 v4, v4, v7
    dd 0x7c9a0b33    ; 08c24: v_cmp_ne_u32_e32 vcc_lo, v51, v5
    dd 0x92067e6a    ; 08c28: s_or_not1_b32 s6, vcc_lo, exec_lo
    dd 0x8c7e057e    ; 08c2c: s_or_b32 exec_lo, exec_lo, s5
    dd 0xbe852006    ; 08c30: s_and_saveexec_b32 s5, s6
    dd 0xbfa50017    ; 08c34: s_cbranch_execz 23
    dd 0xcf454082, 0x00050133, 0x05000506    ; 08c38: v_dual_lshlrev_b32 v6, 2, v5 :: v_dual_sub_nc_u32 v5, v51, v5
    dd 0xbe860080    ; 08c44: s_mov_b32 s6, 0
    dd 0xbfc60000    ; 08c48: s_wait_dscnt 0x0
    dd 0xbf870001    ; 08c4c: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd6350006, 0x04191903    ; 08c50: v_mad_u32 v6, v3, 12, v6
    dd 0xbf870002    ; 08c58: s_delay_alu instid0(VALU_DEP_2)
    dd 0x4a0a0ac1    ; 08c5c: v_add_nc_u32_e32 v5, -1, v5
    dd 0xbf881f9f    ; 08c60: s_wait_alu depctr_va_vdst(1)
    dd 0xd8d86200, 0x07000006    ; 08c64: ds_load_b32 v7, v6 offset:25088
    dd 0xbf88ff83    ; 08c6c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a0c0c84    ; 08c70: v_add_nc_u32_e32 v6, 4, v6
    dd 0x7c940a80    ; 08c74: v_cmp_eq_u32_e32 vcc_lo, 0, v5
    dd 0x8c06066a    ; 08c78: s_or_b32 s6, vcc_lo, s6
    dd 0xbfc60000    ; 08c7c: s_wait_dscnt 0x0
    dd 0xd71e0004, 0x02020907    ; 08c80: v_bcnt_u32_b32 v4, v7, v4
    dd 0x917e067e    ; 08c88: s_and_not1_b32 exec_lo, exec_lo, s6
    dd 0xbfa6fff2    ; 08c8c: s_cbranch_execnz 65522
    dd 0x8c7e067e    ; 08c90: s_or_b32 exec_lo, exec_lo, s6
    dd 0xbf870009    ; 08c94: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8c7e057e    ; 08c98: s_or_b32 exec_lo, exec_lo, s5
    dd 0xbf8700c9    ; 08c9c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_3) | instid1(VALU_DEP_1)
    dd 0x8c7e037e    ; 08ca0: s_or_b32 exec_lo, exec_lo, s3
    dd 0x300a6682    ; 08ca4: v_lshlrev_b32_e32 v5, 2, v51
    dd 0x8b6a467e    ; 08ca8: s_and_b32 vcc_lo, exec_lo, s70
    dd 0xbfc60000    ; 08cac: s_wait_dscnt 0x0
    dd 0xd6350003, 0x04151903    ; 08cb0: v_mad_u32 v3, v3, 12, v5
    dd 0xbf880f9f    ; 08cb8: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d86200, 0x03000003    ; 08cbc: ds_load_b32 v3, v3 offset:25088
    dd 0xbfc60000    ; 08cc4: s_wait_dscnt 0x0
    dd 0xd6100001, 0x04050103    ; 08cc8: v_bfe_u32 v1, v3, 0, v1
    dd 0xbf870001    ; 08cd0: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd71e0001, 0x02020901    ; 08cd4: v_bcnt_u32_b32 v1, v1, v4
    dd 0xbfa30007    ; 08cdc: s_cbranch_vccz 7
    dd 0xbf88ff87    ; 08ce0: s_wait_alu depctr_vm_vsrc(1)
    dd 0x4a0404ff, 0x00011f00    ; 08ce4: v_add_nc_u32_e32 v2, 0x11f00, v2
    dd 0xbf880f9f    ; 08cec: s_wait_alu depctr_va_vdst(0)
    dd 0xd8340000, 0x00000102    ; 08cf0: ds_store_b32 v2, v1
    dd 0xbfa00011    ; 08cf8: s_branch 17
    dd 0xbe850080    ; 08cfc: s_mov_b32 s5, 0
    dd 0x96063d21    ; 08d00: s_mul_i32 s6, s33, s61
    dd 0x84888204    ; 08d04: s_lshl_b64 s[8:9], s[4:5], 2
    dd 0xbe8a003e    ; 08d08: s_mov_b32 s10, s62
    dd 0xa9880832    ; 08d0c: s_add_nc_u64 s[8:9], s[50:51], s[8:9]
    dd 0xbe870005    ; 08d10: s_mov_b32 s7, s5
    dd 0xbe8b0005    ; 08d14: s_mov_b32 s11, s5
    dd 0x84868206    ; 08d18: s_lshl_b64 s[6:7], s[6:7], 2
    dd 0xaa8a0a22    ; 08d1c: s_mul_u64 s[10:11], s[34:35], s[10:11]
    dd 0xa9860608    ; 08d20: s_add_nc_u64 s[6:7], s[8:9], s[6:7]
    dd 0x8488820a    ; 08d24: s_lshl_b64 s[8:9], s[10:11], 2
    dd 0xbf870009    ; 08d28: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xa9860806    ; 08d2c: s_add_nc_u64 s[6:7], s[6:7], s[8:9]
    dd 0xbf880f9f    ; 08d30: s_wait_alu depctr_va_vdst(0)
    dd 0xee068006, 0x00890000, 0x00000000    ; 08d34: global_store_b32 v0, v1, s[6:7] scale_offset scope:SCOPE_DEV
    dd 0xbfc50000    ; 08d40: s_wait_xcnt 0x0
    dd 0x8c7e027e    ; 08d44: s_or_b32 exec_lo, exec_lo, s2
    dd 0x81028f1a    ; 08d48: s_add_co_i32 s2, s26, 15
    dd 0xbfc10000    ; 08d4c: s_wait_storecnt 0x0
    dd 0xbe804ec1    ; 08d50: s_barrier_signal -1
    dd 0x86039f02    ; 08d54: s_ashr_i32 s3, s2, 31
    dd 0xbf870499    ; 08d58: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x85039c03    ; 08d5c: s_lshr_b32 s3, s3, 28
    dd 0x81020302    ; 08d60: s_add_co_i32 s2, s2, s3
    dd 0xbf870009    ; 08d64: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x86028402    ; 08d68: s_ashr_i32 s2, s2, 4
    dd 0x8b037e46    ; 08d6c: s_and_b32 s3, s70, exec_lo
    dd 0xbf94ffff    ; 08d70: s_barrier_wait 0xffff
    dd 0xbfa10787    ; 08d74: s_cbranch_scc0 1927
    dd 0xbf02901a    ; 08d78: s_cmp_gt_i32 s26, 16
    dd 0x980380c1    ; 08d7c: s_cselect_b32 s3, -1, 0
    dd 0xbf870499    ; 08d80: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8b050300    ; 08d84: s_and_b32 s5, s0, s3
    dd 0xbe832005    ; 08d88: s_and_saveexec_b32 s3, s5
    dd 0xbfa5001f    ; 08d8c: s_cbranch_execz 31
    dd 0xbf88ff83    ; 08d90: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e020280    ; 08d94: v_mov_b32_e32 v1, 0
    dd 0x8705c102    ; 08d98: s_lshl1_add_u32 s5, s2, -1
    dd 0x8106c102    ; 08d9c: s_add_co_i32 s6, s2, -1
    dd 0x7e040205    ; 08da0: v_mov_b32_e32 v2, s5
    dd 0xbf880f9f    ; 08da4: s_wait_alu depctr_va_vdst(0)
    dd 0xee0fc034, 0x01180002, 0x00000001    ; 08da8: global_atomic_inc_u32 v2, v1, v2, s[52:53] th:TH_ATOMIC_RETURN scope:SCOPE_DEV
    dd 0xbfc00000    ; 08db4: s_wait_loadcnt 0x0
    dd 0x7c9a0406    ; 08db8: v_cmp_ne_u32_e32 vcc_lo, s6, v2
    dd 0xbfc50000    ; 08dbc: s_wait_xcnt 0x0
    dd 0x8b7e6a7e    ; 08dc0: s_and_b32 exec_lo, exec_lo, vcc_lo
    dd 0xbfa50011    ; 08dc4: s_cbranch_execz 17
    dd 0xbf88ff83    ; 08dc8: s_wait_alu depctr_vm_vsrc(0)
    dd 0xee050034, 0x00080001, 0x00000001    ; 08dcc: global_load_b32 v1, v1, s[52:53] scope:SCOPE_DEV
    dd 0xbfc00000    ; 08dd8: s_wait_loadcnt 0x0
    dd 0x7c960202    ; 08ddc: v_cmp_le_u32_e32 vcc_lo, s2, v1
    dd 0xbfa4000a    ; 08de0: s_cbranch_vccnz 10
    dd 0xbf88ff83    ; 08de4: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e020280    ; 08de8: v_mov_b32_e32 v1, 0
    dd 0xbf830000    ; 08dec: s_sleep 0
    dd 0xbf880f9f    ; 08df0: s_wait_alu depctr_va_vdst(0)
    dd 0xee050034, 0x00080002, 0x00000001    ; 08df4: global_load_b32 v2, v1, s[52:53] scope:SCOPE_DEV
    dd 0xbfc00000    ; 08e00: s_wait_loadcnt 0x0
    dd 0x7c980402    ; 08e04: v_cmp_gt_u32_e32 vcc_lo, s2, v2
    dd 0xbfa4fff8    ; 08e08: s_cbranch_vccnz 65528
    dd 0x8c7e037e    ; 08e0c: s_or_b32 exec_lo, exec_lo, s3
    dd 0xbfc60000    ; 08e10: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 08e14: s_barrier_signal -1
    dd 0xbf94ffff    ; 08e18: s_barrier_wait 0xffff
    dd 0xbfc10000    ; 08e1c: s_wait_storecnt 0x0
    dd 0xee0ac07c, 0x00040000, 0x00000000    ; 08e20: global_inv scope:SCOPE_SE
    dd 0xbfc00000    ; 08e2c: s_wait_loadcnt 0x0
    dd 0xbf02901a    ; 08e30: s_cmp_gt_i32 s26, 16
    dd 0x980380c1    ; 08e34: s_cselect_b32 s3, -1, 0
    dd 0xbf870499    ; 08e38: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8b030346    ; 08e3c: s_and_b32 s3, s70, s3
    dd 0x8b050300    ; 08e40: s_and_b32 s5, s0, s3
    dd 0xbf870009    ; 08e44: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe832005    ; 08e48: s_and_saveexec_b32 s3, s5
    dd 0xbfa50009    ; 08e4c: s_cbranch_execz 9
    dd 0xbf88ff83    ; 08e50: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e020280    ; 08e54: v_mov_b32_e32 v1, 0
    dd 0x8702c102    ; 08e58: s_lshl1_add_u32 s2, s2, -1
    dd 0xbf870009    ; 08e5c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x7e040202    ; 08e60: v_mov_b32_e32 v2, s2
    dd 0xbf880f9f    ; 08e64: s_wait_alu depctr_va_vdst(0)
    dd 0xee0fc034, 0x01080000, 0x00000001    ; 08e68: global_atomic_inc_u32 v1, v2, s[52:53] scope:SCOPE_DEV
    dd 0xbfc50000    ; 08e74: s_wait_xcnt 0x0
    dd 0x8c7e037e    ; 08e78: s_or_b32 exec_lo, exec_lo, s3
    dd 0x850c843d    ; 08e7c: s_lshr_b32 s12, s61, 4
    dd 0x81028721    ; 08e80: s_add_co_i32 s2, s33, 7
    dd 0xbe850080    ; 08e84: s_mov_b32 s5, 0
    dd 0x960d210c    ; 08e88: s_mul_i32 s13, s12, s33
    dd 0x8b0eff02, 0x000001f8    ; 08e8c: s_and_b32 s14, s2, 0x1f8
    dd 0x84888204    ; 08e94: s_lshl_b64 s[8:9], s[4:5], 2
    dd 0x960e0c0e    ; 08e98: s_mul_i32 s14, s14, s12
    dd 0xa98a0832    ; 08e9c: s_add_nc_u64 s[10:11], s[50:51], s[8:9]
    dd 0xbf08ff0e, 0x00000100    ; 08ea0: s_cmp_gt_u32 s14, 0x100
    dd 0xbfa10222    ; 08ea8: s_cbranch_scc0 546
    dd 0xbf08ff0e, 0x00000200    ; 08eac: s_cmp_gt_u32 s14, 0x200
    dd 0xbfa10221    ; 08eb4: s_cbranch_scc0 545
    dd 0xbe8200c1    ; 08eb8: s_mov_b32 s2, -1
    dd 0xbf08ff0e, 0x00000300    ; 08ebc: s_cmp_gt_u32 s14, 0x300
    dd 0xbfa1009d    ; 08ec4: s_cbranch_scc0 157
    dd 0xbe8f007e    ; 08ec8: s_mov_b32 s15, exec_lo
    dd 0x7d98000e    ; 08ecc: v_cmpx_gt_u32_e32 s14, v0
    dd 0xbfa50098    ; 08ed0: s_cbranch_execz 152
    dd 0xbe82650c    ; 08ed4: s_cvt_f32_u32 s2, s12
    dd 0x81900c80    ; 08ed8: s_sub_co_i32 s16, 0, s12
    dd 0x8403850c    ; 08edc: s_lshl_b32 s3, s12, 5
    dd 0xbf8702d9    ; 08ee0: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_4) | instid1(TRANS32_DEP_1)
    dd 0xd6840002, 0x02010002    ; 08ee4: v_s_rcp_f32 s2, s2
    dd 0x819103ff, 0x00000300    ; 08eec: s_sub_co_i32 s17, 0x300, s3
    dd 0xbf88ff83    ; 08ef4: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf451082, 0x00000085, 0x06000001    ; 08ef8: v_dual_lshlrev_b32 v1, 2, v0 :: v_dual_lshlrev_b32 v6, 5, v0
    dd 0xcf208080, 0x00000100, 0x07000003    ; 08f04: v_dual_mov_b32 v3, 0 :: v_dual_mov_b32 v7, v0
    dd 0xa202ff02, 0x4f7ffffe    ; 08f10: s_mul_f32 s2, s2, 0x4f7ffffe
    dd 0xbf87059b    ; 08f18: s_delay_alu instid0(SALU_CYCLE_3) | instskip(NEXT) | instid1(SALU_CYCLE_3)
    dd 0xbe826702    ; 08f1c: s_cvt_u32_f32 s2, s2
    dd 0x96030210    ; 08f20: s_mul_i32 s3, s16, s2
    dd 0xbf870499    ; 08f24: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x96830302    ; 08f28: s_mul_hi_u32 s3, s2, s3
    dd 0x81040302    ; 08f2c: s_add_co_i32 s4, s2, s3
    dd 0xbf870009    ; 08f30: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xd6fa0004, 0x02000900    ; 08f34: v_mad_nc_u64_u32 v[4:5], v0, s4, 0
    dd 0x84868804    ; 08f3c: s_lshl_b64 s[6:7], s[4:5], 8
    dd 0xbf88ff83    ; 08f40: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf8701c1    ; 08f44: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_3)
    dd 0xd635000c, 0x041e0a10    ; 08f48: v_mad_u32 v12, s16, v5, v7
    dd 0x7e046f05    ; 08f50: v_not_b32_e32 v2, v5
    dd 0x7c980e0d    ; 08f54: v_cmp_gt_u32_e32 vcc_lo, s13, v7
    dd 0x4a140a81    ; 08f58: v_add_nc_u32_e32 v10, 1, v5
    dd 0xd635000d, 0x041e040c    ; 08f5c: v_mad_u32 v13, s12, v2, v7
    dd 0xca600280, 0x02060eff, 0x00000100    ; 08f64: v_dual_cndmask_b32 v2, 0, v1 :: v_dual_add_nc_u32 v7, 0x100, v7
    dd 0x4a0202ff, 0x00000400    ; 08f70: v_add_nc_u32_e32 v1, 0x400, v1
    dd 0xd44b0002, 0x0202180c    ; 08f78: v_cmp_le_u32_e64 s2, s12, v12
    dd 0xbf870213    ; 08f80: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd6520008, 0x00290502    ; 08f84: v_lshl_add_u64 v[8:9], v[2:3], 2, s[10:11]
    dd 0xd44b0003, 0x02020e0e    ; 08f8c: v_cmp_le_u32_e64 s3, s14, v7
    dd 0xbf870003    ; 08f94: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd5010002, 0x000a1505    ; 08f98: v_cndmask_b32_e64 v2, v5, v10, s2
    dd 0x50080806    ; 08fa0: v_add_nc_u64_e32 v[4:5], s[6:7], v[4:5]
    dd 0xbf880f9f    ; 08fa4: s_wait_alu depctr_va_vdst(0)
    dd 0xee05c07c, 0x00000008, 0x00000008    ; 08fa8: global_load_b128 v[8:11], v[8:9], off
    dd 0xd501000c, 0x000a1b0c    ; 08fb4: v_cndmask_b32_e64 v12, v12, v13, s2
    dd 0x8c050503    ; 08fbc: s_or_b32 s5, s3, s5
    dd 0x4a1a0481    ; 08fc0: v_add_nc_u32_e32 v13, 1, v2
    dd 0xbf870092    ; 08fc4: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd44b0002, 0x0202180c    ; 08fc8: v_cmp_le_u32_e64 s2, s12, v12
    dd 0xd5010002, 0x000a1b02    ; 08fd0: v_cndmask_b32_e64 v2, v2, v13, s2
    dd 0xbf870001    ; 08fd8: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd6350002, 0x041a0411    ; 08fdc: v_mad_u32 v2, s17, v2, v6
    dd 0xbe8200ff, 0x00002000    ; 08fe4: s_mov_b32 s2, 0x2000
    dd 0xbfc00000    ; 08fec: s_wait_loadcnt 0x0
    dd 0xbfc50000    ; 08ff0: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 08ff4: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf409002, 0x00060080, 0x086a0806    ; 08ff8: v_dual_add_nc_u32 v6, s2, v6 :: v_dual_cndmask_b32 v8, 0, v8, vcc_lo
    dd 0xca521280, 0x090a1480    ; 09004: v_dual_cndmask_b32 v9, 0, v9 :: v_dual_cndmask_b32 v10, 0, v10
    dd 0xbf870002    ; 0900c: s_delay_alu instid0(VALU_DEP_2)
    dd 0xca6a1680, 0x0b0c1088    ; 09010: v_dual_cndmask_b32 v11, 0, v11 :: v_dual_lshrrev_b32 v12, 8, v8
    dd 0xcf455088, 0x00080090, 0x0f00080d    ; 09018: v_dual_lshlrev_b32 v13, 8, v8 :: v_dual_lshrrev_b32 v15, 16, v8
    dd 0xbe8200ff, 0x000000ff    ; 09024: s_mov_b32 s2, 0xff
    dd 0xbf870483    ; 0902c: s_delay_alu instid0(VALU_DEP_3) | instid1(SALU_CYCLE_1)
    dd 0xcf552088, 0x00090002, 0x0840080e    ; 09030: v_dual_lshrrev_b32 v14, 8, v9 :: v_dual_bitop2_b32 v8, s2, v8 bitop3:0x40
    dd 0xcf455088, 0x00090090, 0x11000910    ; 0903c: v_dual_lshlrev_b32 v16, 8, v9 :: v_dual_lshrrev_b32 v17, 16, v9
    dd 0xbe8200ff, 0x000000ff    ; 09048: s_mov_b32 s2, 0xff
    dd 0xbf8704b9    ; 09050: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf552088, 0x000a0002, 0x09400912    ; 09054: v_dual_lshrrev_b32 v18, 8, v10 :: v_dual_bitop2_b32 v9, s2, v9 bitop3:0x40
    dd 0xcf455088, 0x000a0090, 0x14000a13    ; 09060: v_dual_lshlrev_b32 v19, 8, v10 :: v_dual_lshrrev_b32 v20, 16, v10
    dd 0xbe8200ff, 0x000000ff    ; 0906c: s_mov_b32 s2, 0xff
    dd 0xcf552088, 0x000b0002, 0x15400a16    ; 09074: v_dual_lshrrev_b32 v22, 8, v11 :: v_dual_bitop2_b32 v21, s2, v10 bitop3:0x40
    dd 0xcf455088, 0x000b0090, 0x18000b17    ; 09080: v_dual_lshlrev_b32 v23, 8, v11 :: v_dual_lshrrev_b32 v24, 16, v11
    dd 0x361616ff, 0x000000ff    ; 0908c: v_and_b32_e32 v11, 0xff, v11
    dd 0x363218ff, 0x00ff0000    ; 09094: v_and_b32_e32 v25, 0xff0000, v12
    dd 0xd6570008, 0x0421ff0d, 0x00ff0000    ; 0909c: v_and_or_b32 v8, v13, 0xff0000, v8
    dd 0x361a1cff, 0x00ff0000    ; 090a8: v_and_b32_e32 v13, 0xff0000, v14
    dd 0xd657000a, 0x0425ff10, 0x00ff0000    ; 090b0: v_and_or_b32 v10, v16, 0xff0000, v9
    dd 0x362024ff, 0x00ff0000    ; 090bc: v_and_b32_e32 v16, 0xff0000, v18
    dd 0xd657000c, 0x0455ff13, 0x00ff0000    ; 090c4: v_and_or_b32 v12, v19, 0xff0000, v21
    dd 0x36242cff, 0x00ff0000    ; 090d0: v_and_b32_e32 v18, 0xff0000, v22
    dd 0xd657000e, 0x042dff17, 0x00ff0000    ; 090d8: v_and_or_b32 v14, v23, 0xff0000, v11
    dd 0xd6570009, 0x0465ff0f, 0x000000ff    ; 090e4: v_and_or_b32 v9, v15, 0xff, v25
    dd 0xd657000b, 0x0435ff11, 0x000000ff    ; 090f0: v_and_or_b32 v11, v17, 0xff, v13
    dd 0xd657000d, 0x0441ff14, 0x000000ff    ; 090fc: v_and_or_b32 v13, v20, 0xff, v16
    dd 0xd657000f, 0x0449ff18, 0x000000ff    ; 09108: v_and_or_b32 v15, v24, 0xff, v18
    dd 0xbf882f9f    ; 09114: s_wait_alu depctr_va_vdst(2)
    dd 0xdb7c7400, 0x00000802    ; 09118: ds_store_b128 v2, v[8:11] offset:29696
    dd 0xbf880f9f    ; 09120: s_wait_alu depctr_va_vdst(0)
    dd 0xdb7c7410, 0x00000c02    ; 09124: ds_store_b128 v2, v[12:15] offset:29712
    dd 0x917e057e    ; 0912c: s_and_not1_b32 exec_lo, exec_lo, s5
    dd 0xbfa6ff83    ; 09130: s_cbranch_execnz 65411
    dd 0x8c7e0f7e    ; 09134: s_or_b32 exec_lo, exec_lo, s15
    dd 0xbe820080    ; 09138: s_mov_b32 s2, 0
    dd 0xbe860080    ; 0913c: s_mov_b32 s6, 0
    dd 0x8b027e02    ; 09140: s_and_b32 s2, s2, exec_lo
    dd 0xbfa1017f    ; 09144: s_cbranch_scc0 383
    dd 0xbf88ff83    ; 09148: s_wait_alu depctr_vm_vsrc(0)
    dd 0x380200ff, 0x00000100    ; 0914c: v_or_b32_e32 v1, 0x100, v0
    dd 0x380e00ff, 0x00000200    ; 09154: v_or_b32_e32 v7, 0x200, v0
    dd 0xd44c0002, 0x0202000d    ; 0915c: v_cmp_gt_u32_e64 s2, s13, v0
    dd 0x30040082    ; 09164: v_lshlrev_b32_e32 v2, 2, v0
    dd 0xbe850080    ; 09168: s_mov_b32 s5, 0
    dd 0xd44c0003, 0x0202020e    ; 0916c: v_cmp_gt_u32_e64 s3, s14, v1
    dd 0x7c980e0d    ; 09174: v_cmp_gt_u32_e32 vcc_lo, s13, v7
    dd 0xbf8700b3    ; 09178: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(VALU_DEP_1)
    dd 0xcf449082, 0x00070080, 0x02020203    ; 0917c: v_dual_lshlrev_b32 v3, 2, v7 :: v_dual_cndmask_b32 v2, 0, v2, s2
    dd 0xbe84650c    ; 09188: s_cvt_f32_u32 s4, s12
    dd 0x81870c80    ; 0918c: s_sub_co_i32 s7, 0, s12
    dd 0x02060680    ; 09190: v_cndmask_b32_e32 v3, 0, v3, vcc_lo
    dd 0xbf870099    ; 09194: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6840004, 0x02010004    ; 09198: v_s_rcp_f32 s4, s4
    dd 0xcf451082, 0x00020082, 0x03000302    ; 091a0: v_dual_lshlrev_b32 v2, 2, v2 :: v_dual_lshlrev_b32 v3, 2, v3
    dd 0xbf880f9f    ; 091ac: s_wait_alu depctr_va_vdst(0)
    dd 0xee05c00a, 0x00000008, 0x00000002    ; 091b0: global_load_b128 v[8:11], v2, s[10:11]
    dd 0xa204ff04, 0x4f7ffffe    ; 091bc: s_mul_f32 s4, s4, 0x4f7ffffe
    dd 0xbf88ff83    ; 091c4: s_wait_alu depctr_vm_vsrc(0)
    dd 0xee05c00a, 0x00000002, 0x00000003    ; 091c8: global_load_b128 v[2:5], v3, s[10:11]
    dd 0xbe846704    ; 091d4: s_cvt_u32_f32 s4, s4
    dd 0xbf87049b    ; 091d8: s_delay_alu instid0(SALU_CYCLE_3) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x96070407    ; 091dc: s_mul_i32 s7, s7, s4
    dd 0x96870704    ; 091e0: s_mul_hi_u32 s7, s4, s7
    dd 0xbf870499    ; 091e4: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x81070704    ; 091e8: s_add_co_i32 s7, s4, s7
    dd 0xd72d0006, 0x02000f00    ; 091ec: v_mul_hi_u32 v6, v0, s7
    dd 0xbf870091    ; 091f4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd72c000c, 0x02001906    ; 091f8: v_mul_lo_u32 v12, v6, s12
    dd 0xcf414081, 0x00060100, 0x0c000c0d    ; 09200: v_dual_add_nc_u32 v13, 1, v6 :: v_dual_sub_nc_u32 v12, v0, v12
    dd 0xbf8700a1    ; 0920c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd44b0004, 0x0202180c    ; 09210: v_cmp_le_u32_e64 s4, s12, v12
    dd 0x4e1c180c    ; 09218: v_subrev_nc_u32_e32 v14, s12, v12
    dd 0xcf249106, 0x040d010c, 0x0c040e06    ; 0921c: v_dual_cndmask_b32 v6, v6, v13, s4 :: v_dual_cndmask_b32 v12, v12, v14, s4
    dd 0xbf870111    ; 09228: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x4a1a0c81    ; 0922c: v_add_nc_u32_e32 v13, 1, v6
    dd 0xd44b0004, 0x0202180c    ; 09230: v_cmp_le_u32_e64 s4, s12, v12
    dd 0xbf870091    ; 09238: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010006, 0x00121b06    ; 0923c: v_cndmask_b32_e64 v6, v6, v13, s4
    dd 0xd72c000c, 0x02001906    ; 09244: v_mul_lo_u32 v12, v6, s12
    dd 0xbf870091    ; 0924c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4c181900    ; 09250: v_sub_nc_u32_e32 v12, v0, v12
    dd 0x30181885    ; 09254: v_lshlrev_b32_e32 v12, 5, v12
    dd 0xbf870141    ; 09258: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_2)
    dd 0xd60b0006, 0x0431ff06, 0x00000300    ; 0925c: v_mad_u32_u24 v6, v6, 0x300, v12
    dd 0xbfc00001    ; 09268: s_wait_loadcnt 0x1
    dd 0xcf249080, 0x02080080, 0x09020908    ; 0926c: v_dual_cndmask_b32 v8, 0, v8, s2 :: v_dual_cndmask_b32 v9, 0, v9, s2
    dd 0xcf249080, 0x020a0080, 0x0b020b0a    ; 09278: v_dual_cndmask_b32 v10, 0, v10, s2 :: v_dual_cndmask_b32 v11, 0, v11, s2
    dd 0xcf551088, 0x00080088, 0x0d00080c    ; 09284: v_dual_lshrrev_b32 v12, 8, v8 :: v_dual_lshlrev_b32 v13, 8, v8
    dd 0xbe8200ff, 0x000000ff    ; 09290: s_mov_b32 s2, 0xff
    dd 0xbf8704b9    ; 09298: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf552090, 0x00080002, 0x0840080f    ; 0929c: v_dual_lshrrev_b32 v15, 16, v8 :: v_dual_bitop2_b32 v8, s2, v8 bitop3:0x40
    dd 0xcf551088, 0x00090088, 0x1000090e    ; 092a8: v_dual_lshrrev_b32 v14, 8, v9 :: v_dual_lshlrev_b32 v16, 8, v9
    dd 0xbe8200ff, 0x000000ff    ; 092b4: s_mov_b32 s2, 0xff
    dd 0xcf552090, 0x00090002, 0x09400911    ; 092bc: v_dual_lshrrev_b32 v17, 16, v9 :: v_dual_bitop2_b32 v9, s2, v9 bitop3:0x40
    dd 0xcf551088, 0x000a0088, 0x13000a12    ; 092c8: v_dual_lshrrev_b32 v18, 8, v10 :: v_dual_lshlrev_b32 v19, 8, v10
    dd 0xbe8200ff, 0x000000ff    ; 092d4: s_mov_b32 s2, 0xff
    dd 0xbf8704b9    ; 092dc: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf552090, 0x000a0002, 0x15400a14    ; 092e0: v_dual_lshrrev_b32 v20, 16, v10 :: v_dual_bitop2_b32 v21, s2, v10 bitop3:0x40
    dd 0xcf551088, 0x000b0088, 0x17000b16    ; 092ec: v_dual_lshrrev_b32 v22, 8, v11 :: v_dual_lshlrev_b32 v23, 8, v11
    dd 0xbe8200ff, 0x000000ff    ; 092f8: s_mov_b32 s2, 0xff
    dd 0xcf552090, 0x000b0002, 0x0b400b18    ; 09300: v_dual_lshrrev_b32 v24, 16, v11 :: v_dual_bitop2_b32 v11, s2, v11 bitop3:0x40
    dd 0x363218ff, 0x00ff0000    ; 0930c: v_and_b32_e32 v25, 0xff0000, v12
    dd 0xd6570008, 0x0421ff0d, 0x00ff0000    ; 09314: v_and_or_b32 v8, v13, 0xff0000, v8
    dd 0x361a1cff, 0x00ff0000    ; 09320: v_and_b32_e32 v13, 0xff0000, v14
    dd 0xd657000a, 0x0425ff10, 0x00ff0000    ; 09328: v_and_or_b32 v10, v16, 0xff0000, v9
    dd 0x362024ff, 0x00ff0000    ; 09334: v_and_b32_e32 v16, 0xff0000, v18
    dd 0xd657000c, 0x0455ff13, 0x00ff0000    ; 0933c: v_and_or_b32 v12, v19, 0xff0000, v21
    dd 0x36242cff, 0x00ff0000    ; 09348: v_and_b32_e32 v18, 0xff0000, v22
    dd 0xd657000e, 0x042dff17, 0x00ff0000    ; 09350: v_and_or_b32 v14, v23, 0xff0000, v11
    dd 0xd6570009, 0x0465ff0f, 0x000000ff    ; 0935c: v_and_or_b32 v9, v15, 0xff, v25
    dd 0xd657000b, 0x0435ff11, 0x000000ff    ; 09368: v_and_or_b32 v11, v17, 0xff, v13
    dd 0xd657000d, 0x0441ff14, 0x000000ff    ; 09374: v_and_or_b32 v13, v20, 0xff, v16
    dd 0xd657000f, 0x0449ff18, 0x000000ff    ; 09380: v_and_or_b32 v15, v24, 0xff, v18
    dd 0xbf882f9f    ; 0938c: s_wait_alu depctr_va_vdst(2)
    dd 0xdb7c7400, 0x00000806    ; 09390: ds_store_b128 v6, v[8:11] offset:29696
    dd 0xbf880f9f    ; 09398: s_wait_alu depctr_va_vdst(0)
    dd 0xdb7c7410, 0x00000c06    ; 0939c: ds_store_b128 v6, v[12:15] offset:29712
    dd 0xbfc50000    ; 093a4: s_wait_xcnt 0x0
    dd 0xbe842003    ; 093a8: s_and_saveexec_b32 s4, s3
    dd 0xbfa5007c    ; 093ac: s_cbranch_execz 124
    dd 0xbf88ff83    ; 093b0: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd72d0006, 0x02000f01    ; 093b4: v_mul_hi_u32 v6, v1, s7
    dd 0xd44c0002, 0x0202020d    ; 093bc: v_cmp_gt_u32_e64 s2, s13, v1
    dd 0x30100282    ; 093c4: v_lshlrev_b32_e32 v8, 2, v1
    dd 0xbf870211    ; 093c8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd5010008, 0x000a1080    ; 093cc: v_cndmask_b32_e64 v8, 0, v8, s2
    dd 0xd72c0009, 0x02001906    ; 093d4: v_mul_lo_u32 v9, v6, s12
    dd 0xbf870112    ; 093dc: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcf411081, 0x00060082, 0x0800080c    ; 093e0: v_dual_add_nc_u32 v12, 1, v6 :: v_dual_lshlrev_b32 v8, 2, v8
    dd 0x4c1a1301    ; 093ec: v_sub_nc_u32_e32 v13, v1, v9
    dd 0xbf880f9f    ; 093f0: s_wait_alu depctr_va_vdst(0)
    dd 0xee05c00a, 0x00000008, 0x00000008    ; 093f4: global_load_b128 v[8:11], v8, s[10:11]
    dd 0xd44b0003, 0x02021a0c    ; 09400: v_cmp_le_u32_e64 s3, s12, v13
    dd 0x4e1c1a0c    ; 09408: v_subrev_nc_u32_e32 v14, s12, v13
    dd 0xbf870091    ; 0940c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf249106, 0x030c010d, 0x0c030e06    ; 09410: v_dual_cndmask_b32 v6, v6, v12, s3 :: v_dual_cndmask_b32 v12, v13, v14, s3
    dd 0x4a1a0c81    ; 0941c: v_add_nc_u32_e32 v13, 1, v6
    dd 0xbf870092    ; 09420: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd44b0003, 0x0202180c    ; 09424: v_cmp_le_u32_e64 s3, s12, v12
    dd 0xd5010006, 0x000e1b06    ; 0942c: v_cndmask_b32_e64 v6, v6, v13, s3
    dd 0xbf870091    ; 09434: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd72c000c, 0x02001906    ; 09438: v_mul_lo_u32 v12, v6, s12
    dd 0x4c021901    ; 09440: v_sub_nc_u32_e32 v1, v1, v12
    dd 0xbf870091    ; 09444: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x30020285    ; 09448: v_lshlrev_b32_e32 v1, 5, v1
    dd 0xd60b0001, 0x0405ff06, 0x00000300    ; 0944c: v_mad_u32_u24 v1, v6, 0x300, v1
    dd 0xbfc00000    ; 09458: s_wait_loadcnt 0x0
    dd 0xbfc50000    ; 0945c: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 09460: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf249080, 0x02080080, 0x08020906    ; 09464: v_dual_cndmask_b32 v6, 0, v8, s2 :: v_dual_cndmask_b32 v8, 0, v9, s2
    dd 0xcf249080, 0x020a0080, 0x0a020b09    ; 09470: v_dual_cndmask_b32 v9, 0, v10, s2 :: v_dual_cndmask_b32 v10, 0, v11, s2
    dd 0xbf8704a2    ; 0947c: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf551088, 0x00060088, 0x0c00060b    ; 09480: v_dual_lshrrev_b32 v11, 8, v6 :: v_dual_lshlrev_b32 v12, 8, v6
    dd 0xbe8200ff, 0x000000ff    ; 0948c: s_mov_b32 s2, 0xff
    dd 0xcf552090, 0x00060002, 0x0640060d    ; 09494: v_dual_lshrrev_b32 v13, 16, v6 :: v_dual_bitop2_b32 v6, s2, v6 bitop3:0x40
    dd 0xcf551088, 0x00080088, 0x0f00080e    ; 094a0: v_dual_lshrrev_b32 v14, 8, v8 :: v_dual_lshlrev_b32 v15, 8, v8
    dd 0xbe8200ff, 0x000000ff    ; 094ac: s_mov_b32 s2, 0xff
    dd 0xbf8704b9    ; 094b4: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf552090, 0x00080002, 0x11400810    ; 094b8: v_dual_lshrrev_b32 v16, 16, v8 :: v_dual_bitop2_b32 v17, s2, v8 bitop3:0x40
    dd 0xcf551088, 0x00090088, 0x13000912    ; 094c4: v_dual_lshrrev_b32 v18, 8, v9 :: v_dual_lshlrev_b32 v19, 8, v9
    dd 0xbe8200ff, 0x000000ff    ; 094d0: s_mov_b32 s2, 0xff
    dd 0xcf552090, 0x00090002, 0x09400914    ; 094d8: v_dual_lshrrev_b32 v20, 16, v9 :: v_dual_bitop2_b32 v9, s2, v9 bitop3:0x40
    dd 0xcf551088, 0x000a0088, 0x16000a15    ; 094e4: v_dual_lshrrev_b32 v21, 8, v10 :: v_dual_lshlrev_b32 v22, 8, v10
    dd 0xbe8200ff, 0x000000ff    ; 094f0: s_mov_b32 s2, 0xff
    dd 0xbf870009    ; 094f8: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf552090, 0x000a0002, 0x18400a17    ; 094fc: v_dual_lshrrev_b32 v23, 16, v10 :: v_dual_bitop2_b32 v24, s2, v10 bitop3:0x40
    dd 0x361616ff, 0x00ff0000    ; 09508: v_and_b32_e32 v11, 0xff0000, v11
    dd 0xd6570008, 0x0419ff0c, 0x00ff0000    ; 09510: v_and_or_b32 v8, v12, 0xff0000, v6
    dd 0x360c1cff, 0x00ff0000    ; 0951c: v_and_b32_e32 v6, 0xff0000, v14
    dd 0xd657000a, 0x0445ff0f, 0x00ff0000    ; 09524: v_and_or_b32 v10, v15, 0xff0000, v17
    dd 0x361e24ff, 0x00ff0000    ; 09530: v_and_b32_e32 v15, 0xff0000, v18
    dd 0xd657000c, 0x0425ff13, 0x00ff0000    ; 09538: v_and_or_b32 v12, v19, 0xff0000, v9
    dd 0x36222aff, 0x00ff0000    ; 09544: v_and_b32_e32 v17, 0xff0000, v21
    dd 0xd657000e, 0x0461ff16, 0x00ff0000    ; 0954c: v_and_or_b32 v14, v22, 0xff0000, v24
    dd 0xd6570009, 0x042dff0d, 0x000000ff    ; 09558: v_and_or_b32 v9, v13, 0xff, v11
    dd 0xd657000b, 0x0419ff10, 0x000000ff    ; 09564: v_and_or_b32 v11, v16, 0xff, v6
    dd 0xd657000d, 0x043dff14, 0x000000ff    ; 09570: v_and_or_b32 v13, v20, 0xff, v15
    dd 0xd657000f, 0x0445ff17, 0x000000ff    ; 0957c: v_and_or_b32 v15, v23, 0xff, v17
    dd 0xbf882f9f    ; 09588: s_wait_alu depctr_va_vdst(2)
    dd 0xdb7c7400, 0x00000801    ; 0958c: ds_store_b128 v1, v[8:11] offset:29696
    dd 0xbf880f9f    ; 09594: s_wait_alu depctr_va_vdst(0)
    dd 0xdb7c7410, 0x00000c01    ; 09598: ds_store_b128 v1, v[12:15] offset:29712
    dd 0x8c7e047e    ; 095a0: s_or_b32 exec_lo, exec_lo, s4
    dd 0xd44c0002, 0x02020e0e    ; 095a4: v_cmp_gt_u32_e64 s2, s14, v7
    dd 0xbe832002    ; 095ac: s_and_saveexec_b32 s3, s2
    dd 0xbf870009    ; 095b0: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8d02037e    ; 095b4: s_xor_b32 s2, exec_lo, s3
    dd 0xbfa5005c    ; 095b8: s_cbranch_execz 92
    dd 0xbe85007e    ; 095bc: s_mov_b32 s5, exec_lo
    dd 0xbf88ff83    ; 095c0: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd72d0006, 0x02000f07    ; 095c4: v_mul_hi_u32 v6, v7, s7
    dd 0xbfc00000    ; 095cc: s_wait_loadcnt 0x0
    dd 0xca520480, 0x02020680    ; 095d0: v_dual_cndmask_b32 v2, 0, v2 :: v_dual_cndmask_b32 v3, 0, v3
    dd 0xca520880, 0x04000a80    ; 095d8: v_dual_cndmask_b32 v4, 0, v4 :: v_dual_cndmask_b32 v1, 0, v5
    dd 0xbf870212    ; 095e0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xcf551088, 0x00020088, 0x08000205    ; 095e4: v_dual_lshrrev_b32 v5, 8, v2 :: v_dual_lshlrev_b32 v8, 8, v2
    dd 0xd72c0009, 0x02001906    ; 095f0: v_mul_lo_u32 v9, v6, s12
    dd 0xbe8300ff, 0x000000ff    ; 095f8: s_mov_b32 s3, 0xff
    dd 0xbf8704b9    ; 09600: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf552090, 0x00020003, 0x0240020a    ; 09604: v_dual_lshrrev_b32 v10, 16, v2 :: v_dual_bitop2_b32 v2, s3, v2 bitop3:0x40
    dd 0xcf551088, 0x00030088, 0x0c00030b    ; 09610: v_dual_lshrrev_b32 v11, 8, v3 :: v_dual_lshlrev_b32 v12, 8, v3
    dd 0xbe8300ff, 0x000000ff    ; 0961c: s_mov_b32 s3, 0xff
    dd 0xcf552090, 0x00030003, 0x0340030d    ; 09624: v_dual_lshrrev_b32 v13, 16, v3 :: v_dual_bitop2_b32 v3, s3, v3 bitop3:0x40
    dd 0xcf551088, 0x00040088, 0x0f00040e    ; 09630: v_dual_lshrrev_b32 v14, 8, v4 :: v_dual_lshlrev_b32 v15, 8, v4
    dd 0xbe8300ff, 0x000000ff    ; 0963c: s_mov_b32 s3, 0xff
    dd 0xbf8704a9    ; 09644: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf552090, 0x00040003, 0x11400410    ; 09648: v_dual_lshrrev_b32 v16, 16, v4 :: v_dual_bitop2_b32 v17, s3, v4 bitop3:0x40
    dd 0xbe8300ff, 0x00ff0000    ; 09654: s_mov_b32 s3, 0xff0000
    dd 0xcf412081, 0x00060003, 0x05400512    ; 0965c: v_dual_add_nc_u32 v18, 1, v6 :: v_dual_bitop2_b32 v5, s3, v5 bitop3:0x40
    dd 0xd6570002, 0x0409ff08, 0x00ff0000    ; 09668: v_and_or_b32 v2, v8, 0xff0000, v2
    dd 0x361616ff, 0x00ff0000    ; 09674: v_and_b32_e32 v11, 0xff0000, v11
    dd 0xd6570004, 0x040dff0c, 0x00ff0000    ; 0967c: v_and_or_b32 v4, v12, 0xff0000, v3
    dd 0x36181cff, 0x00ff0000    ; 09688: v_and_b32_e32 v12, 0xff0000, v14
    dd 0xd6570008, 0x0445ff0f, 0x00ff0000    ; 09690: v_and_or_b32 v8, v15, 0xff0000, v17
    dd 0xd6570003, 0x0415ff0a, 0x000000ff    ; 0969c: v_and_or_b32 v3, v10, 0xff, v5
    dd 0xd6570005, 0x042dff0d, 0x000000ff    ; 096a8: v_and_or_b32 v5, v13, 0xff, v11
    dd 0x4c141307    ; 096b4: v_sub_nc_u32_e32 v10, v7, v9
    dd 0xd6570009, 0x0431ff10, 0x000000ff    ; 096b8: v_and_or_b32 v9, v16, 0xff, v12
    dd 0xbf8700b2    ; 096c4: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(VALU_DEP_1)
    dd 0x7c96140c    ; 096c8: v_cmp_le_u32_e32 vcc_lo, s12, v10
    dd 0x4e16140c    ; 096cc: v_subrev_nc_u32_e32 v11, s12, v10
    dd 0x020c2506    ; 096d0: v_cndmask_b32_e32 v6, v6, v18, vcc_lo
    dd 0xca60170a, 0x0a0a0c81    ; 096d4: v_dual_cndmask_b32 v10, v10, v11 :: v_dual_add_nc_u32 v11, 1, v6
    dd 0xbf870111    ; 096dc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x7c96140c    ; 096e0: v_cmp_le_u32_e32 vcc_lo, s12, v10
    dd 0x020c1706    ; 096e4: v_cndmask_b32_e32 v6, v6, v11, vcc_lo
    dd 0xbf870091    ; 096e8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd72c000a, 0x02001906    ; 096ec: v_mul_lo_u32 v10, v6, s12
    dd 0x4c0e1507    ; 096f4: v_sub_nc_u32_e32 v7, v7, v10
    dd 0xbf870091    ; 096f8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x300e0e85    ; 096fc: v_lshlrev_b32_e32 v7, 5, v7
    dd 0xd60b0006, 0x041dff06, 0x00000300    ; 09700: v_mad_u32_u24 v6, v6, 0x300, v7
    dd 0xbf880f9f    ; 0970c: s_wait_alu depctr_va_vdst(0)
    dd 0xdb7c7400, 0x00000206    ; 09710: ds_store_b128 v6, v[2:5] offset:29696
    dd 0xd9347410, 0x00000806    ; 09718: ds_store_b64 v6, v[8:9] offset:29712
    dd 0xbf88ff83    ; 09720: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a0c0cff, 0x00007400    ; 09724: v_add_nc_u32_e32 v6, 0x7400, v6
    dd 0x8c7e027e    ; 0972c: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbfa00005    ; 09730: s_branch 5
    dd 0xbe8200c1    ; 09734: s_mov_b32 s2, -1
    dd 0xbfa00109    ; 09738: s_branch 265
    dd 0xbe8600c1    ; 0973c: s_mov_b32 s6, -1
    dd 0xbfa00001    ; 09740: s_branch 1
    dd 0xbe850080    ; 09744: s_mov_b32 s5, 0
    dd 0x8b6a067e    ; 09748: s_and_b32 vcc_lo, exec_lo, s6
    dd 0xbfa30103    ; 0974c: s_cbranch_vccz 259
    dd 0xbfc00000    ; 09750: s_wait_loadcnt 0x0
    dd 0xbf88ff83    ; 09754: s_wait_alu depctr_vm_vsrc(0)
    dd 0x380400ff, 0x00000100    ; 09758: v_or_b32_e32 v2, 0x100, v0
    dd 0x7c98000d    ; 09760: v_cmp_gt_u32_e32 vcc_lo, s13, v0
    dd 0x30060082    ; 09764: v_lshlrev_b32_e32 v3, 2, v0
    dd 0xbe86650c    ; 09768: s_cvt_f32_u32 s6, s12
    dd 0x81840c80    ; 0976c: s_sub_co_i32 s4, 0, s12
    dd 0xd44c0002, 0x0202040e    ; 09770: v_cmp_gt_u32_e64 s2, s14, v2
    dd 0xbf8700a9    ; 09778: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd6840003, 0x02010006    ; 0977c: v_s_rcp_f32 s3, s6
    dd 0x02060680    ; 09784: v_cndmask_b32_e32 v3, 0, v3, vcc_lo
    dd 0x30060682    ; 09788: v_lshlrev_b32_e32 v3, 2, v3
    dd 0xbf8705c5    ; 0978c: s_delay_alu instid0(TRANS32_DEP_1) | instskip(SKIP_3) | instid1(SALU_CYCLE_3)
    dd 0xa203ff03, 0x4f7ffffe    ; 09790: s_mul_f32 s3, s3, 0x4f7ffffe
    dd 0xbf880f9f    ; 09798: s_wait_alu depctr_va_vdst(0)
    dd 0xee05c00a, 0x00000008, 0x00000003    ; 0979c: global_load_b128 v[8:11], v3, s[10:11]
    dd 0xbe836703    ; 097a8: s_cvt_u32_f32 s3, s3
    dd 0x96070304    ; 097ac: s_mul_i32 s7, s4, s3
    dd 0xbf870499    ; 097b0: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x96870703    ; 097b4: s_mul_hi_u32 s7, s3, s7
    dd 0x81030703    ; 097b8: s_add_co_i32 s3, s3, s7
    dd 0xbfc50000    ; 097bc: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 097c0: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd72d0003, 0x02000700    ; 097c4: v_mul_hi_u32 v3, v0, s3
    dd 0xbf870091    ; 097cc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd72c0004, 0x02001903    ; 097d0: v_mul_lo_u32 v4, v3, s12
    dd 0xcf414081, 0x00030100, 0x04000405    ; 097d8: v_dual_add_nc_u32 v5, 1, v3 :: v_dual_sub_nc_u32 v4, v0, v4
    dd 0xbf8700a1    ; 097e4: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd44b0003, 0x0202080c    ; 097e8: v_cmp_le_u32_e64 s3, s12, v4
    dd 0x4e0e080c    ; 097f0: v_subrev_nc_u32_e32 v7, s12, v4
    dd 0xcf249103, 0x03050104, 0x04030703    ; 097f4: v_dual_cndmask_b32 v3, v3, v5, s3 :: v_dual_cndmask_b32 v4, v4, v7, s3
    dd 0xbf870111    ; 09800: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x4a0a0681    ; 09804: v_add_nc_u32_e32 v5, 1, v3
    dd 0xd44b0003, 0x0202080c    ; 09808: v_cmp_le_u32_e64 s3, s12, v4
    dd 0x4e0e080c    ; 09810: v_subrev_nc_u32_e32 v7, s12, v4
    dd 0xbf870091    ; 09814: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf249103, 0x03050104, 0x04030703    ; 09818: v_dual_cndmask_b32 v3, v3, v5, s3 :: v_dual_cndmask_b32 v4, v4, v7, s3
    dd 0x30080885    ; 09824: v_lshlrev_b32_e32 v4, 5, v4
    dd 0xbf870141    ; 09828: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_2)
    dd 0xd60b0003, 0x0411ff03, 0x00000300    ; 0982c: v_mad_u32_u24 v3, v3, 0x300, v4
    dd 0xbfc00000    ; 09838: s_wait_loadcnt 0x0
    dd 0xca521080, 0x04041280    ; 0983c: v_dual_cndmask_b32 v4, 0, v8 :: v_dual_cndmask_b32 v5, 0, v9
    dd 0xca521480, 0x07081680    ; 09844: v_dual_cndmask_b32 v7, 0, v10 :: v_dual_cndmask_b32 v8, 0, v11
    dd 0xcf551088, 0x00040088, 0x0a000409    ; 0984c: v_dual_lshrrev_b32 v9, 8, v4 :: v_dual_lshlrev_b32 v10, 8, v4
    dd 0xbe8300ff, 0x000000ff    ; 09858: s_mov_b32 s3, 0xff
    dd 0xbf8704b9    ; 09860: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf552090, 0x00040003, 0x0440040b    ; 09864: v_dual_lshrrev_b32 v11, 16, v4 :: v_dual_bitop2_b32 v4, s3, v4 bitop3:0x40
    dd 0xcf551088, 0x00050088, 0x0d00050c    ; 09870: v_dual_lshrrev_b32 v12, 8, v5 :: v_dual_lshlrev_b32 v13, 8, v5
    dd 0xbe8300ff, 0x000000ff    ; 0987c: s_mov_b32 s3, 0xff
    dd 0xcf552090, 0x00050003, 0x0540050f    ; 09884: v_dual_lshrrev_b32 v15, 16, v5 :: v_dual_bitop2_b32 v5, s3, v5 bitop3:0x40
    dd 0xcf551088, 0x00070088, 0x1000070e    ; 09890: v_dual_lshrrev_b32 v14, 8, v7 :: v_dual_lshlrev_b32 v16, 8, v7
    dd 0xbe8300ff, 0x000000ff    ; 0989c: s_mov_b32 s3, 0xff
    dd 0xbf8704b9    ; 098a4: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf552090, 0x00070003, 0x07400711    ; 098a8: v_dual_lshrrev_b32 v17, 16, v7 :: v_dual_bitop2_b32 v7, s3, v7 bitop3:0x40
    dd 0xcf551088, 0x00080088, 0x13000812    ; 098b4: v_dual_lshrrev_b32 v18, 8, v8 :: v_dual_lshlrev_b32 v19, 8, v8
    dd 0xbe8300ff, 0x000000ff    ; 098c0: s_mov_b32 s3, 0xff
    dd 0xcf552090, 0x00080003, 0x15400814    ; 098c8: v_dual_lshrrev_b32 v20, 16, v8 :: v_dual_bitop2_b32 v21, s3, v8 bitop3:0x40
    dd 0x361212ff, 0x00ff0000    ; 098d4: v_and_b32_e32 v9, 0xff0000, v9
    dd 0xd6570008, 0x0411ff0a, 0x00ff0000    ; 098dc: v_and_or_b32 v8, v10, 0xff0000, v4
    dd 0x360818ff, 0x00ff0000    ; 098e8: v_and_b32_e32 v4, 0xff0000, v12
    dd 0xd657000a, 0x0415ff0d, 0x00ff0000    ; 098f0: v_and_or_b32 v10, v13, 0xff0000, v5
    dd 0x360a1cff, 0x00ff0000    ; 098fc: v_and_b32_e32 v5, 0xff0000, v14
    dd 0xd657000c, 0x041dff10, 0x00ff0000    ; 09904: v_and_or_b32 v12, v16, 0xff0000, v7
    dd 0x360e24ff, 0x00ff0000    ; 09910: v_and_b32_e32 v7, 0xff0000, v18
    dd 0xd657000e, 0x0455ff13, 0x00ff0000    ; 09918: v_and_or_b32 v14, v19, 0xff0000, v21
    dd 0xd6570009, 0x0425ff0b, 0x000000ff    ; 09924: v_and_or_b32 v9, v11, 0xff, v9
    dd 0xd657000b, 0x0411ff0f, 0x000000ff    ; 09930: v_and_or_b32 v11, v15, 0xff, v4
    dd 0xd657000d, 0x0415ff11, 0x000000ff    ; 0993c: v_and_or_b32 v13, v17, 0xff, v5
    dd 0xd657000f, 0x041dff14, 0x000000ff    ; 09948: v_and_or_b32 v15, v20, 0xff, v7
    dd 0xbf882f9f    ; 09954: s_wait_alu depctr_va_vdst(2)
    dd 0xdb7c7400, 0x00000803    ; 09958: ds_store_b128 v3, v[8:11] offset:29696
    dd 0xbf880f9f    ; 09960: s_wait_alu depctr_va_vdst(0)
    dd 0xdb7c7410, 0x00000c03    ; 09964: ds_store_b128 v3, v[12:15] offset:29712
    dd 0xbe832002    ; 0996c: s_and_saveexec_b32 s3, s2
    dd 0xbf870009    ; 09970: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8d03037e    ; 09974: s_xor_b32 s3, exec_lo, s3
    dd 0xbfa50077    ; 09978: s_cbranch_execz 119
    dd 0xd6840002, 0x02010006    ; 0997c: v_s_rcp_f32 s2, s6
    dd 0x7c98040d    ; 09984: v_cmp_gt_u32_e32 vcc_lo, s13, v2
    dd 0x30020482    ; 09988: v_lshlrev_b32_e32 v1, 2, v2
    dd 0x8c057e05    ; 0998c: s_or_b32 s5, s5, exec_lo
    dd 0xbf870291    ; 09990: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(TRANS32_DEP_1)
    dd 0x02020280    ; 09994: v_cndmask_b32_e32 v1, 0, v1, vcc_lo
    dd 0xa202ff02, 0x4f7ffffe    ; 09998: s_mul_f32 s2, s2, 0x4f7ffffe
    dd 0xbf870511    ; 099a0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(SALU_CYCLE_2)
    dd 0x30020282    ; 099a4: v_lshlrev_b32_e32 v1, 2, v1
    dd 0xbe826702    ; 099a8: s_cvt_u32_f32 s2, s2
    dd 0xbf880f87    ; 099ac: s_wait_alu depctr_va_vdst(0) depctr_vm_vsrc(1)
    dd 0xee05c00a, 0x00000008, 0x00000001    ; 099b0: global_load_b128 v[8:11], v1, s[10:11]
    dd 0x96040204    ; 099bc: s_mul_i32 s4, s4, s2
    dd 0xbf870499    ; 099c0: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x96840402    ; 099c4: s_mul_hi_u32 s4, s2, s4
    dd 0x81020402    ; 099c8: s_add_co_i32 s2, s2, s4
    dd 0xbfc50000    ; 099cc: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 099d0: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd72d0001, 0x02000502    ; 099d4: v_mul_hi_u32 v1, v2, s2
    dd 0xbf870091    ; 099dc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd72c0003, 0x02001901    ; 099e0: v_mul_lo_u32 v3, v1, s12
    dd 0xcf414081, 0x00010102, 0x03000304    ; 099e8: v_dual_add_nc_u32 v4, 1, v1 :: v_dual_sub_nc_u32 v3, v2, v3
    dd 0xbf8700a1    ; 099f4: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd44b0002, 0x0202060c    ; 099f8: v_cmp_le_u32_e64 s2, s12, v3
    dd 0x4e0a060c    ; 09a00: v_subrev_nc_u32_e32 v5, s12, v3
    dd 0xcf249101, 0x02040103, 0x03020501    ; 09a04: v_dual_cndmask_b32 v1, v1, v4, s2 :: v_dual_cndmask_b32 v3, v3, v5, s2
    dd 0xbf870111    ; 09a10: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x4a080281    ; 09a14: v_add_nc_u32_e32 v4, 1, v1
    dd 0xd44b0002, 0x0202060c    ; 09a18: v_cmp_le_u32_e64 s2, s12, v3
    dd 0xbf870091    ; 09a20: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010001, 0x000a0901    ; 09a24: v_cndmask_b32_e64 v1, v1, v4, s2
    dd 0xd72c0003, 0x02001901    ; 09a2c: v_mul_lo_u32 v3, v1, s12
    dd 0xbf870091    ; 09a34: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4c040702    ; 09a38: v_sub_nc_u32_e32 v2, v2, v3
    dd 0x30040485    ; 09a3c: v_lshlrev_b32_e32 v2, 5, v2
    dd 0xbf8700b1    ; 09a40: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_1)
    dd 0xd60b0007, 0x0409ff01, 0x00000300    ; 09a44: v_mad_u32_u24 v7, v1, 0x300, v2
    dd 0xbe8200ff, 0x00007400    ; 09a50: s_mov_b32 s2, 0x7400
    dd 0xbfc00000    ; 09a58: s_wait_loadcnt 0x0
    dd 0xcf409002, 0x00070080, 0x026a0806    ; 09a5c: v_dual_add_nc_u32 v6, s2, v7 :: v_dual_cndmask_b32 v2, 0, v8, vcc_lo
    dd 0xca521280, 0x03041480    ; 09a68: v_dual_cndmask_b32 v3, 0, v9 :: v_dual_cndmask_b32 v4, 0, v10
    dd 0xbf870002    ; 09a70: s_delay_alu instid0(VALU_DEP_2)
    dd 0xcf255080, 0x6a0b0088, 0x05000201    ; 09a74: v_dual_cndmask_b32 v1, 0, v11, vcc_lo :: v_dual_lshrrev_b32 v5, 8, v2
    dd 0xcf455088, 0x00020090, 0x09000208    ; 09a80: v_dual_lshlrev_b32 v8, 8, v2 :: v_dual_lshrrev_b32 v9, 16, v2
    dd 0xbe8200ff, 0x000000ff    ; 09a8c: s_mov_b32 s2, 0xff
    dd 0xbf870483    ; 09a94: s_delay_alu instid0(VALU_DEP_3) | instid1(SALU_CYCLE_1)
    dd 0xcf552088, 0x00030002, 0x0240020a    ; 09a98: v_dual_lshrrev_b32 v10, 8, v3 :: v_dual_bitop2_b32 v2, s2, v2 bitop3:0x40
    dd 0xcf455088, 0x00030090, 0x0c00030b    ; 09aa4: v_dual_lshlrev_b32 v11, 8, v3 :: v_dual_lshrrev_b32 v12, 16, v3
    dd 0xbe8200ff, 0x000000ff    ; 09ab0: s_mov_b32 s2, 0xff
    dd 0xbf870009    ; 09ab8: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf552088, 0x00040002, 0x0340030d    ; 09abc: v_dual_lshrrev_b32 v13, 8, v4 :: v_dual_bitop2_b32 v3, s2, v3 bitop3:0x40
    dd 0xcf455088, 0x00040090, 0x0f00040e    ; 09ac8: v_dual_lshlrev_b32 v14, 8, v4 :: v_dual_lshrrev_b32 v15, 16, v4
    dd 0x362008ff, 0x000000ff    ; 09ad4: v_and_b32_e32 v16, 0xff, v4
    dd 0x360a0aff, 0x00ff0000    ; 09adc: v_and_b32_e32 v5, 0xff0000, v5
    dd 0xd6570002, 0x0409ff08, 0x00ff0000    ; 09ae4: v_and_or_b32 v2, v8, 0xff0000, v2
    dd 0x361414ff, 0x00ff0000    ; 09af0: v_and_b32_e32 v10, 0xff0000, v10
    dd 0xd6570004, 0x040dff0b, 0x00ff0000    ; 09af8: v_and_or_b32 v4, v11, 0xff0000, v3
    dd 0x36161aff, 0x00ff0000    ; 09b04: v_and_b32_e32 v11, 0xff0000, v13
    dd 0xd6570008, 0x0441ff0e, 0x00ff0000    ; 09b0c: v_and_or_b32 v8, v14, 0xff0000, v16
    dd 0xd6570003, 0x0415ff09, 0x000000ff    ; 09b18: v_and_or_b32 v3, v9, 0xff, v5
    dd 0xd6570005, 0x0429ff0c, 0x000000ff    ; 09b24: v_and_or_b32 v5, v12, 0xff, v10
    dd 0xbf870004    ; 09b30: s_delay_alu instid0(VALU_DEP_4)
    dd 0xd6570009, 0x042dff0f, 0x000000ff    ; 09b34: v_and_or_b32 v9, v15, 0xff, v11
    dd 0xbf881f9f    ; 09b40: s_wait_alu depctr_va_vdst(1)
    dd 0xdb7c7400, 0x00000207    ; 09b44: ds_store_b128 v7, v[2:5] offset:29696
    dd 0xbf880f9f    ; 09b4c: s_wait_alu depctr_va_vdst(0)
    dd 0xd9347410, 0x00000807    ; 09b50: ds_store_b64 v7, v[8:9] offset:29712
    dd 0x8c7e037e    ; 09b58: s_or_b32 exec_lo, exec_lo, s3
    dd 0xbe820080    ; 09b5c: s_mov_b32 s2, 0
    dd 0xbf870009    ; 09b60: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b6a027e    ; 09b64: s_and_b32 vcc_lo, exec_lo, s2
    dd 0xbfa3007d    ; 09b68: s_cbranch_vccz 125
    dd 0xbe83007e    ; 09b6c: s_mov_b32 s3, exec_lo
    dd 0x7d98000e    ; 09b70: v_cmpx_gt_u32_e32 s14, v0
    dd 0xbfa50079    ; 09b74: s_cbranch_execz 121
    dd 0x7c98000d    ; 09b78: v_cmp_gt_u32_e32 vcc_lo, s13, v0
    dd 0xbf88ff83    ; 09b7c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x30020082    ; 09b80: v_lshlrev_b32_e32 v1, 2, v0
    dd 0xbe82650c    ; 09b84: s_cvt_f32_u32 s2, s12
    dd 0x81840c80    ; 09b88: s_sub_co_i32 s4, 0, s12
    dd 0x8c057e05    ; 09b8c: s_or_b32 s5, s5, exec_lo
    dd 0xbf8700a9    ; 09b90: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd6840002, 0x02010002    ; 09b94: v_s_rcp_f32 s2, s2
    dd 0x02020280    ; 09b9c: v_cndmask_b32_e32 v1, 0, v1, vcc_lo
    dd 0x30020282    ; 09ba0: v_lshlrev_b32_e32 v1, 2, v1
    dd 0xbf8705d5    ; 09ba4: s_delay_alu instid0(TRANS32_DEP_1) | instskip(SKIP_4) | instid1(SALU_CYCLE_3)
    dd 0xa202ff02, 0x4f7ffffe    ; 09ba8: s_mul_f32 s2, s2, 0x4f7ffffe
    dd 0xbfc00000    ; 09bb0: s_wait_loadcnt 0x0
    dd 0xbf880f9f    ; 09bb4: s_wait_alu depctr_va_vdst(0)
    dd 0xee05c00a, 0x00000002, 0x00000001    ; 09bb8: global_load_b128 v[2:5], v1, s[10:11]
    dd 0xbe826702    ; 09bc4: s_cvt_u32_f32 s2, s2
    dd 0x96040204    ; 09bc8: s_mul_i32 s4, s4, s2
    dd 0xbf870499    ; 09bcc: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x96840402    ; 09bd0: s_mul_hi_u32 s4, s2, s4
    dd 0x81020402    ; 09bd4: s_add_co_i32 s2, s2, s4
    dd 0xbfc50000    ; 09bd8: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 09bdc: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd72d0001, 0x02000500    ; 09be0: v_mul_hi_u32 v1, v0, s2
    dd 0xbf870091    ; 09be8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd72c0006, 0x02001901    ; 09bec: v_mul_lo_u32 v6, v1, s12
    dd 0xcf414081, 0x00010100, 0x06000607    ; 09bf4: v_dual_add_nc_u32 v7, 1, v1 :: v_dual_sub_nc_u32 v6, v0, v6
    dd 0xbf8700a1    ; 09c00: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd44b0002, 0x02020c0c    ; 09c04: v_cmp_le_u32_e64 s2, s12, v6
    dd 0x4e100c0c    ; 09c0c: v_subrev_nc_u32_e32 v8, s12, v6
    dd 0xcf249101, 0x02070106, 0x06020801    ; 09c10: v_dual_cndmask_b32 v1, v1, v7, s2 :: v_dual_cndmask_b32 v6, v6, v8, s2
    dd 0xbf870111    ; 09c1c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x4a0e0281    ; 09c20: v_add_nc_u32_e32 v7, 1, v1
    dd 0xd44b0002, 0x02020c0c    ; 09c24: v_cmp_le_u32_e64 s2, s12, v6
    dd 0x4e100c0c    ; 09c2c: v_subrev_nc_u32_e32 v8, s12, v6
    dd 0xbf870091    ; 09c30: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf249101, 0x02070106, 0x06020801    ; 09c34: v_dual_cndmask_b32 v1, v1, v7, s2 :: v_dual_cndmask_b32 v6, v6, v8, s2
    dd 0x300c0c85    ; 09c40: v_lshlrev_b32_e32 v6, 5, v6
    dd 0xbf8700b1    ; 09c44: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_1)
    dd 0xd60b0007, 0x0419ff01, 0x00000300    ; 09c48: v_mad_u32_u24 v7, v1, 0x300, v6
    dd 0xbe8200ff, 0x00007400    ; 09c54: s_mov_b32 s2, 0x7400
    dd 0xbfc00000    ; 09c5c: s_wait_loadcnt 0x0
    dd 0xcf409002, 0x00070080, 0x026a0206    ; 09c60: v_dual_add_nc_u32 v6, s2, v7 :: v_dual_cndmask_b32 v2, 0, v2, vcc_lo
    dd 0xca520680, 0x03040880    ; 09c6c: v_dual_cndmask_b32 v3, 0, v3 :: v_dual_cndmask_b32 v4, 0, v4
    dd 0xbf870002    ; 09c74: s_delay_alu instid0(VALU_DEP_2)
    dd 0xcf255080, 0x6a050088, 0x05000201    ; 09c78: v_dual_cndmask_b32 v1, 0, v5, vcc_lo :: v_dual_lshrrev_b32 v5, 8, v2
    dd 0xcf455088, 0x00020090, 0x09000208    ; 09c84: v_dual_lshlrev_b32 v8, 8, v2 :: v_dual_lshrrev_b32 v9, 16, v2
    dd 0xbe8200ff, 0x000000ff    ; 09c90: s_mov_b32 s2, 0xff
    dd 0xbf870483    ; 09c98: s_delay_alu instid0(VALU_DEP_3) | instid1(SALU_CYCLE_1)
    dd 0xcf552088, 0x00030002, 0x0240020a    ; 09c9c: v_dual_lshrrev_b32 v10, 8, v3 :: v_dual_bitop2_b32 v2, s2, v2 bitop3:0x40
    dd 0xcf455088, 0x00030090, 0x0c00030b    ; 09ca8: v_dual_lshlrev_b32 v11, 8, v3 :: v_dual_lshrrev_b32 v12, 16, v3
    dd 0xbe8200ff, 0x000000ff    ; 09cb4: s_mov_b32 s2, 0xff
    dd 0xbf870009    ; 09cbc: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf552088, 0x00040002, 0x0340030d    ; 09cc0: v_dual_lshrrev_b32 v13, 8, v4 :: v_dual_bitop2_b32 v3, s2, v3 bitop3:0x40
    dd 0xcf455088, 0x00040090, 0x0f00040e    ; 09ccc: v_dual_lshlrev_b32 v14, 8, v4 :: v_dual_lshrrev_b32 v15, 16, v4
    dd 0x362008ff, 0x000000ff    ; 09cd8: v_and_b32_e32 v16, 0xff, v4
    dd 0x360a0aff, 0x00ff0000    ; 09ce0: v_and_b32_e32 v5, 0xff0000, v5
    dd 0xd6570002, 0x0409ff08, 0x00ff0000    ; 09ce8: v_and_or_b32 v2, v8, 0xff0000, v2
    dd 0x361414ff, 0x00ff0000    ; 09cf4: v_and_b32_e32 v10, 0xff0000, v10
    dd 0xd6570004, 0x040dff0b, 0x00ff0000    ; 09cfc: v_and_or_b32 v4, v11, 0xff0000, v3
    dd 0x36161aff, 0x00ff0000    ; 09d08: v_and_b32_e32 v11, 0xff0000, v13
    dd 0xd6570008, 0x0441ff0e, 0x00ff0000    ; 09d10: v_and_or_b32 v8, v14, 0xff0000, v16
    dd 0xd6570003, 0x0415ff09, 0x000000ff    ; 09d1c: v_and_or_b32 v3, v9, 0xff, v5
    dd 0xd6570005, 0x0429ff0c, 0x000000ff    ; 09d28: v_and_or_b32 v5, v12, 0xff, v10
    dd 0xbf870004    ; 09d34: s_delay_alu instid0(VALU_DEP_4)
    dd 0xd6570009, 0x042dff0f, 0x000000ff    ; 09d38: v_and_or_b32 v9, v15, 0xff, v11
    dd 0xbf881f9f    ; 09d44: s_wait_alu depctr_va_vdst(1)
    dd 0xdb7c7400, 0x00000207    ; 09d48: ds_store_b128 v7, v[2:5] offset:29696
    dd 0xbf880f9f    ; 09d50: s_wait_alu depctr_va_vdst(0)
    dd 0xd9347410, 0x00000807    ; 09d54: ds_store_b64 v7, v[8:9] offset:29712
    dd 0x8c7e037e    ; 09d5c: s_or_b32 exec_lo, exec_lo, s3
    dd 0xbe822005    ; 09d60: s_and_saveexec_b32 s2, s5
    dd 0xbfa50017    ; 09d64: s_cbranch_execz 23
    dd 0xbfc00000    ; 09d68: s_wait_loadcnt 0x0
    dd 0xbf88ff83    ; 09d6c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf455088, 0x00010090, 0x03000102    ; 09d70: v_dual_lshlrev_b32 v2, 8, v1 :: v_dual_lshrrev_b32 v3, 16, v1
    dd 0xbe8300ff, 0x000000ff    ; 09d7c: s_mov_b32 s3, 0xff
    dd 0xbf870099    ; 09d84: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf552088, 0x00010003, 0x01400104    ; 09d88: v_dual_lshrrev_b32 v4, 8, v1 :: v_dual_bitop2_b32 v1, s3, v1 bitop3:0x40
    dd 0x360808ff, 0x00ff0000    ; 09d94: v_and_b32_e32 v4, 0xff0000, v4
    dd 0xbf870112    ; 09d9c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd6570001, 0x0405ff02, 0x00ff0000    ; 09da0: v_and_or_b32 v1, v2, 0xff0000, v1
    dd 0xd6570002, 0x0411ff03, 0x000000ff    ; 09dac: v_and_or_b32 v2, v3, 0xff, v4
    dd 0xbf880f9f    ; 09db8: s_wait_alu depctr_va_vdst(0)
    dd 0xd8380706, 0x00020106    ; 09dbc: ds_store_2addr_b32 v6, v1, v2 offset0:6 offset1:7
    dd 0x8c7e027e    ; 09dc4: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbfc60000    ; 09dc8: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 09dcc: s_barrier_signal -1
    dd 0x8502813d    ; 09dd0: s_lshr_b32 s2, s61, 1
    dd 0xbf94ffff    ; 09dd4: s_barrier_wait 0xffff
    dd 0xbe8c007e    ; 09dd8: s_mov_b32 s12, exec_lo
    dd 0x7d980002    ; 09ddc: v_cmpx_gt_u32_e32 s2, v0
    dd 0xbfa500ad    ; 09de0: s_cbranch_execz 173
    dd 0xbf02803c    ; 09de4: s_cmp_gt_i32 s60, 0
    dd 0xbf88ff83    ; 09de8: s_wait_alu depctr_vm_vsrc(0)
    dd 0x30020082    ; 09dec: v_lshlrev_b32_e32 v1, 2, v0
    dd 0x980280c1    ; 09df0: s_cselect_b32 s2, -1, 0
    dd 0x8b6a467e    ; 09df4: s_and_b32 vcc_lo, exec_lo, s70
    dd 0xbfa3004e    ; 09df8: s_cbranch_vccz 78
    dd 0x8b027e02    ; 09dfc: s_and_b32 s2, s2, exec_lo
    dd 0xbfa10081    ; 09e00: s_cbranch_scc0 129
    dd 0x810dc742    ; 09e04: s_add_co_i32 s13, s66, -7
    dd 0x810ec642    ; 09e08: s_add_co_i32 s14, s66, -6
    dd 0x810fc542    ; 09e0c: s_add_co_i32 s15, s66, -5
    dd 0x8110c442    ; 09e10: s_add_co_i32 s16, s66, -4
    dd 0x8111c342    ; 09e14: s_add_co_i32 s17, s66, -3
    dd 0x8112c242    ; 09e18: s_add_co_i32 s18, s66, -2
    dd 0xbfc00000    ; 09e1c: s_wait_loadcnt 0x0
    dd 0x7e080280    ; 09e20: v_mov_b32_e32 v4, 0
    dd 0x8113c142    ; 09e24: s_add_co_i32 s19, s66, -1
    dd 0x7e040280    ; 09e28: v_mov_b32_e32 v2, 0
    dd 0xbe940080    ; 09e2c: s_mov_b32 s20, 0
    dd 0x7e060301    ; 09e30: v_mov_b32_e32 v3, v1
    dd 0xbf061442    ; 09e34: s_cmp_eq_u32 s66, s20
    dd 0xbf880f9f    ; 09e38: s_wait_alu depctr_va_vdst(0)
    dd 0xd8e07774, 0x06000003    ; 09e3c: ds_load_2addr_stride64_b32 v[6:7], v3 offset0:116 offset1:119
    dd 0x986a80c1    ; 09e44: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf061413    ; 09e48: s_cmp_eq_u32 s19, s20
    dd 0x02180504    ; 09e4c: v_cndmask_b32_e32 v12, v4, v2, vcc_lo
    dd 0x986a80c1    ; 09e50: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf061412    ; 09e54: s_cmp_eq_u32 s18, s20
    dd 0xbf880f9f    ; 09e58: s_wait_alu depctr_va_vdst(0)
    dd 0xd8e07d7a, 0x04000003    ; 09e5c: ds_load_2addr_stride64_b32 v[4:5], v3 offset0:122 offset1:125
    dd 0x980280c1    ; 09e64: s_cselect_b32 s2, -1, 0
    dd 0xbf061411    ; 09e68: s_cmp_eq_u32 s17, s20
    dd 0xd8e08380, 0x08000003    ; 09e6c: ds_load_2addr_stride64_b32 v[8:9], v3 offset0:128 offset1:131
    dd 0x980380c1    ; 09e74: s_cselect_b32 s3, -1, 0
    dd 0xbf061410    ; 09e78: s_cmp_eq_u32 s16, s20
    dd 0xd8e08986, 0x0a000003    ; 09e7c: ds_load_2addr_stride64_b32 v[10:11], v3 offset0:134 offset1:137
    dd 0xbf88ff83    ; 09e84: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a0606ff, 0x00001800    ; 09e88: v_add_nc_u32_e32 v3, 0x1800, v3
    dd 0x980480c1    ; 09e90: s_cselect_b32 s4, -1, 0
    dd 0xbf06140f    ; 09e94: s_cmp_eq_u32 s15, s20
    dd 0x980580c1    ; 09e98: s_cselect_b32 s5, -1, 0
    dd 0xbf06140e    ; 09e9c: s_cmp_eq_u32 s14, s20
    dd 0xbfc60003    ; 09ea0: s_wait_dscnt 0x3
    dd 0x4a040506    ; 09ea4: v_add_nc_u32_e32 v2, v6, v2
    dd 0x980680c1    ; 09ea8: s_cselect_b32 s6, -1, 0
    dd 0xbf06140d    ; 09eac: s_cmp_eq_u32 s13, s20
    dd 0x980780c1    ; 09eb0: s_cselect_b32 s7, -1, 0
    dd 0xbf8704a1    ; 09eb4: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf25010c, 0x6a020107, 0x02000206    ; 09eb8: v_dual_cndmask_b32 v6, v12, v2, vcc_lo :: v_dual_add_nc_u32 v2, v7, v2
    dd 0x81148814    ; 09ec4: s_add_co_i32 s20, s20, 8
    dd 0xbf0a2114    ; 09ec8: s_cmp_lt_u32 s20, s33
    dd 0xbfc60002    ; 09ecc: s_wait_dscnt 0x2
    dd 0xbf870091    ; 09ed0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf250106, 0x02020104, 0x02000206    ; 09ed4: v_dual_cndmask_b32 v6, v6, v2, s2 :: v_dual_add_nc_u32 v2, v4, v2
    dd 0xcf250106, 0x03020105, 0x02000204    ; 09ee0: v_dual_cndmask_b32 v4, v6, v2, s3 :: v_dual_add_nc_u32 v2, v5, v2
    dd 0xbf8700b1    ; 09eec: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_1)
    dd 0xd5010004, 0x00120504    ; 09ef0: v_cndmask_b32_e64 v4, v4, v2, s4
    dd 0xbfc60001    ; 09ef8: s_wait_dscnt 0x1
    dd 0x4a040508    ; 09efc: v_add_nc_u32_e32 v2, v8, v2
    dd 0xcf250104, 0x05020109, 0x02000204    ; 09f00: v_dual_cndmask_b32 v4, v4, v2, s5 :: v_dual_add_nc_u32 v2, v9, v2
    dd 0xbfc60000    ; 09f0c: s_wait_dscnt 0x0
    dd 0xbf870091    ; 09f10: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf250104, 0x0602010a, 0x02000204    ; 09f14: v_dual_cndmask_b32 v4, v4, v2, s6 :: v_dual_add_nc_u32 v2, v10, v2
    dd 0xcf250104, 0x0702010b, 0x02000204    ; 09f20: v_dual_cndmask_b32 v4, v4, v2, s7 :: v_dual_add_nc_u32 v2, v11, v2
    dd 0xbfa2ffc1    ; 09f2c: s_cbranch_scc1 65473
    dd 0xbfa00039    ; 09f30: s_branch 57
    dd 0xbfc00000    ; 09f34: s_wait_loadcnt 0x0
    dd 0x7e040280    ; 09f38: v_mov_b32_e32 v2, 0
    dd 0x8b027e02    ; 09f3c: s_and_b32 s2, s2, exec_lo
    dd 0xbfa10038    ; 09f40: s_cbranch_scc0 56
    dd 0xbe820080    ; 09f44: s_mov_b32 s2, 0
    dd 0xbf8704a9    ; 09f48: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xd6350003, 0x0405fe02, 0x00000300    ; 09f4c: v_mad_u32 v3, s2, 0x300, v1
    dd 0x81028802    ; 09f58: s_add_co_i32 s2, s2, 8
    dd 0xbf0a2102    ; 09f5c: s_cmp_lt_u32 s2, s33
    dd 0xbf880f9f    ; 09f60: s_wait_alu depctr_va_vdst(0)
    dd 0xd8e07774, 0x04000003    ; 09f64: ds_load_2addr_stride64_b32 v[4:5], v3 offset0:116 offset1:119
    dd 0xd8e07d7a, 0x06000003    ; 09f6c: ds_load_2addr_stride64_b32 v[6:7], v3 offset0:122 offset1:125
    dd 0xd8e08380, 0x08000003    ; 09f74: ds_load_2addr_stride64_b32 v[8:9], v3 offset0:128 offset1:131
    dd 0xd8e08986, 0x0a000003    ; 09f7c: ds_load_2addr_stride64_b32 v[10:11], v3 offset0:134 offset1:137
    dd 0xbfc60003    ; 09f84: s_wait_dscnt 0x3
    dd 0x4a080504    ; 09f88: v_add_nc_u32_e32 v4, v4, v2
    dd 0xbf880f9f    ; 09f8c: s_wait_alu depctr_va_vdst(0)
    dd 0xd83c7774, 0x00040203    ; 09f90: ds_store_2addr_stride64_b32 v3, v2, v4 offset0:116 offset1:119
    dd 0xbf88ff83    ; 09f98: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a040905    ; 09f9c: v_add_nc_u32_e32 v2, v5, v4
    dd 0xbfc60003    ; 09fa0: s_wait_dscnt 0x3
    dd 0xbf870001    ; 09fa4: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4a080506    ; 09fa8: v_add_nc_u32_e32 v4, v6, v2
    dd 0xbf880f9f    ; 09fac: s_wait_alu depctr_va_vdst(0)
    dd 0xd83c7d7a, 0x00040203    ; 09fb0: ds_store_2addr_stride64_b32 v3, v2, v4 offset0:122 offset1:125
    dd 0xbf88ff83    ; 09fb8: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a040907    ; 09fbc: v_add_nc_u32_e32 v2, v7, v4
    dd 0xbfc60003    ; 09fc0: s_wait_dscnt 0x3
    dd 0xbf870001    ; 09fc4: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4a080508    ; 09fc8: v_add_nc_u32_e32 v4, v8, v2
    dd 0xbf880f9f    ; 09fcc: s_wait_alu depctr_va_vdst(0)
    dd 0xd83c8380, 0x00040203    ; 09fd0: ds_store_2addr_stride64_b32 v3, v2, v4 offset0:128 offset1:131
    dd 0xbf88ff83    ; 09fd8: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a040909    ; 09fdc: v_add_nc_u32_e32 v2, v9, v4
    dd 0xbfc60003    ; 09fe0: s_wait_dscnt 0x3
    dd 0xbf870001    ; 09fe4: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4a08050a    ; 09fe8: v_add_nc_u32_e32 v4, v10, v2
    dd 0xbf880f9f    ; 09fec: s_wait_alu depctr_va_vdst(0)
    dd 0xd83c8986, 0x00040203    ; 09ff0: ds_store_2addr_stride64_b32 v3, v2, v4 offset0:134 offset1:137
    dd 0xbf88ff83    ; 09ff8: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a04090b    ; 09ffc: v_add_nc_u32_e32 v2, v11, v4
    dd 0xbfa2ffd1    ; 0a000: s_cbranch_scc1 65489
    dd 0xbfa00007    ; 0a004: s_branch 7
    dd 0xbfc00000    ; 0a008: s_wait_loadcnt 0x0
    dd 0xcf208080, 0x00000080, 0x04000002    ; 0a00c: v_dual_mov_b32 v2, 0 :: v_dual_mov_b32 v4, 0
    dd 0xbf880f9f    ; 0a018: s_wait_alu depctr_va_vdst(0)
    dd 0xd8347400, 0x00000401    ; 0a01c: ds_store_b32 v1, v4 offset:29696
    dd 0xbe8200ff, 0x0000ffff    ; 0a024: s_mov_b32 s2, 0xffff
    dd 0xbf88ff83    ; 0a02c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf452082, 0x00000002, 0x03400201    ; 0a030: v_dual_lshlrev_b32 v1, 2, v0 :: v_dual_bitop2_b32 v3, s2, v2 bitop3:0x40
    dd 0xbe8200ff, 0x00013400    ; 0a03c: s_mov_b32 s2, 0x13400
    dd 0xbf870481    ; 0a044: s_delay_alu instid0(VALU_DEP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf552090, 0x00020002, 0x05540104    ; 0a048: v_dual_lshrrev_b32 v4, 16, v2 :: v_dual_bitop2_b32 v5, s2, v1 bitop3:0x54
    dd 0x4a0202ff, 0x00013700    ; 0a054: v_add_nc_u32_e32 v1, 0x13700, v1
    dd 0xbf8700d2    ; 0a05c: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_4) | instid1(VALU_DEP_1)
    dd 0xcf41008f, 0x0004008f, 0x03000304    ; 0a060: v_dual_add_nc_u32 v4, 15, v4 :: v_dual_add_nc_u32 v3, 15, v3
    dd 0xbf882f9f    ; 0a06c: s_wait_alu depctr_va_vdst(2)
    dd 0xd8340000, 0x00000205    ; 0a070: ds_store_b32 v5, v2
    dd 0xbf88ff83    ; 0a078: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf555084, 0x00040084, 0x03000302    ; 0a07c: v_dual_lshrrev_b32 v2, 4, v4 :: v_dual_lshrrev_b32 v3, 4, v3
    dd 0x7f063902    ; 0a088: v_mov_b16_e32 v3.h, v2.l
    dd 0xbf880f9f    ; 0a08c: s_wait_alu depctr_va_vdst(0)
    dd 0xd8340000, 0x00000301    ; 0a090: ds_store_b32 v1, v3
    dd 0x8c7e0c7e    ; 0a098: s_or_b32 exec_lo, exec_lo, s12
    dd 0xbfc60000    ; 0a09c: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 0a0a0: s_barrier_signal -1
    dd 0xbe870080    ; 0a0a4: s_mov_b32 s7, 0
    dd 0xbf068042    ; 0a0a8: s_cmp_eq_u32 s66, 0
    dd 0xbe8200c1    ; 0a0ac: s_mov_b32 s2, -1
    dd 0x980380c1    ; 0a0b0: s_cselect_b32 s3, -1, 0
    dd 0x8d04c146    ; 0a0b4: s_xor_b32 s4, s70, -1
    dd 0x8b6a1b7e    ; 0a0b8: s_and_b32 vcc_lo, exec_lo, s27
    dd 0x8c0c0403    ; 0a0bc: s_or_b32 s12, s3, s4
    dd 0xbf94ffff    ; 0a0c0: s_barrier_wait 0xffff
    dd 0xbfa402e3    ; 0a0c4: s_cbranch_vccnz 739
    dd 0x8b6a027e    ; 0a0c8: s_and_b32 vcc_lo, exec_lo, s2
    dd 0xbfa300b1    ; 0a0cc: s_cbranch_vccz 177
    dd 0xd44c0002, 0x020200a0    ; 0a0d0: v_cmp_gt_u32_e64 s2, 32, v0
    dd 0x8b6a477e    ; 0a0d8: s_and_b32 vcc_lo, exec_lo, s71
    dd 0xbfa407e5    ; 0a0dc: s_cbranch_vccnz 2021
    dd 0xbfa500ac    ; 0a0e0: s_cbranch_execz 172
    dd 0xbe862002    ; 0a0e4: s_and_saveexec_b32 s6, s2
    dd 0xbfa500a9    ; 0a0e8: s_cbranch_execz 169
    dd 0xbf88ff83    ; 0a0ec: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd60b0001, 0x03fd3100, 0x00013700    ; 0a0f0: v_mad_u32_u24 v1, v0, 24, 0x13700
    dd 0xbfc00000    ; 0a0fc: s_wait_loadcnt 0x0
    dd 0x30040082    ; 0a100: v_lshlrev_b32_e32 v2, 2, v0
    dd 0x7c920081    ; 0a104: v_cmp_lt_u32_e32 vcc_lo, 1, v0
    dd 0xd4490002, 0x02020083    ; 0a108: v_cmp_lt_u32_e64 s2, 3, v0
    dd 0xd4490003, 0x02020087    ; 0a110: v_cmp_lt_u32_e64 s3, 7, v0
    dd 0xd4490004, 0x0202008f    ; 0a118: v_cmp_lt_u32_e64 s4, 15, v0
    dd 0xd60b0008, 0x03fd3100, 0x00013a00    ; 0a120: v_mad_u32_u24 v8, v0, 24, 0x13a00
    dd 0xd44a0005, 0x0202009f    ; 0a12c: v_cmp_eq_u32_e64 s5, 31, v0
    dd 0x4a0604ff, 0x0000007c    ; 0a134: v_add_nc_u32_e32 v3, 0x7c, v2
    dd 0x4a0804ff, 0x00000078    ; 0a13c: v_add_nc_u32_e32 v4, 0x78, v2
    dd 0x4a0a04ff, 0x00000070    ; 0a144: v_add_nc_u32_e32 v5, 0x70, v2
    dd 0xbe8d00ff, 0x00000060    ; 0a14c: s_mov_b32 s13, 0x60
    dd 0xbf870249    ; 0a154: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_3) | instid1(VALU_DEP_4)
    dd 0xcf41200d, 0x000200c0, 0x09140206    ; 0a158: v_dual_add_nc_u32 v6, s13, v2 :: v_dual_bitop2_b32 v9, 64, v2 bitop3:0x14
    dd 0x361406ff, 0x0000007c    ; 0a164: v_and_b32_e32 v10, 0x7c, v3
    dd 0x361608ff, 0x0000007c    ; 0a16c: v_and_b32_e32 v11, 0x7c, v4
    dd 0x36180aff, 0x0000007c    ; 0a174: v_and_b32_e32 v12, 0x7c, v5
    dd 0x361a0cff, 0x0000007c    ; 0a17c: v_and_b32_e32 v13, 0x7c, v6
    dd 0xbf881f9f    ; 0a184: s_wait_alu depctr_va_vdst(1)
    dd 0xd9dc0100, 0x02000001    ; 0a188: ds_load_2addr_b64 v[2:5], v1 offset1:1
    dd 0xbf880f9f    ; 0a190: s_wait_alu depctr_va_vdst(0)
    dd 0xd9d80010, 0x06000001    ; 0a194: ds_load_b64 v[6:7], v1 offset:16
    dd 0x91077e07    ; 0a19c: s_and_not1_b32 s7, s7, exec_lo
    dd 0x8b050c05    ; 0a1a0: s_and_b32 s5, s5, s12
    dd 0xbf870009    ; 0a1a4: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8c070507    ; 0a1a8: s_or_b32 s7, s7, s5
    dd 0xbfc60001    ; 0a1ac: s_wait_dscnt 0x1
    dd 0xbf88ff83    ; 0a1b0: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf555090, 0x00020090, 0x0e000301    ; 0a1b4: v_dual_lshrrev_b32 v1, 16, v2 :: v_dual_lshrrev_b32 v14, 16, v3
    dd 0xcf555090, 0x00040090, 0x1000050f    ; 0a1c0: v_dual_lshrrev_b32 v15, 16, v4 :: v_dual_lshrrev_b32 v16, 16, v5
    dd 0x362204ff, 0x0000ffff    ; 0a1cc: v_and_b32_e32 v17, 0xffff, v2
    dd 0x360606ff, 0x0000ffff    ; 0a1d4: v_and_b32_e32 v3, 0xffff, v3
    dd 0x360808ff, 0x0000ffff    ; 0a1dc: v_and_b32_e32 v4, 0xffff, v4
    dd 0xbe8500ff, 0x0000ffff    ; 0a1e4: s_mov_b32 s5, 0xffff
    dd 0xbfc60000    ; 0a1ec: s_wait_dscnt 0x0
    dd 0xcf552090, 0x00060005, 0x05400512    ; 0a1f0: v_dual_lshrrev_b32 v18, 16, v6 :: v_dual_bitop2_b32 v5, s5, v5 bitop3:0x40
    dd 0xbe8500ff, 0x0000ffff    ; 0a1fc: s_mov_b32 s5, 0xffff
    dd 0xbf8704a9    ; 0a204: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf552090, 0x00070005, 0x06400613    ; 0a208: v_dual_lshrrev_b32 v19, 16, v7 :: v_dual_bitop2_b32 v6, s5, v6 bitop3:0x40
    dd 0xbe8500ff, 0x0000ffff    ; 0a214: s_mov_b32 s5, 0xffff
    dd 0xcf412101, 0x00110005, 0x07400711    ; 0a21c: v_dual_add_nc_u32 v17, v1, v17 :: v_dual_bitop2_b32 v7, s5, v7 bitop3:0x40
    dd 0xbf870091    ; 0a228: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a060711    ; 0a22c: v_add_nc_u32_e32 v3, v17, v3
    dd 0x4a1c1d03    ; 0a230: v_add_nc_u32_e32 v14, v3, v14
    dd 0xbf870091    ; 0a234: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a08090e    ; 0a238: v_add_nc_u32_e32 v4, v14, v4
    dd 0x4a1e1f04    ; 0a23c: v_add_nc_u32_e32 v15, v4, v15
    dd 0xbf870091    ; 0a240: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a0a0b0f    ; 0a244: v_add_nc_u32_e32 v5, v15, v5
    dd 0x4a202105    ; 0a248: v_add_nc_u32_e32 v16, v5, v16
    dd 0xbf870091    ; 0a24c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a0c0d10    ; 0a250: v_add_nc_u32_e32 v6, v16, v6
    dd 0x4a242506    ; 0a254: v_add_nc_u32_e32 v18, v6, v18
    dd 0xbf870091    ; 0a258: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a0e0f12    ; 0a25c: v_add_nc_u32_e32 v7, v18, v7
    dd 0x4a262707    ; 0a260: v_add_nc_u32_e32 v19, v7, v19
    dd 0xbf880f9f    ; 0a264: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x0100130a    ; 0a268: ds_bpermute_b32 v1, v10, v19
    dd 0xbfc60000    ; 0a270: s_wait_dscnt 0x0
    dd 0xd5010001, 0x00010101    ; 0a274: v_cndmask_b32_e64 v1, v1, 0, s0
    dd 0xbf870001    ; 0a27c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4a022701    ; 0a280: v_add_nc_u32_e32 v1, v1, v19
    dd 0xbf880f83    ; 0a284: s_wait_alu depctr_va_vdst(0) depctr_vm_vsrc(0)
    dd 0xdacc0000, 0x0a00010b    ; 0a288: ds_bpermute_b32 v10, v11, v1
    dd 0xbfc60000    ; 0a290: s_wait_dscnt 0x0
    dd 0x02141480    ; 0a294: v_cndmask_b32_e32 v10, 0, v10, vcc_lo
    dd 0xbf88ff83    ; 0a298: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870001    ; 0a29c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4a02030a    ; 0a2a0: v_add_nc_u32_e32 v1, v10, v1
    dd 0xbf880f9f    ; 0a2a4: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x0a00010c    ; 0a2a8: ds_bpermute_b32 v10, v12, v1
    dd 0xbfc60000    ; 0a2b0: s_wait_dscnt 0x0
    dd 0xd501000a, 0x000a1480    ; 0a2b4: v_cndmask_b32_e64 v10, 0, v10, s2
    dd 0xbf88ff83    ; 0a2bc: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870001    ; 0a2c0: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4a02030a    ; 0a2c4: v_add_nc_u32_e32 v1, v10, v1
    dd 0xbf880f9f    ; 0a2c8: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x0a00010d    ; 0a2cc: ds_bpermute_b32 v10, v13, v1
    dd 0xbfc60000    ; 0a2d4: s_wait_dscnt 0x0
    dd 0xd501000a, 0x000e1480    ; 0a2d8: v_cndmask_b32_e64 v10, 0, v10, s3
    dd 0xbf88ff83    ; 0a2e0: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870001    ; 0a2e4: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4a02030a    ; 0a2e8: v_add_nc_u32_e32 v1, v10, v1
    dd 0xbf880f9f    ; 0a2ec: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x09000109    ; 0a2f0: ds_bpermute_b32 v9, v9, v1
    dd 0xbfc60000    ; 0a2f8: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 0a2fc: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd5010009, 0x00121280    ; 0a300: v_cndmask_b32_e64 v9, 0, v9, s4
    dd 0xbf870091    ; 0a308: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a020309    ; 0a30c: v_add_nc_u32_e32 v1, v9, v1
    dd 0x4c122701    ; 0a310: v_sub_nc_u32_e32 v9, v1, v19
    dd 0xbf870111    ; 0a314: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd7034002, 0x02021302    ; 0a318: v_add_nc_u16 v2.h, v2.l, v9.l op_sel:[0,0,1]
    dd 0xcf410109, 0x00110109, 0x0300030a    ; 0a320: v_dual_add_nc_u32 v10, v9, v17 :: v_dual_add_nc_u32 v3, v9, v3
    dd 0xcf410109, 0x000e0109, 0x0400040b    ; 0a32c: v_dual_add_nc_u32 v11, v9, v14 :: v_dual_add_nc_u32 v4, v9, v4
    dd 0x4a181f09    ; 0a338: v_add_nc_u32_e32 v12, v9, v15
    dd 0x7e043909    ; 0a33c: v_mov_b16_e32 v2.l, v9.l
    dd 0x4a0a0b09    ; 0a340: v_add_nc_u32_e32 v5, v9, v5
    dd 0x7f143903    ; 0a344: v_mov_b16_e32 v10.h, v3.l
    dd 0x4a062109    ; 0a348: v_add_nc_u32_e32 v3, v9, v16
    dd 0x7f163904    ; 0a34c: v_mov_b16_e32 v11.h, v4.l
    dd 0x4a080d09    ; 0a350: v_add_nc_u32_e32 v4, v9, v6
    dd 0x7f183905    ; 0a354: v_mov_b16_e32 v12.h, v5.l
    dd 0xcf410109, 0x00120109, 0x06000705    ; 0a358: v_dual_add_nc_u32 v5, v9, v18 :: v_dual_add_nc_u32 v6, v9, v7
    dd 0xbf883f9f    ; 0a364: s_wait_alu depctr_va_vdst(3)
    dd 0xd8380201, 0x000b0a08    ; 0a368: ds_store_2addr_b32 v8, v10, v11 offset0:1 offset1:2
    dd 0x7f063904    ; 0a370: v_mov_b16_e32 v3.h, v4.l
    dd 0x7f0a3906    ; 0a374: v_mov_b16_e32 v5.h, v6.l
    dd 0xbf881f9f    ; 0a378: s_wait_alu depctr_va_vdst(1)
    dd 0xd8380403, 0x00030c08    ; 0a37c: ds_store_2addr_b32 v8, v12, v3 offset0:3 offset1:4
    dd 0xbf880f9f    ; 0a384: s_wait_alu depctr_va_vdst(0)
    dd 0xd8380500, 0x00050208    ; 0a388: ds_store_2addr_b32 v8, v2, v5 offset1:5
    dd 0x8c7e067e    ; 0a390: s_or_b32 exec_lo, exec_lo, s6
    dd 0xbe822007    ; 0a394: s_and_saveexec_b32 s2, s7
    dd 0xbfa50009    ; 0a398: s_cbranch_execz 9
    dd 0xbfc00000    ; 0a39c: s_wait_loadcnt 0x0
    dd 0xbf88ff83    ; 0a3a0: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e040280    ; 0a3a4: v_mov_b32_e32 v2, 0
    dd 0x7c9c023f    ; 0a3a8: v_cmp_ge_u32_e32 vcc_lo, s63, v1
    dd 0x020202c1    ; 0a3ac: v_cndmask_b32_e32 v1, -1, v1, vcc_lo
    dd 0xbf880f9f    ; 0a3b0: s_wait_alu depctr_va_vdst(0)
    dd 0xee068040, 0x00800000, 0x00000002    ; 0a3b4: global_store_b32 v2, v1, s[64:65]
    dd 0xbfc50000    ; 0a3c0: s_wait_xcnt 0x0
    dd 0x8c7e027e    ; 0a3c4: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbfc60000    ; 0a3c8: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 0a3cc: s_barrier_signal -1
    dd 0x8405813d    ; 0a3d0: s_lshl_b32 s5, s61, 1
    dd 0xbf870009    ; 0a3d4: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8104ff05, 0x000139fe    ; 0a3d8: s_add_co_i32 s4, s5, 0x139fe
    dd 0x8105ff05, 0x000136fe    ; 0a3e0: s_add_co_i32 s5, s5, 0x136fe
    dd 0xbfc00000    ; 0a3e8: s_wait_loadcnt 0x0
    dd 0xbf88ff83    ; 0a3ec: s_wait_alu depctr_vm_vsrc(0)
    dd 0xca100004, 0x01020005    ; 0a3f0: v_dual_mov_b32 v1, s4 :: v_dual_mov_b32 v2, s5
    dd 0xbf94ffff    ; 0a3f8: s_barrier_wait 0xffff
    dd 0xbf880f9f    ; 0a3fc: s_wait_alu depctr_va_vdst(0)
    dd 0xd8f00000, 0x02000002    ; 0a400: ds_load_u16 v2, v2
    dd 0xd8f00000, 0x01000001    ; 0a408: ds_load_u16 v1, v1
    dd 0xbfc60001    ; 0a410: s_wait_dscnt 0x1
    dd 0x7e040502    ; 0a414: v_readfirstlane_b32 s2, v2
    dd 0xbfc60000    ; 0a418: s_wait_dscnt 0x0
    dd 0x7e060501    ; 0a41c: v_readfirstlane_b32 s3, v1
    dd 0x81020302    ; 0a420: s_add_co_i32 s2, s2, s3
    dd 0xbf870009    ; 0a424: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbf083f02    ; 0a428: s_cmp_gt_u32 s2, s63
    dd 0x980380c1    ; 0a42c: s_cselect_b32 s3, -1, 0
    dd 0x8b067e46    ; 0a430: s_and_b32 s6, s70, exec_lo
    dd 0xbfa10223    ; 0a434: s_cbranch_scc0 547
    dd 0x8f000301    ; 0a438: s_nor_b32 s0, s1, s3
    dd 0xbf870009    ; 0a43c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe812000    ; 0a440: s_and_saveexec_b32 s1, s0
    dd 0xbfa508ba    ; 0a444: s_cbranch_execz 2234
    dd 0xd635000e, 0x04007c22    ; 0a448: v_mad_u32 v14, s34, s62, v0
    dd 0x8100ff3e, 0x0001ffff    ; 0a450: s_add_co_i32 s0, s62, 0x1ffff
    dd 0xbe81653e    ; 0a458: s_cvt_f32_u32 s1, s62
    dd 0x81823e80    ; 0a45c: s_sub_co_i32 s2, 0, s62
    dd 0xca220080, 0x03000082    ; 0a460: v_dual_mov_b32 v3, 0 :: v_dual_lshlrev_b32 v0, 2, v0
    dd 0xbf8700a9    ; 0a468: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd6840001, 0x02010001    ; 0a46c: v_s_rcp_f32 s1, s1
    dd 0xbf88ff83    ; 0a474: s_wait_alu depctr_vm_vsrc(0)
    dd 0x380200ff, 0x00011c00    ; 0a478: v_or_b32_e32 v1, 0x11c00, v0
    dd 0x4a0400ff, 0x00011f00    ; 0a480: v_add_nc_u32_e32 v2, 0x11f00, v0
    dd 0x4a0800ff, 0x00011d80    ; 0a488: v_add_nc_u32_e32 v4, 0x11d80, v0
    dd 0xbf870005    ; 0a490: s_delay_alu instid0(TRANS32_DEP_1)
    dd 0xa201ff01, 0x4f7ffffe    ; 0a494: s_mul_f32 s1, s1, 0x4f7ffffe
    dd 0xbf880f9f    ; 0a49c: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d80000, 0x00000001    ; 0a4a0: ds_load_b32 v0, v1
    dd 0xd8d80000, 0x02000002    ; 0a4a8: ds_load_b32 v2, v2
    dd 0xd8d80000, 0x0f000004    ; 0a4b0: ds_load_b32 v15, v4
    dd 0xbe816701    ; 0a4b8: s_cvt_u32_f32 s1, s1
    dd 0xbf87049b    ; 0a4bc: s_delay_alu instid0(SALU_CYCLE_3) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x96020102    ; 0a4c0: s_mul_i32 s2, s2, s1
    dd 0x96820201    ; 0a4c4: s_mul_hi_u32 s2, s1, s2
    dd 0xbf870499    ; 0a4c8: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x81010201    ; 0a4cc: s_add_co_i32 s1, s1, s2
    dd 0x96810100    ; 0a4d0: s_mul_hi_u32 s1, s0, s1
    dd 0xbf8704b9    ; 0a4d4: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0x96023e01    ; 0a4d8: s_mul_i32 s2, s1, s62
    dd 0x81038101    ; 0a4dc: s_add_co_i32 s3, s1, 1
    dd 0x81800200    ; 0a4e0: s_sub_co_i32 s0, s0, s2
    dd 0x81823e00    ; 0a4e4: s_sub_co_i32 s2, s0, s62
    dd 0xbfc60002    ; 0a4e8: s_wait_dscnt 0x2
    dd 0xbf88ff8b    ; 0a4ec: s_wait_alu depctr_vm_vsrc(2)
    dd 0x30020081    ; 0a4f0: v_lshlrev_b32_e32 v1, 1, v0
    dd 0xbf093e00    ; 0a4f4: s_cmp_ge_u32 s0, s62
    dd 0x98010103    ; 0a4f8: s_cselect_b32 s1, s3, s1
    dd 0x98000002    ; 0a4fc: s_cselect_b32 s0, s2, s0
    dd 0xbf88ff83    ; 0a500: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a0802ff, 0x00013a00    ; 0a504: v_add_nc_u32_e32 v4, 0x13a00, v1
    dd 0xbf881f9f    ; 0a50c: s_wait_alu depctr_va_vdst(1)
    dd 0xd8f07400, 0x05000001    ; 0a510: ds_load_u16 v5, v1 offset:29696
    dd 0x81028101    ; 0a518: s_add_co_i32 s2, s1, 1
    dd 0xbf093e00    ; 0a51c: s_cmp_ge_u32 s0, s62
    dd 0xbf880f9f    ; 0a520: s_wait_alu depctr_va_vdst(0)
    dd 0xd8f00000, 0x06000004    ; 0a524: ds_load_u16 v6, v4
    dd 0x98000102    ; 0a52c: s_cselect_b32 s0, s2, s1
    dd 0xbf88ff83    ; 0a530: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd72c0004, 0x02021c00    ; 0a534: v_mul_lo_u32 v4, s0, v14
    dd 0xbfc60001    ; 0a53c: s_wait_dscnt 0x1
    dd 0xbf870091    ; 0a540: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf550091, 0x00040102, 0x05000504    ; 0a544: v_dual_lshrrev_b32 v4, 17, v4 :: v_dual_add_nc_u32 v5, v2, v5
    dd 0xcf552084, 0x0005008f, 0x10400502    ; 0a550: v_dual_lshrrev_b32 v2, 4, v5 :: v_dual_bitop2_b32 v16, 15, v5 bitop3:0x40
    dd 0xbfc60000    ; 0a55c: s_wait_dscnt 0x0
    dd 0xbf870091    ; 0a560: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a040d02    ; 0a564: v_add_nc_u32_e32 v2, v2, v6
    dd 0xd6fa000c, 0x00e9ff02, 0x000000d0    ; 0a568: v_mad_nc_u64_u32 v[12:13], v2, 0xd0, s[58:59]
    dd 0xbe84007e    ; 0a574: s_mov_b32 s4, exec_lo
    dd 0x7d942080    ; 0a578: v_cmpx_eq_u32_e32 0, v16
    dd 0xbfa5006f    ; 0a57c: s_cbranch_execz 111
    dd 0x4a0202ff, 0x00013400    ; 0a580: v_add_nc_u32_e32 v1, 0x13400, v1
    dd 0xbf880f9f    ; 0a588: s_wait_alu depctr_va_vdst(0)
    dd 0xd8f00000, 0x01000001    ; 0a58c: ds_load_u16 v1, v1
    dd 0xbfc60000    ; 0a594: s_wait_dscnt 0x0
    dd 0x4c100b01    ; 0a598: v_sub_nc_u32_e32 v8, v1, v5
    dd 0xbf870001    ; 0a59c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7c981090    ; 0a5a0: v_cmp_gt_u32_e32 vcc_lo, 16, v8
    dd 0xbf88ff83    ; 0a5a4: s_wait_alu depctr_vm_vsrc(0)
    dd 0x26021090    ; 0a5a8: v_min_u32_e32 v1, 16, v8
    dd 0xbf880f9f    ; 0a5ac: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x00000000, 0x0000000c    ; 0a5b0: global_store_b128 v[12:13], v[0:3], off
    dd 0xbfc50000    ; 0a5bc: s_wait_xcnt 0x0
    dd 0x8b7e6a7e    ; 0a5c0: s_and_b32 exec_lo, exec_lo, vcc_lo
    dd 0xbfa5005d    ; 0a5c4: s_cbranch_execz 93
    dd 0xbf88ff83    ; 0a5c8: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a000283    ; 0a5cc: v_add_nc_u32_e32 v0, 3, v1
    dd 0xbf8700a1    ; 0a5d0: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x3612009c    ; 0a5d4: v_and_b32_e32 v9, 28, v0
    dd 0xbe80007e    ; 0a5d8: s_mov_b32 s0, exec_lo
    dd 0x7d980309    ; 0a5dc: v_cmpx_gt_u32_e32 v9, v1
    dd 0xbfa50022    ; 0a5e0: s_cbranch_execz 34
    dd 0x4c0a0309    ; 0a5e4: v_sub_nc_u32_e32 v5, v9, v1
    dd 0x7c981090    ; 0a5e8: v_cmp_gt_u32_e32 vcc_lo, 16, v8
    dd 0x7e020280    ; 0a5ec: v_mov_b32_e32 v1, 0
    dd 0xbe810080    ; 0a5f0: s_mov_b32 s1, 0
    dd 0x02001090    ; 0a5f4: v_cndmask_b32_e32 v0, 16, v8, vcc_lo
    dd 0xbf870091    ; 0a5f8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x30000082    ; 0a5fc: v_lshlrev_b32_e32 v0, 2, v0
    dd 0xd6fa0006, 0x0401ff02, 0x000000d0    ; 0a600: v_mad_nc_u64_u32 v[6:7], v2, 0xd0, v[0:1]
    dd 0xbf870091    ; 0a60c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x500c0c3a    ; 0a610: v_add_nc_u64_e32 v[6:7], s[58:59], v[6:7]
    dd 0x500c0cff, 0x00000050    ; 0a614: v_add_nc_u64_e32 v[6:7], 0x50, v[6:7]
    dd 0xbf880f9f    ; 0a61c: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850002    ; 0a620: s_clause 0x2
    dd 0xee06807c, 0x02000000, 0xffffc006    ; 0a624: global_store_b32 v[6:7], v4, off offset:-64
    dd 0xee06807c, 0x00800000, 0x00000006    ; 0a630: global_store_b32 v[6:7], v1, off
    dd 0xee06807c, 0x00800000, 0x00004006    ; 0a63c: global_store_b32 v[6:7], v1, off offset:64
    dd 0xbfc50000    ; 0a648: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 0a64c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x500c0c84    ; 0a650: v_add_nc_u64_e32 v[6:7], 4, v[6:7]
    dd 0x4a0a0ac1    ; 0a654: v_add_nc_u32_e32 v5, -1, v5
    dd 0xbf8704a1    ; 0a658: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x7c940a80    ; 0a65c: v_cmp_eq_u32_e32 vcc_lo, 0, v5
    dd 0x8c01016a    ; 0a660: s_or_b32 s1, vcc_lo, s1
    dd 0x917e017e    ; 0a664: s_and_not1_b32 exec_lo, exec_lo, s1
    dd 0xbfa6ffec    ; 0a668: s_cbranch_execnz 65516
    dd 0x8c7e007e    ; 0a66c: s_or_b32 exec_lo, exec_lo, s0
    dd 0x7c981290    ; 0a670: v_cmp_gt_u32_e32 vcc_lo, 16, v9
    dd 0x8b7e6a7e    ; 0a674: s_and_b32 exec_lo, exec_lo, vcc_lo
    dd 0xbfa50030    ; 0a678: s_cbranch_execz 48
    dd 0xcf210104, 0x000000c4, 0x11000905    ; 0a67c: v_dual_mov_b32 v5, v4 :: v_dual_add_nc_u32 v17, -4, v9
    dd 0x7e0c0304    ; 0a688: v_mov_b32_e32 v6, v4
    dd 0x7c981090    ; 0a68c: v_cmp_gt_u32_e32 vcc_lo, 16, v8
    dd 0xcf208104, 0x00000080, 0x01000007    ; 0a690: v_dual_mov_b32 v7, v4 :: v_dual_mov_b32 v1, 0
    dd 0xbe800080    ; 0a69c: s_mov_b32 s0, 0
    dd 0xbf8704c9    ; 0a6a0: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_3) | instid1(SALU_CYCLE_1)
    dd 0xbe810000    ; 0a6a4: s_mov_b32 s1, s0
    dd 0x02001090    ; 0a6a8: v_cndmask_b32_e32 v0, 16, v8, vcc_lo
    dd 0xbe820000    ; 0a6ac: s_mov_b32 s2, s0
    dd 0xbe830000    ; 0a6b0: s_mov_b32 s3, s0
    dd 0x7e143a02    ; 0a6b4: v_mov_b64_e32 v[10:11], s[2:3]
    dd 0x7e103a00    ; 0a6b8: v_mov_b64_e32 v[8:9], s[0:1]
    dd 0xd6460000, 0x02310500    ; 0a6bc: v_lshl_add_u32 v0, v0, 2, 12
    dd 0xbf870091    ; 0a6c4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x360000ff, 0x000000f0    ; 0a6c8: v_and_b32_e32 v0, 0xf0, v0
    dd 0xd6fa0000, 0x0401ff02, 0x000000d0    ; 0a6d0: v_mad_nc_u64_u32 v[0:1], v2, 0xd0, v[0:1]
    dd 0xbf870091    ; 0a6dc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x5000003a    ; 0a6e0: v_add_nc_u64_e32 v[0:1], s[58:59], v[0:1]
    dd 0x500000ff, 0x00000050    ; 0a6e4: v_add_nc_u64_e32 v[0:1], 0x50, v[0:1]
    dd 0xbf880f9f    ; 0a6ec: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850002    ; 0a6f0: s_clause 0x2
    dd 0xee07407c, 0x02000000, 0xffffc000    ; 0a6f4: global_store_b128 v[0:1], v[4:7], off offset:-64
    dd 0xee07407c, 0x04000000, 0x00000000    ; 0a700: global_store_b128 v[0:1], v[8:11], off
    dd 0xee07407c, 0x04000000, 0x00004000    ; 0a70c: global_store_b128 v[0:1], v[8:11], off offset:64
    dd 0xbfc50000    ; 0a718: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 0a71c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x50000090    ; 0a720: v_add_nc_u64_e32 v[0:1], 16, v[0:1]
    dd 0x4a222284    ; 0a724: v_add_nc_u32_e32 v17, 4, v17
    dd 0xbf8704a1    ; 0a728: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x7c92228b    ; 0a72c: v_cmp_lt_u32_e32 vcc_lo, 11, v17
    dd 0x8c00006a    ; 0a730: s_or_b32 s0, vcc_lo, s0
    dd 0x917e007e    ; 0a734: s_and_not1_b32 exec_lo, exec_lo, s0
    dd 0xbfa6ffec    ; 0a738: s_cbranch_execnz 65516
    dd 0x8c7e047e    ; 0a73c: s_or_b32 exec_lo, exec_lo, s4
    dd 0xbf88ff83    ; 0a740: s_wait_alu depctr_vm_vsrc(0)
    dd 0x30042082    ; 0a744: v_lshlrev_b32_e32 v2, 2, v16
    dd 0xbf870001    ; 0a748: s_delay_alu instid0(VALU_DEP_1)
    dd 0x5000050c    ; 0a74c: v_add_nc_u64_e32 v[0:1], v[12:13], v[2:3]
    dd 0xbf880f9f    ; 0a750: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850002    ; 0a754: s_clause 0x2
    dd 0xee06807c, 0x02000000, 0x00001000    ; 0a758: global_store_b32 v[0:1], v4, off offset:16
    dd 0xee06807c, 0x07800000, 0x00005000    ; 0a764: global_store_b32 v[0:1], v15, off offset:80
    dd 0xee06807c, 0x07000000, 0x00009000    ; 0a770: global_store_b32 v[0:1], v14, off offset:144
    dd 0xbfb60003    ; 0a77c: s_sendmsg sendmsg(MSG_DEALLOC_VGPRS)
    dd 0xbfb00000    ; 0a780: s_endpgm
    dd 0xbe804ec1    ; 0a784: s_barrier_signal -1
    dd 0xbf94ffff    ; 0a788: s_barrier_wait 0xffff
    dd 0xbe92007e    ; 0a78c: s_mov_b32 s18, exec_lo
    dd 0x7d880048    ; 0a790: v_cmpx_gt_i32_e32 s72, v0
    dd 0xbfa50635    ; 0a794: s_cbranch_execz 1589
    dd 0xbf88ff83    ; 0a798: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf408022, 0x00000080, 0x10000002    ; 0a79c: v_dual_add_nc_u32 v2, s34, v0 :: v_dual_mov_b32 v16, 0
    dd 0x7e220280    ; 0a7a8: v_mov_b32_e32 v17, 0
    dd 0xbe950080    ; 0a7ac: s_mov_b32 s21, 0
    dd 0xbf870002    ; 0a7b0: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd6fa000e, 0x02007b02    ; 0a7b4: v_mad_nc_u64_u32 v[14:15], v2, s61, 0
    dd 0xbe940015    ; 0a7bc: s_mov_b32 s20, s21
    dd 0xbe960015    ; 0a7c0: s_mov_b32 s22, s21
    dd 0xbe970015    ; 0a7c4: s_mov_b32 s23, s21
    dd 0xbe980015    ; 0a7c8: s_mov_b32 s24, s21
    dd 0xbe990015    ; 0a7cc: s_mov_b32 s25, s21
    dd 0x3410049f    ; 0a7d0: v_ashrrev_i32_e32 v8, 31, v2
    dd 0x7e043a14    ; 0a7d4: v_mov_b64_e32 v[2:3], s[20:21]
    dd 0x7e083a16    ; 0a7d8: v_mov_b64_e32 v[4:5], s[22:23]
    dd 0x7e0c3a18    ; 0a7dc: v_mov_b64_e32 v[6:7], s[24:25]
    dd 0xbf870114    ; 0a7e0: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd635000f, 0x043c7b08    ; 0a7e4: v_mad_u32 v15, v8, s61, v15
    dd 0x7e183b06    ; 0a7ec: v_mov_b64_e32 v[12:13], v[6:7]
    dd 0xbf870224    ; 0a7f0: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0x7e143b04    ; 0a7f4: v_mov_b64_e32 v[10:11], v[4:5]
    dd 0x7e103b02    ; 0a7f8: v_mov_b64_e32 v[8:9], v[2:3]
    dd 0xd652000e, 0x00c9050e    ; 0a7fc: v_lshl_add_u64 v[14:15], v[14:15], 2, s[50:51]
    dd 0xbfa0002a    ; 0a804: s_branch 42
    dd 0x8c7e167e    ; 0a808: s_or_b32 exec_lo, exec_lo, s22
    dd 0xd5010014, 0x01a90280    ; 0a80c: v_cndmask_b32_e64 v20, 0, 1, vcc_lo
    dd 0x7c942685    ; 0a814: v_cmp_eq_u32_e32 vcc_lo, 5, v19
    dd 0xd44a0001, 0x02022684    ; 0a818: v_cmp_eq_u32_e64 s1, 4, v19
    dd 0xd44a0002, 0x02022683    ; 0a820: v_cmp_eq_u32_e64 s2, 3, v19
    dd 0xd44a0003, 0x02022682    ; 0a828: v_cmp_eq_u32_e64 s3, 2, v19
    dd 0xd44a0004, 0x02022681    ; 0a830: v_cmp_eq_u32_e64 s4, 1, v19
    dd 0xd44a0005, 0x02022680    ; 0a838: v_cmp_eq_u32_e64 s5, 0, v19
    dd 0x4a262911    ; 0a840: v_add_nc_u32_e32 v19, v17, v20
    dd 0xcf24910d, 0x6a12010c, 0x0c01120d    ; 0a844: v_dual_cndmask_b32 v13, v13, v18, vcc_lo :: v_dual_cndmask_b32 v12, v12, v18, s1
    dd 0xcf24910b, 0x0212010a, 0x0a03120b    ; 0a850: v_dual_cndmask_b32 v11, v11, v18, s2 :: v_dual_cndmask_b32 v10, v10, v18, s3
    dd 0xbf870004    ; 0a85c: s_delay_alu instid0(VALU_DEP_4)
    dd 0xcf249109, 0x04120108, 0x08051209    ; 0a860: v_dual_cndmask_b32 v9, v9, v18, s4 :: v_dual_cndmask_b32 v8, v8, v18, s5
    dd 0xd5010007, 0x01a82907    ; 0a86c: v_cndmask_b32_e64 v7, v7, s20, vcc_lo
    dd 0xd5010006, 0x00042906    ; 0a874: v_cndmask_b32_e64 v6, v6, s20, s1
    dd 0xd5010005, 0x00082905    ; 0a87c: v_cndmask_b32_e64 v5, v5, s20, s2
    dd 0xd5010004, 0x000c2904    ; 0a884: v_cndmask_b32_e64 v4, v4, s20, s3
    dd 0xd5010003, 0x00102903    ; 0a88c: v_cndmask_b32_e64 v3, v3, s20, s4
    dd 0xd5010002, 0x00142902    ; 0a894: v_cndmask_b32_e64 v2, v2, s20, s5
    dd 0x8c7e137e    ; 0a89c: s_or_b32 exec_lo, exec_lo, s19
    dd 0x81148114    ; 0a8a0: s_add_co_i32 s20, s20, 1
    dd 0x7e220313    ; 0a8a4: v_mov_b32_e32 v17, v19
    dd 0xbf073d14    ; 0a8a8: s_cmp_lg_u32 s20, s61
    dd 0xbfa10545    ; 0a8ac: s_cbranch_scc0 1349
    dd 0xbf870001    ; 0a8b0: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7c9a223e    ; 0a8b4: v_cmp_ne_u32_e32 vcc_lo, s62, v17
    dd 0x4a2422c1    ; 0a8b8: v_add_nc_u32_e32 v18, -1, v17
    dd 0x84828214    ; 0a8bc: s_lshl_b64 s[2:3], s[20:21], 2
    dd 0x7e26023e    ; 0a8c0: v_mov_b32_e32 v19, s62
    dd 0xbf88ff83    ; 0a8c4: s_wait_alu depctr_vm_vsrc(0)
    dd 0x50281c02    ; 0a8c8: v_add_nc_u64_e32 v[20:21], s[2:3], v[14:15]
    dd 0xa9820230    ; 0a8cc: s_add_nc_u64 s[2:3], s[48:49], s[2:3]
    dd 0xd44a0001, 0x02022481    ; 0a8d0: v_cmp_eq_u32_e64 s1, 1, v18
    dd 0xbf887f9f    ; 0a8d8: s_wait_alu depctr_va_vdst(7)
    dd 0xee050002, 0x00000016, 0x00000010    ; 0a8dc: global_load_b32 v22, v16, s[2:3]
    dd 0xbfc50000    ; 0a8e8: s_wait_xcnt 0x0
    dd 0xd44a0002, 0x02022482    ; 0a8ec: v_cmp_eq_u32_e64 s2, 2, v18
    dd 0xd44a0003, 0x02022483    ; 0a8f4: v_cmp_eq_u32_e64 s3, 3, v18
    dd 0xbf883f9f    ; 0a8fc: s_wait_alu depctr_va_vdst(3)
    dd 0xee05007c, 0x00000014, 0x00000014    ; 0a900: global_load_b32 v20, v[20:21], off
    dd 0xd44a0004, 0x02022484    ; 0a90c: v_cmp_eq_u32_e64 s4, 4, v18
    dd 0xd44a0005, 0x02022485    ; 0a914: v_cmp_eq_u32_e64 s5, 5, v18
    dd 0xd5010012, 0x00061308    ; 0a91c: v_cndmask_b32_e64 v18, v8, v9, s1
    dd 0xbf870091    ; 0a924: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010012, 0x000a1512    ; 0a928: v_cndmask_b32_e64 v18, v18, v10, s2
    dd 0xd5010012, 0x000e1712    ; 0a930: v_cndmask_b32_e64 v18, v18, v11, s3
    dd 0xbf8700a1    ; 0a938: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd5010012, 0x00121912    ; 0a93c: v_cndmask_b32_e64 v18, v18, v12, s4
    dd 0xbfc00000    ; 0a944: s_wait_loadcnt 0x0
    dd 0xcf244112, 0x050d0114, 0x12001615    ; 0a948: v_dual_cndmask_b32 v21, v18, v13, s5 :: v_dual_add_f32 v18, v20, v22
    dd 0xbf8704a1    ; 0a954: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xd4140001, 0x02022b12    ; 0a958: v_cmp_gt_f32_e64 s1, v18, v21
    dd 0x8c01016a    ; 0a960: s_or_b32 s1, vcc_lo, s1
    dd 0xbe932001    ; 0a964: s_and_saveexec_b32 s19, s1
    dd 0xbfa5ffcc    ; 0a968: s_cbranch_execz 65484
    dd 0x7c88223e    ; 0a96c: v_cmp_gt_i32_e32 vcc_lo, s62, v17
    dd 0xd4430001, 0x0202223e    ; 0a970: v_cmp_le_i32_e64 s1, s62, v17
    dd 0xbf870091    ; 0a978: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5227c13, 0x00062280    ; 0a97c: v_subrev_co_ci_u32_e64 v19, null, 0, v17, s1
    dd 0xd4410001, 0x02022680    ; 0a984: v_cmp_lt_i32_e64 s1, 0, v19
    dd 0xbf88ff83    ; 0a98c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a2826c1    ; 0a990: v_add_nc_u32_e32 v20, -1, v19
    dd 0xbf870001    ; 0a994: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd44a0002, 0x02022881    ; 0a998: v_cmp_eq_u32_e64 s2, 1, v20
    dd 0xd44a0003, 0x02022882    ; 0a9a0: v_cmp_eq_u32_e64 s3, 2, v20
    dd 0xd44a0004, 0x02022883    ; 0a9a8: v_cmp_eq_u32_e64 s4, 3, v20
    dd 0xd44a0005, 0x02022884    ; 0a9b0: v_cmp_eq_u32_e64 s5, 4, v20
    dd 0xd44a0006, 0x02022885    ; 0a9b8: v_cmp_eq_u32_e64 s6, 5, v20
    dd 0xd5010014, 0x000a1308    ; 0a9c0: v_cndmask_b32_e64 v20, v8, v9, s2
    dd 0xbf870091    ; 0a9c8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010014, 0x000e1514    ; 0a9cc: v_cndmask_b32_e64 v20, v20, v10, s3
    dd 0xd5010014, 0x00121714    ; 0a9d4: v_cndmask_b32_e64 v20, v20, v11, s4
    dd 0xbf870091    ; 0a9dc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010014, 0x00161914    ; 0a9e0: v_cndmask_b32_e64 v20, v20, v12, s5
    dd 0xd5010014, 0x001a1b14    ; 0a9e8: v_cndmask_b32_e64 v20, v20, v13, s6
    dd 0xbf8704a1    ; 0a9f0: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xd4140002, 0x02022912    ; 0a9f4: v_cmp_gt_f32_e64 s2, v18, v20
    dd 0x8b010201    ; 0a9fc: s_and_b32 s1, s1, s2
    dd 0xbe962001    ; 0aa00: s_and_saveexec_b32 s22, s1
    dd 0xbfa5ff80    ; 0aa04: s_cbranch_execz 65408
    dd 0xbe970080    ; 0aa08: s_mov_b32 s23, 0
    dd 0x7e280313    ; 0aa0c: v_mov_b32_e32 v20, v19
    dd 0xbf870001    ; 0aa10: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4a2628c1    ; 0aa14: v_add_nc_u32_e32 v19, -1, v20
    dd 0xd44a0001, 0x02022885    ; 0aa18: v_cmp_eq_u32_e64 s1, 5, v20
    dd 0xd44a0002, 0x02022884    ; 0aa20: v_cmp_eq_u32_e64 s2, 4, v20
    dd 0xd44a0003, 0x02022883    ; 0aa28: v_cmp_eq_u32_e64 s3, 3, v20
    dd 0xd44a0004, 0x02022882    ; 0aa30: v_cmp_eq_u32_e64 s4, 2, v20
    dd 0xd44a0005, 0x02022881    ; 0aa38: v_cmp_eq_u32_e64 s5, 1, v20
    dd 0xd44a0006, 0x02022880    ; 0aa40: v_cmp_eq_u32_e64 s6, 0, v20
    dd 0xd44c0007, 0x02022882    ; 0aa48: v_cmp_gt_u32_e64 s7, 2, v20
    dd 0x4a2828c2    ; 0aa50: v_add_nc_u32_e32 v20, -2, v20
    dd 0xd44a0008, 0x02022681    ; 0aa54: v_cmp_eq_u32_e64 s8, 1, v19
    dd 0xd44a0009, 0x02022682    ; 0aa5c: v_cmp_eq_u32_e64 s9, 2, v19
    dd 0xd44a000a, 0x02022683    ; 0aa64: v_cmp_eq_u32_e64 s10, 3, v19
    dd 0xd44a000b, 0x02022684    ; 0aa6c: v_cmp_eq_u32_e64 s11, 4, v19
    dd 0xd44a000c, 0x02022685    ; 0aa74: v_cmp_eq_u32_e64 s12, 5, v19
    dd 0xd44a000d, 0x02022881    ; 0aa7c: v_cmp_eq_u32_e64 s13, 1, v20
    dd 0xd44a000e, 0x02022882    ; 0aa84: v_cmp_eq_u32_e64 s14, 2, v20
    dd 0xd44a000f, 0x02022883    ; 0aa8c: v_cmp_eq_u32_e64 s15, 3, v20
    dd 0xd44a0010, 0x02022884    ; 0aa94: v_cmp_eq_u32_e64 s16, 4, v20
    dd 0xd44a0011, 0x02022885    ; 0aa9c: v_cmp_eq_u32_e64 s17, 5, v20
    dd 0xcf249108, 0x08090102, 0x15080314    ; 0aaa4: v_dual_cndmask_b32 v20, v8, v9, s8 :: v_dual_cndmask_b32 v21, v2, v3, s8
    dd 0xbf870091    ; 0aab0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf249114, 0x090a0115, 0x15090414    ; 0aab4: v_dual_cndmask_b32 v20, v20, v10, s9 :: v_dual_cndmask_b32 v21, v21, v4, s9
    dd 0xcf249114, 0x0a0b0115, 0x150a0514    ; 0aac0: v_dual_cndmask_b32 v20, v20, v11, s10 :: v_dual_cndmask_b32 v21, v21, v5, s10
    dd 0xbf870091    ; 0aacc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf249114, 0x0b0c0115, 0x150b0614    ; 0aad0: v_dual_cndmask_b32 v20, v20, v12, s11 :: v_dual_cndmask_b32 v21, v21, v6, s11
    dd 0xcf249114, 0x0c0d0115, 0x150c0714    ; 0aadc: v_dual_cndmask_b32 v20, v20, v13, s12 :: v_dual_cndmask_b32 v21, v21, v7, s12
    dd 0xbf870231    ; 0aae8: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_4)
    dd 0xcf24910d, 0x0114010c, 0x0c02140d    ; 0aaec: v_dual_cndmask_b32 v13, v13, v20, s1 :: v_dual_cndmask_b32 v12, v12, v20, s2
    dd 0xcf24910b, 0x0314010a, 0x0a04140b    ; 0aaf8: v_dual_cndmask_b32 v11, v11, v20, s3 :: v_dual_cndmask_b32 v10, v10, v20, s4
    dd 0xcf249109, 0x05140108, 0x08061409    ; 0ab04: v_dual_cndmask_b32 v9, v9, v20, s5 :: v_dual_cndmask_b32 v8, v8, v20, s6
    dd 0xcf249107, 0x01150106, 0x06021507    ; 0ab10: v_dual_cndmask_b32 v7, v7, v21, s1 :: v_dual_cndmask_b32 v6, v6, v21, s2
    dd 0xcf249105, 0x03150104, 0x04041505    ; 0ab1c: v_dual_cndmask_b32 v5, v5, v21, s3 :: v_dual_cndmask_b32 v4, v4, v21, s4
    dd 0xcf249103, 0x05150102, 0x02061503    ; 0ab28: v_dual_cndmask_b32 v3, v3, v21, s5 :: v_dual_cndmask_b32 v2, v2, v21, s6
    dd 0xbf870094    ; 0ab34: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010014, 0x00361308    ; 0ab38: v_cndmask_b32_e64 v20, v8, v9, s13
    dd 0xd5010014, 0x003a1514    ; 0ab40: v_cndmask_b32_e64 v20, v20, v10, s14
    dd 0xbf870091    ; 0ab48: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010014, 0x003e1714    ; 0ab4c: v_cndmask_b32_e64 v20, v20, v11, s15
    dd 0xd5010014, 0x00421914    ; 0ab54: v_cndmask_b32_e64 v20, v20, v12, s16
    dd 0xbf870091    ; 0ab5c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010014, 0x00461b14    ; 0ab60: v_cndmask_b32_e64 v20, v20, v13, s17
    dd 0xd41b0001, 0x02022912    ; 0ab68: v_cmp_ngt_f32_e64 s1, v18, v20
    dd 0x8c010107    ; 0ab70: s_or_b32 s1, s7, s1
    dd 0xbf870499    ; 0ab74: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8b01017e    ; 0ab78: s_and_b32 s1, exec_lo, s1
    dd 0x8c171701    ; 0ab7c: s_or_b32 s23, s1, s23
    dd 0xbf870009    ; 0ab80: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x917e177e    ; 0ab84: s_and_not1_b32 exec_lo, exec_lo, s23
    dd 0xbfa6ffa0    ; 0ab88: s_cbranch_execnz 65440
    dd 0x8c7e177e    ; 0ab8c: s_or_b32 exec_lo, exec_lo, s23
    dd 0xbfa0ff1d    ; 0ab90: s_branch 65309
    dd 0xbe832000    ; 0ab94: s_and_saveexec_b32 s3, s0
    dd 0xbfa50020    ; 0ab98: s_cbranch_execz 32
    dd 0xbf88ff83    ; 0ab9c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd71f0001, 0x0201007e    ; 0aba0: v_mbcnt_lo_u32_b32 v1, exec_lo, 0
    dd 0xbe86007e    ; 0aba8: s_mov_b32 s6, exec_lo
    dd 0xbe85007e    ; 0abac: s_mov_b32 s5, exec_lo
    dd 0xbf870001    ; 0abb0: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d940280    ; 0abb4: v_cmpx_eq_u32_e32 0, v1
    dd 0xbfa50008    ; 0abb8: s_cbranch_execz 8
    dd 0x7e040280    ; 0abbc: v_mov_b32_e32 v2, 0
    dd 0xbe861806    ; 0abc0: s_bcnt1_i32_b32 s6, s6
    dd 0xbf870009    ; 0abc4: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x7e060206    ; 0abc8: v_mov_b32_e32 v3, s6
    dd 0xbf880f9f    ; 0abcc: s_wait_alu depctr_va_vdst(0)
    dd 0xee0d4034, 0x01980002, 0x00000002    ; 0abd0: global_atomic_add_u32 v2, v2, v3, s[52:53] th:TH_ATOMIC_RETURN scope:SCOPE_DEV
    dd 0xbfc50000    ; 0abdc: s_wait_xcnt 0x0
    dd 0x8c7e057e    ; 0abe0: s_or_b32 exec_lo, exec_lo, s5
    dd 0xbfc00000    ; 0abe4: s_wait_loadcnt 0x0
    dd 0x7e0a0502    ; 0abe8: v_readfirstlane_b32 s5, v2
    dd 0xbf88ff83    ; 0abec: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e0402ff, 0x0004b400    ; 0abf0: v_mov_b32_e32 v2, 0x4b400
    dd 0x8106c102    ; 0abf8: s_add_co_i32 s6, s2, -1
    dd 0x4a020205    ; 0abfc: v_add_nc_u32_e32 v1, s5, v1
    dd 0xbf870001    ; 0ac00: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7c940206    ; 0ac04: v_cmp_eq_u32_e32 vcc_lo, s6, v1
    dd 0xd5010001, 0x01a90280    ; 0ac08: v_cndmask_b32_e64 v1, 0, 1, vcc_lo
    dd 0xbf880f9f    ; 0ac10: s_wait_alu depctr_va_vdst(0)
    dd 0xd8340000, 0x00000102    ; 0ac14: ds_store_b32 v2, v1
    dd 0x8c7e037e    ; 0ac1c: s_or_b32 exec_lo, exec_lo, s3
    dd 0xbfc90000    ; 0ac20: s_wait_storecnt_dscnt 0x0
    dd 0xbe804ec1    ; 0ac24: s_barrier_signal -1
    dd 0xbf88ff83    ; 0ac28: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e0202ff, 0x0004b400    ; 0ac2c: v_mov_b32_e32 v1, 0x4b400
    dd 0xbf94ffff    ; 0ac34: s_barrier_wait 0xffff
    dd 0xbf880f9f    ; 0ac38: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d80000, 0x01000001    ; 0ac3c: ds_load_b32 v1, v1
    dd 0xbfc60000    ; 0ac44: s_wait_dscnt 0x0
    dd 0x7c940280    ; 0ac48: v_cmp_eq_u32_e32 vcc_lo, 0, v1
    dd 0xbfa3f873    ; 0ac4c: s_cbranch_vccz 63603
    dd 0xbfa006b7    ; 0ac50: s_branch 1719
    dd 0xbe820080    ; 0ac54: s_mov_b32 s2, 0
    dd 0xbe832000    ; 0ac58: s_and_saveexec_b32 s3, s0
    dd 0xbfa5057d    ; 0ac5c: s_cbranch_execz 1405
    dd 0xbf88ff83    ; 0ac60: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e020280    ; 0ac64: v_mov_b32_e32 v1, 0
    dd 0xbf04813d    ; 0ac68: s_cmp_lt_i32 s61, 1
    dd 0xbfa20012    ; 0ac6c: s_cbranch_scc1 18
    dd 0xbe8400ff, 0x00013700    ; 0ac70: s_mov_b32 s4, 0x13700
    dd 0xbe85003d    ; 0ac78: s_mov_b32 s5, s61
    dd 0xbf870009    ; 0ac7c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8105c105    ; 0ac80: s_add_co_i32 s5, s5, -1
    dd 0xbfc00000    ; 0ac84: s_wait_loadcnt 0x0
    dd 0x7e040204    ; 0ac88: v_mov_b32_e32 v2, s4
    dd 0x81048204    ; 0ac8c: s_add_co_i32 s4, s4, 2
    dd 0xbf068005    ; 0ac90: s_cmp_eq_u32 s5, 0
    dd 0xbf880f9f    ; 0ac94: s_wait_alu depctr_va_vdst(0)
    dd 0xd8f00000, 0x03000002    ; 0ac98: ds_load_u16 v3, v2
    dd 0xd87c0300, 0x00000102    ; 0aca0: ds_store_b16 v2, v1 offset:768
    dd 0xbfc60001    ; 0aca8: s_wait_dscnt 0x1
    dd 0xbf88ff83    ; 0acac: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a020701    ; 0acb0: v_add_nc_u32_e32 v1, v1, v3
    dd 0xbfa1fff1    ; 0acb4: s_cbranch_scc0 65521
    dd 0x8b077e0c    ; 0acb8: s_and_b32 s7, s12, exec_lo
    dd 0x8c7e037e    ; 0acbc: s_or_b32 exec_lo, exec_lo, s3
    dd 0xbfa0fd01    ; 0acc0: s_branch 64769
    dd 0x8b6a037e    ; 0acc4: s_and_b32 vcc_lo, exec_lo, s3
    dd 0xbfa40691    ; 0acc8: s_cbranch_vccnz 1681
    dd 0xbf04ff1a, 0x00000101    ; 0accc: s_cmp_lt_i32 s26, 0x101
    dd 0x960d3c3e    ; 0acd4: s_mul_i32 s13, s62, s60
    dd 0x96063d21    ; 0acd8: s_mul_i32 s6, s33, s61
    dd 0xbe870080    ; 0acdc: s_mov_b32 s7, 0
    dd 0xbe81653e    ; 0ace0: s_cvt_f32_u32 s1, s62
    dd 0x980c80c1    ; 0ace4: s_cselect_b32 s12, -1, 0
    dd 0xbf0aff02, 0x000001c9    ; 0ace8: s_cmp_lt_u32 s2, 0x1c9
    dd 0xbf870009    ; 0acf0: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xd6840001, 0x02010001    ; 0acf4: v_s_rcp_f32 s1, s1
    dd 0x980e80c1    ; 0acfc: s_cselect_b32 s14, -1, 0
    dd 0xbf04ff0d, 0x00000601    ; 0ad00: s_cmp_lt_i32 s13, 0x601
    dd 0x980f80c1    ; 0ad08: s_cselect_b32 s15, -1, 0
    dd 0x84828206    ; 0ad0c: s_lshl_b64 s[2:3], s[6:7], 2
    dd 0x8106ff3e, 0x0001ffff    ; 0ad10: s_add_co_i32 s6, s62, 0x1ffff
    dd 0x81873e80    ; 0ad18: s_sub_co_i32 s7, 0, s62
    dd 0x8b0c0f0c    ; 0ad1c: s_and_b32 s12, s12, s15
    dd 0xa98a020a    ; 0ad20: s_add_nc_u64 s[10:11], s[10:11], s[2:3]
    dd 0x8b0e0e0c    ; 0ad24: s_and_b32 s14, s12, s14
    dd 0xa201ff01, 0x4f7ffffe    ; 0ad28: s_mul_f32 s1, s1, 0x4f7ffffe
    dd 0xbf87059b    ; 0ad30: s_delay_alu instid0(SALU_CYCLE_3) | instskip(NEXT) | instid1(SALU_CYCLE_3)
    dd 0xbe816701    ; 0ad34: s_cvt_u32_f32 s1, s1
    dd 0x96070107    ; 0ad38: s_mul_i32 s7, s7, s1
    dd 0xbf870499    ; 0ad3c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x96870701    ; 0ad40: s_mul_hi_u32 s7, s1, s7
    dd 0x81010701    ; 0ad44: s_add_co_i32 s1, s1, s7
    dd 0xbf870499    ; 0ad48: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x96810106    ; 0ad4c: s_mul_hi_u32 s1, s6, s1
    dd 0x96073e01    ; 0ad50: s_mul_i32 s7, s1, s62
    dd 0x810c8101    ; 0ad54: s_add_co_i32 s12, s1, 1
    dd 0x81860706    ; 0ad58: s_sub_co_i32 s6, s6, s7
    dd 0xbf870009    ; 0ad5c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x81873e06    ; 0ad60: s_sub_co_i32 s7, s6, s62
    dd 0xbf093e06    ; 0ad64: s_cmp_ge_u32 s6, s62
    dd 0x9801010c    ; 0ad68: s_cselect_b32 s1, s12, s1
    dd 0x98060607    ; 0ad6c: s_cselect_b32 s6, s7, s6
    dd 0x81078101    ; 0ad70: s_add_co_i32 s7, s1, 1
    dd 0xbf093e06    ; 0ad74: s_cmp_ge_u32 s6, s62
    dd 0x980c0107    ; 0ad78: s_cselect_b32 s12, s7, s1
    dd 0x8b017e0e    ; 0ad7c: s_and_b32 s1, s14, exec_lo
    dd 0xbfa10538    ; 0ad80: s_cbranch_scc0 1336
    dd 0xbf04810d    ; 0ad84: s_cmp_lt_i32 s13, 1
    dd 0xbfa205fa    ; 0ad88: s_cbranch_scc1 1530
    dd 0xbf88ff83    ; 0ad8c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd72c0001, 0x0202000c    ; 0ad90: v_mul_lo_u32 v1, s12, v0
    dd 0x30040082    ; 0ad98: v_lshlrev_b32_e32 v2, 2, v0
    dd 0xa9820232    ; 0ad9c: s_add_nc_u64 s[2:3], s[50:51], s[2:3]
    dd 0x7e060280    ; 0ada0: v_mov_b32_e32 v3, 0
    dd 0x84068a0c    ; 0ada4: s_lshl_b32 s6, s12, 10
    dd 0x381000ff, 0x00000300    ; 0ada8: v_or_b32_e32 v8, 0x300, v0
    dd 0xbe870080    ; 0adb0: s_mov_b32 s7, 0
    dd 0x381200ff, 0x00000200    ; 0adb4: v_or_b32_e32 v9, 0x200, v0
    dd 0x50080436    ; 0adbc: v_add_nc_u64_e32 v[4:5], s[54:55], v[2:3]
    dd 0x500c0438    ; 0adc0: v_add_nc_u64_e32 v[6:7], s[56:57], v[2:3]
    dd 0xd72c000a, 0x0202100c    ; 0adc4: v_mul_lo_u32 v10, s12, v8
    dd 0xbe8e0080    ; 0adcc: s_mov_b32 s14, 0
    dd 0xd72c000b, 0x0202120c    ; 0add0: v_mul_lo_u32 v11, s12, v9
    dd 0x381a00ff, 0x00000100    ; 0add8: v_or_b32_e32 v13, 0x100, v0
    dd 0xa9820802    ; 0ade0: s_add_nc_u64 s[2:3], s[2:3], s[8:9]
    dd 0x7e180302    ; 0ade4: v_mov_b32_e32 v12, v2
    dd 0x50100402    ; 0ade8: v_add_nc_u64_e32 v[8:9], s[2:3], v[2:3]
    dd 0xbf870003    ; 0adec: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd72c000d, 0x02021a0c    ; 0adf0: v_mul_lo_u32 v13, s12, v13
    dd 0xbfa0000d    ; 0adf8: s_branch 13
    dd 0x8c7e017e    ; 0adfc: s_or_b32 exec_lo, exec_lo, s1
    dd 0x500808ff, 0x00001000    ; 0ae00: v_add_nc_u64_e32 v[4:5], 0x1000, v[4:5]
    dd 0x500c0cff, 0x00001000    ; 0ae08: v_add_nc_u64_e32 v[6:7], 0x1000, v[6:7]
    dd 0x501010ff, 0x00001000    ; 0ae10: v_add_nc_u64_e32 v[8:9], 0x1000, v[8:9]
    dd 0xb78e0400    ; 0ae18: s_addk_co_i32 s14, 0x400
    dd 0x81070607    ; 0ae1c: s_add_co_i32 s7, s7, s6
    dd 0x4a1818ff, 0x00001000    ; 0ae20: v_add_nc_u32_e32 v12, 0x1000, v12
    dd 0xbf040d0e    ; 0ae28: s_cmp_lt_i32 s14, s13
    dd 0xbfa105d1    ; 0ae2c: s_cbranch_scc0 1489
    dd 0xbf88ff83    ; 0ae30: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a32000e    ; 0ae34: v_add_nc_u32_e32 v25, s14, v0
    dd 0xbf8701c1    ; 0ae38: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_3)
    dd 0xd4440003, 0x0202320d    ; 0ae3c: v_cmp_gt_i32_e64 s3, s13, v25
    dd 0x4a2832ff, 0x00000100    ; 0ae44: v_add_nc_u32_e32 v20, 0x100, v25
    dd 0x4a1e32ff, 0x00000200    ; 0ae4c: v_add_nc_u32_e32 v15, 0x200, v25
    dd 0x4a1c32ff, 0x00000300    ; 0ae54: v_add_nc_u32_e32 v14, 0x300, v25
    dd 0xd4440002, 0x0202280d    ; 0ae5c: v_cmp_gt_i32_e64 s2, s13, v20
    dd 0xbf870193    ; 0ae64: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd4440001, 0x02021e0d    ; 0ae68: v_cmp_gt_i32_e64 s1, s13, v15
    dd 0x7c881c0d    ; 0ae70: v_cmp_gt_i32_e32 vcc_lo, s13, v14
    dd 0xbfc00002    ; 0ae74: s_wait_loadcnt 0x2
    dd 0xbf8700a3    ; 0ae78: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd5010002, 0x000a2880    ; 0ae7c: v_cndmask_b32_e64 v2, 0, v20, s2
    dd 0xbfc00000    ; 0ae84: s_wait_loadcnt 0x0
    dd 0x3e200482    ; 0ae88: v_lshlrev_b64_e32 v[16:17], 2, v[2:3]
    dd 0xd5010002, 0x00061e80    ; 0ae8c: v_cndmask_b32_e64 v2, 0, v15, s1
    dd 0xbf870191    ; 0ae94: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x3e240482    ; 0ae98: v_lshlrev_b64_e32 v[18:19], 2, v[2:3]
    dd 0x50342036    ; 0ae9c: v_add_nc_u64_e32 v[26:27], s[54:55], v[16:17]
    dd 0xbfc60002    ; 0aea0: s_wait_dscnt 0x2
    dd 0x5038200a    ; 0aea4: v_add_nc_u64_e32 v[28:29], s[10:11], v[16:17]
    dd 0x50202038    ; 0aea8: v_add_nc_u64_e32 v[16:17], s[56:57], v[16:17]
    dd 0x02041c80    ; 0aeac: v_cndmask_b32_e32 v2, 0, v14, vcc_lo
    dd 0x503c2436    ; 0aeb0: v_add_nc_u64_e32 v[30:31], s[54:55], v[18:19]
    dd 0x5040240a    ; 0aeb4: v_add_nc_u64_e32 v[32:33], s[10:11], v[18:19]
    dd 0x50442438    ; 0aeb8: v_add_nc_u64_e32 v[34:35], s[56:57], v[18:19]
    dd 0xbf870004    ; 0aebc: s_delay_alu instid0(VALU_DEP_4)
    dd 0x3e480482    ; 0aec0: v_lshlrev_b64_e32 v[36:37], 2, v[2:3]
    dd 0xbf880f9f    ; 0aec4: s_wait_alu depctr_va_vdst(0)
    dd 0xee05007c, 0x00000016, 0x0000001a    ; 0aec8: global_load_b32 v22, v[26:27], off
    dd 0xee05007c, 0x00000017, 0x0000001c    ; 0aed4: global_load_b32 v23, v[28:29], off
    dd 0xee05007c, 0x00000018, 0x00000010    ; 0aee0: global_load_b32 v24, v[16:17], off
    dd 0xee05007c, 0x00000012, 0x0000001e    ; 0aeec: global_load_b32 v18, v[30:31], off
    dd 0xee05007c, 0x00000013, 0x00000020    ; 0aef8: global_load_b32 v19, v[32:33], off
    dd 0xbfc50004    ; 0af04: s_wait_xcnt 0x4
    dd 0xbf88ff93    ; 0af08: s_wait_alu depctr_vm_vsrc(4)
    dd 0x50344836    ; 0af0c: v_add_nc_u64_e32 v[26:27], s[54:55], v[36:37]
    dd 0xbfc50003    ; 0af10: s_wait_xcnt 0x3
    dd 0xbf88ff8f    ; 0af14: s_wait_alu depctr_vm_vsrc(3)
    dd 0x5038480a    ; 0af18: v_add_nc_u64_e32 v[28:29], s[10:11], v[36:37]
    dd 0xbfc50001    ; 0af1c: s_wait_xcnt 0x1
    dd 0xbf88ff87    ; 0af20: s_wait_alu depctr_vm_vsrc(1)
    dd 0x503c4838    ; 0af24: v_add_nc_u64_e32 v[30:31], s[56:57], v[36:37]
    dd 0xee05007c, 0x00000015, 0x00000022    ; 0af28: global_load_b32 v21, v[34:35], off
    dd 0xbf882f9f    ; 0af34: s_wait_alu depctr_va_vdst(2)
    dd 0xee05007c, 0x00000002, 0x0000001a    ; 0af38: global_load_b32 v2, v[26:27], off
    dd 0xbf881f9f    ; 0af44: s_wait_alu depctr_va_vdst(1)
    dd 0xee05007c, 0x00000010, 0x0000001c    ; 0af48: global_load_b32 v16, v[28:29], off
    dd 0xbf880f9f    ; 0af54: s_wait_alu depctr_va_vdst(0)
    dd 0xee05007c, 0x00000011, 0x0000001e    ; 0af58: global_load_b32 v17, v[30:31], off
    dd 0xbfc50000    ; 0af64: s_wait_xcnt 0x0
    dd 0xbe882003    ; 0af68: s_and_saveexec_b32 s8, s3
    dd 0xbfa5004b    ; 0af6c: s_cbranch_execz 75
    dd 0xbf88ff8b    ; 0af70: s_wait_alu depctr_vm_vsrc(2)
    dd 0xee05007c, 0x0000001a, 0x00000004    ; 0af74: global_load_b32 v26, v[4:5], off
    dd 0xee05007c, 0x0000001b, 0x00000006    ; 0af80: global_load_b32 v27, v[6:7], off
    dd 0xbf88ff8f    ; 0af8c: s_wait_alu depctr_vm_vsrc(3)
    dd 0xee05007c, 0x0000001d, 0x00000008    ; 0af90: global_load_b32 v29, v[8:9], off
    dd 0x4a380207    ; 0af9c: v_add_nc_u32_e32 v28, s7, v1
    dd 0xbfc00002    ; 0afa0: s_wait_loadcnt 0x2
    dd 0xbf88ff8f    ; 0afa4: s_wait_alu depctr_vm_vsrc(3)
    dd 0xbf870091    ; 0afa8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf551095, 0x001c0081, 0x1e001a1c    ; 0afac: v_dual_lshrrev_b32 v28, 21, v28 :: v_dual_lshlrev_b32 v30, 1, v26
    dd 0xd60b001c, 0x0479ff1c, 0x00000300    ; 0afb8: v_mad_u32_u24 v28, v28, 0x300, v30
    dd 0x4a3c3cff, 0x00013400    ; 0afc4: v_add_nc_u32_e32 v30, 0x13400, v30
    dd 0xbf881f9f    ; 0afcc: s_wait_alu depctr_va_vdst(1)
    dd 0xd8f07400, 0x1f00001c    ; 0afd0: ds_load_u16 v31, v28 offset:29696
    dd 0xbf880f9f    ; 0afd8: s_wait_alu depctr_va_vdst(0)
    dd 0xd8f00600, 0x2000001e    ; 0afdc: ds_load_u16 v32, v30 offset:1536
    dd 0xbf88ff83    ; 0afe4: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd8f00000, 0x1c00001e    ; 0afe8: ds_load_u16 v28, v30
    dd 0xbfc00001    ; 0aff0: s_wait_loadcnt 0x1
    dd 0xd834e420, 0x00001b0c    ; 0aff4: ds_store_b32 v12, v27 offset:58400
    dd 0xbfc80003    ; 0affc: s_wait_loadcnt_dscnt 0x3
    dd 0xbf88ff83    ; 0b000: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a363f1d    ; 0b004: v_add_nc_u32_e32 v27, v29, v31
    dd 0xbf8700a1    ; 0b008: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xcf552084, 0x001b008f, 0x21401b1d    ; 0b00c: v_dual_lshrrev_b32 v29, 4, v27 :: v_dual_bitop2_b32 v33, 15, v27 bitop3:0x40
    dd 0xbfc60002    ; 0b018: s_wait_dscnt 0x2
    dd 0x4a3c411d    ; 0b01c: v_add_nc_u32_e32 v30, v29, v32
    dd 0xbf870112    ; 0b020: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd44a0003, 0x02024280    ; 0b024: v_cmp_eq_u32_e64 s3, 0, v33
    dd 0x303e3c85    ; 0b02c: v_lshlrev_b32_e32 v31, 5, v30
    dd 0xbf870001    ; 0b030: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd6560020, 0x047d0321    ; 0b034: v_lshl_or_b32 v32, v33, 1, v31
    dd 0xbf880f9f    ; 0b03c: s_wait_alu depctr_va_vdst(0)
    dd 0xd87ca400, 0x00001920    ; 0b040: ds_store_b16 v32, v25 offset:41984
    dd 0xbfc50000    ; 0b048: s_wait_xcnt 0x0
    dd 0x8b7e037e    ; 0b04c: s_and_b32 exec_lo, exec_lo, s3
    dd 0xbfa50012    ; 0b050: s_cbranch_execz 18
    dd 0xbf88ff83    ; 0b054: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd6350019, 0x047dff1e, 0xffffffe4    ; 0b058: v_mad_u32 v25, v30, 0xffffffe4, v31
    dd 0xbfc60002    ; 0b064: s_wait_dscnt 0x2
    dd 0x7e38d71c    ; 0b068: v_cvt_u32_u16_e32 v28, v28.l
    dd 0xbf870091    ; 0b06c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf45408c, 0x001d011c, 0x1b001b1d    ; 0b070: v_dual_lshlrev_b32 v29, 12, v29 :: v_dual_sub_nc_u32 v27, v28, v27
    dd 0x26363690    ; 0b07c: v_min_u32_e32 v27, 16, v27
    dd 0xbf870091    ; 0b080: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x30363698    ; 0b084: v_lshlrev_b32_e32 v27, 24, v27
    dd 0xd658001a, 0x046a371d    ; 0b088: v_or3_b32 v26, v29, v27, v26
    dd 0xbf880f9f    ; 0b090: s_wait_alu depctr_va_vdst(0)
    dd 0xd834dd00, 0x00001a19    ; 0b094: ds_store_b32 v25, v26 offset:56576
    dd 0x8c7e087e    ; 0b09c: s_or_b32 exec_lo, exec_lo, s8
    dd 0xbe832002    ; 0b0a0: s_and_saveexec_b32 s3, s2
    dd 0xbfa5003f    ; 0b0a4: s_cbranch_execz 63
    dd 0xbfc00008    ; 0b0a8: s_wait_loadcnt 0x8
    dd 0xbf88ff83    ; 0b0ac: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf411007, 0x000d0081, 0x1a001619    ; 0b0b0: v_dual_add_nc_u32 v25, s7, v13 :: v_dual_lshlrev_b32 v26, 1, v22
    dd 0xbe8200ff, 0x00013400    ; 0b0bc: s_mov_b32 s2, 0x13400
    dd 0xbf870481    ; 0b0c4: s_delay_alu instid0(VALU_DEP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf550095, 0x00190002, 0x1b001a19    ; 0b0c8: v_dual_lshrrev_b32 v25, 21, v25 :: v_dual_add_nc_u32 v27, s2, v26
    dd 0xbf870001    ; 0b0d4: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd60b001a, 0x0469ff19, 0x00000300    ; 0b0d8: v_mad_u32_u24 v26, v25, 0x300, v26
    dd 0xbf880f9f    ; 0b0e4: s_wait_alu depctr_va_vdst(0)
    dd 0xd8f00000, 0x1900001b    ; 0b0e8: ds_load_u16 v25, v27
    dd 0xbf88ff83    ; 0b0f0: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd8f00600, 0x1b00001b    ; 0b0f4: ds_load_u16 v27, v27 offset:1536
    dd 0xd8f07400, 0x1a00001a    ; 0b0fc: ds_load_u16 v26, v26 offset:29696
    dd 0xbfc00006    ; 0b104: s_wait_loadcnt 0x6
    dd 0xd834e820, 0x0000180c    ; 0b108: ds_store_b32 v12, v24 offset:59424
    dd 0xbfc60001    ; 0b110: s_wait_dscnt 0x1
    dd 0x4a2e3517    ; 0b114: v_add_nc_u32_e32 v23, v23, v26
    dd 0xbf88ff83    ; 0b118: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870091    ; 0b11c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf552084, 0x0017008f, 0x1c401718    ; 0b120: v_dual_lshrrev_b32 v24, 4, v23 :: v_dual_bitop2_b32 v28, 15, v23 bitop3:0x40
    dd 0x4a343718    ; 0b12c: v_add_nc_u32_e32 v26, v24, v27
    dd 0xbf870112    ; 0b130: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd44a0002, 0x02023880    ; 0b134: v_cmp_eq_u32_e64 s2, 0, v28
    dd 0x30363485    ; 0b13c: v_lshlrev_b32_e32 v27, 5, v26
    dd 0xbf870001    ; 0b140: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd656001c, 0x046d031c    ; 0b144: v_lshl_or_b32 v28, v28, 1, v27
    dd 0xbf880f9f    ; 0b14c: s_wait_alu depctr_va_vdst(0)
    dd 0xd87ca400, 0x0000141c    ; 0b150: ds_store_b16 v28, v20 offset:41984
    dd 0x8b7e027e    ; 0b158: s_and_b32 exec_lo, exec_lo, s2
    dd 0xbfa50011    ; 0b15c: s_cbranch_execz 17
    dd 0xbf88ff83    ; 0b160: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd6350014, 0x046dff1a, 0xffffffe4    ; 0b164: v_mad_u32 v20, v26, 0xffffffe4, v27
    dd 0x7e32d719    ; 0b170: v_cvt_u32_u16_e32 v25, v25.l
    dd 0xbf870091    ; 0b174: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf45408c, 0x00180119, 0x17001718    ; 0b178: v_dual_lshlrev_b32 v24, 12, v24 :: v_dual_sub_nc_u32 v23, v25, v23
    dd 0x262e2e90    ; 0b184: v_min_u32_e32 v23, 16, v23
    dd 0xbf870091    ; 0b188: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x302e2e98    ; 0b18c: v_lshlrev_b32_e32 v23, 24, v23
    dd 0xd6580016, 0x045a2f18    ; 0b190: v_or3_b32 v22, v24, v23, v22
    dd 0xbf880f9f    ; 0b198: s_wait_alu depctr_va_vdst(0)
    dd 0xd834dd00, 0x00001614    ; 0b19c: ds_store_b32 v20, v22 offset:56576
    dd 0x8c7e037e    ; 0b1a4: s_or_b32 exec_lo, exec_lo, s3
    dd 0xbe822001    ; 0b1a8: s_and_saveexec_b32 s2, s1
    dd 0xbfa5003f    ; 0b1ac: s_cbranch_execz 63
    dd 0xbfc00005    ; 0b1b0: s_wait_loadcnt 0x5
    dd 0xbf88ff83    ; 0b1b4: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf411007, 0x000b0081, 0x16001214    ; 0b1b8: v_dual_add_nc_u32 v20, s7, v11 :: v_dual_lshlrev_b32 v22, 1, v18
    dd 0xbe8100ff, 0x00013400    ; 0b1c4: s_mov_b32 s1, 0x13400
    dd 0xbf870481    ; 0b1cc: s_delay_alu instid0(VALU_DEP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf550095, 0x00140001, 0x17001614    ; 0b1d0: v_dual_lshrrev_b32 v20, 21, v20 :: v_dual_add_nc_u32 v23, s1, v22
    dd 0xbf870001    ; 0b1dc: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd60b0016, 0x0459ff14, 0x00000300    ; 0b1e0: v_mad_u32_u24 v22, v20, 0x300, v22
    dd 0xbf880f9f    ; 0b1ec: s_wait_alu depctr_va_vdst(0)
    dd 0xd8f00000, 0x14000017    ; 0b1f0: ds_load_u16 v20, v23
    dd 0xbf88ff83    ; 0b1f8: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd8f00600, 0x17000017    ; 0b1fc: ds_load_u16 v23, v23 offset:1536
    dd 0xd8f07400, 0x16000016    ; 0b204: ds_load_u16 v22, v22 offset:29696
    dd 0xbfc00003    ; 0b20c: s_wait_loadcnt 0x3
    dd 0xd834ec20, 0x0000150c    ; 0b210: ds_store_b32 v12, v21 offset:60448
    dd 0xbfc60001    ; 0b218: s_wait_dscnt 0x1
    dd 0x4a262d13    ; 0b21c: v_add_nc_u32_e32 v19, v19, v22
    dd 0xbf88ff83    ; 0b220: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870091    ; 0b224: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf552084, 0x0013008f, 0x18401315    ; 0b228: v_dual_lshrrev_b32 v21, 4, v19 :: v_dual_bitop2_b32 v24, 15, v19 bitop3:0x40
    dd 0x4a2c2f15    ; 0b234: v_add_nc_u32_e32 v22, v21, v23
    dd 0xbf870112    ; 0b238: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd44a0001, 0x02023080    ; 0b23c: v_cmp_eq_u32_e64 s1, 0, v24
    dd 0x302e2c85    ; 0b244: v_lshlrev_b32_e32 v23, 5, v22
    dd 0xbf870001    ; 0b248: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd6560018, 0x045d0318    ; 0b24c: v_lshl_or_b32 v24, v24, 1, v23
    dd 0xbf880f9f    ; 0b254: s_wait_alu depctr_va_vdst(0)
    dd 0xd87ca400, 0x00000f18    ; 0b258: ds_store_b16 v24, v15 offset:41984
    dd 0x8b7e017e    ; 0b260: s_and_b32 exec_lo, exec_lo, s1
    dd 0xbfa50011    ; 0b264: s_cbranch_execz 17
    dd 0xbf88ff83    ; 0b268: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd635000f, 0x045dff16, 0xffffffe4    ; 0b26c: v_mad_u32 v15, v22, 0xffffffe4, v23
    dd 0x7e28d714    ; 0b278: v_cvt_u32_u16_e32 v20, v20.l
    dd 0xbf870091    ; 0b27c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf45408c, 0x00150114, 0x13001315    ; 0b280: v_dual_lshlrev_b32 v21, 12, v21 :: v_dual_sub_nc_u32 v19, v20, v19
    dd 0x26262690    ; 0b28c: v_min_u32_e32 v19, 16, v19
    dd 0xbf870091    ; 0b290: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x30262698    ; 0b294: v_lshlrev_b32_e32 v19, 24, v19
    dd 0xd6580012, 0x044a2715    ; 0b298: v_or3_b32 v18, v21, v19, v18
    dd 0xbf880f9f    ; 0b2a0: s_wait_alu depctr_va_vdst(0)
    dd 0xd834dd00, 0x0000120f    ; 0b2a4: ds_store_b32 v15, v18 offset:56576
    dd 0x8c7e027e    ; 0b2ac: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbe81206a    ; 0b2b0: s_and_saveexec_b32 s1, vcc_lo
    dd 0xbfa5fed1    ; 0b2b4: s_cbranch_execz 65233
    dd 0xbf88ff83    ; 0b2b8: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a1e1407    ; 0b2bc: v_add_nc_u32_e32 v15, s7, v10
    dd 0xbfc00002    ; 0b2c0: s_wait_loadcnt 0x2
    dd 0xbf870091    ; 0b2c4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf455081, 0x00020095, 0x0f000f12    ; 0b2c8: v_dual_lshlrev_b32 v18, 1, v2 :: v_dual_lshrrev_b32 v15, 21, v15
    dd 0x4a2624ff, 0x00013400    ; 0b2d4: v_add_nc_u32_e32 v19, 0x13400, v18
    dd 0xbf870002    ; 0b2dc: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd60b0012, 0x0449ff0f, 0x00000300    ; 0b2e0: v_mad_u32_u24 v18, v15, 0x300, v18
    dd 0xbf880f9f    ; 0b2ec: s_wait_alu depctr_va_vdst(0)
    dd 0xd8f00000, 0x0f000013    ; 0b2f0: ds_load_u16 v15, v19
    dd 0xbf88ff83    ; 0b2f8: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd8f00600, 0x13000013    ; 0b2fc: ds_load_u16 v19, v19 offset:1536
    dd 0xd8f07400, 0x12000012    ; 0b304: ds_load_u16 v18, v18 offset:29696
    dd 0xbfc00000    ; 0b30c: s_wait_loadcnt 0x0
    dd 0xd834f020, 0x0000110c    ; 0b310: ds_store_b32 v12, v17 offset:61472
    dd 0xbfc60001    ; 0b318: s_wait_dscnt 0x1
    dd 0x4a202510    ; 0b31c: v_add_nc_u32_e32 v16, v16, v18
    dd 0xbf88ff83    ; 0b320: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870091    ; 0b324: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf552084, 0x0010008f, 0x14401011    ; 0b328: v_dual_lshrrev_b32 v17, 4, v16 :: v_dual_bitop2_b32 v20, 15, v16 bitop3:0x40
    dd 0x4a242711    ; 0b334: v_add_nc_u32_e32 v18, v17, v19
    dd 0xbf870112    ; 0b338: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x7c942880    ; 0b33c: v_cmp_eq_u32_e32 vcc_lo, 0, v20
    dd 0x30262485    ; 0b340: v_lshlrev_b32_e32 v19, 5, v18
    dd 0xbf870001    ; 0b344: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd6560014, 0x044d0314    ; 0b348: v_lshl_or_b32 v20, v20, 1, v19
    dd 0xbf880f9f    ; 0b350: s_wait_alu depctr_va_vdst(0)
    dd 0xd87ca400, 0x00000e14    ; 0b354: ds_store_b16 v20, v14 offset:41984
    dd 0x8b7e6a7e    ; 0b35c: s_and_b32 exec_lo, exec_lo, vcc_lo
    dd 0xbfa5fea6    ; 0b360: s_cbranch_execz 65190
    dd 0xbf88ff83    ; 0b364: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd635000e, 0x044dff12, 0xffffffe4    ; 0b368: v_mad_u32 v14, v18, 0xffffffe4, v19
    dd 0x7e1ed70f    ; 0b374: v_cvt_u32_u16_e32 v15, v15.l
    dd 0xbf870091    ; 0b378: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf45408c, 0x0011010f, 0x0f001011    ; 0b37c: v_dual_lshlrev_b32 v17, 12, v17 :: v_dual_sub_nc_u32 v15, v15, v16
    dd 0x261e1e90    ; 0b388: v_min_u32_e32 v15, 16, v15
    dd 0xbf870091    ; 0b38c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x301e1e98    ; 0b390: v_lshlrev_b32_e32 v15, 24, v15
    dd 0xd6580002, 0x040a1f11    ; 0b394: v_or3_b32 v2, v17, v15, v2
    dd 0xbf880f9f    ; 0b39c: s_wait_alu depctr_va_vdst(0)
    dd 0xd834dd00, 0x0000020e    ; 0b3a0: ds_store_b32 v14, v2 offset:56576
    dd 0xbfa0fe94    ; 0b3a8: s_branch 65172
    dd 0xbe890080    ; 0b3ac: s_mov_b32 s9, 0
    dd 0xbe980080    ; 0b3b0: s_mov_b32 s24, 0
    dd 0xbe8a007e    ; 0b3b4: s_mov_b32 s10, exec_lo
    dd 0x7d886648    ; 0b3b8: v_cmpx_gt_i32_e32 s72, v51
    dd 0xbfa503a7    ; 0b3bc: s_cbranch_execz 935
    dd 0xbf88ff83    ; 0b3c0: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd6fa0002, 0x02007b0c    ; 0b3c4: v_mad_nc_u64_u32 v[2:3], v12, s61, 0
    dd 0xca220080, 0x05046a82    ; 0b3cc: v_dual_mov_b32 v5, 0 :: v_dual_lshlrev_b32 v4, 2, v53
    dd 0xd4440001, 0x02026848    ; 0b3d4: v_cmp_gt_i32_e64 s1, s72, v52
    dd 0xcf59209f, 0x000c00c0, 0x0d143506    ; 0b3dc: v_dual_ashrrev_i32 v6, 31, v12 :: v_dual_bitop2_b32 v13, 64, v53 bitop3:0x14
    dd 0xbf882f9f    ; 0b3e8: s_wait_alu depctr_va_vdst(2)
    dd 0xee05c030, 0x0000000e, 0x00000004    ; 0b3ec: global_load_b128 v[14:17], v4, s[48:49]
    dd 0xbfc50000    ; 0b3f8: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 0b3fc: s_wait_alu depctr_vm_vsrc(0)
    dd 0x50080832    ; 0b400: v_add_nc_u64_e32 v[4:5], s[50:51], v[4:5]
    dd 0xd5010007, 0x00066880    ; 0b404: v_cndmask_b32_e64 v7, 0, v52, s1
    dd 0xd6350003, 0x040c7b06    ; 0b40c: v_mad_u32 v3, v6, s61, v3
    dd 0xbf870112    ; 0b414: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x4a0c0e22    ; 0b418: v_add_nc_u32_e32 v6, s34, v7
    dd 0xd6520002, 0x04110502    ; 0b41c: v_lshl_add_u64 v[2:3], v[2:3], 2, v[4:5]
    dd 0xbf870002    ; 0b424: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd6fa000a, 0x02007b06    ; 0b428: v_mad_nc_u64_u32 v[10:11], v6, s61, 0
    dd 0x34240c9f    ; 0b430: v_ashrrev_i32_e32 v18, 31, v6
    dd 0xbf880f9f    ; 0b434: s_wait_alu depctr_va_vdst(0)
    dd 0xee05c07c, 0x00000006, 0x00000002    ; 0b438: global_load_b128 v[6:9], v[2:3], off
    dd 0xd635000b, 0x042c7b12    ; 0b444: v_mad_u32 v11, v18, s61, v11
    dd 0xbfc50000    ; 0b44c: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 0b450: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870001    ; 0b454: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd6520002, 0x0411050a    ; 0b458: v_lshl_add_u64 v[2:3], v[10:11], 2, v[4:5]
    dd 0xbf880f9f    ; 0b460: s_wait_alu depctr_va_vdst(0)
    dd 0xee05c07c, 0x00000002, 0x00000002    ; 0b464: global_load_b128 v[2:5], v[2:3], off
    dd 0xbfc00001    ; 0b470: s_wait_loadcnt 0x1
    dd 0xc9081d06, 0x13141f07    ; 0b474: v_dual_add_f32 v19, v6, v14 :: v_dual_add_f32 v20, v7, v15
    dd 0xcc29400a, 0x1a022108    ; 0b47c: v_pk_add_f32 v[10:11], v[8:9], v[16:17]
    dd 0xbf870091    ; 0b484: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd62a0012, 0x042a2913    ; 0b488: v_max3_num_f32 v18, v19, v20, v10
    dd 0x2c2e1712    ; 0b490: v_max_num_f32_e32 v23, v18, v11
    dd 0xbf8701c1    ; 0b494: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_3)
    dd 0x7e2402fa, 0xff016117    ; 0b498: v_mov_b32_dpp v18, v23 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbfc00000    ; 0b4a0: s_wait_loadcnt 0x0
    dd 0xc9081d02, 0x0e0e1f03    ; 0b4a4: v_dual_add_f32 v14, v2, v14 :: v_dual_add_f32 v15, v3, v15
    dd 0xc9082104, 0x10102305    ; 0b4ac: v_dual_add_f32 v16, v4, v16 :: v_dual_add_f32 v17, v5, v17
    dd 0x2c2a2517    ; 0b4b4: v_max_num_f32_e32 v21, v23, v18
    dd 0xbf870112    ; 0b4b8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd62a0012, 0x04421f0e    ; 0b4bc: v_max3_num_f32 v18, v14, v15, v16
    dd 0x7e2c02fa, 0xff016215    ; 0b4c4: v_mov_b32_dpp v22, v21 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0b4cc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xca942312, 0x12142d15    ; 0b4d0: v_dual_max_num_f32 v18, v18, v17 :: v_dual_max_num_f32 v21, v21, v22
    dd 0x7e2c02fa, 0xff016112    ; 0b4d8: v_mov_b32_dpp v22, v18 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf870092    ; 0b4e0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x7e3002fa, 0xff016415    ; 0b4e4: v_mov_b32_dpp v24, v21 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xca942d12, 0x16143115    ; 0b4ec: v_dual_max_num_f32 v22, v18, v22 :: v_dual_max_num_f32 v21, v21, v24
    dd 0xbf870111    ; 0b4f4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x7e3002fa, 0xff016216    ; 0b4f8: v_mov_b32_dpp v24, v22 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0x7e3202fa, 0xff016815    ; 0b500: v_mov_b32_dpp v25, v21 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0b508: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf28a116, 0x00180115, 0x18001916    ; 0b50c: v_dual_max_num_f32 v22, v22, v24 :: v_dual_max_num_f32 v24, v21, v25
    dd 0x7e2a02fa, 0xff016416    ; 0b518: v_mov_b32_dpp v21, v22 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf881f9f    ; 0b520: s_wait_alu depctr_va_vdst(1)
    dd 0xdacc0000, 0x1900180d    ; 0b524: ds_bpermute_b32 v25, v13, v24
    dd 0x2c2a2b16    ; 0b52c: v_max_num_f32_e32 v21, v22, v21
    dd 0xbf870091    ; 0b530: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x7e2c02fa, 0xff016815    ; 0b534: v_mov_b32_dpp v22, v21 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0x2c2a2d15    ; 0b53c: v_max_num_f32_e32 v21, v21, v22
    dd 0xbf880f9f    ; 0b540: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x1600150d    ; 0b544: ds_bpermute_b32 v22, v13, v21
    dd 0xbfc60001    ; 0b54c: s_wait_dscnt 0x1
    dd 0xbf88ff83    ; 0b550: s_wait_alu depctr_vm_vsrc(0)
    dd 0x2c303318    ; 0b554: v_max_num_f32_e32 v24, v24, v25
    dd 0xbf870001    ; 0b558: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd4120005, 0x02023117    ; 0b55c: v_cmp_eq_f32_e64 s5, v23, v24
    dd 0xd4120004, 0x0202310b    ; 0b564: v_cmp_eq_f32_e64 s4, v11, v24
    dd 0xd4120003, 0x0202310a    ; 0b56c: v_cmp_eq_f32_e64 s3, v10, v24
    dd 0x7c243114    ; 0b574: v_cmp_eq_f32_e32 vcc_lo, v20, v24
    dd 0xd41d0002, 0x02023113    ; 0b578: v_cmp_neq_f32_e64 s2, v19, v24
    dd 0xbe870805    ; 0b580: s_ctz_i32_b32 s7, s5
    dd 0xd5010017, 0x00110680    ; 0b584: v_cndmask_b32_e64 v23, 0, 3, s4
    dd 0xbf078005    ; 0b58c: s_cmp_lg_u32 s5, 0
    dd 0x98068007    ; 0b590: s_cselect_b32 s6, s7, 0
    dd 0x8108c105    ; 0b594: s_add_co_i32 s8, s5, -1
    dd 0xbf8700a1    ; 0b598: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd5010017, 0x000d0517    ; 0b59c: v_cndmask_b32_e64 v23, v23, 2, s3
    dd 0x8b080805    ; 0b5a4: s_and_b32 s8, s5, s8
    dd 0xd5010017, 0x01a90317    ; 0b5a8: v_cndmask_b32_e64 v23, v23, 1, vcc_lo
    dd 0xbf870091    ; 0b5b0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010017, 0x000a2e80    ; 0b5b4: v_cndmask_b32_e64 v23, 0, v23, s2
    dd 0x38306b17    ; 0b5bc: v_or_b32_e32 v24, v23, v53
    dd 0xbfa20696    ; 0b5c0: s_cbranch_scc1 1686
    dd 0xd5010019, 0x00121306    ; 0b5c4: v_cndmask_b32_e64 v25, v6, v9, s4
    dd 0xbf8701a2    ; 0b5cc: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xd760000d, 0x02000d18    ; 0b5d0: v_readlane_b32 s13, v24, s6
    dd 0xd44a0004, 0x02020206    ; 0b5d8: v_cmp_eq_u32_e64 s4, s6, v1
    dd 0xd5010018, 0x000e1119    ; 0b5e0: v_cndmask_b32_e64 v24, v25, v8, s3
    dd 0xbf870091    ; 0b5e8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x02300f18    ; 0b5ec: v_cndmask_b32_e32 v24, v24, v7, vcc_lo
    dd 0xd5010018, 0x000a3106    ; 0b5f0: v_cndmask_b32_e64 v24, v6, v24, s2
    dd 0xbf870001    ; 0b5f8: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd760000b, 0x02000d18    ; 0b5fc: v_readlane_b32 s11, v24, s6
    dd 0xbe862004    ; 0b604: s_and_saveexec_b32 s6, s4
    dd 0xbfa50014    ; 0b608: s_cbranch_execz 20
    dd 0xd44d0003, 0x02022e80    ; 0b60c: v_cmp_ne_u32_e64 s3, 0, v23
    dd 0xd44d0004, 0x02022e83    ; 0b614: v_cmp_ne_u32_e64 s4, 3, v23
    dd 0xd44d0005, 0x02022e82    ; 0b61c: v_cmp_ne_u32_e64 s5, 2, v23
    dd 0x8b026a02    ; 0b624: s_and_b32 s2, s2, vcc_lo
    dd 0xbf870009    ; 0b628: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xd5010014, 0x0009ff14, 0xff800000    ; 0b62c: v_cndmask_b32_e64 v20, v20, 0xff800000, s2
    dd 0xd5010013, 0x000e26ff, 0xff800000    ; 0b638: v_cndmask_b32_e64 v19, 0xff800000, v19, s3
    dd 0xd501000b, 0x001216ff, 0xff800000    ; 0b644: v_cndmask_b32_e64 v11, 0xff800000, v11, s4
    dd 0xd501000a, 0x001614ff, 0xff800000    ; 0b650: v_cndmask_b32_e64 v10, 0xff800000, v10, s5
    dd 0x8c7e067e    ; 0b65c: s_or_b32 exec_lo, exec_lo, s6
    dd 0xbfc60000    ; 0b660: s_wait_dscnt 0x0
    dd 0x2c2a2d15    ; 0b664: v_max_num_f32_e32 v21, v21, v22
    dd 0xbf870001    ; 0b668: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd4120005, 0x02022b12    ; 0b66c: v_cmp_eq_f32_e64 s5, v18, v21
    dd 0xd4120004, 0x02022b11    ; 0b674: v_cmp_eq_f32_e64 s4, v17, v21
    dd 0xd4120003, 0x02022b10    ; 0b67c: v_cmp_eq_f32_e64 s3, v16, v21
    dd 0x7c242b0f    ; 0b684: v_cmp_eq_f32_e32 vcc_lo, v15, v21
    dd 0xd41d0002, 0x02022b0e    ; 0b688: v_cmp_neq_f32_e64 s2, v14, v21
    dd 0xbe870805    ; 0b690: s_ctz_i32_b32 s7, s5
    dd 0xd5010015, 0x00110680    ; 0b694: v_cndmask_b32_e64 v21, 0, 3, s4
    dd 0xbf078005    ; 0b69c: s_cmp_lg_u32 s5, 0
    dd 0x98068007    ; 0b6a0: s_cselect_b32 s6, s7, 0
    dd 0x8108c105    ; 0b6a4: s_add_co_i32 s8, s5, -1
    dd 0xbf8700a1    ; 0b6a8: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd5010015, 0x000d0515    ; 0b6ac: v_cndmask_b32_e64 v21, v21, 2, s3
    dd 0x8b080805    ; 0b6b4: s_and_b32 s8, s5, s8
    dd 0xd5010015, 0x01a90315    ; 0b6b8: v_cndmask_b32_e64 v21, v21, 1, vcc_lo
    dd 0xbf870091    ; 0b6c0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010015, 0x000a2a80    ; 0b6c4: v_cndmask_b32_e64 v21, 0, v21, s2
    dd 0x382c6b15    ; 0b6cc: v_or_b32_e32 v22, v21, v53
    dd 0xbfa20678    ; 0b6d0: s_cbranch_scc1 1656
    dd 0xd5010017, 0x00120b02    ; 0b6d4: v_cndmask_b32_e64 v23, v2, v5, s4
    dd 0xbf8701a2    ; 0b6dc: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xd760000e, 0x02000d16    ; 0b6e0: v_readlane_b32 s14, v22, s6
    dd 0xd44a0004, 0x02020206    ; 0b6e8: v_cmp_eq_u32_e64 s4, s6, v1
    dd 0xd5010016, 0x000e0917    ; 0b6f0: v_cndmask_b32_e64 v22, v23, v4, s3
    dd 0xbf870091    ; 0b6f8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x022c0716    ; 0b6fc: v_cndmask_b32_e32 v22, v22, v3, vcc_lo
    dd 0xd5010016, 0x000a2d02    ; 0b700: v_cndmask_b32_e64 v22, v2, v22, s2
    dd 0xbf870001    ; 0b708: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd760000c, 0x02000d16    ; 0b70c: v_readlane_b32 s12, v22, s6
    dd 0xbe862004    ; 0b714: s_and_saveexec_b32 s6, s4
    dd 0xbfa50018    ; 0b718: s_cbranch_execz 24
    dd 0xd44d0003, 0x02022a80    ; 0b71c: v_cmp_ne_u32_e64 s3, 0, v21
    dd 0xd44d0004, 0x02022a82    ; 0b724: v_cmp_ne_u32_e64 s4, 2, v21
    dd 0xd44d0005, 0x02022a83    ; 0b72c: v_cmp_ne_u32_e64 s5, 3, v21
    dd 0x8b026a02    ; 0b734: s_and_b32 s2, s2, vcc_lo
    dd 0xbf870149    ; 0b738: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_3) | instid1(VALU_DEP_2)
    dd 0xd501000f, 0x0009ff0f, 0xff800000    ; 0b73c: v_cndmask_b32_e64 v15, v15, 0xff800000, s2
    dd 0xd501000e, 0x000e1cff, 0xff800000    ; 0b748: v_cndmask_b32_e64 v14, 0xff800000, v14, s3
    dd 0xd5010010, 0x001220ff, 0xff800000    ; 0b754: v_cndmask_b32_e64 v16, 0xff800000, v16, s4
    dd 0xd5010011, 0x001622ff, 0xff800000    ; 0b760: v_cndmask_b32_e64 v17, 0xff800000, v17, s5
    dd 0xd62a0012, 0x04421f0e    ; 0b76c: v_max3_num_f32 v18, v14, v15, v16
    dd 0xbf870001    ; 0b774: s_delay_alu instid0(VALU_DEP_1)
    dd 0x2c242312    ; 0b778: v_max_num_f32_e32 v18, v18, v17
    dd 0x8c7e067e    ; 0b77c: s_or_b32 exec_lo, exec_lo, s6
    dd 0xbf870121    ; 0b780: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x7e2a02fa, 0xff016112    ; 0b784: v_mov_b32_dpp v21, v18 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xd62a0016, 0x042a2913    ; 0b78c: v_max3_num_f32 v22, v19, v20, v10
    dd 0x2c2a2b12    ; 0b794: v_max_num_f32_e32 v21, v18, v21
    dd 0xbf870112    ; 0b798: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x2c2e1716    ; 0b79c: v_max_num_f32_e32 v23, v22, v11
    dd 0x7e2c02fa, 0xff016215    ; 0b7a0: v_mov_b32_dpp v22, v21 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870092    ; 0b7a8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x7e3002fa, 0xff016117    ; 0b7ac: v_mov_b32_dpp v24, v23 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xca942d15, 0x15163117    ; 0b7b4: v_dual_max_num_f32 v21, v21, v22 :: v_dual_max_num_f32 v22, v23, v24
    dd 0xbf870111    ; 0b7bc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x7e3002fa, 0xff016415    ; 0b7c0: v_mov_b32_dpp v24, v21 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0x7e3202fa, 0xff016216    ; 0b7c8: v_mov_b32_dpp v25, v22 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0b7d0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xca943115, 0x15163316    ; 0b7d4: v_dual_max_num_f32 v21, v21, v24 :: v_dual_max_num_f32 v22, v22, v25
    dd 0x7e3002fa, 0xff016815    ; 0b7dc: v_mov_b32_dpp v24, v21 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf870092    ; 0b7e4: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x7e3202fa, 0xff016416    ; 0b7e8: v_mov_b32_dpp v25, v22 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xca943115, 0x15183316    ; 0b7f0: v_dual_max_num_f32 v21, v21, v24 :: v_dual_max_num_f32 v24, v22, v25
    dd 0xbf880f9f    ; 0b7f8: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x1600150d    ; 0b7fc: ds_bpermute_b32 v22, v13, v21
    dd 0x7e3202fa, 0xff016818    ; 0b804: v_mov_b32_dpp v25, v24 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf8700d1    ; 0b80c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_4) | instid1(VALU_DEP_1)
    dd 0x2c303318    ; 0b810: v_max_num_f32_e32 v24, v24, v25
    dd 0xbf880f9f    ; 0b814: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x1900180d    ; 0b818: ds_bpermute_b32 v25, v13, v24
    dd 0xbfc60000    ; 0b820: s_wait_dscnt 0x0
    dd 0x2c303318    ; 0b824: v_max_num_f32_e32 v24, v24, v25
    dd 0xd4120005, 0x02023117    ; 0b828: v_cmp_eq_f32_e64 s5, v23, v24
    dd 0xd4120004, 0x0202310b    ; 0b830: v_cmp_eq_f32_e64 s4, v11, v24
    dd 0xd4120003, 0x0202310a    ; 0b838: v_cmp_eq_f32_e64 s3, v10, v24
    dd 0x7c243114    ; 0b840: v_cmp_eq_f32_e32 vcc_lo, v20, v24
    dd 0xd41d0002, 0x02023113    ; 0b844: v_cmp_neq_f32_e64 s2, v19, v24
    dd 0xbe870805    ; 0b84c: s_ctz_i32_b32 s7, s5
    dd 0xd5010017, 0x00110680    ; 0b850: v_cndmask_b32_e64 v23, 0, 3, s4
    dd 0xbf078005    ; 0b858: s_cmp_lg_u32 s5, 0
    dd 0x98068007    ; 0b85c: s_cselect_b32 s6, s7, 0
    dd 0x8108c105    ; 0b860: s_add_co_i32 s8, s5, -1
    dd 0xbf8700a1    ; 0b864: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd5010017, 0x000d0517    ; 0b868: v_cndmask_b32_e64 v23, v23, 2, s3
    dd 0x8b080805    ; 0b870: s_and_b32 s8, s5, s8
    dd 0xd5010017, 0x01a90317    ; 0b874: v_cndmask_b32_e64 v23, v23, 1, vcc_lo
    dd 0xbf8700a1    ; 0b87c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd5010017, 0x000a2e80    ; 0b880: v_cndmask_b32_e64 v23, 0, v23, s2
    dd 0xbf88ff83    ; 0b888: s_wait_alu depctr_vm_vsrc(0)
    dd 0x38306b17    ; 0b88c: v_or_b32_e32 v24, v23, v53
    dd 0xbfa2062e    ; 0b890: s_cbranch_scc1 1582
    dd 0xd5010019, 0x00121306    ; 0b894: v_cndmask_b32_e64 v25, v6, v9, s4
    dd 0xbf8701a2    ; 0b89c: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xd7600011, 0x02000d18    ; 0b8a0: v_readlane_b32 s17, v24, s6
    dd 0xd44a0004, 0x02020206    ; 0b8a8: v_cmp_eq_u32_e64 s4, s6, v1
    dd 0xd5010018, 0x000e1119    ; 0b8b0: v_cndmask_b32_e64 v24, v25, v8, s3
    dd 0xbf870091    ; 0b8b8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x02300f18    ; 0b8bc: v_cndmask_b32_e32 v24, v24, v7, vcc_lo
    dd 0xd5010018, 0x000a3106    ; 0b8c0: v_cndmask_b32_e64 v24, v6, v24, s2
    dd 0xbf870001    ; 0b8c8: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd760000f, 0x02000d18    ; 0b8cc: v_readlane_b32 s15, v24, s6
    dd 0xbe862004    ; 0b8d4: s_and_saveexec_b32 s6, s4
    dd 0xbfa50014    ; 0b8d8: s_cbranch_execz 20
    dd 0xd44d0003, 0x02022e80    ; 0b8dc: v_cmp_ne_u32_e64 s3, 0, v23
    dd 0xd44d0004, 0x02022e82    ; 0b8e4: v_cmp_ne_u32_e64 s4, 2, v23
    dd 0xd44d0005, 0x02022e83    ; 0b8ec: v_cmp_ne_u32_e64 s5, 3, v23
    dd 0x8b026a02    ; 0b8f4: s_and_b32 s2, s2, vcc_lo
    dd 0xbf870009    ; 0b8f8: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xd5010014, 0x0009ff14, 0xff800000    ; 0b8fc: v_cndmask_b32_e64 v20, v20, 0xff800000, s2
    dd 0xd5010013, 0x000e26ff, 0xff800000    ; 0b908: v_cndmask_b32_e64 v19, 0xff800000, v19, s3
    dd 0xd501000a, 0x001214ff, 0xff800000    ; 0b914: v_cndmask_b32_e64 v10, 0xff800000, v10, s4
    dd 0xd501000b, 0x001616ff, 0xff800000    ; 0b920: v_cndmask_b32_e64 v11, 0xff800000, v11, s5
    dd 0x8c7e067e    ; 0b92c: s_or_b32 exec_lo, exec_lo, s6
    dd 0x2c2a2d15    ; 0b930: v_max_num_f32_e32 v21, v21, v22
    dd 0xbf870001    ; 0b934: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd4120005, 0x02022b12    ; 0b938: v_cmp_eq_f32_e64 s5, v18, v21
    dd 0xd4120004, 0x02022b11    ; 0b940: v_cmp_eq_f32_e64 s4, v17, v21
    dd 0xd4120003, 0x02022b10    ; 0b948: v_cmp_eq_f32_e64 s3, v16, v21
    dd 0x7c242b0f    ; 0b950: v_cmp_eq_f32_e32 vcc_lo, v15, v21
    dd 0xd41d0002, 0x02022b0e    ; 0b954: v_cmp_neq_f32_e64 s2, v14, v21
    dd 0xbe870805    ; 0b95c: s_ctz_i32_b32 s7, s5
    dd 0xd5010015, 0x00110680    ; 0b960: v_cndmask_b32_e64 v21, 0, 3, s4
    dd 0xbf078005    ; 0b968: s_cmp_lg_u32 s5, 0
    dd 0x98068007    ; 0b96c: s_cselect_b32 s6, s7, 0
    dd 0x8108c105    ; 0b970: s_add_co_i32 s8, s5, -1
    dd 0xbf8700a1    ; 0b974: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd5010015, 0x000d0515    ; 0b978: v_cndmask_b32_e64 v21, v21, 2, s3
    dd 0x8b080805    ; 0b980: s_and_b32 s8, s5, s8
    dd 0xd5010015, 0x01a90315    ; 0b984: v_cndmask_b32_e64 v21, v21, 1, vcc_lo
    dd 0xbf870091    ; 0b98c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010015, 0x000a2a80    ; 0b990: v_cndmask_b32_e64 v21, 0, v21, s2
    dd 0x382c6b15    ; 0b998: v_or_b32_e32 v22, v21, v53
    dd 0xbfa20611    ; 0b99c: s_cbranch_scc1 1553
    dd 0xd5010017, 0x00120b02    ; 0b9a0: v_cndmask_b32_e64 v23, v2, v5, s4
    dd 0xbf8701a2    ; 0b9a8: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xd7600012, 0x02000d16    ; 0b9ac: v_readlane_b32 s18, v22, s6
    dd 0xd44a0004, 0x02020206    ; 0b9b4: v_cmp_eq_u32_e64 s4, s6, v1
    dd 0xd5010016, 0x000e0917    ; 0b9bc: v_cndmask_b32_e64 v22, v23, v4, s3
    dd 0xbf870091    ; 0b9c4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x022c0716    ; 0b9c8: v_cndmask_b32_e32 v22, v22, v3, vcc_lo
    dd 0xd5010016, 0x000a2d02    ; 0b9cc: v_cndmask_b32_e64 v22, v2, v22, s2
    dd 0xbf870001    ; 0b9d4: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd7600010, 0x02000d16    ; 0b9d8: v_readlane_b32 s16, v22, s6
    dd 0xbe862004    ; 0b9e0: s_and_saveexec_b32 s6, s4
    dd 0xbfa50018    ; 0b9e4: s_cbranch_execz 24
    dd 0xd44d0003, 0x02022a80    ; 0b9e8: v_cmp_ne_u32_e64 s3, 0, v21
    dd 0xd44d0004, 0x02022a82    ; 0b9f0: v_cmp_ne_u32_e64 s4, 2, v21
    dd 0xd44d0005, 0x02022a83    ; 0b9f8: v_cmp_ne_u32_e64 s5, 3, v21
    dd 0x8b026a02    ; 0ba00: s_and_b32 s2, s2, vcc_lo
    dd 0xbf870149    ; 0ba04: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_3) | instid1(VALU_DEP_2)
    dd 0xd501000f, 0x0009ff0f, 0xff800000    ; 0ba08: v_cndmask_b32_e64 v15, v15, 0xff800000, s2
    dd 0xd501000e, 0x000e1cff, 0xff800000    ; 0ba14: v_cndmask_b32_e64 v14, 0xff800000, v14, s3
    dd 0xd5010010, 0x001220ff, 0xff800000    ; 0ba20: v_cndmask_b32_e64 v16, 0xff800000, v16, s4
    dd 0xd5010011, 0x001622ff, 0xff800000    ; 0ba2c: v_cndmask_b32_e64 v17, 0xff800000, v17, s5
    dd 0xd62a0012, 0x04421f0e    ; 0ba38: v_max3_num_f32 v18, v14, v15, v16
    dd 0xbf870001    ; 0ba40: s_delay_alu instid0(VALU_DEP_1)
    dd 0x2c242312    ; 0ba44: v_max_num_f32_e32 v18, v18, v17
    dd 0x8c7e067e    ; 0ba48: s_or_b32 exec_lo, exec_lo, s6
    dd 0xbf870121    ; 0ba4c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x7e2a02fa, 0xff016112    ; 0ba50: v_mov_b32_dpp v21, v18 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xd62a0016, 0x042a2913    ; 0ba58: v_max3_num_f32 v22, v19, v20, v10
    dd 0x2c2a2b12    ; 0ba60: v_max_num_f32_e32 v21, v18, v21
    dd 0xbf870112    ; 0ba64: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x2c2e1716    ; 0ba68: v_max_num_f32_e32 v23, v22, v11
    dd 0x7e2c02fa, 0xff016215    ; 0ba6c: v_mov_b32_dpp v22, v21 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870092    ; 0ba74: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x7e3002fa, 0xff016117    ; 0ba78: v_mov_b32_dpp v24, v23 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xca942d15, 0x15163117    ; 0ba80: v_dual_max_num_f32 v21, v21, v22 :: v_dual_max_num_f32 v22, v23, v24
    dd 0xbf870111    ; 0ba88: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x7e3002fa, 0xff016415    ; 0ba8c: v_mov_b32_dpp v24, v21 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0x7e3202fa, 0xff016216    ; 0ba94: v_mov_b32_dpp v25, v22 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0ba9c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xca943115, 0x15163316    ; 0baa0: v_dual_max_num_f32 v21, v21, v24 :: v_dual_max_num_f32 v22, v22, v25
    dd 0x7e3002fa, 0xff016815    ; 0baa8: v_mov_b32_dpp v24, v21 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf870092    ; 0bab0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x7e3202fa, 0xff016416    ; 0bab4: v_mov_b32_dpp v25, v22 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xca943115, 0x15183316    ; 0babc: v_dual_max_num_f32 v21, v21, v24 :: v_dual_max_num_f32 v24, v22, v25
    dd 0xbf880f9f    ; 0bac4: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x1600150d    ; 0bac8: ds_bpermute_b32 v22, v13, v21
    dd 0x7e3202fa, 0xff016818    ; 0bad0: v_mov_b32_dpp v25, v24 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf8700d1    ; 0bad8: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_4) | instid1(VALU_DEP_1)
    dd 0x2c303318    ; 0badc: v_max_num_f32_e32 v24, v24, v25
    dd 0xbf880f9f    ; 0bae0: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x1900180d    ; 0bae4: ds_bpermute_b32 v25, v13, v24
    dd 0xbfc60000    ; 0baec: s_wait_dscnt 0x0
    dd 0x2c303318    ; 0baf0: v_max_num_f32_e32 v24, v24, v25
    dd 0xd4120004, 0x02023117    ; 0baf4: v_cmp_eq_f32_e64 s4, v23, v24
    dd 0xd4120003, 0x0202310b    ; 0bafc: v_cmp_eq_f32_e64 s3, v11, v24
    dd 0x7c24310a    ; 0bb04: v_cmp_eq_f32_e32 vcc_lo, v10, v24
    dd 0xd4120005, 0x02023114    ; 0bb08: v_cmp_eq_f32_e64 s5, v20, v24
    dd 0xd4120002, 0x02023113    ; 0bb10: v_cmp_eq_f32_e64 s2, v19, v24
    dd 0xbe870804    ; 0bb18: s_ctz_i32_b32 s7, s4
    dd 0xd501000a, 0x000d0680    ; 0bb1c: v_cndmask_b32_e64 v10, 0, 3, s3
    dd 0xbf078004    ; 0bb24: s_cmp_lg_u32 s4, 0
    dd 0x98088007    ; 0bb28: s_cselect_b32 s8, s7, 0
    dd 0x8106c104    ; 0bb2c: s_add_co_i32 s6, s4, -1
    dd 0xbf8700a1    ; 0bb30: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd501000a, 0x01a9050a    ; 0bb34: v_cndmask_b32_e64 v10, v10, 2, vcc_lo
    dd 0x8b060604    ; 0bb3c: s_and_b32 s6, s4, s6
    dd 0xd501000a, 0x0015030a    ; 0bb40: v_cndmask_b32_e64 v10, v10, 1, s5
    dd 0xbf870091    ; 0bb48: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501000a, 0x0009010a    ; 0bb4c: v_cndmask_b32_e64 v10, v10, 0, s2
    dd 0x38146b0a    ; 0bb54: v_or_b32_e32 v10, v10, v53
    dd 0xbfa205c8    ; 0bb58: s_cbranch_scc1 1480
    dd 0xcf289115, 0x00160106, 0x0903090b    ; 0bb5c: v_dual_max_num_f32 v11, v21, v22 :: v_dual_cndmask_b32 v9, v6, v9, s3
    dd 0xbf870112    ; 0bb68: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd7600014, 0x0200110a    ; 0bb6c: v_readlane_b32 s20, v10, s8
    dd 0xd4120007, 0x02021712    ; 0bb74: v_cmp_eq_f32_e64 s7, v18, v11
    dd 0xbf870003    ; 0bb7c: s_delay_alu instid0(VALU_DEP_3)
    dd 0x02101109    ; 0bb80: v_cndmask_b32_e32 v8, v9, v8, vcc_lo
    dd 0xd4120006, 0x02021711    ; 0bb84: v_cmp_eq_f32_e64 s6, v17, v11
    dd 0xd4120004, 0x02021710    ; 0bb8c: v_cmp_eq_f32_e64 s4, v16, v11
    dd 0xd4120003, 0x0202170f    ; 0bb94: v_cmp_eq_f32_e64 s3, v15, v11
    dd 0x7c24170e    ; 0bb9c: v_cmp_eq_f32_e32 vcc_lo, v14, v11
    dd 0xd5010007, 0x00160f08    ; 0bba0: v_cndmask_b32_e64 v7, v8, v7, s5
    dd 0xd5010008, 0x00190680    ; 0bba8: v_cndmask_b32_e64 v8, 0, 3, s6
    dd 0xbe850807    ; 0bbb0: s_ctz_i32_b32 s5, s7
    dd 0xbf078007    ; 0bbb4: s_cmp_lg_u32 s7, 0
    dd 0xbf870112    ; 0bbb8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010006, 0x000a0d07    ; 0bbbc: v_cndmask_b32_e64 v6, v7, v6, s2
    dd 0xd5010007, 0x00110508    ; 0bbc4: v_cndmask_b32_e64 v7, v8, 2, s4
    dd 0x98158005    ; 0bbcc: s_cselect_b32 s21, s5, 0
    dd 0x8102c107    ; 0bbd0: s_add_co_i32 s2, s7, -1
    dd 0xbf870112    ; 0bbd4: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd7600013, 0x02001106    ; 0bbd8: v_readlane_b32 s19, v6, s8
    dd 0xd5010006, 0x000d0307    ; 0bbe0: v_cndmask_b32_e64 v6, v7, 1, s3
    dd 0x8b020207    ; 0bbe8: s_and_b32 s2, s7, s2
    dd 0xbf870091    ; 0bbec: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010006, 0x01a90106    ; 0bbf0: v_cndmask_b32_e64 v6, v6, 0, vcc_lo
    dd 0x380c6b06    ; 0bbf8: v_or_b32_e32 v6, v6, v53
    dd 0xbfa205c5    ; 0bbfc: s_cbranch_scc1 1477
    dd 0xd44a0005, 0x02020280    ; 0bc00: v_cmp_eq_u32_e64 s5, 0, v1
    dd 0xd44a0007, 0x02020281    ; 0bc08: v_cmp_eq_u32_e64 s7, 1, v1
    dd 0xd44a0008, 0x02020282    ; 0bc10: v_cmp_eq_u32_e64 s8, 2, v1
    dd 0xd5010005, 0x001a0b02    ; 0bc18: v_cndmask_b32_e64 v5, v2, v5, s6
    dd 0xd7600006, 0x02002b06    ; 0bc20: v_readlane_b32 s6, v6, s21
    dd 0xd44c0002, 0x02020283    ; 0bc28: v_cmp_gt_u32_e64 s2, 3, v1
    dd 0xd5010006, 0x00141880    ; 0bc30: v_cndmask_b32_e64 v6, 0, s12, s5
    dd 0xd5010007, 0x00141680    ; 0bc38: v_cndmask_b32_e64 v7, 0, s11, s5
    dd 0xd5010008, 0x00141c80    ; 0bc40: v_cndmask_b32_e64 v8, 0, s14, s5
    dd 0xd5010009, 0x00141a80    ; 0bc48: v_cndmask_b32_e64 v9, 0, s13, s5
    dd 0xd5010004, 0x00120905    ; 0bc50: v_cndmask_b32_e64 v4, v5, v4, s4
    dd 0xd5010005, 0x001c2106    ; 0bc58: v_cndmask_b32_e64 v5, v6, s16, s7
    dd 0xd5010006, 0x001c1f07    ; 0bc60: v_cndmask_b32_e64 v6, v7, s15, s7
    dd 0xd5010007, 0x001c2508    ; 0bc68: v_cndmask_b32_e64 v7, v8, s18, s7
    dd 0xd5010009, 0x001c2309    ; 0bc70: v_cndmask_b32_e64 v9, v9, s17, s7
    dd 0xd5010003, 0x000e0704    ; 0bc78: v_cndmask_b32_e64 v3, v4, v3, s3
    dd 0xaa848322    ; 0bc80: s_mul_u64 s[4:5], s[34:35], 3
    dd 0xd501000b, 0x00202706    ; 0bc84: v_cndmask_b32_e64 v11, v6, s19, s8
    dd 0xd5010008, 0x00200d07    ; 0bc8c: v_cndmask_b32_e64 v8, v7, s6, s8
    dd 0xd501000a, 0x00202909    ; 0bc94: v_cndmask_b32_e64 v10, v9, s20, s8
    dd 0x02040503    ; 0bc9c: v_cndmask_b32_e32 v2, v3, v2, vcc_lo
    dd 0xbf870091    ; 0bca0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd7600003, 0x02002b02    ; 0bca4: v_readlane_b32 s3, v2, s21
    dd 0xd5010009, 0x00200705    ; 0bcac: v_cndmask_b32_e64 v9, v5, s3, s8
    dd 0xbe862002    ; 0bcb4: s_and_saveexec_b32 s6, s2
    dd 0xbfa5047d    ; 0bcb8: s_cbranch_execz 1149
    dd 0xd60b0002, 0x04050733    ; 0bcbc: v_mad_u32_u24 v2, v51, 3, v1
    dd 0x7e060280    ; 0bcc4: v_mov_b32_e32 v3, 0
    dd 0xa007800b    ; 0bcc8: s_add_f32 s7, s11, 0
    dd 0x8b087e46    ; 0bccc: s_and_b32 s8, s70, exec_lo
    dd 0xbf88ff83    ; 0bcd0: s_wait_alu depctr_vm_vsrc(0)
    dd 0x301a0482    ; 0bcd4: v_lshlrev_b32_e32 v13, 2, v2
    dd 0x50080404    ; 0bcd8: v_add_nc_u64_e32 v[4:5], s[4:5], v[2:3]
    dd 0xa0070f07    ; 0bcdc: s_add_f32 s7, s7, s15
    dd 0xbf881f9f    ; 0bce0: s_wait_alu depctr_va_vdst(1)
    dd 0xd8347400, 0x00000a0d    ; 0bce4: ds_store_b32 v13, v10 offset:29696
    dd 0xa0071307    ; 0bcec: s_add_f32 s7, s7, s19
    dd 0x3e080882    ; 0bcf0: v_lshlrev_b64_e32 v[4:5], 2, v[4:5]
    dd 0xbf87009a    ; 0bcf4: s_delay_alu instid0(SALU_CYCLE_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xa007ff07, 0x1e3ce508    ; 0bcf8: s_add_f32 s7, s7, 0x1e3ce508
    dd 0x500c0836    ; 0bd00: v_add_nc_u64_e32 v[6:7], s[54:55], v[4:5]
    dd 0x50080838    ; 0bd04: v_add_nc_u64_e32 v[4:5], s[56:57], v[4:5]
    dd 0xbf870129    ; 0bd08: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xd6fc7c03, 0x042c0e07    ; 0bd0c: v_div_scale_f32 v3, null, s7, s7, v11
    dd 0xd6fc6a0e, 0x042c0f0b    ; 0bd14: v_div_scale_f32 v14, vcc_lo, v11, s7, v11
    dd 0x7e1e5503    ; 0bd1c: v_rcp_f32_e32 v15, v3
    dd 0x7e000000    ; 0bd20: v_nop
    dd 0xbf870095    ; 0bd24: s_delay_alu instid0(TRANS32_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6130010, 0x23ca1f03    ; 0bd28: v_fma_f32 v16, -v3, v15, 1.0
    dd 0x561e1f10    ; 0bd30: v_fmac_f32_e32 v15, v16, v15
    dd 0xbf870091    ; 0bd34: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x10201f0e    ; 0bd38: v_mul_f32_e32 v16, v14, v15
    dd 0xd6130011, 0x243a2103    ; 0bd3c: v_fma_f32 v17, -v3, v16, v14
    dd 0xbf870091    ; 0bd44: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x56201f11    ; 0bd48: v_fmac_f32_e32 v16, v17, v15
    dd 0xd6130003, 0x243a2103    ; 0bd4c: v_fma_f32 v3, -v3, v16, v14
    dd 0xbf870091    ; 0bd54: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6370003, 0x04421f03    ; 0bd58: v_div_fmas_f32 v3, v3, v15, v16
    dd 0xd6270003, 0x042c0f03    ; 0bd60: v_div_fixup_f32 v3, v3, s7, v11
    dd 0xbf870001    ; 0bd68: s_delay_alu instid0(VALU_DEP_1)
    dd 0x10060645    ; 0bd6c: v_mul_f32_e32 v3, s69, v3
    dd 0xbfa1043b    ; 0bd70: s_cbranch_scc0 1083
    dd 0xbf880f9f    ; 0bd74: s_wait_alu depctr_va_vdst(0)
    dd 0xee06807c, 0x05000000, 0x00000006    ; 0bd78: global_store_b32 v[6:7], v10, off
    dd 0xee06807c, 0x01800000, 0x00000004    ; 0bd84: global_store_b32 v[4:5], v3, off
    dd 0xbfc50000    ; 0bd90: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 0bd94: s_wait_alu depctr_vm_vsrc(0)
    dd 0x38081aff, 0x00011c00    ; 0bd98: v_or_b32_e32 v4, 0x11c00, v13
    dd 0x4a0a1aff, 0x00011d80    ; 0bda0: v_add_nc_u32_e32 v5, 0x11d80, v13
    dd 0xbf881f9f    ; 0bda8: s_wait_alu depctr_va_vdst(1)
    dd 0xd8340000, 0x00000a04    ; 0bdac: ds_store_b32 v4, v10
    dd 0xbf880f9f    ; 0bdb4: s_wait_alu depctr_va_vdst(0)
    dd 0xd8340000, 0x00000305    ; 0bdb8: ds_store_b32 v5, v3
    dd 0xbfa0042f    ; 0bdc0: s_branch 1071
    dd 0x7e120280    ; 0bdc4: v_mov_b32_e32 v9, 0
    dd 0xbe820080    ; 0bdc8: s_mov_b32 s2, 0
    dd 0xbf870009    ; 0bdcc: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbf068102    ; 0bdd0: s_cmp_eq_u32 s2, 1
    dd 0x986a80c1    ; 0bdd4: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf068202    ; 0bdd8: s_cmp_eq_u32 s2, 2
    dd 0x02100702    ; 0bddc: v_cndmask_b32_e32 v8, v2, v3, vcc_lo
    dd 0x986a80c1    ; 0bde0: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf068302    ; 0bde4: s_cmp_eq_u32 s2, 3
    dd 0x980180c1    ; 0bde8: s_cselect_b32 s1, -1, 0
    dd 0xbf8700c1    ; 0bdec: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_1)
    dd 0x02100908    ; 0bdf0: v_cndmask_b32_e32 v8, v8, v4, vcc_lo
    dd 0xbf068402    ; 0bdf4: s_cmp_eq_u32 s2, 4
    dd 0x986a80c1    ; 0bdf8: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf068502    ; 0bdfc: s_cmp_eq_u32 s2, 5
    dd 0xd5010008, 0x00060b08    ; 0be00: v_cndmask_b32_e64 v8, v8, v5, s1
    dd 0x980180c1    ; 0be08: s_cselect_b32 s1, -1, 0
    dd 0x81028102    ; 0be0c: s_add_co_i32 s2, s2, 1
    dd 0xbf870099    ; 0be10: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xbf06023e    ; 0be14: s_cmp_eq_u32 s62, s2
    dd 0x02100d08    ; 0be18: v_cndmask_b32_e32 v8, v8, v6, vcc_lo
    dd 0xbf88ff83    ; 0be1c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870091    ; 0be20: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501000a, 0x00060f08    ; 0be24: v_cndmask_b32_e64 v10, v8, v7, s1
    dd 0x3416149f    ; 0be2c: v_ashrrev_i32_e32 v11, 31, v10
    dd 0xbf870001    ; 0be30: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd652000a, 0x0439050a    ; 0be34: v_lshl_add_u64 v[10:11], v[10:11], 2, v[14:15]
    dd 0xbf880f9f    ; 0be3c: s_wait_alu depctr_va_vdst(0)
    dd 0xee05007c, 0x00000008, 0x0000000a    ; 0be40: global_load_b32 v8, v[10:11], off
    dd 0xbfc00000    ; 0be4c: s_wait_loadcnt 0x0
    dd 0x06121109    ; 0be50: v_add_f32_e32 v9, v9, v8
    dd 0xbfa1ffdd    ; 0be54: s_cbranch_scc0 65501
    dd 0xd72c0008, 0x02007d00    ; 0be58: v_mul_lo_u32 v8, v0, s62
    dd 0xbf06813e    ; 0be60: s_cmp_eq_u32 s62, 1
    dd 0xbf8701d2    ; 0be64: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_4) | instid1(VALU_DEP_3)
    dd 0x062412ff, 0x1e3ce508    ; 0be68: v_add_f32_e32 v18, 0x1e3ce508, v9
    dd 0xbe830080    ; 0be70: s_mov_b32 s3, 0
    dd 0x7e120280    ; 0be74: v_mov_b32_e32 v9, 0
    dd 0x980180c1    ; 0be78: s_cselect_b32 s1, -1, 0
    dd 0xbe82003e    ; 0be7c: s_mov_b32 s2, s62
    dd 0x30261082    ; 0be80: v_lshlrev_b32_e32 v19, 2, v8
    dd 0xbf88ff83    ; 0be84: s_wait_alu depctr_vm_vsrc(0)
    dd 0x3e141082    ; 0be88: v_lshlrev_b64_e32 v[10:11], 2, v[8:9]
    dd 0xaa840222    ; 0be8c: s_mul_u64 s[4:5], s[34:35], s[2:3]
    dd 0xbf870481    ; 0be90: s_delay_alu instid0(VALU_DEP_1) | instid1(SALU_CYCLE_1)
    dd 0xd652000c, 0x04290404    ; 0be94: v_lshl_add_u64 v[12:13], s[4:5], 2, v[10:11]
    dd 0xbf870001    ; 0be9c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x50141836    ; 0bea0: v_add_nc_u64_e32 v[10:11], s[54:55], v[12:13]
    dd 0x50181838    ; 0bea4: v_add_nc_u64_e32 v[12:13], s[56:57], v[12:13]
    dd 0xbfa0001e    ; 0bea8: s_branch 30
    dd 0xee06807c, 0x08080000, 0x0000000a    ; 0beac: global_store_b32 v[10:11], v16, off scope:SCOPE_DEV
    dd 0xbfc50000    ; 0beb8: s_wait_xcnt 0x0
    dd 0xbf880f9f    ; 0bebc: s_wait_alu depctr_va_vdst(0)
    dd 0xee06807c, 0x04880000, 0x0000000c    ; 0bec0: global_store_b32 v[12:13], v9, off scope:SCOPE_DEV
    dd 0xbf88ff83    ; 0becc: s_wait_alu depctr_vm_vsrc(0)
    dd 0x50141484    ; 0bed0: v_add_nc_u64_e32 v[10:11], 4, v[10:11]
    dd 0xbfc50000    ; 0bed4: s_wait_xcnt 0x0
    dd 0x50181884    ; 0bed8: v_add_nc_u64_e32 v[12:13], 4, v[12:13]
    dd 0xcf410003, 0x00080084, 0x13001309    ; 0bedc: v_dual_add_nc_u32 v9, s3, v8 :: v_dual_add_nc_u32 v19, 4, v19
    dd 0x81038103    ; 0bee8: s_add_co_i32 s3, s3, 1
    dd 0xbf870099    ; 0beec: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xbf06033e    ; 0bef0: s_cmp_eq_u32 s62, s3
    dd 0x32221283    ; 0bef4: v_lshrrev_b32_e32 v17, 3, v9
    dd 0xd5180009, 0x02010309    ; 0bef8: v_lshlrev_b32_e64 v9, v9, 1
    dd 0xbf870092    ; 0bf00: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x362222ff, 0x1ffffffc    ; 0bf04: v_and_b32_e32 v17, 0x1ffffffc, v17
    dd 0xd6350010, 0x04451910    ; 0bf0c: v_mad_u32 v16, v16, 12, v17
    dd 0xbf880f9f    ; 0bf14: s_wait_alu depctr_va_vdst(0)
    dd 0xd8286200, 0x00000910    ; 0bf18: ds_or_b32 v16, v9 offset:25088
    dd 0xbfa20052    ; 0bf20: s_cbranch_scc1 82
    dd 0xbf068103    ; 0bf24: s_cmp_eq_u32 s3, 1
    dd 0x986a80c1    ; 0bf28: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf068203    ; 0bf2c: s_cmp_eq_u32 s3, 2
    dd 0xbf88ff83    ; 0bf30: s_wait_alu depctr_vm_vsrc(0)
    dd 0x02120702    ; 0bf34: v_cndmask_b32_e32 v9, v2, v3, vcc_lo
    dd 0x986a80c1    ; 0bf38: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf068303    ; 0bf3c: s_cmp_eq_u32 s3, 3
    dd 0x980280c1    ; 0bf40: s_cselect_b32 s2, -1, 0
    dd 0xbf8700c1    ; 0bf44: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_1)
    dd 0x02120909    ; 0bf48: v_cndmask_b32_e32 v9, v9, v4, vcc_lo
    dd 0xbf068403    ; 0bf4c: s_cmp_eq_u32 s3, 4
    dd 0x986a80c1    ; 0bf50: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf068503    ; 0bf54: s_cmp_eq_u32 s3, 5
    dd 0xd5010009, 0x000a0b09    ; 0bf58: v_cndmask_b32_e64 v9, v9, v5, s2
    dd 0x980280c1    ; 0bf60: s_cselect_b32 s2, -1, 0
    dd 0x8b047e46    ; 0bf64: s_and_b32 s4, s70, exec_lo
    dd 0xbf870091    ; 0bf68: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x02120d09    ; 0bf6c: v_cndmask_b32_e32 v9, v9, v6, vcc_lo
    dd 0xd5010010, 0x000a0f09    ; 0bf70: v_cndmask_b32_e64 v16, v9, v7, s2
    dd 0xbf870001    ; 0bf78: s_delay_alu instid0(VALU_DEP_1)
    dd 0x3422209f    ; 0bf7c: v_ashrrev_i32_e32 v17, 31, v16
    dd 0xbf881f9f    ; 0bf80: s_wait_alu depctr_va_vdst(1)
    dd 0xd8347400, 0x00001013    ; 0bf84: ds_store_b32 v19, v16 offset:29696
    dd 0xd6520014, 0x04390510    ; 0bf8c: v_lshl_add_u64 v[20:21], v[16:17], 2, v[14:15]
    dd 0xbf880f9f    ; 0bf94: s_wait_alu depctr_va_vdst(0)
    dd 0xee05007c, 0x00000009, 0x00000014    ; 0bf98: global_load_b32 v9, v[20:21], off
    dd 0xbfc00000    ; 0bfa4: s_wait_loadcnt 0x0
    dd 0xd6fc7c11, 0x04262512    ; 0bfa8: v_div_scale_f32 v17, null, v18, v18, v9
    dd 0xbf88ff83    ; 0bfb0: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbfc50000    ; 0bfb4: s_wait_xcnt 0x0
    dd 0xd6fc6a14, 0x04262509    ; 0bfb8: v_div_scale_f32 v20, vcc_lo, v9, v18, v9
    dd 0xbf8702a2    ; 0bfc0: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(TRANS32_DEP_1)
    dd 0x7e2a5511    ; 0bfc4: v_rcp_f32_e32 v21, v17
    dd 0x7e000000    ; 0bfc8: v_nop
    dd 0xd6130016, 0x23ca2b11    ; 0bfcc: v_fma_f32 v22, -v17, v21, 1.0
    dd 0xbf870091    ; 0bfd4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x562a2b16    ; 0bfd8: v_fmac_f32_e32 v21, v22, v21
    dd 0x102c2b14    ; 0bfdc: v_mul_f32_e32 v22, v20, v21
    dd 0xbf870091    ; 0bfe0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6130017, 0x24522d11    ; 0bfe4: v_fma_f32 v23, -v17, v22, v20
    dd 0x562c2b17    ; 0bfec: v_fmac_f32_e32 v22, v23, v21
    dd 0xbf870091    ; 0bff0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6130011, 0x24522d11    ; 0bff4: v_fma_f32 v17, -v17, v22, v20
    dd 0xd6370011, 0x045a2b11    ; 0bffc: v_div_fmas_f32 v17, v17, v21, v22
    dd 0xbf870091    ; 0c004: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6270011, 0x04262511    ; 0c008: v_div_fixup_f32 v17, v17, v18, v9
    dd 0xd5010009, 0x00061311    ; 0c010: v_cndmask_b32_e64 v9, v17, v9, s1
    dd 0xbf870001    ; 0c018: s_delay_alu instid0(VALU_DEP_1)
    dd 0x10121245    ; 0c01c: v_mul_f32_e32 v9, s69, v9
    dd 0xbfa1ffa2    ; 0c020: s_cbranch_scc0 65442
    dd 0xee06807c, 0x08000000, 0x0000000a    ; 0c024: global_store_b32 v[10:11], v16, off
    dd 0xbf880f9f    ; 0c030: s_wait_alu depctr_va_vdst(0)
    dd 0xee06807c, 0x04800000, 0x0000000c    ; 0c034: global_store_b32 v[12:13], v9, off
    dd 0x4a2226ff, 0x00011c00    ; 0c040: v_add_nc_u32_e32 v17, 0x11c00, v19
    dd 0x4a2826ff, 0x00011d80    ; 0c048: v_add_nc_u32_e32 v20, 0x11d80, v19
    dd 0xbf881f9f    ; 0c050: s_wait_alu depctr_va_vdst(1)
    dd 0xd8340000, 0x00001011    ; 0c054: ds_store_b32 v17, v16
    dd 0xbf880f9f    ; 0c05c: s_wait_alu depctr_va_vdst(0)
    dd 0xd8340000, 0x00000914    ; 0c060: ds_store_b32 v20, v9
    dd 0xbfa0ff98    ; 0c068: s_branch 65432
    dd 0x8c7e127e    ; 0c06c: s_or_b32 exec_lo, exec_lo, s18
    dd 0xbfa0f264    ; 0c070: s_branch 62052
    dd 0xbe832002    ; 0c074: s_and_saveexec_b32 s3, s2
    dd 0xbf870009    ; 0c078: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8d0d037e    ; 0c07c: s_xor_b32 s13, exec_lo, s3
    dd 0xbfa50072    ; 0c080: s_cbranch_execz 114
    dd 0xbfc00000    ; 0c084: s_wait_loadcnt 0x0
    dd 0xbf88ff83    ; 0c088: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf451083, 0x00000082, 0x02000001    ; 0c08c: v_dual_lshlrev_b32 v1, 3, v0 :: v_dual_lshlrev_b32 v2, 2, v0
    dd 0x7c920081    ; 0c098: v_cmp_lt_u32_e32 vcc_lo, 1, v0
    dd 0xd4490003, 0x02020083    ; 0c09c: v_cmp_lt_u32_e64 s3, 3, v0
    dd 0xd4490004, 0x02020087    ; 0c0a4: v_cmp_lt_u32_e64 s4, 7, v0
    dd 0xd4490005, 0x0202008f    ; 0c0ac: v_cmp_lt_u32_e64 s5, 15, v0
    dd 0xd44a0006, 0x0202009f    ; 0c0b4: v_cmp_eq_u32_e64 s6, 31, v0
    dd 0x4a0602ff, 0x00013700    ; 0c0bc: v_add_nc_u32_e32 v3, 0x13700, v1
    dd 0x4a0804ff, 0x0000007c    ; 0c0c4: v_add_nc_u32_e32 v4, 0x7c, v2
    dd 0x4a0a04ff, 0x00000078    ; 0c0cc: v_add_nc_u32_e32 v5, 0x78, v2
    dd 0x4a0c04ff, 0x00000070    ; 0c0d4: v_add_nc_u32_e32 v6, 0x70, v2
    dd 0xbe8e00ff, 0x00000060    ; 0c0dc: s_mov_b32 s14, 0x60
    dd 0xbf870009    ; 0c0e4: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf41200e, 0x000200c0, 0x08140207    ; 0c0e8: v_dual_add_nc_u32 v7, s14, v2 :: v_dual_bitop2_b32 v8, 64, v2 bitop3:0x14
    dd 0x4a1202ff, 0x00013a00    ; 0c0f4: v_add_nc_u32_e32 v9, 0x13a00, v1
    dd 0x360208ff, 0x0000007c    ; 0c0fc: v_and_b32_e32 v1, 0x7c, v4
    dd 0x36080aff, 0x0000007c    ; 0c104: v_and_b32_e32 v4, 0x7c, v5
    dd 0x360a0cff, 0x0000007c    ; 0c10c: v_and_b32_e32 v5, 0x7c, v6
    dd 0x360c0eff, 0x0000007c    ; 0c114: v_and_b32_e32 v6, 0x7c, v7
    dd 0x91077e07    ; 0c11c: s_and_not1_b32 s7, s7, exec_lo
    dd 0x8b060c06    ; 0c120: s_and_b32 s6, s6, s12
    dd 0xbf885f9f    ; 0c124: s_wait_alu depctr_va_vdst(5)
    dd 0xd9d80000, 0x02000003    ; 0c128: ds_load_b64 v[2:3], v3
    dd 0x8c070607    ; 0c130: s_or_b32 s7, s7, s6
    dd 0xbfc60000    ; 0c134: s_wait_dscnt 0x0
    dd 0xcf555090, 0x00020090, 0x0a000307    ; 0c138: v_dual_lshrrev_b32 v7, 16, v2 :: v_dual_lshrrev_b32 v10, 16, v3
    dd 0x361604ff, 0x0000ffff    ; 0c144: v_and_b32_e32 v11, 0xffff, v2
    dd 0xbf88ff83    ; 0c14c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x360606ff, 0x0000ffff    ; 0c150: v_and_b32_e32 v3, 0xffff, v3
    dd 0xbf870092    ; 0c158: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf450090, 0x00020107, 0x07000b02    ; 0c15c: v_dual_lshlrev_b32 v2, 16, v2 :: v_dual_add_nc_u32 v7, v7, v11
    dd 0x4a160707    ; 0c168: v_add_nc_u32_e32 v11, v7, v3
    dd 0xbf870001    ; 0c16c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4a06150b    ; 0c170: v_add_nc_u32_e32 v3, v11, v10
    dd 0xbf880f9f    ; 0c174: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x01000301    ; 0c178: ds_bpermute_b32 v1, v1, v3
    dd 0xbfc60000    ; 0c180: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 0c184: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd5010001, 0x00010101    ; 0c188: v_cndmask_b32_e64 v1, v1, 0, s0
    dd 0xbf870001    ; 0c190: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4a020701    ; 0c194: v_add_nc_u32_e32 v1, v1, v3
    dd 0xbf880f9f    ; 0c198: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x04000104    ; 0c19c: ds_bpermute_b32 v4, v4, v1
    dd 0xbfc60000    ; 0c1a4: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 0c1a8: s_wait_alu depctr_vm_vsrc(0)
    dd 0x02080880    ; 0c1ac: v_cndmask_b32_e32 v4, 0, v4, vcc_lo
    dd 0xbf870001    ; 0c1b0: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4a020304    ; 0c1b4: v_add_nc_u32_e32 v1, v4, v1
    dd 0xbf880f9f    ; 0c1b8: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x04000105    ; 0c1bc: ds_bpermute_b32 v4, v5, v1
    dd 0xbfc60000    ; 0c1c4: s_wait_dscnt 0x0
    dd 0xd5010004, 0x000e0880    ; 0c1c8: v_cndmask_b32_e64 v4, 0, v4, s3
    dd 0xbf88ff83    ; 0c1d0: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870001    ; 0c1d4: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4a020304    ; 0c1d8: v_add_nc_u32_e32 v1, v4, v1
    dd 0xbf880f9f    ; 0c1dc: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x04000106    ; 0c1e0: ds_bpermute_b32 v4, v6, v1
    dd 0xbfc60000    ; 0c1e8: s_wait_dscnt 0x0
    dd 0xd5010004, 0x00120880    ; 0c1ec: v_cndmask_b32_e64 v4, 0, v4, s4
    dd 0xbf88ff83    ; 0c1f4: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870001    ; 0c1f8: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4a020304    ; 0c1fc: v_add_nc_u32_e32 v1, v4, v1
    dd 0xbf880f9f    ; 0c200: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x04000108    ; 0c204: ds_bpermute_b32 v4, v8, v1
    dd 0xbfc60000    ; 0c20c: s_wait_dscnt 0x0
    dd 0xd5010004, 0x00160880    ; 0c210: v_cndmask_b32_e64 v4, 0, v4, s5
    dd 0xbf88ff83    ; 0c218: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870091    ; 0c21c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a020304    ; 0c220: v_add_nc_u32_e32 v1, v4, v1
    dd 0x4c080701    ; 0c224: v_sub_nc_u32_e32 v4, v1, v3
    dd 0xbf870131    ; 0c228: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0x4a060f04    ; 0c22c: v_add_nc_u32_e32 v3, v4, v7
    dd 0x4a0a1704    ; 0c230: v_add_nc_u32_e32 v5, v4, v11
    dd 0xcc0a4002, 0x0a020902    ; 0c234: v_pk_add_u16 v2, v2, v4 op_sel_hi:[1,0]
    dd 0x7f063905    ; 0c23c: v_mov_b16_e32 v3.h, v5.l
    dd 0xbf880f9f    ; 0c240: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340000, 0x00000209    ; 0c244: ds_store_b64 v9, v[2:3]
    dd 0x8c7e0d7e    ; 0c24c: s_or_b32 exec_lo, exec_lo, s13
    dd 0xbfa0f850    ; 0c250: s_branch 63568
    dd 0x8c7e037e    ; 0c254: s_or_b32 exec_lo, exec_lo, s3
    dd 0xbfa0f79b    ; 0c258: s_branch 63387
    dd 0x8c7e0a7e    ; 0c25c: s_or_b32 exec_lo, exec_lo, s10
    dd 0xbfa0e713    ; 0c260: s_branch 59155
    dd 0xbe81007e    ; 0c264: s_mov_b32 s1, exec_lo
    dd 0x7d88000d    ; 0c268: v_cmpx_gt_i32_e32 s13, v0
    dd 0xbfa50125    ; 0c26c: s_cbranch_execz 293
    dd 0xa982ff3a, 0x00000050    ; 0c270: s_add_nc_u64 s[2:3], s[58:59], 0x50
    dd 0xbe840080    ; 0c278: s_mov_b32 s4, 0
    dd 0x7e0a0280    ; 0c27c: v_mov_b32_e32 v5, 0
    dd 0xbe880080    ; 0c280: s_mov_b32 s8, 0
    dd 0xbfa0001a    ; 0c284: s_branch 26
    dd 0x8c7e097e    ; 0c288: s_or_b32 exec_lo, exec_lo, s9
    dd 0xbf88ff83    ; 0c28c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x30080282    ; 0c290: v_lshlrev_b32_e32 v4, 2, v1
    dd 0xbf870001    ; 0c294: s_delay_alu instid0(VALU_DEP_1)
    dd 0x5004090e    ; 0c298: v_add_nc_u64_e32 v[2:3], v[14:15], v[4:5]
    dd 0xbf880f9f    ; 0c29c: s_wait_alu depctr_va_vdst(0)
    dd 0xee06807c, 0x03000000, 0x00001002    ; 0c2a0: global_store_b32 v[2:3], v6, off offset:16
    dd 0xbfc00000    ; 0c2ac: s_wait_loadcnt 0x0
    dd 0xbf850001    ; 0c2b0: s_clause 0x1
    dd 0xee06807c, 0x08000000, 0x00005002    ; 0c2b4: global_store_b32 v[2:3], v16, off offset:80
    dd 0xee06807c, 0x00000000, 0x00009002    ; 0c2c0: global_store_b32 v[2:3], v0, off offset:144
    dd 0xbfc50000    ; 0c2cc: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 0c2d0: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a0000ff, 0x00000100    ; 0c2d4: v_add_nc_u32_e32 v0, 0x100, v0
    dd 0xbf8704a1    ; 0c2dc: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x7c86000d    ; 0c2e0: v_cmp_le_i32_e32 vcc_lo, s13, v0
    dd 0x8c08086a    ; 0c2e4: s_or_b32 s8, vcc_lo, s8
    dd 0x917e087e    ; 0c2e8: s_and_not1_b32 exec_lo, exec_lo, s8
    dd 0xbfa50105    ; 0c2ec: s_cbranch_execz 261
    dd 0xd72c0004, 0x02001900    ; 0c2f0: v_mul_lo_u32 v4, v0, s12
    dd 0xbf88ff83    ; 0c2f8: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e020305    ; 0c2fc: v_mov_b32_e32 v1, v5
    dd 0xbf870191    ; 0c300: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x3e040082    ; 0c304: v_lshlrev_b64_e32 v[2:3], 2, v[0:1]
    dd 0xcf555091, 0x00040095, 0x01000406    ; 0c308: v_dual_lshrrev_b32 v6, 17, v4 :: v_dual_lshrrev_b32 v1, 21, v4
    dd 0xbf870002    ; 0c314: s_delay_alu instid0(VALU_DEP_2)
    dd 0x50100436    ; 0c318: v_add_nc_u64_e32 v[8:9], s[54:55], v[2:3]
    dd 0x5014040a    ; 0c31c: v_add_nc_u64_e32 v[10:11], s[10:11], v[2:3]
    dd 0x50180438    ; 0c320: v_add_nc_u64_e32 v[12:13], s[56:57], v[2:3]
    dd 0xbf880f9f    ; 0c324: s_wait_alu depctr_va_vdst(0)
    dd 0xee05007c, 0x00000002, 0x00000008    ; 0c328: global_load_b32 v2, v[8:9], off
    dd 0xee05007c, 0x00000004, 0x0000000a    ; 0c334: global_load_b32 v4, v[10:11], off
    dd 0xee05007c, 0x00000010, 0x0000000c    ; 0c340: global_load_b32 v16, v[12:13], off
    dd 0xbfc00002    ; 0c34c: s_wait_loadcnt 0x2
    dd 0x30060481    ; 0c350: v_lshlrev_b32_e32 v3, 1, v2
    dd 0xbf870001    ; 0c354: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd60b0001, 0x040dff01, 0x00000300    ; 0c358: v_mad_u32_u24 v1, v1, 0x300, v3
    dd 0x4a0606ff, 0x00013a00    ; 0c364: v_add_nc_u32_e32 v3, 0x13a00, v3
    dd 0xbf881f9f    ; 0c36c: s_wait_alu depctr_va_vdst(1)
    dd 0xd8f07400, 0x01000001    ; 0c370: ds_load_u16 v1, v1 offset:29696
    dd 0xbfc50002    ; 0c378: s_wait_xcnt 0x2
    dd 0xbf880f83    ; 0c37c: s_wait_alu depctr_va_vdst(0) depctr_vm_vsrc(0)
    dd 0xd8f00000, 0x08000003    ; 0c380: ds_load_u16 v8, v3
    dd 0xbfc80101    ; 0c388: s_wait_loadcnt_dscnt 0x101
    dd 0x4a0e0304    ; 0c38c: v_add_nc_u32_e32 v7, v4, v1
    dd 0xbf8700a1    ; 0c390: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xcf552084, 0x0007008f, 0x01400704    ; 0c394: v_dual_lshrrev_b32 v4, 4, v7 :: v_dual_bitop2_b32 v1, 15, v7 bitop3:0x40
    dd 0xbfc60000    ; 0c3a0: s_wait_dscnt 0x0
    dd 0x4a081104    ; 0c3a4: v_add_nc_u32_e32 v4, v4, v8
    dd 0xbf870001    ; 0c3a8: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd6fa000e, 0x00e9ff04, 0x000000d0    ; 0c3ac: v_mad_nc_u64_u32 v[14:15], v4, 0xd0, s[58:59]
    dd 0xbe89007e    ; 0c3b8: s_mov_b32 s9, exec_lo
    dd 0xbfc50000    ; 0c3bc: s_wait_xcnt 0x0
    dd 0x7d940280    ; 0c3c0: v_cmpx_eq_u32_e32 0, v1
    dd 0xbfa5ffb0    ; 0c3c4: s_cbranch_execz 65456
    dd 0xbf88ff83    ; 0c3c8: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a0606ff, 0xfffffa00    ; 0c3cc: v_add_nc_u32_e32 v3, 0xfffffa00, v3
    dd 0xbf880f9f    ; 0c3d4: s_wait_alu depctr_va_vdst(0)
    dd 0xd8f00000, 0x03000003    ; 0c3d8: ds_load_u16 v3, v3
    dd 0xbfc60000    ; 0c3e0: s_wait_dscnt 0x0
    dd 0x4c140f03    ; 0c3e4: v_sub_nc_u32_e32 v10, v3, v7
    dd 0xbf870001    ; 0c3e8: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7c981490    ; 0c3ec: v_cmp_gt_u32_e32 vcc_lo, 16, v10
    dd 0xbf88ff83    ; 0c3f0: s_wait_alu depctr_vm_vsrc(0)
    dd 0x26061490    ; 0c3f4: v_min_u32_e32 v3, 16, v10
    dd 0xbf880f9f    ; 0c3f8: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x01000000, 0x0000000e    ; 0c3fc: global_store_b128 v[14:15], v[2:5], off
    dd 0xbfc50000    ; 0c408: s_wait_xcnt 0x0
    dd 0x8b7e6a7e    ; 0c40c: s_and_b32 exec_lo, exec_lo, vcc_lo
    dd 0xbfa5ff9d    ; 0c410: s_cbranch_execz 65437
    dd 0xbf88ff83    ; 0c414: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a040683    ; 0c418: v_add_nc_u32_e32 v2, 3, v3
    dd 0xbf8700a1    ; 0c41c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x3616049c    ; 0c420: v_and_b32_e32 v11, 28, v2
    dd 0xbe85007e    ; 0c424: s_mov_b32 s5, exec_lo
    dd 0x7d98070b    ; 0c428: v_cmpx_gt_u32_e32 v11, v3
    dd 0xbfa50020    ; 0c42c: s_cbranch_execz 32
    dd 0x4c0e070b    ; 0c430: v_sub_nc_u32_e32 v7, v11, v3
    dd 0x7c981490    ; 0c434: v_cmp_gt_u32_e32 vcc_lo, 16, v10
    dd 0xbe860080    ; 0c438: s_mov_b32 s6, 0
    dd 0xca120105, 0x03021490    ; 0c43c: v_dual_mov_b32 v3, v5 :: v_dual_cndmask_b32 v2, 16, v10
    dd 0xbf870091    ; 0c444: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x30040482    ; 0c448: v_lshlrev_b32_e32 v2, 2, v2
    dd 0xd6fa0002, 0x0409ff04, 0x000000d0    ; 0c44c: v_mad_nc_u64_u32 v[2:3], v4, 0xd0, v[2:3]
    dd 0xbf870001    ; 0c458: s_delay_alu instid0(VALU_DEP_1)
    dd 0x50040402    ; 0c45c: v_add_nc_u64_e32 v[2:3], s[2:3], v[2:3]
    dd 0xbf880f9f    ; 0c460: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850002    ; 0c464: s_clause 0x2
    dd 0xee06807c, 0x03000000, 0xffffc002    ; 0c468: global_store_b32 v[2:3], v6, off offset:-64
    dd 0xee06807c, 0x02800000, 0x00000002    ; 0c474: global_store_b32 v[2:3], v5, off
    dd 0xee06807c, 0x02800000, 0x00004002    ; 0c480: global_store_b32 v[2:3], v5, off offset:64
    dd 0xbfc50000    ; 0c48c: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 0c490: s_wait_alu depctr_vm_vsrc(0)
    dd 0x50040484    ; 0c494: v_add_nc_u64_e32 v[2:3], 4, v[2:3]
    dd 0x4a0e0ec1    ; 0c498: v_add_nc_u32_e32 v7, -1, v7
    dd 0xbf8704a1    ; 0c49c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x7c940e80    ; 0c4a0: v_cmp_eq_u32_e32 vcc_lo, 0, v7
    dd 0x8c06066a    ; 0c4a4: s_or_b32 s6, vcc_lo, s6
    dd 0x917e067e    ; 0c4a8: s_and_not1_b32 exec_lo, exec_lo, s6
    dd 0xbfa6ffec    ; 0c4ac: s_cbranch_execnz 65516
    dd 0x8c7e057e    ; 0c4b0: s_or_b32 exec_lo, exec_lo, s5
    dd 0x7c981690    ; 0c4b4: v_cmp_gt_u32_e32 vcc_lo, 16, v11
    dd 0x8b7e6a7e    ; 0c4b8: s_and_b32 exec_lo, exec_lo, vcc_lo
    dd 0xbfa5ff72    ; 0c4bc: s_cbranch_execz 65394
    dd 0xca100106, 0x07080106    ; 0c4c0: v_dual_mov_b32 v7, v6 :: v_dual_mov_b32 v8, v6
    dd 0xcf210106, 0x000000c4, 0x11000b09    ; 0c4c8: v_dual_mov_b32 v9, v6 :: v_dual_add_nc_u32 v17, -4, v11
    dd 0x7e060305    ; 0c4d4: v_mov_b32_e32 v3, v5
    dd 0x7c981490    ; 0c4d8: v_cmp_gt_u32_e32 vcc_lo, 16, v10
    dd 0xbe850004    ; 0c4dc: s_mov_b32 s5, s4
    dd 0xbe860004    ; 0c4e0: s_mov_b32 s6, s4
    dd 0xbe870004    ; 0c4e4: s_mov_b32 s7, s4
    dd 0xbe8e0080    ; 0c4e8: s_mov_b32 s14, 0
    dd 0x02041490    ; 0c4ec: v_cndmask_b32_e32 v2, 16, v10, vcc_lo
    dd 0x7e183a06    ; 0c4f0: v_mov_b64_e32 v[12:13], s[6:7]
    dd 0x7e143a04    ; 0c4f4: v_mov_b64_e32 v[10:11], s[4:5]
    dd 0xbf870093    ; 0c4f8: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6460002, 0x02310502    ; 0c4fc: v_lshl_add_u32 v2, v2, 2, 12
    dd 0x360404ff, 0x000000f0    ; 0c504: v_and_b32_e32 v2, 0xf0, v2
    dd 0xbf870091    ; 0c50c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6fa0002, 0x0409ff04, 0x000000d0    ; 0c510: v_mad_nc_u64_u32 v[2:3], v4, 0xd0, v[2:3]
    dd 0x50040402    ; 0c51c: v_add_nc_u64_e32 v[2:3], s[2:3], v[2:3]
    dd 0xbf880f9f    ; 0c520: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850002    ; 0c524: s_clause 0x2
    dd 0xee07407c, 0x03000000, 0xffffc002    ; 0c528: global_store_b128 v[2:3], v[6:9], off offset:-64
    dd 0xee07407c, 0x05000000, 0x00000002    ; 0c534: global_store_b128 v[2:3], v[10:13], off
    dd 0xee07407c, 0x05000000, 0x00004002    ; 0c540: global_store_b128 v[2:3], v[10:13], off offset:64
    dd 0xbfc50000    ; 0c54c: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 0c550: s_wait_alu depctr_vm_vsrc(0)
    dd 0x50040490    ; 0c554: v_add_nc_u64_e32 v[2:3], 16, v[2:3]
    dd 0x4a222284    ; 0c558: v_add_nc_u32_e32 v17, 4, v17
    dd 0xbf8704a1    ; 0c55c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x7c92228b    ; 0c560: v_cmp_lt_u32_e32 vcc_lo, 11, v17
    dd 0x8c0e0e6a    ; 0c564: s_or_b32 s14, vcc_lo, s14
    dd 0x917e0e7e    ; 0c568: s_and_not1_b32 exec_lo, exec_lo, s14
    dd 0xbfa6ffec    ; 0c56c: s_cbranch_execnz 65516
    dd 0xbfa0ff45    ; 0c570: s_branch 65349
    dd 0xbfc60000    ; 0c574: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 0c578: s_barrier_signal -1
    dd 0xbfc00002    ; 0c57c: s_wait_loadcnt 0x2
    dd 0xbf88ff83    ; 0c580: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf548084, 0x00000004, 0x00000002    ; 0c584: v_dual_lshrrev_b32 v2, 4, v0 :: v_dual_mov_b32 v0, s4
    dd 0x7e020205    ; 0c590: v_mov_b32_e32 v1, s5
    dd 0xbf94ffff    ; 0c594: s_barrier_wait 0xffff
    dd 0xbf880f9f    ; 0c598: s_wait_alu depctr_va_vdst(0)
    dd 0xd8f00000, 0x01000001    ; 0c59c: ds_load_u16 v1, v1
    dd 0xd8f00000, 0x00000000    ; 0c5a4: ds_load_u16 v0, v0
    dd 0xbfc60000    ; 0c5ac: s_wait_dscnt 0x0
    dd 0x4a100101    ; 0c5b0: v_add_nc_u32_e32 v8, v1, v0
    dd 0xbe82007e    ; 0c5b4: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 0c5b8: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d921102    ; 0c5bc: v_cmpx_lt_u32_e32 v2, v8
    dd 0xbfa50052    ; 0c5c0: s_cbranch_execz 82
    dd 0x7c946480    ; 0c5c4: v_cmp_eq_u32_e32 vcc_lo, 0, v50
    dd 0xca220080, 0x03046482    ; 0c5c8: v_dual_mov_b32 v3, 0 :: v_dual_lshlrev_b32 v4, 2, v50
    dd 0xbe830080    ; 0c5d0: s_mov_b32 s3, 0
    dd 0xbf870001    ; 0c5d4: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7e0a0303    ; 0c5d8: v_mov_b32_e32 v5, v3
    dd 0xbfa0001b    ; 0c5dc: s_branch 27
    dd 0x8c7e017e    ; 0c5e0: s_or_b32 exec_lo, exec_lo, s1
    dd 0xbfc60000    ; 0c5e4: s_wait_dscnt 0x0
    dd 0xd72c000b, 0x0202160c    ; 0c5e8: v_mul_lo_u32 v11, s12, v11
    dd 0xbf88ff83    ; 0c5f0: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870002    ; 0c5f4: s_delay_alu instid0(VALU_DEP_2)
    dd 0x50000906    ; 0c5f8: v_add_nc_u64_e32 v[0:1], v[6:7], v[4:5]
    dd 0x4a040490    ; 0c5fc: v_add_nc_u32_e32 v2, 16, v2
    dd 0xbf881f9f    ; 0c600: s_wait_alu depctr_va_vdst(1)
    dd 0xbf850001    ; 0c604: s_clause 0x1
    dd 0xee06807c, 0x05000000, 0x00005000    ; 0c608: global_store_b32 v[0:1], v10, off offset:80
    dd 0xee06807c, 0x04800000, 0x00009000    ; 0c614: global_store_b32 v[0:1], v9, off offset:144
    dd 0xd44e0001, 0x02021102    ; 0c620: v_cmp_ge_u32_e64 s1, v2, v8
    dd 0x320c1691    ; 0c628: v_lshrrev_b32_e32 v6, 17, v11
    dd 0x8c030301    ; 0c62c: s_or_b32 s3, s1, s3
    dd 0xbf880f9f    ; 0c630: s_wait_alu depctr_va_vdst(0)
    dd 0xee06807c, 0x03000000, 0x00001000    ; 0c634: global_store_b32 v[0:1], v6, off offset:16
    dd 0xbfc50000    ; 0c640: s_wait_xcnt 0x0
    dd 0x917e037e    ; 0c644: s_and_not1_b32 exec_lo, exec_lo, s3
    dd 0xbfa50030    ; 0c648: s_cbranch_execz 48
    dd 0xbf88ff83    ; 0c64c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd72c0006, 0x02013902    ; 0c650: v_mul_lo_u32 v6, v2, 28
    dd 0xca220080, 0x0a060482    ; 0c658: v_dual_mov_b32 v10, 0 :: v_dual_lshlrev_b32 v7, 2, v2
    dd 0x7e120280    ; 0c660: v_mov_b32_e32 v9, 0
    dd 0xbf881f9f    ; 0c664: s_wait_alu depctr_va_vdst(1)
    dd 0xd8d8dd00, 0x00000007    ; 0c668: ds_load_b32 v0, v7 offset:56576
    dd 0xbfc60000    ; 0c670: s_wait_dscnt 0x0
    dd 0x32020098    ; 0c674: v_lshrrev_b32_e32 v1, 24, v0
    dd 0xbf870091    ; 0c678: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd4490001, 0x02020332    ; 0c67c: v_cmp_lt_u32_e64 s1, v50, v1
    dd 0xd501000b, 0x00066480    ; 0c684: v_cndmask_b32_e64 v11, 0, v50, s1
    dd 0xbf870091    ; 0c68c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x30161681    ; 0c690: v_lshlrev_b32_e32 v11, 1, v11
    dd 0xd6550006, 0x042e0d07    ; 0c694: v_add3_u32 v6, v7, v6, v11
    dd 0xbf880f9f    ; 0c69c: s_wait_alu depctr_va_vdst(0)
    dd 0xd8f0a400, 0x0b000006    ; 0c6a0: ds_load_u16 v11, v6 offset:41984
    dd 0xbe842001    ; 0c6a8: s_and_saveexec_b32 s4, s1
    dd 0xbfa50007    ; 0c6ac: s_cbranch_execz 7
    dd 0xbfc60000    ; 0c6b0: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 0c6b4: s_wait_alu depctr_vm_vsrc(0)
    dd 0xca22010b, 0x09061682    ; 0c6b8: v_dual_mov_b32 v9, v11 :: v_dual_lshlrev_b32 v6, 2, v11
    dd 0xbf880f9f    ; 0c6c0: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d8e420, 0x0a000006    ; 0c6c4: ds_load_b32 v10, v6 offset:58400
    dd 0x8c7e047e    ; 0c6cc: s_or_b32 exec_lo, exec_lo, s4
    dd 0xbf88ff83    ; 0c6d0: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd6fa0006, 0x00e9ff02, 0x000000d0    ; 0c6d4: v_mad_nc_u64_u32 v[6:7], v2, 0xd0, s[58:59]
    dd 0xbe81206a    ; 0c6e0: s_and_saveexec_b32 s1, vcc_lo
    dd 0xbfa5ffbe    ; 0c6e4: s_cbranch_execz 65470
    dd 0x360000ff, 0x00000fff    ; 0c6e8: v_and_b32_e32 v0, 0xfff, v0
    dd 0xbf880f9f    ; 0c6f0: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x00000000, 0x00000006    ; 0c6f4: global_store_b128 v[6:7], v[0:3], off
    dd 0xbfa0ffb7    ; 0c700: s_branch 65463
    dd 0x8c7e017e    ; 0c704: s_or_b32 exec_lo, exec_lo, s1
    dd 0xbfa00001    ; 0c708: s_branch 1
    dd 0x8c7e027e    ; 0c70c: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbe812000    ; 0c710: s_and_saveexec_b32 s1, s0
    dd 0xbfa50006    ; 0c714: s_cbranch_execz 6
    dd 0xbf88ff83    ; 0c718: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e000280    ; 0c71c: v_mov_b32_e32 v0, 0
    dd 0xbf880f9f    ; 0c720: s_wait_alu depctr_va_vdst(0)
    dd 0xee068034, 0x00080000, 0x00000000    ; 0c724: global_store_b32 v0, v0, s[52:53] scope:SCOPE_DEV
    dd 0xbfb60003    ; 0c730: s_sendmsg sendmsg(MSG_DEALLOC_VGPRS)
    dd 0xbfb00000    ; 0c734: s_endpgm
    dd 0xbf870091    ; 0c738: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003c, 0x003676ff, 0x7fffffff    ; 0c73c: v_cndmask_b32_e64 v60, 0x7fffffff, v59, s13
    dd 0x7e7a02fa, 0xff01613c    ; 0c748: v_mov_b32_dpp v61, v60 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0c750: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x22787b3c    ; 0c754: v_min_i32_e32 v60, v60, v61
    dd 0x7e7a02fa, 0xff01623c    ; 0c758: v_mov_b32_dpp v61, v60 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0c760: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x22787b3c    ; 0c764: v_min_i32_e32 v60, v60, v61
    dd 0x7e7a02fa, 0xff01643c    ; 0c768: v_mov_b32_dpp v61, v60 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0c770: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x22787b3c    ; 0c774: v_min_i32_e32 v60, v60, v61
    dd 0x7e7a02fa, 0xff01683c    ; 0c778: v_mov_b32_dpp v61, v60 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf870001    ; 0c780: s_delay_alu instid0(VALU_DEP_1)
    dd 0x22787b3c    ; 0c784: v_min_i32_e32 v60, v60, v61
    dd 0xbf880f9f    ; 0c788: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x3d003c36    ; 0c78c: ds_bpermute_b32 v61, v54, v60
    dd 0xbfc60000    ; 0c794: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 0c798: s_wait_alu depctr_vm_vsrc(0)
    dd 0x22787b3c    ; 0c79c: v_min_i32_e32 v60, v60, v61
    dd 0xbf8704a1    ; 0c7a0: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xd44a000e, 0x0202793b    ; 0c7a4: v_cmp_eq_u32_e64 s14, v59, v60
    dd 0x8b0d0e0d    ; 0c7ac: s_and_b32 s13, s13, s14
    dd 0xd501003c, 0x00350280    ; 0c7b0: v_cndmask_b32_e64 v60, 0, 1, s13
    dd 0xbf8704b1    ; 0c7b8: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xd44d000d, 0x02027880    ; 0c7bc: v_cmp_ne_u32_e64 s13, 0, v60
    dd 0xbf06800d    ; 0c7c4: s_cmp_eq_u32 s13, 0
    dd 0xbe8d080d    ; 0c7c8: s_ctz_i32_b32 s13, s13
    dd 0x98240d0f    ; 0c7cc: s_cselect_b32 s36, s15, s13
    dd 0xbfa0e699    ; 0c7d0: s_branch 59033
    dd 0xbf870091    ; 0c7d4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003b, 0x005e74ff, 0x7fffffff    ; 0c7d8: v_cndmask_b32_e64 v59, 0x7fffffff, v58, s23
    dd 0x7e7802fa, 0xff01613b    ; 0c7e4: v_mov_b32_dpp v60, v59 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0c7ec: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2276793b    ; 0c7f0: v_min_i32_e32 v59, v59, v60
    dd 0x7e7802fa, 0xff01623b    ; 0c7f4: v_mov_b32_dpp v60, v59 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0c7fc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2276793b    ; 0c800: v_min_i32_e32 v59, v59, v60
    dd 0x7e7802fa, 0xff01643b    ; 0c804: v_mov_b32_dpp v60, v59 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0c80c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2276793b    ; 0c810: v_min_i32_e32 v59, v59, v60
    dd 0x7e7802fa, 0xff01683b    ; 0c814: v_mov_b32_dpp v60, v59 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf870001    ; 0c81c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x2276793b    ; 0c820: v_min_i32_e32 v59, v59, v60
    dd 0xbf880f9f    ; 0c824: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x3c003b36    ; 0c828: ds_bpermute_b32 v60, v54, v59
    dd 0xbfc60000    ; 0c830: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 0c834: s_wait_alu depctr_vm_vsrc(0)
    dd 0x2276793b    ; 0c838: v_min_i32_e32 v59, v59, v60
    dd 0xbf8704a1    ; 0c83c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x7c94773a    ; 0c840: v_cmp_eq_u32_e32 vcc_lo, v58, v59
    dd 0x8b026a17    ; 0c844: s_and_b32 s2, s23, vcc_lo
    dd 0xd501003b, 0x00090280    ; 0c848: v_cndmask_b32_e64 v59, 0, 1, s2
    dd 0xbf8704b1    ; 0c850: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0x7c9a7680    ; 0c854: v_cmp_ne_u32_e32 vcc_lo, 0, v59
    dd 0xbf06806a    ; 0c858: s_cmp_eq_u32 vcc_lo, 0
    dd 0xbe82086a    ; 0c85c: s_ctz_i32_b32 s2, vcc_lo
    dd 0x9809020a    ; 0c860: s_cselect_b32 s9, s10, s2
    dd 0xbfa0e6de    ; 0c864: s_branch 59102
    dd 0xbf870091    ; 0c868: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003c, 0x003676ff, 0x7fffffff    ; 0c86c: v_cndmask_b32_e64 v60, 0x7fffffff, v59, s13
    dd 0x7e7a02fa, 0xff01613c    ; 0c878: v_mov_b32_dpp v61, v60 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0c880: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x22787b3c    ; 0c884: v_min_i32_e32 v60, v60, v61
    dd 0x7e7a02fa, 0xff01623c    ; 0c888: v_mov_b32_dpp v61, v60 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0c890: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x22787b3c    ; 0c894: v_min_i32_e32 v60, v60, v61
    dd 0x7e7a02fa, 0xff01643c    ; 0c898: v_mov_b32_dpp v61, v60 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0c8a0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x22787b3c    ; 0c8a4: v_min_i32_e32 v60, v60, v61
    dd 0x7e7a02fa, 0xff01683c    ; 0c8a8: v_mov_b32_dpp v61, v60 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf870001    ; 0c8b0: s_delay_alu instid0(VALU_DEP_1)
    dd 0x22787b3c    ; 0c8b4: v_min_i32_e32 v60, v60, v61
    dd 0xbf880f9f    ; 0c8b8: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x3d003c36    ; 0c8bc: ds_bpermute_b32 v61, v54, v60
    dd 0xbfc60000    ; 0c8c4: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 0c8c8: s_wait_alu depctr_vm_vsrc(0)
    dd 0x22787b3c    ; 0c8cc: v_min_i32_e32 v60, v60, v61
    dd 0xbf8704a1    ; 0c8d0: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xd44a000e, 0x0202793b    ; 0c8d4: v_cmp_eq_u32_e64 s14, v59, v60
    dd 0x8b0d0e0d    ; 0c8dc: s_and_b32 s13, s13, s14
    dd 0xd501003c, 0x00350280    ; 0c8e0: v_cndmask_b32_e64 v60, 0, 1, s13
    dd 0xbf8704b1    ; 0c8e8: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xd44d000d, 0x02027880    ; 0c8ec: v_cmp_ne_u32_e64 s13, 0, v60
    dd 0xbf06800d    ; 0c8f4: s_cmp_eq_u32 s13, 0
    dd 0xbe8d080d    ; 0c8f8: s_ctz_i32_b32 s13, s13
    dd 0x98280d0f    ; 0c8fc: s_cselect_b32 s40, s15, s13
    dd 0xbfa0e7ec    ; 0c900: s_branch 59372
    dd 0xbf870091    ; 0c904: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003b, 0x005e74ff, 0x7fffffff    ; 0c908: v_cndmask_b32_e64 v59, 0x7fffffff, v58, s23
    dd 0x7e7802fa, 0xff01613b    ; 0c914: v_mov_b32_dpp v60, v59 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0c91c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2276793b    ; 0c920: v_min_i32_e32 v59, v59, v60
    dd 0x7e7802fa, 0xff01623b    ; 0c924: v_mov_b32_dpp v60, v59 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0c92c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2276793b    ; 0c930: v_min_i32_e32 v59, v59, v60
    dd 0x7e7802fa, 0xff01643b    ; 0c934: v_mov_b32_dpp v60, v59 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0c93c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2276793b    ; 0c940: v_min_i32_e32 v59, v59, v60
    dd 0x7e7802fa, 0xff01683b    ; 0c944: v_mov_b32_dpp v60, v59 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf870001    ; 0c94c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x2276793b    ; 0c950: v_min_i32_e32 v59, v59, v60
    dd 0xbf880f9f    ; 0c954: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x3c003b36    ; 0c958: ds_bpermute_b32 v60, v54, v59
    dd 0xbfc60000    ; 0c960: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 0c964: s_wait_alu depctr_vm_vsrc(0)
    dd 0x2276793b    ; 0c968: v_min_i32_e32 v59, v59, v60
    dd 0xbf8704a1    ; 0c96c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x7c94773a    ; 0c970: v_cmp_eq_u32_e32 vcc_lo, v58, v59
    dd 0x8b026a17    ; 0c974: s_and_b32 s2, s23, vcc_lo
    dd 0xd501003b, 0x00090280    ; 0c978: v_cndmask_b32_e64 v59, 0, 1, s2
    dd 0xbf8704b1    ; 0c980: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0x7c9a7680    ; 0c984: v_cmp_ne_u32_e32 vcc_lo, 0, v59
    dd 0xbf06806a    ; 0c988: s_cmp_eq_u32 vcc_lo, 0
    dd 0xbe82086a    ; 0c98c: s_ctz_i32_b32 s2, vcc_lo
    dd 0x9809020a    ; 0c990: s_cselect_b32 s9, s10, s2
    dd 0xbfa0e830    ; 0c994: s_branch 59440
    dd 0xbf870091    ; 0c998: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003c, 0x003676ff, 0x7fffffff    ; 0c99c: v_cndmask_b32_e64 v60, 0x7fffffff, v59, s13
    dd 0x7e7a02fa, 0xff01613c    ; 0c9a8: v_mov_b32_dpp v61, v60 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0c9b0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x22787b3c    ; 0c9b4: v_min_i32_e32 v60, v60, v61
    dd 0x7e7a02fa, 0xff01623c    ; 0c9b8: v_mov_b32_dpp v61, v60 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0c9c0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x22787b3c    ; 0c9c4: v_min_i32_e32 v60, v60, v61
    dd 0x7e7a02fa, 0xff01643c    ; 0c9c8: v_mov_b32_dpp v61, v60 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0c9d0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x22787b3c    ; 0c9d4: v_min_i32_e32 v60, v60, v61
    dd 0x7e7a02fa, 0xff01683c    ; 0c9d8: v_mov_b32_dpp v61, v60 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf870001    ; 0c9e0: s_delay_alu instid0(VALU_DEP_1)
    dd 0x22787b3c    ; 0c9e4: v_min_i32_e32 v60, v60, v61
    dd 0xbf880f9f    ; 0c9e8: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x3d003c36    ; 0c9ec: ds_bpermute_b32 v61, v54, v60
    dd 0xbfc60000    ; 0c9f4: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 0c9f8: s_wait_alu depctr_vm_vsrc(0)
    dd 0x22787b3c    ; 0c9fc: v_min_i32_e32 v60, v60, v61
    dd 0xbf8704a1    ; 0ca00: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xd44a000e, 0x0202793b    ; 0ca04: v_cmp_eq_u32_e64 s14, v59, v60
    dd 0x8b0d0e0d    ; 0ca0c: s_and_b32 s13, s13, s14
    dd 0xd501003c, 0x00350280    ; 0ca10: v_cndmask_b32_e64 v60, 0, 1, s13
    dd 0xbf8704b1    ; 0ca18: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xd44d000d, 0x02027880    ; 0ca1c: v_cmp_ne_u32_e64 s13, 0, v60
    dd 0xbf06800d    ; 0ca24: s_cmp_eq_u32 s13, 0
    dd 0xbe8d080d    ; 0ca28: s_ctz_i32_b32 s13, s13
    dd 0x982c0d0f    ; 0ca2c: s_cselect_b32 s44, s15, s13
    dd 0xbfa0e93e    ; 0ca30: s_branch 59710
    dd 0xbf870091    ; 0ca34: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003b, 0x005e74ff, 0x7fffffff    ; 0ca38: v_cndmask_b32_e64 v59, 0x7fffffff, v58, s23
    dd 0x7e7802fa, 0xff01613b    ; 0ca44: v_mov_b32_dpp v60, v59 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0ca4c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2276793b    ; 0ca50: v_min_i32_e32 v59, v59, v60
    dd 0x7e7802fa, 0xff01623b    ; 0ca54: v_mov_b32_dpp v60, v59 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0ca5c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2276793b    ; 0ca60: v_min_i32_e32 v59, v59, v60
    dd 0x7e7802fa, 0xff01643b    ; 0ca64: v_mov_b32_dpp v60, v59 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0ca6c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2276793b    ; 0ca70: v_min_i32_e32 v59, v59, v60
    dd 0x7e7802fa, 0xff01683b    ; 0ca74: v_mov_b32_dpp v60, v59 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf870001    ; 0ca7c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x2276793b    ; 0ca80: v_min_i32_e32 v59, v59, v60
    dd 0xbf880f9f    ; 0ca84: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x3c003b36    ; 0ca88: ds_bpermute_b32 v60, v54, v59
    dd 0xbfc60000    ; 0ca90: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 0ca94: s_wait_alu depctr_vm_vsrc(0)
    dd 0x2276793b    ; 0ca98: v_min_i32_e32 v59, v59, v60
    dd 0xbf8704a1    ; 0ca9c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x7c94773a    ; 0caa0: v_cmp_eq_u32_e32 vcc_lo, v58, v59
    dd 0x8b026a17    ; 0caa4: s_and_b32 s2, s23, vcc_lo
    dd 0xd501003b, 0x00090280    ; 0caa8: v_cndmask_b32_e64 v59, 0, 1, s2
    dd 0xbf8704b1    ; 0cab0: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0x7c9a7680    ; 0cab4: v_cmp_ne_u32_e32 vcc_lo, 0, v59
    dd 0xbf06806a    ; 0cab8: s_cmp_eq_u32 vcc_lo, 0
    dd 0xbe82086a    ; 0cabc: s_ctz_i32_b32 s2, vcc_lo
    dd 0x9809020a    ; 0cac0: s_cselect_b32 s9, s10, s2
    dd 0xbfa0e982    ; 0cac4: s_branch 59778
    dd 0xbf870091    ; 0cac8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003c, 0x003676ff, 0x7fffffff    ; 0cacc: v_cndmask_b32_e64 v60, 0x7fffffff, v59, s13
    dd 0x7e7a02fa, 0xff01613c    ; 0cad8: v_mov_b32_dpp v61, v60 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0cae0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x22787b3c    ; 0cae4: v_min_i32_e32 v60, v60, v61
    dd 0x7e7a02fa, 0xff01623c    ; 0cae8: v_mov_b32_dpp v61, v60 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0caf0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x22787b3c    ; 0caf4: v_min_i32_e32 v60, v60, v61
    dd 0x7e7a02fa, 0xff01643c    ; 0caf8: v_mov_b32_dpp v61, v60 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0cb00: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x22787b3c    ; 0cb04: v_min_i32_e32 v60, v60, v61
    dd 0x7e7a02fa, 0xff01683c    ; 0cb08: v_mov_b32_dpp v61, v60 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf870001    ; 0cb10: s_delay_alu instid0(VALU_DEP_1)
    dd 0x22787b3c    ; 0cb14: v_min_i32_e32 v60, v60, v61
    dd 0xbf880f9f    ; 0cb18: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x3d003c36    ; 0cb1c: ds_bpermute_b32 v61, v54, v60
    dd 0xbfc60000    ; 0cb24: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 0cb28: s_wait_alu depctr_vm_vsrc(0)
    dd 0x22787b3c    ; 0cb2c: v_min_i32_e32 v60, v60, v61
    dd 0xbf8704a1    ; 0cb30: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xd44a000e, 0x0202793b    ; 0cb34: v_cmp_eq_u32_e64 s14, v59, v60
    dd 0x8b0d0e0d    ; 0cb3c: s_and_b32 s13, s13, s14
    dd 0xd501003c, 0x00350280    ; 0cb40: v_cndmask_b32_e64 v60, 0, 1, s13
    dd 0xbf8704b1    ; 0cb48: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xd44d000d, 0x02027880    ; 0cb4c: v_cmp_ne_u32_e64 s13, 0, v60
    dd 0xbf06800d    ; 0cb54: s_cmp_eq_u32 s13, 0
    dd 0xbe8d080d    ; 0cb58: s_ctz_i32_b32 s13, s13
    dd 0x98300d0f    ; 0cb5c: s_cselect_b32 s48, s15, s13
    dd 0xbfa0ea90    ; 0cb60: s_branch 60048
    dd 0xbf870091    ; 0cb64: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003b, 0x005e50ff, 0x7fffffff    ; 0cb68: v_cndmask_b32_e64 v59, 0x7fffffff, v40, s23
    dd 0x7e7802fa, 0xff01613b    ; 0cb74: v_mov_b32_dpp v60, v59 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0cb7c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2276793b    ; 0cb80: v_min_i32_e32 v59, v59, v60
    dd 0x7e7802fa, 0xff01623b    ; 0cb84: v_mov_b32_dpp v60, v59 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0cb8c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2276793b    ; 0cb90: v_min_i32_e32 v59, v59, v60
    dd 0x7e7802fa, 0xff01643b    ; 0cb94: v_mov_b32_dpp v60, v59 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0cb9c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2276793b    ; 0cba0: v_min_i32_e32 v59, v59, v60
    dd 0x7e7802fa, 0xff01683b    ; 0cba4: v_mov_b32_dpp v60, v59 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf870001    ; 0cbac: s_delay_alu instid0(VALU_DEP_1)
    dd 0x2276793b    ; 0cbb0: v_min_i32_e32 v59, v59, v60
    dd 0xbf880f9f    ; 0cbb4: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x3c003b36    ; 0cbb8: ds_bpermute_b32 v60, v54, v59
    dd 0xbfc60000    ; 0cbc0: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 0cbc4: s_wait_alu depctr_vm_vsrc(0)
    dd 0x2276793b    ; 0cbc8: v_min_i32_e32 v59, v59, v60
    dd 0xbf8704a1    ; 0cbcc: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x7c947728    ; 0cbd0: v_cmp_eq_u32_e32 vcc_lo, v40, v59
    dd 0x8b026a17    ; 0cbd4: s_and_b32 s2, s23, vcc_lo
    dd 0xd501003b, 0x00090280    ; 0cbd8: v_cndmask_b32_e64 v59, 0, 1, s2
    dd 0xbf8704b1    ; 0cbe0: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0x7c9a7680    ; 0cbe4: v_cmp_ne_u32_e32 vcc_lo, 0, v59
    dd 0xbf06806a    ; 0cbe8: s_cmp_eq_u32 vcc_lo, 0
    dd 0xbe82086a    ; 0cbec: s_ctz_i32_b32 s2, vcc_lo
    dd 0x9809020a    ; 0cbf0: s_cselect_b32 s9, s10, s2
    dd 0xbfa0ead4    ; 0cbf4: s_branch 60116
    dd 0xbf870091    ; 0cbf8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003c, 0x003676ff, 0x7fffffff    ; 0cbfc: v_cndmask_b32_e64 v60, 0x7fffffff, v59, s13
    dd 0x7e7a02fa, 0xff01613c    ; 0cc08: v_mov_b32_dpp v61, v60 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0cc10: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x22787b3c    ; 0cc14: v_min_i32_e32 v60, v60, v61
    dd 0x7e7a02fa, 0xff01623c    ; 0cc18: v_mov_b32_dpp v61, v60 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0cc20: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x22787b3c    ; 0cc24: v_min_i32_e32 v60, v60, v61
    dd 0x7e7a02fa, 0xff01643c    ; 0cc28: v_mov_b32_dpp v61, v60 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0cc30: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x22787b3c    ; 0cc34: v_min_i32_e32 v60, v60, v61
    dd 0x7e7a02fa, 0xff01683c    ; 0cc38: v_mov_b32_dpp v61, v60 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf870001    ; 0cc40: s_delay_alu instid0(VALU_DEP_1)
    dd 0x22787b3c    ; 0cc44: v_min_i32_e32 v60, v60, v61
    dd 0xbf880f9f    ; 0cc48: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x3d003c36    ; 0cc4c: ds_bpermute_b32 v61, v54, v60
    dd 0xbfc60000    ; 0cc54: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 0cc58: s_wait_alu depctr_vm_vsrc(0)
    dd 0x22787b3c    ; 0cc5c: v_min_i32_e32 v60, v60, v61
    dd 0xbf8704a1    ; 0cc60: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xd44a000e, 0x0202793b    ; 0cc64: v_cmp_eq_u32_e64 s14, v59, v60
    dd 0x8b0d0e0d    ; 0cc6c: s_and_b32 s13, s13, s14
    dd 0xd501003c, 0x00350280    ; 0cc70: v_cndmask_b32_e64 v60, 0, 1, s13
    dd 0xbf8704b1    ; 0cc78: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xd44d000d, 0x02027880    ; 0cc7c: v_cmp_ne_u32_e64 s13, 0, v60
    dd 0xbf06800d    ; 0cc84: s_cmp_eq_u32 s13, 0
    dd 0xbe8d080d    ; 0cc88: s_ctz_i32_b32 s13, s13
    dd 0x98490d0f    ; 0cc8c: s_cselect_b32 s73, s15, s13
    dd 0xbfa0ebe5    ; 0cc90: s_branch 60389
    dd 0xbf870091    ; 0cc94: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003b, 0x005e74ff, 0x7fffffff    ; 0cc98: v_cndmask_b32_e64 v59, 0x7fffffff, v58, s23
    dd 0x7e7802fa, 0xff01613b    ; 0cca4: v_mov_b32_dpp v60, v59 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0ccac: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2276793b    ; 0ccb0: v_min_i32_e32 v59, v59, v60
    dd 0x7e7802fa, 0xff01623b    ; 0ccb4: v_mov_b32_dpp v60, v59 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0ccbc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2276793b    ; 0ccc0: v_min_i32_e32 v59, v59, v60
    dd 0x7e7802fa, 0xff01643b    ; 0ccc4: v_mov_b32_dpp v60, v59 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0cccc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2276793b    ; 0ccd0: v_min_i32_e32 v59, v59, v60
    dd 0x7e7802fa, 0xff01683b    ; 0ccd4: v_mov_b32_dpp v60, v59 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf870001    ; 0ccdc: s_delay_alu instid0(VALU_DEP_1)
    dd 0x2276793b    ; 0cce0: v_min_i32_e32 v59, v59, v60
    dd 0xbf880f9f    ; 0cce4: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x3c003b36    ; 0cce8: ds_bpermute_b32 v60, v54, v59
    dd 0xbfc60000    ; 0ccf0: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 0ccf4: s_wait_alu depctr_vm_vsrc(0)
    dd 0x2276793b    ; 0ccf8: v_min_i32_e32 v59, v59, v60
    dd 0xbf8704a1    ; 0ccfc: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x7c94773a    ; 0cd00: v_cmp_eq_u32_e32 vcc_lo, v58, v59
    dd 0x8b026a17    ; 0cd04: s_and_b32 s2, s23, vcc_lo
    dd 0xd501003b, 0x00090280    ; 0cd08: v_cndmask_b32_e64 v59, 0, 1, s2
    dd 0xbf8704b1    ; 0cd10: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0x7c9a7680    ; 0cd14: v_cmp_ne_u32_e32 vcc_lo, 0, v59
    dd 0xbf06806a    ; 0cd18: s_cmp_eq_u32 vcc_lo, 0
    dd 0xbe82086a    ; 0cd1c: s_ctz_i32_b32 s2, vcc_lo
    dd 0x9809020a    ; 0cd20: s_cselect_b32 s9, s10, s2
    dd 0xbfa0ec29    ; 0cd24: s_branch 60457
    dd 0xbf870091    ; 0cd28: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010029, 0x000e50ff, 0x7fffffff    ; 0cd2c: v_cndmask_b32_e64 v41, 0x7fffffff, v40, s3
    dd 0x7e5402fa, 0xff016129    ; 0cd38: v_mov_b32_dpp v42, v41 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0cd40: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x22525529    ; 0cd44: v_min_i32_e32 v41, v41, v42
    dd 0x7e5402fa, 0xff016229    ; 0cd48: v_mov_b32_dpp v42, v41 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0cd50: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x22525529    ; 0cd54: v_min_i32_e32 v41, v41, v42
    dd 0x7e5402fa, 0xff016429    ; 0cd58: v_mov_b32_dpp v42, v41 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0cd60: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x22525529    ; 0cd64: v_min_i32_e32 v41, v41, v42
    dd 0x7e5402fa, 0xff016829    ; 0cd68: v_mov_b32_dpp v42, v41 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf870001    ; 0cd70: s_delay_alu instid0(VALU_DEP_1)
    dd 0x22525529    ; 0cd74: v_min_i32_e32 v41, v41, v42
    dd 0xbf880f9f    ; 0cd78: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x2a002936    ; 0cd7c: ds_bpermute_b32 v42, v54, v41
    dd 0xbfc60000    ; 0cd84: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 0cd88: s_wait_alu depctr_vm_vsrc(0)
    dd 0x22525529    ; 0cd8c: v_min_i32_e32 v41, v41, v42
    dd 0xbf8704a1    ; 0cd90: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xd44a0004, 0x02025328    ; 0cd94: v_cmp_eq_u32_e64 s4, v40, v41
    dd 0x8b030403    ; 0cd9c: s_and_b32 s3, s3, s4
    dd 0xd5010029, 0x000d0280    ; 0cda0: v_cndmask_b32_e64 v41, 0, 1, s3
    dd 0xbf8704b1    ; 0cda8: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xd44d0003, 0x02025280    ; 0cdac: v_cmp_ne_u32_e64 s3, 0, v41
    dd 0xbf068003    ; 0cdb4: s_cmp_eq_u32 s3, 0
    dd 0xbe830803    ; 0cdb8: s_ctz_i32_b32 s3, s3
    dd 0x984a0305    ; 0cdbc: s_cselect_b32 s74, s5, s3
    dd 0xbfa0ed37    ; 0cdc0: s_branch 60727
    dd 0xbf870091    ; 0cdc4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501000f, 0x005e1cff, 0x7fffffff    ; 0cdc8: v_cndmask_b32_e64 v15, 0x7fffffff, v14, s23
    dd 0x7e2002fa, 0xff01610f    ; 0cdd4: v_mov_b32_dpp v16, v15 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0cddc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x221e210f    ; 0cde0: v_min_i32_e32 v15, v15, v16
    dd 0x7e2002fa, 0xff01620f    ; 0cde4: v_mov_b32_dpp v16, v15 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0cdec: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x221e210f    ; 0cdf0: v_min_i32_e32 v15, v15, v16
    dd 0x7e2002fa, 0xff01640f    ; 0cdf4: v_mov_b32_dpp v16, v15 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0cdfc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x221e210f    ; 0ce00: v_min_i32_e32 v15, v15, v16
    dd 0x7e2002fa, 0xff01680f    ; 0ce04: v_mov_b32_dpp v16, v15 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf870001    ; 0ce0c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x221e210f    ; 0ce10: v_min_i32_e32 v15, v15, v16
    dd 0xbf880f9f    ; 0ce14: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x10000f36    ; 0ce18: ds_bpermute_b32 v16, v54, v15
    dd 0xbfc60000    ; 0ce20: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 0ce24: s_wait_alu depctr_vm_vsrc(0)
    dd 0x221e210f    ; 0ce28: v_min_i32_e32 v15, v15, v16
    dd 0xbf8704a1    ; 0ce2c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xd44a0007, 0x02021f0e    ; 0ce30: v_cmp_eq_u32_e64 s7, v14, v15
    dd 0x8b070717    ; 0ce38: s_and_b32 s7, s23, s7
    dd 0xd501000f, 0x001d0280    ; 0ce3c: v_cndmask_b32_e64 v15, 0, 1, s7
    dd 0xbf8704b1    ; 0ce44: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xd44d0007, 0x02021e80    ; 0ce48: v_cmp_ne_u32_e64 s7, 0, v15
    dd 0xbf068007    ; 0ce50: s_cmp_eq_u32 s7, 0
    dd 0xbe870807    ; 0ce54: s_ctz_i32_b32 s7, s7
    dd 0x98140716    ; 0ce58: s_cselect_b32 s20, s22, s7
    dd 0xbfa0ed78    ; 0ce5c: s_branch 60792
    dd 0xbf880f9f    ; 0ce60: s_wait_alu depctr_va_vdst(0)
    dd 0xee06807c, 0x05080000, 0x00000006    ; 0ce64: global_store_b32 v[6:7], v10, off scope:SCOPE_DEV
    dd 0xbfc50000    ; 0ce70: s_wait_xcnt 0x0
    dd 0xee06807c, 0x01880000, 0x00000004    ; 0ce74: global_store_b32 v[4:5], v3, off scope:SCOPE_DEV
    dd 0xbfc50000    ; 0ce80: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 0ce84: s_wait_alu depctr_vm_vsrc(0)
    dd 0x32060483    ; 0ce88: v_lshrrev_b32_e32 v3, 3, v2
    dd 0xd5180002, 0x02010302    ; 0ce8c: v_lshlrev_b32_e64 v2, v2, 1
    dd 0xbf870092    ; 0ce94: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x36060684    ; 0ce98: v_and_b32_e32 v3, 4, v3
    dd 0xd60b0003, 0x040d190a    ; 0ce9c: v_mad_u32_u24 v3, v10, 12, v3
    dd 0xbf880f9f    ; 0cea4: s_wait_alu depctr_va_vdst(0)
    dd 0xd8286200, 0x00000203    ; 0cea8: ds_or_b32 v3, v2 offset:25088
    dd 0x8c7e067e    ; 0ceb0: s_or_b32 exec_lo, exec_lo, s6
    dd 0x8b020102    ; 0ceb4: s_and_b32 s2, s2, s1
    dd 0xbe810080    ; 0ceb8: s_mov_b32 s1, 0
    dd 0xbe862002    ; 0cebc: s_and_saveexec_b32 s6, s2
    dd 0xbf870009    ; 0cec0: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8d02067e    ; 0cec4: s_xor_b32 s2, exec_lo, s6
    dd 0xbfa5004e    ; 0cec8: s_cbranch_execz 78
    dd 0xbf88ff83    ; 0cecc: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd60b0002, 0x04050734    ; 0ced0: v_mad_u32_u24 v2, v52, 3, v1
    dd 0x7e060280    ; 0ced8: v_mov_b32_e32 v3, 0
    dd 0xa006800c    ; 0cedc: s_add_f32 s6, s12, 0
    dd 0x8b01467e    ; 0cee0: s_and_b32 s1, exec_lo, s70
    dd 0xbf870112    ; 0cee4: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x30140482    ; 0cee8: v_lshlrev_b32_e32 v10, 2, v2
    dd 0x50080404    ; 0ceec: v_add_nc_u64_e32 v[4:5], s[4:5], v[2:3]
    dd 0xa0041006    ; 0cef0: s_add_f32 s4, s6, s16
    dd 0xbf881f9f    ; 0cef4: s_wait_alu depctr_va_vdst(1)
    dd 0xd8347400, 0x0000080a    ; 0cef8: ds_store_b32 v10, v8 offset:29696
    dd 0xa0030304    ; 0cf00: s_add_f32 s3, s4, s3
    dd 0x3e080882    ; 0cf04: v_lshlrev_b64_e32 v[4:5], 2, v[4:5]
    dd 0xbf87009a    ; 0cf08: s_delay_alu instid0(SALU_CYCLE_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xa003ff03, 0x1e3ce508    ; 0cf0c: s_add_f32 s3, s3, 0x1e3ce508
    dd 0x500c0836    ; 0cf14: v_add_nc_u64_e32 v[6:7], s[54:55], v[4:5]
    dd 0x50080838    ; 0cf18: v_add_nc_u64_e32 v[4:5], s[56:57], v[4:5]
    dd 0xbf870129    ; 0cf1c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xd6fc7c03, 0x04240603    ; 0cf20: v_div_scale_f32 v3, null, s3, s3, v9
    dd 0xd6fc6a0b, 0x04240709    ; 0cf28: v_div_scale_f32 v11, vcc_lo, v9, s3, v9
    dd 0x7e1a5503    ; 0cf30: v_rcp_f32_e32 v13, v3
    dd 0x7e000000    ; 0cf34: v_nop
    dd 0xbf870095    ; 0cf38: s_delay_alu instid0(TRANS32_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd613000e, 0x23ca1b03    ; 0cf3c: v_fma_f32 v14, -v3, v13, 1.0
    dd 0x561a1b0e    ; 0cf44: v_fmac_f32_e32 v13, v14, v13
    dd 0xbf870091    ; 0cf48: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x101c1b0b    ; 0cf4c: v_mul_f32_e32 v14, v11, v13
    dd 0xd613000f, 0x242e1d03    ; 0cf50: v_fma_f32 v15, -v3, v14, v11
    dd 0xbf870091    ; 0cf58: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x561c1b0f    ; 0cf5c: v_fmac_f32_e32 v14, v15, v13
    dd 0xd6130003, 0x242e1d03    ; 0cf60: v_fma_f32 v3, -v3, v14, v11
    dd 0xbf870091    ; 0cf68: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6370003, 0x043a1b03    ; 0cf6c: v_div_fmas_f32 v3, v3, v13, v14
    dd 0xd6270003, 0x04240703    ; 0cf74: v_div_fixup_f32 v3, v3, s3, v9
    dd 0xbf870001    ; 0cf7c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x10060645    ; 0cf80: v_mul_f32_e32 v3, s69, v3
    dd 0xbeea0001    ; 0cf84: s_mov_b32 vcc_lo, s1
    dd 0xbfa30015    ; 0cf88: s_cbranch_vccz 21
    dd 0xbe81007e    ; 0cf8c: s_mov_b32 s1, exec_lo
    dd 0xbf880f9f    ; 0cf90: s_wait_alu depctr_va_vdst(0)
    dd 0xee06807c, 0x04000000, 0x00000006    ; 0cf94: global_store_b32 v[6:7], v8, off
    dd 0xee06807c, 0x01800000, 0x00000004    ; 0cfa0: global_store_b32 v[4:5], v3, off
    dd 0xbfc50000    ; 0cfac: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 0cfb0: s_wait_alu depctr_vm_vsrc(0)
    dd 0x380814ff, 0x00011c00    ; 0cfb4: v_or_b32_e32 v4, 0x11c00, v10
    dd 0x4a0a14ff, 0x00011d80    ; 0cfbc: v_add_nc_u32_e32 v5, 0x11d80, v10
    dd 0xbf881f9f    ; 0cfc4: s_wait_alu depctr_va_vdst(1)
    dd 0xd8340000, 0x00000804    ; 0cfc8: ds_store_b32 v4, v8
    dd 0xbf880f9f    ; 0cfd0: s_wait_alu depctr_va_vdst(0)
    dd 0xd8340000, 0x00000305    ; 0cfd4: ds_store_b32 v5, v3
    dd 0xbfa00009    ; 0cfdc: s_branch 9
    dd 0xbe81007e    ; 0cfe0: s_mov_b32 s1, exec_lo
    dd 0xbf880f9f    ; 0cfe4: s_wait_alu depctr_va_vdst(0)
    dd 0xee06807c, 0x04080000, 0x00000006    ; 0cfe8: global_store_b32 v[6:7], v8, off scope:SCOPE_DEV
    dd 0xbfc50000    ; 0cff4: s_wait_xcnt 0x0
    dd 0xee06807c, 0x01880000, 0x00000004    ; 0cff8: global_store_b32 v[4:5], v3, off scope:SCOPE_DEV
    dd 0xbfc50000    ; 0d004: s_wait_xcnt 0x0
    dd 0x8c7e027e    ; 0d008: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbf870009    ; 0d00c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b187e01    ; 0d010: s_and_b32 s24, s1, exec_lo
    dd 0x8c7e0a7e    ; 0d014: s_or_b32 exec_lo, exec_lo, s10
    dd 0xbfa0e3a5    ; 0d018: s_branch 58277
    dd 0xbf870091    ; 0d01c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010019, 0x001630ff, 0x7fffffff    ; 0d020: v_cndmask_b32_e64 v25, 0x7fffffff, v24, s5
    dd 0x7e3402fa, 0xff016119    ; 0d02c: v_mov_b32_dpp v26, v25 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0d034: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x22323519    ; 0d038: v_min_i32_e32 v25, v25, v26
    dd 0x7e3402fa, 0xff016219    ; 0d03c: v_mov_b32_dpp v26, v25 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0d044: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x22323519    ; 0d048: v_min_i32_e32 v25, v25, v26
    dd 0x7e3402fa, 0xff016419    ; 0d04c: v_mov_b32_dpp v26, v25 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0d054: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x22323519    ; 0d058: v_min_i32_e32 v25, v25, v26
    dd 0x7e3402fa, 0xff016819    ; 0d05c: v_mov_b32_dpp v26, v25 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf8700d1    ; 0d064: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_4) | instid1(VALU_DEP_1)
    dd 0x22323519    ; 0d068: v_min_i32_e32 v25, v25, v26
    dd 0xbf880f9f    ; 0d06c: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x1a00190d    ; 0d070: ds_bpermute_b32 v26, v13, v25
    dd 0xbfc60000    ; 0d078: s_wait_dscnt 0x0
    dd 0x22323519    ; 0d07c: v_min_i32_e32 v25, v25, v26
    dd 0xd44a0006, 0x02023318    ; 0d080: v_cmp_eq_u32_e64 s6, v24, v25
    dd 0x8b050605    ; 0d088: s_and_b32 s5, s5, s6
    dd 0xbf88ff83    ; 0d08c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd5010019, 0x00150280    ; 0d090: v_cndmask_b32_e64 v25, 0, 1, s5
    dd 0xbf8704b1    ; 0d098: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xd44d0005, 0x02023280    ; 0d09c: v_cmp_ne_u32_e64 s5, 0, v25
    dd 0xbf068005    ; 0d0a4: s_cmp_eq_u32 s5, 0
    dd 0xbe850805    ; 0d0a8: s_ctz_i32_b32 s5, s5
    dd 0x98060507    ; 0d0ac: s_cselect_b32 s6, s7, s5
    dd 0xbfa0f944    ; 0d0b0: s_branch 63812
    dd 0xbf870091    ; 0d0b4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010017, 0x00162cff, 0x7fffffff    ; 0d0b8: v_cndmask_b32_e64 v23, 0x7fffffff, v22, s5
    dd 0x7e3002fa, 0xff016117    ; 0d0c4: v_mov_b32_dpp v24, v23 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0d0cc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x222e3117    ; 0d0d0: v_min_i32_e32 v23, v23, v24
    dd 0x7e3002fa, 0xff016217    ; 0d0d4: v_mov_b32_dpp v24, v23 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0d0dc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x222e3117    ; 0d0e0: v_min_i32_e32 v23, v23, v24
    dd 0x7e3002fa, 0xff016417    ; 0d0e4: v_mov_b32_dpp v24, v23 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0d0ec: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x222e3117    ; 0d0f0: v_min_i32_e32 v23, v23, v24
    dd 0x7e3002fa, 0xff016817    ; 0d0f4: v_mov_b32_dpp v24, v23 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf8700d1    ; 0d0fc: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_4) | instid1(VALU_DEP_1)
    dd 0x222e3117    ; 0d100: v_min_i32_e32 v23, v23, v24
    dd 0xbf880f9f    ; 0d104: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x1800170d    ; 0d108: ds_bpermute_b32 v24, v13, v23
    dd 0xbfc60000    ; 0d110: s_wait_dscnt 0x0
    dd 0x222e3117    ; 0d114: v_min_i32_e32 v23, v23, v24
    dd 0xd44a0006, 0x02022f16    ; 0d118: v_cmp_eq_u32_e64 s6, v22, v23
    dd 0x8b050605    ; 0d120: s_and_b32 s5, s5, s6
    dd 0xbf88ff83    ; 0d124: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd5010017, 0x00150280    ; 0d128: v_cndmask_b32_e64 v23, 0, 1, s5
    dd 0xbf8704b1    ; 0d130: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xd44d0005, 0x02022e80    ; 0d134: v_cmp_ne_u32_e64 s5, 0, v23
    dd 0xbf068005    ; 0d13c: s_cmp_eq_u32 s5, 0
    dd 0xbe850805    ; 0d140: s_ctz_i32_b32 s5, s5
    dd 0x98060507    ; 0d144: s_cselect_b32 s6, s7, s5
    dd 0xbfa0f962    ; 0d148: s_branch 63842
    dd 0xbf870091    ; 0d14c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010019, 0x001630ff, 0x7fffffff    ; 0d150: v_cndmask_b32_e64 v25, 0x7fffffff, v24, s5
    dd 0x7e3402fa, 0xff016119    ; 0d15c: v_mov_b32_dpp v26, v25 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0d164: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x22323519    ; 0d168: v_min_i32_e32 v25, v25, v26
    dd 0x7e3402fa, 0xff016219    ; 0d16c: v_mov_b32_dpp v26, v25 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0d174: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x22323519    ; 0d178: v_min_i32_e32 v25, v25, v26
    dd 0x7e3402fa, 0xff016419    ; 0d17c: v_mov_b32_dpp v26, v25 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0d184: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x22323519    ; 0d188: v_min_i32_e32 v25, v25, v26
    dd 0x7e3402fa, 0xff016819    ; 0d18c: v_mov_b32_dpp v26, v25 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf8700d1    ; 0d194: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_4) | instid1(VALU_DEP_1)
    dd 0x22323519    ; 0d198: v_min_i32_e32 v25, v25, v26
    dd 0xbf880f9f    ; 0d19c: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x1a00190d    ; 0d1a0: ds_bpermute_b32 v26, v13, v25
    dd 0xbfc60000    ; 0d1a8: s_wait_dscnt 0x0
    dd 0x22323519    ; 0d1ac: v_min_i32_e32 v25, v25, v26
    dd 0xd44a0006, 0x02023318    ; 0d1b0: v_cmp_eq_u32_e64 s6, v24, v25
    dd 0x8b050605    ; 0d1b8: s_and_b32 s5, s5, s6
    dd 0xbf88ff83    ; 0d1bc: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd5010019, 0x00150280    ; 0d1c0: v_cndmask_b32_e64 v25, 0, 1, s5
    dd 0xbf8704b1    ; 0d1c8: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xd44d0005, 0x02023280    ; 0d1cc: v_cmp_ne_u32_e64 s5, 0, v25
    dd 0xbf068005    ; 0d1d4: s_cmp_eq_u32 s5, 0
    dd 0xbe850805    ; 0d1d8: s_ctz_i32_b32 s5, s5
    dd 0x98060507    ; 0d1dc: s_cselect_b32 s6, s7, s5
    dd 0xbfa0f9ac    ; 0d1e0: s_branch 63916
    dd 0xbf870091    ; 0d1e4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010017, 0x00162cff, 0x7fffffff    ; 0d1e8: v_cndmask_b32_e64 v23, 0x7fffffff, v22, s5
    dd 0x7e3002fa, 0xff016117    ; 0d1f4: v_mov_b32_dpp v24, v23 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0d1fc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x222e3117    ; 0d200: v_min_i32_e32 v23, v23, v24
    dd 0x7e3002fa, 0xff016217    ; 0d204: v_mov_b32_dpp v24, v23 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0d20c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x222e3117    ; 0d210: v_min_i32_e32 v23, v23, v24
    dd 0x7e3002fa, 0xff016417    ; 0d214: v_mov_b32_dpp v24, v23 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0d21c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x222e3117    ; 0d220: v_min_i32_e32 v23, v23, v24
    dd 0x7e3002fa, 0xff016817    ; 0d224: v_mov_b32_dpp v24, v23 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf8700d1    ; 0d22c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_4) | instid1(VALU_DEP_1)
    dd 0x222e3117    ; 0d230: v_min_i32_e32 v23, v23, v24
    dd 0xbf880f9f    ; 0d234: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x1800170d    ; 0d238: ds_bpermute_b32 v24, v13, v23
    dd 0xbfc60000    ; 0d240: s_wait_dscnt 0x0
    dd 0x222e3117    ; 0d244: v_min_i32_e32 v23, v23, v24
    dd 0xd44a0006, 0x02022f16    ; 0d248: v_cmp_eq_u32_e64 s6, v22, v23
    dd 0x8b050605    ; 0d250: s_and_b32 s5, s5, s6
    dd 0xbf88ff83    ; 0d254: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd5010017, 0x00150280    ; 0d258: v_cndmask_b32_e64 v23, 0, 1, s5
    dd 0xbf8704b1    ; 0d260: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xd44d0005, 0x02022e80    ; 0d264: v_cmp_ne_u32_e64 s5, 0, v23
    dd 0xbf068005    ; 0d26c: s_cmp_eq_u32 s5, 0
    dd 0xbe850805    ; 0d270: s_ctz_i32_b32 s5, s5
    dd 0x98060507    ; 0d274: s_cselect_b32 s6, s7, s5
    dd 0xbfa0f9c9    ; 0d278: s_branch 63945
    dd 0xbf870091    ; 0d27c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501000b, 0x001214ff, 0x7fffffff    ; 0d280: v_cndmask_b32_e64 v11, 0x7fffffff, v10, s4
    dd 0x7e2602fa, 0xff01610b    ; 0d28c: v_mov_b32_dpp v19, v11 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0d294: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2216270b    ; 0d298: v_min_i32_e32 v11, v11, v19
    dd 0x7e2602fa, 0xff01620b    ; 0d29c: v_mov_b32_dpp v19, v11 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0d2a4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2216270b    ; 0d2a8: v_min_i32_e32 v11, v11, v19
    dd 0x7e2602fa, 0xff01640b    ; 0d2ac: v_mov_b32_dpp v19, v11 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0d2b4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2216270b    ; 0d2b8: v_min_i32_e32 v11, v11, v19
    dd 0x7e2602fa, 0xff01680b    ; 0d2bc: v_mov_b32_dpp v19, v11 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf8700d1    ; 0d2c4: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_4) | instid1(VALU_DEP_1)
    dd 0x2216270b    ; 0d2c8: v_min_i32_e32 v11, v11, v19
    dd 0xbf880f9f    ; 0d2cc: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x13000b0d    ; 0d2d0: ds_bpermute_b32 v19, v13, v11
    dd 0xbfc60000    ; 0d2d8: s_wait_dscnt 0x0
    dd 0x2216270b    ; 0d2dc: v_min_i32_e32 v11, v11, v19
    dd 0xd44a0006, 0x0202170a    ; 0d2e0: v_cmp_eq_u32_e64 s6, v10, v11
    dd 0x8b040604    ; 0d2e8: s_and_b32 s4, s4, s6
    dd 0xbf88ff83    ; 0d2ec: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd501000b, 0x00110280    ; 0d2f0: v_cndmask_b32_e64 v11, 0, 1, s4
    dd 0xbf8704b1    ; 0d2f8: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xd44d0004, 0x02021680    ; 0d2fc: v_cmp_ne_u32_e64 s4, 0, v11
    dd 0xbf068004    ; 0d304: s_cmp_eq_u32 s4, 0
    dd 0xbe840804    ; 0d308: s_ctz_i32_b32 s4, s4
    dd 0x98080407    ; 0d30c: s_cselect_b32 s8, s7, s4
    dd 0xbfa0fa12    ; 0d310: s_branch 64018
    dd 0xbf870091    ; 0d314: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010007, 0x001e0cff, 0x7fffffff    ; 0d318: v_cndmask_b32_e64 v7, 0x7fffffff, v6, s7
    dd 0x7e1002fa, 0xff016107    ; 0d324: v_mov_b32_dpp v8, v7 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0d32c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x220e1107    ; 0d330: v_min_i32_e32 v7, v7, v8
    dd 0x7e1002fa, 0xff016207    ; 0d334: v_mov_b32_dpp v8, v7 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0d33c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x220e1107    ; 0d340: v_min_i32_e32 v7, v7, v8
    dd 0x7e1002fa, 0xff016407    ; 0d344: v_mov_b32_dpp v8, v7 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0d34c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x220e1107    ; 0d350: v_min_i32_e32 v7, v7, v8
    dd 0x7e1002fa, 0xff016807    ; 0d354: v_mov_b32_dpp v8, v7 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf8700d1    ; 0d35c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_4) | instid1(VALU_DEP_1)
    dd 0x220e1107    ; 0d360: v_min_i32_e32 v7, v7, v8
    dd 0xbf880f9f    ; 0d364: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x0800070d    ; 0d368: ds_bpermute_b32 v8, v13, v7
    dd 0xbfc60000    ; 0d370: s_wait_dscnt 0x0
    dd 0x220e1107    ; 0d374: v_min_i32_e32 v7, v7, v8
    dd 0xd44a0002, 0x02020f06    ; 0d378: v_cmp_eq_u32_e64 s2, v6, v7
    dd 0x8b020207    ; 0d380: s_and_b32 s2, s7, s2
    dd 0xbf88ff83    ; 0d384: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd5010007, 0x00090280    ; 0d388: v_cndmask_b32_e64 v7, 0, 1, s2
    dd 0xbf8704b1    ; 0d390: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xd44d0002, 0x02020e80    ; 0d394: v_cmp_ne_u32_e64 s2, 0, v7
    dd 0xbf068002    ; 0d39c: s_cmp_eq_u32 s2, 0
    dd 0xbe820802    ; 0d3a0: s_ctz_i32_b32 s2, s2
    dd 0x98150205    ; 0d3a4: s_cselect_b32 s21, s5, s2
    dd 0xbfa0fa15    ; 0d3a8: s_branch 64021
