; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT
; BF16 router, 16 x 48 tile, 97..384 rows, omits 672 private LDS candidate writes/WG (keeps all raw global scores).
; LDS 308240 B, kernarg 96 B, code 54228 B.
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
    dd 0xbfa210a2    ; 00058: s_cbranch_scc1 4258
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
    dd 0xbfa41095    ; 0008c: s_cbranch_vccnz 4245
    dd 0x8103c73e    ; 00090: s_add_co_i32 s3, s62, -7
    dd 0xbf8704c9    ; 00094: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_3) | instid1(SALU_CYCLE_1)
    dd 0xbf0ac603    ; 00098: s_cmp_lt_u32 s3, -6
    dd 0x980380c1    ; 0009c: s_cselect_b32 s3, -1, 0
    dd 0xbf04813f    ; 000a0: s_cmp_lt_i32 s63, 1
    dd 0x980480c1    ; 000a4: s_cselect_b32 s4, -1, 0
    dd 0x8c030403    ; 000a8: s_or_b32 s3, s3, s4
    dd 0xbf870009    ; 000ac: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b037e03    ; 000b0: s_and_b32 s3, s3, exec_lo
    dd 0xbfa2108b    ; 000b4: s_cbranch_scc1 4235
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
    dd 0xbfa23193    ; 00108: s_cbranch_scc1 12691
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
    dd 0xbfa4000a    ; 0018c: s_cbranch_vccnz 10
    dd 0xbf06863e    ; 00190: s_cmp_eq_u32 s62, 6
    dd 0x980280c1    ; 00194: s_cselect_b32 s2, -1, 0
    dd 0x8104ff3c, 0xffffff9f    ; 00198: s_add_co_i32 s4, s60, 0xffffff9f
    dd 0x8b024602    ; 001a0: s_and_b32 s2, s2, s70
    dd 0xbf0aff04, 0x00000120    ; 001a4: s_cmp_lt_u32 s4, 0x120
    dd 0x980480c1    ; 001ac: s_cselect_b32 s4, -1, 0
    dd 0xbf870009    ; 001b0: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b270402    ; 001b4: s_and_b32 s39, s2, s4
    dd 0xf4108b00, 0xf8000000    ; 001b8: s_load_b512 s[44:59], s[0:1], 0x0 nv
    dd 0xbfc50000    ; 001c0: s_wait_xcnt 0x0
    dd 0x96004303    ; 001c4: s_mul_i32 s0, s3, s67
    dd 0xbe900081    ; 001c8: s_mov_b32 s16, 1
    dd 0x81018103    ; 001cc: s_add_co_i32 s1, s3, 1
    dd 0xbe8400b0    ; 001d0: s_mov_b32 s4, 48
    dd 0x81800026    ; 001d4: s_sub_co_i32 s0, s38, s0
    dd 0x3664008f    ; 001d8: v_and_b32_e32 v50, 15, v0
    dd 0x81824300    ; 001dc: s_sub_co_i32 s2, s0, s67
    dd 0xbf094300    ; 001e0: s_cmp_ge_u32 s0, s67
    dd 0x7e043a80    ; 001e4: v_mov_b64_e32 v[2:3], 0
    dd 0x98010301    ; 001e8: s_cselect_b32 s1, s1, s3
    dd 0x98000002    ; 001ec: s_cselect_b32 s0, s2, s0
    dd 0x81028101    ; 001f0: s_add_co_i32 s2, s1, 1
    dd 0xbf094300    ; 001f4: s_cmp_ge_u32 s0, s67
    dd 0x98000102    ; 001f8: s_cselect_b32 s0, s2, s1
    dd 0xbf870499    ; 001fc: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8d000600    ; 00200: s_xor_b32 s0, s0, s6
    dd 0x81c20600    ; 00204: s_sub_co_i32 s66, s0, s6
    dd 0xbf870499    ; 00208: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x96004342    ; 0020c: s_mul_i32 s0, s66, s67
    dd 0x81c90005    ; 00210: s_sub_co_i32 s73, s5, s0
    dd 0x8b007e27    ; 00214: s_and_b32 s0, s39, exec_lo
    dd 0x9624b049    ; 00218: s_mul_i32 s36, s73, 48
    dd 0xbfa10004    ; 0021c: s_cbranch_scc0 4
    dd 0xd60b0002, 0x00910732    ; 00220: v_mad_u32_u24 v2, v50, 3, s36
    dd 0xbf870001    ; 00228: s_delay_alu instid0(VALU_DEP_1)
    dd 0x3406049f    ; 0022c: v_ashrrev_i32_e32 v3, 31, v2
    dd 0xbfc70000    ; 00230: s_wait_kmcnt 0x0
    dd 0xbf870001    ; 00234: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd6520002, 0x00c10502    ; 00238: v_lshl_add_u64 v[2:3], v[2:3], 2, s[48:49]
    dd 0x84228442    ; 00240: s_lshl_b32 s34, s66, 4
    dd 0xbe8c0090    ; 00244: s_mov_b32 s12, 16
    dd 0xbea90080    ; 00248: s_mov_b32 s41, 0
    dd 0x8180243d    ; 0024c: s_sub_co_i32 s0, s61, s36
    dd 0xbf880f9f    ; 00250: s_wait_alu depctr_va_vdst(0)
    dd 0xee05807c, 0x00000008, 0x00000002    ; 00254: global_load_b96 v[8:10], v[2:3], off
    dd 0x86259f24    ; 00260: s_ashr_i32 s37, s36, 31
    dd 0xbe8e00ff, 0x00010000    ; 00264: s_mov_b32 s14, 0x10000
    dd 0xb00d2800    ; 0026c: s_movk_i32 s13, 0x2800
    dd 0xbe8900ff, 0x01000000    ; 00270: s_mov_b32 s9, 0x1000000
    dd 0xbe8800ff, 0x07500000    ; 00278: s_mov_b32 s8, 0x7500000
    dd 0x8182223c    ; 00280: s_sub_co_i32 s2, s60, s34
    dd 0x8903b000    ; 00284: s_min_i32 s3, s0, 48
    dd 0x86239f22    ; 00288: s_ashr_i32 s35, s34, 31
    dd 0xaa80ff24, 0x00002800    ; 0028c: s_mul_u64 s[0:1], s[36:37], 0x2800
    dd 0x89489002    ; 00294: s_min_i32 s72, s2, 16
    dd 0xaa86ff22, 0x00002800    ; 00298: s_mul_u64 s[6:7], s[34:35], 0x2800
    dd 0x84029003    ; 002a0: s_lshl_b32 s2, s3, 16
    dd 0x840a9048    ; 002a4: s_lshl_b32 s10, s72, 16
    dd 0xa992002e    ; 002a8: s_add_nc_u64 s[18:19], s[46:47], s[0:1]
    dd 0xbe940010    ; 002ac: s_mov_b32 s20, s16
    dd 0xa996062c    ; 002b0: s_add_nc_u64 s[22:23], s[44:45], s[6:7]
    dd 0xbe980010    ; 002b4: s_mov_b32 s24, s16
    dd 0xbe9c0010    ; 002b8: s_mov_b32 s28, s16
    dd 0xbe8b0009    ; 002bc: s_mov_b32 s11, s9
    dd 0xbe8f0029    ; 002c0: s_mov_b32 s15, s41
    dd 0xbe800008    ; 002c4: s_mov_b32 s0, s8
    dd 0xbe810009    ; 002c8: s_mov_b32 s1, s9
    dd 0xbe830009    ; 002cc: s_mov_b32 s3, s9
    dd 0xbe85000d    ; 002d0: s_mov_b32 s5, s13
    dd 0xbe86000e    ; 002d4: s_mov_b32 s6, s14
    dd 0xbe870029    ; 002d8: s_mov_b32 s7, s41
    dd 0x7e220500    ; 002dc: v_readfirstlane_b32 s17, v0
    dd 0x36020090    ; 002e0: v_and_b32_e32 v1, 16, v0
    dd 0xbfc50000    ; 002e4: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 002e8: s_wait_alu depctr_vm_vsrc(0)
    dd 0x160464ff, 0x00000110    ; 002ec: v_mul_u32_u24_e32 v2, 0x110, v50
    dd 0x85288511    ; 002f4: s_lshr_b32 s40, s17, 5
    dd 0x30020281    ; 002f8: v_lshlrev_b32_e32 v1, 1, v1
    dd 0x9625ff28, 0x00002200    ; 002fc: s_mul_i32 s37, s40, 0x2200
    dd 0x961dff28, 0x00006600    ; 00304: s_mul_i32 s29, s40, 0x6600
    dd 0xaa9aff28, 0x00000500    ; 0030c: s_mul_u64 s[26:27], s[40:41], 0x500
    dd 0x8111ff25, 0x00007400    ; 00314: s_add_co_i32 s17, s37, 0x7400
    dd 0x8115ff1d, 0x00018400    ; 0031c: s_add_co_i32 s21, s29, 0x18400
    dd 0x8119ff25, 0x00008500    ; 00324: s_add_co_i32 s25, s37, 0x8500
    dd 0x811dff1d, 0x0001b700    ; 0032c: s_add_co_i32 s29, s29, 0x1b700
    dd 0xa9ac1a16    ; 00334: s_add_nc_u64 s[44:45], s[22:23], s[26:27]
    dd 0xa9aa1a12    ; 00338: s_add_nc_u64 s[42:43], s[18:19], s[26:27]
    dd 0x8b13ff2d, 0x01ffffff    ; 0033c: s_and_b32 s19, s45, 0x1ffffff
    dd 0x8b17ff2b, 0x01ffffff    ; 00344: s_and_b32 s23, s43, 0x1ffffff
    dd 0xa99aff2c, 0x00000100    ; 0034c: s_add_nc_u64 s[26:27], s[44:45], 0x100
    dd 0xa99eff2a, 0x00000100    ; 00354: s_add_nc_u64 s[30:31], s[42:43], 0x100
    dd 0xbe92002c    ; 0035c: s_mov_b32 s18, s44
    dd 0xbe93129f    ; 00360: s_bitset1_b32 s19, 31
    dd 0xbe96002a    ; 00364: s_mov_b32 s22, s42
    dd 0xd0710001, 0x7c000000, 0x7c7c0810    ; 00368: tensor_load_to_lds s[16:19], s[8:15]
    dd 0x7e000000    ; 00374: v_nop
    dd 0xbe97129f    ; 00378: s_bitset1_b32 s23, 31
    dd 0x8b12ff1b, 0x01ffffff    ; 0037c: s_and_b32 s18, s27, 0x1ffffff
    dd 0xbfcb000a    ; 00384: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c100000, 0x7c7c0014    ; 00388: tensor_load_to_lds s[20:23], s[0:7] th:TH_LOAD_NT
    dd 0x7e000000    ; 00394: v_nop
    dd 0x8b13ff1f, 0x01ffffff    ; 00398: s_and_b32 s19, s31, 0x1ffffff
    dd 0xd6550003, 0x04060425    ; 003a0: v_add3_u32 v3, s37, v2, v1
    dd 0x8c1bff12, 0x80000000    ; 003a8: s_or_b32 s27, s18, 0x80000000
    dd 0xd6550001, 0x04060415    ; 003b0: v_add3_u32 v1, s21, v2, v1
    dd 0xbfcb000a    ; 003b8: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x7c7c0818    ; 003bc: tensor_load_to_lds s[24:27], s[8:15]
    dd 0x7e000000    ; 003c8: v_nop
    dd 0x8c1fff13, 0x80000000    ; 003cc: s_or_b32 s31, s19, 0x80000000
    dd 0xbfcb000a    ; 003d4: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c100000, 0x7c7c001c    ; 003d8: tensor_load_to_lds s[28:31], s[0:7] th:TH_LOAD_NT
    dd 0x7e000000    ; 003e4: v_nop
    dd 0xbfcb0002    ; 003e8: s_wait_tensorcnt 0x2
    dd 0xbf880f9f    ; 003ec: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc0010, 0x10000001    ; 003f0: ds_load_b128 v[16:19], v1 offset:16
    dd 0xdbfc7400, 0x14000003    ; 003f8: ds_load_b128 v[20:23], v3 offset:29696
    dd 0xdbfc7410, 0x18000003    ; 00400: ds_load_b128 v[24:27], v3 offset:29712
    dd 0xdbfc0000, 0x0c000001    ; 00408: ds_load_b128 v[12:15], v1
    dd 0xdbfc1100, 0x1c000001    ; 00410: ds_load_b128 v[28:31], v1 offset:4352
    dd 0xdbfc1110, 0x20000001    ; 00418: ds_load_b128 v[32:35], v1 offset:4368
    dd 0xdbfc2200, 0x24000001    ; 00420: ds_load_b128 v[36:39], v1 offset:8704
    dd 0xdbfc2210, 0x28000001    ; 00428: ds_load_b128 v[40:43], v1 offset:8720
    dd 0xdbfc0040, 0x34000001    ; 00430: ds_load_b128 v[52:55], v1 offset:64
    dd 0xdbfc0050, 0x38000001    ; 00438: ds_load_b128 v[56:59], v1 offset:80
    dd 0xdbfc7440, 0x3c000003    ; 00440: ds_load_b128 v[60:63], v3 offset:29760
    dd 0xdbfc7450, 0x40000003    ; 00448: ds_load_b128 v[64:67], v3 offset:29776
    dd 0xdbfc1150, 0x48000001    ; 00450: ds_load_b128 v[72:75], v1 offset:4432
    dd 0xdbfc1140, 0x44000001    ; 00458: ds_load_b128 v[68:71], v1 offset:4416
    dd 0xdbfc2250, 0x50000001    ; 00460: ds_load_b128 v[80:83], v1 offset:8784
    dd 0xdbfc2240, 0x4c000001    ; 00468: ds_load_b128 v[76:79], v1 offset:8768
    dd 0xdbfc7490, 0x58000003    ; 00470: ds_load_b128 v[88:91], v3 offset:29840
    dd 0xdbfc7480, 0x54000003    ; 00478: ds_load_b128 v[84:87], v3 offset:29824
    dd 0xdbfc0090, 0x60000001    ; 00480: ds_load_b128 v[96:99], v1 offset:144
    dd 0xbfc6000f    ; 00488: s_wait_dscnt 0xf
    dd 0xcc620064, 0x1a02290c    ; 0048c: v_wmma_f32_16x16x32_bf16 v[100:107], v[12:19], v[20:27], 0
    dd 0xdbfc0080, 0x5c000001    ; 00494: ds_load_b128 v[92:95], v1 offset:128
    dd 0xbf880f9f    ; 0049c: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc1190, 0x10000001    ; 004a0: ds_load_b128 v[16:19], v1 offset:4496
    dd 0xdbfc1180, 0x0c000001    ; 004a8: ds_load_b128 v[12:15], v1 offset:4480
    dd 0xdbfc2290, 0x70000001    ; 004b0: ds_load_b128 v[112:115], v1 offset:8848
    dd 0xdbfc2280, 0x6c000001    ; 004b8: ds_load_b128 v[108:111], v1 offset:8832
    dd 0xdbfc74d0, 0x78000003    ; 004c0: ds_load_b128 v[120:123], v3 offset:29904
    dd 0xdbfc74c0, 0x74000003    ; 004c8: ds_load_b128 v[116:119], v3 offset:29888
    dd 0xbfc60014    ; 004d0: s_wait_dscnt 0x14
    dd 0xcc62007c, 0x1a02291c    ; 004d4: v_wmma_f32_16x16x32_bf16 v[124:131], v[28:35], v[20:27], 0
    dd 0xdbfc00d0, 0x88000001    ; 004dc: ds_load_b128 v[136:139], v1 offset:208
    dd 0xdbfc00c0, 0x84000001    ; 004e4: ds_load_b128 v[132:135], v1 offset:192
    dd 0xbf880f9f    ; 004ec: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc11d0, 0x20000001    ; 004f0: ds_load_b128 v[32:35], v1 offset:4560
    dd 0xdbfc11c0, 0x1c000001    ; 004f8: ds_load_b128 v[28:31], v1 offset:4544
    dd 0xdbfc22d0, 0x90000001    ; 00500: ds_load_b128 v[144:147], v1 offset:8912
    dd 0xdbfc22c0, 0x8c000001    ; 00508: ds_load_b128 v[140:143], v1 offset:8896
    dd 0xbfc60018    ; 00510: s_wait_dscnt 0x18
    dd 0xcc620094, 0x1a022924    ; 00514: v_wmma_f32_16x16x32_bf16 v[148:155], v[36:43], v[20:27], 0
    dd 0xbfc60014    ; 0051c: s_wait_dscnt 0x14
    dd 0xcc620064, 0x1d927934    ; 00520: v_wmma_f32_16x16x32_bf16 v[100:107], v[52:59], v[60:67], v[100:107]
    dd 0xbfc60012    ; 00528: s_wait_dscnt 0x12
    dd 0xcc62007c, 0x1df27944    ; 0052c: v_wmma_f32_16x16x32_bf16 v[124:131], v[68:75], v[60:67], v[124:131]
    dd 0xbfc60010    ; 00534: s_wait_dscnt 0x10
    dd 0xbf8703a7    ; 00538: s_delay_alu instid0(TRANS32_DEP_3) | instskip(SKIP_1) | instid1(TRANS32_DEP_3)
    dd 0xcc620094, 0x1e52794c    ; 0053c: v_wmma_f32_16x16x32_bf16 v[148:155], v[76:83], v[60:67], v[148:155]
    dd 0xbfc6000c    ; 00544: s_wait_dscnt 0xc
    dd 0xcc620064, 0x1d92a95c    ; 00548: v_wmma_f32_16x16x32_bf16 v[100:107], v[92:99], v[84:91], v[100:107]
    dd 0xbfc6000a    ; 00550: s_wait_dscnt 0xa
    dd 0xbf8703a7    ; 00554: s_delay_alu instid0(TRANS32_DEP_3) | instskip(SKIP_1) | instid1(TRANS32_DEP_3)
    dd 0xcc62007c, 0x1df2a90c    ; 00558: v_wmma_f32_16x16x32_bf16 v[124:131], v[12:19], v[84:91], v[124:131]
    dd 0xbfc60008    ; 00560: s_wait_dscnt 0x8
    dd 0xcc620094, 0x1e52a96c    ; 00564: v_wmma_f32_16x16x32_bf16 v[148:155], v[108:115], v[84:91], v[148:155]
    dd 0xbfc60004    ; 0056c: s_wait_dscnt 0x4
    dd 0xbf8703a7    ; 00570: s_delay_alu instid0(TRANS32_DEP_3) | instskip(SKIP_1) | instid1(TRANS32_DEP_3)
    dd 0xcc620064, 0x1d92e984    ; 00574: v_wmma_f32_16x16x32_bf16 v[100:107], v[132:139], v[116:123], v[100:107]
    dd 0xbfc60002    ; 0057c: s_wait_dscnt 0x2
    dd 0xcc62007c, 0x1df2e91c    ; 00580: v_wmma_f32_16x16x32_bf16 v[124:131], v[28:35], v[116:123], v[124:131]
    dd 0xbfc60000    ; 00588: s_wait_dscnt 0x0
    dd 0xbf870007    ; 0058c: s_delay_alu instid0(TRANS32_DEP_3)
    dd 0xcc620094, 0x1e52e98c    ; 00590: v_wmma_f32_16x16x32_bf16 v[148:155], v[140:147], v[116:123], v[148:155]
    dd 0xbfc60000    ; 00598: s_wait_dscnt 0x0
    dd 0xa992ff2c, 0x00000200    ; 0059c: s_add_nc_u64 s[18:19], s[44:45], 0x200
    dd 0xa996ff2a, 0x00000200    ; 005a4: s_add_nc_u64 s[22:23], s[42:43], 0x200
    dd 0x8b13ff13, 0x01ffffff    ; 005ac: s_and_b32 s19, s19, 0x1ffffff
    dd 0x8b17ff17, 0x01ffffff    ; 005b4: s_and_b32 s23, s23, 0x1ffffff
    dd 0xbe93129f    ; 005bc: s_bitset1_b32 s19, 31
    dd 0xbe97129f    ; 005c0: s_bitset1_b32 s23, 31
    dd 0xd0710001, 0x7c000000, 0x7c7c0810    ; 005c4: tensor_load_to_lds s[16:19], s[8:15]
    dd 0x7e000000    ; 005d0: v_nop
    dd 0xbfcb000a    ; 005d4: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c100000, 0x7c7c0014    ; 005d8: tensor_load_to_lds s[20:23], s[0:7] th:TH_LOAD_NT
    dd 0x7e000000    ; 005e4: v_nop
    dd 0xbfcb0002    ; 005e8: s_wait_tensorcnt 0x2
    dd 0xbf884f9f    ; 005ec: s_wait_alu depctr_va_vdst(4)
    dd 0xdbfc3310, 0x10000001    ; 005f0: ds_load_b128 v[16:19], v1 offset:13072
    dd 0xdbfc8500, 0x14000003    ; 005f8: ds_load_b128 v[20:23], v3 offset:34048
    dd 0xdbfc8510, 0x18000003    ; 00600: ds_load_b128 v[24:27], v3 offset:34064
    dd 0xdbfc3300, 0x0c000001    ; 00608: ds_load_b128 v[12:15], v1 offset:13056
    dd 0xbf881f9f    ; 00610: s_wait_alu depctr_va_vdst(1)
    dd 0xdbfc4400, 0x1c000001    ; 00614: ds_load_b128 v[28:31], v1 offset:17408
    dd 0xdbfc4410, 0x20000001    ; 0061c: ds_load_b128 v[32:35], v1 offset:17424
    dd 0xdbfc5500, 0x24000001    ; 00624: ds_load_b128 v[36:39], v1 offset:21760
    dd 0xdbfc5510, 0x28000001    ; 0062c: ds_load_b128 v[40:43], v1 offset:21776
    dd 0xdbfc3340, 0x34000001    ; 00634: ds_load_b128 v[52:55], v1 offset:13120
    dd 0xdbfc3350, 0x38000001    ; 0063c: ds_load_b128 v[56:59], v1 offset:13136
    dd 0xdbfc8540, 0x3c000003    ; 00644: ds_load_b128 v[60:63], v3 offset:34112
    dd 0xdbfc8550, 0x40000003    ; 0064c: ds_load_b128 v[64:67], v3 offset:34128
    dd 0xdbfc4450, 0x48000001    ; 00654: ds_load_b128 v[72:75], v1 offset:17488
    dd 0xdbfc4440, 0x44000001    ; 0065c: ds_load_b128 v[68:71], v1 offset:17472
    dd 0xdbfc5550, 0x50000001    ; 00664: ds_load_b128 v[80:83], v1 offset:21840
    dd 0xdbfc5540, 0x4c000001    ; 0066c: ds_load_b128 v[76:79], v1 offset:21824
    dd 0xdbfc8590, 0x58000003    ; 00674: ds_load_b128 v[88:91], v3 offset:34192
    dd 0xdbfc8580, 0x54000003    ; 0067c: ds_load_b128 v[84:87], v3 offset:34176
    dd 0xdbfc3390, 0x60000001    ; 00684: ds_load_b128 v[96:99], v1 offset:13200
    dd 0xbfc6000f    ; 0068c: s_wait_dscnt 0xf
    dd 0xcc620064, 0x1d92290c    ; 00690: v_wmma_f32_16x16x32_bf16 v[100:107], v[12:19], v[20:27], v[100:107]
    dd 0xdbfc3380, 0x5c000001    ; 00698: ds_load_b128 v[92:95], v1 offset:13184
    dd 0xbf880f9f    ; 006a0: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc4490, 0x10000001    ; 006a4: ds_load_b128 v[16:19], v1 offset:17552
    dd 0xdbfc4480, 0x0c000001    ; 006ac: ds_load_b128 v[12:15], v1 offset:17536
    dd 0xdbfc5590, 0x70000001    ; 006b4: ds_load_b128 v[112:115], v1 offset:21904
    dd 0xdbfc5580, 0x6c000001    ; 006bc: ds_load_b128 v[108:111], v1 offset:21888
    dd 0xdbfc85d0, 0x78000003    ; 006c4: ds_load_b128 v[120:123], v3 offset:34256
    dd 0xdbfc85c0, 0x74000003    ; 006cc: ds_load_b128 v[116:119], v3 offset:34240
    dd 0xbfc60014    ; 006d4: s_wait_dscnt 0x14
    dd 0xcc62007c, 0x1df2291c    ; 006d8: v_wmma_f32_16x16x32_bf16 v[124:131], v[28:35], v[20:27], v[124:131]
    dd 0xbf880f9f    ; 006e0: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc33d0, 0x20000001    ; 006e4: ds_load_b128 v[32:35], v1 offset:13264
    dd 0xdbfc33c0, 0x1c000001    ; 006ec: ds_load_b128 v[28:31], v1 offset:13248
    dd 0xdbfc44d0, 0x88000001    ; 006f4: ds_load_b128 v[136:139], v1 offset:17616
    dd 0xdbfc44c0, 0x84000001    ; 006fc: ds_load_b128 v[132:135], v1 offset:17600
    dd 0xdbfc55d0, 0x90000001    ; 00704: ds_load_b128 v[144:147], v1 offset:21968
    dd 0xdbfc55c0, 0x8c000001    ; 0070c: ds_load_b128 v[140:143], v1 offset:21952
    dd 0xbfc60018    ; 00714: s_wait_dscnt 0x18
    dd 0xcc620094, 0x1e522924    ; 00718: v_wmma_f32_16x16x32_bf16 v[148:155], v[36:43], v[20:27], v[148:155]
    dd 0xbfc60014    ; 00720: s_wait_dscnt 0x14
    dd 0xcc620064, 0x1d927934    ; 00724: v_wmma_f32_16x16x32_bf16 v[100:107], v[52:59], v[60:67], v[100:107]
    dd 0xbfc60012    ; 0072c: s_wait_dscnt 0x12
    dd 0xcc62007c, 0x1df27944    ; 00730: v_wmma_f32_16x16x32_bf16 v[124:131], v[68:75], v[60:67], v[124:131]
    dd 0xbfc60010    ; 00738: s_wait_dscnt 0x10
    dd 0xbf8703a7    ; 0073c: s_delay_alu instid0(TRANS32_DEP_3) | instskip(SKIP_1) | instid1(TRANS32_DEP_3)
    dd 0xcc620094, 0x1e52794c    ; 00740: v_wmma_f32_16x16x32_bf16 v[148:155], v[76:83], v[60:67], v[148:155]
    dd 0xbfc6000c    ; 00748: s_wait_dscnt 0xc
    dd 0xcc620064, 0x1d92a95c    ; 0074c: v_wmma_f32_16x16x32_bf16 v[100:107], v[92:99], v[84:91], v[100:107]
    dd 0xbfc6000a    ; 00754: s_wait_dscnt 0xa
    dd 0xbf8703a7    ; 00758: s_delay_alu instid0(TRANS32_DEP_3) | instskip(SKIP_1) | instid1(TRANS32_DEP_3)
    dd 0xcc62007c, 0x1df2a90c    ; 0075c: v_wmma_f32_16x16x32_bf16 v[124:131], v[12:19], v[84:91], v[124:131]
    dd 0xbfc60008    ; 00764: s_wait_dscnt 0x8
    dd 0xcc620094, 0x1e52a96c    ; 00768: v_wmma_f32_16x16x32_bf16 v[148:155], v[108:115], v[84:91], v[148:155]
    dd 0xbfc60004    ; 00770: s_wait_dscnt 0x4
    dd 0xbf8703a7    ; 00774: s_delay_alu instid0(TRANS32_DEP_3) | instskip(SKIP_1) | instid1(TRANS32_DEP_3)
    dd 0xcc620064, 0x1d92e91c    ; 00778: v_wmma_f32_16x16x32_bf16 v[100:107], v[28:35], v[116:123], v[100:107]
    dd 0xbfc60002    ; 00780: s_wait_dscnt 0x2
    dd 0xcc62007c, 0x1df2e984    ; 00784: v_wmma_f32_16x16x32_bf16 v[124:131], v[132:139], v[116:123], v[124:131]
    dd 0xbfc60000    ; 0078c: s_wait_dscnt 0x0
    dd 0xbf870007    ; 00790: s_delay_alu instid0(TRANS32_DEP_3)
    dd 0xcc620094, 0x1e52e98c    ; 00794: v_wmma_f32_16x16x32_bf16 v[148:155], v[140:147], v[116:123], v[148:155]
    dd 0xbfc60000    ; 0079c: s_wait_dscnt 0x0
    dd 0xa99aff2c, 0x00000300    ; 007a0: s_add_nc_u64 s[26:27], s[44:45], 0x300
    dd 0xa99eff2a, 0x00000300    ; 007a8: s_add_nc_u64 s[30:31], s[42:43], 0x300
    dd 0x8b12ff1b, 0x01ffffff    ; 007b0: s_and_b32 s18, s27, 0x1ffffff
    dd 0x8b13ff1f, 0x01ffffff    ; 007b8: s_and_b32 s19, s31, 0x1ffffff
    dd 0x8c1bff12, 0x80000000    ; 007c0: s_or_b32 s27, s18, 0x80000000
    dd 0x8c1fff13, 0x80000000    ; 007c8: s_or_b32 s31, s19, 0x80000000
    dd 0xd0710001, 0x7c000000, 0x7c7c0818    ; 007d0: tensor_load_to_lds s[24:27], s[8:15]
    dd 0x7e000000    ; 007dc: v_nop
    dd 0xbfcb000a    ; 007e0: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c100000, 0x7c7c001c    ; 007e4: tensor_load_to_lds s[28:31], s[0:7] th:TH_LOAD_NT
    dd 0x7e000000    ; 007f0: v_nop
    dd 0xbfcb0002    ; 007f4: s_wait_tensorcnt 0x2
    dd 0xbf884f9f    ; 007f8: s_wait_alu depctr_va_vdst(4)
    dd 0xdbfc0010, 0x10000001    ; 007fc: ds_load_b128 v[16:19], v1 offset:16
    dd 0xdbfc7400, 0x14000003    ; 00804: ds_load_b128 v[20:23], v3 offset:29696
    dd 0xdbfc7410, 0x18000003    ; 0080c: ds_load_b128 v[24:27], v3 offset:29712
    dd 0xdbfc0000, 0x0c000001    ; 00814: ds_load_b128 v[12:15], v1
    dd 0xbf882f9f    ; 0081c: s_wait_alu depctr_va_vdst(2)
    dd 0xdbfc1100, 0x1c000001    ; 00820: ds_load_b128 v[28:31], v1 offset:4352
    dd 0xdbfc1110, 0x20000001    ; 00828: ds_load_b128 v[32:35], v1 offset:4368
    dd 0xdbfc2200, 0x24000001    ; 00830: ds_load_b128 v[36:39], v1 offset:8704
    dd 0xdbfc2210, 0x28000001    ; 00838: ds_load_b128 v[40:43], v1 offset:8720
    dd 0xdbfc0040, 0x34000001    ; 00840: ds_load_b128 v[52:55], v1 offset:64
    dd 0xdbfc0050, 0x38000001    ; 00848: ds_load_b128 v[56:59], v1 offset:80
    dd 0xdbfc7440, 0x3c000003    ; 00850: ds_load_b128 v[60:63], v3 offset:29760
    dd 0xdbfc7450, 0x40000003    ; 00858: ds_load_b128 v[64:67], v3 offset:29776
    dd 0xdbfc1150, 0x48000001    ; 00860: ds_load_b128 v[72:75], v1 offset:4432
    dd 0xdbfc1140, 0x44000001    ; 00868: ds_load_b128 v[68:71], v1 offset:4416
    dd 0xdbfc2250, 0x50000001    ; 00870: ds_load_b128 v[80:83], v1 offset:8784
    dd 0xdbfc2240, 0x4c000001    ; 00878: ds_load_b128 v[76:79], v1 offset:8768
    dd 0xdbfc7490, 0x58000003    ; 00880: ds_load_b128 v[88:91], v3 offset:29840
    dd 0xdbfc7480, 0x54000003    ; 00888: ds_load_b128 v[84:87], v3 offset:29824
    dd 0xdbfc0090, 0x60000001    ; 00890: ds_load_b128 v[96:99], v1 offset:144
    dd 0xbfc6000f    ; 00898: s_wait_dscnt 0xf
    dd 0xcc620064, 0x1d92290c    ; 0089c: v_wmma_f32_16x16x32_bf16 v[100:107], v[12:19], v[20:27], v[100:107]
    dd 0xdbfc0080, 0x5c000001    ; 008a4: ds_load_b128 v[92:95], v1 offset:128
    dd 0xbf880f9f    ; 008ac: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc1190, 0x10000001    ; 008b0: ds_load_b128 v[16:19], v1 offset:4496
    dd 0xdbfc1180, 0x0c000001    ; 008b8: ds_load_b128 v[12:15], v1 offset:4480
    dd 0xdbfc2290, 0x70000001    ; 008c0: ds_load_b128 v[112:115], v1 offset:8848
    dd 0xdbfc2280, 0x6c000001    ; 008c8: ds_load_b128 v[108:111], v1 offset:8832
    dd 0xdbfc74d0, 0x78000003    ; 008d0: ds_load_b128 v[120:123], v3 offset:29904
    dd 0xdbfc74c0, 0x74000003    ; 008d8: ds_load_b128 v[116:119], v3 offset:29888
    dd 0xbfc60014    ; 008e0: s_wait_dscnt 0x14
    dd 0xcc62007c, 0x1df2291c    ; 008e4: v_wmma_f32_16x16x32_bf16 v[124:131], v[28:35], v[20:27], v[124:131]
    dd 0xbf880f9f    ; 008ec: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc00d0, 0x20000001    ; 008f0: ds_load_b128 v[32:35], v1 offset:208
    dd 0xdbfc00c0, 0x1c000001    ; 008f8: ds_load_b128 v[28:31], v1 offset:192
    dd 0xdbfc11d0, 0x88000001    ; 00900: ds_load_b128 v[136:139], v1 offset:4560
    dd 0xdbfc11c0, 0x84000001    ; 00908: ds_load_b128 v[132:135], v1 offset:4544
    dd 0xdbfc22d0, 0x90000001    ; 00910: ds_load_b128 v[144:147], v1 offset:8912
    dd 0xdbfc22c0, 0x8c000001    ; 00918: ds_load_b128 v[140:143], v1 offset:8896
    dd 0xbfc60018    ; 00920: s_wait_dscnt 0x18
    dd 0xcc620094, 0x1e522924    ; 00924: v_wmma_f32_16x16x32_bf16 v[148:155], v[36:43], v[20:27], v[148:155]
    dd 0xbfc60014    ; 0092c: s_wait_dscnt 0x14
    dd 0xcc620064, 0x1d927934    ; 00930: v_wmma_f32_16x16x32_bf16 v[100:107], v[52:59], v[60:67], v[100:107]
    dd 0xbfc60012    ; 00938: s_wait_dscnt 0x12
    dd 0xcc62007c, 0x1df27944    ; 0093c: v_wmma_f32_16x16x32_bf16 v[124:131], v[68:75], v[60:67], v[124:131]
    dd 0xbfc60010    ; 00944: s_wait_dscnt 0x10
    dd 0xbf8703a7    ; 00948: s_delay_alu instid0(TRANS32_DEP_3) | instskip(SKIP_1) | instid1(TRANS32_DEP_3)
    dd 0xcc620094, 0x1e52794c    ; 0094c: v_wmma_f32_16x16x32_bf16 v[148:155], v[76:83], v[60:67], v[148:155]
    dd 0xbfc6000c    ; 00954: s_wait_dscnt 0xc
    dd 0xcc620064, 0x1d92a95c    ; 00958: v_wmma_f32_16x16x32_bf16 v[100:107], v[92:99], v[84:91], v[100:107]
    dd 0xbfc6000a    ; 00960: s_wait_dscnt 0xa
    dd 0xbf8703a7    ; 00964: s_delay_alu instid0(TRANS32_DEP_3) | instskip(SKIP_1) | instid1(TRANS32_DEP_3)
    dd 0xcc62007c, 0x1df2a90c    ; 00968: v_wmma_f32_16x16x32_bf16 v[124:131], v[12:19], v[84:91], v[124:131]
    dd 0xbfc60008    ; 00970: s_wait_dscnt 0x8
    dd 0xcc620094, 0x1e52a96c    ; 00974: v_wmma_f32_16x16x32_bf16 v[148:155], v[108:115], v[84:91], v[148:155]
    dd 0xbfc60004    ; 0097c: s_wait_dscnt 0x4
    dd 0xbf8703a7    ; 00980: s_delay_alu instid0(TRANS32_DEP_3) | instskip(SKIP_1) | instid1(TRANS32_DEP_3)
    dd 0xcc620064, 0x1d92e91c    ; 00984: v_wmma_f32_16x16x32_bf16 v[100:107], v[28:35], v[116:123], v[100:107]
    dd 0xbfc60002    ; 0098c: s_wait_dscnt 0x2
    dd 0xcc62007c, 0x1df2e984    ; 00990: v_wmma_f32_16x16x32_bf16 v[124:131], v[132:139], v[116:123], v[124:131]
    dd 0xbfc60000    ; 00998: s_wait_dscnt 0x0
    dd 0xbf8704b7    ; 0099c: s_delay_alu instid0(TRANS32_DEP_3) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xcc620094, 0x1e52e98c    ; 009a0: v_wmma_f32_16x16x32_bf16 v[148:155], v[140:147], v[116:123], v[148:155]
    dd 0xbfc60000    ; 009a8: s_wait_dscnt 0x0
    dd 0xa992ff2c, 0x00000400    ; 009ac: s_add_nc_u64 s[18:19], s[44:45], 0x400
    dd 0x8b13ff13, 0x01ffffff    ; 009b4: s_and_b32 s19, s19, 0x1ffffff
    dd 0xbf870499    ; 009bc: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0xbe93129f    ; 009c0: s_bitset1_b32 s19, 31
    dd 0xd0710001, 0x7c000000, 0x7c7c0810    ; 009c4: tensor_load_to_lds s[16:19], s[8:15]
    dd 0x7e000000    ; 009d0: v_nop
    dd 0xbe910015    ; 009d4: s_mov_b32 s17, s21
    dd 0xa992ff2a, 0x00000400    ; 009d8: s_add_nc_u64 s[18:19], s[42:43], 0x400
    dd 0xbf870499    ; 009e0: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8b08ff13, 0x01ffffff    ; 009e4: s_and_b32 s8, s19, 0x1ffffff
    dd 0x8c13ff08, 0x80000000    ; 009ec: s_or_b32 s19, s8, 0x80000000
    dd 0xbfcb000a    ; 009f4: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c100000, 0x7c7c0010    ; 009f8: tensor_load_to_lds s[16:19], s[0:7] th:TH_LOAD_NT
    dd 0x7e000000    ; 00a04: v_nop
    dd 0xbfcb0002    ; 00a08: s_wait_tensorcnt 0x2
    dd 0xbf884f9f    ; 00a0c: s_wait_alu depctr_va_vdst(4)
    dd 0xdbfc3310, 0x10000001    ; 00a10: ds_load_b128 v[16:19], v1 offset:13072
    dd 0xdbfc8500, 0x14000003    ; 00a18: ds_load_b128 v[20:23], v3 offset:34048
    dd 0xdbfc8510, 0x18000003    ; 00a20: ds_load_b128 v[24:27], v3 offset:34064
    dd 0xdbfc3300, 0x0c000001    ; 00a28: ds_load_b128 v[12:15], v1 offset:13056
    dd 0xbf882f9f    ; 00a30: s_wait_alu depctr_va_vdst(2)
    dd 0xdbfc4400, 0x1c000001    ; 00a34: ds_load_b128 v[28:31], v1 offset:17408
    dd 0xdbfc4410, 0x20000001    ; 00a3c: ds_load_b128 v[32:35], v1 offset:17424
    dd 0xdbfc5500, 0x24000001    ; 00a44: ds_load_b128 v[36:39], v1 offset:21760
    dd 0xdbfc5510, 0x28000001    ; 00a4c: ds_load_b128 v[40:43], v1 offset:21776
    dd 0xdbfc3340, 0x34000001    ; 00a54: ds_load_b128 v[52:55], v1 offset:13120
    dd 0xdbfc3350, 0x38000001    ; 00a5c: ds_load_b128 v[56:59], v1 offset:13136
    dd 0xdbfc8540, 0x3c000003    ; 00a64: ds_load_b128 v[60:63], v3 offset:34112
    dd 0xdbfc8550, 0x40000003    ; 00a6c: ds_load_b128 v[64:67], v3 offset:34128
    dd 0xdbfc4450, 0x48000001    ; 00a74: ds_load_b128 v[72:75], v1 offset:17488
    dd 0xdbfc4440, 0x44000001    ; 00a7c: ds_load_b128 v[68:71], v1 offset:17472
    dd 0xdbfc5550, 0x50000001    ; 00a84: ds_load_b128 v[80:83], v1 offset:21840
    dd 0xdbfc5540, 0x4c000001    ; 00a8c: ds_load_b128 v[76:79], v1 offset:21824
    dd 0xdbfc8590, 0x58000003    ; 00a94: ds_load_b128 v[88:91], v3 offset:34192
    dd 0xdbfc8580, 0x54000003    ; 00a9c: ds_load_b128 v[84:87], v3 offset:34176
    dd 0xdbfc3390, 0x60000001    ; 00aa4: ds_load_b128 v[96:99], v1 offset:13200
    dd 0xbfc6000f    ; 00aac: s_wait_dscnt 0xf
    dd 0xcc620064, 0x1d92290c    ; 00ab0: v_wmma_f32_16x16x32_bf16 v[100:107], v[12:19], v[20:27], v[100:107]
    dd 0xdbfc3380, 0x5c000001    ; 00ab8: ds_load_b128 v[92:95], v1 offset:13184
    dd 0xbf880f9f    ; 00ac0: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc4490, 0x10000001    ; 00ac4: ds_load_b128 v[16:19], v1 offset:17552
    dd 0xdbfc4480, 0x0c000001    ; 00acc: ds_load_b128 v[12:15], v1 offset:17536
    dd 0xdbfc5590, 0x70000001    ; 00ad4: ds_load_b128 v[112:115], v1 offset:21904
    dd 0xdbfc5580, 0x6c000001    ; 00adc: ds_load_b128 v[108:111], v1 offset:21888
    dd 0xdbfc85d0, 0x78000003    ; 00ae4: ds_load_b128 v[120:123], v3 offset:34256
    dd 0xdbfc85c0, 0x74000003    ; 00aec: ds_load_b128 v[116:119], v3 offset:34240
    dd 0xbfc60014    ; 00af4: s_wait_dscnt 0x14
    dd 0xcc62007c, 0x1df2291c    ; 00af8: v_wmma_f32_16x16x32_bf16 v[124:131], v[28:35], v[20:27], v[124:131]
    dd 0xbf880f9f    ; 00b00: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc33d0, 0x20000001    ; 00b04: ds_load_b128 v[32:35], v1 offset:13264
    dd 0xdbfc33c0, 0x1c000001    ; 00b0c: ds_load_b128 v[28:31], v1 offset:13248
    dd 0xdbfc44d0, 0x88000001    ; 00b14: ds_load_b128 v[136:139], v1 offset:17616
    dd 0xdbfc44c0, 0x84000001    ; 00b1c: ds_load_b128 v[132:135], v1 offset:17600
    dd 0xdbfc55d0, 0x90000001    ; 00b24: ds_load_b128 v[144:147], v1 offset:21968
    dd 0xdbfc55c0, 0x8c000001    ; 00b2c: ds_load_b128 v[140:143], v1 offset:21952
    dd 0xbfc60018    ; 00b34: s_wait_dscnt 0x18
    dd 0xcc620094, 0x1e522924    ; 00b38: v_wmma_f32_16x16x32_bf16 v[148:155], v[36:43], v[20:27], v[148:155]
    dd 0xbfc60014    ; 00b40: s_wait_dscnt 0x14
    dd 0xcc620064, 0x1d927934    ; 00b44: v_wmma_f32_16x16x32_bf16 v[100:107], v[52:59], v[60:67], v[100:107]
    dd 0xbfc60012    ; 00b4c: s_wait_dscnt 0x12
    dd 0xcc62007c, 0x1df27944    ; 00b50: v_wmma_f32_16x16x32_bf16 v[124:131], v[68:75], v[60:67], v[124:131]
    dd 0xbfc60010    ; 00b58: s_wait_dscnt 0x10
    dd 0xbf8703a7    ; 00b5c: s_delay_alu instid0(TRANS32_DEP_3) | instskip(SKIP_1) | instid1(TRANS32_DEP_3)
    dd 0xcc620094, 0x1e52794c    ; 00b60: v_wmma_f32_16x16x32_bf16 v[148:155], v[76:83], v[60:67], v[148:155]
    dd 0xbfc6000c    ; 00b68: s_wait_dscnt 0xc
    dd 0xcc620064, 0x1d92a95c    ; 00b6c: v_wmma_f32_16x16x32_bf16 v[100:107], v[92:99], v[84:91], v[100:107]
    dd 0xbfc6000a    ; 00b74: s_wait_dscnt 0xa
    dd 0xbf8703a7    ; 00b78: s_delay_alu instid0(TRANS32_DEP_3) | instskip(SKIP_1) | instid1(TRANS32_DEP_3)
    dd 0xcc62007c, 0x1df2a90c    ; 00b7c: v_wmma_f32_16x16x32_bf16 v[124:131], v[12:19], v[84:91], v[124:131]
    dd 0xbfc60008    ; 00b84: s_wait_dscnt 0x8
    dd 0xcc620094, 0x1e52a96c    ; 00b88: v_wmma_f32_16x16x32_bf16 v[148:155], v[108:115], v[84:91], v[148:155]
    dd 0xbfc60004    ; 00b90: s_wait_dscnt 0x4
    dd 0xbf8703a7    ; 00b94: s_delay_alu instid0(TRANS32_DEP_3) | instskip(SKIP_1) | instid1(TRANS32_DEP_3)
    dd 0xcc620064, 0x1d92e91c    ; 00b98: v_wmma_f32_16x16x32_bf16 v[100:107], v[28:35], v[116:123], v[100:107]
    dd 0xbfc60002    ; 00ba0: s_wait_dscnt 0x2
    dd 0xcc62007c, 0x1df2e984    ; 00ba4: v_wmma_f32_16x16x32_bf16 v[124:131], v[132:139], v[116:123], v[124:131]
    dd 0xbfc60000    ; 00bac: s_wait_dscnt 0x0
    dd 0xbf870007    ; 00bb0: s_delay_alu instid0(TRANS32_DEP_3)
    dd 0xcc620094, 0x1e52e98c    ; 00bb4: v_wmma_f32_16x16x32_bf16 v[148:155], v[140:147], v[116:123], v[148:155]
    dd 0xbfcb0000    ; 00bbc: s_wait_tensorcnt 0x0
    dd 0xbf884f9f    ; 00bc0: s_wait_alu depctr_va_vdst(4)
    dd 0xdbfc0010, 0x10000001    ; 00bc4: ds_load_b128 v[16:19], v1 offset:16
    dd 0xdbfc7400, 0x14000003    ; 00bcc: ds_load_b128 v[20:23], v3 offset:29696
    dd 0xdbfc7410, 0x18000003    ; 00bd4: ds_load_b128 v[24:27], v3 offset:29712
    dd 0xdbfc0000, 0x0c000001    ; 00bdc: ds_load_b128 v[12:15], v1
    dd 0xbf882f9f    ; 00be4: s_wait_alu depctr_va_vdst(2)
    dd 0xdbfc1100, 0x1c000001    ; 00be8: ds_load_b128 v[28:31], v1 offset:4352
    dd 0xdbfc1110, 0x20000001    ; 00bf0: ds_load_b128 v[32:35], v1 offset:4368
    dd 0xdbfc2200, 0x24000001    ; 00bf8: ds_load_b128 v[36:39], v1 offset:8704
    dd 0xdbfc2210, 0x28000001    ; 00c00: ds_load_b128 v[40:43], v1 offset:8720
    dd 0xdbfc0040, 0x34000001    ; 00c08: ds_load_b128 v[52:55], v1 offset:64
    dd 0xdbfc0050, 0x38000001    ; 00c10: ds_load_b128 v[56:59], v1 offset:80
    dd 0xdbfc7440, 0x3c000003    ; 00c18: ds_load_b128 v[60:63], v3 offset:29760
    dd 0xdbfc7450, 0x40000003    ; 00c20: ds_load_b128 v[64:67], v3 offset:29776
    dd 0xdbfc1150, 0x48000001    ; 00c28: ds_load_b128 v[72:75], v1 offset:4432
    dd 0xdbfc1140, 0x44000001    ; 00c30: ds_load_b128 v[68:71], v1 offset:4416
    dd 0xdbfc2250, 0x50000001    ; 00c38: ds_load_b128 v[80:83], v1 offset:8784
    dd 0xdbfc2240, 0x4c000001    ; 00c40: ds_load_b128 v[76:79], v1 offset:8768
    dd 0xdbfc7490, 0x58000003    ; 00c48: ds_load_b128 v[88:91], v3 offset:29840
    dd 0xdbfc7480, 0x54000003    ; 00c50: ds_load_b128 v[84:87], v3 offset:29824
    dd 0xdbfc0090, 0x60000001    ; 00c58: ds_load_b128 v[96:99], v1 offset:144
    dd 0xbfc6000f    ; 00c60: s_wait_dscnt 0xf
    dd 0xcc620064, 0x1d92290c    ; 00c64: v_wmma_f32_16x16x32_bf16 v[100:107], v[12:19], v[20:27], v[100:107]
    dd 0xdbfc0080, 0x5c000001    ; 00c6c: ds_load_b128 v[92:95], v1 offset:128
    dd 0xbf880f9f    ; 00c74: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc1190, 0x10000001    ; 00c78: ds_load_b128 v[16:19], v1 offset:4496
    dd 0xdbfc1180, 0x0c000001    ; 00c80: ds_load_b128 v[12:15], v1 offset:4480
    dd 0xdbfc2290, 0x70000001    ; 00c88: ds_load_b128 v[112:115], v1 offset:8848
    dd 0xdbfc2280, 0x6c000001    ; 00c90: ds_load_b128 v[108:111], v1 offset:8832
    dd 0xdbfc74d0, 0x78000003    ; 00c98: ds_load_b128 v[120:123], v3 offset:29904
    dd 0xdbfc74c0, 0x74000003    ; 00ca0: ds_load_b128 v[116:119], v3 offset:29888
    dd 0xbfc60014    ; 00ca8: s_wait_dscnt 0x14
    dd 0xcc62007c, 0x1df2291c    ; 00cac: v_wmma_f32_16x16x32_bf16 v[124:131], v[28:35], v[20:27], v[124:131]
    dd 0xbf880f9f    ; 00cb4: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc00d0, 0x20000001    ; 00cb8: ds_load_b128 v[32:35], v1 offset:208
    dd 0xdbfc00c0, 0x1c000001    ; 00cc0: ds_load_b128 v[28:31], v1 offset:192
    dd 0xdbfc11d0, 0x88000001    ; 00cc8: ds_load_b128 v[136:139], v1 offset:4560
    dd 0xdbfc11c0, 0x84000001    ; 00cd0: ds_load_b128 v[132:135], v1 offset:4544
    dd 0xdbfc22d0, 0x90000001    ; 00cd8: ds_load_b128 v[144:147], v1 offset:8912
    dd 0xdbfc22c0, 0x8c000001    ; 00ce0: ds_load_b128 v[140:143], v1 offset:8896
    dd 0xbfc60018    ; 00ce8: s_wait_dscnt 0x18
    dd 0xcc620094, 0x1e522924    ; 00cec: v_wmma_f32_16x16x32_bf16 v[148:155], v[36:43], v[20:27], v[148:155]
    dd 0xbfc60014    ; 00cf4: s_wait_dscnt 0x14
    dd 0xcc620064, 0x1d927934    ; 00cf8: v_wmma_f32_16x16x32_bf16 v[100:107], v[52:59], v[60:67], v[100:107]
    dd 0xbfc60012    ; 00d00: s_wait_dscnt 0x12
    dd 0xcc62007c, 0x1df27944    ; 00d04: v_wmma_f32_16x16x32_bf16 v[124:131], v[68:75], v[60:67], v[124:131]
    dd 0xbfc60010    ; 00d0c: s_wait_dscnt 0x10
    dd 0xbf8703a7    ; 00d10: s_delay_alu instid0(TRANS32_DEP_3) | instskip(SKIP_1) | instid1(TRANS32_DEP_3)
    dd 0xcc620094, 0x1e52794c    ; 00d14: v_wmma_f32_16x16x32_bf16 v[148:155], v[76:83], v[60:67], v[148:155]
    dd 0xbfc6000c    ; 00d1c: s_wait_dscnt 0xc
    dd 0xcc620064, 0x1d92a95c    ; 00d20: v_wmma_f32_16x16x32_bf16 v[100:107], v[92:99], v[84:91], v[100:107]
    dd 0xbfc6000a    ; 00d28: s_wait_dscnt 0xa
    dd 0xbf8703a7    ; 00d2c: s_delay_alu instid0(TRANS32_DEP_3) | instskip(SKIP_1) | instid1(TRANS32_DEP_3)
    dd 0xcc62007c, 0x1df2a90c    ; 00d30: v_wmma_f32_16x16x32_bf16 v[124:131], v[12:19], v[84:91], v[124:131]
    dd 0xbfc60008    ; 00d38: s_wait_dscnt 0x8
    dd 0xcc620094, 0x1e52a96c    ; 00d3c: v_wmma_f32_16x16x32_bf16 v[148:155], v[108:115], v[84:91], v[148:155]
    dd 0xbfc60004    ; 00d44: s_wait_dscnt 0x4
    dd 0xbf8703a7    ; 00d48: s_delay_alu instid0(TRANS32_DEP_3) | instskip(SKIP_1) | instid1(TRANS32_DEP_3)
    dd 0xcc620064, 0x1d92e91c    ; 00d4c: v_wmma_f32_16x16x32_bf16 v[100:107], v[28:35], v[116:123], v[100:107]
    dd 0xbfc60002    ; 00d54: s_wait_dscnt 0x2
    dd 0xcc62007c, 0x1df2e984    ; 00d58: v_wmma_f32_16x16x32_bf16 v[124:131], v[132:139], v[116:123], v[124:131]
    dd 0xbfc60000    ; 00d60: s_wait_dscnt 0x0
    dd 0xbf8704d7    ; 00d64: s_delay_alu instid0(TRANS32_DEP_3) | instskip(SKIP_4) | instid1(SALU_CYCLE_1)
    dd 0xcc620094, 0x1e52e98c    ; 00d68: v_wmma_f32_16x16x32_bf16 v[148:155], v[140:147], v[116:123], v[148:155]
    dd 0xbf88ff83    ; 00d70: s_wait_alu depctr_vm_vsrc(0)
    dd 0x160264ff, 0x000000c4    ; 00d74: v_mul_u32_u24_e32 v1, 0xc4, v50
    dd 0x30040081    ; 00d7c: v_lshlrev_b32_e32 v2, 1, v0
    dd 0x9600ff28, 0xffffea40    ; 00d80: s_mul_i32 s0, s40, 0xffffea40
    dd 0x81250025    ; 00d88: s_add_co_i32 s37, s37, s0
    dd 0xbf870091    ; 00d8c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x360404a0    ; 00d90: v_and_b32_e32 v2, 32, v2
    dd 0xd6550001, 0x040a0225    ; 00d94: v_add3_u32 v1, s37, v1, v2
    dd 0xbf880f9f    ; 00d9c: s_wait_alu depctr_va_vdst(0)
    dd 0xd8380100, 0x00656401    ; 00da0: ds_store_2addr_b32 v1, v100, v101 offset1:1
    dd 0xd8380302, 0x00676601    ; 00da8: ds_store_2addr_b32 v1, v102, v103 offset0:2 offset1:3
    dd 0xd8380504, 0x00696801    ; 00db0: ds_store_2addr_b32 v1, v104, v105 offset0:4 offset1:5
    dd 0xd8380706, 0x006b6a01    ; 00db8: ds_store_2addr_b32 v1, v106, v107 offset0:6 offset1:7
    dd 0xd8381110, 0x007d7c01    ; 00dc0: ds_store_2addr_b32 v1, v124, v125 offset0:16 offset1:17
    dd 0xd8381312, 0x007f7e01    ; 00dc8: ds_store_2addr_b32 v1, v126, v127 offset0:18 offset1:19
    dd 0xd8381514, 0x00818001    ; 00dd0: ds_store_2addr_b32 v1, v128, v129 offset0:20 offset1:21
    dd 0xd8381716, 0x00838201    ; 00dd8: ds_store_2addr_b32 v1, v130, v131 offset0:22 offset1:23
    dd 0xd8382120, 0x00959401    ; 00de0: ds_store_2addr_b32 v1, v148, v149 offset0:32 offset1:33
    dd 0xd8382322, 0x00979601    ; 00de8: ds_store_2addr_b32 v1, v150, v151 offset0:34 offset1:35
    dd 0xd8382524, 0x00999801    ; 00df0: ds_store_2addr_b32 v1, v152, v153 offset0:36 offset1:37
    dd 0xd8382726, 0x009b9a01    ; 00df8: ds_store_2addr_b32 v1, v154, v155 offset0:38 offset1:39
    dd 0xbe80007e    ; 00e00: s_mov_b32 s0, exec_lo
    dd 0x7d9800ff, 0x00000120    ; 00e04: v_cmpx_gt_u32_e32 0x120, v0
    dd 0xbfa5000e    ; 00e0c: s_cbranch_execz 14
    dd 0xbf88ff83    ; 00e10: s_wait_alu depctr_vm_vsrc(0)
    dd 0xca220080, 0x02000084    ; 00e14: v_dual_mov_b32 v2, 0 :: v_dual_lshlrev_b32 v1, 4, v0
    dd 0x7c9800a0    ; 00e1c: v_cmp_gt_u32_e32 vcc_lo, 32, v0
    dd 0xbf870002    ; 00e20: s_delay_alu instid0(VALU_DEP_2)
    dd 0xca100102, 0x03040102    ; 00e24: v_dual_mov_b32 v3, v2 :: v_dual_mov_b32 v4, v2
    dd 0x7e0a0302    ; 00e2c: v_mov_b32_e32 v5, v2
    dd 0xbf880f9f    ; 00e30: s_wait_alu depctr_va_vdst(0)
    dd 0xdb7c6200, 0x00000201    ; 00e34: ds_store_b128 v1, v[2:5] offset:25088
    dd 0x8b7e6a7e    ; 00e3c: s_and_b32 exec_lo, exec_lo, vcc_lo
    dd 0xdb7c7200, 0x00000201    ; 00e40: ds_store_b128 v1, v[2:5] offset:29184
    dd 0x8c7e007e    ; 00e48: s_or_b32 exec_lo, exec_lo, s0
    dd 0xbfc60000    ; 00e4c: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 00e50: s_barrier_signal -1
    dd 0x8b007e27    ; 00e54: s_and_b32 s0, s39, exec_lo
    dd 0xbf94ffff    ; 00e58: s_barrier_wait 0xffff
    dd 0xbfa1107b    ; 00e5c: s_cbranch_scc0 4219
    dd 0xbf88ff83    ; 00e60: s_wait_alu depctr_vm_vsrc(0)
    dd 0x32020084    ; 00e64: v_lshrrev_b32_e32 v1, 4, v0
    dd 0x161e6483    ; 00e68: v_mul_u32_u24_e32 v15, 3, v50
    dd 0xbf42f244    ; 00e6c: s_cmp_eq_f32 s68, 1.0
    dd 0xbf870091    ; 00e70: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x30041e82    ; 00e74: v_lshlrev_b32_e32 v2, 2, v15
    dd 0xd60b000b, 0x0409ff01, 0x000000c4    ; 00e78: v_mad_u32_u24 v11, v1, 0xc4, v2
    dd 0xbf870001    ; 00e84: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4a0816ff, 0x00000c40    ; 00e88: v_add_nc_u32_e32 v4, 0xc40, v11
    dd 0x4a0c16ff, 0x00001880    ; 00e90: v_add_nc_u32_e32 v6, 0x1880, v11
    dd 0x4a1816ff, 0x000024c0    ; 00e98: v_add_nc_u32_e32 v12, 0x24c0, v11
    dd 0xbf883f9f    ; 00ea0: s_wait_alu depctr_va_vdst(3)
    dd 0xd8d80008, 0x0e00000b    ; 00ea4: ds_load_b32 v14, v11 offset:8
    dd 0xd8d80c48, 0x1800000b    ; 00eac: ds_load_b32 v24, v11 offset:3144
    dd 0xd8d81888, 0x1900000b    ; 00eb4: ds_load_b32 v25, v11 offset:6280
    dd 0xd8d824c8, 0x1a00000b    ; 00ebc: ds_load_b32 v26, v11 offset:9416
    dd 0xd8d83108, 0x1b00000b    ; 00ec4: ds_load_b32 v27, v11 offset:12552
    dd 0xd8d83d48, 0x1c00000b    ; 00ecc: ds_load_b32 v28, v11 offset:15688
    dd 0xd8d84988, 0x1d00000b    ; 00ed4: ds_load_b32 v29, v11 offset:18824
    dd 0xd8dc0100, 0x0200000b    ; 00edc: ds_load_2addr_b32 v[2:3], v11 offset1:1
    dd 0xd8d855c8, 0x1e00000b    ; 00ee4: ds_load_b32 v30, v11 offset:21960
    dd 0xbf882f9f    ; 00eec: s_wait_alu depctr_va_vdst(2)
    dd 0xd8dc0100, 0x04000004    ; 00ef0: ds_load_2addr_b32 v[4:5], v4 offset1:1
    dd 0xbf881f9f    ; 00ef8: s_wait_alu depctr_va_vdst(1)
    dd 0xd8dc0100, 0x06000006    ; 00efc: ds_load_2addr_b32 v[6:7], v6 offset1:1
    dd 0xbf880f9f    ; 00f04: s_wait_alu depctr_va_vdst(0)
    dd 0xd8dc0100, 0x0c00000c    ; 00f08: ds_load_2addr_b32 v[12:13], v12 offset1:1
    dd 0x4a2016ff, 0x00003100    ; 00f10: v_add_nc_u32_e32 v16, 0x3100, v11
    dd 0x4a2416ff, 0x00003d40    ; 00f18: v_add_nc_u32_e32 v18, 0x3d40, v11
    dd 0x4a2816ff, 0x00004980    ; 00f20: v_add_nc_u32_e32 v20, 0x4980, v11
    dd 0xbf88ff8f    ; 00f28: s_wait_alu depctr_vm_vsrc(3)
    dd 0x4a1616ff, 0x000055c0    ; 00f2c: v_add_nc_u32_e32 v11, 0x55c0, v11
    dd 0xbf883f9f    ; 00f34: s_wait_alu depctr_va_vdst(3)
    dd 0xd8dc0100, 0x10000010    ; 00f38: ds_load_2addr_b32 v[16:17], v16 offset1:1
    dd 0xbf882f9f    ; 00f40: s_wait_alu depctr_va_vdst(2)
    dd 0xd8dc0100, 0x12000012    ; 00f44: ds_load_2addr_b32 v[18:19], v18 offset1:1
    dd 0xbf881f9f    ; 00f4c: s_wait_alu depctr_va_vdst(1)
    dd 0xd8dc0100, 0x14000014    ; 00f50: ds_load_2addr_b32 v[20:21], v20 offset1:1
    dd 0xbf880f9f    ; 00f58: s_wait_alu depctr_va_vdst(0)
    dd 0xd8dc0100, 0x1600000b    ; 00f5c: ds_load_2addr_b32 v[22:23], v11 offset1:1
    dd 0xbfc6000f    ; 00f64: s_wait_dscnt 0xf
    dd 0xbf88ff83    ; 00f68: s_wait_alu depctr_vm_vsrc(0)
    dd 0x06161c80    ; 00f6c: v_add_f32_e32 v11, 0, v14
    dd 0xbfc6000e    ; 00f70: s_wait_dscnt 0xe
    dd 0xbf870131    ; 00f74: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0x0616310b    ; 00f78: v_add_f32_e32 v11, v11, v24
    dd 0xbfc60008    ; 00f7c: s_wait_dscnt 0x8
    dd 0xcc294002, 0x0a010102    ; 00f80: v_pk_add_f32 v[2:3], v[2:3], 0 op_sel_hi:[1,0]
    dd 0x0616330b    ; 00f88: v_add_f32_e32 v11, v11, v25
    dd 0xbfc60006    ; 00f8c: s_wait_dscnt 0x6
    dd 0xbf870112    ; 00f90: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc294002, 0x1a020902    ; 00f94: v_pk_add_f32 v[2:3], v[2:3], v[4:5]
    dd 0x0608350b    ; 00f9c: v_add_f32_e32 v4, v11, v26
    dd 0xbfc60005    ; 00fa0: s_wait_dscnt 0x5
    dd 0xbf870112    ; 00fa4: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc294002, 0x1a020d02    ; 00fa8: v_pk_add_f32 v[2:3], v[2:3], v[6:7]
    dd 0x06083704    ; 00fb0: v_add_f32_e32 v4, v4, v27
    dd 0xbfc60004    ; 00fb4: s_wait_dscnt 0x4
    dd 0xbf870112    ; 00fb8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc294002, 0x1a021902    ; 00fbc: v_pk_add_f32 v[2:3], v[2:3], v[12:13]
    dd 0x06083904    ; 00fc4: v_add_f32_e32 v4, v4, v28
    dd 0xbfc60003    ; 00fc8: s_wait_dscnt 0x3
    dd 0xbf870112    ; 00fcc: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc294002, 0x1a022102    ; 00fd0: v_pk_add_f32 v[2:3], v[2:3], v[16:17]
    dd 0x06083b04    ; 00fd8: v_add_f32_e32 v4, v4, v29
    dd 0xbfc60002    ; 00fdc: s_wait_dscnt 0x2
    dd 0xbf870112    ; 00fe0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc294002, 0x1a022502    ; 00fe4: v_pk_add_f32 v[2:3], v[2:3], v[18:19]
    dd 0x060a3d04    ; 00fec: v_add_f32_e32 v5, v4, v30
    dd 0xbfc60001    ; 00ff0: s_wait_dscnt 0x1
    dd 0xbf8700a2    ; 00ff4: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xcc294002, 0x1a022902    ; 00ff8: v_pk_add_f32 v[2:3], v[2:3], v[20:21]
    dd 0xbfc60000    ; 01000: s_wait_dscnt 0x0
    dd 0xcc294002, 0x1a022d02    ; 01004: v_pk_add_f32 v[2:3], v[2:3], v[22:23]
    dd 0xbfa11dc1    ; 0100c: s_cbranch_scc0 7617
    dd 0xbf870001    ; 01010: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd5080104, 0x0201ff02, 0xbfb8aa3b    ; 01014: v_mul_f32_e64 v4, |v2|, 0xbfb8aa3b
    dd 0xd41b016a, 0x0201ff02, 0x42ce8ed0    ; 01020: v_cmp_ngt_f32_e64 vcc_lo, |v2|, 0x42ce8ed0
    dd 0xd41e0100, 0x0201ff02, 0xc2b17218    ; 0102c: v_cmp_nlt_f32_e64 s0, |v2|, 0xc2b17218
    dd 0x2c160480    ; 01038: v_max_num_f32_e32 v11, 0, v2
    dd 0xd4110001, 0x020204ff, 0x41a00000    ; 0103c: v_cmp_lt_f32_e64 s1, 0x41a00000, v2
    dd 0xd508010c, 0x0201ff05, 0xbfb8aa3b    ; 01048: v_mul_f32_e64 v12, |v5|, 0xbfb8aa3b
    dd 0xd41b0102, 0x0201ff05, 0x42ce8ed0    ; 01054: v_cmp_ngt_f32_e64 s2, |v5|, 0x42ce8ed0
    dd 0xd41e0103, 0x0201ff05, 0xc2b17218    ; 01060: v_cmp_nlt_f32_e64 s3, |v5|, 0xc2b17218
    dd 0xd508010d, 0x0201ff03, 0xbfb8aa3b    ; 0106c: v_mul_f32_e64 v13, |v3|, 0xbfb8aa3b
    dd 0xd41b0105, 0x0201ff03, 0x42ce8ed0    ; 01078: v_cmp_ngt_f32_e64 s5, |v3|, 0x42ce8ed0
    dd 0xd41e0106, 0x0201ff03, 0xc2b17218    ; 01084: v_cmp_nlt_f32_e64 s6, |v3|, 0xc2b17218
    dd 0xd4110007, 0x020206ff, 0x41a00000    ; 01090: v_cmp_lt_f32_e64 s7, 0x41a00000, v3
    dd 0xca940a80, 0x07060680    ; 0109c: v_dual_max_num_f32 v7, 0, v5 :: v_dual_max_num_f32 v6, 0, v3
    dd 0xd4110008, 0x02020aff, 0x41a00000    ; 010a4: v_cmp_lt_f32_e64 s8, 0x41a00000, v5
    dd 0xd4440004, 0x02020248    ; 010b0: v_cmp_gt_i32_e64 s4, s72, v1
    dd 0xd4430009, 0x02020248    ; 010b8: v_cmp_le_i32_e64 s9, s72, v1
    dd 0x7e1c4704    ; 010c0: v_rndne_f32_e32 v14, v4
    dd 0xd6130110, 0x8411ff02, 0xbfb8aa3b    ; 010c4: v_fma_f32 v16, |v2|, 0xbfb8aa3b, -v4
    dd 0x7e22470c    ; 010d0: v_rndne_f32_e32 v17, v12
    dd 0xd6130112, 0x8431ff05, 0xbfb8aa3b    ; 010d4: v_fma_f32 v18, |v5|, 0xbfb8aa3b, -v12
    dd 0x7e26470d    ; 010e0: v_rndne_f32_e32 v19, v13
    dd 0xd6130114, 0x8435ff03, 0xbfb8aa3b    ; 010e4: v_fma_f32 v20, |v3|, 0xbfb8aa3b, -v13
    dd 0x08081d04    ; 010f0: v_sub_f32_e32 v4, v4, v14
    dd 0xd6130110, 0x0441ff02, 0xb2a5705f    ; 010f4: v_fma_f32 v16, |v2|, 0xb2a5705f, v16
    dd 0x7e1c110e    ; 01100: v_cvt_i32_f32_e32 v14, v14
    dd 0x0818230c    ; 01104: v_sub_f32_e32 v12, v12, v17
    dd 0xd6130112, 0x0449ff05, 0xb2a5705f    ; 01108: v_fma_f32 v18, |v5|, 0xb2a5705f, v18
    dd 0x7e221111    ; 01114: v_cvt_i32_f32_e32 v17, v17
    dd 0x081a270d    ; 01118: v_sub_f32_e32 v13, v13, v19
    dd 0xd6130114, 0x0451ff03, 0xb2a5705f    ; 0111c: v_fma_f32 v20, |v3|, 0xb2a5705f, v20
    dd 0x7e261113    ; 01128: v_cvt_i32_f32_e32 v19, v19
    dd 0x06202104    ; 0112c: v_add_f32_e32 v16, v4, v16
    dd 0x0618250c    ; 01130: v_add_f32_e32 v12, v12, v18
    dd 0xbe8a00ff, 0xbeaaaaab    ; 01134: s_mov_b32 s10, 0xbeaaaaab
    dd 0x061a290d    ; 0113c: v_add_f32_e32 v13, v13, v20
    dd 0xbf870113    ; 01140: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x7e204b10    ; 01144: v_exp_f32_e32 v16, v16
    dd 0x7e184b0c    ; 01148: v_exp_f32_e32 v12, v12
    dd 0xbf870391    ; 0114c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(TRANS32_DEP_3)
    dd 0x7e1a4b0d    ; 01150: v_exp_f32_e32 v13, v13
    dd 0xd71c000e, 0x02021d10    ; 01154: v_ldexp_f32 v14, v16, v14
    dd 0xbf870296    ; 0115c: s_delay_alu instid0(TRANS32_DEP_2) | instskip(NEXT) | instid1(TRANS32_DEP_1)
    dd 0xd71c000c, 0x0202230c    ; 01160: v_ldexp_f32 v12, v12, v17
    dd 0xd71c000d, 0x0202270d    ; 01168: v_ldexp_f32 v13, v13, v19
    dd 0xbf870112    ; 01170: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcf249080, 0x6a0e0080, 0x0c020c0e    ; 01174: v_dual_cndmask_b32 v14, 0, v14, vcc_lo :: v_dual_cndmask_b32 v12, 0, v12, s2
    dd 0xd5010010, 0x00161a80    ; 01180: v_cndmask_b32_e64 v16, 0, v13, s5
    dd 0xbf870192    ; 01188: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd501000e, 0x00021cff, 0x7f800000    ; 0118c: v_cndmask_b32_e64 v14, 0x7f800000, v14, s0
    dd 0xd501000d, 0x000e18ff, 0x7f800000    ; 01198: v_cndmask_b32_e64 v13, 0x7f800000, v12, s3
    dd 0xbf870193    ; 011a4: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd501000c, 0x001a20ff, 0x7f800000    ; 011a8: v_cndmask_b32_e64 v12, 0x7f800000, v16, s6
    dd 0xc9061cf2, 0x14141cff, 0xbeaaaaab    ; 011b4: v_dual_add_f32 v20, 1.0, v14 :: v_dual_mul_f32 v21, 0xbeaaaaab, v14
    dd 0x7c281cff, 0x3c23d70a    ; 011c0: v_cmp_gt_f32_e32 vcc_lo, 0x3c23d70a, v14
    dd 0xbf870214    ; 011c8: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd4140000, 0x02021aff, 0x3c23d70a    ; 011cc: v_cmp_gt_f32_e64 s0, 0x3c23d70a, v13
    dd 0xcc294010, 0x0a01e50c    ; 011d8: v_pk_add_f32 v[16:17], v[12:13], 1.0 op_sel_hi:[1,0]
    dd 0xcc284012, 0x0a00150c    ; 011e0: v_pk_mul_f32 v[18:19], v[12:13], s[10:11] op_sel_hi:[1,0]
    dd 0xd4140002, 0x020218ff, 0x3c23d70a    ; 011e8: v_cmp_gt_f32_e64 s2, 0x3c23d70a, v12
    dd 0xd4140003, 0x020228ff, 0x00800000    ; 011f4: v_cmp_gt_f32_e64 s3, 0x800000, v20
    dd 0x062a2af0    ; 01200: v_add_f32_e32 v21, 0.5, v21
    dd 0xd4140005, 0x020220ff, 0x00800000    ; 01204: v_cmp_gt_f32_e64 s5, 0x800000, v16
    dd 0xd4140006, 0x020222ff, 0x00800000    ; 01210: v_cmp_gt_f32_e64 s6, 0x800000, v17
    dd 0xcc294012, 0x0a01e112    ; 0121c: v_pk_add_f32 v[18:19], v[18:19], 0.5 op_sel_hi:[1,0]
    dd 0xd5010016, 0x000d4080    ; 01224: v_cndmask_b32_e64 v22, 0, 32, s3
    dd 0xd5010017, 0x000dfe80, 0x41b17218    ; 0122c: v_cndmask_b32_e64 v23, 0, 0x41b17218, s3
    dd 0x102a2b0e    ; 01238: v_mul_f32_e32 v21, v14, v21
    dd 0xd5010018, 0x00154080    ; 0123c: v_cndmask_b32_e64 v24, 0, 32, s5
    dd 0xd5010019, 0x0015fe80, 0x41b17218    ; 01244: v_cndmask_b32_e64 v25, 0, 0x41b17218, s5
    dd 0xd501001a, 0x00194080    ; 01250: v_cndmask_b32_e64 v26, 0, 32, s6
    dd 0xd501001b, 0x0019fe80, 0x41b17218    ; 01258: v_cndmask_b32_e64 v27, 0, 0x41b17218, s6
    dd 0xcc284212, 0x5a02250c    ; 01264: v_pk_mul_f32 v[18:19], v[12:13], v[18:19] neg_lo:[0,1] neg_hi:[0,1]
    dd 0xd71c0014, 0x02022d14    ; 0126c: v_ldexp_f32 v20, v20, v22
    dd 0x082a2af2    ; 01274: v_sub_f32_e32 v21, 1.0, v21
    dd 0xd71c0016, 0x02023110    ; 01278: v_ldexp_f32 v22, v16, v24
    dd 0xd71c0018, 0x02023511    ; 01280: v_ldexp_f32 v24, v17, v26
    dd 0xcc294010, 0x0a01e512    ; 01288: v_pk_add_f32 v[16:17], v[18:19], 1.0 op_sel_hi:[1,0]
    dd 0x7e244f14    ; 01290: v_log_f32_e32 v18, v20
    dd 0x101c2b0e    ; 01294: v_mul_f32_e32 v14, v14, v21
    dd 0x7e264f16    ; 01298: v_log_f32_e32 v19, v22
    dd 0x7e284f18    ; 0129c: v_log_f32_e32 v20, v24
    dd 0xcc28400c, 0x1a02210c    ; 012a0: v_pk_mul_f32 v[12:13], v[12:13], v[16:17]
    dd 0xbf870327    ; 012a8: s_delay_alu instid0(TRANS32_DEP_3) | instskip(SKIP_1) | instid1(TRANS32_DEP_2)
    dd 0x102024ff, 0x3f317217    ; 012ac: v_mul_f32_e32 v16, 0x3f317217, v18
    dd 0xd4110103, 0x0201ff12, 0x7f800000    ; 012b4: v_cmp_lt_f32_e64 s3, |v18|, 0x7f800000
    dd 0x102226ff, 0x3f317217    ; 012c0: v_mul_f32_e32 v17, 0x3f317217, v19
    dd 0xd4110105, 0x0201ff13, 0x7f800000    ; 012c8: v_cmp_lt_f32_e64 s5, |v19|, 0x7f800000
    dd 0xbf870245    ; 012d4: s_delay_alu instid0(TRANS32_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_4)
    dd 0x102a28ff, 0x3f317217    ; 012d8: v_mul_f32_e32 v21, 0x3f317217, v20
    dd 0xd4110106, 0x0201ff14, 0x7f800000    ; 012e0: v_cmp_lt_f32_e64 s6, |v20|, 0x7f800000
    dd 0xd6130016, 0x8441ff12, 0x3f317217    ; 012ec: v_fma_f32 v22, v18, 0x3f317217, -v16
    dd 0xd6130018, 0x8445ff13, 0x3f317217    ; 012f8: v_fma_f32 v24, v19, 0x3f317217, -v17
    dd 0xd613001a, 0x8455ff14, 0x3f317217    ; 01304: v_fma_f32 v26, v20, 0x3f317217, -v21
    dd 0xbe8a00ff, 0x3377d1cf    ; 01310: s_mov_b32 s10, 0x3377d1cf
    dd 0xbf870482    ; 01318: s_delay_alu instid0(VALU_DEP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf00000a, 0x0012000a, 0x18001316    ; 0131c: v_dual_fmac_f32 v22, s10, v18 :: v_dual_fmac_f32 v24, s10, v19
    dd 0xbf870112    ; 01328: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x563428ff, 0x3377d1cf    ; 0132c: v_fmac_f32_e32 v26, 0x3377d1cf, v20
    dd 0xc9082d10, 0x10103111    ; 01334: v_dual_add_f32 v16, v16, v22 :: v_dual_add_f32 v17, v17, v24
    dd 0xbf870111    ; 0133c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcf109115, 0x001a0112, 0x10031015    ; 01340: v_dual_add_f32 v21, v21, v26 :: v_dual_cndmask_b32 v16, v18, v16, s3
    dd 0xd5010011, 0x00162313    ; 0134c: v_cndmask_b32_e64 v17, v19, v17, s5
    dd 0xbf870112    ; 01354: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010012, 0x001a2b14    ; 01358: v_cndmask_b32_e64 v18, v20, v21, s6
    dd 0xc94a2f10, 0x10103311    ; 01360: v_dual_sub_f32 v16, v16, v23 :: v_dual_sub_f32 v17, v17, v25
    dd 0xbf870091    ; 01368: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf149112, 0x001b0110, 0x0e6a0e12    ; 0136c: v_dual_sub_f32 v18, v18, v27 :: v_dual_cndmask_b32 v14, v16, v14, vcc_lo
    dd 0xcf249111, 0x020c0112, 0x0d000d0c    ; 01378: v_dual_cndmask_b32 v12, v17, v12, s2 :: v_dual_cndmask_b32 v13, v18, v13, s0
    dd 0xbf870112    ; 01384: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x06161d0b    ; 01388: v_add_f32_e32 v11, v11, v14
    dd 0xcc294006, 0x1a021906    ; 0138c: v_pk_add_f32 v[6:7], v[6:7], v[12:13]
    dd 0xbf870111    ; 01394: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcf24910b, 0x01020106, 0x03070302    ; 01398: v_dual_cndmask_b32 v2, v11, v2, s1 :: v_dual_cndmask_b32 v3, v6, v3, s7
    dd 0xd5010005, 0x00220b07    ; 013a4: v_cndmask_b32_e64 v5, v7, v5, s8
    dd 0xbf870222    ; 013ac: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0xd4140000, 0x020204ff, 0x0f800000    ; 013b0: v_cmp_gt_f32_e64 s0, 0xf800000, v2
    dd 0x100c04ff, 0x4f800000    ; 013bc: v_mul_f32_e32 v6, 0x4f800000, v2
    dd 0xd4140001, 0x020206ff, 0x0f800000    ; 013c4: v_cmp_gt_f32_e64 s1, 0xf800000, v3
    dd 0xbf8704a4    ; 013d0: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xd4140002, 0x02020aff, 0x0f800000    ; 013d4: v_cmp_gt_f32_e64 s2, 0xf800000, v5
    dd 0xbe8300ff, 0x4f800000    ; 013e0: s_mov_b32 s3, 0x4f800000
    dd 0xcf0c3003, 0x00050003, 0x0b000307    ; 013e8: v_dual_mul_f32 v7, s3, v5 :: v_dual_mul_f32 v11, s3, v3
    dd 0xbf870111    ; 013f4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcf249102, 0x00060105, 0x05020702    ; 013f8: v_dual_cndmask_b32 v2, v2, v6, s0 :: v_dual_cndmask_b32 v5, v5, v7, s2
    dd 0xd5010006, 0x00061703    ; 01404: v_cndmask_b32_e64 v6, v3, v11, s1
    dd 0xbf8701a2    ; 0140c: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0x7e066702    ; 01410: v_sqrt_f32_e32 v3, v2
    dd 0xd47e006a, 0x0201ff02, 0x00000260    ; 01414: v_cmp_class_f32_e64 vcc_lo, v2, 0x260
    dd 0x7e0e6705    ; 01420: v_sqrt_f32_e32 v7, v5
    dd 0xd47e0003, 0x0201ff05, 0x00000260    ; 01424: v_cmp_class_f32_e64 s3, v5, 0x260
    dd 0x7e166706    ; 01430: v_sqrt_f32_e32 v11, v6
    dd 0xd47e0005, 0x0201ff06, 0x00000260    ; 01434: v_cmp_class_f32_e64 s5, v6, 0x260
    dd 0xbf870317    ; 01440: s_delay_alu instid0(TRANS32_DEP_3) | instskip(NEXT) | instid1(TRANS32_DEP_2)
    dd 0xcf4100c1, 0x00030081, 0x0d00030c    ; 01444: v_dual_add_nc_u32 v12, -1, v3 :: v_dual_add_nc_u32 v13, 1, v3
    dd 0xcf4100c1, 0x00070081, 0x1000070e    ; 01450: v_dual_add_nc_u32 v14, -1, v7 :: v_dual_add_nc_u32 v16, 1, v7
    dd 0xbf870195    ; 0145c: s_delay_alu instid0(TRANS32_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf4100c1, 0x000b0081, 0x12000b11    ; 01460: v_dual_add_nc_u32 v17, -1, v11 :: v_dual_add_nc_u32 v18, 1, v11
    dd 0xcf4d310c, 0x0203130d, 0x14020313    ; 0146c: v_dual_fma_f32 v19, -v12, v3, v2 :: v_dual_fma_f32 v20, -v13, v3, v2
    dd 0xbf870193    ; 01478: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf4d310e, 0x05071310, 0x16050715    ; 0147c: v_dual_fma_f32 v21, -v14, v7, v5 :: v_dual_fma_f32 v22, -v16, v7, v5
    dd 0xcf4d3111, 0x060b1312, 0x18060b17    ; 01488: v_dual_fma_f32 v23, -v17, v11, v6 :: v_dual_fma_f32 v24, -v18, v11, v6
    dd 0xbf870213    ; 01494: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd4160006, 0x02022680    ; 01498: v_cmp_ge_f32_e64 s6, 0, v19
    dd 0xd4110007, 0x02022880    ; 014a0: v_cmp_lt_f32_e64 s7, 0, v20
    dd 0xbf870004    ; 014a8: s_delay_alu instid0(VALU_DEP_4)
    dd 0xd4160008, 0x02022a80    ; 014ac: v_cmp_ge_f32_e64 s8, 0, v21
    dd 0xd411000a, 0x02022c80    ; 014b4: v_cmp_lt_f32_e64 s10, 0, v22
    dd 0xd416000b, 0x02022e80    ; 014bc: v_cmp_ge_f32_e64 s11, 0, v23
    dd 0xd411000c, 0x02023080    ; 014c4: v_cmp_lt_f32_e64 s12, 0, v24
    dd 0xd5010003, 0x001a1903    ; 014cc: v_cndmask_b32_e64 v3, v3, v12, s6
    dd 0xd5010007, 0x00221d07    ; 014d4: v_cndmask_b32_e64 v7, v7, v14, s8
    dd 0xbf870194    ; 014dc: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd501000b, 0x002e230b    ; 014e0: v_cndmask_b32_e64 v11, v11, v17, s11
    dd 0xd5010003, 0x001e1b03    ; 014e8: v_cndmask_b32_e64 v3, v3, v13, s7
    dd 0xbf870003    ; 014f0: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd5010007, 0x002a2107    ; 014f4: v_cndmask_b32_e64 v7, v7, v16, s10
    dd 0xbe8600ff, 0x37800000    ; 014fc: s_mov_b32 s6, 0x37800000
    dd 0xbf870482    ; 01504: s_delay_alu instid0(VALU_DEP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf24310b, 0x0c120006, 0x0c00030b    ; 01508: v_dual_cndmask_b32 v11, v11, v18, s12 :: v_dual_mul_f32 v12, s6, v3
    dd 0xbf870002    ; 01514: s_delay_alu instid0(VALU_DEP_2)
    dd 0x101a0eff, 0x37800000    ; 01518: v_mul_f32_e32 v13, 0x37800000, v7
    dd 0xbe8600ff, 0x37800000    ; 01520: s_mov_b32 s6, 0x37800000
    dd 0xbf870482    ; 01528: s_delay_alu instid0(VALU_DEP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf0c9006, 0x000b0103, 0x03000c0e    ; 0152c: v_dual_mul_f32 v14, s6, v11 :: v_dual_cndmask_b32 v3, v3, v12, s0
    dd 0xbf870112    ; 01538: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010007, 0x000a1b07    ; 0153c: v_cndmask_b32_e64 v7, v7, v13, s2
    dd 0xd501000b, 0x00061d0b    ; 01544: v_cndmask_b32_e64 v11, v11, v14, s1
    dd 0xbf870112    ; 0154c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010007, 0x000e0b07    ; 01550: v_cndmask_b32_e64 v7, v7, v5, s3
    dd 0xd5010006, 0x00160d0b    ; 01558: v_cndmask_b32_e64 v6, v11, v6, s5
    dd 0xbe802009    ; 01560: s_and_saveexec_b32 s0, s9
    dd 0xbf870009    ; 01564: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8d00007e    ; 01568: s_xor_b32 s0, exec_lo, s0
    dd 0x4a081e24    ; 0156c: v_add_nc_u32_e32 v4, s36, v15
    dd 0xbe802200    ; 01570: s_or_saveexec_b32 s0, s0
    dd 0x02180503    ; 01574: v_cndmask_b32_e32 v12, v3, v2, vcc_lo
    dd 0x8d7e007e    ; 01578: s_xor_b32 exec_lo, exec_lo, s0
    dd 0xbfa50013    ; 0157c: s_cbranch_execz 19
    dd 0xca100106, 0x0d0e0107    ; 01580: v_dual_mov_b32 v13, v6 :: v_dual_mov_b32 v14, v7
    dd 0xcf410022, 0x00010024, 0x04000f02    ; 01588: v_dual_add_nc_u32 v2, s34, v1 :: v_dual_add_nc_u32 v4, s36, v15
    dd 0x7e060280    ; 01594: v_mov_b32_e32 v3, 0
    dd 0xbf870092    ; 01598: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6350002, 0x0411ff02, 0x00000180    ; 0159c: v_mad_u32 v2, v2, 0x180, v4
    dd 0xd6520002, 0x00c90502    ; 015a8: v_lshl_add_u64 v[2:3], v[2:3], 2, s[50:51]
    dd 0xbf880f9f    ; 015b0: s_wait_alu depctr_va_vdst(0)
    dd 0xbf880f9f    ; 015b4: s_wait_alu depctr_va_vdst(0)
    dd 0xee07007c, 0x06080000, 0x00000002    ; 015b8: global_store_b96 v[2:3], v[12:14], off scope:SCOPE_DEV
    dd 0xbfc50000    ; 015c4: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 015c8: s_wait_alu depctr_vm_vsrc(0)
    dd 0x8c7e007e    ; 015cc: s_or_b32 exec_lo, exec_lo, s0
    dd 0xbfc00000    ; 015d0: s_wait_loadcnt 0x0
    dd 0x06041908    ; 015d4: v_add_f32_e32 v2, v8, v12
    dd 0x36060081    ; 015d8: v_and_b32_e32 v3, 1, v0
    dd 0x360a0082    ; 015dc: v_and_b32_e32 v5, 2, v0
    dd 0x36160084    ; 015e0: v_and_b32_e32 v11, 4, v0
    dd 0x36200088    ; 015e4: v_and_b32_e32 v16, 8, v0
    dd 0x7e1c02fa, 0xff016102    ; 015e8: v_mov_b32_dpp v14, v2 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0x7e1a02fa, 0xff016202    ; 015f0: v_mov_b32_dpp v13, v2 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0x7e1002fa, 0xff016302    ; 015f8: v_mov_b32_dpp v8, v2 row_xmask:3 row_mask:0xf bank_mask:0xf
    dd 0xd44a0001, 0x02020680    ; 01600: v_cmp_eq_u32_e64 s1, 0, v3
    dd 0x7c8204c1    ; 01608: v_cmp_lt_i32_e32 vcc_lo, -1, v2
    dd 0xd41d0000, 0x02020480    ; 0160c: v_cmp_neq_f32_e64 s0, 0, v2
    dd 0xd44a0002, 0x02020a80    ; 01614: v_cmp_eq_u32_e64 s2, 0, v5
    dd 0xd44a0003, 0x02021680    ; 0161c: v_cmp_eq_u32_e64 s3, 0, v11
    dd 0xd44a0005, 0x02022080    ; 01624: v_cmp_eq_u32_e64 s5, 0, v16
    dd 0xd5010003, 0x01a98281    ; 0162c: v_cndmask_b32_e64 v3, 1, -1, vcc_lo
    dd 0xca100109, 0x1010010a    ; 01634: v_dual_mov_b32 v16, v9 :: v_dual_mov_b32 v17, v10
    dd 0xbf870112    ; 0163c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x4a060503    ; 01640: v_add_nc_u32_e32 v3, v3, v2
    dd 0xcc29400a, 0x1a020d10    ; 01644: v_pk_add_f32 v[10:11], v[16:17], v[6:7]
    dd 0xbf870112    ; 0164c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010003, 0x000206ff, 0x80000001    ; 01650: v_cndmask_b32_e64 v3, 0x80000001, v3, s0
    dd 0x7e2602fa, 0xff01610a    ; 0165c: v_mov_b32_dpp v19, v10 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf870003    ; 01664: s_delay_alu instid0(VALU_DEP_3)
    dd 0x7e2802fa, 0xff01610b    ; 01668: v_mov_b32_dpp v20, v11 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0x7e2202fa, 0xff01620a    ; 01670: v_mov_b32_dpp v17, v10 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0x7e2402fa, 0xff01620b    ; 01678: v_mov_b32_dpp v18, v11 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0x7e1202fa, 0xff01630a    ; 01680: v_mov_b32_dpp v9, v10 row_xmask:3 row_mask:0xf bank_mask:0xf
    dd 0x7e2002fa, 0xff01630b    ; 01688: v_mov_b32_dpp v16, v11 row_xmask:3 row_mask:0xf bank_mask:0xf
    dd 0x7c28050a    ; 01690: v_cmp_gt_f32_e32 vcc_lo, v10, v2
    dd 0xd4140000, 0x0202050b    ; 01694: v_cmp_gt_f32_e64 s0, v11, v2
    dd 0xcf249103, 0x01020103, 0x15020205    ; 0169c: v_dual_cndmask_b32 v5, v3, v2, s1 :: v_dual_cndmask_b32 v21, v3, v2, s2
    dd 0xd5010021, 0x000e0503    ; 016a8: v_cndmask_b32_e64 v33, v3, v2, s3
    dd 0xd5010016, 0x01a90280    ; 016b0: v_cndmask_b32_e64 v22, 0, 1, vcc_lo
    dd 0xbf870004    ; 016b8: s_delay_alu instid0(VALU_DEP_4)
    dd 0xd5010017, 0x00010280    ; 016bc: v_cndmask_b32_e64 v23, 0, 1, s0
    dd 0xd5010003, 0x00160503    ; 016c4: v_cndmask_b32_e64 v3, v3, v2, s5
    dd 0x7c221d05    ; 016cc: v_cmp_lt_f32_e32 vcc_lo, v5, v14
    dd 0xd4110000, 0x02022705    ; 016d0: v_cmp_lt_f32_e64 s0, v5, v19
    dd 0xd4110006, 0x02022905    ; 016d8: v_cmp_lt_f32_e64 s6, v5, v20
    dd 0xd4110007, 0x02021b15    ; 016e0: v_cmp_lt_f32_e64 s7, v21, v13
    dd 0xd4110008, 0x02022315    ; 016e8: v_cmp_lt_f32_e64 s8, v21, v17
    dd 0xd4110009, 0x02022515    ; 016f0: v_cmp_lt_f32_e64 s9, v21, v18
    dd 0xd411000a, 0x02021115    ; 016f8: v_cmp_lt_f32_e64 s10, v21, v8
    dd 0xd411000b, 0x02021315    ; 01700: v_cmp_lt_f32_e64 s11, v21, v9
    dd 0xd411000c, 0x02022115    ; 01708: v_cmp_lt_f32_e64 s12, v21, v16
    dd 0xd5207c05, 0x01aa2d17    ; 01710: v_add_co_ci_u32_e64 v5, null, v23, v22, vcc_lo
    dd 0xd5010015, 0x00010280    ; 01718: v_cndmask_b32_e64 v21, 0, 1, s0
    dd 0xd5010016, 0x001d0280    ; 01720: v_cndmask_b32_e64 v22, 0, 1, s7
    dd 0xd5010017, 0x00250280    ; 01728: v_cndmask_b32_e64 v23, 0, 1, s9
    dd 0xd5010018, 0x002d0280    ; 01730: v_cndmask_b32_e64 v24, 0, 1, s11
    dd 0xbf870094    ; 01738: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c05, 0x001a2b05    ; 0173c: v_add_co_ci_u32_e64 v5, null, v5, v21, s6
    dd 0xd5207c05, 0x00222d05    ; 01744: v_add_co_ci_u32_e64 v5, null, v5, v22, s8
    dd 0xbf870091    ; 0174c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c05, 0x002a2f05    ; 01750: v_add_co_ci_u32_e64 v5, null, v5, v23, s10
    dd 0xd5207c05, 0x00323105    ; 01758: v_add_co_ci_u32_e64 v5, null, v5, v24, s12
    dd 0x7e2a02fa, 0xff016402    ; 01760: v_mov_b32_dpp v21, v2 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0x7e2c02fa, 0xff01640a    ; 01768: v_mov_b32_dpp v22, v10 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0x7e2e02fa, 0xff01640b    ; 01770: v_mov_b32_dpp v23, v11 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0x7e3002fa, 0xff016502    ; 01778: v_mov_b32_dpp v24, v2 row_xmask:5 row_mask:0xf bank_mask:0xf
    dd 0x7e3202fa, 0xff01650a    ; 01780: v_mov_b32_dpp v25, v10 row_xmask:5 row_mask:0xf bank_mask:0xf
    dd 0x7e3402fa, 0xff01650b    ; 01788: v_mov_b32_dpp v26, v11 row_xmask:5 row_mask:0xf bank_mask:0xf
    dd 0x7e3602fa, 0xff016602    ; 01790: v_mov_b32_dpp v27, v2 row_xmask:6 row_mask:0xf bank_mask:0xf
    dd 0x7e3802fa, 0xff01660a    ; 01798: v_mov_b32_dpp v28, v10 row_xmask:6 row_mask:0xf bank_mask:0xf
    dd 0x7e3a02fa, 0xff01660b    ; 017a0: v_mov_b32_dpp v29, v11 row_xmask:6 row_mask:0xf bank_mask:0xf
    dd 0x7e3c02fa, 0xff016702    ; 017a8: v_mov_b32_dpp v30, v2 row_xmask:7 row_mask:0xf bank_mask:0xf
    dd 0x7e3e02fa, 0xff01670a    ; 017b0: v_mov_b32_dpp v31, v10 row_xmask:7 row_mask:0xf bank_mask:0xf
    dd 0x7e4002fa, 0xff01670b    ; 017b8: v_mov_b32_dpp v32, v11 row_xmask:7 row_mask:0xf bank_mask:0xf
    dd 0x7c222b21    ; 017c0: v_cmp_lt_f32_e32 vcc_lo, v33, v21
    dd 0xd4110000, 0x02022d21    ; 017c4: v_cmp_lt_f32_e64 s0, v33, v22
    dd 0xd4110006, 0x02022f21    ; 017cc: v_cmp_lt_f32_e64 s6, v33, v23
    dd 0xd4110007, 0x02023121    ; 017d4: v_cmp_lt_f32_e64 s7, v33, v24
    dd 0xd4110008, 0x02023321    ; 017dc: v_cmp_lt_f32_e64 s8, v33, v25
    dd 0xd4110009, 0x02023521    ; 017e4: v_cmp_lt_f32_e64 s9, v33, v26
    dd 0xd411000a, 0x02023721    ; 017ec: v_cmp_lt_f32_e64 s10, v33, v27
    dd 0xd411000b, 0x02023921    ; 017f4: v_cmp_lt_f32_e64 s11, v33, v28
    dd 0xd411000c, 0x02023b21    ; 017fc: v_cmp_lt_f32_e64 s12, v33, v29
    dd 0xd411000d, 0x02023d21    ; 01804: v_cmp_lt_f32_e64 s13, v33, v30
    dd 0xd411000e, 0x02023f21    ; 0180c: v_cmp_lt_f32_e64 s14, v33, v31
    dd 0xd411000f, 0x02024121    ; 01814: v_cmp_lt_f32_e64 s15, v33, v32
    dd 0xd5010021, 0x01a90280    ; 0181c: v_cndmask_b32_e64 v33, 0, 1, vcc_lo
    dd 0xd5010022, 0x00190280    ; 01824: v_cndmask_b32_e64 v34, 0, 1, s6
    dd 0xd5010023, 0x00210280    ; 0182c: v_cndmask_b32_e64 v35, 0, 1, s8
    dd 0xd5010024, 0x00290280    ; 01834: v_cndmask_b32_e64 v36, 0, 1, s10
    dd 0xd5010025, 0x00310280    ; 0183c: v_cndmask_b32_e64 v37, 0, 1, s12
    dd 0xd5010026, 0x00390280    ; 01844: v_cndmask_b32_e64 v38, 0, 1, s14
    dd 0xd5207c05, 0x00024305    ; 0184c: v_add_co_ci_u32_e64 v5, null, v5, v33, s0
    dd 0xbf870091    ; 01854: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c05, 0x001e4505    ; 01858: v_add_co_ci_u32_e64 v5, null, v5, v34, s7
    dd 0xd5207c05, 0x00264705    ; 01860: v_add_co_ci_u32_e64 v5, null, v5, v35, s9
    dd 0xbf870091    ; 01868: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c05, 0x002e4905    ; 0186c: v_add_co_ci_u32_e64 v5, null, v5, v36, s11
    dd 0xd5207c05, 0x00364b05    ; 01874: v_add_co_ci_u32_e64 v5, null, v5, v37, s13
    dd 0xbf870001    ; 0187c: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd5207c05, 0x003e4d05    ; 01880: v_add_co_ci_u32_e64 v5, null, v5, v38, s15
    dd 0x7e4402fa, 0xff016802    ; 01888: v_mov_b32_dpp v34, v2 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0x7e4602fa, 0xff01680a    ; 01890: v_mov_b32_dpp v35, v10 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0x7e4802fa, 0xff01680b    ; 01898: v_mov_b32_dpp v36, v11 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0x7e4a02fa, 0xff016902    ; 018a0: v_mov_b32_dpp v37, v2 row_xmask:9 row_mask:0xf bank_mask:0xf
    dd 0x7e4c02fa, 0xff01690a    ; 018a8: v_mov_b32_dpp v38, v10 row_xmask:9 row_mask:0xf bank_mask:0xf
    dd 0x7e4e02fa, 0xff01690b    ; 018b0: v_mov_b32_dpp v39, v11 row_xmask:9 row_mask:0xf bank_mask:0xf
    dd 0x7e5002fa, 0xff016a02    ; 018b8: v_mov_b32_dpp v40, v2 row_xmask:10 row_mask:0xf bank_mask:0xf
    dd 0x7e5202fa, 0xff016a0a    ; 018c0: v_mov_b32_dpp v41, v10 row_xmask:10 row_mask:0xf bank_mask:0xf
    dd 0x7e5402fa, 0xff016a0b    ; 018c8: v_mov_b32_dpp v42, v11 row_xmask:10 row_mask:0xf bank_mask:0xf
    dd 0x7e5602fa, 0xff016b02    ; 018d0: v_mov_b32_dpp v43, v2 row_xmask:11 row_mask:0xf bank_mask:0xf
    dd 0x7e5802fa, 0xff016b0a    ; 018d8: v_mov_b32_dpp v44, v10 row_xmask:11 row_mask:0xf bank_mask:0xf
    dd 0x7e5a02fa, 0xff016b0b    ; 018e0: v_mov_b32_dpp v45, v11 row_xmask:11 row_mask:0xf bank_mask:0xf
    dd 0x7c224503    ; 018e8: v_cmp_lt_f32_e32 vcc_lo, v3, v34
    dd 0xd4110000, 0x02024703    ; 018ec: v_cmp_lt_f32_e64 s0, v3, v35
    dd 0xd4110006, 0x02024903    ; 018f4: v_cmp_lt_f32_e64 s6, v3, v36
    dd 0xd4110007, 0x02024b03    ; 018fc: v_cmp_lt_f32_e64 s7, v3, v37
    dd 0xd4110008, 0x02024d03    ; 01904: v_cmp_lt_f32_e64 s8, v3, v38
    dd 0xd4110009, 0x02024f03    ; 0190c: v_cmp_lt_f32_e64 s9, v3, v39
    dd 0xd411000a, 0x02025103    ; 01914: v_cmp_lt_f32_e64 s10, v3, v40
    dd 0xd411000b, 0x02025303    ; 0191c: v_cmp_lt_f32_e64 s11, v3, v41
    dd 0xd411000c, 0x02025503    ; 01924: v_cmp_lt_f32_e64 s12, v3, v42
    dd 0xd411000d, 0x02025703    ; 0192c: v_cmp_lt_f32_e64 s13, v3, v43
    dd 0xd411000e, 0x02025903    ; 01934: v_cmp_lt_f32_e64 s14, v3, v44
    dd 0xd411000f, 0x02025b03    ; 0193c: v_cmp_lt_f32_e64 s15, v3, v45
    dd 0xd5010021, 0x01a90280    ; 01944: v_cndmask_b32_e64 v33, 0, 1, vcc_lo
    dd 0xd501002e, 0x00190280    ; 0194c: v_cndmask_b32_e64 v46, 0, 1, s6
    dd 0xd501002f, 0x00210280    ; 01954: v_cndmask_b32_e64 v47, 0, 1, s8
    dd 0xd5010030, 0x00290280    ; 0195c: v_cndmask_b32_e64 v48, 0, 1, s10
    dd 0xd5010031, 0x00310280    ; 01964: v_cndmask_b32_e64 v49, 0, 1, s12
    dd 0xd5010033, 0x00390280    ; 0196c: v_cndmask_b32_e64 v51, 0, 1, s14
    dd 0xd5207c05, 0x00024305    ; 01974: v_add_co_ci_u32_e64 v5, null, v5, v33, s0
    dd 0xbf870091    ; 0197c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c05, 0x001e5d05    ; 01980: v_add_co_ci_u32_e64 v5, null, v5, v46, s7
    dd 0xd5207c05, 0x00265f05    ; 01988: v_add_co_ci_u32_e64 v5, null, v5, v47, s9
    dd 0xbf870091    ; 01990: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c05, 0x002e6105    ; 01994: v_add_co_ci_u32_e64 v5, null, v5, v48, s11
    dd 0xd5207c05, 0x00366305    ; 0199c: v_add_co_ci_u32_e64 v5, null, v5, v49, s13
    dd 0xbf870001    ; 019a4: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd5207c05, 0x003e6705    ; 019a8: v_add_co_ci_u32_e64 v5, null, v5, v51, s15
    dd 0x7e5c02fa, 0xff016c02    ; 019b0: v_mov_b32_dpp v46, v2 row_xmask:12 row_mask:0xf bank_mask:0xf
    dd 0x7e5e02fa, 0xff016c0a    ; 019b8: v_mov_b32_dpp v47, v10 row_xmask:12 row_mask:0xf bank_mask:0xf
    dd 0x7e6002fa, 0xff016c0b    ; 019c0: v_mov_b32_dpp v48, v11 row_xmask:12 row_mask:0xf bank_mask:0xf
    dd 0x7e6202fa, 0xff016d02    ; 019c8: v_mov_b32_dpp v49, v2 row_xmask:13 row_mask:0xf bank_mask:0xf
    dd 0x7e6602fa, 0xff016d0a    ; 019d0: v_mov_b32_dpp v51, v10 row_xmask:13 row_mask:0xf bank_mask:0xf
    dd 0x7e6802fa, 0xff016d0b    ; 019d8: v_mov_b32_dpp v52, v11 row_xmask:13 row_mask:0xf bank_mask:0xf
    dd 0x7e6a02fa, 0xff016e02    ; 019e0: v_mov_b32_dpp v53, v2 row_xmask:14 row_mask:0xf bank_mask:0xf
    dd 0x7e6c02fa, 0xff016e0a    ; 019e8: v_mov_b32_dpp v54, v10 row_xmask:14 row_mask:0xf bank_mask:0xf
    dd 0x7e6e02fa, 0xff016e0b    ; 019f0: v_mov_b32_dpp v55, v11 row_xmask:14 row_mask:0xf bank_mask:0xf
    dd 0x7e7002fa, 0xff016f02    ; 019f8: v_mov_b32_dpp v56, v2 row_xmask:15 row_mask:0xf bank_mask:0xf
    dd 0x7e7202fa, 0xff016f0a    ; 01a00: v_mov_b32_dpp v57, v10 row_xmask:15 row_mask:0xf bank_mask:0xf
    dd 0x7e7402fa, 0xff016f0b    ; 01a08: v_mov_b32_dpp v58, v11 row_xmask:15 row_mask:0xf bank_mask:0xf
    dd 0x7c225d03    ; 01a10: v_cmp_lt_f32_e32 vcc_lo, v3, v46
    dd 0xd4110000, 0x02025f03    ; 01a14: v_cmp_lt_f32_e64 s0, v3, v47
    dd 0xd4110006, 0x02026103    ; 01a1c: v_cmp_lt_f32_e64 s6, v3, v48
    dd 0xd4110007, 0x02026303    ; 01a24: v_cmp_lt_f32_e64 s7, v3, v49
    dd 0xd4110008, 0x02026703    ; 01a2c: v_cmp_lt_f32_e64 s8, v3, v51
    dd 0xd4110009, 0x02026903    ; 01a34: v_cmp_lt_f32_e64 s9, v3, v52
    dd 0xd411000a, 0x02026b03    ; 01a3c: v_cmp_lt_f32_e64 s10, v3, v53
    dd 0xd411000b, 0x02026d03    ; 01a44: v_cmp_lt_f32_e64 s11, v3, v54
    dd 0xd411000c, 0x02026f03    ; 01a4c: v_cmp_lt_f32_e64 s12, v3, v55
    dd 0xd411000d, 0x02027103    ; 01a54: v_cmp_lt_f32_e64 s13, v3, v56
    dd 0xd411000e, 0x02027303    ; 01a5c: v_cmp_lt_f32_e64 s14, v3, v57
    dd 0xd411000f, 0x02027503    ; 01a64: v_cmp_lt_f32_e64 s15, v3, v58
    dd 0xd5010003, 0x01a90280    ; 01a6c: v_cndmask_b32_e64 v3, 0, 1, vcc_lo
    dd 0xd5010021, 0x00190280    ; 01a74: v_cndmask_b32_e64 v33, 0, 1, s6
    dd 0xd501003b, 0x00210280    ; 01a7c: v_cndmask_b32_e64 v59, 0, 1, s8
    dd 0xd501003c, 0x00290280    ; 01a84: v_cndmask_b32_e64 v60, 0, 1, s10
    dd 0xd501003d, 0x00310280    ; 01a8c: v_cndmask_b32_e64 v61, 0, 1, s12
    dd 0xd501003e, 0x00390280    ; 01a94: v_cndmask_b32_e64 v62, 0, 1, s14
    dd 0xd5207c03, 0x00020705    ; 01a9c: v_add_co_ci_u32_e64 v3, null, v5, v3, s0
    dd 0xbf870091    ; 01aa4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c03, 0x001e4303    ; 01aa8: v_add_co_ci_u32_e64 v3, null, v3, v33, s7
    dd 0xd5207c03, 0x00267703    ; 01ab0: v_add_co_ci_u32_e64 v3, null, v3, v59, s9
    dd 0xbf870091    ; 01ab8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c03, 0x002e7903    ; 01abc: v_add_co_ci_u32_e64 v3, null, v3, v60, s11
    dd 0xd5207c03, 0x00367b03    ; 01ac4: v_add_co_ci_u32_e64 v3, null, v3, v61, s13
    dd 0xbf870131    ; 01acc: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0xd5207c03, 0x003e7d03    ; 01ad0: v_add_co_ci_u32_e64 v3, null, v3, v62, s15
    dd 0x164202ff, 0x00000060    ; 01ad8: v_mul_u32_u24_e32 v33, 0x60, v1
    dd 0xbe80007e    ; 01ae0: s_mov_b32 s0, exec_lo
    dd 0x7d980686    ; 01ae4: v_cmpx_gt_u32_e32 6, v3
    dd 0xbf870002    ; 01ae8: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd646003b, 0x04850903    ; 01aec: v_lshl_add_u32 v59, v3, 4, v33
    dd 0xcf208080, 0x0000010c, 0x03000005    ; 01af4: v_dual_mov_b32 v5, 0 :: v_dual_mov_b32 v3, v12
    dd 0xbf880f9f    ; 01b00: s_wait_alu depctr_va_vdst(0)
    dd 0xdb7c7400, 0x0000023b    ; 01b04: ds_store_b128 v59, v[2:5] offset:29696
    dd 0x8c7e007e    ; 01b0c: s_or_b32 exec_lo, exec_lo, s0
    dd 0x7c8214c1    ; 01b10: v_cmp_lt_i32_e32 vcc_lo, -1, v10
    dd 0xd41d0000, 0x02021480    ; 01b14: v_cmp_neq_f32_e64 s0, 0, v10
    dd 0xd4160006, 0x02021502    ; 01b1c: v_cmp_ge_f32_e64 s6, v2, v10
    dd 0xd4140007, 0x0202150b    ; 01b24: v_cmp_gt_f32_e64 s7, v11, v10
    dd 0xbf88ff83    ; 01b2c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd5010003, 0x01a98281    ; 01b30: v_cndmask_b32_e64 v3, 1, -1, vcc_lo
    dd 0xbf870193    ; 01b38: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd5010005, 0x00190280    ; 01b3c: v_cndmask_b32_e64 v5, 0, 1, s6
    dd 0xd501000c, 0x001d0280    ; 01b44: v_cndmask_b32_e64 v12, 0, 1, s7
    dd 0xbf870093    ; 01b4c: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a061503    ; 01b50: v_add_nc_u32_e32 v3, v3, v10
    dd 0xd5010003, 0x000206ff, 0x80000001    ; 01b54: v_cndmask_b32_e64 v3, 0x80000001, v3, s0
    dd 0xbf870121    ; 01b60: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xcf249103, 0x010a0103, 0x3c020a3b    ; 01b64: v_dual_cndmask_b32 v59, v3, v10, s1 :: v_dual_cndmask_b32 v60, v3, v10, s2
    dd 0xcf249103, 0x030a0103, 0x03050a3d    ; 01b70: v_dual_cndmask_b32 v61, v3, v10, s3 :: v_dual_cndmask_b32 v3, v3, v10, s5
    dd 0x7c221d3b    ; 01b7c: v_cmp_lt_f32_e32 vcc_lo, v59, v14
    dd 0xd4110000, 0x0202273b    ; 01b80: v_cmp_lt_f32_e64 s0, v59, v19
    dd 0xd4110006, 0x0202293b    ; 01b88: v_cmp_lt_f32_e64 s6, v59, v20
    dd 0xd4110007, 0x02021b3c    ; 01b90: v_cmp_lt_f32_e64 s7, v60, v13
    dd 0xd4110008, 0x0202233c    ; 01b98: v_cmp_lt_f32_e64 s8, v60, v17
    dd 0xd4110009, 0x0202253c    ; 01ba0: v_cmp_lt_f32_e64 s9, v60, v18
    dd 0xd411000a, 0x0202113c    ; 01ba8: v_cmp_lt_f32_e64 s10, v60, v8
    dd 0xd411000b, 0x0202133c    ; 01bb0: v_cmp_lt_f32_e64 s11, v60, v9
    dd 0xd411000c, 0x0202213c    ; 01bb8: v_cmp_lt_f32_e64 s12, v60, v16
    dd 0xd411000d, 0x02022b3d    ; 01bc0: v_cmp_lt_f32_e64 s13, v61, v21
    dd 0xd411000e, 0x02022d3d    ; 01bc8: v_cmp_lt_f32_e64 s14, v61, v22
    dd 0xd411000f, 0x02022f3d    ; 01bd0: v_cmp_lt_f32_e64 s15, v61, v23
    dd 0xd4110010, 0x0202313d    ; 01bd8: v_cmp_lt_f32_e64 s16, v61, v24
    dd 0xd4110011, 0x0202333d    ; 01be0: v_cmp_lt_f32_e64 s17, v61, v25
    dd 0xd4110012, 0x0202353d    ; 01be8: v_cmp_lt_f32_e64 s18, v61, v26
    dd 0xd4110013, 0x0202373d    ; 01bf0: v_cmp_lt_f32_e64 s19, v61, v27
    dd 0xd4110014, 0x0202393d    ; 01bf8: v_cmp_lt_f32_e64 s20, v61, v28
    dd 0xd4110015, 0x02023b3d    ; 01c00: v_cmp_lt_f32_e64 s21, v61, v29
    dd 0xd4110016, 0x02023d3d    ; 01c08: v_cmp_lt_f32_e64 s22, v61, v30
    dd 0xd4110017, 0x02023f3d    ; 01c10: v_cmp_lt_f32_e64 s23, v61, v31
    dd 0xd4110018, 0x0202413d    ; 01c18: v_cmp_lt_f32_e64 s24, v61, v32
    dd 0xd4110019, 0x02024503    ; 01c20: v_cmp_lt_f32_e64 s25, v3, v34
    dd 0xd411001a, 0x02024703    ; 01c28: v_cmp_lt_f32_e64 s26, v3, v35
    dd 0xd411001b, 0x02024903    ; 01c30: v_cmp_lt_f32_e64 s27, v3, v36
    dd 0xd411001c, 0x02024b03    ; 01c38: v_cmp_lt_f32_e64 s28, v3, v37
    dd 0xd411001d, 0x02024d03    ; 01c40: v_cmp_lt_f32_e64 s29, v3, v38
    dd 0xd411001e, 0x02024f03    ; 01c48: v_cmp_lt_f32_e64 s30, v3, v39
    dd 0xd411001f, 0x02025103    ; 01c50: v_cmp_lt_f32_e64 s31, v3, v40
    dd 0xd4110021, 0x02025303    ; 01c58: v_cmp_lt_f32_e64 s33, v3, v41
    dd 0xd4110022, 0x02025503    ; 01c60: v_cmp_lt_f32_e64 s34, v3, v42
    dd 0xd4110023, 0x02025703    ; 01c68: v_cmp_lt_f32_e64 s35, v3, v43
    dd 0xd4110024, 0x02025903    ; 01c70: v_cmp_lt_f32_e64 s36, v3, v44
    dd 0xd4110025, 0x02025b03    ; 01c78: v_cmp_lt_f32_e64 s37, v3, v45
    dd 0xd4110026, 0x02025d03    ; 01c80: v_cmp_lt_f32_e64 s38, v3, v46
    dd 0xd4110027, 0x02025f03    ; 01c88: v_cmp_lt_f32_e64 s39, v3, v47
    dd 0xd4110028, 0x02026103    ; 01c90: v_cmp_lt_f32_e64 s40, v3, v48
    dd 0xd4110029, 0x02026303    ; 01c98: v_cmp_lt_f32_e64 s41, v3, v49
    dd 0xd411002a, 0x02026703    ; 01ca0: v_cmp_lt_f32_e64 s42, v3, v51
    dd 0xd411002b, 0x02026903    ; 01ca8: v_cmp_lt_f32_e64 s43, v3, v52
    dd 0xd411002c, 0x02026b03    ; 01cb0: v_cmp_lt_f32_e64 s44, v3, v53
    dd 0xd411002d, 0x02026d03    ; 01cb8: v_cmp_lt_f32_e64 s45, v3, v54
    dd 0xd411002e, 0x02026f03    ; 01cc0: v_cmp_lt_f32_e64 s46, v3, v55
    dd 0xd411002f, 0x02027103    ; 01cc8: v_cmp_lt_f32_e64 s47, v3, v56
    dd 0xd4110030, 0x02027303    ; 01cd0: v_cmp_lt_f32_e64 s48, v3, v57
    dd 0xd4110031, 0x02027503    ; 01cd8: v_cmp_lt_f32_e64 s49, v3, v58
    dd 0xd5207c03, 0x01aa0b0c    ; 01ce0: v_add_co_ci_u32_e64 v3, null, v12, v5, vcc_lo
    dd 0xd5010005, 0x00010280    ; 01ce8: v_cndmask_b32_e64 v5, 0, 1, s0
    dd 0xd501000c, 0x001d0280    ; 01cf0: v_cndmask_b32_e64 v12, 0, 1, s7
    dd 0xd501003b, 0x00250280    ; 01cf8: v_cndmask_b32_e64 v59, 0, 1, s9
    dd 0xd501003c, 0x002d0280    ; 01d00: v_cndmask_b32_e64 v60, 0, 1, s11
    dd 0xd501003d, 0x00350280    ; 01d08: v_cndmask_b32_e64 v61, 0, 1, s13
    dd 0xd501003e, 0x003d0280    ; 01d10: v_cndmask_b32_e64 v62, 0, 1, s15
    dd 0xd501003f, 0x00450280    ; 01d18: v_cndmask_b32_e64 v63, 0, 1, s17
    dd 0xd5010040, 0x004d0280    ; 01d20: v_cndmask_b32_e64 v64, 0, 1, s19
    dd 0xd5010041, 0x00550280    ; 01d28: v_cndmask_b32_e64 v65, 0, 1, s21
    dd 0xd5010042, 0x005d0280    ; 01d30: v_cndmask_b32_e64 v66, 0, 1, s23
    dd 0xd5010043, 0x00650280    ; 01d38: v_cndmask_b32_e64 v67, 0, 1, s25
    dd 0xd5010044, 0x006d0280    ; 01d40: v_cndmask_b32_e64 v68, 0, 1, s27
    dd 0xd5010045, 0x00750280    ; 01d48: v_cndmask_b32_e64 v69, 0, 1, s29
    dd 0xd5010046, 0x007d0280    ; 01d50: v_cndmask_b32_e64 v70, 0, 1, s31
    dd 0xd5010047, 0x00890280    ; 01d58: v_cndmask_b32_e64 v71, 0, 1, s34
    dd 0xd5010048, 0x00910280    ; 01d60: v_cndmask_b32_e64 v72, 0, 1, s36
    dd 0xd5010049, 0x00990280    ; 01d68: v_cndmask_b32_e64 v73, 0, 1, s38
    dd 0xd501004a, 0x00a10280    ; 01d70: v_cndmask_b32_e64 v74, 0, 1, s40
    dd 0xd501004b, 0x00a90280    ; 01d78: v_cndmask_b32_e64 v75, 0, 1, s42
    dd 0xd501004c, 0x00b10280    ; 01d80: v_cndmask_b32_e64 v76, 0, 1, s44
    dd 0xd501004d, 0x00b90280    ; 01d88: v_cndmask_b32_e64 v77, 0, 1, s46
    dd 0xd501004e, 0x00c10280    ; 01d90: v_cndmask_b32_e64 v78, 0, 1, s48
    dd 0xd5207c03, 0x001a0b03    ; 01d98: v_add_co_ci_u32_e64 v3, null, v3, v5, s6
    dd 0xbf870091    ; 01da0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c03, 0x00221903    ; 01da4: v_add_co_ci_u32_e64 v3, null, v3, v12, s8
    dd 0xd5207c03, 0x002a7703    ; 01dac: v_add_co_ci_u32_e64 v3, null, v3, v59, s10
    dd 0xbf870091    ; 01db4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c03, 0x00327903    ; 01db8: v_add_co_ci_u32_e64 v3, null, v3, v60, s12
    dd 0xd5207c03, 0x003a7b03    ; 01dc0: v_add_co_ci_u32_e64 v3, null, v3, v61, s14
    dd 0xbf870091    ; 01dc8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c03, 0x00427d03    ; 01dcc: v_add_co_ci_u32_e64 v3, null, v3, v62, s16
    dd 0xd5207c03, 0x004a7f03    ; 01dd4: v_add_co_ci_u32_e64 v3, null, v3, v63, s18
    dd 0xbf870091    ; 01ddc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c03, 0x00528103    ; 01de0: v_add_co_ci_u32_e64 v3, null, v3, v64, s20
    dd 0xd5207c03, 0x005a8303    ; 01de8: v_add_co_ci_u32_e64 v3, null, v3, v65, s22
    dd 0xbf870091    ; 01df0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c03, 0x00628503    ; 01df4: v_add_co_ci_u32_e64 v3, null, v3, v66, s24
    dd 0xd5207c03, 0x006a8703    ; 01dfc: v_add_co_ci_u32_e64 v3, null, v3, v67, s26
    dd 0xbf870091    ; 01e04: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c03, 0x00728903    ; 01e08: v_add_co_ci_u32_e64 v3, null, v3, v68, s28
    dd 0xd5207c03, 0x007a8b03    ; 01e10: v_add_co_ci_u32_e64 v3, null, v3, v69, s30
    dd 0xbf870091    ; 01e18: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c03, 0x00868d03    ; 01e1c: v_add_co_ci_u32_e64 v3, null, v3, v70, s33
    dd 0xd5207c03, 0x008e8f03    ; 01e24: v_add_co_ci_u32_e64 v3, null, v3, v71, s35
    dd 0xbf870091    ; 01e2c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c03, 0x00969103    ; 01e30: v_add_co_ci_u32_e64 v3, null, v3, v72, s37
    dd 0xd5207c03, 0x009e9303    ; 01e38: v_add_co_ci_u32_e64 v3, null, v3, v73, s39
    dd 0xbf870091    ; 01e40: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c03, 0x00a69503    ; 01e44: v_add_co_ci_u32_e64 v3, null, v3, v74, s41
    dd 0xd5207c03, 0x00ae9703    ; 01e4c: v_add_co_ci_u32_e64 v3, null, v3, v75, s43
    dd 0xbf870091    ; 01e54: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c03, 0x00b69903    ; 01e58: v_add_co_ci_u32_e64 v3, null, v3, v76, s45
    dd 0xd5207c03, 0x00be9b03    ; 01e60: v_add_co_ci_u32_e64 v3, null, v3, v77, s47
    dd 0xbf870001    ; 01e68: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd5207c03, 0x00c69d03    ; 01e6c: v_add_co_ci_u32_e64 v3, null, v3, v78, s49
    dd 0xbe80007e    ; 01e74: s_mov_b32 s0, exec_lo
    dd 0x7d980686    ; 01e78: v_cmpx_gt_u32_e32 6, v3
    dd 0xbfa50009    ; 01e7c: s_cbranch_execz 9
    dd 0x4a7c0881    ; 01e80: v_add_nc_u32_e32 v62, 1, v4
    dd 0xd6460003, 0x04850903    ; 01e84: v_lshl_add_u32 v3, v3, 4, v33
    dd 0xca10010a, 0x3c3e0080    ; 01e8c: v_dual_mov_b32 v60, v10 :: v_dual_mov_b32 v63, 0
    dd 0x7e7a0306    ; 01e94: v_mov_b32_e32 v61, v6
    dd 0xbf880f9f    ; 01e98: s_wait_alu depctr_va_vdst(0)
    dd 0xdb7c7400, 0x00003c03    ; 01e9c: ds_store_b128 v3, v[60:63] offset:29696
    dd 0x8c7e007e    ; 01ea4: s_or_b32 exec_lo, exec_lo, s0
    dd 0x7c8216c1    ; 01ea8: v_cmp_lt_i32_e32 vcc_lo, -1, v11
    dd 0xd41d0000, 0x02021680    ; 01eac: v_cmp_neq_f32_e64 s0, 0, v11
    dd 0xd4160006, 0x02021702    ; 01eb4: v_cmp_ge_f32_e64 s6, v2, v11
    dd 0xd4160007, 0x0202170a    ; 01ebc: v_cmp_ge_f32_e64 s7, v10, v11
    dd 0xd5010002, 0x01a98281    ; 01ec4: v_cndmask_b32_e64 v2, 1, -1, vcc_lo
    dd 0xbf88ff83    ; 01ecc: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870193    ; 01ed0: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd5010003, 0x00190280    ; 01ed4: v_cndmask_b32_e64 v3, 0, 1, s6
    dd 0xd5010005, 0x001d0280    ; 01edc: v_cndmask_b32_e64 v5, 0, 1, s7
    dd 0xbf870093    ; 01ee4: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a041702    ; 01ee8: v_add_nc_u32_e32 v2, v2, v11
    dd 0xd5010002, 0x000204ff, 0x80000001    ; 01eec: v_cndmask_b32_e64 v2, 0x80000001, v2, s0
    dd 0xbf870121    ; 01ef8: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xcf249102, 0x010b0102, 0x0a020b06    ; 01efc: v_dual_cndmask_b32 v6, v2, v11, s1 :: v_dual_cndmask_b32 v10, v2, v11, s2
    dd 0xcf249102, 0x030b0102, 0x02050b0c    ; 01f08: v_dual_cndmask_b32 v12, v2, v11, s3 :: v_dual_cndmask_b32 v2, v2, v11, s5
    dd 0x7c221d06    ; 01f14: v_cmp_lt_f32_e32 vcc_lo, v6, v14
    dd 0xd4110000, 0x02022706    ; 01f18: v_cmp_lt_f32_e64 s0, v6, v19
    dd 0xd4110006, 0x02022906    ; 01f20: v_cmp_lt_f32_e64 s6, v6, v20
    dd 0xd4110007, 0x02021b0a    ; 01f28: v_cmp_lt_f32_e64 s7, v10, v13
    dd 0xd4110008, 0x0202230a    ; 01f30: v_cmp_lt_f32_e64 s8, v10, v17
    dd 0xd4110009, 0x0202250a    ; 01f38: v_cmp_lt_f32_e64 s9, v10, v18
    dd 0xd411000a, 0x0202110a    ; 01f40: v_cmp_lt_f32_e64 s10, v10, v8
    dd 0xd411000b, 0x0202130a    ; 01f48: v_cmp_lt_f32_e64 s11, v10, v9
    dd 0xd411000c, 0x0202210a    ; 01f50: v_cmp_lt_f32_e64 s12, v10, v16
    dd 0xd411000d, 0x02022b0c    ; 01f58: v_cmp_lt_f32_e64 s13, v12, v21
    dd 0xd411000e, 0x02022d0c    ; 01f60: v_cmp_lt_f32_e64 s14, v12, v22
    dd 0xd411000f, 0x02022f0c    ; 01f68: v_cmp_lt_f32_e64 s15, v12, v23
    dd 0xd4110010, 0x0202310c    ; 01f70: v_cmp_lt_f32_e64 s16, v12, v24
    dd 0xd4110011, 0x0202330c    ; 01f78: v_cmp_lt_f32_e64 s17, v12, v25
    dd 0xd4110012, 0x0202350c    ; 01f80: v_cmp_lt_f32_e64 s18, v12, v26
    dd 0xd4110013, 0x0202370c    ; 01f88: v_cmp_lt_f32_e64 s19, v12, v27
    dd 0xd4110014, 0x0202390c    ; 01f90: v_cmp_lt_f32_e64 s20, v12, v28
    dd 0xd4110015, 0x02023b0c    ; 01f98: v_cmp_lt_f32_e64 s21, v12, v29
    dd 0xd4110016, 0x02023d0c    ; 01fa0: v_cmp_lt_f32_e64 s22, v12, v30
    dd 0xd4110017, 0x02023f0c    ; 01fa8: v_cmp_lt_f32_e64 s23, v12, v31
    dd 0xd4110018, 0x0202410c    ; 01fb0: v_cmp_lt_f32_e64 s24, v12, v32
    dd 0xd4110019, 0x02024502    ; 01fb8: v_cmp_lt_f32_e64 s25, v2, v34
    dd 0xd411001a, 0x02024702    ; 01fc0: v_cmp_lt_f32_e64 s26, v2, v35
    dd 0xd411001b, 0x02024902    ; 01fc8: v_cmp_lt_f32_e64 s27, v2, v36
    dd 0xd411001c, 0x02024b02    ; 01fd0: v_cmp_lt_f32_e64 s28, v2, v37
    dd 0xd411001d, 0x02024d02    ; 01fd8: v_cmp_lt_f32_e64 s29, v2, v38
    dd 0xd411001e, 0x02024f02    ; 01fe0: v_cmp_lt_f32_e64 s30, v2, v39
    dd 0xd411001f, 0x02025102    ; 01fe8: v_cmp_lt_f32_e64 s31, v2, v40
    dd 0xd4110021, 0x02025302    ; 01ff0: v_cmp_lt_f32_e64 s33, v2, v41
    dd 0xd4110022, 0x02025502    ; 01ff8: v_cmp_lt_f32_e64 s34, v2, v42
    dd 0xd4110023, 0x02025702    ; 02000: v_cmp_lt_f32_e64 s35, v2, v43
    dd 0xd4110024, 0x02025902    ; 02008: v_cmp_lt_f32_e64 s36, v2, v44
    dd 0xd4110025, 0x02025b02    ; 02010: v_cmp_lt_f32_e64 s37, v2, v45
    dd 0xd4110026, 0x02025d02    ; 02018: v_cmp_lt_f32_e64 s38, v2, v46
    dd 0xd4110027, 0x02025f02    ; 02020: v_cmp_lt_f32_e64 s39, v2, v47
    dd 0xd4110028, 0x02026102    ; 02028: v_cmp_lt_f32_e64 s40, v2, v48
    dd 0xd4110029, 0x02026302    ; 02030: v_cmp_lt_f32_e64 s41, v2, v49
    dd 0xd411002a, 0x02026702    ; 02038: v_cmp_lt_f32_e64 s42, v2, v51
    dd 0xd411002b, 0x02026902    ; 02040: v_cmp_lt_f32_e64 s43, v2, v52
    dd 0xd411002c, 0x02026b02    ; 02048: v_cmp_lt_f32_e64 s44, v2, v53
    dd 0xd411002d, 0x02026d02    ; 02050: v_cmp_lt_f32_e64 s45, v2, v54
    dd 0xd411002e, 0x02026f02    ; 02058: v_cmp_lt_f32_e64 s46, v2, v55
    dd 0xd411002f, 0x02027102    ; 02060: v_cmp_lt_f32_e64 s47, v2, v56
    dd 0xd4110030, 0x02027302    ; 02068: v_cmp_lt_f32_e64 s48, v2, v57
    dd 0xd4110031, 0x02027502    ; 02070: v_cmp_lt_f32_e64 s49, v2, v58
    dd 0xd5207c02, 0x01aa0b03    ; 02078: v_add_co_ci_u32_e64 v2, null, v3, v5, vcc_lo
    dd 0xd5010003, 0x00010280    ; 02080: v_cndmask_b32_e64 v3, 0, 1, s0
    dd 0xd5010005, 0x001d0280    ; 02088: v_cndmask_b32_e64 v5, 0, 1, s7
    dd 0xd5010006, 0x00250280    ; 02090: v_cndmask_b32_e64 v6, 0, 1, s9
    dd 0xd5010008, 0x002d0280    ; 02098: v_cndmask_b32_e64 v8, 0, 1, s11
    dd 0xd5010009, 0x00350280    ; 020a0: v_cndmask_b32_e64 v9, 0, 1, s13
    dd 0xd501000a, 0x003d0280    ; 020a8: v_cndmask_b32_e64 v10, 0, 1, s15
    dd 0xd501000c, 0x00450280    ; 020b0: v_cndmask_b32_e64 v12, 0, 1, s17
    dd 0xd501000d, 0x004d0280    ; 020b8: v_cndmask_b32_e64 v13, 0, 1, s19
    dd 0xd501000e, 0x00550280    ; 020c0: v_cndmask_b32_e64 v14, 0, 1, s21
    dd 0xd5010010, 0x005d0280    ; 020c8: v_cndmask_b32_e64 v16, 0, 1, s23
    dd 0xd5010011, 0x00650280    ; 020d0: v_cndmask_b32_e64 v17, 0, 1, s25
    dd 0xd5010012, 0x006d0280    ; 020d8: v_cndmask_b32_e64 v18, 0, 1, s27
    dd 0xd5010013, 0x00750280    ; 020e0: v_cndmask_b32_e64 v19, 0, 1, s29
    dd 0xd5010014, 0x007d0280    ; 020e8: v_cndmask_b32_e64 v20, 0, 1, s31
    dd 0xd5010015, 0x00890280    ; 020f0: v_cndmask_b32_e64 v21, 0, 1, s34
    dd 0xd5010016, 0x00910280    ; 020f8: v_cndmask_b32_e64 v22, 0, 1, s36
    dd 0xd5010017, 0x00990280    ; 02100: v_cndmask_b32_e64 v23, 0, 1, s38
    dd 0xd5010018, 0x00a10280    ; 02108: v_cndmask_b32_e64 v24, 0, 1, s40
    dd 0xd5010019, 0x00a90280    ; 02110: v_cndmask_b32_e64 v25, 0, 1, s42
    dd 0xd501001a, 0x00b10280    ; 02118: v_cndmask_b32_e64 v26, 0, 1, s44
    dd 0xd501001b, 0x00b90280    ; 02120: v_cndmask_b32_e64 v27, 0, 1, s46
    dd 0xd501001c, 0x00c10280    ; 02128: v_cndmask_b32_e64 v28, 0, 1, s48
    dd 0xd5207c02, 0x001a0702    ; 02130: v_add_co_ci_u32_e64 v2, null, v2, v3, s6
    dd 0xbf870091    ; 02138: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c02, 0x00220b02    ; 0213c: v_add_co_ci_u32_e64 v2, null, v2, v5, s8
    dd 0xd5207c02, 0x002a0d02    ; 02144: v_add_co_ci_u32_e64 v2, null, v2, v6, s10
    dd 0xbf870091    ; 0214c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c02, 0x00321102    ; 02150: v_add_co_ci_u32_e64 v2, null, v2, v8, s12
    dd 0xd5207c02, 0x003a1302    ; 02158: v_add_co_ci_u32_e64 v2, null, v2, v9, s14
    dd 0xbf870091    ; 02160: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c02, 0x00421502    ; 02164: v_add_co_ci_u32_e64 v2, null, v2, v10, s16
    dd 0xd5207c02, 0x004a1902    ; 0216c: v_add_co_ci_u32_e64 v2, null, v2, v12, s18
    dd 0xbf870091    ; 02174: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c02, 0x00521b02    ; 02178: v_add_co_ci_u32_e64 v2, null, v2, v13, s20
    dd 0xd5207c02, 0x005a1d02    ; 02180: v_add_co_ci_u32_e64 v2, null, v2, v14, s22
    dd 0xbf870091    ; 02188: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c02, 0x00622102    ; 0218c: v_add_co_ci_u32_e64 v2, null, v2, v16, s24
    dd 0xd5207c02, 0x006a2302    ; 02194: v_add_co_ci_u32_e64 v2, null, v2, v17, s26
    dd 0xbf870091    ; 0219c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c02, 0x00722502    ; 021a0: v_add_co_ci_u32_e64 v2, null, v2, v18, s28
    dd 0xd5207c02, 0x007a2702    ; 021a8: v_add_co_ci_u32_e64 v2, null, v2, v19, s30
    dd 0xbf870091    ; 021b0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c02, 0x00862902    ; 021b4: v_add_co_ci_u32_e64 v2, null, v2, v20, s33
    dd 0xd5207c02, 0x008e2b02    ; 021bc: v_add_co_ci_u32_e64 v2, null, v2, v21, s35
    dd 0xbf870091    ; 021c4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c02, 0x00962d02    ; 021c8: v_add_co_ci_u32_e64 v2, null, v2, v22, s37
    dd 0xd5207c02, 0x009e2f02    ; 021d0: v_add_co_ci_u32_e64 v2, null, v2, v23, s39
    dd 0xbf870091    ; 021d8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c02, 0x00a63102    ; 021dc: v_add_co_ci_u32_e64 v2, null, v2, v24, s41
    dd 0xd5207c02, 0x00ae3302    ; 021e4: v_add_co_ci_u32_e64 v2, null, v2, v25, s43
    dd 0xbf870091    ; 021ec: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c02, 0x00b63502    ; 021f0: v_add_co_ci_u32_e64 v2, null, v2, v26, s45
    dd 0xd5207c02, 0x00be3702    ; 021f8: v_add_co_ci_u32_e64 v2, null, v2, v27, s47
    dd 0xbf870001    ; 02200: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd5207c02, 0x00c63902    ; 02204: v_add_co_ci_u32_e64 v2, null, v2, v28, s49
    dd 0xbe80007e    ; 0220c: s_mov_b32 s0, exec_lo
    dd 0x7d980486    ; 02210: v_cmpx_gt_u32_e32 6, v2
    dd 0xbfa50008    ; 02214: s_cbranch_execz 8
    dd 0x4a100882    ; 02218: v_add_nc_u32_e32 v8, 2, v4
    dd 0xd6460002, 0x04850902    ; 0221c: v_lshl_add_u32 v2, v2, 4, v33
    dd 0xca100080, 0x0906010b    ; 02224: v_dual_mov_b32 v9, 0 :: v_dual_mov_b32 v6, v11
    dd 0xbf880f9f    ; 0222c: s_wait_alu depctr_va_vdst(0)
    dd 0xdb7c7400, 0x00000602    ; 02230: ds_store_b128 v2, v[6:9] offset:29696
    dd 0x8c7e007e    ; 02238: s_or_b32 exec_lo, exec_lo, s0
    dd 0xbfc60000    ; 0223c: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 02240: s_barrier_signal -1
    dd 0x960aff3c, 0x00000180    ; 02244: s_mul_i32 s10, s60, 0x180
    dd 0xd44c0006, 0x020200ff, 0x00000060    ; 0224c: v_cmp_gt_u32_e64 s6, 0x60, v0
    dd 0x9608ff42, 0x00000c00    ; 02258: s_mul_i32 s8, s66, 0xc00
    dd 0xbf94ffff    ; 02260: s_barrier_wait 0xffff
    dd 0xbe802006    ; 02264: s_and_saveexec_b32 s0, s6
    dd 0xbfa5001c    ; 02268: s_cbranch_execz 28
    dd 0xbe8b0080    ; 0226c: s_mov_b32 s11, 0
    dd 0xb8490060    ; 02270: s_mulk_i32 s73, 0x60
    dd 0xbe89000b    ; 02274: s_mov_b32 s9, s11
    dd 0x848c820a    ; 02278: s_lshl_b64 s[12:13], s[10:11], 2
    dd 0xbf88ff83    ; 0227c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x30040084    ; 02280: v_lshlrev_b32_e32 v2, 4, v0
    dd 0xa98c0c32    ; 02284: s_add_nc_u64 s[12:13], s[50:51], s[12:13]
    dd 0xd6470006, 0x020a0049    ; 02288: v_add_lshl_u32 v6, s73, v0, 2
    dd 0x848e8208    ; 02290: s_lshl_b64 s[14:15], s[8:9], 2
    dd 0xbf880f9f    ; 02294: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc7400, 0x02000002    ; 02298: ds_load_b128 v[2:5], v2 offset:29696
    dd 0xa98c0e0c    ; 022a0: s_add_nc_u64 s[12:13], s[12:13], s[14:15]
    dd 0x340e0c9f    ; 022a4: v_ashrrev_i32_e32 v7, 31, v6
    dd 0xbf870091    ; 022a8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6520006, 0x00310506    ; 022ac: v_lshl_add_u64 v[6:7], v[6:7], 2, s[12:13]
    dd 0x500c0cff, 0x00003000    ; 022b4: v_add_nc_u64_e32 v[6:7], 0x3000, v[6:7]
    dd 0xbfc60000    ; 022bc: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 022c0: s_wait_alu depctr_va_vdst(0)
    dd 0xbf880f9f    ; 022c4: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x01080000, 0x00000006    ; 022c8: global_store_b128 v[6:7], v[2:5], off scope:SCOPE_DEV
    dd 0xbfc50000    ; 022d4: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 022d8: s_wait_alu depctr_vm_vsrc(0)
    dd 0x8c7e007e    ; 022dc: s_or_b32 exec_lo, exec_lo, s0
    dd 0xbfc10000    ; 022e0: s_wait_storecnt 0x0
    dd 0xbe804ec1    ; 022e4: s_barrier_signal -1
    dd 0xd44a0000, 0x02020080    ; 022e8: v_cmp_eq_u32_e64 s0, 0, v0
    dd 0xbf94ffff    ; 022f0: s_barrier_wait 0xffff
    dd 0xbe872000    ; 022f4: s_and_saveexec_b32 s7, s0
    dd 0xbfa50013    ; 022f8: s_cbranch_execz 19
    dd 0xbf88ff83    ; 022fc: s_wait_alu depctr_vm_vsrc(0)
    dd 0xca1000ff, 0x02020042, 0x0004b400    ; 02300: v_dual_mov_b32 v2, 0x4b400 :: v_dual_mov_b32 v3, s66
    dd 0x8109c143    ; 0230c: s_add_co_i32 s9, s67, -1
    dd 0xbf870009    ; 02310: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x7e080209    ; 02314: v_mov_b32_e32 v4, s9
    dd 0xbf880f9f    ; 02318: s_wait_alu depctr_va_vdst(0)
    dd 0xee0fc034, 0x02190003, 0x00000403    ; 0231c: global_atomic_inc_u32 v3, v3, v4, s[52:53] offset:4 scale_offset th:TH_ATOMIC_RETURN scope:SCOPE_DEV
    dd 0xbfc00000    ; 02328: s_wait_loadcnt 0x0
    dd 0x7c940609    ; 0232c: v_cmp_eq_u32_e32 vcc_lo, s9, v3
    dd 0xbf88ff83    ; 02330: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd5010003, 0x01a90280    ; 02334: v_cndmask_b32_e64 v3, 0, 1, vcc_lo
    dd 0xbf880f9f    ; 0233c: s_wait_alu depctr_va_vdst(0)
    dd 0xd8340000, 0x00000302    ; 02340: ds_store_b32 v2, v3
    dd 0x8c7e077e    ; 02348: s_or_b32 exec_lo, exec_lo, s7
    dd 0xbfc60000    ; 0234c: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 02350: s_barrier_signal -1
    dd 0xbf88ff83    ; 02354: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e0402ff, 0x0004b400    ; 02358: v_mov_b32_e32 v2, 0x4b400
    dd 0xbf94ffff    ; 02360: s_barrier_wait 0xffff
    dd 0xbf880f9f    ; 02364: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d80000, 0x02000002    ; 02368: ds_load_b32 v2, v2
    dd 0xbfc60000    ; 02370: s_wait_dscnt 0x0
    dd 0x7c940480    ; 02374: v_cmp_eq_u32_e32 vcc_lo, 0, v2
    dd 0xbfa428f7    ; 02378: s_cbranch_vccnz 10487
    dd 0xee0ac07c, 0x00040000, 0x00000000    ; 0237c: global_inv scope:SCOPE_SE
    dd 0xbfc00000    ; 02388: s_wait_loadcnt 0x0
    dd 0x16040298    ; 0238c: v_mul_u32_u24_e32 v2, 24, v1
    dd 0x7e060280    ; 02390: v_mov_b32_e32 v3, 0
    dd 0x160864ff, 0x00000081    ; 02394: v_mul_u32_u24_e32 v4, 0x81, v50
    dd 0x4a101e81    ; 0239c: v_add_nc_u32_e32 v8, 1, v15
    dd 0xbe8b0080    ; 023a0: s_mov_b32 s11, 0
    dd 0xbf88ff83    ; 023a4: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd5010002, 0x00120480    ; 023a8: v_cndmask_b32_e64 v2, 0, v2, s4
    dd 0x848c820a    ; 023b0: s_lshl_b64 s[12:13], s[10:11], 2
    dd 0x32080888    ; 023b4: v_lshrrev_b32_e32 v4, 8, v4
    dd 0x160a10ab    ; 023b8: v_mul_u32_u24_e32 v5, 43, v8
    dd 0xd60b0006, 0x02ad5708    ; 023bc: v_mad_u32_u24 v6, v8, 43, 43
    dd 0x30040482    ; 023c4: v_lshlrev_b32_e32 v2, 2, v2
    dd 0xa9c60c32    ; 023c8: s_add_nc_u64 s[70:71], s[50:51], s[12:13]
    dd 0x160e08ff, 0x0000005a    ; 023cc: v_mul_u32_u24_e32 v7, 0x5a, v4
    dd 0xbf8700b3    ; 023d4: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(VALU_DEP_1)
    dd 0xcf555088, 0x00050088, 0x05000604    ; 023d8: v_dual_lshrrev_b32 v4, 8, v5 :: v_dual_lshrrev_b32 v5, 8, v6
    dd 0xbe89000b    ; 023e4: s_mov_b32 s9, s11
    dd 0x161208ff, 0x0000005a    ; 023e8: v_mul_u32_u24_e32 v9, 0x5a, v4
    dd 0xbf8704a2    ; 023f0: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xd60b000c, 0x0421ff05, 0x0000005a    ; 023f4: v_mad_u32_u24 v12, v5, 0x5a, v8
    dd 0x84888208    ; 02400: s_lshl_b64 s[8:9], s[8:9], 2
    dd 0xa9880846    ; 02404: s_add_nc_u64 s[8:9], s[70:71], s[8:9]
    dd 0xbf8700a9    ; 02408: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x50080408    ; 0240c: v_add_nc_u64_e32 v[4:5], s[8:9], v[2:3]
    dd 0xd6470002, 0x02121f07    ; 02410: v_add_lshl_u32 v2, v7, v15, 4
    dd 0x500c0504    ; 02418: v_add_nc_u64_e32 v[6:7], v[4:5], v[2:3]
    dd 0xd6470002, 0x020a1109    ; 0241c: v_add_lshl_u32 v2, v9, v8, 2
    dd 0xbf870001    ; 02424: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd652000a, 0x04110502    ; 02428: v_lshl_add_u64 v[10:11], v[2:3], 2, v[4:5]
    dd 0xbf881f9f    ; 02430: s_wait_alu depctr_va_vdst(1)
    dd 0xee05c07c, 0x00000006, 0x00300006    ; 02434: global_load_b128 v[6:9], v[6:7], off offset:12288
    dd 0xd6460002, 0x0211050c    ; 02440: v_lshl_add_u32 v2, v12, 2, 4
    dd 0xbf880f9f    ; 02448: s_wait_alu depctr_va_vdst(0)
    dd 0xee05c07c, 0x0000000a, 0x0030000a    ; 0244c: global_load_b128 v[10:13], v[10:11], off offset:12288
    dd 0xd6520002, 0x04110502    ; 02458: v_lshl_add_u64 v[2:3], v[2:3], 2, v[4:5]
    dd 0xbf880f9f    ; 02460: s_wait_alu depctr_va_vdst(0)
    dd 0xee05c07c, 0x00000002, 0x00300002    ; 02464: global_load_b128 v[2:5], v[2:3], off offset:12288
    dd 0xbfc00002    ; 02470: s_wait_loadcnt 0x2
    dd 0x7e2402fa, 0xff016106    ; 02474: v_mov_b32_dpp v18, v6 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0x7e2202fa, 0xff016206    ; 0247c: v_mov_b32_dpp v17, v6 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0x7e2002fa, 0xff016306    ; 02484: v_mov_b32_dpp v16, v6 row_xmask:3 row_mask:0xf bank_mask:0xf
    dd 0x7e1e02fa, 0xff016406    ; 0248c: v_mov_b32_dpp v15, v6 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0x7e1c02fa, 0xff016506    ; 02494: v_mov_b32_dpp v14, v6 row_xmask:5 row_mask:0xf bank_mask:0xf
    dd 0xbfc00001    ; 0249c: s_wait_loadcnt 0x1
    dd 0x7e1a02fa, 0xff016606    ; 024a0: v_mov_b32_dpp v13, v6 row_xmask:6 row_mask:0xf bank_mask:0xf
    dd 0x7e1202fa, 0xff016706    ; 024a8: v_mov_b32_dpp v9, v6 row_xmask:7 row_mask:0xf bank_mask:0xf
    dd 0x7e5002fa, 0xff016806    ; 024b0: v_mov_b32_dpp v40, v6 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0x7e4e02fa, 0xff016906    ; 024b8: v_mov_b32_dpp v39, v6 row_xmask:9 row_mask:0xf bank_mask:0xf
    dd 0x7e4c02fa, 0xff016a06    ; 024c0: v_mov_b32_dpp v38, v6 row_xmask:10 row_mask:0xf bank_mask:0xf
    dd 0x7e4a02fa, 0xff016b06    ; 024c8: v_mov_b32_dpp v37, v6 row_xmask:11 row_mask:0xf bank_mask:0xf
    dd 0x7e4802fa, 0xff016c06    ; 024d0: v_mov_b32_dpp v36, v6 row_xmask:12 row_mask:0xf bank_mask:0xf
    dd 0x7e4602fa, 0xff016d06    ; 024d8: v_mov_b32_dpp v35, v6 row_xmask:13 row_mask:0xf bank_mask:0xf
    dd 0x7e4402fa, 0xff016e06    ; 024e0: v_mov_b32_dpp v34, v6 row_xmask:14 row_mask:0xf bank_mask:0xf
    dd 0x7e4202fa, 0xff016f06    ; 024e8: v_mov_b32_dpp v33, v6 row_xmask:15 row_mask:0xf bank_mask:0xf
    dd 0x7e3e02fa, 0xff01610a    ; 024f0: v_mov_b32_dpp v31, v10 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbfc00000    ; 024f8: s_wait_loadcnt 0x0
    dd 0x7e4002fa, 0xff016102    ; 024fc: v_mov_b32_dpp v32, v2 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0x7e3a02fa, 0xff01620a    ; 02504: v_mov_b32_dpp v29, v10 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0x7e3c02fa, 0xff016202    ; 0250c: v_mov_b32_dpp v30, v2 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0x7e3602fa, 0xff01630a    ; 02514: v_mov_b32_dpp v27, v10 row_xmask:3 row_mask:0xf bank_mask:0xf
    dd 0x7e3802fa, 0xff016302    ; 0251c: v_mov_b32_dpp v28, v2 row_xmask:3 row_mask:0xf bank_mask:0xf
    dd 0x7e3202fa, 0xff01640a    ; 02524: v_mov_b32_dpp v25, v10 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0x7e3402fa, 0xff016402    ; 0252c: v_mov_b32_dpp v26, v2 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0x7e2e02fa, 0xff01650a    ; 02534: v_mov_b32_dpp v23, v10 row_xmask:5 row_mask:0xf bank_mask:0xf
    dd 0x7e3002fa, 0xff016502    ; 0253c: v_mov_b32_dpp v24, v2 row_xmask:5 row_mask:0xf bank_mask:0xf
    dd 0x7e2a02fa, 0xff01660a    ; 02544: v_mov_b32_dpp v21, v10 row_xmask:6 row_mask:0xf bank_mask:0xf
    dd 0x7e2c02fa, 0xff016602    ; 0254c: v_mov_b32_dpp v22, v2 row_xmask:6 row_mask:0xf bank_mask:0xf
    dd 0x7e2602fa, 0xff01670a    ; 02554: v_mov_b32_dpp v19, v10 row_xmask:7 row_mask:0xf bank_mask:0xf
    dd 0x7e2802fa, 0xff016702    ; 0255c: v_mov_b32_dpp v20, v2 row_xmask:7 row_mask:0xf bank_mask:0xf
    dd 0x7e6c02fa, 0xff01680a    ; 02564: v_mov_b32_dpp v54, v10 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0x7e6e02fa, 0xff016802    ; 0256c: v_mov_b32_dpp v55, v2 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0x7e6802fa, 0xff01690a    ; 02574: v_mov_b32_dpp v52, v10 row_xmask:9 row_mask:0xf bank_mask:0xf
    dd 0x7e6a02fa, 0xff016902    ; 0257c: v_mov_b32_dpp v53, v2 row_xmask:9 row_mask:0xf bank_mask:0xf
    dd 0x7e6402fa, 0xff016a0a    ; 02584: v_mov_b32_dpp v50, v10 row_xmask:10 row_mask:0xf bank_mask:0xf
    dd 0x7e6602fa, 0xff016a02    ; 0258c: v_mov_b32_dpp v51, v2 row_xmask:10 row_mask:0xf bank_mask:0xf
    dd 0x7e6002fa, 0xff016b0a    ; 02594: v_mov_b32_dpp v48, v10 row_xmask:11 row_mask:0xf bank_mask:0xf
    dd 0x7e6202fa, 0xff016b02    ; 0259c: v_mov_b32_dpp v49, v2 row_xmask:11 row_mask:0xf bank_mask:0xf
    dd 0x7e5c02fa, 0xff016c0a    ; 025a4: v_mov_b32_dpp v46, v10 row_xmask:12 row_mask:0xf bank_mask:0xf
    dd 0x7e5e02fa, 0xff016c02    ; 025ac: v_mov_b32_dpp v47, v2 row_xmask:12 row_mask:0xf bank_mask:0xf
    dd 0x7e5802fa, 0xff016d0a    ; 025b4: v_mov_b32_dpp v44, v10 row_xmask:13 row_mask:0xf bank_mask:0xf
    dd 0x7e5a02fa, 0xff016d02    ; 025bc: v_mov_b32_dpp v45, v2 row_xmask:13 row_mask:0xf bank_mask:0xf
    dd 0x7e5402fa, 0xff016e0a    ; 025c4: v_mov_b32_dpp v42, v10 row_xmask:14 row_mask:0xf bank_mask:0xf
    dd 0x7e5602fa, 0xff016e02    ; 025cc: v_mov_b32_dpp v43, v2 row_xmask:14 row_mask:0xf bank_mask:0xf
    dd 0x7e7002fa, 0xff016f0a    ; 025d4: v_mov_b32_dpp v56, v10 row_xmask:15 row_mask:0xf bank_mask:0xf
    dd 0x7e5202fa, 0xff016f02    ; 025dc: v_mov_b32_dpp v41, v2 row_xmask:15 row_mask:0xf bank_mask:0xf
    dd 0xbeb32004    ; 025e4: s_and_saveexec_b32 s51, s4
    dd 0xbfa502b5    ; 025e8: s_cbranch_execz 693
    dd 0x167202ff, 0x000000c4    ; 025ec: v_mul_u32_u24_e32 v57, 0xc4, v1
    dd 0x7c280d02    ; 025f4: v_cmp_gt_f32_e32 vcc_lo, v2, v6
    dd 0xd4140004, 0x02020d0a    ; 025f8: v_cmp_gt_f32_e64 s4, v10, v6
    dd 0xd4410007, 0x02020cc1    ; 02600: v_cmp_lt_i32_e64 s7, -1, v6
    dd 0xd41d0008, 0x02020c80    ; 02608: v_cmp_neq_f32_e64 s8, 0, v6
    dd 0xd5180005, 0x02010301    ; 02610: v_lshlrev_b32_e64 v5, v1, 1
    dd 0xd501003a, 0x01a90280    ; 02618: v_cndmask_b32_e64 v58, 0, 1, vcc_lo
    dd 0xd501003b, 0x00110280    ; 02620: v_cndmask_b32_e64 v59, 0, 1, s4
    dd 0xd501003c, 0x001d8281    ; 02628: v_cndmask_b32_e64 v60, 1, -1, s7
    dd 0xd60a0001, 0x04e5ff01, 0xffffff5c    ; 02630: v_mad_i32_i24 v1, v1, 0xffffff5c, v57
    dd 0xbf870092    ; 0263c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a720d3c    ; 02640: v_add_nc_u32_e32 v57, v60, v6
    dd 0xd5010039, 0x002272ff, 0x80000001    ; 02644: v_cndmask_b32_e64 v57, 0x80000001, v57, s8
    dd 0xbf870121    ; 02650: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xcf249139, 0x01060139, 0x3d02063c    ; 02654: v_dual_cndmask_b32 v60, v57, v6, s1 :: v_dual_cndmask_b32 v61, v57, v6, s2
    dd 0xcf249139, 0x03060139, 0x3905063e    ; 02660: v_dual_cndmask_b32 v62, v57, v6, s3 :: v_dual_cndmask_b32 v57, v57, v6, s5
    dd 0x7c22253c    ; 0266c: v_cmp_lt_f32_e32 vcc_lo, v60, v18
    dd 0xd4110004, 0x02023f3c    ; 02670: v_cmp_lt_f32_e64 s4, v60, v31
    dd 0xd4110007, 0x0202413c    ; 02678: v_cmp_lt_f32_e64 s7, v60, v32
    dd 0xd4110008, 0x0202233d    ; 02680: v_cmp_lt_f32_e64 s8, v61, v17
    dd 0xd4110009, 0x02023b3d    ; 02688: v_cmp_lt_f32_e64 s9, v61, v29
    dd 0xd411000a, 0x02023d3d    ; 02690: v_cmp_lt_f32_e64 s10, v61, v30
    dd 0xd411000b, 0x0202213d    ; 02698: v_cmp_lt_f32_e64 s11, v61, v16
    dd 0xd411000c, 0x0202373d    ; 026a0: v_cmp_lt_f32_e64 s12, v61, v27
    dd 0xd411000d, 0x0202393d    ; 026a8: v_cmp_lt_f32_e64 s13, v61, v28
    dd 0xd411000e, 0x02021f3e    ; 026b0: v_cmp_lt_f32_e64 s14, v62, v15
    dd 0xd411000f, 0x0202333e    ; 026b8: v_cmp_lt_f32_e64 s15, v62, v25
    dd 0xd4110010, 0x0202353e    ; 026c0: v_cmp_lt_f32_e64 s16, v62, v26
    dd 0xd4110011, 0x02021d3e    ; 026c8: v_cmp_lt_f32_e64 s17, v62, v14
    dd 0xd4110012, 0x02022f3e    ; 026d0: v_cmp_lt_f32_e64 s18, v62, v23
    dd 0xd4110013, 0x0202313e    ; 026d8: v_cmp_lt_f32_e64 s19, v62, v24
    dd 0xd4110014, 0x02021b3e    ; 026e0: v_cmp_lt_f32_e64 s20, v62, v13
    dd 0xd4110015, 0x02022b3e    ; 026e8: v_cmp_lt_f32_e64 s21, v62, v21
    dd 0xd4110016, 0x02022d3e    ; 026f0: v_cmp_lt_f32_e64 s22, v62, v22
    dd 0xd4110017, 0x0202133e    ; 026f8: v_cmp_lt_f32_e64 s23, v62, v9
    dd 0xd4110018, 0x0202273e    ; 02700: v_cmp_lt_f32_e64 s24, v62, v19
    dd 0xd4110019, 0x0202293e    ; 02708: v_cmp_lt_f32_e64 s25, v62, v20
    dd 0xd411001a, 0x02025139    ; 02710: v_cmp_lt_f32_e64 s26, v57, v40
    dd 0xd411001b, 0x02026d39    ; 02718: v_cmp_lt_f32_e64 s27, v57, v54
    dd 0xd411001c, 0x02026f39    ; 02720: v_cmp_lt_f32_e64 s28, v57, v55
    dd 0xd411001d, 0x02024f39    ; 02728: v_cmp_lt_f32_e64 s29, v57, v39
    dd 0xd411001e, 0x02026939    ; 02730: v_cmp_lt_f32_e64 s30, v57, v52
    dd 0xd411001f, 0x02026b39    ; 02738: v_cmp_lt_f32_e64 s31, v57, v53
    dd 0xd4110021, 0x02024d39    ; 02740: v_cmp_lt_f32_e64 s33, v57, v38
    dd 0xd4110022, 0x02026539    ; 02748: v_cmp_lt_f32_e64 s34, v57, v50
    dd 0xd4110023, 0x02026739    ; 02750: v_cmp_lt_f32_e64 s35, v57, v51
    dd 0xd4110024, 0x02024b39    ; 02758: v_cmp_lt_f32_e64 s36, v57, v37
    dd 0xd4110025, 0x02026139    ; 02760: v_cmp_lt_f32_e64 s37, v57, v48
    dd 0xd4110026, 0x02026339    ; 02768: v_cmp_lt_f32_e64 s38, v57, v49
    dd 0xd4110027, 0x02024939    ; 02770: v_cmp_lt_f32_e64 s39, v57, v36
    dd 0xd4110028, 0x02025d39    ; 02778: v_cmp_lt_f32_e64 s40, v57, v46
    dd 0xd4110029, 0x02025f39    ; 02780: v_cmp_lt_f32_e64 s41, v57, v47
    dd 0xd411002a, 0x02024739    ; 02788: v_cmp_lt_f32_e64 s42, v57, v35
    dd 0xd411002b, 0x02025939    ; 02790: v_cmp_lt_f32_e64 s43, v57, v44
    dd 0xd411002c, 0x02025b39    ; 02798: v_cmp_lt_f32_e64 s44, v57, v45
    dd 0xd411002d, 0x02024539    ; 027a0: v_cmp_lt_f32_e64 s45, v57, v34
    dd 0xd411002e, 0x02025539    ; 027a8: v_cmp_lt_f32_e64 s46, v57, v42
    dd 0xd411002f, 0x02025739    ; 027b0: v_cmp_lt_f32_e64 s47, v57, v43
    dd 0xd4110030, 0x02024339    ; 027b8: v_cmp_lt_f32_e64 s48, v57, v33
    dd 0xd4110031, 0x02027139    ; 027c0: v_cmp_lt_f32_e64 s49, v57, v56
    dd 0xd4110032, 0x02025339    ; 027c8: v_cmp_lt_f32_e64 s50, v57, v41
    dd 0xd5207c39, 0x01aa773a    ; 027d0: v_add_co_ci_u32_e64 v57, null, v58, v59, vcc_lo
    dd 0xd501003a, 0x00110280    ; 027d8: v_cndmask_b32_e64 v58, 0, 1, s4
    dd 0xd501003b, 0x00210280    ; 027e0: v_cndmask_b32_e64 v59, 0, 1, s8
    dd 0xd501003c, 0x00290280    ; 027e8: v_cndmask_b32_e64 v60, 0, 1, s10
    dd 0xd501003d, 0x00310280    ; 027f0: v_cndmask_b32_e64 v61, 0, 1, s12
    dd 0xd501003e, 0x00390280    ; 027f8: v_cndmask_b32_e64 v62, 0, 1, s14
    dd 0xd501003f, 0x00410280    ; 02800: v_cndmask_b32_e64 v63, 0, 1, s16
    dd 0xd5010040, 0x00490280    ; 02808: v_cndmask_b32_e64 v64, 0, 1, s18
    dd 0xd5010041, 0x00510280    ; 02810: v_cndmask_b32_e64 v65, 0, 1, s20
    dd 0xd5010042, 0x00590280    ; 02818: v_cndmask_b32_e64 v66, 0, 1, s22
    dd 0xd5010043, 0x00610280    ; 02820: v_cndmask_b32_e64 v67, 0, 1, s24
    dd 0xd5010044, 0x00690280    ; 02828: v_cndmask_b32_e64 v68, 0, 1, s26
    dd 0xd5010045, 0x00710280    ; 02830: v_cndmask_b32_e64 v69, 0, 1, s28
    dd 0xd5010046, 0x00790280    ; 02838: v_cndmask_b32_e64 v70, 0, 1, s30
    dd 0xd5010047, 0x00850280    ; 02840: v_cndmask_b32_e64 v71, 0, 1, s33
    dd 0xd5010048, 0x008d0280    ; 02848: v_cndmask_b32_e64 v72, 0, 1, s35
    dd 0xd5010049, 0x00950280    ; 02850: v_cndmask_b32_e64 v73, 0, 1, s37
    dd 0xd501004a, 0x009d0280    ; 02858: v_cndmask_b32_e64 v74, 0, 1, s39
    dd 0xd501004b, 0x00a50280    ; 02860: v_cndmask_b32_e64 v75, 0, 1, s41
    dd 0xd501004c, 0x00ad0280    ; 02868: v_cndmask_b32_e64 v76, 0, 1, s43
    dd 0xd501004d, 0x00b50280    ; 02870: v_cndmask_b32_e64 v77, 0, 1, s45
    dd 0xd501004e, 0x00bd0280    ; 02878: v_cndmask_b32_e64 v78, 0, 1, s47
    dd 0xd501004f, 0x00c50280    ; 02880: v_cndmask_b32_e64 v79, 0, 1, s49
    dd 0xd5207c39, 0x001e7539    ; 02888: v_add_co_ci_u32_e64 v57, null, v57, v58, s7
    dd 0xbf870091    ; 02890: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c39, 0x00267739    ; 02894: v_add_co_ci_u32_e64 v57, null, v57, v59, s9
    dd 0xd5207c39, 0x002e7939    ; 0289c: v_add_co_ci_u32_e64 v57, null, v57, v60, s11
    dd 0xbf870091    ; 028a4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c39, 0x00367b39    ; 028a8: v_add_co_ci_u32_e64 v57, null, v57, v61, s13
    dd 0xd5207c39, 0x003e7d39    ; 028b0: v_add_co_ci_u32_e64 v57, null, v57, v62, s15
    dd 0xbf870091    ; 028b8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c39, 0x00467f39    ; 028bc: v_add_co_ci_u32_e64 v57, null, v57, v63, s17
    dd 0xd5207c39, 0x004e8139    ; 028c4: v_add_co_ci_u32_e64 v57, null, v57, v64, s19
    dd 0xbf870091    ; 028cc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c39, 0x00568339    ; 028d0: v_add_co_ci_u32_e64 v57, null, v57, v65, s21
    dd 0xd5207c39, 0x005e8539    ; 028d8: v_add_co_ci_u32_e64 v57, null, v57, v66, s23
    dd 0xbf870091    ; 028e0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c39, 0x00668739    ; 028e4: v_add_co_ci_u32_e64 v57, null, v57, v67, s25
    dd 0xd5207c39, 0x006e8939    ; 028ec: v_add_co_ci_u32_e64 v57, null, v57, v68, s27
    dd 0xbf870091    ; 028f4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c39, 0x00768b39    ; 028f8: v_add_co_ci_u32_e64 v57, null, v57, v69, s29
    dd 0xd5207c39, 0x007e8d39    ; 02900: v_add_co_ci_u32_e64 v57, null, v57, v70, s31
    dd 0xbf870091    ; 02908: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c39, 0x008a8f39    ; 0290c: v_add_co_ci_u32_e64 v57, null, v57, v71, s34
    dd 0xd5207c39, 0x00929139    ; 02914: v_add_co_ci_u32_e64 v57, null, v57, v72, s36
    dd 0xbf870091    ; 0291c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c39, 0x009a9339    ; 02920: v_add_co_ci_u32_e64 v57, null, v57, v73, s38
    dd 0xd5207c39, 0x00a29539    ; 02928: v_add_co_ci_u32_e64 v57, null, v57, v74, s40
    dd 0xbf870091    ; 02930: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c39, 0x00aa9739    ; 02934: v_add_co_ci_u32_e64 v57, null, v57, v75, s42
    dd 0xd5207c39, 0x00b29939    ; 0293c: v_add_co_ci_u32_e64 v57, null, v57, v76, s44
    dd 0xbf870091    ; 02944: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c39, 0x00ba9b39    ; 02948: v_add_co_ci_u32_e64 v57, null, v57, v77, s46
    dd 0xd5207c39, 0x00c29d39    ; 02950: v_add_co_ci_u32_e64 v57, null, v57, v78, s48
    dd 0xbf870001    ; 02958: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd5207c39, 0x00ca9f39    ; 0295c: v_add_co_ci_u32_e64 v57, null, v57, v79, s50
    dd 0xbe84007e    ; 02964: s_mov_b32 s4, exec_lo
    dd 0x7d987286    ; 02968: v_cmpx_gt_u32_e32 6, v57
    dd 0xbfa50008    ; 0296c: s_cbranch_execz 8
    dd 0x30741082    ; 02970: v_lshlrev_b32_e32 v58, 2, v8
    dd 0xd6460039, 0x04050539    ; 02974: v_lshl_add_u32 v57, v57, 2, v1
    dd 0xbf880f9f    ; 0297c: s_wait_alu depctr_va_vdst(0)
    dd 0xd83cacaa, 0x00080739    ; 02980: ds_store_2addr_stride64_b32 v57, v7, v8 offset0:170 offset1:172
    dd 0xd8286200, 0x0000053a    ; 02988: ds_or_b32 v58, v5 offset:25088
    dd 0x8c7e047e    ; 02990: s_or_b32 exec_lo, exec_lo, s4
    dd 0x7c2c1506    ; 02994: v_cmp_ge_f32_e32 vcc_lo, v6, v10
    dd 0xd4140004, 0x02021502    ; 02998: v_cmp_gt_f32_e64 s4, v2, v10
    dd 0xd4410007, 0x020214c1    ; 029a0: v_cmp_lt_i32_e64 s7, -1, v10
    dd 0xd4410008, 0x020204c1    ; 029a8: v_cmp_lt_i32_e64 s8, -1, v2
    dd 0xd41d0009, 0x02020480    ; 029b0: v_cmp_neq_f32_e64 s9, 0, v2
    dd 0xd41d000a, 0x02021480    ; 029b8: v_cmp_neq_f32_e64 s10, 0, v10
    dd 0xbf88ff83    ; 029c0: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd5010039, 0x01a90280    ; 029c4: v_cndmask_b32_e64 v57, 0, 1, vcc_lo
    dd 0xd501003a, 0x00110280    ; 029cc: v_cndmask_b32_e64 v58, 0, 1, s4
    dd 0xd5010007, 0x00218281    ; 029d4: v_cndmask_b32_e64 v7, 1, -1, s8
    dd 0xd5010008, 0x001d8281    ; 029dc: v_cndmask_b32_e64 v8, 1, -1, s7
    dd 0xbf870002    ; 029e4: s_delay_alu instid0(VALU_DEP_2)
    dd 0x4a0e0507    ; 029e8: v_add_nc_u32_e32 v7, v7, v2
    dd 0xbe8400ff, 0x80000001    ; 029ec: s_mov_b32 s4, 0x80000001
    dd 0xbf870481    ; 029f4: s_delay_alu instid0(VALU_DEP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf409108, 0x000a0004, 0x0809073b    ; 029f8: v_dual_add_nc_u32 v59, v8, v10 :: v_dual_cndmask_b32 v8, s4, v7, s9
    dd 0xbf870111    ; 02a04: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd501003b, 0x002a76ff, 0x80000001    ; 02a08: v_cndmask_b32_e64 v59, 0x80000001, v59, s10
    dd 0xd5010007, 0x00160508    ; 02a14: v_cndmask_b32_e64 v7, v8, v2, s5
    dd 0xbf8701a2    ; 02a1c: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xcf24913b, 0x010a013b, 0x3d020a3c    ; 02a20: v_dual_cndmask_b32 v60, v59, v10, s1 :: v_dual_cndmask_b32 v61, v59, v10, s2
    dd 0xcf24913b, 0x030a013b, 0x3b050a3e    ; 02a2c: v_dual_cndmask_b32 v62, v59, v10, s3 :: v_dual_cndmask_b32 v59, v59, v10, s5
    dd 0x7c227107    ; 02a38: v_cmp_lt_f32_e32 vcc_lo, v7, v56
    dd 0xbf870003    ; 02a3c: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd4110004, 0x0202253c    ; 02a40: v_cmp_lt_f32_e64 s4, v60, v18
    dd 0xd4110005, 0x02023f3c    ; 02a48: v_cmp_lt_f32_e64 s5, v60, v31
    dd 0xd4110007, 0x0202413c    ; 02a50: v_cmp_lt_f32_e64 s7, v60, v32
    dd 0xd4110008, 0x0202233d    ; 02a58: v_cmp_lt_f32_e64 s8, v61, v17
    dd 0xd4110009, 0x02023b3d    ; 02a60: v_cmp_lt_f32_e64 s9, v61, v29
    dd 0xd411000a, 0x02023d3d    ; 02a68: v_cmp_lt_f32_e64 s10, v61, v30
    dd 0xd411000b, 0x0202213d    ; 02a70: v_cmp_lt_f32_e64 s11, v61, v16
    dd 0xd411000c, 0x0202373d    ; 02a78: v_cmp_lt_f32_e64 s12, v61, v27
    dd 0xd411000d, 0x0202393d    ; 02a80: v_cmp_lt_f32_e64 s13, v61, v28
    dd 0xd411000e, 0x02021f3e    ; 02a88: v_cmp_lt_f32_e64 s14, v62, v15
    dd 0xd411000f, 0x0202333e    ; 02a90: v_cmp_lt_f32_e64 s15, v62, v25
    dd 0xd4110010, 0x0202353e    ; 02a98: v_cmp_lt_f32_e64 s16, v62, v26
    dd 0xd4110011, 0x02021d3e    ; 02aa0: v_cmp_lt_f32_e64 s17, v62, v14
    dd 0xd4110012, 0x02022f3e    ; 02aa8: v_cmp_lt_f32_e64 s18, v62, v23
    dd 0xd4110013, 0x0202313e    ; 02ab0: v_cmp_lt_f32_e64 s19, v62, v24
    dd 0xd4110014, 0x02021b3e    ; 02ab8: v_cmp_lt_f32_e64 s20, v62, v13
    dd 0xd4110015, 0x02022b3e    ; 02ac0: v_cmp_lt_f32_e64 s21, v62, v21
    dd 0xd4110016, 0x02022d3e    ; 02ac8: v_cmp_lt_f32_e64 s22, v62, v22
    dd 0xd4110017, 0x0202133e    ; 02ad0: v_cmp_lt_f32_e64 s23, v62, v9
    dd 0xd4110018, 0x0202273e    ; 02ad8: v_cmp_lt_f32_e64 s24, v62, v19
    dd 0xd4110019, 0x0202293e    ; 02ae0: v_cmp_lt_f32_e64 s25, v62, v20
    dd 0xd411001a, 0x0202513b    ; 02ae8: v_cmp_lt_f32_e64 s26, v59, v40
    dd 0xd411001b, 0x02026d3b    ; 02af0: v_cmp_lt_f32_e64 s27, v59, v54
    dd 0xd411001c, 0x02026f3b    ; 02af8: v_cmp_lt_f32_e64 s28, v59, v55
    dd 0xd411001d, 0x02024f3b    ; 02b00: v_cmp_lt_f32_e64 s29, v59, v39
    dd 0xd411001e, 0x0202693b    ; 02b08: v_cmp_lt_f32_e64 s30, v59, v52
    dd 0xd411001f, 0x02026b3b    ; 02b10: v_cmp_lt_f32_e64 s31, v59, v53
    dd 0xd4110021, 0x02024d3b    ; 02b18: v_cmp_lt_f32_e64 s33, v59, v38
    dd 0xd4110022, 0x0202653b    ; 02b20: v_cmp_lt_f32_e64 s34, v59, v50
    dd 0xd4110023, 0x0202673b    ; 02b28: v_cmp_lt_f32_e64 s35, v59, v51
    dd 0xd4110024, 0x02024b3b    ; 02b30: v_cmp_lt_f32_e64 s36, v59, v37
    dd 0xd4110025, 0x0202613b    ; 02b38: v_cmp_lt_f32_e64 s37, v59, v48
    dd 0xd4110026, 0x0202633b    ; 02b40: v_cmp_lt_f32_e64 s38, v59, v49
    dd 0xd4110027, 0x0202493b    ; 02b48: v_cmp_lt_f32_e64 s39, v59, v36
    dd 0xd4110028, 0x02025d3b    ; 02b50: v_cmp_lt_f32_e64 s40, v59, v46
    dd 0xd4110029, 0x02025f3b    ; 02b58: v_cmp_lt_f32_e64 s41, v59, v47
    dd 0xd411002a, 0x0202473b    ; 02b60: v_cmp_lt_f32_e64 s42, v59, v35
    dd 0xd411002b, 0x0202593b    ; 02b68: v_cmp_lt_f32_e64 s43, v59, v44
    dd 0xd411002c, 0x02025b3b    ; 02b70: v_cmp_lt_f32_e64 s44, v59, v45
    dd 0xd411002d, 0x0202453b    ; 02b78: v_cmp_lt_f32_e64 s45, v59, v34
    dd 0xd411002e, 0x0202553b    ; 02b80: v_cmp_lt_f32_e64 s46, v59, v42
    dd 0xd411002f, 0x0202573b    ; 02b88: v_cmp_lt_f32_e64 s47, v59, v43
    dd 0xd4110030, 0x0202433b    ; 02b90: v_cmp_lt_f32_e64 s48, v59, v33
    dd 0xd4110031, 0x0202713b    ; 02b98: v_cmp_lt_f32_e64 s49, v59, v56
    dd 0xd4110032, 0x0202533b    ; 02ba0: v_cmp_lt_f32_e64 s50, v59, v41
    dd 0xd5207c38, 0x0012733a    ; 02ba8: v_add_co_ci_u32_e64 v56, null, v58, v57, s4
    dd 0xd5010039, 0x00150280    ; 02bb0: v_cndmask_b32_e64 v57, 0, 1, s5
    dd 0xd501003a, 0x00210280    ; 02bb8: v_cndmask_b32_e64 v58, 0, 1, s8
    dd 0xd501003b, 0x00290280    ; 02bc0: v_cndmask_b32_e64 v59, 0, 1, s10
    dd 0xd501003c, 0x00310280    ; 02bc8: v_cndmask_b32_e64 v60, 0, 1, s12
    dd 0xd501003d, 0x00390280    ; 02bd0: v_cndmask_b32_e64 v61, 0, 1, s14
    dd 0xd501003e, 0x00410280    ; 02bd8: v_cndmask_b32_e64 v62, 0, 1, s16
    dd 0xd501003f, 0x00490280    ; 02be0: v_cndmask_b32_e64 v63, 0, 1, s18
    dd 0xd5010040, 0x00510280    ; 02be8: v_cndmask_b32_e64 v64, 0, 1, s20
    dd 0xd5010041, 0x00590280    ; 02bf0: v_cndmask_b32_e64 v65, 0, 1, s22
    dd 0xd5010042, 0x00610280    ; 02bf8: v_cndmask_b32_e64 v66, 0, 1, s24
    dd 0xd5010043, 0x00690280    ; 02c00: v_cndmask_b32_e64 v67, 0, 1, s26
    dd 0xd5010044, 0x00710280    ; 02c08: v_cndmask_b32_e64 v68, 0, 1, s28
    dd 0xd5010045, 0x00790280    ; 02c10: v_cndmask_b32_e64 v69, 0, 1, s30
    dd 0xd5010046, 0x00850280    ; 02c18: v_cndmask_b32_e64 v70, 0, 1, s33
    dd 0xd5010047, 0x008d0280    ; 02c20: v_cndmask_b32_e64 v71, 0, 1, s35
    dd 0xd5010048, 0x00950280    ; 02c28: v_cndmask_b32_e64 v72, 0, 1, s37
    dd 0xd5010049, 0x009d0280    ; 02c30: v_cndmask_b32_e64 v73, 0, 1, s39
    dd 0xd501004a, 0x00a50280    ; 02c38: v_cndmask_b32_e64 v74, 0, 1, s41
    dd 0xd501004b, 0x00ad0280    ; 02c40: v_cndmask_b32_e64 v75, 0, 1, s43
    dd 0xd501004c, 0x00b50280    ; 02c48: v_cndmask_b32_e64 v76, 0, 1, s45
    dd 0xd501004d, 0x00bd0280    ; 02c50: v_cndmask_b32_e64 v77, 0, 1, s47
    dd 0xd501004e, 0x00c50280    ; 02c58: v_cndmask_b32_e64 v78, 0, 1, s49
    dd 0xd5207c38, 0x001e7338    ; 02c60: v_add_co_ci_u32_e64 v56, null, v56, v57, s7
    dd 0xbf870091    ; 02c68: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c38, 0x00267538    ; 02c6c: v_add_co_ci_u32_e64 v56, null, v56, v58, s9
    dd 0xd5207c38, 0x002e7738    ; 02c74: v_add_co_ci_u32_e64 v56, null, v56, v59, s11
    dd 0xbf870091    ; 02c7c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c38, 0x00367938    ; 02c80: v_add_co_ci_u32_e64 v56, null, v56, v60, s13
    dd 0xd5207c38, 0x003e7b38    ; 02c88: v_add_co_ci_u32_e64 v56, null, v56, v61, s15
    dd 0xbf870091    ; 02c90: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c38, 0x00467d38    ; 02c94: v_add_co_ci_u32_e64 v56, null, v56, v62, s17
    dd 0xd5207c38, 0x004e7f38    ; 02c9c: v_add_co_ci_u32_e64 v56, null, v56, v63, s19
    dd 0xbf870091    ; 02ca4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c38, 0x00568138    ; 02ca8: v_add_co_ci_u32_e64 v56, null, v56, v64, s21
    dd 0xd5207c38, 0x005e8338    ; 02cb0: v_add_co_ci_u32_e64 v56, null, v56, v65, s23
    dd 0xbf870091    ; 02cb8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c38, 0x00668538    ; 02cbc: v_add_co_ci_u32_e64 v56, null, v56, v66, s25
    dd 0xd5207c38, 0x006e8738    ; 02cc4: v_add_co_ci_u32_e64 v56, null, v56, v67, s27
    dd 0xbf870091    ; 02ccc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c38, 0x00768938    ; 02cd0: v_add_co_ci_u32_e64 v56, null, v56, v68, s29
    dd 0xd5207c38, 0x007e8b38    ; 02cd8: v_add_co_ci_u32_e64 v56, null, v56, v69, s31
    dd 0xbf870091    ; 02ce0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c38, 0x008a8d38    ; 02ce4: v_add_co_ci_u32_e64 v56, null, v56, v70, s34
    dd 0xd5207c38, 0x00928f38    ; 02cec: v_add_co_ci_u32_e64 v56, null, v56, v71, s36
    dd 0xbf870091    ; 02cf4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c38, 0x009a9138    ; 02cf8: v_add_co_ci_u32_e64 v56, null, v56, v72, s38
    dd 0xd5207c38, 0x00a29338    ; 02d00: v_add_co_ci_u32_e64 v56, null, v56, v73, s40
    dd 0xbf870091    ; 02d08: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c38, 0x00aa9538    ; 02d0c: v_add_co_ci_u32_e64 v56, null, v56, v74, s42
    dd 0xd5207c38, 0x00b29738    ; 02d14: v_add_co_ci_u32_e64 v56, null, v56, v75, s44
    dd 0xbf870091    ; 02d1c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c38, 0x00ba9938    ; 02d20: v_add_co_ci_u32_e64 v56, null, v56, v76, s46
    dd 0xd5207c38, 0x00c29b38    ; 02d28: v_add_co_ci_u32_e64 v56, null, v56, v77, s48
    dd 0xbf870001    ; 02d30: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd5207c38, 0x00ca9d38    ; 02d34: v_add_co_ci_u32_e64 v56, null, v56, v78, s50
    dd 0xbe85007e    ; 02d3c: s_mov_b32 s5, exec_lo
    dd 0x7d987086    ; 02d40: v_cmpx_gt_u32_e32 6, v56
    dd 0xbfa50008    ; 02d44: s_cbranch_execz 8
    dd 0x30721882    ; 02d48: v_lshlrev_b32_e32 v57, 2, v12
    dd 0xd6460038, 0x04050538    ; 02d4c: v_lshl_add_u32 v56, v56, 2, v1
    dd 0xbf880f9f    ; 02d54: s_wait_alu depctr_va_vdst(0)
    dd 0xd83cacaa, 0x000c0b38    ; 02d58: ds_store_2addr_stride64_b32 v56, v11, v12 offset0:170 offset1:172
    dd 0xd8286200, 0x00000539    ; 02d60: ds_or_b32 v57, v5 offset:25088
    dd 0x8c7e057e    ; 02d68: s_or_b32 exec_lo, exec_lo, s5
    dd 0xd4160004, 0x02020506    ; 02d6c: v_cmp_ge_f32_e64 s4, v6, v2
    dd 0xd4160005, 0x0202050a    ; 02d74: v_cmp_ge_f32_e64 s5, v10, v2
    dd 0xcf249108, 0x01020108, 0x0a020206    ; 02d7c: v_dual_cndmask_b32 v6, v8, v2, s1 :: v_dual_cndmask_b32 v10, v8, v2, s2
    dd 0xd5010002, 0x000e0508    ; 02d88: v_cndmask_b32_e64 v2, v8, v2, s3
    dd 0xd4110001, 0x02025107    ; 02d90: v_cmp_lt_f32_e64 s1, v7, v40
    dd 0xd4110002, 0x02026d07    ; 02d98: v_cmp_lt_f32_e64 s2, v7, v54
    dd 0xd4110003, 0x02026f07    ; 02da0: v_cmp_lt_f32_e64 s3, v7, v55
    dd 0xd4110007, 0x02024f07    ; 02da8: v_cmp_lt_f32_e64 s7, v7, v39
    dd 0xd4110008, 0x02026907    ; 02db0: v_cmp_lt_f32_e64 s8, v7, v52
    dd 0xd4110009, 0x02026b07    ; 02db8: v_cmp_lt_f32_e64 s9, v7, v53
    dd 0xd411000a, 0x02024d07    ; 02dc0: v_cmp_lt_f32_e64 s10, v7, v38
    dd 0xd411000b, 0x02026507    ; 02dc8: v_cmp_lt_f32_e64 s11, v7, v50
    dd 0xd411000c, 0x02026707    ; 02dd0: v_cmp_lt_f32_e64 s12, v7, v51
    dd 0xd411000d, 0x02024b07    ; 02dd8: v_cmp_lt_f32_e64 s13, v7, v37
    dd 0xd411000e, 0x02026107    ; 02de0: v_cmp_lt_f32_e64 s14, v7, v48
    dd 0xd411000f, 0x02026307    ; 02de8: v_cmp_lt_f32_e64 s15, v7, v49
    dd 0xd4110010, 0x02024907    ; 02df0: v_cmp_lt_f32_e64 s16, v7, v36
    dd 0xd4110011, 0x02025d07    ; 02df8: v_cmp_lt_f32_e64 s17, v7, v46
    dd 0xd4110012, 0x02025f07    ; 02e00: v_cmp_lt_f32_e64 s18, v7, v47
    dd 0xd4110013, 0x02024707    ; 02e08: v_cmp_lt_f32_e64 s19, v7, v35
    dd 0xd4110014, 0x02025907    ; 02e10: v_cmp_lt_f32_e64 s20, v7, v44
    dd 0xd4110015, 0x02025b07    ; 02e18: v_cmp_lt_f32_e64 s21, v7, v45
    dd 0xd4110016, 0x02024507    ; 02e20: v_cmp_lt_f32_e64 s22, v7, v34
    dd 0xd4110017, 0x02025507    ; 02e28: v_cmp_lt_f32_e64 s23, v7, v42
    dd 0xd4110018, 0x02025707    ; 02e30: v_cmp_lt_f32_e64 s24, v7, v43
    dd 0xd4110019, 0x02024307    ; 02e38: v_cmp_lt_f32_e64 s25, v7, v33
    dd 0xd5010008, 0x01a90280    ; 02e40: v_cndmask_b32_e64 v8, 0, 1, vcc_lo
    dd 0x7c225307    ; 02e48: v_cmp_lt_f32_e32 vcc_lo, v7, v41
    dd 0xd5010007, 0x00110280    ; 02e4c: v_cndmask_b32_e64 v7, 0, 1, s4
    dd 0xbf88ff87    ; 02e54: s_wait_alu depctr_vm_vsrc(1)
    dd 0xd501000b, 0x00150280    ; 02e58: v_cndmask_b32_e64 v11, 0, 1, s5
    dd 0xd4110004, 0x02022506    ; 02e60: v_cmp_lt_f32_e64 s4, v6, v18
    dd 0xd4110005, 0x02023f06    ; 02e68: v_cmp_lt_f32_e64 s5, v6, v31
    dd 0xd411001a, 0x02024106    ; 02e70: v_cmp_lt_f32_e64 s26, v6, v32
    dd 0xd411001b, 0x0202230a    ; 02e78: v_cmp_lt_f32_e64 s27, v10, v17
    dd 0xd411001c, 0x02023b0a    ; 02e80: v_cmp_lt_f32_e64 s28, v10, v29
    dd 0xd411001d, 0x02023d0a    ; 02e88: v_cmp_lt_f32_e64 s29, v10, v30
    dd 0xd411001e, 0x0202210a    ; 02e90: v_cmp_lt_f32_e64 s30, v10, v16
    dd 0xd411001f, 0x0202370a    ; 02e98: v_cmp_lt_f32_e64 s31, v10, v27
    dd 0xd4110021, 0x0202390a    ; 02ea0: v_cmp_lt_f32_e64 s33, v10, v28
    dd 0xd4110022, 0x02021f02    ; 02ea8: v_cmp_lt_f32_e64 s34, v2, v15
    dd 0xd4110023, 0x02023302    ; 02eb0: v_cmp_lt_f32_e64 s35, v2, v25
    dd 0xd4110024, 0x02023502    ; 02eb8: v_cmp_lt_f32_e64 s36, v2, v26
    dd 0xd4110025, 0x02021d02    ; 02ec0: v_cmp_lt_f32_e64 s37, v2, v14
    dd 0xd4110026, 0x02022f02    ; 02ec8: v_cmp_lt_f32_e64 s38, v2, v23
    dd 0xd4110027, 0x02023102    ; 02ed0: v_cmp_lt_f32_e64 s39, v2, v24
    dd 0xd4110028, 0x02021b02    ; 02ed8: v_cmp_lt_f32_e64 s40, v2, v13
    dd 0xd4110029, 0x02022b02    ; 02ee0: v_cmp_lt_f32_e64 s41, v2, v21
    dd 0xd411002a, 0x02022d02    ; 02ee8: v_cmp_lt_f32_e64 s42, v2, v22
    dd 0xd411002b, 0x02021302    ; 02ef0: v_cmp_lt_f32_e64 s43, v2, v9
    dd 0xd411002c, 0x02022702    ; 02ef8: v_cmp_lt_f32_e64 s44, v2, v19
    dd 0xd411002d, 0x02022902    ; 02f00: v_cmp_lt_f32_e64 s45, v2, v20
    dd 0xd5010002, 0x00050280    ; 02f08: v_cndmask_b32_e64 v2, 0, 1, s1
    dd 0xd5010006, 0x000d0280    ; 02f10: v_cndmask_b32_e64 v6, 0, 1, s3
    dd 0xd5010009, 0x00210280    ; 02f18: v_cndmask_b32_e64 v9, 0, 1, s8
    dd 0xd501000a, 0x00290280    ; 02f20: v_cndmask_b32_e64 v10, 0, 1, s10
    dd 0xd501000c, 0x00310280    ; 02f28: v_cndmask_b32_e64 v12, 0, 1, s12
    dd 0xd501000d, 0x00390280    ; 02f30: v_cndmask_b32_e64 v13, 0, 1, s14
    dd 0xd501000e, 0x00410280    ; 02f38: v_cndmask_b32_e64 v14, 0, 1, s16
    dd 0xd501000f, 0x00490280    ; 02f40: v_cndmask_b32_e64 v15, 0, 1, s18
    dd 0xd5010010, 0x00510280    ; 02f48: v_cndmask_b32_e64 v16, 0, 1, s20
    dd 0xd5010011, 0x00590280    ; 02f50: v_cndmask_b32_e64 v17, 0, 1, s22
    dd 0xd5010012, 0x00610280    ; 02f58: v_cndmask_b32_e64 v18, 0, 1, s24
    dd 0xd5207c07, 0x00121707    ; 02f60: v_add_co_ci_u32_e64 v7, null, v7, v11, s4
    dd 0xd501000b, 0x00150280    ; 02f68: v_cndmask_b32_e64 v11, 0, 1, s5
    dd 0xd5010013, 0x006d0280    ; 02f70: v_cndmask_b32_e64 v19, 0, 1, s27
    dd 0xd5010014, 0x00750280    ; 02f78: v_cndmask_b32_e64 v20, 0, 1, s29
    dd 0xd5010015, 0x007d0280    ; 02f80: v_cndmask_b32_e64 v21, 0, 1, s31
    dd 0xd5010016, 0x00890280    ; 02f88: v_cndmask_b32_e64 v22, 0, 1, s34
    dd 0xd5010017, 0x00910280    ; 02f90: v_cndmask_b32_e64 v23, 0, 1, s36
    dd 0xd5010018, 0x00990280    ; 02f98: v_cndmask_b32_e64 v24, 0, 1, s38
    dd 0xd5010019, 0x00a10280    ; 02fa0: v_cndmask_b32_e64 v25, 0, 1, s40
    dd 0xd501001a, 0x00a90280    ; 02fa8: v_cndmask_b32_e64 v26, 0, 1, s42
    dd 0xd501001b, 0x00b10280    ; 02fb0: v_cndmask_b32_e64 v27, 0, 1, s44
    dd 0xd5207c07, 0x006a1707    ; 02fb8: v_add_co_ci_u32_e64 v7, null, v7, v11, s26
    dd 0xbf870091    ; 02fc0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c07, 0x00722707    ; 02fc4: v_add_co_ci_u32_e64 v7, null, v7, v19, s28
    dd 0xd5207c07, 0x007a2907    ; 02fcc: v_add_co_ci_u32_e64 v7, null, v7, v20, s30
    dd 0xbf870091    ; 02fd4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c07, 0x00862b07    ; 02fd8: v_add_co_ci_u32_e64 v7, null, v7, v21, s33
    dd 0xd5207c07, 0x008e2d07    ; 02fe0: v_add_co_ci_u32_e64 v7, null, v7, v22, s35
    dd 0xbf870091    ; 02fe8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c07, 0x00962f07    ; 02fec: v_add_co_ci_u32_e64 v7, null, v7, v23, s37
    dd 0xd5207c07, 0x009e3107    ; 02ff4: v_add_co_ci_u32_e64 v7, null, v7, v24, s39
    dd 0xbf870091    ; 02ffc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c07, 0x00a63307    ; 03000: v_add_co_ci_u32_e64 v7, null, v7, v25, s41
    dd 0xd5207c07, 0x00ae3507    ; 03008: v_add_co_ci_u32_e64 v7, null, v7, v26, s43
    dd 0xbf870091    ; 03010: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c07, 0x00b63707    ; 03014: v_add_co_ci_u32_e64 v7, null, v7, v27, s45
    dd 0xd5207c02, 0x000a0507    ; 0301c: v_add_co_ci_u32_e64 v2, null, v7, v2, s2
    dd 0xbf870091    ; 03024: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c02, 0x001e0d02    ; 03028: v_add_co_ci_u32_e64 v2, null, v2, v6, s7
    dd 0xd5207c02, 0x00261302    ; 03030: v_add_co_ci_u32_e64 v2, null, v2, v9, s9
    dd 0xbf870091    ; 03038: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c02, 0x002e1502    ; 0303c: v_add_co_ci_u32_e64 v2, null, v2, v10, s11
    dd 0xd5207c02, 0x00361902    ; 03044: v_add_co_ci_u32_e64 v2, null, v2, v12, s13
    dd 0xbf870091    ; 0304c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c02, 0x003e1b02    ; 03050: v_add_co_ci_u32_e64 v2, null, v2, v13, s15
    dd 0xd5207c02, 0x00461d02    ; 03058: v_add_co_ci_u32_e64 v2, null, v2, v14, s17
    dd 0xbf870091    ; 03060: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c02, 0x004e1f02    ; 03064: v_add_co_ci_u32_e64 v2, null, v2, v15, s19
    dd 0xd5207c02, 0x00562102    ; 0306c: v_add_co_ci_u32_e64 v2, null, v2, v16, s21
    dd 0xbf870091    ; 03074: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c02, 0x005e2302    ; 03078: v_add_co_ci_u32_e64 v2, null, v2, v17, s23
    dd 0xd5207c02, 0x00662502    ; 03080: v_add_co_ci_u32_e64 v2, null, v2, v18, s25
    dd 0xbf870091    ; 03088: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c02, 0x01aa1102    ; 0308c: v_add_co_ci_u32_e64 v2, null, v2, v8, vcc_lo
    dd 0x7c980486    ; 03094: v_cmp_gt_u32_e32 vcc_lo, 6, v2
    dd 0x8b7e6a7e    ; 03098: s_and_b32 exec_lo, exec_lo, vcc_lo
    dd 0xbfa50008    ; 0309c: s_cbranch_execz 8
    dd 0x300c0882    ; 030a0: v_lshlrev_b32_e32 v6, 2, v4
    dd 0xd6460001, 0x04050502    ; 030a4: v_lshl_add_u32 v1, v2, 2, v1
    dd 0xbf880f9f    ; 030ac: s_wait_alu depctr_va_vdst(0)
    dd 0xd83cacaa, 0x00040301    ; 030b0: ds_store_2addr_stride64_b32 v1, v3, v4 offset0:170 offset1:172
    dd 0xd8286200, 0x00000506    ; 030b8: ds_or_b32 v6, v5 offset:25088
    dd 0x8c7e337e    ; 030c0: s_or_b32 exec_lo, exec_lo, s51
    dd 0xbfc60000    ; 030c4: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 030c8: s_barrier_signal -1
    dd 0xbf94ffff    ; 030cc: s_barrier_wait 0xffff
    dd 0xbe812006    ; 030d0: s_and_saveexec_b32 s1, s6
    dd 0xbfa5001f    ; 030d4: s_cbranch_execz 31
    dd 0xbf88ff83    ; 030d8: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd6350001, 0x0401fe42, 0x00000060    ; 030dc: v_mad_u32 v1, s66, 0x60, v0
    dd 0x30040084    ; 030e8: v_lshlrev_b32_e32 v2, 4, v0
    dd 0xbf880f9f    ; 030ec: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc6200, 0x02000002    ; 030f0: ds_load_b128 v[2:5], v2 offset:25088
    dd 0xbfc60000    ; 030f8: s_wait_dscnt 0x0
    dd 0xd71e0002, 0x02010102    ; 030fc: v_bcnt_u32_b32 v2, v2, 0
    dd 0xd71e0003, 0x02010103    ; 03104: v_bcnt_u32_b32 v3, v3, 0
    dd 0xd71e0004, 0x02010104    ; 0310c: v_bcnt_u32_b32 v4, v4, 0
    dd 0xd71e0005, 0x02010105    ; 03114: v_bcnt_u32_b32 v5, v5, 0
    dd 0xbf88ff83    ; 0311c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870113    ; 03120: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd6560002, 0x04091103    ; 03124: v_lshl_or_b32 v2, v3, 8, v2
    dd 0xcf451090, 0x00040098, 0x04000503    ; 0312c: v_dual_lshlrev_b32 v3, 16, v4 :: v_dual_lshlrev_b32 v4, 24, v5
    dd 0xbf870001    ; 03138: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd6580002, 0x04120702    ; 0313c: v_or3_b32 v2, v2, v3, v4
    dd 0xbf880f9f    ; 03144: s_wait_alu depctr_va_vdst(0)
    dd 0xee068046, 0x01090000, 0x00000001    ; 03148: global_store_b32 v1, v2, s[70:71] scale_offset scope:SCOPE_DEV
    dd 0xbfc50000    ; 03154: s_wait_xcnt 0x0
    dd 0x8c7e017e    ; 03158: s_or_b32 exec_lo, exec_lo, s1
    dd 0x96488648    ; 0315c: s_mul_i32 s72, s72, 6
    dd 0xbf870009    ; 03160: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xd4430001, 0x02020048    ; 03164: v_cmp_le_i32_e64 s1, s72, v0
    dd 0xd4440002, 0x02020048    ; 0316c: v_cmp_gt_i32_e64 s2, s72, v0
    dd 0xbe832002    ; 03174: s_and_saveexec_b32 s3, s2
    dd 0xbfa50045    ; 03178: s_cbranch_execz 69
    dd 0xbf88ff83    ; 0317c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x160200ab    ; 03180: v_mul_u32_u24_e32 v1, 43, v0
    dd 0xbf870091    ; 03184: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x32020288    ; 03188: v_lshrrev_b32_e32 v1, 8, v1
    dd 0xd60a0002, 0x04018d01    ; 0318c: v_mad_i32_i24 v2, v1, -6, v0
    dd 0x300c0285    ; 03194: v_lshlrev_b32_e32 v6, 5, v1
    dd 0xbf870001    ; 03198: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd646000a, 0x04190502    ; 0319c: v_lshl_add_u32 v10, v2, 2, v6
    dd 0xbf880f9f    ; 031a4: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfcaa00, 0x02000006    ; 031a8: ds_load_b128 v[2:5], v6 offset:43520
    dd 0xbf88ff83    ; 031b0: s_wait_alu depctr_vm_vsrc(0)
    dd 0xdbfcaa10, 0x06000006    ; 031b4: ds_load_b128 v[6:9], v6 offset:43536
    dd 0xbfc60000    ; 031bc: s_wait_dscnt 0x0
    dd 0xd8e0acaa, 0x0800000a    ; 031c0: ds_load_2addr_stride64_b32 v[8:9], v10 offset0:170 offset1:172
    dd 0xbfc60000    ; 031c8: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 031cc: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf111080, 0x00020082, 0x0a000902    ; 031d0: v_dual_add_f32 v2, 0, v2 :: v_dual_lshlrev_b32 v10, 2, v9
    dd 0xbf8700c1    ; 031dc: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_1)
    dd 0xc9100503, 0x03020109    ; 031e0: v_dual_add_f32 v3, v3, v2 :: v_dual_mov_b32 v2, v9
    dd 0xbf880f9f    ; 031e8: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d86200, 0x0900000a    ; 031ec: ds_load_b32 v9, v10 offset:25088
    dd 0x06060704    ; 031f4: v_add_f32_e32 v3, v4, v3
    dd 0x06060705    ; 031f8: v_add_f32_e32 v3, v5, v3
    dd 0xbf870091    ; 031fc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06060706    ; 03200: v_add_f32_e32 v3, v6, v3
    dd 0x06060707    ; 03204: v_add_f32_e32 v3, v7, v3
    dd 0xbfc60000    ; 03208: s_wait_dscnt 0x0
    dd 0xd6100001, 0x04050109    ; 0320c: v_bfe_u32 v1, v9, 0, v1
    dd 0xbf870112    ; 03214: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x060606ff, 0x1e3ce508    ; 03218: v_add_f32_e32 v3, 0x1e3ce508, v3
    dd 0xd71e0001, 0x02010101    ; 03220: v_bcnt_u32_b32 v1, v1, 0
    dd 0xbf870122    ; 03228: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xd6fc7c04, 0x04220703    ; 0322c: v_div_scale_f32 v4, null, v3, v3, v8
    dd 0xd6fc6a05, 0x04220708    ; 03234: v_div_scale_f32 v5, vcc_lo, v8, v3, v8
    dd 0x7e0c5504    ; 0323c: v_rcp_f32_e32 v6, v4
    dd 0x7e000000    ; 03240: v_nop
    dd 0xbf870095    ; 03244: s_delay_alu instid0(TRANS32_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6130007, 0x23ca0d04    ; 03248: v_fma_f32 v7, -v4, v6, 1.0
    dd 0x560c0d07    ; 03250: v_fmac_f32_e32 v6, v7, v6
    dd 0xbf870091    ; 03254: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x100e0d05    ; 03258: v_mul_f32_e32 v7, v5, v6
    dd 0xd6130009, 0x24160f04    ; 0325c: v_fma_f32 v9, -v4, v7, v5
    dd 0xbf870091    ; 03264: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x560e0d09    ; 03268: v_fmac_f32_e32 v7, v9, v6
    dd 0xd6130004, 0x24160f04    ; 0326c: v_fma_f32 v4, -v4, v7, v5
    dd 0xbf870091    ; 03274: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6370004, 0x041e0d04    ; 03278: v_div_fmas_f32 v4, v4, v6, v7
    dd 0xd6270003, 0x04220704    ; 03280: v_div_fixup_f32 v3, v4, v3, v8
    dd 0xbf870001    ; 03288: s_delay_alu instid0(VALU_DEP_1)
    dd 0x101e0645    ; 0328c: v_mul_f32_e32 v15, s69, v3
    dd 0x8c7e037e    ; 03290: s_or_b32 exec_lo, exec_lo, s3
    dd 0xbfc10000    ; 03294: s_wait_storecnt 0x0
    dd 0xbe804ec1    ; 03298: s_barrier_signal -1
    dd 0x7e060500    ; 0329c: v_readfirstlane_b32 s3, v0
    dd 0xbf089f03    ; 032a0: s_cmp_gt_u32 s3, 31
    dd 0xbf94ffff    ; 032a4: s_barrier_wait 0xffff
    dd 0xbfa20698    ; 032a8: s_cbranch_scc1 1688
    dd 0x81048f3c    ; 032ac: s_add_co_i32 s4, s60, 15
    dd 0xbf870499    ; 032b0: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x86039f04    ; 032b4: s_ashr_i32 s3, s4, 31
    dd 0x85039c03    ; 032b8: s_lshr_b32 s3, s3, 28
    dd 0xbf8704c9    ; 032bc: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_3) | instid1(SALU_CYCLE_1)
    dd 0x81040304    ; 032c0: s_add_co_i32 s4, s4, s3
    dd 0xbf04913c    ; 032c4: s_cmp_lt_i32 s60, 17
    dd 0x980380c1    ; 032c8: s_cselect_b32 s3, -1, 0
    dd 0x8d05c100    ; 032cc: s_xor_b32 s5, s0, -1
    dd 0x8c030305    ; 032d0: s_or_b32 s3, s5, s3
    dd 0xbf870499    ; 032d4: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0xbe852003    ; 032d8: s_and_saveexec_b32 s5, s3
    dd 0x8d03057e    ; 032dc: s_xor_b32 s3, exec_lo, s5
    dd 0xbfa50005    ; 032e0: s_cbranch_execz 5
    dd 0xbfc10000    ; 032e4: s_wait_storecnt 0x0
    dd 0xee0ac07c, 0x00040000, 0x00000000    ; 032e8: global_inv scope:SCOPE_SE
    dd 0xbfc00000    ; 032f4: s_wait_loadcnt 0x0
    dd 0xbe832203    ; 032f8: s_or_saveexec_b32 s3, s3
    dd 0x862d8404    ; 032fc: s_ashr_i32 s45, s4, 4
    dd 0x8d7e037e    ; 03300: s_xor_b32 exec_lo, exec_lo, s3
    dd 0xbfa50029    ; 03304: s_cbranch_execz 41
    dd 0xbf88ff83    ; 03308: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e060280    ; 0330c: v_mov_b32_e32 v3, 0
    dd 0x8704c12d    ; 03310: s_lshl1_add_u32 s4, s45, -1
    dd 0x8105c12d    ; 03314: s_add_co_i32 s5, s45, -1
    dd 0x7e080204    ; 03318: v_mov_b32_e32 v4, s4
    dd 0xbf880f9f    ; 0331c: s_wait_alu depctr_va_vdst(0)
    dd 0xee0fc034, 0x02180004, 0x00000003    ; 03320: global_atomic_inc_u32 v4, v3, v4, s[52:53] th:TH_ATOMIC_RETURN scope:SCOPE_DEV
    dd 0xbfc00000    ; 0332c: s_wait_loadcnt 0x0
    dd 0x7c9a0805    ; 03330: v_cmp_ne_u32_e32 vcc_lo, s5, v4
    dd 0xbfc50000    ; 03334: s_wait_xcnt 0x0
    dd 0xbe85206a    ; 03338: s_and_saveexec_b32 s5, vcc_lo
    dd 0xbfa50010    ; 0333c: s_cbranch_execz 16
    dd 0xbf880f83    ; 03340: s_wait_alu depctr_va_vdst(0) depctr_vm_vsrc(0)
    dd 0xee050034, 0x00080004, 0x00000003    ; 03344: global_load_b32 v4, v3, s[52:53] scope:SCOPE_DEV
    dd 0xbfc00000    ; 03350: s_wait_loadcnt 0x0
    dd 0x7c96082d    ; 03354: v_cmp_le_u32_e32 vcc_lo, s45, v4
    dd 0xbfa40009    ; 03358: s_cbranch_vccnz 9
    dd 0x7e080280    ; 0335c: v_mov_b32_e32 v4, 0
    dd 0xbf830000    ; 03360: s_sleep 0
    dd 0xbf880f9f    ; 03364: s_wait_alu depctr_va_vdst(0)
    dd 0xee050034, 0x00080005, 0x00000004    ; 03368: global_load_b32 v5, v4, s[52:53] scope:SCOPE_DEV
    dd 0xbfc00000    ; 03374: s_wait_loadcnt 0x0
    dd 0x7c980a2d    ; 03378: v_cmp_gt_u32_e32 vcc_lo, s45, v5
    dd 0xbfa4fff8    ; 0337c: s_cbranch_vccnz 65528
    dd 0x8c7e057e    ; 03380: s_or_b32 exec_lo, exec_lo, s5
    dd 0xbfc10000    ; 03384: s_wait_storecnt 0x0
    dd 0xee0ac07c, 0x00040000, 0x00000000    ; 03388: global_inv scope:SCOPE_SE
    dd 0xbfc00000    ; 03394: s_wait_loadcnt 0x0
    dd 0x7e080204    ; 03398: v_mov_b32_e32 v4, s4
    dd 0xbf880f9f    ; 0339c: s_wait_alu depctr_va_vdst(0)
    dd 0xee0fc034, 0x02080000, 0x00000003    ; 033a0: global_atomic_inc_u32 v3, v4, s[52:53] scope:SCOPE_DEV
    dd 0xbfc50000    ; 033ac: s_wait_xcnt 0x0
    dd 0x8c7e037e    ; 033b0: s_or_b32 exec_lo, exec_lo, s3
    dd 0xbf88ff83    ; 033b4: s_wait_alu depctr_vm_vsrc(0)
    dd 0x16060083    ; 033b8: v_mul_u32_u24_e32 v3, 3, v0
    dd 0x7e4e0280    ; 033bc: v_mov_b32_e32 v39, 0
    dd 0xbf02ff3c, 0x000000c0    ; 033c0: s_cmp_gt_i32 s60, 0xc0
    dd 0xbf870092    ; 033c8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x304c0682    ; 033cc: v_lshlrev_b32_e32 v38, 2, v3
    dd 0x50484c46    ; 033d0: v_add_nc_u64_e32 v[36:37], s[70:71], v[38:39]
    dd 0xbf880f9f    ; 033d4: s_wait_alu depctr_va_vdst(0)
    dd 0xbf85000b    ; 033d8: s_clause 0xb
    dd 0xee054046, 0x00000014, 0x00000426    ; 033dc: global_load_b64 v[20:21], v38, s[70:71] offset:4
    dd 0xee054046, 0x00000016, 0x00018426    ; 033e8: global_load_b64 v[22:23], v38, s[70:71] offset:388
    dd 0xee054046, 0x00000018, 0x00030426    ; 033f4: global_load_b64 v[24:25], v38, s[70:71] offset:772
    dd 0xee054046, 0x0000001a, 0x00048426    ; 03400: global_load_b64 v[26:27], v38, s[70:71] offset:1156
    dd 0xee054046, 0x0000001c, 0x00060426    ; 0340c: global_load_b64 v[28:29], v38, s[70:71] offset:1540
    dd 0xee054046, 0x0000001e, 0x00078426    ; 03418: global_load_b64 v[30:31], v38, s[70:71] offset:1924
    dd 0xee054046, 0x00000020, 0x00090426    ; 03424: global_load_b64 v[32:33], v38, s[70:71] offset:2308
    dd 0xee054046, 0x00000022, 0x000a8426    ; 03430: global_load_b64 v[34:35], v38, s[70:71] offset:2692
    dd 0xee058046, 0x00000004, 0x000c0026    ; 0343c: global_load_b96 v[4:6], v38, s[70:71] offset:3072
    dd 0xee058046, 0x00000008, 0x000d8026    ; 03448: global_load_b96 v[8:10], v38, s[70:71] offset:3456
    dd 0xee058046, 0x0000000c, 0x000f0026    ; 03454: global_load_b96 v[12:14], v38, s[70:71] offset:3840
    dd 0xee058046, 0x00000010, 0x00108026    ; 03460: global_load_b96 v[16:18], v38, s[70:71] offset:4224
    dd 0xbfa103b4    ; 0346c: s_cbranch_scc0 948
    dd 0xbf88ff83    ; 03470: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf850012    ; 03474: s_clause 0x12
    dd 0xee05807c, 0x00000026, 0x00120024    ; 03478: global_load_b96 v[38:40], v[36:37], off offset:4608
    dd 0xee05807c, 0x0000002a, 0x00138024    ; 03484: global_load_b96 v[42:44], v[36:37], off offset:4992
    dd 0xee05807c, 0x0000002e, 0x00150024    ; 03490: global_load_b96 v[46:48], v[36:37], off offset:5376
    dd 0xee05807c, 0x00000032, 0x00168024    ; 0349c: global_load_b96 v[50:52], v[36:37], off offset:5760
    dd 0xee05807c, 0x00000036, 0x00180024    ; 034a8: global_load_b96 v[54:56], v[36:37], off offset:6144
    dd 0xee05807c, 0x0000003a, 0x00198024    ; 034b4: global_load_b96 v[58:60], v[36:37], off offset:6528
    dd 0xee05807c, 0x0000003e, 0x001b0024    ; 034c0: global_load_b96 v[62:64], v[36:37], off offset:6912
    dd 0xee05807c, 0x00000042, 0x001c8024    ; 034cc: global_load_b96 v[66:68], v[36:37], off offset:7296
    dd 0xee05807c, 0x00000046, 0x001e0024    ; 034d8: global_load_b96 v[70:72], v[36:37], off offset:7680
    dd 0xee05807c, 0x0000004a, 0x001f8024    ; 034e4: global_load_b96 v[74:76], v[36:37], off offset:8064
    dd 0xee05807c, 0x0000004e, 0x00210024    ; 034f0: global_load_b96 v[78:80], v[36:37], off offset:8448
    dd 0xee05807c, 0x00000052, 0x00228024    ; 034fc: global_load_b96 v[82:84], v[36:37], off offset:8832
    dd 0xee05007c, 0x00000003, 0x000a8024    ; 03508: global_load_b32 v3, v[36:37], off offset:2688
    dd 0xee05007c, 0x00000007, 0x00090024    ; 03514: global_load_b32 v7, v[36:37], off offset:2304
    dd 0xee05007c, 0x0000000b, 0x00078024    ; 03520: global_load_b32 v11, v[36:37], off offset:1920
    dd 0xee05007c, 0x00000013, 0x00060024    ; 0352c: global_load_b32 v19, v[36:37], off offset:1536
    dd 0xee05007c, 0x00000029, 0x00048024    ; 03538: global_load_b32 v41, v[36:37], off offset:1152
    dd 0xee05007c, 0x0000002d, 0x00030024    ; 03544: global_load_b32 v45, v[36:37], off offset:768
    dd 0xee05007c, 0x00000031, 0x00018024    ; 03550: global_load_b32 v49, v[36:37], off offset:384
    dd 0x7c92008f    ; 0355c: v_cmp_lt_u32_e32 vcc_lo, 15, v0
    dd 0x306a0083    ; 03560: v_lshlrev_b32_e32 v53, 3, v0
    dd 0xee05007c, 0x00000039, 0x00000024    ; 03564: global_load_b32 v57, v[36:37], off
    dd 0x842b2dc1    ; 03570: s_lshl_b32 s43, -1, s45
    dd 0x842342c1    ; 03574: s_lshl_b32 s35, -1, s66
    dd 0xbeae0080    ; 03578: s_mov_b32 s46, 0
    dd 0x4a7a6aff, 0x0000a800    ; 0357c: v_add_nc_u32_e32 v61, 0xa800, v53
    dd 0x4a826aff, 0x0000b000    ; 03584: v_add_nc_u32_e32 v65, 0xb000, v53
    dd 0x4a8a6aff, 0x0000b800    ; 0358c: v_add_nc_u32_e32 v69, 0xb800, v53
    dd 0xbeac0080    ; 03594: s_mov_b32 s44, 0
    dd 0xbf0c8723    ; 03598: s_bitcmp0_b32 s35, 7
    dd 0x980380c1    ; 0359c: s_cselect_b32 s3, -1, 0
    dd 0xbf0c8623    ; 035a0: s_bitcmp0_b32 s35, 6
    dd 0xbfc00018    ; 035a4: s_wait_loadcnt 0x18
    dd 0xcf249080, 0x03220080, 0x49032335    ; 035a8: v_dual_cndmask_b32 v53, 0, v34, s3 :: v_dual_cndmask_b32 v73, 0, v35, s3
    dd 0x980480c1    ; 035b4: s_cselect_b32 s4, -1, 0
    dd 0xbf0c8523    ; 035b8: s_bitcmp0_b32 s35, 5
    dd 0xcf249080, 0x04200080, 0x5104214d    ; 035bc: v_dual_cndmask_b32 v77, 0, v32, s4 :: v_dual_cndmask_b32 v81, 0, v33, s4
    dd 0x980580c1    ; 035c8: s_cselect_b32 s5, -1, 0
    dd 0xbf0c8423    ; 035cc: s_bitcmp0_b32 s35, 4
    dd 0xcf249080, 0x051e0080, 0x56051f55    ; 035d0: v_dual_cndmask_b32 v85, 0, v30, s5 :: v_dual_cndmask_b32 v86, 0, v31, s5
    dd 0x980680c1    ; 035dc: s_cselect_b32 s6, -1, 0
    dd 0xbf0c8323    ; 035e0: s_bitcmp0_b32 s35, 3
    dd 0xcf249080, 0x061c0080, 0x58061d57    ; 035e4: v_dual_cndmask_b32 v87, 0, v28, s6 :: v_dual_cndmask_b32 v88, 0, v29, s6
    dd 0x980780c1    ; 035f0: s_cselect_b32 s7, -1, 0
    dd 0xbf0c8223    ; 035f4: s_bitcmp0_b32 s35, 2
    dd 0xcf249080, 0x071a0080, 0x5a071b59    ; 035f8: v_dual_cndmask_b32 v89, 0, v26, s7 :: v_dual_cndmask_b32 v90, 0, v27, s7
    dd 0x980880c1    ; 03604: s_cselect_b32 s8, -1, 0
    dd 0xbf0c8123    ; 03608: s_bitcmp0_b32 s35, 1
    dd 0xcf249080, 0x08180080, 0x5c08195b    ; 0360c: v_dual_cndmask_b32 v91, 0, v24, s8 :: v_dual_cndmask_b32 v92, 0, v25, s8
    dd 0x980980c1    ; 03618: s_cselect_b32 s9, -1, 0
    dd 0xbf0c8023    ; 0361c: s_bitcmp0_b32 s35, 0
    dd 0xcf249080, 0x09160080, 0x5e09175d    ; 03620: v_dual_cndmask_b32 v93, 0, v22, s9 :: v_dual_cndmask_b32 v94, 0, v23, s9
    dd 0x980a80c1    ; 0362c: s_cselect_b32 s10, -1, 0
    dd 0xbf0c872b    ; 03630: s_bitcmp0_b32 s43, 7
    dd 0xcf249080, 0x0a140080, 0x600a155f    ; 03634: v_dual_cndmask_b32 v95, 0, v20, s10 :: v_dual_cndmask_b32 v96, 0, v21, s10
    dd 0x980b80c1    ; 03640: s_cselect_b32 s11, -1, 0
    dd 0xbf0c862b    ; 03644: s_bitcmp0_b32 s43, 6
    dd 0xcf249080, 0x0b220080, 0x620b2361    ; 03648: v_dual_cndmask_b32 v97, 0, v34, s11 :: v_dual_cndmask_b32 v98, 0, v35, s11
    dd 0xbf870142    ; 03654: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_3) | instid1(VALU_DEP_2)
    dd 0xcf41015d, 0x005f015e, 0x5e00605d    ; 03658: v_dual_add_nc_u32 v93, v93, v95 :: v_dual_add_nc_u32 v94, v94, v96
    dd 0x980c80c1    ; 03664: s_cselect_b32 s12, -1, 0
    dd 0xbf0c852b    ; 03668: s_bitcmp0_b32 s43, 5
    dd 0xcf249080, 0x0c200080, 0x600c215f    ; 0366c: v_dual_cndmask_b32 v95, 0, v32, s12 :: v_dual_cndmask_b32 v96, 0, v33, s12
    dd 0xd6550059, 0x0566b75d    ; 03678: v_add3_u32 v89, v93, v91, v89
    dd 0xd655005a, 0x056ab95e    ; 03680: v_add3_u32 v90, v94, v92, v90
    dd 0x980d80c1    ; 03688: s_cselect_b32 s13, -1, 0
    dd 0xbf0c842b    ; 0368c: s_bitcmp0_b32 s43, 4
    dd 0xcf249080, 0x0d1e0080, 0x5c0d1f5b    ; 03690: v_dual_cndmask_b32 v91, 0, v30, s13 :: v_dual_cndmask_b32 v92, 0, v31, s13
    dd 0xd6550055, 0x0556af59    ; 0369c: v_add3_u32 v85, v89, v87, v85
    dd 0xd6550056, 0x055ab15a    ; 036a4: v_add3_u32 v86, v90, v88, v86
    dd 0x980e80c1    ; 036ac: s_cselect_b32 s14, -1, 0
    dd 0xbf0c832b    ; 036b0: s_bitcmp0_b32 s43, 3
    dd 0xcf249080, 0x0e1c0080, 0x580e1d57    ; 036b4: v_dual_cndmask_b32 v87, 0, v28, s14 :: v_dual_cndmask_b32 v88, 0, v29, s14
    dd 0xd6550035, 0x04d69b55    ; 036c0: v_add3_u32 v53, v85, v77, v53
    dd 0xd6550049, 0x0526a356    ; 036c8: v_add3_u32 v73, v86, v81, v73
    dd 0x980f80c1    ; 036d0: s_cselect_b32 s15, -1, 0
    dd 0xbf0c822b    ; 036d4: s_bitcmp0_b32 s43, 2
    dd 0xcf249080, 0x0f1a0080, 0x510f1b4d    ; 036d8: v_dual_cndmask_b32 v77, 0, v26, s15 :: v_dual_cndmask_b32 v81, 0, v27, s15
    dd 0x36aa6aff, 0x00ff00ff    ; 036e4: v_and_b32_e32 v85, 0xff00ff, v53
    dd 0x326a6a88    ; 036ec: v_lshrrev_b32_e32 v53, 8, v53
    dd 0x36ac92ff, 0x00ff00ff    ; 036f0: v_and_b32_e32 v86, 0xff00ff, v73
    dd 0x32929288    ; 036f8: v_lshrrev_b32_e32 v73, 8, v73
    dd 0x981080c1    ; 036fc: s_cselect_b32 s16, -1, 0
    dd 0xbf0c812b    ; 03700: s_bitcmp0_b32 s43, 1
    dd 0xcf249080, 0x10180080, 0x5a101959    ; 03704: v_dual_cndmask_b32 v89, 0, v24, s16 :: v_dual_cndmask_b32 v90, 0, v25, s16
    dd 0x366a6aff, 0x00ff00ff    ; 03710: v_and_b32_e32 v53, 0xff00ff, v53
    dd 0x369292ff, 0x00ff00ff    ; 03718: v_and_b32_e32 v73, 0xff00ff, v73
    dd 0x981180c1    ; 03720: s_cselect_b32 s17, -1, 0
    dd 0xbf0c802b    ; 03724: s_bitcmp0_b32 s43, 0
    dd 0xcf249080, 0x11160080, 0x5e11175d    ; 03728: v_dual_cndmask_b32 v93, 0, v22, s17 :: v_dual_cndmask_b32 v94, 0, v23, s17
    dd 0x981280c1    ; 03734: s_cselect_b32 s18, -1, 0
    dd 0xbf0c8f23    ; 03738: s_bitcmp0_b32 s35, 15
    dd 0xcf249080, 0x12140080, 0x64121563    ; 0373c: v_dual_cndmask_b32 v99, 0, v20, s18 :: v_dual_cndmask_b32 v100, 0, v21, s18
    dd 0x981380c1    ; 03748: s_cselect_b32 s19, -1, 0
    dd 0xbf0c8e23    ; 0374c: s_bitcmp0_b32 s35, 14
    dd 0xbf8700b1    ; 03750: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_1)
    dd 0xcf41015d, 0x0063015e, 0x5e00645d    ; 03754: v_dual_add_nc_u32 v93, v93, v99 :: v_dual_add_nc_u32 v94, v94, v100
    dd 0x981480c1    ; 03760: s_cselect_b32 s20, -1, 0
    dd 0xbf0c8d23    ; 03764: s_bitcmp0_b32 s35, 13
    dd 0xd655004d, 0x0536b35d    ; 03768: v_add3_u32 v77, v93, v89, v77
    dd 0xbf870132    ; 03770: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0xd6550051, 0x0546b55e    ; 03774: v_add3_u32 v81, v94, v90, v81
    dd 0x981580c1    ; 0377c: s_cselect_b32 s21, -1, 0
    dd 0xbf0c8c23    ; 03780: s_bitcmp0_b32 s35, 12
    dd 0xd655004d, 0x056eaf4d    ; 03784: v_add3_u32 v77, v77, v87, v91
    dd 0xbf870132    ; 0378c: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0xd6550051, 0x0572b151    ; 03790: v_add3_u32 v81, v81, v88, v92
    dd 0x981680c1    ; 03798: s_cselect_b32 s22, -1, 0
    dd 0xbf0c8b23    ; 0379c: s_bitcmp0_b32 s35, 11
    dd 0xd655004d, 0x0586bf4d    ; 037a0: v_add3_u32 v77, v77, v95, v97
    dd 0xbf870002    ; 037a8: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd6550051, 0x058ac151    ; 037ac: v_add3_u32 v81, v81, v96, v98
    dd 0x981780c1    ; 037b4: s_cselect_b32 s23, -1, 0
    dd 0xbf0c8a23    ; 037b8: s_bitcmp0_b32 s35, 10
    dd 0xbfc00014    ; 037bc: s_wait_loadcnt 0x14
    dd 0xcf249080, 0x17100080, 0x58171157    ; 037c0: v_dual_cndmask_b32 v87, 0, v16, s23 :: v_dual_cndmask_b32 v88, 0, v17, s23
    dd 0xbe9800ff, 0x00ff00ff    ; 037cc: s_mov_b32 s24, 0xff00ff
    dd 0xbf870009    ; 037d4: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf252080, 0x17120018, 0x5a404d59    ; 037d8: v_dual_cndmask_b32 v89, 0, v18, s23 :: v_dual_bitop2_b32 v90, s24, v77 bitop3:0x40
    dd 0x329a9a88    ; 037e4: v_lshrrev_b32_e32 v77, 8, v77
    dd 0x36b6a2ff, 0x00ff00ff    ; 037e8: v_and_b32_e32 v91, 0xff00ff, v81
    dd 0x32a2a288    ; 037f0: v_lshrrev_b32_e32 v81, 8, v81
    dd 0x981780c1    ; 037f4: s_cselect_b32 s23, -1, 0
    dd 0xbf0c8923    ; 037f8: s_bitcmp0_b32 s35, 9
    dd 0xcf249080, 0x170c0080, 0x5d170d5c    ; 037fc: v_dual_cndmask_b32 v92, 0, v12, s23 :: v_dual_cndmask_b32 v93, 0, v13, s23
    dd 0xbe9800ff, 0x00ff00ff    ; 03808: s_mov_b32 s24, 0xff00ff
    dd 0xbf870009    ; 03810: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf252080, 0x170e0018, 0x4d404d5e    ; 03814: v_dual_cndmask_b32 v94, 0, v14, s23 :: v_dual_bitop2_b32 v77, s24, v77 bitop3:0x40
    dd 0x36a2a2ff, 0x00ff00ff    ; 03820: v_and_b32_e32 v81, 0xff00ff, v81
    dd 0x981780c1    ; 03828: s_cselect_b32 s23, -1, 0
    dd 0xbf0c8823    ; 0382c: s_bitcmp0_b32 s35, 8
    dd 0xcf249080, 0x17080080, 0x6017095f    ; 03830: v_dual_cndmask_b32 v95, 0, v8, s23 :: v_dual_cndmask_b32 v96, 0, v9, s23
    dd 0xd5010061, 0x005e1480    ; 0383c: v_cndmask_b32_e64 v97, 0, v10, s23
    dd 0x981780c1    ; 03844: s_cselect_b32 s23, -1, 0
    dd 0xbf0c8f2b    ; 03848: s_bitcmp0_b32 s43, 15
    dd 0xcf249080, 0x17040080, 0x63170562    ; 0384c: v_dual_cndmask_b32 v98, 0, v4, s23 :: v_dual_cndmask_b32 v99, 0, v5, s23
    dd 0xd5010064, 0x005e0c80    ; 03858: v_cndmask_b32_e64 v100, 0, v6, s23
    dd 0x981780c1    ; 03860: s_cselect_b32 s23, -1, 0
    dd 0xbf0c8e2b    ; 03864: s_bitcmp0_b32 s43, 14
    dd 0xbf870112    ; 03868: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcf41015f, 0x00620160, 0x6000635f    ; 0386c: v_dual_add_nc_u32 v95, v95, v98 :: v_dual_add_nc_u32 v96, v96, v99
    dd 0x4ac2c961    ; 03878: v_add_nc_u32_e32 v97, v97, v100
    dd 0x981880c1    ; 0387c: s_cselect_b32 s24, -1, 0
    dd 0xbf0c8d2b    ; 03880: s_bitcmp0_b32 s43, 13
    dd 0xbf870002    ; 03884: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd6550057, 0x055eb95f    ; 03888: v_add3_u32 v87, v95, v92, v87
    dd 0xd6550058, 0x0562bb60    ; 03890: v_add3_u32 v88, v96, v93, v88
    dd 0xd6550059, 0x0566bd61    ; 03898: v_add3_u32 v89, v97, v94, v89
    dd 0x981980c1    ; 038a0: s_cselect_b32 s25, -1, 0
    dd 0xbf0c8c2b    ; 038a4: s_bitcmp0_b32 s43, 12
    dd 0x981a80c1    ; 038a8: s_cselect_b32 s26, -1, 0
    dd 0xbf0c8b2b    ; 038ac: s_bitcmp0_b32 s43, 11
    dd 0x981b80c1    ; 038b0: s_cselect_b32 s27, -1, 0
    dd 0xbf0c8a2b    ; 038b4: s_bitcmp0_b32 s43, 10
    dd 0xcf249080, 0x1b100080, 0x5d1b115c    ; 038b8: v_dual_cndmask_b32 v92, 0, v16, s27 :: v_dual_cndmask_b32 v93, 0, v17, s27
    dd 0xd501005e, 0x006e2480    ; 038c4: v_cndmask_b32_e64 v94, 0, v18, s27
    dd 0x981b80c1    ; 038cc: s_cselect_b32 s27, -1, 0
    dd 0xbf0c892b    ; 038d0: s_bitcmp0_b32 s43, 9
    dd 0xcf249080, 0x1b0c0080, 0x601b0d5f    ; 038d4: v_dual_cndmask_b32 v95, 0, v12, s27 :: v_dual_cndmask_b32 v96, 0, v13, s27
    dd 0xd5010061, 0x006e1c80    ; 038e0: v_cndmask_b32_e64 v97, 0, v14, s27
    dd 0x981b80c1    ; 038e8: s_cselect_b32 s27, -1, 0
    dd 0xbf0c882b    ; 038ec: s_bitcmp0_b32 s43, 8
    dd 0xcf249080, 0x1b080080, 0x631b0962    ; 038f0: v_dual_cndmask_b32 v98, 0, v8, s27 :: v_dual_cndmask_b32 v99, 0, v9, s27
    dd 0xd5010064, 0x006e1480    ; 038fc: v_cndmask_b32_e64 v100, 0, v10, s27
    dd 0x981b80c1    ; 03904: s_cselect_b32 s27, -1, 0
    dd 0xbf0c9723    ; 03908: s_bitcmp0_b32 s35, 23
    dd 0xcf249080, 0x1b040080, 0x661b0565    ; 0390c: v_dual_cndmask_b32 v101, 0, v4, s27 :: v_dual_cndmask_b32 v102, 0, v5, s27
    dd 0xd5010067, 0x006e0c80    ; 03918: v_cndmask_b32_e64 v103, 0, v6, s27
    dd 0x981b80c1    ; 03920: s_cselect_b32 s27, -1, 0
    dd 0xbf0c9623    ; 03924: s_bitcmp0_b32 s35, 22
    dd 0xbf870112    ; 03928: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcf410162, 0x00650163, 0x63006662    ; 0392c: v_dual_add_nc_u32 v98, v98, v101 :: v_dual_add_nc_u32 v99, v99, v102
    dd 0x4ac8cf64    ; 03938: v_add_nc_u32_e32 v100, v100, v103
    dd 0x981c80c1    ; 0393c: s_cselect_b32 s28, -1, 0
    dd 0xbf0c9523    ; 03940: s_bitcmp0_b32 s35, 21
    dd 0xbf870002    ; 03944: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd655005c, 0x0572bf62    ; 03948: v_add3_u32 v92, v98, v95, v92
    dd 0xd655005d, 0x0576c163    ; 03950: v_add3_u32 v93, v99, v96, v93
    dd 0xd655005e, 0x057ac364    ; 03958: v_add3_u32 v94, v100, v97, v94
    dd 0x981d80c1    ; 03960: s_cselect_b32 s29, -1, 0
    dd 0xbf0c9423    ; 03964: s_bitcmp0_b32 s35, 20
    dd 0x981e80c1    ; 03968: s_cselect_b32 s30, -1, 0
    dd 0xbf0c9323    ; 0396c: s_bitcmp0_b32 s35, 19
    dd 0x981f80c1    ; 03970: s_cselect_b32 s31, -1, 0
    dd 0xbf0c9223    ; 03974: s_bitcmp0_b32 s35, 18
    dd 0x982180c1    ; 03978: s_cselect_b32 s33, -1, 0
    dd 0xbf0c9123    ; 0397c: s_bitcmp0_b32 s35, 17
    dd 0x982280c1    ; 03980: s_cselect_b32 s34, -1, 0
    dd 0xbf0c9023    ; 03984: s_bitcmp0_b32 s35, 16
    dd 0x982380c1    ; 03988: s_cselect_b32 s35, -1, 0
    dd 0xbf0c972b    ; 0398c: s_bitcmp0_b32 s43, 23
    dd 0x982480c1    ; 03990: s_cselect_b32 s36, -1, 0
    dd 0xbf0c962b    ; 03994: s_bitcmp0_b32 s43, 22
    dd 0x982580c1    ; 03998: s_cselect_b32 s37, -1, 0
    dd 0xbf0c952b    ; 0399c: s_bitcmp0_b32 s43, 21
    dd 0x982680c1    ; 039a0: s_cselect_b32 s38, -1, 0
    dd 0xbf0c942b    ; 039a4: s_bitcmp0_b32 s43, 20
    dd 0x982780c1    ; 039a8: s_cselect_b32 s39, -1, 0
    dd 0xbf0c932b    ; 039ac: s_bitcmp0_b32 s43, 19
    dd 0x982880c1    ; 039b0: s_cselect_b32 s40, -1, 0
    dd 0xbf0c922b    ; 039b4: s_bitcmp0_b32 s43, 18
    dd 0x982980c1    ; 039b8: s_cselect_b32 s41, -1, 0
    dd 0xbf0c912b    ; 039bc: s_bitcmp0_b32 s43, 17
    dd 0x982a80c1    ; 039c0: s_cselect_b32 s42, -1, 0
    dd 0xbf0c902b    ; 039c4: s_bitcmp0_b32 s43, 16
    dd 0x982b80c1    ; 039c8: s_cselect_b32 s43, -1, 0
    dd 0xbfc00013    ; 039cc: s_wait_loadcnt 0x13
    dd 0xd501005f, 0x005a4c80    ; 039d0: v_cndmask_b32_e64 v95, 0, v38, s22
    dd 0xbfc00012    ; 039d8: s_wait_loadcnt 0x12
    dd 0xd5010060, 0x00565480    ; 039dc: v_cndmask_b32_e64 v96, 0, v42, s21
    dd 0xbfc00011    ; 039e4: s_wait_loadcnt 0x11
    dd 0xd5010061, 0x00525c80    ; 039e8: v_cndmask_b32_e64 v97, 0, v46, s20
    dd 0xbfc00010    ; 039f0: s_wait_loadcnt 0x10
    dd 0xcf249080, 0x13320080, 0x32173262    ; 039f4: v_dual_cndmask_b32 v98, 0, v50, s19 :: v_dual_cndmask_b32 v50, 0, v50, s23
    dd 0xd501002e, 0x00625c80    ; 03a00: v_cndmask_b32_e64 v46, 0, v46, s24
    dd 0xd501002a, 0x00665480    ; 03a08: v_cndmask_b32_e64 v42, 0, v42, s25
    dd 0xd5010026, 0x006a4c80    ; 03a10: v_cndmask_b32_e64 v38, 0, v38, s26
    dd 0xbfc0000b    ; 03a18: s_wait_loadcnt 0xb
    dd 0xd5010063, 0x007a8c80    ; 03a1c: v_cndmask_b32_e64 v99, 0, v70, s30
    dd 0xbfc0000a    ; 03a24: s_wait_loadcnt 0xa
    dd 0xd5010064, 0x00769480    ; 03a28: v_cndmask_b32_e64 v100, 0, v74, s29
    dd 0xbfc00009    ; 03a30: s_wait_loadcnt 0x9
    dd 0xd5010065, 0x00729c80    ; 03a34: v_cndmask_b32_e64 v101, 0, v78, s28
    dd 0xbfc00007    ; 03a3c: s_wait_loadcnt 0x7
    dd 0xcf249080, 0x1b520080, 0x67030366    ; 03a40: v_dual_cndmask_b32 v102, 0, v82, s27 :: v_dual_cndmask_b32 v103, 0, v3, s3
    dd 0xbfc00006    ; 03a4c: s_wait_loadcnt 0x6
    dd 0xd5010068, 0x00120e80    ; 03a50: v_cndmask_b32_e64 v104, 0, v7, s4
    dd 0xbfc00005    ; 03a58: s_wait_loadcnt 0x5
    dd 0xd5010069, 0x00161680    ; 03a5c: v_cndmask_b32_e64 v105, 0, v11, s5
    dd 0xbfc00003    ; 03a64: s_wait_loadcnt 0x3
    dd 0xcf249080, 0x06130080, 0x6b07296a    ; 03a68: v_dual_cndmask_b32 v106, 0, v19, s6 :: v_dual_cndmask_b32 v107, 0, v41, s7
    dd 0xbfc00002    ; 03a74: s_wait_loadcnt 0x2
    dd 0xd501006c, 0x00225a80    ; 03a78: v_cndmask_b32_e64 v108, 0, v45, s8
    dd 0xbfc00001    ; 03a80: s_wait_loadcnt 0x1
    dd 0xcf249080, 0x09310080, 0x030b036d    ; 03a84: v_dual_cndmask_b32 v109, 0, v49, s9 :: v_dual_cndmask_b32 v3, 0, v3, s11
    dd 0xbfc00000    ; 03a90: s_wait_loadcnt 0x0
    dd 0xcf249080, 0x0c070080, 0x6e0a3907    ; 03a94: v_dual_cndmask_b32 v7, 0, v7, s12 :: v_dual_cndmask_b32 v110, 0, v57, s10
    dd 0xd501000b, 0x00361680    ; 03aa0: v_cndmask_b32_e64 v11, 0, v11, s13
    dd 0xcf249080, 0x0e130080, 0x290f2913    ; 03aa8: v_dual_cndmask_b32 v19, 0, v19, s14 :: v_dual_cndmask_b32 v41, 0, v41, s15
    dd 0xd501002d, 0x00425a80    ; 03ab4: v_cndmask_b32_e64 v45, 0, v45, s16
    dd 0xd5010031, 0x00466280    ; 03abc: v_cndmask_b32_e64 v49, 0, v49, s17
    dd 0xcf249080, 0x12390080, 0x6f1f4239    ; 03ac4: v_dual_cndmask_b32 v57, 0, v57, s18 :: v_dual_cndmask_b32 v111, 0, v66, s31
    dd 0xd5010070, 0x00867c80    ; 03ad0: v_cndmask_b32_e64 v112, 0, v62, s33
    dd 0xd5010071, 0x008a7480    ; 03ad8: v_cndmask_b32_e64 v113, 0, v58, s34
    dd 0xd5010072, 0x008e6c80    ; 03ae0: v_cndmask_b32_e64 v114, 0, v54, s35
    dd 0xd5010052, 0x0092a480    ; 03ae8: v_cndmask_b32_e64 v82, 0, v82, s36
    dd 0xd501004e, 0x00969c80    ; 03af0: v_cndmask_b32_e64 v78, 0, v78, s37
    dd 0xd501004a, 0x009a9480    ; 03af8: v_cndmask_b32_e64 v74, 0, v74, s38
    dd 0xd5010046, 0x009e8c80    ; 03b00: v_cndmask_b32_e64 v70, 0, v70, s39
    dd 0xd5010042, 0x00a28480    ; 03b08: v_cndmask_b32_e64 v66, 0, v66, s40
    dd 0xd501003e, 0x00a67c80    ; 03b10: v_cndmask_b32_e64 v62, 0, v62, s41
    dd 0xd501003a, 0x00aa7480    ; 03b18: v_cndmask_b32_e64 v58, 0, v58, s42
    dd 0xcf249080, 0x2b360080, 0x73133336    ; 03b20: v_dual_cndmask_b32 v54, 0, v54, s43 :: v_dual_cndmask_b32 v115, 0, v51, s19
    dd 0xd5010074, 0x00525e80    ; 03b2c: v_cndmask_b32_e64 v116, 0, v47, s20
    dd 0xd5010075, 0x00565680    ; 03b34: v_cndmask_b32_e64 v117, 0, v43, s21
    dd 0xd5010076, 0x005a4e80    ; 03b3c: v_cndmask_b32_e64 v118, 0, v39, s22
    dd 0xd5010033, 0x005e6680    ; 03b44: v_cndmask_b32_e64 v51, 0, v51, s23
    dd 0xd501002f, 0x00625e80    ; 03b4c: v_cndmask_b32_e64 v47, 0, v47, s24
    dd 0xd501002b, 0x00665680    ; 03b54: v_cndmask_b32_e64 v43, 0, v43, s25
    dd 0xd5010027, 0x006a4e80    ; 03b5c: v_cndmask_b32_e64 v39, 0, v39, s26
    dd 0xd5010077, 0x006ea680    ; 03b64: v_cndmask_b32_e64 v119, 0, v83, s27
    dd 0xd5010078, 0x00729e80    ; 03b6c: v_cndmask_b32_e64 v120, 0, v79, s28
    dd 0xd5010079, 0x00769680    ; 03b74: v_cndmask_b32_e64 v121, 0, v75, s29
    dd 0xd501007a, 0x007a8e80    ; 03b7c: v_cndmask_b32_e64 v122, 0, v71, s30
    dd 0xd501007b, 0x007e8680    ; 03b84: v_cndmask_b32_e64 v123, 0, v67, s31
    dd 0xd501007c, 0x00867e80    ; 03b8c: v_cndmask_b32_e64 v124, 0, v63, s33
    dd 0xd501007d, 0x008a7680    ; 03b94: v_cndmask_b32_e64 v125, 0, v59, s34
    dd 0xd501007e, 0x008e6e80    ; 03b9c: v_cndmask_b32_e64 v126, 0, v55, s35
    dd 0xd5010053, 0x0092a680    ; 03ba4: v_cndmask_b32_e64 v83, 0, v83, s36
    dd 0xd501004f, 0x00969e80    ; 03bac: v_cndmask_b32_e64 v79, 0, v79, s37
    dd 0xd501004b, 0x009a9680    ; 03bb4: v_cndmask_b32_e64 v75, 0, v75, s38
    dd 0xd5010047, 0x009e8e80    ; 03bbc: v_cndmask_b32_e64 v71, 0, v71, s39
    dd 0xd5010043, 0x00a28680    ; 03bc4: v_cndmask_b32_e64 v67, 0, v67, s40
    dd 0xd501003f, 0x00a67e80    ; 03bcc: v_cndmask_b32_e64 v63, 0, v63, s41
    dd 0xd501003b, 0x00aa7680    ; 03bd4: v_cndmask_b32_e64 v59, 0, v59, s42
    dd 0xcf249080, 0x2b370080, 0x7f133437    ; 03bdc: v_dual_cndmask_b32 v55, 0, v55, s43 :: v_dual_cndmask_b32 v127, 0, v52, s19
    dd 0xd5010080, 0x00526080    ; 03be8: v_cndmask_b32_e64 v128, 0, v48, s20
    dd 0xd5010081, 0x00565880    ; 03bf0: v_cndmask_b32_e64 v129, 0, v44, s21
    dd 0xd5010082, 0x005a5080    ; 03bf8: v_cndmask_b32_e64 v130, 0, v40, s22
    dd 0xd5010034, 0x005e6880    ; 03c00: v_cndmask_b32_e64 v52, 0, v52, s23
    dd 0xd5010030, 0x00626080    ; 03c08: v_cndmask_b32_e64 v48, 0, v48, s24
    dd 0xd501002c, 0x00665880    ; 03c10: v_cndmask_b32_e64 v44, 0, v44, s25
    dd 0xd5010028, 0x006a5080    ; 03c18: v_cndmask_b32_e64 v40, 0, v40, s26
    dd 0xd5010083, 0x006ea880    ; 03c20: v_cndmask_b32_e64 v131, 0, v84, s27
    dd 0xd5010084, 0x0072a080    ; 03c28: v_cndmask_b32_e64 v132, 0, v80, s28
    dd 0xd5010085, 0x00769880    ; 03c30: v_cndmask_b32_e64 v133, 0, v76, s29
    dd 0xd5010086, 0x007a9080    ; 03c38: v_cndmask_b32_e64 v134, 0, v72, s30
    dd 0xd5010087, 0x007e8880    ; 03c40: v_cndmask_b32_e64 v135, 0, v68, s31
    dd 0xd5010088, 0x00868080    ; 03c48: v_cndmask_b32_e64 v136, 0, v64, s33
    dd 0xd5010089, 0x008a7880    ; 03c50: v_cndmask_b32_e64 v137, 0, v60, s34
    dd 0xd501008a, 0x008e7080    ; 03c58: v_cndmask_b32_e64 v138, 0, v56, s35
    dd 0xd5010054, 0x0092a880    ; 03c60: v_cndmask_b32_e64 v84, 0, v84, s36
    dd 0xd5010050, 0x0096a080    ; 03c68: v_cndmask_b32_e64 v80, 0, v80, s37
    dd 0xd501004c, 0x009a9880    ; 03c70: v_cndmask_b32_e64 v76, 0, v76, s38
    dd 0xd5010048, 0x009e9080    ; 03c78: v_cndmask_b32_e64 v72, 0, v72, s39
    dd 0xd5010044, 0x00a28880    ; 03c80: v_cndmask_b32_e64 v68, 0, v68, s40
    dd 0xd5010040, 0x00a68080    ; 03c88: v_cndmask_b32_e64 v64, 0, v64, s41
    dd 0xd501003c, 0x00aa7880    ; 03c90: v_cndmask_b32_e64 v60, 0, v60, s42
    dd 0xcf250080, 0x2b380168, 0x67006738    ; 03c98: v_dual_cndmask_b32 v56, 0, v56, s43 :: v_dual_add_nc_u32 v103, v104, v103
    dd 0x4a060707    ; 03ca4: v_add_nc_u32_e32 v3, v7, v3
    dd 0xd6550007, 0x0582bf57    ; 03ca8: v_add3_u32 v7, v87, v95, v96
    dd 0xd6550026, 0x04aa4d5c    ; 03cb0: v_add3_u32 v38, v92, v38, v42
    dd 0x4a54e571    ; 03cb8: v_add_nc_u32_e32 v42, v113, v114
    dd 0x4a6c6d3a    ; 03cbc: v_add_nc_u32_e32 v54, v58, v54
    dd 0xd655003a, 0x05d6ed58    ; 03cc0: v_add3_u32 v58, v88, v118, v117
    dd 0xd6550027, 0x04ae4f5d    ; 03cc8: v_add3_u32 v39, v93, v39, v43
    dd 0xcf41017d, 0x007e013b, 0x3700372b    ; 03cd0: v_dual_add_nc_u32 v43, v125, v126 :: v_dual_add_nc_u32 v55, v59, v55
    dd 0xd655003b, 0x06070559    ; 03cdc: v_add3_u32 v59, v89, v130, v129
    dd 0xd6550028, 0x04b2515e    ; 03ce4: v_add3_u32 v40, v94, v40, v44
    dd 0xcf410189, 0x008a013c, 0x3800382c    ; 03cec: v_dual_add_nc_u32 v44, v137, v138 :: v_dual_add_nc_u32 v56, v60, v56
    dd 0xd655003c, 0x05aad367    ; 03cf8: v_add3_u32 v60, v103, v105, v106
    dd 0xd6550003, 0x044e1703    ; 03d00: v_add3_u32 v3, v3, v11, v19
    dd 0xd6550007, 0x058ac307    ; 03d08: v_add3_u32 v7, v7, v97, v98
    dd 0xd655000b, 0x04ca5d26    ; 03d10: v_add3_u32 v11, v38, v46, v50
    dd 0xd6550013, 0x05bee12a    ; 03d18: v_add3_u32 v19, v42, v112, v111
    dd 0xd6550026, 0x050a7d36    ; 03d20: v_add3_u32 v38, v54, v62, v66
    dd 0xd655002a, 0x05cee93a    ; 03d28: v_add3_u32 v42, v58, v116, v115
    dd 0xd6550027, 0x04ce5f27    ; 03d30: v_add3_u32 v39, v39, v47, v51
    dd 0xd655002b, 0x05eef92b    ; 03d38: v_add3_u32 v43, v43, v124, v123
    dd 0xd655002e, 0x050e7f37    ; 03d40: v_add3_u32 v46, v55, v63, v67
    dd 0xd655002f, 0x05ff013b    ; 03d48: v_add3_u32 v47, v59, v128, v127
    dd 0xd6550028, 0x04d26128    ; 03d50: v_add3_u32 v40, v40, v48, v52
    dd 0xd655002c, 0x061f112c    ; 03d58: v_add3_u32 v44, v44, v136, v135
    dd 0xd6550030, 0x05128138    ; 03d60: v_add3_u32 v48, v56, v64, v68
    dd 0xd6550032, 0x05b2d73c    ; 03d68: v_add3_u32 v50, v60, v107, v108
    dd 0xd6550003, 0x04b65303    ; 03d70: v_add3_u32 v3, v3, v41, v45
    dd 0x365216ff, 0x00ff00ff    ; 03d78: v_and_b32_e32 v41, 0xff00ff, v11
    dd 0x32161688    ; 03d80: v_lshrrev_b32_e32 v11, 8, v11
    dd 0x365a0eff, 0x00ff00ff    ; 03d84: v_and_b32_e32 v45, 0xff00ff, v7
    dd 0x320e0e88    ; 03d8c: v_lshrrev_b32_e32 v7, 8, v7
    dd 0xd6550013, 0x0592c713    ; 03d90: v_add3_u32 v19, v19, v99, v100
    dd 0xd6550026, 0x052a8d26    ; 03d98: v_add3_u32 v38, v38, v70, v74
    dd 0x36664eff, 0x00ff00ff    ; 03da0: v_and_b32_e32 v51, 0xff00ff, v39
    dd 0xbe8300ff, 0x00ff00ff    ; 03da8: s_mov_b32 s3, 0xff00ff
    dd 0xbf870009    ; 03db0: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf552088, 0x00270003, 0x34402a27    ; 03db4: v_dual_lshrrev_b32 v39, 8, v39 :: v_dual_bitop2_b32 v52, s3, v42 bitop3:0x40
    dd 0x32545488    ; 03dc0: v_lshrrev_b32_e32 v42, 8, v42
    dd 0xd655002b, 0x05e6f52b    ; 03dc4: v_add3_u32 v43, v43, v122, v121
    dd 0xd655002e, 0x052e8f2e    ; 03dcc: v_add3_u32 v46, v46, v71, v75
    dd 0x366c50ff, 0x00ff00ff    ; 03dd4: v_and_b32_e32 v54, 0xff00ff, v40
    dd 0xbe8300ff, 0x00ff00ff    ; 03ddc: s_mov_b32 s3, 0xff00ff
    dd 0xbf870009    ; 03de4: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf552088, 0x00280003, 0x37402f28    ; 03de8: v_dual_lshrrev_b32 v40, 8, v40 :: v_dual_bitop2_b32 v55, s3, v47 bitop3:0x40
    dd 0x325e5e88    ; 03df4: v_lshrrev_b32_e32 v47, 8, v47
    dd 0xd655002c, 0x06170d2c    ; 03df8: v_add3_u32 v44, v44, v134, v133
    dd 0xd6550030, 0x05329130    ; 03e00: v_add3_u32 v48, v48, v72, v76
    dd 0xd6550032, 0x05badb32    ; 03e08: v_add3_u32 v50, v50, v109, v110
    dd 0xd6550003, 0x04e66303    ; 03e10: v_add3_u32 v3, v3, v49, v57
    dd 0x361616ff, 0x00ff00ff    ; 03e18: v_and_b32_e32 v11, 0xff00ff, v11
    dd 0x360e0eff, 0x00ff00ff    ; 03e20: v_and_b32_e32 v7, 0xff00ff, v7
    dd 0xd6550013, 0x059acb13    ; 03e28: v_add3_u32 v19, v19, v101, v102
    dd 0xd6550026, 0x054a9d26    ; 03e30: v_add3_u32 v38, v38, v78, v82
    dd 0x364e4eff, 0x00ff00ff    ; 03e38: v_and_b32_e32 v39, 0xff00ff, v39
    dd 0x365454ff, 0x00ff00ff    ; 03e40: v_and_b32_e32 v42, 0xff00ff, v42
    dd 0xd655002b, 0x05def12b    ; 03e48: v_add3_u32 v43, v43, v120, v119
    dd 0xd655002e, 0x054e9f2e    ; 03e50: v_add3_u32 v46, v46, v79, v83
    dd 0x365050ff, 0x00ff00ff    ; 03e58: v_and_b32_e32 v40, 0xff00ff, v40
    dd 0x365e5eff, 0x00ff00ff    ; 03e60: v_and_b32_e32 v47, 0xff00ff, v47
    dd 0xd655002c, 0x060f092c    ; 03e68: v_add3_u32 v44, v44, v132, v131
    dd 0xd6550030, 0x0552a130    ; 03e70: v_add3_u32 v48, v48, v80, v84
    dd 0x366206ff, 0x00ff00ff    ; 03e78: v_and_b32_e32 v49, 0xff00ff, v3
    dd 0xbe8300ff, 0x00ff00ff    ; 03e80: s_mov_b32 s3, 0xff00ff
    dd 0xbf8704c9    ; 03e88: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_3) | instid1(SALU_CYCLE_1)
    dd 0xcf552088, 0x00030003, 0x38403203    ; 03e8c: v_dual_lshrrev_b32 v3, 8, v3 :: v_dual_bitop2_b32 v56, s3, v50 bitop3:0x40
    dd 0x32646488    ; 03e98: v_lshrrev_b32_e32 v50, 8, v50
    dd 0x36724cff, 0x00ff00ff    ; 03e9c: v_and_b32_e32 v57, 0xff00ff, v38
    dd 0xbe8300ff, 0x00ff00ff    ; 03ea4: s_mov_b32 s3, 0xff00ff
    dd 0xcf552088, 0x00260003, 0x3a401326    ; 03eac: v_dual_lshrrev_b32 v38, 8, v38 :: v_dual_bitop2_b32 v58, s3, v19 bitop3:0x40
    dd 0xbe8300ff, 0x00ff00ff    ; 03eb8: s_mov_b32 s3, 0xff00ff
    dd 0xbf8704a9    ; 03ec0: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf552088, 0x00130003, 0x3b402e13    ; 03ec4: v_dual_lshrrev_b32 v19, 8, v19 :: v_dual_bitop2_b32 v59, s3, v46 bitop3:0x40
    dd 0xbe8300ff, 0x00ff00ff    ; 03ed0: s_mov_b32 s3, 0xff00ff
    dd 0xcf552088, 0x002e0003, 0x3c402b2e    ; 03ed8: v_dual_lshrrev_b32 v46, 8, v46 :: v_dual_bitop2_b32 v60, s3, v43 bitop3:0x40
    dd 0xbe8300ff, 0x00ff00ff    ; 03ee4: s_mov_b32 s3, 0xff00ff
    dd 0xbf8704c9    ; 03eec: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_3) | instid1(SALU_CYCLE_1)
    dd 0xcf552088, 0x002b0003, 0x3e40302b    ; 03ef0: v_dual_lshrrev_b32 v43, 8, v43 :: v_dual_bitop2_b32 v62, s3, v48 bitop3:0x40
    dd 0x32606088    ; 03efc: v_lshrrev_b32_e32 v48, 8, v48
    dd 0x367e58ff, 0x00ff00ff    ; 03f00: v_and_b32_e32 v63, 0xff00ff, v44
    dd 0xbe8300ff, 0x00ff00ff    ; 03f08: s_mov_b32 s3, 0xff00ff
    dd 0xcf552088, 0x002c0003, 0x0340032c    ; 03f10: v_dual_lshrrev_b32 v44, 8, v44 :: v_dual_bitop2_b32 v3, s3, v3 bitop3:0x40
    dd 0x366464ff, 0x00ff00ff    ; 03f1c: v_and_b32_e32 v50, 0xff00ff, v50
    dd 0xd6550029, 0x04c65339    ; 03f24: v_add3_u32 v41, v57, v41, v49
    dd 0x364c4cff, 0x00ff00ff    ; 03f2c: v_and_b32_e32 v38, 0xff00ff, v38
    dd 0xd655002d, 0x04e25b3a    ; 03f34: v_add3_u32 v45, v58, v45, v56
    dd 0x362626ff, 0x00ff00ff    ; 03f3c: v_and_b32_e32 v19, 0xff00ff, v19
    dd 0xd6550031, 0x04eeb533    ; 03f44: v_add3_u32 v49, v51, v90, v59
    dd 0x365c5cff, 0x00ff00ff    ; 03f4c: v_and_b32_e32 v46, 0xff00ff, v46
    dd 0xd6550033, 0x04f2ab34    ; 03f54: v_add3_u32 v51, v52, v85, v60
    dd 0x365656ff, 0x00ff00ff    ; 03f5c: v_and_b32_e32 v43, 0xff00ff, v43
    dd 0xd6550034, 0x04fab736    ; 03f64: v_add3_u32 v52, v54, v91, v62
    dd 0x366060ff, 0x00ff00ff    ; 03f6c: v_and_b32_e32 v48, 0xff00ff, v48
    dd 0xd6550036, 0x04fead37    ; 03f74: v_add3_u32 v54, v55, v86, v63
    dd 0x365858ff, 0x00ff00ff    ; 03f7c: v_and_b32_e32 v44, 0xff00ff, v44
    dd 0xd6550003, 0x040e1726    ; 03f84: v_add3_u32 v3, v38, v11, v3
    dd 0xd6550007, 0x04ca0f13    ; 03f8c: v_add3_u32 v7, v19, v7, v50
    dd 0xd655000b, 0x04ba9b27    ; 03f94: v_add3_u32 v11, v39, v77, v46
    dd 0xd6550013, 0x04ae6b2a    ; 03f9c: v_add3_u32 v19, v42, v53, v43
    dd 0xd6550027, 0x04c2a328    ; 03fa4: v_add3_u32 v39, v40, v81, v48
    dd 0xd655002b, 0x04b2932f    ; 03fac: v_add3_u32 v43, v47, v73, v44
    dd 0xbe8300ff, 0x000003ff    ; 03fb4: s_mov_b32 s3, 0x3ff
    dd 0xbf8704a9    ; 03fbc: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf552090, 0x00290003, 0x26402928    ; 03fc0: v_dual_lshrrev_b32 v40, 16, v41 :: v_dual_bitop2_b32 v38, s3, v41 bitop3:0x40
    dd 0xbe8300ff, 0x000003ff    ; 03fcc: s_mov_b32 s3, 0x3ff
    dd 0xcf552090, 0x00310003, 0x2a40312c    ; 03fd4: v_dual_lshrrev_b32 v44, 16, v49 :: v_dual_bitop2_b32 v42, s3, v49 bitop3:0x40
    dd 0xbe8300ff, 0x000003ff    ; 03fe0: s_mov_b32 s3, 0x3ff
    dd 0xbf8704b9    ; 03fe8: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf552090, 0x00340003, 0x2e40342f    ; 03fec: v_dual_lshrrev_b32 v47, 16, v52 :: v_dual_bitop2_b32 v46, s3, v52 bitop3:0x40
    dd 0x36605aff, 0x000003ff    ; 03ff8: v_and_b32_e32 v48, 0x3ff, v45
    dd 0xbe8300ff, 0x000003ff    ; 04000: s_mov_b32 s3, 0x3ff
    dd 0xcf552090, 0x002d0003, 0x3240332d    ; 04008: v_dual_lshrrev_b32 v45, 16, v45 :: v_dual_bitop2_b32 v50, s3, v51 bitop3:0x40
    dd 0xbe8300ff, 0x000003ff    ; 04014: s_mov_b32 s3, 0x3ff
    dd 0xbf8704b9    ; 0401c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf552090, 0x00330003, 0x35403633    ; 04020: v_dual_lshrrev_b32 v51, 16, v51 :: v_dual_bitop2_b32 v53, s3, v54 bitop3:0x40
    dd 0x326c6c90    ; 0402c: v_lshrrev_b32_e32 v54, 16, v54
    dd 0xbe8300ff, 0x000003ff    ; 04030: s_mov_b32 s3, 0x3ff
    dd 0xcf41208f, 0x00260003, 0x38400337    ; 04038: v_dual_add_nc_u32 v55, 15, v38 :: v_dual_bitop2_b32 v56, s3, v3 bitop3:0x40
    dd 0xcf41508f, 0x00280090, 0x3a000339    ; 04044: v_dual_add_nc_u32 v57, 15, v40 :: v_dual_lshrrev_b32 v58, 16, v3
    dd 0xbe8300ff, 0x000003ff    ; 04050: s_mov_b32 s3, 0x3ff
    dd 0xbf8704b9    ; 04058: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf41208f, 0x002a0003, 0x3c400b3b    ; 0405c: v_dual_add_nc_u32 v59, 15, v42 :: v_dual_bitop2_b32 v60, s3, v11 bitop3:0x40
    dd 0xcf41508f, 0x002c0090, 0x3f000b3e    ; 04068: v_dual_add_nc_u32 v62, 15, v44 :: v_dual_lshrrev_b32 v63, 16, v11
    dd 0xbe8300ff, 0x000003ff    ; 04074: s_mov_b32 s3, 0x3ff
    dd 0xcf41208f, 0x002e0003, 0x42402740    ; 0407c: v_dual_add_nc_u32 v64, 15, v46 :: v_dual_bitop2_b32 v66, s3, v39 bitop3:0x40
    dd 0x4a5e5e8f    ; 04088: v_add_nc_u32_e32 v47, 15, v47
    dd 0x32864e90    ; 0408c: v_lshrrev_b32_e32 v67, 16, v39
    dd 0xd6560026, 0x04c12129    ; 04090: v_lshl_or_b32 v38, v41, 16, v48
    dd 0x36880eff, 0x000003ff    ; 04098: v_and_b32_e32 v68, 0x3ff, v7
    dd 0xd6570028, 0x04b5ff29, 0x03ff0000    ; 040a0: v_and_or_b32 v40, v41, 0x3ff0000, v45
    dd 0x320e0e90    ; 040ac: v_lshrrev_b32_e32 v7, 16, v7
    dd 0xd656002a, 0x04c92131    ; 040b0: v_lshl_or_b32 v42, v49, 16, v50
    dd 0x365226ff, 0x000003ff    ; 040b8: v_and_b32_e32 v41, 0x3ff, v19
    dd 0xd657002c, 0x04cdff31, 0x03ff0000    ; 040c0: v_and_or_b32 v44, v49, 0x3ff0000, v51
    dd 0x32262690    ; 040cc: v_lshrrev_b32_e32 v19, 16, v19
    dd 0xd656002e, 0x04d52134    ; 040d0: v_lshl_or_b32 v46, v52, 16, v53
    dd 0x365a56ff, 0x000003ff    ; 040d8: v_and_b32_e32 v45, 0x3ff, v43
    dd 0xd6570030, 0x04d9ff34, 0x03ff0000    ; 040e0: v_and_or_b32 v48, v52, 0x3ff0000, v54
    dd 0x32565690    ; 040ec: v_lshrrev_b32_e32 v43, 16, v43
    dd 0xcf550084, 0x0037008f, 0x33003831    ; 040f0: v_dual_lshrrev_b32 v49, 4, v55 :: v_dual_add_nc_u32 v51, 15, v56
    dd 0xcf550084, 0x0039008f, 0x37003a35    ; 040fc: v_dual_lshrrev_b32 v53, 4, v57 :: v_dual_add_nc_u32 v55, 15, v58
    dd 0xcf550084, 0x003b008f, 0x3b003c39    ; 04108: v_dual_lshrrev_b32 v57, 4, v59 :: v_dual_add_nc_u32 v59, 15, v60
    dd 0xcf550084, 0x003e008f, 0x3f003f3e    ; 04114: v_dual_lshrrev_b32 v62, 4, v62 :: v_dual_add_nc_u32 v63, 15, v63
    dd 0xcf550084, 0x0040008f, 0x42004240    ; 04120: v_dual_lshrrev_b32 v64, 4, v64 :: v_dual_add_nc_u32 v66, 15, v66
    dd 0x328c5e84    ; 0412c: v_lshrrev_b32_e32 v70, 4, v47
    dd 0x4a5e868f    ; 04130: v_add_nc_u32_e32 v47, 15, v67
    dd 0xd6560032, 0x05112103    ; 04134: v_lshl_or_b32 v50, v3, 16, v68
    dd 0xd6570034, 0x041dff03, 0x03ff0000    ; 0413c: v_and_or_b32 v52, v3, 0x3ff0000, v7
    dd 0xd6560036, 0x04a5210b    ; 04148: v_lshl_or_b32 v54, v11, 16, v41
    dd 0xd6570038, 0x044dff0b, 0x03ff0000    ; 04150: v_and_or_b32 v56, v11, 0x3ff0000, v19
    dd 0xd656003a, 0x04b52127    ; 0415c: v_lshl_or_b32 v58, v39, 16, v45
    dd 0xd657003c, 0x04adff27, 0x03ff0000    ; 04164: v_and_or_b32 v60, v39, 0x3ff0000, v43
    dd 0x32066684    ; 04170: v_lshrrev_b32_e32 v3, 4, v51
    dd 0x320e6e84    ; 04174: v_lshrrev_b32_e32 v7, 4, v55
    dd 0x32167684    ; 04178: v_lshrrev_b32_e32 v11, 4, v59
    dd 0xcf555084, 0x003f0084, 0x27004213    ; 0417c: v_dual_lshrrev_b32 v19, 4, v63 :: v_dual_lshrrev_b32 v39, 4, v66
    dd 0xbf870094    ; 04188: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf550084, 0x002f0103, 0x03003129    ; 0418c: v_dual_lshrrev_b32 v41, 4, v47 :: v_dual_add_nc_u32 v3, v3, v49
    dd 0x4a566b03    ; 04198: v_add_nc_u32_e32 v43, v3, v53
    dd 0xbf870091    ; 0419c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a0e0f2b    ; 041a0: v_add_nc_u32_e32 v7, v43, v7
    dd 0x4a5a7307    ; 041a4: v_add_nc_u32_e32 v45, v7, v57
    dd 0xbf870091    ; 041a8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a16172d    ; 041ac: v_add_nc_u32_e32 v11, v45, v11
    dd 0x4a5e7d0b    ; 041b0: v_add_nc_u32_e32 v47, v11, v62
    dd 0xbf870091    ; 041b4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a26272f    ; 041b8: v_add_nc_u32_e32 v19, v47, v19
    dd 0x4a768113    ; 041bc: v_add_nc_u32_e32 v59, v19, v64
    dd 0xbf870091    ; 041c0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a7c4f3b    ; 041c4: v_add_nc_u32_e32 v62, v59, v39
    dd 0xd6550027, 0x04a68d3e    ; 041c8: v_add3_u32 v39, v62, v70, v41
    dd 0xbf870091    ; 041d0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a524efa, 0xff091127    ; 041d4: v_add_nc_u32_dpp v41, v39, v39 row_shr:1 row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0x4a5252fa, 0xff091229    ; 041dc: v_add_nc_u32_dpp v41, v41, v41 row_shr:2 row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0xbf870091    ; 041e4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a5252fa, 0xff091429    ; 041e8: v_add_nc_u32_dpp v41, v41, v41 row_shr:4 row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0x4a5252fa, 0xff091829    ; 041f0: v_add_nc_u32_dpp v41, v41, v41 row_shr:8 row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0xbf870091    ; 041f8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd7600003, 0x02011f29    ; 041fc: v_readlane_b32 s3, v41, 15
    dd 0xd5010033, 0x01a80680    ; 04204: v_cndmask_b32_e64 v51, 0, s3, vcc_lo
    dd 0xbf870091    ; 0420c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a526729    ; 04210: v_add_nc_u32_e32 v41, v41, v51
    dd 0x4c4e4f29    ; 04214: v_sub_nc_u32_e32 v39, v41, v39
    dd 0xd7600003, 0x02013f29    ; 04218: v_readlane_b32 s3, v41, 31
    dd 0xbf870002    ; 04220: s_delay_alu instid0(VALU_DEP_2)
    dd 0xcf410127, 0x00310127, 0x29000333    ; 04224: v_dual_add_nc_u32 v51, v39, v49 :: v_dual_add_nc_u32 v41, v39, v3
    dd 0x4a6a5727    ; 04230: v_add_nc_u32_e32 v53, v39, v43
    dd 0xcf410127, 0x00070127, 0x37002d2b    ; 04234: v_dual_add_nc_u32 v43, v39, v7 :: v_dual_add_nc_u32 v55, v39, v45
    dd 0xbf882f9f    ; 04240: s_wait_alu depctr_va_vdst(2)
    dd 0xd938e0c0, 0x0032263d    ; 04244: ds_store_2addr_b64 v61, v[38:39], v[50:51] offset0:192 offset1:224
    dd 0x4a5a1727    ; 0424c: v_add_nc_u32_e32 v45, v39, v11
    dd 0xbf882f9f    ; 04250: s_wait_alu depctr_va_vdst(2)
    dd 0xd9382000, 0x00342841    ; 04254: ds_store_2addr_b64 v65, v[40:41], v[52:53] offset1:32
    dd 0x4a725f27    ; 0425c: v_add_nc_u32_e32 v57, v39, v47
    dd 0xbf882f9f    ; 04260: s_wait_alu depctr_va_vdst(2)
    dd 0xd9386040, 0x00362a41    ; 04264: ds_store_2addr_b64 v65, v[42:43], v[54:55] offset0:64 offset1:96
    dd 0x4a5e2727    ; 0426c: v_add_nc_u32_e32 v47, v39, v19
    dd 0xcf410127, 0x003b0127, 0x31003e3b    ; 04270: v_dual_add_nc_u32 v59, v39, v59 :: v_dual_add_nc_u32 v49, v39, v62
    dd 0xbf882f9f    ; 0427c: s_wait_alu depctr_va_vdst(2)
    dd 0xd938a080, 0x00382c41    ; 04280: ds_store_2addr_b64 v65, v[44:45], v[56:57] offset0:128 offset1:160
    dd 0xbf880f9f    ; 04288: s_wait_alu depctr_va_vdst(0)
    dd 0xd938e0c0, 0x003a2e41    ; 0428c: ds_store_2addr_b64 v65, v[46:47], v[58:59] offset0:192 offset1:224
    dd 0xbf88ff83    ; 04294: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a7a8d31    ; 04298: v_add_nc_u32_e32 v61, v49, v70
    dd 0xbf880f9f    ; 0429c: s_wait_alu depctr_va_vdst(0)
    dd 0xd9382000, 0x003c3045    ; 042a0: ds_store_2addr_b64 v69, v[48:49], v[60:61] offset1:32
    dd 0xbfc50000    ; 042a8: s_wait_xcnt 0x0
    dd 0xbe842000    ; 042ac: s_and_saveexec_b32 s4, s0
    dd 0xbf870009    ; 042b0: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8d04047e    ; 042b4: s_xor_b32 s4, exec_lo, s4
    dd 0xbfa50008    ; 042b8: s_cbranch_execz 8
    dd 0xbf068042    ; 042bc: s_cmp_eq_u32 s66, 0
    dd 0x7e060280    ; 042c0: v_mov_b32_e32 v3, 0
    dd 0x980580c1    ; 042c4: s_cselect_b32 s5, -1, 0
    dd 0x7e0e0203    ; 042c8: v_mov_b32_e32 v7, s3
    dd 0x8b2c7e05    ; 042cc: s_and_b32 s44, s5, exec_lo
    dd 0xbf880f9f    ; 042d0: s_wait_alu depctr_va_vdst(0)
    dd 0xd834ba00, 0x00000703    ; 042d4: ds_store_b32 v3, v7 offset:47616
    dd 0x8c7e047e    ; 042dc: s_or_b32 exec_lo, exec_lo, s4
    dd 0xbfa00019    ; 042e0: s_branch 25
    dd 0x8b008f72    ; 042e4: s_and_b32 s0, ttmp6, 15
    dd 0x9301ff72, 0x0004000c    ; 042e8: s_bfe_u32 s1, ttmp6, 0x4000c
    dd 0xbf870499    ; 042f0: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x81018101    ; 042f4: s_add_co_i32 s1, s1, 1
    dd 0x96010175    ; 042f8: s_mul_i32 s1, ttmp9, s1
    dd 0xbf8704b9    ; 042fc: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0x81000100    ; 04300: s_add_co_i32 s0, s0, s1
    dd 0xbf068002    ; 04304: s_cmp_eq_u32 s2, 0
    dd 0x98000075    ; 04308: s_cselect_b32 s0, ttmp9, s0
    dd 0x38000000    ; 0430c: v_or_b32_e32 v0, s0, v0
    dd 0xbe80007e    ; 04310: s_mov_b32 s0, exec_lo
    dd 0xbf870001    ; 04314: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d940080    ; 04318: v_cmpx_eq_u32_e32 0, v0
    dd 0xbfa5210e    ; 0431c: s_cbranch_execz 8462
    dd 0xca100080, 0x000000c1    ; 04320: v_dual_mov_b32 v0, 0 :: v_dual_mov_b32 v1, -1
    dd 0xbf880f9f    ; 04328: s_wait_alu depctr_va_vdst(0)
    dd 0xee068040, 0x00800000, 0x00000000    ; 0432c: global_store_b32 v0, v1, s[64:65]
    dd 0xbfb60003    ; 04338: s_sendmsg sendmsg(MSG_DEALLOC_VGPRS)
    dd 0xbfb00000    ; 0433c: s_endpgm
    dd 0xbeae00c1    ; 04340: s_mov_b32 s46, -1
    dd 0xbeac0080    ; 04344: s_mov_b32 s44, 0
    dd 0x8b6a2e7e    ; 04348: s_and_b32 vcc_lo, exec_lo, s46
    dd 0xbfa30261    ; 0434c: s_cbranch_vccz 609
    dd 0xbf88ff83    ; 04350: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf850007    ; 04354: s_clause 0x7
    dd 0xee05007c, 0x00000003, 0x000a8024    ; 04358: global_load_b32 v3, v[36:37], off offset:2688
    dd 0xee05007c, 0x00000007, 0x00090024    ; 04364: global_load_b32 v7, v[36:37], off offset:2304
    dd 0xee05007c, 0x0000000b, 0x00078024    ; 04370: global_load_b32 v11, v[36:37], off offset:1920
    dd 0xee05007c, 0x00000013, 0x00060024    ; 0437c: global_load_b32 v19, v[36:37], off offset:1536
    dd 0xee05007c, 0x00000026, 0x00048024    ; 04388: global_load_b32 v38, v[36:37], off offset:1152
    dd 0xee05007c, 0x00000027, 0x00030024    ; 04394: global_load_b32 v39, v[36:37], off offset:768
    dd 0xee05007c, 0x00000028, 0x00018024    ; 043a0: global_load_b32 v40, v[36:37], off offset:384
    dd 0xee05007c, 0x00000029, 0x00000024    ; 043ac: global_load_b32 v41, v[36:37], off
    dd 0x7c92008f    ; 043b8: v_cmp_lt_u32_e32 vcc_lo, 15, v0
    dd 0xbfc50000    ; 043bc: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 043c0: s_wait_alu depctr_vm_vsrc(0)
    dd 0x30480083    ; 043c4: v_lshlrev_b32_e32 v36, 3, v0
    dd 0x84142dc1    ; 043c8: s_lshl_b32 s20, -1, s45
    dd 0x841542c1    ; 043cc: s_lshl_b32 s21, -1, s66
    dd 0xbf870099    ; 043d0: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xbf0c8715    ; 043d4: s_bitcmp0_b32 s21, 7
    dd 0x4a4a48ff, 0x0000a800    ; 043d8: v_add_nc_u32_e32 v37, 0xa800, v36
    dd 0x4a5448ff, 0x0000b000    ; 043e0: v_add_nc_u32_e32 v42, 0xb000, v36
    dd 0x4a4848ff, 0x0000b800    ; 043e8: v_add_nc_u32_e32 v36, 0xb800, v36
    dd 0x980380c1    ; 043f0: s_cselect_b32 s3, -1, 0
    dd 0xbf0c8615    ; 043f4: s_bitcmp0_b32 s21, 6
    dd 0xbfc0000c    ; 043f8: s_wait_loadcnt 0xc
    dd 0xcf249080, 0x03220080, 0x2c03232b    ; 043fc: v_dual_cndmask_b32 v43, 0, v34, s3 :: v_dual_cndmask_b32 v44, 0, v35, s3
    dd 0x980480c1    ; 04408: s_cselect_b32 s4, -1, 0
    dd 0xbf0c8515    ; 0440c: s_bitcmp0_b32 s21, 5
    dd 0xcf249080, 0x04200080, 0x2e04212d    ; 04410: v_dual_cndmask_b32 v45, 0, v32, s4 :: v_dual_cndmask_b32 v46, 0, v33, s4
    dd 0x980580c1    ; 0441c: s_cselect_b32 s5, -1, 0
    dd 0xbf0c8415    ; 04420: s_bitcmp0_b32 s21, 4
    dd 0xcf249080, 0x051e0080, 0x30051f2f    ; 04424: v_dual_cndmask_b32 v47, 0, v30, s5 :: v_dual_cndmask_b32 v48, 0, v31, s5
    dd 0x980680c1    ; 04430: s_cselect_b32 s6, -1, 0
    dd 0xbf0c8315    ; 04434: s_bitcmp0_b32 s21, 3
    dd 0xcf249080, 0x061c0080, 0x32061d31    ; 04438: v_dual_cndmask_b32 v49, 0, v28, s6 :: v_dual_cndmask_b32 v50, 0, v29, s6
    dd 0x980780c1    ; 04444: s_cselect_b32 s7, -1, 0
    dd 0xbf0c8215    ; 04448: s_bitcmp0_b32 s21, 2
    dd 0xcf249080, 0x071a0080, 0x34071b33    ; 0444c: v_dual_cndmask_b32 v51, 0, v26, s7 :: v_dual_cndmask_b32 v52, 0, v27, s7
    dd 0x980880c1    ; 04458: s_cselect_b32 s8, -1, 0
    dd 0xbf0c8115    ; 0445c: s_bitcmp0_b32 s21, 1
    dd 0xcf249080, 0x08180080, 0x36081935    ; 04460: v_dual_cndmask_b32 v53, 0, v24, s8 :: v_dual_cndmask_b32 v54, 0, v25, s8
    dd 0x980980c1    ; 0446c: s_cselect_b32 s9, -1, 0
    dd 0xbf0c8015    ; 04470: s_bitcmp0_b32 s21, 0
    dd 0xcf249080, 0x09160080, 0x38091737    ; 04474: v_dual_cndmask_b32 v55, 0, v22, s9 :: v_dual_cndmask_b32 v56, 0, v23, s9
    dd 0x980a80c1    ; 04480: s_cselect_b32 s10, -1, 0
    dd 0xbf0c8714    ; 04484: s_bitcmp0_b32 s20, 7
    dd 0xcf249080, 0x0a140080, 0x3a0a1539    ; 04488: v_dual_cndmask_b32 v57, 0, v20, s10 :: v_dual_cndmask_b32 v58, 0, v21, s10
    dd 0x980b80c1    ; 04494: s_cselect_b32 s11, -1, 0
    dd 0xbf0c8614    ; 04498: s_bitcmp0_b32 s20, 6
    dd 0xcf249080, 0x0b220080, 0x230b2322    ; 0449c: v_dual_cndmask_b32 v34, 0, v34, s11 :: v_dual_cndmask_b32 v35, 0, v35, s11
    dd 0xbf870142    ; 044a8: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_3) | instid1(VALU_DEP_2)
    dd 0xcf410137, 0x00390138, 0x38003a37    ; 044ac: v_dual_add_nc_u32 v55, v55, v57 :: v_dual_add_nc_u32 v56, v56, v58
    dd 0x980c80c1    ; 044b8: s_cselect_b32 s12, -1, 0
    dd 0xbf0c8514    ; 044bc: s_bitcmp0_b32 s20, 5
    dd 0xcf249080, 0x0c200080, 0x210c2120    ; 044c0: v_dual_cndmask_b32 v32, 0, v32, s12 :: v_dual_cndmask_b32 v33, 0, v33, s12
    dd 0xd6550033, 0x04ce6b37    ; 044cc: v_add3_u32 v51, v55, v53, v51
    dd 0xd6550034, 0x04d26d38    ; 044d4: v_add3_u32 v52, v56, v54, v52
    dd 0x980d80c1    ; 044dc: s_cselect_b32 s13, -1, 0
    dd 0xbf0c8414    ; 044e0: s_bitcmp0_b32 s20, 4
    dd 0xcf249080, 0x0d1e0080, 0x1f0d1f1e    ; 044e4: v_dual_cndmask_b32 v30, 0, v30, s13 :: v_dual_cndmask_b32 v31, 0, v31, s13
    dd 0xd655002f, 0x04be6333    ; 044f0: v_add3_u32 v47, v51, v49, v47
    dd 0xd6550030, 0x04c26534    ; 044f8: v_add3_u32 v48, v52, v50, v48
    dd 0x980e80c1    ; 04500: s_cselect_b32 s14, -1, 0
    dd 0xbf0c8314    ; 04504: s_bitcmp0_b32 s20, 3
    dd 0xcf249080, 0x0e1c0080, 0x1d0e1d1c    ; 04508: v_dual_cndmask_b32 v28, 0, v28, s14 :: v_dual_cndmask_b32 v29, 0, v29, s14
    dd 0xd655002b, 0x04ae5b2f    ; 04514: v_add3_u32 v43, v47, v45, v43
    dd 0xd655002c, 0x04b25d30    ; 0451c: v_add3_u32 v44, v48, v46, v44
    dd 0x980f80c1    ; 04524: s_cselect_b32 s15, -1, 0
    dd 0xbf0c8214    ; 04528: s_bitcmp0_b32 s20, 2
    dd 0xcf249080, 0x0f1a0080, 0x1b0f1b1a    ; 0452c: v_dual_cndmask_b32 v26, 0, v26, s15 :: v_dual_cndmask_b32 v27, 0, v27, s15
    dd 0x365a56ff, 0x00ff00ff    ; 04538: v_and_b32_e32 v45, 0xff00ff, v43
    dd 0xbe9000ff, 0x00ff00ff    ; 04540: s_mov_b32 s16, 0xff00ff
    dd 0xbf870009    ; 04548: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf552088, 0x002b0010, 0x2e402c2b    ; 0454c: v_dual_lshrrev_b32 v43, 8, v43 :: v_dual_bitop2_b32 v46, s16, v44 bitop3:0x40
    dd 0x32585888    ; 04558: v_lshrrev_b32_e32 v44, 8, v44
    dd 0x981080c1    ; 0455c: s_cselect_b32 s16, -1, 0
    dd 0xbf0c8114    ; 04560: s_bitcmp0_b32 s20, 1
    dd 0xcf249080, 0x10180080, 0x19101918    ; 04564: v_dual_cndmask_b32 v24, 0, v24, s16 :: v_dual_cndmask_b32 v25, 0, v25, s16
    dd 0x365656ff, 0x00ff00ff    ; 04570: v_and_b32_e32 v43, 0xff00ff, v43
    dd 0x365858ff, 0x00ff00ff    ; 04578: v_and_b32_e32 v44, 0xff00ff, v44
    dd 0x981180c1    ; 04580: s_cselect_b32 s17, -1, 0
    dd 0xbf0c8014    ; 04584: s_bitcmp0_b32 s20, 0
    dd 0xcf249080, 0x11160080, 0x17111716    ; 04588: v_dual_cndmask_b32 v22, 0, v22, s17 :: v_dual_cndmask_b32 v23, 0, v23, s17
    dd 0x981280c1    ; 04594: s_cselect_b32 s18, -1, 0
    dd 0xbf0c8b15    ; 04598: s_bitcmp0_b32 s21, 11
    dd 0xcf249080, 0x12140080, 0x15121514    ; 0459c: v_dual_cndmask_b32 v20, 0, v20, s18 :: v_dual_cndmask_b32 v21, 0, v21, s18
    dd 0x981380c1    ; 045a8: s_cselect_b32 s19, -1, 0
    dd 0xbf0c8a15    ; 045ac: s_bitcmp0_b32 s21, 10
    dd 0xbfc00008    ; 045b0: s_wait_loadcnt 0x8
    dd 0xcf249080, 0x13100080, 0x3013112f    ; 045b4: v_dual_cndmask_b32 v47, 0, v16, s19 :: v_dual_cndmask_b32 v48, 0, v17, s19
    dd 0xcf250080, 0x13120116, 0x14001431    ; 045c0: v_dual_cndmask_b32 v49, 0, v18, s19 :: v_dual_add_nc_u32 v20, v22, v20
    dd 0x4a2a2b17    ; 045cc: v_add_nc_u32_e32 v21, v23, v21
    dd 0x981380c1    ; 045d0: s_cselect_b32 s19, -1, 0
    dd 0xbf0c8915    ; 045d4: s_bitcmp0_b32 s21, 9
    dd 0xcf249080, 0x130c0080, 0x17130d16    ; 045d8: v_dual_cndmask_b32 v22, 0, v12, s19 :: v_dual_cndmask_b32 v23, 0, v13, s19
    dd 0xd5010032, 0x004e1c80    ; 045e4: v_cndmask_b32_e64 v50, 0, v14, s19
    dd 0xd6550014, 0x046a3114    ; 045ec: v_add3_u32 v20, v20, v24, v26
    dd 0xd6550015, 0x046e3315    ; 045f4: v_add3_u32 v21, v21, v25, v27
    dd 0x981380c1    ; 045fc: s_cselect_b32 s19, -1, 0
    dd 0xbf0c8815    ; 04600: s_bitcmp0_b32 s21, 8
    dd 0xcf249080, 0x13080080, 0x19130918    ; 04604: v_dual_cndmask_b32 v24, 0, v8, s19 :: v_dual_cndmask_b32 v25, 0, v9, s19
    dd 0xd501001a, 0x004e1480    ; 04610: v_cndmask_b32_e64 v26, 0, v10, s19
    dd 0xd6550014, 0x047a3914    ; 04618: v_add3_u32 v20, v20, v28, v30
    dd 0xd6550015, 0x047e3b15    ; 04620: v_add3_u32 v21, v21, v29, v31
    dd 0x981380c1    ; 04628: s_cselect_b32 s19, -1, 0
    dd 0xbf0c8b14    ; 0462c: s_bitcmp0_b32 s20, 11
    dd 0xcf249080, 0x13040080, 0x1c13051b    ; 04630: v_dual_cndmask_b32 v27, 0, v4, s19 :: v_dual_cndmask_b32 v28, 0, v5, s19
    dd 0xd501001d, 0x004e0c80    ; 0463c: v_cndmask_b32_e64 v29, 0, v6, s19
    dd 0xd6550014, 0x048a4114    ; 04644: v_add3_u32 v20, v20, v32, v34
    dd 0xd6550015, 0x048e4315    ; 0464c: v_add3_u32 v21, v21, v33, v35
    dd 0xbf870004    ; 04654: s_delay_alu instid0(VALU_DEP_4)
    dd 0xcf410118, 0x001b0119, 0x19001c18    ; 04658: v_dual_add_nc_u32 v24, v24, v27 :: v_dual_add_nc_u32 v25, v25, v28
    dd 0xbe9300ff, 0x00ff00ff    ; 04664: s_mov_b32 s19, 0xff00ff
    dd 0xbf870483    ; 0466c: s_delay_alu instid0(VALU_DEP_3) | instid1(SALU_CYCLE_1)
    dd 0xcf41211a, 0x001d0013, 0x1b40141a    ; 04670: v_dual_add_nc_u32 v26, v26, v29 :: v_dual_bitop2_b32 v27, s19, v20 bitop3:0x40
    dd 0xbe9300ff, 0x00ff00ff    ; 0467c: s_mov_b32 s19, 0xff00ff
    dd 0xbf870249    ; 04684: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_3) | instid1(VALU_DEP_4)
    dd 0xcf552088, 0x00140013, 0x1c401514    ; 04688: v_dual_lshrrev_b32 v20, 8, v20 :: v_dual_bitop2_b32 v28, s19, v21 bitop3:0x40
    dd 0x322a2a88    ; 04694: v_lshrrev_b32_e32 v21, 8, v21
    dd 0xd6550016, 0x04be2d18    ; 04698: v_add3_u32 v22, v24, v22, v47
    dd 0xd6550017, 0x04c22f19    ; 046a0: v_add3_u32 v23, v25, v23, v48
    dd 0x362828ff, 0x00ff00ff    ; 046a8: v_and_b32_e32 v20, 0xff00ff, v20
    dd 0xd6550018, 0x04c6651a    ; 046b0: v_add3_u32 v24, v26, v50, v49
    dd 0xbe9300ff, 0x00ff00ff    ; 046b8: s_mov_b32 s19, 0xff00ff
    dd 0xbf8704c9    ; 046c0: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_3) | instid1(SALU_CYCLE_1)
    dd 0xcf552088, 0x00160013, 0x15401519    ; 046c4: v_dual_lshrrev_b32 v25, 8, v22 :: v_dual_bitop2_b32 v21, s19, v21 bitop3:0x40
    dd 0x362c2cff, 0x00ff00ff    ; 046d0: v_and_b32_e32 v22, 0xff00ff, v22
    dd 0x36342eff, 0x00ff00ff    ; 046d8: v_and_b32_e32 v26, 0xff00ff, v23
    dd 0xbe9300ff, 0x00ff00ff    ; 046e0: s_mov_b32 s19, 0xff00ff
    dd 0xcf552088, 0x00170013, 0x1d401817    ; 046e8: v_dual_lshrrev_b32 v23, 8, v23 :: v_dual_bitop2_b32 v29, s19, v24 bitop3:0x40
    dd 0x363232ff, 0x00ff00ff    ; 046f4: v_and_b32_e32 v25, 0xff00ff, v25
    dd 0xbf870003    ; 046fc: s_delay_alu instid0(VALU_DEP_3)
    dd 0xcf550088, 0x0018011a, 0x1a002d18    ; 04700: v_dual_lshrrev_b32 v24, 8, v24 :: v_dual_add_nc_u32 v26, v26, v45
    dd 0xbe9300ff, 0x00ff00ff    ; 0470c: s_mov_b32 s19, 0xff00ff
    dd 0xbf870483    ; 04714: s_delay_alu instid0(VALU_DEP_3) | instid1(SALU_CYCLE_1)
    dd 0xcf41211d, 0x002e0013, 0x1740171d    ; 04718: v_dual_add_nc_u32 v29, v29, v46 :: v_dual_bitop2_b32 v23, s19, v23 bitop3:0x40
    dd 0x981380c1    ; 04724: s_cselect_b32 s19, -1, 0
    dd 0xbf8701a2    ; 04728: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0x363030ff, 0x00ff00ff    ; 0472c: v_and_b32_e32 v24, 0xff00ff, v24
    dd 0xcf249080, 0x13100080, 0x11131110    ; 04734: v_dual_cndmask_b32 v16, 0, v16, s19 :: v_dual_cndmask_b32 v17, 0, v17, s19
    dd 0xcf250080, 0x13120117, 0x17002b12    ; 04740: v_dual_cndmask_b32 v18, 0, v18, s19 :: v_dual_add_nc_u32 v23, v23, v43
    dd 0xbe9300ff, 0x000001ff    ; 0474c: s_mov_b32 s19, 0x1ff
    dd 0xbf870483    ; 04754: s_delay_alu instid0(VALU_DEP_3) | instid1(SALU_CYCLE_1)
    dd 0xcf412118, 0x002c0013, 0x1e401a18    ; 04758: v_dual_add_nc_u32 v24, v24, v44 :: v_dual_bitop2_b32 v30, s19, v26 bitop3:0x40
    dd 0xbe9300ff, 0x000001ff    ; 04764: s_mov_b32 s19, 0x1ff
    dd 0xbf8704b9    ; 0476c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf552090, 0x001a0013, 0x1f401d1a    ; 04770: v_dual_lshrrev_b32 v26, 16, v26 :: v_dual_bitop2_b32 v31, s19, v29 bitop3:0x40
    dd 0x36402eff, 0x000001ff    ; 0477c: v_and_b32_e32 v32, 0x1ff, v23
    dd 0xbe9300ff, 0x000001ff    ; 04784: s_mov_b32 s19, 0x1ff
    dd 0xcf552090, 0x00170013, 0x21401817    ; 0478c: v_dual_lshrrev_b32 v23, 16, v23 :: v_dual_bitop2_b32 v33, s19, v24 bitop3:0x40
    dd 0xcf555090, 0x001d0090, 0x1800181d    ; 04798: v_dual_lshrrev_b32 v29, 16, v29 :: v_dual_lshrrev_b32 v24, 16, v24
    dd 0xbf0c8a14    ; 047a4: s_bitcmp0_b32 s20, 10
    dd 0x981380c1    ; 047a8: s_cselect_b32 s19, -1, 0
    dd 0xbf0c8914    ; 047ac: s_bitcmp0_b32 s20, 9
    dd 0xcf249080, 0x130c0080, 0x0d130d0c    ; 047b0: v_dual_cndmask_b32 v12, 0, v12, s19 :: v_dual_cndmask_b32 v13, 0, v13, s19
    dd 0xd501000e, 0x004e1c80    ; 047bc: v_cndmask_b32_e64 v14, 0, v14, s19
    dd 0x981380c1    ; 047c4: s_cselect_b32 s19, -1, 0
    dd 0xbf0c8814    ; 047c8: s_bitcmp0_b32 s20, 8
    dd 0xcf249080, 0x13080080, 0x09130908    ; 047cc: v_dual_cndmask_b32 v8, 0, v8, s19 :: v_dual_cndmask_b32 v9, 0, v9, s19
    dd 0xd501000a, 0x004e1480    ; 047d8: v_cndmask_b32_e64 v10, 0, v10, s19
    dd 0x981380c1    ; 047e0: s_cselect_b32 s19, -1, 0
    dd 0xbf870099    ; 047e4: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf249080, 0x13040080, 0x05130504    ; 047e8: v_dual_cndmask_b32 v4, 0, v4, s19 :: v_dual_cndmask_b32 v5, 0, v5, s19
    dd 0xcf250080, 0x13060108, 0x04000406    ; 047f4: v_dual_cndmask_b32 v6, 0, v6, s19 :: v_dual_add_nc_u32 v4, v8, v4
    dd 0xbf870111    ; 04800: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcf410109, 0x0005010a, 0x06000605    ; 04804: v_dual_add_nc_u32 v5, v9, v5 :: v_dual_add_nc_u32 v6, v10, v6
    dd 0xd6550004, 0x04421904    ; 04810: v_add3_u32 v4, v4, v12, v16
    dd 0xbf870192    ; 04818: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd6550005, 0x04461b05    ; 0481c: v_add3_u32 v5, v5, v13, v17
    dd 0xd6550006, 0x044a1d06    ; 04824: v_add3_u32 v6, v6, v14, v18
    dd 0xbf870003    ; 0482c: s_delay_alu instid0(VALU_DEP_3)
    dd 0x361208ff, 0x00ff00ff    ; 04830: v_and_b32_e32 v9, 0xff00ff, v4
    dd 0xbe9300ff, 0x00ff00ff    ; 04838: s_mov_b32 s19, 0xff00ff
    dd 0xbf870483    ; 04840: s_delay_alu instid0(VALU_DEP_3) | instid1(SALU_CYCLE_1)
    dd 0xcf552088, 0x00040013, 0x08400504    ; 04844: v_dual_lshrrev_b32 v4, 8, v4 :: v_dual_bitop2_b32 v8, s19, v5 bitop3:0x40
    dd 0xbe9300ff, 0x00ff00ff    ; 04850: s_mov_b32 s19, 0xff00ff
    dd 0xbf870009    ; 04858: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf552088, 0x00050013, 0x0a400605    ; 0485c: v_dual_lshrrev_b32 v5, 8, v5 :: v_dual_bitop2_b32 v10, s19, v6 bitop3:0x40
    dd 0xbe9300ff, 0x00ff00ff    ; 04868: s_mov_b32 s19, 0xff00ff
    dd 0xbf870482    ; 04870: s_delay_alu instid0(VALU_DEP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf552088, 0x00060013, 0x0d400406    ; 04874: v_dual_lshrrev_b32 v6, 8, v6 :: v_dual_bitop2_b32 v13, s19, v4 bitop3:0x40
    dd 0xbe9300ff, 0x00ff00ff    ; 04880: s_mov_b32 s19, 0xff00ff
    dd 0xbf870482    ; 04888: s_delay_alu instid0(VALU_DEP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf412108, 0x001b0013, 0x04400508    ; 0488c: v_dual_add_nc_u32 v8, v8, v27 :: v_dual_bitop2_b32 v4, s19, v5 bitop3:0x40
    dd 0xbe9300ff, 0x00ff00ff    ; 04898: s_mov_b32 s19, 0xff00ff
    dd 0xbf870482    ; 048a0: s_delay_alu instid0(VALU_DEP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf41210a, 0x001c0013, 0x06400605    ; 048a4: v_dual_add_nc_u32 v5, v10, v28 :: v_dual_bitop2_b32 v6, s19, v6 bitop3:0x40
    dd 0xbf870192    ; 048b0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x361810ff, 0x000001ff    ; 048b4: v_and_b32_e32 v12, 0x1ff, v8
    dd 0x4a1c2904    ; 048bc: v_add_nc_u32_e32 v14, v4, v20
    dd 0xbf8704a3    ; 048c0: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf550090, 0x00080106, 0x11001510    ; 048c4: v_dual_lshrrev_b32 v16, 16, v8 :: v_dual_add_nc_u32 v17, v6, v21
    dd 0xbe9300ff, 0x000001ff    ; 048d0: s_mov_b32 s19, 0x1ff
    dd 0xcf552090, 0x00050013, 0x12400514    ; 048d8: v_dual_lshrrev_b32 v20, 16, v5 :: v_dual_bitop2_b32 v18, s19, v5 bitop3:0x40
    dd 0xd6560004, 0x04792108    ; 048e4: v_lshl_or_b32 v4, v8, 16, v30
    dd 0xd6570006, 0x0469ff08, 0x01ff0000    ; 048ec: v_and_or_b32 v6, v8, 0x1ff0000, v26
    dd 0xd6560008, 0x047d2105    ; 048f8: v_lshl_or_b32 v8, v5, 16, v31
    dd 0xd657000a, 0x0475ff05, 0x01ff0000    ; 04900: v_and_or_b32 v10, v5, 0x1ff0000, v29
    dd 0xbe9300ff, 0x000001ff    ; 0490c: s_mov_b32 s19, 0x1ff
    dd 0xbf8704b9    ; 04914: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf41208f, 0x000c0013, 0x15400e05    ; 04918: v_dual_add_nc_u32 v5, 15, v12 :: v_dual_bitop2_b32 v21, s19, v14 bitop3:0x40
    dd 0xcf41508f, 0x00100090, 0x1b000e1a    ; 04924: v_dual_add_nc_u32 v26, 15, v16 :: v_dual_lshrrev_b32 v27, 16, v14
    dd 0xbe9300ff, 0x000001ff    ; 04930: s_mov_b32 s19, 0x1ff
    dd 0xcf41208f, 0x00120013, 0x1d40111c    ; 04938: v_dual_add_nc_u32 v28, 15, v18 :: v_dual_bitop2_b32 v29, s19, v17 bitop3:0x40
    dd 0xcf41508f, 0x00140090, 0x1f00111e    ; 04944: v_dual_add_nc_u32 v30, 15, v20 :: v_dual_lshrrev_b32 v31, 16, v17
    dd 0xd656000c, 0x0481210e    ; 04950: v_lshl_or_b32 v12, v14, 16, v32
    dd 0xd6570010, 0x045dff0e, 0x01ff0000    ; 04958: v_and_or_b32 v16, v14, 0x1ff0000, v23
    dd 0xd6560012, 0x04852111    ; 04964: v_lshl_or_b32 v18, v17, 16, v33
    dd 0xd6570014, 0x0461ff11, 0x01ff0000    ; 0496c: v_and_or_b32 v20, v17, 0x1ff0000, v24
    dd 0x320a0a84    ; 04978: v_lshrrev_b32_e32 v5, 4, v5
    dd 0xcf41508f, 0x00150084, 0x11001a0e    ; 0497c: v_dual_add_nc_u32 v14, 15, v21 :: v_dual_lshrrev_b32 v17, 4, v26
    dd 0xcf41508f, 0x001b0084, 0x17001c15    ; 04988: v_dual_add_nc_u32 v21, 15, v27 :: v_dual_lshrrev_b32 v23, 4, v28
    dd 0xcf41508f, 0x001d0084, 0x1e001e18    ; 04994: v_dual_add_nc_u32 v24, 15, v29 :: v_dual_lshrrev_b32 v30, 4, v30
    dd 0xbf870113    ; 049a0: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcf41508f, 0x001f0084, 0x0e000e1a    ; 049a4: v_dual_add_nc_u32 v26, 15, v31 :: v_dual_lshrrev_b32 v14, 4, v14
    dd 0xcf555084, 0x00150084, 0x1b001815    ; 049b0: v_dual_lshrrev_b32 v21, 4, v21 :: v_dual_lshrrev_b32 v27, 4, v24
    dd 0xbfc00007    ; 049bc: s_wait_loadcnt 0x7
    dd 0xbf870002    ; 049c0: s_delay_alu instid0(VALU_DEP_2)
    dd 0xcf549084, 0x001a0080, 0x1803031d    ; 049c4: v_dual_lshrrev_b32 v29, 4, v26 :: v_dual_cndmask_b32 v24, 0, v3, s3
    dd 0xbfc00006    ; 049d0: s_wait_loadcnt 0x6
    dd 0xd501001a, 0x00120e80    ; 049d4: v_cndmask_b32_e64 v26, 0, v7, s4
    dd 0xbfc00005    ; 049dc: s_wait_loadcnt 0x5
    dd 0xd501001c, 0x00161680    ; 049e0: v_cndmask_b32_e64 v28, 0, v11, s5
    dd 0xbfc00003    ; 049e8: s_wait_loadcnt 0x3
    dd 0xcf249080, 0x06130080, 0x2007261f    ; 049ec: v_dual_cndmask_b32 v31, 0, v19, s6 :: v_dual_cndmask_b32 v32, 0, v38, s7
    dd 0xbfc00001    ; 049f8: s_wait_loadcnt 0x1
    dd 0xcf249080, 0x08270080, 0x22092821    ; 049fc: v_dual_cndmask_b32 v33, 0, v39, s8 :: v_dual_cndmask_b32 v34, 0, v40, s9
    dd 0xbfc00000    ; 04a08: s_wait_loadcnt 0x0
    dd 0xcf249080, 0x0a290080, 0x030b0323    ; 04a0c: v_dual_cndmask_b32 v35, 0, v41, s10 :: v_dual_cndmask_b32 v3, 0, v3, s11
    dd 0xd5010007, 0x00320e80    ; 04a18: v_cndmask_b32_e64 v7, 0, v7, s12
    dd 0xd501000b, 0x00361680    ; 04a20: v_cndmask_b32_e64 v11, 0, v11, s13
    dd 0xcf249080, 0x0e130080, 0x260f2613    ; 04a28: v_dual_cndmask_b32 v19, 0, v19, s14 :: v_dual_cndmask_b32 v38, 0, v38, s15
    dd 0xcf249080, 0x10270080, 0x28112827    ; 04a34: v_dual_cndmask_b32 v39, 0, v39, s16 :: v_dual_cndmask_b32 v40, 0, v40, s17
    dd 0xcf250080, 0x1229011a, 0x18001829    ; 04a40: v_dual_cndmask_b32 v41, 0, v41, s18 :: v_dual_add_nc_u32 v24, v26, v24
    dd 0x4a060707    ; 04a4c: v_add_nc_u32_e32 v3, v7, v3
    dd 0xbf870112    ; 04a50: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd6550007, 0x047e3918    ; 04a54: v_add3_u32 v7, v24, v28, v31
    dd 0xd6550003, 0x044e1703    ; 04a5c: v_add3_u32 v3, v3, v11, v19
    dd 0xbf870112    ; 04a64: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd6550007, 0x04864107    ; 04a68: v_add3_u32 v7, v7, v32, v33
    dd 0xd6550003, 0x049e4d03    ; 04a70: v_add3_u32 v3, v3, v38, v39
    dd 0xbf870112    ; 04a78: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd6550007, 0x048e4507    ; 04a7c: v_add3_u32 v7, v7, v34, v35
    dd 0xd6550003, 0x04a65103    ; 04a84: v_add3_u32 v3, v3, v40, v41
    dd 0xbf870112    ; 04a8c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x36160eff, 0x00ff00ff    ; 04a90: v_and_b32_e32 v11, 0xff00ff, v7
    dd 0x362606ff, 0x00ff00ff    ; 04a98: v_and_b32_e32 v19, 0xff00ff, v3
    dd 0x32060688    ; 04aa0: v_lshrrev_b32_e32 v3, 8, v3
    dd 0xbf870003    ; 04aa4: s_delay_alu instid0(VALU_DEP_3)
    dd 0xcf550088, 0x0007010b, 0x0b001607    ; 04aa8: v_dual_lshrrev_b32 v7, 8, v7 :: v_dual_add_nc_u32 v11, v11, v22
    dd 0xbe8300ff, 0x00ff00ff    ; 04ab4: s_mov_b32 s3, 0xff00ff
    dd 0xbf870482    ; 04abc: s_delay_alu instid0(VALU_DEP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf412113, 0x00090003, 0x03400309    ; 04ac0: v_dual_add_nc_u32 v9, v19, v9 :: v_dual_bitop2_b32 v3, s3, v3 bitop3:0x40
    dd 0xbf870192    ; 04acc: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x360e0eff, 0x00ff00ff    ; 04ad0: v_and_b32_e32 v7, 0xff00ff, v7
    dd 0x362616ff, 0x000001ff    ; 04ad8: v_and_b32_e32 v19, 0x1ff, v11
    dd 0xbf870213    ; 04ae0: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x362c12ff, 0x000001ff    ; 04ae4: v_and_b32_e32 v22, 0x1ff, v9
    dd 0x4a061b03    ; 04aec: v_add_nc_u32_e32 v3, v3, v13
    dd 0xbf870004    ; 04af0: s_delay_alu instid0(VALU_DEP_4)
    dd 0x4a0e3307    ; 04af4: v_add_nc_u32_e32 v7, v7, v25
    dd 0xcf555090, 0x00090090, 0x0b000b0d    ; 04af8: v_dual_lshrrev_b32 v13, 16, v9 :: v_dual_lshrrev_b32 v11, 16, v11
    dd 0xbe8300ff, 0x000001ff    ; 04b04: s_mov_b32 s3, 0x1ff
    dd 0xbf870483    ; 04b0c: s_delay_alu instid0(VALU_DEP_3) | instid1(SALU_CYCLE_1)
    dd 0xcf41208f, 0x00160003, 0x1a400319    ; 04b10: v_dual_add_nc_u32 v25, 15, v22 :: v_dual_bitop2_b32 v26, s3, v3 bitop3:0x40
    dd 0xbf870002    ; 04b1c: s_delay_alu instid0(VALU_DEP_2)
    dd 0xcf550090, 0x0003008f, 0x0d000d1c    ; 04b20: v_dual_lshrrev_b32 v28, 16, v3 :: v_dual_add_nc_u32 v13, 15, v13
    dd 0xd6560016, 0x044d2109    ; 04b2c: v_lshl_or_b32 v22, v9, 16, v19
    dd 0x36260eff, 0x000001ff    ; 04b34: v_and_b32_e32 v19, 0x1ff, v7
    dd 0xd6570018, 0x042dff09, 0x01ff0000    ; 04b3c: v_and_or_b32 v24, v9, 0x1ff0000, v11
    dd 0xcf555090, 0x00070084, 0x09001907    ; 04b48: v_dual_lshrrev_b32 v7, 16, v7 :: v_dual_lshrrev_b32 v9, 4, v25
    dd 0xcf41508f, 0x001a0084, 0x0d000d0b    ; 04b54: v_dual_add_nc_u32 v11, 15, v26 :: v_dual_lshrrev_b32 v13, 4, v13
    dd 0x4a32388f    ; 04b60: v_add_nc_u32_e32 v25, 15, v28
    dd 0xd656001a, 0x044d2103    ; 04b64: v_lshl_or_b32 v26, v3, 16, v19
    dd 0xbf870194    ; 04b6c: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd657001c, 0x041dff03, 0x01ff0000    ; 04b70: v_and_or_b32 v28, v3, 0x1ff0000, v7
    dd 0xcf555084, 0x000b0084, 0x07001903    ; 04b7c: v_dual_lshrrev_b32 v3, 4, v11 :: v_dual_lshrrev_b32 v7, 4, v25
    dd 0xbf870091    ; 04b88: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a061303    ; 04b8c: v_add_nc_u32_e32 v3, v3, v9
    dd 0x4a161b03    ; 04b90: v_add_nc_u32_e32 v11, v3, v13
    dd 0xbf870091    ; 04b94: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a0e0f0b    ; 04b98: v_add_nc_u32_e32 v7, v11, v7
    dd 0x4a1a0b07    ; 04b9c: v_add_nc_u32_e32 v13, v7, v5
    dd 0xbf870091    ; 04ba0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a1c1d0d    ; 04ba4: v_add_nc_u32_e32 v14, v13, v14
    dd 0x4a22230e    ; 04ba8: v_add_nc_u32_e32 v17, v14, v17
    dd 0xbf870091    ; 04bac: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a262b11    ; 04bb0: v_add_nc_u32_e32 v19, v17, v21
    dd 0x4a2a2f13    ; 04bb4: v_add_nc_u32_e32 v21, v19, v23
    dd 0xbf870091    ; 04bb8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a3e3715    ; 04bbc: v_add_nc_u32_e32 v31, v21, v27
    dd 0xd6550005, 0x04763d1f    ; 04bc0: v_add3_u32 v5, v31, v30, v29
    dd 0xbf870091    ; 04bc8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a2e0afa, 0xff091105    ; 04bcc: v_add_nc_u32_dpp v23, v5, v5 row_shr:1 row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0x4a2e2efa, 0xff091217    ; 04bd4: v_add_nc_u32_dpp v23, v23, v23 row_shr:2 row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0xbf870091    ; 04bdc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a2e2efa, 0xff091417    ; 04be0: v_add_nc_u32_dpp v23, v23, v23 row_shr:4 row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0x4a2e2efa, 0xff091817    ; 04be8: v_add_nc_u32_dpp v23, v23, v23 row_shr:8 row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0xbf870091    ; 04bf0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd7600003, 0x02011f17    ; 04bf4: v_readlane_b32 s3, v23, 15
    dd 0xd5010019, 0x01a80680    ; 04bfc: v_cndmask_b32_e64 v25, 0, s3, vcc_lo
    dd 0xbf870091    ; 04c04: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a323317    ; 04c08: v_add_nc_u32_e32 v25, v23, v25
    dd 0x4c2e0b19    ; 04c0c: v_sub_nc_u32_e32 v23, v25, v5
    dd 0xd7600003, 0x02013f19    ; 04c10: v_readlane_b32 s3, v25, 31
    dd 0xbf870002    ; 04c18: s_delay_alu instid0(VALU_DEP_2)
    dd 0xcf410117, 0x00090117, 0x1900031b    ; 04c1c: v_dual_add_nc_u32 v27, v23, v9 :: v_dual_add_nc_u32 v25, v23, v3
    dd 0x4a3a1717    ; 04c28: v_add_nc_u32_e32 v29, v23, v11
    dd 0xcf410117, 0x00070117, 0x0d000d05    ; 04c2c: v_dual_add_nc_u32 v5, v23, v7 :: v_dual_add_nc_u32 v13, v23, v13
    dd 0xbf882f9f    ; 04c38: s_wait_alu depctr_va_vdst(2)
    dd 0xd938e0c0, 0x001a1625    ; 04c3c: ds_store_2addr_b64 v37, v[22:23], v[26:27] offset0:192 offset1:224
    dd 0x4a0e1d17    ; 04c44: v_add_nc_u32_e32 v7, v23, v14
    dd 0xbf882f9f    ; 04c48: s_wait_alu depctr_va_vdst(2)
    dd 0xd9382000, 0x001c182a    ; 04c4c: ds_store_2addr_b64 v42, v[24:25], v[28:29] offset1:32
    dd 0x4a222317    ; 04c54: v_add_nc_u32_e32 v17, v23, v17
    dd 0xbf882f9f    ; 04c58: s_wait_alu depctr_va_vdst(2)
    dd 0xd9386040, 0x000c042a    ; 04c5c: ds_store_2addr_b64 v42, v[4:5], v[12:13] offset0:64 offset1:96
    dd 0xcf410117, 0x00130117, 0x13001509    ; 04c64: v_dual_add_nc_u32 v9, v23, v19 :: v_dual_add_nc_u32 v19, v23, v21
    dd 0x4a163f17    ; 04c70: v_add_nc_u32_e32 v11, v23, v31
    dd 0xbf882f9f    ; 04c74: s_wait_alu depctr_va_vdst(2)
    dd 0xd938a080, 0x0010062a    ; 04c78: ds_store_2addr_b64 v42, v[6:7], v[16:17] offset0:128 offset1:160
    dd 0xbf881f9f    ; 04c80: s_wait_alu depctr_va_vdst(1)
    dd 0xd938e0c0, 0x0012082a    ; 04c84: ds_store_2addr_b64 v42, v[8:9], v[18:19] offset0:192 offset1:224
    dd 0x4a2a3d0b    ; 04c8c: v_add_nc_u32_e32 v21, v11, v30
    dd 0xbf880f9f    ; 04c90: s_wait_alu depctr_va_vdst(0)
    dd 0xd9382000, 0x00140a24    ; 04c94: ds_store_2addr_b64 v36, v[10:11], v[20:21] offset1:32
    dd 0xbe842000    ; 04c9c: s_and_saveexec_b32 s4, s0
    dd 0xbfa5000b    ; 04ca0: s_cbranch_execz 11
    dd 0xbf068042    ; 04ca4: s_cmp_eq_u32 s66, 0
    dd 0x7e060280    ; 04ca8: v_mov_b32_e32 v3, 0
    dd 0x980080c1    ; 04cac: s_cselect_b32 s0, -1, 0
    dd 0x91057e2c    ; 04cb0: s_and_not1_b32 s5, s44, exec_lo
    dd 0x8b007e00    ; 04cb4: s_and_b32 s0, s0, exec_lo
    dd 0xbf88ff8f    ; 04cb8: s_wait_alu depctr_vm_vsrc(3)
    dd 0x7e080203    ; 04cbc: v_mov_b32_e32 v4, s3
    dd 0x8c2c0005    ; 04cc0: s_or_b32 s44, s5, s0
    dd 0xbf880f9f    ; 04cc4: s_wait_alu depctr_va_vdst(0)
    dd 0xd834ba00, 0x00000403    ; 04cc8: ds_store_b32 v3, v4 offset:47616
    dd 0x8c7e047e    ; 04cd0: s_or_b32 exec_lo, exec_lo, s4
    dd 0xbe80202c    ; 04cd4: s_and_saveexec_b32 s0, s44
    dd 0xbfa5000a    ; 04cd8: s_cbranch_execz 10
    dd 0xbf0b3f03    ; 04cdc: s_cmp_le_u32 s3, s63
    dd 0xbf88ff83    ; 04ce0: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e060280    ; 04ce4: v_mov_b32_e32 v3, 0
    dd 0x9803c103    ; 04ce8: s_cselect_b32 s3, s3, -1
    dd 0xbfc00003    ; 04cec: s_wait_loadcnt 0x3
    dd 0x7e080203    ; 04cf0: v_mov_b32_e32 v4, s3
    dd 0xbf880f9f    ; 04cf4: s_wait_alu depctr_va_vdst(0)
    dd 0xee068040, 0x02000000, 0x00000003    ; 04cf8: global_store_b32 v3, v4, s[64:65]
    dd 0xbfc50000    ; 04d04: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 04d08: s_or_b32 exec_lo, exec_lo, s0
    dd 0xbe802002    ; 04d0c: s_and_saveexec_b32 s0, s2
    dd 0xbfa50011    ; 04d10: s_cbranch_execz 17
    dd 0xbfc00003    ; 04d14: s_wait_loadcnt 0x3
    dd 0xbf88ff83    ; 04d18: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd6350004, 0x0401fe42, 0x00000060    ; 04d1c: v_mad_u32 v4, s66, 0x60, v0
    dd 0x7e0a0280    ; 04d28: v_mov_b32_e32 v5, 0
    dd 0xbf870091    ; 04d2c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x3e080882    ; 04d30: v_lshlrev_b64_e32 v[4:5], 2, v[4:5]
    dd 0x500c0836    ; 04d34: v_add_nc_u64_e32 v[6:7], s[54:55], v[4:5]
    dd 0x50080838    ; 04d38: v_add_nc_u64_e32 v[4:5], s[56:57], v[4:5]
    dd 0xbf880f9f    ; 04d3c: s_wait_alu depctr_va_vdst(0)
    dd 0xee06807c, 0x01000000, 0x00000006    ; 04d40: global_store_b32 v[6:7], v2, off
    dd 0xee06807c, 0x07800000, 0x00000004    ; 04d4c: global_store_b32 v[4:5], v15, off
    dd 0xbfc50000    ; 04d58: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 04d5c: s_or_b32 exec_lo, exec_lo, s0
    dd 0xbfc60000    ; 04d60: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 04d64: s_barrier_signal -1
    dd 0xbf88ff83    ; 04d68: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e060280    ; 04d6c: v_mov_b32_e32 v3, 0
    dd 0xbf94ffff    ; 04d70: s_barrier_wait 0xffff
    dd 0xbf880f9f    ; 04d74: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d8ba00, 0x03000003    ; 04d78: ds_load_b32 v3, v3 offset:47616
    dd 0xbfc60000    ; 04d80: s_wait_dscnt 0x0
    dd 0x7e000503    ; 04d84: v_readfirstlane_b32 s0, v3
    dd 0xbf0b3f00    ; 04d88: s_cmp_le_u32 s0, s63
    dd 0x980080c1    ; 04d8c: s_cselect_b32 s0, -1, 0
    dd 0x8d01c101    ; 04d90: s_xor_b32 s1, s1, -1
    dd 0xbf870499    ; 04d94: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8b000001    ; 04d98: s_and_b32 s0, s1, s0
    dd 0xbe812000    ; 04d9c: s_and_saveexec_b32 s1, s0
    dd 0xbfa51e6d    ; 04da0: s_cbranch_execz 7789
    dd 0xbf88ff83    ; 04da4: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd72c0003, 0x0201ff02, 0x000000ab    ; 04da8: v_mul_lo_u32 v3, v2, 0xab
    dd 0xbfc00001    ; 04db4: s_wait_loadcnt 0x1
    dd 0xd635000c, 0x0401fe42, 0x00000060    ; 04db8: v_mad_u32 v12, s66, 0x60, v0
    dd 0xbf870112    ; 04dc4: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x3200068b    ; 04dc8: v_lshrrev_b32_e32 v0, 11, v3
    dd 0xd72c0003, 0x0201ff0c, 0x00005556    ; 04dcc: v_mul_lo_u32 v3, v12, 0x5556
    dd 0xbf870112    ; 04dd8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd60b0004, 0x0409ff00, 0x00fffff4    ; 04ddc: v_mad_u32_u24 v4, v0, 0xfffff4, v2
    dd 0xcf455083, 0x00000091, 0x00000305    ; 04de8: v_dual_lshlrev_b32 v5, 3, v0 :: v_dual_lshrrev_b32 v0, 17, v3
    dd 0xbf870001    ; 04df4: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd6460003, 0x04151104    ; 04df8: v_lshl_add_u32 v3, v4, 8, v5
    dd 0xbf880f9f    ; 04e00: s_wait_alu depctr_va_vdst(0)
    dd 0xd9d8ae00, 0x06000003    ; 04e04: ds_load_b64 v[6:7], v3 offset:44544
    dd 0xbfc60000    ; 04e0c: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 04e10: s_wait_alu depctr_vm_vsrc(0)
    dd 0x36060cff, 0x0000ffff    ; 04e14: v_and_b32_e32 v3, 0xffff, v6
    dd 0xbf870091    ; 04e1c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a020303    ; 04e20: v_add_nc_u32_e32 v1, v3, v1
    dd 0xcf552084, 0x0001008f, 0x0d400103    ; 04e24: v_dual_lshrrev_b32 v3, 4, v1 :: v_dual_bitop2_b32 v13, 15, v1 bitop3:0x40
    dd 0xbf870091    ; 04e30: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a080f03    ; 04e34: v_add_nc_u32_e32 v4, v3, v7
    dd 0xd6fa000a, 0x00e9ff04, 0x000000d0    ; 04e38: v_mad_nc_u64_u32 v[10:11], v4, 0xd0, s[58:59]
    dd 0xbe84007e    ; 04e44: s_mov_b32 s4, exec_lo
    dd 0xbf870003    ; 04e48: s_delay_alu instid0(VALU_DEP_3)
    dd 0x7d941a80    ; 04e4c: v_cmpx_eq_u32_e32 0, v13
    dd 0xbfa5006b    ; 04e50: s_cbranch_execz 107
    dd 0xcf548090, 0x00060080, 0x05000003    ; 04e54: v_dual_lshrrev_b32 v3, 16, v6 :: v_dual_mov_b32 v5, 0
    dd 0xbf870091    ; 04e60: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4c100303    ; 04e64: v_sub_nc_u32_e32 v8, v3, v1
    dd 0x7c981090    ; 04e68: v_cmp_gt_u32_e32 vcc_lo, 16, v8
    dd 0x26061090    ; 04e6c: v_min_u32_e32 v3, 16, v8
    dd 0xbf880f9f    ; 04e70: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x01000000, 0x0000000a    ; 04e74: global_store_b128 v[10:11], v[2:5], off
    dd 0xbfc50000    ; 04e80: s_wait_xcnt 0x0
    dd 0x8b7e6a7e    ; 04e84: s_and_b32 exec_lo, exec_lo, vcc_lo
    dd 0xbfa5005d    ; 04e88: s_cbranch_execz 93
    dd 0x4a020683    ; 04e8c: v_add_nc_u32_e32 v1, 3, v3
    dd 0xbf88ff83    ; 04e90: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf8700a1    ; 04e94: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x360a029c    ; 04e98: v_and_b32_e32 v5, 28, v1
    dd 0xbe80007e    ; 04e9c: s_mov_b32 s0, exec_lo
    dd 0x7d920b03    ; 04ea0: v_cmpx_lt_u32_e32 v3, v5
    dd 0xbfa50022    ; 04ea4: s_cbranch_execz 34
    dd 0x4c020b03    ; 04ea8: v_sub_nc_u32_e32 v1, v3, v5
    dd 0x7c981090    ; 04eac: v_cmp_gt_u32_e32 vcc_lo, 16, v8
    dd 0x7e060280    ; 04eb0: v_mov_b32_e32 v3, 0
    dd 0xbe810080    ; 04eb4: s_mov_b32 s1, 0
    dd 0x02041090    ; 04eb8: v_cndmask_b32_e32 v2, 16, v8, vcc_lo
    dd 0xbf870091    ; 04ebc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x30040482    ; 04ec0: v_lshlrev_b32_e32 v2, 2, v2
    dd 0xd6fa0006, 0x0409ff04, 0x000000d0    ; 04ec4: v_mad_nc_u64_u32 v[6:7], v4, 0xd0, v[2:3]
    dd 0xbf870091    ; 04ed0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x500c0c3a    ; 04ed4: v_add_nc_u64_e32 v[6:7], s[58:59], v[6:7]
    dd 0x500c0cff, 0x00000050    ; 04ed8: v_add_nc_u64_e32 v[6:7], 0x50, v[6:7]
    dd 0xbf880f9f    ; 04ee0: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850002    ; 04ee4: s_clause 0x2
    dd 0xee06807c, 0x00000000, 0xffffc006    ; 04ee8: global_store_b32 v[6:7], v0, off offset:-64
    dd 0xee06807c, 0x01800000, 0x00000006    ; 04ef4: global_store_b32 v[6:7], v3, off
    dd 0xee06807c, 0x01800000, 0x00004006    ; 04f00: global_store_b32 v[6:7], v3, off offset:64
    dd 0xbfc50000    ; 04f0c: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 04f10: s_wait_alu depctr_vm_vsrc(0)
    dd 0x500c0c84    ; 04f14: v_add_nc_u64_e32 v[6:7], 4, v[6:7]
    dd 0xd7000201, 0x02010301    ; 04f18: v_add_co_u32 v1, s2, v1, 1
    dd 0x8c010102    ; 04f20: s_or_b32 s1, s2, s1
    dd 0xbf870009    ; 04f24: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x917e017e    ; 04f28: s_and_not1_b32 exec_lo, exec_lo, s1
    dd 0xbfa6ffec    ; 04f2c: s_cbranch_execnz 65516
    dd 0x8c7e007e    ; 04f30: s_or_b32 exec_lo, exec_lo, s0
    dd 0x7c980a90    ; 04f34: v_cmp_gt_u32_e32 vcc_lo, 16, v5
    dd 0x8b7e6a7e    ; 04f38: s_and_b32 exec_lo, exec_lo, vcc_lo
    dd 0xbfa50030    ; 04f3c: s_cbranch_execz 48
    dd 0xca200100, 0x010e0ac4    ; 04f40: v_dual_mov_b32 v1, v0 :: v_dual_add_nc_u32 v14, -4, v5
    dd 0x7e040300    ; 04f48: v_mov_b32_e32 v2, v0
    dd 0x7c981090    ; 04f4c: v_cmp_gt_u32_e32 vcc_lo, 16, v8
    dd 0xbfc00000    ; 04f50: s_wait_loadcnt 0x0
    dd 0xcf208100, 0x00000080, 0x11000003    ; 04f54: v_dual_mov_b32 v3, v0 :: v_dual_mov_b32 v17, 0
    dd 0xbe800080    ; 04f60: s_mov_b32 s0, 0
    dd 0xbf8704c9    ; 04f64: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_3) | instid1(SALU_CYCLE_1)
    dd 0xbe810000    ; 04f68: s_mov_b32 s1, s0
    dd 0x020a1090    ; 04f6c: v_cndmask_b32_e32 v5, 16, v8, vcc_lo
    dd 0xbe820000    ; 04f70: s_mov_b32 s2, s0
    dd 0xbe830000    ; 04f74: s_mov_b32 s3, s0
    dd 0x7e103a02    ; 04f78: v_mov_b64_e32 v[8:9], s[2:3]
    dd 0x7e0c3a00    ; 04f7c: v_mov_b64_e32 v[6:7], s[0:1]
    dd 0xd6460005, 0x02310505    ; 04f80: v_lshl_add_u32 v5, v5, 2, 12
    dd 0xbf870091    ; 04f88: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x36200aff, 0x000000f0    ; 04f8c: v_and_b32_e32 v16, 0xf0, v5
    dd 0xd6fa0004, 0x0441ff04, 0x000000d0    ; 04f94: v_mad_nc_u64_u32 v[4:5], v4, 0xd0, v[16:17]
    dd 0xbf870091    ; 04fa0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x5008083a    ; 04fa4: v_add_nc_u64_e32 v[4:5], s[58:59], v[4:5]
    dd 0x500808ff, 0x00000050    ; 04fa8: v_add_nc_u64_e32 v[4:5], 0x50, v[4:5]
    dd 0xbf880f9f    ; 04fb0: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850002    ; 04fb4: s_clause 0x2
    dd 0xee07407c, 0x00000000, 0xffffc004    ; 04fb8: global_store_b128 v[4:5], v[0:3], off offset:-64
    dd 0xee07407c, 0x03000000, 0x00000004    ; 04fc4: global_store_b128 v[4:5], v[6:9], off
    dd 0xee07407c, 0x03000000, 0x00004004    ; 04fd0: global_store_b128 v[4:5], v[6:9], off offset:64
    dd 0xbfc50000    ; 04fdc: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 04fe0: s_wait_alu depctr_vm_vsrc(0)
    dd 0x50080890    ; 04fe4: v_add_nc_u64_e32 v[4:5], 16, v[4:5]
    dd 0x4a1c1c84    ; 04fe8: v_add_nc_u32_e32 v14, 4, v14
    dd 0xbf8704a1    ; 04fec: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x7c921c8b    ; 04ff0: v_cmp_lt_u32_e32 vcc_lo, 11, v14
    dd 0x8c00006a    ; 04ff4: s_or_b32 s0, vcc_lo, s0
    dd 0x917e007e    ; 04ff8: s_and_not1_b32 exec_lo, exec_lo, s0
    dd 0xbfa6ffec    ; 04ffc: s_cbranch_execnz 65516
    dd 0x8c7e047e    ; 05000: s_or_b32 exec_lo, exec_lo, s4
    dd 0xbf88ff83    ; 05004: s_wait_alu depctr_vm_vsrc(0)
    dd 0xca220080, 0x03021a82    ; 05008: v_dual_mov_b32 v3, 0 :: v_dual_lshlrev_b32 v2, 2, v13
    dd 0xbf870001    ; 05010: s_delay_alu instid0(VALU_DEP_1)
    dd 0x5004050a    ; 05014: v_add_nc_u64_e32 v[2:3], v[10:11], v[2:3]
    dd 0xbf880f9f    ; 05018: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850002    ; 0501c: s_clause 0x2
    dd 0xee06807c, 0x00000000, 0x00001002    ; 05020: global_store_b32 v[2:3], v0, off offset:16
    dd 0xee06807c, 0x07800000, 0x00005002    ; 0502c: global_store_b32 v[2:3], v15, off offset:80
    dd 0xee06807c, 0x06000000, 0x00009002    ; 05038: global_store_b32 v[2:3], v12, off offset:144
    dd 0xbfb60003    ; 05044: s_sendmsg sendmsg(MSG_DEALLOC_VGPRS)
    dd 0xbfb00000    ; 05048: s_endpgm
    dd 0xbf88ff83    ; 0504c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf552085, 0x0000009f, 0x01400033    ; 05050: v_dual_lshrrev_b32 v51, 5, v0 :: v_dual_bitop2_b32 v1, 31, v0 bitop3:0x40
    dd 0xbf42f244    ; 0505c: s_cmp_eq_f32 s68, 1.0
    dd 0xbe9a003c    ; 05060: s_mov_b32 s26, s60
    dd 0xbf870001    ; 05064: s_delay_alu instid0(VALU_DEP_1)
    dd 0xcf410022, 0x00330024, 0x0200010c    ; 05068: v_dual_add_nc_u32 v12, s34, v51 :: v_dual_add_nc_u32 v2, s36, v1
    dd 0x160866ff, 0x000000c4    ; 05074: v_mul_u32_u24_e32 v4, 0xc4, v51
    dd 0x980080c1    ; 0507c: s_cselect_b32 s0, -1, 0
    dd 0xbe84007e    ; 05080: s_mov_b32 s4, exec_lo
    dd 0x7d88183c    ; 05084: v_cmpx_gt_i32_e32 s60, v12
    dd 0xbfa501a5    ; 05088: s_cbranch_execz 421
    dd 0x340a189f    ; 0508c: v_ashrrev_i32_e32 v5, 31, v12
    dd 0xbe85007e    ; 05090: s_mov_b32 s5, exec_lo
    dd 0x7d88043d    ; 05094: v_cmpx_gt_i32_e32 s61, v2
    dd 0xbfa500cb    ; 05098: s_cbranch_execz 203
    dd 0xd6460003, 0x04110501    ; 0509c: v_lshl_add_u32 v3, v1, 2, v4
    dd 0xbf880f9f    ; 050a4: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d80000, 0x06000003    ; 050a8: ds_load_b32 v6, v3
    dd 0xd8d80c40, 0x07000003    ; 050b0: ds_load_b32 v7, v3 offset:3136
    dd 0xbfc00000    ; 050b8: s_wait_loadcnt 0x0
    dd 0xd8d81880, 0x08000003    ; 050bc: ds_load_b32 v8, v3 offset:6272
    dd 0xd8d824c0, 0x09000003    ; 050c4: ds_load_b32 v9, v3 offset:9408
    dd 0xd8d83100, 0x0a000003    ; 050cc: ds_load_b32 v10, v3 offset:12544
    dd 0xd8d83d40, 0x0b000003    ; 050d4: ds_load_b32 v11, v3 offset:15680
    dd 0xd8d84980, 0x0d000003    ; 050dc: ds_load_b32 v13, v3 offset:18816
    dd 0xbf88ff83    ; 050e4: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd8d855c0, 0x03000003    ; 050e8: ds_load_b32 v3, v3 offset:21952
    dd 0xbfc60007    ; 050f0: s_wait_dscnt 0x7
    dd 0x060c0c80    ; 050f4: v_add_f32_e32 v6, 0, v6
    dd 0xbfc60006    ; 050f8: s_wait_dscnt 0x6
    dd 0xbf8700a1    ; 050fc: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x060c0f06    ; 05100: v_add_f32_e32 v6, v6, v7
    dd 0xbfc60005    ; 05104: s_wait_dscnt 0x5
    dd 0x060c1106    ; 05108: v_add_f32_e32 v6, v6, v8
    dd 0xbfc60004    ; 0510c: s_wait_dscnt 0x4
    dd 0xbf8700a1    ; 05110: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x060c1306    ; 05114: v_add_f32_e32 v6, v6, v9
    dd 0xbfc60003    ; 05118: s_wait_dscnt 0x3
    dd 0x060c1506    ; 0511c: v_add_f32_e32 v6, v6, v10
    dd 0xbfc60002    ; 05120: s_wait_dscnt 0x2
    dd 0xbf8700a1    ; 05124: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x060c1706    ; 05128: v_add_f32_e32 v6, v6, v11
    dd 0xbfc60001    ; 0512c: s_wait_dscnt 0x1
    dd 0x060c1b06    ; 05130: v_add_f32_e32 v6, v6, v13
    dd 0xbfc60000    ; 05134: s_wait_dscnt 0x0
    dd 0xbf870091    ; 05138: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06060706    ; 0513c: v_add_f32_e32 v3, v6, v3
    dd 0xd6fc7c06, 0x040c8844    ; 05140: v_div_scale_f32 v6, null, s68, s68, v3
    dd 0xd6fc6a07, 0x040c8903    ; 05148: v_div_scale_f32 v7, vcc_lo, v3, s68, v3
    dd 0xbf8702a2    ; 05150: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(TRANS32_DEP_1)
    dd 0x7e105506    ; 05154: v_rcp_f32_e32 v8, v6
    dd 0x7e000000    ; 05158: v_nop
    dd 0xd6130009, 0x23ca1106    ; 0515c: v_fma_f32 v9, -v6, v8, 1.0
    dd 0xbf870091    ; 05164: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x56101109    ; 05168: v_fmac_f32_e32 v8, v9, v8
    dd 0x10121107    ; 0516c: v_mul_f32_e32 v9, v7, v8
    dd 0xbf870091    ; 05170: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd613000a, 0x241e1306    ; 05174: v_fma_f32 v10, -v6, v9, v7
    dd 0x5612110a    ; 0517c: v_fmac_f32_e32 v9, v10, v8
    dd 0xbf870091    ; 05180: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6130006, 0x241e1306    ; 05184: v_fma_f32 v6, -v6, v9, v7
    dd 0xd6370006, 0x04261106    ; 0518c: v_div_fmas_f32 v6, v6, v8, v9
    dd 0xbf870091    ; 05194: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6270006, 0x040c8906    ; 05198: v_div_fixup_f32 v6, v6, s68, v3
    dd 0xd5010006, 0x00020706    ; 051a0: v_cndmask_b32_e64 v6, v6, v3, s0
    dd 0xbe82007e    ; 051a8: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 051ac: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d3c0cff, 0x41a00000    ; 051b0: v_cmpx_nlt_f32_e32 0x41a00000, v6
    dd 0xbfa50051    ; 051b8: s_cbranch_execz 81
    dd 0xbf88ff83    ; 051bc: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd5080103, 0x0201ff06, 0xbfb8aa3b    ; 051c0: v_mul_f32_e64 v3, |v6|, 0xbfb8aa3b
    dd 0xd41b016a, 0x0201ff06, 0x42ce8ed0    ; 051cc: v_cmp_ngt_f32_e64 vcc_lo, |v6|, 0x42ce8ed0
    dd 0xd41e0101, 0x0201ff06, 0xc2b17218    ; 051d8: v_cmp_nlt_f32_e64 s1, |v6|, 0xc2b17218
    dd 0xbf870123    ; 051e4: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x7e104703    ; 051e8: v_rndne_f32_e32 v8, v3
    dd 0xd6130109, 0x840dff06, 0xbfb8aa3b    ; 051ec: v_fma_f32 v9, |v6|, 0xbfb8aa3b, -v3
    dd 0x08061103    ; 051f8: v_sub_f32_e32 v3, v3, v8
    dd 0xbf870122    ; 051fc: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xd6130109, 0x0425ff06, 0xb2a5705f    ; 05200: v_fma_f32 v9, |v6|, 0xb2a5705f, v9
    dd 0x7e101108    ; 0520c: v_cvt_i32_f32_e32 v8, v8
    dd 0x06061303    ; 05210: v_add_f32_e32 v3, v3, v9
    dd 0xbf8702a1    ; 05214: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(TRANS32_DEP_1)
    dd 0x7e064b03    ; 05218: v_exp_f32_e32 v3, v3
    dd 0x7e000000    ; 0521c: v_nop
    dd 0xd71c0003, 0x02021103    ; 05220: v_ldexp_f32 v3, v3, v8
    dd 0xbf870091    ; 05228: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x02060680    ; 0522c: v_cndmask_b32_e32 v3, 0, v3, vcc_lo
    dd 0xd5010003, 0x000606ff, 0x7f800000    ; 05230: v_cndmask_b32_e64 v3, 0x7f800000, v3, s1
    dd 0xbe81007e    ; 0523c: s_mov_b32 s1, exec_lo
    dd 0xbf870001    ; 05240: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d3606ff, 0x3c23d70a    ; 05244: v_cmpx_ngt_f32_e32 0x3c23d70a, v3
    dd 0x8d01017e    ; 0524c: s_xor_b32 s1, exec_lo, s1
    dd 0xbfa5001e    ; 05250: s_cbranch_execz 30
    dd 0x060e06f2    ; 05254: v_add_f32_e32 v7, 1.0, v3
    dd 0xbf870131    ; 05258: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0x7c280eff, 0x00800000    ; 0525c: v_cmp_gt_f32_e32 vcc_lo, 0x800000, v7
    dd 0xd5010008, 0x01a94080    ; 05264: v_cndmask_b32_e64 v8, 0, 32, vcc_lo
    dd 0xd5010009, 0x01a9fe80, 0x41b17218    ; 0526c: v_cndmask_b32_e64 v9, 0, 0x41b17218, vcc_lo
    dd 0xd71c0007, 0x02021107    ; 05278: v_ldexp_f32 v7, v7, v8
    dd 0xbf8702a1    ; 05280: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(TRANS32_DEP_1)
    dd 0x7e0e4f07    ; 05284: v_log_f32_e32 v7, v7
    dd 0x7e000000    ; 05288: v_nop
    dd 0x10100eff, 0x3f317217    ; 0528c: v_mul_f32_e32 v8, 0x3f317217, v7
    dd 0xd411016a, 0x0201ff07, 0x7f800000    ; 05294: v_cmp_lt_f32_e64 vcc_lo, |v7|, 0x7f800000
    dd 0xbf870092    ; 052a0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd613000a, 0x8421ff07, 0x3f317217    ; 052a4: v_fma_f32 v10, v7, 0x3f317217, -v8
    dd 0x58141507, 0x3377d1cf    ; 052b0: v_fmamk_f32 v10, v7, 0x3377d1cf, v10
    dd 0xbf870091    ; 052b8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06101508    ; 052bc: v_add_f32_e32 v8, v8, v10
    dd 0x020e1107    ; 052c0: v_cndmask_b32_e32 v7, v7, v8, vcc_lo
    dd 0xbf870001    ; 052c4: s_delay_alu instid0(VALU_DEP_1)
    dd 0x080e1307    ; 052c8: v_sub_f32_e32 v7, v7, v9
    dd 0xbe813001    ; 052cc: s_and_not1_saveexec_b32 s1, s1
    dd 0x100e06ff, 0xbeaaaaab    ; 052d0: v_mul_f32_e32 v7, 0xbeaaaaab, v3
    dd 0xbf870091    ; 052d8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x060e0ef0    ; 052dc: v_add_f32_e32 v7, 0.5, v7
    dd 0x100e0f03    ; 052e0: v_mul_f32_e32 v7, v3, v7
    dd 0xbf870091    ; 052e4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x080e0ef2    ; 052e8: v_sub_f32_e32 v7, 1.0, v7
    dd 0x100e0f03    ; 052ec: v_mul_f32_e32 v7, v3, v7
    dd 0x8c7e017e    ; 052f0: s_or_b32 exec_lo, exec_lo, s1
    dd 0x2c060c80    ; 052f4: v_max_num_f32_e32 v3, 0, v6
    dd 0xbf870001    ; 052f8: s_delay_alu instid0(VALU_DEP_1)
    dd 0x060c0f03    ; 052fc: v_add_f32_e32 v6, v3, v7
    dd 0x8c7e027e    ; 05300: s_or_b32 exec_lo, exec_lo, s2
    dd 0xd6fa0008, 0x02007b0c    ; 05304: v_mad_nc_u64_u32 v[8:9], v12, s61, 0
    dd 0xbf88ff83    ; 0530c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x3406049f    ; 05310: v_ashrrev_i32_e32 v3, 31, v2
    dd 0x7c280cff, 0x0f800000    ; 05314: v_cmp_gt_f32_e32 vcc_lo, 0xf800000, v6
    dd 0x100e0cff, 0x4f800000    ; 0531c: v_mul_f32_e32 v7, 0x4f800000, v6
    dd 0xbf870114    ; 05324: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd6350009, 0x04247b05    ; 05328: v_mad_u32 v9, v5, s61, v9
    dd 0x02140f06    ; 05330: v_cndmask_b32_e32 v10, v6, v7, vcc_lo
    dd 0xbf8701a1    ; 05334: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0x7e16670a    ; 05338: v_sqrt_f32_e32 v11, v10
    dd 0xd47e0001, 0x0201ff0a, 0x00000260    ; 0533c: v_cmp_class_f32_e64 s1, v10, 0x260
    dd 0xd6520006, 0x00c90508    ; 05348: v_lshl_add_u64 v[6:7], v[8:9], 2, s[50:51]
    dd 0xbf870291    ; 05350: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(TRANS32_DEP_1)
    dd 0xd6520006, 0x04190502    ; 05354: v_lshl_add_u64 v[6:7], v[2:3], 2, v[6:7]
    dd 0xcf4100c1, 0x000b0081, 0x08000b03    ; 0535c: v_dual_add_nc_u32 v3, -1, v11 :: v_dual_add_nc_u32 v8, 1, v11
    dd 0xbf870091    ; 05368: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf4d3103, 0x0a0b1308, 0x0d0a0b09    ; 0536c: v_dual_fma_f32 v9, -v3, v11, v10 :: v_dual_fma_f32 v13, -v8, v11, v10
    dd 0xd4160002, 0x02021280    ; 05378: v_cmp_ge_f32_e64 s2, 0, v9
    dd 0xbf870112    ; 05380: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd4110003, 0x02021a80    ; 05384: v_cmp_lt_f32_e64 s3, 0, v13
    dd 0xd5010003, 0x000a070b    ; 0538c: v_cndmask_b32_e64 v3, v11, v3, s2
    dd 0xbf870091    ; 05394: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010003, 0x000e1103    ; 05398: v_cndmask_b32_e64 v3, v3, v8, s3
    dd 0x101006ff, 0x37800000    ; 053a0: v_mul_f32_e32 v8, 0x37800000, v3
    dd 0xbf870091    ; 053a8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x02061103    ; 053ac: v_cndmask_b32_e32 v3, v3, v8, vcc_lo
    dd 0xd5010003, 0x00061503    ; 053b0: v_cndmask_b32_e64 v3, v3, v10, s1
    dd 0xbf880f9f    ; 053b8: s_wait_alu depctr_va_vdst(0)
    dd 0xee06807c, 0x01880000, 0x00000006    ; 053bc: global_store_b32 v[6:7], v3, off scope:SCOPE_DEV
    dd 0xbfc50000    ; 053c8: s_wait_xcnt 0x0
    dd 0x8c7e057e    ; 053cc: s_or_b32 exec_lo, exec_lo, s5
    dd 0x7c980290    ; 053d0: v_cmp_gt_u32_e32 vcc_lo, 16, v1
    dd 0x8b7e6a7e    ; 053d4: s_and_b32 exec_lo, exec_lo, vcc_lo
    dd 0xbfa500d1    ; 053d8: s_cbranch_execz 209
    dd 0xbf88ff83    ; 053dc: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a0604a0    ; 053e0: v_add_nc_u32_e32 v3, 32, v2
    dd 0xbf870001    ; 053e4: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7c88063d    ; 053e8: v_cmp_gt_i32_e32 vcc_lo, s61, v3
    dd 0x8b7e6a7e    ; 053ec: s_and_b32 exec_lo, exec_lo, vcc_lo
    dd 0xbfa500cb    ; 053f0: s_cbranch_execz 203
    dd 0xd6460003, 0x04110501    ; 053f4: v_lshl_add_u32 v3, v1, 2, v4
    dd 0xbf880f9f    ; 053fc: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d80080, 0x06000003    ; 05400: ds_load_b32 v6, v3 offset:128
    dd 0xd8d80cc0, 0x07000003    ; 05408: ds_load_b32 v7, v3 offset:3264
    dd 0xbfc00000    ; 05410: s_wait_loadcnt 0x0
    dd 0xd8d81900, 0x08000003    ; 05414: ds_load_b32 v8, v3 offset:6400
    dd 0xd8d82540, 0x09000003    ; 0541c: ds_load_b32 v9, v3 offset:9536
    dd 0xd8d83180, 0x0a000003    ; 05424: ds_load_b32 v10, v3 offset:12672
    dd 0xd8d83dc0, 0x0b000003    ; 0542c: ds_load_b32 v11, v3 offset:15808
    dd 0xd8d84a00, 0x0d000003    ; 05434: ds_load_b32 v13, v3 offset:18944
    dd 0xbf88ff83    ; 0543c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd8d85640, 0x03000003    ; 05440: ds_load_b32 v3, v3 offset:22080
    dd 0xbfc60007    ; 05448: s_wait_dscnt 0x7
    dd 0x060c0c80    ; 0544c: v_add_f32_e32 v6, 0, v6
    dd 0xbfc60006    ; 05450: s_wait_dscnt 0x6
    dd 0xbf8700a1    ; 05454: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x060c0f06    ; 05458: v_add_f32_e32 v6, v6, v7
    dd 0xbfc60005    ; 0545c: s_wait_dscnt 0x5
    dd 0x060c1106    ; 05460: v_add_f32_e32 v6, v6, v8
    dd 0xbfc60004    ; 05464: s_wait_dscnt 0x4
    dd 0xbf8700a1    ; 05468: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x060c1306    ; 0546c: v_add_f32_e32 v6, v6, v9
    dd 0xbfc60003    ; 05470: s_wait_dscnt 0x3
    dd 0x060c1506    ; 05474: v_add_f32_e32 v6, v6, v10
    dd 0xbfc60002    ; 05478: s_wait_dscnt 0x2
    dd 0xbf8700a1    ; 0547c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x060c1706    ; 05480: v_add_f32_e32 v6, v6, v11
    dd 0xbfc60001    ; 05484: s_wait_dscnt 0x1
    dd 0x060c1b06    ; 05488: v_add_f32_e32 v6, v6, v13
    dd 0xbfc60000    ; 0548c: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 05490: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870091    ; 05494: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06060706    ; 05498: v_add_f32_e32 v3, v6, v3
    dd 0xd6fc7c06, 0x040c8844    ; 0549c: v_div_scale_f32 v6, null, s68, s68, v3
    dd 0xd6fc6a07, 0x040c8903    ; 054a4: v_div_scale_f32 v7, vcc_lo, v3, s68, v3
    dd 0xbf8702a2    ; 054ac: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(TRANS32_DEP_1)
    dd 0x7e105506    ; 054b0: v_rcp_f32_e32 v8, v6
    dd 0x7e000000    ; 054b4: v_nop
    dd 0xd6130009, 0x23ca1106    ; 054b8: v_fma_f32 v9, -v6, v8, 1.0
    dd 0xbf870091    ; 054c0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x56101109    ; 054c4: v_fmac_f32_e32 v8, v9, v8
    dd 0x10121107    ; 054c8: v_mul_f32_e32 v9, v7, v8
    dd 0xbf870091    ; 054cc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd613000a, 0x241e1306    ; 054d0: v_fma_f32 v10, -v6, v9, v7
    dd 0x5612110a    ; 054d8: v_fmac_f32_e32 v9, v10, v8
    dd 0xbf870091    ; 054dc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6130006, 0x241e1306    ; 054e0: v_fma_f32 v6, -v6, v9, v7
    dd 0xd6370006, 0x04261106    ; 054e8: v_div_fmas_f32 v6, v6, v8, v9
    dd 0xbf870091    ; 054f0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6270006, 0x040c8906    ; 054f4: v_div_fixup_f32 v6, v6, s68, v3
    dd 0xd5010006, 0x00020706    ; 054fc: v_cndmask_b32_e64 v6, v6, v3, s0
    dd 0xbe82007e    ; 05504: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 05508: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d3c0cff, 0x41a00000    ; 0550c: v_cmpx_nlt_f32_e32 0x41a00000, v6
    dd 0xbfa50050    ; 05514: s_cbranch_execz 80
    dd 0xd5080103, 0x0201ff06, 0xbfb8aa3b    ; 05518: v_mul_f32_e64 v3, |v6|, 0xbfb8aa3b
    dd 0xd41b016a, 0x0201ff06, 0x42ce8ed0    ; 05524: v_cmp_ngt_f32_e64 vcc_lo, |v6|, 0x42ce8ed0
    dd 0xd41e0101, 0x0201ff06, 0xc2b17218    ; 05530: v_cmp_nlt_f32_e64 s1, |v6|, 0xc2b17218
    dd 0xbf870123    ; 0553c: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x7e104703    ; 05540: v_rndne_f32_e32 v8, v3
    dd 0xd6130109, 0x840dff06, 0xbfb8aa3b    ; 05544: v_fma_f32 v9, |v6|, 0xbfb8aa3b, -v3
    dd 0x08061103    ; 05550: v_sub_f32_e32 v3, v3, v8
    dd 0xbf870122    ; 05554: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xd6130109, 0x0425ff06, 0xb2a5705f    ; 05558: v_fma_f32 v9, |v6|, 0xb2a5705f, v9
    dd 0x7e101108    ; 05564: v_cvt_i32_f32_e32 v8, v8
    dd 0x06061303    ; 05568: v_add_f32_e32 v3, v3, v9
    dd 0xbf8702a1    ; 0556c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(TRANS32_DEP_1)
    dd 0x7e064b03    ; 05570: v_exp_f32_e32 v3, v3
    dd 0x7e000000    ; 05574: v_nop
    dd 0xd71c0003, 0x02021103    ; 05578: v_ldexp_f32 v3, v3, v8
    dd 0xbf870091    ; 05580: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x02060680    ; 05584: v_cndmask_b32_e32 v3, 0, v3, vcc_lo
    dd 0xd5010003, 0x000606ff, 0x7f800000    ; 05588: v_cndmask_b32_e64 v3, 0x7f800000, v3, s1
    dd 0xbe81007e    ; 05594: s_mov_b32 s1, exec_lo
    dd 0xbf870001    ; 05598: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d3606ff, 0x3c23d70a    ; 0559c: v_cmpx_ngt_f32_e32 0x3c23d70a, v3
    dd 0x8d01017e    ; 055a4: s_xor_b32 s1, exec_lo, s1
    dd 0xbfa5001e    ; 055a8: s_cbranch_execz 30
    dd 0x060e06f2    ; 055ac: v_add_f32_e32 v7, 1.0, v3
    dd 0xbf870131    ; 055b0: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0x7c280eff, 0x00800000    ; 055b4: v_cmp_gt_f32_e32 vcc_lo, 0x800000, v7
    dd 0xd5010008, 0x01a94080    ; 055bc: v_cndmask_b32_e64 v8, 0, 32, vcc_lo
    dd 0xd5010009, 0x01a9fe80, 0x41b17218    ; 055c4: v_cndmask_b32_e64 v9, 0, 0x41b17218, vcc_lo
    dd 0xd71c0007, 0x02021107    ; 055d0: v_ldexp_f32 v7, v7, v8
    dd 0xbf8702a1    ; 055d8: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(TRANS32_DEP_1)
    dd 0x7e0e4f07    ; 055dc: v_log_f32_e32 v7, v7
    dd 0x7e000000    ; 055e0: v_nop
    dd 0x10100eff, 0x3f317217    ; 055e4: v_mul_f32_e32 v8, 0x3f317217, v7
    dd 0xd411016a, 0x0201ff07, 0x7f800000    ; 055ec: v_cmp_lt_f32_e64 vcc_lo, |v7|, 0x7f800000
    dd 0xbf870092    ; 055f8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd613000a, 0x8421ff07, 0x3f317217    ; 055fc: v_fma_f32 v10, v7, 0x3f317217, -v8
    dd 0x58141507, 0x3377d1cf    ; 05608: v_fmamk_f32 v10, v7, 0x3377d1cf, v10
    dd 0xbf870091    ; 05610: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06101508    ; 05614: v_add_f32_e32 v8, v8, v10
    dd 0x020e1107    ; 05618: v_cndmask_b32_e32 v7, v7, v8, vcc_lo
    dd 0xbf870001    ; 0561c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x080e1307    ; 05620: v_sub_f32_e32 v7, v7, v9
    dd 0xbe813001    ; 05624: s_and_not1_saveexec_b32 s1, s1
    dd 0x100e06ff, 0xbeaaaaab    ; 05628: v_mul_f32_e32 v7, 0xbeaaaaab, v3
    dd 0xbf870091    ; 05630: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x060e0ef0    ; 05634: v_add_f32_e32 v7, 0.5, v7
    dd 0x100e0f03    ; 05638: v_mul_f32_e32 v7, v3, v7
    dd 0xbf870091    ; 0563c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x080e0ef2    ; 05640: v_sub_f32_e32 v7, 1.0, v7
    dd 0x100e0f03    ; 05644: v_mul_f32_e32 v7, v3, v7
    dd 0x8c7e017e    ; 05648: s_or_b32 exec_lo, exec_lo, s1
    dd 0x2c060c80    ; 0564c: v_max_num_f32_e32 v3, 0, v6
    dd 0xbf870001    ; 05650: s_delay_alu instid0(VALU_DEP_1)
    dd 0x060c0f03    ; 05654: v_add_f32_e32 v6, v3, v7
    dd 0x8c7e027e    ; 05658: s_or_b32 exec_lo, exec_lo, s2
    dd 0xd6fa0008, 0x02007b0c    ; 0565c: v_mad_nc_u64_u32 v[8:9], v12, s61, 0
    dd 0x3406049f    ; 05664: v_ashrrev_i32_e32 v3, 31, v2
    dd 0xbf870223    ; 05668: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0x7c280cff, 0x0f800000    ; 0566c: v_cmp_gt_f32_e32 vcc_lo, 0xf800000, v6
    dd 0x100e0cff, 0x4f800000    ; 05674: v_mul_f32_e32 v7, 0x4f800000, v6
    dd 0xd6350009, 0x04247b05    ; 0567c: v_mad_u32 v9, v5, s61, v9
    dd 0xbf870092    ; 05684: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x020a0f06    ; 05688: v_cndmask_b32_e32 v5, v6, v7, vcc_lo
    dd 0x7e146705    ; 0568c: v_sqrt_f32_e32 v10, v5
    dd 0xd47e0001, 0x0201ff05, 0x00000260    ; 05690: v_cmp_class_f32_e64 s1, v5, 0x260
    dd 0xbf870093    ; 0569c: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6520006, 0x00c90508    ; 056a0: v_lshl_add_u64 v[6:7], v[8:9], 2, s[50:51]
    dd 0xd6520006, 0x04190502    ; 056a8: v_lshl_add_u64 v[6:7], v[2:3], 2, v[6:7]
    dd 0xbf870095    ; 056b0: s_delay_alu instid0(TRANS32_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf4100c1, 0x000a0081, 0x08000a03    ; 056b4: v_dual_add_nc_u32 v3, -1, v10 :: v_dual_add_nc_u32 v8, 1, v10
    dd 0xcf4d3103, 0x050a1308, 0x0b050a09    ; 056c0: v_dual_fma_f32 v9, -v3, v10, v5 :: v_dual_fma_f32 v11, -v8, v10, v5
    dd 0xbf870111    ; 056cc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd4160002, 0x02021280    ; 056d0: v_cmp_ge_f32_e64 s2, 0, v9
    dd 0xd4110003, 0x02021680    ; 056d8: v_cmp_lt_f32_e64 s3, 0, v11
    dd 0xbf870092    ; 056e0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010003, 0x000a070a    ; 056e4: v_cndmask_b32_e64 v3, v10, v3, s2
    dd 0xd5010003, 0x000e1103    ; 056ec: v_cndmask_b32_e64 v3, v3, v8, s3
    dd 0xbf870091    ; 056f4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x101006ff, 0x37800000    ; 056f8: v_mul_f32_e32 v8, 0x37800000, v3
    dd 0x02061103    ; 05700: v_cndmask_b32_e32 v3, v3, v8, vcc_lo
    dd 0xbf870001    ; 05704: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd5010003, 0x00060b03    ; 05708: v_cndmask_b32_e64 v3, v3, v5, s1
    dd 0xbf880f9f    ; 05710: s_wait_alu depctr_va_vdst(0)
    dd 0xee06807c, 0x01880000, 0x00008006    ; 05714: global_store_b32 v[6:7], v3, off offset:128 scope:SCOPE_DEV
    dd 0xbfc50000    ; 05720: s_wait_xcnt 0x0
    dd 0x8c7e047e    ; 05724: s_or_b32 exec_lo, exec_lo, s4
    dd 0x4a0a1888    ; 05728: v_add_nc_u32_e32 v5, 8, v12
    dd 0xbe84007e    ; 0572c: s_mov_b32 s4, exec_lo
    dd 0xbf870001    ; 05730: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d880a3c    ; 05734: v_cmpx_gt_i32_e32 s60, v5
    dd 0xbfa501a7    ; 05738: s_cbranch_execz 423
    dd 0xbf88ff83    ; 0573c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x340c0a9f    ; 05740: v_ashrrev_i32_e32 v6, 31, v5
    dd 0xbe85007e    ; 05744: s_mov_b32 s5, exec_lo
    dd 0x7d88043d    ; 05748: v_cmpx_gt_i32_e32 s61, v2
    dd 0xbfa500cc    ; 0574c: s_cbranch_execz 204
    dd 0xd6460003, 0x04110501    ; 05750: v_lshl_add_u32 v3, v1, 2, v4
    dd 0xbf880f9f    ; 05758: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d80620, 0x07000003    ; 0575c: ds_load_b32 v7, v3 offset:1568
    dd 0xbfc00000    ; 05764: s_wait_loadcnt 0x0
    dd 0xd8d81260, 0x08000003    ; 05768: ds_load_b32 v8, v3 offset:4704
    dd 0xd8d81ea0, 0x09000003    ; 05770: ds_load_b32 v9, v3 offset:7840
    dd 0xd8d82ae0, 0x0a000003    ; 05778: ds_load_b32 v10, v3 offset:10976
    dd 0xd8d83720, 0x0b000003    ; 05780: ds_load_b32 v11, v3 offset:14112
    dd 0xd8d84360, 0x0d000003    ; 05788: ds_load_b32 v13, v3 offset:17248
    dd 0xd8d84fa0, 0x0e000003    ; 05790: ds_load_b32 v14, v3 offset:20384
    dd 0xbf88ff83    ; 05798: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd8d85be0, 0x03000003    ; 0579c: ds_load_b32 v3, v3 offset:23520
    dd 0xbfc60007    ; 057a4: s_wait_dscnt 0x7
    dd 0x060e0e80    ; 057a8: v_add_f32_e32 v7, 0, v7
    dd 0xbfc60006    ; 057ac: s_wait_dscnt 0x6
    dd 0xbf8700a1    ; 057b0: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x060e1107    ; 057b4: v_add_f32_e32 v7, v7, v8
    dd 0xbfc60005    ; 057b8: s_wait_dscnt 0x5
    dd 0x060e1307    ; 057bc: v_add_f32_e32 v7, v7, v9
    dd 0xbfc60004    ; 057c0: s_wait_dscnt 0x4
    dd 0xbf8700a1    ; 057c4: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x060e1507    ; 057c8: v_add_f32_e32 v7, v7, v10
    dd 0xbfc60003    ; 057cc: s_wait_dscnt 0x3
    dd 0x060e1707    ; 057d0: v_add_f32_e32 v7, v7, v11
    dd 0xbfc60002    ; 057d4: s_wait_dscnt 0x2
    dd 0xbf8700a1    ; 057d8: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x060e1b07    ; 057dc: v_add_f32_e32 v7, v7, v13
    dd 0xbfc60001    ; 057e0: s_wait_dscnt 0x1
    dd 0x060e1d07    ; 057e4: v_add_f32_e32 v7, v7, v14
    dd 0xbfc60000    ; 057e8: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 057ec: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870091    ; 057f0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06060707    ; 057f4: v_add_f32_e32 v3, v7, v3
    dd 0xd6fc7c07, 0x040c8844    ; 057f8: v_div_scale_f32 v7, null, s68, s68, v3
    dd 0xd6fc6a08, 0x040c8903    ; 05800: v_div_scale_f32 v8, vcc_lo, v3, s68, v3
    dd 0xbf8702a2    ; 05808: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(TRANS32_DEP_1)
    dd 0x7e125507    ; 0580c: v_rcp_f32_e32 v9, v7
    dd 0x7e000000    ; 05810: v_nop
    dd 0xd613000a, 0x23ca1307    ; 05814: v_fma_f32 v10, -v7, v9, 1.0
    dd 0xbf870091    ; 0581c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x5612130a    ; 05820: v_fmac_f32_e32 v9, v10, v9
    dd 0x10141308    ; 05824: v_mul_f32_e32 v10, v8, v9
    dd 0xbf870091    ; 05828: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd613000b, 0x24221507    ; 0582c: v_fma_f32 v11, -v7, v10, v8
    dd 0x5614130b    ; 05834: v_fmac_f32_e32 v10, v11, v9
    dd 0xbf870091    ; 05838: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6130007, 0x24221507    ; 0583c: v_fma_f32 v7, -v7, v10, v8
    dd 0xd6370007, 0x042a1307    ; 05844: v_div_fmas_f32 v7, v7, v9, v10
    dd 0xbf870091    ; 0584c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6270007, 0x040c8907    ; 05850: v_div_fixup_f32 v7, v7, s68, v3
    dd 0xd5010007, 0x00020707    ; 05858: v_cndmask_b32_e64 v7, v7, v3, s0
    dd 0xbe82007e    ; 05860: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 05864: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d3c0eff, 0x41a00000    ; 05868: v_cmpx_nlt_f32_e32 0x41a00000, v7
    dd 0xbfa50050    ; 05870: s_cbranch_execz 80
    dd 0xd5080103, 0x0201ff07, 0xbfb8aa3b    ; 05874: v_mul_f32_e64 v3, |v7|, 0xbfb8aa3b
    dd 0xd41b016a, 0x0201ff07, 0x42ce8ed0    ; 05880: v_cmp_ngt_f32_e64 vcc_lo, |v7|, 0x42ce8ed0
    dd 0xd41e0101, 0x0201ff07, 0xc2b17218    ; 0588c: v_cmp_nlt_f32_e64 s1, |v7|, 0xc2b17218
    dd 0xbf870123    ; 05898: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x7e124703    ; 0589c: v_rndne_f32_e32 v9, v3
    dd 0xd613010a, 0x840dff07, 0xbfb8aa3b    ; 058a0: v_fma_f32 v10, |v7|, 0xbfb8aa3b, -v3
    dd 0x08061303    ; 058ac: v_sub_f32_e32 v3, v3, v9
    dd 0xbf870122    ; 058b0: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xd613010a, 0x0429ff07, 0xb2a5705f    ; 058b4: v_fma_f32 v10, |v7|, 0xb2a5705f, v10
    dd 0x7e121109    ; 058c0: v_cvt_i32_f32_e32 v9, v9
    dd 0x06061503    ; 058c4: v_add_f32_e32 v3, v3, v10
    dd 0xbf8702a1    ; 058c8: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(TRANS32_DEP_1)
    dd 0x7e064b03    ; 058cc: v_exp_f32_e32 v3, v3
    dd 0x7e000000    ; 058d0: v_nop
    dd 0xd71c0003, 0x02021303    ; 058d4: v_ldexp_f32 v3, v3, v9
    dd 0xbf870091    ; 058dc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x02060680    ; 058e0: v_cndmask_b32_e32 v3, 0, v3, vcc_lo
    dd 0xd5010003, 0x000606ff, 0x7f800000    ; 058e4: v_cndmask_b32_e64 v3, 0x7f800000, v3, s1
    dd 0xbe81007e    ; 058f0: s_mov_b32 s1, exec_lo
    dd 0xbf870001    ; 058f4: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d3606ff, 0x3c23d70a    ; 058f8: v_cmpx_ngt_f32_e32 0x3c23d70a, v3
    dd 0x8d01017e    ; 05900: s_xor_b32 s1, exec_lo, s1
    dd 0xbfa5001e    ; 05904: s_cbranch_execz 30
    dd 0x061006f2    ; 05908: v_add_f32_e32 v8, 1.0, v3
    dd 0xbf870131    ; 0590c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0x7c2810ff, 0x00800000    ; 05910: v_cmp_gt_f32_e32 vcc_lo, 0x800000, v8
    dd 0xd5010009, 0x01a94080    ; 05918: v_cndmask_b32_e64 v9, 0, 32, vcc_lo
    dd 0xd501000a, 0x01a9fe80, 0x41b17218    ; 05920: v_cndmask_b32_e64 v10, 0, 0x41b17218, vcc_lo
    dd 0xd71c0008, 0x02021308    ; 0592c: v_ldexp_f32 v8, v8, v9
    dd 0xbf8702a1    ; 05934: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(TRANS32_DEP_1)
    dd 0x7e104f08    ; 05938: v_log_f32_e32 v8, v8
    dd 0x7e000000    ; 0593c: v_nop
    dd 0x101210ff, 0x3f317217    ; 05940: v_mul_f32_e32 v9, 0x3f317217, v8
    dd 0xd411016a, 0x0201ff08, 0x7f800000    ; 05948: v_cmp_lt_f32_e64 vcc_lo, |v8|, 0x7f800000
    dd 0xbf870092    ; 05954: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd613000b, 0x8425ff08, 0x3f317217    ; 05958: v_fma_f32 v11, v8, 0x3f317217, -v9
    dd 0x58161708, 0x3377d1cf    ; 05964: v_fmamk_f32 v11, v8, 0x3377d1cf, v11
    dd 0xbf870091    ; 0596c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06121709    ; 05970: v_add_f32_e32 v9, v9, v11
    dd 0x02101308    ; 05974: v_cndmask_b32_e32 v8, v8, v9, vcc_lo
    dd 0xbf870001    ; 05978: s_delay_alu instid0(VALU_DEP_1)
    dd 0x08101508    ; 0597c: v_sub_f32_e32 v8, v8, v10
    dd 0xbe813001    ; 05980: s_and_not1_saveexec_b32 s1, s1
    dd 0x101006ff, 0xbeaaaaab    ; 05984: v_mul_f32_e32 v8, 0xbeaaaaab, v3
    dd 0xbf870091    ; 0598c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x061010f0    ; 05990: v_add_f32_e32 v8, 0.5, v8
    dd 0x10101103    ; 05994: v_mul_f32_e32 v8, v3, v8
    dd 0xbf870091    ; 05998: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x081010f2    ; 0599c: v_sub_f32_e32 v8, 1.0, v8
    dd 0x10101103    ; 059a0: v_mul_f32_e32 v8, v3, v8
    dd 0x8c7e017e    ; 059a4: s_or_b32 exec_lo, exec_lo, s1
    dd 0x2c060e80    ; 059a8: v_max_num_f32_e32 v3, 0, v7
    dd 0xbf870001    ; 059ac: s_delay_alu instid0(VALU_DEP_1)
    dd 0x060e1103    ; 059b0: v_add_f32_e32 v7, v3, v8
    dd 0x8c7e027e    ; 059b4: s_or_b32 exec_lo, exec_lo, s2
    dd 0xd6fa0008, 0x02007b05    ; 059b8: v_mad_nc_u64_u32 v[8:9], v5, s61, 0
    dd 0x3406049f    ; 059c0: v_ashrrev_i32_e32 v3, 31, v2
    dd 0xbf870223    ; 059c4: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0x7c280eff, 0x0f800000    ; 059c8: v_cmp_gt_f32_e32 vcc_lo, 0xf800000, v7
    dd 0x10140eff, 0x4f800000    ; 059d0: v_mul_f32_e32 v10, 0x4f800000, v7
    dd 0xd6350009, 0x04247b06    ; 059d8: v_mad_u32 v9, v6, s61, v9
    dd 0xbf870092    ; 059e0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x020e1507    ; 059e4: v_cndmask_b32_e32 v7, v7, v10, vcc_lo
    dd 0x7e146707    ; 059e8: v_sqrt_f32_e32 v10, v7
    dd 0xd47e0001, 0x0201ff07, 0x00000260    ; 059ec: v_cmp_class_f32_e64 s1, v7, 0x260
    dd 0xbf870093    ; 059f8: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6520008, 0x00c90508    ; 059fc: v_lshl_add_u64 v[8:9], v[8:9], 2, s[50:51]
    dd 0xd6520008, 0x04210502    ; 05a04: v_lshl_add_u64 v[8:9], v[2:3], 2, v[8:9]
    dd 0xbf870095    ; 05a0c: s_delay_alu instid0(TRANS32_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf4100c1, 0x000a0081, 0x0b000a03    ; 05a10: v_dual_add_nc_u32 v3, -1, v10 :: v_dual_add_nc_u32 v11, 1, v10
    dd 0xd613000d, 0x241e1503    ; 05a1c: v_fma_f32 v13, -v3, v10, v7
    dd 0xbf870112    ; 05a24: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd613000e, 0x241e150b    ; 05a28: v_fma_f32 v14, -v11, v10, v7
    dd 0xd4160002, 0x02021a80    ; 05a30: v_cmp_ge_f32_e64 s2, 0, v13
    dd 0xbf870112    ; 05a38: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd4110003, 0x02021c80    ; 05a3c: v_cmp_lt_f32_e64 s3, 0, v14
    dd 0xd5010003, 0x000a070a    ; 05a44: v_cndmask_b32_e64 v3, v10, v3, s2
    dd 0xbf870091    ; 05a4c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010003, 0x000e1703    ; 05a50: v_cndmask_b32_e64 v3, v3, v11, s3
    dd 0x101406ff, 0x37800000    ; 05a58: v_mul_f32_e32 v10, 0x37800000, v3
    dd 0xbf870091    ; 05a60: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x02061503    ; 05a64: v_cndmask_b32_e32 v3, v3, v10, vcc_lo
    dd 0xd5010003, 0x00060f03    ; 05a68: v_cndmask_b32_e64 v3, v3, v7, s1
    dd 0xbf880f9f    ; 05a70: s_wait_alu depctr_va_vdst(0)
    dd 0xee06807c, 0x01880000, 0x00000008    ; 05a74: global_store_b32 v[8:9], v3, off scope:SCOPE_DEV
    dd 0xbfc50000    ; 05a80: s_wait_xcnt 0x0
    dd 0x8c7e057e    ; 05a84: s_or_b32 exec_lo, exec_lo, s5
    dd 0x7c980290    ; 05a88: v_cmp_gt_u32_e32 vcc_lo, 16, v1
    dd 0x8b7e6a7e    ; 05a8c: s_and_b32 exec_lo, exec_lo, vcc_lo
    dd 0xbfa500d1    ; 05a90: s_cbranch_execz 209
    dd 0xbf88ff83    ; 05a94: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a0604a0    ; 05a98: v_add_nc_u32_e32 v3, 32, v2
    dd 0xbf870001    ; 05a9c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7c88063d    ; 05aa0: v_cmp_gt_i32_e32 vcc_lo, s61, v3
    dd 0x8b7e6a7e    ; 05aa4: s_and_b32 exec_lo, exec_lo, vcc_lo
    dd 0xbfa500cb    ; 05aa8: s_cbranch_execz 203
    dd 0xd6460003, 0x04110501    ; 05aac: v_lshl_add_u32 v3, v1, 2, v4
    dd 0xbf880f9f    ; 05ab4: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d806a0, 0x04000003    ; 05ab8: ds_load_b32 v4, v3 offset:1696
    dd 0xd8d812e0, 0x07000003    ; 05ac0: ds_load_b32 v7, v3 offset:4832
    dd 0xbfc00000    ; 05ac8: s_wait_loadcnt 0x0
    dd 0xd8d81f20, 0x08000003    ; 05acc: ds_load_b32 v8, v3 offset:7968
    dd 0xd8d82b60, 0x09000003    ; 05ad4: ds_load_b32 v9, v3 offset:11104
    dd 0xd8d837a0, 0x0a000003    ; 05adc: ds_load_b32 v10, v3 offset:14240
    dd 0xd8d843e0, 0x0b000003    ; 05ae4: ds_load_b32 v11, v3 offset:17376
    dd 0xd8d85020, 0x0d000003    ; 05aec: ds_load_b32 v13, v3 offset:20512
    dd 0xbf88ff83    ; 05af4: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd8d85c60, 0x03000003    ; 05af8: ds_load_b32 v3, v3 offset:23648
    dd 0xbfc60007    ; 05b00: s_wait_dscnt 0x7
    dd 0x06080880    ; 05b04: v_add_f32_e32 v4, 0, v4
    dd 0xbfc60006    ; 05b08: s_wait_dscnt 0x6
    dd 0xbf8700a1    ; 05b0c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x06080f04    ; 05b10: v_add_f32_e32 v4, v4, v7
    dd 0xbfc60005    ; 05b14: s_wait_dscnt 0x5
    dd 0x06081104    ; 05b18: v_add_f32_e32 v4, v4, v8
    dd 0xbfc60004    ; 05b1c: s_wait_dscnt 0x4
    dd 0xbf8700a1    ; 05b20: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x06081304    ; 05b24: v_add_f32_e32 v4, v4, v9
    dd 0xbfc60003    ; 05b28: s_wait_dscnt 0x3
    dd 0x06081504    ; 05b2c: v_add_f32_e32 v4, v4, v10
    dd 0xbfc60002    ; 05b30: s_wait_dscnt 0x2
    dd 0xbf8700a1    ; 05b34: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x06081704    ; 05b38: v_add_f32_e32 v4, v4, v11
    dd 0xbfc60001    ; 05b3c: s_wait_dscnt 0x1
    dd 0x06081b04    ; 05b40: v_add_f32_e32 v4, v4, v13
    dd 0xbfc60000    ; 05b44: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 05b48: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870091    ; 05b4c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06060704    ; 05b50: v_add_f32_e32 v3, v4, v3
    dd 0xd6fc7c04, 0x040c8844    ; 05b54: v_div_scale_f32 v4, null, s68, s68, v3
    dd 0xd6fc6a07, 0x040c8903    ; 05b5c: v_div_scale_f32 v7, vcc_lo, v3, s68, v3
    dd 0xbf8702a2    ; 05b64: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(TRANS32_DEP_1)
    dd 0x7e105504    ; 05b68: v_rcp_f32_e32 v8, v4
    dd 0x7e000000    ; 05b6c: v_nop
    dd 0xd6130009, 0x23ca1104    ; 05b70: v_fma_f32 v9, -v4, v8, 1.0
    dd 0xbf870091    ; 05b78: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x56101109    ; 05b7c: v_fmac_f32_e32 v8, v9, v8
    dd 0x10121107    ; 05b80: v_mul_f32_e32 v9, v7, v8
    dd 0xbf870091    ; 05b84: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd613000a, 0x241e1304    ; 05b88: v_fma_f32 v10, -v4, v9, v7
    dd 0x5612110a    ; 05b90: v_fmac_f32_e32 v9, v10, v8
    dd 0xbf870091    ; 05b94: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6130004, 0x241e1304    ; 05b98: v_fma_f32 v4, -v4, v9, v7
    dd 0xd6370004, 0x04261104    ; 05ba0: v_div_fmas_f32 v4, v4, v8, v9
    dd 0xbf870091    ; 05ba8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6270004, 0x040c8904    ; 05bac: v_div_fixup_f32 v4, v4, s68, v3
    dd 0xd5010004, 0x00020704    ; 05bb4: v_cndmask_b32_e64 v4, v4, v3, s0
    dd 0xbe81007e    ; 05bbc: s_mov_b32 s1, exec_lo
    dd 0xbf870001    ; 05bc0: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d3c08ff, 0x41a00000    ; 05bc4: v_cmpx_nlt_f32_e32 0x41a00000, v4
    dd 0xbfa50050    ; 05bcc: s_cbranch_execz 80
    dd 0xd5080103, 0x0201ff04, 0xbfb8aa3b    ; 05bd0: v_mul_f32_e64 v3, |v4|, 0xbfb8aa3b
    dd 0xd41b016a, 0x0201ff04, 0x42ce8ed0    ; 05bdc: v_cmp_ngt_f32_e64 vcc_lo, |v4|, 0x42ce8ed0
    dd 0xd41e0100, 0x0201ff04, 0xc2b17218    ; 05be8: v_cmp_nlt_f32_e64 s0, |v4|, 0xc2b17218
    dd 0xbf870123    ; 05bf4: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x7e104703    ; 05bf8: v_rndne_f32_e32 v8, v3
    dd 0xd6130109, 0x840dff04, 0xbfb8aa3b    ; 05bfc: v_fma_f32 v9, |v4|, 0xbfb8aa3b, -v3
    dd 0x08061103    ; 05c08: v_sub_f32_e32 v3, v3, v8
    dd 0xbf870122    ; 05c0c: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xd6130109, 0x0425ff04, 0xb2a5705f    ; 05c10: v_fma_f32 v9, |v4|, 0xb2a5705f, v9
    dd 0x7e101108    ; 05c1c: v_cvt_i32_f32_e32 v8, v8
    dd 0x06061303    ; 05c20: v_add_f32_e32 v3, v3, v9
    dd 0xbf8702a1    ; 05c24: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(TRANS32_DEP_1)
    dd 0x7e064b03    ; 05c28: v_exp_f32_e32 v3, v3
    dd 0x7e000000    ; 05c2c: v_nop
    dd 0xd71c0003, 0x02021103    ; 05c30: v_ldexp_f32 v3, v3, v8
    dd 0xbf870091    ; 05c38: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x02060680    ; 05c3c: v_cndmask_b32_e32 v3, 0, v3, vcc_lo
    dd 0xd5010003, 0x000206ff, 0x7f800000    ; 05c40: v_cndmask_b32_e64 v3, 0x7f800000, v3, s0
    dd 0xbe80007e    ; 05c4c: s_mov_b32 s0, exec_lo
    dd 0xbf870001    ; 05c50: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d3606ff, 0x3c23d70a    ; 05c54: v_cmpx_ngt_f32_e32 0x3c23d70a, v3
    dd 0x8d00007e    ; 05c5c: s_xor_b32 s0, exec_lo, s0
    dd 0xbfa5001e    ; 05c60: s_cbranch_execz 30
    dd 0x060e06f2    ; 05c64: v_add_f32_e32 v7, 1.0, v3
    dd 0xbf870131    ; 05c68: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0x7c280eff, 0x00800000    ; 05c6c: v_cmp_gt_f32_e32 vcc_lo, 0x800000, v7
    dd 0xd5010008, 0x01a94080    ; 05c74: v_cndmask_b32_e64 v8, 0, 32, vcc_lo
    dd 0xd5010009, 0x01a9fe80, 0x41b17218    ; 05c7c: v_cndmask_b32_e64 v9, 0, 0x41b17218, vcc_lo
    dd 0xd71c0007, 0x02021107    ; 05c88: v_ldexp_f32 v7, v7, v8
    dd 0xbf8702a1    ; 05c90: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(TRANS32_DEP_1)
    dd 0x7e0e4f07    ; 05c94: v_log_f32_e32 v7, v7
    dd 0x7e000000    ; 05c98: v_nop
    dd 0x10100eff, 0x3f317217    ; 05c9c: v_mul_f32_e32 v8, 0x3f317217, v7
    dd 0xd411016a, 0x0201ff07, 0x7f800000    ; 05ca4: v_cmp_lt_f32_e64 vcc_lo, |v7|, 0x7f800000
    dd 0xbf870092    ; 05cb0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd613000a, 0x8421ff07, 0x3f317217    ; 05cb4: v_fma_f32 v10, v7, 0x3f317217, -v8
    dd 0x58141507, 0x3377d1cf    ; 05cc0: v_fmamk_f32 v10, v7, 0x3377d1cf, v10
    dd 0xbf870091    ; 05cc8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06101508    ; 05ccc: v_add_f32_e32 v8, v8, v10
    dd 0x020e1107    ; 05cd0: v_cndmask_b32_e32 v7, v7, v8, vcc_lo
    dd 0xbf870001    ; 05cd4: s_delay_alu instid0(VALU_DEP_1)
    dd 0x080e1307    ; 05cd8: v_sub_f32_e32 v7, v7, v9
    dd 0xbe803000    ; 05cdc: s_and_not1_saveexec_b32 s0, s0
    dd 0x100e06ff, 0xbeaaaaab    ; 05ce0: v_mul_f32_e32 v7, 0xbeaaaaab, v3
    dd 0xbf870091    ; 05ce8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x060e0ef0    ; 05cec: v_add_f32_e32 v7, 0.5, v7
    dd 0x100e0f03    ; 05cf0: v_mul_f32_e32 v7, v3, v7
    dd 0xbf870091    ; 05cf4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x080e0ef2    ; 05cf8: v_sub_f32_e32 v7, 1.0, v7
    dd 0x100e0f03    ; 05cfc: v_mul_f32_e32 v7, v3, v7
    dd 0x8c7e007e    ; 05d00: s_or_b32 exec_lo, exec_lo, s0
    dd 0x2c060880    ; 05d04: v_max_num_f32_e32 v3, 0, v4
    dd 0xbf870001    ; 05d08: s_delay_alu instid0(VALU_DEP_1)
    dd 0x06080f03    ; 05d0c: v_add_f32_e32 v4, v3, v7
    dd 0x8c7e017e    ; 05d10: s_or_b32 exec_lo, exec_lo, s1
    dd 0xd6fa0008, 0x02007b05    ; 05d14: v_mad_nc_u64_u32 v[8:9], v5, s61, 0
    dd 0x3406049f    ; 05d1c: v_ashrrev_i32_e32 v3, 31, v2
    dd 0xbf870223    ; 05d20: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0x7c2808ff, 0x0f800000    ; 05d24: v_cmp_gt_f32_e32 vcc_lo, 0xf800000, v4
    dd 0x100a08ff, 0x4f800000    ; 05d2c: v_mul_f32_e32 v5, 0x4f800000, v4
    dd 0xd6350009, 0x04247b06    ; 05d34: v_mad_u32 v9, v6, s61, v9
    dd 0xbf870092    ; 05d3c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x020c0b04    ; 05d40: v_cndmask_b32_e32 v6, v4, v5, vcc_lo
    dd 0x7e0e6706    ; 05d44: v_sqrt_f32_e32 v7, v6
    dd 0xd47e0000, 0x0201ff06, 0x00000260    ; 05d48: v_cmp_class_f32_e64 s0, v6, 0x260
    dd 0xbf870093    ; 05d54: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6520004, 0x00c90508    ; 05d58: v_lshl_add_u64 v[4:5], v[8:9], 2, s[50:51]
    dd 0xd6520002, 0x04110502    ; 05d60: v_lshl_add_u64 v[2:3], v[2:3], 2, v[4:5]
    dd 0xbf870095    ; 05d68: s_delay_alu instid0(TRANS32_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf4100c1, 0x00070081, 0x05000704    ; 05d6c: v_dual_add_nc_u32 v4, -1, v7 :: v_dual_add_nc_u32 v5, 1, v7
    dd 0xcf4d3104, 0x06071305, 0x09060708    ; 05d78: v_dual_fma_f32 v8, -v4, v7, v6 :: v_dual_fma_f32 v9, -v5, v7, v6
    dd 0xbf870111    ; 05d84: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd4160001, 0x02021080    ; 05d88: v_cmp_ge_f32_e64 s1, 0, v8
    dd 0xd4110002, 0x02021280    ; 05d90: v_cmp_lt_f32_e64 s2, 0, v9
    dd 0xbf870092    ; 05d98: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010004, 0x00060907    ; 05d9c: v_cndmask_b32_e64 v4, v7, v4, s1
    dd 0xd5010004, 0x000a0b04    ; 05da4: v_cndmask_b32_e64 v4, v4, v5, s2
    dd 0xbf870091    ; 05dac: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x100a08ff, 0x37800000    ; 05db0: v_mul_f32_e32 v5, 0x37800000, v4
    dd 0x02080b04    ; 05db8: v_cndmask_b32_e32 v4, v4, v5, vcc_lo
    dd 0xbf870001    ; 05dbc: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd5010004, 0x00020d04    ; 05dc0: v_cndmask_b32_e64 v4, v4, v6, s0
    dd 0xbf880f9f    ; 05dc8: s_wait_alu depctr_va_vdst(0)
    dd 0xee06807c, 0x02080000, 0x00008002    ; 05dcc: global_store_b32 v[2:3], v4, off offset:128 scope:SCOPE_DEV
    dd 0xbfc50000    ; 05dd8: s_wait_xcnt 0x0
    dd 0x8c7e047e    ; 05ddc: s_or_b32 exec_lo, exec_lo, s4
    dd 0xbfc10000    ; 05de0: s_wait_storecnt 0x0
    dd 0xbe804ec1    ; 05de4: s_barrier_signal -1
    dd 0xd44a0000, 0x02020080    ; 05de8: v_cmp_eq_u32_e64 s0, 0, v0
    dd 0xbf94ffff    ; 05df0: s_barrier_wait 0xffff
    dd 0xbe812000    ; 05df4: s_and_saveexec_b32 s1, s0
    dd 0xbfa50014    ; 05df8: s_cbranch_execz 20
    dd 0xbf88ff83    ; 05dfc: s_wait_alu depctr_vm_vsrc(0)
    dd 0xca1000ff, 0x02020042, 0x0004b400    ; 05e00: v_dual_mov_b32 v2, 0x4b400 :: v_dual_mov_b32 v3, s66
    dd 0x8102c143    ; 05e0c: s_add_co_i32 s2, s67, -1
    dd 0xbf870009    ; 05e10: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x7e080202    ; 05e14: v_mov_b32_e32 v4, s2
    dd 0xbf880f9f    ; 05e18: s_wait_alu depctr_va_vdst(0)
    dd 0xee0fc034, 0x02190003, 0x00000403    ; 05e1c: global_atomic_inc_u32 v3, v3, v4, s[52:53] offset:4 scale_offset th:TH_ATOMIC_RETURN scope:SCOPE_DEV
    dd 0xbfc00000    ; 05e28: s_wait_loadcnt 0x0
    dd 0x7c940602    ; 05e2c: v_cmp_eq_u32_e32 vcc_lo, s2, v3
    dd 0xbfc50000    ; 05e30: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 05e34: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd5010003, 0x01a90280    ; 05e38: v_cndmask_b32_e64 v3, 0, 1, vcc_lo
    dd 0xbf880f9f    ; 05e40: s_wait_alu depctr_va_vdst(0)
    dd 0xd8340000, 0x00000302    ; 05e44: ds_store_b32 v2, v3
    dd 0x8c7e017e    ; 05e4c: s_or_b32 exec_lo, exec_lo, s1
    dd 0xbfc60000    ; 05e50: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 05e54: s_barrier_signal -1
    dd 0xbf88ff83    ; 05e58: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e0402ff, 0x0004b400    ; 05e5c: v_mov_b32_e32 v2, 0x4b400
    dd 0xbf94ffff    ; 05e64: s_barrier_wait 0xffff
    dd 0xbf880f9f    ; 05e68: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d80000, 0x02000002    ; 05e6c: ds_load_b32 v2, v2
    dd 0xbfc60000    ; 05e74: s_wait_dscnt 0x0
    dd 0x7c940480    ; 05e78: v_cmp_eq_u32_e32 vcc_lo, 0, v2
    dd 0xbfa41a36    ; 05e7c: s_cbranch_vccnz 6710
    dd 0xbfc00000    ; 05e80: s_wait_loadcnt 0x0
    dd 0xbfc10000    ; 05e84: s_wait_storecnt 0x0
    dd 0xee0ac07c, 0x00040000, 0x00000000    ; 05e88: global_inv scope:SCOPE_SE
    dd 0xbfc00000    ; 05e94: s_wait_loadcnt 0x0
    dd 0xbf06863e    ; 05e98: s_cmp_eq_u32 s62, 6
    dd 0x980180c1    ; 05e9c: s_cselect_b32 s1, -1, 0
    dd 0xbf8704d9    ; 05ea0: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_4) | instid1(SALU_CYCLE_1)
    dd 0x8b01014a    ; 05ea4: s_and_b32 s1, s74, s1
    dd 0xbf06ff3d, 0x00000080    ; 05ea8: s_cmp_eq_u32 s61, 0x80
    dd 0x980280c1    ; 05eb0: s_cselect_b32 s2, -1, 0
    dd 0xbf06833e    ; 05eb4: s_cmp_eq_u32 s62, 3
    dd 0x980380c1    ; 05eb8: s_cselect_b32 s3, -1, 0
    dd 0x8b020302    ; 05ebc: s_and_b32 s2, s2, s3
    dd 0xbf870499    ; 05ec0: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8f1b0201    ; 05ec4: s_nor_b32 s27, s1, s2
    dd 0x8b6a1b7e    ; 05ec8: s_and_b32 vcc_lo, exec_lo, s27
    dd 0xbfa41237    ; 05ecc: s_cbranch_vccnz 4663
    dd 0xcf452082, 0x00010088, 0x34543335    ; 05ed0: v_dual_lshlrev_b32 v53, 2, v1 :: v_dual_bitop2_b32 v52, 8, v51 bitop3:0x54
    dd 0x8b6a477e    ; 05edc: s_and_b32 vcc_lo, exec_lo, s71
    dd 0xbfa4153c    ; 05ee0: s_cbranch_vccnz 5436
    dd 0xbe8900c1    ; 05ee4: s_mov_b32 s9, -1
    dd 0xbe980080    ; 05ee8: s_mov_b32 s24, 0
    dd 0x8b6a097e    ; 05eec: s_and_b32 vcc_lo, exec_lo, s9
    dd 0xbfa30abf    ; 05ef0: s_cbranch_vccz 2751
    dd 0xbe99007e    ; 05ef4: s_mov_b32 s25, exec_lo
    dd 0x7d886648    ; 05ef8: v_cmpx_gt_i32_e32 s72, v51
    dd 0xbfa50abb    ; 05efc: s_cbranch_execz 2747
    dd 0xbf88ff83    ; 05f00: s_wait_alu depctr_vm_vsrc(0)
    dd 0xca220080, 0x03026a82    ; 05f04: v_dual_mov_b32 v3, 0 :: v_dual_lshlrev_b32 v2, 2, v53
    dd 0xd4440001, 0x02026848    ; 05f0c: v_cmp_gt_i32_e64 s1, s72, v52
    dd 0x3a6c6ac0    ; 05f14: v_xor_b32_e32 v54, 64, v53
    dd 0xbf882f9f    ; 05f18: s_wait_alu depctr_va_vdst(2)
    dd 0xee05c030, 0x00000022, 0x00040002    ; 05f1c: global_load_b128 v[34:37], v2, s[48:49] offset:1024
    dd 0x50080432    ; 05f28: v_add_nc_u64_e32 v[4:5], s[50:51], v[2:3]
    dd 0xbf850001    ; 05f2c: s_clause 0x1
    dd 0xee05c030, 0x0000001c, 0x00020002    ; 05f30: global_load_b128 v[28:31], v2, s[48:49] offset:512
    dd 0xee05c030, 0x00000038, 0x00000002    ; 05f3c: global_load_b128 v[56:59], v2, s[48:49]
    dd 0xbfc50000    ; 05f48: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 05f4c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd5010002, 0x00066880    ; 05f50: v_cndmask_b32_e64 v2, 0, v52, s1
    dd 0xd6fb001a, 0x0411ff0c, 0x00000600    ; 05f58: v_mad_nc_i64_i32 v[26:27], v12, 0x600, v[4:5]
    dd 0xbf870092    ; 05f64: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a040422    ; 05f68: v_add_nc_u32_e32 v2, s34, v2
    dd 0xd6fb0020, 0x0411ff02, 0x00000600    ; 05f6c: v_mad_nc_i64_i32 v[32:33], v2, 0x600, v[4:5]
    dd 0xbf882f9f    ; 05f78: s_wait_alu depctr_va_vdst(2)
    dd 0xbf850002    ; 05f7c: s_clause 0x2
    dd 0xee05c07c, 0x00000016, 0x0004001a    ; 05f80: global_load_b128 v[22:25], v[26:27], off offset:1024
    dd 0xee05c07c, 0x00000012, 0x0002001a    ; 05f8c: global_load_b128 v[18:21], v[26:27], off offset:512
    dd 0xee05c07c, 0x0000000e, 0x0000001a    ; 05f98: global_load_b128 v[14:17], v[26:27], off
    dd 0xbf880f9f    ; 05fa4: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850002    ; 05fa8: s_clause 0x2
    dd 0xee05c07c, 0x00000002, 0x00000020    ; 05fac: global_load_b128 v[2:5], v[32:33], off
    dd 0xee05c07c, 0x00000006, 0x00020020    ; 05fb8: global_load_b128 v[6:9], v[32:33], off offset:512
    dd 0xee05c07c, 0x0000000a, 0x00040020    ; 05fc4: global_load_b128 v[10:13], v[32:33], off offset:1024
    dd 0xbfc00005    ; 05fd0: s_wait_loadcnt 0x5
    dd 0xcc294026, 0x1a024918    ; 05fd4: v_pk_add_f32 v[38:39], v[24:25], v[36:37]
    dd 0xbfc00004    ; 05fdc: s_wait_loadcnt 0x4
    dd 0xcc29402e, 0x1a023d14    ; 05fe0: v_pk_add_f32 v[46:47], v[20:21], v[30:31]
    dd 0xbfc00003    ; 05fe8: s_wait_loadcnt 0x3
    dd 0xcc29402a, 0x1a027510    ; 05fec: v_pk_add_f32 v[42:43], v[16:17], v[58:59]
    dd 0xcc294030, 0x1a023912    ; 05ff4: v_pk_add_f32 v[48:49], v[18:19], v[28:29]
    dd 0xcc29402c, 0x1a02710e    ; 05ffc: v_pk_add_f32 v[44:45], v[14:15], v[56:57]
    dd 0xcc294028, 0x1a024516    ; 06004: v_pk_add_f32 v[40:41], v[22:23], v[34:35]
    dd 0xbfc00002    ; 0600c: s_wait_loadcnt 0x2
    dd 0xbfc50003    ; 06010: s_wait_xcnt 0x3
    dd 0xbf88ff8f    ; 06014: s_wait_alu depctr_vm_vsrc(3)
    dd 0xcc29401a, 0x1a027504    ; 06018: v_pk_add_f32 v[26:27], v[4:5], v[58:59]
    dd 0xbfc00001    ; 06020: s_wait_loadcnt 0x1
    dd 0xbfc50000    ; 06024: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 06028: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcc294020, 0x1a023d08    ; 0602c: v_pk_add_f32 v[32:33], v[8:9], v[30:31]
    dd 0xcc29401e, 0x1a023906    ; 06034: v_pk_add_f32 v[30:31], v[6:7], v[28:29]
    dd 0xcc29401c, 0x1a027102    ; 0603c: v_pk_add_f32 v[28:29], v[2:3], v[56:57]
    dd 0xbfc00000    ; 06044: s_wait_loadcnt 0x0
    dd 0xcc294024, 0x1a02490c    ; 06048: v_pk_add_f32 v[36:37], v[12:13], v[36:37]
    dd 0xcc294022, 0x1a02450a    ; 06050: v_pk_add_f32 v[34:35], v[10:11], v[34:35]
    dd 0xd62a0037, 0x04aa5b2c    ; 06058: v_max3_num_f32 v55, v44, v45, v42
    dd 0xd62a0038, 0x04ba6330    ; 06060: v_max3_num_f32 v56, v48, v49, v46
    dd 0xd62a0039, 0x049a5328    ; 06068: v_max3_num_f32 v57, v40, v41, v38
    dd 0xd62a003a, 0x046a3b1c    ; 06070: v_max3_num_f32 v58, v28, v29, v26
    dd 0xd62a003b, 0x04823f1e    ; 06078: v_max3_num_f32 v59, v30, v31, v32
    dd 0xd62a003c, 0x04924722    ; 06080: v_max3_num_f32 v60, v34, v35, v36
    dd 0xd62a0037, 0x04e25737    ; 06088: v_max3_num_f32 v55, v55, v43, v56
    dd 0xbf870113    ; 06090: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd62a0038, 0x04ee373a    ; 06094: v_max3_num_f32 v56, v58, v27, v59
    dd 0xd62a0037, 0x04e65f37    ; 0609c: v_max3_num_f32 v55, v55, v47, v57
    dd 0xbf870092    ; 060a4: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd62a0038, 0x04f24338    ; 060a8: v_max3_num_f32 v56, v56, v33, v60
    dd 0xcf28a137, 0x00270138, 0x3700253b    ; 060b0: v_dual_max_num_f32 v59, v55, v39 :: v_dual_max_num_f32 v55, v56, v37
    dd 0xbf870111    ; 060bc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x7e7002fa, 0xff01613b    ; 060c0: v_mov_b32_dpp v56, v59 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0x7e7202fa, 0xff016137    ; 060c8: v_mov_b32_dpp v57, v55 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf870112    ; 060d0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x2c70713b    ; 060d4: v_max_num_f32_e32 v56, v59, v56
    dd 0x2c727337    ; 060d8: v_max_num_f32_e32 v57, v55, v57
    dd 0xbf870112    ; 060dc: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x7e7402fa, 0xff016238    ; 060e0: v_mov_b32_dpp v58, v56 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0x7e7802fa, 0xff016239    ; 060e8: v_mov_b32_dpp v60, v57 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 060f0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xca947538, 0x38387939    ; 060f4: v_dual_max_num_f32 v56, v56, v58 :: v_dual_max_num_f32 v57, v57, v60
    dd 0x7e7402fa, 0xff016438    ; 060fc: v_mov_b32_dpp v58, v56 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870092    ; 06104: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x7e7802fa, 0xff016439    ; 06108: v_mov_b32_dpp v60, v57 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xca947538, 0x38387939    ; 06110: v_dual_max_num_f32 v56, v56, v58 :: v_dual_max_num_f32 v57, v57, v60
    dd 0xbf870111    ; 06118: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x7e7402fa, 0xff016838    ; 0611c: v_mov_b32_dpp v58, v56 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0x7e7802fa, 0xff016839    ; 06124: v_mov_b32_dpp v60, v57 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf870001    ; 0612c: s_delay_alu instid0(VALU_DEP_1)
    dd 0xca947538, 0x38387939    ; 06130: v_dual_max_num_f32 v56, v56, v58 :: v_dual_max_num_f32 v57, v57, v60
    dd 0xbf880f9f    ; 06138: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x3c003836    ; 0613c: ds_bpermute_b32 v60, v54, v56
    dd 0xdacc0000, 0x3a003936    ; 06144: ds_bpermute_b32 v58, v54, v57
    dd 0xbfc60001    ; 0614c: s_wait_dscnt 0x1
    dd 0xbf88ff87    ; 06150: s_wait_alu depctr_vm_vsrc(1)
    dd 0x2c707938    ; 06154: v_max_num_f32_e32 v56, v56, v60
    dd 0xbf870001    ; 06158: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd412000d, 0x0202713b    ; 0615c: v_cmp_eq_f32_e64 s13, v59, v56
    dd 0xd412000c, 0x02027127    ; 06164: v_cmp_eq_f32_e64 s12, v39, v56
    dd 0xd412000b, 0x02027126    ; 0616c: v_cmp_eq_f32_e64 s11, v38, v56
    dd 0xd412000a, 0x02027129    ; 06174: v_cmp_eq_f32_e64 s10, v41, v56
    dd 0xd4120009, 0x02027128    ; 0617c: v_cmp_eq_f32_e64 s9, v40, v56
    dd 0xd4120008, 0x0202712f    ; 06184: v_cmp_eq_f32_e64 s8, v47, v56
    dd 0xd4120007, 0x0202712e    ; 0618c: v_cmp_eq_f32_e64 s7, v46, v56
    dd 0xd4120006, 0x02027131    ; 06194: v_cmp_eq_f32_e64 s6, v49, v56
    dd 0xd4120005, 0x02027130    ; 0619c: v_cmp_eq_f32_e64 s5, v48, v56
    dd 0xd4120004, 0x0202712b    ; 061a4: v_cmp_eq_f32_e64 s4, v43, v56
    dd 0xd4120003, 0x0202712a    ; 061ac: v_cmp_eq_f32_e64 s3, v42, v56
    dd 0xd4120002, 0x0202712d    ; 061b4: v_cmp_eq_f32_e64 s2, v45, v56
    dd 0x7c24712c    ; 061bc: v_cmp_eq_f32_e32 vcc_lo, v44, v56
    dd 0xd5010038, 0x00311680    ; 061c0: v_cndmask_b32_e64 v56, 0, 11, s12
    dd 0xbe8f080d    ; 061c8: s_ctz_i32_b32 s15, s13
    dd 0xbf07800d    ; 061cc: s_cmp_lg_u32 s13, 0
    dd 0x9824800f    ; 061d0: s_cselect_b32 s36, s15, 0
    dd 0xbf8704a1    ; 061d4: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xd5010038, 0x002d1538    ; 061d8: v_cndmask_b32_e64 v56, v56, 10, s11
    dd 0x810ec10d    ; 061e0: s_add_co_i32 s14, s13, -1
    dd 0x8b0e0e0d    ; 061e4: s_and_b32 s14, s13, s14
    dd 0xbf870091    ; 061e8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010038, 0x00291338    ; 061ec: v_cndmask_b32_e64 v56, v56, 9, s10
    dd 0xd5010038, 0x00251138    ; 061f4: v_cndmask_b32_e64 v56, v56, 8, s9
    dd 0xbf870091    ; 061fc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010038, 0x00210f38    ; 06200: v_cndmask_b32_e64 v56, v56, 7, s8
    dd 0xd5010038, 0x001d0d38    ; 06208: v_cndmask_b32_e64 v56, v56, 6, s7
    dd 0xbf870091    ; 06210: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010038, 0x00190b38    ; 06214: v_cndmask_b32_e64 v56, v56, 5, s6
    dd 0xd5010038, 0x00150938    ; 0621c: v_cndmask_b32_e64 v56, v56, 4, s5
    dd 0xbf870091    ; 06224: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010038, 0x00110738    ; 06228: v_cndmask_b32_e64 v56, v56, 3, s4
    dd 0xd5010038, 0x000d0538    ; 06230: v_cndmask_b32_e64 v56, v56, 2, s3
    dd 0xbf870091    ; 06238: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010038, 0x00090338    ; 0623c: v_cndmask_b32_e64 v56, v56, 1, s2
    dd 0xd5010038, 0x01a90138    ; 06244: v_cndmask_b32_e64 v56, v56, 0, vcc_lo
    dd 0xbf870091    ; 0624c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf452085, 0x00380083, 0x3c40383b    ; 06250: v_dual_lshlrev_b32 v59, 5, v56 :: v_dual_bitop2_b32 v60, 3, v56 bitop3:0x40
    dd 0x367676ff, 0x7fffff80    ; 0625c: v_and_b32_e32 v59, 0x7fffff80, v59
    dd 0xbf870001    ; 06264: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd658003b, 0x04d6773c    ; 06268: v_or3_b32 v59, v60, v59, v53
    dd 0xbfa2193b    ; 06270: s_cbranch_scc1 6459
    dd 0xbfc60000    ; 06274: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 06278: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf289139, 0x003a010e, 0x3a0c1939    ; 0627c: v_dual_max_num_f32 v57, v57, v58 :: v_dual_cndmask_b32 v58, v14, v25, s12
    dd 0xd760001e, 0x0200493b    ; 06288: v_readlane_b32 s30, v59, s36
    dd 0xbf870192    ; 06290: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd4120017, 0x02027337    ; 06294: v_cmp_eq_f32_e64 s23, v55, v57
    dd 0xd501003a, 0x002e313a    ; 0629c: v_cndmask_b32_e64 v58, v58, v24, s11
    dd 0xd4120016, 0x02027325    ; 062a4: v_cmp_eq_f32_e64 s22, v37, v57
    dd 0xd412000b, 0x02027324    ; 062ac: v_cmp_eq_f32_e64 s11, v36, v57
    dd 0xd412000c, 0x02027323    ; 062b4: v_cmp_eq_f32_e64 s12, v35, v57
    dd 0xd412000d, 0x02027322    ; 062bc: v_cmp_eq_f32_e64 s13, v34, v57
    dd 0xd412000e, 0x02027321    ; 062c4: v_cmp_eq_f32_e64 s14, v33, v57
    dd 0xd412000f, 0x02027320    ; 062cc: v_cmp_eq_f32_e64 s15, v32, v57
    dd 0xd4120010, 0x0202731f    ; 062d4: v_cmp_eq_f32_e64 s16, v31, v57
    dd 0xd4120011, 0x0202731e    ; 062dc: v_cmp_eq_f32_e64 s17, v30, v57
    dd 0xd4120012, 0x0202731b    ; 062e4: v_cmp_eq_f32_e64 s18, v27, v57
    dd 0xd4120013, 0x0202731a    ; 062ec: v_cmp_eq_f32_e64 s19, v26, v57
    dd 0xd4120014, 0x0202731d    ; 062f4: v_cmp_eq_f32_e64 s20, v29, v57
    dd 0xd4120015, 0x0202731c    ; 062fc: v_cmp_eq_f32_e64 s21, v28, v57
    dd 0xd5010039, 0x002a2f3a    ; 06304: v_cndmask_b32_e64 v57, v58, v23, s10
    dd 0xd501003a, 0x00591680    ; 0630c: v_cndmask_b32_e64 v58, 0, 11, s22
    dd 0xbe8a0817    ; 06314: s_ctz_i32_b32 s10, s23
    dd 0xbf078017    ; 06318: s_cmp_lg_u32 s23, 0
    dd 0xbf870112    ; 0631c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x00262d39    ; 06320: v_cndmask_b32_e64 v57, v57, v22, s9
    dd 0xd501003a, 0x002d153a    ; 06328: v_cndmask_b32_e64 v58, v58, 10, s11
    dd 0x9809800a    ; 06330: s_cselect_b32 s9, s10, 0
    dd 0x811cc117    ; 06334: s_add_co_i32 s28, s23, -1
    dd 0xbf870112    ; 06338: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x00222b39    ; 0633c: v_cndmask_b32_e64 v57, v57, v21, s8
    dd 0xd501003a, 0x0031133a    ; 06344: v_cndmask_b32_e64 v58, v58, 9, s12
    dd 0x8b081c17    ; 0634c: s_and_b32 s8, s23, s28
    dd 0xbf870112    ; 06350: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x001e2939    ; 06354: v_cndmask_b32_e64 v57, v57, v20, s7
    dd 0xd501003a, 0x0035113a    ; 0635c: v_cndmask_b32_e64 v58, v58, 8, s13
    dd 0xbf870112    ; 06364: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x001a2739    ; 06368: v_cndmask_b32_e64 v57, v57, v19, s6
    dd 0xd501003a, 0x00390f3a    ; 06370: v_cndmask_b32_e64 v58, v58, 7, s14
    dd 0xbf870112    ; 06378: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x00162539    ; 0637c: v_cndmask_b32_e64 v57, v57, v18, s5
    dd 0xd501003a, 0x003d0d3a    ; 06384: v_cndmask_b32_e64 v58, v58, 6, s15
    dd 0xbf870112    ; 0638c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x00122339    ; 06390: v_cndmask_b32_e64 v57, v57, v17, s4
    dd 0xd501003a, 0x00410b3a    ; 06398: v_cndmask_b32_e64 v58, v58, 5, s16
    dd 0xbf870112    ; 063a0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x000e2139    ; 063a4: v_cndmask_b32_e64 v57, v57, v16, s3
    dd 0xd501003a, 0x0045093a    ; 063ac: v_cndmask_b32_e64 v58, v58, 4, s17
    dd 0xbf870112    ; 063b4: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x000a1f39    ; 063b8: v_cndmask_b32_e64 v57, v57, v15, s2
    dd 0xd501003a, 0x0049073a    ; 063c0: v_cndmask_b32_e64 v58, v58, 3, s18
    dd 0xbf870112    ; 063c8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x02721d39    ; 063cc: v_cndmask_b32_e32 v57, v57, v14, vcc_lo
    dd 0xd501003a, 0x004d053a    ; 063d0: v_cndmask_b32_e64 v58, v58, 2, s19
    dd 0xbf870112    ; 063d8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd760001d, 0x02004939    ; 063dc: v_readlane_b32 s29, v57, s36
    dd 0xd5010039, 0x0051033a    ; 063e4: v_cndmask_b32_e64 v57, v58, 1, s20
    dd 0xbf870091    ; 063ec: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010039, 0x00550139    ; 063f0: v_cndmask_b32_e64 v57, v57, 0, s21
    dd 0xcf452085, 0x00390083, 0x3b40393a    ; 063f8: v_dual_lshlrev_b32 v58, 5, v57 :: v_dual_bitop2_b32 v59, 3, v57 bitop3:0x40
    dd 0xbf870091    ; 06404: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x367474ff, 0x7fffff80    ; 06408: v_and_b32_e32 v58, 0x7fffff80, v58
    dd 0xd658003a, 0x04d6753b    ; 06410: v_or3_b32 v58, v59, v58, v53
    dd 0xbfa218f8    ; 06418: s_cbranch_scc1 6392
    dd 0xd501003b, 0x005a1b02    ; 0641c: v_cndmask_b32_e64 v59, v2, v13, s22
    dd 0xbf870112    ; 06424: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd760001f, 0x0200133a    ; 06428: v_readlane_b32 s31, v58, s9
    dd 0xd501003a, 0x002e193b    ; 06430: v_cndmask_b32_e64 v58, v59, v12, s11
    dd 0xbf870091    ; 06438: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003a, 0x0032173a    ; 0643c: v_cndmask_b32_e64 v58, v58, v11, s12
    dd 0xd501003a, 0x0036153a    ; 06444: v_cndmask_b32_e64 v58, v58, v10, s13
    dd 0xbf870091    ; 0644c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003a, 0x003a133a    ; 06450: v_cndmask_b32_e64 v58, v58, v9, s14
    dd 0xd501003a, 0x003e113a    ; 06458: v_cndmask_b32_e64 v58, v58, v8, s15
    dd 0xbf870091    ; 06460: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003a, 0x00420f3a    ; 06464: v_cndmask_b32_e64 v58, v58, v7, s16
    dd 0xd501003a, 0x00460d3a    ; 0646c: v_cndmask_b32_e64 v58, v58, v6, s17
    dd 0xbf870091    ; 06474: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003a, 0x004a0b3a    ; 06478: v_cndmask_b32_e64 v58, v58, v5, s18
    dd 0xd501003a, 0x004e093a    ; 06480: v_cndmask_b32_e64 v58, v58, v4, s19
    dd 0xbf870091    ; 06488: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003a, 0x0052073a    ; 0648c: v_cndmask_b32_e64 v58, v58, v3, s20
    dd 0xd501003a, 0x0056053a    ; 06494: v_cndmask_b32_e64 v58, v58, v2, s21
    dd 0xbf870001    ; 0649c: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd760001c, 0x0200133a    ; 064a0: v_readlane_b32 s28, v58, s9
    dd 0xbe8d007e    ; 064a8: s_mov_b32 s13, exec_lo
    dd 0x7d940209    ; 064ac: v_cmpx_eq_u32_e32 s9, v1
    dd 0xbfa50047    ; 064b0: s_cbranch_execz 71
    dd 0x7c9a7287    ; 064b4: v_cmp_ne_u32_e32 vcc_lo, 7, v57
    dd 0xd44d0002, 0x02027286    ; 064b8: v_cmp_ne_u32_e64 s2, 6, v57
    dd 0xd44d0003, 0x02027285    ; 064c0: v_cmp_ne_u32_e64 s3, 5, v57
    dd 0xd44d0004, 0x02027284    ; 064c8: v_cmp_ne_u32_e64 s4, 4, v57
    dd 0xd44d0005, 0x02027283    ; 064d0: v_cmp_ne_u32_e64 s5, 3, v57
    dd 0xd44d0006, 0x02027282    ; 064d8: v_cmp_ne_u32_e64 s6, 2, v57
    dd 0xd44d0007, 0x02027281    ; 064e0: v_cmp_ne_u32_e64 s7, 1, v57
    dd 0xd44d0008, 0x02027280    ; 064e8: v_cmp_ne_u32_e64 s8, 0, v57
    dd 0xd44d0009, 0x0202728b    ; 064f0: v_cmp_ne_u32_e64 s9, 11, v57
    dd 0xd44d000a, 0x0202728a    ; 064f8: v_cmp_ne_u32_e64 s10, 10, v57
    dd 0xd44d000b, 0x02027289    ; 06500: v_cmp_ne_u32_e64 s11, 9, v57
    dd 0xd44d000c, 0x02027288    ; 06508: v_cmp_ne_u32_e64 s12, 8, v57
    dd 0x024242ff, 0xff800000    ; 06510: v_cndmask_b32_e32 v33, 0xff800000, v33, vcc_lo
    dd 0xd5010020, 0x000a40ff, 0xff800000    ; 06518: v_cndmask_b32_e64 v32, 0xff800000, v32, s2
    dd 0xd501001f, 0x000e3eff, 0xff800000    ; 06524: v_cndmask_b32_e64 v31, 0xff800000, v31, s3
    dd 0xd501001e, 0x00123cff, 0xff800000    ; 06530: v_cndmask_b32_e64 v30, 0xff800000, v30, s4
    dd 0xd501001b, 0x001636ff, 0xff800000    ; 0653c: v_cndmask_b32_e64 v27, 0xff800000, v27, s5
    dd 0xd501001a, 0x001a34ff, 0xff800000    ; 06548: v_cndmask_b32_e64 v26, 0xff800000, v26, s6
    dd 0xd501001d, 0x001e3aff, 0xff800000    ; 06554: v_cndmask_b32_e64 v29, 0xff800000, v29, s7
    dd 0xd501001c, 0x002238ff, 0xff800000    ; 06560: v_cndmask_b32_e64 v28, 0xff800000, v28, s8
    dd 0xd5010025, 0x00264aff, 0xff800000    ; 0656c: v_cndmask_b32_e64 v37, 0xff800000, v37, s9
    dd 0xd5010024, 0x002a48ff, 0xff800000    ; 06578: v_cndmask_b32_e64 v36, 0xff800000, v36, s10
    dd 0xd5010023, 0x002e46ff, 0xff800000    ; 06584: v_cndmask_b32_e64 v35, 0xff800000, v35, s11
    dd 0xd5010022, 0x003244ff, 0xff800000    ; 06590: v_cndmask_b32_e64 v34, 0xff800000, v34, s12
    dd 0xd62a0037, 0x046a3b1c    ; 0659c: v_max3_num_f32 v55, v28, v29, v26
    dd 0xd62a0039, 0x04823f1e    ; 065a4: v_max3_num_f32 v57, v30, v31, v32
    dd 0xbf870113    ; 065ac: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd62a003a, 0x04924722    ; 065b0: v_max3_num_f32 v58, v34, v35, v36
    dd 0xd62a0037, 0x04e63737    ; 065b8: v_max3_num_f32 v55, v55, v27, v57
    dd 0xbf870091    ; 065c0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd62a0037, 0x04ea4337    ; 065c4: v_max3_num_f32 v55, v55, v33, v58
    dd 0x2c6e4b37    ; 065cc: v_max_num_f32_e32 v55, v55, v37
    dd 0x8c7e0d7e    ; 065d0: s_or_b32 exec_lo, exec_lo, s13
    dd 0xbf870001    ; 065d4: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7e7202fa, 0xff016137    ; 065d8: v_mov_b32_dpp v57, v55 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0x7c940224    ; 065e0: v_cmp_eq_u32_e32 vcc_lo, s36, v1
    dd 0xd44d0002, 0x02027080    ; 065e4: v_cmp_ne_u32_e64 s2, 0, v56
    dd 0xd44d0003, 0x02027081    ; 065ec: v_cmp_ne_u32_e64 s3, 1, v56
    dd 0xd44d0004, 0x02027082    ; 065f4: v_cmp_ne_u32_e64 s4, 2, v56
    dd 0xd44d0005, 0x02027083    ; 065fc: v_cmp_ne_u32_e64 s5, 3, v56
    dd 0xd44d0006, 0x02027084    ; 06604: v_cmp_ne_u32_e64 s6, 4, v56
    dd 0xd44d0007, 0x02027085    ; 0660c: v_cmp_ne_u32_e64 s7, 5, v56
    dd 0xd44d0008, 0x02027086    ; 06614: v_cmp_ne_u32_e64 s8, 6, v56
    dd 0xd44d0009, 0x02027087    ; 0661c: v_cmp_ne_u32_e64 s9, 7, v56
    dd 0xd44d000a, 0x02027088    ; 06624: v_cmp_ne_u32_e64 s10, 8, v56
    dd 0xd44d000b, 0x02027089    ; 0662c: v_cmp_ne_u32_e64 s11, 9, v56
    dd 0xd44d000c, 0x0202708a    ; 06634: v_cmp_ne_u32_e64 s12, 10, v56
    dd 0xd44d000d, 0x0202708b    ; 0663c: v_cmp_ne_u32_e64 s13, 11, v56
    dd 0xd5010038, 0x000a58ff, 0xff800000    ; 06644: v_cndmask_b32_e64 v56, 0xff800000, v44, s2
    dd 0xd501003a, 0x000e5aff, 0xff800000    ; 06650: v_cndmask_b32_e64 v58, 0xff800000, v45, s3
    dd 0xd501003b, 0x001254ff, 0xff800000    ; 0665c: v_cndmask_b32_e64 v59, 0xff800000, v42, s4
    dd 0xd501003c, 0x001656ff, 0xff800000    ; 06668: v_cndmask_b32_e64 v60, 0xff800000, v43, s5
    dd 0xd501003d, 0x001a60ff, 0xff800000    ; 06674: v_cndmask_b32_e64 v61, 0xff800000, v48, s6
    dd 0xd501003e, 0x001e62ff, 0xff800000    ; 06680: v_cndmask_b32_e64 v62, 0xff800000, v49, s7
    dd 0xd501003f, 0x00225cff, 0xff800000    ; 0668c: v_cndmask_b32_e64 v63, 0xff800000, v46, s8
    dd 0xd5010040, 0x00265eff, 0xff800000    ; 06698: v_cndmask_b32_e64 v64, 0xff800000, v47, s9
    dd 0xd5010041, 0x002a50ff, 0xff800000    ; 066a4: v_cndmask_b32_e64 v65, 0xff800000, v40, s10
    dd 0xd5010042, 0x002e52ff, 0xff800000    ; 066b0: v_cndmask_b32_e64 v66, 0xff800000, v41, s11
    dd 0xd5010043, 0x00324cff, 0xff800000    ; 066bc: v_cndmask_b32_e64 v67, 0xff800000, v38, s12
    dd 0xbe8200ff, 0xff800000    ; 066c8: s_mov_b32 s2, 0xff800000
    dd 0xbf8701b9    ; 066d0: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(VALU_DEP_3)
    dd 0xcf24a002, 0x0d270137, 0x39003944    ; 066d4: v_dual_cndmask_b32 v68, s2, v39, s13 :: v_dual_max_num_f32 v57, v55, v57
    dd 0xca52812f, 0x2f2e7f2e    ; 066e0: v_dual_cndmask_b32 v47, v47, v64 :: v_dual_cndmask_b32 v46, v46, v63
    dd 0xca527d31, 0x31307b30    ; 066e8: v_dual_cndmask_b32 v49, v49, v62 :: v_dual_cndmask_b32 v48, v48, v61
    dd 0x7e7a02fa, 0xff016239    ; 066f0: v_mov_b32_dpp v61, v57 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xca52792b, 0x2b2a772a    ; 066f8: v_dual_cndmask_b32 v43, v43, v60 :: v_dual_cndmask_b32 v42, v42, v59
    dd 0xca52752d, 0x2d2c712c    ; 06700: v_dual_cndmask_b32 v45, v45, v58 :: v_dual_cndmask_b32 v44, v44, v56
    dd 0xca528927, 0x27268726    ; 06708: v_dual_cndmask_b32 v39, v39, v68 :: v_dual_cndmask_b32 v38, v38, v67
    dd 0xca528529, 0x29288328    ; 06710: v_dual_cndmask_b32 v41, v41, v66 :: v_dual_cndmask_b32 v40, v40, v65
    dd 0xbf870233    ; 06718: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(VALU_DEP_4)
    dd 0xd62a0038, 0x04aa5b2c    ; 0671c: v_max3_num_f32 v56, v44, v45, v42
    dd 0xd62a003a, 0x04ba6330    ; 06724: v_max3_num_f32 v58, v48, v49, v46
    dd 0x2c727b39    ; 0672c: v_max_num_f32_e32 v57, v57, v61
    dd 0xd62a003b, 0x049a5328    ; 06730: v_max3_num_f32 v59, v40, v41, v38
    dd 0xbf870193    ; 06738: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd62a0038, 0x04ea5738    ; 0673c: v_max3_num_f32 v56, v56, v43, v58
    dd 0x7e7402fa, 0xff016439    ; 06744: v_mov_b32_dpp v58, v57 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870092    ; 0674c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd62a0038, 0x04ee5f38    ; 06750: v_max3_num_f32 v56, v56, v47, v59
    dd 0xca947539, 0x39384f38    ; 06758: v_dual_max_num_f32 v57, v57, v58 :: v_dual_max_num_f32 v56, v56, v39
    dd 0xbf870111    ; 06760: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x7e7402fa, 0xff016839    ; 06764: v_mov_b32_dpp v58, v57 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0x7e7602fa, 0xff016138    ; 0676c: v_mov_b32_dpp v59, v56 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf8700c1    ; 06774: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_1)
    dd 0xcf28a139, 0x003a0138, 0x3b003b39    ; 06778: v_dual_max_num_f32 v57, v57, v58 :: v_dual_max_num_f32 v59, v56, v59
    dd 0xbf880f9f    ; 06784: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x3a003936    ; 06788: ds_bpermute_b32 v58, v54, v57
    dd 0x7e7802fa, 0xff01623b    ; 06790: v_mov_b32_dpp v60, v59 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0x2c76793b    ; 06798: v_max_num_f32_e32 v59, v59, v60
    dd 0xbf870091    ; 0679c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x7e7802fa, 0xff01643b    ; 067a0: v_mov_b32_dpp v60, v59 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0x2c76793b    ; 067a8: v_max_num_f32_e32 v59, v59, v60
    dd 0xbf870091    ; 067ac: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x7e7802fa, 0xff01683b    ; 067b0: v_mov_b32_dpp v60, v59 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0x2c76793b    ; 067b8: v_max_num_f32_e32 v59, v59, v60
    dd 0xbf880f9f    ; 067bc: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x3c003b36    ; 067c0: ds_bpermute_b32 v60, v54, v59
    dd 0xbfc60000    ; 067c8: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 067cc: s_wait_alu depctr_vm_vsrc(0)
    dd 0x2c76793b    ; 067d0: v_max_num_f32_e32 v59, v59, v60
    dd 0xbf870001    ; 067d4: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd412000d, 0x02027738    ; 067d8: v_cmp_eq_f32_e64 s13, v56, v59
    dd 0xd412000c, 0x02027727    ; 067e0: v_cmp_eq_f32_e64 s12, v39, v59
    dd 0xd412000b, 0x02027726    ; 067e8: v_cmp_eq_f32_e64 s11, v38, v59
    dd 0xd412000a, 0x02027729    ; 067f0: v_cmp_eq_f32_e64 s10, v41, v59
    dd 0xd4120009, 0x02027728    ; 067f8: v_cmp_eq_f32_e64 s9, v40, v59
    dd 0xd4120008, 0x0202772f    ; 06800: v_cmp_eq_f32_e64 s8, v47, v59
    dd 0xd4120007, 0x0202772e    ; 06808: v_cmp_eq_f32_e64 s7, v46, v59
    dd 0xd4120006, 0x02027731    ; 06810: v_cmp_eq_f32_e64 s6, v49, v59
    dd 0xd4120005, 0x02027730    ; 06818: v_cmp_eq_f32_e64 s5, v48, v59
    dd 0xd4120004, 0x0202772b    ; 06820: v_cmp_eq_f32_e64 s4, v43, v59
    dd 0xd4120003, 0x0202772a    ; 06828: v_cmp_eq_f32_e64 s3, v42, v59
    dd 0xd4120002, 0x0202772d    ; 06830: v_cmp_eq_f32_e64 s2, v45, v59
    dd 0x7c24772c    ; 06838: v_cmp_eq_f32_e32 vcc_lo, v44, v59
    dd 0xd5010038, 0x00311680    ; 0683c: v_cndmask_b32_e64 v56, 0, 11, s12
    dd 0xbe8f080d    ; 06844: s_ctz_i32_b32 s15, s13
    dd 0xbf07800d    ; 06848: s_cmp_lg_u32 s13, 0
    dd 0x9828800f    ; 0684c: s_cselect_b32 s40, s15, 0
    dd 0xbf8704a1    ; 06850: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xd5010038, 0x002d1538    ; 06854: v_cndmask_b32_e64 v56, v56, 10, s11
    dd 0x810ec10d    ; 0685c: s_add_co_i32 s14, s13, -1
    dd 0x8b0e0e0d    ; 06860: s_and_b32 s14, s13, s14
    dd 0xbf870091    ; 06864: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010038, 0x00291338    ; 06868: v_cndmask_b32_e64 v56, v56, 9, s10
    dd 0xd5010038, 0x00251138    ; 06870: v_cndmask_b32_e64 v56, v56, 8, s9
    dd 0xbf870091    ; 06878: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010038, 0x00210f38    ; 0687c: v_cndmask_b32_e64 v56, v56, 7, s8
    dd 0xd5010038, 0x001d0d38    ; 06884: v_cndmask_b32_e64 v56, v56, 6, s7
    dd 0xbf870091    ; 0688c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010038, 0x00190b38    ; 06890: v_cndmask_b32_e64 v56, v56, 5, s6
    dd 0xd5010038, 0x00150938    ; 06898: v_cndmask_b32_e64 v56, v56, 4, s5
    dd 0xbf870091    ; 068a0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010038, 0x00110738    ; 068a4: v_cndmask_b32_e64 v56, v56, 3, s4
    dd 0xd5010038, 0x000d0538    ; 068ac: v_cndmask_b32_e64 v56, v56, 2, s3
    dd 0xbf870091    ; 068b4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010038, 0x00090338    ; 068b8: v_cndmask_b32_e64 v56, v56, 1, s2
    dd 0xd5010038, 0x01a90138    ; 068c0: v_cndmask_b32_e64 v56, v56, 0, vcc_lo
    dd 0xbf870091    ; 068c8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf452085, 0x00380083, 0x3c40383b    ; 068cc: v_dual_lshlrev_b32 v59, 5, v56 :: v_dual_bitop2_b32 v60, 3, v56 bitop3:0x40
    dd 0x367676ff, 0x7fffff80    ; 068d8: v_and_b32_e32 v59, 0x7fffff80, v59
    dd 0xbf870001    ; 068e0: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd658003b, 0x04d6773c    ; 068e4: v_or3_b32 v59, v60, v59, v53
    dd 0xbfa217e8    ; 068ec: s_cbranch_scc1 6120
    dd 0xcf289139, 0x003a010e, 0x3a0c1939    ; 068f0: v_dual_max_num_f32 v57, v57, v58 :: v_dual_cndmask_b32 v58, v14, v25, s12
    dd 0xbf870112    ; 068fc: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd7600026, 0x0200513b    ; 06900: v_readlane_b32 s38, v59, s40
    dd 0xd4120017, 0x02027337    ; 06908: v_cmp_eq_f32_e64 s23, v55, v57
    dd 0xbf870003    ; 06910: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd501003a, 0x002e313a    ; 06914: v_cndmask_b32_e64 v58, v58, v24, s11
    dd 0xd4120016, 0x02027325    ; 0691c: v_cmp_eq_f32_e64 s22, v37, v57
    dd 0xd412000b, 0x02027324    ; 06924: v_cmp_eq_f32_e64 s11, v36, v57
    dd 0xd412000c, 0x02027323    ; 0692c: v_cmp_eq_f32_e64 s12, v35, v57
    dd 0xd412000d, 0x02027322    ; 06934: v_cmp_eq_f32_e64 s13, v34, v57
    dd 0xd412000e, 0x02027321    ; 0693c: v_cmp_eq_f32_e64 s14, v33, v57
    dd 0xd412000f, 0x02027320    ; 06944: v_cmp_eq_f32_e64 s15, v32, v57
    dd 0xd4120010, 0x0202731f    ; 0694c: v_cmp_eq_f32_e64 s16, v31, v57
    dd 0xd4120011, 0x0202731e    ; 06954: v_cmp_eq_f32_e64 s17, v30, v57
    dd 0xd4120012, 0x0202731b    ; 0695c: v_cmp_eq_f32_e64 s18, v27, v57
    dd 0xd4120013, 0x0202731a    ; 06964: v_cmp_eq_f32_e64 s19, v26, v57
    dd 0xd4120014, 0x0202731d    ; 0696c: v_cmp_eq_f32_e64 s20, v29, v57
    dd 0xd4120015, 0x0202731c    ; 06974: v_cmp_eq_f32_e64 s21, v28, v57
    dd 0xd5010039, 0x002a2f3a    ; 0697c: v_cndmask_b32_e64 v57, v58, v23, s10
    dd 0xd501003a, 0x00591680    ; 06984: v_cndmask_b32_e64 v58, 0, 11, s22
    dd 0xbe8a0817    ; 0698c: s_ctz_i32_b32 s10, s23
    dd 0xbf078017    ; 06990: s_cmp_lg_u32 s23, 0
    dd 0xbf870112    ; 06994: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x00262d39    ; 06998: v_cndmask_b32_e64 v57, v57, v22, s9
    dd 0xd501003a, 0x002d153a    ; 069a0: v_cndmask_b32_e64 v58, v58, 10, s11
    dd 0x9809800a    ; 069a8: s_cselect_b32 s9, s10, 0
    dd 0x8124c117    ; 069ac: s_add_co_i32 s36, s23, -1
    dd 0xbf870112    ; 069b0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x00222b39    ; 069b4: v_cndmask_b32_e64 v57, v57, v21, s8
    dd 0xd501003a, 0x0031133a    ; 069bc: v_cndmask_b32_e64 v58, v58, 9, s12
    dd 0x8b082417    ; 069c4: s_and_b32 s8, s23, s36
    dd 0xbf870112    ; 069c8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x001e2939    ; 069cc: v_cndmask_b32_e64 v57, v57, v20, s7
    dd 0xd501003a, 0x0035113a    ; 069d4: v_cndmask_b32_e64 v58, v58, 8, s13
    dd 0xbf870112    ; 069dc: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x001a2739    ; 069e0: v_cndmask_b32_e64 v57, v57, v19, s6
    dd 0xd501003a, 0x00390f3a    ; 069e8: v_cndmask_b32_e64 v58, v58, 7, s14
    dd 0xbf870112    ; 069f0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x00162539    ; 069f4: v_cndmask_b32_e64 v57, v57, v18, s5
    dd 0xd501003a, 0x003d0d3a    ; 069fc: v_cndmask_b32_e64 v58, v58, 6, s15
    dd 0xbf870112    ; 06a04: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x00122339    ; 06a08: v_cndmask_b32_e64 v57, v57, v17, s4
    dd 0xd501003a, 0x00410b3a    ; 06a10: v_cndmask_b32_e64 v58, v58, 5, s16
    dd 0xbf870112    ; 06a18: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x000e2139    ; 06a1c: v_cndmask_b32_e64 v57, v57, v16, s3
    dd 0xd501003a, 0x0045093a    ; 06a24: v_cndmask_b32_e64 v58, v58, 4, s17
    dd 0xbf870112    ; 06a2c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x000a1f39    ; 06a30: v_cndmask_b32_e64 v57, v57, v15, s2
    dd 0xd501003a, 0x0049073a    ; 06a38: v_cndmask_b32_e64 v58, v58, 3, s18
    dd 0xbf870112    ; 06a40: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x02721d39    ; 06a44: v_cndmask_b32_e32 v57, v57, v14, vcc_lo
    dd 0xd501003a, 0x004d053a    ; 06a48: v_cndmask_b32_e64 v58, v58, 2, s19
    dd 0xbf870112    ; 06a50: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd7600025, 0x02005139    ; 06a54: v_readlane_b32 s37, v57, s40
    dd 0xd5010039, 0x0051033a    ; 06a5c: v_cndmask_b32_e64 v57, v58, 1, s20
    dd 0xbf870091    ; 06a64: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010039, 0x00550139    ; 06a68: v_cndmask_b32_e64 v57, v57, 0, s21
    dd 0xcf452085, 0x00390083, 0x3b40393a    ; 06a70: v_dual_lshlrev_b32 v58, 5, v57 :: v_dual_bitop2_b32 v59, 3, v57 bitop3:0x40
    dd 0xbf870091    ; 06a7c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x367474ff, 0x7fffff80    ; 06a80: v_and_b32_e32 v58, 0x7fffff80, v58
    dd 0xd658003a, 0x04d6753b    ; 06a88: v_or3_b32 v58, v59, v58, v53
    dd 0xbfa217a6    ; 06a90: s_cbranch_scc1 6054
    dd 0xd501003b, 0x005a1b02    ; 06a94: v_cndmask_b32_e64 v59, v2, v13, s22
    dd 0xbf870112    ; 06a9c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd7600027, 0x0200133a    ; 06aa0: v_readlane_b32 s39, v58, s9
    dd 0xd501003a, 0x002e193b    ; 06aa8: v_cndmask_b32_e64 v58, v59, v12, s11
    dd 0xbf870091    ; 06ab0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003a, 0x0032173a    ; 06ab4: v_cndmask_b32_e64 v58, v58, v11, s12
    dd 0xd501003a, 0x0036153a    ; 06abc: v_cndmask_b32_e64 v58, v58, v10, s13
    dd 0xbf870091    ; 06ac4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003a, 0x003a133a    ; 06ac8: v_cndmask_b32_e64 v58, v58, v9, s14
    dd 0xd501003a, 0x003e113a    ; 06ad0: v_cndmask_b32_e64 v58, v58, v8, s15
    dd 0xbf870091    ; 06ad8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003a, 0x00420f3a    ; 06adc: v_cndmask_b32_e64 v58, v58, v7, s16
    dd 0xd501003a, 0x00460d3a    ; 06ae4: v_cndmask_b32_e64 v58, v58, v6, s17
    dd 0xbf870091    ; 06aec: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003a, 0x004a0b3a    ; 06af0: v_cndmask_b32_e64 v58, v58, v5, s18
    dd 0xd501003a, 0x004e093a    ; 06af8: v_cndmask_b32_e64 v58, v58, v4, s19
    dd 0xbf870091    ; 06b00: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003a, 0x0052073a    ; 06b04: v_cndmask_b32_e64 v58, v58, v3, s20
    dd 0xd501003a, 0x0056053a    ; 06b0c: v_cndmask_b32_e64 v58, v58, v2, s21
    dd 0xbf870001    ; 06b14: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd7600024, 0x0200133a    ; 06b18: v_readlane_b32 s36, v58, s9
    dd 0xbe8d007e    ; 06b20: s_mov_b32 s13, exec_lo
    dd 0x7d940209    ; 06b24: v_cmpx_eq_u32_e32 s9, v1
    dd 0xbfa50047    ; 06b28: s_cbranch_execz 71
    dd 0x7c9a7287    ; 06b2c: v_cmp_ne_u32_e32 vcc_lo, 7, v57
    dd 0xd44d0002, 0x02027286    ; 06b30: v_cmp_ne_u32_e64 s2, 6, v57
    dd 0xd44d0003, 0x02027285    ; 06b38: v_cmp_ne_u32_e64 s3, 5, v57
    dd 0xd44d0004, 0x02027284    ; 06b40: v_cmp_ne_u32_e64 s4, 4, v57
    dd 0xd44d0005, 0x02027283    ; 06b48: v_cmp_ne_u32_e64 s5, 3, v57
    dd 0xd44d0006, 0x02027282    ; 06b50: v_cmp_ne_u32_e64 s6, 2, v57
    dd 0xd44d0007, 0x02027281    ; 06b58: v_cmp_ne_u32_e64 s7, 1, v57
    dd 0xd44d0008, 0x02027280    ; 06b60: v_cmp_ne_u32_e64 s8, 0, v57
    dd 0xd44d0009, 0x0202728b    ; 06b68: v_cmp_ne_u32_e64 s9, 11, v57
    dd 0xd44d000a, 0x0202728a    ; 06b70: v_cmp_ne_u32_e64 s10, 10, v57
    dd 0xd44d000b, 0x02027289    ; 06b78: v_cmp_ne_u32_e64 s11, 9, v57
    dd 0xd44d000c, 0x02027288    ; 06b80: v_cmp_ne_u32_e64 s12, 8, v57
    dd 0x024242ff, 0xff800000    ; 06b88: v_cndmask_b32_e32 v33, 0xff800000, v33, vcc_lo
    dd 0xd5010020, 0x000a40ff, 0xff800000    ; 06b90: v_cndmask_b32_e64 v32, 0xff800000, v32, s2
    dd 0xd501001f, 0x000e3eff, 0xff800000    ; 06b9c: v_cndmask_b32_e64 v31, 0xff800000, v31, s3
    dd 0xd501001e, 0x00123cff, 0xff800000    ; 06ba8: v_cndmask_b32_e64 v30, 0xff800000, v30, s4
    dd 0xd501001b, 0x001636ff, 0xff800000    ; 06bb4: v_cndmask_b32_e64 v27, 0xff800000, v27, s5
    dd 0xd501001a, 0x001a34ff, 0xff800000    ; 06bc0: v_cndmask_b32_e64 v26, 0xff800000, v26, s6
    dd 0xd501001d, 0x001e3aff, 0xff800000    ; 06bcc: v_cndmask_b32_e64 v29, 0xff800000, v29, s7
    dd 0xd501001c, 0x002238ff, 0xff800000    ; 06bd8: v_cndmask_b32_e64 v28, 0xff800000, v28, s8
    dd 0xd5010025, 0x00264aff, 0xff800000    ; 06be4: v_cndmask_b32_e64 v37, 0xff800000, v37, s9
    dd 0xd5010024, 0x002a48ff, 0xff800000    ; 06bf0: v_cndmask_b32_e64 v36, 0xff800000, v36, s10
    dd 0xd5010023, 0x002e46ff, 0xff800000    ; 06bfc: v_cndmask_b32_e64 v35, 0xff800000, v35, s11
    dd 0xd5010022, 0x003244ff, 0xff800000    ; 06c08: v_cndmask_b32_e64 v34, 0xff800000, v34, s12
    dd 0xd62a0037, 0x046a3b1c    ; 06c14: v_max3_num_f32 v55, v28, v29, v26
    dd 0xd62a0039, 0x04823f1e    ; 06c1c: v_max3_num_f32 v57, v30, v31, v32
    dd 0xbf870113    ; 06c24: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd62a003a, 0x04924722    ; 06c28: v_max3_num_f32 v58, v34, v35, v36
    dd 0xd62a0037, 0x04e63737    ; 06c30: v_max3_num_f32 v55, v55, v27, v57
    dd 0xbf870091    ; 06c38: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd62a0037, 0x04ea4337    ; 06c3c: v_max3_num_f32 v55, v55, v33, v58
    dd 0x2c6e4b37    ; 06c44: v_max_num_f32_e32 v55, v55, v37
    dd 0x8c7e0d7e    ; 06c48: s_or_b32 exec_lo, exec_lo, s13
    dd 0xbf870001    ; 06c4c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7e7202fa, 0xff016137    ; 06c50: v_mov_b32_dpp v57, v55 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0x7c940228    ; 06c58: v_cmp_eq_u32_e32 vcc_lo, s40, v1
    dd 0xd44d0002, 0x02027080    ; 06c5c: v_cmp_ne_u32_e64 s2, 0, v56
    dd 0xd44d0003, 0x02027081    ; 06c64: v_cmp_ne_u32_e64 s3, 1, v56
    dd 0xd44d0004, 0x02027082    ; 06c6c: v_cmp_ne_u32_e64 s4, 2, v56
    dd 0xd44d0005, 0x02027083    ; 06c74: v_cmp_ne_u32_e64 s5, 3, v56
    dd 0xd44d0006, 0x02027084    ; 06c7c: v_cmp_ne_u32_e64 s6, 4, v56
    dd 0xd44d0007, 0x02027085    ; 06c84: v_cmp_ne_u32_e64 s7, 5, v56
    dd 0xd44d0008, 0x02027086    ; 06c8c: v_cmp_ne_u32_e64 s8, 6, v56
    dd 0xd44d0009, 0x02027087    ; 06c94: v_cmp_ne_u32_e64 s9, 7, v56
    dd 0xd44d000a, 0x02027088    ; 06c9c: v_cmp_ne_u32_e64 s10, 8, v56
    dd 0xd44d000b, 0x02027089    ; 06ca4: v_cmp_ne_u32_e64 s11, 9, v56
    dd 0xd44d000c, 0x0202708a    ; 06cac: v_cmp_ne_u32_e64 s12, 10, v56
    dd 0xd44d000d, 0x0202708b    ; 06cb4: v_cmp_ne_u32_e64 s13, 11, v56
    dd 0xd5010038, 0x000a58ff, 0xff800000    ; 06cbc: v_cndmask_b32_e64 v56, 0xff800000, v44, s2
    dd 0xd501003a, 0x000e5aff, 0xff800000    ; 06cc8: v_cndmask_b32_e64 v58, 0xff800000, v45, s3
    dd 0xd501003b, 0x001254ff, 0xff800000    ; 06cd4: v_cndmask_b32_e64 v59, 0xff800000, v42, s4
    dd 0xd501003c, 0x001656ff, 0xff800000    ; 06ce0: v_cndmask_b32_e64 v60, 0xff800000, v43, s5
    dd 0xd501003d, 0x001a60ff, 0xff800000    ; 06cec: v_cndmask_b32_e64 v61, 0xff800000, v48, s6
    dd 0xd501003e, 0x001e62ff, 0xff800000    ; 06cf8: v_cndmask_b32_e64 v62, 0xff800000, v49, s7
    dd 0xd501003f, 0x00225cff, 0xff800000    ; 06d04: v_cndmask_b32_e64 v63, 0xff800000, v46, s8
    dd 0xd5010040, 0x00265eff, 0xff800000    ; 06d10: v_cndmask_b32_e64 v64, 0xff800000, v47, s9
    dd 0xd5010041, 0x002a50ff, 0xff800000    ; 06d1c: v_cndmask_b32_e64 v65, 0xff800000, v40, s10
    dd 0xd5010042, 0x002e52ff, 0xff800000    ; 06d28: v_cndmask_b32_e64 v66, 0xff800000, v41, s11
    dd 0xd5010043, 0x00324cff, 0xff800000    ; 06d34: v_cndmask_b32_e64 v67, 0xff800000, v38, s12
    dd 0xbe8200ff, 0xff800000    ; 06d40: s_mov_b32 s2, 0xff800000
    dd 0xbf8701b9    ; 06d48: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(VALU_DEP_3)
    dd 0xcf24a002, 0x0d270137, 0x39003944    ; 06d4c: v_dual_cndmask_b32 v68, s2, v39, s13 :: v_dual_max_num_f32 v57, v55, v57
    dd 0xca52812f, 0x2f2e7f2e    ; 06d58: v_dual_cndmask_b32 v47, v47, v64 :: v_dual_cndmask_b32 v46, v46, v63
    dd 0xca527d31, 0x31307b30    ; 06d60: v_dual_cndmask_b32 v49, v49, v62 :: v_dual_cndmask_b32 v48, v48, v61
    dd 0x7e7a02fa, 0xff016239    ; 06d68: v_mov_b32_dpp v61, v57 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xca52792b, 0x2b2a772a    ; 06d70: v_dual_cndmask_b32 v43, v43, v60 :: v_dual_cndmask_b32 v42, v42, v59
    dd 0xca52752d, 0x2d2c712c    ; 06d78: v_dual_cndmask_b32 v45, v45, v58 :: v_dual_cndmask_b32 v44, v44, v56
    dd 0xca528927, 0x27268726    ; 06d80: v_dual_cndmask_b32 v39, v39, v68 :: v_dual_cndmask_b32 v38, v38, v67
    dd 0xca528529, 0x29288328    ; 06d88: v_dual_cndmask_b32 v41, v41, v66 :: v_dual_cndmask_b32 v40, v40, v65
    dd 0xbf870233    ; 06d90: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(VALU_DEP_4)
    dd 0xd62a0038, 0x04aa5b2c    ; 06d94: v_max3_num_f32 v56, v44, v45, v42
    dd 0xd62a003a, 0x04ba6330    ; 06d9c: v_max3_num_f32 v58, v48, v49, v46
    dd 0x2c727b39    ; 06da4: v_max_num_f32_e32 v57, v57, v61
    dd 0xd62a003b, 0x049a5328    ; 06da8: v_max3_num_f32 v59, v40, v41, v38
    dd 0xbf870193    ; 06db0: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd62a0038, 0x04ea5738    ; 06db4: v_max3_num_f32 v56, v56, v43, v58
    dd 0x7e7402fa, 0xff016439    ; 06dbc: v_mov_b32_dpp v58, v57 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870092    ; 06dc4: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd62a0038, 0x04ee5f38    ; 06dc8: v_max3_num_f32 v56, v56, v47, v59
    dd 0xca947539, 0x39384f38    ; 06dd0: v_dual_max_num_f32 v57, v57, v58 :: v_dual_max_num_f32 v56, v56, v39
    dd 0xbf870111    ; 06dd8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x7e7402fa, 0xff016839    ; 06ddc: v_mov_b32_dpp v58, v57 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0x7e7602fa, 0xff016138    ; 06de4: v_mov_b32_dpp v59, v56 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf8700c1    ; 06dec: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_1)
    dd 0xcf28a139, 0x003a0138, 0x3b003b39    ; 06df0: v_dual_max_num_f32 v57, v57, v58 :: v_dual_max_num_f32 v59, v56, v59
    dd 0xbf880f9f    ; 06dfc: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x3a003936    ; 06e00: ds_bpermute_b32 v58, v54, v57
    dd 0x7e7802fa, 0xff01623b    ; 06e08: v_mov_b32_dpp v60, v59 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0x2c76793b    ; 06e10: v_max_num_f32_e32 v59, v59, v60
    dd 0xbf870091    ; 06e14: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x7e7802fa, 0xff01643b    ; 06e18: v_mov_b32_dpp v60, v59 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0x2c76793b    ; 06e20: v_max_num_f32_e32 v59, v59, v60
    dd 0xbf870091    ; 06e24: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x7e7802fa, 0xff01683b    ; 06e28: v_mov_b32_dpp v60, v59 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0x2c76793b    ; 06e30: v_max_num_f32_e32 v59, v59, v60
    dd 0xbf880f9f    ; 06e34: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x3c003b36    ; 06e38: ds_bpermute_b32 v60, v54, v59
    dd 0xbfc60000    ; 06e40: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 06e44: s_wait_alu depctr_vm_vsrc(0)
    dd 0x2c76793b    ; 06e48: v_max_num_f32_e32 v59, v59, v60
    dd 0xbf870001    ; 06e4c: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd412000d, 0x02027738    ; 06e50: v_cmp_eq_f32_e64 s13, v56, v59
    dd 0xd412000c, 0x02027727    ; 06e58: v_cmp_eq_f32_e64 s12, v39, v59
    dd 0xd412000b, 0x02027726    ; 06e60: v_cmp_eq_f32_e64 s11, v38, v59
    dd 0xd412000a, 0x02027729    ; 06e68: v_cmp_eq_f32_e64 s10, v41, v59
    dd 0xd4120009, 0x02027728    ; 06e70: v_cmp_eq_f32_e64 s9, v40, v59
    dd 0xd4120008, 0x0202772f    ; 06e78: v_cmp_eq_f32_e64 s8, v47, v59
    dd 0xd4120007, 0x0202772e    ; 06e80: v_cmp_eq_f32_e64 s7, v46, v59
    dd 0xd4120006, 0x02027731    ; 06e88: v_cmp_eq_f32_e64 s6, v49, v59
    dd 0xd4120005, 0x02027730    ; 06e90: v_cmp_eq_f32_e64 s5, v48, v59
    dd 0xd4120004, 0x0202772b    ; 06e98: v_cmp_eq_f32_e64 s4, v43, v59
    dd 0xd4120003, 0x0202772a    ; 06ea0: v_cmp_eq_f32_e64 s3, v42, v59
    dd 0xd4120002, 0x0202772d    ; 06ea8: v_cmp_eq_f32_e64 s2, v45, v59
    dd 0x7c24772c    ; 06eb0: v_cmp_eq_f32_e32 vcc_lo, v44, v59
    dd 0xd5010038, 0x00311680    ; 06eb4: v_cndmask_b32_e64 v56, 0, 11, s12
    dd 0xbe8f080d    ; 06ebc: s_ctz_i32_b32 s15, s13
    dd 0xbf07800d    ; 06ec0: s_cmp_lg_u32 s13, 0
    dd 0x982c800f    ; 06ec4: s_cselect_b32 s44, s15, 0
    dd 0xbf8704a1    ; 06ec8: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xd5010038, 0x002d1538    ; 06ecc: v_cndmask_b32_e64 v56, v56, 10, s11
    dd 0x810ec10d    ; 06ed4: s_add_co_i32 s14, s13, -1
    dd 0x8b0e0e0d    ; 06ed8: s_and_b32 s14, s13, s14
    dd 0xbf870091    ; 06edc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010038, 0x00291338    ; 06ee0: v_cndmask_b32_e64 v56, v56, 9, s10
    dd 0xd5010038, 0x00251138    ; 06ee8: v_cndmask_b32_e64 v56, v56, 8, s9
    dd 0xbf870091    ; 06ef0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010038, 0x00210f38    ; 06ef4: v_cndmask_b32_e64 v56, v56, 7, s8
    dd 0xd5010038, 0x001d0d38    ; 06efc: v_cndmask_b32_e64 v56, v56, 6, s7
    dd 0xbf870091    ; 06f04: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010038, 0x00190b38    ; 06f08: v_cndmask_b32_e64 v56, v56, 5, s6
    dd 0xd5010038, 0x00150938    ; 06f10: v_cndmask_b32_e64 v56, v56, 4, s5
    dd 0xbf870091    ; 06f18: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010038, 0x00110738    ; 06f1c: v_cndmask_b32_e64 v56, v56, 3, s4
    dd 0xd5010038, 0x000d0538    ; 06f24: v_cndmask_b32_e64 v56, v56, 2, s3
    dd 0xbf870091    ; 06f2c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010038, 0x00090338    ; 06f30: v_cndmask_b32_e64 v56, v56, 1, s2
    dd 0xd5010038, 0x01a90138    ; 06f38: v_cndmask_b32_e64 v56, v56, 0, vcc_lo
    dd 0xbf870091    ; 06f40: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf452085, 0x00380083, 0x3c40383b    ; 06f44: v_dual_lshlrev_b32 v59, 5, v56 :: v_dual_bitop2_b32 v60, 3, v56 bitop3:0x40
    dd 0x367676ff, 0x7fffff80    ; 06f50: v_and_b32_e32 v59, 0x7fffff80, v59
    dd 0xbf870001    ; 06f58: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd658003b, 0x04d6773c    ; 06f5c: v_or3_b32 v59, v60, v59, v53
    dd 0xbfa21696    ; 06f64: s_cbranch_scc1 5782
    dd 0xcf289139, 0x003a010e, 0x3a0c1939    ; 06f68: v_dual_max_num_f32 v57, v57, v58 :: v_dual_cndmask_b32 v58, v14, v25, s12
    dd 0xbf870112    ; 06f74: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd7600029, 0x0200593b    ; 06f78: v_readlane_b32 s41, v59, s44
    dd 0xd4120017, 0x02027337    ; 06f80: v_cmp_eq_f32_e64 s23, v55, v57
    dd 0xbf870003    ; 06f88: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd501003a, 0x002e313a    ; 06f8c: v_cndmask_b32_e64 v58, v58, v24, s11
    dd 0xd4120016, 0x02027325    ; 06f94: v_cmp_eq_f32_e64 s22, v37, v57
    dd 0xd412000b, 0x02027324    ; 06f9c: v_cmp_eq_f32_e64 s11, v36, v57
    dd 0xd412000c, 0x02027323    ; 06fa4: v_cmp_eq_f32_e64 s12, v35, v57
    dd 0xd412000d, 0x02027322    ; 06fac: v_cmp_eq_f32_e64 s13, v34, v57
    dd 0xd412000e, 0x02027321    ; 06fb4: v_cmp_eq_f32_e64 s14, v33, v57
    dd 0xd412000f, 0x02027320    ; 06fbc: v_cmp_eq_f32_e64 s15, v32, v57
    dd 0xd4120010, 0x0202731f    ; 06fc4: v_cmp_eq_f32_e64 s16, v31, v57
    dd 0xd4120011, 0x0202731e    ; 06fcc: v_cmp_eq_f32_e64 s17, v30, v57
    dd 0xd4120012, 0x0202731b    ; 06fd4: v_cmp_eq_f32_e64 s18, v27, v57
    dd 0xd4120013, 0x0202731a    ; 06fdc: v_cmp_eq_f32_e64 s19, v26, v57
    dd 0xd4120014, 0x0202731d    ; 06fe4: v_cmp_eq_f32_e64 s20, v29, v57
    dd 0xd4120015, 0x0202731c    ; 06fec: v_cmp_eq_f32_e64 s21, v28, v57
    dd 0xd5010039, 0x002a2f3a    ; 06ff4: v_cndmask_b32_e64 v57, v58, v23, s10
    dd 0xd501003a, 0x00591680    ; 06ffc: v_cndmask_b32_e64 v58, 0, 11, s22
    dd 0xbe8a0817    ; 07004: s_ctz_i32_b32 s10, s23
    dd 0xbf078017    ; 07008: s_cmp_lg_u32 s23, 0
    dd 0xbf870112    ; 0700c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x00262d39    ; 07010: v_cndmask_b32_e64 v57, v57, v22, s9
    dd 0xd501003a, 0x002d153a    ; 07018: v_cndmask_b32_e64 v58, v58, 10, s11
    dd 0x9809800a    ; 07020: s_cselect_b32 s9, s10, 0
    dd 0x8128c117    ; 07024: s_add_co_i32 s40, s23, -1
    dd 0xbf870112    ; 07028: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x00222b39    ; 0702c: v_cndmask_b32_e64 v57, v57, v21, s8
    dd 0xd501003a, 0x0031133a    ; 07034: v_cndmask_b32_e64 v58, v58, 9, s12
    dd 0x8b082817    ; 0703c: s_and_b32 s8, s23, s40
    dd 0xbf870112    ; 07040: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x001e2939    ; 07044: v_cndmask_b32_e64 v57, v57, v20, s7
    dd 0xd501003a, 0x0035113a    ; 0704c: v_cndmask_b32_e64 v58, v58, 8, s13
    dd 0xbf870112    ; 07054: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x001a2739    ; 07058: v_cndmask_b32_e64 v57, v57, v19, s6
    dd 0xd501003a, 0x00390f3a    ; 07060: v_cndmask_b32_e64 v58, v58, 7, s14
    dd 0xbf870112    ; 07068: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x00162539    ; 0706c: v_cndmask_b32_e64 v57, v57, v18, s5
    dd 0xd501003a, 0x003d0d3a    ; 07074: v_cndmask_b32_e64 v58, v58, 6, s15
    dd 0xbf870112    ; 0707c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x00122339    ; 07080: v_cndmask_b32_e64 v57, v57, v17, s4
    dd 0xd501003a, 0x00410b3a    ; 07088: v_cndmask_b32_e64 v58, v58, 5, s16
    dd 0xbf870112    ; 07090: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x000e2139    ; 07094: v_cndmask_b32_e64 v57, v57, v16, s3
    dd 0xd501003a, 0x0045093a    ; 0709c: v_cndmask_b32_e64 v58, v58, 4, s17
    dd 0xbf870112    ; 070a4: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x000a1f39    ; 070a8: v_cndmask_b32_e64 v57, v57, v15, s2
    dd 0xd501003a, 0x0049073a    ; 070b0: v_cndmask_b32_e64 v58, v58, 3, s18
    dd 0xbf870112    ; 070b8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x02721d39    ; 070bc: v_cndmask_b32_e32 v57, v57, v14, vcc_lo
    dd 0xd501003a, 0x004d053a    ; 070c0: v_cndmask_b32_e64 v58, v58, 2, s19
    dd 0xbf870112    ; 070c8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd760002a, 0x02005939    ; 070cc: v_readlane_b32 s42, v57, s44
    dd 0xd5010039, 0x0051033a    ; 070d4: v_cndmask_b32_e64 v57, v58, 1, s20
    dd 0xbf870091    ; 070dc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010039, 0x00550139    ; 070e0: v_cndmask_b32_e64 v57, v57, 0, s21
    dd 0xcf452085, 0x00390083, 0x3b40393a    ; 070e8: v_dual_lshlrev_b32 v58, 5, v57 :: v_dual_bitop2_b32 v59, 3, v57 bitop3:0x40
    dd 0xbf870091    ; 070f4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x367474ff, 0x7fffff80    ; 070f8: v_and_b32_e32 v58, 0x7fffff80, v58
    dd 0xd658003a, 0x04d6753b    ; 07100: v_or3_b32 v58, v59, v58, v53
    dd 0xbfa21654    ; 07108: s_cbranch_scc1 5716
    dd 0xd501003b, 0x005a1b02    ; 0710c: v_cndmask_b32_e64 v59, v2, v13, s22
    dd 0xbf870112    ; 07114: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd760002b, 0x0200133a    ; 07118: v_readlane_b32 s43, v58, s9
    dd 0xd501003a, 0x002e193b    ; 07120: v_cndmask_b32_e64 v58, v59, v12, s11
    dd 0xbf870091    ; 07128: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003a, 0x0032173a    ; 0712c: v_cndmask_b32_e64 v58, v58, v11, s12
    dd 0xd501003a, 0x0036153a    ; 07134: v_cndmask_b32_e64 v58, v58, v10, s13
    dd 0xbf870091    ; 0713c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003a, 0x003a133a    ; 07140: v_cndmask_b32_e64 v58, v58, v9, s14
    dd 0xd501003a, 0x003e113a    ; 07148: v_cndmask_b32_e64 v58, v58, v8, s15
    dd 0xbf870091    ; 07150: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003a, 0x00420f3a    ; 07154: v_cndmask_b32_e64 v58, v58, v7, s16
    dd 0xd501003a, 0x00460d3a    ; 0715c: v_cndmask_b32_e64 v58, v58, v6, s17
    dd 0xbf870091    ; 07164: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003a, 0x004a0b3a    ; 07168: v_cndmask_b32_e64 v58, v58, v5, s18
    dd 0xd501003a, 0x004e093a    ; 07170: v_cndmask_b32_e64 v58, v58, v4, s19
    dd 0xbf870091    ; 07178: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003a, 0x0052073a    ; 0717c: v_cndmask_b32_e64 v58, v58, v3, s20
    dd 0xd501003a, 0x0056053a    ; 07184: v_cndmask_b32_e64 v58, v58, v2, s21
    dd 0xbf870001    ; 0718c: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd7600028, 0x0200133a    ; 07190: v_readlane_b32 s40, v58, s9
    dd 0xbe8d007e    ; 07198: s_mov_b32 s13, exec_lo
    dd 0x7d940209    ; 0719c: v_cmpx_eq_u32_e32 s9, v1
    dd 0xbfa50047    ; 071a0: s_cbranch_execz 71
    dd 0x7c9a7287    ; 071a4: v_cmp_ne_u32_e32 vcc_lo, 7, v57
    dd 0xd44d0002, 0x02027286    ; 071a8: v_cmp_ne_u32_e64 s2, 6, v57
    dd 0xd44d0003, 0x02027285    ; 071b0: v_cmp_ne_u32_e64 s3, 5, v57
    dd 0xd44d0004, 0x02027284    ; 071b8: v_cmp_ne_u32_e64 s4, 4, v57
    dd 0xd44d0005, 0x02027283    ; 071c0: v_cmp_ne_u32_e64 s5, 3, v57
    dd 0xd44d0006, 0x02027282    ; 071c8: v_cmp_ne_u32_e64 s6, 2, v57
    dd 0xd44d0007, 0x02027281    ; 071d0: v_cmp_ne_u32_e64 s7, 1, v57
    dd 0xd44d0008, 0x02027280    ; 071d8: v_cmp_ne_u32_e64 s8, 0, v57
    dd 0xd44d0009, 0x0202728b    ; 071e0: v_cmp_ne_u32_e64 s9, 11, v57
    dd 0xd44d000a, 0x0202728a    ; 071e8: v_cmp_ne_u32_e64 s10, 10, v57
    dd 0xd44d000b, 0x02027289    ; 071f0: v_cmp_ne_u32_e64 s11, 9, v57
    dd 0xd44d000c, 0x02027288    ; 071f8: v_cmp_ne_u32_e64 s12, 8, v57
    dd 0x024242ff, 0xff800000    ; 07200: v_cndmask_b32_e32 v33, 0xff800000, v33, vcc_lo
    dd 0xd5010020, 0x000a40ff, 0xff800000    ; 07208: v_cndmask_b32_e64 v32, 0xff800000, v32, s2
    dd 0xd501001f, 0x000e3eff, 0xff800000    ; 07214: v_cndmask_b32_e64 v31, 0xff800000, v31, s3
    dd 0xd501001e, 0x00123cff, 0xff800000    ; 07220: v_cndmask_b32_e64 v30, 0xff800000, v30, s4
    dd 0xd501001b, 0x001636ff, 0xff800000    ; 0722c: v_cndmask_b32_e64 v27, 0xff800000, v27, s5
    dd 0xd501001a, 0x001a34ff, 0xff800000    ; 07238: v_cndmask_b32_e64 v26, 0xff800000, v26, s6
    dd 0xd501001d, 0x001e3aff, 0xff800000    ; 07244: v_cndmask_b32_e64 v29, 0xff800000, v29, s7
    dd 0xd501001c, 0x002238ff, 0xff800000    ; 07250: v_cndmask_b32_e64 v28, 0xff800000, v28, s8
    dd 0xd5010025, 0x00264aff, 0xff800000    ; 0725c: v_cndmask_b32_e64 v37, 0xff800000, v37, s9
    dd 0xd5010024, 0x002a48ff, 0xff800000    ; 07268: v_cndmask_b32_e64 v36, 0xff800000, v36, s10
    dd 0xd5010023, 0x002e46ff, 0xff800000    ; 07274: v_cndmask_b32_e64 v35, 0xff800000, v35, s11
    dd 0xd5010022, 0x003244ff, 0xff800000    ; 07280: v_cndmask_b32_e64 v34, 0xff800000, v34, s12
    dd 0xd62a0037, 0x046a3b1c    ; 0728c: v_max3_num_f32 v55, v28, v29, v26
    dd 0xd62a0039, 0x04823f1e    ; 07294: v_max3_num_f32 v57, v30, v31, v32
    dd 0xbf870113    ; 0729c: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd62a003a, 0x04924722    ; 072a0: v_max3_num_f32 v58, v34, v35, v36
    dd 0xd62a0037, 0x04e63737    ; 072a8: v_max3_num_f32 v55, v55, v27, v57
    dd 0xbf870091    ; 072b0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd62a0037, 0x04ea4337    ; 072b4: v_max3_num_f32 v55, v55, v33, v58
    dd 0x2c6e4b37    ; 072bc: v_max_num_f32_e32 v55, v55, v37
    dd 0x8c7e0d7e    ; 072c0: s_or_b32 exec_lo, exec_lo, s13
    dd 0xbf870001    ; 072c4: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7e7202fa, 0xff016137    ; 072c8: v_mov_b32_dpp v57, v55 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0x7c94022c    ; 072d0: v_cmp_eq_u32_e32 vcc_lo, s44, v1
    dd 0xd44d0002, 0x02027080    ; 072d4: v_cmp_ne_u32_e64 s2, 0, v56
    dd 0xd44d0003, 0x02027081    ; 072dc: v_cmp_ne_u32_e64 s3, 1, v56
    dd 0xd44d0004, 0x02027082    ; 072e4: v_cmp_ne_u32_e64 s4, 2, v56
    dd 0xd44d0005, 0x02027083    ; 072ec: v_cmp_ne_u32_e64 s5, 3, v56
    dd 0xd44d0006, 0x02027084    ; 072f4: v_cmp_ne_u32_e64 s6, 4, v56
    dd 0xd44d0007, 0x02027085    ; 072fc: v_cmp_ne_u32_e64 s7, 5, v56
    dd 0xd44d0008, 0x02027086    ; 07304: v_cmp_ne_u32_e64 s8, 6, v56
    dd 0xd44d0009, 0x02027087    ; 0730c: v_cmp_ne_u32_e64 s9, 7, v56
    dd 0xd44d000a, 0x02027088    ; 07314: v_cmp_ne_u32_e64 s10, 8, v56
    dd 0xd44d000b, 0x02027089    ; 0731c: v_cmp_ne_u32_e64 s11, 9, v56
    dd 0xd44d000c, 0x0202708a    ; 07324: v_cmp_ne_u32_e64 s12, 10, v56
    dd 0xd44d000d, 0x0202708b    ; 0732c: v_cmp_ne_u32_e64 s13, 11, v56
    dd 0xd5010038, 0x000a58ff, 0xff800000    ; 07334: v_cndmask_b32_e64 v56, 0xff800000, v44, s2
    dd 0xd501003a, 0x000e5aff, 0xff800000    ; 07340: v_cndmask_b32_e64 v58, 0xff800000, v45, s3
    dd 0xd501003b, 0x001254ff, 0xff800000    ; 0734c: v_cndmask_b32_e64 v59, 0xff800000, v42, s4
    dd 0xd501003c, 0x001656ff, 0xff800000    ; 07358: v_cndmask_b32_e64 v60, 0xff800000, v43, s5
    dd 0xd501003d, 0x001a60ff, 0xff800000    ; 07364: v_cndmask_b32_e64 v61, 0xff800000, v48, s6
    dd 0xd501003e, 0x001e62ff, 0xff800000    ; 07370: v_cndmask_b32_e64 v62, 0xff800000, v49, s7
    dd 0xd501003f, 0x00225cff, 0xff800000    ; 0737c: v_cndmask_b32_e64 v63, 0xff800000, v46, s8
    dd 0xd5010040, 0x00265eff, 0xff800000    ; 07388: v_cndmask_b32_e64 v64, 0xff800000, v47, s9
    dd 0xd5010041, 0x002a50ff, 0xff800000    ; 07394: v_cndmask_b32_e64 v65, 0xff800000, v40, s10
    dd 0xd5010042, 0x002e52ff, 0xff800000    ; 073a0: v_cndmask_b32_e64 v66, 0xff800000, v41, s11
    dd 0xd5010043, 0x00324cff, 0xff800000    ; 073ac: v_cndmask_b32_e64 v67, 0xff800000, v38, s12
    dd 0xbe8200ff, 0xff800000    ; 073b8: s_mov_b32 s2, 0xff800000
    dd 0xbf8701b9    ; 073c0: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(VALU_DEP_3)
    dd 0xcf24a002, 0x0d270137, 0x45003944    ; 073c4: v_dual_cndmask_b32 v68, s2, v39, s13 :: v_dual_max_num_f32 v69, v55, v57
    dd 0xca52812f, 0x2f2e7f2e    ; 073d0: v_dual_cndmask_b32 v47, v47, v64 :: v_dual_cndmask_b32 v46, v46, v63
    dd 0xca527d31, 0x31307b30    ; 073d8: v_dual_cndmask_b32 v49, v49, v62 :: v_dual_cndmask_b32 v48, v48, v61
    dd 0x7e7a02fa, 0xff016245    ; 073e0: v_mov_b32_dpp v61, v69 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xca52792b, 0x2b2a772a    ; 073e8: v_dual_cndmask_b32 v43, v43, v60 :: v_dual_cndmask_b32 v42, v42, v59
    dd 0xca52752d, 0x2d2c712c    ; 073f0: v_dual_cndmask_b32 v45, v45, v58 :: v_dual_cndmask_b32 v44, v44, v56
    dd 0xca528927, 0x38388726    ; 073f8: v_dual_cndmask_b32 v56, v39, v68 :: v_dual_cndmask_b32 v57, v38, v67
    dd 0xca528529, 0x293a8328    ; 07400: v_dual_cndmask_b32 v41, v41, v66 :: v_dual_cndmask_b32 v58, v40, v65
    dd 0xbf870233    ; 07408: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(VALU_DEP_4)
    dd 0xd62a0026, 0x04aa5b2c    ; 0740c: v_max3_num_f32 v38, v44, v45, v42
    dd 0xd62a0027, 0x04ba6330    ; 07414: v_max3_num_f32 v39, v48, v49, v46
    dd 0x2c507b45    ; 0741c: v_max_num_f32_e32 v40, v69, v61
    dd 0xd62a003b, 0x04e6533a    ; 07420: v_max3_num_f32 v59, v58, v41, v57
    dd 0xbf870193    ; 07428: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd62a0026, 0x049e5726    ; 0742c: v_max3_num_f32 v38, v38, v43, v39
    dd 0x7e4e02fa, 0xff016428    ; 07434: v_mov_b32_dpp v39, v40 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870092    ; 0743c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd62a0026, 0x04ee5f26    ; 07440: v_max3_num_f32 v38, v38, v47, v59
    dd 0xca944f28, 0x27267126    ; 07448: v_dual_max_num_f32 v39, v40, v39 :: v_dual_max_num_f32 v38, v38, v56
    dd 0xbf870111    ; 07450: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x7e5002fa, 0xff016827    ; 07454: v_mov_b32_dpp v40, v39 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0x7e7602fa, 0xff016126    ; 0745c: v_mov_b32_dpp v59, v38 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf8700c1    ; 07464: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_1)
    dd 0xcf28a127, 0x00280126, 0x3b003b27    ; 07468: v_dual_max_num_f32 v39, v39, v40 :: v_dual_max_num_f32 v59, v38, v59
    dd 0xbf880f9f    ; 07474: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x28002736    ; 07478: ds_bpermute_b32 v40, v54, v39
    dd 0x7e7802fa, 0xff01623b    ; 07480: v_mov_b32_dpp v60, v59 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0x2c76793b    ; 07488: v_max_num_f32_e32 v59, v59, v60
    dd 0xbf870091    ; 0748c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x7e7802fa, 0xff01643b    ; 07490: v_mov_b32_dpp v60, v59 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0x2c76793b    ; 07498: v_max_num_f32_e32 v59, v59, v60
    dd 0xbf870091    ; 0749c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x7e7802fa, 0xff01683b    ; 074a0: v_mov_b32_dpp v60, v59 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0x2c76793b    ; 074a8: v_max_num_f32_e32 v59, v59, v60
    dd 0xbf880f9f    ; 074ac: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x3c003b36    ; 074b0: ds_bpermute_b32 v60, v54, v59
    dd 0xbfc60000    ; 074b8: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 074bc: s_wait_alu depctr_vm_vsrc(0)
    dd 0x2c76793b    ; 074c0: v_max_num_f32_e32 v59, v59, v60
    dd 0xbf870001    ; 074c4: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd412000d, 0x02027726    ; 074c8: v_cmp_eq_f32_e64 s13, v38, v59
    dd 0xd412000c, 0x02027738    ; 074d0: v_cmp_eq_f32_e64 s12, v56, v59
    dd 0xd412000b, 0x02027739    ; 074d8: v_cmp_eq_f32_e64 s11, v57, v59
    dd 0xd412000a, 0x02027729    ; 074e0: v_cmp_eq_f32_e64 s10, v41, v59
    dd 0xd4120009, 0x0202773a    ; 074e8: v_cmp_eq_f32_e64 s9, v58, v59
    dd 0xd4120008, 0x0202772f    ; 074f0: v_cmp_eq_f32_e64 s8, v47, v59
    dd 0xd4120007, 0x0202772e    ; 074f8: v_cmp_eq_f32_e64 s7, v46, v59
    dd 0xd4120006, 0x02027731    ; 07500: v_cmp_eq_f32_e64 s6, v49, v59
    dd 0xd4120005, 0x02027730    ; 07508: v_cmp_eq_f32_e64 s5, v48, v59
    dd 0xd4120004, 0x0202772b    ; 07510: v_cmp_eq_f32_e64 s4, v43, v59
    dd 0xd4120003, 0x0202772a    ; 07518: v_cmp_eq_f32_e64 s3, v42, v59
    dd 0xd4120002, 0x0202772d    ; 07520: v_cmp_eq_f32_e64 s2, v45, v59
    dd 0x7c24772c    ; 07528: v_cmp_eq_f32_e32 vcc_lo, v44, v59
    dd 0xd5010026, 0x00311680    ; 0752c: v_cndmask_b32_e64 v38, 0, 11, s12
    dd 0xbe8f080d    ; 07534: s_ctz_i32_b32 s15, s13
    dd 0xbf07800d    ; 07538: s_cmp_lg_u32 s13, 0
    dd 0x9830800f    ; 0753c: s_cselect_b32 s48, s15, 0
    dd 0xbf8704a1    ; 07540: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xd5010026, 0x002d1526    ; 07544: v_cndmask_b32_e64 v38, v38, 10, s11
    dd 0x810ec10d    ; 0754c: s_add_co_i32 s14, s13, -1
    dd 0x8b0e0e0d    ; 07550: s_and_b32 s14, s13, s14
    dd 0xbf870091    ; 07554: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010026, 0x00291326    ; 07558: v_cndmask_b32_e64 v38, v38, 9, s10
    dd 0xd5010026, 0x00251126    ; 07560: v_cndmask_b32_e64 v38, v38, 8, s9
    dd 0xbf870091    ; 07568: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010026, 0x00210f26    ; 0756c: v_cndmask_b32_e64 v38, v38, 7, s8
    dd 0xd5010026, 0x001d0d26    ; 07574: v_cndmask_b32_e64 v38, v38, 6, s7
    dd 0xbf870091    ; 0757c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010026, 0x00190b26    ; 07580: v_cndmask_b32_e64 v38, v38, 5, s6
    dd 0xd5010026, 0x00150926    ; 07588: v_cndmask_b32_e64 v38, v38, 4, s5
    dd 0xbf870091    ; 07590: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010026, 0x00110726    ; 07594: v_cndmask_b32_e64 v38, v38, 3, s4
    dd 0xd5010026, 0x000d0526    ; 0759c: v_cndmask_b32_e64 v38, v38, 2, s3
    dd 0xbf870091    ; 075a4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010026, 0x00090326    ; 075a8: v_cndmask_b32_e64 v38, v38, 1, s2
    dd 0xd5010026, 0x01a90126    ; 075b0: v_cndmask_b32_e64 v38, v38, 0, vcc_lo
    dd 0xbf870091    ; 075b8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf452085, 0x00260083, 0x3c40263b    ; 075bc: v_dual_lshlrev_b32 v59, 5, v38 :: v_dual_bitop2_b32 v60, 3, v38 bitop3:0x40
    dd 0x367676ff, 0x7fffff80    ; 075c8: v_and_b32_e32 v59, 0x7fffff80, v59
    dd 0xbf870001    ; 075d0: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd658003b, 0x04d6773c    ; 075d4: v_or3_b32 v59, v60, v59, v53
    dd 0xbfa21544    ; 075dc: s_cbranch_scc1 5444
    dd 0xcf289127, 0x0028010e, 0x280c1927    ; 075e0: v_dual_max_num_f32 v39, v39, v40 :: v_dual_cndmask_b32 v40, v14, v25, s12
    dd 0xbf870112    ; 075ec: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd760002d, 0x0200613b    ; 075f0: v_readlane_b32 s45, v59, s48
    dd 0xd4120017, 0x02024f37    ; 075f8: v_cmp_eq_f32_e64 s23, v55, v39
    dd 0xbf870003    ; 07600: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd5010028, 0x002e3128    ; 07604: v_cndmask_b32_e64 v40, v40, v24, s11
    dd 0xd4120016, 0x02024f25    ; 0760c: v_cmp_eq_f32_e64 s22, v37, v39
    dd 0xd412000b, 0x02024f24    ; 07614: v_cmp_eq_f32_e64 s11, v36, v39
    dd 0xd412000c, 0x02024f23    ; 0761c: v_cmp_eq_f32_e64 s12, v35, v39
    dd 0xd412000d, 0x02024f22    ; 07624: v_cmp_eq_f32_e64 s13, v34, v39
    dd 0xd412000e, 0x02024f21    ; 0762c: v_cmp_eq_f32_e64 s14, v33, v39
    dd 0xd412000f, 0x02024f20    ; 07634: v_cmp_eq_f32_e64 s15, v32, v39
    dd 0xd4120010, 0x02024f1f    ; 0763c: v_cmp_eq_f32_e64 s16, v31, v39
    dd 0xd4120011, 0x02024f1e    ; 07644: v_cmp_eq_f32_e64 s17, v30, v39
    dd 0xd4120012, 0x02024f1b    ; 0764c: v_cmp_eq_f32_e64 s18, v27, v39
    dd 0xd4120013, 0x02024f1a    ; 07654: v_cmp_eq_f32_e64 s19, v26, v39
    dd 0xd4120014, 0x02024f1d    ; 0765c: v_cmp_eq_f32_e64 s20, v29, v39
    dd 0xd4120015, 0x02024f1c    ; 07664: v_cmp_eq_f32_e64 s21, v28, v39
    dd 0xd5010027, 0x002a2f28    ; 0766c: v_cndmask_b32_e64 v39, v40, v23, s10
    dd 0xd5010028, 0x00591680    ; 07674: v_cndmask_b32_e64 v40, 0, 11, s22
    dd 0xbe8a0817    ; 0767c: s_ctz_i32_b32 s10, s23
    dd 0xbf078017    ; 07680: s_cmp_lg_u32 s23, 0
    dd 0xbf870112    ; 07684: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010027, 0x00262d27    ; 07688: v_cndmask_b32_e64 v39, v39, v22, s9
    dd 0xd5010028, 0x002d1528    ; 07690: v_cndmask_b32_e64 v40, v40, 10, s11
    dd 0x9809800a    ; 07698: s_cselect_b32 s9, s10, 0
    dd 0x812cc117    ; 0769c: s_add_co_i32 s44, s23, -1
    dd 0xbf870112    ; 076a0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010027, 0x00222b27    ; 076a4: v_cndmask_b32_e64 v39, v39, v21, s8
    dd 0xd5010028, 0x00311328    ; 076ac: v_cndmask_b32_e64 v40, v40, 9, s12
    dd 0x8b082c17    ; 076b4: s_and_b32 s8, s23, s44
    dd 0xbf870112    ; 076b8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010027, 0x001e2927    ; 076bc: v_cndmask_b32_e64 v39, v39, v20, s7
    dd 0xd5010028, 0x00351128    ; 076c4: v_cndmask_b32_e64 v40, v40, 8, s13
    dd 0xbf870112    ; 076cc: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010027, 0x001a2727    ; 076d0: v_cndmask_b32_e64 v39, v39, v19, s6
    dd 0xd5010028, 0x00390f28    ; 076d8: v_cndmask_b32_e64 v40, v40, 7, s14
    dd 0xbf870112    ; 076e0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010027, 0x00162527    ; 076e4: v_cndmask_b32_e64 v39, v39, v18, s5
    dd 0xd5010028, 0x003d0d28    ; 076ec: v_cndmask_b32_e64 v40, v40, 6, s15
    dd 0xbf870112    ; 076f4: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010027, 0x00122327    ; 076f8: v_cndmask_b32_e64 v39, v39, v17, s4
    dd 0xd5010028, 0x00410b28    ; 07700: v_cndmask_b32_e64 v40, v40, 5, s16
    dd 0xbf870112    ; 07708: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010027, 0x000e2127    ; 0770c: v_cndmask_b32_e64 v39, v39, v16, s3
    dd 0xd5010028, 0x00450928    ; 07714: v_cndmask_b32_e64 v40, v40, 4, s17
    dd 0xbf870112    ; 0771c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010027, 0x000a1f27    ; 07720: v_cndmask_b32_e64 v39, v39, v15, s2
    dd 0xd5010028, 0x00490728    ; 07728: v_cndmask_b32_e64 v40, v40, 3, s18
    dd 0xbf870112    ; 07730: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x024e1d27    ; 07734: v_cndmask_b32_e32 v39, v39, v14, vcc_lo
    dd 0xd5010028, 0x004d0528    ; 07738: v_cndmask_b32_e64 v40, v40, 2, s19
    dd 0xbf870112    ; 07740: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd760002e, 0x02006127    ; 07744: v_readlane_b32 s46, v39, s48
    dd 0xd5010027, 0x00510328    ; 0774c: v_cndmask_b32_e64 v39, v40, 1, s20
    dd 0xbf870091    ; 07754: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010027, 0x00550127    ; 07758: v_cndmask_b32_e64 v39, v39, 0, s21
    dd 0xcf452085, 0x00270083, 0x3b402728    ; 07760: v_dual_lshlrev_b32 v40, 5, v39 :: v_dual_bitop2_b32 v59, 3, v39 bitop3:0x40
    dd 0xbf870091    ; 0776c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x365050ff, 0x7fffff80    ; 07770: v_and_b32_e32 v40, 0x7fffff80, v40
    dd 0xd6580028, 0x04d6513b    ; 07778: v_or3_b32 v40, v59, v40, v53
    dd 0xbfa21502    ; 07780: s_cbranch_scc1 5378
    dd 0xd501003b, 0x005a1b02    ; 07784: v_cndmask_b32_e64 v59, v2, v13, s22
    dd 0xbf870112    ; 0778c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd760002f, 0x02001328    ; 07790: v_readlane_b32 s47, v40, s9
    dd 0xd5010028, 0x002e193b    ; 07798: v_cndmask_b32_e64 v40, v59, v12, s11
    dd 0xbf870091    ; 077a0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010028, 0x00321728    ; 077a4: v_cndmask_b32_e64 v40, v40, v11, s12
    dd 0xd5010028, 0x00361528    ; 077ac: v_cndmask_b32_e64 v40, v40, v10, s13
    dd 0xbf870091    ; 077b4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010028, 0x003a1328    ; 077b8: v_cndmask_b32_e64 v40, v40, v9, s14
    dd 0xd5010028, 0x003e1128    ; 077c0: v_cndmask_b32_e64 v40, v40, v8, s15
    dd 0xbf870091    ; 077c8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010028, 0x00420f28    ; 077cc: v_cndmask_b32_e64 v40, v40, v7, s16
    dd 0xd5010028, 0x00460d28    ; 077d4: v_cndmask_b32_e64 v40, v40, v6, s17
    dd 0xbf870091    ; 077dc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010028, 0x004a0b28    ; 077e0: v_cndmask_b32_e64 v40, v40, v5, s18
    dd 0xd5010028, 0x004e0928    ; 077e8: v_cndmask_b32_e64 v40, v40, v4, s19
    dd 0xbf870091    ; 077f0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010028, 0x00520728    ; 077f4: v_cndmask_b32_e64 v40, v40, v3, s20
    dd 0xd5010028, 0x00560528    ; 077fc: v_cndmask_b32_e64 v40, v40, v2, s21
    dd 0xbf870001    ; 07804: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd760002c, 0x02001328    ; 07808: v_readlane_b32 s44, v40, s9
    dd 0xbe8d007e    ; 07810: s_mov_b32 s13, exec_lo
    dd 0x7d940209    ; 07814: v_cmpx_eq_u32_e32 s9, v1
    dd 0xbfa50047    ; 07818: s_cbranch_execz 71
    dd 0x7c9a4e87    ; 0781c: v_cmp_ne_u32_e32 vcc_lo, 7, v39
    dd 0xd44d0002, 0x02024e86    ; 07820: v_cmp_ne_u32_e64 s2, 6, v39
    dd 0xd44d0003, 0x02024e85    ; 07828: v_cmp_ne_u32_e64 s3, 5, v39
    dd 0xd44d0004, 0x02024e84    ; 07830: v_cmp_ne_u32_e64 s4, 4, v39
    dd 0xd44d0005, 0x02024e83    ; 07838: v_cmp_ne_u32_e64 s5, 3, v39
    dd 0xd44d0006, 0x02024e82    ; 07840: v_cmp_ne_u32_e64 s6, 2, v39
    dd 0xd44d0007, 0x02024e81    ; 07848: v_cmp_ne_u32_e64 s7, 1, v39
    dd 0xd44d0008, 0x02024e80    ; 07850: v_cmp_ne_u32_e64 s8, 0, v39
    dd 0xd44d0009, 0x02024e8b    ; 07858: v_cmp_ne_u32_e64 s9, 11, v39
    dd 0xd44d000a, 0x02024e8a    ; 07860: v_cmp_ne_u32_e64 s10, 10, v39
    dd 0xd44d000b, 0x02024e89    ; 07868: v_cmp_ne_u32_e64 s11, 9, v39
    dd 0xd44d000c, 0x02024e88    ; 07870: v_cmp_ne_u32_e64 s12, 8, v39
    dd 0x024242ff, 0xff800000    ; 07878: v_cndmask_b32_e32 v33, 0xff800000, v33, vcc_lo
    dd 0xd5010020, 0x000a40ff, 0xff800000    ; 07880: v_cndmask_b32_e64 v32, 0xff800000, v32, s2
    dd 0xd501001f, 0x000e3eff, 0xff800000    ; 0788c: v_cndmask_b32_e64 v31, 0xff800000, v31, s3
    dd 0xd501001e, 0x00123cff, 0xff800000    ; 07898: v_cndmask_b32_e64 v30, 0xff800000, v30, s4
    dd 0xd501001b, 0x001636ff, 0xff800000    ; 078a4: v_cndmask_b32_e64 v27, 0xff800000, v27, s5
    dd 0xd501001a, 0x001a34ff, 0xff800000    ; 078b0: v_cndmask_b32_e64 v26, 0xff800000, v26, s6
    dd 0xd501001d, 0x001e3aff, 0xff800000    ; 078bc: v_cndmask_b32_e64 v29, 0xff800000, v29, s7
    dd 0xd501001c, 0x002238ff, 0xff800000    ; 078c8: v_cndmask_b32_e64 v28, 0xff800000, v28, s8
    dd 0xd5010025, 0x00264aff, 0xff800000    ; 078d4: v_cndmask_b32_e64 v37, 0xff800000, v37, s9
    dd 0xd5010024, 0x002a48ff, 0xff800000    ; 078e0: v_cndmask_b32_e64 v36, 0xff800000, v36, s10
    dd 0xd5010023, 0x002e46ff, 0xff800000    ; 078ec: v_cndmask_b32_e64 v35, 0xff800000, v35, s11
    dd 0xd5010022, 0x003244ff, 0xff800000    ; 078f8: v_cndmask_b32_e64 v34, 0xff800000, v34, s12
    dd 0xd62a0027, 0x046a3b1c    ; 07904: v_max3_num_f32 v39, v28, v29, v26
    dd 0xd62a0028, 0x04823f1e    ; 0790c: v_max3_num_f32 v40, v30, v31, v32
    dd 0xbf870113    ; 07914: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd62a0037, 0x04924722    ; 07918: v_max3_num_f32 v55, v34, v35, v36
    dd 0xd62a0027, 0x04a23727    ; 07920: v_max3_num_f32 v39, v39, v27, v40
    dd 0xbf870091    ; 07928: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd62a0027, 0x04de4327    ; 0792c: v_max3_num_f32 v39, v39, v33, v55
    dd 0x2c6e4b27    ; 07934: v_max_num_f32_e32 v55, v39, v37
    dd 0x8c7e0d7e    ; 07938: s_or_b32 exec_lo, exec_lo, s13
    dd 0xbf870001    ; 0793c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7e4e02fa, 0xff016137    ; 07940: v_mov_b32_dpp v39, v55 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0x7c940230    ; 07948: v_cmp_eq_u32_e32 vcc_lo, s48, v1
    dd 0xd44d0002, 0x02024c80    ; 0794c: v_cmp_ne_u32_e64 s2, 0, v38
    dd 0xd44d0003, 0x02024c81    ; 07954: v_cmp_ne_u32_e64 s3, 1, v38
    dd 0xd44d0004, 0x02024c82    ; 0795c: v_cmp_ne_u32_e64 s4, 2, v38
    dd 0xd44d0005, 0x02024c83    ; 07964: v_cmp_ne_u32_e64 s5, 3, v38
    dd 0xd44d0006, 0x02024c84    ; 0796c: v_cmp_ne_u32_e64 s6, 4, v38
    dd 0xd44d0007, 0x02024c85    ; 07974: v_cmp_ne_u32_e64 s7, 5, v38
    dd 0xd44d0008, 0x02024c86    ; 0797c: v_cmp_ne_u32_e64 s8, 6, v38
    dd 0xd44d0009, 0x02024c87    ; 07984: v_cmp_ne_u32_e64 s9, 7, v38
    dd 0xd44d000a, 0x02024c88    ; 0798c: v_cmp_ne_u32_e64 s10, 8, v38
    dd 0xd44d000b, 0x02024c89    ; 07994: v_cmp_ne_u32_e64 s11, 9, v38
    dd 0xd44d000c, 0x02024c8a    ; 0799c: v_cmp_ne_u32_e64 s12, 10, v38
    dd 0xd44d000d, 0x02024c8b    ; 079a4: v_cmp_ne_u32_e64 s13, 11, v38
    dd 0xd501003b, 0x000a58ff, 0xff800000    ; 079ac: v_cndmask_b32_e64 v59, 0xff800000, v44, s2
    dd 0xd501003c, 0x000e5aff, 0xff800000    ; 079b8: v_cndmask_b32_e64 v60, 0xff800000, v45, s3
    dd 0xd501003d, 0x001254ff, 0xff800000    ; 079c4: v_cndmask_b32_e64 v61, 0xff800000, v42, s4
    dd 0xd501003e, 0x001656ff, 0xff800000    ; 079d0: v_cndmask_b32_e64 v62, 0xff800000, v43, s5
    dd 0xd5010026, 0x001a60ff, 0xff800000    ; 079dc: v_cndmask_b32_e64 v38, 0xff800000, v48, s6
    dd 0xd5010028, 0x001e62ff, 0xff800000    ; 079e8: v_cndmask_b32_e64 v40, 0xff800000, v49, s7
    dd 0xd501003f, 0x00225cff, 0xff800000    ; 079f4: v_cndmask_b32_e64 v63, 0xff800000, v46, s8
    dd 0xd5010040, 0x00265eff, 0xff800000    ; 07a00: v_cndmask_b32_e64 v64, 0xff800000, v47, s9
    dd 0xd5010041, 0x002a74ff, 0xff800000    ; 07a0c: v_cndmask_b32_e64 v65, 0xff800000, v58, s10
    dd 0xd5010042, 0x002e52ff, 0xff800000    ; 07a18: v_cndmask_b32_e64 v66, 0xff800000, v41, s11
    dd 0xd5010043, 0x003272ff, 0xff800000    ; 07a24: v_cndmask_b32_e64 v67, 0xff800000, v57, s12
    dd 0xbe8200ff, 0xff800000    ; 07a30: s_mov_b32 s2, 0xff800000
    dd 0xbf8701b9    ; 07a38: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(VALU_DEP_3)
    dd 0xcf24a002, 0x0d380137, 0x45002744    ; 07a3c: v_dual_cndmask_b32 v68, s2, v56, s13 :: v_dual_max_num_f32 v69, v55, v39
    dd 0xcf24912f, 0x6a40012e, 0x276a3f2f    ; 07a48: v_dual_cndmask_b32 v47, v47, v64, vcc_lo :: v_dual_cndmask_b32 v39, v46, v63, vcc_lo
    dd 0xcf249131, 0x6a280130, 0x266a2628    ; 07a54: v_dual_cndmask_b32 v40, v49, v40, vcc_lo :: v_dual_cndmask_b32 v38, v48, v38, vcc_lo
    dd 0x7e7e02fa, 0xff016245    ; 07a60: v_mov_b32_dpp v63, v69 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xca527d2b, 0x312a7b2a    ; 07a68: v_dual_cndmask_b32 v49, v43, v62 :: v_dual_cndmask_b32 v42, v42, v61
    dd 0xca52792d, 0x2b2c772c    ; 07a70: v_dual_cndmask_b32 v43, v45, v60 :: v_dual_cndmask_b32 v44, v44, v59
    dd 0xca528938, 0x2d2e8739    ; 07a78: v_dual_cndmask_b32 v45, v56, v68 :: v_dual_cndmask_b32 v46, v57, v67
    dd 0xca528529, 0x2930833a    ; 07a80: v_dual_cndmask_b32 v41, v41, v66 :: v_dual_cndmask_b32 v48, v58, v65
    dd 0xbf870233    ; 07a88: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(VALU_DEP_4)
    dd 0xd62a0038, 0x04aa572c    ; 07a8c: v_max3_num_f32 v56, v44, v43, v42
    dd 0xd62a0039, 0x049e5126    ; 07a94: v_max3_num_f32 v57, v38, v40, v39
    dd 0x2c747f45    ; 07a9c: v_max_num_f32_e32 v58, v69, v63
    dd 0xd62a003b, 0x04ba5330    ; 07aa0: v_max3_num_f32 v59, v48, v41, v46
    dd 0xbf870193    ; 07aa8: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd62a0038, 0x04e66338    ; 07aac: v_max3_num_f32 v56, v56, v49, v57
    dd 0x7e7202fa, 0xff01643a    ; 07ab4: v_mov_b32_dpp v57, v58 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870112    ; 07abc: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd62a0038, 0x04ee5f38    ; 07ac0: v_max3_num_f32 v56, v56, v47, v59
    dd 0x2c72733a    ; 07ac8: v_max_num_f32_e32 v57, v58, v57
    dd 0xbf870112    ; 07acc: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x2c705b38    ; 07ad0: v_max_num_f32_e32 v56, v56, v45
    dd 0x7e7402fa, 0xff016839    ; 07ad4: v_mov_b32_dpp v58, v57 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf870092    ; 07adc: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x7e7602fa, 0xff016138    ; 07ae0: v_mov_b32_dpp v59, v56 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xcf28a139, 0x003a0138, 0x3b003b39    ; 07ae8: v_dual_max_num_f32 v57, v57, v58 :: v_dual_max_num_f32 v59, v56, v59
    dd 0xbf880f9f    ; 07af4: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x3a003936    ; 07af8: ds_bpermute_b32 v58, v54, v57
    dd 0x7e7802fa, 0xff01623b    ; 07b00: v_mov_b32_dpp v60, v59 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 07b08: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2c76793b    ; 07b0c: v_max_num_f32_e32 v59, v59, v60
    dd 0x7e7802fa, 0xff01643b    ; 07b10: v_mov_b32_dpp v60, v59 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 07b18: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2c76793b    ; 07b1c: v_max_num_f32_e32 v59, v59, v60
    dd 0x7e7802fa, 0xff01683b    ; 07b20: v_mov_b32_dpp v60, v59 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf870001    ; 07b28: s_delay_alu instid0(VALU_DEP_1)
    dd 0x2c76793b    ; 07b2c: v_max_num_f32_e32 v59, v59, v60
    dd 0xbf880f9f    ; 07b30: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x3c003b36    ; 07b34: ds_bpermute_b32 v60, v54, v59
    dd 0xbfc60000    ; 07b3c: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 07b40: s_wait_alu depctr_vm_vsrc(0)
    dd 0x2c76793b    ; 07b44: v_max_num_f32_e32 v59, v59, v60
    dd 0xbf870001    ; 07b48: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd412000d, 0x02027738    ; 07b4c: v_cmp_eq_f32_e64 s13, v56, v59
    dd 0xd412000c, 0x0202772d    ; 07b54: v_cmp_eq_f32_e64 s12, v45, v59
    dd 0xd412000b, 0x0202772e    ; 07b5c: v_cmp_eq_f32_e64 s11, v46, v59
    dd 0xd412000a, 0x02027729    ; 07b64: v_cmp_eq_f32_e64 s10, v41, v59
    dd 0xd4120009, 0x02027730    ; 07b6c: v_cmp_eq_f32_e64 s9, v48, v59
    dd 0xd4120008, 0x0202772f    ; 07b74: v_cmp_eq_f32_e64 s8, v47, v59
    dd 0xd4120007, 0x02027727    ; 07b7c: v_cmp_eq_f32_e64 s7, v39, v59
    dd 0xd4120006, 0x02027728    ; 07b84: v_cmp_eq_f32_e64 s6, v40, v59
    dd 0xd4120005, 0x02027726    ; 07b8c: v_cmp_eq_f32_e64 s5, v38, v59
    dd 0xd4120004, 0x02027731    ; 07b94: v_cmp_eq_f32_e64 s4, v49, v59
    dd 0xd4120003, 0x0202772a    ; 07b9c: v_cmp_eq_f32_e64 s3, v42, v59
    dd 0xd4120002, 0x0202772b    ; 07ba4: v_cmp_eq_f32_e64 s2, v43, v59
    dd 0x7c24772c    ; 07bac: v_cmp_eq_f32_e32 vcc_lo, v44, v59
    dd 0xd5010038, 0x00311680    ; 07bb0: v_cndmask_b32_e64 v56, 0, 11, s12
    dd 0xbe8f080d    ; 07bb8: s_ctz_i32_b32 s15, s13
    dd 0xbf07800d    ; 07bbc: s_cmp_lg_u32 s13, 0
    dd 0x9849800f    ; 07bc0: s_cselect_b32 s73, s15, 0
    dd 0xbf8704a1    ; 07bc4: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xd5010038, 0x002d1538    ; 07bc8: v_cndmask_b32_e64 v56, v56, 10, s11
    dd 0x810ec10d    ; 07bd0: s_add_co_i32 s14, s13, -1
    dd 0x8b0e0e0d    ; 07bd4: s_and_b32 s14, s13, s14
    dd 0xbf870091    ; 07bd8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010038, 0x00291338    ; 07bdc: v_cndmask_b32_e64 v56, v56, 9, s10
    dd 0xd5010038, 0x00251138    ; 07be4: v_cndmask_b32_e64 v56, v56, 8, s9
    dd 0xbf870091    ; 07bec: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010038, 0x00210f38    ; 07bf0: v_cndmask_b32_e64 v56, v56, 7, s8
    dd 0xd5010038, 0x001d0d38    ; 07bf8: v_cndmask_b32_e64 v56, v56, 6, s7
    dd 0xbf870091    ; 07c00: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010038, 0x00190b38    ; 07c04: v_cndmask_b32_e64 v56, v56, 5, s6
    dd 0xd5010038, 0x00150938    ; 07c0c: v_cndmask_b32_e64 v56, v56, 4, s5
    dd 0xbf870091    ; 07c14: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010038, 0x00110738    ; 07c18: v_cndmask_b32_e64 v56, v56, 3, s4
    dd 0xd5010038, 0x000d0538    ; 07c20: v_cndmask_b32_e64 v56, v56, 2, s3
    dd 0xbf870091    ; 07c28: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010038, 0x00090338    ; 07c2c: v_cndmask_b32_e64 v56, v56, 1, s2
    dd 0xd5010038, 0x01a90138    ; 07c34: v_cndmask_b32_e64 v56, v56, 0, vcc_lo
    dd 0xbf870091    ; 07c3c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf452085, 0x00380083, 0x3c40383b    ; 07c40: v_dual_lshlrev_b32 v59, 5, v56 :: v_dual_bitop2_b32 v60, 3, v56 bitop3:0x40
    dd 0x367676ff, 0x7fffff80    ; 07c4c: v_and_b32_e32 v59, 0x7fffff80, v59
    dd 0xbf870001    ; 07c54: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd658003b, 0x04d6773c    ; 07c58: v_or3_b32 v59, v60, v59, v53
    dd 0xbfa213ef    ; 07c60: s_cbranch_scc1 5103
    dd 0xcf289139, 0x003a010e, 0x3a0c1939    ; 07c64: v_dual_max_num_f32 v57, v57, v58 :: v_dual_cndmask_b32 v58, v14, v25, s12
    dd 0xbf870112    ; 07c70: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd7600031, 0x0200933b    ; 07c74: v_readlane_b32 s49, v59, s73
    dd 0xd4120017, 0x02027337    ; 07c7c: v_cmp_eq_f32_e64 s23, v55, v57
    dd 0xbf870003    ; 07c84: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd501003a, 0x002e313a    ; 07c88: v_cndmask_b32_e64 v58, v58, v24, s11
    dd 0xd4120016, 0x02027325    ; 07c90: v_cmp_eq_f32_e64 s22, v37, v57
    dd 0xd412000b, 0x02027324    ; 07c98: v_cmp_eq_f32_e64 s11, v36, v57
    dd 0xd412000c, 0x02027323    ; 07ca0: v_cmp_eq_f32_e64 s12, v35, v57
    dd 0xd412000d, 0x02027322    ; 07ca8: v_cmp_eq_f32_e64 s13, v34, v57
    dd 0xd412000e, 0x02027321    ; 07cb0: v_cmp_eq_f32_e64 s14, v33, v57
    dd 0xd412000f, 0x02027320    ; 07cb8: v_cmp_eq_f32_e64 s15, v32, v57
    dd 0xd4120010, 0x0202731f    ; 07cc0: v_cmp_eq_f32_e64 s16, v31, v57
    dd 0xd4120011, 0x0202731e    ; 07cc8: v_cmp_eq_f32_e64 s17, v30, v57
    dd 0xd4120012, 0x0202731b    ; 07cd0: v_cmp_eq_f32_e64 s18, v27, v57
    dd 0xd4120013, 0x0202731a    ; 07cd8: v_cmp_eq_f32_e64 s19, v26, v57
    dd 0xd4120014, 0x0202731d    ; 07ce0: v_cmp_eq_f32_e64 s20, v29, v57
    dd 0xd4120015, 0x0202731c    ; 07ce8: v_cmp_eq_f32_e64 s21, v28, v57
    dd 0xd5010039, 0x002a2f3a    ; 07cf0: v_cndmask_b32_e64 v57, v58, v23, s10
    dd 0xd501003a, 0x00591680    ; 07cf8: v_cndmask_b32_e64 v58, 0, 11, s22
    dd 0xbe8a0817    ; 07d00: s_ctz_i32_b32 s10, s23
    dd 0xbf078017    ; 07d04: s_cmp_lg_u32 s23, 0
    dd 0xbf870112    ; 07d08: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x00262d39    ; 07d0c: v_cndmask_b32_e64 v57, v57, v22, s9
    dd 0xd501003a, 0x002d153a    ; 07d14: v_cndmask_b32_e64 v58, v58, 10, s11
    dd 0x9809800a    ; 07d1c: s_cselect_b32 s9, s10, 0
    dd 0x8130c117    ; 07d20: s_add_co_i32 s48, s23, -1
    dd 0xbf870112    ; 07d24: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x00222b39    ; 07d28: v_cndmask_b32_e64 v57, v57, v21, s8
    dd 0xd501003a, 0x0031133a    ; 07d30: v_cndmask_b32_e64 v58, v58, 9, s12
    dd 0x8b083017    ; 07d38: s_and_b32 s8, s23, s48
    dd 0xbf870112    ; 07d3c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x001e2939    ; 07d40: v_cndmask_b32_e64 v57, v57, v20, s7
    dd 0xd501003a, 0x0035113a    ; 07d48: v_cndmask_b32_e64 v58, v58, 8, s13
    dd 0xbf870112    ; 07d50: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x001a2739    ; 07d54: v_cndmask_b32_e64 v57, v57, v19, s6
    dd 0xd501003a, 0x00390f3a    ; 07d5c: v_cndmask_b32_e64 v58, v58, 7, s14
    dd 0xbf870112    ; 07d64: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x00162539    ; 07d68: v_cndmask_b32_e64 v57, v57, v18, s5
    dd 0xd501003a, 0x003d0d3a    ; 07d70: v_cndmask_b32_e64 v58, v58, 6, s15
    dd 0xbf870112    ; 07d78: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x00122339    ; 07d7c: v_cndmask_b32_e64 v57, v57, v17, s4
    dd 0xd501003a, 0x00410b3a    ; 07d84: v_cndmask_b32_e64 v58, v58, 5, s16
    dd 0xbf870112    ; 07d8c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x000e2139    ; 07d90: v_cndmask_b32_e64 v57, v57, v16, s3
    dd 0xd501003a, 0x0045093a    ; 07d98: v_cndmask_b32_e64 v58, v58, 4, s17
    dd 0xbf870112    ; 07da0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x000a1f39    ; 07da4: v_cndmask_b32_e64 v57, v57, v15, s2
    dd 0xd501003a, 0x0049073a    ; 07dac: v_cndmask_b32_e64 v58, v58, 3, s18
    dd 0xbf870112    ; 07db4: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x02721d39    ; 07db8: v_cndmask_b32_e32 v57, v57, v14, vcc_lo
    dd 0xd501003a, 0x004d053a    ; 07dbc: v_cndmask_b32_e64 v58, v58, 2, s19
    dd 0xbf870112    ; 07dc4: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd7600043, 0x02009339    ; 07dc8: v_readlane_b32 s67, v57, s73
    dd 0xd5010039, 0x0051033a    ; 07dd0: v_cndmask_b32_e64 v57, v58, 1, s20
    dd 0xbf870091    ; 07dd8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010039, 0x00550139    ; 07ddc: v_cndmask_b32_e64 v57, v57, 0, s21
    dd 0xcf452085, 0x00390083, 0x3b40393a    ; 07de4: v_dual_lshlrev_b32 v58, 5, v57 :: v_dual_bitop2_b32 v59, 3, v57 bitop3:0x40
    dd 0xbf870091    ; 07df0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x367474ff, 0x7fffff80    ; 07df4: v_and_b32_e32 v58, 0x7fffff80, v58
    dd 0xd658003a, 0x04d6753b    ; 07dfc: v_or3_b32 v58, v59, v58, v53
    dd 0xbfa213ad    ; 07e04: s_cbranch_scc1 5037
    dd 0xd501003b, 0x005a1b02    ; 07e08: v_cndmask_b32_e64 v59, v2, v13, s22
    dd 0xbf870112    ; 07e10: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd7600044, 0x0200133a    ; 07e14: v_readlane_b32 s68, v58, s9
    dd 0xd501003a, 0x002e193b    ; 07e1c: v_cndmask_b32_e64 v58, v59, v12, s11
    dd 0xbf870091    ; 07e24: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003a, 0x0032173a    ; 07e28: v_cndmask_b32_e64 v58, v58, v11, s12
    dd 0xd501003a, 0x0036153a    ; 07e30: v_cndmask_b32_e64 v58, v58, v10, s13
    dd 0xbf870091    ; 07e38: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003a, 0x003a133a    ; 07e3c: v_cndmask_b32_e64 v58, v58, v9, s14
    dd 0xd501003a, 0x003e113a    ; 07e44: v_cndmask_b32_e64 v58, v58, v8, s15
    dd 0xbf870091    ; 07e4c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003a, 0x00420f3a    ; 07e50: v_cndmask_b32_e64 v58, v58, v7, s16
    dd 0xd501003a, 0x00460d3a    ; 07e58: v_cndmask_b32_e64 v58, v58, v6, s17
    dd 0xbf870091    ; 07e60: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003a, 0x004a0b3a    ; 07e64: v_cndmask_b32_e64 v58, v58, v5, s18
    dd 0xd501003a, 0x004e093a    ; 07e6c: v_cndmask_b32_e64 v58, v58, v4, s19
    dd 0xbf870091    ; 07e74: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003a, 0x0052073a    ; 07e78: v_cndmask_b32_e64 v58, v58, v3, s20
    dd 0xd501003a, 0x0056053a    ; 07e80: v_cndmask_b32_e64 v58, v58, v2, s21
    dd 0xbf870001    ; 07e88: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd7600030, 0x0200133a    ; 07e8c: v_readlane_b32 s48, v58, s9
    dd 0xbe8d007e    ; 07e94: s_mov_b32 s13, exec_lo
    dd 0x7d940209    ; 07e98: v_cmpx_eq_u32_e32 s9, v1
    dd 0xbfa50047    ; 07e9c: s_cbranch_execz 71
    dd 0x7c9a7287    ; 07ea0: v_cmp_ne_u32_e32 vcc_lo, 7, v57
    dd 0xd44d0002, 0x02027283    ; 07ea4: v_cmp_ne_u32_e64 s2, 3, v57
    dd 0xd44d0003, 0x02027284    ; 07eac: v_cmp_ne_u32_e64 s3, 4, v57
    dd 0xd44d0004, 0x02027285    ; 07eb4: v_cmp_ne_u32_e64 s4, 5, v57
    dd 0xd44d0005, 0x02027286    ; 07ebc: v_cmp_ne_u32_e64 s5, 6, v57
    dd 0xd44d0006, 0x02027280    ; 07ec4: v_cmp_ne_u32_e64 s6, 0, v57
    dd 0xd44d0007, 0x02027281    ; 07ecc: v_cmp_ne_u32_e64 s7, 1, v57
    dd 0xd44d0008, 0x02027282    ; 07ed4: v_cmp_ne_u32_e64 s8, 2, v57
    dd 0xd44d0009, 0x0202728b    ; 07edc: v_cmp_ne_u32_e64 s9, 11, v57
    dd 0xd44d000a, 0x02027288    ; 07ee4: v_cmp_ne_u32_e64 s10, 8, v57
    dd 0xd44d000b, 0x02027289    ; 07eec: v_cmp_ne_u32_e64 s11, 9, v57
    dd 0xd44d000c, 0x0202728a    ; 07ef4: v_cmp_ne_u32_e64 s12, 10, v57
    dd 0x024242ff, 0xff800000    ; 07efc: v_cndmask_b32_e32 v33, 0xff800000, v33, vcc_lo
    dd 0xd501001b, 0x000a36ff, 0xff800000    ; 07f04: v_cndmask_b32_e64 v27, 0xff800000, v27, s2
    dd 0xd501001e, 0x000e3cff, 0xff800000    ; 07f10: v_cndmask_b32_e64 v30, 0xff800000, v30, s3
    dd 0xd501001f, 0x00123eff, 0xff800000    ; 07f1c: v_cndmask_b32_e64 v31, 0xff800000, v31, s4
    dd 0xd5010020, 0x001640ff, 0xff800000    ; 07f28: v_cndmask_b32_e64 v32, 0xff800000, v32, s5
    dd 0xd501001c, 0x001a38ff, 0xff800000    ; 07f34: v_cndmask_b32_e64 v28, 0xff800000, v28, s6
    dd 0xd501001d, 0x001e3aff, 0xff800000    ; 07f40: v_cndmask_b32_e64 v29, 0xff800000, v29, s7
    dd 0xd501001a, 0x002234ff, 0xff800000    ; 07f4c: v_cndmask_b32_e64 v26, 0xff800000, v26, s8
    dd 0xd5010025, 0x00264aff, 0xff800000    ; 07f58: v_cndmask_b32_e64 v37, 0xff800000, v37, s9
    dd 0xd5010022, 0x002a44ff, 0xff800000    ; 07f64: v_cndmask_b32_e64 v34, 0xff800000, v34, s10
    dd 0xd5010023, 0x002e46ff, 0xff800000    ; 07f70: v_cndmask_b32_e64 v35, 0xff800000, v35, s11
    dd 0xd5010024, 0x003248ff, 0xff800000    ; 07f7c: v_cndmask_b32_e64 v36, 0xff800000, v36, s12
    dd 0xd62a0037, 0x046a3b1c    ; 07f88: v_max3_num_f32 v55, v28, v29, v26
    dd 0xd62a0039, 0x04823f1e    ; 07f90: v_max3_num_f32 v57, v30, v31, v32
    dd 0xbf870113    ; 07f98: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd62a003a, 0x04924722    ; 07f9c: v_max3_num_f32 v58, v34, v35, v36
    dd 0xd62a0037, 0x04e63737    ; 07fa4: v_max3_num_f32 v55, v55, v27, v57
    dd 0xbf870091    ; 07fac: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd62a0037, 0x04ea4337    ; 07fb0: v_max3_num_f32 v55, v55, v33, v58
    dd 0x2c6e4b37    ; 07fb8: v_max_num_f32_e32 v55, v55, v37
    dd 0x8c7e0d7e    ; 07fbc: s_or_b32 exec_lo, exec_lo, s13
    dd 0xbf870001    ; 07fc0: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7e7202fa, 0xff016137    ; 07fc4: v_mov_b32_dpp v57, v55 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0x7c940249    ; 07fcc: v_cmp_eq_u32_e32 vcc_lo, s73, v1
    dd 0xd44d0002, 0x02027080    ; 07fd0: v_cmp_ne_u32_e64 s2, 0, v56
    dd 0xd44d0003, 0x02027081    ; 07fd8: v_cmp_ne_u32_e64 s3, 1, v56
    dd 0xd44d0004, 0x02027082    ; 07fe0: v_cmp_ne_u32_e64 s4, 2, v56
    dd 0xd44d0005, 0x02027084    ; 07fe8: v_cmp_ne_u32_e64 s5, 4, v56
    dd 0xd44d0006, 0x02027085    ; 07ff0: v_cmp_ne_u32_e64 s6, 5, v56
    dd 0xd44d0007, 0x02027086    ; 07ff8: v_cmp_ne_u32_e64 s7, 6, v56
    dd 0xd44d0008, 0x02027083    ; 08000: v_cmp_ne_u32_e64 s8, 3, v56
    dd 0xd44d0009, 0x02027087    ; 08008: v_cmp_ne_u32_e64 s9, 7, v56
    dd 0xd44d000a, 0x02027088    ; 08010: v_cmp_ne_u32_e64 s10, 8, v56
    dd 0xd44d000b, 0x02027089    ; 08018: v_cmp_ne_u32_e64 s11, 9, v56
    dd 0xd44d000c, 0x0202708a    ; 08020: v_cmp_ne_u32_e64 s12, 10, v56
    dd 0xd44d000d, 0x0202708b    ; 08028: v_cmp_ne_u32_e64 s13, 11, v56
    dd 0xd5010038, 0x000a58ff, 0xff800000    ; 08030: v_cndmask_b32_e64 v56, 0xff800000, v44, s2
    dd 0xd501003a, 0x000e56ff, 0xff800000    ; 0803c: v_cndmask_b32_e64 v58, 0xff800000, v43, s3
    dd 0xd501003b, 0x001254ff, 0xff800000    ; 08048: v_cndmask_b32_e64 v59, 0xff800000, v42, s4
    dd 0xd501003c, 0x00164cff, 0xff800000    ; 08054: v_cndmask_b32_e64 v60, 0xff800000, v38, s5
    dd 0xd501003d, 0x001a50ff, 0xff800000    ; 08060: v_cndmask_b32_e64 v61, 0xff800000, v40, s6
    dd 0xd501003e, 0x001e4eff, 0xff800000    ; 0806c: v_cndmask_b32_e64 v62, 0xff800000, v39, s7
    dd 0xd501003f, 0x002262ff, 0xff800000    ; 08078: v_cndmask_b32_e64 v63, 0xff800000, v49, s8
    dd 0xd5010040, 0x00265eff, 0xff800000    ; 08084: v_cndmask_b32_e64 v64, 0xff800000, v47, s9
    dd 0xd5010041, 0x002a60ff, 0xff800000    ; 08090: v_cndmask_b32_e64 v65, 0xff800000, v48, s10
    dd 0xd5010042, 0x002e52ff, 0xff800000    ; 0809c: v_cndmask_b32_e64 v66, 0xff800000, v41, s11
    dd 0xd5010043, 0x00325cff, 0xff800000    ; 080a8: v_cndmask_b32_e64 v67, 0xff800000, v46, s12
    dd 0xd5010044, 0x00365aff, 0xff800000    ; 080b4: v_cndmask_b32_e64 v68, 0xff800000, v45, s13
    dd 0x2c727337    ; 080c0: v_max_num_f32_e32 v57, v55, v57
    dd 0xcf24912f, 0x6a400131, 0x316a3f2f    ; 080c4: v_dual_cndmask_b32 v47, v47, v64, vcc_lo :: v_dual_cndmask_b32 v49, v49, v63, vcc_lo
    dd 0xcf249127, 0x6a3e0128, 0x286a3d3e    ; 080d0: v_dual_cndmask_b32 v62, v39, v62, vcc_lo :: v_dual_cndmask_b32 v40, v40, v61, vcc_lo
    dd 0xbf870003    ; 080dc: s_delay_alu instid0(VALU_DEP_3)
    dd 0x7e4e02fa, 0xff016239    ; 080e0: v_mov_b32_dpp v39, v57 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0x02787926    ; 080e8: v_cndmask_b32_e32 v60, v38, v60, vcc_lo
    dd 0xca52772a, 0x2a2a752b    ; 080ec: v_dual_cndmask_b32 v42, v42, v59 :: v_dual_cndmask_b32 v43, v43, v58
    dd 0x0258712c    ; 080f4: v_cndmask_b32_e32 v44, v44, v56, vcc_lo
    dd 0xca52892d, 0x2d2e872e    ; 080f8: v_dual_cndmask_b32 v45, v45, v68 :: v_dual_cndmask_b32 v46, v46, v67
    dd 0xca528529, 0x29308330    ; 08100: v_dual_cndmask_b32 v41, v41, v66 :: v_dual_cndmask_b32 v48, v48, v65
    dd 0xbf870233    ; 08108: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(VALU_DEP_4)
    dd 0xd62a0026, 0x04aa572c    ; 0810c: v_max3_num_f32 v38, v44, v43, v42
    dd 0xd62a0038, 0x04fa513c    ; 08114: v_max3_num_f32 v56, v60, v40, v62
    dd 0x2c4e4f39    ; 0811c: v_max_num_f32_e32 v39, v57, v39
    dd 0xd62a0039, 0x04ba5330    ; 08120: v_max3_num_f32 v57, v48, v41, v46
    dd 0xbf870193    ; 08128: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd62a0026, 0x04e26326    ; 0812c: v_max3_num_f32 v38, v38, v49, v56
    dd 0x7e7002fa, 0xff016427    ; 08134: v_mov_b32_dpp v56, v39 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870092    ; 0813c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd62a0026, 0x04e65f26    ; 08140: v_max3_num_f32 v38, v38, v47, v57
    dd 0xca947127, 0x27385b26    ; 08148: v_dual_max_num_f32 v39, v39, v56 :: v_dual_max_num_f32 v56, v38, v45
    dd 0xbf870111    ; 08150: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x7e4c02fa, 0xff016827    ; 08154: v_mov_b32_dpp v38, v39 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0x7e7202fa, 0xff016138    ; 0815c: v_mov_b32_dpp v57, v56 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf8700c1    ; 08164: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_1)
    dd 0xca944d27, 0x26387338    ; 08168: v_dual_max_num_f32 v38, v39, v38 :: v_dual_max_num_f32 v57, v56, v57
    dd 0xbf880f9f    ; 08170: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x27002636    ; 08174: ds_bpermute_b32 v39, v54, v38
    dd 0x7e7402fa, 0xff016239    ; 0817c: v_mov_b32_dpp v58, v57 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0x2c727539    ; 08184: v_max_num_f32_e32 v57, v57, v58
    dd 0xbf870091    ; 08188: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x7e7402fa, 0xff016439    ; 0818c: v_mov_b32_dpp v58, v57 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0x2c727539    ; 08194: v_max_num_f32_e32 v57, v57, v58
    dd 0xbf870091    ; 08198: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x7e7402fa, 0xff016839    ; 0819c: v_mov_b32_dpp v58, v57 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0x2c727539    ; 081a4: v_max_num_f32_e32 v57, v57, v58
    dd 0xbf880f9f    ; 081a8: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x3a003936    ; 081ac: ds_bpermute_b32 v58, v54, v57
    dd 0xbfc60000    ; 081b4: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 081b8: s_wait_alu depctr_vm_vsrc(0)
    dd 0x2c727539    ; 081bc: v_max_num_f32_e32 v57, v57, v58
    dd 0xbf870001    ; 081c0: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd4120003, 0x02027338    ; 081c4: v_cmp_eq_f32_e64 s3, v56, v57
    dd 0xd4120002, 0x0202732d    ; 081cc: v_cmp_eq_f32_e64 s2, v45, v57
    dd 0x7c24732e    ; 081d4: v_cmp_eq_f32_e32 vcc_lo, v46, v57
    dd 0xd4120016, 0x02027329    ; 081d8: v_cmp_eq_f32_e64 s22, v41, v57
    dd 0xd4120014, 0x02027330    ; 081e0: v_cmp_eq_f32_e64 s20, v48, v57
    dd 0xd4120013, 0x0202732f    ; 081e8: v_cmp_eq_f32_e64 s19, v47, v57
    dd 0xd4120011, 0x0202733e    ; 081f0: v_cmp_eq_f32_e64 s17, v62, v57
    dd 0xd4120010, 0x02027328    ; 081f8: v_cmp_eq_f32_e64 s16, v40, v57
    dd 0xd412000f, 0x0202733c    ; 08200: v_cmp_eq_f32_e64 s15, v60, v57
    dd 0xd412000e, 0x02027331    ; 08208: v_cmp_eq_f32_e64 s14, v49, v57
    dd 0xd412000c, 0x0202732a    ; 08210: v_cmp_eq_f32_e64 s12, v42, v57
    dd 0xd412000b, 0x0202732b    ; 08218: v_cmp_eq_f32_e64 s11, v43, v57
    dd 0xd4120007, 0x0202732c    ; 08220: v_cmp_eq_f32_e64 s7, v44, v57
    dd 0xd5010028, 0x00091680    ; 08228: v_cndmask_b32_e64 v40, 0, 11, s2
    dd 0xbe850803    ; 08230: s_ctz_i32_b32 s5, s3
    dd 0xbf078003    ; 08234: s_cmp_lg_u32 s3, 0
    dd 0x984a8005    ; 08238: s_cselect_b32 s74, s5, 0
    dd 0xbf8704a1    ; 0823c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xd5010028, 0x01a91528    ; 08240: v_cndmask_b32_e64 v40, v40, 10, vcc_lo
    dd 0x8104c103    ; 08248: s_add_co_i32 s4, s3, -1
    dd 0x8b040403    ; 0824c: s_and_b32 s4, s3, s4
    dd 0xbf870091    ; 08250: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010028, 0x00591328    ; 08254: v_cndmask_b32_e64 v40, v40, 9, s22
    dd 0xd5010028, 0x00511128    ; 0825c: v_cndmask_b32_e64 v40, v40, 8, s20
    dd 0xbf870091    ; 08264: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010028, 0x004d0f28    ; 08268: v_cndmask_b32_e64 v40, v40, 7, s19
    dd 0xd5010028, 0x00450d28    ; 08270: v_cndmask_b32_e64 v40, v40, 6, s17
    dd 0xbf870091    ; 08278: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010028, 0x00410b28    ; 0827c: v_cndmask_b32_e64 v40, v40, 5, s16
    dd 0xd5010028, 0x003d0928    ; 08284: v_cndmask_b32_e64 v40, v40, 4, s15
    dd 0xbf870091    ; 0828c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010028, 0x00390728    ; 08290: v_cndmask_b32_e64 v40, v40, 3, s14
    dd 0xd5010028, 0x00310528    ; 08298: v_cndmask_b32_e64 v40, v40, 2, s12
    dd 0xbf870091    ; 082a0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010028, 0x002d0328    ; 082a4: v_cndmask_b32_e64 v40, v40, 1, s11
    dd 0xd5010028, 0x001d0128    ; 082ac: v_cndmask_b32_e64 v40, v40, 0, s7
    dd 0xbf870091    ; 082b4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf452085, 0x00280083, 0x28402829    ; 082b8: v_dual_lshlrev_b32 v41, 5, v40 :: v_dual_bitop2_b32 v40, 3, v40 bitop3:0x40
    dd 0x365252ff, 0x7fffff80    ; 082c4: v_and_b32_e32 v41, 0x7fffff80, v41
    dd 0xbf870001    ; 082cc: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd6580028, 0x04d65328    ; 082d0: v_or3_b32 v40, v40, v41, v53
    dd 0xbfa2129d    ; 082d8: s_cbranch_scc1 4765
    dd 0x2c4c4f26    ; 082dc: v_max_num_f32_e32 v38, v38, v39
    dd 0xd5010019, 0x000a330e    ; 082e0: v_cndmask_b32_e64 v25, v14, v25, s2
    dd 0xbf870193    ; 082e8: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd7600049, 0x02009528    ; 082ec: v_readlane_b32 s73, v40, s74
    dd 0xd4120017, 0x02024d37    ; 082f4: v_cmp_eq_f32_e64 s23, v55, v38
    dd 0xbf870003    ; 082fc: s_delay_alu instid0(VALU_DEP_3)
    dd 0x02303119    ; 08300: v_cndmask_b32_e32 v24, v25, v24, vcc_lo
    dd 0xd4120015, 0x02024d25    ; 08304: v_cmp_eq_f32_e64 s21, v37, v38
    dd 0xd4120012, 0x02024d24    ; 0830c: v_cmp_eq_f32_e64 s18, v36, v38
    dd 0xd412000d, 0x02024d23    ; 08314: v_cmp_eq_f32_e64 s13, v35, v38
    dd 0xd412000a, 0x02024d22    ; 0831c: v_cmp_eq_f32_e64 s10, v34, v38
    dd 0xd4120009, 0x02024d21    ; 08324: v_cmp_eq_f32_e64 s9, v33, v38
    dd 0xd4120008, 0x02024d20    ; 0832c: v_cmp_eq_f32_e64 s8, v32, v38
    dd 0x7c244d1f    ; 08334: v_cmp_eq_f32_e32 vcc_lo, v31, v38
    dd 0xd4120002, 0x02024d1e    ; 08338: v_cmp_eq_f32_e64 s2, v30, v38
    dd 0xd4120003, 0x02024d1b    ; 08340: v_cmp_eq_f32_e64 s3, v27, v38
    dd 0xd4120004, 0x02024d1a    ; 08348: v_cmp_eq_f32_e64 s4, v26, v38
    dd 0xd4120005, 0x02024d1d    ; 08350: v_cmp_eq_f32_e64 s5, v29, v38
    dd 0xd4120006, 0x02024d1c    ; 08358: v_cmp_eq_f32_e64 s6, v28, v38
    dd 0xd5010017, 0x005a2f18    ; 08360: v_cndmask_b32_e64 v23, v24, v23, s22
    dd 0xd5010018, 0x00551680    ; 08368: v_cndmask_b32_e64 v24, 0, 11, s21
    dd 0xbe960817    ; 08370: s_ctz_i32_b32 s22, s23
    dd 0xbf078017    ; 08374: s_cmp_lg_u32 s23, 0
    dd 0xbf870112    ; 08378: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010016, 0x00522d17    ; 0837c: v_cndmask_b32_e64 v22, v23, v22, s20
    dd 0xd5010017, 0x00491518    ; 08384: v_cndmask_b32_e64 v23, v24, 10, s18
    dd 0x98148016    ; 0838c: s_cselect_b32 s20, s22, 0
    dd 0x814bc117    ; 08390: s_add_co_i32 s75, s23, -1
    dd 0xbf870112    ; 08394: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010015, 0x004e2b16    ; 08398: v_cndmask_b32_e64 v21, v22, v21, s19
    dd 0xd5010016, 0x00351317    ; 083a0: v_cndmask_b32_e64 v22, v23, 9, s13
    dd 0x8b134b17    ; 083a8: s_and_b32 s19, s23, s75
    dd 0xbf870112    ; 083ac: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010014, 0x00462915    ; 083b0: v_cndmask_b32_e64 v20, v21, v20, s17
    dd 0xd5010015, 0x00291116    ; 083b8: v_cndmask_b32_e64 v21, v22, 8, s10
    dd 0xbf870112    ; 083c0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010013, 0x00422714    ; 083c4: v_cndmask_b32_e64 v19, v20, v19, s16
    dd 0xd5010014, 0x00250f15    ; 083cc: v_cndmask_b32_e64 v20, v21, 7, s9
    dd 0xbf870112    ; 083d4: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010012, 0x003e2513    ; 083d8: v_cndmask_b32_e64 v18, v19, v18, s15
    dd 0xd5010013, 0x00210d14    ; 083e0: v_cndmask_b32_e64 v19, v20, 6, s8
    dd 0xbf870112    ; 083e8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010011, 0x003a2312    ; 083ec: v_cndmask_b32_e64 v17, v18, v17, s14
    dd 0xd5010012, 0x01a90b13    ; 083f4: v_cndmask_b32_e64 v18, v19, 5, vcc_lo
    dd 0xbf870112    ; 083fc: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010010, 0x00322111    ; 08400: v_cndmask_b32_e64 v16, v17, v16, s12
    dd 0xd5010011, 0x00090912    ; 08408: v_cndmask_b32_e64 v17, v18, 4, s2
    dd 0xbf870112    ; 08410: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd501000f, 0x002e1f10    ; 08414: v_cndmask_b32_e64 v15, v16, v15, s11
    dd 0xd5010010, 0x000d0711    ; 0841c: v_cndmask_b32_e64 v16, v17, 3, s3
    dd 0xbf870112    ; 08424: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd501000e, 0x001e1d0f    ; 08428: v_cndmask_b32_e64 v14, v15, v14, s7
    dd 0xd501000f, 0x00110510    ; 08430: v_cndmask_b32_e64 v15, v16, 2, s4
    dd 0xbf870112    ; 08438: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd7600013, 0x0200950e    ; 0843c: v_readlane_b32 s19, v14, s74
    dd 0xd501000e, 0x0015030f    ; 08444: v_cndmask_b32_e64 v14, v15, 1, s5
    dd 0xbf870091    ; 0844c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501000e, 0x0019010e    ; 08450: v_cndmask_b32_e64 v14, v14, 0, s6
    dd 0xcf452085, 0x000e0083, 0x0e400e0f    ; 08458: v_dual_lshlrev_b32 v15, 5, v14 :: v_dual_bitop2_b32 v14, 3, v14 bitop3:0x40
    dd 0xbf870091    ; 08464: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x361e1eff, 0x7fffff80    ; 08468: v_and_b32_e32 v15, 0x7fffff80, v15
    dd 0xd658000e, 0x04d61f0e    ; 08470: v_or3_b32 v14, v14, v15, v53
    dd 0xbfa2125c    ; 08478: s_cbranch_scc1 4700
    dd 0xd44a000b, 0x02020280    ; 0847c: v_cmp_eq_u32_e64 s11, 0, v1
    dd 0xd44a000c, 0x02020281    ; 08484: v_cmp_eq_u32_e64 s12, 1, v1
    dd 0xd44a000e, 0x02020282    ; 0848c: v_cmp_eq_u32_e64 s14, 2, v1
    dd 0xd44a000f, 0x02020283    ; 08494: v_cmp_eq_u32_e64 s15, 3, v1
    dd 0xd44a0010, 0x02020284    ; 0849c: v_cmp_eq_u32_e64 s16, 4, v1
    dd 0xd44a0011, 0x02020285    ; 084a4: v_cmp_eq_u32_e64 s17, 5, v1
    dd 0xd501000d, 0x00561b02    ; 084ac: v_cndmask_b32_e64 v13, v2, v13, s21
    dd 0xd7600015, 0x0200290e    ; 084b4: v_readlane_b32 s21, v14, s20
    dd 0xd44c0007, 0x02020286    ; 084bc: v_cmp_gt_u32_e64 s7, 6, v1
    dd 0xd501000e, 0x002c3a80    ; 084c4: v_cndmask_b32_e64 v14, 0, s29, s11
    dd 0xd501000f, 0x002c3880    ; 084cc: v_cndmask_b32_e64 v15, 0, s28, s11
    dd 0xd5010010, 0x002c3c80    ; 084d4: v_cndmask_b32_e64 v16, 0, s30, s11
    dd 0xd5010011, 0x002c3e80    ; 084dc: v_cndmask_b32_e64 v17, 0, s31, s11
    dd 0xd501000c, 0x004a190d    ; 084e4: v_cndmask_b32_e64 v12, v13, v12, s18
    dd 0xd501000d, 0x00304b0e    ; 084ec: v_cndmask_b32_e64 v13, v14, s37, s12
    dd 0xd501000e, 0x0030490f    ; 084f4: v_cndmask_b32_e64 v14, v15, s36, s12
    dd 0xd501000f, 0x00304d10    ; 084fc: v_cndmask_b32_e64 v15, v16, s38, s12
    dd 0xd5010010, 0x00304f11    ; 08504: v_cndmask_b32_e64 v16, v17, s39, s12
    dd 0xd501000b, 0x0036170c    ; 0850c: v_cndmask_b32_e64 v11, v12, v11, s13
    dd 0xd501000c, 0x0038550d    ; 08514: v_cndmask_b32_e64 v12, v13, s42, s14
    dd 0xd501000d, 0x0038510e    ; 0851c: v_cndmask_b32_e64 v13, v14, s40, s14
    dd 0xd501000e, 0x0038530f    ; 08524: v_cndmask_b32_e64 v14, v15, s41, s14
    dd 0xd501000f, 0x00385710    ; 0852c: v_cndmask_b32_e64 v15, v16, s43, s14
    dd 0xd501000a, 0x002a150b    ; 08534: v_cndmask_b32_e64 v10, v11, v10, s10
    dd 0xd501000b, 0x003c5d0c    ; 0853c: v_cndmask_b32_e64 v11, v12, s46, s15
    dd 0xd501000c, 0x003c590d    ; 08544: v_cndmask_b32_e64 v12, v13, s44, s15
    dd 0xd501000d, 0x003c5b0e    ; 0854c: v_cndmask_b32_e64 v13, v14, s45, s15
    dd 0xd501000e, 0x003c5f0f    ; 08554: v_cndmask_b32_e64 v14, v15, s47, s15
    dd 0xd5010009, 0x0026130a    ; 0855c: v_cndmask_b32_e64 v9, v10, v9, s9
    dd 0xd501000a, 0x0040870b    ; 08564: v_cndmask_b32_e64 v10, v11, s67, s16
    dd 0xd501000c, 0x0040610c    ; 0856c: v_cndmask_b32_e64 v12, v12, s48, s16
    dd 0xd501000d, 0x0040630d    ; 08574: v_cndmask_b32_e64 v13, v13, s49, s16
    dd 0xd501000e, 0x0040890e    ; 0857c: v_cndmask_b32_e64 v14, v14, s68, s16
    dd 0xd5010009, 0x00221109    ; 08584: v_cndmask_b32_e64 v9, v9, v8, s8
    dd 0xd501000b, 0x0044270a    ; 0858c: v_cndmask_b32_e64 v11, v10, s19, s17
    dd 0xaa888622    ; 08594: s_mul_u64 s[8:9], s[34:35], 6
    dd 0xd501000a, 0x0044930d    ; 08598: v_cndmask_b32_e64 v10, v13, s73, s17
    dd 0xd5010008, 0x00442b0e    ; 085a0: v_cndmask_b32_e64 v8, v14, s21, s17
    dd 0x020e0f09    ; 085a8: v_cndmask_b32_e32 v7, v9, v7, vcc_lo
    dd 0xbf870091    ; 085ac: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010006, 0x000a0d07    ; 085b0: v_cndmask_b32_e64 v6, v7, v6, s2
    dd 0xd5010005, 0x000e0b06    ; 085b8: v_cndmask_b32_e64 v5, v6, v5, s3
    dd 0xbf870091    ; 085c0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010004, 0x00120905    ; 085c4: v_cndmask_b32_e64 v4, v5, v4, s4
    dd 0xd5010003, 0x00160704    ; 085cc: v_cndmask_b32_e64 v3, v4, v3, s5
    dd 0xbf870091    ; 085d4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010002, 0x001a0503    ; 085d8: v_cndmask_b32_e64 v2, v3, v2, s6
    dd 0xd7600002, 0x02002902    ; 085e0: v_readlane_b32 s2, v2, s20
    dd 0xbf870001    ; 085e8: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd5010009, 0x0044050c    ; 085ec: v_cndmask_b32_e64 v9, v12, s2, s17
    dd 0xbe832007    ; 085f4: s_and_saveexec_b32 s3, s7
    dd 0xbfa5009f    ; 085f8: s_cbranch_execz 159
    dd 0xd60b0002, 0x04050d33    ; 085fc: v_mad_u32_u24 v2, v51, 6, v1
    dd 0x7e060280    ; 08604: v_mov_b32_e32 v3, 0
    dd 0xa004801d    ; 08608: s_add_f32 s4, s29, 0
    dd 0x8b057e46    ; 0860c: s_and_b32 s5, s70, exec_lo
    dd 0xbf870112    ; 08610: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x30180482    ; 08614: v_lshlrev_b32_e32 v12, 2, v2
    dd 0x50080408    ; 08618: v_add_nc_u64_e32 v[4:5], s[8:9], v[2:3]
    dd 0xa0042504    ; 0861c: s_add_f32 s4, s4, s37
    dd 0xbf881f9f    ; 08620: s_wait_alu depctr_va_vdst(1)
    dd 0xd8347400, 0x00000a0c    ; 08624: ds_store_b32 v12, v10 offset:29696
    dd 0xa0042a04    ; 0862c: s_add_f32 s4, s4, s42
    dd 0x3e080882    ; 08630: v_lshlrev_b64_e32 v[4:5], 2, v[4:5]
    dd 0xbf87009a    ; 08634: s_delay_alu instid0(SALU_CYCLE_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xa0042e04    ; 08638: s_add_f32 s4, s4, s46
    dd 0x500c0836    ; 0863c: v_add_nc_u64_e32 v[6:7], s[54:55], v[4:5]
    dd 0x50080838    ; 08640: v_add_nc_u64_e32 v[4:5], s[56:57], v[4:5]
    dd 0xbf870599    ; 08644: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_3)
    dd 0xa0044304    ; 08648: s_add_f32 s4, s4, s67
    dd 0xa0041304    ; 0864c: s_add_f32 s4, s4, s19
    dd 0xbf87059b    ; 08650: s_delay_alu instid0(SALU_CYCLE_3) | instskip(NEXT) | instid1(SALU_CYCLE_3)
    dd 0xa004ff04, 0x1e3ce508    ; 08654: s_add_f32 s4, s4, 0x1e3ce508
    dd 0xd6fc7c03, 0x042c0804    ; 0865c: v_div_scale_f32 v3, null, s4, s4, v11
    dd 0xd6fc6a0d, 0x042c090b    ; 08664: v_div_scale_f32 v13, vcc_lo, v11, s4, v11
    dd 0xbf8702a2    ; 0866c: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(TRANS32_DEP_1)
    dd 0x7e1c5503    ; 08670: v_rcp_f32_e32 v14, v3
    dd 0x7e000000    ; 08674: v_nop
    dd 0xd613000f, 0x23ca1d03    ; 08678: v_fma_f32 v15, -v3, v14, 1.0
    dd 0xbf870091    ; 08680: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x561c1d0f    ; 08684: v_fmac_f32_e32 v14, v15, v14
    dd 0x101e1d0d    ; 08688: v_mul_f32_e32 v15, v13, v14
    dd 0xbf870091    ; 0868c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6130010, 0x24361f03    ; 08690: v_fma_f32 v16, -v3, v15, v13
    dd 0x561e1d10    ; 08698: v_fmac_f32_e32 v15, v16, v14
    dd 0xbf870091    ; 0869c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6130003, 0x24361f03    ; 086a0: v_fma_f32 v3, -v3, v15, v13
    dd 0xd6370003, 0x043e1d03    ; 086a8: v_div_fmas_f32 v3, v3, v14, v15
    dd 0xbf870091    ; 086b0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6270003, 0x042c0903    ; 086b4: v_div_fixup_f32 v3, v3, s4, v11
    dd 0x10060645    ; 086bc: v_mul_f32_e32 v3, s69, v3
    dd 0xbfa10059    ; 086c0: s_cbranch_scc0 89
    dd 0xbf880f9f    ; 086c4: s_wait_alu depctr_va_vdst(0)
    dd 0xee06807c, 0x05000000, 0x00000006    ; 086c8: global_store_b32 v[6:7], v10, off
    dd 0xee06807c, 0x01800000, 0x00000004    ; 086d4: global_store_b32 v[4:5], v3, off
    dd 0xbfc50000    ; 086e0: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 086e4: s_wait_alu depctr_vm_vsrc(0)
    dd 0x380818ff, 0x00011c00    ; 086e8: v_or_b32_e32 v4, 0x11c00, v12
    dd 0x4a0a18ff, 0x00011d80    ; 086f0: v_add_nc_u32_e32 v5, 0x11d80, v12
    dd 0xbf881f9f    ; 086f8: s_wait_alu depctr_va_vdst(1)
    dd 0xd8340000, 0x00000a04    ; 086fc: ds_store_b32 v4, v10
    dd 0xbf880f9f    ; 08704: s_wait_alu depctr_va_vdst(0)
    dd 0xd8340000, 0x00000305    ; 08708: ds_store_b32 v5, v3
    dd 0xbfa0004d    ; 08710: s_branch 77
    dd 0xbf8701a1    ; 08714: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xd6fc7c04, 0x04088844    ; 08718: v_div_scale_f32 v4, null, s68, s68, v2
    dd 0xd6fc6a06, 0x04088902    ; 08720: v_div_scale_f32 v6, vcc_lo, v2, s68, v2
    dd 0xd6fc7c07, 0x040c8844    ; 08728: v_div_scale_f32 v7, null, s68, s68, v3
    dd 0xbf870003    ; 08730: s_delay_alu instid0(VALU_DEP_3)
    dd 0x7e165504    ; 08734: v_rcp_f32_e32 v11, v4
    dd 0xd6fc000c, 0x040c8903    ; 08738: v_div_scale_f32 v12, s0, v3, s68, v3
    dd 0xd6fc7c0d, 0x04148844    ; 08740: v_div_scale_f32 v13, null, s68, s68, v5
    dd 0xd6fc010e, 0x04148905    ; 08748: v_div_scale_f32 v14, s1, v5, s68, v5
    dd 0x7e205507    ; 08750: v_rcp_f32_e32 v16, v7
    dd 0xbf870392    ; 08754: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(TRANS32_DEP_3)
    dd 0x7e22550d    ; 08758: v_rcp_f32_e32 v17, v13
    dd 0xd6130012, 0x23ca1704    ; 0875c: v_fma_f32 v18, -v4, v11, 1.0
    dd 0xbf870116    ; 08764: s_delay_alu instid0(TRANS32_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd6130013, 0x23ca2107    ; 08768: v_fma_f32 v19, -v7, v16, 1.0
    dd 0x56161712    ; 08770: v_fmac_f32_e32 v11, v18, v11
    dd 0xbf870115    ; 08774: s_delay_alu instid0(TRANS32_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd6130012, 0x23ca230d    ; 08778: v_fma_f32 v18, -v13, v17, 1.0
    dd 0xc8062113, 0x10121706    ; 08780: v_dual_fmac_f32 v16, v19, v16 :: v_dual_mul_f32 v19, v6, v11
    dd 0xbf870091    ; 08788: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xc8062312, 0x1112210c    ; 0878c: v_dual_fmac_f32 v17, v18, v17 :: v_dual_mul_f32 v18, v12, v16
    dd 0xcf4c3104, 0x0613030e, 0x15001114    ; 08794: v_dual_fma_f32 v20, -v4, v19, v6 :: v_dual_mul_f32 v21, v14, v17
    dd 0xbf870111    ; 087a0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcf4c0107, 0x0c120314, 0x13000b16    ; 087a4: v_dual_fma_f32 v22, -v7, v18, v12 :: v_dual_fmac_f32 v19, v20, v11
    dd 0xd6130014, 0x243a2b0d    ; 087b0: v_fma_f32 v20, -v13, v21, v14
    dd 0xbf870192    ; 087b8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x56242116    ; 087bc: v_fmac_f32_e32 v18, v22, v16
    dd 0xd6130004, 0x241a2704    ; 087c0: v_fma_f32 v4, -v4, v19, v6
    dd 0xbf870112    ; 087c8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcf013114, 0x00111107, 0x060c1215    ; 087cc: v_dual_fmac_f32 v21, v20, v17 :: v_dual_fma_f32 v6, -v7, v18, v12
    dd 0xd6370004, 0x044e1704    ; 087d8: v_div_fmas_f32 v4, v4, v11, v19
    dd 0xbeea0000    ; 087e0: s_mov_b32 vcc_lo, s0
    dd 0xbf870192    ; 087e4: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd6130007, 0x243a2b0d    ; 087e8: v_fma_f32 v7, -v13, v21, v14
    dd 0xd6370006, 0x044a2106    ; 087f0: v_div_fmas_f32 v6, v6, v16, v18
    dd 0xbf8701a3    ; 087f8: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xd6270002, 0x04088904    ; 087fc: v_div_fixup_f32 v2, v4, s68, v2
    dd 0xbeea0001    ; 08804: s_mov_b32 vcc_lo, s1
    dd 0xd6370004, 0x04562307    ; 08808: v_div_fmas_f32 v4, v7, v17, v21
    dd 0xbf870113    ; 08810: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd6270003, 0x040c8906    ; 08814: v_div_fixup_f32 v3, v6, s68, v3
    dd 0xd6270005, 0x04148904    ; 0881c: v_div_fixup_f32 v5, v4, s68, v5
    dd 0xbfa0e1fa    ; 08824: s_branch 57850
    dd 0xbf880f9f    ; 08828: s_wait_alu depctr_va_vdst(0)
    dd 0xee06807c, 0x05080000, 0x00000006    ; 0882c: global_store_b32 v[6:7], v10, off scope:SCOPE_DEV
    dd 0xbfc50000    ; 08838: s_wait_xcnt 0x0
    dd 0xee06807c, 0x01880000, 0x00000004    ; 0883c: global_store_b32 v[4:5], v3, off scope:SCOPE_DEV
    dd 0xbfc50000    ; 08848: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 0884c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x32060483    ; 08850: v_lshrrev_b32_e32 v3, 3, v2
    dd 0xd5180002, 0x02010302    ; 08854: v_lshlrev_b32_e64 v2, v2, 1
    dd 0xbf870092    ; 0885c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x3606068c    ; 08860: v_and_b32_e32 v3, 12, v3
    dd 0xd6350003, 0x040d190a    ; 08864: v_mad_u32 v3, v10, 12, v3
    dd 0xbf880f9f    ; 0886c: s_wait_alu depctr_va_vdst(0)
    dd 0xd8286200, 0x00000203    ; 08870: ds_or_b32 v3, v2 offset:25088
    dd 0x8c7e037e    ; 08878: s_or_b32 exec_lo, exec_lo, s3
    dd 0x8b040107    ; 0887c: s_and_b32 s4, s7, s1
    dd 0xbe810018    ; 08880: s_mov_b32 s1, s24
    dd 0xbe832004    ; 08884: s_and_saveexec_b32 s3, s4
    dd 0xbfa50052    ; 08888: s_cbranch_execz 82
    dd 0xbf88ff83    ; 0888c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd60b0002, 0x04050d34    ; 08890: v_mad_u32_u24 v2, v52, 6, v1
    dd 0x7e060280    ; 08898: v_mov_b32_e32 v3, 0
    dd 0xa004801c    ; 0889c: s_add_f32 s4, s28, 0
    dd 0x8b01467e    ; 088a0: s_and_b32 s1, exec_lo, s70
    dd 0xbf870112    ; 088a4: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x30140482    ; 088a8: v_lshlrev_b32_e32 v10, 2, v2
    dd 0x50080408    ; 088ac: v_add_nc_u64_e32 v[4:5], s[8:9], v[2:3]
    dd 0xa0042404    ; 088b0: s_add_f32 s4, s4, s36
    dd 0xbf881f9f    ; 088b4: s_wait_alu depctr_va_vdst(1)
    dd 0xd8347400, 0x0000080a    ; 088b8: ds_store_b32 v10, v8 offset:29696
    dd 0xa0042804    ; 088c0: s_add_f32 s4, s4, s40
    dd 0x3e080882    ; 088c4: v_lshlrev_b64_e32 v[4:5], 2, v[4:5]
    dd 0xbf87009a    ; 088c8: s_delay_alu instid0(SALU_CYCLE_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xa0042c04    ; 088cc: s_add_f32 s4, s4, s44
    dd 0x500c0836    ; 088d0: v_add_nc_u64_e32 v[6:7], s[54:55], v[4:5]
    dd 0x50080838    ; 088d4: v_add_nc_u64_e32 v[4:5], s[56:57], v[4:5]
    dd 0xbf870599    ; 088d8: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_3)
    dd 0xa0043004    ; 088dc: s_add_f32 s4, s4, s48
    dd 0xa0020204    ; 088e0: s_add_f32 s2, s4, s2
    dd 0xbf87059b    ; 088e4: s_delay_alu instid0(SALU_CYCLE_3) | instskip(NEXT) | instid1(SALU_CYCLE_3)
    dd 0xa002ff02, 0x1e3ce508    ; 088e8: s_add_f32 s2, s2, 0x1e3ce508
    dd 0xd6fc7c03, 0x04240402    ; 088f0: v_div_scale_f32 v3, null, s2, s2, v9
    dd 0xd6fc6a0b, 0x04240509    ; 088f8: v_div_scale_f32 v11, vcc_lo, v9, s2, v9
    dd 0xbf8702a2    ; 08900: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(TRANS32_DEP_1)
    dd 0x7e185503    ; 08904: v_rcp_f32_e32 v12, v3
    dd 0x7e000000    ; 08908: v_nop
    dd 0xd613000d, 0x23ca1903    ; 0890c: v_fma_f32 v13, -v3, v12, 1.0
    dd 0xbf870091    ; 08914: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x5618190d    ; 08918: v_fmac_f32_e32 v12, v13, v12
    dd 0x101a190b    ; 0891c: v_mul_f32_e32 v13, v11, v12
    dd 0xbf870091    ; 08920: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd613000e, 0x242e1b03    ; 08924: v_fma_f32 v14, -v3, v13, v11
    dd 0x561a190e    ; 0892c: v_fmac_f32_e32 v13, v14, v12
    dd 0xbf870091    ; 08930: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6130003, 0x242e1b03    ; 08934: v_fma_f32 v3, -v3, v13, v11
    dd 0xd6370003, 0x04361903    ; 0893c: v_div_fmas_f32 v3, v3, v12, v13
    dd 0xbf870091    ; 08944: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6270003, 0x04240503    ; 08948: v_div_fixup_f32 v3, v3, s2, v9
    dd 0x10060645    ; 08950: v_mul_f32_e32 v3, s69, v3
    dd 0xbeea0001    ; 08954: s_mov_b32 vcc_lo, s1
    dd 0xbfa30015    ; 08958: s_cbranch_vccz 21
    dd 0xbf880f9f    ; 0895c: s_wait_alu depctr_va_vdst(0)
    dd 0xee06807c, 0x04000000, 0x00000006    ; 08960: global_store_b32 v[6:7], v8, off
    dd 0xee06807c, 0x01800000, 0x00000004    ; 0896c: global_store_b32 v[4:5], v3, off
    dd 0xbfc50000    ; 08978: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 0897c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x380814ff, 0x00011c00    ; 08980: v_or_b32_e32 v4, 0x11c00, v10
    dd 0x4a0a14ff, 0x00011d80    ; 08988: v_add_nc_u32_e32 v5, 0x11d80, v10
    dd 0x8c017e18    ; 08990: s_or_b32 s1, s24, exec_lo
    dd 0xbf881f9f    ; 08994: s_wait_alu depctr_va_vdst(1)
    dd 0xd8340000, 0x00000804    ; 08998: ds_store_b32 v4, v8
    dd 0xbf880f9f    ; 089a0: s_wait_alu depctr_va_vdst(0)
    dd 0xd8340000, 0x00000305    ; 089a4: ds_store_b32 v5, v3
    dd 0xbfa00009    ; 089ac: s_branch 9
    dd 0xbf880f9f    ; 089b0: s_wait_alu depctr_va_vdst(0)
    dd 0xee06807c, 0x04080000, 0x00000006    ; 089b4: global_store_b32 v[6:7], v8, off scope:SCOPE_DEV
    dd 0xbfc50000    ; 089c0: s_wait_xcnt 0x0
    dd 0xee06807c, 0x01880000, 0x00000004    ; 089c4: global_store_b32 v[4:5], v3, off scope:SCOPE_DEV
    dd 0x8c017e18    ; 089d0: s_or_b32 s1, s24, exec_lo
    dd 0xbfc50000    ; 089d4: s_wait_xcnt 0x0
    dd 0x8c7e037e    ; 089d8: s_or_b32 exec_lo, exec_lo, s3
    dd 0xbf8704a9    ; 089dc: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x91027e18    ; 089e0: s_and_not1_b32 s2, s24, exec_lo
    dd 0x8b017e01    ; 089e4: s_and_b32 s1, s1, exec_lo
    dd 0x8c180102    ; 089e8: s_or_b32 s24, s2, s1
    dd 0x8c7e197e    ; 089ec: s_or_b32 exec_lo, exec_lo, s25
    dd 0xbe812018    ; 089f0: s_and_saveexec_b32 s1, s24
    dd 0xbfa5000c    ; 089f4: s_cbranch_execz 12
    dd 0xbf88ff83    ; 089f8: s_wait_alu depctr_vm_vsrc(0)
    dd 0x32060483    ; 089fc: v_lshrrev_b32_e32 v3, 3, v2
    dd 0xd5180002, 0x02010302    ; 08a00: v_lshlrev_b32_e64 v2, v2, 1
    dd 0xbf870092    ; 08a08: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x360606ff, 0x1ffffffc    ; 08a0c: v_and_b32_e32 v3, 0x1ffffffc, v3
    dd 0xd6350003, 0x040d1908    ; 08a14: v_mad_u32 v3, v8, 12, v3
    dd 0xbf880f9f    ; 08a1c: s_wait_alu depctr_va_vdst(0)
    dd 0xd8286200, 0x00000203    ; 08a20: ds_or_b32 v3, v2 offset:25088
    dd 0x8c7e017e    ; 08a28: s_or_b32 exec_lo, exec_lo, s1
    dd 0xbfc60000    ; 08a2c: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 08a30: s_barrier_signal -1
    dd 0x8502823d    ; 08a34: s_lshr_b32 s2, s61, 2
    dd 0x96043c3d    ; 08a38: s_mul_i32 s4, s61, s60
    dd 0xbf94ffff    ; 08a3c: s_barrier_wait 0xffff
    dd 0xbe81007e    ; 08a40: s_mov_b32 s1, exec_lo
    dd 0x7d980002    ; 08a44: v_cmpx_gt_u32_e32 s2, v0
    dd 0xbfa50047    ; 08a48: s_cbranch_execz 71
    dd 0xbf88ff83    ; 08a4c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x161400b0    ; 08a50: v_mul_u32_u24_e32 v10, 48, v0
    dd 0xbe850080    ; 08a54: s_mov_b32 s5, 0
    dd 0x86439f42    ; 08a58: s_ashr_i32 s67, s66, 31
    dd 0x84868204    ; 08a5c: s_lshl_b64 s[6:7], s[4:5], 2
    dd 0xbe830005    ; 08a60: s_mov_b32 s3, s5
    dd 0xa9860632    ; 08a64: s_add_nc_u64 s[6:7], s[50:51], s[6:7]
    dd 0xbf880f9f    ; 08a68: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc6200, 0x0200000a    ; 08a6c: ds_load_b128 v[2:5], v10 offset:25088
    dd 0xdbfc6210, 0x0600000a    ; 08a74: ds_load_b128 v[6:9], v10 offset:25104
    dd 0xbf88ff83    ; 08a7c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xdbfc6220, 0x0a00000a    ; 08a80: ds_load_b128 v[10:13], v10 offset:25120
    dd 0xaa820242    ; 08a88: s_mul_u64 s[2:3], s[66:67], s[2:3]
    dd 0xbf870499    ; 08a8c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x84828202    ; 08a90: s_lshl_b64 s[2:3], s[2:3], 2
    dd 0xa9820206    ; 08a94: s_add_nc_u64 s[2:3], s[6:7], s[2:3]
    dd 0xbfc60002    ; 08a98: s_wait_dscnt 0x2
    dd 0xd71e0005, 0x02010105    ; 08a9c: v_bcnt_u32_b32 v5, v5, 0
    dd 0xbfc60001    ; 08aa4: s_wait_dscnt 0x1
    dd 0xd71e0008, 0x02010108    ; 08aa8: v_bcnt_u32_b32 v8, v8, 0
    dd 0xbfc60000    ; 08ab0: s_wait_dscnt 0x0
    dd 0xd71e000b, 0x0201010b    ; 08ab4: v_bcnt_u32_b32 v11, v11, 0
    dd 0xd71e0002, 0x02010102    ; 08abc: v_bcnt_u32_b32 v2, v2, 0
    dd 0xd71e000c, 0x0201010c    ; 08ac4: v_bcnt_u32_b32 v12, v12, 0
    dd 0xd71e0009, 0x02010109    ; 08acc: v_bcnt_u32_b32 v9, v9, 0
    dd 0xd71e0006, 0x02010106    ; 08ad4: v_bcnt_u32_b32 v6, v6, 0
    dd 0xd71e0003, 0x02010103    ; 08adc: v_bcnt_u32_b32 v3, v3, 0
    dd 0xd71e000d, 0x0201010d    ; 08ae4: v_bcnt_u32_b32 v13, v13, 0
    dd 0xbf88ff83    ; 08aec: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd71e000a, 0x0201010a    ; 08af0: v_bcnt_u32_b32 v10, v10, 0
    dd 0xd71e0007, 0x02010107    ; 08af8: v_bcnt_u32_b32 v7, v7, 0
    dd 0xd71e0004, 0x02010104    ; 08b00: v_bcnt_u32_b32 v4, v4, 0
    dd 0xd655000b, 0x0436170c    ; 08b08: v_add3_u32 v11, v12, v11, v13
    dd 0xbf870214    ; 08b10: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd6550008, 0x042a1109    ; 08b14: v_add3_u32 v8, v9, v8, v10
    dd 0xd6550005, 0x041e0b06    ; 08b1c: v_add3_u32 v5, v6, v5, v7
    dd 0xbf870214    ; 08b24: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd6550003, 0x04120503    ; 08b28: v_add3_u32 v3, v3, v2, v4
    dd 0xd7380002, 0x02021688    ; 08b30: v_lshlrev_b16 v2.l, 8, v11.l
    dd 0xbf870113    ; 08b38: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd7384002, 0x02020a88    ; 08b3c: v_lshlrev_b16 v2.h, 8, v5.l op_sel:[0,0,1]
    dd 0xd7634003, 0x02020508    ; 08b44: v_or_b16 v3.h, v8.l, v2.l op_sel:[0,0,1]
    dd 0xbf870002    ; 08b4c: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd7631003, 0x02020503    ; 08b50: v_or_b16 v3.l, v3.l, v2.h op_sel:[0,1,0]
    dd 0xbf880f9f    ; 08b58: s_wait_alu depctr_va_vdst(0)
    dd 0xee068002, 0x01890000, 0x00000000    ; 08b5c: global_store_b32 v0, v3, s[2:3] scale_offset scope:SCOPE_DEV
    dd 0xbfc50000    ; 08b68: s_wait_xcnt 0x0
    dd 0x8c7e017e    ; 08b6c: s_or_b32 exec_lo, exec_lo, s1
    dd 0x96483e48    ; 08b70: s_mul_i32 s72, s72, s62
    dd 0xbf870009    ; 08b74: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xd4430001, 0x02020048    ; 08b78: v_cmp_le_i32_e64 s1, s72, v0
    dd 0xbe82007e    ; 08b80: s_mov_b32 s2, exec_lo
    dd 0x7d880048    ; 08b84: v_cmpx_gt_i32_e32 s72, v0
    dd 0xbfa50077    ; 08b88: s_cbranch_execz 119
    dd 0xbf88ff83    ; 08b8c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf448082, 0x00000080, 0x04000002    ; 08b90: v_dual_lshlrev_b32 v2, 2, v0 :: v_dual_mov_b32 v4, 0
    dd 0xbf880f9f    ; 08b9c: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d87400, 0x03000002    ; 08ba0: ds_load_b32 v3, v2 offset:29696
    dd 0xbe83007e    ; 08ba8: s_mov_b32 s3, exec_lo
    dd 0x7d9a6680    ; 08bac: v_cmpx_ne_u32_e32 0, v51
    dd 0xbfa50044    ; 08bb0: s_cbranch_execz 68
    dd 0xca100080, 0x04040080    ; 08bb4: v_dual_mov_b32 v4, 0 :: v_dual_mov_b32 v5, 0
    dd 0xbe8600c1    ; 08bbc: s_mov_b32 s6, -1
    dd 0xbe85007e    ; 08bc0: s_mov_b32 s5, exec_lo
    dd 0x7d9a6681    ; 08bc4: v_cmpx_ne_u32_e32 1, v51
    dd 0xbfa50022    ; 08bc8: s_cbranch_execz 34
    dd 0xbfc60000    ; 08bcc: s_wait_dscnt 0x0
    dd 0xd72c0006, 0x02011903    ; 08bd0: v_mul_lo_u32 v6, v3, 12
    dd 0xcf212080, 0x00000086, 0x05403304    ; 08bd8: v_dual_mov_b32 v4, 0 :: v_dual_bitop2_b32 v5, 6, v51 bitop3:0x40
    dd 0x7e0e0280    ; 08be4: v_mov_b32_e32 v7, 0
    dd 0xbe860080    ; 08be8: s_mov_b32 s6, 0
    dd 0xbf870002    ; 08bec: s_delay_alu instid0(VALU_DEP_2)
    dd 0x7e100305    ; 08bf0: v_mov_b32_e32 v8, v5
    dd 0xbf88ff83    ; 08bf4: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870114    ; 08bf8: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x4a120cff, 0x00006200    ; 08bfc: v_add_nc_u32_e32 v9, 0x6200, v6
    dd 0xcf410088, 0x000600c2, 0x08000806    ; 08c04: v_dual_add_nc_u32 v6, 8, v6 :: v_dual_add_nc_u32 v8, -2, v8
    dd 0xbf881f9f    ; 08c10: s_wait_alu depctr_va_vdst(1)
    dd 0xd8dc0100, 0x0a000009    ; 08c14: ds_load_2addr_b32 v[10:11], v9 offset1:1
    dd 0x7c941080    ; 08c1c: v_cmp_eq_u32_e32 vcc_lo, 0, v8
    dd 0x8c06066a    ; 08c20: s_or_b32 s6, vcc_lo, s6
    dd 0xbfc60000    ; 08c24: s_wait_dscnt 0x0
    dd 0xd71e0007, 0x02020f0b    ; 08c28: v_bcnt_u32_b32 v7, v11, v7
    dd 0xd71e0004, 0x0202090a    ; 08c30: v_bcnt_u32_b32 v4, v10, v4
    dd 0x917e067e    ; 08c38: s_and_not1_b32 exec_lo, exec_lo, s6
    dd 0xbfa6ffed    ; 08c3c: s_cbranch_execnz 65517
    dd 0x8c7e067e    ; 08c40: s_or_b32 exec_lo, exec_lo, s6
    dd 0xbf870001    ; 08c44: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4a080f04    ; 08c48: v_add_nc_u32_e32 v4, v4, v7
    dd 0x7c9a0b33    ; 08c4c: v_cmp_ne_u32_e32 vcc_lo, v51, v5
    dd 0x92067e6a    ; 08c50: s_or_not1_b32 s6, vcc_lo, exec_lo
    dd 0x8c7e057e    ; 08c54: s_or_b32 exec_lo, exec_lo, s5
    dd 0xbe852006    ; 08c58: s_and_saveexec_b32 s5, s6
    dd 0xbfa50017    ; 08c5c: s_cbranch_execz 23
    dd 0xcf454082, 0x00050133, 0x05000506    ; 08c60: v_dual_lshlrev_b32 v6, 2, v5 :: v_dual_sub_nc_u32 v5, v51, v5
    dd 0xbe860080    ; 08c6c: s_mov_b32 s6, 0
    dd 0xbfc60000    ; 08c70: s_wait_dscnt 0x0
    dd 0xbf870001    ; 08c74: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd6350006, 0x04191903    ; 08c78: v_mad_u32 v6, v3, 12, v6
    dd 0xbf870002    ; 08c80: s_delay_alu instid0(VALU_DEP_2)
    dd 0x4a0a0ac1    ; 08c84: v_add_nc_u32_e32 v5, -1, v5
    dd 0xbf881f9f    ; 08c88: s_wait_alu depctr_va_vdst(1)
    dd 0xd8d86200, 0x07000006    ; 08c8c: ds_load_b32 v7, v6 offset:25088
    dd 0xbf88ff83    ; 08c94: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a0c0c84    ; 08c98: v_add_nc_u32_e32 v6, 4, v6
    dd 0x7c940a80    ; 08c9c: v_cmp_eq_u32_e32 vcc_lo, 0, v5
    dd 0x8c06066a    ; 08ca0: s_or_b32 s6, vcc_lo, s6
    dd 0xbfc60000    ; 08ca4: s_wait_dscnt 0x0
    dd 0xd71e0004, 0x02020907    ; 08ca8: v_bcnt_u32_b32 v4, v7, v4
    dd 0x917e067e    ; 08cb0: s_and_not1_b32 exec_lo, exec_lo, s6
    dd 0xbfa6fff2    ; 08cb4: s_cbranch_execnz 65522
    dd 0x8c7e067e    ; 08cb8: s_or_b32 exec_lo, exec_lo, s6
    dd 0xbf870009    ; 08cbc: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8c7e057e    ; 08cc0: s_or_b32 exec_lo, exec_lo, s5
    dd 0xbf8700c9    ; 08cc4: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_3) | instid1(VALU_DEP_1)
    dd 0x8c7e037e    ; 08cc8: s_or_b32 exec_lo, exec_lo, s3
    dd 0x300a6682    ; 08ccc: v_lshlrev_b32_e32 v5, 2, v51
    dd 0x8b6a467e    ; 08cd0: s_and_b32 vcc_lo, exec_lo, s70
    dd 0xbfc60000    ; 08cd4: s_wait_dscnt 0x0
    dd 0xd6350003, 0x04151903    ; 08cd8: v_mad_u32 v3, v3, 12, v5
    dd 0xbf880f9f    ; 08ce0: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d86200, 0x03000003    ; 08ce4: ds_load_b32 v3, v3 offset:25088
    dd 0xbfc60000    ; 08cec: s_wait_dscnt 0x0
    dd 0xd6100001, 0x04050103    ; 08cf0: v_bfe_u32 v1, v3, 0, v1
    dd 0xbf870001    ; 08cf8: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd71e0001, 0x02020901    ; 08cfc: v_bcnt_u32_b32 v1, v1, v4
    dd 0xbfa30007    ; 08d04: s_cbranch_vccz 7
    dd 0xbf88ff87    ; 08d08: s_wait_alu depctr_vm_vsrc(1)
    dd 0x4a0404ff, 0x00011f00    ; 08d0c: v_add_nc_u32_e32 v2, 0x11f00, v2
    dd 0xbf880f9f    ; 08d14: s_wait_alu depctr_va_vdst(0)
    dd 0xd8340000, 0x00000102    ; 08d18: ds_store_b32 v2, v1
    dd 0xbfa00011    ; 08d20: s_branch 17
    dd 0xbe850080    ; 08d24: s_mov_b32 s5, 0
    dd 0x96063d21    ; 08d28: s_mul_i32 s6, s33, s61
    dd 0x84888204    ; 08d2c: s_lshl_b64 s[8:9], s[4:5], 2
    dd 0xbe8a003e    ; 08d30: s_mov_b32 s10, s62
    dd 0xa9880832    ; 08d34: s_add_nc_u64 s[8:9], s[50:51], s[8:9]
    dd 0xbe870005    ; 08d38: s_mov_b32 s7, s5
    dd 0xbe8b0005    ; 08d3c: s_mov_b32 s11, s5
    dd 0x84868206    ; 08d40: s_lshl_b64 s[6:7], s[6:7], 2
    dd 0xaa8a0a22    ; 08d44: s_mul_u64 s[10:11], s[34:35], s[10:11]
    dd 0xa9860608    ; 08d48: s_add_nc_u64 s[6:7], s[8:9], s[6:7]
    dd 0x8488820a    ; 08d4c: s_lshl_b64 s[8:9], s[10:11], 2
    dd 0xbf870009    ; 08d50: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xa9860806    ; 08d54: s_add_nc_u64 s[6:7], s[6:7], s[8:9]
    dd 0xbf880f9f    ; 08d58: s_wait_alu depctr_va_vdst(0)
    dd 0xee068006, 0x00890000, 0x00000000    ; 08d5c: global_store_b32 v0, v1, s[6:7] scale_offset scope:SCOPE_DEV
    dd 0xbfc50000    ; 08d68: s_wait_xcnt 0x0
    dd 0x8c7e027e    ; 08d6c: s_or_b32 exec_lo, exec_lo, s2
    dd 0x81028f1a    ; 08d70: s_add_co_i32 s2, s26, 15
    dd 0xbfc10000    ; 08d74: s_wait_storecnt 0x0
    dd 0xbe804ec1    ; 08d78: s_barrier_signal -1
    dd 0x86039f02    ; 08d7c: s_ashr_i32 s3, s2, 31
    dd 0xbf870499    ; 08d80: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x85039c03    ; 08d84: s_lshr_b32 s3, s3, 28
    dd 0x81020302    ; 08d88: s_add_co_i32 s2, s2, s3
    dd 0xbf870009    ; 08d8c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x86028402    ; 08d90: s_ashr_i32 s2, s2, 4
    dd 0x8b037e46    ; 08d94: s_and_b32 s3, s70, exec_lo
    dd 0xbf94ffff    ; 08d98: s_barrier_wait 0xffff
    dd 0xbfa10787    ; 08d9c: s_cbranch_scc0 1927
    dd 0xbf02901a    ; 08da0: s_cmp_gt_i32 s26, 16
    dd 0x980380c1    ; 08da4: s_cselect_b32 s3, -1, 0
    dd 0xbf870499    ; 08da8: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8b050300    ; 08dac: s_and_b32 s5, s0, s3
    dd 0xbe832005    ; 08db0: s_and_saveexec_b32 s3, s5
    dd 0xbfa5001f    ; 08db4: s_cbranch_execz 31
    dd 0xbf88ff83    ; 08db8: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e020280    ; 08dbc: v_mov_b32_e32 v1, 0
    dd 0x8705c102    ; 08dc0: s_lshl1_add_u32 s5, s2, -1
    dd 0x8106c102    ; 08dc4: s_add_co_i32 s6, s2, -1
    dd 0x7e040205    ; 08dc8: v_mov_b32_e32 v2, s5
    dd 0xbf880f9f    ; 08dcc: s_wait_alu depctr_va_vdst(0)
    dd 0xee0fc034, 0x01180002, 0x00000001    ; 08dd0: global_atomic_inc_u32 v2, v1, v2, s[52:53] th:TH_ATOMIC_RETURN scope:SCOPE_DEV
    dd 0xbfc00000    ; 08ddc: s_wait_loadcnt 0x0
    dd 0x7c9a0406    ; 08de0: v_cmp_ne_u32_e32 vcc_lo, s6, v2
    dd 0xbfc50000    ; 08de4: s_wait_xcnt 0x0
    dd 0x8b7e6a7e    ; 08de8: s_and_b32 exec_lo, exec_lo, vcc_lo
    dd 0xbfa50011    ; 08dec: s_cbranch_execz 17
    dd 0xbf88ff83    ; 08df0: s_wait_alu depctr_vm_vsrc(0)
    dd 0xee050034, 0x00080001, 0x00000001    ; 08df4: global_load_b32 v1, v1, s[52:53] scope:SCOPE_DEV
    dd 0xbfc00000    ; 08e00: s_wait_loadcnt 0x0
    dd 0x7c960202    ; 08e04: v_cmp_le_u32_e32 vcc_lo, s2, v1
    dd 0xbfa4000a    ; 08e08: s_cbranch_vccnz 10
    dd 0xbf88ff83    ; 08e0c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e020280    ; 08e10: v_mov_b32_e32 v1, 0
    dd 0xbf830000    ; 08e14: s_sleep 0
    dd 0xbf880f9f    ; 08e18: s_wait_alu depctr_va_vdst(0)
    dd 0xee050034, 0x00080002, 0x00000001    ; 08e1c: global_load_b32 v2, v1, s[52:53] scope:SCOPE_DEV
    dd 0xbfc00000    ; 08e28: s_wait_loadcnt 0x0
    dd 0x7c980402    ; 08e2c: v_cmp_gt_u32_e32 vcc_lo, s2, v2
    dd 0xbfa4fff8    ; 08e30: s_cbranch_vccnz 65528
    dd 0x8c7e037e    ; 08e34: s_or_b32 exec_lo, exec_lo, s3
    dd 0xbfc60000    ; 08e38: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 08e3c: s_barrier_signal -1
    dd 0xbf94ffff    ; 08e40: s_barrier_wait 0xffff
    dd 0xbfc10000    ; 08e44: s_wait_storecnt 0x0
    dd 0xee0ac07c, 0x00040000, 0x00000000    ; 08e48: global_inv scope:SCOPE_SE
    dd 0xbfc00000    ; 08e54: s_wait_loadcnt 0x0
    dd 0xbf02901a    ; 08e58: s_cmp_gt_i32 s26, 16
    dd 0x980380c1    ; 08e5c: s_cselect_b32 s3, -1, 0
    dd 0xbf870499    ; 08e60: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8b030346    ; 08e64: s_and_b32 s3, s70, s3
    dd 0x8b050300    ; 08e68: s_and_b32 s5, s0, s3
    dd 0xbf870009    ; 08e6c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe832005    ; 08e70: s_and_saveexec_b32 s3, s5
    dd 0xbfa50009    ; 08e74: s_cbranch_execz 9
    dd 0xbf88ff83    ; 08e78: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e020280    ; 08e7c: v_mov_b32_e32 v1, 0
    dd 0x8702c102    ; 08e80: s_lshl1_add_u32 s2, s2, -1
    dd 0xbf870009    ; 08e84: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x7e040202    ; 08e88: v_mov_b32_e32 v2, s2
    dd 0xbf880f9f    ; 08e8c: s_wait_alu depctr_va_vdst(0)
    dd 0xee0fc034, 0x01080000, 0x00000001    ; 08e90: global_atomic_inc_u32 v1, v2, s[52:53] scope:SCOPE_DEV
    dd 0xbfc50000    ; 08e9c: s_wait_xcnt 0x0
    dd 0x8c7e037e    ; 08ea0: s_or_b32 exec_lo, exec_lo, s3
    dd 0x850c843d    ; 08ea4: s_lshr_b32 s12, s61, 4
    dd 0x81028721    ; 08ea8: s_add_co_i32 s2, s33, 7
    dd 0xbe850080    ; 08eac: s_mov_b32 s5, 0
    dd 0x960d210c    ; 08eb0: s_mul_i32 s13, s12, s33
    dd 0x8b0eff02, 0x000001f8    ; 08eb4: s_and_b32 s14, s2, 0x1f8
    dd 0x84888204    ; 08ebc: s_lshl_b64 s[8:9], s[4:5], 2
    dd 0x960e0c0e    ; 08ec0: s_mul_i32 s14, s14, s12
    dd 0xa98a0832    ; 08ec4: s_add_nc_u64 s[10:11], s[50:51], s[8:9]
    dd 0xbf08ff0e, 0x00000100    ; 08ec8: s_cmp_gt_u32 s14, 0x100
    dd 0xbfa10222    ; 08ed0: s_cbranch_scc0 546
    dd 0xbf08ff0e, 0x00000200    ; 08ed4: s_cmp_gt_u32 s14, 0x200
    dd 0xbfa10221    ; 08edc: s_cbranch_scc0 545
    dd 0xbe8200c1    ; 08ee0: s_mov_b32 s2, -1
    dd 0xbf08ff0e, 0x00000300    ; 08ee4: s_cmp_gt_u32 s14, 0x300
    dd 0xbfa1009d    ; 08eec: s_cbranch_scc0 157
    dd 0xbe8f007e    ; 08ef0: s_mov_b32 s15, exec_lo
    dd 0x7d98000e    ; 08ef4: v_cmpx_gt_u32_e32 s14, v0
    dd 0xbfa50098    ; 08ef8: s_cbranch_execz 152
    dd 0xbe82650c    ; 08efc: s_cvt_f32_u32 s2, s12
    dd 0x81900c80    ; 08f00: s_sub_co_i32 s16, 0, s12
    dd 0x8403850c    ; 08f04: s_lshl_b32 s3, s12, 5
    dd 0xbf8702d9    ; 08f08: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_4) | instid1(TRANS32_DEP_1)
    dd 0xd6840002, 0x02010002    ; 08f0c: v_s_rcp_f32 s2, s2
    dd 0x819103ff, 0x00000300    ; 08f14: s_sub_co_i32 s17, 0x300, s3
    dd 0xbf88ff83    ; 08f1c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf451082, 0x00000085, 0x06000001    ; 08f20: v_dual_lshlrev_b32 v1, 2, v0 :: v_dual_lshlrev_b32 v6, 5, v0
    dd 0xcf208080, 0x00000100, 0x07000003    ; 08f2c: v_dual_mov_b32 v3, 0 :: v_dual_mov_b32 v7, v0
    dd 0xa202ff02, 0x4f7ffffe    ; 08f38: s_mul_f32 s2, s2, 0x4f7ffffe
    dd 0xbf87059b    ; 08f40: s_delay_alu instid0(SALU_CYCLE_3) | instskip(NEXT) | instid1(SALU_CYCLE_3)
    dd 0xbe826702    ; 08f44: s_cvt_u32_f32 s2, s2
    dd 0x96030210    ; 08f48: s_mul_i32 s3, s16, s2
    dd 0xbf870499    ; 08f4c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x96830302    ; 08f50: s_mul_hi_u32 s3, s2, s3
    dd 0x81040302    ; 08f54: s_add_co_i32 s4, s2, s3
    dd 0xbf870009    ; 08f58: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xd6fa0004, 0x02000900    ; 08f5c: v_mad_nc_u64_u32 v[4:5], v0, s4, 0
    dd 0x84868804    ; 08f64: s_lshl_b64 s[6:7], s[4:5], 8
    dd 0xbf88ff83    ; 08f68: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf8701c1    ; 08f6c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_3)
    dd 0xd635000c, 0x041e0a10    ; 08f70: v_mad_u32 v12, s16, v5, v7
    dd 0x7e046f05    ; 08f78: v_not_b32_e32 v2, v5
    dd 0x7c980e0d    ; 08f7c: v_cmp_gt_u32_e32 vcc_lo, s13, v7
    dd 0x4a140a81    ; 08f80: v_add_nc_u32_e32 v10, 1, v5
    dd 0xd635000d, 0x041e040c    ; 08f84: v_mad_u32 v13, s12, v2, v7
    dd 0xca600280, 0x02060eff, 0x00000100    ; 08f8c: v_dual_cndmask_b32 v2, 0, v1 :: v_dual_add_nc_u32 v7, 0x100, v7
    dd 0x4a0202ff, 0x00000400    ; 08f98: v_add_nc_u32_e32 v1, 0x400, v1
    dd 0xd44b0002, 0x0202180c    ; 08fa0: v_cmp_le_u32_e64 s2, s12, v12
    dd 0xbf870213    ; 08fa8: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd6520008, 0x00290502    ; 08fac: v_lshl_add_u64 v[8:9], v[2:3], 2, s[10:11]
    dd 0xd44b0003, 0x02020e0e    ; 08fb4: v_cmp_le_u32_e64 s3, s14, v7
    dd 0xbf870003    ; 08fbc: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd5010002, 0x000a1505    ; 08fc0: v_cndmask_b32_e64 v2, v5, v10, s2
    dd 0x50080806    ; 08fc8: v_add_nc_u64_e32 v[4:5], s[6:7], v[4:5]
    dd 0xbf880f9f    ; 08fcc: s_wait_alu depctr_va_vdst(0)
    dd 0xee05c07c, 0x00000008, 0x00000008    ; 08fd0: global_load_b128 v[8:11], v[8:9], off
    dd 0xd501000c, 0x000a1b0c    ; 08fdc: v_cndmask_b32_e64 v12, v12, v13, s2
    dd 0x8c050503    ; 08fe4: s_or_b32 s5, s3, s5
    dd 0x4a1a0481    ; 08fe8: v_add_nc_u32_e32 v13, 1, v2
    dd 0xbf870092    ; 08fec: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd44b0002, 0x0202180c    ; 08ff0: v_cmp_le_u32_e64 s2, s12, v12
    dd 0xd5010002, 0x000a1b02    ; 08ff8: v_cndmask_b32_e64 v2, v2, v13, s2
    dd 0xbf870001    ; 09000: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd6350002, 0x041a0411    ; 09004: v_mad_u32 v2, s17, v2, v6
    dd 0xbe8200ff, 0x00002000    ; 0900c: s_mov_b32 s2, 0x2000
    dd 0xbfc00000    ; 09014: s_wait_loadcnt 0x0
    dd 0xbfc50000    ; 09018: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 0901c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf409002, 0x00060080, 0x086a0806    ; 09020: v_dual_add_nc_u32 v6, s2, v6 :: v_dual_cndmask_b32 v8, 0, v8, vcc_lo
    dd 0xca521280, 0x090a1480    ; 0902c: v_dual_cndmask_b32 v9, 0, v9 :: v_dual_cndmask_b32 v10, 0, v10
    dd 0xbf870002    ; 09034: s_delay_alu instid0(VALU_DEP_2)
    dd 0xca6a1680, 0x0b0c1088    ; 09038: v_dual_cndmask_b32 v11, 0, v11 :: v_dual_lshrrev_b32 v12, 8, v8
    dd 0xcf455088, 0x00080090, 0x0f00080d    ; 09040: v_dual_lshlrev_b32 v13, 8, v8 :: v_dual_lshrrev_b32 v15, 16, v8
    dd 0xbe8200ff, 0x000000ff    ; 0904c: s_mov_b32 s2, 0xff
    dd 0xbf870483    ; 09054: s_delay_alu instid0(VALU_DEP_3) | instid1(SALU_CYCLE_1)
    dd 0xcf552088, 0x00090002, 0x0840080e    ; 09058: v_dual_lshrrev_b32 v14, 8, v9 :: v_dual_bitop2_b32 v8, s2, v8 bitop3:0x40
    dd 0xcf455088, 0x00090090, 0x11000910    ; 09064: v_dual_lshlrev_b32 v16, 8, v9 :: v_dual_lshrrev_b32 v17, 16, v9
    dd 0xbe8200ff, 0x000000ff    ; 09070: s_mov_b32 s2, 0xff
    dd 0xbf8704b9    ; 09078: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf552088, 0x000a0002, 0x09400912    ; 0907c: v_dual_lshrrev_b32 v18, 8, v10 :: v_dual_bitop2_b32 v9, s2, v9 bitop3:0x40
    dd 0xcf455088, 0x000a0090, 0x14000a13    ; 09088: v_dual_lshlrev_b32 v19, 8, v10 :: v_dual_lshrrev_b32 v20, 16, v10
    dd 0xbe8200ff, 0x000000ff    ; 09094: s_mov_b32 s2, 0xff
    dd 0xcf552088, 0x000b0002, 0x15400a16    ; 0909c: v_dual_lshrrev_b32 v22, 8, v11 :: v_dual_bitop2_b32 v21, s2, v10 bitop3:0x40
    dd 0xcf455088, 0x000b0090, 0x18000b17    ; 090a8: v_dual_lshlrev_b32 v23, 8, v11 :: v_dual_lshrrev_b32 v24, 16, v11
    dd 0x361616ff, 0x000000ff    ; 090b4: v_and_b32_e32 v11, 0xff, v11
    dd 0x363218ff, 0x00ff0000    ; 090bc: v_and_b32_e32 v25, 0xff0000, v12
    dd 0xd6570008, 0x0421ff0d, 0x00ff0000    ; 090c4: v_and_or_b32 v8, v13, 0xff0000, v8
    dd 0x361a1cff, 0x00ff0000    ; 090d0: v_and_b32_e32 v13, 0xff0000, v14
    dd 0xd657000a, 0x0425ff10, 0x00ff0000    ; 090d8: v_and_or_b32 v10, v16, 0xff0000, v9
    dd 0x362024ff, 0x00ff0000    ; 090e4: v_and_b32_e32 v16, 0xff0000, v18
    dd 0xd657000c, 0x0455ff13, 0x00ff0000    ; 090ec: v_and_or_b32 v12, v19, 0xff0000, v21
    dd 0x36242cff, 0x00ff0000    ; 090f8: v_and_b32_e32 v18, 0xff0000, v22
    dd 0xd657000e, 0x042dff17, 0x00ff0000    ; 09100: v_and_or_b32 v14, v23, 0xff0000, v11
    dd 0xd6570009, 0x0465ff0f, 0x000000ff    ; 0910c: v_and_or_b32 v9, v15, 0xff, v25
    dd 0xd657000b, 0x0435ff11, 0x000000ff    ; 09118: v_and_or_b32 v11, v17, 0xff, v13
    dd 0xd657000d, 0x0441ff14, 0x000000ff    ; 09124: v_and_or_b32 v13, v20, 0xff, v16
    dd 0xd657000f, 0x0449ff18, 0x000000ff    ; 09130: v_and_or_b32 v15, v24, 0xff, v18
    dd 0xbf882f9f    ; 0913c: s_wait_alu depctr_va_vdst(2)
    dd 0xdb7c7400, 0x00000802    ; 09140: ds_store_b128 v2, v[8:11] offset:29696
    dd 0xbf880f9f    ; 09148: s_wait_alu depctr_va_vdst(0)
    dd 0xdb7c7410, 0x00000c02    ; 0914c: ds_store_b128 v2, v[12:15] offset:29712
    dd 0x917e057e    ; 09154: s_and_not1_b32 exec_lo, exec_lo, s5
    dd 0xbfa6ff83    ; 09158: s_cbranch_execnz 65411
    dd 0x8c7e0f7e    ; 0915c: s_or_b32 exec_lo, exec_lo, s15
    dd 0xbe820080    ; 09160: s_mov_b32 s2, 0
    dd 0xbe860080    ; 09164: s_mov_b32 s6, 0
    dd 0x8b027e02    ; 09168: s_and_b32 s2, s2, exec_lo
    dd 0xbfa1017f    ; 0916c: s_cbranch_scc0 383
    dd 0xbf88ff83    ; 09170: s_wait_alu depctr_vm_vsrc(0)
    dd 0x380200ff, 0x00000100    ; 09174: v_or_b32_e32 v1, 0x100, v0
    dd 0x380e00ff, 0x00000200    ; 0917c: v_or_b32_e32 v7, 0x200, v0
    dd 0xd44c0002, 0x0202000d    ; 09184: v_cmp_gt_u32_e64 s2, s13, v0
    dd 0x30040082    ; 0918c: v_lshlrev_b32_e32 v2, 2, v0
    dd 0xbe850080    ; 09190: s_mov_b32 s5, 0
    dd 0xd44c0003, 0x0202020e    ; 09194: v_cmp_gt_u32_e64 s3, s14, v1
    dd 0x7c980e0d    ; 0919c: v_cmp_gt_u32_e32 vcc_lo, s13, v7
    dd 0xbf8700b3    ; 091a0: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(VALU_DEP_1)
    dd 0xcf449082, 0x00070080, 0x02020203    ; 091a4: v_dual_lshlrev_b32 v3, 2, v7 :: v_dual_cndmask_b32 v2, 0, v2, s2
    dd 0xbe84650c    ; 091b0: s_cvt_f32_u32 s4, s12
    dd 0x81870c80    ; 091b4: s_sub_co_i32 s7, 0, s12
    dd 0x02060680    ; 091b8: v_cndmask_b32_e32 v3, 0, v3, vcc_lo
    dd 0xbf870099    ; 091bc: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6840004, 0x02010004    ; 091c0: v_s_rcp_f32 s4, s4
    dd 0xcf451082, 0x00020082, 0x03000302    ; 091c8: v_dual_lshlrev_b32 v2, 2, v2 :: v_dual_lshlrev_b32 v3, 2, v3
    dd 0xbf880f9f    ; 091d4: s_wait_alu depctr_va_vdst(0)
    dd 0xee05c00a, 0x00000008, 0x00000002    ; 091d8: global_load_b128 v[8:11], v2, s[10:11]
    dd 0xa204ff04, 0x4f7ffffe    ; 091e4: s_mul_f32 s4, s4, 0x4f7ffffe
    dd 0xbf88ff83    ; 091ec: s_wait_alu depctr_vm_vsrc(0)
    dd 0xee05c00a, 0x00000002, 0x00000003    ; 091f0: global_load_b128 v[2:5], v3, s[10:11]
    dd 0xbe846704    ; 091fc: s_cvt_u32_f32 s4, s4
    dd 0xbf87049b    ; 09200: s_delay_alu instid0(SALU_CYCLE_3) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x96070407    ; 09204: s_mul_i32 s7, s7, s4
    dd 0x96870704    ; 09208: s_mul_hi_u32 s7, s4, s7
    dd 0xbf870499    ; 0920c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x81070704    ; 09210: s_add_co_i32 s7, s4, s7
    dd 0xd72d0006, 0x02000f00    ; 09214: v_mul_hi_u32 v6, v0, s7
    dd 0xbf870091    ; 0921c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd72c000c, 0x02001906    ; 09220: v_mul_lo_u32 v12, v6, s12
    dd 0xcf414081, 0x00060100, 0x0c000c0d    ; 09228: v_dual_add_nc_u32 v13, 1, v6 :: v_dual_sub_nc_u32 v12, v0, v12
    dd 0xbf8700a1    ; 09234: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd44b0004, 0x0202180c    ; 09238: v_cmp_le_u32_e64 s4, s12, v12
    dd 0x4e1c180c    ; 09240: v_subrev_nc_u32_e32 v14, s12, v12
    dd 0xcf249106, 0x040d010c, 0x0c040e06    ; 09244: v_dual_cndmask_b32 v6, v6, v13, s4 :: v_dual_cndmask_b32 v12, v12, v14, s4
    dd 0xbf870111    ; 09250: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x4a1a0c81    ; 09254: v_add_nc_u32_e32 v13, 1, v6
    dd 0xd44b0004, 0x0202180c    ; 09258: v_cmp_le_u32_e64 s4, s12, v12
    dd 0xbf870091    ; 09260: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010006, 0x00121b06    ; 09264: v_cndmask_b32_e64 v6, v6, v13, s4
    dd 0xd72c000c, 0x02001906    ; 0926c: v_mul_lo_u32 v12, v6, s12
    dd 0xbf870091    ; 09274: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4c181900    ; 09278: v_sub_nc_u32_e32 v12, v0, v12
    dd 0x30181885    ; 0927c: v_lshlrev_b32_e32 v12, 5, v12
    dd 0xbf870141    ; 09280: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_2)
    dd 0xd60b0006, 0x0431ff06, 0x00000300    ; 09284: v_mad_u32_u24 v6, v6, 0x300, v12
    dd 0xbfc00001    ; 09290: s_wait_loadcnt 0x1
    dd 0xcf249080, 0x02080080, 0x09020908    ; 09294: v_dual_cndmask_b32 v8, 0, v8, s2 :: v_dual_cndmask_b32 v9, 0, v9, s2
    dd 0xcf249080, 0x020a0080, 0x0b020b0a    ; 092a0: v_dual_cndmask_b32 v10, 0, v10, s2 :: v_dual_cndmask_b32 v11, 0, v11, s2
    dd 0xcf551088, 0x00080088, 0x0d00080c    ; 092ac: v_dual_lshrrev_b32 v12, 8, v8 :: v_dual_lshlrev_b32 v13, 8, v8
    dd 0xbe8200ff, 0x000000ff    ; 092b8: s_mov_b32 s2, 0xff
    dd 0xbf8704b9    ; 092c0: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf552090, 0x00080002, 0x0840080f    ; 092c4: v_dual_lshrrev_b32 v15, 16, v8 :: v_dual_bitop2_b32 v8, s2, v8 bitop3:0x40
    dd 0xcf551088, 0x00090088, 0x1000090e    ; 092d0: v_dual_lshrrev_b32 v14, 8, v9 :: v_dual_lshlrev_b32 v16, 8, v9
    dd 0xbe8200ff, 0x000000ff    ; 092dc: s_mov_b32 s2, 0xff
    dd 0xcf552090, 0x00090002, 0x09400911    ; 092e4: v_dual_lshrrev_b32 v17, 16, v9 :: v_dual_bitop2_b32 v9, s2, v9 bitop3:0x40
    dd 0xcf551088, 0x000a0088, 0x13000a12    ; 092f0: v_dual_lshrrev_b32 v18, 8, v10 :: v_dual_lshlrev_b32 v19, 8, v10
    dd 0xbe8200ff, 0x000000ff    ; 092fc: s_mov_b32 s2, 0xff
    dd 0xbf8704b9    ; 09304: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf552090, 0x000a0002, 0x15400a14    ; 09308: v_dual_lshrrev_b32 v20, 16, v10 :: v_dual_bitop2_b32 v21, s2, v10 bitop3:0x40
    dd 0xcf551088, 0x000b0088, 0x17000b16    ; 09314: v_dual_lshrrev_b32 v22, 8, v11 :: v_dual_lshlrev_b32 v23, 8, v11
    dd 0xbe8200ff, 0x000000ff    ; 09320: s_mov_b32 s2, 0xff
    dd 0xcf552090, 0x000b0002, 0x0b400b18    ; 09328: v_dual_lshrrev_b32 v24, 16, v11 :: v_dual_bitop2_b32 v11, s2, v11 bitop3:0x40
    dd 0x363218ff, 0x00ff0000    ; 09334: v_and_b32_e32 v25, 0xff0000, v12
    dd 0xd6570008, 0x0421ff0d, 0x00ff0000    ; 0933c: v_and_or_b32 v8, v13, 0xff0000, v8
    dd 0x361a1cff, 0x00ff0000    ; 09348: v_and_b32_e32 v13, 0xff0000, v14
    dd 0xd657000a, 0x0425ff10, 0x00ff0000    ; 09350: v_and_or_b32 v10, v16, 0xff0000, v9
    dd 0x362024ff, 0x00ff0000    ; 0935c: v_and_b32_e32 v16, 0xff0000, v18
    dd 0xd657000c, 0x0455ff13, 0x00ff0000    ; 09364: v_and_or_b32 v12, v19, 0xff0000, v21
    dd 0x36242cff, 0x00ff0000    ; 09370: v_and_b32_e32 v18, 0xff0000, v22
    dd 0xd657000e, 0x042dff17, 0x00ff0000    ; 09378: v_and_or_b32 v14, v23, 0xff0000, v11
    dd 0xd6570009, 0x0465ff0f, 0x000000ff    ; 09384: v_and_or_b32 v9, v15, 0xff, v25
    dd 0xd657000b, 0x0435ff11, 0x000000ff    ; 09390: v_and_or_b32 v11, v17, 0xff, v13
    dd 0xd657000d, 0x0441ff14, 0x000000ff    ; 0939c: v_and_or_b32 v13, v20, 0xff, v16
    dd 0xd657000f, 0x0449ff18, 0x000000ff    ; 093a8: v_and_or_b32 v15, v24, 0xff, v18
    dd 0xbf882f9f    ; 093b4: s_wait_alu depctr_va_vdst(2)
    dd 0xdb7c7400, 0x00000806    ; 093b8: ds_store_b128 v6, v[8:11] offset:29696
    dd 0xbf880f9f    ; 093c0: s_wait_alu depctr_va_vdst(0)
    dd 0xdb7c7410, 0x00000c06    ; 093c4: ds_store_b128 v6, v[12:15] offset:29712
    dd 0xbfc50000    ; 093cc: s_wait_xcnt 0x0
    dd 0xbe842003    ; 093d0: s_and_saveexec_b32 s4, s3
    dd 0xbfa5007c    ; 093d4: s_cbranch_execz 124
    dd 0xbf88ff83    ; 093d8: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd72d0006, 0x02000f01    ; 093dc: v_mul_hi_u32 v6, v1, s7
    dd 0xd44c0002, 0x0202020d    ; 093e4: v_cmp_gt_u32_e64 s2, s13, v1
    dd 0x30100282    ; 093ec: v_lshlrev_b32_e32 v8, 2, v1
    dd 0xbf870211    ; 093f0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd5010008, 0x000a1080    ; 093f4: v_cndmask_b32_e64 v8, 0, v8, s2
    dd 0xd72c0009, 0x02001906    ; 093fc: v_mul_lo_u32 v9, v6, s12
    dd 0xbf870112    ; 09404: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcf411081, 0x00060082, 0x0800080c    ; 09408: v_dual_add_nc_u32 v12, 1, v6 :: v_dual_lshlrev_b32 v8, 2, v8
    dd 0x4c1a1301    ; 09414: v_sub_nc_u32_e32 v13, v1, v9
    dd 0xbf880f9f    ; 09418: s_wait_alu depctr_va_vdst(0)
    dd 0xee05c00a, 0x00000008, 0x00000008    ; 0941c: global_load_b128 v[8:11], v8, s[10:11]
    dd 0xd44b0003, 0x02021a0c    ; 09428: v_cmp_le_u32_e64 s3, s12, v13
    dd 0x4e1c1a0c    ; 09430: v_subrev_nc_u32_e32 v14, s12, v13
    dd 0xbf870091    ; 09434: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf249106, 0x030c010d, 0x0c030e06    ; 09438: v_dual_cndmask_b32 v6, v6, v12, s3 :: v_dual_cndmask_b32 v12, v13, v14, s3
    dd 0x4a1a0c81    ; 09444: v_add_nc_u32_e32 v13, 1, v6
    dd 0xbf870092    ; 09448: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd44b0003, 0x0202180c    ; 0944c: v_cmp_le_u32_e64 s3, s12, v12
    dd 0xd5010006, 0x000e1b06    ; 09454: v_cndmask_b32_e64 v6, v6, v13, s3
    dd 0xbf870091    ; 0945c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd72c000c, 0x02001906    ; 09460: v_mul_lo_u32 v12, v6, s12
    dd 0x4c021901    ; 09468: v_sub_nc_u32_e32 v1, v1, v12
    dd 0xbf870091    ; 0946c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x30020285    ; 09470: v_lshlrev_b32_e32 v1, 5, v1
    dd 0xd60b0001, 0x0405ff06, 0x00000300    ; 09474: v_mad_u32_u24 v1, v6, 0x300, v1
    dd 0xbfc00000    ; 09480: s_wait_loadcnt 0x0
    dd 0xbfc50000    ; 09484: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 09488: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf249080, 0x02080080, 0x08020906    ; 0948c: v_dual_cndmask_b32 v6, 0, v8, s2 :: v_dual_cndmask_b32 v8, 0, v9, s2
    dd 0xcf249080, 0x020a0080, 0x0a020b09    ; 09498: v_dual_cndmask_b32 v9, 0, v10, s2 :: v_dual_cndmask_b32 v10, 0, v11, s2
    dd 0xbf8704a2    ; 094a4: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf551088, 0x00060088, 0x0c00060b    ; 094a8: v_dual_lshrrev_b32 v11, 8, v6 :: v_dual_lshlrev_b32 v12, 8, v6
    dd 0xbe8200ff, 0x000000ff    ; 094b4: s_mov_b32 s2, 0xff
    dd 0xcf552090, 0x00060002, 0x0640060d    ; 094bc: v_dual_lshrrev_b32 v13, 16, v6 :: v_dual_bitop2_b32 v6, s2, v6 bitop3:0x40
    dd 0xcf551088, 0x00080088, 0x0f00080e    ; 094c8: v_dual_lshrrev_b32 v14, 8, v8 :: v_dual_lshlrev_b32 v15, 8, v8
    dd 0xbe8200ff, 0x000000ff    ; 094d4: s_mov_b32 s2, 0xff
    dd 0xbf8704b9    ; 094dc: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf552090, 0x00080002, 0x11400810    ; 094e0: v_dual_lshrrev_b32 v16, 16, v8 :: v_dual_bitop2_b32 v17, s2, v8 bitop3:0x40
    dd 0xcf551088, 0x00090088, 0x13000912    ; 094ec: v_dual_lshrrev_b32 v18, 8, v9 :: v_dual_lshlrev_b32 v19, 8, v9
    dd 0xbe8200ff, 0x000000ff    ; 094f8: s_mov_b32 s2, 0xff
    dd 0xcf552090, 0x00090002, 0x09400914    ; 09500: v_dual_lshrrev_b32 v20, 16, v9 :: v_dual_bitop2_b32 v9, s2, v9 bitop3:0x40
    dd 0xcf551088, 0x000a0088, 0x16000a15    ; 0950c: v_dual_lshrrev_b32 v21, 8, v10 :: v_dual_lshlrev_b32 v22, 8, v10
    dd 0xbe8200ff, 0x000000ff    ; 09518: s_mov_b32 s2, 0xff
    dd 0xbf870009    ; 09520: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf552090, 0x000a0002, 0x18400a17    ; 09524: v_dual_lshrrev_b32 v23, 16, v10 :: v_dual_bitop2_b32 v24, s2, v10 bitop3:0x40
    dd 0x361616ff, 0x00ff0000    ; 09530: v_and_b32_e32 v11, 0xff0000, v11
    dd 0xd6570008, 0x0419ff0c, 0x00ff0000    ; 09538: v_and_or_b32 v8, v12, 0xff0000, v6
    dd 0x360c1cff, 0x00ff0000    ; 09544: v_and_b32_e32 v6, 0xff0000, v14
    dd 0xd657000a, 0x0445ff0f, 0x00ff0000    ; 0954c: v_and_or_b32 v10, v15, 0xff0000, v17
    dd 0x361e24ff, 0x00ff0000    ; 09558: v_and_b32_e32 v15, 0xff0000, v18
    dd 0xd657000c, 0x0425ff13, 0x00ff0000    ; 09560: v_and_or_b32 v12, v19, 0xff0000, v9
    dd 0x36222aff, 0x00ff0000    ; 0956c: v_and_b32_e32 v17, 0xff0000, v21
    dd 0xd657000e, 0x0461ff16, 0x00ff0000    ; 09574: v_and_or_b32 v14, v22, 0xff0000, v24
    dd 0xd6570009, 0x042dff0d, 0x000000ff    ; 09580: v_and_or_b32 v9, v13, 0xff, v11
    dd 0xd657000b, 0x0419ff10, 0x000000ff    ; 0958c: v_and_or_b32 v11, v16, 0xff, v6
    dd 0xd657000d, 0x043dff14, 0x000000ff    ; 09598: v_and_or_b32 v13, v20, 0xff, v15
    dd 0xd657000f, 0x0445ff17, 0x000000ff    ; 095a4: v_and_or_b32 v15, v23, 0xff, v17
    dd 0xbf882f9f    ; 095b0: s_wait_alu depctr_va_vdst(2)
    dd 0xdb7c7400, 0x00000801    ; 095b4: ds_store_b128 v1, v[8:11] offset:29696
    dd 0xbf880f9f    ; 095bc: s_wait_alu depctr_va_vdst(0)
    dd 0xdb7c7410, 0x00000c01    ; 095c0: ds_store_b128 v1, v[12:15] offset:29712
    dd 0x8c7e047e    ; 095c8: s_or_b32 exec_lo, exec_lo, s4
    dd 0xd44c0002, 0x02020e0e    ; 095cc: v_cmp_gt_u32_e64 s2, s14, v7
    dd 0xbe832002    ; 095d4: s_and_saveexec_b32 s3, s2
    dd 0xbf870009    ; 095d8: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8d02037e    ; 095dc: s_xor_b32 s2, exec_lo, s3
    dd 0xbfa5005c    ; 095e0: s_cbranch_execz 92
    dd 0xbe85007e    ; 095e4: s_mov_b32 s5, exec_lo
    dd 0xbf88ff83    ; 095e8: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd72d0006, 0x02000f07    ; 095ec: v_mul_hi_u32 v6, v7, s7
    dd 0xbfc00000    ; 095f4: s_wait_loadcnt 0x0
    dd 0xca520480, 0x02020680    ; 095f8: v_dual_cndmask_b32 v2, 0, v2 :: v_dual_cndmask_b32 v3, 0, v3
    dd 0xca520880, 0x04000a80    ; 09600: v_dual_cndmask_b32 v4, 0, v4 :: v_dual_cndmask_b32 v1, 0, v5
    dd 0xbf870212    ; 09608: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xcf551088, 0x00020088, 0x08000205    ; 0960c: v_dual_lshrrev_b32 v5, 8, v2 :: v_dual_lshlrev_b32 v8, 8, v2
    dd 0xd72c0009, 0x02001906    ; 09618: v_mul_lo_u32 v9, v6, s12
    dd 0xbe8300ff, 0x000000ff    ; 09620: s_mov_b32 s3, 0xff
    dd 0xbf8704b9    ; 09628: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf552090, 0x00020003, 0x0240020a    ; 0962c: v_dual_lshrrev_b32 v10, 16, v2 :: v_dual_bitop2_b32 v2, s3, v2 bitop3:0x40
    dd 0xcf551088, 0x00030088, 0x0c00030b    ; 09638: v_dual_lshrrev_b32 v11, 8, v3 :: v_dual_lshlrev_b32 v12, 8, v3
    dd 0xbe8300ff, 0x000000ff    ; 09644: s_mov_b32 s3, 0xff
    dd 0xcf552090, 0x00030003, 0x0340030d    ; 0964c: v_dual_lshrrev_b32 v13, 16, v3 :: v_dual_bitop2_b32 v3, s3, v3 bitop3:0x40
    dd 0xcf551088, 0x00040088, 0x0f00040e    ; 09658: v_dual_lshrrev_b32 v14, 8, v4 :: v_dual_lshlrev_b32 v15, 8, v4
    dd 0xbe8300ff, 0x000000ff    ; 09664: s_mov_b32 s3, 0xff
    dd 0xbf8704a9    ; 0966c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf552090, 0x00040003, 0x11400410    ; 09670: v_dual_lshrrev_b32 v16, 16, v4 :: v_dual_bitop2_b32 v17, s3, v4 bitop3:0x40
    dd 0xbe8300ff, 0x00ff0000    ; 0967c: s_mov_b32 s3, 0xff0000
    dd 0xcf412081, 0x00060003, 0x05400512    ; 09684: v_dual_add_nc_u32 v18, 1, v6 :: v_dual_bitop2_b32 v5, s3, v5 bitop3:0x40
    dd 0xd6570002, 0x0409ff08, 0x00ff0000    ; 09690: v_and_or_b32 v2, v8, 0xff0000, v2
    dd 0x361616ff, 0x00ff0000    ; 0969c: v_and_b32_e32 v11, 0xff0000, v11
    dd 0xd6570004, 0x040dff0c, 0x00ff0000    ; 096a4: v_and_or_b32 v4, v12, 0xff0000, v3
    dd 0x36181cff, 0x00ff0000    ; 096b0: v_and_b32_e32 v12, 0xff0000, v14
    dd 0xd6570008, 0x0445ff0f, 0x00ff0000    ; 096b8: v_and_or_b32 v8, v15, 0xff0000, v17
    dd 0xd6570003, 0x0415ff0a, 0x000000ff    ; 096c4: v_and_or_b32 v3, v10, 0xff, v5
    dd 0xd6570005, 0x042dff0d, 0x000000ff    ; 096d0: v_and_or_b32 v5, v13, 0xff, v11
    dd 0x4c141307    ; 096dc: v_sub_nc_u32_e32 v10, v7, v9
    dd 0xd6570009, 0x0431ff10, 0x000000ff    ; 096e0: v_and_or_b32 v9, v16, 0xff, v12
    dd 0xbf8700b2    ; 096ec: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(VALU_DEP_1)
    dd 0x7c96140c    ; 096f0: v_cmp_le_u32_e32 vcc_lo, s12, v10
    dd 0x4e16140c    ; 096f4: v_subrev_nc_u32_e32 v11, s12, v10
    dd 0x020c2506    ; 096f8: v_cndmask_b32_e32 v6, v6, v18, vcc_lo
    dd 0xca60170a, 0x0a0a0c81    ; 096fc: v_dual_cndmask_b32 v10, v10, v11 :: v_dual_add_nc_u32 v11, 1, v6
    dd 0xbf870111    ; 09704: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x7c96140c    ; 09708: v_cmp_le_u32_e32 vcc_lo, s12, v10
    dd 0x020c1706    ; 0970c: v_cndmask_b32_e32 v6, v6, v11, vcc_lo
    dd 0xbf870091    ; 09710: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd72c000a, 0x02001906    ; 09714: v_mul_lo_u32 v10, v6, s12
    dd 0x4c0e1507    ; 0971c: v_sub_nc_u32_e32 v7, v7, v10
    dd 0xbf870091    ; 09720: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x300e0e85    ; 09724: v_lshlrev_b32_e32 v7, 5, v7
    dd 0xd60b0006, 0x041dff06, 0x00000300    ; 09728: v_mad_u32_u24 v6, v6, 0x300, v7
    dd 0xbf880f9f    ; 09734: s_wait_alu depctr_va_vdst(0)
    dd 0xdb7c7400, 0x00000206    ; 09738: ds_store_b128 v6, v[2:5] offset:29696
    dd 0xd9347410, 0x00000806    ; 09740: ds_store_b64 v6, v[8:9] offset:29712
    dd 0xbf88ff83    ; 09748: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a0c0cff, 0x00007400    ; 0974c: v_add_nc_u32_e32 v6, 0x7400, v6
    dd 0x8c7e027e    ; 09754: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbfa00005    ; 09758: s_branch 5
    dd 0xbe8200c1    ; 0975c: s_mov_b32 s2, -1
    dd 0xbfa00109    ; 09760: s_branch 265
    dd 0xbe8600c1    ; 09764: s_mov_b32 s6, -1
    dd 0xbfa00001    ; 09768: s_branch 1
    dd 0xbe850080    ; 0976c: s_mov_b32 s5, 0
    dd 0x8b6a067e    ; 09770: s_and_b32 vcc_lo, exec_lo, s6
    dd 0xbfa30103    ; 09774: s_cbranch_vccz 259
    dd 0xbfc00000    ; 09778: s_wait_loadcnt 0x0
    dd 0xbf88ff83    ; 0977c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x380400ff, 0x00000100    ; 09780: v_or_b32_e32 v2, 0x100, v0
    dd 0x7c98000d    ; 09788: v_cmp_gt_u32_e32 vcc_lo, s13, v0
    dd 0x30060082    ; 0978c: v_lshlrev_b32_e32 v3, 2, v0
    dd 0xbe86650c    ; 09790: s_cvt_f32_u32 s6, s12
    dd 0x81840c80    ; 09794: s_sub_co_i32 s4, 0, s12
    dd 0xd44c0002, 0x0202040e    ; 09798: v_cmp_gt_u32_e64 s2, s14, v2
    dd 0xbf8700a9    ; 097a0: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd6840003, 0x02010006    ; 097a4: v_s_rcp_f32 s3, s6
    dd 0x02060680    ; 097ac: v_cndmask_b32_e32 v3, 0, v3, vcc_lo
    dd 0x30060682    ; 097b0: v_lshlrev_b32_e32 v3, 2, v3
    dd 0xbf8705c5    ; 097b4: s_delay_alu instid0(TRANS32_DEP_1) | instskip(SKIP_3) | instid1(SALU_CYCLE_3)
    dd 0xa203ff03, 0x4f7ffffe    ; 097b8: s_mul_f32 s3, s3, 0x4f7ffffe
    dd 0xbf880f9f    ; 097c0: s_wait_alu depctr_va_vdst(0)
    dd 0xee05c00a, 0x00000008, 0x00000003    ; 097c4: global_load_b128 v[8:11], v3, s[10:11]
    dd 0xbe836703    ; 097d0: s_cvt_u32_f32 s3, s3
    dd 0x96070304    ; 097d4: s_mul_i32 s7, s4, s3
    dd 0xbf870499    ; 097d8: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x96870703    ; 097dc: s_mul_hi_u32 s7, s3, s7
    dd 0x81030703    ; 097e0: s_add_co_i32 s3, s3, s7
    dd 0xbfc50000    ; 097e4: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 097e8: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd72d0003, 0x02000700    ; 097ec: v_mul_hi_u32 v3, v0, s3
    dd 0xbf870091    ; 097f4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd72c0004, 0x02001903    ; 097f8: v_mul_lo_u32 v4, v3, s12
    dd 0xcf414081, 0x00030100, 0x04000405    ; 09800: v_dual_add_nc_u32 v5, 1, v3 :: v_dual_sub_nc_u32 v4, v0, v4
    dd 0xbf8700a1    ; 0980c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd44b0003, 0x0202080c    ; 09810: v_cmp_le_u32_e64 s3, s12, v4
    dd 0x4e0e080c    ; 09818: v_subrev_nc_u32_e32 v7, s12, v4
    dd 0xcf249103, 0x03050104, 0x04030703    ; 0981c: v_dual_cndmask_b32 v3, v3, v5, s3 :: v_dual_cndmask_b32 v4, v4, v7, s3
    dd 0xbf870111    ; 09828: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x4a0a0681    ; 0982c: v_add_nc_u32_e32 v5, 1, v3
    dd 0xd44b0003, 0x0202080c    ; 09830: v_cmp_le_u32_e64 s3, s12, v4
    dd 0x4e0e080c    ; 09838: v_subrev_nc_u32_e32 v7, s12, v4
    dd 0xbf870091    ; 0983c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf249103, 0x03050104, 0x04030703    ; 09840: v_dual_cndmask_b32 v3, v3, v5, s3 :: v_dual_cndmask_b32 v4, v4, v7, s3
    dd 0x30080885    ; 0984c: v_lshlrev_b32_e32 v4, 5, v4
    dd 0xbf870141    ; 09850: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_2)
    dd 0xd60b0003, 0x0411ff03, 0x00000300    ; 09854: v_mad_u32_u24 v3, v3, 0x300, v4
    dd 0xbfc00000    ; 09860: s_wait_loadcnt 0x0
    dd 0xca521080, 0x04041280    ; 09864: v_dual_cndmask_b32 v4, 0, v8 :: v_dual_cndmask_b32 v5, 0, v9
    dd 0xca521480, 0x07081680    ; 0986c: v_dual_cndmask_b32 v7, 0, v10 :: v_dual_cndmask_b32 v8, 0, v11
    dd 0xcf551088, 0x00040088, 0x0a000409    ; 09874: v_dual_lshrrev_b32 v9, 8, v4 :: v_dual_lshlrev_b32 v10, 8, v4
    dd 0xbe8300ff, 0x000000ff    ; 09880: s_mov_b32 s3, 0xff
    dd 0xbf8704b9    ; 09888: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf552090, 0x00040003, 0x0440040b    ; 0988c: v_dual_lshrrev_b32 v11, 16, v4 :: v_dual_bitop2_b32 v4, s3, v4 bitop3:0x40
    dd 0xcf551088, 0x00050088, 0x0d00050c    ; 09898: v_dual_lshrrev_b32 v12, 8, v5 :: v_dual_lshlrev_b32 v13, 8, v5
    dd 0xbe8300ff, 0x000000ff    ; 098a4: s_mov_b32 s3, 0xff
    dd 0xcf552090, 0x00050003, 0x0540050f    ; 098ac: v_dual_lshrrev_b32 v15, 16, v5 :: v_dual_bitop2_b32 v5, s3, v5 bitop3:0x40
    dd 0xcf551088, 0x00070088, 0x1000070e    ; 098b8: v_dual_lshrrev_b32 v14, 8, v7 :: v_dual_lshlrev_b32 v16, 8, v7
    dd 0xbe8300ff, 0x000000ff    ; 098c4: s_mov_b32 s3, 0xff
    dd 0xbf8704b9    ; 098cc: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf552090, 0x00070003, 0x07400711    ; 098d0: v_dual_lshrrev_b32 v17, 16, v7 :: v_dual_bitop2_b32 v7, s3, v7 bitop3:0x40
    dd 0xcf551088, 0x00080088, 0x13000812    ; 098dc: v_dual_lshrrev_b32 v18, 8, v8 :: v_dual_lshlrev_b32 v19, 8, v8
    dd 0xbe8300ff, 0x000000ff    ; 098e8: s_mov_b32 s3, 0xff
    dd 0xcf552090, 0x00080003, 0x15400814    ; 098f0: v_dual_lshrrev_b32 v20, 16, v8 :: v_dual_bitop2_b32 v21, s3, v8 bitop3:0x40
    dd 0x361212ff, 0x00ff0000    ; 098fc: v_and_b32_e32 v9, 0xff0000, v9
    dd 0xd6570008, 0x0411ff0a, 0x00ff0000    ; 09904: v_and_or_b32 v8, v10, 0xff0000, v4
    dd 0x360818ff, 0x00ff0000    ; 09910: v_and_b32_e32 v4, 0xff0000, v12
    dd 0xd657000a, 0x0415ff0d, 0x00ff0000    ; 09918: v_and_or_b32 v10, v13, 0xff0000, v5
    dd 0x360a1cff, 0x00ff0000    ; 09924: v_and_b32_e32 v5, 0xff0000, v14
    dd 0xd657000c, 0x041dff10, 0x00ff0000    ; 0992c: v_and_or_b32 v12, v16, 0xff0000, v7
    dd 0x360e24ff, 0x00ff0000    ; 09938: v_and_b32_e32 v7, 0xff0000, v18
    dd 0xd657000e, 0x0455ff13, 0x00ff0000    ; 09940: v_and_or_b32 v14, v19, 0xff0000, v21
    dd 0xd6570009, 0x0425ff0b, 0x000000ff    ; 0994c: v_and_or_b32 v9, v11, 0xff, v9
    dd 0xd657000b, 0x0411ff0f, 0x000000ff    ; 09958: v_and_or_b32 v11, v15, 0xff, v4
    dd 0xd657000d, 0x0415ff11, 0x000000ff    ; 09964: v_and_or_b32 v13, v17, 0xff, v5
    dd 0xd657000f, 0x041dff14, 0x000000ff    ; 09970: v_and_or_b32 v15, v20, 0xff, v7
    dd 0xbf882f9f    ; 0997c: s_wait_alu depctr_va_vdst(2)
    dd 0xdb7c7400, 0x00000803    ; 09980: ds_store_b128 v3, v[8:11] offset:29696
    dd 0xbf880f9f    ; 09988: s_wait_alu depctr_va_vdst(0)
    dd 0xdb7c7410, 0x00000c03    ; 0998c: ds_store_b128 v3, v[12:15] offset:29712
    dd 0xbe832002    ; 09994: s_and_saveexec_b32 s3, s2
    dd 0xbf870009    ; 09998: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8d03037e    ; 0999c: s_xor_b32 s3, exec_lo, s3
    dd 0xbfa50077    ; 099a0: s_cbranch_execz 119
    dd 0xd6840002, 0x02010006    ; 099a4: v_s_rcp_f32 s2, s6
    dd 0x7c98040d    ; 099ac: v_cmp_gt_u32_e32 vcc_lo, s13, v2
    dd 0x30020482    ; 099b0: v_lshlrev_b32_e32 v1, 2, v2
    dd 0x8c057e05    ; 099b4: s_or_b32 s5, s5, exec_lo
    dd 0xbf870291    ; 099b8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(TRANS32_DEP_1)
    dd 0x02020280    ; 099bc: v_cndmask_b32_e32 v1, 0, v1, vcc_lo
    dd 0xa202ff02, 0x4f7ffffe    ; 099c0: s_mul_f32 s2, s2, 0x4f7ffffe
    dd 0xbf870511    ; 099c8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(SALU_CYCLE_2)
    dd 0x30020282    ; 099cc: v_lshlrev_b32_e32 v1, 2, v1
    dd 0xbe826702    ; 099d0: s_cvt_u32_f32 s2, s2
    dd 0xbf880f87    ; 099d4: s_wait_alu depctr_va_vdst(0) depctr_vm_vsrc(1)
    dd 0xee05c00a, 0x00000008, 0x00000001    ; 099d8: global_load_b128 v[8:11], v1, s[10:11]
    dd 0x96040204    ; 099e4: s_mul_i32 s4, s4, s2
    dd 0xbf870499    ; 099e8: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x96840402    ; 099ec: s_mul_hi_u32 s4, s2, s4
    dd 0x81020402    ; 099f0: s_add_co_i32 s2, s2, s4
    dd 0xbfc50000    ; 099f4: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 099f8: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd72d0001, 0x02000502    ; 099fc: v_mul_hi_u32 v1, v2, s2
    dd 0xbf870091    ; 09a04: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd72c0003, 0x02001901    ; 09a08: v_mul_lo_u32 v3, v1, s12
    dd 0xcf414081, 0x00010102, 0x03000304    ; 09a10: v_dual_add_nc_u32 v4, 1, v1 :: v_dual_sub_nc_u32 v3, v2, v3
    dd 0xbf8700a1    ; 09a1c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd44b0002, 0x0202060c    ; 09a20: v_cmp_le_u32_e64 s2, s12, v3
    dd 0x4e0a060c    ; 09a28: v_subrev_nc_u32_e32 v5, s12, v3
    dd 0xcf249101, 0x02040103, 0x03020501    ; 09a2c: v_dual_cndmask_b32 v1, v1, v4, s2 :: v_dual_cndmask_b32 v3, v3, v5, s2
    dd 0xbf870111    ; 09a38: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x4a080281    ; 09a3c: v_add_nc_u32_e32 v4, 1, v1
    dd 0xd44b0002, 0x0202060c    ; 09a40: v_cmp_le_u32_e64 s2, s12, v3
    dd 0xbf870091    ; 09a48: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010001, 0x000a0901    ; 09a4c: v_cndmask_b32_e64 v1, v1, v4, s2
    dd 0xd72c0003, 0x02001901    ; 09a54: v_mul_lo_u32 v3, v1, s12
    dd 0xbf870091    ; 09a5c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4c040702    ; 09a60: v_sub_nc_u32_e32 v2, v2, v3
    dd 0x30040485    ; 09a64: v_lshlrev_b32_e32 v2, 5, v2
    dd 0xbf8700b1    ; 09a68: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_1)
    dd 0xd60b0007, 0x0409ff01, 0x00000300    ; 09a6c: v_mad_u32_u24 v7, v1, 0x300, v2
    dd 0xbe8200ff, 0x00007400    ; 09a78: s_mov_b32 s2, 0x7400
    dd 0xbfc00000    ; 09a80: s_wait_loadcnt 0x0
    dd 0xcf409002, 0x00070080, 0x026a0806    ; 09a84: v_dual_add_nc_u32 v6, s2, v7 :: v_dual_cndmask_b32 v2, 0, v8, vcc_lo
    dd 0xca521280, 0x03041480    ; 09a90: v_dual_cndmask_b32 v3, 0, v9 :: v_dual_cndmask_b32 v4, 0, v10
    dd 0xbf870002    ; 09a98: s_delay_alu instid0(VALU_DEP_2)
    dd 0xcf255080, 0x6a0b0088, 0x05000201    ; 09a9c: v_dual_cndmask_b32 v1, 0, v11, vcc_lo :: v_dual_lshrrev_b32 v5, 8, v2
    dd 0xcf455088, 0x00020090, 0x09000208    ; 09aa8: v_dual_lshlrev_b32 v8, 8, v2 :: v_dual_lshrrev_b32 v9, 16, v2
    dd 0xbe8200ff, 0x000000ff    ; 09ab4: s_mov_b32 s2, 0xff
    dd 0xbf870483    ; 09abc: s_delay_alu instid0(VALU_DEP_3) | instid1(SALU_CYCLE_1)
    dd 0xcf552088, 0x00030002, 0x0240020a    ; 09ac0: v_dual_lshrrev_b32 v10, 8, v3 :: v_dual_bitop2_b32 v2, s2, v2 bitop3:0x40
    dd 0xcf455088, 0x00030090, 0x0c00030b    ; 09acc: v_dual_lshlrev_b32 v11, 8, v3 :: v_dual_lshrrev_b32 v12, 16, v3
    dd 0xbe8200ff, 0x000000ff    ; 09ad8: s_mov_b32 s2, 0xff
    dd 0xbf870009    ; 09ae0: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf552088, 0x00040002, 0x0340030d    ; 09ae4: v_dual_lshrrev_b32 v13, 8, v4 :: v_dual_bitop2_b32 v3, s2, v3 bitop3:0x40
    dd 0xcf455088, 0x00040090, 0x0f00040e    ; 09af0: v_dual_lshlrev_b32 v14, 8, v4 :: v_dual_lshrrev_b32 v15, 16, v4
    dd 0x362008ff, 0x000000ff    ; 09afc: v_and_b32_e32 v16, 0xff, v4
    dd 0x360a0aff, 0x00ff0000    ; 09b04: v_and_b32_e32 v5, 0xff0000, v5
    dd 0xd6570002, 0x0409ff08, 0x00ff0000    ; 09b0c: v_and_or_b32 v2, v8, 0xff0000, v2
    dd 0x361414ff, 0x00ff0000    ; 09b18: v_and_b32_e32 v10, 0xff0000, v10
    dd 0xd6570004, 0x040dff0b, 0x00ff0000    ; 09b20: v_and_or_b32 v4, v11, 0xff0000, v3
    dd 0x36161aff, 0x00ff0000    ; 09b2c: v_and_b32_e32 v11, 0xff0000, v13
    dd 0xd6570008, 0x0441ff0e, 0x00ff0000    ; 09b34: v_and_or_b32 v8, v14, 0xff0000, v16
    dd 0xd6570003, 0x0415ff09, 0x000000ff    ; 09b40: v_and_or_b32 v3, v9, 0xff, v5
    dd 0xd6570005, 0x0429ff0c, 0x000000ff    ; 09b4c: v_and_or_b32 v5, v12, 0xff, v10
    dd 0xbf870004    ; 09b58: s_delay_alu instid0(VALU_DEP_4)
    dd 0xd6570009, 0x042dff0f, 0x000000ff    ; 09b5c: v_and_or_b32 v9, v15, 0xff, v11
    dd 0xbf881f9f    ; 09b68: s_wait_alu depctr_va_vdst(1)
    dd 0xdb7c7400, 0x00000207    ; 09b6c: ds_store_b128 v7, v[2:5] offset:29696
    dd 0xbf880f9f    ; 09b74: s_wait_alu depctr_va_vdst(0)
    dd 0xd9347410, 0x00000807    ; 09b78: ds_store_b64 v7, v[8:9] offset:29712
    dd 0x8c7e037e    ; 09b80: s_or_b32 exec_lo, exec_lo, s3
    dd 0xbe820080    ; 09b84: s_mov_b32 s2, 0
    dd 0xbf870009    ; 09b88: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b6a027e    ; 09b8c: s_and_b32 vcc_lo, exec_lo, s2
    dd 0xbfa3007d    ; 09b90: s_cbranch_vccz 125
    dd 0xbe83007e    ; 09b94: s_mov_b32 s3, exec_lo
    dd 0x7d98000e    ; 09b98: v_cmpx_gt_u32_e32 s14, v0
    dd 0xbfa50079    ; 09b9c: s_cbranch_execz 121
    dd 0x7c98000d    ; 09ba0: v_cmp_gt_u32_e32 vcc_lo, s13, v0
    dd 0xbf88ff83    ; 09ba4: s_wait_alu depctr_vm_vsrc(0)
    dd 0x30020082    ; 09ba8: v_lshlrev_b32_e32 v1, 2, v0
    dd 0xbe82650c    ; 09bac: s_cvt_f32_u32 s2, s12
    dd 0x81840c80    ; 09bb0: s_sub_co_i32 s4, 0, s12
    dd 0x8c057e05    ; 09bb4: s_or_b32 s5, s5, exec_lo
    dd 0xbf8700a9    ; 09bb8: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd6840002, 0x02010002    ; 09bbc: v_s_rcp_f32 s2, s2
    dd 0x02020280    ; 09bc4: v_cndmask_b32_e32 v1, 0, v1, vcc_lo
    dd 0x30020282    ; 09bc8: v_lshlrev_b32_e32 v1, 2, v1
    dd 0xbf8705d5    ; 09bcc: s_delay_alu instid0(TRANS32_DEP_1) | instskip(SKIP_4) | instid1(SALU_CYCLE_3)
    dd 0xa202ff02, 0x4f7ffffe    ; 09bd0: s_mul_f32 s2, s2, 0x4f7ffffe
    dd 0xbfc00000    ; 09bd8: s_wait_loadcnt 0x0
    dd 0xbf880f9f    ; 09bdc: s_wait_alu depctr_va_vdst(0)
    dd 0xee05c00a, 0x00000002, 0x00000001    ; 09be0: global_load_b128 v[2:5], v1, s[10:11]
    dd 0xbe826702    ; 09bec: s_cvt_u32_f32 s2, s2
    dd 0x96040204    ; 09bf0: s_mul_i32 s4, s4, s2
    dd 0xbf870499    ; 09bf4: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x96840402    ; 09bf8: s_mul_hi_u32 s4, s2, s4
    dd 0x81020402    ; 09bfc: s_add_co_i32 s2, s2, s4
    dd 0xbfc50000    ; 09c00: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 09c04: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd72d0001, 0x02000500    ; 09c08: v_mul_hi_u32 v1, v0, s2
    dd 0xbf870091    ; 09c10: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd72c0006, 0x02001901    ; 09c14: v_mul_lo_u32 v6, v1, s12
    dd 0xcf414081, 0x00010100, 0x06000607    ; 09c1c: v_dual_add_nc_u32 v7, 1, v1 :: v_dual_sub_nc_u32 v6, v0, v6
    dd 0xbf8700a1    ; 09c28: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd44b0002, 0x02020c0c    ; 09c2c: v_cmp_le_u32_e64 s2, s12, v6
    dd 0x4e100c0c    ; 09c34: v_subrev_nc_u32_e32 v8, s12, v6
    dd 0xcf249101, 0x02070106, 0x06020801    ; 09c38: v_dual_cndmask_b32 v1, v1, v7, s2 :: v_dual_cndmask_b32 v6, v6, v8, s2
    dd 0xbf870111    ; 09c44: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x4a0e0281    ; 09c48: v_add_nc_u32_e32 v7, 1, v1
    dd 0xd44b0002, 0x02020c0c    ; 09c4c: v_cmp_le_u32_e64 s2, s12, v6
    dd 0x4e100c0c    ; 09c54: v_subrev_nc_u32_e32 v8, s12, v6
    dd 0xbf870091    ; 09c58: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf249101, 0x02070106, 0x06020801    ; 09c5c: v_dual_cndmask_b32 v1, v1, v7, s2 :: v_dual_cndmask_b32 v6, v6, v8, s2
    dd 0x300c0c85    ; 09c68: v_lshlrev_b32_e32 v6, 5, v6
    dd 0xbf8700b1    ; 09c6c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_1)
    dd 0xd60b0007, 0x0419ff01, 0x00000300    ; 09c70: v_mad_u32_u24 v7, v1, 0x300, v6
    dd 0xbe8200ff, 0x00007400    ; 09c7c: s_mov_b32 s2, 0x7400
    dd 0xbfc00000    ; 09c84: s_wait_loadcnt 0x0
    dd 0xcf409002, 0x00070080, 0x026a0206    ; 09c88: v_dual_add_nc_u32 v6, s2, v7 :: v_dual_cndmask_b32 v2, 0, v2, vcc_lo
    dd 0xca520680, 0x03040880    ; 09c94: v_dual_cndmask_b32 v3, 0, v3 :: v_dual_cndmask_b32 v4, 0, v4
    dd 0xbf870002    ; 09c9c: s_delay_alu instid0(VALU_DEP_2)
    dd 0xcf255080, 0x6a050088, 0x05000201    ; 09ca0: v_dual_cndmask_b32 v1, 0, v5, vcc_lo :: v_dual_lshrrev_b32 v5, 8, v2
    dd 0xcf455088, 0x00020090, 0x09000208    ; 09cac: v_dual_lshlrev_b32 v8, 8, v2 :: v_dual_lshrrev_b32 v9, 16, v2
    dd 0xbe8200ff, 0x000000ff    ; 09cb8: s_mov_b32 s2, 0xff
    dd 0xbf870483    ; 09cc0: s_delay_alu instid0(VALU_DEP_3) | instid1(SALU_CYCLE_1)
    dd 0xcf552088, 0x00030002, 0x0240020a    ; 09cc4: v_dual_lshrrev_b32 v10, 8, v3 :: v_dual_bitop2_b32 v2, s2, v2 bitop3:0x40
    dd 0xcf455088, 0x00030090, 0x0c00030b    ; 09cd0: v_dual_lshlrev_b32 v11, 8, v3 :: v_dual_lshrrev_b32 v12, 16, v3
    dd 0xbe8200ff, 0x000000ff    ; 09cdc: s_mov_b32 s2, 0xff
    dd 0xbf870009    ; 09ce4: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf552088, 0x00040002, 0x0340030d    ; 09ce8: v_dual_lshrrev_b32 v13, 8, v4 :: v_dual_bitop2_b32 v3, s2, v3 bitop3:0x40
    dd 0xcf455088, 0x00040090, 0x0f00040e    ; 09cf4: v_dual_lshlrev_b32 v14, 8, v4 :: v_dual_lshrrev_b32 v15, 16, v4
    dd 0x362008ff, 0x000000ff    ; 09d00: v_and_b32_e32 v16, 0xff, v4
    dd 0x360a0aff, 0x00ff0000    ; 09d08: v_and_b32_e32 v5, 0xff0000, v5
    dd 0xd6570002, 0x0409ff08, 0x00ff0000    ; 09d10: v_and_or_b32 v2, v8, 0xff0000, v2
    dd 0x361414ff, 0x00ff0000    ; 09d1c: v_and_b32_e32 v10, 0xff0000, v10
    dd 0xd6570004, 0x040dff0b, 0x00ff0000    ; 09d24: v_and_or_b32 v4, v11, 0xff0000, v3
    dd 0x36161aff, 0x00ff0000    ; 09d30: v_and_b32_e32 v11, 0xff0000, v13
    dd 0xd6570008, 0x0441ff0e, 0x00ff0000    ; 09d38: v_and_or_b32 v8, v14, 0xff0000, v16
    dd 0xd6570003, 0x0415ff09, 0x000000ff    ; 09d44: v_and_or_b32 v3, v9, 0xff, v5
    dd 0xd6570005, 0x0429ff0c, 0x000000ff    ; 09d50: v_and_or_b32 v5, v12, 0xff, v10
    dd 0xbf870004    ; 09d5c: s_delay_alu instid0(VALU_DEP_4)
    dd 0xd6570009, 0x042dff0f, 0x000000ff    ; 09d60: v_and_or_b32 v9, v15, 0xff, v11
    dd 0xbf881f9f    ; 09d6c: s_wait_alu depctr_va_vdst(1)
    dd 0xdb7c7400, 0x00000207    ; 09d70: ds_store_b128 v7, v[2:5] offset:29696
    dd 0xbf880f9f    ; 09d78: s_wait_alu depctr_va_vdst(0)
    dd 0xd9347410, 0x00000807    ; 09d7c: ds_store_b64 v7, v[8:9] offset:29712
    dd 0x8c7e037e    ; 09d84: s_or_b32 exec_lo, exec_lo, s3
    dd 0xbe822005    ; 09d88: s_and_saveexec_b32 s2, s5
    dd 0xbfa50017    ; 09d8c: s_cbranch_execz 23
    dd 0xbfc00000    ; 09d90: s_wait_loadcnt 0x0
    dd 0xbf88ff83    ; 09d94: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf455088, 0x00010090, 0x03000102    ; 09d98: v_dual_lshlrev_b32 v2, 8, v1 :: v_dual_lshrrev_b32 v3, 16, v1
    dd 0xbe8300ff, 0x000000ff    ; 09da4: s_mov_b32 s3, 0xff
    dd 0xbf870099    ; 09dac: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf552088, 0x00010003, 0x01400104    ; 09db0: v_dual_lshrrev_b32 v4, 8, v1 :: v_dual_bitop2_b32 v1, s3, v1 bitop3:0x40
    dd 0x360808ff, 0x00ff0000    ; 09dbc: v_and_b32_e32 v4, 0xff0000, v4
    dd 0xbf870112    ; 09dc4: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd6570001, 0x0405ff02, 0x00ff0000    ; 09dc8: v_and_or_b32 v1, v2, 0xff0000, v1
    dd 0xd6570002, 0x0411ff03, 0x000000ff    ; 09dd4: v_and_or_b32 v2, v3, 0xff, v4
    dd 0xbf880f9f    ; 09de0: s_wait_alu depctr_va_vdst(0)
    dd 0xd8380706, 0x00020106    ; 09de4: ds_store_2addr_b32 v6, v1, v2 offset0:6 offset1:7
    dd 0x8c7e027e    ; 09dec: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbfc60000    ; 09df0: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 09df4: s_barrier_signal -1
    dd 0x8502813d    ; 09df8: s_lshr_b32 s2, s61, 1
    dd 0xbf94ffff    ; 09dfc: s_barrier_wait 0xffff
    dd 0xbe8c007e    ; 09e00: s_mov_b32 s12, exec_lo
    dd 0x7d980002    ; 09e04: v_cmpx_gt_u32_e32 s2, v0
    dd 0xbfa500ad    ; 09e08: s_cbranch_execz 173
    dd 0xbf02803c    ; 09e0c: s_cmp_gt_i32 s60, 0
    dd 0xbf88ff83    ; 09e10: s_wait_alu depctr_vm_vsrc(0)
    dd 0x30020082    ; 09e14: v_lshlrev_b32_e32 v1, 2, v0
    dd 0x980280c1    ; 09e18: s_cselect_b32 s2, -1, 0
    dd 0x8b6a467e    ; 09e1c: s_and_b32 vcc_lo, exec_lo, s70
    dd 0xbfa3004e    ; 09e20: s_cbranch_vccz 78
    dd 0x8b027e02    ; 09e24: s_and_b32 s2, s2, exec_lo
    dd 0xbfa10081    ; 09e28: s_cbranch_scc0 129
    dd 0x810dc742    ; 09e2c: s_add_co_i32 s13, s66, -7
    dd 0x810ec642    ; 09e30: s_add_co_i32 s14, s66, -6
    dd 0x810fc542    ; 09e34: s_add_co_i32 s15, s66, -5
    dd 0x8110c442    ; 09e38: s_add_co_i32 s16, s66, -4
    dd 0x8111c342    ; 09e3c: s_add_co_i32 s17, s66, -3
    dd 0x8112c242    ; 09e40: s_add_co_i32 s18, s66, -2
    dd 0xbfc00000    ; 09e44: s_wait_loadcnt 0x0
    dd 0x7e080280    ; 09e48: v_mov_b32_e32 v4, 0
    dd 0x8113c142    ; 09e4c: s_add_co_i32 s19, s66, -1
    dd 0x7e040280    ; 09e50: v_mov_b32_e32 v2, 0
    dd 0xbe940080    ; 09e54: s_mov_b32 s20, 0
    dd 0x7e060301    ; 09e58: v_mov_b32_e32 v3, v1
    dd 0xbf061442    ; 09e5c: s_cmp_eq_u32 s66, s20
    dd 0xbf880f9f    ; 09e60: s_wait_alu depctr_va_vdst(0)
    dd 0xd8e07774, 0x06000003    ; 09e64: ds_load_2addr_stride64_b32 v[6:7], v3 offset0:116 offset1:119
    dd 0x986a80c1    ; 09e6c: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf061413    ; 09e70: s_cmp_eq_u32 s19, s20
    dd 0x02180504    ; 09e74: v_cndmask_b32_e32 v12, v4, v2, vcc_lo
    dd 0x986a80c1    ; 09e78: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf061412    ; 09e7c: s_cmp_eq_u32 s18, s20
    dd 0xbf880f9f    ; 09e80: s_wait_alu depctr_va_vdst(0)
    dd 0xd8e07d7a, 0x04000003    ; 09e84: ds_load_2addr_stride64_b32 v[4:5], v3 offset0:122 offset1:125
    dd 0x980280c1    ; 09e8c: s_cselect_b32 s2, -1, 0
    dd 0xbf061411    ; 09e90: s_cmp_eq_u32 s17, s20
    dd 0xd8e08380, 0x08000003    ; 09e94: ds_load_2addr_stride64_b32 v[8:9], v3 offset0:128 offset1:131
    dd 0x980380c1    ; 09e9c: s_cselect_b32 s3, -1, 0
    dd 0xbf061410    ; 09ea0: s_cmp_eq_u32 s16, s20
    dd 0xd8e08986, 0x0a000003    ; 09ea4: ds_load_2addr_stride64_b32 v[10:11], v3 offset0:134 offset1:137
    dd 0xbf88ff83    ; 09eac: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a0606ff, 0x00001800    ; 09eb0: v_add_nc_u32_e32 v3, 0x1800, v3
    dd 0x980480c1    ; 09eb8: s_cselect_b32 s4, -1, 0
    dd 0xbf06140f    ; 09ebc: s_cmp_eq_u32 s15, s20
    dd 0x980580c1    ; 09ec0: s_cselect_b32 s5, -1, 0
    dd 0xbf06140e    ; 09ec4: s_cmp_eq_u32 s14, s20
    dd 0xbfc60003    ; 09ec8: s_wait_dscnt 0x3
    dd 0x4a040506    ; 09ecc: v_add_nc_u32_e32 v2, v6, v2
    dd 0x980680c1    ; 09ed0: s_cselect_b32 s6, -1, 0
    dd 0xbf06140d    ; 09ed4: s_cmp_eq_u32 s13, s20
    dd 0x980780c1    ; 09ed8: s_cselect_b32 s7, -1, 0
    dd 0xbf8704a1    ; 09edc: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf25010c, 0x6a020107, 0x02000206    ; 09ee0: v_dual_cndmask_b32 v6, v12, v2, vcc_lo :: v_dual_add_nc_u32 v2, v7, v2
    dd 0x81148814    ; 09eec: s_add_co_i32 s20, s20, 8
    dd 0xbf0a2114    ; 09ef0: s_cmp_lt_u32 s20, s33
    dd 0xbfc60002    ; 09ef4: s_wait_dscnt 0x2
    dd 0xbf870091    ; 09ef8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf250106, 0x02020104, 0x02000206    ; 09efc: v_dual_cndmask_b32 v6, v6, v2, s2 :: v_dual_add_nc_u32 v2, v4, v2
    dd 0xcf250106, 0x03020105, 0x02000204    ; 09f08: v_dual_cndmask_b32 v4, v6, v2, s3 :: v_dual_add_nc_u32 v2, v5, v2
    dd 0xbf8700b1    ; 09f14: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_1)
    dd 0xd5010004, 0x00120504    ; 09f18: v_cndmask_b32_e64 v4, v4, v2, s4
    dd 0xbfc60001    ; 09f20: s_wait_dscnt 0x1
    dd 0x4a040508    ; 09f24: v_add_nc_u32_e32 v2, v8, v2
    dd 0xcf250104, 0x05020109, 0x02000204    ; 09f28: v_dual_cndmask_b32 v4, v4, v2, s5 :: v_dual_add_nc_u32 v2, v9, v2
    dd 0xbfc60000    ; 09f34: s_wait_dscnt 0x0
    dd 0xbf870091    ; 09f38: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf250104, 0x0602010a, 0x02000204    ; 09f3c: v_dual_cndmask_b32 v4, v4, v2, s6 :: v_dual_add_nc_u32 v2, v10, v2
    dd 0xcf250104, 0x0702010b, 0x02000204    ; 09f48: v_dual_cndmask_b32 v4, v4, v2, s7 :: v_dual_add_nc_u32 v2, v11, v2
    dd 0xbfa2ffc1    ; 09f54: s_cbranch_scc1 65473
    dd 0xbfa00039    ; 09f58: s_branch 57
    dd 0xbfc00000    ; 09f5c: s_wait_loadcnt 0x0
    dd 0x7e040280    ; 09f60: v_mov_b32_e32 v2, 0
    dd 0x8b027e02    ; 09f64: s_and_b32 s2, s2, exec_lo
    dd 0xbfa10038    ; 09f68: s_cbranch_scc0 56
    dd 0xbe820080    ; 09f6c: s_mov_b32 s2, 0
    dd 0xbf8704a9    ; 09f70: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xd6350003, 0x0405fe02, 0x00000300    ; 09f74: v_mad_u32 v3, s2, 0x300, v1
    dd 0x81028802    ; 09f80: s_add_co_i32 s2, s2, 8
    dd 0xbf0a2102    ; 09f84: s_cmp_lt_u32 s2, s33
    dd 0xbf880f9f    ; 09f88: s_wait_alu depctr_va_vdst(0)
    dd 0xd8e07774, 0x04000003    ; 09f8c: ds_load_2addr_stride64_b32 v[4:5], v3 offset0:116 offset1:119
    dd 0xd8e07d7a, 0x06000003    ; 09f94: ds_load_2addr_stride64_b32 v[6:7], v3 offset0:122 offset1:125
    dd 0xd8e08380, 0x08000003    ; 09f9c: ds_load_2addr_stride64_b32 v[8:9], v3 offset0:128 offset1:131
    dd 0xd8e08986, 0x0a000003    ; 09fa4: ds_load_2addr_stride64_b32 v[10:11], v3 offset0:134 offset1:137
    dd 0xbfc60003    ; 09fac: s_wait_dscnt 0x3
    dd 0x4a080504    ; 09fb0: v_add_nc_u32_e32 v4, v4, v2
    dd 0xbf880f9f    ; 09fb4: s_wait_alu depctr_va_vdst(0)
    dd 0xd83c7774, 0x00040203    ; 09fb8: ds_store_2addr_stride64_b32 v3, v2, v4 offset0:116 offset1:119
    dd 0xbf88ff83    ; 09fc0: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a040905    ; 09fc4: v_add_nc_u32_e32 v2, v5, v4
    dd 0xbfc60003    ; 09fc8: s_wait_dscnt 0x3
    dd 0xbf870001    ; 09fcc: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4a080506    ; 09fd0: v_add_nc_u32_e32 v4, v6, v2
    dd 0xbf880f9f    ; 09fd4: s_wait_alu depctr_va_vdst(0)
    dd 0xd83c7d7a, 0x00040203    ; 09fd8: ds_store_2addr_stride64_b32 v3, v2, v4 offset0:122 offset1:125
    dd 0xbf88ff83    ; 09fe0: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a040907    ; 09fe4: v_add_nc_u32_e32 v2, v7, v4
    dd 0xbfc60003    ; 09fe8: s_wait_dscnt 0x3
    dd 0xbf870001    ; 09fec: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4a080508    ; 09ff0: v_add_nc_u32_e32 v4, v8, v2
    dd 0xbf880f9f    ; 09ff4: s_wait_alu depctr_va_vdst(0)
    dd 0xd83c8380, 0x00040203    ; 09ff8: ds_store_2addr_stride64_b32 v3, v2, v4 offset0:128 offset1:131
    dd 0xbf88ff83    ; 0a000: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a040909    ; 0a004: v_add_nc_u32_e32 v2, v9, v4
    dd 0xbfc60003    ; 0a008: s_wait_dscnt 0x3
    dd 0xbf870001    ; 0a00c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4a08050a    ; 0a010: v_add_nc_u32_e32 v4, v10, v2
    dd 0xbf880f9f    ; 0a014: s_wait_alu depctr_va_vdst(0)
    dd 0xd83c8986, 0x00040203    ; 0a018: ds_store_2addr_stride64_b32 v3, v2, v4 offset0:134 offset1:137
    dd 0xbf88ff83    ; 0a020: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a04090b    ; 0a024: v_add_nc_u32_e32 v2, v11, v4
    dd 0xbfa2ffd1    ; 0a028: s_cbranch_scc1 65489
    dd 0xbfa00007    ; 0a02c: s_branch 7
    dd 0xbfc00000    ; 0a030: s_wait_loadcnt 0x0
    dd 0xcf208080, 0x00000080, 0x04000002    ; 0a034: v_dual_mov_b32 v2, 0 :: v_dual_mov_b32 v4, 0
    dd 0xbf880f9f    ; 0a040: s_wait_alu depctr_va_vdst(0)
    dd 0xd8347400, 0x00000401    ; 0a044: ds_store_b32 v1, v4 offset:29696
    dd 0xbe8200ff, 0x0000ffff    ; 0a04c: s_mov_b32 s2, 0xffff
    dd 0xbf88ff83    ; 0a054: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf452082, 0x00000002, 0x03400201    ; 0a058: v_dual_lshlrev_b32 v1, 2, v0 :: v_dual_bitop2_b32 v3, s2, v2 bitop3:0x40
    dd 0xbe8200ff, 0x00013400    ; 0a064: s_mov_b32 s2, 0x13400
    dd 0xbf870481    ; 0a06c: s_delay_alu instid0(VALU_DEP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf552090, 0x00020002, 0x05540104    ; 0a070: v_dual_lshrrev_b32 v4, 16, v2 :: v_dual_bitop2_b32 v5, s2, v1 bitop3:0x54
    dd 0x4a0202ff, 0x00013700    ; 0a07c: v_add_nc_u32_e32 v1, 0x13700, v1
    dd 0xbf8700d2    ; 0a084: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_4) | instid1(VALU_DEP_1)
    dd 0xcf41008f, 0x0004008f, 0x03000304    ; 0a088: v_dual_add_nc_u32 v4, 15, v4 :: v_dual_add_nc_u32 v3, 15, v3
    dd 0xbf882f9f    ; 0a094: s_wait_alu depctr_va_vdst(2)
    dd 0xd8340000, 0x00000205    ; 0a098: ds_store_b32 v5, v2
    dd 0xbf88ff83    ; 0a0a0: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf555084, 0x00040084, 0x03000302    ; 0a0a4: v_dual_lshrrev_b32 v2, 4, v4 :: v_dual_lshrrev_b32 v3, 4, v3
    dd 0x7f063902    ; 0a0b0: v_mov_b16_e32 v3.h, v2.l
    dd 0xbf880f9f    ; 0a0b4: s_wait_alu depctr_va_vdst(0)
    dd 0xd8340000, 0x00000301    ; 0a0b8: ds_store_b32 v1, v3
    dd 0x8c7e0c7e    ; 0a0c0: s_or_b32 exec_lo, exec_lo, s12
    dd 0xbfc60000    ; 0a0c4: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 0a0c8: s_barrier_signal -1
    dd 0xbe870080    ; 0a0cc: s_mov_b32 s7, 0
    dd 0xbf068042    ; 0a0d0: s_cmp_eq_u32 s66, 0
    dd 0xbe8200c1    ; 0a0d4: s_mov_b32 s2, -1
    dd 0x980380c1    ; 0a0d8: s_cselect_b32 s3, -1, 0
    dd 0x8d04c146    ; 0a0dc: s_xor_b32 s4, s70, -1
    dd 0x8b6a1b7e    ; 0a0e0: s_and_b32 vcc_lo, exec_lo, s27
    dd 0x8c0c0403    ; 0a0e4: s_or_b32 s12, s3, s4
    dd 0xbf94ffff    ; 0a0e8: s_barrier_wait 0xffff
    dd 0xbfa402e3    ; 0a0ec: s_cbranch_vccnz 739
    dd 0x8b6a027e    ; 0a0f0: s_and_b32 vcc_lo, exec_lo, s2
    dd 0xbfa300b1    ; 0a0f4: s_cbranch_vccz 177
    dd 0xd44c0002, 0x020200a0    ; 0a0f8: v_cmp_gt_u32_e64 s2, 32, v0
    dd 0x8b6a477e    ; 0a100: s_and_b32 vcc_lo, exec_lo, s71
    dd 0xbfa407e5    ; 0a104: s_cbranch_vccnz 2021
    dd 0xbfa500ac    ; 0a108: s_cbranch_execz 172
    dd 0xbe862002    ; 0a10c: s_and_saveexec_b32 s6, s2
    dd 0xbfa500a9    ; 0a110: s_cbranch_execz 169
    dd 0xbf88ff83    ; 0a114: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd60b0001, 0x03fd3100, 0x00013700    ; 0a118: v_mad_u32_u24 v1, v0, 24, 0x13700
    dd 0xbfc00000    ; 0a124: s_wait_loadcnt 0x0
    dd 0x30040082    ; 0a128: v_lshlrev_b32_e32 v2, 2, v0
    dd 0x7c920081    ; 0a12c: v_cmp_lt_u32_e32 vcc_lo, 1, v0
    dd 0xd4490002, 0x02020083    ; 0a130: v_cmp_lt_u32_e64 s2, 3, v0
    dd 0xd4490003, 0x02020087    ; 0a138: v_cmp_lt_u32_e64 s3, 7, v0
    dd 0xd4490004, 0x0202008f    ; 0a140: v_cmp_lt_u32_e64 s4, 15, v0
    dd 0xd60b0008, 0x03fd3100, 0x00013a00    ; 0a148: v_mad_u32_u24 v8, v0, 24, 0x13a00
    dd 0xd44a0005, 0x0202009f    ; 0a154: v_cmp_eq_u32_e64 s5, 31, v0
    dd 0x4a0604ff, 0x0000007c    ; 0a15c: v_add_nc_u32_e32 v3, 0x7c, v2
    dd 0x4a0804ff, 0x00000078    ; 0a164: v_add_nc_u32_e32 v4, 0x78, v2
    dd 0x4a0a04ff, 0x00000070    ; 0a16c: v_add_nc_u32_e32 v5, 0x70, v2
    dd 0xbe8d00ff, 0x00000060    ; 0a174: s_mov_b32 s13, 0x60
    dd 0xbf870249    ; 0a17c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_3) | instid1(VALU_DEP_4)
    dd 0xcf41200d, 0x000200c0, 0x09140206    ; 0a180: v_dual_add_nc_u32 v6, s13, v2 :: v_dual_bitop2_b32 v9, 64, v2 bitop3:0x14
    dd 0x361406ff, 0x0000007c    ; 0a18c: v_and_b32_e32 v10, 0x7c, v3
    dd 0x361608ff, 0x0000007c    ; 0a194: v_and_b32_e32 v11, 0x7c, v4
    dd 0x36180aff, 0x0000007c    ; 0a19c: v_and_b32_e32 v12, 0x7c, v5
    dd 0x361a0cff, 0x0000007c    ; 0a1a4: v_and_b32_e32 v13, 0x7c, v6
    dd 0xbf881f9f    ; 0a1ac: s_wait_alu depctr_va_vdst(1)
    dd 0xd9dc0100, 0x02000001    ; 0a1b0: ds_load_2addr_b64 v[2:5], v1 offset1:1
    dd 0xbf880f9f    ; 0a1b8: s_wait_alu depctr_va_vdst(0)
    dd 0xd9d80010, 0x06000001    ; 0a1bc: ds_load_b64 v[6:7], v1 offset:16
    dd 0x91077e07    ; 0a1c4: s_and_not1_b32 s7, s7, exec_lo
    dd 0x8b050c05    ; 0a1c8: s_and_b32 s5, s5, s12
    dd 0xbf870009    ; 0a1cc: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8c070507    ; 0a1d0: s_or_b32 s7, s7, s5
    dd 0xbfc60001    ; 0a1d4: s_wait_dscnt 0x1
    dd 0xbf88ff83    ; 0a1d8: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf555090, 0x00020090, 0x0e000301    ; 0a1dc: v_dual_lshrrev_b32 v1, 16, v2 :: v_dual_lshrrev_b32 v14, 16, v3
    dd 0xcf555090, 0x00040090, 0x1000050f    ; 0a1e8: v_dual_lshrrev_b32 v15, 16, v4 :: v_dual_lshrrev_b32 v16, 16, v5
    dd 0x362204ff, 0x0000ffff    ; 0a1f4: v_and_b32_e32 v17, 0xffff, v2
    dd 0x360606ff, 0x0000ffff    ; 0a1fc: v_and_b32_e32 v3, 0xffff, v3
    dd 0x360808ff, 0x0000ffff    ; 0a204: v_and_b32_e32 v4, 0xffff, v4
    dd 0xbe8500ff, 0x0000ffff    ; 0a20c: s_mov_b32 s5, 0xffff
    dd 0xbfc60000    ; 0a214: s_wait_dscnt 0x0
    dd 0xcf552090, 0x00060005, 0x05400512    ; 0a218: v_dual_lshrrev_b32 v18, 16, v6 :: v_dual_bitop2_b32 v5, s5, v5 bitop3:0x40
    dd 0xbe8500ff, 0x0000ffff    ; 0a224: s_mov_b32 s5, 0xffff
    dd 0xbf8704a9    ; 0a22c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf552090, 0x00070005, 0x06400613    ; 0a230: v_dual_lshrrev_b32 v19, 16, v7 :: v_dual_bitop2_b32 v6, s5, v6 bitop3:0x40
    dd 0xbe8500ff, 0x0000ffff    ; 0a23c: s_mov_b32 s5, 0xffff
    dd 0xcf412101, 0x00110005, 0x07400711    ; 0a244: v_dual_add_nc_u32 v17, v1, v17 :: v_dual_bitop2_b32 v7, s5, v7 bitop3:0x40
    dd 0xbf870091    ; 0a250: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a060711    ; 0a254: v_add_nc_u32_e32 v3, v17, v3
    dd 0x4a1c1d03    ; 0a258: v_add_nc_u32_e32 v14, v3, v14
    dd 0xbf870091    ; 0a25c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a08090e    ; 0a260: v_add_nc_u32_e32 v4, v14, v4
    dd 0x4a1e1f04    ; 0a264: v_add_nc_u32_e32 v15, v4, v15
    dd 0xbf870091    ; 0a268: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a0a0b0f    ; 0a26c: v_add_nc_u32_e32 v5, v15, v5
    dd 0x4a202105    ; 0a270: v_add_nc_u32_e32 v16, v5, v16
    dd 0xbf870091    ; 0a274: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a0c0d10    ; 0a278: v_add_nc_u32_e32 v6, v16, v6
    dd 0x4a242506    ; 0a27c: v_add_nc_u32_e32 v18, v6, v18
    dd 0xbf870091    ; 0a280: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a0e0f12    ; 0a284: v_add_nc_u32_e32 v7, v18, v7
    dd 0x4a262707    ; 0a288: v_add_nc_u32_e32 v19, v7, v19
    dd 0xbf880f9f    ; 0a28c: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x0100130a    ; 0a290: ds_bpermute_b32 v1, v10, v19
    dd 0xbfc60000    ; 0a298: s_wait_dscnt 0x0
    dd 0xd5010001, 0x00010101    ; 0a29c: v_cndmask_b32_e64 v1, v1, 0, s0
    dd 0xbf870001    ; 0a2a4: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4a022701    ; 0a2a8: v_add_nc_u32_e32 v1, v1, v19
    dd 0xbf880f83    ; 0a2ac: s_wait_alu depctr_va_vdst(0) depctr_vm_vsrc(0)
    dd 0xdacc0000, 0x0a00010b    ; 0a2b0: ds_bpermute_b32 v10, v11, v1
    dd 0xbfc60000    ; 0a2b8: s_wait_dscnt 0x0
    dd 0x02141480    ; 0a2bc: v_cndmask_b32_e32 v10, 0, v10, vcc_lo
    dd 0xbf88ff83    ; 0a2c0: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870001    ; 0a2c4: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4a02030a    ; 0a2c8: v_add_nc_u32_e32 v1, v10, v1
    dd 0xbf880f9f    ; 0a2cc: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x0a00010c    ; 0a2d0: ds_bpermute_b32 v10, v12, v1
    dd 0xbfc60000    ; 0a2d8: s_wait_dscnt 0x0
    dd 0xd501000a, 0x000a1480    ; 0a2dc: v_cndmask_b32_e64 v10, 0, v10, s2
    dd 0xbf88ff83    ; 0a2e4: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870001    ; 0a2e8: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4a02030a    ; 0a2ec: v_add_nc_u32_e32 v1, v10, v1
    dd 0xbf880f9f    ; 0a2f0: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x0a00010d    ; 0a2f4: ds_bpermute_b32 v10, v13, v1
    dd 0xbfc60000    ; 0a2fc: s_wait_dscnt 0x0
    dd 0xd501000a, 0x000e1480    ; 0a300: v_cndmask_b32_e64 v10, 0, v10, s3
    dd 0xbf88ff83    ; 0a308: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870001    ; 0a30c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4a02030a    ; 0a310: v_add_nc_u32_e32 v1, v10, v1
    dd 0xbf880f9f    ; 0a314: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x09000109    ; 0a318: ds_bpermute_b32 v9, v9, v1
    dd 0xbfc60000    ; 0a320: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 0a324: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd5010009, 0x00121280    ; 0a328: v_cndmask_b32_e64 v9, 0, v9, s4
    dd 0xbf870091    ; 0a330: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a020309    ; 0a334: v_add_nc_u32_e32 v1, v9, v1
    dd 0x4c122701    ; 0a338: v_sub_nc_u32_e32 v9, v1, v19
    dd 0xbf870111    ; 0a33c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd7034002, 0x02021302    ; 0a340: v_add_nc_u16 v2.h, v2.l, v9.l op_sel:[0,0,1]
    dd 0xcf410109, 0x00110109, 0x0300030a    ; 0a348: v_dual_add_nc_u32 v10, v9, v17 :: v_dual_add_nc_u32 v3, v9, v3
    dd 0xcf410109, 0x000e0109, 0x0400040b    ; 0a354: v_dual_add_nc_u32 v11, v9, v14 :: v_dual_add_nc_u32 v4, v9, v4
    dd 0x4a181f09    ; 0a360: v_add_nc_u32_e32 v12, v9, v15
    dd 0x7e043909    ; 0a364: v_mov_b16_e32 v2.l, v9.l
    dd 0x4a0a0b09    ; 0a368: v_add_nc_u32_e32 v5, v9, v5
    dd 0x7f143903    ; 0a36c: v_mov_b16_e32 v10.h, v3.l
    dd 0x4a062109    ; 0a370: v_add_nc_u32_e32 v3, v9, v16
    dd 0x7f163904    ; 0a374: v_mov_b16_e32 v11.h, v4.l
    dd 0x4a080d09    ; 0a378: v_add_nc_u32_e32 v4, v9, v6
    dd 0x7f183905    ; 0a37c: v_mov_b16_e32 v12.h, v5.l
    dd 0xcf410109, 0x00120109, 0x06000705    ; 0a380: v_dual_add_nc_u32 v5, v9, v18 :: v_dual_add_nc_u32 v6, v9, v7
    dd 0xbf883f9f    ; 0a38c: s_wait_alu depctr_va_vdst(3)
    dd 0xd8380201, 0x000b0a08    ; 0a390: ds_store_2addr_b32 v8, v10, v11 offset0:1 offset1:2
    dd 0x7f063904    ; 0a398: v_mov_b16_e32 v3.h, v4.l
    dd 0x7f0a3906    ; 0a39c: v_mov_b16_e32 v5.h, v6.l
    dd 0xbf881f9f    ; 0a3a0: s_wait_alu depctr_va_vdst(1)
    dd 0xd8380403, 0x00030c08    ; 0a3a4: ds_store_2addr_b32 v8, v12, v3 offset0:3 offset1:4
    dd 0xbf880f9f    ; 0a3ac: s_wait_alu depctr_va_vdst(0)
    dd 0xd8380500, 0x00050208    ; 0a3b0: ds_store_2addr_b32 v8, v2, v5 offset1:5
    dd 0x8c7e067e    ; 0a3b8: s_or_b32 exec_lo, exec_lo, s6
    dd 0xbe822007    ; 0a3bc: s_and_saveexec_b32 s2, s7
    dd 0xbfa50009    ; 0a3c0: s_cbranch_execz 9
    dd 0xbfc00000    ; 0a3c4: s_wait_loadcnt 0x0
    dd 0xbf88ff83    ; 0a3c8: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e040280    ; 0a3cc: v_mov_b32_e32 v2, 0
    dd 0x7c9c023f    ; 0a3d0: v_cmp_ge_u32_e32 vcc_lo, s63, v1
    dd 0x020202c1    ; 0a3d4: v_cndmask_b32_e32 v1, -1, v1, vcc_lo
    dd 0xbf880f9f    ; 0a3d8: s_wait_alu depctr_va_vdst(0)
    dd 0xee068040, 0x00800000, 0x00000002    ; 0a3dc: global_store_b32 v2, v1, s[64:65]
    dd 0xbfc50000    ; 0a3e8: s_wait_xcnt 0x0
    dd 0x8c7e027e    ; 0a3ec: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbfc60000    ; 0a3f0: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 0a3f4: s_barrier_signal -1
    dd 0x8405813d    ; 0a3f8: s_lshl_b32 s5, s61, 1
    dd 0xbf870009    ; 0a3fc: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8104ff05, 0x000139fe    ; 0a400: s_add_co_i32 s4, s5, 0x139fe
    dd 0x8105ff05, 0x000136fe    ; 0a408: s_add_co_i32 s5, s5, 0x136fe
    dd 0xbfc00000    ; 0a410: s_wait_loadcnt 0x0
    dd 0xbf88ff83    ; 0a414: s_wait_alu depctr_vm_vsrc(0)
    dd 0xca100004, 0x01020005    ; 0a418: v_dual_mov_b32 v1, s4 :: v_dual_mov_b32 v2, s5
    dd 0xbf94ffff    ; 0a420: s_barrier_wait 0xffff
    dd 0xbf880f9f    ; 0a424: s_wait_alu depctr_va_vdst(0)
    dd 0xd8f00000, 0x02000002    ; 0a428: ds_load_u16 v2, v2
    dd 0xd8f00000, 0x01000001    ; 0a430: ds_load_u16 v1, v1
    dd 0xbfc60001    ; 0a438: s_wait_dscnt 0x1
    dd 0x7e040502    ; 0a43c: v_readfirstlane_b32 s2, v2
    dd 0xbfc60000    ; 0a440: s_wait_dscnt 0x0
    dd 0x7e060501    ; 0a444: v_readfirstlane_b32 s3, v1
    dd 0x81020302    ; 0a448: s_add_co_i32 s2, s2, s3
    dd 0xbf870009    ; 0a44c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbf083f02    ; 0a450: s_cmp_gt_u32 s2, s63
    dd 0x980380c1    ; 0a454: s_cselect_b32 s3, -1, 0
    dd 0x8b067e46    ; 0a458: s_and_b32 s6, s70, exec_lo
    dd 0xbfa10223    ; 0a45c: s_cbranch_scc0 547
    dd 0x8f000301    ; 0a460: s_nor_b32 s0, s1, s3
    dd 0xbf870009    ; 0a464: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe812000    ; 0a468: s_and_saveexec_b32 s1, s0
    dd 0xbfa508ba    ; 0a46c: s_cbranch_execz 2234
    dd 0xd635000e, 0x04007c22    ; 0a470: v_mad_u32 v14, s34, s62, v0
    dd 0x8100ff3e, 0x0001ffff    ; 0a478: s_add_co_i32 s0, s62, 0x1ffff
    dd 0xbe81653e    ; 0a480: s_cvt_f32_u32 s1, s62
    dd 0x81823e80    ; 0a484: s_sub_co_i32 s2, 0, s62
    dd 0xca220080, 0x03000082    ; 0a488: v_dual_mov_b32 v3, 0 :: v_dual_lshlrev_b32 v0, 2, v0
    dd 0xbf8700a9    ; 0a490: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd6840001, 0x02010001    ; 0a494: v_s_rcp_f32 s1, s1
    dd 0xbf88ff83    ; 0a49c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x380200ff, 0x00011c00    ; 0a4a0: v_or_b32_e32 v1, 0x11c00, v0
    dd 0x4a0400ff, 0x00011f00    ; 0a4a8: v_add_nc_u32_e32 v2, 0x11f00, v0
    dd 0x4a0800ff, 0x00011d80    ; 0a4b0: v_add_nc_u32_e32 v4, 0x11d80, v0
    dd 0xbf870005    ; 0a4b8: s_delay_alu instid0(TRANS32_DEP_1)
    dd 0xa201ff01, 0x4f7ffffe    ; 0a4bc: s_mul_f32 s1, s1, 0x4f7ffffe
    dd 0xbf880f9f    ; 0a4c4: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d80000, 0x00000001    ; 0a4c8: ds_load_b32 v0, v1
    dd 0xd8d80000, 0x02000002    ; 0a4d0: ds_load_b32 v2, v2
    dd 0xd8d80000, 0x0f000004    ; 0a4d8: ds_load_b32 v15, v4
    dd 0xbe816701    ; 0a4e0: s_cvt_u32_f32 s1, s1
    dd 0xbf87049b    ; 0a4e4: s_delay_alu instid0(SALU_CYCLE_3) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x96020102    ; 0a4e8: s_mul_i32 s2, s2, s1
    dd 0x96820201    ; 0a4ec: s_mul_hi_u32 s2, s1, s2
    dd 0xbf870499    ; 0a4f0: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x81010201    ; 0a4f4: s_add_co_i32 s1, s1, s2
    dd 0x96810100    ; 0a4f8: s_mul_hi_u32 s1, s0, s1
    dd 0xbf8704b9    ; 0a4fc: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0x96023e01    ; 0a500: s_mul_i32 s2, s1, s62
    dd 0x81038101    ; 0a504: s_add_co_i32 s3, s1, 1
    dd 0x81800200    ; 0a508: s_sub_co_i32 s0, s0, s2
    dd 0x81823e00    ; 0a50c: s_sub_co_i32 s2, s0, s62
    dd 0xbfc60002    ; 0a510: s_wait_dscnt 0x2
    dd 0xbf88ff8b    ; 0a514: s_wait_alu depctr_vm_vsrc(2)
    dd 0x30020081    ; 0a518: v_lshlrev_b32_e32 v1, 1, v0
    dd 0xbf093e00    ; 0a51c: s_cmp_ge_u32 s0, s62
    dd 0x98010103    ; 0a520: s_cselect_b32 s1, s3, s1
    dd 0x98000002    ; 0a524: s_cselect_b32 s0, s2, s0
    dd 0xbf88ff83    ; 0a528: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a0802ff, 0x00013a00    ; 0a52c: v_add_nc_u32_e32 v4, 0x13a00, v1
    dd 0xbf881f9f    ; 0a534: s_wait_alu depctr_va_vdst(1)
    dd 0xd8f07400, 0x05000001    ; 0a538: ds_load_u16 v5, v1 offset:29696
    dd 0x81028101    ; 0a540: s_add_co_i32 s2, s1, 1
    dd 0xbf093e00    ; 0a544: s_cmp_ge_u32 s0, s62
    dd 0xbf880f9f    ; 0a548: s_wait_alu depctr_va_vdst(0)
    dd 0xd8f00000, 0x06000004    ; 0a54c: ds_load_u16 v6, v4
    dd 0x98000102    ; 0a554: s_cselect_b32 s0, s2, s1
    dd 0xbf88ff83    ; 0a558: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd72c0004, 0x02021c00    ; 0a55c: v_mul_lo_u32 v4, s0, v14
    dd 0xbfc60001    ; 0a564: s_wait_dscnt 0x1
    dd 0xbf870091    ; 0a568: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf550091, 0x00040102, 0x05000504    ; 0a56c: v_dual_lshrrev_b32 v4, 17, v4 :: v_dual_add_nc_u32 v5, v2, v5
    dd 0xcf552084, 0x0005008f, 0x10400502    ; 0a578: v_dual_lshrrev_b32 v2, 4, v5 :: v_dual_bitop2_b32 v16, 15, v5 bitop3:0x40
    dd 0xbfc60000    ; 0a584: s_wait_dscnt 0x0
    dd 0xbf870091    ; 0a588: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a040d02    ; 0a58c: v_add_nc_u32_e32 v2, v2, v6
    dd 0xd6fa000c, 0x00e9ff02, 0x000000d0    ; 0a590: v_mad_nc_u64_u32 v[12:13], v2, 0xd0, s[58:59]
    dd 0xbe84007e    ; 0a59c: s_mov_b32 s4, exec_lo
    dd 0x7d942080    ; 0a5a0: v_cmpx_eq_u32_e32 0, v16
    dd 0xbfa5006f    ; 0a5a4: s_cbranch_execz 111
    dd 0x4a0202ff, 0x00013400    ; 0a5a8: v_add_nc_u32_e32 v1, 0x13400, v1
    dd 0xbf880f9f    ; 0a5b0: s_wait_alu depctr_va_vdst(0)
    dd 0xd8f00000, 0x01000001    ; 0a5b4: ds_load_u16 v1, v1
    dd 0xbfc60000    ; 0a5bc: s_wait_dscnt 0x0
    dd 0x4c100b01    ; 0a5c0: v_sub_nc_u32_e32 v8, v1, v5
    dd 0xbf870001    ; 0a5c4: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7c981090    ; 0a5c8: v_cmp_gt_u32_e32 vcc_lo, 16, v8
    dd 0xbf88ff83    ; 0a5cc: s_wait_alu depctr_vm_vsrc(0)
    dd 0x26021090    ; 0a5d0: v_min_u32_e32 v1, 16, v8
    dd 0xbf880f9f    ; 0a5d4: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x00000000, 0x0000000c    ; 0a5d8: global_store_b128 v[12:13], v[0:3], off
    dd 0xbfc50000    ; 0a5e4: s_wait_xcnt 0x0
    dd 0x8b7e6a7e    ; 0a5e8: s_and_b32 exec_lo, exec_lo, vcc_lo
    dd 0xbfa5005d    ; 0a5ec: s_cbranch_execz 93
    dd 0xbf88ff83    ; 0a5f0: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a000283    ; 0a5f4: v_add_nc_u32_e32 v0, 3, v1
    dd 0xbf8700a1    ; 0a5f8: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x3612009c    ; 0a5fc: v_and_b32_e32 v9, 28, v0
    dd 0xbe80007e    ; 0a600: s_mov_b32 s0, exec_lo
    dd 0x7d980309    ; 0a604: v_cmpx_gt_u32_e32 v9, v1
    dd 0xbfa50022    ; 0a608: s_cbranch_execz 34
    dd 0x4c0a0309    ; 0a60c: v_sub_nc_u32_e32 v5, v9, v1
    dd 0x7c981090    ; 0a610: v_cmp_gt_u32_e32 vcc_lo, 16, v8
    dd 0x7e020280    ; 0a614: v_mov_b32_e32 v1, 0
    dd 0xbe810080    ; 0a618: s_mov_b32 s1, 0
    dd 0x02001090    ; 0a61c: v_cndmask_b32_e32 v0, 16, v8, vcc_lo
    dd 0xbf870091    ; 0a620: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x30000082    ; 0a624: v_lshlrev_b32_e32 v0, 2, v0
    dd 0xd6fa0006, 0x0401ff02, 0x000000d0    ; 0a628: v_mad_nc_u64_u32 v[6:7], v2, 0xd0, v[0:1]
    dd 0xbf870091    ; 0a634: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x500c0c3a    ; 0a638: v_add_nc_u64_e32 v[6:7], s[58:59], v[6:7]
    dd 0x500c0cff, 0x00000050    ; 0a63c: v_add_nc_u64_e32 v[6:7], 0x50, v[6:7]
    dd 0xbf880f9f    ; 0a644: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850002    ; 0a648: s_clause 0x2
    dd 0xee06807c, 0x02000000, 0xffffc006    ; 0a64c: global_store_b32 v[6:7], v4, off offset:-64
    dd 0xee06807c, 0x00800000, 0x00000006    ; 0a658: global_store_b32 v[6:7], v1, off
    dd 0xee06807c, 0x00800000, 0x00004006    ; 0a664: global_store_b32 v[6:7], v1, off offset:64
    dd 0xbfc50000    ; 0a670: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 0a674: s_wait_alu depctr_vm_vsrc(0)
    dd 0x500c0c84    ; 0a678: v_add_nc_u64_e32 v[6:7], 4, v[6:7]
    dd 0x4a0a0ac1    ; 0a67c: v_add_nc_u32_e32 v5, -1, v5
    dd 0xbf8704a1    ; 0a680: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x7c940a80    ; 0a684: v_cmp_eq_u32_e32 vcc_lo, 0, v5
    dd 0x8c01016a    ; 0a688: s_or_b32 s1, vcc_lo, s1
    dd 0x917e017e    ; 0a68c: s_and_not1_b32 exec_lo, exec_lo, s1
    dd 0xbfa6ffec    ; 0a690: s_cbranch_execnz 65516
    dd 0x8c7e007e    ; 0a694: s_or_b32 exec_lo, exec_lo, s0
    dd 0x7c981290    ; 0a698: v_cmp_gt_u32_e32 vcc_lo, 16, v9
    dd 0x8b7e6a7e    ; 0a69c: s_and_b32 exec_lo, exec_lo, vcc_lo
    dd 0xbfa50030    ; 0a6a0: s_cbranch_execz 48
    dd 0xcf210104, 0x000000c4, 0x11000905    ; 0a6a4: v_dual_mov_b32 v5, v4 :: v_dual_add_nc_u32 v17, -4, v9
    dd 0x7e0c0304    ; 0a6b0: v_mov_b32_e32 v6, v4
    dd 0x7c981090    ; 0a6b4: v_cmp_gt_u32_e32 vcc_lo, 16, v8
    dd 0xcf208104, 0x00000080, 0x01000007    ; 0a6b8: v_dual_mov_b32 v7, v4 :: v_dual_mov_b32 v1, 0
    dd 0xbe800080    ; 0a6c4: s_mov_b32 s0, 0
    dd 0xbf8704c9    ; 0a6c8: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_3) | instid1(SALU_CYCLE_1)
    dd 0xbe810000    ; 0a6cc: s_mov_b32 s1, s0
    dd 0x02001090    ; 0a6d0: v_cndmask_b32_e32 v0, 16, v8, vcc_lo
    dd 0xbe820000    ; 0a6d4: s_mov_b32 s2, s0
    dd 0xbe830000    ; 0a6d8: s_mov_b32 s3, s0
    dd 0x7e143a02    ; 0a6dc: v_mov_b64_e32 v[10:11], s[2:3]
    dd 0x7e103a00    ; 0a6e0: v_mov_b64_e32 v[8:9], s[0:1]
    dd 0xd6460000, 0x02310500    ; 0a6e4: v_lshl_add_u32 v0, v0, 2, 12
    dd 0xbf870091    ; 0a6ec: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x360000ff, 0x000000f0    ; 0a6f0: v_and_b32_e32 v0, 0xf0, v0
    dd 0xd6fa0000, 0x0401ff02, 0x000000d0    ; 0a6f8: v_mad_nc_u64_u32 v[0:1], v2, 0xd0, v[0:1]
    dd 0xbf870091    ; 0a704: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x5000003a    ; 0a708: v_add_nc_u64_e32 v[0:1], s[58:59], v[0:1]
    dd 0x500000ff, 0x00000050    ; 0a70c: v_add_nc_u64_e32 v[0:1], 0x50, v[0:1]
    dd 0xbf880f9f    ; 0a714: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850002    ; 0a718: s_clause 0x2
    dd 0xee07407c, 0x02000000, 0xffffc000    ; 0a71c: global_store_b128 v[0:1], v[4:7], off offset:-64
    dd 0xee07407c, 0x04000000, 0x00000000    ; 0a728: global_store_b128 v[0:1], v[8:11], off
    dd 0xee07407c, 0x04000000, 0x00004000    ; 0a734: global_store_b128 v[0:1], v[8:11], off offset:64
    dd 0xbfc50000    ; 0a740: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 0a744: s_wait_alu depctr_vm_vsrc(0)
    dd 0x50000090    ; 0a748: v_add_nc_u64_e32 v[0:1], 16, v[0:1]
    dd 0x4a222284    ; 0a74c: v_add_nc_u32_e32 v17, 4, v17
    dd 0xbf8704a1    ; 0a750: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x7c92228b    ; 0a754: v_cmp_lt_u32_e32 vcc_lo, 11, v17
    dd 0x8c00006a    ; 0a758: s_or_b32 s0, vcc_lo, s0
    dd 0x917e007e    ; 0a75c: s_and_not1_b32 exec_lo, exec_lo, s0
    dd 0xbfa6ffec    ; 0a760: s_cbranch_execnz 65516
    dd 0x8c7e047e    ; 0a764: s_or_b32 exec_lo, exec_lo, s4
    dd 0xbf88ff83    ; 0a768: s_wait_alu depctr_vm_vsrc(0)
    dd 0x30042082    ; 0a76c: v_lshlrev_b32_e32 v2, 2, v16
    dd 0xbf870001    ; 0a770: s_delay_alu instid0(VALU_DEP_1)
    dd 0x5000050c    ; 0a774: v_add_nc_u64_e32 v[0:1], v[12:13], v[2:3]
    dd 0xbf880f9f    ; 0a778: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850002    ; 0a77c: s_clause 0x2
    dd 0xee06807c, 0x02000000, 0x00001000    ; 0a780: global_store_b32 v[0:1], v4, off offset:16
    dd 0xee06807c, 0x07800000, 0x00005000    ; 0a78c: global_store_b32 v[0:1], v15, off offset:80
    dd 0xee06807c, 0x07000000, 0x00009000    ; 0a798: global_store_b32 v[0:1], v14, off offset:144
    dd 0xbfb60003    ; 0a7a4: s_sendmsg sendmsg(MSG_DEALLOC_VGPRS)
    dd 0xbfb00000    ; 0a7a8: s_endpgm
    dd 0xbe804ec1    ; 0a7ac: s_barrier_signal -1
    dd 0xbf94ffff    ; 0a7b0: s_barrier_wait 0xffff
    dd 0xbe92007e    ; 0a7b4: s_mov_b32 s18, exec_lo
    dd 0x7d880048    ; 0a7b8: v_cmpx_gt_i32_e32 s72, v0
    dd 0xbfa50635    ; 0a7bc: s_cbranch_execz 1589
    dd 0xbf88ff83    ; 0a7c0: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf408022, 0x00000080, 0x10000002    ; 0a7c4: v_dual_add_nc_u32 v2, s34, v0 :: v_dual_mov_b32 v16, 0
    dd 0x7e220280    ; 0a7d0: v_mov_b32_e32 v17, 0
    dd 0xbe950080    ; 0a7d4: s_mov_b32 s21, 0
    dd 0xbf870002    ; 0a7d8: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd6fa000e, 0x02007b02    ; 0a7dc: v_mad_nc_u64_u32 v[14:15], v2, s61, 0
    dd 0xbe940015    ; 0a7e4: s_mov_b32 s20, s21
    dd 0xbe960015    ; 0a7e8: s_mov_b32 s22, s21
    dd 0xbe970015    ; 0a7ec: s_mov_b32 s23, s21
    dd 0xbe980015    ; 0a7f0: s_mov_b32 s24, s21
    dd 0xbe990015    ; 0a7f4: s_mov_b32 s25, s21
    dd 0x3410049f    ; 0a7f8: v_ashrrev_i32_e32 v8, 31, v2
    dd 0x7e043a14    ; 0a7fc: v_mov_b64_e32 v[2:3], s[20:21]
    dd 0x7e083a16    ; 0a800: v_mov_b64_e32 v[4:5], s[22:23]
    dd 0x7e0c3a18    ; 0a804: v_mov_b64_e32 v[6:7], s[24:25]
    dd 0xbf870114    ; 0a808: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd635000f, 0x043c7b08    ; 0a80c: v_mad_u32 v15, v8, s61, v15
    dd 0x7e183b06    ; 0a814: v_mov_b64_e32 v[12:13], v[6:7]
    dd 0xbf870224    ; 0a818: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0x7e143b04    ; 0a81c: v_mov_b64_e32 v[10:11], v[4:5]
    dd 0x7e103b02    ; 0a820: v_mov_b64_e32 v[8:9], v[2:3]
    dd 0xd652000e, 0x00c9050e    ; 0a824: v_lshl_add_u64 v[14:15], v[14:15], 2, s[50:51]
    dd 0xbfa0002a    ; 0a82c: s_branch 42
    dd 0x8c7e167e    ; 0a830: s_or_b32 exec_lo, exec_lo, s22
    dd 0xd5010014, 0x01a90280    ; 0a834: v_cndmask_b32_e64 v20, 0, 1, vcc_lo
    dd 0x7c942685    ; 0a83c: v_cmp_eq_u32_e32 vcc_lo, 5, v19
    dd 0xd44a0001, 0x02022684    ; 0a840: v_cmp_eq_u32_e64 s1, 4, v19
    dd 0xd44a0002, 0x02022683    ; 0a848: v_cmp_eq_u32_e64 s2, 3, v19
    dd 0xd44a0003, 0x02022682    ; 0a850: v_cmp_eq_u32_e64 s3, 2, v19
    dd 0xd44a0004, 0x02022681    ; 0a858: v_cmp_eq_u32_e64 s4, 1, v19
    dd 0xd44a0005, 0x02022680    ; 0a860: v_cmp_eq_u32_e64 s5, 0, v19
    dd 0x4a262911    ; 0a868: v_add_nc_u32_e32 v19, v17, v20
    dd 0xcf24910d, 0x6a12010c, 0x0c01120d    ; 0a86c: v_dual_cndmask_b32 v13, v13, v18, vcc_lo :: v_dual_cndmask_b32 v12, v12, v18, s1
    dd 0xcf24910b, 0x0212010a, 0x0a03120b    ; 0a878: v_dual_cndmask_b32 v11, v11, v18, s2 :: v_dual_cndmask_b32 v10, v10, v18, s3
    dd 0xbf870004    ; 0a884: s_delay_alu instid0(VALU_DEP_4)
    dd 0xcf249109, 0x04120108, 0x08051209    ; 0a888: v_dual_cndmask_b32 v9, v9, v18, s4 :: v_dual_cndmask_b32 v8, v8, v18, s5
    dd 0xd5010007, 0x01a82907    ; 0a894: v_cndmask_b32_e64 v7, v7, s20, vcc_lo
    dd 0xd5010006, 0x00042906    ; 0a89c: v_cndmask_b32_e64 v6, v6, s20, s1
    dd 0xd5010005, 0x00082905    ; 0a8a4: v_cndmask_b32_e64 v5, v5, s20, s2
    dd 0xd5010004, 0x000c2904    ; 0a8ac: v_cndmask_b32_e64 v4, v4, s20, s3
    dd 0xd5010003, 0x00102903    ; 0a8b4: v_cndmask_b32_e64 v3, v3, s20, s4
    dd 0xd5010002, 0x00142902    ; 0a8bc: v_cndmask_b32_e64 v2, v2, s20, s5
    dd 0x8c7e137e    ; 0a8c4: s_or_b32 exec_lo, exec_lo, s19
    dd 0x81148114    ; 0a8c8: s_add_co_i32 s20, s20, 1
    dd 0x7e220313    ; 0a8cc: v_mov_b32_e32 v17, v19
    dd 0xbf073d14    ; 0a8d0: s_cmp_lg_u32 s20, s61
    dd 0xbfa10545    ; 0a8d4: s_cbranch_scc0 1349
    dd 0xbf870001    ; 0a8d8: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7c9a223e    ; 0a8dc: v_cmp_ne_u32_e32 vcc_lo, s62, v17
    dd 0x4a2422c1    ; 0a8e0: v_add_nc_u32_e32 v18, -1, v17
    dd 0x84828214    ; 0a8e4: s_lshl_b64 s[2:3], s[20:21], 2
    dd 0x7e26023e    ; 0a8e8: v_mov_b32_e32 v19, s62
    dd 0xbf88ff83    ; 0a8ec: s_wait_alu depctr_vm_vsrc(0)
    dd 0x50281c02    ; 0a8f0: v_add_nc_u64_e32 v[20:21], s[2:3], v[14:15]
    dd 0xa9820230    ; 0a8f4: s_add_nc_u64 s[2:3], s[48:49], s[2:3]
    dd 0xd44a0001, 0x02022481    ; 0a8f8: v_cmp_eq_u32_e64 s1, 1, v18
    dd 0xbf887f9f    ; 0a900: s_wait_alu depctr_va_vdst(7)
    dd 0xee050002, 0x00000016, 0x00000010    ; 0a904: global_load_b32 v22, v16, s[2:3]
    dd 0xbfc50000    ; 0a910: s_wait_xcnt 0x0
    dd 0xd44a0002, 0x02022482    ; 0a914: v_cmp_eq_u32_e64 s2, 2, v18
    dd 0xd44a0003, 0x02022483    ; 0a91c: v_cmp_eq_u32_e64 s3, 3, v18
    dd 0xbf883f9f    ; 0a924: s_wait_alu depctr_va_vdst(3)
    dd 0xee05007c, 0x00000014, 0x00000014    ; 0a928: global_load_b32 v20, v[20:21], off
    dd 0xd44a0004, 0x02022484    ; 0a934: v_cmp_eq_u32_e64 s4, 4, v18
    dd 0xd44a0005, 0x02022485    ; 0a93c: v_cmp_eq_u32_e64 s5, 5, v18
    dd 0xd5010012, 0x00061308    ; 0a944: v_cndmask_b32_e64 v18, v8, v9, s1
    dd 0xbf870091    ; 0a94c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010012, 0x000a1512    ; 0a950: v_cndmask_b32_e64 v18, v18, v10, s2
    dd 0xd5010012, 0x000e1712    ; 0a958: v_cndmask_b32_e64 v18, v18, v11, s3
    dd 0xbf8700a1    ; 0a960: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd5010012, 0x00121912    ; 0a964: v_cndmask_b32_e64 v18, v18, v12, s4
    dd 0xbfc00000    ; 0a96c: s_wait_loadcnt 0x0
    dd 0xcf244112, 0x050d0114, 0x12001615    ; 0a970: v_dual_cndmask_b32 v21, v18, v13, s5 :: v_dual_add_f32 v18, v20, v22
    dd 0xbf8704a1    ; 0a97c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xd4140001, 0x02022b12    ; 0a980: v_cmp_gt_f32_e64 s1, v18, v21
    dd 0x8c01016a    ; 0a988: s_or_b32 s1, vcc_lo, s1
    dd 0xbe932001    ; 0a98c: s_and_saveexec_b32 s19, s1
    dd 0xbfa5ffcc    ; 0a990: s_cbranch_execz 65484
    dd 0x7c88223e    ; 0a994: v_cmp_gt_i32_e32 vcc_lo, s62, v17
    dd 0xd4430001, 0x0202223e    ; 0a998: v_cmp_le_i32_e64 s1, s62, v17
    dd 0xbf870091    ; 0a9a0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5227c13, 0x00062280    ; 0a9a4: v_subrev_co_ci_u32_e64 v19, null, 0, v17, s1
    dd 0xd4410001, 0x02022680    ; 0a9ac: v_cmp_lt_i32_e64 s1, 0, v19
    dd 0xbf88ff83    ; 0a9b4: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a2826c1    ; 0a9b8: v_add_nc_u32_e32 v20, -1, v19
    dd 0xbf870001    ; 0a9bc: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd44a0002, 0x02022881    ; 0a9c0: v_cmp_eq_u32_e64 s2, 1, v20
    dd 0xd44a0003, 0x02022882    ; 0a9c8: v_cmp_eq_u32_e64 s3, 2, v20
    dd 0xd44a0004, 0x02022883    ; 0a9d0: v_cmp_eq_u32_e64 s4, 3, v20
    dd 0xd44a0005, 0x02022884    ; 0a9d8: v_cmp_eq_u32_e64 s5, 4, v20
    dd 0xd44a0006, 0x02022885    ; 0a9e0: v_cmp_eq_u32_e64 s6, 5, v20
    dd 0xd5010014, 0x000a1308    ; 0a9e8: v_cndmask_b32_e64 v20, v8, v9, s2
    dd 0xbf870091    ; 0a9f0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010014, 0x000e1514    ; 0a9f4: v_cndmask_b32_e64 v20, v20, v10, s3
    dd 0xd5010014, 0x00121714    ; 0a9fc: v_cndmask_b32_e64 v20, v20, v11, s4
    dd 0xbf870091    ; 0aa04: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010014, 0x00161914    ; 0aa08: v_cndmask_b32_e64 v20, v20, v12, s5
    dd 0xd5010014, 0x001a1b14    ; 0aa10: v_cndmask_b32_e64 v20, v20, v13, s6
    dd 0xbf8704a1    ; 0aa18: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xd4140002, 0x02022912    ; 0aa1c: v_cmp_gt_f32_e64 s2, v18, v20
    dd 0x8b010201    ; 0aa24: s_and_b32 s1, s1, s2
    dd 0xbe962001    ; 0aa28: s_and_saveexec_b32 s22, s1
    dd 0xbfa5ff80    ; 0aa2c: s_cbranch_execz 65408
    dd 0xbe970080    ; 0aa30: s_mov_b32 s23, 0
    dd 0x7e280313    ; 0aa34: v_mov_b32_e32 v20, v19
    dd 0xbf870001    ; 0aa38: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4a2628c1    ; 0aa3c: v_add_nc_u32_e32 v19, -1, v20
    dd 0xd44a0001, 0x02022885    ; 0aa40: v_cmp_eq_u32_e64 s1, 5, v20
    dd 0xd44a0002, 0x02022884    ; 0aa48: v_cmp_eq_u32_e64 s2, 4, v20
    dd 0xd44a0003, 0x02022883    ; 0aa50: v_cmp_eq_u32_e64 s3, 3, v20
    dd 0xd44a0004, 0x02022882    ; 0aa58: v_cmp_eq_u32_e64 s4, 2, v20
    dd 0xd44a0005, 0x02022881    ; 0aa60: v_cmp_eq_u32_e64 s5, 1, v20
    dd 0xd44a0006, 0x02022880    ; 0aa68: v_cmp_eq_u32_e64 s6, 0, v20
    dd 0xd44c0007, 0x02022882    ; 0aa70: v_cmp_gt_u32_e64 s7, 2, v20
    dd 0x4a2828c2    ; 0aa78: v_add_nc_u32_e32 v20, -2, v20
    dd 0xd44a0008, 0x02022681    ; 0aa7c: v_cmp_eq_u32_e64 s8, 1, v19
    dd 0xd44a0009, 0x02022682    ; 0aa84: v_cmp_eq_u32_e64 s9, 2, v19
    dd 0xd44a000a, 0x02022683    ; 0aa8c: v_cmp_eq_u32_e64 s10, 3, v19
    dd 0xd44a000b, 0x02022684    ; 0aa94: v_cmp_eq_u32_e64 s11, 4, v19
    dd 0xd44a000c, 0x02022685    ; 0aa9c: v_cmp_eq_u32_e64 s12, 5, v19
    dd 0xd44a000d, 0x02022881    ; 0aaa4: v_cmp_eq_u32_e64 s13, 1, v20
    dd 0xd44a000e, 0x02022882    ; 0aaac: v_cmp_eq_u32_e64 s14, 2, v20
    dd 0xd44a000f, 0x02022883    ; 0aab4: v_cmp_eq_u32_e64 s15, 3, v20
    dd 0xd44a0010, 0x02022884    ; 0aabc: v_cmp_eq_u32_e64 s16, 4, v20
    dd 0xd44a0011, 0x02022885    ; 0aac4: v_cmp_eq_u32_e64 s17, 5, v20
    dd 0xcf249108, 0x08090102, 0x15080314    ; 0aacc: v_dual_cndmask_b32 v20, v8, v9, s8 :: v_dual_cndmask_b32 v21, v2, v3, s8
    dd 0xbf870091    ; 0aad8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf249114, 0x090a0115, 0x15090414    ; 0aadc: v_dual_cndmask_b32 v20, v20, v10, s9 :: v_dual_cndmask_b32 v21, v21, v4, s9
    dd 0xcf249114, 0x0a0b0115, 0x150a0514    ; 0aae8: v_dual_cndmask_b32 v20, v20, v11, s10 :: v_dual_cndmask_b32 v21, v21, v5, s10
    dd 0xbf870091    ; 0aaf4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf249114, 0x0b0c0115, 0x150b0614    ; 0aaf8: v_dual_cndmask_b32 v20, v20, v12, s11 :: v_dual_cndmask_b32 v21, v21, v6, s11
    dd 0xcf249114, 0x0c0d0115, 0x150c0714    ; 0ab04: v_dual_cndmask_b32 v20, v20, v13, s12 :: v_dual_cndmask_b32 v21, v21, v7, s12
    dd 0xbf870231    ; 0ab10: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_4)
    dd 0xcf24910d, 0x0114010c, 0x0c02140d    ; 0ab14: v_dual_cndmask_b32 v13, v13, v20, s1 :: v_dual_cndmask_b32 v12, v12, v20, s2
    dd 0xcf24910b, 0x0314010a, 0x0a04140b    ; 0ab20: v_dual_cndmask_b32 v11, v11, v20, s3 :: v_dual_cndmask_b32 v10, v10, v20, s4
    dd 0xcf249109, 0x05140108, 0x08061409    ; 0ab2c: v_dual_cndmask_b32 v9, v9, v20, s5 :: v_dual_cndmask_b32 v8, v8, v20, s6
    dd 0xcf249107, 0x01150106, 0x06021507    ; 0ab38: v_dual_cndmask_b32 v7, v7, v21, s1 :: v_dual_cndmask_b32 v6, v6, v21, s2
    dd 0xcf249105, 0x03150104, 0x04041505    ; 0ab44: v_dual_cndmask_b32 v5, v5, v21, s3 :: v_dual_cndmask_b32 v4, v4, v21, s4
    dd 0xcf249103, 0x05150102, 0x02061503    ; 0ab50: v_dual_cndmask_b32 v3, v3, v21, s5 :: v_dual_cndmask_b32 v2, v2, v21, s6
    dd 0xbf870094    ; 0ab5c: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010014, 0x00361308    ; 0ab60: v_cndmask_b32_e64 v20, v8, v9, s13
    dd 0xd5010014, 0x003a1514    ; 0ab68: v_cndmask_b32_e64 v20, v20, v10, s14
    dd 0xbf870091    ; 0ab70: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010014, 0x003e1714    ; 0ab74: v_cndmask_b32_e64 v20, v20, v11, s15
    dd 0xd5010014, 0x00421914    ; 0ab7c: v_cndmask_b32_e64 v20, v20, v12, s16
    dd 0xbf870091    ; 0ab84: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010014, 0x00461b14    ; 0ab88: v_cndmask_b32_e64 v20, v20, v13, s17
    dd 0xd41b0001, 0x02022912    ; 0ab90: v_cmp_ngt_f32_e64 s1, v18, v20
    dd 0x8c010107    ; 0ab98: s_or_b32 s1, s7, s1
    dd 0xbf870499    ; 0ab9c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8b01017e    ; 0aba0: s_and_b32 s1, exec_lo, s1
    dd 0x8c171701    ; 0aba4: s_or_b32 s23, s1, s23
    dd 0xbf870009    ; 0aba8: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x917e177e    ; 0abac: s_and_not1_b32 exec_lo, exec_lo, s23
    dd 0xbfa6ffa0    ; 0abb0: s_cbranch_execnz 65440
    dd 0x8c7e177e    ; 0abb4: s_or_b32 exec_lo, exec_lo, s23
    dd 0xbfa0ff1d    ; 0abb8: s_branch 65309
    dd 0xbe832000    ; 0abbc: s_and_saveexec_b32 s3, s0
    dd 0xbfa50020    ; 0abc0: s_cbranch_execz 32
    dd 0xbf88ff83    ; 0abc4: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd71f0001, 0x0201007e    ; 0abc8: v_mbcnt_lo_u32_b32 v1, exec_lo, 0
    dd 0xbe86007e    ; 0abd0: s_mov_b32 s6, exec_lo
    dd 0xbe85007e    ; 0abd4: s_mov_b32 s5, exec_lo
    dd 0xbf870001    ; 0abd8: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d940280    ; 0abdc: v_cmpx_eq_u32_e32 0, v1
    dd 0xbfa50008    ; 0abe0: s_cbranch_execz 8
    dd 0x7e040280    ; 0abe4: v_mov_b32_e32 v2, 0
    dd 0xbe861806    ; 0abe8: s_bcnt1_i32_b32 s6, s6
    dd 0xbf870009    ; 0abec: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x7e060206    ; 0abf0: v_mov_b32_e32 v3, s6
    dd 0xbf880f9f    ; 0abf4: s_wait_alu depctr_va_vdst(0)
    dd 0xee0d4034, 0x01980002, 0x00000002    ; 0abf8: global_atomic_add_u32 v2, v2, v3, s[52:53] th:TH_ATOMIC_RETURN scope:SCOPE_DEV
    dd 0xbfc50000    ; 0ac04: s_wait_xcnt 0x0
    dd 0x8c7e057e    ; 0ac08: s_or_b32 exec_lo, exec_lo, s5
    dd 0xbfc00000    ; 0ac0c: s_wait_loadcnt 0x0
    dd 0x7e0a0502    ; 0ac10: v_readfirstlane_b32 s5, v2
    dd 0xbf88ff83    ; 0ac14: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e0402ff, 0x0004b400    ; 0ac18: v_mov_b32_e32 v2, 0x4b400
    dd 0x8106c102    ; 0ac20: s_add_co_i32 s6, s2, -1
    dd 0x4a020205    ; 0ac24: v_add_nc_u32_e32 v1, s5, v1
    dd 0xbf870001    ; 0ac28: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7c940206    ; 0ac2c: v_cmp_eq_u32_e32 vcc_lo, s6, v1
    dd 0xd5010001, 0x01a90280    ; 0ac30: v_cndmask_b32_e64 v1, 0, 1, vcc_lo
    dd 0xbf880f9f    ; 0ac38: s_wait_alu depctr_va_vdst(0)
    dd 0xd8340000, 0x00000102    ; 0ac3c: ds_store_b32 v2, v1
    dd 0x8c7e037e    ; 0ac44: s_or_b32 exec_lo, exec_lo, s3
    dd 0xbfc90000    ; 0ac48: s_wait_storecnt_dscnt 0x0
    dd 0xbe804ec1    ; 0ac4c: s_barrier_signal -1
    dd 0xbf88ff83    ; 0ac50: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e0202ff, 0x0004b400    ; 0ac54: v_mov_b32_e32 v1, 0x4b400
    dd 0xbf94ffff    ; 0ac5c: s_barrier_wait 0xffff
    dd 0xbf880f9f    ; 0ac60: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d80000, 0x01000001    ; 0ac64: ds_load_b32 v1, v1
    dd 0xbfc60000    ; 0ac6c: s_wait_dscnt 0x0
    dd 0x7c940280    ; 0ac70: v_cmp_eq_u32_e32 vcc_lo, 0, v1
    dd 0xbfa3f873    ; 0ac74: s_cbranch_vccz 63603
    dd 0xbfa006b7    ; 0ac78: s_branch 1719
    dd 0xbe820080    ; 0ac7c: s_mov_b32 s2, 0
    dd 0xbe832000    ; 0ac80: s_and_saveexec_b32 s3, s0
    dd 0xbfa5057d    ; 0ac84: s_cbranch_execz 1405
    dd 0xbf88ff83    ; 0ac88: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e020280    ; 0ac8c: v_mov_b32_e32 v1, 0
    dd 0xbf04813d    ; 0ac90: s_cmp_lt_i32 s61, 1
    dd 0xbfa20012    ; 0ac94: s_cbranch_scc1 18
    dd 0xbe8400ff, 0x00013700    ; 0ac98: s_mov_b32 s4, 0x13700
    dd 0xbe85003d    ; 0aca0: s_mov_b32 s5, s61
    dd 0xbf870009    ; 0aca4: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8105c105    ; 0aca8: s_add_co_i32 s5, s5, -1
    dd 0xbfc00000    ; 0acac: s_wait_loadcnt 0x0
    dd 0x7e040204    ; 0acb0: v_mov_b32_e32 v2, s4
    dd 0x81048204    ; 0acb4: s_add_co_i32 s4, s4, 2
    dd 0xbf068005    ; 0acb8: s_cmp_eq_u32 s5, 0
    dd 0xbf880f9f    ; 0acbc: s_wait_alu depctr_va_vdst(0)
    dd 0xd8f00000, 0x03000002    ; 0acc0: ds_load_u16 v3, v2
    dd 0xd87c0300, 0x00000102    ; 0acc8: ds_store_b16 v2, v1 offset:768
    dd 0xbfc60001    ; 0acd0: s_wait_dscnt 0x1
    dd 0xbf88ff83    ; 0acd4: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a020701    ; 0acd8: v_add_nc_u32_e32 v1, v1, v3
    dd 0xbfa1fff1    ; 0acdc: s_cbranch_scc0 65521
    dd 0x8b077e0c    ; 0ace0: s_and_b32 s7, s12, exec_lo
    dd 0x8c7e037e    ; 0ace4: s_or_b32 exec_lo, exec_lo, s3
    dd 0xbfa0fd01    ; 0ace8: s_branch 64769
    dd 0x8b6a037e    ; 0acec: s_and_b32 vcc_lo, exec_lo, s3
    dd 0xbfa40691    ; 0acf0: s_cbranch_vccnz 1681
    dd 0xbf04ff1a, 0x00000101    ; 0acf4: s_cmp_lt_i32 s26, 0x101
    dd 0x960d3c3e    ; 0acfc: s_mul_i32 s13, s62, s60
    dd 0x96063d21    ; 0ad00: s_mul_i32 s6, s33, s61
    dd 0xbe870080    ; 0ad04: s_mov_b32 s7, 0
    dd 0xbe81653e    ; 0ad08: s_cvt_f32_u32 s1, s62
    dd 0x980c80c1    ; 0ad0c: s_cselect_b32 s12, -1, 0
    dd 0xbf0aff02, 0x000001c9    ; 0ad10: s_cmp_lt_u32 s2, 0x1c9
    dd 0xbf870009    ; 0ad18: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xd6840001, 0x02010001    ; 0ad1c: v_s_rcp_f32 s1, s1
    dd 0x980e80c1    ; 0ad24: s_cselect_b32 s14, -1, 0
    dd 0xbf04ff0d, 0x00000601    ; 0ad28: s_cmp_lt_i32 s13, 0x601
    dd 0x980f80c1    ; 0ad30: s_cselect_b32 s15, -1, 0
    dd 0x84828206    ; 0ad34: s_lshl_b64 s[2:3], s[6:7], 2
    dd 0x8106ff3e, 0x0001ffff    ; 0ad38: s_add_co_i32 s6, s62, 0x1ffff
    dd 0x81873e80    ; 0ad40: s_sub_co_i32 s7, 0, s62
    dd 0x8b0c0f0c    ; 0ad44: s_and_b32 s12, s12, s15
    dd 0xa98a020a    ; 0ad48: s_add_nc_u64 s[10:11], s[10:11], s[2:3]
    dd 0x8b0e0e0c    ; 0ad4c: s_and_b32 s14, s12, s14
    dd 0xa201ff01, 0x4f7ffffe    ; 0ad50: s_mul_f32 s1, s1, 0x4f7ffffe
    dd 0xbf87059b    ; 0ad58: s_delay_alu instid0(SALU_CYCLE_3) | instskip(NEXT) | instid1(SALU_CYCLE_3)
    dd 0xbe816701    ; 0ad5c: s_cvt_u32_f32 s1, s1
    dd 0x96070107    ; 0ad60: s_mul_i32 s7, s7, s1
    dd 0xbf870499    ; 0ad64: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x96870701    ; 0ad68: s_mul_hi_u32 s7, s1, s7
    dd 0x81010701    ; 0ad6c: s_add_co_i32 s1, s1, s7
    dd 0xbf870499    ; 0ad70: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x96810106    ; 0ad74: s_mul_hi_u32 s1, s6, s1
    dd 0x96073e01    ; 0ad78: s_mul_i32 s7, s1, s62
    dd 0x810c8101    ; 0ad7c: s_add_co_i32 s12, s1, 1
    dd 0x81860706    ; 0ad80: s_sub_co_i32 s6, s6, s7
    dd 0xbf870009    ; 0ad84: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x81873e06    ; 0ad88: s_sub_co_i32 s7, s6, s62
    dd 0xbf093e06    ; 0ad8c: s_cmp_ge_u32 s6, s62
    dd 0x9801010c    ; 0ad90: s_cselect_b32 s1, s12, s1
    dd 0x98060607    ; 0ad94: s_cselect_b32 s6, s7, s6
    dd 0x81078101    ; 0ad98: s_add_co_i32 s7, s1, 1
    dd 0xbf093e06    ; 0ad9c: s_cmp_ge_u32 s6, s62
    dd 0x980c0107    ; 0ada0: s_cselect_b32 s12, s7, s1
    dd 0x8b017e0e    ; 0ada4: s_and_b32 s1, s14, exec_lo
    dd 0xbfa10538    ; 0ada8: s_cbranch_scc0 1336
    dd 0xbf04810d    ; 0adac: s_cmp_lt_i32 s13, 1
    dd 0xbfa205fa    ; 0adb0: s_cbranch_scc1 1530
    dd 0xbf88ff83    ; 0adb4: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd72c0001, 0x0202000c    ; 0adb8: v_mul_lo_u32 v1, s12, v0
    dd 0x30040082    ; 0adc0: v_lshlrev_b32_e32 v2, 2, v0
    dd 0xa9820232    ; 0adc4: s_add_nc_u64 s[2:3], s[50:51], s[2:3]
    dd 0x7e060280    ; 0adc8: v_mov_b32_e32 v3, 0
    dd 0x84068a0c    ; 0adcc: s_lshl_b32 s6, s12, 10
    dd 0x381000ff, 0x00000300    ; 0add0: v_or_b32_e32 v8, 0x300, v0
    dd 0xbe870080    ; 0add8: s_mov_b32 s7, 0
    dd 0x381200ff, 0x00000200    ; 0addc: v_or_b32_e32 v9, 0x200, v0
    dd 0x50080436    ; 0ade4: v_add_nc_u64_e32 v[4:5], s[54:55], v[2:3]
    dd 0x500c0438    ; 0ade8: v_add_nc_u64_e32 v[6:7], s[56:57], v[2:3]
    dd 0xd72c000a, 0x0202100c    ; 0adec: v_mul_lo_u32 v10, s12, v8
    dd 0xbe8e0080    ; 0adf4: s_mov_b32 s14, 0
    dd 0xd72c000b, 0x0202120c    ; 0adf8: v_mul_lo_u32 v11, s12, v9
    dd 0x381a00ff, 0x00000100    ; 0ae00: v_or_b32_e32 v13, 0x100, v0
    dd 0xa9820802    ; 0ae08: s_add_nc_u64 s[2:3], s[2:3], s[8:9]
    dd 0x7e180302    ; 0ae0c: v_mov_b32_e32 v12, v2
    dd 0x50100402    ; 0ae10: v_add_nc_u64_e32 v[8:9], s[2:3], v[2:3]
    dd 0xbf870003    ; 0ae14: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd72c000d, 0x02021a0c    ; 0ae18: v_mul_lo_u32 v13, s12, v13
    dd 0xbfa0000d    ; 0ae20: s_branch 13
    dd 0x8c7e017e    ; 0ae24: s_or_b32 exec_lo, exec_lo, s1
    dd 0x500808ff, 0x00001000    ; 0ae28: v_add_nc_u64_e32 v[4:5], 0x1000, v[4:5]
    dd 0x500c0cff, 0x00001000    ; 0ae30: v_add_nc_u64_e32 v[6:7], 0x1000, v[6:7]
    dd 0x501010ff, 0x00001000    ; 0ae38: v_add_nc_u64_e32 v[8:9], 0x1000, v[8:9]
    dd 0xb78e0400    ; 0ae40: s_addk_co_i32 s14, 0x400
    dd 0x81070607    ; 0ae44: s_add_co_i32 s7, s7, s6
    dd 0x4a1818ff, 0x00001000    ; 0ae48: v_add_nc_u32_e32 v12, 0x1000, v12
    dd 0xbf040d0e    ; 0ae50: s_cmp_lt_i32 s14, s13
    dd 0xbfa105d1    ; 0ae54: s_cbranch_scc0 1489
    dd 0xbf88ff83    ; 0ae58: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a32000e    ; 0ae5c: v_add_nc_u32_e32 v25, s14, v0
    dd 0xbf8701c1    ; 0ae60: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_3)
    dd 0xd4440003, 0x0202320d    ; 0ae64: v_cmp_gt_i32_e64 s3, s13, v25
    dd 0x4a2832ff, 0x00000100    ; 0ae6c: v_add_nc_u32_e32 v20, 0x100, v25
    dd 0x4a1e32ff, 0x00000200    ; 0ae74: v_add_nc_u32_e32 v15, 0x200, v25
    dd 0x4a1c32ff, 0x00000300    ; 0ae7c: v_add_nc_u32_e32 v14, 0x300, v25
    dd 0xd4440002, 0x0202280d    ; 0ae84: v_cmp_gt_i32_e64 s2, s13, v20
    dd 0xbf870193    ; 0ae8c: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd4440001, 0x02021e0d    ; 0ae90: v_cmp_gt_i32_e64 s1, s13, v15
    dd 0x7c881c0d    ; 0ae98: v_cmp_gt_i32_e32 vcc_lo, s13, v14
    dd 0xbfc00002    ; 0ae9c: s_wait_loadcnt 0x2
    dd 0xbf8700a3    ; 0aea0: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd5010002, 0x000a2880    ; 0aea4: v_cndmask_b32_e64 v2, 0, v20, s2
    dd 0xbfc00000    ; 0aeac: s_wait_loadcnt 0x0
    dd 0x3e200482    ; 0aeb0: v_lshlrev_b64_e32 v[16:17], 2, v[2:3]
    dd 0xd5010002, 0x00061e80    ; 0aeb4: v_cndmask_b32_e64 v2, 0, v15, s1
    dd 0xbf870191    ; 0aebc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x3e240482    ; 0aec0: v_lshlrev_b64_e32 v[18:19], 2, v[2:3]
    dd 0x50342036    ; 0aec4: v_add_nc_u64_e32 v[26:27], s[54:55], v[16:17]
    dd 0xbfc60002    ; 0aec8: s_wait_dscnt 0x2
    dd 0x5038200a    ; 0aecc: v_add_nc_u64_e32 v[28:29], s[10:11], v[16:17]
    dd 0x50202038    ; 0aed0: v_add_nc_u64_e32 v[16:17], s[56:57], v[16:17]
    dd 0x02041c80    ; 0aed4: v_cndmask_b32_e32 v2, 0, v14, vcc_lo
    dd 0x503c2436    ; 0aed8: v_add_nc_u64_e32 v[30:31], s[54:55], v[18:19]
    dd 0x5040240a    ; 0aedc: v_add_nc_u64_e32 v[32:33], s[10:11], v[18:19]
    dd 0x50442438    ; 0aee0: v_add_nc_u64_e32 v[34:35], s[56:57], v[18:19]
    dd 0xbf870004    ; 0aee4: s_delay_alu instid0(VALU_DEP_4)
    dd 0x3e480482    ; 0aee8: v_lshlrev_b64_e32 v[36:37], 2, v[2:3]
    dd 0xbf880f9f    ; 0aeec: s_wait_alu depctr_va_vdst(0)
    dd 0xee05007c, 0x00000016, 0x0000001a    ; 0aef0: global_load_b32 v22, v[26:27], off
    dd 0xee05007c, 0x00000017, 0x0000001c    ; 0aefc: global_load_b32 v23, v[28:29], off
    dd 0xee05007c, 0x00000018, 0x00000010    ; 0af08: global_load_b32 v24, v[16:17], off
    dd 0xee05007c, 0x00000012, 0x0000001e    ; 0af14: global_load_b32 v18, v[30:31], off
    dd 0xee05007c, 0x00000013, 0x00000020    ; 0af20: global_load_b32 v19, v[32:33], off
    dd 0xbfc50004    ; 0af2c: s_wait_xcnt 0x4
    dd 0xbf88ff93    ; 0af30: s_wait_alu depctr_vm_vsrc(4)
    dd 0x50344836    ; 0af34: v_add_nc_u64_e32 v[26:27], s[54:55], v[36:37]
    dd 0xbfc50003    ; 0af38: s_wait_xcnt 0x3
    dd 0xbf88ff8f    ; 0af3c: s_wait_alu depctr_vm_vsrc(3)
    dd 0x5038480a    ; 0af40: v_add_nc_u64_e32 v[28:29], s[10:11], v[36:37]
    dd 0xbfc50001    ; 0af44: s_wait_xcnt 0x1
    dd 0xbf88ff87    ; 0af48: s_wait_alu depctr_vm_vsrc(1)
    dd 0x503c4838    ; 0af4c: v_add_nc_u64_e32 v[30:31], s[56:57], v[36:37]
    dd 0xee05007c, 0x00000015, 0x00000022    ; 0af50: global_load_b32 v21, v[34:35], off
    dd 0xbf882f9f    ; 0af5c: s_wait_alu depctr_va_vdst(2)
    dd 0xee05007c, 0x00000002, 0x0000001a    ; 0af60: global_load_b32 v2, v[26:27], off
    dd 0xbf881f9f    ; 0af6c: s_wait_alu depctr_va_vdst(1)
    dd 0xee05007c, 0x00000010, 0x0000001c    ; 0af70: global_load_b32 v16, v[28:29], off
    dd 0xbf880f9f    ; 0af7c: s_wait_alu depctr_va_vdst(0)
    dd 0xee05007c, 0x00000011, 0x0000001e    ; 0af80: global_load_b32 v17, v[30:31], off
    dd 0xbfc50000    ; 0af8c: s_wait_xcnt 0x0
    dd 0xbe882003    ; 0af90: s_and_saveexec_b32 s8, s3
    dd 0xbfa5004b    ; 0af94: s_cbranch_execz 75
    dd 0xbf88ff8b    ; 0af98: s_wait_alu depctr_vm_vsrc(2)
    dd 0xee05007c, 0x0000001a, 0x00000004    ; 0af9c: global_load_b32 v26, v[4:5], off
    dd 0xee05007c, 0x0000001b, 0x00000006    ; 0afa8: global_load_b32 v27, v[6:7], off
    dd 0xbf88ff8f    ; 0afb4: s_wait_alu depctr_vm_vsrc(3)
    dd 0xee05007c, 0x0000001d, 0x00000008    ; 0afb8: global_load_b32 v29, v[8:9], off
    dd 0x4a380207    ; 0afc4: v_add_nc_u32_e32 v28, s7, v1
    dd 0xbfc00002    ; 0afc8: s_wait_loadcnt 0x2
    dd 0xbf88ff8f    ; 0afcc: s_wait_alu depctr_vm_vsrc(3)
    dd 0xbf870091    ; 0afd0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf551095, 0x001c0081, 0x1e001a1c    ; 0afd4: v_dual_lshrrev_b32 v28, 21, v28 :: v_dual_lshlrev_b32 v30, 1, v26
    dd 0xd60b001c, 0x0479ff1c, 0x00000300    ; 0afe0: v_mad_u32_u24 v28, v28, 0x300, v30
    dd 0x4a3c3cff, 0x00013400    ; 0afec: v_add_nc_u32_e32 v30, 0x13400, v30
    dd 0xbf881f9f    ; 0aff4: s_wait_alu depctr_va_vdst(1)
    dd 0xd8f07400, 0x1f00001c    ; 0aff8: ds_load_u16 v31, v28 offset:29696
    dd 0xbf880f9f    ; 0b000: s_wait_alu depctr_va_vdst(0)
    dd 0xd8f00600, 0x2000001e    ; 0b004: ds_load_u16 v32, v30 offset:1536
    dd 0xbf88ff83    ; 0b00c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd8f00000, 0x1c00001e    ; 0b010: ds_load_u16 v28, v30
    dd 0xbfc00001    ; 0b018: s_wait_loadcnt 0x1
    dd 0xd834e420, 0x00001b0c    ; 0b01c: ds_store_b32 v12, v27 offset:58400
    dd 0xbfc80003    ; 0b024: s_wait_loadcnt_dscnt 0x3
    dd 0xbf88ff83    ; 0b028: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a363f1d    ; 0b02c: v_add_nc_u32_e32 v27, v29, v31
    dd 0xbf8700a1    ; 0b030: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xcf552084, 0x001b008f, 0x21401b1d    ; 0b034: v_dual_lshrrev_b32 v29, 4, v27 :: v_dual_bitop2_b32 v33, 15, v27 bitop3:0x40
    dd 0xbfc60002    ; 0b040: s_wait_dscnt 0x2
    dd 0x4a3c411d    ; 0b044: v_add_nc_u32_e32 v30, v29, v32
    dd 0xbf870112    ; 0b048: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd44a0003, 0x02024280    ; 0b04c: v_cmp_eq_u32_e64 s3, 0, v33
    dd 0x303e3c85    ; 0b054: v_lshlrev_b32_e32 v31, 5, v30
    dd 0xbf870001    ; 0b058: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd6560020, 0x047d0321    ; 0b05c: v_lshl_or_b32 v32, v33, 1, v31
    dd 0xbf880f9f    ; 0b064: s_wait_alu depctr_va_vdst(0)
    dd 0xd87ca400, 0x00001920    ; 0b068: ds_store_b16 v32, v25 offset:41984
    dd 0xbfc50000    ; 0b070: s_wait_xcnt 0x0
    dd 0x8b7e037e    ; 0b074: s_and_b32 exec_lo, exec_lo, s3
    dd 0xbfa50012    ; 0b078: s_cbranch_execz 18
    dd 0xbf88ff83    ; 0b07c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd6350019, 0x047dff1e, 0xffffffe4    ; 0b080: v_mad_u32 v25, v30, 0xffffffe4, v31
    dd 0xbfc60002    ; 0b08c: s_wait_dscnt 0x2
    dd 0x7e38d71c    ; 0b090: v_cvt_u32_u16_e32 v28, v28.l
    dd 0xbf870091    ; 0b094: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf45408c, 0x001d011c, 0x1b001b1d    ; 0b098: v_dual_lshlrev_b32 v29, 12, v29 :: v_dual_sub_nc_u32 v27, v28, v27
    dd 0x26363690    ; 0b0a4: v_min_u32_e32 v27, 16, v27
    dd 0xbf870091    ; 0b0a8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x30363698    ; 0b0ac: v_lshlrev_b32_e32 v27, 24, v27
    dd 0xd658001a, 0x046a371d    ; 0b0b0: v_or3_b32 v26, v29, v27, v26
    dd 0xbf880f9f    ; 0b0b8: s_wait_alu depctr_va_vdst(0)
    dd 0xd834dd00, 0x00001a19    ; 0b0bc: ds_store_b32 v25, v26 offset:56576
    dd 0x8c7e087e    ; 0b0c4: s_or_b32 exec_lo, exec_lo, s8
    dd 0xbe832002    ; 0b0c8: s_and_saveexec_b32 s3, s2
    dd 0xbfa5003f    ; 0b0cc: s_cbranch_execz 63
    dd 0xbfc00008    ; 0b0d0: s_wait_loadcnt 0x8
    dd 0xbf88ff83    ; 0b0d4: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf411007, 0x000d0081, 0x1a001619    ; 0b0d8: v_dual_add_nc_u32 v25, s7, v13 :: v_dual_lshlrev_b32 v26, 1, v22
    dd 0xbe8200ff, 0x00013400    ; 0b0e4: s_mov_b32 s2, 0x13400
    dd 0xbf870481    ; 0b0ec: s_delay_alu instid0(VALU_DEP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf550095, 0x00190002, 0x1b001a19    ; 0b0f0: v_dual_lshrrev_b32 v25, 21, v25 :: v_dual_add_nc_u32 v27, s2, v26
    dd 0xbf870001    ; 0b0fc: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd60b001a, 0x0469ff19, 0x00000300    ; 0b100: v_mad_u32_u24 v26, v25, 0x300, v26
    dd 0xbf880f9f    ; 0b10c: s_wait_alu depctr_va_vdst(0)
    dd 0xd8f00000, 0x1900001b    ; 0b110: ds_load_u16 v25, v27
    dd 0xbf88ff83    ; 0b118: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd8f00600, 0x1b00001b    ; 0b11c: ds_load_u16 v27, v27 offset:1536
    dd 0xd8f07400, 0x1a00001a    ; 0b124: ds_load_u16 v26, v26 offset:29696
    dd 0xbfc00006    ; 0b12c: s_wait_loadcnt 0x6
    dd 0xd834e820, 0x0000180c    ; 0b130: ds_store_b32 v12, v24 offset:59424
    dd 0xbfc60001    ; 0b138: s_wait_dscnt 0x1
    dd 0x4a2e3517    ; 0b13c: v_add_nc_u32_e32 v23, v23, v26
    dd 0xbf88ff83    ; 0b140: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870091    ; 0b144: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf552084, 0x0017008f, 0x1c401718    ; 0b148: v_dual_lshrrev_b32 v24, 4, v23 :: v_dual_bitop2_b32 v28, 15, v23 bitop3:0x40
    dd 0x4a343718    ; 0b154: v_add_nc_u32_e32 v26, v24, v27
    dd 0xbf870112    ; 0b158: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd44a0002, 0x02023880    ; 0b15c: v_cmp_eq_u32_e64 s2, 0, v28
    dd 0x30363485    ; 0b164: v_lshlrev_b32_e32 v27, 5, v26
    dd 0xbf870001    ; 0b168: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd656001c, 0x046d031c    ; 0b16c: v_lshl_or_b32 v28, v28, 1, v27
    dd 0xbf880f9f    ; 0b174: s_wait_alu depctr_va_vdst(0)
    dd 0xd87ca400, 0x0000141c    ; 0b178: ds_store_b16 v28, v20 offset:41984
    dd 0x8b7e027e    ; 0b180: s_and_b32 exec_lo, exec_lo, s2
    dd 0xbfa50011    ; 0b184: s_cbranch_execz 17
    dd 0xbf88ff83    ; 0b188: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd6350014, 0x046dff1a, 0xffffffe4    ; 0b18c: v_mad_u32 v20, v26, 0xffffffe4, v27
    dd 0x7e32d719    ; 0b198: v_cvt_u32_u16_e32 v25, v25.l
    dd 0xbf870091    ; 0b19c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf45408c, 0x00180119, 0x17001718    ; 0b1a0: v_dual_lshlrev_b32 v24, 12, v24 :: v_dual_sub_nc_u32 v23, v25, v23
    dd 0x262e2e90    ; 0b1ac: v_min_u32_e32 v23, 16, v23
    dd 0xbf870091    ; 0b1b0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x302e2e98    ; 0b1b4: v_lshlrev_b32_e32 v23, 24, v23
    dd 0xd6580016, 0x045a2f18    ; 0b1b8: v_or3_b32 v22, v24, v23, v22
    dd 0xbf880f9f    ; 0b1c0: s_wait_alu depctr_va_vdst(0)
    dd 0xd834dd00, 0x00001614    ; 0b1c4: ds_store_b32 v20, v22 offset:56576
    dd 0x8c7e037e    ; 0b1cc: s_or_b32 exec_lo, exec_lo, s3
    dd 0xbe822001    ; 0b1d0: s_and_saveexec_b32 s2, s1
    dd 0xbfa5003f    ; 0b1d4: s_cbranch_execz 63
    dd 0xbfc00005    ; 0b1d8: s_wait_loadcnt 0x5
    dd 0xbf88ff83    ; 0b1dc: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf411007, 0x000b0081, 0x16001214    ; 0b1e0: v_dual_add_nc_u32 v20, s7, v11 :: v_dual_lshlrev_b32 v22, 1, v18
    dd 0xbe8100ff, 0x00013400    ; 0b1ec: s_mov_b32 s1, 0x13400
    dd 0xbf870481    ; 0b1f4: s_delay_alu instid0(VALU_DEP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf550095, 0x00140001, 0x17001614    ; 0b1f8: v_dual_lshrrev_b32 v20, 21, v20 :: v_dual_add_nc_u32 v23, s1, v22
    dd 0xbf870001    ; 0b204: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd60b0016, 0x0459ff14, 0x00000300    ; 0b208: v_mad_u32_u24 v22, v20, 0x300, v22
    dd 0xbf880f9f    ; 0b214: s_wait_alu depctr_va_vdst(0)
    dd 0xd8f00000, 0x14000017    ; 0b218: ds_load_u16 v20, v23
    dd 0xbf88ff83    ; 0b220: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd8f00600, 0x17000017    ; 0b224: ds_load_u16 v23, v23 offset:1536
    dd 0xd8f07400, 0x16000016    ; 0b22c: ds_load_u16 v22, v22 offset:29696
    dd 0xbfc00003    ; 0b234: s_wait_loadcnt 0x3
    dd 0xd834ec20, 0x0000150c    ; 0b238: ds_store_b32 v12, v21 offset:60448
    dd 0xbfc60001    ; 0b240: s_wait_dscnt 0x1
    dd 0x4a262d13    ; 0b244: v_add_nc_u32_e32 v19, v19, v22
    dd 0xbf88ff83    ; 0b248: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870091    ; 0b24c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf552084, 0x0013008f, 0x18401315    ; 0b250: v_dual_lshrrev_b32 v21, 4, v19 :: v_dual_bitop2_b32 v24, 15, v19 bitop3:0x40
    dd 0x4a2c2f15    ; 0b25c: v_add_nc_u32_e32 v22, v21, v23
    dd 0xbf870112    ; 0b260: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd44a0001, 0x02023080    ; 0b264: v_cmp_eq_u32_e64 s1, 0, v24
    dd 0x302e2c85    ; 0b26c: v_lshlrev_b32_e32 v23, 5, v22
    dd 0xbf870001    ; 0b270: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd6560018, 0x045d0318    ; 0b274: v_lshl_or_b32 v24, v24, 1, v23
    dd 0xbf880f9f    ; 0b27c: s_wait_alu depctr_va_vdst(0)
    dd 0xd87ca400, 0x00000f18    ; 0b280: ds_store_b16 v24, v15 offset:41984
    dd 0x8b7e017e    ; 0b288: s_and_b32 exec_lo, exec_lo, s1
    dd 0xbfa50011    ; 0b28c: s_cbranch_execz 17
    dd 0xbf88ff83    ; 0b290: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd635000f, 0x045dff16, 0xffffffe4    ; 0b294: v_mad_u32 v15, v22, 0xffffffe4, v23
    dd 0x7e28d714    ; 0b2a0: v_cvt_u32_u16_e32 v20, v20.l
    dd 0xbf870091    ; 0b2a4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf45408c, 0x00150114, 0x13001315    ; 0b2a8: v_dual_lshlrev_b32 v21, 12, v21 :: v_dual_sub_nc_u32 v19, v20, v19
    dd 0x26262690    ; 0b2b4: v_min_u32_e32 v19, 16, v19
    dd 0xbf870091    ; 0b2b8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x30262698    ; 0b2bc: v_lshlrev_b32_e32 v19, 24, v19
    dd 0xd6580012, 0x044a2715    ; 0b2c0: v_or3_b32 v18, v21, v19, v18
    dd 0xbf880f9f    ; 0b2c8: s_wait_alu depctr_va_vdst(0)
    dd 0xd834dd00, 0x0000120f    ; 0b2cc: ds_store_b32 v15, v18 offset:56576
    dd 0x8c7e027e    ; 0b2d4: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbe81206a    ; 0b2d8: s_and_saveexec_b32 s1, vcc_lo
    dd 0xbfa5fed1    ; 0b2dc: s_cbranch_execz 65233
    dd 0xbf88ff83    ; 0b2e0: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a1e1407    ; 0b2e4: v_add_nc_u32_e32 v15, s7, v10
    dd 0xbfc00002    ; 0b2e8: s_wait_loadcnt 0x2
    dd 0xbf870091    ; 0b2ec: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf455081, 0x00020095, 0x0f000f12    ; 0b2f0: v_dual_lshlrev_b32 v18, 1, v2 :: v_dual_lshrrev_b32 v15, 21, v15
    dd 0x4a2624ff, 0x00013400    ; 0b2fc: v_add_nc_u32_e32 v19, 0x13400, v18
    dd 0xbf870002    ; 0b304: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd60b0012, 0x0449ff0f, 0x00000300    ; 0b308: v_mad_u32_u24 v18, v15, 0x300, v18
    dd 0xbf880f9f    ; 0b314: s_wait_alu depctr_va_vdst(0)
    dd 0xd8f00000, 0x0f000013    ; 0b318: ds_load_u16 v15, v19
    dd 0xbf88ff83    ; 0b320: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd8f00600, 0x13000013    ; 0b324: ds_load_u16 v19, v19 offset:1536
    dd 0xd8f07400, 0x12000012    ; 0b32c: ds_load_u16 v18, v18 offset:29696
    dd 0xbfc00000    ; 0b334: s_wait_loadcnt 0x0
    dd 0xd834f020, 0x0000110c    ; 0b338: ds_store_b32 v12, v17 offset:61472
    dd 0xbfc60001    ; 0b340: s_wait_dscnt 0x1
    dd 0x4a202510    ; 0b344: v_add_nc_u32_e32 v16, v16, v18
    dd 0xbf88ff83    ; 0b348: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870091    ; 0b34c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf552084, 0x0010008f, 0x14401011    ; 0b350: v_dual_lshrrev_b32 v17, 4, v16 :: v_dual_bitop2_b32 v20, 15, v16 bitop3:0x40
    dd 0x4a242711    ; 0b35c: v_add_nc_u32_e32 v18, v17, v19
    dd 0xbf870112    ; 0b360: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x7c942880    ; 0b364: v_cmp_eq_u32_e32 vcc_lo, 0, v20
    dd 0x30262485    ; 0b368: v_lshlrev_b32_e32 v19, 5, v18
    dd 0xbf870001    ; 0b36c: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd6560014, 0x044d0314    ; 0b370: v_lshl_or_b32 v20, v20, 1, v19
    dd 0xbf880f9f    ; 0b378: s_wait_alu depctr_va_vdst(0)
    dd 0xd87ca400, 0x00000e14    ; 0b37c: ds_store_b16 v20, v14 offset:41984
    dd 0x8b7e6a7e    ; 0b384: s_and_b32 exec_lo, exec_lo, vcc_lo
    dd 0xbfa5fea6    ; 0b388: s_cbranch_execz 65190
    dd 0xbf88ff83    ; 0b38c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd635000e, 0x044dff12, 0xffffffe4    ; 0b390: v_mad_u32 v14, v18, 0xffffffe4, v19
    dd 0x7e1ed70f    ; 0b39c: v_cvt_u32_u16_e32 v15, v15.l
    dd 0xbf870091    ; 0b3a0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf45408c, 0x0011010f, 0x0f001011    ; 0b3a4: v_dual_lshlrev_b32 v17, 12, v17 :: v_dual_sub_nc_u32 v15, v15, v16
    dd 0x261e1e90    ; 0b3b0: v_min_u32_e32 v15, 16, v15
    dd 0xbf870091    ; 0b3b4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x301e1e98    ; 0b3b8: v_lshlrev_b32_e32 v15, 24, v15
    dd 0xd6580002, 0x040a1f11    ; 0b3bc: v_or3_b32 v2, v17, v15, v2
    dd 0xbf880f9f    ; 0b3c4: s_wait_alu depctr_va_vdst(0)
    dd 0xd834dd00, 0x0000020e    ; 0b3c8: ds_store_b32 v14, v2 offset:56576
    dd 0xbfa0fe94    ; 0b3d0: s_branch 65172
    dd 0xbe890080    ; 0b3d4: s_mov_b32 s9, 0
    dd 0xbe980080    ; 0b3d8: s_mov_b32 s24, 0
    dd 0xbe8a007e    ; 0b3dc: s_mov_b32 s10, exec_lo
    dd 0x7d886648    ; 0b3e0: v_cmpx_gt_i32_e32 s72, v51
    dd 0xbfa503a7    ; 0b3e4: s_cbranch_execz 935
    dd 0xbf88ff83    ; 0b3e8: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd6fa0002, 0x02007b0c    ; 0b3ec: v_mad_nc_u64_u32 v[2:3], v12, s61, 0
    dd 0xca220080, 0x05046a82    ; 0b3f4: v_dual_mov_b32 v5, 0 :: v_dual_lshlrev_b32 v4, 2, v53
    dd 0xd4440001, 0x02026848    ; 0b3fc: v_cmp_gt_i32_e64 s1, s72, v52
    dd 0xcf59209f, 0x000c00c0, 0x0d143506    ; 0b404: v_dual_ashrrev_i32 v6, 31, v12 :: v_dual_bitop2_b32 v13, 64, v53 bitop3:0x14
    dd 0xbf882f9f    ; 0b410: s_wait_alu depctr_va_vdst(2)
    dd 0xee05c030, 0x0000000e, 0x00000004    ; 0b414: global_load_b128 v[14:17], v4, s[48:49]
    dd 0xbfc50000    ; 0b420: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 0b424: s_wait_alu depctr_vm_vsrc(0)
    dd 0x50080832    ; 0b428: v_add_nc_u64_e32 v[4:5], s[50:51], v[4:5]
    dd 0xd5010007, 0x00066880    ; 0b42c: v_cndmask_b32_e64 v7, 0, v52, s1
    dd 0xd6350003, 0x040c7b06    ; 0b434: v_mad_u32 v3, v6, s61, v3
    dd 0xbf870112    ; 0b43c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x4a0c0e22    ; 0b440: v_add_nc_u32_e32 v6, s34, v7
    dd 0xd6520002, 0x04110502    ; 0b444: v_lshl_add_u64 v[2:3], v[2:3], 2, v[4:5]
    dd 0xbf870002    ; 0b44c: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd6fa000a, 0x02007b06    ; 0b450: v_mad_nc_u64_u32 v[10:11], v6, s61, 0
    dd 0x34240c9f    ; 0b458: v_ashrrev_i32_e32 v18, 31, v6
    dd 0xbf880f9f    ; 0b45c: s_wait_alu depctr_va_vdst(0)
    dd 0xee05c07c, 0x00000006, 0x00000002    ; 0b460: global_load_b128 v[6:9], v[2:3], off
    dd 0xd635000b, 0x042c7b12    ; 0b46c: v_mad_u32 v11, v18, s61, v11
    dd 0xbfc50000    ; 0b474: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 0b478: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870001    ; 0b47c: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd6520002, 0x0411050a    ; 0b480: v_lshl_add_u64 v[2:3], v[10:11], 2, v[4:5]
    dd 0xbf880f9f    ; 0b488: s_wait_alu depctr_va_vdst(0)
    dd 0xee05c07c, 0x00000002, 0x00000002    ; 0b48c: global_load_b128 v[2:5], v[2:3], off
    dd 0xbfc00001    ; 0b498: s_wait_loadcnt 0x1
    dd 0xc9081d06, 0x13141f07    ; 0b49c: v_dual_add_f32 v19, v6, v14 :: v_dual_add_f32 v20, v7, v15
    dd 0xcc29400a, 0x1a022108    ; 0b4a4: v_pk_add_f32 v[10:11], v[8:9], v[16:17]
    dd 0xbf870091    ; 0b4ac: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd62a0012, 0x042a2913    ; 0b4b0: v_max3_num_f32 v18, v19, v20, v10
    dd 0x2c2e1712    ; 0b4b8: v_max_num_f32_e32 v23, v18, v11
    dd 0xbf8701c1    ; 0b4bc: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_3)
    dd 0x7e2402fa, 0xff016117    ; 0b4c0: v_mov_b32_dpp v18, v23 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbfc00000    ; 0b4c8: s_wait_loadcnt 0x0
    dd 0xc9081d02, 0x0e0e1f03    ; 0b4cc: v_dual_add_f32 v14, v2, v14 :: v_dual_add_f32 v15, v3, v15
    dd 0xc9082104, 0x10102305    ; 0b4d4: v_dual_add_f32 v16, v4, v16 :: v_dual_add_f32 v17, v5, v17
    dd 0x2c2a2517    ; 0b4dc: v_max_num_f32_e32 v21, v23, v18
    dd 0xbf870112    ; 0b4e0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd62a0012, 0x04421f0e    ; 0b4e4: v_max3_num_f32 v18, v14, v15, v16
    dd 0x7e2c02fa, 0xff016215    ; 0b4ec: v_mov_b32_dpp v22, v21 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0b4f4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xca942312, 0x12142d15    ; 0b4f8: v_dual_max_num_f32 v18, v18, v17 :: v_dual_max_num_f32 v21, v21, v22
    dd 0x7e2c02fa, 0xff016112    ; 0b500: v_mov_b32_dpp v22, v18 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf870092    ; 0b508: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x7e3002fa, 0xff016415    ; 0b50c: v_mov_b32_dpp v24, v21 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xca942d12, 0x16143115    ; 0b514: v_dual_max_num_f32 v22, v18, v22 :: v_dual_max_num_f32 v21, v21, v24
    dd 0xbf870111    ; 0b51c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x7e3002fa, 0xff016216    ; 0b520: v_mov_b32_dpp v24, v22 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0x7e3202fa, 0xff016815    ; 0b528: v_mov_b32_dpp v25, v21 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0b530: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf28a116, 0x00180115, 0x18001916    ; 0b534: v_dual_max_num_f32 v22, v22, v24 :: v_dual_max_num_f32 v24, v21, v25
    dd 0x7e2a02fa, 0xff016416    ; 0b540: v_mov_b32_dpp v21, v22 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf881f9f    ; 0b548: s_wait_alu depctr_va_vdst(1)
    dd 0xdacc0000, 0x1900180d    ; 0b54c: ds_bpermute_b32 v25, v13, v24
    dd 0x2c2a2b16    ; 0b554: v_max_num_f32_e32 v21, v22, v21
    dd 0xbf870091    ; 0b558: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x7e2c02fa, 0xff016815    ; 0b55c: v_mov_b32_dpp v22, v21 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0x2c2a2d15    ; 0b564: v_max_num_f32_e32 v21, v21, v22
    dd 0xbf880f9f    ; 0b568: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x1600150d    ; 0b56c: ds_bpermute_b32 v22, v13, v21
    dd 0xbfc60001    ; 0b574: s_wait_dscnt 0x1
    dd 0xbf88ff83    ; 0b578: s_wait_alu depctr_vm_vsrc(0)
    dd 0x2c303318    ; 0b57c: v_max_num_f32_e32 v24, v24, v25
    dd 0xbf870001    ; 0b580: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd4120005, 0x02023117    ; 0b584: v_cmp_eq_f32_e64 s5, v23, v24
    dd 0xd4120004, 0x0202310b    ; 0b58c: v_cmp_eq_f32_e64 s4, v11, v24
    dd 0xd4120003, 0x0202310a    ; 0b594: v_cmp_eq_f32_e64 s3, v10, v24
    dd 0x7c243114    ; 0b59c: v_cmp_eq_f32_e32 vcc_lo, v20, v24
    dd 0xd41d0002, 0x02023113    ; 0b5a0: v_cmp_neq_f32_e64 s2, v19, v24
    dd 0xbe870805    ; 0b5a8: s_ctz_i32_b32 s7, s5
    dd 0xd5010017, 0x00110680    ; 0b5ac: v_cndmask_b32_e64 v23, 0, 3, s4
    dd 0xbf078005    ; 0b5b4: s_cmp_lg_u32 s5, 0
    dd 0x98068007    ; 0b5b8: s_cselect_b32 s6, s7, 0
    dd 0x8108c105    ; 0b5bc: s_add_co_i32 s8, s5, -1
    dd 0xbf8700a1    ; 0b5c0: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd5010017, 0x000d0517    ; 0b5c4: v_cndmask_b32_e64 v23, v23, 2, s3
    dd 0x8b080805    ; 0b5cc: s_and_b32 s8, s5, s8
    dd 0xd5010017, 0x01a90317    ; 0b5d0: v_cndmask_b32_e64 v23, v23, 1, vcc_lo
    dd 0xbf870091    ; 0b5d8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010017, 0x000a2e80    ; 0b5dc: v_cndmask_b32_e64 v23, 0, v23, s2
    dd 0x38306b17    ; 0b5e4: v_or_b32_e32 v24, v23, v53
    dd 0xbfa20696    ; 0b5e8: s_cbranch_scc1 1686
    dd 0xd5010019, 0x00121306    ; 0b5ec: v_cndmask_b32_e64 v25, v6, v9, s4
    dd 0xbf8701a2    ; 0b5f4: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xd760000d, 0x02000d18    ; 0b5f8: v_readlane_b32 s13, v24, s6
    dd 0xd44a0004, 0x02020206    ; 0b600: v_cmp_eq_u32_e64 s4, s6, v1
    dd 0xd5010018, 0x000e1119    ; 0b608: v_cndmask_b32_e64 v24, v25, v8, s3
    dd 0xbf870091    ; 0b610: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x02300f18    ; 0b614: v_cndmask_b32_e32 v24, v24, v7, vcc_lo
    dd 0xd5010018, 0x000a3106    ; 0b618: v_cndmask_b32_e64 v24, v6, v24, s2
    dd 0xbf870001    ; 0b620: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd760000b, 0x02000d18    ; 0b624: v_readlane_b32 s11, v24, s6
    dd 0xbe862004    ; 0b62c: s_and_saveexec_b32 s6, s4
    dd 0xbfa50014    ; 0b630: s_cbranch_execz 20
    dd 0xd44d0003, 0x02022e80    ; 0b634: v_cmp_ne_u32_e64 s3, 0, v23
    dd 0xd44d0004, 0x02022e83    ; 0b63c: v_cmp_ne_u32_e64 s4, 3, v23
    dd 0xd44d0005, 0x02022e82    ; 0b644: v_cmp_ne_u32_e64 s5, 2, v23
    dd 0x8b026a02    ; 0b64c: s_and_b32 s2, s2, vcc_lo
    dd 0xbf870009    ; 0b650: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xd5010014, 0x0009ff14, 0xff800000    ; 0b654: v_cndmask_b32_e64 v20, v20, 0xff800000, s2
    dd 0xd5010013, 0x000e26ff, 0xff800000    ; 0b660: v_cndmask_b32_e64 v19, 0xff800000, v19, s3
    dd 0xd501000b, 0x001216ff, 0xff800000    ; 0b66c: v_cndmask_b32_e64 v11, 0xff800000, v11, s4
    dd 0xd501000a, 0x001614ff, 0xff800000    ; 0b678: v_cndmask_b32_e64 v10, 0xff800000, v10, s5
    dd 0x8c7e067e    ; 0b684: s_or_b32 exec_lo, exec_lo, s6
    dd 0xbfc60000    ; 0b688: s_wait_dscnt 0x0
    dd 0x2c2a2d15    ; 0b68c: v_max_num_f32_e32 v21, v21, v22
    dd 0xbf870001    ; 0b690: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd4120005, 0x02022b12    ; 0b694: v_cmp_eq_f32_e64 s5, v18, v21
    dd 0xd4120004, 0x02022b11    ; 0b69c: v_cmp_eq_f32_e64 s4, v17, v21
    dd 0xd4120003, 0x02022b10    ; 0b6a4: v_cmp_eq_f32_e64 s3, v16, v21
    dd 0x7c242b0f    ; 0b6ac: v_cmp_eq_f32_e32 vcc_lo, v15, v21
    dd 0xd41d0002, 0x02022b0e    ; 0b6b0: v_cmp_neq_f32_e64 s2, v14, v21
    dd 0xbe870805    ; 0b6b8: s_ctz_i32_b32 s7, s5
    dd 0xd5010015, 0x00110680    ; 0b6bc: v_cndmask_b32_e64 v21, 0, 3, s4
    dd 0xbf078005    ; 0b6c4: s_cmp_lg_u32 s5, 0
    dd 0x98068007    ; 0b6c8: s_cselect_b32 s6, s7, 0
    dd 0x8108c105    ; 0b6cc: s_add_co_i32 s8, s5, -1
    dd 0xbf8700a1    ; 0b6d0: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd5010015, 0x000d0515    ; 0b6d4: v_cndmask_b32_e64 v21, v21, 2, s3
    dd 0x8b080805    ; 0b6dc: s_and_b32 s8, s5, s8
    dd 0xd5010015, 0x01a90315    ; 0b6e0: v_cndmask_b32_e64 v21, v21, 1, vcc_lo
    dd 0xbf870091    ; 0b6e8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010015, 0x000a2a80    ; 0b6ec: v_cndmask_b32_e64 v21, 0, v21, s2
    dd 0x382c6b15    ; 0b6f4: v_or_b32_e32 v22, v21, v53
    dd 0xbfa20678    ; 0b6f8: s_cbranch_scc1 1656
    dd 0xd5010017, 0x00120b02    ; 0b6fc: v_cndmask_b32_e64 v23, v2, v5, s4
    dd 0xbf8701a2    ; 0b704: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xd760000e, 0x02000d16    ; 0b708: v_readlane_b32 s14, v22, s6
    dd 0xd44a0004, 0x02020206    ; 0b710: v_cmp_eq_u32_e64 s4, s6, v1
    dd 0xd5010016, 0x000e0917    ; 0b718: v_cndmask_b32_e64 v22, v23, v4, s3
    dd 0xbf870091    ; 0b720: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x022c0716    ; 0b724: v_cndmask_b32_e32 v22, v22, v3, vcc_lo
    dd 0xd5010016, 0x000a2d02    ; 0b728: v_cndmask_b32_e64 v22, v2, v22, s2
    dd 0xbf870001    ; 0b730: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd760000c, 0x02000d16    ; 0b734: v_readlane_b32 s12, v22, s6
    dd 0xbe862004    ; 0b73c: s_and_saveexec_b32 s6, s4
    dd 0xbfa50018    ; 0b740: s_cbranch_execz 24
    dd 0xd44d0003, 0x02022a80    ; 0b744: v_cmp_ne_u32_e64 s3, 0, v21
    dd 0xd44d0004, 0x02022a82    ; 0b74c: v_cmp_ne_u32_e64 s4, 2, v21
    dd 0xd44d0005, 0x02022a83    ; 0b754: v_cmp_ne_u32_e64 s5, 3, v21
    dd 0x8b026a02    ; 0b75c: s_and_b32 s2, s2, vcc_lo
    dd 0xbf870149    ; 0b760: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_3) | instid1(VALU_DEP_2)
    dd 0xd501000f, 0x0009ff0f, 0xff800000    ; 0b764: v_cndmask_b32_e64 v15, v15, 0xff800000, s2
    dd 0xd501000e, 0x000e1cff, 0xff800000    ; 0b770: v_cndmask_b32_e64 v14, 0xff800000, v14, s3
    dd 0xd5010010, 0x001220ff, 0xff800000    ; 0b77c: v_cndmask_b32_e64 v16, 0xff800000, v16, s4
    dd 0xd5010011, 0x001622ff, 0xff800000    ; 0b788: v_cndmask_b32_e64 v17, 0xff800000, v17, s5
    dd 0xd62a0012, 0x04421f0e    ; 0b794: v_max3_num_f32 v18, v14, v15, v16
    dd 0xbf870001    ; 0b79c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x2c242312    ; 0b7a0: v_max_num_f32_e32 v18, v18, v17
    dd 0x8c7e067e    ; 0b7a4: s_or_b32 exec_lo, exec_lo, s6
    dd 0xbf870121    ; 0b7a8: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x7e2a02fa, 0xff016112    ; 0b7ac: v_mov_b32_dpp v21, v18 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xd62a0016, 0x042a2913    ; 0b7b4: v_max3_num_f32 v22, v19, v20, v10
    dd 0x2c2a2b12    ; 0b7bc: v_max_num_f32_e32 v21, v18, v21
    dd 0xbf870112    ; 0b7c0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x2c2e1716    ; 0b7c4: v_max_num_f32_e32 v23, v22, v11
    dd 0x7e2c02fa, 0xff016215    ; 0b7c8: v_mov_b32_dpp v22, v21 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870092    ; 0b7d0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x7e3002fa, 0xff016117    ; 0b7d4: v_mov_b32_dpp v24, v23 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xca942d15, 0x15163117    ; 0b7dc: v_dual_max_num_f32 v21, v21, v22 :: v_dual_max_num_f32 v22, v23, v24
    dd 0xbf870111    ; 0b7e4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x7e3002fa, 0xff016415    ; 0b7e8: v_mov_b32_dpp v24, v21 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0x7e3202fa, 0xff016216    ; 0b7f0: v_mov_b32_dpp v25, v22 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0b7f8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xca943115, 0x15163316    ; 0b7fc: v_dual_max_num_f32 v21, v21, v24 :: v_dual_max_num_f32 v22, v22, v25
    dd 0x7e3002fa, 0xff016815    ; 0b804: v_mov_b32_dpp v24, v21 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf870092    ; 0b80c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x7e3202fa, 0xff016416    ; 0b810: v_mov_b32_dpp v25, v22 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xca943115, 0x15183316    ; 0b818: v_dual_max_num_f32 v21, v21, v24 :: v_dual_max_num_f32 v24, v22, v25
    dd 0xbf880f9f    ; 0b820: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x1600150d    ; 0b824: ds_bpermute_b32 v22, v13, v21
    dd 0x7e3202fa, 0xff016818    ; 0b82c: v_mov_b32_dpp v25, v24 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf8700d1    ; 0b834: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_4) | instid1(VALU_DEP_1)
    dd 0x2c303318    ; 0b838: v_max_num_f32_e32 v24, v24, v25
    dd 0xbf880f9f    ; 0b83c: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x1900180d    ; 0b840: ds_bpermute_b32 v25, v13, v24
    dd 0xbfc60000    ; 0b848: s_wait_dscnt 0x0
    dd 0x2c303318    ; 0b84c: v_max_num_f32_e32 v24, v24, v25
    dd 0xd4120005, 0x02023117    ; 0b850: v_cmp_eq_f32_e64 s5, v23, v24
    dd 0xd4120004, 0x0202310b    ; 0b858: v_cmp_eq_f32_e64 s4, v11, v24
    dd 0xd4120003, 0x0202310a    ; 0b860: v_cmp_eq_f32_e64 s3, v10, v24
    dd 0x7c243114    ; 0b868: v_cmp_eq_f32_e32 vcc_lo, v20, v24
    dd 0xd41d0002, 0x02023113    ; 0b86c: v_cmp_neq_f32_e64 s2, v19, v24
    dd 0xbe870805    ; 0b874: s_ctz_i32_b32 s7, s5
    dd 0xd5010017, 0x00110680    ; 0b878: v_cndmask_b32_e64 v23, 0, 3, s4
    dd 0xbf078005    ; 0b880: s_cmp_lg_u32 s5, 0
    dd 0x98068007    ; 0b884: s_cselect_b32 s6, s7, 0
    dd 0x8108c105    ; 0b888: s_add_co_i32 s8, s5, -1
    dd 0xbf8700a1    ; 0b88c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd5010017, 0x000d0517    ; 0b890: v_cndmask_b32_e64 v23, v23, 2, s3
    dd 0x8b080805    ; 0b898: s_and_b32 s8, s5, s8
    dd 0xd5010017, 0x01a90317    ; 0b89c: v_cndmask_b32_e64 v23, v23, 1, vcc_lo
    dd 0xbf8700a1    ; 0b8a4: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd5010017, 0x000a2e80    ; 0b8a8: v_cndmask_b32_e64 v23, 0, v23, s2
    dd 0xbf88ff83    ; 0b8b0: s_wait_alu depctr_vm_vsrc(0)
    dd 0x38306b17    ; 0b8b4: v_or_b32_e32 v24, v23, v53
    dd 0xbfa2062e    ; 0b8b8: s_cbranch_scc1 1582
    dd 0xd5010019, 0x00121306    ; 0b8bc: v_cndmask_b32_e64 v25, v6, v9, s4
    dd 0xbf8701a2    ; 0b8c4: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xd7600011, 0x02000d18    ; 0b8c8: v_readlane_b32 s17, v24, s6
    dd 0xd44a0004, 0x02020206    ; 0b8d0: v_cmp_eq_u32_e64 s4, s6, v1
    dd 0xd5010018, 0x000e1119    ; 0b8d8: v_cndmask_b32_e64 v24, v25, v8, s3
    dd 0xbf870091    ; 0b8e0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x02300f18    ; 0b8e4: v_cndmask_b32_e32 v24, v24, v7, vcc_lo
    dd 0xd5010018, 0x000a3106    ; 0b8e8: v_cndmask_b32_e64 v24, v6, v24, s2
    dd 0xbf870001    ; 0b8f0: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd760000f, 0x02000d18    ; 0b8f4: v_readlane_b32 s15, v24, s6
    dd 0xbe862004    ; 0b8fc: s_and_saveexec_b32 s6, s4
    dd 0xbfa50014    ; 0b900: s_cbranch_execz 20
    dd 0xd44d0003, 0x02022e80    ; 0b904: v_cmp_ne_u32_e64 s3, 0, v23
    dd 0xd44d0004, 0x02022e82    ; 0b90c: v_cmp_ne_u32_e64 s4, 2, v23
    dd 0xd44d0005, 0x02022e83    ; 0b914: v_cmp_ne_u32_e64 s5, 3, v23
    dd 0x8b026a02    ; 0b91c: s_and_b32 s2, s2, vcc_lo
    dd 0xbf870009    ; 0b920: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xd5010014, 0x0009ff14, 0xff800000    ; 0b924: v_cndmask_b32_e64 v20, v20, 0xff800000, s2
    dd 0xd5010013, 0x000e26ff, 0xff800000    ; 0b930: v_cndmask_b32_e64 v19, 0xff800000, v19, s3
    dd 0xd501000a, 0x001214ff, 0xff800000    ; 0b93c: v_cndmask_b32_e64 v10, 0xff800000, v10, s4
    dd 0xd501000b, 0x001616ff, 0xff800000    ; 0b948: v_cndmask_b32_e64 v11, 0xff800000, v11, s5
    dd 0x8c7e067e    ; 0b954: s_or_b32 exec_lo, exec_lo, s6
    dd 0x2c2a2d15    ; 0b958: v_max_num_f32_e32 v21, v21, v22
    dd 0xbf870001    ; 0b95c: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd4120005, 0x02022b12    ; 0b960: v_cmp_eq_f32_e64 s5, v18, v21
    dd 0xd4120004, 0x02022b11    ; 0b968: v_cmp_eq_f32_e64 s4, v17, v21
    dd 0xd4120003, 0x02022b10    ; 0b970: v_cmp_eq_f32_e64 s3, v16, v21
    dd 0x7c242b0f    ; 0b978: v_cmp_eq_f32_e32 vcc_lo, v15, v21
    dd 0xd41d0002, 0x02022b0e    ; 0b97c: v_cmp_neq_f32_e64 s2, v14, v21
    dd 0xbe870805    ; 0b984: s_ctz_i32_b32 s7, s5
    dd 0xd5010015, 0x00110680    ; 0b988: v_cndmask_b32_e64 v21, 0, 3, s4
    dd 0xbf078005    ; 0b990: s_cmp_lg_u32 s5, 0
    dd 0x98068007    ; 0b994: s_cselect_b32 s6, s7, 0
    dd 0x8108c105    ; 0b998: s_add_co_i32 s8, s5, -1
    dd 0xbf8700a1    ; 0b99c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd5010015, 0x000d0515    ; 0b9a0: v_cndmask_b32_e64 v21, v21, 2, s3
    dd 0x8b080805    ; 0b9a8: s_and_b32 s8, s5, s8
    dd 0xd5010015, 0x01a90315    ; 0b9ac: v_cndmask_b32_e64 v21, v21, 1, vcc_lo
    dd 0xbf870091    ; 0b9b4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010015, 0x000a2a80    ; 0b9b8: v_cndmask_b32_e64 v21, 0, v21, s2
    dd 0x382c6b15    ; 0b9c0: v_or_b32_e32 v22, v21, v53
    dd 0xbfa20611    ; 0b9c4: s_cbranch_scc1 1553
    dd 0xd5010017, 0x00120b02    ; 0b9c8: v_cndmask_b32_e64 v23, v2, v5, s4
    dd 0xbf8701a2    ; 0b9d0: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xd7600012, 0x02000d16    ; 0b9d4: v_readlane_b32 s18, v22, s6
    dd 0xd44a0004, 0x02020206    ; 0b9dc: v_cmp_eq_u32_e64 s4, s6, v1
    dd 0xd5010016, 0x000e0917    ; 0b9e4: v_cndmask_b32_e64 v22, v23, v4, s3
    dd 0xbf870091    ; 0b9ec: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x022c0716    ; 0b9f0: v_cndmask_b32_e32 v22, v22, v3, vcc_lo
    dd 0xd5010016, 0x000a2d02    ; 0b9f4: v_cndmask_b32_e64 v22, v2, v22, s2
    dd 0xbf870001    ; 0b9fc: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd7600010, 0x02000d16    ; 0ba00: v_readlane_b32 s16, v22, s6
    dd 0xbe862004    ; 0ba08: s_and_saveexec_b32 s6, s4
    dd 0xbfa50018    ; 0ba0c: s_cbranch_execz 24
    dd 0xd44d0003, 0x02022a80    ; 0ba10: v_cmp_ne_u32_e64 s3, 0, v21
    dd 0xd44d0004, 0x02022a82    ; 0ba18: v_cmp_ne_u32_e64 s4, 2, v21
    dd 0xd44d0005, 0x02022a83    ; 0ba20: v_cmp_ne_u32_e64 s5, 3, v21
    dd 0x8b026a02    ; 0ba28: s_and_b32 s2, s2, vcc_lo
    dd 0xbf870149    ; 0ba2c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_3) | instid1(VALU_DEP_2)
    dd 0xd501000f, 0x0009ff0f, 0xff800000    ; 0ba30: v_cndmask_b32_e64 v15, v15, 0xff800000, s2
    dd 0xd501000e, 0x000e1cff, 0xff800000    ; 0ba3c: v_cndmask_b32_e64 v14, 0xff800000, v14, s3
    dd 0xd5010010, 0x001220ff, 0xff800000    ; 0ba48: v_cndmask_b32_e64 v16, 0xff800000, v16, s4
    dd 0xd5010011, 0x001622ff, 0xff800000    ; 0ba54: v_cndmask_b32_e64 v17, 0xff800000, v17, s5
    dd 0xd62a0012, 0x04421f0e    ; 0ba60: v_max3_num_f32 v18, v14, v15, v16
    dd 0xbf870001    ; 0ba68: s_delay_alu instid0(VALU_DEP_1)
    dd 0x2c242312    ; 0ba6c: v_max_num_f32_e32 v18, v18, v17
    dd 0x8c7e067e    ; 0ba70: s_or_b32 exec_lo, exec_lo, s6
    dd 0xbf870121    ; 0ba74: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x7e2a02fa, 0xff016112    ; 0ba78: v_mov_b32_dpp v21, v18 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xd62a0016, 0x042a2913    ; 0ba80: v_max3_num_f32 v22, v19, v20, v10
    dd 0x2c2a2b12    ; 0ba88: v_max_num_f32_e32 v21, v18, v21
    dd 0xbf870112    ; 0ba8c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x2c2e1716    ; 0ba90: v_max_num_f32_e32 v23, v22, v11
    dd 0x7e2c02fa, 0xff016215    ; 0ba94: v_mov_b32_dpp v22, v21 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870092    ; 0ba9c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x7e3002fa, 0xff016117    ; 0baa0: v_mov_b32_dpp v24, v23 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xca942d15, 0x15163117    ; 0baa8: v_dual_max_num_f32 v21, v21, v22 :: v_dual_max_num_f32 v22, v23, v24
    dd 0xbf870111    ; 0bab0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x7e3002fa, 0xff016415    ; 0bab4: v_mov_b32_dpp v24, v21 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0x7e3202fa, 0xff016216    ; 0babc: v_mov_b32_dpp v25, v22 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0bac4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xca943115, 0x15163316    ; 0bac8: v_dual_max_num_f32 v21, v21, v24 :: v_dual_max_num_f32 v22, v22, v25
    dd 0x7e3002fa, 0xff016815    ; 0bad0: v_mov_b32_dpp v24, v21 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf870092    ; 0bad8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x7e3202fa, 0xff016416    ; 0badc: v_mov_b32_dpp v25, v22 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xca943115, 0x15183316    ; 0bae4: v_dual_max_num_f32 v21, v21, v24 :: v_dual_max_num_f32 v24, v22, v25
    dd 0xbf880f9f    ; 0baec: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x1600150d    ; 0baf0: ds_bpermute_b32 v22, v13, v21
    dd 0x7e3202fa, 0xff016818    ; 0baf8: v_mov_b32_dpp v25, v24 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf8700d1    ; 0bb00: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_4) | instid1(VALU_DEP_1)
    dd 0x2c303318    ; 0bb04: v_max_num_f32_e32 v24, v24, v25
    dd 0xbf880f9f    ; 0bb08: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x1900180d    ; 0bb0c: ds_bpermute_b32 v25, v13, v24
    dd 0xbfc60000    ; 0bb14: s_wait_dscnt 0x0
    dd 0x2c303318    ; 0bb18: v_max_num_f32_e32 v24, v24, v25
    dd 0xd4120004, 0x02023117    ; 0bb1c: v_cmp_eq_f32_e64 s4, v23, v24
    dd 0xd4120003, 0x0202310b    ; 0bb24: v_cmp_eq_f32_e64 s3, v11, v24
    dd 0x7c24310a    ; 0bb2c: v_cmp_eq_f32_e32 vcc_lo, v10, v24
    dd 0xd4120005, 0x02023114    ; 0bb30: v_cmp_eq_f32_e64 s5, v20, v24
    dd 0xd4120002, 0x02023113    ; 0bb38: v_cmp_eq_f32_e64 s2, v19, v24
    dd 0xbe870804    ; 0bb40: s_ctz_i32_b32 s7, s4
    dd 0xd501000a, 0x000d0680    ; 0bb44: v_cndmask_b32_e64 v10, 0, 3, s3
    dd 0xbf078004    ; 0bb4c: s_cmp_lg_u32 s4, 0
    dd 0x98088007    ; 0bb50: s_cselect_b32 s8, s7, 0
    dd 0x8106c104    ; 0bb54: s_add_co_i32 s6, s4, -1
    dd 0xbf8700a1    ; 0bb58: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd501000a, 0x01a9050a    ; 0bb5c: v_cndmask_b32_e64 v10, v10, 2, vcc_lo
    dd 0x8b060604    ; 0bb64: s_and_b32 s6, s4, s6
    dd 0xd501000a, 0x0015030a    ; 0bb68: v_cndmask_b32_e64 v10, v10, 1, s5
    dd 0xbf870091    ; 0bb70: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501000a, 0x0009010a    ; 0bb74: v_cndmask_b32_e64 v10, v10, 0, s2
    dd 0x38146b0a    ; 0bb7c: v_or_b32_e32 v10, v10, v53
    dd 0xbfa205c8    ; 0bb80: s_cbranch_scc1 1480
    dd 0xcf289115, 0x00160106, 0x0903090b    ; 0bb84: v_dual_max_num_f32 v11, v21, v22 :: v_dual_cndmask_b32 v9, v6, v9, s3
    dd 0xbf870112    ; 0bb90: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd7600014, 0x0200110a    ; 0bb94: v_readlane_b32 s20, v10, s8
    dd 0xd4120007, 0x02021712    ; 0bb9c: v_cmp_eq_f32_e64 s7, v18, v11
    dd 0xbf870003    ; 0bba4: s_delay_alu instid0(VALU_DEP_3)
    dd 0x02101109    ; 0bba8: v_cndmask_b32_e32 v8, v9, v8, vcc_lo
    dd 0xd4120006, 0x02021711    ; 0bbac: v_cmp_eq_f32_e64 s6, v17, v11
    dd 0xd4120004, 0x02021710    ; 0bbb4: v_cmp_eq_f32_e64 s4, v16, v11
    dd 0xd4120003, 0x0202170f    ; 0bbbc: v_cmp_eq_f32_e64 s3, v15, v11
    dd 0x7c24170e    ; 0bbc4: v_cmp_eq_f32_e32 vcc_lo, v14, v11
    dd 0xd5010007, 0x00160f08    ; 0bbc8: v_cndmask_b32_e64 v7, v8, v7, s5
    dd 0xd5010008, 0x00190680    ; 0bbd0: v_cndmask_b32_e64 v8, 0, 3, s6
    dd 0xbe850807    ; 0bbd8: s_ctz_i32_b32 s5, s7
    dd 0xbf078007    ; 0bbdc: s_cmp_lg_u32 s7, 0
    dd 0xbf870112    ; 0bbe0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010006, 0x000a0d07    ; 0bbe4: v_cndmask_b32_e64 v6, v7, v6, s2
    dd 0xd5010007, 0x00110508    ; 0bbec: v_cndmask_b32_e64 v7, v8, 2, s4
    dd 0x98158005    ; 0bbf4: s_cselect_b32 s21, s5, 0
    dd 0x8102c107    ; 0bbf8: s_add_co_i32 s2, s7, -1
    dd 0xbf870112    ; 0bbfc: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd7600013, 0x02001106    ; 0bc00: v_readlane_b32 s19, v6, s8
    dd 0xd5010006, 0x000d0307    ; 0bc08: v_cndmask_b32_e64 v6, v7, 1, s3
    dd 0x8b020207    ; 0bc10: s_and_b32 s2, s7, s2
    dd 0xbf870091    ; 0bc14: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010006, 0x01a90106    ; 0bc18: v_cndmask_b32_e64 v6, v6, 0, vcc_lo
    dd 0x380c6b06    ; 0bc20: v_or_b32_e32 v6, v6, v53
    dd 0xbfa205c5    ; 0bc24: s_cbranch_scc1 1477
    dd 0xd44a0005, 0x02020280    ; 0bc28: v_cmp_eq_u32_e64 s5, 0, v1
    dd 0xd44a0007, 0x02020281    ; 0bc30: v_cmp_eq_u32_e64 s7, 1, v1
    dd 0xd44a0008, 0x02020282    ; 0bc38: v_cmp_eq_u32_e64 s8, 2, v1
    dd 0xd5010005, 0x001a0b02    ; 0bc40: v_cndmask_b32_e64 v5, v2, v5, s6
    dd 0xd7600006, 0x02002b06    ; 0bc48: v_readlane_b32 s6, v6, s21
    dd 0xd44c0002, 0x02020283    ; 0bc50: v_cmp_gt_u32_e64 s2, 3, v1
    dd 0xd5010006, 0x00141880    ; 0bc58: v_cndmask_b32_e64 v6, 0, s12, s5
    dd 0xd5010007, 0x00141680    ; 0bc60: v_cndmask_b32_e64 v7, 0, s11, s5
    dd 0xd5010008, 0x00141c80    ; 0bc68: v_cndmask_b32_e64 v8, 0, s14, s5
    dd 0xd5010009, 0x00141a80    ; 0bc70: v_cndmask_b32_e64 v9, 0, s13, s5
    dd 0xd5010004, 0x00120905    ; 0bc78: v_cndmask_b32_e64 v4, v5, v4, s4
    dd 0xd5010005, 0x001c2106    ; 0bc80: v_cndmask_b32_e64 v5, v6, s16, s7
    dd 0xd5010006, 0x001c1f07    ; 0bc88: v_cndmask_b32_e64 v6, v7, s15, s7
    dd 0xd5010007, 0x001c2508    ; 0bc90: v_cndmask_b32_e64 v7, v8, s18, s7
    dd 0xd5010009, 0x001c2309    ; 0bc98: v_cndmask_b32_e64 v9, v9, s17, s7
    dd 0xd5010003, 0x000e0704    ; 0bca0: v_cndmask_b32_e64 v3, v4, v3, s3
    dd 0xaa848322    ; 0bca8: s_mul_u64 s[4:5], s[34:35], 3
    dd 0xd501000b, 0x00202706    ; 0bcac: v_cndmask_b32_e64 v11, v6, s19, s8
    dd 0xd5010008, 0x00200d07    ; 0bcb4: v_cndmask_b32_e64 v8, v7, s6, s8
    dd 0xd501000a, 0x00202909    ; 0bcbc: v_cndmask_b32_e64 v10, v9, s20, s8
    dd 0x02040503    ; 0bcc4: v_cndmask_b32_e32 v2, v3, v2, vcc_lo
    dd 0xbf870091    ; 0bcc8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd7600003, 0x02002b02    ; 0bccc: v_readlane_b32 s3, v2, s21
    dd 0xd5010009, 0x00200705    ; 0bcd4: v_cndmask_b32_e64 v9, v5, s3, s8
    dd 0xbe862002    ; 0bcdc: s_and_saveexec_b32 s6, s2
    dd 0xbfa5047d    ; 0bce0: s_cbranch_execz 1149
    dd 0xd60b0002, 0x04050733    ; 0bce4: v_mad_u32_u24 v2, v51, 3, v1
    dd 0x7e060280    ; 0bcec: v_mov_b32_e32 v3, 0
    dd 0xa007800b    ; 0bcf0: s_add_f32 s7, s11, 0
    dd 0x8b087e46    ; 0bcf4: s_and_b32 s8, s70, exec_lo
    dd 0xbf88ff83    ; 0bcf8: s_wait_alu depctr_vm_vsrc(0)
    dd 0x301a0482    ; 0bcfc: v_lshlrev_b32_e32 v13, 2, v2
    dd 0x50080404    ; 0bd00: v_add_nc_u64_e32 v[4:5], s[4:5], v[2:3]
    dd 0xa0070f07    ; 0bd04: s_add_f32 s7, s7, s15
    dd 0xbf881f9f    ; 0bd08: s_wait_alu depctr_va_vdst(1)
    dd 0xd8347400, 0x00000a0d    ; 0bd0c: ds_store_b32 v13, v10 offset:29696
    dd 0xa0071307    ; 0bd14: s_add_f32 s7, s7, s19
    dd 0x3e080882    ; 0bd18: v_lshlrev_b64_e32 v[4:5], 2, v[4:5]
    dd 0xbf87009a    ; 0bd1c: s_delay_alu instid0(SALU_CYCLE_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xa007ff07, 0x1e3ce508    ; 0bd20: s_add_f32 s7, s7, 0x1e3ce508
    dd 0x500c0836    ; 0bd28: v_add_nc_u64_e32 v[6:7], s[54:55], v[4:5]
    dd 0x50080838    ; 0bd2c: v_add_nc_u64_e32 v[4:5], s[56:57], v[4:5]
    dd 0xbf870129    ; 0bd30: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xd6fc7c03, 0x042c0e07    ; 0bd34: v_div_scale_f32 v3, null, s7, s7, v11
    dd 0xd6fc6a0e, 0x042c0f0b    ; 0bd3c: v_div_scale_f32 v14, vcc_lo, v11, s7, v11
    dd 0x7e1e5503    ; 0bd44: v_rcp_f32_e32 v15, v3
    dd 0x7e000000    ; 0bd48: v_nop
    dd 0xbf870095    ; 0bd4c: s_delay_alu instid0(TRANS32_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6130010, 0x23ca1f03    ; 0bd50: v_fma_f32 v16, -v3, v15, 1.0
    dd 0x561e1f10    ; 0bd58: v_fmac_f32_e32 v15, v16, v15
    dd 0xbf870091    ; 0bd5c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x10201f0e    ; 0bd60: v_mul_f32_e32 v16, v14, v15
    dd 0xd6130011, 0x243a2103    ; 0bd64: v_fma_f32 v17, -v3, v16, v14
    dd 0xbf870091    ; 0bd6c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x56201f11    ; 0bd70: v_fmac_f32_e32 v16, v17, v15
    dd 0xd6130003, 0x243a2103    ; 0bd74: v_fma_f32 v3, -v3, v16, v14
    dd 0xbf870091    ; 0bd7c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6370003, 0x04421f03    ; 0bd80: v_div_fmas_f32 v3, v3, v15, v16
    dd 0xd6270003, 0x042c0f03    ; 0bd88: v_div_fixup_f32 v3, v3, s7, v11
    dd 0xbf870001    ; 0bd90: s_delay_alu instid0(VALU_DEP_1)
    dd 0x10060645    ; 0bd94: v_mul_f32_e32 v3, s69, v3
    dd 0xbfa1043b    ; 0bd98: s_cbranch_scc0 1083
    dd 0xbf880f9f    ; 0bd9c: s_wait_alu depctr_va_vdst(0)
    dd 0xee06807c, 0x05000000, 0x00000006    ; 0bda0: global_store_b32 v[6:7], v10, off
    dd 0xee06807c, 0x01800000, 0x00000004    ; 0bdac: global_store_b32 v[4:5], v3, off
    dd 0xbfc50000    ; 0bdb8: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 0bdbc: s_wait_alu depctr_vm_vsrc(0)
    dd 0x38081aff, 0x00011c00    ; 0bdc0: v_or_b32_e32 v4, 0x11c00, v13
    dd 0x4a0a1aff, 0x00011d80    ; 0bdc8: v_add_nc_u32_e32 v5, 0x11d80, v13
    dd 0xbf881f9f    ; 0bdd0: s_wait_alu depctr_va_vdst(1)
    dd 0xd8340000, 0x00000a04    ; 0bdd4: ds_store_b32 v4, v10
    dd 0xbf880f9f    ; 0bddc: s_wait_alu depctr_va_vdst(0)
    dd 0xd8340000, 0x00000305    ; 0bde0: ds_store_b32 v5, v3
    dd 0xbfa0042f    ; 0bde8: s_branch 1071
    dd 0x7e120280    ; 0bdec: v_mov_b32_e32 v9, 0
    dd 0xbe820080    ; 0bdf0: s_mov_b32 s2, 0
    dd 0xbf870009    ; 0bdf4: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbf068102    ; 0bdf8: s_cmp_eq_u32 s2, 1
    dd 0x986a80c1    ; 0bdfc: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf068202    ; 0be00: s_cmp_eq_u32 s2, 2
    dd 0x02100702    ; 0be04: v_cndmask_b32_e32 v8, v2, v3, vcc_lo
    dd 0x986a80c1    ; 0be08: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf068302    ; 0be0c: s_cmp_eq_u32 s2, 3
    dd 0x980180c1    ; 0be10: s_cselect_b32 s1, -1, 0
    dd 0xbf8700c1    ; 0be14: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_1)
    dd 0x02100908    ; 0be18: v_cndmask_b32_e32 v8, v8, v4, vcc_lo
    dd 0xbf068402    ; 0be1c: s_cmp_eq_u32 s2, 4
    dd 0x986a80c1    ; 0be20: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf068502    ; 0be24: s_cmp_eq_u32 s2, 5
    dd 0xd5010008, 0x00060b08    ; 0be28: v_cndmask_b32_e64 v8, v8, v5, s1
    dd 0x980180c1    ; 0be30: s_cselect_b32 s1, -1, 0
    dd 0x81028102    ; 0be34: s_add_co_i32 s2, s2, 1
    dd 0xbf870099    ; 0be38: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xbf06023e    ; 0be3c: s_cmp_eq_u32 s62, s2
    dd 0x02100d08    ; 0be40: v_cndmask_b32_e32 v8, v8, v6, vcc_lo
    dd 0xbf88ff83    ; 0be44: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870091    ; 0be48: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501000a, 0x00060f08    ; 0be4c: v_cndmask_b32_e64 v10, v8, v7, s1
    dd 0x3416149f    ; 0be54: v_ashrrev_i32_e32 v11, 31, v10
    dd 0xbf870001    ; 0be58: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd652000a, 0x0439050a    ; 0be5c: v_lshl_add_u64 v[10:11], v[10:11], 2, v[14:15]
    dd 0xbf880f9f    ; 0be64: s_wait_alu depctr_va_vdst(0)
    dd 0xee05007c, 0x00000008, 0x0000000a    ; 0be68: global_load_b32 v8, v[10:11], off
    dd 0xbfc00000    ; 0be74: s_wait_loadcnt 0x0
    dd 0x06121109    ; 0be78: v_add_f32_e32 v9, v9, v8
    dd 0xbfa1ffdd    ; 0be7c: s_cbranch_scc0 65501
    dd 0xd72c0008, 0x02007d00    ; 0be80: v_mul_lo_u32 v8, v0, s62
    dd 0xbf06813e    ; 0be88: s_cmp_eq_u32 s62, 1
    dd 0xbf8701d2    ; 0be8c: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_4) | instid1(VALU_DEP_3)
    dd 0x062412ff, 0x1e3ce508    ; 0be90: v_add_f32_e32 v18, 0x1e3ce508, v9
    dd 0xbe830080    ; 0be98: s_mov_b32 s3, 0
    dd 0x7e120280    ; 0be9c: v_mov_b32_e32 v9, 0
    dd 0x980180c1    ; 0bea0: s_cselect_b32 s1, -1, 0
    dd 0xbe82003e    ; 0bea4: s_mov_b32 s2, s62
    dd 0x30261082    ; 0bea8: v_lshlrev_b32_e32 v19, 2, v8
    dd 0xbf88ff83    ; 0beac: s_wait_alu depctr_vm_vsrc(0)
    dd 0x3e141082    ; 0beb0: v_lshlrev_b64_e32 v[10:11], 2, v[8:9]
    dd 0xaa840222    ; 0beb4: s_mul_u64 s[4:5], s[34:35], s[2:3]
    dd 0xbf870481    ; 0beb8: s_delay_alu instid0(VALU_DEP_1) | instid1(SALU_CYCLE_1)
    dd 0xd652000c, 0x04290404    ; 0bebc: v_lshl_add_u64 v[12:13], s[4:5], 2, v[10:11]
    dd 0xbf870001    ; 0bec4: s_delay_alu instid0(VALU_DEP_1)
    dd 0x50141836    ; 0bec8: v_add_nc_u64_e32 v[10:11], s[54:55], v[12:13]
    dd 0x50181838    ; 0becc: v_add_nc_u64_e32 v[12:13], s[56:57], v[12:13]
    dd 0xbfa0001e    ; 0bed0: s_branch 30
    dd 0xee06807c, 0x08080000, 0x0000000a    ; 0bed4: global_store_b32 v[10:11], v16, off scope:SCOPE_DEV
    dd 0xbfc50000    ; 0bee0: s_wait_xcnt 0x0
    dd 0xbf880f9f    ; 0bee4: s_wait_alu depctr_va_vdst(0)
    dd 0xee06807c, 0x04880000, 0x0000000c    ; 0bee8: global_store_b32 v[12:13], v9, off scope:SCOPE_DEV
    dd 0xbf88ff83    ; 0bef4: s_wait_alu depctr_vm_vsrc(0)
    dd 0x50141484    ; 0bef8: v_add_nc_u64_e32 v[10:11], 4, v[10:11]
    dd 0xbfc50000    ; 0befc: s_wait_xcnt 0x0
    dd 0x50181884    ; 0bf00: v_add_nc_u64_e32 v[12:13], 4, v[12:13]
    dd 0xcf410003, 0x00080084, 0x13001309    ; 0bf04: v_dual_add_nc_u32 v9, s3, v8 :: v_dual_add_nc_u32 v19, 4, v19
    dd 0x81038103    ; 0bf10: s_add_co_i32 s3, s3, 1
    dd 0xbf870099    ; 0bf14: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xbf06033e    ; 0bf18: s_cmp_eq_u32 s62, s3
    dd 0x32221283    ; 0bf1c: v_lshrrev_b32_e32 v17, 3, v9
    dd 0xd5180009, 0x02010309    ; 0bf20: v_lshlrev_b32_e64 v9, v9, 1
    dd 0xbf870092    ; 0bf28: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x362222ff, 0x1ffffffc    ; 0bf2c: v_and_b32_e32 v17, 0x1ffffffc, v17
    dd 0xd6350010, 0x04451910    ; 0bf34: v_mad_u32 v16, v16, 12, v17
    dd 0xbf880f9f    ; 0bf3c: s_wait_alu depctr_va_vdst(0)
    dd 0xd8286200, 0x00000910    ; 0bf40: ds_or_b32 v16, v9 offset:25088
    dd 0xbfa20052    ; 0bf48: s_cbranch_scc1 82
    dd 0xbf068103    ; 0bf4c: s_cmp_eq_u32 s3, 1
    dd 0x986a80c1    ; 0bf50: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf068203    ; 0bf54: s_cmp_eq_u32 s3, 2
    dd 0xbf88ff83    ; 0bf58: s_wait_alu depctr_vm_vsrc(0)
    dd 0x02120702    ; 0bf5c: v_cndmask_b32_e32 v9, v2, v3, vcc_lo
    dd 0x986a80c1    ; 0bf60: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf068303    ; 0bf64: s_cmp_eq_u32 s3, 3
    dd 0x980280c1    ; 0bf68: s_cselect_b32 s2, -1, 0
    dd 0xbf8700c1    ; 0bf6c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_1)
    dd 0x02120909    ; 0bf70: v_cndmask_b32_e32 v9, v9, v4, vcc_lo
    dd 0xbf068403    ; 0bf74: s_cmp_eq_u32 s3, 4
    dd 0x986a80c1    ; 0bf78: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf068503    ; 0bf7c: s_cmp_eq_u32 s3, 5
    dd 0xd5010009, 0x000a0b09    ; 0bf80: v_cndmask_b32_e64 v9, v9, v5, s2
    dd 0x980280c1    ; 0bf88: s_cselect_b32 s2, -1, 0
    dd 0x8b047e46    ; 0bf8c: s_and_b32 s4, s70, exec_lo
    dd 0xbf870091    ; 0bf90: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x02120d09    ; 0bf94: v_cndmask_b32_e32 v9, v9, v6, vcc_lo
    dd 0xd5010010, 0x000a0f09    ; 0bf98: v_cndmask_b32_e64 v16, v9, v7, s2
    dd 0xbf870001    ; 0bfa0: s_delay_alu instid0(VALU_DEP_1)
    dd 0x3422209f    ; 0bfa4: v_ashrrev_i32_e32 v17, 31, v16
    dd 0xbf881f9f    ; 0bfa8: s_wait_alu depctr_va_vdst(1)
    dd 0xd8347400, 0x00001013    ; 0bfac: ds_store_b32 v19, v16 offset:29696
    dd 0xd6520014, 0x04390510    ; 0bfb4: v_lshl_add_u64 v[20:21], v[16:17], 2, v[14:15]
    dd 0xbf880f9f    ; 0bfbc: s_wait_alu depctr_va_vdst(0)
    dd 0xee05007c, 0x00000009, 0x00000014    ; 0bfc0: global_load_b32 v9, v[20:21], off
    dd 0xbfc00000    ; 0bfcc: s_wait_loadcnt 0x0
    dd 0xd6fc7c11, 0x04262512    ; 0bfd0: v_div_scale_f32 v17, null, v18, v18, v9
    dd 0xbf88ff83    ; 0bfd8: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbfc50000    ; 0bfdc: s_wait_xcnt 0x0
    dd 0xd6fc6a14, 0x04262509    ; 0bfe0: v_div_scale_f32 v20, vcc_lo, v9, v18, v9
    dd 0xbf8702a2    ; 0bfe8: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(TRANS32_DEP_1)
    dd 0x7e2a5511    ; 0bfec: v_rcp_f32_e32 v21, v17
    dd 0x7e000000    ; 0bff0: v_nop
    dd 0xd6130016, 0x23ca2b11    ; 0bff4: v_fma_f32 v22, -v17, v21, 1.0
    dd 0xbf870091    ; 0bffc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x562a2b16    ; 0c000: v_fmac_f32_e32 v21, v22, v21
    dd 0x102c2b14    ; 0c004: v_mul_f32_e32 v22, v20, v21
    dd 0xbf870091    ; 0c008: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6130017, 0x24522d11    ; 0c00c: v_fma_f32 v23, -v17, v22, v20
    dd 0x562c2b17    ; 0c014: v_fmac_f32_e32 v22, v23, v21
    dd 0xbf870091    ; 0c018: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6130011, 0x24522d11    ; 0c01c: v_fma_f32 v17, -v17, v22, v20
    dd 0xd6370011, 0x045a2b11    ; 0c024: v_div_fmas_f32 v17, v17, v21, v22
    dd 0xbf870091    ; 0c02c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6270011, 0x04262511    ; 0c030: v_div_fixup_f32 v17, v17, v18, v9
    dd 0xd5010009, 0x00061311    ; 0c038: v_cndmask_b32_e64 v9, v17, v9, s1
    dd 0xbf870001    ; 0c040: s_delay_alu instid0(VALU_DEP_1)
    dd 0x10121245    ; 0c044: v_mul_f32_e32 v9, s69, v9
    dd 0xbfa1ffa2    ; 0c048: s_cbranch_scc0 65442
    dd 0xee06807c, 0x08000000, 0x0000000a    ; 0c04c: global_store_b32 v[10:11], v16, off
    dd 0xbf880f9f    ; 0c058: s_wait_alu depctr_va_vdst(0)
    dd 0xee06807c, 0x04800000, 0x0000000c    ; 0c05c: global_store_b32 v[12:13], v9, off
    dd 0x4a2226ff, 0x00011c00    ; 0c068: v_add_nc_u32_e32 v17, 0x11c00, v19
    dd 0x4a2826ff, 0x00011d80    ; 0c070: v_add_nc_u32_e32 v20, 0x11d80, v19
    dd 0xbf881f9f    ; 0c078: s_wait_alu depctr_va_vdst(1)
    dd 0xd8340000, 0x00001011    ; 0c07c: ds_store_b32 v17, v16
    dd 0xbf880f9f    ; 0c084: s_wait_alu depctr_va_vdst(0)
    dd 0xd8340000, 0x00000914    ; 0c088: ds_store_b32 v20, v9
    dd 0xbfa0ff98    ; 0c090: s_branch 65432
    dd 0x8c7e127e    ; 0c094: s_or_b32 exec_lo, exec_lo, s18
    dd 0xbfa0f264    ; 0c098: s_branch 62052
    dd 0xbe832002    ; 0c09c: s_and_saveexec_b32 s3, s2
    dd 0xbf870009    ; 0c0a0: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8d0d037e    ; 0c0a4: s_xor_b32 s13, exec_lo, s3
    dd 0xbfa50072    ; 0c0a8: s_cbranch_execz 114
    dd 0xbfc00000    ; 0c0ac: s_wait_loadcnt 0x0
    dd 0xbf88ff83    ; 0c0b0: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf451083, 0x00000082, 0x02000001    ; 0c0b4: v_dual_lshlrev_b32 v1, 3, v0 :: v_dual_lshlrev_b32 v2, 2, v0
    dd 0x7c920081    ; 0c0c0: v_cmp_lt_u32_e32 vcc_lo, 1, v0
    dd 0xd4490003, 0x02020083    ; 0c0c4: v_cmp_lt_u32_e64 s3, 3, v0
    dd 0xd4490004, 0x02020087    ; 0c0cc: v_cmp_lt_u32_e64 s4, 7, v0
    dd 0xd4490005, 0x0202008f    ; 0c0d4: v_cmp_lt_u32_e64 s5, 15, v0
    dd 0xd44a0006, 0x0202009f    ; 0c0dc: v_cmp_eq_u32_e64 s6, 31, v0
    dd 0x4a0602ff, 0x00013700    ; 0c0e4: v_add_nc_u32_e32 v3, 0x13700, v1
    dd 0x4a0804ff, 0x0000007c    ; 0c0ec: v_add_nc_u32_e32 v4, 0x7c, v2
    dd 0x4a0a04ff, 0x00000078    ; 0c0f4: v_add_nc_u32_e32 v5, 0x78, v2
    dd 0x4a0c04ff, 0x00000070    ; 0c0fc: v_add_nc_u32_e32 v6, 0x70, v2
    dd 0xbe8e00ff, 0x00000060    ; 0c104: s_mov_b32 s14, 0x60
    dd 0xbf870009    ; 0c10c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf41200e, 0x000200c0, 0x08140207    ; 0c110: v_dual_add_nc_u32 v7, s14, v2 :: v_dual_bitop2_b32 v8, 64, v2 bitop3:0x14
    dd 0x4a1202ff, 0x00013a00    ; 0c11c: v_add_nc_u32_e32 v9, 0x13a00, v1
    dd 0x360208ff, 0x0000007c    ; 0c124: v_and_b32_e32 v1, 0x7c, v4
    dd 0x36080aff, 0x0000007c    ; 0c12c: v_and_b32_e32 v4, 0x7c, v5
    dd 0x360a0cff, 0x0000007c    ; 0c134: v_and_b32_e32 v5, 0x7c, v6
    dd 0x360c0eff, 0x0000007c    ; 0c13c: v_and_b32_e32 v6, 0x7c, v7
    dd 0x91077e07    ; 0c144: s_and_not1_b32 s7, s7, exec_lo
    dd 0x8b060c06    ; 0c148: s_and_b32 s6, s6, s12
    dd 0xbf885f9f    ; 0c14c: s_wait_alu depctr_va_vdst(5)
    dd 0xd9d80000, 0x02000003    ; 0c150: ds_load_b64 v[2:3], v3
    dd 0x8c070607    ; 0c158: s_or_b32 s7, s7, s6
    dd 0xbfc60000    ; 0c15c: s_wait_dscnt 0x0
    dd 0xcf555090, 0x00020090, 0x0a000307    ; 0c160: v_dual_lshrrev_b32 v7, 16, v2 :: v_dual_lshrrev_b32 v10, 16, v3
    dd 0x361604ff, 0x0000ffff    ; 0c16c: v_and_b32_e32 v11, 0xffff, v2
    dd 0xbf88ff83    ; 0c174: s_wait_alu depctr_vm_vsrc(0)
    dd 0x360606ff, 0x0000ffff    ; 0c178: v_and_b32_e32 v3, 0xffff, v3
    dd 0xbf870092    ; 0c180: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf450090, 0x00020107, 0x07000b02    ; 0c184: v_dual_lshlrev_b32 v2, 16, v2 :: v_dual_add_nc_u32 v7, v7, v11
    dd 0x4a160707    ; 0c190: v_add_nc_u32_e32 v11, v7, v3
    dd 0xbf870001    ; 0c194: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4a06150b    ; 0c198: v_add_nc_u32_e32 v3, v11, v10
    dd 0xbf880f9f    ; 0c19c: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x01000301    ; 0c1a0: ds_bpermute_b32 v1, v1, v3
    dd 0xbfc60000    ; 0c1a8: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 0c1ac: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd5010001, 0x00010101    ; 0c1b0: v_cndmask_b32_e64 v1, v1, 0, s0
    dd 0xbf870001    ; 0c1b8: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4a020701    ; 0c1bc: v_add_nc_u32_e32 v1, v1, v3
    dd 0xbf880f9f    ; 0c1c0: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x04000104    ; 0c1c4: ds_bpermute_b32 v4, v4, v1
    dd 0xbfc60000    ; 0c1cc: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 0c1d0: s_wait_alu depctr_vm_vsrc(0)
    dd 0x02080880    ; 0c1d4: v_cndmask_b32_e32 v4, 0, v4, vcc_lo
    dd 0xbf870001    ; 0c1d8: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4a020304    ; 0c1dc: v_add_nc_u32_e32 v1, v4, v1
    dd 0xbf880f9f    ; 0c1e0: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x04000105    ; 0c1e4: ds_bpermute_b32 v4, v5, v1
    dd 0xbfc60000    ; 0c1ec: s_wait_dscnt 0x0
    dd 0xd5010004, 0x000e0880    ; 0c1f0: v_cndmask_b32_e64 v4, 0, v4, s3
    dd 0xbf88ff83    ; 0c1f8: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870001    ; 0c1fc: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4a020304    ; 0c200: v_add_nc_u32_e32 v1, v4, v1
    dd 0xbf880f9f    ; 0c204: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x04000106    ; 0c208: ds_bpermute_b32 v4, v6, v1
    dd 0xbfc60000    ; 0c210: s_wait_dscnt 0x0
    dd 0xd5010004, 0x00120880    ; 0c214: v_cndmask_b32_e64 v4, 0, v4, s4
    dd 0xbf88ff83    ; 0c21c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870001    ; 0c220: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4a020304    ; 0c224: v_add_nc_u32_e32 v1, v4, v1
    dd 0xbf880f9f    ; 0c228: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x04000108    ; 0c22c: ds_bpermute_b32 v4, v8, v1
    dd 0xbfc60000    ; 0c234: s_wait_dscnt 0x0
    dd 0xd5010004, 0x00160880    ; 0c238: v_cndmask_b32_e64 v4, 0, v4, s5
    dd 0xbf88ff83    ; 0c240: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870091    ; 0c244: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a020304    ; 0c248: v_add_nc_u32_e32 v1, v4, v1
    dd 0x4c080701    ; 0c24c: v_sub_nc_u32_e32 v4, v1, v3
    dd 0xbf870131    ; 0c250: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0x4a060f04    ; 0c254: v_add_nc_u32_e32 v3, v4, v7
    dd 0x4a0a1704    ; 0c258: v_add_nc_u32_e32 v5, v4, v11
    dd 0xcc0a4002, 0x0a020902    ; 0c25c: v_pk_add_u16 v2, v2, v4 op_sel_hi:[1,0]
    dd 0x7f063905    ; 0c264: v_mov_b16_e32 v3.h, v5.l
    dd 0xbf880f9f    ; 0c268: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340000, 0x00000209    ; 0c26c: ds_store_b64 v9, v[2:3]
    dd 0x8c7e0d7e    ; 0c274: s_or_b32 exec_lo, exec_lo, s13
    dd 0xbfa0f850    ; 0c278: s_branch 63568
    dd 0x8c7e037e    ; 0c27c: s_or_b32 exec_lo, exec_lo, s3
    dd 0xbfa0f79b    ; 0c280: s_branch 63387
    dd 0x8c7e0a7e    ; 0c284: s_or_b32 exec_lo, exec_lo, s10
    dd 0xbfa0e718    ; 0c288: s_branch 59160
    dd 0xbe81007e    ; 0c28c: s_mov_b32 s1, exec_lo
    dd 0x7d88000d    ; 0c290: v_cmpx_gt_i32_e32 s13, v0
    dd 0xbfa50125    ; 0c294: s_cbranch_execz 293
    dd 0xa982ff3a, 0x00000050    ; 0c298: s_add_nc_u64 s[2:3], s[58:59], 0x50
    dd 0xbe840080    ; 0c2a0: s_mov_b32 s4, 0
    dd 0x7e0a0280    ; 0c2a4: v_mov_b32_e32 v5, 0
    dd 0xbe880080    ; 0c2a8: s_mov_b32 s8, 0
    dd 0xbfa0001a    ; 0c2ac: s_branch 26
    dd 0x8c7e097e    ; 0c2b0: s_or_b32 exec_lo, exec_lo, s9
    dd 0xbf88ff83    ; 0c2b4: s_wait_alu depctr_vm_vsrc(0)
    dd 0x30080282    ; 0c2b8: v_lshlrev_b32_e32 v4, 2, v1
    dd 0xbf870001    ; 0c2bc: s_delay_alu instid0(VALU_DEP_1)
    dd 0x5004090e    ; 0c2c0: v_add_nc_u64_e32 v[2:3], v[14:15], v[4:5]
    dd 0xbf880f9f    ; 0c2c4: s_wait_alu depctr_va_vdst(0)
    dd 0xee06807c, 0x03000000, 0x00001002    ; 0c2c8: global_store_b32 v[2:3], v6, off offset:16
    dd 0xbfc00000    ; 0c2d4: s_wait_loadcnt 0x0
    dd 0xbf850001    ; 0c2d8: s_clause 0x1
    dd 0xee06807c, 0x08000000, 0x00005002    ; 0c2dc: global_store_b32 v[2:3], v16, off offset:80
    dd 0xee06807c, 0x00000000, 0x00009002    ; 0c2e8: global_store_b32 v[2:3], v0, off offset:144
    dd 0xbfc50000    ; 0c2f4: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 0c2f8: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a0000ff, 0x00000100    ; 0c2fc: v_add_nc_u32_e32 v0, 0x100, v0
    dd 0xbf8704a1    ; 0c304: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x7c86000d    ; 0c308: v_cmp_le_i32_e32 vcc_lo, s13, v0
    dd 0x8c08086a    ; 0c30c: s_or_b32 s8, vcc_lo, s8
    dd 0x917e087e    ; 0c310: s_and_not1_b32 exec_lo, exec_lo, s8
    dd 0xbfa50105    ; 0c314: s_cbranch_execz 261
    dd 0xd72c0004, 0x02001900    ; 0c318: v_mul_lo_u32 v4, v0, s12
    dd 0xbf88ff83    ; 0c320: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e020305    ; 0c324: v_mov_b32_e32 v1, v5
    dd 0xbf870191    ; 0c328: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x3e040082    ; 0c32c: v_lshlrev_b64_e32 v[2:3], 2, v[0:1]
    dd 0xcf555091, 0x00040095, 0x01000406    ; 0c330: v_dual_lshrrev_b32 v6, 17, v4 :: v_dual_lshrrev_b32 v1, 21, v4
    dd 0xbf870002    ; 0c33c: s_delay_alu instid0(VALU_DEP_2)
    dd 0x50100436    ; 0c340: v_add_nc_u64_e32 v[8:9], s[54:55], v[2:3]
    dd 0x5014040a    ; 0c344: v_add_nc_u64_e32 v[10:11], s[10:11], v[2:3]
    dd 0x50180438    ; 0c348: v_add_nc_u64_e32 v[12:13], s[56:57], v[2:3]
    dd 0xbf880f9f    ; 0c34c: s_wait_alu depctr_va_vdst(0)
    dd 0xee05007c, 0x00000002, 0x00000008    ; 0c350: global_load_b32 v2, v[8:9], off
    dd 0xee05007c, 0x00000004, 0x0000000a    ; 0c35c: global_load_b32 v4, v[10:11], off
    dd 0xee05007c, 0x00000010, 0x0000000c    ; 0c368: global_load_b32 v16, v[12:13], off
    dd 0xbfc00002    ; 0c374: s_wait_loadcnt 0x2
    dd 0x30060481    ; 0c378: v_lshlrev_b32_e32 v3, 1, v2
    dd 0xbf870001    ; 0c37c: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd60b0001, 0x040dff01, 0x00000300    ; 0c380: v_mad_u32_u24 v1, v1, 0x300, v3
    dd 0x4a0606ff, 0x00013a00    ; 0c38c: v_add_nc_u32_e32 v3, 0x13a00, v3
    dd 0xbf881f9f    ; 0c394: s_wait_alu depctr_va_vdst(1)
    dd 0xd8f07400, 0x01000001    ; 0c398: ds_load_u16 v1, v1 offset:29696
    dd 0xbfc50002    ; 0c3a0: s_wait_xcnt 0x2
    dd 0xbf880f83    ; 0c3a4: s_wait_alu depctr_va_vdst(0) depctr_vm_vsrc(0)
    dd 0xd8f00000, 0x08000003    ; 0c3a8: ds_load_u16 v8, v3
    dd 0xbfc80101    ; 0c3b0: s_wait_loadcnt_dscnt 0x101
    dd 0x4a0e0304    ; 0c3b4: v_add_nc_u32_e32 v7, v4, v1
    dd 0xbf8700a1    ; 0c3b8: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xcf552084, 0x0007008f, 0x01400704    ; 0c3bc: v_dual_lshrrev_b32 v4, 4, v7 :: v_dual_bitop2_b32 v1, 15, v7 bitop3:0x40
    dd 0xbfc60000    ; 0c3c8: s_wait_dscnt 0x0
    dd 0x4a081104    ; 0c3cc: v_add_nc_u32_e32 v4, v4, v8
    dd 0xbf870001    ; 0c3d0: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd6fa000e, 0x00e9ff04, 0x000000d0    ; 0c3d4: v_mad_nc_u64_u32 v[14:15], v4, 0xd0, s[58:59]
    dd 0xbe89007e    ; 0c3e0: s_mov_b32 s9, exec_lo
    dd 0xbfc50000    ; 0c3e4: s_wait_xcnt 0x0
    dd 0x7d940280    ; 0c3e8: v_cmpx_eq_u32_e32 0, v1
    dd 0xbfa5ffb0    ; 0c3ec: s_cbranch_execz 65456
    dd 0xbf88ff83    ; 0c3f0: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a0606ff, 0xfffffa00    ; 0c3f4: v_add_nc_u32_e32 v3, 0xfffffa00, v3
    dd 0xbf880f9f    ; 0c3fc: s_wait_alu depctr_va_vdst(0)
    dd 0xd8f00000, 0x03000003    ; 0c400: ds_load_u16 v3, v3
    dd 0xbfc60000    ; 0c408: s_wait_dscnt 0x0
    dd 0x4c140f03    ; 0c40c: v_sub_nc_u32_e32 v10, v3, v7
    dd 0xbf870001    ; 0c410: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7c981490    ; 0c414: v_cmp_gt_u32_e32 vcc_lo, 16, v10
    dd 0xbf88ff83    ; 0c418: s_wait_alu depctr_vm_vsrc(0)
    dd 0x26061490    ; 0c41c: v_min_u32_e32 v3, 16, v10
    dd 0xbf880f9f    ; 0c420: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x01000000, 0x0000000e    ; 0c424: global_store_b128 v[14:15], v[2:5], off
    dd 0xbfc50000    ; 0c430: s_wait_xcnt 0x0
    dd 0x8b7e6a7e    ; 0c434: s_and_b32 exec_lo, exec_lo, vcc_lo
    dd 0xbfa5ff9d    ; 0c438: s_cbranch_execz 65437
    dd 0xbf88ff83    ; 0c43c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a040683    ; 0c440: v_add_nc_u32_e32 v2, 3, v3
    dd 0xbf8700a1    ; 0c444: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x3616049c    ; 0c448: v_and_b32_e32 v11, 28, v2
    dd 0xbe85007e    ; 0c44c: s_mov_b32 s5, exec_lo
    dd 0x7d98070b    ; 0c450: v_cmpx_gt_u32_e32 v11, v3
    dd 0xbfa50020    ; 0c454: s_cbranch_execz 32
    dd 0x4c0e070b    ; 0c458: v_sub_nc_u32_e32 v7, v11, v3
    dd 0x7c981490    ; 0c45c: v_cmp_gt_u32_e32 vcc_lo, 16, v10
    dd 0xbe860080    ; 0c460: s_mov_b32 s6, 0
    dd 0xca120105, 0x03021490    ; 0c464: v_dual_mov_b32 v3, v5 :: v_dual_cndmask_b32 v2, 16, v10
    dd 0xbf870091    ; 0c46c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x30040482    ; 0c470: v_lshlrev_b32_e32 v2, 2, v2
    dd 0xd6fa0002, 0x0409ff04, 0x000000d0    ; 0c474: v_mad_nc_u64_u32 v[2:3], v4, 0xd0, v[2:3]
    dd 0xbf870001    ; 0c480: s_delay_alu instid0(VALU_DEP_1)
    dd 0x50040402    ; 0c484: v_add_nc_u64_e32 v[2:3], s[2:3], v[2:3]
    dd 0xbf880f9f    ; 0c488: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850002    ; 0c48c: s_clause 0x2
    dd 0xee06807c, 0x03000000, 0xffffc002    ; 0c490: global_store_b32 v[2:3], v6, off offset:-64
    dd 0xee06807c, 0x02800000, 0x00000002    ; 0c49c: global_store_b32 v[2:3], v5, off
    dd 0xee06807c, 0x02800000, 0x00004002    ; 0c4a8: global_store_b32 v[2:3], v5, off offset:64
    dd 0xbfc50000    ; 0c4b4: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 0c4b8: s_wait_alu depctr_vm_vsrc(0)
    dd 0x50040484    ; 0c4bc: v_add_nc_u64_e32 v[2:3], 4, v[2:3]
    dd 0x4a0e0ec1    ; 0c4c0: v_add_nc_u32_e32 v7, -1, v7
    dd 0xbf8704a1    ; 0c4c4: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x7c940e80    ; 0c4c8: v_cmp_eq_u32_e32 vcc_lo, 0, v7
    dd 0x8c06066a    ; 0c4cc: s_or_b32 s6, vcc_lo, s6
    dd 0x917e067e    ; 0c4d0: s_and_not1_b32 exec_lo, exec_lo, s6
    dd 0xbfa6ffec    ; 0c4d4: s_cbranch_execnz 65516
    dd 0x8c7e057e    ; 0c4d8: s_or_b32 exec_lo, exec_lo, s5
    dd 0x7c981690    ; 0c4dc: v_cmp_gt_u32_e32 vcc_lo, 16, v11
    dd 0x8b7e6a7e    ; 0c4e0: s_and_b32 exec_lo, exec_lo, vcc_lo
    dd 0xbfa5ff72    ; 0c4e4: s_cbranch_execz 65394
    dd 0xca100106, 0x07080106    ; 0c4e8: v_dual_mov_b32 v7, v6 :: v_dual_mov_b32 v8, v6
    dd 0xcf210106, 0x000000c4, 0x11000b09    ; 0c4f0: v_dual_mov_b32 v9, v6 :: v_dual_add_nc_u32 v17, -4, v11
    dd 0x7e060305    ; 0c4fc: v_mov_b32_e32 v3, v5
    dd 0x7c981490    ; 0c500: v_cmp_gt_u32_e32 vcc_lo, 16, v10
    dd 0xbe850004    ; 0c504: s_mov_b32 s5, s4
    dd 0xbe860004    ; 0c508: s_mov_b32 s6, s4
    dd 0xbe870004    ; 0c50c: s_mov_b32 s7, s4
    dd 0xbe8e0080    ; 0c510: s_mov_b32 s14, 0
    dd 0x02041490    ; 0c514: v_cndmask_b32_e32 v2, 16, v10, vcc_lo
    dd 0x7e183a06    ; 0c518: v_mov_b64_e32 v[12:13], s[6:7]
    dd 0x7e143a04    ; 0c51c: v_mov_b64_e32 v[10:11], s[4:5]
    dd 0xbf870093    ; 0c520: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6460002, 0x02310502    ; 0c524: v_lshl_add_u32 v2, v2, 2, 12
    dd 0x360404ff, 0x000000f0    ; 0c52c: v_and_b32_e32 v2, 0xf0, v2
    dd 0xbf870091    ; 0c534: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6fa0002, 0x0409ff04, 0x000000d0    ; 0c538: v_mad_nc_u64_u32 v[2:3], v4, 0xd0, v[2:3]
    dd 0x50040402    ; 0c544: v_add_nc_u64_e32 v[2:3], s[2:3], v[2:3]
    dd 0xbf880f9f    ; 0c548: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850002    ; 0c54c: s_clause 0x2
    dd 0xee07407c, 0x03000000, 0xffffc002    ; 0c550: global_store_b128 v[2:3], v[6:9], off offset:-64
    dd 0xee07407c, 0x05000000, 0x00000002    ; 0c55c: global_store_b128 v[2:3], v[10:13], off
    dd 0xee07407c, 0x05000000, 0x00004002    ; 0c568: global_store_b128 v[2:3], v[10:13], off offset:64
    dd 0xbfc50000    ; 0c574: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 0c578: s_wait_alu depctr_vm_vsrc(0)
    dd 0x50040490    ; 0c57c: v_add_nc_u64_e32 v[2:3], 16, v[2:3]
    dd 0x4a222284    ; 0c580: v_add_nc_u32_e32 v17, 4, v17
    dd 0xbf8704a1    ; 0c584: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x7c92228b    ; 0c588: v_cmp_lt_u32_e32 vcc_lo, 11, v17
    dd 0x8c0e0e6a    ; 0c58c: s_or_b32 s14, vcc_lo, s14
    dd 0x917e0e7e    ; 0c590: s_and_not1_b32 exec_lo, exec_lo, s14
    dd 0xbfa6ffec    ; 0c594: s_cbranch_execnz 65516
    dd 0xbfa0ff45    ; 0c598: s_branch 65349
    dd 0xbfc60000    ; 0c59c: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 0c5a0: s_barrier_signal -1
    dd 0xbfc00002    ; 0c5a4: s_wait_loadcnt 0x2
    dd 0xbf88ff83    ; 0c5a8: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf548084, 0x00000004, 0x00000002    ; 0c5ac: v_dual_lshrrev_b32 v2, 4, v0 :: v_dual_mov_b32 v0, s4
    dd 0x7e020205    ; 0c5b8: v_mov_b32_e32 v1, s5
    dd 0xbf94ffff    ; 0c5bc: s_barrier_wait 0xffff
    dd 0xbf880f9f    ; 0c5c0: s_wait_alu depctr_va_vdst(0)
    dd 0xd8f00000, 0x01000001    ; 0c5c4: ds_load_u16 v1, v1
    dd 0xd8f00000, 0x00000000    ; 0c5cc: ds_load_u16 v0, v0
    dd 0xbfc60000    ; 0c5d4: s_wait_dscnt 0x0
    dd 0x4a100101    ; 0c5d8: v_add_nc_u32_e32 v8, v1, v0
    dd 0xbe82007e    ; 0c5dc: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 0c5e0: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d921102    ; 0c5e4: v_cmpx_lt_u32_e32 v2, v8
    dd 0xbfa50052    ; 0c5e8: s_cbranch_execz 82
    dd 0x7c946480    ; 0c5ec: v_cmp_eq_u32_e32 vcc_lo, 0, v50
    dd 0xca220080, 0x03046482    ; 0c5f0: v_dual_mov_b32 v3, 0 :: v_dual_lshlrev_b32 v4, 2, v50
    dd 0xbe830080    ; 0c5f8: s_mov_b32 s3, 0
    dd 0xbf870001    ; 0c5fc: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7e0a0303    ; 0c600: v_mov_b32_e32 v5, v3
    dd 0xbfa0001b    ; 0c604: s_branch 27
    dd 0x8c7e017e    ; 0c608: s_or_b32 exec_lo, exec_lo, s1
    dd 0xbfc60000    ; 0c60c: s_wait_dscnt 0x0
    dd 0xd72c000b, 0x0202160c    ; 0c610: v_mul_lo_u32 v11, s12, v11
    dd 0xbf88ff83    ; 0c618: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870002    ; 0c61c: s_delay_alu instid0(VALU_DEP_2)
    dd 0x50000906    ; 0c620: v_add_nc_u64_e32 v[0:1], v[6:7], v[4:5]
    dd 0x4a040490    ; 0c624: v_add_nc_u32_e32 v2, 16, v2
    dd 0xbf881f9f    ; 0c628: s_wait_alu depctr_va_vdst(1)
    dd 0xbf850001    ; 0c62c: s_clause 0x1
    dd 0xee06807c, 0x05000000, 0x00005000    ; 0c630: global_store_b32 v[0:1], v10, off offset:80
    dd 0xee06807c, 0x04800000, 0x00009000    ; 0c63c: global_store_b32 v[0:1], v9, off offset:144
    dd 0xd44e0001, 0x02021102    ; 0c648: v_cmp_ge_u32_e64 s1, v2, v8
    dd 0x320c1691    ; 0c650: v_lshrrev_b32_e32 v6, 17, v11
    dd 0x8c030301    ; 0c654: s_or_b32 s3, s1, s3
    dd 0xbf880f9f    ; 0c658: s_wait_alu depctr_va_vdst(0)
    dd 0xee06807c, 0x03000000, 0x00001000    ; 0c65c: global_store_b32 v[0:1], v6, off offset:16
    dd 0xbfc50000    ; 0c668: s_wait_xcnt 0x0
    dd 0x917e037e    ; 0c66c: s_and_not1_b32 exec_lo, exec_lo, s3
    dd 0xbfa50030    ; 0c670: s_cbranch_execz 48
    dd 0xbf88ff83    ; 0c674: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd72c0006, 0x02013902    ; 0c678: v_mul_lo_u32 v6, v2, 28
    dd 0xca220080, 0x0a060482    ; 0c680: v_dual_mov_b32 v10, 0 :: v_dual_lshlrev_b32 v7, 2, v2
    dd 0x7e120280    ; 0c688: v_mov_b32_e32 v9, 0
    dd 0xbf881f9f    ; 0c68c: s_wait_alu depctr_va_vdst(1)
    dd 0xd8d8dd00, 0x00000007    ; 0c690: ds_load_b32 v0, v7 offset:56576
    dd 0xbfc60000    ; 0c698: s_wait_dscnt 0x0
    dd 0x32020098    ; 0c69c: v_lshrrev_b32_e32 v1, 24, v0
    dd 0xbf870091    ; 0c6a0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd4490001, 0x02020332    ; 0c6a4: v_cmp_lt_u32_e64 s1, v50, v1
    dd 0xd501000b, 0x00066480    ; 0c6ac: v_cndmask_b32_e64 v11, 0, v50, s1
    dd 0xbf870091    ; 0c6b4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x30161681    ; 0c6b8: v_lshlrev_b32_e32 v11, 1, v11
    dd 0xd6550006, 0x042e0d07    ; 0c6bc: v_add3_u32 v6, v7, v6, v11
    dd 0xbf880f9f    ; 0c6c4: s_wait_alu depctr_va_vdst(0)
    dd 0xd8f0a400, 0x0b000006    ; 0c6c8: ds_load_u16 v11, v6 offset:41984
    dd 0xbe842001    ; 0c6d0: s_and_saveexec_b32 s4, s1
    dd 0xbfa50007    ; 0c6d4: s_cbranch_execz 7
    dd 0xbfc60000    ; 0c6d8: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 0c6dc: s_wait_alu depctr_vm_vsrc(0)
    dd 0xca22010b, 0x09061682    ; 0c6e0: v_dual_mov_b32 v9, v11 :: v_dual_lshlrev_b32 v6, 2, v11
    dd 0xbf880f9f    ; 0c6e8: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d8e420, 0x0a000006    ; 0c6ec: ds_load_b32 v10, v6 offset:58400
    dd 0x8c7e047e    ; 0c6f4: s_or_b32 exec_lo, exec_lo, s4
    dd 0xbf88ff83    ; 0c6f8: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd6fa0006, 0x00e9ff02, 0x000000d0    ; 0c6fc: v_mad_nc_u64_u32 v[6:7], v2, 0xd0, s[58:59]
    dd 0xbe81206a    ; 0c708: s_and_saveexec_b32 s1, vcc_lo
    dd 0xbfa5ffbe    ; 0c70c: s_cbranch_execz 65470
    dd 0x360000ff, 0x00000fff    ; 0c710: v_and_b32_e32 v0, 0xfff, v0
    dd 0xbf880f9f    ; 0c718: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x00000000, 0x00000006    ; 0c71c: global_store_b128 v[6:7], v[0:3], off
    dd 0xbfa0ffb7    ; 0c728: s_branch 65463
    dd 0x8c7e017e    ; 0c72c: s_or_b32 exec_lo, exec_lo, s1
    dd 0xbfa00001    ; 0c730: s_branch 1
    dd 0x8c7e027e    ; 0c734: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbe812000    ; 0c738: s_and_saveexec_b32 s1, s0
    dd 0xbfa50006    ; 0c73c: s_cbranch_execz 6
    dd 0xbf88ff83    ; 0c740: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e000280    ; 0c744: v_mov_b32_e32 v0, 0
    dd 0xbf880f9f    ; 0c748: s_wait_alu depctr_va_vdst(0)
    dd 0xee068034, 0x00080000, 0x00000000    ; 0c74c: global_store_b32 v0, v0, s[52:53] scope:SCOPE_DEV
    dd 0xbfb60003    ; 0c758: s_sendmsg sendmsg(MSG_DEALLOC_VGPRS)
    dd 0xbfb00000    ; 0c75c: s_endpgm
    dd 0xbf870091    ; 0c760: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003c, 0x003676ff, 0x7fffffff    ; 0c764: v_cndmask_b32_e64 v60, 0x7fffffff, v59, s13
    dd 0x7e7a02fa, 0xff01613c    ; 0c770: v_mov_b32_dpp v61, v60 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0c778: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x22787b3c    ; 0c77c: v_min_i32_e32 v60, v60, v61
    dd 0x7e7a02fa, 0xff01623c    ; 0c780: v_mov_b32_dpp v61, v60 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0c788: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x22787b3c    ; 0c78c: v_min_i32_e32 v60, v60, v61
    dd 0x7e7a02fa, 0xff01643c    ; 0c790: v_mov_b32_dpp v61, v60 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0c798: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x22787b3c    ; 0c79c: v_min_i32_e32 v60, v60, v61
    dd 0x7e7a02fa, 0xff01683c    ; 0c7a0: v_mov_b32_dpp v61, v60 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf870001    ; 0c7a8: s_delay_alu instid0(VALU_DEP_1)
    dd 0x22787b3c    ; 0c7ac: v_min_i32_e32 v60, v60, v61
    dd 0xbf880f9f    ; 0c7b0: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x3d003c36    ; 0c7b4: ds_bpermute_b32 v61, v54, v60
    dd 0xbfc60000    ; 0c7bc: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 0c7c0: s_wait_alu depctr_vm_vsrc(0)
    dd 0x22787b3c    ; 0c7c4: v_min_i32_e32 v60, v60, v61
    dd 0xbf8704a1    ; 0c7c8: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xd44a000e, 0x0202793b    ; 0c7cc: v_cmp_eq_u32_e64 s14, v59, v60
    dd 0x8b0d0e0d    ; 0c7d4: s_and_b32 s13, s13, s14
    dd 0xd501003c, 0x00350280    ; 0c7d8: v_cndmask_b32_e64 v60, 0, 1, s13
    dd 0xbf8704b1    ; 0c7e0: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xd44d000d, 0x02027880    ; 0c7e4: v_cmp_ne_u32_e64 s13, 0, v60
    dd 0xbf06800d    ; 0c7ec: s_cmp_eq_u32 s13, 0
    dd 0xbe8d080d    ; 0c7f0: s_ctz_i32_b32 s13, s13
    dd 0x98240d0f    ; 0c7f4: s_cselect_b32 s36, s15, s13
    dd 0xbfa0e69e    ; 0c7f8: s_branch 59038
    dd 0xbf870091    ; 0c7fc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003b, 0x005e74ff, 0x7fffffff    ; 0c800: v_cndmask_b32_e64 v59, 0x7fffffff, v58, s23
    dd 0x7e7802fa, 0xff01613b    ; 0c80c: v_mov_b32_dpp v60, v59 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0c814: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2276793b    ; 0c818: v_min_i32_e32 v59, v59, v60
    dd 0x7e7802fa, 0xff01623b    ; 0c81c: v_mov_b32_dpp v60, v59 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0c824: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2276793b    ; 0c828: v_min_i32_e32 v59, v59, v60
    dd 0x7e7802fa, 0xff01643b    ; 0c82c: v_mov_b32_dpp v60, v59 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0c834: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2276793b    ; 0c838: v_min_i32_e32 v59, v59, v60
    dd 0x7e7802fa, 0xff01683b    ; 0c83c: v_mov_b32_dpp v60, v59 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf870001    ; 0c844: s_delay_alu instid0(VALU_DEP_1)
    dd 0x2276793b    ; 0c848: v_min_i32_e32 v59, v59, v60
    dd 0xbf880f9f    ; 0c84c: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x3c003b36    ; 0c850: ds_bpermute_b32 v60, v54, v59
    dd 0xbfc60000    ; 0c858: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 0c85c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x2276793b    ; 0c860: v_min_i32_e32 v59, v59, v60
    dd 0xbf8704a1    ; 0c864: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x7c94773a    ; 0c868: v_cmp_eq_u32_e32 vcc_lo, v58, v59
    dd 0x8b026a17    ; 0c86c: s_and_b32 s2, s23, vcc_lo
    dd 0xd501003b, 0x00090280    ; 0c870: v_cndmask_b32_e64 v59, 0, 1, s2
    dd 0xbf8704b1    ; 0c878: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0x7c9a7680    ; 0c87c: v_cmp_ne_u32_e32 vcc_lo, 0, v59
    dd 0xbf06806a    ; 0c880: s_cmp_eq_u32 vcc_lo, 0
    dd 0xbe82086a    ; 0c884: s_ctz_i32_b32 s2, vcc_lo
    dd 0x9809020a    ; 0c888: s_cselect_b32 s9, s10, s2
    dd 0xbfa0e6e3    ; 0c88c: s_branch 59107
    dd 0xbf870091    ; 0c890: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003c, 0x003676ff, 0x7fffffff    ; 0c894: v_cndmask_b32_e64 v60, 0x7fffffff, v59, s13
    dd 0x7e7a02fa, 0xff01613c    ; 0c8a0: v_mov_b32_dpp v61, v60 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0c8a8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x22787b3c    ; 0c8ac: v_min_i32_e32 v60, v60, v61
    dd 0x7e7a02fa, 0xff01623c    ; 0c8b0: v_mov_b32_dpp v61, v60 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0c8b8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x22787b3c    ; 0c8bc: v_min_i32_e32 v60, v60, v61
    dd 0x7e7a02fa, 0xff01643c    ; 0c8c0: v_mov_b32_dpp v61, v60 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0c8c8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x22787b3c    ; 0c8cc: v_min_i32_e32 v60, v60, v61
    dd 0x7e7a02fa, 0xff01683c    ; 0c8d0: v_mov_b32_dpp v61, v60 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf870001    ; 0c8d8: s_delay_alu instid0(VALU_DEP_1)
    dd 0x22787b3c    ; 0c8dc: v_min_i32_e32 v60, v60, v61
    dd 0xbf880f9f    ; 0c8e0: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x3d003c36    ; 0c8e4: ds_bpermute_b32 v61, v54, v60
    dd 0xbfc60000    ; 0c8ec: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 0c8f0: s_wait_alu depctr_vm_vsrc(0)
    dd 0x22787b3c    ; 0c8f4: v_min_i32_e32 v60, v60, v61
    dd 0xbf8704a1    ; 0c8f8: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xd44a000e, 0x0202793b    ; 0c8fc: v_cmp_eq_u32_e64 s14, v59, v60
    dd 0x8b0d0e0d    ; 0c904: s_and_b32 s13, s13, s14
    dd 0xd501003c, 0x00350280    ; 0c908: v_cndmask_b32_e64 v60, 0, 1, s13
    dd 0xbf8704b1    ; 0c910: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xd44d000d, 0x02027880    ; 0c914: v_cmp_ne_u32_e64 s13, 0, v60
    dd 0xbf06800d    ; 0c91c: s_cmp_eq_u32 s13, 0
    dd 0xbe8d080d    ; 0c920: s_ctz_i32_b32 s13, s13
    dd 0x98280d0f    ; 0c924: s_cselect_b32 s40, s15, s13
    dd 0xbfa0e7f1    ; 0c928: s_branch 59377
    dd 0xbf870091    ; 0c92c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003b, 0x005e74ff, 0x7fffffff    ; 0c930: v_cndmask_b32_e64 v59, 0x7fffffff, v58, s23
    dd 0x7e7802fa, 0xff01613b    ; 0c93c: v_mov_b32_dpp v60, v59 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0c944: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2276793b    ; 0c948: v_min_i32_e32 v59, v59, v60
    dd 0x7e7802fa, 0xff01623b    ; 0c94c: v_mov_b32_dpp v60, v59 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0c954: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2276793b    ; 0c958: v_min_i32_e32 v59, v59, v60
    dd 0x7e7802fa, 0xff01643b    ; 0c95c: v_mov_b32_dpp v60, v59 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0c964: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2276793b    ; 0c968: v_min_i32_e32 v59, v59, v60
    dd 0x7e7802fa, 0xff01683b    ; 0c96c: v_mov_b32_dpp v60, v59 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf870001    ; 0c974: s_delay_alu instid0(VALU_DEP_1)
    dd 0x2276793b    ; 0c978: v_min_i32_e32 v59, v59, v60
    dd 0xbf880f9f    ; 0c97c: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x3c003b36    ; 0c980: ds_bpermute_b32 v60, v54, v59
    dd 0xbfc60000    ; 0c988: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 0c98c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x2276793b    ; 0c990: v_min_i32_e32 v59, v59, v60
    dd 0xbf8704a1    ; 0c994: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x7c94773a    ; 0c998: v_cmp_eq_u32_e32 vcc_lo, v58, v59
    dd 0x8b026a17    ; 0c99c: s_and_b32 s2, s23, vcc_lo
    dd 0xd501003b, 0x00090280    ; 0c9a0: v_cndmask_b32_e64 v59, 0, 1, s2
    dd 0xbf8704b1    ; 0c9a8: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0x7c9a7680    ; 0c9ac: v_cmp_ne_u32_e32 vcc_lo, 0, v59
    dd 0xbf06806a    ; 0c9b0: s_cmp_eq_u32 vcc_lo, 0
    dd 0xbe82086a    ; 0c9b4: s_ctz_i32_b32 s2, vcc_lo
    dd 0x9809020a    ; 0c9b8: s_cselect_b32 s9, s10, s2
    dd 0xbfa0e835    ; 0c9bc: s_branch 59445
    dd 0xbf870091    ; 0c9c0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003c, 0x003676ff, 0x7fffffff    ; 0c9c4: v_cndmask_b32_e64 v60, 0x7fffffff, v59, s13
    dd 0x7e7a02fa, 0xff01613c    ; 0c9d0: v_mov_b32_dpp v61, v60 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0c9d8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x22787b3c    ; 0c9dc: v_min_i32_e32 v60, v60, v61
    dd 0x7e7a02fa, 0xff01623c    ; 0c9e0: v_mov_b32_dpp v61, v60 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0c9e8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x22787b3c    ; 0c9ec: v_min_i32_e32 v60, v60, v61
    dd 0x7e7a02fa, 0xff01643c    ; 0c9f0: v_mov_b32_dpp v61, v60 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0c9f8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x22787b3c    ; 0c9fc: v_min_i32_e32 v60, v60, v61
    dd 0x7e7a02fa, 0xff01683c    ; 0ca00: v_mov_b32_dpp v61, v60 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf870001    ; 0ca08: s_delay_alu instid0(VALU_DEP_1)
    dd 0x22787b3c    ; 0ca0c: v_min_i32_e32 v60, v60, v61
    dd 0xbf880f9f    ; 0ca10: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x3d003c36    ; 0ca14: ds_bpermute_b32 v61, v54, v60
    dd 0xbfc60000    ; 0ca1c: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 0ca20: s_wait_alu depctr_vm_vsrc(0)
    dd 0x22787b3c    ; 0ca24: v_min_i32_e32 v60, v60, v61
    dd 0xbf8704a1    ; 0ca28: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xd44a000e, 0x0202793b    ; 0ca2c: v_cmp_eq_u32_e64 s14, v59, v60
    dd 0x8b0d0e0d    ; 0ca34: s_and_b32 s13, s13, s14
    dd 0xd501003c, 0x00350280    ; 0ca38: v_cndmask_b32_e64 v60, 0, 1, s13
    dd 0xbf8704b1    ; 0ca40: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xd44d000d, 0x02027880    ; 0ca44: v_cmp_ne_u32_e64 s13, 0, v60
    dd 0xbf06800d    ; 0ca4c: s_cmp_eq_u32 s13, 0
    dd 0xbe8d080d    ; 0ca50: s_ctz_i32_b32 s13, s13
    dd 0x982c0d0f    ; 0ca54: s_cselect_b32 s44, s15, s13
    dd 0xbfa0e943    ; 0ca58: s_branch 59715
    dd 0xbf870091    ; 0ca5c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003b, 0x005e74ff, 0x7fffffff    ; 0ca60: v_cndmask_b32_e64 v59, 0x7fffffff, v58, s23
    dd 0x7e7802fa, 0xff01613b    ; 0ca6c: v_mov_b32_dpp v60, v59 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0ca74: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2276793b    ; 0ca78: v_min_i32_e32 v59, v59, v60
    dd 0x7e7802fa, 0xff01623b    ; 0ca7c: v_mov_b32_dpp v60, v59 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0ca84: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2276793b    ; 0ca88: v_min_i32_e32 v59, v59, v60
    dd 0x7e7802fa, 0xff01643b    ; 0ca8c: v_mov_b32_dpp v60, v59 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0ca94: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2276793b    ; 0ca98: v_min_i32_e32 v59, v59, v60
    dd 0x7e7802fa, 0xff01683b    ; 0ca9c: v_mov_b32_dpp v60, v59 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf870001    ; 0caa4: s_delay_alu instid0(VALU_DEP_1)
    dd 0x2276793b    ; 0caa8: v_min_i32_e32 v59, v59, v60
    dd 0xbf880f9f    ; 0caac: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x3c003b36    ; 0cab0: ds_bpermute_b32 v60, v54, v59
    dd 0xbfc60000    ; 0cab8: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 0cabc: s_wait_alu depctr_vm_vsrc(0)
    dd 0x2276793b    ; 0cac0: v_min_i32_e32 v59, v59, v60
    dd 0xbf8704a1    ; 0cac4: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x7c94773a    ; 0cac8: v_cmp_eq_u32_e32 vcc_lo, v58, v59
    dd 0x8b026a17    ; 0cacc: s_and_b32 s2, s23, vcc_lo
    dd 0xd501003b, 0x00090280    ; 0cad0: v_cndmask_b32_e64 v59, 0, 1, s2
    dd 0xbf8704b1    ; 0cad8: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0x7c9a7680    ; 0cadc: v_cmp_ne_u32_e32 vcc_lo, 0, v59
    dd 0xbf06806a    ; 0cae0: s_cmp_eq_u32 vcc_lo, 0
    dd 0xbe82086a    ; 0cae4: s_ctz_i32_b32 s2, vcc_lo
    dd 0x9809020a    ; 0cae8: s_cselect_b32 s9, s10, s2
    dd 0xbfa0e987    ; 0caec: s_branch 59783
    dd 0xbf870091    ; 0caf0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003c, 0x003676ff, 0x7fffffff    ; 0caf4: v_cndmask_b32_e64 v60, 0x7fffffff, v59, s13
    dd 0x7e7a02fa, 0xff01613c    ; 0cb00: v_mov_b32_dpp v61, v60 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0cb08: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x22787b3c    ; 0cb0c: v_min_i32_e32 v60, v60, v61
    dd 0x7e7a02fa, 0xff01623c    ; 0cb10: v_mov_b32_dpp v61, v60 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0cb18: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x22787b3c    ; 0cb1c: v_min_i32_e32 v60, v60, v61
    dd 0x7e7a02fa, 0xff01643c    ; 0cb20: v_mov_b32_dpp v61, v60 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0cb28: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x22787b3c    ; 0cb2c: v_min_i32_e32 v60, v60, v61
    dd 0x7e7a02fa, 0xff01683c    ; 0cb30: v_mov_b32_dpp v61, v60 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf870001    ; 0cb38: s_delay_alu instid0(VALU_DEP_1)
    dd 0x22787b3c    ; 0cb3c: v_min_i32_e32 v60, v60, v61
    dd 0xbf880f9f    ; 0cb40: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x3d003c36    ; 0cb44: ds_bpermute_b32 v61, v54, v60
    dd 0xbfc60000    ; 0cb4c: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 0cb50: s_wait_alu depctr_vm_vsrc(0)
    dd 0x22787b3c    ; 0cb54: v_min_i32_e32 v60, v60, v61
    dd 0xbf8704a1    ; 0cb58: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xd44a000e, 0x0202793b    ; 0cb5c: v_cmp_eq_u32_e64 s14, v59, v60
    dd 0x8b0d0e0d    ; 0cb64: s_and_b32 s13, s13, s14
    dd 0xd501003c, 0x00350280    ; 0cb68: v_cndmask_b32_e64 v60, 0, 1, s13
    dd 0xbf8704b1    ; 0cb70: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xd44d000d, 0x02027880    ; 0cb74: v_cmp_ne_u32_e64 s13, 0, v60
    dd 0xbf06800d    ; 0cb7c: s_cmp_eq_u32 s13, 0
    dd 0xbe8d080d    ; 0cb80: s_ctz_i32_b32 s13, s13
    dd 0x98300d0f    ; 0cb84: s_cselect_b32 s48, s15, s13
    dd 0xbfa0ea95    ; 0cb88: s_branch 60053
    dd 0xbf870091    ; 0cb8c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003b, 0x005e50ff, 0x7fffffff    ; 0cb90: v_cndmask_b32_e64 v59, 0x7fffffff, v40, s23
    dd 0x7e7802fa, 0xff01613b    ; 0cb9c: v_mov_b32_dpp v60, v59 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0cba4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2276793b    ; 0cba8: v_min_i32_e32 v59, v59, v60
    dd 0x7e7802fa, 0xff01623b    ; 0cbac: v_mov_b32_dpp v60, v59 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0cbb4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2276793b    ; 0cbb8: v_min_i32_e32 v59, v59, v60
    dd 0x7e7802fa, 0xff01643b    ; 0cbbc: v_mov_b32_dpp v60, v59 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0cbc4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2276793b    ; 0cbc8: v_min_i32_e32 v59, v59, v60
    dd 0x7e7802fa, 0xff01683b    ; 0cbcc: v_mov_b32_dpp v60, v59 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf870001    ; 0cbd4: s_delay_alu instid0(VALU_DEP_1)
    dd 0x2276793b    ; 0cbd8: v_min_i32_e32 v59, v59, v60
    dd 0xbf880f9f    ; 0cbdc: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x3c003b36    ; 0cbe0: ds_bpermute_b32 v60, v54, v59
    dd 0xbfc60000    ; 0cbe8: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 0cbec: s_wait_alu depctr_vm_vsrc(0)
    dd 0x2276793b    ; 0cbf0: v_min_i32_e32 v59, v59, v60
    dd 0xbf8704a1    ; 0cbf4: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x7c947728    ; 0cbf8: v_cmp_eq_u32_e32 vcc_lo, v40, v59
    dd 0x8b026a17    ; 0cbfc: s_and_b32 s2, s23, vcc_lo
    dd 0xd501003b, 0x00090280    ; 0cc00: v_cndmask_b32_e64 v59, 0, 1, s2
    dd 0xbf8704b1    ; 0cc08: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0x7c9a7680    ; 0cc0c: v_cmp_ne_u32_e32 vcc_lo, 0, v59
    dd 0xbf06806a    ; 0cc10: s_cmp_eq_u32 vcc_lo, 0
    dd 0xbe82086a    ; 0cc14: s_ctz_i32_b32 s2, vcc_lo
    dd 0x9809020a    ; 0cc18: s_cselect_b32 s9, s10, s2
    dd 0xbfa0ead9    ; 0cc1c: s_branch 60121
    dd 0xbf870091    ; 0cc20: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003c, 0x003676ff, 0x7fffffff    ; 0cc24: v_cndmask_b32_e64 v60, 0x7fffffff, v59, s13
    dd 0x7e7a02fa, 0xff01613c    ; 0cc30: v_mov_b32_dpp v61, v60 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0cc38: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x22787b3c    ; 0cc3c: v_min_i32_e32 v60, v60, v61
    dd 0x7e7a02fa, 0xff01623c    ; 0cc40: v_mov_b32_dpp v61, v60 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0cc48: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x22787b3c    ; 0cc4c: v_min_i32_e32 v60, v60, v61
    dd 0x7e7a02fa, 0xff01643c    ; 0cc50: v_mov_b32_dpp v61, v60 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0cc58: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x22787b3c    ; 0cc5c: v_min_i32_e32 v60, v60, v61
    dd 0x7e7a02fa, 0xff01683c    ; 0cc60: v_mov_b32_dpp v61, v60 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf870001    ; 0cc68: s_delay_alu instid0(VALU_DEP_1)
    dd 0x22787b3c    ; 0cc6c: v_min_i32_e32 v60, v60, v61
    dd 0xbf880f9f    ; 0cc70: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x3d003c36    ; 0cc74: ds_bpermute_b32 v61, v54, v60
    dd 0xbfc60000    ; 0cc7c: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 0cc80: s_wait_alu depctr_vm_vsrc(0)
    dd 0x22787b3c    ; 0cc84: v_min_i32_e32 v60, v60, v61
    dd 0xbf8704a1    ; 0cc88: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xd44a000e, 0x0202793b    ; 0cc8c: v_cmp_eq_u32_e64 s14, v59, v60
    dd 0x8b0d0e0d    ; 0cc94: s_and_b32 s13, s13, s14
    dd 0xd501003c, 0x00350280    ; 0cc98: v_cndmask_b32_e64 v60, 0, 1, s13
    dd 0xbf8704b1    ; 0cca0: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xd44d000d, 0x02027880    ; 0cca4: v_cmp_ne_u32_e64 s13, 0, v60
    dd 0xbf06800d    ; 0ccac: s_cmp_eq_u32 s13, 0
    dd 0xbe8d080d    ; 0ccb0: s_ctz_i32_b32 s13, s13
    dd 0x98490d0f    ; 0ccb4: s_cselect_b32 s73, s15, s13
    dd 0xbfa0ebea    ; 0ccb8: s_branch 60394
    dd 0xbf870091    ; 0ccbc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003b, 0x005e74ff, 0x7fffffff    ; 0ccc0: v_cndmask_b32_e64 v59, 0x7fffffff, v58, s23
    dd 0x7e7802fa, 0xff01613b    ; 0cccc: v_mov_b32_dpp v60, v59 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0ccd4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2276793b    ; 0ccd8: v_min_i32_e32 v59, v59, v60
    dd 0x7e7802fa, 0xff01623b    ; 0ccdc: v_mov_b32_dpp v60, v59 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0cce4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2276793b    ; 0cce8: v_min_i32_e32 v59, v59, v60
    dd 0x7e7802fa, 0xff01643b    ; 0ccec: v_mov_b32_dpp v60, v59 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0ccf4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2276793b    ; 0ccf8: v_min_i32_e32 v59, v59, v60
    dd 0x7e7802fa, 0xff01683b    ; 0ccfc: v_mov_b32_dpp v60, v59 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf870001    ; 0cd04: s_delay_alu instid0(VALU_DEP_1)
    dd 0x2276793b    ; 0cd08: v_min_i32_e32 v59, v59, v60
    dd 0xbf880f9f    ; 0cd0c: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x3c003b36    ; 0cd10: ds_bpermute_b32 v60, v54, v59
    dd 0xbfc60000    ; 0cd18: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 0cd1c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x2276793b    ; 0cd20: v_min_i32_e32 v59, v59, v60
    dd 0xbf8704a1    ; 0cd24: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x7c94773a    ; 0cd28: v_cmp_eq_u32_e32 vcc_lo, v58, v59
    dd 0x8b026a17    ; 0cd2c: s_and_b32 s2, s23, vcc_lo
    dd 0xd501003b, 0x00090280    ; 0cd30: v_cndmask_b32_e64 v59, 0, 1, s2
    dd 0xbf8704b1    ; 0cd38: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0x7c9a7680    ; 0cd3c: v_cmp_ne_u32_e32 vcc_lo, 0, v59
    dd 0xbf06806a    ; 0cd40: s_cmp_eq_u32 vcc_lo, 0
    dd 0xbe82086a    ; 0cd44: s_ctz_i32_b32 s2, vcc_lo
    dd 0x9809020a    ; 0cd48: s_cselect_b32 s9, s10, s2
    dd 0xbfa0ec2e    ; 0cd4c: s_branch 60462
    dd 0xbf870091    ; 0cd50: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010029, 0x000e50ff, 0x7fffffff    ; 0cd54: v_cndmask_b32_e64 v41, 0x7fffffff, v40, s3
    dd 0x7e5402fa, 0xff016129    ; 0cd60: v_mov_b32_dpp v42, v41 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0cd68: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x22525529    ; 0cd6c: v_min_i32_e32 v41, v41, v42
    dd 0x7e5402fa, 0xff016229    ; 0cd70: v_mov_b32_dpp v42, v41 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0cd78: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x22525529    ; 0cd7c: v_min_i32_e32 v41, v41, v42
    dd 0x7e5402fa, 0xff016429    ; 0cd80: v_mov_b32_dpp v42, v41 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0cd88: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x22525529    ; 0cd8c: v_min_i32_e32 v41, v41, v42
    dd 0x7e5402fa, 0xff016829    ; 0cd90: v_mov_b32_dpp v42, v41 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf870001    ; 0cd98: s_delay_alu instid0(VALU_DEP_1)
    dd 0x22525529    ; 0cd9c: v_min_i32_e32 v41, v41, v42
    dd 0xbf880f9f    ; 0cda0: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x2a002936    ; 0cda4: ds_bpermute_b32 v42, v54, v41
    dd 0xbfc60000    ; 0cdac: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 0cdb0: s_wait_alu depctr_vm_vsrc(0)
    dd 0x22525529    ; 0cdb4: v_min_i32_e32 v41, v41, v42
    dd 0xbf8704a1    ; 0cdb8: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xd44a0004, 0x02025328    ; 0cdbc: v_cmp_eq_u32_e64 s4, v40, v41
    dd 0x8b030403    ; 0cdc4: s_and_b32 s3, s3, s4
    dd 0xd5010029, 0x000d0280    ; 0cdc8: v_cndmask_b32_e64 v41, 0, 1, s3
    dd 0xbf8704b1    ; 0cdd0: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xd44d0003, 0x02025280    ; 0cdd4: v_cmp_ne_u32_e64 s3, 0, v41
    dd 0xbf068003    ; 0cddc: s_cmp_eq_u32 s3, 0
    dd 0xbe830803    ; 0cde0: s_ctz_i32_b32 s3, s3
    dd 0x984a0305    ; 0cde4: s_cselect_b32 s74, s5, s3
    dd 0xbfa0ed3c    ; 0cde8: s_branch 60732
    dd 0xbf870091    ; 0cdec: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501000f, 0x005e1cff, 0x7fffffff    ; 0cdf0: v_cndmask_b32_e64 v15, 0x7fffffff, v14, s23
    dd 0x7e2002fa, 0xff01610f    ; 0cdfc: v_mov_b32_dpp v16, v15 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0ce04: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x221e210f    ; 0ce08: v_min_i32_e32 v15, v15, v16
    dd 0x7e2002fa, 0xff01620f    ; 0ce0c: v_mov_b32_dpp v16, v15 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0ce14: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x221e210f    ; 0ce18: v_min_i32_e32 v15, v15, v16
    dd 0x7e2002fa, 0xff01640f    ; 0ce1c: v_mov_b32_dpp v16, v15 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0ce24: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x221e210f    ; 0ce28: v_min_i32_e32 v15, v15, v16
    dd 0x7e2002fa, 0xff01680f    ; 0ce2c: v_mov_b32_dpp v16, v15 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf870001    ; 0ce34: s_delay_alu instid0(VALU_DEP_1)
    dd 0x221e210f    ; 0ce38: v_min_i32_e32 v15, v15, v16
    dd 0xbf880f9f    ; 0ce3c: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x10000f36    ; 0ce40: ds_bpermute_b32 v16, v54, v15
    dd 0xbfc60000    ; 0ce48: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 0ce4c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x221e210f    ; 0ce50: v_min_i32_e32 v15, v15, v16
    dd 0xbf8704a1    ; 0ce54: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xd44a0007, 0x02021f0e    ; 0ce58: v_cmp_eq_u32_e64 s7, v14, v15
    dd 0x8b070717    ; 0ce60: s_and_b32 s7, s23, s7
    dd 0xd501000f, 0x001d0280    ; 0ce64: v_cndmask_b32_e64 v15, 0, 1, s7
    dd 0xbf8704b1    ; 0ce6c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xd44d0007, 0x02021e80    ; 0ce70: v_cmp_ne_u32_e64 s7, 0, v15
    dd 0xbf068007    ; 0ce78: s_cmp_eq_u32 s7, 0
    dd 0xbe870807    ; 0ce7c: s_ctz_i32_b32 s7, s7
    dd 0x98140716    ; 0ce80: s_cselect_b32 s20, s22, s7
    dd 0xbfa0ed7d    ; 0ce84: s_branch 60797
    dd 0xbf880f9f    ; 0ce88: s_wait_alu depctr_va_vdst(0)
    dd 0xee06807c, 0x05080000, 0x00000006    ; 0ce8c: global_store_b32 v[6:7], v10, off scope:SCOPE_DEV
    dd 0xbfc50000    ; 0ce98: s_wait_xcnt 0x0
    dd 0xee06807c, 0x01880000, 0x00000004    ; 0ce9c: global_store_b32 v[4:5], v3, off scope:SCOPE_DEV
    dd 0xbfc50000    ; 0cea8: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 0ceac: s_wait_alu depctr_vm_vsrc(0)
    dd 0x32060483    ; 0ceb0: v_lshrrev_b32_e32 v3, 3, v2
    dd 0xd5180002, 0x02010302    ; 0ceb4: v_lshlrev_b32_e64 v2, v2, 1
    dd 0xbf870092    ; 0cebc: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x36060684    ; 0cec0: v_and_b32_e32 v3, 4, v3
    dd 0xd60b0003, 0x040d190a    ; 0cec4: v_mad_u32_u24 v3, v10, 12, v3
    dd 0xbf880f9f    ; 0cecc: s_wait_alu depctr_va_vdst(0)
    dd 0xd8286200, 0x00000203    ; 0ced0: ds_or_b32 v3, v2 offset:25088
    dd 0x8c7e067e    ; 0ced8: s_or_b32 exec_lo, exec_lo, s6
    dd 0x8b020102    ; 0cedc: s_and_b32 s2, s2, s1
    dd 0xbe810080    ; 0cee0: s_mov_b32 s1, 0
    dd 0xbe862002    ; 0cee4: s_and_saveexec_b32 s6, s2
    dd 0xbf870009    ; 0cee8: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8d02067e    ; 0ceec: s_xor_b32 s2, exec_lo, s6
    dd 0xbfa5004e    ; 0cef0: s_cbranch_execz 78
    dd 0xbf88ff83    ; 0cef4: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd60b0002, 0x04050734    ; 0cef8: v_mad_u32_u24 v2, v52, 3, v1
    dd 0x7e060280    ; 0cf00: v_mov_b32_e32 v3, 0
    dd 0xa006800c    ; 0cf04: s_add_f32 s6, s12, 0
    dd 0x8b01467e    ; 0cf08: s_and_b32 s1, exec_lo, s70
    dd 0xbf870112    ; 0cf0c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x30140482    ; 0cf10: v_lshlrev_b32_e32 v10, 2, v2
    dd 0x50080404    ; 0cf14: v_add_nc_u64_e32 v[4:5], s[4:5], v[2:3]
    dd 0xa0041006    ; 0cf18: s_add_f32 s4, s6, s16
    dd 0xbf881f9f    ; 0cf1c: s_wait_alu depctr_va_vdst(1)
    dd 0xd8347400, 0x0000080a    ; 0cf20: ds_store_b32 v10, v8 offset:29696
    dd 0xa0030304    ; 0cf28: s_add_f32 s3, s4, s3
    dd 0x3e080882    ; 0cf2c: v_lshlrev_b64_e32 v[4:5], 2, v[4:5]
    dd 0xbf87009a    ; 0cf30: s_delay_alu instid0(SALU_CYCLE_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xa003ff03, 0x1e3ce508    ; 0cf34: s_add_f32 s3, s3, 0x1e3ce508
    dd 0x500c0836    ; 0cf3c: v_add_nc_u64_e32 v[6:7], s[54:55], v[4:5]
    dd 0x50080838    ; 0cf40: v_add_nc_u64_e32 v[4:5], s[56:57], v[4:5]
    dd 0xbf870129    ; 0cf44: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xd6fc7c03, 0x04240603    ; 0cf48: v_div_scale_f32 v3, null, s3, s3, v9
    dd 0xd6fc6a0b, 0x04240709    ; 0cf50: v_div_scale_f32 v11, vcc_lo, v9, s3, v9
    dd 0x7e1a5503    ; 0cf58: v_rcp_f32_e32 v13, v3
    dd 0x7e000000    ; 0cf5c: v_nop
    dd 0xbf870095    ; 0cf60: s_delay_alu instid0(TRANS32_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd613000e, 0x23ca1b03    ; 0cf64: v_fma_f32 v14, -v3, v13, 1.0
    dd 0x561a1b0e    ; 0cf6c: v_fmac_f32_e32 v13, v14, v13
    dd 0xbf870091    ; 0cf70: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x101c1b0b    ; 0cf74: v_mul_f32_e32 v14, v11, v13
    dd 0xd613000f, 0x242e1d03    ; 0cf78: v_fma_f32 v15, -v3, v14, v11
    dd 0xbf870091    ; 0cf80: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x561c1b0f    ; 0cf84: v_fmac_f32_e32 v14, v15, v13
    dd 0xd6130003, 0x242e1d03    ; 0cf88: v_fma_f32 v3, -v3, v14, v11
    dd 0xbf870091    ; 0cf90: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6370003, 0x043a1b03    ; 0cf94: v_div_fmas_f32 v3, v3, v13, v14
    dd 0xd6270003, 0x04240703    ; 0cf9c: v_div_fixup_f32 v3, v3, s3, v9
    dd 0xbf870001    ; 0cfa4: s_delay_alu instid0(VALU_DEP_1)
    dd 0x10060645    ; 0cfa8: v_mul_f32_e32 v3, s69, v3
    dd 0xbeea0001    ; 0cfac: s_mov_b32 vcc_lo, s1
    dd 0xbfa30015    ; 0cfb0: s_cbranch_vccz 21
    dd 0xbe81007e    ; 0cfb4: s_mov_b32 s1, exec_lo
    dd 0xbf880f9f    ; 0cfb8: s_wait_alu depctr_va_vdst(0)
    dd 0xee06807c, 0x04000000, 0x00000006    ; 0cfbc: global_store_b32 v[6:7], v8, off
    dd 0xee06807c, 0x01800000, 0x00000004    ; 0cfc8: global_store_b32 v[4:5], v3, off
    dd 0xbfc50000    ; 0cfd4: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 0cfd8: s_wait_alu depctr_vm_vsrc(0)
    dd 0x380814ff, 0x00011c00    ; 0cfdc: v_or_b32_e32 v4, 0x11c00, v10
    dd 0x4a0a14ff, 0x00011d80    ; 0cfe4: v_add_nc_u32_e32 v5, 0x11d80, v10
    dd 0xbf881f9f    ; 0cfec: s_wait_alu depctr_va_vdst(1)
    dd 0xd8340000, 0x00000804    ; 0cff0: ds_store_b32 v4, v8
    dd 0xbf880f9f    ; 0cff8: s_wait_alu depctr_va_vdst(0)
    dd 0xd8340000, 0x00000305    ; 0cffc: ds_store_b32 v5, v3
    dd 0xbfa00009    ; 0d004: s_branch 9
    dd 0xbe81007e    ; 0d008: s_mov_b32 s1, exec_lo
    dd 0xbf880f9f    ; 0d00c: s_wait_alu depctr_va_vdst(0)
    dd 0xee06807c, 0x04080000, 0x00000006    ; 0d010: global_store_b32 v[6:7], v8, off scope:SCOPE_DEV
    dd 0xbfc50000    ; 0d01c: s_wait_xcnt 0x0
    dd 0xee06807c, 0x01880000, 0x00000004    ; 0d020: global_store_b32 v[4:5], v3, off scope:SCOPE_DEV
    dd 0xbfc50000    ; 0d02c: s_wait_xcnt 0x0
    dd 0x8c7e027e    ; 0d030: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbf870009    ; 0d034: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b187e01    ; 0d038: s_and_b32 s24, s1, exec_lo
    dd 0x8c7e0a7e    ; 0d03c: s_or_b32 exec_lo, exec_lo, s10
    dd 0xbfa0e3aa    ; 0d040: s_branch 58282
    dd 0xbf870091    ; 0d044: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010019, 0x001630ff, 0x7fffffff    ; 0d048: v_cndmask_b32_e64 v25, 0x7fffffff, v24, s5
    dd 0x7e3402fa, 0xff016119    ; 0d054: v_mov_b32_dpp v26, v25 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0d05c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x22323519    ; 0d060: v_min_i32_e32 v25, v25, v26
    dd 0x7e3402fa, 0xff016219    ; 0d064: v_mov_b32_dpp v26, v25 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0d06c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x22323519    ; 0d070: v_min_i32_e32 v25, v25, v26
    dd 0x7e3402fa, 0xff016419    ; 0d074: v_mov_b32_dpp v26, v25 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0d07c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x22323519    ; 0d080: v_min_i32_e32 v25, v25, v26
    dd 0x7e3402fa, 0xff016819    ; 0d084: v_mov_b32_dpp v26, v25 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf8700d1    ; 0d08c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_4) | instid1(VALU_DEP_1)
    dd 0x22323519    ; 0d090: v_min_i32_e32 v25, v25, v26
    dd 0xbf880f9f    ; 0d094: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x1a00190d    ; 0d098: ds_bpermute_b32 v26, v13, v25
    dd 0xbfc60000    ; 0d0a0: s_wait_dscnt 0x0
    dd 0x22323519    ; 0d0a4: v_min_i32_e32 v25, v25, v26
    dd 0xd44a0006, 0x02023318    ; 0d0a8: v_cmp_eq_u32_e64 s6, v24, v25
    dd 0x8b050605    ; 0d0b0: s_and_b32 s5, s5, s6
    dd 0xbf88ff83    ; 0d0b4: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd5010019, 0x00150280    ; 0d0b8: v_cndmask_b32_e64 v25, 0, 1, s5
    dd 0xbf8704b1    ; 0d0c0: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xd44d0005, 0x02023280    ; 0d0c4: v_cmp_ne_u32_e64 s5, 0, v25
    dd 0xbf068005    ; 0d0cc: s_cmp_eq_u32 s5, 0
    dd 0xbe850805    ; 0d0d0: s_ctz_i32_b32 s5, s5
    dd 0x98060507    ; 0d0d4: s_cselect_b32 s6, s7, s5
    dd 0xbfa0f944    ; 0d0d8: s_branch 63812
    dd 0xbf870091    ; 0d0dc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010017, 0x00162cff, 0x7fffffff    ; 0d0e0: v_cndmask_b32_e64 v23, 0x7fffffff, v22, s5
    dd 0x7e3002fa, 0xff016117    ; 0d0ec: v_mov_b32_dpp v24, v23 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0d0f4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x222e3117    ; 0d0f8: v_min_i32_e32 v23, v23, v24
    dd 0x7e3002fa, 0xff016217    ; 0d0fc: v_mov_b32_dpp v24, v23 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0d104: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x222e3117    ; 0d108: v_min_i32_e32 v23, v23, v24
    dd 0x7e3002fa, 0xff016417    ; 0d10c: v_mov_b32_dpp v24, v23 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0d114: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x222e3117    ; 0d118: v_min_i32_e32 v23, v23, v24
    dd 0x7e3002fa, 0xff016817    ; 0d11c: v_mov_b32_dpp v24, v23 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf8700d1    ; 0d124: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_4) | instid1(VALU_DEP_1)
    dd 0x222e3117    ; 0d128: v_min_i32_e32 v23, v23, v24
    dd 0xbf880f9f    ; 0d12c: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x1800170d    ; 0d130: ds_bpermute_b32 v24, v13, v23
    dd 0xbfc60000    ; 0d138: s_wait_dscnt 0x0
    dd 0x222e3117    ; 0d13c: v_min_i32_e32 v23, v23, v24
    dd 0xd44a0006, 0x02022f16    ; 0d140: v_cmp_eq_u32_e64 s6, v22, v23
    dd 0x8b050605    ; 0d148: s_and_b32 s5, s5, s6
    dd 0xbf88ff83    ; 0d14c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd5010017, 0x00150280    ; 0d150: v_cndmask_b32_e64 v23, 0, 1, s5
    dd 0xbf8704b1    ; 0d158: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xd44d0005, 0x02022e80    ; 0d15c: v_cmp_ne_u32_e64 s5, 0, v23
    dd 0xbf068005    ; 0d164: s_cmp_eq_u32 s5, 0
    dd 0xbe850805    ; 0d168: s_ctz_i32_b32 s5, s5
    dd 0x98060507    ; 0d16c: s_cselect_b32 s6, s7, s5
    dd 0xbfa0f962    ; 0d170: s_branch 63842
    dd 0xbf870091    ; 0d174: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010019, 0x001630ff, 0x7fffffff    ; 0d178: v_cndmask_b32_e64 v25, 0x7fffffff, v24, s5
    dd 0x7e3402fa, 0xff016119    ; 0d184: v_mov_b32_dpp v26, v25 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0d18c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x22323519    ; 0d190: v_min_i32_e32 v25, v25, v26
    dd 0x7e3402fa, 0xff016219    ; 0d194: v_mov_b32_dpp v26, v25 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0d19c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x22323519    ; 0d1a0: v_min_i32_e32 v25, v25, v26
    dd 0x7e3402fa, 0xff016419    ; 0d1a4: v_mov_b32_dpp v26, v25 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0d1ac: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x22323519    ; 0d1b0: v_min_i32_e32 v25, v25, v26
    dd 0x7e3402fa, 0xff016819    ; 0d1b4: v_mov_b32_dpp v26, v25 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf8700d1    ; 0d1bc: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_4) | instid1(VALU_DEP_1)
    dd 0x22323519    ; 0d1c0: v_min_i32_e32 v25, v25, v26
    dd 0xbf880f9f    ; 0d1c4: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x1a00190d    ; 0d1c8: ds_bpermute_b32 v26, v13, v25
    dd 0xbfc60000    ; 0d1d0: s_wait_dscnt 0x0
    dd 0x22323519    ; 0d1d4: v_min_i32_e32 v25, v25, v26
    dd 0xd44a0006, 0x02023318    ; 0d1d8: v_cmp_eq_u32_e64 s6, v24, v25
    dd 0x8b050605    ; 0d1e0: s_and_b32 s5, s5, s6
    dd 0xbf88ff83    ; 0d1e4: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd5010019, 0x00150280    ; 0d1e8: v_cndmask_b32_e64 v25, 0, 1, s5
    dd 0xbf8704b1    ; 0d1f0: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xd44d0005, 0x02023280    ; 0d1f4: v_cmp_ne_u32_e64 s5, 0, v25
    dd 0xbf068005    ; 0d1fc: s_cmp_eq_u32 s5, 0
    dd 0xbe850805    ; 0d200: s_ctz_i32_b32 s5, s5
    dd 0x98060507    ; 0d204: s_cselect_b32 s6, s7, s5
    dd 0xbfa0f9ac    ; 0d208: s_branch 63916
    dd 0xbf870091    ; 0d20c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010017, 0x00162cff, 0x7fffffff    ; 0d210: v_cndmask_b32_e64 v23, 0x7fffffff, v22, s5
    dd 0x7e3002fa, 0xff016117    ; 0d21c: v_mov_b32_dpp v24, v23 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0d224: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x222e3117    ; 0d228: v_min_i32_e32 v23, v23, v24
    dd 0x7e3002fa, 0xff016217    ; 0d22c: v_mov_b32_dpp v24, v23 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0d234: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x222e3117    ; 0d238: v_min_i32_e32 v23, v23, v24
    dd 0x7e3002fa, 0xff016417    ; 0d23c: v_mov_b32_dpp v24, v23 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0d244: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x222e3117    ; 0d248: v_min_i32_e32 v23, v23, v24
    dd 0x7e3002fa, 0xff016817    ; 0d24c: v_mov_b32_dpp v24, v23 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf8700d1    ; 0d254: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_4) | instid1(VALU_DEP_1)
    dd 0x222e3117    ; 0d258: v_min_i32_e32 v23, v23, v24
    dd 0xbf880f9f    ; 0d25c: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x1800170d    ; 0d260: ds_bpermute_b32 v24, v13, v23
    dd 0xbfc60000    ; 0d268: s_wait_dscnt 0x0
    dd 0x222e3117    ; 0d26c: v_min_i32_e32 v23, v23, v24
    dd 0xd44a0006, 0x02022f16    ; 0d270: v_cmp_eq_u32_e64 s6, v22, v23
    dd 0x8b050605    ; 0d278: s_and_b32 s5, s5, s6
    dd 0xbf88ff83    ; 0d27c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd5010017, 0x00150280    ; 0d280: v_cndmask_b32_e64 v23, 0, 1, s5
    dd 0xbf8704b1    ; 0d288: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xd44d0005, 0x02022e80    ; 0d28c: v_cmp_ne_u32_e64 s5, 0, v23
    dd 0xbf068005    ; 0d294: s_cmp_eq_u32 s5, 0
    dd 0xbe850805    ; 0d298: s_ctz_i32_b32 s5, s5
    dd 0x98060507    ; 0d29c: s_cselect_b32 s6, s7, s5
    dd 0xbfa0f9c9    ; 0d2a0: s_branch 63945
    dd 0xbf870091    ; 0d2a4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501000b, 0x001214ff, 0x7fffffff    ; 0d2a8: v_cndmask_b32_e64 v11, 0x7fffffff, v10, s4
    dd 0x7e2602fa, 0xff01610b    ; 0d2b4: v_mov_b32_dpp v19, v11 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0d2bc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2216270b    ; 0d2c0: v_min_i32_e32 v11, v11, v19
    dd 0x7e2602fa, 0xff01620b    ; 0d2c4: v_mov_b32_dpp v19, v11 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0d2cc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2216270b    ; 0d2d0: v_min_i32_e32 v11, v11, v19
    dd 0x7e2602fa, 0xff01640b    ; 0d2d4: v_mov_b32_dpp v19, v11 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0d2dc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2216270b    ; 0d2e0: v_min_i32_e32 v11, v11, v19
    dd 0x7e2602fa, 0xff01680b    ; 0d2e4: v_mov_b32_dpp v19, v11 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf8700d1    ; 0d2ec: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_4) | instid1(VALU_DEP_1)
    dd 0x2216270b    ; 0d2f0: v_min_i32_e32 v11, v11, v19
    dd 0xbf880f9f    ; 0d2f4: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x13000b0d    ; 0d2f8: ds_bpermute_b32 v19, v13, v11
    dd 0xbfc60000    ; 0d300: s_wait_dscnt 0x0
    dd 0x2216270b    ; 0d304: v_min_i32_e32 v11, v11, v19
    dd 0xd44a0006, 0x0202170a    ; 0d308: v_cmp_eq_u32_e64 s6, v10, v11
    dd 0x8b040604    ; 0d310: s_and_b32 s4, s4, s6
    dd 0xbf88ff83    ; 0d314: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd501000b, 0x00110280    ; 0d318: v_cndmask_b32_e64 v11, 0, 1, s4
    dd 0xbf8704b1    ; 0d320: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xd44d0004, 0x02021680    ; 0d324: v_cmp_ne_u32_e64 s4, 0, v11
    dd 0xbf068004    ; 0d32c: s_cmp_eq_u32 s4, 0
    dd 0xbe840804    ; 0d330: s_ctz_i32_b32 s4, s4
    dd 0x98080407    ; 0d334: s_cselect_b32 s8, s7, s4
    dd 0xbfa0fa12    ; 0d338: s_branch 64018
    dd 0xbf870091    ; 0d33c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010007, 0x001e0cff, 0x7fffffff    ; 0d340: v_cndmask_b32_e64 v7, 0x7fffffff, v6, s7
    dd 0x7e1002fa, 0xff016107    ; 0d34c: v_mov_b32_dpp v8, v7 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0d354: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x220e1107    ; 0d358: v_min_i32_e32 v7, v7, v8
    dd 0x7e1002fa, 0xff016207    ; 0d35c: v_mov_b32_dpp v8, v7 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0d364: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x220e1107    ; 0d368: v_min_i32_e32 v7, v7, v8
    dd 0x7e1002fa, 0xff016407    ; 0d36c: v_mov_b32_dpp v8, v7 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0d374: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x220e1107    ; 0d378: v_min_i32_e32 v7, v7, v8
    dd 0x7e1002fa, 0xff016807    ; 0d37c: v_mov_b32_dpp v8, v7 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf8700d1    ; 0d384: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_4) | instid1(VALU_DEP_1)
    dd 0x220e1107    ; 0d388: v_min_i32_e32 v7, v7, v8
    dd 0xbf880f9f    ; 0d38c: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x0800070d    ; 0d390: ds_bpermute_b32 v8, v13, v7
    dd 0xbfc60000    ; 0d398: s_wait_dscnt 0x0
    dd 0x220e1107    ; 0d39c: v_min_i32_e32 v7, v7, v8
    dd 0xd44a0002, 0x02020f06    ; 0d3a0: v_cmp_eq_u32_e64 s2, v6, v7
    dd 0x8b020207    ; 0d3a8: s_and_b32 s2, s7, s2
    dd 0xbf88ff83    ; 0d3ac: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd5010007, 0x00090280    ; 0d3b0: v_cndmask_b32_e64 v7, 0, 1, s2
    dd 0xbf8704b1    ; 0d3b8: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xd44d0002, 0x02020e80    ; 0d3bc: v_cmp_ne_u32_e64 s2, 0, v7
    dd 0xbf068002    ; 0d3c4: s_cmp_eq_u32 s2, 0
    dd 0xbe820802    ; 0d3c8: s_ctz_i32_b32 s2, s2
    dd 0x98150205    ; 0d3cc: s_cselect_b32 s21, s5, s2
    dd 0xbfa0fa15    ; 0d3d0: s_branch 64021
