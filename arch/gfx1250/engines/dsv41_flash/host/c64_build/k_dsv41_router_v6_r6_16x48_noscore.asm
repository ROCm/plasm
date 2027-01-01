; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT
; BF16 router, 16 x 48 tile, 97..384 rows, omits raw score stores on fast path.
; LDS 308240 B, kernarg 96 B, code 54080 B.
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
    dd 0xbfa2107a    ; 00058: s_cbranch_scc1 4218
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
    dd 0xbfa4106d    ; 0008c: s_cbranch_vccnz 4205
    dd 0x8103c73e    ; 00090: s_add_co_i32 s3, s62, -7
    dd 0xbf8704c9    ; 00094: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_3) | instid1(SALU_CYCLE_1)
    dd 0xbf0ac603    ; 00098: s_cmp_lt_u32 s3, -6
    dd 0x980380c1    ; 0009c: s_cselect_b32 s3, -1, 0
    dd 0xbf04813f    ; 000a0: s_cmp_lt_i32 s63, 1
    dd 0x980480c1    ; 000a4: s_cselect_b32 s4, -1, 0
    dd 0x8c030403    ; 000a8: s_or_b32 s3, s3, s4
    dd 0xbf870009    ; 000ac: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b037e03    ; 000b0: s_and_b32 s3, s3, exec_lo
    dd 0xbfa21063    ; 000b4: s_cbranch_scc1 4195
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
    dd 0xbfa2316e    ; 00108: s_cbranch_scc1 12654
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
    dd 0xee05807c, 0x0000000e, 0x00000002    ; 00254: global_load_b96 v[14:16], v[2:3], off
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
    dd 0xd6550011, 0x04060425    ; 003a0: v_add3_u32 v17, s37, v2, v1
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
    dd 0xdbfc0010, 0x06000001    ; 003f0: ds_load_b128 v[6:9], v1 offset:16
    dd 0xdbfc7400, 0x12000011    ; 003f8: ds_load_b128 v[18:21], v17 offset:29696
    dd 0xdbfc7410, 0x16000011    ; 00400: ds_load_b128 v[22:25], v17 offset:29712
    dd 0xdbfc0000, 0x02000001    ; 00408: ds_load_b128 v[2:5], v1
    dd 0xdbfc1100, 0x1a000001    ; 00410: ds_load_b128 v[26:29], v1 offset:4352
    dd 0xdbfc1110, 0x1e000001    ; 00418: ds_load_b128 v[30:33], v1 offset:4368
    dd 0xdbfc2200, 0x22000001    ; 00420: ds_load_b128 v[34:37], v1 offset:8704
    dd 0xdbfc2210, 0x26000001    ; 00428: ds_load_b128 v[38:41], v1 offset:8720
    dd 0xdbfc0040, 0x2a000001    ; 00430: ds_load_b128 v[42:45], v1 offset:64
    dd 0xdbfc0050, 0x2e000001    ; 00438: ds_load_b128 v[46:49], v1 offset:80
    dd 0xdbfc7440, 0x34000011    ; 00440: ds_load_b128 v[52:55], v17 offset:29760
    dd 0xdbfc7450, 0x38000011    ; 00448: ds_load_b128 v[56:59], v17 offset:29776
    dd 0xdbfc1150, 0x40000001    ; 00450: ds_load_b128 v[64:67], v1 offset:4432
    dd 0xdbfc1140, 0x3c000001    ; 00458: ds_load_b128 v[60:63], v1 offset:4416
    dd 0xdbfc2250, 0x48000001    ; 00460: ds_load_b128 v[72:75], v1 offset:8784
    dd 0xdbfc2240, 0x44000001    ; 00468: ds_load_b128 v[68:71], v1 offset:8768
    dd 0xdbfc7490, 0x50000011    ; 00470: ds_load_b128 v[80:83], v17 offset:29840
    dd 0xdbfc7480, 0x4c000011    ; 00478: ds_load_b128 v[76:79], v17 offset:29824
    dd 0xdbfc0090, 0x58000001    ; 00480: ds_load_b128 v[88:91], v1 offset:144
    dd 0xbfc6000f    ; 00488: s_wait_dscnt 0xf
    dd 0xcc62005c, 0x1a022502    ; 0048c: v_wmma_f32_16x16x32_bf16 v[92:99], v[2:9], v[18:25], 0
    dd 0xdbfc0080, 0x54000001    ; 00494: ds_load_b128 v[84:87], v1 offset:128
    dd 0xdbfc1190, 0x68000001    ; 0049c: ds_load_b128 v[104:107], v1 offset:4496
    dd 0xdbfc1180, 0x64000001    ; 004a4: ds_load_b128 v[100:103], v1 offset:4480
    dd 0xbf880f9f    ; 004ac: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc2290, 0x06000001    ; 004b0: ds_load_b128 v[6:9], v1 offset:8848
    dd 0xdbfc2280, 0x02000001    ; 004b8: ds_load_b128 v[2:5], v1 offset:8832
    dd 0xdbfc74d0, 0x70000011    ; 004c0: ds_load_b128 v[112:115], v17 offset:29904
    dd 0xdbfc74c0, 0x6c000011    ; 004c8: ds_load_b128 v[108:111], v17 offset:29888
    dd 0xbfc60014    ; 004d0: s_wait_dscnt 0x14
    dd 0xcc620074, 0x1a02251a    ; 004d4: v_wmma_f32_16x16x32_bf16 v[116:123], v[26:33], v[18:25], 0
    dd 0xbf880f9f    ; 004dc: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc00d0, 0x1e000001    ; 004e0: ds_load_b128 v[30:33], v1 offset:208
    dd 0xdbfc00c0, 0x1a000001    ; 004e8: ds_load_b128 v[26:29], v1 offset:192
    dd 0xdbfc11d0, 0x80000001    ; 004f0: ds_load_b128 v[128:131], v1 offset:4560
    dd 0xdbfc11c0, 0x7c000001    ; 004f8: ds_load_b128 v[124:127], v1 offset:4544
    dd 0xdbfc22d0, 0x88000001    ; 00500: ds_load_b128 v[136:139], v1 offset:8912
    dd 0xdbfc22c0, 0x84000001    ; 00508: ds_load_b128 v[132:135], v1 offset:8896
    dd 0xbfc60018    ; 00510: s_wait_dscnt 0x18
    dd 0xcc62008c, 0x1a022522    ; 00514: v_wmma_f32_16x16x32_bf16 v[140:147], v[34:41], v[18:25], 0
    dd 0xbfc60014    ; 0051c: s_wait_dscnt 0x14
    dd 0xcc62005c, 0x1d72692a    ; 00520: v_wmma_f32_16x16x32_bf16 v[92:99], v[42:49], v[52:59], v[92:99]
    dd 0xbfc60012    ; 00528: s_wait_dscnt 0x12
    dd 0xcc620074, 0x1dd2693c    ; 0052c: v_wmma_f32_16x16x32_bf16 v[116:123], v[60:67], v[52:59], v[116:123]
    dd 0xbfc60010    ; 00534: s_wait_dscnt 0x10
    dd 0xbf8703a7    ; 00538: s_delay_alu instid0(TRANS32_DEP_3) | instskip(SKIP_1) | instid1(TRANS32_DEP_3)
    dd 0xcc62008c, 0x1e326944    ; 0053c: v_wmma_f32_16x16x32_bf16 v[140:147], v[68:75], v[52:59], v[140:147]
    dd 0xbfc6000c    ; 00544: s_wait_dscnt 0xc
    dd 0xcc62005c, 0x1d729954    ; 00548: v_wmma_f32_16x16x32_bf16 v[92:99], v[84:91], v[76:83], v[92:99]
    dd 0xbfc6000a    ; 00550: s_wait_dscnt 0xa
    dd 0xbf8703a7    ; 00554: s_delay_alu instid0(TRANS32_DEP_3) | instskip(SKIP_1) | instid1(TRANS32_DEP_3)
    dd 0xcc620074, 0x1dd29964    ; 00558: v_wmma_f32_16x16x32_bf16 v[116:123], v[100:107], v[76:83], v[116:123]
    dd 0xbfc60008    ; 00560: s_wait_dscnt 0x8
    dd 0xcc62008c, 0x1e329902    ; 00564: v_wmma_f32_16x16x32_bf16 v[140:147], v[2:9], v[76:83], v[140:147]
    dd 0xbfc60004    ; 0056c: s_wait_dscnt 0x4
    dd 0xbf8703a7    ; 00570: s_delay_alu instid0(TRANS32_DEP_3) | instskip(SKIP_1) | instid1(TRANS32_DEP_3)
    dd 0xcc62005c, 0x1d72d91a    ; 00574: v_wmma_f32_16x16x32_bf16 v[92:99], v[26:33], v[108:115], v[92:99]
    dd 0xbfc60002    ; 0057c: s_wait_dscnt 0x2
    dd 0xcc620074, 0x1dd2d97c    ; 00580: v_wmma_f32_16x16x32_bf16 v[116:123], v[124:131], v[108:115], v[116:123]
    dd 0xbfc60000    ; 00588: s_wait_dscnt 0x0
    dd 0xbf870007    ; 0058c: s_delay_alu instid0(TRANS32_DEP_3)
    dd 0xcc62008c, 0x1e32d984    ; 00590: v_wmma_f32_16x16x32_bf16 v[140:147], v[132:139], v[108:115], v[140:147]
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
    dd 0xbf883f9f    ; 005ec: s_wait_alu depctr_va_vdst(3)
    dd 0xdbfc3310, 0x06000001    ; 005f0: ds_load_b128 v[6:9], v1 offset:13072
    dd 0xdbfc8500, 0x12000011    ; 005f8: ds_load_b128 v[18:21], v17 offset:34048
    dd 0xdbfc8510, 0x16000011    ; 00600: ds_load_b128 v[22:25], v17 offset:34064
    dd 0xdbfc3300, 0x02000001    ; 00608: ds_load_b128 v[2:5], v1 offset:13056
    dd 0xbf882f9f    ; 00610: s_wait_alu depctr_va_vdst(2)
    dd 0xdbfc4400, 0x1a000001    ; 00614: ds_load_b128 v[26:29], v1 offset:17408
    dd 0xdbfc4410, 0x1e000001    ; 0061c: ds_load_b128 v[30:33], v1 offset:17424
    dd 0xdbfc5500, 0x22000001    ; 00624: ds_load_b128 v[34:37], v1 offset:21760
    dd 0xdbfc5510, 0x26000001    ; 0062c: ds_load_b128 v[38:41], v1 offset:21776
    dd 0xdbfc3340, 0x2a000001    ; 00634: ds_load_b128 v[42:45], v1 offset:13120
    dd 0xdbfc3350, 0x2e000001    ; 0063c: ds_load_b128 v[46:49], v1 offset:13136
    dd 0xdbfc8540, 0x34000011    ; 00644: ds_load_b128 v[52:55], v17 offset:34112
    dd 0xdbfc8550, 0x38000011    ; 0064c: ds_load_b128 v[56:59], v17 offset:34128
    dd 0xdbfc4450, 0x40000001    ; 00654: ds_load_b128 v[64:67], v1 offset:17488
    dd 0xdbfc4440, 0x3c000001    ; 0065c: ds_load_b128 v[60:63], v1 offset:17472
    dd 0xdbfc5550, 0x48000001    ; 00664: ds_load_b128 v[72:75], v1 offset:21840
    dd 0xdbfc5540, 0x44000001    ; 0066c: ds_load_b128 v[68:71], v1 offset:21824
    dd 0xdbfc8590, 0x50000011    ; 00674: ds_load_b128 v[80:83], v17 offset:34192
    dd 0xdbfc8580, 0x4c000011    ; 0067c: ds_load_b128 v[76:79], v17 offset:34176
    dd 0xdbfc3390, 0x58000001    ; 00684: ds_load_b128 v[88:91], v1 offset:13200
    dd 0xbfc6000f    ; 0068c: s_wait_dscnt 0xf
    dd 0xcc62005c, 0x1d722502    ; 00690: v_wmma_f32_16x16x32_bf16 v[92:99], v[2:9], v[18:25], v[92:99]
    dd 0xdbfc3380, 0x54000001    ; 00698: ds_load_b128 v[84:87], v1 offset:13184
    dd 0xdbfc4490, 0x68000001    ; 006a0: ds_load_b128 v[104:107], v1 offset:17552
    dd 0xdbfc4480, 0x64000001    ; 006a8: ds_load_b128 v[100:103], v1 offset:17536
    dd 0xbf882f9f    ; 006b0: s_wait_alu depctr_va_vdst(2)
    dd 0xdbfc5590, 0x80000001    ; 006b4: ds_load_b128 v[128:131], v1 offset:21904
    dd 0xdbfc5580, 0x7c000001    ; 006bc: ds_load_b128 v[124:127], v1 offset:21888
    dd 0xdbfc85d0, 0x98000011    ; 006c4: ds_load_b128 v[152:155], v17 offset:34256
    dd 0xdbfc85c0, 0x94000011    ; 006cc: ds_load_b128 v[148:151], v17 offset:34240
    dd 0xbfc60014    ; 006d4: s_wait_dscnt 0x14
    dd 0xcc620074, 0x1dd2251a    ; 006d8: v_wmma_f32_16x16x32_bf16 v[116:123], v[26:33], v[18:25], v[116:123]
    dd 0xbf881f9f    ; 006e0: s_wait_alu depctr_va_vdst(1)
    dd 0xdbfc33d0, 0x06000001    ; 006e4: ds_load_b128 v[6:9], v1 offset:13264
    dd 0xdbfc33c0, 0x02000001    ; 006ec: ds_load_b128 v[2:5], v1 offset:13248
    dd 0xbf880f9f    ; 006f4: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc44d0, 0x1e000001    ; 006f8: ds_load_b128 v[30:33], v1 offset:17616
    dd 0xdbfc44c0, 0x1a000001    ; 00700: ds_load_b128 v[26:29], v1 offset:17600
    dd 0xdbfc55d0, 0x70000001    ; 00708: ds_load_b128 v[112:115], v1 offset:21968
    dd 0xdbfc55c0, 0x6c000001    ; 00710: ds_load_b128 v[108:111], v1 offset:21952
    dd 0xbfc60018    ; 00718: s_wait_dscnt 0x18
    dd 0xcc62008c, 0x1e322522    ; 0071c: v_wmma_f32_16x16x32_bf16 v[140:147], v[34:41], v[18:25], v[140:147]
    dd 0xbfc60014    ; 00724: s_wait_dscnt 0x14
    dd 0xcc62005c, 0x1d72692a    ; 00728: v_wmma_f32_16x16x32_bf16 v[92:99], v[42:49], v[52:59], v[92:99]
    dd 0xbfc60012    ; 00730: s_wait_dscnt 0x12
    dd 0xcc620074, 0x1dd2693c    ; 00734: v_wmma_f32_16x16x32_bf16 v[116:123], v[60:67], v[52:59], v[116:123]
    dd 0xbfc60010    ; 0073c: s_wait_dscnt 0x10
    dd 0xbf8703a7    ; 00740: s_delay_alu instid0(TRANS32_DEP_3) | instskip(SKIP_1) | instid1(TRANS32_DEP_3)
    dd 0xcc62008c, 0x1e326944    ; 00744: v_wmma_f32_16x16x32_bf16 v[140:147], v[68:75], v[52:59], v[140:147]
    dd 0xbfc6000c    ; 0074c: s_wait_dscnt 0xc
    dd 0xcc62005c, 0x1d729954    ; 00750: v_wmma_f32_16x16x32_bf16 v[92:99], v[84:91], v[76:83], v[92:99]
    dd 0xbfc6000a    ; 00758: s_wait_dscnt 0xa
    dd 0xbf8703a7    ; 0075c: s_delay_alu instid0(TRANS32_DEP_3) | instskip(SKIP_1) | instid1(TRANS32_DEP_3)
    dd 0xcc620074, 0x1dd29964    ; 00760: v_wmma_f32_16x16x32_bf16 v[116:123], v[100:107], v[76:83], v[116:123]
    dd 0xbfc60008    ; 00768: s_wait_dscnt 0x8
    dd 0xcc62008c, 0x1e32997c    ; 0076c: v_wmma_f32_16x16x32_bf16 v[140:147], v[124:131], v[76:83], v[140:147]
    dd 0xbfc60004    ; 00774: s_wait_dscnt 0x4
    dd 0xbf8703a7    ; 00778: s_delay_alu instid0(TRANS32_DEP_3) | instskip(SKIP_1) | instid1(TRANS32_DEP_3)
    dd 0xcc62005c, 0x1d732902    ; 0077c: v_wmma_f32_16x16x32_bf16 v[92:99], v[2:9], v[148:155], v[92:99]
    dd 0xbfc60002    ; 00784: s_wait_dscnt 0x2
    dd 0xcc620074, 0x1dd3291a    ; 00788: v_wmma_f32_16x16x32_bf16 v[116:123], v[26:33], v[148:155], v[116:123]
    dd 0xbfc60000    ; 00790: s_wait_dscnt 0x0
    dd 0xbf870007    ; 00794: s_delay_alu instid0(TRANS32_DEP_3)
    dd 0xcc62008c, 0x1e33296c    ; 00798: v_wmma_f32_16x16x32_bf16 v[140:147], v[108:115], v[148:155], v[140:147]
    dd 0xbfc60000    ; 007a0: s_wait_dscnt 0x0
    dd 0xa99aff2c, 0x00000300    ; 007a4: s_add_nc_u64 s[26:27], s[44:45], 0x300
    dd 0xa99eff2a, 0x00000300    ; 007ac: s_add_nc_u64 s[30:31], s[42:43], 0x300
    dd 0x8b12ff1b, 0x01ffffff    ; 007b4: s_and_b32 s18, s27, 0x1ffffff
    dd 0x8b13ff1f, 0x01ffffff    ; 007bc: s_and_b32 s19, s31, 0x1ffffff
    dd 0x8c1bff12, 0x80000000    ; 007c4: s_or_b32 s27, s18, 0x80000000
    dd 0x8c1fff13, 0x80000000    ; 007cc: s_or_b32 s31, s19, 0x80000000
    dd 0xd0710001, 0x7c000000, 0x7c7c0818    ; 007d4: tensor_load_to_lds s[24:27], s[8:15]
    dd 0x7e000000    ; 007e0: v_nop
    dd 0xbfcb000a    ; 007e4: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c100000, 0x7c7c001c    ; 007e8: tensor_load_to_lds s[28:31], s[0:7] th:TH_LOAD_NT
    dd 0x7e000000    ; 007f4: v_nop
    dd 0xbfcb0002    ; 007f8: s_wait_tensorcnt 0x2
    dd 0xbf882f9f    ; 007fc: s_wait_alu depctr_va_vdst(2)
    dd 0xdbfc0010, 0x06000001    ; 00800: ds_load_b128 v[6:9], v1 offset:16
    dd 0xdbfc7400, 0x12000011    ; 00808: ds_load_b128 v[18:21], v17 offset:29696
    dd 0xdbfc7410, 0x16000011    ; 00810: ds_load_b128 v[22:25], v17 offset:29712
    dd 0xdbfc0000, 0x02000001    ; 00818: ds_load_b128 v[2:5], v1
    dd 0xbf881f9f    ; 00820: s_wait_alu depctr_va_vdst(1)
    dd 0xdbfc1100, 0x1a000001    ; 00824: ds_load_b128 v[26:29], v1 offset:4352
    dd 0xdbfc1110, 0x1e000001    ; 0082c: ds_load_b128 v[30:33], v1 offset:4368
    dd 0xdbfc2200, 0x22000001    ; 00834: ds_load_b128 v[34:37], v1 offset:8704
    dd 0xdbfc2210, 0x26000001    ; 0083c: ds_load_b128 v[38:41], v1 offset:8720
    dd 0xdbfc0040, 0x2a000001    ; 00844: ds_load_b128 v[42:45], v1 offset:64
    dd 0xdbfc0050, 0x2e000001    ; 0084c: ds_load_b128 v[46:49], v1 offset:80
    dd 0xdbfc7440, 0x34000011    ; 00854: ds_load_b128 v[52:55], v17 offset:29760
    dd 0xdbfc7450, 0x38000011    ; 0085c: ds_load_b128 v[56:59], v17 offset:29776
    dd 0xdbfc1150, 0x40000001    ; 00864: ds_load_b128 v[64:67], v1 offset:4432
    dd 0xdbfc1140, 0x3c000001    ; 0086c: ds_load_b128 v[60:63], v1 offset:4416
    dd 0xdbfc2250, 0x48000001    ; 00874: ds_load_b128 v[72:75], v1 offset:8784
    dd 0xdbfc2240, 0x44000001    ; 0087c: ds_load_b128 v[68:71], v1 offset:8768
    dd 0xdbfc7490, 0x50000011    ; 00884: ds_load_b128 v[80:83], v17 offset:29840
    dd 0xdbfc7480, 0x4c000011    ; 0088c: ds_load_b128 v[76:79], v17 offset:29824
    dd 0xdbfc0090, 0x0a000001    ; 00894: ds_load_b128 v[10:13], v1 offset:144
    dd 0xbfc6000f    ; 0089c: s_wait_dscnt 0xf
    dd 0xcc62005c, 0x1d722502    ; 008a0: v_wmma_f32_16x16x32_bf16 v[92:99], v[2:9], v[18:25], v[92:99]
    dd 0xbf880f9f    ; 008a8: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc0080, 0x06000001    ; 008ac: ds_load_b128 v[6:9], v1 offset:128
    dd 0xdbfc1190, 0x58000001    ; 008b4: ds_load_b128 v[88:91], v1 offset:4496
    dd 0xdbfc1180, 0x54000001    ; 008bc: ds_load_b128 v[84:87], v1 offset:4480
    dd 0xdbfc2290, 0x68000001    ; 008c4: ds_load_b128 v[104:107], v1 offset:8848
    dd 0xdbfc2280, 0x64000001    ; 008cc: ds_load_b128 v[100:103], v1 offset:8832
    dd 0xdbfc74d0, 0x70000011    ; 008d4: ds_load_b128 v[112:115], v17 offset:29904
    dd 0xdbfc74c0, 0x6c000011    ; 008dc: ds_load_b128 v[108:111], v17 offset:29888
    dd 0xbfc60014    ; 008e4: s_wait_dscnt 0x14
    dd 0xcc620074, 0x1dd2251a    ; 008e8: v_wmma_f32_16x16x32_bf16 v[116:123], v[26:33], v[18:25], v[116:123]
    dd 0xbf880f9f    ; 008f0: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc00d0, 0x1e000001    ; 008f4: ds_load_b128 v[30:33], v1 offset:208
    dd 0xdbfc00c0, 0x1a000001    ; 008fc: ds_load_b128 v[26:29], v1 offset:192
    dd 0xdbfc11d0, 0x80000001    ; 00904: ds_load_b128 v[128:131], v1 offset:4560
    dd 0xdbfc11c0, 0x7c000001    ; 0090c: ds_load_b128 v[124:127], v1 offset:4544
    dd 0xdbfc22d0, 0x88000001    ; 00914: ds_load_b128 v[136:139], v1 offset:8912
    dd 0xdbfc22c0, 0x84000001    ; 0091c: ds_load_b128 v[132:135], v1 offset:8896
    dd 0xbfc60018    ; 00924: s_wait_dscnt 0x18
    dd 0xcc62008c, 0x1e322522    ; 00928: v_wmma_f32_16x16x32_bf16 v[140:147], v[34:41], v[18:25], v[140:147]
    dd 0xbfc60014    ; 00930: s_wait_dscnt 0x14
    dd 0xcc62005c, 0x1d72692a    ; 00934: v_wmma_f32_16x16x32_bf16 v[92:99], v[42:49], v[52:59], v[92:99]
    dd 0xbfc60012    ; 0093c: s_wait_dscnt 0x12
    dd 0xcc620074, 0x1dd2693c    ; 00940: v_wmma_f32_16x16x32_bf16 v[116:123], v[60:67], v[52:59], v[116:123]
    dd 0xbfc60010    ; 00948: s_wait_dscnt 0x10
    dd 0xbf8703a7    ; 0094c: s_delay_alu instid0(TRANS32_DEP_3) | instskip(SKIP_1) | instid1(TRANS32_DEP_3)
    dd 0xcc62008c, 0x1e326944    ; 00950: v_wmma_f32_16x16x32_bf16 v[140:147], v[68:75], v[52:59], v[140:147]
    dd 0xbfc6000c    ; 00958: s_wait_dscnt 0xc
    dd 0xcc62005c, 0x1d729906    ; 0095c: v_wmma_f32_16x16x32_bf16 v[92:99], v[6:13], v[76:83], v[92:99]
    dd 0xbfc6000a    ; 00964: s_wait_dscnt 0xa
    dd 0xbf8703a7    ; 00968: s_delay_alu instid0(TRANS32_DEP_3) | instskip(SKIP_1) | instid1(TRANS32_DEP_3)
    dd 0xcc620074, 0x1dd29954    ; 0096c: v_wmma_f32_16x16x32_bf16 v[116:123], v[84:91], v[76:83], v[116:123]
    dd 0xbfc60008    ; 00974: s_wait_dscnt 0x8
    dd 0xcc62008c, 0x1e329964    ; 00978: v_wmma_f32_16x16x32_bf16 v[140:147], v[100:107], v[76:83], v[140:147]
    dd 0xbfc60004    ; 00980: s_wait_dscnt 0x4
    dd 0xbf8703a7    ; 00984: s_delay_alu instid0(TRANS32_DEP_3) | instskip(SKIP_1) | instid1(TRANS32_DEP_3)
    dd 0xcc62005c, 0x1d72d91a    ; 00988: v_wmma_f32_16x16x32_bf16 v[92:99], v[26:33], v[108:115], v[92:99]
    dd 0xbfc60002    ; 00990: s_wait_dscnt 0x2
    dd 0xcc620074, 0x1dd2d97c    ; 00994: v_wmma_f32_16x16x32_bf16 v[116:123], v[124:131], v[108:115], v[116:123]
    dd 0xbfc60000    ; 0099c: s_wait_dscnt 0x0
    dd 0xbf8704b7    ; 009a0: s_delay_alu instid0(TRANS32_DEP_3) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xcc62008c, 0x1e32d984    ; 009a4: v_wmma_f32_16x16x32_bf16 v[140:147], v[132:139], v[108:115], v[140:147]
    dd 0xbfc60000    ; 009ac: s_wait_dscnt 0x0
    dd 0xa992ff2c, 0x00000400    ; 009b0: s_add_nc_u64 s[18:19], s[44:45], 0x400
    dd 0x8b13ff13, 0x01ffffff    ; 009b8: s_and_b32 s19, s19, 0x1ffffff
    dd 0xbf870499    ; 009c0: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0xbe93129f    ; 009c4: s_bitset1_b32 s19, 31
    dd 0xd0710001, 0x7c000000, 0x7c7c0810    ; 009c8: tensor_load_to_lds s[16:19], s[8:15]
    dd 0x7e000000    ; 009d4: v_nop
    dd 0xbe910015    ; 009d8: s_mov_b32 s17, s21
    dd 0xa992ff2a, 0x00000400    ; 009dc: s_add_nc_u64 s[18:19], s[42:43], 0x400
    dd 0xbf870499    ; 009e4: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8b08ff13, 0x01ffffff    ; 009e8: s_and_b32 s8, s19, 0x1ffffff
    dd 0x8c13ff08, 0x80000000    ; 009f0: s_or_b32 s19, s8, 0x80000000
    dd 0xbfcb000a    ; 009f8: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c100000, 0x7c7c0010    ; 009fc: tensor_load_to_lds s[16:19], s[0:7] th:TH_LOAD_NT
    dd 0x7e000000    ; 00a08: v_nop
    dd 0xbfcb0002    ; 00a0c: s_wait_tensorcnt 0x2
    dd 0xbf885f9f    ; 00a10: s_wait_alu depctr_va_vdst(5)
    dd 0xdbfc3310, 0x06000001    ; 00a14: ds_load_b128 v[6:9], v1 offset:13072
    dd 0xdbfc8500, 0x12000011    ; 00a1c: ds_load_b128 v[18:21], v17 offset:34048
    dd 0xdbfc8510, 0x16000011    ; 00a24: ds_load_b128 v[22:25], v17 offset:34064
    dd 0xdbfc3300, 0x02000001    ; 00a2c: ds_load_b128 v[2:5], v1 offset:13056
    dd 0xbf882f9f    ; 00a34: s_wait_alu depctr_va_vdst(2)
    dd 0xdbfc4400, 0x1a000001    ; 00a38: ds_load_b128 v[26:29], v1 offset:17408
    dd 0xdbfc4410, 0x1e000001    ; 00a40: ds_load_b128 v[30:33], v1 offset:17424
    dd 0xdbfc5500, 0x22000001    ; 00a48: ds_load_b128 v[34:37], v1 offset:21760
    dd 0xdbfc5510, 0x26000001    ; 00a50: ds_load_b128 v[38:41], v1 offset:21776
    dd 0xdbfc3340, 0x2a000001    ; 00a58: ds_load_b128 v[42:45], v1 offset:13120
    dd 0xdbfc3350, 0x2e000001    ; 00a60: ds_load_b128 v[46:49], v1 offset:13136
    dd 0xdbfc8540, 0x34000011    ; 00a68: ds_load_b128 v[52:55], v17 offset:34112
    dd 0xdbfc8550, 0x38000011    ; 00a70: ds_load_b128 v[56:59], v17 offset:34128
    dd 0xdbfc4450, 0x40000001    ; 00a78: ds_load_b128 v[64:67], v1 offset:17488
    dd 0xdbfc4440, 0x3c000001    ; 00a80: ds_load_b128 v[60:63], v1 offset:17472
    dd 0xdbfc5550, 0x48000001    ; 00a88: ds_load_b128 v[72:75], v1 offset:21840
    dd 0xdbfc5540, 0x44000001    ; 00a90: ds_load_b128 v[68:71], v1 offset:21824
    dd 0xdbfc8590, 0x50000011    ; 00a98: ds_load_b128 v[80:83], v17 offset:34192
    dd 0xdbfc8580, 0x4c000011    ; 00aa0: ds_load_b128 v[76:79], v17 offset:34176
    dd 0xdbfc3390, 0x0a000001    ; 00aa8: ds_load_b128 v[10:13], v1 offset:13200
    dd 0xbfc6000f    ; 00ab0: s_wait_dscnt 0xf
    dd 0xcc62005c, 0x1d722502    ; 00ab4: v_wmma_f32_16x16x32_bf16 v[92:99], v[2:9], v[18:25], v[92:99]
    dd 0xbf880f9f    ; 00abc: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc3380, 0x06000001    ; 00ac0: ds_load_b128 v[6:9], v1 offset:13184
    dd 0xdbfc4490, 0x58000001    ; 00ac8: ds_load_b128 v[88:91], v1 offset:17552
    dd 0xdbfc4480, 0x54000001    ; 00ad0: ds_load_b128 v[84:87], v1 offset:17536
    dd 0xdbfc5590, 0x68000001    ; 00ad8: ds_load_b128 v[104:107], v1 offset:21904
    dd 0xdbfc5580, 0x64000001    ; 00ae0: ds_load_b128 v[100:103], v1 offset:21888
    dd 0xdbfc85d0, 0x70000011    ; 00ae8: ds_load_b128 v[112:115], v17 offset:34256
    dd 0xdbfc85c0, 0x6c000011    ; 00af0: ds_load_b128 v[108:111], v17 offset:34240
    dd 0xbfc60014    ; 00af8: s_wait_dscnt 0x14
    dd 0xcc620074, 0x1dd2251a    ; 00afc: v_wmma_f32_16x16x32_bf16 v[116:123], v[26:33], v[18:25], v[116:123]
    dd 0xbf880f9f    ; 00b04: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc33d0, 0x1e000001    ; 00b08: ds_load_b128 v[30:33], v1 offset:13264
    dd 0xdbfc33c0, 0x1a000001    ; 00b10: ds_load_b128 v[26:29], v1 offset:13248
    dd 0xdbfc44d0, 0x80000001    ; 00b18: ds_load_b128 v[128:131], v1 offset:17616
    dd 0xdbfc44c0, 0x7c000001    ; 00b20: ds_load_b128 v[124:127], v1 offset:17600
    dd 0xdbfc55d0, 0x88000001    ; 00b28: ds_load_b128 v[136:139], v1 offset:21968
    dd 0xdbfc55c0, 0x84000001    ; 00b30: ds_load_b128 v[132:135], v1 offset:21952
    dd 0xbfc60018    ; 00b38: s_wait_dscnt 0x18
    dd 0xcc62008c, 0x1e322522    ; 00b3c: v_wmma_f32_16x16x32_bf16 v[140:147], v[34:41], v[18:25], v[140:147]
    dd 0xbfc60014    ; 00b44: s_wait_dscnt 0x14
    dd 0xcc62005c, 0x1d72692a    ; 00b48: v_wmma_f32_16x16x32_bf16 v[92:99], v[42:49], v[52:59], v[92:99]
    dd 0xbfc60012    ; 00b50: s_wait_dscnt 0x12
    dd 0xcc620074, 0x1dd2693c    ; 00b54: v_wmma_f32_16x16x32_bf16 v[116:123], v[60:67], v[52:59], v[116:123]
    dd 0xbfc60010    ; 00b5c: s_wait_dscnt 0x10
    dd 0xbf8703a7    ; 00b60: s_delay_alu instid0(TRANS32_DEP_3) | instskip(SKIP_1) | instid1(TRANS32_DEP_3)
    dd 0xcc62008c, 0x1e326944    ; 00b64: v_wmma_f32_16x16x32_bf16 v[140:147], v[68:75], v[52:59], v[140:147]
    dd 0xbfc6000c    ; 00b6c: s_wait_dscnt 0xc
    dd 0xcc62005c, 0x1d729906    ; 00b70: v_wmma_f32_16x16x32_bf16 v[92:99], v[6:13], v[76:83], v[92:99]
    dd 0xbfc6000a    ; 00b78: s_wait_dscnt 0xa
    dd 0xbf8703a7    ; 00b7c: s_delay_alu instid0(TRANS32_DEP_3) | instskip(SKIP_1) | instid1(TRANS32_DEP_3)
    dd 0xcc620074, 0x1dd29954    ; 00b80: v_wmma_f32_16x16x32_bf16 v[116:123], v[84:91], v[76:83], v[116:123]
    dd 0xbfc60008    ; 00b88: s_wait_dscnt 0x8
    dd 0xcc62008c, 0x1e329964    ; 00b8c: v_wmma_f32_16x16x32_bf16 v[140:147], v[100:107], v[76:83], v[140:147]
    dd 0xbfc60004    ; 00b94: s_wait_dscnt 0x4
    dd 0xbf8703a7    ; 00b98: s_delay_alu instid0(TRANS32_DEP_3) | instskip(SKIP_1) | instid1(TRANS32_DEP_3)
    dd 0xcc62005c, 0x1d72d91a    ; 00b9c: v_wmma_f32_16x16x32_bf16 v[92:99], v[26:33], v[108:115], v[92:99]
    dd 0xbfc60002    ; 00ba4: s_wait_dscnt 0x2
    dd 0xcc620074, 0x1dd2d97c    ; 00ba8: v_wmma_f32_16x16x32_bf16 v[116:123], v[124:131], v[108:115], v[116:123]
    dd 0xbfc60000    ; 00bb0: s_wait_dscnt 0x0
    dd 0xbf870007    ; 00bb4: s_delay_alu instid0(TRANS32_DEP_3)
    dd 0xcc62008c, 0x1e32d984    ; 00bb8: v_wmma_f32_16x16x32_bf16 v[140:147], v[132:139], v[108:115], v[140:147]
    dd 0xbfcb0000    ; 00bc0: s_wait_tensorcnt 0x0
    dd 0xbf885f9f    ; 00bc4: s_wait_alu depctr_va_vdst(5)
    dd 0xdbfc0010, 0x06000001    ; 00bc8: ds_load_b128 v[6:9], v1 offset:16
    dd 0xdbfc7400, 0x12000011    ; 00bd0: ds_load_b128 v[18:21], v17 offset:29696
    dd 0xdbfc7410, 0x16000011    ; 00bd8: ds_load_b128 v[22:25], v17 offset:29712
    dd 0xdbfc0000, 0x02000001    ; 00be0: ds_load_b128 v[2:5], v1
    dd 0xbf882f9f    ; 00be8: s_wait_alu depctr_va_vdst(2)
    dd 0xdbfc1100, 0x1a000001    ; 00bec: ds_load_b128 v[26:29], v1 offset:4352
    dd 0xdbfc1110, 0x1e000001    ; 00bf4: ds_load_b128 v[30:33], v1 offset:4368
    dd 0xdbfc2200, 0x22000001    ; 00bfc: ds_load_b128 v[34:37], v1 offset:8704
    dd 0xdbfc2210, 0x26000001    ; 00c04: ds_load_b128 v[38:41], v1 offset:8720
    dd 0xdbfc0040, 0x2a000001    ; 00c0c: ds_load_b128 v[42:45], v1 offset:64
    dd 0xdbfc0050, 0x2e000001    ; 00c14: ds_load_b128 v[46:49], v1 offset:80
    dd 0xdbfc7440, 0x34000011    ; 00c1c: ds_load_b128 v[52:55], v17 offset:29760
    dd 0xdbfc7450, 0x38000011    ; 00c24: ds_load_b128 v[56:59], v17 offset:29776
    dd 0xdbfc1150, 0x40000001    ; 00c2c: ds_load_b128 v[64:67], v1 offset:4432
    dd 0xdbfc1140, 0x3c000001    ; 00c34: ds_load_b128 v[60:63], v1 offset:4416
    dd 0xdbfc2250, 0x48000001    ; 00c3c: ds_load_b128 v[72:75], v1 offset:8784
    dd 0xdbfc2240, 0x44000001    ; 00c44: ds_load_b128 v[68:71], v1 offset:8768
    dd 0xdbfc7490, 0x50000011    ; 00c4c: ds_load_b128 v[80:83], v17 offset:29840
    dd 0xdbfc7480, 0x4c000011    ; 00c54: ds_load_b128 v[76:79], v17 offset:29824
    dd 0xdbfc0090, 0x0a000001    ; 00c5c: ds_load_b128 v[10:13], v1 offset:144
    dd 0xbfc6000f    ; 00c64: s_wait_dscnt 0xf
    dd 0xcc62005c, 0x1d722502    ; 00c68: v_wmma_f32_16x16x32_bf16 v[92:99], v[2:9], v[18:25], v[92:99]
    dd 0xbf880f9f    ; 00c70: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc0080, 0x06000001    ; 00c74: ds_load_b128 v[6:9], v1 offset:128
    dd 0xdbfc1190, 0x58000001    ; 00c7c: ds_load_b128 v[88:91], v1 offset:4496
    dd 0xdbfc1180, 0x54000001    ; 00c84: ds_load_b128 v[84:87], v1 offset:4480
    dd 0xdbfc2290, 0x68000001    ; 00c8c: ds_load_b128 v[104:107], v1 offset:8848
    dd 0xdbfc2280, 0x64000001    ; 00c94: ds_load_b128 v[100:103], v1 offset:8832
    dd 0xdbfc74d0, 0x70000011    ; 00c9c: ds_load_b128 v[112:115], v17 offset:29904
    dd 0xdbfc74c0, 0x6c000011    ; 00ca4: ds_load_b128 v[108:111], v17 offset:29888
    dd 0xbfc60014    ; 00cac: s_wait_dscnt 0x14
    dd 0xcc620074, 0x1dd2251a    ; 00cb0: v_wmma_f32_16x16x32_bf16 v[116:123], v[26:33], v[18:25], v[116:123]
    dd 0xbf880f9f    ; 00cb8: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc00d0, 0x1e000001    ; 00cbc: ds_load_b128 v[30:33], v1 offset:208
    dd 0xdbfc00c0, 0x1a000001    ; 00cc4: ds_load_b128 v[26:29], v1 offset:192
    dd 0xdbfc11d0, 0x80000001    ; 00ccc: ds_load_b128 v[128:131], v1 offset:4560
    dd 0xdbfc11c0, 0x7c000001    ; 00cd4: ds_load_b128 v[124:127], v1 offset:4544
    dd 0xdbfc22d0, 0x88000001    ; 00cdc: ds_load_b128 v[136:139], v1 offset:8912
    dd 0xdbfc22c0, 0x84000001    ; 00ce4: ds_load_b128 v[132:135], v1 offset:8896
    dd 0xbfc60018    ; 00cec: s_wait_dscnt 0x18
    dd 0xcc62008c, 0x1e322522    ; 00cf0: v_wmma_f32_16x16x32_bf16 v[140:147], v[34:41], v[18:25], v[140:147]
    dd 0xbfc60014    ; 00cf8: s_wait_dscnt 0x14
    dd 0xcc62005c, 0x1d72692a    ; 00cfc: v_wmma_f32_16x16x32_bf16 v[92:99], v[42:49], v[52:59], v[92:99]
    dd 0xbfc60012    ; 00d04: s_wait_dscnt 0x12
    dd 0xcc620074, 0x1dd2693c    ; 00d08: v_wmma_f32_16x16x32_bf16 v[116:123], v[60:67], v[52:59], v[116:123]
    dd 0xbfc60010    ; 00d10: s_wait_dscnt 0x10
    dd 0xbf8703a7    ; 00d14: s_delay_alu instid0(TRANS32_DEP_3) | instskip(SKIP_1) | instid1(TRANS32_DEP_3)
    dd 0xcc62008c, 0x1e326944    ; 00d18: v_wmma_f32_16x16x32_bf16 v[140:147], v[68:75], v[52:59], v[140:147]
    dd 0xbfc6000c    ; 00d20: s_wait_dscnt 0xc
    dd 0xcc62005c, 0x1d729906    ; 00d24: v_wmma_f32_16x16x32_bf16 v[92:99], v[6:13], v[76:83], v[92:99]
    dd 0xbfc6000a    ; 00d2c: s_wait_dscnt 0xa
    dd 0xbf8703a7    ; 00d30: s_delay_alu instid0(TRANS32_DEP_3) | instskip(SKIP_1) | instid1(TRANS32_DEP_3)
    dd 0xcc620074, 0x1dd29954    ; 00d34: v_wmma_f32_16x16x32_bf16 v[116:123], v[84:91], v[76:83], v[116:123]
    dd 0xbfc60008    ; 00d3c: s_wait_dscnt 0x8
    dd 0xcc62008c, 0x1e329964    ; 00d40: v_wmma_f32_16x16x32_bf16 v[140:147], v[100:107], v[76:83], v[140:147]
    dd 0xbfc60004    ; 00d48: s_wait_dscnt 0x4
    dd 0xbf8703a7    ; 00d4c: s_delay_alu instid0(TRANS32_DEP_3) | instskip(SKIP_1) | instid1(TRANS32_DEP_3)
    dd 0xcc62005c, 0x1d72d91a    ; 00d50: v_wmma_f32_16x16x32_bf16 v[92:99], v[26:33], v[108:115], v[92:99]
    dd 0xbfc60002    ; 00d58: s_wait_dscnt 0x2
    dd 0xcc620074, 0x1dd2d97c    ; 00d5c: v_wmma_f32_16x16x32_bf16 v[116:123], v[124:131], v[108:115], v[116:123]
    dd 0xbfc60000    ; 00d64: s_wait_dscnt 0x0
    dd 0xbf8704d7    ; 00d68: s_delay_alu instid0(TRANS32_DEP_3) | instskip(SKIP_4) | instid1(SALU_CYCLE_1)
    dd 0xcc62008c, 0x1e32d984    ; 00d6c: v_wmma_f32_16x16x32_bf16 v[140:147], v[132:139], v[108:115], v[140:147]
    dd 0xbf88ff83    ; 00d74: s_wait_alu depctr_vm_vsrc(0)
    dd 0x160264ff, 0x000000c4    ; 00d78: v_mul_u32_u24_e32 v1, 0xc4, v50
    dd 0x30040081    ; 00d80: v_lshlrev_b32_e32 v2, 1, v0
    dd 0x9600ff28, 0xffffea40    ; 00d84: s_mul_i32 s0, s40, 0xffffea40
    dd 0x81250025    ; 00d8c: s_add_co_i32 s37, s37, s0
    dd 0xbf870091    ; 00d90: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x360404a0    ; 00d94: v_and_b32_e32 v2, 32, v2
    dd 0xd6550001, 0x040a0225    ; 00d98: v_add3_u32 v1, s37, v1, v2
    dd 0xbf880f9f    ; 00da0: s_wait_alu depctr_va_vdst(0)
    dd 0xd8380100, 0x005d5c01    ; 00da4: ds_store_2addr_b32 v1, v92, v93 offset1:1
    dd 0xd8380302, 0x005f5e01    ; 00dac: ds_store_2addr_b32 v1, v94, v95 offset0:2 offset1:3
    dd 0xd8380504, 0x00616001    ; 00db4: ds_store_2addr_b32 v1, v96, v97 offset0:4 offset1:5
    dd 0xd8380706, 0x00636201    ; 00dbc: ds_store_2addr_b32 v1, v98, v99 offset0:6 offset1:7
    dd 0xd8381110, 0x00757401    ; 00dc4: ds_store_2addr_b32 v1, v116, v117 offset0:16 offset1:17
    dd 0xd8381312, 0x00777601    ; 00dcc: ds_store_2addr_b32 v1, v118, v119 offset0:18 offset1:19
    dd 0xd8381514, 0x00797801    ; 00dd4: ds_store_2addr_b32 v1, v120, v121 offset0:20 offset1:21
    dd 0xd8381716, 0x007b7a01    ; 00ddc: ds_store_2addr_b32 v1, v122, v123 offset0:22 offset1:23
    dd 0xd8382120, 0x008d8c01    ; 00de4: ds_store_2addr_b32 v1, v140, v141 offset0:32 offset1:33
    dd 0xd8382322, 0x008f8e01    ; 00dec: ds_store_2addr_b32 v1, v142, v143 offset0:34 offset1:35
    dd 0xd8382524, 0x00919001    ; 00df4: ds_store_2addr_b32 v1, v144, v145 offset0:36 offset1:37
    dd 0xd8382726, 0x00939201    ; 00dfc: ds_store_2addr_b32 v1, v146, v147 offset0:38 offset1:39
    dd 0xbe80007e    ; 00e04: s_mov_b32 s0, exec_lo
    dd 0x7d9800ff, 0x00000120    ; 00e08: v_cmpx_gt_u32_e32 0x120, v0
    dd 0xbfa5000e    ; 00e10: s_cbranch_execz 14
    dd 0xbf88ff83    ; 00e14: s_wait_alu depctr_vm_vsrc(0)
    dd 0xca220080, 0x02000084    ; 00e18: v_dual_mov_b32 v2, 0 :: v_dual_lshlrev_b32 v1, 4, v0
    dd 0x7c9800a0    ; 00e20: v_cmp_gt_u32_e32 vcc_lo, 32, v0
    dd 0xbf870002    ; 00e24: s_delay_alu instid0(VALU_DEP_2)
    dd 0xca100102, 0x03040102    ; 00e28: v_dual_mov_b32 v3, v2 :: v_dual_mov_b32 v4, v2
    dd 0x7e0a0302    ; 00e30: v_mov_b32_e32 v5, v2
    dd 0xbf880f9f    ; 00e34: s_wait_alu depctr_va_vdst(0)
    dd 0xdb7c6200, 0x00000201    ; 00e38: ds_store_b128 v1, v[2:5] offset:25088
    dd 0x8b7e6a7e    ; 00e40: s_and_b32 exec_lo, exec_lo, vcc_lo
    dd 0xdb7c7200, 0x00000201    ; 00e44: ds_store_b128 v1, v[2:5] offset:29184
    dd 0x8c7e007e    ; 00e4c: s_or_b32 exec_lo, exec_lo, s0
    dd 0xbfc60000    ; 00e50: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 00e54: s_barrier_signal -1
    dd 0x8b007e27    ; 00e58: s_and_b32 s0, s39, exec_lo
    dd 0xbf94ffff    ; 00e5c: s_barrier_wait 0xffff
    dd 0xbfa11052    ; 00e60: s_cbranch_scc0 4178
    dd 0xbf88ff83    ; 00e64: s_wait_alu depctr_vm_vsrc(0)
    dd 0x32020084    ; 00e68: v_lshrrev_b32_e32 v1, 4, v0
    dd 0x16226483    ; 00e6c: v_mul_u32_u24_e32 v17, 3, v50
    dd 0xbf42f244    ; 00e70: s_cmp_eq_f32 s68, 1.0
    dd 0xbf870091    ; 00e74: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x30042282    ; 00e78: v_lshlrev_b32_e32 v2, 2, v17
    dd 0xd60b000a, 0x0409ff01, 0x000000c4    ; 00e7c: v_mad_u32_u24 v10, v1, 0xc4, v2
    dd 0xbf870001    ; 00e88: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4a0814ff, 0x00000c40    ; 00e8c: v_add_nc_u32_e32 v4, 0xc40, v10
    dd 0x4a0c14ff, 0x00001880    ; 00e94: v_add_nc_u32_e32 v6, 0x1880, v10
    dd 0x4a1014ff, 0x000024c0    ; 00e9c: v_add_nc_u32_e32 v8, 0x24c0, v10
    dd 0xbf883f9f    ; 00ea4: s_wait_alu depctr_va_vdst(3)
    dd 0xd8d80008, 0x1600000a    ; 00ea8: ds_load_b32 v22, v10 offset:8
    dd 0xd8d80c48, 0x1700000a    ; 00eb0: ds_load_b32 v23, v10 offset:3144
    dd 0xd8d81888, 0x1800000a    ; 00eb8: ds_load_b32 v24, v10 offset:6280
    dd 0xd8d824c8, 0x1900000a    ; 00ec0: ds_load_b32 v25, v10 offset:9416
    dd 0xd8d83108, 0x1a00000a    ; 00ec8: ds_load_b32 v26, v10 offset:12552
    dd 0xd8d83d48, 0x1b00000a    ; 00ed0: ds_load_b32 v27, v10 offset:15688
    dd 0xd8d84988, 0x1c00000a    ; 00ed8: ds_load_b32 v28, v10 offset:18824
    dd 0xd8dc0100, 0x0200000a    ; 00ee0: ds_load_2addr_b32 v[2:3], v10 offset1:1
    dd 0xd8d855c8, 0x1d00000a    ; 00ee8: ds_load_b32 v29, v10 offset:21960
    dd 0xbf882f9f    ; 00ef0: s_wait_alu depctr_va_vdst(2)
    dd 0xd8dc0100, 0x04000004    ; 00ef4: ds_load_2addr_b32 v[4:5], v4 offset1:1
    dd 0xbf881f9f    ; 00efc: s_wait_alu depctr_va_vdst(1)
    dd 0xd8dc0100, 0x06000006    ; 00f00: ds_load_2addr_b32 v[6:7], v6 offset1:1
    dd 0xbf880f9f    ; 00f08: s_wait_alu depctr_va_vdst(0)
    dd 0xd8dc0100, 0x08000008    ; 00f0c: ds_load_2addr_b32 v[8:9], v8 offset1:1
    dd 0x4a1614ff, 0x00003100    ; 00f14: v_add_nc_u32_e32 v11, 0x3100, v10
    dd 0x4a1814ff, 0x00003d40    ; 00f1c: v_add_nc_u32_e32 v12, 0x3d40, v10
    dd 0x4a2414ff, 0x00004980    ; 00f24: v_add_nc_u32_e32 v18, 0x4980, v10
    dd 0x4a2814ff, 0x000055c0    ; 00f2c: v_add_nc_u32_e32 v20, 0x55c0, v10
    dd 0xbf880f8f    ; 00f34: s_wait_alu depctr_va_vdst(0) depctr_vm_vsrc(3)
    dd 0xd8dc0100, 0x0a00000b    ; 00f38: ds_load_2addr_b32 v[10:11], v11 offset1:1
    dd 0xd8dc0100, 0x0c00000c    ; 00f40: ds_load_2addr_b32 v[12:13], v12 offset1:1
    dd 0xd8dc0100, 0x12000012    ; 00f48: ds_load_2addr_b32 v[18:19], v18 offset1:1
    dd 0xd8dc0100, 0x14000014    ; 00f50: ds_load_2addr_b32 v[20:21], v20 offset1:1
    dd 0xbfc6000f    ; 00f58: s_wait_dscnt 0xf
    dd 0x062c2c80    ; 00f5c: v_add_f32_e32 v22, 0, v22
    dd 0xbfc6000e    ; 00f60: s_wait_dscnt 0xe
    dd 0xbf870131    ; 00f64: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0x062c2f16    ; 00f68: v_add_f32_e32 v22, v22, v23
    dd 0xbfc60008    ; 00f6c: s_wait_dscnt 0x8
    dd 0xcc294002, 0x0a010102    ; 00f70: v_pk_add_f32 v[2:3], v[2:3], 0 op_sel_hi:[1,0]
    dd 0x062c3116    ; 00f78: v_add_f32_e32 v22, v22, v24
    dd 0xbfc60006    ; 00f7c: s_wait_dscnt 0x6
    dd 0xbf870122    ; 00f80: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xcc294002, 0x1a020902    ; 00f84: v_pk_add_f32 v[2:3], v[2:3], v[4:5]
    dd 0xbf88ff9b    ; 00f8c: s_wait_alu depctr_vm_vsrc(6)
    dd 0x06083316    ; 00f90: v_add_f32_e32 v4, v22, v25
    dd 0xbfc60005    ; 00f94: s_wait_dscnt 0x5
    dd 0xbf870112    ; 00f98: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc294002, 0x1a020d02    ; 00f9c: v_pk_add_f32 v[2:3], v[2:3], v[6:7]
    dd 0x06083504    ; 00fa4: v_add_f32_e32 v4, v4, v26
    dd 0xbfc60004    ; 00fa8: s_wait_dscnt 0x4
    dd 0xbf870112    ; 00fac: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc294002, 0x1a021102    ; 00fb0: v_pk_add_f32 v[2:3], v[2:3], v[8:9]
    dd 0x06083704    ; 00fb8: v_add_f32_e32 v4, v4, v27
    dd 0xbfc60003    ; 00fbc: s_wait_dscnt 0x3
    dd 0xbf870112    ; 00fc0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc294002, 0x1a021502    ; 00fc4: v_pk_add_f32 v[2:3], v[2:3], v[10:11]
    dd 0x06083904    ; 00fcc: v_add_f32_e32 v4, v4, v28
    dd 0xbfc60002    ; 00fd0: s_wait_dscnt 0x2
    dd 0xbf870122    ; 00fd4: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xcc294002, 0x1a021902    ; 00fd8: v_pk_add_f32 v[2:3], v[2:3], v[12:13]
    dd 0xbf88ff97    ; 00fe0: s_wait_alu depctr_vm_vsrc(5)
    dd 0x060c3b04    ; 00fe4: v_add_f32_e32 v6, v4, v29
    dd 0xbfc60001    ; 00fe8: s_wait_dscnt 0x1
    dd 0xbf8700a2    ; 00fec: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xcc294002, 0x1a022502    ; 00ff0: v_pk_add_f32 v[2:3], v[2:3], v[18:19]
    dd 0xbfc60000    ; 00ff8: s_wait_dscnt 0x0
    dd 0xcc294002, 0x1a022902    ; 00ffc: v_pk_add_f32 v[2:3], v[2:3], v[20:21]
    dd 0xbfa11d98    ; 01004: s_cbranch_scc0 7576
    dd 0xbf870001    ; 01008: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd5080107, 0x0201ff02, 0xbfb8aa3b    ; 0100c: v_mul_f32_e64 v7, |v2|, 0xbfb8aa3b
    dd 0xd41b016a, 0x0201ff02, 0x42ce8ed0    ; 01018: v_cmp_ngt_f32_e64 vcc_lo, |v2|, 0x42ce8ed0
    dd 0xd41e0100, 0x0201ff02, 0xc2b17218    ; 01024: v_cmp_nlt_f32_e64 s0, |v2|, 0xc2b17218
    dd 0xcf20a080, 0x00000080, 0x09000205    ; 01030: v_dual_mov_b32 v5, 0 :: v_dual_max_num_f32 v9, 0, v2
    dd 0xd4110005, 0x020204ff, 0x41a00000    ; 0103c: v_cmp_lt_f32_e64 s5, 0x41a00000, v2
    dd 0x4a082224    ; 01048: v_add_nc_u32_e32 v4, s36, v17
    dd 0xd508010d, 0x0201ff06, 0xbfb8aa3b    ; 0104c: v_mul_f32_e64 v13, |v6|, 0xbfb8aa3b
    dd 0xd41b0106, 0x0201ff06, 0x42ce8ed0    ; 01058: v_cmp_ngt_f32_e64 s6, |v6|, 0x42ce8ed0
    dd 0xd41e0107, 0x0201ff06, 0xc2b17218    ; 01064: v_cmp_nlt_f32_e64 s7, |v6|, 0xc2b17218
    dd 0xbf88ff87    ; 01070: s_wait_alu depctr_vm_vsrc(1)
    dd 0xd5080112, 0x0201ff03, 0xbfb8aa3b    ; 01074: v_mul_f32_e64 v18, |v3|, 0xbfb8aa3b
    dd 0xd41b0108, 0x0201ff03, 0x42ce8ed0    ; 01080: v_cmp_ngt_f32_e64 s8, |v3|, 0x42ce8ed0
    dd 0xd41e0109, 0x0201ff03, 0xc2b17218    ; 0108c: v_cmp_nlt_f32_e64 s9, |v3|, 0xc2b17218
    dd 0xd411000a, 0x020206ff, 0x41a00000    ; 01098: v_cmp_lt_f32_e64 s10, 0x41a00000, v3
    dd 0xca940c80, 0x0b0a0680    ; 010a4: v_dual_max_num_f32 v11, 0, v6 :: v_dual_max_num_f32 v10, 0, v3
    dd 0xd411000b, 0x02020cff, 0x41a00000    ; 010ac: v_cmp_lt_f32_e64 s11, 0x41a00000, v6
    dd 0x36260081    ; 010b8: v_and_b32_e32 v19, 1, v0
    dd 0xbf88ff83    ; 010bc: s_wait_alu depctr_vm_vsrc(0)
    dd 0x36280082    ; 010c0: v_and_b32_e32 v20, 2, v0
    dd 0x362a0084    ; 010c4: v_and_b32_e32 v21, 4, v0
    dd 0x362c0088    ; 010c8: v_and_b32_e32 v22, 8, v0
    dd 0x7e2e4707    ; 010cc: v_rndne_f32_e32 v23, v7
    dd 0xd6130118, 0x841dff02, 0xbfb8aa3b    ; 010d0: v_fma_f32 v24, |v2|, 0xbfb8aa3b, -v7
    dd 0x4a100881    ; 010dc: v_add_nc_u32_e32 v8, 1, v4
    dd 0x7e32470d    ; 010e0: v_rndne_f32_e32 v25, v13
    dd 0xd613011a, 0x8435ff06, 0xbfb8aa3b    ; 010e4: v_fma_f32 v26, |v6|, 0xbfb8aa3b, -v13
    dd 0x7e364712    ; 010f0: v_rndne_f32_e32 v27, v18
    dd 0xd613011c, 0x8449ff03, 0xbfb8aa3b    ; 010f4: v_fma_f32 v28, |v3|, 0xbfb8aa3b, -v18
    dd 0x4a180882    ; 01100: v_add_nc_u32_e32 v12, 2, v4
    dd 0xd44a0001, 0x02022680    ; 01104: v_cmp_eq_u32_e64 s1, 0, v19
    dd 0xd44a0002, 0x02022880    ; 0110c: v_cmp_eq_u32_e64 s2, 0, v20
    dd 0xd44a0003, 0x02022a80    ; 01114: v_cmp_eq_u32_e64 s3, 0, v21
    dd 0xd44a0004, 0x02022c80    ; 0111c: v_cmp_eq_u32_e64 s4, 0, v22
    dd 0x080e2f07    ; 01124: v_sub_f32_e32 v7, v7, v23
    dd 0xd6130113, 0x0461ff02, 0xb2a5705f    ; 01128: v_fma_f32 v19, |v2|, 0xb2a5705f, v24
    dd 0x7e281117    ; 01134: v_cvt_i32_f32_e32 v20, v23
    dd 0x081a330d    ; 01138: v_sub_f32_e32 v13, v13, v25
    dd 0xd6130115, 0x0469ff06, 0xb2a5705f    ; 0113c: v_fma_f32 v21, |v6|, 0xb2a5705f, v26
    dd 0x7e2c1119    ; 01148: v_cvt_i32_f32_e32 v22, v25
    dd 0x082e3712    ; 0114c: v_sub_f32_e32 v23, v18, v27
    dd 0xd6130118, 0x0471ff03, 0xb2a5705f    ; 01150: v_fma_f32 v24, |v3|, 0xb2a5705f, v28
    dd 0x7e32111b    ; 0115c: v_cvt_i32_f32_e32 v25, v27
    dd 0xcf104107, 0x0013010d, 0x0d001507    ; 01160: v_dual_add_f32 v7, v7, v19 :: v_dual_add_f32 v13, v13, v21
    dd 0xbfc00000    ; 0116c: s_wait_loadcnt 0x0
    dd 0x7e24030f    ; 01170: v_mov_b32_e32 v18, v15
    dd 0x061e3117    ; 01174: v_add_f32_e32 v15, v23, v24
    dd 0xbe8c00ff, 0xbeaaaaab    ; 01178: s_mov_b32 s12, 0xbeaaaaab
    dd 0x7e0e4b07    ; 01180: v_exp_f32_e32 v7, v7
    dd 0x7e260310    ; 01184: v_mov_b32_e32 v19, v16
    dd 0x7e1a4b0d    ; 01188: v_exp_f32_e32 v13, v13
    dd 0x7e1e4b0f    ; 0118c: v_exp_f32_e32 v15, v15
    dd 0xbf870317    ; 01190: s_delay_alu instid0(TRANS32_DEP_3) | instskip(NEXT) | instid1(TRANS32_DEP_2)
    dd 0xd71c0007, 0x02022907    ; 01194: v_ldexp_f32 v7, v7, v20
    dd 0xd71c000d, 0x02022d0d    ; 0119c: v_ldexp_f32 v13, v13, v22
    dd 0xbf870115    ; 011a4: s_delay_alu instid0(TRANS32_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd71c000f, 0x0202330f    ; 011a8: v_ldexp_f32 v15, v15, v25
    dd 0xcf249080, 0x6a070080, 0x0d060d07    ; 011b0: v_dual_cndmask_b32 v7, 0, v7, vcc_lo :: v_dual_cndmask_b32 v13, 0, v13, s6
    dd 0xbf870112    ; 011bc: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd501000f, 0x00221e80    ; 011c0: v_cndmask_b32_e64 v15, 0, v15, s8
    dd 0xd5010007, 0x00020eff, 0x7f800000    ; 011c8: v_cndmask_b32_e64 v7, 0x7f800000, v7, s0
    dd 0xbf870193    ; 011d4: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd5010015, 0x001e1aff, 0x7f800000    ; 011d8: v_cndmask_b32_e64 v21, 0x7f800000, v13, s7
    dd 0xd5010014, 0x00261eff, 0x7f800000    ; 011e4: v_cndmask_b32_e64 v20, 0x7f800000, v15, s9
    dd 0xbe8000ff, 0xbeaaaaab    ; 011f0: s_mov_b32 s0, 0xbeaaaaab
    dd 0xbf870483    ; 011f8: s_delay_alu instid0(VALU_DEP_3) | instid1(SALU_CYCLE_1)
    dd 0xcf1030f2, 0x00070000, 0x0f00070d    ; 011fc: v_dual_add_f32 v13, 1.0, v7 :: v_dual_mul_f32 v15, s0, v7
    dd 0x7c280eff, 0x3c23d70a    ; 01208: v_cmp_gt_f32_e32 vcc_lo, 0x3c23d70a, v7
    dd 0xd4140000, 0x02022aff, 0x3c23d70a    ; 01210: v_cmp_gt_f32_e64 s0, 0x3c23d70a, v21
    dd 0xcc294016, 0x0a01e514    ; 0121c: v_pk_add_f32 v[22:23], v[20:21], 1.0 op_sel_hi:[1,0]
    dd 0xcc284018, 0x0a001914    ; 01224: v_pk_mul_f32 v[24:25], v[20:21], s[12:13] op_sel_hi:[1,0]
    dd 0xd4140006, 0x020228ff, 0x3c23d70a    ; 0122c: v_cmp_gt_f32_e64 s6, 0x3c23d70a, v20
    dd 0xd4140007, 0x02021aff, 0x00800000    ; 01238: v_cmp_gt_f32_e64 s7, 0x800000, v13
    dd 0x061e1ef0    ; 01244: v_add_f32_e32 v15, 0.5, v15
    dd 0xd4140008, 0x02022cff, 0x00800000    ; 01248: v_cmp_gt_f32_e64 s8, 0x800000, v22
    dd 0xd4140009, 0x02022eff, 0x00800000    ; 01254: v_cmp_gt_f32_e64 s9, 0x800000, v23
    dd 0xcc294018, 0x0a01e118    ; 01260: v_pk_add_f32 v[24:25], v[24:25], 0.5 op_sel_hi:[1,0]
    dd 0xd5010010, 0x001d4080    ; 01268: v_cndmask_b32_e64 v16, 0, 32, s7
    dd 0xd501001a, 0x001dfe80, 0x41b17218    ; 01270: v_cndmask_b32_e64 v26, 0, 0x41b17218, s7
    dd 0x101e1f07    ; 0127c: v_mul_f32_e32 v15, v7, v15
    dd 0xd501001b, 0x00214080    ; 01280: v_cndmask_b32_e64 v27, 0, 32, s8
    dd 0xd501001c, 0x0021fe80, 0x41b17218    ; 01288: v_cndmask_b32_e64 v28, 0, 0x41b17218, s8
    dd 0xd501001d, 0x00254080    ; 01294: v_cndmask_b32_e64 v29, 0, 32, s9
    dd 0xd501001e, 0x0025fe80, 0x41b17218    ; 0129c: v_cndmask_b32_e64 v30, 0, 0x41b17218, s9
    dd 0xcc284218, 0x5a023114    ; 012a8: v_pk_mul_f32 v[24:25], v[20:21], v[24:25] neg_lo:[0,1] neg_hi:[0,1]
    dd 0xd71c000d, 0x0202210d    ; 012b0: v_ldexp_f32 v13, v13, v16
    dd 0x081e1ef2    ; 012b8: v_sub_f32_e32 v15, 1.0, v15
    dd 0xd71c0010, 0x02023716    ; 012bc: v_ldexp_f32 v16, v22, v27
    dd 0xd71c001b, 0x02023b17    ; 012c4: v_ldexp_f32 v27, v23, v29
    dd 0xcc294016, 0x0a01e518    ; 012cc: v_pk_add_f32 v[22:23], v[24:25], 1.0 op_sel_hi:[1,0]
    dd 0x7e1a4f0d    ; 012d4: v_log_f32_e32 v13, v13
    dd 0x100e1f07    ; 012d8: v_mul_f32_e32 v7, v7, v15
    dd 0x7e1e4f10    ; 012dc: v_log_f32_e32 v15, v16
    dd 0x7e204f1b    ; 012e0: v_log_f32_e32 v16, v27
    dd 0xcc284014, 0x1a022d14    ; 012e4: v_pk_mul_f32 v[20:21], v[20:21], v[22:23]
    dd 0xbf870327    ; 012ec: s_delay_alu instid0(TRANS32_DEP_3) | instskip(SKIP_1) | instid1(TRANS32_DEP_2)
    dd 0x102c1aff, 0x3f317217    ; 012f0: v_mul_f32_e32 v22, 0x3f317217, v13
    dd 0xd4110107, 0x0201ff0d, 0x7f800000    ; 012f8: v_cmp_lt_f32_e64 s7, |v13|, 0x7f800000
    dd 0x102e1eff, 0x3f317217    ; 01304: v_mul_f32_e32 v23, 0x3f317217, v15
    dd 0xd4110108, 0x0201ff0f, 0x7f800000    ; 0130c: v_cmp_lt_f32_e64 s8, |v15|, 0x7f800000
    dd 0xbf870245    ; 01318: s_delay_alu instid0(TRANS32_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_4)
    dd 0x103020ff, 0x3f317217    ; 0131c: v_mul_f32_e32 v24, 0x3f317217, v16
    dd 0xd4110109, 0x0201ff10, 0x7f800000    ; 01324: v_cmp_lt_f32_e64 s9, |v16|, 0x7f800000
    dd 0xd6130019, 0x8459ff0d, 0x3f317217    ; 01330: v_fma_f32 v25, v13, 0x3f317217, -v22
    dd 0xd613001b, 0x845dff0f, 0x3f317217    ; 0133c: v_fma_f32 v27, v15, 0x3f317217, -v23
    dd 0xd613001d, 0x8461ff10, 0x3f317217    ; 01348: v_fma_f32 v29, v16, 0x3f317217, -v24
    dd 0xbe8c00ff, 0x3377d1cf    ; 01354: s_mov_b32 s12, 0x3377d1cf
    dd 0xbf870482    ; 0135c: s_delay_alu instid0(VALU_DEP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf00000c, 0x000d000c, 0x1b000f19    ; 01360: v_dual_fmac_f32 v25, s12, v13 :: v_dual_fmac_f32 v27, s12, v15
    dd 0xbf870091    ; 0136c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xc80820ff, 0x1d163316, 0x3377d1cf    ; 01370: v_dual_fmac_f32 v29, 0x3377d1cf, v16 :: v_dual_add_f32 v22, v22, v25
    dd 0xc9083717, 0x17183b18    ; 0137c: v_dual_add_f32 v23, v23, v27 :: v_dual_add_f32 v24, v24, v29
    dd 0xbf870091    ; 01384: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf24910d, 0x0716010f, 0x0f08170d    ; 01388: v_dual_cndmask_b32 v13, v13, v22, s7 :: v_dual_cndmask_b32 v15, v15, v23, s8
    dd 0xcf245110, 0x0918010d, 0x0d001a10    ; 01394: v_dual_cndmask_b32 v16, v16, v24, s9 :: v_dual_sub_f32 v13, v13, v26
    dd 0xbf870091    ; 013a0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xc94a390f, 0x0f103d10    ; 013a4: v_dual_sub_f32 v15, v15, v28 :: v_dual_sub_f32 v16, v16, v30
    dd 0xcf24910d, 0x6a07010f, 0x14061407    ; 013ac: v_dual_cndmask_b32 v7, v13, v7, vcc_lo :: v_dual_cndmask_b32 v20, v15, v20, s6
    dd 0xbf870091    ; 013b8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf244110, 0x00150109, 0x07000715    ; 013bc: v_dual_cndmask_b32 v21, v16, v21, s0 :: v_dual_add_f32 v7, v9, v7
    dd 0xcc29400a, 0x1a02290a    ; 013c8: v_pk_add_f32 v[10:11], v[10:11], v[20:21]
    dd 0xbf870111    ; 013d0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcf249107, 0x0502010a, 0x030a0302    ; 013d4: v_dual_cndmask_b32 v2, v7, v2, s5 :: v_dual_cndmask_b32 v3, v10, v3, s10
    dd 0xd5010006, 0x002e0d0b    ; 013e0: v_cndmask_b32_e64 v6, v11, v6, s11
    dd 0xbf870222    ; 013e8: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0x7c2804ff, 0x0f800000    ; 013ec: v_cmp_gt_f32_e32 vcc_lo, 0xf800000, v2
    dd 0x100e04ff, 0x4f800000    ; 013f4: v_mul_f32_e32 v7, 0x4f800000, v2
    dd 0xd4140000, 0x020206ff, 0x0f800000    ; 013fc: v_cmp_gt_f32_e64 s0, 0xf800000, v3
    dd 0xbf870224    ; 01408: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0xd4140005, 0x02020cff, 0x0f800000    ; 0140c: v_cmp_gt_f32_e64 s5, 0xf800000, v6
    dd 0xc8c60cff, 0x090a06ff, 0x4f800000    ; 01418: v_dual_mul_f32 v9, 0x4f800000, v6 :: v_dual_mul_f32 v10, 0x4f800000, v3
    dd 0x02040f02    ; 01424: v_cndmask_b32_e32 v2, v2, v7, vcc_lo
    dd 0xbf870112    ; 01428: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcf249106, 0x05090103, 0x07000a06    ; 0142c: v_dual_cndmask_b32 v6, v6, v9, s5 :: v_dual_cndmask_b32 v7, v3, v10, s0
    dd 0x7e066702    ; 01438: v_sqrt_f32_e32 v3, v2
    dd 0xd47e0006, 0x0201ff02, 0x00000260    ; 0143c: v_cmp_class_f32_e64 s6, v2, 0x260
    dd 0xbf8703c2    ; 01448: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_3) | instid1(TRANS32_DEP_3)
    dd 0x7e126706    ; 0144c: v_sqrt_f32_e32 v9, v6
    dd 0xd47e0007, 0x0201ff06, 0x00000260    ; 01450: v_cmp_class_f32_e64 s7, v6, 0x260
    dd 0x7e146707    ; 0145c: v_sqrt_f32_e32 v10, v7
    dd 0xd47e0008, 0x0201ff07, 0x00000260    ; 01460: v_cmp_class_f32_e64 s8, v7, 0x260
    dd 0xcf4100c1, 0x00030081, 0x0d00030b    ; 0146c: v_dual_add_nc_u32 v11, -1, v3 :: v_dual_add_nc_u32 v13, 1, v3
    dd 0xbf870296    ; 01478: s_delay_alu instid0(TRANS32_DEP_2) | instskip(NEXT) | instid1(TRANS32_DEP_1)
    dd 0xcf4100c1, 0x00090081, 0x1000090f    ; 0147c: v_dual_add_nc_u32 v15, -1, v9 :: v_dual_add_nc_u32 v16, 1, v9
    dd 0xcf4100c1, 0x000a0081, 0x15000a14    ; 01488: v_dual_add_nc_u32 v20, -1, v10 :: v_dual_add_nc_u32 v21, 1, v10
    dd 0xbf870193    ; 01494: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf4d310b, 0x0203130d, 0x17020316    ; 01498: v_dual_fma_f32 v22, -v11, v3, v2 :: v_dual_fma_f32 v23, -v13, v3, v2
    dd 0xcf4d310f, 0x06091310, 0x19060918    ; 014a4: v_dual_fma_f32 v24, -v15, v9, v6 :: v_dual_fma_f32 v25, -v16, v9, v6
    dd 0xbf870193    ; 014b0: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf4d3114, 0x070a1315, 0x1b070a1a    ; 014b4: v_dual_fma_f32 v26, -v20, v10, v7 :: v_dual_fma_f32 v27, -v21, v10, v7
    dd 0xd4160009, 0x02022c80    ; 014c0: v_cmp_ge_f32_e64 s9, 0, v22
    dd 0xbf870214    ; 014c8: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd411000a, 0x02022e80    ; 014cc: v_cmp_lt_f32_e64 s10, 0, v23
    dd 0xd416000b, 0x02023080    ; 014d4: v_cmp_ge_f32_e64 s11, 0, v24
    dd 0xd411000c, 0x02023280    ; 014dc: v_cmp_lt_f32_e64 s12, 0, v25
    dd 0xd416000d, 0x02023480    ; 014e4: v_cmp_ge_f32_e64 s13, 0, v26
    dd 0xd411000e, 0x02023680    ; 014ec: v_cmp_lt_f32_e64 s14, 0, v27
    dd 0xd5010003, 0x00261703    ; 014f4: v_cndmask_b32_e64 v3, v3, v11, s9
    dd 0xbf870093    ; 014fc: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf249109, 0x0b0f010a, 0x0a0d1409    ; 01500: v_dual_cndmask_b32 v9, v9, v15, s11 :: v_dual_cndmask_b32 v10, v10, v20, s13
    dd 0xcf249103, 0x0a0d0109, 0x090c1003    ; 0150c: v_dual_cndmask_b32 v3, v3, v13, s10 :: v_dual_cndmask_b32 v9, v9, v16, s12
    dd 0xbe8900ff, 0x37800000    ; 01518: s_mov_b32 s9, 0x37800000
    dd 0xbf870481    ; 01520: s_delay_alu instid0(VALU_DEP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf24310a, 0x0e150009, 0x0b00030a    ; 01524: v_dual_cndmask_b32 v10, v10, v21, s14 :: v_dual_mul_f32 v11, s9, v3
    dd 0xbe8900ff, 0x37800000    ; 01530: s_mov_b32 s9, 0x37800000
    dd 0xbf870481    ; 01538: s_delay_alu instid0(VALU_DEP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf0c3009, 0x00090009, 0x0f000a0d    ; 0153c: v_dual_mul_f32 v13, s9, v9 :: v_dual_mul_f32 v15, s9, v10
    dd 0xbf870091    ; 01548: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf249103, 0x6a0b0109, 0x09050d03    ; 0154c: v_dual_cndmask_b32 v3, v3, v11, vcc_lo :: v_dual_cndmask_b32 v9, v9, v13, s5
    dd 0xcf24910a, 0x000f0103, 0x0306020a    ; 01558: v_dual_cndmask_b32 v10, v10, v15, s0 :: v_dual_cndmask_b32 v3, v3, v2, s6
    dd 0xbf870111    ; 01564: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcf249109, 0x0706010a, 0x0a08070b    ; 01568: v_dual_cndmask_b32 v11, v9, v6, s7 :: v_dual_cndmask_b32 v10, v10, v7, s8
    dd 0x0604070e    ; 01574: v_add_f32_e32 v2, v14, v3
    dd 0xbf870112    ; 01578: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc29400e, 0x1a021512    ; 0157c: v_pk_add_f32 v[14:15], v[18:19], v[10:11]
    dd 0x7e0c02fa, 0xff016102    ; 01584: v_mov_b32_dpp v6, v2 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0x7e0e02fa, 0xff016202    ; 0158c: v_mov_b32_dpp v7, v2 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0x7e1202fa, 0xff016302    ; 01594: v_mov_b32_dpp v9, v2 row_xmask:3 row_mask:0xf bank_mask:0xf
    dd 0xbf870004    ; 0159c: s_delay_alu instid0(VALU_DEP_4)
    dd 0x7e1a02fa, 0xff01610e    ; 015a0: v_mov_b32_dpp v13, v14 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0x7e2002fa, 0xff01610f    ; 015a8: v_mov_b32_dpp v16, v15 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0x7e2402fa, 0xff01620e    ; 015b0: v_mov_b32_dpp v18, v14 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0x7e2602fa, 0xff01620f    ; 015b8: v_mov_b32_dpp v19, v15 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0x7e2802fa, 0xff01630e    ; 015c0: v_mov_b32_dpp v20, v14 row_xmask:3 row_mask:0xf bank_mask:0xf
    dd 0x7e2a02fa, 0xff01630f    ; 015c8: v_mov_b32_dpp v21, v15 row_xmask:3 row_mask:0xf bank_mask:0xf
    dd 0x7c8204c1    ; 015d0: v_cmp_lt_i32_e32 vcc_lo, -1, v2
    dd 0xd41d0000, 0x02020480    ; 015d4: v_cmp_neq_f32_e64 s0, 0, v2
    dd 0xd4410005, 0x02021cc1    ; 015dc: v_cmp_lt_i32_e64 s5, -1, v14
    dd 0xd41d0006, 0x02021c80    ; 015e4: v_cmp_neq_f32_e64 s6, 0, v14
    dd 0xd4410007, 0x02021ec1    ; 015ec: v_cmp_lt_i32_e64 s7, -1, v15
    dd 0xd41d0008, 0x02021e80    ; 015f4: v_cmp_neq_f32_e64 s8, 0, v15
    dd 0xd4140009, 0x0202050e    ; 015fc: v_cmp_gt_f32_e64 s9, v14, v2
    dd 0xd414000a, 0x0202050f    ; 01604: v_cmp_gt_f32_e64 s10, v15, v2
    dd 0xd416000b, 0x02021d02    ; 0160c: v_cmp_ge_f32_e64 s11, v2, v14
    dd 0xd414000c, 0x02021d0f    ; 01614: v_cmp_gt_f32_e64 s12, v15, v14
    dd 0xd416000d, 0x02021f02    ; 0161c: v_cmp_ge_f32_e64 s13, v2, v15
    dd 0xd416000e, 0x02021f0e    ; 01624: v_cmp_ge_f32_e64 s14, v14, v15
    dd 0xd5010016, 0x01a98281    ; 0162c: v_cndmask_b32_e64 v22, 1, -1, vcc_lo
    dd 0xd5010017, 0x00158281    ; 01634: v_cndmask_b32_e64 v23, 1, -1, s5
    dd 0xd5010018, 0x001d8281    ; 0163c: v_cndmask_b32_e64 v24, 1, -1, s7
    dd 0xd5010019, 0x00250280    ; 01644: v_cndmask_b32_e64 v25, 0, 1, s9
    dd 0xd501001a, 0x00290280    ; 0164c: v_cndmask_b32_e64 v26, 0, 1, s10
    dd 0xd501001b, 0x002d0280    ; 01654: v_cndmask_b32_e64 v27, 0, 1, s11
    dd 0xd501001c, 0x00310280    ; 0165c: v_cndmask_b32_e64 v28, 0, 1, s12
    dd 0xd501001d, 0x00350280    ; 01664: v_cndmask_b32_e64 v29, 0, 1, s13
    dd 0xd501001e, 0x00390280    ; 0166c: v_cndmask_b32_e64 v30, 0, 1, s14
    dd 0x4a2c0516    ; 01674: v_add_nc_u32_e32 v22, v22, v2
    dd 0xcf410117, 0x000e0118, 0x18000f17    ; 01678: v_dual_add_nc_u32 v23, v23, v14 :: v_dual_add_nc_u32 v24, v24, v15
    dd 0xbf870112    ; 01684: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010016, 0x00022cff, 0x80000001    ; 01688: v_cndmask_b32_e64 v22, 0x80000001, v22, s0
    dd 0xd5010017, 0x001a2eff, 0x80000001    ; 01694: v_cndmask_b32_e64 v23, 0x80000001, v23, s6
    dd 0xbf870193    ; 016a0: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd5010018, 0x002230ff, 0x80000001    ; 016a4: v_cndmask_b32_e64 v24, 0x80000001, v24, s8
    dd 0xcf249116, 0x01020116, 0x2002021f    ; 016b0: v_dual_cndmask_b32 v31, v22, v2, s1 :: v_dual_cndmask_b32 v32, v22, v2, s2
    dd 0xcf249116, 0x03020116, 0x16040221    ; 016bc: v_dual_cndmask_b32 v33, v22, v2, s3 :: v_dual_cndmask_b32 v22, v22, v2, s4
    dd 0xbf870004    ; 016c8: s_delay_alu instid0(VALU_DEP_4)
    dd 0xcf249117, 0x010e0117, 0x23020e22    ; 016cc: v_dual_cndmask_b32 v34, v23, v14, s1 :: v_dual_cndmask_b32 v35, v23, v14, s2
    dd 0xcf249117, 0x030e0117, 0x17040e24    ; 016d8: v_dual_cndmask_b32 v36, v23, v14, s3 :: v_dual_cndmask_b32 v23, v23, v14, s4
    dd 0xcf249118, 0x010f0118, 0x26020f25    ; 016e4: v_dual_cndmask_b32 v37, v24, v15, s1 :: v_dual_cndmask_b32 v38, v24, v15, s2
    dd 0xcf249118, 0x030f0118, 0x18040f27    ; 016f0: v_dual_cndmask_b32 v39, v24, v15, s3 :: v_dual_cndmask_b32 v24, v24, v15, s4
    dd 0x7c220d1f    ; 016fc: v_cmp_lt_f32_e32 vcc_lo, v31, v6
    dd 0xd4110000, 0x02020d22    ; 01700: v_cmp_lt_f32_e64 s0, v34, v6
    dd 0xbf870004    ; 01708: s_delay_alu instid0(VALU_DEP_4)
    dd 0xd4110005, 0x02020d25    ; 0170c: v_cmp_lt_f32_e64 s5, v37, v6
    dd 0xd4110006, 0x02021b1f    ; 01714: v_cmp_lt_f32_e64 s6, v31, v13
    dd 0xd4110007, 0x02021b22    ; 0171c: v_cmp_lt_f32_e64 s7, v34, v13
    dd 0xd4110008, 0x02021b25    ; 01724: v_cmp_lt_f32_e64 s8, v37, v13
    dd 0xd4110009, 0x0202211f    ; 0172c: v_cmp_lt_f32_e64 s9, v31, v16
    dd 0xd411000a, 0x02022122    ; 01734: v_cmp_lt_f32_e64 s10, v34, v16
    dd 0xd411000b, 0x02022125    ; 0173c: v_cmp_lt_f32_e64 s11, v37, v16
    dd 0xd411000c, 0x02020f20    ; 01744: v_cmp_lt_f32_e64 s12, v32, v7
    dd 0xd411000d, 0x02020f23    ; 0174c: v_cmp_lt_f32_e64 s13, v35, v7
    dd 0xd411000e, 0x02020f26    ; 01754: v_cmp_lt_f32_e64 s14, v38, v7
    dd 0xd411000f, 0x02022520    ; 0175c: v_cmp_lt_f32_e64 s15, v32, v18
    dd 0xd4110010, 0x02022523    ; 01764: v_cmp_lt_f32_e64 s16, v35, v18
    dd 0xd4110011, 0x02022526    ; 0176c: v_cmp_lt_f32_e64 s17, v38, v18
    dd 0xd4110012, 0x02022720    ; 01774: v_cmp_lt_f32_e64 s18, v32, v19
    dd 0xd4110013, 0x02022723    ; 0177c: v_cmp_lt_f32_e64 s19, v35, v19
    dd 0xd4110014, 0x02022726    ; 01784: v_cmp_lt_f32_e64 s20, v38, v19
    dd 0xd4110015, 0x02021320    ; 0178c: v_cmp_lt_f32_e64 s21, v32, v9
    dd 0xd4110016, 0x02021323    ; 01794: v_cmp_lt_f32_e64 s22, v35, v9
    dd 0xd4110017, 0x02021326    ; 0179c: v_cmp_lt_f32_e64 s23, v38, v9
    dd 0xd4110018, 0x02022920    ; 017a4: v_cmp_lt_f32_e64 s24, v32, v20
    dd 0xd4110019, 0x02022923    ; 017ac: v_cmp_lt_f32_e64 s25, v35, v20
    dd 0xd411001a, 0x02022926    ; 017b4: v_cmp_lt_f32_e64 s26, v38, v20
    dd 0xd411001b, 0x02022b20    ; 017bc: v_cmp_lt_f32_e64 s27, v32, v21
    dd 0xd411001c, 0x02022b23    ; 017c4: v_cmp_lt_f32_e64 s28, v35, v21
    dd 0xd411001d, 0x02022b26    ; 017cc: v_cmp_lt_f32_e64 s29, v38, v21
    dd 0xd5207c06, 0x01aa331a    ; 017d4: v_add_co_ci_u32_e64 v6, null, v26, v25, vcc_lo
    dd 0xd5207c07, 0x0002371c    ; 017dc: v_add_co_ci_u32_e64 v7, null, v28, v27, s0
    dd 0xd5207c09, 0x00163d1d    ; 017e4: v_add_co_ci_u32_e64 v9, null, v29, v30, s5
    dd 0xd501000d, 0x00190280    ; 017ec: v_cndmask_b32_e64 v13, 0, 1, s6
    dd 0xd5010010, 0x001d0280    ; 017f4: v_cndmask_b32_e64 v16, 0, 1, s7
    dd 0xd5010012, 0x00210280    ; 017fc: v_cndmask_b32_e64 v18, 0, 1, s8
    dd 0xd5010013, 0x00310280    ; 01804: v_cndmask_b32_e64 v19, 0, 1, s12
    dd 0xd5010014, 0x00350280    ; 0180c: v_cndmask_b32_e64 v20, 0, 1, s13
    dd 0xd5010015, 0x00390280    ; 01814: v_cndmask_b32_e64 v21, 0, 1, s14
    dd 0xd5010019, 0x00490280    ; 0181c: v_cndmask_b32_e64 v25, 0, 1, s18
    dd 0xd501001a, 0x004d0280    ; 01824: v_cndmask_b32_e64 v26, 0, 1, s19
    dd 0xd501001b, 0x00510280    ; 0182c: v_cndmask_b32_e64 v27, 0, 1, s20
    dd 0xd501001c, 0x00610280    ; 01834: v_cndmask_b32_e64 v28, 0, 1, s24
    dd 0xd501001d, 0x00650280    ; 0183c: v_cndmask_b32_e64 v29, 0, 1, s25
    dd 0xd501001e, 0x00690280    ; 01844: v_cndmask_b32_e64 v30, 0, 1, s26
    dd 0xd5207c06, 0x00261b06    ; 0184c: v_add_co_ci_u32_e64 v6, null, v6, v13, s9
    dd 0xd5207c07, 0x002a2107    ; 01854: v_add_co_ci_u32_e64 v7, null, v7, v16, s10
    dd 0xd5207c09, 0x002e2509    ; 0185c: v_add_co_ci_u32_e64 v9, null, v9, v18, s11
    dd 0xbf870193    ; 01864: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd5207c06, 0x003e2706    ; 01868: v_add_co_ci_u32_e64 v6, null, v6, v19, s15
    dd 0xd5207c07, 0x00422907    ; 01870: v_add_co_ci_u32_e64 v7, null, v7, v20, s16
    dd 0xbf870193    ; 01878: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd5207c09, 0x00462b09    ; 0187c: v_add_co_ci_u32_e64 v9, null, v9, v21, s17
    dd 0xd5207c06, 0x00563306    ; 01884: v_add_co_ci_u32_e64 v6, null, v6, v25, s21
    dd 0xbf870193    ; 0188c: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd5207c07, 0x005a3507    ; 01890: v_add_co_ci_u32_e64 v7, null, v7, v26, s22
    dd 0xd5207c09, 0x005e3709    ; 01898: v_add_co_ci_u32_e64 v9, null, v9, v27, s23
    dd 0xbf870193    ; 018a0: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd5207c06, 0x006e3906    ; 018a4: v_add_co_ci_u32_e64 v6, null, v6, v28, s27
    dd 0xd5207c07, 0x00723b07    ; 018ac: v_add_co_ci_u32_e64 v7, null, v7, v29, s28
    dd 0xbf870003    ; 018b4: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd5207c09, 0x00763d09    ; 018b8: v_add_co_ci_u32_e64 v9, null, v9, v30, s29
    dd 0x7e1a02fa, 0xff016402    ; 018c0: v_mov_b32_dpp v13, v2 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0x7e2002fa, 0xff01640e    ; 018c8: v_mov_b32_dpp v16, v14 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0x7e2402fa, 0xff01640f    ; 018d0: v_mov_b32_dpp v18, v15 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0x7e2602fa, 0xff016502    ; 018d8: v_mov_b32_dpp v19, v2 row_xmask:5 row_mask:0xf bank_mask:0xf
    dd 0x7e2802fa, 0xff01650e    ; 018e0: v_mov_b32_dpp v20, v14 row_xmask:5 row_mask:0xf bank_mask:0xf
    dd 0x7e2a02fa, 0xff01650f    ; 018e8: v_mov_b32_dpp v21, v15 row_xmask:5 row_mask:0xf bank_mask:0xf
    dd 0x7e3202fa, 0xff016602    ; 018f0: v_mov_b32_dpp v25, v2 row_xmask:6 row_mask:0xf bank_mask:0xf
    dd 0x7e3402fa, 0xff01660e    ; 018f8: v_mov_b32_dpp v26, v14 row_xmask:6 row_mask:0xf bank_mask:0xf
    dd 0x7e3602fa, 0xff01660f    ; 01900: v_mov_b32_dpp v27, v15 row_xmask:6 row_mask:0xf bank_mask:0xf
    dd 0x7e3802fa, 0xff016702    ; 01908: v_mov_b32_dpp v28, v2 row_xmask:7 row_mask:0xf bank_mask:0xf
    dd 0x7e3a02fa, 0xff01670e    ; 01910: v_mov_b32_dpp v29, v14 row_xmask:7 row_mask:0xf bank_mask:0xf
    dd 0x7e3c02fa, 0xff01670f    ; 01918: v_mov_b32_dpp v30, v15 row_xmask:7 row_mask:0xf bank_mask:0xf
    dd 0x7c221b21    ; 01920: v_cmp_lt_f32_e32 vcc_lo, v33, v13
    dd 0xd4110000, 0x02021b24    ; 01924: v_cmp_lt_f32_e64 s0, v36, v13
    dd 0xd4110005, 0x02021b27    ; 0192c: v_cmp_lt_f32_e64 s5, v39, v13
    dd 0xd4110006, 0x02022121    ; 01934: v_cmp_lt_f32_e64 s6, v33, v16
    dd 0xd4110007, 0x02022124    ; 0193c: v_cmp_lt_f32_e64 s7, v36, v16
    dd 0xd4110008, 0x02022127    ; 01944: v_cmp_lt_f32_e64 s8, v39, v16
    dd 0xd4110009, 0x02022521    ; 0194c: v_cmp_lt_f32_e64 s9, v33, v18
    dd 0xd411000a, 0x02022524    ; 01954: v_cmp_lt_f32_e64 s10, v36, v18
    dd 0xd411000b, 0x02022527    ; 0195c: v_cmp_lt_f32_e64 s11, v39, v18
    dd 0xd411000c, 0x02022721    ; 01964: v_cmp_lt_f32_e64 s12, v33, v19
    dd 0xd411000d, 0x02022724    ; 0196c: v_cmp_lt_f32_e64 s13, v36, v19
    dd 0xd411000e, 0x02022727    ; 01974: v_cmp_lt_f32_e64 s14, v39, v19
    dd 0xd411000f, 0x02022921    ; 0197c: v_cmp_lt_f32_e64 s15, v33, v20
    dd 0xd4110010, 0x02022924    ; 01984: v_cmp_lt_f32_e64 s16, v36, v20
    dd 0xd4110011, 0x02022927    ; 0198c: v_cmp_lt_f32_e64 s17, v39, v20
    dd 0xd4110012, 0x02022b21    ; 01994: v_cmp_lt_f32_e64 s18, v33, v21
    dd 0xd4110013, 0x02022b24    ; 0199c: v_cmp_lt_f32_e64 s19, v36, v21
    dd 0xd4110014, 0x02022b27    ; 019a4: v_cmp_lt_f32_e64 s20, v39, v21
    dd 0xd4110015, 0x02023321    ; 019ac: v_cmp_lt_f32_e64 s21, v33, v25
    dd 0xd4110016, 0x02023324    ; 019b4: v_cmp_lt_f32_e64 s22, v36, v25
    dd 0xd4110017, 0x02023327    ; 019bc: v_cmp_lt_f32_e64 s23, v39, v25
    dd 0xd4110018, 0x02023521    ; 019c4: v_cmp_lt_f32_e64 s24, v33, v26
    dd 0xd4110019, 0x02023524    ; 019cc: v_cmp_lt_f32_e64 s25, v36, v26
    dd 0xd411001a, 0x02023527    ; 019d4: v_cmp_lt_f32_e64 s26, v39, v26
    dd 0xd411001b, 0x02023721    ; 019dc: v_cmp_lt_f32_e64 s27, v33, v27
    dd 0xd411001c, 0x02023724    ; 019e4: v_cmp_lt_f32_e64 s28, v36, v27
    dd 0xd411001d, 0x02023727    ; 019ec: v_cmp_lt_f32_e64 s29, v39, v27
    dd 0xd411001e, 0x02023921    ; 019f4: v_cmp_lt_f32_e64 s30, v33, v28
    dd 0xd411001f, 0x02023924    ; 019fc: v_cmp_lt_f32_e64 s31, v36, v28
    dd 0xd4110021, 0x02023927    ; 01a04: v_cmp_lt_f32_e64 s33, v39, v28
    dd 0xd4110022, 0x02023b21    ; 01a0c: v_cmp_lt_f32_e64 s34, v33, v29
    dd 0xd4110023, 0x02023b24    ; 01a14: v_cmp_lt_f32_e64 s35, v36, v29
    dd 0xd4110024, 0x02023b27    ; 01a1c: v_cmp_lt_f32_e64 s36, v39, v29
    dd 0xd4110025, 0x02023d21    ; 01a24: v_cmp_lt_f32_e64 s37, v33, v30
    dd 0xd4110026, 0x02023d24    ; 01a2c: v_cmp_lt_f32_e64 s38, v36, v30
    dd 0xd4110027, 0x02023d27    ; 01a34: v_cmp_lt_f32_e64 s39, v39, v30
    dd 0xd501000d, 0x01a90280    ; 01a3c: v_cndmask_b32_e64 v13, 0, 1, vcc_lo
    dd 0xd5010010, 0x00010280    ; 01a44: v_cndmask_b32_e64 v16, 0, 1, s0
    dd 0xd5010012, 0x00150280    ; 01a4c: v_cndmask_b32_e64 v18, 0, 1, s5
    dd 0xd5010013, 0x00250280    ; 01a54: v_cndmask_b32_e64 v19, 0, 1, s9
    dd 0xd5010014, 0x00290280    ; 01a5c: v_cndmask_b32_e64 v20, 0, 1, s10
    dd 0xd5010015, 0x002d0280    ; 01a64: v_cndmask_b32_e64 v21, 0, 1, s11
    dd 0xd5010019, 0x003d0280    ; 01a6c: v_cndmask_b32_e64 v25, 0, 1, s15
    dd 0xd501001a, 0x00410280    ; 01a74: v_cndmask_b32_e64 v26, 0, 1, s16
    dd 0xd501001b, 0x00450280    ; 01a7c: v_cndmask_b32_e64 v27, 0, 1, s17
    dd 0xd501001c, 0x00550280    ; 01a84: v_cndmask_b32_e64 v28, 0, 1, s21
    dd 0xd501001d, 0x00590280    ; 01a8c: v_cndmask_b32_e64 v29, 0, 1, s22
    dd 0xd501001e, 0x005d0280    ; 01a94: v_cndmask_b32_e64 v30, 0, 1, s23
    dd 0xd501001f, 0x006d0280    ; 01a9c: v_cndmask_b32_e64 v31, 0, 1, s27
    dd 0xd5010020, 0x00710280    ; 01aa4: v_cndmask_b32_e64 v32, 0, 1, s28
    dd 0xd5010021, 0x00750280    ; 01aac: v_cndmask_b32_e64 v33, 0, 1, s29
    dd 0xd5010022, 0x00890280    ; 01ab4: v_cndmask_b32_e64 v34, 0, 1, s34
    dd 0xd5010023, 0x008d0280    ; 01abc: v_cndmask_b32_e64 v35, 0, 1, s35
    dd 0xd5010024, 0x00910280    ; 01ac4: v_cndmask_b32_e64 v36, 0, 1, s36
    dd 0xd5207c06, 0x001a1b06    ; 01acc: v_add_co_ci_u32_e64 v6, null, v6, v13, s6
    dd 0xd5207c07, 0x001e2107    ; 01ad4: v_add_co_ci_u32_e64 v7, null, v7, v16, s7
    dd 0xd5207c09, 0x00222509    ; 01adc: v_add_co_ci_u32_e64 v9, null, v9, v18, s8
    dd 0xbf870193    ; 01ae4: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd5207c06, 0x00322706    ; 01ae8: v_add_co_ci_u32_e64 v6, null, v6, v19, s12
    dd 0xd5207c07, 0x00362907    ; 01af0: v_add_co_ci_u32_e64 v7, null, v7, v20, s13
    dd 0xbf870193    ; 01af8: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd5207c09, 0x003a2b09    ; 01afc: v_add_co_ci_u32_e64 v9, null, v9, v21, s14
    dd 0xd5207c06, 0x004a3306    ; 01b04: v_add_co_ci_u32_e64 v6, null, v6, v25, s18
    dd 0xbf870193    ; 01b0c: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd5207c07, 0x004e3507    ; 01b10: v_add_co_ci_u32_e64 v7, null, v7, v26, s19
    dd 0xd5207c09, 0x00523709    ; 01b18: v_add_co_ci_u32_e64 v9, null, v9, v27, s20
    dd 0xbf870193    ; 01b20: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd5207c06, 0x00623906    ; 01b24: v_add_co_ci_u32_e64 v6, null, v6, v28, s24
    dd 0xd5207c07, 0x00663b07    ; 01b2c: v_add_co_ci_u32_e64 v7, null, v7, v29, s25
    dd 0xbf870193    ; 01b34: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd5207c09, 0x006a3d09    ; 01b38: v_add_co_ci_u32_e64 v9, null, v9, v30, s26
    dd 0xd5207c06, 0x007a3f06    ; 01b40: v_add_co_ci_u32_e64 v6, null, v6, v31, s30
    dd 0xbf870193    ; 01b48: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd5207c07, 0x007e4107    ; 01b4c: v_add_co_ci_u32_e64 v7, null, v7, v32, s31
    dd 0xd5207c09, 0x00864309    ; 01b54: v_add_co_ci_u32_e64 v9, null, v9, v33, s33
    dd 0xbf870193    ; 01b5c: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd5207c06, 0x00964506    ; 01b60: v_add_co_ci_u32_e64 v6, null, v6, v34, s37
    dd 0xd5207c07, 0x009a4707    ; 01b68: v_add_co_ci_u32_e64 v7, null, v7, v35, s38
    dd 0xbf870003    ; 01b70: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd5207c09, 0x009e4909    ; 01b74: v_add_co_ci_u32_e64 v9, null, v9, v36, s39
    dd 0x7e1a02fa, 0xff016802    ; 01b7c: v_mov_b32_dpp v13, v2 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0x7e2002fa, 0xff01680e    ; 01b84: v_mov_b32_dpp v16, v14 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0x7e2402fa, 0xff01680f    ; 01b8c: v_mov_b32_dpp v18, v15 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0x7e2602fa, 0xff016902    ; 01b94: v_mov_b32_dpp v19, v2 row_xmask:9 row_mask:0xf bank_mask:0xf
    dd 0x7e2802fa, 0xff01690e    ; 01b9c: v_mov_b32_dpp v20, v14 row_xmask:9 row_mask:0xf bank_mask:0xf
    dd 0x7e2a02fa, 0xff01690f    ; 01ba4: v_mov_b32_dpp v21, v15 row_xmask:9 row_mask:0xf bank_mask:0xf
    dd 0x7e3202fa, 0xff016a02    ; 01bac: v_mov_b32_dpp v25, v2 row_xmask:10 row_mask:0xf bank_mask:0xf
    dd 0x7e3402fa, 0xff016a0e    ; 01bb4: v_mov_b32_dpp v26, v14 row_xmask:10 row_mask:0xf bank_mask:0xf
    dd 0x7e3602fa, 0xff016a0f    ; 01bbc: v_mov_b32_dpp v27, v15 row_xmask:10 row_mask:0xf bank_mask:0xf
    dd 0x7e3802fa, 0xff016b02    ; 01bc4: v_mov_b32_dpp v28, v2 row_xmask:11 row_mask:0xf bank_mask:0xf
    dd 0x7e3a02fa, 0xff016b0e    ; 01bcc: v_mov_b32_dpp v29, v14 row_xmask:11 row_mask:0xf bank_mask:0xf
    dd 0x7e3c02fa, 0xff016b0f    ; 01bd4: v_mov_b32_dpp v30, v15 row_xmask:11 row_mask:0xf bank_mask:0xf
    dd 0x7c221b16    ; 01bdc: v_cmp_lt_f32_e32 vcc_lo, v22, v13
    dd 0xd4110000, 0x02021b17    ; 01be0: v_cmp_lt_f32_e64 s0, v23, v13
    dd 0xd4110005, 0x02021b18    ; 01be8: v_cmp_lt_f32_e64 s5, v24, v13
    dd 0xd4110006, 0x02022116    ; 01bf0: v_cmp_lt_f32_e64 s6, v22, v16
    dd 0xd4110007, 0x02022117    ; 01bf8: v_cmp_lt_f32_e64 s7, v23, v16
    dd 0xd4110008, 0x02022118    ; 01c00: v_cmp_lt_f32_e64 s8, v24, v16
    dd 0xd4110009, 0x02022516    ; 01c08: v_cmp_lt_f32_e64 s9, v22, v18
    dd 0xd411000a, 0x02022517    ; 01c10: v_cmp_lt_f32_e64 s10, v23, v18
    dd 0xd411000b, 0x02022518    ; 01c18: v_cmp_lt_f32_e64 s11, v24, v18
    dd 0xd411000c, 0x02022716    ; 01c20: v_cmp_lt_f32_e64 s12, v22, v19
    dd 0xd411000d, 0x02022717    ; 01c28: v_cmp_lt_f32_e64 s13, v23, v19
    dd 0xd411000e, 0x02022718    ; 01c30: v_cmp_lt_f32_e64 s14, v24, v19
    dd 0xd411000f, 0x02022916    ; 01c38: v_cmp_lt_f32_e64 s15, v22, v20
    dd 0xd4110010, 0x02022917    ; 01c40: v_cmp_lt_f32_e64 s16, v23, v20
    dd 0xd4110011, 0x02022918    ; 01c48: v_cmp_lt_f32_e64 s17, v24, v20
    dd 0xd4110012, 0x02022b16    ; 01c50: v_cmp_lt_f32_e64 s18, v22, v21
    dd 0xd4110013, 0x02022b17    ; 01c58: v_cmp_lt_f32_e64 s19, v23, v21
    dd 0xd4110014, 0x02022b18    ; 01c60: v_cmp_lt_f32_e64 s20, v24, v21
    dd 0xd4110015, 0x02023316    ; 01c68: v_cmp_lt_f32_e64 s21, v22, v25
    dd 0xd4110016, 0x02023317    ; 01c70: v_cmp_lt_f32_e64 s22, v23, v25
    dd 0xd4110017, 0x02023318    ; 01c78: v_cmp_lt_f32_e64 s23, v24, v25
    dd 0xd4110018, 0x02023516    ; 01c80: v_cmp_lt_f32_e64 s24, v22, v26
    dd 0xd4110019, 0x02023517    ; 01c88: v_cmp_lt_f32_e64 s25, v23, v26
    dd 0xd411001a, 0x02023518    ; 01c90: v_cmp_lt_f32_e64 s26, v24, v26
    dd 0xd411001b, 0x02023716    ; 01c98: v_cmp_lt_f32_e64 s27, v22, v27
    dd 0xd411001c, 0x02023717    ; 01ca0: v_cmp_lt_f32_e64 s28, v23, v27
    dd 0xd411001d, 0x02023718    ; 01ca8: v_cmp_lt_f32_e64 s29, v24, v27
    dd 0xd411001e, 0x02023916    ; 01cb0: v_cmp_lt_f32_e64 s30, v22, v28
    dd 0xd411001f, 0x02023917    ; 01cb8: v_cmp_lt_f32_e64 s31, v23, v28
    dd 0xd4110021, 0x02023918    ; 01cc0: v_cmp_lt_f32_e64 s33, v24, v28
    dd 0xd4110022, 0x02023b16    ; 01cc8: v_cmp_lt_f32_e64 s34, v22, v29
    dd 0xd4110023, 0x02023b17    ; 01cd0: v_cmp_lt_f32_e64 s35, v23, v29
    dd 0xd4110024, 0x02023b18    ; 01cd8: v_cmp_lt_f32_e64 s36, v24, v29
    dd 0xd4110025, 0x02023d16    ; 01ce0: v_cmp_lt_f32_e64 s37, v22, v30
    dd 0xd4110026, 0x02023d17    ; 01ce8: v_cmp_lt_f32_e64 s38, v23, v30
    dd 0xd4110027, 0x02023d18    ; 01cf0: v_cmp_lt_f32_e64 s39, v24, v30
    dd 0xd501000d, 0x01a90280    ; 01cf8: v_cndmask_b32_e64 v13, 0, 1, vcc_lo
    dd 0xd5010010, 0x00010280    ; 01d00: v_cndmask_b32_e64 v16, 0, 1, s0
    dd 0xd5010012, 0x00150280    ; 01d08: v_cndmask_b32_e64 v18, 0, 1, s5
    dd 0xd5010013, 0x00250280    ; 01d10: v_cndmask_b32_e64 v19, 0, 1, s9
    dd 0xd5010014, 0x00290280    ; 01d18: v_cndmask_b32_e64 v20, 0, 1, s10
    dd 0xd5010015, 0x002d0280    ; 01d20: v_cndmask_b32_e64 v21, 0, 1, s11
    dd 0xd5010019, 0x003d0280    ; 01d28: v_cndmask_b32_e64 v25, 0, 1, s15
    dd 0xd501001a, 0x00410280    ; 01d30: v_cndmask_b32_e64 v26, 0, 1, s16
    dd 0xd501001b, 0x00450280    ; 01d38: v_cndmask_b32_e64 v27, 0, 1, s17
    dd 0xd501001c, 0x00550280    ; 01d40: v_cndmask_b32_e64 v28, 0, 1, s21
    dd 0xd501001d, 0x00590280    ; 01d48: v_cndmask_b32_e64 v29, 0, 1, s22
    dd 0xd501001e, 0x005d0280    ; 01d50: v_cndmask_b32_e64 v30, 0, 1, s23
    dd 0xd501001f, 0x006d0280    ; 01d58: v_cndmask_b32_e64 v31, 0, 1, s27
    dd 0xd5010020, 0x00710280    ; 01d60: v_cndmask_b32_e64 v32, 0, 1, s28
    dd 0xd5010021, 0x00750280    ; 01d68: v_cndmask_b32_e64 v33, 0, 1, s29
    dd 0xd5010022, 0x00890280    ; 01d70: v_cndmask_b32_e64 v34, 0, 1, s34
    dd 0xd5010023, 0x008d0280    ; 01d78: v_cndmask_b32_e64 v35, 0, 1, s35
    dd 0xd5010024, 0x00910280    ; 01d80: v_cndmask_b32_e64 v36, 0, 1, s36
    dd 0xd5207c06, 0x001a1b06    ; 01d88: v_add_co_ci_u32_e64 v6, null, v6, v13, s6
    dd 0xd5207c07, 0x001e2107    ; 01d90: v_add_co_ci_u32_e64 v7, null, v7, v16, s7
    dd 0xd5207c09, 0x00222509    ; 01d98: v_add_co_ci_u32_e64 v9, null, v9, v18, s8
    dd 0xbf870193    ; 01da0: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd5207c06, 0x00322706    ; 01da4: v_add_co_ci_u32_e64 v6, null, v6, v19, s12
    dd 0xd5207c07, 0x00362907    ; 01dac: v_add_co_ci_u32_e64 v7, null, v7, v20, s13
    dd 0xbf870193    ; 01db4: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd5207c09, 0x003a2b09    ; 01db8: v_add_co_ci_u32_e64 v9, null, v9, v21, s14
    dd 0xd5207c06, 0x004a3306    ; 01dc0: v_add_co_ci_u32_e64 v6, null, v6, v25, s18
    dd 0xbf870193    ; 01dc8: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd5207c07, 0x004e3507    ; 01dcc: v_add_co_ci_u32_e64 v7, null, v7, v26, s19
    dd 0xd5207c09, 0x00523709    ; 01dd4: v_add_co_ci_u32_e64 v9, null, v9, v27, s20
    dd 0xbf870193    ; 01ddc: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd5207c06, 0x00623906    ; 01de0: v_add_co_ci_u32_e64 v6, null, v6, v28, s24
    dd 0xd5207c07, 0x00663b07    ; 01de8: v_add_co_ci_u32_e64 v7, null, v7, v29, s25
    dd 0xbf870193    ; 01df0: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd5207c09, 0x006a3d09    ; 01df4: v_add_co_ci_u32_e64 v9, null, v9, v30, s26
    dd 0xd5207c06, 0x007a3f06    ; 01dfc: v_add_co_ci_u32_e64 v6, null, v6, v31, s30
    dd 0xbf870193    ; 01e04: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd5207c07, 0x007e4107    ; 01e08: v_add_co_ci_u32_e64 v7, null, v7, v32, s31
    dd 0xd5207c09, 0x00864309    ; 01e10: v_add_co_ci_u32_e64 v9, null, v9, v33, s33
    dd 0xbf870193    ; 01e18: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd5207c06, 0x00964506    ; 01e1c: v_add_co_ci_u32_e64 v6, null, v6, v34, s37
    dd 0xd5207c07, 0x009a4707    ; 01e24: v_add_co_ci_u32_e64 v7, null, v7, v35, s38
    dd 0xbf870003    ; 01e2c: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd5207c09, 0x009e4909    ; 01e30: v_add_co_ci_u32_e64 v9, null, v9, v36, s39
    dd 0x7e1a02fa, 0xff016c02    ; 01e38: v_mov_b32_dpp v13, v2 row_xmask:12 row_mask:0xf bank_mask:0xf
    dd 0x7e2002fa, 0xff016c0e    ; 01e40: v_mov_b32_dpp v16, v14 row_xmask:12 row_mask:0xf bank_mask:0xf
    dd 0x7e2402fa, 0xff016c0f    ; 01e48: v_mov_b32_dpp v18, v15 row_xmask:12 row_mask:0xf bank_mask:0xf
    dd 0x7e2602fa, 0xff016d02    ; 01e50: v_mov_b32_dpp v19, v2 row_xmask:13 row_mask:0xf bank_mask:0xf
    dd 0x7e2802fa, 0xff016d0e    ; 01e58: v_mov_b32_dpp v20, v14 row_xmask:13 row_mask:0xf bank_mask:0xf
    dd 0x7e2a02fa, 0xff016d0f    ; 01e60: v_mov_b32_dpp v21, v15 row_xmask:13 row_mask:0xf bank_mask:0xf
    dd 0x7e3202fa, 0xff016e02    ; 01e68: v_mov_b32_dpp v25, v2 row_xmask:14 row_mask:0xf bank_mask:0xf
    dd 0x7e3402fa, 0xff016e0e    ; 01e70: v_mov_b32_dpp v26, v14 row_xmask:14 row_mask:0xf bank_mask:0xf
    dd 0x7e3602fa, 0xff016e0f    ; 01e78: v_mov_b32_dpp v27, v15 row_xmask:14 row_mask:0xf bank_mask:0xf
    dd 0x7e3802fa, 0xff016f02    ; 01e80: v_mov_b32_dpp v28, v2 row_xmask:15 row_mask:0xf bank_mask:0xf
    dd 0x7e3a02fa, 0xff016f0e    ; 01e88: v_mov_b32_dpp v29, v14 row_xmask:15 row_mask:0xf bank_mask:0xf
    dd 0x7e3c02fa, 0xff016f0f    ; 01e90: v_mov_b32_dpp v30, v15 row_xmask:15 row_mask:0xf bank_mask:0xf
    dd 0x7c221b16    ; 01e98: v_cmp_lt_f32_e32 vcc_lo, v22, v13
    dd 0xd4110000, 0x02021b17    ; 01e9c: v_cmp_lt_f32_e64 s0, v23, v13
    dd 0xd4110005, 0x02021b18    ; 01ea4: v_cmp_lt_f32_e64 s5, v24, v13
    dd 0xd4110006, 0x02022116    ; 01eac: v_cmp_lt_f32_e64 s6, v22, v16
    dd 0xd4110007, 0x02022117    ; 01eb4: v_cmp_lt_f32_e64 s7, v23, v16
    dd 0xd4110008, 0x02022118    ; 01ebc: v_cmp_lt_f32_e64 s8, v24, v16
    dd 0xd4110009, 0x02022516    ; 01ec4: v_cmp_lt_f32_e64 s9, v22, v18
    dd 0xd411000a, 0x02022517    ; 01ecc: v_cmp_lt_f32_e64 s10, v23, v18
    dd 0xd411000b, 0x02022518    ; 01ed4: v_cmp_lt_f32_e64 s11, v24, v18
    dd 0xd411000c, 0x02022716    ; 01edc: v_cmp_lt_f32_e64 s12, v22, v19
    dd 0xd411000d, 0x02022717    ; 01ee4: v_cmp_lt_f32_e64 s13, v23, v19
    dd 0xd411000e, 0x02022718    ; 01eec: v_cmp_lt_f32_e64 s14, v24, v19
    dd 0xd411000f, 0x02022916    ; 01ef4: v_cmp_lt_f32_e64 s15, v22, v20
    dd 0xd4110010, 0x02022917    ; 01efc: v_cmp_lt_f32_e64 s16, v23, v20
    dd 0xd4110011, 0x02022918    ; 01f04: v_cmp_lt_f32_e64 s17, v24, v20
    dd 0xd4110012, 0x02022b16    ; 01f0c: v_cmp_lt_f32_e64 s18, v22, v21
    dd 0xd4110013, 0x02022b17    ; 01f14: v_cmp_lt_f32_e64 s19, v23, v21
    dd 0xd4110014, 0x02022b18    ; 01f1c: v_cmp_lt_f32_e64 s20, v24, v21
    dd 0xd4110015, 0x02023316    ; 01f24: v_cmp_lt_f32_e64 s21, v22, v25
    dd 0xd4110016, 0x02023317    ; 01f2c: v_cmp_lt_f32_e64 s22, v23, v25
    dd 0xd4110017, 0x02023318    ; 01f34: v_cmp_lt_f32_e64 s23, v24, v25
    dd 0xd4110018, 0x02023516    ; 01f3c: v_cmp_lt_f32_e64 s24, v22, v26
    dd 0xd4110019, 0x02023517    ; 01f44: v_cmp_lt_f32_e64 s25, v23, v26
    dd 0xd411001a, 0x02023518    ; 01f4c: v_cmp_lt_f32_e64 s26, v24, v26
    dd 0xd411001b, 0x02023716    ; 01f54: v_cmp_lt_f32_e64 s27, v22, v27
    dd 0xd411001c, 0x02023717    ; 01f5c: v_cmp_lt_f32_e64 s28, v23, v27
    dd 0xd411001d, 0x02023718    ; 01f64: v_cmp_lt_f32_e64 s29, v24, v27
    dd 0xd411001e, 0x02023916    ; 01f6c: v_cmp_lt_f32_e64 s30, v22, v28
    dd 0xd411001f, 0x02023917    ; 01f74: v_cmp_lt_f32_e64 s31, v23, v28
    dd 0xd4110021, 0x02023918    ; 01f7c: v_cmp_lt_f32_e64 s33, v24, v28
    dd 0xd4110022, 0x02023b16    ; 01f84: v_cmp_lt_f32_e64 s34, v22, v29
    dd 0xd4110023, 0x02023b17    ; 01f8c: v_cmp_lt_f32_e64 s35, v23, v29
    dd 0xd4110024, 0x02023b18    ; 01f94: v_cmp_lt_f32_e64 s36, v24, v29
    dd 0xd4110025, 0x02023d16    ; 01f9c: v_cmp_lt_f32_e64 s37, v22, v30
    dd 0xd4110026, 0x02023d17    ; 01fa4: v_cmp_lt_f32_e64 s38, v23, v30
    dd 0xd4110027, 0x02023d18    ; 01fac: v_cmp_lt_f32_e64 s39, v24, v30
    dd 0xd501000d, 0x01a90280    ; 01fb4: v_cndmask_b32_e64 v13, 0, 1, vcc_lo
    dd 0xd5010010, 0x00010280    ; 01fbc: v_cndmask_b32_e64 v16, 0, 1, s0
    dd 0xd5010012, 0x00150280    ; 01fc4: v_cndmask_b32_e64 v18, 0, 1, s5
    dd 0xd5010013, 0x00250280    ; 01fcc: v_cndmask_b32_e64 v19, 0, 1, s9
    dd 0xd5010014, 0x00290280    ; 01fd4: v_cndmask_b32_e64 v20, 0, 1, s10
    dd 0xd5010015, 0x002d0280    ; 01fdc: v_cndmask_b32_e64 v21, 0, 1, s11
    dd 0xd5010016, 0x003d0280    ; 01fe4: v_cndmask_b32_e64 v22, 0, 1, s15
    dd 0xd5010017, 0x00410280    ; 01fec: v_cndmask_b32_e64 v23, 0, 1, s16
    dd 0xd5010018, 0x00450280    ; 01ff4: v_cndmask_b32_e64 v24, 0, 1, s17
    dd 0xd5010019, 0x00550280    ; 01ffc: v_cndmask_b32_e64 v25, 0, 1, s21
    dd 0xd501001a, 0x00590280    ; 02004: v_cndmask_b32_e64 v26, 0, 1, s22
    dd 0xd501001b, 0x005d0280    ; 0200c: v_cndmask_b32_e64 v27, 0, 1, s23
    dd 0xd501001c, 0x006d0280    ; 02014: v_cndmask_b32_e64 v28, 0, 1, s27
    dd 0xd501001d, 0x00710280    ; 0201c: v_cndmask_b32_e64 v29, 0, 1, s28
    dd 0xd501001e, 0x00750280    ; 02024: v_cndmask_b32_e64 v30, 0, 1, s29
    dd 0xd501001f, 0x00890280    ; 0202c: v_cndmask_b32_e64 v31, 0, 1, s34
    dd 0xd5010020, 0x008d0280    ; 02034: v_cndmask_b32_e64 v32, 0, 1, s35
    dd 0xd5010021, 0x00910280    ; 0203c: v_cndmask_b32_e64 v33, 0, 1, s36
    dd 0xd5207c06, 0x001a1b06    ; 02044: v_add_co_ci_u32_e64 v6, null, v6, v13, s6
    dd 0xd5207c07, 0x001e2107    ; 0204c: v_add_co_ci_u32_e64 v7, null, v7, v16, s7
    dd 0xd5207c09, 0x00222509    ; 02054: v_add_co_ci_u32_e64 v9, null, v9, v18, s8
    dd 0xbf870193    ; 0205c: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd5207c06, 0x00322706    ; 02060: v_add_co_ci_u32_e64 v6, null, v6, v19, s12
    dd 0xd5207c07, 0x00362907    ; 02068: v_add_co_ci_u32_e64 v7, null, v7, v20, s13
    dd 0xbf870193    ; 02070: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd5207c09, 0x003a2b09    ; 02074: v_add_co_ci_u32_e64 v9, null, v9, v21, s14
    dd 0xd5207c06, 0x004a2d06    ; 0207c: v_add_co_ci_u32_e64 v6, null, v6, v22, s18
    dd 0xbf870193    ; 02084: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd5207c07, 0x004e2f07    ; 02088: v_add_co_ci_u32_e64 v7, null, v7, v23, s19
    dd 0xd5207c09, 0x00523109    ; 02090: v_add_co_ci_u32_e64 v9, null, v9, v24, s20
    dd 0xbf870193    ; 02098: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd5207c06, 0x00623306    ; 0209c: v_add_co_ci_u32_e64 v6, null, v6, v25, s24
    dd 0xd5207c07, 0x00663507    ; 020a4: v_add_co_ci_u32_e64 v7, null, v7, v26, s25
    dd 0xbf870193    ; 020ac: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd5207c09, 0x006a3709    ; 020b0: v_add_co_ci_u32_e64 v9, null, v9, v27, s26
    dd 0xd5207c06, 0x007a3906    ; 020b8: v_add_co_ci_u32_e64 v6, null, v6, v28, s30
    dd 0xbf870193    ; 020c0: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd5207c07, 0x007e3b07    ; 020c4: v_add_co_ci_u32_e64 v7, null, v7, v29, s31
    dd 0xd5207c09, 0x00863d09    ; 020cc: v_add_co_ci_u32_e64 v9, null, v9, v30, s33
    dd 0xbf870193    ; 020d4: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd5207c06, 0x00963f06    ; 020d8: v_add_co_ci_u32_e64 v6, null, v6, v31, s37
    dd 0xd5207c07, 0x009a4107    ; 020e0: v_add_co_ci_u32_e64 v7, null, v7, v32, s38
    dd 0xbf870223    ; 020e8: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0xd5207c09, 0x009e4309    ; 020ec: v_add_co_ci_u32_e64 v9, null, v9, v33, s39
    dd 0x4a1a00ff, 0x00000060    ; 020f4: v_add_nc_u32_e32 v13, 0x60, v0
    dd 0x7c980c86    ; 020fc: v_cmp_gt_u32_e32 vcc_lo, 6, v6
    dd 0xd60b0006, 0x04190d01    ; 02100: v_mad_u32_u24 v6, v1, 6, v6
    dd 0xd44c0000, 0x02020e86    ; 02108: v_cmp_gt_u32_e64 s0, 6, v7
    dd 0xd60b0007, 0x041d0d01    ; 02110: v_mad_u32_u24 v7, v1, 6, v7
    dd 0x4a2000ff, 0x00000160    ; 02118: v_add_nc_u32_e32 v16, 0x160, v0
    dd 0xd44c0006, 0x02021286    ; 02120: v_cmp_gt_u32_e64 s6, 6, v9
    dd 0xd60b0009, 0x04250d01    ; 02128: v_mad_u32_u24 v9, v1, 6, v9
    dd 0x4a2400ff, 0x00000260    ; 02130: v_add_nc_u32_e32 v18, 0x260, v0
    dd 0xd44c0005, 0x020200ff, 0x00000060    ; 02138: v_cmp_gt_u32_e64 s5, 0x60, v0
    dd 0xcf24910d, 0x6a060110, 0x1000070d    ; 02144: v_dual_cndmask_b32 v13, v13, v6, vcc_lo :: v_dual_cndmask_b32 v16, v16, v7, s0
    dd 0x7e0c030e    ; 02150: v_mov_b32_e32 v6, v14
    dd 0xbf870194    ; 02154: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd501000e, 0x001a1312    ; 02158: v_cndmask_b32_e64 v14, v18, v9, s6
    dd 0xcf21110a, 0x00000084, 0x0d000d07    ; 02160: v_dual_mov_b32 v7, v10 :: v_dual_lshlrev_b32 v13, 4, v13
    dd 0xbf870004    ; 0216c: s_delay_alu instid0(VALU_DEP_4)
    dd 0xca220105, 0x09102084    ; 02170: v_dual_mov_b32 v9, v5 :: v_dual_lshlrev_b32 v16, 4, v16
    dd 0x9606ff3c, 0x00000180    ; 02178: s_mul_i32 s6, s60, 0x180
    dd 0x7e14030f    ; 02180: v_mov_b32_e32 v10, v15
    dd 0xbf880f9f    ; 02184: s_wait_alu depctr_va_vdst(0)
    dd 0xdb7c7400, 0x0000020d    ; 02188: ds_store_b128 v13, v[2:5] offset:29696
    dd 0xbf88ff83    ; 02190: s_wait_alu depctr_vm_vsrc(0)
    dd 0x30041c84    ; 02194: v_lshlrev_b32_e32 v2, 4, v14
    dd 0xdb7c7400, 0x00000610    ; 02198: ds_store_b128 v16, v[6:9] offset:29696
    dd 0x9608ff42, 0x00000c00    ; 021a0: s_mul_i32 s8, s66, 0xc00
    dd 0x7e1a0305    ; 021a8: v_mov_b32_e32 v13, v5
    dd 0xbf880f9f    ; 021ac: s_wait_alu depctr_va_vdst(0)
    dd 0xdb7c7400, 0x00000a02    ; 021b0: ds_store_b128 v2, v[10:13] offset:29696
    dd 0xbfc60000    ; 021b8: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 021bc: s_barrier_signal -1
    dd 0xbf94ffff    ; 021c0: s_barrier_wait 0xffff
    dd 0xbe802005    ; 021c4: s_and_saveexec_b32 s0, s5
    dd 0xbfa5001c    ; 021c8: s_cbranch_execz 28
    dd 0xbe870080    ; 021cc: s_mov_b32 s7, 0
    dd 0xb8490060    ; 021d0: s_mulk_i32 s73, 0x60
    dd 0xbe890007    ; 021d4: s_mov_b32 s9, s7
    dd 0x848a8206    ; 021d8: s_lshl_b64 s[10:11], s[6:7], 2
    dd 0xbf88ff83    ; 021dc: s_wait_alu depctr_vm_vsrc(0)
    dd 0x30040084    ; 021e0: v_lshlrev_b32_e32 v2, 4, v0
    dd 0xa98a0a32    ; 021e4: s_add_nc_u64 s[10:11], s[50:51], s[10:11]
    dd 0xd6470006, 0x020a0049    ; 021e8: v_add_lshl_u32 v6, s73, v0, 2
    dd 0x848c8208    ; 021f0: s_lshl_b64 s[12:13], s[8:9], 2
    dd 0xbf881f9f    ; 021f4: s_wait_alu depctr_va_vdst(1)
    dd 0xdbfc7400, 0x02000002    ; 021f8: ds_load_b128 v[2:5], v2 offset:29696
    dd 0xa98a0c0a    ; 02200: s_add_nc_u64 s[10:11], s[10:11], s[12:13]
    dd 0x340e0c9f    ; 02204: v_ashrrev_i32_e32 v7, 31, v6
    dd 0xbf870091    ; 02208: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6520006, 0x00290506    ; 0220c: v_lshl_add_u64 v[6:7], v[6:7], 2, s[10:11]
    dd 0x500c0cff, 0x00003000    ; 02214: v_add_nc_u64_e32 v[6:7], 0x3000, v[6:7]
    dd 0xbfc60000    ; 0221c: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 02220: s_wait_alu depctr_va_vdst(0)
    dd 0xbf880f9f    ; 02224: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x01080000, 0x00000006    ; 02228: global_store_b128 v[6:7], v[2:5], off scope:SCOPE_DEV
    dd 0xbfc50000    ; 02234: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 02238: s_wait_alu depctr_vm_vsrc(0)
    dd 0x8c7e007e    ; 0223c: s_or_b32 exec_lo, exec_lo, s0
    dd 0xbfc10000    ; 02240: s_wait_storecnt 0x0
    dd 0xbe804ec1    ; 02244: s_barrier_signal -1
    dd 0xd44a0000, 0x02020080    ; 02248: v_cmp_eq_u32_e64 s0, 0, v0
    dd 0xbf94ffff    ; 02250: s_barrier_wait 0xffff
    dd 0xbe872000    ; 02254: s_and_saveexec_b32 s7, s0
    dd 0xbfa50013    ; 02258: s_cbranch_execz 19
    dd 0xbf88ff83    ; 0225c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xca1000ff, 0x02020042, 0x0004b400    ; 02260: v_dual_mov_b32 v2, 0x4b400 :: v_dual_mov_b32 v3, s66
    dd 0x8109c143    ; 0226c: s_add_co_i32 s9, s67, -1
    dd 0xbf870009    ; 02270: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x7e080209    ; 02274: v_mov_b32_e32 v4, s9
    dd 0xbf880f9f    ; 02278: s_wait_alu depctr_va_vdst(0)
    dd 0xee0fc034, 0x02190003, 0x00000403    ; 0227c: global_atomic_inc_u32 v3, v3, v4, s[52:53] offset:4 scale_offset th:TH_ATOMIC_RETURN scope:SCOPE_DEV
    dd 0xbfc00000    ; 02288: s_wait_loadcnt 0x0
    dd 0x7c940609    ; 0228c: v_cmp_eq_u32_e32 vcc_lo, s9, v3
    dd 0xbf88ff83    ; 02290: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd5010003, 0x01a90280    ; 02294: v_cndmask_b32_e64 v3, 0, 1, vcc_lo
    dd 0xbf880f9f    ; 0229c: s_wait_alu depctr_va_vdst(0)
    dd 0xd8340000, 0x00000302    ; 022a0: ds_store_b32 v2, v3
    dd 0x8c7e077e    ; 022a8: s_or_b32 exec_lo, exec_lo, s7
    dd 0xbfc60000    ; 022ac: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 022b0: s_barrier_signal -1
    dd 0xbf88ff83    ; 022b4: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e0402ff, 0x0004b400    ; 022b8: v_mov_b32_e32 v2, 0x4b400
    dd 0xbf94ffff    ; 022c0: s_barrier_wait 0xffff
    dd 0xbf880f9f    ; 022c4: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d80000, 0x02000002    ; 022c8: ds_load_b32 v2, v2
    dd 0xbfc60000    ; 022d0: s_wait_dscnt 0x0
    dd 0x7c940480    ; 022d4: v_cmp_eq_u32_e32 vcc_lo, 0, v2
    dd 0xbfa428fa    ; 022d8: s_cbranch_vccnz 10490
    dd 0xee0ac07c, 0x00040000, 0x00000000    ; 022dc: global_inv scope:SCOPE_SE
    dd 0xbfc00000    ; 022e8: s_wait_loadcnt 0x0
    dd 0x7c880248    ; 022ec: v_cmp_gt_i32_e32 vcc_lo, s72, v1
    dd 0xbf88ff83    ; 022f0: s_wait_alu depctr_vm_vsrc(0)
    dd 0x16040298    ; 022f4: v_mul_u32_u24_e32 v2, 24, v1
    dd 0x7e060280    ; 022f8: v_mov_b32_e32 v3, 0
    dd 0x160864ff, 0x00000081    ; 022fc: v_mul_u32_u24_e32 v4, 0x81, v50
    dd 0x4a102281    ; 02304: v_add_nc_u32_e32 v8, 1, v17
    dd 0xbe870080    ; 02308: s_mov_b32 s7, 0
    dd 0x02040480    ; 0230c: v_cndmask_b32_e32 v2, 0, v2, vcc_lo
    dd 0x848a8206    ; 02310: s_lshl_b64 s[10:11], s[6:7], 2
    dd 0x32080888    ; 02314: v_lshrrev_b32_e32 v4, 8, v4
    dd 0x160a10ab    ; 02318: v_mul_u32_u24_e32 v5, 43, v8
    dd 0xd60b0006, 0x02ad5708    ; 0231c: v_mad_u32_u24 v6, v8, 43, 43
    dd 0x30040482    ; 02324: v_lshlrev_b32_e32 v2, 2, v2
    dd 0xa9c60a32    ; 02328: s_add_nc_u64 s[70:71], s[50:51], s[10:11]
    dd 0x160e08ff, 0x0000005a    ; 0232c: v_mul_u32_u24_e32 v7, 0x5a, v4
    dd 0xbf8700b3    ; 02334: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(VALU_DEP_1)
    dd 0xcf555088, 0x00050088, 0x05000604    ; 02338: v_dual_lshrrev_b32 v4, 8, v5 :: v_dual_lshrrev_b32 v5, 8, v6
    dd 0xbe890007    ; 02344: s_mov_b32 s9, s7
    dd 0x161208ff, 0x0000005a    ; 02348: v_mul_u32_u24_e32 v9, 0x5a, v4
    dd 0xbf8704a2    ; 02350: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xd60b000c, 0x0421ff05, 0x0000005a    ; 02354: v_mad_u32_u24 v12, v5, 0x5a, v8
    dd 0x84868208    ; 02360: s_lshl_b64 s[6:7], s[8:9], 2
    dd 0xa9860646    ; 02364: s_add_nc_u64 s[6:7], s[70:71], s[6:7]
    dd 0xbf8700a9    ; 02368: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x50080406    ; 0236c: v_add_nc_u64_e32 v[4:5], s[6:7], v[2:3]
    dd 0xd6470002, 0x02122307    ; 02370: v_add_lshl_u32 v2, v7, v17, 4
    dd 0x500c0504    ; 02378: v_add_nc_u64_e32 v[6:7], v[4:5], v[2:3]
    dd 0xd6470002, 0x020a1109    ; 0237c: v_add_lshl_u32 v2, v9, v8, 2
    dd 0xbf870001    ; 02384: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd652000a, 0x04110502    ; 02388: v_lshl_add_u64 v[10:11], v[2:3], 2, v[4:5]
    dd 0xbf881f9f    ; 02390: s_wait_alu depctr_va_vdst(1)
    dd 0xee05c07c, 0x00000006, 0x00300006    ; 02394: global_load_b128 v[6:9], v[6:7], off offset:12288
    dd 0xd6460002, 0x0211050c    ; 023a0: v_lshl_add_u32 v2, v12, 2, 4
    dd 0xbf880f9f    ; 023a8: s_wait_alu depctr_va_vdst(0)
    dd 0xee05c07c, 0x0000000a, 0x0030000a    ; 023ac: global_load_b128 v[10:13], v[10:11], off offset:12288
    dd 0xd6520002, 0x04110502    ; 023b8: v_lshl_add_u64 v[2:3], v[2:3], 2, v[4:5]
    dd 0xbf880f9f    ; 023c0: s_wait_alu depctr_va_vdst(0)
    dd 0xee05c07c, 0x00000002, 0x00300002    ; 023c4: global_load_b128 v[2:5], v[2:3], off offset:12288
    dd 0xbfc00002    ; 023d0: s_wait_loadcnt 0x2
    dd 0x7e2402fa, 0xff016106    ; 023d4: v_mov_b32_dpp v18, v6 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0x7e2202fa, 0xff016206    ; 023dc: v_mov_b32_dpp v17, v6 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0x7e2002fa, 0xff016306    ; 023e4: v_mov_b32_dpp v16, v6 row_xmask:3 row_mask:0xf bank_mask:0xf
    dd 0x7e1e02fa, 0xff016406    ; 023ec: v_mov_b32_dpp v15, v6 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0x7e1c02fa, 0xff016506    ; 023f4: v_mov_b32_dpp v14, v6 row_xmask:5 row_mask:0xf bank_mask:0xf
    dd 0xbfc00001    ; 023fc: s_wait_loadcnt 0x1
    dd 0x7e1a02fa, 0xff016606    ; 02400: v_mov_b32_dpp v13, v6 row_xmask:6 row_mask:0xf bank_mask:0xf
    dd 0x7e1202fa, 0xff016706    ; 02408: v_mov_b32_dpp v9, v6 row_xmask:7 row_mask:0xf bank_mask:0xf
    dd 0x7e5002fa, 0xff016806    ; 02410: v_mov_b32_dpp v40, v6 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0x7e4e02fa, 0xff016906    ; 02418: v_mov_b32_dpp v39, v6 row_xmask:9 row_mask:0xf bank_mask:0xf
    dd 0x7e4c02fa, 0xff016a06    ; 02420: v_mov_b32_dpp v38, v6 row_xmask:10 row_mask:0xf bank_mask:0xf
    dd 0x7e4a02fa, 0xff016b06    ; 02428: v_mov_b32_dpp v37, v6 row_xmask:11 row_mask:0xf bank_mask:0xf
    dd 0x7e4802fa, 0xff016c06    ; 02430: v_mov_b32_dpp v36, v6 row_xmask:12 row_mask:0xf bank_mask:0xf
    dd 0x7e4602fa, 0xff016d06    ; 02438: v_mov_b32_dpp v35, v6 row_xmask:13 row_mask:0xf bank_mask:0xf
    dd 0x7e4402fa, 0xff016e06    ; 02440: v_mov_b32_dpp v34, v6 row_xmask:14 row_mask:0xf bank_mask:0xf
    dd 0x7e4202fa, 0xff016f06    ; 02448: v_mov_b32_dpp v33, v6 row_xmask:15 row_mask:0xf bank_mask:0xf
    dd 0x7e3e02fa, 0xff01610a    ; 02450: v_mov_b32_dpp v31, v10 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbfc00000    ; 02458: s_wait_loadcnt 0x0
    dd 0x7e4002fa, 0xff016102    ; 0245c: v_mov_b32_dpp v32, v2 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0x7e3a02fa, 0xff01620a    ; 02464: v_mov_b32_dpp v29, v10 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0x7e3c02fa, 0xff016202    ; 0246c: v_mov_b32_dpp v30, v2 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0x7e3602fa, 0xff01630a    ; 02474: v_mov_b32_dpp v27, v10 row_xmask:3 row_mask:0xf bank_mask:0xf
    dd 0x7e3802fa, 0xff016302    ; 0247c: v_mov_b32_dpp v28, v2 row_xmask:3 row_mask:0xf bank_mask:0xf
    dd 0x7e3202fa, 0xff01640a    ; 02484: v_mov_b32_dpp v25, v10 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0x7e3402fa, 0xff016402    ; 0248c: v_mov_b32_dpp v26, v2 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0x7e2e02fa, 0xff01650a    ; 02494: v_mov_b32_dpp v23, v10 row_xmask:5 row_mask:0xf bank_mask:0xf
    dd 0x7e3002fa, 0xff016502    ; 0249c: v_mov_b32_dpp v24, v2 row_xmask:5 row_mask:0xf bank_mask:0xf
    dd 0x7e2a02fa, 0xff01660a    ; 024a4: v_mov_b32_dpp v21, v10 row_xmask:6 row_mask:0xf bank_mask:0xf
    dd 0x7e2c02fa, 0xff016602    ; 024ac: v_mov_b32_dpp v22, v2 row_xmask:6 row_mask:0xf bank_mask:0xf
    dd 0x7e2602fa, 0xff01670a    ; 024b4: v_mov_b32_dpp v19, v10 row_xmask:7 row_mask:0xf bank_mask:0xf
    dd 0x7e2802fa, 0xff016702    ; 024bc: v_mov_b32_dpp v20, v2 row_xmask:7 row_mask:0xf bank_mask:0xf
    dd 0x7e6c02fa, 0xff01680a    ; 024c4: v_mov_b32_dpp v54, v10 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0x7e6e02fa, 0xff016802    ; 024cc: v_mov_b32_dpp v55, v2 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0x7e6802fa, 0xff01690a    ; 024d4: v_mov_b32_dpp v52, v10 row_xmask:9 row_mask:0xf bank_mask:0xf
    dd 0x7e6a02fa, 0xff016902    ; 024dc: v_mov_b32_dpp v53, v2 row_xmask:9 row_mask:0xf bank_mask:0xf
    dd 0x7e6402fa, 0xff016a0a    ; 024e4: v_mov_b32_dpp v50, v10 row_xmask:10 row_mask:0xf bank_mask:0xf
    dd 0x7e6602fa, 0xff016a02    ; 024ec: v_mov_b32_dpp v51, v2 row_xmask:10 row_mask:0xf bank_mask:0xf
    dd 0x7e6002fa, 0xff016b0a    ; 024f4: v_mov_b32_dpp v48, v10 row_xmask:11 row_mask:0xf bank_mask:0xf
    dd 0x7e6202fa, 0xff016b02    ; 024fc: v_mov_b32_dpp v49, v2 row_xmask:11 row_mask:0xf bank_mask:0xf
    dd 0x7e5c02fa, 0xff016c0a    ; 02504: v_mov_b32_dpp v46, v10 row_xmask:12 row_mask:0xf bank_mask:0xf
    dd 0x7e5e02fa, 0xff016c02    ; 0250c: v_mov_b32_dpp v47, v2 row_xmask:12 row_mask:0xf bank_mask:0xf
    dd 0x7e5802fa, 0xff016d0a    ; 02514: v_mov_b32_dpp v44, v10 row_xmask:13 row_mask:0xf bank_mask:0xf
    dd 0x7e5a02fa, 0xff016d02    ; 0251c: v_mov_b32_dpp v45, v2 row_xmask:13 row_mask:0xf bank_mask:0xf
    dd 0x7e5402fa, 0xff016e0a    ; 02524: v_mov_b32_dpp v42, v10 row_xmask:14 row_mask:0xf bank_mask:0xf
    dd 0x7e5602fa, 0xff016e02    ; 0252c: v_mov_b32_dpp v43, v2 row_xmask:14 row_mask:0xf bank_mask:0xf
    dd 0x7e7002fa, 0xff016f0a    ; 02534: v_mov_b32_dpp v56, v10 row_xmask:15 row_mask:0xf bank_mask:0xf
    dd 0x7e5202fa, 0xff016f02    ; 0253c: v_mov_b32_dpp v41, v2 row_xmask:15 row_mask:0xf bank_mask:0xf
    dd 0xbeb3206a    ; 02544: s_and_saveexec_b32 s51, vcc_lo
    dd 0xbfa502b5    ; 02548: s_cbranch_execz 693
    dd 0x167202ff, 0x000000c4    ; 0254c: v_mul_u32_u24_e32 v57, 0xc4, v1
    dd 0x7c280d02    ; 02554: v_cmp_gt_f32_e32 vcc_lo, v2, v6
    dd 0xd4140006, 0x02020d0a    ; 02558: v_cmp_gt_f32_e64 s6, v10, v6
    dd 0xd4410007, 0x02020cc1    ; 02560: v_cmp_lt_i32_e64 s7, -1, v6
    dd 0xd41d0008, 0x02020c80    ; 02568: v_cmp_neq_f32_e64 s8, 0, v6
    dd 0xd5180005, 0x02010301    ; 02570: v_lshlrev_b32_e64 v5, v1, 1
    dd 0xd501003a, 0x01a90280    ; 02578: v_cndmask_b32_e64 v58, 0, 1, vcc_lo
    dd 0xd501003b, 0x00190280    ; 02580: v_cndmask_b32_e64 v59, 0, 1, s6
    dd 0xd501003c, 0x001d8281    ; 02588: v_cndmask_b32_e64 v60, 1, -1, s7
    dd 0xd60a0001, 0x04e5ff01, 0xffffff5c    ; 02590: v_mad_i32_i24 v1, v1, 0xffffff5c, v57
    dd 0xbf870092    ; 0259c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a720d3c    ; 025a0: v_add_nc_u32_e32 v57, v60, v6
    dd 0xd5010039, 0x002272ff, 0x80000001    ; 025a4: v_cndmask_b32_e64 v57, 0x80000001, v57, s8
    dd 0xbf870121    ; 025b0: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xcf249139, 0x01060139, 0x3d02063c    ; 025b4: v_dual_cndmask_b32 v60, v57, v6, s1 :: v_dual_cndmask_b32 v61, v57, v6, s2
    dd 0xcf249139, 0x03060139, 0x3904063e    ; 025c0: v_dual_cndmask_b32 v62, v57, v6, s3 :: v_dual_cndmask_b32 v57, v57, v6, s4
    dd 0x7c22253c    ; 025cc: v_cmp_lt_f32_e32 vcc_lo, v60, v18
    dd 0xd4110006, 0x02023f3c    ; 025d0: v_cmp_lt_f32_e64 s6, v60, v31
    dd 0xd4110007, 0x0202413c    ; 025d8: v_cmp_lt_f32_e64 s7, v60, v32
    dd 0xd4110008, 0x0202233d    ; 025e0: v_cmp_lt_f32_e64 s8, v61, v17
    dd 0xd4110009, 0x02023b3d    ; 025e8: v_cmp_lt_f32_e64 s9, v61, v29
    dd 0xd411000a, 0x02023d3d    ; 025f0: v_cmp_lt_f32_e64 s10, v61, v30
    dd 0xd411000b, 0x0202213d    ; 025f8: v_cmp_lt_f32_e64 s11, v61, v16
    dd 0xd411000c, 0x0202373d    ; 02600: v_cmp_lt_f32_e64 s12, v61, v27
    dd 0xd411000d, 0x0202393d    ; 02608: v_cmp_lt_f32_e64 s13, v61, v28
    dd 0xd411000e, 0x02021f3e    ; 02610: v_cmp_lt_f32_e64 s14, v62, v15
    dd 0xd411000f, 0x0202333e    ; 02618: v_cmp_lt_f32_e64 s15, v62, v25
    dd 0xd4110010, 0x0202353e    ; 02620: v_cmp_lt_f32_e64 s16, v62, v26
    dd 0xd4110011, 0x02021d3e    ; 02628: v_cmp_lt_f32_e64 s17, v62, v14
    dd 0xd4110012, 0x02022f3e    ; 02630: v_cmp_lt_f32_e64 s18, v62, v23
    dd 0xd4110013, 0x0202313e    ; 02638: v_cmp_lt_f32_e64 s19, v62, v24
    dd 0xd4110014, 0x02021b3e    ; 02640: v_cmp_lt_f32_e64 s20, v62, v13
    dd 0xd4110015, 0x02022b3e    ; 02648: v_cmp_lt_f32_e64 s21, v62, v21
    dd 0xd4110016, 0x02022d3e    ; 02650: v_cmp_lt_f32_e64 s22, v62, v22
    dd 0xd4110017, 0x0202133e    ; 02658: v_cmp_lt_f32_e64 s23, v62, v9
    dd 0xd4110018, 0x0202273e    ; 02660: v_cmp_lt_f32_e64 s24, v62, v19
    dd 0xd4110019, 0x0202293e    ; 02668: v_cmp_lt_f32_e64 s25, v62, v20
    dd 0xd411001a, 0x02025139    ; 02670: v_cmp_lt_f32_e64 s26, v57, v40
    dd 0xd411001b, 0x02026d39    ; 02678: v_cmp_lt_f32_e64 s27, v57, v54
    dd 0xd411001c, 0x02026f39    ; 02680: v_cmp_lt_f32_e64 s28, v57, v55
    dd 0xd411001d, 0x02024f39    ; 02688: v_cmp_lt_f32_e64 s29, v57, v39
    dd 0xd411001e, 0x02026939    ; 02690: v_cmp_lt_f32_e64 s30, v57, v52
    dd 0xd411001f, 0x02026b39    ; 02698: v_cmp_lt_f32_e64 s31, v57, v53
    dd 0xd4110021, 0x02024d39    ; 026a0: v_cmp_lt_f32_e64 s33, v57, v38
    dd 0xd4110022, 0x02026539    ; 026a8: v_cmp_lt_f32_e64 s34, v57, v50
    dd 0xd4110023, 0x02026739    ; 026b0: v_cmp_lt_f32_e64 s35, v57, v51
    dd 0xd4110024, 0x02024b39    ; 026b8: v_cmp_lt_f32_e64 s36, v57, v37
    dd 0xd4110025, 0x02026139    ; 026c0: v_cmp_lt_f32_e64 s37, v57, v48
    dd 0xd4110026, 0x02026339    ; 026c8: v_cmp_lt_f32_e64 s38, v57, v49
    dd 0xd4110027, 0x02024939    ; 026d0: v_cmp_lt_f32_e64 s39, v57, v36
    dd 0xd4110028, 0x02025d39    ; 026d8: v_cmp_lt_f32_e64 s40, v57, v46
    dd 0xd4110029, 0x02025f39    ; 026e0: v_cmp_lt_f32_e64 s41, v57, v47
    dd 0xd411002a, 0x02024739    ; 026e8: v_cmp_lt_f32_e64 s42, v57, v35
    dd 0xd411002b, 0x02025939    ; 026f0: v_cmp_lt_f32_e64 s43, v57, v44
    dd 0xd411002c, 0x02025b39    ; 026f8: v_cmp_lt_f32_e64 s44, v57, v45
    dd 0xd411002d, 0x02024539    ; 02700: v_cmp_lt_f32_e64 s45, v57, v34
    dd 0xd411002e, 0x02025539    ; 02708: v_cmp_lt_f32_e64 s46, v57, v42
    dd 0xd411002f, 0x02025739    ; 02710: v_cmp_lt_f32_e64 s47, v57, v43
    dd 0xd4110030, 0x02024339    ; 02718: v_cmp_lt_f32_e64 s48, v57, v33
    dd 0xd4110031, 0x02027139    ; 02720: v_cmp_lt_f32_e64 s49, v57, v56
    dd 0xd4110032, 0x02025339    ; 02728: v_cmp_lt_f32_e64 s50, v57, v41
    dd 0xd5207c39, 0x01aa773a    ; 02730: v_add_co_ci_u32_e64 v57, null, v58, v59, vcc_lo
    dd 0xd501003a, 0x00190280    ; 02738: v_cndmask_b32_e64 v58, 0, 1, s6
    dd 0xd501003b, 0x00210280    ; 02740: v_cndmask_b32_e64 v59, 0, 1, s8
    dd 0xd501003c, 0x00290280    ; 02748: v_cndmask_b32_e64 v60, 0, 1, s10
    dd 0xd501003d, 0x00310280    ; 02750: v_cndmask_b32_e64 v61, 0, 1, s12
    dd 0xd501003e, 0x00390280    ; 02758: v_cndmask_b32_e64 v62, 0, 1, s14
    dd 0xd501003f, 0x00410280    ; 02760: v_cndmask_b32_e64 v63, 0, 1, s16
    dd 0xd5010040, 0x00490280    ; 02768: v_cndmask_b32_e64 v64, 0, 1, s18
    dd 0xd5010041, 0x00510280    ; 02770: v_cndmask_b32_e64 v65, 0, 1, s20
    dd 0xd5010042, 0x00590280    ; 02778: v_cndmask_b32_e64 v66, 0, 1, s22
    dd 0xd5010043, 0x00610280    ; 02780: v_cndmask_b32_e64 v67, 0, 1, s24
    dd 0xd5010044, 0x00690280    ; 02788: v_cndmask_b32_e64 v68, 0, 1, s26
    dd 0xd5010045, 0x00710280    ; 02790: v_cndmask_b32_e64 v69, 0, 1, s28
    dd 0xd5010046, 0x00790280    ; 02798: v_cndmask_b32_e64 v70, 0, 1, s30
    dd 0xd5010047, 0x00850280    ; 027a0: v_cndmask_b32_e64 v71, 0, 1, s33
    dd 0xd5010048, 0x008d0280    ; 027a8: v_cndmask_b32_e64 v72, 0, 1, s35
    dd 0xd5010049, 0x00950280    ; 027b0: v_cndmask_b32_e64 v73, 0, 1, s37
    dd 0xd501004a, 0x009d0280    ; 027b8: v_cndmask_b32_e64 v74, 0, 1, s39
    dd 0xd501004b, 0x00a50280    ; 027c0: v_cndmask_b32_e64 v75, 0, 1, s41
    dd 0xd501004c, 0x00ad0280    ; 027c8: v_cndmask_b32_e64 v76, 0, 1, s43
    dd 0xd501004d, 0x00b50280    ; 027d0: v_cndmask_b32_e64 v77, 0, 1, s45
    dd 0xd501004e, 0x00bd0280    ; 027d8: v_cndmask_b32_e64 v78, 0, 1, s47
    dd 0xd501004f, 0x00c50280    ; 027e0: v_cndmask_b32_e64 v79, 0, 1, s49
    dd 0xd5207c39, 0x001e7539    ; 027e8: v_add_co_ci_u32_e64 v57, null, v57, v58, s7
    dd 0xbf870091    ; 027f0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c39, 0x00267739    ; 027f4: v_add_co_ci_u32_e64 v57, null, v57, v59, s9
    dd 0xd5207c39, 0x002e7939    ; 027fc: v_add_co_ci_u32_e64 v57, null, v57, v60, s11
    dd 0xbf870091    ; 02804: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c39, 0x00367b39    ; 02808: v_add_co_ci_u32_e64 v57, null, v57, v61, s13
    dd 0xd5207c39, 0x003e7d39    ; 02810: v_add_co_ci_u32_e64 v57, null, v57, v62, s15
    dd 0xbf870091    ; 02818: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c39, 0x00467f39    ; 0281c: v_add_co_ci_u32_e64 v57, null, v57, v63, s17
    dd 0xd5207c39, 0x004e8139    ; 02824: v_add_co_ci_u32_e64 v57, null, v57, v64, s19
    dd 0xbf870091    ; 0282c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c39, 0x00568339    ; 02830: v_add_co_ci_u32_e64 v57, null, v57, v65, s21
    dd 0xd5207c39, 0x005e8539    ; 02838: v_add_co_ci_u32_e64 v57, null, v57, v66, s23
    dd 0xbf870091    ; 02840: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c39, 0x00668739    ; 02844: v_add_co_ci_u32_e64 v57, null, v57, v67, s25
    dd 0xd5207c39, 0x006e8939    ; 0284c: v_add_co_ci_u32_e64 v57, null, v57, v68, s27
    dd 0xbf870091    ; 02854: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c39, 0x00768b39    ; 02858: v_add_co_ci_u32_e64 v57, null, v57, v69, s29
    dd 0xd5207c39, 0x007e8d39    ; 02860: v_add_co_ci_u32_e64 v57, null, v57, v70, s31
    dd 0xbf870091    ; 02868: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c39, 0x008a8f39    ; 0286c: v_add_co_ci_u32_e64 v57, null, v57, v71, s34
    dd 0xd5207c39, 0x00929139    ; 02874: v_add_co_ci_u32_e64 v57, null, v57, v72, s36
    dd 0xbf870091    ; 0287c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c39, 0x009a9339    ; 02880: v_add_co_ci_u32_e64 v57, null, v57, v73, s38
    dd 0xd5207c39, 0x00a29539    ; 02888: v_add_co_ci_u32_e64 v57, null, v57, v74, s40
    dd 0xbf870091    ; 02890: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c39, 0x00aa9739    ; 02894: v_add_co_ci_u32_e64 v57, null, v57, v75, s42
    dd 0xd5207c39, 0x00b29939    ; 0289c: v_add_co_ci_u32_e64 v57, null, v57, v76, s44
    dd 0xbf870091    ; 028a4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c39, 0x00ba9b39    ; 028a8: v_add_co_ci_u32_e64 v57, null, v57, v77, s46
    dd 0xd5207c39, 0x00c29d39    ; 028b0: v_add_co_ci_u32_e64 v57, null, v57, v78, s48
    dd 0xbf870001    ; 028b8: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd5207c39, 0x00ca9f39    ; 028bc: v_add_co_ci_u32_e64 v57, null, v57, v79, s50
    dd 0xbe86007e    ; 028c4: s_mov_b32 s6, exec_lo
    dd 0x7d987286    ; 028c8: v_cmpx_gt_u32_e32 6, v57
    dd 0xbfa50008    ; 028cc: s_cbranch_execz 8
    dd 0x30741082    ; 028d0: v_lshlrev_b32_e32 v58, 2, v8
    dd 0xd6460039, 0x04050539    ; 028d4: v_lshl_add_u32 v57, v57, 2, v1
    dd 0xbf880f9f    ; 028dc: s_wait_alu depctr_va_vdst(0)
    dd 0xd83cacaa, 0x00080739    ; 028e0: ds_store_2addr_stride64_b32 v57, v7, v8 offset0:170 offset1:172
    dd 0xd8286200, 0x0000053a    ; 028e8: ds_or_b32 v58, v5 offset:25088
    dd 0x8c7e067e    ; 028f0: s_or_b32 exec_lo, exec_lo, s6
    dd 0x7c2c1506    ; 028f4: v_cmp_ge_f32_e32 vcc_lo, v6, v10
    dd 0xd4140006, 0x02021502    ; 028f8: v_cmp_gt_f32_e64 s6, v2, v10
    dd 0xd4410007, 0x020214c1    ; 02900: v_cmp_lt_i32_e64 s7, -1, v10
    dd 0xd4410008, 0x020204c1    ; 02908: v_cmp_lt_i32_e64 s8, -1, v2
    dd 0xd41d0009, 0x02020480    ; 02910: v_cmp_neq_f32_e64 s9, 0, v2
    dd 0xd41d000a, 0x02021480    ; 02918: v_cmp_neq_f32_e64 s10, 0, v10
    dd 0xbf88ff83    ; 02920: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd5010039, 0x01a90280    ; 02924: v_cndmask_b32_e64 v57, 0, 1, vcc_lo
    dd 0xd501003a, 0x00190280    ; 0292c: v_cndmask_b32_e64 v58, 0, 1, s6
    dd 0xd5010007, 0x00218281    ; 02934: v_cndmask_b32_e64 v7, 1, -1, s8
    dd 0xd5010008, 0x001d8281    ; 0293c: v_cndmask_b32_e64 v8, 1, -1, s7
    dd 0xbf870002    ; 02944: s_delay_alu instid0(VALU_DEP_2)
    dd 0x4a0e0507    ; 02948: v_add_nc_u32_e32 v7, v7, v2
    dd 0xbe8600ff, 0x80000001    ; 0294c: s_mov_b32 s6, 0x80000001
    dd 0xbf870481    ; 02954: s_delay_alu instid0(VALU_DEP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf409108, 0x000a0006, 0x0809073b    ; 02958: v_dual_add_nc_u32 v59, v8, v10 :: v_dual_cndmask_b32 v8, s6, v7, s9
    dd 0xbf870111    ; 02964: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd501003b, 0x002a76ff, 0x80000001    ; 02968: v_cndmask_b32_e64 v59, 0x80000001, v59, s10
    dd 0xd5010007, 0x00120508    ; 02974: v_cndmask_b32_e64 v7, v8, v2, s4
    dd 0xbf8701a2    ; 0297c: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xcf24913b, 0x010a013b, 0x3d020a3c    ; 02980: v_dual_cndmask_b32 v60, v59, v10, s1 :: v_dual_cndmask_b32 v61, v59, v10, s2
    dd 0xcf24913b, 0x030a013b, 0x3b040a3e    ; 0298c: v_dual_cndmask_b32 v62, v59, v10, s3 :: v_dual_cndmask_b32 v59, v59, v10, s4
    dd 0x7c227107    ; 02998: v_cmp_lt_f32_e32 vcc_lo, v7, v56
    dd 0xbf870003    ; 0299c: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd4110004, 0x0202253c    ; 029a0: v_cmp_lt_f32_e64 s4, v60, v18
    dd 0xd4110006, 0x02023f3c    ; 029a8: v_cmp_lt_f32_e64 s6, v60, v31
    dd 0xd4110007, 0x0202413c    ; 029b0: v_cmp_lt_f32_e64 s7, v60, v32
    dd 0xd4110008, 0x0202233d    ; 029b8: v_cmp_lt_f32_e64 s8, v61, v17
    dd 0xd4110009, 0x02023b3d    ; 029c0: v_cmp_lt_f32_e64 s9, v61, v29
    dd 0xd411000a, 0x02023d3d    ; 029c8: v_cmp_lt_f32_e64 s10, v61, v30
    dd 0xd411000b, 0x0202213d    ; 029d0: v_cmp_lt_f32_e64 s11, v61, v16
    dd 0xd411000c, 0x0202373d    ; 029d8: v_cmp_lt_f32_e64 s12, v61, v27
    dd 0xd411000d, 0x0202393d    ; 029e0: v_cmp_lt_f32_e64 s13, v61, v28
    dd 0xd411000e, 0x02021f3e    ; 029e8: v_cmp_lt_f32_e64 s14, v62, v15
    dd 0xd411000f, 0x0202333e    ; 029f0: v_cmp_lt_f32_e64 s15, v62, v25
    dd 0xd4110010, 0x0202353e    ; 029f8: v_cmp_lt_f32_e64 s16, v62, v26
    dd 0xd4110011, 0x02021d3e    ; 02a00: v_cmp_lt_f32_e64 s17, v62, v14
    dd 0xd4110012, 0x02022f3e    ; 02a08: v_cmp_lt_f32_e64 s18, v62, v23
    dd 0xd4110013, 0x0202313e    ; 02a10: v_cmp_lt_f32_e64 s19, v62, v24
    dd 0xd4110014, 0x02021b3e    ; 02a18: v_cmp_lt_f32_e64 s20, v62, v13
    dd 0xd4110015, 0x02022b3e    ; 02a20: v_cmp_lt_f32_e64 s21, v62, v21
    dd 0xd4110016, 0x02022d3e    ; 02a28: v_cmp_lt_f32_e64 s22, v62, v22
    dd 0xd4110017, 0x0202133e    ; 02a30: v_cmp_lt_f32_e64 s23, v62, v9
    dd 0xd4110018, 0x0202273e    ; 02a38: v_cmp_lt_f32_e64 s24, v62, v19
    dd 0xd4110019, 0x0202293e    ; 02a40: v_cmp_lt_f32_e64 s25, v62, v20
    dd 0xd411001a, 0x0202513b    ; 02a48: v_cmp_lt_f32_e64 s26, v59, v40
    dd 0xd411001b, 0x02026d3b    ; 02a50: v_cmp_lt_f32_e64 s27, v59, v54
    dd 0xd411001c, 0x02026f3b    ; 02a58: v_cmp_lt_f32_e64 s28, v59, v55
    dd 0xd411001d, 0x02024f3b    ; 02a60: v_cmp_lt_f32_e64 s29, v59, v39
    dd 0xd411001e, 0x0202693b    ; 02a68: v_cmp_lt_f32_e64 s30, v59, v52
    dd 0xd411001f, 0x02026b3b    ; 02a70: v_cmp_lt_f32_e64 s31, v59, v53
    dd 0xd4110021, 0x02024d3b    ; 02a78: v_cmp_lt_f32_e64 s33, v59, v38
    dd 0xd4110022, 0x0202653b    ; 02a80: v_cmp_lt_f32_e64 s34, v59, v50
    dd 0xd4110023, 0x0202673b    ; 02a88: v_cmp_lt_f32_e64 s35, v59, v51
    dd 0xd4110024, 0x02024b3b    ; 02a90: v_cmp_lt_f32_e64 s36, v59, v37
    dd 0xd4110025, 0x0202613b    ; 02a98: v_cmp_lt_f32_e64 s37, v59, v48
    dd 0xd4110026, 0x0202633b    ; 02aa0: v_cmp_lt_f32_e64 s38, v59, v49
    dd 0xd4110027, 0x0202493b    ; 02aa8: v_cmp_lt_f32_e64 s39, v59, v36
    dd 0xd4110028, 0x02025d3b    ; 02ab0: v_cmp_lt_f32_e64 s40, v59, v46
    dd 0xd4110029, 0x02025f3b    ; 02ab8: v_cmp_lt_f32_e64 s41, v59, v47
    dd 0xd411002a, 0x0202473b    ; 02ac0: v_cmp_lt_f32_e64 s42, v59, v35
    dd 0xd411002b, 0x0202593b    ; 02ac8: v_cmp_lt_f32_e64 s43, v59, v44
    dd 0xd411002c, 0x02025b3b    ; 02ad0: v_cmp_lt_f32_e64 s44, v59, v45
    dd 0xd411002d, 0x0202453b    ; 02ad8: v_cmp_lt_f32_e64 s45, v59, v34
    dd 0xd411002e, 0x0202553b    ; 02ae0: v_cmp_lt_f32_e64 s46, v59, v42
    dd 0xd411002f, 0x0202573b    ; 02ae8: v_cmp_lt_f32_e64 s47, v59, v43
    dd 0xd4110030, 0x0202433b    ; 02af0: v_cmp_lt_f32_e64 s48, v59, v33
    dd 0xd4110031, 0x0202713b    ; 02af8: v_cmp_lt_f32_e64 s49, v59, v56
    dd 0xd4110032, 0x0202533b    ; 02b00: v_cmp_lt_f32_e64 s50, v59, v41
    dd 0xd5207c38, 0x0012733a    ; 02b08: v_add_co_ci_u32_e64 v56, null, v58, v57, s4
    dd 0xd5010039, 0x00190280    ; 02b10: v_cndmask_b32_e64 v57, 0, 1, s6
    dd 0xd501003a, 0x00210280    ; 02b18: v_cndmask_b32_e64 v58, 0, 1, s8
    dd 0xd501003b, 0x00290280    ; 02b20: v_cndmask_b32_e64 v59, 0, 1, s10
    dd 0xd501003c, 0x00310280    ; 02b28: v_cndmask_b32_e64 v60, 0, 1, s12
    dd 0xd501003d, 0x00390280    ; 02b30: v_cndmask_b32_e64 v61, 0, 1, s14
    dd 0xd501003e, 0x00410280    ; 02b38: v_cndmask_b32_e64 v62, 0, 1, s16
    dd 0xd501003f, 0x00490280    ; 02b40: v_cndmask_b32_e64 v63, 0, 1, s18
    dd 0xd5010040, 0x00510280    ; 02b48: v_cndmask_b32_e64 v64, 0, 1, s20
    dd 0xd5010041, 0x00590280    ; 02b50: v_cndmask_b32_e64 v65, 0, 1, s22
    dd 0xd5010042, 0x00610280    ; 02b58: v_cndmask_b32_e64 v66, 0, 1, s24
    dd 0xd5010043, 0x00690280    ; 02b60: v_cndmask_b32_e64 v67, 0, 1, s26
    dd 0xd5010044, 0x00710280    ; 02b68: v_cndmask_b32_e64 v68, 0, 1, s28
    dd 0xd5010045, 0x00790280    ; 02b70: v_cndmask_b32_e64 v69, 0, 1, s30
    dd 0xd5010046, 0x00850280    ; 02b78: v_cndmask_b32_e64 v70, 0, 1, s33
    dd 0xd5010047, 0x008d0280    ; 02b80: v_cndmask_b32_e64 v71, 0, 1, s35
    dd 0xd5010048, 0x00950280    ; 02b88: v_cndmask_b32_e64 v72, 0, 1, s37
    dd 0xd5010049, 0x009d0280    ; 02b90: v_cndmask_b32_e64 v73, 0, 1, s39
    dd 0xd501004a, 0x00a50280    ; 02b98: v_cndmask_b32_e64 v74, 0, 1, s41
    dd 0xd501004b, 0x00ad0280    ; 02ba0: v_cndmask_b32_e64 v75, 0, 1, s43
    dd 0xd501004c, 0x00b50280    ; 02ba8: v_cndmask_b32_e64 v76, 0, 1, s45
    dd 0xd501004d, 0x00bd0280    ; 02bb0: v_cndmask_b32_e64 v77, 0, 1, s47
    dd 0xd501004e, 0x00c50280    ; 02bb8: v_cndmask_b32_e64 v78, 0, 1, s49
    dd 0xd5207c38, 0x001e7338    ; 02bc0: v_add_co_ci_u32_e64 v56, null, v56, v57, s7
    dd 0xbf870091    ; 02bc8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c38, 0x00267538    ; 02bcc: v_add_co_ci_u32_e64 v56, null, v56, v58, s9
    dd 0xd5207c38, 0x002e7738    ; 02bd4: v_add_co_ci_u32_e64 v56, null, v56, v59, s11
    dd 0xbf870091    ; 02bdc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c38, 0x00367938    ; 02be0: v_add_co_ci_u32_e64 v56, null, v56, v60, s13
    dd 0xd5207c38, 0x003e7b38    ; 02be8: v_add_co_ci_u32_e64 v56, null, v56, v61, s15
    dd 0xbf870091    ; 02bf0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c38, 0x00467d38    ; 02bf4: v_add_co_ci_u32_e64 v56, null, v56, v62, s17
    dd 0xd5207c38, 0x004e7f38    ; 02bfc: v_add_co_ci_u32_e64 v56, null, v56, v63, s19
    dd 0xbf870091    ; 02c04: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c38, 0x00568138    ; 02c08: v_add_co_ci_u32_e64 v56, null, v56, v64, s21
    dd 0xd5207c38, 0x005e8338    ; 02c10: v_add_co_ci_u32_e64 v56, null, v56, v65, s23
    dd 0xbf870091    ; 02c18: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c38, 0x00668538    ; 02c1c: v_add_co_ci_u32_e64 v56, null, v56, v66, s25
    dd 0xd5207c38, 0x006e8738    ; 02c24: v_add_co_ci_u32_e64 v56, null, v56, v67, s27
    dd 0xbf870091    ; 02c2c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c38, 0x00768938    ; 02c30: v_add_co_ci_u32_e64 v56, null, v56, v68, s29
    dd 0xd5207c38, 0x007e8b38    ; 02c38: v_add_co_ci_u32_e64 v56, null, v56, v69, s31
    dd 0xbf870091    ; 02c40: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c38, 0x008a8d38    ; 02c44: v_add_co_ci_u32_e64 v56, null, v56, v70, s34
    dd 0xd5207c38, 0x00928f38    ; 02c4c: v_add_co_ci_u32_e64 v56, null, v56, v71, s36
    dd 0xbf870091    ; 02c54: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c38, 0x009a9138    ; 02c58: v_add_co_ci_u32_e64 v56, null, v56, v72, s38
    dd 0xd5207c38, 0x00a29338    ; 02c60: v_add_co_ci_u32_e64 v56, null, v56, v73, s40
    dd 0xbf870091    ; 02c68: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c38, 0x00aa9538    ; 02c6c: v_add_co_ci_u32_e64 v56, null, v56, v74, s42
    dd 0xd5207c38, 0x00b29738    ; 02c74: v_add_co_ci_u32_e64 v56, null, v56, v75, s44
    dd 0xbf870091    ; 02c7c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c38, 0x00ba9938    ; 02c80: v_add_co_ci_u32_e64 v56, null, v56, v76, s46
    dd 0xd5207c38, 0x00c29b38    ; 02c88: v_add_co_ci_u32_e64 v56, null, v56, v77, s48
    dd 0xbf870001    ; 02c90: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd5207c38, 0x00ca9d38    ; 02c94: v_add_co_ci_u32_e64 v56, null, v56, v78, s50
    dd 0xbe86007e    ; 02c9c: s_mov_b32 s6, exec_lo
    dd 0x7d987086    ; 02ca0: v_cmpx_gt_u32_e32 6, v56
    dd 0xbfa50008    ; 02ca4: s_cbranch_execz 8
    dd 0x30721882    ; 02ca8: v_lshlrev_b32_e32 v57, 2, v12
    dd 0xd6460038, 0x04050538    ; 02cac: v_lshl_add_u32 v56, v56, 2, v1
    dd 0xbf880f9f    ; 02cb4: s_wait_alu depctr_va_vdst(0)
    dd 0xd83cacaa, 0x000c0b38    ; 02cb8: ds_store_2addr_stride64_b32 v56, v11, v12 offset0:170 offset1:172
    dd 0xd8286200, 0x00000539    ; 02cc0: ds_or_b32 v57, v5 offset:25088
    dd 0x8c7e067e    ; 02cc8: s_or_b32 exec_lo, exec_lo, s6
    dd 0xd4160004, 0x02020506    ; 02ccc: v_cmp_ge_f32_e64 s4, v6, v2
    dd 0xd4160006, 0x0202050a    ; 02cd4: v_cmp_ge_f32_e64 s6, v10, v2
    dd 0xcf249108, 0x01020108, 0x0a020206    ; 02cdc: v_dual_cndmask_b32 v6, v8, v2, s1 :: v_dual_cndmask_b32 v10, v8, v2, s2
    dd 0xd5010002, 0x000e0508    ; 02ce8: v_cndmask_b32_e64 v2, v8, v2, s3
    dd 0xd4110001, 0x02025107    ; 02cf0: v_cmp_lt_f32_e64 s1, v7, v40
    dd 0xd4110002, 0x02026d07    ; 02cf8: v_cmp_lt_f32_e64 s2, v7, v54
    dd 0xd4110003, 0x02026f07    ; 02d00: v_cmp_lt_f32_e64 s3, v7, v55
    dd 0xd4110007, 0x02024f07    ; 02d08: v_cmp_lt_f32_e64 s7, v7, v39
    dd 0xd4110008, 0x02026907    ; 02d10: v_cmp_lt_f32_e64 s8, v7, v52
    dd 0xd4110009, 0x02026b07    ; 02d18: v_cmp_lt_f32_e64 s9, v7, v53
    dd 0xd411000a, 0x02024d07    ; 02d20: v_cmp_lt_f32_e64 s10, v7, v38
    dd 0xd411000b, 0x02026507    ; 02d28: v_cmp_lt_f32_e64 s11, v7, v50
    dd 0xd411000c, 0x02026707    ; 02d30: v_cmp_lt_f32_e64 s12, v7, v51
    dd 0xd411000d, 0x02024b07    ; 02d38: v_cmp_lt_f32_e64 s13, v7, v37
    dd 0xd411000e, 0x02026107    ; 02d40: v_cmp_lt_f32_e64 s14, v7, v48
    dd 0xd411000f, 0x02026307    ; 02d48: v_cmp_lt_f32_e64 s15, v7, v49
    dd 0xd4110010, 0x02024907    ; 02d50: v_cmp_lt_f32_e64 s16, v7, v36
    dd 0xd4110011, 0x02025d07    ; 02d58: v_cmp_lt_f32_e64 s17, v7, v46
    dd 0xd4110012, 0x02025f07    ; 02d60: v_cmp_lt_f32_e64 s18, v7, v47
    dd 0xd4110013, 0x02024707    ; 02d68: v_cmp_lt_f32_e64 s19, v7, v35
    dd 0xd4110014, 0x02025907    ; 02d70: v_cmp_lt_f32_e64 s20, v7, v44
    dd 0xd4110015, 0x02025b07    ; 02d78: v_cmp_lt_f32_e64 s21, v7, v45
    dd 0xd4110016, 0x02024507    ; 02d80: v_cmp_lt_f32_e64 s22, v7, v34
    dd 0xd4110017, 0x02025507    ; 02d88: v_cmp_lt_f32_e64 s23, v7, v42
    dd 0xd4110018, 0x02025707    ; 02d90: v_cmp_lt_f32_e64 s24, v7, v43
    dd 0xd4110019, 0x02024307    ; 02d98: v_cmp_lt_f32_e64 s25, v7, v33
    dd 0xd5010008, 0x01a90280    ; 02da0: v_cndmask_b32_e64 v8, 0, 1, vcc_lo
    dd 0x7c225307    ; 02da8: v_cmp_lt_f32_e32 vcc_lo, v7, v41
    dd 0xd5010007, 0x00110280    ; 02dac: v_cndmask_b32_e64 v7, 0, 1, s4
    dd 0xbf88ff87    ; 02db4: s_wait_alu depctr_vm_vsrc(1)
    dd 0xd501000b, 0x00190280    ; 02db8: v_cndmask_b32_e64 v11, 0, 1, s6
    dd 0xd4110004, 0x02022506    ; 02dc0: v_cmp_lt_f32_e64 s4, v6, v18
    dd 0xd4110006, 0x02023f06    ; 02dc8: v_cmp_lt_f32_e64 s6, v6, v31
    dd 0xd411001a, 0x02024106    ; 02dd0: v_cmp_lt_f32_e64 s26, v6, v32
    dd 0xd411001b, 0x0202230a    ; 02dd8: v_cmp_lt_f32_e64 s27, v10, v17
    dd 0xd411001c, 0x02023b0a    ; 02de0: v_cmp_lt_f32_e64 s28, v10, v29
    dd 0xd411001d, 0x02023d0a    ; 02de8: v_cmp_lt_f32_e64 s29, v10, v30
    dd 0xd411001e, 0x0202210a    ; 02df0: v_cmp_lt_f32_e64 s30, v10, v16
    dd 0xd411001f, 0x0202370a    ; 02df8: v_cmp_lt_f32_e64 s31, v10, v27
    dd 0xd4110021, 0x0202390a    ; 02e00: v_cmp_lt_f32_e64 s33, v10, v28
    dd 0xd4110022, 0x02021f02    ; 02e08: v_cmp_lt_f32_e64 s34, v2, v15
    dd 0xd4110023, 0x02023302    ; 02e10: v_cmp_lt_f32_e64 s35, v2, v25
    dd 0xd4110024, 0x02023502    ; 02e18: v_cmp_lt_f32_e64 s36, v2, v26
    dd 0xd4110025, 0x02021d02    ; 02e20: v_cmp_lt_f32_e64 s37, v2, v14
    dd 0xd4110026, 0x02022f02    ; 02e28: v_cmp_lt_f32_e64 s38, v2, v23
    dd 0xd4110027, 0x02023102    ; 02e30: v_cmp_lt_f32_e64 s39, v2, v24
    dd 0xd4110028, 0x02021b02    ; 02e38: v_cmp_lt_f32_e64 s40, v2, v13
    dd 0xd4110029, 0x02022b02    ; 02e40: v_cmp_lt_f32_e64 s41, v2, v21
    dd 0xd411002a, 0x02022d02    ; 02e48: v_cmp_lt_f32_e64 s42, v2, v22
    dd 0xd411002b, 0x02021302    ; 02e50: v_cmp_lt_f32_e64 s43, v2, v9
    dd 0xd411002c, 0x02022702    ; 02e58: v_cmp_lt_f32_e64 s44, v2, v19
    dd 0xd411002d, 0x02022902    ; 02e60: v_cmp_lt_f32_e64 s45, v2, v20
    dd 0xd5010002, 0x00050280    ; 02e68: v_cndmask_b32_e64 v2, 0, 1, s1
    dd 0xd5010006, 0x000d0280    ; 02e70: v_cndmask_b32_e64 v6, 0, 1, s3
    dd 0xd5010009, 0x00210280    ; 02e78: v_cndmask_b32_e64 v9, 0, 1, s8
    dd 0xd501000a, 0x00290280    ; 02e80: v_cndmask_b32_e64 v10, 0, 1, s10
    dd 0xd501000c, 0x00310280    ; 02e88: v_cndmask_b32_e64 v12, 0, 1, s12
    dd 0xd501000d, 0x00390280    ; 02e90: v_cndmask_b32_e64 v13, 0, 1, s14
    dd 0xd501000e, 0x00410280    ; 02e98: v_cndmask_b32_e64 v14, 0, 1, s16
    dd 0xd501000f, 0x00490280    ; 02ea0: v_cndmask_b32_e64 v15, 0, 1, s18
    dd 0xd5010010, 0x00510280    ; 02ea8: v_cndmask_b32_e64 v16, 0, 1, s20
    dd 0xd5010011, 0x00590280    ; 02eb0: v_cndmask_b32_e64 v17, 0, 1, s22
    dd 0xd5010012, 0x00610280    ; 02eb8: v_cndmask_b32_e64 v18, 0, 1, s24
    dd 0xd5207c07, 0x00121707    ; 02ec0: v_add_co_ci_u32_e64 v7, null, v7, v11, s4
    dd 0xd501000b, 0x00190280    ; 02ec8: v_cndmask_b32_e64 v11, 0, 1, s6
    dd 0xd5010013, 0x006d0280    ; 02ed0: v_cndmask_b32_e64 v19, 0, 1, s27
    dd 0xd5010014, 0x00750280    ; 02ed8: v_cndmask_b32_e64 v20, 0, 1, s29
    dd 0xd5010015, 0x007d0280    ; 02ee0: v_cndmask_b32_e64 v21, 0, 1, s31
    dd 0xd5010016, 0x00890280    ; 02ee8: v_cndmask_b32_e64 v22, 0, 1, s34
    dd 0xd5010017, 0x00910280    ; 02ef0: v_cndmask_b32_e64 v23, 0, 1, s36
    dd 0xd5010018, 0x00990280    ; 02ef8: v_cndmask_b32_e64 v24, 0, 1, s38
    dd 0xd5010019, 0x00a10280    ; 02f00: v_cndmask_b32_e64 v25, 0, 1, s40
    dd 0xd501001a, 0x00a90280    ; 02f08: v_cndmask_b32_e64 v26, 0, 1, s42
    dd 0xd501001b, 0x00b10280    ; 02f10: v_cndmask_b32_e64 v27, 0, 1, s44
    dd 0xd5207c07, 0x006a1707    ; 02f18: v_add_co_ci_u32_e64 v7, null, v7, v11, s26
    dd 0xbf870091    ; 02f20: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c07, 0x00722707    ; 02f24: v_add_co_ci_u32_e64 v7, null, v7, v19, s28
    dd 0xd5207c07, 0x007a2907    ; 02f2c: v_add_co_ci_u32_e64 v7, null, v7, v20, s30
    dd 0xbf870091    ; 02f34: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c07, 0x00862b07    ; 02f38: v_add_co_ci_u32_e64 v7, null, v7, v21, s33
    dd 0xd5207c07, 0x008e2d07    ; 02f40: v_add_co_ci_u32_e64 v7, null, v7, v22, s35
    dd 0xbf870091    ; 02f48: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c07, 0x00962f07    ; 02f4c: v_add_co_ci_u32_e64 v7, null, v7, v23, s37
    dd 0xd5207c07, 0x009e3107    ; 02f54: v_add_co_ci_u32_e64 v7, null, v7, v24, s39
    dd 0xbf870091    ; 02f5c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c07, 0x00a63307    ; 02f60: v_add_co_ci_u32_e64 v7, null, v7, v25, s41
    dd 0xd5207c07, 0x00ae3507    ; 02f68: v_add_co_ci_u32_e64 v7, null, v7, v26, s43
    dd 0xbf870091    ; 02f70: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c07, 0x00b63707    ; 02f74: v_add_co_ci_u32_e64 v7, null, v7, v27, s45
    dd 0xd5207c02, 0x000a0507    ; 02f7c: v_add_co_ci_u32_e64 v2, null, v7, v2, s2
    dd 0xbf870091    ; 02f84: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c02, 0x001e0d02    ; 02f88: v_add_co_ci_u32_e64 v2, null, v2, v6, s7
    dd 0xd5207c02, 0x00261302    ; 02f90: v_add_co_ci_u32_e64 v2, null, v2, v9, s9
    dd 0xbf870091    ; 02f98: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c02, 0x002e1502    ; 02f9c: v_add_co_ci_u32_e64 v2, null, v2, v10, s11
    dd 0xd5207c02, 0x00361902    ; 02fa4: v_add_co_ci_u32_e64 v2, null, v2, v12, s13
    dd 0xbf870091    ; 02fac: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c02, 0x003e1b02    ; 02fb0: v_add_co_ci_u32_e64 v2, null, v2, v13, s15
    dd 0xd5207c02, 0x00461d02    ; 02fb8: v_add_co_ci_u32_e64 v2, null, v2, v14, s17
    dd 0xbf870091    ; 02fc0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c02, 0x004e1f02    ; 02fc4: v_add_co_ci_u32_e64 v2, null, v2, v15, s19
    dd 0xd5207c02, 0x00562102    ; 02fcc: v_add_co_ci_u32_e64 v2, null, v2, v16, s21
    dd 0xbf870091    ; 02fd4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c02, 0x005e2302    ; 02fd8: v_add_co_ci_u32_e64 v2, null, v2, v17, s23
    dd 0xd5207c02, 0x00662502    ; 02fe0: v_add_co_ci_u32_e64 v2, null, v2, v18, s25
    dd 0xbf870091    ; 02fe8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c02, 0x01aa1102    ; 02fec: v_add_co_ci_u32_e64 v2, null, v2, v8, vcc_lo
    dd 0x7c980486    ; 02ff4: v_cmp_gt_u32_e32 vcc_lo, 6, v2
    dd 0x8b7e6a7e    ; 02ff8: s_and_b32 exec_lo, exec_lo, vcc_lo
    dd 0xbfa50008    ; 02ffc: s_cbranch_execz 8
    dd 0x300c0882    ; 03000: v_lshlrev_b32_e32 v6, 2, v4
    dd 0xd6460001, 0x04050502    ; 03004: v_lshl_add_u32 v1, v2, 2, v1
    dd 0xbf880f9f    ; 0300c: s_wait_alu depctr_va_vdst(0)
    dd 0xd83cacaa, 0x00040301    ; 03010: ds_store_2addr_stride64_b32 v1, v3, v4 offset0:170 offset1:172
    dd 0xd8286200, 0x00000506    ; 03018: ds_or_b32 v6, v5 offset:25088
    dd 0x8c7e337e    ; 03020: s_or_b32 exec_lo, exec_lo, s51
    dd 0xbfc60000    ; 03024: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 03028: s_barrier_signal -1
    dd 0xbf94ffff    ; 0302c: s_barrier_wait 0xffff
    dd 0xbe812005    ; 03030: s_and_saveexec_b32 s1, s5
    dd 0xbfa5001f    ; 03034: s_cbranch_execz 31
    dd 0xbf88ff83    ; 03038: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd6350001, 0x0401fe42, 0x00000060    ; 0303c: v_mad_u32 v1, s66, 0x60, v0
    dd 0x30040084    ; 03048: v_lshlrev_b32_e32 v2, 4, v0
    dd 0xbf880f9f    ; 0304c: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc6200, 0x02000002    ; 03050: ds_load_b128 v[2:5], v2 offset:25088
    dd 0xbfc60000    ; 03058: s_wait_dscnt 0x0
    dd 0xd71e0002, 0x02010102    ; 0305c: v_bcnt_u32_b32 v2, v2, 0
    dd 0xd71e0003, 0x02010103    ; 03064: v_bcnt_u32_b32 v3, v3, 0
    dd 0xd71e0004, 0x02010104    ; 0306c: v_bcnt_u32_b32 v4, v4, 0
    dd 0xd71e0005, 0x02010105    ; 03074: v_bcnt_u32_b32 v5, v5, 0
    dd 0xbf88ff83    ; 0307c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870113    ; 03080: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd6560002, 0x04091103    ; 03084: v_lshl_or_b32 v2, v3, 8, v2
    dd 0xcf451090, 0x00040098, 0x04000503    ; 0308c: v_dual_lshlrev_b32 v3, 16, v4 :: v_dual_lshlrev_b32 v4, 24, v5
    dd 0xbf870001    ; 03098: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd6580002, 0x04120702    ; 0309c: v_or3_b32 v2, v2, v3, v4
    dd 0xbf880f9f    ; 030a4: s_wait_alu depctr_va_vdst(0)
    dd 0xee068046, 0x01090000, 0x00000001    ; 030a8: global_store_b32 v1, v2, s[70:71] scale_offset scope:SCOPE_DEV
    dd 0xbfc50000    ; 030b4: s_wait_xcnt 0x0
    dd 0x8c7e017e    ; 030b8: s_or_b32 exec_lo, exec_lo, s1
    dd 0x96488648    ; 030bc: s_mul_i32 s72, s72, 6
    dd 0xbf870009    ; 030c0: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xd4430001, 0x02020048    ; 030c4: v_cmp_le_i32_e64 s1, s72, v0
    dd 0xd4440002, 0x02020048    ; 030cc: v_cmp_gt_i32_e64 s2, s72, v0
    dd 0xbe832002    ; 030d4: s_and_saveexec_b32 s3, s2
    dd 0xbfa50045    ; 030d8: s_cbranch_execz 69
    dd 0xbf88ff83    ; 030dc: s_wait_alu depctr_vm_vsrc(0)
    dd 0x160200ab    ; 030e0: v_mul_u32_u24_e32 v1, 43, v0
    dd 0xbf870091    ; 030e4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x32020288    ; 030e8: v_lshrrev_b32_e32 v1, 8, v1
    dd 0xd60a0002, 0x04018d01    ; 030ec: v_mad_i32_i24 v2, v1, -6, v0
    dd 0x300c0285    ; 030f4: v_lshlrev_b32_e32 v6, 5, v1
    dd 0xbf870001    ; 030f8: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd646000a, 0x04190502    ; 030fc: v_lshl_add_u32 v10, v2, 2, v6
    dd 0xbf880f9f    ; 03104: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfcaa00, 0x02000006    ; 03108: ds_load_b128 v[2:5], v6 offset:43520
    dd 0xbf88ff83    ; 03110: s_wait_alu depctr_vm_vsrc(0)
    dd 0xdbfcaa10, 0x06000006    ; 03114: ds_load_b128 v[6:9], v6 offset:43536
    dd 0xbfc60000    ; 0311c: s_wait_dscnt 0x0
    dd 0xd8e0acaa, 0x0800000a    ; 03120: ds_load_2addr_stride64_b32 v[8:9], v10 offset0:170 offset1:172
    dd 0xbfc60000    ; 03128: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 0312c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf111080, 0x00020082, 0x0a000902    ; 03130: v_dual_add_f32 v2, 0, v2 :: v_dual_lshlrev_b32 v10, 2, v9
    dd 0xbf8700c1    ; 0313c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_1)
    dd 0xc9100503, 0x03020109    ; 03140: v_dual_add_f32 v3, v3, v2 :: v_dual_mov_b32 v2, v9
    dd 0xbf880f9f    ; 03148: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d86200, 0x0900000a    ; 0314c: ds_load_b32 v9, v10 offset:25088
    dd 0x06060704    ; 03154: v_add_f32_e32 v3, v4, v3
    dd 0x06060705    ; 03158: v_add_f32_e32 v3, v5, v3
    dd 0xbf870091    ; 0315c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06060706    ; 03160: v_add_f32_e32 v3, v6, v3
    dd 0x06060707    ; 03164: v_add_f32_e32 v3, v7, v3
    dd 0xbfc60000    ; 03168: s_wait_dscnt 0x0
    dd 0xd6100001, 0x04050109    ; 0316c: v_bfe_u32 v1, v9, 0, v1
    dd 0xbf870112    ; 03174: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x060606ff, 0x1e3ce508    ; 03178: v_add_f32_e32 v3, 0x1e3ce508, v3
    dd 0xd71e0001, 0x02010101    ; 03180: v_bcnt_u32_b32 v1, v1, 0
    dd 0xbf870122    ; 03188: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xd6fc7c04, 0x04220703    ; 0318c: v_div_scale_f32 v4, null, v3, v3, v8
    dd 0xd6fc6a05, 0x04220708    ; 03194: v_div_scale_f32 v5, vcc_lo, v8, v3, v8
    dd 0x7e0c5504    ; 0319c: v_rcp_f32_e32 v6, v4
    dd 0x7e000000    ; 031a0: v_nop
    dd 0xbf870095    ; 031a4: s_delay_alu instid0(TRANS32_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6130007, 0x23ca0d04    ; 031a8: v_fma_f32 v7, -v4, v6, 1.0
    dd 0x560c0d07    ; 031b0: v_fmac_f32_e32 v6, v7, v6
    dd 0xbf870091    ; 031b4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x100e0d05    ; 031b8: v_mul_f32_e32 v7, v5, v6
    dd 0xd6130009, 0x24160f04    ; 031bc: v_fma_f32 v9, -v4, v7, v5
    dd 0xbf870091    ; 031c4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x560e0d09    ; 031c8: v_fmac_f32_e32 v7, v9, v6
    dd 0xd6130004, 0x24160f04    ; 031cc: v_fma_f32 v4, -v4, v7, v5
    dd 0xbf870091    ; 031d4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6370004, 0x041e0d04    ; 031d8: v_div_fmas_f32 v4, v4, v6, v7
    dd 0xd6270003, 0x04220704    ; 031e0: v_div_fixup_f32 v3, v4, v3, v8
    dd 0xbf870001    ; 031e8: s_delay_alu instid0(VALU_DEP_1)
    dd 0x101e0645    ; 031ec: v_mul_f32_e32 v15, s69, v3
    dd 0x8c7e037e    ; 031f0: s_or_b32 exec_lo, exec_lo, s3
    dd 0xbfc10000    ; 031f4: s_wait_storecnt 0x0
    dd 0xbe804ec1    ; 031f8: s_barrier_signal -1
    dd 0x7e060500    ; 031fc: v_readfirstlane_b32 s3, v0
    dd 0xbf089f03    ; 03200: s_cmp_gt_u32 s3, 31
    dd 0xbf94ffff    ; 03204: s_barrier_wait 0xffff
    dd 0xbfa20698    ; 03208: s_cbranch_scc1 1688
    dd 0x81048f3c    ; 0320c: s_add_co_i32 s4, s60, 15
    dd 0xbf870499    ; 03210: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x86039f04    ; 03214: s_ashr_i32 s3, s4, 31
    dd 0x85039c03    ; 03218: s_lshr_b32 s3, s3, 28
    dd 0xbf8704c9    ; 0321c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_3) | instid1(SALU_CYCLE_1)
    dd 0x81040304    ; 03220: s_add_co_i32 s4, s4, s3
    dd 0xbf04913c    ; 03224: s_cmp_lt_i32 s60, 17
    dd 0x980380c1    ; 03228: s_cselect_b32 s3, -1, 0
    dd 0x8d05c100    ; 0322c: s_xor_b32 s5, s0, -1
    dd 0x8c030305    ; 03230: s_or_b32 s3, s5, s3
    dd 0xbf870499    ; 03234: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0xbe852003    ; 03238: s_and_saveexec_b32 s5, s3
    dd 0x8d03057e    ; 0323c: s_xor_b32 s3, exec_lo, s5
    dd 0xbfa50005    ; 03240: s_cbranch_execz 5
    dd 0xbfc10000    ; 03244: s_wait_storecnt 0x0
    dd 0xee0ac07c, 0x00040000, 0x00000000    ; 03248: global_inv scope:SCOPE_SE
    dd 0xbfc00000    ; 03254: s_wait_loadcnt 0x0
    dd 0xbe832203    ; 03258: s_or_saveexec_b32 s3, s3
    dd 0x862d8404    ; 0325c: s_ashr_i32 s45, s4, 4
    dd 0x8d7e037e    ; 03260: s_xor_b32 exec_lo, exec_lo, s3
    dd 0xbfa50029    ; 03264: s_cbranch_execz 41
    dd 0xbf88ff83    ; 03268: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e060280    ; 0326c: v_mov_b32_e32 v3, 0
    dd 0x8704c12d    ; 03270: s_lshl1_add_u32 s4, s45, -1
    dd 0x8105c12d    ; 03274: s_add_co_i32 s5, s45, -1
    dd 0x7e080204    ; 03278: v_mov_b32_e32 v4, s4
    dd 0xbf880f9f    ; 0327c: s_wait_alu depctr_va_vdst(0)
    dd 0xee0fc034, 0x02180004, 0x00000003    ; 03280: global_atomic_inc_u32 v4, v3, v4, s[52:53] th:TH_ATOMIC_RETURN scope:SCOPE_DEV
    dd 0xbfc00000    ; 0328c: s_wait_loadcnt 0x0
    dd 0x7c9a0805    ; 03290: v_cmp_ne_u32_e32 vcc_lo, s5, v4
    dd 0xbfc50000    ; 03294: s_wait_xcnt 0x0
    dd 0xbe85206a    ; 03298: s_and_saveexec_b32 s5, vcc_lo
    dd 0xbfa50010    ; 0329c: s_cbranch_execz 16
    dd 0xbf880f83    ; 032a0: s_wait_alu depctr_va_vdst(0) depctr_vm_vsrc(0)
    dd 0xee050034, 0x00080004, 0x00000003    ; 032a4: global_load_b32 v4, v3, s[52:53] scope:SCOPE_DEV
    dd 0xbfc00000    ; 032b0: s_wait_loadcnt 0x0
    dd 0x7c96082d    ; 032b4: v_cmp_le_u32_e32 vcc_lo, s45, v4
    dd 0xbfa40009    ; 032b8: s_cbranch_vccnz 9
    dd 0x7e080280    ; 032bc: v_mov_b32_e32 v4, 0
    dd 0xbf830000    ; 032c0: s_sleep 0
    dd 0xbf880f9f    ; 032c4: s_wait_alu depctr_va_vdst(0)
    dd 0xee050034, 0x00080005, 0x00000004    ; 032c8: global_load_b32 v5, v4, s[52:53] scope:SCOPE_DEV
    dd 0xbfc00000    ; 032d4: s_wait_loadcnt 0x0
    dd 0x7c980a2d    ; 032d8: v_cmp_gt_u32_e32 vcc_lo, s45, v5
    dd 0xbfa4fff8    ; 032dc: s_cbranch_vccnz 65528
    dd 0x8c7e057e    ; 032e0: s_or_b32 exec_lo, exec_lo, s5
    dd 0xbfc10000    ; 032e4: s_wait_storecnt 0x0
    dd 0xee0ac07c, 0x00040000, 0x00000000    ; 032e8: global_inv scope:SCOPE_SE
    dd 0xbfc00000    ; 032f4: s_wait_loadcnt 0x0
    dd 0x7e080204    ; 032f8: v_mov_b32_e32 v4, s4
    dd 0xbf880f9f    ; 032fc: s_wait_alu depctr_va_vdst(0)
    dd 0xee0fc034, 0x02080000, 0x00000003    ; 03300: global_atomic_inc_u32 v3, v4, s[52:53] scope:SCOPE_DEV
    dd 0xbfc50000    ; 0330c: s_wait_xcnt 0x0
    dd 0x8c7e037e    ; 03310: s_or_b32 exec_lo, exec_lo, s3
    dd 0xbf88ff83    ; 03314: s_wait_alu depctr_vm_vsrc(0)
    dd 0x16060083    ; 03318: v_mul_u32_u24_e32 v3, 3, v0
    dd 0x7e4e0280    ; 0331c: v_mov_b32_e32 v39, 0
    dd 0xbf02ff3c, 0x000000c0    ; 03320: s_cmp_gt_i32 s60, 0xc0
    dd 0xbf870092    ; 03328: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x304c0682    ; 0332c: v_lshlrev_b32_e32 v38, 2, v3
    dd 0x50484c46    ; 03330: v_add_nc_u64_e32 v[36:37], s[70:71], v[38:39]
    dd 0xbf880f9f    ; 03334: s_wait_alu depctr_va_vdst(0)
    dd 0xbf85000b    ; 03338: s_clause 0xb
    dd 0xee054046, 0x00000014, 0x00000426    ; 0333c: global_load_b64 v[20:21], v38, s[70:71] offset:4
    dd 0xee054046, 0x00000016, 0x00018426    ; 03348: global_load_b64 v[22:23], v38, s[70:71] offset:388
    dd 0xee054046, 0x00000018, 0x00030426    ; 03354: global_load_b64 v[24:25], v38, s[70:71] offset:772
    dd 0xee054046, 0x0000001a, 0x00048426    ; 03360: global_load_b64 v[26:27], v38, s[70:71] offset:1156
    dd 0xee054046, 0x0000001c, 0x00060426    ; 0336c: global_load_b64 v[28:29], v38, s[70:71] offset:1540
    dd 0xee054046, 0x0000001e, 0x00078426    ; 03378: global_load_b64 v[30:31], v38, s[70:71] offset:1924
    dd 0xee054046, 0x00000020, 0x00090426    ; 03384: global_load_b64 v[32:33], v38, s[70:71] offset:2308
    dd 0xee054046, 0x00000022, 0x000a8426    ; 03390: global_load_b64 v[34:35], v38, s[70:71] offset:2692
    dd 0xee058046, 0x00000004, 0x000c0026    ; 0339c: global_load_b96 v[4:6], v38, s[70:71] offset:3072
    dd 0xee058046, 0x00000008, 0x000d8026    ; 033a8: global_load_b96 v[8:10], v38, s[70:71] offset:3456
    dd 0xee058046, 0x0000000c, 0x000f0026    ; 033b4: global_load_b96 v[12:14], v38, s[70:71] offset:3840
    dd 0xee058046, 0x00000010, 0x00108026    ; 033c0: global_load_b96 v[16:18], v38, s[70:71] offset:4224
    dd 0xbfa103b4    ; 033cc: s_cbranch_scc0 948
    dd 0xbf88ff83    ; 033d0: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf850012    ; 033d4: s_clause 0x12
    dd 0xee05807c, 0x00000026, 0x00120024    ; 033d8: global_load_b96 v[38:40], v[36:37], off offset:4608
    dd 0xee05807c, 0x0000002a, 0x00138024    ; 033e4: global_load_b96 v[42:44], v[36:37], off offset:4992
    dd 0xee05807c, 0x0000002e, 0x00150024    ; 033f0: global_load_b96 v[46:48], v[36:37], off offset:5376
    dd 0xee05807c, 0x00000032, 0x00168024    ; 033fc: global_load_b96 v[50:52], v[36:37], off offset:5760
    dd 0xee05807c, 0x00000036, 0x00180024    ; 03408: global_load_b96 v[54:56], v[36:37], off offset:6144
    dd 0xee05807c, 0x0000003a, 0x00198024    ; 03414: global_load_b96 v[58:60], v[36:37], off offset:6528
    dd 0xee05807c, 0x0000003e, 0x001b0024    ; 03420: global_load_b96 v[62:64], v[36:37], off offset:6912
    dd 0xee05807c, 0x00000042, 0x001c8024    ; 0342c: global_load_b96 v[66:68], v[36:37], off offset:7296
    dd 0xee05807c, 0x00000046, 0x001e0024    ; 03438: global_load_b96 v[70:72], v[36:37], off offset:7680
    dd 0xee05807c, 0x0000004a, 0x001f8024    ; 03444: global_load_b96 v[74:76], v[36:37], off offset:8064
    dd 0xee05807c, 0x0000004e, 0x00210024    ; 03450: global_load_b96 v[78:80], v[36:37], off offset:8448
    dd 0xee05807c, 0x00000052, 0x00228024    ; 0345c: global_load_b96 v[82:84], v[36:37], off offset:8832
    dd 0xee05007c, 0x00000003, 0x000a8024    ; 03468: global_load_b32 v3, v[36:37], off offset:2688
    dd 0xee05007c, 0x00000007, 0x00090024    ; 03474: global_load_b32 v7, v[36:37], off offset:2304
    dd 0xee05007c, 0x0000000b, 0x00078024    ; 03480: global_load_b32 v11, v[36:37], off offset:1920
    dd 0xee05007c, 0x00000013, 0x00060024    ; 0348c: global_load_b32 v19, v[36:37], off offset:1536
    dd 0xee05007c, 0x00000029, 0x00048024    ; 03498: global_load_b32 v41, v[36:37], off offset:1152
    dd 0xee05007c, 0x0000002d, 0x00030024    ; 034a4: global_load_b32 v45, v[36:37], off offset:768
    dd 0xee05007c, 0x00000031, 0x00018024    ; 034b0: global_load_b32 v49, v[36:37], off offset:384
    dd 0x7c92008f    ; 034bc: v_cmp_lt_u32_e32 vcc_lo, 15, v0
    dd 0x306a0083    ; 034c0: v_lshlrev_b32_e32 v53, 3, v0
    dd 0xee05007c, 0x00000039, 0x00000024    ; 034c4: global_load_b32 v57, v[36:37], off
    dd 0x842b2dc1    ; 034d0: s_lshl_b32 s43, -1, s45
    dd 0x842342c1    ; 034d4: s_lshl_b32 s35, -1, s66
    dd 0xbeae0080    ; 034d8: s_mov_b32 s46, 0
    dd 0x4a7a6aff, 0x0000a800    ; 034dc: v_add_nc_u32_e32 v61, 0xa800, v53
    dd 0x4a826aff, 0x0000b000    ; 034e4: v_add_nc_u32_e32 v65, 0xb000, v53
    dd 0x4a8a6aff, 0x0000b800    ; 034ec: v_add_nc_u32_e32 v69, 0xb800, v53
    dd 0xbeac0080    ; 034f4: s_mov_b32 s44, 0
    dd 0xbf0c8723    ; 034f8: s_bitcmp0_b32 s35, 7
    dd 0x980380c1    ; 034fc: s_cselect_b32 s3, -1, 0
    dd 0xbf0c8623    ; 03500: s_bitcmp0_b32 s35, 6
    dd 0xbfc00018    ; 03504: s_wait_loadcnt 0x18
    dd 0xcf249080, 0x03220080, 0x49032335    ; 03508: v_dual_cndmask_b32 v53, 0, v34, s3 :: v_dual_cndmask_b32 v73, 0, v35, s3
    dd 0x980480c1    ; 03514: s_cselect_b32 s4, -1, 0
    dd 0xbf0c8523    ; 03518: s_bitcmp0_b32 s35, 5
    dd 0xcf249080, 0x04200080, 0x5104214d    ; 0351c: v_dual_cndmask_b32 v77, 0, v32, s4 :: v_dual_cndmask_b32 v81, 0, v33, s4
    dd 0x980580c1    ; 03528: s_cselect_b32 s5, -1, 0
    dd 0xbf0c8423    ; 0352c: s_bitcmp0_b32 s35, 4
    dd 0xcf249080, 0x051e0080, 0x56051f55    ; 03530: v_dual_cndmask_b32 v85, 0, v30, s5 :: v_dual_cndmask_b32 v86, 0, v31, s5
    dd 0x980680c1    ; 0353c: s_cselect_b32 s6, -1, 0
    dd 0xbf0c8323    ; 03540: s_bitcmp0_b32 s35, 3
    dd 0xcf249080, 0x061c0080, 0x58061d57    ; 03544: v_dual_cndmask_b32 v87, 0, v28, s6 :: v_dual_cndmask_b32 v88, 0, v29, s6
    dd 0x980780c1    ; 03550: s_cselect_b32 s7, -1, 0
    dd 0xbf0c8223    ; 03554: s_bitcmp0_b32 s35, 2
    dd 0xcf249080, 0x071a0080, 0x5a071b59    ; 03558: v_dual_cndmask_b32 v89, 0, v26, s7 :: v_dual_cndmask_b32 v90, 0, v27, s7
    dd 0x980880c1    ; 03564: s_cselect_b32 s8, -1, 0
    dd 0xbf0c8123    ; 03568: s_bitcmp0_b32 s35, 1
    dd 0xcf249080, 0x08180080, 0x5c08195b    ; 0356c: v_dual_cndmask_b32 v91, 0, v24, s8 :: v_dual_cndmask_b32 v92, 0, v25, s8
    dd 0x980980c1    ; 03578: s_cselect_b32 s9, -1, 0
    dd 0xbf0c8023    ; 0357c: s_bitcmp0_b32 s35, 0
    dd 0xcf249080, 0x09160080, 0x5e09175d    ; 03580: v_dual_cndmask_b32 v93, 0, v22, s9 :: v_dual_cndmask_b32 v94, 0, v23, s9
    dd 0x980a80c1    ; 0358c: s_cselect_b32 s10, -1, 0
    dd 0xbf0c872b    ; 03590: s_bitcmp0_b32 s43, 7
    dd 0xcf249080, 0x0a140080, 0x600a155f    ; 03594: v_dual_cndmask_b32 v95, 0, v20, s10 :: v_dual_cndmask_b32 v96, 0, v21, s10
    dd 0x980b80c1    ; 035a0: s_cselect_b32 s11, -1, 0
    dd 0xbf0c862b    ; 035a4: s_bitcmp0_b32 s43, 6
    dd 0xcf249080, 0x0b220080, 0x620b2361    ; 035a8: v_dual_cndmask_b32 v97, 0, v34, s11 :: v_dual_cndmask_b32 v98, 0, v35, s11
    dd 0xbf870142    ; 035b4: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_3) | instid1(VALU_DEP_2)
    dd 0xcf41015d, 0x005f015e, 0x5e00605d    ; 035b8: v_dual_add_nc_u32 v93, v93, v95 :: v_dual_add_nc_u32 v94, v94, v96
    dd 0x980c80c1    ; 035c4: s_cselect_b32 s12, -1, 0
    dd 0xbf0c852b    ; 035c8: s_bitcmp0_b32 s43, 5
    dd 0xcf249080, 0x0c200080, 0x600c215f    ; 035cc: v_dual_cndmask_b32 v95, 0, v32, s12 :: v_dual_cndmask_b32 v96, 0, v33, s12
    dd 0xd6550059, 0x0566b75d    ; 035d8: v_add3_u32 v89, v93, v91, v89
    dd 0xd655005a, 0x056ab95e    ; 035e0: v_add3_u32 v90, v94, v92, v90
    dd 0x980d80c1    ; 035e8: s_cselect_b32 s13, -1, 0
    dd 0xbf0c842b    ; 035ec: s_bitcmp0_b32 s43, 4
    dd 0xcf249080, 0x0d1e0080, 0x5c0d1f5b    ; 035f0: v_dual_cndmask_b32 v91, 0, v30, s13 :: v_dual_cndmask_b32 v92, 0, v31, s13
    dd 0xd6550055, 0x0556af59    ; 035fc: v_add3_u32 v85, v89, v87, v85
    dd 0xd6550056, 0x055ab15a    ; 03604: v_add3_u32 v86, v90, v88, v86
    dd 0x980e80c1    ; 0360c: s_cselect_b32 s14, -1, 0
    dd 0xbf0c832b    ; 03610: s_bitcmp0_b32 s43, 3
    dd 0xcf249080, 0x0e1c0080, 0x580e1d57    ; 03614: v_dual_cndmask_b32 v87, 0, v28, s14 :: v_dual_cndmask_b32 v88, 0, v29, s14
    dd 0xd6550035, 0x04d69b55    ; 03620: v_add3_u32 v53, v85, v77, v53
    dd 0xd6550049, 0x0526a356    ; 03628: v_add3_u32 v73, v86, v81, v73
    dd 0x980f80c1    ; 03630: s_cselect_b32 s15, -1, 0
    dd 0xbf0c822b    ; 03634: s_bitcmp0_b32 s43, 2
    dd 0xcf249080, 0x0f1a0080, 0x510f1b4d    ; 03638: v_dual_cndmask_b32 v77, 0, v26, s15 :: v_dual_cndmask_b32 v81, 0, v27, s15
    dd 0x36aa6aff, 0x00ff00ff    ; 03644: v_and_b32_e32 v85, 0xff00ff, v53
    dd 0x326a6a88    ; 0364c: v_lshrrev_b32_e32 v53, 8, v53
    dd 0x36ac92ff, 0x00ff00ff    ; 03650: v_and_b32_e32 v86, 0xff00ff, v73
    dd 0x32929288    ; 03658: v_lshrrev_b32_e32 v73, 8, v73
    dd 0x981080c1    ; 0365c: s_cselect_b32 s16, -1, 0
    dd 0xbf0c812b    ; 03660: s_bitcmp0_b32 s43, 1
    dd 0xcf249080, 0x10180080, 0x5a101959    ; 03664: v_dual_cndmask_b32 v89, 0, v24, s16 :: v_dual_cndmask_b32 v90, 0, v25, s16
    dd 0x366a6aff, 0x00ff00ff    ; 03670: v_and_b32_e32 v53, 0xff00ff, v53
    dd 0x369292ff, 0x00ff00ff    ; 03678: v_and_b32_e32 v73, 0xff00ff, v73
    dd 0x981180c1    ; 03680: s_cselect_b32 s17, -1, 0
    dd 0xbf0c802b    ; 03684: s_bitcmp0_b32 s43, 0
    dd 0xcf249080, 0x11160080, 0x5e11175d    ; 03688: v_dual_cndmask_b32 v93, 0, v22, s17 :: v_dual_cndmask_b32 v94, 0, v23, s17
    dd 0x981280c1    ; 03694: s_cselect_b32 s18, -1, 0
    dd 0xbf0c8f23    ; 03698: s_bitcmp0_b32 s35, 15
    dd 0xcf249080, 0x12140080, 0x64121563    ; 0369c: v_dual_cndmask_b32 v99, 0, v20, s18 :: v_dual_cndmask_b32 v100, 0, v21, s18
    dd 0x981380c1    ; 036a8: s_cselect_b32 s19, -1, 0
    dd 0xbf0c8e23    ; 036ac: s_bitcmp0_b32 s35, 14
    dd 0xbf8700b1    ; 036b0: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_1)
    dd 0xcf41015d, 0x0063015e, 0x5e00645d    ; 036b4: v_dual_add_nc_u32 v93, v93, v99 :: v_dual_add_nc_u32 v94, v94, v100
    dd 0x981480c1    ; 036c0: s_cselect_b32 s20, -1, 0
    dd 0xbf0c8d23    ; 036c4: s_bitcmp0_b32 s35, 13
    dd 0xd655004d, 0x0536b35d    ; 036c8: v_add3_u32 v77, v93, v89, v77
    dd 0xbf870132    ; 036d0: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0xd6550051, 0x0546b55e    ; 036d4: v_add3_u32 v81, v94, v90, v81
    dd 0x981580c1    ; 036dc: s_cselect_b32 s21, -1, 0
    dd 0xbf0c8c23    ; 036e0: s_bitcmp0_b32 s35, 12
    dd 0xd655004d, 0x056eaf4d    ; 036e4: v_add3_u32 v77, v77, v87, v91
    dd 0xbf870132    ; 036ec: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0xd6550051, 0x0572b151    ; 036f0: v_add3_u32 v81, v81, v88, v92
    dd 0x981680c1    ; 036f8: s_cselect_b32 s22, -1, 0
    dd 0xbf0c8b23    ; 036fc: s_bitcmp0_b32 s35, 11
    dd 0xd655004d, 0x0586bf4d    ; 03700: v_add3_u32 v77, v77, v95, v97
    dd 0xbf870002    ; 03708: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd6550051, 0x058ac151    ; 0370c: v_add3_u32 v81, v81, v96, v98
    dd 0x981780c1    ; 03714: s_cselect_b32 s23, -1, 0
    dd 0xbf0c8a23    ; 03718: s_bitcmp0_b32 s35, 10
    dd 0xbfc00014    ; 0371c: s_wait_loadcnt 0x14
    dd 0xcf249080, 0x17100080, 0x58171157    ; 03720: v_dual_cndmask_b32 v87, 0, v16, s23 :: v_dual_cndmask_b32 v88, 0, v17, s23
    dd 0xbe9800ff, 0x00ff00ff    ; 0372c: s_mov_b32 s24, 0xff00ff
    dd 0xbf870009    ; 03734: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf252080, 0x17120018, 0x5a404d59    ; 03738: v_dual_cndmask_b32 v89, 0, v18, s23 :: v_dual_bitop2_b32 v90, s24, v77 bitop3:0x40
    dd 0x329a9a88    ; 03744: v_lshrrev_b32_e32 v77, 8, v77
    dd 0x36b6a2ff, 0x00ff00ff    ; 03748: v_and_b32_e32 v91, 0xff00ff, v81
    dd 0x32a2a288    ; 03750: v_lshrrev_b32_e32 v81, 8, v81
    dd 0x981780c1    ; 03754: s_cselect_b32 s23, -1, 0
    dd 0xbf0c8923    ; 03758: s_bitcmp0_b32 s35, 9
    dd 0xcf249080, 0x170c0080, 0x5d170d5c    ; 0375c: v_dual_cndmask_b32 v92, 0, v12, s23 :: v_dual_cndmask_b32 v93, 0, v13, s23
    dd 0xbe9800ff, 0x00ff00ff    ; 03768: s_mov_b32 s24, 0xff00ff
    dd 0xbf870009    ; 03770: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf252080, 0x170e0018, 0x4d404d5e    ; 03774: v_dual_cndmask_b32 v94, 0, v14, s23 :: v_dual_bitop2_b32 v77, s24, v77 bitop3:0x40
    dd 0x36a2a2ff, 0x00ff00ff    ; 03780: v_and_b32_e32 v81, 0xff00ff, v81
    dd 0x981780c1    ; 03788: s_cselect_b32 s23, -1, 0
    dd 0xbf0c8823    ; 0378c: s_bitcmp0_b32 s35, 8
    dd 0xcf249080, 0x17080080, 0x6017095f    ; 03790: v_dual_cndmask_b32 v95, 0, v8, s23 :: v_dual_cndmask_b32 v96, 0, v9, s23
    dd 0xd5010061, 0x005e1480    ; 0379c: v_cndmask_b32_e64 v97, 0, v10, s23
    dd 0x981780c1    ; 037a4: s_cselect_b32 s23, -1, 0
    dd 0xbf0c8f2b    ; 037a8: s_bitcmp0_b32 s43, 15
    dd 0xcf249080, 0x17040080, 0x63170562    ; 037ac: v_dual_cndmask_b32 v98, 0, v4, s23 :: v_dual_cndmask_b32 v99, 0, v5, s23
    dd 0xd5010064, 0x005e0c80    ; 037b8: v_cndmask_b32_e64 v100, 0, v6, s23
    dd 0x981780c1    ; 037c0: s_cselect_b32 s23, -1, 0
    dd 0xbf0c8e2b    ; 037c4: s_bitcmp0_b32 s43, 14
    dd 0xbf870112    ; 037c8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcf41015f, 0x00620160, 0x6000635f    ; 037cc: v_dual_add_nc_u32 v95, v95, v98 :: v_dual_add_nc_u32 v96, v96, v99
    dd 0x4ac2c961    ; 037d8: v_add_nc_u32_e32 v97, v97, v100
    dd 0x981880c1    ; 037dc: s_cselect_b32 s24, -1, 0
    dd 0xbf0c8d2b    ; 037e0: s_bitcmp0_b32 s43, 13
    dd 0xbf870002    ; 037e4: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd6550057, 0x055eb95f    ; 037e8: v_add3_u32 v87, v95, v92, v87
    dd 0xd6550058, 0x0562bb60    ; 037f0: v_add3_u32 v88, v96, v93, v88
    dd 0xd6550059, 0x0566bd61    ; 037f8: v_add3_u32 v89, v97, v94, v89
    dd 0x981980c1    ; 03800: s_cselect_b32 s25, -1, 0
    dd 0xbf0c8c2b    ; 03804: s_bitcmp0_b32 s43, 12
    dd 0x981a80c1    ; 03808: s_cselect_b32 s26, -1, 0
    dd 0xbf0c8b2b    ; 0380c: s_bitcmp0_b32 s43, 11
    dd 0x981b80c1    ; 03810: s_cselect_b32 s27, -1, 0
    dd 0xbf0c8a2b    ; 03814: s_bitcmp0_b32 s43, 10
    dd 0xcf249080, 0x1b100080, 0x5d1b115c    ; 03818: v_dual_cndmask_b32 v92, 0, v16, s27 :: v_dual_cndmask_b32 v93, 0, v17, s27
    dd 0xd501005e, 0x006e2480    ; 03824: v_cndmask_b32_e64 v94, 0, v18, s27
    dd 0x981b80c1    ; 0382c: s_cselect_b32 s27, -1, 0
    dd 0xbf0c892b    ; 03830: s_bitcmp0_b32 s43, 9
    dd 0xcf249080, 0x1b0c0080, 0x601b0d5f    ; 03834: v_dual_cndmask_b32 v95, 0, v12, s27 :: v_dual_cndmask_b32 v96, 0, v13, s27
    dd 0xd5010061, 0x006e1c80    ; 03840: v_cndmask_b32_e64 v97, 0, v14, s27
    dd 0x981b80c1    ; 03848: s_cselect_b32 s27, -1, 0
    dd 0xbf0c882b    ; 0384c: s_bitcmp0_b32 s43, 8
    dd 0xcf249080, 0x1b080080, 0x631b0962    ; 03850: v_dual_cndmask_b32 v98, 0, v8, s27 :: v_dual_cndmask_b32 v99, 0, v9, s27
    dd 0xd5010064, 0x006e1480    ; 0385c: v_cndmask_b32_e64 v100, 0, v10, s27
    dd 0x981b80c1    ; 03864: s_cselect_b32 s27, -1, 0
    dd 0xbf0c9723    ; 03868: s_bitcmp0_b32 s35, 23
    dd 0xcf249080, 0x1b040080, 0x661b0565    ; 0386c: v_dual_cndmask_b32 v101, 0, v4, s27 :: v_dual_cndmask_b32 v102, 0, v5, s27
    dd 0xd5010067, 0x006e0c80    ; 03878: v_cndmask_b32_e64 v103, 0, v6, s27
    dd 0x981b80c1    ; 03880: s_cselect_b32 s27, -1, 0
    dd 0xbf0c9623    ; 03884: s_bitcmp0_b32 s35, 22
    dd 0xbf870112    ; 03888: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcf410162, 0x00650163, 0x63006662    ; 0388c: v_dual_add_nc_u32 v98, v98, v101 :: v_dual_add_nc_u32 v99, v99, v102
    dd 0x4ac8cf64    ; 03898: v_add_nc_u32_e32 v100, v100, v103
    dd 0x981c80c1    ; 0389c: s_cselect_b32 s28, -1, 0
    dd 0xbf0c9523    ; 038a0: s_bitcmp0_b32 s35, 21
    dd 0xbf870002    ; 038a4: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd655005c, 0x0572bf62    ; 038a8: v_add3_u32 v92, v98, v95, v92
    dd 0xd655005d, 0x0576c163    ; 038b0: v_add3_u32 v93, v99, v96, v93
    dd 0xd655005e, 0x057ac364    ; 038b8: v_add3_u32 v94, v100, v97, v94
    dd 0x981d80c1    ; 038c0: s_cselect_b32 s29, -1, 0
    dd 0xbf0c9423    ; 038c4: s_bitcmp0_b32 s35, 20
    dd 0x981e80c1    ; 038c8: s_cselect_b32 s30, -1, 0
    dd 0xbf0c9323    ; 038cc: s_bitcmp0_b32 s35, 19
    dd 0x981f80c1    ; 038d0: s_cselect_b32 s31, -1, 0
    dd 0xbf0c9223    ; 038d4: s_bitcmp0_b32 s35, 18
    dd 0x982180c1    ; 038d8: s_cselect_b32 s33, -1, 0
    dd 0xbf0c9123    ; 038dc: s_bitcmp0_b32 s35, 17
    dd 0x982280c1    ; 038e0: s_cselect_b32 s34, -1, 0
    dd 0xbf0c9023    ; 038e4: s_bitcmp0_b32 s35, 16
    dd 0x982380c1    ; 038e8: s_cselect_b32 s35, -1, 0
    dd 0xbf0c972b    ; 038ec: s_bitcmp0_b32 s43, 23
    dd 0x982480c1    ; 038f0: s_cselect_b32 s36, -1, 0
    dd 0xbf0c962b    ; 038f4: s_bitcmp0_b32 s43, 22
    dd 0x982580c1    ; 038f8: s_cselect_b32 s37, -1, 0
    dd 0xbf0c952b    ; 038fc: s_bitcmp0_b32 s43, 21
    dd 0x982680c1    ; 03900: s_cselect_b32 s38, -1, 0
    dd 0xbf0c942b    ; 03904: s_bitcmp0_b32 s43, 20
    dd 0x982780c1    ; 03908: s_cselect_b32 s39, -1, 0
    dd 0xbf0c932b    ; 0390c: s_bitcmp0_b32 s43, 19
    dd 0x982880c1    ; 03910: s_cselect_b32 s40, -1, 0
    dd 0xbf0c922b    ; 03914: s_bitcmp0_b32 s43, 18
    dd 0x982980c1    ; 03918: s_cselect_b32 s41, -1, 0
    dd 0xbf0c912b    ; 0391c: s_bitcmp0_b32 s43, 17
    dd 0x982a80c1    ; 03920: s_cselect_b32 s42, -1, 0
    dd 0xbf0c902b    ; 03924: s_bitcmp0_b32 s43, 16
    dd 0x982b80c1    ; 03928: s_cselect_b32 s43, -1, 0
    dd 0xbfc00013    ; 0392c: s_wait_loadcnt 0x13
    dd 0xd501005f, 0x005a4c80    ; 03930: v_cndmask_b32_e64 v95, 0, v38, s22
    dd 0xbfc00012    ; 03938: s_wait_loadcnt 0x12
    dd 0xd5010060, 0x00565480    ; 0393c: v_cndmask_b32_e64 v96, 0, v42, s21
    dd 0xbfc00011    ; 03944: s_wait_loadcnt 0x11
    dd 0xd5010061, 0x00525c80    ; 03948: v_cndmask_b32_e64 v97, 0, v46, s20
    dd 0xbfc00010    ; 03950: s_wait_loadcnt 0x10
    dd 0xcf249080, 0x13320080, 0x32173262    ; 03954: v_dual_cndmask_b32 v98, 0, v50, s19 :: v_dual_cndmask_b32 v50, 0, v50, s23
    dd 0xd501002e, 0x00625c80    ; 03960: v_cndmask_b32_e64 v46, 0, v46, s24
    dd 0xd501002a, 0x00665480    ; 03968: v_cndmask_b32_e64 v42, 0, v42, s25
    dd 0xd5010026, 0x006a4c80    ; 03970: v_cndmask_b32_e64 v38, 0, v38, s26
    dd 0xbfc0000b    ; 03978: s_wait_loadcnt 0xb
    dd 0xd5010063, 0x007a8c80    ; 0397c: v_cndmask_b32_e64 v99, 0, v70, s30
    dd 0xbfc0000a    ; 03984: s_wait_loadcnt 0xa
    dd 0xd5010064, 0x00769480    ; 03988: v_cndmask_b32_e64 v100, 0, v74, s29
    dd 0xbfc00009    ; 03990: s_wait_loadcnt 0x9
    dd 0xd5010065, 0x00729c80    ; 03994: v_cndmask_b32_e64 v101, 0, v78, s28
    dd 0xbfc00007    ; 0399c: s_wait_loadcnt 0x7
    dd 0xcf249080, 0x1b520080, 0x67030366    ; 039a0: v_dual_cndmask_b32 v102, 0, v82, s27 :: v_dual_cndmask_b32 v103, 0, v3, s3
    dd 0xbfc00006    ; 039ac: s_wait_loadcnt 0x6
    dd 0xd5010068, 0x00120e80    ; 039b0: v_cndmask_b32_e64 v104, 0, v7, s4
    dd 0xbfc00005    ; 039b8: s_wait_loadcnt 0x5
    dd 0xd5010069, 0x00161680    ; 039bc: v_cndmask_b32_e64 v105, 0, v11, s5
    dd 0xbfc00003    ; 039c4: s_wait_loadcnt 0x3
    dd 0xcf249080, 0x06130080, 0x6b07296a    ; 039c8: v_dual_cndmask_b32 v106, 0, v19, s6 :: v_dual_cndmask_b32 v107, 0, v41, s7
    dd 0xbfc00002    ; 039d4: s_wait_loadcnt 0x2
    dd 0xd501006c, 0x00225a80    ; 039d8: v_cndmask_b32_e64 v108, 0, v45, s8
    dd 0xbfc00001    ; 039e0: s_wait_loadcnt 0x1
    dd 0xcf249080, 0x09310080, 0x030b036d    ; 039e4: v_dual_cndmask_b32 v109, 0, v49, s9 :: v_dual_cndmask_b32 v3, 0, v3, s11
    dd 0xbfc00000    ; 039f0: s_wait_loadcnt 0x0
    dd 0xcf249080, 0x0c070080, 0x6e0a3907    ; 039f4: v_dual_cndmask_b32 v7, 0, v7, s12 :: v_dual_cndmask_b32 v110, 0, v57, s10
    dd 0xd501000b, 0x00361680    ; 03a00: v_cndmask_b32_e64 v11, 0, v11, s13
    dd 0xcf249080, 0x0e130080, 0x290f2913    ; 03a08: v_dual_cndmask_b32 v19, 0, v19, s14 :: v_dual_cndmask_b32 v41, 0, v41, s15
    dd 0xd501002d, 0x00425a80    ; 03a14: v_cndmask_b32_e64 v45, 0, v45, s16
    dd 0xd5010031, 0x00466280    ; 03a1c: v_cndmask_b32_e64 v49, 0, v49, s17
    dd 0xcf249080, 0x12390080, 0x6f1f4239    ; 03a24: v_dual_cndmask_b32 v57, 0, v57, s18 :: v_dual_cndmask_b32 v111, 0, v66, s31
    dd 0xd5010070, 0x00867c80    ; 03a30: v_cndmask_b32_e64 v112, 0, v62, s33
    dd 0xd5010071, 0x008a7480    ; 03a38: v_cndmask_b32_e64 v113, 0, v58, s34
    dd 0xd5010072, 0x008e6c80    ; 03a40: v_cndmask_b32_e64 v114, 0, v54, s35
    dd 0xd5010052, 0x0092a480    ; 03a48: v_cndmask_b32_e64 v82, 0, v82, s36
    dd 0xd501004e, 0x00969c80    ; 03a50: v_cndmask_b32_e64 v78, 0, v78, s37
    dd 0xd501004a, 0x009a9480    ; 03a58: v_cndmask_b32_e64 v74, 0, v74, s38
    dd 0xd5010046, 0x009e8c80    ; 03a60: v_cndmask_b32_e64 v70, 0, v70, s39
    dd 0xd5010042, 0x00a28480    ; 03a68: v_cndmask_b32_e64 v66, 0, v66, s40
    dd 0xd501003e, 0x00a67c80    ; 03a70: v_cndmask_b32_e64 v62, 0, v62, s41
    dd 0xd501003a, 0x00aa7480    ; 03a78: v_cndmask_b32_e64 v58, 0, v58, s42
    dd 0xcf249080, 0x2b360080, 0x73133336    ; 03a80: v_dual_cndmask_b32 v54, 0, v54, s43 :: v_dual_cndmask_b32 v115, 0, v51, s19
    dd 0xd5010074, 0x00525e80    ; 03a8c: v_cndmask_b32_e64 v116, 0, v47, s20
    dd 0xd5010075, 0x00565680    ; 03a94: v_cndmask_b32_e64 v117, 0, v43, s21
    dd 0xd5010076, 0x005a4e80    ; 03a9c: v_cndmask_b32_e64 v118, 0, v39, s22
    dd 0xd5010033, 0x005e6680    ; 03aa4: v_cndmask_b32_e64 v51, 0, v51, s23
    dd 0xd501002f, 0x00625e80    ; 03aac: v_cndmask_b32_e64 v47, 0, v47, s24
    dd 0xd501002b, 0x00665680    ; 03ab4: v_cndmask_b32_e64 v43, 0, v43, s25
    dd 0xd5010027, 0x006a4e80    ; 03abc: v_cndmask_b32_e64 v39, 0, v39, s26
    dd 0xd5010077, 0x006ea680    ; 03ac4: v_cndmask_b32_e64 v119, 0, v83, s27
    dd 0xd5010078, 0x00729e80    ; 03acc: v_cndmask_b32_e64 v120, 0, v79, s28
    dd 0xd5010079, 0x00769680    ; 03ad4: v_cndmask_b32_e64 v121, 0, v75, s29
    dd 0xd501007a, 0x007a8e80    ; 03adc: v_cndmask_b32_e64 v122, 0, v71, s30
    dd 0xd501007b, 0x007e8680    ; 03ae4: v_cndmask_b32_e64 v123, 0, v67, s31
    dd 0xd501007c, 0x00867e80    ; 03aec: v_cndmask_b32_e64 v124, 0, v63, s33
    dd 0xd501007d, 0x008a7680    ; 03af4: v_cndmask_b32_e64 v125, 0, v59, s34
    dd 0xd501007e, 0x008e6e80    ; 03afc: v_cndmask_b32_e64 v126, 0, v55, s35
    dd 0xd5010053, 0x0092a680    ; 03b04: v_cndmask_b32_e64 v83, 0, v83, s36
    dd 0xd501004f, 0x00969e80    ; 03b0c: v_cndmask_b32_e64 v79, 0, v79, s37
    dd 0xd501004b, 0x009a9680    ; 03b14: v_cndmask_b32_e64 v75, 0, v75, s38
    dd 0xd5010047, 0x009e8e80    ; 03b1c: v_cndmask_b32_e64 v71, 0, v71, s39
    dd 0xd5010043, 0x00a28680    ; 03b24: v_cndmask_b32_e64 v67, 0, v67, s40
    dd 0xd501003f, 0x00a67e80    ; 03b2c: v_cndmask_b32_e64 v63, 0, v63, s41
    dd 0xd501003b, 0x00aa7680    ; 03b34: v_cndmask_b32_e64 v59, 0, v59, s42
    dd 0xcf249080, 0x2b370080, 0x7f133437    ; 03b3c: v_dual_cndmask_b32 v55, 0, v55, s43 :: v_dual_cndmask_b32 v127, 0, v52, s19
    dd 0xd5010080, 0x00526080    ; 03b48: v_cndmask_b32_e64 v128, 0, v48, s20
    dd 0xd5010081, 0x00565880    ; 03b50: v_cndmask_b32_e64 v129, 0, v44, s21
    dd 0xd5010082, 0x005a5080    ; 03b58: v_cndmask_b32_e64 v130, 0, v40, s22
    dd 0xd5010034, 0x005e6880    ; 03b60: v_cndmask_b32_e64 v52, 0, v52, s23
    dd 0xd5010030, 0x00626080    ; 03b68: v_cndmask_b32_e64 v48, 0, v48, s24
    dd 0xd501002c, 0x00665880    ; 03b70: v_cndmask_b32_e64 v44, 0, v44, s25
    dd 0xd5010028, 0x006a5080    ; 03b78: v_cndmask_b32_e64 v40, 0, v40, s26
    dd 0xd5010083, 0x006ea880    ; 03b80: v_cndmask_b32_e64 v131, 0, v84, s27
    dd 0xd5010084, 0x0072a080    ; 03b88: v_cndmask_b32_e64 v132, 0, v80, s28
    dd 0xd5010085, 0x00769880    ; 03b90: v_cndmask_b32_e64 v133, 0, v76, s29
    dd 0xd5010086, 0x007a9080    ; 03b98: v_cndmask_b32_e64 v134, 0, v72, s30
    dd 0xd5010087, 0x007e8880    ; 03ba0: v_cndmask_b32_e64 v135, 0, v68, s31
    dd 0xd5010088, 0x00868080    ; 03ba8: v_cndmask_b32_e64 v136, 0, v64, s33
    dd 0xd5010089, 0x008a7880    ; 03bb0: v_cndmask_b32_e64 v137, 0, v60, s34
    dd 0xd501008a, 0x008e7080    ; 03bb8: v_cndmask_b32_e64 v138, 0, v56, s35
    dd 0xd5010054, 0x0092a880    ; 03bc0: v_cndmask_b32_e64 v84, 0, v84, s36
    dd 0xd5010050, 0x0096a080    ; 03bc8: v_cndmask_b32_e64 v80, 0, v80, s37
    dd 0xd501004c, 0x009a9880    ; 03bd0: v_cndmask_b32_e64 v76, 0, v76, s38
    dd 0xd5010048, 0x009e9080    ; 03bd8: v_cndmask_b32_e64 v72, 0, v72, s39
    dd 0xd5010044, 0x00a28880    ; 03be0: v_cndmask_b32_e64 v68, 0, v68, s40
    dd 0xd5010040, 0x00a68080    ; 03be8: v_cndmask_b32_e64 v64, 0, v64, s41
    dd 0xd501003c, 0x00aa7880    ; 03bf0: v_cndmask_b32_e64 v60, 0, v60, s42
    dd 0xcf250080, 0x2b380168, 0x67006738    ; 03bf8: v_dual_cndmask_b32 v56, 0, v56, s43 :: v_dual_add_nc_u32 v103, v104, v103
    dd 0x4a060707    ; 03c04: v_add_nc_u32_e32 v3, v7, v3
    dd 0xd6550007, 0x0582bf57    ; 03c08: v_add3_u32 v7, v87, v95, v96
    dd 0xd6550026, 0x04aa4d5c    ; 03c10: v_add3_u32 v38, v92, v38, v42
    dd 0x4a54e571    ; 03c18: v_add_nc_u32_e32 v42, v113, v114
    dd 0x4a6c6d3a    ; 03c1c: v_add_nc_u32_e32 v54, v58, v54
    dd 0xd655003a, 0x05d6ed58    ; 03c20: v_add3_u32 v58, v88, v118, v117
    dd 0xd6550027, 0x04ae4f5d    ; 03c28: v_add3_u32 v39, v93, v39, v43
    dd 0xcf41017d, 0x007e013b, 0x3700372b    ; 03c30: v_dual_add_nc_u32 v43, v125, v126 :: v_dual_add_nc_u32 v55, v59, v55
    dd 0xd655003b, 0x06070559    ; 03c3c: v_add3_u32 v59, v89, v130, v129
    dd 0xd6550028, 0x04b2515e    ; 03c44: v_add3_u32 v40, v94, v40, v44
    dd 0xcf410189, 0x008a013c, 0x3800382c    ; 03c4c: v_dual_add_nc_u32 v44, v137, v138 :: v_dual_add_nc_u32 v56, v60, v56
    dd 0xd655003c, 0x05aad367    ; 03c58: v_add3_u32 v60, v103, v105, v106
    dd 0xd6550003, 0x044e1703    ; 03c60: v_add3_u32 v3, v3, v11, v19
    dd 0xd6550007, 0x058ac307    ; 03c68: v_add3_u32 v7, v7, v97, v98
    dd 0xd655000b, 0x04ca5d26    ; 03c70: v_add3_u32 v11, v38, v46, v50
    dd 0xd6550013, 0x05bee12a    ; 03c78: v_add3_u32 v19, v42, v112, v111
    dd 0xd6550026, 0x050a7d36    ; 03c80: v_add3_u32 v38, v54, v62, v66
    dd 0xd655002a, 0x05cee93a    ; 03c88: v_add3_u32 v42, v58, v116, v115
    dd 0xd6550027, 0x04ce5f27    ; 03c90: v_add3_u32 v39, v39, v47, v51
    dd 0xd655002b, 0x05eef92b    ; 03c98: v_add3_u32 v43, v43, v124, v123
    dd 0xd655002e, 0x050e7f37    ; 03ca0: v_add3_u32 v46, v55, v63, v67
    dd 0xd655002f, 0x05ff013b    ; 03ca8: v_add3_u32 v47, v59, v128, v127
    dd 0xd6550028, 0x04d26128    ; 03cb0: v_add3_u32 v40, v40, v48, v52
    dd 0xd655002c, 0x061f112c    ; 03cb8: v_add3_u32 v44, v44, v136, v135
    dd 0xd6550030, 0x05128138    ; 03cc0: v_add3_u32 v48, v56, v64, v68
    dd 0xd6550032, 0x05b2d73c    ; 03cc8: v_add3_u32 v50, v60, v107, v108
    dd 0xd6550003, 0x04b65303    ; 03cd0: v_add3_u32 v3, v3, v41, v45
    dd 0x365216ff, 0x00ff00ff    ; 03cd8: v_and_b32_e32 v41, 0xff00ff, v11
    dd 0x32161688    ; 03ce0: v_lshrrev_b32_e32 v11, 8, v11
    dd 0x365a0eff, 0x00ff00ff    ; 03ce4: v_and_b32_e32 v45, 0xff00ff, v7
    dd 0x320e0e88    ; 03cec: v_lshrrev_b32_e32 v7, 8, v7
    dd 0xd6550013, 0x0592c713    ; 03cf0: v_add3_u32 v19, v19, v99, v100
    dd 0xd6550026, 0x052a8d26    ; 03cf8: v_add3_u32 v38, v38, v70, v74
    dd 0x36664eff, 0x00ff00ff    ; 03d00: v_and_b32_e32 v51, 0xff00ff, v39
    dd 0xbe8300ff, 0x00ff00ff    ; 03d08: s_mov_b32 s3, 0xff00ff
    dd 0xbf870009    ; 03d10: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf552088, 0x00270003, 0x34402a27    ; 03d14: v_dual_lshrrev_b32 v39, 8, v39 :: v_dual_bitop2_b32 v52, s3, v42 bitop3:0x40
    dd 0x32545488    ; 03d20: v_lshrrev_b32_e32 v42, 8, v42
    dd 0xd655002b, 0x05e6f52b    ; 03d24: v_add3_u32 v43, v43, v122, v121
    dd 0xd655002e, 0x052e8f2e    ; 03d2c: v_add3_u32 v46, v46, v71, v75
    dd 0x366c50ff, 0x00ff00ff    ; 03d34: v_and_b32_e32 v54, 0xff00ff, v40
    dd 0xbe8300ff, 0x00ff00ff    ; 03d3c: s_mov_b32 s3, 0xff00ff
    dd 0xbf870009    ; 03d44: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf552088, 0x00280003, 0x37402f28    ; 03d48: v_dual_lshrrev_b32 v40, 8, v40 :: v_dual_bitop2_b32 v55, s3, v47 bitop3:0x40
    dd 0x325e5e88    ; 03d54: v_lshrrev_b32_e32 v47, 8, v47
    dd 0xd655002c, 0x06170d2c    ; 03d58: v_add3_u32 v44, v44, v134, v133
    dd 0xd6550030, 0x05329130    ; 03d60: v_add3_u32 v48, v48, v72, v76
    dd 0xd6550032, 0x05badb32    ; 03d68: v_add3_u32 v50, v50, v109, v110
    dd 0xd6550003, 0x04e66303    ; 03d70: v_add3_u32 v3, v3, v49, v57
    dd 0x361616ff, 0x00ff00ff    ; 03d78: v_and_b32_e32 v11, 0xff00ff, v11
    dd 0x360e0eff, 0x00ff00ff    ; 03d80: v_and_b32_e32 v7, 0xff00ff, v7
    dd 0xd6550013, 0x059acb13    ; 03d88: v_add3_u32 v19, v19, v101, v102
    dd 0xd6550026, 0x054a9d26    ; 03d90: v_add3_u32 v38, v38, v78, v82
    dd 0x364e4eff, 0x00ff00ff    ; 03d98: v_and_b32_e32 v39, 0xff00ff, v39
    dd 0x365454ff, 0x00ff00ff    ; 03da0: v_and_b32_e32 v42, 0xff00ff, v42
    dd 0xd655002b, 0x05def12b    ; 03da8: v_add3_u32 v43, v43, v120, v119
    dd 0xd655002e, 0x054e9f2e    ; 03db0: v_add3_u32 v46, v46, v79, v83
    dd 0x365050ff, 0x00ff00ff    ; 03db8: v_and_b32_e32 v40, 0xff00ff, v40
    dd 0x365e5eff, 0x00ff00ff    ; 03dc0: v_and_b32_e32 v47, 0xff00ff, v47
    dd 0xd655002c, 0x060f092c    ; 03dc8: v_add3_u32 v44, v44, v132, v131
    dd 0xd6550030, 0x0552a130    ; 03dd0: v_add3_u32 v48, v48, v80, v84
    dd 0x366206ff, 0x00ff00ff    ; 03dd8: v_and_b32_e32 v49, 0xff00ff, v3
    dd 0xbe8300ff, 0x00ff00ff    ; 03de0: s_mov_b32 s3, 0xff00ff
    dd 0xbf8704c9    ; 03de8: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_3) | instid1(SALU_CYCLE_1)
    dd 0xcf552088, 0x00030003, 0x38403203    ; 03dec: v_dual_lshrrev_b32 v3, 8, v3 :: v_dual_bitop2_b32 v56, s3, v50 bitop3:0x40
    dd 0x32646488    ; 03df8: v_lshrrev_b32_e32 v50, 8, v50
    dd 0x36724cff, 0x00ff00ff    ; 03dfc: v_and_b32_e32 v57, 0xff00ff, v38
    dd 0xbe8300ff, 0x00ff00ff    ; 03e04: s_mov_b32 s3, 0xff00ff
    dd 0xcf552088, 0x00260003, 0x3a401326    ; 03e0c: v_dual_lshrrev_b32 v38, 8, v38 :: v_dual_bitop2_b32 v58, s3, v19 bitop3:0x40
    dd 0xbe8300ff, 0x00ff00ff    ; 03e18: s_mov_b32 s3, 0xff00ff
    dd 0xbf8704a9    ; 03e20: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf552088, 0x00130003, 0x3b402e13    ; 03e24: v_dual_lshrrev_b32 v19, 8, v19 :: v_dual_bitop2_b32 v59, s3, v46 bitop3:0x40
    dd 0xbe8300ff, 0x00ff00ff    ; 03e30: s_mov_b32 s3, 0xff00ff
    dd 0xcf552088, 0x002e0003, 0x3c402b2e    ; 03e38: v_dual_lshrrev_b32 v46, 8, v46 :: v_dual_bitop2_b32 v60, s3, v43 bitop3:0x40
    dd 0xbe8300ff, 0x00ff00ff    ; 03e44: s_mov_b32 s3, 0xff00ff
    dd 0xbf8704c9    ; 03e4c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_3) | instid1(SALU_CYCLE_1)
    dd 0xcf552088, 0x002b0003, 0x3e40302b    ; 03e50: v_dual_lshrrev_b32 v43, 8, v43 :: v_dual_bitop2_b32 v62, s3, v48 bitop3:0x40
    dd 0x32606088    ; 03e5c: v_lshrrev_b32_e32 v48, 8, v48
    dd 0x367e58ff, 0x00ff00ff    ; 03e60: v_and_b32_e32 v63, 0xff00ff, v44
    dd 0xbe8300ff, 0x00ff00ff    ; 03e68: s_mov_b32 s3, 0xff00ff
    dd 0xcf552088, 0x002c0003, 0x0340032c    ; 03e70: v_dual_lshrrev_b32 v44, 8, v44 :: v_dual_bitop2_b32 v3, s3, v3 bitop3:0x40
    dd 0x366464ff, 0x00ff00ff    ; 03e7c: v_and_b32_e32 v50, 0xff00ff, v50
    dd 0xd6550029, 0x04c65339    ; 03e84: v_add3_u32 v41, v57, v41, v49
    dd 0x364c4cff, 0x00ff00ff    ; 03e8c: v_and_b32_e32 v38, 0xff00ff, v38
    dd 0xd655002d, 0x04e25b3a    ; 03e94: v_add3_u32 v45, v58, v45, v56
    dd 0x362626ff, 0x00ff00ff    ; 03e9c: v_and_b32_e32 v19, 0xff00ff, v19
    dd 0xd6550031, 0x04eeb533    ; 03ea4: v_add3_u32 v49, v51, v90, v59
    dd 0x365c5cff, 0x00ff00ff    ; 03eac: v_and_b32_e32 v46, 0xff00ff, v46
    dd 0xd6550033, 0x04f2ab34    ; 03eb4: v_add3_u32 v51, v52, v85, v60
    dd 0x365656ff, 0x00ff00ff    ; 03ebc: v_and_b32_e32 v43, 0xff00ff, v43
    dd 0xd6550034, 0x04fab736    ; 03ec4: v_add3_u32 v52, v54, v91, v62
    dd 0x366060ff, 0x00ff00ff    ; 03ecc: v_and_b32_e32 v48, 0xff00ff, v48
    dd 0xd6550036, 0x04fead37    ; 03ed4: v_add3_u32 v54, v55, v86, v63
    dd 0x365858ff, 0x00ff00ff    ; 03edc: v_and_b32_e32 v44, 0xff00ff, v44
    dd 0xd6550003, 0x040e1726    ; 03ee4: v_add3_u32 v3, v38, v11, v3
    dd 0xd6550007, 0x04ca0f13    ; 03eec: v_add3_u32 v7, v19, v7, v50
    dd 0xd655000b, 0x04ba9b27    ; 03ef4: v_add3_u32 v11, v39, v77, v46
    dd 0xd6550013, 0x04ae6b2a    ; 03efc: v_add3_u32 v19, v42, v53, v43
    dd 0xd6550027, 0x04c2a328    ; 03f04: v_add3_u32 v39, v40, v81, v48
    dd 0xd655002b, 0x04b2932f    ; 03f0c: v_add3_u32 v43, v47, v73, v44
    dd 0xbe8300ff, 0x000003ff    ; 03f14: s_mov_b32 s3, 0x3ff
    dd 0xbf8704a9    ; 03f1c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf552090, 0x00290003, 0x26402928    ; 03f20: v_dual_lshrrev_b32 v40, 16, v41 :: v_dual_bitop2_b32 v38, s3, v41 bitop3:0x40
    dd 0xbe8300ff, 0x000003ff    ; 03f2c: s_mov_b32 s3, 0x3ff
    dd 0xcf552090, 0x00310003, 0x2a40312c    ; 03f34: v_dual_lshrrev_b32 v44, 16, v49 :: v_dual_bitop2_b32 v42, s3, v49 bitop3:0x40
    dd 0xbe8300ff, 0x000003ff    ; 03f40: s_mov_b32 s3, 0x3ff
    dd 0xbf8704b9    ; 03f48: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf552090, 0x00340003, 0x2e40342f    ; 03f4c: v_dual_lshrrev_b32 v47, 16, v52 :: v_dual_bitop2_b32 v46, s3, v52 bitop3:0x40
    dd 0x36605aff, 0x000003ff    ; 03f58: v_and_b32_e32 v48, 0x3ff, v45
    dd 0xbe8300ff, 0x000003ff    ; 03f60: s_mov_b32 s3, 0x3ff
    dd 0xcf552090, 0x002d0003, 0x3240332d    ; 03f68: v_dual_lshrrev_b32 v45, 16, v45 :: v_dual_bitop2_b32 v50, s3, v51 bitop3:0x40
    dd 0xbe8300ff, 0x000003ff    ; 03f74: s_mov_b32 s3, 0x3ff
    dd 0xbf8704b9    ; 03f7c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf552090, 0x00330003, 0x35403633    ; 03f80: v_dual_lshrrev_b32 v51, 16, v51 :: v_dual_bitop2_b32 v53, s3, v54 bitop3:0x40
    dd 0x326c6c90    ; 03f8c: v_lshrrev_b32_e32 v54, 16, v54
    dd 0xbe8300ff, 0x000003ff    ; 03f90: s_mov_b32 s3, 0x3ff
    dd 0xcf41208f, 0x00260003, 0x38400337    ; 03f98: v_dual_add_nc_u32 v55, 15, v38 :: v_dual_bitop2_b32 v56, s3, v3 bitop3:0x40
    dd 0xcf41508f, 0x00280090, 0x3a000339    ; 03fa4: v_dual_add_nc_u32 v57, 15, v40 :: v_dual_lshrrev_b32 v58, 16, v3
    dd 0xbe8300ff, 0x000003ff    ; 03fb0: s_mov_b32 s3, 0x3ff
    dd 0xbf8704b9    ; 03fb8: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf41208f, 0x002a0003, 0x3c400b3b    ; 03fbc: v_dual_add_nc_u32 v59, 15, v42 :: v_dual_bitop2_b32 v60, s3, v11 bitop3:0x40
    dd 0xcf41508f, 0x002c0090, 0x3f000b3e    ; 03fc8: v_dual_add_nc_u32 v62, 15, v44 :: v_dual_lshrrev_b32 v63, 16, v11
    dd 0xbe8300ff, 0x000003ff    ; 03fd4: s_mov_b32 s3, 0x3ff
    dd 0xcf41208f, 0x002e0003, 0x42402740    ; 03fdc: v_dual_add_nc_u32 v64, 15, v46 :: v_dual_bitop2_b32 v66, s3, v39 bitop3:0x40
    dd 0x4a5e5e8f    ; 03fe8: v_add_nc_u32_e32 v47, 15, v47
    dd 0x32864e90    ; 03fec: v_lshrrev_b32_e32 v67, 16, v39
    dd 0xd6560026, 0x04c12129    ; 03ff0: v_lshl_or_b32 v38, v41, 16, v48
    dd 0x36880eff, 0x000003ff    ; 03ff8: v_and_b32_e32 v68, 0x3ff, v7
    dd 0xd6570028, 0x04b5ff29, 0x03ff0000    ; 04000: v_and_or_b32 v40, v41, 0x3ff0000, v45
    dd 0x320e0e90    ; 0400c: v_lshrrev_b32_e32 v7, 16, v7
    dd 0xd656002a, 0x04c92131    ; 04010: v_lshl_or_b32 v42, v49, 16, v50
    dd 0x365226ff, 0x000003ff    ; 04018: v_and_b32_e32 v41, 0x3ff, v19
    dd 0xd657002c, 0x04cdff31, 0x03ff0000    ; 04020: v_and_or_b32 v44, v49, 0x3ff0000, v51
    dd 0x32262690    ; 0402c: v_lshrrev_b32_e32 v19, 16, v19
    dd 0xd656002e, 0x04d52134    ; 04030: v_lshl_or_b32 v46, v52, 16, v53
    dd 0x365a56ff, 0x000003ff    ; 04038: v_and_b32_e32 v45, 0x3ff, v43
    dd 0xd6570030, 0x04d9ff34, 0x03ff0000    ; 04040: v_and_or_b32 v48, v52, 0x3ff0000, v54
    dd 0x32565690    ; 0404c: v_lshrrev_b32_e32 v43, 16, v43
    dd 0xcf550084, 0x0037008f, 0x33003831    ; 04050: v_dual_lshrrev_b32 v49, 4, v55 :: v_dual_add_nc_u32 v51, 15, v56
    dd 0xcf550084, 0x0039008f, 0x37003a35    ; 0405c: v_dual_lshrrev_b32 v53, 4, v57 :: v_dual_add_nc_u32 v55, 15, v58
    dd 0xcf550084, 0x003b008f, 0x3b003c39    ; 04068: v_dual_lshrrev_b32 v57, 4, v59 :: v_dual_add_nc_u32 v59, 15, v60
    dd 0xcf550084, 0x003e008f, 0x3f003f3e    ; 04074: v_dual_lshrrev_b32 v62, 4, v62 :: v_dual_add_nc_u32 v63, 15, v63
    dd 0xcf550084, 0x0040008f, 0x42004240    ; 04080: v_dual_lshrrev_b32 v64, 4, v64 :: v_dual_add_nc_u32 v66, 15, v66
    dd 0x328c5e84    ; 0408c: v_lshrrev_b32_e32 v70, 4, v47
    dd 0x4a5e868f    ; 04090: v_add_nc_u32_e32 v47, 15, v67
    dd 0xd6560032, 0x05112103    ; 04094: v_lshl_or_b32 v50, v3, 16, v68
    dd 0xd6570034, 0x041dff03, 0x03ff0000    ; 0409c: v_and_or_b32 v52, v3, 0x3ff0000, v7
    dd 0xd6560036, 0x04a5210b    ; 040a8: v_lshl_or_b32 v54, v11, 16, v41
    dd 0xd6570038, 0x044dff0b, 0x03ff0000    ; 040b0: v_and_or_b32 v56, v11, 0x3ff0000, v19
    dd 0xd656003a, 0x04b52127    ; 040bc: v_lshl_or_b32 v58, v39, 16, v45
    dd 0xd657003c, 0x04adff27, 0x03ff0000    ; 040c4: v_and_or_b32 v60, v39, 0x3ff0000, v43
    dd 0x32066684    ; 040d0: v_lshrrev_b32_e32 v3, 4, v51
    dd 0x320e6e84    ; 040d4: v_lshrrev_b32_e32 v7, 4, v55
    dd 0x32167684    ; 040d8: v_lshrrev_b32_e32 v11, 4, v59
    dd 0xcf555084, 0x003f0084, 0x27004213    ; 040dc: v_dual_lshrrev_b32 v19, 4, v63 :: v_dual_lshrrev_b32 v39, 4, v66
    dd 0xbf870094    ; 040e8: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf550084, 0x002f0103, 0x03003129    ; 040ec: v_dual_lshrrev_b32 v41, 4, v47 :: v_dual_add_nc_u32 v3, v3, v49
    dd 0x4a566b03    ; 040f8: v_add_nc_u32_e32 v43, v3, v53
    dd 0xbf870091    ; 040fc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a0e0f2b    ; 04100: v_add_nc_u32_e32 v7, v43, v7
    dd 0x4a5a7307    ; 04104: v_add_nc_u32_e32 v45, v7, v57
    dd 0xbf870091    ; 04108: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a16172d    ; 0410c: v_add_nc_u32_e32 v11, v45, v11
    dd 0x4a5e7d0b    ; 04110: v_add_nc_u32_e32 v47, v11, v62
    dd 0xbf870091    ; 04114: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a26272f    ; 04118: v_add_nc_u32_e32 v19, v47, v19
    dd 0x4a768113    ; 0411c: v_add_nc_u32_e32 v59, v19, v64
    dd 0xbf870091    ; 04120: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a7c4f3b    ; 04124: v_add_nc_u32_e32 v62, v59, v39
    dd 0xd6550027, 0x04a68d3e    ; 04128: v_add3_u32 v39, v62, v70, v41
    dd 0xbf870091    ; 04130: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a524efa, 0xff091127    ; 04134: v_add_nc_u32_dpp v41, v39, v39 row_shr:1 row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0x4a5252fa, 0xff091229    ; 0413c: v_add_nc_u32_dpp v41, v41, v41 row_shr:2 row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0xbf870091    ; 04144: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a5252fa, 0xff091429    ; 04148: v_add_nc_u32_dpp v41, v41, v41 row_shr:4 row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0x4a5252fa, 0xff091829    ; 04150: v_add_nc_u32_dpp v41, v41, v41 row_shr:8 row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0xbf870091    ; 04158: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd7600003, 0x02011f29    ; 0415c: v_readlane_b32 s3, v41, 15
    dd 0xd5010033, 0x01a80680    ; 04164: v_cndmask_b32_e64 v51, 0, s3, vcc_lo
    dd 0xbf870091    ; 0416c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a526729    ; 04170: v_add_nc_u32_e32 v41, v41, v51
    dd 0x4c4e4f29    ; 04174: v_sub_nc_u32_e32 v39, v41, v39
    dd 0xd7600003, 0x02013f29    ; 04178: v_readlane_b32 s3, v41, 31
    dd 0xbf870002    ; 04180: s_delay_alu instid0(VALU_DEP_2)
    dd 0xcf410127, 0x00310127, 0x29000333    ; 04184: v_dual_add_nc_u32 v51, v39, v49 :: v_dual_add_nc_u32 v41, v39, v3
    dd 0x4a6a5727    ; 04190: v_add_nc_u32_e32 v53, v39, v43
    dd 0xcf410127, 0x00070127, 0x37002d2b    ; 04194: v_dual_add_nc_u32 v43, v39, v7 :: v_dual_add_nc_u32 v55, v39, v45
    dd 0xbf882f9f    ; 041a0: s_wait_alu depctr_va_vdst(2)
    dd 0xd938e0c0, 0x0032263d    ; 041a4: ds_store_2addr_b64 v61, v[38:39], v[50:51] offset0:192 offset1:224
    dd 0x4a5a1727    ; 041ac: v_add_nc_u32_e32 v45, v39, v11
    dd 0xbf882f9f    ; 041b0: s_wait_alu depctr_va_vdst(2)
    dd 0xd9382000, 0x00342841    ; 041b4: ds_store_2addr_b64 v65, v[40:41], v[52:53] offset1:32
    dd 0x4a725f27    ; 041bc: v_add_nc_u32_e32 v57, v39, v47
    dd 0xbf882f9f    ; 041c0: s_wait_alu depctr_va_vdst(2)
    dd 0xd9386040, 0x00362a41    ; 041c4: ds_store_2addr_b64 v65, v[42:43], v[54:55] offset0:64 offset1:96
    dd 0x4a5e2727    ; 041cc: v_add_nc_u32_e32 v47, v39, v19
    dd 0xcf410127, 0x003b0127, 0x31003e3b    ; 041d0: v_dual_add_nc_u32 v59, v39, v59 :: v_dual_add_nc_u32 v49, v39, v62
    dd 0xbf882f9f    ; 041dc: s_wait_alu depctr_va_vdst(2)
    dd 0xd938a080, 0x00382c41    ; 041e0: ds_store_2addr_b64 v65, v[44:45], v[56:57] offset0:128 offset1:160
    dd 0xbf880f9f    ; 041e8: s_wait_alu depctr_va_vdst(0)
    dd 0xd938e0c0, 0x003a2e41    ; 041ec: ds_store_2addr_b64 v65, v[46:47], v[58:59] offset0:192 offset1:224
    dd 0xbf88ff83    ; 041f4: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a7a8d31    ; 041f8: v_add_nc_u32_e32 v61, v49, v70
    dd 0xbf880f9f    ; 041fc: s_wait_alu depctr_va_vdst(0)
    dd 0xd9382000, 0x003c3045    ; 04200: ds_store_2addr_b64 v69, v[48:49], v[60:61] offset1:32
    dd 0xbfc50000    ; 04208: s_wait_xcnt 0x0
    dd 0xbe842000    ; 0420c: s_and_saveexec_b32 s4, s0
    dd 0xbf870009    ; 04210: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8d04047e    ; 04214: s_xor_b32 s4, exec_lo, s4
    dd 0xbfa50008    ; 04218: s_cbranch_execz 8
    dd 0xbf068042    ; 0421c: s_cmp_eq_u32 s66, 0
    dd 0x7e060280    ; 04220: v_mov_b32_e32 v3, 0
    dd 0x980580c1    ; 04224: s_cselect_b32 s5, -1, 0
    dd 0x7e0e0203    ; 04228: v_mov_b32_e32 v7, s3
    dd 0x8b2c7e05    ; 0422c: s_and_b32 s44, s5, exec_lo
    dd 0xbf880f9f    ; 04230: s_wait_alu depctr_va_vdst(0)
    dd 0xd834ba00, 0x00000703    ; 04234: ds_store_b32 v3, v7 offset:47616
    dd 0x8c7e047e    ; 0423c: s_or_b32 exec_lo, exec_lo, s4
    dd 0xbfa00019    ; 04240: s_branch 25
    dd 0x8b008f72    ; 04244: s_and_b32 s0, ttmp6, 15
    dd 0x9301ff72, 0x0004000c    ; 04248: s_bfe_u32 s1, ttmp6, 0x4000c
    dd 0xbf870499    ; 04250: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x81018101    ; 04254: s_add_co_i32 s1, s1, 1
    dd 0x96010175    ; 04258: s_mul_i32 s1, ttmp9, s1
    dd 0xbf8704b9    ; 0425c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0x81000100    ; 04260: s_add_co_i32 s0, s0, s1
    dd 0xbf068002    ; 04264: s_cmp_eq_u32 s2, 0
    dd 0x98000075    ; 04268: s_cselect_b32 s0, ttmp9, s0
    dd 0x38000000    ; 0426c: v_or_b32_e32 v0, s0, v0
    dd 0xbe80007e    ; 04270: s_mov_b32 s0, exec_lo
    dd 0xbf870001    ; 04274: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d940080    ; 04278: v_cmpx_eq_u32_e32 0, v0
    dd 0xbfa52111    ; 0427c: s_cbranch_execz 8465
    dd 0xca100080, 0x000000c1    ; 04280: v_dual_mov_b32 v0, 0 :: v_dual_mov_b32 v1, -1
    dd 0xbf880f9f    ; 04288: s_wait_alu depctr_va_vdst(0)
    dd 0xee068040, 0x00800000, 0x00000000    ; 0428c: global_store_b32 v0, v1, s[64:65]
    dd 0xbfb60003    ; 04298: s_sendmsg sendmsg(MSG_DEALLOC_VGPRS)
    dd 0xbfb00000    ; 0429c: s_endpgm
    dd 0xbeae00c1    ; 042a0: s_mov_b32 s46, -1
    dd 0xbeac0080    ; 042a4: s_mov_b32 s44, 0
    dd 0x8b6a2e7e    ; 042a8: s_and_b32 vcc_lo, exec_lo, s46
    dd 0xbfa30261    ; 042ac: s_cbranch_vccz 609
    dd 0xbf88ff83    ; 042b0: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf850007    ; 042b4: s_clause 0x7
    dd 0xee05007c, 0x00000003, 0x000a8024    ; 042b8: global_load_b32 v3, v[36:37], off offset:2688
    dd 0xee05007c, 0x00000007, 0x00090024    ; 042c4: global_load_b32 v7, v[36:37], off offset:2304
    dd 0xee05007c, 0x0000000b, 0x00078024    ; 042d0: global_load_b32 v11, v[36:37], off offset:1920
    dd 0xee05007c, 0x00000013, 0x00060024    ; 042dc: global_load_b32 v19, v[36:37], off offset:1536
    dd 0xee05007c, 0x00000026, 0x00048024    ; 042e8: global_load_b32 v38, v[36:37], off offset:1152
    dd 0xee05007c, 0x00000027, 0x00030024    ; 042f4: global_load_b32 v39, v[36:37], off offset:768
    dd 0xee05007c, 0x00000028, 0x00018024    ; 04300: global_load_b32 v40, v[36:37], off offset:384
    dd 0xee05007c, 0x00000029, 0x00000024    ; 0430c: global_load_b32 v41, v[36:37], off
    dd 0x7c92008f    ; 04318: v_cmp_lt_u32_e32 vcc_lo, 15, v0
    dd 0xbfc50000    ; 0431c: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 04320: s_wait_alu depctr_vm_vsrc(0)
    dd 0x30480083    ; 04324: v_lshlrev_b32_e32 v36, 3, v0
    dd 0x84142dc1    ; 04328: s_lshl_b32 s20, -1, s45
    dd 0x841542c1    ; 0432c: s_lshl_b32 s21, -1, s66
    dd 0xbf870099    ; 04330: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xbf0c8715    ; 04334: s_bitcmp0_b32 s21, 7
    dd 0x4a4a48ff, 0x0000a800    ; 04338: v_add_nc_u32_e32 v37, 0xa800, v36
    dd 0x4a5448ff, 0x0000b000    ; 04340: v_add_nc_u32_e32 v42, 0xb000, v36
    dd 0x4a4848ff, 0x0000b800    ; 04348: v_add_nc_u32_e32 v36, 0xb800, v36
    dd 0x980380c1    ; 04350: s_cselect_b32 s3, -1, 0
    dd 0xbf0c8615    ; 04354: s_bitcmp0_b32 s21, 6
    dd 0xbfc0000c    ; 04358: s_wait_loadcnt 0xc
    dd 0xcf249080, 0x03220080, 0x2c03232b    ; 0435c: v_dual_cndmask_b32 v43, 0, v34, s3 :: v_dual_cndmask_b32 v44, 0, v35, s3
    dd 0x980480c1    ; 04368: s_cselect_b32 s4, -1, 0
    dd 0xbf0c8515    ; 0436c: s_bitcmp0_b32 s21, 5
    dd 0xcf249080, 0x04200080, 0x2e04212d    ; 04370: v_dual_cndmask_b32 v45, 0, v32, s4 :: v_dual_cndmask_b32 v46, 0, v33, s4
    dd 0x980580c1    ; 0437c: s_cselect_b32 s5, -1, 0
    dd 0xbf0c8415    ; 04380: s_bitcmp0_b32 s21, 4
    dd 0xcf249080, 0x051e0080, 0x30051f2f    ; 04384: v_dual_cndmask_b32 v47, 0, v30, s5 :: v_dual_cndmask_b32 v48, 0, v31, s5
    dd 0x980680c1    ; 04390: s_cselect_b32 s6, -1, 0
    dd 0xbf0c8315    ; 04394: s_bitcmp0_b32 s21, 3
    dd 0xcf249080, 0x061c0080, 0x32061d31    ; 04398: v_dual_cndmask_b32 v49, 0, v28, s6 :: v_dual_cndmask_b32 v50, 0, v29, s6
    dd 0x980780c1    ; 043a4: s_cselect_b32 s7, -1, 0
    dd 0xbf0c8215    ; 043a8: s_bitcmp0_b32 s21, 2
    dd 0xcf249080, 0x071a0080, 0x34071b33    ; 043ac: v_dual_cndmask_b32 v51, 0, v26, s7 :: v_dual_cndmask_b32 v52, 0, v27, s7
    dd 0x980880c1    ; 043b8: s_cselect_b32 s8, -1, 0
    dd 0xbf0c8115    ; 043bc: s_bitcmp0_b32 s21, 1
    dd 0xcf249080, 0x08180080, 0x36081935    ; 043c0: v_dual_cndmask_b32 v53, 0, v24, s8 :: v_dual_cndmask_b32 v54, 0, v25, s8
    dd 0x980980c1    ; 043cc: s_cselect_b32 s9, -1, 0
    dd 0xbf0c8015    ; 043d0: s_bitcmp0_b32 s21, 0
    dd 0xcf249080, 0x09160080, 0x38091737    ; 043d4: v_dual_cndmask_b32 v55, 0, v22, s9 :: v_dual_cndmask_b32 v56, 0, v23, s9
    dd 0x980a80c1    ; 043e0: s_cselect_b32 s10, -1, 0
    dd 0xbf0c8714    ; 043e4: s_bitcmp0_b32 s20, 7
    dd 0xcf249080, 0x0a140080, 0x3a0a1539    ; 043e8: v_dual_cndmask_b32 v57, 0, v20, s10 :: v_dual_cndmask_b32 v58, 0, v21, s10
    dd 0x980b80c1    ; 043f4: s_cselect_b32 s11, -1, 0
    dd 0xbf0c8614    ; 043f8: s_bitcmp0_b32 s20, 6
    dd 0xcf249080, 0x0b220080, 0x230b2322    ; 043fc: v_dual_cndmask_b32 v34, 0, v34, s11 :: v_dual_cndmask_b32 v35, 0, v35, s11
    dd 0xbf870142    ; 04408: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_3) | instid1(VALU_DEP_2)
    dd 0xcf410137, 0x00390138, 0x38003a37    ; 0440c: v_dual_add_nc_u32 v55, v55, v57 :: v_dual_add_nc_u32 v56, v56, v58
    dd 0x980c80c1    ; 04418: s_cselect_b32 s12, -1, 0
    dd 0xbf0c8514    ; 0441c: s_bitcmp0_b32 s20, 5
    dd 0xcf249080, 0x0c200080, 0x210c2120    ; 04420: v_dual_cndmask_b32 v32, 0, v32, s12 :: v_dual_cndmask_b32 v33, 0, v33, s12
    dd 0xd6550033, 0x04ce6b37    ; 0442c: v_add3_u32 v51, v55, v53, v51
    dd 0xd6550034, 0x04d26d38    ; 04434: v_add3_u32 v52, v56, v54, v52
    dd 0x980d80c1    ; 0443c: s_cselect_b32 s13, -1, 0
    dd 0xbf0c8414    ; 04440: s_bitcmp0_b32 s20, 4
    dd 0xcf249080, 0x0d1e0080, 0x1f0d1f1e    ; 04444: v_dual_cndmask_b32 v30, 0, v30, s13 :: v_dual_cndmask_b32 v31, 0, v31, s13
    dd 0xd655002f, 0x04be6333    ; 04450: v_add3_u32 v47, v51, v49, v47
    dd 0xd6550030, 0x04c26534    ; 04458: v_add3_u32 v48, v52, v50, v48
    dd 0x980e80c1    ; 04460: s_cselect_b32 s14, -1, 0
    dd 0xbf0c8314    ; 04464: s_bitcmp0_b32 s20, 3
    dd 0xcf249080, 0x0e1c0080, 0x1d0e1d1c    ; 04468: v_dual_cndmask_b32 v28, 0, v28, s14 :: v_dual_cndmask_b32 v29, 0, v29, s14
    dd 0xd655002b, 0x04ae5b2f    ; 04474: v_add3_u32 v43, v47, v45, v43
    dd 0xd655002c, 0x04b25d30    ; 0447c: v_add3_u32 v44, v48, v46, v44
    dd 0x980f80c1    ; 04484: s_cselect_b32 s15, -1, 0
    dd 0xbf0c8214    ; 04488: s_bitcmp0_b32 s20, 2
    dd 0xcf249080, 0x0f1a0080, 0x1b0f1b1a    ; 0448c: v_dual_cndmask_b32 v26, 0, v26, s15 :: v_dual_cndmask_b32 v27, 0, v27, s15
    dd 0x365a56ff, 0x00ff00ff    ; 04498: v_and_b32_e32 v45, 0xff00ff, v43
    dd 0xbe9000ff, 0x00ff00ff    ; 044a0: s_mov_b32 s16, 0xff00ff
    dd 0xbf870009    ; 044a8: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf552088, 0x002b0010, 0x2e402c2b    ; 044ac: v_dual_lshrrev_b32 v43, 8, v43 :: v_dual_bitop2_b32 v46, s16, v44 bitop3:0x40
    dd 0x32585888    ; 044b8: v_lshrrev_b32_e32 v44, 8, v44
    dd 0x981080c1    ; 044bc: s_cselect_b32 s16, -1, 0
    dd 0xbf0c8114    ; 044c0: s_bitcmp0_b32 s20, 1
    dd 0xcf249080, 0x10180080, 0x19101918    ; 044c4: v_dual_cndmask_b32 v24, 0, v24, s16 :: v_dual_cndmask_b32 v25, 0, v25, s16
    dd 0x365656ff, 0x00ff00ff    ; 044d0: v_and_b32_e32 v43, 0xff00ff, v43
    dd 0x365858ff, 0x00ff00ff    ; 044d8: v_and_b32_e32 v44, 0xff00ff, v44
    dd 0x981180c1    ; 044e0: s_cselect_b32 s17, -1, 0
    dd 0xbf0c8014    ; 044e4: s_bitcmp0_b32 s20, 0
    dd 0xcf249080, 0x11160080, 0x17111716    ; 044e8: v_dual_cndmask_b32 v22, 0, v22, s17 :: v_dual_cndmask_b32 v23, 0, v23, s17
    dd 0x981280c1    ; 044f4: s_cselect_b32 s18, -1, 0
    dd 0xbf0c8b15    ; 044f8: s_bitcmp0_b32 s21, 11
    dd 0xcf249080, 0x12140080, 0x15121514    ; 044fc: v_dual_cndmask_b32 v20, 0, v20, s18 :: v_dual_cndmask_b32 v21, 0, v21, s18
    dd 0x981380c1    ; 04508: s_cselect_b32 s19, -1, 0
    dd 0xbf0c8a15    ; 0450c: s_bitcmp0_b32 s21, 10
    dd 0xbfc00008    ; 04510: s_wait_loadcnt 0x8
    dd 0xcf249080, 0x13100080, 0x3013112f    ; 04514: v_dual_cndmask_b32 v47, 0, v16, s19 :: v_dual_cndmask_b32 v48, 0, v17, s19
    dd 0xcf250080, 0x13120116, 0x14001431    ; 04520: v_dual_cndmask_b32 v49, 0, v18, s19 :: v_dual_add_nc_u32 v20, v22, v20
    dd 0x4a2a2b17    ; 0452c: v_add_nc_u32_e32 v21, v23, v21
    dd 0x981380c1    ; 04530: s_cselect_b32 s19, -1, 0
    dd 0xbf0c8915    ; 04534: s_bitcmp0_b32 s21, 9
    dd 0xcf249080, 0x130c0080, 0x17130d16    ; 04538: v_dual_cndmask_b32 v22, 0, v12, s19 :: v_dual_cndmask_b32 v23, 0, v13, s19
    dd 0xd5010032, 0x004e1c80    ; 04544: v_cndmask_b32_e64 v50, 0, v14, s19
    dd 0xd6550014, 0x046a3114    ; 0454c: v_add3_u32 v20, v20, v24, v26
    dd 0xd6550015, 0x046e3315    ; 04554: v_add3_u32 v21, v21, v25, v27
    dd 0x981380c1    ; 0455c: s_cselect_b32 s19, -1, 0
    dd 0xbf0c8815    ; 04560: s_bitcmp0_b32 s21, 8
    dd 0xcf249080, 0x13080080, 0x19130918    ; 04564: v_dual_cndmask_b32 v24, 0, v8, s19 :: v_dual_cndmask_b32 v25, 0, v9, s19
    dd 0xd501001a, 0x004e1480    ; 04570: v_cndmask_b32_e64 v26, 0, v10, s19
    dd 0xd6550014, 0x047a3914    ; 04578: v_add3_u32 v20, v20, v28, v30
    dd 0xd6550015, 0x047e3b15    ; 04580: v_add3_u32 v21, v21, v29, v31
    dd 0x981380c1    ; 04588: s_cselect_b32 s19, -1, 0
    dd 0xbf0c8b14    ; 0458c: s_bitcmp0_b32 s20, 11
    dd 0xcf249080, 0x13040080, 0x1c13051b    ; 04590: v_dual_cndmask_b32 v27, 0, v4, s19 :: v_dual_cndmask_b32 v28, 0, v5, s19
    dd 0xd501001d, 0x004e0c80    ; 0459c: v_cndmask_b32_e64 v29, 0, v6, s19
    dd 0xd6550014, 0x048a4114    ; 045a4: v_add3_u32 v20, v20, v32, v34
    dd 0xd6550015, 0x048e4315    ; 045ac: v_add3_u32 v21, v21, v33, v35
    dd 0xbf870004    ; 045b4: s_delay_alu instid0(VALU_DEP_4)
    dd 0xcf410118, 0x001b0119, 0x19001c18    ; 045b8: v_dual_add_nc_u32 v24, v24, v27 :: v_dual_add_nc_u32 v25, v25, v28
    dd 0xbe9300ff, 0x00ff00ff    ; 045c4: s_mov_b32 s19, 0xff00ff
    dd 0xbf870483    ; 045cc: s_delay_alu instid0(VALU_DEP_3) | instid1(SALU_CYCLE_1)
    dd 0xcf41211a, 0x001d0013, 0x1b40141a    ; 045d0: v_dual_add_nc_u32 v26, v26, v29 :: v_dual_bitop2_b32 v27, s19, v20 bitop3:0x40
    dd 0xbe9300ff, 0x00ff00ff    ; 045dc: s_mov_b32 s19, 0xff00ff
    dd 0xbf870249    ; 045e4: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_3) | instid1(VALU_DEP_4)
    dd 0xcf552088, 0x00140013, 0x1c401514    ; 045e8: v_dual_lshrrev_b32 v20, 8, v20 :: v_dual_bitop2_b32 v28, s19, v21 bitop3:0x40
    dd 0x322a2a88    ; 045f4: v_lshrrev_b32_e32 v21, 8, v21
    dd 0xd6550016, 0x04be2d18    ; 045f8: v_add3_u32 v22, v24, v22, v47
    dd 0xd6550017, 0x04c22f19    ; 04600: v_add3_u32 v23, v25, v23, v48
    dd 0x362828ff, 0x00ff00ff    ; 04608: v_and_b32_e32 v20, 0xff00ff, v20
    dd 0xd6550018, 0x04c6651a    ; 04610: v_add3_u32 v24, v26, v50, v49
    dd 0xbe9300ff, 0x00ff00ff    ; 04618: s_mov_b32 s19, 0xff00ff
    dd 0xbf8704c9    ; 04620: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_3) | instid1(SALU_CYCLE_1)
    dd 0xcf552088, 0x00160013, 0x15401519    ; 04624: v_dual_lshrrev_b32 v25, 8, v22 :: v_dual_bitop2_b32 v21, s19, v21 bitop3:0x40
    dd 0x362c2cff, 0x00ff00ff    ; 04630: v_and_b32_e32 v22, 0xff00ff, v22
    dd 0x36342eff, 0x00ff00ff    ; 04638: v_and_b32_e32 v26, 0xff00ff, v23
    dd 0xbe9300ff, 0x00ff00ff    ; 04640: s_mov_b32 s19, 0xff00ff
    dd 0xcf552088, 0x00170013, 0x1d401817    ; 04648: v_dual_lshrrev_b32 v23, 8, v23 :: v_dual_bitop2_b32 v29, s19, v24 bitop3:0x40
    dd 0x363232ff, 0x00ff00ff    ; 04654: v_and_b32_e32 v25, 0xff00ff, v25
    dd 0xbf870003    ; 0465c: s_delay_alu instid0(VALU_DEP_3)
    dd 0xcf550088, 0x0018011a, 0x1a002d18    ; 04660: v_dual_lshrrev_b32 v24, 8, v24 :: v_dual_add_nc_u32 v26, v26, v45
    dd 0xbe9300ff, 0x00ff00ff    ; 0466c: s_mov_b32 s19, 0xff00ff
    dd 0xbf870483    ; 04674: s_delay_alu instid0(VALU_DEP_3) | instid1(SALU_CYCLE_1)
    dd 0xcf41211d, 0x002e0013, 0x1740171d    ; 04678: v_dual_add_nc_u32 v29, v29, v46 :: v_dual_bitop2_b32 v23, s19, v23 bitop3:0x40
    dd 0x981380c1    ; 04684: s_cselect_b32 s19, -1, 0
    dd 0xbf8701a2    ; 04688: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0x363030ff, 0x00ff00ff    ; 0468c: v_and_b32_e32 v24, 0xff00ff, v24
    dd 0xcf249080, 0x13100080, 0x11131110    ; 04694: v_dual_cndmask_b32 v16, 0, v16, s19 :: v_dual_cndmask_b32 v17, 0, v17, s19
    dd 0xcf250080, 0x13120117, 0x17002b12    ; 046a0: v_dual_cndmask_b32 v18, 0, v18, s19 :: v_dual_add_nc_u32 v23, v23, v43
    dd 0xbe9300ff, 0x000001ff    ; 046ac: s_mov_b32 s19, 0x1ff
    dd 0xbf870483    ; 046b4: s_delay_alu instid0(VALU_DEP_3) | instid1(SALU_CYCLE_1)
    dd 0xcf412118, 0x002c0013, 0x1e401a18    ; 046b8: v_dual_add_nc_u32 v24, v24, v44 :: v_dual_bitop2_b32 v30, s19, v26 bitop3:0x40
    dd 0xbe9300ff, 0x000001ff    ; 046c4: s_mov_b32 s19, 0x1ff
    dd 0xbf8704b9    ; 046cc: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf552090, 0x001a0013, 0x1f401d1a    ; 046d0: v_dual_lshrrev_b32 v26, 16, v26 :: v_dual_bitop2_b32 v31, s19, v29 bitop3:0x40
    dd 0x36402eff, 0x000001ff    ; 046dc: v_and_b32_e32 v32, 0x1ff, v23
    dd 0xbe9300ff, 0x000001ff    ; 046e4: s_mov_b32 s19, 0x1ff
    dd 0xcf552090, 0x00170013, 0x21401817    ; 046ec: v_dual_lshrrev_b32 v23, 16, v23 :: v_dual_bitop2_b32 v33, s19, v24 bitop3:0x40
    dd 0xcf555090, 0x001d0090, 0x1800181d    ; 046f8: v_dual_lshrrev_b32 v29, 16, v29 :: v_dual_lshrrev_b32 v24, 16, v24
    dd 0xbf0c8a14    ; 04704: s_bitcmp0_b32 s20, 10
    dd 0x981380c1    ; 04708: s_cselect_b32 s19, -1, 0
    dd 0xbf0c8914    ; 0470c: s_bitcmp0_b32 s20, 9
    dd 0xcf249080, 0x130c0080, 0x0d130d0c    ; 04710: v_dual_cndmask_b32 v12, 0, v12, s19 :: v_dual_cndmask_b32 v13, 0, v13, s19
    dd 0xd501000e, 0x004e1c80    ; 0471c: v_cndmask_b32_e64 v14, 0, v14, s19
    dd 0x981380c1    ; 04724: s_cselect_b32 s19, -1, 0
    dd 0xbf0c8814    ; 04728: s_bitcmp0_b32 s20, 8
    dd 0xcf249080, 0x13080080, 0x09130908    ; 0472c: v_dual_cndmask_b32 v8, 0, v8, s19 :: v_dual_cndmask_b32 v9, 0, v9, s19
    dd 0xd501000a, 0x004e1480    ; 04738: v_cndmask_b32_e64 v10, 0, v10, s19
    dd 0x981380c1    ; 04740: s_cselect_b32 s19, -1, 0
    dd 0xbf870099    ; 04744: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf249080, 0x13040080, 0x05130504    ; 04748: v_dual_cndmask_b32 v4, 0, v4, s19 :: v_dual_cndmask_b32 v5, 0, v5, s19
    dd 0xcf250080, 0x13060108, 0x04000406    ; 04754: v_dual_cndmask_b32 v6, 0, v6, s19 :: v_dual_add_nc_u32 v4, v8, v4
    dd 0xbf870111    ; 04760: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcf410109, 0x0005010a, 0x06000605    ; 04764: v_dual_add_nc_u32 v5, v9, v5 :: v_dual_add_nc_u32 v6, v10, v6
    dd 0xd6550004, 0x04421904    ; 04770: v_add3_u32 v4, v4, v12, v16
    dd 0xbf870192    ; 04778: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd6550005, 0x04461b05    ; 0477c: v_add3_u32 v5, v5, v13, v17
    dd 0xd6550006, 0x044a1d06    ; 04784: v_add3_u32 v6, v6, v14, v18
    dd 0xbf870003    ; 0478c: s_delay_alu instid0(VALU_DEP_3)
    dd 0x361208ff, 0x00ff00ff    ; 04790: v_and_b32_e32 v9, 0xff00ff, v4
    dd 0xbe9300ff, 0x00ff00ff    ; 04798: s_mov_b32 s19, 0xff00ff
    dd 0xbf870483    ; 047a0: s_delay_alu instid0(VALU_DEP_3) | instid1(SALU_CYCLE_1)
    dd 0xcf552088, 0x00040013, 0x08400504    ; 047a4: v_dual_lshrrev_b32 v4, 8, v4 :: v_dual_bitop2_b32 v8, s19, v5 bitop3:0x40
    dd 0xbe9300ff, 0x00ff00ff    ; 047b0: s_mov_b32 s19, 0xff00ff
    dd 0xbf870009    ; 047b8: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf552088, 0x00050013, 0x0a400605    ; 047bc: v_dual_lshrrev_b32 v5, 8, v5 :: v_dual_bitop2_b32 v10, s19, v6 bitop3:0x40
    dd 0xbe9300ff, 0x00ff00ff    ; 047c8: s_mov_b32 s19, 0xff00ff
    dd 0xbf870482    ; 047d0: s_delay_alu instid0(VALU_DEP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf552088, 0x00060013, 0x0d400406    ; 047d4: v_dual_lshrrev_b32 v6, 8, v6 :: v_dual_bitop2_b32 v13, s19, v4 bitop3:0x40
    dd 0xbe9300ff, 0x00ff00ff    ; 047e0: s_mov_b32 s19, 0xff00ff
    dd 0xbf870482    ; 047e8: s_delay_alu instid0(VALU_DEP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf412108, 0x001b0013, 0x04400508    ; 047ec: v_dual_add_nc_u32 v8, v8, v27 :: v_dual_bitop2_b32 v4, s19, v5 bitop3:0x40
    dd 0xbe9300ff, 0x00ff00ff    ; 047f8: s_mov_b32 s19, 0xff00ff
    dd 0xbf870482    ; 04800: s_delay_alu instid0(VALU_DEP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf41210a, 0x001c0013, 0x06400605    ; 04804: v_dual_add_nc_u32 v5, v10, v28 :: v_dual_bitop2_b32 v6, s19, v6 bitop3:0x40
    dd 0xbf870192    ; 04810: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x361810ff, 0x000001ff    ; 04814: v_and_b32_e32 v12, 0x1ff, v8
    dd 0x4a1c2904    ; 0481c: v_add_nc_u32_e32 v14, v4, v20
    dd 0xbf8704a3    ; 04820: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf550090, 0x00080106, 0x11001510    ; 04824: v_dual_lshrrev_b32 v16, 16, v8 :: v_dual_add_nc_u32 v17, v6, v21
    dd 0xbe9300ff, 0x000001ff    ; 04830: s_mov_b32 s19, 0x1ff
    dd 0xcf552090, 0x00050013, 0x12400514    ; 04838: v_dual_lshrrev_b32 v20, 16, v5 :: v_dual_bitop2_b32 v18, s19, v5 bitop3:0x40
    dd 0xd6560004, 0x04792108    ; 04844: v_lshl_or_b32 v4, v8, 16, v30
    dd 0xd6570006, 0x0469ff08, 0x01ff0000    ; 0484c: v_and_or_b32 v6, v8, 0x1ff0000, v26
    dd 0xd6560008, 0x047d2105    ; 04858: v_lshl_or_b32 v8, v5, 16, v31
    dd 0xd657000a, 0x0475ff05, 0x01ff0000    ; 04860: v_and_or_b32 v10, v5, 0x1ff0000, v29
    dd 0xbe9300ff, 0x000001ff    ; 0486c: s_mov_b32 s19, 0x1ff
    dd 0xbf8704b9    ; 04874: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf41208f, 0x000c0013, 0x15400e05    ; 04878: v_dual_add_nc_u32 v5, 15, v12 :: v_dual_bitop2_b32 v21, s19, v14 bitop3:0x40
    dd 0xcf41508f, 0x00100090, 0x1b000e1a    ; 04884: v_dual_add_nc_u32 v26, 15, v16 :: v_dual_lshrrev_b32 v27, 16, v14
    dd 0xbe9300ff, 0x000001ff    ; 04890: s_mov_b32 s19, 0x1ff
    dd 0xcf41208f, 0x00120013, 0x1d40111c    ; 04898: v_dual_add_nc_u32 v28, 15, v18 :: v_dual_bitop2_b32 v29, s19, v17 bitop3:0x40
    dd 0xcf41508f, 0x00140090, 0x1f00111e    ; 048a4: v_dual_add_nc_u32 v30, 15, v20 :: v_dual_lshrrev_b32 v31, 16, v17
    dd 0xd656000c, 0x0481210e    ; 048b0: v_lshl_or_b32 v12, v14, 16, v32
    dd 0xd6570010, 0x045dff0e, 0x01ff0000    ; 048b8: v_and_or_b32 v16, v14, 0x1ff0000, v23
    dd 0xd6560012, 0x04852111    ; 048c4: v_lshl_or_b32 v18, v17, 16, v33
    dd 0xd6570014, 0x0461ff11, 0x01ff0000    ; 048cc: v_and_or_b32 v20, v17, 0x1ff0000, v24
    dd 0x320a0a84    ; 048d8: v_lshrrev_b32_e32 v5, 4, v5
    dd 0xcf41508f, 0x00150084, 0x11001a0e    ; 048dc: v_dual_add_nc_u32 v14, 15, v21 :: v_dual_lshrrev_b32 v17, 4, v26
    dd 0xcf41508f, 0x001b0084, 0x17001c15    ; 048e8: v_dual_add_nc_u32 v21, 15, v27 :: v_dual_lshrrev_b32 v23, 4, v28
    dd 0xcf41508f, 0x001d0084, 0x1e001e18    ; 048f4: v_dual_add_nc_u32 v24, 15, v29 :: v_dual_lshrrev_b32 v30, 4, v30
    dd 0xbf870113    ; 04900: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcf41508f, 0x001f0084, 0x0e000e1a    ; 04904: v_dual_add_nc_u32 v26, 15, v31 :: v_dual_lshrrev_b32 v14, 4, v14
    dd 0xcf555084, 0x00150084, 0x1b001815    ; 04910: v_dual_lshrrev_b32 v21, 4, v21 :: v_dual_lshrrev_b32 v27, 4, v24
    dd 0xbfc00007    ; 0491c: s_wait_loadcnt 0x7
    dd 0xbf870002    ; 04920: s_delay_alu instid0(VALU_DEP_2)
    dd 0xcf549084, 0x001a0080, 0x1803031d    ; 04924: v_dual_lshrrev_b32 v29, 4, v26 :: v_dual_cndmask_b32 v24, 0, v3, s3
    dd 0xbfc00006    ; 04930: s_wait_loadcnt 0x6
    dd 0xd501001a, 0x00120e80    ; 04934: v_cndmask_b32_e64 v26, 0, v7, s4
    dd 0xbfc00005    ; 0493c: s_wait_loadcnt 0x5
    dd 0xd501001c, 0x00161680    ; 04940: v_cndmask_b32_e64 v28, 0, v11, s5
    dd 0xbfc00003    ; 04948: s_wait_loadcnt 0x3
    dd 0xcf249080, 0x06130080, 0x2007261f    ; 0494c: v_dual_cndmask_b32 v31, 0, v19, s6 :: v_dual_cndmask_b32 v32, 0, v38, s7
    dd 0xbfc00001    ; 04958: s_wait_loadcnt 0x1
    dd 0xcf249080, 0x08270080, 0x22092821    ; 0495c: v_dual_cndmask_b32 v33, 0, v39, s8 :: v_dual_cndmask_b32 v34, 0, v40, s9
    dd 0xbfc00000    ; 04968: s_wait_loadcnt 0x0
    dd 0xcf249080, 0x0a290080, 0x030b0323    ; 0496c: v_dual_cndmask_b32 v35, 0, v41, s10 :: v_dual_cndmask_b32 v3, 0, v3, s11
    dd 0xd5010007, 0x00320e80    ; 04978: v_cndmask_b32_e64 v7, 0, v7, s12
    dd 0xd501000b, 0x00361680    ; 04980: v_cndmask_b32_e64 v11, 0, v11, s13
    dd 0xcf249080, 0x0e130080, 0x260f2613    ; 04988: v_dual_cndmask_b32 v19, 0, v19, s14 :: v_dual_cndmask_b32 v38, 0, v38, s15
    dd 0xcf249080, 0x10270080, 0x28112827    ; 04994: v_dual_cndmask_b32 v39, 0, v39, s16 :: v_dual_cndmask_b32 v40, 0, v40, s17
    dd 0xcf250080, 0x1229011a, 0x18001829    ; 049a0: v_dual_cndmask_b32 v41, 0, v41, s18 :: v_dual_add_nc_u32 v24, v26, v24
    dd 0x4a060707    ; 049ac: v_add_nc_u32_e32 v3, v7, v3
    dd 0xbf870112    ; 049b0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd6550007, 0x047e3918    ; 049b4: v_add3_u32 v7, v24, v28, v31
    dd 0xd6550003, 0x044e1703    ; 049bc: v_add3_u32 v3, v3, v11, v19
    dd 0xbf870112    ; 049c4: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd6550007, 0x04864107    ; 049c8: v_add3_u32 v7, v7, v32, v33
    dd 0xd6550003, 0x049e4d03    ; 049d0: v_add3_u32 v3, v3, v38, v39
    dd 0xbf870112    ; 049d8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd6550007, 0x048e4507    ; 049dc: v_add3_u32 v7, v7, v34, v35
    dd 0xd6550003, 0x04a65103    ; 049e4: v_add3_u32 v3, v3, v40, v41
    dd 0xbf870112    ; 049ec: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x36160eff, 0x00ff00ff    ; 049f0: v_and_b32_e32 v11, 0xff00ff, v7
    dd 0x362606ff, 0x00ff00ff    ; 049f8: v_and_b32_e32 v19, 0xff00ff, v3
    dd 0x32060688    ; 04a00: v_lshrrev_b32_e32 v3, 8, v3
    dd 0xbf870003    ; 04a04: s_delay_alu instid0(VALU_DEP_3)
    dd 0xcf550088, 0x0007010b, 0x0b001607    ; 04a08: v_dual_lshrrev_b32 v7, 8, v7 :: v_dual_add_nc_u32 v11, v11, v22
    dd 0xbe8300ff, 0x00ff00ff    ; 04a14: s_mov_b32 s3, 0xff00ff
    dd 0xbf870482    ; 04a1c: s_delay_alu instid0(VALU_DEP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf412113, 0x00090003, 0x03400309    ; 04a20: v_dual_add_nc_u32 v9, v19, v9 :: v_dual_bitop2_b32 v3, s3, v3 bitop3:0x40
    dd 0xbf870192    ; 04a2c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x360e0eff, 0x00ff00ff    ; 04a30: v_and_b32_e32 v7, 0xff00ff, v7
    dd 0x362616ff, 0x000001ff    ; 04a38: v_and_b32_e32 v19, 0x1ff, v11
    dd 0xbf870213    ; 04a40: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x362c12ff, 0x000001ff    ; 04a44: v_and_b32_e32 v22, 0x1ff, v9
    dd 0x4a061b03    ; 04a4c: v_add_nc_u32_e32 v3, v3, v13
    dd 0xbf870004    ; 04a50: s_delay_alu instid0(VALU_DEP_4)
    dd 0x4a0e3307    ; 04a54: v_add_nc_u32_e32 v7, v7, v25
    dd 0xcf555090, 0x00090090, 0x0b000b0d    ; 04a58: v_dual_lshrrev_b32 v13, 16, v9 :: v_dual_lshrrev_b32 v11, 16, v11
    dd 0xbe8300ff, 0x000001ff    ; 04a64: s_mov_b32 s3, 0x1ff
    dd 0xbf870483    ; 04a6c: s_delay_alu instid0(VALU_DEP_3) | instid1(SALU_CYCLE_1)
    dd 0xcf41208f, 0x00160003, 0x1a400319    ; 04a70: v_dual_add_nc_u32 v25, 15, v22 :: v_dual_bitop2_b32 v26, s3, v3 bitop3:0x40
    dd 0xbf870002    ; 04a7c: s_delay_alu instid0(VALU_DEP_2)
    dd 0xcf550090, 0x0003008f, 0x0d000d1c    ; 04a80: v_dual_lshrrev_b32 v28, 16, v3 :: v_dual_add_nc_u32 v13, 15, v13
    dd 0xd6560016, 0x044d2109    ; 04a8c: v_lshl_or_b32 v22, v9, 16, v19
    dd 0x36260eff, 0x000001ff    ; 04a94: v_and_b32_e32 v19, 0x1ff, v7
    dd 0xd6570018, 0x042dff09, 0x01ff0000    ; 04a9c: v_and_or_b32 v24, v9, 0x1ff0000, v11
    dd 0xcf555090, 0x00070084, 0x09001907    ; 04aa8: v_dual_lshrrev_b32 v7, 16, v7 :: v_dual_lshrrev_b32 v9, 4, v25
    dd 0xcf41508f, 0x001a0084, 0x0d000d0b    ; 04ab4: v_dual_add_nc_u32 v11, 15, v26 :: v_dual_lshrrev_b32 v13, 4, v13
    dd 0x4a32388f    ; 04ac0: v_add_nc_u32_e32 v25, 15, v28
    dd 0xd656001a, 0x044d2103    ; 04ac4: v_lshl_or_b32 v26, v3, 16, v19
    dd 0xbf870194    ; 04acc: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd657001c, 0x041dff03, 0x01ff0000    ; 04ad0: v_and_or_b32 v28, v3, 0x1ff0000, v7
    dd 0xcf555084, 0x000b0084, 0x07001903    ; 04adc: v_dual_lshrrev_b32 v3, 4, v11 :: v_dual_lshrrev_b32 v7, 4, v25
    dd 0xbf870091    ; 04ae8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a061303    ; 04aec: v_add_nc_u32_e32 v3, v3, v9
    dd 0x4a161b03    ; 04af0: v_add_nc_u32_e32 v11, v3, v13
    dd 0xbf870091    ; 04af4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a0e0f0b    ; 04af8: v_add_nc_u32_e32 v7, v11, v7
    dd 0x4a1a0b07    ; 04afc: v_add_nc_u32_e32 v13, v7, v5
    dd 0xbf870091    ; 04b00: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a1c1d0d    ; 04b04: v_add_nc_u32_e32 v14, v13, v14
    dd 0x4a22230e    ; 04b08: v_add_nc_u32_e32 v17, v14, v17
    dd 0xbf870091    ; 04b0c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a262b11    ; 04b10: v_add_nc_u32_e32 v19, v17, v21
    dd 0x4a2a2f13    ; 04b14: v_add_nc_u32_e32 v21, v19, v23
    dd 0xbf870091    ; 04b18: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a3e3715    ; 04b1c: v_add_nc_u32_e32 v31, v21, v27
    dd 0xd6550005, 0x04763d1f    ; 04b20: v_add3_u32 v5, v31, v30, v29
    dd 0xbf870091    ; 04b28: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a2e0afa, 0xff091105    ; 04b2c: v_add_nc_u32_dpp v23, v5, v5 row_shr:1 row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0x4a2e2efa, 0xff091217    ; 04b34: v_add_nc_u32_dpp v23, v23, v23 row_shr:2 row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0xbf870091    ; 04b3c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a2e2efa, 0xff091417    ; 04b40: v_add_nc_u32_dpp v23, v23, v23 row_shr:4 row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0x4a2e2efa, 0xff091817    ; 04b48: v_add_nc_u32_dpp v23, v23, v23 row_shr:8 row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0xbf870091    ; 04b50: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd7600003, 0x02011f17    ; 04b54: v_readlane_b32 s3, v23, 15
    dd 0xd5010019, 0x01a80680    ; 04b5c: v_cndmask_b32_e64 v25, 0, s3, vcc_lo
    dd 0xbf870091    ; 04b64: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a323317    ; 04b68: v_add_nc_u32_e32 v25, v23, v25
    dd 0x4c2e0b19    ; 04b6c: v_sub_nc_u32_e32 v23, v25, v5
    dd 0xd7600003, 0x02013f19    ; 04b70: v_readlane_b32 s3, v25, 31
    dd 0xbf870002    ; 04b78: s_delay_alu instid0(VALU_DEP_2)
    dd 0xcf410117, 0x00090117, 0x1900031b    ; 04b7c: v_dual_add_nc_u32 v27, v23, v9 :: v_dual_add_nc_u32 v25, v23, v3
    dd 0x4a3a1717    ; 04b88: v_add_nc_u32_e32 v29, v23, v11
    dd 0xcf410117, 0x00070117, 0x0d000d05    ; 04b8c: v_dual_add_nc_u32 v5, v23, v7 :: v_dual_add_nc_u32 v13, v23, v13
    dd 0xbf882f9f    ; 04b98: s_wait_alu depctr_va_vdst(2)
    dd 0xd938e0c0, 0x001a1625    ; 04b9c: ds_store_2addr_b64 v37, v[22:23], v[26:27] offset0:192 offset1:224
    dd 0x4a0e1d17    ; 04ba4: v_add_nc_u32_e32 v7, v23, v14
    dd 0xbf882f9f    ; 04ba8: s_wait_alu depctr_va_vdst(2)
    dd 0xd9382000, 0x001c182a    ; 04bac: ds_store_2addr_b64 v42, v[24:25], v[28:29] offset1:32
    dd 0x4a222317    ; 04bb4: v_add_nc_u32_e32 v17, v23, v17
    dd 0xbf882f9f    ; 04bb8: s_wait_alu depctr_va_vdst(2)
    dd 0xd9386040, 0x000c042a    ; 04bbc: ds_store_2addr_b64 v42, v[4:5], v[12:13] offset0:64 offset1:96
    dd 0xcf410117, 0x00130117, 0x13001509    ; 04bc4: v_dual_add_nc_u32 v9, v23, v19 :: v_dual_add_nc_u32 v19, v23, v21
    dd 0x4a163f17    ; 04bd0: v_add_nc_u32_e32 v11, v23, v31
    dd 0xbf882f9f    ; 04bd4: s_wait_alu depctr_va_vdst(2)
    dd 0xd938a080, 0x0010062a    ; 04bd8: ds_store_2addr_b64 v42, v[6:7], v[16:17] offset0:128 offset1:160
    dd 0xbf881f9f    ; 04be0: s_wait_alu depctr_va_vdst(1)
    dd 0xd938e0c0, 0x0012082a    ; 04be4: ds_store_2addr_b64 v42, v[8:9], v[18:19] offset0:192 offset1:224
    dd 0x4a2a3d0b    ; 04bec: v_add_nc_u32_e32 v21, v11, v30
    dd 0xbf880f9f    ; 04bf0: s_wait_alu depctr_va_vdst(0)
    dd 0xd9382000, 0x00140a24    ; 04bf4: ds_store_2addr_b64 v36, v[10:11], v[20:21] offset1:32
    dd 0xbe842000    ; 04bfc: s_and_saveexec_b32 s4, s0
    dd 0xbfa5000b    ; 04c00: s_cbranch_execz 11
    dd 0xbf068042    ; 04c04: s_cmp_eq_u32 s66, 0
    dd 0x7e060280    ; 04c08: v_mov_b32_e32 v3, 0
    dd 0x980080c1    ; 04c0c: s_cselect_b32 s0, -1, 0
    dd 0x91057e2c    ; 04c10: s_and_not1_b32 s5, s44, exec_lo
    dd 0x8b007e00    ; 04c14: s_and_b32 s0, s0, exec_lo
    dd 0xbf88ff8f    ; 04c18: s_wait_alu depctr_vm_vsrc(3)
    dd 0x7e080203    ; 04c1c: v_mov_b32_e32 v4, s3
    dd 0x8c2c0005    ; 04c20: s_or_b32 s44, s5, s0
    dd 0xbf880f9f    ; 04c24: s_wait_alu depctr_va_vdst(0)
    dd 0xd834ba00, 0x00000403    ; 04c28: ds_store_b32 v3, v4 offset:47616
    dd 0x8c7e047e    ; 04c30: s_or_b32 exec_lo, exec_lo, s4
    dd 0xbe80202c    ; 04c34: s_and_saveexec_b32 s0, s44
    dd 0xbfa5000a    ; 04c38: s_cbranch_execz 10
    dd 0xbf0b3f03    ; 04c3c: s_cmp_le_u32 s3, s63
    dd 0xbf88ff83    ; 04c40: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e060280    ; 04c44: v_mov_b32_e32 v3, 0
    dd 0x9803c103    ; 04c48: s_cselect_b32 s3, s3, -1
    dd 0xbfc00003    ; 04c4c: s_wait_loadcnt 0x3
    dd 0x7e080203    ; 04c50: v_mov_b32_e32 v4, s3
    dd 0xbf880f9f    ; 04c54: s_wait_alu depctr_va_vdst(0)
    dd 0xee068040, 0x02000000, 0x00000003    ; 04c58: global_store_b32 v3, v4, s[64:65]
    dd 0xbfc50000    ; 04c64: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 04c68: s_or_b32 exec_lo, exec_lo, s0
    dd 0xbe802002    ; 04c6c: s_and_saveexec_b32 s0, s2
    dd 0xbfa50011    ; 04c70: s_cbranch_execz 17
    dd 0xbfc00003    ; 04c74: s_wait_loadcnt 0x3
    dd 0xbf88ff83    ; 04c78: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd6350004, 0x0401fe42, 0x00000060    ; 04c7c: v_mad_u32 v4, s66, 0x60, v0
    dd 0x7e0a0280    ; 04c88: v_mov_b32_e32 v5, 0
    dd 0xbf870091    ; 04c8c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x3e080882    ; 04c90: v_lshlrev_b64_e32 v[4:5], 2, v[4:5]
    dd 0x500c0836    ; 04c94: v_add_nc_u64_e32 v[6:7], s[54:55], v[4:5]
    dd 0x50080838    ; 04c98: v_add_nc_u64_e32 v[4:5], s[56:57], v[4:5]
    dd 0xbf880f9f    ; 04c9c: s_wait_alu depctr_va_vdst(0)
    dd 0xee06807c, 0x01000000, 0x00000006    ; 04ca0: global_store_b32 v[6:7], v2, off
    dd 0xee06807c, 0x07800000, 0x00000004    ; 04cac: global_store_b32 v[4:5], v15, off
    dd 0xbfc50000    ; 04cb8: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 04cbc: s_or_b32 exec_lo, exec_lo, s0
    dd 0xbfc60000    ; 04cc0: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 04cc4: s_barrier_signal -1
    dd 0xbf88ff83    ; 04cc8: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e060280    ; 04ccc: v_mov_b32_e32 v3, 0
    dd 0xbf94ffff    ; 04cd0: s_barrier_wait 0xffff
    dd 0xbf880f9f    ; 04cd4: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d8ba00, 0x03000003    ; 04cd8: ds_load_b32 v3, v3 offset:47616
    dd 0xbfc60000    ; 04ce0: s_wait_dscnt 0x0
    dd 0x7e000503    ; 04ce4: v_readfirstlane_b32 s0, v3
    dd 0xbf0b3f00    ; 04ce8: s_cmp_le_u32 s0, s63
    dd 0x980080c1    ; 04cec: s_cselect_b32 s0, -1, 0
    dd 0x8d01c101    ; 04cf0: s_xor_b32 s1, s1, -1
    dd 0xbf870499    ; 04cf4: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8b000001    ; 04cf8: s_and_b32 s0, s1, s0
    dd 0xbe812000    ; 04cfc: s_and_saveexec_b32 s1, s0
    dd 0xbfa51e70    ; 04d00: s_cbranch_execz 7792
    dd 0xbf88ff83    ; 04d04: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd72c0003, 0x0201ff02, 0x000000ab    ; 04d08: v_mul_lo_u32 v3, v2, 0xab
    dd 0xbfc00001    ; 04d14: s_wait_loadcnt 0x1
    dd 0xd635000c, 0x0401fe42, 0x00000060    ; 04d18: v_mad_u32 v12, s66, 0x60, v0
    dd 0xbf870112    ; 04d24: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x3200068b    ; 04d28: v_lshrrev_b32_e32 v0, 11, v3
    dd 0xd72c0003, 0x0201ff0c, 0x00005556    ; 04d2c: v_mul_lo_u32 v3, v12, 0x5556
    dd 0xbf870112    ; 04d38: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd60b0004, 0x0409ff00, 0x00fffff4    ; 04d3c: v_mad_u32_u24 v4, v0, 0xfffff4, v2
    dd 0xcf455083, 0x00000091, 0x00000305    ; 04d48: v_dual_lshlrev_b32 v5, 3, v0 :: v_dual_lshrrev_b32 v0, 17, v3
    dd 0xbf870001    ; 04d54: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd6460003, 0x04151104    ; 04d58: v_lshl_add_u32 v3, v4, 8, v5
    dd 0xbf880f9f    ; 04d60: s_wait_alu depctr_va_vdst(0)
    dd 0xd9d8ae00, 0x06000003    ; 04d64: ds_load_b64 v[6:7], v3 offset:44544
    dd 0xbfc60000    ; 04d6c: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 04d70: s_wait_alu depctr_vm_vsrc(0)
    dd 0x36060cff, 0x0000ffff    ; 04d74: v_and_b32_e32 v3, 0xffff, v6
    dd 0xbf870091    ; 04d7c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a020303    ; 04d80: v_add_nc_u32_e32 v1, v3, v1
    dd 0xcf552084, 0x0001008f, 0x0d400103    ; 04d84: v_dual_lshrrev_b32 v3, 4, v1 :: v_dual_bitop2_b32 v13, 15, v1 bitop3:0x40
    dd 0xbf870091    ; 04d90: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a080f03    ; 04d94: v_add_nc_u32_e32 v4, v3, v7
    dd 0xd6fa000a, 0x00e9ff04, 0x000000d0    ; 04d98: v_mad_nc_u64_u32 v[10:11], v4, 0xd0, s[58:59]
    dd 0xbe84007e    ; 04da4: s_mov_b32 s4, exec_lo
    dd 0xbf870003    ; 04da8: s_delay_alu instid0(VALU_DEP_3)
    dd 0x7d941a80    ; 04dac: v_cmpx_eq_u32_e32 0, v13
    dd 0xbfa5006b    ; 04db0: s_cbranch_execz 107
    dd 0xcf548090, 0x00060080, 0x05000003    ; 04db4: v_dual_lshrrev_b32 v3, 16, v6 :: v_dual_mov_b32 v5, 0
    dd 0xbf870091    ; 04dc0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4c100303    ; 04dc4: v_sub_nc_u32_e32 v8, v3, v1
    dd 0x7c981090    ; 04dc8: v_cmp_gt_u32_e32 vcc_lo, 16, v8
    dd 0x26061090    ; 04dcc: v_min_u32_e32 v3, 16, v8
    dd 0xbf880f9f    ; 04dd0: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x01000000, 0x0000000a    ; 04dd4: global_store_b128 v[10:11], v[2:5], off
    dd 0xbfc50000    ; 04de0: s_wait_xcnt 0x0
    dd 0x8b7e6a7e    ; 04de4: s_and_b32 exec_lo, exec_lo, vcc_lo
    dd 0xbfa5005d    ; 04de8: s_cbranch_execz 93
    dd 0x4a020683    ; 04dec: v_add_nc_u32_e32 v1, 3, v3
    dd 0xbf88ff83    ; 04df0: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf8700a1    ; 04df4: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x360a029c    ; 04df8: v_and_b32_e32 v5, 28, v1
    dd 0xbe80007e    ; 04dfc: s_mov_b32 s0, exec_lo
    dd 0x7d920b03    ; 04e00: v_cmpx_lt_u32_e32 v3, v5
    dd 0xbfa50022    ; 04e04: s_cbranch_execz 34
    dd 0x4c020b03    ; 04e08: v_sub_nc_u32_e32 v1, v3, v5
    dd 0x7c981090    ; 04e0c: v_cmp_gt_u32_e32 vcc_lo, 16, v8
    dd 0x7e060280    ; 04e10: v_mov_b32_e32 v3, 0
    dd 0xbe810080    ; 04e14: s_mov_b32 s1, 0
    dd 0x02041090    ; 04e18: v_cndmask_b32_e32 v2, 16, v8, vcc_lo
    dd 0xbf870091    ; 04e1c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x30040482    ; 04e20: v_lshlrev_b32_e32 v2, 2, v2
    dd 0xd6fa0006, 0x0409ff04, 0x000000d0    ; 04e24: v_mad_nc_u64_u32 v[6:7], v4, 0xd0, v[2:3]
    dd 0xbf870091    ; 04e30: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x500c0c3a    ; 04e34: v_add_nc_u64_e32 v[6:7], s[58:59], v[6:7]
    dd 0x500c0cff, 0x00000050    ; 04e38: v_add_nc_u64_e32 v[6:7], 0x50, v[6:7]
    dd 0xbf880f9f    ; 04e40: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850002    ; 04e44: s_clause 0x2
    dd 0xee06807c, 0x00000000, 0xffffc006    ; 04e48: global_store_b32 v[6:7], v0, off offset:-64
    dd 0xee06807c, 0x01800000, 0x00000006    ; 04e54: global_store_b32 v[6:7], v3, off
    dd 0xee06807c, 0x01800000, 0x00004006    ; 04e60: global_store_b32 v[6:7], v3, off offset:64
    dd 0xbfc50000    ; 04e6c: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 04e70: s_wait_alu depctr_vm_vsrc(0)
    dd 0x500c0c84    ; 04e74: v_add_nc_u64_e32 v[6:7], 4, v[6:7]
    dd 0xd7000201, 0x02010301    ; 04e78: v_add_co_u32 v1, s2, v1, 1
    dd 0x8c010102    ; 04e80: s_or_b32 s1, s2, s1
    dd 0xbf870009    ; 04e84: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x917e017e    ; 04e88: s_and_not1_b32 exec_lo, exec_lo, s1
    dd 0xbfa6ffec    ; 04e8c: s_cbranch_execnz 65516
    dd 0x8c7e007e    ; 04e90: s_or_b32 exec_lo, exec_lo, s0
    dd 0x7c980a90    ; 04e94: v_cmp_gt_u32_e32 vcc_lo, 16, v5
    dd 0x8b7e6a7e    ; 04e98: s_and_b32 exec_lo, exec_lo, vcc_lo
    dd 0xbfa50030    ; 04e9c: s_cbranch_execz 48
    dd 0xca200100, 0x010e0ac4    ; 04ea0: v_dual_mov_b32 v1, v0 :: v_dual_add_nc_u32 v14, -4, v5
    dd 0x7e040300    ; 04ea8: v_mov_b32_e32 v2, v0
    dd 0x7c981090    ; 04eac: v_cmp_gt_u32_e32 vcc_lo, 16, v8
    dd 0xbfc00000    ; 04eb0: s_wait_loadcnt 0x0
    dd 0xcf208100, 0x00000080, 0x11000003    ; 04eb4: v_dual_mov_b32 v3, v0 :: v_dual_mov_b32 v17, 0
    dd 0xbe800080    ; 04ec0: s_mov_b32 s0, 0
    dd 0xbf8704c9    ; 04ec4: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_3) | instid1(SALU_CYCLE_1)
    dd 0xbe810000    ; 04ec8: s_mov_b32 s1, s0
    dd 0x020a1090    ; 04ecc: v_cndmask_b32_e32 v5, 16, v8, vcc_lo
    dd 0xbe820000    ; 04ed0: s_mov_b32 s2, s0
    dd 0xbe830000    ; 04ed4: s_mov_b32 s3, s0
    dd 0x7e103a02    ; 04ed8: v_mov_b64_e32 v[8:9], s[2:3]
    dd 0x7e0c3a00    ; 04edc: v_mov_b64_e32 v[6:7], s[0:1]
    dd 0xd6460005, 0x02310505    ; 04ee0: v_lshl_add_u32 v5, v5, 2, 12
    dd 0xbf870091    ; 04ee8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x36200aff, 0x000000f0    ; 04eec: v_and_b32_e32 v16, 0xf0, v5
    dd 0xd6fa0004, 0x0441ff04, 0x000000d0    ; 04ef4: v_mad_nc_u64_u32 v[4:5], v4, 0xd0, v[16:17]
    dd 0xbf870091    ; 04f00: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x5008083a    ; 04f04: v_add_nc_u64_e32 v[4:5], s[58:59], v[4:5]
    dd 0x500808ff, 0x00000050    ; 04f08: v_add_nc_u64_e32 v[4:5], 0x50, v[4:5]
    dd 0xbf880f9f    ; 04f10: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850002    ; 04f14: s_clause 0x2
    dd 0xee07407c, 0x00000000, 0xffffc004    ; 04f18: global_store_b128 v[4:5], v[0:3], off offset:-64
    dd 0xee07407c, 0x03000000, 0x00000004    ; 04f24: global_store_b128 v[4:5], v[6:9], off
    dd 0xee07407c, 0x03000000, 0x00004004    ; 04f30: global_store_b128 v[4:5], v[6:9], off offset:64
    dd 0xbfc50000    ; 04f3c: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 04f40: s_wait_alu depctr_vm_vsrc(0)
    dd 0x50080890    ; 04f44: v_add_nc_u64_e32 v[4:5], 16, v[4:5]
    dd 0x4a1c1c84    ; 04f48: v_add_nc_u32_e32 v14, 4, v14
    dd 0xbf8704a1    ; 04f4c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x7c921c8b    ; 04f50: v_cmp_lt_u32_e32 vcc_lo, 11, v14
    dd 0x8c00006a    ; 04f54: s_or_b32 s0, vcc_lo, s0
    dd 0x917e007e    ; 04f58: s_and_not1_b32 exec_lo, exec_lo, s0
    dd 0xbfa6ffec    ; 04f5c: s_cbranch_execnz 65516
    dd 0x8c7e047e    ; 04f60: s_or_b32 exec_lo, exec_lo, s4
    dd 0xbf88ff83    ; 04f64: s_wait_alu depctr_vm_vsrc(0)
    dd 0xca220080, 0x03021a82    ; 04f68: v_dual_mov_b32 v3, 0 :: v_dual_lshlrev_b32 v2, 2, v13
    dd 0xbf870001    ; 04f70: s_delay_alu instid0(VALU_DEP_1)
    dd 0x5004050a    ; 04f74: v_add_nc_u64_e32 v[2:3], v[10:11], v[2:3]
    dd 0xbf880f9f    ; 04f78: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850002    ; 04f7c: s_clause 0x2
    dd 0xee06807c, 0x00000000, 0x00001002    ; 04f80: global_store_b32 v[2:3], v0, off offset:16
    dd 0xee06807c, 0x07800000, 0x00005002    ; 04f8c: global_store_b32 v[2:3], v15, off offset:80
    dd 0xee06807c, 0x06000000, 0x00009002    ; 04f98: global_store_b32 v[2:3], v12, off offset:144
    dd 0xbfb60003    ; 04fa4: s_sendmsg sendmsg(MSG_DEALLOC_VGPRS)
    dd 0xbfb00000    ; 04fa8: s_endpgm
    dd 0xbf88ff83    ; 04fac: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf552085, 0x0000009f, 0x01400033    ; 04fb0: v_dual_lshrrev_b32 v51, 5, v0 :: v_dual_bitop2_b32 v1, 31, v0 bitop3:0x40
    dd 0xbf42f244    ; 04fbc: s_cmp_eq_f32 s68, 1.0
    dd 0xbe9a003c    ; 04fc0: s_mov_b32 s26, s60
    dd 0xbf870001    ; 04fc4: s_delay_alu instid0(VALU_DEP_1)
    dd 0xcf410022, 0x00330024, 0x0200010c    ; 04fc8: v_dual_add_nc_u32 v12, s34, v51 :: v_dual_add_nc_u32 v2, s36, v1
    dd 0x160866ff, 0x000000c4    ; 04fd4: v_mul_u32_u24_e32 v4, 0xc4, v51
    dd 0x980080c1    ; 04fdc: s_cselect_b32 s0, -1, 0
    dd 0xbe84007e    ; 04fe0: s_mov_b32 s4, exec_lo
    dd 0x7d88183c    ; 04fe4: v_cmpx_gt_i32_e32 s60, v12
    dd 0xbfa501a3    ; 04fe8: s_cbranch_execz 419
    dd 0x340a189f    ; 04fec: v_ashrrev_i32_e32 v5, 31, v12
    dd 0xbe85007e    ; 04ff0: s_mov_b32 s5, exec_lo
    dd 0x7d88043d    ; 04ff4: v_cmpx_gt_i32_e32 s61, v2
    dd 0xbfa500ca    ; 04ff8: s_cbranch_execz 202
    dd 0xd6460003, 0x04110501    ; 04ffc: v_lshl_add_u32 v3, v1, 2, v4
    dd 0xbf880f9f    ; 05004: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d80000, 0x06000003    ; 05008: ds_load_b32 v6, v3
    dd 0xd8d80c40, 0x07000003    ; 05010: ds_load_b32 v7, v3 offset:3136
    dd 0xd8d81880, 0x08000003    ; 05018: ds_load_b32 v8, v3 offset:6272
    dd 0xd8d824c0, 0x09000003    ; 05020: ds_load_b32 v9, v3 offset:9408
    dd 0xd8d83100, 0x0a000003    ; 05028: ds_load_b32 v10, v3 offset:12544
    dd 0xd8d83d40, 0x0b000003    ; 05030: ds_load_b32 v11, v3 offset:15680
    dd 0xd8d84980, 0x0d000003    ; 05038: ds_load_b32 v13, v3 offset:18816
    dd 0xbf88ff83    ; 05040: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd8d855c0, 0x03000003    ; 05044: ds_load_b32 v3, v3 offset:21952
    dd 0xbfc60007    ; 0504c: s_wait_dscnt 0x7
    dd 0x060c0c80    ; 05050: v_add_f32_e32 v6, 0, v6
    dd 0xbfc60006    ; 05054: s_wait_dscnt 0x6
    dd 0xbf8700a1    ; 05058: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x060c0f06    ; 0505c: v_add_f32_e32 v6, v6, v7
    dd 0xbfc60005    ; 05060: s_wait_dscnt 0x5
    dd 0x060c1106    ; 05064: v_add_f32_e32 v6, v6, v8
    dd 0xbfc60004    ; 05068: s_wait_dscnt 0x4
    dd 0xbf8700a1    ; 0506c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x060c1306    ; 05070: v_add_f32_e32 v6, v6, v9
    dd 0xbfc60003    ; 05074: s_wait_dscnt 0x3
    dd 0x060c1506    ; 05078: v_add_f32_e32 v6, v6, v10
    dd 0xbfc60002    ; 0507c: s_wait_dscnt 0x2
    dd 0xbf8700a1    ; 05080: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x060c1706    ; 05084: v_add_f32_e32 v6, v6, v11
    dd 0xbfc60001    ; 05088: s_wait_dscnt 0x1
    dd 0x060c1b06    ; 0508c: v_add_f32_e32 v6, v6, v13
    dd 0xbfc60000    ; 05090: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 05094: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870091    ; 05098: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06060706    ; 0509c: v_add_f32_e32 v3, v6, v3
    dd 0xd6fc7c06, 0x040c8844    ; 050a0: v_div_scale_f32 v6, null, s68, s68, v3
    dd 0xd6fc6a07, 0x040c8903    ; 050a8: v_div_scale_f32 v7, vcc_lo, v3, s68, v3
    dd 0xbf8702a2    ; 050b0: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(TRANS32_DEP_1)
    dd 0x7e105506    ; 050b4: v_rcp_f32_e32 v8, v6
    dd 0x7e000000    ; 050b8: v_nop
    dd 0xd6130009, 0x23ca1106    ; 050bc: v_fma_f32 v9, -v6, v8, 1.0
    dd 0xbf870091    ; 050c4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x56101109    ; 050c8: v_fmac_f32_e32 v8, v9, v8
    dd 0x10121107    ; 050cc: v_mul_f32_e32 v9, v7, v8
    dd 0xbf870091    ; 050d0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd613000a, 0x241e1306    ; 050d4: v_fma_f32 v10, -v6, v9, v7
    dd 0x5612110a    ; 050dc: v_fmac_f32_e32 v9, v10, v8
    dd 0xbf870091    ; 050e0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6130006, 0x241e1306    ; 050e4: v_fma_f32 v6, -v6, v9, v7
    dd 0xd6370006, 0x04261106    ; 050ec: v_div_fmas_f32 v6, v6, v8, v9
    dd 0xbf870091    ; 050f4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6270006, 0x040c8906    ; 050f8: v_div_fixup_f32 v6, v6, s68, v3
    dd 0xd5010006, 0x00020706    ; 05100: v_cndmask_b32_e64 v6, v6, v3, s0
    dd 0xbe82007e    ; 05108: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 0510c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d3c0cff, 0x41a00000    ; 05110: v_cmpx_nlt_f32_e32 0x41a00000, v6
    dd 0xbfa50050    ; 05118: s_cbranch_execz 80
    dd 0xd5080103, 0x0201ff06, 0xbfb8aa3b    ; 0511c: v_mul_f32_e64 v3, |v6|, 0xbfb8aa3b
    dd 0xd41b016a, 0x0201ff06, 0x42ce8ed0    ; 05128: v_cmp_ngt_f32_e64 vcc_lo, |v6|, 0x42ce8ed0
    dd 0xd41e0101, 0x0201ff06, 0xc2b17218    ; 05134: v_cmp_nlt_f32_e64 s1, |v6|, 0xc2b17218
    dd 0xbf870123    ; 05140: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x7e104703    ; 05144: v_rndne_f32_e32 v8, v3
    dd 0xd6130109, 0x840dff06, 0xbfb8aa3b    ; 05148: v_fma_f32 v9, |v6|, 0xbfb8aa3b, -v3
    dd 0x08061103    ; 05154: v_sub_f32_e32 v3, v3, v8
    dd 0xbf870122    ; 05158: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xd6130109, 0x0425ff06, 0xb2a5705f    ; 0515c: v_fma_f32 v9, |v6|, 0xb2a5705f, v9
    dd 0x7e101108    ; 05168: v_cvt_i32_f32_e32 v8, v8
    dd 0x06061303    ; 0516c: v_add_f32_e32 v3, v3, v9
    dd 0xbf8702a1    ; 05170: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(TRANS32_DEP_1)
    dd 0x7e064b03    ; 05174: v_exp_f32_e32 v3, v3
    dd 0x7e000000    ; 05178: v_nop
    dd 0xd71c0003, 0x02021103    ; 0517c: v_ldexp_f32 v3, v3, v8
    dd 0xbf870091    ; 05184: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x02060680    ; 05188: v_cndmask_b32_e32 v3, 0, v3, vcc_lo
    dd 0xd5010003, 0x000606ff, 0x7f800000    ; 0518c: v_cndmask_b32_e64 v3, 0x7f800000, v3, s1
    dd 0xbe81007e    ; 05198: s_mov_b32 s1, exec_lo
    dd 0xbf870001    ; 0519c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d3606ff, 0x3c23d70a    ; 051a0: v_cmpx_ngt_f32_e32 0x3c23d70a, v3
    dd 0x8d01017e    ; 051a8: s_xor_b32 s1, exec_lo, s1
    dd 0xbfa5001e    ; 051ac: s_cbranch_execz 30
    dd 0x060e06f2    ; 051b0: v_add_f32_e32 v7, 1.0, v3
    dd 0xbf870131    ; 051b4: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0x7c280eff, 0x00800000    ; 051b8: v_cmp_gt_f32_e32 vcc_lo, 0x800000, v7
    dd 0xd5010008, 0x01a94080    ; 051c0: v_cndmask_b32_e64 v8, 0, 32, vcc_lo
    dd 0xd5010009, 0x01a9fe80, 0x41b17218    ; 051c8: v_cndmask_b32_e64 v9, 0, 0x41b17218, vcc_lo
    dd 0xd71c0007, 0x02021107    ; 051d4: v_ldexp_f32 v7, v7, v8
    dd 0xbf8702a1    ; 051dc: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(TRANS32_DEP_1)
    dd 0x7e0e4f07    ; 051e0: v_log_f32_e32 v7, v7
    dd 0x7e000000    ; 051e4: v_nop
    dd 0x10100eff, 0x3f317217    ; 051e8: v_mul_f32_e32 v8, 0x3f317217, v7
    dd 0xd411016a, 0x0201ff07, 0x7f800000    ; 051f0: v_cmp_lt_f32_e64 vcc_lo, |v7|, 0x7f800000
    dd 0xbf870092    ; 051fc: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd613000a, 0x8421ff07, 0x3f317217    ; 05200: v_fma_f32 v10, v7, 0x3f317217, -v8
    dd 0x58141507, 0x3377d1cf    ; 0520c: v_fmamk_f32 v10, v7, 0x3377d1cf, v10
    dd 0xbf870091    ; 05214: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06101508    ; 05218: v_add_f32_e32 v8, v8, v10
    dd 0x020e1107    ; 0521c: v_cndmask_b32_e32 v7, v7, v8, vcc_lo
    dd 0xbf870001    ; 05220: s_delay_alu instid0(VALU_DEP_1)
    dd 0x080e1307    ; 05224: v_sub_f32_e32 v7, v7, v9
    dd 0xbe813001    ; 05228: s_and_not1_saveexec_b32 s1, s1
    dd 0x100e06ff, 0xbeaaaaab    ; 0522c: v_mul_f32_e32 v7, 0xbeaaaaab, v3
    dd 0xbf870091    ; 05234: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x060e0ef0    ; 05238: v_add_f32_e32 v7, 0.5, v7
    dd 0x100e0f03    ; 0523c: v_mul_f32_e32 v7, v3, v7
    dd 0xbf870091    ; 05240: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x080e0ef2    ; 05244: v_sub_f32_e32 v7, 1.0, v7
    dd 0x100e0f03    ; 05248: v_mul_f32_e32 v7, v3, v7
    dd 0x8c7e017e    ; 0524c: s_or_b32 exec_lo, exec_lo, s1
    dd 0x2c060c80    ; 05250: v_max_num_f32_e32 v3, 0, v6
    dd 0xbf870001    ; 05254: s_delay_alu instid0(VALU_DEP_1)
    dd 0x060c0f03    ; 05258: v_add_f32_e32 v6, v3, v7
    dd 0x8c7e027e    ; 0525c: s_or_b32 exec_lo, exec_lo, s2
    dd 0xd6fa0008, 0x02007b0c    ; 05260: v_mad_nc_u64_u32 v[8:9], v12, s61, 0
    dd 0x3406049f    ; 05268: v_ashrrev_i32_e32 v3, 31, v2
    dd 0xbf870223    ; 0526c: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0x7c280cff, 0x0f800000    ; 05270: v_cmp_gt_f32_e32 vcc_lo, 0xf800000, v6
    dd 0x100e0cff, 0x4f800000    ; 05278: v_mul_f32_e32 v7, 0x4f800000, v6
    dd 0xd6350009, 0x04247b05    ; 05280: v_mad_u32 v9, v5, s61, v9
    dd 0xbf870092    ; 05288: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x02140f06    ; 0528c: v_cndmask_b32_e32 v10, v6, v7, vcc_lo
    dd 0x7e16670a    ; 05290: v_sqrt_f32_e32 v11, v10
    dd 0xd47e0001, 0x0201ff0a, 0x00000260    ; 05294: v_cmp_class_f32_e64 s1, v10, 0x260
    dd 0xbf870093    ; 052a0: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6520006, 0x00c90508    ; 052a4: v_lshl_add_u64 v[6:7], v[8:9], 2, s[50:51]
    dd 0xd6520006, 0x04190502    ; 052ac: v_lshl_add_u64 v[6:7], v[2:3], 2, v[6:7]
    dd 0xbf870095    ; 052b4: s_delay_alu instid0(TRANS32_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf4100c1, 0x000b0081, 0x08000b03    ; 052b8: v_dual_add_nc_u32 v3, -1, v11 :: v_dual_add_nc_u32 v8, 1, v11
    dd 0xcf4d3103, 0x0a0b1308, 0x0d0a0b09    ; 052c4: v_dual_fma_f32 v9, -v3, v11, v10 :: v_dual_fma_f32 v13, -v8, v11, v10
    dd 0xbf870111    ; 052d0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd4160002, 0x02021280    ; 052d4: v_cmp_ge_f32_e64 s2, 0, v9
    dd 0xd4110003, 0x02021a80    ; 052dc: v_cmp_lt_f32_e64 s3, 0, v13
    dd 0xbf870092    ; 052e4: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010003, 0x000a070b    ; 052e8: v_cndmask_b32_e64 v3, v11, v3, s2
    dd 0xd5010003, 0x000e1103    ; 052f0: v_cndmask_b32_e64 v3, v3, v8, s3
    dd 0xbf870091    ; 052f8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x101006ff, 0x37800000    ; 052fc: v_mul_f32_e32 v8, 0x37800000, v3
    dd 0x02061103    ; 05304: v_cndmask_b32_e32 v3, v3, v8, vcc_lo
    dd 0xbf870001    ; 05308: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd5010003, 0x00061503    ; 0530c: v_cndmask_b32_e64 v3, v3, v10, s1
    dd 0xbf880f9f    ; 05314: s_wait_alu depctr_va_vdst(0)
    dd 0xee06807c, 0x01880000, 0x00000006    ; 05318: global_store_b32 v[6:7], v3, off scope:SCOPE_DEV
    dd 0xbfc50000    ; 05324: s_wait_xcnt 0x0
    dd 0x8c7e057e    ; 05328: s_or_b32 exec_lo, exec_lo, s5
    dd 0x7c980290    ; 0532c: v_cmp_gt_u32_e32 vcc_lo, 16, v1
    dd 0x8b7e6a7e    ; 05330: s_and_b32 exec_lo, exec_lo, vcc_lo
    dd 0xbfa500d0    ; 05334: s_cbranch_execz 208
    dd 0xbf88ff83    ; 05338: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a0604a0    ; 0533c: v_add_nc_u32_e32 v3, 32, v2
    dd 0xbf870001    ; 05340: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7c88063d    ; 05344: v_cmp_gt_i32_e32 vcc_lo, s61, v3
    dd 0x8b7e6a7e    ; 05348: s_and_b32 exec_lo, exec_lo, vcc_lo
    dd 0xbfa500ca    ; 0534c: s_cbranch_execz 202
    dd 0xd6460003, 0x04110501    ; 05350: v_lshl_add_u32 v3, v1, 2, v4
    dd 0xbf880f9f    ; 05358: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d80080, 0x06000003    ; 0535c: ds_load_b32 v6, v3 offset:128
    dd 0xd8d80cc0, 0x07000003    ; 05364: ds_load_b32 v7, v3 offset:3264
    dd 0xd8d81900, 0x08000003    ; 0536c: ds_load_b32 v8, v3 offset:6400
    dd 0xd8d82540, 0x09000003    ; 05374: ds_load_b32 v9, v3 offset:9536
    dd 0xd8d83180, 0x0a000003    ; 0537c: ds_load_b32 v10, v3 offset:12672
    dd 0xd8d83dc0, 0x0b000003    ; 05384: ds_load_b32 v11, v3 offset:15808
    dd 0xd8d84a00, 0x0d000003    ; 0538c: ds_load_b32 v13, v3 offset:18944
    dd 0xbf88ff83    ; 05394: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd8d85640, 0x03000003    ; 05398: ds_load_b32 v3, v3 offset:22080
    dd 0xbfc60007    ; 053a0: s_wait_dscnt 0x7
    dd 0x060c0c80    ; 053a4: v_add_f32_e32 v6, 0, v6
    dd 0xbfc60006    ; 053a8: s_wait_dscnt 0x6
    dd 0xbf8700a1    ; 053ac: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x060c0f06    ; 053b0: v_add_f32_e32 v6, v6, v7
    dd 0xbfc60005    ; 053b4: s_wait_dscnt 0x5
    dd 0x060c1106    ; 053b8: v_add_f32_e32 v6, v6, v8
    dd 0xbfc60004    ; 053bc: s_wait_dscnt 0x4
    dd 0xbf8700a1    ; 053c0: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x060c1306    ; 053c4: v_add_f32_e32 v6, v6, v9
    dd 0xbfc60003    ; 053c8: s_wait_dscnt 0x3
    dd 0x060c1506    ; 053cc: v_add_f32_e32 v6, v6, v10
    dd 0xbfc60002    ; 053d0: s_wait_dscnt 0x2
    dd 0xbf8700a1    ; 053d4: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x060c1706    ; 053d8: v_add_f32_e32 v6, v6, v11
    dd 0xbfc60001    ; 053dc: s_wait_dscnt 0x1
    dd 0x060c1b06    ; 053e0: v_add_f32_e32 v6, v6, v13
    dd 0xbfc60000    ; 053e4: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 053e8: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870091    ; 053ec: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06060706    ; 053f0: v_add_f32_e32 v3, v6, v3
    dd 0xd6fc7c06, 0x040c8844    ; 053f4: v_div_scale_f32 v6, null, s68, s68, v3
    dd 0xd6fc6a07, 0x040c8903    ; 053fc: v_div_scale_f32 v7, vcc_lo, v3, s68, v3
    dd 0xbf8702a2    ; 05404: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(TRANS32_DEP_1)
    dd 0x7e105506    ; 05408: v_rcp_f32_e32 v8, v6
    dd 0x7e000000    ; 0540c: v_nop
    dd 0xd6130009, 0x23ca1106    ; 05410: v_fma_f32 v9, -v6, v8, 1.0
    dd 0xbf870091    ; 05418: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x56101109    ; 0541c: v_fmac_f32_e32 v8, v9, v8
    dd 0x10121107    ; 05420: v_mul_f32_e32 v9, v7, v8
    dd 0xbf870091    ; 05424: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd613000a, 0x241e1306    ; 05428: v_fma_f32 v10, -v6, v9, v7
    dd 0x5612110a    ; 05430: v_fmac_f32_e32 v9, v10, v8
    dd 0xbf870091    ; 05434: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6130006, 0x241e1306    ; 05438: v_fma_f32 v6, -v6, v9, v7
    dd 0xd6370006, 0x04261106    ; 05440: v_div_fmas_f32 v6, v6, v8, v9
    dd 0xbf870091    ; 05448: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6270006, 0x040c8906    ; 0544c: v_div_fixup_f32 v6, v6, s68, v3
    dd 0xd5010006, 0x00020706    ; 05454: v_cndmask_b32_e64 v6, v6, v3, s0
    dd 0xbe82007e    ; 0545c: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 05460: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d3c0cff, 0x41a00000    ; 05464: v_cmpx_nlt_f32_e32 0x41a00000, v6
    dd 0xbfa50050    ; 0546c: s_cbranch_execz 80
    dd 0xd5080103, 0x0201ff06, 0xbfb8aa3b    ; 05470: v_mul_f32_e64 v3, |v6|, 0xbfb8aa3b
    dd 0xd41b016a, 0x0201ff06, 0x42ce8ed0    ; 0547c: v_cmp_ngt_f32_e64 vcc_lo, |v6|, 0x42ce8ed0
    dd 0xd41e0101, 0x0201ff06, 0xc2b17218    ; 05488: v_cmp_nlt_f32_e64 s1, |v6|, 0xc2b17218
    dd 0xbf870123    ; 05494: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x7e104703    ; 05498: v_rndne_f32_e32 v8, v3
    dd 0xd6130109, 0x840dff06, 0xbfb8aa3b    ; 0549c: v_fma_f32 v9, |v6|, 0xbfb8aa3b, -v3
    dd 0x08061103    ; 054a8: v_sub_f32_e32 v3, v3, v8
    dd 0xbf870122    ; 054ac: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xd6130109, 0x0425ff06, 0xb2a5705f    ; 054b0: v_fma_f32 v9, |v6|, 0xb2a5705f, v9
    dd 0x7e101108    ; 054bc: v_cvt_i32_f32_e32 v8, v8
    dd 0x06061303    ; 054c0: v_add_f32_e32 v3, v3, v9
    dd 0xbf8702a1    ; 054c4: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(TRANS32_DEP_1)
    dd 0x7e064b03    ; 054c8: v_exp_f32_e32 v3, v3
    dd 0x7e000000    ; 054cc: v_nop
    dd 0xd71c0003, 0x02021103    ; 054d0: v_ldexp_f32 v3, v3, v8
    dd 0xbf870091    ; 054d8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x02060680    ; 054dc: v_cndmask_b32_e32 v3, 0, v3, vcc_lo
    dd 0xd5010003, 0x000606ff, 0x7f800000    ; 054e0: v_cndmask_b32_e64 v3, 0x7f800000, v3, s1
    dd 0xbe81007e    ; 054ec: s_mov_b32 s1, exec_lo
    dd 0xbf870001    ; 054f0: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d3606ff, 0x3c23d70a    ; 054f4: v_cmpx_ngt_f32_e32 0x3c23d70a, v3
    dd 0x8d01017e    ; 054fc: s_xor_b32 s1, exec_lo, s1
    dd 0xbfa5001e    ; 05500: s_cbranch_execz 30
    dd 0x060e06f2    ; 05504: v_add_f32_e32 v7, 1.0, v3
    dd 0xbf870131    ; 05508: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0x7c280eff, 0x00800000    ; 0550c: v_cmp_gt_f32_e32 vcc_lo, 0x800000, v7
    dd 0xd5010008, 0x01a94080    ; 05514: v_cndmask_b32_e64 v8, 0, 32, vcc_lo
    dd 0xd5010009, 0x01a9fe80, 0x41b17218    ; 0551c: v_cndmask_b32_e64 v9, 0, 0x41b17218, vcc_lo
    dd 0xd71c0007, 0x02021107    ; 05528: v_ldexp_f32 v7, v7, v8
    dd 0xbf8702a1    ; 05530: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(TRANS32_DEP_1)
    dd 0x7e0e4f07    ; 05534: v_log_f32_e32 v7, v7
    dd 0x7e000000    ; 05538: v_nop
    dd 0x10100eff, 0x3f317217    ; 0553c: v_mul_f32_e32 v8, 0x3f317217, v7
    dd 0xd411016a, 0x0201ff07, 0x7f800000    ; 05544: v_cmp_lt_f32_e64 vcc_lo, |v7|, 0x7f800000
    dd 0xbf870092    ; 05550: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd613000a, 0x8421ff07, 0x3f317217    ; 05554: v_fma_f32 v10, v7, 0x3f317217, -v8
    dd 0x58141507, 0x3377d1cf    ; 05560: v_fmamk_f32 v10, v7, 0x3377d1cf, v10
    dd 0xbf870091    ; 05568: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06101508    ; 0556c: v_add_f32_e32 v8, v8, v10
    dd 0x020e1107    ; 05570: v_cndmask_b32_e32 v7, v7, v8, vcc_lo
    dd 0xbf870001    ; 05574: s_delay_alu instid0(VALU_DEP_1)
    dd 0x080e1307    ; 05578: v_sub_f32_e32 v7, v7, v9
    dd 0xbe813001    ; 0557c: s_and_not1_saveexec_b32 s1, s1
    dd 0x100e06ff, 0xbeaaaaab    ; 05580: v_mul_f32_e32 v7, 0xbeaaaaab, v3
    dd 0xbf870091    ; 05588: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x060e0ef0    ; 0558c: v_add_f32_e32 v7, 0.5, v7
    dd 0x100e0f03    ; 05590: v_mul_f32_e32 v7, v3, v7
    dd 0xbf870091    ; 05594: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x080e0ef2    ; 05598: v_sub_f32_e32 v7, 1.0, v7
    dd 0x100e0f03    ; 0559c: v_mul_f32_e32 v7, v3, v7
    dd 0x8c7e017e    ; 055a0: s_or_b32 exec_lo, exec_lo, s1
    dd 0x2c060c80    ; 055a4: v_max_num_f32_e32 v3, 0, v6
    dd 0xbf870001    ; 055a8: s_delay_alu instid0(VALU_DEP_1)
    dd 0x060c0f03    ; 055ac: v_add_f32_e32 v6, v3, v7
    dd 0x8c7e027e    ; 055b0: s_or_b32 exec_lo, exec_lo, s2
    dd 0xd6fa0008, 0x02007b0c    ; 055b4: v_mad_nc_u64_u32 v[8:9], v12, s61, 0
    dd 0x3406049f    ; 055bc: v_ashrrev_i32_e32 v3, 31, v2
    dd 0xbf870223    ; 055c0: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0x7c280cff, 0x0f800000    ; 055c4: v_cmp_gt_f32_e32 vcc_lo, 0xf800000, v6
    dd 0x100e0cff, 0x4f800000    ; 055cc: v_mul_f32_e32 v7, 0x4f800000, v6
    dd 0xd6350009, 0x04247b05    ; 055d4: v_mad_u32 v9, v5, s61, v9
    dd 0xbf870092    ; 055dc: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x020a0f06    ; 055e0: v_cndmask_b32_e32 v5, v6, v7, vcc_lo
    dd 0x7e146705    ; 055e4: v_sqrt_f32_e32 v10, v5
    dd 0xd47e0001, 0x0201ff05, 0x00000260    ; 055e8: v_cmp_class_f32_e64 s1, v5, 0x260
    dd 0xbf870093    ; 055f4: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6520006, 0x00c90508    ; 055f8: v_lshl_add_u64 v[6:7], v[8:9], 2, s[50:51]
    dd 0xd6520006, 0x04190502    ; 05600: v_lshl_add_u64 v[6:7], v[2:3], 2, v[6:7]
    dd 0xbf870095    ; 05608: s_delay_alu instid0(TRANS32_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf4100c1, 0x000a0081, 0x08000a03    ; 0560c: v_dual_add_nc_u32 v3, -1, v10 :: v_dual_add_nc_u32 v8, 1, v10
    dd 0xcf4d3103, 0x050a1308, 0x0b050a09    ; 05618: v_dual_fma_f32 v9, -v3, v10, v5 :: v_dual_fma_f32 v11, -v8, v10, v5
    dd 0xbf870111    ; 05624: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd4160002, 0x02021280    ; 05628: v_cmp_ge_f32_e64 s2, 0, v9
    dd 0xd4110003, 0x02021680    ; 05630: v_cmp_lt_f32_e64 s3, 0, v11
    dd 0xbf870092    ; 05638: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010003, 0x000a070a    ; 0563c: v_cndmask_b32_e64 v3, v10, v3, s2
    dd 0xd5010003, 0x000e1103    ; 05644: v_cndmask_b32_e64 v3, v3, v8, s3
    dd 0xbf870091    ; 0564c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x101006ff, 0x37800000    ; 05650: v_mul_f32_e32 v8, 0x37800000, v3
    dd 0x02061103    ; 05658: v_cndmask_b32_e32 v3, v3, v8, vcc_lo
    dd 0xbf870001    ; 0565c: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd5010003, 0x00060b03    ; 05660: v_cndmask_b32_e64 v3, v3, v5, s1
    dd 0xbf880f9f    ; 05668: s_wait_alu depctr_va_vdst(0)
    dd 0xee06807c, 0x01880000, 0x00008006    ; 0566c: global_store_b32 v[6:7], v3, off offset:128 scope:SCOPE_DEV
    dd 0xbfc50000    ; 05678: s_wait_xcnt 0x0
    dd 0x8c7e047e    ; 0567c: s_or_b32 exec_lo, exec_lo, s4
    dd 0x4a0a1888    ; 05680: v_add_nc_u32_e32 v5, 8, v12
    dd 0xbe84007e    ; 05684: s_mov_b32 s4, exec_lo
    dd 0xbf870001    ; 05688: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d880a3c    ; 0568c: v_cmpx_gt_i32_e32 s60, v5
    dd 0xbfa501a6    ; 05690: s_cbranch_execz 422
    dd 0xbf88ff83    ; 05694: s_wait_alu depctr_vm_vsrc(0)
    dd 0x340c0a9f    ; 05698: v_ashrrev_i32_e32 v6, 31, v5
    dd 0xbe85007e    ; 0569c: s_mov_b32 s5, exec_lo
    dd 0x7d88043d    ; 056a0: v_cmpx_gt_i32_e32 s61, v2
    dd 0xbfa500cc    ; 056a4: s_cbranch_execz 204
    dd 0xd6460003, 0x04110501    ; 056a8: v_lshl_add_u32 v3, v1, 2, v4
    dd 0xbf880f9f    ; 056b0: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d80620, 0x07000003    ; 056b4: ds_load_b32 v7, v3 offset:1568
    dd 0xd8d81260, 0x08000003    ; 056bc: ds_load_b32 v8, v3 offset:4704
    dd 0xd8d81ea0, 0x09000003    ; 056c4: ds_load_b32 v9, v3 offset:7840
    dd 0xd8d82ae0, 0x0a000003    ; 056cc: ds_load_b32 v10, v3 offset:10976
    dd 0xd8d83720, 0x0b000003    ; 056d4: ds_load_b32 v11, v3 offset:14112
    dd 0xd8d84360, 0x0d000003    ; 056dc: ds_load_b32 v13, v3 offset:17248
    dd 0xbfc00000    ; 056e4: s_wait_loadcnt 0x0
    dd 0xd8d84fa0, 0x0e000003    ; 056e8: ds_load_b32 v14, v3 offset:20384
    dd 0xbf88ff83    ; 056f0: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd8d85be0, 0x03000003    ; 056f4: ds_load_b32 v3, v3 offset:23520
    dd 0xbfc60007    ; 056fc: s_wait_dscnt 0x7
    dd 0x060e0e80    ; 05700: v_add_f32_e32 v7, 0, v7
    dd 0xbfc60006    ; 05704: s_wait_dscnt 0x6
    dd 0xbf8700a1    ; 05708: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x060e1107    ; 0570c: v_add_f32_e32 v7, v7, v8
    dd 0xbfc60005    ; 05710: s_wait_dscnt 0x5
    dd 0x060e1307    ; 05714: v_add_f32_e32 v7, v7, v9
    dd 0xbfc60004    ; 05718: s_wait_dscnt 0x4
    dd 0xbf8700a1    ; 0571c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x060e1507    ; 05720: v_add_f32_e32 v7, v7, v10
    dd 0xbfc60003    ; 05724: s_wait_dscnt 0x3
    dd 0x060e1707    ; 05728: v_add_f32_e32 v7, v7, v11
    dd 0xbfc60002    ; 0572c: s_wait_dscnt 0x2
    dd 0xbf8700a1    ; 05730: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x060e1b07    ; 05734: v_add_f32_e32 v7, v7, v13
    dd 0xbfc60001    ; 05738: s_wait_dscnt 0x1
    dd 0x060e1d07    ; 0573c: v_add_f32_e32 v7, v7, v14
    dd 0xbfc60000    ; 05740: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 05744: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870091    ; 05748: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06060707    ; 0574c: v_add_f32_e32 v3, v7, v3
    dd 0xd6fc7c07, 0x040c8844    ; 05750: v_div_scale_f32 v7, null, s68, s68, v3
    dd 0xd6fc6a08, 0x040c8903    ; 05758: v_div_scale_f32 v8, vcc_lo, v3, s68, v3
    dd 0xbf8702a2    ; 05760: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(TRANS32_DEP_1)
    dd 0x7e125507    ; 05764: v_rcp_f32_e32 v9, v7
    dd 0x7e000000    ; 05768: v_nop
    dd 0xd613000a, 0x23ca1307    ; 0576c: v_fma_f32 v10, -v7, v9, 1.0
    dd 0xbf870091    ; 05774: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x5612130a    ; 05778: v_fmac_f32_e32 v9, v10, v9
    dd 0x10141308    ; 0577c: v_mul_f32_e32 v10, v8, v9
    dd 0xbf870091    ; 05780: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd613000b, 0x24221507    ; 05784: v_fma_f32 v11, -v7, v10, v8
    dd 0x5614130b    ; 0578c: v_fmac_f32_e32 v10, v11, v9
    dd 0xbf870091    ; 05790: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6130007, 0x24221507    ; 05794: v_fma_f32 v7, -v7, v10, v8
    dd 0xd6370007, 0x042a1307    ; 0579c: v_div_fmas_f32 v7, v7, v9, v10
    dd 0xbf870091    ; 057a4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6270007, 0x040c8907    ; 057a8: v_div_fixup_f32 v7, v7, s68, v3
    dd 0xd5010007, 0x00020707    ; 057b0: v_cndmask_b32_e64 v7, v7, v3, s0
    dd 0xbe82007e    ; 057b8: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 057bc: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d3c0eff, 0x41a00000    ; 057c0: v_cmpx_nlt_f32_e32 0x41a00000, v7
    dd 0xbfa50050    ; 057c8: s_cbranch_execz 80
    dd 0xd5080103, 0x0201ff07, 0xbfb8aa3b    ; 057cc: v_mul_f32_e64 v3, |v7|, 0xbfb8aa3b
    dd 0xd41b016a, 0x0201ff07, 0x42ce8ed0    ; 057d8: v_cmp_ngt_f32_e64 vcc_lo, |v7|, 0x42ce8ed0
    dd 0xd41e0101, 0x0201ff07, 0xc2b17218    ; 057e4: v_cmp_nlt_f32_e64 s1, |v7|, 0xc2b17218
    dd 0xbf870123    ; 057f0: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x7e124703    ; 057f4: v_rndne_f32_e32 v9, v3
    dd 0xd613010a, 0x840dff07, 0xbfb8aa3b    ; 057f8: v_fma_f32 v10, |v7|, 0xbfb8aa3b, -v3
    dd 0x08061303    ; 05804: v_sub_f32_e32 v3, v3, v9
    dd 0xbf870122    ; 05808: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xd613010a, 0x0429ff07, 0xb2a5705f    ; 0580c: v_fma_f32 v10, |v7|, 0xb2a5705f, v10
    dd 0x7e121109    ; 05818: v_cvt_i32_f32_e32 v9, v9
    dd 0x06061503    ; 0581c: v_add_f32_e32 v3, v3, v10
    dd 0xbf8702a1    ; 05820: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(TRANS32_DEP_1)
    dd 0x7e064b03    ; 05824: v_exp_f32_e32 v3, v3
    dd 0x7e000000    ; 05828: v_nop
    dd 0xd71c0003, 0x02021303    ; 0582c: v_ldexp_f32 v3, v3, v9
    dd 0xbf870091    ; 05834: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x02060680    ; 05838: v_cndmask_b32_e32 v3, 0, v3, vcc_lo
    dd 0xd5010003, 0x000606ff, 0x7f800000    ; 0583c: v_cndmask_b32_e64 v3, 0x7f800000, v3, s1
    dd 0xbe81007e    ; 05848: s_mov_b32 s1, exec_lo
    dd 0xbf870001    ; 0584c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d3606ff, 0x3c23d70a    ; 05850: v_cmpx_ngt_f32_e32 0x3c23d70a, v3
    dd 0x8d01017e    ; 05858: s_xor_b32 s1, exec_lo, s1
    dd 0xbfa5001e    ; 0585c: s_cbranch_execz 30
    dd 0x061006f2    ; 05860: v_add_f32_e32 v8, 1.0, v3
    dd 0xbf870131    ; 05864: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0x7c2810ff, 0x00800000    ; 05868: v_cmp_gt_f32_e32 vcc_lo, 0x800000, v8
    dd 0xd5010009, 0x01a94080    ; 05870: v_cndmask_b32_e64 v9, 0, 32, vcc_lo
    dd 0xd501000a, 0x01a9fe80, 0x41b17218    ; 05878: v_cndmask_b32_e64 v10, 0, 0x41b17218, vcc_lo
    dd 0xd71c0008, 0x02021308    ; 05884: v_ldexp_f32 v8, v8, v9
    dd 0xbf8702a1    ; 0588c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(TRANS32_DEP_1)
    dd 0x7e104f08    ; 05890: v_log_f32_e32 v8, v8
    dd 0x7e000000    ; 05894: v_nop
    dd 0x101210ff, 0x3f317217    ; 05898: v_mul_f32_e32 v9, 0x3f317217, v8
    dd 0xd411016a, 0x0201ff08, 0x7f800000    ; 058a0: v_cmp_lt_f32_e64 vcc_lo, |v8|, 0x7f800000
    dd 0xbf870092    ; 058ac: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd613000b, 0x8425ff08, 0x3f317217    ; 058b0: v_fma_f32 v11, v8, 0x3f317217, -v9
    dd 0x58161708, 0x3377d1cf    ; 058bc: v_fmamk_f32 v11, v8, 0x3377d1cf, v11
    dd 0xbf870091    ; 058c4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06121709    ; 058c8: v_add_f32_e32 v9, v9, v11
    dd 0x02101308    ; 058cc: v_cndmask_b32_e32 v8, v8, v9, vcc_lo
    dd 0xbf870001    ; 058d0: s_delay_alu instid0(VALU_DEP_1)
    dd 0x08101508    ; 058d4: v_sub_f32_e32 v8, v8, v10
    dd 0xbe813001    ; 058d8: s_and_not1_saveexec_b32 s1, s1
    dd 0x101006ff, 0xbeaaaaab    ; 058dc: v_mul_f32_e32 v8, 0xbeaaaaab, v3
    dd 0xbf870091    ; 058e4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x061010f0    ; 058e8: v_add_f32_e32 v8, 0.5, v8
    dd 0x10101103    ; 058ec: v_mul_f32_e32 v8, v3, v8
    dd 0xbf870091    ; 058f0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x081010f2    ; 058f4: v_sub_f32_e32 v8, 1.0, v8
    dd 0x10101103    ; 058f8: v_mul_f32_e32 v8, v3, v8
    dd 0x8c7e017e    ; 058fc: s_or_b32 exec_lo, exec_lo, s1
    dd 0x2c060e80    ; 05900: v_max_num_f32_e32 v3, 0, v7
    dd 0xbf870001    ; 05904: s_delay_alu instid0(VALU_DEP_1)
    dd 0x060e1103    ; 05908: v_add_f32_e32 v7, v3, v8
    dd 0x8c7e027e    ; 0590c: s_or_b32 exec_lo, exec_lo, s2
    dd 0xd6fa0008, 0x02007b05    ; 05910: v_mad_nc_u64_u32 v[8:9], v5, s61, 0
    dd 0x3406049f    ; 05918: v_ashrrev_i32_e32 v3, 31, v2
    dd 0xbf870223    ; 0591c: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0x7c280eff, 0x0f800000    ; 05920: v_cmp_gt_f32_e32 vcc_lo, 0xf800000, v7
    dd 0x10140eff, 0x4f800000    ; 05928: v_mul_f32_e32 v10, 0x4f800000, v7
    dd 0xd6350009, 0x04247b06    ; 05930: v_mad_u32 v9, v6, s61, v9
    dd 0xbf870092    ; 05938: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x020e1507    ; 0593c: v_cndmask_b32_e32 v7, v7, v10, vcc_lo
    dd 0x7e146707    ; 05940: v_sqrt_f32_e32 v10, v7
    dd 0xd47e0001, 0x0201ff07, 0x00000260    ; 05944: v_cmp_class_f32_e64 s1, v7, 0x260
    dd 0xbf870093    ; 05950: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6520008, 0x00c90508    ; 05954: v_lshl_add_u64 v[8:9], v[8:9], 2, s[50:51]
    dd 0xd6520008, 0x04210502    ; 0595c: v_lshl_add_u64 v[8:9], v[2:3], 2, v[8:9]
    dd 0xbf870095    ; 05964: s_delay_alu instid0(TRANS32_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf4100c1, 0x000a0081, 0x0b000a03    ; 05968: v_dual_add_nc_u32 v3, -1, v10 :: v_dual_add_nc_u32 v11, 1, v10
    dd 0xd613000d, 0x241e1503    ; 05974: v_fma_f32 v13, -v3, v10, v7
    dd 0xbf870112    ; 0597c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd613000e, 0x241e150b    ; 05980: v_fma_f32 v14, -v11, v10, v7
    dd 0xd4160002, 0x02021a80    ; 05988: v_cmp_ge_f32_e64 s2, 0, v13
    dd 0xbf870112    ; 05990: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd4110003, 0x02021c80    ; 05994: v_cmp_lt_f32_e64 s3, 0, v14
    dd 0xd5010003, 0x000a070a    ; 0599c: v_cndmask_b32_e64 v3, v10, v3, s2
    dd 0xbf870091    ; 059a4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010003, 0x000e1703    ; 059a8: v_cndmask_b32_e64 v3, v3, v11, s3
    dd 0x101406ff, 0x37800000    ; 059b0: v_mul_f32_e32 v10, 0x37800000, v3
    dd 0xbf870091    ; 059b8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x02061503    ; 059bc: v_cndmask_b32_e32 v3, v3, v10, vcc_lo
    dd 0xd5010003, 0x00060f03    ; 059c0: v_cndmask_b32_e64 v3, v3, v7, s1
    dd 0xbf880f9f    ; 059c8: s_wait_alu depctr_va_vdst(0)
    dd 0xee06807c, 0x01880000, 0x00000008    ; 059cc: global_store_b32 v[8:9], v3, off scope:SCOPE_DEV
    dd 0xbfc50000    ; 059d8: s_wait_xcnt 0x0
    dd 0x8c7e057e    ; 059dc: s_or_b32 exec_lo, exec_lo, s5
    dd 0x7c980290    ; 059e0: v_cmp_gt_u32_e32 vcc_lo, 16, v1
    dd 0x8b7e6a7e    ; 059e4: s_and_b32 exec_lo, exec_lo, vcc_lo
    dd 0xbfa500d0    ; 059e8: s_cbranch_execz 208
    dd 0xbf88ff83    ; 059ec: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a0604a0    ; 059f0: v_add_nc_u32_e32 v3, 32, v2
    dd 0xbf870001    ; 059f4: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7c88063d    ; 059f8: v_cmp_gt_i32_e32 vcc_lo, s61, v3
    dd 0x8b7e6a7e    ; 059fc: s_and_b32 exec_lo, exec_lo, vcc_lo
    dd 0xbfa500ca    ; 05a00: s_cbranch_execz 202
    dd 0xd6460003, 0x04110501    ; 05a04: v_lshl_add_u32 v3, v1, 2, v4
    dd 0xbf880f9f    ; 05a0c: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d806a0, 0x04000003    ; 05a10: ds_load_b32 v4, v3 offset:1696
    dd 0xd8d812e0, 0x07000003    ; 05a18: ds_load_b32 v7, v3 offset:4832
    dd 0xd8d81f20, 0x08000003    ; 05a20: ds_load_b32 v8, v3 offset:7968
    dd 0xd8d82b60, 0x09000003    ; 05a28: ds_load_b32 v9, v3 offset:11104
    dd 0xd8d837a0, 0x0a000003    ; 05a30: ds_load_b32 v10, v3 offset:14240
    dd 0xd8d843e0, 0x0b000003    ; 05a38: ds_load_b32 v11, v3 offset:17376
    dd 0xd8d85020, 0x0d000003    ; 05a40: ds_load_b32 v13, v3 offset:20512
    dd 0xbf88ff83    ; 05a48: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd8d85c60, 0x03000003    ; 05a4c: ds_load_b32 v3, v3 offset:23648
    dd 0xbfc60007    ; 05a54: s_wait_dscnt 0x7
    dd 0x06080880    ; 05a58: v_add_f32_e32 v4, 0, v4
    dd 0xbfc60006    ; 05a5c: s_wait_dscnt 0x6
    dd 0xbf8700a1    ; 05a60: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x06080f04    ; 05a64: v_add_f32_e32 v4, v4, v7
    dd 0xbfc60005    ; 05a68: s_wait_dscnt 0x5
    dd 0x06081104    ; 05a6c: v_add_f32_e32 v4, v4, v8
    dd 0xbfc60004    ; 05a70: s_wait_dscnt 0x4
    dd 0xbf8700a1    ; 05a74: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x06081304    ; 05a78: v_add_f32_e32 v4, v4, v9
    dd 0xbfc60003    ; 05a7c: s_wait_dscnt 0x3
    dd 0x06081504    ; 05a80: v_add_f32_e32 v4, v4, v10
    dd 0xbfc60002    ; 05a84: s_wait_dscnt 0x2
    dd 0xbf8700a1    ; 05a88: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x06081704    ; 05a8c: v_add_f32_e32 v4, v4, v11
    dd 0xbfc60001    ; 05a90: s_wait_dscnt 0x1
    dd 0x06081b04    ; 05a94: v_add_f32_e32 v4, v4, v13
    dd 0xbfc60000    ; 05a98: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 05a9c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870091    ; 05aa0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06060704    ; 05aa4: v_add_f32_e32 v3, v4, v3
    dd 0xd6fc7c04, 0x040c8844    ; 05aa8: v_div_scale_f32 v4, null, s68, s68, v3
    dd 0xd6fc6a07, 0x040c8903    ; 05ab0: v_div_scale_f32 v7, vcc_lo, v3, s68, v3
    dd 0xbf8702a2    ; 05ab8: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(TRANS32_DEP_1)
    dd 0x7e105504    ; 05abc: v_rcp_f32_e32 v8, v4
    dd 0x7e000000    ; 05ac0: v_nop
    dd 0xd6130009, 0x23ca1104    ; 05ac4: v_fma_f32 v9, -v4, v8, 1.0
    dd 0xbf870091    ; 05acc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x56101109    ; 05ad0: v_fmac_f32_e32 v8, v9, v8
    dd 0x10121107    ; 05ad4: v_mul_f32_e32 v9, v7, v8
    dd 0xbf870091    ; 05ad8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd613000a, 0x241e1304    ; 05adc: v_fma_f32 v10, -v4, v9, v7
    dd 0x5612110a    ; 05ae4: v_fmac_f32_e32 v9, v10, v8
    dd 0xbf870091    ; 05ae8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6130004, 0x241e1304    ; 05aec: v_fma_f32 v4, -v4, v9, v7
    dd 0xd6370004, 0x04261104    ; 05af4: v_div_fmas_f32 v4, v4, v8, v9
    dd 0xbf870091    ; 05afc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6270004, 0x040c8904    ; 05b00: v_div_fixup_f32 v4, v4, s68, v3
    dd 0xd5010004, 0x00020704    ; 05b08: v_cndmask_b32_e64 v4, v4, v3, s0
    dd 0xbe81007e    ; 05b10: s_mov_b32 s1, exec_lo
    dd 0xbf870001    ; 05b14: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d3c08ff, 0x41a00000    ; 05b18: v_cmpx_nlt_f32_e32 0x41a00000, v4
    dd 0xbfa50050    ; 05b20: s_cbranch_execz 80
    dd 0xd5080103, 0x0201ff04, 0xbfb8aa3b    ; 05b24: v_mul_f32_e64 v3, |v4|, 0xbfb8aa3b
    dd 0xd41b016a, 0x0201ff04, 0x42ce8ed0    ; 05b30: v_cmp_ngt_f32_e64 vcc_lo, |v4|, 0x42ce8ed0
    dd 0xd41e0100, 0x0201ff04, 0xc2b17218    ; 05b3c: v_cmp_nlt_f32_e64 s0, |v4|, 0xc2b17218
    dd 0xbf870123    ; 05b48: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x7e104703    ; 05b4c: v_rndne_f32_e32 v8, v3
    dd 0xd6130109, 0x840dff04, 0xbfb8aa3b    ; 05b50: v_fma_f32 v9, |v4|, 0xbfb8aa3b, -v3
    dd 0x08061103    ; 05b5c: v_sub_f32_e32 v3, v3, v8
    dd 0xbf870122    ; 05b60: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xd6130109, 0x0425ff04, 0xb2a5705f    ; 05b64: v_fma_f32 v9, |v4|, 0xb2a5705f, v9
    dd 0x7e101108    ; 05b70: v_cvt_i32_f32_e32 v8, v8
    dd 0x06061303    ; 05b74: v_add_f32_e32 v3, v3, v9
    dd 0xbf8702a1    ; 05b78: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(TRANS32_DEP_1)
    dd 0x7e064b03    ; 05b7c: v_exp_f32_e32 v3, v3
    dd 0x7e000000    ; 05b80: v_nop
    dd 0xd71c0003, 0x02021103    ; 05b84: v_ldexp_f32 v3, v3, v8
    dd 0xbf870091    ; 05b8c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x02060680    ; 05b90: v_cndmask_b32_e32 v3, 0, v3, vcc_lo
    dd 0xd5010003, 0x000206ff, 0x7f800000    ; 05b94: v_cndmask_b32_e64 v3, 0x7f800000, v3, s0
    dd 0xbe80007e    ; 05ba0: s_mov_b32 s0, exec_lo
    dd 0xbf870001    ; 05ba4: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d3606ff, 0x3c23d70a    ; 05ba8: v_cmpx_ngt_f32_e32 0x3c23d70a, v3
    dd 0x8d00007e    ; 05bb0: s_xor_b32 s0, exec_lo, s0
    dd 0xbfa5001e    ; 05bb4: s_cbranch_execz 30
    dd 0x060e06f2    ; 05bb8: v_add_f32_e32 v7, 1.0, v3
    dd 0xbf870131    ; 05bbc: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0x7c280eff, 0x00800000    ; 05bc0: v_cmp_gt_f32_e32 vcc_lo, 0x800000, v7
    dd 0xd5010008, 0x01a94080    ; 05bc8: v_cndmask_b32_e64 v8, 0, 32, vcc_lo
    dd 0xd5010009, 0x01a9fe80, 0x41b17218    ; 05bd0: v_cndmask_b32_e64 v9, 0, 0x41b17218, vcc_lo
    dd 0xd71c0007, 0x02021107    ; 05bdc: v_ldexp_f32 v7, v7, v8
    dd 0xbf8702a1    ; 05be4: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(TRANS32_DEP_1)
    dd 0x7e0e4f07    ; 05be8: v_log_f32_e32 v7, v7
    dd 0x7e000000    ; 05bec: v_nop
    dd 0x10100eff, 0x3f317217    ; 05bf0: v_mul_f32_e32 v8, 0x3f317217, v7
    dd 0xd411016a, 0x0201ff07, 0x7f800000    ; 05bf8: v_cmp_lt_f32_e64 vcc_lo, |v7|, 0x7f800000
    dd 0xbf870092    ; 05c04: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd613000a, 0x8421ff07, 0x3f317217    ; 05c08: v_fma_f32 v10, v7, 0x3f317217, -v8
    dd 0x58141507, 0x3377d1cf    ; 05c14: v_fmamk_f32 v10, v7, 0x3377d1cf, v10
    dd 0xbf870091    ; 05c1c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06101508    ; 05c20: v_add_f32_e32 v8, v8, v10
    dd 0x020e1107    ; 05c24: v_cndmask_b32_e32 v7, v7, v8, vcc_lo
    dd 0xbf870001    ; 05c28: s_delay_alu instid0(VALU_DEP_1)
    dd 0x080e1307    ; 05c2c: v_sub_f32_e32 v7, v7, v9
    dd 0xbe803000    ; 05c30: s_and_not1_saveexec_b32 s0, s0
    dd 0x100e06ff, 0xbeaaaaab    ; 05c34: v_mul_f32_e32 v7, 0xbeaaaaab, v3
    dd 0xbf870091    ; 05c3c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x060e0ef0    ; 05c40: v_add_f32_e32 v7, 0.5, v7
    dd 0x100e0f03    ; 05c44: v_mul_f32_e32 v7, v3, v7
    dd 0xbf870091    ; 05c48: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x080e0ef2    ; 05c4c: v_sub_f32_e32 v7, 1.0, v7
    dd 0x100e0f03    ; 05c50: v_mul_f32_e32 v7, v3, v7
    dd 0x8c7e007e    ; 05c54: s_or_b32 exec_lo, exec_lo, s0
    dd 0x2c060880    ; 05c58: v_max_num_f32_e32 v3, 0, v4
    dd 0xbf870001    ; 05c5c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x06080f03    ; 05c60: v_add_f32_e32 v4, v3, v7
    dd 0x8c7e017e    ; 05c64: s_or_b32 exec_lo, exec_lo, s1
    dd 0xd6fa0008, 0x02007b05    ; 05c68: v_mad_nc_u64_u32 v[8:9], v5, s61, 0
    dd 0x3406049f    ; 05c70: v_ashrrev_i32_e32 v3, 31, v2
    dd 0xbf870223    ; 05c74: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0x7c2808ff, 0x0f800000    ; 05c78: v_cmp_gt_f32_e32 vcc_lo, 0xf800000, v4
    dd 0x100a08ff, 0x4f800000    ; 05c80: v_mul_f32_e32 v5, 0x4f800000, v4
    dd 0xd6350009, 0x04247b06    ; 05c88: v_mad_u32 v9, v6, s61, v9
    dd 0xbf870092    ; 05c90: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x020c0b04    ; 05c94: v_cndmask_b32_e32 v6, v4, v5, vcc_lo
    dd 0x7e0e6706    ; 05c98: v_sqrt_f32_e32 v7, v6
    dd 0xd47e0000, 0x0201ff06, 0x00000260    ; 05c9c: v_cmp_class_f32_e64 s0, v6, 0x260
    dd 0xbf870093    ; 05ca8: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6520004, 0x00c90508    ; 05cac: v_lshl_add_u64 v[4:5], v[8:9], 2, s[50:51]
    dd 0xd6520002, 0x04110502    ; 05cb4: v_lshl_add_u64 v[2:3], v[2:3], 2, v[4:5]
    dd 0xbf870095    ; 05cbc: s_delay_alu instid0(TRANS32_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf4100c1, 0x00070081, 0x05000704    ; 05cc0: v_dual_add_nc_u32 v4, -1, v7 :: v_dual_add_nc_u32 v5, 1, v7
    dd 0xcf4d3104, 0x06071305, 0x09060708    ; 05ccc: v_dual_fma_f32 v8, -v4, v7, v6 :: v_dual_fma_f32 v9, -v5, v7, v6
    dd 0xbf870111    ; 05cd8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd4160001, 0x02021080    ; 05cdc: v_cmp_ge_f32_e64 s1, 0, v8
    dd 0xd4110002, 0x02021280    ; 05ce4: v_cmp_lt_f32_e64 s2, 0, v9
    dd 0xbf870092    ; 05cec: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010004, 0x00060907    ; 05cf0: v_cndmask_b32_e64 v4, v7, v4, s1
    dd 0xd5010004, 0x000a0b04    ; 05cf8: v_cndmask_b32_e64 v4, v4, v5, s2
    dd 0xbf870091    ; 05d00: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x100a08ff, 0x37800000    ; 05d04: v_mul_f32_e32 v5, 0x37800000, v4
    dd 0x02080b04    ; 05d0c: v_cndmask_b32_e32 v4, v4, v5, vcc_lo
    dd 0xbf870001    ; 05d10: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd5010004, 0x00020d04    ; 05d14: v_cndmask_b32_e64 v4, v4, v6, s0
    dd 0xbf880f9f    ; 05d1c: s_wait_alu depctr_va_vdst(0)
    dd 0xee06807c, 0x02080000, 0x00008002    ; 05d20: global_store_b32 v[2:3], v4, off offset:128 scope:SCOPE_DEV
    dd 0xbfc50000    ; 05d2c: s_wait_xcnt 0x0
    dd 0x8c7e047e    ; 05d30: s_or_b32 exec_lo, exec_lo, s4
    dd 0xbfc10000    ; 05d34: s_wait_storecnt 0x0
    dd 0xbe804ec1    ; 05d38: s_barrier_signal -1
    dd 0xd44a0000, 0x02020080    ; 05d3c: v_cmp_eq_u32_e64 s0, 0, v0
    dd 0xbf94ffff    ; 05d44: s_barrier_wait 0xffff
    dd 0xbe812000    ; 05d48: s_and_saveexec_b32 s1, s0
    dd 0xbfa50014    ; 05d4c: s_cbranch_execz 20
    dd 0xbf88ff83    ; 05d50: s_wait_alu depctr_vm_vsrc(0)
    dd 0xca1000ff, 0x02020042, 0x0004b400    ; 05d54: v_dual_mov_b32 v2, 0x4b400 :: v_dual_mov_b32 v3, s66
    dd 0x8102c143    ; 05d60: s_add_co_i32 s2, s67, -1
    dd 0xbf870009    ; 05d64: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x7e080202    ; 05d68: v_mov_b32_e32 v4, s2
    dd 0xbf880f9f    ; 05d6c: s_wait_alu depctr_va_vdst(0)
    dd 0xee0fc034, 0x02190003, 0x00000403    ; 05d70: global_atomic_inc_u32 v3, v3, v4, s[52:53] offset:4 scale_offset th:TH_ATOMIC_RETURN scope:SCOPE_DEV
    dd 0xbfc00000    ; 05d7c: s_wait_loadcnt 0x0
    dd 0x7c940602    ; 05d80: v_cmp_eq_u32_e32 vcc_lo, s2, v3
    dd 0xbfc50000    ; 05d84: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 05d88: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd5010003, 0x01a90280    ; 05d8c: v_cndmask_b32_e64 v3, 0, 1, vcc_lo
    dd 0xbf880f9f    ; 05d94: s_wait_alu depctr_va_vdst(0)
    dd 0xd8340000, 0x00000302    ; 05d98: ds_store_b32 v2, v3
    dd 0x8c7e017e    ; 05da0: s_or_b32 exec_lo, exec_lo, s1
    dd 0xbfc60000    ; 05da4: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 05da8: s_barrier_signal -1
    dd 0xbf88ff83    ; 05dac: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e0402ff, 0x0004b400    ; 05db0: v_mov_b32_e32 v2, 0x4b400
    dd 0xbf94ffff    ; 05db8: s_barrier_wait 0xffff
    dd 0xbf880f9f    ; 05dbc: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d80000, 0x02000002    ; 05dc0: ds_load_b32 v2, v2
    dd 0xbfc60000    ; 05dc8: s_wait_dscnt 0x0
    dd 0x7c940480    ; 05dcc: v_cmp_eq_u32_e32 vcc_lo, 0, v2
    dd 0xbfa41a3c    ; 05dd0: s_cbranch_vccnz 6716
    dd 0xbfc00000    ; 05dd4: s_wait_loadcnt 0x0
    dd 0xbfc10000    ; 05dd8: s_wait_storecnt 0x0
    dd 0xee0ac07c, 0x00040000, 0x00000000    ; 05ddc: global_inv scope:SCOPE_SE
    dd 0xbfc00000    ; 05de8: s_wait_loadcnt 0x0
    dd 0xbf06863e    ; 05dec: s_cmp_eq_u32 s62, 6
    dd 0x980180c1    ; 05df0: s_cselect_b32 s1, -1, 0
    dd 0xbf8704d9    ; 05df4: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_4) | instid1(SALU_CYCLE_1)
    dd 0x8b01014a    ; 05df8: s_and_b32 s1, s74, s1
    dd 0xbf06ff3d, 0x00000080    ; 05dfc: s_cmp_eq_u32 s61, 0x80
    dd 0x980280c1    ; 05e04: s_cselect_b32 s2, -1, 0
    dd 0xbf06833e    ; 05e08: s_cmp_eq_u32 s62, 3
    dd 0x980380c1    ; 05e0c: s_cselect_b32 s3, -1, 0
    dd 0x8b020302    ; 05e10: s_and_b32 s2, s2, s3
    dd 0xbf870499    ; 05e14: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8f1b0201    ; 05e18: s_nor_b32 s27, s1, s2
    dd 0x8b6a1b7e    ; 05e1c: s_and_b32 vcc_lo, exec_lo, s27
    dd 0xbfa4123d    ; 05e20: s_cbranch_vccnz 4669
    dd 0xcf452082, 0x00010088, 0x34543335    ; 05e24: v_dual_lshlrev_b32 v53, 2, v1 :: v_dual_bitop2_b32 v52, 8, v51 bitop3:0x54
    dd 0x8b6a477e    ; 05e30: s_and_b32 vcc_lo, exec_lo, s71
    dd 0xbfa41542    ; 05e34: s_cbranch_vccnz 5442
    dd 0xbe8900c1    ; 05e38: s_mov_b32 s9, -1
    dd 0xbe980080    ; 05e3c: s_mov_b32 s24, 0
    dd 0x8b6a097e    ; 05e40: s_and_b32 vcc_lo, exec_lo, s9
    dd 0xbfa30ac5    ; 05e44: s_cbranch_vccz 2757
    dd 0xbe99007e    ; 05e48: s_mov_b32 s25, exec_lo
    dd 0x7d886648    ; 05e4c: v_cmpx_gt_i32_e32 s72, v51
    dd 0xbfa50ac1    ; 05e50: s_cbranch_execz 2753
    dd 0xbf88ff83    ; 05e54: s_wait_alu depctr_vm_vsrc(0)
    dd 0xca220080, 0x03026a82    ; 05e58: v_dual_mov_b32 v3, 0 :: v_dual_lshlrev_b32 v2, 2, v53
    dd 0xd4440001, 0x02026848    ; 05e60: v_cmp_gt_i32_e64 s1, s72, v52
    dd 0x3a6c6ac0    ; 05e68: v_xor_b32_e32 v54, 64, v53
    dd 0xbf882f9f    ; 05e6c: s_wait_alu depctr_va_vdst(2)
    dd 0xee05c030, 0x00000022, 0x00040002    ; 05e70: global_load_b128 v[34:37], v2, s[48:49] offset:1024
    dd 0x50080432    ; 05e7c: v_add_nc_u64_e32 v[4:5], s[50:51], v[2:3]
    dd 0xbf850001    ; 05e80: s_clause 0x1
    dd 0xee05c030, 0x0000001c, 0x00020002    ; 05e84: global_load_b128 v[28:31], v2, s[48:49] offset:512
    dd 0xee05c030, 0x00000038, 0x00000002    ; 05e90: global_load_b128 v[56:59], v2, s[48:49]
    dd 0xbfc50000    ; 05e9c: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 05ea0: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd5010002, 0x00066880    ; 05ea4: v_cndmask_b32_e64 v2, 0, v52, s1
    dd 0xd6fb001a, 0x0411ff0c, 0x00000600    ; 05eac: v_mad_nc_i64_i32 v[26:27], v12, 0x600, v[4:5]
    dd 0xbf870092    ; 05eb8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a040422    ; 05ebc: v_add_nc_u32_e32 v2, s34, v2
    dd 0xd6fb0020, 0x0411ff02, 0x00000600    ; 05ec0: v_mad_nc_i64_i32 v[32:33], v2, 0x600, v[4:5]
    dd 0xbf882f9f    ; 05ecc: s_wait_alu depctr_va_vdst(2)
    dd 0xbf850002    ; 05ed0: s_clause 0x2
    dd 0xee05c07c, 0x00000016, 0x0004001a    ; 05ed4: global_load_b128 v[22:25], v[26:27], off offset:1024
    dd 0xee05c07c, 0x00000012, 0x0002001a    ; 05ee0: global_load_b128 v[18:21], v[26:27], off offset:512
    dd 0xee05c07c, 0x0000000e, 0x0000001a    ; 05eec: global_load_b128 v[14:17], v[26:27], off
    dd 0xbf880f9f    ; 05ef8: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850002    ; 05efc: s_clause 0x2
    dd 0xee05c07c, 0x00000002, 0x00000020    ; 05f00: global_load_b128 v[2:5], v[32:33], off
    dd 0xee05c07c, 0x00000006, 0x00020020    ; 05f0c: global_load_b128 v[6:9], v[32:33], off offset:512
    dd 0xee05c07c, 0x0000000a, 0x00040020    ; 05f18: global_load_b128 v[10:13], v[32:33], off offset:1024
    dd 0xbfc00005    ; 05f24: s_wait_loadcnt 0x5
    dd 0xcc294026, 0x1a024918    ; 05f28: v_pk_add_f32 v[38:39], v[24:25], v[36:37]
    dd 0xbfc00004    ; 05f30: s_wait_loadcnt 0x4
    dd 0xcc29402e, 0x1a023d14    ; 05f34: v_pk_add_f32 v[46:47], v[20:21], v[30:31]
    dd 0xbfc00003    ; 05f3c: s_wait_loadcnt 0x3
    dd 0xcc29402a, 0x1a027510    ; 05f40: v_pk_add_f32 v[42:43], v[16:17], v[58:59]
    dd 0xcc294030, 0x1a023912    ; 05f48: v_pk_add_f32 v[48:49], v[18:19], v[28:29]
    dd 0xcc29402c, 0x1a02710e    ; 05f50: v_pk_add_f32 v[44:45], v[14:15], v[56:57]
    dd 0xcc294028, 0x1a024516    ; 05f58: v_pk_add_f32 v[40:41], v[22:23], v[34:35]
    dd 0xbfc00002    ; 05f60: s_wait_loadcnt 0x2
    dd 0xbfc50003    ; 05f64: s_wait_xcnt 0x3
    dd 0xbf88ff8f    ; 05f68: s_wait_alu depctr_vm_vsrc(3)
    dd 0xcc29401a, 0x1a027504    ; 05f6c: v_pk_add_f32 v[26:27], v[4:5], v[58:59]
    dd 0xbfc00001    ; 05f74: s_wait_loadcnt 0x1
    dd 0xbfc50000    ; 05f78: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 05f7c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcc294020, 0x1a023d08    ; 05f80: v_pk_add_f32 v[32:33], v[8:9], v[30:31]
    dd 0xcc29401e, 0x1a023906    ; 05f88: v_pk_add_f32 v[30:31], v[6:7], v[28:29]
    dd 0xcc29401c, 0x1a027102    ; 05f90: v_pk_add_f32 v[28:29], v[2:3], v[56:57]
    dd 0xbfc00000    ; 05f98: s_wait_loadcnt 0x0
    dd 0xcc294024, 0x1a02490c    ; 05f9c: v_pk_add_f32 v[36:37], v[12:13], v[36:37]
    dd 0xcc294022, 0x1a02450a    ; 05fa4: v_pk_add_f32 v[34:35], v[10:11], v[34:35]
    dd 0xd62a0037, 0x04aa5b2c    ; 05fac: v_max3_num_f32 v55, v44, v45, v42
    dd 0xd62a0038, 0x04ba6330    ; 05fb4: v_max3_num_f32 v56, v48, v49, v46
    dd 0xd62a0039, 0x049a5328    ; 05fbc: v_max3_num_f32 v57, v40, v41, v38
    dd 0xd62a003a, 0x046a3b1c    ; 05fc4: v_max3_num_f32 v58, v28, v29, v26
    dd 0xd62a003b, 0x04823f1e    ; 05fcc: v_max3_num_f32 v59, v30, v31, v32
    dd 0xd62a003c, 0x04924722    ; 05fd4: v_max3_num_f32 v60, v34, v35, v36
    dd 0xd62a0037, 0x04e25737    ; 05fdc: v_max3_num_f32 v55, v55, v43, v56
    dd 0xbf870113    ; 05fe4: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd62a0038, 0x04ee373a    ; 05fe8: v_max3_num_f32 v56, v58, v27, v59
    dd 0xd62a0037, 0x04e65f37    ; 05ff0: v_max3_num_f32 v55, v55, v47, v57
    dd 0xbf870092    ; 05ff8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd62a0038, 0x04f24338    ; 05ffc: v_max3_num_f32 v56, v56, v33, v60
    dd 0xcf28a137, 0x00270138, 0x3700253b    ; 06004: v_dual_max_num_f32 v59, v55, v39 :: v_dual_max_num_f32 v55, v56, v37
    dd 0xbf870111    ; 06010: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x7e7002fa, 0xff01613b    ; 06014: v_mov_b32_dpp v56, v59 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0x7e7202fa, 0xff016137    ; 0601c: v_mov_b32_dpp v57, v55 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf870112    ; 06024: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x2c70713b    ; 06028: v_max_num_f32_e32 v56, v59, v56
    dd 0x2c727337    ; 0602c: v_max_num_f32_e32 v57, v55, v57
    dd 0xbf870112    ; 06030: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x7e7402fa, 0xff016238    ; 06034: v_mov_b32_dpp v58, v56 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0x7e7802fa, 0xff016239    ; 0603c: v_mov_b32_dpp v60, v57 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 06044: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xca947538, 0x38387939    ; 06048: v_dual_max_num_f32 v56, v56, v58 :: v_dual_max_num_f32 v57, v57, v60
    dd 0x7e7402fa, 0xff016438    ; 06050: v_mov_b32_dpp v58, v56 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870092    ; 06058: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x7e7802fa, 0xff016439    ; 0605c: v_mov_b32_dpp v60, v57 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xca947538, 0x38387939    ; 06064: v_dual_max_num_f32 v56, v56, v58 :: v_dual_max_num_f32 v57, v57, v60
    dd 0xbf870111    ; 0606c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x7e7402fa, 0xff016838    ; 06070: v_mov_b32_dpp v58, v56 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0x7e7802fa, 0xff016839    ; 06078: v_mov_b32_dpp v60, v57 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf870001    ; 06080: s_delay_alu instid0(VALU_DEP_1)
    dd 0xca947538, 0x38387939    ; 06084: v_dual_max_num_f32 v56, v56, v58 :: v_dual_max_num_f32 v57, v57, v60
    dd 0xbf880f9f    ; 0608c: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x3c003836    ; 06090: ds_bpermute_b32 v60, v54, v56
    dd 0xdacc0000, 0x3a003936    ; 06098: ds_bpermute_b32 v58, v54, v57
    dd 0xbfc60001    ; 060a0: s_wait_dscnt 0x1
    dd 0xbf88ff87    ; 060a4: s_wait_alu depctr_vm_vsrc(1)
    dd 0x2c707938    ; 060a8: v_max_num_f32_e32 v56, v56, v60
    dd 0xbf870001    ; 060ac: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd412000d, 0x0202713b    ; 060b0: v_cmp_eq_f32_e64 s13, v59, v56
    dd 0xd412000c, 0x02027127    ; 060b8: v_cmp_eq_f32_e64 s12, v39, v56
    dd 0xd412000b, 0x02027126    ; 060c0: v_cmp_eq_f32_e64 s11, v38, v56
    dd 0xd412000a, 0x02027129    ; 060c8: v_cmp_eq_f32_e64 s10, v41, v56
    dd 0xd4120009, 0x02027128    ; 060d0: v_cmp_eq_f32_e64 s9, v40, v56
    dd 0xd4120008, 0x0202712f    ; 060d8: v_cmp_eq_f32_e64 s8, v47, v56
    dd 0xd4120007, 0x0202712e    ; 060e0: v_cmp_eq_f32_e64 s7, v46, v56
    dd 0xd4120006, 0x02027131    ; 060e8: v_cmp_eq_f32_e64 s6, v49, v56
    dd 0xd4120005, 0x02027130    ; 060f0: v_cmp_eq_f32_e64 s5, v48, v56
    dd 0xd4120004, 0x0202712b    ; 060f8: v_cmp_eq_f32_e64 s4, v43, v56
    dd 0xd4120003, 0x0202712a    ; 06100: v_cmp_eq_f32_e64 s3, v42, v56
    dd 0xd4120002, 0x0202712d    ; 06108: v_cmp_eq_f32_e64 s2, v45, v56
    dd 0x7c24712c    ; 06110: v_cmp_eq_f32_e32 vcc_lo, v44, v56
    dd 0xd5010038, 0x00311680    ; 06114: v_cndmask_b32_e64 v56, 0, 11, s12
    dd 0xbe8f080d    ; 0611c: s_ctz_i32_b32 s15, s13
    dd 0xbf07800d    ; 06120: s_cmp_lg_u32 s13, 0
    dd 0x9824800f    ; 06124: s_cselect_b32 s36, s15, 0
    dd 0xbf8704a1    ; 06128: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xd5010038, 0x002d1538    ; 0612c: v_cndmask_b32_e64 v56, v56, 10, s11
    dd 0x810ec10d    ; 06134: s_add_co_i32 s14, s13, -1
    dd 0x8b0e0e0d    ; 06138: s_and_b32 s14, s13, s14
    dd 0xbf870091    ; 0613c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010038, 0x00291338    ; 06140: v_cndmask_b32_e64 v56, v56, 9, s10
    dd 0xd5010038, 0x00251138    ; 06148: v_cndmask_b32_e64 v56, v56, 8, s9
    dd 0xbf870091    ; 06150: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010038, 0x00210f38    ; 06154: v_cndmask_b32_e64 v56, v56, 7, s8
    dd 0xd5010038, 0x001d0d38    ; 0615c: v_cndmask_b32_e64 v56, v56, 6, s7
    dd 0xbf870091    ; 06164: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010038, 0x00190b38    ; 06168: v_cndmask_b32_e64 v56, v56, 5, s6
    dd 0xd5010038, 0x00150938    ; 06170: v_cndmask_b32_e64 v56, v56, 4, s5
    dd 0xbf870091    ; 06178: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010038, 0x00110738    ; 0617c: v_cndmask_b32_e64 v56, v56, 3, s4
    dd 0xd5010038, 0x000d0538    ; 06184: v_cndmask_b32_e64 v56, v56, 2, s3
    dd 0xbf870091    ; 0618c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010038, 0x00090338    ; 06190: v_cndmask_b32_e64 v56, v56, 1, s2
    dd 0xd5010038, 0x01a90138    ; 06198: v_cndmask_b32_e64 v56, v56, 0, vcc_lo
    dd 0xbf870091    ; 061a0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf452085, 0x00380083, 0x3c40383b    ; 061a4: v_dual_lshlrev_b32 v59, 5, v56 :: v_dual_bitop2_b32 v60, 3, v56 bitop3:0x40
    dd 0x367676ff, 0x7fffff80    ; 061b0: v_and_b32_e32 v59, 0x7fffff80, v59
    dd 0xbf870001    ; 061b8: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd658003b, 0x04d6773c    ; 061bc: v_or3_b32 v59, v60, v59, v53
    dd 0xbfa21941    ; 061c4: s_cbranch_scc1 6465
    dd 0xbfc60000    ; 061c8: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 061cc: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf289139, 0x003a010e, 0x3a0c1939    ; 061d0: v_dual_max_num_f32 v57, v57, v58 :: v_dual_cndmask_b32 v58, v14, v25, s12
    dd 0xd760001e, 0x0200493b    ; 061dc: v_readlane_b32 s30, v59, s36
    dd 0xbf870192    ; 061e4: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd4120017, 0x02027337    ; 061e8: v_cmp_eq_f32_e64 s23, v55, v57
    dd 0xd501003a, 0x002e313a    ; 061f0: v_cndmask_b32_e64 v58, v58, v24, s11
    dd 0xd4120016, 0x02027325    ; 061f8: v_cmp_eq_f32_e64 s22, v37, v57
    dd 0xd412000b, 0x02027324    ; 06200: v_cmp_eq_f32_e64 s11, v36, v57
    dd 0xd412000c, 0x02027323    ; 06208: v_cmp_eq_f32_e64 s12, v35, v57
    dd 0xd412000d, 0x02027322    ; 06210: v_cmp_eq_f32_e64 s13, v34, v57
    dd 0xd412000e, 0x02027321    ; 06218: v_cmp_eq_f32_e64 s14, v33, v57
    dd 0xd412000f, 0x02027320    ; 06220: v_cmp_eq_f32_e64 s15, v32, v57
    dd 0xd4120010, 0x0202731f    ; 06228: v_cmp_eq_f32_e64 s16, v31, v57
    dd 0xd4120011, 0x0202731e    ; 06230: v_cmp_eq_f32_e64 s17, v30, v57
    dd 0xd4120012, 0x0202731b    ; 06238: v_cmp_eq_f32_e64 s18, v27, v57
    dd 0xd4120013, 0x0202731a    ; 06240: v_cmp_eq_f32_e64 s19, v26, v57
    dd 0xd4120014, 0x0202731d    ; 06248: v_cmp_eq_f32_e64 s20, v29, v57
    dd 0xd4120015, 0x0202731c    ; 06250: v_cmp_eq_f32_e64 s21, v28, v57
    dd 0xd5010039, 0x002a2f3a    ; 06258: v_cndmask_b32_e64 v57, v58, v23, s10
    dd 0xd501003a, 0x00591680    ; 06260: v_cndmask_b32_e64 v58, 0, 11, s22
    dd 0xbe8a0817    ; 06268: s_ctz_i32_b32 s10, s23
    dd 0xbf078017    ; 0626c: s_cmp_lg_u32 s23, 0
    dd 0xbf870112    ; 06270: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x00262d39    ; 06274: v_cndmask_b32_e64 v57, v57, v22, s9
    dd 0xd501003a, 0x002d153a    ; 0627c: v_cndmask_b32_e64 v58, v58, 10, s11
    dd 0x9809800a    ; 06284: s_cselect_b32 s9, s10, 0
    dd 0x811cc117    ; 06288: s_add_co_i32 s28, s23, -1
    dd 0xbf870112    ; 0628c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x00222b39    ; 06290: v_cndmask_b32_e64 v57, v57, v21, s8
    dd 0xd501003a, 0x0031133a    ; 06298: v_cndmask_b32_e64 v58, v58, 9, s12
    dd 0x8b081c17    ; 062a0: s_and_b32 s8, s23, s28
    dd 0xbf870112    ; 062a4: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x001e2939    ; 062a8: v_cndmask_b32_e64 v57, v57, v20, s7
    dd 0xd501003a, 0x0035113a    ; 062b0: v_cndmask_b32_e64 v58, v58, 8, s13
    dd 0xbf870112    ; 062b8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x001a2739    ; 062bc: v_cndmask_b32_e64 v57, v57, v19, s6
    dd 0xd501003a, 0x00390f3a    ; 062c4: v_cndmask_b32_e64 v58, v58, 7, s14
    dd 0xbf870112    ; 062cc: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x00162539    ; 062d0: v_cndmask_b32_e64 v57, v57, v18, s5
    dd 0xd501003a, 0x003d0d3a    ; 062d8: v_cndmask_b32_e64 v58, v58, 6, s15
    dd 0xbf870112    ; 062e0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x00122339    ; 062e4: v_cndmask_b32_e64 v57, v57, v17, s4
    dd 0xd501003a, 0x00410b3a    ; 062ec: v_cndmask_b32_e64 v58, v58, 5, s16
    dd 0xbf870112    ; 062f4: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x000e2139    ; 062f8: v_cndmask_b32_e64 v57, v57, v16, s3
    dd 0xd501003a, 0x0045093a    ; 06300: v_cndmask_b32_e64 v58, v58, 4, s17
    dd 0xbf870112    ; 06308: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x000a1f39    ; 0630c: v_cndmask_b32_e64 v57, v57, v15, s2
    dd 0xd501003a, 0x0049073a    ; 06314: v_cndmask_b32_e64 v58, v58, 3, s18
    dd 0xbf870112    ; 0631c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x02721d39    ; 06320: v_cndmask_b32_e32 v57, v57, v14, vcc_lo
    dd 0xd501003a, 0x004d053a    ; 06324: v_cndmask_b32_e64 v58, v58, 2, s19
    dd 0xbf870112    ; 0632c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd760001d, 0x02004939    ; 06330: v_readlane_b32 s29, v57, s36
    dd 0xd5010039, 0x0051033a    ; 06338: v_cndmask_b32_e64 v57, v58, 1, s20
    dd 0xbf870091    ; 06340: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010039, 0x00550139    ; 06344: v_cndmask_b32_e64 v57, v57, 0, s21
    dd 0xcf452085, 0x00390083, 0x3b40393a    ; 0634c: v_dual_lshlrev_b32 v58, 5, v57 :: v_dual_bitop2_b32 v59, 3, v57 bitop3:0x40
    dd 0xbf870091    ; 06358: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x367474ff, 0x7fffff80    ; 0635c: v_and_b32_e32 v58, 0x7fffff80, v58
    dd 0xd658003a, 0x04d6753b    ; 06364: v_or3_b32 v58, v59, v58, v53
    dd 0xbfa218fe    ; 0636c: s_cbranch_scc1 6398
    dd 0xd501003b, 0x005a1b02    ; 06370: v_cndmask_b32_e64 v59, v2, v13, s22
    dd 0xbf870112    ; 06378: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd760001f, 0x0200133a    ; 0637c: v_readlane_b32 s31, v58, s9
    dd 0xd501003a, 0x002e193b    ; 06384: v_cndmask_b32_e64 v58, v59, v12, s11
    dd 0xbf870091    ; 0638c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003a, 0x0032173a    ; 06390: v_cndmask_b32_e64 v58, v58, v11, s12
    dd 0xd501003a, 0x0036153a    ; 06398: v_cndmask_b32_e64 v58, v58, v10, s13
    dd 0xbf870091    ; 063a0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003a, 0x003a133a    ; 063a4: v_cndmask_b32_e64 v58, v58, v9, s14
    dd 0xd501003a, 0x003e113a    ; 063ac: v_cndmask_b32_e64 v58, v58, v8, s15
    dd 0xbf870091    ; 063b4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003a, 0x00420f3a    ; 063b8: v_cndmask_b32_e64 v58, v58, v7, s16
    dd 0xd501003a, 0x00460d3a    ; 063c0: v_cndmask_b32_e64 v58, v58, v6, s17
    dd 0xbf870091    ; 063c8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003a, 0x004a0b3a    ; 063cc: v_cndmask_b32_e64 v58, v58, v5, s18
    dd 0xd501003a, 0x004e093a    ; 063d4: v_cndmask_b32_e64 v58, v58, v4, s19
    dd 0xbf870091    ; 063dc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003a, 0x0052073a    ; 063e0: v_cndmask_b32_e64 v58, v58, v3, s20
    dd 0xd501003a, 0x0056053a    ; 063e8: v_cndmask_b32_e64 v58, v58, v2, s21
    dd 0xbf870001    ; 063f0: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd760001c, 0x0200133a    ; 063f4: v_readlane_b32 s28, v58, s9
    dd 0xbe8d007e    ; 063fc: s_mov_b32 s13, exec_lo
    dd 0x7d940209    ; 06400: v_cmpx_eq_u32_e32 s9, v1
    dd 0xbfa50047    ; 06404: s_cbranch_execz 71
    dd 0x7c9a7287    ; 06408: v_cmp_ne_u32_e32 vcc_lo, 7, v57
    dd 0xd44d0002, 0x02027286    ; 0640c: v_cmp_ne_u32_e64 s2, 6, v57
    dd 0xd44d0003, 0x02027285    ; 06414: v_cmp_ne_u32_e64 s3, 5, v57
    dd 0xd44d0004, 0x02027284    ; 0641c: v_cmp_ne_u32_e64 s4, 4, v57
    dd 0xd44d0005, 0x02027283    ; 06424: v_cmp_ne_u32_e64 s5, 3, v57
    dd 0xd44d0006, 0x02027282    ; 0642c: v_cmp_ne_u32_e64 s6, 2, v57
    dd 0xd44d0007, 0x02027281    ; 06434: v_cmp_ne_u32_e64 s7, 1, v57
    dd 0xd44d0008, 0x02027280    ; 0643c: v_cmp_ne_u32_e64 s8, 0, v57
    dd 0xd44d0009, 0x0202728b    ; 06444: v_cmp_ne_u32_e64 s9, 11, v57
    dd 0xd44d000a, 0x0202728a    ; 0644c: v_cmp_ne_u32_e64 s10, 10, v57
    dd 0xd44d000b, 0x02027289    ; 06454: v_cmp_ne_u32_e64 s11, 9, v57
    dd 0xd44d000c, 0x02027288    ; 0645c: v_cmp_ne_u32_e64 s12, 8, v57
    dd 0x024242ff, 0xff800000    ; 06464: v_cndmask_b32_e32 v33, 0xff800000, v33, vcc_lo
    dd 0xd5010020, 0x000a40ff, 0xff800000    ; 0646c: v_cndmask_b32_e64 v32, 0xff800000, v32, s2
    dd 0xd501001f, 0x000e3eff, 0xff800000    ; 06478: v_cndmask_b32_e64 v31, 0xff800000, v31, s3
    dd 0xd501001e, 0x00123cff, 0xff800000    ; 06484: v_cndmask_b32_e64 v30, 0xff800000, v30, s4
    dd 0xd501001b, 0x001636ff, 0xff800000    ; 06490: v_cndmask_b32_e64 v27, 0xff800000, v27, s5
    dd 0xd501001a, 0x001a34ff, 0xff800000    ; 0649c: v_cndmask_b32_e64 v26, 0xff800000, v26, s6
    dd 0xd501001d, 0x001e3aff, 0xff800000    ; 064a8: v_cndmask_b32_e64 v29, 0xff800000, v29, s7
    dd 0xd501001c, 0x002238ff, 0xff800000    ; 064b4: v_cndmask_b32_e64 v28, 0xff800000, v28, s8
    dd 0xd5010025, 0x00264aff, 0xff800000    ; 064c0: v_cndmask_b32_e64 v37, 0xff800000, v37, s9
    dd 0xd5010024, 0x002a48ff, 0xff800000    ; 064cc: v_cndmask_b32_e64 v36, 0xff800000, v36, s10
    dd 0xd5010023, 0x002e46ff, 0xff800000    ; 064d8: v_cndmask_b32_e64 v35, 0xff800000, v35, s11
    dd 0xd5010022, 0x003244ff, 0xff800000    ; 064e4: v_cndmask_b32_e64 v34, 0xff800000, v34, s12
    dd 0xd62a0037, 0x046a3b1c    ; 064f0: v_max3_num_f32 v55, v28, v29, v26
    dd 0xd62a0039, 0x04823f1e    ; 064f8: v_max3_num_f32 v57, v30, v31, v32
    dd 0xbf870113    ; 06500: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd62a003a, 0x04924722    ; 06504: v_max3_num_f32 v58, v34, v35, v36
    dd 0xd62a0037, 0x04e63737    ; 0650c: v_max3_num_f32 v55, v55, v27, v57
    dd 0xbf870091    ; 06514: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd62a0037, 0x04ea4337    ; 06518: v_max3_num_f32 v55, v55, v33, v58
    dd 0x2c6e4b37    ; 06520: v_max_num_f32_e32 v55, v55, v37
    dd 0x8c7e0d7e    ; 06524: s_or_b32 exec_lo, exec_lo, s13
    dd 0xbf870001    ; 06528: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7e7202fa, 0xff016137    ; 0652c: v_mov_b32_dpp v57, v55 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0x7c940224    ; 06534: v_cmp_eq_u32_e32 vcc_lo, s36, v1
    dd 0xd44d0002, 0x02027080    ; 06538: v_cmp_ne_u32_e64 s2, 0, v56
    dd 0xd44d0003, 0x02027081    ; 06540: v_cmp_ne_u32_e64 s3, 1, v56
    dd 0xd44d0004, 0x02027082    ; 06548: v_cmp_ne_u32_e64 s4, 2, v56
    dd 0xd44d0005, 0x02027083    ; 06550: v_cmp_ne_u32_e64 s5, 3, v56
    dd 0xd44d0006, 0x02027084    ; 06558: v_cmp_ne_u32_e64 s6, 4, v56
    dd 0xd44d0007, 0x02027085    ; 06560: v_cmp_ne_u32_e64 s7, 5, v56
    dd 0xd44d0008, 0x02027086    ; 06568: v_cmp_ne_u32_e64 s8, 6, v56
    dd 0xd44d0009, 0x02027087    ; 06570: v_cmp_ne_u32_e64 s9, 7, v56
    dd 0xd44d000a, 0x02027088    ; 06578: v_cmp_ne_u32_e64 s10, 8, v56
    dd 0xd44d000b, 0x02027089    ; 06580: v_cmp_ne_u32_e64 s11, 9, v56
    dd 0xd44d000c, 0x0202708a    ; 06588: v_cmp_ne_u32_e64 s12, 10, v56
    dd 0xd44d000d, 0x0202708b    ; 06590: v_cmp_ne_u32_e64 s13, 11, v56
    dd 0xd5010038, 0x000a58ff, 0xff800000    ; 06598: v_cndmask_b32_e64 v56, 0xff800000, v44, s2
    dd 0xd501003a, 0x000e5aff, 0xff800000    ; 065a4: v_cndmask_b32_e64 v58, 0xff800000, v45, s3
    dd 0xd501003b, 0x001254ff, 0xff800000    ; 065b0: v_cndmask_b32_e64 v59, 0xff800000, v42, s4
    dd 0xd501003c, 0x001656ff, 0xff800000    ; 065bc: v_cndmask_b32_e64 v60, 0xff800000, v43, s5
    dd 0xd501003d, 0x001a60ff, 0xff800000    ; 065c8: v_cndmask_b32_e64 v61, 0xff800000, v48, s6
    dd 0xd501003e, 0x001e62ff, 0xff800000    ; 065d4: v_cndmask_b32_e64 v62, 0xff800000, v49, s7
    dd 0xd501003f, 0x00225cff, 0xff800000    ; 065e0: v_cndmask_b32_e64 v63, 0xff800000, v46, s8
    dd 0xd5010040, 0x00265eff, 0xff800000    ; 065ec: v_cndmask_b32_e64 v64, 0xff800000, v47, s9
    dd 0xd5010041, 0x002a50ff, 0xff800000    ; 065f8: v_cndmask_b32_e64 v65, 0xff800000, v40, s10
    dd 0xd5010042, 0x002e52ff, 0xff800000    ; 06604: v_cndmask_b32_e64 v66, 0xff800000, v41, s11
    dd 0xd5010043, 0x00324cff, 0xff800000    ; 06610: v_cndmask_b32_e64 v67, 0xff800000, v38, s12
    dd 0xbe8200ff, 0xff800000    ; 0661c: s_mov_b32 s2, 0xff800000
    dd 0xbf8701b9    ; 06624: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(VALU_DEP_3)
    dd 0xcf24a002, 0x0d270137, 0x39003944    ; 06628: v_dual_cndmask_b32 v68, s2, v39, s13 :: v_dual_max_num_f32 v57, v55, v57
    dd 0xca52812f, 0x2f2e7f2e    ; 06634: v_dual_cndmask_b32 v47, v47, v64 :: v_dual_cndmask_b32 v46, v46, v63
    dd 0xca527d31, 0x31307b30    ; 0663c: v_dual_cndmask_b32 v49, v49, v62 :: v_dual_cndmask_b32 v48, v48, v61
    dd 0x7e7a02fa, 0xff016239    ; 06644: v_mov_b32_dpp v61, v57 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xca52792b, 0x2b2a772a    ; 0664c: v_dual_cndmask_b32 v43, v43, v60 :: v_dual_cndmask_b32 v42, v42, v59
    dd 0xca52752d, 0x2d2c712c    ; 06654: v_dual_cndmask_b32 v45, v45, v58 :: v_dual_cndmask_b32 v44, v44, v56
    dd 0xca528927, 0x27268726    ; 0665c: v_dual_cndmask_b32 v39, v39, v68 :: v_dual_cndmask_b32 v38, v38, v67
    dd 0xca528529, 0x29288328    ; 06664: v_dual_cndmask_b32 v41, v41, v66 :: v_dual_cndmask_b32 v40, v40, v65
    dd 0xbf870233    ; 0666c: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(VALU_DEP_4)
    dd 0xd62a0038, 0x04aa5b2c    ; 06670: v_max3_num_f32 v56, v44, v45, v42
    dd 0xd62a003a, 0x04ba6330    ; 06678: v_max3_num_f32 v58, v48, v49, v46
    dd 0x2c727b39    ; 06680: v_max_num_f32_e32 v57, v57, v61
    dd 0xd62a003b, 0x049a5328    ; 06684: v_max3_num_f32 v59, v40, v41, v38
    dd 0xbf870193    ; 0668c: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd62a0038, 0x04ea5738    ; 06690: v_max3_num_f32 v56, v56, v43, v58
    dd 0x7e7402fa, 0xff016439    ; 06698: v_mov_b32_dpp v58, v57 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870092    ; 066a0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd62a0038, 0x04ee5f38    ; 066a4: v_max3_num_f32 v56, v56, v47, v59
    dd 0xca947539, 0x39384f38    ; 066ac: v_dual_max_num_f32 v57, v57, v58 :: v_dual_max_num_f32 v56, v56, v39
    dd 0xbf870111    ; 066b4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x7e7402fa, 0xff016839    ; 066b8: v_mov_b32_dpp v58, v57 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0x7e7602fa, 0xff016138    ; 066c0: v_mov_b32_dpp v59, v56 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf8700c1    ; 066c8: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_1)
    dd 0xcf28a139, 0x003a0138, 0x3b003b39    ; 066cc: v_dual_max_num_f32 v57, v57, v58 :: v_dual_max_num_f32 v59, v56, v59
    dd 0xbf880f9f    ; 066d8: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x3a003936    ; 066dc: ds_bpermute_b32 v58, v54, v57
    dd 0x7e7802fa, 0xff01623b    ; 066e4: v_mov_b32_dpp v60, v59 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0x2c76793b    ; 066ec: v_max_num_f32_e32 v59, v59, v60
    dd 0xbf870091    ; 066f0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x7e7802fa, 0xff01643b    ; 066f4: v_mov_b32_dpp v60, v59 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0x2c76793b    ; 066fc: v_max_num_f32_e32 v59, v59, v60
    dd 0xbf870091    ; 06700: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x7e7802fa, 0xff01683b    ; 06704: v_mov_b32_dpp v60, v59 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0x2c76793b    ; 0670c: v_max_num_f32_e32 v59, v59, v60
    dd 0xbf880f9f    ; 06710: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x3c003b36    ; 06714: ds_bpermute_b32 v60, v54, v59
    dd 0xbfc60000    ; 0671c: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 06720: s_wait_alu depctr_vm_vsrc(0)
    dd 0x2c76793b    ; 06724: v_max_num_f32_e32 v59, v59, v60
    dd 0xbf870001    ; 06728: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd412000d, 0x02027738    ; 0672c: v_cmp_eq_f32_e64 s13, v56, v59
    dd 0xd412000c, 0x02027727    ; 06734: v_cmp_eq_f32_e64 s12, v39, v59
    dd 0xd412000b, 0x02027726    ; 0673c: v_cmp_eq_f32_e64 s11, v38, v59
    dd 0xd412000a, 0x02027729    ; 06744: v_cmp_eq_f32_e64 s10, v41, v59
    dd 0xd4120009, 0x02027728    ; 0674c: v_cmp_eq_f32_e64 s9, v40, v59
    dd 0xd4120008, 0x0202772f    ; 06754: v_cmp_eq_f32_e64 s8, v47, v59
    dd 0xd4120007, 0x0202772e    ; 0675c: v_cmp_eq_f32_e64 s7, v46, v59
    dd 0xd4120006, 0x02027731    ; 06764: v_cmp_eq_f32_e64 s6, v49, v59
    dd 0xd4120005, 0x02027730    ; 0676c: v_cmp_eq_f32_e64 s5, v48, v59
    dd 0xd4120004, 0x0202772b    ; 06774: v_cmp_eq_f32_e64 s4, v43, v59
    dd 0xd4120003, 0x0202772a    ; 0677c: v_cmp_eq_f32_e64 s3, v42, v59
    dd 0xd4120002, 0x0202772d    ; 06784: v_cmp_eq_f32_e64 s2, v45, v59
    dd 0x7c24772c    ; 0678c: v_cmp_eq_f32_e32 vcc_lo, v44, v59
    dd 0xd5010038, 0x00311680    ; 06790: v_cndmask_b32_e64 v56, 0, 11, s12
    dd 0xbe8f080d    ; 06798: s_ctz_i32_b32 s15, s13
    dd 0xbf07800d    ; 0679c: s_cmp_lg_u32 s13, 0
    dd 0x9828800f    ; 067a0: s_cselect_b32 s40, s15, 0
    dd 0xbf8704a1    ; 067a4: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xd5010038, 0x002d1538    ; 067a8: v_cndmask_b32_e64 v56, v56, 10, s11
    dd 0x810ec10d    ; 067b0: s_add_co_i32 s14, s13, -1
    dd 0x8b0e0e0d    ; 067b4: s_and_b32 s14, s13, s14
    dd 0xbf870091    ; 067b8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010038, 0x00291338    ; 067bc: v_cndmask_b32_e64 v56, v56, 9, s10
    dd 0xd5010038, 0x00251138    ; 067c4: v_cndmask_b32_e64 v56, v56, 8, s9
    dd 0xbf870091    ; 067cc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010038, 0x00210f38    ; 067d0: v_cndmask_b32_e64 v56, v56, 7, s8
    dd 0xd5010038, 0x001d0d38    ; 067d8: v_cndmask_b32_e64 v56, v56, 6, s7
    dd 0xbf870091    ; 067e0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010038, 0x00190b38    ; 067e4: v_cndmask_b32_e64 v56, v56, 5, s6
    dd 0xd5010038, 0x00150938    ; 067ec: v_cndmask_b32_e64 v56, v56, 4, s5
    dd 0xbf870091    ; 067f4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010038, 0x00110738    ; 067f8: v_cndmask_b32_e64 v56, v56, 3, s4
    dd 0xd5010038, 0x000d0538    ; 06800: v_cndmask_b32_e64 v56, v56, 2, s3
    dd 0xbf870091    ; 06808: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010038, 0x00090338    ; 0680c: v_cndmask_b32_e64 v56, v56, 1, s2
    dd 0xd5010038, 0x01a90138    ; 06814: v_cndmask_b32_e64 v56, v56, 0, vcc_lo
    dd 0xbf870091    ; 0681c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf452085, 0x00380083, 0x3c40383b    ; 06820: v_dual_lshlrev_b32 v59, 5, v56 :: v_dual_bitop2_b32 v60, 3, v56 bitop3:0x40
    dd 0x367676ff, 0x7fffff80    ; 0682c: v_and_b32_e32 v59, 0x7fffff80, v59
    dd 0xbf870001    ; 06834: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd658003b, 0x04d6773c    ; 06838: v_or3_b32 v59, v60, v59, v53
    dd 0xbfa217ee    ; 06840: s_cbranch_scc1 6126
    dd 0xcf289139, 0x003a010e, 0x3a0c1939    ; 06844: v_dual_max_num_f32 v57, v57, v58 :: v_dual_cndmask_b32 v58, v14, v25, s12
    dd 0xbf870112    ; 06850: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd7600026, 0x0200513b    ; 06854: v_readlane_b32 s38, v59, s40
    dd 0xd4120017, 0x02027337    ; 0685c: v_cmp_eq_f32_e64 s23, v55, v57
    dd 0xbf870003    ; 06864: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd501003a, 0x002e313a    ; 06868: v_cndmask_b32_e64 v58, v58, v24, s11
    dd 0xd4120016, 0x02027325    ; 06870: v_cmp_eq_f32_e64 s22, v37, v57
    dd 0xd412000b, 0x02027324    ; 06878: v_cmp_eq_f32_e64 s11, v36, v57
    dd 0xd412000c, 0x02027323    ; 06880: v_cmp_eq_f32_e64 s12, v35, v57
    dd 0xd412000d, 0x02027322    ; 06888: v_cmp_eq_f32_e64 s13, v34, v57
    dd 0xd412000e, 0x02027321    ; 06890: v_cmp_eq_f32_e64 s14, v33, v57
    dd 0xd412000f, 0x02027320    ; 06898: v_cmp_eq_f32_e64 s15, v32, v57
    dd 0xd4120010, 0x0202731f    ; 068a0: v_cmp_eq_f32_e64 s16, v31, v57
    dd 0xd4120011, 0x0202731e    ; 068a8: v_cmp_eq_f32_e64 s17, v30, v57
    dd 0xd4120012, 0x0202731b    ; 068b0: v_cmp_eq_f32_e64 s18, v27, v57
    dd 0xd4120013, 0x0202731a    ; 068b8: v_cmp_eq_f32_e64 s19, v26, v57
    dd 0xd4120014, 0x0202731d    ; 068c0: v_cmp_eq_f32_e64 s20, v29, v57
    dd 0xd4120015, 0x0202731c    ; 068c8: v_cmp_eq_f32_e64 s21, v28, v57
    dd 0xd5010039, 0x002a2f3a    ; 068d0: v_cndmask_b32_e64 v57, v58, v23, s10
    dd 0xd501003a, 0x00591680    ; 068d8: v_cndmask_b32_e64 v58, 0, 11, s22
    dd 0xbe8a0817    ; 068e0: s_ctz_i32_b32 s10, s23
    dd 0xbf078017    ; 068e4: s_cmp_lg_u32 s23, 0
    dd 0xbf870112    ; 068e8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x00262d39    ; 068ec: v_cndmask_b32_e64 v57, v57, v22, s9
    dd 0xd501003a, 0x002d153a    ; 068f4: v_cndmask_b32_e64 v58, v58, 10, s11
    dd 0x9809800a    ; 068fc: s_cselect_b32 s9, s10, 0
    dd 0x8124c117    ; 06900: s_add_co_i32 s36, s23, -1
    dd 0xbf870112    ; 06904: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x00222b39    ; 06908: v_cndmask_b32_e64 v57, v57, v21, s8
    dd 0xd501003a, 0x0031133a    ; 06910: v_cndmask_b32_e64 v58, v58, 9, s12
    dd 0x8b082417    ; 06918: s_and_b32 s8, s23, s36
    dd 0xbf870112    ; 0691c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x001e2939    ; 06920: v_cndmask_b32_e64 v57, v57, v20, s7
    dd 0xd501003a, 0x0035113a    ; 06928: v_cndmask_b32_e64 v58, v58, 8, s13
    dd 0xbf870112    ; 06930: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x001a2739    ; 06934: v_cndmask_b32_e64 v57, v57, v19, s6
    dd 0xd501003a, 0x00390f3a    ; 0693c: v_cndmask_b32_e64 v58, v58, 7, s14
    dd 0xbf870112    ; 06944: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x00162539    ; 06948: v_cndmask_b32_e64 v57, v57, v18, s5
    dd 0xd501003a, 0x003d0d3a    ; 06950: v_cndmask_b32_e64 v58, v58, 6, s15
    dd 0xbf870112    ; 06958: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x00122339    ; 0695c: v_cndmask_b32_e64 v57, v57, v17, s4
    dd 0xd501003a, 0x00410b3a    ; 06964: v_cndmask_b32_e64 v58, v58, 5, s16
    dd 0xbf870112    ; 0696c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x000e2139    ; 06970: v_cndmask_b32_e64 v57, v57, v16, s3
    dd 0xd501003a, 0x0045093a    ; 06978: v_cndmask_b32_e64 v58, v58, 4, s17
    dd 0xbf870112    ; 06980: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x000a1f39    ; 06984: v_cndmask_b32_e64 v57, v57, v15, s2
    dd 0xd501003a, 0x0049073a    ; 0698c: v_cndmask_b32_e64 v58, v58, 3, s18
    dd 0xbf870112    ; 06994: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x02721d39    ; 06998: v_cndmask_b32_e32 v57, v57, v14, vcc_lo
    dd 0xd501003a, 0x004d053a    ; 0699c: v_cndmask_b32_e64 v58, v58, 2, s19
    dd 0xbf870112    ; 069a4: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd7600025, 0x02005139    ; 069a8: v_readlane_b32 s37, v57, s40
    dd 0xd5010039, 0x0051033a    ; 069b0: v_cndmask_b32_e64 v57, v58, 1, s20
    dd 0xbf870091    ; 069b8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010039, 0x00550139    ; 069bc: v_cndmask_b32_e64 v57, v57, 0, s21
    dd 0xcf452085, 0x00390083, 0x3b40393a    ; 069c4: v_dual_lshlrev_b32 v58, 5, v57 :: v_dual_bitop2_b32 v59, 3, v57 bitop3:0x40
    dd 0xbf870091    ; 069d0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x367474ff, 0x7fffff80    ; 069d4: v_and_b32_e32 v58, 0x7fffff80, v58
    dd 0xd658003a, 0x04d6753b    ; 069dc: v_or3_b32 v58, v59, v58, v53
    dd 0xbfa217ac    ; 069e4: s_cbranch_scc1 6060
    dd 0xd501003b, 0x005a1b02    ; 069e8: v_cndmask_b32_e64 v59, v2, v13, s22
    dd 0xbf870112    ; 069f0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd7600027, 0x0200133a    ; 069f4: v_readlane_b32 s39, v58, s9
    dd 0xd501003a, 0x002e193b    ; 069fc: v_cndmask_b32_e64 v58, v59, v12, s11
    dd 0xbf870091    ; 06a04: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003a, 0x0032173a    ; 06a08: v_cndmask_b32_e64 v58, v58, v11, s12
    dd 0xd501003a, 0x0036153a    ; 06a10: v_cndmask_b32_e64 v58, v58, v10, s13
    dd 0xbf870091    ; 06a18: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003a, 0x003a133a    ; 06a1c: v_cndmask_b32_e64 v58, v58, v9, s14
    dd 0xd501003a, 0x003e113a    ; 06a24: v_cndmask_b32_e64 v58, v58, v8, s15
    dd 0xbf870091    ; 06a2c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003a, 0x00420f3a    ; 06a30: v_cndmask_b32_e64 v58, v58, v7, s16
    dd 0xd501003a, 0x00460d3a    ; 06a38: v_cndmask_b32_e64 v58, v58, v6, s17
    dd 0xbf870091    ; 06a40: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003a, 0x004a0b3a    ; 06a44: v_cndmask_b32_e64 v58, v58, v5, s18
    dd 0xd501003a, 0x004e093a    ; 06a4c: v_cndmask_b32_e64 v58, v58, v4, s19
    dd 0xbf870091    ; 06a54: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003a, 0x0052073a    ; 06a58: v_cndmask_b32_e64 v58, v58, v3, s20
    dd 0xd501003a, 0x0056053a    ; 06a60: v_cndmask_b32_e64 v58, v58, v2, s21
    dd 0xbf870001    ; 06a68: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd7600024, 0x0200133a    ; 06a6c: v_readlane_b32 s36, v58, s9
    dd 0xbe8d007e    ; 06a74: s_mov_b32 s13, exec_lo
    dd 0x7d940209    ; 06a78: v_cmpx_eq_u32_e32 s9, v1
    dd 0xbfa50047    ; 06a7c: s_cbranch_execz 71
    dd 0x7c9a7287    ; 06a80: v_cmp_ne_u32_e32 vcc_lo, 7, v57
    dd 0xd44d0002, 0x02027286    ; 06a84: v_cmp_ne_u32_e64 s2, 6, v57
    dd 0xd44d0003, 0x02027285    ; 06a8c: v_cmp_ne_u32_e64 s3, 5, v57
    dd 0xd44d0004, 0x02027284    ; 06a94: v_cmp_ne_u32_e64 s4, 4, v57
    dd 0xd44d0005, 0x02027283    ; 06a9c: v_cmp_ne_u32_e64 s5, 3, v57
    dd 0xd44d0006, 0x02027282    ; 06aa4: v_cmp_ne_u32_e64 s6, 2, v57
    dd 0xd44d0007, 0x02027281    ; 06aac: v_cmp_ne_u32_e64 s7, 1, v57
    dd 0xd44d0008, 0x02027280    ; 06ab4: v_cmp_ne_u32_e64 s8, 0, v57
    dd 0xd44d0009, 0x0202728b    ; 06abc: v_cmp_ne_u32_e64 s9, 11, v57
    dd 0xd44d000a, 0x0202728a    ; 06ac4: v_cmp_ne_u32_e64 s10, 10, v57
    dd 0xd44d000b, 0x02027289    ; 06acc: v_cmp_ne_u32_e64 s11, 9, v57
    dd 0xd44d000c, 0x02027288    ; 06ad4: v_cmp_ne_u32_e64 s12, 8, v57
    dd 0x024242ff, 0xff800000    ; 06adc: v_cndmask_b32_e32 v33, 0xff800000, v33, vcc_lo
    dd 0xd5010020, 0x000a40ff, 0xff800000    ; 06ae4: v_cndmask_b32_e64 v32, 0xff800000, v32, s2
    dd 0xd501001f, 0x000e3eff, 0xff800000    ; 06af0: v_cndmask_b32_e64 v31, 0xff800000, v31, s3
    dd 0xd501001e, 0x00123cff, 0xff800000    ; 06afc: v_cndmask_b32_e64 v30, 0xff800000, v30, s4
    dd 0xd501001b, 0x001636ff, 0xff800000    ; 06b08: v_cndmask_b32_e64 v27, 0xff800000, v27, s5
    dd 0xd501001a, 0x001a34ff, 0xff800000    ; 06b14: v_cndmask_b32_e64 v26, 0xff800000, v26, s6
    dd 0xd501001d, 0x001e3aff, 0xff800000    ; 06b20: v_cndmask_b32_e64 v29, 0xff800000, v29, s7
    dd 0xd501001c, 0x002238ff, 0xff800000    ; 06b2c: v_cndmask_b32_e64 v28, 0xff800000, v28, s8
    dd 0xd5010025, 0x00264aff, 0xff800000    ; 06b38: v_cndmask_b32_e64 v37, 0xff800000, v37, s9
    dd 0xd5010024, 0x002a48ff, 0xff800000    ; 06b44: v_cndmask_b32_e64 v36, 0xff800000, v36, s10
    dd 0xd5010023, 0x002e46ff, 0xff800000    ; 06b50: v_cndmask_b32_e64 v35, 0xff800000, v35, s11
    dd 0xd5010022, 0x003244ff, 0xff800000    ; 06b5c: v_cndmask_b32_e64 v34, 0xff800000, v34, s12
    dd 0xd62a0037, 0x046a3b1c    ; 06b68: v_max3_num_f32 v55, v28, v29, v26
    dd 0xd62a0039, 0x04823f1e    ; 06b70: v_max3_num_f32 v57, v30, v31, v32
    dd 0xbf870113    ; 06b78: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd62a003a, 0x04924722    ; 06b7c: v_max3_num_f32 v58, v34, v35, v36
    dd 0xd62a0037, 0x04e63737    ; 06b84: v_max3_num_f32 v55, v55, v27, v57
    dd 0xbf870091    ; 06b8c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd62a0037, 0x04ea4337    ; 06b90: v_max3_num_f32 v55, v55, v33, v58
    dd 0x2c6e4b37    ; 06b98: v_max_num_f32_e32 v55, v55, v37
    dd 0x8c7e0d7e    ; 06b9c: s_or_b32 exec_lo, exec_lo, s13
    dd 0xbf870001    ; 06ba0: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7e7202fa, 0xff016137    ; 06ba4: v_mov_b32_dpp v57, v55 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0x7c940228    ; 06bac: v_cmp_eq_u32_e32 vcc_lo, s40, v1
    dd 0xd44d0002, 0x02027080    ; 06bb0: v_cmp_ne_u32_e64 s2, 0, v56
    dd 0xd44d0003, 0x02027081    ; 06bb8: v_cmp_ne_u32_e64 s3, 1, v56
    dd 0xd44d0004, 0x02027082    ; 06bc0: v_cmp_ne_u32_e64 s4, 2, v56
    dd 0xd44d0005, 0x02027083    ; 06bc8: v_cmp_ne_u32_e64 s5, 3, v56
    dd 0xd44d0006, 0x02027084    ; 06bd0: v_cmp_ne_u32_e64 s6, 4, v56
    dd 0xd44d0007, 0x02027085    ; 06bd8: v_cmp_ne_u32_e64 s7, 5, v56
    dd 0xd44d0008, 0x02027086    ; 06be0: v_cmp_ne_u32_e64 s8, 6, v56
    dd 0xd44d0009, 0x02027087    ; 06be8: v_cmp_ne_u32_e64 s9, 7, v56
    dd 0xd44d000a, 0x02027088    ; 06bf0: v_cmp_ne_u32_e64 s10, 8, v56
    dd 0xd44d000b, 0x02027089    ; 06bf8: v_cmp_ne_u32_e64 s11, 9, v56
    dd 0xd44d000c, 0x0202708a    ; 06c00: v_cmp_ne_u32_e64 s12, 10, v56
    dd 0xd44d000d, 0x0202708b    ; 06c08: v_cmp_ne_u32_e64 s13, 11, v56
    dd 0xd5010038, 0x000a58ff, 0xff800000    ; 06c10: v_cndmask_b32_e64 v56, 0xff800000, v44, s2
    dd 0xd501003a, 0x000e5aff, 0xff800000    ; 06c1c: v_cndmask_b32_e64 v58, 0xff800000, v45, s3
    dd 0xd501003b, 0x001254ff, 0xff800000    ; 06c28: v_cndmask_b32_e64 v59, 0xff800000, v42, s4
    dd 0xd501003c, 0x001656ff, 0xff800000    ; 06c34: v_cndmask_b32_e64 v60, 0xff800000, v43, s5
    dd 0xd501003d, 0x001a60ff, 0xff800000    ; 06c40: v_cndmask_b32_e64 v61, 0xff800000, v48, s6
    dd 0xd501003e, 0x001e62ff, 0xff800000    ; 06c4c: v_cndmask_b32_e64 v62, 0xff800000, v49, s7
    dd 0xd501003f, 0x00225cff, 0xff800000    ; 06c58: v_cndmask_b32_e64 v63, 0xff800000, v46, s8
    dd 0xd5010040, 0x00265eff, 0xff800000    ; 06c64: v_cndmask_b32_e64 v64, 0xff800000, v47, s9
    dd 0xd5010041, 0x002a50ff, 0xff800000    ; 06c70: v_cndmask_b32_e64 v65, 0xff800000, v40, s10
    dd 0xd5010042, 0x002e52ff, 0xff800000    ; 06c7c: v_cndmask_b32_e64 v66, 0xff800000, v41, s11
    dd 0xd5010043, 0x00324cff, 0xff800000    ; 06c88: v_cndmask_b32_e64 v67, 0xff800000, v38, s12
    dd 0xbe8200ff, 0xff800000    ; 06c94: s_mov_b32 s2, 0xff800000
    dd 0xbf8701b9    ; 06c9c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(VALU_DEP_3)
    dd 0xcf24a002, 0x0d270137, 0x39003944    ; 06ca0: v_dual_cndmask_b32 v68, s2, v39, s13 :: v_dual_max_num_f32 v57, v55, v57
    dd 0xca52812f, 0x2f2e7f2e    ; 06cac: v_dual_cndmask_b32 v47, v47, v64 :: v_dual_cndmask_b32 v46, v46, v63
    dd 0xca527d31, 0x31307b30    ; 06cb4: v_dual_cndmask_b32 v49, v49, v62 :: v_dual_cndmask_b32 v48, v48, v61
    dd 0x7e7a02fa, 0xff016239    ; 06cbc: v_mov_b32_dpp v61, v57 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xca52792b, 0x2b2a772a    ; 06cc4: v_dual_cndmask_b32 v43, v43, v60 :: v_dual_cndmask_b32 v42, v42, v59
    dd 0xca52752d, 0x2d2c712c    ; 06ccc: v_dual_cndmask_b32 v45, v45, v58 :: v_dual_cndmask_b32 v44, v44, v56
    dd 0xca528927, 0x27268726    ; 06cd4: v_dual_cndmask_b32 v39, v39, v68 :: v_dual_cndmask_b32 v38, v38, v67
    dd 0xca528529, 0x29288328    ; 06cdc: v_dual_cndmask_b32 v41, v41, v66 :: v_dual_cndmask_b32 v40, v40, v65
    dd 0xbf870233    ; 06ce4: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(VALU_DEP_4)
    dd 0xd62a0038, 0x04aa5b2c    ; 06ce8: v_max3_num_f32 v56, v44, v45, v42
    dd 0xd62a003a, 0x04ba6330    ; 06cf0: v_max3_num_f32 v58, v48, v49, v46
    dd 0x2c727b39    ; 06cf8: v_max_num_f32_e32 v57, v57, v61
    dd 0xd62a003b, 0x049a5328    ; 06cfc: v_max3_num_f32 v59, v40, v41, v38
    dd 0xbf870193    ; 06d04: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd62a0038, 0x04ea5738    ; 06d08: v_max3_num_f32 v56, v56, v43, v58
    dd 0x7e7402fa, 0xff016439    ; 06d10: v_mov_b32_dpp v58, v57 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870092    ; 06d18: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd62a0038, 0x04ee5f38    ; 06d1c: v_max3_num_f32 v56, v56, v47, v59
    dd 0xca947539, 0x39384f38    ; 06d24: v_dual_max_num_f32 v57, v57, v58 :: v_dual_max_num_f32 v56, v56, v39
    dd 0xbf870111    ; 06d2c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x7e7402fa, 0xff016839    ; 06d30: v_mov_b32_dpp v58, v57 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0x7e7602fa, 0xff016138    ; 06d38: v_mov_b32_dpp v59, v56 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf8700c1    ; 06d40: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_1)
    dd 0xcf28a139, 0x003a0138, 0x3b003b39    ; 06d44: v_dual_max_num_f32 v57, v57, v58 :: v_dual_max_num_f32 v59, v56, v59
    dd 0xbf880f9f    ; 06d50: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x3a003936    ; 06d54: ds_bpermute_b32 v58, v54, v57
    dd 0x7e7802fa, 0xff01623b    ; 06d5c: v_mov_b32_dpp v60, v59 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0x2c76793b    ; 06d64: v_max_num_f32_e32 v59, v59, v60
    dd 0xbf870091    ; 06d68: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x7e7802fa, 0xff01643b    ; 06d6c: v_mov_b32_dpp v60, v59 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0x2c76793b    ; 06d74: v_max_num_f32_e32 v59, v59, v60
    dd 0xbf870091    ; 06d78: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x7e7802fa, 0xff01683b    ; 06d7c: v_mov_b32_dpp v60, v59 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0x2c76793b    ; 06d84: v_max_num_f32_e32 v59, v59, v60
    dd 0xbf880f9f    ; 06d88: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x3c003b36    ; 06d8c: ds_bpermute_b32 v60, v54, v59
    dd 0xbfc60000    ; 06d94: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 06d98: s_wait_alu depctr_vm_vsrc(0)
    dd 0x2c76793b    ; 06d9c: v_max_num_f32_e32 v59, v59, v60
    dd 0xbf870001    ; 06da0: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd412000d, 0x02027738    ; 06da4: v_cmp_eq_f32_e64 s13, v56, v59
    dd 0xd412000c, 0x02027727    ; 06dac: v_cmp_eq_f32_e64 s12, v39, v59
    dd 0xd412000b, 0x02027726    ; 06db4: v_cmp_eq_f32_e64 s11, v38, v59
    dd 0xd412000a, 0x02027729    ; 06dbc: v_cmp_eq_f32_e64 s10, v41, v59
    dd 0xd4120009, 0x02027728    ; 06dc4: v_cmp_eq_f32_e64 s9, v40, v59
    dd 0xd4120008, 0x0202772f    ; 06dcc: v_cmp_eq_f32_e64 s8, v47, v59
    dd 0xd4120007, 0x0202772e    ; 06dd4: v_cmp_eq_f32_e64 s7, v46, v59
    dd 0xd4120006, 0x02027731    ; 06ddc: v_cmp_eq_f32_e64 s6, v49, v59
    dd 0xd4120005, 0x02027730    ; 06de4: v_cmp_eq_f32_e64 s5, v48, v59
    dd 0xd4120004, 0x0202772b    ; 06dec: v_cmp_eq_f32_e64 s4, v43, v59
    dd 0xd4120003, 0x0202772a    ; 06df4: v_cmp_eq_f32_e64 s3, v42, v59
    dd 0xd4120002, 0x0202772d    ; 06dfc: v_cmp_eq_f32_e64 s2, v45, v59
    dd 0x7c24772c    ; 06e04: v_cmp_eq_f32_e32 vcc_lo, v44, v59
    dd 0xd5010038, 0x00311680    ; 06e08: v_cndmask_b32_e64 v56, 0, 11, s12
    dd 0xbe8f080d    ; 06e10: s_ctz_i32_b32 s15, s13
    dd 0xbf07800d    ; 06e14: s_cmp_lg_u32 s13, 0
    dd 0x982c800f    ; 06e18: s_cselect_b32 s44, s15, 0
    dd 0xbf8704a1    ; 06e1c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xd5010038, 0x002d1538    ; 06e20: v_cndmask_b32_e64 v56, v56, 10, s11
    dd 0x810ec10d    ; 06e28: s_add_co_i32 s14, s13, -1
    dd 0x8b0e0e0d    ; 06e2c: s_and_b32 s14, s13, s14
    dd 0xbf870091    ; 06e30: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010038, 0x00291338    ; 06e34: v_cndmask_b32_e64 v56, v56, 9, s10
    dd 0xd5010038, 0x00251138    ; 06e3c: v_cndmask_b32_e64 v56, v56, 8, s9
    dd 0xbf870091    ; 06e44: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010038, 0x00210f38    ; 06e48: v_cndmask_b32_e64 v56, v56, 7, s8
    dd 0xd5010038, 0x001d0d38    ; 06e50: v_cndmask_b32_e64 v56, v56, 6, s7
    dd 0xbf870091    ; 06e58: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010038, 0x00190b38    ; 06e5c: v_cndmask_b32_e64 v56, v56, 5, s6
    dd 0xd5010038, 0x00150938    ; 06e64: v_cndmask_b32_e64 v56, v56, 4, s5
    dd 0xbf870091    ; 06e6c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010038, 0x00110738    ; 06e70: v_cndmask_b32_e64 v56, v56, 3, s4
    dd 0xd5010038, 0x000d0538    ; 06e78: v_cndmask_b32_e64 v56, v56, 2, s3
    dd 0xbf870091    ; 06e80: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010038, 0x00090338    ; 06e84: v_cndmask_b32_e64 v56, v56, 1, s2
    dd 0xd5010038, 0x01a90138    ; 06e8c: v_cndmask_b32_e64 v56, v56, 0, vcc_lo
    dd 0xbf870091    ; 06e94: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf452085, 0x00380083, 0x3c40383b    ; 06e98: v_dual_lshlrev_b32 v59, 5, v56 :: v_dual_bitop2_b32 v60, 3, v56 bitop3:0x40
    dd 0x367676ff, 0x7fffff80    ; 06ea4: v_and_b32_e32 v59, 0x7fffff80, v59
    dd 0xbf870001    ; 06eac: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd658003b, 0x04d6773c    ; 06eb0: v_or3_b32 v59, v60, v59, v53
    dd 0xbfa2169c    ; 06eb8: s_cbranch_scc1 5788
    dd 0xcf289139, 0x003a010e, 0x3a0c1939    ; 06ebc: v_dual_max_num_f32 v57, v57, v58 :: v_dual_cndmask_b32 v58, v14, v25, s12
    dd 0xbf870112    ; 06ec8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd7600029, 0x0200593b    ; 06ecc: v_readlane_b32 s41, v59, s44
    dd 0xd4120017, 0x02027337    ; 06ed4: v_cmp_eq_f32_e64 s23, v55, v57
    dd 0xbf870003    ; 06edc: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd501003a, 0x002e313a    ; 06ee0: v_cndmask_b32_e64 v58, v58, v24, s11
    dd 0xd4120016, 0x02027325    ; 06ee8: v_cmp_eq_f32_e64 s22, v37, v57
    dd 0xd412000b, 0x02027324    ; 06ef0: v_cmp_eq_f32_e64 s11, v36, v57
    dd 0xd412000c, 0x02027323    ; 06ef8: v_cmp_eq_f32_e64 s12, v35, v57
    dd 0xd412000d, 0x02027322    ; 06f00: v_cmp_eq_f32_e64 s13, v34, v57
    dd 0xd412000e, 0x02027321    ; 06f08: v_cmp_eq_f32_e64 s14, v33, v57
    dd 0xd412000f, 0x02027320    ; 06f10: v_cmp_eq_f32_e64 s15, v32, v57
    dd 0xd4120010, 0x0202731f    ; 06f18: v_cmp_eq_f32_e64 s16, v31, v57
    dd 0xd4120011, 0x0202731e    ; 06f20: v_cmp_eq_f32_e64 s17, v30, v57
    dd 0xd4120012, 0x0202731b    ; 06f28: v_cmp_eq_f32_e64 s18, v27, v57
    dd 0xd4120013, 0x0202731a    ; 06f30: v_cmp_eq_f32_e64 s19, v26, v57
    dd 0xd4120014, 0x0202731d    ; 06f38: v_cmp_eq_f32_e64 s20, v29, v57
    dd 0xd4120015, 0x0202731c    ; 06f40: v_cmp_eq_f32_e64 s21, v28, v57
    dd 0xd5010039, 0x002a2f3a    ; 06f48: v_cndmask_b32_e64 v57, v58, v23, s10
    dd 0xd501003a, 0x00591680    ; 06f50: v_cndmask_b32_e64 v58, 0, 11, s22
    dd 0xbe8a0817    ; 06f58: s_ctz_i32_b32 s10, s23
    dd 0xbf078017    ; 06f5c: s_cmp_lg_u32 s23, 0
    dd 0xbf870112    ; 06f60: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x00262d39    ; 06f64: v_cndmask_b32_e64 v57, v57, v22, s9
    dd 0xd501003a, 0x002d153a    ; 06f6c: v_cndmask_b32_e64 v58, v58, 10, s11
    dd 0x9809800a    ; 06f74: s_cselect_b32 s9, s10, 0
    dd 0x8128c117    ; 06f78: s_add_co_i32 s40, s23, -1
    dd 0xbf870112    ; 06f7c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x00222b39    ; 06f80: v_cndmask_b32_e64 v57, v57, v21, s8
    dd 0xd501003a, 0x0031133a    ; 06f88: v_cndmask_b32_e64 v58, v58, 9, s12
    dd 0x8b082817    ; 06f90: s_and_b32 s8, s23, s40
    dd 0xbf870112    ; 06f94: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x001e2939    ; 06f98: v_cndmask_b32_e64 v57, v57, v20, s7
    dd 0xd501003a, 0x0035113a    ; 06fa0: v_cndmask_b32_e64 v58, v58, 8, s13
    dd 0xbf870112    ; 06fa8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x001a2739    ; 06fac: v_cndmask_b32_e64 v57, v57, v19, s6
    dd 0xd501003a, 0x00390f3a    ; 06fb4: v_cndmask_b32_e64 v58, v58, 7, s14
    dd 0xbf870112    ; 06fbc: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x00162539    ; 06fc0: v_cndmask_b32_e64 v57, v57, v18, s5
    dd 0xd501003a, 0x003d0d3a    ; 06fc8: v_cndmask_b32_e64 v58, v58, 6, s15
    dd 0xbf870112    ; 06fd0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x00122339    ; 06fd4: v_cndmask_b32_e64 v57, v57, v17, s4
    dd 0xd501003a, 0x00410b3a    ; 06fdc: v_cndmask_b32_e64 v58, v58, 5, s16
    dd 0xbf870112    ; 06fe4: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x000e2139    ; 06fe8: v_cndmask_b32_e64 v57, v57, v16, s3
    dd 0xd501003a, 0x0045093a    ; 06ff0: v_cndmask_b32_e64 v58, v58, 4, s17
    dd 0xbf870112    ; 06ff8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x000a1f39    ; 06ffc: v_cndmask_b32_e64 v57, v57, v15, s2
    dd 0xd501003a, 0x0049073a    ; 07004: v_cndmask_b32_e64 v58, v58, 3, s18
    dd 0xbf870112    ; 0700c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x02721d39    ; 07010: v_cndmask_b32_e32 v57, v57, v14, vcc_lo
    dd 0xd501003a, 0x004d053a    ; 07014: v_cndmask_b32_e64 v58, v58, 2, s19
    dd 0xbf870112    ; 0701c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd760002a, 0x02005939    ; 07020: v_readlane_b32 s42, v57, s44
    dd 0xd5010039, 0x0051033a    ; 07028: v_cndmask_b32_e64 v57, v58, 1, s20
    dd 0xbf870091    ; 07030: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010039, 0x00550139    ; 07034: v_cndmask_b32_e64 v57, v57, 0, s21
    dd 0xcf452085, 0x00390083, 0x3b40393a    ; 0703c: v_dual_lshlrev_b32 v58, 5, v57 :: v_dual_bitop2_b32 v59, 3, v57 bitop3:0x40
    dd 0xbf870091    ; 07048: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x367474ff, 0x7fffff80    ; 0704c: v_and_b32_e32 v58, 0x7fffff80, v58
    dd 0xd658003a, 0x04d6753b    ; 07054: v_or3_b32 v58, v59, v58, v53
    dd 0xbfa2165a    ; 0705c: s_cbranch_scc1 5722
    dd 0xd501003b, 0x005a1b02    ; 07060: v_cndmask_b32_e64 v59, v2, v13, s22
    dd 0xbf870112    ; 07068: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd760002b, 0x0200133a    ; 0706c: v_readlane_b32 s43, v58, s9
    dd 0xd501003a, 0x002e193b    ; 07074: v_cndmask_b32_e64 v58, v59, v12, s11
    dd 0xbf870091    ; 0707c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003a, 0x0032173a    ; 07080: v_cndmask_b32_e64 v58, v58, v11, s12
    dd 0xd501003a, 0x0036153a    ; 07088: v_cndmask_b32_e64 v58, v58, v10, s13
    dd 0xbf870091    ; 07090: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003a, 0x003a133a    ; 07094: v_cndmask_b32_e64 v58, v58, v9, s14
    dd 0xd501003a, 0x003e113a    ; 0709c: v_cndmask_b32_e64 v58, v58, v8, s15
    dd 0xbf870091    ; 070a4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003a, 0x00420f3a    ; 070a8: v_cndmask_b32_e64 v58, v58, v7, s16
    dd 0xd501003a, 0x00460d3a    ; 070b0: v_cndmask_b32_e64 v58, v58, v6, s17
    dd 0xbf870091    ; 070b8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003a, 0x004a0b3a    ; 070bc: v_cndmask_b32_e64 v58, v58, v5, s18
    dd 0xd501003a, 0x004e093a    ; 070c4: v_cndmask_b32_e64 v58, v58, v4, s19
    dd 0xbf870091    ; 070cc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003a, 0x0052073a    ; 070d0: v_cndmask_b32_e64 v58, v58, v3, s20
    dd 0xd501003a, 0x0056053a    ; 070d8: v_cndmask_b32_e64 v58, v58, v2, s21
    dd 0xbf870001    ; 070e0: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd7600028, 0x0200133a    ; 070e4: v_readlane_b32 s40, v58, s9
    dd 0xbe8d007e    ; 070ec: s_mov_b32 s13, exec_lo
    dd 0x7d940209    ; 070f0: v_cmpx_eq_u32_e32 s9, v1
    dd 0xbfa50047    ; 070f4: s_cbranch_execz 71
    dd 0x7c9a7287    ; 070f8: v_cmp_ne_u32_e32 vcc_lo, 7, v57
    dd 0xd44d0002, 0x02027286    ; 070fc: v_cmp_ne_u32_e64 s2, 6, v57
    dd 0xd44d0003, 0x02027285    ; 07104: v_cmp_ne_u32_e64 s3, 5, v57
    dd 0xd44d0004, 0x02027284    ; 0710c: v_cmp_ne_u32_e64 s4, 4, v57
    dd 0xd44d0005, 0x02027283    ; 07114: v_cmp_ne_u32_e64 s5, 3, v57
    dd 0xd44d0006, 0x02027282    ; 0711c: v_cmp_ne_u32_e64 s6, 2, v57
    dd 0xd44d0007, 0x02027281    ; 07124: v_cmp_ne_u32_e64 s7, 1, v57
    dd 0xd44d0008, 0x02027280    ; 0712c: v_cmp_ne_u32_e64 s8, 0, v57
    dd 0xd44d0009, 0x0202728b    ; 07134: v_cmp_ne_u32_e64 s9, 11, v57
    dd 0xd44d000a, 0x0202728a    ; 0713c: v_cmp_ne_u32_e64 s10, 10, v57
    dd 0xd44d000b, 0x02027289    ; 07144: v_cmp_ne_u32_e64 s11, 9, v57
    dd 0xd44d000c, 0x02027288    ; 0714c: v_cmp_ne_u32_e64 s12, 8, v57
    dd 0x024242ff, 0xff800000    ; 07154: v_cndmask_b32_e32 v33, 0xff800000, v33, vcc_lo
    dd 0xd5010020, 0x000a40ff, 0xff800000    ; 0715c: v_cndmask_b32_e64 v32, 0xff800000, v32, s2
    dd 0xd501001f, 0x000e3eff, 0xff800000    ; 07168: v_cndmask_b32_e64 v31, 0xff800000, v31, s3
    dd 0xd501001e, 0x00123cff, 0xff800000    ; 07174: v_cndmask_b32_e64 v30, 0xff800000, v30, s4
    dd 0xd501001b, 0x001636ff, 0xff800000    ; 07180: v_cndmask_b32_e64 v27, 0xff800000, v27, s5
    dd 0xd501001a, 0x001a34ff, 0xff800000    ; 0718c: v_cndmask_b32_e64 v26, 0xff800000, v26, s6
    dd 0xd501001d, 0x001e3aff, 0xff800000    ; 07198: v_cndmask_b32_e64 v29, 0xff800000, v29, s7
    dd 0xd501001c, 0x002238ff, 0xff800000    ; 071a4: v_cndmask_b32_e64 v28, 0xff800000, v28, s8
    dd 0xd5010025, 0x00264aff, 0xff800000    ; 071b0: v_cndmask_b32_e64 v37, 0xff800000, v37, s9
    dd 0xd5010024, 0x002a48ff, 0xff800000    ; 071bc: v_cndmask_b32_e64 v36, 0xff800000, v36, s10
    dd 0xd5010023, 0x002e46ff, 0xff800000    ; 071c8: v_cndmask_b32_e64 v35, 0xff800000, v35, s11
    dd 0xd5010022, 0x003244ff, 0xff800000    ; 071d4: v_cndmask_b32_e64 v34, 0xff800000, v34, s12
    dd 0xd62a0037, 0x046a3b1c    ; 071e0: v_max3_num_f32 v55, v28, v29, v26
    dd 0xd62a0039, 0x04823f1e    ; 071e8: v_max3_num_f32 v57, v30, v31, v32
    dd 0xbf870113    ; 071f0: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd62a003a, 0x04924722    ; 071f4: v_max3_num_f32 v58, v34, v35, v36
    dd 0xd62a0037, 0x04e63737    ; 071fc: v_max3_num_f32 v55, v55, v27, v57
    dd 0xbf870091    ; 07204: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd62a0037, 0x04ea4337    ; 07208: v_max3_num_f32 v55, v55, v33, v58
    dd 0x2c6e4b37    ; 07210: v_max_num_f32_e32 v55, v55, v37
    dd 0x8c7e0d7e    ; 07214: s_or_b32 exec_lo, exec_lo, s13
    dd 0xbf870001    ; 07218: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7e7202fa, 0xff016137    ; 0721c: v_mov_b32_dpp v57, v55 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0x7c94022c    ; 07224: v_cmp_eq_u32_e32 vcc_lo, s44, v1
    dd 0xd44d0002, 0x02027080    ; 07228: v_cmp_ne_u32_e64 s2, 0, v56
    dd 0xd44d0003, 0x02027081    ; 07230: v_cmp_ne_u32_e64 s3, 1, v56
    dd 0xd44d0004, 0x02027082    ; 07238: v_cmp_ne_u32_e64 s4, 2, v56
    dd 0xd44d0005, 0x02027083    ; 07240: v_cmp_ne_u32_e64 s5, 3, v56
    dd 0xd44d0006, 0x02027084    ; 07248: v_cmp_ne_u32_e64 s6, 4, v56
    dd 0xd44d0007, 0x02027085    ; 07250: v_cmp_ne_u32_e64 s7, 5, v56
    dd 0xd44d0008, 0x02027086    ; 07258: v_cmp_ne_u32_e64 s8, 6, v56
    dd 0xd44d0009, 0x02027087    ; 07260: v_cmp_ne_u32_e64 s9, 7, v56
    dd 0xd44d000a, 0x02027088    ; 07268: v_cmp_ne_u32_e64 s10, 8, v56
    dd 0xd44d000b, 0x02027089    ; 07270: v_cmp_ne_u32_e64 s11, 9, v56
    dd 0xd44d000c, 0x0202708a    ; 07278: v_cmp_ne_u32_e64 s12, 10, v56
    dd 0xd44d000d, 0x0202708b    ; 07280: v_cmp_ne_u32_e64 s13, 11, v56
    dd 0xd5010038, 0x000a58ff, 0xff800000    ; 07288: v_cndmask_b32_e64 v56, 0xff800000, v44, s2
    dd 0xd501003a, 0x000e5aff, 0xff800000    ; 07294: v_cndmask_b32_e64 v58, 0xff800000, v45, s3
    dd 0xd501003b, 0x001254ff, 0xff800000    ; 072a0: v_cndmask_b32_e64 v59, 0xff800000, v42, s4
    dd 0xd501003c, 0x001656ff, 0xff800000    ; 072ac: v_cndmask_b32_e64 v60, 0xff800000, v43, s5
    dd 0xd501003d, 0x001a60ff, 0xff800000    ; 072b8: v_cndmask_b32_e64 v61, 0xff800000, v48, s6
    dd 0xd501003e, 0x001e62ff, 0xff800000    ; 072c4: v_cndmask_b32_e64 v62, 0xff800000, v49, s7
    dd 0xd501003f, 0x00225cff, 0xff800000    ; 072d0: v_cndmask_b32_e64 v63, 0xff800000, v46, s8
    dd 0xd5010040, 0x00265eff, 0xff800000    ; 072dc: v_cndmask_b32_e64 v64, 0xff800000, v47, s9
    dd 0xd5010041, 0x002a50ff, 0xff800000    ; 072e8: v_cndmask_b32_e64 v65, 0xff800000, v40, s10
    dd 0xd5010042, 0x002e52ff, 0xff800000    ; 072f4: v_cndmask_b32_e64 v66, 0xff800000, v41, s11
    dd 0xd5010043, 0x00324cff, 0xff800000    ; 07300: v_cndmask_b32_e64 v67, 0xff800000, v38, s12
    dd 0xbe8200ff, 0xff800000    ; 0730c: s_mov_b32 s2, 0xff800000
    dd 0xbf8701b9    ; 07314: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(VALU_DEP_3)
    dd 0xcf24a002, 0x0d270137, 0x45003944    ; 07318: v_dual_cndmask_b32 v68, s2, v39, s13 :: v_dual_max_num_f32 v69, v55, v57
    dd 0xca52812f, 0x2f2e7f2e    ; 07324: v_dual_cndmask_b32 v47, v47, v64 :: v_dual_cndmask_b32 v46, v46, v63
    dd 0xca527d31, 0x31307b30    ; 0732c: v_dual_cndmask_b32 v49, v49, v62 :: v_dual_cndmask_b32 v48, v48, v61
    dd 0x7e7a02fa, 0xff016245    ; 07334: v_mov_b32_dpp v61, v69 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xca52792b, 0x2b2a772a    ; 0733c: v_dual_cndmask_b32 v43, v43, v60 :: v_dual_cndmask_b32 v42, v42, v59
    dd 0xca52752d, 0x2d2c712c    ; 07344: v_dual_cndmask_b32 v45, v45, v58 :: v_dual_cndmask_b32 v44, v44, v56
    dd 0xca528927, 0x38388726    ; 0734c: v_dual_cndmask_b32 v56, v39, v68 :: v_dual_cndmask_b32 v57, v38, v67
    dd 0xca528529, 0x293a8328    ; 07354: v_dual_cndmask_b32 v41, v41, v66 :: v_dual_cndmask_b32 v58, v40, v65
    dd 0xbf870233    ; 0735c: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(VALU_DEP_4)
    dd 0xd62a0026, 0x04aa5b2c    ; 07360: v_max3_num_f32 v38, v44, v45, v42
    dd 0xd62a0027, 0x04ba6330    ; 07368: v_max3_num_f32 v39, v48, v49, v46
    dd 0x2c507b45    ; 07370: v_max_num_f32_e32 v40, v69, v61
    dd 0xd62a003b, 0x04e6533a    ; 07374: v_max3_num_f32 v59, v58, v41, v57
    dd 0xbf870193    ; 0737c: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd62a0026, 0x049e5726    ; 07380: v_max3_num_f32 v38, v38, v43, v39
    dd 0x7e4e02fa, 0xff016428    ; 07388: v_mov_b32_dpp v39, v40 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870092    ; 07390: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd62a0026, 0x04ee5f26    ; 07394: v_max3_num_f32 v38, v38, v47, v59
    dd 0xca944f28, 0x27267126    ; 0739c: v_dual_max_num_f32 v39, v40, v39 :: v_dual_max_num_f32 v38, v38, v56
    dd 0xbf870111    ; 073a4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x7e5002fa, 0xff016827    ; 073a8: v_mov_b32_dpp v40, v39 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0x7e7602fa, 0xff016126    ; 073b0: v_mov_b32_dpp v59, v38 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf8700c1    ; 073b8: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_1)
    dd 0xcf28a127, 0x00280126, 0x3b003b27    ; 073bc: v_dual_max_num_f32 v39, v39, v40 :: v_dual_max_num_f32 v59, v38, v59
    dd 0xbf880f9f    ; 073c8: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x28002736    ; 073cc: ds_bpermute_b32 v40, v54, v39
    dd 0x7e7802fa, 0xff01623b    ; 073d4: v_mov_b32_dpp v60, v59 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0x2c76793b    ; 073dc: v_max_num_f32_e32 v59, v59, v60
    dd 0xbf870091    ; 073e0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x7e7802fa, 0xff01643b    ; 073e4: v_mov_b32_dpp v60, v59 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0x2c76793b    ; 073ec: v_max_num_f32_e32 v59, v59, v60
    dd 0xbf870091    ; 073f0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x7e7802fa, 0xff01683b    ; 073f4: v_mov_b32_dpp v60, v59 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0x2c76793b    ; 073fc: v_max_num_f32_e32 v59, v59, v60
    dd 0xbf880f9f    ; 07400: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x3c003b36    ; 07404: ds_bpermute_b32 v60, v54, v59
    dd 0xbfc60000    ; 0740c: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 07410: s_wait_alu depctr_vm_vsrc(0)
    dd 0x2c76793b    ; 07414: v_max_num_f32_e32 v59, v59, v60
    dd 0xbf870001    ; 07418: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd412000d, 0x02027726    ; 0741c: v_cmp_eq_f32_e64 s13, v38, v59
    dd 0xd412000c, 0x02027738    ; 07424: v_cmp_eq_f32_e64 s12, v56, v59
    dd 0xd412000b, 0x02027739    ; 0742c: v_cmp_eq_f32_e64 s11, v57, v59
    dd 0xd412000a, 0x02027729    ; 07434: v_cmp_eq_f32_e64 s10, v41, v59
    dd 0xd4120009, 0x0202773a    ; 0743c: v_cmp_eq_f32_e64 s9, v58, v59
    dd 0xd4120008, 0x0202772f    ; 07444: v_cmp_eq_f32_e64 s8, v47, v59
    dd 0xd4120007, 0x0202772e    ; 0744c: v_cmp_eq_f32_e64 s7, v46, v59
    dd 0xd4120006, 0x02027731    ; 07454: v_cmp_eq_f32_e64 s6, v49, v59
    dd 0xd4120005, 0x02027730    ; 0745c: v_cmp_eq_f32_e64 s5, v48, v59
    dd 0xd4120004, 0x0202772b    ; 07464: v_cmp_eq_f32_e64 s4, v43, v59
    dd 0xd4120003, 0x0202772a    ; 0746c: v_cmp_eq_f32_e64 s3, v42, v59
    dd 0xd4120002, 0x0202772d    ; 07474: v_cmp_eq_f32_e64 s2, v45, v59
    dd 0x7c24772c    ; 0747c: v_cmp_eq_f32_e32 vcc_lo, v44, v59
    dd 0xd5010026, 0x00311680    ; 07480: v_cndmask_b32_e64 v38, 0, 11, s12
    dd 0xbe8f080d    ; 07488: s_ctz_i32_b32 s15, s13
    dd 0xbf07800d    ; 0748c: s_cmp_lg_u32 s13, 0
    dd 0x9830800f    ; 07490: s_cselect_b32 s48, s15, 0
    dd 0xbf8704a1    ; 07494: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xd5010026, 0x002d1526    ; 07498: v_cndmask_b32_e64 v38, v38, 10, s11
    dd 0x810ec10d    ; 074a0: s_add_co_i32 s14, s13, -1
    dd 0x8b0e0e0d    ; 074a4: s_and_b32 s14, s13, s14
    dd 0xbf870091    ; 074a8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010026, 0x00291326    ; 074ac: v_cndmask_b32_e64 v38, v38, 9, s10
    dd 0xd5010026, 0x00251126    ; 074b4: v_cndmask_b32_e64 v38, v38, 8, s9
    dd 0xbf870091    ; 074bc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010026, 0x00210f26    ; 074c0: v_cndmask_b32_e64 v38, v38, 7, s8
    dd 0xd5010026, 0x001d0d26    ; 074c8: v_cndmask_b32_e64 v38, v38, 6, s7
    dd 0xbf870091    ; 074d0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010026, 0x00190b26    ; 074d4: v_cndmask_b32_e64 v38, v38, 5, s6
    dd 0xd5010026, 0x00150926    ; 074dc: v_cndmask_b32_e64 v38, v38, 4, s5
    dd 0xbf870091    ; 074e4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010026, 0x00110726    ; 074e8: v_cndmask_b32_e64 v38, v38, 3, s4
    dd 0xd5010026, 0x000d0526    ; 074f0: v_cndmask_b32_e64 v38, v38, 2, s3
    dd 0xbf870091    ; 074f8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010026, 0x00090326    ; 074fc: v_cndmask_b32_e64 v38, v38, 1, s2
    dd 0xd5010026, 0x01a90126    ; 07504: v_cndmask_b32_e64 v38, v38, 0, vcc_lo
    dd 0xbf870091    ; 0750c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf452085, 0x00260083, 0x3c40263b    ; 07510: v_dual_lshlrev_b32 v59, 5, v38 :: v_dual_bitop2_b32 v60, 3, v38 bitop3:0x40
    dd 0x367676ff, 0x7fffff80    ; 0751c: v_and_b32_e32 v59, 0x7fffff80, v59
    dd 0xbf870001    ; 07524: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd658003b, 0x04d6773c    ; 07528: v_or3_b32 v59, v60, v59, v53
    dd 0xbfa2154a    ; 07530: s_cbranch_scc1 5450
    dd 0xcf289127, 0x0028010e, 0x280c1927    ; 07534: v_dual_max_num_f32 v39, v39, v40 :: v_dual_cndmask_b32 v40, v14, v25, s12
    dd 0xbf870112    ; 07540: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd760002d, 0x0200613b    ; 07544: v_readlane_b32 s45, v59, s48
    dd 0xd4120017, 0x02024f37    ; 0754c: v_cmp_eq_f32_e64 s23, v55, v39
    dd 0xbf870003    ; 07554: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd5010028, 0x002e3128    ; 07558: v_cndmask_b32_e64 v40, v40, v24, s11
    dd 0xd4120016, 0x02024f25    ; 07560: v_cmp_eq_f32_e64 s22, v37, v39
    dd 0xd412000b, 0x02024f24    ; 07568: v_cmp_eq_f32_e64 s11, v36, v39
    dd 0xd412000c, 0x02024f23    ; 07570: v_cmp_eq_f32_e64 s12, v35, v39
    dd 0xd412000d, 0x02024f22    ; 07578: v_cmp_eq_f32_e64 s13, v34, v39
    dd 0xd412000e, 0x02024f21    ; 07580: v_cmp_eq_f32_e64 s14, v33, v39
    dd 0xd412000f, 0x02024f20    ; 07588: v_cmp_eq_f32_e64 s15, v32, v39
    dd 0xd4120010, 0x02024f1f    ; 07590: v_cmp_eq_f32_e64 s16, v31, v39
    dd 0xd4120011, 0x02024f1e    ; 07598: v_cmp_eq_f32_e64 s17, v30, v39
    dd 0xd4120012, 0x02024f1b    ; 075a0: v_cmp_eq_f32_e64 s18, v27, v39
    dd 0xd4120013, 0x02024f1a    ; 075a8: v_cmp_eq_f32_e64 s19, v26, v39
    dd 0xd4120014, 0x02024f1d    ; 075b0: v_cmp_eq_f32_e64 s20, v29, v39
    dd 0xd4120015, 0x02024f1c    ; 075b8: v_cmp_eq_f32_e64 s21, v28, v39
    dd 0xd5010027, 0x002a2f28    ; 075c0: v_cndmask_b32_e64 v39, v40, v23, s10
    dd 0xd5010028, 0x00591680    ; 075c8: v_cndmask_b32_e64 v40, 0, 11, s22
    dd 0xbe8a0817    ; 075d0: s_ctz_i32_b32 s10, s23
    dd 0xbf078017    ; 075d4: s_cmp_lg_u32 s23, 0
    dd 0xbf870112    ; 075d8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010027, 0x00262d27    ; 075dc: v_cndmask_b32_e64 v39, v39, v22, s9
    dd 0xd5010028, 0x002d1528    ; 075e4: v_cndmask_b32_e64 v40, v40, 10, s11
    dd 0x9809800a    ; 075ec: s_cselect_b32 s9, s10, 0
    dd 0x812cc117    ; 075f0: s_add_co_i32 s44, s23, -1
    dd 0xbf870112    ; 075f4: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010027, 0x00222b27    ; 075f8: v_cndmask_b32_e64 v39, v39, v21, s8
    dd 0xd5010028, 0x00311328    ; 07600: v_cndmask_b32_e64 v40, v40, 9, s12
    dd 0x8b082c17    ; 07608: s_and_b32 s8, s23, s44
    dd 0xbf870112    ; 0760c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010027, 0x001e2927    ; 07610: v_cndmask_b32_e64 v39, v39, v20, s7
    dd 0xd5010028, 0x00351128    ; 07618: v_cndmask_b32_e64 v40, v40, 8, s13
    dd 0xbf870112    ; 07620: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010027, 0x001a2727    ; 07624: v_cndmask_b32_e64 v39, v39, v19, s6
    dd 0xd5010028, 0x00390f28    ; 0762c: v_cndmask_b32_e64 v40, v40, 7, s14
    dd 0xbf870112    ; 07634: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010027, 0x00162527    ; 07638: v_cndmask_b32_e64 v39, v39, v18, s5
    dd 0xd5010028, 0x003d0d28    ; 07640: v_cndmask_b32_e64 v40, v40, 6, s15
    dd 0xbf870112    ; 07648: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010027, 0x00122327    ; 0764c: v_cndmask_b32_e64 v39, v39, v17, s4
    dd 0xd5010028, 0x00410b28    ; 07654: v_cndmask_b32_e64 v40, v40, 5, s16
    dd 0xbf870112    ; 0765c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010027, 0x000e2127    ; 07660: v_cndmask_b32_e64 v39, v39, v16, s3
    dd 0xd5010028, 0x00450928    ; 07668: v_cndmask_b32_e64 v40, v40, 4, s17
    dd 0xbf870112    ; 07670: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010027, 0x000a1f27    ; 07674: v_cndmask_b32_e64 v39, v39, v15, s2
    dd 0xd5010028, 0x00490728    ; 0767c: v_cndmask_b32_e64 v40, v40, 3, s18
    dd 0xbf870112    ; 07684: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x024e1d27    ; 07688: v_cndmask_b32_e32 v39, v39, v14, vcc_lo
    dd 0xd5010028, 0x004d0528    ; 0768c: v_cndmask_b32_e64 v40, v40, 2, s19
    dd 0xbf870112    ; 07694: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd760002e, 0x02006127    ; 07698: v_readlane_b32 s46, v39, s48
    dd 0xd5010027, 0x00510328    ; 076a0: v_cndmask_b32_e64 v39, v40, 1, s20
    dd 0xbf870091    ; 076a8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010027, 0x00550127    ; 076ac: v_cndmask_b32_e64 v39, v39, 0, s21
    dd 0xcf452085, 0x00270083, 0x3b402728    ; 076b4: v_dual_lshlrev_b32 v40, 5, v39 :: v_dual_bitop2_b32 v59, 3, v39 bitop3:0x40
    dd 0xbf870091    ; 076c0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x365050ff, 0x7fffff80    ; 076c4: v_and_b32_e32 v40, 0x7fffff80, v40
    dd 0xd6580028, 0x04d6513b    ; 076cc: v_or3_b32 v40, v59, v40, v53
    dd 0xbfa21508    ; 076d4: s_cbranch_scc1 5384
    dd 0xd501003b, 0x005a1b02    ; 076d8: v_cndmask_b32_e64 v59, v2, v13, s22
    dd 0xbf870112    ; 076e0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd760002f, 0x02001328    ; 076e4: v_readlane_b32 s47, v40, s9
    dd 0xd5010028, 0x002e193b    ; 076ec: v_cndmask_b32_e64 v40, v59, v12, s11
    dd 0xbf870091    ; 076f4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010028, 0x00321728    ; 076f8: v_cndmask_b32_e64 v40, v40, v11, s12
    dd 0xd5010028, 0x00361528    ; 07700: v_cndmask_b32_e64 v40, v40, v10, s13
    dd 0xbf870091    ; 07708: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010028, 0x003a1328    ; 0770c: v_cndmask_b32_e64 v40, v40, v9, s14
    dd 0xd5010028, 0x003e1128    ; 07714: v_cndmask_b32_e64 v40, v40, v8, s15
    dd 0xbf870091    ; 0771c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010028, 0x00420f28    ; 07720: v_cndmask_b32_e64 v40, v40, v7, s16
    dd 0xd5010028, 0x00460d28    ; 07728: v_cndmask_b32_e64 v40, v40, v6, s17
    dd 0xbf870091    ; 07730: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010028, 0x004a0b28    ; 07734: v_cndmask_b32_e64 v40, v40, v5, s18
    dd 0xd5010028, 0x004e0928    ; 0773c: v_cndmask_b32_e64 v40, v40, v4, s19
    dd 0xbf870091    ; 07744: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010028, 0x00520728    ; 07748: v_cndmask_b32_e64 v40, v40, v3, s20
    dd 0xd5010028, 0x00560528    ; 07750: v_cndmask_b32_e64 v40, v40, v2, s21
    dd 0xbf870001    ; 07758: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd760002c, 0x02001328    ; 0775c: v_readlane_b32 s44, v40, s9
    dd 0xbe8d007e    ; 07764: s_mov_b32 s13, exec_lo
    dd 0x7d940209    ; 07768: v_cmpx_eq_u32_e32 s9, v1
    dd 0xbfa50047    ; 0776c: s_cbranch_execz 71
    dd 0x7c9a4e87    ; 07770: v_cmp_ne_u32_e32 vcc_lo, 7, v39
    dd 0xd44d0002, 0x02024e86    ; 07774: v_cmp_ne_u32_e64 s2, 6, v39
    dd 0xd44d0003, 0x02024e85    ; 0777c: v_cmp_ne_u32_e64 s3, 5, v39
    dd 0xd44d0004, 0x02024e84    ; 07784: v_cmp_ne_u32_e64 s4, 4, v39
    dd 0xd44d0005, 0x02024e83    ; 0778c: v_cmp_ne_u32_e64 s5, 3, v39
    dd 0xd44d0006, 0x02024e82    ; 07794: v_cmp_ne_u32_e64 s6, 2, v39
    dd 0xd44d0007, 0x02024e81    ; 0779c: v_cmp_ne_u32_e64 s7, 1, v39
    dd 0xd44d0008, 0x02024e80    ; 077a4: v_cmp_ne_u32_e64 s8, 0, v39
    dd 0xd44d0009, 0x02024e8b    ; 077ac: v_cmp_ne_u32_e64 s9, 11, v39
    dd 0xd44d000a, 0x02024e8a    ; 077b4: v_cmp_ne_u32_e64 s10, 10, v39
    dd 0xd44d000b, 0x02024e89    ; 077bc: v_cmp_ne_u32_e64 s11, 9, v39
    dd 0xd44d000c, 0x02024e88    ; 077c4: v_cmp_ne_u32_e64 s12, 8, v39
    dd 0x024242ff, 0xff800000    ; 077cc: v_cndmask_b32_e32 v33, 0xff800000, v33, vcc_lo
    dd 0xd5010020, 0x000a40ff, 0xff800000    ; 077d4: v_cndmask_b32_e64 v32, 0xff800000, v32, s2
    dd 0xd501001f, 0x000e3eff, 0xff800000    ; 077e0: v_cndmask_b32_e64 v31, 0xff800000, v31, s3
    dd 0xd501001e, 0x00123cff, 0xff800000    ; 077ec: v_cndmask_b32_e64 v30, 0xff800000, v30, s4
    dd 0xd501001b, 0x001636ff, 0xff800000    ; 077f8: v_cndmask_b32_e64 v27, 0xff800000, v27, s5
    dd 0xd501001a, 0x001a34ff, 0xff800000    ; 07804: v_cndmask_b32_e64 v26, 0xff800000, v26, s6
    dd 0xd501001d, 0x001e3aff, 0xff800000    ; 07810: v_cndmask_b32_e64 v29, 0xff800000, v29, s7
    dd 0xd501001c, 0x002238ff, 0xff800000    ; 0781c: v_cndmask_b32_e64 v28, 0xff800000, v28, s8
    dd 0xd5010025, 0x00264aff, 0xff800000    ; 07828: v_cndmask_b32_e64 v37, 0xff800000, v37, s9
    dd 0xd5010024, 0x002a48ff, 0xff800000    ; 07834: v_cndmask_b32_e64 v36, 0xff800000, v36, s10
    dd 0xd5010023, 0x002e46ff, 0xff800000    ; 07840: v_cndmask_b32_e64 v35, 0xff800000, v35, s11
    dd 0xd5010022, 0x003244ff, 0xff800000    ; 0784c: v_cndmask_b32_e64 v34, 0xff800000, v34, s12
    dd 0xd62a0027, 0x046a3b1c    ; 07858: v_max3_num_f32 v39, v28, v29, v26
    dd 0xd62a0028, 0x04823f1e    ; 07860: v_max3_num_f32 v40, v30, v31, v32
    dd 0xbf870113    ; 07868: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd62a0037, 0x04924722    ; 0786c: v_max3_num_f32 v55, v34, v35, v36
    dd 0xd62a0027, 0x04a23727    ; 07874: v_max3_num_f32 v39, v39, v27, v40
    dd 0xbf870091    ; 0787c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd62a0027, 0x04de4327    ; 07880: v_max3_num_f32 v39, v39, v33, v55
    dd 0x2c6e4b27    ; 07888: v_max_num_f32_e32 v55, v39, v37
    dd 0x8c7e0d7e    ; 0788c: s_or_b32 exec_lo, exec_lo, s13
    dd 0xbf870001    ; 07890: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7e4e02fa, 0xff016137    ; 07894: v_mov_b32_dpp v39, v55 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0x7c940230    ; 0789c: v_cmp_eq_u32_e32 vcc_lo, s48, v1
    dd 0xd44d0002, 0x02024c80    ; 078a0: v_cmp_ne_u32_e64 s2, 0, v38
    dd 0xd44d0003, 0x02024c81    ; 078a8: v_cmp_ne_u32_e64 s3, 1, v38
    dd 0xd44d0004, 0x02024c82    ; 078b0: v_cmp_ne_u32_e64 s4, 2, v38
    dd 0xd44d0005, 0x02024c83    ; 078b8: v_cmp_ne_u32_e64 s5, 3, v38
    dd 0xd44d0006, 0x02024c84    ; 078c0: v_cmp_ne_u32_e64 s6, 4, v38
    dd 0xd44d0007, 0x02024c85    ; 078c8: v_cmp_ne_u32_e64 s7, 5, v38
    dd 0xd44d0008, 0x02024c86    ; 078d0: v_cmp_ne_u32_e64 s8, 6, v38
    dd 0xd44d0009, 0x02024c87    ; 078d8: v_cmp_ne_u32_e64 s9, 7, v38
    dd 0xd44d000a, 0x02024c88    ; 078e0: v_cmp_ne_u32_e64 s10, 8, v38
    dd 0xd44d000b, 0x02024c89    ; 078e8: v_cmp_ne_u32_e64 s11, 9, v38
    dd 0xd44d000c, 0x02024c8a    ; 078f0: v_cmp_ne_u32_e64 s12, 10, v38
    dd 0xd44d000d, 0x02024c8b    ; 078f8: v_cmp_ne_u32_e64 s13, 11, v38
    dd 0xd501003b, 0x000a58ff, 0xff800000    ; 07900: v_cndmask_b32_e64 v59, 0xff800000, v44, s2
    dd 0xd501003c, 0x000e5aff, 0xff800000    ; 0790c: v_cndmask_b32_e64 v60, 0xff800000, v45, s3
    dd 0xd501003d, 0x001254ff, 0xff800000    ; 07918: v_cndmask_b32_e64 v61, 0xff800000, v42, s4
    dd 0xd501003e, 0x001656ff, 0xff800000    ; 07924: v_cndmask_b32_e64 v62, 0xff800000, v43, s5
    dd 0xd5010026, 0x001a60ff, 0xff800000    ; 07930: v_cndmask_b32_e64 v38, 0xff800000, v48, s6
    dd 0xd5010028, 0x001e62ff, 0xff800000    ; 0793c: v_cndmask_b32_e64 v40, 0xff800000, v49, s7
    dd 0xd501003f, 0x00225cff, 0xff800000    ; 07948: v_cndmask_b32_e64 v63, 0xff800000, v46, s8
    dd 0xd5010040, 0x00265eff, 0xff800000    ; 07954: v_cndmask_b32_e64 v64, 0xff800000, v47, s9
    dd 0xd5010041, 0x002a74ff, 0xff800000    ; 07960: v_cndmask_b32_e64 v65, 0xff800000, v58, s10
    dd 0xd5010042, 0x002e52ff, 0xff800000    ; 0796c: v_cndmask_b32_e64 v66, 0xff800000, v41, s11
    dd 0xd5010043, 0x003272ff, 0xff800000    ; 07978: v_cndmask_b32_e64 v67, 0xff800000, v57, s12
    dd 0xbe8200ff, 0xff800000    ; 07984: s_mov_b32 s2, 0xff800000
    dd 0xbf8701b9    ; 0798c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(VALU_DEP_3)
    dd 0xcf24a002, 0x0d380137, 0x45002744    ; 07990: v_dual_cndmask_b32 v68, s2, v56, s13 :: v_dual_max_num_f32 v69, v55, v39
    dd 0xcf24912f, 0x6a40012e, 0x276a3f2f    ; 0799c: v_dual_cndmask_b32 v47, v47, v64, vcc_lo :: v_dual_cndmask_b32 v39, v46, v63, vcc_lo
    dd 0xcf249131, 0x6a280130, 0x266a2628    ; 079a8: v_dual_cndmask_b32 v40, v49, v40, vcc_lo :: v_dual_cndmask_b32 v38, v48, v38, vcc_lo
    dd 0x7e7e02fa, 0xff016245    ; 079b4: v_mov_b32_dpp v63, v69 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xca527d2b, 0x312a7b2a    ; 079bc: v_dual_cndmask_b32 v49, v43, v62 :: v_dual_cndmask_b32 v42, v42, v61
    dd 0xca52792d, 0x2b2c772c    ; 079c4: v_dual_cndmask_b32 v43, v45, v60 :: v_dual_cndmask_b32 v44, v44, v59
    dd 0xca528938, 0x2d2e8739    ; 079cc: v_dual_cndmask_b32 v45, v56, v68 :: v_dual_cndmask_b32 v46, v57, v67
    dd 0xca528529, 0x2930833a    ; 079d4: v_dual_cndmask_b32 v41, v41, v66 :: v_dual_cndmask_b32 v48, v58, v65
    dd 0xbf870233    ; 079dc: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(VALU_DEP_4)
    dd 0xd62a0038, 0x04aa572c    ; 079e0: v_max3_num_f32 v56, v44, v43, v42
    dd 0xd62a0039, 0x049e5126    ; 079e8: v_max3_num_f32 v57, v38, v40, v39
    dd 0x2c747f45    ; 079f0: v_max_num_f32_e32 v58, v69, v63
    dd 0xd62a003b, 0x04ba5330    ; 079f4: v_max3_num_f32 v59, v48, v41, v46
    dd 0xbf870193    ; 079fc: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd62a0038, 0x04e66338    ; 07a00: v_max3_num_f32 v56, v56, v49, v57
    dd 0x7e7202fa, 0xff01643a    ; 07a08: v_mov_b32_dpp v57, v58 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870112    ; 07a10: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd62a0038, 0x04ee5f38    ; 07a14: v_max3_num_f32 v56, v56, v47, v59
    dd 0x2c72733a    ; 07a1c: v_max_num_f32_e32 v57, v58, v57
    dd 0xbf870112    ; 07a20: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x2c705b38    ; 07a24: v_max_num_f32_e32 v56, v56, v45
    dd 0x7e7402fa, 0xff016839    ; 07a28: v_mov_b32_dpp v58, v57 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf870092    ; 07a30: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x7e7602fa, 0xff016138    ; 07a34: v_mov_b32_dpp v59, v56 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xcf28a139, 0x003a0138, 0x3b003b39    ; 07a3c: v_dual_max_num_f32 v57, v57, v58 :: v_dual_max_num_f32 v59, v56, v59
    dd 0xbf880f9f    ; 07a48: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x3a003936    ; 07a4c: ds_bpermute_b32 v58, v54, v57
    dd 0x7e7802fa, 0xff01623b    ; 07a54: v_mov_b32_dpp v60, v59 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 07a5c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2c76793b    ; 07a60: v_max_num_f32_e32 v59, v59, v60
    dd 0x7e7802fa, 0xff01643b    ; 07a64: v_mov_b32_dpp v60, v59 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 07a6c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2c76793b    ; 07a70: v_max_num_f32_e32 v59, v59, v60
    dd 0x7e7802fa, 0xff01683b    ; 07a74: v_mov_b32_dpp v60, v59 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf870001    ; 07a7c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x2c76793b    ; 07a80: v_max_num_f32_e32 v59, v59, v60
    dd 0xbf880f9f    ; 07a84: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x3c003b36    ; 07a88: ds_bpermute_b32 v60, v54, v59
    dd 0xbfc60000    ; 07a90: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 07a94: s_wait_alu depctr_vm_vsrc(0)
    dd 0x2c76793b    ; 07a98: v_max_num_f32_e32 v59, v59, v60
    dd 0xbf870001    ; 07a9c: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd412000d, 0x02027738    ; 07aa0: v_cmp_eq_f32_e64 s13, v56, v59
    dd 0xd412000c, 0x0202772d    ; 07aa8: v_cmp_eq_f32_e64 s12, v45, v59
    dd 0xd412000b, 0x0202772e    ; 07ab0: v_cmp_eq_f32_e64 s11, v46, v59
    dd 0xd412000a, 0x02027729    ; 07ab8: v_cmp_eq_f32_e64 s10, v41, v59
    dd 0xd4120009, 0x02027730    ; 07ac0: v_cmp_eq_f32_e64 s9, v48, v59
    dd 0xd4120008, 0x0202772f    ; 07ac8: v_cmp_eq_f32_e64 s8, v47, v59
    dd 0xd4120007, 0x02027727    ; 07ad0: v_cmp_eq_f32_e64 s7, v39, v59
    dd 0xd4120006, 0x02027728    ; 07ad8: v_cmp_eq_f32_e64 s6, v40, v59
    dd 0xd4120005, 0x02027726    ; 07ae0: v_cmp_eq_f32_e64 s5, v38, v59
    dd 0xd4120004, 0x02027731    ; 07ae8: v_cmp_eq_f32_e64 s4, v49, v59
    dd 0xd4120003, 0x0202772a    ; 07af0: v_cmp_eq_f32_e64 s3, v42, v59
    dd 0xd4120002, 0x0202772b    ; 07af8: v_cmp_eq_f32_e64 s2, v43, v59
    dd 0x7c24772c    ; 07b00: v_cmp_eq_f32_e32 vcc_lo, v44, v59
    dd 0xd5010038, 0x00311680    ; 07b04: v_cndmask_b32_e64 v56, 0, 11, s12
    dd 0xbe8f080d    ; 07b0c: s_ctz_i32_b32 s15, s13
    dd 0xbf07800d    ; 07b10: s_cmp_lg_u32 s13, 0
    dd 0x9849800f    ; 07b14: s_cselect_b32 s73, s15, 0
    dd 0xbf8704a1    ; 07b18: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xd5010038, 0x002d1538    ; 07b1c: v_cndmask_b32_e64 v56, v56, 10, s11
    dd 0x810ec10d    ; 07b24: s_add_co_i32 s14, s13, -1
    dd 0x8b0e0e0d    ; 07b28: s_and_b32 s14, s13, s14
    dd 0xbf870091    ; 07b2c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010038, 0x00291338    ; 07b30: v_cndmask_b32_e64 v56, v56, 9, s10
    dd 0xd5010038, 0x00251138    ; 07b38: v_cndmask_b32_e64 v56, v56, 8, s9
    dd 0xbf870091    ; 07b40: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010038, 0x00210f38    ; 07b44: v_cndmask_b32_e64 v56, v56, 7, s8
    dd 0xd5010038, 0x001d0d38    ; 07b4c: v_cndmask_b32_e64 v56, v56, 6, s7
    dd 0xbf870091    ; 07b54: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010038, 0x00190b38    ; 07b58: v_cndmask_b32_e64 v56, v56, 5, s6
    dd 0xd5010038, 0x00150938    ; 07b60: v_cndmask_b32_e64 v56, v56, 4, s5
    dd 0xbf870091    ; 07b68: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010038, 0x00110738    ; 07b6c: v_cndmask_b32_e64 v56, v56, 3, s4
    dd 0xd5010038, 0x000d0538    ; 07b74: v_cndmask_b32_e64 v56, v56, 2, s3
    dd 0xbf870091    ; 07b7c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010038, 0x00090338    ; 07b80: v_cndmask_b32_e64 v56, v56, 1, s2
    dd 0xd5010038, 0x01a90138    ; 07b88: v_cndmask_b32_e64 v56, v56, 0, vcc_lo
    dd 0xbf870091    ; 07b90: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf452085, 0x00380083, 0x3c40383b    ; 07b94: v_dual_lshlrev_b32 v59, 5, v56 :: v_dual_bitop2_b32 v60, 3, v56 bitop3:0x40
    dd 0x367676ff, 0x7fffff80    ; 07ba0: v_and_b32_e32 v59, 0x7fffff80, v59
    dd 0xbf870001    ; 07ba8: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd658003b, 0x04d6773c    ; 07bac: v_or3_b32 v59, v60, v59, v53
    dd 0xbfa213f5    ; 07bb4: s_cbranch_scc1 5109
    dd 0xcf289139, 0x003a010e, 0x3a0c1939    ; 07bb8: v_dual_max_num_f32 v57, v57, v58 :: v_dual_cndmask_b32 v58, v14, v25, s12
    dd 0xbf870112    ; 07bc4: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd7600031, 0x0200933b    ; 07bc8: v_readlane_b32 s49, v59, s73
    dd 0xd4120017, 0x02027337    ; 07bd0: v_cmp_eq_f32_e64 s23, v55, v57
    dd 0xbf870003    ; 07bd8: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd501003a, 0x002e313a    ; 07bdc: v_cndmask_b32_e64 v58, v58, v24, s11
    dd 0xd4120016, 0x02027325    ; 07be4: v_cmp_eq_f32_e64 s22, v37, v57
    dd 0xd412000b, 0x02027324    ; 07bec: v_cmp_eq_f32_e64 s11, v36, v57
    dd 0xd412000c, 0x02027323    ; 07bf4: v_cmp_eq_f32_e64 s12, v35, v57
    dd 0xd412000d, 0x02027322    ; 07bfc: v_cmp_eq_f32_e64 s13, v34, v57
    dd 0xd412000e, 0x02027321    ; 07c04: v_cmp_eq_f32_e64 s14, v33, v57
    dd 0xd412000f, 0x02027320    ; 07c0c: v_cmp_eq_f32_e64 s15, v32, v57
    dd 0xd4120010, 0x0202731f    ; 07c14: v_cmp_eq_f32_e64 s16, v31, v57
    dd 0xd4120011, 0x0202731e    ; 07c1c: v_cmp_eq_f32_e64 s17, v30, v57
    dd 0xd4120012, 0x0202731b    ; 07c24: v_cmp_eq_f32_e64 s18, v27, v57
    dd 0xd4120013, 0x0202731a    ; 07c2c: v_cmp_eq_f32_e64 s19, v26, v57
    dd 0xd4120014, 0x0202731d    ; 07c34: v_cmp_eq_f32_e64 s20, v29, v57
    dd 0xd4120015, 0x0202731c    ; 07c3c: v_cmp_eq_f32_e64 s21, v28, v57
    dd 0xd5010039, 0x002a2f3a    ; 07c44: v_cndmask_b32_e64 v57, v58, v23, s10
    dd 0xd501003a, 0x00591680    ; 07c4c: v_cndmask_b32_e64 v58, 0, 11, s22
    dd 0xbe8a0817    ; 07c54: s_ctz_i32_b32 s10, s23
    dd 0xbf078017    ; 07c58: s_cmp_lg_u32 s23, 0
    dd 0xbf870112    ; 07c5c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x00262d39    ; 07c60: v_cndmask_b32_e64 v57, v57, v22, s9
    dd 0xd501003a, 0x002d153a    ; 07c68: v_cndmask_b32_e64 v58, v58, 10, s11
    dd 0x9809800a    ; 07c70: s_cselect_b32 s9, s10, 0
    dd 0x8130c117    ; 07c74: s_add_co_i32 s48, s23, -1
    dd 0xbf870112    ; 07c78: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x00222b39    ; 07c7c: v_cndmask_b32_e64 v57, v57, v21, s8
    dd 0xd501003a, 0x0031133a    ; 07c84: v_cndmask_b32_e64 v58, v58, 9, s12
    dd 0x8b083017    ; 07c8c: s_and_b32 s8, s23, s48
    dd 0xbf870112    ; 07c90: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x001e2939    ; 07c94: v_cndmask_b32_e64 v57, v57, v20, s7
    dd 0xd501003a, 0x0035113a    ; 07c9c: v_cndmask_b32_e64 v58, v58, 8, s13
    dd 0xbf870112    ; 07ca4: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x001a2739    ; 07ca8: v_cndmask_b32_e64 v57, v57, v19, s6
    dd 0xd501003a, 0x00390f3a    ; 07cb0: v_cndmask_b32_e64 v58, v58, 7, s14
    dd 0xbf870112    ; 07cb8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x00162539    ; 07cbc: v_cndmask_b32_e64 v57, v57, v18, s5
    dd 0xd501003a, 0x003d0d3a    ; 07cc4: v_cndmask_b32_e64 v58, v58, 6, s15
    dd 0xbf870112    ; 07ccc: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x00122339    ; 07cd0: v_cndmask_b32_e64 v57, v57, v17, s4
    dd 0xd501003a, 0x00410b3a    ; 07cd8: v_cndmask_b32_e64 v58, v58, 5, s16
    dd 0xbf870112    ; 07ce0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x000e2139    ; 07ce4: v_cndmask_b32_e64 v57, v57, v16, s3
    dd 0xd501003a, 0x0045093a    ; 07cec: v_cndmask_b32_e64 v58, v58, 4, s17
    dd 0xbf870112    ; 07cf4: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x000a1f39    ; 07cf8: v_cndmask_b32_e64 v57, v57, v15, s2
    dd 0xd501003a, 0x0049073a    ; 07d00: v_cndmask_b32_e64 v58, v58, 3, s18
    dd 0xbf870112    ; 07d08: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x02721d39    ; 07d0c: v_cndmask_b32_e32 v57, v57, v14, vcc_lo
    dd 0xd501003a, 0x004d053a    ; 07d10: v_cndmask_b32_e64 v58, v58, 2, s19
    dd 0xbf870112    ; 07d18: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd7600043, 0x02009339    ; 07d1c: v_readlane_b32 s67, v57, s73
    dd 0xd5010039, 0x0051033a    ; 07d24: v_cndmask_b32_e64 v57, v58, 1, s20
    dd 0xbf870091    ; 07d2c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010039, 0x00550139    ; 07d30: v_cndmask_b32_e64 v57, v57, 0, s21
    dd 0xcf452085, 0x00390083, 0x3b40393a    ; 07d38: v_dual_lshlrev_b32 v58, 5, v57 :: v_dual_bitop2_b32 v59, 3, v57 bitop3:0x40
    dd 0xbf870091    ; 07d44: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x367474ff, 0x7fffff80    ; 07d48: v_and_b32_e32 v58, 0x7fffff80, v58
    dd 0xd658003a, 0x04d6753b    ; 07d50: v_or3_b32 v58, v59, v58, v53
    dd 0xbfa213b3    ; 07d58: s_cbranch_scc1 5043
    dd 0xd501003b, 0x005a1b02    ; 07d5c: v_cndmask_b32_e64 v59, v2, v13, s22
    dd 0xbf870112    ; 07d64: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd7600044, 0x0200133a    ; 07d68: v_readlane_b32 s68, v58, s9
    dd 0xd501003a, 0x002e193b    ; 07d70: v_cndmask_b32_e64 v58, v59, v12, s11
    dd 0xbf870091    ; 07d78: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003a, 0x0032173a    ; 07d7c: v_cndmask_b32_e64 v58, v58, v11, s12
    dd 0xd501003a, 0x0036153a    ; 07d84: v_cndmask_b32_e64 v58, v58, v10, s13
    dd 0xbf870091    ; 07d8c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003a, 0x003a133a    ; 07d90: v_cndmask_b32_e64 v58, v58, v9, s14
    dd 0xd501003a, 0x003e113a    ; 07d98: v_cndmask_b32_e64 v58, v58, v8, s15
    dd 0xbf870091    ; 07da0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003a, 0x00420f3a    ; 07da4: v_cndmask_b32_e64 v58, v58, v7, s16
    dd 0xd501003a, 0x00460d3a    ; 07dac: v_cndmask_b32_e64 v58, v58, v6, s17
    dd 0xbf870091    ; 07db4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003a, 0x004a0b3a    ; 07db8: v_cndmask_b32_e64 v58, v58, v5, s18
    dd 0xd501003a, 0x004e093a    ; 07dc0: v_cndmask_b32_e64 v58, v58, v4, s19
    dd 0xbf870091    ; 07dc8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003a, 0x0052073a    ; 07dcc: v_cndmask_b32_e64 v58, v58, v3, s20
    dd 0xd501003a, 0x0056053a    ; 07dd4: v_cndmask_b32_e64 v58, v58, v2, s21
    dd 0xbf870001    ; 07ddc: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd7600030, 0x0200133a    ; 07de0: v_readlane_b32 s48, v58, s9
    dd 0xbe8d007e    ; 07de8: s_mov_b32 s13, exec_lo
    dd 0x7d940209    ; 07dec: v_cmpx_eq_u32_e32 s9, v1
    dd 0xbfa50047    ; 07df0: s_cbranch_execz 71
    dd 0x7c9a7287    ; 07df4: v_cmp_ne_u32_e32 vcc_lo, 7, v57
    dd 0xd44d0002, 0x02027283    ; 07df8: v_cmp_ne_u32_e64 s2, 3, v57
    dd 0xd44d0003, 0x02027284    ; 07e00: v_cmp_ne_u32_e64 s3, 4, v57
    dd 0xd44d0004, 0x02027285    ; 07e08: v_cmp_ne_u32_e64 s4, 5, v57
    dd 0xd44d0005, 0x02027286    ; 07e10: v_cmp_ne_u32_e64 s5, 6, v57
    dd 0xd44d0006, 0x02027280    ; 07e18: v_cmp_ne_u32_e64 s6, 0, v57
    dd 0xd44d0007, 0x02027281    ; 07e20: v_cmp_ne_u32_e64 s7, 1, v57
    dd 0xd44d0008, 0x02027282    ; 07e28: v_cmp_ne_u32_e64 s8, 2, v57
    dd 0xd44d0009, 0x0202728b    ; 07e30: v_cmp_ne_u32_e64 s9, 11, v57
    dd 0xd44d000a, 0x02027288    ; 07e38: v_cmp_ne_u32_e64 s10, 8, v57
    dd 0xd44d000b, 0x02027289    ; 07e40: v_cmp_ne_u32_e64 s11, 9, v57
    dd 0xd44d000c, 0x0202728a    ; 07e48: v_cmp_ne_u32_e64 s12, 10, v57
    dd 0x024242ff, 0xff800000    ; 07e50: v_cndmask_b32_e32 v33, 0xff800000, v33, vcc_lo
    dd 0xd501001b, 0x000a36ff, 0xff800000    ; 07e58: v_cndmask_b32_e64 v27, 0xff800000, v27, s2
    dd 0xd501001e, 0x000e3cff, 0xff800000    ; 07e64: v_cndmask_b32_e64 v30, 0xff800000, v30, s3
    dd 0xd501001f, 0x00123eff, 0xff800000    ; 07e70: v_cndmask_b32_e64 v31, 0xff800000, v31, s4
    dd 0xd5010020, 0x001640ff, 0xff800000    ; 07e7c: v_cndmask_b32_e64 v32, 0xff800000, v32, s5
    dd 0xd501001c, 0x001a38ff, 0xff800000    ; 07e88: v_cndmask_b32_e64 v28, 0xff800000, v28, s6
    dd 0xd501001d, 0x001e3aff, 0xff800000    ; 07e94: v_cndmask_b32_e64 v29, 0xff800000, v29, s7
    dd 0xd501001a, 0x002234ff, 0xff800000    ; 07ea0: v_cndmask_b32_e64 v26, 0xff800000, v26, s8
    dd 0xd5010025, 0x00264aff, 0xff800000    ; 07eac: v_cndmask_b32_e64 v37, 0xff800000, v37, s9
    dd 0xd5010022, 0x002a44ff, 0xff800000    ; 07eb8: v_cndmask_b32_e64 v34, 0xff800000, v34, s10
    dd 0xd5010023, 0x002e46ff, 0xff800000    ; 07ec4: v_cndmask_b32_e64 v35, 0xff800000, v35, s11
    dd 0xd5010024, 0x003248ff, 0xff800000    ; 07ed0: v_cndmask_b32_e64 v36, 0xff800000, v36, s12
    dd 0xd62a0037, 0x046a3b1c    ; 07edc: v_max3_num_f32 v55, v28, v29, v26
    dd 0xd62a0039, 0x04823f1e    ; 07ee4: v_max3_num_f32 v57, v30, v31, v32
    dd 0xbf870113    ; 07eec: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd62a003a, 0x04924722    ; 07ef0: v_max3_num_f32 v58, v34, v35, v36
    dd 0xd62a0037, 0x04e63737    ; 07ef8: v_max3_num_f32 v55, v55, v27, v57
    dd 0xbf870091    ; 07f00: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd62a0037, 0x04ea4337    ; 07f04: v_max3_num_f32 v55, v55, v33, v58
    dd 0x2c6e4b37    ; 07f0c: v_max_num_f32_e32 v55, v55, v37
    dd 0x8c7e0d7e    ; 07f10: s_or_b32 exec_lo, exec_lo, s13
    dd 0xbf870001    ; 07f14: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7e7202fa, 0xff016137    ; 07f18: v_mov_b32_dpp v57, v55 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0x7c940249    ; 07f20: v_cmp_eq_u32_e32 vcc_lo, s73, v1
    dd 0xd44d0002, 0x02027080    ; 07f24: v_cmp_ne_u32_e64 s2, 0, v56
    dd 0xd44d0003, 0x02027081    ; 07f2c: v_cmp_ne_u32_e64 s3, 1, v56
    dd 0xd44d0004, 0x02027082    ; 07f34: v_cmp_ne_u32_e64 s4, 2, v56
    dd 0xd44d0005, 0x02027084    ; 07f3c: v_cmp_ne_u32_e64 s5, 4, v56
    dd 0xd44d0006, 0x02027085    ; 07f44: v_cmp_ne_u32_e64 s6, 5, v56
    dd 0xd44d0007, 0x02027086    ; 07f4c: v_cmp_ne_u32_e64 s7, 6, v56
    dd 0xd44d0008, 0x02027083    ; 07f54: v_cmp_ne_u32_e64 s8, 3, v56
    dd 0xd44d0009, 0x02027087    ; 07f5c: v_cmp_ne_u32_e64 s9, 7, v56
    dd 0xd44d000a, 0x02027088    ; 07f64: v_cmp_ne_u32_e64 s10, 8, v56
    dd 0xd44d000b, 0x02027089    ; 07f6c: v_cmp_ne_u32_e64 s11, 9, v56
    dd 0xd44d000c, 0x0202708a    ; 07f74: v_cmp_ne_u32_e64 s12, 10, v56
    dd 0xd44d000d, 0x0202708b    ; 07f7c: v_cmp_ne_u32_e64 s13, 11, v56
    dd 0xd5010038, 0x000a58ff, 0xff800000    ; 07f84: v_cndmask_b32_e64 v56, 0xff800000, v44, s2
    dd 0xd501003a, 0x000e56ff, 0xff800000    ; 07f90: v_cndmask_b32_e64 v58, 0xff800000, v43, s3
    dd 0xd501003b, 0x001254ff, 0xff800000    ; 07f9c: v_cndmask_b32_e64 v59, 0xff800000, v42, s4
    dd 0xd501003c, 0x00164cff, 0xff800000    ; 07fa8: v_cndmask_b32_e64 v60, 0xff800000, v38, s5
    dd 0xd501003d, 0x001a50ff, 0xff800000    ; 07fb4: v_cndmask_b32_e64 v61, 0xff800000, v40, s6
    dd 0xd501003e, 0x001e4eff, 0xff800000    ; 07fc0: v_cndmask_b32_e64 v62, 0xff800000, v39, s7
    dd 0xd501003f, 0x002262ff, 0xff800000    ; 07fcc: v_cndmask_b32_e64 v63, 0xff800000, v49, s8
    dd 0xd5010040, 0x00265eff, 0xff800000    ; 07fd8: v_cndmask_b32_e64 v64, 0xff800000, v47, s9
    dd 0xd5010041, 0x002a60ff, 0xff800000    ; 07fe4: v_cndmask_b32_e64 v65, 0xff800000, v48, s10
    dd 0xd5010042, 0x002e52ff, 0xff800000    ; 07ff0: v_cndmask_b32_e64 v66, 0xff800000, v41, s11
    dd 0xd5010043, 0x00325cff, 0xff800000    ; 07ffc: v_cndmask_b32_e64 v67, 0xff800000, v46, s12
    dd 0xd5010044, 0x00365aff, 0xff800000    ; 08008: v_cndmask_b32_e64 v68, 0xff800000, v45, s13
    dd 0x2c727337    ; 08014: v_max_num_f32_e32 v57, v55, v57
    dd 0xcf24912f, 0x6a400131, 0x316a3f2f    ; 08018: v_dual_cndmask_b32 v47, v47, v64, vcc_lo :: v_dual_cndmask_b32 v49, v49, v63, vcc_lo
    dd 0xcf249127, 0x6a3e0128, 0x286a3d3e    ; 08024: v_dual_cndmask_b32 v62, v39, v62, vcc_lo :: v_dual_cndmask_b32 v40, v40, v61, vcc_lo
    dd 0xbf870003    ; 08030: s_delay_alu instid0(VALU_DEP_3)
    dd 0x7e4e02fa, 0xff016239    ; 08034: v_mov_b32_dpp v39, v57 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0x02787926    ; 0803c: v_cndmask_b32_e32 v60, v38, v60, vcc_lo
    dd 0xca52772a, 0x2a2a752b    ; 08040: v_dual_cndmask_b32 v42, v42, v59 :: v_dual_cndmask_b32 v43, v43, v58
    dd 0x0258712c    ; 08048: v_cndmask_b32_e32 v44, v44, v56, vcc_lo
    dd 0xca52892d, 0x2d2e872e    ; 0804c: v_dual_cndmask_b32 v45, v45, v68 :: v_dual_cndmask_b32 v46, v46, v67
    dd 0xca528529, 0x29308330    ; 08054: v_dual_cndmask_b32 v41, v41, v66 :: v_dual_cndmask_b32 v48, v48, v65
    dd 0xbf870233    ; 0805c: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(VALU_DEP_4)
    dd 0xd62a0026, 0x04aa572c    ; 08060: v_max3_num_f32 v38, v44, v43, v42
    dd 0xd62a0038, 0x04fa513c    ; 08068: v_max3_num_f32 v56, v60, v40, v62
    dd 0x2c4e4f39    ; 08070: v_max_num_f32_e32 v39, v57, v39
    dd 0xd62a0039, 0x04ba5330    ; 08074: v_max3_num_f32 v57, v48, v41, v46
    dd 0xbf870193    ; 0807c: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd62a0026, 0x04e26326    ; 08080: v_max3_num_f32 v38, v38, v49, v56
    dd 0x7e7002fa, 0xff016427    ; 08088: v_mov_b32_dpp v56, v39 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870092    ; 08090: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd62a0026, 0x04e65f26    ; 08094: v_max3_num_f32 v38, v38, v47, v57
    dd 0xca947127, 0x27385b26    ; 0809c: v_dual_max_num_f32 v39, v39, v56 :: v_dual_max_num_f32 v56, v38, v45
    dd 0xbf870111    ; 080a4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x7e4c02fa, 0xff016827    ; 080a8: v_mov_b32_dpp v38, v39 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0x7e7202fa, 0xff016138    ; 080b0: v_mov_b32_dpp v57, v56 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf8700c1    ; 080b8: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_1)
    dd 0xca944d27, 0x26387338    ; 080bc: v_dual_max_num_f32 v38, v39, v38 :: v_dual_max_num_f32 v57, v56, v57
    dd 0xbf880f9f    ; 080c4: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x27002636    ; 080c8: ds_bpermute_b32 v39, v54, v38
    dd 0x7e7402fa, 0xff016239    ; 080d0: v_mov_b32_dpp v58, v57 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0x2c727539    ; 080d8: v_max_num_f32_e32 v57, v57, v58
    dd 0xbf870091    ; 080dc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x7e7402fa, 0xff016439    ; 080e0: v_mov_b32_dpp v58, v57 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0x2c727539    ; 080e8: v_max_num_f32_e32 v57, v57, v58
    dd 0xbf870091    ; 080ec: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x7e7402fa, 0xff016839    ; 080f0: v_mov_b32_dpp v58, v57 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0x2c727539    ; 080f8: v_max_num_f32_e32 v57, v57, v58
    dd 0xbf880f9f    ; 080fc: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x3a003936    ; 08100: ds_bpermute_b32 v58, v54, v57
    dd 0xbfc60000    ; 08108: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 0810c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x2c727539    ; 08110: v_max_num_f32_e32 v57, v57, v58
    dd 0xbf870001    ; 08114: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd4120003, 0x02027338    ; 08118: v_cmp_eq_f32_e64 s3, v56, v57
    dd 0xd4120002, 0x0202732d    ; 08120: v_cmp_eq_f32_e64 s2, v45, v57
    dd 0x7c24732e    ; 08128: v_cmp_eq_f32_e32 vcc_lo, v46, v57
    dd 0xd4120016, 0x02027329    ; 0812c: v_cmp_eq_f32_e64 s22, v41, v57
    dd 0xd4120014, 0x02027330    ; 08134: v_cmp_eq_f32_e64 s20, v48, v57
    dd 0xd4120013, 0x0202732f    ; 0813c: v_cmp_eq_f32_e64 s19, v47, v57
    dd 0xd4120011, 0x0202733e    ; 08144: v_cmp_eq_f32_e64 s17, v62, v57
    dd 0xd4120010, 0x02027328    ; 0814c: v_cmp_eq_f32_e64 s16, v40, v57
    dd 0xd412000f, 0x0202733c    ; 08154: v_cmp_eq_f32_e64 s15, v60, v57
    dd 0xd412000e, 0x02027331    ; 0815c: v_cmp_eq_f32_e64 s14, v49, v57
    dd 0xd412000c, 0x0202732a    ; 08164: v_cmp_eq_f32_e64 s12, v42, v57
    dd 0xd412000b, 0x0202732b    ; 0816c: v_cmp_eq_f32_e64 s11, v43, v57
    dd 0xd4120007, 0x0202732c    ; 08174: v_cmp_eq_f32_e64 s7, v44, v57
    dd 0xd5010028, 0x00091680    ; 0817c: v_cndmask_b32_e64 v40, 0, 11, s2
    dd 0xbe850803    ; 08184: s_ctz_i32_b32 s5, s3
    dd 0xbf078003    ; 08188: s_cmp_lg_u32 s3, 0
    dd 0x984a8005    ; 0818c: s_cselect_b32 s74, s5, 0
    dd 0xbf8704a1    ; 08190: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xd5010028, 0x01a91528    ; 08194: v_cndmask_b32_e64 v40, v40, 10, vcc_lo
    dd 0x8104c103    ; 0819c: s_add_co_i32 s4, s3, -1
    dd 0x8b040403    ; 081a0: s_and_b32 s4, s3, s4
    dd 0xbf870091    ; 081a4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010028, 0x00591328    ; 081a8: v_cndmask_b32_e64 v40, v40, 9, s22
    dd 0xd5010028, 0x00511128    ; 081b0: v_cndmask_b32_e64 v40, v40, 8, s20
    dd 0xbf870091    ; 081b8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010028, 0x004d0f28    ; 081bc: v_cndmask_b32_e64 v40, v40, 7, s19
    dd 0xd5010028, 0x00450d28    ; 081c4: v_cndmask_b32_e64 v40, v40, 6, s17
    dd 0xbf870091    ; 081cc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010028, 0x00410b28    ; 081d0: v_cndmask_b32_e64 v40, v40, 5, s16
    dd 0xd5010028, 0x003d0928    ; 081d8: v_cndmask_b32_e64 v40, v40, 4, s15
    dd 0xbf870091    ; 081e0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010028, 0x00390728    ; 081e4: v_cndmask_b32_e64 v40, v40, 3, s14
    dd 0xd5010028, 0x00310528    ; 081ec: v_cndmask_b32_e64 v40, v40, 2, s12
    dd 0xbf870091    ; 081f4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010028, 0x002d0328    ; 081f8: v_cndmask_b32_e64 v40, v40, 1, s11
    dd 0xd5010028, 0x001d0128    ; 08200: v_cndmask_b32_e64 v40, v40, 0, s7
    dd 0xbf870091    ; 08208: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf452085, 0x00280083, 0x28402829    ; 0820c: v_dual_lshlrev_b32 v41, 5, v40 :: v_dual_bitop2_b32 v40, 3, v40 bitop3:0x40
    dd 0x365252ff, 0x7fffff80    ; 08218: v_and_b32_e32 v41, 0x7fffff80, v41
    dd 0xbf870001    ; 08220: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd6580028, 0x04d65328    ; 08224: v_or3_b32 v40, v40, v41, v53
    dd 0xbfa212a3    ; 0822c: s_cbranch_scc1 4771
    dd 0x2c4c4f26    ; 08230: v_max_num_f32_e32 v38, v38, v39
    dd 0xd5010019, 0x000a330e    ; 08234: v_cndmask_b32_e64 v25, v14, v25, s2
    dd 0xbf870193    ; 0823c: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd7600049, 0x02009528    ; 08240: v_readlane_b32 s73, v40, s74
    dd 0xd4120017, 0x02024d37    ; 08248: v_cmp_eq_f32_e64 s23, v55, v38
    dd 0xbf870003    ; 08250: s_delay_alu instid0(VALU_DEP_3)
    dd 0x02303119    ; 08254: v_cndmask_b32_e32 v24, v25, v24, vcc_lo
    dd 0xd4120015, 0x02024d25    ; 08258: v_cmp_eq_f32_e64 s21, v37, v38
    dd 0xd4120012, 0x02024d24    ; 08260: v_cmp_eq_f32_e64 s18, v36, v38
    dd 0xd412000d, 0x02024d23    ; 08268: v_cmp_eq_f32_e64 s13, v35, v38
    dd 0xd412000a, 0x02024d22    ; 08270: v_cmp_eq_f32_e64 s10, v34, v38
    dd 0xd4120009, 0x02024d21    ; 08278: v_cmp_eq_f32_e64 s9, v33, v38
    dd 0xd4120008, 0x02024d20    ; 08280: v_cmp_eq_f32_e64 s8, v32, v38
    dd 0x7c244d1f    ; 08288: v_cmp_eq_f32_e32 vcc_lo, v31, v38
    dd 0xd4120002, 0x02024d1e    ; 0828c: v_cmp_eq_f32_e64 s2, v30, v38
    dd 0xd4120003, 0x02024d1b    ; 08294: v_cmp_eq_f32_e64 s3, v27, v38
    dd 0xd4120004, 0x02024d1a    ; 0829c: v_cmp_eq_f32_e64 s4, v26, v38
    dd 0xd4120005, 0x02024d1d    ; 082a4: v_cmp_eq_f32_e64 s5, v29, v38
    dd 0xd4120006, 0x02024d1c    ; 082ac: v_cmp_eq_f32_e64 s6, v28, v38
    dd 0xd5010017, 0x005a2f18    ; 082b4: v_cndmask_b32_e64 v23, v24, v23, s22
    dd 0xd5010018, 0x00551680    ; 082bc: v_cndmask_b32_e64 v24, 0, 11, s21
    dd 0xbe960817    ; 082c4: s_ctz_i32_b32 s22, s23
    dd 0xbf078017    ; 082c8: s_cmp_lg_u32 s23, 0
    dd 0xbf870112    ; 082cc: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010016, 0x00522d17    ; 082d0: v_cndmask_b32_e64 v22, v23, v22, s20
    dd 0xd5010017, 0x00491518    ; 082d8: v_cndmask_b32_e64 v23, v24, 10, s18
    dd 0x98148016    ; 082e0: s_cselect_b32 s20, s22, 0
    dd 0x814bc117    ; 082e4: s_add_co_i32 s75, s23, -1
    dd 0xbf870112    ; 082e8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010015, 0x004e2b16    ; 082ec: v_cndmask_b32_e64 v21, v22, v21, s19
    dd 0xd5010016, 0x00351317    ; 082f4: v_cndmask_b32_e64 v22, v23, 9, s13
    dd 0x8b134b17    ; 082fc: s_and_b32 s19, s23, s75
    dd 0xbf870112    ; 08300: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010014, 0x00462915    ; 08304: v_cndmask_b32_e64 v20, v21, v20, s17
    dd 0xd5010015, 0x00291116    ; 0830c: v_cndmask_b32_e64 v21, v22, 8, s10
    dd 0xbf870112    ; 08314: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010013, 0x00422714    ; 08318: v_cndmask_b32_e64 v19, v20, v19, s16
    dd 0xd5010014, 0x00250f15    ; 08320: v_cndmask_b32_e64 v20, v21, 7, s9
    dd 0xbf870112    ; 08328: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010012, 0x003e2513    ; 0832c: v_cndmask_b32_e64 v18, v19, v18, s15
    dd 0xd5010013, 0x00210d14    ; 08334: v_cndmask_b32_e64 v19, v20, 6, s8
    dd 0xbf870112    ; 0833c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010011, 0x003a2312    ; 08340: v_cndmask_b32_e64 v17, v18, v17, s14
    dd 0xd5010012, 0x01a90b13    ; 08348: v_cndmask_b32_e64 v18, v19, 5, vcc_lo
    dd 0xbf870112    ; 08350: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010010, 0x00322111    ; 08354: v_cndmask_b32_e64 v16, v17, v16, s12
    dd 0xd5010011, 0x00090912    ; 0835c: v_cndmask_b32_e64 v17, v18, 4, s2
    dd 0xbf870112    ; 08364: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd501000f, 0x002e1f10    ; 08368: v_cndmask_b32_e64 v15, v16, v15, s11
    dd 0xd5010010, 0x000d0711    ; 08370: v_cndmask_b32_e64 v16, v17, 3, s3
    dd 0xbf870112    ; 08378: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd501000e, 0x001e1d0f    ; 0837c: v_cndmask_b32_e64 v14, v15, v14, s7
    dd 0xd501000f, 0x00110510    ; 08384: v_cndmask_b32_e64 v15, v16, 2, s4
    dd 0xbf870112    ; 0838c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd7600013, 0x0200950e    ; 08390: v_readlane_b32 s19, v14, s74
    dd 0xd501000e, 0x0015030f    ; 08398: v_cndmask_b32_e64 v14, v15, 1, s5
    dd 0xbf870091    ; 083a0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501000e, 0x0019010e    ; 083a4: v_cndmask_b32_e64 v14, v14, 0, s6
    dd 0xcf452085, 0x000e0083, 0x0e400e0f    ; 083ac: v_dual_lshlrev_b32 v15, 5, v14 :: v_dual_bitop2_b32 v14, 3, v14 bitop3:0x40
    dd 0xbf870091    ; 083b8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x361e1eff, 0x7fffff80    ; 083bc: v_and_b32_e32 v15, 0x7fffff80, v15
    dd 0xd658000e, 0x04d61f0e    ; 083c4: v_or3_b32 v14, v14, v15, v53
    dd 0xbfa21262    ; 083cc: s_cbranch_scc1 4706
    dd 0xd44a000b, 0x02020280    ; 083d0: v_cmp_eq_u32_e64 s11, 0, v1
    dd 0xd44a000c, 0x02020281    ; 083d8: v_cmp_eq_u32_e64 s12, 1, v1
    dd 0xd44a000e, 0x02020282    ; 083e0: v_cmp_eq_u32_e64 s14, 2, v1
    dd 0xd44a000f, 0x02020283    ; 083e8: v_cmp_eq_u32_e64 s15, 3, v1
    dd 0xd44a0010, 0x02020284    ; 083f0: v_cmp_eq_u32_e64 s16, 4, v1
    dd 0xd44a0011, 0x02020285    ; 083f8: v_cmp_eq_u32_e64 s17, 5, v1
    dd 0xd501000d, 0x00561b02    ; 08400: v_cndmask_b32_e64 v13, v2, v13, s21
    dd 0xd7600015, 0x0200290e    ; 08408: v_readlane_b32 s21, v14, s20
    dd 0xd44c0007, 0x02020286    ; 08410: v_cmp_gt_u32_e64 s7, 6, v1
    dd 0xd501000e, 0x002c3a80    ; 08418: v_cndmask_b32_e64 v14, 0, s29, s11
    dd 0xd501000f, 0x002c3880    ; 08420: v_cndmask_b32_e64 v15, 0, s28, s11
    dd 0xd5010010, 0x002c3c80    ; 08428: v_cndmask_b32_e64 v16, 0, s30, s11
    dd 0xd5010011, 0x002c3e80    ; 08430: v_cndmask_b32_e64 v17, 0, s31, s11
    dd 0xd501000c, 0x004a190d    ; 08438: v_cndmask_b32_e64 v12, v13, v12, s18
    dd 0xd501000d, 0x00304b0e    ; 08440: v_cndmask_b32_e64 v13, v14, s37, s12
    dd 0xd501000e, 0x0030490f    ; 08448: v_cndmask_b32_e64 v14, v15, s36, s12
    dd 0xd501000f, 0x00304d10    ; 08450: v_cndmask_b32_e64 v15, v16, s38, s12
    dd 0xd5010010, 0x00304f11    ; 08458: v_cndmask_b32_e64 v16, v17, s39, s12
    dd 0xd501000b, 0x0036170c    ; 08460: v_cndmask_b32_e64 v11, v12, v11, s13
    dd 0xd501000c, 0x0038550d    ; 08468: v_cndmask_b32_e64 v12, v13, s42, s14
    dd 0xd501000d, 0x0038510e    ; 08470: v_cndmask_b32_e64 v13, v14, s40, s14
    dd 0xd501000e, 0x0038530f    ; 08478: v_cndmask_b32_e64 v14, v15, s41, s14
    dd 0xd501000f, 0x00385710    ; 08480: v_cndmask_b32_e64 v15, v16, s43, s14
    dd 0xd501000a, 0x002a150b    ; 08488: v_cndmask_b32_e64 v10, v11, v10, s10
    dd 0xd501000b, 0x003c5d0c    ; 08490: v_cndmask_b32_e64 v11, v12, s46, s15
    dd 0xd501000c, 0x003c590d    ; 08498: v_cndmask_b32_e64 v12, v13, s44, s15
    dd 0xd501000d, 0x003c5b0e    ; 084a0: v_cndmask_b32_e64 v13, v14, s45, s15
    dd 0xd501000e, 0x003c5f0f    ; 084a8: v_cndmask_b32_e64 v14, v15, s47, s15
    dd 0xd5010009, 0x0026130a    ; 084b0: v_cndmask_b32_e64 v9, v10, v9, s9
    dd 0xd501000a, 0x0040870b    ; 084b8: v_cndmask_b32_e64 v10, v11, s67, s16
    dd 0xd501000c, 0x0040610c    ; 084c0: v_cndmask_b32_e64 v12, v12, s48, s16
    dd 0xd501000d, 0x0040630d    ; 084c8: v_cndmask_b32_e64 v13, v13, s49, s16
    dd 0xd501000e, 0x0040890e    ; 084d0: v_cndmask_b32_e64 v14, v14, s68, s16
    dd 0xd5010009, 0x00221109    ; 084d8: v_cndmask_b32_e64 v9, v9, v8, s8
    dd 0xd501000b, 0x0044270a    ; 084e0: v_cndmask_b32_e64 v11, v10, s19, s17
    dd 0xaa888622    ; 084e8: s_mul_u64 s[8:9], s[34:35], 6
    dd 0xd501000a, 0x0044930d    ; 084ec: v_cndmask_b32_e64 v10, v13, s73, s17
    dd 0xd5010008, 0x00442b0e    ; 084f4: v_cndmask_b32_e64 v8, v14, s21, s17
    dd 0x020e0f09    ; 084fc: v_cndmask_b32_e32 v7, v9, v7, vcc_lo
    dd 0xbf870091    ; 08500: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010006, 0x000a0d07    ; 08504: v_cndmask_b32_e64 v6, v7, v6, s2
    dd 0xd5010005, 0x000e0b06    ; 0850c: v_cndmask_b32_e64 v5, v6, v5, s3
    dd 0xbf870091    ; 08514: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010004, 0x00120905    ; 08518: v_cndmask_b32_e64 v4, v5, v4, s4
    dd 0xd5010003, 0x00160704    ; 08520: v_cndmask_b32_e64 v3, v4, v3, s5
    dd 0xbf870091    ; 08528: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010002, 0x001a0503    ; 0852c: v_cndmask_b32_e64 v2, v3, v2, s6
    dd 0xd7600002, 0x02002902    ; 08534: v_readlane_b32 s2, v2, s20
    dd 0xbf870001    ; 0853c: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd5010009, 0x0044050c    ; 08540: v_cndmask_b32_e64 v9, v12, s2, s17
    dd 0xbe832007    ; 08548: s_and_saveexec_b32 s3, s7
    dd 0xbfa500a5    ; 0854c: s_cbranch_execz 165
    dd 0xd60b0002, 0x04050d33    ; 08550: v_mad_u32_u24 v2, v51, 6, v1
    dd 0x7e060280    ; 08558: v_mov_b32_e32 v3, 0
    dd 0xa004801d    ; 0855c: s_add_f32 s4, s29, 0
    dd 0x8b057e46    ; 08560: s_and_b32 s5, s70, exec_lo
    dd 0xbf870112    ; 08564: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x30180482    ; 08568: v_lshlrev_b32_e32 v12, 2, v2
    dd 0x50080408    ; 0856c: v_add_nc_u64_e32 v[4:5], s[8:9], v[2:3]
    dd 0xa0042504    ; 08570: s_add_f32 s4, s4, s37
    dd 0xbf881f9f    ; 08574: s_wait_alu depctr_va_vdst(1)
    dd 0xd8347400, 0x00000a0c    ; 08578: ds_store_b32 v12, v10 offset:29696
    dd 0xa0042a04    ; 08580: s_add_f32 s4, s4, s42
    dd 0x3e080882    ; 08584: v_lshlrev_b64_e32 v[4:5], 2, v[4:5]
    dd 0xbf87009a    ; 08588: s_delay_alu instid0(SALU_CYCLE_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xa0042e04    ; 0858c: s_add_f32 s4, s4, s46
    dd 0x500c0836    ; 08590: v_add_nc_u64_e32 v[6:7], s[54:55], v[4:5]
    dd 0x50080838    ; 08594: v_add_nc_u64_e32 v[4:5], s[56:57], v[4:5]
    dd 0xbf870599    ; 08598: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_3)
    dd 0xa0044304    ; 0859c: s_add_f32 s4, s4, s67
    dd 0xa0041304    ; 085a0: s_add_f32 s4, s4, s19
    dd 0xbf87059b    ; 085a4: s_delay_alu instid0(SALU_CYCLE_3) | instskip(NEXT) | instid1(SALU_CYCLE_3)
    dd 0xa004ff04, 0x1e3ce508    ; 085a8: s_add_f32 s4, s4, 0x1e3ce508
    dd 0xd6fc7c03, 0x042c0804    ; 085b0: v_div_scale_f32 v3, null, s4, s4, v11
    dd 0xd6fc6a0d, 0x042c090b    ; 085b8: v_div_scale_f32 v13, vcc_lo, v11, s4, v11
    dd 0xbf8702a2    ; 085c0: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(TRANS32_DEP_1)
    dd 0x7e1c5503    ; 085c4: v_rcp_f32_e32 v14, v3
    dd 0x7e000000    ; 085c8: v_nop
    dd 0xd613000f, 0x23ca1d03    ; 085cc: v_fma_f32 v15, -v3, v14, 1.0
    dd 0xbf870091    ; 085d4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x561c1d0f    ; 085d8: v_fmac_f32_e32 v14, v15, v14
    dd 0x101e1d0d    ; 085dc: v_mul_f32_e32 v15, v13, v14
    dd 0xbf870091    ; 085e0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6130010, 0x24361f03    ; 085e4: v_fma_f32 v16, -v3, v15, v13
    dd 0x561e1d10    ; 085ec: v_fmac_f32_e32 v15, v16, v14
    dd 0xbf870091    ; 085f0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6130003, 0x24361f03    ; 085f4: v_fma_f32 v3, -v3, v15, v13
    dd 0xd6370003, 0x043e1d03    ; 085fc: v_div_fmas_f32 v3, v3, v14, v15
    dd 0xbf870091    ; 08604: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6270003, 0x042c0903    ; 08608: v_div_fixup_f32 v3, v3, s4, v11
    dd 0x10060645    ; 08610: v_mul_f32_e32 v3, s69, v3
    dd 0xbfa1005f    ; 08614: s_cbranch_scc0 95
    dd 0xbf880f9f    ; 08618: s_wait_alu depctr_va_vdst(0)
    dd 0xee06807c, 0x05000000, 0x00000006    ; 0861c: global_store_b32 v[6:7], v10, off
    dd 0xee06807c, 0x01800000, 0x00000004    ; 08628: global_store_b32 v[4:5], v3, off
    dd 0xbfc50000    ; 08634: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 08638: s_wait_alu depctr_vm_vsrc(0)
    dd 0x380818ff, 0x00011c00    ; 0863c: v_or_b32_e32 v4, 0x11c00, v12
    dd 0x4a0a18ff, 0x00011d80    ; 08644: v_add_nc_u32_e32 v5, 0x11d80, v12
    dd 0xbf881f9f    ; 0864c: s_wait_alu depctr_va_vdst(1)
    dd 0xd8340000, 0x00000a04    ; 08650: ds_store_b32 v4, v10
    dd 0xbf880f9f    ; 08658: s_wait_alu depctr_va_vdst(0)
    dd 0xd8340000, 0x00000305    ; 0865c: ds_store_b32 v5, v3
    dd 0xbfa00053    ; 08664: s_branch 83
    dd 0xbf8701a1    ; 08668: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xd6fc7c04, 0x04088844    ; 0866c: v_div_scale_f32 v4, null, s68, s68, v2
    dd 0xd6fc6a05, 0x04088902    ; 08674: v_div_scale_f32 v5, vcc_lo, v2, s68, v2
    dd 0xd6fc7c07, 0x040c8844    ; 0867c: v_div_scale_f32 v7, null, s68, s68, v3
    dd 0xbf88ff93    ; 08684: s_wait_alu depctr_vm_vsrc(4)
    dd 0xbf870003    ; 08688: s_delay_alu instid0(VALU_DEP_3)
    dd 0x7e105504    ; 0868c: v_rcp_f32_e32 v8, v4
    dd 0xd6fc0009, 0x040c8903    ; 08690: v_div_scale_f32 v9, s0, v3, s68, v3
    dd 0xd6fc7c0a, 0x04188844    ; 08698: v_div_scale_f32 v10, null, s68, s68, v6
    dd 0xbf88ff8f    ; 086a0: s_wait_alu depctr_vm_vsrc(3)
    dd 0xd6fc010b, 0x04188906    ; 086a4: v_div_scale_f32 v11, s1, v6, s68, v6
    dd 0xbf88ff8b    ; 086ac: s_wait_alu depctr_vm_vsrc(2)
    dd 0x7e185507    ; 086b0: v_rcp_f32_e32 v12, v7
    dd 0x7e1a550a    ; 086b4: v_rcp_f32_e32 v13, v10
    dd 0xbf88ff87    ; 086b8: s_wait_alu depctr_vm_vsrc(1)
    dd 0xd6130012, 0x23ca1104    ; 086bc: v_fma_f32 v18, -v4, v8, 1.0
    dd 0xbf870116    ; 086c4: s_delay_alu instid0(TRANS32_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd6130013, 0x23ca1907    ; 086c8: v_fma_f32 v19, -v7, v12, 1.0
    dd 0x56101112    ; 086d0: v_fmac_f32_e32 v8, v18, v8
    dd 0xbf870195    ; 086d4: s_delay_alu instid0(TRANS32_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd6130012, 0x23ca1b0a    ; 086d8: v_fma_f32 v18, -v10, v13, 1.0
    dd 0x56181913    ; 086e0: v_fmac_f32_e32 v12, v19, v12
    dd 0xbf8700a2    ; 086e4: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xcf0c0105, 0x00080112, 0x0d000d13    ; 086e8: v_dual_mul_f32 v19, v5, v8 :: v_dual_fmac_f32 v13, v18, v13
    dd 0xbf88ff83    ; 086f4: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf0d3109, 0x000c1104, 0x14051312    ; 086f8: v_dual_mul_f32 v18, v9, v12 :: v_dual_fma_f32 v20, -v4, v19, v5
    dd 0xbf870112    ; 08704: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x102a1b0b    ; 08708: v_mul_f32_e32 v21, v11, v13
    dd 0xcf4c0107, 0x09120314, 0x13000816    ; 0870c: v_dual_fma_f32 v22, -v7, v18, v9 :: v_dual_fmac_f32 v19, v20, v8
    dd 0xbf870112    ; 08718: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd6130014, 0x242e2b0a    ; 0871c: v_fma_f32 v20, -v10, v21, v11
    dd 0xcf013116, 0x000c1104, 0x04051312    ; 08724: v_dual_fmac_f32 v18, v22, v12 :: v_dual_fma_f32 v4, -v4, v19, v5
    dd 0xbf870112    ; 08730: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x562a1b14    ; 08734: v_fmac_f32_e32 v21, v20, v13
    dd 0xd6130005, 0x24262507    ; 08738: v_fma_f32 v5, -v7, v18, v9
    dd 0xbf8701a3    ; 08740: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xd6370004, 0x044e1104    ; 08744: v_div_fmas_f32 v4, v4, v8, v19
    dd 0xbeea0000    ; 0874c: s_mov_b32 vcc_lo, s0
    dd 0xd6130007, 0x242e2b0a    ; 08750: v_fma_f32 v7, -v10, v21, v11
    dd 0xbf870193    ; 08758: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd6370005, 0x044a1905    ; 0875c: v_div_fmas_f32 v5, v5, v12, v18
    dd 0xd6270002, 0x04088904    ; 08764: v_div_fixup_f32 v2, v4, s68, v2
    dd 0xbeea0001    ; 0876c: s_mov_b32 vcc_lo, s1
    dd 0xbf870193    ; 08770: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd6370004, 0x04561b07    ; 08774: v_div_fmas_f32 v4, v7, v13, v21
    dd 0xd6270003, 0x040c8905    ; 0877c: v_div_fixup_f32 v3, v5, s68, v3
    dd 0xbf870002    ; 08784: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd6270006, 0x04188904    ; 08788: v_div_fixup_f32 v6, v4, s68, v6
    dd 0xbfa0e21d    ; 08790: s_branch 57885
    dd 0xbf880f9f    ; 08794: s_wait_alu depctr_va_vdst(0)
    dd 0xee06807c, 0x05080000, 0x00000006    ; 08798: global_store_b32 v[6:7], v10, off scope:SCOPE_DEV
    dd 0xbfc50000    ; 087a4: s_wait_xcnt 0x0
    dd 0xee06807c, 0x01880000, 0x00000004    ; 087a8: global_store_b32 v[4:5], v3, off scope:SCOPE_DEV
    dd 0xbfc50000    ; 087b4: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 087b8: s_wait_alu depctr_vm_vsrc(0)
    dd 0x32060483    ; 087bc: v_lshrrev_b32_e32 v3, 3, v2
    dd 0xd5180002, 0x02010302    ; 087c0: v_lshlrev_b32_e64 v2, v2, 1
    dd 0xbf870092    ; 087c8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x3606068c    ; 087cc: v_and_b32_e32 v3, 12, v3
    dd 0xd6350003, 0x040d190a    ; 087d0: v_mad_u32 v3, v10, 12, v3
    dd 0xbf880f9f    ; 087d8: s_wait_alu depctr_va_vdst(0)
    dd 0xd8286200, 0x00000203    ; 087dc: ds_or_b32 v3, v2 offset:25088
    dd 0x8c7e037e    ; 087e4: s_or_b32 exec_lo, exec_lo, s3
    dd 0x8b040107    ; 087e8: s_and_b32 s4, s7, s1
    dd 0xbe810018    ; 087ec: s_mov_b32 s1, s24
    dd 0xbe832004    ; 087f0: s_and_saveexec_b32 s3, s4
    dd 0xbfa50052    ; 087f4: s_cbranch_execz 82
    dd 0xbf88ff83    ; 087f8: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd60b0002, 0x04050d34    ; 087fc: v_mad_u32_u24 v2, v52, 6, v1
    dd 0x7e060280    ; 08804: v_mov_b32_e32 v3, 0
    dd 0xa004801c    ; 08808: s_add_f32 s4, s28, 0
    dd 0x8b01467e    ; 0880c: s_and_b32 s1, exec_lo, s70
    dd 0xbf870112    ; 08810: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x30140482    ; 08814: v_lshlrev_b32_e32 v10, 2, v2
    dd 0x50080408    ; 08818: v_add_nc_u64_e32 v[4:5], s[8:9], v[2:3]
    dd 0xa0042404    ; 0881c: s_add_f32 s4, s4, s36
    dd 0xbf881f9f    ; 08820: s_wait_alu depctr_va_vdst(1)
    dd 0xd8347400, 0x0000080a    ; 08824: ds_store_b32 v10, v8 offset:29696
    dd 0xa0042804    ; 0882c: s_add_f32 s4, s4, s40
    dd 0x3e080882    ; 08830: v_lshlrev_b64_e32 v[4:5], 2, v[4:5]
    dd 0xbf87009a    ; 08834: s_delay_alu instid0(SALU_CYCLE_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xa0042c04    ; 08838: s_add_f32 s4, s4, s44
    dd 0x500c0836    ; 0883c: v_add_nc_u64_e32 v[6:7], s[54:55], v[4:5]
    dd 0x50080838    ; 08840: v_add_nc_u64_e32 v[4:5], s[56:57], v[4:5]
    dd 0xbf870599    ; 08844: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_3)
    dd 0xa0043004    ; 08848: s_add_f32 s4, s4, s48
    dd 0xa0020204    ; 0884c: s_add_f32 s2, s4, s2
    dd 0xbf87059b    ; 08850: s_delay_alu instid0(SALU_CYCLE_3) | instskip(NEXT) | instid1(SALU_CYCLE_3)
    dd 0xa002ff02, 0x1e3ce508    ; 08854: s_add_f32 s2, s2, 0x1e3ce508
    dd 0xd6fc7c03, 0x04240402    ; 0885c: v_div_scale_f32 v3, null, s2, s2, v9
    dd 0xd6fc6a0b, 0x04240509    ; 08864: v_div_scale_f32 v11, vcc_lo, v9, s2, v9
    dd 0xbf8702a2    ; 0886c: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(TRANS32_DEP_1)
    dd 0x7e185503    ; 08870: v_rcp_f32_e32 v12, v3
    dd 0x7e000000    ; 08874: v_nop
    dd 0xd613000d, 0x23ca1903    ; 08878: v_fma_f32 v13, -v3, v12, 1.0
    dd 0xbf870091    ; 08880: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x5618190d    ; 08884: v_fmac_f32_e32 v12, v13, v12
    dd 0x101a190b    ; 08888: v_mul_f32_e32 v13, v11, v12
    dd 0xbf870091    ; 0888c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd613000e, 0x242e1b03    ; 08890: v_fma_f32 v14, -v3, v13, v11
    dd 0x561a190e    ; 08898: v_fmac_f32_e32 v13, v14, v12
    dd 0xbf870091    ; 0889c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6130003, 0x242e1b03    ; 088a0: v_fma_f32 v3, -v3, v13, v11
    dd 0xd6370003, 0x04361903    ; 088a8: v_div_fmas_f32 v3, v3, v12, v13
    dd 0xbf870091    ; 088b0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6270003, 0x04240503    ; 088b4: v_div_fixup_f32 v3, v3, s2, v9
    dd 0x10060645    ; 088bc: v_mul_f32_e32 v3, s69, v3
    dd 0xbeea0001    ; 088c0: s_mov_b32 vcc_lo, s1
    dd 0xbfa30015    ; 088c4: s_cbranch_vccz 21
    dd 0xbf880f9f    ; 088c8: s_wait_alu depctr_va_vdst(0)
    dd 0xee06807c, 0x04000000, 0x00000006    ; 088cc: global_store_b32 v[6:7], v8, off
    dd 0xee06807c, 0x01800000, 0x00000004    ; 088d8: global_store_b32 v[4:5], v3, off
    dd 0xbfc50000    ; 088e4: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 088e8: s_wait_alu depctr_vm_vsrc(0)
    dd 0x380814ff, 0x00011c00    ; 088ec: v_or_b32_e32 v4, 0x11c00, v10
    dd 0x4a0a14ff, 0x00011d80    ; 088f4: v_add_nc_u32_e32 v5, 0x11d80, v10
    dd 0x8c017e18    ; 088fc: s_or_b32 s1, s24, exec_lo
    dd 0xbf881f9f    ; 08900: s_wait_alu depctr_va_vdst(1)
    dd 0xd8340000, 0x00000804    ; 08904: ds_store_b32 v4, v8
    dd 0xbf880f9f    ; 0890c: s_wait_alu depctr_va_vdst(0)
    dd 0xd8340000, 0x00000305    ; 08910: ds_store_b32 v5, v3
    dd 0xbfa00009    ; 08918: s_branch 9
    dd 0xbf880f9f    ; 0891c: s_wait_alu depctr_va_vdst(0)
    dd 0xee06807c, 0x04080000, 0x00000006    ; 08920: global_store_b32 v[6:7], v8, off scope:SCOPE_DEV
    dd 0xbfc50000    ; 0892c: s_wait_xcnt 0x0
    dd 0xee06807c, 0x01880000, 0x00000004    ; 08930: global_store_b32 v[4:5], v3, off scope:SCOPE_DEV
    dd 0x8c017e18    ; 0893c: s_or_b32 s1, s24, exec_lo
    dd 0xbfc50000    ; 08940: s_wait_xcnt 0x0
    dd 0x8c7e037e    ; 08944: s_or_b32 exec_lo, exec_lo, s3
    dd 0xbf8704a9    ; 08948: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x91027e18    ; 0894c: s_and_not1_b32 s2, s24, exec_lo
    dd 0x8b017e01    ; 08950: s_and_b32 s1, s1, exec_lo
    dd 0x8c180102    ; 08954: s_or_b32 s24, s2, s1
    dd 0x8c7e197e    ; 08958: s_or_b32 exec_lo, exec_lo, s25
    dd 0xbe812018    ; 0895c: s_and_saveexec_b32 s1, s24
    dd 0xbfa5000c    ; 08960: s_cbranch_execz 12
    dd 0xbf88ff83    ; 08964: s_wait_alu depctr_vm_vsrc(0)
    dd 0x32060483    ; 08968: v_lshrrev_b32_e32 v3, 3, v2
    dd 0xd5180002, 0x02010302    ; 0896c: v_lshlrev_b32_e64 v2, v2, 1
    dd 0xbf870092    ; 08974: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x360606ff, 0x1ffffffc    ; 08978: v_and_b32_e32 v3, 0x1ffffffc, v3
    dd 0xd6350003, 0x040d1908    ; 08980: v_mad_u32 v3, v8, 12, v3
    dd 0xbf880f9f    ; 08988: s_wait_alu depctr_va_vdst(0)
    dd 0xd8286200, 0x00000203    ; 0898c: ds_or_b32 v3, v2 offset:25088
    dd 0x8c7e017e    ; 08994: s_or_b32 exec_lo, exec_lo, s1
    dd 0xbfc60000    ; 08998: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 0899c: s_barrier_signal -1
    dd 0x8502823d    ; 089a0: s_lshr_b32 s2, s61, 2
    dd 0x96043c3d    ; 089a4: s_mul_i32 s4, s61, s60
    dd 0xbf94ffff    ; 089a8: s_barrier_wait 0xffff
    dd 0xbe81007e    ; 089ac: s_mov_b32 s1, exec_lo
    dd 0x7d980002    ; 089b0: v_cmpx_gt_u32_e32 s2, v0
    dd 0xbfa50047    ; 089b4: s_cbranch_execz 71
    dd 0xbf88ff83    ; 089b8: s_wait_alu depctr_vm_vsrc(0)
    dd 0x161400b0    ; 089bc: v_mul_u32_u24_e32 v10, 48, v0
    dd 0xbe850080    ; 089c0: s_mov_b32 s5, 0
    dd 0x86439f42    ; 089c4: s_ashr_i32 s67, s66, 31
    dd 0x84868204    ; 089c8: s_lshl_b64 s[6:7], s[4:5], 2
    dd 0xbe830005    ; 089cc: s_mov_b32 s3, s5
    dd 0xa9860632    ; 089d0: s_add_nc_u64 s[6:7], s[50:51], s[6:7]
    dd 0xbf880f9f    ; 089d4: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc6200, 0x0200000a    ; 089d8: ds_load_b128 v[2:5], v10 offset:25088
    dd 0xdbfc6210, 0x0600000a    ; 089e0: ds_load_b128 v[6:9], v10 offset:25104
    dd 0xbf88ff83    ; 089e8: s_wait_alu depctr_vm_vsrc(0)
    dd 0xdbfc6220, 0x0a00000a    ; 089ec: ds_load_b128 v[10:13], v10 offset:25120
    dd 0xaa820242    ; 089f4: s_mul_u64 s[2:3], s[66:67], s[2:3]
    dd 0xbf870499    ; 089f8: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x84828202    ; 089fc: s_lshl_b64 s[2:3], s[2:3], 2
    dd 0xa9820206    ; 08a00: s_add_nc_u64 s[2:3], s[6:7], s[2:3]
    dd 0xbfc60002    ; 08a04: s_wait_dscnt 0x2
    dd 0xd71e0005, 0x02010105    ; 08a08: v_bcnt_u32_b32 v5, v5, 0
    dd 0xbfc60001    ; 08a10: s_wait_dscnt 0x1
    dd 0xd71e0008, 0x02010108    ; 08a14: v_bcnt_u32_b32 v8, v8, 0
    dd 0xbfc60000    ; 08a1c: s_wait_dscnt 0x0
    dd 0xd71e000b, 0x0201010b    ; 08a20: v_bcnt_u32_b32 v11, v11, 0
    dd 0xd71e0002, 0x02010102    ; 08a28: v_bcnt_u32_b32 v2, v2, 0
    dd 0xd71e000c, 0x0201010c    ; 08a30: v_bcnt_u32_b32 v12, v12, 0
    dd 0xd71e0009, 0x02010109    ; 08a38: v_bcnt_u32_b32 v9, v9, 0
    dd 0xd71e0006, 0x02010106    ; 08a40: v_bcnt_u32_b32 v6, v6, 0
    dd 0xd71e0003, 0x02010103    ; 08a48: v_bcnt_u32_b32 v3, v3, 0
    dd 0xd71e000d, 0x0201010d    ; 08a50: v_bcnt_u32_b32 v13, v13, 0
    dd 0xbf88ff83    ; 08a58: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd71e000a, 0x0201010a    ; 08a5c: v_bcnt_u32_b32 v10, v10, 0
    dd 0xd71e0007, 0x02010107    ; 08a64: v_bcnt_u32_b32 v7, v7, 0
    dd 0xd71e0004, 0x02010104    ; 08a6c: v_bcnt_u32_b32 v4, v4, 0
    dd 0xd655000b, 0x0436170c    ; 08a74: v_add3_u32 v11, v12, v11, v13
    dd 0xbf870214    ; 08a7c: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd6550008, 0x042a1109    ; 08a80: v_add3_u32 v8, v9, v8, v10
    dd 0xd6550005, 0x041e0b06    ; 08a88: v_add3_u32 v5, v6, v5, v7
    dd 0xbf870214    ; 08a90: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd6550003, 0x04120503    ; 08a94: v_add3_u32 v3, v3, v2, v4
    dd 0xd7380002, 0x02021688    ; 08a9c: v_lshlrev_b16 v2.l, 8, v11.l
    dd 0xbf870113    ; 08aa4: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd7384002, 0x02020a88    ; 08aa8: v_lshlrev_b16 v2.h, 8, v5.l op_sel:[0,0,1]
    dd 0xd7634003, 0x02020508    ; 08ab0: v_or_b16 v3.h, v8.l, v2.l op_sel:[0,0,1]
    dd 0xbf870002    ; 08ab8: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd7631003, 0x02020503    ; 08abc: v_or_b16 v3.l, v3.l, v2.h op_sel:[0,1,0]
    dd 0xbf880f9f    ; 08ac4: s_wait_alu depctr_va_vdst(0)
    dd 0xee068002, 0x01890000, 0x00000000    ; 08ac8: global_store_b32 v0, v3, s[2:3] scale_offset scope:SCOPE_DEV
    dd 0xbfc50000    ; 08ad4: s_wait_xcnt 0x0
    dd 0x8c7e017e    ; 08ad8: s_or_b32 exec_lo, exec_lo, s1
    dd 0x96483e48    ; 08adc: s_mul_i32 s72, s72, s62
    dd 0xbf870009    ; 08ae0: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xd4430001, 0x02020048    ; 08ae4: v_cmp_le_i32_e64 s1, s72, v0
    dd 0xbe82007e    ; 08aec: s_mov_b32 s2, exec_lo
    dd 0x7d880048    ; 08af0: v_cmpx_gt_i32_e32 s72, v0
    dd 0xbfa50077    ; 08af4: s_cbranch_execz 119
    dd 0xbf88ff83    ; 08af8: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf448082, 0x00000080, 0x04000002    ; 08afc: v_dual_lshlrev_b32 v2, 2, v0 :: v_dual_mov_b32 v4, 0
    dd 0xbf880f9f    ; 08b08: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d87400, 0x03000002    ; 08b0c: ds_load_b32 v3, v2 offset:29696
    dd 0xbe83007e    ; 08b14: s_mov_b32 s3, exec_lo
    dd 0x7d9a6680    ; 08b18: v_cmpx_ne_u32_e32 0, v51
    dd 0xbfa50044    ; 08b1c: s_cbranch_execz 68
    dd 0xca100080, 0x04040080    ; 08b20: v_dual_mov_b32 v4, 0 :: v_dual_mov_b32 v5, 0
    dd 0xbe8600c1    ; 08b28: s_mov_b32 s6, -1
    dd 0xbe85007e    ; 08b2c: s_mov_b32 s5, exec_lo
    dd 0x7d9a6681    ; 08b30: v_cmpx_ne_u32_e32 1, v51
    dd 0xbfa50022    ; 08b34: s_cbranch_execz 34
    dd 0xbfc60000    ; 08b38: s_wait_dscnt 0x0
    dd 0xd72c0006, 0x02011903    ; 08b3c: v_mul_lo_u32 v6, v3, 12
    dd 0xcf212080, 0x00000086, 0x05403304    ; 08b44: v_dual_mov_b32 v4, 0 :: v_dual_bitop2_b32 v5, 6, v51 bitop3:0x40
    dd 0x7e0e0280    ; 08b50: v_mov_b32_e32 v7, 0
    dd 0xbe860080    ; 08b54: s_mov_b32 s6, 0
    dd 0xbf870002    ; 08b58: s_delay_alu instid0(VALU_DEP_2)
    dd 0x7e100305    ; 08b5c: v_mov_b32_e32 v8, v5
    dd 0xbf88ff83    ; 08b60: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870114    ; 08b64: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x4a120cff, 0x00006200    ; 08b68: v_add_nc_u32_e32 v9, 0x6200, v6
    dd 0xcf410088, 0x000600c2, 0x08000806    ; 08b70: v_dual_add_nc_u32 v6, 8, v6 :: v_dual_add_nc_u32 v8, -2, v8
    dd 0xbf881f9f    ; 08b7c: s_wait_alu depctr_va_vdst(1)
    dd 0xd8dc0100, 0x0a000009    ; 08b80: ds_load_2addr_b32 v[10:11], v9 offset1:1
    dd 0x7c941080    ; 08b88: v_cmp_eq_u32_e32 vcc_lo, 0, v8
    dd 0x8c06066a    ; 08b8c: s_or_b32 s6, vcc_lo, s6
    dd 0xbfc60000    ; 08b90: s_wait_dscnt 0x0
    dd 0xd71e0007, 0x02020f0b    ; 08b94: v_bcnt_u32_b32 v7, v11, v7
    dd 0xd71e0004, 0x0202090a    ; 08b9c: v_bcnt_u32_b32 v4, v10, v4
    dd 0x917e067e    ; 08ba4: s_and_not1_b32 exec_lo, exec_lo, s6
    dd 0xbfa6ffed    ; 08ba8: s_cbranch_execnz 65517
    dd 0x8c7e067e    ; 08bac: s_or_b32 exec_lo, exec_lo, s6
    dd 0xbf870001    ; 08bb0: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4a080f04    ; 08bb4: v_add_nc_u32_e32 v4, v4, v7
    dd 0x7c9a0b33    ; 08bb8: v_cmp_ne_u32_e32 vcc_lo, v51, v5
    dd 0x92067e6a    ; 08bbc: s_or_not1_b32 s6, vcc_lo, exec_lo
    dd 0x8c7e057e    ; 08bc0: s_or_b32 exec_lo, exec_lo, s5
    dd 0xbe852006    ; 08bc4: s_and_saveexec_b32 s5, s6
    dd 0xbfa50017    ; 08bc8: s_cbranch_execz 23
    dd 0xcf454082, 0x00050133, 0x05000506    ; 08bcc: v_dual_lshlrev_b32 v6, 2, v5 :: v_dual_sub_nc_u32 v5, v51, v5
    dd 0xbe860080    ; 08bd8: s_mov_b32 s6, 0
    dd 0xbfc60000    ; 08bdc: s_wait_dscnt 0x0
    dd 0xbf870001    ; 08be0: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd6350006, 0x04191903    ; 08be4: v_mad_u32 v6, v3, 12, v6
    dd 0xbf870002    ; 08bec: s_delay_alu instid0(VALU_DEP_2)
    dd 0x4a0a0ac1    ; 08bf0: v_add_nc_u32_e32 v5, -1, v5
    dd 0xbf881f9f    ; 08bf4: s_wait_alu depctr_va_vdst(1)
    dd 0xd8d86200, 0x07000006    ; 08bf8: ds_load_b32 v7, v6 offset:25088
    dd 0xbf88ff83    ; 08c00: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a0c0c84    ; 08c04: v_add_nc_u32_e32 v6, 4, v6
    dd 0x7c940a80    ; 08c08: v_cmp_eq_u32_e32 vcc_lo, 0, v5
    dd 0x8c06066a    ; 08c0c: s_or_b32 s6, vcc_lo, s6
    dd 0xbfc60000    ; 08c10: s_wait_dscnt 0x0
    dd 0xd71e0004, 0x02020907    ; 08c14: v_bcnt_u32_b32 v4, v7, v4
    dd 0x917e067e    ; 08c1c: s_and_not1_b32 exec_lo, exec_lo, s6
    dd 0xbfa6fff2    ; 08c20: s_cbranch_execnz 65522
    dd 0x8c7e067e    ; 08c24: s_or_b32 exec_lo, exec_lo, s6
    dd 0xbf870009    ; 08c28: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8c7e057e    ; 08c2c: s_or_b32 exec_lo, exec_lo, s5
    dd 0xbf8700c9    ; 08c30: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_3) | instid1(VALU_DEP_1)
    dd 0x8c7e037e    ; 08c34: s_or_b32 exec_lo, exec_lo, s3
    dd 0x300a6682    ; 08c38: v_lshlrev_b32_e32 v5, 2, v51
    dd 0x8b6a467e    ; 08c3c: s_and_b32 vcc_lo, exec_lo, s70
    dd 0xbfc60000    ; 08c40: s_wait_dscnt 0x0
    dd 0xd6350003, 0x04151903    ; 08c44: v_mad_u32 v3, v3, 12, v5
    dd 0xbf880f9f    ; 08c4c: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d86200, 0x03000003    ; 08c50: ds_load_b32 v3, v3 offset:25088
    dd 0xbfc60000    ; 08c58: s_wait_dscnt 0x0
    dd 0xd6100001, 0x04050103    ; 08c5c: v_bfe_u32 v1, v3, 0, v1
    dd 0xbf870001    ; 08c64: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd71e0001, 0x02020901    ; 08c68: v_bcnt_u32_b32 v1, v1, v4
    dd 0xbfa30007    ; 08c70: s_cbranch_vccz 7
    dd 0xbf88ff87    ; 08c74: s_wait_alu depctr_vm_vsrc(1)
    dd 0x4a0404ff, 0x00011f00    ; 08c78: v_add_nc_u32_e32 v2, 0x11f00, v2
    dd 0xbf880f9f    ; 08c80: s_wait_alu depctr_va_vdst(0)
    dd 0xd8340000, 0x00000102    ; 08c84: ds_store_b32 v2, v1
    dd 0xbfa00011    ; 08c8c: s_branch 17
    dd 0xbe850080    ; 08c90: s_mov_b32 s5, 0
    dd 0x96063d21    ; 08c94: s_mul_i32 s6, s33, s61
    dd 0x84888204    ; 08c98: s_lshl_b64 s[8:9], s[4:5], 2
    dd 0xbe8a003e    ; 08c9c: s_mov_b32 s10, s62
    dd 0xa9880832    ; 08ca0: s_add_nc_u64 s[8:9], s[50:51], s[8:9]
    dd 0xbe870005    ; 08ca4: s_mov_b32 s7, s5
    dd 0xbe8b0005    ; 08ca8: s_mov_b32 s11, s5
    dd 0x84868206    ; 08cac: s_lshl_b64 s[6:7], s[6:7], 2
    dd 0xaa8a0a22    ; 08cb0: s_mul_u64 s[10:11], s[34:35], s[10:11]
    dd 0xa9860608    ; 08cb4: s_add_nc_u64 s[6:7], s[8:9], s[6:7]
    dd 0x8488820a    ; 08cb8: s_lshl_b64 s[8:9], s[10:11], 2
    dd 0xbf870009    ; 08cbc: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xa9860806    ; 08cc0: s_add_nc_u64 s[6:7], s[6:7], s[8:9]
    dd 0xbf880f9f    ; 08cc4: s_wait_alu depctr_va_vdst(0)
    dd 0xee068006, 0x00890000, 0x00000000    ; 08cc8: global_store_b32 v0, v1, s[6:7] scale_offset scope:SCOPE_DEV
    dd 0xbfc50000    ; 08cd4: s_wait_xcnt 0x0
    dd 0x8c7e027e    ; 08cd8: s_or_b32 exec_lo, exec_lo, s2
    dd 0x81028f1a    ; 08cdc: s_add_co_i32 s2, s26, 15
    dd 0xbfc10000    ; 08ce0: s_wait_storecnt 0x0
    dd 0xbe804ec1    ; 08ce4: s_barrier_signal -1
    dd 0x86039f02    ; 08ce8: s_ashr_i32 s3, s2, 31
    dd 0xbf870499    ; 08cec: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x85039c03    ; 08cf0: s_lshr_b32 s3, s3, 28
    dd 0x81020302    ; 08cf4: s_add_co_i32 s2, s2, s3
    dd 0xbf870009    ; 08cf8: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x86028402    ; 08cfc: s_ashr_i32 s2, s2, 4
    dd 0x8b037e46    ; 08d00: s_and_b32 s3, s70, exec_lo
    dd 0xbf94ffff    ; 08d04: s_barrier_wait 0xffff
    dd 0xbfa10787    ; 08d08: s_cbranch_scc0 1927
    dd 0xbf02901a    ; 08d0c: s_cmp_gt_i32 s26, 16
    dd 0x980380c1    ; 08d10: s_cselect_b32 s3, -1, 0
    dd 0xbf870499    ; 08d14: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8b050300    ; 08d18: s_and_b32 s5, s0, s3
    dd 0xbe832005    ; 08d1c: s_and_saveexec_b32 s3, s5
    dd 0xbfa5001f    ; 08d20: s_cbranch_execz 31
    dd 0xbf88ff83    ; 08d24: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e020280    ; 08d28: v_mov_b32_e32 v1, 0
    dd 0x8705c102    ; 08d2c: s_lshl1_add_u32 s5, s2, -1
    dd 0x8106c102    ; 08d30: s_add_co_i32 s6, s2, -1
    dd 0x7e040205    ; 08d34: v_mov_b32_e32 v2, s5
    dd 0xbf880f9f    ; 08d38: s_wait_alu depctr_va_vdst(0)
    dd 0xee0fc034, 0x01180002, 0x00000001    ; 08d3c: global_atomic_inc_u32 v2, v1, v2, s[52:53] th:TH_ATOMIC_RETURN scope:SCOPE_DEV
    dd 0xbfc00000    ; 08d48: s_wait_loadcnt 0x0
    dd 0x7c9a0406    ; 08d4c: v_cmp_ne_u32_e32 vcc_lo, s6, v2
    dd 0xbfc50000    ; 08d50: s_wait_xcnt 0x0
    dd 0x8b7e6a7e    ; 08d54: s_and_b32 exec_lo, exec_lo, vcc_lo
    dd 0xbfa50011    ; 08d58: s_cbranch_execz 17
    dd 0xbf88ff83    ; 08d5c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xee050034, 0x00080001, 0x00000001    ; 08d60: global_load_b32 v1, v1, s[52:53] scope:SCOPE_DEV
    dd 0xbfc00000    ; 08d6c: s_wait_loadcnt 0x0
    dd 0x7c960202    ; 08d70: v_cmp_le_u32_e32 vcc_lo, s2, v1
    dd 0xbfa4000a    ; 08d74: s_cbranch_vccnz 10
    dd 0xbf88ff83    ; 08d78: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e020280    ; 08d7c: v_mov_b32_e32 v1, 0
    dd 0xbf830000    ; 08d80: s_sleep 0
    dd 0xbf880f9f    ; 08d84: s_wait_alu depctr_va_vdst(0)
    dd 0xee050034, 0x00080002, 0x00000001    ; 08d88: global_load_b32 v2, v1, s[52:53] scope:SCOPE_DEV
    dd 0xbfc00000    ; 08d94: s_wait_loadcnt 0x0
    dd 0x7c980402    ; 08d98: v_cmp_gt_u32_e32 vcc_lo, s2, v2
    dd 0xbfa4fff8    ; 08d9c: s_cbranch_vccnz 65528
    dd 0x8c7e037e    ; 08da0: s_or_b32 exec_lo, exec_lo, s3
    dd 0xbfc60000    ; 08da4: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 08da8: s_barrier_signal -1
    dd 0xbf94ffff    ; 08dac: s_barrier_wait 0xffff
    dd 0xbfc10000    ; 08db0: s_wait_storecnt 0x0
    dd 0xee0ac07c, 0x00040000, 0x00000000    ; 08db4: global_inv scope:SCOPE_SE
    dd 0xbfc00000    ; 08dc0: s_wait_loadcnt 0x0
    dd 0xbf02901a    ; 08dc4: s_cmp_gt_i32 s26, 16
    dd 0x980380c1    ; 08dc8: s_cselect_b32 s3, -1, 0
    dd 0xbf870499    ; 08dcc: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8b030346    ; 08dd0: s_and_b32 s3, s70, s3
    dd 0x8b050300    ; 08dd4: s_and_b32 s5, s0, s3
    dd 0xbf870009    ; 08dd8: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe832005    ; 08ddc: s_and_saveexec_b32 s3, s5
    dd 0xbfa50009    ; 08de0: s_cbranch_execz 9
    dd 0xbf88ff83    ; 08de4: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e020280    ; 08de8: v_mov_b32_e32 v1, 0
    dd 0x8702c102    ; 08dec: s_lshl1_add_u32 s2, s2, -1
    dd 0xbf870009    ; 08df0: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x7e040202    ; 08df4: v_mov_b32_e32 v2, s2
    dd 0xbf880f9f    ; 08df8: s_wait_alu depctr_va_vdst(0)
    dd 0xee0fc034, 0x01080000, 0x00000001    ; 08dfc: global_atomic_inc_u32 v1, v2, s[52:53] scope:SCOPE_DEV
    dd 0xbfc50000    ; 08e08: s_wait_xcnt 0x0
    dd 0x8c7e037e    ; 08e0c: s_or_b32 exec_lo, exec_lo, s3
    dd 0x850c843d    ; 08e10: s_lshr_b32 s12, s61, 4
    dd 0x81028721    ; 08e14: s_add_co_i32 s2, s33, 7
    dd 0xbe850080    ; 08e18: s_mov_b32 s5, 0
    dd 0x960d210c    ; 08e1c: s_mul_i32 s13, s12, s33
    dd 0x8b0eff02, 0x000001f8    ; 08e20: s_and_b32 s14, s2, 0x1f8
    dd 0x84888204    ; 08e28: s_lshl_b64 s[8:9], s[4:5], 2
    dd 0x960e0c0e    ; 08e2c: s_mul_i32 s14, s14, s12
    dd 0xa98a0832    ; 08e30: s_add_nc_u64 s[10:11], s[50:51], s[8:9]
    dd 0xbf08ff0e, 0x00000100    ; 08e34: s_cmp_gt_u32 s14, 0x100
    dd 0xbfa10222    ; 08e3c: s_cbranch_scc0 546
    dd 0xbf08ff0e, 0x00000200    ; 08e40: s_cmp_gt_u32 s14, 0x200
    dd 0xbfa10221    ; 08e48: s_cbranch_scc0 545
    dd 0xbe8200c1    ; 08e4c: s_mov_b32 s2, -1
    dd 0xbf08ff0e, 0x00000300    ; 08e50: s_cmp_gt_u32 s14, 0x300
    dd 0xbfa1009d    ; 08e58: s_cbranch_scc0 157
    dd 0xbe8f007e    ; 08e5c: s_mov_b32 s15, exec_lo
    dd 0x7d98000e    ; 08e60: v_cmpx_gt_u32_e32 s14, v0
    dd 0xbfa50098    ; 08e64: s_cbranch_execz 152
    dd 0xbe82650c    ; 08e68: s_cvt_f32_u32 s2, s12
    dd 0x81900c80    ; 08e6c: s_sub_co_i32 s16, 0, s12
    dd 0x8403850c    ; 08e70: s_lshl_b32 s3, s12, 5
    dd 0xbf8702d9    ; 08e74: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_4) | instid1(TRANS32_DEP_1)
    dd 0xd6840002, 0x02010002    ; 08e78: v_s_rcp_f32 s2, s2
    dd 0x819103ff, 0x00000300    ; 08e80: s_sub_co_i32 s17, 0x300, s3
    dd 0xbf88ff83    ; 08e88: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf451082, 0x00000085, 0x06000001    ; 08e8c: v_dual_lshlrev_b32 v1, 2, v0 :: v_dual_lshlrev_b32 v6, 5, v0
    dd 0xcf208080, 0x00000100, 0x07000003    ; 08e98: v_dual_mov_b32 v3, 0 :: v_dual_mov_b32 v7, v0
    dd 0xa202ff02, 0x4f7ffffe    ; 08ea4: s_mul_f32 s2, s2, 0x4f7ffffe
    dd 0xbf87059b    ; 08eac: s_delay_alu instid0(SALU_CYCLE_3) | instskip(NEXT) | instid1(SALU_CYCLE_3)
    dd 0xbe826702    ; 08eb0: s_cvt_u32_f32 s2, s2
    dd 0x96030210    ; 08eb4: s_mul_i32 s3, s16, s2
    dd 0xbf870499    ; 08eb8: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x96830302    ; 08ebc: s_mul_hi_u32 s3, s2, s3
    dd 0x81040302    ; 08ec0: s_add_co_i32 s4, s2, s3
    dd 0xbf870009    ; 08ec4: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xd6fa0004, 0x02000900    ; 08ec8: v_mad_nc_u64_u32 v[4:5], v0, s4, 0
    dd 0x84868804    ; 08ed0: s_lshl_b64 s[6:7], s[4:5], 8
    dd 0xbf88ff83    ; 08ed4: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf8701c1    ; 08ed8: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_3)
    dd 0xd635000c, 0x041e0a10    ; 08edc: v_mad_u32 v12, s16, v5, v7
    dd 0x7e046f05    ; 08ee4: v_not_b32_e32 v2, v5
    dd 0x7c980e0d    ; 08ee8: v_cmp_gt_u32_e32 vcc_lo, s13, v7
    dd 0x4a140a81    ; 08eec: v_add_nc_u32_e32 v10, 1, v5
    dd 0xd635000d, 0x041e040c    ; 08ef0: v_mad_u32 v13, s12, v2, v7
    dd 0xca600280, 0x02060eff, 0x00000100    ; 08ef8: v_dual_cndmask_b32 v2, 0, v1 :: v_dual_add_nc_u32 v7, 0x100, v7
    dd 0x4a0202ff, 0x00000400    ; 08f04: v_add_nc_u32_e32 v1, 0x400, v1
    dd 0xd44b0002, 0x0202180c    ; 08f0c: v_cmp_le_u32_e64 s2, s12, v12
    dd 0xbf870213    ; 08f14: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd6520008, 0x00290502    ; 08f18: v_lshl_add_u64 v[8:9], v[2:3], 2, s[10:11]
    dd 0xd44b0003, 0x02020e0e    ; 08f20: v_cmp_le_u32_e64 s3, s14, v7
    dd 0xbf870003    ; 08f28: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd5010002, 0x000a1505    ; 08f2c: v_cndmask_b32_e64 v2, v5, v10, s2
    dd 0x50080806    ; 08f34: v_add_nc_u64_e32 v[4:5], s[6:7], v[4:5]
    dd 0xbf880f9f    ; 08f38: s_wait_alu depctr_va_vdst(0)
    dd 0xee05c07c, 0x00000008, 0x00000008    ; 08f3c: global_load_b128 v[8:11], v[8:9], off
    dd 0xd501000c, 0x000a1b0c    ; 08f48: v_cndmask_b32_e64 v12, v12, v13, s2
    dd 0x8c050503    ; 08f50: s_or_b32 s5, s3, s5
    dd 0x4a1a0481    ; 08f54: v_add_nc_u32_e32 v13, 1, v2
    dd 0xbf870092    ; 08f58: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd44b0002, 0x0202180c    ; 08f5c: v_cmp_le_u32_e64 s2, s12, v12
    dd 0xd5010002, 0x000a1b02    ; 08f64: v_cndmask_b32_e64 v2, v2, v13, s2
    dd 0xbf870001    ; 08f6c: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd6350002, 0x041a0411    ; 08f70: v_mad_u32 v2, s17, v2, v6
    dd 0xbe8200ff, 0x00002000    ; 08f78: s_mov_b32 s2, 0x2000
    dd 0xbfc00000    ; 08f80: s_wait_loadcnt 0x0
    dd 0xbfc50000    ; 08f84: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 08f88: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf409002, 0x00060080, 0x086a0806    ; 08f8c: v_dual_add_nc_u32 v6, s2, v6 :: v_dual_cndmask_b32 v8, 0, v8, vcc_lo
    dd 0xca521280, 0x090a1480    ; 08f98: v_dual_cndmask_b32 v9, 0, v9 :: v_dual_cndmask_b32 v10, 0, v10
    dd 0xbf870002    ; 08fa0: s_delay_alu instid0(VALU_DEP_2)
    dd 0xca6a1680, 0x0b0c1088    ; 08fa4: v_dual_cndmask_b32 v11, 0, v11 :: v_dual_lshrrev_b32 v12, 8, v8
    dd 0xcf455088, 0x00080090, 0x0f00080d    ; 08fac: v_dual_lshlrev_b32 v13, 8, v8 :: v_dual_lshrrev_b32 v15, 16, v8
    dd 0xbe8200ff, 0x000000ff    ; 08fb8: s_mov_b32 s2, 0xff
    dd 0xbf870483    ; 08fc0: s_delay_alu instid0(VALU_DEP_3) | instid1(SALU_CYCLE_1)
    dd 0xcf552088, 0x00090002, 0x0840080e    ; 08fc4: v_dual_lshrrev_b32 v14, 8, v9 :: v_dual_bitop2_b32 v8, s2, v8 bitop3:0x40
    dd 0xcf455088, 0x00090090, 0x11000910    ; 08fd0: v_dual_lshlrev_b32 v16, 8, v9 :: v_dual_lshrrev_b32 v17, 16, v9
    dd 0xbe8200ff, 0x000000ff    ; 08fdc: s_mov_b32 s2, 0xff
    dd 0xbf8704b9    ; 08fe4: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf552088, 0x000a0002, 0x09400912    ; 08fe8: v_dual_lshrrev_b32 v18, 8, v10 :: v_dual_bitop2_b32 v9, s2, v9 bitop3:0x40
    dd 0xcf455088, 0x000a0090, 0x14000a13    ; 08ff4: v_dual_lshlrev_b32 v19, 8, v10 :: v_dual_lshrrev_b32 v20, 16, v10
    dd 0xbe8200ff, 0x000000ff    ; 09000: s_mov_b32 s2, 0xff
    dd 0xcf552088, 0x000b0002, 0x15400a16    ; 09008: v_dual_lshrrev_b32 v22, 8, v11 :: v_dual_bitop2_b32 v21, s2, v10 bitop3:0x40
    dd 0xcf455088, 0x000b0090, 0x18000b17    ; 09014: v_dual_lshlrev_b32 v23, 8, v11 :: v_dual_lshrrev_b32 v24, 16, v11
    dd 0x361616ff, 0x000000ff    ; 09020: v_and_b32_e32 v11, 0xff, v11
    dd 0x363218ff, 0x00ff0000    ; 09028: v_and_b32_e32 v25, 0xff0000, v12
    dd 0xd6570008, 0x0421ff0d, 0x00ff0000    ; 09030: v_and_or_b32 v8, v13, 0xff0000, v8
    dd 0x361a1cff, 0x00ff0000    ; 0903c: v_and_b32_e32 v13, 0xff0000, v14
    dd 0xd657000a, 0x0425ff10, 0x00ff0000    ; 09044: v_and_or_b32 v10, v16, 0xff0000, v9
    dd 0x362024ff, 0x00ff0000    ; 09050: v_and_b32_e32 v16, 0xff0000, v18
    dd 0xd657000c, 0x0455ff13, 0x00ff0000    ; 09058: v_and_or_b32 v12, v19, 0xff0000, v21
    dd 0x36242cff, 0x00ff0000    ; 09064: v_and_b32_e32 v18, 0xff0000, v22
    dd 0xd657000e, 0x042dff17, 0x00ff0000    ; 0906c: v_and_or_b32 v14, v23, 0xff0000, v11
    dd 0xd6570009, 0x0465ff0f, 0x000000ff    ; 09078: v_and_or_b32 v9, v15, 0xff, v25
    dd 0xd657000b, 0x0435ff11, 0x000000ff    ; 09084: v_and_or_b32 v11, v17, 0xff, v13
    dd 0xd657000d, 0x0441ff14, 0x000000ff    ; 09090: v_and_or_b32 v13, v20, 0xff, v16
    dd 0xd657000f, 0x0449ff18, 0x000000ff    ; 0909c: v_and_or_b32 v15, v24, 0xff, v18
    dd 0xbf882f9f    ; 090a8: s_wait_alu depctr_va_vdst(2)
    dd 0xdb7c7400, 0x00000802    ; 090ac: ds_store_b128 v2, v[8:11] offset:29696
    dd 0xbf880f9f    ; 090b4: s_wait_alu depctr_va_vdst(0)
    dd 0xdb7c7410, 0x00000c02    ; 090b8: ds_store_b128 v2, v[12:15] offset:29712
    dd 0x917e057e    ; 090c0: s_and_not1_b32 exec_lo, exec_lo, s5
    dd 0xbfa6ff83    ; 090c4: s_cbranch_execnz 65411
    dd 0x8c7e0f7e    ; 090c8: s_or_b32 exec_lo, exec_lo, s15
    dd 0xbe820080    ; 090cc: s_mov_b32 s2, 0
    dd 0xbe860080    ; 090d0: s_mov_b32 s6, 0
    dd 0x8b027e02    ; 090d4: s_and_b32 s2, s2, exec_lo
    dd 0xbfa1017f    ; 090d8: s_cbranch_scc0 383
    dd 0xbf88ff83    ; 090dc: s_wait_alu depctr_vm_vsrc(0)
    dd 0x380200ff, 0x00000100    ; 090e0: v_or_b32_e32 v1, 0x100, v0
    dd 0x380e00ff, 0x00000200    ; 090e8: v_or_b32_e32 v7, 0x200, v0
    dd 0xd44c0002, 0x0202000d    ; 090f0: v_cmp_gt_u32_e64 s2, s13, v0
    dd 0x30040082    ; 090f8: v_lshlrev_b32_e32 v2, 2, v0
    dd 0xbe850080    ; 090fc: s_mov_b32 s5, 0
    dd 0xd44c0003, 0x0202020e    ; 09100: v_cmp_gt_u32_e64 s3, s14, v1
    dd 0x7c980e0d    ; 09108: v_cmp_gt_u32_e32 vcc_lo, s13, v7
    dd 0xbf8700b3    ; 0910c: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(VALU_DEP_1)
    dd 0xcf449082, 0x00070080, 0x02020203    ; 09110: v_dual_lshlrev_b32 v3, 2, v7 :: v_dual_cndmask_b32 v2, 0, v2, s2
    dd 0xbe84650c    ; 0911c: s_cvt_f32_u32 s4, s12
    dd 0x81870c80    ; 09120: s_sub_co_i32 s7, 0, s12
    dd 0x02060680    ; 09124: v_cndmask_b32_e32 v3, 0, v3, vcc_lo
    dd 0xbf870099    ; 09128: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6840004, 0x02010004    ; 0912c: v_s_rcp_f32 s4, s4
    dd 0xcf451082, 0x00020082, 0x03000302    ; 09134: v_dual_lshlrev_b32 v2, 2, v2 :: v_dual_lshlrev_b32 v3, 2, v3
    dd 0xbf880f9f    ; 09140: s_wait_alu depctr_va_vdst(0)
    dd 0xee05c00a, 0x00000008, 0x00000002    ; 09144: global_load_b128 v[8:11], v2, s[10:11]
    dd 0xa204ff04, 0x4f7ffffe    ; 09150: s_mul_f32 s4, s4, 0x4f7ffffe
    dd 0xbf88ff83    ; 09158: s_wait_alu depctr_vm_vsrc(0)
    dd 0xee05c00a, 0x00000002, 0x00000003    ; 0915c: global_load_b128 v[2:5], v3, s[10:11]
    dd 0xbe846704    ; 09168: s_cvt_u32_f32 s4, s4
    dd 0xbf87049b    ; 0916c: s_delay_alu instid0(SALU_CYCLE_3) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x96070407    ; 09170: s_mul_i32 s7, s7, s4
    dd 0x96870704    ; 09174: s_mul_hi_u32 s7, s4, s7
    dd 0xbf870499    ; 09178: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x81070704    ; 0917c: s_add_co_i32 s7, s4, s7
    dd 0xd72d0006, 0x02000f00    ; 09180: v_mul_hi_u32 v6, v0, s7
    dd 0xbf870091    ; 09188: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd72c000c, 0x02001906    ; 0918c: v_mul_lo_u32 v12, v6, s12
    dd 0xcf414081, 0x00060100, 0x0c000c0d    ; 09194: v_dual_add_nc_u32 v13, 1, v6 :: v_dual_sub_nc_u32 v12, v0, v12
    dd 0xbf8700a1    ; 091a0: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd44b0004, 0x0202180c    ; 091a4: v_cmp_le_u32_e64 s4, s12, v12
    dd 0x4e1c180c    ; 091ac: v_subrev_nc_u32_e32 v14, s12, v12
    dd 0xcf249106, 0x040d010c, 0x0c040e06    ; 091b0: v_dual_cndmask_b32 v6, v6, v13, s4 :: v_dual_cndmask_b32 v12, v12, v14, s4
    dd 0xbf870111    ; 091bc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x4a1a0c81    ; 091c0: v_add_nc_u32_e32 v13, 1, v6
    dd 0xd44b0004, 0x0202180c    ; 091c4: v_cmp_le_u32_e64 s4, s12, v12
    dd 0xbf870091    ; 091cc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010006, 0x00121b06    ; 091d0: v_cndmask_b32_e64 v6, v6, v13, s4
    dd 0xd72c000c, 0x02001906    ; 091d8: v_mul_lo_u32 v12, v6, s12
    dd 0xbf870091    ; 091e0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4c181900    ; 091e4: v_sub_nc_u32_e32 v12, v0, v12
    dd 0x30181885    ; 091e8: v_lshlrev_b32_e32 v12, 5, v12
    dd 0xbf870141    ; 091ec: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_2)
    dd 0xd60b0006, 0x0431ff06, 0x00000300    ; 091f0: v_mad_u32_u24 v6, v6, 0x300, v12
    dd 0xbfc00001    ; 091fc: s_wait_loadcnt 0x1
    dd 0xcf249080, 0x02080080, 0x09020908    ; 09200: v_dual_cndmask_b32 v8, 0, v8, s2 :: v_dual_cndmask_b32 v9, 0, v9, s2
    dd 0xcf249080, 0x020a0080, 0x0b020b0a    ; 0920c: v_dual_cndmask_b32 v10, 0, v10, s2 :: v_dual_cndmask_b32 v11, 0, v11, s2
    dd 0xcf551088, 0x00080088, 0x0d00080c    ; 09218: v_dual_lshrrev_b32 v12, 8, v8 :: v_dual_lshlrev_b32 v13, 8, v8
    dd 0xbe8200ff, 0x000000ff    ; 09224: s_mov_b32 s2, 0xff
    dd 0xbf8704b9    ; 0922c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf552090, 0x00080002, 0x0840080f    ; 09230: v_dual_lshrrev_b32 v15, 16, v8 :: v_dual_bitop2_b32 v8, s2, v8 bitop3:0x40
    dd 0xcf551088, 0x00090088, 0x1000090e    ; 0923c: v_dual_lshrrev_b32 v14, 8, v9 :: v_dual_lshlrev_b32 v16, 8, v9
    dd 0xbe8200ff, 0x000000ff    ; 09248: s_mov_b32 s2, 0xff
    dd 0xcf552090, 0x00090002, 0x09400911    ; 09250: v_dual_lshrrev_b32 v17, 16, v9 :: v_dual_bitop2_b32 v9, s2, v9 bitop3:0x40
    dd 0xcf551088, 0x000a0088, 0x13000a12    ; 0925c: v_dual_lshrrev_b32 v18, 8, v10 :: v_dual_lshlrev_b32 v19, 8, v10
    dd 0xbe8200ff, 0x000000ff    ; 09268: s_mov_b32 s2, 0xff
    dd 0xbf8704b9    ; 09270: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf552090, 0x000a0002, 0x15400a14    ; 09274: v_dual_lshrrev_b32 v20, 16, v10 :: v_dual_bitop2_b32 v21, s2, v10 bitop3:0x40
    dd 0xcf551088, 0x000b0088, 0x17000b16    ; 09280: v_dual_lshrrev_b32 v22, 8, v11 :: v_dual_lshlrev_b32 v23, 8, v11
    dd 0xbe8200ff, 0x000000ff    ; 0928c: s_mov_b32 s2, 0xff
    dd 0xcf552090, 0x000b0002, 0x0b400b18    ; 09294: v_dual_lshrrev_b32 v24, 16, v11 :: v_dual_bitop2_b32 v11, s2, v11 bitop3:0x40
    dd 0x363218ff, 0x00ff0000    ; 092a0: v_and_b32_e32 v25, 0xff0000, v12
    dd 0xd6570008, 0x0421ff0d, 0x00ff0000    ; 092a8: v_and_or_b32 v8, v13, 0xff0000, v8
    dd 0x361a1cff, 0x00ff0000    ; 092b4: v_and_b32_e32 v13, 0xff0000, v14
    dd 0xd657000a, 0x0425ff10, 0x00ff0000    ; 092bc: v_and_or_b32 v10, v16, 0xff0000, v9
    dd 0x362024ff, 0x00ff0000    ; 092c8: v_and_b32_e32 v16, 0xff0000, v18
    dd 0xd657000c, 0x0455ff13, 0x00ff0000    ; 092d0: v_and_or_b32 v12, v19, 0xff0000, v21
    dd 0x36242cff, 0x00ff0000    ; 092dc: v_and_b32_e32 v18, 0xff0000, v22
    dd 0xd657000e, 0x042dff17, 0x00ff0000    ; 092e4: v_and_or_b32 v14, v23, 0xff0000, v11
    dd 0xd6570009, 0x0465ff0f, 0x000000ff    ; 092f0: v_and_or_b32 v9, v15, 0xff, v25
    dd 0xd657000b, 0x0435ff11, 0x000000ff    ; 092fc: v_and_or_b32 v11, v17, 0xff, v13
    dd 0xd657000d, 0x0441ff14, 0x000000ff    ; 09308: v_and_or_b32 v13, v20, 0xff, v16
    dd 0xd657000f, 0x0449ff18, 0x000000ff    ; 09314: v_and_or_b32 v15, v24, 0xff, v18
    dd 0xbf882f9f    ; 09320: s_wait_alu depctr_va_vdst(2)
    dd 0xdb7c7400, 0x00000806    ; 09324: ds_store_b128 v6, v[8:11] offset:29696
    dd 0xbf880f9f    ; 0932c: s_wait_alu depctr_va_vdst(0)
    dd 0xdb7c7410, 0x00000c06    ; 09330: ds_store_b128 v6, v[12:15] offset:29712
    dd 0xbfc50000    ; 09338: s_wait_xcnt 0x0
    dd 0xbe842003    ; 0933c: s_and_saveexec_b32 s4, s3
    dd 0xbfa5007c    ; 09340: s_cbranch_execz 124
    dd 0xbf88ff83    ; 09344: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd72d0006, 0x02000f01    ; 09348: v_mul_hi_u32 v6, v1, s7
    dd 0xd44c0002, 0x0202020d    ; 09350: v_cmp_gt_u32_e64 s2, s13, v1
    dd 0x30100282    ; 09358: v_lshlrev_b32_e32 v8, 2, v1
    dd 0xbf870211    ; 0935c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd5010008, 0x000a1080    ; 09360: v_cndmask_b32_e64 v8, 0, v8, s2
    dd 0xd72c0009, 0x02001906    ; 09368: v_mul_lo_u32 v9, v6, s12
    dd 0xbf870112    ; 09370: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcf411081, 0x00060082, 0x0800080c    ; 09374: v_dual_add_nc_u32 v12, 1, v6 :: v_dual_lshlrev_b32 v8, 2, v8
    dd 0x4c1a1301    ; 09380: v_sub_nc_u32_e32 v13, v1, v9
    dd 0xbf880f9f    ; 09384: s_wait_alu depctr_va_vdst(0)
    dd 0xee05c00a, 0x00000008, 0x00000008    ; 09388: global_load_b128 v[8:11], v8, s[10:11]
    dd 0xd44b0003, 0x02021a0c    ; 09394: v_cmp_le_u32_e64 s3, s12, v13
    dd 0x4e1c1a0c    ; 0939c: v_subrev_nc_u32_e32 v14, s12, v13
    dd 0xbf870091    ; 093a0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf249106, 0x030c010d, 0x0c030e06    ; 093a4: v_dual_cndmask_b32 v6, v6, v12, s3 :: v_dual_cndmask_b32 v12, v13, v14, s3
    dd 0x4a1a0c81    ; 093b0: v_add_nc_u32_e32 v13, 1, v6
    dd 0xbf870092    ; 093b4: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd44b0003, 0x0202180c    ; 093b8: v_cmp_le_u32_e64 s3, s12, v12
    dd 0xd5010006, 0x000e1b06    ; 093c0: v_cndmask_b32_e64 v6, v6, v13, s3
    dd 0xbf870091    ; 093c8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd72c000c, 0x02001906    ; 093cc: v_mul_lo_u32 v12, v6, s12
    dd 0x4c021901    ; 093d4: v_sub_nc_u32_e32 v1, v1, v12
    dd 0xbf870091    ; 093d8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x30020285    ; 093dc: v_lshlrev_b32_e32 v1, 5, v1
    dd 0xd60b0001, 0x0405ff06, 0x00000300    ; 093e0: v_mad_u32_u24 v1, v6, 0x300, v1
    dd 0xbfc00000    ; 093ec: s_wait_loadcnt 0x0
    dd 0xbfc50000    ; 093f0: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 093f4: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf249080, 0x02080080, 0x08020906    ; 093f8: v_dual_cndmask_b32 v6, 0, v8, s2 :: v_dual_cndmask_b32 v8, 0, v9, s2
    dd 0xcf249080, 0x020a0080, 0x0a020b09    ; 09404: v_dual_cndmask_b32 v9, 0, v10, s2 :: v_dual_cndmask_b32 v10, 0, v11, s2
    dd 0xbf8704a2    ; 09410: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf551088, 0x00060088, 0x0c00060b    ; 09414: v_dual_lshrrev_b32 v11, 8, v6 :: v_dual_lshlrev_b32 v12, 8, v6
    dd 0xbe8200ff, 0x000000ff    ; 09420: s_mov_b32 s2, 0xff
    dd 0xcf552090, 0x00060002, 0x0640060d    ; 09428: v_dual_lshrrev_b32 v13, 16, v6 :: v_dual_bitop2_b32 v6, s2, v6 bitop3:0x40
    dd 0xcf551088, 0x00080088, 0x0f00080e    ; 09434: v_dual_lshrrev_b32 v14, 8, v8 :: v_dual_lshlrev_b32 v15, 8, v8
    dd 0xbe8200ff, 0x000000ff    ; 09440: s_mov_b32 s2, 0xff
    dd 0xbf8704b9    ; 09448: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf552090, 0x00080002, 0x11400810    ; 0944c: v_dual_lshrrev_b32 v16, 16, v8 :: v_dual_bitop2_b32 v17, s2, v8 bitop3:0x40
    dd 0xcf551088, 0x00090088, 0x13000912    ; 09458: v_dual_lshrrev_b32 v18, 8, v9 :: v_dual_lshlrev_b32 v19, 8, v9
    dd 0xbe8200ff, 0x000000ff    ; 09464: s_mov_b32 s2, 0xff
    dd 0xcf552090, 0x00090002, 0x09400914    ; 0946c: v_dual_lshrrev_b32 v20, 16, v9 :: v_dual_bitop2_b32 v9, s2, v9 bitop3:0x40
    dd 0xcf551088, 0x000a0088, 0x16000a15    ; 09478: v_dual_lshrrev_b32 v21, 8, v10 :: v_dual_lshlrev_b32 v22, 8, v10
    dd 0xbe8200ff, 0x000000ff    ; 09484: s_mov_b32 s2, 0xff
    dd 0xbf870009    ; 0948c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf552090, 0x000a0002, 0x18400a17    ; 09490: v_dual_lshrrev_b32 v23, 16, v10 :: v_dual_bitop2_b32 v24, s2, v10 bitop3:0x40
    dd 0x361616ff, 0x00ff0000    ; 0949c: v_and_b32_e32 v11, 0xff0000, v11
    dd 0xd6570008, 0x0419ff0c, 0x00ff0000    ; 094a4: v_and_or_b32 v8, v12, 0xff0000, v6
    dd 0x360c1cff, 0x00ff0000    ; 094b0: v_and_b32_e32 v6, 0xff0000, v14
    dd 0xd657000a, 0x0445ff0f, 0x00ff0000    ; 094b8: v_and_or_b32 v10, v15, 0xff0000, v17
    dd 0x361e24ff, 0x00ff0000    ; 094c4: v_and_b32_e32 v15, 0xff0000, v18
    dd 0xd657000c, 0x0425ff13, 0x00ff0000    ; 094cc: v_and_or_b32 v12, v19, 0xff0000, v9
    dd 0x36222aff, 0x00ff0000    ; 094d8: v_and_b32_e32 v17, 0xff0000, v21
    dd 0xd657000e, 0x0461ff16, 0x00ff0000    ; 094e0: v_and_or_b32 v14, v22, 0xff0000, v24
    dd 0xd6570009, 0x042dff0d, 0x000000ff    ; 094ec: v_and_or_b32 v9, v13, 0xff, v11
    dd 0xd657000b, 0x0419ff10, 0x000000ff    ; 094f8: v_and_or_b32 v11, v16, 0xff, v6
    dd 0xd657000d, 0x043dff14, 0x000000ff    ; 09504: v_and_or_b32 v13, v20, 0xff, v15
    dd 0xd657000f, 0x0445ff17, 0x000000ff    ; 09510: v_and_or_b32 v15, v23, 0xff, v17
    dd 0xbf882f9f    ; 0951c: s_wait_alu depctr_va_vdst(2)
    dd 0xdb7c7400, 0x00000801    ; 09520: ds_store_b128 v1, v[8:11] offset:29696
    dd 0xbf880f9f    ; 09528: s_wait_alu depctr_va_vdst(0)
    dd 0xdb7c7410, 0x00000c01    ; 0952c: ds_store_b128 v1, v[12:15] offset:29712
    dd 0x8c7e047e    ; 09534: s_or_b32 exec_lo, exec_lo, s4
    dd 0xd44c0002, 0x02020e0e    ; 09538: v_cmp_gt_u32_e64 s2, s14, v7
    dd 0xbe832002    ; 09540: s_and_saveexec_b32 s3, s2
    dd 0xbf870009    ; 09544: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8d02037e    ; 09548: s_xor_b32 s2, exec_lo, s3
    dd 0xbfa5005c    ; 0954c: s_cbranch_execz 92
    dd 0xbe85007e    ; 09550: s_mov_b32 s5, exec_lo
    dd 0xbf88ff83    ; 09554: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd72d0006, 0x02000f07    ; 09558: v_mul_hi_u32 v6, v7, s7
    dd 0xbfc00000    ; 09560: s_wait_loadcnt 0x0
    dd 0xca520480, 0x02020680    ; 09564: v_dual_cndmask_b32 v2, 0, v2 :: v_dual_cndmask_b32 v3, 0, v3
    dd 0xca520880, 0x04000a80    ; 0956c: v_dual_cndmask_b32 v4, 0, v4 :: v_dual_cndmask_b32 v1, 0, v5
    dd 0xbf870212    ; 09574: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xcf551088, 0x00020088, 0x08000205    ; 09578: v_dual_lshrrev_b32 v5, 8, v2 :: v_dual_lshlrev_b32 v8, 8, v2
    dd 0xd72c0009, 0x02001906    ; 09584: v_mul_lo_u32 v9, v6, s12
    dd 0xbe8300ff, 0x000000ff    ; 0958c: s_mov_b32 s3, 0xff
    dd 0xbf8704b9    ; 09594: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf552090, 0x00020003, 0x0240020a    ; 09598: v_dual_lshrrev_b32 v10, 16, v2 :: v_dual_bitop2_b32 v2, s3, v2 bitop3:0x40
    dd 0xcf551088, 0x00030088, 0x0c00030b    ; 095a4: v_dual_lshrrev_b32 v11, 8, v3 :: v_dual_lshlrev_b32 v12, 8, v3
    dd 0xbe8300ff, 0x000000ff    ; 095b0: s_mov_b32 s3, 0xff
    dd 0xcf552090, 0x00030003, 0x0340030d    ; 095b8: v_dual_lshrrev_b32 v13, 16, v3 :: v_dual_bitop2_b32 v3, s3, v3 bitop3:0x40
    dd 0xcf551088, 0x00040088, 0x0f00040e    ; 095c4: v_dual_lshrrev_b32 v14, 8, v4 :: v_dual_lshlrev_b32 v15, 8, v4
    dd 0xbe8300ff, 0x000000ff    ; 095d0: s_mov_b32 s3, 0xff
    dd 0xbf8704a9    ; 095d8: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf552090, 0x00040003, 0x11400410    ; 095dc: v_dual_lshrrev_b32 v16, 16, v4 :: v_dual_bitop2_b32 v17, s3, v4 bitop3:0x40
    dd 0xbe8300ff, 0x00ff0000    ; 095e8: s_mov_b32 s3, 0xff0000
    dd 0xcf412081, 0x00060003, 0x05400512    ; 095f0: v_dual_add_nc_u32 v18, 1, v6 :: v_dual_bitop2_b32 v5, s3, v5 bitop3:0x40
    dd 0xd6570002, 0x0409ff08, 0x00ff0000    ; 095fc: v_and_or_b32 v2, v8, 0xff0000, v2
    dd 0x361616ff, 0x00ff0000    ; 09608: v_and_b32_e32 v11, 0xff0000, v11
    dd 0xd6570004, 0x040dff0c, 0x00ff0000    ; 09610: v_and_or_b32 v4, v12, 0xff0000, v3
    dd 0x36181cff, 0x00ff0000    ; 0961c: v_and_b32_e32 v12, 0xff0000, v14
    dd 0xd6570008, 0x0445ff0f, 0x00ff0000    ; 09624: v_and_or_b32 v8, v15, 0xff0000, v17
    dd 0xd6570003, 0x0415ff0a, 0x000000ff    ; 09630: v_and_or_b32 v3, v10, 0xff, v5
    dd 0xd6570005, 0x042dff0d, 0x000000ff    ; 0963c: v_and_or_b32 v5, v13, 0xff, v11
    dd 0x4c141307    ; 09648: v_sub_nc_u32_e32 v10, v7, v9
    dd 0xd6570009, 0x0431ff10, 0x000000ff    ; 0964c: v_and_or_b32 v9, v16, 0xff, v12
    dd 0xbf8700b2    ; 09658: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(VALU_DEP_1)
    dd 0x7c96140c    ; 0965c: v_cmp_le_u32_e32 vcc_lo, s12, v10
    dd 0x4e16140c    ; 09660: v_subrev_nc_u32_e32 v11, s12, v10
    dd 0x020c2506    ; 09664: v_cndmask_b32_e32 v6, v6, v18, vcc_lo
    dd 0xca60170a, 0x0a0a0c81    ; 09668: v_dual_cndmask_b32 v10, v10, v11 :: v_dual_add_nc_u32 v11, 1, v6
    dd 0xbf870111    ; 09670: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x7c96140c    ; 09674: v_cmp_le_u32_e32 vcc_lo, s12, v10
    dd 0x020c1706    ; 09678: v_cndmask_b32_e32 v6, v6, v11, vcc_lo
    dd 0xbf870091    ; 0967c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd72c000a, 0x02001906    ; 09680: v_mul_lo_u32 v10, v6, s12
    dd 0x4c0e1507    ; 09688: v_sub_nc_u32_e32 v7, v7, v10
    dd 0xbf870091    ; 0968c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x300e0e85    ; 09690: v_lshlrev_b32_e32 v7, 5, v7
    dd 0xd60b0006, 0x041dff06, 0x00000300    ; 09694: v_mad_u32_u24 v6, v6, 0x300, v7
    dd 0xbf880f9f    ; 096a0: s_wait_alu depctr_va_vdst(0)
    dd 0xdb7c7400, 0x00000206    ; 096a4: ds_store_b128 v6, v[2:5] offset:29696
    dd 0xd9347410, 0x00000806    ; 096ac: ds_store_b64 v6, v[8:9] offset:29712
    dd 0xbf88ff83    ; 096b4: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a0c0cff, 0x00007400    ; 096b8: v_add_nc_u32_e32 v6, 0x7400, v6
    dd 0x8c7e027e    ; 096c0: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbfa00005    ; 096c4: s_branch 5
    dd 0xbe8200c1    ; 096c8: s_mov_b32 s2, -1
    dd 0xbfa00109    ; 096cc: s_branch 265
    dd 0xbe8600c1    ; 096d0: s_mov_b32 s6, -1
    dd 0xbfa00001    ; 096d4: s_branch 1
    dd 0xbe850080    ; 096d8: s_mov_b32 s5, 0
    dd 0x8b6a067e    ; 096dc: s_and_b32 vcc_lo, exec_lo, s6
    dd 0xbfa30103    ; 096e0: s_cbranch_vccz 259
    dd 0xbfc00000    ; 096e4: s_wait_loadcnt 0x0
    dd 0xbf88ff83    ; 096e8: s_wait_alu depctr_vm_vsrc(0)
    dd 0x380400ff, 0x00000100    ; 096ec: v_or_b32_e32 v2, 0x100, v0
    dd 0x7c98000d    ; 096f4: v_cmp_gt_u32_e32 vcc_lo, s13, v0
    dd 0x30060082    ; 096f8: v_lshlrev_b32_e32 v3, 2, v0
    dd 0xbe86650c    ; 096fc: s_cvt_f32_u32 s6, s12
    dd 0x81840c80    ; 09700: s_sub_co_i32 s4, 0, s12
    dd 0xd44c0002, 0x0202040e    ; 09704: v_cmp_gt_u32_e64 s2, s14, v2
    dd 0xbf8700a9    ; 0970c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd6840003, 0x02010006    ; 09710: v_s_rcp_f32 s3, s6
    dd 0x02060680    ; 09718: v_cndmask_b32_e32 v3, 0, v3, vcc_lo
    dd 0x30060682    ; 0971c: v_lshlrev_b32_e32 v3, 2, v3
    dd 0xbf8705c5    ; 09720: s_delay_alu instid0(TRANS32_DEP_1) | instskip(SKIP_3) | instid1(SALU_CYCLE_3)
    dd 0xa203ff03, 0x4f7ffffe    ; 09724: s_mul_f32 s3, s3, 0x4f7ffffe
    dd 0xbf880f9f    ; 0972c: s_wait_alu depctr_va_vdst(0)
    dd 0xee05c00a, 0x00000008, 0x00000003    ; 09730: global_load_b128 v[8:11], v3, s[10:11]
    dd 0xbe836703    ; 0973c: s_cvt_u32_f32 s3, s3
    dd 0x96070304    ; 09740: s_mul_i32 s7, s4, s3
    dd 0xbf870499    ; 09744: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x96870703    ; 09748: s_mul_hi_u32 s7, s3, s7
    dd 0x81030703    ; 0974c: s_add_co_i32 s3, s3, s7
    dd 0xbfc50000    ; 09750: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 09754: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd72d0003, 0x02000700    ; 09758: v_mul_hi_u32 v3, v0, s3
    dd 0xbf870091    ; 09760: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd72c0004, 0x02001903    ; 09764: v_mul_lo_u32 v4, v3, s12
    dd 0xcf414081, 0x00030100, 0x04000405    ; 0976c: v_dual_add_nc_u32 v5, 1, v3 :: v_dual_sub_nc_u32 v4, v0, v4
    dd 0xbf8700a1    ; 09778: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd44b0003, 0x0202080c    ; 0977c: v_cmp_le_u32_e64 s3, s12, v4
    dd 0x4e0e080c    ; 09784: v_subrev_nc_u32_e32 v7, s12, v4
    dd 0xcf249103, 0x03050104, 0x04030703    ; 09788: v_dual_cndmask_b32 v3, v3, v5, s3 :: v_dual_cndmask_b32 v4, v4, v7, s3
    dd 0xbf870111    ; 09794: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x4a0a0681    ; 09798: v_add_nc_u32_e32 v5, 1, v3
    dd 0xd44b0003, 0x0202080c    ; 0979c: v_cmp_le_u32_e64 s3, s12, v4
    dd 0x4e0e080c    ; 097a4: v_subrev_nc_u32_e32 v7, s12, v4
    dd 0xbf870091    ; 097a8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf249103, 0x03050104, 0x04030703    ; 097ac: v_dual_cndmask_b32 v3, v3, v5, s3 :: v_dual_cndmask_b32 v4, v4, v7, s3
    dd 0x30080885    ; 097b8: v_lshlrev_b32_e32 v4, 5, v4
    dd 0xbf870141    ; 097bc: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_2)
    dd 0xd60b0003, 0x0411ff03, 0x00000300    ; 097c0: v_mad_u32_u24 v3, v3, 0x300, v4
    dd 0xbfc00000    ; 097cc: s_wait_loadcnt 0x0
    dd 0xca521080, 0x04041280    ; 097d0: v_dual_cndmask_b32 v4, 0, v8 :: v_dual_cndmask_b32 v5, 0, v9
    dd 0xca521480, 0x07081680    ; 097d8: v_dual_cndmask_b32 v7, 0, v10 :: v_dual_cndmask_b32 v8, 0, v11
    dd 0xcf551088, 0x00040088, 0x0a000409    ; 097e0: v_dual_lshrrev_b32 v9, 8, v4 :: v_dual_lshlrev_b32 v10, 8, v4
    dd 0xbe8300ff, 0x000000ff    ; 097ec: s_mov_b32 s3, 0xff
    dd 0xbf8704b9    ; 097f4: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf552090, 0x00040003, 0x0440040b    ; 097f8: v_dual_lshrrev_b32 v11, 16, v4 :: v_dual_bitop2_b32 v4, s3, v4 bitop3:0x40
    dd 0xcf551088, 0x00050088, 0x0d00050c    ; 09804: v_dual_lshrrev_b32 v12, 8, v5 :: v_dual_lshlrev_b32 v13, 8, v5
    dd 0xbe8300ff, 0x000000ff    ; 09810: s_mov_b32 s3, 0xff
    dd 0xcf552090, 0x00050003, 0x0540050f    ; 09818: v_dual_lshrrev_b32 v15, 16, v5 :: v_dual_bitop2_b32 v5, s3, v5 bitop3:0x40
    dd 0xcf551088, 0x00070088, 0x1000070e    ; 09824: v_dual_lshrrev_b32 v14, 8, v7 :: v_dual_lshlrev_b32 v16, 8, v7
    dd 0xbe8300ff, 0x000000ff    ; 09830: s_mov_b32 s3, 0xff
    dd 0xbf8704b9    ; 09838: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf552090, 0x00070003, 0x07400711    ; 0983c: v_dual_lshrrev_b32 v17, 16, v7 :: v_dual_bitop2_b32 v7, s3, v7 bitop3:0x40
    dd 0xcf551088, 0x00080088, 0x13000812    ; 09848: v_dual_lshrrev_b32 v18, 8, v8 :: v_dual_lshlrev_b32 v19, 8, v8
    dd 0xbe8300ff, 0x000000ff    ; 09854: s_mov_b32 s3, 0xff
    dd 0xcf552090, 0x00080003, 0x15400814    ; 0985c: v_dual_lshrrev_b32 v20, 16, v8 :: v_dual_bitop2_b32 v21, s3, v8 bitop3:0x40
    dd 0x361212ff, 0x00ff0000    ; 09868: v_and_b32_e32 v9, 0xff0000, v9
    dd 0xd6570008, 0x0411ff0a, 0x00ff0000    ; 09870: v_and_or_b32 v8, v10, 0xff0000, v4
    dd 0x360818ff, 0x00ff0000    ; 0987c: v_and_b32_e32 v4, 0xff0000, v12
    dd 0xd657000a, 0x0415ff0d, 0x00ff0000    ; 09884: v_and_or_b32 v10, v13, 0xff0000, v5
    dd 0x360a1cff, 0x00ff0000    ; 09890: v_and_b32_e32 v5, 0xff0000, v14
    dd 0xd657000c, 0x041dff10, 0x00ff0000    ; 09898: v_and_or_b32 v12, v16, 0xff0000, v7
    dd 0x360e24ff, 0x00ff0000    ; 098a4: v_and_b32_e32 v7, 0xff0000, v18
    dd 0xd657000e, 0x0455ff13, 0x00ff0000    ; 098ac: v_and_or_b32 v14, v19, 0xff0000, v21
    dd 0xd6570009, 0x0425ff0b, 0x000000ff    ; 098b8: v_and_or_b32 v9, v11, 0xff, v9
    dd 0xd657000b, 0x0411ff0f, 0x000000ff    ; 098c4: v_and_or_b32 v11, v15, 0xff, v4
    dd 0xd657000d, 0x0415ff11, 0x000000ff    ; 098d0: v_and_or_b32 v13, v17, 0xff, v5
    dd 0xd657000f, 0x041dff14, 0x000000ff    ; 098dc: v_and_or_b32 v15, v20, 0xff, v7
    dd 0xbf882f9f    ; 098e8: s_wait_alu depctr_va_vdst(2)
    dd 0xdb7c7400, 0x00000803    ; 098ec: ds_store_b128 v3, v[8:11] offset:29696
    dd 0xbf880f9f    ; 098f4: s_wait_alu depctr_va_vdst(0)
    dd 0xdb7c7410, 0x00000c03    ; 098f8: ds_store_b128 v3, v[12:15] offset:29712
    dd 0xbe832002    ; 09900: s_and_saveexec_b32 s3, s2
    dd 0xbf870009    ; 09904: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8d03037e    ; 09908: s_xor_b32 s3, exec_lo, s3
    dd 0xbfa50077    ; 0990c: s_cbranch_execz 119
    dd 0xd6840002, 0x02010006    ; 09910: v_s_rcp_f32 s2, s6
    dd 0x7c98040d    ; 09918: v_cmp_gt_u32_e32 vcc_lo, s13, v2
    dd 0x30020482    ; 0991c: v_lshlrev_b32_e32 v1, 2, v2
    dd 0x8c057e05    ; 09920: s_or_b32 s5, s5, exec_lo
    dd 0xbf870291    ; 09924: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(TRANS32_DEP_1)
    dd 0x02020280    ; 09928: v_cndmask_b32_e32 v1, 0, v1, vcc_lo
    dd 0xa202ff02, 0x4f7ffffe    ; 0992c: s_mul_f32 s2, s2, 0x4f7ffffe
    dd 0xbf870511    ; 09934: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(SALU_CYCLE_2)
    dd 0x30020282    ; 09938: v_lshlrev_b32_e32 v1, 2, v1
    dd 0xbe826702    ; 0993c: s_cvt_u32_f32 s2, s2
    dd 0xbf880f87    ; 09940: s_wait_alu depctr_va_vdst(0) depctr_vm_vsrc(1)
    dd 0xee05c00a, 0x00000008, 0x00000001    ; 09944: global_load_b128 v[8:11], v1, s[10:11]
    dd 0x96040204    ; 09950: s_mul_i32 s4, s4, s2
    dd 0xbf870499    ; 09954: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x96840402    ; 09958: s_mul_hi_u32 s4, s2, s4
    dd 0x81020402    ; 0995c: s_add_co_i32 s2, s2, s4
    dd 0xbfc50000    ; 09960: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 09964: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd72d0001, 0x02000502    ; 09968: v_mul_hi_u32 v1, v2, s2
    dd 0xbf870091    ; 09970: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd72c0003, 0x02001901    ; 09974: v_mul_lo_u32 v3, v1, s12
    dd 0xcf414081, 0x00010102, 0x03000304    ; 0997c: v_dual_add_nc_u32 v4, 1, v1 :: v_dual_sub_nc_u32 v3, v2, v3
    dd 0xbf8700a1    ; 09988: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd44b0002, 0x0202060c    ; 0998c: v_cmp_le_u32_e64 s2, s12, v3
    dd 0x4e0a060c    ; 09994: v_subrev_nc_u32_e32 v5, s12, v3
    dd 0xcf249101, 0x02040103, 0x03020501    ; 09998: v_dual_cndmask_b32 v1, v1, v4, s2 :: v_dual_cndmask_b32 v3, v3, v5, s2
    dd 0xbf870111    ; 099a4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x4a080281    ; 099a8: v_add_nc_u32_e32 v4, 1, v1
    dd 0xd44b0002, 0x0202060c    ; 099ac: v_cmp_le_u32_e64 s2, s12, v3
    dd 0xbf870091    ; 099b4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010001, 0x000a0901    ; 099b8: v_cndmask_b32_e64 v1, v1, v4, s2
    dd 0xd72c0003, 0x02001901    ; 099c0: v_mul_lo_u32 v3, v1, s12
    dd 0xbf870091    ; 099c8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4c040702    ; 099cc: v_sub_nc_u32_e32 v2, v2, v3
    dd 0x30040485    ; 099d0: v_lshlrev_b32_e32 v2, 5, v2
    dd 0xbf8700b1    ; 099d4: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_1)
    dd 0xd60b0007, 0x0409ff01, 0x00000300    ; 099d8: v_mad_u32_u24 v7, v1, 0x300, v2
    dd 0xbe8200ff, 0x00007400    ; 099e4: s_mov_b32 s2, 0x7400
    dd 0xbfc00000    ; 099ec: s_wait_loadcnt 0x0
    dd 0xcf409002, 0x00070080, 0x026a0806    ; 099f0: v_dual_add_nc_u32 v6, s2, v7 :: v_dual_cndmask_b32 v2, 0, v8, vcc_lo
    dd 0xca521280, 0x03041480    ; 099fc: v_dual_cndmask_b32 v3, 0, v9 :: v_dual_cndmask_b32 v4, 0, v10
    dd 0xbf870002    ; 09a04: s_delay_alu instid0(VALU_DEP_2)
    dd 0xcf255080, 0x6a0b0088, 0x05000201    ; 09a08: v_dual_cndmask_b32 v1, 0, v11, vcc_lo :: v_dual_lshrrev_b32 v5, 8, v2
    dd 0xcf455088, 0x00020090, 0x09000208    ; 09a14: v_dual_lshlrev_b32 v8, 8, v2 :: v_dual_lshrrev_b32 v9, 16, v2
    dd 0xbe8200ff, 0x000000ff    ; 09a20: s_mov_b32 s2, 0xff
    dd 0xbf870483    ; 09a28: s_delay_alu instid0(VALU_DEP_3) | instid1(SALU_CYCLE_1)
    dd 0xcf552088, 0x00030002, 0x0240020a    ; 09a2c: v_dual_lshrrev_b32 v10, 8, v3 :: v_dual_bitop2_b32 v2, s2, v2 bitop3:0x40
    dd 0xcf455088, 0x00030090, 0x0c00030b    ; 09a38: v_dual_lshlrev_b32 v11, 8, v3 :: v_dual_lshrrev_b32 v12, 16, v3
    dd 0xbe8200ff, 0x000000ff    ; 09a44: s_mov_b32 s2, 0xff
    dd 0xbf870009    ; 09a4c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf552088, 0x00040002, 0x0340030d    ; 09a50: v_dual_lshrrev_b32 v13, 8, v4 :: v_dual_bitop2_b32 v3, s2, v3 bitop3:0x40
    dd 0xcf455088, 0x00040090, 0x0f00040e    ; 09a5c: v_dual_lshlrev_b32 v14, 8, v4 :: v_dual_lshrrev_b32 v15, 16, v4
    dd 0x362008ff, 0x000000ff    ; 09a68: v_and_b32_e32 v16, 0xff, v4
    dd 0x360a0aff, 0x00ff0000    ; 09a70: v_and_b32_e32 v5, 0xff0000, v5
    dd 0xd6570002, 0x0409ff08, 0x00ff0000    ; 09a78: v_and_or_b32 v2, v8, 0xff0000, v2
    dd 0x361414ff, 0x00ff0000    ; 09a84: v_and_b32_e32 v10, 0xff0000, v10
    dd 0xd6570004, 0x040dff0b, 0x00ff0000    ; 09a8c: v_and_or_b32 v4, v11, 0xff0000, v3
    dd 0x36161aff, 0x00ff0000    ; 09a98: v_and_b32_e32 v11, 0xff0000, v13
    dd 0xd6570008, 0x0441ff0e, 0x00ff0000    ; 09aa0: v_and_or_b32 v8, v14, 0xff0000, v16
    dd 0xd6570003, 0x0415ff09, 0x000000ff    ; 09aac: v_and_or_b32 v3, v9, 0xff, v5
    dd 0xd6570005, 0x0429ff0c, 0x000000ff    ; 09ab8: v_and_or_b32 v5, v12, 0xff, v10
    dd 0xbf870004    ; 09ac4: s_delay_alu instid0(VALU_DEP_4)
    dd 0xd6570009, 0x042dff0f, 0x000000ff    ; 09ac8: v_and_or_b32 v9, v15, 0xff, v11
    dd 0xbf881f9f    ; 09ad4: s_wait_alu depctr_va_vdst(1)
    dd 0xdb7c7400, 0x00000207    ; 09ad8: ds_store_b128 v7, v[2:5] offset:29696
    dd 0xbf880f9f    ; 09ae0: s_wait_alu depctr_va_vdst(0)
    dd 0xd9347410, 0x00000807    ; 09ae4: ds_store_b64 v7, v[8:9] offset:29712
    dd 0x8c7e037e    ; 09aec: s_or_b32 exec_lo, exec_lo, s3
    dd 0xbe820080    ; 09af0: s_mov_b32 s2, 0
    dd 0xbf870009    ; 09af4: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b6a027e    ; 09af8: s_and_b32 vcc_lo, exec_lo, s2
    dd 0xbfa3007d    ; 09afc: s_cbranch_vccz 125
    dd 0xbe83007e    ; 09b00: s_mov_b32 s3, exec_lo
    dd 0x7d98000e    ; 09b04: v_cmpx_gt_u32_e32 s14, v0
    dd 0xbfa50079    ; 09b08: s_cbranch_execz 121
    dd 0x7c98000d    ; 09b0c: v_cmp_gt_u32_e32 vcc_lo, s13, v0
    dd 0xbf88ff83    ; 09b10: s_wait_alu depctr_vm_vsrc(0)
    dd 0x30020082    ; 09b14: v_lshlrev_b32_e32 v1, 2, v0
    dd 0xbe82650c    ; 09b18: s_cvt_f32_u32 s2, s12
    dd 0x81840c80    ; 09b1c: s_sub_co_i32 s4, 0, s12
    dd 0x8c057e05    ; 09b20: s_or_b32 s5, s5, exec_lo
    dd 0xbf8700a9    ; 09b24: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd6840002, 0x02010002    ; 09b28: v_s_rcp_f32 s2, s2
    dd 0x02020280    ; 09b30: v_cndmask_b32_e32 v1, 0, v1, vcc_lo
    dd 0x30020282    ; 09b34: v_lshlrev_b32_e32 v1, 2, v1
    dd 0xbf8705d5    ; 09b38: s_delay_alu instid0(TRANS32_DEP_1) | instskip(SKIP_4) | instid1(SALU_CYCLE_3)
    dd 0xa202ff02, 0x4f7ffffe    ; 09b3c: s_mul_f32 s2, s2, 0x4f7ffffe
    dd 0xbfc00000    ; 09b44: s_wait_loadcnt 0x0
    dd 0xbf880f9f    ; 09b48: s_wait_alu depctr_va_vdst(0)
    dd 0xee05c00a, 0x00000002, 0x00000001    ; 09b4c: global_load_b128 v[2:5], v1, s[10:11]
    dd 0xbe826702    ; 09b58: s_cvt_u32_f32 s2, s2
    dd 0x96040204    ; 09b5c: s_mul_i32 s4, s4, s2
    dd 0xbf870499    ; 09b60: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x96840402    ; 09b64: s_mul_hi_u32 s4, s2, s4
    dd 0x81020402    ; 09b68: s_add_co_i32 s2, s2, s4
    dd 0xbfc50000    ; 09b6c: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 09b70: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd72d0001, 0x02000500    ; 09b74: v_mul_hi_u32 v1, v0, s2
    dd 0xbf870091    ; 09b7c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd72c0006, 0x02001901    ; 09b80: v_mul_lo_u32 v6, v1, s12
    dd 0xcf414081, 0x00010100, 0x06000607    ; 09b88: v_dual_add_nc_u32 v7, 1, v1 :: v_dual_sub_nc_u32 v6, v0, v6
    dd 0xbf8700a1    ; 09b94: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd44b0002, 0x02020c0c    ; 09b98: v_cmp_le_u32_e64 s2, s12, v6
    dd 0x4e100c0c    ; 09ba0: v_subrev_nc_u32_e32 v8, s12, v6
    dd 0xcf249101, 0x02070106, 0x06020801    ; 09ba4: v_dual_cndmask_b32 v1, v1, v7, s2 :: v_dual_cndmask_b32 v6, v6, v8, s2
    dd 0xbf870111    ; 09bb0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x4a0e0281    ; 09bb4: v_add_nc_u32_e32 v7, 1, v1
    dd 0xd44b0002, 0x02020c0c    ; 09bb8: v_cmp_le_u32_e64 s2, s12, v6
    dd 0x4e100c0c    ; 09bc0: v_subrev_nc_u32_e32 v8, s12, v6
    dd 0xbf870091    ; 09bc4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf249101, 0x02070106, 0x06020801    ; 09bc8: v_dual_cndmask_b32 v1, v1, v7, s2 :: v_dual_cndmask_b32 v6, v6, v8, s2
    dd 0x300c0c85    ; 09bd4: v_lshlrev_b32_e32 v6, 5, v6
    dd 0xbf8700b1    ; 09bd8: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_1)
    dd 0xd60b0007, 0x0419ff01, 0x00000300    ; 09bdc: v_mad_u32_u24 v7, v1, 0x300, v6
    dd 0xbe8200ff, 0x00007400    ; 09be8: s_mov_b32 s2, 0x7400
    dd 0xbfc00000    ; 09bf0: s_wait_loadcnt 0x0
    dd 0xcf409002, 0x00070080, 0x026a0206    ; 09bf4: v_dual_add_nc_u32 v6, s2, v7 :: v_dual_cndmask_b32 v2, 0, v2, vcc_lo
    dd 0xca520680, 0x03040880    ; 09c00: v_dual_cndmask_b32 v3, 0, v3 :: v_dual_cndmask_b32 v4, 0, v4
    dd 0xbf870002    ; 09c08: s_delay_alu instid0(VALU_DEP_2)
    dd 0xcf255080, 0x6a050088, 0x05000201    ; 09c0c: v_dual_cndmask_b32 v1, 0, v5, vcc_lo :: v_dual_lshrrev_b32 v5, 8, v2
    dd 0xcf455088, 0x00020090, 0x09000208    ; 09c18: v_dual_lshlrev_b32 v8, 8, v2 :: v_dual_lshrrev_b32 v9, 16, v2
    dd 0xbe8200ff, 0x000000ff    ; 09c24: s_mov_b32 s2, 0xff
    dd 0xbf870483    ; 09c2c: s_delay_alu instid0(VALU_DEP_3) | instid1(SALU_CYCLE_1)
    dd 0xcf552088, 0x00030002, 0x0240020a    ; 09c30: v_dual_lshrrev_b32 v10, 8, v3 :: v_dual_bitop2_b32 v2, s2, v2 bitop3:0x40
    dd 0xcf455088, 0x00030090, 0x0c00030b    ; 09c3c: v_dual_lshlrev_b32 v11, 8, v3 :: v_dual_lshrrev_b32 v12, 16, v3
    dd 0xbe8200ff, 0x000000ff    ; 09c48: s_mov_b32 s2, 0xff
    dd 0xbf870009    ; 09c50: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf552088, 0x00040002, 0x0340030d    ; 09c54: v_dual_lshrrev_b32 v13, 8, v4 :: v_dual_bitop2_b32 v3, s2, v3 bitop3:0x40
    dd 0xcf455088, 0x00040090, 0x0f00040e    ; 09c60: v_dual_lshlrev_b32 v14, 8, v4 :: v_dual_lshrrev_b32 v15, 16, v4
    dd 0x362008ff, 0x000000ff    ; 09c6c: v_and_b32_e32 v16, 0xff, v4
    dd 0x360a0aff, 0x00ff0000    ; 09c74: v_and_b32_e32 v5, 0xff0000, v5
    dd 0xd6570002, 0x0409ff08, 0x00ff0000    ; 09c7c: v_and_or_b32 v2, v8, 0xff0000, v2
    dd 0x361414ff, 0x00ff0000    ; 09c88: v_and_b32_e32 v10, 0xff0000, v10
    dd 0xd6570004, 0x040dff0b, 0x00ff0000    ; 09c90: v_and_or_b32 v4, v11, 0xff0000, v3
    dd 0x36161aff, 0x00ff0000    ; 09c9c: v_and_b32_e32 v11, 0xff0000, v13
    dd 0xd6570008, 0x0441ff0e, 0x00ff0000    ; 09ca4: v_and_or_b32 v8, v14, 0xff0000, v16
    dd 0xd6570003, 0x0415ff09, 0x000000ff    ; 09cb0: v_and_or_b32 v3, v9, 0xff, v5
    dd 0xd6570005, 0x0429ff0c, 0x000000ff    ; 09cbc: v_and_or_b32 v5, v12, 0xff, v10
    dd 0xbf870004    ; 09cc8: s_delay_alu instid0(VALU_DEP_4)
    dd 0xd6570009, 0x042dff0f, 0x000000ff    ; 09ccc: v_and_or_b32 v9, v15, 0xff, v11
    dd 0xbf881f9f    ; 09cd8: s_wait_alu depctr_va_vdst(1)
    dd 0xdb7c7400, 0x00000207    ; 09cdc: ds_store_b128 v7, v[2:5] offset:29696
    dd 0xbf880f9f    ; 09ce4: s_wait_alu depctr_va_vdst(0)
    dd 0xd9347410, 0x00000807    ; 09ce8: ds_store_b64 v7, v[8:9] offset:29712
    dd 0x8c7e037e    ; 09cf0: s_or_b32 exec_lo, exec_lo, s3
    dd 0xbe822005    ; 09cf4: s_and_saveexec_b32 s2, s5
    dd 0xbfa50017    ; 09cf8: s_cbranch_execz 23
    dd 0xbfc00000    ; 09cfc: s_wait_loadcnt 0x0
    dd 0xbf88ff83    ; 09d00: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf455088, 0x00010090, 0x03000102    ; 09d04: v_dual_lshlrev_b32 v2, 8, v1 :: v_dual_lshrrev_b32 v3, 16, v1
    dd 0xbe8300ff, 0x000000ff    ; 09d10: s_mov_b32 s3, 0xff
    dd 0xbf870099    ; 09d18: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf552088, 0x00010003, 0x01400104    ; 09d1c: v_dual_lshrrev_b32 v4, 8, v1 :: v_dual_bitop2_b32 v1, s3, v1 bitop3:0x40
    dd 0x360808ff, 0x00ff0000    ; 09d28: v_and_b32_e32 v4, 0xff0000, v4
    dd 0xbf870112    ; 09d30: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd6570001, 0x0405ff02, 0x00ff0000    ; 09d34: v_and_or_b32 v1, v2, 0xff0000, v1
    dd 0xd6570002, 0x0411ff03, 0x000000ff    ; 09d40: v_and_or_b32 v2, v3, 0xff, v4
    dd 0xbf880f9f    ; 09d4c: s_wait_alu depctr_va_vdst(0)
    dd 0xd8380706, 0x00020106    ; 09d50: ds_store_2addr_b32 v6, v1, v2 offset0:6 offset1:7
    dd 0x8c7e027e    ; 09d58: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbfc60000    ; 09d5c: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 09d60: s_barrier_signal -1
    dd 0x8502813d    ; 09d64: s_lshr_b32 s2, s61, 1
    dd 0xbf94ffff    ; 09d68: s_barrier_wait 0xffff
    dd 0xbe8c007e    ; 09d6c: s_mov_b32 s12, exec_lo
    dd 0x7d980002    ; 09d70: v_cmpx_gt_u32_e32 s2, v0
    dd 0xbfa500ad    ; 09d74: s_cbranch_execz 173
    dd 0xbf02803c    ; 09d78: s_cmp_gt_i32 s60, 0
    dd 0xbf88ff83    ; 09d7c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x30020082    ; 09d80: v_lshlrev_b32_e32 v1, 2, v0
    dd 0x980280c1    ; 09d84: s_cselect_b32 s2, -1, 0
    dd 0x8b6a467e    ; 09d88: s_and_b32 vcc_lo, exec_lo, s70
    dd 0xbfa3004e    ; 09d8c: s_cbranch_vccz 78
    dd 0x8b027e02    ; 09d90: s_and_b32 s2, s2, exec_lo
    dd 0xbfa10081    ; 09d94: s_cbranch_scc0 129
    dd 0x810dc742    ; 09d98: s_add_co_i32 s13, s66, -7
    dd 0x810ec642    ; 09d9c: s_add_co_i32 s14, s66, -6
    dd 0x810fc542    ; 09da0: s_add_co_i32 s15, s66, -5
    dd 0x8110c442    ; 09da4: s_add_co_i32 s16, s66, -4
    dd 0x8111c342    ; 09da8: s_add_co_i32 s17, s66, -3
    dd 0x8112c242    ; 09dac: s_add_co_i32 s18, s66, -2
    dd 0xbfc00000    ; 09db0: s_wait_loadcnt 0x0
    dd 0x7e080280    ; 09db4: v_mov_b32_e32 v4, 0
    dd 0x8113c142    ; 09db8: s_add_co_i32 s19, s66, -1
    dd 0x7e040280    ; 09dbc: v_mov_b32_e32 v2, 0
    dd 0xbe940080    ; 09dc0: s_mov_b32 s20, 0
    dd 0x7e060301    ; 09dc4: v_mov_b32_e32 v3, v1
    dd 0xbf061442    ; 09dc8: s_cmp_eq_u32 s66, s20
    dd 0xbf880f9f    ; 09dcc: s_wait_alu depctr_va_vdst(0)
    dd 0xd8e07774, 0x06000003    ; 09dd0: ds_load_2addr_stride64_b32 v[6:7], v3 offset0:116 offset1:119
    dd 0x986a80c1    ; 09dd8: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf061413    ; 09ddc: s_cmp_eq_u32 s19, s20
    dd 0x02180504    ; 09de0: v_cndmask_b32_e32 v12, v4, v2, vcc_lo
    dd 0x986a80c1    ; 09de4: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf061412    ; 09de8: s_cmp_eq_u32 s18, s20
    dd 0xbf880f9f    ; 09dec: s_wait_alu depctr_va_vdst(0)
    dd 0xd8e07d7a, 0x04000003    ; 09df0: ds_load_2addr_stride64_b32 v[4:5], v3 offset0:122 offset1:125
    dd 0x980280c1    ; 09df8: s_cselect_b32 s2, -1, 0
    dd 0xbf061411    ; 09dfc: s_cmp_eq_u32 s17, s20
    dd 0xd8e08380, 0x08000003    ; 09e00: ds_load_2addr_stride64_b32 v[8:9], v3 offset0:128 offset1:131
    dd 0x980380c1    ; 09e08: s_cselect_b32 s3, -1, 0
    dd 0xbf061410    ; 09e0c: s_cmp_eq_u32 s16, s20
    dd 0xd8e08986, 0x0a000003    ; 09e10: ds_load_2addr_stride64_b32 v[10:11], v3 offset0:134 offset1:137
    dd 0xbf88ff83    ; 09e18: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a0606ff, 0x00001800    ; 09e1c: v_add_nc_u32_e32 v3, 0x1800, v3
    dd 0x980480c1    ; 09e24: s_cselect_b32 s4, -1, 0
    dd 0xbf06140f    ; 09e28: s_cmp_eq_u32 s15, s20
    dd 0x980580c1    ; 09e2c: s_cselect_b32 s5, -1, 0
    dd 0xbf06140e    ; 09e30: s_cmp_eq_u32 s14, s20
    dd 0xbfc60003    ; 09e34: s_wait_dscnt 0x3
    dd 0x4a040506    ; 09e38: v_add_nc_u32_e32 v2, v6, v2
    dd 0x980680c1    ; 09e3c: s_cselect_b32 s6, -1, 0
    dd 0xbf06140d    ; 09e40: s_cmp_eq_u32 s13, s20
    dd 0x980780c1    ; 09e44: s_cselect_b32 s7, -1, 0
    dd 0xbf8704a1    ; 09e48: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf25010c, 0x6a020107, 0x02000206    ; 09e4c: v_dual_cndmask_b32 v6, v12, v2, vcc_lo :: v_dual_add_nc_u32 v2, v7, v2
    dd 0x81148814    ; 09e58: s_add_co_i32 s20, s20, 8
    dd 0xbf0a2114    ; 09e5c: s_cmp_lt_u32 s20, s33
    dd 0xbfc60002    ; 09e60: s_wait_dscnt 0x2
    dd 0xbf870091    ; 09e64: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf250106, 0x02020104, 0x02000206    ; 09e68: v_dual_cndmask_b32 v6, v6, v2, s2 :: v_dual_add_nc_u32 v2, v4, v2
    dd 0xcf250106, 0x03020105, 0x02000204    ; 09e74: v_dual_cndmask_b32 v4, v6, v2, s3 :: v_dual_add_nc_u32 v2, v5, v2
    dd 0xbf8700b1    ; 09e80: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_1)
    dd 0xd5010004, 0x00120504    ; 09e84: v_cndmask_b32_e64 v4, v4, v2, s4
    dd 0xbfc60001    ; 09e8c: s_wait_dscnt 0x1
    dd 0x4a040508    ; 09e90: v_add_nc_u32_e32 v2, v8, v2
    dd 0xcf250104, 0x05020109, 0x02000204    ; 09e94: v_dual_cndmask_b32 v4, v4, v2, s5 :: v_dual_add_nc_u32 v2, v9, v2
    dd 0xbfc60000    ; 09ea0: s_wait_dscnt 0x0
    dd 0xbf870091    ; 09ea4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf250104, 0x0602010a, 0x02000204    ; 09ea8: v_dual_cndmask_b32 v4, v4, v2, s6 :: v_dual_add_nc_u32 v2, v10, v2
    dd 0xcf250104, 0x0702010b, 0x02000204    ; 09eb4: v_dual_cndmask_b32 v4, v4, v2, s7 :: v_dual_add_nc_u32 v2, v11, v2
    dd 0xbfa2ffc1    ; 09ec0: s_cbranch_scc1 65473
    dd 0xbfa00039    ; 09ec4: s_branch 57
    dd 0xbfc00000    ; 09ec8: s_wait_loadcnt 0x0
    dd 0x7e040280    ; 09ecc: v_mov_b32_e32 v2, 0
    dd 0x8b027e02    ; 09ed0: s_and_b32 s2, s2, exec_lo
    dd 0xbfa10038    ; 09ed4: s_cbranch_scc0 56
    dd 0xbe820080    ; 09ed8: s_mov_b32 s2, 0
    dd 0xbf8704a9    ; 09edc: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xd6350003, 0x0405fe02, 0x00000300    ; 09ee0: v_mad_u32 v3, s2, 0x300, v1
    dd 0x81028802    ; 09eec: s_add_co_i32 s2, s2, 8
    dd 0xbf0a2102    ; 09ef0: s_cmp_lt_u32 s2, s33
    dd 0xbf880f9f    ; 09ef4: s_wait_alu depctr_va_vdst(0)
    dd 0xd8e07774, 0x04000003    ; 09ef8: ds_load_2addr_stride64_b32 v[4:5], v3 offset0:116 offset1:119
    dd 0xd8e07d7a, 0x06000003    ; 09f00: ds_load_2addr_stride64_b32 v[6:7], v3 offset0:122 offset1:125
    dd 0xd8e08380, 0x08000003    ; 09f08: ds_load_2addr_stride64_b32 v[8:9], v3 offset0:128 offset1:131
    dd 0xd8e08986, 0x0a000003    ; 09f10: ds_load_2addr_stride64_b32 v[10:11], v3 offset0:134 offset1:137
    dd 0xbfc60003    ; 09f18: s_wait_dscnt 0x3
    dd 0x4a080504    ; 09f1c: v_add_nc_u32_e32 v4, v4, v2
    dd 0xbf880f9f    ; 09f20: s_wait_alu depctr_va_vdst(0)
    dd 0xd83c7774, 0x00040203    ; 09f24: ds_store_2addr_stride64_b32 v3, v2, v4 offset0:116 offset1:119
    dd 0xbf88ff83    ; 09f2c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a040905    ; 09f30: v_add_nc_u32_e32 v2, v5, v4
    dd 0xbfc60003    ; 09f34: s_wait_dscnt 0x3
    dd 0xbf870001    ; 09f38: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4a080506    ; 09f3c: v_add_nc_u32_e32 v4, v6, v2
    dd 0xbf880f9f    ; 09f40: s_wait_alu depctr_va_vdst(0)
    dd 0xd83c7d7a, 0x00040203    ; 09f44: ds_store_2addr_stride64_b32 v3, v2, v4 offset0:122 offset1:125
    dd 0xbf88ff83    ; 09f4c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a040907    ; 09f50: v_add_nc_u32_e32 v2, v7, v4
    dd 0xbfc60003    ; 09f54: s_wait_dscnt 0x3
    dd 0xbf870001    ; 09f58: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4a080508    ; 09f5c: v_add_nc_u32_e32 v4, v8, v2
    dd 0xbf880f9f    ; 09f60: s_wait_alu depctr_va_vdst(0)
    dd 0xd83c8380, 0x00040203    ; 09f64: ds_store_2addr_stride64_b32 v3, v2, v4 offset0:128 offset1:131
    dd 0xbf88ff83    ; 09f6c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a040909    ; 09f70: v_add_nc_u32_e32 v2, v9, v4
    dd 0xbfc60003    ; 09f74: s_wait_dscnt 0x3
    dd 0xbf870001    ; 09f78: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4a08050a    ; 09f7c: v_add_nc_u32_e32 v4, v10, v2
    dd 0xbf880f9f    ; 09f80: s_wait_alu depctr_va_vdst(0)
    dd 0xd83c8986, 0x00040203    ; 09f84: ds_store_2addr_stride64_b32 v3, v2, v4 offset0:134 offset1:137
    dd 0xbf88ff83    ; 09f8c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a04090b    ; 09f90: v_add_nc_u32_e32 v2, v11, v4
    dd 0xbfa2ffd1    ; 09f94: s_cbranch_scc1 65489
    dd 0xbfa00007    ; 09f98: s_branch 7
    dd 0xbfc00000    ; 09f9c: s_wait_loadcnt 0x0
    dd 0xcf208080, 0x00000080, 0x04000002    ; 09fa0: v_dual_mov_b32 v2, 0 :: v_dual_mov_b32 v4, 0
    dd 0xbf880f9f    ; 09fac: s_wait_alu depctr_va_vdst(0)
    dd 0xd8347400, 0x00000401    ; 09fb0: ds_store_b32 v1, v4 offset:29696
    dd 0xbe8200ff, 0x0000ffff    ; 09fb8: s_mov_b32 s2, 0xffff
    dd 0xbf88ff83    ; 09fc0: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf452082, 0x00000002, 0x03400201    ; 09fc4: v_dual_lshlrev_b32 v1, 2, v0 :: v_dual_bitop2_b32 v3, s2, v2 bitop3:0x40
    dd 0xbe8200ff, 0x00013400    ; 09fd0: s_mov_b32 s2, 0x13400
    dd 0xbf870481    ; 09fd8: s_delay_alu instid0(VALU_DEP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf552090, 0x00020002, 0x05540104    ; 09fdc: v_dual_lshrrev_b32 v4, 16, v2 :: v_dual_bitop2_b32 v5, s2, v1 bitop3:0x54
    dd 0x4a0202ff, 0x00013700    ; 09fe8: v_add_nc_u32_e32 v1, 0x13700, v1
    dd 0xbf8700d2    ; 09ff0: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_4) | instid1(VALU_DEP_1)
    dd 0xcf41008f, 0x0004008f, 0x03000304    ; 09ff4: v_dual_add_nc_u32 v4, 15, v4 :: v_dual_add_nc_u32 v3, 15, v3
    dd 0xbf882f9f    ; 0a000: s_wait_alu depctr_va_vdst(2)
    dd 0xd8340000, 0x00000205    ; 0a004: ds_store_b32 v5, v2
    dd 0xbf88ff83    ; 0a00c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf555084, 0x00040084, 0x03000302    ; 0a010: v_dual_lshrrev_b32 v2, 4, v4 :: v_dual_lshrrev_b32 v3, 4, v3
    dd 0x7f063902    ; 0a01c: v_mov_b16_e32 v3.h, v2.l
    dd 0xbf880f9f    ; 0a020: s_wait_alu depctr_va_vdst(0)
    dd 0xd8340000, 0x00000301    ; 0a024: ds_store_b32 v1, v3
    dd 0x8c7e0c7e    ; 0a02c: s_or_b32 exec_lo, exec_lo, s12
    dd 0xbfc60000    ; 0a030: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 0a034: s_barrier_signal -1
    dd 0xbe870080    ; 0a038: s_mov_b32 s7, 0
    dd 0xbf068042    ; 0a03c: s_cmp_eq_u32 s66, 0
    dd 0xbe8200c1    ; 0a040: s_mov_b32 s2, -1
    dd 0x980380c1    ; 0a044: s_cselect_b32 s3, -1, 0
    dd 0x8d04c146    ; 0a048: s_xor_b32 s4, s70, -1
    dd 0x8b6a1b7e    ; 0a04c: s_and_b32 vcc_lo, exec_lo, s27
    dd 0x8c0c0403    ; 0a050: s_or_b32 s12, s3, s4
    dd 0xbf94ffff    ; 0a054: s_barrier_wait 0xffff
    dd 0xbfa402e3    ; 0a058: s_cbranch_vccnz 739
    dd 0x8b6a027e    ; 0a05c: s_and_b32 vcc_lo, exec_lo, s2
    dd 0xbfa300b1    ; 0a060: s_cbranch_vccz 177
    dd 0xd44c0002, 0x020200a0    ; 0a064: v_cmp_gt_u32_e64 s2, 32, v0
    dd 0x8b6a477e    ; 0a06c: s_and_b32 vcc_lo, exec_lo, s71
    dd 0xbfa407e5    ; 0a070: s_cbranch_vccnz 2021
    dd 0xbfa500ac    ; 0a074: s_cbranch_execz 172
    dd 0xbe862002    ; 0a078: s_and_saveexec_b32 s6, s2
    dd 0xbfa500a9    ; 0a07c: s_cbranch_execz 169
    dd 0xbf88ff83    ; 0a080: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd60b0001, 0x03fd3100, 0x00013700    ; 0a084: v_mad_u32_u24 v1, v0, 24, 0x13700
    dd 0xbfc00000    ; 0a090: s_wait_loadcnt 0x0
    dd 0x30040082    ; 0a094: v_lshlrev_b32_e32 v2, 2, v0
    dd 0x7c920081    ; 0a098: v_cmp_lt_u32_e32 vcc_lo, 1, v0
    dd 0xd4490002, 0x02020083    ; 0a09c: v_cmp_lt_u32_e64 s2, 3, v0
    dd 0xd4490003, 0x02020087    ; 0a0a4: v_cmp_lt_u32_e64 s3, 7, v0
    dd 0xd4490004, 0x0202008f    ; 0a0ac: v_cmp_lt_u32_e64 s4, 15, v0
    dd 0xd60b0008, 0x03fd3100, 0x00013a00    ; 0a0b4: v_mad_u32_u24 v8, v0, 24, 0x13a00
    dd 0xd44a0005, 0x0202009f    ; 0a0c0: v_cmp_eq_u32_e64 s5, 31, v0
    dd 0x4a0604ff, 0x0000007c    ; 0a0c8: v_add_nc_u32_e32 v3, 0x7c, v2
    dd 0x4a0804ff, 0x00000078    ; 0a0d0: v_add_nc_u32_e32 v4, 0x78, v2
    dd 0x4a0a04ff, 0x00000070    ; 0a0d8: v_add_nc_u32_e32 v5, 0x70, v2
    dd 0xbe8d00ff, 0x00000060    ; 0a0e0: s_mov_b32 s13, 0x60
    dd 0xbf870249    ; 0a0e8: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_3) | instid1(VALU_DEP_4)
    dd 0xcf41200d, 0x000200c0, 0x09140206    ; 0a0ec: v_dual_add_nc_u32 v6, s13, v2 :: v_dual_bitop2_b32 v9, 64, v2 bitop3:0x14
    dd 0x361406ff, 0x0000007c    ; 0a0f8: v_and_b32_e32 v10, 0x7c, v3
    dd 0x361608ff, 0x0000007c    ; 0a100: v_and_b32_e32 v11, 0x7c, v4
    dd 0x36180aff, 0x0000007c    ; 0a108: v_and_b32_e32 v12, 0x7c, v5
    dd 0x361a0cff, 0x0000007c    ; 0a110: v_and_b32_e32 v13, 0x7c, v6
    dd 0xbf881f9f    ; 0a118: s_wait_alu depctr_va_vdst(1)
    dd 0xd9dc0100, 0x02000001    ; 0a11c: ds_load_2addr_b64 v[2:5], v1 offset1:1
    dd 0xbf880f9f    ; 0a124: s_wait_alu depctr_va_vdst(0)
    dd 0xd9d80010, 0x06000001    ; 0a128: ds_load_b64 v[6:7], v1 offset:16
    dd 0x91077e07    ; 0a130: s_and_not1_b32 s7, s7, exec_lo
    dd 0x8b050c05    ; 0a134: s_and_b32 s5, s5, s12
    dd 0xbf870009    ; 0a138: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8c070507    ; 0a13c: s_or_b32 s7, s7, s5
    dd 0xbfc60001    ; 0a140: s_wait_dscnt 0x1
    dd 0xbf88ff83    ; 0a144: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf555090, 0x00020090, 0x0e000301    ; 0a148: v_dual_lshrrev_b32 v1, 16, v2 :: v_dual_lshrrev_b32 v14, 16, v3
    dd 0xcf555090, 0x00040090, 0x1000050f    ; 0a154: v_dual_lshrrev_b32 v15, 16, v4 :: v_dual_lshrrev_b32 v16, 16, v5
    dd 0x362204ff, 0x0000ffff    ; 0a160: v_and_b32_e32 v17, 0xffff, v2
    dd 0x360606ff, 0x0000ffff    ; 0a168: v_and_b32_e32 v3, 0xffff, v3
    dd 0x360808ff, 0x0000ffff    ; 0a170: v_and_b32_e32 v4, 0xffff, v4
    dd 0xbe8500ff, 0x0000ffff    ; 0a178: s_mov_b32 s5, 0xffff
    dd 0xbfc60000    ; 0a180: s_wait_dscnt 0x0
    dd 0xcf552090, 0x00060005, 0x05400512    ; 0a184: v_dual_lshrrev_b32 v18, 16, v6 :: v_dual_bitop2_b32 v5, s5, v5 bitop3:0x40
    dd 0xbe8500ff, 0x0000ffff    ; 0a190: s_mov_b32 s5, 0xffff
    dd 0xbf8704a9    ; 0a198: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf552090, 0x00070005, 0x06400613    ; 0a19c: v_dual_lshrrev_b32 v19, 16, v7 :: v_dual_bitop2_b32 v6, s5, v6 bitop3:0x40
    dd 0xbe8500ff, 0x0000ffff    ; 0a1a8: s_mov_b32 s5, 0xffff
    dd 0xcf412101, 0x00110005, 0x07400711    ; 0a1b0: v_dual_add_nc_u32 v17, v1, v17 :: v_dual_bitop2_b32 v7, s5, v7 bitop3:0x40
    dd 0xbf870091    ; 0a1bc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a060711    ; 0a1c0: v_add_nc_u32_e32 v3, v17, v3
    dd 0x4a1c1d03    ; 0a1c4: v_add_nc_u32_e32 v14, v3, v14
    dd 0xbf870091    ; 0a1c8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a08090e    ; 0a1cc: v_add_nc_u32_e32 v4, v14, v4
    dd 0x4a1e1f04    ; 0a1d0: v_add_nc_u32_e32 v15, v4, v15
    dd 0xbf870091    ; 0a1d4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a0a0b0f    ; 0a1d8: v_add_nc_u32_e32 v5, v15, v5
    dd 0x4a202105    ; 0a1dc: v_add_nc_u32_e32 v16, v5, v16
    dd 0xbf870091    ; 0a1e0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a0c0d10    ; 0a1e4: v_add_nc_u32_e32 v6, v16, v6
    dd 0x4a242506    ; 0a1e8: v_add_nc_u32_e32 v18, v6, v18
    dd 0xbf870091    ; 0a1ec: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a0e0f12    ; 0a1f0: v_add_nc_u32_e32 v7, v18, v7
    dd 0x4a262707    ; 0a1f4: v_add_nc_u32_e32 v19, v7, v19
    dd 0xbf880f9f    ; 0a1f8: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x0100130a    ; 0a1fc: ds_bpermute_b32 v1, v10, v19
    dd 0xbfc60000    ; 0a204: s_wait_dscnt 0x0
    dd 0xd5010001, 0x00010101    ; 0a208: v_cndmask_b32_e64 v1, v1, 0, s0
    dd 0xbf870001    ; 0a210: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4a022701    ; 0a214: v_add_nc_u32_e32 v1, v1, v19
    dd 0xbf880f83    ; 0a218: s_wait_alu depctr_va_vdst(0) depctr_vm_vsrc(0)
    dd 0xdacc0000, 0x0a00010b    ; 0a21c: ds_bpermute_b32 v10, v11, v1
    dd 0xbfc60000    ; 0a224: s_wait_dscnt 0x0
    dd 0x02141480    ; 0a228: v_cndmask_b32_e32 v10, 0, v10, vcc_lo
    dd 0xbf88ff83    ; 0a22c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870001    ; 0a230: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4a02030a    ; 0a234: v_add_nc_u32_e32 v1, v10, v1
    dd 0xbf880f9f    ; 0a238: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x0a00010c    ; 0a23c: ds_bpermute_b32 v10, v12, v1
    dd 0xbfc60000    ; 0a244: s_wait_dscnt 0x0
    dd 0xd501000a, 0x000a1480    ; 0a248: v_cndmask_b32_e64 v10, 0, v10, s2
    dd 0xbf88ff83    ; 0a250: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870001    ; 0a254: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4a02030a    ; 0a258: v_add_nc_u32_e32 v1, v10, v1
    dd 0xbf880f9f    ; 0a25c: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x0a00010d    ; 0a260: ds_bpermute_b32 v10, v13, v1
    dd 0xbfc60000    ; 0a268: s_wait_dscnt 0x0
    dd 0xd501000a, 0x000e1480    ; 0a26c: v_cndmask_b32_e64 v10, 0, v10, s3
    dd 0xbf88ff83    ; 0a274: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870001    ; 0a278: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4a02030a    ; 0a27c: v_add_nc_u32_e32 v1, v10, v1
    dd 0xbf880f9f    ; 0a280: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x09000109    ; 0a284: ds_bpermute_b32 v9, v9, v1
    dd 0xbfc60000    ; 0a28c: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 0a290: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd5010009, 0x00121280    ; 0a294: v_cndmask_b32_e64 v9, 0, v9, s4
    dd 0xbf870091    ; 0a29c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a020309    ; 0a2a0: v_add_nc_u32_e32 v1, v9, v1
    dd 0x4c122701    ; 0a2a4: v_sub_nc_u32_e32 v9, v1, v19
    dd 0xbf870111    ; 0a2a8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd7034002, 0x02021302    ; 0a2ac: v_add_nc_u16 v2.h, v2.l, v9.l op_sel:[0,0,1]
    dd 0xcf410109, 0x00110109, 0x0300030a    ; 0a2b4: v_dual_add_nc_u32 v10, v9, v17 :: v_dual_add_nc_u32 v3, v9, v3
    dd 0xcf410109, 0x000e0109, 0x0400040b    ; 0a2c0: v_dual_add_nc_u32 v11, v9, v14 :: v_dual_add_nc_u32 v4, v9, v4
    dd 0x4a181f09    ; 0a2cc: v_add_nc_u32_e32 v12, v9, v15
    dd 0x7e043909    ; 0a2d0: v_mov_b16_e32 v2.l, v9.l
    dd 0x4a0a0b09    ; 0a2d4: v_add_nc_u32_e32 v5, v9, v5
    dd 0x7f143903    ; 0a2d8: v_mov_b16_e32 v10.h, v3.l
    dd 0x4a062109    ; 0a2dc: v_add_nc_u32_e32 v3, v9, v16
    dd 0x7f163904    ; 0a2e0: v_mov_b16_e32 v11.h, v4.l
    dd 0x4a080d09    ; 0a2e4: v_add_nc_u32_e32 v4, v9, v6
    dd 0x7f183905    ; 0a2e8: v_mov_b16_e32 v12.h, v5.l
    dd 0xcf410109, 0x00120109, 0x06000705    ; 0a2ec: v_dual_add_nc_u32 v5, v9, v18 :: v_dual_add_nc_u32 v6, v9, v7
    dd 0xbf883f9f    ; 0a2f8: s_wait_alu depctr_va_vdst(3)
    dd 0xd8380201, 0x000b0a08    ; 0a2fc: ds_store_2addr_b32 v8, v10, v11 offset0:1 offset1:2
    dd 0x7f063904    ; 0a304: v_mov_b16_e32 v3.h, v4.l
    dd 0x7f0a3906    ; 0a308: v_mov_b16_e32 v5.h, v6.l
    dd 0xbf881f9f    ; 0a30c: s_wait_alu depctr_va_vdst(1)
    dd 0xd8380403, 0x00030c08    ; 0a310: ds_store_2addr_b32 v8, v12, v3 offset0:3 offset1:4
    dd 0xbf880f9f    ; 0a318: s_wait_alu depctr_va_vdst(0)
    dd 0xd8380500, 0x00050208    ; 0a31c: ds_store_2addr_b32 v8, v2, v5 offset1:5
    dd 0x8c7e067e    ; 0a324: s_or_b32 exec_lo, exec_lo, s6
    dd 0xbe822007    ; 0a328: s_and_saveexec_b32 s2, s7
    dd 0xbfa50009    ; 0a32c: s_cbranch_execz 9
    dd 0xbfc00000    ; 0a330: s_wait_loadcnt 0x0
    dd 0xbf88ff83    ; 0a334: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e040280    ; 0a338: v_mov_b32_e32 v2, 0
    dd 0x7c9c023f    ; 0a33c: v_cmp_ge_u32_e32 vcc_lo, s63, v1
    dd 0x020202c1    ; 0a340: v_cndmask_b32_e32 v1, -1, v1, vcc_lo
    dd 0xbf880f9f    ; 0a344: s_wait_alu depctr_va_vdst(0)
    dd 0xee068040, 0x00800000, 0x00000002    ; 0a348: global_store_b32 v2, v1, s[64:65]
    dd 0xbfc50000    ; 0a354: s_wait_xcnt 0x0
    dd 0x8c7e027e    ; 0a358: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbfc60000    ; 0a35c: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 0a360: s_barrier_signal -1
    dd 0x8405813d    ; 0a364: s_lshl_b32 s5, s61, 1
    dd 0xbf870009    ; 0a368: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8104ff05, 0x000139fe    ; 0a36c: s_add_co_i32 s4, s5, 0x139fe
    dd 0x8105ff05, 0x000136fe    ; 0a374: s_add_co_i32 s5, s5, 0x136fe
    dd 0xbfc00000    ; 0a37c: s_wait_loadcnt 0x0
    dd 0xbf88ff83    ; 0a380: s_wait_alu depctr_vm_vsrc(0)
    dd 0xca100004, 0x01020005    ; 0a384: v_dual_mov_b32 v1, s4 :: v_dual_mov_b32 v2, s5
    dd 0xbf94ffff    ; 0a38c: s_barrier_wait 0xffff
    dd 0xbf880f9f    ; 0a390: s_wait_alu depctr_va_vdst(0)
    dd 0xd8f00000, 0x02000002    ; 0a394: ds_load_u16 v2, v2
    dd 0xd8f00000, 0x01000001    ; 0a39c: ds_load_u16 v1, v1
    dd 0xbfc60001    ; 0a3a4: s_wait_dscnt 0x1
    dd 0x7e040502    ; 0a3a8: v_readfirstlane_b32 s2, v2
    dd 0xbfc60000    ; 0a3ac: s_wait_dscnt 0x0
    dd 0x7e060501    ; 0a3b0: v_readfirstlane_b32 s3, v1
    dd 0x81020302    ; 0a3b4: s_add_co_i32 s2, s2, s3
    dd 0xbf870009    ; 0a3b8: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbf083f02    ; 0a3bc: s_cmp_gt_u32 s2, s63
    dd 0x980380c1    ; 0a3c0: s_cselect_b32 s3, -1, 0
    dd 0x8b067e46    ; 0a3c4: s_and_b32 s6, s70, exec_lo
    dd 0xbfa10223    ; 0a3c8: s_cbranch_scc0 547
    dd 0x8f000301    ; 0a3cc: s_nor_b32 s0, s1, s3
    dd 0xbf870009    ; 0a3d0: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe812000    ; 0a3d4: s_and_saveexec_b32 s1, s0
    dd 0xbfa508ba    ; 0a3d8: s_cbranch_execz 2234
    dd 0xd635000e, 0x04007c22    ; 0a3dc: v_mad_u32 v14, s34, s62, v0
    dd 0x8100ff3e, 0x0001ffff    ; 0a3e4: s_add_co_i32 s0, s62, 0x1ffff
    dd 0xbe81653e    ; 0a3ec: s_cvt_f32_u32 s1, s62
    dd 0x81823e80    ; 0a3f0: s_sub_co_i32 s2, 0, s62
    dd 0xca220080, 0x03000082    ; 0a3f4: v_dual_mov_b32 v3, 0 :: v_dual_lshlrev_b32 v0, 2, v0
    dd 0xbf8700a9    ; 0a3fc: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd6840001, 0x02010001    ; 0a400: v_s_rcp_f32 s1, s1
    dd 0xbf88ff83    ; 0a408: s_wait_alu depctr_vm_vsrc(0)
    dd 0x380200ff, 0x00011c00    ; 0a40c: v_or_b32_e32 v1, 0x11c00, v0
    dd 0x4a0400ff, 0x00011f00    ; 0a414: v_add_nc_u32_e32 v2, 0x11f00, v0
    dd 0x4a0800ff, 0x00011d80    ; 0a41c: v_add_nc_u32_e32 v4, 0x11d80, v0
    dd 0xbf870005    ; 0a424: s_delay_alu instid0(TRANS32_DEP_1)
    dd 0xa201ff01, 0x4f7ffffe    ; 0a428: s_mul_f32 s1, s1, 0x4f7ffffe
    dd 0xbf880f9f    ; 0a430: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d80000, 0x00000001    ; 0a434: ds_load_b32 v0, v1
    dd 0xd8d80000, 0x02000002    ; 0a43c: ds_load_b32 v2, v2
    dd 0xd8d80000, 0x0f000004    ; 0a444: ds_load_b32 v15, v4
    dd 0xbe816701    ; 0a44c: s_cvt_u32_f32 s1, s1
    dd 0xbf87049b    ; 0a450: s_delay_alu instid0(SALU_CYCLE_3) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x96020102    ; 0a454: s_mul_i32 s2, s2, s1
    dd 0x96820201    ; 0a458: s_mul_hi_u32 s2, s1, s2
    dd 0xbf870499    ; 0a45c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x81010201    ; 0a460: s_add_co_i32 s1, s1, s2
    dd 0x96810100    ; 0a464: s_mul_hi_u32 s1, s0, s1
    dd 0xbf8704b9    ; 0a468: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0x96023e01    ; 0a46c: s_mul_i32 s2, s1, s62
    dd 0x81038101    ; 0a470: s_add_co_i32 s3, s1, 1
    dd 0x81800200    ; 0a474: s_sub_co_i32 s0, s0, s2
    dd 0x81823e00    ; 0a478: s_sub_co_i32 s2, s0, s62
    dd 0xbfc60002    ; 0a47c: s_wait_dscnt 0x2
    dd 0xbf88ff8b    ; 0a480: s_wait_alu depctr_vm_vsrc(2)
    dd 0x30020081    ; 0a484: v_lshlrev_b32_e32 v1, 1, v0
    dd 0xbf093e00    ; 0a488: s_cmp_ge_u32 s0, s62
    dd 0x98010103    ; 0a48c: s_cselect_b32 s1, s3, s1
    dd 0x98000002    ; 0a490: s_cselect_b32 s0, s2, s0
    dd 0xbf88ff83    ; 0a494: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a0802ff, 0x00013a00    ; 0a498: v_add_nc_u32_e32 v4, 0x13a00, v1
    dd 0xbf881f9f    ; 0a4a0: s_wait_alu depctr_va_vdst(1)
    dd 0xd8f07400, 0x05000001    ; 0a4a4: ds_load_u16 v5, v1 offset:29696
    dd 0x81028101    ; 0a4ac: s_add_co_i32 s2, s1, 1
    dd 0xbf093e00    ; 0a4b0: s_cmp_ge_u32 s0, s62
    dd 0xbf880f9f    ; 0a4b4: s_wait_alu depctr_va_vdst(0)
    dd 0xd8f00000, 0x06000004    ; 0a4b8: ds_load_u16 v6, v4
    dd 0x98000102    ; 0a4c0: s_cselect_b32 s0, s2, s1
    dd 0xbf88ff83    ; 0a4c4: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd72c0004, 0x02021c00    ; 0a4c8: v_mul_lo_u32 v4, s0, v14
    dd 0xbfc60001    ; 0a4d0: s_wait_dscnt 0x1
    dd 0xbf870091    ; 0a4d4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf550091, 0x00040102, 0x05000504    ; 0a4d8: v_dual_lshrrev_b32 v4, 17, v4 :: v_dual_add_nc_u32 v5, v2, v5
    dd 0xcf552084, 0x0005008f, 0x10400502    ; 0a4e4: v_dual_lshrrev_b32 v2, 4, v5 :: v_dual_bitop2_b32 v16, 15, v5 bitop3:0x40
    dd 0xbfc60000    ; 0a4f0: s_wait_dscnt 0x0
    dd 0xbf870091    ; 0a4f4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a040d02    ; 0a4f8: v_add_nc_u32_e32 v2, v2, v6
    dd 0xd6fa000c, 0x00e9ff02, 0x000000d0    ; 0a4fc: v_mad_nc_u64_u32 v[12:13], v2, 0xd0, s[58:59]
    dd 0xbe84007e    ; 0a508: s_mov_b32 s4, exec_lo
    dd 0x7d942080    ; 0a50c: v_cmpx_eq_u32_e32 0, v16
    dd 0xbfa5006f    ; 0a510: s_cbranch_execz 111
    dd 0x4a0202ff, 0x00013400    ; 0a514: v_add_nc_u32_e32 v1, 0x13400, v1
    dd 0xbf880f9f    ; 0a51c: s_wait_alu depctr_va_vdst(0)
    dd 0xd8f00000, 0x01000001    ; 0a520: ds_load_u16 v1, v1
    dd 0xbfc60000    ; 0a528: s_wait_dscnt 0x0
    dd 0x4c100b01    ; 0a52c: v_sub_nc_u32_e32 v8, v1, v5
    dd 0xbf870001    ; 0a530: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7c981090    ; 0a534: v_cmp_gt_u32_e32 vcc_lo, 16, v8
    dd 0xbf88ff83    ; 0a538: s_wait_alu depctr_vm_vsrc(0)
    dd 0x26021090    ; 0a53c: v_min_u32_e32 v1, 16, v8
    dd 0xbf880f9f    ; 0a540: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x00000000, 0x0000000c    ; 0a544: global_store_b128 v[12:13], v[0:3], off
    dd 0xbfc50000    ; 0a550: s_wait_xcnt 0x0
    dd 0x8b7e6a7e    ; 0a554: s_and_b32 exec_lo, exec_lo, vcc_lo
    dd 0xbfa5005d    ; 0a558: s_cbranch_execz 93
    dd 0xbf88ff83    ; 0a55c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a000283    ; 0a560: v_add_nc_u32_e32 v0, 3, v1
    dd 0xbf8700a1    ; 0a564: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x3612009c    ; 0a568: v_and_b32_e32 v9, 28, v0
    dd 0xbe80007e    ; 0a56c: s_mov_b32 s0, exec_lo
    dd 0x7d980309    ; 0a570: v_cmpx_gt_u32_e32 v9, v1
    dd 0xbfa50022    ; 0a574: s_cbranch_execz 34
    dd 0x4c0a0309    ; 0a578: v_sub_nc_u32_e32 v5, v9, v1
    dd 0x7c981090    ; 0a57c: v_cmp_gt_u32_e32 vcc_lo, 16, v8
    dd 0x7e020280    ; 0a580: v_mov_b32_e32 v1, 0
    dd 0xbe810080    ; 0a584: s_mov_b32 s1, 0
    dd 0x02001090    ; 0a588: v_cndmask_b32_e32 v0, 16, v8, vcc_lo
    dd 0xbf870091    ; 0a58c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x30000082    ; 0a590: v_lshlrev_b32_e32 v0, 2, v0
    dd 0xd6fa0006, 0x0401ff02, 0x000000d0    ; 0a594: v_mad_nc_u64_u32 v[6:7], v2, 0xd0, v[0:1]
    dd 0xbf870091    ; 0a5a0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x500c0c3a    ; 0a5a4: v_add_nc_u64_e32 v[6:7], s[58:59], v[6:7]
    dd 0x500c0cff, 0x00000050    ; 0a5a8: v_add_nc_u64_e32 v[6:7], 0x50, v[6:7]
    dd 0xbf880f9f    ; 0a5b0: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850002    ; 0a5b4: s_clause 0x2
    dd 0xee06807c, 0x02000000, 0xffffc006    ; 0a5b8: global_store_b32 v[6:7], v4, off offset:-64
    dd 0xee06807c, 0x00800000, 0x00000006    ; 0a5c4: global_store_b32 v[6:7], v1, off
    dd 0xee06807c, 0x00800000, 0x00004006    ; 0a5d0: global_store_b32 v[6:7], v1, off offset:64
    dd 0xbfc50000    ; 0a5dc: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 0a5e0: s_wait_alu depctr_vm_vsrc(0)
    dd 0x500c0c84    ; 0a5e4: v_add_nc_u64_e32 v[6:7], 4, v[6:7]
    dd 0x4a0a0ac1    ; 0a5e8: v_add_nc_u32_e32 v5, -1, v5
    dd 0xbf8704a1    ; 0a5ec: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x7c940a80    ; 0a5f0: v_cmp_eq_u32_e32 vcc_lo, 0, v5
    dd 0x8c01016a    ; 0a5f4: s_or_b32 s1, vcc_lo, s1
    dd 0x917e017e    ; 0a5f8: s_and_not1_b32 exec_lo, exec_lo, s1
    dd 0xbfa6ffec    ; 0a5fc: s_cbranch_execnz 65516
    dd 0x8c7e007e    ; 0a600: s_or_b32 exec_lo, exec_lo, s0
    dd 0x7c981290    ; 0a604: v_cmp_gt_u32_e32 vcc_lo, 16, v9
    dd 0x8b7e6a7e    ; 0a608: s_and_b32 exec_lo, exec_lo, vcc_lo
    dd 0xbfa50030    ; 0a60c: s_cbranch_execz 48
    dd 0xcf210104, 0x000000c4, 0x11000905    ; 0a610: v_dual_mov_b32 v5, v4 :: v_dual_add_nc_u32 v17, -4, v9
    dd 0x7e0c0304    ; 0a61c: v_mov_b32_e32 v6, v4
    dd 0x7c981090    ; 0a620: v_cmp_gt_u32_e32 vcc_lo, 16, v8
    dd 0xcf208104, 0x00000080, 0x01000007    ; 0a624: v_dual_mov_b32 v7, v4 :: v_dual_mov_b32 v1, 0
    dd 0xbe800080    ; 0a630: s_mov_b32 s0, 0
    dd 0xbf8704c9    ; 0a634: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_3) | instid1(SALU_CYCLE_1)
    dd 0xbe810000    ; 0a638: s_mov_b32 s1, s0
    dd 0x02001090    ; 0a63c: v_cndmask_b32_e32 v0, 16, v8, vcc_lo
    dd 0xbe820000    ; 0a640: s_mov_b32 s2, s0
    dd 0xbe830000    ; 0a644: s_mov_b32 s3, s0
    dd 0x7e143a02    ; 0a648: v_mov_b64_e32 v[10:11], s[2:3]
    dd 0x7e103a00    ; 0a64c: v_mov_b64_e32 v[8:9], s[0:1]
    dd 0xd6460000, 0x02310500    ; 0a650: v_lshl_add_u32 v0, v0, 2, 12
    dd 0xbf870091    ; 0a658: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x360000ff, 0x000000f0    ; 0a65c: v_and_b32_e32 v0, 0xf0, v0
    dd 0xd6fa0000, 0x0401ff02, 0x000000d0    ; 0a664: v_mad_nc_u64_u32 v[0:1], v2, 0xd0, v[0:1]
    dd 0xbf870091    ; 0a670: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x5000003a    ; 0a674: v_add_nc_u64_e32 v[0:1], s[58:59], v[0:1]
    dd 0x500000ff, 0x00000050    ; 0a678: v_add_nc_u64_e32 v[0:1], 0x50, v[0:1]
    dd 0xbf880f9f    ; 0a680: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850002    ; 0a684: s_clause 0x2
    dd 0xee07407c, 0x02000000, 0xffffc000    ; 0a688: global_store_b128 v[0:1], v[4:7], off offset:-64
    dd 0xee07407c, 0x04000000, 0x00000000    ; 0a694: global_store_b128 v[0:1], v[8:11], off
    dd 0xee07407c, 0x04000000, 0x00004000    ; 0a6a0: global_store_b128 v[0:1], v[8:11], off offset:64
    dd 0xbfc50000    ; 0a6ac: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 0a6b0: s_wait_alu depctr_vm_vsrc(0)
    dd 0x50000090    ; 0a6b4: v_add_nc_u64_e32 v[0:1], 16, v[0:1]
    dd 0x4a222284    ; 0a6b8: v_add_nc_u32_e32 v17, 4, v17
    dd 0xbf8704a1    ; 0a6bc: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x7c92228b    ; 0a6c0: v_cmp_lt_u32_e32 vcc_lo, 11, v17
    dd 0x8c00006a    ; 0a6c4: s_or_b32 s0, vcc_lo, s0
    dd 0x917e007e    ; 0a6c8: s_and_not1_b32 exec_lo, exec_lo, s0
    dd 0xbfa6ffec    ; 0a6cc: s_cbranch_execnz 65516
    dd 0x8c7e047e    ; 0a6d0: s_or_b32 exec_lo, exec_lo, s4
    dd 0xbf88ff83    ; 0a6d4: s_wait_alu depctr_vm_vsrc(0)
    dd 0x30042082    ; 0a6d8: v_lshlrev_b32_e32 v2, 2, v16
    dd 0xbf870001    ; 0a6dc: s_delay_alu instid0(VALU_DEP_1)
    dd 0x5000050c    ; 0a6e0: v_add_nc_u64_e32 v[0:1], v[12:13], v[2:3]
    dd 0xbf880f9f    ; 0a6e4: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850002    ; 0a6e8: s_clause 0x2
    dd 0xee06807c, 0x02000000, 0x00001000    ; 0a6ec: global_store_b32 v[0:1], v4, off offset:16
    dd 0xee06807c, 0x07800000, 0x00005000    ; 0a6f8: global_store_b32 v[0:1], v15, off offset:80
    dd 0xee06807c, 0x07000000, 0x00009000    ; 0a704: global_store_b32 v[0:1], v14, off offset:144
    dd 0xbfb60003    ; 0a710: s_sendmsg sendmsg(MSG_DEALLOC_VGPRS)
    dd 0xbfb00000    ; 0a714: s_endpgm
    dd 0xbe804ec1    ; 0a718: s_barrier_signal -1
    dd 0xbf94ffff    ; 0a71c: s_barrier_wait 0xffff
    dd 0xbe92007e    ; 0a720: s_mov_b32 s18, exec_lo
    dd 0x7d880048    ; 0a724: v_cmpx_gt_i32_e32 s72, v0
    dd 0xbfa50635    ; 0a728: s_cbranch_execz 1589
    dd 0xbf88ff83    ; 0a72c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf408022, 0x00000080, 0x10000002    ; 0a730: v_dual_add_nc_u32 v2, s34, v0 :: v_dual_mov_b32 v16, 0
    dd 0x7e220280    ; 0a73c: v_mov_b32_e32 v17, 0
    dd 0xbe950080    ; 0a740: s_mov_b32 s21, 0
    dd 0xbf870002    ; 0a744: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd6fa000e, 0x02007b02    ; 0a748: v_mad_nc_u64_u32 v[14:15], v2, s61, 0
    dd 0xbe940015    ; 0a750: s_mov_b32 s20, s21
    dd 0xbe960015    ; 0a754: s_mov_b32 s22, s21
    dd 0xbe970015    ; 0a758: s_mov_b32 s23, s21
    dd 0xbe980015    ; 0a75c: s_mov_b32 s24, s21
    dd 0xbe990015    ; 0a760: s_mov_b32 s25, s21
    dd 0x3410049f    ; 0a764: v_ashrrev_i32_e32 v8, 31, v2
    dd 0x7e043a14    ; 0a768: v_mov_b64_e32 v[2:3], s[20:21]
    dd 0x7e083a16    ; 0a76c: v_mov_b64_e32 v[4:5], s[22:23]
    dd 0x7e0c3a18    ; 0a770: v_mov_b64_e32 v[6:7], s[24:25]
    dd 0xbf870114    ; 0a774: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd635000f, 0x043c7b08    ; 0a778: v_mad_u32 v15, v8, s61, v15
    dd 0x7e183b06    ; 0a780: v_mov_b64_e32 v[12:13], v[6:7]
    dd 0xbf870224    ; 0a784: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0x7e143b04    ; 0a788: v_mov_b64_e32 v[10:11], v[4:5]
    dd 0x7e103b02    ; 0a78c: v_mov_b64_e32 v[8:9], v[2:3]
    dd 0xd652000e, 0x00c9050e    ; 0a790: v_lshl_add_u64 v[14:15], v[14:15], 2, s[50:51]
    dd 0xbfa0002a    ; 0a798: s_branch 42
    dd 0x8c7e167e    ; 0a79c: s_or_b32 exec_lo, exec_lo, s22
    dd 0xd5010014, 0x01a90280    ; 0a7a0: v_cndmask_b32_e64 v20, 0, 1, vcc_lo
    dd 0x7c942685    ; 0a7a8: v_cmp_eq_u32_e32 vcc_lo, 5, v19
    dd 0xd44a0001, 0x02022684    ; 0a7ac: v_cmp_eq_u32_e64 s1, 4, v19
    dd 0xd44a0002, 0x02022683    ; 0a7b4: v_cmp_eq_u32_e64 s2, 3, v19
    dd 0xd44a0003, 0x02022682    ; 0a7bc: v_cmp_eq_u32_e64 s3, 2, v19
    dd 0xd44a0004, 0x02022681    ; 0a7c4: v_cmp_eq_u32_e64 s4, 1, v19
    dd 0xd44a0005, 0x02022680    ; 0a7cc: v_cmp_eq_u32_e64 s5, 0, v19
    dd 0x4a262911    ; 0a7d4: v_add_nc_u32_e32 v19, v17, v20
    dd 0xcf24910d, 0x6a12010c, 0x0c01120d    ; 0a7d8: v_dual_cndmask_b32 v13, v13, v18, vcc_lo :: v_dual_cndmask_b32 v12, v12, v18, s1
    dd 0xcf24910b, 0x0212010a, 0x0a03120b    ; 0a7e4: v_dual_cndmask_b32 v11, v11, v18, s2 :: v_dual_cndmask_b32 v10, v10, v18, s3
    dd 0xbf870004    ; 0a7f0: s_delay_alu instid0(VALU_DEP_4)
    dd 0xcf249109, 0x04120108, 0x08051209    ; 0a7f4: v_dual_cndmask_b32 v9, v9, v18, s4 :: v_dual_cndmask_b32 v8, v8, v18, s5
    dd 0xd5010007, 0x01a82907    ; 0a800: v_cndmask_b32_e64 v7, v7, s20, vcc_lo
    dd 0xd5010006, 0x00042906    ; 0a808: v_cndmask_b32_e64 v6, v6, s20, s1
    dd 0xd5010005, 0x00082905    ; 0a810: v_cndmask_b32_e64 v5, v5, s20, s2
    dd 0xd5010004, 0x000c2904    ; 0a818: v_cndmask_b32_e64 v4, v4, s20, s3
    dd 0xd5010003, 0x00102903    ; 0a820: v_cndmask_b32_e64 v3, v3, s20, s4
    dd 0xd5010002, 0x00142902    ; 0a828: v_cndmask_b32_e64 v2, v2, s20, s5
    dd 0x8c7e137e    ; 0a830: s_or_b32 exec_lo, exec_lo, s19
    dd 0x81148114    ; 0a834: s_add_co_i32 s20, s20, 1
    dd 0x7e220313    ; 0a838: v_mov_b32_e32 v17, v19
    dd 0xbf073d14    ; 0a83c: s_cmp_lg_u32 s20, s61
    dd 0xbfa10545    ; 0a840: s_cbranch_scc0 1349
    dd 0xbf870001    ; 0a844: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7c9a223e    ; 0a848: v_cmp_ne_u32_e32 vcc_lo, s62, v17
    dd 0x4a2422c1    ; 0a84c: v_add_nc_u32_e32 v18, -1, v17
    dd 0x84828214    ; 0a850: s_lshl_b64 s[2:3], s[20:21], 2
    dd 0x7e26023e    ; 0a854: v_mov_b32_e32 v19, s62
    dd 0xbf88ff83    ; 0a858: s_wait_alu depctr_vm_vsrc(0)
    dd 0x50281c02    ; 0a85c: v_add_nc_u64_e32 v[20:21], s[2:3], v[14:15]
    dd 0xa9820230    ; 0a860: s_add_nc_u64 s[2:3], s[48:49], s[2:3]
    dd 0xd44a0001, 0x02022481    ; 0a864: v_cmp_eq_u32_e64 s1, 1, v18
    dd 0xbf887f9f    ; 0a86c: s_wait_alu depctr_va_vdst(7)
    dd 0xee050002, 0x00000016, 0x00000010    ; 0a870: global_load_b32 v22, v16, s[2:3]
    dd 0xbfc50000    ; 0a87c: s_wait_xcnt 0x0
    dd 0xd44a0002, 0x02022482    ; 0a880: v_cmp_eq_u32_e64 s2, 2, v18
    dd 0xd44a0003, 0x02022483    ; 0a888: v_cmp_eq_u32_e64 s3, 3, v18
    dd 0xbf883f9f    ; 0a890: s_wait_alu depctr_va_vdst(3)
    dd 0xee05007c, 0x00000014, 0x00000014    ; 0a894: global_load_b32 v20, v[20:21], off
    dd 0xd44a0004, 0x02022484    ; 0a8a0: v_cmp_eq_u32_e64 s4, 4, v18
    dd 0xd44a0005, 0x02022485    ; 0a8a8: v_cmp_eq_u32_e64 s5, 5, v18
    dd 0xd5010012, 0x00061308    ; 0a8b0: v_cndmask_b32_e64 v18, v8, v9, s1
    dd 0xbf870091    ; 0a8b8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010012, 0x000a1512    ; 0a8bc: v_cndmask_b32_e64 v18, v18, v10, s2
    dd 0xd5010012, 0x000e1712    ; 0a8c4: v_cndmask_b32_e64 v18, v18, v11, s3
    dd 0xbf8700a1    ; 0a8cc: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd5010012, 0x00121912    ; 0a8d0: v_cndmask_b32_e64 v18, v18, v12, s4
    dd 0xbfc00000    ; 0a8d8: s_wait_loadcnt 0x0
    dd 0xcf244112, 0x050d0114, 0x12001615    ; 0a8dc: v_dual_cndmask_b32 v21, v18, v13, s5 :: v_dual_add_f32 v18, v20, v22
    dd 0xbf8704a1    ; 0a8e8: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xd4140001, 0x02022b12    ; 0a8ec: v_cmp_gt_f32_e64 s1, v18, v21
    dd 0x8c01016a    ; 0a8f4: s_or_b32 s1, vcc_lo, s1
    dd 0xbe932001    ; 0a8f8: s_and_saveexec_b32 s19, s1
    dd 0xbfa5ffcc    ; 0a8fc: s_cbranch_execz 65484
    dd 0x7c88223e    ; 0a900: v_cmp_gt_i32_e32 vcc_lo, s62, v17
    dd 0xd4430001, 0x0202223e    ; 0a904: v_cmp_le_i32_e64 s1, s62, v17
    dd 0xbf870091    ; 0a90c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5227c13, 0x00062280    ; 0a910: v_subrev_co_ci_u32_e64 v19, null, 0, v17, s1
    dd 0xd4410001, 0x02022680    ; 0a918: v_cmp_lt_i32_e64 s1, 0, v19
    dd 0xbf88ff83    ; 0a920: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a2826c1    ; 0a924: v_add_nc_u32_e32 v20, -1, v19
    dd 0xbf870001    ; 0a928: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd44a0002, 0x02022881    ; 0a92c: v_cmp_eq_u32_e64 s2, 1, v20
    dd 0xd44a0003, 0x02022882    ; 0a934: v_cmp_eq_u32_e64 s3, 2, v20
    dd 0xd44a0004, 0x02022883    ; 0a93c: v_cmp_eq_u32_e64 s4, 3, v20
    dd 0xd44a0005, 0x02022884    ; 0a944: v_cmp_eq_u32_e64 s5, 4, v20
    dd 0xd44a0006, 0x02022885    ; 0a94c: v_cmp_eq_u32_e64 s6, 5, v20
    dd 0xd5010014, 0x000a1308    ; 0a954: v_cndmask_b32_e64 v20, v8, v9, s2
    dd 0xbf870091    ; 0a95c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010014, 0x000e1514    ; 0a960: v_cndmask_b32_e64 v20, v20, v10, s3
    dd 0xd5010014, 0x00121714    ; 0a968: v_cndmask_b32_e64 v20, v20, v11, s4
    dd 0xbf870091    ; 0a970: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010014, 0x00161914    ; 0a974: v_cndmask_b32_e64 v20, v20, v12, s5
    dd 0xd5010014, 0x001a1b14    ; 0a97c: v_cndmask_b32_e64 v20, v20, v13, s6
    dd 0xbf8704a1    ; 0a984: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xd4140002, 0x02022912    ; 0a988: v_cmp_gt_f32_e64 s2, v18, v20
    dd 0x8b010201    ; 0a990: s_and_b32 s1, s1, s2
    dd 0xbe962001    ; 0a994: s_and_saveexec_b32 s22, s1
    dd 0xbfa5ff80    ; 0a998: s_cbranch_execz 65408
    dd 0xbe970080    ; 0a99c: s_mov_b32 s23, 0
    dd 0x7e280313    ; 0a9a0: v_mov_b32_e32 v20, v19
    dd 0xbf870001    ; 0a9a4: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4a2628c1    ; 0a9a8: v_add_nc_u32_e32 v19, -1, v20
    dd 0xd44a0001, 0x02022885    ; 0a9ac: v_cmp_eq_u32_e64 s1, 5, v20
    dd 0xd44a0002, 0x02022884    ; 0a9b4: v_cmp_eq_u32_e64 s2, 4, v20
    dd 0xd44a0003, 0x02022883    ; 0a9bc: v_cmp_eq_u32_e64 s3, 3, v20
    dd 0xd44a0004, 0x02022882    ; 0a9c4: v_cmp_eq_u32_e64 s4, 2, v20
    dd 0xd44a0005, 0x02022881    ; 0a9cc: v_cmp_eq_u32_e64 s5, 1, v20
    dd 0xd44a0006, 0x02022880    ; 0a9d4: v_cmp_eq_u32_e64 s6, 0, v20
    dd 0xd44c0007, 0x02022882    ; 0a9dc: v_cmp_gt_u32_e64 s7, 2, v20
    dd 0x4a2828c2    ; 0a9e4: v_add_nc_u32_e32 v20, -2, v20
    dd 0xd44a0008, 0x02022681    ; 0a9e8: v_cmp_eq_u32_e64 s8, 1, v19
    dd 0xd44a0009, 0x02022682    ; 0a9f0: v_cmp_eq_u32_e64 s9, 2, v19
    dd 0xd44a000a, 0x02022683    ; 0a9f8: v_cmp_eq_u32_e64 s10, 3, v19
    dd 0xd44a000b, 0x02022684    ; 0aa00: v_cmp_eq_u32_e64 s11, 4, v19
    dd 0xd44a000c, 0x02022685    ; 0aa08: v_cmp_eq_u32_e64 s12, 5, v19
    dd 0xd44a000d, 0x02022881    ; 0aa10: v_cmp_eq_u32_e64 s13, 1, v20
    dd 0xd44a000e, 0x02022882    ; 0aa18: v_cmp_eq_u32_e64 s14, 2, v20
    dd 0xd44a000f, 0x02022883    ; 0aa20: v_cmp_eq_u32_e64 s15, 3, v20
    dd 0xd44a0010, 0x02022884    ; 0aa28: v_cmp_eq_u32_e64 s16, 4, v20
    dd 0xd44a0011, 0x02022885    ; 0aa30: v_cmp_eq_u32_e64 s17, 5, v20
    dd 0xcf249108, 0x08090102, 0x15080314    ; 0aa38: v_dual_cndmask_b32 v20, v8, v9, s8 :: v_dual_cndmask_b32 v21, v2, v3, s8
    dd 0xbf870091    ; 0aa44: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf249114, 0x090a0115, 0x15090414    ; 0aa48: v_dual_cndmask_b32 v20, v20, v10, s9 :: v_dual_cndmask_b32 v21, v21, v4, s9
    dd 0xcf249114, 0x0a0b0115, 0x150a0514    ; 0aa54: v_dual_cndmask_b32 v20, v20, v11, s10 :: v_dual_cndmask_b32 v21, v21, v5, s10
    dd 0xbf870091    ; 0aa60: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf249114, 0x0b0c0115, 0x150b0614    ; 0aa64: v_dual_cndmask_b32 v20, v20, v12, s11 :: v_dual_cndmask_b32 v21, v21, v6, s11
    dd 0xcf249114, 0x0c0d0115, 0x150c0714    ; 0aa70: v_dual_cndmask_b32 v20, v20, v13, s12 :: v_dual_cndmask_b32 v21, v21, v7, s12
    dd 0xbf870231    ; 0aa7c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_4)
    dd 0xcf24910d, 0x0114010c, 0x0c02140d    ; 0aa80: v_dual_cndmask_b32 v13, v13, v20, s1 :: v_dual_cndmask_b32 v12, v12, v20, s2
    dd 0xcf24910b, 0x0314010a, 0x0a04140b    ; 0aa8c: v_dual_cndmask_b32 v11, v11, v20, s3 :: v_dual_cndmask_b32 v10, v10, v20, s4
    dd 0xcf249109, 0x05140108, 0x08061409    ; 0aa98: v_dual_cndmask_b32 v9, v9, v20, s5 :: v_dual_cndmask_b32 v8, v8, v20, s6
    dd 0xcf249107, 0x01150106, 0x06021507    ; 0aaa4: v_dual_cndmask_b32 v7, v7, v21, s1 :: v_dual_cndmask_b32 v6, v6, v21, s2
    dd 0xcf249105, 0x03150104, 0x04041505    ; 0aab0: v_dual_cndmask_b32 v5, v5, v21, s3 :: v_dual_cndmask_b32 v4, v4, v21, s4
    dd 0xcf249103, 0x05150102, 0x02061503    ; 0aabc: v_dual_cndmask_b32 v3, v3, v21, s5 :: v_dual_cndmask_b32 v2, v2, v21, s6
    dd 0xbf870094    ; 0aac8: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010014, 0x00361308    ; 0aacc: v_cndmask_b32_e64 v20, v8, v9, s13
    dd 0xd5010014, 0x003a1514    ; 0aad4: v_cndmask_b32_e64 v20, v20, v10, s14
    dd 0xbf870091    ; 0aadc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010014, 0x003e1714    ; 0aae0: v_cndmask_b32_e64 v20, v20, v11, s15
    dd 0xd5010014, 0x00421914    ; 0aae8: v_cndmask_b32_e64 v20, v20, v12, s16
    dd 0xbf870091    ; 0aaf0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010014, 0x00461b14    ; 0aaf4: v_cndmask_b32_e64 v20, v20, v13, s17
    dd 0xd41b0001, 0x02022912    ; 0aafc: v_cmp_ngt_f32_e64 s1, v18, v20
    dd 0x8c010107    ; 0ab04: s_or_b32 s1, s7, s1
    dd 0xbf870499    ; 0ab08: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8b01017e    ; 0ab0c: s_and_b32 s1, exec_lo, s1
    dd 0x8c171701    ; 0ab10: s_or_b32 s23, s1, s23
    dd 0xbf870009    ; 0ab14: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x917e177e    ; 0ab18: s_and_not1_b32 exec_lo, exec_lo, s23
    dd 0xbfa6ffa0    ; 0ab1c: s_cbranch_execnz 65440
    dd 0x8c7e177e    ; 0ab20: s_or_b32 exec_lo, exec_lo, s23
    dd 0xbfa0ff1d    ; 0ab24: s_branch 65309
    dd 0xbe832000    ; 0ab28: s_and_saveexec_b32 s3, s0
    dd 0xbfa50020    ; 0ab2c: s_cbranch_execz 32
    dd 0xbf88ff83    ; 0ab30: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd71f0001, 0x0201007e    ; 0ab34: v_mbcnt_lo_u32_b32 v1, exec_lo, 0
    dd 0xbe86007e    ; 0ab3c: s_mov_b32 s6, exec_lo
    dd 0xbe85007e    ; 0ab40: s_mov_b32 s5, exec_lo
    dd 0xbf870001    ; 0ab44: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d940280    ; 0ab48: v_cmpx_eq_u32_e32 0, v1
    dd 0xbfa50008    ; 0ab4c: s_cbranch_execz 8
    dd 0x7e040280    ; 0ab50: v_mov_b32_e32 v2, 0
    dd 0xbe861806    ; 0ab54: s_bcnt1_i32_b32 s6, s6
    dd 0xbf870009    ; 0ab58: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x7e060206    ; 0ab5c: v_mov_b32_e32 v3, s6
    dd 0xbf880f9f    ; 0ab60: s_wait_alu depctr_va_vdst(0)
    dd 0xee0d4034, 0x01980002, 0x00000002    ; 0ab64: global_atomic_add_u32 v2, v2, v3, s[52:53] th:TH_ATOMIC_RETURN scope:SCOPE_DEV
    dd 0xbfc50000    ; 0ab70: s_wait_xcnt 0x0
    dd 0x8c7e057e    ; 0ab74: s_or_b32 exec_lo, exec_lo, s5
    dd 0xbfc00000    ; 0ab78: s_wait_loadcnt 0x0
    dd 0x7e0a0502    ; 0ab7c: v_readfirstlane_b32 s5, v2
    dd 0xbf88ff83    ; 0ab80: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e0402ff, 0x0004b400    ; 0ab84: v_mov_b32_e32 v2, 0x4b400
    dd 0x8106c102    ; 0ab8c: s_add_co_i32 s6, s2, -1
    dd 0x4a020205    ; 0ab90: v_add_nc_u32_e32 v1, s5, v1
    dd 0xbf870001    ; 0ab94: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7c940206    ; 0ab98: v_cmp_eq_u32_e32 vcc_lo, s6, v1
    dd 0xd5010001, 0x01a90280    ; 0ab9c: v_cndmask_b32_e64 v1, 0, 1, vcc_lo
    dd 0xbf880f9f    ; 0aba4: s_wait_alu depctr_va_vdst(0)
    dd 0xd8340000, 0x00000102    ; 0aba8: ds_store_b32 v2, v1
    dd 0x8c7e037e    ; 0abb0: s_or_b32 exec_lo, exec_lo, s3
    dd 0xbfc90000    ; 0abb4: s_wait_storecnt_dscnt 0x0
    dd 0xbe804ec1    ; 0abb8: s_barrier_signal -1
    dd 0xbf88ff83    ; 0abbc: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e0202ff, 0x0004b400    ; 0abc0: v_mov_b32_e32 v1, 0x4b400
    dd 0xbf94ffff    ; 0abc8: s_barrier_wait 0xffff
    dd 0xbf880f9f    ; 0abcc: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d80000, 0x01000001    ; 0abd0: ds_load_b32 v1, v1
    dd 0xbfc60000    ; 0abd8: s_wait_dscnt 0x0
    dd 0x7c940280    ; 0abdc: v_cmp_eq_u32_e32 vcc_lo, 0, v1
    dd 0xbfa3f873    ; 0abe0: s_cbranch_vccz 63603
    dd 0xbfa006b7    ; 0abe4: s_branch 1719
    dd 0xbe820080    ; 0abe8: s_mov_b32 s2, 0
    dd 0xbe832000    ; 0abec: s_and_saveexec_b32 s3, s0
    dd 0xbfa5057d    ; 0abf0: s_cbranch_execz 1405
    dd 0xbf88ff83    ; 0abf4: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e020280    ; 0abf8: v_mov_b32_e32 v1, 0
    dd 0xbf04813d    ; 0abfc: s_cmp_lt_i32 s61, 1
    dd 0xbfa20012    ; 0ac00: s_cbranch_scc1 18
    dd 0xbe8400ff, 0x00013700    ; 0ac04: s_mov_b32 s4, 0x13700
    dd 0xbe85003d    ; 0ac0c: s_mov_b32 s5, s61
    dd 0xbf870009    ; 0ac10: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8105c105    ; 0ac14: s_add_co_i32 s5, s5, -1
    dd 0xbfc00000    ; 0ac18: s_wait_loadcnt 0x0
    dd 0x7e040204    ; 0ac1c: v_mov_b32_e32 v2, s4
    dd 0x81048204    ; 0ac20: s_add_co_i32 s4, s4, 2
    dd 0xbf068005    ; 0ac24: s_cmp_eq_u32 s5, 0
    dd 0xbf880f9f    ; 0ac28: s_wait_alu depctr_va_vdst(0)
    dd 0xd8f00000, 0x03000002    ; 0ac2c: ds_load_u16 v3, v2
    dd 0xd87c0300, 0x00000102    ; 0ac34: ds_store_b16 v2, v1 offset:768
    dd 0xbfc60001    ; 0ac3c: s_wait_dscnt 0x1
    dd 0xbf88ff83    ; 0ac40: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a020701    ; 0ac44: v_add_nc_u32_e32 v1, v1, v3
    dd 0xbfa1fff1    ; 0ac48: s_cbranch_scc0 65521
    dd 0x8b077e0c    ; 0ac4c: s_and_b32 s7, s12, exec_lo
    dd 0x8c7e037e    ; 0ac50: s_or_b32 exec_lo, exec_lo, s3
    dd 0xbfa0fd01    ; 0ac54: s_branch 64769
    dd 0x8b6a037e    ; 0ac58: s_and_b32 vcc_lo, exec_lo, s3
    dd 0xbfa40691    ; 0ac5c: s_cbranch_vccnz 1681
    dd 0xbf04ff1a, 0x00000101    ; 0ac60: s_cmp_lt_i32 s26, 0x101
    dd 0x960d3c3e    ; 0ac68: s_mul_i32 s13, s62, s60
    dd 0x96063d21    ; 0ac6c: s_mul_i32 s6, s33, s61
    dd 0xbe870080    ; 0ac70: s_mov_b32 s7, 0
    dd 0xbe81653e    ; 0ac74: s_cvt_f32_u32 s1, s62
    dd 0x980c80c1    ; 0ac78: s_cselect_b32 s12, -1, 0
    dd 0xbf0aff02, 0x000001c9    ; 0ac7c: s_cmp_lt_u32 s2, 0x1c9
    dd 0xbf870009    ; 0ac84: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xd6840001, 0x02010001    ; 0ac88: v_s_rcp_f32 s1, s1
    dd 0x980e80c1    ; 0ac90: s_cselect_b32 s14, -1, 0
    dd 0xbf04ff0d, 0x00000601    ; 0ac94: s_cmp_lt_i32 s13, 0x601
    dd 0x980f80c1    ; 0ac9c: s_cselect_b32 s15, -1, 0
    dd 0x84828206    ; 0aca0: s_lshl_b64 s[2:3], s[6:7], 2
    dd 0x8106ff3e, 0x0001ffff    ; 0aca4: s_add_co_i32 s6, s62, 0x1ffff
    dd 0x81873e80    ; 0acac: s_sub_co_i32 s7, 0, s62
    dd 0x8b0c0f0c    ; 0acb0: s_and_b32 s12, s12, s15
    dd 0xa98a020a    ; 0acb4: s_add_nc_u64 s[10:11], s[10:11], s[2:3]
    dd 0x8b0e0e0c    ; 0acb8: s_and_b32 s14, s12, s14
    dd 0xa201ff01, 0x4f7ffffe    ; 0acbc: s_mul_f32 s1, s1, 0x4f7ffffe
    dd 0xbf87059b    ; 0acc4: s_delay_alu instid0(SALU_CYCLE_3) | instskip(NEXT) | instid1(SALU_CYCLE_3)
    dd 0xbe816701    ; 0acc8: s_cvt_u32_f32 s1, s1
    dd 0x96070107    ; 0accc: s_mul_i32 s7, s7, s1
    dd 0xbf870499    ; 0acd0: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x96870701    ; 0acd4: s_mul_hi_u32 s7, s1, s7
    dd 0x81010701    ; 0acd8: s_add_co_i32 s1, s1, s7
    dd 0xbf870499    ; 0acdc: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x96810106    ; 0ace0: s_mul_hi_u32 s1, s6, s1
    dd 0x96073e01    ; 0ace4: s_mul_i32 s7, s1, s62
    dd 0x810c8101    ; 0ace8: s_add_co_i32 s12, s1, 1
    dd 0x81860706    ; 0acec: s_sub_co_i32 s6, s6, s7
    dd 0xbf870009    ; 0acf0: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x81873e06    ; 0acf4: s_sub_co_i32 s7, s6, s62
    dd 0xbf093e06    ; 0acf8: s_cmp_ge_u32 s6, s62
    dd 0x9801010c    ; 0acfc: s_cselect_b32 s1, s12, s1
    dd 0x98060607    ; 0ad00: s_cselect_b32 s6, s7, s6
    dd 0x81078101    ; 0ad04: s_add_co_i32 s7, s1, 1
    dd 0xbf093e06    ; 0ad08: s_cmp_ge_u32 s6, s62
    dd 0x980c0107    ; 0ad0c: s_cselect_b32 s12, s7, s1
    dd 0x8b017e0e    ; 0ad10: s_and_b32 s1, s14, exec_lo
    dd 0xbfa10538    ; 0ad14: s_cbranch_scc0 1336
    dd 0xbf04810d    ; 0ad18: s_cmp_lt_i32 s13, 1
    dd 0xbfa205fa    ; 0ad1c: s_cbranch_scc1 1530
    dd 0xbf88ff83    ; 0ad20: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd72c0001, 0x0202000c    ; 0ad24: v_mul_lo_u32 v1, s12, v0
    dd 0x30040082    ; 0ad2c: v_lshlrev_b32_e32 v2, 2, v0
    dd 0xa9820232    ; 0ad30: s_add_nc_u64 s[2:3], s[50:51], s[2:3]
    dd 0x7e060280    ; 0ad34: v_mov_b32_e32 v3, 0
    dd 0x84068a0c    ; 0ad38: s_lshl_b32 s6, s12, 10
    dd 0x381000ff, 0x00000300    ; 0ad3c: v_or_b32_e32 v8, 0x300, v0
    dd 0xbe870080    ; 0ad44: s_mov_b32 s7, 0
    dd 0x381200ff, 0x00000200    ; 0ad48: v_or_b32_e32 v9, 0x200, v0
    dd 0x50080436    ; 0ad50: v_add_nc_u64_e32 v[4:5], s[54:55], v[2:3]
    dd 0x500c0438    ; 0ad54: v_add_nc_u64_e32 v[6:7], s[56:57], v[2:3]
    dd 0xd72c000a, 0x0202100c    ; 0ad58: v_mul_lo_u32 v10, s12, v8
    dd 0xbe8e0080    ; 0ad60: s_mov_b32 s14, 0
    dd 0xd72c000b, 0x0202120c    ; 0ad64: v_mul_lo_u32 v11, s12, v9
    dd 0x381a00ff, 0x00000100    ; 0ad6c: v_or_b32_e32 v13, 0x100, v0
    dd 0xa9820802    ; 0ad74: s_add_nc_u64 s[2:3], s[2:3], s[8:9]
    dd 0x7e180302    ; 0ad78: v_mov_b32_e32 v12, v2
    dd 0x50100402    ; 0ad7c: v_add_nc_u64_e32 v[8:9], s[2:3], v[2:3]
    dd 0xbf870003    ; 0ad80: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd72c000d, 0x02021a0c    ; 0ad84: v_mul_lo_u32 v13, s12, v13
    dd 0xbfa0000d    ; 0ad8c: s_branch 13
    dd 0x8c7e017e    ; 0ad90: s_or_b32 exec_lo, exec_lo, s1
    dd 0x500808ff, 0x00001000    ; 0ad94: v_add_nc_u64_e32 v[4:5], 0x1000, v[4:5]
    dd 0x500c0cff, 0x00001000    ; 0ad9c: v_add_nc_u64_e32 v[6:7], 0x1000, v[6:7]
    dd 0x501010ff, 0x00001000    ; 0ada4: v_add_nc_u64_e32 v[8:9], 0x1000, v[8:9]
    dd 0xb78e0400    ; 0adac: s_addk_co_i32 s14, 0x400
    dd 0x81070607    ; 0adb0: s_add_co_i32 s7, s7, s6
    dd 0x4a1818ff, 0x00001000    ; 0adb4: v_add_nc_u32_e32 v12, 0x1000, v12
    dd 0xbf040d0e    ; 0adbc: s_cmp_lt_i32 s14, s13
    dd 0xbfa105d1    ; 0adc0: s_cbranch_scc0 1489
    dd 0xbf88ff83    ; 0adc4: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a32000e    ; 0adc8: v_add_nc_u32_e32 v25, s14, v0
    dd 0xbf8701c1    ; 0adcc: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_3)
    dd 0xd4440003, 0x0202320d    ; 0add0: v_cmp_gt_i32_e64 s3, s13, v25
    dd 0x4a2832ff, 0x00000100    ; 0add8: v_add_nc_u32_e32 v20, 0x100, v25
    dd 0x4a1e32ff, 0x00000200    ; 0ade0: v_add_nc_u32_e32 v15, 0x200, v25
    dd 0x4a1c32ff, 0x00000300    ; 0ade8: v_add_nc_u32_e32 v14, 0x300, v25
    dd 0xd4440002, 0x0202280d    ; 0adf0: v_cmp_gt_i32_e64 s2, s13, v20
    dd 0xbf870193    ; 0adf8: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd4440001, 0x02021e0d    ; 0adfc: v_cmp_gt_i32_e64 s1, s13, v15
    dd 0x7c881c0d    ; 0ae04: v_cmp_gt_i32_e32 vcc_lo, s13, v14
    dd 0xbfc00002    ; 0ae08: s_wait_loadcnt 0x2
    dd 0xbf8700a3    ; 0ae0c: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd5010002, 0x000a2880    ; 0ae10: v_cndmask_b32_e64 v2, 0, v20, s2
    dd 0xbfc00000    ; 0ae18: s_wait_loadcnt 0x0
    dd 0x3e200482    ; 0ae1c: v_lshlrev_b64_e32 v[16:17], 2, v[2:3]
    dd 0xd5010002, 0x00061e80    ; 0ae20: v_cndmask_b32_e64 v2, 0, v15, s1
    dd 0xbf870191    ; 0ae28: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x3e240482    ; 0ae2c: v_lshlrev_b64_e32 v[18:19], 2, v[2:3]
    dd 0x50342036    ; 0ae30: v_add_nc_u64_e32 v[26:27], s[54:55], v[16:17]
    dd 0xbfc60002    ; 0ae34: s_wait_dscnt 0x2
    dd 0x5038200a    ; 0ae38: v_add_nc_u64_e32 v[28:29], s[10:11], v[16:17]
    dd 0x50202038    ; 0ae3c: v_add_nc_u64_e32 v[16:17], s[56:57], v[16:17]
    dd 0x02041c80    ; 0ae40: v_cndmask_b32_e32 v2, 0, v14, vcc_lo
    dd 0x503c2436    ; 0ae44: v_add_nc_u64_e32 v[30:31], s[54:55], v[18:19]
    dd 0x5040240a    ; 0ae48: v_add_nc_u64_e32 v[32:33], s[10:11], v[18:19]
    dd 0x50442438    ; 0ae4c: v_add_nc_u64_e32 v[34:35], s[56:57], v[18:19]
    dd 0xbf870004    ; 0ae50: s_delay_alu instid0(VALU_DEP_4)
    dd 0x3e480482    ; 0ae54: v_lshlrev_b64_e32 v[36:37], 2, v[2:3]
    dd 0xbf880f9f    ; 0ae58: s_wait_alu depctr_va_vdst(0)
    dd 0xee05007c, 0x00000016, 0x0000001a    ; 0ae5c: global_load_b32 v22, v[26:27], off
    dd 0xee05007c, 0x00000017, 0x0000001c    ; 0ae68: global_load_b32 v23, v[28:29], off
    dd 0xee05007c, 0x00000018, 0x00000010    ; 0ae74: global_load_b32 v24, v[16:17], off
    dd 0xee05007c, 0x00000012, 0x0000001e    ; 0ae80: global_load_b32 v18, v[30:31], off
    dd 0xee05007c, 0x00000013, 0x00000020    ; 0ae8c: global_load_b32 v19, v[32:33], off
    dd 0xbfc50004    ; 0ae98: s_wait_xcnt 0x4
    dd 0xbf88ff93    ; 0ae9c: s_wait_alu depctr_vm_vsrc(4)
    dd 0x50344836    ; 0aea0: v_add_nc_u64_e32 v[26:27], s[54:55], v[36:37]
    dd 0xbfc50003    ; 0aea4: s_wait_xcnt 0x3
    dd 0xbf88ff8f    ; 0aea8: s_wait_alu depctr_vm_vsrc(3)
    dd 0x5038480a    ; 0aeac: v_add_nc_u64_e32 v[28:29], s[10:11], v[36:37]
    dd 0xbfc50001    ; 0aeb0: s_wait_xcnt 0x1
    dd 0xbf88ff87    ; 0aeb4: s_wait_alu depctr_vm_vsrc(1)
    dd 0x503c4838    ; 0aeb8: v_add_nc_u64_e32 v[30:31], s[56:57], v[36:37]
    dd 0xee05007c, 0x00000015, 0x00000022    ; 0aebc: global_load_b32 v21, v[34:35], off
    dd 0xbf882f9f    ; 0aec8: s_wait_alu depctr_va_vdst(2)
    dd 0xee05007c, 0x00000002, 0x0000001a    ; 0aecc: global_load_b32 v2, v[26:27], off
    dd 0xbf881f9f    ; 0aed8: s_wait_alu depctr_va_vdst(1)
    dd 0xee05007c, 0x00000010, 0x0000001c    ; 0aedc: global_load_b32 v16, v[28:29], off
    dd 0xbf880f9f    ; 0aee8: s_wait_alu depctr_va_vdst(0)
    dd 0xee05007c, 0x00000011, 0x0000001e    ; 0aeec: global_load_b32 v17, v[30:31], off
    dd 0xbfc50000    ; 0aef8: s_wait_xcnt 0x0
    dd 0xbe882003    ; 0aefc: s_and_saveexec_b32 s8, s3
    dd 0xbfa5004b    ; 0af00: s_cbranch_execz 75
    dd 0xbf88ff8b    ; 0af04: s_wait_alu depctr_vm_vsrc(2)
    dd 0xee05007c, 0x0000001a, 0x00000004    ; 0af08: global_load_b32 v26, v[4:5], off
    dd 0xee05007c, 0x0000001b, 0x00000006    ; 0af14: global_load_b32 v27, v[6:7], off
    dd 0xbf88ff8f    ; 0af20: s_wait_alu depctr_vm_vsrc(3)
    dd 0xee05007c, 0x0000001d, 0x00000008    ; 0af24: global_load_b32 v29, v[8:9], off
    dd 0x4a380207    ; 0af30: v_add_nc_u32_e32 v28, s7, v1
    dd 0xbfc00002    ; 0af34: s_wait_loadcnt 0x2
    dd 0xbf88ff8f    ; 0af38: s_wait_alu depctr_vm_vsrc(3)
    dd 0xbf870091    ; 0af3c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf551095, 0x001c0081, 0x1e001a1c    ; 0af40: v_dual_lshrrev_b32 v28, 21, v28 :: v_dual_lshlrev_b32 v30, 1, v26
    dd 0xd60b001c, 0x0479ff1c, 0x00000300    ; 0af4c: v_mad_u32_u24 v28, v28, 0x300, v30
    dd 0x4a3c3cff, 0x00013400    ; 0af58: v_add_nc_u32_e32 v30, 0x13400, v30
    dd 0xbf881f9f    ; 0af60: s_wait_alu depctr_va_vdst(1)
    dd 0xd8f07400, 0x1f00001c    ; 0af64: ds_load_u16 v31, v28 offset:29696
    dd 0xbf880f9f    ; 0af6c: s_wait_alu depctr_va_vdst(0)
    dd 0xd8f00600, 0x2000001e    ; 0af70: ds_load_u16 v32, v30 offset:1536
    dd 0xbf88ff83    ; 0af78: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd8f00000, 0x1c00001e    ; 0af7c: ds_load_u16 v28, v30
    dd 0xbfc00001    ; 0af84: s_wait_loadcnt 0x1
    dd 0xd834e420, 0x00001b0c    ; 0af88: ds_store_b32 v12, v27 offset:58400
    dd 0xbfc80003    ; 0af90: s_wait_loadcnt_dscnt 0x3
    dd 0xbf88ff83    ; 0af94: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a363f1d    ; 0af98: v_add_nc_u32_e32 v27, v29, v31
    dd 0xbf8700a1    ; 0af9c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xcf552084, 0x001b008f, 0x21401b1d    ; 0afa0: v_dual_lshrrev_b32 v29, 4, v27 :: v_dual_bitop2_b32 v33, 15, v27 bitop3:0x40
    dd 0xbfc60002    ; 0afac: s_wait_dscnt 0x2
    dd 0x4a3c411d    ; 0afb0: v_add_nc_u32_e32 v30, v29, v32
    dd 0xbf870112    ; 0afb4: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd44a0003, 0x02024280    ; 0afb8: v_cmp_eq_u32_e64 s3, 0, v33
    dd 0x303e3c85    ; 0afc0: v_lshlrev_b32_e32 v31, 5, v30
    dd 0xbf870001    ; 0afc4: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd6560020, 0x047d0321    ; 0afc8: v_lshl_or_b32 v32, v33, 1, v31
    dd 0xbf880f9f    ; 0afd0: s_wait_alu depctr_va_vdst(0)
    dd 0xd87ca400, 0x00001920    ; 0afd4: ds_store_b16 v32, v25 offset:41984
    dd 0xbfc50000    ; 0afdc: s_wait_xcnt 0x0
    dd 0x8b7e037e    ; 0afe0: s_and_b32 exec_lo, exec_lo, s3
    dd 0xbfa50012    ; 0afe4: s_cbranch_execz 18
    dd 0xbf88ff83    ; 0afe8: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd6350019, 0x047dff1e, 0xffffffe4    ; 0afec: v_mad_u32 v25, v30, 0xffffffe4, v31
    dd 0xbfc60002    ; 0aff8: s_wait_dscnt 0x2
    dd 0x7e38d71c    ; 0affc: v_cvt_u32_u16_e32 v28, v28.l
    dd 0xbf870091    ; 0b000: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf45408c, 0x001d011c, 0x1b001b1d    ; 0b004: v_dual_lshlrev_b32 v29, 12, v29 :: v_dual_sub_nc_u32 v27, v28, v27
    dd 0x26363690    ; 0b010: v_min_u32_e32 v27, 16, v27
    dd 0xbf870091    ; 0b014: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x30363698    ; 0b018: v_lshlrev_b32_e32 v27, 24, v27
    dd 0xd658001a, 0x046a371d    ; 0b01c: v_or3_b32 v26, v29, v27, v26
    dd 0xbf880f9f    ; 0b024: s_wait_alu depctr_va_vdst(0)
    dd 0xd834dd00, 0x00001a19    ; 0b028: ds_store_b32 v25, v26 offset:56576
    dd 0x8c7e087e    ; 0b030: s_or_b32 exec_lo, exec_lo, s8
    dd 0xbe832002    ; 0b034: s_and_saveexec_b32 s3, s2
    dd 0xbfa5003f    ; 0b038: s_cbranch_execz 63
    dd 0xbfc00008    ; 0b03c: s_wait_loadcnt 0x8
    dd 0xbf88ff83    ; 0b040: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf411007, 0x000d0081, 0x1a001619    ; 0b044: v_dual_add_nc_u32 v25, s7, v13 :: v_dual_lshlrev_b32 v26, 1, v22
    dd 0xbe8200ff, 0x00013400    ; 0b050: s_mov_b32 s2, 0x13400
    dd 0xbf870481    ; 0b058: s_delay_alu instid0(VALU_DEP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf550095, 0x00190002, 0x1b001a19    ; 0b05c: v_dual_lshrrev_b32 v25, 21, v25 :: v_dual_add_nc_u32 v27, s2, v26
    dd 0xbf870001    ; 0b068: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd60b001a, 0x0469ff19, 0x00000300    ; 0b06c: v_mad_u32_u24 v26, v25, 0x300, v26
    dd 0xbf880f9f    ; 0b078: s_wait_alu depctr_va_vdst(0)
    dd 0xd8f00000, 0x1900001b    ; 0b07c: ds_load_u16 v25, v27
    dd 0xbf88ff83    ; 0b084: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd8f00600, 0x1b00001b    ; 0b088: ds_load_u16 v27, v27 offset:1536
    dd 0xd8f07400, 0x1a00001a    ; 0b090: ds_load_u16 v26, v26 offset:29696
    dd 0xbfc00006    ; 0b098: s_wait_loadcnt 0x6
    dd 0xd834e820, 0x0000180c    ; 0b09c: ds_store_b32 v12, v24 offset:59424
    dd 0xbfc60001    ; 0b0a4: s_wait_dscnt 0x1
    dd 0x4a2e3517    ; 0b0a8: v_add_nc_u32_e32 v23, v23, v26
    dd 0xbf88ff83    ; 0b0ac: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870091    ; 0b0b0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf552084, 0x0017008f, 0x1c401718    ; 0b0b4: v_dual_lshrrev_b32 v24, 4, v23 :: v_dual_bitop2_b32 v28, 15, v23 bitop3:0x40
    dd 0x4a343718    ; 0b0c0: v_add_nc_u32_e32 v26, v24, v27
    dd 0xbf870112    ; 0b0c4: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd44a0002, 0x02023880    ; 0b0c8: v_cmp_eq_u32_e64 s2, 0, v28
    dd 0x30363485    ; 0b0d0: v_lshlrev_b32_e32 v27, 5, v26
    dd 0xbf870001    ; 0b0d4: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd656001c, 0x046d031c    ; 0b0d8: v_lshl_or_b32 v28, v28, 1, v27
    dd 0xbf880f9f    ; 0b0e0: s_wait_alu depctr_va_vdst(0)
    dd 0xd87ca400, 0x0000141c    ; 0b0e4: ds_store_b16 v28, v20 offset:41984
    dd 0x8b7e027e    ; 0b0ec: s_and_b32 exec_lo, exec_lo, s2
    dd 0xbfa50011    ; 0b0f0: s_cbranch_execz 17
    dd 0xbf88ff83    ; 0b0f4: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd6350014, 0x046dff1a, 0xffffffe4    ; 0b0f8: v_mad_u32 v20, v26, 0xffffffe4, v27
    dd 0x7e32d719    ; 0b104: v_cvt_u32_u16_e32 v25, v25.l
    dd 0xbf870091    ; 0b108: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf45408c, 0x00180119, 0x17001718    ; 0b10c: v_dual_lshlrev_b32 v24, 12, v24 :: v_dual_sub_nc_u32 v23, v25, v23
    dd 0x262e2e90    ; 0b118: v_min_u32_e32 v23, 16, v23
    dd 0xbf870091    ; 0b11c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x302e2e98    ; 0b120: v_lshlrev_b32_e32 v23, 24, v23
    dd 0xd6580016, 0x045a2f18    ; 0b124: v_or3_b32 v22, v24, v23, v22
    dd 0xbf880f9f    ; 0b12c: s_wait_alu depctr_va_vdst(0)
    dd 0xd834dd00, 0x00001614    ; 0b130: ds_store_b32 v20, v22 offset:56576
    dd 0x8c7e037e    ; 0b138: s_or_b32 exec_lo, exec_lo, s3
    dd 0xbe822001    ; 0b13c: s_and_saveexec_b32 s2, s1
    dd 0xbfa5003f    ; 0b140: s_cbranch_execz 63
    dd 0xbfc00005    ; 0b144: s_wait_loadcnt 0x5
    dd 0xbf88ff83    ; 0b148: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf411007, 0x000b0081, 0x16001214    ; 0b14c: v_dual_add_nc_u32 v20, s7, v11 :: v_dual_lshlrev_b32 v22, 1, v18
    dd 0xbe8100ff, 0x00013400    ; 0b158: s_mov_b32 s1, 0x13400
    dd 0xbf870481    ; 0b160: s_delay_alu instid0(VALU_DEP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf550095, 0x00140001, 0x17001614    ; 0b164: v_dual_lshrrev_b32 v20, 21, v20 :: v_dual_add_nc_u32 v23, s1, v22
    dd 0xbf870001    ; 0b170: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd60b0016, 0x0459ff14, 0x00000300    ; 0b174: v_mad_u32_u24 v22, v20, 0x300, v22
    dd 0xbf880f9f    ; 0b180: s_wait_alu depctr_va_vdst(0)
    dd 0xd8f00000, 0x14000017    ; 0b184: ds_load_u16 v20, v23
    dd 0xbf88ff83    ; 0b18c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd8f00600, 0x17000017    ; 0b190: ds_load_u16 v23, v23 offset:1536
    dd 0xd8f07400, 0x16000016    ; 0b198: ds_load_u16 v22, v22 offset:29696
    dd 0xbfc00003    ; 0b1a0: s_wait_loadcnt 0x3
    dd 0xd834ec20, 0x0000150c    ; 0b1a4: ds_store_b32 v12, v21 offset:60448
    dd 0xbfc60001    ; 0b1ac: s_wait_dscnt 0x1
    dd 0x4a262d13    ; 0b1b0: v_add_nc_u32_e32 v19, v19, v22
    dd 0xbf88ff83    ; 0b1b4: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870091    ; 0b1b8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf552084, 0x0013008f, 0x18401315    ; 0b1bc: v_dual_lshrrev_b32 v21, 4, v19 :: v_dual_bitop2_b32 v24, 15, v19 bitop3:0x40
    dd 0x4a2c2f15    ; 0b1c8: v_add_nc_u32_e32 v22, v21, v23
    dd 0xbf870112    ; 0b1cc: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd44a0001, 0x02023080    ; 0b1d0: v_cmp_eq_u32_e64 s1, 0, v24
    dd 0x302e2c85    ; 0b1d8: v_lshlrev_b32_e32 v23, 5, v22
    dd 0xbf870001    ; 0b1dc: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd6560018, 0x045d0318    ; 0b1e0: v_lshl_or_b32 v24, v24, 1, v23
    dd 0xbf880f9f    ; 0b1e8: s_wait_alu depctr_va_vdst(0)
    dd 0xd87ca400, 0x00000f18    ; 0b1ec: ds_store_b16 v24, v15 offset:41984
    dd 0x8b7e017e    ; 0b1f4: s_and_b32 exec_lo, exec_lo, s1
    dd 0xbfa50011    ; 0b1f8: s_cbranch_execz 17
    dd 0xbf88ff83    ; 0b1fc: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd635000f, 0x045dff16, 0xffffffe4    ; 0b200: v_mad_u32 v15, v22, 0xffffffe4, v23
    dd 0x7e28d714    ; 0b20c: v_cvt_u32_u16_e32 v20, v20.l
    dd 0xbf870091    ; 0b210: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf45408c, 0x00150114, 0x13001315    ; 0b214: v_dual_lshlrev_b32 v21, 12, v21 :: v_dual_sub_nc_u32 v19, v20, v19
    dd 0x26262690    ; 0b220: v_min_u32_e32 v19, 16, v19
    dd 0xbf870091    ; 0b224: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x30262698    ; 0b228: v_lshlrev_b32_e32 v19, 24, v19
    dd 0xd6580012, 0x044a2715    ; 0b22c: v_or3_b32 v18, v21, v19, v18
    dd 0xbf880f9f    ; 0b234: s_wait_alu depctr_va_vdst(0)
    dd 0xd834dd00, 0x0000120f    ; 0b238: ds_store_b32 v15, v18 offset:56576
    dd 0x8c7e027e    ; 0b240: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbe81206a    ; 0b244: s_and_saveexec_b32 s1, vcc_lo
    dd 0xbfa5fed1    ; 0b248: s_cbranch_execz 65233
    dd 0xbf88ff83    ; 0b24c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a1e1407    ; 0b250: v_add_nc_u32_e32 v15, s7, v10
    dd 0xbfc00002    ; 0b254: s_wait_loadcnt 0x2
    dd 0xbf870091    ; 0b258: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf455081, 0x00020095, 0x0f000f12    ; 0b25c: v_dual_lshlrev_b32 v18, 1, v2 :: v_dual_lshrrev_b32 v15, 21, v15
    dd 0x4a2624ff, 0x00013400    ; 0b268: v_add_nc_u32_e32 v19, 0x13400, v18
    dd 0xbf870002    ; 0b270: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd60b0012, 0x0449ff0f, 0x00000300    ; 0b274: v_mad_u32_u24 v18, v15, 0x300, v18
    dd 0xbf880f9f    ; 0b280: s_wait_alu depctr_va_vdst(0)
    dd 0xd8f00000, 0x0f000013    ; 0b284: ds_load_u16 v15, v19
    dd 0xbf88ff83    ; 0b28c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd8f00600, 0x13000013    ; 0b290: ds_load_u16 v19, v19 offset:1536
    dd 0xd8f07400, 0x12000012    ; 0b298: ds_load_u16 v18, v18 offset:29696
    dd 0xbfc00000    ; 0b2a0: s_wait_loadcnt 0x0
    dd 0xd834f020, 0x0000110c    ; 0b2a4: ds_store_b32 v12, v17 offset:61472
    dd 0xbfc60001    ; 0b2ac: s_wait_dscnt 0x1
    dd 0x4a202510    ; 0b2b0: v_add_nc_u32_e32 v16, v16, v18
    dd 0xbf88ff83    ; 0b2b4: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870091    ; 0b2b8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf552084, 0x0010008f, 0x14401011    ; 0b2bc: v_dual_lshrrev_b32 v17, 4, v16 :: v_dual_bitop2_b32 v20, 15, v16 bitop3:0x40
    dd 0x4a242711    ; 0b2c8: v_add_nc_u32_e32 v18, v17, v19
    dd 0xbf870112    ; 0b2cc: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x7c942880    ; 0b2d0: v_cmp_eq_u32_e32 vcc_lo, 0, v20
    dd 0x30262485    ; 0b2d4: v_lshlrev_b32_e32 v19, 5, v18
    dd 0xbf870001    ; 0b2d8: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd6560014, 0x044d0314    ; 0b2dc: v_lshl_or_b32 v20, v20, 1, v19
    dd 0xbf880f9f    ; 0b2e4: s_wait_alu depctr_va_vdst(0)
    dd 0xd87ca400, 0x00000e14    ; 0b2e8: ds_store_b16 v20, v14 offset:41984
    dd 0x8b7e6a7e    ; 0b2f0: s_and_b32 exec_lo, exec_lo, vcc_lo
    dd 0xbfa5fea6    ; 0b2f4: s_cbranch_execz 65190
    dd 0xbf88ff83    ; 0b2f8: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd635000e, 0x044dff12, 0xffffffe4    ; 0b2fc: v_mad_u32 v14, v18, 0xffffffe4, v19
    dd 0x7e1ed70f    ; 0b308: v_cvt_u32_u16_e32 v15, v15.l
    dd 0xbf870091    ; 0b30c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf45408c, 0x0011010f, 0x0f001011    ; 0b310: v_dual_lshlrev_b32 v17, 12, v17 :: v_dual_sub_nc_u32 v15, v15, v16
    dd 0x261e1e90    ; 0b31c: v_min_u32_e32 v15, 16, v15
    dd 0xbf870091    ; 0b320: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x301e1e98    ; 0b324: v_lshlrev_b32_e32 v15, 24, v15
    dd 0xd6580002, 0x040a1f11    ; 0b328: v_or3_b32 v2, v17, v15, v2
    dd 0xbf880f9f    ; 0b330: s_wait_alu depctr_va_vdst(0)
    dd 0xd834dd00, 0x0000020e    ; 0b334: ds_store_b32 v14, v2 offset:56576
    dd 0xbfa0fe94    ; 0b33c: s_branch 65172
    dd 0xbe890080    ; 0b340: s_mov_b32 s9, 0
    dd 0xbe980080    ; 0b344: s_mov_b32 s24, 0
    dd 0xbe8a007e    ; 0b348: s_mov_b32 s10, exec_lo
    dd 0x7d886648    ; 0b34c: v_cmpx_gt_i32_e32 s72, v51
    dd 0xbfa503a7    ; 0b350: s_cbranch_execz 935
    dd 0xbf88ff83    ; 0b354: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd6fa0002, 0x02007b0c    ; 0b358: v_mad_nc_u64_u32 v[2:3], v12, s61, 0
    dd 0xca220080, 0x05046a82    ; 0b360: v_dual_mov_b32 v5, 0 :: v_dual_lshlrev_b32 v4, 2, v53
    dd 0xd4440001, 0x02026848    ; 0b368: v_cmp_gt_i32_e64 s1, s72, v52
    dd 0xcf59209f, 0x000c00c0, 0x0d143506    ; 0b370: v_dual_ashrrev_i32 v6, 31, v12 :: v_dual_bitop2_b32 v13, 64, v53 bitop3:0x14
    dd 0xbf882f9f    ; 0b37c: s_wait_alu depctr_va_vdst(2)
    dd 0xee05c030, 0x0000000e, 0x00000004    ; 0b380: global_load_b128 v[14:17], v4, s[48:49]
    dd 0xbfc50000    ; 0b38c: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 0b390: s_wait_alu depctr_vm_vsrc(0)
    dd 0x50080832    ; 0b394: v_add_nc_u64_e32 v[4:5], s[50:51], v[4:5]
    dd 0xd5010007, 0x00066880    ; 0b398: v_cndmask_b32_e64 v7, 0, v52, s1
    dd 0xd6350003, 0x040c7b06    ; 0b3a0: v_mad_u32 v3, v6, s61, v3
    dd 0xbf870112    ; 0b3a8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x4a0c0e22    ; 0b3ac: v_add_nc_u32_e32 v6, s34, v7
    dd 0xd6520002, 0x04110502    ; 0b3b0: v_lshl_add_u64 v[2:3], v[2:3], 2, v[4:5]
    dd 0xbf870002    ; 0b3b8: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd6fa000a, 0x02007b06    ; 0b3bc: v_mad_nc_u64_u32 v[10:11], v6, s61, 0
    dd 0x34240c9f    ; 0b3c4: v_ashrrev_i32_e32 v18, 31, v6
    dd 0xbf880f9f    ; 0b3c8: s_wait_alu depctr_va_vdst(0)
    dd 0xee05c07c, 0x00000006, 0x00000002    ; 0b3cc: global_load_b128 v[6:9], v[2:3], off
    dd 0xd635000b, 0x042c7b12    ; 0b3d8: v_mad_u32 v11, v18, s61, v11
    dd 0xbfc50000    ; 0b3e0: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 0b3e4: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870001    ; 0b3e8: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd6520002, 0x0411050a    ; 0b3ec: v_lshl_add_u64 v[2:3], v[10:11], 2, v[4:5]
    dd 0xbf880f9f    ; 0b3f4: s_wait_alu depctr_va_vdst(0)
    dd 0xee05c07c, 0x00000002, 0x00000002    ; 0b3f8: global_load_b128 v[2:5], v[2:3], off
    dd 0xbfc00001    ; 0b404: s_wait_loadcnt 0x1
    dd 0xc9081d06, 0x13141f07    ; 0b408: v_dual_add_f32 v19, v6, v14 :: v_dual_add_f32 v20, v7, v15
    dd 0xcc29400a, 0x1a022108    ; 0b410: v_pk_add_f32 v[10:11], v[8:9], v[16:17]
    dd 0xbf870091    ; 0b418: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd62a0012, 0x042a2913    ; 0b41c: v_max3_num_f32 v18, v19, v20, v10
    dd 0x2c2e1712    ; 0b424: v_max_num_f32_e32 v23, v18, v11
    dd 0xbf8701c1    ; 0b428: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_3)
    dd 0x7e2402fa, 0xff016117    ; 0b42c: v_mov_b32_dpp v18, v23 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbfc00000    ; 0b434: s_wait_loadcnt 0x0
    dd 0xc9081d02, 0x0e0e1f03    ; 0b438: v_dual_add_f32 v14, v2, v14 :: v_dual_add_f32 v15, v3, v15
    dd 0xc9082104, 0x10102305    ; 0b440: v_dual_add_f32 v16, v4, v16 :: v_dual_add_f32 v17, v5, v17
    dd 0x2c2a2517    ; 0b448: v_max_num_f32_e32 v21, v23, v18
    dd 0xbf870112    ; 0b44c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd62a0012, 0x04421f0e    ; 0b450: v_max3_num_f32 v18, v14, v15, v16
    dd 0x7e2c02fa, 0xff016215    ; 0b458: v_mov_b32_dpp v22, v21 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0b460: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xca942312, 0x12142d15    ; 0b464: v_dual_max_num_f32 v18, v18, v17 :: v_dual_max_num_f32 v21, v21, v22
    dd 0x7e2c02fa, 0xff016112    ; 0b46c: v_mov_b32_dpp v22, v18 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf870092    ; 0b474: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x7e3002fa, 0xff016415    ; 0b478: v_mov_b32_dpp v24, v21 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xca942d12, 0x16143115    ; 0b480: v_dual_max_num_f32 v22, v18, v22 :: v_dual_max_num_f32 v21, v21, v24
    dd 0xbf870111    ; 0b488: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x7e3002fa, 0xff016216    ; 0b48c: v_mov_b32_dpp v24, v22 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0x7e3202fa, 0xff016815    ; 0b494: v_mov_b32_dpp v25, v21 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0b49c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf28a116, 0x00180115, 0x18001916    ; 0b4a0: v_dual_max_num_f32 v22, v22, v24 :: v_dual_max_num_f32 v24, v21, v25
    dd 0x7e2a02fa, 0xff016416    ; 0b4ac: v_mov_b32_dpp v21, v22 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf881f9f    ; 0b4b4: s_wait_alu depctr_va_vdst(1)
    dd 0xdacc0000, 0x1900180d    ; 0b4b8: ds_bpermute_b32 v25, v13, v24
    dd 0x2c2a2b16    ; 0b4c0: v_max_num_f32_e32 v21, v22, v21
    dd 0xbf870091    ; 0b4c4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x7e2c02fa, 0xff016815    ; 0b4c8: v_mov_b32_dpp v22, v21 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0x2c2a2d15    ; 0b4d0: v_max_num_f32_e32 v21, v21, v22
    dd 0xbf880f9f    ; 0b4d4: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x1600150d    ; 0b4d8: ds_bpermute_b32 v22, v13, v21
    dd 0xbfc60001    ; 0b4e0: s_wait_dscnt 0x1
    dd 0xbf88ff83    ; 0b4e4: s_wait_alu depctr_vm_vsrc(0)
    dd 0x2c303318    ; 0b4e8: v_max_num_f32_e32 v24, v24, v25
    dd 0xbf870001    ; 0b4ec: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd4120005, 0x02023117    ; 0b4f0: v_cmp_eq_f32_e64 s5, v23, v24
    dd 0xd4120004, 0x0202310b    ; 0b4f8: v_cmp_eq_f32_e64 s4, v11, v24
    dd 0xd4120003, 0x0202310a    ; 0b500: v_cmp_eq_f32_e64 s3, v10, v24
    dd 0x7c243114    ; 0b508: v_cmp_eq_f32_e32 vcc_lo, v20, v24
    dd 0xd41d0002, 0x02023113    ; 0b50c: v_cmp_neq_f32_e64 s2, v19, v24
    dd 0xbe870805    ; 0b514: s_ctz_i32_b32 s7, s5
    dd 0xd5010017, 0x00110680    ; 0b518: v_cndmask_b32_e64 v23, 0, 3, s4
    dd 0xbf078005    ; 0b520: s_cmp_lg_u32 s5, 0
    dd 0x98068007    ; 0b524: s_cselect_b32 s6, s7, 0
    dd 0x8108c105    ; 0b528: s_add_co_i32 s8, s5, -1
    dd 0xbf8700a1    ; 0b52c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd5010017, 0x000d0517    ; 0b530: v_cndmask_b32_e64 v23, v23, 2, s3
    dd 0x8b080805    ; 0b538: s_and_b32 s8, s5, s8
    dd 0xd5010017, 0x01a90317    ; 0b53c: v_cndmask_b32_e64 v23, v23, 1, vcc_lo
    dd 0xbf870091    ; 0b544: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010017, 0x000a2e80    ; 0b548: v_cndmask_b32_e64 v23, 0, v23, s2
    dd 0x38306b17    ; 0b550: v_or_b32_e32 v24, v23, v53
    dd 0xbfa20696    ; 0b554: s_cbranch_scc1 1686
    dd 0xd5010019, 0x00121306    ; 0b558: v_cndmask_b32_e64 v25, v6, v9, s4
    dd 0xbf8701a2    ; 0b560: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xd760000d, 0x02000d18    ; 0b564: v_readlane_b32 s13, v24, s6
    dd 0xd44a0004, 0x02020206    ; 0b56c: v_cmp_eq_u32_e64 s4, s6, v1
    dd 0xd5010018, 0x000e1119    ; 0b574: v_cndmask_b32_e64 v24, v25, v8, s3
    dd 0xbf870091    ; 0b57c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x02300f18    ; 0b580: v_cndmask_b32_e32 v24, v24, v7, vcc_lo
    dd 0xd5010018, 0x000a3106    ; 0b584: v_cndmask_b32_e64 v24, v6, v24, s2
    dd 0xbf870001    ; 0b58c: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd760000b, 0x02000d18    ; 0b590: v_readlane_b32 s11, v24, s6
    dd 0xbe862004    ; 0b598: s_and_saveexec_b32 s6, s4
    dd 0xbfa50014    ; 0b59c: s_cbranch_execz 20
    dd 0xd44d0003, 0x02022e80    ; 0b5a0: v_cmp_ne_u32_e64 s3, 0, v23
    dd 0xd44d0004, 0x02022e83    ; 0b5a8: v_cmp_ne_u32_e64 s4, 3, v23
    dd 0xd44d0005, 0x02022e82    ; 0b5b0: v_cmp_ne_u32_e64 s5, 2, v23
    dd 0x8b026a02    ; 0b5b8: s_and_b32 s2, s2, vcc_lo
    dd 0xbf870009    ; 0b5bc: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xd5010014, 0x0009ff14, 0xff800000    ; 0b5c0: v_cndmask_b32_e64 v20, v20, 0xff800000, s2
    dd 0xd5010013, 0x000e26ff, 0xff800000    ; 0b5cc: v_cndmask_b32_e64 v19, 0xff800000, v19, s3
    dd 0xd501000b, 0x001216ff, 0xff800000    ; 0b5d8: v_cndmask_b32_e64 v11, 0xff800000, v11, s4
    dd 0xd501000a, 0x001614ff, 0xff800000    ; 0b5e4: v_cndmask_b32_e64 v10, 0xff800000, v10, s5
    dd 0x8c7e067e    ; 0b5f0: s_or_b32 exec_lo, exec_lo, s6
    dd 0xbfc60000    ; 0b5f4: s_wait_dscnt 0x0
    dd 0x2c2a2d15    ; 0b5f8: v_max_num_f32_e32 v21, v21, v22
    dd 0xbf870001    ; 0b5fc: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd4120005, 0x02022b12    ; 0b600: v_cmp_eq_f32_e64 s5, v18, v21
    dd 0xd4120004, 0x02022b11    ; 0b608: v_cmp_eq_f32_e64 s4, v17, v21
    dd 0xd4120003, 0x02022b10    ; 0b610: v_cmp_eq_f32_e64 s3, v16, v21
    dd 0x7c242b0f    ; 0b618: v_cmp_eq_f32_e32 vcc_lo, v15, v21
    dd 0xd41d0002, 0x02022b0e    ; 0b61c: v_cmp_neq_f32_e64 s2, v14, v21
    dd 0xbe870805    ; 0b624: s_ctz_i32_b32 s7, s5
    dd 0xd5010015, 0x00110680    ; 0b628: v_cndmask_b32_e64 v21, 0, 3, s4
    dd 0xbf078005    ; 0b630: s_cmp_lg_u32 s5, 0
    dd 0x98068007    ; 0b634: s_cselect_b32 s6, s7, 0
    dd 0x8108c105    ; 0b638: s_add_co_i32 s8, s5, -1
    dd 0xbf8700a1    ; 0b63c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd5010015, 0x000d0515    ; 0b640: v_cndmask_b32_e64 v21, v21, 2, s3
    dd 0x8b080805    ; 0b648: s_and_b32 s8, s5, s8
    dd 0xd5010015, 0x01a90315    ; 0b64c: v_cndmask_b32_e64 v21, v21, 1, vcc_lo
    dd 0xbf870091    ; 0b654: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010015, 0x000a2a80    ; 0b658: v_cndmask_b32_e64 v21, 0, v21, s2
    dd 0x382c6b15    ; 0b660: v_or_b32_e32 v22, v21, v53
    dd 0xbfa20678    ; 0b664: s_cbranch_scc1 1656
    dd 0xd5010017, 0x00120b02    ; 0b668: v_cndmask_b32_e64 v23, v2, v5, s4
    dd 0xbf8701a2    ; 0b670: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xd760000e, 0x02000d16    ; 0b674: v_readlane_b32 s14, v22, s6
    dd 0xd44a0004, 0x02020206    ; 0b67c: v_cmp_eq_u32_e64 s4, s6, v1
    dd 0xd5010016, 0x000e0917    ; 0b684: v_cndmask_b32_e64 v22, v23, v4, s3
    dd 0xbf870091    ; 0b68c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x022c0716    ; 0b690: v_cndmask_b32_e32 v22, v22, v3, vcc_lo
    dd 0xd5010016, 0x000a2d02    ; 0b694: v_cndmask_b32_e64 v22, v2, v22, s2
    dd 0xbf870001    ; 0b69c: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd760000c, 0x02000d16    ; 0b6a0: v_readlane_b32 s12, v22, s6
    dd 0xbe862004    ; 0b6a8: s_and_saveexec_b32 s6, s4
    dd 0xbfa50018    ; 0b6ac: s_cbranch_execz 24
    dd 0xd44d0003, 0x02022a80    ; 0b6b0: v_cmp_ne_u32_e64 s3, 0, v21
    dd 0xd44d0004, 0x02022a82    ; 0b6b8: v_cmp_ne_u32_e64 s4, 2, v21
    dd 0xd44d0005, 0x02022a83    ; 0b6c0: v_cmp_ne_u32_e64 s5, 3, v21
    dd 0x8b026a02    ; 0b6c8: s_and_b32 s2, s2, vcc_lo
    dd 0xbf870149    ; 0b6cc: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_3) | instid1(VALU_DEP_2)
    dd 0xd501000f, 0x0009ff0f, 0xff800000    ; 0b6d0: v_cndmask_b32_e64 v15, v15, 0xff800000, s2
    dd 0xd501000e, 0x000e1cff, 0xff800000    ; 0b6dc: v_cndmask_b32_e64 v14, 0xff800000, v14, s3
    dd 0xd5010010, 0x001220ff, 0xff800000    ; 0b6e8: v_cndmask_b32_e64 v16, 0xff800000, v16, s4
    dd 0xd5010011, 0x001622ff, 0xff800000    ; 0b6f4: v_cndmask_b32_e64 v17, 0xff800000, v17, s5
    dd 0xd62a0012, 0x04421f0e    ; 0b700: v_max3_num_f32 v18, v14, v15, v16
    dd 0xbf870001    ; 0b708: s_delay_alu instid0(VALU_DEP_1)
    dd 0x2c242312    ; 0b70c: v_max_num_f32_e32 v18, v18, v17
    dd 0x8c7e067e    ; 0b710: s_or_b32 exec_lo, exec_lo, s6
    dd 0xbf870121    ; 0b714: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x7e2a02fa, 0xff016112    ; 0b718: v_mov_b32_dpp v21, v18 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xd62a0016, 0x042a2913    ; 0b720: v_max3_num_f32 v22, v19, v20, v10
    dd 0x2c2a2b12    ; 0b728: v_max_num_f32_e32 v21, v18, v21
    dd 0xbf870112    ; 0b72c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x2c2e1716    ; 0b730: v_max_num_f32_e32 v23, v22, v11
    dd 0x7e2c02fa, 0xff016215    ; 0b734: v_mov_b32_dpp v22, v21 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870092    ; 0b73c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x7e3002fa, 0xff016117    ; 0b740: v_mov_b32_dpp v24, v23 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xca942d15, 0x15163117    ; 0b748: v_dual_max_num_f32 v21, v21, v22 :: v_dual_max_num_f32 v22, v23, v24
    dd 0xbf870111    ; 0b750: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x7e3002fa, 0xff016415    ; 0b754: v_mov_b32_dpp v24, v21 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0x7e3202fa, 0xff016216    ; 0b75c: v_mov_b32_dpp v25, v22 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0b764: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xca943115, 0x15163316    ; 0b768: v_dual_max_num_f32 v21, v21, v24 :: v_dual_max_num_f32 v22, v22, v25
    dd 0x7e3002fa, 0xff016815    ; 0b770: v_mov_b32_dpp v24, v21 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf870092    ; 0b778: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x7e3202fa, 0xff016416    ; 0b77c: v_mov_b32_dpp v25, v22 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xca943115, 0x15183316    ; 0b784: v_dual_max_num_f32 v21, v21, v24 :: v_dual_max_num_f32 v24, v22, v25
    dd 0xbf880f9f    ; 0b78c: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x1600150d    ; 0b790: ds_bpermute_b32 v22, v13, v21
    dd 0x7e3202fa, 0xff016818    ; 0b798: v_mov_b32_dpp v25, v24 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf8700d1    ; 0b7a0: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_4) | instid1(VALU_DEP_1)
    dd 0x2c303318    ; 0b7a4: v_max_num_f32_e32 v24, v24, v25
    dd 0xbf880f9f    ; 0b7a8: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x1900180d    ; 0b7ac: ds_bpermute_b32 v25, v13, v24
    dd 0xbfc60000    ; 0b7b4: s_wait_dscnt 0x0
    dd 0x2c303318    ; 0b7b8: v_max_num_f32_e32 v24, v24, v25
    dd 0xd4120005, 0x02023117    ; 0b7bc: v_cmp_eq_f32_e64 s5, v23, v24
    dd 0xd4120004, 0x0202310b    ; 0b7c4: v_cmp_eq_f32_e64 s4, v11, v24
    dd 0xd4120003, 0x0202310a    ; 0b7cc: v_cmp_eq_f32_e64 s3, v10, v24
    dd 0x7c243114    ; 0b7d4: v_cmp_eq_f32_e32 vcc_lo, v20, v24
    dd 0xd41d0002, 0x02023113    ; 0b7d8: v_cmp_neq_f32_e64 s2, v19, v24
    dd 0xbe870805    ; 0b7e0: s_ctz_i32_b32 s7, s5
    dd 0xd5010017, 0x00110680    ; 0b7e4: v_cndmask_b32_e64 v23, 0, 3, s4
    dd 0xbf078005    ; 0b7ec: s_cmp_lg_u32 s5, 0
    dd 0x98068007    ; 0b7f0: s_cselect_b32 s6, s7, 0
    dd 0x8108c105    ; 0b7f4: s_add_co_i32 s8, s5, -1
    dd 0xbf8700a1    ; 0b7f8: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd5010017, 0x000d0517    ; 0b7fc: v_cndmask_b32_e64 v23, v23, 2, s3
    dd 0x8b080805    ; 0b804: s_and_b32 s8, s5, s8
    dd 0xd5010017, 0x01a90317    ; 0b808: v_cndmask_b32_e64 v23, v23, 1, vcc_lo
    dd 0xbf8700a1    ; 0b810: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd5010017, 0x000a2e80    ; 0b814: v_cndmask_b32_e64 v23, 0, v23, s2
    dd 0xbf88ff83    ; 0b81c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x38306b17    ; 0b820: v_or_b32_e32 v24, v23, v53
    dd 0xbfa2062e    ; 0b824: s_cbranch_scc1 1582
    dd 0xd5010019, 0x00121306    ; 0b828: v_cndmask_b32_e64 v25, v6, v9, s4
    dd 0xbf8701a2    ; 0b830: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xd7600011, 0x02000d18    ; 0b834: v_readlane_b32 s17, v24, s6
    dd 0xd44a0004, 0x02020206    ; 0b83c: v_cmp_eq_u32_e64 s4, s6, v1
    dd 0xd5010018, 0x000e1119    ; 0b844: v_cndmask_b32_e64 v24, v25, v8, s3
    dd 0xbf870091    ; 0b84c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x02300f18    ; 0b850: v_cndmask_b32_e32 v24, v24, v7, vcc_lo
    dd 0xd5010018, 0x000a3106    ; 0b854: v_cndmask_b32_e64 v24, v6, v24, s2
    dd 0xbf870001    ; 0b85c: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd760000f, 0x02000d18    ; 0b860: v_readlane_b32 s15, v24, s6
    dd 0xbe862004    ; 0b868: s_and_saveexec_b32 s6, s4
    dd 0xbfa50014    ; 0b86c: s_cbranch_execz 20
    dd 0xd44d0003, 0x02022e80    ; 0b870: v_cmp_ne_u32_e64 s3, 0, v23
    dd 0xd44d0004, 0x02022e82    ; 0b878: v_cmp_ne_u32_e64 s4, 2, v23
    dd 0xd44d0005, 0x02022e83    ; 0b880: v_cmp_ne_u32_e64 s5, 3, v23
    dd 0x8b026a02    ; 0b888: s_and_b32 s2, s2, vcc_lo
    dd 0xbf870009    ; 0b88c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xd5010014, 0x0009ff14, 0xff800000    ; 0b890: v_cndmask_b32_e64 v20, v20, 0xff800000, s2
    dd 0xd5010013, 0x000e26ff, 0xff800000    ; 0b89c: v_cndmask_b32_e64 v19, 0xff800000, v19, s3
    dd 0xd501000a, 0x001214ff, 0xff800000    ; 0b8a8: v_cndmask_b32_e64 v10, 0xff800000, v10, s4
    dd 0xd501000b, 0x001616ff, 0xff800000    ; 0b8b4: v_cndmask_b32_e64 v11, 0xff800000, v11, s5
    dd 0x8c7e067e    ; 0b8c0: s_or_b32 exec_lo, exec_lo, s6
    dd 0x2c2a2d15    ; 0b8c4: v_max_num_f32_e32 v21, v21, v22
    dd 0xbf870001    ; 0b8c8: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd4120005, 0x02022b12    ; 0b8cc: v_cmp_eq_f32_e64 s5, v18, v21
    dd 0xd4120004, 0x02022b11    ; 0b8d4: v_cmp_eq_f32_e64 s4, v17, v21
    dd 0xd4120003, 0x02022b10    ; 0b8dc: v_cmp_eq_f32_e64 s3, v16, v21
    dd 0x7c242b0f    ; 0b8e4: v_cmp_eq_f32_e32 vcc_lo, v15, v21
    dd 0xd41d0002, 0x02022b0e    ; 0b8e8: v_cmp_neq_f32_e64 s2, v14, v21
    dd 0xbe870805    ; 0b8f0: s_ctz_i32_b32 s7, s5
    dd 0xd5010015, 0x00110680    ; 0b8f4: v_cndmask_b32_e64 v21, 0, 3, s4
    dd 0xbf078005    ; 0b8fc: s_cmp_lg_u32 s5, 0
    dd 0x98068007    ; 0b900: s_cselect_b32 s6, s7, 0
    dd 0x8108c105    ; 0b904: s_add_co_i32 s8, s5, -1
    dd 0xbf8700a1    ; 0b908: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd5010015, 0x000d0515    ; 0b90c: v_cndmask_b32_e64 v21, v21, 2, s3
    dd 0x8b080805    ; 0b914: s_and_b32 s8, s5, s8
    dd 0xd5010015, 0x01a90315    ; 0b918: v_cndmask_b32_e64 v21, v21, 1, vcc_lo
    dd 0xbf870091    ; 0b920: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010015, 0x000a2a80    ; 0b924: v_cndmask_b32_e64 v21, 0, v21, s2
    dd 0x382c6b15    ; 0b92c: v_or_b32_e32 v22, v21, v53
    dd 0xbfa20611    ; 0b930: s_cbranch_scc1 1553
    dd 0xd5010017, 0x00120b02    ; 0b934: v_cndmask_b32_e64 v23, v2, v5, s4
    dd 0xbf8701a2    ; 0b93c: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xd7600012, 0x02000d16    ; 0b940: v_readlane_b32 s18, v22, s6
    dd 0xd44a0004, 0x02020206    ; 0b948: v_cmp_eq_u32_e64 s4, s6, v1
    dd 0xd5010016, 0x000e0917    ; 0b950: v_cndmask_b32_e64 v22, v23, v4, s3
    dd 0xbf870091    ; 0b958: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x022c0716    ; 0b95c: v_cndmask_b32_e32 v22, v22, v3, vcc_lo
    dd 0xd5010016, 0x000a2d02    ; 0b960: v_cndmask_b32_e64 v22, v2, v22, s2
    dd 0xbf870001    ; 0b968: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd7600010, 0x02000d16    ; 0b96c: v_readlane_b32 s16, v22, s6
    dd 0xbe862004    ; 0b974: s_and_saveexec_b32 s6, s4
    dd 0xbfa50018    ; 0b978: s_cbranch_execz 24
    dd 0xd44d0003, 0x02022a80    ; 0b97c: v_cmp_ne_u32_e64 s3, 0, v21
    dd 0xd44d0004, 0x02022a82    ; 0b984: v_cmp_ne_u32_e64 s4, 2, v21
    dd 0xd44d0005, 0x02022a83    ; 0b98c: v_cmp_ne_u32_e64 s5, 3, v21
    dd 0x8b026a02    ; 0b994: s_and_b32 s2, s2, vcc_lo
    dd 0xbf870149    ; 0b998: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_3) | instid1(VALU_DEP_2)
    dd 0xd501000f, 0x0009ff0f, 0xff800000    ; 0b99c: v_cndmask_b32_e64 v15, v15, 0xff800000, s2
    dd 0xd501000e, 0x000e1cff, 0xff800000    ; 0b9a8: v_cndmask_b32_e64 v14, 0xff800000, v14, s3
    dd 0xd5010010, 0x001220ff, 0xff800000    ; 0b9b4: v_cndmask_b32_e64 v16, 0xff800000, v16, s4
    dd 0xd5010011, 0x001622ff, 0xff800000    ; 0b9c0: v_cndmask_b32_e64 v17, 0xff800000, v17, s5
    dd 0xd62a0012, 0x04421f0e    ; 0b9cc: v_max3_num_f32 v18, v14, v15, v16
    dd 0xbf870001    ; 0b9d4: s_delay_alu instid0(VALU_DEP_1)
    dd 0x2c242312    ; 0b9d8: v_max_num_f32_e32 v18, v18, v17
    dd 0x8c7e067e    ; 0b9dc: s_or_b32 exec_lo, exec_lo, s6
    dd 0xbf870121    ; 0b9e0: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x7e2a02fa, 0xff016112    ; 0b9e4: v_mov_b32_dpp v21, v18 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xd62a0016, 0x042a2913    ; 0b9ec: v_max3_num_f32 v22, v19, v20, v10
    dd 0x2c2a2b12    ; 0b9f4: v_max_num_f32_e32 v21, v18, v21
    dd 0xbf870112    ; 0b9f8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x2c2e1716    ; 0b9fc: v_max_num_f32_e32 v23, v22, v11
    dd 0x7e2c02fa, 0xff016215    ; 0ba00: v_mov_b32_dpp v22, v21 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870092    ; 0ba08: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x7e3002fa, 0xff016117    ; 0ba0c: v_mov_b32_dpp v24, v23 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xca942d15, 0x15163117    ; 0ba14: v_dual_max_num_f32 v21, v21, v22 :: v_dual_max_num_f32 v22, v23, v24
    dd 0xbf870111    ; 0ba1c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x7e3002fa, 0xff016415    ; 0ba20: v_mov_b32_dpp v24, v21 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0x7e3202fa, 0xff016216    ; 0ba28: v_mov_b32_dpp v25, v22 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0ba30: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xca943115, 0x15163316    ; 0ba34: v_dual_max_num_f32 v21, v21, v24 :: v_dual_max_num_f32 v22, v22, v25
    dd 0x7e3002fa, 0xff016815    ; 0ba3c: v_mov_b32_dpp v24, v21 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf870092    ; 0ba44: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x7e3202fa, 0xff016416    ; 0ba48: v_mov_b32_dpp v25, v22 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xca943115, 0x15183316    ; 0ba50: v_dual_max_num_f32 v21, v21, v24 :: v_dual_max_num_f32 v24, v22, v25
    dd 0xbf880f9f    ; 0ba58: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x1600150d    ; 0ba5c: ds_bpermute_b32 v22, v13, v21
    dd 0x7e3202fa, 0xff016818    ; 0ba64: v_mov_b32_dpp v25, v24 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf8700d1    ; 0ba6c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_4) | instid1(VALU_DEP_1)
    dd 0x2c303318    ; 0ba70: v_max_num_f32_e32 v24, v24, v25
    dd 0xbf880f9f    ; 0ba74: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x1900180d    ; 0ba78: ds_bpermute_b32 v25, v13, v24
    dd 0xbfc60000    ; 0ba80: s_wait_dscnt 0x0
    dd 0x2c303318    ; 0ba84: v_max_num_f32_e32 v24, v24, v25
    dd 0xd4120004, 0x02023117    ; 0ba88: v_cmp_eq_f32_e64 s4, v23, v24
    dd 0xd4120003, 0x0202310b    ; 0ba90: v_cmp_eq_f32_e64 s3, v11, v24
    dd 0x7c24310a    ; 0ba98: v_cmp_eq_f32_e32 vcc_lo, v10, v24
    dd 0xd4120005, 0x02023114    ; 0ba9c: v_cmp_eq_f32_e64 s5, v20, v24
    dd 0xd4120002, 0x02023113    ; 0baa4: v_cmp_eq_f32_e64 s2, v19, v24
    dd 0xbe870804    ; 0baac: s_ctz_i32_b32 s7, s4
    dd 0xd501000a, 0x000d0680    ; 0bab0: v_cndmask_b32_e64 v10, 0, 3, s3
    dd 0xbf078004    ; 0bab8: s_cmp_lg_u32 s4, 0
    dd 0x98088007    ; 0babc: s_cselect_b32 s8, s7, 0
    dd 0x8106c104    ; 0bac0: s_add_co_i32 s6, s4, -1
    dd 0xbf8700a1    ; 0bac4: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd501000a, 0x01a9050a    ; 0bac8: v_cndmask_b32_e64 v10, v10, 2, vcc_lo
    dd 0x8b060604    ; 0bad0: s_and_b32 s6, s4, s6
    dd 0xd501000a, 0x0015030a    ; 0bad4: v_cndmask_b32_e64 v10, v10, 1, s5
    dd 0xbf870091    ; 0badc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501000a, 0x0009010a    ; 0bae0: v_cndmask_b32_e64 v10, v10, 0, s2
    dd 0x38146b0a    ; 0bae8: v_or_b32_e32 v10, v10, v53
    dd 0xbfa205c8    ; 0baec: s_cbranch_scc1 1480
    dd 0xcf289115, 0x00160106, 0x0903090b    ; 0baf0: v_dual_max_num_f32 v11, v21, v22 :: v_dual_cndmask_b32 v9, v6, v9, s3
    dd 0xbf870112    ; 0bafc: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd7600014, 0x0200110a    ; 0bb00: v_readlane_b32 s20, v10, s8
    dd 0xd4120007, 0x02021712    ; 0bb08: v_cmp_eq_f32_e64 s7, v18, v11
    dd 0xbf870003    ; 0bb10: s_delay_alu instid0(VALU_DEP_3)
    dd 0x02101109    ; 0bb14: v_cndmask_b32_e32 v8, v9, v8, vcc_lo
    dd 0xd4120006, 0x02021711    ; 0bb18: v_cmp_eq_f32_e64 s6, v17, v11
    dd 0xd4120004, 0x02021710    ; 0bb20: v_cmp_eq_f32_e64 s4, v16, v11
    dd 0xd4120003, 0x0202170f    ; 0bb28: v_cmp_eq_f32_e64 s3, v15, v11
    dd 0x7c24170e    ; 0bb30: v_cmp_eq_f32_e32 vcc_lo, v14, v11
    dd 0xd5010007, 0x00160f08    ; 0bb34: v_cndmask_b32_e64 v7, v8, v7, s5
    dd 0xd5010008, 0x00190680    ; 0bb3c: v_cndmask_b32_e64 v8, 0, 3, s6
    dd 0xbe850807    ; 0bb44: s_ctz_i32_b32 s5, s7
    dd 0xbf078007    ; 0bb48: s_cmp_lg_u32 s7, 0
    dd 0xbf870112    ; 0bb4c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010006, 0x000a0d07    ; 0bb50: v_cndmask_b32_e64 v6, v7, v6, s2
    dd 0xd5010007, 0x00110508    ; 0bb58: v_cndmask_b32_e64 v7, v8, 2, s4
    dd 0x98158005    ; 0bb60: s_cselect_b32 s21, s5, 0
    dd 0x8102c107    ; 0bb64: s_add_co_i32 s2, s7, -1
    dd 0xbf870112    ; 0bb68: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd7600013, 0x02001106    ; 0bb6c: v_readlane_b32 s19, v6, s8
    dd 0xd5010006, 0x000d0307    ; 0bb74: v_cndmask_b32_e64 v6, v7, 1, s3
    dd 0x8b020207    ; 0bb7c: s_and_b32 s2, s7, s2
    dd 0xbf870091    ; 0bb80: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010006, 0x01a90106    ; 0bb84: v_cndmask_b32_e64 v6, v6, 0, vcc_lo
    dd 0x380c6b06    ; 0bb8c: v_or_b32_e32 v6, v6, v53
    dd 0xbfa205c5    ; 0bb90: s_cbranch_scc1 1477
    dd 0xd44a0005, 0x02020280    ; 0bb94: v_cmp_eq_u32_e64 s5, 0, v1
    dd 0xd44a0007, 0x02020281    ; 0bb9c: v_cmp_eq_u32_e64 s7, 1, v1
    dd 0xd44a0008, 0x02020282    ; 0bba4: v_cmp_eq_u32_e64 s8, 2, v1
    dd 0xd5010005, 0x001a0b02    ; 0bbac: v_cndmask_b32_e64 v5, v2, v5, s6
    dd 0xd7600006, 0x02002b06    ; 0bbb4: v_readlane_b32 s6, v6, s21
    dd 0xd44c0002, 0x02020283    ; 0bbbc: v_cmp_gt_u32_e64 s2, 3, v1
    dd 0xd5010006, 0x00141880    ; 0bbc4: v_cndmask_b32_e64 v6, 0, s12, s5
    dd 0xd5010007, 0x00141680    ; 0bbcc: v_cndmask_b32_e64 v7, 0, s11, s5
    dd 0xd5010008, 0x00141c80    ; 0bbd4: v_cndmask_b32_e64 v8, 0, s14, s5
    dd 0xd5010009, 0x00141a80    ; 0bbdc: v_cndmask_b32_e64 v9, 0, s13, s5
    dd 0xd5010004, 0x00120905    ; 0bbe4: v_cndmask_b32_e64 v4, v5, v4, s4
    dd 0xd5010005, 0x001c2106    ; 0bbec: v_cndmask_b32_e64 v5, v6, s16, s7
    dd 0xd5010006, 0x001c1f07    ; 0bbf4: v_cndmask_b32_e64 v6, v7, s15, s7
    dd 0xd5010007, 0x001c2508    ; 0bbfc: v_cndmask_b32_e64 v7, v8, s18, s7
    dd 0xd5010009, 0x001c2309    ; 0bc04: v_cndmask_b32_e64 v9, v9, s17, s7
    dd 0xd5010003, 0x000e0704    ; 0bc0c: v_cndmask_b32_e64 v3, v4, v3, s3
    dd 0xaa848322    ; 0bc14: s_mul_u64 s[4:5], s[34:35], 3
    dd 0xd501000b, 0x00202706    ; 0bc18: v_cndmask_b32_e64 v11, v6, s19, s8
    dd 0xd5010008, 0x00200d07    ; 0bc20: v_cndmask_b32_e64 v8, v7, s6, s8
    dd 0xd501000a, 0x00202909    ; 0bc28: v_cndmask_b32_e64 v10, v9, s20, s8
    dd 0x02040503    ; 0bc30: v_cndmask_b32_e32 v2, v3, v2, vcc_lo
    dd 0xbf870091    ; 0bc34: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd7600003, 0x02002b02    ; 0bc38: v_readlane_b32 s3, v2, s21
    dd 0xd5010009, 0x00200705    ; 0bc40: v_cndmask_b32_e64 v9, v5, s3, s8
    dd 0xbe862002    ; 0bc48: s_and_saveexec_b32 s6, s2
    dd 0xbfa5047d    ; 0bc4c: s_cbranch_execz 1149
    dd 0xd60b0002, 0x04050733    ; 0bc50: v_mad_u32_u24 v2, v51, 3, v1
    dd 0x7e060280    ; 0bc58: v_mov_b32_e32 v3, 0
    dd 0xa007800b    ; 0bc5c: s_add_f32 s7, s11, 0
    dd 0x8b087e46    ; 0bc60: s_and_b32 s8, s70, exec_lo
    dd 0xbf88ff83    ; 0bc64: s_wait_alu depctr_vm_vsrc(0)
    dd 0x301a0482    ; 0bc68: v_lshlrev_b32_e32 v13, 2, v2
    dd 0x50080404    ; 0bc6c: v_add_nc_u64_e32 v[4:5], s[4:5], v[2:3]
    dd 0xa0070f07    ; 0bc70: s_add_f32 s7, s7, s15
    dd 0xbf881f9f    ; 0bc74: s_wait_alu depctr_va_vdst(1)
    dd 0xd8347400, 0x00000a0d    ; 0bc78: ds_store_b32 v13, v10 offset:29696
    dd 0xa0071307    ; 0bc80: s_add_f32 s7, s7, s19
    dd 0x3e080882    ; 0bc84: v_lshlrev_b64_e32 v[4:5], 2, v[4:5]
    dd 0xbf87009a    ; 0bc88: s_delay_alu instid0(SALU_CYCLE_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xa007ff07, 0x1e3ce508    ; 0bc8c: s_add_f32 s7, s7, 0x1e3ce508
    dd 0x500c0836    ; 0bc94: v_add_nc_u64_e32 v[6:7], s[54:55], v[4:5]
    dd 0x50080838    ; 0bc98: v_add_nc_u64_e32 v[4:5], s[56:57], v[4:5]
    dd 0xbf870129    ; 0bc9c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xd6fc7c03, 0x042c0e07    ; 0bca0: v_div_scale_f32 v3, null, s7, s7, v11
    dd 0xd6fc6a0e, 0x042c0f0b    ; 0bca8: v_div_scale_f32 v14, vcc_lo, v11, s7, v11
    dd 0x7e1e5503    ; 0bcb0: v_rcp_f32_e32 v15, v3
    dd 0x7e000000    ; 0bcb4: v_nop
    dd 0xbf870095    ; 0bcb8: s_delay_alu instid0(TRANS32_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6130010, 0x23ca1f03    ; 0bcbc: v_fma_f32 v16, -v3, v15, 1.0
    dd 0x561e1f10    ; 0bcc4: v_fmac_f32_e32 v15, v16, v15
    dd 0xbf870091    ; 0bcc8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x10201f0e    ; 0bccc: v_mul_f32_e32 v16, v14, v15
    dd 0xd6130011, 0x243a2103    ; 0bcd0: v_fma_f32 v17, -v3, v16, v14
    dd 0xbf870091    ; 0bcd8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x56201f11    ; 0bcdc: v_fmac_f32_e32 v16, v17, v15
    dd 0xd6130003, 0x243a2103    ; 0bce0: v_fma_f32 v3, -v3, v16, v14
    dd 0xbf870091    ; 0bce8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6370003, 0x04421f03    ; 0bcec: v_div_fmas_f32 v3, v3, v15, v16
    dd 0xd6270003, 0x042c0f03    ; 0bcf4: v_div_fixup_f32 v3, v3, s7, v11
    dd 0xbf870001    ; 0bcfc: s_delay_alu instid0(VALU_DEP_1)
    dd 0x10060645    ; 0bd00: v_mul_f32_e32 v3, s69, v3
    dd 0xbfa1043b    ; 0bd04: s_cbranch_scc0 1083
    dd 0xbf880f9f    ; 0bd08: s_wait_alu depctr_va_vdst(0)
    dd 0xee06807c, 0x05000000, 0x00000006    ; 0bd0c: global_store_b32 v[6:7], v10, off
    dd 0xee06807c, 0x01800000, 0x00000004    ; 0bd18: global_store_b32 v[4:5], v3, off
    dd 0xbfc50000    ; 0bd24: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 0bd28: s_wait_alu depctr_vm_vsrc(0)
    dd 0x38081aff, 0x00011c00    ; 0bd2c: v_or_b32_e32 v4, 0x11c00, v13
    dd 0x4a0a1aff, 0x00011d80    ; 0bd34: v_add_nc_u32_e32 v5, 0x11d80, v13
    dd 0xbf881f9f    ; 0bd3c: s_wait_alu depctr_va_vdst(1)
    dd 0xd8340000, 0x00000a04    ; 0bd40: ds_store_b32 v4, v10
    dd 0xbf880f9f    ; 0bd48: s_wait_alu depctr_va_vdst(0)
    dd 0xd8340000, 0x00000305    ; 0bd4c: ds_store_b32 v5, v3
    dd 0xbfa0042f    ; 0bd54: s_branch 1071
    dd 0x7e120280    ; 0bd58: v_mov_b32_e32 v9, 0
    dd 0xbe820080    ; 0bd5c: s_mov_b32 s2, 0
    dd 0xbf870009    ; 0bd60: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbf068102    ; 0bd64: s_cmp_eq_u32 s2, 1
    dd 0x986a80c1    ; 0bd68: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf068202    ; 0bd6c: s_cmp_eq_u32 s2, 2
    dd 0x02100702    ; 0bd70: v_cndmask_b32_e32 v8, v2, v3, vcc_lo
    dd 0x986a80c1    ; 0bd74: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf068302    ; 0bd78: s_cmp_eq_u32 s2, 3
    dd 0x980180c1    ; 0bd7c: s_cselect_b32 s1, -1, 0
    dd 0xbf8700c1    ; 0bd80: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_1)
    dd 0x02100908    ; 0bd84: v_cndmask_b32_e32 v8, v8, v4, vcc_lo
    dd 0xbf068402    ; 0bd88: s_cmp_eq_u32 s2, 4
    dd 0x986a80c1    ; 0bd8c: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf068502    ; 0bd90: s_cmp_eq_u32 s2, 5
    dd 0xd5010008, 0x00060b08    ; 0bd94: v_cndmask_b32_e64 v8, v8, v5, s1
    dd 0x980180c1    ; 0bd9c: s_cselect_b32 s1, -1, 0
    dd 0x81028102    ; 0bda0: s_add_co_i32 s2, s2, 1
    dd 0xbf870099    ; 0bda4: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xbf06023e    ; 0bda8: s_cmp_eq_u32 s62, s2
    dd 0x02100d08    ; 0bdac: v_cndmask_b32_e32 v8, v8, v6, vcc_lo
    dd 0xbf88ff83    ; 0bdb0: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870091    ; 0bdb4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501000a, 0x00060f08    ; 0bdb8: v_cndmask_b32_e64 v10, v8, v7, s1
    dd 0x3416149f    ; 0bdc0: v_ashrrev_i32_e32 v11, 31, v10
    dd 0xbf870001    ; 0bdc4: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd652000a, 0x0439050a    ; 0bdc8: v_lshl_add_u64 v[10:11], v[10:11], 2, v[14:15]
    dd 0xbf880f9f    ; 0bdd0: s_wait_alu depctr_va_vdst(0)
    dd 0xee05007c, 0x00000008, 0x0000000a    ; 0bdd4: global_load_b32 v8, v[10:11], off
    dd 0xbfc00000    ; 0bde0: s_wait_loadcnt 0x0
    dd 0x06121109    ; 0bde4: v_add_f32_e32 v9, v9, v8
    dd 0xbfa1ffdd    ; 0bde8: s_cbranch_scc0 65501
    dd 0xd72c0008, 0x02007d00    ; 0bdec: v_mul_lo_u32 v8, v0, s62
    dd 0xbf06813e    ; 0bdf4: s_cmp_eq_u32 s62, 1
    dd 0xbf8701d2    ; 0bdf8: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_4) | instid1(VALU_DEP_3)
    dd 0x062412ff, 0x1e3ce508    ; 0bdfc: v_add_f32_e32 v18, 0x1e3ce508, v9
    dd 0xbe830080    ; 0be04: s_mov_b32 s3, 0
    dd 0x7e120280    ; 0be08: v_mov_b32_e32 v9, 0
    dd 0x980180c1    ; 0be0c: s_cselect_b32 s1, -1, 0
    dd 0xbe82003e    ; 0be10: s_mov_b32 s2, s62
    dd 0x30261082    ; 0be14: v_lshlrev_b32_e32 v19, 2, v8
    dd 0xbf88ff83    ; 0be18: s_wait_alu depctr_vm_vsrc(0)
    dd 0x3e141082    ; 0be1c: v_lshlrev_b64_e32 v[10:11], 2, v[8:9]
    dd 0xaa840222    ; 0be20: s_mul_u64 s[4:5], s[34:35], s[2:3]
    dd 0xbf870481    ; 0be24: s_delay_alu instid0(VALU_DEP_1) | instid1(SALU_CYCLE_1)
    dd 0xd652000c, 0x04290404    ; 0be28: v_lshl_add_u64 v[12:13], s[4:5], 2, v[10:11]
    dd 0xbf870001    ; 0be30: s_delay_alu instid0(VALU_DEP_1)
    dd 0x50141836    ; 0be34: v_add_nc_u64_e32 v[10:11], s[54:55], v[12:13]
    dd 0x50181838    ; 0be38: v_add_nc_u64_e32 v[12:13], s[56:57], v[12:13]
    dd 0xbfa0001e    ; 0be3c: s_branch 30
    dd 0xee06807c, 0x08080000, 0x0000000a    ; 0be40: global_store_b32 v[10:11], v16, off scope:SCOPE_DEV
    dd 0xbfc50000    ; 0be4c: s_wait_xcnt 0x0
    dd 0xbf880f9f    ; 0be50: s_wait_alu depctr_va_vdst(0)
    dd 0xee06807c, 0x04880000, 0x0000000c    ; 0be54: global_store_b32 v[12:13], v9, off scope:SCOPE_DEV
    dd 0xbf88ff83    ; 0be60: s_wait_alu depctr_vm_vsrc(0)
    dd 0x50141484    ; 0be64: v_add_nc_u64_e32 v[10:11], 4, v[10:11]
    dd 0xbfc50000    ; 0be68: s_wait_xcnt 0x0
    dd 0x50181884    ; 0be6c: v_add_nc_u64_e32 v[12:13], 4, v[12:13]
    dd 0xcf410003, 0x00080084, 0x13001309    ; 0be70: v_dual_add_nc_u32 v9, s3, v8 :: v_dual_add_nc_u32 v19, 4, v19
    dd 0x81038103    ; 0be7c: s_add_co_i32 s3, s3, 1
    dd 0xbf870099    ; 0be80: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xbf06033e    ; 0be84: s_cmp_eq_u32 s62, s3
    dd 0x32221283    ; 0be88: v_lshrrev_b32_e32 v17, 3, v9
    dd 0xd5180009, 0x02010309    ; 0be8c: v_lshlrev_b32_e64 v9, v9, 1
    dd 0xbf870092    ; 0be94: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x362222ff, 0x1ffffffc    ; 0be98: v_and_b32_e32 v17, 0x1ffffffc, v17
    dd 0xd6350010, 0x04451910    ; 0bea0: v_mad_u32 v16, v16, 12, v17
    dd 0xbf880f9f    ; 0bea8: s_wait_alu depctr_va_vdst(0)
    dd 0xd8286200, 0x00000910    ; 0beac: ds_or_b32 v16, v9 offset:25088
    dd 0xbfa20052    ; 0beb4: s_cbranch_scc1 82
    dd 0xbf068103    ; 0beb8: s_cmp_eq_u32 s3, 1
    dd 0x986a80c1    ; 0bebc: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf068203    ; 0bec0: s_cmp_eq_u32 s3, 2
    dd 0xbf88ff83    ; 0bec4: s_wait_alu depctr_vm_vsrc(0)
    dd 0x02120702    ; 0bec8: v_cndmask_b32_e32 v9, v2, v3, vcc_lo
    dd 0x986a80c1    ; 0becc: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf068303    ; 0bed0: s_cmp_eq_u32 s3, 3
    dd 0x980280c1    ; 0bed4: s_cselect_b32 s2, -1, 0
    dd 0xbf8700c1    ; 0bed8: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_1)
    dd 0x02120909    ; 0bedc: v_cndmask_b32_e32 v9, v9, v4, vcc_lo
    dd 0xbf068403    ; 0bee0: s_cmp_eq_u32 s3, 4
    dd 0x986a80c1    ; 0bee4: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf068503    ; 0bee8: s_cmp_eq_u32 s3, 5
    dd 0xd5010009, 0x000a0b09    ; 0beec: v_cndmask_b32_e64 v9, v9, v5, s2
    dd 0x980280c1    ; 0bef4: s_cselect_b32 s2, -1, 0
    dd 0x8b047e46    ; 0bef8: s_and_b32 s4, s70, exec_lo
    dd 0xbf870091    ; 0befc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x02120d09    ; 0bf00: v_cndmask_b32_e32 v9, v9, v6, vcc_lo
    dd 0xd5010010, 0x000a0f09    ; 0bf04: v_cndmask_b32_e64 v16, v9, v7, s2
    dd 0xbf870001    ; 0bf0c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x3422209f    ; 0bf10: v_ashrrev_i32_e32 v17, 31, v16
    dd 0xbf881f9f    ; 0bf14: s_wait_alu depctr_va_vdst(1)
    dd 0xd8347400, 0x00001013    ; 0bf18: ds_store_b32 v19, v16 offset:29696
    dd 0xd6520014, 0x04390510    ; 0bf20: v_lshl_add_u64 v[20:21], v[16:17], 2, v[14:15]
    dd 0xbf880f9f    ; 0bf28: s_wait_alu depctr_va_vdst(0)
    dd 0xee05007c, 0x00000009, 0x00000014    ; 0bf2c: global_load_b32 v9, v[20:21], off
    dd 0xbfc00000    ; 0bf38: s_wait_loadcnt 0x0
    dd 0xd6fc7c11, 0x04262512    ; 0bf3c: v_div_scale_f32 v17, null, v18, v18, v9
    dd 0xbf88ff83    ; 0bf44: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbfc50000    ; 0bf48: s_wait_xcnt 0x0
    dd 0xd6fc6a14, 0x04262509    ; 0bf4c: v_div_scale_f32 v20, vcc_lo, v9, v18, v9
    dd 0xbf8702a2    ; 0bf54: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(TRANS32_DEP_1)
    dd 0x7e2a5511    ; 0bf58: v_rcp_f32_e32 v21, v17
    dd 0x7e000000    ; 0bf5c: v_nop
    dd 0xd6130016, 0x23ca2b11    ; 0bf60: v_fma_f32 v22, -v17, v21, 1.0
    dd 0xbf870091    ; 0bf68: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x562a2b16    ; 0bf6c: v_fmac_f32_e32 v21, v22, v21
    dd 0x102c2b14    ; 0bf70: v_mul_f32_e32 v22, v20, v21
    dd 0xbf870091    ; 0bf74: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6130017, 0x24522d11    ; 0bf78: v_fma_f32 v23, -v17, v22, v20
    dd 0x562c2b17    ; 0bf80: v_fmac_f32_e32 v22, v23, v21
    dd 0xbf870091    ; 0bf84: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6130011, 0x24522d11    ; 0bf88: v_fma_f32 v17, -v17, v22, v20
    dd 0xd6370011, 0x045a2b11    ; 0bf90: v_div_fmas_f32 v17, v17, v21, v22
    dd 0xbf870091    ; 0bf98: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6270011, 0x04262511    ; 0bf9c: v_div_fixup_f32 v17, v17, v18, v9
    dd 0xd5010009, 0x00061311    ; 0bfa4: v_cndmask_b32_e64 v9, v17, v9, s1
    dd 0xbf870001    ; 0bfac: s_delay_alu instid0(VALU_DEP_1)
    dd 0x10121245    ; 0bfb0: v_mul_f32_e32 v9, s69, v9
    dd 0xbfa1ffa2    ; 0bfb4: s_cbranch_scc0 65442
    dd 0xee06807c, 0x08000000, 0x0000000a    ; 0bfb8: global_store_b32 v[10:11], v16, off
    dd 0xbf880f9f    ; 0bfc4: s_wait_alu depctr_va_vdst(0)
    dd 0xee06807c, 0x04800000, 0x0000000c    ; 0bfc8: global_store_b32 v[12:13], v9, off
    dd 0x4a2226ff, 0x00011c00    ; 0bfd4: v_add_nc_u32_e32 v17, 0x11c00, v19
    dd 0x4a2826ff, 0x00011d80    ; 0bfdc: v_add_nc_u32_e32 v20, 0x11d80, v19
    dd 0xbf881f9f    ; 0bfe4: s_wait_alu depctr_va_vdst(1)
    dd 0xd8340000, 0x00001011    ; 0bfe8: ds_store_b32 v17, v16
    dd 0xbf880f9f    ; 0bff0: s_wait_alu depctr_va_vdst(0)
    dd 0xd8340000, 0x00000914    ; 0bff4: ds_store_b32 v20, v9
    dd 0xbfa0ff98    ; 0bffc: s_branch 65432
    dd 0x8c7e127e    ; 0c000: s_or_b32 exec_lo, exec_lo, s18
    dd 0xbfa0f264    ; 0c004: s_branch 62052
    dd 0xbe832002    ; 0c008: s_and_saveexec_b32 s3, s2
    dd 0xbf870009    ; 0c00c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8d0d037e    ; 0c010: s_xor_b32 s13, exec_lo, s3
    dd 0xbfa50072    ; 0c014: s_cbranch_execz 114
    dd 0xbfc00000    ; 0c018: s_wait_loadcnt 0x0
    dd 0xbf88ff83    ; 0c01c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf451083, 0x00000082, 0x02000001    ; 0c020: v_dual_lshlrev_b32 v1, 3, v0 :: v_dual_lshlrev_b32 v2, 2, v0
    dd 0x7c920081    ; 0c02c: v_cmp_lt_u32_e32 vcc_lo, 1, v0
    dd 0xd4490003, 0x02020083    ; 0c030: v_cmp_lt_u32_e64 s3, 3, v0
    dd 0xd4490004, 0x02020087    ; 0c038: v_cmp_lt_u32_e64 s4, 7, v0
    dd 0xd4490005, 0x0202008f    ; 0c040: v_cmp_lt_u32_e64 s5, 15, v0
    dd 0xd44a0006, 0x0202009f    ; 0c048: v_cmp_eq_u32_e64 s6, 31, v0
    dd 0x4a0602ff, 0x00013700    ; 0c050: v_add_nc_u32_e32 v3, 0x13700, v1
    dd 0x4a0804ff, 0x0000007c    ; 0c058: v_add_nc_u32_e32 v4, 0x7c, v2
    dd 0x4a0a04ff, 0x00000078    ; 0c060: v_add_nc_u32_e32 v5, 0x78, v2
    dd 0x4a0c04ff, 0x00000070    ; 0c068: v_add_nc_u32_e32 v6, 0x70, v2
    dd 0xbe8e00ff, 0x00000060    ; 0c070: s_mov_b32 s14, 0x60
    dd 0xbf870009    ; 0c078: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf41200e, 0x000200c0, 0x08140207    ; 0c07c: v_dual_add_nc_u32 v7, s14, v2 :: v_dual_bitop2_b32 v8, 64, v2 bitop3:0x14
    dd 0x4a1202ff, 0x00013a00    ; 0c088: v_add_nc_u32_e32 v9, 0x13a00, v1
    dd 0x360208ff, 0x0000007c    ; 0c090: v_and_b32_e32 v1, 0x7c, v4
    dd 0x36080aff, 0x0000007c    ; 0c098: v_and_b32_e32 v4, 0x7c, v5
    dd 0x360a0cff, 0x0000007c    ; 0c0a0: v_and_b32_e32 v5, 0x7c, v6
    dd 0x360c0eff, 0x0000007c    ; 0c0a8: v_and_b32_e32 v6, 0x7c, v7
    dd 0x91077e07    ; 0c0b0: s_and_not1_b32 s7, s7, exec_lo
    dd 0x8b060c06    ; 0c0b4: s_and_b32 s6, s6, s12
    dd 0xbf885f9f    ; 0c0b8: s_wait_alu depctr_va_vdst(5)
    dd 0xd9d80000, 0x02000003    ; 0c0bc: ds_load_b64 v[2:3], v3
    dd 0x8c070607    ; 0c0c4: s_or_b32 s7, s7, s6
    dd 0xbfc60000    ; 0c0c8: s_wait_dscnt 0x0
    dd 0xcf555090, 0x00020090, 0x0a000307    ; 0c0cc: v_dual_lshrrev_b32 v7, 16, v2 :: v_dual_lshrrev_b32 v10, 16, v3
    dd 0x361604ff, 0x0000ffff    ; 0c0d8: v_and_b32_e32 v11, 0xffff, v2
    dd 0xbf88ff83    ; 0c0e0: s_wait_alu depctr_vm_vsrc(0)
    dd 0x360606ff, 0x0000ffff    ; 0c0e4: v_and_b32_e32 v3, 0xffff, v3
    dd 0xbf870092    ; 0c0ec: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf450090, 0x00020107, 0x07000b02    ; 0c0f0: v_dual_lshlrev_b32 v2, 16, v2 :: v_dual_add_nc_u32 v7, v7, v11
    dd 0x4a160707    ; 0c0fc: v_add_nc_u32_e32 v11, v7, v3
    dd 0xbf870001    ; 0c100: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4a06150b    ; 0c104: v_add_nc_u32_e32 v3, v11, v10
    dd 0xbf880f9f    ; 0c108: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x01000301    ; 0c10c: ds_bpermute_b32 v1, v1, v3
    dd 0xbfc60000    ; 0c114: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 0c118: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd5010001, 0x00010101    ; 0c11c: v_cndmask_b32_e64 v1, v1, 0, s0
    dd 0xbf870001    ; 0c124: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4a020701    ; 0c128: v_add_nc_u32_e32 v1, v1, v3
    dd 0xbf880f9f    ; 0c12c: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x04000104    ; 0c130: ds_bpermute_b32 v4, v4, v1
    dd 0xbfc60000    ; 0c138: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 0c13c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x02080880    ; 0c140: v_cndmask_b32_e32 v4, 0, v4, vcc_lo
    dd 0xbf870001    ; 0c144: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4a020304    ; 0c148: v_add_nc_u32_e32 v1, v4, v1
    dd 0xbf880f9f    ; 0c14c: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x04000105    ; 0c150: ds_bpermute_b32 v4, v5, v1
    dd 0xbfc60000    ; 0c158: s_wait_dscnt 0x0
    dd 0xd5010004, 0x000e0880    ; 0c15c: v_cndmask_b32_e64 v4, 0, v4, s3
    dd 0xbf88ff83    ; 0c164: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870001    ; 0c168: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4a020304    ; 0c16c: v_add_nc_u32_e32 v1, v4, v1
    dd 0xbf880f9f    ; 0c170: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x04000106    ; 0c174: ds_bpermute_b32 v4, v6, v1
    dd 0xbfc60000    ; 0c17c: s_wait_dscnt 0x0
    dd 0xd5010004, 0x00120880    ; 0c180: v_cndmask_b32_e64 v4, 0, v4, s4
    dd 0xbf88ff83    ; 0c188: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870001    ; 0c18c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4a020304    ; 0c190: v_add_nc_u32_e32 v1, v4, v1
    dd 0xbf880f9f    ; 0c194: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x04000108    ; 0c198: ds_bpermute_b32 v4, v8, v1
    dd 0xbfc60000    ; 0c1a0: s_wait_dscnt 0x0
    dd 0xd5010004, 0x00160880    ; 0c1a4: v_cndmask_b32_e64 v4, 0, v4, s5
    dd 0xbf88ff83    ; 0c1ac: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870091    ; 0c1b0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a020304    ; 0c1b4: v_add_nc_u32_e32 v1, v4, v1
    dd 0x4c080701    ; 0c1b8: v_sub_nc_u32_e32 v4, v1, v3
    dd 0xbf870131    ; 0c1bc: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0x4a060f04    ; 0c1c0: v_add_nc_u32_e32 v3, v4, v7
    dd 0x4a0a1704    ; 0c1c4: v_add_nc_u32_e32 v5, v4, v11
    dd 0xcc0a4002, 0x0a020902    ; 0c1c8: v_pk_add_u16 v2, v2, v4 op_sel_hi:[1,0]
    dd 0x7f063905    ; 0c1d0: v_mov_b16_e32 v3.h, v5.l
    dd 0xbf880f9f    ; 0c1d4: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340000, 0x00000209    ; 0c1d8: ds_store_b64 v9, v[2:3]
    dd 0x8c7e0d7e    ; 0c1e0: s_or_b32 exec_lo, exec_lo, s13
    dd 0xbfa0f850    ; 0c1e4: s_branch 63568
    dd 0x8c7e037e    ; 0c1e8: s_or_b32 exec_lo, exec_lo, s3
    dd 0xbfa0f79b    ; 0c1ec: s_branch 63387
    dd 0x8c7e0a7e    ; 0c1f0: s_or_b32 exec_lo, exec_lo, s10
    dd 0xbfa0e712    ; 0c1f4: s_branch 59154
    dd 0xbe81007e    ; 0c1f8: s_mov_b32 s1, exec_lo
    dd 0x7d88000d    ; 0c1fc: v_cmpx_gt_i32_e32 s13, v0
    dd 0xbfa50125    ; 0c200: s_cbranch_execz 293
    dd 0xa982ff3a, 0x00000050    ; 0c204: s_add_nc_u64 s[2:3], s[58:59], 0x50
    dd 0xbe840080    ; 0c20c: s_mov_b32 s4, 0
    dd 0x7e0a0280    ; 0c210: v_mov_b32_e32 v5, 0
    dd 0xbe880080    ; 0c214: s_mov_b32 s8, 0
    dd 0xbfa0001a    ; 0c218: s_branch 26
    dd 0x8c7e097e    ; 0c21c: s_or_b32 exec_lo, exec_lo, s9
    dd 0xbf88ff83    ; 0c220: s_wait_alu depctr_vm_vsrc(0)
    dd 0x30080282    ; 0c224: v_lshlrev_b32_e32 v4, 2, v1
    dd 0xbf870001    ; 0c228: s_delay_alu instid0(VALU_DEP_1)
    dd 0x5004090e    ; 0c22c: v_add_nc_u64_e32 v[2:3], v[14:15], v[4:5]
    dd 0xbf880f9f    ; 0c230: s_wait_alu depctr_va_vdst(0)
    dd 0xee06807c, 0x03000000, 0x00001002    ; 0c234: global_store_b32 v[2:3], v6, off offset:16
    dd 0xbfc00000    ; 0c240: s_wait_loadcnt 0x0
    dd 0xbf850001    ; 0c244: s_clause 0x1
    dd 0xee06807c, 0x08000000, 0x00005002    ; 0c248: global_store_b32 v[2:3], v16, off offset:80
    dd 0xee06807c, 0x00000000, 0x00009002    ; 0c254: global_store_b32 v[2:3], v0, off offset:144
    dd 0xbfc50000    ; 0c260: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 0c264: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a0000ff, 0x00000100    ; 0c268: v_add_nc_u32_e32 v0, 0x100, v0
    dd 0xbf8704a1    ; 0c270: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x7c86000d    ; 0c274: v_cmp_le_i32_e32 vcc_lo, s13, v0
    dd 0x8c08086a    ; 0c278: s_or_b32 s8, vcc_lo, s8
    dd 0x917e087e    ; 0c27c: s_and_not1_b32 exec_lo, exec_lo, s8
    dd 0xbfa50105    ; 0c280: s_cbranch_execz 261
    dd 0xd72c0004, 0x02001900    ; 0c284: v_mul_lo_u32 v4, v0, s12
    dd 0xbf88ff83    ; 0c28c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e020305    ; 0c290: v_mov_b32_e32 v1, v5
    dd 0xbf870191    ; 0c294: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x3e040082    ; 0c298: v_lshlrev_b64_e32 v[2:3], 2, v[0:1]
    dd 0xcf555091, 0x00040095, 0x01000406    ; 0c29c: v_dual_lshrrev_b32 v6, 17, v4 :: v_dual_lshrrev_b32 v1, 21, v4
    dd 0xbf870002    ; 0c2a8: s_delay_alu instid0(VALU_DEP_2)
    dd 0x50100436    ; 0c2ac: v_add_nc_u64_e32 v[8:9], s[54:55], v[2:3]
    dd 0x5014040a    ; 0c2b0: v_add_nc_u64_e32 v[10:11], s[10:11], v[2:3]
    dd 0x50180438    ; 0c2b4: v_add_nc_u64_e32 v[12:13], s[56:57], v[2:3]
    dd 0xbf880f9f    ; 0c2b8: s_wait_alu depctr_va_vdst(0)
    dd 0xee05007c, 0x00000002, 0x00000008    ; 0c2bc: global_load_b32 v2, v[8:9], off
    dd 0xee05007c, 0x00000004, 0x0000000a    ; 0c2c8: global_load_b32 v4, v[10:11], off
    dd 0xee05007c, 0x00000010, 0x0000000c    ; 0c2d4: global_load_b32 v16, v[12:13], off
    dd 0xbfc00002    ; 0c2e0: s_wait_loadcnt 0x2
    dd 0x30060481    ; 0c2e4: v_lshlrev_b32_e32 v3, 1, v2
    dd 0xbf870001    ; 0c2e8: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd60b0001, 0x040dff01, 0x00000300    ; 0c2ec: v_mad_u32_u24 v1, v1, 0x300, v3
    dd 0x4a0606ff, 0x00013a00    ; 0c2f8: v_add_nc_u32_e32 v3, 0x13a00, v3
    dd 0xbf881f9f    ; 0c300: s_wait_alu depctr_va_vdst(1)
    dd 0xd8f07400, 0x01000001    ; 0c304: ds_load_u16 v1, v1 offset:29696
    dd 0xbfc50002    ; 0c30c: s_wait_xcnt 0x2
    dd 0xbf880f83    ; 0c310: s_wait_alu depctr_va_vdst(0) depctr_vm_vsrc(0)
    dd 0xd8f00000, 0x08000003    ; 0c314: ds_load_u16 v8, v3
    dd 0xbfc80101    ; 0c31c: s_wait_loadcnt_dscnt 0x101
    dd 0x4a0e0304    ; 0c320: v_add_nc_u32_e32 v7, v4, v1
    dd 0xbf8700a1    ; 0c324: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xcf552084, 0x0007008f, 0x01400704    ; 0c328: v_dual_lshrrev_b32 v4, 4, v7 :: v_dual_bitop2_b32 v1, 15, v7 bitop3:0x40
    dd 0xbfc60000    ; 0c334: s_wait_dscnt 0x0
    dd 0x4a081104    ; 0c338: v_add_nc_u32_e32 v4, v4, v8
    dd 0xbf870001    ; 0c33c: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd6fa000e, 0x00e9ff04, 0x000000d0    ; 0c340: v_mad_nc_u64_u32 v[14:15], v4, 0xd0, s[58:59]
    dd 0xbe89007e    ; 0c34c: s_mov_b32 s9, exec_lo
    dd 0xbfc50000    ; 0c350: s_wait_xcnt 0x0
    dd 0x7d940280    ; 0c354: v_cmpx_eq_u32_e32 0, v1
    dd 0xbfa5ffb0    ; 0c358: s_cbranch_execz 65456
    dd 0xbf88ff83    ; 0c35c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a0606ff, 0xfffffa00    ; 0c360: v_add_nc_u32_e32 v3, 0xfffffa00, v3
    dd 0xbf880f9f    ; 0c368: s_wait_alu depctr_va_vdst(0)
    dd 0xd8f00000, 0x03000003    ; 0c36c: ds_load_u16 v3, v3
    dd 0xbfc60000    ; 0c374: s_wait_dscnt 0x0
    dd 0x4c140f03    ; 0c378: v_sub_nc_u32_e32 v10, v3, v7
    dd 0xbf870001    ; 0c37c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7c981490    ; 0c380: v_cmp_gt_u32_e32 vcc_lo, 16, v10
    dd 0xbf88ff83    ; 0c384: s_wait_alu depctr_vm_vsrc(0)
    dd 0x26061490    ; 0c388: v_min_u32_e32 v3, 16, v10
    dd 0xbf880f9f    ; 0c38c: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x01000000, 0x0000000e    ; 0c390: global_store_b128 v[14:15], v[2:5], off
    dd 0xbfc50000    ; 0c39c: s_wait_xcnt 0x0
    dd 0x8b7e6a7e    ; 0c3a0: s_and_b32 exec_lo, exec_lo, vcc_lo
    dd 0xbfa5ff9d    ; 0c3a4: s_cbranch_execz 65437
    dd 0xbf88ff83    ; 0c3a8: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a040683    ; 0c3ac: v_add_nc_u32_e32 v2, 3, v3
    dd 0xbf8700a1    ; 0c3b0: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x3616049c    ; 0c3b4: v_and_b32_e32 v11, 28, v2
    dd 0xbe85007e    ; 0c3b8: s_mov_b32 s5, exec_lo
    dd 0x7d98070b    ; 0c3bc: v_cmpx_gt_u32_e32 v11, v3
    dd 0xbfa50020    ; 0c3c0: s_cbranch_execz 32
    dd 0x4c0e070b    ; 0c3c4: v_sub_nc_u32_e32 v7, v11, v3
    dd 0x7c981490    ; 0c3c8: v_cmp_gt_u32_e32 vcc_lo, 16, v10
    dd 0xbe860080    ; 0c3cc: s_mov_b32 s6, 0
    dd 0xca120105, 0x03021490    ; 0c3d0: v_dual_mov_b32 v3, v5 :: v_dual_cndmask_b32 v2, 16, v10
    dd 0xbf870091    ; 0c3d8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x30040482    ; 0c3dc: v_lshlrev_b32_e32 v2, 2, v2
    dd 0xd6fa0002, 0x0409ff04, 0x000000d0    ; 0c3e0: v_mad_nc_u64_u32 v[2:3], v4, 0xd0, v[2:3]
    dd 0xbf870001    ; 0c3ec: s_delay_alu instid0(VALU_DEP_1)
    dd 0x50040402    ; 0c3f0: v_add_nc_u64_e32 v[2:3], s[2:3], v[2:3]
    dd 0xbf880f9f    ; 0c3f4: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850002    ; 0c3f8: s_clause 0x2
    dd 0xee06807c, 0x03000000, 0xffffc002    ; 0c3fc: global_store_b32 v[2:3], v6, off offset:-64
    dd 0xee06807c, 0x02800000, 0x00000002    ; 0c408: global_store_b32 v[2:3], v5, off
    dd 0xee06807c, 0x02800000, 0x00004002    ; 0c414: global_store_b32 v[2:3], v5, off offset:64
    dd 0xbfc50000    ; 0c420: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 0c424: s_wait_alu depctr_vm_vsrc(0)
    dd 0x50040484    ; 0c428: v_add_nc_u64_e32 v[2:3], 4, v[2:3]
    dd 0x4a0e0ec1    ; 0c42c: v_add_nc_u32_e32 v7, -1, v7
    dd 0xbf8704a1    ; 0c430: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x7c940e80    ; 0c434: v_cmp_eq_u32_e32 vcc_lo, 0, v7
    dd 0x8c06066a    ; 0c438: s_or_b32 s6, vcc_lo, s6
    dd 0x917e067e    ; 0c43c: s_and_not1_b32 exec_lo, exec_lo, s6
    dd 0xbfa6ffec    ; 0c440: s_cbranch_execnz 65516
    dd 0x8c7e057e    ; 0c444: s_or_b32 exec_lo, exec_lo, s5
    dd 0x7c981690    ; 0c448: v_cmp_gt_u32_e32 vcc_lo, 16, v11
    dd 0x8b7e6a7e    ; 0c44c: s_and_b32 exec_lo, exec_lo, vcc_lo
    dd 0xbfa5ff72    ; 0c450: s_cbranch_execz 65394
    dd 0xca100106, 0x07080106    ; 0c454: v_dual_mov_b32 v7, v6 :: v_dual_mov_b32 v8, v6
    dd 0xcf210106, 0x000000c4, 0x11000b09    ; 0c45c: v_dual_mov_b32 v9, v6 :: v_dual_add_nc_u32 v17, -4, v11
    dd 0x7e060305    ; 0c468: v_mov_b32_e32 v3, v5
    dd 0x7c981490    ; 0c46c: v_cmp_gt_u32_e32 vcc_lo, 16, v10
    dd 0xbe850004    ; 0c470: s_mov_b32 s5, s4
    dd 0xbe860004    ; 0c474: s_mov_b32 s6, s4
    dd 0xbe870004    ; 0c478: s_mov_b32 s7, s4
    dd 0xbe8e0080    ; 0c47c: s_mov_b32 s14, 0
    dd 0x02041490    ; 0c480: v_cndmask_b32_e32 v2, 16, v10, vcc_lo
    dd 0x7e183a06    ; 0c484: v_mov_b64_e32 v[12:13], s[6:7]
    dd 0x7e143a04    ; 0c488: v_mov_b64_e32 v[10:11], s[4:5]
    dd 0xbf870093    ; 0c48c: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6460002, 0x02310502    ; 0c490: v_lshl_add_u32 v2, v2, 2, 12
    dd 0x360404ff, 0x000000f0    ; 0c498: v_and_b32_e32 v2, 0xf0, v2
    dd 0xbf870091    ; 0c4a0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6fa0002, 0x0409ff04, 0x000000d0    ; 0c4a4: v_mad_nc_u64_u32 v[2:3], v4, 0xd0, v[2:3]
    dd 0x50040402    ; 0c4b0: v_add_nc_u64_e32 v[2:3], s[2:3], v[2:3]
    dd 0xbf880f9f    ; 0c4b4: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850002    ; 0c4b8: s_clause 0x2
    dd 0xee07407c, 0x03000000, 0xffffc002    ; 0c4bc: global_store_b128 v[2:3], v[6:9], off offset:-64
    dd 0xee07407c, 0x05000000, 0x00000002    ; 0c4c8: global_store_b128 v[2:3], v[10:13], off
    dd 0xee07407c, 0x05000000, 0x00004002    ; 0c4d4: global_store_b128 v[2:3], v[10:13], off offset:64
    dd 0xbfc50000    ; 0c4e0: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 0c4e4: s_wait_alu depctr_vm_vsrc(0)
    dd 0x50040490    ; 0c4e8: v_add_nc_u64_e32 v[2:3], 16, v[2:3]
    dd 0x4a222284    ; 0c4ec: v_add_nc_u32_e32 v17, 4, v17
    dd 0xbf8704a1    ; 0c4f0: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x7c92228b    ; 0c4f4: v_cmp_lt_u32_e32 vcc_lo, 11, v17
    dd 0x8c0e0e6a    ; 0c4f8: s_or_b32 s14, vcc_lo, s14
    dd 0x917e0e7e    ; 0c4fc: s_and_not1_b32 exec_lo, exec_lo, s14
    dd 0xbfa6ffec    ; 0c500: s_cbranch_execnz 65516
    dd 0xbfa0ff45    ; 0c504: s_branch 65349
    dd 0xbfc60000    ; 0c508: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 0c50c: s_barrier_signal -1
    dd 0xbfc00002    ; 0c510: s_wait_loadcnt 0x2
    dd 0xbf88ff83    ; 0c514: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf548084, 0x00000004, 0x00000002    ; 0c518: v_dual_lshrrev_b32 v2, 4, v0 :: v_dual_mov_b32 v0, s4
    dd 0x7e020205    ; 0c524: v_mov_b32_e32 v1, s5
    dd 0xbf94ffff    ; 0c528: s_barrier_wait 0xffff
    dd 0xbf880f9f    ; 0c52c: s_wait_alu depctr_va_vdst(0)
    dd 0xd8f00000, 0x01000001    ; 0c530: ds_load_u16 v1, v1
    dd 0xd8f00000, 0x00000000    ; 0c538: ds_load_u16 v0, v0
    dd 0xbfc60000    ; 0c540: s_wait_dscnt 0x0
    dd 0x4a100101    ; 0c544: v_add_nc_u32_e32 v8, v1, v0
    dd 0xbe82007e    ; 0c548: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 0c54c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d921102    ; 0c550: v_cmpx_lt_u32_e32 v2, v8
    dd 0xbfa50052    ; 0c554: s_cbranch_execz 82
    dd 0x7c946480    ; 0c558: v_cmp_eq_u32_e32 vcc_lo, 0, v50
    dd 0xca220080, 0x03046482    ; 0c55c: v_dual_mov_b32 v3, 0 :: v_dual_lshlrev_b32 v4, 2, v50
    dd 0xbe830080    ; 0c564: s_mov_b32 s3, 0
    dd 0xbf870001    ; 0c568: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7e0a0303    ; 0c56c: v_mov_b32_e32 v5, v3
    dd 0xbfa0001b    ; 0c570: s_branch 27
    dd 0x8c7e017e    ; 0c574: s_or_b32 exec_lo, exec_lo, s1
    dd 0xbfc60000    ; 0c578: s_wait_dscnt 0x0
    dd 0xd72c000b, 0x0202160c    ; 0c57c: v_mul_lo_u32 v11, s12, v11
    dd 0xbf88ff83    ; 0c584: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870002    ; 0c588: s_delay_alu instid0(VALU_DEP_2)
    dd 0x50000906    ; 0c58c: v_add_nc_u64_e32 v[0:1], v[6:7], v[4:5]
    dd 0x4a040490    ; 0c590: v_add_nc_u32_e32 v2, 16, v2
    dd 0xbf881f9f    ; 0c594: s_wait_alu depctr_va_vdst(1)
    dd 0xbf850001    ; 0c598: s_clause 0x1
    dd 0xee06807c, 0x05000000, 0x00005000    ; 0c59c: global_store_b32 v[0:1], v10, off offset:80
    dd 0xee06807c, 0x04800000, 0x00009000    ; 0c5a8: global_store_b32 v[0:1], v9, off offset:144
    dd 0xd44e0001, 0x02021102    ; 0c5b4: v_cmp_ge_u32_e64 s1, v2, v8
    dd 0x320c1691    ; 0c5bc: v_lshrrev_b32_e32 v6, 17, v11
    dd 0x8c030301    ; 0c5c0: s_or_b32 s3, s1, s3
    dd 0xbf880f9f    ; 0c5c4: s_wait_alu depctr_va_vdst(0)
    dd 0xee06807c, 0x03000000, 0x00001000    ; 0c5c8: global_store_b32 v[0:1], v6, off offset:16
    dd 0xbfc50000    ; 0c5d4: s_wait_xcnt 0x0
    dd 0x917e037e    ; 0c5d8: s_and_not1_b32 exec_lo, exec_lo, s3
    dd 0xbfa50030    ; 0c5dc: s_cbranch_execz 48
    dd 0xbf88ff83    ; 0c5e0: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd72c0006, 0x02013902    ; 0c5e4: v_mul_lo_u32 v6, v2, 28
    dd 0xca220080, 0x0a060482    ; 0c5ec: v_dual_mov_b32 v10, 0 :: v_dual_lshlrev_b32 v7, 2, v2
    dd 0x7e120280    ; 0c5f4: v_mov_b32_e32 v9, 0
    dd 0xbf881f9f    ; 0c5f8: s_wait_alu depctr_va_vdst(1)
    dd 0xd8d8dd00, 0x00000007    ; 0c5fc: ds_load_b32 v0, v7 offset:56576
    dd 0xbfc60000    ; 0c604: s_wait_dscnt 0x0
    dd 0x32020098    ; 0c608: v_lshrrev_b32_e32 v1, 24, v0
    dd 0xbf870091    ; 0c60c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd4490001, 0x02020332    ; 0c610: v_cmp_lt_u32_e64 s1, v50, v1
    dd 0xd501000b, 0x00066480    ; 0c618: v_cndmask_b32_e64 v11, 0, v50, s1
    dd 0xbf870091    ; 0c620: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x30161681    ; 0c624: v_lshlrev_b32_e32 v11, 1, v11
    dd 0xd6550006, 0x042e0d07    ; 0c628: v_add3_u32 v6, v7, v6, v11
    dd 0xbf880f9f    ; 0c630: s_wait_alu depctr_va_vdst(0)
    dd 0xd8f0a400, 0x0b000006    ; 0c634: ds_load_u16 v11, v6 offset:41984
    dd 0xbe842001    ; 0c63c: s_and_saveexec_b32 s4, s1
    dd 0xbfa50007    ; 0c640: s_cbranch_execz 7
    dd 0xbfc60000    ; 0c644: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 0c648: s_wait_alu depctr_vm_vsrc(0)
    dd 0xca22010b, 0x09061682    ; 0c64c: v_dual_mov_b32 v9, v11 :: v_dual_lshlrev_b32 v6, 2, v11
    dd 0xbf880f9f    ; 0c654: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d8e420, 0x0a000006    ; 0c658: ds_load_b32 v10, v6 offset:58400
    dd 0x8c7e047e    ; 0c660: s_or_b32 exec_lo, exec_lo, s4
    dd 0xbf88ff83    ; 0c664: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd6fa0006, 0x00e9ff02, 0x000000d0    ; 0c668: v_mad_nc_u64_u32 v[6:7], v2, 0xd0, s[58:59]
    dd 0xbe81206a    ; 0c674: s_and_saveexec_b32 s1, vcc_lo
    dd 0xbfa5ffbe    ; 0c678: s_cbranch_execz 65470
    dd 0x360000ff, 0x00000fff    ; 0c67c: v_and_b32_e32 v0, 0xfff, v0
    dd 0xbf880f9f    ; 0c684: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x00000000, 0x00000006    ; 0c688: global_store_b128 v[6:7], v[0:3], off
    dd 0xbfa0ffb7    ; 0c694: s_branch 65463
    dd 0x8c7e017e    ; 0c698: s_or_b32 exec_lo, exec_lo, s1
    dd 0xbfa00001    ; 0c69c: s_branch 1
    dd 0x8c7e027e    ; 0c6a0: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbe812000    ; 0c6a4: s_and_saveexec_b32 s1, s0
    dd 0xbfa50006    ; 0c6a8: s_cbranch_execz 6
    dd 0xbf88ff83    ; 0c6ac: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e000280    ; 0c6b0: v_mov_b32_e32 v0, 0
    dd 0xbf880f9f    ; 0c6b4: s_wait_alu depctr_va_vdst(0)
    dd 0xee068034, 0x00080000, 0x00000000    ; 0c6b8: global_store_b32 v0, v0, s[52:53] scope:SCOPE_DEV
    dd 0xbfb60003    ; 0c6c4: s_sendmsg sendmsg(MSG_DEALLOC_VGPRS)
    dd 0xbfb00000    ; 0c6c8: s_endpgm
    dd 0xbf870091    ; 0c6cc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003c, 0x003676ff, 0x7fffffff    ; 0c6d0: v_cndmask_b32_e64 v60, 0x7fffffff, v59, s13
    dd 0x7e7a02fa, 0xff01613c    ; 0c6dc: v_mov_b32_dpp v61, v60 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0c6e4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x22787b3c    ; 0c6e8: v_min_i32_e32 v60, v60, v61
    dd 0x7e7a02fa, 0xff01623c    ; 0c6ec: v_mov_b32_dpp v61, v60 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0c6f4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x22787b3c    ; 0c6f8: v_min_i32_e32 v60, v60, v61
    dd 0x7e7a02fa, 0xff01643c    ; 0c6fc: v_mov_b32_dpp v61, v60 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0c704: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x22787b3c    ; 0c708: v_min_i32_e32 v60, v60, v61
    dd 0x7e7a02fa, 0xff01683c    ; 0c70c: v_mov_b32_dpp v61, v60 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf870001    ; 0c714: s_delay_alu instid0(VALU_DEP_1)
    dd 0x22787b3c    ; 0c718: v_min_i32_e32 v60, v60, v61
    dd 0xbf880f9f    ; 0c71c: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x3d003c36    ; 0c720: ds_bpermute_b32 v61, v54, v60
    dd 0xbfc60000    ; 0c728: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 0c72c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x22787b3c    ; 0c730: v_min_i32_e32 v60, v60, v61
    dd 0xbf8704a1    ; 0c734: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xd44a000e, 0x0202793b    ; 0c738: v_cmp_eq_u32_e64 s14, v59, v60
    dd 0x8b0d0e0d    ; 0c740: s_and_b32 s13, s13, s14
    dd 0xd501003c, 0x00350280    ; 0c744: v_cndmask_b32_e64 v60, 0, 1, s13
    dd 0xbf8704b1    ; 0c74c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xd44d000d, 0x02027880    ; 0c750: v_cmp_ne_u32_e64 s13, 0, v60
    dd 0xbf06800d    ; 0c758: s_cmp_eq_u32 s13, 0
    dd 0xbe8d080d    ; 0c75c: s_ctz_i32_b32 s13, s13
    dd 0x98240d0f    ; 0c760: s_cselect_b32 s36, s15, s13
    dd 0xbfa0e698    ; 0c764: s_branch 59032
    dd 0xbf870091    ; 0c768: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003b, 0x005e74ff, 0x7fffffff    ; 0c76c: v_cndmask_b32_e64 v59, 0x7fffffff, v58, s23
    dd 0x7e7802fa, 0xff01613b    ; 0c778: v_mov_b32_dpp v60, v59 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0c780: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2276793b    ; 0c784: v_min_i32_e32 v59, v59, v60
    dd 0x7e7802fa, 0xff01623b    ; 0c788: v_mov_b32_dpp v60, v59 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0c790: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2276793b    ; 0c794: v_min_i32_e32 v59, v59, v60
    dd 0x7e7802fa, 0xff01643b    ; 0c798: v_mov_b32_dpp v60, v59 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0c7a0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2276793b    ; 0c7a4: v_min_i32_e32 v59, v59, v60
    dd 0x7e7802fa, 0xff01683b    ; 0c7a8: v_mov_b32_dpp v60, v59 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf870001    ; 0c7b0: s_delay_alu instid0(VALU_DEP_1)
    dd 0x2276793b    ; 0c7b4: v_min_i32_e32 v59, v59, v60
    dd 0xbf880f9f    ; 0c7b8: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x3c003b36    ; 0c7bc: ds_bpermute_b32 v60, v54, v59
    dd 0xbfc60000    ; 0c7c4: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 0c7c8: s_wait_alu depctr_vm_vsrc(0)
    dd 0x2276793b    ; 0c7cc: v_min_i32_e32 v59, v59, v60
    dd 0xbf8704a1    ; 0c7d0: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x7c94773a    ; 0c7d4: v_cmp_eq_u32_e32 vcc_lo, v58, v59
    dd 0x8b026a17    ; 0c7d8: s_and_b32 s2, s23, vcc_lo
    dd 0xd501003b, 0x00090280    ; 0c7dc: v_cndmask_b32_e64 v59, 0, 1, s2
    dd 0xbf8704b1    ; 0c7e4: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0x7c9a7680    ; 0c7e8: v_cmp_ne_u32_e32 vcc_lo, 0, v59
    dd 0xbf06806a    ; 0c7ec: s_cmp_eq_u32 vcc_lo, 0
    dd 0xbe82086a    ; 0c7f0: s_ctz_i32_b32 s2, vcc_lo
    dd 0x9809020a    ; 0c7f4: s_cselect_b32 s9, s10, s2
    dd 0xbfa0e6dd    ; 0c7f8: s_branch 59101
    dd 0xbf870091    ; 0c7fc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003c, 0x003676ff, 0x7fffffff    ; 0c800: v_cndmask_b32_e64 v60, 0x7fffffff, v59, s13
    dd 0x7e7a02fa, 0xff01613c    ; 0c80c: v_mov_b32_dpp v61, v60 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0c814: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x22787b3c    ; 0c818: v_min_i32_e32 v60, v60, v61
    dd 0x7e7a02fa, 0xff01623c    ; 0c81c: v_mov_b32_dpp v61, v60 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0c824: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x22787b3c    ; 0c828: v_min_i32_e32 v60, v60, v61
    dd 0x7e7a02fa, 0xff01643c    ; 0c82c: v_mov_b32_dpp v61, v60 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0c834: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x22787b3c    ; 0c838: v_min_i32_e32 v60, v60, v61
    dd 0x7e7a02fa, 0xff01683c    ; 0c83c: v_mov_b32_dpp v61, v60 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf870001    ; 0c844: s_delay_alu instid0(VALU_DEP_1)
    dd 0x22787b3c    ; 0c848: v_min_i32_e32 v60, v60, v61
    dd 0xbf880f9f    ; 0c84c: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x3d003c36    ; 0c850: ds_bpermute_b32 v61, v54, v60
    dd 0xbfc60000    ; 0c858: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 0c85c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x22787b3c    ; 0c860: v_min_i32_e32 v60, v60, v61
    dd 0xbf8704a1    ; 0c864: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xd44a000e, 0x0202793b    ; 0c868: v_cmp_eq_u32_e64 s14, v59, v60
    dd 0x8b0d0e0d    ; 0c870: s_and_b32 s13, s13, s14
    dd 0xd501003c, 0x00350280    ; 0c874: v_cndmask_b32_e64 v60, 0, 1, s13
    dd 0xbf8704b1    ; 0c87c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xd44d000d, 0x02027880    ; 0c880: v_cmp_ne_u32_e64 s13, 0, v60
    dd 0xbf06800d    ; 0c888: s_cmp_eq_u32 s13, 0
    dd 0xbe8d080d    ; 0c88c: s_ctz_i32_b32 s13, s13
    dd 0x98280d0f    ; 0c890: s_cselect_b32 s40, s15, s13
    dd 0xbfa0e7eb    ; 0c894: s_branch 59371
    dd 0xbf870091    ; 0c898: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003b, 0x005e74ff, 0x7fffffff    ; 0c89c: v_cndmask_b32_e64 v59, 0x7fffffff, v58, s23
    dd 0x7e7802fa, 0xff01613b    ; 0c8a8: v_mov_b32_dpp v60, v59 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0c8b0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2276793b    ; 0c8b4: v_min_i32_e32 v59, v59, v60
    dd 0x7e7802fa, 0xff01623b    ; 0c8b8: v_mov_b32_dpp v60, v59 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0c8c0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2276793b    ; 0c8c4: v_min_i32_e32 v59, v59, v60
    dd 0x7e7802fa, 0xff01643b    ; 0c8c8: v_mov_b32_dpp v60, v59 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0c8d0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2276793b    ; 0c8d4: v_min_i32_e32 v59, v59, v60
    dd 0x7e7802fa, 0xff01683b    ; 0c8d8: v_mov_b32_dpp v60, v59 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf870001    ; 0c8e0: s_delay_alu instid0(VALU_DEP_1)
    dd 0x2276793b    ; 0c8e4: v_min_i32_e32 v59, v59, v60
    dd 0xbf880f9f    ; 0c8e8: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x3c003b36    ; 0c8ec: ds_bpermute_b32 v60, v54, v59
    dd 0xbfc60000    ; 0c8f4: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 0c8f8: s_wait_alu depctr_vm_vsrc(0)
    dd 0x2276793b    ; 0c8fc: v_min_i32_e32 v59, v59, v60
    dd 0xbf8704a1    ; 0c900: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x7c94773a    ; 0c904: v_cmp_eq_u32_e32 vcc_lo, v58, v59
    dd 0x8b026a17    ; 0c908: s_and_b32 s2, s23, vcc_lo
    dd 0xd501003b, 0x00090280    ; 0c90c: v_cndmask_b32_e64 v59, 0, 1, s2
    dd 0xbf8704b1    ; 0c914: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0x7c9a7680    ; 0c918: v_cmp_ne_u32_e32 vcc_lo, 0, v59
    dd 0xbf06806a    ; 0c91c: s_cmp_eq_u32 vcc_lo, 0
    dd 0xbe82086a    ; 0c920: s_ctz_i32_b32 s2, vcc_lo
    dd 0x9809020a    ; 0c924: s_cselect_b32 s9, s10, s2
    dd 0xbfa0e82f    ; 0c928: s_branch 59439
    dd 0xbf870091    ; 0c92c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003c, 0x003676ff, 0x7fffffff    ; 0c930: v_cndmask_b32_e64 v60, 0x7fffffff, v59, s13
    dd 0x7e7a02fa, 0xff01613c    ; 0c93c: v_mov_b32_dpp v61, v60 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0c944: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x22787b3c    ; 0c948: v_min_i32_e32 v60, v60, v61
    dd 0x7e7a02fa, 0xff01623c    ; 0c94c: v_mov_b32_dpp v61, v60 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0c954: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x22787b3c    ; 0c958: v_min_i32_e32 v60, v60, v61
    dd 0x7e7a02fa, 0xff01643c    ; 0c95c: v_mov_b32_dpp v61, v60 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0c964: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x22787b3c    ; 0c968: v_min_i32_e32 v60, v60, v61
    dd 0x7e7a02fa, 0xff01683c    ; 0c96c: v_mov_b32_dpp v61, v60 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf870001    ; 0c974: s_delay_alu instid0(VALU_DEP_1)
    dd 0x22787b3c    ; 0c978: v_min_i32_e32 v60, v60, v61
    dd 0xbf880f9f    ; 0c97c: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x3d003c36    ; 0c980: ds_bpermute_b32 v61, v54, v60
    dd 0xbfc60000    ; 0c988: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 0c98c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x22787b3c    ; 0c990: v_min_i32_e32 v60, v60, v61
    dd 0xbf8704a1    ; 0c994: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xd44a000e, 0x0202793b    ; 0c998: v_cmp_eq_u32_e64 s14, v59, v60
    dd 0x8b0d0e0d    ; 0c9a0: s_and_b32 s13, s13, s14
    dd 0xd501003c, 0x00350280    ; 0c9a4: v_cndmask_b32_e64 v60, 0, 1, s13
    dd 0xbf8704b1    ; 0c9ac: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xd44d000d, 0x02027880    ; 0c9b0: v_cmp_ne_u32_e64 s13, 0, v60
    dd 0xbf06800d    ; 0c9b8: s_cmp_eq_u32 s13, 0
    dd 0xbe8d080d    ; 0c9bc: s_ctz_i32_b32 s13, s13
    dd 0x982c0d0f    ; 0c9c0: s_cselect_b32 s44, s15, s13
    dd 0xbfa0e93d    ; 0c9c4: s_branch 59709
    dd 0xbf870091    ; 0c9c8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003b, 0x005e74ff, 0x7fffffff    ; 0c9cc: v_cndmask_b32_e64 v59, 0x7fffffff, v58, s23
    dd 0x7e7802fa, 0xff01613b    ; 0c9d8: v_mov_b32_dpp v60, v59 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0c9e0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2276793b    ; 0c9e4: v_min_i32_e32 v59, v59, v60
    dd 0x7e7802fa, 0xff01623b    ; 0c9e8: v_mov_b32_dpp v60, v59 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0c9f0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2276793b    ; 0c9f4: v_min_i32_e32 v59, v59, v60
    dd 0x7e7802fa, 0xff01643b    ; 0c9f8: v_mov_b32_dpp v60, v59 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0ca00: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2276793b    ; 0ca04: v_min_i32_e32 v59, v59, v60
    dd 0x7e7802fa, 0xff01683b    ; 0ca08: v_mov_b32_dpp v60, v59 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf870001    ; 0ca10: s_delay_alu instid0(VALU_DEP_1)
    dd 0x2276793b    ; 0ca14: v_min_i32_e32 v59, v59, v60
    dd 0xbf880f9f    ; 0ca18: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x3c003b36    ; 0ca1c: ds_bpermute_b32 v60, v54, v59
    dd 0xbfc60000    ; 0ca24: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 0ca28: s_wait_alu depctr_vm_vsrc(0)
    dd 0x2276793b    ; 0ca2c: v_min_i32_e32 v59, v59, v60
    dd 0xbf8704a1    ; 0ca30: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x7c94773a    ; 0ca34: v_cmp_eq_u32_e32 vcc_lo, v58, v59
    dd 0x8b026a17    ; 0ca38: s_and_b32 s2, s23, vcc_lo
    dd 0xd501003b, 0x00090280    ; 0ca3c: v_cndmask_b32_e64 v59, 0, 1, s2
    dd 0xbf8704b1    ; 0ca44: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0x7c9a7680    ; 0ca48: v_cmp_ne_u32_e32 vcc_lo, 0, v59
    dd 0xbf06806a    ; 0ca4c: s_cmp_eq_u32 vcc_lo, 0
    dd 0xbe82086a    ; 0ca50: s_ctz_i32_b32 s2, vcc_lo
    dd 0x9809020a    ; 0ca54: s_cselect_b32 s9, s10, s2
    dd 0xbfa0e981    ; 0ca58: s_branch 59777
    dd 0xbf870091    ; 0ca5c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003c, 0x003676ff, 0x7fffffff    ; 0ca60: v_cndmask_b32_e64 v60, 0x7fffffff, v59, s13
    dd 0x7e7a02fa, 0xff01613c    ; 0ca6c: v_mov_b32_dpp v61, v60 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0ca74: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x22787b3c    ; 0ca78: v_min_i32_e32 v60, v60, v61
    dd 0x7e7a02fa, 0xff01623c    ; 0ca7c: v_mov_b32_dpp v61, v60 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0ca84: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x22787b3c    ; 0ca88: v_min_i32_e32 v60, v60, v61
    dd 0x7e7a02fa, 0xff01643c    ; 0ca8c: v_mov_b32_dpp v61, v60 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0ca94: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x22787b3c    ; 0ca98: v_min_i32_e32 v60, v60, v61
    dd 0x7e7a02fa, 0xff01683c    ; 0ca9c: v_mov_b32_dpp v61, v60 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf870001    ; 0caa4: s_delay_alu instid0(VALU_DEP_1)
    dd 0x22787b3c    ; 0caa8: v_min_i32_e32 v60, v60, v61
    dd 0xbf880f9f    ; 0caac: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x3d003c36    ; 0cab0: ds_bpermute_b32 v61, v54, v60
    dd 0xbfc60000    ; 0cab8: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 0cabc: s_wait_alu depctr_vm_vsrc(0)
    dd 0x22787b3c    ; 0cac0: v_min_i32_e32 v60, v60, v61
    dd 0xbf8704a1    ; 0cac4: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xd44a000e, 0x0202793b    ; 0cac8: v_cmp_eq_u32_e64 s14, v59, v60
    dd 0x8b0d0e0d    ; 0cad0: s_and_b32 s13, s13, s14
    dd 0xd501003c, 0x00350280    ; 0cad4: v_cndmask_b32_e64 v60, 0, 1, s13
    dd 0xbf8704b1    ; 0cadc: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xd44d000d, 0x02027880    ; 0cae0: v_cmp_ne_u32_e64 s13, 0, v60
    dd 0xbf06800d    ; 0cae8: s_cmp_eq_u32 s13, 0
    dd 0xbe8d080d    ; 0caec: s_ctz_i32_b32 s13, s13
    dd 0x98300d0f    ; 0caf0: s_cselect_b32 s48, s15, s13
    dd 0xbfa0ea8f    ; 0caf4: s_branch 60047
    dd 0xbf870091    ; 0caf8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003b, 0x005e50ff, 0x7fffffff    ; 0cafc: v_cndmask_b32_e64 v59, 0x7fffffff, v40, s23
    dd 0x7e7802fa, 0xff01613b    ; 0cb08: v_mov_b32_dpp v60, v59 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0cb10: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2276793b    ; 0cb14: v_min_i32_e32 v59, v59, v60
    dd 0x7e7802fa, 0xff01623b    ; 0cb18: v_mov_b32_dpp v60, v59 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0cb20: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2276793b    ; 0cb24: v_min_i32_e32 v59, v59, v60
    dd 0x7e7802fa, 0xff01643b    ; 0cb28: v_mov_b32_dpp v60, v59 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0cb30: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2276793b    ; 0cb34: v_min_i32_e32 v59, v59, v60
    dd 0x7e7802fa, 0xff01683b    ; 0cb38: v_mov_b32_dpp v60, v59 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf870001    ; 0cb40: s_delay_alu instid0(VALU_DEP_1)
    dd 0x2276793b    ; 0cb44: v_min_i32_e32 v59, v59, v60
    dd 0xbf880f9f    ; 0cb48: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x3c003b36    ; 0cb4c: ds_bpermute_b32 v60, v54, v59
    dd 0xbfc60000    ; 0cb54: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 0cb58: s_wait_alu depctr_vm_vsrc(0)
    dd 0x2276793b    ; 0cb5c: v_min_i32_e32 v59, v59, v60
    dd 0xbf8704a1    ; 0cb60: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x7c947728    ; 0cb64: v_cmp_eq_u32_e32 vcc_lo, v40, v59
    dd 0x8b026a17    ; 0cb68: s_and_b32 s2, s23, vcc_lo
    dd 0xd501003b, 0x00090280    ; 0cb6c: v_cndmask_b32_e64 v59, 0, 1, s2
    dd 0xbf8704b1    ; 0cb74: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0x7c9a7680    ; 0cb78: v_cmp_ne_u32_e32 vcc_lo, 0, v59
    dd 0xbf06806a    ; 0cb7c: s_cmp_eq_u32 vcc_lo, 0
    dd 0xbe82086a    ; 0cb80: s_ctz_i32_b32 s2, vcc_lo
    dd 0x9809020a    ; 0cb84: s_cselect_b32 s9, s10, s2
    dd 0xbfa0ead3    ; 0cb88: s_branch 60115
    dd 0xbf870091    ; 0cb8c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003c, 0x003676ff, 0x7fffffff    ; 0cb90: v_cndmask_b32_e64 v60, 0x7fffffff, v59, s13
    dd 0x7e7a02fa, 0xff01613c    ; 0cb9c: v_mov_b32_dpp v61, v60 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0cba4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x22787b3c    ; 0cba8: v_min_i32_e32 v60, v60, v61
    dd 0x7e7a02fa, 0xff01623c    ; 0cbac: v_mov_b32_dpp v61, v60 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0cbb4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x22787b3c    ; 0cbb8: v_min_i32_e32 v60, v60, v61
    dd 0x7e7a02fa, 0xff01643c    ; 0cbbc: v_mov_b32_dpp v61, v60 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0cbc4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x22787b3c    ; 0cbc8: v_min_i32_e32 v60, v60, v61
    dd 0x7e7a02fa, 0xff01683c    ; 0cbcc: v_mov_b32_dpp v61, v60 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf870001    ; 0cbd4: s_delay_alu instid0(VALU_DEP_1)
    dd 0x22787b3c    ; 0cbd8: v_min_i32_e32 v60, v60, v61
    dd 0xbf880f9f    ; 0cbdc: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x3d003c36    ; 0cbe0: ds_bpermute_b32 v61, v54, v60
    dd 0xbfc60000    ; 0cbe8: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 0cbec: s_wait_alu depctr_vm_vsrc(0)
    dd 0x22787b3c    ; 0cbf0: v_min_i32_e32 v60, v60, v61
    dd 0xbf8704a1    ; 0cbf4: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xd44a000e, 0x0202793b    ; 0cbf8: v_cmp_eq_u32_e64 s14, v59, v60
    dd 0x8b0d0e0d    ; 0cc00: s_and_b32 s13, s13, s14
    dd 0xd501003c, 0x00350280    ; 0cc04: v_cndmask_b32_e64 v60, 0, 1, s13
    dd 0xbf8704b1    ; 0cc0c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xd44d000d, 0x02027880    ; 0cc10: v_cmp_ne_u32_e64 s13, 0, v60
    dd 0xbf06800d    ; 0cc18: s_cmp_eq_u32 s13, 0
    dd 0xbe8d080d    ; 0cc1c: s_ctz_i32_b32 s13, s13
    dd 0x98490d0f    ; 0cc20: s_cselect_b32 s73, s15, s13
    dd 0xbfa0ebe4    ; 0cc24: s_branch 60388
    dd 0xbf870091    ; 0cc28: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003b, 0x005e74ff, 0x7fffffff    ; 0cc2c: v_cndmask_b32_e64 v59, 0x7fffffff, v58, s23
    dd 0x7e7802fa, 0xff01613b    ; 0cc38: v_mov_b32_dpp v60, v59 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0cc40: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2276793b    ; 0cc44: v_min_i32_e32 v59, v59, v60
    dd 0x7e7802fa, 0xff01623b    ; 0cc48: v_mov_b32_dpp v60, v59 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0cc50: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2276793b    ; 0cc54: v_min_i32_e32 v59, v59, v60
    dd 0x7e7802fa, 0xff01643b    ; 0cc58: v_mov_b32_dpp v60, v59 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0cc60: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2276793b    ; 0cc64: v_min_i32_e32 v59, v59, v60
    dd 0x7e7802fa, 0xff01683b    ; 0cc68: v_mov_b32_dpp v60, v59 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf870001    ; 0cc70: s_delay_alu instid0(VALU_DEP_1)
    dd 0x2276793b    ; 0cc74: v_min_i32_e32 v59, v59, v60
    dd 0xbf880f9f    ; 0cc78: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x3c003b36    ; 0cc7c: ds_bpermute_b32 v60, v54, v59
    dd 0xbfc60000    ; 0cc84: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 0cc88: s_wait_alu depctr_vm_vsrc(0)
    dd 0x2276793b    ; 0cc8c: v_min_i32_e32 v59, v59, v60
    dd 0xbf8704a1    ; 0cc90: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x7c94773a    ; 0cc94: v_cmp_eq_u32_e32 vcc_lo, v58, v59
    dd 0x8b026a17    ; 0cc98: s_and_b32 s2, s23, vcc_lo
    dd 0xd501003b, 0x00090280    ; 0cc9c: v_cndmask_b32_e64 v59, 0, 1, s2
    dd 0xbf8704b1    ; 0cca4: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0x7c9a7680    ; 0cca8: v_cmp_ne_u32_e32 vcc_lo, 0, v59
    dd 0xbf06806a    ; 0ccac: s_cmp_eq_u32 vcc_lo, 0
    dd 0xbe82086a    ; 0ccb0: s_ctz_i32_b32 s2, vcc_lo
    dd 0x9809020a    ; 0ccb4: s_cselect_b32 s9, s10, s2
    dd 0xbfa0ec28    ; 0ccb8: s_branch 60456
    dd 0xbf870091    ; 0ccbc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010029, 0x000e50ff, 0x7fffffff    ; 0ccc0: v_cndmask_b32_e64 v41, 0x7fffffff, v40, s3
    dd 0x7e5402fa, 0xff016129    ; 0cccc: v_mov_b32_dpp v42, v41 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0ccd4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x22525529    ; 0ccd8: v_min_i32_e32 v41, v41, v42
    dd 0x7e5402fa, 0xff016229    ; 0ccdc: v_mov_b32_dpp v42, v41 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0cce4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x22525529    ; 0cce8: v_min_i32_e32 v41, v41, v42
    dd 0x7e5402fa, 0xff016429    ; 0ccec: v_mov_b32_dpp v42, v41 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0ccf4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x22525529    ; 0ccf8: v_min_i32_e32 v41, v41, v42
    dd 0x7e5402fa, 0xff016829    ; 0ccfc: v_mov_b32_dpp v42, v41 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf870001    ; 0cd04: s_delay_alu instid0(VALU_DEP_1)
    dd 0x22525529    ; 0cd08: v_min_i32_e32 v41, v41, v42
    dd 0xbf880f9f    ; 0cd0c: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x2a002936    ; 0cd10: ds_bpermute_b32 v42, v54, v41
    dd 0xbfc60000    ; 0cd18: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 0cd1c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x22525529    ; 0cd20: v_min_i32_e32 v41, v41, v42
    dd 0xbf8704a1    ; 0cd24: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xd44a0004, 0x02025328    ; 0cd28: v_cmp_eq_u32_e64 s4, v40, v41
    dd 0x8b030403    ; 0cd30: s_and_b32 s3, s3, s4
    dd 0xd5010029, 0x000d0280    ; 0cd34: v_cndmask_b32_e64 v41, 0, 1, s3
    dd 0xbf8704b1    ; 0cd3c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xd44d0003, 0x02025280    ; 0cd40: v_cmp_ne_u32_e64 s3, 0, v41
    dd 0xbf068003    ; 0cd48: s_cmp_eq_u32 s3, 0
    dd 0xbe830803    ; 0cd4c: s_ctz_i32_b32 s3, s3
    dd 0x984a0305    ; 0cd50: s_cselect_b32 s74, s5, s3
    dd 0xbfa0ed36    ; 0cd54: s_branch 60726
    dd 0xbf870091    ; 0cd58: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501000f, 0x005e1cff, 0x7fffffff    ; 0cd5c: v_cndmask_b32_e64 v15, 0x7fffffff, v14, s23
    dd 0x7e2002fa, 0xff01610f    ; 0cd68: v_mov_b32_dpp v16, v15 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0cd70: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x221e210f    ; 0cd74: v_min_i32_e32 v15, v15, v16
    dd 0x7e2002fa, 0xff01620f    ; 0cd78: v_mov_b32_dpp v16, v15 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0cd80: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x221e210f    ; 0cd84: v_min_i32_e32 v15, v15, v16
    dd 0x7e2002fa, 0xff01640f    ; 0cd88: v_mov_b32_dpp v16, v15 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0cd90: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x221e210f    ; 0cd94: v_min_i32_e32 v15, v15, v16
    dd 0x7e2002fa, 0xff01680f    ; 0cd98: v_mov_b32_dpp v16, v15 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf870001    ; 0cda0: s_delay_alu instid0(VALU_DEP_1)
    dd 0x221e210f    ; 0cda4: v_min_i32_e32 v15, v15, v16
    dd 0xbf880f9f    ; 0cda8: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x10000f36    ; 0cdac: ds_bpermute_b32 v16, v54, v15
    dd 0xbfc60000    ; 0cdb4: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 0cdb8: s_wait_alu depctr_vm_vsrc(0)
    dd 0x221e210f    ; 0cdbc: v_min_i32_e32 v15, v15, v16
    dd 0xbf8704a1    ; 0cdc0: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xd44a0007, 0x02021f0e    ; 0cdc4: v_cmp_eq_u32_e64 s7, v14, v15
    dd 0x8b070717    ; 0cdcc: s_and_b32 s7, s23, s7
    dd 0xd501000f, 0x001d0280    ; 0cdd0: v_cndmask_b32_e64 v15, 0, 1, s7
    dd 0xbf8704b1    ; 0cdd8: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xd44d0007, 0x02021e80    ; 0cddc: v_cmp_ne_u32_e64 s7, 0, v15
    dd 0xbf068007    ; 0cde4: s_cmp_eq_u32 s7, 0
    dd 0xbe870807    ; 0cde8: s_ctz_i32_b32 s7, s7
    dd 0x98140716    ; 0cdec: s_cselect_b32 s20, s22, s7
    dd 0xbfa0ed77    ; 0cdf0: s_branch 60791
    dd 0xbf880f9f    ; 0cdf4: s_wait_alu depctr_va_vdst(0)
    dd 0xee06807c, 0x05080000, 0x00000006    ; 0cdf8: global_store_b32 v[6:7], v10, off scope:SCOPE_DEV
    dd 0xbfc50000    ; 0ce04: s_wait_xcnt 0x0
    dd 0xee06807c, 0x01880000, 0x00000004    ; 0ce08: global_store_b32 v[4:5], v3, off scope:SCOPE_DEV
    dd 0xbfc50000    ; 0ce14: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 0ce18: s_wait_alu depctr_vm_vsrc(0)
    dd 0x32060483    ; 0ce1c: v_lshrrev_b32_e32 v3, 3, v2
    dd 0xd5180002, 0x02010302    ; 0ce20: v_lshlrev_b32_e64 v2, v2, 1
    dd 0xbf870092    ; 0ce28: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x36060684    ; 0ce2c: v_and_b32_e32 v3, 4, v3
    dd 0xd60b0003, 0x040d190a    ; 0ce30: v_mad_u32_u24 v3, v10, 12, v3
    dd 0xbf880f9f    ; 0ce38: s_wait_alu depctr_va_vdst(0)
    dd 0xd8286200, 0x00000203    ; 0ce3c: ds_or_b32 v3, v2 offset:25088
    dd 0x8c7e067e    ; 0ce44: s_or_b32 exec_lo, exec_lo, s6
    dd 0x8b020102    ; 0ce48: s_and_b32 s2, s2, s1
    dd 0xbe810080    ; 0ce4c: s_mov_b32 s1, 0
    dd 0xbe862002    ; 0ce50: s_and_saveexec_b32 s6, s2
    dd 0xbf870009    ; 0ce54: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8d02067e    ; 0ce58: s_xor_b32 s2, exec_lo, s6
    dd 0xbfa5004e    ; 0ce5c: s_cbranch_execz 78
    dd 0xbf88ff83    ; 0ce60: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd60b0002, 0x04050734    ; 0ce64: v_mad_u32_u24 v2, v52, 3, v1
    dd 0x7e060280    ; 0ce6c: v_mov_b32_e32 v3, 0
    dd 0xa006800c    ; 0ce70: s_add_f32 s6, s12, 0
    dd 0x8b01467e    ; 0ce74: s_and_b32 s1, exec_lo, s70
    dd 0xbf870112    ; 0ce78: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x30140482    ; 0ce7c: v_lshlrev_b32_e32 v10, 2, v2
    dd 0x50080404    ; 0ce80: v_add_nc_u64_e32 v[4:5], s[4:5], v[2:3]
    dd 0xa0041006    ; 0ce84: s_add_f32 s4, s6, s16
    dd 0xbf881f9f    ; 0ce88: s_wait_alu depctr_va_vdst(1)
    dd 0xd8347400, 0x0000080a    ; 0ce8c: ds_store_b32 v10, v8 offset:29696
    dd 0xa0030304    ; 0ce94: s_add_f32 s3, s4, s3
    dd 0x3e080882    ; 0ce98: v_lshlrev_b64_e32 v[4:5], 2, v[4:5]
    dd 0xbf87009a    ; 0ce9c: s_delay_alu instid0(SALU_CYCLE_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xa003ff03, 0x1e3ce508    ; 0cea0: s_add_f32 s3, s3, 0x1e3ce508
    dd 0x500c0836    ; 0cea8: v_add_nc_u64_e32 v[6:7], s[54:55], v[4:5]
    dd 0x50080838    ; 0ceac: v_add_nc_u64_e32 v[4:5], s[56:57], v[4:5]
    dd 0xbf870129    ; 0ceb0: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xd6fc7c03, 0x04240603    ; 0ceb4: v_div_scale_f32 v3, null, s3, s3, v9
    dd 0xd6fc6a0b, 0x04240709    ; 0cebc: v_div_scale_f32 v11, vcc_lo, v9, s3, v9
    dd 0x7e1a5503    ; 0cec4: v_rcp_f32_e32 v13, v3
    dd 0x7e000000    ; 0cec8: v_nop
    dd 0xbf870095    ; 0cecc: s_delay_alu instid0(TRANS32_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd613000e, 0x23ca1b03    ; 0ced0: v_fma_f32 v14, -v3, v13, 1.0
    dd 0x561a1b0e    ; 0ced8: v_fmac_f32_e32 v13, v14, v13
    dd 0xbf870091    ; 0cedc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x101c1b0b    ; 0cee0: v_mul_f32_e32 v14, v11, v13
    dd 0xd613000f, 0x242e1d03    ; 0cee4: v_fma_f32 v15, -v3, v14, v11
    dd 0xbf870091    ; 0ceec: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x561c1b0f    ; 0cef0: v_fmac_f32_e32 v14, v15, v13
    dd 0xd6130003, 0x242e1d03    ; 0cef4: v_fma_f32 v3, -v3, v14, v11
    dd 0xbf870091    ; 0cefc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6370003, 0x043a1b03    ; 0cf00: v_div_fmas_f32 v3, v3, v13, v14
    dd 0xd6270003, 0x04240703    ; 0cf08: v_div_fixup_f32 v3, v3, s3, v9
    dd 0xbf870001    ; 0cf10: s_delay_alu instid0(VALU_DEP_1)
    dd 0x10060645    ; 0cf14: v_mul_f32_e32 v3, s69, v3
    dd 0xbeea0001    ; 0cf18: s_mov_b32 vcc_lo, s1
    dd 0xbfa30015    ; 0cf1c: s_cbranch_vccz 21
    dd 0xbe81007e    ; 0cf20: s_mov_b32 s1, exec_lo
    dd 0xbf880f9f    ; 0cf24: s_wait_alu depctr_va_vdst(0)
    dd 0xee06807c, 0x04000000, 0x00000006    ; 0cf28: global_store_b32 v[6:7], v8, off
    dd 0xee06807c, 0x01800000, 0x00000004    ; 0cf34: global_store_b32 v[4:5], v3, off
    dd 0xbfc50000    ; 0cf40: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 0cf44: s_wait_alu depctr_vm_vsrc(0)
    dd 0x380814ff, 0x00011c00    ; 0cf48: v_or_b32_e32 v4, 0x11c00, v10
    dd 0x4a0a14ff, 0x00011d80    ; 0cf50: v_add_nc_u32_e32 v5, 0x11d80, v10
    dd 0xbf881f9f    ; 0cf58: s_wait_alu depctr_va_vdst(1)
    dd 0xd8340000, 0x00000804    ; 0cf5c: ds_store_b32 v4, v8
    dd 0xbf880f9f    ; 0cf64: s_wait_alu depctr_va_vdst(0)
    dd 0xd8340000, 0x00000305    ; 0cf68: ds_store_b32 v5, v3
    dd 0xbfa00009    ; 0cf70: s_branch 9
    dd 0xbe81007e    ; 0cf74: s_mov_b32 s1, exec_lo
    dd 0xbf880f9f    ; 0cf78: s_wait_alu depctr_va_vdst(0)
    dd 0xee06807c, 0x04080000, 0x00000006    ; 0cf7c: global_store_b32 v[6:7], v8, off scope:SCOPE_DEV
    dd 0xbfc50000    ; 0cf88: s_wait_xcnt 0x0
    dd 0xee06807c, 0x01880000, 0x00000004    ; 0cf8c: global_store_b32 v[4:5], v3, off scope:SCOPE_DEV
    dd 0xbfc50000    ; 0cf98: s_wait_xcnt 0x0
    dd 0x8c7e027e    ; 0cf9c: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbf870009    ; 0cfa0: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b187e01    ; 0cfa4: s_and_b32 s24, s1, exec_lo
    dd 0x8c7e0a7e    ; 0cfa8: s_or_b32 exec_lo, exec_lo, s10
    dd 0xbfa0e3a4    ; 0cfac: s_branch 58276
    dd 0xbf870091    ; 0cfb0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010019, 0x001630ff, 0x7fffffff    ; 0cfb4: v_cndmask_b32_e64 v25, 0x7fffffff, v24, s5
    dd 0x7e3402fa, 0xff016119    ; 0cfc0: v_mov_b32_dpp v26, v25 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0cfc8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x22323519    ; 0cfcc: v_min_i32_e32 v25, v25, v26
    dd 0x7e3402fa, 0xff016219    ; 0cfd0: v_mov_b32_dpp v26, v25 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0cfd8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x22323519    ; 0cfdc: v_min_i32_e32 v25, v25, v26
    dd 0x7e3402fa, 0xff016419    ; 0cfe0: v_mov_b32_dpp v26, v25 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0cfe8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x22323519    ; 0cfec: v_min_i32_e32 v25, v25, v26
    dd 0x7e3402fa, 0xff016819    ; 0cff0: v_mov_b32_dpp v26, v25 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf8700d1    ; 0cff8: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_4) | instid1(VALU_DEP_1)
    dd 0x22323519    ; 0cffc: v_min_i32_e32 v25, v25, v26
    dd 0xbf880f9f    ; 0d000: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x1a00190d    ; 0d004: ds_bpermute_b32 v26, v13, v25
    dd 0xbfc60000    ; 0d00c: s_wait_dscnt 0x0
    dd 0x22323519    ; 0d010: v_min_i32_e32 v25, v25, v26
    dd 0xd44a0006, 0x02023318    ; 0d014: v_cmp_eq_u32_e64 s6, v24, v25
    dd 0x8b050605    ; 0d01c: s_and_b32 s5, s5, s6
    dd 0xbf88ff83    ; 0d020: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd5010019, 0x00150280    ; 0d024: v_cndmask_b32_e64 v25, 0, 1, s5
    dd 0xbf8704b1    ; 0d02c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xd44d0005, 0x02023280    ; 0d030: v_cmp_ne_u32_e64 s5, 0, v25
    dd 0xbf068005    ; 0d038: s_cmp_eq_u32 s5, 0
    dd 0xbe850805    ; 0d03c: s_ctz_i32_b32 s5, s5
    dd 0x98060507    ; 0d040: s_cselect_b32 s6, s7, s5
    dd 0xbfa0f944    ; 0d044: s_branch 63812
    dd 0xbf870091    ; 0d048: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010017, 0x00162cff, 0x7fffffff    ; 0d04c: v_cndmask_b32_e64 v23, 0x7fffffff, v22, s5
    dd 0x7e3002fa, 0xff016117    ; 0d058: v_mov_b32_dpp v24, v23 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0d060: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x222e3117    ; 0d064: v_min_i32_e32 v23, v23, v24
    dd 0x7e3002fa, 0xff016217    ; 0d068: v_mov_b32_dpp v24, v23 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0d070: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x222e3117    ; 0d074: v_min_i32_e32 v23, v23, v24
    dd 0x7e3002fa, 0xff016417    ; 0d078: v_mov_b32_dpp v24, v23 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0d080: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x222e3117    ; 0d084: v_min_i32_e32 v23, v23, v24
    dd 0x7e3002fa, 0xff016817    ; 0d088: v_mov_b32_dpp v24, v23 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf8700d1    ; 0d090: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_4) | instid1(VALU_DEP_1)
    dd 0x222e3117    ; 0d094: v_min_i32_e32 v23, v23, v24
    dd 0xbf880f9f    ; 0d098: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x1800170d    ; 0d09c: ds_bpermute_b32 v24, v13, v23
    dd 0xbfc60000    ; 0d0a4: s_wait_dscnt 0x0
    dd 0x222e3117    ; 0d0a8: v_min_i32_e32 v23, v23, v24
    dd 0xd44a0006, 0x02022f16    ; 0d0ac: v_cmp_eq_u32_e64 s6, v22, v23
    dd 0x8b050605    ; 0d0b4: s_and_b32 s5, s5, s6
    dd 0xbf88ff83    ; 0d0b8: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd5010017, 0x00150280    ; 0d0bc: v_cndmask_b32_e64 v23, 0, 1, s5
    dd 0xbf8704b1    ; 0d0c4: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xd44d0005, 0x02022e80    ; 0d0c8: v_cmp_ne_u32_e64 s5, 0, v23
    dd 0xbf068005    ; 0d0d0: s_cmp_eq_u32 s5, 0
    dd 0xbe850805    ; 0d0d4: s_ctz_i32_b32 s5, s5
    dd 0x98060507    ; 0d0d8: s_cselect_b32 s6, s7, s5
    dd 0xbfa0f962    ; 0d0dc: s_branch 63842
    dd 0xbf870091    ; 0d0e0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010019, 0x001630ff, 0x7fffffff    ; 0d0e4: v_cndmask_b32_e64 v25, 0x7fffffff, v24, s5
    dd 0x7e3402fa, 0xff016119    ; 0d0f0: v_mov_b32_dpp v26, v25 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0d0f8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x22323519    ; 0d0fc: v_min_i32_e32 v25, v25, v26
    dd 0x7e3402fa, 0xff016219    ; 0d100: v_mov_b32_dpp v26, v25 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0d108: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x22323519    ; 0d10c: v_min_i32_e32 v25, v25, v26
    dd 0x7e3402fa, 0xff016419    ; 0d110: v_mov_b32_dpp v26, v25 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0d118: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x22323519    ; 0d11c: v_min_i32_e32 v25, v25, v26
    dd 0x7e3402fa, 0xff016819    ; 0d120: v_mov_b32_dpp v26, v25 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf8700d1    ; 0d128: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_4) | instid1(VALU_DEP_1)
    dd 0x22323519    ; 0d12c: v_min_i32_e32 v25, v25, v26
    dd 0xbf880f9f    ; 0d130: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x1a00190d    ; 0d134: ds_bpermute_b32 v26, v13, v25
    dd 0xbfc60000    ; 0d13c: s_wait_dscnt 0x0
    dd 0x22323519    ; 0d140: v_min_i32_e32 v25, v25, v26
    dd 0xd44a0006, 0x02023318    ; 0d144: v_cmp_eq_u32_e64 s6, v24, v25
    dd 0x8b050605    ; 0d14c: s_and_b32 s5, s5, s6
    dd 0xbf88ff83    ; 0d150: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd5010019, 0x00150280    ; 0d154: v_cndmask_b32_e64 v25, 0, 1, s5
    dd 0xbf8704b1    ; 0d15c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xd44d0005, 0x02023280    ; 0d160: v_cmp_ne_u32_e64 s5, 0, v25
    dd 0xbf068005    ; 0d168: s_cmp_eq_u32 s5, 0
    dd 0xbe850805    ; 0d16c: s_ctz_i32_b32 s5, s5
    dd 0x98060507    ; 0d170: s_cselect_b32 s6, s7, s5
    dd 0xbfa0f9ac    ; 0d174: s_branch 63916
    dd 0xbf870091    ; 0d178: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010017, 0x00162cff, 0x7fffffff    ; 0d17c: v_cndmask_b32_e64 v23, 0x7fffffff, v22, s5
    dd 0x7e3002fa, 0xff016117    ; 0d188: v_mov_b32_dpp v24, v23 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0d190: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x222e3117    ; 0d194: v_min_i32_e32 v23, v23, v24
    dd 0x7e3002fa, 0xff016217    ; 0d198: v_mov_b32_dpp v24, v23 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0d1a0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x222e3117    ; 0d1a4: v_min_i32_e32 v23, v23, v24
    dd 0x7e3002fa, 0xff016417    ; 0d1a8: v_mov_b32_dpp v24, v23 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0d1b0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x222e3117    ; 0d1b4: v_min_i32_e32 v23, v23, v24
    dd 0x7e3002fa, 0xff016817    ; 0d1b8: v_mov_b32_dpp v24, v23 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf8700d1    ; 0d1c0: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_4) | instid1(VALU_DEP_1)
    dd 0x222e3117    ; 0d1c4: v_min_i32_e32 v23, v23, v24
    dd 0xbf880f9f    ; 0d1c8: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x1800170d    ; 0d1cc: ds_bpermute_b32 v24, v13, v23
    dd 0xbfc60000    ; 0d1d4: s_wait_dscnt 0x0
    dd 0x222e3117    ; 0d1d8: v_min_i32_e32 v23, v23, v24
    dd 0xd44a0006, 0x02022f16    ; 0d1dc: v_cmp_eq_u32_e64 s6, v22, v23
    dd 0x8b050605    ; 0d1e4: s_and_b32 s5, s5, s6
    dd 0xbf88ff83    ; 0d1e8: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd5010017, 0x00150280    ; 0d1ec: v_cndmask_b32_e64 v23, 0, 1, s5
    dd 0xbf8704b1    ; 0d1f4: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xd44d0005, 0x02022e80    ; 0d1f8: v_cmp_ne_u32_e64 s5, 0, v23
    dd 0xbf068005    ; 0d200: s_cmp_eq_u32 s5, 0
    dd 0xbe850805    ; 0d204: s_ctz_i32_b32 s5, s5
    dd 0x98060507    ; 0d208: s_cselect_b32 s6, s7, s5
    dd 0xbfa0f9c9    ; 0d20c: s_branch 63945
    dd 0xbf870091    ; 0d210: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501000b, 0x001214ff, 0x7fffffff    ; 0d214: v_cndmask_b32_e64 v11, 0x7fffffff, v10, s4
    dd 0x7e2602fa, 0xff01610b    ; 0d220: v_mov_b32_dpp v19, v11 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0d228: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2216270b    ; 0d22c: v_min_i32_e32 v11, v11, v19
    dd 0x7e2602fa, 0xff01620b    ; 0d230: v_mov_b32_dpp v19, v11 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0d238: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2216270b    ; 0d23c: v_min_i32_e32 v11, v11, v19
    dd 0x7e2602fa, 0xff01640b    ; 0d240: v_mov_b32_dpp v19, v11 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0d248: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2216270b    ; 0d24c: v_min_i32_e32 v11, v11, v19
    dd 0x7e2602fa, 0xff01680b    ; 0d250: v_mov_b32_dpp v19, v11 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf8700d1    ; 0d258: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_4) | instid1(VALU_DEP_1)
    dd 0x2216270b    ; 0d25c: v_min_i32_e32 v11, v11, v19
    dd 0xbf880f9f    ; 0d260: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x13000b0d    ; 0d264: ds_bpermute_b32 v19, v13, v11
    dd 0xbfc60000    ; 0d26c: s_wait_dscnt 0x0
    dd 0x2216270b    ; 0d270: v_min_i32_e32 v11, v11, v19
    dd 0xd44a0006, 0x0202170a    ; 0d274: v_cmp_eq_u32_e64 s6, v10, v11
    dd 0x8b040604    ; 0d27c: s_and_b32 s4, s4, s6
    dd 0xbf88ff83    ; 0d280: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd501000b, 0x00110280    ; 0d284: v_cndmask_b32_e64 v11, 0, 1, s4
    dd 0xbf8704b1    ; 0d28c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xd44d0004, 0x02021680    ; 0d290: v_cmp_ne_u32_e64 s4, 0, v11
    dd 0xbf068004    ; 0d298: s_cmp_eq_u32 s4, 0
    dd 0xbe840804    ; 0d29c: s_ctz_i32_b32 s4, s4
    dd 0x98080407    ; 0d2a0: s_cselect_b32 s8, s7, s4
    dd 0xbfa0fa12    ; 0d2a4: s_branch 64018
    dd 0xbf870091    ; 0d2a8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010007, 0x001e0cff, 0x7fffffff    ; 0d2ac: v_cndmask_b32_e64 v7, 0x7fffffff, v6, s7
    dd 0x7e1002fa, 0xff016107    ; 0d2b8: v_mov_b32_dpp v8, v7 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0d2c0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x220e1107    ; 0d2c4: v_min_i32_e32 v7, v7, v8
    dd 0x7e1002fa, 0xff016207    ; 0d2c8: v_mov_b32_dpp v8, v7 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0d2d0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x220e1107    ; 0d2d4: v_min_i32_e32 v7, v7, v8
    dd 0x7e1002fa, 0xff016407    ; 0d2d8: v_mov_b32_dpp v8, v7 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0d2e0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x220e1107    ; 0d2e4: v_min_i32_e32 v7, v7, v8
    dd 0x7e1002fa, 0xff016807    ; 0d2e8: v_mov_b32_dpp v8, v7 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf8700d1    ; 0d2f0: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_4) | instid1(VALU_DEP_1)
    dd 0x220e1107    ; 0d2f4: v_min_i32_e32 v7, v7, v8
    dd 0xbf880f9f    ; 0d2f8: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x0800070d    ; 0d2fc: ds_bpermute_b32 v8, v13, v7
    dd 0xbfc60000    ; 0d304: s_wait_dscnt 0x0
    dd 0x220e1107    ; 0d308: v_min_i32_e32 v7, v7, v8
    dd 0xd44a0002, 0x02020f06    ; 0d30c: v_cmp_eq_u32_e64 s2, v6, v7
    dd 0x8b020207    ; 0d314: s_and_b32 s2, s7, s2
    dd 0xbf88ff83    ; 0d318: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd5010007, 0x00090280    ; 0d31c: v_cndmask_b32_e64 v7, 0, 1, s2
    dd 0xbf8704b1    ; 0d324: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xd44d0002, 0x02020e80    ; 0d328: v_cmp_ne_u32_e64 s2, 0, v7
    dd 0xbf068002    ; 0d330: s_cmp_eq_u32 s2, 0
    dd 0xbe820802    ; 0d334: s_ctz_i32_b32 s2, s2
    dd 0x98150205    ; 0d338: s_cselect_b32 s21, s5, s2
    dd 0xbfa0fa15    ; 0d33c: s_branch 64021
