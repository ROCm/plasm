; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT
; BF16 router, 16 x 48 tile, 97..384 rows.
; LDS 308240 B, kernarg 96 B, code 54192 B.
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
    dd 0xbfa21094    ; 00058: s_cbranch_scc1 4244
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
    dd 0xbfa41087    ; 0008c: s_cbranch_vccnz 4231
    dd 0x8103c73e    ; 00090: s_add_co_i32 s3, s62, -7
    dd 0xbf8704c9    ; 00094: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_3) | instid1(SALU_CYCLE_1)
    dd 0xbf0ac603    ; 00098: s_cmp_lt_u32 s3, -6
    dd 0x980380c1    ; 0009c: s_cselect_b32 s3, -1, 0
    dd 0xbf04813f    ; 000a0: s_cmp_lt_i32 s63, 1
    dd 0x980480c1    ; 000a4: s_cselect_b32 s4, -1, 0
    dd 0x8c030403    ; 000a8: s_or_b32 s3, s3, s4
    dd 0xbf870009    ; 000ac: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b037e03    ; 000b0: s_and_b32 s3, s3, exec_lo
    dd 0xbfa2107d    ; 000b4: s_cbranch_scc1 4221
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
    dd 0xbfa2318a    ; 00108: s_cbranch_scc1 12682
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
    dd 0xbfa1106d    ; 00e5c: s_cbranch_scc0 4205
    dd 0xbf88ff83    ; 00e60: s_wait_alu depctr_vm_vsrc(0)
    dd 0x32020084    ; 00e64: v_lshrrev_b32_e32 v1, 4, v0
    dd 0x16166483    ; 00e68: v_mul_u32_u24_e32 v11, 3, v50
    dd 0xbf42f244    ; 00e6c: s_cmp_eq_f32 s68, 1.0
    dd 0xbf870091    ; 00e70: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x30041682    ; 00e74: v_lshlrev_b32_e32 v2, 2, v11
    dd 0xd60b000e, 0x0409ff01, 0x000000c4    ; 00e78: v_mad_u32_u24 v14, v1, 0xc4, v2
    dd 0xbf870001    ; 00e84: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4a081cff, 0x00000c40    ; 00e88: v_add_nc_u32_e32 v4, 0xc40, v14
    dd 0x4a0c1cff, 0x00001880    ; 00e90: v_add_nc_u32_e32 v6, 0x1880, v14
    dd 0x4a181cff, 0x000024c0    ; 00e98: v_add_nc_u32_e32 v12, 0x24c0, v14
    dd 0xbf883f9f    ; 00ea0: s_wait_alu depctr_va_vdst(3)
    dd 0xd8d80008, 0x1600000e    ; 00ea4: ds_load_b32 v22, v14 offset:8
    dd 0xd8d80c48, 0x1700000e    ; 00eac: ds_load_b32 v23, v14 offset:3144
    dd 0xd8d81888, 0x1800000e    ; 00eb4: ds_load_b32 v24, v14 offset:6280
    dd 0xd8d824c8, 0x1900000e    ; 00ebc: ds_load_b32 v25, v14 offset:9416
    dd 0xd8d83108, 0x1a00000e    ; 00ec4: ds_load_b32 v26, v14 offset:12552
    dd 0xd8d83d48, 0x1b00000e    ; 00ecc: ds_load_b32 v27, v14 offset:15688
    dd 0xd8d84988, 0x1c00000e    ; 00ed4: ds_load_b32 v28, v14 offset:18824
    dd 0xd8dc0100, 0x0200000e    ; 00edc: ds_load_2addr_b32 v[2:3], v14 offset1:1
    dd 0xd8d855c8, 0x1d00000e    ; 00ee4: ds_load_b32 v29, v14 offset:21960
    dd 0xbf882f9f    ; 00eec: s_wait_alu depctr_va_vdst(2)
    dd 0xd8dc0100, 0x04000004    ; 00ef0: ds_load_2addr_b32 v[4:5], v4 offset1:1
    dd 0xbf881f9f    ; 00ef8: s_wait_alu depctr_va_vdst(1)
    dd 0xd8dc0100, 0x06000006    ; 00efc: ds_load_2addr_b32 v[6:7], v6 offset1:1
    dd 0xbf880f9f    ; 00f04: s_wait_alu depctr_va_vdst(0)
    dd 0xd8dc0100, 0x0c00000c    ; 00f08: ds_load_2addr_b32 v[12:13], v12 offset1:1
    dd 0x4a1e1cff, 0x00003100    ; 00f10: v_add_nc_u32_e32 v15, 0x3100, v14
    dd 0x4a201cff, 0x00003d40    ; 00f18: v_add_nc_u32_e32 v16, 0x3d40, v14
    dd 0x4a241cff, 0x00004980    ; 00f20: v_add_nc_u32_e32 v18, 0x4980, v14
    dd 0x4a281cff, 0x000055c0    ; 00f28: v_add_nc_u32_e32 v20, 0x55c0, v14
    dd 0xbf880f8f    ; 00f30: s_wait_alu depctr_va_vdst(0) depctr_vm_vsrc(3)
    dd 0xd8dc0100, 0x0e00000f    ; 00f34: ds_load_2addr_b32 v[14:15], v15 offset1:1
    dd 0xd8dc0100, 0x10000010    ; 00f3c: ds_load_2addr_b32 v[16:17], v16 offset1:1
    dd 0xd8dc0100, 0x12000012    ; 00f44: ds_load_2addr_b32 v[18:19], v18 offset1:1
    dd 0xd8dc0100, 0x14000014    ; 00f4c: ds_load_2addr_b32 v[20:21], v20 offset1:1
    dd 0xbfc6000f    ; 00f54: s_wait_dscnt 0xf
    dd 0x062c2c80    ; 00f58: v_add_f32_e32 v22, 0, v22
    dd 0xbfc6000e    ; 00f5c: s_wait_dscnt 0xe
    dd 0xbf870131    ; 00f60: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0x062c2f16    ; 00f64: v_add_f32_e32 v22, v22, v23
    dd 0xbfc60008    ; 00f68: s_wait_dscnt 0x8
    dd 0xcc294002, 0x0a010102    ; 00f6c: v_pk_add_f32 v[2:3], v[2:3], 0 op_sel_hi:[1,0]
    dd 0x062c3116    ; 00f74: v_add_f32_e32 v22, v22, v24
    dd 0xbfc60006    ; 00f78: s_wait_dscnt 0x6
    dd 0xbf870122    ; 00f7c: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xcc294002, 0x1a020902    ; 00f80: v_pk_add_f32 v[2:3], v[2:3], v[4:5]
    dd 0xbf88ff9b    ; 00f88: s_wait_alu depctr_vm_vsrc(6)
    dd 0x06083316    ; 00f8c: v_add_f32_e32 v4, v22, v25
    dd 0xbfc60005    ; 00f90: s_wait_dscnt 0x5
    dd 0xbf870112    ; 00f94: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc294002, 0x1a020d02    ; 00f98: v_pk_add_f32 v[2:3], v[2:3], v[6:7]
    dd 0x06083504    ; 00fa0: v_add_f32_e32 v4, v4, v26
    dd 0xbfc60004    ; 00fa4: s_wait_dscnt 0x4
    dd 0xbf870112    ; 00fa8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc294002, 0x1a021902    ; 00fac: v_pk_add_f32 v[2:3], v[2:3], v[12:13]
    dd 0x06083704    ; 00fb4: v_add_f32_e32 v4, v4, v27
    dd 0xbfc60003    ; 00fb8: s_wait_dscnt 0x3
    dd 0xbf870112    ; 00fbc: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc294002, 0x1a021d02    ; 00fc0: v_pk_add_f32 v[2:3], v[2:3], v[14:15]
    dd 0x06083904    ; 00fc8: v_add_f32_e32 v4, v4, v28
    dd 0xbfc60002    ; 00fcc: s_wait_dscnt 0x2
    dd 0xbf870112    ; 00fd0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc294002, 0x1a022102    ; 00fd4: v_pk_add_f32 v[2:3], v[2:3], v[16:17]
    dd 0x060a3b04    ; 00fdc: v_add_f32_e32 v5, v4, v29
    dd 0xbfc60001    ; 00fe0: s_wait_dscnt 0x1
    dd 0xbf8700a2    ; 00fe4: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xcc294002, 0x1a022502    ; 00fe8: v_pk_add_f32 v[2:3], v[2:3], v[18:19]
    dd 0xbfc60000    ; 00ff0: s_wait_dscnt 0x0
    dd 0xcc294002, 0x1a022902    ; 00ff4: v_pk_add_f32 v[2:3], v[2:3], v[20:21]
    dd 0xbfa11db7    ; 00ffc: s_cbranch_scc0 7607
    dd 0xbf870001    ; 01000: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd5080104, 0x0201ff02, 0xbfb8aa3b    ; 01004: v_mul_f32_e64 v4, |v2|, 0xbfb8aa3b
    dd 0xd41b016a, 0x0201ff02, 0x42ce8ed0    ; 01010: v_cmp_ngt_f32_e64 vcc_lo, |v2|, 0x42ce8ed0
    dd 0xd41e0100, 0x0201ff02, 0xc2b17218    ; 0101c: v_cmp_nlt_f32_e64 s0, |v2|, 0xc2b17218
    dd 0xbf88ff87    ; 01028: s_wait_alu depctr_vm_vsrc(1)
    dd 0x2c240480    ; 0102c: v_max_num_f32_e32 v18, 0, v2
    dd 0xd4110001, 0x020204ff, 0x41a00000    ; 01030: v_cmp_lt_f32_e64 s1, 0x41a00000, v2
    dd 0xd508010c, 0x0201ff05, 0xbfb8aa3b    ; 0103c: v_mul_f32_e64 v12, |v5|, 0xbfb8aa3b
    dd 0xd41b0102, 0x0201ff05, 0x42ce8ed0    ; 01048: v_cmp_ngt_f32_e64 s2, |v5|, 0x42ce8ed0
    dd 0xd41e0103, 0x0201ff05, 0xc2b17218    ; 01054: v_cmp_nlt_f32_e64 s3, |v5|, 0xc2b17218
    dd 0xd508010d, 0x0201ff03, 0xbfb8aa3b    ; 01060: v_mul_f32_e64 v13, |v3|, 0xbfb8aa3b
    dd 0xd41b0105, 0x0201ff03, 0x42ce8ed0    ; 0106c: v_cmp_ngt_f32_e64 s5, |v3|, 0x42ce8ed0
    dd 0xd41e0106, 0x0201ff03, 0xc2b17218    ; 01078: v_cmp_nlt_f32_e64 s6, |v3|, 0xc2b17218
    dd 0xd4110007, 0x020206ff, 0x41a00000    ; 01084: v_cmp_lt_f32_e64 s7, 0x41a00000, v3
    dd 0xca940a80, 0x07060680    ; 01090: v_dual_max_num_f32 v7, 0, v5 :: v_dual_max_num_f32 v6, 0, v3
    dd 0xd4110008, 0x02020aff, 0x41a00000    ; 01098: v_cmp_lt_f32_e64 s8, 0x41a00000, v5
    dd 0xd4440004, 0x02020248    ; 010a4: v_cmp_gt_i32_e64 s4, s72, v1
    dd 0xd4430009, 0x02020248    ; 010ac: v_cmp_le_i32_e64 s9, s72, v1
    dd 0x7e1c4704    ; 010b4: v_rndne_f32_e32 v14, v4
    dd 0xd613010f, 0x8411ff02, 0xbfb8aa3b    ; 010b8: v_fma_f32 v15, |v2|, 0xbfb8aa3b, -v4
    dd 0x7e20470c    ; 010c4: v_rndne_f32_e32 v16, v12
    dd 0xd6130111, 0x8431ff05, 0xbfb8aa3b    ; 010c8: v_fma_f32 v17, |v5|, 0xbfb8aa3b, -v12
    dd 0x7e26470d    ; 010d4: v_rndne_f32_e32 v19, v13
    dd 0xbf88ff83    ; 010d8: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd6130114, 0x8435ff03, 0xbfb8aa3b    ; 010dc: v_fma_f32 v20, |v3|, 0xbfb8aa3b, -v13
    dd 0x08081d04    ; 010e8: v_sub_f32_e32 v4, v4, v14
    dd 0xd613010f, 0x043dff02, 0xb2a5705f    ; 010ec: v_fma_f32 v15, |v2|, 0xb2a5705f, v15
    dd 0x7e1c110e    ; 010f8: v_cvt_i32_f32_e32 v14, v14
    dd 0x0818210c    ; 010fc: v_sub_f32_e32 v12, v12, v16
    dd 0xd6130111, 0x0445ff05, 0xb2a5705f    ; 01100: v_fma_f32 v17, |v5|, 0xb2a5705f, v17
    dd 0x7e201110    ; 0110c: v_cvt_i32_f32_e32 v16, v16
    dd 0x081a270d    ; 01110: v_sub_f32_e32 v13, v13, v19
    dd 0xd6130114, 0x0451ff03, 0xb2a5705f    ; 01114: v_fma_f32 v20, |v3|, 0xb2a5705f, v20
    dd 0x7e261113    ; 01120: v_cvt_i32_f32_e32 v19, v19
    dd 0x061e1f04    ; 01124: v_add_f32_e32 v15, v4, v15
    dd 0x0618230c    ; 01128: v_add_f32_e32 v12, v12, v17
    dd 0xbe8a00ff, 0xbeaaaaab    ; 0112c: s_mov_b32 s10, 0xbeaaaaab
    dd 0x061a290d    ; 01134: v_add_f32_e32 v13, v13, v20
    dd 0xbf870113    ; 01138: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x7e1e4b0f    ; 0113c: v_exp_f32_e32 v15, v15
    dd 0x7e184b0c    ; 01140: v_exp_f32_e32 v12, v12
    dd 0xbf870391    ; 01144: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(TRANS32_DEP_3)
    dd 0x7e1a4b0d    ; 01148: v_exp_f32_e32 v13, v13
    dd 0xd71c000e, 0x02021d0f    ; 0114c: v_ldexp_f32 v14, v15, v14
    dd 0xbf870296    ; 01154: s_delay_alu instid0(TRANS32_DEP_2) | instskip(NEXT) | instid1(TRANS32_DEP_1)
    dd 0xd71c000c, 0x0202210c    ; 01158: v_ldexp_f32 v12, v12, v16
    dd 0xd71c000d, 0x0202270d    ; 01160: v_ldexp_f32 v13, v13, v19
    dd 0xbf870112    ; 01168: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcf249080, 0x6a0e0080, 0x0c020c0e    ; 0116c: v_dual_cndmask_b32 v14, 0, v14, vcc_lo :: v_dual_cndmask_b32 v12, 0, v12, s2
    dd 0xd501000f, 0x00161a80    ; 01178: v_cndmask_b32_e64 v15, 0, v13, s5
    dd 0xbf870192    ; 01180: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd5010013, 0x00021cff, 0x7f800000    ; 01184: v_cndmask_b32_e64 v19, 0x7f800000, v14, s0
    dd 0xd501000d, 0x000e18ff, 0x7f800000    ; 01190: v_cndmask_b32_e64 v13, 0x7f800000, v12, s3
    dd 0xbf870193    ; 0119c: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd501000c, 0x001a1eff, 0x7f800000    ; 011a0: v_cndmask_b32_e64 v12, 0x7f800000, v15, s6
    dd 0xc90626f2, 0x141426ff, 0xbeaaaaab    ; 011ac: v_dual_add_f32 v20, 1.0, v19 :: v_dual_mul_f32 v21, 0xbeaaaaab, v19
    dd 0x7c2826ff, 0x3c23d70a    ; 011b8: v_cmp_gt_f32_e32 vcc_lo, 0x3c23d70a, v19
    dd 0xbf870214    ; 011c0: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd4140000, 0x02021aff, 0x3c23d70a    ; 011c4: v_cmp_gt_f32_e64 s0, 0x3c23d70a, v13
    dd 0xcc29400e, 0x0a01e50c    ; 011d0: v_pk_add_f32 v[14:15], v[12:13], 1.0 op_sel_hi:[1,0]
    dd 0xcc284010, 0x0a00150c    ; 011d8: v_pk_mul_f32 v[16:17], v[12:13], s[10:11] op_sel_hi:[1,0]
    dd 0xd4140002, 0x020218ff, 0x3c23d70a    ; 011e0: v_cmp_gt_f32_e64 s2, 0x3c23d70a, v12
    dd 0xd4140003, 0x020228ff, 0x00800000    ; 011ec: v_cmp_gt_f32_e64 s3, 0x800000, v20
    dd 0x062a2af0    ; 011f8: v_add_f32_e32 v21, 0.5, v21
    dd 0xd4140005, 0x02021cff, 0x00800000    ; 011fc: v_cmp_gt_f32_e64 s5, 0x800000, v14
    dd 0xd4140006, 0x02021eff, 0x00800000    ; 01208: v_cmp_gt_f32_e64 s6, 0x800000, v15
    dd 0xcc294010, 0x0a01e110    ; 01214: v_pk_add_f32 v[16:17], v[16:17], 0.5 op_sel_hi:[1,0]
    dd 0xd5010016, 0x000d4080    ; 0121c: v_cndmask_b32_e64 v22, 0, 32, s3
    dd 0xd5010017, 0x000dfe80, 0x41b17218    ; 01224: v_cndmask_b32_e64 v23, 0, 0x41b17218, s3
    dd 0x102a2b13    ; 01230: v_mul_f32_e32 v21, v19, v21
    dd 0xd5010018, 0x00154080    ; 01234: v_cndmask_b32_e64 v24, 0, 32, s5
    dd 0xd5010019, 0x0015fe80, 0x41b17218    ; 0123c: v_cndmask_b32_e64 v25, 0, 0x41b17218, s5
    dd 0xd501001a, 0x00194080    ; 01248: v_cndmask_b32_e64 v26, 0, 32, s6
    dd 0xd501001b, 0x0019fe80, 0x41b17218    ; 01250: v_cndmask_b32_e64 v27, 0, 0x41b17218, s6
    dd 0xcc284210, 0x5a02210c    ; 0125c: v_pk_mul_f32 v[16:17], v[12:13], v[16:17] neg_lo:[0,1] neg_hi:[0,1]
    dd 0xd71c0014, 0x02022d14    ; 01264: v_ldexp_f32 v20, v20, v22
    dd 0x082a2af2    ; 0126c: v_sub_f32_e32 v21, 1.0, v21
    dd 0xd71c0016, 0x0202310e    ; 01270: v_ldexp_f32 v22, v14, v24
    dd 0xd71c0018, 0x0202350f    ; 01278: v_ldexp_f32 v24, v15, v26
    dd 0xcc29400e, 0x0a01e510    ; 01280: v_pk_add_f32 v[14:15], v[16:17], 1.0 op_sel_hi:[1,0]
    dd 0x7e204f14    ; 01288: v_log_f32_e32 v16, v20
    dd 0x10222b13    ; 0128c: v_mul_f32_e32 v17, v19, v21
    dd 0x7e264f16    ; 01290: v_log_f32_e32 v19, v22
    dd 0x7e284f18    ; 01294: v_log_f32_e32 v20, v24
    dd 0xcc28400c, 0x1a021d0c    ; 01298: v_pk_mul_f32 v[12:13], v[12:13], v[14:15]
    dd 0xbf870327    ; 012a0: s_delay_alu instid0(TRANS32_DEP_3) | instskip(SKIP_1) | instid1(TRANS32_DEP_2)
    dd 0x101c20ff, 0x3f317217    ; 012a4: v_mul_f32_e32 v14, 0x3f317217, v16
    dd 0xd4110103, 0x0201ff10, 0x7f800000    ; 012ac: v_cmp_lt_f32_e64 s3, |v16|, 0x7f800000
    dd 0x101e26ff, 0x3f317217    ; 012b8: v_mul_f32_e32 v15, 0x3f317217, v19
    dd 0xd4110105, 0x0201ff13, 0x7f800000    ; 012c0: v_cmp_lt_f32_e64 s5, |v19|, 0x7f800000
    dd 0xbf870245    ; 012cc: s_delay_alu instid0(TRANS32_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_4)
    dd 0x102a28ff, 0x3f317217    ; 012d0: v_mul_f32_e32 v21, 0x3f317217, v20
    dd 0xd4110106, 0x0201ff14, 0x7f800000    ; 012d8: v_cmp_lt_f32_e64 s6, |v20|, 0x7f800000
    dd 0xd6130016, 0x8439ff10, 0x3f317217    ; 012e4: v_fma_f32 v22, v16, 0x3f317217, -v14
    dd 0xd6130018, 0x843dff13, 0x3f317217    ; 012f0: v_fma_f32 v24, v19, 0x3f317217, -v15
    dd 0xd613001a, 0x8455ff14, 0x3f317217    ; 012fc: v_fma_f32 v26, v20, 0x3f317217, -v21
    dd 0xbe8a00ff, 0x3377d1cf    ; 01308: s_mov_b32 s10, 0x3377d1cf
    dd 0xbf870482    ; 01310: s_delay_alu instid0(VALU_DEP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf00000a, 0x0010000a, 0x18001316    ; 01314: v_dual_fmac_f32 v22, s10, v16 :: v_dual_fmac_f32 v24, s10, v19
    dd 0xbe8a00ff, 0x3377d1cf    ; 01320: s_mov_b32 s10, 0x3377d1cf
    dd 0xbf870481    ; 01328: s_delay_alu instid0(VALU_DEP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf00400a, 0x0014010e, 0x0e00161a    ; 0132c: v_dual_fmac_f32 v26, s10, v20 :: v_dual_add_f32 v14, v14, v22
    dd 0xbf870091    ; 01338: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf10410f, 0x00180115, 0x15001a0f    ; 0133c: v_dual_add_f32 v15, v15, v24 :: v_dual_add_f32 v21, v21, v26
    dd 0xcf249110, 0x030e0113, 0x0f050f0e    ; 01348: v_dual_cndmask_b32 v14, v16, v14, s3 :: v_dual_cndmask_b32 v15, v19, v15, s5
    dd 0xbf870091    ; 01354: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf245114, 0x0615010e, 0x0e001710    ; 01358: v_dual_cndmask_b32 v16, v20, v21, s6 :: v_dual_sub_f32 v14, v14, v23
    dd 0xc94a330f, 0x0f103710    ; 01364: v_dual_sub_f32 v15, v15, v25 :: v_dual_sub_f32 v16, v16, v27
    dd 0xbf870091    ; 0136c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf24910e, 0x6a11010f, 0x0c020c0e    ; 01370: v_dual_cndmask_b32 v14, v14, v17, vcc_lo :: v_dual_cndmask_b32 v12, v15, v12, s2
    dd 0xcf244110, 0x000d0112, 0x0e000e0d    ; 0137c: v_dual_cndmask_b32 v13, v16, v13, s0 :: v_dual_add_f32 v14, v18, v14
    dd 0xbf870111    ; 01388: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc294006, 0x1a021906    ; 0138c: v_pk_add_f32 v[6:7], v[6:7], v[12:13]
    dd 0xd5010002, 0x0006050e    ; 01394: v_cndmask_b32_e64 v2, v14, v2, s1
    dd 0xbf870112    ; 0139c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcf249106, 0x07030107, 0x05080503    ; 013a0: v_dual_cndmask_b32 v3, v6, v3, s7 :: v_dual_cndmask_b32 v5, v7, v5, s8
    dd 0xd4140000, 0x020204ff, 0x0f800000    ; 013ac: v_cmp_gt_f32_e64 s0, 0xf800000, v2
    dd 0x100c04ff, 0x4f800000    ; 013b8: v_mul_f32_e32 v6, 0x4f800000, v2
    dd 0xbf870213    ; 013c0: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd4140001, 0x020206ff, 0x0f800000    ; 013c4: v_cmp_gt_f32_e64 s1, 0xf800000, v3
    dd 0xd4140002, 0x02020aff, 0x0f800000    ; 013d0: v_cmp_gt_f32_e64 s2, 0xf800000, v5
    dd 0xc8c60aff, 0x070c06ff, 0x4f800000    ; 013dc: v_dual_mul_f32 v7, 0x4f800000, v5 :: v_dual_mul_f32 v12, 0x4f800000, v3
    dd 0xbf870111    ; 013e8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcf249102, 0x00060105, 0x05020702    ; 013ec: v_dual_cndmask_b32 v2, v2, v6, s0 :: v_dual_cndmask_b32 v5, v5, v7, s2
    dd 0xd5010006, 0x00061903    ; 013f8: v_cndmask_b32_e64 v6, v3, v12, s1
    dd 0xbf8701a2    ; 01400: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0x7e066702    ; 01404: v_sqrt_f32_e32 v3, v2
    dd 0xd47e006a, 0x0201ff02, 0x00000260    ; 01408: v_cmp_class_f32_e64 vcc_lo, v2, 0x260
    dd 0x7e0e6705    ; 01414: v_sqrt_f32_e32 v7, v5
    dd 0xd47e0003, 0x0201ff05, 0x00000260    ; 01418: v_cmp_class_f32_e64 s3, v5, 0x260
    dd 0x7e186706    ; 01424: v_sqrt_f32_e32 v12, v6
    dd 0xd47e0005, 0x0201ff06, 0x00000260    ; 01428: v_cmp_class_f32_e64 s5, v6, 0x260
    dd 0xbf870317    ; 01434: s_delay_alu instid0(TRANS32_DEP_3) | instskip(NEXT) | instid1(TRANS32_DEP_2)
    dd 0xcf4100c1, 0x00030081, 0x0e00030d    ; 01438: v_dual_add_nc_u32 v13, -1, v3 :: v_dual_add_nc_u32 v14, 1, v3
    dd 0xcf4100c1, 0x00070081, 0x1000070f    ; 01444: v_dual_add_nc_u32 v15, -1, v7 :: v_dual_add_nc_u32 v16, 1, v7
    dd 0xbf870195    ; 01450: s_delay_alu instid0(TRANS32_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf4100c1, 0x000c0081, 0x12000c11    ; 01454: v_dual_add_nc_u32 v17, -1, v12 :: v_dual_add_nc_u32 v18, 1, v12
    dd 0xcf4d310d, 0x0203130e, 0x14020313    ; 01460: v_dual_fma_f32 v19, -v13, v3, v2 :: v_dual_fma_f32 v20, -v14, v3, v2
    dd 0xbf870193    ; 0146c: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf4d310f, 0x05071310, 0x16050715    ; 01470: v_dual_fma_f32 v21, -v15, v7, v5 :: v_dual_fma_f32 v22, -v16, v7, v5
    dd 0xcf4d3111, 0x060c1312, 0x18060c17    ; 0147c: v_dual_fma_f32 v23, -v17, v12, v6 :: v_dual_fma_f32 v24, -v18, v12, v6
    dd 0xbf870213    ; 01488: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd4160006, 0x02022680    ; 0148c: v_cmp_ge_f32_e64 s6, 0, v19
    dd 0xd4110007, 0x02022880    ; 01494: v_cmp_lt_f32_e64 s7, 0, v20
    dd 0xbf8701d4    ; 0149c: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_4) | instid1(VALU_DEP_3)
    dd 0xd4160008, 0x02022a80    ; 014a0: v_cmp_ge_f32_e64 s8, 0, v21
    dd 0xd411000a, 0x02022c80    ; 014a8: v_cmp_lt_f32_e64 s10, 0, v22
    dd 0xd416000b, 0x02022e80    ; 014b0: v_cmp_ge_f32_e64 s11, 0, v23
    dd 0xd411000c, 0x02023080    ; 014b8: v_cmp_lt_f32_e64 s12, 0, v24
    dd 0xd5010003, 0x001a1b03    ; 014c0: v_cndmask_b32_e64 v3, v3, v13, s6
    dd 0xcf249107, 0x080f010c, 0x0c0b1107    ; 014c8: v_dual_cndmask_b32 v7, v7, v15, s8 :: v_dual_cndmask_b32 v12, v12, v17, s11
    dd 0xbf870112    ; 014d4: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010003, 0x001e1d03    ; 014d8: v_cndmask_b32_e64 v3, v3, v14, s7
    dd 0xcf249107, 0x0a10010c, 0x0c0c1207    ; 014e0: v_dual_cndmask_b32 v7, v7, v16, s10 :: v_dual_cndmask_b32 v12, v12, v18, s12
    dd 0xbf870112    ; 014ec: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x101a06ff, 0x37800000    ; 014f0: v_mul_f32_e32 v13, 0x37800000, v3
    dd 0xc8c60eff, 0x0e0e18ff, 0x37800000    ; 014f8: v_dual_mul_f32 v14, 0x37800000, v7 :: v_dual_mul_f32 v15, 0x37800000, v12
    dd 0xbf870112    ; 01504: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010003, 0x00021b03    ; 01508: v_cndmask_b32_e64 v3, v3, v13, s0
    dd 0xcf249107, 0x020e010c, 0x0c010f07    ; 01510: v_dual_cndmask_b32 v7, v7, v14, s2 :: v_dual_cndmask_b32 v12, v12, v15, s1
    dd 0xbf8704a1    ; 0151c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf249107, 0x0305010c, 0x06050607    ; 01520: v_dual_cndmask_b32 v7, v7, v5, s3 :: v_dual_cndmask_b32 v6, v12, v6, s5
    dd 0xbe802009    ; 0152c: s_and_saveexec_b32 s0, s9
    dd 0x8d00007e    ; 01530: s_xor_b32 s0, exec_lo, s0
    dd 0x4a081624    ; 01534: v_add_nc_u32_e32 v4, s36, v11
    dd 0xbe802200    ; 01538: s_or_saveexec_b32 s0, s0
    dd 0x02060503    ; 0153c: v_cndmask_b32_e32 v3, v3, v2, vcc_lo
    dd 0x8d7e007e    ; 01540: s_xor_b32 exec_lo, exec_lo, s0
    dd 0xbfa50015    ; 01544: s_cbranch_execz 21
    dd 0xbf8700b1    ; 01548: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_1)
    dd 0xca100103, 0x0c0c0106    ; 0154c: v_dual_mov_b32 v12, v3 :: v_dual_mov_b32 v13, v6
    dd 0xcf210107, 0x00000022, 0x0200010e    ; 01554: v_dual_mov_b32 v14, v7 :: v_dual_add_nc_u32 v2, s34, v1
    dd 0xca200080, 0x11041624    ; 01560: v_dual_mov_b32 v17, 0 :: v_dual_add_nc_u32 v4, s36, v11
    dd 0xd6350010, 0x0411ff02, 0x00000180    ; 01568: v_mad_u32 v16, v2, 0x180, v4
    dd 0xbf870001    ; 01574: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd6520010, 0x00c90510    ; 01578: v_lshl_add_u64 v[16:17], v[16:17], 2, s[50:51]
    dd 0xbf880f9f    ; 01580: s_wait_alu depctr_va_vdst(0)
    dd 0xbf880f9f    ; 01584: s_wait_alu depctr_va_vdst(0)
    dd 0xee07007c, 0x06080000, 0x00000010    ; 01588: global_store_b96 v[16:17], v[12:14], off scope:SCOPE_DEV
    dd 0xbfc50000    ; 01594: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 01598: s_wait_alu depctr_vm_vsrc(0)
    dd 0x8c7e007e    ; 0159c: s_or_b32 exec_lo, exec_lo, s0
    dd 0xbfc00000    ; 015a0: s_wait_loadcnt 0x0
    dd 0xcf110108, 0x00030081, 0x0e000402    ; 015a4: v_dual_add_f32 v2, v8, v3 :: v_dual_add_nc_u32 v14, 1, v4
    dd 0x4a100882    ; 015b0: v_add_nc_u32_e32 v8, 2, v4
    dd 0xcf212080, 0x00000081, 0x0c400005    ; 015b4: v_dual_mov_b32 v5, 0 :: v_dual_bitop2_b32 v12, 1, v0 bitop3:0x40
    dd 0xbf870003    ; 015c0: s_delay_alu instid0(VALU_DEP_3)
    dd 0x7e1e02fa, 0xff016102    ; 015c4: v_mov_b32_dpp v15, v2 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0x7e2402fa, 0xff016202    ; 015cc: v_mov_b32_dpp v18, v2 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0x7e2602fa, 0xff016302    ; 015d4: v_mov_b32_dpp v19, v2 row_xmask:3 row_mask:0xf bank_mask:0xf
    dd 0x361a0082    ; 015dc: v_and_b32_e32 v13, 2, v0
    dd 0x36200084    ; 015e0: v_and_b32_e32 v16, 4, v0
    dd 0x36220088    ; 015e4: v_and_b32_e32 v17, 8, v0
    dd 0xd44a0001, 0x02021880    ; 015e8: v_cmp_eq_u32_e64 s1, 0, v12
    dd 0x7c8204c1    ; 015f0: v_cmp_lt_i32_e32 vcc_lo, -1, v2
    dd 0xd41d0000, 0x02020480    ; 015f4: v_cmp_neq_f32_e64 s0, 0, v2
    dd 0xd44a0002, 0x02021a80    ; 015fc: v_cmp_eq_u32_e64 s2, 0, v13
    dd 0xd44a0003, 0x02022080    ; 01604: v_cmp_eq_u32_e64 s3, 0, v16
    dd 0xd44a0005, 0x02022280    ; 0160c: v_cmp_eq_u32_e64 s5, 0, v17
    dd 0xd5010010, 0x01a98281    ; 01614: v_cndmask_b32_e64 v16, 1, -1, vcc_lo
    dd 0xca100109, 0x0c0c010a    ; 0161c: v_dual_mov_b32 v12, v9 :: v_dual_mov_b32 v13, v10
    dd 0xbf870112    ; 01624: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x4a120510    ; 01628: v_add_nc_u32_e32 v9, v16, v2
    dd 0xcc294010, 0x1a020d0c    ; 0162c: v_pk_add_f32 v[16:17], v[12:13], v[6:7]
    dd 0xbf870112    ; 01634: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010009, 0x000212ff, 0x80000001    ; 01638: v_cndmask_b32_e64 v9, 0x80000001, v9, s0
    dd 0x7e1402fa, 0xff016110    ; 01644: v_mov_b32_dpp v10, v16 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf870003    ; 0164c: s_delay_alu instid0(VALU_DEP_3)
    dd 0x7e1802fa, 0xff016111    ; 01650: v_mov_b32_dpp v12, v17 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0x7e1a02fa, 0xff016210    ; 01658: v_mov_b32_dpp v13, v16 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0x7e2802fa, 0xff016211    ; 01660: v_mov_b32_dpp v20, v17 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0x7e2a02fa, 0xff016310    ; 01668: v_mov_b32_dpp v21, v16 row_xmask:3 row_mask:0xf bank_mask:0xf
    dd 0x7e2c02fa, 0xff016311    ; 01670: v_mov_b32_dpp v22, v17 row_xmask:3 row_mask:0xf bank_mask:0xf
    dd 0x7c8220c1    ; 01678: v_cmp_lt_i32_e32 vcc_lo, -1, v16
    dd 0xd41d0000, 0x02022080    ; 0167c: v_cmp_neq_f32_e64 s0, 0, v16
    dd 0xd4410006, 0x020222c1    ; 01684: v_cmp_lt_i32_e64 s6, -1, v17
    dd 0xd41d0007, 0x02022280    ; 0168c: v_cmp_neq_f32_e64 s7, 0, v17
    dd 0xd4140008, 0x02020510    ; 01694: v_cmp_gt_f32_e64 s8, v16, v2
    dd 0xd4140009, 0x02020511    ; 0169c: v_cmp_gt_f32_e64 s9, v17, v2
    dd 0xd416000a, 0x02022102    ; 016a4: v_cmp_ge_f32_e64 s10, v2, v16
    dd 0xd414000b, 0x02022111    ; 016ac: v_cmp_gt_f32_e64 s11, v17, v16
    dd 0xd416000c, 0x02022302    ; 016b4: v_cmp_ge_f32_e64 s12, v2, v17
    dd 0xd416000d, 0x02022310    ; 016bc: v_cmp_ge_f32_e64 s13, v16, v17
    dd 0xd5010017, 0x01a98281    ; 016c4: v_cndmask_b32_e64 v23, 1, -1, vcc_lo
    dd 0xd5010018, 0x00198281    ; 016cc: v_cndmask_b32_e64 v24, 1, -1, s6
    dd 0xd5010019, 0x00210280    ; 016d4: v_cndmask_b32_e64 v25, 0, 1, s8
    dd 0xd501001a, 0x00250280    ; 016dc: v_cndmask_b32_e64 v26, 0, 1, s9
    dd 0xd501001b, 0x00290280    ; 016e4: v_cndmask_b32_e64 v27, 0, 1, s10
    dd 0xd501001c, 0x002d0280    ; 016ec: v_cndmask_b32_e64 v28, 0, 1, s11
    dd 0xd501001d, 0x00310280    ; 016f4: v_cndmask_b32_e64 v29, 0, 1, s12
    dd 0xd501001e, 0x00350280    ; 016fc: v_cndmask_b32_e64 v30, 0, 1, s13
    dd 0xcf410117, 0x00100118, 0x18001117    ; 01704: v_dual_add_nc_u32 v23, v23, v16 :: v_dual_add_nc_u32 v24, v24, v17
    dd 0xcf249109, 0x01020109, 0x2002021f    ; 01710: v_dual_cndmask_b32 v31, v9, v2, s1 :: v_dual_cndmask_b32 v32, v9, v2, s2
    dd 0xcf249109, 0x03020109, 0x09050221    ; 0171c: v_dual_cndmask_b32 v33, v9, v2, s3 :: v_dual_cndmask_b32 v9, v9, v2, s5
    dd 0xbf870213    ; 01728: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd5010017, 0x00022eff, 0x80000001    ; 0172c: v_cndmask_b32_e64 v23, 0x80000001, v23, s0
    dd 0xd5010018, 0x001e30ff, 0x80000001    ; 01738: v_cndmask_b32_e64 v24, 0x80000001, v24, s7
    dd 0xbf870004    ; 01744: s_delay_alu instid0(VALU_DEP_4)
    dd 0x7c221f1f    ; 01748: v_cmp_lt_f32_e32 vcc_lo, v31, v15
    dd 0xd4110000, 0x0202151f    ; 0174c: v_cmp_lt_f32_e64 s0, v31, v10
    dd 0xd4110006, 0x0202191f    ; 01754: v_cmp_lt_f32_e64 s6, v31, v12
    dd 0xcf249117, 0x01100117, 0x2202101f    ; 0175c: v_dual_cndmask_b32 v31, v23, v16, s1 :: v_dual_cndmask_b32 v34, v23, v16, s2
    dd 0xcf249117, 0x03100117, 0x17051023    ; 01768: v_dual_cndmask_b32 v35, v23, v16, s3 :: v_dual_cndmask_b32 v23, v23, v16, s5
    dd 0xcf249118, 0x01110118, 0x25021124    ; 01774: v_dual_cndmask_b32 v36, v24, v17, s1 :: v_dual_cndmask_b32 v37, v24, v17, s2
    dd 0xcf249118, 0x03110118, 0x18051126    ; 01780: v_dual_cndmask_b32 v38, v24, v17, s3 :: v_dual_cndmask_b32 v24, v24, v17, s5
    dd 0xd4110007, 0x02022520    ; 0178c: v_cmp_lt_f32_e64 s7, v32, v18
    dd 0xd4110008, 0x02021b20    ; 01794: v_cmp_lt_f32_e64 s8, v32, v13
    dd 0xd4110009, 0x02022920    ; 0179c: v_cmp_lt_f32_e64 s9, v32, v20
    dd 0xd411000a, 0x02022720    ; 017a4: v_cmp_lt_f32_e64 s10, v32, v19
    dd 0xd411000b, 0x02022b20    ; 017ac: v_cmp_lt_f32_e64 s11, v32, v21
    dd 0xd411000c, 0x02022d20    ; 017b4: v_cmp_lt_f32_e64 s12, v32, v22
    dd 0xd5207c19, 0x01aa331a    ; 017bc: v_add_co_ci_u32_e64 v25, null, v26, v25, vcc_lo
    dd 0x7c221f1f    ; 017c4: v_cmp_lt_f32_e32 vcc_lo, v31, v15
    dd 0xd411000d, 0x02021f24    ; 017c8: v_cmp_lt_f32_e64 s13, v36, v15
    dd 0xd501000f, 0x00010280    ; 017d0: v_cndmask_b32_e64 v15, 0, 1, s0
    dd 0xd4110000, 0x0202151f    ; 017d8: v_cmp_lt_f32_e64 s0, v31, v10
    dd 0xd411000e, 0x02021524    ; 017e0: v_cmp_lt_f32_e64 s14, v36, v10
    dd 0xd411000f, 0x0202191f    ; 017e8: v_cmp_lt_f32_e64 s15, v31, v12
    dd 0xd4110010, 0x02021924    ; 017f0: v_cmp_lt_f32_e64 s16, v36, v12
    dd 0xd501000a, 0x001d0280    ; 017f8: v_cndmask_b32_e64 v10, 0, 1, s7
    dd 0xd4110007, 0x02022522    ; 01800: v_cmp_lt_f32_e64 s7, v34, v18
    dd 0xd4110011, 0x02022525    ; 01808: v_cmp_lt_f32_e64 s17, v37, v18
    dd 0xd4110012, 0x02021b22    ; 01810: v_cmp_lt_f32_e64 s18, v34, v13
    dd 0xd4110013, 0x02021b25    ; 01818: v_cmp_lt_f32_e64 s19, v37, v13
    dd 0xd501000c, 0x00250280    ; 01820: v_cndmask_b32_e64 v12, 0, 1, s9
    dd 0xd4110009, 0x02022922    ; 01828: v_cmp_lt_f32_e64 s9, v34, v20
    dd 0xd4110014, 0x02022925    ; 01830: v_cmp_lt_f32_e64 s20, v37, v20
    dd 0xd4110015, 0x02022722    ; 01838: v_cmp_lt_f32_e64 s21, v34, v19
    dd 0xd4110016, 0x02022725    ; 01840: v_cmp_lt_f32_e64 s22, v37, v19
    dd 0xd501000d, 0x002d0280    ; 01848: v_cndmask_b32_e64 v13, 0, 1, s11
    dd 0xd411000b, 0x02022b22    ; 01850: v_cmp_lt_f32_e64 s11, v34, v21
    dd 0xd4110017, 0x02022b25    ; 01858: v_cmp_lt_f32_e64 s23, v37, v21
    dd 0xd4110018, 0x02022d22    ; 01860: v_cmp_lt_f32_e64 s24, v34, v22
    dd 0xd4110019, 0x02022d25    ; 01868: v_cmp_lt_f32_e64 s25, v37, v22
    dd 0xd5207c12, 0x01aa371c    ; 01870: v_add_co_ci_u32_e64 v18, null, v28, v27, vcc_lo
    dd 0xd5207c13, 0x00363d1d    ; 01878: v_add_co_ci_u32_e64 v19, null, v29, v30, s13
    dd 0xd5010014, 0x00010280    ; 01880: v_cndmask_b32_e64 v20, 0, 1, s0
    dd 0xd5010015, 0x00390280    ; 01888: v_cndmask_b32_e64 v21, 0, 1, s14
    dd 0xd5207c0f, 0x001a1f19    ; 01890: v_add_co_ci_u32_e64 v15, null, v25, v15, s6
    dd 0xd5010016, 0x001d0280    ; 01898: v_cndmask_b32_e64 v22, 0, 1, s7
    dd 0xd5010019, 0x00450280    ; 018a0: v_cndmask_b32_e64 v25, 0, 1, s17
    dd 0xd501001a, 0x00250280    ; 018a8: v_cndmask_b32_e64 v26, 0, 1, s9
    dd 0xd501001b, 0x00510280    ; 018b0: v_cndmask_b32_e64 v27, 0, 1, s20
    dd 0xd501001c, 0x002d0280    ; 018b8: v_cndmask_b32_e64 v28, 0, 1, s11
    dd 0xd501001d, 0x005d0280    ; 018c0: v_cndmask_b32_e64 v29, 0, 1, s23
    dd 0xd5207c12, 0x003e2912    ; 018c8: v_add_co_ci_u32_e64 v18, null, v18, v20, s15
    dd 0xd5207c13, 0x00422b13    ; 018d0: v_add_co_ci_u32_e64 v19, null, v19, v21, s16
    dd 0xd5207c0a, 0x0022150f    ; 018d8: v_add_co_ci_u32_e64 v10, null, v15, v10, s8
    dd 0xbf870193    ; 018e0: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd5207c0f, 0x004a2d12    ; 018e4: v_add_co_ci_u32_e64 v15, null, v18, v22, s18
    dd 0xd5207c12, 0x004e3313    ; 018ec: v_add_co_ci_u32_e64 v18, null, v19, v25, s19
    dd 0xbf870193    ; 018f4: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd5207c0a, 0x002a190a    ; 018f8: v_add_co_ci_u32_e64 v10, null, v10, v12, s10
    dd 0xd5207c0c, 0x0056350f    ; 01900: v_add_co_ci_u32_e64 v12, null, v15, v26, s21
    dd 0xbf870193    ; 01908: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd5207c0f, 0x005a3712    ; 0190c: v_add_co_ci_u32_e64 v15, null, v18, v27, s22
    dd 0xd5207c0a, 0x00321b0a    ; 01914: v_add_co_ci_u32_e64 v10, null, v10, v13, s12
    dd 0xbf870193    ; 0191c: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd5207c0c, 0x0062390c    ; 01920: v_add_co_ci_u32_e64 v12, null, v12, v28, s24
    dd 0xd5207c0d, 0x00663b0f    ; 01928: v_add_co_ci_u32_e64 v13, null, v15, v29, s25
    dd 0x7e1e02fa, 0xff016402    ; 01930: v_mov_b32_dpp v15, v2 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0x7e2402fa, 0xff016410    ; 01938: v_mov_b32_dpp v18, v16 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0x7e2602fa, 0xff016411    ; 01940: v_mov_b32_dpp v19, v17 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0x7e2802fa, 0xff016502    ; 01948: v_mov_b32_dpp v20, v2 row_xmask:5 row_mask:0xf bank_mask:0xf
    dd 0x7e2a02fa, 0xff016510    ; 01950: v_mov_b32_dpp v21, v16 row_xmask:5 row_mask:0xf bank_mask:0xf
    dd 0x7e2c02fa, 0xff016511    ; 01958: v_mov_b32_dpp v22, v17 row_xmask:5 row_mask:0xf bank_mask:0xf
    dd 0x7e3202fa, 0xff016602    ; 01960: v_mov_b32_dpp v25, v2 row_xmask:6 row_mask:0xf bank_mask:0xf
    dd 0x7e3402fa, 0xff016610    ; 01968: v_mov_b32_dpp v26, v16 row_xmask:6 row_mask:0xf bank_mask:0xf
    dd 0x7e3602fa, 0xff016611    ; 01970: v_mov_b32_dpp v27, v17 row_xmask:6 row_mask:0xf bank_mask:0xf
    dd 0x7e3802fa, 0xff016702    ; 01978: v_mov_b32_dpp v28, v2 row_xmask:7 row_mask:0xf bank_mask:0xf
    dd 0x7e3a02fa, 0xff016710    ; 01980: v_mov_b32_dpp v29, v16 row_xmask:7 row_mask:0xf bank_mask:0xf
    dd 0x7e3c02fa, 0xff016711    ; 01988: v_mov_b32_dpp v30, v17 row_xmask:7 row_mask:0xf bank_mask:0xf
    dd 0x7c221f21    ; 01990: v_cmp_lt_f32_e32 vcc_lo, v33, v15
    dd 0xd4110000, 0x02021f23    ; 01994: v_cmp_lt_f32_e64 s0, v35, v15
    dd 0xd4110006, 0x02021f26    ; 0199c: v_cmp_lt_f32_e64 s6, v38, v15
    dd 0xd4110007, 0x02022521    ; 019a4: v_cmp_lt_f32_e64 s7, v33, v18
    dd 0xd4110008, 0x02022523    ; 019ac: v_cmp_lt_f32_e64 s8, v35, v18
    dd 0xd4110009, 0x02022526    ; 019b4: v_cmp_lt_f32_e64 s9, v38, v18
    dd 0xd411000a, 0x02022721    ; 019bc: v_cmp_lt_f32_e64 s10, v33, v19
    dd 0xd411000b, 0x02022723    ; 019c4: v_cmp_lt_f32_e64 s11, v35, v19
    dd 0xd411000c, 0x02022726    ; 019cc: v_cmp_lt_f32_e64 s12, v38, v19
    dd 0xd411000d, 0x02022921    ; 019d4: v_cmp_lt_f32_e64 s13, v33, v20
    dd 0xd411000e, 0x02022923    ; 019dc: v_cmp_lt_f32_e64 s14, v35, v20
    dd 0xd411000f, 0x02022926    ; 019e4: v_cmp_lt_f32_e64 s15, v38, v20
    dd 0xd4110010, 0x02022b21    ; 019ec: v_cmp_lt_f32_e64 s16, v33, v21
    dd 0xd4110011, 0x02022b23    ; 019f4: v_cmp_lt_f32_e64 s17, v35, v21
    dd 0xd4110012, 0x02022b26    ; 019fc: v_cmp_lt_f32_e64 s18, v38, v21
    dd 0xd4110013, 0x02022d21    ; 01a04: v_cmp_lt_f32_e64 s19, v33, v22
    dd 0xd4110014, 0x02022d23    ; 01a0c: v_cmp_lt_f32_e64 s20, v35, v22
    dd 0xd4110015, 0x02022d26    ; 01a14: v_cmp_lt_f32_e64 s21, v38, v22
    dd 0xd4110016, 0x02023321    ; 01a1c: v_cmp_lt_f32_e64 s22, v33, v25
    dd 0xd4110017, 0x02023323    ; 01a24: v_cmp_lt_f32_e64 s23, v35, v25
    dd 0xd4110018, 0x02023326    ; 01a2c: v_cmp_lt_f32_e64 s24, v38, v25
    dd 0xd4110019, 0x02023521    ; 01a34: v_cmp_lt_f32_e64 s25, v33, v26
    dd 0xd411001a, 0x02023523    ; 01a3c: v_cmp_lt_f32_e64 s26, v35, v26
    dd 0xd411001b, 0x02023526    ; 01a44: v_cmp_lt_f32_e64 s27, v38, v26
    dd 0xd411001c, 0x02023721    ; 01a4c: v_cmp_lt_f32_e64 s28, v33, v27
    dd 0xd411001d, 0x02023723    ; 01a54: v_cmp_lt_f32_e64 s29, v35, v27
    dd 0xd411001e, 0x02023726    ; 01a5c: v_cmp_lt_f32_e64 s30, v38, v27
    dd 0xd411001f, 0x02023921    ; 01a64: v_cmp_lt_f32_e64 s31, v33, v28
    dd 0xd4110021, 0x02023923    ; 01a6c: v_cmp_lt_f32_e64 s33, v35, v28
    dd 0xd4110022, 0x02023926    ; 01a74: v_cmp_lt_f32_e64 s34, v38, v28
    dd 0xd4110023, 0x02023b21    ; 01a7c: v_cmp_lt_f32_e64 s35, v33, v29
    dd 0xd4110024, 0x02023b23    ; 01a84: v_cmp_lt_f32_e64 s36, v35, v29
    dd 0xd4110025, 0x02023b26    ; 01a8c: v_cmp_lt_f32_e64 s37, v38, v29
    dd 0xd4110026, 0x02023d21    ; 01a94: v_cmp_lt_f32_e64 s38, v33, v30
    dd 0xd4110027, 0x02023d23    ; 01a9c: v_cmp_lt_f32_e64 s39, v35, v30
    dd 0xd4110028, 0x02023d26    ; 01aa4: v_cmp_lt_f32_e64 s40, v38, v30
    dd 0xd501000f, 0x01a90280    ; 01aac: v_cndmask_b32_e64 v15, 0, 1, vcc_lo
    dd 0xd5010012, 0x00010280    ; 01ab4: v_cndmask_b32_e64 v18, 0, 1, s0
    dd 0xd5010013, 0x00190280    ; 01abc: v_cndmask_b32_e64 v19, 0, 1, s6
    dd 0xd5010014, 0x00290280    ; 01ac4: v_cndmask_b32_e64 v20, 0, 1, s10
    dd 0xd5010015, 0x002d0280    ; 01acc: v_cndmask_b32_e64 v21, 0, 1, s11
    dd 0xd5010016, 0x00310280    ; 01ad4: v_cndmask_b32_e64 v22, 0, 1, s12
    dd 0xd5010019, 0x00410280    ; 01adc: v_cndmask_b32_e64 v25, 0, 1, s16
    dd 0xd501001a, 0x00450280    ; 01ae4: v_cndmask_b32_e64 v26, 0, 1, s17
    dd 0xd501001b, 0x00490280    ; 01aec: v_cndmask_b32_e64 v27, 0, 1, s18
    dd 0xd501001c, 0x00590280    ; 01af4: v_cndmask_b32_e64 v28, 0, 1, s22
    dd 0xd501001d, 0x005d0280    ; 01afc: v_cndmask_b32_e64 v29, 0, 1, s23
    dd 0xd501001e, 0x00610280    ; 01b04: v_cndmask_b32_e64 v30, 0, 1, s24
    dd 0xd501001f, 0x00710280    ; 01b0c: v_cndmask_b32_e64 v31, 0, 1, s28
    dd 0xd5010020, 0x00750280    ; 01b14: v_cndmask_b32_e64 v32, 0, 1, s29
    dd 0xd5010021, 0x00790280    ; 01b1c: v_cndmask_b32_e64 v33, 0, 1, s30
    dd 0xd5010022, 0x008d0280    ; 01b24: v_cndmask_b32_e64 v34, 0, 1, s35
    dd 0xd5010023, 0x00910280    ; 01b2c: v_cndmask_b32_e64 v35, 0, 1, s36
    dd 0xd5010024, 0x00950280    ; 01b34: v_cndmask_b32_e64 v36, 0, 1, s37
    dd 0xd5207c0a, 0x001e1f0a    ; 01b3c: v_add_co_ci_u32_e64 v10, null, v10, v15, s7
    dd 0xd5207c0c, 0x0022250c    ; 01b44: v_add_co_ci_u32_e64 v12, null, v12, v18, s8
    dd 0xd5207c0d, 0x0026270d    ; 01b4c: v_add_co_ci_u32_e64 v13, null, v13, v19, s9
    dd 0xbf870193    ; 01b54: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd5207c0a, 0x0036290a    ; 01b58: v_add_co_ci_u32_e64 v10, null, v10, v20, s13
    dd 0xd5207c0c, 0x003a2b0c    ; 01b60: v_add_co_ci_u32_e64 v12, null, v12, v21, s14
    dd 0xbf870193    ; 01b68: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd5207c0d, 0x003e2d0d    ; 01b6c: v_add_co_ci_u32_e64 v13, null, v13, v22, s15
    dd 0xd5207c0a, 0x004e330a    ; 01b74: v_add_co_ci_u32_e64 v10, null, v10, v25, s19
    dd 0xbf870193    ; 01b7c: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd5207c0c, 0x0052350c    ; 01b80: v_add_co_ci_u32_e64 v12, null, v12, v26, s20
    dd 0xd5207c0d, 0x0056370d    ; 01b88: v_add_co_ci_u32_e64 v13, null, v13, v27, s21
    dd 0xbf870193    ; 01b90: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd5207c0a, 0x0066390a    ; 01b94: v_add_co_ci_u32_e64 v10, null, v10, v28, s25
    dd 0xd5207c0c, 0x006a3b0c    ; 01b9c: v_add_co_ci_u32_e64 v12, null, v12, v29, s26
    dd 0xbf870193    ; 01ba4: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd5207c0d, 0x006e3d0d    ; 01ba8: v_add_co_ci_u32_e64 v13, null, v13, v30, s27
    dd 0xd5207c0a, 0x007e3f0a    ; 01bb0: v_add_co_ci_u32_e64 v10, null, v10, v31, s31
    dd 0xbf870193    ; 01bb8: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd5207c0c, 0x0086410c    ; 01bbc: v_add_co_ci_u32_e64 v12, null, v12, v32, s33
    dd 0xd5207c0d, 0x008a430d    ; 01bc4: v_add_co_ci_u32_e64 v13, null, v13, v33, s34
    dd 0xbf870193    ; 01bcc: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd5207c0a, 0x009a450a    ; 01bd0: v_add_co_ci_u32_e64 v10, null, v10, v34, s38
    dd 0xd5207c0c, 0x009e470c    ; 01bd8: v_add_co_ci_u32_e64 v12, null, v12, v35, s39
    dd 0xbf870003    ; 01be0: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd5207c0d, 0x00a2490d    ; 01be4: v_add_co_ci_u32_e64 v13, null, v13, v36, s40
    dd 0x7e1e02fa, 0xff016802    ; 01bec: v_mov_b32_dpp v15, v2 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0x7e2402fa, 0xff016810    ; 01bf4: v_mov_b32_dpp v18, v16 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0x7e2602fa, 0xff016811    ; 01bfc: v_mov_b32_dpp v19, v17 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0x7e2802fa, 0xff016902    ; 01c04: v_mov_b32_dpp v20, v2 row_xmask:9 row_mask:0xf bank_mask:0xf
    dd 0x7e2a02fa, 0xff016910    ; 01c0c: v_mov_b32_dpp v21, v16 row_xmask:9 row_mask:0xf bank_mask:0xf
    dd 0x7e2c02fa, 0xff016911    ; 01c14: v_mov_b32_dpp v22, v17 row_xmask:9 row_mask:0xf bank_mask:0xf
    dd 0x7e3202fa, 0xff016a02    ; 01c1c: v_mov_b32_dpp v25, v2 row_xmask:10 row_mask:0xf bank_mask:0xf
    dd 0x7e3402fa, 0xff016a10    ; 01c24: v_mov_b32_dpp v26, v16 row_xmask:10 row_mask:0xf bank_mask:0xf
    dd 0x7e3602fa, 0xff016a11    ; 01c2c: v_mov_b32_dpp v27, v17 row_xmask:10 row_mask:0xf bank_mask:0xf
    dd 0x7e3802fa, 0xff016b02    ; 01c34: v_mov_b32_dpp v28, v2 row_xmask:11 row_mask:0xf bank_mask:0xf
    dd 0x7e3a02fa, 0xff016b10    ; 01c3c: v_mov_b32_dpp v29, v16 row_xmask:11 row_mask:0xf bank_mask:0xf
    dd 0x7e3c02fa, 0xff016b11    ; 01c44: v_mov_b32_dpp v30, v17 row_xmask:11 row_mask:0xf bank_mask:0xf
    dd 0x7c221f09    ; 01c4c: v_cmp_lt_f32_e32 vcc_lo, v9, v15
    dd 0xd4110000, 0x02021f17    ; 01c50: v_cmp_lt_f32_e64 s0, v23, v15
    dd 0xd4110006, 0x02021f18    ; 01c58: v_cmp_lt_f32_e64 s6, v24, v15
    dd 0xd4110007, 0x02022509    ; 01c60: v_cmp_lt_f32_e64 s7, v9, v18
    dd 0xd4110008, 0x02022517    ; 01c68: v_cmp_lt_f32_e64 s8, v23, v18
    dd 0xd4110009, 0x02022518    ; 01c70: v_cmp_lt_f32_e64 s9, v24, v18
    dd 0xd411000a, 0x02022709    ; 01c78: v_cmp_lt_f32_e64 s10, v9, v19
    dd 0xd411000b, 0x02022717    ; 01c80: v_cmp_lt_f32_e64 s11, v23, v19
    dd 0xd411000c, 0x02022718    ; 01c88: v_cmp_lt_f32_e64 s12, v24, v19
    dd 0xd411000d, 0x02022909    ; 01c90: v_cmp_lt_f32_e64 s13, v9, v20
    dd 0xd411000e, 0x02022917    ; 01c98: v_cmp_lt_f32_e64 s14, v23, v20
    dd 0xd411000f, 0x02022918    ; 01ca0: v_cmp_lt_f32_e64 s15, v24, v20
    dd 0xd4110010, 0x02022b09    ; 01ca8: v_cmp_lt_f32_e64 s16, v9, v21
    dd 0xd4110011, 0x02022b17    ; 01cb0: v_cmp_lt_f32_e64 s17, v23, v21
    dd 0xd4110012, 0x02022b18    ; 01cb8: v_cmp_lt_f32_e64 s18, v24, v21
    dd 0xd4110013, 0x02022d09    ; 01cc0: v_cmp_lt_f32_e64 s19, v9, v22
    dd 0xd4110014, 0x02022d17    ; 01cc8: v_cmp_lt_f32_e64 s20, v23, v22
    dd 0xd4110015, 0x02022d18    ; 01cd0: v_cmp_lt_f32_e64 s21, v24, v22
    dd 0xd4110016, 0x02023309    ; 01cd8: v_cmp_lt_f32_e64 s22, v9, v25
    dd 0xd4110017, 0x02023317    ; 01ce0: v_cmp_lt_f32_e64 s23, v23, v25
    dd 0xd4110018, 0x02023318    ; 01ce8: v_cmp_lt_f32_e64 s24, v24, v25
    dd 0xd4110019, 0x02023509    ; 01cf0: v_cmp_lt_f32_e64 s25, v9, v26
    dd 0xd411001a, 0x02023517    ; 01cf8: v_cmp_lt_f32_e64 s26, v23, v26
    dd 0xd411001b, 0x02023518    ; 01d00: v_cmp_lt_f32_e64 s27, v24, v26
    dd 0xd411001c, 0x02023709    ; 01d08: v_cmp_lt_f32_e64 s28, v9, v27
    dd 0xd411001d, 0x02023717    ; 01d10: v_cmp_lt_f32_e64 s29, v23, v27
    dd 0xd411001e, 0x02023718    ; 01d18: v_cmp_lt_f32_e64 s30, v24, v27
    dd 0xd411001f, 0x02023909    ; 01d20: v_cmp_lt_f32_e64 s31, v9, v28
    dd 0xd4110021, 0x02023917    ; 01d28: v_cmp_lt_f32_e64 s33, v23, v28
    dd 0xd4110022, 0x02023918    ; 01d30: v_cmp_lt_f32_e64 s34, v24, v28
    dd 0xd4110023, 0x02023b09    ; 01d38: v_cmp_lt_f32_e64 s35, v9, v29
    dd 0xd4110024, 0x02023b17    ; 01d40: v_cmp_lt_f32_e64 s36, v23, v29
    dd 0xd4110025, 0x02023b18    ; 01d48: v_cmp_lt_f32_e64 s37, v24, v29
    dd 0xd4110026, 0x02023d09    ; 01d50: v_cmp_lt_f32_e64 s38, v9, v30
    dd 0xd4110027, 0x02023d17    ; 01d58: v_cmp_lt_f32_e64 s39, v23, v30
    dd 0xd4110028, 0x02023d18    ; 01d60: v_cmp_lt_f32_e64 s40, v24, v30
    dd 0xd501000f, 0x01a90280    ; 01d68: v_cndmask_b32_e64 v15, 0, 1, vcc_lo
    dd 0xd5010012, 0x00010280    ; 01d70: v_cndmask_b32_e64 v18, 0, 1, s0
    dd 0xd5010013, 0x00190280    ; 01d78: v_cndmask_b32_e64 v19, 0, 1, s6
    dd 0xd5010014, 0x00290280    ; 01d80: v_cndmask_b32_e64 v20, 0, 1, s10
    dd 0xd5010015, 0x002d0280    ; 01d88: v_cndmask_b32_e64 v21, 0, 1, s11
    dd 0xd5010016, 0x00310280    ; 01d90: v_cndmask_b32_e64 v22, 0, 1, s12
    dd 0xd5010019, 0x00410280    ; 01d98: v_cndmask_b32_e64 v25, 0, 1, s16
    dd 0xd501001a, 0x00450280    ; 01da0: v_cndmask_b32_e64 v26, 0, 1, s17
    dd 0xd501001b, 0x00490280    ; 01da8: v_cndmask_b32_e64 v27, 0, 1, s18
    dd 0xd501001c, 0x00590280    ; 01db0: v_cndmask_b32_e64 v28, 0, 1, s22
    dd 0xd501001d, 0x005d0280    ; 01db8: v_cndmask_b32_e64 v29, 0, 1, s23
    dd 0xd501001e, 0x00610280    ; 01dc0: v_cndmask_b32_e64 v30, 0, 1, s24
    dd 0xd501001f, 0x00710280    ; 01dc8: v_cndmask_b32_e64 v31, 0, 1, s28
    dd 0xd5010020, 0x00750280    ; 01dd0: v_cndmask_b32_e64 v32, 0, 1, s29
    dd 0xd5010021, 0x00790280    ; 01dd8: v_cndmask_b32_e64 v33, 0, 1, s30
    dd 0xd5010022, 0x008d0280    ; 01de0: v_cndmask_b32_e64 v34, 0, 1, s35
    dd 0xd5010023, 0x00910280    ; 01de8: v_cndmask_b32_e64 v35, 0, 1, s36
    dd 0xd5010024, 0x00950280    ; 01df0: v_cndmask_b32_e64 v36, 0, 1, s37
    dd 0xd5207c0a, 0x001e1f0a    ; 01df8: v_add_co_ci_u32_e64 v10, null, v10, v15, s7
    dd 0xd5207c0c, 0x0022250c    ; 01e00: v_add_co_ci_u32_e64 v12, null, v12, v18, s8
    dd 0xd5207c0d, 0x0026270d    ; 01e08: v_add_co_ci_u32_e64 v13, null, v13, v19, s9
    dd 0xbf870193    ; 01e10: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd5207c0a, 0x0036290a    ; 01e14: v_add_co_ci_u32_e64 v10, null, v10, v20, s13
    dd 0xd5207c0c, 0x003a2b0c    ; 01e1c: v_add_co_ci_u32_e64 v12, null, v12, v21, s14
    dd 0xbf870193    ; 01e24: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd5207c0d, 0x003e2d0d    ; 01e28: v_add_co_ci_u32_e64 v13, null, v13, v22, s15
    dd 0xd5207c0a, 0x004e330a    ; 01e30: v_add_co_ci_u32_e64 v10, null, v10, v25, s19
    dd 0xbf870193    ; 01e38: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd5207c0c, 0x0052350c    ; 01e3c: v_add_co_ci_u32_e64 v12, null, v12, v26, s20
    dd 0xd5207c0d, 0x0056370d    ; 01e44: v_add_co_ci_u32_e64 v13, null, v13, v27, s21
    dd 0xbf870193    ; 01e4c: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd5207c0a, 0x0066390a    ; 01e50: v_add_co_ci_u32_e64 v10, null, v10, v28, s25
    dd 0xd5207c0c, 0x006a3b0c    ; 01e58: v_add_co_ci_u32_e64 v12, null, v12, v29, s26
    dd 0xbf870193    ; 01e60: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd5207c0d, 0x006e3d0d    ; 01e64: v_add_co_ci_u32_e64 v13, null, v13, v30, s27
    dd 0xd5207c0a, 0x007e3f0a    ; 01e6c: v_add_co_ci_u32_e64 v10, null, v10, v31, s31
    dd 0xbf870193    ; 01e74: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd5207c0c, 0x0086410c    ; 01e78: v_add_co_ci_u32_e64 v12, null, v12, v32, s33
    dd 0xd5207c0d, 0x008a430d    ; 01e80: v_add_co_ci_u32_e64 v13, null, v13, v33, s34
    dd 0xbf870193    ; 01e88: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd5207c0a, 0x009a450a    ; 01e8c: v_add_co_ci_u32_e64 v10, null, v10, v34, s38
    dd 0xd5207c0c, 0x009e470c    ; 01e94: v_add_co_ci_u32_e64 v12, null, v12, v35, s39
    dd 0xbf870003    ; 01e9c: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd5207c0d, 0x00a2490d    ; 01ea0: v_add_co_ci_u32_e64 v13, null, v13, v36, s40
    dd 0x7e1e02fa, 0xff016c02    ; 01ea8: v_mov_b32_dpp v15, v2 row_xmask:12 row_mask:0xf bank_mask:0xf
    dd 0x7e2402fa, 0xff016c10    ; 01eb0: v_mov_b32_dpp v18, v16 row_xmask:12 row_mask:0xf bank_mask:0xf
    dd 0x7e2602fa, 0xff016c11    ; 01eb8: v_mov_b32_dpp v19, v17 row_xmask:12 row_mask:0xf bank_mask:0xf
    dd 0x7e2802fa, 0xff016d02    ; 01ec0: v_mov_b32_dpp v20, v2 row_xmask:13 row_mask:0xf bank_mask:0xf
    dd 0x7e2a02fa, 0xff016d10    ; 01ec8: v_mov_b32_dpp v21, v16 row_xmask:13 row_mask:0xf bank_mask:0xf
    dd 0x7e2c02fa, 0xff016d11    ; 01ed0: v_mov_b32_dpp v22, v17 row_xmask:13 row_mask:0xf bank_mask:0xf
    dd 0x7e3202fa, 0xff016e02    ; 01ed8: v_mov_b32_dpp v25, v2 row_xmask:14 row_mask:0xf bank_mask:0xf
    dd 0x7e3402fa, 0xff016e10    ; 01ee0: v_mov_b32_dpp v26, v16 row_xmask:14 row_mask:0xf bank_mask:0xf
    dd 0x7e3602fa, 0xff016e11    ; 01ee8: v_mov_b32_dpp v27, v17 row_xmask:14 row_mask:0xf bank_mask:0xf
    dd 0x7e3802fa, 0xff016f02    ; 01ef0: v_mov_b32_dpp v28, v2 row_xmask:15 row_mask:0xf bank_mask:0xf
    dd 0x7e3a02fa, 0xff016f10    ; 01ef8: v_mov_b32_dpp v29, v16 row_xmask:15 row_mask:0xf bank_mask:0xf
    dd 0x7e3c02fa, 0xff016f11    ; 01f00: v_mov_b32_dpp v30, v17 row_xmask:15 row_mask:0xf bank_mask:0xf
    dd 0x7c221f09    ; 01f08: v_cmp_lt_f32_e32 vcc_lo, v9, v15
    dd 0xd4110000, 0x02021f17    ; 01f0c: v_cmp_lt_f32_e64 s0, v23, v15
    dd 0xd4110006, 0x02021f18    ; 01f14: v_cmp_lt_f32_e64 s6, v24, v15
    dd 0xd4110007, 0x02022509    ; 01f1c: v_cmp_lt_f32_e64 s7, v9, v18
    dd 0xd4110008, 0x02022517    ; 01f24: v_cmp_lt_f32_e64 s8, v23, v18
    dd 0xd4110009, 0x02022518    ; 01f2c: v_cmp_lt_f32_e64 s9, v24, v18
    dd 0xd411000a, 0x02022709    ; 01f34: v_cmp_lt_f32_e64 s10, v9, v19
    dd 0xd411000b, 0x02022717    ; 01f3c: v_cmp_lt_f32_e64 s11, v23, v19
    dd 0xd411000c, 0x02022718    ; 01f44: v_cmp_lt_f32_e64 s12, v24, v19
    dd 0xd411000d, 0x02022909    ; 01f4c: v_cmp_lt_f32_e64 s13, v9, v20
    dd 0xd411000e, 0x02022917    ; 01f54: v_cmp_lt_f32_e64 s14, v23, v20
    dd 0xd411000f, 0x02022918    ; 01f5c: v_cmp_lt_f32_e64 s15, v24, v20
    dd 0xd4110010, 0x02022b09    ; 01f64: v_cmp_lt_f32_e64 s16, v9, v21
    dd 0xd4110011, 0x02022b17    ; 01f6c: v_cmp_lt_f32_e64 s17, v23, v21
    dd 0xd4110012, 0x02022b18    ; 01f74: v_cmp_lt_f32_e64 s18, v24, v21
    dd 0xd4110013, 0x02022d09    ; 01f7c: v_cmp_lt_f32_e64 s19, v9, v22
    dd 0xd4110014, 0x02022d17    ; 01f84: v_cmp_lt_f32_e64 s20, v23, v22
    dd 0xd4110015, 0x02022d18    ; 01f8c: v_cmp_lt_f32_e64 s21, v24, v22
    dd 0xd4110016, 0x02023309    ; 01f94: v_cmp_lt_f32_e64 s22, v9, v25
    dd 0xd4110017, 0x02023317    ; 01f9c: v_cmp_lt_f32_e64 s23, v23, v25
    dd 0xd4110018, 0x02023318    ; 01fa4: v_cmp_lt_f32_e64 s24, v24, v25
    dd 0xd4110019, 0x02023509    ; 01fac: v_cmp_lt_f32_e64 s25, v9, v26
    dd 0xd411001a, 0x02023517    ; 01fb4: v_cmp_lt_f32_e64 s26, v23, v26
    dd 0xd411001b, 0x02023518    ; 01fbc: v_cmp_lt_f32_e64 s27, v24, v26
    dd 0xd411001c, 0x02023709    ; 01fc4: v_cmp_lt_f32_e64 s28, v9, v27
    dd 0xd411001d, 0x02023717    ; 01fcc: v_cmp_lt_f32_e64 s29, v23, v27
    dd 0xd411001e, 0x02023718    ; 01fd4: v_cmp_lt_f32_e64 s30, v24, v27
    dd 0xd411001f, 0x02023909    ; 01fdc: v_cmp_lt_f32_e64 s31, v9, v28
    dd 0xd4110021, 0x02023917    ; 01fe4: v_cmp_lt_f32_e64 s33, v23, v28
    dd 0xd4110022, 0x02023918    ; 01fec: v_cmp_lt_f32_e64 s34, v24, v28
    dd 0xd4110023, 0x02023b09    ; 01ff4: v_cmp_lt_f32_e64 s35, v9, v29
    dd 0xd4110024, 0x02023b17    ; 01ffc: v_cmp_lt_f32_e64 s36, v23, v29
    dd 0xd4110025, 0x02023b18    ; 02004: v_cmp_lt_f32_e64 s37, v24, v29
    dd 0xd4110026, 0x02023d09    ; 0200c: v_cmp_lt_f32_e64 s38, v9, v30
    dd 0xd4110027, 0x02023d17    ; 02014: v_cmp_lt_f32_e64 s39, v23, v30
    dd 0xd4110028, 0x02023d18    ; 0201c: v_cmp_lt_f32_e64 s40, v24, v30
    dd 0xd5010009, 0x01a90280    ; 02024: v_cndmask_b32_e64 v9, 0, 1, vcc_lo
    dd 0xd501000f, 0x00010280    ; 0202c: v_cndmask_b32_e64 v15, 0, 1, s0
    dd 0xd5010012, 0x00190280    ; 02034: v_cndmask_b32_e64 v18, 0, 1, s6
    dd 0xd5010013, 0x00290280    ; 0203c: v_cndmask_b32_e64 v19, 0, 1, s10
    dd 0xd5010014, 0x002d0280    ; 02044: v_cndmask_b32_e64 v20, 0, 1, s11
    dd 0xd5010015, 0x00310280    ; 0204c: v_cndmask_b32_e64 v21, 0, 1, s12
    dd 0xd5010016, 0x00410280    ; 02054: v_cndmask_b32_e64 v22, 0, 1, s16
    dd 0xd5010017, 0x00450280    ; 0205c: v_cndmask_b32_e64 v23, 0, 1, s17
    dd 0xd5010018, 0x00490280    ; 02064: v_cndmask_b32_e64 v24, 0, 1, s18
    dd 0xd5010019, 0x00590280    ; 0206c: v_cndmask_b32_e64 v25, 0, 1, s22
    dd 0xd501001a, 0x005d0280    ; 02074: v_cndmask_b32_e64 v26, 0, 1, s23
    dd 0xd501001b, 0x00610280    ; 0207c: v_cndmask_b32_e64 v27, 0, 1, s24
    dd 0xd501001c, 0x00710280    ; 02084: v_cndmask_b32_e64 v28, 0, 1, s28
    dd 0xd501001d, 0x00750280    ; 0208c: v_cndmask_b32_e64 v29, 0, 1, s29
    dd 0xd501001e, 0x00790280    ; 02094: v_cndmask_b32_e64 v30, 0, 1, s30
    dd 0xd501001f, 0x008d0280    ; 0209c: v_cndmask_b32_e64 v31, 0, 1, s35
    dd 0xd5010020, 0x00910280    ; 020a4: v_cndmask_b32_e64 v32, 0, 1, s36
    dd 0xd5010021, 0x00950280    ; 020ac: v_cndmask_b32_e64 v33, 0, 1, s37
    dd 0xd5207c09, 0x001e130a    ; 020b4: v_add_co_ci_u32_e64 v9, null, v10, v9, s7
    dd 0xd5207c0a, 0x00221f0c    ; 020bc: v_add_co_ci_u32_e64 v10, null, v12, v15, s8
    dd 0xd5207c0c, 0x0026250d    ; 020c4: v_add_co_ci_u32_e64 v12, null, v13, v18, s9
    dd 0xbf870193    ; 020cc: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd5207c09, 0x00362709    ; 020d0: v_add_co_ci_u32_e64 v9, null, v9, v19, s13
    dd 0xd5207c0a, 0x003a290a    ; 020d8: v_add_co_ci_u32_e64 v10, null, v10, v20, s14
    dd 0xbf870193    ; 020e0: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd5207c0c, 0x003e2b0c    ; 020e4: v_add_co_ci_u32_e64 v12, null, v12, v21, s15
    dd 0xd5207c09, 0x004e2d09    ; 020ec: v_add_co_ci_u32_e64 v9, null, v9, v22, s19
    dd 0xbf870193    ; 020f4: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd5207c0a, 0x00522f0a    ; 020f8: v_add_co_ci_u32_e64 v10, null, v10, v23, s20
    dd 0xd5207c0c, 0x0056310c    ; 02100: v_add_co_ci_u32_e64 v12, null, v12, v24, s21
    dd 0xbf870193    ; 02108: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd5207c09, 0x00663309    ; 0210c: v_add_co_ci_u32_e64 v9, null, v9, v25, s25
    dd 0xd5207c0a, 0x006a350a    ; 02114: v_add_co_ci_u32_e64 v10, null, v10, v26, s26
    dd 0xbf870193    ; 0211c: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd5207c0c, 0x006e370c    ; 02120: v_add_co_ci_u32_e64 v12, null, v12, v27, s27
    dd 0xd5207c09, 0x007e3909    ; 02128: v_add_co_ci_u32_e64 v9, null, v9, v28, s31
    dd 0xbf870193    ; 02130: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd5207c0a, 0x00863b0a    ; 02134: v_add_co_ci_u32_e64 v10, null, v10, v29, s33
    dd 0xd5207c0c, 0x008a3d0c    ; 0213c: v_add_co_ci_u32_e64 v12, null, v12, v30, s34
    dd 0xbf870193    ; 02144: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd5207c09, 0x009a3f09    ; 02148: v_add_co_ci_u32_e64 v9, null, v9, v31, s38
    dd 0xd5207c0a, 0x009e410a    ; 02150: v_add_co_ci_u32_e64 v10, null, v10, v32, s39
    dd 0xbf870223    ; 02158: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0xd5207c0c, 0x00a2430c    ; 0215c: v_add_co_ci_u32_e64 v12, null, v12, v33, s40
    dd 0x4a1a00ff, 0x00000060    ; 02164: v_add_nc_u32_e32 v13, 0x60, v0
    dd 0x7c981286    ; 0216c: v_cmp_gt_u32_e32 vcc_lo, 6, v9
    dd 0xd60b0009, 0x04250d01    ; 02170: v_mad_u32_u24 v9, v1, 6, v9
    dd 0xd44c0000, 0x02021486    ; 02178: v_cmp_gt_u32_e64 s0, 6, v10
    dd 0xd60b000a, 0x04290d01    ; 02180: v_mad_u32_u24 v10, v1, 6, v10
    dd 0x4a1e00ff, 0x00000160    ; 02188: v_add_nc_u32_e32 v15, 0x160, v0
    dd 0xd44c0007, 0x02021886    ; 02190: v_cmp_gt_u32_e64 s7, 6, v12
    dd 0xd60b0012, 0x04310d01    ; 02198: v_mad_u32_u24 v18, v1, 6, v12
    dd 0x4a2600ff, 0x00000260    ; 021a0: v_add_nc_u32_e32 v19, 0x260, v0
    dd 0xd44c0006, 0x020200ff, 0x00000060    ; 021a8: v_cmp_gt_u32_e64 s6, 0x60, v0
    dd 0xcf24910d, 0x6a09010f, 0x0a000a09    ; 021b4: v_dual_cndmask_b32 v9, v13, v9, vcc_lo :: v_dual_cndmask_b32 v10, v15, v10, s0
    dd 0xbf870113    ; 021c0: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcf209110, 0x00000113, 0x1007120c    ; 021c4: v_dual_mov_b32 v12, v16 :: v_dual_cndmask_b32 v16, v19, v18, s7
    dd 0xcf211106, 0x00000084, 0x0900090d    ; 021d0: v_dual_mov_b32 v13, v6 :: v_dual_lshlrev_b32 v9, 4, v9
    dd 0xbf870003    ; 021dc: s_delay_alu instid0(VALU_DEP_3)
    dd 0xca220105, 0x0f0a1484    ; 021e0: v_dual_mov_b32 v15, v5 :: v_dual_lshlrev_b32 v10, 4, v10
    dd 0x9628ff3c, 0x00000180    ; 021e8: s_mul_i32 s40, s60, 0x180
    dd 0x7e0c0311    ; 021f0: v_mov_b32_e32 v6, v17
    dd 0xbf880f9f    ; 021f4: s_wait_alu depctr_va_vdst(0)
    dd 0xdb7c7400, 0x00000209    ; 021f8: ds_store_b128 v9, v[2:5] offset:29696
    dd 0xbf88ff83    ; 02200: s_wait_alu depctr_vm_vsrc(0)
    dd 0x30042084    ; 02204: v_lshlrev_b32_e32 v2, 4, v16
    dd 0xdb7c7400, 0x00000c0a    ; 02208: ds_store_b128 v10, v[12:15] offset:29696
    dd 0x9608ff42, 0x00000c00    ; 02210: s_mul_i32 s8, s66, 0xc00
    dd 0x7e120305    ; 02218: v_mov_b32_e32 v9, v5
    dd 0xbf880f9f    ; 0221c: s_wait_alu depctr_va_vdst(0)
    dd 0xdb7c7400, 0x00000602    ; 02220: ds_store_b128 v2, v[6:9] offset:29696
    dd 0xbfc60000    ; 02228: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 0222c: s_barrier_signal -1
    dd 0xbf94ffff    ; 02230: s_barrier_wait 0xffff
    dd 0xbe802006    ; 02234: s_and_saveexec_b32 s0, s6
    dd 0xbfa5001b    ; 02238: s_cbranch_execz 27
    dd 0xbe890029    ; 0223c: s_mov_b32 s9, s41
    dd 0x848a8228    ; 02240: s_lshl_b64 s[10:11], s[40:41], 2
    dd 0xb8490060    ; 02244: s_mulk_i32 s73, 0x60
    dd 0xbf88ff83    ; 02248: s_wait_alu depctr_vm_vsrc(0)
    dd 0x30040084    ; 0224c: v_lshlrev_b32_e32 v2, 4, v0
    dd 0xa98a0a32    ; 02250: s_add_nc_u64 s[10:11], s[50:51], s[10:11]
    dd 0xd6470006, 0x020a0049    ; 02254: v_add_lshl_u32 v6, s73, v0, 2
    dd 0x848c8208    ; 0225c: s_lshl_b64 s[12:13], s[8:9], 2
    dd 0xbf881f9f    ; 02260: s_wait_alu depctr_va_vdst(1)
    dd 0xdbfc7400, 0x02000002    ; 02264: ds_load_b128 v[2:5], v2 offset:29696
    dd 0xa98a0c0a    ; 0226c: s_add_nc_u64 s[10:11], s[10:11], s[12:13]
    dd 0x340e0c9f    ; 02270: v_ashrrev_i32_e32 v7, 31, v6
    dd 0xbf870091    ; 02274: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6520006, 0x00290506    ; 02278: v_lshl_add_u64 v[6:7], v[6:7], 2, s[10:11]
    dd 0x500c0cff, 0x00003000    ; 02280: v_add_nc_u64_e32 v[6:7], 0x3000, v[6:7]
    dd 0xbfc60000    ; 02288: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 0228c: s_wait_alu depctr_va_vdst(0)
    dd 0xbf880f9f    ; 02290: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x01080000, 0x00000006    ; 02294: global_store_b128 v[6:7], v[2:5], off scope:SCOPE_DEV
    dd 0xbfc50000    ; 022a0: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 022a4: s_wait_alu depctr_vm_vsrc(0)
    dd 0x8c7e007e    ; 022a8: s_or_b32 exec_lo, exec_lo, s0
    dd 0xbfc10000    ; 022ac: s_wait_storecnt 0x0
    dd 0xbe804ec1    ; 022b0: s_barrier_signal -1
    dd 0xd44a0000, 0x02020080    ; 022b4: v_cmp_eq_u32_e64 s0, 0, v0
    dd 0xbf94ffff    ; 022bc: s_barrier_wait 0xffff
    dd 0xbe872000    ; 022c0: s_and_saveexec_b32 s7, s0
    dd 0xbfa50013    ; 022c4: s_cbranch_execz 19
    dd 0xbf88ff83    ; 022c8: s_wait_alu depctr_vm_vsrc(0)
    dd 0xca1000ff, 0x02020042, 0x0004b400    ; 022cc: v_dual_mov_b32 v2, 0x4b400 :: v_dual_mov_b32 v3, s66
    dd 0x8109c143    ; 022d8: s_add_co_i32 s9, s67, -1
    dd 0xbf870009    ; 022dc: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x7e080209    ; 022e0: v_mov_b32_e32 v4, s9
    dd 0xbf880f9f    ; 022e4: s_wait_alu depctr_va_vdst(0)
    dd 0xee0fc034, 0x02190003, 0x00000403    ; 022e8: global_atomic_inc_u32 v3, v3, v4, s[52:53] offset:4 scale_offset th:TH_ATOMIC_RETURN scope:SCOPE_DEV
    dd 0xbfc00000    ; 022f4: s_wait_loadcnt 0x0
    dd 0x7c940609    ; 022f8: v_cmp_eq_u32_e32 vcc_lo, s9, v3
    dd 0xbf88ff83    ; 022fc: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd5010003, 0x01a90280    ; 02300: v_cndmask_b32_e64 v3, 0, 1, vcc_lo
    dd 0xbf880f9f    ; 02308: s_wait_alu depctr_va_vdst(0)
    dd 0xd8340000, 0x00000302    ; 0230c: ds_store_b32 v2, v3
    dd 0x8c7e077e    ; 02314: s_or_b32 exec_lo, exec_lo, s7
    dd 0xbfc60000    ; 02318: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 0231c: s_barrier_signal -1
    dd 0xbf88ff83    ; 02320: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e0402ff, 0x0004b400    ; 02324: v_mov_b32_e32 v2, 0x4b400
    dd 0xbf94ffff    ; 0232c: s_barrier_wait 0xffff
    dd 0xbf880f9f    ; 02330: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d80000, 0x02000002    ; 02334: ds_load_b32 v2, v2
    dd 0xbfc60000    ; 0233c: s_wait_dscnt 0x0
    dd 0x7c940480    ; 02340: v_cmp_eq_u32_e32 vcc_lo, 0, v2
    dd 0xbfa428fb    ; 02344: s_cbranch_vccnz 10491
    dd 0xee0ac07c, 0x00040000, 0x00000000    ; 02348: global_inv scope:SCOPE_SE
    dd 0xbfc00000    ; 02354: s_wait_loadcnt 0x0
    dd 0x16040298    ; 02358: v_mul_u32_u24_e32 v2, 24, v1
    dd 0x7e060280    ; 0235c: v_mov_b32_e32 v3, 0
    dd 0x160864ff, 0x00000081    ; 02360: v_mul_u32_u24_e32 v4, 0x81, v50
    dd 0x4a101681    ; 02368: v_add_nc_u32_e32 v8, 1, v11
    dd 0x848a8228    ; 0236c: s_lshl_b64 s[10:11], s[40:41], 2
    dd 0xbf88ff83    ; 02370: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd5010002, 0x00120480    ; 02374: v_cndmask_b32_e64 v2, 0, v2, s4
    dd 0xa9c60a32    ; 0237c: s_add_nc_u64 s[70:71], s[50:51], s[10:11]
    dd 0x32080888    ; 02380: v_lshrrev_b32_e32 v4, 8, v4
    dd 0x160a10ab    ; 02384: v_mul_u32_u24_e32 v5, 43, v8
    dd 0xd60b0006, 0x02ad5708    ; 02388: v_mad_u32_u24 v6, v8, 43, 43
    dd 0x30040482    ; 02390: v_lshlrev_b32_e32 v2, 2, v2
    dd 0x160e08ff, 0x0000005a    ; 02394: v_mul_u32_u24_e32 v7, 0x5a, v4
    dd 0xbf8704a3    ; 0239c: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf555088, 0x00050088, 0x05000604    ; 023a0: v_dual_lshrrev_b32 v4, 8, v5 :: v_dual_lshrrev_b32 v5, 8, v6
    dd 0xbe890029    ; 023ac: s_mov_b32 s9, s41
    dd 0x84888208    ; 023b0: s_lshl_b64 s[8:9], s[8:9], 2
    dd 0xbf870111    ; 023b4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x161208ff, 0x0000005a    ; 023b8: v_mul_u32_u24_e32 v9, 0x5a, v4
    dd 0xd60b000c, 0x0421ff05, 0x0000005a    ; 023c0: v_mad_u32_u24 v12, v5, 0x5a, v8
    dd 0xa9880846    ; 023cc: s_add_nc_u64 s[8:9], s[70:71], s[8:9]
    dd 0xbf8700a9    ; 023d0: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x50080408    ; 023d4: v_add_nc_u64_e32 v[4:5], s[8:9], v[2:3]
    dd 0xd6470002, 0x02121707    ; 023d8: v_add_lshl_u32 v2, v7, v11, 4
    dd 0x500c0504    ; 023e0: v_add_nc_u64_e32 v[6:7], v[4:5], v[2:3]
    dd 0xd6470002, 0x020a1109    ; 023e4: v_add_lshl_u32 v2, v9, v8, 2
    dd 0xbf870001    ; 023ec: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd652000a, 0x04110502    ; 023f0: v_lshl_add_u64 v[10:11], v[2:3], 2, v[4:5]
    dd 0xbf881f9f    ; 023f8: s_wait_alu depctr_va_vdst(1)
    dd 0xee05c07c, 0x00000006, 0x00300006    ; 023fc: global_load_b128 v[6:9], v[6:7], off offset:12288
    dd 0xd6460002, 0x0211050c    ; 02408: v_lshl_add_u32 v2, v12, 2, 4
    dd 0xbf880f9f    ; 02410: s_wait_alu depctr_va_vdst(0)
    dd 0xee05c07c, 0x0000000a, 0x0030000a    ; 02414: global_load_b128 v[10:13], v[10:11], off offset:12288
    dd 0xd6520002, 0x04110502    ; 02420: v_lshl_add_u64 v[2:3], v[2:3], 2, v[4:5]
    dd 0xbf880f9f    ; 02428: s_wait_alu depctr_va_vdst(0)
    dd 0xee05c07c, 0x00000002, 0x00300002    ; 0242c: global_load_b128 v[2:5], v[2:3], off offset:12288
    dd 0xbfc00002    ; 02438: s_wait_loadcnt 0x2
    dd 0x7e2402fa, 0xff016106    ; 0243c: v_mov_b32_dpp v18, v6 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0x7e2202fa, 0xff016206    ; 02444: v_mov_b32_dpp v17, v6 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0x7e2002fa, 0xff016306    ; 0244c: v_mov_b32_dpp v16, v6 row_xmask:3 row_mask:0xf bank_mask:0xf
    dd 0x7e1e02fa, 0xff016406    ; 02454: v_mov_b32_dpp v15, v6 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0x7e1c02fa, 0xff016506    ; 0245c: v_mov_b32_dpp v14, v6 row_xmask:5 row_mask:0xf bank_mask:0xf
    dd 0xbfc00001    ; 02464: s_wait_loadcnt 0x1
    dd 0x7e1a02fa, 0xff016606    ; 02468: v_mov_b32_dpp v13, v6 row_xmask:6 row_mask:0xf bank_mask:0xf
    dd 0x7e1202fa, 0xff016706    ; 02470: v_mov_b32_dpp v9, v6 row_xmask:7 row_mask:0xf bank_mask:0xf
    dd 0x7e5002fa, 0xff016806    ; 02478: v_mov_b32_dpp v40, v6 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0x7e4e02fa, 0xff016906    ; 02480: v_mov_b32_dpp v39, v6 row_xmask:9 row_mask:0xf bank_mask:0xf
    dd 0x7e4c02fa, 0xff016a06    ; 02488: v_mov_b32_dpp v38, v6 row_xmask:10 row_mask:0xf bank_mask:0xf
    dd 0x7e4a02fa, 0xff016b06    ; 02490: v_mov_b32_dpp v37, v6 row_xmask:11 row_mask:0xf bank_mask:0xf
    dd 0x7e4802fa, 0xff016c06    ; 02498: v_mov_b32_dpp v36, v6 row_xmask:12 row_mask:0xf bank_mask:0xf
    dd 0x7e4602fa, 0xff016d06    ; 024a0: v_mov_b32_dpp v35, v6 row_xmask:13 row_mask:0xf bank_mask:0xf
    dd 0x7e4402fa, 0xff016e06    ; 024a8: v_mov_b32_dpp v34, v6 row_xmask:14 row_mask:0xf bank_mask:0xf
    dd 0x7e4202fa, 0xff016f06    ; 024b0: v_mov_b32_dpp v33, v6 row_xmask:15 row_mask:0xf bank_mask:0xf
    dd 0x7e3e02fa, 0xff01610a    ; 024b8: v_mov_b32_dpp v31, v10 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbfc00000    ; 024c0: s_wait_loadcnt 0x0
    dd 0x7e4002fa, 0xff016102    ; 024c4: v_mov_b32_dpp v32, v2 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0x7e3a02fa, 0xff01620a    ; 024cc: v_mov_b32_dpp v29, v10 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0x7e3c02fa, 0xff016202    ; 024d4: v_mov_b32_dpp v30, v2 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0x7e3602fa, 0xff01630a    ; 024dc: v_mov_b32_dpp v27, v10 row_xmask:3 row_mask:0xf bank_mask:0xf
    dd 0x7e3802fa, 0xff016302    ; 024e4: v_mov_b32_dpp v28, v2 row_xmask:3 row_mask:0xf bank_mask:0xf
    dd 0x7e3202fa, 0xff01640a    ; 024ec: v_mov_b32_dpp v25, v10 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0x7e3402fa, 0xff016402    ; 024f4: v_mov_b32_dpp v26, v2 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0x7e2e02fa, 0xff01650a    ; 024fc: v_mov_b32_dpp v23, v10 row_xmask:5 row_mask:0xf bank_mask:0xf
    dd 0x7e3002fa, 0xff016502    ; 02504: v_mov_b32_dpp v24, v2 row_xmask:5 row_mask:0xf bank_mask:0xf
    dd 0x7e2a02fa, 0xff01660a    ; 0250c: v_mov_b32_dpp v21, v10 row_xmask:6 row_mask:0xf bank_mask:0xf
    dd 0x7e2c02fa, 0xff016602    ; 02514: v_mov_b32_dpp v22, v2 row_xmask:6 row_mask:0xf bank_mask:0xf
    dd 0x7e2602fa, 0xff01670a    ; 0251c: v_mov_b32_dpp v19, v10 row_xmask:7 row_mask:0xf bank_mask:0xf
    dd 0x7e2802fa, 0xff016702    ; 02524: v_mov_b32_dpp v20, v2 row_xmask:7 row_mask:0xf bank_mask:0xf
    dd 0x7e6c02fa, 0xff01680a    ; 0252c: v_mov_b32_dpp v54, v10 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0x7e6e02fa, 0xff016802    ; 02534: v_mov_b32_dpp v55, v2 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0x7e6802fa, 0xff01690a    ; 0253c: v_mov_b32_dpp v52, v10 row_xmask:9 row_mask:0xf bank_mask:0xf
    dd 0x7e6a02fa, 0xff016902    ; 02544: v_mov_b32_dpp v53, v2 row_xmask:9 row_mask:0xf bank_mask:0xf
    dd 0x7e6402fa, 0xff016a0a    ; 0254c: v_mov_b32_dpp v50, v10 row_xmask:10 row_mask:0xf bank_mask:0xf
    dd 0x7e6602fa, 0xff016a02    ; 02554: v_mov_b32_dpp v51, v2 row_xmask:10 row_mask:0xf bank_mask:0xf
    dd 0x7e6002fa, 0xff016b0a    ; 0255c: v_mov_b32_dpp v48, v10 row_xmask:11 row_mask:0xf bank_mask:0xf
    dd 0x7e6202fa, 0xff016b02    ; 02564: v_mov_b32_dpp v49, v2 row_xmask:11 row_mask:0xf bank_mask:0xf
    dd 0x7e5c02fa, 0xff016c0a    ; 0256c: v_mov_b32_dpp v46, v10 row_xmask:12 row_mask:0xf bank_mask:0xf
    dd 0x7e5e02fa, 0xff016c02    ; 02574: v_mov_b32_dpp v47, v2 row_xmask:12 row_mask:0xf bank_mask:0xf
    dd 0x7e5802fa, 0xff016d0a    ; 0257c: v_mov_b32_dpp v44, v10 row_xmask:13 row_mask:0xf bank_mask:0xf
    dd 0x7e5a02fa, 0xff016d02    ; 02584: v_mov_b32_dpp v45, v2 row_xmask:13 row_mask:0xf bank_mask:0xf
    dd 0x7e5402fa, 0xff016e0a    ; 0258c: v_mov_b32_dpp v42, v10 row_xmask:14 row_mask:0xf bank_mask:0xf
    dd 0x7e5602fa, 0xff016e02    ; 02594: v_mov_b32_dpp v43, v2 row_xmask:14 row_mask:0xf bank_mask:0xf
    dd 0x7e7002fa, 0xff016f0a    ; 0259c: v_mov_b32_dpp v56, v10 row_xmask:15 row_mask:0xf bank_mask:0xf
    dd 0x7e5202fa, 0xff016f02    ; 025a4: v_mov_b32_dpp v41, v2 row_xmask:15 row_mask:0xf bank_mask:0xf
    dd 0xbeb32004    ; 025ac: s_and_saveexec_b32 s51, s4
    dd 0xbfa502b5    ; 025b0: s_cbranch_execz 693
    dd 0x167202ff, 0x000000c4    ; 025b4: v_mul_u32_u24_e32 v57, 0xc4, v1
    dd 0x7c280d02    ; 025bc: v_cmp_gt_f32_e32 vcc_lo, v2, v6
    dd 0xd4140004, 0x02020d0a    ; 025c0: v_cmp_gt_f32_e64 s4, v10, v6
    dd 0xd4410007, 0x02020cc1    ; 025c8: v_cmp_lt_i32_e64 s7, -1, v6
    dd 0xd41d0008, 0x02020c80    ; 025d0: v_cmp_neq_f32_e64 s8, 0, v6
    dd 0xd5180005, 0x02010301    ; 025d8: v_lshlrev_b32_e64 v5, v1, 1
    dd 0xd501003a, 0x01a90280    ; 025e0: v_cndmask_b32_e64 v58, 0, 1, vcc_lo
    dd 0xd501003b, 0x00110280    ; 025e8: v_cndmask_b32_e64 v59, 0, 1, s4
    dd 0xd501003c, 0x001d8281    ; 025f0: v_cndmask_b32_e64 v60, 1, -1, s7
    dd 0xd60a0001, 0x04e5ff01, 0xffffff5c    ; 025f8: v_mad_i32_i24 v1, v1, 0xffffff5c, v57
    dd 0xbf870092    ; 02604: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a720d3c    ; 02608: v_add_nc_u32_e32 v57, v60, v6
    dd 0xd5010039, 0x002272ff, 0x80000001    ; 0260c: v_cndmask_b32_e64 v57, 0x80000001, v57, s8
    dd 0xbf870121    ; 02618: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xcf249139, 0x01060139, 0x3d02063c    ; 0261c: v_dual_cndmask_b32 v60, v57, v6, s1 :: v_dual_cndmask_b32 v61, v57, v6, s2
    dd 0xcf249139, 0x03060139, 0x3905063e    ; 02628: v_dual_cndmask_b32 v62, v57, v6, s3 :: v_dual_cndmask_b32 v57, v57, v6, s5
    dd 0x7c22253c    ; 02634: v_cmp_lt_f32_e32 vcc_lo, v60, v18
    dd 0xd4110004, 0x02023f3c    ; 02638: v_cmp_lt_f32_e64 s4, v60, v31
    dd 0xd4110007, 0x0202413c    ; 02640: v_cmp_lt_f32_e64 s7, v60, v32
    dd 0xd4110008, 0x0202233d    ; 02648: v_cmp_lt_f32_e64 s8, v61, v17
    dd 0xd4110009, 0x02023b3d    ; 02650: v_cmp_lt_f32_e64 s9, v61, v29
    dd 0xd411000a, 0x02023d3d    ; 02658: v_cmp_lt_f32_e64 s10, v61, v30
    dd 0xd411000b, 0x0202213d    ; 02660: v_cmp_lt_f32_e64 s11, v61, v16
    dd 0xd411000c, 0x0202373d    ; 02668: v_cmp_lt_f32_e64 s12, v61, v27
    dd 0xd411000d, 0x0202393d    ; 02670: v_cmp_lt_f32_e64 s13, v61, v28
    dd 0xd411000e, 0x02021f3e    ; 02678: v_cmp_lt_f32_e64 s14, v62, v15
    dd 0xd411000f, 0x0202333e    ; 02680: v_cmp_lt_f32_e64 s15, v62, v25
    dd 0xd4110010, 0x0202353e    ; 02688: v_cmp_lt_f32_e64 s16, v62, v26
    dd 0xd4110011, 0x02021d3e    ; 02690: v_cmp_lt_f32_e64 s17, v62, v14
    dd 0xd4110012, 0x02022f3e    ; 02698: v_cmp_lt_f32_e64 s18, v62, v23
    dd 0xd4110013, 0x0202313e    ; 026a0: v_cmp_lt_f32_e64 s19, v62, v24
    dd 0xd4110014, 0x02021b3e    ; 026a8: v_cmp_lt_f32_e64 s20, v62, v13
    dd 0xd4110015, 0x02022b3e    ; 026b0: v_cmp_lt_f32_e64 s21, v62, v21
    dd 0xd4110016, 0x02022d3e    ; 026b8: v_cmp_lt_f32_e64 s22, v62, v22
    dd 0xd4110017, 0x0202133e    ; 026c0: v_cmp_lt_f32_e64 s23, v62, v9
    dd 0xd4110018, 0x0202273e    ; 026c8: v_cmp_lt_f32_e64 s24, v62, v19
    dd 0xd4110019, 0x0202293e    ; 026d0: v_cmp_lt_f32_e64 s25, v62, v20
    dd 0xd411001a, 0x02025139    ; 026d8: v_cmp_lt_f32_e64 s26, v57, v40
    dd 0xd411001b, 0x02026d39    ; 026e0: v_cmp_lt_f32_e64 s27, v57, v54
    dd 0xd411001c, 0x02026f39    ; 026e8: v_cmp_lt_f32_e64 s28, v57, v55
    dd 0xd411001d, 0x02024f39    ; 026f0: v_cmp_lt_f32_e64 s29, v57, v39
    dd 0xd411001e, 0x02026939    ; 026f8: v_cmp_lt_f32_e64 s30, v57, v52
    dd 0xd411001f, 0x02026b39    ; 02700: v_cmp_lt_f32_e64 s31, v57, v53
    dd 0xd4110021, 0x02024d39    ; 02708: v_cmp_lt_f32_e64 s33, v57, v38
    dd 0xd4110022, 0x02026539    ; 02710: v_cmp_lt_f32_e64 s34, v57, v50
    dd 0xd4110023, 0x02026739    ; 02718: v_cmp_lt_f32_e64 s35, v57, v51
    dd 0xd4110024, 0x02024b39    ; 02720: v_cmp_lt_f32_e64 s36, v57, v37
    dd 0xd4110025, 0x02026139    ; 02728: v_cmp_lt_f32_e64 s37, v57, v48
    dd 0xd4110026, 0x02026339    ; 02730: v_cmp_lt_f32_e64 s38, v57, v49
    dd 0xd4110027, 0x02024939    ; 02738: v_cmp_lt_f32_e64 s39, v57, v36
    dd 0xd4110028, 0x02025d39    ; 02740: v_cmp_lt_f32_e64 s40, v57, v46
    dd 0xd4110029, 0x02025f39    ; 02748: v_cmp_lt_f32_e64 s41, v57, v47
    dd 0xd411002a, 0x02024739    ; 02750: v_cmp_lt_f32_e64 s42, v57, v35
    dd 0xd411002b, 0x02025939    ; 02758: v_cmp_lt_f32_e64 s43, v57, v44
    dd 0xd411002c, 0x02025b39    ; 02760: v_cmp_lt_f32_e64 s44, v57, v45
    dd 0xd411002d, 0x02024539    ; 02768: v_cmp_lt_f32_e64 s45, v57, v34
    dd 0xd411002e, 0x02025539    ; 02770: v_cmp_lt_f32_e64 s46, v57, v42
    dd 0xd411002f, 0x02025739    ; 02778: v_cmp_lt_f32_e64 s47, v57, v43
    dd 0xd4110030, 0x02024339    ; 02780: v_cmp_lt_f32_e64 s48, v57, v33
    dd 0xd4110031, 0x02027139    ; 02788: v_cmp_lt_f32_e64 s49, v57, v56
    dd 0xd4110032, 0x02025339    ; 02790: v_cmp_lt_f32_e64 s50, v57, v41
    dd 0xd5207c39, 0x01aa773a    ; 02798: v_add_co_ci_u32_e64 v57, null, v58, v59, vcc_lo
    dd 0xd501003a, 0x00110280    ; 027a0: v_cndmask_b32_e64 v58, 0, 1, s4
    dd 0xd501003b, 0x00210280    ; 027a8: v_cndmask_b32_e64 v59, 0, 1, s8
    dd 0xd501003c, 0x00290280    ; 027b0: v_cndmask_b32_e64 v60, 0, 1, s10
    dd 0xd501003d, 0x00310280    ; 027b8: v_cndmask_b32_e64 v61, 0, 1, s12
    dd 0xd501003e, 0x00390280    ; 027c0: v_cndmask_b32_e64 v62, 0, 1, s14
    dd 0xd501003f, 0x00410280    ; 027c8: v_cndmask_b32_e64 v63, 0, 1, s16
    dd 0xd5010040, 0x00490280    ; 027d0: v_cndmask_b32_e64 v64, 0, 1, s18
    dd 0xd5010041, 0x00510280    ; 027d8: v_cndmask_b32_e64 v65, 0, 1, s20
    dd 0xd5010042, 0x00590280    ; 027e0: v_cndmask_b32_e64 v66, 0, 1, s22
    dd 0xd5010043, 0x00610280    ; 027e8: v_cndmask_b32_e64 v67, 0, 1, s24
    dd 0xd5010044, 0x00690280    ; 027f0: v_cndmask_b32_e64 v68, 0, 1, s26
    dd 0xd5010045, 0x00710280    ; 027f8: v_cndmask_b32_e64 v69, 0, 1, s28
    dd 0xd5010046, 0x00790280    ; 02800: v_cndmask_b32_e64 v70, 0, 1, s30
    dd 0xd5010047, 0x00850280    ; 02808: v_cndmask_b32_e64 v71, 0, 1, s33
    dd 0xd5010048, 0x008d0280    ; 02810: v_cndmask_b32_e64 v72, 0, 1, s35
    dd 0xd5010049, 0x00950280    ; 02818: v_cndmask_b32_e64 v73, 0, 1, s37
    dd 0xd501004a, 0x009d0280    ; 02820: v_cndmask_b32_e64 v74, 0, 1, s39
    dd 0xd501004b, 0x00a50280    ; 02828: v_cndmask_b32_e64 v75, 0, 1, s41
    dd 0xd501004c, 0x00ad0280    ; 02830: v_cndmask_b32_e64 v76, 0, 1, s43
    dd 0xd501004d, 0x00b50280    ; 02838: v_cndmask_b32_e64 v77, 0, 1, s45
    dd 0xd501004e, 0x00bd0280    ; 02840: v_cndmask_b32_e64 v78, 0, 1, s47
    dd 0xd501004f, 0x00c50280    ; 02848: v_cndmask_b32_e64 v79, 0, 1, s49
    dd 0xd5207c39, 0x001e7539    ; 02850: v_add_co_ci_u32_e64 v57, null, v57, v58, s7
    dd 0xbf870091    ; 02858: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c39, 0x00267739    ; 0285c: v_add_co_ci_u32_e64 v57, null, v57, v59, s9
    dd 0xd5207c39, 0x002e7939    ; 02864: v_add_co_ci_u32_e64 v57, null, v57, v60, s11
    dd 0xbf870091    ; 0286c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c39, 0x00367b39    ; 02870: v_add_co_ci_u32_e64 v57, null, v57, v61, s13
    dd 0xd5207c39, 0x003e7d39    ; 02878: v_add_co_ci_u32_e64 v57, null, v57, v62, s15
    dd 0xbf870091    ; 02880: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c39, 0x00467f39    ; 02884: v_add_co_ci_u32_e64 v57, null, v57, v63, s17
    dd 0xd5207c39, 0x004e8139    ; 0288c: v_add_co_ci_u32_e64 v57, null, v57, v64, s19
    dd 0xbf870091    ; 02894: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c39, 0x00568339    ; 02898: v_add_co_ci_u32_e64 v57, null, v57, v65, s21
    dd 0xd5207c39, 0x005e8539    ; 028a0: v_add_co_ci_u32_e64 v57, null, v57, v66, s23
    dd 0xbf870091    ; 028a8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c39, 0x00668739    ; 028ac: v_add_co_ci_u32_e64 v57, null, v57, v67, s25
    dd 0xd5207c39, 0x006e8939    ; 028b4: v_add_co_ci_u32_e64 v57, null, v57, v68, s27
    dd 0xbf870091    ; 028bc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c39, 0x00768b39    ; 028c0: v_add_co_ci_u32_e64 v57, null, v57, v69, s29
    dd 0xd5207c39, 0x007e8d39    ; 028c8: v_add_co_ci_u32_e64 v57, null, v57, v70, s31
    dd 0xbf870091    ; 028d0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c39, 0x008a8f39    ; 028d4: v_add_co_ci_u32_e64 v57, null, v57, v71, s34
    dd 0xd5207c39, 0x00929139    ; 028dc: v_add_co_ci_u32_e64 v57, null, v57, v72, s36
    dd 0xbf870091    ; 028e4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c39, 0x009a9339    ; 028e8: v_add_co_ci_u32_e64 v57, null, v57, v73, s38
    dd 0xd5207c39, 0x00a29539    ; 028f0: v_add_co_ci_u32_e64 v57, null, v57, v74, s40
    dd 0xbf870091    ; 028f8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c39, 0x00aa9739    ; 028fc: v_add_co_ci_u32_e64 v57, null, v57, v75, s42
    dd 0xd5207c39, 0x00b29939    ; 02904: v_add_co_ci_u32_e64 v57, null, v57, v76, s44
    dd 0xbf870091    ; 0290c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c39, 0x00ba9b39    ; 02910: v_add_co_ci_u32_e64 v57, null, v57, v77, s46
    dd 0xd5207c39, 0x00c29d39    ; 02918: v_add_co_ci_u32_e64 v57, null, v57, v78, s48
    dd 0xbf870001    ; 02920: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd5207c39, 0x00ca9f39    ; 02924: v_add_co_ci_u32_e64 v57, null, v57, v79, s50
    dd 0xbe84007e    ; 0292c: s_mov_b32 s4, exec_lo
    dd 0x7d987286    ; 02930: v_cmpx_gt_u32_e32 6, v57
    dd 0xbfa50008    ; 02934: s_cbranch_execz 8
    dd 0x30741082    ; 02938: v_lshlrev_b32_e32 v58, 2, v8
    dd 0xd6460039, 0x04050539    ; 0293c: v_lshl_add_u32 v57, v57, 2, v1
    dd 0xbf880f9f    ; 02944: s_wait_alu depctr_va_vdst(0)
    dd 0xd83cacaa, 0x00080739    ; 02948: ds_store_2addr_stride64_b32 v57, v7, v8 offset0:170 offset1:172
    dd 0xd8286200, 0x0000053a    ; 02950: ds_or_b32 v58, v5 offset:25088
    dd 0x8c7e047e    ; 02958: s_or_b32 exec_lo, exec_lo, s4
    dd 0x7c2c1506    ; 0295c: v_cmp_ge_f32_e32 vcc_lo, v6, v10
    dd 0xd4140004, 0x02021502    ; 02960: v_cmp_gt_f32_e64 s4, v2, v10
    dd 0xd4410007, 0x020214c1    ; 02968: v_cmp_lt_i32_e64 s7, -1, v10
    dd 0xd4410008, 0x020204c1    ; 02970: v_cmp_lt_i32_e64 s8, -1, v2
    dd 0xd41d0009, 0x02020480    ; 02978: v_cmp_neq_f32_e64 s9, 0, v2
    dd 0xd41d000a, 0x02021480    ; 02980: v_cmp_neq_f32_e64 s10, 0, v10
    dd 0xbf88ff83    ; 02988: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd5010039, 0x01a90280    ; 0298c: v_cndmask_b32_e64 v57, 0, 1, vcc_lo
    dd 0xd501003a, 0x00110280    ; 02994: v_cndmask_b32_e64 v58, 0, 1, s4
    dd 0xd5010007, 0x00218281    ; 0299c: v_cndmask_b32_e64 v7, 1, -1, s8
    dd 0xd5010008, 0x001d8281    ; 029a4: v_cndmask_b32_e64 v8, 1, -1, s7
    dd 0xbf870002    ; 029ac: s_delay_alu instid0(VALU_DEP_2)
    dd 0x4a0e0507    ; 029b0: v_add_nc_u32_e32 v7, v7, v2
    dd 0xbe8400ff, 0x80000001    ; 029b4: s_mov_b32 s4, 0x80000001
    dd 0xbf870481    ; 029bc: s_delay_alu instid0(VALU_DEP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf409108, 0x000a0004, 0x0809073b    ; 029c0: v_dual_add_nc_u32 v59, v8, v10 :: v_dual_cndmask_b32 v8, s4, v7, s9
    dd 0xbf870111    ; 029cc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd501003b, 0x002a76ff, 0x80000001    ; 029d0: v_cndmask_b32_e64 v59, 0x80000001, v59, s10
    dd 0xd5010007, 0x00160508    ; 029dc: v_cndmask_b32_e64 v7, v8, v2, s5
    dd 0xbf8701a2    ; 029e4: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xcf24913b, 0x010a013b, 0x3d020a3c    ; 029e8: v_dual_cndmask_b32 v60, v59, v10, s1 :: v_dual_cndmask_b32 v61, v59, v10, s2
    dd 0xcf24913b, 0x030a013b, 0x3b050a3e    ; 029f4: v_dual_cndmask_b32 v62, v59, v10, s3 :: v_dual_cndmask_b32 v59, v59, v10, s5
    dd 0x7c227107    ; 02a00: v_cmp_lt_f32_e32 vcc_lo, v7, v56
    dd 0xbf870003    ; 02a04: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd4110004, 0x0202253c    ; 02a08: v_cmp_lt_f32_e64 s4, v60, v18
    dd 0xd4110005, 0x02023f3c    ; 02a10: v_cmp_lt_f32_e64 s5, v60, v31
    dd 0xd4110007, 0x0202413c    ; 02a18: v_cmp_lt_f32_e64 s7, v60, v32
    dd 0xd4110008, 0x0202233d    ; 02a20: v_cmp_lt_f32_e64 s8, v61, v17
    dd 0xd4110009, 0x02023b3d    ; 02a28: v_cmp_lt_f32_e64 s9, v61, v29
    dd 0xd411000a, 0x02023d3d    ; 02a30: v_cmp_lt_f32_e64 s10, v61, v30
    dd 0xd411000b, 0x0202213d    ; 02a38: v_cmp_lt_f32_e64 s11, v61, v16
    dd 0xd411000c, 0x0202373d    ; 02a40: v_cmp_lt_f32_e64 s12, v61, v27
    dd 0xd411000d, 0x0202393d    ; 02a48: v_cmp_lt_f32_e64 s13, v61, v28
    dd 0xd411000e, 0x02021f3e    ; 02a50: v_cmp_lt_f32_e64 s14, v62, v15
    dd 0xd411000f, 0x0202333e    ; 02a58: v_cmp_lt_f32_e64 s15, v62, v25
    dd 0xd4110010, 0x0202353e    ; 02a60: v_cmp_lt_f32_e64 s16, v62, v26
    dd 0xd4110011, 0x02021d3e    ; 02a68: v_cmp_lt_f32_e64 s17, v62, v14
    dd 0xd4110012, 0x02022f3e    ; 02a70: v_cmp_lt_f32_e64 s18, v62, v23
    dd 0xd4110013, 0x0202313e    ; 02a78: v_cmp_lt_f32_e64 s19, v62, v24
    dd 0xd4110014, 0x02021b3e    ; 02a80: v_cmp_lt_f32_e64 s20, v62, v13
    dd 0xd4110015, 0x02022b3e    ; 02a88: v_cmp_lt_f32_e64 s21, v62, v21
    dd 0xd4110016, 0x02022d3e    ; 02a90: v_cmp_lt_f32_e64 s22, v62, v22
    dd 0xd4110017, 0x0202133e    ; 02a98: v_cmp_lt_f32_e64 s23, v62, v9
    dd 0xd4110018, 0x0202273e    ; 02aa0: v_cmp_lt_f32_e64 s24, v62, v19
    dd 0xd4110019, 0x0202293e    ; 02aa8: v_cmp_lt_f32_e64 s25, v62, v20
    dd 0xd411001a, 0x0202513b    ; 02ab0: v_cmp_lt_f32_e64 s26, v59, v40
    dd 0xd411001b, 0x02026d3b    ; 02ab8: v_cmp_lt_f32_e64 s27, v59, v54
    dd 0xd411001c, 0x02026f3b    ; 02ac0: v_cmp_lt_f32_e64 s28, v59, v55
    dd 0xd411001d, 0x02024f3b    ; 02ac8: v_cmp_lt_f32_e64 s29, v59, v39
    dd 0xd411001e, 0x0202693b    ; 02ad0: v_cmp_lt_f32_e64 s30, v59, v52
    dd 0xd411001f, 0x02026b3b    ; 02ad8: v_cmp_lt_f32_e64 s31, v59, v53
    dd 0xd4110021, 0x02024d3b    ; 02ae0: v_cmp_lt_f32_e64 s33, v59, v38
    dd 0xd4110022, 0x0202653b    ; 02ae8: v_cmp_lt_f32_e64 s34, v59, v50
    dd 0xd4110023, 0x0202673b    ; 02af0: v_cmp_lt_f32_e64 s35, v59, v51
    dd 0xd4110024, 0x02024b3b    ; 02af8: v_cmp_lt_f32_e64 s36, v59, v37
    dd 0xd4110025, 0x0202613b    ; 02b00: v_cmp_lt_f32_e64 s37, v59, v48
    dd 0xd4110026, 0x0202633b    ; 02b08: v_cmp_lt_f32_e64 s38, v59, v49
    dd 0xd4110027, 0x0202493b    ; 02b10: v_cmp_lt_f32_e64 s39, v59, v36
    dd 0xd4110028, 0x02025d3b    ; 02b18: v_cmp_lt_f32_e64 s40, v59, v46
    dd 0xd4110029, 0x02025f3b    ; 02b20: v_cmp_lt_f32_e64 s41, v59, v47
    dd 0xd411002a, 0x0202473b    ; 02b28: v_cmp_lt_f32_e64 s42, v59, v35
    dd 0xd411002b, 0x0202593b    ; 02b30: v_cmp_lt_f32_e64 s43, v59, v44
    dd 0xd411002c, 0x02025b3b    ; 02b38: v_cmp_lt_f32_e64 s44, v59, v45
    dd 0xd411002d, 0x0202453b    ; 02b40: v_cmp_lt_f32_e64 s45, v59, v34
    dd 0xd411002e, 0x0202553b    ; 02b48: v_cmp_lt_f32_e64 s46, v59, v42
    dd 0xd411002f, 0x0202573b    ; 02b50: v_cmp_lt_f32_e64 s47, v59, v43
    dd 0xd4110030, 0x0202433b    ; 02b58: v_cmp_lt_f32_e64 s48, v59, v33
    dd 0xd4110031, 0x0202713b    ; 02b60: v_cmp_lt_f32_e64 s49, v59, v56
    dd 0xd4110032, 0x0202533b    ; 02b68: v_cmp_lt_f32_e64 s50, v59, v41
    dd 0xd5207c38, 0x0012733a    ; 02b70: v_add_co_ci_u32_e64 v56, null, v58, v57, s4
    dd 0xd5010039, 0x00150280    ; 02b78: v_cndmask_b32_e64 v57, 0, 1, s5
    dd 0xd501003a, 0x00210280    ; 02b80: v_cndmask_b32_e64 v58, 0, 1, s8
    dd 0xd501003b, 0x00290280    ; 02b88: v_cndmask_b32_e64 v59, 0, 1, s10
    dd 0xd501003c, 0x00310280    ; 02b90: v_cndmask_b32_e64 v60, 0, 1, s12
    dd 0xd501003d, 0x00390280    ; 02b98: v_cndmask_b32_e64 v61, 0, 1, s14
    dd 0xd501003e, 0x00410280    ; 02ba0: v_cndmask_b32_e64 v62, 0, 1, s16
    dd 0xd501003f, 0x00490280    ; 02ba8: v_cndmask_b32_e64 v63, 0, 1, s18
    dd 0xd5010040, 0x00510280    ; 02bb0: v_cndmask_b32_e64 v64, 0, 1, s20
    dd 0xd5010041, 0x00590280    ; 02bb8: v_cndmask_b32_e64 v65, 0, 1, s22
    dd 0xd5010042, 0x00610280    ; 02bc0: v_cndmask_b32_e64 v66, 0, 1, s24
    dd 0xd5010043, 0x00690280    ; 02bc8: v_cndmask_b32_e64 v67, 0, 1, s26
    dd 0xd5010044, 0x00710280    ; 02bd0: v_cndmask_b32_e64 v68, 0, 1, s28
    dd 0xd5010045, 0x00790280    ; 02bd8: v_cndmask_b32_e64 v69, 0, 1, s30
    dd 0xd5010046, 0x00850280    ; 02be0: v_cndmask_b32_e64 v70, 0, 1, s33
    dd 0xd5010047, 0x008d0280    ; 02be8: v_cndmask_b32_e64 v71, 0, 1, s35
    dd 0xd5010048, 0x00950280    ; 02bf0: v_cndmask_b32_e64 v72, 0, 1, s37
    dd 0xd5010049, 0x009d0280    ; 02bf8: v_cndmask_b32_e64 v73, 0, 1, s39
    dd 0xd501004a, 0x00a50280    ; 02c00: v_cndmask_b32_e64 v74, 0, 1, s41
    dd 0xd501004b, 0x00ad0280    ; 02c08: v_cndmask_b32_e64 v75, 0, 1, s43
    dd 0xd501004c, 0x00b50280    ; 02c10: v_cndmask_b32_e64 v76, 0, 1, s45
    dd 0xd501004d, 0x00bd0280    ; 02c18: v_cndmask_b32_e64 v77, 0, 1, s47
    dd 0xd501004e, 0x00c50280    ; 02c20: v_cndmask_b32_e64 v78, 0, 1, s49
    dd 0xd5207c38, 0x001e7338    ; 02c28: v_add_co_ci_u32_e64 v56, null, v56, v57, s7
    dd 0xbf870091    ; 02c30: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c38, 0x00267538    ; 02c34: v_add_co_ci_u32_e64 v56, null, v56, v58, s9
    dd 0xd5207c38, 0x002e7738    ; 02c3c: v_add_co_ci_u32_e64 v56, null, v56, v59, s11
    dd 0xbf870091    ; 02c44: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c38, 0x00367938    ; 02c48: v_add_co_ci_u32_e64 v56, null, v56, v60, s13
    dd 0xd5207c38, 0x003e7b38    ; 02c50: v_add_co_ci_u32_e64 v56, null, v56, v61, s15
    dd 0xbf870091    ; 02c58: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c38, 0x00467d38    ; 02c5c: v_add_co_ci_u32_e64 v56, null, v56, v62, s17
    dd 0xd5207c38, 0x004e7f38    ; 02c64: v_add_co_ci_u32_e64 v56, null, v56, v63, s19
    dd 0xbf870091    ; 02c6c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c38, 0x00568138    ; 02c70: v_add_co_ci_u32_e64 v56, null, v56, v64, s21
    dd 0xd5207c38, 0x005e8338    ; 02c78: v_add_co_ci_u32_e64 v56, null, v56, v65, s23
    dd 0xbf870091    ; 02c80: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c38, 0x00668538    ; 02c84: v_add_co_ci_u32_e64 v56, null, v56, v66, s25
    dd 0xd5207c38, 0x006e8738    ; 02c8c: v_add_co_ci_u32_e64 v56, null, v56, v67, s27
    dd 0xbf870091    ; 02c94: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c38, 0x00768938    ; 02c98: v_add_co_ci_u32_e64 v56, null, v56, v68, s29
    dd 0xd5207c38, 0x007e8b38    ; 02ca0: v_add_co_ci_u32_e64 v56, null, v56, v69, s31
    dd 0xbf870091    ; 02ca8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c38, 0x008a8d38    ; 02cac: v_add_co_ci_u32_e64 v56, null, v56, v70, s34
    dd 0xd5207c38, 0x00928f38    ; 02cb4: v_add_co_ci_u32_e64 v56, null, v56, v71, s36
    dd 0xbf870091    ; 02cbc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c38, 0x009a9138    ; 02cc0: v_add_co_ci_u32_e64 v56, null, v56, v72, s38
    dd 0xd5207c38, 0x00a29338    ; 02cc8: v_add_co_ci_u32_e64 v56, null, v56, v73, s40
    dd 0xbf870091    ; 02cd0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c38, 0x00aa9538    ; 02cd4: v_add_co_ci_u32_e64 v56, null, v56, v74, s42
    dd 0xd5207c38, 0x00b29738    ; 02cdc: v_add_co_ci_u32_e64 v56, null, v56, v75, s44
    dd 0xbf870091    ; 02ce4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c38, 0x00ba9938    ; 02ce8: v_add_co_ci_u32_e64 v56, null, v56, v76, s46
    dd 0xd5207c38, 0x00c29b38    ; 02cf0: v_add_co_ci_u32_e64 v56, null, v56, v77, s48
    dd 0xbf870001    ; 02cf8: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd5207c38, 0x00ca9d38    ; 02cfc: v_add_co_ci_u32_e64 v56, null, v56, v78, s50
    dd 0xbe85007e    ; 02d04: s_mov_b32 s5, exec_lo
    dd 0x7d987086    ; 02d08: v_cmpx_gt_u32_e32 6, v56
    dd 0xbfa50008    ; 02d0c: s_cbranch_execz 8
    dd 0x30721882    ; 02d10: v_lshlrev_b32_e32 v57, 2, v12
    dd 0xd6460038, 0x04050538    ; 02d14: v_lshl_add_u32 v56, v56, 2, v1
    dd 0xbf880f9f    ; 02d1c: s_wait_alu depctr_va_vdst(0)
    dd 0xd83cacaa, 0x000c0b38    ; 02d20: ds_store_2addr_stride64_b32 v56, v11, v12 offset0:170 offset1:172
    dd 0xd8286200, 0x00000539    ; 02d28: ds_or_b32 v57, v5 offset:25088
    dd 0x8c7e057e    ; 02d30: s_or_b32 exec_lo, exec_lo, s5
    dd 0xd4160004, 0x02020506    ; 02d34: v_cmp_ge_f32_e64 s4, v6, v2
    dd 0xd4160005, 0x0202050a    ; 02d3c: v_cmp_ge_f32_e64 s5, v10, v2
    dd 0xcf249108, 0x01020108, 0x0a020206    ; 02d44: v_dual_cndmask_b32 v6, v8, v2, s1 :: v_dual_cndmask_b32 v10, v8, v2, s2
    dd 0xd5010002, 0x000e0508    ; 02d50: v_cndmask_b32_e64 v2, v8, v2, s3
    dd 0xd4110001, 0x02025107    ; 02d58: v_cmp_lt_f32_e64 s1, v7, v40
    dd 0xd4110002, 0x02026d07    ; 02d60: v_cmp_lt_f32_e64 s2, v7, v54
    dd 0xd4110003, 0x02026f07    ; 02d68: v_cmp_lt_f32_e64 s3, v7, v55
    dd 0xd4110007, 0x02024f07    ; 02d70: v_cmp_lt_f32_e64 s7, v7, v39
    dd 0xd4110008, 0x02026907    ; 02d78: v_cmp_lt_f32_e64 s8, v7, v52
    dd 0xd4110009, 0x02026b07    ; 02d80: v_cmp_lt_f32_e64 s9, v7, v53
    dd 0xd411000a, 0x02024d07    ; 02d88: v_cmp_lt_f32_e64 s10, v7, v38
    dd 0xd411000b, 0x02026507    ; 02d90: v_cmp_lt_f32_e64 s11, v7, v50
    dd 0xd411000c, 0x02026707    ; 02d98: v_cmp_lt_f32_e64 s12, v7, v51
    dd 0xd411000d, 0x02024b07    ; 02da0: v_cmp_lt_f32_e64 s13, v7, v37
    dd 0xd411000e, 0x02026107    ; 02da8: v_cmp_lt_f32_e64 s14, v7, v48
    dd 0xd411000f, 0x02026307    ; 02db0: v_cmp_lt_f32_e64 s15, v7, v49
    dd 0xd4110010, 0x02024907    ; 02db8: v_cmp_lt_f32_e64 s16, v7, v36
    dd 0xd4110011, 0x02025d07    ; 02dc0: v_cmp_lt_f32_e64 s17, v7, v46
    dd 0xd4110012, 0x02025f07    ; 02dc8: v_cmp_lt_f32_e64 s18, v7, v47
    dd 0xd4110013, 0x02024707    ; 02dd0: v_cmp_lt_f32_e64 s19, v7, v35
    dd 0xd4110014, 0x02025907    ; 02dd8: v_cmp_lt_f32_e64 s20, v7, v44
    dd 0xd4110015, 0x02025b07    ; 02de0: v_cmp_lt_f32_e64 s21, v7, v45
    dd 0xd4110016, 0x02024507    ; 02de8: v_cmp_lt_f32_e64 s22, v7, v34
    dd 0xd4110017, 0x02025507    ; 02df0: v_cmp_lt_f32_e64 s23, v7, v42
    dd 0xd4110018, 0x02025707    ; 02df8: v_cmp_lt_f32_e64 s24, v7, v43
    dd 0xd4110019, 0x02024307    ; 02e00: v_cmp_lt_f32_e64 s25, v7, v33
    dd 0xd5010008, 0x01a90280    ; 02e08: v_cndmask_b32_e64 v8, 0, 1, vcc_lo
    dd 0x7c225307    ; 02e10: v_cmp_lt_f32_e32 vcc_lo, v7, v41
    dd 0xd5010007, 0x00110280    ; 02e14: v_cndmask_b32_e64 v7, 0, 1, s4
    dd 0xbf88ff87    ; 02e1c: s_wait_alu depctr_vm_vsrc(1)
    dd 0xd501000b, 0x00150280    ; 02e20: v_cndmask_b32_e64 v11, 0, 1, s5
    dd 0xd4110004, 0x02022506    ; 02e28: v_cmp_lt_f32_e64 s4, v6, v18
    dd 0xd4110005, 0x02023f06    ; 02e30: v_cmp_lt_f32_e64 s5, v6, v31
    dd 0xd411001a, 0x02024106    ; 02e38: v_cmp_lt_f32_e64 s26, v6, v32
    dd 0xd411001b, 0x0202230a    ; 02e40: v_cmp_lt_f32_e64 s27, v10, v17
    dd 0xd411001c, 0x02023b0a    ; 02e48: v_cmp_lt_f32_e64 s28, v10, v29
    dd 0xd411001d, 0x02023d0a    ; 02e50: v_cmp_lt_f32_e64 s29, v10, v30
    dd 0xd411001e, 0x0202210a    ; 02e58: v_cmp_lt_f32_e64 s30, v10, v16
    dd 0xd411001f, 0x0202370a    ; 02e60: v_cmp_lt_f32_e64 s31, v10, v27
    dd 0xd4110021, 0x0202390a    ; 02e68: v_cmp_lt_f32_e64 s33, v10, v28
    dd 0xd4110022, 0x02021f02    ; 02e70: v_cmp_lt_f32_e64 s34, v2, v15
    dd 0xd4110023, 0x02023302    ; 02e78: v_cmp_lt_f32_e64 s35, v2, v25
    dd 0xd4110024, 0x02023502    ; 02e80: v_cmp_lt_f32_e64 s36, v2, v26
    dd 0xd4110025, 0x02021d02    ; 02e88: v_cmp_lt_f32_e64 s37, v2, v14
    dd 0xd4110026, 0x02022f02    ; 02e90: v_cmp_lt_f32_e64 s38, v2, v23
    dd 0xd4110027, 0x02023102    ; 02e98: v_cmp_lt_f32_e64 s39, v2, v24
    dd 0xd4110028, 0x02021b02    ; 02ea0: v_cmp_lt_f32_e64 s40, v2, v13
    dd 0xd4110029, 0x02022b02    ; 02ea8: v_cmp_lt_f32_e64 s41, v2, v21
    dd 0xd411002a, 0x02022d02    ; 02eb0: v_cmp_lt_f32_e64 s42, v2, v22
    dd 0xd411002b, 0x02021302    ; 02eb8: v_cmp_lt_f32_e64 s43, v2, v9
    dd 0xd411002c, 0x02022702    ; 02ec0: v_cmp_lt_f32_e64 s44, v2, v19
    dd 0xd411002d, 0x02022902    ; 02ec8: v_cmp_lt_f32_e64 s45, v2, v20
    dd 0xd5010002, 0x00050280    ; 02ed0: v_cndmask_b32_e64 v2, 0, 1, s1
    dd 0xd5010006, 0x000d0280    ; 02ed8: v_cndmask_b32_e64 v6, 0, 1, s3
    dd 0xd5010009, 0x00210280    ; 02ee0: v_cndmask_b32_e64 v9, 0, 1, s8
    dd 0xd501000a, 0x00290280    ; 02ee8: v_cndmask_b32_e64 v10, 0, 1, s10
    dd 0xd501000c, 0x00310280    ; 02ef0: v_cndmask_b32_e64 v12, 0, 1, s12
    dd 0xd501000d, 0x00390280    ; 02ef8: v_cndmask_b32_e64 v13, 0, 1, s14
    dd 0xd501000e, 0x00410280    ; 02f00: v_cndmask_b32_e64 v14, 0, 1, s16
    dd 0xd501000f, 0x00490280    ; 02f08: v_cndmask_b32_e64 v15, 0, 1, s18
    dd 0xd5010010, 0x00510280    ; 02f10: v_cndmask_b32_e64 v16, 0, 1, s20
    dd 0xd5010011, 0x00590280    ; 02f18: v_cndmask_b32_e64 v17, 0, 1, s22
    dd 0xd5010012, 0x00610280    ; 02f20: v_cndmask_b32_e64 v18, 0, 1, s24
    dd 0xd5207c07, 0x00121707    ; 02f28: v_add_co_ci_u32_e64 v7, null, v7, v11, s4
    dd 0xd501000b, 0x00150280    ; 02f30: v_cndmask_b32_e64 v11, 0, 1, s5
    dd 0xd5010013, 0x006d0280    ; 02f38: v_cndmask_b32_e64 v19, 0, 1, s27
    dd 0xd5010014, 0x00750280    ; 02f40: v_cndmask_b32_e64 v20, 0, 1, s29
    dd 0xd5010015, 0x007d0280    ; 02f48: v_cndmask_b32_e64 v21, 0, 1, s31
    dd 0xd5010016, 0x00890280    ; 02f50: v_cndmask_b32_e64 v22, 0, 1, s34
    dd 0xd5010017, 0x00910280    ; 02f58: v_cndmask_b32_e64 v23, 0, 1, s36
    dd 0xd5010018, 0x00990280    ; 02f60: v_cndmask_b32_e64 v24, 0, 1, s38
    dd 0xd5010019, 0x00a10280    ; 02f68: v_cndmask_b32_e64 v25, 0, 1, s40
    dd 0xd501001a, 0x00a90280    ; 02f70: v_cndmask_b32_e64 v26, 0, 1, s42
    dd 0xd501001b, 0x00b10280    ; 02f78: v_cndmask_b32_e64 v27, 0, 1, s44
    dd 0xd5207c07, 0x006a1707    ; 02f80: v_add_co_ci_u32_e64 v7, null, v7, v11, s26
    dd 0xbf870091    ; 02f88: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c07, 0x00722707    ; 02f8c: v_add_co_ci_u32_e64 v7, null, v7, v19, s28
    dd 0xd5207c07, 0x007a2907    ; 02f94: v_add_co_ci_u32_e64 v7, null, v7, v20, s30
    dd 0xbf870091    ; 02f9c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c07, 0x00862b07    ; 02fa0: v_add_co_ci_u32_e64 v7, null, v7, v21, s33
    dd 0xd5207c07, 0x008e2d07    ; 02fa8: v_add_co_ci_u32_e64 v7, null, v7, v22, s35
    dd 0xbf870091    ; 02fb0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c07, 0x00962f07    ; 02fb4: v_add_co_ci_u32_e64 v7, null, v7, v23, s37
    dd 0xd5207c07, 0x009e3107    ; 02fbc: v_add_co_ci_u32_e64 v7, null, v7, v24, s39
    dd 0xbf870091    ; 02fc4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c07, 0x00a63307    ; 02fc8: v_add_co_ci_u32_e64 v7, null, v7, v25, s41
    dd 0xd5207c07, 0x00ae3507    ; 02fd0: v_add_co_ci_u32_e64 v7, null, v7, v26, s43
    dd 0xbf870091    ; 02fd8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c07, 0x00b63707    ; 02fdc: v_add_co_ci_u32_e64 v7, null, v7, v27, s45
    dd 0xd5207c02, 0x000a0507    ; 02fe4: v_add_co_ci_u32_e64 v2, null, v7, v2, s2
    dd 0xbf870091    ; 02fec: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c02, 0x001e0d02    ; 02ff0: v_add_co_ci_u32_e64 v2, null, v2, v6, s7
    dd 0xd5207c02, 0x00261302    ; 02ff8: v_add_co_ci_u32_e64 v2, null, v2, v9, s9
    dd 0xbf870091    ; 03000: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c02, 0x002e1502    ; 03004: v_add_co_ci_u32_e64 v2, null, v2, v10, s11
    dd 0xd5207c02, 0x00361902    ; 0300c: v_add_co_ci_u32_e64 v2, null, v2, v12, s13
    dd 0xbf870091    ; 03014: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c02, 0x003e1b02    ; 03018: v_add_co_ci_u32_e64 v2, null, v2, v13, s15
    dd 0xd5207c02, 0x00461d02    ; 03020: v_add_co_ci_u32_e64 v2, null, v2, v14, s17
    dd 0xbf870091    ; 03028: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c02, 0x004e1f02    ; 0302c: v_add_co_ci_u32_e64 v2, null, v2, v15, s19
    dd 0xd5207c02, 0x00562102    ; 03034: v_add_co_ci_u32_e64 v2, null, v2, v16, s21
    dd 0xbf870091    ; 0303c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c02, 0x005e2302    ; 03040: v_add_co_ci_u32_e64 v2, null, v2, v17, s23
    dd 0xd5207c02, 0x00662502    ; 03048: v_add_co_ci_u32_e64 v2, null, v2, v18, s25
    dd 0xbf870091    ; 03050: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c02, 0x01aa1102    ; 03054: v_add_co_ci_u32_e64 v2, null, v2, v8, vcc_lo
    dd 0x7c980486    ; 0305c: v_cmp_gt_u32_e32 vcc_lo, 6, v2
    dd 0x8b7e6a7e    ; 03060: s_and_b32 exec_lo, exec_lo, vcc_lo
    dd 0xbfa50008    ; 03064: s_cbranch_execz 8
    dd 0x300c0882    ; 03068: v_lshlrev_b32_e32 v6, 2, v4
    dd 0xd6460001, 0x04050502    ; 0306c: v_lshl_add_u32 v1, v2, 2, v1
    dd 0xbf880f9f    ; 03074: s_wait_alu depctr_va_vdst(0)
    dd 0xd83cacaa, 0x00040301    ; 03078: ds_store_2addr_stride64_b32 v1, v3, v4 offset0:170 offset1:172
    dd 0xd8286200, 0x00000506    ; 03080: ds_or_b32 v6, v5 offset:25088
    dd 0x8c7e337e    ; 03088: s_or_b32 exec_lo, exec_lo, s51
    dd 0xbfc60000    ; 0308c: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 03090: s_barrier_signal -1
    dd 0xbf94ffff    ; 03094: s_barrier_wait 0xffff
    dd 0xbe812006    ; 03098: s_and_saveexec_b32 s1, s6
    dd 0xbfa5001f    ; 0309c: s_cbranch_execz 31
    dd 0xbf88ff83    ; 030a0: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd6350001, 0x0401fe42, 0x00000060    ; 030a4: v_mad_u32 v1, s66, 0x60, v0
    dd 0x30040084    ; 030b0: v_lshlrev_b32_e32 v2, 4, v0
    dd 0xbf880f9f    ; 030b4: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc6200, 0x02000002    ; 030b8: ds_load_b128 v[2:5], v2 offset:25088
    dd 0xbfc60000    ; 030c0: s_wait_dscnt 0x0
    dd 0xd71e0002, 0x02010102    ; 030c4: v_bcnt_u32_b32 v2, v2, 0
    dd 0xd71e0003, 0x02010103    ; 030cc: v_bcnt_u32_b32 v3, v3, 0
    dd 0xd71e0004, 0x02010104    ; 030d4: v_bcnt_u32_b32 v4, v4, 0
    dd 0xd71e0005, 0x02010105    ; 030dc: v_bcnt_u32_b32 v5, v5, 0
    dd 0xbf88ff83    ; 030e4: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870113    ; 030e8: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd6560002, 0x04091103    ; 030ec: v_lshl_or_b32 v2, v3, 8, v2
    dd 0xcf451090, 0x00040098, 0x04000503    ; 030f4: v_dual_lshlrev_b32 v3, 16, v4 :: v_dual_lshlrev_b32 v4, 24, v5
    dd 0xbf870001    ; 03100: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd6580002, 0x04120702    ; 03104: v_or3_b32 v2, v2, v3, v4
    dd 0xbf880f9f    ; 0310c: s_wait_alu depctr_va_vdst(0)
    dd 0xee068046, 0x01090000, 0x00000001    ; 03110: global_store_b32 v1, v2, s[70:71] scale_offset scope:SCOPE_DEV
    dd 0xbfc50000    ; 0311c: s_wait_xcnt 0x0
    dd 0x8c7e017e    ; 03120: s_or_b32 exec_lo, exec_lo, s1
    dd 0x96488648    ; 03124: s_mul_i32 s72, s72, 6
    dd 0xbf870009    ; 03128: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xd4430001, 0x02020048    ; 0312c: v_cmp_le_i32_e64 s1, s72, v0
    dd 0xd4440002, 0x02020048    ; 03134: v_cmp_gt_i32_e64 s2, s72, v0
    dd 0xbe832002    ; 0313c: s_and_saveexec_b32 s3, s2
    dd 0xbfa50045    ; 03140: s_cbranch_execz 69
    dd 0xbf88ff83    ; 03144: s_wait_alu depctr_vm_vsrc(0)
    dd 0x160200ab    ; 03148: v_mul_u32_u24_e32 v1, 43, v0
    dd 0xbf870091    ; 0314c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x32020288    ; 03150: v_lshrrev_b32_e32 v1, 8, v1
    dd 0xd60a0002, 0x04018d01    ; 03154: v_mad_i32_i24 v2, v1, -6, v0
    dd 0x300c0285    ; 0315c: v_lshlrev_b32_e32 v6, 5, v1
    dd 0xbf870001    ; 03160: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd646000a, 0x04190502    ; 03164: v_lshl_add_u32 v10, v2, 2, v6
    dd 0xbf880f9f    ; 0316c: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfcaa00, 0x02000006    ; 03170: ds_load_b128 v[2:5], v6 offset:43520
    dd 0xbf88ff83    ; 03178: s_wait_alu depctr_vm_vsrc(0)
    dd 0xdbfcaa10, 0x06000006    ; 0317c: ds_load_b128 v[6:9], v6 offset:43536
    dd 0xbfc60000    ; 03184: s_wait_dscnt 0x0
    dd 0xd8e0acaa, 0x0800000a    ; 03188: ds_load_2addr_stride64_b32 v[8:9], v10 offset0:170 offset1:172
    dd 0xbfc60000    ; 03190: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 03194: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf111080, 0x00020082, 0x0a000902    ; 03198: v_dual_add_f32 v2, 0, v2 :: v_dual_lshlrev_b32 v10, 2, v9
    dd 0xbf8700c1    ; 031a4: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_1)
    dd 0xc9100503, 0x03020109    ; 031a8: v_dual_add_f32 v3, v3, v2 :: v_dual_mov_b32 v2, v9
    dd 0xbf880f9f    ; 031b0: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d86200, 0x0900000a    ; 031b4: ds_load_b32 v9, v10 offset:25088
    dd 0x06060704    ; 031bc: v_add_f32_e32 v3, v4, v3
    dd 0x06060705    ; 031c0: v_add_f32_e32 v3, v5, v3
    dd 0xbf870091    ; 031c4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06060706    ; 031c8: v_add_f32_e32 v3, v6, v3
    dd 0x06060707    ; 031cc: v_add_f32_e32 v3, v7, v3
    dd 0xbfc60000    ; 031d0: s_wait_dscnt 0x0
    dd 0xd6100001, 0x04050109    ; 031d4: v_bfe_u32 v1, v9, 0, v1
    dd 0xbf870112    ; 031dc: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x060606ff, 0x1e3ce508    ; 031e0: v_add_f32_e32 v3, 0x1e3ce508, v3
    dd 0xd71e0001, 0x02010101    ; 031e8: v_bcnt_u32_b32 v1, v1, 0
    dd 0xbf870122    ; 031f0: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xd6fc7c04, 0x04220703    ; 031f4: v_div_scale_f32 v4, null, v3, v3, v8
    dd 0xd6fc6a05, 0x04220708    ; 031fc: v_div_scale_f32 v5, vcc_lo, v8, v3, v8
    dd 0x7e0c5504    ; 03204: v_rcp_f32_e32 v6, v4
    dd 0x7e000000    ; 03208: v_nop
    dd 0xbf870095    ; 0320c: s_delay_alu instid0(TRANS32_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6130007, 0x23ca0d04    ; 03210: v_fma_f32 v7, -v4, v6, 1.0
    dd 0x560c0d07    ; 03218: v_fmac_f32_e32 v6, v7, v6
    dd 0xbf870091    ; 0321c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x100e0d05    ; 03220: v_mul_f32_e32 v7, v5, v6
    dd 0xd6130009, 0x24160f04    ; 03224: v_fma_f32 v9, -v4, v7, v5
    dd 0xbf870091    ; 0322c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x560e0d09    ; 03230: v_fmac_f32_e32 v7, v9, v6
    dd 0xd6130004, 0x24160f04    ; 03234: v_fma_f32 v4, -v4, v7, v5
    dd 0xbf870091    ; 0323c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6370004, 0x041e0d04    ; 03240: v_div_fmas_f32 v4, v4, v6, v7
    dd 0xd6270003, 0x04220704    ; 03248: v_div_fixup_f32 v3, v4, v3, v8
    dd 0xbf870001    ; 03250: s_delay_alu instid0(VALU_DEP_1)
    dd 0x101e0645    ; 03254: v_mul_f32_e32 v15, s69, v3
    dd 0x8c7e037e    ; 03258: s_or_b32 exec_lo, exec_lo, s3
    dd 0xbfc10000    ; 0325c: s_wait_storecnt 0x0
    dd 0xbe804ec1    ; 03260: s_barrier_signal -1
    dd 0x7e060500    ; 03264: v_readfirstlane_b32 s3, v0
    dd 0xbf089f03    ; 03268: s_cmp_gt_u32 s3, 31
    dd 0xbf94ffff    ; 0326c: s_barrier_wait 0xffff
    dd 0xbfa20698    ; 03270: s_cbranch_scc1 1688
    dd 0x81048f3c    ; 03274: s_add_co_i32 s4, s60, 15
    dd 0xbf870499    ; 03278: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x86039f04    ; 0327c: s_ashr_i32 s3, s4, 31
    dd 0x85039c03    ; 03280: s_lshr_b32 s3, s3, 28
    dd 0xbf8704c9    ; 03284: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_3) | instid1(SALU_CYCLE_1)
    dd 0x81040304    ; 03288: s_add_co_i32 s4, s4, s3
    dd 0xbf04913c    ; 0328c: s_cmp_lt_i32 s60, 17
    dd 0x980380c1    ; 03290: s_cselect_b32 s3, -1, 0
    dd 0x8d05c100    ; 03294: s_xor_b32 s5, s0, -1
    dd 0x8c030305    ; 03298: s_or_b32 s3, s5, s3
    dd 0xbf870499    ; 0329c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0xbe852003    ; 032a0: s_and_saveexec_b32 s5, s3
    dd 0x8d03057e    ; 032a4: s_xor_b32 s3, exec_lo, s5
    dd 0xbfa50005    ; 032a8: s_cbranch_execz 5
    dd 0xbfc10000    ; 032ac: s_wait_storecnt 0x0
    dd 0xee0ac07c, 0x00040000, 0x00000000    ; 032b0: global_inv scope:SCOPE_SE
    dd 0xbfc00000    ; 032bc: s_wait_loadcnt 0x0
    dd 0xbe832203    ; 032c0: s_or_saveexec_b32 s3, s3
    dd 0x862d8404    ; 032c4: s_ashr_i32 s45, s4, 4
    dd 0x8d7e037e    ; 032c8: s_xor_b32 exec_lo, exec_lo, s3
    dd 0xbfa50029    ; 032cc: s_cbranch_execz 41
    dd 0xbf88ff83    ; 032d0: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e060280    ; 032d4: v_mov_b32_e32 v3, 0
    dd 0x8704c12d    ; 032d8: s_lshl1_add_u32 s4, s45, -1
    dd 0x8105c12d    ; 032dc: s_add_co_i32 s5, s45, -1
    dd 0x7e080204    ; 032e0: v_mov_b32_e32 v4, s4
    dd 0xbf880f9f    ; 032e4: s_wait_alu depctr_va_vdst(0)
    dd 0xee0fc034, 0x02180004, 0x00000003    ; 032e8: global_atomic_inc_u32 v4, v3, v4, s[52:53] th:TH_ATOMIC_RETURN scope:SCOPE_DEV
    dd 0xbfc00000    ; 032f4: s_wait_loadcnt 0x0
    dd 0x7c9a0805    ; 032f8: v_cmp_ne_u32_e32 vcc_lo, s5, v4
    dd 0xbfc50000    ; 032fc: s_wait_xcnt 0x0
    dd 0xbe85206a    ; 03300: s_and_saveexec_b32 s5, vcc_lo
    dd 0xbfa50010    ; 03304: s_cbranch_execz 16
    dd 0xbf880f83    ; 03308: s_wait_alu depctr_va_vdst(0) depctr_vm_vsrc(0)
    dd 0xee050034, 0x00080004, 0x00000003    ; 0330c: global_load_b32 v4, v3, s[52:53] scope:SCOPE_DEV
    dd 0xbfc00000    ; 03318: s_wait_loadcnt 0x0
    dd 0x7c96082d    ; 0331c: v_cmp_le_u32_e32 vcc_lo, s45, v4
    dd 0xbfa40009    ; 03320: s_cbranch_vccnz 9
    dd 0x7e080280    ; 03324: v_mov_b32_e32 v4, 0
    dd 0xbf830000    ; 03328: s_sleep 0
    dd 0xbf880f9f    ; 0332c: s_wait_alu depctr_va_vdst(0)
    dd 0xee050034, 0x00080005, 0x00000004    ; 03330: global_load_b32 v5, v4, s[52:53] scope:SCOPE_DEV
    dd 0xbfc00000    ; 0333c: s_wait_loadcnt 0x0
    dd 0x7c980a2d    ; 03340: v_cmp_gt_u32_e32 vcc_lo, s45, v5
    dd 0xbfa4fff8    ; 03344: s_cbranch_vccnz 65528
    dd 0x8c7e057e    ; 03348: s_or_b32 exec_lo, exec_lo, s5
    dd 0xbfc10000    ; 0334c: s_wait_storecnt 0x0
    dd 0xee0ac07c, 0x00040000, 0x00000000    ; 03350: global_inv scope:SCOPE_SE
    dd 0xbfc00000    ; 0335c: s_wait_loadcnt 0x0
    dd 0x7e080204    ; 03360: v_mov_b32_e32 v4, s4
    dd 0xbf880f9f    ; 03364: s_wait_alu depctr_va_vdst(0)
    dd 0xee0fc034, 0x02080000, 0x00000003    ; 03368: global_atomic_inc_u32 v3, v4, s[52:53] scope:SCOPE_DEV
    dd 0xbfc50000    ; 03374: s_wait_xcnt 0x0
    dd 0x8c7e037e    ; 03378: s_or_b32 exec_lo, exec_lo, s3
    dd 0xbf88ff83    ; 0337c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x16060083    ; 03380: v_mul_u32_u24_e32 v3, 3, v0
    dd 0x7e4e0280    ; 03384: v_mov_b32_e32 v39, 0
    dd 0xbf02ff3c, 0x000000c0    ; 03388: s_cmp_gt_i32 s60, 0xc0
    dd 0xbf870092    ; 03390: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x304c0682    ; 03394: v_lshlrev_b32_e32 v38, 2, v3
    dd 0x50484c46    ; 03398: v_add_nc_u64_e32 v[36:37], s[70:71], v[38:39]
    dd 0xbf880f9f    ; 0339c: s_wait_alu depctr_va_vdst(0)
    dd 0xbf85000b    ; 033a0: s_clause 0xb
    dd 0xee054046, 0x00000014, 0x00000426    ; 033a4: global_load_b64 v[20:21], v38, s[70:71] offset:4
    dd 0xee054046, 0x00000016, 0x00018426    ; 033b0: global_load_b64 v[22:23], v38, s[70:71] offset:388
    dd 0xee054046, 0x00000018, 0x00030426    ; 033bc: global_load_b64 v[24:25], v38, s[70:71] offset:772
    dd 0xee054046, 0x0000001a, 0x00048426    ; 033c8: global_load_b64 v[26:27], v38, s[70:71] offset:1156
    dd 0xee054046, 0x0000001c, 0x00060426    ; 033d4: global_load_b64 v[28:29], v38, s[70:71] offset:1540
    dd 0xee054046, 0x0000001e, 0x00078426    ; 033e0: global_load_b64 v[30:31], v38, s[70:71] offset:1924
    dd 0xee054046, 0x00000020, 0x00090426    ; 033ec: global_load_b64 v[32:33], v38, s[70:71] offset:2308
    dd 0xee054046, 0x00000022, 0x000a8426    ; 033f8: global_load_b64 v[34:35], v38, s[70:71] offset:2692
    dd 0xee058046, 0x00000004, 0x000c0026    ; 03404: global_load_b96 v[4:6], v38, s[70:71] offset:3072
    dd 0xee058046, 0x00000008, 0x000d8026    ; 03410: global_load_b96 v[8:10], v38, s[70:71] offset:3456
    dd 0xee058046, 0x0000000c, 0x000f0026    ; 0341c: global_load_b96 v[12:14], v38, s[70:71] offset:3840
    dd 0xee058046, 0x00000010, 0x00108026    ; 03428: global_load_b96 v[16:18], v38, s[70:71] offset:4224
    dd 0xbfa103b4    ; 03434: s_cbranch_scc0 948
    dd 0xbf88ff83    ; 03438: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf850012    ; 0343c: s_clause 0x12
    dd 0xee05807c, 0x00000026, 0x00120024    ; 03440: global_load_b96 v[38:40], v[36:37], off offset:4608
    dd 0xee05807c, 0x0000002a, 0x00138024    ; 0344c: global_load_b96 v[42:44], v[36:37], off offset:4992
    dd 0xee05807c, 0x0000002e, 0x00150024    ; 03458: global_load_b96 v[46:48], v[36:37], off offset:5376
    dd 0xee05807c, 0x00000032, 0x00168024    ; 03464: global_load_b96 v[50:52], v[36:37], off offset:5760
    dd 0xee05807c, 0x00000036, 0x00180024    ; 03470: global_load_b96 v[54:56], v[36:37], off offset:6144
    dd 0xee05807c, 0x0000003a, 0x00198024    ; 0347c: global_load_b96 v[58:60], v[36:37], off offset:6528
    dd 0xee05807c, 0x0000003e, 0x001b0024    ; 03488: global_load_b96 v[62:64], v[36:37], off offset:6912
    dd 0xee05807c, 0x00000042, 0x001c8024    ; 03494: global_load_b96 v[66:68], v[36:37], off offset:7296
    dd 0xee05807c, 0x00000046, 0x001e0024    ; 034a0: global_load_b96 v[70:72], v[36:37], off offset:7680
    dd 0xee05807c, 0x0000004a, 0x001f8024    ; 034ac: global_load_b96 v[74:76], v[36:37], off offset:8064
    dd 0xee05807c, 0x0000004e, 0x00210024    ; 034b8: global_load_b96 v[78:80], v[36:37], off offset:8448
    dd 0xee05807c, 0x00000052, 0x00228024    ; 034c4: global_load_b96 v[82:84], v[36:37], off offset:8832
    dd 0xee05007c, 0x00000003, 0x000a8024    ; 034d0: global_load_b32 v3, v[36:37], off offset:2688
    dd 0xee05007c, 0x00000007, 0x00090024    ; 034dc: global_load_b32 v7, v[36:37], off offset:2304
    dd 0xee05007c, 0x0000000b, 0x00078024    ; 034e8: global_load_b32 v11, v[36:37], off offset:1920
    dd 0xee05007c, 0x00000013, 0x00060024    ; 034f4: global_load_b32 v19, v[36:37], off offset:1536
    dd 0xee05007c, 0x00000029, 0x00048024    ; 03500: global_load_b32 v41, v[36:37], off offset:1152
    dd 0xee05007c, 0x0000002d, 0x00030024    ; 0350c: global_load_b32 v45, v[36:37], off offset:768
    dd 0xee05007c, 0x00000031, 0x00018024    ; 03518: global_load_b32 v49, v[36:37], off offset:384
    dd 0x7c92008f    ; 03524: v_cmp_lt_u32_e32 vcc_lo, 15, v0
    dd 0x306a0083    ; 03528: v_lshlrev_b32_e32 v53, 3, v0
    dd 0xee05007c, 0x00000039, 0x00000024    ; 0352c: global_load_b32 v57, v[36:37], off
    dd 0x842b2dc1    ; 03538: s_lshl_b32 s43, -1, s45
    dd 0x842342c1    ; 0353c: s_lshl_b32 s35, -1, s66
    dd 0xbeae0080    ; 03540: s_mov_b32 s46, 0
    dd 0x4a7a6aff, 0x0000a800    ; 03544: v_add_nc_u32_e32 v61, 0xa800, v53
    dd 0x4a826aff, 0x0000b000    ; 0354c: v_add_nc_u32_e32 v65, 0xb000, v53
    dd 0x4a8a6aff, 0x0000b800    ; 03554: v_add_nc_u32_e32 v69, 0xb800, v53
    dd 0xbeac0080    ; 0355c: s_mov_b32 s44, 0
    dd 0xbf0c8723    ; 03560: s_bitcmp0_b32 s35, 7
    dd 0x980380c1    ; 03564: s_cselect_b32 s3, -1, 0
    dd 0xbf0c8623    ; 03568: s_bitcmp0_b32 s35, 6
    dd 0xbfc00018    ; 0356c: s_wait_loadcnt 0x18
    dd 0xcf249080, 0x03220080, 0x49032335    ; 03570: v_dual_cndmask_b32 v53, 0, v34, s3 :: v_dual_cndmask_b32 v73, 0, v35, s3
    dd 0x980480c1    ; 0357c: s_cselect_b32 s4, -1, 0
    dd 0xbf0c8523    ; 03580: s_bitcmp0_b32 s35, 5
    dd 0xcf249080, 0x04200080, 0x5104214d    ; 03584: v_dual_cndmask_b32 v77, 0, v32, s4 :: v_dual_cndmask_b32 v81, 0, v33, s4
    dd 0x980580c1    ; 03590: s_cselect_b32 s5, -1, 0
    dd 0xbf0c8423    ; 03594: s_bitcmp0_b32 s35, 4
    dd 0xcf249080, 0x051e0080, 0x56051f55    ; 03598: v_dual_cndmask_b32 v85, 0, v30, s5 :: v_dual_cndmask_b32 v86, 0, v31, s5
    dd 0x980680c1    ; 035a4: s_cselect_b32 s6, -1, 0
    dd 0xbf0c8323    ; 035a8: s_bitcmp0_b32 s35, 3
    dd 0xcf249080, 0x061c0080, 0x58061d57    ; 035ac: v_dual_cndmask_b32 v87, 0, v28, s6 :: v_dual_cndmask_b32 v88, 0, v29, s6
    dd 0x980780c1    ; 035b8: s_cselect_b32 s7, -1, 0
    dd 0xbf0c8223    ; 035bc: s_bitcmp0_b32 s35, 2
    dd 0xcf249080, 0x071a0080, 0x5a071b59    ; 035c0: v_dual_cndmask_b32 v89, 0, v26, s7 :: v_dual_cndmask_b32 v90, 0, v27, s7
    dd 0x980880c1    ; 035cc: s_cselect_b32 s8, -1, 0
    dd 0xbf0c8123    ; 035d0: s_bitcmp0_b32 s35, 1
    dd 0xcf249080, 0x08180080, 0x5c08195b    ; 035d4: v_dual_cndmask_b32 v91, 0, v24, s8 :: v_dual_cndmask_b32 v92, 0, v25, s8
    dd 0x980980c1    ; 035e0: s_cselect_b32 s9, -1, 0
    dd 0xbf0c8023    ; 035e4: s_bitcmp0_b32 s35, 0
    dd 0xcf249080, 0x09160080, 0x5e09175d    ; 035e8: v_dual_cndmask_b32 v93, 0, v22, s9 :: v_dual_cndmask_b32 v94, 0, v23, s9
    dd 0x980a80c1    ; 035f4: s_cselect_b32 s10, -1, 0
    dd 0xbf0c872b    ; 035f8: s_bitcmp0_b32 s43, 7
    dd 0xcf249080, 0x0a140080, 0x600a155f    ; 035fc: v_dual_cndmask_b32 v95, 0, v20, s10 :: v_dual_cndmask_b32 v96, 0, v21, s10
    dd 0x980b80c1    ; 03608: s_cselect_b32 s11, -1, 0
    dd 0xbf0c862b    ; 0360c: s_bitcmp0_b32 s43, 6
    dd 0xcf249080, 0x0b220080, 0x620b2361    ; 03610: v_dual_cndmask_b32 v97, 0, v34, s11 :: v_dual_cndmask_b32 v98, 0, v35, s11
    dd 0xbf870142    ; 0361c: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_3) | instid1(VALU_DEP_2)
    dd 0xcf41015d, 0x005f015e, 0x5e00605d    ; 03620: v_dual_add_nc_u32 v93, v93, v95 :: v_dual_add_nc_u32 v94, v94, v96
    dd 0x980c80c1    ; 0362c: s_cselect_b32 s12, -1, 0
    dd 0xbf0c852b    ; 03630: s_bitcmp0_b32 s43, 5
    dd 0xcf249080, 0x0c200080, 0x600c215f    ; 03634: v_dual_cndmask_b32 v95, 0, v32, s12 :: v_dual_cndmask_b32 v96, 0, v33, s12
    dd 0xd6550059, 0x0566b75d    ; 03640: v_add3_u32 v89, v93, v91, v89
    dd 0xd655005a, 0x056ab95e    ; 03648: v_add3_u32 v90, v94, v92, v90
    dd 0x980d80c1    ; 03650: s_cselect_b32 s13, -1, 0
    dd 0xbf0c842b    ; 03654: s_bitcmp0_b32 s43, 4
    dd 0xcf249080, 0x0d1e0080, 0x5c0d1f5b    ; 03658: v_dual_cndmask_b32 v91, 0, v30, s13 :: v_dual_cndmask_b32 v92, 0, v31, s13
    dd 0xd6550055, 0x0556af59    ; 03664: v_add3_u32 v85, v89, v87, v85
    dd 0xd6550056, 0x055ab15a    ; 0366c: v_add3_u32 v86, v90, v88, v86
    dd 0x980e80c1    ; 03674: s_cselect_b32 s14, -1, 0
    dd 0xbf0c832b    ; 03678: s_bitcmp0_b32 s43, 3
    dd 0xcf249080, 0x0e1c0080, 0x580e1d57    ; 0367c: v_dual_cndmask_b32 v87, 0, v28, s14 :: v_dual_cndmask_b32 v88, 0, v29, s14
    dd 0xd6550035, 0x04d69b55    ; 03688: v_add3_u32 v53, v85, v77, v53
    dd 0xd6550049, 0x0526a356    ; 03690: v_add3_u32 v73, v86, v81, v73
    dd 0x980f80c1    ; 03698: s_cselect_b32 s15, -1, 0
    dd 0xbf0c822b    ; 0369c: s_bitcmp0_b32 s43, 2
    dd 0xcf249080, 0x0f1a0080, 0x510f1b4d    ; 036a0: v_dual_cndmask_b32 v77, 0, v26, s15 :: v_dual_cndmask_b32 v81, 0, v27, s15
    dd 0x36aa6aff, 0x00ff00ff    ; 036ac: v_and_b32_e32 v85, 0xff00ff, v53
    dd 0x326a6a88    ; 036b4: v_lshrrev_b32_e32 v53, 8, v53
    dd 0x36ac92ff, 0x00ff00ff    ; 036b8: v_and_b32_e32 v86, 0xff00ff, v73
    dd 0x32929288    ; 036c0: v_lshrrev_b32_e32 v73, 8, v73
    dd 0x981080c1    ; 036c4: s_cselect_b32 s16, -1, 0
    dd 0xbf0c812b    ; 036c8: s_bitcmp0_b32 s43, 1
    dd 0xcf249080, 0x10180080, 0x5a101959    ; 036cc: v_dual_cndmask_b32 v89, 0, v24, s16 :: v_dual_cndmask_b32 v90, 0, v25, s16
    dd 0x366a6aff, 0x00ff00ff    ; 036d8: v_and_b32_e32 v53, 0xff00ff, v53
    dd 0x369292ff, 0x00ff00ff    ; 036e0: v_and_b32_e32 v73, 0xff00ff, v73
    dd 0x981180c1    ; 036e8: s_cselect_b32 s17, -1, 0
    dd 0xbf0c802b    ; 036ec: s_bitcmp0_b32 s43, 0
    dd 0xcf249080, 0x11160080, 0x5e11175d    ; 036f0: v_dual_cndmask_b32 v93, 0, v22, s17 :: v_dual_cndmask_b32 v94, 0, v23, s17
    dd 0x981280c1    ; 036fc: s_cselect_b32 s18, -1, 0
    dd 0xbf0c8f23    ; 03700: s_bitcmp0_b32 s35, 15
    dd 0xcf249080, 0x12140080, 0x64121563    ; 03704: v_dual_cndmask_b32 v99, 0, v20, s18 :: v_dual_cndmask_b32 v100, 0, v21, s18
    dd 0x981380c1    ; 03710: s_cselect_b32 s19, -1, 0
    dd 0xbf0c8e23    ; 03714: s_bitcmp0_b32 s35, 14
    dd 0xbf8700b1    ; 03718: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_1)
    dd 0xcf41015d, 0x0063015e, 0x5e00645d    ; 0371c: v_dual_add_nc_u32 v93, v93, v99 :: v_dual_add_nc_u32 v94, v94, v100
    dd 0x981480c1    ; 03728: s_cselect_b32 s20, -1, 0
    dd 0xbf0c8d23    ; 0372c: s_bitcmp0_b32 s35, 13
    dd 0xd655004d, 0x0536b35d    ; 03730: v_add3_u32 v77, v93, v89, v77
    dd 0xbf870132    ; 03738: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0xd6550051, 0x0546b55e    ; 0373c: v_add3_u32 v81, v94, v90, v81
    dd 0x981580c1    ; 03744: s_cselect_b32 s21, -1, 0
    dd 0xbf0c8c23    ; 03748: s_bitcmp0_b32 s35, 12
    dd 0xd655004d, 0x056eaf4d    ; 0374c: v_add3_u32 v77, v77, v87, v91
    dd 0xbf870132    ; 03754: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0xd6550051, 0x0572b151    ; 03758: v_add3_u32 v81, v81, v88, v92
    dd 0x981680c1    ; 03760: s_cselect_b32 s22, -1, 0
    dd 0xbf0c8b23    ; 03764: s_bitcmp0_b32 s35, 11
    dd 0xd655004d, 0x0586bf4d    ; 03768: v_add3_u32 v77, v77, v95, v97
    dd 0xbf870002    ; 03770: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd6550051, 0x058ac151    ; 03774: v_add3_u32 v81, v81, v96, v98
    dd 0x981780c1    ; 0377c: s_cselect_b32 s23, -1, 0
    dd 0xbf0c8a23    ; 03780: s_bitcmp0_b32 s35, 10
    dd 0xbfc00014    ; 03784: s_wait_loadcnt 0x14
    dd 0xcf249080, 0x17100080, 0x58171157    ; 03788: v_dual_cndmask_b32 v87, 0, v16, s23 :: v_dual_cndmask_b32 v88, 0, v17, s23
    dd 0xbe9800ff, 0x00ff00ff    ; 03794: s_mov_b32 s24, 0xff00ff
    dd 0xbf870009    ; 0379c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf252080, 0x17120018, 0x5a404d59    ; 037a0: v_dual_cndmask_b32 v89, 0, v18, s23 :: v_dual_bitop2_b32 v90, s24, v77 bitop3:0x40
    dd 0x329a9a88    ; 037ac: v_lshrrev_b32_e32 v77, 8, v77
    dd 0x36b6a2ff, 0x00ff00ff    ; 037b0: v_and_b32_e32 v91, 0xff00ff, v81
    dd 0x32a2a288    ; 037b8: v_lshrrev_b32_e32 v81, 8, v81
    dd 0x981780c1    ; 037bc: s_cselect_b32 s23, -1, 0
    dd 0xbf0c8923    ; 037c0: s_bitcmp0_b32 s35, 9
    dd 0xcf249080, 0x170c0080, 0x5d170d5c    ; 037c4: v_dual_cndmask_b32 v92, 0, v12, s23 :: v_dual_cndmask_b32 v93, 0, v13, s23
    dd 0xbe9800ff, 0x00ff00ff    ; 037d0: s_mov_b32 s24, 0xff00ff
    dd 0xbf870009    ; 037d8: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf252080, 0x170e0018, 0x4d404d5e    ; 037dc: v_dual_cndmask_b32 v94, 0, v14, s23 :: v_dual_bitop2_b32 v77, s24, v77 bitop3:0x40
    dd 0x36a2a2ff, 0x00ff00ff    ; 037e8: v_and_b32_e32 v81, 0xff00ff, v81
    dd 0x981780c1    ; 037f0: s_cselect_b32 s23, -1, 0
    dd 0xbf0c8823    ; 037f4: s_bitcmp0_b32 s35, 8
    dd 0xcf249080, 0x17080080, 0x6017095f    ; 037f8: v_dual_cndmask_b32 v95, 0, v8, s23 :: v_dual_cndmask_b32 v96, 0, v9, s23
    dd 0xd5010061, 0x005e1480    ; 03804: v_cndmask_b32_e64 v97, 0, v10, s23
    dd 0x981780c1    ; 0380c: s_cselect_b32 s23, -1, 0
    dd 0xbf0c8f2b    ; 03810: s_bitcmp0_b32 s43, 15
    dd 0xcf249080, 0x17040080, 0x63170562    ; 03814: v_dual_cndmask_b32 v98, 0, v4, s23 :: v_dual_cndmask_b32 v99, 0, v5, s23
    dd 0xd5010064, 0x005e0c80    ; 03820: v_cndmask_b32_e64 v100, 0, v6, s23
    dd 0x981780c1    ; 03828: s_cselect_b32 s23, -1, 0
    dd 0xbf0c8e2b    ; 0382c: s_bitcmp0_b32 s43, 14
    dd 0xbf870112    ; 03830: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcf41015f, 0x00620160, 0x6000635f    ; 03834: v_dual_add_nc_u32 v95, v95, v98 :: v_dual_add_nc_u32 v96, v96, v99
    dd 0x4ac2c961    ; 03840: v_add_nc_u32_e32 v97, v97, v100
    dd 0x981880c1    ; 03844: s_cselect_b32 s24, -1, 0
    dd 0xbf0c8d2b    ; 03848: s_bitcmp0_b32 s43, 13
    dd 0xbf870002    ; 0384c: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd6550057, 0x055eb95f    ; 03850: v_add3_u32 v87, v95, v92, v87
    dd 0xd6550058, 0x0562bb60    ; 03858: v_add3_u32 v88, v96, v93, v88
    dd 0xd6550059, 0x0566bd61    ; 03860: v_add3_u32 v89, v97, v94, v89
    dd 0x981980c1    ; 03868: s_cselect_b32 s25, -1, 0
    dd 0xbf0c8c2b    ; 0386c: s_bitcmp0_b32 s43, 12
    dd 0x981a80c1    ; 03870: s_cselect_b32 s26, -1, 0
    dd 0xbf0c8b2b    ; 03874: s_bitcmp0_b32 s43, 11
    dd 0x981b80c1    ; 03878: s_cselect_b32 s27, -1, 0
    dd 0xbf0c8a2b    ; 0387c: s_bitcmp0_b32 s43, 10
    dd 0xcf249080, 0x1b100080, 0x5d1b115c    ; 03880: v_dual_cndmask_b32 v92, 0, v16, s27 :: v_dual_cndmask_b32 v93, 0, v17, s27
    dd 0xd501005e, 0x006e2480    ; 0388c: v_cndmask_b32_e64 v94, 0, v18, s27
    dd 0x981b80c1    ; 03894: s_cselect_b32 s27, -1, 0
    dd 0xbf0c892b    ; 03898: s_bitcmp0_b32 s43, 9
    dd 0xcf249080, 0x1b0c0080, 0x601b0d5f    ; 0389c: v_dual_cndmask_b32 v95, 0, v12, s27 :: v_dual_cndmask_b32 v96, 0, v13, s27
    dd 0xd5010061, 0x006e1c80    ; 038a8: v_cndmask_b32_e64 v97, 0, v14, s27
    dd 0x981b80c1    ; 038b0: s_cselect_b32 s27, -1, 0
    dd 0xbf0c882b    ; 038b4: s_bitcmp0_b32 s43, 8
    dd 0xcf249080, 0x1b080080, 0x631b0962    ; 038b8: v_dual_cndmask_b32 v98, 0, v8, s27 :: v_dual_cndmask_b32 v99, 0, v9, s27
    dd 0xd5010064, 0x006e1480    ; 038c4: v_cndmask_b32_e64 v100, 0, v10, s27
    dd 0x981b80c1    ; 038cc: s_cselect_b32 s27, -1, 0
    dd 0xbf0c9723    ; 038d0: s_bitcmp0_b32 s35, 23
    dd 0xcf249080, 0x1b040080, 0x661b0565    ; 038d4: v_dual_cndmask_b32 v101, 0, v4, s27 :: v_dual_cndmask_b32 v102, 0, v5, s27
    dd 0xd5010067, 0x006e0c80    ; 038e0: v_cndmask_b32_e64 v103, 0, v6, s27
    dd 0x981b80c1    ; 038e8: s_cselect_b32 s27, -1, 0
    dd 0xbf0c9623    ; 038ec: s_bitcmp0_b32 s35, 22
    dd 0xbf870112    ; 038f0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcf410162, 0x00650163, 0x63006662    ; 038f4: v_dual_add_nc_u32 v98, v98, v101 :: v_dual_add_nc_u32 v99, v99, v102
    dd 0x4ac8cf64    ; 03900: v_add_nc_u32_e32 v100, v100, v103
    dd 0x981c80c1    ; 03904: s_cselect_b32 s28, -1, 0
    dd 0xbf0c9523    ; 03908: s_bitcmp0_b32 s35, 21
    dd 0xbf870002    ; 0390c: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd655005c, 0x0572bf62    ; 03910: v_add3_u32 v92, v98, v95, v92
    dd 0xd655005d, 0x0576c163    ; 03918: v_add3_u32 v93, v99, v96, v93
    dd 0xd655005e, 0x057ac364    ; 03920: v_add3_u32 v94, v100, v97, v94
    dd 0x981d80c1    ; 03928: s_cselect_b32 s29, -1, 0
    dd 0xbf0c9423    ; 0392c: s_bitcmp0_b32 s35, 20
    dd 0x981e80c1    ; 03930: s_cselect_b32 s30, -1, 0
    dd 0xbf0c9323    ; 03934: s_bitcmp0_b32 s35, 19
    dd 0x981f80c1    ; 03938: s_cselect_b32 s31, -1, 0
    dd 0xbf0c9223    ; 0393c: s_bitcmp0_b32 s35, 18
    dd 0x982180c1    ; 03940: s_cselect_b32 s33, -1, 0
    dd 0xbf0c9123    ; 03944: s_bitcmp0_b32 s35, 17
    dd 0x982280c1    ; 03948: s_cselect_b32 s34, -1, 0
    dd 0xbf0c9023    ; 0394c: s_bitcmp0_b32 s35, 16
    dd 0x982380c1    ; 03950: s_cselect_b32 s35, -1, 0
    dd 0xbf0c972b    ; 03954: s_bitcmp0_b32 s43, 23
    dd 0x982480c1    ; 03958: s_cselect_b32 s36, -1, 0
    dd 0xbf0c962b    ; 0395c: s_bitcmp0_b32 s43, 22
    dd 0x982580c1    ; 03960: s_cselect_b32 s37, -1, 0
    dd 0xbf0c952b    ; 03964: s_bitcmp0_b32 s43, 21
    dd 0x982680c1    ; 03968: s_cselect_b32 s38, -1, 0
    dd 0xbf0c942b    ; 0396c: s_bitcmp0_b32 s43, 20
    dd 0x982780c1    ; 03970: s_cselect_b32 s39, -1, 0
    dd 0xbf0c932b    ; 03974: s_bitcmp0_b32 s43, 19
    dd 0x982880c1    ; 03978: s_cselect_b32 s40, -1, 0
    dd 0xbf0c922b    ; 0397c: s_bitcmp0_b32 s43, 18
    dd 0x982980c1    ; 03980: s_cselect_b32 s41, -1, 0
    dd 0xbf0c912b    ; 03984: s_bitcmp0_b32 s43, 17
    dd 0x982a80c1    ; 03988: s_cselect_b32 s42, -1, 0
    dd 0xbf0c902b    ; 0398c: s_bitcmp0_b32 s43, 16
    dd 0x982b80c1    ; 03990: s_cselect_b32 s43, -1, 0
    dd 0xbfc00013    ; 03994: s_wait_loadcnt 0x13
    dd 0xd501005f, 0x005a4c80    ; 03998: v_cndmask_b32_e64 v95, 0, v38, s22
    dd 0xbfc00012    ; 039a0: s_wait_loadcnt 0x12
    dd 0xd5010060, 0x00565480    ; 039a4: v_cndmask_b32_e64 v96, 0, v42, s21
    dd 0xbfc00011    ; 039ac: s_wait_loadcnt 0x11
    dd 0xd5010061, 0x00525c80    ; 039b0: v_cndmask_b32_e64 v97, 0, v46, s20
    dd 0xbfc00010    ; 039b8: s_wait_loadcnt 0x10
    dd 0xcf249080, 0x13320080, 0x32173262    ; 039bc: v_dual_cndmask_b32 v98, 0, v50, s19 :: v_dual_cndmask_b32 v50, 0, v50, s23
    dd 0xd501002e, 0x00625c80    ; 039c8: v_cndmask_b32_e64 v46, 0, v46, s24
    dd 0xd501002a, 0x00665480    ; 039d0: v_cndmask_b32_e64 v42, 0, v42, s25
    dd 0xd5010026, 0x006a4c80    ; 039d8: v_cndmask_b32_e64 v38, 0, v38, s26
    dd 0xbfc0000b    ; 039e0: s_wait_loadcnt 0xb
    dd 0xd5010063, 0x007a8c80    ; 039e4: v_cndmask_b32_e64 v99, 0, v70, s30
    dd 0xbfc0000a    ; 039ec: s_wait_loadcnt 0xa
    dd 0xd5010064, 0x00769480    ; 039f0: v_cndmask_b32_e64 v100, 0, v74, s29
    dd 0xbfc00009    ; 039f8: s_wait_loadcnt 0x9
    dd 0xd5010065, 0x00729c80    ; 039fc: v_cndmask_b32_e64 v101, 0, v78, s28
    dd 0xbfc00007    ; 03a04: s_wait_loadcnt 0x7
    dd 0xcf249080, 0x1b520080, 0x67030366    ; 03a08: v_dual_cndmask_b32 v102, 0, v82, s27 :: v_dual_cndmask_b32 v103, 0, v3, s3
    dd 0xbfc00006    ; 03a14: s_wait_loadcnt 0x6
    dd 0xd5010068, 0x00120e80    ; 03a18: v_cndmask_b32_e64 v104, 0, v7, s4
    dd 0xbfc00005    ; 03a20: s_wait_loadcnt 0x5
    dd 0xd5010069, 0x00161680    ; 03a24: v_cndmask_b32_e64 v105, 0, v11, s5
    dd 0xbfc00003    ; 03a2c: s_wait_loadcnt 0x3
    dd 0xcf249080, 0x06130080, 0x6b07296a    ; 03a30: v_dual_cndmask_b32 v106, 0, v19, s6 :: v_dual_cndmask_b32 v107, 0, v41, s7
    dd 0xbfc00002    ; 03a3c: s_wait_loadcnt 0x2
    dd 0xd501006c, 0x00225a80    ; 03a40: v_cndmask_b32_e64 v108, 0, v45, s8
    dd 0xbfc00001    ; 03a48: s_wait_loadcnt 0x1
    dd 0xcf249080, 0x09310080, 0x030b036d    ; 03a4c: v_dual_cndmask_b32 v109, 0, v49, s9 :: v_dual_cndmask_b32 v3, 0, v3, s11
    dd 0xbfc00000    ; 03a58: s_wait_loadcnt 0x0
    dd 0xcf249080, 0x0c070080, 0x6e0a3907    ; 03a5c: v_dual_cndmask_b32 v7, 0, v7, s12 :: v_dual_cndmask_b32 v110, 0, v57, s10
    dd 0xd501000b, 0x00361680    ; 03a68: v_cndmask_b32_e64 v11, 0, v11, s13
    dd 0xcf249080, 0x0e130080, 0x290f2913    ; 03a70: v_dual_cndmask_b32 v19, 0, v19, s14 :: v_dual_cndmask_b32 v41, 0, v41, s15
    dd 0xd501002d, 0x00425a80    ; 03a7c: v_cndmask_b32_e64 v45, 0, v45, s16
    dd 0xd5010031, 0x00466280    ; 03a84: v_cndmask_b32_e64 v49, 0, v49, s17
    dd 0xcf249080, 0x12390080, 0x6f1f4239    ; 03a8c: v_dual_cndmask_b32 v57, 0, v57, s18 :: v_dual_cndmask_b32 v111, 0, v66, s31
    dd 0xd5010070, 0x00867c80    ; 03a98: v_cndmask_b32_e64 v112, 0, v62, s33
    dd 0xd5010071, 0x008a7480    ; 03aa0: v_cndmask_b32_e64 v113, 0, v58, s34
    dd 0xd5010072, 0x008e6c80    ; 03aa8: v_cndmask_b32_e64 v114, 0, v54, s35
    dd 0xd5010052, 0x0092a480    ; 03ab0: v_cndmask_b32_e64 v82, 0, v82, s36
    dd 0xd501004e, 0x00969c80    ; 03ab8: v_cndmask_b32_e64 v78, 0, v78, s37
    dd 0xd501004a, 0x009a9480    ; 03ac0: v_cndmask_b32_e64 v74, 0, v74, s38
    dd 0xd5010046, 0x009e8c80    ; 03ac8: v_cndmask_b32_e64 v70, 0, v70, s39
    dd 0xd5010042, 0x00a28480    ; 03ad0: v_cndmask_b32_e64 v66, 0, v66, s40
    dd 0xd501003e, 0x00a67c80    ; 03ad8: v_cndmask_b32_e64 v62, 0, v62, s41
    dd 0xd501003a, 0x00aa7480    ; 03ae0: v_cndmask_b32_e64 v58, 0, v58, s42
    dd 0xcf249080, 0x2b360080, 0x73133336    ; 03ae8: v_dual_cndmask_b32 v54, 0, v54, s43 :: v_dual_cndmask_b32 v115, 0, v51, s19
    dd 0xd5010074, 0x00525e80    ; 03af4: v_cndmask_b32_e64 v116, 0, v47, s20
    dd 0xd5010075, 0x00565680    ; 03afc: v_cndmask_b32_e64 v117, 0, v43, s21
    dd 0xd5010076, 0x005a4e80    ; 03b04: v_cndmask_b32_e64 v118, 0, v39, s22
    dd 0xd5010033, 0x005e6680    ; 03b0c: v_cndmask_b32_e64 v51, 0, v51, s23
    dd 0xd501002f, 0x00625e80    ; 03b14: v_cndmask_b32_e64 v47, 0, v47, s24
    dd 0xd501002b, 0x00665680    ; 03b1c: v_cndmask_b32_e64 v43, 0, v43, s25
    dd 0xd5010027, 0x006a4e80    ; 03b24: v_cndmask_b32_e64 v39, 0, v39, s26
    dd 0xd5010077, 0x006ea680    ; 03b2c: v_cndmask_b32_e64 v119, 0, v83, s27
    dd 0xd5010078, 0x00729e80    ; 03b34: v_cndmask_b32_e64 v120, 0, v79, s28
    dd 0xd5010079, 0x00769680    ; 03b3c: v_cndmask_b32_e64 v121, 0, v75, s29
    dd 0xd501007a, 0x007a8e80    ; 03b44: v_cndmask_b32_e64 v122, 0, v71, s30
    dd 0xd501007b, 0x007e8680    ; 03b4c: v_cndmask_b32_e64 v123, 0, v67, s31
    dd 0xd501007c, 0x00867e80    ; 03b54: v_cndmask_b32_e64 v124, 0, v63, s33
    dd 0xd501007d, 0x008a7680    ; 03b5c: v_cndmask_b32_e64 v125, 0, v59, s34
    dd 0xd501007e, 0x008e6e80    ; 03b64: v_cndmask_b32_e64 v126, 0, v55, s35
    dd 0xd5010053, 0x0092a680    ; 03b6c: v_cndmask_b32_e64 v83, 0, v83, s36
    dd 0xd501004f, 0x00969e80    ; 03b74: v_cndmask_b32_e64 v79, 0, v79, s37
    dd 0xd501004b, 0x009a9680    ; 03b7c: v_cndmask_b32_e64 v75, 0, v75, s38
    dd 0xd5010047, 0x009e8e80    ; 03b84: v_cndmask_b32_e64 v71, 0, v71, s39
    dd 0xd5010043, 0x00a28680    ; 03b8c: v_cndmask_b32_e64 v67, 0, v67, s40
    dd 0xd501003f, 0x00a67e80    ; 03b94: v_cndmask_b32_e64 v63, 0, v63, s41
    dd 0xd501003b, 0x00aa7680    ; 03b9c: v_cndmask_b32_e64 v59, 0, v59, s42
    dd 0xcf249080, 0x2b370080, 0x7f133437    ; 03ba4: v_dual_cndmask_b32 v55, 0, v55, s43 :: v_dual_cndmask_b32 v127, 0, v52, s19
    dd 0xd5010080, 0x00526080    ; 03bb0: v_cndmask_b32_e64 v128, 0, v48, s20
    dd 0xd5010081, 0x00565880    ; 03bb8: v_cndmask_b32_e64 v129, 0, v44, s21
    dd 0xd5010082, 0x005a5080    ; 03bc0: v_cndmask_b32_e64 v130, 0, v40, s22
    dd 0xd5010034, 0x005e6880    ; 03bc8: v_cndmask_b32_e64 v52, 0, v52, s23
    dd 0xd5010030, 0x00626080    ; 03bd0: v_cndmask_b32_e64 v48, 0, v48, s24
    dd 0xd501002c, 0x00665880    ; 03bd8: v_cndmask_b32_e64 v44, 0, v44, s25
    dd 0xd5010028, 0x006a5080    ; 03be0: v_cndmask_b32_e64 v40, 0, v40, s26
    dd 0xd5010083, 0x006ea880    ; 03be8: v_cndmask_b32_e64 v131, 0, v84, s27
    dd 0xd5010084, 0x0072a080    ; 03bf0: v_cndmask_b32_e64 v132, 0, v80, s28
    dd 0xd5010085, 0x00769880    ; 03bf8: v_cndmask_b32_e64 v133, 0, v76, s29
    dd 0xd5010086, 0x007a9080    ; 03c00: v_cndmask_b32_e64 v134, 0, v72, s30
    dd 0xd5010087, 0x007e8880    ; 03c08: v_cndmask_b32_e64 v135, 0, v68, s31
    dd 0xd5010088, 0x00868080    ; 03c10: v_cndmask_b32_e64 v136, 0, v64, s33
    dd 0xd5010089, 0x008a7880    ; 03c18: v_cndmask_b32_e64 v137, 0, v60, s34
    dd 0xd501008a, 0x008e7080    ; 03c20: v_cndmask_b32_e64 v138, 0, v56, s35
    dd 0xd5010054, 0x0092a880    ; 03c28: v_cndmask_b32_e64 v84, 0, v84, s36
    dd 0xd5010050, 0x0096a080    ; 03c30: v_cndmask_b32_e64 v80, 0, v80, s37
    dd 0xd501004c, 0x009a9880    ; 03c38: v_cndmask_b32_e64 v76, 0, v76, s38
    dd 0xd5010048, 0x009e9080    ; 03c40: v_cndmask_b32_e64 v72, 0, v72, s39
    dd 0xd5010044, 0x00a28880    ; 03c48: v_cndmask_b32_e64 v68, 0, v68, s40
    dd 0xd5010040, 0x00a68080    ; 03c50: v_cndmask_b32_e64 v64, 0, v64, s41
    dd 0xd501003c, 0x00aa7880    ; 03c58: v_cndmask_b32_e64 v60, 0, v60, s42
    dd 0xcf250080, 0x2b380168, 0x67006738    ; 03c60: v_dual_cndmask_b32 v56, 0, v56, s43 :: v_dual_add_nc_u32 v103, v104, v103
    dd 0x4a060707    ; 03c6c: v_add_nc_u32_e32 v3, v7, v3
    dd 0xd6550007, 0x0582bf57    ; 03c70: v_add3_u32 v7, v87, v95, v96
    dd 0xd6550026, 0x04aa4d5c    ; 03c78: v_add3_u32 v38, v92, v38, v42
    dd 0x4a54e571    ; 03c80: v_add_nc_u32_e32 v42, v113, v114
    dd 0x4a6c6d3a    ; 03c84: v_add_nc_u32_e32 v54, v58, v54
    dd 0xd655003a, 0x05d6ed58    ; 03c88: v_add3_u32 v58, v88, v118, v117
    dd 0xd6550027, 0x04ae4f5d    ; 03c90: v_add3_u32 v39, v93, v39, v43
    dd 0xcf41017d, 0x007e013b, 0x3700372b    ; 03c98: v_dual_add_nc_u32 v43, v125, v126 :: v_dual_add_nc_u32 v55, v59, v55
    dd 0xd655003b, 0x06070559    ; 03ca4: v_add3_u32 v59, v89, v130, v129
    dd 0xd6550028, 0x04b2515e    ; 03cac: v_add3_u32 v40, v94, v40, v44
    dd 0xcf410189, 0x008a013c, 0x3800382c    ; 03cb4: v_dual_add_nc_u32 v44, v137, v138 :: v_dual_add_nc_u32 v56, v60, v56
    dd 0xd655003c, 0x05aad367    ; 03cc0: v_add3_u32 v60, v103, v105, v106
    dd 0xd6550003, 0x044e1703    ; 03cc8: v_add3_u32 v3, v3, v11, v19
    dd 0xd6550007, 0x058ac307    ; 03cd0: v_add3_u32 v7, v7, v97, v98
    dd 0xd655000b, 0x04ca5d26    ; 03cd8: v_add3_u32 v11, v38, v46, v50
    dd 0xd6550013, 0x05bee12a    ; 03ce0: v_add3_u32 v19, v42, v112, v111
    dd 0xd6550026, 0x050a7d36    ; 03ce8: v_add3_u32 v38, v54, v62, v66
    dd 0xd655002a, 0x05cee93a    ; 03cf0: v_add3_u32 v42, v58, v116, v115
    dd 0xd6550027, 0x04ce5f27    ; 03cf8: v_add3_u32 v39, v39, v47, v51
    dd 0xd655002b, 0x05eef92b    ; 03d00: v_add3_u32 v43, v43, v124, v123
    dd 0xd655002e, 0x050e7f37    ; 03d08: v_add3_u32 v46, v55, v63, v67
    dd 0xd655002f, 0x05ff013b    ; 03d10: v_add3_u32 v47, v59, v128, v127
    dd 0xd6550028, 0x04d26128    ; 03d18: v_add3_u32 v40, v40, v48, v52
    dd 0xd655002c, 0x061f112c    ; 03d20: v_add3_u32 v44, v44, v136, v135
    dd 0xd6550030, 0x05128138    ; 03d28: v_add3_u32 v48, v56, v64, v68
    dd 0xd6550032, 0x05b2d73c    ; 03d30: v_add3_u32 v50, v60, v107, v108
    dd 0xd6550003, 0x04b65303    ; 03d38: v_add3_u32 v3, v3, v41, v45
    dd 0x365216ff, 0x00ff00ff    ; 03d40: v_and_b32_e32 v41, 0xff00ff, v11
    dd 0x32161688    ; 03d48: v_lshrrev_b32_e32 v11, 8, v11
    dd 0x365a0eff, 0x00ff00ff    ; 03d4c: v_and_b32_e32 v45, 0xff00ff, v7
    dd 0x320e0e88    ; 03d54: v_lshrrev_b32_e32 v7, 8, v7
    dd 0xd6550013, 0x0592c713    ; 03d58: v_add3_u32 v19, v19, v99, v100
    dd 0xd6550026, 0x052a8d26    ; 03d60: v_add3_u32 v38, v38, v70, v74
    dd 0x36664eff, 0x00ff00ff    ; 03d68: v_and_b32_e32 v51, 0xff00ff, v39
    dd 0xbe8300ff, 0x00ff00ff    ; 03d70: s_mov_b32 s3, 0xff00ff
    dd 0xbf870009    ; 03d78: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf552088, 0x00270003, 0x34402a27    ; 03d7c: v_dual_lshrrev_b32 v39, 8, v39 :: v_dual_bitop2_b32 v52, s3, v42 bitop3:0x40
    dd 0x32545488    ; 03d88: v_lshrrev_b32_e32 v42, 8, v42
    dd 0xd655002b, 0x05e6f52b    ; 03d8c: v_add3_u32 v43, v43, v122, v121
    dd 0xd655002e, 0x052e8f2e    ; 03d94: v_add3_u32 v46, v46, v71, v75
    dd 0x366c50ff, 0x00ff00ff    ; 03d9c: v_and_b32_e32 v54, 0xff00ff, v40
    dd 0xbe8300ff, 0x00ff00ff    ; 03da4: s_mov_b32 s3, 0xff00ff
    dd 0xbf870009    ; 03dac: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf552088, 0x00280003, 0x37402f28    ; 03db0: v_dual_lshrrev_b32 v40, 8, v40 :: v_dual_bitop2_b32 v55, s3, v47 bitop3:0x40
    dd 0x325e5e88    ; 03dbc: v_lshrrev_b32_e32 v47, 8, v47
    dd 0xd655002c, 0x06170d2c    ; 03dc0: v_add3_u32 v44, v44, v134, v133
    dd 0xd6550030, 0x05329130    ; 03dc8: v_add3_u32 v48, v48, v72, v76
    dd 0xd6550032, 0x05badb32    ; 03dd0: v_add3_u32 v50, v50, v109, v110
    dd 0xd6550003, 0x04e66303    ; 03dd8: v_add3_u32 v3, v3, v49, v57
    dd 0x361616ff, 0x00ff00ff    ; 03de0: v_and_b32_e32 v11, 0xff00ff, v11
    dd 0x360e0eff, 0x00ff00ff    ; 03de8: v_and_b32_e32 v7, 0xff00ff, v7
    dd 0xd6550013, 0x059acb13    ; 03df0: v_add3_u32 v19, v19, v101, v102
    dd 0xd6550026, 0x054a9d26    ; 03df8: v_add3_u32 v38, v38, v78, v82
    dd 0x364e4eff, 0x00ff00ff    ; 03e00: v_and_b32_e32 v39, 0xff00ff, v39
    dd 0x365454ff, 0x00ff00ff    ; 03e08: v_and_b32_e32 v42, 0xff00ff, v42
    dd 0xd655002b, 0x05def12b    ; 03e10: v_add3_u32 v43, v43, v120, v119
    dd 0xd655002e, 0x054e9f2e    ; 03e18: v_add3_u32 v46, v46, v79, v83
    dd 0x365050ff, 0x00ff00ff    ; 03e20: v_and_b32_e32 v40, 0xff00ff, v40
    dd 0x365e5eff, 0x00ff00ff    ; 03e28: v_and_b32_e32 v47, 0xff00ff, v47
    dd 0xd655002c, 0x060f092c    ; 03e30: v_add3_u32 v44, v44, v132, v131
    dd 0xd6550030, 0x0552a130    ; 03e38: v_add3_u32 v48, v48, v80, v84
    dd 0x366206ff, 0x00ff00ff    ; 03e40: v_and_b32_e32 v49, 0xff00ff, v3
    dd 0xbe8300ff, 0x00ff00ff    ; 03e48: s_mov_b32 s3, 0xff00ff
    dd 0xbf8704c9    ; 03e50: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_3) | instid1(SALU_CYCLE_1)
    dd 0xcf552088, 0x00030003, 0x38403203    ; 03e54: v_dual_lshrrev_b32 v3, 8, v3 :: v_dual_bitop2_b32 v56, s3, v50 bitop3:0x40
    dd 0x32646488    ; 03e60: v_lshrrev_b32_e32 v50, 8, v50
    dd 0x36724cff, 0x00ff00ff    ; 03e64: v_and_b32_e32 v57, 0xff00ff, v38
    dd 0xbe8300ff, 0x00ff00ff    ; 03e6c: s_mov_b32 s3, 0xff00ff
    dd 0xcf552088, 0x00260003, 0x3a401326    ; 03e74: v_dual_lshrrev_b32 v38, 8, v38 :: v_dual_bitop2_b32 v58, s3, v19 bitop3:0x40
    dd 0xbe8300ff, 0x00ff00ff    ; 03e80: s_mov_b32 s3, 0xff00ff
    dd 0xbf8704a9    ; 03e88: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf552088, 0x00130003, 0x3b402e13    ; 03e8c: v_dual_lshrrev_b32 v19, 8, v19 :: v_dual_bitop2_b32 v59, s3, v46 bitop3:0x40
    dd 0xbe8300ff, 0x00ff00ff    ; 03e98: s_mov_b32 s3, 0xff00ff
    dd 0xcf552088, 0x002e0003, 0x3c402b2e    ; 03ea0: v_dual_lshrrev_b32 v46, 8, v46 :: v_dual_bitop2_b32 v60, s3, v43 bitop3:0x40
    dd 0xbe8300ff, 0x00ff00ff    ; 03eac: s_mov_b32 s3, 0xff00ff
    dd 0xbf8704c9    ; 03eb4: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_3) | instid1(SALU_CYCLE_1)
    dd 0xcf552088, 0x002b0003, 0x3e40302b    ; 03eb8: v_dual_lshrrev_b32 v43, 8, v43 :: v_dual_bitop2_b32 v62, s3, v48 bitop3:0x40
    dd 0x32606088    ; 03ec4: v_lshrrev_b32_e32 v48, 8, v48
    dd 0x367e58ff, 0x00ff00ff    ; 03ec8: v_and_b32_e32 v63, 0xff00ff, v44
    dd 0xbe8300ff, 0x00ff00ff    ; 03ed0: s_mov_b32 s3, 0xff00ff
    dd 0xcf552088, 0x002c0003, 0x0340032c    ; 03ed8: v_dual_lshrrev_b32 v44, 8, v44 :: v_dual_bitop2_b32 v3, s3, v3 bitop3:0x40
    dd 0x366464ff, 0x00ff00ff    ; 03ee4: v_and_b32_e32 v50, 0xff00ff, v50
    dd 0xd6550029, 0x04c65339    ; 03eec: v_add3_u32 v41, v57, v41, v49
    dd 0x364c4cff, 0x00ff00ff    ; 03ef4: v_and_b32_e32 v38, 0xff00ff, v38
    dd 0xd655002d, 0x04e25b3a    ; 03efc: v_add3_u32 v45, v58, v45, v56
    dd 0x362626ff, 0x00ff00ff    ; 03f04: v_and_b32_e32 v19, 0xff00ff, v19
    dd 0xd6550031, 0x04eeb533    ; 03f0c: v_add3_u32 v49, v51, v90, v59
    dd 0x365c5cff, 0x00ff00ff    ; 03f14: v_and_b32_e32 v46, 0xff00ff, v46
    dd 0xd6550033, 0x04f2ab34    ; 03f1c: v_add3_u32 v51, v52, v85, v60
    dd 0x365656ff, 0x00ff00ff    ; 03f24: v_and_b32_e32 v43, 0xff00ff, v43
    dd 0xd6550034, 0x04fab736    ; 03f2c: v_add3_u32 v52, v54, v91, v62
    dd 0x366060ff, 0x00ff00ff    ; 03f34: v_and_b32_e32 v48, 0xff00ff, v48
    dd 0xd6550036, 0x04fead37    ; 03f3c: v_add3_u32 v54, v55, v86, v63
    dd 0x365858ff, 0x00ff00ff    ; 03f44: v_and_b32_e32 v44, 0xff00ff, v44
    dd 0xd6550003, 0x040e1726    ; 03f4c: v_add3_u32 v3, v38, v11, v3
    dd 0xd6550007, 0x04ca0f13    ; 03f54: v_add3_u32 v7, v19, v7, v50
    dd 0xd655000b, 0x04ba9b27    ; 03f5c: v_add3_u32 v11, v39, v77, v46
    dd 0xd6550013, 0x04ae6b2a    ; 03f64: v_add3_u32 v19, v42, v53, v43
    dd 0xd6550027, 0x04c2a328    ; 03f6c: v_add3_u32 v39, v40, v81, v48
    dd 0xd655002b, 0x04b2932f    ; 03f74: v_add3_u32 v43, v47, v73, v44
    dd 0xbe8300ff, 0x000003ff    ; 03f7c: s_mov_b32 s3, 0x3ff
    dd 0xbf8704a9    ; 03f84: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf552090, 0x00290003, 0x26402928    ; 03f88: v_dual_lshrrev_b32 v40, 16, v41 :: v_dual_bitop2_b32 v38, s3, v41 bitop3:0x40
    dd 0xbe8300ff, 0x000003ff    ; 03f94: s_mov_b32 s3, 0x3ff
    dd 0xcf552090, 0x00310003, 0x2a40312c    ; 03f9c: v_dual_lshrrev_b32 v44, 16, v49 :: v_dual_bitop2_b32 v42, s3, v49 bitop3:0x40
    dd 0xbe8300ff, 0x000003ff    ; 03fa8: s_mov_b32 s3, 0x3ff
    dd 0xbf8704b9    ; 03fb0: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf552090, 0x00340003, 0x2e40342f    ; 03fb4: v_dual_lshrrev_b32 v47, 16, v52 :: v_dual_bitop2_b32 v46, s3, v52 bitop3:0x40
    dd 0x36605aff, 0x000003ff    ; 03fc0: v_and_b32_e32 v48, 0x3ff, v45
    dd 0xbe8300ff, 0x000003ff    ; 03fc8: s_mov_b32 s3, 0x3ff
    dd 0xcf552090, 0x002d0003, 0x3240332d    ; 03fd0: v_dual_lshrrev_b32 v45, 16, v45 :: v_dual_bitop2_b32 v50, s3, v51 bitop3:0x40
    dd 0xbe8300ff, 0x000003ff    ; 03fdc: s_mov_b32 s3, 0x3ff
    dd 0xbf8704b9    ; 03fe4: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf552090, 0x00330003, 0x35403633    ; 03fe8: v_dual_lshrrev_b32 v51, 16, v51 :: v_dual_bitop2_b32 v53, s3, v54 bitop3:0x40
    dd 0x326c6c90    ; 03ff4: v_lshrrev_b32_e32 v54, 16, v54
    dd 0xbe8300ff, 0x000003ff    ; 03ff8: s_mov_b32 s3, 0x3ff
    dd 0xcf41208f, 0x00260003, 0x38400337    ; 04000: v_dual_add_nc_u32 v55, 15, v38 :: v_dual_bitop2_b32 v56, s3, v3 bitop3:0x40
    dd 0xcf41508f, 0x00280090, 0x3a000339    ; 0400c: v_dual_add_nc_u32 v57, 15, v40 :: v_dual_lshrrev_b32 v58, 16, v3
    dd 0xbe8300ff, 0x000003ff    ; 04018: s_mov_b32 s3, 0x3ff
    dd 0xbf8704b9    ; 04020: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf41208f, 0x002a0003, 0x3c400b3b    ; 04024: v_dual_add_nc_u32 v59, 15, v42 :: v_dual_bitop2_b32 v60, s3, v11 bitop3:0x40
    dd 0xcf41508f, 0x002c0090, 0x3f000b3e    ; 04030: v_dual_add_nc_u32 v62, 15, v44 :: v_dual_lshrrev_b32 v63, 16, v11
    dd 0xbe8300ff, 0x000003ff    ; 0403c: s_mov_b32 s3, 0x3ff
    dd 0xcf41208f, 0x002e0003, 0x42402740    ; 04044: v_dual_add_nc_u32 v64, 15, v46 :: v_dual_bitop2_b32 v66, s3, v39 bitop3:0x40
    dd 0x4a5e5e8f    ; 04050: v_add_nc_u32_e32 v47, 15, v47
    dd 0x32864e90    ; 04054: v_lshrrev_b32_e32 v67, 16, v39
    dd 0xd6560026, 0x04c12129    ; 04058: v_lshl_or_b32 v38, v41, 16, v48
    dd 0x36880eff, 0x000003ff    ; 04060: v_and_b32_e32 v68, 0x3ff, v7
    dd 0xd6570028, 0x04b5ff29, 0x03ff0000    ; 04068: v_and_or_b32 v40, v41, 0x3ff0000, v45
    dd 0x320e0e90    ; 04074: v_lshrrev_b32_e32 v7, 16, v7
    dd 0xd656002a, 0x04c92131    ; 04078: v_lshl_or_b32 v42, v49, 16, v50
    dd 0x365226ff, 0x000003ff    ; 04080: v_and_b32_e32 v41, 0x3ff, v19
    dd 0xd657002c, 0x04cdff31, 0x03ff0000    ; 04088: v_and_or_b32 v44, v49, 0x3ff0000, v51
    dd 0x32262690    ; 04094: v_lshrrev_b32_e32 v19, 16, v19
    dd 0xd656002e, 0x04d52134    ; 04098: v_lshl_or_b32 v46, v52, 16, v53
    dd 0x365a56ff, 0x000003ff    ; 040a0: v_and_b32_e32 v45, 0x3ff, v43
    dd 0xd6570030, 0x04d9ff34, 0x03ff0000    ; 040a8: v_and_or_b32 v48, v52, 0x3ff0000, v54
    dd 0x32565690    ; 040b4: v_lshrrev_b32_e32 v43, 16, v43
    dd 0xcf550084, 0x0037008f, 0x33003831    ; 040b8: v_dual_lshrrev_b32 v49, 4, v55 :: v_dual_add_nc_u32 v51, 15, v56
    dd 0xcf550084, 0x0039008f, 0x37003a35    ; 040c4: v_dual_lshrrev_b32 v53, 4, v57 :: v_dual_add_nc_u32 v55, 15, v58
    dd 0xcf550084, 0x003b008f, 0x3b003c39    ; 040d0: v_dual_lshrrev_b32 v57, 4, v59 :: v_dual_add_nc_u32 v59, 15, v60
    dd 0xcf550084, 0x003e008f, 0x3f003f3e    ; 040dc: v_dual_lshrrev_b32 v62, 4, v62 :: v_dual_add_nc_u32 v63, 15, v63
    dd 0xcf550084, 0x0040008f, 0x42004240    ; 040e8: v_dual_lshrrev_b32 v64, 4, v64 :: v_dual_add_nc_u32 v66, 15, v66
    dd 0x328c5e84    ; 040f4: v_lshrrev_b32_e32 v70, 4, v47
    dd 0x4a5e868f    ; 040f8: v_add_nc_u32_e32 v47, 15, v67
    dd 0xd6560032, 0x05112103    ; 040fc: v_lshl_or_b32 v50, v3, 16, v68
    dd 0xd6570034, 0x041dff03, 0x03ff0000    ; 04104: v_and_or_b32 v52, v3, 0x3ff0000, v7
    dd 0xd6560036, 0x04a5210b    ; 04110: v_lshl_or_b32 v54, v11, 16, v41
    dd 0xd6570038, 0x044dff0b, 0x03ff0000    ; 04118: v_and_or_b32 v56, v11, 0x3ff0000, v19
    dd 0xd656003a, 0x04b52127    ; 04124: v_lshl_or_b32 v58, v39, 16, v45
    dd 0xd657003c, 0x04adff27, 0x03ff0000    ; 0412c: v_and_or_b32 v60, v39, 0x3ff0000, v43
    dd 0x32066684    ; 04138: v_lshrrev_b32_e32 v3, 4, v51
    dd 0x320e6e84    ; 0413c: v_lshrrev_b32_e32 v7, 4, v55
    dd 0x32167684    ; 04140: v_lshrrev_b32_e32 v11, 4, v59
    dd 0xcf555084, 0x003f0084, 0x27004213    ; 04144: v_dual_lshrrev_b32 v19, 4, v63 :: v_dual_lshrrev_b32 v39, 4, v66
    dd 0xbf870094    ; 04150: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf550084, 0x002f0103, 0x03003129    ; 04154: v_dual_lshrrev_b32 v41, 4, v47 :: v_dual_add_nc_u32 v3, v3, v49
    dd 0x4a566b03    ; 04160: v_add_nc_u32_e32 v43, v3, v53
    dd 0xbf870091    ; 04164: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a0e0f2b    ; 04168: v_add_nc_u32_e32 v7, v43, v7
    dd 0x4a5a7307    ; 0416c: v_add_nc_u32_e32 v45, v7, v57
    dd 0xbf870091    ; 04170: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a16172d    ; 04174: v_add_nc_u32_e32 v11, v45, v11
    dd 0x4a5e7d0b    ; 04178: v_add_nc_u32_e32 v47, v11, v62
    dd 0xbf870091    ; 0417c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a26272f    ; 04180: v_add_nc_u32_e32 v19, v47, v19
    dd 0x4a768113    ; 04184: v_add_nc_u32_e32 v59, v19, v64
    dd 0xbf870091    ; 04188: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a7c4f3b    ; 0418c: v_add_nc_u32_e32 v62, v59, v39
    dd 0xd6550027, 0x04a68d3e    ; 04190: v_add3_u32 v39, v62, v70, v41
    dd 0xbf870091    ; 04198: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a524efa, 0xff091127    ; 0419c: v_add_nc_u32_dpp v41, v39, v39 row_shr:1 row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0x4a5252fa, 0xff091229    ; 041a4: v_add_nc_u32_dpp v41, v41, v41 row_shr:2 row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0xbf870091    ; 041ac: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a5252fa, 0xff091429    ; 041b0: v_add_nc_u32_dpp v41, v41, v41 row_shr:4 row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0x4a5252fa, 0xff091829    ; 041b8: v_add_nc_u32_dpp v41, v41, v41 row_shr:8 row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0xbf870091    ; 041c0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd7600003, 0x02011f29    ; 041c4: v_readlane_b32 s3, v41, 15
    dd 0xd5010033, 0x01a80680    ; 041cc: v_cndmask_b32_e64 v51, 0, s3, vcc_lo
    dd 0xbf870091    ; 041d4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a526729    ; 041d8: v_add_nc_u32_e32 v41, v41, v51
    dd 0x4c4e4f29    ; 041dc: v_sub_nc_u32_e32 v39, v41, v39
    dd 0xd7600003, 0x02013f29    ; 041e0: v_readlane_b32 s3, v41, 31
    dd 0xbf870002    ; 041e8: s_delay_alu instid0(VALU_DEP_2)
    dd 0xcf410127, 0x00310127, 0x29000333    ; 041ec: v_dual_add_nc_u32 v51, v39, v49 :: v_dual_add_nc_u32 v41, v39, v3
    dd 0x4a6a5727    ; 041f8: v_add_nc_u32_e32 v53, v39, v43
    dd 0xcf410127, 0x00070127, 0x37002d2b    ; 041fc: v_dual_add_nc_u32 v43, v39, v7 :: v_dual_add_nc_u32 v55, v39, v45
    dd 0xbf882f9f    ; 04208: s_wait_alu depctr_va_vdst(2)
    dd 0xd938e0c0, 0x0032263d    ; 0420c: ds_store_2addr_b64 v61, v[38:39], v[50:51] offset0:192 offset1:224
    dd 0x4a5a1727    ; 04214: v_add_nc_u32_e32 v45, v39, v11
    dd 0xbf882f9f    ; 04218: s_wait_alu depctr_va_vdst(2)
    dd 0xd9382000, 0x00342841    ; 0421c: ds_store_2addr_b64 v65, v[40:41], v[52:53] offset1:32
    dd 0x4a725f27    ; 04224: v_add_nc_u32_e32 v57, v39, v47
    dd 0xbf882f9f    ; 04228: s_wait_alu depctr_va_vdst(2)
    dd 0xd9386040, 0x00362a41    ; 0422c: ds_store_2addr_b64 v65, v[42:43], v[54:55] offset0:64 offset1:96
    dd 0x4a5e2727    ; 04234: v_add_nc_u32_e32 v47, v39, v19
    dd 0xcf410127, 0x003b0127, 0x31003e3b    ; 04238: v_dual_add_nc_u32 v59, v39, v59 :: v_dual_add_nc_u32 v49, v39, v62
    dd 0xbf882f9f    ; 04244: s_wait_alu depctr_va_vdst(2)
    dd 0xd938a080, 0x00382c41    ; 04248: ds_store_2addr_b64 v65, v[44:45], v[56:57] offset0:128 offset1:160
    dd 0xbf880f9f    ; 04250: s_wait_alu depctr_va_vdst(0)
    dd 0xd938e0c0, 0x003a2e41    ; 04254: ds_store_2addr_b64 v65, v[46:47], v[58:59] offset0:192 offset1:224
    dd 0xbf88ff83    ; 0425c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a7a8d31    ; 04260: v_add_nc_u32_e32 v61, v49, v70
    dd 0xbf880f9f    ; 04264: s_wait_alu depctr_va_vdst(0)
    dd 0xd9382000, 0x003c3045    ; 04268: ds_store_2addr_b64 v69, v[48:49], v[60:61] offset1:32
    dd 0xbfc50000    ; 04270: s_wait_xcnt 0x0
    dd 0xbe842000    ; 04274: s_and_saveexec_b32 s4, s0
    dd 0xbf870009    ; 04278: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8d04047e    ; 0427c: s_xor_b32 s4, exec_lo, s4
    dd 0xbfa50008    ; 04280: s_cbranch_execz 8
    dd 0xbf068042    ; 04284: s_cmp_eq_u32 s66, 0
    dd 0x7e060280    ; 04288: v_mov_b32_e32 v3, 0
    dd 0x980580c1    ; 0428c: s_cselect_b32 s5, -1, 0
    dd 0x7e0e0203    ; 04290: v_mov_b32_e32 v7, s3
    dd 0x8b2c7e05    ; 04294: s_and_b32 s44, s5, exec_lo
    dd 0xbf880f9f    ; 04298: s_wait_alu depctr_va_vdst(0)
    dd 0xd834ba00, 0x00000703    ; 0429c: ds_store_b32 v3, v7 offset:47616
    dd 0x8c7e047e    ; 042a4: s_or_b32 exec_lo, exec_lo, s4
    dd 0xbfa00019    ; 042a8: s_branch 25
    dd 0x8b008f72    ; 042ac: s_and_b32 s0, ttmp6, 15
    dd 0x9301ff72, 0x0004000c    ; 042b0: s_bfe_u32 s1, ttmp6, 0x4000c
    dd 0xbf870499    ; 042b8: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x81018101    ; 042bc: s_add_co_i32 s1, s1, 1
    dd 0x96010175    ; 042c0: s_mul_i32 s1, ttmp9, s1
    dd 0xbf8704b9    ; 042c4: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0x81000100    ; 042c8: s_add_co_i32 s0, s0, s1
    dd 0xbf068002    ; 042cc: s_cmp_eq_u32 s2, 0
    dd 0x98000075    ; 042d0: s_cselect_b32 s0, ttmp9, s0
    dd 0x38000000    ; 042d4: v_or_b32_e32 v0, s0, v0
    dd 0xbe80007e    ; 042d8: s_mov_b32 s0, exec_lo
    dd 0xbf870001    ; 042dc: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d940080    ; 042e0: v_cmpx_eq_u32_e32 0, v0
    dd 0xbfa52113    ; 042e4: s_cbranch_execz 8467
    dd 0xca100080, 0x000000c1    ; 042e8: v_dual_mov_b32 v0, 0 :: v_dual_mov_b32 v1, -1
    dd 0xbf880f9f    ; 042f0: s_wait_alu depctr_va_vdst(0)
    dd 0xee068040, 0x00800000, 0x00000000    ; 042f4: global_store_b32 v0, v1, s[64:65]
    dd 0xbfb60003    ; 04300: s_sendmsg sendmsg(MSG_DEALLOC_VGPRS)
    dd 0xbfb00000    ; 04304: s_endpgm
    dd 0xbeae00c1    ; 04308: s_mov_b32 s46, -1
    dd 0xbeac0080    ; 0430c: s_mov_b32 s44, 0
    dd 0x8b6a2e7e    ; 04310: s_and_b32 vcc_lo, exec_lo, s46
    dd 0xbfa30261    ; 04314: s_cbranch_vccz 609
    dd 0xbf88ff83    ; 04318: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf850007    ; 0431c: s_clause 0x7
    dd 0xee05007c, 0x00000003, 0x000a8024    ; 04320: global_load_b32 v3, v[36:37], off offset:2688
    dd 0xee05007c, 0x00000007, 0x00090024    ; 0432c: global_load_b32 v7, v[36:37], off offset:2304
    dd 0xee05007c, 0x0000000b, 0x00078024    ; 04338: global_load_b32 v11, v[36:37], off offset:1920
    dd 0xee05007c, 0x00000013, 0x00060024    ; 04344: global_load_b32 v19, v[36:37], off offset:1536
    dd 0xee05007c, 0x00000026, 0x00048024    ; 04350: global_load_b32 v38, v[36:37], off offset:1152
    dd 0xee05007c, 0x00000027, 0x00030024    ; 0435c: global_load_b32 v39, v[36:37], off offset:768
    dd 0xee05007c, 0x00000028, 0x00018024    ; 04368: global_load_b32 v40, v[36:37], off offset:384
    dd 0xee05007c, 0x00000029, 0x00000024    ; 04374: global_load_b32 v41, v[36:37], off
    dd 0x7c92008f    ; 04380: v_cmp_lt_u32_e32 vcc_lo, 15, v0
    dd 0xbfc50000    ; 04384: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 04388: s_wait_alu depctr_vm_vsrc(0)
    dd 0x30480083    ; 0438c: v_lshlrev_b32_e32 v36, 3, v0
    dd 0x84142dc1    ; 04390: s_lshl_b32 s20, -1, s45
    dd 0x841542c1    ; 04394: s_lshl_b32 s21, -1, s66
    dd 0xbf870099    ; 04398: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xbf0c8715    ; 0439c: s_bitcmp0_b32 s21, 7
    dd 0x4a4a48ff, 0x0000a800    ; 043a0: v_add_nc_u32_e32 v37, 0xa800, v36
    dd 0x4a5448ff, 0x0000b000    ; 043a8: v_add_nc_u32_e32 v42, 0xb000, v36
    dd 0x4a4848ff, 0x0000b800    ; 043b0: v_add_nc_u32_e32 v36, 0xb800, v36
    dd 0x980380c1    ; 043b8: s_cselect_b32 s3, -1, 0
    dd 0xbf0c8615    ; 043bc: s_bitcmp0_b32 s21, 6
    dd 0xbfc0000c    ; 043c0: s_wait_loadcnt 0xc
    dd 0xcf249080, 0x03220080, 0x2c03232b    ; 043c4: v_dual_cndmask_b32 v43, 0, v34, s3 :: v_dual_cndmask_b32 v44, 0, v35, s3
    dd 0x980480c1    ; 043d0: s_cselect_b32 s4, -1, 0
    dd 0xbf0c8515    ; 043d4: s_bitcmp0_b32 s21, 5
    dd 0xcf249080, 0x04200080, 0x2e04212d    ; 043d8: v_dual_cndmask_b32 v45, 0, v32, s4 :: v_dual_cndmask_b32 v46, 0, v33, s4
    dd 0x980580c1    ; 043e4: s_cselect_b32 s5, -1, 0
    dd 0xbf0c8415    ; 043e8: s_bitcmp0_b32 s21, 4
    dd 0xcf249080, 0x051e0080, 0x30051f2f    ; 043ec: v_dual_cndmask_b32 v47, 0, v30, s5 :: v_dual_cndmask_b32 v48, 0, v31, s5
    dd 0x980680c1    ; 043f8: s_cselect_b32 s6, -1, 0
    dd 0xbf0c8315    ; 043fc: s_bitcmp0_b32 s21, 3
    dd 0xcf249080, 0x061c0080, 0x32061d31    ; 04400: v_dual_cndmask_b32 v49, 0, v28, s6 :: v_dual_cndmask_b32 v50, 0, v29, s6
    dd 0x980780c1    ; 0440c: s_cselect_b32 s7, -1, 0
    dd 0xbf0c8215    ; 04410: s_bitcmp0_b32 s21, 2
    dd 0xcf249080, 0x071a0080, 0x34071b33    ; 04414: v_dual_cndmask_b32 v51, 0, v26, s7 :: v_dual_cndmask_b32 v52, 0, v27, s7
    dd 0x980880c1    ; 04420: s_cselect_b32 s8, -1, 0
    dd 0xbf0c8115    ; 04424: s_bitcmp0_b32 s21, 1
    dd 0xcf249080, 0x08180080, 0x36081935    ; 04428: v_dual_cndmask_b32 v53, 0, v24, s8 :: v_dual_cndmask_b32 v54, 0, v25, s8
    dd 0x980980c1    ; 04434: s_cselect_b32 s9, -1, 0
    dd 0xbf0c8015    ; 04438: s_bitcmp0_b32 s21, 0
    dd 0xcf249080, 0x09160080, 0x38091737    ; 0443c: v_dual_cndmask_b32 v55, 0, v22, s9 :: v_dual_cndmask_b32 v56, 0, v23, s9
    dd 0x980a80c1    ; 04448: s_cselect_b32 s10, -1, 0
    dd 0xbf0c8714    ; 0444c: s_bitcmp0_b32 s20, 7
    dd 0xcf249080, 0x0a140080, 0x3a0a1539    ; 04450: v_dual_cndmask_b32 v57, 0, v20, s10 :: v_dual_cndmask_b32 v58, 0, v21, s10
    dd 0x980b80c1    ; 0445c: s_cselect_b32 s11, -1, 0
    dd 0xbf0c8614    ; 04460: s_bitcmp0_b32 s20, 6
    dd 0xcf249080, 0x0b220080, 0x230b2322    ; 04464: v_dual_cndmask_b32 v34, 0, v34, s11 :: v_dual_cndmask_b32 v35, 0, v35, s11
    dd 0xbf870142    ; 04470: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_3) | instid1(VALU_DEP_2)
    dd 0xcf410137, 0x00390138, 0x38003a37    ; 04474: v_dual_add_nc_u32 v55, v55, v57 :: v_dual_add_nc_u32 v56, v56, v58
    dd 0x980c80c1    ; 04480: s_cselect_b32 s12, -1, 0
    dd 0xbf0c8514    ; 04484: s_bitcmp0_b32 s20, 5
    dd 0xcf249080, 0x0c200080, 0x210c2120    ; 04488: v_dual_cndmask_b32 v32, 0, v32, s12 :: v_dual_cndmask_b32 v33, 0, v33, s12
    dd 0xd6550033, 0x04ce6b37    ; 04494: v_add3_u32 v51, v55, v53, v51
    dd 0xd6550034, 0x04d26d38    ; 0449c: v_add3_u32 v52, v56, v54, v52
    dd 0x980d80c1    ; 044a4: s_cselect_b32 s13, -1, 0
    dd 0xbf0c8414    ; 044a8: s_bitcmp0_b32 s20, 4
    dd 0xcf249080, 0x0d1e0080, 0x1f0d1f1e    ; 044ac: v_dual_cndmask_b32 v30, 0, v30, s13 :: v_dual_cndmask_b32 v31, 0, v31, s13
    dd 0xd655002f, 0x04be6333    ; 044b8: v_add3_u32 v47, v51, v49, v47
    dd 0xd6550030, 0x04c26534    ; 044c0: v_add3_u32 v48, v52, v50, v48
    dd 0x980e80c1    ; 044c8: s_cselect_b32 s14, -1, 0
    dd 0xbf0c8314    ; 044cc: s_bitcmp0_b32 s20, 3
    dd 0xcf249080, 0x0e1c0080, 0x1d0e1d1c    ; 044d0: v_dual_cndmask_b32 v28, 0, v28, s14 :: v_dual_cndmask_b32 v29, 0, v29, s14
    dd 0xd655002b, 0x04ae5b2f    ; 044dc: v_add3_u32 v43, v47, v45, v43
    dd 0xd655002c, 0x04b25d30    ; 044e4: v_add3_u32 v44, v48, v46, v44
    dd 0x980f80c1    ; 044ec: s_cselect_b32 s15, -1, 0
    dd 0xbf0c8214    ; 044f0: s_bitcmp0_b32 s20, 2
    dd 0xcf249080, 0x0f1a0080, 0x1b0f1b1a    ; 044f4: v_dual_cndmask_b32 v26, 0, v26, s15 :: v_dual_cndmask_b32 v27, 0, v27, s15
    dd 0x365a56ff, 0x00ff00ff    ; 04500: v_and_b32_e32 v45, 0xff00ff, v43
    dd 0xbe9000ff, 0x00ff00ff    ; 04508: s_mov_b32 s16, 0xff00ff
    dd 0xbf870009    ; 04510: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf552088, 0x002b0010, 0x2e402c2b    ; 04514: v_dual_lshrrev_b32 v43, 8, v43 :: v_dual_bitop2_b32 v46, s16, v44 bitop3:0x40
    dd 0x32585888    ; 04520: v_lshrrev_b32_e32 v44, 8, v44
    dd 0x981080c1    ; 04524: s_cselect_b32 s16, -1, 0
    dd 0xbf0c8114    ; 04528: s_bitcmp0_b32 s20, 1
    dd 0xcf249080, 0x10180080, 0x19101918    ; 0452c: v_dual_cndmask_b32 v24, 0, v24, s16 :: v_dual_cndmask_b32 v25, 0, v25, s16
    dd 0x365656ff, 0x00ff00ff    ; 04538: v_and_b32_e32 v43, 0xff00ff, v43
    dd 0x365858ff, 0x00ff00ff    ; 04540: v_and_b32_e32 v44, 0xff00ff, v44
    dd 0x981180c1    ; 04548: s_cselect_b32 s17, -1, 0
    dd 0xbf0c8014    ; 0454c: s_bitcmp0_b32 s20, 0
    dd 0xcf249080, 0x11160080, 0x17111716    ; 04550: v_dual_cndmask_b32 v22, 0, v22, s17 :: v_dual_cndmask_b32 v23, 0, v23, s17
    dd 0x981280c1    ; 0455c: s_cselect_b32 s18, -1, 0
    dd 0xbf0c8b15    ; 04560: s_bitcmp0_b32 s21, 11
    dd 0xcf249080, 0x12140080, 0x15121514    ; 04564: v_dual_cndmask_b32 v20, 0, v20, s18 :: v_dual_cndmask_b32 v21, 0, v21, s18
    dd 0x981380c1    ; 04570: s_cselect_b32 s19, -1, 0
    dd 0xbf0c8a15    ; 04574: s_bitcmp0_b32 s21, 10
    dd 0xbfc00008    ; 04578: s_wait_loadcnt 0x8
    dd 0xcf249080, 0x13100080, 0x3013112f    ; 0457c: v_dual_cndmask_b32 v47, 0, v16, s19 :: v_dual_cndmask_b32 v48, 0, v17, s19
    dd 0xcf250080, 0x13120116, 0x14001431    ; 04588: v_dual_cndmask_b32 v49, 0, v18, s19 :: v_dual_add_nc_u32 v20, v22, v20
    dd 0x4a2a2b17    ; 04594: v_add_nc_u32_e32 v21, v23, v21
    dd 0x981380c1    ; 04598: s_cselect_b32 s19, -1, 0
    dd 0xbf0c8915    ; 0459c: s_bitcmp0_b32 s21, 9
    dd 0xcf249080, 0x130c0080, 0x17130d16    ; 045a0: v_dual_cndmask_b32 v22, 0, v12, s19 :: v_dual_cndmask_b32 v23, 0, v13, s19
    dd 0xd5010032, 0x004e1c80    ; 045ac: v_cndmask_b32_e64 v50, 0, v14, s19
    dd 0xd6550014, 0x046a3114    ; 045b4: v_add3_u32 v20, v20, v24, v26
    dd 0xd6550015, 0x046e3315    ; 045bc: v_add3_u32 v21, v21, v25, v27
    dd 0x981380c1    ; 045c4: s_cselect_b32 s19, -1, 0
    dd 0xbf0c8815    ; 045c8: s_bitcmp0_b32 s21, 8
    dd 0xcf249080, 0x13080080, 0x19130918    ; 045cc: v_dual_cndmask_b32 v24, 0, v8, s19 :: v_dual_cndmask_b32 v25, 0, v9, s19
    dd 0xd501001a, 0x004e1480    ; 045d8: v_cndmask_b32_e64 v26, 0, v10, s19
    dd 0xd6550014, 0x047a3914    ; 045e0: v_add3_u32 v20, v20, v28, v30
    dd 0xd6550015, 0x047e3b15    ; 045e8: v_add3_u32 v21, v21, v29, v31
    dd 0x981380c1    ; 045f0: s_cselect_b32 s19, -1, 0
    dd 0xbf0c8b14    ; 045f4: s_bitcmp0_b32 s20, 11
    dd 0xcf249080, 0x13040080, 0x1c13051b    ; 045f8: v_dual_cndmask_b32 v27, 0, v4, s19 :: v_dual_cndmask_b32 v28, 0, v5, s19
    dd 0xd501001d, 0x004e0c80    ; 04604: v_cndmask_b32_e64 v29, 0, v6, s19
    dd 0xd6550014, 0x048a4114    ; 0460c: v_add3_u32 v20, v20, v32, v34
    dd 0xd6550015, 0x048e4315    ; 04614: v_add3_u32 v21, v21, v33, v35
    dd 0xbf870004    ; 0461c: s_delay_alu instid0(VALU_DEP_4)
    dd 0xcf410118, 0x001b0119, 0x19001c18    ; 04620: v_dual_add_nc_u32 v24, v24, v27 :: v_dual_add_nc_u32 v25, v25, v28
    dd 0xbe9300ff, 0x00ff00ff    ; 0462c: s_mov_b32 s19, 0xff00ff
    dd 0xbf870483    ; 04634: s_delay_alu instid0(VALU_DEP_3) | instid1(SALU_CYCLE_1)
    dd 0xcf41211a, 0x001d0013, 0x1b40141a    ; 04638: v_dual_add_nc_u32 v26, v26, v29 :: v_dual_bitop2_b32 v27, s19, v20 bitop3:0x40
    dd 0xbe9300ff, 0x00ff00ff    ; 04644: s_mov_b32 s19, 0xff00ff
    dd 0xbf870249    ; 0464c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_3) | instid1(VALU_DEP_4)
    dd 0xcf552088, 0x00140013, 0x1c401514    ; 04650: v_dual_lshrrev_b32 v20, 8, v20 :: v_dual_bitop2_b32 v28, s19, v21 bitop3:0x40
    dd 0x322a2a88    ; 0465c: v_lshrrev_b32_e32 v21, 8, v21
    dd 0xd6550016, 0x04be2d18    ; 04660: v_add3_u32 v22, v24, v22, v47
    dd 0xd6550017, 0x04c22f19    ; 04668: v_add3_u32 v23, v25, v23, v48
    dd 0x362828ff, 0x00ff00ff    ; 04670: v_and_b32_e32 v20, 0xff00ff, v20
    dd 0xd6550018, 0x04c6651a    ; 04678: v_add3_u32 v24, v26, v50, v49
    dd 0xbe9300ff, 0x00ff00ff    ; 04680: s_mov_b32 s19, 0xff00ff
    dd 0xbf8704c9    ; 04688: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_3) | instid1(SALU_CYCLE_1)
    dd 0xcf552088, 0x00160013, 0x15401519    ; 0468c: v_dual_lshrrev_b32 v25, 8, v22 :: v_dual_bitop2_b32 v21, s19, v21 bitop3:0x40
    dd 0x362c2cff, 0x00ff00ff    ; 04698: v_and_b32_e32 v22, 0xff00ff, v22
    dd 0x36342eff, 0x00ff00ff    ; 046a0: v_and_b32_e32 v26, 0xff00ff, v23
    dd 0xbe9300ff, 0x00ff00ff    ; 046a8: s_mov_b32 s19, 0xff00ff
    dd 0xcf552088, 0x00170013, 0x1d401817    ; 046b0: v_dual_lshrrev_b32 v23, 8, v23 :: v_dual_bitop2_b32 v29, s19, v24 bitop3:0x40
    dd 0x363232ff, 0x00ff00ff    ; 046bc: v_and_b32_e32 v25, 0xff00ff, v25
    dd 0xbf870003    ; 046c4: s_delay_alu instid0(VALU_DEP_3)
    dd 0xcf550088, 0x0018011a, 0x1a002d18    ; 046c8: v_dual_lshrrev_b32 v24, 8, v24 :: v_dual_add_nc_u32 v26, v26, v45
    dd 0xbe9300ff, 0x00ff00ff    ; 046d4: s_mov_b32 s19, 0xff00ff
    dd 0xbf870483    ; 046dc: s_delay_alu instid0(VALU_DEP_3) | instid1(SALU_CYCLE_1)
    dd 0xcf41211d, 0x002e0013, 0x1740171d    ; 046e0: v_dual_add_nc_u32 v29, v29, v46 :: v_dual_bitop2_b32 v23, s19, v23 bitop3:0x40
    dd 0x981380c1    ; 046ec: s_cselect_b32 s19, -1, 0
    dd 0xbf8701a2    ; 046f0: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0x363030ff, 0x00ff00ff    ; 046f4: v_and_b32_e32 v24, 0xff00ff, v24
    dd 0xcf249080, 0x13100080, 0x11131110    ; 046fc: v_dual_cndmask_b32 v16, 0, v16, s19 :: v_dual_cndmask_b32 v17, 0, v17, s19
    dd 0xcf250080, 0x13120117, 0x17002b12    ; 04708: v_dual_cndmask_b32 v18, 0, v18, s19 :: v_dual_add_nc_u32 v23, v23, v43
    dd 0xbe9300ff, 0x000001ff    ; 04714: s_mov_b32 s19, 0x1ff
    dd 0xbf870483    ; 0471c: s_delay_alu instid0(VALU_DEP_3) | instid1(SALU_CYCLE_1)
    dd 0xcf412118, 0x002c0013, 0x1e401a18    ; 04720: v_dual_add_nc_u32 v24, v24, v44 :: v_dual_bitop2_b32 v30, s19, v26 bitop3:0x40
    dd 0xbe9300ff, 0x000001ff    ; 0472c: s_mov_b32 s19, 0x1ff
    dd 0xbf8704b9    ; 04734: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf552090, 0x001a0013, 0x1f401d1a    ; 04738: v_dual_lshrrev_b32 v26, 16, v26 :: v_dual_bitop2_b32 v31, s19, v29 bitop3:0x40
    dd 0x36402eff, 0x000001ff    ; 04744: v_and_b32_e32 v32, 0x1ff, v23
    dd 0xbe9300ff, 0x000001ff    ; 0474c: s_mov_b32 s19, 0x1ff
    dd 0xcf552090, 0x00170013, 0x21401817    ; 04754: v_dual_lshrrev_b32 v23, 16, v23 :: v_dual_bitop2_b32 v33, s19, v24 bitop3:0x40
    dd 0xcf555090, 0x001d0090, 0x1800181d    ; 04760: v_dual_lshrrev_b32 v29, 16, v29 :: v_dual_lshrrev_b32 v24, 16, v24
    dd 0xbf0c8a14    ; 0476c: s_bitcmp0_b32 s20, 10
    dd 0x981380c1    ; 04770: s_cselect_b32 s19, -1, 0
    dd 0xbf0c8914    ; 04774: s_bitcmp0_b32 s20, 9
    dd 0xcf249080, 0x130c0080, 0x0d130d0c    ; 04778: v_dual_cndmask_b32 v12, 0, v12, s19 :: v_dual_cndmask_b32 v13, 0, v13, s19
    dd 0xd501000e, 0x004e1c80    ; 04784: v_cndmask_b32_e64 v14, 0, v14, s19
    dd 0x981380c1    ; 0478c: s_cselect_b32 s19, -1, 0
    dd 0xbf0c8814    ; 04790: s_bitcmp0_b32 s20, 8
    dd 0xcf249080, 0x13080080, 0x09130908    ; 04794: v_dual_cndmask_b32 v8, 0, v8, s19 :: v_dual_cndmask_b32 v9, 0, v9, s19
    dd 0xd501000a, 0x004e1480    ; 047a0: v_cndmask_b32_e64 v10, 0, v10, s19
    dd 0x981380c1    ; 047a8: s_cselect_b32 s19, -1, 0
    dd 0xbf870099    ; 047ac: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf249080, 0x13040080, 0x05130504    ; 047b0: v_dual_cndmask_b32 v4, 0, v4, s19 :: v_dual_cndmask_b32 v5, 0, v5, s19
    dd 0xcf250080, 0x13060108, 0x04000406    ; 047bc: v_dual_cndmask_b32 v6, 0, v6, s19 :: v_dual_add_nc_u32 v4, v8, v4
    dd 0xbf870111    ; 047c8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcf410109, 0x0005010a, 0x06000605    ; 047cc: v_dual_add_nc_u32 v5, v9, v5 :: v_dual_add_nc_u32 v6, v10, v6
    dd 0xd6550004, 0x04421904    ; 047d8: v_add3_u32 v4, v4, v12, v16
    dd 0xbf870192    ; 047e0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd6550005, 0x04461b05    ; 047e4: v_add3_u32 v5, v5, v13, v17
    dd 0xd6550006, 0x044a1d06    ; 047ec: v_add3_u32 v6, v6, v14, v18
    dd 0xbf870003    ; 047f4: s_delay_alu instid0(VALU_DEP_3)
    dd 0x361208ff, 0x00ff00ff    ; 047f8: v_and_b32_e32 v9, 0xff00ff, v4
    dd 0xbe9300ff, 0x00ff00ff    ; 04800: s_mov_b32 s19, 0xff00ff
    dd 0xbf870483    ; 04808: s_delay_alu instid0(VALU_DEP_3) | instid1(SALU_CYCLE_1)
    dd 0xcf552088, 0x00040013, 0x08400504    ; 0480c: v_dual_lshrrev_b32 v4, 8, v4 :: v_dual_bitop2_b32 v8, s19, v5 bitop3:0x40
    dd 0xbe9300ff, 0x00ff00ff    ; 04818: s_mov_b32 s19, 0xff00ff
    dd 0xbf870009    ; 04820: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf552088, 0x00050013, 0x0a400605    ; 04824: v_dual_lshrrev_b32 v5, 8, v5 :: v_dual_bitop2_b32 v10, s19, v6 bitop3:0x40
    dd 0xbe9300ff, 0x00ff00ff    ; 04830: s_mov_b32 s19, 0xff00ff
    dd 0xbf870482    ; 04838: s_delay_alu instid0(VALU_DEP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf552088, 0x00060013, 0x0d400406    ; 0483c: v_dual_lshrrev_b32 v6, 8, v6 :: v_dual_bitop2_b32 v13, s19, v4 bitop3:0x40
    dd 0xbe9300ff, 0x00ff00ff    ; 04848: s_mov_b32 s19, 0xff00ff
    dd 0xbf870482    ; 04850: s_delay_alu instid0(VALU_DEP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf412108, 0x001b0013, 0x04400508    ; 04854: v_dual_add_nc_u32 v8, v8, v27 :: v_dual_bitop2_b32 v4, s19, v5 bitop3:0x40
    dd 0xbe9300ff, 0x00ff00ff    ; 04860: s_mov_b32 s19, 0xff00ff
    dd 0xbf870482    ; 04868: s_delay_alu instid0(VALU_DEP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf41210a, 0x001c0013, 0x06400605    ; 0486c: v_dual_add_nc_u32 v5, v10, v28 :: v_dual_bitop2_b32 v6, s19, v6 bitop3:0x40
    dd 0xbf870192    ; 04878: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x361810ff, 0x000001ff    ; 0487c: v_and_b32_e32 v12, 0x1ff, v8
    dd 0x4a1c2904    ; 04884: v_add_nc_u32_e32 v14, v4, v20
    dd 0xbf8704a3    ; 04888: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf550090, 0x00080106, 0x11001510    ; 0488c: v_dual_lshrrev_b32 v16, 16, v8 :: v_dual_add_nc_u32 v17, v6, v21
    dd 0xbe9300ff, 0x000001ff    ; 04898: s_mov_b32 s19, 0x1ff
    dd 0xcf552090, 0x00050013, 0x12400514    ; 048a0: v_dual_lshrrev_b32 v20, 16, v5 :: v_dual_bitop2_b32 v18, s19, v5 bitop3:0x40
    dd 0xd6560004, 0x04792108    ; 048ac: v_lshl_or_b32 v4, v8, 16, v30
    dd 0xd6570006, 0x0469ff08, 0x01ff0000    ; 048b4: v_and_or_b32 v6, v8, 0x1ff0000, v26
    dd 0xd6560008, 0x047d2105    ; 048c0: v_lshl_or_b32 v8, v5, 16, v31
    dd 0xd657000a, 0x0475ff05, 0x01ff0000    ; 048c8: v_and_or_b32 v10, v5, 0x1ff0000, v29
    dd 0xbe9300ff, 0x000001ff    ; 048d4: s_mov_b32 s19, 0x1ff
    dd 0xbf8704b9    ; 048dc: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf41208f, 0x000c0013, 0x15400e05    ; 048e0: v_dual_add_nc_u32 v5, 15, v12 :: v_dual_bitop2_b32 v21, s19, v14 bitop3:0x40
    dd 0xcf41508f, 0x00100090, 0x1b000e1a    ; 048ec: v_dual_add_nc_u32 v26, 15, v16 :: v_dual_lshrrev_b32 v27, 16, v14
    dd 0xbe9300ff, 0x000001ff    ; 048f8: s_mov_b32 s19, 0x1ff
    dd 0xcf41208f, 0x00120013, 0x1d40111c    ; 04900: v_dual_add_nc_u32 v28, 15, v18 :: v_dual_bitop2_b32 v29, s19, v17 bitop3:0x40
    dd 0xcf41508f, 0x00140090, 0x1f00111e    ; 0490c: v_dual_add_nc_u32 v30, 15, v20 :: v_dual_lshrrev_b32 v31, 16, v17
    dd 0xd656000c, 0x0481210e    ; 04918: v_lshl_or_b32 v12, v14, 16, v32
    dd 0xd6570010, 0x045dff0e, 0x01ff0000    ; 04920: v_and_or_b32 v16, v14, 0x1ff0000, v23
    dd 0xd6560012, 0x04852111    ; 0492c: v_lshl_or_b32 v18, v17, 16, v33
    dd 0xd6570014, 0x0461ff11, 0x01ff0000    ; 04934: v_and_or_b32 v20, v17, 0x1ff0000, v24
    dd 0x320a0a84    ; 04940: v_lshrrev_b32_e32 v5, 4, v5
    dd 0xcf41508f, 0x00150084, 0x11001a0e    ; 04944: v_dual_add_nc_u32 v14, 15, v21 :: v_dual_lshrrev_b32 v17, 4, v26
    dd 0xcf41508f, 0x001b0084, 0x17001c15    ; 04950: v_dual_add_nc_u32 v21, 15, v27 :: v_dual_lshrrev_b32 v23, 4, v28
    dd 0xcf41508f, 0x001d0084, 0x1e001e18    ; 0495c: v_dual_add_nc_u32 v24, 15, v29 :: v_dual_lshrrev_b32 v30, 4, v30
    dd 0xbf870113    ; 04968: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcf41508f, 0x001f0084, 0x0e000e1a    ; 0496c: v_dual_add_nc_u32 v26, 15, v31 :: v_dual_lshrrev_b32 v14, 4, v14
    dd 0xcf555084, 0x00150084, 0x1b001815    ; 04978: v_dual_lshrrev_b32 v21, 4, v21 :: v_dual_lshrrev_b32 v27, 4, v24
    dd 0xbfc00007    ; 04984: s_wait_loadcnt 0x7
    dd 0xbf870002    ; 04988: s_delay_alu instid0(VALU_DEP_2)
    dd 0xcf549084, 0x001a0080, 0x1803031d    ; 0498c: v_dual_lshrrev_b32 v29, 4, v26 :: v_dual_cndmask_b32 v24, 0, v3, s3
    dd 0xbfc00006    ; 04998: s_wait_loadcnt 0x6
    dd 0xd501001a, 0x00120e80    ; 0499c: v_cndmask_b32_e64 v26, 0, v7, s4
    dd 0xbfc00005    ; 049a4: s_wait_loadcnt 0x5
    dd 0xd501001c, 0x00161680    ; 049a8: v_cndmask_b32_e64 v28, 0, v11, s5
    dd 0xbfc00003    ; 049b0: s_wait_loadcnt 0x3
    dd 0xcf249080, 0x06130080, 0x2007261f    ; 049b4: v_dual_cndmask_b32 v31, 0, v19, s6 :: v_dual_cndmask_b32 v32, 0, v38, s7
    dd 0xbfc00001    ; 049c0: s_wait_loadcnt 0x1
    dd 0xcf249080, 0x08270080, 0x22092821    ; 049c4: v_dual_cndmask_b32 v33, 0, v39, s8 :: v_dual_cndmask_b32 v34, 0, v40, s9
    dd 0xbfc00000    ; 049d0: s_wait_loadcnt 0x0
    dd 0xcf249080, 0x0a290080, 0x030b0323    ; 049d4: v_dual_cndmask_b32 v35, 0, v41, s10 :: v_dual_cndmask_b32 v3, 0, v3, s11
    dd 0xd5010007, 0x00320e80    ; 049e0: v_cndmask_b32_e64 v7, 0, v7, s12
    dd 0xd501000b, 0x00361680    ; 049e8: v_cndmask_b32_e64 v11, 0, v11, s13
    dd 0xcf249080, 0x0e130080, 0x260f2613    ; 049f0: v_dual_cndmask_b32 v19, 0, v19, s14 :: v_dual_cndmask_b32 v38, 0, v38, s15
    dd 0xcf249080, 0x10270080, 0x28112827    ; 049fc: v_dual_cndmask_b32 v39, 0, v39, s16 :: v_dual_cndmask_b32 v40, 0, v40, s17
    dd 0xcf250080, 0x1229011a, 0x18001829    ; 04a08: v_dual_cndmask_b32 v41, 0, v41, s18 :: v_dual_add_nc_u32 v24, v26, v24
    dd 0x4a060707    ; 04a14: v_add_nc_u32_e32 v3, v7, v3
    dd 0xbf870112    ; 04a18: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd6550007, 0x047e3918    ; 04a1c: v_add3_u32 v7, v24, v28, v31
    dd 0xd6550003, 0x044e1703    ; 04a24: v_add3_u32 v3, v3, v11, v19
    dd 0xbf870112    ; 04a2c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd6550007, 0x04864107    ; 04a30: v_add3_u32 v7, v7, v32, v33
    dd 0xd6550003, 0x049e4d03    ; 04a38: v_add3_u32 v3, v3, v38, v39
    dd 0xbf870112    ; 04a40: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd6550007, 0x048e4507    ; 04a44: v_add3_u32 v7, v7, v34, v35
    dd 0xd6550003, 0x04a65103    ; 04a4c: v_add3_u32 v3, v3, v40, v41
    dd 0xbf870112    ; 04a54: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x36160eff, 0x00ff00ff    ; 04a58: v_and_b32_e32 v11, 0xff00ff, v7
    dd 0x362606ff, 0x00ff00ff    ; 04a60: v_and_b32_e32 v19, 0xff00ff, v3
    dd 0x32060688    ; 04a68: v_lshrrev_b32_e32 v3, 8, v3
    dd 0xbf870003    ; 04a6c: s_delay_alu instid0(VALU_DEP_3)
    dd 0xcf550088, 0x0007010b, 0x0b001607    ; 04a70: v_dual_lshrrev_b32 v7, 8, v7 :: v_dual_add_nc_u32 v11, v11, v22
    dd 0xbe8300ff, 0x00ff00ff    ; 04a7c: s_mov_b32 s3, 0xff00ff
    dd 0xbf870482    ; 04a84: s_delay_alu instid0(VALU_DEP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf412113, 0x00090003, 0x03400309    ; 04a88: v_dual_add_nc_u32 v9, v19, v9 :: v_dual_bitop2_b32 v3, s3, v3 bitop3:0x40
    dd 0xbf870192    ; 04a94: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x360e0eff, 0x00ff00ff    ; 04a98: v_and_b32_e32 v7, 0xff00ff, v7
    dd 0x362616ff, 0x000001ff    ; 04aa0: v_and_b32_e32 v19, 0x1ff, v11
    dd 0xbf870213    ; 04aa8: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x362c12ff, 0x000001ff    ; 04aac: v_and_b32_e32 v22, 0x1ff, v9
    dd 0x4a061b03    ; 04ab4: v_add_nc_u32_e32 v3, v3, v13
    dd 0xbf870004    ; 04ab8: s_delay_alu instid0(VALU_DEP_4)
    dd 0x4a0e3307    ; 04abc: v_add_nc_u32_e32 v7, v7, v25
    dd 0xcf555090, 0x00090090, 0x0b000b0d    ; 04ac0: v_dual_lshrrev_b32 v13, 16, v9 :: v_dual_lshrrev_b32 v11, 16, v11
    dd 0xbe8300ff, 0x000001ff    ; 04acc: s_mov_b32 s3, 0x1ff
    dd 0xbf870483    ; 04ad4: s_delay_alu instid0(VALU_DEP_3) | instid1(SALU_CYCLE_1)
    dd 0xcf41208f, 0x00160003, 0x1a400319    ; 04ad8: v_dual_add_nc_u32 v25, 15, v22 :: v_dual_bitop2_b32 v26, s3, v3 bitop3:0x40
    dd 0xbf870002    ; 04ae4: s_delay_alu instid0(VALU_DEP_2)
    dd 0xcf550090, 0x0003008f, 0x0d000d1c    ; 04ae8: v_dual_lshrrev_b32 v28, 16, v3 :: v_dual_add_nc_u32 v13, 15, v13
    dd 0xd6560016, 0x044d2109    ; 04af4: v_lshl_or_b32 v22, v9, 16, v19
    dd 0x36260eff, 0x000001ff    ; 04afc: v_and_b32_e32 v19, 0x1ff, v7
    dd 0xd6570018, 0x042dff09, 0x01ff0000    ; 04b04: v_and_or_b32 v24, v9, 0x1ff0000, v11
    dd 0xcf555090, 0x00070084, 0x09001907    ; 04b10: v_dual_lshrrev_b32 v7, 16, v7 :: v_dual_lshrrev_b32 v9, 4, v25
    dd 0xcf41508f, 0x001a0084, 0x0d000d0b    ; 04b1c: v_dual_add_nc_u32 v11, 15, v26 :: v_dual_lshrrev_b32 v13, 4, v13
    dd 0x4a32388f    ; 04b28: v_add_nc_u32_e32 v25, 15, v28
    dd 0xd656001a, 0x044d2103    ; 04b2c: v_lshl_or_b32 v26, v3, 16, v19
    dd 0xbf870194    ; 04b34: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd657001c, 0x041dff03, 0x01ff0000    ; 04b38: v_and_or_b32 v28, v3, 0x1ff0000, v7
    dd 0xcf555084, 0x000b0084, 0x07001903    ; 04b44: v_dual_lshrrev_b32 v3, 4, v11 :: v_dual_lshrrev_b32 v7, 4, v25
    dd 0xbf870091    ; 04b50: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a061303    ; 04b54: v_add_nc_u32_e32 v3, v3, v9
    dd 0x4a161b03    ; 04b58: v_add_nc_u32_e32 v11, v3, v13
    dd 0xbf870091    ; 04b5c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a0e0f0b    ; 04b60: v_add_nc_u32_e32 v7, v11, v7
    dd 0x4a1a0b07    ; 04b64: v_add_nc_u32_e32 v13, v7, v5
    dd 0xbf870091    ; 04b68: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a1c1d0d    ; 04b6c: v_add_nc_u32_e32 v14, v13, v14
    dd 0x4a22230e    ; 04b70: v_add_nc_u32_e32 v17, v14, v17
    dd 0xbf870091    ; 04b74: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a262b11    ; 04b78: v_add_nc_u32_e32 v19, v17, v21
    dd 0x4a2a2f13    ; 04b7c: v_add_nc_u32_e32 v21, v19, v23
    dd 0xbf870091    ; 04b80: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a3e3715    ; 04b84: v_add_nc_u32_e32 v31, v21, v27
    dd 0xd6550005, 0x04763d1f    ; 04b88: v_add3_u32 v5, v31, v30, v29
    dd 0xbf870091    ; 04b90: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a2e0afa, 0xff091105    ; 04b94: v_add_nc_u32_dpp v23, v5, v5 row_shr:1 row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0x4a2e2efa, 0xff091217    ; 04b9c: v_add_nc_u32_dpp v23, v23, v23 row_shr:2 row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0xbf870091    ; 04ba4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a2e2efa, 0xff091417    ; 04ba8: v_add_nc_u32_dpp v23, v23, v23 row_shr:4 row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0x4a2e2efa, 0xff091817    ; 04bb0: v_add_nc_u32_dpp v23, v23, v23 row_shr:8 row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0xbf870091    ; 04bb8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd7600003, 0x02011f17    ; 04bbc: v_readlane_b32 s3, v23, 15
    dd 0xd5010019, 0x01a80680    ; 04bc4: v_cndmask_b32_e64 v25, 0, s3, vcc_lo
    dd 0xbf870091    ; 04bcc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a323317    ; 04bd0: v_add_nc_u32_e32 v25, v23, v25
    dd 0x4c2e0b19    ; 04bd4: v_sub_nc_u32_e32 v23, v25, v5
    dd 0xd7600003, 0x02013f19    ; 04bd8: v_readlane_b32 s3, v25, 31
    dd 0xbf870002    ; 04be0: s_delay_alu instid0(VALU_DEP_2)
    dd 0xcf410117, 0x00090117, 0x1900031b    ; 04be4: v_dual_add_nc_u32 v27, v23, v9 :: v_dual_add_nc_u32 v25, v23, v3
    dd 0x4a3a1717    ; 04bf0: v_add_nc_u32_e32 v29, v23, v11
    dd 0xcf410117, 0x00070117, 0x0d000d05    ; 04bf4: v_dual_add_nc_u32 v5, v23, v7 :: v_dual_add_nc_u32 v13, v23, v13
    dd 0xbf882f9f    ; 04c00: s_wait_alu depctr_va_vdst(2)
    dd 0xd938e0c0, 0x001a1625    ; 04c04: ds_store_2addr_b64 v37, v[22:23], v[26:27] offset0:192 offset1:224
    dd 0x4a0e1d17    ; 04c0c: v_add_nc_u32_e32 v7, v23, v14
    dd 0xbf882f9f    ; 04c10: s_wait_alu depctr_va_vdst(2)
    dd 0xd9382000, 0x001c182a    ; 04c14: ds_store_2addr_b64 v42, v[24:25], v[28:29] offset1:32
    dd 0x4a222317    ; 04c1c: v_add_nc_u32_e32 v17, v23, v17
    dd 0xbf882f9f    ; 04c20: s_wait_alu depctr_va_vdst(2)
    dd 0xd9386040, 0x000c042a    ; 04c24: ds_store_2addr_b64 v42, v[4:5], v[12:13] offset0:64 offset1:96
    dd 0xcf410117, 0x00130117, 0x13001509    ; 04c2c: v_dual_add_nc_u32 v9, v23, v19 :: v_dual_add_nc_u32 v19, v23, v21
    dd 0x4a163f17    ; 04c38: v_add_nc_u32_e32 v11, v23, v31
    dd 0xbf882f9f    ; 04c3c: s_wait_alu depctr_va_vdst(2)
    dd 0xd938a080, 0x0010062a    ; 04c40: ds_store_2addr_b64 v42, v[6:7], v[16:17] offset0:128 offset1:160
    dd 0xbf881f9f    ; 04c48: s_wait_alu depctr_va_vdst(1)
    dd 0xd938e0c0, 0x0012082a    ; 04c4c: ds_store_2addr_b64 v42, v[8:9], v[18:19] offset0:192 offset1:224
    dd 0x4a2a3d0b    ; 04c54: v_add_nc_u32_e32 v21, v11, v30
    dd 0xbf880f9f    ; 04c58: s_wait_alu depctr_va_vdst(0)
    dd 0xd9382000, 0x00140a24    ; 04c5c: ds_store_2addr_b64 v36, v[10:11], v[20:21] offset1:32
    dd 0xbe842000    ; 04c64: s_and_saveexec_b32 s4, s0
    dd 0xbfa5000b    ; 04c68: s_cbranch_execz 11
    dd 0xbf068042    ; 04c6c: s_cmp_eq_u32 s66, 0
    dd 0x7e060280    ; 04c70: v_mov_b32_e32 v3, 0
    dd 0x980080c1    ; 04c74: s_cselect_b32 s0, -1, 0
    dd 0x91057e2c    ; 04c78: s_and_not1_b32 s5, s44, exec_lo
    dd 0x8b007e00    ; 04c7c: s_and_b32 s0, s0, exec_lo
    dd 0xbf88ff8f    ; 04c80: s_wait_alu depctr_vm_vsrc(3)
    dd 0x7e080203    ; 04c84: v_mov_b32_e32 v4, s3
    dd 0x8c2c0005    ; 04c88: s_or_b32 s44, s5, s0
    dd 0xbf880f9f    ; 04c8c: s_wait_alu depctr_va_vdst(0)
    dd 0xd834ba00, 0x00000403    ; 04c90: ds_store_b32 v3, v4 offset:47616
    dd 0x8c7e047e    ; 04c98: s_or_b32 exec_lo, exec_lo, s4
    dd 0xbe80202c    ; 04c9c: s_and_saveexec_b32 s0, s44
    dd 0xbfa5000a    ; 04ca0: s_cbranch_execz 10
    dd 0xbf0b3f03    ; 04ca4: s_cmp_le_u32 s3, s63
    dd 0xbf88ff83    ; 04ca8: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e060280    ; 04cac: v_mov_b32_e32 v3, 0
    dd 0x9803c103    ; 04cb0: s_cselect_b32 s3, s3, -1
    dd 0xbfc00003    ; 04cb4: s_wait_loadcnt 0x3
    dd 0x7e080203    ; 04cb8: v_mov_b32_e32 v4, s3
    dd 0xbf880f9f    ; 04cbc: s_wait_alu depctr_va_vdst(0)
    dd 0xee068040, 0x02000000, 0x00000003    ; 04cc0: global_store_b32 v3, v4, s[64:65]
    dd 0xbfc50000    ; 04ccc: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 04cd0: s_or_b32 exec_lo, exec_lo, s0
    dd 0xbe802002    ; 04cd4: s_and_saveexec_b32 s0, s2
    dd 0xbfa50011    ; 04cd8: s_cbranch_execz 17
    dd 0xbfc00003    ; 04cdc: s_wait_loadcnt 0x3
    dd 0xbf88ff83    ; 04ce0: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd6350004, 0x0401fe42, 0x00000060    ; 04ce4: v_mad_u32 v4, s66, 0x60, v0
    dd 0x7e0a0280    ; 04cf0: v_mov_b32_e32 v5, 0
    dd 0xbf870091    ; 04cf4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x3e080882    ; 04cf8: v_lshlrev_b64_e32 v[4:5], 2, v[4:5]
    dd 0x500c0836    ; 04cfc: v_add_nc_u64_e32 v[6:7], s[54:55], v[4:5]
    dd 0x50080838    ; 04d00: v_add_nc_u64_e32 v[4:5], s[56:57], v[4:5]
    dd 0xbf880f9f    ; 04d04: s_wait_alu depctr_va_vdst(0)
    dd 0xee06807c, 0x01000000, 0x00000006    ; 04d08: global_store_b32 v[6:7], v2, off
    dd 0xee06807c, 0x07800000, 0x00000004    ; 04d14: global_store_b32 v[4:5], v15, off
    dd 0xbfc50000    ; 04d20: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 04d24: s_or_b32 exec_lo, exec_lo, s0
    dd 0xbfc60000    ; 04d28: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 04d2c: s_barrier_signal -1
    dd 0xbf88ff83    ; 04d30: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e060280    ; 04d34: v_mov_b32_e32 v3, 0
    dd 0xbf94ffff    ; 04d38: s_barrier_wait 0xffff
    dd 0xbf880f9f    ; 04d3c: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d8ba00, 0x03000003    ; 04d40: ds_load_b32 v3, v3 offset:47616
    dd 0xbfc60000    ; 04d48: s_wait_dscnt 0x0
    dd 0x7e000503    ; 04d4c: v_readfirstlane_b32 s0, v3
    dd 0xbf0b3f00    ; 04d50: s_cmp_le_u32 s0, s63
    dd 0x980080c1    ; 04d54: s_cselect_b32 s0, -1, 0
    dd 0x8d01c101    ; 04d58: s_xor_b32 s1, s1, -1
    dd 0xbf870499    ; 04d5c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8b000001    ; 04d60: s_and_b32 s0, s1, s0
    dd 0xbe812000    ; 04d64: s_and_saveexec_b32 s1, s0
    dd 0xbfa51e72    ; 04d68: s_cbranch_execz 7794
    dd 0xbf88ff83    ; 04d6c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd72c0003, 0x0201ff02, 0x000000ab    ; 04d70: v_mul_lo_u32 v3, v2, 0xab
    dd 0xbfc00001    ; 04d7c: s_wait_loadcnt 0x1
    dd 0xd635000c, 0x0401fe42, 0x00000060    ; 04d80: v_mad_u32 v12, s66, 0x60, v0
    dd 0xbf870112    ; 04d8c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x3200068b    ; 04d90: v_lshrrev_b32_e32 v0, 11, v3
    dd 0xd72c0003, 0x0201ff0c, 0x00005556    ; 04d94: v_mul_lo_u32 v3, v12, 0x5556
    dd 0xbf870112    ; 04da0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd60b0004, 0x0409ff00, 0x00fffff4    ; 04da4: v_mad_u32_u24 v4, v0, 0xfffff4, v2
    dd 0xcf455083, 0x00000091, 0x00000305    ; 04db0: v_dual_lshlrev_b32 v5, 3, v0 :: v_dual_lshrrev_b32 v0, 17, v3
    dd 0xbf870001    ; 04dbc: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd6460003, 0x04151104    ; 04dc0: v_lshl_add_u32 v3, v4, 8, v5
    dd 0xbf880f9f    ; 04dc8: s_wait_alu depctr_va_vdst(0)
    dd 0xd9d8ae00, 0x06000003    ; 04dcc: ds_load_b64 v[6:7], v3 offset:44544
    dd 0xbfc60000    ; 04dd4: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 04dd8: s_wait_alu depctr_vm_vsrc(0)
    dd 0x36060cff, 0x0000ffff    ; 04ddc: v_and_b32_e32 v3, 0xffff, v6
    dd 0xbf870091    ; 04de4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a020303    ; 04de8: v_add_nc_u32_e32 v1, v3, v1
    dd 0xcf552084, 0x0001008f, 0x0d400103    ; 04dec: v_dual_lshrrev_b32 v3, 4, v1 :: v_dual_bitop2_b32 v13, 15, v1 bitop3:0x40
    dd 0xbf870091    ; 04df8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a080f03    ; 04dfc: v_add_nc_u32_e32 v4, v3, v7
    dd 0xd6fa000a, 0x00e9ff04, 0x000000d0    ; 04e00: v_mad_nc_u64_u32 v[10:11], v4, 0xd0, s[58:59]
    dd 0xbe84007e    ; 04e0c: s_mov_b32 s4, exec_lo
    dd 0xbf870003    ; 04e10: s_delay_alu instid0(VALU_DEP_3)
    dd 0x7d941a80    ; 04e14: v_cmpx_eq_u32_e32 0, v13
    dd 0xbfa5006b    ; 04e18: s_cbranch_execz 107
    dd 0xcf548090, 0x00060080, 0x05000003    ; 04e1c: v_dual_lshrrev_b32 v3, 16, v6 :: v_dual_mov_b32 v5, 0
    dd 0xbf870091    ; 04e28: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4c100303    ; 04e2c: v_sub_nc_u32_e32 v8, v3, v1
    dd 0x7c981090    ; 04e30: v_cmp_gt_u32_e32 vcc_lo, 16, v8
    dd 0x26061090    ; 04e34: v_min_u32_e32 v3, 16, v8
    dd 0xbf880f9f    ; 04e38: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x01000000, 0x0000000a    ; 04e3c: global_store_b128 v[10:11], v[2:5], off
    dd 0xbfc50000    ; 04e48: s_wait_xcnt 0x0
    dd 0x8b7e6a7e    ; 04e4c: s_and_b32 exec_lo, exec_lo, vcc_lo
    dd 0xbfa5005d    ; 04e50: s_cbranch_execz 93
    dd 0x4a020683    ; 04e54: v_add_nc_u32_e32 v1, 3, v3
    dd 0xbf88ff83    ; 04e58: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf8700a1    ; 04e5c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x360a029c    ; 04e60: v_and_b32_e32 v5, 28, v1
    dd 0xbe80007e    ; 04e64: s_mov_b32 s0, exec_lo
    dd 0x7d920b03    ; 04e68: v_cmpx_lt_u32_e32 v3, v5
    dd 0xbfa50022    ; 04e6c: s_cbranch_execz 34
    dd 0x4c020b03    ; 04e70: v_sub_nc_u32_e32 v1, v3, v5
    dd 0x7c981090    ; 04e74: v_cmp_gt_u32_e32 vcc_lo, 16, v8
    dd 0x7e060280    ; 04e78: v_mov_b32_e32 v3, 0
    dd 0xbe810080    ; 04e7c: s_mov_b32 s1, 0
    dd 0x02041090    ; 04e80: v_cndmask_b32_e32 v2, 16, v8, vcc_lo
    dd 0xbf870091    ; 04e84: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x30040482    ; 04e88: v_lshlrev_b32_e32 v2, 2, v2
    dd 0xd6fa0006, 0x0409ff04, 0x000000d0    ; 04e8c: v_mad_nc_u64_u32 v[6:7], v4, 0xd0, v[2:3]
    dd 0xbf870091    ; 04e98: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x500c0c3a    ; 04e9c: v_add_nc_u64_e32 v[6:7], s[58:59], v[6:7]
    dd 0x500c0cff, 0x00000050    ; 04ea0: v_add_nc_u64_e32 v[6:7], 0x50, v[6:7]
    dd 0xbf880f9f    ; 04ea8: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850002    ; 04eac: s_clause 0x2
    dd 0xee06807c, 0x00000000, 0xffffc006    ; 04eb0: global_store_b32 v[6:7], v0, off offset:-64
    dd 0xee06807c, 0x01800000, 0x00000006    ; 04ebc: global_store_b32 v[6:7], v3, off
    dd 0xee06807c, 0x01800000, 0x00004006    ; 04ec8: global_store_b32 v[6:7], v3, off offset:64
    dd 0xbfc50000    ; 04ed4: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 04ed8: s_wait_alu depctr_vm_vsrc(0)
    dd 0x500c0c84    ; 04edc: v_add_nc_u64_e32 v[6:7], 4, v[6:7]
    dd 0xd7000201, 0x02010301    ; 04ee0: v_add_co_u32 v1, s2, v1, 1
    dd 0x8c010102    ; 04ee8: s_or_b32 s1, s2, s1
    dd 0xbf870009    ; 04eec: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x917e017e    ; 04ef0: s_and_not1_b32 exec_lo, exec_lo, s1
    dd 0xbfa6ffec    ; 04ef4: s_cbranch_execnz 65516
    dd 0x8c7e007e    ; 04ef8: s_or_b32 exec_lo, exec_lo, s0
    dd 0x7c980a90    ; 04efc: v_cmp_gt_u32_e32 vcc_lo, 16, v5
    dd 0x8b7e6a7e    ; 04f00: s_and_b32 exec_lo, exec_lo, vcc_lo
    dd 0xbfa50030    ; 04f04: s_cbranch_execz 48
    dd 0xca200100, 0x010e0ac4    ; 04f08: v_dual_mov_b32 v1, v0 :: v_dual_add_nc_u32 v14, -4, v5
    dd 0x7e040300    ; 04f10: v_mov_b32_e32 v2, v0
    dd 0x7c981090    ; 04f14: v_cmp_gt_u32_e32 vcc_lo, 16, v8
    dd 0xbfc00000    ; 04f18: s_wait_loadcnt 0x0
    dd 0xcf208100, 0x00000080, 0x11000003    ; 04f1c: v_dual_mov_b32 v3, v0 :: v_dual_mov_b32 v17, 0
    dd 0xbe800080    ; 04f28: s_mov_b32 s0, 0
    dd 0xbf8704c9    ; 04f2c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_3) | instid1(SALU_CYCLE_1)
    dd 0xbe810000    ; 04f30: s_mov_b32 s1, s0
    dd 0x020a1090    ; 04f34: v_cndmask_b32_e32 v5, 16, v8, vcc_lo
    dd 0xbe820000    ; 04f38: s_mov_b32 s2, s0
    dd 0xbe830000    ; 04f3c: s_mov_b32 s3, s0
    dd 0x7e103a02    ; 04f40: v_mov_b64_e32 v[8:9], s[2:3]
    dd 0x7e0c3a00    ; 04f44: v_mov_b64_e32 v[6:7], s[0:1]
    dd 0xd6460005, 0x02310505    ; 04f48: v_lshl_add_u32 v5, v5, 2, 12
    dd 0xbf870091    ; 04f50: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x36200aff, 0x000000f0    ; 04f54: v_and_b32_e32 v16, 0xf0, v5
    dd 0xd6fa0004, 0x0441ff04, 0x000000d0    ; 04f5c: v_mad_nc_u64_u32 v[4:5], v4, 0xd0, v[16:17]
    dd 0xbf870091    ; 04f68: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x5008083a    ; 04f6c: v_add_nc_u64_e32 v[4:5], s[58:59], v[4:5]
    dd 0x500808ff, 0x00000050    ; 04f70: v_add_nc_u64_e32 v[4:5], 0x50, v[4:5]
    dd 0xbf880f9f    ; 04f78: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850002    ; 04f7c: s_clause 0x2
    dd 0xee07407c, 0x00000000, 0xffffc004    ; 04f80: global_store_b128 v[4:5], v[0:3], off offset:-64
    dd 0xee07407c, 0x03000000, 0x00000004    ; 04f8c: global_store_b128 v[4:5], v[6:9], off
    dd 0xee07407c, 0x03000000, 0x00004004    ; 04f98: global_store_b128 v[4:5], v[6:9], off offset:64
    dd 0xbfc50000    ; 04fa4: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 04fa8: s_wait_alu depctr_vm_vsrc(0)
    dd 0x50080890    ; 04fac: v_add_nc_u64_e32 v[4:5], 16, v[4:5]
    dd 0x4a1c1c84    ; 04fb0: v_add_nc_u32_e32 v14, 4, v14
    dd 0xbf8704a1    ; 04fb4: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x7c921c8b    ; 04fb8: v_cmp_lt_u32_e32 vcc_lo, 11, v14
    dd 0x8c00006a    ; 04fbc: s_or_b32 s0, vcc_lo, s0
    dd 0x917e007e    ; 04fc0: s_and_not1_b32 exec_lo, exec_lo, s0
    dd 0xbfa6ffec    ; 04fc4: s_cbranch_execnz 65516
    dd 0x8c7e047e    ; 04fc8: s_or_b32 exec_lo, exec_lo, s4
    dd 0xbf88ff83    ; 04fcc: s_wait_alu depctr_vm_vsrc(0)
    dd 0xca220080, 0x03021a82    ; 04fd0: v_dual_mov_b32 v3, 0 :: v_dual_lshlrev_b32 v2, 2, v13
    dd 0xbf870001    ; 04fd8: s_delay_alu instid0(VALU_DEP_1)
    dd 0x5004050a    ; 04fdc: v_add_nc_u64_e32 v[2:3], v[10:11], v[2:3]
    dd 0xbf880f9f    ; 04fe0: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850002    ; 04fe4: s_clause 0x2
    dd 0xee06807c, 0x00000000, 0x00001002    ; 04fe8: global_store_b32 v[2:3], v0, off offset:16
    dd 0xee06807c, 0x07800000, 0x00005002    ; 04ff4: global_store_b32 v[2:3], v15, off offset:80
    dd 0xee06807c, 0x06000000, 0x00009002    ; 05000: global_store_b32 v[2:3], v12, off offset:144
    dd 0xbfb60003    ; 0500c: s_sendmsg sendmsg(MSG_DEALLOC_VGPRS)
    dd 0xbfb00000    ; 05010: s_endpgm
    dd 0xbf88ff83    ; 05014: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf552085, 0x0000009f, 0x01400033    ; 05018: v_dual_lshrrev_b32 v51, 5, v0 :: v_dual_bitop2_b32 v1, 31, v0 bitop3:0x40
    dd 0xbf42f244    ; 05024: s_cmp_eq_f32 s68, 1.0
    dd 0xbe9a003c    ; 05028: s_mov_b32 s26, s60
    dd 0xbf870001    ; 0502c: s_delay_alu instid0(VALU_DEP_1)
    dd 0xcf410022, 0x00330024, 0x0200010c    ; 05030: v_dual_add_nc_u32 v12, s34, v51 :: v_dual_add_nc_u32 v2, s36, v1
    dd 0x160866ff, 0x000000c4    ; 0503c: v_mul_u32_u24_e32 v4, 0xc4, v51
    dd 0x980080c1    ; 05044: s_cselect_b32 s0, -1, 0
    dd 0xbe84007e    ; 05048: s_mov_b32 s4, exec_lo
    dd 0x7d88183c    ; 0504c: v_cmpx_gt_i32_e32 s60, v12
    dd 0xbfa501a5    ; 05050: s_cbranch_execz 421
    dd 0x340a189f    ; 05054: v_ashrrev_i32_e32 v5, 31, v12
    dd 0xbe85007e    ; 05058: s_mov_b32 s5, exec_lo
    dd 0x7d88043d    ; 0505c: v_cmpx_gt_i32_e32 s61, v2
    dd 0xbfa500cb    ; 05060: s_cbranch_execz 203
    dd 0xd6460003, 0x04110501    ; 05064: v_lshl_add_u32 v3, v1, 2, v4
    dd 0xbf880f9f    ; 0506c: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d80000, 0x06000003    ; 05070: ds_load_b32 v6, v3
    dd 0xd8d80c40, 0x07000003    ; 05078: ds_load_b32 v7, v3 offset:3136
    dd 0xbfc00000    ; 05080: s_wait_loadcnt 0x0
    dd 0xd8d81880, 0x08000003    ; 05084: ds_load_b32 v8, v3 offset:6272
    dd 0xd8d824c0, 0x09000003    ; 0508c: ds_load_b32 v9, v3 offset:9408
    dd 0xd8d83100, 0x0a000003    ; 05094: ds_load_b32 v10, v3 offset:12544
    dd 0xd8d83d40, 0x0b000003    ; 0509c: ds_load_b32 v11, v3 offset:15680
    dd 0xd8d84980, 0x0d000003    ; 050a4: ds_load_b32 v13, v3 offset:18816
    dd 0xbf88ff83    ; 050ac: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd8d855c0, 0x03000003    ; 050b0: ds_load_b32 v3, v3 offset:21952
    dd 0xbfc60007    ; 050b8: s_wait_dscnt 0x7
    dd 0x060c0c80    ; 050bc: v_add_f32_e32 v6, 0, v6
    dd 0xbfc60006    ; 050c0: s_wait_dscnt 0x6
    dd 0xbf8700a1    ; 050c4: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x060c0f06    ; 050c8: v_add_f32_e32 v6, v6, v7
    dd 0xbfc60005    ; 050cc: s_wait_dscnt 0x5
    dd 0x060c1106    ; 050d0: v_add_f32_e32 v6, v6, v8
    dd 0xbfc60004    ; 050d4: s_wait_dscnt 0x4
    dd 0xbf8700a1    ; 050d8: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x060c1306    ; 050dc: v_add_f32_e32 v6, v6, v9
    dd 0xbfc60003    ; 050e0: s_wait_dscnt 0x3
    dd 0x060c1506    ; 050e4: v_add_f32_e32 v6, v6, v10
    dd 0xbfc60002    ; 050e8: s_wait_dscnt 0x2
    dd 0xbf8700a1    ; 050ec: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x060c1706    ; 050f0: v_add_f32_e32 v6, v6, v11
    dd 0xbfc60001    ; 050f4: s_wait_dscnt 0x1
    dd 0x060c1b06    ; 050f8: v_add_f32_e32 v6, v6, v13
    dd 0xbfc60000    ; 050fc: s_wait_dscnt 0x0
    dd 0xbf870091    ; 05100: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06060706    ; 05104: v_add_f32_e32 v3, v6, v3
    dd 0xd6fc7c06, 0x040c8844    ; 05108: v_div_scale_f32 v6, null, s68, s68, v3
    dd 0xd6fc6a07, 0x040c8903    ; 05110: v_div_scale_f32 v7, vcc_lo, v3, s68, v3
    dd 0xbf8702a2    ; 05118: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(TRANS32_DEP_1)
    dd 0x7e105506    ; 0511c: v_rcp_f32_e32 v8, v6
    dd 0x7e000000    ; 05120: v_nop
    dd 0xd6130009, 0x23ca1106    ; 05124: v_fma_f32 v9, -v6, v8, 1.0
    dd 0xbf870091    ; 0512c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x56101109    ; 05130: v_fmac_f32_e32 v8, v9, v8
    dd 0x10121107    ; 05134: v_mul_f32_e32 v9, v7, v8
    dd 0xbf870091    ; 05138: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd613000a, 0x241e1306    ; 0513c: v_fma_f32 v10, -v6, v9, v7
    dd 0x5612110a    ; 05144: v_fmac_f32_e32 v9, v10, v8
    dd 0xbf870091    ; 05148: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6130006, 0x241e1306    ; 0514c: v_fma_f32 v6, -v6, v9, v7
    dd 0xd6370006, 0x04261106    ; 05154: v_div_fmas_f32 v6, v6, v8, v9
    dd 0xbf870091    ; 0515c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6270006, 0x040c8906    ; 05160: v_div_fixup_f32 v6, v6, s68, v3
    dd 0xd5010006, 0x00020706    ; 05168: v_cndmask_b32_e64 v6, v6, v3, s0
    dd 0xbe82007e    ; 05170: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 05174: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d3c0cff, 0x41a00000    ; 05178: v_cmpx_nlt_f32_e32 0x41a00000, v6
    dd 0xbfa50051    ; 05180: s_cbranch_execz 81
    dd 0xbf88ff83    ; 05184: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd5080103, 0x0201ff06, 0xbfb8aa3b    ; 05188: v_mul_f32_e64 v3, |v6|, 0xbfb8aa3b
    dd 0xd41b016a, 0x0201ff06, 0x42ce8ed0    ; 05194: v_cmp_ngt_f32_e64 vcc_lo, |v6|, 0x42ce8ed0
    dd 0xd41e0101, 0x0201ff06, 0xc2b17218    ; 051a0: v_cmp_nlt_f32_e64 s1, |v6|, 0xc2b17218
    dd 0xbf870123    ; 051ac: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x7e104703    ; 051b0: v_rndne_f32_e32 v8, v3
    dd 0xd6130109, 0x840dff06, 0xbfb8aa3b    ; 051b4: v_fma_f32 v9, |v6|, 0xbfb8aa3b, -v3
    dd 0x08061103    ; 051c0: v_sub_f32_e32 v3, v3, v8
    dd 0xbf870122    ; 051c4: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xd6130109, 0x0425ff06, 0xb2a5705f    ; 051c8: v_fma_f32 v9, |v6|, 0xb2a5705f, v9
    dd 0x7e101108    ; 051d4: v_cvt_i32_f32_e32 v8, v8
    dd 0x06061303    ; 051d8: v_add_f32_e32 v3, v3, v9
    dd 0xbf8702a1    ; 051dc: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(TRANS32_DEP_1)
    dd 0x7e064b03    ; 051e0: v_exp_f32_e32 v3, v3
    dd 0x7e000000    ; 051e4: v_nop
    dd 0xd71c0003, 0x02021103    ; 051e8: v_ldexp_f32 v3, v3, v8
    dd 0xbf870091    ; 051f0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x02060680    ; 051f4: v_cndmask_b32_e32 v3, 0, v3, vcc_lo
    dd 0xd5010003, 0x000606ff, 0x7f800000    ; 051f8: v_cndmask_b32_e64 v3, 0x7f800000, v3, s1
    dd 0xbe81007e    ; 05204: s_mov_b32 s1, exec_lo
    dd 0xbf870001    ; 05208: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d3606ff, 0x3c23d70a    ; 0520c: v_cmpx_ngt_f32_e32 0x3c23d70a, v3
    dd 0x8d01017e    ; 05214: s_xor_b32 s1, exec_lo, s1
    dd 0xbfa5001e    ; 05218: s_cbranch_execz 30
    dd 0x060e06f2    ; 0521c: v_add_f32_e32 v7, 1.0, v3
    dd 0xbf870131    ; 05220: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0x7c280eff, 0x00800000    ; 05224: v_cmp_gt_f32_e32 vcc_lo, 0x800000, v7
    dd 0xd5010008, 0x01a94080    ; 0522c: v_cndmask_b32_e64 v8, 0, 32, vcc_lo
    dd 0xd5010009, 0x01a9fe80, 0x41b17218    ; 05234: v_cndmask_b32_e64 v9, 0, 0x41b17218, vcc_lo
    dd 0xd71c0007, 0x02021107    ; 05240: v_ldexp_f32 v7, v7, v8
    dd 0xbf8702a1    ; 05248: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(TRANS32_DEP_1)
    dd 0x7e0e4f07    ; 0524c: v_log_f32_e32 v7, v7
    dd 0x7e000000    ; 05250: v_nop
    dd 0x10100eff, 0x3f317217    ; 05254: v_mul_f32_e32 v8, 0x3f317217, v7
    dd 0xd411016a, 0x0201ff07, 0x7f800000    ; 0525c: v_cmp_lt_f32_e64 vcc_lo, |v7|, 0x7f800000
    dd 0xbf870092    ; 05268: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd613000a, 0x8421ff07, 0x3f317217    ; 0526c: v_fma_f32 v10, v7, 0x3f317217, -v8
    dd 0x58141507, 0x3377d1cf    ; 05278: v_fmamk_f32 v10, v7, 0x3377d1cf, v10
    dd 0xbf870091    ; 05280: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06101508    ; 05284: v_add_f32_e32 v8, v8, v10
    dd 0x020e1107    ; 05288: v_cndmask_b32_e32 v7, v7, v8, vcc_lo
    dd 0xbf870001    ; 0528c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x080e1307    ; 05290: v_sub_f32_e32 v7, v7, v9
    dd 0xbe813001    ; 05294: s_and_not1_saveexec_b32 s1, s1
    dd 0x100e06ff, 0xbeaaaaab    ; 05298: v_mul_f32_e32 v7, 0xbeaaaaab, v3
    dd 0xbf870091    ; 052a0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x060e0ef0    ; 052a4: v_add_f32_e32 v7, 0.5, v7
    dd 0x100e0f03    ; 052a8: v_mul_f32_e32 v7, v3, v7
    dd 0xbf870091    ; 052ac: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x080e0ef2    ; 052b0: v_sub_f32_e32 v7, 1.0, v7
    dd 0x100e0f03    ; 052b4: v_mul_f32_e32 v7, v3, v7
    dd 0x8c7e017e    ; 052b8: s_or_b32 exec_lo, exec_lo, s1
    dd 0x2c060c80    ; 052bc: v_max_num_f32_e32 v3, 0, v6
    dd 0xbf870001    ; 052c0: s_delay_alu instid0(VALU_DEP_1)
    dd 0x060c0f03    ; 052c4: v_add_f32_e32 v6, v3, v7
    dd 0x8c7e027e    ; 052c8: s_or_b32 exec_lo, exec_lo, s2
    dd 0xd6fa0008, 0x02007b0c    ; 052cc: v_mad_nc_u64_u32 v[8:9], v12, s61, 0
    dd 0xbf88ff83    ; 052d4: s_wait_alu depctr_vm_vsrc(0)
    dd 0x3406049f    ; 052d8: v_ashrrev_i32_e32 v3, 31, v2
    dd 0x7c280cff, 0x0f800000    ; 052dc: v_cmp_gt_f32_e32 vcc_lo, 0xf800000, v6
    dd 0x100e0cff, 0x4f800000    ; 052e4: v_mul_f32_e32 v7, 0x4f800000, v6
    dd 0xbf870114    ; 052ec: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd6350009, 0x04247b05    ; 052f0: v_mad_u32 v9, v5, s61, v9
    dd 0x02140f06    ; 052f8: v_cndmask_b32_e32 v10, v6, v7, vcc_lo
    dd 0xbf8701a1    ; 052fc: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0x7e16670a    ; 05300: v_sqrt_f32_e32 v11, v10
    dd 0xd47e0001, 0x0201ff0a, 0x00000260    ; 05304: v_cmp_class_f32_e64 s1, v10, 0x260
    dd 0xd6520006, 0x00c90508    ; 05310: v_lshl_add_u64 v[6:7], v[8:9], 2, s[50:51]
    dd 0xbf870291    ; 05318: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(TRANS32_DEP_1)
    dd 0xd6520006, 0x04190502    ; 0531c: v_lshl_add_u64 v[6:7], v[2:3], 2, v[6:7]
    dd 0xcf4100c1, 0x000b0081, 0x08000b03    ; 05324: v_dual_add_nc_u32 v3, -1, v11 :: v_dual_add_nc_u32 v8, 1, v11
    dd 0xbf870091    ; 05330: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf4d3103, 0x0a0b1308, 0x0d0a0b09    ; 05334: v_dual_fma_f32 v9, -v3, v11, v10 :: v_dual_fma_f32 v13, -v8, v11, v10
    dd 0xd4160002, 0x02021280    ; 05340: v_cmp_ge_f32_e64 s2, 0, v9
    dd 0xbf870112    ; 05348: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd4110003, 0x02021a80    ; 0534c: v_cmp_lt_f32_e64 s3, 0, v13
    dd 0xd5010003, 0x000a070b    ; 05354: v_cndmask_b32_e64 v3, v11, v3, s2
    dd 0xbf870091    ; 0535c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010003, 0x000e1103    ; 05360: v_cndmask_b32_e64 v3, v3, v8, s3
    dd 0x101006ff, 0x37800000    ; 05368: v_mul_f32_e32 v8, 0x37800000, v3
    dd 0xbf870091    ; 05370: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x02061103    ; 05374: v_cndmask_b32_e32 v3, v3, v8, vcc_lo
    dd 0xd5010003, 0x00061503    ; 05378: v_cndmask_b32_e64 v3, v3, v10, s1
    dd 0xbf880f9f    ; 05380: s_wait_alu depctr_va_vdst(0)
    dd 0xee06807c, 0x01880000, 0x00000006    ; 05384: global_store_b32 v[6:7], v3, off scope:SCOPE_DEV
    dd 0xbfc50000    ; 05390: s_wait_xcnt 0x0
    dd 0x8c7e057e    ; 05394: s_or_b32 exec_lo, exec_lo, s5
    dd 0x7c980290    ; 05398: v_cmp_gt_u32_e32 vcc_lo, 16, v1
    dd 0x8b7e6a7e    ; 0539c: s_and_b32 exec_lo, exec_lo, vcc_lo
    dd 0xbfa500d1    ; 053a0: s_cbranch_execz 209
    dd 0xbf88ff83    ; 053a4: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a0604a0    ; 053a8: v_add_nc_u32_e32 v3, 32, v2
    dd 0xbf870001    ; 053ac: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7c88063d    ; 053b0: v_cmp_gt_i32_e32 vcc_lo, s61, v3
    dd 0x8b7e6a7e    ; 053b4: s_and_b32 exec_lo, exec_lo, vcc_lo
    dd 0xbfa500cb    ; 053b8: s_cbranch_execz 203
    dd 0xd6460003, 0x04110501    ; 053bc: v_lshl_add_u32 v3, v1, 2, v4
    dd 0xbf880f9f    ; 053c4: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d80080, 0x06000003    ; 053c8: ds_load_b32 v6, v3 offset:128
    dd 0xd8d80cc0, 0x07000003    ; 053d0: ds_load_b32 v7, v3 offset:3264
    dd 0xbfc00000    ; 053d8: s_wait_loadcnt 0x0
    dd 0xd8d81900, 0x08000003    ; 053dc: ds_load_b32 v8, v3 offset:6400
    dd 0xd8d82540, 0x09000003    ; 053e4: ds_load_b32 v9, v3 offset:9536
    dd 0xd8d83180, 0x0a000003    ; 053ec: ds_load_b32 v10, v3 offset:12672
    dd 0xd8d83dc0, 0x0b000003    ; 053f4: ds_load_b32 v11, v3 offset:15808
    dd 0xd8d84a00, 0x0d000003    ; 053fc: ds_load_b32 v13, v3 offset:18944
    dd 0xbf88ff83    ; 05404: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd8d85640, 0x03000003    ; 05408: ds_load_b32 v3, v3 offset:22080
    dd 0xbfc60007    ; 05410: s_wait_dscnt 0x7
    dd 0x060c0c80    ; 05414: v_add_f32_e32 v6, 0, v6
    dd 0xbfc60006    ; 05418: s_wait_dscnt 0x6
    dd 0xbf8700a1    ; 0541c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x060c0f06    ; 05420: v_add_f32_e32 v6, v6, v7
    dd 0xbfc60005    ; 05424: s_wait_dscnt 0x5
    dd 0x060c1106    ; 05428: v_add_f32_e32 v6, v6, v8
    dd 0xbfc60004    ; 0542c: s_wait_dscnt 0x4
    dd 0xbf8700a1    ; 05430: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x060c1306    ; 05434: v_add_f32_e32 v6, v6, v9
    dd 0xbfc60003    ; 05438: s_wait_dscnt 0x3
    dd 0x060c1506    ; 0543c: v_add_f32_e32 v6, v6, v10
    dd 0xbfc60002    ; 05440: s_wait_dscnt 0x2
    dd 0xbf8700a1    ; 05444: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x060c1706    ; 05448: v_add_f32_e32 v6, v6, v11
    dd 0xbfc60001    ; 0544c: s_wait_dscnt 0x1
    dd 0x060c1b06    ; 05450: v_add_f32_e32 v6, v6, v13
    dd 0xbfc60000    ; 05454: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 05458: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870091    ; 0545c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06060706    ; 05460: v_add_f32_e32 v3, v6, v3
    dd 0xd6fc7c06, 0x040c8844    ; 05464: v_div_scale_f32 v6, null, s68, s68, v3
    dd 0xd6fc6a07, 0x040c8903    ; 0546c: v_div_scale_f32 v7, vcc_lo, v3, s68, v3
    dd 0xbf8702a2    ; 05474: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(TRANS32_DEP_1)
    dd 0x7e105506    ; 05478: v_rcp_f32_e32 v8, v6
    dd 0x7e000000    ; 0547c: v_nop
    dd 0xd6130009, 0x23ca1106    ; 05480: v_fma_f32 v9, -v6, v8, 1.0
    dd 0xbf870091    ; 05488: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x56101109    ; 0548c: v_fmac_f32_e32 v8, v9, v8
    dd 0x10121107    ; 05490: v_mul_f32_e32 v9, v7, v8
    dd 0xbf870091    ; 05494: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd613000a, 0x241e1306    ; 05498: v_fma_f32 v10, -v6, v9, v7
    dd 0x5612110a    ; 054a0: v_fmac_f32_e32 v9, v10, v8
    dd 0xbf870091    ; 054a4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6130006, 0x241e1306    ; 054a8: v_fma_f32 v6, -v6, v9, v7
    dd 0xd6370006, 0x04261106    ; 054b0: v_div_fmas_f32 v6, v6, v8, v9
    dd 0xbf870091    ; 054b8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6270006, 0x040c8906    ; 054bc: v_div_fixup_f32 v6, v6, s68, v3
    dd 0xd5010006, 0x00020706    ; 054c4: v_cndmask_b32_e64 v6, v6, v3, s0
    dd 0xbe82007e    ; 054cc: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 054d0: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d3c0cff, 0x41a00000    ; 054d4: v_cmpx_nlt_f32_e32 0x41a00000, v6
    dd 0xbfa50050    ; 054dc: s_cbranch_execz 80
    dd 0xd5080103, 0x0201ff06, 0xbfb8aa3b    ; 054e0: v_mul_f32_e64 v3, |v6|, 0xbfb8aa3b
    dd 0xd41b016a, 0x0201ff06, 0x42ce8ed0    ; 054ec: v_cmp_ngt_f32_e64 vcc_lo, |v6|, 0x42ce8ed0
    dd 0xd41e0101, 0x0201ff06, 0xc2b17218    ; 054f8: v_cmp_nlt_f32_e64 s1, |v6|, 0xc2b17218
    dd 0xbf870123    ; 05504: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x7e104703    ; 05508: v_rndne_f32_e32 v8, v3
    dd 0xd6130109, 0x840dff06, 0xbfb8aa3b    ; 0550c: v_fma_f32 v9, |v6|, 0xbfb8aa3b, -v3
    dd 0x08061103    ; 05518: v_sub_f32_e32 v3, v3, v8
    dd 0xbf870122    ; 0551c: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xd6130109, 0x0425ff06, 0xb2a5705f    ; 05520: v_fma_f32 v9, |v6|, 0xb2a5705f, v9
    dd 0x7e101108    ; 0552c: v_cvt_i32_f32_e32 v8, v8
    dd 0x06061303    ; 05530: v_add_f32_e32 v3, v3, v9
    dd 0xbf8702a1    ; 05534: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(TRANS32_DEP_1)
    dd 0x7e064b03    ; 05538: v_exp_f32_e32 v3, v3
    dd 0x7e000000    ; 0553c: v_nop
    dd 0xd71c0003, 0x02021103    ; 05540: v_ldexp_f32 v3, v3, v8
    dd 0xbf870091    ; 05548: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x02060680    ; 0554c: v_cndmask_b32_e32 v3, 0, v3, vcc_lo
    dd 0xd5010003, 0x000606ff, 0x7f800000    ; 05550: v_cndmask_b32_e64 v3, 0x7f800000, v3, s1
    dd 0xbe81007e    ; 0555c: s_mov_b32 s1, exec_lo
    dd 0xbf870001    ; 05560: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d3606ff, 0x3c23d70a    ; 05564: v_cmpx_ngt_f32_e32 0x3c23d70a, v3
    dd 0x8d01017e    ; 0556c: s_xor_b32 s1, exec_lo, s1
    dd 0xbfa5001e    ; 05570: s_cbranch_execz 30
    dd 0x060e06f2    ; 05574: v_add_f32_e32 v7, 1.0, v3
    dd 0xbf870131    ; 05578: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0x7c280eff, 0x00800000    ; 0557c: v_cmp_gt_f32_e32 vcc_lo, 0x800000, v7
    dd 0xd5010008, 0x01a94080    ; 05584: v_cndmask_b32_e64 v8, 0, 32, vcc_lo
    dd 0xd5010009, 0x01a9fe80, 0x41b17218    ; 0558c: v_cndmask_b32_e64 v9, 0, 0x41b17218, vcc_lo
    dd 0xd71c0007, 0x02021107    ; 05598: v_ldexp_f32 v7, v7, v8
    dd 0xbf8702a1    ; 055a0: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(TRANS32_DEP_1)
    dd 0x7e0e4f07    ; 055a4: v_log_f32_e32 v7, v7
    dd 0x7e000000    ; 055a8: v_nop
    dd 0x10100eff, 0x3f317217    ; 055ac: v_mul_f32_e32 v8, 0x3f317217, v7
    dd 0xd411016a, 0x0201ff07, 0x7f800000    ; 055b4: v_cmp_lt_f32_e64 vcc_lo, |v7|, 0x7f800000
    dd 0xbf870092    ; 055c0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd613000a, 0x8421ff07, 0x3f317217    ; 055c4: v_fma_f32 v10, v7, 0x3f317217, -v8
    dd 0x58141507, 0x3377d1cf    ; 055d0: v_fmamk_f32 v10, v7, 0x3377d1cf, v10
    dd 0xbf870091    ; 055d8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06101508    ; 055dc: v_add_f32_e32 v8, v8, v10
    dd 0x020e1107    ; 055e0: v_cndmask_b32_e32 v7, v7, v8, vcc_lo
    dd 0xbf870001    ; 055e4: s_delay_alu instid0(VALU_DEP_1)
    dd 0x080e1307    ; 055e8: v_sub_f32_e32 v7, v7, v9
    dd 0xbe813001    ; 055ec: s_and_not1_saveexec_b32 s1, s1
    dd 0x100e06ff, 0xbeaaaaab    ; 055f0: v_mul_f32_e32 v7, 0xbeaaaaab, v3
    dd 0xbf870091    ; 055f8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x060e0ef0    ; 055fc: v_add_f32_e32 v7, 0.5, v7
    dd 0x100e0f03    ; 05600: v_mul_f32_e32 v7, v3, v7
    dd 0xbf870091    ; 05604: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x080e0ef2    ; 05608: v_sub_f32_e32 v7, 1.0, v7
    dd 0x100e0f03    ; 0560c: v_mul_f32_e32 v7, v3, v7
    dd 0x8c7e017e    ; 05610: s_or_b32 exec_lo, exec_lo, s1
    dd 0x2c060c80    ; 05614: v_max_num_f32_e32 v3, 0, v6
    dd 0xbf870001    ; 05618: s_delay_alu instid0(VALU_DEP_1)
    dd 0x060c0f03    ; 0561c: v_add_f32_e32 v6, v3, v7
    dd 0x8c7e027e    ; 05620: s_or_b32 exec_lo, exec_lo, s2
    dd 0xd6fa0008, 0x02007b0c    ; 05624: v_mad_nc_u64_u32 v[8:9], v12, s61, 0
    dd 0x3406049f    ; 0562c: v_ashrrev_i32_e32 v3, 31, v2
    dd 0xbf870223    ; 05630: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0x7c280cff, 0x0f800000    ; 05634: v_cmp_gt_f32_e32 vcc_lo, 0xf800000, v6
    dd 0x100e0cff, 0x4f800000    ; 0563c: v_mul_f32_e32 v7, 0x4f800000, v6
    dd 0xd6350009, 0x04247b05    ; 05644: v_mad_u32 v9, v5, s61, v9
    dd 0xbf870092    ; 0564c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x020a0f06    ; 05650: v_cndmask_b32_e32 v5, v6, v7, vcc_lo
    dd 0x7e146705    ; 05654: v_sqrt_f32_e32 v10, v5
    dd 0xd47e0001, 0x0201ff05, 0x00000260    ; 05658: v_cmp_class_f32_e64 s1, v5, 0x260
    dd 0xbf870093    ; 05664: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6520006, 0x00c90508    ; 05668: v_lshl_add_u64 v[6:7], v[8:9], 2, s[50:51]
    dd 0xd6520006, 0x04190502    ; 05670: v_lshl_add_u64 v[6:7], v[2:3], 2, v[6:7]
    dd 0xbf870095    ; 05678: s_delay_alu instid0(TRANS32_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf4100c1, 0x000a0081, 0x08000a03    ; 0567c: v_dual_add_nc_u32 v3, -1, v10 :: v_dual_add_nc_u32 v8, 1, v10
    dd 0xcf4d3103, 0x050a1308, 0x0b050a09    ; 05688: v_dual_fma_f32 v9, -v3, v10, v5 :: v_dual_fma_f32 v11, -v8, v10, v5
    dd 0xbf870111    ; 05694: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd4160002, 0x02021280    ; 05698: v_cmp_ge_f32_e64 s2, 0, v9
    dd 0xd4110003, 0x02021680    ; 056a0: v_cmp_lt_f32_e64 s3, 0, v11
    dd 0xbf870092    ; 056a8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010003, 0x000a070a    ; 056ac: v_cndmask_b32_e64 v3, v10, v3, s2
    dd 0xd5010003, 0x000e1103    ; 056b4: v_cndmask_b32_e64 v3, v3, v8, s3
    dd 0xbf870091    ; 056bc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x101006ff, 0x37800000    ; 056c0: v_mul_f32_e32 v8, 0x37800000, v3
    dd 0x02061103    ; 056c8: v_cndmask_b32_e32 v3, v3, v8, vcc_lo
    dd 0xbf870001    ; 056cc: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd5010003, 0x00060b03    ; 056d0: v_cndmask_b32_e64 v3, v3, v5, s1
    dd 0xbf880f9f    ; 056d8: s_wait_alu depctr_va_vdst(0)
    dd 0xee06807c, 0x01880000, 0x00008006    ; 056dc: global_store_b32 v[6:7], v3, off offset:128 scope:SCOPE_DEV
    dd 0xbfc50000    ; 056e8: s_wait_xcnt 0x0
    dd 0x8c7e047e    ; 056ec: s_or_b32 exec_lo, exec_lo, s4
    dd 0x4a0a1888    ; 056f0: v_add_nc_u32_e32 v5, 8, v12
    dd 0xbe84007e    ; 056f4: s_mov_b32 s4, exec_lo
    dd 0xbf870001    ; 056f8: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d880a3c    ; 056fc: v_cmpx_gt_i32_e32 s60, v5
    dd 0xbfa501a7    ; 05700: s_cbranch_execz 423
    dd 0xbf88ff83    ; 05704: s_wait_alu depctr_vm_vsrc(0)
    dd 0x340c0a9f    ; 05708: v_ashrrev_i32_e32 v6, 31, v5
    dd 0xbe85007e    ; 0570c: s_mov_b32 s5, exec_lo
    dd 0x7d88043d    ; 05710: v_cmpx_gt_i32_e32 s61, v2
    dd 0xbfa500cc    ; 05714: s_cbranch_execz 204
    dd 0xd6460003, 0x04110501    ; 05718: v_lshl_add_u32 v3, v1, 2, v4
    dd 0xbf880f9f    ; 05720: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d80620, 0x07000003    ; 05724: ds_load_b32 v7, v3 offset:1568
    dd 0xbfc00000    ; 0572c: s_wait_loadcnt 0x0
    dd 0xd8d81260, 0x08000003    ; 05730: ds_load_b32 v8, v3 offset:4704
    dd 0xd8d81ea0, 0x09000003    ; 05738: ds_load_b32 v9, v3 offset:7840
    dd 0xd8d82ae0, 0x0a000003    ; 05740: ds_load_b32 v10, v3 offset:10976
    dd 0xd8d83720, 0x0b000003    ; 05748: ds_load_b32 v11, v3 offset:14112
    dd 0xd8d84360, 0x0d000003    ; 05750: ds_load_b32 v13, v3 offset:17248
    dd 0xd8d84fa0, 0x0e000003    ; 05758: ds_load_b32 v14, v3 offset:20384
    dd 0xbf88ff83    ; 05760: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd8d85be0, 0x03000003    ; 05764: ds_load_b32 v3, v3 offset:23520
    dd 0xbfc60007    ; 0576c: s_wait_dscnt 0x7
    dd 0x060e0e80    ; 05770: v_add_f32_e32 v7, 0, v7
    dd 0xbfc60006    ; 05774: s_wait_dscnt 0x6
    dd 0xbf8700a1    ; 05778: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x060e1107    ; 0577c: v_add_f32_e32 v7, v7, v8
    dd 0xbfc60005    ; 05780: s_wait_dscnt 0x5
    dd 0x060e1307    ; 05784: v_add_f32_e32 v7, v7, v9
    dd 0xbfc60004    ; 05788: s_wait_dscnt 0x4
    dd 0xbf8700a1    ; 0578c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x060e1507    ; 05790: v_add_f32_e32 v7, v7, v10
    dd 0xbfc60003    ; 05794: s_wait_dscnt 0x3
    dd 0x060e1707    ; 05798: v_add_f32_e32 v7, v7, v11
    dd 0xbfc60002    ; 0579c: s_wait_dscnt 0x2
    dd 0xbf8700a1    ; 057a0: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x060e1b07    ; 057a4: v_add_f32_e32 v7, v7, v13
    dd 0xbfc60001    ; 057a8: s_wait_dscnt 0x1
    dd 0x060e1d07    ; 057ac: v_add_f32_e32 v7, v7, v14
    dd 0xbfc60000    ; 057b0: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 057b4: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870091    ; 057b8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06060707    ; 057bc: v_add_f32_e32 v3, v7, v3
    dd 0xd6fc7c07, 0x040c8844    ; 057c0: v_div_scale_f32 v7, null, s68, s68, v3
    dd 0xd6fc6a08, 0x040c8903    ; 057c8: v_div_scale_f32 v8, vcc_lo, v3, s68, v3
    dd 0xbf8702a2    ; 057d0: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(TRANS32_DEP_1)
    dd 0x7e125507    ; 057d4: v_rcp_f32_e32 v9, v7
    dd 0x7e000000    ; 057d8: v_nop
    dd 0xd613000a, 0x23ca1307    ; 057dc: v_fma_f32 v10, -v7, v9, 1.0
    dd 0xbf870091    ; 057e4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x5612130a    ; 057e8: v_fmac_f32_e32 v9, v10, v9
    dd 0x10141308    ; 057ec: v_mul_f32_e32 v10, v8, v9
    dd 0xbf870091    ; 057f0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd613000b, 0x24221507    ; 057f4: v_fma_f32 v11, -v7, v10, v8
    dd 0x5614130b    ; 057fc: v_fmac_f32_e32 v10, v11, v9
    dd 0xbf870091    ; 05800: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6130007, 0x24221507    ; 05804: v_fma_f32 v7, -v7, v10, v8
    dd 0xd6370007, 0x042a1307    ; 0580c: v_div_fmas_f32 v7, v7, v9, v10
    dd 0xbf870091    ; 05814: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6270007, 0x040c8907    ; 05818: v_div_fixup_f32 v7, v7, s68, v3
    dd 0xd5010007, 0x00020707    ; 05820: v_cndmask_b32_e64 v7, v7, v3, s0
    dd 0xbe82007e    ; 05828: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 0582c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d3c0eff, 0x41a00000    ; 05830: v_cmpx_nlt_f32_e32 0x41a00000, v7
    dd 0xbfa50050    ; 05838: s_cbranch_execz 80
    dd 0xd5080103, 0x0201ff07, 0xbfb8aa3b    ; 0583c: v_mul_f32_e64 v3, |v7|, 0xbfb8aa3b
    dd 0xd41b016a, 0x0201ff07, 0x42ce8ed0    ; 05848: v_cmp_ngt_f32_e64 vcc_lo, |v7|, 0x42ce8ed0
    dd 0xd41e0101, 0x0201ff07, 0xc2b17218    ; 05854: v_cmp_nlt_f32_e64 s1, |v7|, 0xc2b17218
    dd 0xbf870123    ; 05860: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x7e124703    ; 05864: v_rndne_f32_e32 v9, v3
    dd 0xd613010a, 0x840dff07, 0xbfb8aa3b    ; 05868: v_fma_f32 v10, |v7|, 0xbfb8aa3b, -v3
    dd 0x08061303    ; 05874: v_sub_f32_e32 v3, v3, v9
    dd 0xbf870122    ; 05878: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xd613010a, 0x0429ff07, 0xb2a5705f    ; 0587c: v_fma_f32 v10, |v7|, 0xb2a5705f, v10
    dd 0x7e121109    ; 05888: v_cvt_i32_f32_e32 v9, v9
    dd 0x06061503    ; 0588c: v_add_f32_e32 v3, v3, v10
    dd 0xbf8702a1    ; 05890: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(TRANS32_DEP_1)
    dd 0x7e064b03    ; 05894: v_exp_f32_e32 v3, v3
    dd 0x7e000000    ; 05898: v_nop
    dd 0xd71c0003, 0x02021303    ; 0589c: v_ldexp_f32 v3, v3, v9
    dd 0xbf870091    ; 058a4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x02060680    ; 058a8: v_cndmask_b32_e32 v3, 0, v3, vcc_lo
    dd 0xd5010003, 0x000606ff, 0x7f800000    ; 058ac: v_cndmask_b32_e64 v3, 0x7f800000, v3, s1
    dd 0xbe81007e    ; 058b8: s_mov_b32 s1, exec_lo
    dd 0xbf870001    ; 058bc: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d3606ff, 0x3c23d70a    ; 058c0: v_cmpx_ngt_f32_e32 0x3c23d70a, v3
    dd 0x8d01017e    ; 058c8: s_xor_b32 s1, exec_lo, s1
    dd 0xbfa5001e    ; 058cc: s_cbranch_execz 30
    dd 0x061006f2    ; 058d0: v_add_f32_e32 v8, 1.0, v3
    dd 0xbf870131    ; 058d4: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0x7c2810ff, 0x00800000    ; 058d8: v_cmp_gt_f32_e32 vcc_lo, 0x800000, v8
    dd 0xd5010009, 0x01a94080    ; 058e0: v_cndmask_b32_e64 v9, 0, 32, vcc_lo
    dd 0xd501000a, 0x01a9fe80, 0x41b17218    ; 058e8: v_cndmask_b32_e64 v10, 0, 0x41b17218, vcc_lo
    dd 0xd71c0008, 0x02021308    ; 058f4: v_ldexp_f32 v8, v8, v9
    dd 0xbf8702a1    ; 058fc: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(TRANS32_DEP_1)
    dd 0x7e104f08    ; 05900: v_log_f32_e32 v8, v8
    dd 0x7e000000    ; 05904: v_nop
    dd 0x101210ff, 0x3f317217    ; 05908: v_mul_f32_e32 v9, 0x3f317217, v8
    dd 0xd411016a, 0x0201ff08, 0x7f800000    ; 05910: v_cmp_lt_f32_e64 vcc_lo, |v8|, 0x7f800000
    dd 0xbf870092    ; 0591c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd613000b, 0x8425ff08, 0x3f317217    ; 05920: v_fma_f32 v11, v8, 0x3f317217, -v9
    dd 0x58161708, 0x3377d1cf    ; 0592c: v_fmamk_f32 v11, v8, 0x3377d1cf, v11
    dd 0xbf870091    ; 05934: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06121709    ; 05938: v_add_f32_e32 v9, v9, v11
    dd 0x02101308    ; 0593c: v_cndmask_b32_e32 v8, v8, v9, vcc_lo
    dd 0xbf870001    ; 05940: s_delay_alu instid0(VALU_DEP_1)
    dd 0x08101508    ; 05944: v_sub_f32_e32 v8, v8, v10
    dd 0xbe813001    ; 05948: s_and_not1_saveexec_b32 s1, s1
    dd 0x101006ff, 0xbeaaaaab    ; 0594c: v_mul_f32_e32 v8, 0xbeaaaaab, v3
    dd 0xbf870091    ; 05954: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x061010f0    ; 05958: v_add_f32_e32 v8, 0.5, v8
    dd 0x10101103    ; 0595c: v_mul_f32_e32 v8, v3, v8
    dd 0xbf870091    ; 05960: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x081010f2    ; 05964: v_sub_f32_e32 v8, 1.0, v8
    dd 0x10101103    ; 05968: v_mul_f32_e32 v8, v3, v8
    dd 0x8c7e017e    ; 0596c: s_or_b32 exec_lo, exec_lo, s1
    dd 0x2c060e80    ; 05970: v_max_num_f32_e32 v3, 0, v7
    dd 0xbf870001    ; 05974: s_delay_alu instid0(VALU_DEP_1)
    dd 0x060e1103    ; 05978: v_add_f32_e32 v7, v3, v8
    dd 0x8c7e027e    ; 0597c: s_or_b32 exec_lo, exec_lo, s2
    dd 0xd6fa0008, 0x02007b05    ; 05980: v_mad_nc_u64_u32 v[8:9], v5, s61, 0
    dd 0x3406049f    ; 05988: v_ashrrev_i32_e32 v3, 31, v2
    dd 0xbf870223    ; 0598c: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0x7c280eff, 0x0f800000    ; 05990: v_cmp_gt_f32_e32 vcc_lo, 0xf800000, v7
    dd 0x10140eff, 0x4f800000    ; 05998: v_mul_f32_e32 v10, 0x4f800000, v7
    dd 0xd6350009, 0x04247b06    ; 059a0: v_mad_u32 v9, v6, s61, v9
    dd 0xbf870092    ; 059a8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x020e1507    ; 059ac: v_cndmask_b32_e32 v7, v7, v10, vcc_lo
    dd 0x7e146707    ; 059b0: v_sqrt_f32_e32 v10, v7
    dd 0xd47e0001, 0x0201ff07, 0x00000260    ; 059b4: v_cmp_class_f32_e64 s1, v7, 0x260
    dd 0xbf870093    ; 059c0: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6520008, 0x00c90508    ; 059c4: v_lshl_add_u64 v[8:9], v[8:9], 2, s[50:51]
    dd 0xd6520008, 0x04210502    ; 059cc: v_lshl_add_u64 v[8:9], v[2:3], 2, v[8:9]
    dd 0xbf870095    ; 059d4: s_delay_alu instid0(TRANS32_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf4100c1, 0x000a0081, 0x0b000a03    ; 059d8: v_dual_add_nc_u32 v3, -1, v10 :: v_dual_add_nc_u32 v11, 1, v10
    dd 0xd613000d, 0x241e1503    ; 059e4: v_fma_f32 v13, -v3, v10, v7
    dd 0xbf870112    ; 059ec: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd613000e, 0x241e150b    ; 059f0: v_fma_f32 v14, -v11, v10, v7
    dd 0xd4160002, 0x02021a80    ; 059f8: v_cmp_ge_f32_e64 s2, 0, v13
    dd 0xbf870112    ; 05a00: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd4110003, 0x02021c80    ; 05a04: v_cmp_lt_f32_e64 s3, 0, v14
    dd 0xd5010003, 0x000a070a    ; 05a0c: v_cndmask_b32_e64 v3, v10, v3, s2
    dd 0xbf870091    ; 05a14: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010003, 0x000e1703    ; 05a18: v_cndmask_b32_e64 v3, v3, v11, s3
    dd 0x101406ff, 0x37800000    ; 05a20: v_mul_f32_e32 v10, 0x37800000, v3
    dd 0xbf870091    ; 05a28: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x02061503    ; 05a2c: v_cndmask_b32_e32 v3, v3, v10, vcc_lo
    dd 0xd5010003, 0x00060f03    ; 05a30: v_cndmask_b32_e64 v3, v3, v7, s1
    dd 0xbf880f9f    ; 05a38: s_wait_alu depctr_va_vdst(0)
    dd 0xee06807c, 0x01880000, 0x00000008    ; 05a3c: global_store_b32 v[8:9], v3, off scope:SCOPE_DEV
    dd 0xbfc50000    ; 05a48: s_wait_xcnt 0x0
    dd 0x8c7e057e    ; 05a4c: s_or_b32 exec_lo, exec_lo, s5
    dd 0x7c980290    ; 05a50: v_cmp_gt_u32_e32 vcc_lo, 16, v1
    dd 0x8b7e6a7e    ; 05a54: s_and_b32 exec_lo, exec_lo, vcc_lo
    dd 0xbfa500d1    ; 05a58: s_cbranch_execz 209
    dd 0xbf88ff83    ; 05a5c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a0604a0    ; 05a60: v_add_nc_u32_e32 v3, 32, v2
    dd 0xbf870001    ; 05a64: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7c88063d    ; 05a68: v_cmp_gt_i32_e32 vcc_lo, s61, v3
    dd 0x8b7e6a7e    ; 05a6c: s_and_b32 exec_lo, exec_lo, vcc_lo
    dd 0xbfa500cb    ; 05a70: s_cbranch_execz 203
    dd 0xd6460003, 0x04110501    ; 05a74: v_lshl_add_u32 v3, v1, 2, v4
    dd 0xbf880f9f    ; 05a7c: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d806a0, 0x04000003    ; 05a80: ds_load_b32 v4, v3 offset:1696
    dd 0xd8d812e0, 0x07000003    ; 05a88: ds_load_b32 v7, v3 offset:4832
    dd 0xbfc00000    ; 05a90: s_wait_loadcnt 0x0
    dd 0xd8d81f20, 0x08000003    ; 05a94: ds_load_b32 v8, v3 offset:7968
    dd 0xd8d82b60, 0x09000003    ; 05a9c: ds_load_b32 v9, v3 offset:11104
    dd 0xd8d837a0, 0x0a000003    ; 05aa4: ds_load_b32 v10, v3 offset:14240
    dd 0xd8d843e0, 0x0b000003    ; 05aac: ds_load_b32 v11, v3 offset:17376
    dd 0xd8d85020, 0x0d000003    ; 05ab4: ds_load_b32 v13, v3 offset:20512
    dd 0xbf88ff83    ; 05abc: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd8d85c60, 0x03000003    ; 05ac0: ds_load_b32 v3, v3 offset:23648
    dd 0xbfc60007    ; 05ac8: s_wait_dscnt 0x7
    dd 0x06080880    ; 05acc: v_add_f32_e32 v4, 0, v4
    dd 0xbfc60006    ; 05ad0: s_wait_dscnt 0x6
    dd 0xbf8700a1    ; 05ad4: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x06080f04    ; 05ad8: v_add_f32_e32 v4, v4, v7
    dd 0xbfc60005    ; 05adc: s_wait_dscnt 0x5
    dd 0x06081104    ; 05ae0: v_add_f32_e32 v4, v4, v8
    dd 0xbfc60004    ; 05ae4: s_wait_dscnt 0x4
    dd 0xbf8700a1    ; 05ae8: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x06081304    ; 05aec: v_add_f32_e32 v4, v4, v9
    dd 0xbfc60003    ; 05af0: s_wait_dscnt 0x3
    dd 0x06081504    ; 05af4: v_add_f32_e32 v4, v4, v10
    dd 0xbfc60002    ; 05af8: s_wait_dscnt 0x2
    dd 0xbf8700a1    ; 05afc: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x06081704    ; 05b00: v_add_f32_e32 v4, v4, v11
    dd 0xbfc60001    ; 05b04: s_wait_dscnt 0x1
    dd 0x06081b04    ; 05b08: v_add_f32_e32 v4, v4, v13
    dd 0xbfc60000    ; 05b0c: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 05b10: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870091    ; 05b14: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06060704    ; 05b18: v_add_f32_e32 v3, v4, v3
    dd 0xd6fc7c04, 0x040c8844    ; 05b1c: v_div_scale_f32 v4, null, s68, s68, v3
    dd 0xd6fc6a07, 0x040c8903    ; 05b24: v_div_scale_f32 v7, vcc_lo, v3, s68, v3
    dd 0xbf8702a2    ; 05b2c: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(TRANS32_DEP_1)
    dd 0x7e105504    ; 05b30: v_rcp_f32_e32 v8, v4
    dd 0x7e000000    ; 05b34: v_nop
    dd 0xd6130009, 0x23ca1104    ; 05b38: v_fma_f32 v9, -v4, v8, 1.0
    dd 0xbf870091    ; 05b40: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x56101109    ; 05b44: v_fmac_f32_e32 v8, v9, v8
    dd 0x10121107    ; 05b48: v_mul_f32_e32 v9, v7, v8
    dd 0xbf870091    ; 05b4c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd613000a, 0x241e1304    ; 05b50: v_fma_f32 v10, -v4, v9, v7
    dd 0x5612110a    ; 05b58: v_fmac_f32_e32 v9, v10, v8
    dd 0xbf870091    ; 05b5c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6130004, 0x241e1304    ; 05b60: v_fma_f32 v4, -v4, v9, v7
    dd 0xd6370004, 0x04261104    ; 05b68: v_div_fmas_f32 v4, v4, v8, v9
    dd 0xbf870091    ; 05b70: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6270004, 0x040c8904    ; 05b74: v_div_fixup_f32 v4, v4, s68, v3
    dd 0xd5010004, 0x00020704    ; 05b7c: v_cndmask_b32_e64 v4, v4, v3, s0
    dd 0xbe81007e    ; 05b84: s_mov_b32 s1, exec_lo
    dd 0xbf870001    ; 05b88: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d3c08ff, 0x41a00000    ; 05b8c: v_cmpx_nlt_f32_e32 0x41a00000, v4
    dd 0xbfa50050    ; 05b94: s_cbranch_execz 80
    dd 0xd5080103, 0x0201ff04, 0xbfb8aa3b    ; 05b98: v_mul_f32_e64 v3, |v4|, 0xbfb8aa3b
    dd 0xd41b016a, 0x0201ff04, 0x42ce8ed0    ; 05ba4: v_cmp_ngt_f32_e64 vcc_lo, |v4|, 0x42ce8ed0
    dd 0xd41e0100, 0x0201ff04, 0xc2b17218    ; 05bb0: v_cmp_nlt_f32_e64 s0, |v4|, 0xc2b17218
    dd 0xbf870123    ; 05bbc: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x7e104703    ; 05bc0: v_rndne_f32_e32 v8, v3
    dd 0xd6130109, 0x840dff04, 0xbfb8aa3b    ; 05bc4: v_fma_f32 v9, |v4|, 0xbfb8aa3b, -v3
    dd 0x08061103    ; 05bd0: v_sub_f32_e32 v3, v3, v8
    dd 0xbf870122    ; 05bd4: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xd6130109, 0x0425ff04, 0xb2a5705f    ; 05bd8: v_fma_f32 v9, |v4|, 0xb2a5705f, v9
    dd 0x7e101108    ; 05be4: v_cvt_i32_f32_e32 v8, v8
    dd 0x06061303    ; 05be8: v_add_f32_e32 v3, v3, v9
    dd 0xbf8702a1    ; 05bec: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(TRANS32_DEP_1)
    dd 0x7e064b03    ; 05bf0: v_exp_f32_e32 v3, v3
    dd 0x7e000000    ; 05bf4: v_nop
    dd 0xd71c0003, 0x02021103    ; 05bf8: v_ldexp_f32 v3, v3, v8
    dd 0xbf870091    ; 05c00: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x02060680    ; 05c04: v_cndmask_b32_e32 v3, 0, v3, vcc_lo
    dd 0xd5010003, 0x000206ff, 0x7f800000    ; 05c08: v_cndmask_b32_e64 v3, 0x7f800000, v3, s0
    dd 0xbe80007e    ; 05c14: s_mov_b32 s0, exec_lo
    dd 0xbf870001    ; 05c18: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d3606ff, 0x3c23d70a    ; 05c1c: v_cmpx_ngt_f32_e32 0x3c23d70a, v3
    dd 0x8d00007e    ; 05c24: s_xor_b32 s0, exec_lo, s0
    dd 0xbfa5001e    ; 05c28: s_cbranch_execz 30
    dd 0x060e06f2    ; 05c2c: v_add_f32_e32 v7, 1.0, v3
    dd 0xbf870131    ; 05c30: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0x7c280eff, 0x00800000    ; 05c34: v_cmp_gt_f32_e32 vcc_lo, 0x800000, v7
    dd 0xd5010008, 0x01a94080    ; 05c3c: v_cndmask_b32_e64 v8, 0, 32, vcc_lo
    dd 0xd5010009, 0x01a9fe80, 0x41b17218    ; 05c44: v_cndmask_b32_e64 v9, 0, 0x41b17218, vcc_lo
    dd 0xd71c0007, 0x02021107    ; 05c50: v_ldexp_f32 v7, v7, v8
    dd 0xbf8702a1    ; 05c58: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(TRANS32_DEP_1)
    dd 0x7e0e4f07    ; 05c5c: v_log_f32_e32 v7, v7
    dd 0x7e000000    ; 05c60: v_nop
    dd 0x10100eff, 0x3f317217    ; 05c64: v_mul_f32_e32 v8, 0x3f317217, v7
    dd 0xd411016a, 0x0201ff07, 0x7f800000    ; 05c6c: v_cmp_lt_f32_e64 vcc_lo, |v7|, 0x7f800000
    dd 0xbf870092    ; 05c78: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd613000a, 0x8421ff07, 0x3f317217    ; 05c7c: v_fma_f32 v10, v7, 0x3f317217, -v8
    dd 0x58141507, 0x3377d1cf    ; 05c88: v_fmamk_f32 v10, v7, 0x3377d1cf, v10
    dd 0xbf870091    ; 05c90: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06101508    ; 05c94: v_add_f32_e32 v8, v8, v10
    dd 0x020e1107    ; 05c98: v_cndmask_b32_e32 v7, v7, v8, vcc_lo
    dd 0xbf870001    ; 05c9c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x080e1307    ; 05ca0: v_sub_f32_e32 v7, v7, v9
    dd 0xbe803000    ; 05ca4: s_and_not1_saveexec_b32 s0, s0
    dd 0x100e06ff, 0xbeaaaaab    ; 05ca8: v_mul_f32_e32 v7, 0xbeaaaaab, v3
    dd 0xbf870091    ; 05cb0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x060e0ef0    ; 05cb4: v_add_f32_e32 v7, 0.5, v7
    dd 0x100e0f03    ; 05cb8: v_mul_f32_e32 v7, v3, v7
    dd 0xbf870091    ; 05cbc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x080e0ef2    ; 05cc0: v_sub_f32_e32 v7, 1.0, v7
    dd 0x100e0f03    ; 05cc4: v_mul_f32_e32 v7, v3, v7
    dd 0x8c7e007e    ; 05cc8: s_or_b32 exec_lo, exec_lo, s0
    dd 0x2c060880    ; 05ccc: v_max_num_f32_e32 v3, 0, v4
    dd 0xbf870001    ; 05cd0: s_delay_alu instid0(VALU_DEP_1)
    dd 0x06080f03    ; 05cd4: v_add_f32_e32 v4, v3, v7
    dd 0x8c7e017e    ; 05cd8: s_or_b32 exec_lo, exec_lo, s1
    dd 0xd6fa0008, 0x02007b05    ; 05cdc: v_mad_nc_u64_u32 v[8:9], v5, s61, 0
    dd 0x3406049f    ; 05ce4: v_ashrrev_i32_e32 v3, 31, v2
    dd 0xbf870223    ; 05ce8: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0x7c2808ff, 0x0f800000    ; 05cec: v_cmp_gt_f32_e32 vcc_lo, 0xf800000, v4
    dd 0x100a08ff, 0x4f800000    ; 05cf4: v_mul_f32_e32 v5, 0x4f800000, v4
    dd 0xd6350009, 0x04247b06    ; 05cfc: v_mad_u32 v9, v6, s61, v9
    dd 0xbf870092    ; 05d04: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x020c0b04    ; 05d08: v_cndmask_b32_e32 v6, v4, v5, vcc_lo
    dd 0x7e0e6706    ; 05d0c: v_sqrt_f32_e32 v7, v6
    dd 0xd47e0000, 0x0201ff06, 0x00000260    ; 05d10: v_cmp_class_f32_e64 s0, v6, 0x260
    dd 0xbf870093    ; 05d1c: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6520004, 0x00c90508    ; 05d20: v_lshl_add_u64 v[4:5], v[8:9], 2, s[50:51]
    dd 0xd6520002, 0x04110502    ; 05d28: v_lshl_add_u64 v[2:3], v[2:3], 2, v[4:5]
    dd 0xbf870095    ; 05d30: s_delay_alu instid0(TRANS32_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf4100c1, 0x00070081, 0x05000704    ; 05d34: v_dual_add_nc_u32 v4, -1, v7 :: v_dual_add_nc_u32 v5, 1, v7
    dd 0xcf4d3104, 0x06071305, 0x09060708    ; 05d40: v_dual_fma_f32 v8, -v4, v7, v6 :: v_dual_fma_f32 v9, -v5, v7, v6
    dd 0xbf870111    ; 05d4c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd4160001, 0x02021080    ; 05d50: v_cmp_ge_f32_e64 s1, 0, v8
    dd 0xd4110002, 0x02021280    ; 05d58: v_cmp_lt_f32_e64 s2, 0, v9
    dd 0xbf870092    ; 05d60: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010004, 0x00060907    ; 05d64: v_cndmask_b32_e64 v4, v7, v4, s1
    dd 0xd5010004, 0x000a0b04    ; 05d6c: v_cndmask_b32_e64 v4, v4, v5, s2
    dd 0xbf870091    ; 05d74: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x100a08ff, 0x37800000    ; 05d78: v_mul_f32_e32 v5, 0x37800000, v4
    dd 0x02080b04    ; 05d80: v_cndmask_b32_e32 v4, v4, v5, vcc_lo
    dd 0xbf870001    ; 05d84: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd5010004, 0x00020d04    ; 05d88: v_cndmask_b32_e64 v4, v4, v6, s0
    dd 0xbf880f9f    ; 05d90: s_wait_alu depctr_va_vdst(0)
    dd 0xee06807c, 0x02080000, 0x00008002    ; 05d94: global_store_b32 v[2:3], v4, off offset:128 scope:SCOPE_DEV
    dd 0xbfc50000    ; 05da0: s_wait_xcnt 0x0
    dd 0x8c7e047e    ; 05da4: s_or_b32 exec_lo, exec_lo, s4
    dd 0xbfc10000    ; 05da8: s_wait_storecnt 0x0
    dd 0xbe804ec1    ; 05dac: s_barrier_signal -1
    dd 0xd44a0000, 0x02020080    ; 05db0: v_cmp_eq_u32_e64 s0, 0, v0
    dd 0xbf94ffff    ; 05db8: s_barrier_wait 0xffff
    dd 0xbe812000    ; 05dbc: s_and_saveexec_b32 s1, s0
    dd 0xbfa50014    ; 05dc0: s_cbranch_execz 20
    dd 0xbf88ff83    ; 05dc4: s_wait_alu depctr_vm_vsrc(0)
    dd 0xca1000ff, 0x02020042, 0x0004b400    ; 05dc8: v_dual_mov_b32 v2, 0x4b400 :: v_dual_mov_b32 v3, s66
    dd 0x8102c143    ; 05dd4: s_add_co_i32 s2, s67, -1
    dd 0xbf870009    ; 05dd8: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x7e080202    ; 05ddc: v_mov_b32_e32 v4, s2
    dd 0xbf880f9f    ; 05de0: s_wait_alu depctr_va_vdst(0)
    dd 0xee0fc034, 0x02190003, 0x00000403    ; 05de4: global_atomic_inc_u32 v3, v3, v4, s[52:53] offset:4 scale_offset th:TH_ATOMIC_RETURN scope:SCOPE_DEV
    dd 0xbfc00000    ; 05df0: s_wait_loadcnt 0x0
    dd 0x7c940602    ; 05df4: v_cmp_eq_u32_e32 vcc_lo, s2, v3
    dd 0xbfc50000    ; 05df8: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 05dfc: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd5010003, 0x01a90280    ; 05e00: v_cndmask_b32_e64 v3, 0, 1, vcc_lo
    dd 0xbf880f9f    ; 05e08: s_wait_alu depctr_va_vdst(0)
    dd 0xd8340000, 0x00000302    ; 05e0c: ds_store_b32 v2, v3
    dd 0x8c7e017e    ; 05e14: s_or_b32 exec_lo, exec_lo, s1
    dd 0xbfc60000    ; 05e18: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 05e1c: s_barrier_signal -1
    dd 0xbf88ff83    ; 05e20: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e0402ff, 0x0004b400    ; 05e24: v_mov_b32_e32 v2, 0x4b400
    dd 0xbf94ffff    ; 05e2c: s_barrier_wait 0xffff
    dd 0xbf880f9f    ; 05e30: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d80000, 0x02000002    ; 05e34: ds_load_b32 v2, v2
    dd 0xbfc60000    ; 05e3c: s_wait_dscnt 0x0
    dd 0x7c940480    ; 05e40: v_cmp_eq_u32_e32 vcc_lo, 0, v2
    dd 0xbfa41a3b    ; 05e44: s_cbranch_vccnz 6715
    dd 0xbfc00000    ; 05e48: s_wait_loadcnt 0x0
    dd 0xbfc10000    ; 05e4c: s_wait_storecnt 0x0
    dd 0xee0ac07c, 0x00040000, 0x00000000    ; 05e50: global_inv scope:SCOPE_SE
    dd 0xbfc00000    ; 05e5c: s_wait_loadcnt 0x0
    dd 0xbf06863e    ; 05e60: s_cmp_eq_u32 s62, 6
    dd 0x980180c1    ; 05e64: s_cselect_b32 s1, -1, 0
    dd 0xbf8704d9    ; 05e68: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_4) | instid1(SALU_CYCLE_1)
    dd 0x8b01014a    ; 05e6c: s_and_b32 s1, s74, s1
    dd 0xbf06ff3d, 0x00000080    ; 05e70: s_cmp_eq_u32 s61, 0x80
    dd 0x980280c1    ; 05e78: s_cselect_b32 s2, -1, 0
    dd 0xbf06833e    ; 05e7c: s_cmp_eq_u32 s62, 3
    dd 0x980380c1    ; 05e80: s_cselect_b32 s3, -1, 0
    dd 0x8b020302    ; 05e84: s_and_b32 s2, s2, s3
    dd 0xbf870499    ; 05e88: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8f1b0201    ; 05e8c: s_nor_b32 s27, s1, s2
    dd 0x8b6a1b7e    ; 05e90: s_and_b32 vcc_lo, exec_lo, s27
    dd 0xbfa4123c    ; 05e94: s_cbranch_vccnz 4668
    dd 0xcf452082, 0x00010088, 0x34543335    ; 05e98: v_dual_lshlrev_b32 v53, 2, v1 :: v_dual_bitop2_b32 v52, 8, v51 bitop3:0x54
    dd 0x8b6a477e    ; 05ea4: s_and_b32 vcc_lo, exec_lo, s71
    dd 0xbfa41541    ; 05ea8: s_cbranch_vccnz 5441
    dd 0xbe8900c1    ; 05eac: s_mov_b32 s9, -1
    dd 0xbe980080    ; 05eb0: s_mov_b32 s24, 0
    dd 0x8b6a097e    ; 05eb4: s_and_b32 vcc_lo, exec_lo, s9
    dd 0xbfa30ac4    ; 05eb8: s_cbranch_vccz 2756
    dd 0xbe99007e    ; 05ebc: s_mov_b32 s25, exec_lo
    dd 0x7d886648    ; 05ec0: v_cmpx_gt_i32_e32 s72, v51
    dd 0xbfa50ac0    ; 05ec4: s_cbranch_execz 2752
    dd 0xbf88ff83    ; 05ec8: s_wait_alu depctr_vm_vsrc(0)
    dd 0xca220080, 0x03026a82    ; 05ecc: v_dual_mov_b32 v3, 0 :: v_dual_lshlrev_b32 v2, 2, v53
    dd 0xd4440001, 0x02026848    ; 05ed4: v_cmp_gt_i32_e64 s1, s72, v52
    dd 0x3a6c6ac0    ; 05edc: v_xor_b32_e32 v54, 64, v53
    dd 0xbf882f9f    ; 05ee0: s_wait_alu depctr_va_vdst(2)
    dd 0xee05c030, 0x00000022, 0x00040002    ; 05ee4: global_load_b128 v[34:37], v2, s[48:49] offset:1024
    dd 0x50080432    ; 05ef0: v_add_nc_u64_e32 v[4:5], s[50:51], v[2:3]
    dd 0xbf850001    ; 05ef4: s_clause 0x1
    dd 0xee05c030, 0x0000001c, 0x00020002    ; 05ef8: global_load_b128 v[28:31], v2, s[48:49] offset:512
    dd 0xee05c030, 0x00000038, 0x00000002    ; 05f04: global_load_b128 v[56:59], v2, s[48:49]
    dd 0xbfc50000    ; 05f10: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 05f14: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd5010002, 0x00066880    ; 05f18: v_cndmask_b32_e64 v2, 0, v52, s1
    dd 0xd6fb001a, 0x0411ff0c, 0x00000600    ; 05f20: v_mad_nc_i64_i32 v[26:27], v12, 0x600, v[4:5]
    dd 0xbf870092    ; 05f2c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a040422    ; 05f30: v_add_nc_u32_e32 v2, s34, v2
    dd 0xd6fb0020, 0x0411ff02, 0x00000600    ; 05f34: v_mad_nc_i64_i32 v[32:33], v2, 0x600, v[4:5]
    dd 0xbf882f9f    ; 05f40: s_wait_alu depctr_va_vdst(2)
    dd 0xbf850002    ; 05f44: s_clause 0x2
    dd 0xee05c07c, 0x00000016, 0x0004001a    ; 05f48: global_load_b128 v[22:25], v[26:27], off offset:1024
    dd 0xee05c07c, 0x00000012, 0x0002001a    ; 05f54: global_load_b128 v[18:21], v[26:27], off offset:512
    dd 0xee05c07c, 0x0000000e, 0x0000001a    ; 05f60: global_load_b128 v[14:17], v[26:27], off
    dd 0xbf880f9f    ; 05f6c: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850002    ; 05f70: s_clause 0x2
    dd 0xee05c07c, 0x00000002, 0x00000020    ; 05f74: global_load_b128 v[2:5], v[32:33], off
    dd 0xee05c07c, 0x00000006, 0x00020020    ; 05f80: global_load_b128 v[6:9], v[32:33], off offset:512
    dd 0xee05c07c, 0x0000000a, 0x00040020    ; 05f8c: global_load_b128 v[10:13], v[32:33], off offset:1024
    dd 0xbfc00005    ; 05f98: s_wait_loadcnt 0x5
    dd 0xcc294026, 0x1a024918    ; 05f9c: v_pk_add_f32 v[38:39], v[24:25], v[36:37]
    dd 0xbfc00004    ; 05fa4: s_wait_loadcnt 0x4
    dd 0xcc29402e, 0x1a023d14    ; 05fa8: v_pk_add_f32 v[46:47], v[20:21], v[30:31]
    dd 0xbfc00003    ; 05fb0: s_wait_loadcnt 0x3
    dd 0xcc29402a, 0x1a027510    ; 05fb4: v_pk_add_f32 v[42:43], v[16:17], v[58:59]
    dd 0xcc294030, 0x1a023912    ; 05fbc: v_pk_add_f32 v[48:49], v[18:19], v[28:29]
    dd 0xcc29402c, 0x1a02710e    ; 05fc4: v_pk_add_f32 v[44:45], v[14:15], v[56:57]
    dd 0xcc294028, 0x1a024516    ; 05fcc: v_pk_add_f32 v[40:41], v[22:23], v[34:35]
    dd 0xbfc00002    ; 05fd4: s_wait_loadcnt 0x2
    dd 0xbfc50003    ; 05fd8: s_wait_xcnt 0x3
    dd 0xbf88ff8f    ; 05fdc: s_wait_alu depctr_vm_vsrc(3)
    dd 0xcc29401a, 0x1a027504    ; 05fe0: v_pk_add_f32 v[26:27], v[4:5], v[58:59]
    dd 0xbfc00001    ; 05fe8: s_wait_loadcnt 0x1
    dd 0xbfc50000    ; 05fec: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 05ff0: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcc294020, 0x1a023d08    ; 05ff4: v_pk_add_f32 v[32:33], v[8:9], v[30:31]
    dd 0xcc29401e, 0x1a023906    ; 05ffc: v_pk_add_f32 v[30:31], v[6:7], v[28:29]
    dd 0xcc29401c, 0x1a027102    ; 06004: v_pk_add_f32 v[28:29], v[2:3], v[56:57]
    dd 0xbfc00000    ; 0600c: s_wait_loadcnt 0x0
    dd 0xcc294024, 0x1a02490c    ; 06010: v_pk_add_f32 v[36:37], v[12:13], v[36:37]
    dd 0xcc294022, 0x1a02450a    ; 06018: v_pk_add_f32 v[34:35], v[10:11], v[34:35]
    dd 0xd62a0037, 0x04aa5b2c    ; 06020: v_max3_num_f32 v55, v44, v45, v42
    dd 0xd62a0038, 0x04ba6330    ; 06028: v_max3_num_f32 v56, v48, v49, v46
    dd 0xd62a0039, 0x049a5328    ; 06030: v_max3_num_f32 v57, v40, v41, v38
    dd 0xd62a003a, 0x046a3b1c    ; 06038: v_max3_num_f32 v58, v28, v29, v26
    dd 0xd62a003b, 0x04823f1e    ; 06040: v_max3_num_f32 v59, v30, v31, v32
    dd 0xd62a003c, 0x04924722    ; 06048: v_max3_num_f32 v60, v34, v35, v36
    dd 0xd62a0037, 0x04e25737    ; 06050: v_max3_num_f32 v55, v55, v43, v56
    dd 0xbf870113    ; 06058: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd62a0038, 0x04ee373a    ; 0605c: v_max3_num_f32 v56, v58, v27, v59
    dd 0xd62a0037, 0x04e65f37    ; 06064: v_max3_num_f32 v55, v55, v47, v57
    dd 0xbf870092    ; 0606c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd62a0038, 0x04f24338    ; 06070: v_max3_num_f32 v56, v56, v33, v60
    dd 0xcf28a137, 0x00270138, 0x3700253b    ; 06078: v_dual_max_num_f32 v59, v55, v39 :: v_dual_max_num_f32 v55, v56, v37
    dd 0xbf870111    ; 06084: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x7e7002fa, 0xff01613b    ; 06088: v_mov_b32_dpp v56, v59 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0x7e7202fa, 0xff016137    ; 06090: v_mov_b32_dpp v57, v55 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf870112    ; 06098: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x2c70713b    ; 0609c: v_max_num_f32_e32 v56, v59, v56
    dd 0x2c727337    ; 060a0: v_max_num_f32_e32 v57, v55, v57
    dd 0xbf870112    ; 060a4: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x7e7402fa, 0xff016238    ; 060a8: v_mov_b32_dpp v58, v56 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0x7e7802fa, 0xff016239    ; 060b0: v_mov_b32_dpp v60, v57 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 060b8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xca947538, 0x38387939    ; 060bc: v_dual_max_num_f32 v56, v56, v58 :: v_dual_max_num_f32 v57, v57, v60
    dd 0x7e7402fa, 0xff016438    ; 060c4: v_mov_b32_dpp v58, v56 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870092    ; 060cc: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x7e7802fa, 0xff016439    ; 060d0: v_mov_b32_dpp v60, v57 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xca947538, 0x38387939    ; 060d8: v_dual_max_num_f32 v56, v56, v58 :: v_dual_max_num_f32 v57, v57, v60
    dd 0xbf870111    ; 060e0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x7e7402fa, 0xff016838    ; 060e4: v_mov_b32_dpp v58, v56 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0x7e7802fa, 0xff016839    ; 060ec: v_mov_b32_dpp v60, v57 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf870001    ; 060f4: s_delay_alu instid0(VALU_DEP_1)
    dd 0xca947538, 0x38387939    ; 060f8: v_dual_max_num_f32 v56, v56, v58 :: v_dual_max_num_f32 v57, v57, v60
    dd 0xbf880f9f    ; 06100: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x3c003836    ; 06104: ds_bpermute_b32 v60, v54, v56
    dd 0xdacc0000, 0x3a003936    ; 0610c: ds_bpermute_b32 v58, v54, v57
    dd 0xbfc60001    ; 06114: s_wait_dscnt 0x1
    dd 0xbf88ff87    ; 06118: s_wait_alu depctr_vm_vsrc(1)
    dd 0x2c707938    ; 0611c: v_max_num_f32_e32 v56, v56, v60
    dd 0xbf870001    ; 06120: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd412000d, 0x0202713b    ; 06124: v_cmp_eq_f32_e64 s13, v59, v56
    dd 0xd412000c, 0x02027127    ; 0612c: v_cmp_eq_f32_e64 s12, v39, v56
    dd 0xd412000b, 0x02027126    ; 06134: v_cmp_eq_f32_e64 s11, v38, v56
    dd 0xd412000a, 0x02027129    ; 0613c: v_cmp_eq_f32_e64 s10, v41, v56
    dd 0xd4120009, 0x02027128    ; 06144: v_cmp_eq_f32_e64 s9, v40, v56
    dd 0xd4120008, 0x0202712f    ; 0614c: v_cmp_eq_f32_e64 s8, v47, v56
    dd 0xd4120007, 0x0202712e    ; 06154: v_cmp_eq_f32_e64 s7, v46, v56
    dd 0xd4120006, 0x02027131    ; 0615c: v_cmp_eq_f32_e64 s6, v49, v56
    dd 0xd4120005, 0x02027130    ; 06164: v_cmp_eq_f32_e64 s5, v48, v56
    dd 0xd4120004, 0x0202712b    ; 0616c: v_cmp_eq_f32_e64 s4, v43, v56
    dd 0xd4120003, 0x0202712a    ; 06174: v_cmp_eq_f32_e64 s3, v42, v56
    dd 0xd4120002, 0x0202712d    ; 0617c: v_cmp_eq_f32_e64 s2, v45, v56
    dd 0x7c24712c    ; 06184: v_cmp_eq_f32_e32 vcc_lo, v44, v56
    dd 0xd5010038, 0x00311680    ; 06188: v_cndmask_b32_e64 v56, 0, 11, s12
    dd 0xbe8f080d    ; 06190: s_ctz_i32_b32 s15, s13
    dd 0xbf07800d    ; 06194: s_cmp_lg_u32 s13, 0
    dd 0x9824800f    ; 06198: s_cselect_b32 s36, s15, 0
    dd 0xbf8704a1    ; 0619c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xd5010038, 0x002d1538    ; 061a0: v_cndmask_b32_e64 v56, v56, 10, s11
    dd 0x810ec10d    ; 061a8: s_add_co_i32 s14, s13, -1
    dd 0x8b0e0e0d    ; 061ac: s_and_b32 s14, s13, s14
    dd 0xbf870091    ; 061b0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010038, 0x00291338    ; 061b4: v_cndmask_b32_e64 v56, v56, 9, s10
    dd 0xd5010038, 0x00251138    ; 061bc: v_cndmask_b32_e64 v56, v56, 8, s9
    dd 0xbf870091    ; 061c4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010038, 0x00210f38    ; 061c8: v_cndmask_b32_e64 v56, v56, 7, s8
    dd 0xd5010038, 0x001d0d38    ; 061d0: v_cndmask_b32_e64 v56, v56, 6, s7
    dd 0xbf870091    ; 061d8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010038, 0x00190b38    ; 061dc: v_cndmask_b32_e64 v56, v56, 5, s6
    dd 0xd5010038, 0x00150938    ; 061e4: v_cndmask_b32_e64 v56, v56, 4, s5
    dd 0xbf870091    ; 061ec: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010038, 0x00110738    ; 061f0: v_cndmask_b32_e64 v56, v56, 3, s4
    dd 0xd5010038, 0x000d0538    ; 061f8: v_cndmask_b32_e64 v56, v56, 2, s3
    dd 0xbf870091    ; 06200: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010038, 0x00090338    ; 06204: v_cndmask_b32_e64 v56, v56, 1, s2
    dd 0xd5010038, 0x01a90138    ; 0620c: v_cndmask_b32_e64 v56, v56, 0, vcc_lo
    dd 0xbf870091    ; 06214: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf452085, 0x00380083, 0x3c40383b    ; 06218: v_dual_lshlrev_b32 v59, 5, v56 :: v_dual_bitop2_b32 v60, 3, v56 bitop3:0x40
    dd 0x367676ff, 0x7fffff80    ; 06224: v_and_b32_e32 v59, 0x7fffff80, v59
    dd 0xbf870001    ; 0622c: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd658003b, 0x04d6773c    ; 06230: v_or3_b32 v59, v60, v59, v53
    dd 0xbfa21940    ; 06238: s_cbranch_scc1 6464
    dd 0xbfc60000    ; 0623c: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 06240: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf289139, 0x003a010e, 0x3a0c1939    ; 06244: v_dual_max_num_f32 v57, v57, v58 :: v_dual_cndmask_b32 v58, v14, v25, s12
    dd 0xd760001e, 0x0200493b    ; 06250: v_readlane_b32 s30, v59, s36
    dd 0xbf870192    ; 06258: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd4120017, 0x02027337    ; 0625c: v_cmp_eq_f32_e64 s23, v55, v57
    dd 0xd501003a, 0x002e313a    ; 06264: v_cndmask_b32_e64 v58, v58, v24, s11
    dd 0xd4120016, 0x02027325    ; 0626c: v_cmp_eq_f32_e64 s22, v37, v57
    dd 0xd412000b, 0x02027324    ; 06274: v_cmp_eq_f32_e64 s11, v36, v57
    dd 0xd412000c, 0x02027323    ; 0627c: v_cmp_eq_f32_e64 s12, v35, v57
    dd 0xd412000d, 0x02027322    ; 06284: v_cmp_eq_f32_e64 s13, v34, v57
    dd 0xd412000e, 0x02027321    ; 0628c: v_cmp_eq_f32_e64 s14, v33, v57
    dd 0xd412000f, 0x02027320    ; 06294: v_cmp_eq_f32_e64 s15, v32, v57
    dd 0xd4120010, 0x0202731f    ; 0629c: v_cmp_eq_f32_e64 s16, v31, v57
    dd 0xd4120011, 0x0202731e    ; 062a4: v_cmp_eq_f32_e64 s17, v30, v57
    dd 0xd4120012, 0x0202731b    ; 062ac: v_cmp_eq_f32_e64 s18, v27, v57
    dd 0xd4120013, 0x0202731a    ; 062b4: v_cmp_eq_f32_e64 s19, v26, v57
    dd 0xd4120014, 0x0202731d    ; 062bc: v_cmp_eq_f32_e64 s20, v29, v57
    dd 0xd4120015, 0x0202731c    ; 062c4: v_cmp_eq_f32_e64 s21, v28, v57
    dd 0xd5010039, 0x002a2f3a    ; 062cc: v_cndmask_b32_e64 v57, v58, v23, s10
    dd 0xd501003a, 0x00591680    ; 062d4: v_cndmask_b32_e64 v58, 0, 11, s22
    dd 0xbe8a0817    ; 062dc: s_ctz_i32_b32 s10, s23
    dd 0xbf078017    ; 062e0: s_cmp_lg_u32 s23, 0
    dd 0xbf870112    ; 062e4: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x00262d39    ; 062e8: v_cndmask_b32_e64 v57, v57, v22, s9
    dd 0xd501003a, 0x002d153a    ; 062f0: v_cndmask_b32_e64 v58, v58, 10, s11
    dd 0x9809800a    ; 062f8: s_cselect_b32 s9, s10, 0
    dd 0x811cc117    ; 062fc: s_add_co_i32 s28, s23, -1
    dd 0xbf870112    ; 06300: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x00222b39    ; 06304: v_cndmask_b32_e64 v57, v57, v21, s8
    dd 0xd501003a, 0x0031133a    ; 0630c: v_cndmask_b32_e64 v58, v58, 9, s12
    dd 0x8b081c17    ; 06314: s_and_b32 s8, s23, s28
    dd 0xbf870112    ; 06318: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x001e2939    ; 0631c: v_cndmask_b32_e64 v57, v57, v20, s7
    dd 0xd501003a, 0x0035113a    ; 06324: v_cndmask_b32_e64 v58, v58, 8, s13
    dd 0xbf870112    ; 0632c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x001a2739    ; 06330: v_cndmask_b32_e64 v57, v57, v19, s6
    dd 0xd501003a, 0x00390f3a    ; 06338: v_cndmask_b32_e64 v58, v58, 7, s14
    dd 0xbf870112    ; 06340: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x00162539    ; 06344: v_cndmask_b32_e64 v57, v57, v18, s5
    dd 0xd501003a, 0x003d0d3a    ; 0634c: v_cndmask_b32_e64 v58, v58, 6, s15
    dd 0xbf870112    ; 06354: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x00122339    ; 06358: v_cndmask_b32_e64 v57, v57, v17, s4
    dd 0xd501003a, 0x00410b3a    ; 06360: v_cndmask_b32_e64 v58, v58, 5, s16
    dd 0xbf870112    ; 06368: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x000e2139    ; 0636c: v_cndmask_b32_e64 v57, v57, v16, s3
    dd 0xd501003a, 0x0045093a    ; 06374: v_cndmask_b32_e64 v58, v58, 4, s17
    dd 0xbf870112    ; 0637c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x000a1f39    ; 06380: v_cndmask_b32_e64 v57, v57, v15, s2
    dd 0xd501003a, 0x0049073a    ; 06388: v_cndmask_b32_e64 v58, v58, 3, s18
    dd 0xbf870112    ; 06390: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x02721d39    ; 06394: v_cndmask_b32_e32 v57, v57, v14, vcc_lo
    dd 0xd501003a, 0x004d053a    ; 06398: v_cndmask_b32_e64 v58, v58, 2, s19
    dd 0xbf870112    ; 063a0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd760001d, 0x02004939    ; 063a4: v_readlane_b32 s29, v57, s36
    dd 0xd5010039, 0x0051033a    ; 063ac: v_cndmask_b32_e64 v57, v58, 1, s20
    dd 0xbf870091    ; 063b4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010039, 0x00550139    ; 063b8: v_cndmask_b32_e64 v57, v57, 0, s21
    dd 0xcf452085, 0x00390083, 0x3b40393a    ; 063c0: v_dual_lshlrev_b32 v58, 5, v57 :: v_dual_bitop2_b32 v59, 3, v57 bitop3:0x40
    dd 0xbf870091    ; 063cc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x367474ff, 0x7fffff80    ; 063d0: v_and_b32_e32 v58, 0x7fffff80, v58
    dd 0xd658003a, 0x04d6753b    ; 063d8: v_or3_b32 v58, v59, v58, v53
    dd 0xbfa218fd    ; 063e0: s_cbranch_scc1 6397
    dd 0xd501003b, 0x005a1b02    ; 063e4: v_cndmask_b32_e64 v59, v2, v13, s22
    dd 0xbf870112    ; 063ec: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd760001f, 0x0200133a    ; 063f0: v_readlane_b32 s31, v58, s9
    dd 0xd501003a, 0x002e193b    ; 063f8: v_cndmask_b32_e64 v58, v59, v12, s11
    dd 0xbf870091    ; 06400: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003a, 0x0032173a    ; 06404: v_cndmask_b32_e64 v58, v58, v11, s12
    dd 0xd501003a, 0x0036153a    ; 0640c: v_cndmask_b32_e64 v58, v58, v10, s13
    dd 0xbf870091    ; 06414: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003a, 0x003a133a    ; 06418: v_cndmask_b32_e64 v58, v58, v9, s14
    dd 0xd501003a, 0x003e113a    ; 06420: v_cndmask_b32_e64 v58, v58, v8, s15
    dd 0xbf870091    ; 06428: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003a, 0x00420f3a    ; 0642c: v_cndmask_b32_e64 v58, v58, v7, s16
    dd 0xd501003a, 0x00460d3a    ; 06434: v_cndmask_b32_e64 v58, v58, v6, s17
    dd 0xbf870091    ; 0643c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003a, 0x004a0b3a    ; 06440: v_cndmask_b32_e64 v58, v58, v5, s18
    dd 0xd501003a, 0x004e093a    ; 06448: v_cndmask_b32_e64 v58, v58, v4, s19
    dd 0xbf870091    ; 06450: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003a, 0x0052073a    ; 06454: v_cndmask_b32_e64 v58, v58, v3, s20
    dd 0xd501003a, 0x0056053a    ; 0645c: v_cndmask_b32_e64 v58, v58, v2, s21
    dd 0xbf870001    ; 06464: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd760001c, 0x0200133a    ; 06468: v_readlane_b32 s28, v58, s9
    dd 0xbe8d007e    ; 06470: s_mov_b32 s13, exec_lo
    dd 0x7d940209    ; 06474: v_cmpx_eq_u32_e32 s9, v1
    dd 0xbfa50047    ; 06478: s_cbranch_execz 71
    dd 0x7c9a7287    ; 0647c: v_cmp_ne_u32_e32 vcc_lo, 7, v57
    dd 0xd44d0002, 0x02027286    ; 06480: v_cmp_ne_u32_e64 s2, 6, v57
    dd 0xd44d0003, 0x02027285    ; 06488: v_cmp_ne_u32_e64 s3, 5, v57
    dd 0xd44d0004, 0x02027284    ; 06490: v_cmp_ne_u32_e64 s4, 4, v57
    dd 0xd44d0005, 0x02027283    ; 06498: v_cmp_ne_u32_e64 s5, 3, v57
    dd 0xd44d0006, 0x02027282    ; 064a0: v_cmp_ne_u32_e64 s6, 2, v57
    dd 0xd44d0007, 0x02027281    ; 064a8: v_cmp_ne_u32_e64 s7, 1, v57
    dd 0xd44d0008, 0x02027280    ; 064b0: v_cmp_ne_u32_e64 s8, 0, v57
    dd 0xd44d0009, 0x0202728b    ; 064b8: v_cmp_ne_u32_e64 s9, 11, v57
    dd 0xd44d000a, 0x0202728a    ; 064c0: v_cmp_ne_u32_e64 s10, 10, v57
    dd 0xd44d000b, 0x02027289    ; 064c8: v_cmp_ne_u32_e64 s11, 9, v57
    dd 0xd44d000c, 0x02027288    ; 064d0: v_cmp_ne_u32_e64 s12, 8, v57
    dd 0x024242ff, 0xff800000    ; 064d8: v_cndmask_b32_e32 v33, 0xff800000, v33, vcc_lo
    dd 0xd5010020, 0x000a40ff, 0xff800000    ; 064e0: v_cndmask_b32_e64 v32, 0xff800000, v32, s2
    dd 0xd501001f, 0x000e3eff, 0xff800000    ; 064ec: v_cndmask_b32_e64 v31, 0xff800000, v31, s3
    dd 0xd501001e, 0x00123cff, 0xff800000    ; 064f8: v_cndmask_b32_e64 v30, 0xff800000, v30, s4
    dd 0xd501001b, 0x001636ff, 0xff800000    ; 06504: v_cndmask_b32_e64 v27, 0xff800000, v27, s5
    dd 0xd501001a, 0x001a34ff, 0xff800000    ; 06510: v_cndmask_b32_e64 v26, 0xff800000, v26, s6
    dd 0xd501001d, 0x001e3aff, 0xff800000    ; 0651c: v_cndmask_b32_e64 v29, 0xff800000, v29, s7
    dd 0xd501001c, 0x002238ff, 0xff800000    ; 06528: v_cndmask_b32_e64 v28, 0xff800000, v28, s8
    dd 0xd5010025, 0x00264aff, 0xff800000    ; 06534: v_cndmask_b32_e64 v37, 0xff800000, v37, s9
    dd 0xd5010024, 0x002a48ff, 0xff800000    ; 06540: v_cndmask_b32_e64 v36, 0xff800000, v36, s10
    dd 0xd5010023, 0x002e46ff, 0xff800000    ; 0654c: v_cndmask_b32_e64 v35, 0xff800000, v35, s11
    dd 0xd5010022, 0x003244ff, 0xff800000    ; 06558: v_cndmask_b32_e64 v34, 0xff800000, v34, s12
    dd 0xd62a0037, 0x046a3b1c    ; 06564: v_max3_num_f32 v55, v28, v29, v26
    dd 0xd62a0039, 0x04823f1e    ; 0656c: v_max3_num_f32 v57, v30, v31, v32
    dd 0xbf870113    ; 06574: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd62a003a, 0x04924722    ; 06578: v_max3_num_f32 v58, v34, v35, v36
    dd 0xd62a0037, 0x04e63737    ; 06580: v_max3_num_f32 v55, v55, v27, v57
    dd 0xbf870091    ; 06588: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd62a0037, 0x04ea4337    ; 0658c: v_max3_num_f32 v55, v55, v33, v58
    dd 0x2c6e4b37    ; 06594: v_max_num_f32_e32 v55, v55, v37
    dd 0x8c7e0d7e    ; 06598: s_or_b32 exec_lo, exec_lo, s13
    dd 0xbf870001    ; 0659c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7e7202fa, 0xff016137    ; 065a0: v_mov_b32_dpp v57, v55 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0x7c940224    ; 065a8: v_cmp_eq_u32_e32 vcc_lo, s36, v1
    dd 0xd44d0002, 0x02027080    ; 065ac: v_cmp_ne_u32_e64 s2, 0, v56
    dd 0xd44d0003, 0x02027081    ; 065b4: v_cmp_ne_u32_e64 s3, 1, v56
    dd 0xd44d0004, 0x02027082    ; 065bc: v_cmp_ne_u32_e64 s4, 2, v56
    dd 0xd44d0005, 0x02027083    ; 065c4: v_cmp_ne_u32_e64 s5, 3, v56
    dd 0xd44d0006, 0x02027084    ; 065cc: v_cmp_ne_u32_e64 s6, 4, v56
    dd 0xd44d0007, 0x02027085    ; 065d4: v_cmp_ne_u32_e64 s7, 5, v56
    dd 0xd44d0008, 0x02027086    ; 065dc: v_cmp_ne_u32_e64 s8, 6, v56
    dd 0xd44d0009, 0x02027087    ; 065e4: v_cmp_ne_u32_e64 s9, 7, v56
    dd 0xd44d000a, 0x02027088    ; 065ec: v_cmp_ne_u32_e64 s10, 8, v56
    dd 0xd44d000b, 0x02027089    ; 065f4: v_cmp_ne_u32_e64 s11, 9, v56
    dd 0xd44d000c, 0x0202708a    ; 065fc: v_cmp_ne_u32_e64 s12, 10, v56
    dd 0xd44d000d, 0x0202708b    ; 06604: v_cmp_ne_u32_e64 s13, 11, v56
    dd 0xd5010038, 0x000a58ff, 0xff800000    ; 0660c: v_cndmask_b32_e64 v56, 0xff800000, v44, s2
    dd 0xd501003a, 0x000e5aff, 0xff800000    ; 06618: v_cndmask_b32_e64 v58, 0xff800000, v45, s3
    dd 0xd501003b, 0x001254ff, 0xff800000    ; 06624: v_cndmask_b32_e64 v59, 0xff800000, v42, s4
    dd 0xd501003c, 0x001656ff, 0xff800000    ; 06630: v_cndmask_b32_e64 v60, 0xff800000, v43, s5
    dd 0xd501003d, 0x001a60ff, 0xff800000    ; 0663c: v_cndmask_b32_e64 v61, 0xff800000, v48, s6
    dd 0xd501003e, 0x001e62ff, 0xff800000    ; 06648: v_cndmask_b32_e64 v62, 0xff800000, v49, s7
    dd 0xd501003f, 0x00225cff, 0xff800000    ; 06654: v_cndmask_b32_e64 v63, 0xff800000, v46, s8
    dd 0xd5010040, 0x00265eff, 0xff800000    ; 06660: v_cndmask_b32_e64 v64, 0xff800000, v47, s9
    dd 0xd5010041, 0x002a50ff, 0xff800000    ; 0666c: v_cndmask_b32_e64 v65, 0xff800000, v40, s10
    dd 0xd5010042, 0x002e52ff, 0xff800000    ; 06678: v_cndmask_b32_e64 v66, 0xff800000, v41, s11
    dd 0xd5010043, 0x00324cff, 0xff800000    ; 06684: v_cndmask_b32_e64 v67, 0xff800000, v38, s12
    dd 0xbe8200ff, 0xff800000    ; 06690: s_mov_b32 s2, 0xff800000
    dd 0xbf8701b9    ; 06698: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(VALU_DEP_3)
    dd 0xcf24a002, 0x0d270137, 0x39003944    ; 0669c: v_dual_cndmask_b32 v68, s2, v39, s13 :: v_dual_max_num_f32 v57, v55, v57
    dd 0xca52812f, 0x2f2e7f2e    ; 066a8: v_dual_cndmask_b32 v47, v47, v64 :: v_dual_cndmask_b32 v46, v46, v63
    dd 0xca527d31, 0x31307b30    ; 066b0: v_dual_cndmask_b32 v49, v49, v62 :: v_dual_cndmask_b32 v48, v48, v61
    dd 0x7e7a02fa, 0xff016239    ; 066b8: v_mov_b32_dpp v61, v57 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xca52792b, 0x2b2a772a    ; 066c0: v_dual_cndmask_b32 v43, v43, v60 :: v_dual_cndmask_b32 v42, v42, v59
    dd 0xca52752d, 0x2d2c712c    ; 066c8: v_dual_cndmask_b32 v45, v45, v58 :: v_dual_cndmask_b32 v44, v44, v56
    dd 0xca528927, 0x27268726    ; 066d0: v_dual_cndmask_b32 v39, v39, v68 :: v_dual_cndmask_b32 v38, v38, v67
    dd 0xca528529, 0x29288328    ; 066d8: v_dual_cndmask_b32 v41, v41, v66 :: v_dual_cndmask_b32 v40, v40, v65
    dd 0xbf870233    ; 066e0: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(VALU_DEP_4)
    dd 0xd62a0038, 0x04aa5b2c    ; 066e4: v_max3_num_f32 v56, v44, v45, v42
    dd 0xd62a003a, 0x04ba6330    ; 066ec: v_max3_num_f32 v58, v48, v49, v46
    dd 0x2c727b39    ; 066f4: v_max_num_f32_e32 v57, v57, v61
    dd 0xd62a003b, 0x049a5328    ; 066f8: v_max3_num_f32 v59, v40, v41, v38
    dd 0xbf870193    ; 06700: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd62a0038, 0x04ea5738    ; 06704: v_max3_num_f32 v56, v56, v43, v58
    dd 0x7e7402fa, 0xff016439    ; 0670c: v_mov_b32_dpp v58, v57 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870092    ; 06714: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd62a0038, 0x04ee5f38    ; 06718: v_max3_num_f32 v56, v56, v47, v59
    dd 0xca947539, 0x39384f38    ; 06720: v_dual_max_num_f32 v57, v57, v58 :: v_dual_max_num_f32 v56, v56, v39
    dd 0xbf870111    ; 06728: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x7e7402fa, 0xff016839    ; 0672c: v_mov_b32_dpp v58, v57 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0x7e7602fa, 0xff016138    ; 06734: v_mov_b32_dpp v59, v56 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf8700c1    ; 0673c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_1)
    dd 0xcf28a139, 0x003a0138, 0x3b003b39    ; 06740: v_dual_max_num_f32 v57, v57, v58 :: v_dual_max_num_f32 v59, v56, v59
    dd 0xbf880f9f    ; 0674c: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x3a003936    ; 06750: ds_bpermute_b32 v58, v54, v57
    dd 0x7e7802fa, 0xff01623b    ; 06758: v_mov_b32_dpp v60, v59 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0x2c76793b    ; 06760: v_max_num_f32_e32 v59, v59, v60
    dd 0xbf870091    ; 06764: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x7e7802fa, 0xff01643b    ; 06768: v_mov_b32_dpp v60, v59 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0x2c76793b    ; 06770: v_max_num_f32_e32 v59, v59, v60
    dd 0xbf870091    ; 06774: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x7e7802fa, 0xff01683b    ; 06778: v_mov_b32_dpp v60, v59 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0x2c76793b    ; 06780: v_max_num_f32_e32 v59, v59, v60
    dd 0xbf880f9f    ; 06784: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x3c003b36    ; 06788: ds_bpermute_b32 v60, v54, v59
    dd 0xbfc60000    ; 06790: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 06794: s_wait_alu depctr_vm_vsrc(0)
    dd 0x2c76793b    ; 06798: v_max_num_f32_e32 v59, v59, v60
    dd 0xbf870001    ; 0679c: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd412000d, 0x02027738    ; 067a0: v_cmp_eq_f32_e64 s13, v56, v59
    dd 0xd412000c, 0x02027727    ; 067a8: v_cmp_eq_f32_e64 s12, v39, v59
    dd 0xd412000b, 0x02027726    ; 067b0: v_cmp_eq_f32_e64 s11, v38, v59
    dd 0xd412000a, 0x02027729    ; 067b8: v_cmp_eq_f32_e64 s10, v41, v59
    dd 0xd4120009, 0x02027728    ; 067c0: v_cmp_eq_f32_e64 s9, v40, v59
    dd 0xd4120008, 0x0202772f    ; 067c8: v_cmp_eq_f32_e64 s8, v47, v59
    dd 0xd4120007, 0x0202772e    ; 067d0: v_cmp_eq_f32_e64 s7, v46, v59
    dd 0xd4120006, 0x02027731    ; 067d8: v_cmp_eq_f32_e64 s6, v49, v59
    dd 0xd4120005, 0x02027730    ; 067e0: v_cmp_eq_f32_e64 s5, v48, v59
    dd 0xd4120004, 0x0202772b    ; 067e8: v_cmp_eq_f32_e64 s4, v43, v59
    dd 0xd4120003, 0x0202772a    ; 067f0: v_cmp_eq_f32_e64 s3, v42, v59
    dd 0xd4120002, 0x0202772d    ; 067f8: v_cmp_eq_f32_e64 s2, v45, v59
    dd 0x7c24772c    ; 06800: v_cmp_eq_f32_e32 vcc_lo, v44, v59
    dd 0xd5010038, 0x00311680    ; 06804: v_cndmask_b32_e64 v56, 0, 11, s12
    dd 0xbe8f080d    ; 0680c: s_ctz_i32_b32 s15, s13
    dd 0xbf07800d    ; 06810: s_cmp_lg_u32 s13, 0
    dd 0x9828800f    ; 06814: s_cselect_b32 s40, s15, 0
    dd 0xbf8704a1    ; 06818: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xd5010038, 0x002d1538    ; 0681c: v_cndmask_b32_e64 v56, v56, 10, s11
    dd 0x810ec10d    ; 06824: s_add_co_i32 s14, s13, -1
    dd 0x8b0e0e0d    ; 06828: s_and_b32 s14, s13, s14
    dd 0xbf870091    ; 0682c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010038, 0x00291338    ; 06830: v_cndmask_b32_e64 v56, v56, 9, s10
    dd 0xd5010038, 0x00251138    ; 06838: v_cndmask_b32_e64 v56, v56, 8, s9
    dd 0xbf870091    ; 06840: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010038, 0x00210f38    ; 06844: v_cndmask_b32_e64 v56, v56, 7, s8
    dd 0xd5010038, 0x001d0d38    ; 0684c: v_cndmask_b32_e64 v56, v56, 6, s7
    dd 0xbf870091    ; 06854: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010038, 0x00190b38    ; 06858: v_cndmask_b32_e64 v56, v56, 5, s6
    dd 0xd5010038, 0x00150938    ; 06860: v_cndmask_b32_e64 v56, v56, 4, s5
    dd 0xbf870091    ; 06868: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010038, 0x00110738    ; 0686c: v_cndmask_b32_e64 v56, v56, 3, s4
    dd 0xd5010038, 0x000d0538    ; 06874: v_cndmask_b32_e64 v56, v56, 2, s3
    dd 0xbf870091    ; 0687c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010038, 0x00090338    ; 06880: v_cndmask_b32_e64 v56, v56, 1, s2
    dd 0xd5010038, 0x01a90138    ; 06888: v_cndmask_b32_e64 v56, v56, 0, vcc_lo
    dd 0xbf870091    ; 06890: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf452085, 0x00380083, 0x3c40383b    ; 06894: v_dual_lshlrev_b32 v59, 5, v56 :: v_dual_bitop2_b32 v60, 3, v56 bitop3:0x40
    dd 0x367676ff, 0x7fffff80    ; 068a0: v_and_b32_e32 v59, 0x7fffff80, v59
    dd 0xbf870001    ; 068a8: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd658003b, 0x04d6773c    ; 068ac: v_or3_b32 v59, v60, v59, v53
    dd 0xbfa217ed    ; 068b4: s_cbranch_scc1 6125
    dd 0xcf289139, 0x003a010e, 0x3a0c1939    ; 068b8: v_dual_max_num_f32 v57, v57, v58 :: v_dual_cndmask_b32 v58, v14, v25, s12
    dd 0xbf870112    ; 068c4: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd7600026, 0x0200513b    ; 068c8: v_readlane_b32 s38, v59, s40
    dd 0xd4120017, 0x02027337    ; 068d0: v_cmp_eq_f32_e64 s23, v55, v57
    dd 0xbf870003    ; 068d8: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd501003a, 0x002e313a    ; 068dc: v_cndmask_b32_e64 v58, v58, v24, s11
    dd 0xd4120016, 0x02027325    ; 068e4: v_cmp_eq_f32_e64 s22, v37, v57
    dd 0xd412000b, 0x02027324    ; 068ec: v_cmp_eq_f32_e64 s11, v36, v57
    dd 0xd412000c, 0x02027323    ; 068f4: v_cmp_eq_f32_e64 s12, v35, v57
    dd 0xd412000d, 0x02027322    ; 068fc: v_cmp_eq_f32_e64 s13, v34, v57
    dd 0xd412000e, 0x02027321    ; 06904: v_cmp_eq_f32_e64 s14, v33, v57
    dd 0xd412000f, 0x02027320    ; 0690c: v_cmp_eq_f32_e64 s15, v32, v57
    dd 0xd4120010, 0x0202731f    ; 06914: v_cmp_eq_f32_e64 s16, v31, v57
    dd 0xd4120011, 0x0202731e    ; 0691c: v_cmp_eq_f32_e64 s17, v30, v57
    dd 0xd4120012, 0x0202731b    ; 06924: v_cmp_eq_f32_e64 s18, v27, v57
    dd 0xd4120013, 0x0202731a    ; 0692c: v_cmp_eq_f32_e64 s19, v26, v57
    dd 0xd4120014, 0x0202731d    ; 06934: v_cmp_eq_f32_e64 s20, v29, v57
    dd 0xd4120015, 0x0202731c    ; 0693c: v_cmp_eq_f32_e64 s21, v28, v57
    dd 0xd5010039, 0x002a2f3a    ; 06944: v_cndmask_b32_e64 v57, v58, v23, s10
    dd 0xd501003a, 0x00591680    ; 0694c: v_cndmask_b32_e64 v58, 0, 11, s22
    dd 0xbe8a0817    ; 06954: s_ctz_i32_b32 s10, s23
    dd 0xbf078017    ; 06958: s_cmp_lg_u32 s23, 0
    dd 0xbf870112    ; 0695c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x00262d39    ; 06960: v_cndmask_b32_e64 v57, v57, v22, s9
    dd 0xd501003a, 0x002d153a    ; 06968: v_cndmask_b32_e64 v58, v58, 10, s11
    dd 0x9809800a    ; 06970: s_cselect_b32 s9, s10, 0
    dd 0x8124c117    ; 06974: s_add_co_i32 s36, s23, -1
    dd 0xbf870112    ; 06978: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x00222b39    ; 0697c: v_cndmask_b32_e64 v57, v57, v21, s8
    dd 0xd501003a, 0x0031133a    ; 06984: v_cndmask_b32_e64 v58, v58, 9, s12
    dd 0x8b082417    ; 0698c: s_and_b32 s8, s23, s36
    dd 0xbf870112    ; 06990: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x001e2939    ; 06994: v_cndmask_b32_e64 v57, v57, v20, s7
    dd 0xd501003a, 0x0035113a    ; 0699c: v_cndmask_b32_e64 v58, v58, 8, s13
    dd 0xbf870112    ; 069a4: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x001a2739    ; 069a8: v_cndmask_b32_e64 v57, v57, v19, s6
    dd 0xd501003a, 0x00390f3a    ; 069b0: v_cndmask_b32_e64 v58, v58, 7, s14
    dd 0xbf870112    ; 069b8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x00162539    ; 069bc: v_cndmask_b32_e64 v57, v57, v18, s5
    dd 0xd501003a, 0x003d0d3a    ; 069c4: v_cndmask_b32_e64 v58, v58, 6, s15
    dd 0xbf870112    ; 069cc: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x00122339    ; 069d0: v_cndmask_b32_e64 v57, v57, v17, s4
    dd 0xd501003a, 0x00410b3a    ; 069d8: v_cndmask_b32_e64 v58, v58, 5, s16
    dd 0xbf870112    ; 069e0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x000e2139    ; 069e4: v_cndmask_b32_e64 v57, v57, v16, s3
    dd 0xd501003a, 0x0045093a    ; 069ec: v_cndmask_b32_e64 v58, v58, 4, s17
    dd 0xbf870112    ; 069f4: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x000a1f39    ; 069f8: v_cndmask_b32_e64 v57, v57, v15, s2
    dd 0xd501003a, 0x0049073a    ; 06a00: v_cndmask_b32_e64 v58, v58, 3, s18
    dd 0xbf870112    ; 06a08: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x02721d39    ; 06a0c: v_cndmask_b32_e32 v57, v57, v14, vcc_lo
    dd 0xd501003a, 0x004d053a    ; 06a10: v_cndmask_b32_e64 v58, v58, 2, s19
    dd 0xbf870112    ; 06a18: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd7600025, 0x02005139    ; 06a1c: v_readlane_b32 s37, v57, s40
    dd 0xd5010039, 0x0051033a    ; 06a24: v_cndmask_b32_e64 v57, v58, 1, s20
    dd 0xbf870091    ; 06a2c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010039, 0x00550139    ; 06a30: v_cndmask_b32_e64 v57, v57, 0, s21
    dd 0xcf452085, 0x00390083, 0x3b40393a    ; 06a38: v_dual_lshlrev_b32 v58, 5, v57 :: v_dual_bitop2_b32 v59, 3, v57 bitop3:0x40
    dd 0xbf870091    ; 06a44: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x367474ff, 0x7fffff80    ; 06a48: v_and_b32_e32 v58, 0x7fffff80, v58
    dd 0xd658003a, 0x04d6753b    ; 06a50: v_or3_b32 v58, v59, v58, v53
    dd 0xbfa217ab    ; 06a58: s_cbranch_scc1 6059
    dd 0xd501003b, 0x005a1b02    ; 06a5c: v_cndmask_b32_e64 v59, v2, v13, s22
    dd 0xbf870112    ; 06a64: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd7600027, 0x0200133a    ; 06a68: v_readlane_b32 s39, v58, s9
    dd 0xd501003a, 0x002e193b    ; 06a70: v_cndmask_b32_e64 v58, v59, v12, s11
    dd 0xbf870091    ; 06a78: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003a, 0x0032173a    ; 06a7c: v_cndmask_b32_e64 v58, v58, v11, s12
    dd 0xd501003a, 0x0036153a    ; 06a84: v_cndmask_b32_e64 v58, v58, v10, s13
    dd 0xbf870091    ; 06a8c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003a, 0x003a133a    ; 06a90: v_cndmask_b32_e64 v58, v58, v9, s14
    dd 0xd501003a, 0x003e113a    ; 06a98: v_cndmask_b32_e64 v58, v58, v8, s15
    dd 0xbf870091    ; 06aa0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003a, 0x00420f3a    ; 06aa4: v_cndmask_b32_e64 v58, v58, v7, s16
    dd 0xd501003a, 0x00460d3a    ; 06aac: v_cndmask_b32_e64 v58, v58, v6, s17
    dd 0xbf870091    ; 06ab4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003a, 0x004a0b3a    ; 06ab8: v_cndmask_b32_e64 v58, v58, v5, s18
    dd 0xd501003a, 0x004e093a    ; 06ac0: v_cndmask_b32_e64 v58, v58, v4, s19
    dd 0xbf870091    ; 06ac8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003a, 0x0052073a    ; 06acc: v_cndmask_b32_e64 v58, v58, v3, s20
    dd 0xd501003a, 0x0056053a    ; 06ad4: v_cndmask_b32_e64 v58, v58, v2, s21
    dd 0xbf870001    ; 06adc: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd7600024, 0x0200133a    ; 06ae0: v_readlane_b32 s36, v58, s9
    dd 0xbe8d007e    ; 06ae8: s_mov_b32 s13, exec_lo
    dd 0x7d940209    ; 06aec: v_cmpx_eq_u32_e32 s9, v1
    dd 0xbfa50047    ; 06af0: s_cbranch_execz 71
    dd 0x7c9a7287    ; 06af4: v_cmp_ne_u32_e32 vcc_lo, 7, v57
    dd 0xd44d0002, 0x02027286    ; 06af8: v_cmp_ne_u32_e64 s2, 6, v57
    dd 0xd44d0003, 0x02027285    ; 06b00: v_cmp_ne_u32_e64 s3, 5, v57
    dd 0xd44d0004, 0x02027284    ; 06b08: v_cmp_ne_u32_e64 s4, 4, v57
    dd 0xd44d0005, 0x02027283    ; 06b10: v_cmp_ne_u32_e64 s5, 3, v57
    dd 0xd44d0006, 0x02027282    ; 06b18: v_cmp_ne_u32_e64 s6, 2, v57
    dd 0xd44d0007, 0x02027281    ; 06b20: v_cmp_ne_u32_e64 s7, 1, v57
    dd 0xd44d0008, 0x02027280    ; 06b28: v_cmp_ne_u32_e64 s8, 0, v57
    dd 0xd44d0009, 0x0202728b    ; 06b30: v_cmp_ne_u32_e64 s9, 11, v57
    dd 0xd44d000a, 0x0202728a    ; 06b38: v_cmp_ne_u32_e64 s10, 10, v57
    dd 0xd44d000b, 0x02027289    ; 06b40: v_cmp_ne_u32_e64 s11, 9, v57
    dd 0xd44d000c, 0x02027288    ; 06b48: v_cmp_ne_u32_e64 s12, 8, v57
    dd 0x024242ff, 0xff800000    ; 06b50: v_cndmask_b32_e32 v33, 0xff800000, v33, vcc_lo
    dd 0xd5010020, 0x000a40ff, 0xff800000    ; 06b58: v_cndmask_b32_e64 v32, 0xff800000, v32, s2
    dd 0xd501001f, 0x000e3eff, 0xff800000    ; 06b64: v_cndmask_b32_e64 v31, 0xff800000, v31, s3
    dd 0xd501001e, 0x00123cff, 0xff800000    ; 06b70: v_cndmask_b32_e64 v30, 0xff800000, v30, s4
    dd 0xd501001b, 0x001636ff, 0xff800000    ; 06b7c: v_cndmask_b32_e64 v27, 0xff800000, v27, s5
    dd 0xd501001a, 0x001a34ff, 0xff800000    ; 06b88: v_cndmask_b32_e64 v26, 0xff800000, v26, s6
    dd 0xd501001d, 0x001e3aff, 0xff800000    ; 06b94: v_cndmask_b32_e64 v29, 0xff800000, v29, s7
    dd 0xd501001c, 0x002238ff, 0xff800000    ; 06ba0: v_cndmask_b32_e64 v28, 0xff800000, v28, s8
    dd 0xd5010025, 0x00264aff, 0xff800000    ; 06bac: v_cndmask_b32_e64 v37, 0xff800000, v37, s9
    dd 0xd5010024, 0x002a48ff, 0xff800000    ; 06bb8: v_cndmask_b32_e64 v36, 0xff800000, v36, s10
    dd 0xd5010023, 0x002e46ff, 0xff800000    ; 06bc4: v_cndmask_b32_e64 v35, 0xff800000, v35, s11
    dd 0xd5010022, 0x003244ff, 0xff800000    ; 06bd0: v_cndmask_b32_e64 v34, 0xff800000, v34, s12
    dd 0xd62a0037, 0x046a3b1c    ; 06bdc: v_max3_num_f32 v55, v28, v29, v26
    dd 0xd62a0039, 0x04823f1e    ; 06be4: v_max3_num_f32 v57, v30, v31, v32
    dd 0xbf870113    ; 06bec: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd62a003a, 0x04924722    ; 06bf0: v_max3_num_f32 v58, v34, v35, v36
    dd 0xd62a0037, 0x04e63737    ; 06bf8: v_max3_num_f32 v55, v55, v27, v57
    dd 0xbf870091    ; 06c00: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd62a0037, 0x04ea4337    ; 06c04: v_max3_num_f32 v55, v55, v33, v58
    dd 0x2c6e4b37    ; 06c0c: v_max_num_f32_e32 v55, v55, v37
    dd 0x8c7e0d7e    ; 06c10: s_or_b32 exec_lo, exec_lo, s13
    dd 0xbf870001    ; 06c14: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7e7202fa, 0xff016137    ; 06c18: v_mov_b32_dpp v57, v55 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0x7c940228    ; 06c20: v_cmp_eq_u32_e32 vcc_lo, s40, v1
    dd 0xd44d0002, 0x02027080    ; 06c24: v_cmp_ne_u32_e64 s2, 0, v56
    dd 0xd44d0003, 0x02027081    ; 06c2c: v_cmp_ne_u32_e64 s3, 1, v56
    dd 0xd44d0004, 0x02027082    ; 06c34: v_cmp_ne_u32_e64 s4, 2, v56
    dd 0xd44d0005, 0x02027083    ; 06c3c: v_cmp_ne_u32_e64 s5, 3, v56
    dd 0xd44d0006, 0x02027084    ; 06c44: v_cmp_ne_u32_e64 s6, 4, v56
    dd 0xd44d0007, 0x02027085    ; 06c4c: v_cmp_ne_u32_e64 s7, 5, v56
    dd 0xd44d0008, 0x02027086    ; 06c54: v_cmp_ne_u32_e64 s8, 6, v56
    dd 0xd44d0009, 0x02027087    ; 06c5c: v_cmp_ne_u32_e64 s9, 7, v56
    dd 0xd44d000a, 0x02027088    ; 06c64: v_cmp_ne_u32_e64 s10, 8, v56
    dd 0xd44d000b, 0x02027089    ; 06c6c: v_cmp_ne_u32_e64 s11, 9, v56
    dd 0xd44d000c, 0x0202708a    ; 06c74: v_cmp_ne_u32_e64 s12, 10, v56
    dd 0xd44d000d, 0x0202708b    ; 06c7c: v_cmp_ne_u32_e64 s13, 11, v56
    dd 0xd5010038, 0x000a58ff, 0xff800000    ; 06c84: v_cndmask_b32_e64 v56, 0xff800000, v44, s2
    dd 0xd501003a, 0x000e5aff, 0xff800000    ; 06c90: v_cndmask_b32_e64 v58, 0xff800000, v45, s3
    dd 0xd501003b, 0x001254ff, 0xff800000    ; 06c9c: v_cndmask_b32_e64 v59, 0xff800000, v42, s4
    dd 0xd501003c, 0x001656ff, 0xff800000    ; 06ca8: v_cndmask_b32_e64 v60, 0xff800000, v43, s5
    dd 0xd501003d, 0x001a60ff, 0xff800000    ; 06cb4: v_cndmask_b32_e64 v61, 0xff800000, v48, s6
    dd 0xd501003e, 0x001e62ff, 0xff800000    ; 06cc0: v_cndmask_b32_e64 v62, 0xff800000, v49, s7
    dd 0xd501003f, 0x00225cff, 0xff800000    ; 06ccc: v_cndmask_b32_e64 v63, 0xff800000, v46, s8
    dd 0xd5010040, 0x00265eff, 0xff800000    ; 06cd8: v_cndmask_b32_e64 v64, 0xff800000, v47, s9
    dd 0xd5010041, 0x002a50ff, 0xff800000    ; 06ce4: v_cndmask_b32_e64 v65, 0xff800000, v40, s10
    dd 0xd5010042, 0x002e52ff, 0xff800000    ; 06cf0: v_cndmask_b32_e64 v66, 0xff800000, v41, s11
    dd 0xd5010043, 0x00324cff, 0xff800000    ; 06cfc: v_cndmask_b32_e64 v67, 0xff800000, v38, s12
    dd 0xbe8200ff, 0xff800000    ; 06d08: s_mov_b32 s2, 0xff800000
    dd 0xbf8701b9    ; 06d10: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(VALU_DEP_3)
    dd 0xcf24a002, 0x0d270137, 0x39003944    ; 06d14: v_dual_cndmask_b32 v68, s2, v39, s13 :: v_dual_max_num_f32 v57, v55, v57
    dd 0xca52812f, 0x2f2e7f2e    ; 06d20: v_dual_cndmask_b32 v47, v47, v64 :: v_dual_cndmask_b32 v46, v46, v63
    dd 0xca527d31, 0x31307b30    ; 06d28: v_dual_cndmask_b32 v49, v49, v62 :: v_dual_cndmask_b32 v48, v48, v61
    dd 0x7e7a02fa, 0xff016239    ; 06d30: v_mov_b32_dpp v61, v57 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xca52792b, 0x2b2a772a    ; 06d38: v_dual_cndmask_b32 v43, v43, v60 :: v_dual_cndmask_b32 v42, v42, v59
    dd 0xca52752d, 0x2d2c712c    ; 06d40: v_dual_cndmask_b32 v45, v45, v58 :: v_dual_cndmask_b32 v44, v44, v56
    dd 0xca528927, 0x27268726    ; 06d48: v_dual_cndmask_b32 v39, v39, v68 :: v_dual_cndmask_b32 v38, v38, v67
    dd 0xca528529, 0x29288328    ; 06d50: v_dual_cndmask_b32 v41, v41, v66 :: v_dual_cndmask_b32 v40, v40, v65
    dd 0xbf870233    ; 06d58: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(VALU_DEP_4)
    dd 0xd62a0038, 0x04aa5b2c    ; 06d5c: v_max3_num_f32 v56, v44, v45, v42
    dd 0xd62a003a, 0x04ba6330    ; 06d64: v_max3_num_f32 v58, v48, v49, v46
    dd 0x2c727b39    ; 06d6c: v_max_num_f32_e32 v57, v57, v61
    dd 0xd62a003b, 0x049a5328    ; 06d70: v_max3_num_f32 v59, v40, v41, v38
    dd 0xbf870193    ; 06d78: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd62a0038, 0x04ea5738    ; 06d7c: v_max3_num_f32 v56, v56, v43, v58
    dd 0x7e7402fa, 0xff016439    ; 06d84: v_mov_b32_dpp v58, v57 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870092    ; 06d8c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd62a0038, 0x04ee5f38    ; 06d90: v_max3_num_f32 v56, v56, v47, v59
    dd 0xca947539, 0x39384f38    ; 06d98: v_dual_max_num_f32 v57, v57, v58 :: v_dual_max_num_f32 v56, v56, v39
    dd 0xbf870111    ; 06da0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x7e7402fa, 0xff016839    ; 06da4: v_mov_b32_dpp v58, v57 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0x7e7602fa, 0xff016138    ; 06dac: v_mov_b32_dpp v59, v56 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf8700c1    ; 06db4: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_1)
    dd 0xcf28a139, 0x003a0138, 0x3b003b39    ; 06db8: v_dual_max_num_f32 v57, v57, v58 :: v_dual_max_num_f32 v59, v56, v59
    dd 0xbf880f9f    ; 06dc4: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x3a003936    ; 06dc8: ds_bpermute_b32 v58, v54, v57
    dd 0x7e7802fa, 0xff01623b    ; 06dd0: v_mov_b32_dpp v60, v59 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0x2c76793b    ; 06dd8: v_max_num_f32_e32 v59, v59, v60
    dd 0xbf870091    ; 06ddc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x7e7802fa, 0xff01643b    ; 06de0: v_mov_b32_dpp v60, v59 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0x2c76793b    ; 06de8: v_max_num_f32_e32 v59, v59, v60
    dd 0xbf870091    ; 06dec: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x7e7802fa, 0xff01683b    ; 06df0: v_mov_b32_dpp v60, v59 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0x2c76793b    ; 06df8: v_max_num_f32_e32 v59, v59, v60
    dd 0xbf880f9f    ; 06dfc: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x3c003b36    ; 06e00: ds_bpermute_b32 v60, v54, v59
    dd 0xbfc60000    ; 06e08: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 06e0c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x2c76793b    ; 06e10: v_max_num_f32_e32 v59, v59, v60
    dd 0xbf870001    ; 06e14: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd412000d, 0x02027738    ; 06e18: v_cmp_eq_f32_e64 s13, v56, v59
    dd 0xd412000c, 0x02027727    ; 06e20: v_cmp_eq_f32_e64 s12, v39, v59
    dd 0xd412000b, 0x02027726    ; 06e28: v_cmp_eq_f32_e64 s11, v38, v59
    dd 0xd412000a, 0x02027729    ; 06e30: v_cmp_eq_f32_e64 s10, v41, v59
    dd 0xd4120009, 0x02027728    ; 06e38: v_cmp_eq_f32_e64 s9, v40, v59
    dd 0xd4120008, 0x0202772f    ; 06e40: v_cmp_eq_f32_e64 s8, v47, v59
    dd 0xd4120007, 0x0202772e    ; 06e48: v_cmp_eq_f32_e64 s7, v46, v59
    dd 0xd4120006, 0x02027731    ; 06e50: v_cmp_eq_f32_e64 s6, v49, v59
    dd 0xd4120005, 0x02027730    ; 06e58: v_cmp_eq_f32_e64 s5, v48, v59
    dd 0xd4120004, 0x0202772b    ; 06e60: v_cmp_eq_f32_e64 s4, v43, v59
    dd 0xd4120003, 0x0202772a    ; 06e68: v_cmp_eq_f32_e64 s3, v42, v59
    dd 0xd4120002, 0x0202772d    ; 06e70: v_cmp_eq_f32_e64 s2, v45, v59
    dd 0x7c24772c    ; 06e78: v_cmp_eq_f32_e32 vcc_lo, v44, v59
    dd 0xd5010038, 0x00311680    ; 06e7c: v_cndmask_b32_e64 v56, 0, 11, s12
    dd 0xbe8f080d    ; 06e84: s_ctz_i32_b32 s15, s13
    dd 0xbf07800d    ; 06e88: s_cmp_lg_u32 s13, 0
    dd 0x982c800f    ; 06e8c: s_cselect_b32 s44, s15, 0
    dd 0xbf8704a1    ; 06e90: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xd5010038, 0x002d1538    ; 06e94: v_cndmask_b32_e64 v56, v56, 10, s11
    dd 0x810ec10d    ; 06e9c: s_add_co_i32 s14, s13, -1
    dd 0x8b0e0e0d    ; 06ea0: s_and_b32 s14, s13, s14
    dd 0xbf870091    ; 06ea4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010038, 0x00291338    ; 06ea8: v_cndmask_b32_e64 v56, v56, 9, s10
    dd 0xd5010038, 0x00251138    ; 06eb0: v_cndmask_b32_e64 v56, v56, 8, s9
    dd 0xbf870091    ; 06eb8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010038, 0x00210f38    ; 06ebc: v_cndmask_b32_e64 v56, v56, 7, s8
    dd 0xd5010038, 0x001d0d38    ; 06ec4: v_cndmask_b32_e64 v56, v56, 6, s7
    dd 0xbf870091    ; 06ecc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010038, 0x00190b38    ; 06ed0: v_cndmask_b32_e64 v56, v56, 5, s6
    dd 0xd5010038, 0x00150938    ; 06ed8: v_cndmask_b32_e64 v56, v56, 4, s5
    dd 0xbf870091    ; 06ee0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010038, 0x00110738    ; 06ee4: v_cndmask_b32_e64 v56, v56, 3, s4
    dd 0xd5010038, 0x000d0538    ; 06eec: v_cndmask_b32_e64 v56, v56, 2, s3
    dd 0xbf870091    ; 06ef4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010038, 0x00090338    ; 06ef8: v_cndmask_b32_e64 v56, v56, 1, s2
    dd 0xd5010038, 0x01a90138    ; 06f00: v_cndmask_b32_e64 v56, v56, 0, vcc_lo
    dd 0xbf870091    ; 06f08: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf452085, 0x00380083, 0x3c40383b    ; 06f0c: v_dual_lshlrev_b32 v59, 5, v56 :: v_dual_bitop2_b32 v60, 3, v56 bitop3:0x40
    dd 0x367676ff, 0x7fffff80    ; 06f18: v_and_b32_e32 v59, 0x7fffff80, v59
    dd 0xbf870001    ; 06f20: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd658003b, 0x04d6773c    ; 06f24: v_or3_b32 v59, v60, v59, v53
    dd 0xbfa2169b    ; 06f2c: s_cbranch_scc1 5787
    dd 0xcf289139, 0x003a010e, 0x3a0c1939    ; 06f30: v_dual_max_num_f32 v57, v57, v58 :: v_dual_cndmask_b32 v58, v14, v25, s12
    dd 0xbf870112    ; 06f3c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd7600029, 0x0200593b    ; 06f40: v_readlane_b32 s41, v59, s44
    dd 0xd4120017, 0x02027337    ; 06f48: v_cmp_eq_f32_e64 s23, v55, v57
    dd 0xbf870003    ; 06f50: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd501003a, 0x002e313a    ; 06f54: v_cndmask_b32_e64 v58, v58, v24, s11
    dd 0xd4120016, 0x02027325    ; 06f5c: v_cmp_eq_f32_e64 s22, v37, v57
    dd 0xd412000b, 0x02027324    ; 06f64: v_cmp_eq_f32_e64 s11, v36, v57
    dd 0xd412000c, 0x02027323    ; 06f6c: v_cmp_eq_f32_e64 s12, v35, v57
    dd 0xd412000d, 0x02027322    ; 06f74: v_cmp_eq_f32_e64 s13, v34, v57
    dd 0xd412000e, 0x02027321    ; 06f7c: v_cmp_eq_f32_e64 s14, v33, v57
    dd 0xd412000f, 0x02027320    ; 06f84: v_cmp_eq_f32_e64 s15, v32, v57
    dd 0xd4120010, 0x0202731f    ; 06f8c: v_cmp_eq_f32_e64 s16, v31, v57
    dd 0xd4120011, 0x0202731e    ; 06f94: v_cmp_eq_f32_e64 s17, v30, v57
    dd 0xd4120012, 0x0202731b    ; 06f9c: v_cmp_eq_f32_e64 s18, v27, v57
    dd 0xd4120013, 0x0202731a    ; 06fa4: v_cmp_eq_f32_e64 s19, v26, v57
    dd 0xd4120014, 0x0202731d    ; 06fac: v_cmp_eq_f32_e64 s20, v29, v57
    dd 0xd4120015, 0x0202731c    ; 06fb4: v_cmp_eq_f32_e64 s21, v28, v57
    dd 0xd5010039, 0x002a2f3a    ; 06fbc: v_cndmask_b32_e64 v57, v58, v23, s10
    dd 0xd501003a, 0x00591680    ; 06fc4: v_cndmask_b32_e64 v58, 0, 11, s22
    dd 0xbe8a0817    ; 06fcc: s_ctz_i32_b32 s10, s23
    dd 0xbf078017    ; 06fd0: s_cmp_lg_u32 s23, 0
    dd 0xbf870112    ; 06fd4: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x00262d39    ; 06fd8: v_cndmask_b32_e64 v57, v57, v22, s9
    dd 0xd501003a, 0x002d153a    ; 06fe0: v_cndmask_b32_e64 v58, v58, 10, s11
    dd 0x9809800a    ; 06fe8: s_cselect_b32 s9, s10, 0
    dd 0x8128c117    ; 06fec: s_add_co_i32 s40, s23, -1
    dd 0xbf870112    ; 06ff0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x00222b39    ; 06ff4: v_cndmask_b32_e64 v57, v57, v21, s8
    dd 0xd501003a, 0x0031133a    ; 06ffc: v_cndmask_b32_e64 v58, v58, 9, s12
    dd 0x8b082817    ; 07004: s_and_b32 s8, s23, s40
    dd 0xbf870112    ; 07008: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x001e2939    ; 0700c: v_cndmask_b32_e64 v57, v57, v20, s7
    dd 0xd501003a, 0x0035113a    ; 07014: v_cndmask_b32_e64 v58, v58, 8, s13
    dd 0xbf870112    ; 0701c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x001a2739    ; 07020: v_cndmask_b32_e64 v57, v57, v19, s6
    dd 0xd501003a, 0x00390f3a    ; 07028: v_cndmask_b32_e64 v58, v58, 7, s14
    dd 0xbf870112    ; 07030: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x00162539    ; 07034: v_cndmask_b32_e64 v57, v57, v18, s5
    dd 0xd501003a, 0x003d0d3a    ; 0703c: v_cndmask_b32_e64 v58, v58, 6, s15
    dd 0xbf870112    ; 07044: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x00122339    ; 07048: v_cndmask_b32_e64 v57, v57, v17, s4
    dd 0xd501003a, 0x00410b3a    ; 07050: v_cndmask_b32_e64 v58, v58, 5, s16
    dd 0xbf870112    ; 07058: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x000e2139    ; 0705c: v_cndmask_b32_e64 v57, v57, v16, s3
    dd 0xd501003a, 0x0045093a    ; 07064: v_cndmask_b32_e64 v58, v58, 4, s17
    dd 0xbf870112    ; 0706c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x000a1f39    ; 07070: v_cndmask_b32_e64 v57, v57, v15, s2
    dd 0xd501003a, 0x0049073a    ; 07078: v_cndmask_b32_e64 v58, v58, 3, s18
    dd 0xbf870112    ; 07080: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x02721d39    ; 07084: v_cndmask_b32_e32 v57, v57, v14, vcc_lo
    dd 0xd501003a, 0x004d053a    ; 07088: v_cndmask_b32_e64 v58, v58, 2, s19
    dd 0xbf870112    ; 07090: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd760002a, 0x02005939    ; 07094: v_readlane_b32 s42, v57, s44
    dd 0xd5010039, 0x0051033a    ; 0709c: v_cndmask_b32_e64 v57, v58, 1, s20
    dd 0xbf870091    ; 070a4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010039, 0x00550139    ; 070a8: v_cndmask_b32_e64 v57, v57, 0, s21
    dd 0xcf452085, 0x00390083, 0x3b40393a    ; 070b0: v_dual_lshlrev_b32 v58, 5, v57 :: v_dual_bitop2_b32 v59, 3, v57 bitop3:0x40
    dd 0xbf870091    ; 070bc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x367474ff, 0x7fffff80    ; 070c0: v_and_b32_e32 v58, 0x7fffff80, v58
    dd 0xd658003a, 0x04d6753b    ; 070c8: v_or3_b32 v58, v59, v58, v53
    dd 0xbfa21659    ; 070d0: s_cbranch_scc1 5721
    dd 0xd501003b, 0x005a1b02    ; 070d4: v_cndmask_b32_e64 v59, v2, v13, s22
    dd 0xbf870112    ; 070dc: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd760002b, 0x0200133a    ; 070e0: v_readlane_b32 s43, v58, s9
    dd 0xd501003a, 0x002e193b    ; 070e8: v_cndmask_b32_e64 v58, v59, v12, s11
    dd 0xbf870091    ; 070f0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003a, 0x0032173a    ; 070f4: v_cndmask_b32_e64 v58, v58, v11, s12
    dd 0xd501003a, 0x0036153a    ; 070fc: v_cndmask_b32_e64 v58, v58, v10, s13
    dd 0xbf870091    ; 07104: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003a, 0x003a133a    ; 07108: v_cndmask_b32_e64 v58, v58, v9, s14
    dd 0xd501003a, 0x003e113a    ; 07110: v_cndmask_b32_e64 v58, v58, v8, s15
    dd 0xbf870091    ; 07118: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003a, 0x00420f3a    ; 0711c: v_cndmask_b32_e64 v58, v58, v7, s16
    dd 0xd501003a, 0x00460d3a    ; 07124: v_cndmask_b32_e64 v58, v58, v6, s17
    dd 0xbf870091    ; 0712c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003a, 0x004a0b3a    ; 07130: v_cndmask_b32_e64 v58, v58, v5, s18
    dd 0xd501003a, 0x004e093a    ; 07138: v_cndmask_b32_e64 v58, v58, v4, s19
    dd 0xbf870091    ; 07140: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003a, 0x0052073a    ; 07144: v_cndmask_b32_e64 v58, v58, v3, s20
    dd 0xd501003a, 0x0056053a    ; 0714c: v_cndmask_b32_e64 v58, v58, v2, s21
    dd 0xbf870001    ; 07154: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd7600028, 0x0200133a    ; 07158: v_readlane_b32 s40, v58, s9
    dd 0xbe8d007e    ; 07160: s_mov_b32 s13, exec_lo
    dd 0x7d940209    ; 07164: v_cmpx_eq_u32_e32 s9, v1
    dd 0xbfa50047    ; 07168: s_cbranch_execz 71
    dd 0x7c9a7287    ; 0716c: v_cmp_ne_u32_e32 vcc_lo, 7, v57
    dd 0xd44d0002, 0x02027286    ; 07170: v_cmp_ne_u32_e64 s2, 6, v57
    dd 0xd44d0003, 0x02027285    ; 07178: v_cmp_ne_u32_e64 s3, 5, v57
    dd 0xd44d0004, 0x02027284    ; 07180: v_cmp_ne_u32_e64 s4, 4, v57
    dd 0xd44d0005, 0x02027283    ; 07188: v_cmp_ne_u32_e64 s5, 3, v57
    dd 0xd44d0006, 0x02027282    ; 07190: v_cmp_ne_u32_e64 s6, 2, v57
    dd 0xd44d0007, 0x02027281    ; 07198: v_cmp_ne_u32_e64 s7, 1, v57
    dd 0xd44d0008, 0x02027280    ; 071a0: v_cmp_ne_u32_e64 s8, 0, v57
    dd 0xd44d0009, 0x0202728b    ; 071a8: v_cmp_ne_u32_e64 s9, 11, v57
    dd 0xd44d000a, 0x0202728a    ; 071b0: v_cmp_ne_u32_e64 s10, 10, v57
    dd 0xd44d000b, 0x02027289    ; 071b8: v_cmp_ne_u32_e64 s11, 9, v57
    dd 0xd44d000c, 0x02027288    ; 071c0: v_cmp_ne_u32_e64 s12, 8, v57
    dd 0x024242ff, 0xff800000    ; 071c8: v_cndmask_b32_e32 v33, 0xff800000, v33, vcc_lo
    dd 0xd5010020, 0x000a40ff, 0xff800000    ; 071d0: v_cndmask_b32_e64 v32, 0xff800000, v32, s2
    dd 0xd501001f, 0x000e3eff, 0xff800000    ; 071dc: v_cndmask_b32_e64 v31, 0xff800000, v31, s3
    dd 0xd501001e, 0x00123cff, 0xff800000    ; 071e8: v_cndmask_b32_e64 v30, 0xff800000, v30, s4
    dd 0xd501001b, 0x001636ff, 0xff800000    ; 071f4: v_cndmask_b32_e64 v27, 0xff800000, v27, s5
    dd 0xd501001a, 0x001a34ff, 0xff800000    ; 07200: v_cndmask_b32_e64 v26, 0xff800000, v26, s6
    dd 0xd501001d, 0x001e3aff, 0xff800000    ; 0720c: v_cndmask_b32_e64 v29, 0xff800000, v29, s7
    dd 0xd501001c, 0x002238ff, 0xff800000    ; 07218: v_cndmask_b32_e64 v28, 0xff800000, v28, s8
    dd 0xd5010025, 0x00264aff, 0xff800000    ; 07224: v_cndmask_b32_e64 v37, 0xff800000, v37, s9
    dd 0xd5010024, 0x002a48ff, 0xff800000    ; 07230: v_cndmask_b32_e64 v36, 0xff800000, v36, s10
    dd 0xd5010023, 0x002e46ff, 0xff800000    ; 0723c: v_cndmask_b32_e64 v35, 0xff800000, v35, s11
    dd 0xd5010022, 0x003244ff, 0xff800000    ; 07248: v_cndmask_b32_e64 v34, 0xff800000, v34, s12
    dd 0xd62a0037, 0x046a3b1c    ; 07254: v_max3_num_f32 v55, v28, v29, v26
    dd 0xd62a0039, 0x04823f1e    ; 0725c: v_max3_num_f32 v57, v30, v31, v32
    dd 0xbf870113    ; 07264: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd62a003a, 0x04924722    ; 07268: v_max3_num_f32 v58, v34, v35, v36
    dd 0xd62a0037, 0x04e63737    ; 07270: v_max3_num_f32 v55, v55, v27, v57
    dd 0xbf870091    ; 07278: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd62a0037, 0x04ea4337    ; 0727c: v_max3_num_f32 v55, v55, v33, v58
    dd 0x2c6e4b37    ; 07284: v_max_num_f32_e32 v55, v55, v37
    dd 0x8c7e0d7e    ; 07288: s_or_b32 exec_lo, exec_lo, s13
    dd 0xbf870001    ; 0728c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7e7202fa, 0xff016137    ; 07290: v_mov_b32_dpp v57, v55 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0x7c94022c    ; 07298: v_cmp_eq_u32_e32 vcc_lo, s44, v1
    dd 0xd44d0002, 0x02027080    ; 0729c: v_cmp_ne_u32_e64 s2, 0, v56
    dd 0xd44d0003, 0x02027081    ; 072a4: v_cmp_ne_u32_e64 s3, 1, v56
    dd 0xd44d0004, 0x02027082    ; 072ac: v_cmp_ne_u32_e64 s4, 2, v56
    dd 0xd44d0005, 0x02027083    ; 072b4: v_cmp_ne_u32_e64 s5, 3, v56
    dd 0xd44d0006, 0x02027084    ; 072bc: v_cmp_ne_u32_e64 s6, 4, v56
    dd 0xd44d0007, 0x02027085    ; 072c4: v_cmp_ne_u32_e64 s7, 5, v56
    dd 0xd44d0008, 0x02027086    ; 072cc: v_cmp_ne_u32_e64 s8, 6, v56
    dd 0xd44d0009, 0x02027087    ; 072d4: v_cmp_ne_u32_e64 s9, 7, v56
    dd 0xd44d000a, 0x02027088    ; 072dc: v_cmp_ne_u32_e64 s10, 8, v56
    dd 0xd44d000b, 0x02027089    ; 072e4: v_cmp_ne_u32_e64 s11, 9, v56
    dd 0xd44d000c, 0x0202708a    ; 072ec: v_cmp_ne_u32_e64 s12, 10, v56
    dd 0xd44d000d, 0x0202708b    ; 072f4: v_cmp_ne_u32_e64 s13, 11, v56
    dd 0xd5010038, 0x000a58ff, 0xff800000    ; 072fc: v_cndmask_b32_e64 v56, 0xff800000, v44, s2
    dd 0xd501003a, 0x000e5aff, 0xff800000    ; 07308: v_cndmask_b32_e64 v58, 0xff800000, v45, s3
    dd 0xd501003b, 0x001254ff, 0xff800000    ; 07314: v_cndmask_b32_e64 v59, 0xff800000, v42, s4
    dd 0xd501003c, 0x001656ff, 0xff800000    ; 07320: v_cndmask_b32_e64 v60, 0xff800000, v43, s5
    dd 0xd501003d, 0x001a60ff, 0xff800000    ; 0732c: v_cndmask_b32_e64 v61, 0xff800000, v48, s6
    dd 0xd501003e, 0x001e62ff, 0xff800000    ; 07338: v_cndmask_b32_e64 v62, 0xff800000, v49, s7
    dd 0xd501003f, 0x00225cff, 0xff800000    ; 07344: v_cndmask_b32_e64 v63, 0xff800000, v46, s8
    dd 0xd5010040, 0x00265eff, 0xff800000    ; 07350: v_cndmask_b32_e64 v64, 0xff800000, v47, s9
    dd 0xd5010041, 0x002a50ff, 0xff800000    ; 0735c: v_cndmask_b32_e64 v65, 0xff800000, v40, s10
    dd 0xd5010042, 0x002e52ff, 0xff800000    ; 07368: v_cndmask_b32_e64 v66, 0xff800000, v41, s11
    dd 0xd5010043, 0x00324cff, 0xff800000    ; 07374: v_cndmask_b32_e64 v67, 0xff800000, v38, s12
    dd 0xbe8200ff, 0xff800000    ; 07380: s_mov_b32 s2, 0xff800000
    dd 0xbf8701b9    ; 07388: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(VALU_DEP_3)
    dd 0xcf24a002, 0x0d270137, 0x45003944    ; 0738c: v_dual_cndmask_b32 v68, s2, v39, s13 :: v_dual_max_num_f32 v69, v55, v57
    dd 0xca52812f, 0x2f2e7f2e    ; 07398: v_dual_cndmask_b32 v47, v47, v64 :: v_dual_cndmask_b32 v46, v46, v63
    dd 0xca527d31, 0x31307b30    ; 073a0: v_dual_cndmask_b32 v49, v49, v62 :: v_dual_cndmask_b32 v48, v48, v61
    dd 0x7e7a02fa, 0xff016245    ; 073a8: v_mov_b32_dpp v61, v69 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xca52792b, 0x2b2a772a    ; 073b0: v_dual_cndmask_b32 v43, v43, v60 :: v_dual_cndmask_b32 v42, v42, v59
    dd 0xca52752d, 0x2d2c712c    ; 073b8: v_dual_cndmask_b32 v45, v45, v58 :: v_dual_cndmask_b32 v44, v44, v56
    dd 0xca528927, 0x38388726    ; 073c0: v_dual_cndmask_b32 v56, v39, v68 :: v_dual_cndmask_b32 v57, v38, v67
    dd 0xca528529, 0x293a8328    ; 073c8: v_dual_cndmask_b32 v41, v41, v66 :: v_dual_cndmask_b32 v58, v40, v65
    dd 0xbf870233    ; 073d0: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(VALU_DEP_4)
    dd 0xd62a0026, 0x04aa5b2c    ; 073d4: v_max3_num_f32 v38, v44, v45, v42
    dd 0xd62a0027, 0x04ba6330    ; 073dc: v_max3_num_f32 v39, v48, v49, v46
    dd 0x2c507b45    ; 073e4: v_max_num_f32_e32 v40, v69, v61
    dd 0xd62a003b, 0x04e6533a    ; 073e8: v_max3_num_f32 v59, v58, v41, v57
    dd 0xbf870193    ; 073f0: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd62a0026, 0x049e5726    ; 073f4: v_max3_num_f32 v38, v38, v43, v39
    dd 0x7e4e02fa, 0xff016428    ; 073fc: v_mov_b32_dpp v39, v40 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870092    ; 07404: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd62a0026, 0x04ee5f26    ; 07408: v_max3_num_f32 v38, v38, v47, v59
    dd 0xca944f28, 0x27267126    ; 07410: v_dual_max_num_f32 v39, v40, v39 :: v_dual_max_num_f32 v38, v38, v56
    dd 0xbf870111    ; 07418: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x7e5002fa, 0xff016827    ; 0741c: v_mov_b32_dpp v40, v39 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0x7e7602fa, 0xff016126    ; 07424: v_mov_b32_dpp v59, v38 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf8700c1    ; 0742c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_1)
    dd 0xcf28a127, 0x00280126, 0x3b003b27    ; 07430: v_dual_max_num_f32 v39, v39, v40 :: v_dual_max_num_f32 v59, v38, v59
    dd 0xbf880f9f    ; 0743c: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x28002736    ; 07440: ds_bpermute_b32 v40, v54, v39
    dd 0x7e7802fa, 0xff01623b    ; 07448: v_mov_b32_dpp v60, v59 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0x2c76793b    ; 07450: v_max_num_f32_e32 v59, v59, v60
    dd 0xbf870091    ; 07454: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x7e7802fa, 0xff01643b    ; 07458: v_mov_b32_dpp v60, v59 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0x2c76793b    ; 07460: v_max_num_f32_e32 v59, v59, v60
    dd 0xbf870091    ; 07464: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x7e7802fa, 0xff01683b    ; 07468: v_mov_b32_dpp v60, v59 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0x2c76793b    ; 07470: v_max_num_f32_e32 v59, v59, v60
    dd 0xbf880f9f    ; 07474: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x3c003b36    ; 07478: ds_bpermute_b32 v60, v54, v59
    dd 0xbfc60000    ; 07480: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 07484: s_wait_alu depctr_vm_vsrc(0)
    dd 0x2c76793b    ; 07488: v_max_num_f32_e32 v59, v59, v60
    dd 0xbf870001    ; 0748c: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd412000d, 0x02027726    ; 07490: v_cmp_eq_f32_e64 s13, v38, v59
    dd 0xd412000c, 0x02027738    ; 07498: v_cmp_eq_f32_e64 s12, v56, v59
    dd 0xd412000b, 0x02027739    ; 074a0: v_cmp_eq_f32_e64 s11, v57, v59
    dd 0xd412000a, 0x02027729    ; 074a8: v_cmp_eq_f32_e64 s10, v41, v59
    dd 0xd4120009, 0x0202773a    ; 074b0: v_cmp_eq_f32_e64 s9, v58, v59
    dd 0xd4120008, 0x0202772f    ; 074b8: v_cmp_eq_f32_e64 s8, v47, v59
    dd 0xd4120007, 0x0202772e    ; 074c0: v_cmp_eq_f32_e64 s7, v46, v59
    dd 0xd4120006, 0x02027731    ; 074c8: v_cmp_eq_f32_e64 s6, v49, v59
    dd 0xd4120005, 0x02027730    ; 074d0: v_cmp_eq_f32_e64 s5, v48, v59
    dd 0xd4120004, 0x0202772b    ; 074d8: v_cmp_eq_f32_e64 s4, v43, v59
    dd 0xd4120003, 0x0202772a    ; 074e0: v_cmp_eq_f32_e64 s3, v42, v59
    dd 0xd4120002, 0x0202772d    ; 074e8: v_cmp_eq_f32_e64 s2, v45, v59
    dd 0x7c24772c    ; 074f0: v_cmp_eq_f32_e32 vcc_lo, v44, v59
    dd 0xd5010026, 0x00311680    ; 074f4: v_cndmask_b32_e64 v38, 0, 11, s12
    dd 0xbe8f080d    ; 074fc: s_ctz_i32_b32 s15, s13
    dd 0xbf07800d    ; 07500: s_cmp_lg_u32 s13, 0
    dd 0x9830800f    ; 07504: s_cselect_b32 s48, s15, 0
    dd 0xbf8704a1    ; 07508: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xd5010026, 0x002d1526    ; 0750c: v_cndmask_b32_e64 v38, v38, 10, s11
    dd 0x810ec10d    ; 07514: s_add_co_i32 s14, s13, -1
    dd 0x8b0e0e0d    ; 07518: s_and_b32 s14, s13, s14
    dd 0xbf870091    ; 0751c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010026, 0x00291326    ; 07520: v_cndmask_b32_e64 v38, v38, 9, s10
    dd 0xd5010026, 0x00251126    ; 07528: v_cndmask_b32_e64 v38, v38, 8, s9
    dd 0xbf870091    ; 07530: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010026, 0x00210f26    ; 07534: v_cndmask_b32_e64 v38, v38, 7, s8
    dd 0xd5010026, 0x001d0d26    ; 0753c: v_cndmask_b32_e64 v38, v38, 6, s7
    dd 0xbf870091    ; 07544: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010026, 0x00190b26    ; 07548: v_cndmask_b32_e64 v38, v38, 5, s6
    dd 0xd5010026, 0x00150926    ; 07550: v_cndmask_b32_e64 v38, v38, 4, s5
    dd 0xbf870091    ; 07558: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010026, 0x00110726    ; 0755c: v_cndmask_b32_e64 v38, v38, 3, s4
    dd 0xd5010026, 0x000d0526    ; 07564: v_cndmask_b32_e64 v38, v38, 2, s3
    dd 0xbf870091    ; 0756c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010026, 0x00090326    ; 07570: v_cndmask_b32_e64 v38, v38, 1, s2
    dd 0xd5010026, 0x01a90126    ; 07578: v_cndmask_b32_e64 v38, v38, 0, vcc_lo
    dd 0xbf870091    ; 07580: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf452085, 0x00260083, 0x3c40263b    ; 07584: v_dual_lshlrev_b32 v59, 5, v38 :: v_dual_bitop2_b32 v60, 3, v38 bitop3:0x40
    dd 0x367676ff, 0x7fffff80    ; 07590: v_and_b32_e32 v59, 0x7fffff80, v59
    dd 0xbf870001    ; 07598: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd658003b, 0x04d6773c    ; 0759c: v_or3_b32 v59, v60, v59, v53
    dd 0xbfa21549    ; 075a4: s_cbranch_scc1 5449
    dd 0xcf289127, 0x0028010e, 0x280c1927    ; 075a8: v_dual_max_num_f32 v39, v39, v40 :: v_dual_cndmask_b32 v40, v14, v25, s12
    dd 0xbf870112    ; 075b4: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd760002d, 0x0200613b    ; 075b8: v_readlane_b32 s45, v59, s48
    dd 0xd4120017, 0x02024f37    ; 075c0: v_cmp_eq_f32_e64 s23, v55, v39
    dd 0xbf870003    ; 075c8: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd5010028, 0x002e3128    ; 075cc: v_cndmask_b32_e64 v40, v40, v24, s11
    dd 0xd4120016, 0x02024f25    ; 075d4: v_cmp_eq_f32_e64 s22, v37, v39
    dd 0xd412000b, 0x02024f24    ; 075dc: v_cmp_eq_f32_e64 s11, v36, v39
    dd 0xd412000c, 0x02024f23    ; 075e4: v_cmp_eq_f32_e64 s12, v35, v39
    dd 0xd412000d, 0x02024f22    ; 075ec: v_cmp_eq_f32_e64 s13, v34, v39
    dd 0xd412000e, 0x02024f21    ; 075f4: v_cmp_eq_f32_e64 s14, v33, v39
    dd 0xd412000f, 0x02024f20    ; 075fc: v_cmp_eq_f32_e64 s15, v32, v39
    dd 0xd4120010, 0x02024f1f    ; 07604: v_cmp_eq_f32_e64 s16, v31, v39
    dd 0xd4120011, 0x02024f1e    ; 0760c: v_cmp_eq_f32_e64 s17, v30, v39
    dd 0xd4120012, 0x02024f1b    ; 07614: v_cmp_eq_f32_e64 s18, v27, v39
    dd 0xd4120013, 0x02024f1a    ; 0761c: v_cmp_eq_f32_e64 s19, v26, v39
    dd 0xd4120014, 0x02024f1d    ; 07624: v_cmp_eq_f32_e64 s20, v29, v39
    dd 0xd4120015, 0x02024f1c    ; 0762c: v_cmp_eq_f32_e64 s21, v28, v39
    dd 0xd5010027, 0x002a2f28    ; 07634: v_cndmask_b32_e64 v39, v40, v23, s10
    dd 0xd5010028, 0x00591680    ; 0763c: v_cndmask_b32_e64 v40, 0, 11, s22
    dd 0xbe8a0817    ; 07644: s_ctz_i32_b32 s10, s23
    dd 0xbf078017    ; 07648: s_cmp_lg_u32 s23, 0
    dd 0xbf870112    ; 0764c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010027, 0x00262d27    ; 07650: v_cndmask_b32_e64 v39, v39, v22, s9
    dd 0xd5010028, 0x002d1528    ; 07658: v_cndmask_b32_e64 v40, v40, 10, s11
    dd 0x9809800a    ; 07660: s_cselect_b32 s9, s10, 0
    dd 0x812cc117    ; 07664: s_add_co_i32 s44, s23, -1
    dd 0xbf870112    ; 07668: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010027, 0x00222b27    ; 0766c: v_cndmask_b32_e64 v39, v39, v21, s8
    dd 0xd5010028, 0x00311328    ; 07674: v_cndmask_b32_e64 v40, v40, 9, s12
    dd 0x8b082c17    ; 0767c: s_and_b32 s8, s23, s44
    dd 0xbf870112    ; 07680: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010027, 0x001e2927    ; 07684: v_cndmask_b32_e64 v39, v39, v20, s7
    dd 0xd5010028, 0x00351128    ; 0768c: v_cndmask_b32_e64 v40, v40, 8, s13
    dd 0xbf870112    ; 07694: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010027, 0x001a2727    ; 07698: v_cndmask_b32_e64 v39, v39, v19, s6
    dd 0xd5010028, 0x00390f28    ; 076a0: v_cndmask_b32_e64 v40, v40, 7, s14
    dd 0xbf870112    ; 076a8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010027, 0x00162527    ; 076ac: v_cndmask_b32_e64 v39, v39, v18, s5
    dd 0xd5010028, 0x003d0d28    ; 076b4: v_cndmask_b32_e64 v40, v40, 6, s15
    dd 0xbf870112    ; 076bc: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010027, 0x00122327    ; 076c0: v_cndmask_b32_e64 v39, v39, v17, s4
    dd 0xd5010028, 0x00410b28    ; 076c8: v_cndmask_b32_e64 v40, v40, 5, s16
    dd 0xbf870112    ; 076d0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010027, 0x000e2127    ; 076d4: v_cndmask_b32_e64 v39, v39, v16, s3
    dd 0xd5010028, 0x00450928    ; 076dc: v_cndmask_b32_e64 v40, v40, 4, s17
    dd 0xbf870112    ; 076e4: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010027, 0x000a1f27    ; 076e8: v_cndmask_b32_e64 v39, v39, v15, s2
    dd 0xd5010028, 0x00490728    ; 076f0: v_cndmask_b32_e64 v40, v40, 3, s18
    dd 0xbf870112    ; 076f8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x024e1d27    ; 076fc: v_cndmask_b32_e32 v39, v39, v14, vcc_lo
    dd 0xd5010028, 0x004d0528    ; 07700: v_cndmask_b32_e64 v40, v40, 2, s19
    dd 0xbf870112    ; 07708: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd760002e, 0x02006127    ; 0770c: v_readlane_b32 s46, v39, s48
    dd 0xd5010027, 0x00510328    ; 07714: v_cndmask_b32_e64 v39, v40, 1, s20
    dd 0xbf870091    ; 0771c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010027, 0x00550127    ; 07720: v_cndmask_b32_e64 v39, v39, 0, s21
    dd 0xcf452085, 0x00270083, 0x3b402728    ; 07728: v_dual_lshlrev_b32 v40, 5, v39 :: v_dual_bitop2_b32 v59, 3, v39 bitop3:0x40
    dd 0xbf870091    ; 07734: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x365050ff, 0x7fffff80    ; 07738: v_and_b32_e32 v40, 0x7fffff80, v40
    dd 0xd6580028, 0x04d6513b    ; 07740: v_or3_b32 v40, v59, v40, v53
    dd 0xbfa21507    ; 07748: s_cbranch_scc1 5383
    dd 0xd501003b, 0x005a1b02    ; 0774c: v_cndmask_b32_e64 v59, v2, v13, s22
    dd 0xbf870112    ; 07754: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd760002f, 0x02001328    ; 07758: v_readlane_b32 s47, v40, s9
    dd 0xd5010028, 0x002e193b    ; 07760: v_cndmask_b32_e64 v40, v59, v12, s11
    dd 0xbf870091    ; 07768: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010028, 0x00321728    ; 0776c: v_cndmask_b32_e64 v40, v40, v11, s12
    dd 0xd5010028, 0x00361528    ; 07774: v_cndmask_b32_e64 v40, v40, v10, s13
    dd 0xbf870091    ; 0777c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010028, 0x003a1328    ; 07780: v_cndmask_b32_e64 v40, v40, v9, s14
    dd 0xd5010028, 0x003e1128    ; 07788: v_cndmask_b32_e64 v40, v40, v8, s15
    dd 0xbf870091    ; 07790: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010028, 0x00420f28    ; 07794: v_cndmask_b32_e64 v40, v40, v7, s16
    dd 0xd5010028, 0x00460d28    ; 0779c: v_cndmask_b32_e64 v40, v40, v6, s17
    dd 0xbf870091    ; 077a4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010028, 0x004a0b28    ; 077a8: v_cndmask_b32_e64 v40, v40, v5, s18
    dd 0xd5010028, 0x004e0928    ; 077b0: v_cndmask_b32_e64 v40, v40, v4, s19
    dd 0xbf870091    ; 077b8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010028, 0x00520728    ; 077bc: v_cndmask_b32_e64 v40, v40, v3, s20
    dd 0xd5010028, 0x00560528    ; 077c4: v_cndmask_b32_e64 v40, v40, v2, s21
    dd 0xbf870001    ; 077cc: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd760002c, 0x02001328    ; 077d0: v_readlane_b32 s44, v40, s9
    dd 0xbe8d007e    ; 077d8: s_mov_b32 s13, exec_lo
    dd 0x7d940209    ; 077dc: v_cmpx_eq_u32_e32 s9, v1
    dd 0xbfa50047    ; 077e0: s_cbranch_execz 71
    dd 0x7c9a4e87    ; 077e4: v_cmp_ne_u32_e32 vcc_lo, 7, v39
    dd 0xd44d0002, 0x02024e86    ; 077e8: v_cmp_ne_u32_e64 s2, 6, v39
    dd 0xd44d0003, 0x02024e85    ; 077f0: v_cmp_ne_u32_e64 s3, 5, v39
    dd 0xd44d0004, 0x02024e84    ; 077f8: v_cmp_ne_u32_e64 s4, 4, v39
    dd 0xd44d0005, 0x02024e83    ; 07800: v_cmp_ne_u32_e64 s5, 3, v39
    dd 0xd44d0006, 0x02024e82    ; 07808: v_cmp_ne_u32_e64 s6, 2, v39
    dd 0xd44d0007, 0x02024e81    ; 07810: v_cmp_ne_u32_e64 s7, 1, v39
    dd 0xd44d0008, 0x02024e80    ; 07818: v_cmp_ne_u32_e64 s8, 0, v39
    dd 0xd44d0009, 0x02024e8b    ; 07820: v_cmp_ne_u32_e64 s9, 11, v39
    dd 0xd44d000a, 0x02024e8a    ; 07828: v_cmp_ne_u32_e64 s10, 10, v39
    dd 0xd44d000b, 0x02024e89    ; 07830: v_cmp_ne_u32_e64 s11, 9, v39
    dd 0xd44d000c, 0x02024e88    ; 07838: v_cmp_ne_u32_e64 s12, 8, v39
    dd 0x024242ff, 0xff800000    ; 07840: v_cndmask_b32_e32 v33, 0xff800000, v33, vcc_lo
    dd 0xd5010020, 0x000a40ff, 0xff800000    ; 07848: v_cndmask_b32_e64 v32, 0xff800000, v32, s2
    dd 0xd501001f, 0x000e3eff, 0xff800000    ; 07854: v_cndmask_b32_e64 v31, 0xff800000, v31, s3
    dd 0xd501001e, 0x00123cff, 0xff800000    ; 07860: v_cndmask_b32_e64 v30, 0xff800000, v30, s4
    dd 0xd501001b, 0x001636ff, 0xff800000    ; 0786c: v_cndmask_b32_e64 v27, 0xff800000, v27, s5
    dd 0xd501001a, 0x001a34ff, 0xff800000    ; 07878: v_cndmask_b32_e64 v26, 0xff800000, v26, s6
    dd 0xd501001d, 0x001e3aff, 0xff800000    ; 07884: v_cndmask_b32_e64 v29, 0xff800000, v29, s7
    dd 0xd501001c, 0x002238ff, 0xff800000    ; 07890: v_cndmask_b32_e64 v28, 0xff800000, v28, s8
    dd 0xd5010025, 0x00264aff, 0xff800000    ; 0789c: v_cndmask_b32_e64 v37, 0xff800000, v37, s9
    dd 0xd5010024, 0x002a48ff, 0xff800000    ; 078a8: v_cndmask_b32_e64 v36, 0xff800000, v36, s10
    dd 0xd5010023, 0x002e46ff, 0xff800000    ; 078b4: v_cndmask_b32_e64 v35, 0xff800000, v35, s11
    dd 0xd5010022, 0x003244ff, 0xff800000    ; 078c0: v_cndmask_b32_e64 v34, 0xff800000, v34, s12
    dd 0xd62a0027, 0x046a3b1c    ; 078cc: v_max3_num_f32 v39, v28, v29, v26
    dd 0xd62a0028, 0x04823f1e    ; 078d4: v_max3_num_f32 v40, v30, v31, v32
    dd 0xbf870113    ; 078dc: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd62a0037, 0x04924722    ; 078e0: v_max3_num_f32 v55, v34, v35, v36
    dd 0xd62a0027, 0x04a23727    ; 078e8: v_max3_num_f32 v39, v39, v27, v40
    dd 0xbf870091    ; 078f0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd62a0027, 0x04de4327    ; 078f4: v_max3_num_f32 v39, v39, v33, v55
    dd 0x2c6e4b27    ; 078fc: v_max_num_f32_e32 v55, v39, v37
    dd 0x8c7e0d7e    ; 07900: s_or_b32 exec_lo, exec_lo, s13
    dd 0xbf870001    ; 07904: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7e4e02fa, 0xff016137    ; 07908: v_mov_b32_dpp v39, v55 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0x7c940230    ; 07910: v_cmp_eq_u32_e32 vcc_lo, s48, v1
    dd 0xd44d0002, 0x02024c80    ; 07914: v_cmp_ne_u32_e64 s2, 0, v38
    dd 0xd44d0003, 0x02024c81    ; 0791c: v_cmp_ne_u32_e64 s3, 1, v38
    dd 0xd44d0004, 0x02024c82    ; 07924: v_cmp_ne_u32_e64 s4, 2, v38
    dd 0xd44d0005, 0x02024c83    ; 0792c: v_cmp_ne_u32_e64 s5, 3, v38
    dd 0xd44d0006, 0x02024c84    ; 07934: v_cmp_ne_u32_e64 s6, 4, v38
    dd 0xd44d0007, 0x02024c85    ; 0793c: v_cmp_ne_u32_e64 s7, 5, v38
    dd 0xd44d0008, 0x02024c86    ; 07944: v_cmp_ne_u32_e64 s8, 6, v38
    dd 0xd44d0009, 0x02024c87    ; 0794c: v_cmp_ne_u32_e64 s9, 7, v38
    dd 0xd44d000a, 0x02024c88    ; 07954: v_cmp_ne_u32_e64 s10, 8, v38
    dd 0xd44d000b, 0x02024c89    ; 0795c: v_cmp_ne_u32_e64 s11, 9, v38
    dd 0xd44d000c, 0x02024c8a    ; 07964: v_cmp_ne_u32_e64 s12, 10, v38
    dd 0xd44d000d, 0x02024c8b    ; 0796c: v_cmp_ne_u32_e64 s13, 11, v38
    dd 0xd501003b, 0x000a58ff, 0xff800000    ; 07974: v_cndmask_b32_e64 v59, 0xff800000, v44, s2
    dd 0xd501003c, 0x000e5aff, 0xff800000    ; 07980: v_cndmask_b32_e64 v60, 0xff800000, v45, s3
    dd 0xd501003d, 0x001254ff, 0xff800000    ; 0798c: v_cndmask_b32_e64 v61, 0xff800000, v42, s4
    dd 0xd501003e, 0x001656ff, 0xff800000    ; 07998: v_cndmask_b32_e64 v62, 0xff800000, v43, s5
    dd 0xd5010026, 0x001a60ff, 0xff800000    ; 079a4: v_cndmask_b32_e64 v38, 0xff800000, v48, s6
    dd 0xd5010028, 0x001e62ff, 0xff800000    ; 079b0: v_cndmask_b32_e64 v40, 0xff800000, v49, s7
    dd 0xd501003f, 0x00225cff, 0xff800000    ; 079bc: v_cndmask_b32_e64 v63, 0xff800000, v46, s8
    dd 0xd5010040, 0x00265eff, 0xff800000    ; 079c8: v_cndmask_b32_e64 v64, 0xff800000, v47, s9
    dd 0xd5010041, 0x002a74ff, 0xff800000    ; 079d4: v_cndmask_b32_e64 v65, 0xff800000, v58, s10
    dd 0xd5010042, 0x002e52ff, 0xff800000    ; 079e0: v_cndmask_b32_e64 v66, 0xff800000, v41, s11
    dd 0xd5010043, 0x003272ff, 0xff800000    ; 079ec: v_cndmask_b32_e64 v67, 0xff800000, v57, s12
    dd 0xbe8200ff, 0xff800000    ; 079f8: s_mov_b32 s2, 0xff800000
    dd 0xbf8701b9    ; 07a00: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(VALU_DEP_3)
    dd 0xcf24a002, 0x0d380137, 0x45002744    ; 07a04: v_dual_cndmask_b32 v68, s2, v56, s13 :: v_dual_max_num_f32 v69, v55, v39
    dd 0xcf24912f, 0x6a40012e, 0x276a3f2f    ; 07a10: v_dual_cndmask_b32 v47, v47, v64, vcc_lo :: v_dual_cndmask_b32 v39, v46, v63, vcc_lo
    dd 0xcf249131, 0x6a280130, 0x266a2628    ; 07a1c: v_dual_cndmask_b32 v40, v49, v40, vcc_lo :: v_dual_cndmask_b32 v38, v48, v38, vcc_lo
    dd 0x7e7e02fa, 0xff016245    ; 07a28: v_mov_b32_dpp v63, v69 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xca527d2b, 0x312a7b2a    ; 07a30: v_dual_cndmask_b32 v49, v43, v62 :: v_dual_cndmask_b32 v42, v42, v61
    dd 0xca52792d, 0x2b2c772c    ; 07a38: v_dual_cndmask_b32 v43, v45, v60 :: v_dual_cndmask_b32 v44, v44, v59
    dd 0xca528938, 0x2d2e8739    ; 07a40: v_dual_cndmask_b32 v45, v56, v68 :: v_dual_cndmask_b32 v46, v57, v67
    dd 0xca528529, 0x2930833a    ; 07a48: v_dual_cndmask_b32 v41, v41, v66 :: v_dual_cndmask_b32 v48, v58, v65
    dd 0xbf870233    ; 07a50: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(VALU_DEP_4)
    dd 0xd62a0038, 0x04aa572c    ; 07a54: v_max3_num_f32 v56, v44, v43, v42
    dd 0xd62a0039, 0x049e5126    ; 07a5c: v_max3_num_f32 v57, v38, v40, v39
    dd 0x2c747f45    ; 07a64: v_max_num_f32_e32 v58, v69, v63
    dd 0xd62a003b, 0x04ba5330    ; 07a68: v_max3_num_f32 v59, v48, v41, v46
    dd 0xbf870193    ; 07a70: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd62a0038, 0x04e66338    ; 07a74: v_max3_num_f32 v56, v56, v49, v57
    dd 0x7e7202fa, 0xff01643a    ; 07a7c: v_mov_b32_dpp v57, v58 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870112    ; 07a84: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd62a0038, 0x04ee5f38    ; 07a88: v_max3_num_f32 v56, v56, v47, v59
    dd 0x2c72733a    ; 07a90: v_max_num_f32_e32 v57, v58, v57
    dd 0xbf870112    ; 07a94: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x2c705b38    ; 07a98: v_max_num_f32_e32 v56, v56, v45
    dd 0x7e7402fa, 0xff016839    ; 07a9c: v_mov_b32_dpp v58, v57 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf870092    ; 07aa4: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x7e7602fa, 0xff016138    ; 07aa8: v_mov_b32_dpp v59, v56 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xcf28a139, 0x003a0138, 0x3b003b39    ; 07ab0: v_dual_max_num_f32 v57, v57, v58 :: v_dual_max_num_f32 v59, v56, v59
    dd 0xbf880f9f    ; 07abc: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x3a003936    ; 07ac0: ds_bpermute_b32 v58, v54, v57
    dd 0x7e7802fa, 0xff01623b    ; 07ac8: v_mov_b32_dpp v60, v59 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 07ad0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2c76793b    ; 07ad4: v_max_num_f32_e32 v59, v59, v60
    dd 0x7e7802fa, 0xff01643b    ; 07ad8: v_mov_b32_dpp v60, v59 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 07ae0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2c76793b    ; 07ae4: v_max_num_f32_e32 v59, v59, v60
    dd 0x7e7802fa, 0xff01683b    ; 07ae8: v_mov_b32_dpp v60, v59 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf870001    ; 07af0: s_delay_alu instid0(VALU_DEP_1)
    dd 0x2c76793b    ; 07af4: v_max_num_f32_e32 v59, v59, v60
    dd 0xbf880f9f    ; 07af8: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x3c003b36    ; 07afc: ds_bpermute_b32 v60, v54, v59
    dd 0xbfc60000    ; 07b04: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 07b08: s_wait_alu depctr_vm_vsrc(0)
    dd 0x2c76793b    ; 07b0c: v_max_num_f32_e32 v59, v59, v60
    dd 0xbf870001    ; 07b10: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd412000d, 0x02027738    ; 07b14: v_cmp_eq_f32_e64 s13, v56, v59
    dd 0xd412000c, 0x0202772d    ; 07b1c: v_cmp_eq_f32_e64 s12, v45, v59
    dd 0xd412000b, 0x0202772e    ; 07b24: v_cmp_eq_f32_e64 s11, v46, v59
    dd 0xd412000a, 0x02027729    ; 07b2c: v_cmp_eq_f32_e64 s10, v41, v59
    dd 0xd4120009, 0x02027730    ; 07b34: v_cmp_eq_f32_e64 s9, v48, v59
    dd 0xd4120008, 0x0202772f    ; 07b3c: v_cmp_eq_f32_e64 s8, v47, v59
    dd 0xd4120007, 0x02027727    ; 07b44: v_cmp_eq_f32_e64 s7, v39, v59
    dd 0xd4120006, 0x02027728    ; 07b4c: v_cmp_eq_f32_e64 s6, v40, v59
    dd 0xd4120005, 0x02027726    ; 07b54: v_cmp_eq_f32_e64 s5, v38, v59
    dd 0xd4120004, 0x02027731    ; 07b5c: v_cmp_eq_f32_e64 s4, v49, v59
    dd 0xd4120003, 0x0202772a    ; 07b64: v_cmp_eq_f32_e64 s3, v42, v59
    dd 0xd4120002, 0x0202772b    ; 07b6c: v_cmp_eq_f32_e64 s2, v43, v59
    dd 0x7c24772c    ; 07b74: v_cmp_eq_f32_e32 vcc_lo, v44, v59
    dd 0xd5010038, 0x00311680    ; 07b78: v_cndmask_b32_e64 v56, 0, 11, s12
    dd 0xbe8f080d    ; 07b80: s_ctz_i32_b32 s15, s13
    dd 0xbf07800d    ; 07b84: s_cmp_lg_u32 s13, 0
    dd 0x9849800f    ; 07b88: s_cselect_b32 s73, s15, 0
    dd 0xbf8704a1    ; 07b8c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xd5010038, 0x002d1538    ; 07b90: v_cndmask_b32_e64 v56, v56, 10, s11
    dd 0x810ec10d    ; 07b98: s_add_co_i32 s14, s13, -1
    dd 0x8b0e0e0d    ; 07b9c: s_and_b32 s14, s13, s14
    dd 0xbf870091    ; 07ba0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010038, 0x00291338    ; 07ba4: v_cndmask_b32_e64 v56, v56, 9, s10
    dd 0xd5010038, 0x00251138    ; 07bac: v_cndmask_b32_e64 v56, v56, 8, s9
    dd 0xbf870091    ; 07bb4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010038, 0x00210f38    ; 07bb8: v_cndmask_b32_e64 v56, v56, 7, s8
    dd 0xd5010038, 0x001d0d38    ; 07bc0: v_cndmask_b32_e64 v56, v56, 6, s7
    dd 0xbf870091    ; 07bc8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010038, 0x00190b38    ; 07bcc: v_cndmask_b32_e64 v56, v56, 5, s6
    dd 0xd5010038, 0x00150938    ; 07bd4: v_cndmask_b32_e64 v56, v56, 4, s5
    dd 0xbf870091    ; 07bdc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010038, 0x00110738    ; 07be0: v_cndmask_b32_e64 v56, v56, 3, s4
    dd 0xd5010038, 0x000d0538    ; 07be8: v_cndmask_b32_e64 v56, v56, 2, s3
    dd 0xbf870091    ; 07bf0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010038, 0x00090338    ; 07bf4: v_cndmask_b32_e64 v56, v56, 1, s2
    dd 0xd5010038, 0x01a90138    ; 07bfc: v_cndmask_b32_e64 v56, v56, 0, vcc_lo
    dd 0xbf870091    ; 07c04: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf452085, 0x00380083, 0x3c40383b    ; 07c08: v_dual_lshlrev_b32 v59, 5, v56 :: v_dual_bitop2_b32 v60, 3, v56 bitop3:0x40
    dd 0x367676ff, 0x7fffff80    ; 07c14: v_and_b32_e32 v59, 0x7fffff80, v59
    dd 0xbf870001    ; 07c1c: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd658003b, 0x04d6773c    ; 07c20: v_or3_b32 v59, v60, v59, v53
    dd 0xbfa213f4    ; 07c28: s_cbranch_scc1 5108
    dd 0xcf289139, 0x003a010e, 0x3a0c1939    ; 07c2c: v_dual_max_num_f32 v57, v57, v58 :: v_dual_cndmask_b32 v58, v14, v25, s12
    dd 0xbf870112    ; 07c38: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd7600031, 0x0200933b    ; 07c3c: v_readlane_b32 s49, v59, s73
    dd 0xd4120017, 0x02027337    ; 07c44: v_cmp_eq_f32_e64 s23, v55, v57
    dd 0xbf870003    ; 07c4c: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd501003a, 0x002e313a    ; 07c50: v_cndmask_b32_e64 v58, v58, v24, s11
    dd 0xd4120016, 0x02027325    ; 07c58: v_cmp_eq_f32_e64 s22, v37, v57
    dd 0xd412000b, 0x02027324    ; 07c60: v_cmp_eq_f32_e64 s11, v36, v57
    dd 0xd412000c, 0x02027323    ; 07c68: v_cmp_eq_f32_e64 s12, v35, v57
    dd 0xd412000d, 0x02027322    ; 07c70: v_cmp_eq_f32_e64 s13, v34, v57
    dd 0xd412000e, 0x02027321    ; 07c78: v_cmp_eq_f32_e64 s14, v33, v57
    dd 0xd412000f, 0x02027320    ; 07c80: v_cmp_eq_f32_e64 s15, v32, v57
    dd 0xd4120010, 0x0202731f    ; 07c88: v_cmp_eq_f32_e64 s16, v31, v57
    dd 0xd4120011, 0x0202731e    ; 07c90: v_cmp_eq_f32_e64 s17, v30, v57
    dd 0xd4120012, 0x0202731b    ; 07c98: v_cmp_eq_f32_e64 s18, v27, v57
    dd 0xd4120013, 0x0202731a    ; 07ca0: v_cmp_eq_f32_e64 s19, v26, v57
    dd 0xd4120014, 0x0202731d    ; 07ca8: v_cmp_eq_f32_e64 s20, v29, v57
    dd 0xd4120015, 0x0202731c    ; 07cb0: v_cmp_eq_f32_e64 s21, v28, v57
    dd 0xd5010039, 0x002a2f3a    ; 07cb8: v_cndmask_b32_e64 v57, v58, v23, s10
    dd 0xd501003a, 0x00591680    ; 07cc0: v_cndmask_b32_e64 v58, 0, 11, s22
    dd 0xbe8a0817    ; 07cc8: s_ctz_i32_b32 s10, s23
    dd 0xbf078017    ; 07ccc: s_cmp_lg_u32 s23, 0
    dd 0xbf870112    ; 07cd0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x00262d39    ; 07cd4: v_cndmask_b32_e64 v57, v57, v22, s9
    dd 0xd501003a, 0x002d153a    ; 07cdc: v_cndmask_b32_e64 v58, v58, 10, s11
    dd 0x9809800a    ; 07ce4: s_cselect_b32 s9, s10, 0
    dd 0x8130c117    ; 07ce8: s_add_co_i32 s48, s23, -1
    dd 0xbf870112    ; 07cec: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x00222b39    ; 07cf0: v_cndmask_b32_e64 v57, v57, v21, s8
    dd 0xd501003a, 0x0031133a    ; 07cf8: v_cndmask_b32_e64 v58, v58, 9, s12
    dd 0x8b083017    ; 07d00: s_and_b32 s8, s23, s48
    dd 0xbf870112    ; 07d04: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x001e2939    ; 07d08: v_cndmask_b32_e64 v57, v57, v20, s7
    dd 0xd501003a, 0x0035113a    ; 07d10: v_cndmask_b32_e64 v58, v58, 8, s13
    dd 0xbf870112    ; 07d18: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x001a2739    ; 07d1c: v_cndmask_b32_e64 v57, v57, v19, s6
    dd 0xd501003a, 0x00390f3a    ; 07d24: v_cndmask_b32_e64 v58, v58, 7, s14
    dd 0xbf870112    ; 07d2c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x00162539    ; 07d30: v_cndmask_b32_e64 v57, v57, v18, s5
    dd 0xd501003a, 0x003d0d3a    ; 07d38: v_cndmask_b32_e64 v58, v58, 6, s15
    dd 0xbf870112    ; 07d40: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x00122339    ; 07d44: v_cndmask_b32_e64 v57, v57, v17, s4
    dd 0xd501003a, 0x00410b3a    ; 07d4c: v_cndmask_b32_e64 v58, v58, 5, s16
    dd 0xbf870112    ; 07d54: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x000e2139    ; 07d58: v_cndmask_b32_e64 v57, v57, v16, s3
    dd 0xd501003a, 0x0045093a    ; 07d60: v_cndmask_b32_e64 v58, v58, 4, s17
    dd 0xbf870112    ; 07d68: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x000a1f39    ; 07d6c: v_cndmask_b32_e64 v57, v57, v15, s2
    dd 0xd501003a, 0x0049073a    ; 07d74: v_cndmask_b32_e64 v58, v58, 3, s18
    dd 0xbf870112    ; 07d7c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x02721d39    ; 07d80: v_cndmask_b32_e32 v57, v57, v14, vcc_lo
    dd 0xd501003a, 0x004d053a    ; 07d84: v_cndmask_b32_e64 v58, v58, 2, s19
    dd 0xbf870112    ; 07d8c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd7600043, 0x02009339    ; 07d90: v_readlane_b32 s67, v57, s73
    dd 0xd5010039, 0x0051033a    ; 07d98: v_cndmask_b32_e64 v57, v58, 1, s20
    dd 0xbf870091    ; 07da0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010039, 0x00550139    ; 07da4: v_cndmask_b32_e64 v57, v57, 0, s21
    dd 0xcf452085, 0x00390083, 0x3b40393a    ; 07dac: v_dual_lshlrev_b32 v58, 5, v57 :: v_dual_bitop2_b32 v59, 3, v57 bitop3:0x40
    dd 0xbf870091    ; 07db8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x367474ff, 0x7fffff80    ; 07dbc: v_and_b32_e32 v58, 0x7fffff80, v58
    dd 0xd658003a, 0x04d6753b    ; 07dc4: v_or3_b32 v58, v59, v58, v53
    dd 0xbfa213b2    ; 07dcc: s_cbranch_scc1 5042
    dd 0xd501003b, 0x005a1b02    ; 07dd0: v_cndmask_b32_e64 v59, v2, v13, s22
    dd 0xbf870112    ; 07dd8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd7600044, 0x0200133a    ; 07ddc: v_readlane_b32 s68, v58, s9
    dd 0xd501003a, 0x002e193b    ; 07de4: v_cndmask_b32_e64 v58, v59, v12, s11
    dd 0xbf870091    ; 07dec: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003a, 0x0032173a    ; 07df0: v_cndmask_b32_e64 v58, v58, v11, s12
    dd 0xd501003a, 0x0036153a    ; 07df8: v_cndmask_b32_e64 v58, v58, v10, s13
    dd 0xbf870091    ; 07e00: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003a, 0x003a133a    ; 07e04: v_cndmask_b32_e64 v58, v58, v9, s14
    dd 0xd501003a, 0x003e113a    ; 07e0c: v_cndmask_b32_e64 v58, v58, v8, s15
    dd 0xbf870091    ; 07e14: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003a, 0x00420f3a    ; 07e18: v_cndmask_b32_e64 v58, v58, v7, s16
    dd 0xd501003a, 0x00460d3a    ; 07e20: v_cndmask_b32_e64 v58, v58, v6, s17
    dd 0xbf870091    ; 07e28: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003a, 0x004a0b3a    ; 07e2c: v_cndmask_b32_e64 v58, v58, v5, s18
    dd 0xd501003a, 0x004e093a    ; 07e34: v_cndmask_b32_e64 v58, v58, v4, s19
    dd 0xbf870091    ; 07e3c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003a, 0x0052073a    ; 07e40: v_cndmask_b32_e64 v58, v58, v3, s20
    dd 0xd501003a, 0x0056053a    ; 07e48: v_cndmask_b32_e64 v58, v58, v2, s21
    dd 0xbf870001    ; 07e50: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd7600030, 0x0200133a    ; 07e54: v_readlane_b32 s48, v58, s9
    dd 0xbe8d007e    ; 07e5c: s_mov_b32 s13, exec_lo
    dd 0x7d940209    ; 07e60: v_cmpx_eq_u32_e32 s9, v1
    dd 0xbfa50047    ; 07e64: s_cbranch_execz 71
    dd 0x7c9a7287    ; 07e68: v_cmp_ne_u32_e32 vcc_lo, 7, v57
    dd 0xd44d0002, 0x02027283    ; 07e6c: v_cmp_ne_u32_e64 s2, 3, v57
    dd 0xd44d0003, 0x02027284    ; 07e74: v_cmp_ne_u32_e64 s3, 4, v57
    dd 0xd44d0004, 0x02027285    ; 07e7c: v_cmp_ne_u32_e64 s4, 5, v57
    dd 0xd44d0005, 0x02027286    ; 07e84: v_cmp_ne_u32_e64 s5, 6, v57
    dd 0xd44d0006, 0x02027280    ; 07e8c: v_cmp_ne_u32_e64 s6, 0, v57
    dd 0xd44d0007, 0x02027281    ; 07e94: v_cmp_ne_u32_e64 s7, 1, v57
    dd 0xd44d0008, 0x02027282    ; 07e9c: v_cmp_ne_u32_e64 s8, 2, v57
    dd 0xd44d0009, 0x0202728b    ; 07ea4: v_cmp_ne_u32_e64 s9, 11, v57
    dd 0xd44d000a, 0x02027288    ; 07eac: v_cmp_ne_u32_e64 s10, 8, v57
    dd 0xd44d000b, 0x02027289    ; 07eb4: v_cmp_ne_u32_e64 s11, 9, v57
    dd 0xd44d000c, 0x0202728a    ; 07ebc: v_cmp_ne_u32_e64 s12, 10, v57
    dd 0x024242ff, 0xff800000    ; 07ec4: v_cndmask_b32_e32 v33, 0xff800000, v33, vcc_lo
    dd 0xd501001b, 0x000a36ff, 0xff800000    ; 07ecc: v_cndmask_b32_e64 v27, 0xff800000, v27, s2
    dd 0xd501001e, 0x000e3cff, 0xff800000    ; 07ed8: v_cndmask_b32_e64 v30, 0xff800000, v30, s3
    dd 0xd501001f, 0x00123eff, 0xff800000    ; 07ee4: v_cndmask_b32_e64 v31, 0xff800000, v31, s4
    dd 0xd5010020, 0x001640ff, 0xff800000    ; 07ef0: v_cndmask_b32_e64 v32, 0xff800000, v32, s5
    dd 0xd501001c, 0x001a38ff, 0xff800000    ; 07efc: v_cndmask_b32_e64 v28, 0xff800000, v28, s6
    dd 0xd501001d, 0x001e3aff, 0xff800000    ; 07f08: v_cndmask_b32_e64 v29, 0xff800000, v29, s7
    dd 0xd501001a, 0x002234ff, 0xff800000    ; 07f14: v_cndmask_b32_e64 v26, 0xff800000, v26, s8
    dd 0xd5010025, 0x00264aff, 0xff800000    ; 07f20: v_cndmask_b32_e64 v37, 0xff800000, v37, s9
    dd 0xd5010022, 0x002a44ff, 0xff800000    ; 07f2c: v_cndmask_b32_e64 v34, 0xff800000, v34, s10
    dd 0xd5010023, 0x002e46ff, 0xff800000    ; 07f38: v_cndmask_b32_e64 v35, 0xff800000, v35, s11
    dd 0xd5010024, 0x003248ff, 0xff800000    ; 07f44: v_cndmask_b32_e64 v36, 0xff800000, v36, s12
    dd 0xd62a0037, 0x046a3b1c    ; 07f50: v_max3_num_f32 v55, v28, v29, v26
    dd 0xd62a0039, 0x04823f1e    ; 07f58: v_max3_num_f32 v57, v30, v31, v32
    dd 0xbf870113    ; 07f60: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd62a003a, 0x04924722    ; 07f64: v_max3_num_f32 v58, v34, v35, v36
    dd 0xd62a0037, 0x04e63737    ; 07f6c: v_max3_num_f32 v55, v55, v27, v57
    dd 0xbf870091    ; 07f74: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd62a0037, 0x04ea4337    ; 07f78: v_max3_num_f32 v55, v55, v33, v58
    dd 0x2c6e4b37    ; 07f80: v_max_num_f32_e32 v55, v55, v37
    dd 0x8c7e0d7e    ; 07f84: s_or_b32 exec_lo, exec_lo, s13
    dd 0xbf870001    ; 07f88: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7e7202fa, 0xff016137    ; 07f8c: v_mov_b32_dpp v57, v55 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0x7c940249    ; 07f94: v_cmp_eq_u32_e32 vcc_lo, s73, v1
    dd 0xd44d0002, 0x02027080    ; 07f98: v_cmp_ne_u32_e64 s2, 0, v56
    dd 0xd44d0003, 0x02027081    ; 07fa0: v_cmp_ne_u32_e64 s3, 1, v56
    dd 0xd44d0004, 0x02027082    ; 07fa8: v_cmp_ne_u32_e64 s4, 2, v56
    dd 0xd44d0005, 0x02027084    ; 07fb0: v_cmp_ne_u32_e64 s5, 4, v56
    dd 0xd44d0006, 0x02027085    ; 07fb8: v_cmp_ne_u32_e64 s6, 5, v56
    dd 0xd44d0007, 0x02027086    ; 07fc0: v_cmp_ne_u32_e64 s7, 6, v56
    dd 0xd44d0008, 0x02027083    ; 07fc8: v_cmp_ne_u32_e64 s8, 3, v56
    dd 0xd44d0009, 0x02027087    ; 07fd0: v_cmp_ne_u32_e64 s9, 7, v56
    dd 0xd44d000a, 0x02027088    ; 07fd8: v_cmp_ne_u32_e64 s10, 8, v56
    dd 0xd44d000b, 0x02027089    ; 07fe0: v_cmp_ne_u32_e64 s11, 9, v56
    dd 0xd44d000c, 0x0202708a    ; 07fe8: v_cmp_ne_u32_e64 s12, 10, v56
    dd 0xd44d000d, 0x0202708b    ; 07ff0: v_cmp_ne_u32_e64 s13, 11, v56
    dd 0xd5010038, 0x000a58ff, 0xff800000    ; 07ff8: v_cndmask_b32_e64 v56, 0xff800000, v44, s2
    dd 0xd501003a, 0x000e56ff, 0xff800000    ; 08004: v_cndmask_b32_e64 v58, 0xff800000, v43, s3
    dd 0xd501003b, 0x001254ff, 0xff800000    ; 08010: v_cndmask_b32_e64 v59, 0xff800000, v42, s4
    dd 0xd501003c, 0x00164cff, 0xff800000    ; 0801c: v_cndmask_b32_e64 v60, 0xff800000, v38, s5
    dd 0xd501003d, 0x001a50ff, 0xff800000    ; 08028: v_cndmask_b32_e64 v61, 0xff800000, v40, s6
    dd 0xd501003e, 0x001e4eff, 0xff800000    ; 08034: v_cndmask_b32_e64 v62, 0xff800000, v39, s7
    dd 0xd501003f, 0x002262ff, 0xff800000    ; 08040: v_cndmask_b32_e64 v63, 0xff800000, v49, s8
    dd 0xd5010040, 0x00265eff, 0xff800000    ; 0804c: v_cndmask_b32_e64 v64, 0xff800000, v47, s9
    dd 0xd5010041, 0x002a60ff, 0xff800000    ; 08058: v_cndmask_b32_e64 v65, 0xff800000, v48, s10
    dd 0xd5010042, 0x002e52ff, 0xff800000    ; 08064: v_cndmask_b32_e64 v66, 0xff800000, v41, s11
    dd 0xd5010043, 0x00325cff, 0xff800000    ; 08070: v_cndmask_b32_e64 v67, 0xff800000, v46, s12
    dd 0xd5010044, 0x00365aff, 0xff800000    ; 0807c: v_cndmask_b32_e64 v68, 0xff800000, v45, s13
    dd 0x2c727337    ; 08088: v_max_num_f32_e32 v57, v55, v57
    dd 0xcf24912f, 0x6a400131, 0x316a3f2f    ; 0808c: v_dual_cndmask_b32 v47, v47, v64, vcc_lo :: v_dual_cndmask_b32 v49, v49, v63, vcc_lo
    dd 0xcf249127, 0x6a3e0128, 0x286a3d3e    ; 08098: v_dual_cndmask_b32 v62, v39, v62, vcc_lo :: v_dual_cndmask_b32 v40, v40, v61, vcc_lo
    dd 0xbf870003    ; 080a4: s_delay_alu instid0(VALU_DEP_3)
    dd 0x7e4e02fa, 0xff016239    ; 080a8: v_mov_b32_dpp v39, v57 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0x02787926    ; 080b0: v_cndmask_b32_e32 v60, v38, v60, vcc_lo
    dd 0xca52772a, 0x2a2a752b    ; 080b4: v_dual_cndmask_b32 v42, v42, v59 :: v_dual_cndmask_b32 v43, v43, v58
    dd 0x0258712c    ; 080bc: v_cndmask_b32_e32 v44, v44, v56, vcc_lo
    dd 0xca52892d, 0x2d2e872e    ; 080c0: v_dual_cndmask_b32 v45, v45, v68 :: v_dual_cndmask_b32 v46, v46, v67
    dd 0xca528529, 0x29308330    ; 080c8: v_dual_cndmask_b32 v41, v41, v66 :: v_dual_cndmask_b32 v48, v48, v65
    dd 0xbf870233    ; 080d0: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(VALU_DEP_4)
    dd 0xd62a0026, 0x04aa572c    ; 080d4: v_max3_num_f32 v38, v44, v43, v42
    dd 0xd62a0038, 0x04fa513c    ; 080dc: v_max3_num_f32 v56, v60, v40, v62
    dd 0x2c4e4f39    ; 080e4: v_max_num_f32_e32 v39, v57, v39
    dd 0xd62a0039, 0x04ba5330    ; 080e8: v_max3_num_f32 v57, v48, v41, v46
    dd 0xbf870193    ; 080f0: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd62a0026, 0x04e26326    ; 080f4: v_max3_num_f32 v38, v38, v49, v56
    dd 0x7e7002fa, 0xff016427    ; 080fc: v_mov_b32_dpp v56, v39 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870092    ; 08104: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd62a0026, 0x04e65f26    ; 08108: v_max3_num_f32 v38, v38, v47, v57
    dd 0xca947127, 0x27385b26    ; 08110: v_dual_max_num_f32 v39, v39, v56 :: v_dual_max_num_f32 v56, v38, v45
    dd 0xbf870111    ; 08118: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x7e4c02fa, 0xff016827    ; 0811c: v_mov_b32_dpp v38, v39 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0x7e7202fa, 0xff016138    ; 08124: v_mov_b32_dpp v57, v56 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf8700c1    ; 0812c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_1)
    dd 0xca944d27, 0x26387338    ; 08130: v_dual_max_num_f32 v38, v39, v38 :: v_dual_max_num_f32 v57, v56, v57
    dd 0xbf880f9f    ; 08138: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x27002636    ; 0813c: ds_bpermute_b32 v39, v54, v38
    dd 0x7e7402fa, 0xff016239    ; 08144: v_mov_b32_dpp v58, v57 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0x2c727539    ; 0814c: v_max_num_f32_e32 v57, v57, v58
    dd 0xbf870091    ; 08150: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x7e7402fa, 0xff016439    ; 08154: v_mov_b32_dpp v58, v57 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0x2c727539    ; 0815c: v_max_num_f32_e32 v57, v57, v58
    dd 0xbf870091    ; 08160: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x7e7402fa, 0xff016839    ; 08164: v_mov_b32_dpp v58, v57 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0x2c727539    ; 0816c: v_max_num_f32_e32 v57, v57, v58
    dd 0xbf880f9f    ; 08170: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x3a003936    ; 08174: ds_bpermute_b32 v58, v54, v57
    dd 0xbfc60000    ; 0817c: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 08180: s_wait_alu depctr_vm_vsrc(0)
    dd 0x2c727539    ; 08184: v_max_num_f32_e32 v57, v57, v58
    dd 0xbf870001    ; 08188: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd4120003, 0x02027338    ; 0818c: v_cmp_eq_f32_e64 s3, v56, v57
    dd 0xd4120002, 0x0202732d    ; 08194: v_cmp_eq_f32_e64 s2, v45, v57
    dd 0x7c24732e    ; 0819c: v_cmp_eq_f32_e32 vcc_lo, v46, v57
    dd 0xd4120016, 0x02027329    ; 081a0: v_cmp_eq_f32_e64 s22, v41, v57
    dd 0xd4120014, 0x02027330    ; 081a8: v_cmp_eq_f32_e64 s20, v48, v57
    dd 0xd4120013, 0x0202732f    ; 081b0: v_cmp_eq_f32_e64 s19, v47, v57
    dd 0xd4120011, 0x0202733e    ; 081b8: v_cmp_eq_f32_e64 s17, v62, v57
    dd 0xd4120010, 0x02027328    ; 081c0: v_cmp_eq_f32_e64 s16, v40, v57
    dd 0xd412000f, 0x0202733c    ; 081c8: v_cmp_eq_f32_e64 s15, v60, v57
    dd 0xd412000e, 0x02027331    ; 081d0: v_cmp_eq_f32_e64 s14, v49, v57
    dd 0xd412000c, 0x0202732a    ; 081d8: v_cmp_eq_f32_e64 s12, v42, v57
    dd 0xd412000b, 0x0202732b    ; 081e0: v_cmp_eq_f32_e64 s11, v43, v57
    dd 0xd4120007, 0x0202732c    ; 081e8: v_cmp_eq_f32_e64 s7, v44, v57
    dd 0xd5010028, 0x00091680    ; 081f0: v_cndmask_b32_e64 v40, 0, 11, s2
    dd 0xbe850803    ; 081f8: s_ctz_i32_b32 s5, s3
    dd 0xbf078003    ; 081fc: s_cmp_lg_u32 s3, 0
    dd 0x984a8005    ; 08200: s_cselect_b32 s74, s5, 0
    dd 0xbf8704a1    ; 08204: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xd5010028, 0x01a91528    ; 08208: v_cndmask_b32_e64 v40, v40, 10, vcc_lo
    dd 0x8104c103    ; 08210: s_add_co_i32 s4, s3, -1
    dd 0x8b040403    ; 08214: s_and_b32 s4, s3, s4
    dd 0xbf870091    ; 08218: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010028, 0x00591328    ; 0821c: v_cndmask_b32_e64 v40, v40, 9, s22
    dd 0xd5010028, 0x00511128    ; 08224: v_cndmask_b32_e64 v40, v40, 8, s20
    dd 0xbf870091    ; 0822c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010028, 0x004d0f28    ; 08230: v_cndmask_b32_e64 v40, v40, 7, s19
    dd 0xd5010028, 0x00450d28    ; 08238: v_cndmask_b32_e64 v40, v40, 6, s17
    dd 0xbf870091    ; 08240: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010028, 0x00410b28    ; 08244: v_cndmask_b32_e64 v40, v40, 5, s16
    dd 0xd5010028, 0x003d0928    ; 0824c: v_cndmask_b32_e64 v40, v40, 4, s15
    dd 0xbf870091    ; 08254: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010028, 0x00390728    ; 08258: v_cndmask_b32_e64 v40, v40, 3, s14
    dd 0xd5010028, 0x00310528    ; 08260: v_cndmask_b32_e64 v40, v40, 2, s12
    dd 0xbf870091    ; 08268: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010028, 0x002d0328    ; 0826c: v_cndmask_b32_e64 v40, v40, 1, s11
    dd 0xd5010028, 0x001d0128    ; 08274: v_cndmask_b32_e64 v40, v40, 0, s7
    dd 0xbf870091    ; 0827c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf452085, 0x00280083, 0x28402829    ; 08280: v_dual_lshlrev_b32 v41, 5, v40 :: v_dual_bitop2_b32 v40, 3, v40 bitop3:0x40
    dd 0x365252ff, 0x7fffff80    ; 0828c: v_and_b32_e32 v41, 0x7fffff80, v41
    dd 0xbf870001    ; 08294: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd6580028, 0x04d65328    ; 08298: v_or3_b32 v40, v40, v41, v53
    dd 0xbfa212a2    ; 082a0: s_cbranch_scc1 4770
    dd 0x2c4c4f26    ; 082a4: v_max_num_f32_e32 v38, v38, v39
    dd 0xd5010019, 0x000a330e    ; 082a8: v_cndmask_b32_e64 v25, v14, v25, s2
    dd 0xbf870193    ; 082b0: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd7600049, 0x02009528    ; 082b4: v_readlane_b32 s73, v40, s74
    dd 0xd4120017, 0x02024d37    ; 082bc: v_cmp_eq_f32_e64 s23, v55, v38
    dd 0xbf870003    ; 082c4: s_delay_alu instid0(VALU_DEP_3)
    dd 0x02303119    ; 082c8: v_cndmask_b32_e32 v24, v25, v24, vcc_lo
    dd 0xd4120015, 0x02024d25    ; 082cc: v_cmp_eq_f32_e64 s21, v37, v38
    dd 0xd4120012, 0x02024d24    ; 082d4: v_cmp_eq_f32_e64 s18, v36, v38
    dd 0xd412000d, 0x02024d23    ; 082dc: v_cmp_eq_f32_e64 s13, v35, v38
    dd 0xd412000a, 0x02024d22    ; 082e4: v_cmp_eq_f32_e64 s10, v34, v38
    dd 0xd4120009, 0x02024d21    ; 082ec: v_cmp_eq_f32_e64 s9, v33, v38
    dd 0xd4120008, 0x02024d20    ; 082f4: v_cmp_eq_f32_e64 s8, v32, v38
    dd 0x7c244d1f    ; 082fc: v_cmp_eq_f32_e32 vcc_lo, v31, v38
    dd 0xd4120002, 0x02024d1e    ; 08300: v_cmp_eq_f32_e64 s2, v30, v38
    dd 0xd4120003, 0x02024d1b    ; 08308: v_cmp_eq_f32_e64 s3, v27, v38
    dd 0xd4120004, 0x02024d1a    ; 08310: v_cmp_eq_f32_e64 s4, v26, v38
    dd 0xd4120005, 0x02024d1d    ; 08318: v_cmp_eq_f32_e64 s5, v29, v38
    dd 0xd4120006, 0x02024d1c    ; 08320: v_cmp_eq_f32_e64 s6, v28, v38
    dd 0xd5010017, 0x005a2f18    ; 08328: v_cndmask_b32_e64 v23, v24, v23, s22
    dd 0xd5010018, 0x00551680    ; 08330: v_cndmask_b32_e64 v24, 0, 11, s21
    dd 0xbe960817    ; 08338: s_ctz_i32_b32 s22, s23
    dd 0xbf078017    ; 0833c: s_cmp_lg_u32 s23, 0
    dd 0xbf870112    ; 08340: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010016, 0x00522d17    ; 08344: v_cndmask_b32_e64 v22, v23, v22, s20
    dd 0xd5010017, 0x00491518    ; 0834c: v_cndmask_b32_e64 v23, v24, 10, s18
    dd 0x98148016    ; 08354: s_cselect_b32 s20, s22, 0
    dd 0x814bc117    ; 08358: s_add_co_i32 s75, s23, -1
    dd 0xbf870112    ; 0835c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010015, 0x004e2b16    ; 08360: v_cndmask_b32_e64 v21, v22, v21, s19
    dd 0xd5010016, 0x00351317    ; 08368: v_cndmask_b32_e64 v22, v23, 9, s13
    dd 0x8b134b17    ; 08370: s_and_b32 s19, s23, s75
    dd 0xbf870112    ; 08374: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010014, 0x00462915    ; 08378: v_cndmask_b32_e64 v20, v21, v20, s17
    dd 0xd5010015, 0x00291116    ; 08380: v_cndmask_b32_e64 v21, v22, 8, s10
    dd 0xbf870112    ; 08388: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010013, 0x00422714    ; 0838c: v_cndmask_b32_e64 v19, v20, v19, s16
    dd 0xd5010014, 0x00250f15    ; 08394: v_cndmask_b32_e64 v20, v21, 7, s9
    dd 0xbf870112    ; 0839c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010012, 0x003e2513    ; 083a0: v_cndmask_b32_e64 v18, v19, v18, s15
    dd 0xd5010013, 0x00210d14    ; 083a8: v_cndmask_b32_e64 v19, v20, 6, s8
    dd 0xbf870112    ; 083b0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010011, 0x003a2312    ; 083b4: v_cndmask_b32_e64 v17, v18, v17, s14
    dd 0xd5010012, 0x01a90b13    ; 083bc: v_cndmask_b32_e64 v18, v19, 5, vcc_lo
    dd 0xbf870112    ; 083c4: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010010, 0x00322111    ; 083c8: v_cndmask_b32_e64 v16, v17, v16, s12
    dd 0xd5010011, 0x00090912    ; 083d0: v_cndmask_b32_e64 v17, v18, 4, s2
    dd 0xbf870112    ; 083d8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd501000f, 0x002e1f10    ; 083dc: v_cndmask_b32_e64 v15, v16, v15, s11
    dd 0xd5010010, 0x000d0711    ; 083e4: v_cndmask_b32_e64 v16, v17, 3, s3
    dd 0xbf870112    ; 083ec: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd501000e, 0x001e1d0f    ; 083f0: v_cndmask_b32_e64 v14, v15, v14, s7
    dd 0xd501000f, 0x00110510    ; 083f8: v_cndmask_b32_e64 v15, v16, 2, s4
    dd 0xbf870112    ; 08400: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd7600013, 0x0200950e    ; 08404: v_readlane_b32 s19, v14, s74
    dd 0xd501000e, 0x0015030f    ; 0840c: v_cndmask_b32_e64 v14, v15, 1, s5
    dd 0xbf870091    ; 08414: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501000e, 0x0019010e    ; 08418: v_cndmask_b32_e64 v14, v14, 0, s6
    dd 0xcf452085, 0x000e0083, 0x0e400e0f    ; 08420: v_dual_lshlrev_b32 v15, 5, v14 :: v_dual_bitop2_b32 v14, 3, v14 bitop3:0x40
    dd 0xbf870091    ; 0842c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x361e1eff, 0x7fffff80    ; 08430: v_and_b32_e32 v15, 0x7fffff80, v15
    dd 0xd658000e, 0x04d61f0e    ; 08438: v_or3_b32 v14, v14, v15, v53
    dd 0xbfa21261    ; 08440: s_cbranch_scc1 4705
    dd 0xd44a000b, 0x02020280    ; 08444: v_cmp_eq_u32_e64 s11, 0, v1
    dd 0xd44a000c, 0x02020281    ; 0844c: v_cmp_eq_u32_e64 s12, 1, v1
    dd 0xd44a000e, 0x02020282    ; 08454: v_cmp_eq_u32_e64 s14, 2, v1
    dd 0xd44a000f, 0x02020283    ; 0845c: v_cmp_eq_u32_e64 s15, 3, v1
    dd 0xd44a0010, 0x02020284    ; 08464: v_cmp_eq_u32_e64 s16, 4, v1
    dd 0xd44a0011, 0x02020285    ; 0846c: v_cmp_eq_u32_e64 s17, 5, v1
    dd 0xd501000d, 0x00561b02    ; 08474: v_cndmask_b32_e64 v13, v2, v13, s21
    dd 0xd7600015, 0x0200290e    ; 0847c: v_readlane_b32 s21, v14, s20
    dd 0xd44c0007, 0x02020286    ; 08484: v_cmp_gt_u32_e64 s7, 6, v1
    dd 0xd501000e, 0x002c3a80    ; 0848c: v_cndmask_b32_e64 v14, 0, s29, s11
    dd 0xd501000f, 0x002c3880    ; 08494: v_cndmask_b32_e64 v15, 0, s28, s11
    dd 0xd5010010, 0x002c3c80    ; 0849c: v_cndmask_b32_e64 v16, 0, s30, s11
    dd 0xd5010011, 0x002c3e80    ; 084a4: v_cndmask_b32_e64 v17, 0, s31, s11
    dd 0xd501000c, 0x004a190d    ; 084ac: v_cndmask_b32_e64 v12, v13, v12, s18
    dd 0xd501000d, 0x00304b0e    ; 084b4: v_cndmask_b32_e64 v13, v14, s37, s12
    dd 0xd501000e, 0x0030490f    ; 084bc: v_cndmask_b32_e64 v14, v15, s36, s12
    dd 0xd501000f, 0x00304d10    ; 084c4: v_cndmask_b32_e64 v15, v16, s38, s12
    dd 0xd5010010, 0x00304f11    ; 084cc: v_cndmask_b32_e64 v16, v17, s39, s12
    dd 0xd501000b, 0x0036170c    ; 084d4: v_cndmask_b32_e64 v11, v12, v11, s13
    dd 0xd501000c, 0x0038550d    ; 084dc: v_cndmask_b32_e64 v12, v13, s42, s14
    dd 0xd501000d, 0x0038510e    ; 084e4: v_cndmask_b32_e64 v13, v14, s40, s14
    dd 0xd501000e, 0x0038530f    ; 084ec: v_cndmask_b32_e64 v14, v15, s41, s14
    dd 0xd501000f, 0x00385710    ; 084f4: v_cndmask_b32_e64 v15, v16, s43, s14
    dd 0xd501000a, 0x002a150b    ; 084fc: v_cndmask_b32_e64 v10, v11, v10, s10
    dd 0xd501000b, 0x003c5d0c    ; 08504: v_cndmask_b32_e64 v11, v12, s46, s15
    dd 0xd501000c, 0x003c590d    ; 0850c: v_cndmask_b32_e64 v12, v13, s44, s15
    dd 0xd501000d, 0x003c5b0e    ; 08514: v_cndmask_b32_e64 v13, v14, s45, s15
    dd 0xd501000e, 0x003c5f0f    ; 0851c: v_cndmask_b32_e64 v14, v15, s47, s15
    dd 0xd5010009, 0x0026130a    ; 08524: v_cndmask_b32_e64 v9, v10, v9, s9
    dd 0xd501000a, 0x0040870b    ; 0852c: v_cndmask_b32_e64 v10, v11, s67, s16
    dd 0xd501000c, 0x0040610c    ; 08534: v_cndmask_b32_e64 v12, v12, s48, s16
    dd 0xd501000d, 0x0040630d    ; 0853c: v_cndmask_b32_e64 v13, v13, s49, s16
    dd 0xd501000e, 0x0040890e    ; 08544: v_cndmask_b32_e64 v14, v14, s68, s16
    dd 0xd5010009, 0x00221109    ; 0854c: v_cndmask_b32_e64 v9, v9, v8, s8
    dd 0xd501000b, 0x0044270a    ; 08554: v_cndmask_b32_e64 v11, v10, s19, s17
    dd 0xaa888622    ; 0855c: s_mul_u64 s[8:9], s[34:35], 6
    dd 0xd501000a, 0x0044930d    ; 08560: v_cndmask_b32_e64 v10, v13, s73, s17
    dd 0xd5010008, 0x00442b0e    ; 08568: v_cndmask_b32_e64 v8, v14, s21, s17
    dd 0x020e0f09    ; 08570: v_cndmask_b32_e32 v7, v9, v7, vcc_lo
    dd 0xbf870091    ; 08574: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010006, 0x000a0d07    ; 08578: v_cndmask_b32_e64 v6, v7, v6, s2
    dd 0xd5010005, 0x000e0b06    ; 08580: v_cndmask_b32_e64 v5, v6, v5, s3
    dd 0xbf870091    ; 08588: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010004, 0x00120905    ; 0858c: v_cndmask_b32_e64 v4, v5, v4, s4
    dd 0xd5010003, 0x00160704    ; 08594: v_cndmask_b32_e64 v3, v4, v3, s5
    dd 0xbf870091    ; 0859c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010002, 0x001a0503    ; 085a0: v_cndmask_b32_e64 v2, v3, v2, s6
    dd 0xd7600002, 0x02002902    ; 085a8: v_readlane_b32 s2, v2, s20
    dd 0xbf870001    ; 085b0: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd5010009, 0x0044050c    ; 085b4: v_cndmask_b32_e64 v9, v12, s2, s17
    dd 0xbe832007    ; 085bc: s_and_saveexec_b32 s3, s7
    dd 0xbfa500a4    ; 085c0: s_cbranch_execz 164
    dd 0xd60b0002, 0x04050d33    ; 085c4: v_mad_u32_u24 v2, v51, 6, v1
    dd 0x7e060280    ; 085cc: v_mov_b32_e32 v3, 0
    dd 0xa004801d    ; 085d0: s_add_f32 s4, s29, 0
    dd 0x8b057e46    ; 085d4: s_and_b32 s5, s70, exec_lo
    dd 0xbf870112    ; 085d8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x30180482    ; 085dc: v_lshlrev_b32_e32 v12, 2, v2
    dd 0x50080408    ; 085e0: v_add_nc_u64_e32 v[4:5], s[8:9], v[2:3]
    dd 0xa0042504    ; 085e4: s_add_f32 s4, s4, s37
    dd 0xbf881f9f    ; 085e8: s_wait_alu depctr_va_vdst(1)
    dd 0xd8347400, 0x00000a0c    ; 085ec: ds_store_b32 v12, v10 offset:29696
    dd 0xa0042a04    ; 085f4: s_add_f32 s4, s4, s42
    dd 0x3e080882    ; 085f8: v_lshlrev_b64_e32 v[4:5], 2, v[4:5]
    dd 0xbf87009a    ; 085fc: s_delay_alu instid0(SALU_CYCLE_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xa0042e04    ; 08600: s_add_f32 s4, s4, s46
    dd 0x500c0836    ; 08604: v_add_nc_u64_e32 v[6:7], s[54:55], v[4:5]
    dd 0x50080838    ; 08608: v_add_nc_u64_e32 v[4:5], s[56:57], v[4:5]
    dd 0xbf870599    ; 0860c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_3)
    dd 0xa0044304    ; 08610: s_add_f32 s4, s4, s67
    dd 0xa0041304    ; 08614: s_add_f32 s4, s4, s19
    dd 0xbf87059b    ; 08618: s_delay_alu instid0(SALU_CYCLE_3) | instskip(NEXT) | instid1(SALU_CYCLE_3)
    dd 0xa004ff04, 0x1e3ce508    ; 0861c: s_add_f32 s4, s4, 0x1e3ce508
    dd 0xd6fc7c03, 0x042c0804    ; 08624: v_div_scale_f32 v3, null, s4, s4, v11
    dd 0xd6fc6a0d, 0x042c090b    ; 0862c: v_div_scale_f32 v13, vcc_lo, v11, s4, v11
    dd 0xbf8702a2    ; 08634: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(TRANS32_DEP_1)
    dd 0x7e1c5503    ; 08638: v_rcp_f32_e32 v14, v3
    dd 0x7e000000    ; 0863c: v_nop
    dd 0xd613000f, 0x23ca1d03    ; 08640: v_fma_f32 v15, -v3, v14, 1.0
    dd 0xbf870091    ; 08648: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x561c1d0f    ; 0864c: v_fmac_f32_e32 v14, v15, v14
    dd 0x101e1d0d    ; 08650: v_mul_f32_e32 v15, v13, v14
    dd 0xbf870091    ; 08654: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6130010, 0x24361f03    ; 08658: v_fma_f32 v16, -v3, v15, v13
    dd 0x561e1d10    ; 08660: v_fmac_f32_e32 v15, v16, v14
    dd 0xbf870091    ; 08664: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6130003, 0x24361f03    ; 08668: v_fma_f32 v3, -v3, v15, v13
    dd 0xd6370003, 0x043e1d03    ; 08670: v_div_fmas_f32 v3, v3, v14, v15
    dd 0xbf870091    ; 08678: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6270003, 0x042c0903    ; 0867c: v_div_fixup_f32 v3, v3, s4, v11
    dd 0x10060645    ; 08684: v_mul_f32_e32 v3, s69, v3
    dd 0xbfa1005e    ; 08688: s_cbranch_scc0 94
    dd 0xbf880f9f    ; 0868c: s_wait_alu depctr_va_vdst(0)
    dd 0xee06807c, 0x05000000, 0x00000006    ; 08690: global_store_b32 v[6:7], v10, off
    dd 0xee06807c, 0x01800000, 0x00000004    ; 0869c: global_store_b32 v[4:5], v3, off
    dd 0xbfc50000    ; 086a8: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 086ac: s_wait_alu depctr_vm_vsrc(0)
    dd 0x380818ff, 0x00011c00    ; 086b0: v_or_b32_e32 v4, 0x11c00, v12
    dd 0x4a0a18ff, 0x00011d80    ; 086b8: v_add_nc_u32_e32 v5, 0x11d80, v12
    dd 0xbf881f9f    ; 086c0: s_wait_alu depctr_va_vdst(1)
    dd 0xd8340000, 0x00000a04    ; 086c4: ds_store_b32 v4, v10
    dd 0xbf880f9f    ; 086cc: s_wait_alu depctr_va_vdst(0)
    dd 0xd8340000, 0x00000305    ; 086d0: ds_store_b32 v5, v3
    dd 0xbfa00052    ; 086d8: s_branch 82
    dd 0xbf870001    ; 086dc: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd6fc7c04, 0x04088844    ; 086e0: v_div_scale_f32 v4, null, s68, s68, v2
    dd 0xbf88ff97    ; 086e8: s_wait_alu depctr_vm_vsrc(5)
    dd 0xd6fc6a06, 0x04088902    ; 086ec: v_div_scale_f32 v6, vcc_lo, v2, s68, v2
    dd 0xd6fc7c07, 0x040c8844    ; 086f4: v_div_scale_f32 v7, null, s68, s68, v3
    dd 0xbf88ff93    ; 086fc: s_wait_alu depctr_vm_vsrc(4)
    dd 0x7e185504    ; 08700: v_rcp_f32_e32 v12, v4
    dd 0xd6fc000d, 0x040c8903    ; 08704: v_div_scale_f32 v13, s0, v3, s68, v3
    dd 0xd6fc7c0e, 0x04148844    ; 0870c: v_div_scale_f32 v14, null, s68, s68, v5
    dd 0xbf88ff8f    ; 08714: s_wait_alu depctr_vm_vsrc(3)
    dd 0xd6fc010f, 0x04148905    ; 08718: v_div_scale_f32 v15, s1, v5, s68, v5
    dd 0xbf88ff8b    ; 08720: s_wait_alu depctr_vm_vsrc(2)
    dd 0x7e205507    ; 08724: v_rcp_f32_e32 v16, v7
    dd 0x7e22550e    ; 08728: v_rcp_f32_e32 v17, v14
    dd 0xbf88ff87    ; 0872c: s_wait_alu depctr_vm_vsrc(1)
    dd 0xd6130012, 0x23ca1904    ; 08730: v_fma_f32 v18, -v4, v12, 1.0
    dd 0xbf870116    ; 08738: s_delay_alu instid0(TRANS32_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd6130013, 0x23ca2107    ; 0873c: v_fma_f32 v19, -v7, v16, 1.0
    dd 0x56181912    ; 08744: v_fmac_f32_e32 v12, v18, v12
    dd 0xbf870195    ; 08748: s_delay_alu instid0(TRANS32_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd6130012, 0x23ca230e    ; 0874c: v_fma_f32 v18, -v14, v17, 1.0
    dd 0x56202113    ; 08754: v_fmac_f32_e32 v16, v19, v16
    dd 0xbf870113    ; 08758: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x10261906    ; 0875c: v_mul_f32_e32 v19, v6, v12
    dd 0xc8062312, 0x1112210d    ; 08760: v_dual_fmac_f32 v17, v18, v17 :: v_dual_mul_f32 v18, v13, v16
    dd 0xbf88ff83    ; 08768: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870091    ; 0876c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf4c3104, 0x0613030f, 0x15001114    ; 08770: v_dual_fma_f32 v20, -v4, v19, v6 :: v_dual_mul_f32 v21, v15, v17
    dd 0xcf4c0107, 0x0d120314, 0x13000c16    ; 0877c: v_dual_fma_f32 v22, -v7, v18, v13 :: v_dual_fmac_f32 v19, v20, v12
    dd 0xbf870112    ; 08788: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd6130014, 0x243e2b0e    ; 0878c: v_fma_f32 v20, -v14, v21, v15
    dd 0x56242116    ; 08794: v_fmac_f32_e32 v18, v22, v16
    dd 0xbf870193    ; 08798: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd6130004, 0x241a2704    ; 0879c: v_fma_f32 v4, -v4, v19, v6
    dd 0x562a2314    ; 087a4: v_fmac_f32_e32 v21, v20, v17
    dd 0xbf870193    ; 087a8: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd6130006, 0x24362507    ; 087ac: v_fma_f32 v6, -v7, v18, v13
    dd 0xd6370004, 0x044e1904    ; 087b4: v_div_fmas_f32 v4, v4, v12, v19
    dd 0xbeea0000    ; 087bc: s_mov_b32 vcc_lo, s0
    dd 0xbf870193    ; 087c0: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd6130007, 0x243e2b0e    ; 087c4: v_fma_f32 v7, -v14, v21, v15
    dd 0xd6370006, 0x044a2106    ; 087cc: v_div_fmas_f32 v6, v6, v16, v18
    dd 0xbf8701a3    ; 087d4: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xd6270002, 0x04088904    ; 087d8: v_div_fixup_f32 v2, v4, s68, v2
    dd 0xbeea0001    ; 087e0: s_mov_b32 vcc_lo, s1
    dd 0xd6370004, 0x04562307    ; 087e4: v_div_fmas_f32 v4, v7, v17, v21
    dd 0xbf870113    ; 087ec: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd6270003, 0x040c8906    ; 087f0: v_div_fixup_f32 v3, v6, s68, v3
    dd 0xd6270005, 0x04148904    ; 087f8: v_div_fixup_f32 v5, v4, s68, v5
    dd 0xbfa0e1ff    ; 08800: s_branch 57855
    dd 0xbf880f9f    ; 08804: s_wait_alu depctr_va_vdst(0)
    dd 0xee06807c, 0x05080000, 0x00000006    ; 08808: global_store_b32 v[6:7], v10, off scope:SCOPE_DEV
    dd 0xbfc50000    ; 08814: s_wait_xcnt 0x0
    dd 0xee06807c, 0x01880000, 0x00000004    ; 08818: global_store_b32 v[4:5], v3, off scope:SCOPE_DEV
    dd 0xbfc50000    ; 08824: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 08828: s_wait_alu depctr_vm_vsrc(0)
    dd 0x32060483    ; 0882c: v_lshrrev_b32_e32 v3, 3, v2
    dd 0xd5180002, 0x02010302    ; 08830: v_lshlrev_b32_e64 v2, v2, 1
    dd 0xbf870092    ; 08838: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x3606068c    ; 0883c: v_and_b32_e32 v3, 12, v3
    dd 0xd6350003, 0x040d190a    ; 08840: v_mad_u32 v3, v10, 12, v3
    dd 0xbf880f9f    ; 08848: s_wait_alu depctr_va_vdst(0)
    dd 0xd8286200, 0x00000203    ; 0884c: ds_or_b32 v3, v2 offset:25088
    dd 0x8c7e037e    ; 08854: s_or_b32 exec_lo, exec_lo, s3
    dd 0x8b040107    ; 08858: s_and_b32 s4, s7, s1
    dd 0xbe810018    ; 0885c: s_mov_b32 s1, s24
    dd 0xbe832004    ; 08860: s_and_saveexec_b32 s3, s4
    dd 0xbfa50052    ; 08864: s_cbranch_execz 82
    dd 0xbf88ff83    ; 08868: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd60b0002, 0x04050d34    ; 0886c: v_mad_u32_u24 v2, v52, 6, v1
    dd 0x7e060280    ; 08874: v_mov_b32_e32 v3, 0
    dd 0xa004801c    ; 08878: s_add_f32 s4, s28, 0
    dd 0x8b01467e    ; 0887c: s_and_b32 s1, exec_lo, s70
    dd 0xbf870112    ; 08880: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x30140482    ; 08884: v_lshlrev_b32_e32 v10, 2, v2
    dd 0x50080408    ; 08888: v_add_nc_u64_e32 v[4:5], s[8:9], v[2:3]
    dd 0xa0042404    ; 0888c: s_add_f32 s4, s4, s36
    dd 0xbf881f9f    ; 08890: s_wait_alu depctr_va_vdst(1)
    dd 0xd8347400, 0x0000080a    ; 08894: ds_store_b32 v10, v8 offset:29696
    dd 0xa0042804    ; 0889c: s_add_f32 s4, s4, s40
    dd 0x3e080882    ; 088a0: v_lshlrev_b64_e32 v[4:5], 2, v[4:5]
    dd 0xbf87009a    ; 088a4: s_delay_alu instid0(SALU_CYCLE_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xa0042c04    ; 088a8: s_add_f32 s4, s4, s44
    dd 0x500c0836    ; 088ac: v_add_nc_u64_e32 v[6:7], s[54:55], v[4:5]
    dd 0x50080838    ; 088b0: v_add_nc_u64_e32 v[4:5], s[56:57], v[4:5]
    dd 0xbf870599    ; 088b4: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_3)
    dd 0xa0043004    ; 088b8: s_add_f32 s4, s4, s48
    dd 0xa0020204    ; 088bc: s_add_f32 s2, s4, s2
    dd 0xbf87059b    ; 088c0: s_delay_alu instid0(SALU_CYCLE_3) | instskip(NEXT) | instid1(SALU_CYCLE_3)
    dd 0xa002ff02, 0x1e3ce508    ; 088c4: s_add_f32 s2, s2, 0x1e3ce508
    dd 0xd6fc7c03, 0x04240402    ; 088cc: v_div_scale_f32 v3, null, s2, s2, v9
    dd 0xd6fc6a0b, 0x04240509    ; 088d4: v_div_scale_f32 v11, vcc_lo, v9, s2, v9
    dd 0xbf8702a2    ; 088dc: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(TRANS32_DEP_1)
    dd 0x7e185503    ; 088e0: v_rcp_f32_e32 v12, v3
    dd 0x7e000000    ; 088e4: v_nop
    dd 0xd613000d, 0x23ca1903    ; 088e8: v_fma_f32 v13, -v3, v12, 1.0
    dd 0xbf870091    ; 088f0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x5618190d    ; 088f4: v_fmac_f32_e32 v12, v13, v12
    dd 0x101a190b    ; 088f8: v_mul_f32_e32 v13, v11, v12
    dd 0xbf870091    ; 088fc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd613000e, 0x242e1b03    ; 08900: v_fma_f32 v14, -v3, v13, v11
    dd 0x561a190e    ; 08908: v_fmac_f32_e32 v13, v14, v12
    dd 0xbf870091    ; 0890c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6130003, 0x242e1b03    ; 08910: v_fma_f32 v3, -v3, v13, v11
    dd 0xd6370003, 0x04361903    ; 08918: v_div_fmas_f32 v3, v3, v12, v13
    dd 0xbf870091    ; 08920: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6270003, 0x04240503    ; 08924: v_div_fixup_f32 v3, v3, s2, v9
    dd 0x10060645    ; 0892c: v_mul_f32_e32 v3, s69, v3
    dd 0xbeea0001    ; 08930: s_mov_b32 vcc_lo, s1
    dd 0xbfa30015    ; 08934: s_cbranch_vccz 21
    dd 0xbf880f9f    ; 08938: s_wait_alu depctr_va_vdst(0)
    dd 0xee06807c, 0x04000000, 0x00000006    ; 0893c: global_store_b32 v[6:7], v8, off
    dd 0xee06807c, 0x01800000, 0x00000004    ; 08948: global_store_b32 v[4:5], v3, off
    dd 0xbfc50000    ; 08954: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 08958: s_wait_alu depctr_vm_vsrc(0)
    dd 0x380814ff, 0x00011c00    ; 0895c: v_or_b32_e32 v4, 0x11c00, v10
    dd 0x4a0a14ff, 0x00011d80    ; 08964: v_add_nc_u32_e32 v5, 0x11d80, v10
    dd 0x8c017e18    ; 0896c: s_or_b32 s1, s24, exec_lo
    dd 0xbf881f9f    ; 08970: s_wait_alu depctr_va_vdst(1)
    dd 0xd8340000, 0x00000804    ; 08974: ds_store_b32 v4, v8
    dd 0xbf880f9f    ; 0897c: s_wait_alu depctr_va_vdst(0)
    dd 0xd8340000, 0x00000305    ; 08980: ds_store_b32 v5, v3
    dd 0xbfa00009    ; 08988: s_branch 9
    dd 0xbf880f9f    ; 0898c: s_wait_alu depctr_va_vdst(0)
    dd 0xee06807c, 0x04080000, 0x00000006    ; 08990: global_store_b32 v[6:7], v8, off scope:SCOPE_DEV
    dd 0xbfc50000    ; 0899c: s_wait_xcnt 0x0
    dd 0xee06807c, 0x01880000, 0x00000004    ; 089a0: global_store_b32 v[4:5], v3, off scope:SCOPE_DEV
    dd 0x8c017e18    ; 089ac: s_or_b32 s1, s24, exec_lo
    dd 0xbfc50000    ; 089b0: s_wait_xcnt 0x0
    dd 0x8c7e037e    ; 089b4: s_or_b32 exec_lo, exec_lo, s3
    dd 0xbf8704a9    ; 089b8: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x91027e18    ; 089bc: s_and_not1_b32 s2, s24, exec_lo
    dd 0x8b017e01    ; 089c0: s_and_b32 s1, s1, exec_lo
    dd 0x8c180102    ; 089c4: s_or_b32 s24, s2, s1
    dd 0x8c7e197e    ; 089c8: s_or_b32 exec_lo, exec_lo, s25
    dd 0xbe812018    ; 089cc: s_and_saveexec_b32 s1, s24
    dd 0xbfa5000c    ; 089d0: s_cbranch_execz 12
    dd 0xbf88ff83    ; 089d4: s_wait_alu depctr_vm_vsrc(0)
    dd 0x32060483    ; 089d8: v_lshrrev_b32_e32 v3, 3, v2
    dd 0xd5180002, 0x02010302    ; 089dc: v_lshlrev_b32_e64 v2, v2, 1
    dd 0xbf870092    ; 089e4: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x360606ff, 0x1ffffffc    ; 089e8: v_and_b32_e32 v3, 0x1ffffffc, v3
    dd 0xd6350003, 0x040d1908    ; 089f0: v_mad_u32 v3, v8, 12, v3
    dd 0xbf880f9f    ; 089f8: s_wait_alu depctr_va_vdst(0)
    dd 0xd8286200, 0x00000203    ; 089fc: ds_or_b32 v3, v2 offset:25088
    dd 0x8c7e017e    ; 08a04: s_or_b32 exec_lo, exec_lo, s1
    dd 0xbfc60000    ; 08a08: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 08a0c: s_barrier_signal -1
    dd 0x8502823d    ; 08a10: s_lshr_b32 s2, s61, 2
    dd 0x96043c3d    ; 08a14: s_mul_i32 s4, s61, s60
    dd 0xbf94ffff    ; 08a18: s_barrier_wait 0xffff
    dd 0xbe81007e    ; 08a1c: s_mov_b32 s1, exec_lo
    dd 0x7d980002    ; 08a20: v_cmpx_gt_u32_e32 s2, v0
    dd 0xbfa50047    ; 08a24: s_cbranch_execz 71
    dd 0xbf88ff83    ; 08a28: s_wait_alu depctr_vm_vsrc(0)
    dd 0x161400b0    ; 08a2c: v_mul_u32_u24_e32 v10, 48, v0
    dd 0xbe850080    ; 08a30: s_mov_b32 s5, 0
    dd 0x86439f42    ; 08a34: s_ashr_i32 s67, s66, 31
    dd 0x84868204    ; 08a38: s_lshl_b64 s[6:7], s[4:5], 2
    dd 0xbe830005    ; 08a3c: s_mov_b32 s3, s5
    dd 0xa9860632    ; 08a40: s_add_nc_u64 s[6:7], s[50:51], s[6:7]
    dd 0xbf880f9f    ; 08a44: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc6200, 0x0200000a    ; 08a48: ds_load_b128 v[2:5], v10 offset:25088
    dd 0xdbfc6210, 0x0600000a    ; 08a50: ds_load_b128 v[6:9], v10 offset:25104
    dd 0xbf88ff83    ; 08a58: s_wait_alu depctr_vm_vsrc(0)
    dd 0xdbfc6220, 0x0a00000a    ; 08a5c: ds_load_b128 v[10:13], v10 offset:25120
    dd 0xaa820242    ; 08a64: s_mul_u64 s[2:3], s[66:67], s[2:3]
    dd 0xbf870499    ; 08a68: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x84828202    ; 08a6c: s_lshl_b64 s[2:3], s[2:3], 2
    dd 0xa9820206    ; 08a70: s_add_nc_u64 s[2:3], s[6:7], s[2:3]
    dd 0xbfc60002    ; 08a74: s_wait_dscnt 0x2
    dd 0xd71e0005, 0x02010105    ; 08a78: v_bcnt_u32_b32 v5, v5, 0
    dd 0xbfc60001    ; 08a80: s_wait_dscnt 0x1
    dd 0xd71e0008, 0x02010108    ; 08a84: v_bcnt_u32_b32 v8, v8, 0
    dd 0xbfc60000    ; 08a8c: s_wait_dscnt 0x0
    dd 0xd71e000b, 0x0201010b    ; 08a90: v_bcnt_u32_b32 v11, v11, 0
    dd 0xd71e0002, 0x02010102    ; 08a98: v_bcnt_u32_b32 v2, v2, 0
    dd 0xd71e000c, 0x0201010c    ; 08aa0: v_bcnt_u32_b32 v12, v12, 0
    dd 0xd71e0009, 0x02010109    ; 08aa8: v_bcnt_u32_b32 v9, v9, 0
    dd 0xd71e0006, 0x02010106    ; 08ab0: v_bcnt_u32_b32 v6, v6, 0
    dd 0xd71e0003, 0x02010103    ; 08ab8: v_bcnt_u32_b32 v3, v3, 0
    dd 0xd71e000d, 0x0201010d    ; 08ac0: v_bcnt_u32_b32 v13, v13, 0
    dd 0xbf88ff83    ; 08ac8: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd71e000a, 0x0201010a    ; 08acc: v_bcnt_u32_b32 v10, v10, 0
    dd 0xd71e0007, 0x02010107    ; 08ad4: v_bcnt_u32_b32 v7, v7, 0
    dd 0xd71e0004, 0x02010104    ; 08adc: v_bcnt_u32_b32 v4, v4, 0
    dd 0xd655000b, 0x0436170c    ; 08ae4: v_add3_u32 v11, v12, v11, v13
    dd 0xbf870214    ; 08aec: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd6550008, 0x042a1109    ; 08af0: v_add3_u32 v8, v9, v8, v10
    dd 0xd6550005, 0x041e0b06    ; 08af8: v_add3_u32 v5, v6, v5, v7
    dd 0xbf870214    ; 08b00: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd6550003, 0x04120503    ; 08b04: v_add3_u32 v3, v3, v2, v4
    dd 0xd7380002, 0x02021688    ; 08b0c: v_lshlrev_b16 v2.l, 8, v11.l
    dd 0xbf870113    ; 08b14: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd7384002, 0x02020a88    ; 08b18: v_lshlrev_b16 v2.h, 8, v5.l op_sel:[0,0,1]
    dd 0xd7634003, 0x02020508    ; 08b20: v_or_b16 v3.h, v8.l, v2.l op_sel:[0,0,1]
    dd 0xbf870002    ; 08b28: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd7631003, 0x02020503    ; 08b2c: v_or_b16 v3.l, v3.l, v2.h op_sel:[0,1,0]
    dd 0xbf880f9f    ; 08b34: s_wait_alu depctr_va_vdst(0)
    dd 0xee068002, 0x01890000, 0x00000000    ; 08b38: global_store_b32 v0, v3, s[2:3] scale_offset scope:SCOPE_DEV
    dd 0xbfc50000    ; 08b44: s_wait_xcnt 0x0
    dd 0x8c7e017e    ; 08b48: s_or_b32 exec_lo, exec_lo, s1
    dd 0x96483e48    ; 08b4c: s_mul_i32 s72, s72, s62
    dd 0xbf870009    ; 08b50: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xd4430001, 0x02020048    ; 08b54: v_cmp_le_i32_e64 s1, s72, v0
    dd 0xbe82007e    ; 08b5c: s_mov_b32 s2, exec_lo
    dd 0x7d880048    ; 08b60: v_cmpx_gt_i32_e32 s72, v0
    dd 0xbfa50077    ; 08b64: s_cbranch_execz 119
    dd 0xbf88ff83    ; 08b68: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf448082, 0x00000080, 0x04000002    ; 08b6c: v_dual_lshlrev_b32 v2, 2, v0 :: v_dual_mov_b32 v4, 0
    dd 0xbf880f9f    ; 08b78: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d87400, 0x03000002    ; 08b7c: ds_load_b32 v3, v2 offset:29696
    dd 0xbe83007e    ; 08b84: s_mov_b32 s3, exec_lo
    dd 0x7d9a6680    ; 08b88: v_cmpx_ne_u32_e32 0, v51
    dd 0xbfa50044    ; 08b8c: s_cbranch_execz 68
    dd 0xca100080, 0x04040080    ; 08b90: v_dual_mov_b32 v4, 0 :: v_dual_mov_b32 v5, 0
    dd 0xbe8600c1    ; 08b98: s_mov_b32 s6, -1
    dd 0xbe85007e    ; 08b9c: s_mov_b32 s5, exec_lo
    dd 0x7d9a6681    ; 08ba0: v_cmpx_ne_u32_e32 1, v51
    dd 0xbfa50022    ; 08ba4: s_cbranch_execz 34
    dd 0xbfc60000    ; 08ba8: s_wait_dscnt 0x0
    dd 0xd72c0006, 0x02011903    ; 08bac: v_mul_lo_u32 v6, v3, 12
    dd 0xcf212080, 0x00000086, 0x05403304    ; 08bb4: v_dual_mov_b32 v4, 0 :: v_dual_bitop2_b32 v5, 6, v51 bitop3:0x40
    dd 0x7e0e0280    ; 08bc0: v_mov_b32_e32 v7, 0
    dd 0xbe860080    ; 08bc4: s_mov_b32 s6, 0
    dd 0xbf870002    ; 08bc8: s_delay_alu instid0(VALU_DEP_2)
    dd 0x7e100305    ; 08bcc: v_mov_b32_e32 v8, v5
    dd 0xbf88ff83    ; 08bd0: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870114    ; 08bd4: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x4a120cff, 0x00006200    ; 08bd8: v_add_nc_u32_e32 v9, 0x6200, v6
    dd 0xcf410088, 0x000600c2, 0x08000806    ; 08be0: v_dual_add_nc_u32 v6, 8, v6 :: v_dual_add_nc_u32 v8, -2, v8
    dd 0xbf881f9f    ; 08bec: s_wait_alu depctr_va_vdst(1)
    dd 0xd8dc0100, 0x0a000009    ; 08bf0: ds_load_2addr_b32 v[10:11], v9 offset1:1
    dd 0x7c941080    ; 08bf8: v_cmp_eq_u32_e32 vcc_lo, 0, v8
    dd 0x8c06066a    ; 08bfc: s_or_b32 s6, vcc_lo, s6
    dd 0xbfc60000    ; 08c00: s_wait_dscnt 0x0
    dd 0xd71e0007, 0x02020f0b    ; 08c04: v_bcnt_u32_b32 v7, v11, v7
    dd 0xd71e0004, 0x0202090a    ; 08c0c: v_bcnt_u32_b32 v4, v10, v4
    dd 0x917e067e    ; 08c14: s_and_not1_b32 exec_lo, exec_lo, s6
    dd 0xbfa6ffed    ; 08c18: s_cbranch_execnz 65517
    dd 0x8c7e067e    ; 08c1c: s_or_b32 exec_lo, exec_lo, s6
    dd 0xbf870001    ; 08c20: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4a080f04    ; 08c24: v_add_nc_u32_e32 v4, v4, v7
    dd 0x7c9a0b33    ; 08c28: v_cmp_ne_u32_e32 vcc_lo, v51, v5
    dd 0x92067e6a    ; 08c2c: s_or_not1_b32 s6, vcc_lo, exec_lo
    dd 0x8c7e057e    ; 08c30: s_or_b32 exec_lo, exec_lo, s5
    dd 0xbe852006    ; 08c34: s_and_saveexec_b32 s5, s6
    dd 0xbfa50017    ; 08c38: s_cbranch_execz 23
    dd 0xcf454082, 0x00050133, 0x05000506    ; 08c3c: v_dual_lshlrev_b32 v6, 2, v5 :: v_dual_sub_nc_u32 v5, v51, v5
    dd 0xbe860080    ; 08c48: s_mov_b32 s6, 0
    dd 0xbfc60000    ; 08c4c: s_wait_dscnt 0x0
    dd 0xbf870001    ; 08c50: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd6350006, 0x04191903    ; 08c54: v_mad_u32 v6, v3, 12, v6
    dd 0xbf870002    ; 08c5c: s_delay_alu instid0(VALU_DEP_2)
    dd 0x4a0a0ac1    ; 08c60: v_add_nc_u32_e32 v5, -1, v5
    dd 0xbf881f9f    ; 08c64: s_wait_alu depctr_va_vdst(1)
    dd 0xd8d86200, 0x07000006    ; 08c68: ds_load_b32 v7, v6 offset:25088
    dd 0xbf88ff83    ; 08c70: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a0c0c84    ; 08c74: v_add_nc_u32_e32 v6, 4, v6
    dd 0x7c940a80    ; 08c78: v_cmp_eq_u32_e32 vcc_lo, 0, v5
    dd 0x8c06066a    ; 08c7c: s_or_b32 s6, vcc_lo, s6
    dd 0xbfc60000    ; 08c80: s_wait_dscnt 0x0
    dd 0xd71e0004, 0x02020907    ; 08c84: v_bcnt_u32_b32 v4, v7, v4
    dd 0x917e067e    ; 08c8c: s_and_not1_b32 exec_lo, exec_lo, s6
    dd 0xbfa6fff2    ; 08c90: s_cbranch_execnz 65522
    dd 0x8c7e067e    ; 08c94: s_or_b32 exec_lo, exec_lo, s6
    dd 0xbf870009    ; 08c98: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8c7e057e    ; 08c9c: s_or_b32 exec_lo, exec_lo, s5
    dd 0xbf8700c9    ; 08ca0: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_3) | instid1(VALU_DEP_1)
    dd 0x8c7e037e    ; 08ca4: s_or_b32 exec_lo, exec_lo, s3
    dd 0x300a6682    ; 08ca8: v_lshlrev_b32_e32 v5, 2, v51
    dd 0x8b6a467e    ; 08cac: s_and_b32 vcc_lo, exec_lo, s70
    dd 0xbfc60000    ; 08cb0: s_wait_dscnt 0x0
    dd 0xd6350003, 0x04151903    ; 08cb4: v_mad_u32 v3, v3, 12, v5
    dd 0xbf880f9f    ; 08cbc: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d86200, 0x03000003    ; 08cc0: ds_load_b32 v3, v3 offset:25088
    dd 0xbfc60000    ; 08cc8: s_wait_dscnt 0x0
    dd 0xd6100001, 0x04050103    ; 08ccc: v_bfe_u32 v1, v3, 0, v1
    dd 0xbf870001    ; 08cd4: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd71e0001, 0x02020901    ; 08cd8: v_bcnt_u32_b32 v1, v1, v4
    dd 0xbfa30007    ; 08ce0: s_cbranch_vccz 7
    dd 0xbf88ff87    ; 08ce4: s_wait_alu depctr_vm_vsrc(1)
    dd 0x4a0404ff, 0x00011f00    ; 08ce8: v_add_nc_u32_e32 v2, 0x11f00, v2
    dd 0xbf880f9f    ; 08cf0: s_wait_alu depctr_va_vdst(0)
    dd 0xd8340000, 0x00000102    ; 08cf4: ds_store_b32 v2, v1
    dd 0xbfa00011    ; 08cfc: s_branch 17
    dd 0xbe850080    ; 08d00: s_mov_b32 s5, 0
    dd 0x96063d21    ; 08d04: s_mul_i32 s6, s33, s61
    dd 0x84888204    ; 08d08: s_lshl_b64 s[8:9], s[4:5], 2
    dd 0xbe8a003e    ; 08d0c: s_mov_b32 s10, s62
    dd 0xa9880832    ; 08d10: s_add_nc_u64 s[8:9], s[50:51], s[8:9]
    dd 0xbe870005    ; 08d14: s_mov_b32 s7, s5
    dd 0xbe8b0005    ; 08d18: s_mov_b32 s11, s5
    dd 0x84868206    ; 08d1c: s_lshl_b64 s[6:7], s[6:7], 2
    dd 0xaa8a0a22    ; 08d20: s_mul_u64 s[10:11], s[34:35], s[10:11]
    dd 0xa9860608    ; 08d24: s_add_nc_u64 s[6:7], s[8:9], s[6:7]
    dd 0x8488820a    ; 08d28: s_lshl_b64 s[8:9], s[10:11], 2
    dd 0xbf870009    ; 08d2c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xa9860806    ; 08d30: s_add_nc_u64 s[6:7], s[6:7], s[8:9]
    dd 0xbf880f9f    ; 08d34: s_wait_alu depctr_va_vdst(0)
    dd 0xee068006, 0x00890000, 0x00000000    ; 08d38: global_store_b32 v0, v1, s[6:7] scale_offset scope:SCOPE_DEV
    dd 0xbfc50000    ; 08d44: s_wait_xcnt 0x0
    dd 0x8c7e027e    ; 08d48: s_or_b32 exec_lo, exec_lo, s2
    dd 0x81028f1a    ; 08d4c: s_add_co_i32 s2, s26, 15
    dd 0xbfc10000    ; 08d50: s_wait_storecnt 0x0
    dd 0xbe804ec1    ; 08d54: s_barrier_signal -1
    dd 0x86039f02    ; 08d58: s_ashr_i32 s3, s2, 31
    dd 0xbf870499    ; 08d5c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x85039c03    ; 08d60: s_lshr_b32 s3, s3, 28
    dd 0x81020302    ; 08d64: s_add_co_i32 s2, s2, s3
    dd 0xbf870009    ; 08d68: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x86028402    ; 08d6c: s_ashr_i32 s2, s2, 4
    dd 0x8b037e46    ; 08d70: s_and_b32 s3, s70, exec_lo
    dd 0xbf94ffff    ; 08d74: s_barrier_wait 0xffff
    dd 0xbfa10787    ; 08d78: s_cbranch_scc0 1927
    dd 0xbf02901a    ; 08d7c: s_cmp_gt_i32 s26, 16
    dd 0x980380c1    ; 08d80: s_cselect_b32 s3, -1, 0
    dd 0xbf870499    ; 08d84: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8b050300    ; 08d88: s_and_b32 s5, s0, s3
    dd 0xbe832005    ; 08d8c: s_and_saveexec_b32 s3, s5
    dd 0xbfa5001f    ; 08d90: s_cbranch_execz 31
    dd 0xbf88ff83    ; 08d94: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e020280    ; 08d98: v_mov_b32_e32 v1, 0
    dd 0x8705c102    ; 08d9c: s_lshl1_add_u32 s5, s2, -1
    dd 0x8106c102    ; 08da0: s_add_co_i32 s6, s2, -1
    dd 0x7e040205    ; 08da4: v_mov_b32_e32 v2, s5
    dd 0xbf880f9f    ; 08da8: s_wait_alu depctr_va_vdst(0)
    dd 0xee0fc034, 0x01180002, 0x00000001    ; 08dac: global_atomic_inc_u32 v2, v1, v2, s[52:53] th:TH_ATOMIC_RETURN scope:SCOPE_DEV
    dd 0xbfc00000    ; 08db8: s_wait_loadcnt 0x0
    dd 0x7c9a0406    ; 08dbc: v_cmp_ne_u32_e32 vcc_lo, s6, v2
    dd 0xbfc50000    ; 08dc0: s_wait_xcnt 0x0
    dd 0x8b7e6a7e    ; 08dc4: s_and_b32 exec_lo, exec_lo, vcc_lo
    dd 0xbfa50011    ; 08dc8: s_cbranch_execz 17
    dd 0xbf88ff83    ; 08dcc: s_wait_alu depctr_vm_vsrc(0)
    dd 0xee050034, 0x00080001, 0x00000001    ; 08dd0: global_load_b32 v1, v1, s[52:53] scope:SCOPE_DEV
    dd 0xbfc00000    ; 08ddc: s_wait_loadcnt 0x0
    dd 0x7c960202    ; 08de0: v_cmp_le_u32_e32 vcc_lo, s2, v1
    dd 0xbfa4000a    ; 08de4: s_cbranch_vccnz 10
    dd 0xbf88ff83    ; 08de8: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e020280    ; 08dec: v_mov_b32_e32 v1, 0
    dd 0xbf830000    ; 08df0: s_sleep 0
    dd 0xbf880f9f    ; 08df4: s_wait_alu depctr_va_vdst(0)
    dd 0xee050034, 0x00080002, 0x00000001    ; 08df8: global_load_b32 v2, v1, s[52:53] scope:SCOPE_DEV
    dd 0xbfc00000    ; 08e04: s_wait_loadcnt 0x0
    dd 0x7c980402    ; 08e08: v_cmp_gt_u32_e32 vcc_lo, s2, v2
    dd 0xbfa4fff8    ; 08e0c: s_cbranch_vccnz 65528
    dd 0x8c7e037e    ; 08e10: s_or_b32 exec_lo, exec_lo, s3
    dd 0xbfc60000    ; 08e14: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 08e18: s_barrier_signal -1
    dd 0xbf94ffff    ; 08e1c: s_barrier_wait 0xffff
    dd 0xbfc10000    ; 08e20: s_wait_storecnt 0x0
    dd 0xee0ac07c, 0x00040000, 0x00000000    ; 08e24: global_inv scope:SCOPE_SE
    dd 0xbfc00000    ; 08e30: s_wait_loadcnt 0x0
    dd 0xbf02901a    ; 08e34: s_cmp_gt_i32 s26, 16
    dd 0x980380c1    ; 08e38: s_cselect_b32 s3, -1, 0
    dd 0xbf870499    ; 08e3c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8b030346    ; 08e40: s_and_b32 s3, s70, s3
    dd 0x8b050300    ; 08e44: s_and_b32 s5, s0, s3
    dd 0xbf870009    ; 08e48: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe832005    ; 08e4c: s_and_saveexec_b32 s3, s5
    dd 0xbfa50009    ; 08e50: s_cbranch_execz 9
    dd 0xbf88ff83    ; 08e54: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e020280    ; 08e58: v_mov_b32_e32 v1, 0
    dd 0x8702c102    ; 08e5c: s_lshl1_add_u32 s2, s2, -1
    dd 0xbf870009    ; 08e60: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x7e040202    ; 08e64: v_mov_b32_e32 v2, s2
    dd 0xbf880f9f    ; 08e68: s_wait_alu depctr_va_vdst(0)
    dd 0xee0fc034, 0x01080000, 0x00000001    ; 08e6c: global_atomic_inc_u32 v1, v2, s[52:53] scope:SCOPE_DEV
    dd 0xbfc50000    ; 08e78: s_wait_xcnt 0x0
    dd 0x8c7e037e    ; 08e7c: s_or_b32 exec_lo, exec_lo, s3
    dd 0x850c843d    ; 08e80: s_lshr_b32 s12, s61, 4
    dd 0x81028721    ; 08e84: s_add_co_i32 s2, s33, 7
    dd 0xbe850080    ; 08e88: s_mov_b32 s5, 0
    dd 0x960d210c    ; 08e8c: s_mul_i32 s13, s12, s33
    dd 0x8b0eff02, 0x000001f8    ; 08e90: s_and_b32 s14, s2, 0x1f8
    dd 0x84888204    ; 08e98: s_lshl_b64 s[8:9], s[4:5], 2
    dd 0x960e0c0e    ; 08e9c: s_mul_i32 s14, s14, s12
    dd 0xa98a0832    ; 08ea0: s_add_nc_u64 s[10:11], s[50:51], s[8:9]
    dd 0xbf08ff0e, 0x00000100    ; 08ea4: s_cmp_gt_u32 s14, 0x100
    dd 0xbfa10222    ; 08eac: s_cbranch_scc0 546
    dd 0xbf08ff0e, 0x00000200    ; 08eb0: s_cmp_gt_u32 s14, 0x200
    dd 0xbfa10221    ; 08eb8: s_cbranch_scc0 545
    dd 0xbe8200c1    ; 08ebc: s_mov_b32 s2, -1
    dd 0xbf08ff0e, 0x00000300    ; 08ec0: s_cmp_gt_u32 s14, 0x300
    dd 0xbfa1009d    ; 08ec8: s_cbranch_scc0 157
    dd 0xbe8f007e    ; 08ecc: s_mov_b32 s15, exec_lo
    dd 0x7d98000e    ; 08ed0: v_cmpx_gt_u32_e32 s14, v0
    dd 0xbfa50098    ; 08ed4: s_cbranch_execz 152
    dd 0xbe82650c    ; 08ed8: s_cvt_f32_u32 s2, s12
    dd 0x81900c80    ; 08edc: s_sub_co_i32 s16, 0, s12
    dd 0x8403850c    ; 08ee0: s_lshl_b32 s3, s12, 5
    dd 0xbf8702d9    ; 08ee4: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_4) | instid1(TRANS32_DEP_1)
    dd 0xd6840002, 0x02010002    ; 08ee8: v_s_rcp_f32 s2, s2
    dd 0x819103ff, 0x00000300    ; 08ef0: s_sub_co_i32 s17, 0x300, s3
    dd 0xbf88ff83    ; 08ef8: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf451082, 0x00000085, 0x06000001    ; 08efc: v_dual_lshlrev_b32 v1, 2, v0 :: v_dual_lshlrev_b32 v6, 5, v0
    dd 0xcf208080, 0x00000100, 0x07000003    ; 08f08: v_dual_mov_b32 v3, 0 :: v_dual_mov_b32 v7, v0
    dd 0xa202ff02, 0x4f7ffffe    ; 08f14: s_mul_f32 s2, s2, 0x4f7ffffe
    dd 0xbf87059b    ; 08f1c: s_delay_alu instid0(SALU_CYCLE_3) | instskip(NEXT) | instid1(SALU_CYCLE_3)
    dd 0xbe826702    ; 08f20: s_cvt_u32_f32 s2, s2
    dd 0x96030210    ; 08f24: s_mul_i32 s3, s16, s2
    dd 0xbf870499    ; 08f28: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x96830302    ; 08f2c: s_mul_hi_u32 s3, s2, s3
    dd 0x81040302    ; 08f30: s_add_co_i32 s4, s2, s3
    dd 0xbf870009    ; 08f34: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xd6fa0004, 0x02000900    ; 08f38: v_mad_nc_u64_u32 v[4:5], v0, s4, 0
    dd 0x84868804    ; 08f40: s_lshl_b64 s[6:7], s[4:5], 8
    dd 0xbf88ff83    ; 08f44: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf8701c1    ; 08f48: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_3)
    dd 0xd635000c, 0x041e0a10    ; 08f4c: v_mad_u32 v12, s16, v5, v7
    dd 0x7e046f05    ; 08f54: v_not_b32_e32 v2, v5
    dd 0x7c980e0d    ; 08f58: v_cmp_gt_u32_e32 vcc_lo, s13, v7
    dd 0x4a140a81    ; 08f5c: v_add_nc_u32_e32 v10, 1, v5
    dd 0xd635000d, 0x041e040c    ; 08f60: v_mad_u32 v13, s12, v2, v7
    dd 0xca600280, 0x02060eff, 0x00000100    ; 08f68: v_dual_cndmask_b32 v2, 0, v1 :: v_dual_add_nc_u32 v7, 0x100, v7
    dd 0x4a0202ff, 0x00000400    ; 08f74: v_add_nc_u32_e32 v1, 0x400, v1
    dd 0xd44b0002, 0x0202180c    ; 08f7c: v_cmp_le_u32_e64 s2, s12, v12
    dd 0xbf870213    ; 08f84: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd6520008, 0x00290502    ; 08f88: v_lshl_add_u64 v[8:9], v[2:3], 2, s[10:11]
    dd 0xd44b0003, 0x02020e0e    ; 08f90: v_cmp_le_u32_e64 s3, s14, v7
    dd 0xbf870003    ; 08f98: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd5010002, 0x000a1505    ; 08f9c: v_cndmask_b32_e64 v2, v5, v10, s2
    dd 0x50080806    ; 08fa4: v_add_nc_u64_e32 v[4:5], s[6:7], v[4:5]
    dd 0xbf880f9f    ; 08fa8: s_wait_alu depctr_va_vdst(0)
    dd 0xee05c07c, 0x00000008, 0x00000008    ; 08fac: global_load_b128 v[8:11], v[8:9], off
    dd 0xd501000c, 0x000a1b0c    ; 08fb8: v_cndmask_b32_e64 v12, v12, v13, s2
    dd 0x8c050503    ; 08fc0: s_or_b32 s5, s3, s5
    dd 0x4a1a0481    ; 08fc4: v_add_nc_u32_e32 v13, 1, v2
    dd 0xbf870092    ; 08fc8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd44b0002, 0x0202180c    ; 08fcc: v_cmp_le_u32_e64 s2, s12, v12
    dd 0xd5010002, 0x000a1b02    ; 08fd4: v_cndmask_b32_e64 v2, v2, v13, s2
    dd 0xbf870001    ; 08fdc: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd6350002, 0x041a0411    ; 08fe0: v_mad_u32 v2, s17, v2, v6
    dd 0xbe8200ff, 0x00002000    ; 08fe8: s_mov_b32 s2, 0x2000
    dd 0xbfc00000    ; 08ff0: s_wait_loadcnt 0x0
    dd 0xbfc50000    ; 08ff4: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 08ff8: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf409002, 0x00060080, 0x086a0806    ; 08ffc: v_dual_add_nc_u32 v6, s2, v6 :: v_dual_cndmask_b32 v8, 0, v8, vcc_lo
    dd 0xca521280, 0x090a1480    ; 09008: v_dual_cndmask_b32 v9, 0, v9 :: v_dual_cndmask_b32 v10, 0, v10
    dd 0xbf870002    ; 09010: s_delay_alu instid0(VALU_DEP_2)
    dd 0xca6a1680, 0x0b0c1088    ; 09014: v_dual_cndmask_b32 v11, 0, v11 :: v_dual_lshrrev_b32 v12, 8, v8
    dd 0xcf455088, 0x00080090, 0x0f00080d    ; 0901c: v_dual_lshlrev_b32 v13, 8, v8 :: v_dual_lshrrev_b32 v15, 16, v8
    dd 0xbe8200ff, 0x000000ff    ; 09028: s_mov_b32 s2, 0xff
    dd 0xbf870483    ; 09030: s_delay_alu instid0(VALU_DEP_3) | instid1(SALU_CYCLE_1)
    dd 0xcf552088, 0x00090002, 0x0840080e    ; 09034: v_dual_lshrrev_b32 v14, 8, v9 :: v_dual_bitop2_b32 v8, s2, v8 bitop3:0x40
    dd 0xcf455088, 0x00090090, 0x11000910    ; 09040: v_dual_lshlrev_b32 v16, 8, v9 :: v_dual_lshrrev_b32 v17, 16, v9
    dd 0xbe8200ff, 0x000000ff    ; 0904c: s_mov_b32 s2, 0xff
    dd 0xbf8704b9    ; 09054: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf552088, 0x000a0002, 0x09400912    ; 09058: v_dual_lshrrev_b32 v18, 8, v10 :: v_dual_bitop2_b32 v9, s2, v9 bitop3:0x40
    dd 0xcf455088, 0x000a0090, 0x14000a13    ; 09064: v_dual_lshlrev_b32 v19, 8, v10 :: v_dual_lshrrev_b32 v20, 16, v10
    dd 0xbe8200ff, 0x000000ff    ; 09070: s_mov_b32 s2, 0xff
    dd 0xcf552088, 0x000b0002, 0x15400a16    ; 09078: v_dual_lshrrev_b32 v22, 8, v11 :: v_dual_bitop2_b32 v21, s2, v10 bitop3:0x40
    dd 0xcf455088, 0x000b0090, 0x18000b17    ; 09084: v_dual_lshlrev_b32 v23, 8, v11 :: v_dual_lshrrev_b32 v24, 16, v11
    dd 0x361616ff, 0x000000ff    ; 09090: v_and_b32_e32 v11, 0xff, v11
    dd 0x363218ff, 0x00ff0000    ; 09098: v_and_b32_e32 v25, 0xff0000, v12
    dd 0xd6570008, 0x0421ff0d, 0x00ff0000    ; 090a0: v_and_or_b32 v8, v13, 0xff0000, v8
    dd 0x361a1cff, 0x00ff0000    ; 090ac: v_and_b32_e32 v13, 0xff0000, v14
    dd 0xd657000a, 0x0425ff10, 0x00ff0000    ; 090b4: v_and_or_b32 v10, v16, 0xff0000, v9
    dd 0x362024ff, 0x00ff0000    ; 090c0: v_and_b32_e32 v16, 0xff0000, v18
    dd 0xd657000c, 0x0455ff13, 0x00ff0000    ; 090c8: v_and_or_b32 v12, v19, 0xff0000, v21
    dd 0x36242cff, 0x00ff0000    ; 090d4: v_and_b32_e32 v18, 0xff0000, v22
    dd 0xd657000e, 0x042dff17, 0x00ff0000    ; 090dc: v_and_or_b32 v14, v23, 0xff0000, v11
    dd 0xd6570009, 0x0465ff0f, 0x000000ff    ; 090e8: v_and_or_b32 v9, v15, 0xff, v25
    dd 0xd657000b, 0x0435ff11, 0x000000ff    ; 090f4: v_and_or_b32 v11, v17, 0xff, v13
    dd 0xd657000d, 0x0441ff14, 0x000000ff    ; 09100: v_and_or_b32 v13, v20, 0xff, v16
    dd 0xd657000f, 0x0449ff18, 0x000000ff    ; 0910c: v_and_or_b32 v15, v24, 0xff, v18
    dd 0xbf882f9f    ; 09118: s_wait_alu depctr_va_vdst(2)
    dd 0xdb7c7400, 0x00000802    ; 0911c: ds_store_b128 v2, v[8:11] offset:29696
    dd 0xbf880f9f    ; 09124: s_wait_alu depctr_va_vdst(0)
    dd 0xdb7c7410, 0x00000c02    ; 09128: ds_store_b128 v2, v[12:15] offset:29712
    dd 0x917e057e    ; 09130: s_and_not1_b32 exec_lo, exec_lo, s5
    dd 0xbfa6ff83    ; 09134: s_cbranch_execnz 65411
    dd 0x8c7e0f7e    ; 09138: s_or_b32 exec_lo, exec_lo, s15
    dd 0xbe820080    ; 0913c: s_mov_b32 s2, 0
    dd 0xbe860080    ; 09140: s_mov_b32 s6, 0
    dd 0x8b027e02    ; 09144: s_and_b32 s2, s2, exec_lo
    dd 0xbfa1017f    ; 09148: s_cbranch_scc0 383
    dd 0xbf88ff83    ; 0914c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x380200ff, 0x00000100    ; 09150: v_or_b32_e32 v1, 0x100, v0
    dd 0x380e00ff, 0x00000200    ; 09158: v_or_b32_e32 v7, 0x200, v0
    dd 0xd44c0002, 0x0202000d    ; 09160: v_cmp_gt_u32_e64 s2, s13, v0
    dd 0x30040082    ; 09168: v_lshlrev_b32_e32 v2, 2, v0
    dd 0xbe850080    ; 0916c: s_mov_b32 s5, 0
    dd 0xd44c0003, 0x0202020e    ; 09170: v_cmp_gt_u32_e64 s3, s14, v1
    dd 0x7c980e0d    ; 09178: v_cmp_gt_u32_e32 vcc_lo, s13, v7
    dd 0xbf8700b3    ; 0917c: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(VALU_DEP_1)
    dd 0xcf449082, 0x00070080, 0x02020203    ; 09180: v_dual_lshlrev_b32 v3, 2, v7 :: v_dual_cndmask_b32 v2, 0, v2, s2
    dd 0xbe84650c    ; 0918c: s_cvt_f32_u32 s4, s12
    dd 0x81870c80    ; 09190: s_sub_co_i32 s7, 0, s12
    dd 0x02060680    ; 09194: v_cndmask_b32_e32 v3, 0, v3, vcc_lo
    dd 0xbf870099    ; 09198: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6840004, 0x02010004    ; 0919c: v_s_rcp_f32 s4, s4
    dd 0xcf451082, 0x00020082, 0x03000302    ; 091a4: v_dual_lshlrev_b32 v2, 2, v2 :: v_dual_lshlrev_b32 v3, 2, v3
    dd 0xbf880f9f    ; 091b0: s_wait_alu depctr_va_vdst(0)
    dd 0xee05c00a, 0x00000008, 0x00000002    ; 091b4: global_load_b128 v[8:11], v2, s[10:11]
    dd 0xa204ff04, 0x4f7ffffe    ; 091c0: s_mul_f32 s4, s4, 0x4f7ffffe
    dd 0xbf88ff83    ; 091c8: s_wait_alu depctr_vm_vsrc(0)
    dd 0xee05c00a, 0x00000002, 0x00000003    ; 091cc: global_load_b128 v[2:5], v3, s[10:11]
    dd 0xbe846704    ; 091d8: s_cvt_u32_f32 s4, s4
    dd 0xbf87049b    ; 091dc: s_delay_alu instid0(SALU_CYCLE_3) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x96070407    ; 091e0: s_mul_i32 s7, s7, s4
    dd 0x96870704    ; 091e4: s_mul_hi_u32 s7, s4, s7
    dd 0xbf870499    ; 091e8: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x81070704    ; 091ec: s_add_co_i32 s7, s4, s7
    dd 0xd72d0006, 0x02000f00    ; 091f0: v_mul_hi_u32 v6, v0, s7
    dd 0xbf870091    ; 091f8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd72c000c, 0x02001906    ; 091fc: v_mul_lo_u32 v12, v6, s12
    dd 0xcf414081, 0x00060100, 0x0c000c0d    ; 09204: v_dual_add_nc_u32 v13, 1, v6 :: v_dual_sub_nc_u32 v12, v0, v12
    dd 0xbf8700a1    ; 09210: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd44b0004, 0x0202180c    ; 09214: v_cmp_le_u32_e64 s4, s12, v12
    dd 0x4e1c180c    ; 0921c: v_subrev_nc_u32_e32 v14, s12, v12
    dd 0xcf249106, 0x040d010c, 0x0c040e06    ; 09220: v_dual_cndmask_b32 v6, v6, v13, s4 :: v_dual_cndmask_b32 v12, v12, v14, s4
    dd 0xbf870111    ; 0922c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x4a1a0c81    ; 09230: v_add_nc_u32_e32 v13, 1, v6
    dd 0xd44b0004, 0x0202180c    ; 09234: v_cmp_le_u32_e64 s4, s12, v12
    dd 0xbf870091    ; 0923c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010006, 0x00121b06    ; 09240: v_cndmask_b32_e64 v6, v6, v13, s4
    dd 0xd72c000c, 0x02001906    ; 09248: v_mul_lo_u32 v12, v6, s12
    dd 0xbf870091    ; 09250: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4c181900    ; 09254: v_sub_nc_u32_e32 v12, v0, v12
    dd 0x30181885    ; 09258: v_lshlrev_b32_e32 v12, 5, v12
    dd 0xbf870141    ; 0925c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_2)
    dd 0xd60b0006, 0x0431ff06, 0x00000300    ; 09260: v_mad_u32_u24 v6, v6, 0x300, v12
    dd 0xbfc00001    ; 0926c: s_wait_loadcnt 0x1
    dd 0xcf249080, 0x02080080, 0x09020908    ; 09270: v_dual_cndmask_b32 v8, 0, v8, s2 :: v_dual_cndmask_b32 v9, 0, v9, s2
    dd 0xcf249080, 0x020a0080, 0x0b020b0a    ; 0927c: v_dual_cndmask_b32 v10, 0, v10, s2 :: v_dual_cndmask_b32 v11, 0, v11, s2
    dd 0xcf551088, 0x00080088, 0x0d00080c    ; 09288: v_dual_lshrrev_b32 v12, 8, v8 :: v_dual_lshlrev_b32 v13, 8, v8
    dd 0xbe8200ff, 0x000000ff    ; 09294: s_mov_b32 s2, 0xff
    dd 0xbf8704b9    ; 0929c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf552090, 0x00080002, 0x0840080f    ; 092a0: v_dual_lshrrev_b32 v15, 16, v8 :: v_dual_bitop2_b32 v8, s2, v8 bitop3:0x40
    dd 0xcf551088, 0x00090088, 0x1000090e    ; 092ac: v_dual_lshrrev_b32 v14, 8, v9 :: v_dual_lshlrev_b32 v16, 8, v9
    dd 0xbe8200ff, 0x000000ff    ; 092b8: s_mov_b32 s2, 0xff
    dd 0xcf552090, 0x00090002, 0x09400911    ; 092c0: v_dual_lshrrev_b32 v17, 16, v9 :: v_dual_bitop2_b32 v9, s2, v9 bitop3:0x40
    dd 0xcf551088, 0x000a0088, 0x13000a12    ; 092cc: v_dual_lshrrev_b32 v18, 8, v10 :: v_dual_lshlrev_b32 v19, 8, v10
    dd 0xbe8200ff, 0x000000ff    ; 092d8: s_mov_b32 s2, 0xff
    dd 0xbf8704b9    ; 092e0: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf552090, 0x000a0002, 0x15400a14    ; 092e4: v_dual_lshrrev_b32 v20, 16, v10 :: v_dual_bitop2_b32 v21, s2, v10 bitop3:0x40
    dd 0xcf551088, 0x000b0088, 0x17000b16    ; 092f0: v_dual_lshrrev_b32 v22, 8, v11 :: v_dual_lshlrev_b32 v23, 8, v11
    dd 0xbe8200ff, 0x000000ff    ; 092fc: s_mov_b32 s2, 0xff
    dd 0xcf552090, 0x000b0002, 0x0b400b18    ; 09304: v_dual_lshrrev_b32 v24, 16, v11 :: v_dual_bitop2_b32 v11, s2, v11 bitop3:0x40
    dd 0x363218ff, 0x00ff0000    ; 09310: v_and_b32_e32 v25, 0xff0000, v12
    dd 0xd6570008, 0x0421ff0d, 0x00ff0000    ; 09318: v_and_or_b32 v8, v13, 0xff0000, v8
    dd 0x361a1cff, 0x00ff0000    ; 09324: v_and_b32_e32 v13, 0xff0000, v14
    dd 0xd657000a, 0x0425ff10, 0x00ff0000    ; 0932c: v_and_or_b32 v10, v16, 0xff0000, v9
    dd 0x362024ff, 0x00ff0000    ; 09338: v_and_b32_e32 v16, 0xff0000, v18
    dd 0xd657000c, 0x0455ff13, 0x00ff0000    ; 09340: v_and_or_b32 v12, v19, 0xff0000, v21
    dd 0x36242cff, 0x00ff0000    ; 0934c: v_and_b32_e32 v18, 0xff0000, v22
    dd 0xd657000e, 0x042dff17, 0x00ff0000    ; 09354: v_and_or_b32 v14, v23, 0xff0000, v11
    dd 0xd6570009, 0x0465ff0f, 0x000000ff    ; 09360: v_and_or_b32 v9, v15, 0xff, v25
    dd 0xd657000b, 0x0435ff11, 0x000000ff    ; 0936c: v_and_or_b32 v11, v17, 0xff, v13
    dd 0xd657000d, 0x0441ff14, 0x000000ff    ; 09378: v_and_or_b32 v13, v20, 0xff, v16
    dd 0xd657000f, 0x0449ff18, 0x000000ff    ; 09384: v_and_or_b32 v15, v24, 0xff, v18
    dd 0xbf882f9f    ; 09390: s_wait_alu depctr_va_vdst(2)
    dd 0xdb7c7400, 0x00000806    ; 09394: ds_store_b128 v6, v[8:11] offset:29696
    dd 0xbf880f9f    ; 0939c: s_wait_alu depctr_va_vdst(0)
    dd 0xdb7c7410, 0x00000c06    ; 093a0: ds_store_b128 v6, v[12:15] offset:29712
    dd 0xbfc50000    ; 093a8: s_wait_xcnt 0x0
    dd 0xbe842003    ; 093ac: s_and_saveexec_b32 s4, s3
    dd 0xbfa5007c    ; 093b0: s_cbranch_execz 124
    dd 0xbf88ff83    ; 093b4: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd72d0006, 0x02000f01    ; 093b8: v_mul_hi_u32 v6, v1, s7
    dd 0xd44c0002, 0x0202020d    ; 093c0: v_cmp_gt_u32_e64 s2, s13, v1
    dd 0x30100282    ; 093c8: v_lshlrev_b32_e32 v8, 2, v1
    dd 0xbf870211    ; 093cc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd5010008, 0x000a1080    ; 093d0: v_cndmask_b32_e64 v8, 0, v8, s2
    dd 0xd72c0009, 0x02001906    ; 093d8: v_mul_lo_u32 v9, v6, s12
    dd 0xbf870112    ; 093e0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcf411081, 0x00060082, 0x0800080c    ; 093e4: v_dual_add_nc_u32 v12, 1, v6 :: v_dual_lshlrev_b32 v8, 2, v8
    dd 0x4c1a1301    ; 093f0: v_sub_nc_u32_e32 v13, v1, v9
    dd 0xbf880f9f    ; 093f4: s_wait_alu depctr_va_vdst(0)
    dd 0xee05c00a, 0x00000008, 0x00000008    ; 093f8: global_load_b128 v[8:11], v8, s[10:11]
    dd 0xd44b0003, 0x02021a0c    ; 09404: v_cmp_le_u32_e64 s3, s12, v13
    dd 0x4e1c1a0c    ; 0940c: v_subrev_nc_u32_e32 v14, s12, v13
    dd 0xbf870091    ; 09410: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf249106, 0x030c010d, 0x0c030e06    ; 09414: v_dual_cndmask_b32 v6, v6, v12, s3 :: v_dual_cndmask_b32 v12, v13, v14, s3
    dd 0x4a1a0c81    ; 09420: v_add_nc_u32_e32 v13, 1, v6
    dd 0xbf870092    ; 09424: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd44b0003, 0x0202180c    ; 09428: v_cmp_le_u32_e64 s3, s12, v12
    dd 0xd5010006, 0x000e1b06    ; 09430: v_cndmask_b32_e64 v6, v6, v13, s3
    dd 0xbf870091    ; 09438: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd72c000c, 0x02001906    ; 0943c: v_mul_lo_u32 v12, v6, s12
    dd 0x4c021901    ; 09444: v_sub_nc_u32_e32 v1, v1, v12
    dd 0xbf870091    ; 09448: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x30020285    ; 0944c: v_lshlrev_b32_e32 v1, 5, v1
    dd 0xd60b0001, 0x0405ff06, 0x00000300    ; 09450: v_mad_u32_u24 v1, v6, 0x300, v1
    dd 0xbfc00000    ; 0945c: s_wait_loadcnt 0x0
    dd 0xbfc50000    ; 09460: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 09464: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf249080, 0x02080080, 0x08020906    ; 09468: v_dual_cndmask_b32 v6, 0, v8, s2 :: v_dual_cndmask_b32 v8, 0, v9, s2
    dd 0xcf249080, 0x020a0080, 0x0a020b09    ; 09474: v_dual_cndmask_b32 v9, 0, v10, s2 :: v_dual_cndmask_b32 v10, 0, v11, s2
    dd 0xbf8704a2    ; 09480: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf551088, 0x00060088, 0x0c00060b    ; 09484: v_dual_lshrrev_b32 v11, 8, v6 :: v_dual_lshlrev_b32 v12, 8, v6
    dd 0xbe8200ff, 0x000000ff    ; 09490: s_mov_b32 s2, 0xff
    dd 0xcf552090, 0x00060002, 0x0640060d    ; 09498: v_dual_lshrrev_b32 v13, 16, v6 :: v_dual_bitop2_b32 v6, s2, v6 bitop3:0x40
    dd 0xcf551088, 0x00080088, 0x0f00080e    ; 094a4: v_dual_lshrrev_b32 v14, 8, v8 :: v_dual_lshlrev_b32 v15, 8, v8
    dd 0xbe8200ff, 0x000000ff    ; 094b0: s_mov_b32 s2, 0xff
    dd 0xbf8704b9    ; 094b8: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf552090, 0x00080002, 0x11400810    ; 094bc: v_dual_lshrrev_b32 v16, 16, v8 :: v_dual_bitop2_b32 v17, s2, v8 bitop3:0x40
    dd 0xcf551088, 0x00090088, 0x13000912    ; 094c8: v_dual_lshrrev_b32 v18, 8, v9 :: v_dual_lshlrev_b32 v19, 8, v9
    dd 0xbe8200ff, 0x000000ff    ; 094d4: s_mov_b32 s2, 0xff
    dd 0xcf552090, 0x00090002, 0x09400914    ; 094dc: v_dual_lshrrev_b32 v20, 16, v9 :: v_dual_bitop2_b32 v9, s2, v9 bitop3:0x40
    dd 0xcf551088, 0x000a0088, 0x16000a15    ; 094e8: v_dual_lshrrev_b32 v21, 8, v10 :: v_dual_lshlrev_b32 v22, 8, v10
    dd 0xbe8200ff, 0x000000ff    ; 094f4: s_mov_b32 s2, 0xff
    dd 0xbf870009    ; 094fc: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf552090, 0x000a0002, 0x18400a17    ; 09500: v_dual_lshrrev_b32 v23, 16, v10 :: v_dual_bitop2_b32 v24, s2, v10 bitop3:0x40
    dd 0x361616ff, 0x00ff0000    ; 0950c: v_and_b32_e32 v11, 0xff0000, v11
    dd 0xd6570008, 0x0419ff0c, 0x00ff0000    ; 09514: v_and_or_b32 v8, v12, 0xff0000, v6
    dd 0x360c1cff, 0x00ff0000    ; 09520: v_and_b32_e32 v6, 0xff0000, v14
    dd 0xd657000a, 0x0445ff0f, 0x00ff0000    ; 09528: v_and_or_b32 v10, v15, 0xff0000, v17
    dd 0x361e24ff, 0x00ff0000    ; 09534: v_and_b32_e32 v15, 0xff0000, v18
    dd 0xd657000c, 0x0425ff13, 0x00ff0000    ; 0953c: v_and_or_b32 v12, v19, 0xff0000, v9
    dd 0x36222aff, 0x00ff0000    ; 09548: v_and_b32_e32 v17, 0xff0000, v21
    dd 0xd657000e, 0x0461ff16, 0x00ff0000    ; 09550: v_and_or_b32 v14, v22, 0xff0000, v24
    dd 0xd6570009, 0x042dff0d, 0x000000ff    ; 0955c: v_and_or_b32 v9, v13, 0xff, v11
    dd 0xd657000b, 0x0419ff10, 0x000000ff    ; 09568: v_and_or_b32 v11, v16, 0xff, v6
    dd 0xd657000d, 0x043dff14, 0x000000ff    ; 09574: v_and_or_b32 v13, v20, 0xff, v15
    dd 0xd657000f, 0x0445ff17, 0x000000ff    ; 09580: v_and_or_b32 v15, v23, 0xff, v17
    dd 0xbf882f9f    ; 0958c: s_wait_alu depctr_va_vdst(2)
    dd 0xdb7c7400, 0x00000801    ; 09590: ds_store_b128 v1, v[8:11] offset:29696
    dd 0xbf880f9f    ; 09598: s_wait_alu depctr_va_vdst(0)
    dd 0xdb7c7410, 0x00000c01    ; 0959c: ds_store_b128 v1, v[12:15] offset:29712
    dd 0x8c7e047e    ; 095a4: s_or_b32 exec_lo, exec_lo, s4
    dd 0xd44c0002, 0x02020e0e    ; 095a8: v_cmp_gt_u32_e64 s2, s14, v7
    dd 0xbe832002    ; 095b0: s_and_saveexec_b32 s3, s2
    dd 0xbf870009    ; 095b4: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8d02037e    ; 095b8: s_xor_b32 s2, exec_lo, s3
    dd 0xbfa5005c    ; 095bc: s_cbranch_execz 92
    dd 0xbe85007e    ; 095c0: s_mov_b32 s5, exec_lo
    dd 0xbf88ff83    ; 095c4: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd72d0006, 0x02000f07    ; 095c8: v_mul_hi_u32 v6, v7, s7
    dd 0xbfc00000    ; 095d0: s_wait_loadcnt 0x0
    dd 0xca520480, 0x02020680    ; 095d4: v_dual_cndmask_b32 v2, 0, v2 :: v_dual_cndmask_b32 v3, 0, v3
    dd 0xca520880, 0x04000a80    ; 095dc: v_dual_cndmask_b32 v4, 0, v4 :: v_dual_cndmask_b32 v1, 0, v5
    dd 0xbf870212    ; 095e4: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xcf551088, 0x00020088, 0x08000205    ; 095e8: v_dual_lshrrev_b32 v5, 8, v2 :: v_dual_lshlrev_b32 v8, 8, v2
    dd 0xd72c0009, 0x02001906    ; 095f4: v_mul_lo_u32 v9, v6, s12
    dd 0xbe8300ff, 0x000000ff    ; 095fc: s_mov_b32 s3, 0xff
    dd 0xbf8704b9    ; 09604: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf552090, 0x00020003, 0x0240020a    ; 09608: v_dual_lshrrev_b32 v10, 16, v2 :: v_dual_bitop2_b32 v2, s3, v2 bitop3:0x40
    dd 0xcf551088, 0x00030088, 0x0c00030b    ; 09614: v_dual_lshrrev_b32 v11, 8, v3 :: v_dual_lshlrev_b32 v12, 8, v3
    dd 0xbe8300ff, 0x000000ff    ; 09620: s_mov_b32 s3, 0xff
    dd 0xcf552090, 0x00030003, 0x0340030d    ; 09628: v_dual_lshrrev_b32 v13, 16, v3 :: v_dual_bitop2_b32 v3, s3, v3 bitop3:0x40
    dd 0xcf551088, 0x00040088, 0x0f00040e    ; 09634: v_dual_lshrrev_b32 v14, 8, v4 :: v_dual_lshlrev_b32 v15, 8, v4
    dd 0xbe8300ff, 0x000000ff    ; 09640: s_mov_b32 s3, 0xff
    dd 0xbf8704a9    ; 09648: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf552090, 0x00040003, 0x11400410    ; 0964c: v_dual_lshrrev_b32 v16, 16, v4 :: v_dual_bitop2_b32 v17, s3, v4 bitop3:0x40
    dd 0xbe8300ff, 0x00ff0000    ; 09658: s_mov_b32 s3, 0xff0000
    dd 0xcf412081, 0x00060003, 0x05400512    ; 09660: v_dual_add_nc_u32 v18, 1, v6 :: v_dual_bitop2_b32 v5, s3, v5 bitop3:0x40
    dd 0xd6570002, 0x0409ff08, 0x00ff0000    ; 0966c: v_and_or_b32 v2, v8, 0xff0000, v2
    dd 0x361616ff, 0x00ff0000    ; 09678: v_and_b32_e32 v11, 0xff0000, v11
    dd 0xd6570004, 0x040dff0c, 0x00ff0000    ; 09680: v_and_or_b32 v4, v12, 0xff0000, v3
    dd 0x36181cff, 0x00ff0000    ; 0968c: v_and_b32_e32 v12, 0xff0000, v14
    dd 0xd6570008, 0x0445ff0f, 0x00ff0000    ; 09694: v_and_or_b32 v8, v15, 0xff0000, v17
    dd 0xd6570003, 0x0415ff0a, 0x000000ff    ; 096a0: v_and_or_b32 v3, v10, 0xff, v5
    dd 0xd6570005, 0x042dff0d, 0x000000ff    ; 096ac: v_and_or_b32 v5, v13, 0xff, v11
    dd 0x4c141307    ; 096b8: v_sub_nc_u32_e32 v10, v7, v9
    dd 0xd6570009, 0x0431ff10, 0x000000ff    ; 096bc: v_and_or_b32 v9, v16, 0xff, v12
    dd 0xbf8700b2    ; 096c8: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(VALU_DEP_1)
    dd 0x7c96140c    ; 096cc: v_cmp_le_u32_e32 vcc_lo, s12, v10
    dd 0x4e16140c    ; 096d0: v_subrev_nc_u32_e32 v11, s12, v10
    dd 0x020c2506    ; 096d4: v_cndmask_b32_e32 v6, v6, v18, vcc_lo
    dd 0xca60170a, 0x0a0a0c81    ; 096d8: v_dual_cndmask_b32 v10, v10, v11 :: v_dual_add_nc_u32 v11, 1, v6
    dd 0xbf870111    ; 096e0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x7c96140c    ; 096e4: v_cmp_le_u32_e32 vcc_lo, s12, v10
    dd 0x020c1706    ; 096e8: v_cndmask_b32_e32 v6, v6, v11, vcc_lo
    dd 0xbf870091    ; 096ec: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd72c000a, 0x02001906    ; 096f0: v_mul_lo_u32 v10, v6, s12
    dd 0x4c0e1507    ; 096f8: v_sub_nc_u32_e32 v7, v7, v10
    dd 0xbf870091    ; 096fc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x300e0e85    ; 09700: v_lshlrev_b32_e32 v7, 5, v7
    dd 0xd60b0006, 0x041dff06, 0x00000300    ; 09704: v_mad_u32_u24 v6, v6, 0x300, v7
    dd 0xbf880f9f    ; 09710: s_wait_alu depctr_va_vdst(0)
    dd 0xdb7c7400, 0x00000206    ; 09714: ds_store_b128 v6, v[2:5] offset:29696
    dd 0xd9347410, 0x00000806    ; 0971c: ds_store_b64 v6, v[8:9] offset:29712
    dd 0xbf88ff83    ; 09724: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a0c0cff, 0x00007400    ; 09728: v_add_nc_u32_e32 v6, 0x7400, v6
    dd 0x8c7e027e    ; 09730: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbfa00005    ; 09734: s_branch 5
    dd 0xbe8200c1    ; 09738: s_mov_b32 s2, -1
    dd 0xbfa00109    ; 0973c: s_branch 265
    dd 0xbe8600c1    ; 09740: s_mov_b32 s6, -1
    dd 0xbfa00001    ; 09744: s_branch 1
    dd 0xbe850080    ; 09748: s_mov_b32 s5, 0
    dd 0x8b6a067e    ; 0974c: s_and_b32 vcc_lo, exec_lo, s6
    dd 0xbfa30103    ; 09750: s_cbranch_vccz 259
    dd 0xbfc00000    ; 09754: s_wait_loadcnt 0x0
    dd 0xbf88ff83    ; 09758: s_wait_alu depctr_vm_vsrc(0)
    dd 0x380400ff, 0x00000100    ; 0975c: v_or_b32_e32 v2, 0x100, v0
    dd 0x7c98000d    ; 09764: v_cmp_gt_u32_e32 vcc_lo, s13, v0
    dd 0x30060082    ; 09768: v_lshlrev_b32_e32 v3, 2, v0
    dd 0xbe86650c    ; 0976c: s_cvt_f32_u32 s6, s12
    dd 0x81840c80    ; 09770: s_sub_co_i32 s4, 0, s12
    dd 0xd44c0002, 0x0202040e    ; 09774: v_cmp_gt_u32_e64 s2, s14, v2
    dd 0xbf8700a9    ; 0977c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd6840003, 0x02010006    ; 09780: v_s_rcp_f32 s3, s6
    dd 0x02060680    ; 09788: v_cndmask_b32_e32 v3, 0, v3, vcc_lo
    dd 0x30060682    ; 0978c: v_lshlrev_b32_e32 v3, 2, v3
    dd 0xbf8705c5    ; 09790: s_delay_alu instid0(TRANS32_DEP_1) | instskip(SKIP_3) | instid1(SALU_CYCLE_3)
    dd 0xa203ff03, 0x4f7ffffe    ; 09794: s_mul_f32 s3, s3, 0x4f7ffffe
    dd 0xbf880f9f    ; 0979c: s_wait_alu depctr_va_vdst(0)
    dd 0xee05c00a, 0x00000008, 0x00000003    ; 097a0: global_load_b128 v[8:11], v3, s[10:11]
    dd 0xbe836703    ; 097ac: s_cvt_u32_f32 s3, s3
    dd 0x96070304    ; 097b0: s_mul_i32 s7, s4, s3
    dd 0xbf870499    ; 097b4: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x96870703    ; 097b8: s_mul_hi_u32 s7, s3, s7
    dd 0x81030703    ; 097bc: s_add_co_i32 s3, s3, s7
    dd 0xbfc50000    ; 097c0: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 097c4: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd72d0003, 0x02000700    ; 097c8: v_mul_hi_u32 v3, v0, s3
    dd 0xbf870091    ; 097d0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd72c0004, 0x02001903    ; 097d4: v_mul_lo_u32 v4, v3, s12
    dd 0xcf414081, 0x00030100, 0x04000405    ; 097dc: v_dual_add_nc_u32 v5, 1, v3 :: v_dual_sub_nc_u32 v4, v0, v4
    dd 0xbf8700a1    ; 097e8: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd44b0003, 0x0202080c    ; 097ec: v_cmp_le_u32_e64 s3, s12, v4
    dd 0x4e0e080c    ; 097f4: v_subrev_nc_u32_e32 v7, s12, v4
    dd 0xcf249103, 0x03050104, 0x04030703    ; 097f8: v_dual_cndmask_b32 v3, v3, v5, s3 :: v_dual_cndmask_b32 v4, v4, v7, s3
    dd 0xbf870111    ; 09804: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x4a0a0681    ; 09808: v_add_nc_u32_e32 v5, 1, v3
    dd 0xd44b0003, 0x0202080c    ; 0980c: v_cmp_le_u32_e64 s3, s12, v4
    dd 0x4e0e080c    ; 09814: v_subrev_nc_u32_e32 v7, s12, v4
    dd 0xbf870091    ; 09818: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf249103, 0x03050104, 0x04030703    ; 0981c: v_dual_cndmask_b32 v3, v3, v5, s3 :: v_dual_cndmask_b32 v4, v4, v7, s3
    dd 0x30080885    ; 09828: v_lshlrev_b32_e32 v4, 5, v4
    dd 0xbf870141    ; 0982c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_2)
    dd 0xd60b0003, 0x0411ff03, 0x00000300    ; 09830: v_mad_u32_u24 v3, v3, 0x300, v4
    dd 0xbfc00000    ; 0983c: s_wait_loadcnt 0x0
    dd 0xca521080, 0x04041280    ; 09840: v_dual_cndmask_b32 v4, 0, v8 :: v_dual_cndmask_b32 v5, 0, v9
    dd 0xca521480, 0x07081680    ; 09848: v_dual_cndmask_b32 v7, 0, v10 :: v_dual_cndmask_b32 v8, 0, v11
    dd 0xcf551088, 0x00040088, 0x0a000409    ; 09850: v_dual_lshrrev_b32 v9, 8, v4 :: v_dual_lshlrev_b32 v10, 8, v4
    dd 0xbe8300ff, 0x000000ff    ; 0985c: s_mov_b32 s3, 0xff
    dd 0xbf8704b9    ; 09864: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf552090, 0x00040003, 0x0440040b    ; 09868: v_dual_lshrrev_b32 v11, 16, v4 :: v_dual_bitop2_b32 v4, s3, v4 bitop3:0x40
    dd 0xcf551088, 0x00050088, 0x0d00050c    ; 09874: v_dual_lshrrev_b32 v12, 8, v5 :: v_dual_lshlrev_b32 v13, 8, v5
    dd 0xbe8300ff, 0x000000ff    ; 09880: s_mov_b32 s3, 0xff
    dd 0xcf552090, 0x00050003, 0x0540050f    ; 09888: v_dual_lshrrev_b32 v15, 16, v5 :: v_dual_bitop2_b32 v5, s3, v5 bitop3:0x40
    dd 0xcf551088, 0x00070088, 0x1000070e    ; 09894: v_dual_lshrrev_b32 v14, 8, v7 :: v_dual_lshlrev_b32 v16, 8, v7
    dd 0xbe8300ff, 0x000000ff    ; 098a0: s_mov_b32 s3, 0xff
    dd 0xbf8704b9    ; 098a8: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf552090, 0x00070003, 0x07400711    ; 098ac: v_dual_lshrrev_b32 v17, 16, v7 :: v_dual_bitop2_b32 v7, s3, v7 bitop3:0x40
    dd 0xcf551088, 0x00080088, 0x13000812    ; 098b8: v_dual_lshrrev_b32 v18, 8, v8 :: v_dual_lshlrev_b32 v19, 8, v8
    dd 0xbe8300ff, 0x000000ff    ; 098c4: s_mov_b32 s3, 0xff
    dd 0xcf552090, 0x00080003, 0x15400814    ; 098cc: v_dual_lshrrev_b32 v20, 16, v8 :: v_dual_bitop2_b32 v21, s3, v8 bitop3:0x40
    dd 0x361212ff, 0x00ff0000    ; 098d8: v_and_b32_e32 v9, 0xff0000, v9
    dd 0xd6570008, 0x0411ff0a, 0x00ff0000    ; 098e0: v_and_or_b32 v8, v10, 0xff0000, v4
    dd 0x360818ff, 0x00ff0000    ; 098ec: v_and_b32_e32 v4, 0xff0000, v12
    dd 0xd657000a, 0x0415ff0d, 0x00ff0000    ; 098f4: v_and_or_b32 v10, v13, 0xff0000, v5
    dd 0x360a1cff, 0x00ff0000    ; 09900: v_and_b32_e32 v5, 0xff0000, v14
    dd 0xd657000c, 0x041dff10, 0x00ff0000    ; 09908: v_and_or_b32 v12, v16, 0xff0000, v7
    dd 0x360e24ff, 0x00ff0000    ; 09914: v_and_b32_e32 v7, 0xff0000, v18
    dd 0xd657000e, 0x0455ff13, 0x00ff0000    ; 0991c: v_and_or_b32 v14, v19, 0xff0000, v21
    dd 0xd6570009, 0x0425ff0b, 0x000000ff    ; 09928: v_and_or_b32 v9, v11, 0xff, v9
    dd 0xd657000b, 0x0411ff0f, 0x000000ff    ; 09934: v_and_or_b32 v11, v15, 0xff, v4
    dd 0xd657000d, 0x0415ff11, 0x000000ff    ; 09940: v_and_or_b32 v13, v17, 0xff, v5
    dd 0xd657000f, 0x041dff14, 0x000000ff    ; 0994c: v_and_or_b32 v15, v20, 0xff, v7
    dd 0xbf882f9f    ; 09958: s_wait_alu depctr_va_vdst(2)
    dd 0xdb7c7400, 0x00000803    ; 0995c: ds_store_b128 v3, v[8:11] offset:29696
    dd 0xbf880f9f    ; 09964: s_wait_alu depctr_va_vdst(0)
    dd 0xdb7c7410, 0x00000c03    ; 09968: ds_store_b128 v3, v[12:15] offset:29712
    dd 0xbe832002    ; 09970: s_and_saveexec_b32 s3, s2
    dd 0xbf870009    ; 09974: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8d03037e    ; 09978: s_xor_b32 s3, exec_lo, s3
    dd 0xbfa50077    ; 0997c: s_cbranch_execz 119
    dd 0xd6840002, 0x02010006    ; 09980: v_s_rcp_f32 s2, s6
    dd 0x7c98040d    ; 09988: v_cmp_gt_u32_e32 vcc_lo, s13, v2
    dd 0x30020482    ; 0998c: v_lshlrev_b32_e32 v1, 2, v2
    dd 0x8c057e05    ; 09990: s_or_b32 s5, s5, exec_lo
    dd 0xbf870291    ; 09994: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(TRANS32_DEP_1)
    dd 0x02020280    ; 09998: v_cndmask_b32_e32 v1, 0, v1, vcc_lo
    dd 0xa202ff02, 0x4f7ffffe    ; 0999c: s_mul_f32 s2, s2, 0x4f7ffffe
    dd 0xbf870511    ; 099a4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(SALU_CYCLE_2)
    dd 0x30020282    ; 099a8: v_lshlrev_b32_e32 v1, 2, v1
    dd 0xbe826702    ; 099ac: s_cvt_u32_f32 s2, s2
    dd 0xbf880f87    ; 099b0: s_wait_alu depctr_va_vdst(0) depctr_vm_vsrc(1)
    dd 0xee05c00a, 0x00000008, 0x00000001    ; 099b4: global_load_b128 v[8:11], v1, s[10:11]
    dd 0x96040204    ; 099c0: s_mul_i32 s4, s4, s2
    dd 0xbf870499    ; 099c4: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x96840402    ; 099c8: s_mul_hi_u32 s4, s2, s4
    dd 0x81020402    ; 099cc: s_add_co_i32 s2, s2, s4
    dd 0xbfc50000    ; 099d0: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 099d4: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd72d0001, 0x02000502    ; 099d8: v_mul_hi_u32 v1, v2, s2
    dd 0xbf870091    ; 099e0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd72c0003, 0x02001901    ; 099e4: v_mul_lo_u32 v3, v1, s12
    dd 0xcf414081, 0x00010102, 0x03000304    ; 099ec: v_dual_add_nc_u32 v4, 1, v1 :: v_dual_sub_nc_u32 v3, v2, v3
    dd 0xbf8700a1    ; 099f8: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd44b0002, 0x0202060c    ; 099fc: v_cmp_le_u32_e64 s2, s12, v3
    dd 0x4e0a060c    ; 09a04: v_subrev_nc_u32_e32 v5, s12, v3
    dd 0xcf249101, 0x02040103, 0x03020501    ; 09a08: v_dual_cndmask_b32 v1, v1, v4, s2 :: v_dual_cndmask_b32 v3, v3, v5, s2
    dd 0xbf870111    ; 09a14: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x4a080281    ; 09a18: v_add_nc_u32_e32 v4, 1, v1
    dd 0xd44b0002, 0x0202060c    ; 09a1c: v_cmp_le_u32_e64 s2, s12, v3
    dd 0xbf870091    ; 09a24: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010001, 0x000a0901    ; 09a28: v_cndmask_b32_e64 v1, v1, v4, s2
    dd 0xd72c0003, 0x02001901    ; 09a30: v_mul_lo_u32 v3, v1, s12
    dd 0xbf870091    ; 09a38: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4c040702    ; 09a3c: v_sub_nc_u32_e32 v2, v2, v3
    dd 0x30040485    ; 09a40: v_lshlrev_b32_e32 v2, 5, v2
    dd 0xbf8700b1    ; 09a44: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_1)
    dd 0xd60b0007, 0x0409ff01, 0x00000300    ; 09a48: v_mad_u32_u24 v7, v1, 0x300, v2
    dd 0xbe8200ff, 0x00007400    ; 09a54: s_mov_b32 s2, 0x7400
    dd 0xbfc00000    ; 09a5c: s_wait_loadcnt 0x0
    dd 0xcf409002, 0x00070080, 0x026a0806    ; 09a60: v_dual_add_nc_u32 v6, s2, v7 :: v_dual_cndmask_b32 v2, 0, v8, vcc_lo
    dd 0xca521280, 0x03041480    ; 09a6c: v_dual_cndmask_b32 v3, 0, v9 :: v_dual_cndmask_b32 v4, 0, v10
    dd 0xbf870002    ; 09a74: s_delay_alu instid0(VALU_DEP_2)
    dd 0xcf255080, 0x6a0b0088, 0x05000201    ; 09a78: v_dual_cndmask_b32 v1, 0, v11, vcc_lo :: v_dual_lshrrev_b32 v5, 8, v2
    dd 0xcf455088, 0x00020090, 0x09000208    ; 09a84: v_dual_lshlrev_b32 v8, 8, v2 :: v_dual_lshrrev_b32 v9, 16, v2
    dd 0xbe8200ff, 0x000000ff    ; 09a90: s_mov_b32 s2, 0xff
    dd 0xbf870483    ; 09a98: s_delay_alu instid0(VALU_DEP_3) | instid1(SALU_CYCLE_1)
    dd 0xcf552088, 0x00030002, 0x0240020a    ; 09a9c: v_dual_lshrrev_b32 v10, 8, v3 :: v_dual_bitop2_b32 v2, s2, v2 bitop3:0x40
    dd 0xcf455088, 0x00030090, 0x0c00030b    ; 09aa8: v_dual_lshlrev_b32 v11, 8, v3 :: v_dual_lshrrev_b32 v12, 16, v3
    dd 0xbe8200ff, 0x000000ff    ; 09ab4: s_mov_b32 s2, 0xff
    dd 0xbf870009    ; 09abc: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf552088, 0x00040002, 0x0340030d    ; 09ac0: v_dual_lshrrev_b32 v13, 8, v4 :: v_dual_bitop2_b32 v3, s2, v3 bitop3:0x40
    dd 0xcf455088, 0x00040090, 0x0f00040e    ; 09acc: v_dual_lshlrev_b32 v14, 8, v4 :: v_dual_lshrrev_b32 v15, 16, v4
    dd 0x362008ff, 0x000000ff    ; 09ad8: v_and_b32_e32 v16, 0xff, v4
    dd 0x360a0aff, 0x00ff0000    ; 09ae0: v_and_b32_e32 v5, 0xff0000, v5
    dd 0xd6570002, 0x0409ff08, 0x00ff0000    ; 09ae8: v_and_or_b32 v2, v8, 0xff0000, v2
    dd 0x361414ff, 0x00ff0000    ; 09af4: v_and_b32_e32 v10, 0xff0000, v10
    dd 0xd6570004, 0x040dff0b, 0x00ff0000    ; 09afc: v_and_or_b32 v4, v11, 0xff0000, v3
    dd 0x36161aff, 0x00ff0000    ; 09b08: v_and_b32_e32 v11, 0xff0000, v13
    dd 0xd6570008, 0x0441ff0e, 0x00ff0000    ; 09b10: v_and_or_b32 v8, v14, 0xff0000, v16
    dd 0xd6570003, 0x0415ff09, 0x000000ff    ; 09b1c: v_and_or_b32 v3, v9, 0xff, v5
    dd 0xd6570005, 0x0429ff0c, 0x000000ff    ; 09b28: v_and_or_b32 v5, v12, 0xff, v10
    dd 0xbf870004    ; 09b34: s_delay_alu instid0(VALU_DEP_4)
    dd 0xd6570009, 0x042dff0f, 0x000000ff    ; 09b38: v_and_or_b32 v9, v15, 0xff, v11
    dd 0xbf881f9f    ; 09b44: s_wait_alu depctr_va_vdst(1)
    dd 0xdb7c7400, 0x00000207    ; 09b48: ds_store_b128 v7, v[2:5] offset:29696
    dd 0xbf880f9f    ; 09b50: s_wait_alu depctr_va_vdst(0)
    dd 0xd9347410, 0x00000807    ; 09b54: ds_store_b64 v7, v[8:9] offset:29712
    dd 0x8c7e037e    ; 09b5c: s_or_b32 exec_lo, exec_lo, s3
    dd 0xbe820080    ; 09b60: s_mov_b32 s2, 0
    dd 0xbf870009    ; 09b64: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b6a027e    ; 09b68: s_and_b32 vcc_lo, exec_lo, s2
    dd 0xbfa3007d    ; 09b6c: s_cbranch_vccz 125
    dd 0xbe83007e    ; 09b70: s_mov_b32 s3, exec_lo
    dd 0x7d98000e    ; 09b74: v_cmpx_gt_u32_e32 s14, v0
    dd 0xbfa50079    ; 09b78: s_cbranch_execz 121
    dd 0x7c98000d    ; 09b7c: v_cmp_gt_u32_e32 vcc_lo, s13, v0
    dd 0xbf88ff83    ; 09b80: s_wait_alu depctr_vm_vsrc(0)
    dd 0x30020082    ; 09b84: v_lshlrev_b32_e32 v1, 2, v0
    dd 0xbe82650c    ; 09b88: s_cvt_f32_u32 s2, s12
    dd 0x81840c80    ; 09b8c: s_sub_co_i32 s4, 0, s12
    dd 0x8c057e05    ; 09b90: s_or_b32 s5, s5, exec_lo
    dd 0xbf8700a9    ; 09b94: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd6840002, 0x02010002    ; 09b98: v_s_rcp_f32 s2, s2
    dd 0x02020280    ; 09ba0: v_cndmask_b32_e32 v1, 0, v1, vcc_lo
    dd 0x30020282    ; 09ba4: v_lshlrev_b32_e32 v1, 2, v1
    dd 0xbf8705d5    ; 09ba8: s_delay_alu instid0(TRANS32_DEP_1) | instskip(SKIP_4) | instid1(SALU_CYCLE_3)
    dd 0xa202ff02, 0x4f7ffffe    ; 09bac: s_mul_f32 s2, s2, 0x4f7ffffe
    dd 0xbfc00000    ; 09bb4: s_wait_loadcnt 0x0
    dd 0xbf880f9f    ; 09bb8: s_wait_alu depctr_va_vdst(0)
    dd 0xee05c00a, 0x00000002, 0x00000001    ; 09bbc: global_load_b128 v[2:5], v1, s[10:11]
    dd 0xbe826702    ; 09bc8: s_cvt_u32_f32 s2, s2
    dd 0x96040204    ; 09bcc: s_mul_i32 s4, s4, s2
    dd 0xbf870499    ; 09bd0: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x96840402    ; 09bd4: s_mul_hi_u32 s4, s2, s4
    dd 0x81020402    ; 09bd8: s_add_co_i32 s2, s2, s4
    dd 0xbfc50000    ; 09bdc: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 09be0: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd72d0001, 0x02000500    ; 09be4: v_mul_hi_u32 v1, v0, s2
    dd 0xbf870091    ; 09bec: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd72c0006, 0x02001901    ; 09bf0: v_mul_lo_u32 v6, v1, s12
    dd 0xcf414081, 0x00010100, 0x06000607    ; 09bf8: v_dual_add_nc_u32 v7, 1, v1 :: v_dual_sub_nc_u32 v6, v0, v6
    dd 0xbf8700a1    ; 09c04: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd44b0002, 0x02020c0c    ; 09c08: v_cmp_le_u32_e64 s2, s12, v6
    dd 0x4e100c0c    ; 09c10: v_subrev_nc_u32_e32 v8, s12, v6
    dd 0xcf249101, 0x02070106, 0x06020801    ; 09c14: v_dual_cndmask_b32 v1, v1, v7, s2 :: v_dual_cndmask_b32 v6, v6, v8, s2
    dd 0xbf870111    ; 09c20: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x4a0e0281    ; 09c24: v_add_nc_u32_e32 v7, 1, v1
    dd 0xd44b0002, 0x02020c0c    ; 09c28: v_cmp_le_u32_e64 s2, s12, v6
    dd 0x4e100c0c    ; 09c30: v_subrev_nc_u32_e32 v8, s12, v6
    dd 0xbf870091    ; 09c34: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf249101, 0x02070106, 0x06020801    ; 09c38: v_dual_cndmask_b32 v1, v1, v7, s2 :: v_dual_cndmask_b32 v6, v6, v8, s2
    dd 0x300c0c85    ; 09c44: v_lshlrev_b32_e32 v6, 5, v6
    dd 0xbf8700b1    ; 09c48: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_1)
    dd 0xd60b0007, 0x0419ff01, 0x00000300    ; 09c4c: v_mad_u32_u24 v7, v1, 0x300, v6
    dd 0xbe8200ff, 0x00007400    ; 09c58: s_mov_b32 s2, 0x7400
    dd 0xbfc00000    ; 09c60: s_wait_loadcnt 0x0
    dd 0xcf409002, 0x00070080, 0x026a0206    ; 09c64: v_dual_add_nc_u32 v6, s2, v7 :: v_dual_cndmask_b32 v2, 0, v2, vcc_lo
    dd 0xca520680, 0x03040880    ; 09c70: v_dual_cndmask_b32 v3, 0, v3 :: v_dual_cndmask_b32 v4, 0, v4
    dd 0xbf870002    ; 09c78: s_delay_alu instid0(VALU_DEP_2)
    dd 0xcf255080, 0x6a050088, 0x05000201    ; 09c7c: v_dual_cndmask_b32 v1, 0, v5, vcc_lo :: v_dual_lshrrev_b32 v5, 8, v2
    dd 0xcf455088, 0x00020090, 0x09000208    ; 09c88: v_dual_lshlrev_b32 v8, 8, v2 :: v_dual_lshrrev_b32 v9, 16, v2
    dd 0xbe8200ff, 0x000000ff    ; 09c94: s_mov_b32 s2, 0xff
    dd 0xbf870483    ; 09c9c: s_delay_alu instid0(VALU_DEP_3) | instid1(SALU_CYCLE_1)
    dd 0xcf552088, 0x00030002, 0x0240020a    ; 09ca0: v_dual_lshrrev_b32 v10, 8, v3 :: v_dual_bitop2_b32 v2, s2, v2 bitop3:0x40
    dd 0xcf455088, 0x00030090, 0x0c00030b    ; 09cac: v_dual_lshlrev_b32 v11, 8, v3 :: v_dual_lshrrev_b32 v12, 16, v3
    dd 0xbe8200ff, 0x000000ff    ; 09cb8: s_mov_b32 s2, 0xff
    dd 0xbf870009    ; 09cc0: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf552088, 0x00040002, 0x0340030d    ; 09cc4: v_dual_lshrrev_b32 v13, 8, v4 :: v_dual_bitop2_b32 v3, s2, v3 bitop3:0x40
    dd 0xcf455088, 0x00040090, 0x0f00040e    ; 09cd0: v_dual_lshlrev_b32 v14, 8, v4 :: v_dual_lshrrev_b32 v15, 16, v4
    dd 0x362008ff, 0x000000ff    ; 09cdc: v_and_b32_e32 v16, 0xff, v4
    dd 0x360a0aff, 0x00ff0000    ; 09ce4: v_and_b32_e32 v5, 0xff0000, v5
    dd 0xd6570002, 0x0409ff08, 0x00ff0000    ; 09cec: v_and_or_b32 v2, v8, 0xff0000, v2
    dd 0x361414ff, 0x00ff0000    ; 09cf8: v_and_b32_e32 v10, 0xff0000, v10
    dd 0xd6570004, 0x040dff0b, 0x00ff0000    ; 09d00: v_and_or_b32 v4, v11, 0xff0000, v3
    dd 0x36161aff, 0x00ff0000    ; 09d0c: v_and_b32_e32 v11, 0xff0000, v13
    dd 0xd6570008, 0x0441ff0e, 0x00ff0000    ; 09d14: v_and_or_b32 v8, v14, 0xff0000, v16
    dd 0xd6570003, 0x0415ff09, 0x000000ff    ; 09d20: v_and_or_b32 v3, v9, 0xff, v5
    dd 0xd6570005, 0x0429ff0c, 0x000000ff    ; 09d2c: v_and_or_b32 v5, v12, 0xff, v10
    dd 0xbf870004    ; 09d38: s_delay_alu instid0(VALU_DEP_4)
    dd 0xd6570009, 0x042dff0f, 0x000000ff    ; 09d3c: v_and_or_b32 v9, v15, 0xff, v11
    dd 0xbf881f9f    ; 09d48: s_wait_alu depctr_va_vdst(1)
    dd 0xdb7c7400, 0x00000207    ; 09d4c: ds_store_b128 v7, v[2:5] offset:29696
    dd 0xbf880f9f    ; 09d54: s_wait_alu depctr_va_vdst(0)
    dd 0xd9347410, 0x00000807    ; 09d58: ds_store_b64 v7, v[8:9] offset:29712
    dd 0x8c7e037e    ; 09d60: s_or_b32 exec_lo, exec_lo, s3
    dd 0xbe822005    ; 09d64: s_and_saveexec_b32 s2, s5
    dd 0xbfa50017    ; 09d68: s_cbranch_execz 23
    dd 0xbfc00000    ; 09d6c: s_wait_loadcnt 0x0
    dd 0xbf88ff83    ; 09d70: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf455088, 0x00010090, 0x03000102    ; 09d74: v_dual_lshlrev_b32 v2, 8, v1 :: v_dual_lshrrev_b32 v3, 16, v1
    dd 0xbe8300ff, 0x000000ff    ; 09d80: s_mov_b32 s3, 0xff
    dd 0xbf870099    ; 09d88: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf552088, 0x00010003, 0x01400104    ; 09d8c: v_dual_lshrrev_b32 v4, 8, v1 :: v_dual_bitop2_b32 v1, s3, v1 bitop3:0x40
    dd 0x360808ff, 0x00ff0000    ; 09d98: v_and_b32_e32 v4, 0xff0000, v4
    dd 0xbf870112    ; 09da0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd6570001, 0x0405ff02, 0x00ff0000    ; 09da4: v_and_or_b32 v1, v2, 0xff0000, v1
    dd 0xd6570002, 0x0411ff03, 0x000000ff    ; 09db0: v_and_or_b32 v2, v3, 0xff, v4
    dd 0xbf880f9f    ; 09dbc: s_wait_alu depctr_va_vdst(0)
    dd 0xd8380706, 0x00020106    ; 09dc0: ds_store_2addr_b32 v6, v1, v2 offset0:6 offset1:7
    dd 0x8c7e027e    ; 09dc8: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbfc60000    ; 09dcc: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 09dd0: s_barrier_signal -1
    dd 0x8502813d    ; 09dd4: s_lshr_b32 s2, s61, 1
    dd 0xbf94ffff    ; 09dd8: s_barrier_wait 0xffff
    dd 0xbe8c007e    ; 09ddc: s_mov_b32 s12, exec_lo
    dd 0x7d980002    ; 09de0: v_cmpx_gt_u32_e32 s2, v0
    dd 0xbfa500ad    ; 09de4: s_cbranch_execz 173
    dd 0xbf02803c    ; 09de8: s_cmp_gt_i32 s60, 0
    dd 0xbf88ff83    ; 09dec: s_wait_alu depctr_vm_vsrc(0)
    dd 0x30020082    ; 09df0: v_lshlrev_b32_e32 v1, 2, v0
    dd 0x980280c1    ; 09df4: s_cselect_b32 s2, -1, 0
    dd 0x8b6a467e    ; 09df8: s_and_b32 vcc_lo, exec_lo, s70
    dd 0xbfa3004e    ; 09dfc: s_cbranch_vccz 78
    dd 0x8b027e02    ; 09e00: s_and_b32 s2, s2, exec_lo
    dd 0xbfa10081    ; 09e04: s_cbranch_scc0 129
    dd 0x810dc742    ; 09e08: s_add_co_i32 s13, s66, -7
    dd 0x810ec642    ; 09e0c: s_add_co_i32 s14, s66, -6
    dd 0x810fc542    ; 09e10: s_add_co_i32 s15, s66, -5
    dd 0x8110c442    ; 09e14: s_add_co_i32 s16, s66, -4
    dd 0x8111c342    ; 09e18: s_add_co_i32 s17, s66, -3
    dd 0x8112c242    ; 09e1c: s_add_co_i32 s18, s66, -2
    dd 0xbfc00000    ; 09e20: s_wait_loadcnt 0x0
    dd 0x7e080280    ; 09e24: v_mov_b32_e32 v4, 0
    dd 0x8113c142    ; 09e28: s_add_co_i32 s19, s66, -1
    dd 0x7e040280    ; 09e2c: v_mov_b32_e32 v2, 0
    dd 0xbe940080    ; 09e30: s_mov_b32 s20, 0
    dd 0x7e060301    ; 09e34: v_mov_b32_e32 v3, v1
    dd 0xbf061442    ; 09e38: s_cmp_eq_u32 s66, s20
    dd 0xbf880f9f    ; 09e3c: s_wait_alu depctr_va_vdst(0)
    dd 0xd8e07774, 0x06000003    ; 09e40: ds_load_2addr_stride64_b32 v[6:7], v3 offset0:116 offset1:119
    dd 0x986a80c1    ; 09e48: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf061413    ; 09e4c: s_cmp_eq_u32 s19, s20
    dd 0x02180504    ; 09e50: v_cndmask_b32_e32 v12, v4, v2, vcc_lo
    dd 0x986a80c1    ; 09e54: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf061412    ; 09e58: s_cmp_eq_u32 s18, s20
    dd 0xbf880f9f    ; 09e5c: s_wait_alu depctr_va_vdst(0)
    dd 0xd8e07d7a, 0x04000003    ; 09e60: ds_load_2addr_stride64_b32 v[4:5], v3 offset0:122 offset1:125
    dd 0x980280c1    ; 09e68: s_cselect_b32 s2, -1, 0
    dd 0xbf061411    ; 09e6c: s_cmp_eq_u32 s17, s20
    dd 0xd8e08380, 0x08000003    ; 09e70: ds_load_2addr_stride64_b32 v[8:9], v3 offset0:128 offset1:131
    dd 0x980380c1    ; 09e78: s_cselect_b32 s3, -1, 0
    dd 0xbf061410    ; 09e7c: s_cmp_eq_u32 s16, s20
    dd 0xd8e08986, 0x0a000003    ; 09e80: ds_load_2addr_stride64_b32 v[10:11], v3 offset0:134 offset1:137
    dd 0xbf88ff83    ; 09e88: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a0606ff, 0x00001800    ; 09e8c: v_add_nc_u32_e32 v3, 0x1800, v3
    dd 0x980480c1    ; 09e94: s_cselect_b32 s4, -1, 0
    dd 0xbf06140f    ; 09e98: s_cmp_eq_u32 s15, s20
    dd 0x980580c1    ; 09e9c: s_cselect_b32 s5, -1, 0
    dd 0xbf06140e    ; 09ea0: s_cmp_eq_u32 s14, s20
    dd 0xbfc60003    ; 09ea4: s_wait_dscnt 0x3
    dd 0x4a040506    ; 09ea8: v_add_nc_u32_e32 v2, v6, v2
    dd 0x980680c1    ; 09eac: s_cselect_b32 s6, -1, 0
    dd 0xbf06140d    ; 09eb0: s_cmp_eq_u32 s13, s20
    dd 0x980780c1    ; 09eb4: s_cselect_b32 s7, -1, 0
    dd 0xbf8704a1    ; 09eb8: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf25010c, 0x6a020107, 0x02000206    ; 09ebc: v_dual_cndmask_b32 v6, v12, v2, vcc_lo :: v_dual_add_nc_u32 v2, v7, v2
    dd 0x81148814    ; 09ec8: s_add_co_i32 s20, s20, 8
    dd 0xbf0a2114    ; 09ecc: s_cmp_lt_u32 s20, s33
    dd 0xbfc60002    ; 09ed0: s_wait_dscnt 0x2
    dd 0xbf870091    ; 09ed4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf250106, 0x02020104, 0x02000206    ; 09ed8: v_dual_cndmask_b32 v6, v6, v2, s2 :: v_dual_add_nc_u32 v2, v4, v2
    dd 0xcf250106, 0x03020105, 0x02000204    ; 09ee4: v_dual_cndmask_b32 v4, v6, v2, s3 :: v_dual_add_nc_u32 v2, v5, v2
    dd 0xbf8700b1    ; 09ef0: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_1)
    dd 0xd5010004, 0x00120504    ; 09ef4: v_cndmask_b32_e64 v4, v4, v2, s4
    dd 0xbfc60001    ; 09efc: s_wait_dscnt 0x1
    dd 0x4a040508    ; 09f00: v_add_nc_u32_e32 v2, v8, v2
    dd 0xcf250104, 0x05020109, 0x02000204    ; 09f04: v_dual_cndmask_b32 v4, v4, v2, s5 :: v_dual_add_nc_u32 v2, v9, v2
    dd 0xbfc60000    ; 09f10: s_wait_dscnt 0x0
    dd 0xbf870091    ; 09f14: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf250104, 0x0602010a, 0x02000204    ; 09f18: v_dual_cndmask_b32 v4, v4, v2, s6 :: v_dual_add_nc_u32 v2, v10, v2
    dd 0xcf250104, 0x0702010b, 0x02000204    ; 09f24: v_dual_cndmask_b32 v4, v4, v2, s7 :: v_dual_add_nc_u32 v2, v11, v2
    dd 0xbfa2ffc1    ; 09f30: s_cbranch_scc1 65473
    dd 0xbfa00039    ; 09f34: s_branch 57
    dd 0xbfc00000    ; 09f38: s_wait_loadcnt 0x0
    dd 0x7e040280    ; 09f3c: v_mov_b32_e32 v2, 0
    dd 0x8b027e02    ; 09f40: s_and_b32 s2, s2, exec_lo
    dd 0xbfa10038    ; 09f44: s_cbranch_scc0 56
    dd 0xbe820080    ; 09f48: s_mov_b32 s2, 0
    dd 0xbf8704a9    ; 09f4c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xd6350003, 0x0405fe02, 0x00000300    ; 09f50: v_mad_u32 v3, s2, 0x300, v1
    dd 0x81028802    ; 09f5c: s_add_co_i32 s2, s2, 8
    dd 0xbf0a2102    ; 09f60: s_cmp_lt_u32 s2, s33
    dd 0xbf880f9f    ; 09f64: s_wait_alu depctr_va_vdst(0)
    dd 0xd8e07774, 0x04000003    ; 09f68: ds_load_2addr_stride64_b32 v[4:5], v3 offset0:116 offset1:119
    dd 0xd8e07d7a, 0x06000003    ; 09f70: ds_load_2addr_stride64_b32 v[6:7], v3 offset0:122 offset1:125
    dd 0xd8e08380, 0x08000003    ; 09f78: ds_load_2addr_stride64_b32 v[8:9], v3 offset0:128 offset1:131
    dd 0xd8e08986, 0x0a000003    ; 09f80: ds_load_2addr_stride64_b32 v[10:11], v3 offset0:134 offset1:137
    dd 0xbfc60003    ; 09f88: s_wait_dscnt 0x3
    dd 0x4a080504    ; 09f8c: v_add_nc_u32_e32 v4, v4, v2
    dd 0xbf880f9f    ; 09f90: s_wait_alu depctr_va_vdst(0)
    dd 0xd83c7774, 0x00040203    ; 09f94: ds_store_2addr_stride64_b32 v3, v2, v4 offset0:116 offset1:119
    dd 0xbf88ff83    ; 09f9c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a040905    ; 09fa0: v_add_nc_u32_e32 v2, v5, v4
    dd 0xbfc60003    ; 09fa4: s_wait_dscnt 0x3
    dd 0xbf870001    ; 09fa8: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4a080506    ; 09fac: v_add_nc_u32_e32 v4, v6, v2
    dd 0xbf880f9f    ; 09fb0: s_wait_alu depctr_va_vdst(0)
    dd 0xd83c7d7a, 0x00040203    ; 09fb4: ds_store_2addr_stride64_b32 v3, v2, v4 offset0:122 offset1:125
    dd 0xbf88ff83    ; 09fbc: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a040907    ; 09fc0: v_add_nc_u32_e32 v2, v7, v4
    dd 0xbfc60003    ; 09fc4: s_wait_dscnt 0x3
    dd 0xbf870001    ; 09fc8: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4a080508    ; 09fcc: v_add_nc_u32_e32 v4, v8, v2
    dd 0xbf880f9f    ; 09fd0: s_wait_alu depctr_va_vdst(0)
    dd 0xd83c8380, 0x00040203    ; 09fd4: ds_store_2addr_stride64_b32 v3, v2, v4 offset0:128 offset1:131
    dd 0xbf88ff83    ; 09fdc: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a040909    ; 09fe0: v_add_nc_u32_e32 v2, v9, v4
    dd 0xbfc60003    ; 09fe4: s_wait_dscnt 0x3
    dd 0xbf870001    ; 09fe8: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4a08050a    ; 09fec: v_add_nc_u32_e32 v4, v10, v2
    dd 0xbf880f9f    ; 09ff0: s_wait_alu depctr_va_vdst(0)
    dd 0xd83c8986, 0x00040203    ; 09ff4: ds_store_2addr_stride64_b32 v3, v2, v4 offset0:134 offset1:137
    dd 0xbf88ff83    ; 09ffc: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a04090b    ; 0a000: v_add_nc_u32_e32 v2, v11, v4
    dd 0xbfa2ffd1    ; 0a004: s_cbranch_scc1 65489
    dd 0xbfa00007    ; 0a008: s_branch 7
    dd 0xbfc00000    ; 0a00c: s_wait_loadcnt 0x0
    dd 0xcf208080, 0x00000080, 0x04000002    ; 0a010: v_dual_mov_b32 v2, 0 :: v_dual_mov_b32 v4, 0
    dd 0xbf880f9f    ; 0a01c: s_wait_alu depctr_va_vdst(0)
    dd 0xd8347400, 0x00000401    ; 0a020: ds_store_b32 v1, v4 offset:29696
    dd 0xbe8200ff, 0x0000ffff    ; 0a028: s_mov_b32 s2, 0xffff
    dd 0xbf88ff83    ; 0a030: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf452082, 0x00000002, 0x03400201    ; 0a034: v_dual_lshlrev_b32 v1, 2, v0 :: v_dual_bitop2_b32 v3, s2, v2 bitop3:0x40
    dd 0xbe8200ff, 0x00013400    ; 0a040: s_mov_b32 s2, 0x13400
    dd 0xbf870481    ; 0a048: s_delay_alu instid0(VALU_DEP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf552090, 0x00020002, 0x05540104    ; 0a04c: v_dual_lshrrev_b32 v4, 16, v2 :: v_dual_bitop2_b32 v5, s2, v1 bitop3:0x54
    dd 0x4a0202ff, 0x00013700    ; 0a058: v_add_nc_u32_e32 v1, 0x13700, v1
    dd 0xbf8700d2    ; 0a060: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_4) | instid1(VALU_DEP_1)
    dd 0xcf41008f, 0x0004008f, 0x03000304    ; 0a064: v_dual_add_nc_u32 v4, 15, v4 :: v_dual_add_nc_u32 v3, 15, v3
    dd 0xbf882f9f    ; 0a070: s_wait_alu depctr_va_vdst(2)
    dd 0xd8340000, 0x00000205    ; 0a074: ds_store_b32 v5, v2
    dd 0xbf88ff83    ; 0a07c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf555084, 0x00040084, 0x03000302    ; 0a080: v_dual_lshrrev_b32 v2, 4, v4 :: v_dual_lshrrev_b32 v3, 4, v3
    dd 0x7f063902    ; 0a08c: v_mov_b16_e32 v3.h, v2.l
    dd 0xbf880f9f    ; 0a090: s_wait_alu depctr_va_vdst(0)
    dd 0xd8340000, 0x00000301    ; 0a094: ds_store_b32 v1, v3
    dd 0x8c7e0c7e    ; 0a09c: s_or_b32 exec_lo, exec_lo, s12
    dd 0xbfc60000    ; 0a0a0: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 0a0a4: s_barrier_signal -1
    dd 0xbe870080    ; 0a0a8: s_mov_b32 s7, 0
    dd 0xbf068042    ; 0a0ac: s_cmp_eq_u32 s66, 0
    dd 0xbe8200c1    ; 0a0b0: s_mov_b32 s2, -1
    dd 0x980380c1    ; 0a0b4: s_cselect_b32 s3, -1, 0
    dd 0x8d04c146    ; 0a0b8: s_xor_b32 s4, s70, -1
    dd 0x8b6a1b7e    ; 0a0bc: s_and_b32 vcc_lo, exec_lo, s27
    dd 0x8c0c0403    ; 0a0c0: s_or_b32 s12, s3, s4
    dd 0xbf94ffff    ; 0a0c4: s_barrier_wait 0xffff
    dd 0xbfa402e3    ; 0a0c8: s_cbranch_vccnz 739
    dd 0x8b6a027e    ; 0a0cc: s_and_b32 vcc_lo, exec_lo, s2
    dd 0xbfa300b1    ; 0a0d0: s_cbranch_vccz 177
    dd 0xd44c0002, 0x020200a0    ; 0a0d4: v_cmp_gt_u32_e64 s2, 32, v0
    dd 0x8b6a477e    ; 0a0dc: s_and_b32 vcc_lo, exec_lo, s71
    dd 0xbfa407e5    ; 0a0e0: s_cbranch_vccnz 2021
    dd 0xbfa500ac    ; 0a0e4: s_cbranch_execz 172
    dd 0xbe862002    ; 0a0e8: s_and_saveexec_b32 s6, s2
    dd 0xbfa500a9    ; 0a0ec: s_cbranch_execz 169
    dd 0xbf88ff83    ; 0a0f0: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd60b0001, 0x03fd3100, 0x00013700    ; 0a0f4: v_mad_u32_u24 v1, v0, 24, 0x13700
    dd 0xbfc00000    ; 0a100: s_wait_loadcnt 0x0
    dd 0x30040082    ; 0a104: v_lshlrev_b32_e32 v2, 2, v0
    dd 0x7c920081    ; 0a108: v_cmp_lt_u32_e32 vcc_lo, 1, v0
    dd 0xd4490002, 0x02020083    ; 0a10c: v_cmp_lt_u32_e64 s2, 3, v0
    dd 0xd4490003, 0x02020087    ; 0a114: v_cmp_lt_u32_e64 s3, 7, v0
    dd 0xd4490004, 0x0202008f    ; 0a11c: v_cmp_lt_u32_e64 s4, 15, v0
    dd 0xd60b0008, 0x03fd3100, 0x00013a00    ; 0a124: v_mad_u32_u24 v8, v0, 24, 0x13a00
    dd 0xd44a0005, 0x0202009f    ; 0a130: v_cmp_eq_u32_e64 s5, 31, v0
    dd 0x4a0604ff, 0x0000007c    ; 0a138: v_add_nc_u32_e32 v3, 0x7c, v2
    dd 0x4a0804ff, 0x00000078    ; 0a140: v_add_nc_u32_e32 v4, 0x78, v2
    dd 0x4a0a04ff, 0x00000070    ; 0a148: v_add_nc_u32_e32 v5, 0x70, v2
    dd 0xbe8d00ff, 0x00000060    ; 0a150: s_mov_b32 s13, 0x60
    dd 0xbf870249    ; 0a158: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_3) | instid1(VALU_DEP_4)
    dd 0xcf41200d, 0x000200c0, 0x09140206    ; 0a15c: v_dual_add_nc_u32 v6, s13, v2 :: v_dual_bitop2_b32 v9, 64, v2 bitop3:0x14
    dd 0x361406ff, 0x0000007c    ; 0a168: v_and_b32_e32 v10, 0x7c, v3
    dd 0x361608ff, 0x0000007c    ; 0a170: v_and_b32_e32 v11, 0x7c, v4
    dd 0x36180aff, 0x0000007c    ; 0a178: v_and_b32_e32 v12, 0x7c, v5
    dd 0x361a0cff, 0x0000007c    ; 0a180: v_and_b32_e32 v13, 0x7c, v6
    dd 0xbf881f9f    ; 0a188: s_wait_alu depctr_va_vdst(1)
    dd 0xd9dc0100, 0x02000001    ; 0a18c: ds_load_2addr_b64 v[2:5], v1 offset1:1
    dd 0xbf880f9f    ; 0a194: s_wait_alu depctr_va_vdst(0)
    dd 0xd9d80010, 0x06000001    ; 0a198: ds_load_b64 v[6:7], v1 offset:16
    dd 0x91077e07    ; 0a1a0: s_and_not1_b32 s7, s7, exec_lo
    dd 0x8b050c05    ; 0a1a4: s_and_b32 s5, s5, s12
    dd 0xbf870009    ; 0a1a8: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8c070507    ; 0a1ac: s_or_b32 s7, s7, s5
    dd 0xbfc60001    ; 0a1b0: s_wait_dscnt 0x1
    dd 0xbf88ff83    ; 0a1b4: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf555090, 0x00020090, 0x0e000301    ; 0a1b8: v_dual_lshrrev_b32 v1, 16, v2 :: v_dual_lshrrev_b32 v14, 16, v3
    dd 0xcf555090, 0x00040090, 0x1000050f    ; 0a1c4: v_dual_lshrrev_b32 v15, 16, v4 :: v_dual_lshrrev_b32 v16, 16, v5
    dd 0x362204ff, 0x0000ffff    ; 0a1d0: v_and_b32_e32 v17, 0xffff, v2
    dd 0x360606ff, 0x0000ffff    ; 0a1d8: v_and_b32_e32 v3, 0xffff, v3
    dd 0x360808ff, 0x0000ffff    ; 0a1e0: v_and_b32_e32 v4, 0xffff, v4
    dd 0xbe8500ff, 0x0000ffff    ; 0a1e8: s_mov_b32 s5, 0xffff
    dd 0xbfc60000    ; 0a1f0: s_wait_dscnt 0x0
    dd 0xcf552090, 0x00060005, 0x05400512    ; 0a1f4: v_dual_lshrrev_b32 v18, 16, v6 :: v_dual_bitop2_b32 v5, s5, v5 bitop3:0x40
    dd 0xbe8500ff, 0x0000ffff    ; 0a200: s_mov_b32 s5, 0xffff
    dd 0xbf8704a9    ; 0a208: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf552090, 0x00070005, 0x06400613    ; 0a20c: v_dual_lshrrev_b32 v19, 16, v7 :: v_dual_bitop2_b32 v6, s5, v6 bitop3:0x40
    dd 0xbe8500ff, 0x0000ffff    ; 0a218: s_mov_b32 s5, 0xffff
    dd 0xcf412101, 0x00110005, 0x07400711    ; 0a220: v_dual_add_nc_u32 v17, v1, v17 :: v_dual_bitop2_b32 v7, s5, v7 bitop3:0x40
    dd 0xbf870091    ; 0a22c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a060711    ; 0a230: v_add_nc_u32_e32 v3, v17, v3
    dd 0x4a1c1d03    ; 0a234: v_add_nc_u32_e32 v14, v3, v14
    dd 0xbf870091    ; 0a238: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a08090e    ; 0a23c: v_add_nc_u32_e32 v4, v14, v4
    dd 0x4a1e1f04    ; 0a240: v_add_nc_u32_e32 v15, v4, v15
    dd 0xbf870091    ; 0a244: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a0a0b0f    ; 0a248: v_add_nc_u32_e32 v5, v15, v5
    dd 0x4a202105    ; 0a24c: v_add_nc_u32_e32 v16, v5, v16
    dd 0xbf870091    ; 0a250: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a0c0d10    ; 0a254: v_add_nc_u32_e32 v6, v16, v6
    dd 0x4a242506    ; 0a258: v_add_nc_u32_e32 v18, v6, v18
    dd 0xbf870091    ; 0a25c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a0e0f12    ; 0a260: v_add_nc_u32_e32 v7, v18, v7
    dd 0x4a262707    ; 0a264: v_add_nc_u32_e32 v19, v7, v19
    dd 0xbf880f9f    ; 0a268: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x0100130a    ; 0a26c: ds_bpermute_b32 v1, v10, v19
    dd 0xbfc60000    ; 0a274: s_wait_dscnt 0x0
    dd 0xd5010001, 0x00010101    ; 0a278: v_cndmask_b32_e64 v1, v1, 0, s0
    dd 0xbf870001    ; 0a280: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4a022701    ; 0a284: v_add_nc_u32_e32 v1, v1, v19
    dd 0xbf880f83    ; 0a288: s_wait_alu depctr_va_vdst(0) depctr_vm_vsrc(0)
    dd 0xdacc0000, 0x0a00010b    ; 0a28c: ds_bpermute_b32 v10, v11, v1
    dd 0xbfc60000    ; 0a294: s_wait_dscnt 0x0
    dd 0x02141480    ; 0a298: v_cndmask_b32_e32 v10, 0, v10, vcc_lo
    dd 0xbf88ff83    ; 0a29c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870001    ; 0a2a0: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4a02030a    ; 0a2a4: v_add_nc_u32_e32 v1, v10, v1
    dd 0xbf880f9f    ; 0a2a8: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x0a00010c    ; 0a2ac: ds_bpermute_b32 v10, v12, v1
    dd 0xbfc60000    ; 0a2b4: s_wait_dscnt 0x0
    dd 0xd501000a, 0x000a1480    ; 0a2b8: v_cndmask_b32_e64 v10, 0, v10, s2
    dd 0xbf88ff83    ; 0a2c0: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870001    ; 0a2c4: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4a02030a    ; 0a2c8: v_add_nc_u32_e32 v1, v10, v1
    dd 0xbf880f9f    ; 0a2cc: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x0a00010d    ; 0a2d0: ds_bpermute_b32 v10, v13, v1
    dd 0xbfc60000    ; 0a2d8: s_wait_dscnt 0x0
    dd 0xd501000a, 0x000e1480    ; 0a2dc: v_cndmask_b32_e64 v10, 0, v10, s3
    dd 0xbf88ff83    ; 0a2e4: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870001    ; 0a2e8: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4a02030a    ; 0a2ec: v_add_nc_u32_e32 v1, v10, v1
    dd 0xbf880f9f    ; 0a2f0: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x09000109    ; 0a2f4: ds_bpermute_b32 v9, v9, v1
    dd 0xbfc60000    ; 0a2fc: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 0a300: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd5010009, 0x00121280    ; 0a304: v_cndmask_b32_e64 v9, 0, v9, s4
    dd 0xbf870091    ; 0a30c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a020309    ; 0a310: v_add_nc_u32_e32 v1, v9, v1
    dd 0x4c122701    ; 0a314: v_sub_nc_u32_e32 v9, v1, v19
    dd 0xbf870111    ; 0a318: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd7034002, 0x02021302    ; 0a31c: v_add_nc_u16 v2.h, v2.l, v9.l op_sel:[0,0,1]
    dd 0xcf410109, 0x00110109, 0x0300030a    ; 0a324: v_dual_add_nc_u32 v10, v9, v17 :: v_dual_add_nc_u32 v3, v9, v3
    dd 0xcf410109, 0x000e0109, 0x0400040b    ; 0a330: v_dual_add_nc_u32 v11, v9, v14 :: v_dual_add_nc_u32 v4, v9, v4
    dd 0x4a181f09    ; 0a33c: v_add_nc_u32_e32 v12, v9, v15
    dd 0x7e043909    ; 0a340: v_mov_b16_e32 v2.l, v9.l
    dd 0x4a0a0b09    ; 0a344: v_add_nc_u32_e32 v5, v9, v5
    dd 0x7f143903    ; 0a348: v_mov_b16_e32 v10.h, v3.l
    dd 0x4a062109    ; 0a34c: v_add_nc_u32_e32 v3, v9, v16
    dd 0x7f163904    ; 0a350: v_mov_b16_e32 v11.h, v4.l
    dd 0x4a080d09    ; 0a354: v_add_nc_u32_e32 v4, v9, v6
    dd 0x7f183905    ; 0a358: v_mov_b16_e32 v12.h, v5.l
    dd 0xcf410109, 0x00120109, 0x06000705    ; 0a35c: v_dual_add_nc_u32 v5, v9, v18 :: v_dual_add_nc_u32 v6, v9, v7
    dd 0xbf883f9f    ; 0a368: s_wait_alu depctr_va_vdst(3)
    dd 0xd8380201, 0x000b0a08    ; 0a36c: ds_store_2addr_b32 v8, v10, v11 offset0:1 offset1:2
    dd 0x7f063904    ; 0a374: v_mov_b16_e32 v3.h, v4.l
    dd 0x7f0a3906    ; 0a378: v_mov_b16_e32 v5.h, v6.l
    dd 0xbf881f9f    ; 0a37c: s_wait_alu depctr_va_vdst(1)
    dd 0xd8380403, 0x00030c08    ; 0a380: ds_store_2addr_b32 v8, v12, v3 offset0:3 offset1:4
    dd 0xbf880f9f    ; 0a388: s_wait_alu depctr_va_vdst(0)
    dd 0xd8380500, 0x00050208    ; 0a38c: ds_store_2addr_b32 v8, v2, v5 offset1:5
    dd 0x8c7e067e    ; 0a394: s_or_b32 exec_lo, exec_lo, s6
    dd 0xbe822007    ; 0a398: s_and_saveexec_b32 s2, s7
    dd 0xbfa50009    ; 0a39c: s_cbranch_execz 9
    dd 0xbfc00000    ; 0a3a0: s_wait_loadcnt 0x0
    dd 0xbf88ff83    ; 0a3a4: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e040280    ; 0a3a8: v_mov_b32_e32 v2, 0
    dd 0x7c9c023f    ; 0a3ac: v_cmp_ge_u32_e32 vcc_lo, s63, v1
    dd 0x020202c1    ; 0a3b0: v_cndmask_b32_e32 v1, -1, v1, vcc_lo
    dd 0xbf880f9f    ; 0a3b4: s_wait_alu depctr_va_vdst(0)
    dd 0xee068040, 0x00800000, 0x00000002    ; 0a3b8: global_store_b32 v2, v1, s[64:65]
    dd 0xbfc50000    ; 0a3c4: s_wait_xcnt 0x0
    dd 0x8c7e027e    ; 0a3c8: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbfc60000    ; 0a3cc: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 0a3d0: s_barrier_signal -1
    dd 0x8405813d    ; 0a3d4: s_lshl_b32 s5, s61, 1
    dd 0xbf870009    ; 0a3d8: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8104ff05, 0x000139fe    ; 0a3dc: s_add_co_i32 s4, s5, 0x139fe
    dd 0x8105ff05, 0x000136fe    ; 0a3e4: s_add_co_i32 s5, s5, 0x136fe
    dd 0xbfc00000    ; 0a3ec: s_wait_loadcnt 0x0
    dd 0xbf88ff83    ; 0a3f0: s_wait_alu depctr_vm_vsrc(0)
    dd 0xca100004, 0x01020005    ; 0a3f4: v_dual_mov_b32 v1, s4 :: v_dual_mov_b32 v2, s5
    dd 0xbf94ffff    ; 0a3fc: s_barrier_wait 0xffff
    dd 0xbf880f9f    ; 0a400: s_wait_alu depctr_va_vdst(0)
    dd 0xd8f00000, 0x02000002    ; 0a404: ds_load_u16 v2, v2
    dd 0xd8f00000, 0x01000001    ; 0a40c: ds_load_u16 v1, v1
    dd 0xbfc60001    ; 0a414: s_wait_dscnt 0x1
    dd 0x7e040502    ; 0a418: v_readfirstlane_b32 s2, v2
    dd 0xbfc60000    ; 0a41c: s_wait_dscnt 0x0
    dd 0x7e060501    ; 0a420: v_readfirstlane_b32 s3, v1
    dd 0x81020302    ; 0a424: s_add_co_i32 s2, s2, s3
    dd 0xbf870009    ; 0a428: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbf083f02    ; 0a42c: s_cmp_gt_u32 s2, s63
    dd 0x980380c1    ; 0a430: s_cselect_b32 s3, -1, 0
    dd 0x8b067e46    ; 0a434: s_and_b32 s6, s70, exec_lo
    dd 0xbfa10223    ; 0a438: s_cbranch_scc0 547
    dd 0x8f000301    ; 0a43c: s_nor_b32 s0, s1, s3
    dd 0xbf870009    ; 0a440: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe812000    ; 0a444: s_and_saveexec_b32 s1, s0
    dd 0xbfa508ba    ; 0a448: s_cbranch_execz 2234
    dd 0xd635000e, 0x04007c22    ; 0a44c: v_mad_u32 v14, s34, s62, v0
    dd 0x8100ff3e, 0x0001ffff    ; 0a454: s_add_co_i32 s0, s62, 0x1ffff
    dd 0xbe81653e    ; 0a45c: s_cvt_f32_u32 s1, s62
    dd 0x81823e80    ; 0a460: s_sub_co_i32 s2, 0, s62
    dd 0xca220080, 0x03000082    ; 0a464: v_dual_mov_b32 v3, 0 :: v_dual_lshlrev_b32 v0, 2, v0
    dd 0xbf8700a9    ; 0a46c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd6840001, 0x02010001    ; 0a470: v_s_rcp_f32 s1, s1
    dd 0xbf88ff83    ; 0a478: s_wait_alu depctr_vm_vsrc(0)
    dd 0x380200ff, 0x00011c00    ; 0a47c: v_or_b32_e32 v1, 0x11c00, v0
    dd 0x4a0400ff, 0x00011f00    ; 0a484: v_add_nc_u32_e32 v2, 0x11f00, v0
    dd 0x4a0800ff, 0x00011d80    ; 0a48c: v_add_nc_u32_e32 v4, 0x11d80, v0
    dd 0xbf870005    ; 0a494: s_delay_alu instid0(TRANS32_DEP_1)
    dd 0xa201ff01, 0x4f7ffffe    ; 0a498: s_mul_f32 s1, s1, 0x4f7ffffe
    dd 0xbf880f9f    ; 0a4a0: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d80000, 0x00000001    ; 0a4a4: ds_load_b32 v0, v1
    dd 0xd8d80000, 0x02000002    ; 0a4ac: ds_load_b32 v2, v2
    dd 0xd8d80000, 0x0f000004    ; 0a4b4: ds_load_b32 v15, v4
    dd 0xbe816701    ; 0a4bc: s_cvt_u32_f32 s1, s1
    dd 0xbf87049b    ; 0a4c0: s_delay_alu instid0(SALU_CYCLE_3) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x96020102    ; 0a4c4: s_mul_i32 s2, s2, s1
    dd 0x96820201    ; 0a4c8: s_mul_hi_u32 s2, s1, s2
    dd 0xbf870499    ; 0a4cc: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x81010201    ; 0a4d0: s_add_co_i32 s1, s1, s2
    dd 0x96810100    ; 0a4d4: s_mul_hi_u32 s1, s0, s1
    dd 0xbf8704b9    ; 0a4d8: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0x96023e01    ; 0a4dc: s_mul_i32 s2, s1, s62
    dd 0x81038101    ; 0a4e0: s_add_co_i32 s3, s1, 1
    dd 0x81800200    ; 0a4e4: s_sub_co_i32 s0, s0, s2
    dd 0x81823e00    ; 0a4e8: s_sub_co_i32 s2, s0, s62
    dd 0xbfc60002    ; 0a4ec: s_wait_dscnt 0x2
    dd 0xbf88ff8b    ; 0a4f0: s_wait_alu depctr_vm_vsrc(2)
    dd 0x30020081    ; 0a4f4: v_lshlrev_b32_e32 v1, 1, v0
    dd 0xbf093e00    ; 0a4f8: s_cmp_ge_u32 s0, s62
    dd 0x98010103    ; 0a4fc: s_cselect_b32 s1, s3, s1
    dd 0x98000002    ; 0a500: s_cselect_b32 s0, s2, s0
    dd 0xbf88ff83    ; 0a504: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a0802ff, 0x00013a00    ; 0a508: v_add_nc_u32_e32 v4, 0x13a00, v1
    dd 0xbf881f9f    ; 0a510: s_wait_alu depctr_va_vdst(1)
    dd 0xd8f07400, 0x05000001    ; 0a514: ds_load_u16 v5, v1 offset:29696
    dd 0x81028101    ; 0a51c: s_add_co_i32 s2, s1, 1
    dd 0xbf093e00    ; 0a520: s_cmp_ge_u32 s0, s62
    dd 0xbf880f9f    ; 0a524: s_wait_alu depctr_va_vdst(0)
    dd 0xd8f00000, 0x06000004    ; 0a528: ds_load_u16 v6, v4
    dd 0x98000102    ; 0a530: s_cselect_b32 s0, s2, s1
    dd 0xbf88ff83    ; 0a534: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd72c0004, 0x02021c00    ; 0a538: v_mul_lo_u32 v4, s0, v14
    dd 0xbfc60001    ; 0a540: s_wait_dscnt 0x1
    dd 0xbf870091    ; 0a544: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf550091, 0x00040102, 0x05000504    ; 0a548: v_dual_lshrrev_b32 v4, 17, v4 :: v_dual_add_nc_u32 v5, v2, v5
    dd 0xcf552084, 0x0005008f, 0x10400502    ; 0a554: v_dual_lshrrev_b32 v2, 4, v5 :: v_dual_bitop2_b32 v16, 15, v5 bitop3:0x40
    dd 0xbfc60000    ; 0a560: s_wait_dscnt 0x0
    dd 0xbf870091    ; 0a564: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a040d02    ; 0a568: v_add_nc_u32_e32 v2, v2, v6
    dd 0xd6fa000c, 0x00e9ff02, 0x000000d0    ; 0a56c: v_mad_nc_u64_u32 v[12:13], v2, 0xd0, s[58:59]
    dd 0xbe84007e    ; 0a578: s_mov_b32 s4, exec_lo
    dd 0x7d942080    ; 0a57c: v_cmpx_eq_u32_e32 0, v16
    dd 0xbfa5006f    ; 0a580: s_cbranch_execz 111
    dd 0x4a0202ff, 0x00013400    ; 0a584: v_add_nc_u32_e32 v1, 0x13400, v1
    dd 0xbf880f9f    ; 0a58c: s_wait_alu depctr_va_vdst(0)
    dd 0xd8f00000, 0x01000001    ; 0a590: ds_load_u16 v1, v1
    dd 0xbfc60000    ; 0a598: s_wait_dscnt 0x0
    dd 0x4c100b01    ; 0a59c: v_sub_nc_u32_e32 v8, v1, v5
    dd 0xbf870001    ; 0a5a0: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7c981090    ; 0a5a4: v_cmp_gt_u32_e32 vcc_lo, 16, v8
    dd 0xbf88ff83    ; 0a5a8: s_wait_alu depctr_vm_vsrc(0)
    dd 0x26021090    ; 0a5ac: v_min_u32_e32 v1, 16, v8
    dd 0xbf880f9f    ; 0a5b0: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x00000000, 0x0000000c    ; 0a5b4: global_store_b128 v[12:13], v[0:3], off
    dd 0xbfc50000    ; 0a5c0: s_wait_xcnt 0x0
    dd 0x8b7e6a7e    ; 0a5c4: s_and_b32 exec_lo, exec_lo, vcc_lo
    dd 0xbfa5005d    ; 0a5c8: s_cbranch_execz 93
    dd 0xbf88ff83    ; 0a5cc: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a000283    ; 0a5d0: v_add_nc_u32_e32 v0, 3, v1
    dd 0xbf8700a1    ; 0a5d4: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x3612009c    ; 0a5d8: v_and_b32_e32 v9, 28, v0
    dd 0xbe80007e    ; 0a5dc: s_mov_b32 s0, exec_lo
    dd 0x7d980309    ; 0a5e0: v_cmpx_gt_u32_e32 v9, v1
    dd 0xbfa50022    ; 0a5e4: s_cbranch_execz 34
    dd 0x4c0a0309    ; 0a5e8: v_sub_nc_u32_e32 v5, v9, v1
    dd 0x7c981090    ; 0a5ec: v_cmp_gt_u32_e32 vcc_lo, 16, v8
    dd 0x7e020280    ; 0a5f0: v_mov_b32_e32 v1, 0
    dd 0xbe810080    ; 0a5f4: s_mov_b32 s1, 0
    dd 0x02001090    ; 0a5f8: v_cndmask_b32_e32 v0, 16, v8, vcc_lo
    dd 0xbf870091    ; 0a5fc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x30000082    ; 0a600: v_lshlrev_b32_e32 v0, 2, v0
    dd 0xd6fa0006, 0x0401ff02, 0x000000d0    ; 0a604: v_mad_nc_u64_u32 v[6:7], v2, 0xd0, v[0:1]
    dd 0xbf870091    ; 0a610: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x500c0c3a    ; 0a614: v_add_nc_u64_e32 v[6:7], s[58:59], v[6:7]
    dd 0x500c0cff, 0x00000050    ; 0a618: v_add_nc_u64_e32 v[6:7], 0x50, v[6:7]
    dd 0xbf880f9f    ; 0a620: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850002    ; 0a624: s_clause 0x2
    dd 0xee06807c, 0x02000000, 0xffffc006    ; 0a628: global_store_b32 v[6:7], v4, off offset:-64
    dd 0xee06807c, 0x00800000, 0x00000006    ; 0a634: global_store_b32 v[6:7], v1, off
    dd 0xee06807c, 0x00800000, 0x00004006    ; 0a640: global_store_b32 v[6:7], v1, off offset:64
    dd 0xbfc50000    ; 0a64c: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 0a650: s_wait_alu depctr_vm_vsrc(0)
    dd 0x500c0c84    ; 0a654: v_add_nc_u64_e32 v[6:7], 4, v[6:7]
    dd 0x4a0a0ac1    ; 0a658: v_add_nc_u32_e32 v5, -1, v5
    dd 0xbf8704a1    ; 0a65c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x7c940a80    ; 0a660: v_cmp_eq_u32_e32 vcc_lo, 0, v5
    dd 0x8c01016a    ; 0a664: s_or_b32 s1, vcc_lo, s1
    dd 0x917e017e    ; 0a668: s_and_not1_b32 exec_lo, exec_lo, s1
    dd 0xbfa6ffec    ; 0a66c: s_cbranch_execnz 65516
    dd 0x8c7e007e    ; 0a670: s_or_b32 exec_lo, exec_lo, s0
    dd 0x7c981290    ; 0a674: v_cmp_gt_u32_e32 vcc_lo, 16, v9
    dd 0x8b7e6a7e    ; 0a678: s_and_b32 exec_lo, exec_lo, vcc_lo
    dd 0xbfa50030    ; 0a67c: s_cbranch_execz 48
    dd 0xcf210104, 0x000000c4, 0x11000905    ; 0a680: v_dual_mov_b32 v5, v4 :: v_dual_add_nc_u32 v17, -4, v9
    dd 0x7e0c0304    ; 0a68c: v_mov_b32_e32 v6, v4
    dd 0x7c981090    ; 0a690: v_cmp_gt_u32_e32 vcc_lo, 16, v8
    dd 0xcf208104, 0x00000080, 0x01000007    ; 0a694: v_dual_mov_b32 v7, v4 :: v_dual_mov_b32 v1, 0
    dd 0xbe800080    ; 0a6a0: s_mov_b32 s0, 0
    dd 0xbf8704c9    ; 0a6a4: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_3) | instid1(SALU_CYCLE_1)
    dd 0xbe810000    ; 0a6a8: s_mov_b32 s1, s0
    dd 0x02001090    ; 0a6ac: v_cndmask_b32_e32 v0, 16, v8, vcc_lo
    dd 0xbe820000    ; 0a6b0: s_mov_b32 s2, s0
    dd 0xbe830000    ; 0a6b4: s_mov_b32 s3, s0
    dd 0x7e143a02    ; 0a6b8: v_mov_b64_e32 v[10:11], s[2:3]
    dd 0x7e103a00    ; 0a6bc: v_mov_b64_e32 v[8:9], s[0:1]
    dd 0xd6460000, 0x02310500    ; 0a6c0: v_lshl_add_u32 v0, v0, 2, 12
    dd 0xbf870091    ; 0a6c8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x360000ff, 0x000000f0    ; 0a6cc: v_and_b32_e32 v0, 0xf0, v0
    dd 0xd6fa0000, 0x0401ff02, 0x000000d0    ; 0a6d4: v_mad_nc_u64_u32 v[0:1], v2, 0xd0, v[0:1]
    dd 0xbf870091    ; 0a6e0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x5000003a    ; 0a6e4: v_add_nc_u64_e32 v[0:1], s[58:59], v[0:1]
    dd 0x500000ff, 0x00000050    ; 0a6e8: v_add_nc_u64_e32 v[0:1], 0x50, v[0:1]
    dd 0xbf880f9f    ; 0a6f0: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850002    ; 0a6f4: s_clause 0x2
    dd 0xee07407c, 0x02000000, 0xffffc000    ; 0a6f8: global_store_b128 v[0:1], v[4:7], off offset:-64
    dd 0xee07407c, 0x04000000, 0x00000000    ; 0a704: global_store_b128 v[0:1], v[8:11], off
    dd 0xee07407c, 0x04000000, 0x00004000    ; 0a710: global_store_b128 v[0:1], v[8:11], off offset:64
    dd 0xbfc50000    ; 0a71c: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 0a720: s_wait_alu depctr_vm_vsrc(0)
    dd 0x50000090    ; 0a724: v_add_nc_u64_e32 v[0:1], 16, v[0:1]
    dd 0x4a222284    ; 0a728: v_add_nc_u32_e32 v17, 4, v17
    dd 0xbf8704a1    ; 0a72c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x7c92228b    ; 0a730: v_cmp_lt_u32_e32 vcc_lo, 11, v17
    dd 0x8c00006a    ; 0a734: s_or_b32 s0, vcc_lo, s0
    dd 0x917e007e    ; 0a738: s_and_not1_b32 exec_lo, exec_lo, s0
    dd 0xbfa6ffec    ; 0a73c: s_cbranch_execnz 65516
    dd 0x8c7e047e    ; 0a740: s_or_b32 exec_lo, exec_lo, s4
    dd 0xbf88ff83    ; 0a744: s_wait_alu depctr_vm_vsrc(0)
    dd 0x30042082    ; 0a748: v_lshlrev_b32_e32 v2, 2, v16
    dd 0xbf870001    ; 0a74c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x5000050c    ; 0a750: v_add_nc_u64_e32 v[0:1], v[12:13], v[2:3]
    dd 0xbf880f9f    ; 0a754: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850002    ; 0a758: s_clause 0x2
    dd 0xee06807c, 0x02000000, 0x00001000    ; 0a75c: global_store_b32 v[0:1], v4, off offset:16
    dd 0xee06807c, 0x07800000, 0x00005000    ; 0a768: global_store_b32 v[0:1], v15, off offset:80
    dd 0xee06807c, 0x07000000, 0x00009000    ; 0a774: global_store_b32 v[0:1], v14, off offset:144
    dd 0xbfb60003    ; 0a780: s_sendmsg sendmsg(MSG_DEALLOC_VGPRS)
    dd 0xbfb00000    ; 0a784: s_endpgm
    dd 0xbe804ec1    ; 0a788: s_barrier_signal -1
    dd 0xbf94ffff    ; 0a78c: s_barrier_wait 0xffff
    dd 0xbe92007e    ; 0a790: s_mov_b32 s18, exec_lo
    dd 0x7d880048    ; 0a794: v_cmpx_gt_i32_e32 s72, v0
    dd 0xbfa50635    ; 0a798: s_cbranch_execz 1589
    dd 0xbf88ff83    ; 0a79c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf408022, 0x00000080, 0x10000002    ; 0a7a0: v_dual_add_nc_u32 v2, s34, v0 :: v_dual_mov_b32 v16, 0
    dd 0x7e220280    ; 0a7ac: v_mov_b32_e32 v17, 0
    dd 0xbe950080    ; 0a7b0: s_mov_b32 s21, 0
    dd 0xbf870002    ; 0a7b4: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd6fa000e, 0x02007b02    ; 0a7b8: v_mad_nc_u64_u32 v[14:15], v2, s61, 0
    dd 0xbe940015    ; 0a7c0: s_mov_b32 s20, s21
    dd 0xbe960015    ; 0a7c4: s_mov_b32 s22, s21
    dd 0xbe970015    ; 0a7c8: s_mov_b32 s23, s21
    dd 0xbe980015    ; 0a7cc: s_mov_b32 s24, s21
    dd 0xbe990015    ; 0a7d0: s_mov_b32 s25, s21
    dd 0x3410049f    ; 0a7d4: v_ashrrev_i32_e32 v8, 31, v2
    dd 0x7e043a14    ; 0a7d8: v_mov_b64_e32 v[2:3], s[20:21]
    dd 0x7e083a16    ; 0a7dc: v_mov_b64_e32 v[4:5], s[22:23]
    dd 0x7e0c3a18    ; 0a7e0: v_mov_b64_e32 v[6:7], s[24:25]
    dd 0xbf870114    ; 0a7e4: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd635000f, 0x043c7b08    ; 0a7e8: v_mad_u32 v15, v8, s61, v15
    dd 0x7e183b06    ; 0a7f0: v_mov_b64_e32 v[12:13], v[6:7]
    dd 0xbf870224    ; 0a7f4: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0x7e143b04    ; 0a7f8: v_mov_b64_e32 v[10:11], v[4:5]
    dd 0x7e103b02    ; 0a7fc: v_mov_b64_e32 v[8:9], v[2:3]
    dd 0xd652000e, 0x00c9050e    ; 0a800: v_lshl_add_u64 v[14:15], v[14:15], 2, s[50:51]
    dd 0xbfa0002a    ; 0a808: s_branch 42
    dd 0x8c7e167e    ; 0a80c: s_or_b32 exec_lo, exec_lo, s22
    dd 0xd5010014, 0x01a90280    ; 0a810: v_cndmask_b32_e64 v20, 0, 1, vcc_lo
    dd 0x7c942685    ; 0a818: v_cmp_eq_u32_e32 vcc_lo, 5, v19
    dd 0xd44a0001, 0x02022684    ; 0a81c: v_cmp_eq_u32_e64 s1, 4, v19
    dd 0xd44a0002, 0x02022683    ; 0a824: v_cmp_eq_u32_e64 s2, 3, v19
    dd 0xd44a0003, 0x02022682    ; 0a82c: v_cmp_eq_u32_e64 s3, 2, v19
    dd 0xd44a0004, 0x02022681    ; 0a834: v_cmp_eq_u32_e64 s4, 1, v19
    dd 0xd44a0005, 0x02022680    ; 0a83c: v_cmp_eq_u32_e64 s5, 0, v19
    dd 0x4a262911    ; 0a844: v_add_nc_u32_e32 v19, v17, v20
    dd 0xcf24910d, 0x6a12010c, 0x0c01120d    ; 0a848: v_dual_cndmask_b32 v13, v13, v18, vcc_lo :: v_dual_cndmask_b32 v12, v12, v18, s1
    dd 0xcf24910b, 0x0212010a, 0x0a03120b    ; 0a854: v_dual_cndmask_b32 v11, v11, v18, s2 :: v_dual_cndmask_b32 v10, v10, v18, s3
    dd 0xbf870004    ; 0a860: s_delay_alu instid0(VALU_DEP_4)
    dd 0xcf249109, 0x04120108, 0x08051209    ; 0a864: v_dual_cndmask_b32 v9, v9, v18, s4 :: v_dual_cndmask_b32 v8, v8, v18, s5
    dd 0xd5010007, 0x01a82907    ; 0a870: v_cndmask_b32_e64 v7, v7, s20, vcc_lo
    dd 0xd5010006, 0x00042906    ; 0a878: v_cndmask_b32_e64 v6, v6, s20, s1
    dd 0xd5010005, 0x00082905    ; 0a880: v_cndmask_b32_e64 v5, v5, s20, s2
    dd 0xd5010004, 0x000c2904    ; 0a888: v_cndmask_b32_e64 v4, v4, s20, s3
    dd 0xd5010003, 0x00102903    ; 0a890: v_cndmask_b32_e64 v3, v3, s20, s4
    dd 0xd5010002, 0x00142902    ; 0a898: v_cndmask_b32_e64 v2, v2, s20, s5
    dd 0x8c7e137e    ; 0a8a0: s_or_b32 exec_lo, exec_lo, s19
    dd 0x81148114    ; 0a8a4: s_add_co_i32 s20, s20, 1
    dd 0x7e220313    ; 0a8a8: v_mov_b32_e32 v17, v19
    dd 0xbf073d14    ; 0a8ac: s_cmp_lg_u32 s20, s61
    dd 0xbfa10545    ; 0a8b0: s_cbranch_scc0 1349
    dd 0xbf870001    ; 0a8b4: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7c9a223e    ; 0a8b8: v_cmp_ne_u32_e32 vcc_lo, s62, v17
    dd 0x4a2422c1    ; 0a8bc: v_add_nc_u32_e32 v18, -1, v17
    dd 0x84828214    ; 0a8c0: s_lshl_b64 s[2:3], s[20:21], 2
    dd 0x7e26023e    ; 0a8c4: v_mov_b32_e32 v19, s62
    dd 0xbf88ff83    ; 0a8c8: s_wait_alu depctr_vm_vsrc(0)
    dd 0x50281c02    ; 0a8cc: v_add_nc_u64_e32 v[20:21], s[2:3], v[14:15]
    dd 0xa9820230    ; 0a8d0: s_add_nc_u64 s[2:3], s[48:49], s[2:3]
    dd 0xd44a0001, 0x02022481    ; 0a8d4: v_cmp_eq_u32_e64 s1, 1, v18
    dd 0xbf887f9f    ; 0a8dc: s_wait_alu depctr_va_vdst(7)
    dd 0xee050002, 0x00000016, 0x00000010    ; 0a8e0: global_load_b32 v22, v16, s[2:3]
    dd 0xbfc50000    ; 0a8ec: s_wait_xcnt 0x0
    dd 0xd44a0002, 0x02022482    ; 0a8f0: v_cmp_eq_u32_e64 s2, 2, v18
    dd 0xd44a0003, 0x02022483    ; 0a8f8: v_cmp_eq_u32_e64 s3, 3, v18
    dd 0xbf883f9f    ; 0a900: s_wait_alu depctr_va_vdst(3)
    dd 0xee05007c, 0x00000014, 0x00000014    ; 0a904: global_load_b32 v20, v[20:21], off
    dd 0xd44a0004, 0x02022484    ; 0a910: v_cmp_eq_u32_e64 s4, 4, v18
    dd 0xd44a0005, 0x02022485    ; 0a918: v_cmp_eq_u32_e64 s5, 5, v18
    dd 0xd5010012, 0x00061308    ; 0a920: v_cndmask_b32_e64 v18, v8, v9, s1
    dd 0xbf870091    ; 0a928: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010012, 0x000a1512    ; 0a92c: v_cndmask_b32_e64 v18, v18, v10, s2
    dd 0xd5010012, 0x000e1712    ; 0a934: v_cndmask_b32_e64 v18, v18, v11, s3
    dd 0xbf8700a1    ; 0a93c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd5010012, 0x00121912    ; 0a940: v_cndmask_b32_e64 v18, v18, v12, s4
    dd 0xbfc00000    ; 0a948: s_wait_loadcnt 0x0
    dd 0xcf244112, 0x050d0114, 0x12001615    ; 0a94c: v_dual_cndmask_b32 v21, v18, v13, s5 :: v_dual_add_f32 v18, v20, v22
    dd 0xbf8704a1    ; 0a958: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xd4140001, 0x02022b12    ; 0a95c: v_cmp_gt_f32_e64 s1, v18, v21
    dd 0x8c01016a    ; 0a964: s_or_b32 s1, vcc_lo, s1
    dd 0xbe932001    ; 0a968: s_and_saveexec_b32 s19, s1
    dd 0xbfa5ffcc    ; 0a96c: s_cbranch_execz 65484
    dd 0x7c88223e    ; 0a970: v_cmp_gt_i32_e32 vcc_lo, s62, v17
    dd 0xd4430001, 0x0202223e    ; 0a974: v_cmp_le_i32_e64 s1, s62, v17
    dd 0xbf870091    ; 0a97c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5227c13, 0x00062280    ; 0a980: v_subrev_co_ci_u32_e64 v19, null, 0, v17, s1
    dd 0xd4410001, 0x02022680    ; 0a988: v_cmp_lt_i32_e64 s1, 0, v19
    dd 0xbf88ff83    ; 0a990: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a2826c1    ; 0a994: v_add_nc_u32_e32 v20, -1, v19
    dd 0xbf870001    ; 0a998: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd44a0002, 0x02022881    ; 0a99c: v_cmp_eq_u32_e64 s2, 1, v20
    dd 0xd44a0003, 0x02022882    ; 0a9a4: v_cmp_eq_u32_e64 s3, 2, v20
    dd 0xd44a0004, 0x02022883    ; 0a9ac: v_cmp_eq_u32_e64 s4, 3, v20
    dd 0xd44a0005, 0x02022884    ; 0a9b4: v_cmp_eq_u32_e64 s5, 4, v20
    dd 0xd44a0006, 0x02022885    ; 0a9bc: v_cmp_eq_u32_e64 s6, 5, v20
    dd 0xd5010014, 0x000a1308    ; 0a9c4: v_cndmask_b32_e64 v20, v8, v9, s2
    dd 0xbf870091    ; 0a9cc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010014, 0x000e1514    ; 0a9d0: v_cndmask_b32_e64 v20, v20, v10, s3
    dd 0xd5010014, 0x00121714    ; 0a9d8: v_cndmask_b32_e64 v20, v20, v11, s4
    dd 0xbf870091    ; 0a9e0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010014, 0x00161914    ; 0a9e4: v_cndmask_b32_e64 v20, v20, v12, s5
    dd 0xd5010014, 0x001a1b14    ; 0a9ec: v_cndmask_b32_e64 v20, v20, v13, s6
    dd 0xbf8704a1    ; 0a9f4: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xd4140002, 0x02022912    ; 0a9f8: v_cmp_gt_f32_e64 s2, v18, v20
    dd 0x8b010201    ; 0aa00: s_and_b32 s1, s1, s2
    dd 0xbe962001    ; 0aa04: s_and_saveexec_b32 s22, s1
    dd 0xbfa5ff80    ; 0aa08: s_cbranch_execz 65408
    dd 0xbe970080    ; 0aa0c: s_mov_b32 s23, 0
    dd 0x7e280313    ; 0aa10: v_mov_b32_e32 v20, v19
    dd 0xbf870001    ; 0aa14: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4a2628c1    ; 0aa18: v_add_nc_u32_e32 v19, -1, v20
    dd 0xd44a0001, 0x02022885    ; 0aa1c: v_cmp_eq_u32_e64 s1, 5, v20
    dd 0xd44a0002, 0x02022884    ; 0aa24: v_cmp_eq_u32_e64 s2, 4, v20
    dd 0xd44a0003, 0x02022883    ; 0aa2c: v_cmp_eq_u32_e64 s3, 3, v20
    dd 0xd44a0004, 0x02022882    ; 0aa34: v_cmp_eq_u32_e64 s4, 2, v20
    dd 0xd44a0005, 0x02022881    ; 0aa3c: v_cmp_eq_u32_e64 s5, 1, v20
    dd 0xd44a0006, 0x02022880    ; 0aa44: v_cmp_eq_u32_e64 s6, 0, v20
    dd 0xd44c0007, 0x02022882    ; 0aa4c: v_cmp_gt_u32_e64 s7, 2, v20
    dd 0x4a2828c2    ; 0aa54: v_add_nc_u32_e32 v20, -2, v20
    dd 0xd44a0008, 0x02022681    ; 0aa58: v_cmp_eq_u32_e64 s8, 1, v19
    dd 0xd44a0009, 0x02022682    ; 0aa60: v_cmp_eq_u32_e64 s9, 2, v19
    dd 0xd44a000a, 0x02022683    ; 0aa68: v_cmp_eq_u32_e64 s10, 3, v19
    dd 0xd44a000b, 0x02022684    ; 0aa70: v_cmp_eq_u32_e64 s11, 4, v19
    dd 0xd44a000c, 0x02022685    ; 0aa78: v_cmp_eq_u32_e64 s12, 5, v19
    dd 0xd44a000d, 0x02022881    ; 0aa80: v_cmp_eq_u32_e64 s13, 1, v20
    dd 0xd44a000e, 0x02022882    ; 0aa88: v_cmp_eq_u32_e64 s14, 2, v20
    dd 0xd44a000f, 0x02022883    ; 0aa90: v_cmp_eq_u32_e64 s15, 3, v20
    dd 0xd44a0010, 0x02022884    ; 0aa98: v_cmp_eq_u32_e64 s16, 4, v20
    dd 0xd44a0011, 0x02022885    ; 0aaa0: v_cmp_eq_u32_e64 s17, 5, v20
    dd 0xcf249108, 0x08090102, 0x15080314    ; 0aaa8: v_dual_cndmask_b32 v20, v8, v9, s8 :: v_dual_cndmask_b32 v21, v2, v3, s8
    dd 0xbf870091    ; 0aab4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf249114, 0x090a0115, 0x15090414    ; 0aab8: v_dual_cndmask_b32 v20, v20, v10, s9 :: v_dual_cndmask_b32 v21, v21, v4, s9
    dd 0xcf249114, 0x0a0b0115, 0x150a0514    ; 0aac4: v_dual_cndmask_b32 v20, v20, v11, s10 :: v_dual_cndmask_b32 v21, v21, v5, s10
    dd 0xbf870091    ; 0aad0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf249114, 0x0b0c0115, 0x150b0614    ; 0aad4: v_dual_cndmask_b32 v20, v20, v12, s11 :: v_dual_cndmask_b32 v21, v21, v6, s11
    dd 0xcf249114, 0x0c0d0115, 0x150c0714    ; 0aae0: v_dual_cndmask_b32 v20, v20, v13, s12 :: v_dual_cndmask_b32 v21, v21, v7, s12
    dd 0xbf870231    ; 0aaec: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_4)
    dd 0xcf24910d, 0x0114010c, 0x0c02140d    ; 0aaf0: v_dual_cndmask_b32 v13, v13, v20, s1 :: v_dual_cndmask_b32 v12, v12, v20, s2
    dd 0xcf24910b, 0x0314010a, 0x0a04140b    ; 0aafc: v_dual_cndmask_b32 v11, v11, v20, s3 :: v_dual_cndmask_b32 v10, v10, v20, s4
    dd 0xcf249109, 0x05140108, 0x08061409    ; 0ab08: v_dual_cndmask_b32 v9, v9, v20, s5 :: v_dual_cndmask_b32 v8, v8, v20, s6
    dd 0xcf249107, 0x01150106, 0x06021507    ; 0ab14: v_dual_cndmask_b32 v7, v7, v21, s1 :: v_dual_cndmask_b32 v6, v6, v21, s2
    dd 0xcf249105, 0x03150104, 0x04041505    ; 0ab20: v_dual_cndmask_b32 v5, v5, v21, s3 :: v_dual_cndmask_b32 v4, v4, v21, s4
    dd 0xcf249103, 0x05150102, 0x02061503    ; 0ab2c: v_dual_cndmask_b32 v3, v3, v21, s5 :: v_dual_cndmask_b32 v2, v2, v21, s6
    dd 0xbf870094    ; 0ab38: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010014, 0x00361308    ; 0ab3c: v_cndmask_b32_e64 v20, v8, v9, s13
    dd 0xd5010014, 0x003a1514    ; 0ab44: v_cndmask_b32_e64 v20, v20, v10, s14
    dd 0xbf870091    ; 0ab4c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010014, 0x003e1714    ; 0ab50: v_cndmask_b32_e64 v20, v20, v11, s15
    dd 0xd5010014, 0x00421914    ; 0ab58: v_cndmask_b32_e64 v20, v20, v12, s16
    dd 0xbf870091    ; 0ab60: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010014, 0x00461b14    ; 0ab64: v_cndmask_b32_e64 v20, v20, v13, s17
    dd 0xd41b0001, 0x02022912    ; 0ab6c: v_cmp_ngt_f32_e64 s1, v18, v20
    dd 0x8c010107    ; 0ab74: s_or_b32 s1, s7, s1
    dd 0xbf870499    ; 0ab78: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8b01017e    ; 0ab7c: s_and_b32 s1, exec_lo, s1
    dd 0x8c171701    ; 0ab80: s_or_b32 s23, s1, s23
    dd 0xbf870009    ; 0ab84: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x917e177e    ; 0ab88: s_and_not1_b32 exec_lo, exec_lo, s23
    dd 0xbfa6ffa0    ; 0ab8c: s_cbranch_execnz 65440
    dd 0x8c7e177e    ; 0ab90: s_or_b32 exec_lo, exec_lo, s23
    dd 0xbfa0ff1d    ; 0ab94: s_branch 65309
    dd 0xbe832000    ; 0ab98: s_and_saveexec_b32 s3, s0
    dd 0xbfa50020    ; 0ab9c: s_cbranch_execz 32
    dd 0xbf88ff83    ; 0aba0: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd71f0001, 0x0201007e    ; 0aba4: v_mbcnt_lo_u32_b32 v1, exec_lo, 0
    dd 0xbe86007e    ; 0abac: s_mov_b32 s6, exec_lo
    dd 0xbe85007e    ; 0abb0: s_mov_b32 s5, exec_lo
    dd 0xbf870001    ; 0abb4: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d940280    ; 0abb8: v_cmpx_eq_u32_e32 0, v1
    dd 0xbfa50008    ; 0abbc: s_cbranch_execz 8
    dd 0x7e040280    ; 0abc0: v_mov_b32_e32 v2, 0
    dd 0xbe861806    ; 0abc4: s_bcnt1_i32_b32 s6, s6
    dd 0xbf870009    ; 0abc8: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x7e060206    ; 0abcc: v_mov_b32_e32 v3, s6
    dd 0xbf880f9f    ; 0abd0: s_wait_alu depctr_va_vdst(0)
    dd 0xee0d4034, 0x01980002, 0x00000002    ; 0abd4: global_atomic_add_u32 v2, v2, v3, s[52:53] th:TH_ATOMIC_RETURN scope:SCOPE_DEV
    dd 0xbfc50000    ; 0abe0: s_wait_xcnt 0x0
    dd 0x8c7e057e    ; 0abe4: s_or_b32 exec_lo, exec_lo, s5
    dd 0xbfc00000    ; 0abe8: s_wait_loadcnt 0x0
    dd 0x7e0a0502    ; 0abec: v_readfirstlane_b32 s5, v2
    dd 0xbf88ff83    ; 0abf0: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e0402ff, 0x0004b400    ; 0abf4: v_mov_b32_e32 v2, 0x4b400
    dd 0x8106c102    ; 0abfc: s_add_co_i32 s6, s2, -1
    dd 0x4a020205    ; 0ac00: v_add_nc_u32_e32 v1, s5, v1
    dd 0xbf870001    ; 0ac04: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7c940206    ; 0ac08: v_cmp_eq_u32_e32 vcc_lo, s6, v1
    dd 0xd5010001, 0x01a90280    ; 0ac0c: v_cndmask_b32_e64 v1, 0, 1, vcc_lo
    dd 0xbf880f9f    ; 0ac14: s_wait_alu depctr_va_vdst(0)
    dd 0xd8340000, 0x00000102    ; 0ac18: ds_store_b32 v2, v1
    dd 0x8c7e037e    ; 0ac20: s_or_b32 exec_lo, exec_lo, s3
    dd 0xbfc90000    ; 0ac24: s_wait_storecnt_dscnt 0x0
    dd 0xbe804ec1    ; 0ac28: s_barrier_signal -1
    dd 0xbf88ff83    ; 0ac2c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e0202ff, 0x0004b400    ; 0ac30: v_mov_b32_e32 v1, 0x4b400
    dd 0xbf94ffff    ; 0ac38: s_barrier_wait 0xffff
    dd 0xbf880f9f    ; 0ac3c: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d80000, 0x01000001    ; 0ac40: ds_load_b32 v1, v1
    dd 0xbfc60000    ; 0ac48: s_wait_dscnt 0x0
    dd 0x7c940280    ; 0ac4c: v_cmp_eq_u32_e32 vcc_lo, 0, v1
    dd 0xbfa3f873    ; 0ac50: s_cbranch_vccz 63603
    dd 0xbfa006b7    ; 0ac54: s_branch 1719
    dd 0xbe820080    ; 0ac58: s_mov_b32 s2, 0
    dd 0xbe832000    ; 0ac5c: s_and_saveexec_b32 s3, s0
    dd 0xbfa5057d    ; 0ac60: s_cbranch_execz 1405
    dd 0xbf88ff83    ; 0ac64: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e020280    ; 0ac68: v_mov_b32_e32 v1, 0
    dd 0xbf04813d    ; 0ac6c: s_cmp_lt_i32 s61, 1
    dd 0xbfa20012    ; 0ac70: s_cbranch_scc1 18
    dd 0xbe8400ff, 0x00013700    ; 0ac74: s_mov_b32 s4, 0x13700
    dd 0xbe85003d    ; 0ac7c: s_mov_b32 s5, s61
    dd 0xbf870009    ; 0ac80: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8105c105    ; 0ac84: s_add_co_i32 s5, s5, -1
    dd 0xbfc00000    ; 0ac88: s_wait_loadcnt 0x0
    dd 0x7e040204    ; 0ac8c: v_mov_b32_e32 v2, s4
    dd 0x81048204    ; 0ac90: s_add_co_i32 s4, s4, 2
    dd 0xbf068005    ; 0ac94: s_cmp_eq_u32 s5, 0
    dd 0xbf880f9f    ; 0ac98: s_wait_alu depctr_va_vdst(0)
    dd 0xd8f00000, 0x03000002    ; 0ac9c: ds_load_u16 v3, v2
    dd 0xd87c0300, 0x00000102    ; 0aca4: ds_store_b16 v2, v1 offset:768
    dd 0xbfc60001    ; 0acac: s_wait_dscnt 0x1
    dd 0xbf88ff83    ; 0acb0: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a020701    ; 0acb4: v_add_nc_u32_e32 v1, v1, v3
    dd 0xbfa1fff1    ; 0acb8: s_cbranch_scc0 65521
    dd 0x8b077e0c    ; 0acbc: s_and_b32 s7, s12, exec_lo
    dd 0x8c7e037e    ; 0acc0: s_or_b32 exec_lo, exec_lo, s3
    dd 0xbfa0fd01    ; 0acc4: s_branch 64769
    dd 0x8b6a037e    ; 0acc8: s_and_b32 vcc_lo, exec_lo, s3
    dd 0xbfa40691    ; 0accc: s_cbranch_vccnz 1681
    dd 0xbf04ff1a, 0x00000101    ; 0acd0: s_cmp_lt_i32 s26, 0x101
    dd 0x960d3c3e    ; 0acd8: s_mul_i32 s13, s62, s60
    dd 0x96063d21    ; 0acdc: s_mul_i32 s6, s33, s61
    dd 0xbe870080    ; 0ace0: s_mov_b32 s7, 0
    dd 0xbe81653e    ; 0ace4: s_cvt_f32_u32 s1, s62
    dd 0x980c80c1    ; 0ace8: s_cselect_b32 s12, -1, 0
    dd 0xbf0aff02, 0x000001c9    ; 0acec: s_cmp_lt_u32 s2, 0x1c9
    dd 0xbf870009    ; 0acf4: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xd6840001, 0x02010001    ; 0acf8: v_s_rcp_f32 s1, s1
    dd 0x980e80c1    ; 0ad00: s_cselect_b32 s14, -1, 0
    dd 0xbf04ff0d, 0x00000601    ; 0ad04: s_cmp_lt_i32 s13, 0x601
    dd 0x980f80c1    ; 0ad0c: s_cselect_b32 s15, -1, 0
    dd 0x84828206    ; 0ad10: s_lshl_b64 s[2:3], s[6:7], 2
    dd 0x8106ff3e, 0x0001ffff    ; 0ad14: s_add_co_i32 s6, s62, 0x1ffff
    dd 0x81873e80    ; 0ad1c: s_sub_co_i32 s7, 0, s62
    dd 0x8b0c0f0c    ; 0ad20: s_and_b32 s12, s12, s15
    dd 0xa98a020a    ; 0ad24: s_add_nc_u64 s[10:11], s[10:11], s[2:3]
    dd 0x8b0e0e0c    ; 0ad28: s_and_b32 s14, s12, s14
    dd 0xa201ff01, 0x4f7ffffe    ; 0ad2c: s_mul_f32 s1, s1, 0x4f7ffffe
    dd 0xbf87059b    ; 0ad34: s_delay_alu instid0(SALU_CYCLE_3) | instskip(NEXT) | instid1(SALU_CYCLE_3)
    dd 0xbe816701    ; 0ad38: s_cvt_u32_f32 s1, s1
    dd 0x96070107    ; 0ad3c: s_mul_i32 s7, s7, s1
    dd 0xbf870499    ; 0ad40: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x96870701    ; 0ad44: s_mul_hi_u32 s7, s1, s7
    dd 0x81010701    ; 0ad48: s_add_co_i32 s1, s1, s7
    dd 0xbf870499    ; 0ad4c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x96810106    ; 0ad50: s_mul_hi_u32 s1, s6, s1
    dd 0x96073e01    ; 0ad54: s_mul_i32 s7, s1, s62
    dd 0x810c8101    ; 0ad58: s_add_co_i32 s12, s1, 1
    dd 0x81860706    ; 0ad5c: s_sub_co_i32 s6, s6, s7
    dd 0xbf870009    ; 0ad60: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x81873e06    ; 0ad64: s_sub_co_i32 s7, s6, s62
    dd 0xbf093e06    ; 0ad68: s_cmp_ge_u32 s6, s62
    dd 0x9801010c    ; 0ad6c: s_cselect_b32 s1, s12, s1
    dd 0x98060607    ; 0ad70: s_cselect_b32 s6, s7, s6
    dd 0x81078101    ; 0ad74: s_add_co_i32 s7, s1, 1
    dd 0xbf093e06    ; 0ad78: s_cmp_ge_u32 s6, s62
    dd 0x980c0107    ; 0ad7c: s_cselect_b32 s12, s7, s1
    dd 0x8b017e0e    ; 0ad80: s_and_b32 s1, s14, exec_lo
    dd 0xbfa10538    ; 0ad84: s_cbranch_scc0 1336
    dd 0xbf04810d    ; 0ad88: s_cmp_lt_i32 s13, 1
    dd 0xbfa205fa    ; 0ad8c: s_cbranch_scc1 1530
    dd 0xbf88ff83    ; 0ad90: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd72c0001, 0x0202000c    ; 0ad94: v_mul_lo_u32 v1, s12, v0
    dd 0x30040082    ; 0ad9c: v_lshlrev_b32_e32 v2, 2, v0
    dd 0xa9820232    ; 0ada0: s_add_nc_u64 s[2:3], s[50:51], s[2:3]
    dd 0x7e060280    ; 0ada4: v_mov_b32_e32 v3, 0
    dd 0x84068a0c    ; 0ada8: s_lshl_b32 s6, s12, 10
    dd 0x381000ff, 0x00000300    ; 0adac: v_or_b32_e32 v8, 0x300, v0
    dd 0xbe870080    ; 0adb4: s_mov_b32 s7, 0
    dd 0x381200ff, 0x00000200    ; 0adb8: v_or_b32_e32 v9, 0x200, v0
    dd 0x50080436    ; 0adc0: v_add_nc_u64_e32 v[4:5], s[54:55], v[2:3]
    dd 0x500c0438    ; 0adc4: v_add_nc_u64_e32 v[6:7], s[56:57], v[2:3]
    dd 0xd72c000a, 0x0202100c    ; 0adc8: v_mul_lo_u32 v10, s12, v8
    dd 0xbe8e0080    ; 0add0: s_mov_b32 s14, 0
    dd 0xd72c000b, 0x0202120c    ; 0add4: v_mul_lo_u32 v11, s12, v9
    dd 0x381a00ff, 0x00000100    ; 0addc: v_or_b32_e32 v13, 0x100, v0
    dd 0xa9820802    ; 0ade4: s_add_nc_u64 s[2:3], s[2:3], s[8:9]
    dd 0x7e180302    ; 0ade8: v_mov_b32_e32 v12, v2
    dd 0x50100402    ; 0adec: v_add_nc_u64_e32 v[8:9], s[2:3], v[2:3]
    dd 0xbf870003    ; 0adf0: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd72c000d, 0x02021a0c    ; 0adf4: v_mul_lo_u32 v13, s12, v13
    dd 0xbfa0000d    ; 0adfc: s_branch 13
    dd 0x8c7e017e    ; 0ae00: s_or_b32 exec_lo, exec_lo, s1
    dd 0x500808ff, 0x00001000    ; 0ae04: v_add_nc_u64_e32 v[4:5], 0x1000, v[4:5]
    dd 0x500c0cff, 0x00001000    ; 0ae0c: v_add_nc_u64_e32 v[6:7], 0x1000, v[6:7]
    dd 0x501010ff, 0x00001000    ; 0ae14: v_add_nc_u64_e32 v[8:9], 0x1000, v[8:9]
    dd 0xb78e0400    ; 0ae1c: s_addk_co_i32 s14, 0x400
    dd 0x81070607    ; 0ae20: s_add_co_i32 s7, s7, s6
    dd 0x4a1818ff, 0x00001000    ; 0ae24: v_add_nc_u32_e32 v12, 0x1000, v12
    dd 0xbf040d0e    ; 0ae2c: s_cmp_lt_i32 s14, s13
    dd 0xbfa105d1    ; 0ae30: s_cbranch_scc0 1489
    dd 0xbf88ff83    ; 0ae34: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a32000e    ; 0ae38: v_add_nc_u32_e32 v25, s14, v0
    dd 0xbf8701c1    ; 0ae3c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_3)
    dd 0xd4440003, 0x0202320d    ; 0ae40: v_cmp_gt_i32_e64 s3, s13, v25
    dd 0x4a2832ff, 0x00000100    ; 0ae48: v_add_nc_u32_e32 v20, 0x100, v25
    dd 0x4a1e32ff, 0x00000200    ; 0ae50: v_add_nc_u32_e32 v15, 0x200, v25
    dd 0x4a1c32ff, 0x00000300    ; 0ae58: v_add_nc_u32_e32 v14, 0x300, v25
    dd 0xd4440002, 0x0202280d    ; 0ae60: v_cmp_gt_i32_e64 s2, s13, v20
    dd 0xbf870193    ; 0ae68: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd4440001, 0x02021e0d    ; 0ae6c: v_cmp_gt_i32_e64 s1, s13, v15
    dd 0x7c881c0d    ; 0ae74: v_cmp_gt_i32_e32 vcc_lo, s13, v14
    dd 0xbfc00002    ; 0ae78: s_wait_loadcnt 0x2
    dd 0xbf8700a3    ; 0ae7c: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd5010002, 0x000a2880    ; 0ae80: v_cndmask_b32_e64 v2, 0, v20, s2
    dd 0xbfc00000    ; 0ae88: s_wait_loadcnt 0x0
    dd 0x3e200482    ; 0ae8c: v_lshlrev_b64_e32 v[16:17], 2, v[2:3]
    dd 0xd5010002, 0x00061e80    ; 0ae90: v_cndmask_b32_e64 v2, 0, v15, s1
    dd 0xbf870191    ; 0ae98: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x3e240482    ; 0ae9c: v_lshlrev_b64_e32 v[18:19], 2, v[2:3]
    dd 0x50342036    ; 0aea0: v_add_nc_u64_e32 v[26:27], s[54:55], v[16:17]
    dd 0xbfc60002    ; 0aea4: s_wait_dscnt 0x2
    dd 0x5038200a    ; 0aea8: v_add_nc_u64_e32 v[28:29], s[10:11], v[16:17]
    dd 0x50202038    ; 0aeac: v_add_nc_u64_e32 v[16:17], s[56:57], v[16:17]
    dd 0x02041c80    ; 0aeb0: v_cndmask_b32_e32 v2, 0, v14, vcc_lo
    dd 0x503c2436    ; 0aeb4: v_add_nc_u64_e32 v[30:31], s[54:55], v[18:19]
    dd 0x5040240a    ; 0aeb8: v_add_nc_u64_e32 v[32:33], s[10:11], v[18:19]
    dd 0x50442438    ; 0aebc: v_add_nc_u64_e32 v[34:35], s[56:57], v[18:19]
    dd 0xbf870004    ; 0aec0: s_delay_alu instid0(VALU_DEP_4)
    dd 0x3e480482    ; 0aec4: v_lshlrev_b64_e32 v[36:37], 2, v[2:3]
    dd 0xbf880f9f    ; 0aec8: s_wait_alu depctr_va_vdst(0)
    dd 0xee05007c, 0x00000016, 0x0000001a    ; 0aecc: global_load_b32 v22, v[26:27], off
    dd 0xee05007c, 0x00000017, 0x0000001c    ; 0aed8: global_load_b32 v23, v[28:29], off
    dd 0xee05007c, 0x00000018, 0x00000010    ; 0aee4: global_load_b32 v24, v[16:17], off
    dd 0xee05007c, 0x00000012, 0x0000001e    ; 0aef0: global_load_b32 v18, v[30:31], off
    dd 0xee05007c, 0x00000013, 0x00000020    ; 0aefc: global_load_b32 v19, v[32:33], off
    dd 0xbfc50004    ; 0af08: s_wait_xcnt 0x4
    dd 0xbf88ff93    ; 0af0c: s_wait_alu depctr_vm_vsrc(4)
    dd 0x50344836    ; 0af10: v_add_nc_u64_e32 v[26:27], s[54:55], v[36:37]
    dd 0xbfc50003    ; 0af14: s_wait_xcnt 0x3
    dd 0xbf88ff8f    ; 0af18: s_wait_alu depctr_vm_vsrc(3)
    dd 0x5038480a    ; 0af1c: v_add_nc_u64_e32 v[28:29], s[10:11], v[36:37]
    dd 0xbfc50001    ; 0af20: s_wait_xcnt 0x1
    dd 0xbf88ff87    ; 0af24: s_wait_alu depctr_vm_vsrc(1)
    dd 0x503c4838    ; 0af28: v_add_nc_u64_e32 v[30:31], s[56:57], v[36:37]
    dd 0xee05007c, 0x00000015, 0x00000022    ; 0af2c: global_load_b32 v21, v[34:35], off
    dd 0xbf882f9f    ; 0af38: s_wait_alu depctr_va_vdst(2)
    dd 0xee05007c, 0x00000002, 0x0000001a    ; 0af3c: global_load_b32 v2, v[26:27], off
    dd 0xbf881f9f    ; 0af48: s_wait_alu depctr_va_vdst(1)
    dd 0xee05007c, 0x00000010, 0x0000001c    ; 0af4c: global_load_b32 v16, v[28:29], off
    dd 0xbf880f9f    ; 0af58: s_wait_alu depctr_va_vdst(0)
    dd 0xee05007c, 0x00000011, 0x0000001e    ; 0af5c: global_load_b32 v17, v[30:31], off
    dd 0xbfc50000    ; 0af68: s_wait_xcnt 0x0
    dd 0xbe882003    ; 0af6c: s_and_saveexec_b32 s8, s3
    dd 0xbfa5004b    ; 0af70: s_cbranch_execz 75
    dd 0xbf88ff8b    ; 0af74: s_wait_alu depctr_vm_vsrc(2)
    dd 0xee05007c, 0x0000001a, 0x00000004    ; 0af78: global_load_b32 v26, v[4:5], off
    dd 0xee05007c, 0x0000001b, 0x00000006    ; 0af84: global_load_b32 v27, v[6:7], off
    dd 0xbf88ff8f    ; 0af90: s_wait_alu depctr_vm_vsrc(3)
    dd 0xee05007c, 0x0000001d, 0x00000008    ; 0af94: global_load_b32 v29, v[8:9], off
    dd 0x4a380207    ; 0afa0: v_add_nc_u32_e32 v28, s7, v1
    dd 0xbfc00002    ; 0afa4: s_wait_loadcnt 0x2
    dd 0xbf88ff8f    ; 0afa8: s_wait_alu depctr_vm_vsrc(3)
    dd 0xbf870091    ; 0afac: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf551095, 0x001c0081, 0x1e001a1c    ; 0afb0: v_dual_lshrrev_b32 v28, 21, v28 :: v_dual_lshlrev_b32 v30, 1, v26
    dd 0xd60b001c, 0x0479ff1c, 0x00000300    ; 0afbc: v_mad_u32_u24 v28, v28, 0x300, v30
    dd 0x4a3c3cff, 0x00013400    ; 0afc8: v_add_nc_u32_e32 v30, 0x13400, v30
    dd 0xbf881f9f    ; 0afd0: s_wait_alu depctr_va_vdst(1)
    dd 0xd8f07400, 0x1f00001c    ; 0afd4: ds_load_u16 v31, v28 offset:29696
    dd 0xbf880f9f    ; 0afdc: s_wait_alu depctr_va_vdst(0)
    dd 0xd8f00600, 0x2000001e    ; 0afe0: ds_load_u16 v32, v30 offset:1536
    dd 0xbf88ff83    ; 0afe8: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd8f00000, 0x1c00001e    ; 0afec: ds_load_u16 v28, v30
    dd 0xbfc00001    ; 0aff4: s_wait_loadcnt 0x1
    dd 0xd834e420, 0x00001b0c    ; 0aff8: ds_store_b32 v12, v27 offset:58400
    dd 0xbfc80003    ; 0b000: s_wait_loadcnt_dscnt 0x3
    dd 0xbf88ff83    ; 0b004: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a363f1d    ; 0b008: v_add_nc_u32_e32 v27, v29, v31
    dd 0xbf8700a1    ; 0b00c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xcf552084, 0x001b008f, 0x21401b1d    ; 0b010: v_dual_lshrrev_b32 v29, 4, v27 :: v_dual_bitop2_b32 v33, 15, v27 bitop3:0x40
    dd 0xbfc60002    ; 0b01c: s_wait_dscnt 0x2
    dd 0x4a3c411d    ; 0b020: v_add_nc_u32_e32 v30, v29, v32
    dd 0xbf870112    ; 0b024: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd44a0003, 0x02024280    ; 0b028: v_cmp_eq_u32_e64 s3, 0, v33
    dd 0x303e3c85    ; 0b030: v_lshlrev_b32_e32 v31, 5, v30
    dd 0xbf870001    ; 0b034: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd6560020, 0x047d0321    ; 0b038: v_lshl_or_b32 v32, v33, 1, v31
    dd 0xbf880f9f    ; 0b040: s_wait_alu depctr_va_vdst(0)
    dd 0xd87ca400, 0x00001920    ; 0b044: ds_store_b16 v32, v25 offset:41984
    dd 0xbfc50000    ; 0b04c: s_wait_xcnt 0x0
    dd 0x8b7e037e    ; 0b050: s_and_b32 exec_lo, exec_lo, s3
    dd 0xbfa50012    ; 0b054: s_cbranch_execz 18
    dd 0xbf88ff83    ; 0b058: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd6350019, 0x047dff1e, 0xffffffe4    ; 0b05c: v_mad_u32 v25, v30, 0xffffffe4, v31
    dd 0xbfc60002    ; 0b068: s_wait_dscnt 0x2
    dd 0x7e38d71c    ; 0b06c: v_cvt_u32_u16_e32 v28, v28.l
    dd 0xbf870091    ; 0b070: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf45408c, 0x001d011c, 0x1b001b1d    ; 0b074: v_dual_lshlrev_b32 v29, 12, v29 :: v_dual_sub_nc_u32 v27, v28, v27
    dd 0x26363690    ; 0b080: v_min_u32_e32 v27, 16, v27
    dd 0xbf870091    ; 0b084: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x30363698    ; 0b088: v_lshlrev_b32_e32 v27, 24, v27
    dd 0xd658001a, 0x046a371d    ; 0b08c: v_or3_b32 v26, v29, v27, v26
    dd 0xbf880f9f    ; 0b094: s_wait_alu depctr_va_vdst(0)
    dd 0xd834dd00, 0x00001a19    ; 0b098: ds_store_b32 v25, v26 offset:56576
    dd 0x8c7e087e    ; 0b0a0: s_or_b32 exec_lo, exec_lo, s8
    dd 0xbe832002    ; 0b0a4: s_and_saveexec_b32 s3, s2
    dd 0xbfa5003f    ; 0b0a8: s_cbranch_execz 63
    dd 0xbfc00008    ; 0b0ac: s_wait_loadcnt 0x8
    dd 0xbf88ff83    ; 0b0b0: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf411007, 0x000d0081, 0x1a001619    ; 0b0b4: v_dual_add_nc_u32 v25, s7, v13 :: v_dual_lshlrev_b32 v26, 1, v22
    dd 0xbe8200ff, 0x00013400    ; 0b0c0: s_mov_b32 s2, 0x13400
    dd 0xbf870481    ; 0b0c8: s_delay_alu instid0(VALU_DEP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf550095, 0x00190002, 0x1b001a19    ; 0b0cc: v_dual_lshrrev_b32 v25, 21, v25 :: v_dual_add_nc_u32 v27, s2, v26
    dd 0xbf870001    ; 0b0d8: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd60b001a, 0x0469ff19, 0x00000300    ; 0b0dc: v_mad_u32_u24 v26, v25, 0x300, v26
    dd 0xbf880f9f    ; 0b0e8: s_wait_alu depctr_va_vdst(0)
    dd 0xd8f00000, 0x1900001b    ; 0b0ec: ds_load_u16 v25, v27
    dd 0xbf88ff83    ; 0b0f4: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd8f00600, 0x1b00001b    ; 0b0f8: ds_load_u16 v27, v27 offset:1536
    dd 0xd8f07400, 0x1a00001a    ; 0b100: ds_load_u16 v26, v26 offset:29696
    dd 0xbfc00006    ; 0b108: s_wait_loadcnt 0x6
    dd 0xd834e820, 0x0000180c    ; 0b10c: ds_store_b32 v12, v24 offset:59424
    dd 0xbfc60001    ; 0b114: s_wait_dscnt 0x1
    dd 0x4a2e3517    ; 0b118: v_add_nc_u32_e32 v23, v23, v26
    dd 0xbf88ff83    ; 0b11c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870091    ; 0b120: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf552084, 0x0017008f, 0x1c401718    ; 0b124: v_dual_lshrrev_b32 v24, 4, v23 :: v_dual_bitop2_b32 v28, 15, v23 bitop3:0x40
    dd 0x4a343718    ; 0b130: v_add_nc_u32_e32 v26, v24, v27
    dd 0xbf870112    ; 0b134: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd44a0002, 0x02023880    ; 0b138: v_cmp_eq_u32_e64 s2, 0, v28
    dd 0x30363485    ; 0b140: v_lshlrev_b32_e32 v27, 5, v26
    dd 0xbf870001    ; 0b144: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd656001c, 0x046d031c    ; 0b148: v_lshl_or_b32 v28, v28, 1, v27
    dd 0xbf880f9f    ; 0b150: s_wait_alu depctr_va_vdst(0)
    dd 0xd87ca400, 0x0000141c    ; 0b154: ds_store_b16 v28, v20 offset:41984
    dd 0x8b7e027e    ; 0b15c: s_and_b32 exec_lo, exec_lo, s2
    dd 0xbfa50011    ; 0b160: s_cbranch_execz 17
    dd 0xbf88ff83    ; 0b164: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd6350014, 0x046dff1a, 0xffffffe4    ; 0b168: v_mad_u32 v20, v26, 0xffffffe4, v27
    dd 0x7e32d719    ; 0b174: v_cvt_u32_u16_e32 v25, v25.l
    dd 0xbf870091    ; 0b178: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf45408c, 0x00180119, 0x17001718    ; 0b17c: v_dual_lshlrev_b32 v24, 12, v24 :: v_dual_sub_nc_u32 v23, v25, v23
    dd 0x262e2e90    ; 0b188: v_min_u32_e32 v23, 16, v23
    dd 0xbf870091    ; 0b18c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x302e2e98    ; 0b190: v_lshlrev_b32_e32 v23, 24, v23
    dd 0xd6580016, 0x045a2f18    ; 0b194: v_or3_b32 v22, v24, v23, v22
    dd 0xbf880f9f    ; 0b19c: s_wait_alu depctr_va_vdst(0)
    dd 0xd834dd00, 0x00001614    ; 0b1a0: ds_store_b32 v20, v22 offset:56576
    dd 0x8c7e037e    ; 0b1a8: s_or_b32 exec_lo, exec_lo, s3
    dd 0xbe822001    ; 0b1ac: s_and_saveexec_b32 s2, s1
    dd 0xbfa5003f    ; 0b1b0: s_cbranch_execz 63
    dd 0xbfc00005    ; 0b1b4: s_wait_loadcnt 0x5
    dd 0xbf88ff83    ; 0b1b8: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf411007, 0x000b0081, 0x16001214    ; 0b1bc: v_dual_add_nc_u32 v20, s7, v11 :: v_dual_lshlrev_b32 v22, 1, v18
    dd 0xbe8100ff, 0x00013400    ; 0b1c8: s_mov_b32 s1, 0x13400
    dd 0xbf870481    ; 0b1d0: s_delay_alu instid0(VALU_DEP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf550095, 0x00140001, 0x17001614    ; 0b1d4: v_dual_lshrrev_b32 v20, 21, v20 :: v_dual_add_nc_u32 v23, s1, v22
    dd 0xbf870001    ; 0b1e0: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd60b0016, 0x0459ff14, 0x00000300    ; 0b1e4: v_mad_u32_u24 v22, v20, 0x300, v22
    dd 0xbf880f9f    ; 0b1f0: s_wait_alu depctr_va_vdst(0)
    dd 0xd8f00000, 0x14000017    ; 0b1f4: ds_load_u16 v20, v23
    dd 0xbf88ff83    ; 0b1fc: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd8f00600, 0x17000017    ; 0b200: ds_load_u16 v23, v23 offset:1536
    dd 0xd8f07400, 0x16000016    ; 0b208: ds_load_u16 v22, v22 offset:29696
    dd 0xbfc00003    ; 0b210: s_wait_loadcnt 0x3
    dd 0xd834ec20, 0x0000150c    ; 0b214: ds_store_b32 v12, v21 offset:60448
    dd 0xbfc60001    ; 0b21c: s_wait_dscnt 0x1
    dd 0x4a262d13    ; 0b220: v_add_nc_u32_e32 v19, v19, v22
    dd 0xbf88ff83    ; 0b224: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870091    ; 0b228: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf552084, 0x0013008f, 0x18401315    ; 0b22c: v_dual_lshrrev_b32 v21, 4, v19 :: v_dual_bitop2_b32 v24, 15, v19 bitop3:0x40
    dd 0x4a2c2f15    ; 0b238: v_add_nc_u32_e32 v22, v21, v23
    dd 0xbf870112    ; 0b23c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd44a0001, 0x02023080    ; 0b240: v_cmp_eq_u32_e64 s1, 0, v24
    dd 0x302e2c85    ; 0b248: v_lshlrev_b32_e32 v23, 5, v22
    dd 0xbf870001    ; 0b24c: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd6560018, 0x045d0318    ; 0b250: v_lshl_or_b32 v24, v24, 1, v23
    dd 0xbf880f9f    ; 0b258: s_wait_alu depctr_va_vdst(0)
    dd 0xd87ca400, 0x00000f18    ; 0b25c: ds_store_b16 v24, v15 offset:41984
    dd 0x8b7e017e    ; 0b264: s_and_b32 exec_lo, exec_lo, s1
    dd 0xbfa50011    ; 0b268: s_cbranch_execz 17
    dd 0xbf88ff83    ; 0b26c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd635000f, 0x045dff16, 0xffffffe4    ; 0b270: v_mad_u32 v15, v22, 0xffffffe4, v23
    dd 0x7e28d714    ; 0b27c: v_cvt_u32_u16_e32 v20, v20.l
    dd 0xbf870091    ; 0b280: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf45408c, 0x00150114, 0x13001315    ; 0b284: v_dual_lshlrev_b32 v21, 12, v21 :: v_dual_sub_nc_u32 v19, v20, v19
    dd 0x26262690    ; 0b290: v_min_u32_e32 v19, 16, v19
    dd 0xbf870091    ; 0b294: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x30262698    ; 0b298: v_lshlrev_b32_e32 v19, 24, v19
    dd 0xd6580012, 0x044a2715    ; 0b29c: v_or3_b32 v18, v21, v19, v18
    dd 0xbf880f9f    ; 0b2a4: s_wait_alu depctr_va_vdst(0)
    dd 0xd834dd00, 0x0000120f    ; 0b2a8: ds_store_b32 v15, v18 offset:56576
    dd 0x8c7e027e    ; 0b2b0: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbe81206a    ; 0b2b4: s_and_saveexec_b32 s1, vcc_lo
    dd 0xbfa5fed1    ; 0b2b8: s_cbranch_execz 65233
    dd 0xbf88ff83    ; 0b2bc: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a1e1407    ; 0b2c0: v_add_nc_u32_e32 v15, s7, v10
    dd 0xbfc00002    ; 0b2c4: s_wait_loadcnt 0x2
    dd 0xbf870091    ; 0b2c8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf455081, 0x00020095, 0x0f000f12    ; 0b2cc: v_dual_lshlrev_b32 v18, 1, v2 :: v_dual_lshrrev_b32 v15, 21, v15
    dd 0x4a2624ff, 0x00013400    ; 0b2d8: v_add_nc_u32_e32 v19, 0x13400, v18
    dd 0xbf870002    ; 0b2e0: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd60b0012, 0x0449ff0f, 0x00000300    ; 0b2e4: v_mad_u32_u24 v18, v15, 0x300, v18
    dd 0xbf880f9f    ; 0b2f0: s_wait_alu depctr_va_vdst(0)
    dd 0xd8f00000, 0x0f000013    ; 0b2f4: ds_load_u16 v15, v19
    dd 0xbf88ff83    ; 0b2fc: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd8f00600, 0x13000013    ; 0b300: ds_load_u16 v19, v19 offset:1536
    dd 0xd8f07400, 0x12000012    ; 0b308: ds_load_u16 v18, v18 offset:29696
    dd 0xbfc00000    ; 0b310: s_wait_loadcnt 0x0
    dd 0xd834f020, 0x0000110c    ; 0b314: ds_store_b32 v12, v17 offset:61472
    dd 0xbfc60001    ; 0b31c: s_wait_dscnt 0x1
    dd 0x4a202510    ; 0b320: v_add_nc_u32_e32 v16, v16, v18
    dd 0xbf88ff83    ; 0b324: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870091    ; 0b328: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf552084, 0x0010008f, 0x14401011    ; 0b32c: v_dual_lshrrev_b32 v17, 4, v16 :: v_dual_bitop2_b32 v20, 15, v16 bitop3:0x40
    dd 0x4a242711    ; 0b338: v_add_nc_u32_e32 v18, v17, v19
    dd 0xbf870112    ; 0b33c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x7c942880    ; 0b340: v_cmp_eq_u32_e32 vcc_lo, 0, v20
    dd 0x30262485    ; 0b344: v_lshlrev_b32_e32 v19, 5, v18
    dd 0xbf870001    ; 0b348: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd6560014, 0x044d0314    ; 0b34c: v_lshl_or_b32 v20, v20, 1, v19
    dd 0xbf880f9f    ; 0b354: s_wait_alu depctr_va_vdst(0)
    dd 0xd87ca400, 0x00000e14    ; 0b358: ds_store_b16 v20, v14 offset:41984
    dd 0x8b7e6a7e    ; 0b360: s_and_b32 exec_lo, exec_lo, vcc_lo
    dd 0xbfa5fea6    ; 0b364: s_cbranch_execz 65190
    dd 0xbf88ff83    ; 0b368: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd635000e, 0x044dff12, 0xffffffe4    ; 0b36c: v_mad_u32 v14, v18, 0xffffffe4, v19
    dd 0x7e1ed70f    ; 0b378: v_cvt_u32_u16_e32 v15, v15.l
    dd 0xbf870091    ; 0b37c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf45408c, 0x0011010f, 0x0f001011    ; 0b380: v_dual_lshlrev_b32 v17, 12, v17 :: v_dual_sub_nc_u32 v15, v15, v16
    dd 0x261e1e90    ; 0b38c: v_min_u32_e32 v15, 16, v15
    dd 0xbf870091    ; 0b390: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x301e1e98    ; 0b394: v_lshlrev_b32_e32 v15, 24, v15
    dd 0xd6580002, 0x040a1f11    ; 0b398: v_or3_b32 v2, v17, v15, v2
    dd 0xbf880f9f    ; 0b3a0: s_wait_alu depctr_va_vdst(0)
    dd 0xd834dd00, 0x0000020e    ; 0b3a4: ds_store_b32 v14, v2 offset:56576
    dd 0xbfa0fe94    ; 0b3ac: s_branch 65172
    dd 0xbe890080    ; 0b3b0: s_mov_b32 s9, 0
    dd 0xbe980080    ; 0b3b4: s_mov_b32 s24, 0
    dd 0xbe8a007e    ; 0b3b8: s_mov_b32 s10, exec_lo
    dd 0x7d886648    ; 0b3bc: v_cmpx_gt_i32_e32 s72, v51
    dd 0xbfa503a7    ; 0b3c0: s_cbranch_execz 935
    dd 0xbf88ff83    ; 0b3c4: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd6fa0002, 0x02007b0c    ; 0b3c8: v_mad_nc_u64_u32 v[2:3], v12, s61, 0
    dd 0xca220080, 0x05046a82    ; 0b3d0: v_dual_mov_b32 v5, 0 :: v_dual_lshlrev_b32 v4, 2, v53
    dd 0xd4440001, 0x02026848    ; 0b3d8: v_cmp_gt_i32_e64 s1, s72, v52
    dd 0xcf59209f, 0x000c00c0, 0x0d143506    ; 0b3e0: v_dual_ashrrev_i32 v6, 31, v12 :: v_dual_bitop2_b32 v13, 64, v53 bitop3:0x14
    dd 0xbf882f9f    ; 0b3ec: s_wait_alu depctr_va_vdst(2)
    dd 0xee05c030, 0x0000000e, 0x00000004    ; 0b3f0: global_load_b128 v[14:17], v4, s[48:49]
    dd 0xbfc50000    ; 0b3fc: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 0b400: s_wait_alu depctr_vm_vsrc(0)
    dd 0x50080832    ; 0b404: v_add_nc_u64_e32 v[4:5], s[50:51], v[4:5]
    dd 0xd5010007, 0x00066880    ; 0b408: v_cndmask_b32_e64 v7, 0, v52, s1
    dd 0xd6350003, 0x040c7b06    ; 0b410: v_mad_u32 v3, v6, s61, v3
    dd 0xbf870112    ; 0b418: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x4a0c0e22    ; 0b41c: v_add_nc_u32_e32 v6, s34, v7
    dd 0xd6520002, 0x04110502    ; 0b420: v_lshl_add_u64 v[2:3], v[2:3], 2, v[4:5]
    dd 0xbf870002    ; 0b428: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd6fa000a, 0x02007b06    ; 0b42c: v_mad_nc_u64_u32 v[10:11], v6, s61, 0
    dd 0x34240c9f    ; 0b434: v_ashrrev_i32_e32 v18, 31, v6
    dd 0xbf880f9f    ; 0b438: s_wait_alu depctr_va_vdst(0)
    dd 0xee05c07c, 0x00000006, 0x00000002    ; 0b43c: global_load_b128 v[6:9], v[2:3], off
    dd 0xd635000b, 0x042c7b12    ; 0b448: v_mad_u32 v11, v18, s61, v11
    dd 0xbfc50000    ; 0b450: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 0b454: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870001    ; 0b458: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd6520002, 0x0411050a    ; 0b45c: v_lshl_add_u64 v[2:3], v[10:11], 2, v[4:5]
    dd 0xbf880f9f    ; 0b464: s_wait_alu depctr_va_vdst(0)
    dd 0xee05c07c, 0x00000002, 0x00000002    ; 0b468: global_load_b128 v[2:5], v[2:3], off
    dd 0xbfc00001    ; 0b474: s_wait_loadcnt 0x1
    dd 0xc9081d06, 0x13141f07    ; 0b478: v_dual_add_f32 v19, v6, v14 :: v_dual_add_f32 v20, v7, v15
    dd 0xcc29400a, 0x1a022108    ; 0b480: v_pk_add_f32 v[10:11], v[8:9], v[16:17]
    dd 0xbf870091    ; 0b488: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd62a0012, 0x042a2913    ; 0b48c: v_max3_num_f32 v18, v19, v20, v10
    dd 0x2c2e1712    ; 0b494: v_max_num_f32_e32 v23, v18, v11
    dd 0xbf8701c1    ; 0b498: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_3)
    dd 0x7e2402fa, 0xff016117    ; 0b49c: v_mov_b32_dpp v18, v23 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbfc00000    ; 0b4a4: s_wait_loadcnt 0x0
    dd 0xc9081d02, 0x0e0e1f03    ; 0b4a8: v_dual_add_f32 v14, v2, v14 :: v_dual_add_f32 v15, v3, v15
    dd 0xc9082104, 0x10102305    ; 0b4b0: v_dual_add_f32 v16, v4, v16 :: v_dual_add_f32 v17, v5, v17
    dd 0x2c2a2517    ; 0b4b8: v_max_num_f32_e32 v21, v23, v18
    dd 0xbf870112    ; 0b4bc: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd62a0012, 0x04421f0e    ; 0b4c0: v_max3_num_f32 v18, v14, v15, v16
    dd 0x7e2c02fa, 0xff016215    ; 0b4c8: v_mov_b32_dpp v22, v21 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0b4d0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xca942312, 0x12142d15    ; 0b4d4: v_dual_max_num_f32 v18, v18, v17 :: v_dual_max_num_f32 v21, v21, v22
    dd 0x7e2c02fa, 0xff016112    ; 0b4dc: v_mov_b32_dpp v22, v18 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf870092    ; 0b4e4: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x7e3002fa, 0xff016415    ; 0b4e8: v_mov_b32_dpp v24, v21 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xca942d12, 0x16143115    ; 0b4f0: v_dual_max_num_f32 v22, v18, v22 :: v_dual_max_num_f32 v21, v21, v24
    dd 0xbf870111    ; 0b4f8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x7e3002fa, 0xff016216    ; 0b4fc: v_mov_b32_dpp v24, v22 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0x7e3202fa, 0xff016815    ; 0b504: v_mov_b32_dpp v25, v21 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0b50c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf28a116, 0x00180115, 0x18001916    ; 0b510: v_dual_max_num_f32 v22, v22, v24 :: v_dual_max_num_f32 v24, v21, v25
    dd 0x7e2a02fa, 0xff016416    ; 0b51c: v_mov_b32_dpp v21, v22 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf881f9f    ; 0b524: s_wait_alu depctr_va_vdst(1)
    dd 0xdacc0000, 0x1900180d    ; 0b528: ds_bpermute_b32 v25, v13, v24
    dd 0x2c2a2b16    ; 0b530: v_max_num_f32_e32 v21, v22, v21
    dd 0xbf870091    ; 0b534: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x7e2c02fa, 0xff016815    ; 0b538: v_mov_b32_dpp v22, v21 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0x2c2a2d15    ; 0b540: v_max_num_f32_e32 v21, v21, v22
    dd 0xbf880f9f    ; 0b544: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x1600150d    ; 0b548: ds_bpermute_b32 v22, v13, v21
    dd 0xbfc60001    ; 0b550: s_wait_dscnt 0x1
    dd 0xbf88ff83    ; 0b554: s_wait_alu depctr_vm_vsrc(0)
    dd 0x2c303318    ; 0b558: v_max_num_f32_e32 v24, v24, v25
    dd 0xbf870001    ; 0b55c: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd4120005, 0x02023117    ; 0b560: v_cmp_eq_f32_e64 s5, v23, v24
    dd 0xd4120004, 0x0202310b    ; 0b568: v_cmp_eq_f32_e64 s4, v11, v24
    dd 0xd4120003, 0x0202310a    ; 0b570: v_cmp_eq_f32_e64 s3, v10, v24
    dd 0x7c243114    ; 0b578: v_cmp_eq_f32_e32 vcc_lo, v20, v24
    dd 0xd41d0002, 0x02023113    ; 0b57c: v_cmp_neq_f32_e64 s2, v19, v24
    dd 0xbe870805    ; 0b584: s_ctz_i32_b32 s7, s5
    dd 0xd5010017, 0x00110680    ; 0b588: v_cndmask_b32_e64 v23, 0, 3, s4
    dd 0xbf078005    ; 0b590: s_cmp_lg_u32 s5, 0
    dd 0x98068007    ; 0b594: s_cselect_b32 s6, s7, 0
    dd 0x8108c105    ; 0b598: s_add_co_i32 s8, s5, -1
    dd 0xbf8700a1    ; 0b59c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd5010017, 0x000d0517    ; 0b5a0: v_cndmask_b32_e64 v23, v23, 2, s3
    dd 0x8b080805    ; 0b5a8: s_and_b32 s8, s5, s8
    dd 0xd5010017, 0x01a90317    ; 0b5ac: v_cndmask_b32_e64 v23, v23, 1, vcc_lo
    dd 0xbf870091    ; 0b5b4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010017, 0x000a2e80    ; 0b5b8: v_cndmask_b32_e64 v23, 0, v23, s2
    dd 0x38306b17    ; 0b5c0: v_or_b32_e32 v24, v23, v53
    dd 0xbfa20696    ; 0b5c4: s_cbranch_scc1 1686
    dd 0xd5010019, 0x00121306    ; 0b5c8: v_cndmask_b32_e64 v25, v6, v9, s4
    dd 0xbf8701a2    ; 0b5d0: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xd760000d, 0x02000d18    ; 0b5d4: v_readlane_b32 s13, v24, s6
    dd 0xd44a0004, 0x02020206    ; 0b5dc: v_cmp_eq_u32_e64 s4, s6, v1
    dd 0xd5010018, 0x000e1119    ; 0b5e4: v_cndmask_b32_e64 v24, v25, v8, s3
    dd 0xbf870091    ; 0b5ec: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x02300f18    ; 0b5f0: v_cndmask_b32_e32 v24, v24, v7, vcc_lo
    dd 0xd5010018, 0x000a3106    ; 0b5f4: v_cndmask_b32_e64 v24, v6, v24, s2
    dd 0xbf870001    ; 0b5fc: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd760000b, 0x02000d18    ; 0b600: v_readlane_b32 s11, v24, s6
    dd 0xbe862004    ; 0b608: s_and_saveexec_b32 s6, s4
    dd 0xbfa50014    ; 0b60c: s_cbranch_execz 20
    dd 0xd44d0003, 0x02022e80    ; 0b610: v_cmp_ne_u32_e64 s3, 0, v23
    dd 0xd44d0004, 0x02022e83    ; 0b618: v_cmp_ne_u32_e64 s4, 3, v23
    dd 0xd44d0005, 0x02022e82    ; 0b620: v_cmp_ne_u32_e64 s5, 2, v23
    dd 0x8b026a02    ; 0b628: s_and_b32 s2, s2, vcc_lo
    dd 0xbf870009    ; 0b62c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xd5010014, 0x0009ff14, 0xff800000    ; 0b630: v_cndmask_b32_e64 v20, v20, 0xff800000, s2
    dd 0xd5010013, 0x000e26ff, 0xff800000    ; 0b63c: v_cndmask_b32_e64 v19, 0xff800000, v19, s3
    dd 0xd501000b, 0x001216ff, 0xff800000    ; 0b648: v_cndmask_b32_e64 v11, 0xff800000, v11, s4
    dd 0xd501000a, 0x001614ff, 0xff800000    ; 0b654: v_cndmask_b32_e64 v10, 0xff800000, v10, s5
    dd 0x8c7e067e    ; 0b660: s_or_b32 exec_lo, exec_lo, s6
    dd 0xbfc60000    ; 0b664: s_wait_dscnt 0x0
    dd 0x2c2a2d15    ; 0b668: v_max_num_f32_e32 v21, v21, v22
    dd 0xbf870001    ; 0b66c: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd4120005, 0x02022b12    ; 0b670: v_cmp_eq_f32_e64 s5, v18, v21
    dd 0xd4120004, 0x02022b11    ; 0b678: v_cmp_eq_f32_e64 s4, v17, v21
    dd 0xd4120003, 0x02022b10    ; 0b680: v_cmp_eq_f32_e64 s3, v16, v21
    dd 0x7c242b0f    ; 0b688: v_cmp_eq_f32_e32 vcc_lo, v15, v21
    dd 0xd41d0002, 0x02022b0e    ; 0b68c: v_cmp_neq_f32_e64 s2, v14, v21
    dd 0xbe870805    ; 0b694: s_ctz_i32_b32 s7, s5
    dd 0xd5010015, 0x00110680    ; 0b698: v_cndmask_b32_e64 v21, 0, 3, s4
    dd 0xbf078005    ; 0b6a0: s_cmp_lg_u32 s5, 0
    dd 0x98068007    ; 0b6a4: s_cselect_b32 s6, s7, 0
    dd 0x8108c105    ; 0b6a8: s_add_co_i32 s8, s5, -1
    dd 0xbf8700a1    ; 0b6ac: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd5010015, 0x000d0515    ; 0b6b0: v_cndmask_b32_e64 v21, v21, 2, s3
    dd 0x8b080805    ; 0b6b8: s_and_b32 s8, s5, s8
    dd 0xd5010015, 0x01a90315    ; 0b6bc: v_cndmask_b32_e64 v21, v21, 1, vcc_lo
    dd 0xbf870091    ; 0b6c4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010015, 0x000a2a80    ; 0b6c8: v_cndmask_b32_e64 v21, 0, v21, s2
    dd 0x382c6b15    ; 0b6d0: v_or_b32_e32 v22, v21, v53
    dd 0xbfa20678    ; 0b6d4: s_cbranch_scc1 1656
    dd 0xd5010017, 0x00120b02    ; 0b6d8: v_cndmask_b32_e64 v23, v2, v5, s4
    dd 0xbf8701a2    ; 0b6e0: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xd760000e, 0x02000d16    ; 0b6e4: v_readlane_b32 s14, v22, s6
    dd 0xd44a0004, 0x02020206    ; 0b6ec: v_cmp_eq_u32_e64 s4, s6, v1
    dd 0xd5010016, 0x000e0917    ; 0b6f4: v_cndmask_b32_e64 v22, v23, v4, s3
    dd 0xbf870091    ; 0b6fc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x022c0716    ; 0b700: v_cndmask_b32_e32 v22, v22, v3, vcc_lo
    dd 0xd5010016, 0x000a2d02    ; 0b704: v_cndmask_b32_e64 v22, v2, v22, s2
    dd 0xbf870001    ; 0b70c: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd760000c, 0x02000d16    ; 0b710: v_readlane_b32 s12, v22, s6
    dd 0xbe862004    ; 0b718: s_and_saveexec_b32 s6, s4
    dd 0xbfa50018    ; 0b71c: s_cbranch_execz 24
    dd 0xd44d0003, 0x02022a80    ; 0b720: v_cmp_ne_u32_e64 s3, 0, v21
    dd 0xd44d0004, 0x02022a82    ; 0b728: v_cmp_ne_u32_e64 s4, 2, v21
    dd 0xd44d0005, 0x02022a83    ; 0b730: v_cmp_ne_u32_e64 s5, 3, v21
    dd 0x8b026a02    ; 0b738: s_and_b32 s2, s2, vcc_lo
    dd 0xbf870149    ; 0b73c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_3) | instid1(VALU_DEP_2)
    dd 0xd501000f, 0x0009ff0f, 0xff800000    ; 0b740: v_cndmask_b32_e64 v15, v15, 0xff800000, s2
    dd 0xd501000e, 0x000e1cff, 0xff800000    ; 0b74c: v_cndmask_b32_e64 v14, 0xff800000, v14, s3
    dd 0xd5010010, 0x001220ff, 0xff800000    ; 0b758: v_cndmask_b32_e64 v16, 0xff800000, v16, s4
    dd 0xd5010011, 0x001622ff, 0xff800000    ; 0b764: v_cndmask_b32_e64 v17, 0xff800000, v17, s5
    dd 0xd62a0012, 0x04421f0e    ; 0b770: v_max3_num_f32 v18, v14, v15, v16
    dd 0xbf870001    ; 0b778: s_delay_alu instid0(VALU_DEP_1)
    dd 0x2c242312    ; 0b77c: v_max_num_f32_e32 v18, v18, v17
    dd 0x8c7e067e    ; 0b780: s_or_b32 exec_lo, exec_lo, s6
    dd 0xbf870121    ; 0b784: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x7e2a02fa, 0xff016112    ; 0b788: v_mov_b32_dpp v21, v18 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xd62a0016, 0x042a2913    ; 0b790: v_max3_num_f32 v22, v19, v20, v10
    dd 0x2c2a2b12    ; 0b798: v_max_num_f32_e32 v21, v18, v21
    dd 0xbf870112    ; 0b79c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x2c2e1716    ; 0b7a0: v_max_num_f32_e32 v23, v22, v11
    dd 0x7e2c02fa, 0xff016215    ; 0b7a4: v_mov_b32_dpp v22, v21 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870092    ; 0b7ac: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x7e3002fa, 0xff016117    ; 0b7b0: v_mov_b32_dpp v24, v23 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xca942d15, 0x15163117    ; 0b7b8: v_dual_max_num_f32 v21, v21, v22 :: v_dual_max_num_f32 v22, v23, v24
    dd 0xbf870111    ; 0b7c0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x7e3002fa, 0xff016415    ; 0b7c4: v_mov_b32_dpp v24, v21 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0x7e3202fa, 0xff016216    ; 0b7cc: v_mov_b32_dpp v25, v22 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0b7d4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xca943115, 0x15163316    ; 0b7d8: v_dual_max_num_f32 v21, v21, v24 :: v_dual_max_num_f32 v22, v22, v25
    dd 0x7e3002fa, 0xff016815    ; 0b7e0: v_mov_b32_dpp v24, v21 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf870092    ; 0b7e8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x7e3202fa, 0xff016416    ; 0b7ec: v_mov_b32_dpp v25, v22 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xca943115, 0x15183316    ; 0b7f4: v_dual_max_num_f32 v21, v21, v24 :: v_dual_max_num_f32 v24, v22, v25
    dd 0xbf880f9f    ; 0b7fc: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x1600150d    ; 0b800: ds_bpermute_b32 v22, v13, v21
    dd 0x7e3202fa, 0xff016818    ; 0b808: v_mov_b32_dpp v25, v24 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf8700d1    ; 0b810: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_4) | instid1(VALU_DEP_1)
    dd 0x2c303318    ; 0b814: v_max_num_f32_e32 v24, v24, v25
    dd 0xbf880f9f    ; 0b818: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x1900180d    ; 0b81c: ds_bpermute_b32 v25, v13, v24
    dd 0xbfc60000    ; 0b824: s_wait_dscnt 0x0
    dd 0x2c303318    ; 0b828: v_max_num_f32_e32 v24, v24, v25
    dd 0xd4120005, 0x02023117    ; 0b82c: v_cmp_eq_f32_e64 s5, v23, v24
    dd 0xd4120004, 0x0202310b    ; 0b834: v_cmp_eq_f32_e64 s4, v11, v24
    dd 0xd4120003, 0x0202310a    ; 0b83c: v_cmp_eq_f32_e64 s3, v10, v24
    dd 0x7c243114    ; 0b844: v_cmp_eq_f32_e32 vcc_lo, v20, v24
    dd 0xd41d0002, 0x02023113    ; 0b848: v_cmp_neq_f32_e64 s2, v19, v24
    dd 0xbe870805    ; 0b850: s_ctz_i32_b32 s7, s5
    dd 0xd5010017, 0x00110680    ; 0b854: v_cndmask_b32_e64 v23, 0, 3, s4
    dd 0xbf078005    ; 0b85c: s_cmp_lg_u32 s5, 0
    dd 0x98068007    ; 0b860: s_cselect_b32 s6, s7, 0
    dd 0x8108c105    ; 0b864: s_add_co_i32 s8, s5, -1
    dd 0xbf8700a1    ; 0b868: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd5010017, 0x000d0517    ; 0b86c: v_cndmask_b32_e64 v23, v23, 2, s3
    dd 0x8b080805    ; 0b874: s_and_b32 s8, s5, s8
    dd 0xd5010017, 0x01a90317    ; 0b878: v_cndmask_b32_e64 v23, v23, 1, vcc_lo
    dd 0xbf8700a1    ; 0b880: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd5010017, 0x000a2e80    ; 0b884: v_cndmask_b32_e64 v23, 0, v23, s2
    dd 0xbf88ff83    ; 0b88c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x38306b17    ; 0b890: v_or_b32_e32 v24, v23, v53
    dd 0xbfa2062e    ; 0b894: s_cbranch_scc1 1582
    dd 0xd5010019, 0x00121306    ; 0b898: v_cndmask_b32_e64 v25, v6, v9, s4
    dd 0xbf8701a2    ; 0b8a0: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xd7600011, 0x02000d18    ; 0b8a4: v_readlane_b32 s17, v24, s6
    dd 0xd44a0004, 0x02020206    ; 0b8ac: v_cmp_eq_u32_e64 s4, s6, v1
    dd 0xd5010018, 0x000e1119    ; 0b8b4: v_cndmask_b32_e64 v24, v25, v8, s3
    dd 0xbf870091    ; 0b8bc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x02300f18    ; 0b8c0: v_cndmask_b32_e32 v24, v24, v7, vcc_lo
    dd 0xd5010018, 0x000a3106    ; 0b8c4: v_cndmask_b32_e64 v24, v6, v24, s2
    dd 0xbf870001    ; 0b8cc: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd760000f, 0x02000d18    ; 0b8d0: v_readlane_b32 s15, v24, s6
    dd 0xbe862004    ; 0b8d8: s_and_saveexec_b32 s6, s4
    dd 0xbfa50014    ; 0b8dc: s_cbranch_execz 20
    dd 0xd44d0003, 0x02022e80    ; 0b8e0: v_cmp_ne_u32_e64 s3, 0, v23
    dd 0xd44d0004, 0x02022e82    ; 0b8e8: v_cmp_ne_u32_e64 s4, 2, v23
    dd 0xd44d0005, 0x02022e83    ; 0b8f0: v_cmp_ne_u32_e64 s5, 3, v23
    dd 0x8b026a02    ; 0b8f8: s_and_b32 s2, s2, vcc_lo
    dd 0xbf870009    ; 0b8fc: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xd5010014, 0x0009ff14, 0xff800000    ; 0b900: v_cndmask_b32_e64 v20, v20, 0xff800000, s2
    dd 0xd5010013, 0x000e26ff, 0xff800000    ; 0b90c: v_cndmask_b32_e64 v19, 0xff800000, v19, s3
    dd 0xd501000a, 0x001214ff, 0xff800000    ; 0b918: v_cndmask_b32_e64 v10, 0xff800000, v10, s4
    dd 0xd501000b, 0x001616ff, 0xff800000    ; 0b924: v_cndmask_b32_e64 v11, 0xff800000, v11, s5
    dd 0x8c7e067e    ; 0b930: s_or_b32 exec_lo, exec_lo, s6
    dd 0x2c2a2d15    ; 0b934: v_max_num_f32_e32 v21, v21, v22
    dd 0xbf870001    ; 0b938: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd4120005, 0x02022b12    ; 0b93c: v_cmp_eq_f32_e64 s5, v18, v21
    dd 0xd4120004, 0x02022b11    ; 0b944: v_cmp_eq_f32_e64 s4, v17, v21
    dd 0xd4120003, 0x02022b10    ; 0b94c: v_cmp_eq_f32_e64 s3, v16, v21
    dd 0x7c242b0f    ; 0b954: v_cmp_eq_f32_e32 vcc_lo, v15, v21
    dd 0xd41d0002, 0x02022b0e    ; 0b958: v_cmp_neq_f32_e64 s2, v14, v21
    dd 0xbe870805    ; 0b960: s_ctz_i32_b32 s7, s5
    dd 0xd5010015, 0x00110680    ; 0b964: v_cndmask_b32_e64 v21, 0, 3, s4
    dd 0xbf078005    ; 0b96c: s_cmp_lg_u32 s5, 0
    dd 0x98068007    ; 0b970: s_cselect_b32 s6, s7, 0
    dd 0x8108c105    ; 0b974: s_add_co_i32 s8, s5, -1
    dd 0xbf8700a1    ; 0b978: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd5010015, 0x000d0515    ; 0b97c: v_cndmask_b32_e64 v21, v21, 2, s3
    dd 0x8b080805    ; 0b984: s_and_b32 s8, s5, s8
    dd 0xd5010015, 0x01a90315    ; 0b988: v_cndmask_b32_e64 v21, v21, 1, vcc_lo
    dd 0xbf870091    ; 0b990: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010015, 0x000a2a80    ; 0b994: v_cndmask_b32_e64 v21, 0, v21, s2
    dd 0x382c6b15    ; 0b99c: v_or_b32_e32 v22, v21, v53
    dd 0xbfa20611    ; 0b9a0: s_cbranch_scc1 1553
    dd 0xd5010017, 0x00120b02    ; 0b9a4: v_cndmask_b32_e64 v23, v2, v5, s4
    dd 0xbf8701a2    ; 0b9ac: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xd7600012, 0x02000d16    ; 0b9b0: v_readlane_b32 s18, v22, s6
    dd 0xd44a0004, 0x02020206    ; 0b9b8: v_cmp_eq_u32_e64 s4, s6, v1
    dd 0xd5010016, 0x000e0917    ; 0b9c0: v_cndmask_b32_e64 v22, v23, v4, s3
    dd 0xbf870091    ; 0b9c8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x022c0716    ; 0b9cc: v_cndmask_b32_e32 v22, v22, v3, vcc_lo
    dd 0xd5010016, 0x000a2d02    ; 0b9d0: v_cndmask_b32_e64 v22, v2, v22, s2
    dd 0xbf870001    ; 0b9d8: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd7600010, 0x02000d16    ; 0b9dc: v_readlane_b32 s16, v22, s6
    dd 0xbe862004    ; 0b9e4: s_and_saveexec_b32 s6, s4
    dd 0xbfa50018    ; 0b9e8: s_cbranch_execz 24
    dd 0xd44d0003, 0x02022a80    ; 0b9ec: v_cmp_ne_u32_e64 s3, 0, v21
    dd 0xd44d0004, 0x02022a82    ; 0b9f4: v_cmp_ne_u32_e64 s4, 2, v21
    dd 0xd44d0005, 0x02022a83    ; 0b9fc: v_cmp_ne_u32_e64 s5, 3, v21
    dd 0x8b026a02    ; 0ba04: s_and_b32 s2, s2, vcc_lo
    dd 0xbf870149    ; 0ba08: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_3) | instid1(VALU_DEP_2)
    dd 0xd501000f, 0x0009ff0f, 0xff800000    ; 0ba0c: v_cndmask_b32_e64 v15, v15, 0xff800000, s2
    dd 0xd501000e, 0x000e1cff, 0xff800000    ; 0ba18: v_cndmask_b32_e64 v14, 0xff800000, v14, s3
    dd 0xd5010010, 0x001220ff, 0xff800000    ; 0ba24: v_cndmask_b32_e64 v16, 0xff800000, v16, s4
    dd 0xd5010011, 0x001622ff, 0xff800000    ; 0ba30: v_cndmask_b32_e64 v17, 0xff800000, v17, s5
    dd 0xd62a0012, 0x04421f0e    ; 0ba3c: v_max3_num_f32 v18, v14, v15, v16
    dd 0xbf870001    ; 0ba44: s_delay_alu instid0(VALU_DEP_1)
    dd 0x2c242312    ; 0ba48: v_max_num_f32_e32 v18, v18, v17
    dd 0x8c7e067e    ; 0ba4c: s_or_b32 exec_lo, exec_lo, s6
    dd 0xbf870121    ; 0ba50: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x7e2a02fa, 0xff016112    ; 0ba54: v_mov_b32_dpp v21, v18 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xd62a0016, 0x042a2913    ; 0ba5c: v_max3_num_f32 v22, v19, v20, v10
    dd 0x2c2a2b12    ; 0ba64: v_max_num_f32_e32 v21, v18, v21
    dd 0xbf870112    ; 0ba68: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x2c2e1716    ; 0ba6c: v_max_num_f32_e32 v23, v22, v11
    dd 0x7e2c02fa, 0xff016215    ; 0ba70: v_mov_b32_dpp v22, v21 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870092    ; 0ba78: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x7e3002fa, 0xff016117    ; 0ba7c: v_mov_b32_dpp v24, v23 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xca942d15, 0x15163117    ; 0ba84: v_dual_max_num_f32 v21, v21, v22 :: v_dual_max_num_f32 v22, v23, v24
    dd 0xbf870111    ; 0ba8c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x7e3002fa, 0xff016415    ; 0ba90: v_mov_b32_dpp v24, v21 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0x7e3202fa, 0xff016216    ; 0ba98: v_mov_b32_dpp v25, v22 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0baa0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xca943115, 0x15163316    ; 0baa4: v_dual_max_num_f32 v21, v21, v24 :: v_dual_max_num_f32 v22, v22, v25
    dd 0x7e3002fa, 0xff016815    ; 0baac: v_mov_b32_dpp v24, v21 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf870092    ; 0bab4: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x7e3202fa, 0xff016416    ; 0bab8: v_mov_b32_dpp v25, v22 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xca943115, 0x15183316    ; 0bac0: v_dual_max_num_f32 v21, v21, v24 :: v_dual_max_num_f32 v24, v22, v25
    dd 0xbf880f9f    ; 0bac8: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x1600150d    ; 0bacc: ds_bpermute_b32 v22, v13, v21
    dd 0x7e3202fa, 0xff016818    ; 0bad4: v_mov_b32_dpp v25, v24 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf8700d1    ; 0badc: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_4) | instid1(VALU_DEP_1)
    dd 0x2c303318    ; 0bae0: v_max_num_f32_e32 v24, v24, v25
    dd 0xbf880f9f    ; 0bae4: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x1900180d    ; 0bae8: ds_bpermute_b32 v25, v13, v24
    dd 0xbfc60000    ; 0baf0: s_wait_dscnt 0x0
    dd 0x2c303318    ; 0baf4: v_max_num_f32_e32 v24, v24, v25
    dd 0xd4120004, 0x02023117    ; 0baf8: v_cmp_eq_f32_e64 s4, v23, v24
    dd 0xd4120003, 0x0202310b    ; 0bb00: v_cmp_eq_f32_e64 s3, v11, v24
    dd 0x7c24310a    ; 0bb08: v_cmp_eq_f32_e32 vcc_lo, v10, v24
    dd 0xd4120005, 0x02023114    ; 0bb0c: v_cmp_eq_f32_e64 s5, v20, v24
    dd 0xd4120002, 0x02023113    ; 0bb14: v_cmp_eq_f32_e64 s2, v19, v24
    dd 0xbe870804    ; 0bb1c: s_ctz_i32_b32 s7, s4
    dd 0xd501000a, 0x000d0680    ; 0bb20: v_cndmask_b32_e64 v10, 0, 3, s3
    dd 0xbf078004    ; 0bb28: s_cmp_lg_u32 s4, 0
    dd 0x98088007    ; 0bb2c: s_cselect_b32 s8, s7, 0
    dd 0x8106c104    ; 0bb30: s_add_co_i32 s6, s4, -1
    dd 0xbf8700a1    ; 0bb34: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd501000a, 0x01a9050a    ; 0bb38: v_cndmask_b32_e64 v10, v10, 2, vcc_lo
    dd 0x8b060604    ; 0bb40: s_and_b32 s6, s4, s6
    dd 0xd501000a, 0x0015030a    ; 0bb44: v_cndmask_b32_e64 v10, v10, 1, s5
    dd 0xbf870091    ; 0bb4c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501000a, 0x0009010a    ; 0bb50: v_cndmask_b32_e64 v10, v10, 0, s2
    dd 0x38146b0a    ; 0bb58: v_or_b32_e32 v10, v10, v53
    dd 0xbfa205c8    ; 0bb5c: s_cbranch_scc1 1480
    dd 0xcf289115, 0x00160106, 0x0903090b    ; 0bb60: v_dual_max_num_f32 v11, v21, v22 :: v_dual_cndmask_b32 v9, v6, v9, s3
    dd 0xbf870112    ; 0bb6c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd7600014, 0x0200110a    ; 0bb70: v_readlane_b32 s20, v10, s8
    dd 0xd4120007, 0x02021712    ; 0bb78: v_cmp_eq_f32_e64 s7, v18, v11
    dd 0xbf870003    ; 0bb80: s_delay_alu instid0(VALU_DEP_3)
    dd 0x02101109    ; 0bb84: v_cndmask_b32_e32 v8, v9, v8, vcc_lo
    dd 0xd4120006, 0x02021711    ; 0bb88: v_cmp_eq_f32_e64 s6, v17, v11
    dd 0xd4120004, 0x02021710    ; 0bb90: v_cmp_eq_f32_e64 s4, v16, v11
    dd 0xd4120003, 0x0202170f    ; 0bb98: v_cmp_eq_f32_e64 s3, v15, v11
    dd 0x7c24170e    ; 0bba0: v_cmp_eq_f32_e32 vcc_lo, v14, v11
    dd 0xd5010007, 0x00160f08    ; 0bba4: v_cndmask_b32_e64 v7, v8, v7, s5
    dd 0xd5010008, 0x00190680    ; 0bbac: v_cndmask_b32_e64 v8, 0, 3, s6
    dd 0xbe850807    ; 0bbb4: s_ctz_i32_b32 s5, s7
    dd 0xbf078007    ; 0bbb8: s_cmp_lg_u32 s7, 0
    dd 0xbf870112    ; 0bbbc: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010006, 0x000a0d07    ; 0bbc0: v_cndmask_b32_e64 v6, v7, v6, s2
    dd 0xd5010007, 0x00110508    ; 0bbc8: v_cndmask_b32_e64 v7, v8, 2, s4
    dd 0x98158005    ; 0bbd0: s_cselect_b32 s21, s5, 0
    dd 0x8102c107    ; 0bbd4: s_add_co_i32 s2, s7, -1
    dd 0xbf870112    ; 0bbd8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd7600013, 0x02001106    ; 0bbdc: v_readlane_b32 s19, v6, s8
    dd 0xd5010006, 0x000d0307    ; 0bbe4: v_cndmask_b32_e64 v6, v7, 1, s3
    dd 0x8b020207    ; 0bbec: s_and_b32 s2, s7, s2
    dd 0xbf870091    ; 0bbf0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010006, 0x01a90106    ; 0bbf4: v_cndmask_b32_e64 v6, v6, 0, vcc_lo
    dd 0x380c6b06    ; 0bbfc: v_or_b32_e32 v6, v6, v53
    dd 0xbfa205c5    ; 0bc00: s_cbranch_scc1 1477
    dd 0xd44a0005, 0x02020280    ; 0bc04: v_cmp_eq_u32_e64 s5, 0, v1
    dd 0xd44a0007, 0x02020281    ; 0bc0c: v_cmp_eq_u32_e64 s7, 1, v1
    dd 0xd44a0008, 0x02020282    ; 0bc14: v_cmp_eq_u32_e64 s8, 2, v1
    dd 0xd5010005, 0x001a0b02    ; 0bc1c: v_cndmask_b32_e64 v5, v2, v5, s6
    dd 0xd7600006, 0x02002b06    ; 0bc24: v_readlane_b32 s6, v6, s21
    dd 0xd44c0002, 0x02020283    ; 0bc2c: v_cmp_gt_u32_e64 s2, 3, v1
    dd 0xd5010006, 0x00141880    ; 0bc34: v_cndmask_b32_e64 v6, 0, s12, s5
    dd 0xd5010007, 0x00141680    ; 0bc3c: v_cndmask_b32_e64 v7, 0, s11, s5
    dd 0xd5010008, 0x00141c80    ; 0bc44: v_cndmask_b32_e64 v8, 0, s14, s5
    dd 0xd5010009, 0x00141a80    ; 0bc4c: v_cndmask_b32_e64 v9, 0, s13, s5
    dd 0xd5010004, 0x00120905    ; 0bc54: v_cndmask_b32_e64 v4, v5, v4, s4
    dd 0xd5010005, 0x001c2106    ; 0bc5c: v_cndmask_b32_e64 v5, v6, s16, s7
    dd 0xd5010006, 0x001c1f07    ; 0bc64: v_cndmask_b32_e64 v6, v7, s15, s7
    dd 0xd5010007, 0x001c2508    ; 0bc6c: v_cndmask_b32_e64 v7, v8, s18, s7
    dd 0xd5010009, 0x001c2309    ; 0bc74: v_cndmask_b32_e64 v9, v9, s17, s7
    dd 0xd5010003, 0x000e0704    ; 0bc7c: v_cndmask_b32_e64 v3, v4, v3, s3
    dd 0xaa848322    ; 0bc84: s_mul_u64 s[4:5], s[34:35], 3
    dd 0xd501000b, 0x00202706    ; 0bc88: v_cndmask_b32_e64 v11, v6, s19, s8
    dd 0xd5010008, 0x00200d07    ; 0bc90: v_cndmask_b32_e64 v8, v7, s6, s8
    dd 0xd501000a, 0x00202909    ; 0bc98: v_cndmask_b32_e64 v10, v9, s20, s8
    dd 0x02040503    ; 0bca0: v_cndmask_b32_e32 v2, v3, v2, vcc_lo
    dd 0xbf870091    ; 0bca4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd7600003, 0x02002b02    ; 0bca8: v_readlane_b32 s3, v2, s21
    dd 0xd5010009, 0x00200705    ; 0bcb0: v_cndmask_b32_e64 v9, v5, s3, s8
    dd 0xbe862002    ; 0bcb8: s_and_saveexec_b32 s6, s2
    dd 0xbfa5047d    ; 0bcbc: s_cbranch_execz 1149
    dd 0xd60b0002, 0x04050733    ; 0bcc0: v_mad_u32_u24 v2, v51, 3, v1
    dd 0x7e060280    ; 0bcc8: v_mov_b32_e32 v3, 0
    dd 0xa007800b    ; 0bccc: s_add_f32 s7, s11, 0
    dd 0x8b087e46    ; 0bcd0: s_and_b32 s8, s70, exec_lo
    dd 0xbf88ff83    ; 0bcd4: s_wait_alu depctr_vm_vsrc(0)
    dd 0x301a0482    ; 0bcd8: v_lshlrev_b32_e32 v13, 2, v2
    dd 0x50080404    ; 0bcdc: v_add_nc_u64_e32 v[4:5], s[4:5], v[2:3]
    dd 0xa0070f07    ; 0bce0: s_add_f32 s7, s7, s15
    dd 0xbf881f9f    ; 0bce4: s_wait_alu depctr_va_vdst(1)
    dd 0xd8347400, 0x00000a0d    ; 0bce8: ds_store_b32 v13, v10 offset:29696
    dd 0xa0071307    ; 0bcf0: s_add_f32 s7, s7, s19
    dd 0x3e080882    ; 0bcf4: v_lshlrev_b64_e32 v[4:5], 2, v[4:5]
    dd 0xbf87009a    ; 0bcf8: s_delay_alu instid0(SALU_CYCLE_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xa007ff07, 0x1e3ce508    ; 0bcfc: s_add_f32 s7, s7, 0x1e3ce508
    dd 0x500c0836    ; 0bd04: v_add_nc_u64_e32 v[6:7], s[54:55], v[4:5]
    dd 0x50080838    ; 0bd08: v_add_nc_u64_e32 v[4:5], s[56:57], v[4:5]
    dd 0xbf870129    ; 0bd0c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xd6fc7c03, 0x042c0e07    ; 0bd10: v_div_scale_f32 v3, null, s7, s7, v11
    dd 0xd6fc6a0e, 0x042c0f0b    ; 0bd18: v_div_scale_f32 v14, vcc_lo, v11, s7, v11
    dd 0x7e1e5503    ; 0bd20: v_rcp_f32_e32 v15, v3
    dd 0x7e000000    ; 0bd24: v_nop
    dd 0xbf870095    ; 0bd28: s_delay_alu instid0(TRANS32_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6130010, 0x23ca1f03    ; 0bd2c: v_fma_f32 v16, -v3, v15, 1.0
    dd 0x561e1f10    ; 0bd34: v_fmac_f32_e32 v15, v16, v15
    dd 0xbf870091    ; 0bd38: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x10201f0e    ; 0bd3c: v_mul_f32_e32 v16, v14, v15
    dd 0xd6130011, 0x243a2103    ; 0bd40: v_fma_f32 v17, -v3, v16, v14
    dd 0xbf870091    ; 0bd48: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x56201f11    ; 0bd4c: v_fmac_f32_e32 v16, v17, v15
    dd 0xd6130003, 0x243a2103    ; 0bd50: v_fma_f32 v3, -v3, v16, v14
    dd 0xbf870091    ; 0bd58: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6370003, 0x04421f03    ; 0bd5c: v_div_fmas_f32 v3, v3, v15, v16
    dd 0xd6270003, 0x042c0f03    ; 0bd64: v_div_fixup_f32 v3, v3, s7, v11
    dd 0xbf870001    ; 0bd6c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x10060645    ; 0bd70: v_mul_f32_e32 v3, s69, v3
    dd 0xbfa1043b    ; 0bd74: s_cbranch_scc0 1083
    dd 0xbf880f9f    ; 0bd78: s_wait_alu depctr_va_vdst(0)
    dd 0xee06807c, 0x05000000, 0x00000006    ; 0bd7c: global_store_b32 v[6:7], v10, off
    dd 0xee06807c, 0x01800000, 0x00000004    ; 0bd88: global_store_b32 v[4:5], v3, off
    dd 0xbfc50000    ; 0bd94: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 0bd98: s_wait_alu depctr_vm_vsrc(0)
    dd 0x38081aff, 0x00011c00    ; 0bd9c: v_or_b32_e32 v4, 0x11c00, v13
    dd 0x4a0a1aff, 0x00011d80    ; 0bda4: v_add_nc_u32_e32 v5, 0x11d80, v13
    dd 0xbf881f9f    ; 0bdac: s_wait_alu depctr_va_vdst(1)
    dd 0xd8340000, 0x00000a04    ; 0bdb0: ds_store_b32 v4, v10
    dd 0xbf880f9f    ; 0bdb8: s_wait_alu depctr_va_vdst(0)
    dd 0xd8340000, 0x00000305    ; 0bdbc: ds_store_b32 v5, v3
    dd 0xbfa0042f    ; 0bdc4: s_branch 1071
    dd 0x7e120280    ; 0bdc8: v_mov_b32_e32 v9, 0
    dd 0xbe820080    ; 0bdcc: s_mov_b32 s2, 0
    dd 0xbf870009    ; 0bdd0: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbf068102    ; 0bdd4: s_cmp_eq_u32 s2, 1
    dd 0x986a80c1    ; 0bdd8: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf068202    ; 0bddc: s_cmp_eq_u32 s2, 2
    dd 0x02100702    ; 0bde0: v_cndmask_b32_e32 v8, v2, v3, vcc_lo
    dd 0x986a80c1    ; 0bde4: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf068302    ; 0bde8: s_cmp_eq_u32 s2, 3
    dd 0x980180c1    ; 0bdec: s_cselect_b32 s1, -1, 0
    dd 0xbf8700c1    ; 0bdf0: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_1)
    dd 0x02100908    ; 0bdf4: v_cndmask_b32_e32 v8, v8, v4, vcc_lo
    dd 0xbf068402    ; 0bdf8: s_cmp_eq_u32 s2, 4
    dd 0x986a80c1    ; 0bdfc: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf068502    ; 0be00: s_cmp_eq_u32 s2, 5
    dd 0xd5010008, 0x00060b08    ; 0be04: v_cndmask_b32_e64 v8, v8, v5, s1
    dd 0x980180c1    ; 0be0c: s_cselect_b32 s1, -1, 0
    dd 0x81028102    ; 0be10: s_add_co_i32 s2, s2, 1
    dd 0xbf870099    ; 0be14: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xbf06023e    ; 0be18: s_cmp_eq_u32 s62, s2
    dd 0x02100d08    ; 0be1c: v_cndmask_b32_e32 v8, v8, v6, vcc_lo
    dd 0xbf88ff83    ; 0be20: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870091    ; 0be24: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501000a, 0x00060f08    ; 0be28: v_cndmask_b32_e64 v10, v8, v7, s1
    dd 0x3416149f    ; 0be30: v_ashrrev_i32_e32 v11, 31, v10
    dd 0xbf870001    ; 0be34: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd652000a, 0x0439050a    ; 0be38: v_lshl_add_u64 v[10:11], v[10:11], 2, v[14:15]
    dd 0xbf880f9f    ; 0be40: s_wait_alu depctr_va_vdst(0)
    dd 0xee05007c, 0x00000008, 0x0000000a    ; 0be44: global_load_b32 v8, v[10:11], off
    dd 0xbfc00000    ; 0be50: s_wait_loadcnt 0x0
    dd 0x06121109    ; 0be54: v_add_f32_e32 v9, v9, v8
    dd 0xbfa1ffdd    ; 0be58: s_cbranch_scc0 65501
    dd 0xd72c0008, 0x02007d00    ; 0be5c: v_mul_lo_u32 v8, v0, s62
    dd 0xbf06813e    ; 0be64: s_cmp_eq_u32 s62, 1
    dd 0xbf8701d2    ; 0be68: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_4) | instid1(VALU_DEP_3)
    dd 0x062412ff, 0x1e3ce508    ; 0be6c: v_add_f32_e32 v18, 0x1e3ce508, v9
    dd 0xbe830080    ; 0be74: s_mov_b32 s3, 0
    dd 0x7e120280    ; 0be78: v_mov_b32_e32 v9, 0
    dd 0x980180c1    ; 0be7c: s_cselect_b32 s1, -1, 0
    dd 0xbe82003e    ; 0be80: s_mov_b32 s2, s62
    dd 0x30261082    ; 0be84: v_lshlrev_b32_e32 v19, 2, v8
    dd 0xbf88ff83    ; 0be88: s_wait_alu depctr_vm_vsrc(0)
    dd 0x3e141082    ; 0be8c: v_lshlrev_b64_e32 v[10:11], 2, v[8:9]
    dd 0xaa840222    ; 0be90: s_mul_u64 s[4:5], s[34:35], s[2:3]
    dd 0xbf870481    ; 0be94: s_delay_alu instid0(VALU_DEP_1) | instid1(SALU_CYCLE_1)
    dd 0xd652000c, 0x04290404    ; 0be98: v_lshl_add_u64 v[12:13], s[4:5], 2, v[10:11]
    dd 0xbf870001    ; 0bea0: s_delay_alu instid0(VALU_DEP_1)
    dd 0x50141836    ; 0bea4: v_add_nc_u64_e32 v[10:11], s[54:55], v[12:13]
    dd 0x50181838    ; 0bea8: v_add_nc_u64_e32 v[12:13], s[56:57], v[12:13]
    dd 0xbfa0001e    ; 0beac: s_branch 30
    dd 0xee06807c, 0x08080000, 0x0000000a    ; 0beb0: global_store_b32 v[10:11], v16, off scope:SCOPE_DEV
    dd 0xbfc50000    ; 0bebc: s_wait_xcnt 0x0
    dd 0xbf880f9f    ; 0bec0: s_wait_alu depctr_va_vdst(0)
    dd 0xee06807c, 0x04880000, 0x0000000c    ; 0bec4: global_store_b32 v[12:13], v9, off scope:SCOPE_DEV
    dd 0xbf88ff83    ; 0bed0: s_wait_alu depctr_vm_vsrc(0)
    dd 0x50141484    ; 0bed4: v_add_nc_u64_e32 v[10:11], 4, v[10:11]
    dd 0xbfc50000    ; 0bed8: s_wait_xcnt 0x0
    dd 0x50181884    ; 0bedc: v_add_nc_u64_e32 v[12:13], 4, v[12:13]
    dd 0xcf410003, 0x00080084, 0x13001309    ; 0bee0: v_dual_add_nc_u32 v9, s3, v8 :: v_dual_add_nc_u32 v19, 4, v19
    dd 0x81038103    ; 0beec: s_add_co_i32 s3, s3, 1
    dd 0xbf870099    ; 0bef0: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xbf06033e    ; 0bef4: s_cmp_eq_u32 s62, s3
    dd 0x32221283    ; 0bef8: v_lshrrev_b32_e32 v17, 3, v9
    dd 0xd5180009, 0x02010309    ; 0befc: v_lshlrev_b32_e64 v9, v9, 1
    dd 0xbf870092    ; 0bf04: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x362222ff, 0x1ffffffc    ; 0bf08: v_and_b32_e32 v17, 0x1ffffffc, v17
    dd 0xd6350010, 0x04451910    ; 0bf10: v_mad_u32 v16, v16, 12, v17
    dd 0xbf880f9f    ; 0bf18: s_wait_alu depctr_va_vdst(0)
    dd 0xd8286200, 0x00000910    ; 0bf1c: ds_or_b32 v16, v9 offset:25088
    dd 0xbfa20052    ; 0bf24: s_cbranch_scc1 82
    dd 0xbf068103    ; 0bf28: s_cmp_eq_u32 s3, 1
    dd 0x986a80c1    ; 0bf2c: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf068203    ; 0bf30: s_cmp_eq_u32 s3, 2
    dd 0xbf88ff83    ; 0bf34: s_wait_alu depctr_vm_vsrc(0)
    dd 0x02120702    ; 0bf38: v_cndmask_b32_e32 v9, v2, v3, vcc_lo
    dd 0x986a80c1    ; 0bf3c: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf068303    ; 0bf40: s_cmp_eq_u32 s3, 3
    dd 0x980280c1    ; 0bf44: s_cselect_b32 s2, -1, 0
    dd 0xbf8700c1    ; 0bf48: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_1)
    dd 0x02120909    ; 0bf4c: v_cndmask_b32_e32 v9, v9, v4, vcc_lo
    dd 0xbf068403    ; 0bf50: s_cmp_eq_u32 s3, 4
    dd 0x986a80c1    ; 0bf54: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf068503    ; 0bf58: s_cmp_eq_u32 s3, 5
    dd 0xd5010009, 0x000a0b09    ; 0bf5c: v_cndmask_b32_e64 v9, v9, v5, s2
    dd 0x980280c1    ; 0bf64: s_cselect_b32 s2, -1, 0
    dd 0x8b047e46    ; 0bf68: s_and_b32 s4, s70, exec_lo
    dd 0xbf870091    ; 0bf6c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x02120d09    ; 0bf70: v_cndmask_b32_e32 v9, v9, v6, vcc_lo
    dd 0xd5010010, 0x000a0f09    ; 0bf74: v_cndmask_b32_e64 v16, v9, v7, s2
    dd 0xbf870001    ; 0bf7c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x3422209f    ; 0bf80: v_ashrrev_i32_e32 v17, 31, v16
    dd 0xbf881f9f    ; 0bf84: s_wait_alu depctr_va_vdst(1)
    dd 0xd8347400, 0x00001013    ; 0bf88: ds_store_b32 v19, v16 offset:29696
    dd 0xd6520014, 0x04390510    ; 0bf90: v_lshl_add_u64 v[20:21], v[16:17], 2, v[14:15]
    dd 0xbf880f9f    ; 0bf98: s_wait_alu depctr_va_vdst(0)
    dd 0xee05007c, 0x00000009, 0x00000014    ; 0bf9c: global_load_b32 v9, v[20:21], off
    dd 0xbfc00000    ; 0bfa8: s_wait_loadcnt 0x0
    dd 0xd6fc7c11, 0x04262512    ; 0bfac: v_div_scale_f32 v17, null, v18, v18, v9
    dd 0xbf88ff83    ; 0bfb4: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbfc50000    ; 0bfb8: s_wait_xcnt 0x0
    dd 0xd6fc6a14, 0x04262509    ; 0bfbc: v_div_scale_f32 v20, vcc_lo, v9, v18, v9
    dd 0xbf8702a2    ; 0bfc4: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(TRANS32_DEP_1)
    dd 0x7e2a5511    ; 0bfc8: v_rcp_f32_e32 v21, v17
    dd 0x7e000000    ; 0bfcc: v_nop
    dd 0xd6130016, 0x23ca2b11    ; 0bfd0: v_fma_f32 v22, -v17, v21, 1.0
    dd 0xbf870091    ; 0bfd8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x562a2b16    ; 0bfdc: v_fmac_f32_e32 v21, v22, v21
    dd 0x102c2b14    ; 0bfe0: v_mul_f32_e32 v22, v20, v21
    dd 0xbf870091    ; 0bfe4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6130017, 0x24522d11    ; 0bfe8: v_fma_f32 v23, -v17, v22, v20
    dd 0x562c2b17    ; 0bff0: v_fmac_f32_e32 v22, v23, v21
    dd 0xbf870091    ; 0bff4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6130011, 0x24522d11    ; 0bff8: v_fma_f32 v17, -v17, v22, v20
    dd 0xd6370011, 0x045a2b11    ; 0c000: v_div_fmas_f32 v17, v17, v21, v22
    dd 0xbf870091    ; 0c008: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6270011, 0x04262511    ; 0c00c: v_div_fixup_f32 v17, v17, v18, v9
    dd 0xd5010009, 0x00061311    ; 0c014: v_cndmask_b32_e64 v9, v17, v9, s1
    dd 0xbf870001    ; 0c01c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x10121245    ; 0c020: v_mul_f32_e32 v9, s69, v9
    dd 0xbfa1ffa2    ; 0c024: s_cbranch_scc0 65442
    dd 0xee06807c, 0x08000000, 0x0000000a    ; 0c028: global_store_b32 v[10:11], v16, off
    dd 0xbf880f9f    ; 0c034: s_wait_alu depctr_va_vdst(0)
    dd 0xee06807c, 0x04800000, 0x0000000c    ; 0c038: global_store_b32 v[12:13], v9, off
    dd 0x4a2226ff, 0x00011c00    ; 0c044: v_add_nc_u32_e32 v17, 0x11c00, v19
    dd 0x4a2826ff, 0x00011d80    ; 0c04c: v_add_nc_u32_e32 v20, 0x11d80, v19
    dd 0xbf881f9f    ; 0c054: s_wait_alu depctr_va_vdst(1)
    dd 0xd8340000, 0x00001011    ; 0c058: ds_store_b32 v17, v16
    dd 0xbf880f9f    ; 0c060: s_wait_alu depctr_va_vdst(0)
    dd 0xd8340000, 0x00000914    ; 0c064: ds_store_b32 v20, v9
    dd 0xbfa0ff98    ; 0c06c: s_branch 65432
    dd 0x8c7e127e    ; 0c070: s_or_b32 exec_lo, exec_lo, s18
    dd 0xbfa0f264    ; 0c074: s_branch 62052
    dd 0xbe832002    ; 0c078: s_and_saveexec_b32 s3, s2
    dd 0xbf870009    ; 0c07c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8d0d037e    ; 0c080: s_xor_b32 s13, exec_lo, s3
    dd 0xbfa50072    ; 0c084: s_cbranch_execz 114
    dd 0xbfc00000    ; 0c088: s_wait_loadcnt 0x0
    dd 0xbf88ff83    ; 0c08c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf451083, 0x00000082, 0x02000001    ; 0c090: v_dual_lshlrev_b32 v1, 3, v0 :: v_dual_lshlrev_b32 v2, 2, v0
    dd 0x7c920081    ; 0c09c: v_cmp_lt_u32_e32 vcc_lo, 1, v0
    dd 0xd4490003, 0x02020083    ; 0c0a0: v_cmp_lt_u32_e64 s3, 3, v0
    dd 0xd4490004, 0x02020087    ; 0c0a8: v_cmp_lt_u32_e64 s4, 7, v0
    dd 0xd4490005, 0x0202008f    ; 0c0b0: v_cmp_lt_u32_e64 s5, 15, v0
    dd 0xd44a0006, 0x0202009f    ; 0c0b8: v_cmp_eq_u32_e64 s6, 31, v0
    dd 0x4a0602ff, 0x00013700    ; 0c0c0: v_add_nc_u32_e32 v3, 0x13700, v1
    dd 0x4a0804ff, 0x0000007c    ; 0c0c8: v_add_nc_u32_e32 v4, 0x7c, v2
    dd 0x4a0a04ff, 0x00000078    ; 0c0d0: v_add_nc_u32_e32 v5, 0x78, v2
    dd 0x4a0c04ff, 0x00000070    ; 0c0d8: v_add_nc_u32_e32 v6, 0x70, v2
    dd 0xbe8e00ff, 0x00000060    ; 0c0e0: s_mov_b32 s14, 0x60
    dd 0xbf870009    ; 0c0e8: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf41200e, 0x000200c0, 0x08140207    ; 0c0ec: v_dual_add_nc_u32 v7, s14, v2 :: v_dual_bitop2_b32 v8, 64, v2 bitop3:0x14
    dd 0x4a1202ff, 0x00013a00    ; 0c0f8: v_add_nc_u32_e32 v9, 0x13a00, v1
    dd 0x360208ff, 0x0000007c    ; 0c100: v_and_b32_e32 v1, 0x7c, v4
    dd 0x36080aff, 0x0000007c    ; 0c108: v_and_b32_e32 v4, 0x7c, v5
    dd 0x360a0cff, 0x0000007c    ; 0c110: v_and_b32_e32 v5, 0x7c, v6
    dd 0x360c0eff, 0x0000007c    ; 0c118: v_and_b32_e32 v6, 0x7c, v7
    dd 0x91077e07    ; 0c120: s_and_not1_b32 s7, s7, exec_lo
    dd 0x8b060c06    ; 0c124: s_and_b32 s6, s6, s12
    dd 0xbf885f9f    ; 0c128: s_wait_alu depctr_va_vdst(5)
    dd 0xd9d80000, 0x02000003    ; 0c12c: ds_load_b64 v[2:3], v3
    dd 0x8c070607    ; 0c134: s_or_b32 s7, s7, s6
    dd 0xbfc60000    ; 0c138: s_wait_dscnt 0x0
    dd 0xcf555090, 0x00020090, 0x0a000307    ; 0c13c: v_dual_lshrrev_b32 v7, 16, v2 :: v_dual_lshrrev_b32 v10, 16, v3
    dd 0x361604ff, 0x0000ffff    ; 0c148: v_and_b32_e32 v11, 0xffff, v2
    dd 0xbf88ff83    ; 0c150: s_wait_alu depctr_vm_vsrc(0)
    dd 0x360606ff, 0x0000ffff    ; 0c154: v_and_b32_e32 v3, 0xffff, v3
    dd 0xbf870092    ; 0c15c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf450090, 0x00020107, 0x07000b02    ; 0c160: v_dual_lshlrev_b32 v2, 16, v2 :: v_dual_add_nc_u32 v7, v7, v11
    dd 0x4a160707    ; 0c16c: v_add_nc_u32_e32 v11, v7, v3
    dd 0xbf870001    ; 0c170: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4a06150b    ; 0c174: v_add_nc_u32_e32 v3, v11, v10
    dd 0xbf880f9f    ; 0c178: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x01000301    ; 0c17c: ds_bpermute_b32 v1, v1, v3
    dd 0xbfc60000    ; 0c184: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 0c188: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd5010001, 0x00010101    ; 0c18c: v_cndmask_b32_e64 v1, v1, 0, s0
    dd 0xbf870001    ; 0c194: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4a020701    ; 0c198: v_add_nc_u32_e32 v1, v1, v3
    dd 0xbf880f9f    ; 0c19c: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x04000104    ; 0c1a0: ds_bpermute_b32 v4, v4, v1
    dd 0xbfc60000    ; 0c1a8: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 0c1ac: s_wait_alu depctr_vm_vsrc(0)
    dd 0x02080880    ; 0c1b0: v_cndmask_b32_e32 v4, 0, v4, vcc_lo
    dd 0xbf870001    ; 0c1b4: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4a020304    ; 0c1b8: v_add_nc_u32_e32 v1, v4, v1
    dd 0xbf880f9f    ; 0c1bc: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x04000105    ; 0c1c0: ds_bpermute_b32 v4, v5, v1
    dd 0xbfc60000    ; 0c1c8: s_wait_dscnt 0x0
    dd 0xd5010004, 0x000e0880    ; 0c1cc: v_cndmask_b32_e64 v4, 0, v4, s3
    dd 0xbf88ff83    ; 0c1d4: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870001    ; 0c1d8: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4a020304    ; 0c1dc: v_add_nc_u32_e32 v1, v4, v1
    dd 0xbf880f9f    ; 0c1e0: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x04000106    ; 0c1e4: ds_bpermute_b32 v4, v6, v1
    dd 0xbfc60000    ; 0c1ec: s_wait_dscnt 0x0
    dd 0xd5010004, 0x00120880    ; 0c1f0: v_cndmask_b32_e64 v4, 0, v4, s4
    dd 0xbf88ff83    ; 0c1f8: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870001    ; 0c1fc: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4a020304    ; 0c200: v_add_nc_u32_e32 v1, v4, v1
    dd 0xbf880f9f    ; 0c204: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x04000108    ; 0c208: ds_bpermute_b32 v4, v8, v1
    dd 0xbfc60000    ; 0c210: s_wait_dscnt 0x0
    dd 0xd5010004, 0x00160880    ; 0c214: v_cndmask_b32_e64 v4, 0, v4, s5
    dd 0xbf88ff83    ; 0c21c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870091    ; 0c220: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a020304    ; 0c224: v_add_nc_u32_e32 v1, v4, v1
    dd 0x4c080701    ; 0c228: v_sub_nc_u32_e32 v4, v1, v3
    dd 0xbf870131    ; 0c22c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0x4a060f04    ; 0c230: v_add_nc_u32_e32 v3, v4, v7
    dd 0x4a0a1704    ; 0c234: v_add_nc_u32_e32 v5, v4, v11
    dd 0xcc0a4002, 0x0a020902    ; 0c238: v_pk_add_u16 v2, v2, v4 op_sel_hi:[1,0]
    dd 0x7f063905    ; 0c240: v_mov_b16_e32 v3.h, v5.l
    dd 0xbf880f9f    ; 0c244: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340000, 0x00000209    ; 0c248: ds_store_b64 v9, v[2:3]
    dd 0x8c7e0d7e    ; 0c250: s_or_b32 exec_lo, exec_lo, s13
    dd 0xbfa0f850    ; 0c254: s_branch 63568
    dd 0x8c7e037e    ; 0c258: s_or_b32 exec_lo, exec_lo, s3
    dd 0xbfa0f79b    ; 0c25c: s_branch 63387
    dd 0x8c7e0a7e    ; 0c260: s_or_b32 exec_lo, exec_lo, s10
    dd 0xbfa0e713    ; 0c264: s_branch 59155
    dd 0xbe81007e    ; 0c268: s_mov_b32 s1, exec_lo
    dd 0x7d88000d    ; 0c26c: v_cmpx_gt_i32_e32 s13, v0
    dd 0xbfa50125    ; 0c270: s_cbranch_execz 293
    dd 0xa982ff3a, 0x00000050    ; 0c274: s_add_nc_u64 s[2:3], s[58:59], 0x50
    dd 0xbe840080    ; 0c27c: s_mov_b32 s4, 0
    dd 0x7e0a0280    ; 0c280: v_mov_b32_e32 v5, 0
    dd 0xbe880080    ; 0c284: s_mov_b32 s8, 0
    dd 0xbfa0001a    ; 0c288: s_branch 26
    dd 0x8c7e097e    ; 0c28c: s_or_b32 exec_lo, exec_lo, s9
    dd 0xbf88ff83    ; 0c290: s_wait_alu depctr_vm_vsrc(0)
    dd 0x30080282    ; 0c294: v_lshlrev_b32_e32 v4, 2, v1
    dd 0xbf870001    ; 0c298: s_delay_alu instid0(VALU_DEP_1)
    dd 0x5004090e    ; 0c29c: v_add_nc_u64_e32 v[2:3], v[14:15], v[4:5]
    dd 0xbf880f9f    ; 0c2a0: s_wait_alu depctr_va_vdst(0)
    dd 0xee06807c, 0x03000000, 0x00001002    ; 0c2a4: global_store_b32 v[2:3], v6, off offset:16
    dd 0xbfc00000    ; 0c2b0: s_wait_loadcnt 0x0
    dd 0xbf850001    ; 0c2b4: s_clause 0x1
    dd 0xee06807c, 0x08000000, 0x00005002    ; 0c2b8: global_store_b32 v[2:3], v16, off offset:80
    dd 0xee06807c, 0x00000000, 0x00009002    ; 0c2c4: global_store_b32 v[2:3], v0, off offset:144
    dd 0xbfc50000    ; 0c2d0: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 0c2d4: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a0000ff, 0x00000100    ; 0c2d8: v_add_nc_u32_e32 v0, 0x100, v0
    dd 0xbf8704a1    ; 0c2e0: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x7c86000d    ; 0c2e4: v_cmp_le_i32_e32 vcc_lo, s13, v0
    dd 0x8c08086a    ; 0c2e8: s_or_b32 s8, vcc_lo, s8
    dd 0x917e087e    ; 0c2ec: s_and_not1_b32 exec_lo, exec_lo, s8
    dd 0xbfa50105    ; 0c2f0: s_cbranch_execz 261
    dd 0xd72c0004, 0x02001900    ; 0c2f4: v_mul_lo_u32 v4, v0, s12
    dd 0xbf88ff83    ; 0c2fc: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e020305    ; 0c300: v_mov_b32_e32 v1, v5
    dd 0xbf870191    ; 0c304: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x3e040082    ; 0c308: v_lshlrev_b64_e32 v[2:3], 2, v[0:1]
    dd 0xcf555091, 0x00040095, 0x01000406    ; 0c30c: v_dual_lshrrev_b32 v6, 17, v4 :: v_dual_lshrrev_b32 v1, 21, v4
    dd 0xbf870002    ; 0c318: s_delay_alu instid0(VALU_DEP_2)
    dd 0x50100436    ; 0c31c: v_add_nc_u64_e32 v[8:9], s[54:55], v[2:3]
    dd 0x5014040a    ; 0c320: v_add_nc_u64_e32 v[10:11], s[10:11], v[2:3]
    dd 0x50180438    ; 0c324: v_add_nc_u64_e32 v[12:13], s[56:57], v[2:3]
    dd 0xbf880f9f    ; 0c328: s_wait_alu depctr_va_vdst(0)
    dd 0xee05007c, 0x00000002, 0x00000008    ; 0c32c: global_load_b32 v2, v[8:9], off
    dd 0xee05007c, 0x00000004, 0x0000000a    ; 0c338: global_load_b32 v4, v[10:11], off
    dd 0xee05007c, 0x00000010, 0x0000000c    ; 0c344: global_load_b32 v16, v[12:13], off
    dd 0xbfc00002    ; 0c350: s_wait_loadcnt 0x2
    dd 0x30060481    ; 0c354: v_lshlrev_b32_e32 v3, 1, v2
    dd 0xbf870001    ; 0c358: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd60b0001, 0x040dff01, 0x00000300    ; 0c35c: v_mad_u32_u24 v1, v1, 0x300, v3
    dd 0x4a0606ff, 0x00013a00    ; 0c368: v_add_nc_u32_e32 v3, 0x13a00, v3
    dd 0xbf881f9f    ; 0c370: s_wait_alu depctr_va_vdst(1)
    dd 0xd8f07400, 0x01000001    ; 0c374: ds_load_u16 v1, v1 offset:29696
    dd 0xbfc50002    ; 0c37c: s_wait_xcnt 0x2
    dd 0xbf880f83    ; 0c380: s_wait_alu depctr_va_vdst(0) depctr_vm_vsrc(0)
    dd 0xd8f00000, 0x08000003    ; 0c384: ds_load_u16 v8, v3
    dd 0xbfc80101    ; 0c38c: s_wait_loadcnt_dscnt 0x101
    dd 0x4a0e0304    ; 0c390: v_add_nc_u32_e32 v7, v4, v1
    dd 0xbf8700a1    ; 0c394: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xcf552084, 0x0007008f, 0x01400704    ; 0c398: v_dual_lshrrev_b32 v4, 4, v7 :: v_dual_bitop2_b32 v1, 15, v7 bitop3:0x40
    dd 0xbfc60000    ; 0c3a4: s_wait_dscnt 0x0
    dd 0x4a081104    ; 0c3a8: v_add_nc_u32_e32 v4, v4, v8
    dd 0xbf870001    ; 0c3ac: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd6fa000e, 0x00e9ff04, 0x000000d0    ; 0c3b0: v_mad_nc_u64_u32 v[14:15], v4, 0xd0, s[58:59]
    dd 0xbe89007e    ; 0c3bc: s_mov_b32 s9, exec_lo
    dd 0xbfc50000    ; 0c3c0: s_wait_xcnt 0x0
    dd 0x7d940280    ; 0c3c4: v_cmpx_eq_u32_e32 0, v1
    dd 0xbfa5ffb0    ; 0c3c8: s_cbranch_execz 65456
    dd 0xbf88ff83    ; 0c3cc: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a0606ff, 0xfffffa00    ; 0c3d0: v_add_nc_u32_e32 v3, 0xfffffa00, v3
    dd 0xbf880f9f    ; 0c3d8: s_wait_alu depctr_va_vdst(0)
    dd 0xd8f00000, 0x03000003    ; 0c3dc: ds_load_u16 v3, v3
    dd 0xbfc60000    ; 0c3e4: s_wait_dscnt 0x0
    dd 0x4c140f03    ; 0c3e8: v_sub_nc_u32_e32 v10, v3, v7
    dd 0xbf870001    ; 0c3ec: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7c981490    ; 0c3f0: v_cmp_gt_u32_e32 vcc_lo, 16, v10
    dd 0xbf88ff83    ; 0c3f4: s_wait_alu depctr_vm_vsrc(0)
    dd 0x26061490    ; 0c3f8: v_min_u32_e32 v3, 16, v10
    dd 0xbf880f9f    ; 0c3fc: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x01000000, 0x0000000e    ; 0c400: global_store_b128 v[14:15], v[2:5], off
    dd 0xbfc50000    ; 0c40c: s_wait_xcnt 0x0
    dd 0x8b7e6a7e    ; 0c410: s_and_b32 exec_lo, exec_lo, vcc_lo
    dd 0xbfa5ff9d    ; 0c414: s_cbranch_execz 65437
    dd 0xbf88ff83    ; 0c418: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a040683    ; 0c41c: v_add_nc_u32_e32 v2, 3, v3
    dd 0xbf8700a1    ; 0c420: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x3616049c    ; 0c424: v_and_b32_e32 v11, 28, v2
    dd 0xbe85007e    ; 0c428: s_mov_b32 s5, exec_lo
    dd 0x7d98070b    ; 0c42c: v_cmpx_gt_u32_e32 v11, v3
    dd 0xbfa50020    ; 0c430: s_cbranch_execz 32
    dd 0x4c0e070b    ; 0c434: v_sub_nc_u32_e32 v7, v11, v3
    dd 0x7c981490    ; 0c438: v_cmp_gt_u32_e32 vcc_lo, 16, v10
    dd 0xbe860080    ; 0c43c: s_mov_b32 s6, 0
    dd 0xca120105, 0x03021490    ; 0c440: v_dual_mov_b32 v3, v5 :: v_dual_cndmask_b32 v2, 16, v10
    dd 0xbf870091    ; 0c448: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x30040482    ; 0c44c: v_lshlrev_b32_e32 v2, 2, v2
    dd 0xd6fa0002, 0x0409ff04, 0x000000d0    ; 0c450: v_mad_nc_u64_u32 v[2:3], v4, 0xd0, v[2:3]
    dd 0xbf870001    ; 0c45c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x50040402    ; 0c460: v_add_nc_u64_e32 v[2:3], s[2:3], v[2:3]
    dd 0xbf880f9f    ; 0c464: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850002    ; 0c468: s_clause 0x2
    dd 0xee06807c, 0x03000000, 0xffffc002    ; 0c46c: global_store_b32 v[2:3], v6, off offset:-64
    dd 0xee06807c, 0x02800000, 0x00000002    ; 0c478: global_store_b32 v[2:3], v5, off
    dd 0xee06807c, 0x02800000, 0x00004002    ; 0c484: global_store_b32 v[2:3], v5, off offset:64
    dd 0xbfc50000    ; 0c490: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 0c494: s_wait_alu depctr_vm_vsrc(0)
    dd 0x50040484    ; 0c498: v_add_nc_u64_e32 v[2:3], 4, v[2:3]
    dd 0x4a0e0ec1    ; 0c49c: v_add_nc_u32_e32 v7, -1, v7
    dd 0xbf8704a1    ; 0c4a0: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x7c940e80    ; 0c4a4: v_cmp_eq_u32_e32 vcc_lo, 0, v7
    dd 0x8c06066a    ; 0c4a8: s_or_b32 s6, vcc_lo, s6
    dd 0x917e067e    ; 0c4ac: s_and_not1_b32 exec_lo, exec_lo, s6
    dd 0xbfa6ffec    ; 0c4b0: s_cbranch_execnz 65516
    dd 0x8c7e057e    ; 0c4b4: s_or_b32 exec_lo, exec_lo, s5
    dd 0x7c981690    ; 0c4b8: v_cmp_gt_u32_e32 vcc_lo, 16, v11
    dd 0x8b7e6a7e    ; 0c4bc: s_and_b32 exec_lo, exec_lo, vcc_lo
    dd 0xbfa5ff72    ; 0c4c0: s_cbranch_execz 65394
    dd 0xca100106, 0x07080106    ; 0c4c4: v_dual_mov_b32 v7, v6 :: v_dual_mov_b32 v8, v6
    dd 0xcf210106, 0x000000c4, 0x11000b09    ; 0c4cc: v_dual_mov_b32 v9, v6 :: v_dual_add_nc_u32 v17, -4, v11
    dd 0x7e060305    ; 0c4d8: v_mov_b32_e32 v3, v5
    dd 0x7c981490    ; 0c4dc: v_cmp_gt_u32_e32 vcc_lo, 16, v10
    dd 0xbe850004    ; 0c4e0: s_mov_b32 s5, s4
    dd 0xbe860004    ; 0c4e4: s_mov_b32 s6, s4
    dd 0xbe870004    ; 0c4e8: s_mov_b32 s7, s4
    dd 0xbe8e0080    ; 0c4ec: s_mov_b32 s14, 0
    dd 0x02041490    ; 0c4f0: v_cndmask_b32_e32 v2, 16, v10, vcc_lo
    dd 0x7e183a06    ; 0c4f4: v_mov_b64_e32 v[12:13], s[6:7]
    dd 0x7e143a04    ; 0c4f8: v_mov_b64_e32 v[10:11], s[4:5]
    dd 0xbf870093    ; 0c4fc: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6460002, 0x02310502    ; 0c500: v_lshl_add_u32 v2, v2, 2, 12
    dd 0x360404ff, 0x000000f0    ; 0c508: v_and_b32_e32 v2, 0xf0, v2
    dd 0xbf870091    ; 0c510: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6fa0002, 0x0409ff04, 0x000000d0    ; 0c514: v_mad_nc_u64_u32 v[2:3], v4, 0xd0, v[2:3]
    dd 0x50040402    ; 0c520: v_add_nc_u64_e32 v[2:3], s[2:3], v[2:3]
    dd 0xbf880f9f    ; 0c524: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850002    ; 0c528: s_clause 0x2
    dd 0xee07407c, 0x03000000, 0xffffc002    ; 0c52c: global_store_b128 v[2:3], v[6:9], off offset:-64
    dd 0xee07407c, 0x05000000, 0x00000002    ; 0c538: global_store_b128 v[2:3], v[10:13], off
    dd 0xee07407c, 0x05000000, 0x00004002    ; 0c544: global_store_b128 v[2:3], v[10:13], off offset:64
    dd 0xbfc50000    ; 0c550: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 0c554: s_wait_alu depctr_vm_vsrc(0)
    dd 0x50040490    ; 0c558: v_add_nc_u64_e32 v[2:3], 16, v[2:3]
    dd 0x4a222284    ; 0c55c: v_add_nc_u32_e32 v17, 4, v17
    dd 0xbf8704a1    ; 0c560: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x7c92228b    ; 0c564: v_cmp_lt_u32_e32 vcc_lo, 11, v17
    dd 0x8c0e0e6a    ; 0c568: s_or_b32 s14, vcc_lo, s14
    dd 0x917e0e7e    ; 0c56c: s_and_not1_b32 exec_lo, exec_lo, s14
    dd 0xbfa6ffec    ; 0c570: s_cbranch_execnz 65516
    dd 0xbfa0ff45    ; 0c574: s_branch 65349
    dd 0xbfc60000    ; 0c578: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 0c57c: s_barrier_signal -1
    dd 0xbfc00002    ; 0c580: s_wait_loadcnt 0x2
    dd 0xbf88ff83    ; 0c584: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf548084, 0x00000004, 0x00000002    ; 0c588: v_dual_lshrrev_b32 v2, 4, v0 :: v_dual_mov_b32 v0, s4
    dd 0x7e020205    ; 0c594: v_mov_b32_e32 v1, s5
    dd 0xbf94ffff    ; 0c598: s_barrier_wait 0xffff
    dd 0xbf880f9f    ; 0c59c: s_wait_alu depctr_va_vdst(0)
    dd 0xd8f00000, 0x01000001    ; 0c5a0: ds_load_u16 v1, v1
    dd 0xd8f00000, 0x00000000    ; 0c5a8: ds_load_u16 v0, v0
    dd 0xbfc60000    ; 0c5b0: s_wait_dscnt 0x0
    dd 0x4a100101    ; 0c5b4: v_add_nc_u32_e32 v8, v1, v0
    dd 0xbe82007e    ; 0c5b8: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 0c5bc: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d921102    ; 0c5c0: v_cmpx_lt_u32_e32 v2, v8
    dd 0xbfa50052    ; 0c5c4: s_cbranch_execz 82
    dd 0x7c946480    ; 0c5c8: v_cmp_eq_u32_e32 vcc_lo, 0, v50
    dd 0xca220080, 0x03046482    ; 0c5cc: v_dual_mov_b32 v3, 0 :: v_dual_lshlrev_b32 v4, 2, v50
    dd 0xbe830080    ; 0c5d4: s_mov_b32 s3, 0
    dd 0xbf870001    ; 0c5d8: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7e0a0303    ; 0c5dc: v_mov_b32_e32 v5, v3
    dd 0xbfa0001b    ; 0c5e0: s_branch 27
    dd 0x8c7e017e    ; 0c5e4: s_or_b32 exec_lo, exec_lo, s1
    dd 0xbfc60000    ; 0c5e8: s_wait_dscnt 0x0
    dd 0xd72c000b, 0x0202160c    ; 0c5ec: v_mul_lo_u32 v11, s12, v11
    dd 0xbf88ff83    ; 0c5f4: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870002    ; 0c5f8: s_delay_alu instid0(VALU_DEP_2)
    dd 0x50000906    ; 0c5fc: v_add_nc_u64_e32 v[0:1], v[6:7], v[4:5]
    dd 0x4a040490    ; 0c600: v_add_nc_u32_e32 v2, 16, v2
    dd 0xbf881f9f    ; 0c604: s_wait_alu depctr_va_vdst(1)
    dd 0xbf850001    ; 0c608: s_clause 0x1
    dd 0xee06807c, 0x05000000, 0x00005000    ; 0c60c: global_store_b32 v[0:1], v10, off offset:80
    dd 0xee06807c, 0x04800000, 0x00009000    ; 0c618: global_store_b32 v[0:1], v9, off offset:144
    dd 0xd44e0001, 0x02021102    ; 0c624: v_cmp_ge_u32_e64 s1, v2, v8
    dd 0x320c1691    ; 0c62c: v_lshrrev_b32_e32 v6, 17, v11
    dd 0x8c030301    ; 0c630: s_or_b32 s3, s1, s3
    dd 0xbf880f9f    ; 0c634: s_wait_alu depctr_va_vdst(0)
    dd 0xee06807c, 0x03000000, 0x00001000    ; 0c638: global_store_b32 v[0:1], v6, off offset:16
    dd 0xbfc50000    ; 0c644: s_wait_xcnt 0x0
    dd 0x917e037e    ; 0c648: s_and_not1_b32 exec_lo, exec_lo, s3
    dd 0xbfa50030    ; 0c64c: s_cbranch_execz 48
    dd 0xbf88ff83    ; 0c650: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd72c0006, 0x02013902    ; 0c654: v_mul_lo_u32 v6, v2, 28
    dd 0xca220080, 0x0a060482    ; 0c65c: v_dual_mov_b32 v10, 0 :: v_dual_lshlrev_b32 v7, 2, v2
    dd 0x7e120280    ; 0c664: v_mov_b32_e32 v9, 0
    dd 0xbf881f9f    ; 0c668: s_wait_alu depctr_va_vdst(1)
    dd 0xd8d8dd00, 0x00000007    ; 0c66c: ds_load_b32 v0, v7 offset:56576
    dd 0xbfc60000    ; 0c674: s_wait_dscnt 0x0
    dd 0x32020098    ; 0c678: v_lshrrev_b32_e32 v1, 24, v0
    dd 0xbf870091    ; 0c67c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd4490001, 0x02020332    ; 0c680: v_cmp_lt_u32_e64 s1, v50, v1
    dd 0xd501000b, 0x00066480    ; 0c688: v_cndmask_b32_e64 v11, 0, v50, s1
    dd 0xbf870091    ; 0c690: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x30161681    ; 0c694: v_lshlrev_b32_e32 v11, 1, v11
    dd 0xd6550006, 0x042e0d07    ; 0c698: v_add3_u32 v6, v7, v6, v11
    dd 0xbf880f9f    ; 0c6a0: s_wait_alu depctr_va_vdst(0)
    dd 0xd8f0a400, 0x0b000006    ; 0c6a4: ds_load_u16 v11, v6 offset:41984
    dd 0xbe842001    ; 0c6ac: s_and_saveexec_b32 s4, s1
    dd 0xbfa50007    ; 0c6b0: s_cbranch_execz 7
    dd 0xbfc60000    ; 0c6b4: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 0c6b8: s_wait_alu depctr_vm_vsrc(0)
    dd 0xca22010b, 0x09061682    ; 0c6bc: v_dual_mov_b32 v9, v11 :: v_dual_lshlrev_b32 v6, 2, v11
    dd 0xbf880f9f    ; 0c6c4: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d8e420, 0x0a000006    ; 0c6c8: ds_load_b32 v10, v6 offset:58400
    dd 0x8c7e047e    ; 0c6d0: s_or_b32 exec_lo, exec_lo, s4
    dd 0xbf88ff83    ; 0c6d4: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd6fa0006, 0x00e9ff02, 0x000000d0    ; 0c6d8: v_mad_nc_u64_u32 v[6:7], v2, 0xd0, s[58:59]
    dd 0xbe81206a    ; 0c6e4: s_and_saveexec_b32 s1, vcc_lo
    dd 0xbfa5ffbe    ; 0c6e8: s_cbranch_execz 65470
    dd 0x360000ff, 0x00000fff    ; 0c6ec: v_and_b32_e32 v0, 0xfff, v0
    dd 0xbf880f9f    ; 0c6f4: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x00000000, 0x00000006    ; 0c6f8: global_store_b128 v[6:7], v[0:3], off
    dd 0xbfa0ffb7    ; 0c704: s_branch 65463
    dd 0x8c7e017e    ; 0c708: s_or_b32 exec_lo, exec_lo, s1
    dd 0xbfa00001    ; 0c70c: s_branch 1
    dd 0x8c7e027e    ; 0c710: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbe812000    ; 0c714: s_and_saveexec_b32 s1, s0
    dd 0xbfa50006    ; 0c718: s_cbranch_execz 6
    dd 0xbf88ff83    ; 0c71c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e000280    ; 0c720: v_mov_b32_e32 v0, 0
    dd 0xbf880f9f    ; 0c724: s_wait_alu depctr_va_vdst(0)
    dd 0xee068034, 0x00080000, 0x00000000    ; 0c728: global_store_b32 v0, v0, s[52:53] scope:SCOPE_DEV
    dd 0xbfb60003    ; 0c734: s_sendmsg sendmsg(MSG_DEALLOC_VGPRS)
    dd 0xbfb00000    ; 0c738: s_endpgm
    dd 0xbf870091    ; 0c73c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003c, 0x003676ff, 0x7fffffff    ; 0c740: v_cndmask_b32_e64 v60, 0x7fffffff, v59, s13
    dd 0x7e7a02fa, 0xff01613c    ; 0c74c: v_mov_b32_dpp v61, v60 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0c754: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x22787b3c    ; 0c758: v_min_i32_e32 v60, v60, v61
    dd 0x7e7a02fa, 0xff01623c    ; 0c75c: v_mov_b32_dpp v61, v60 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0c764: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x22787b3c    ; 0c768: v_min_i32_e32 v60, v60, v61
    dd 0x7e7a02fa, 0xff01643c    ; 0c76c: v_mov_b32_dpp v61, v60 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0c774: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x22787b3c    ; 0c778: v_min_i32_e32 v60, v60, v61
    dd 0x7e7a02fa, 0xff01683c    ; 0c77c: v_mov_b32_dpp v61, v60 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf870001    ; 0c784: s_delay_alu instid0(VALU_DEP_1)
    dd 0x22787b3c    ; 0c788: v_min_i32_e32 v60, v60, v61
    dd 0xbf880f9f    ; 0c78c: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x3d003c36    ; 0c790: ds_bpermute_b32 v61, v54, v60
    dd 0xbfc60000    ; 0c798: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 0c79c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x22787b3c    ; 0c7a0: v_min_i32_e32 v60, v60, v61
    dd 0xbf8704a1    ; 0c7a4: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xd44a000e, 0x0202793b    ; 0c7a8: v_cmp_eq_u32_e64 s14, v59, v60
    dd 0x8b0d0e0d    ; 0c7b0: s_and_b32 s13, s13, s14
    dd 0xd501003c, 0x00350280    ; 0c7b4: v_cndmask_b32_e64 v60, 0, 1, s13
    dd 0xbf8704b1    ; 0c7bc: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xd44d000d, 0x02027880    ; 0c7c0: v_cmp_ne_u32_e64 s13, 0, v60
    dd 0xbf06800d    ; 0c7c8: s_cmp_eq_u32 s13, 0
    dd 0xbe8d080d    ; 0c7cc: s_ctz_i32_b32 s13, s13
    dd 0x98240d0f    ; 0c7d0: s_cselect_b32 s36, s15, s13
    dd 0xbfa0e699    ; 0c7d4: s_branch 59033
    dd 0xbf870091    ; 0c7d8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003b, 0x005e74ff, 0x7fffffff    ; 0c7dc: v_cndmask_b32_e64 v59, 0x7fffffff, v58, s23
    dd 0x7e7802fa, 0xff01613b    ; 0c7e8: v_mov_b32_dpp v60, v59 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0c7f0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2276793b    ; 0c7f4: v_min_i32_e32 v59, v59, v60
    dd 0x7e7802fa, 0xff01623b    ; 0c7f8: v_mov_b32_dpp v60, v59 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0c800: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2276793b    ; 0c804: v_min_i32_e32 v59, v59, v60
    dd 0x7e7802fa, 0xff01643b    ; 0c808: v_mov_b32_dpp v60, v59 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0c810: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2276793b    ; 0c814: v_min_i32_e32 v59, v59, v60
    dd 0x7e7802fa, 0xff01683b    ; 0c818: v_mov_b32_dpp v60, v59 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf870001    ; 0c820: s_delay_alu instid0(VALU_DEP_1)
    dd 0x2276793b    ; 0c824: v_min_i32_e32 v59, v59, v60
    dd 0xbf880f9f    ; 0c828: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x3c003b36    ; 0c82c: ds_bpermute_b32 v60, v54, v59
    dd 0xbfc60000    ; 0c834: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 0c838: s_wait_alu depctr_vm_vsrc(0)
    dd 0x2276793b    ; 0c83c: v_min_i32_e32 v59, v59, v60
    dd 0xbf8704a1    ; 0c840: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x7c94773a    ; 0c844: v_cmp_eq_u32_e32 vcc_lo, v58, v59
    dd 0x8b026a17    ; 0c848: s_and_b32 s2, s23, vcc_lo
    dd 0xd501003b, 0x00090280    ; 0c84c: v_cndmask_b32_e64 v59, 0, 1, s2
    dd 0xbf8704b1    ; 0c854: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0x7c9a7680    ; 0c858: v_cmp_ne_u32_e32 vcc_lo, 0, v59
    dd 0xbf06806a    ; 0c85c: s_cmp_eq_u32 vcc_lo, 0
    dd 0xbe82086a    ; 0c860: s_ctz_i32_b32 s2, vcc_lo
    dd 0x9809020a    ; 0c864: s_cselect_b32 s9, s10, s2
    dd 0xbfa0e6de    ; 0c868: s_branch 59102
    dd 0xbf870091    ; 0c86c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003c, 0x003676ff, 0x7fffffff    ; 0c870: v_cndmask_b32_e64 v60, 0x7fffffff, v59, s13
    dd 0x7e7a02fa, 0xff01613c    ; 0c87c: v_mov_b32_dpp v61, v60 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0c884: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x22787b3c    ; 0c888: v_min_i32_e32 v60, v60, v61
    dd 0x7e7a02fa, 0xff01623c    ; 0c88c: v_mov_b32_dpp v61, v60 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0c894: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x22787b3c    ; 0c898: v_min_i32_e32 v60, v60, v61
    dd 0x7e7a02fa, 0xff01643c    ; 0c89c: v_mov_b32_dpp v61, v60 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0c8a4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x22787b3c    ; 0c8a8: v_min_i32_e32 v60, v60, v61
    dd 0x7e7a02fa, 0xff01683c    ; 0c8ac: v_mov_b32_dpp v61, v60 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf870001    ; 0c8b4: s_delay_alu instid0(VALU_DEP_1)
    dd 0x22787b3c    ; 0c8b8: v_min_i32_e32 v60, v60, v61
    dd 0xbf880f9f    ; 0c8bc: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x3d003c36    ; 0c8c0: ds_bpermute_b32 v61, v54, v60
    dd 0xbfc60000    ; 0c8c8: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 0c8cc: s_wait_alu depctr_vm_vsrc(0)
    dd 0x22787b3c    ; 0c8d0: v_min_i32_e32 v60, v60, v61
    dd 0xbf8704a1    ; 0c8d4: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xd44a000e, 0x0202793b    ; 0c8d8: v_cmp_eq_u32_e64 s14, v59, v60
    dd 0x8b0d0e0d    ; 0c8e0: s_and_b32 s13, s13, s14
    dd 0xd501003c, 0x00350280    ; 0c8e4: v_cndmask_b32_e64 v60, 0, 1, s13
    dd 0xbf8704b1    ; 0c8ec: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xd44d000d, 0x02027880    ; 0c8f0: v_cmp_ne_u32_e64 s13, 0, v60
    dd 0xbf06800d    ; 0c8f8: s_cmp_eq_u32 s13, 0
    dd 0xbe8d080d    ; 0c8fc: s_ctz_i32_b32 s13, s13
    dd 0x98280d0f    ; 0c900: s_cselect_b32 s40, s15, s13
    dd 0xbfa0e7ec    ; 0c904: s_branch 59372
    dd 0xbf870091    ; 0c908: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003b, 0x005e74ff, 0x7fffffff    ; 0c90c: v_cndmask_b32_e64 v59, 0x7fffffff, v58, s23
    dd 0x7e7802fa, 0xff01613b    ; 0c918: v_mov_b32_dpp v60, v59 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0c920: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2276793b    ; 0c924: v_min_i32_e32 v59, v59, v60
    dd 0x7e7802fa, 0xff01623b    ; 0c928: v_mov_b32_dpp v60, v59 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0c930: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2276793b    ; 0c934: v_min_i32_e32 v59, v59, v60
    dd 0x7e7802fa, 0xff01643b    ; 0c938: v_mov_b32_dpp v60, v59 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0c940: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2276793b    ; 0c944: v_min_i32_e32 v59, v59, v60
    dd 0x7e7802fa, 0xff01683b    ; 0c948: v_mov_b32_dpp v60, v59 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf870001    ; 0c950: s_delay_alu instid0(VALU_DEP_1)
    dd 0x2276793b    ; 0c954: v_min_i32_e32 v59, v59, v60
    dd 0xbf880f9f    ; 0c958: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x3c003b36    ; 0c95c: ds_bpermute_b32 v60, v54, v59
    dd 0xbfc60000    ; 0c964: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 0c968: s_wait_alu depctr_vm_vsrc(0)
    dd 0x2276793b    ; 0c96c: v_min_i32_e32 v59, v59, v60
    dd 0xbf8704a1    ; 0c970: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x7c94773a    ; 0c974: v_cmp_eq_u32_e32 vcc_lo, v58, v59
    dd 0x8b026a17    ; 0c978: s_and_b32 s2, s23, vcc_lo
    dd 0xd501003b, 0x00090280    ; 0c97c: v_cndmask_b32_e64 v59, 0, 1, s2
    dd 0xbf8704b1    ; 0c984: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0x7c9a7680    ; 0c988: v_cmp_ne_u32_e32 vcc_lo, 0, v59
    dd 0xbf06806a    ; 0c98c: s_cmp_eq_u32 vcc_lo, 0
    dd 0xbe82086a    ; 0c990: s_ctz_i32_b32 s2, vcc_lo
    dd 0x9809020a    ; 0c994: s_cselect_b32 s9, s10, s2
    dd 0xbfa0e830    ; 0c998: s_branch 59440
    dd 0xbf870091    ; 0c99c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003c, 0x003676ff, 0x7fffffff    ; 0c9a0: v_cndmask_b32_e64 v60, 0x7fffffff, v59, s13
    dd 0x7e7a02fa, 0xff01613c    ; 0c9ac: v_mov_b32_dpp v61, v60 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0c9b4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x22787b3c    ; 0c9b8: v_min_i32_e32 v60, v60, v61
    dd 0x7e7a02fa, 0xff01623c    ; 0c9bc: v_mov_b32_dpp v61, v60 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0c9c4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x22787b3c    ; 0c9c8: v_min_i32_e32 v60, v60, v61
    dd 0x7e7a02fa, 0xff01643c    ; 0c9cc: v_mov_b32_dpp v61, v60 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0c9d4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x22787b3c    ; 0c9d8: v_min_i32_e32 v60, v60, v61
    dd 0x7e7a02fa, 0xff01683c    ; 0c9dc: v_mov_b32_dpp v61, v60 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf870001    ; 0c9e4: s_delay_alu instid0(VALU_DEP_1)
    dd 0x22787b3c    ; 0c9e8: v_min_i32_e32 v60, v60, v61
    dd 0xbf880f9f    ; 0c9ec: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x3d003c36    ; 0c9f0: ds_bpermute_b32 v61, v54, v60
    dd 0xbfc60000    ; 0c9f8: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 0c9fc: s_wait_alu depctr_vm_vsrc(0)
    dd 0x22787b3c    ; 0ca00: v_min_i32_e32 v60, v60, v61
    dd 0xbf8704a1    ; 0ca04: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xd44a000e, 0x0202793b    ; 0ca08: v_cmp_eq_u32_e64 s14, v59, v60
    dd 0x8b0d0e0d    ; 0ca10: s_and_b32 s13, s13, s14
    dd 0xd501003c, 0x00350280    ; 0ca14: v_cndmask_b32_e64 v60, 0, 1, s13
    dd 0xbf8704b1    ; 0ca1c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xd44d000d, 0x02027880    ; 0ca20: v_cmp_ne_u32_e64 s13, 0, v60
    dd 0xbf06800d    ; 0ca28: s_cmp_eq_u32 s13, 0
    dd 0xbe8d080d    ; 0ca2c: s_ctz_i32_b32 s13, s13
    dd 0x982c0d0f    ; 0ca30: s_cselect_b32 s44, s15, s13
    dd 0xbfa0e93e    ; 0ca34: s_branch 59710
    dd 0xbf870091    ; 0ca38: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003b, 0x005e74ff, 0x7fffffff    ; 0ca3c: v_cndmask_b32_e64 v59, 0x7fffffff, v58, s23
    dd 0x7e7802fa, 0xff01613b    ; 0ca48: v_mov_b32_dpp v60, v59 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0ca50: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2276793b    ; 0ca54: v_min_i32_e32 v59, v59, v60
    dd 0x7e7802fa, 0xff01623b    ; 0ca58: v_mov_b32_dpp v60, v59 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0ca60: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2276793b    ; 0ca64: v_min_i32_e32 v59, v59, v60
    dd 0x7e7802fa, 0xff01643b    ; 0ca68: v_mov_b32_dpp v60, v59 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0ca70: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2276793b    ; 0ca74: v_min_i32_e32 v59, v59, v60
    dd 0x7e7802fa, 0xff01683b    ; 0ca78: v_mov_b32_dpp v60, v59 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf870001    ; 0ca80: s_delay_alu instid0(VALU_DEP_1)
    dd 0x2276793b    ; 0ca84: v_min_i32_e32 v59, v59, v60
    dd 0xbf880f9f    ; 0ca88: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x3c003b36    ; 0ca8c: ds_bpermute_b32 v60, v54, v59
    dd 0xbfc60000    ; 0ca94: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 0ca98: s_wait_alu depctr_vm_vsrc(0)
    dd 0x2276793b    ; 0ca9c: v_min_i32_e32 v59, v59, v60
    dd 0xbf8704a1    ; 0caa0: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x7c94773a    ; 0caa4: v_cmp_eq_u32_e32 vcc_lo, v58, v59
    dd 0x8b026a17    ; 0caa8: s_and_b32 s2, s23, vcc_lo
    dd 0xd501003b, 0x00090280    ; 0caac: v_cndmask_b32_e64 v59, 0, 1, s2
    dd 0xbf8704b1    ; 0cab4: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0x7c9a7680    ; 0cab8: v_cmp_ne_u32_e32 vcc_lo, 0, v59
    dd 0xbf06806a    ; 0cabc: s_cmp_eq_u32 vcc_lo, 0
    dd 0xbe82086a    ; 0cac0: s_ctz_i32_b32 s2, vcc_lo
    dd 0x9809020a    ; 0cac4: s_cselect_b32 s9, s10, s2
    dd 0xbfa0e982    ; 0cac8: s_branch 59778
    dd 0xbf870091    ; 0cacc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003c, 0x003676ff, 0x7fffffff    ; 0cad0: v_cndmask_b32_e64 v60, 0x7fffffff, v59, s13
    dd 0x7e7a02fa, 0xff01613c    ; 0cadc: v_mov_b32_dpp v61, v60 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0cae4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x22787b3c    ; 0cae8: v_min_i32_e32 v60, v60, v61
    dd 0x7e7a02fa, 0xff01623c    ; 0caec: v_mov_b32_dpp v61, v60 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0caf4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x22787b3c    ; 0caf8: v_min_i32_e32 v60, v60, v61
    dd 0x7e7a02fa, 0xff01643c    ; 0cafc: v_mov_b32_dpp v61, v60 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0cb04: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x22787b3c    ; 0cb08: v_min_i32_e32 v60, v60, v61
    dd 0x7e7a02fa, 0xff01683c    ; 0cb0c: v_mov_b32_dpp v61, v60 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf870001    ; 0cb14: s_delay_alu instid0(VALU_DEP_1)
    dd 0x22787b3c    ; 0cb18: v_min_i32_e32 v60, v60, v61
    dd 0xbf880f9f    ; 0cb1c: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x3d003c36    ; 0cb20: ds_bpermute_b32 v61, v54, v60
    dd 0xbfc60000    ; 0cb28: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 0cb2c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x22787b3c    ; 0cb30: v_min_i32_e32 v60, v60, v61
    dd 0xbf8704a1    ; 0cb34: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xd44a000e, 0x0202793b    ; 0cb38: v_cmp_eq_u32_e64 s14, v59, v60
    dd 0x8b0d0e0d    ; 0cb40: s_and_b32 s13, s13, s14
    dd 0xd501003c, 0x00350280    ; 0cb44: v_cndmask_b32_e64 v60, 0, 1, s13
    dd 0xbf8704b1    ; 0cb4c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xd44d000d, 0x02027880    ; 0cb50: v_cmp_ne_u32_e64 s13, 0, v60
    dd 0xbf06800d    ; 0cb58: s_cmp_eq_u32 s13, 0
    dd 0xbe8d080d    ; 0cb5c: s_ctz_i32_b32 s13, s13
    dd 0x98300d0f    ; 0cb60: s_cselect_b32 s48, s15, s13
    dd 0xbfa0ea90    ; 0cb64: s_branch 60048
    dd 0xbf870091    ; 0cb68: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003b, 0x005e50ff, 0x7fffffff    ; 0cb6c: v_cndmask_b32_e64 v59, 0x7fffffff, v40, s23
    dd 0x7e7802fa, 0xff01613b    ; 0cb78: v_mov_b32_dpp v60, v59 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0cb80: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2276793b    ; 0cb84: v_min_i32_e32 v59, v59, v60
    dd 0x7e7802fa, 0xff01623b    ; 0cb88: v_mov_b32_dpp v60, v59 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0cb90: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2276793b    ; 0cb94: v_min_i32_e32 v59, v59, v60
    dd 0x7e7802fa, 0xff01643b    ; 0cb98: v_mov_b32_dpp v60, v59 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0cba0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2276793b    ; 0cba4: v_min_i32_e32 v59, v59, v60
    dd 0x7e7802fa, 0xff01683b    ; 0cba8: v_mov_b32_dpp v60, v59 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf870001    ; 0cbb0: s_delay_alu instid0(VALU_DEP_1)
    dd 0x2276793b    ; 0cbb4: v_min_i32_e32 v59, v59, v60
    dd 0xbf880f9f    ; 0cbb8: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x3c003b36    ; 0cbbc: ds_bpermute_b32 v60, v54, v59
    dd 0xbfc60000    ; 0cbc4: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 0cbc8: s_wait_alu depctr_vm_vsrc(0)
    dd 0x2276793b    ; 0cbcc: v_min_i32_e32 v59, v59, v60
    dd 0xbf8704a1    ; 0cbd0: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x7c947728    ; 0cbd4: v_cmp_eq_u32_e32 vcc_lo, v40, v59
    dd 0x8b026a17    ; 0cbd8: s_and_b32 s2, s23, vcc_lo
    dd 0xd501003b, 0x00090280    ; 0cbdc: v_cndmask_b32_e64 v59, 0, 1, s2
    dd 0xbf8704b1    ; 0cbe4: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0x7c9a7680    ; 0cbe8: v_cmp_ne_u32_e32 vcc_lo, 0, v59
    dd 0xbf06806a    ; 0cbec: s_cmp_eq_u32 vcc_lo, 0
    dd 0xbe82086a    ; 0cbf0: s_ctz_i32_b32 s2, vcc_lo
    dd 0x9809020a    ; 0cbf4: s_cselect_b32 s9, s10, s2
    dd 0xbfa0ead4    ; 0cbf8: s_branch 60116
    dd 0xbf870091    ; 0cbfc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003c, 0x003676ff, 0x7fffffff    ; 0cc00: v_cndmask_b32_e64 v60, 0x7fffffff, v59, s13
    dd 0x7e7a02fa, 0xff01613c    ; 0cc0c: v_mov_b32_dpp v61, v60 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0cc14: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x22787b3c    ; 0cc18: v_min_i32_e32 v60, v60, v61
    dd 0x7e7a02fa, 0xff01623c    ; 0cc1c: v_mov_b32_dpp v61, v60 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0cc24: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x22787b3c    ; 0cc28: v_min_i32_e32 v60, v60, v61
    dd 0x7e7a02fa, 0xff01643c    ; 0cc2c: v_mov_b32_dpp v61, v60 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0cc34: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x22787b3c    ; 0cc38: v_min_i32_e32 v60, v60, v61
    dd 0x7e7a02fa, 0xff01683c    ; 0cc3c: v_mov_b32_dpp v61, v60 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf870001    ; 0cc44: s_delay_alu instid0(VALU_DEP_1)
    dd 0x22787b3c    ; 0cc48: v_min_i32_e32 v60, v60, v61
    dd 0xbf880f9f    ; 0cc4c: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x3d003c36    ; 0cc50: ds_bpermute_b32 v61, v54, v60
    dd 0xbfc60000    ; 0cc58: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 0cc5c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x22787b3c    ; 0cc60: v_min_i32_e32 v60, v60, v61
    dd 0xbf8704a1    ; 0cc64: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xd44a000e, 0x0202793b    ; 0cc68: v_cmp_eq_u32_e64 s14, v59, v60
    dd 0x8b0d0e0d    ; 0cc70: s_and_b32 s13, s13, s14
    dd 0xd501003c, 0x00350280    ; 0cc74: v_cndmask_b32_e64 v60, 0, 1, s13
    dd 0xbf8704b1    ; 0cc7c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xd44d000d, 0x02027880    ; 0cc80: v_cmp_ne_u32_e64 s13, 0, v60
    dd 0xbf06800d    ; 0cc88: s_cmp_eq_u32 s13, 0
    dd 0xbe8d080d    ; 0cc8c: s_ctz_i32_b32 s13, s13
    dd 0x98490d0f    ; 0cc90: s_cselect_b32 s73, s15, s13
    dd 0xbfa0ebe5    ; 0cc94: s_branch 60389
    dd 0xbf870091    ; 0cc98: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003b, 0x005e74ff, 0x7fffffff    ; 0cc9c: v_cndmask_b32_e64 v59, 0x7fffffff, v58, s23
    dd 0x7e7802fa, 0xff01613b    ; 0cca8: v_mov_b32_dpp v60, v59 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0ccb0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2276793b    ; 0ccb4: v_min_i32_e32 v59, v59, v60
    dd 0x7e7802fa, 0xff01623b    ; 0ccb8: v_mov_b32_dpp v60, v59 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0ccc0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2276793b    ; 0ccc4: v_min_i32_e32 v59, v59, v60
    dd 0x7e7802fa, 0xff01643b    ; 0ccc8: v_mov_b32_dpp v60, v59 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0ccd0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2276793b    ; 0ccd4: v_min_i32_e32 v59, v59, v60
    dd 0x7e7802fa, 0xff01683b    ; 0ccd8: v_mov_b32_dpp v60, v59 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf870001    ; 0cce0: s_delay_alu instid0(VALU_DEP_1)
    dd 0x2276793b    ; 0cce4: v_min_i32_e32 v59, v59, v60
    dd 0xbf880f9f    ; 0cce8: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x3c003b36    ; 0ccec: ds_bpermute_b32 v60, v54, v59
    dd 0xbfc60000    ; 0ccf4: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 0ccf8: s_wait_alu depctr_vm_vsrc(0)
    dd 0x2276793b    ; 0ccfc: v_min_i32_e32 v59, v59, v60
    dd 0xbf8704a1    ; 0cd00: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x7c94773a    ; 0cd04: v_cmp_eq_u32_e32 vcc_lo, v58, v59
    dd 0x8b026a17    ; 0cd08: s_and_b32 s2, s23, vcc_lo
    dd 0xd501003b, 0x00090280    ; 0cd0c: v_cndmask_b32_e64 v59, 0, 1, s2
    dd 0xbf8704b1    ; 0cd14: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0x7c9a7680    ; 0cd18: v_cmp_ne_u32_e32 vcc_lo, 0, v59
    dd 0xbf06806a    ; 0cd1c: s_cmp_eq_u32 vcc_lo, 0
    dd 0xbe82086a    ; 0cd20: s_ctz_i32_b32 s2, vcc_lo
    dd 0x9809020a    ; 0cd24: s_cselect_b32 s9, s10, s2
    dd 0xbfa0ec29    ; 0cd28: s_branch 60457
    dd 0xbf870091    ; 0cd2c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010029, 0x000e50ff, 0x7fffffff    ; 0cd30: v_cndmask_b32_e64 v41, 0x7fffffff, v40, s3
    dd 0x7e5402fa, 0xff016129    ; 0cd3c: v_mov_b32_dpp v42, v41 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0cd44: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x22525529    ; 0cd48: v_min_i32_e32 v41, v41, v42
    dd 0x7e5402fa, 0xff016229    ; 0cd4c: v_mov_b32_dpp v42, v41 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0cd54: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x22525529    ; 0cd58: v_min_i32_e32 v41, v41, v42
    dd 0x7e5402fa, 0xff016429    ; 0cd5c: v_mov_b32_dpp v42, v41 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0cd64: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x22525529    ; 0cd68: v_min_i32_e32 v41, v41, v42
    dd 0x7e5402fa, 0xff016829    ; 0cd6c: v_mov_b32_dpp v42, v41 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf870001    ; 0cd74: s_delay_alu instid0(VALU_DEP_1)
    dd 0x22525529    ; 0cd78: v_min_i32_e32 v41, v41, v42
    dd 0xbf880f9f    ; 0cd7c: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x2a002936    ; 0cd80: ds_bpermute_b32 v42, v54, v41
    dd 0xbfc60000    ; 0cd88: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 0cd8c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x22525529    ; 0cd90: v_min_i32_e32 v41, v41, v42
    dd 0xbf8704a1    ; 0cd94: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xd44a0004, 0x02025328    ; 0cd98: v_cmp_eq_u32_e64 s4, v40, v41
    dd 0x8b030403    ; 0cda0: s_and_b32 s3, s3, s4
    dd 0xd5010029, 0x000d0280    ; 0cda4: v_cndmask_b32_e64 v41, 0, 1, s3
    dd 0xbf8704b1    ; 0cdac: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xd44d0003, 0x02025280    ; 0cdb0: v_cmp_ne_u32_e64 s3, 0, v41
    dd 0xbf068003    ; 0cdb8: s_cmp_eq_u32 s3, 0
    dd 0xbe830803    ; 0cdbc: s_ctz_i32_b32 s3, s3
    dd 0x984a0305    ; 0cdc0: s_cselect_b32 s74, s5, s3
    dd 0xbfa0ed37    ; 0cdc4: s_branch 60727
    dd 0xbf870091    ; 0cdc8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501000f, 0x005e1cff, 0x7fffffff    ; 0cdcc: v_cndmask_b32_e64 v15, 0x7fffffff, v14, s23
    dd 0x7e2002fa, 0xff01610f    ; 0cdd8: v_mov_b32_dpp v16, v15 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0cde0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x221e210f    ; 0cde4: v_min_i32_e32 v15, v15, v16
    dd 0x7e2002fa, 0xff01620f    ; 0cde8: v_mov_b32_dpp v16, v15 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0cdf0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x221e210f    ; 0cdf4: v_min_i32_e32 v15, v15, v16
    dd 0x7e2002fa, 0xff01640f    ; 0cdf8: v_mov_b32_dpp v16, v15 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0ce00: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x221e210f    ; 0ce04: v_min_i32_e32 v15, v15, v16
    dd 0x7e2002fa, 0xff01680f    ; 0ce08: v_mov_b32_dpp v16, v15 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf870001    ; 0ce10: s_delay_alu instid0(VALU_DEP_1)
    dd 0x221e210f    ; 0ce14: v_min_i32_e32 v15, v15, v16
    dd 0xbf880f9f    ; 0ce18: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x10000f36    ; 0ce1c: ds_bpermute_b32 v16, v54, v15
    dd 0xbfc60000    ; 0ce24: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 0ce28: s_wait_alu depctr_vm_vsrc(0)
    dd 0x221e210f    ; 0ce2c: v_min_i32_e32 v15, v15, v16
    dd 0xbf8704a1    ; 0ce30: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xd44a0007, 0x02021f0e    ; 0ce34: v_cmp_eq_u32_e64 s7, v14, v15
    dd 0x8b070717    ; 0ce3c: s_and_b32 s7, s23, s7
    dd 0xd501000f, 0x001d0280    ; 0ce40: v_cndmask_b32_e64 v15, 0, 1, s7
    dd 0xbf8704b1    ; 0ce48: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xd44d0007, 0x02021e80    ; 0ce4c: v_cmp_ne_u32_e64 s7, 0, v15
    dd 0xbf068007    ; 0ce54: s_cmp_eq_u32 s7, 0
    dd 0xbe870807    ; 0ce58: s_ctz_i32_b32 s7, s7
    dd 0x98140716    ; 0ce5c: s_cselect_b32 s20, s22, s7
    dd 0xbfa0ed78    ; 0ce60: s_branch 60792
    dd 0xbf880f9f    ; 0ce64: s_wait_alu depctr_va_vdst(0)
    dd 0xee06807c, 0x05080000, 0x00000006    ; 0ce68: global_store_b32 v[6:7], v10, off scope:SCOPE_DEV
    dd 0xbfc50000    ; 0ce74: s_wait_xcnt 0x0
    dd 0xee06807c, 0x01880000, 0x00000004    ; 0ce78: global_store_b32 v[4:5], v3, off scope:SCOPE_DEV
    dd 0xbfc50000    ; 0ce84: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 0ce88: s_wait_alu depctr_vm_vsrc(0)
    dd 0x32060483    ; 0ce8c: v_lshrrev_b32_e32 v3, 3, v2
    dd 0xd5180002, 0x02010302    ; 0ce90: v_lshlrev_b32_e64 v2, v2, 1
    dd 0xbf870092    ; 0ce98: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x36060684    ; 0ce9c: v_and_b32_e32 v3, 4, v3
    dd 0xd60b0003, 0x040d190a    ; 0cea0: v_mad_u32_u24 v3, v10, 12, v3
    dd 0xbf880f9f    ; 0cea8: s_wait_alu depctr_va_vdst(0)
    dd 0xd8286200, 0x00000203    ; 0ceac: ds_or_b32 v3, v2 offset:25088
    dd 0x8c7e067e    ; 0ceb4: s_or_b32 exec_lo, exec_lo, s6
    dd 0x8b020102    ; 0ceb8: s_and_b32 s2, s2, s1
    dd 0xbe810080    ; 0cebc: s_mov_b32 s1, 0
    dd 0xbe862002    ; 0cec0: s_and_saveexec_b32 s6, s2
    dd 0xbf870009    ; 0cec4: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8d02067e    ; 0cec8: s_xor_b32 s2, exec_lo, s6
    dd 0xbfa5004e    ; 0cecc: s_cbranch_execz 78
    dd 0xbf88ff83    ; 0ced0: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd60b0002, 0x04050734    ; 0ced4: v_mad_u32_u24 v2, v52, 3, v1
    dd 0x7e060280    ; 0cedc: v_mov_b32_e32 v3, 0
    dd 0xa006800c    ; 0cee0: s_add_f32 s6, s12, 0
    dd 0x8b01467e    ; 0cee4: s_and_b32 s1, exec_lo, s70
    dd 0xbf870112    ; 0cee8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x30140482    ; 0ceec: v_lshlrev_b32_e32 v10, 2, v2
    dd 0x50080404    ; 0cef0: v_add_nc_u64_e32 v[4:5], s[4:5], v[2:3]
    dd 0xa0041006    ; 0cef4: s_add_f32 s4, s6, s16
    dd 0xbf881f9f    ; 0cef8: s_wait_alu depctr_va_vdst(1)
    dd 0xd8347400, 0x0000080a    ; 0cefc: ds_store_b32 v10, v8 offset:29696
    dd 0xa0030304    ; 0cf04: s_add_f32 s3, s4, s3
    dd 0x3e080882    ; 0cf08: v_lshlrev_b64_e32 v[4:5], 2, v[4:5]
    dd 0xbf87009a    ; 0cf0c: s_delay_alu instid0(SALU_CYCLE_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xa003ff03, 0x1e3ce508    ; 0cf10: s_add_f32 s3, s3, 0x1e3ce508
    dd 0x500c0836    ; 0cf18: v_add_nc_u64_e32 v[6:7], s[54:55], v[4:5]
    dd 0x50080838    ; 0cf1c: v_add_nc_u64_e32 v[4:5], s[56:57], v[4:5]
    dd 0xbf870129    ; 0cf20: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xd6fc7c03, 0x04240603    ; 0cf24: v_div_scale_f32 v3, null, s3, s3, v9
    dd 0xd6fc6a0b, 0x04240709    ; 0cf2c: v_div_scale_f32 v11, vcc_lo, v9, s3, v9
    dd 0x7e1a5503    ; 0cf34: v_rcp_f32_e32 v13, v3
    dd 0x7e000000    ; 0cf38: v_nop
    dd 0xbf870095    ; 0cf3c: s_delay_alu instid0(TRANS32_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd613000e, 0x23ca1b03    ; 0cf40: v_fma_f32 v14, -v3, v13, 1.0
    dd 0x561a1b0e    ; 0cf48: v_fmac_f32_e32 v13, v14, v13
    dd 0xbf870091    ; 0cf4c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x101c1b0b    ; 0cf50: v_mul_f32_e32 v14, v11, v13
    dd 0xd613000f, 0x242e1d03    ; 0cf54: v_fma_f32 v15, -v3, v14, v11
    dd 0xbf870091    ; 0cf5c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x561c1b0f    ; 0cf60: v_fmac_f32_e32 v14, v15, v13
    dd 0xd6130003, 0x242e1d03    ; 0cf64: v_fma_f32 v3, -v3, v14, v11
    dd 0xbf870091    ; 0cf6c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6370003, 0x043a1b03    ; 0cf70: v_div_fmas_f32 v3, v3, v13, v14
    dd 0xd6270003, 0x04240703    ; 0cf78: v_div_fixup_f32 v3, v3, s3, v9
    dd 0xbf870001    ; 0cf80: s_delay_alu instid0(VALU_DEP_1)
    dd 0x10060645    ; 0cf84: v_mul_f32_e32 v3, s69, v3
    dd 0xbeea0001    ; 0cf88: s_mov_b32 vcc_lo, s1
    dd 0xbfa30015    ; 0cf8c: s_cbranch_vccz 21
    dd 0xbe81007e    ; 0cf90: s_mov_b32 s1, exec_lo
    dd 0xbf880f9f    ; 0cf94: s_wait_alu depctr_va_vdst(0)
    dd 0xee06807c, 0x04000000, 0x00000006    ; 0cf98: global_store_b32 v[6:7], v8, off
    dd 0xee06807c, 0x01800000, 0x00000004    ; 0cfa4: global_store_b32 v[4:5], v3, off
    dd 0xbfc50000    ; 0cfb0: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 0cfb4: s_wait_alu depctr_vm_vsrc(0)
    dd 0x380814ff, 0x00011c00    ; 0cfb8: v_or_b32_e32 v4, 0x11c00, v10
    dd 0x4a0a14ff, 0x00011d80    ; 0cfc0: v_add_nc_u32_e32 v5, 0x11d80, v10
    dd 0xbf881f9f    ; 0cfc8: s_wait_alu depctr_va_vdst(1)
    dd 0xd8340000, 0x00000804    ; 0cfcc: ds_store_b32 v4, v8
    dd 0xbf880f9f    ; 0cfd4: s_wait_alu depctr_va_vdst(0)
    dd 0xd8340000, 0x00000305    ; 0cfd8: ds_store_b32 v5, v3
    dd 0xbfa00009    ; 0cfe0: s_branch 9
    dd 0xbe81007e    ; 0cfe4: s_mov_b32 s1, exec_lo
    dd 0xbf880f9f    ; 0cfe8: s_wait_alu depctr_va_vdst(0)
    dd 0xee06807c, 0x04080000, 0x00000006    ; 0cfec: global_store_b32 v[6:7], v8, off scope:SCOPE_DEV
    dd 0xbfc50000    ; 0cff8: s_wait_xcnt 0x0
    dd 0xee06807c, 0x01880000, 0x00000004    ; 0cffc: global_store_b32 v[4:5], v3, off scope:SCOPE_DEV
    dd 0xbfc50000    ; 0d008: s_wait_xcnt 0x0
    dd 0x8c7e027e    ; 0d00c: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbf870009    ; 0d010: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b187e01    ; 0d014: s_and_b32 s24, s1, exec_lo
    dd 0x8c7e0a7e    ; 0d018: s_or_b32 exec_lo, exec_lo, s10
    dd 0xbfa0e3a5    ; 0d01c: s_branch 58277
    dd 0xbf870091    ; 0d020: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010019, 0x001630ff, 0x7fffffff    ; 0d024: v_cndmask_b32_e64 v25, 0x7fffffff, v24, s5
    dd 0x7e3402fa, 0xff016119    ; 0d030: v_mov_b32_dpp v26, v25 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0d038: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x22323519    ; 0d03c: v_min_i32_e32 v25, v25, v26
    dd 0x7e3402fa, 0xff016219    ; 0d040: v_mov_b32_dpp v26, v25 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0d048: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x22323519    ; 0d04c: v_min_i32_e32 v25, v25, v26
    dd 0x7e3402fa, 0xff016419    ; 0d050: v_mov_b32_dpp v26, v25 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0d058: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x22323519    ; 0d05c: v_min_i32_e32 v25, v25, v26
    dd 0x7e3402fa, 0xff016819    ; 0d060: v_mov_b32_dpp v26, v25 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf8700d1    ; 0d068: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_4) | instid1(VALU_DEP_1)
    dd 0x22323519    ; 0d06c: v_min_i32_e32 v25, v25, v26
    dd 0xbf880f9f    ; 0d070: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x1a00190d    ; 0d074: ds_bpermute_b32 v26, v13, v25
    dd 0xbfc60000    ; 0d07c: s_wait_dscnt 0x0
    dd 0x22323519    ; 0d080: v_min_i32_e32 v25, v25, v26
    dd 0xd44a0006, 0x02023318    ; 0d084: v_cmp_eq_u32_e64 s6, v24, v25
    dd 0x8b050605    ; 0d08c: s_and_b32 s5, s5, s6
    dd 0xbf88ff83    ; 0d090: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd5010019, 0x00150280    ; 0d094: v_cndmask_b32_e64 v25, 0, 1, s5
    dd 0xbf8704b1    ; 0d09c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xd44d0005, 0x02023280    ; 0d0a0: v_cmp_ne_u32_e64 s5, 0, v25
    dd 0xbf068005    ; 0d0a8: s_cmp_eq_u32 s5, 0
    dd 0xbe850805    ; 0d0ac: s_ctz_i32_b32 s5, s5
    dd 0x98060507    ; 0d0b0: s_cselect_b32 s6, s7, s5
    dd 0xbfa0f944    ; 0d0b4: s_branch 63812
    dd 0xbf870091    ; 0d0b8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010017, 0x00162cff, 0x7fffffff    ; 0d0bc: v_cndmask_b32_e64 v23, 0x7fffffff, v22, s5
    dd 0x7e3002fa, 0xff016117    ; 0d0c8: v_mov_b32_dpp v24, v23 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0d0d0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x222e3117    ; 0d0d4: v_min_i32_e32 v23, v23, v24
    dd 0x7e3002fa, 0xff016217    ; 0d0d8: v_mov_b32_dpp v24, v23 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0d0e0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x222e3117    ; 0d0e4: v_min_i32_e32 v23, v23, v24
    dd 0x7e3002fa, 0xff016417    ; 0d0e8: v_mov_b32_dpp v24, v23 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0d0f0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x222e3117    ; 0d0f4: v_min_i32_e32 v23, v23, v24
    dd 0x7e3002fa, 0xff016817    ; 0d0f8: v_mov_b32_dpp v24, v23 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf8700d1    ; 0d100: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_4) | instid1(VALU_DEP_1)
    dd 0x222e3117    ; 0d104: v_min_i32_e32 v23, v23, v24
    dd 0xbf880f9f    ; 0d108: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x1800170d    ; 0d10c: ds_bpermute_b32 v24, v13, v23
    dd 0xbfc60000    ; 0d114: s_wait_dscnt 0x0
    dd 0x222e3117    ; 0d118: v_min_i32_e32 v23, v23, v24
    dd 0xd44a0006, 0x02022f16    ; 0d11c: v_cmp_eq_u32_e64 s6, v22, v23
    dd 0x8b050605    ; 0d124: s_and_b32 s5, s5, s6
    dd 0xbf88ff83    ; 0d128: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd5010017, 0x00150280    ; 0d12c: v_cndmask_b32_e64 v23, 0, 1, s5
    dd 0xbf8704b1    ; 0d134: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xd44d0005, 0x02022e80    ; 0d138: v_cmp_ne_u32_e64 s5, 0, v23
    dd 0xbf068005    ; 0d140: s_cmp_eq_u32 s5, 0
    dd 0xbe850805    ; 0d144: s_ctz_i32_b32 s5, s5
    dd 0x98060507    ; 0d148: s_cselect_b32 s6, s7, s5
    dd 0xbfa0f962    ; 0d14c: s_branch 63842
    dd 0xbf870091    ; 0d150: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010019, 0x001630ff, 0x7fffffff    ; 0d154: v_cndmask_b32_e64 v25, 0x7fffffff, v24, s5
    dd 0x7e3402fa, 0xff016119    ; 0d160: v_mov_b32_dpp v26, v25 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0d168: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x22323519    ; 0d16c: v_min_i32_e32 v25, v25, v26
    dd 0x7e3402fa, 0xff016219    ; 0d170: v_mov_b32_dpp v26, v25 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0d178: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x22323519    ; 0d17c: v_min_i32_e32 v25, v25, v26
    dd 0x7e3402fa, 0xff016419    ; 0d180: v_mov_b32_dpp v26, v25 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0d188: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x22323519    ; 0d18c: v_min_i32_e32 v25, v25, v26
    dd 0x7e3402fa, 0xff016819    ; 0d190: v_mov_b32_dpp v26, v25 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf8700d1    ; 0d198: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_4) | instid1(VALU_DEP_1)
    dd 0x22323519    ; 0d19c: v_min_i32_e32 v25, v25, v26
    dd 0xbf880f9f    ; 0d1a0: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x1a00190d    ; 0d1a4: ds_bpermute_b32 v26, v13, v25
    dd 0xbfc60000    ; 0d1ac: s_wait_dscnt 0x0
    dd 0x22323519    ; 0d1b0: v_min_i32_e32 v25, v25, v26
    dd 0xd44a0006, 0x02023318    ; 0d1b4: v_cmp_eq_u32_e64 s6, v24, v25
    dd 0x8b050605    ; 0d1bc: s_and_b32 s5, s5, s6
    dd 0xbf88ff83    ; 0d1c0: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd5010019, 0x00150280    ; 0d1c4: v_cndmask_b32_e64 v25, 0, 1, s5
    dd 0xbf8704b1    ; 0d1cc: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xd44d0005, 0x02023280    ; 0d1d0: v_cmp_ne_u32_e64 s5, 0, v25
    dd 0xbf068005    ; 0d1d8: s_cmp_eq_u32 s5, 0
    dd 0xbe850805    ; 0d1dc: s_ctz_i32_b32 s5, s5
    dd 0x98060507    ; 0d1e0: s_cselect_b32 s6, s7, s5
    dd 0xbfa0f9ac    ; 0d1e4: s_branch 63916
    dd 0xbf870091    ; 0d1e8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010017, 0x00162cff, 0x7fffffff    ; 0d1ec: v_cndmask_b32_e64 v23, 0x7fffffff, v22, s5
    dd 0x7e3002fa, 0xff016117    ; 0d1f8: v_mov_b32_dpp v24, v23 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0d200: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x222e3117    ; 0d204: v_min_i32_e32 v23, v23, v24
    dd 0x7e3002fa, 0xff016217    ; 0d208: v_mov_b32_dpp v24, v23 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0d210: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x222e3117    ; 0d214: v_min_i32_e32 v23, v23, v24
    dd 0x7e3002fa, 0xff016417    ; 0d218: v_mov_b32_dpp v24, v23 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0d220: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x222e3117    ; 0d224: v_min_i32_e32 v23, v23, v24
    dd 0x7e3002fa, 0xff016817    ; 0d228: v_mov_b32_dpp v24, v23 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf8700d1    ; 0d230: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_4) | instid1(VALU_DEP_1)
    dd 0x222e3117    ; 0d234: v_min_i32_e32 v23, v23, v24
    dd 0xbf880f9f    ; 0d238: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x1800170d    ; 0d23c: ds_bpermute_b32 v24, v13, v23
    dd 0xbfc60000    ; 0d244: s_wait_dscnt 0x0
    dd 0x222e3117    ; 0d248: v_min_i32_e32 v23, v23, v24
    dd 0xd44a0006, 0x02022f16    ; 0d24c: v_cmp_eq_u32_e64 s6, v22, v23
    dd 0x8b050605    ; 0d254: s_and_b32 s5, s5, s6
    dd 0xbf88ff83    ; 0d258: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd5010017, 0x00150280    ; 0d25c: v_cndmask_b32_e64 v23, 0, 1, s5
    dd 0xbf8704b1    ; 0d264: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xd44d0005, 0x02022e80    ; 0d268: v_cmp_ne_u32_e64 s5, 0, v23
    dd 0xbf068005    ; 0d270: s_cmp_eq_u32 s5, 0
    dd 0xbe850805    ; 0d274: s_ctz_i32_b32 s5, s5
    dd 0x98060507    ; 0d278: s_cselect_b32 s6, s7, s5
    dd 0xbfa0f9c9    ; 0d27c: s_branch 63945
    dd 0xbf870091    ; 0d280: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501000b, 0x001214ff, 0x7fffffff    ; 0d284: v_cndmask_b32_e64 v11, 0x7fffffff, v10, s4
    dd 0x7e2602fa, 0xff01610b    ; 0d290: v_mov_b32_dpp v19, v11 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0d298: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2216270b    ; 0d29c: v_min_i32_e32 v11, v11, v19
    dd 0x7e2602fa, 0xff01620b    ; 0d2a0: v_mov_b32_dpp v19, v11 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0d2a8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2216270b    ; 0d2ac: v_min_i32_e32 v11, v11, v19
    dd 0x7e2602fa, 0xff01640b    ; 0d2b0: v_mov_b32_dpp v19, v11 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0d2b8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2216270b    ; 0d2bc: v_min_i32_e32 v11, v11, v19
    dd 0x7e2602fa, 0xff01680b    ; 0d2c0: v_mov_b32_dpp v19, v11 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf8700d1    ; 0d2c8: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_4) | instid1(VALU_DEP_1)
    dd 0x2216270b    ; 0d2cc: v_min_i32_e32 v11, v11, v19
    dd 0xbf880f9f    ; 0d2d0: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x13000b0d    ; 0d2d4: ds_bpermute_b32 v19, v13, v11
    dd 0xbfc60000    ; 0d2dc: s_wait_dscnt 0x0
    dd 0x2216270b    ; 0d2e0: v_min_i32_e32 v11, v11, v19
    dd 0xd44a0006, 0x0202170a    ; 0d2e4: v_cmp_eq_u32_e64 s6, v10, v11
    dd 0x8b040604    ; 0d2ec: s_and_b32 s4, s4, s6
    dd 0xbf88ff83    ; 0d2f0: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd501000b, 0x00110280    ; 0d2f4: v_cndmask_b32_e64 v11, 0, 1, s4
    dd 0xbf8704b1    ; 0d2fc: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xd44d0004, 0x02021680    ; 0d300: v_cmp_ne_u32_e64 s4, 0, v11
    dd 0xbf068004    ; 0d308: s_cmp_eq_u32 s4, 0
    dd 0xbe840804    ; 0d30c: s_ctz_i32_b32 s4, s4
    dd 0x98080407    ; 0d310: s_cselect_b32 s8, s7, s4
    dd 0xbfa0fa12    ; 0d314: s_branch 64018
    dd 0xbf870091    ; 0d318: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010007, 0x001e0cff, 0x7fffffff    ; 0d31c: v_cndmask_b32_e64 v7, 0x7fffffff, v6, s7
    dd 0x7e1002fa, 0xff016107    ; 0d328: v_mov_b32_dpp v8, v7 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0d330: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x220e1107    ; 0d334: v_min_i32_e32 v7, v7, v8
    dd 0x7e1002fa, 0xff016207    ; 0d338: v_mov_b32_dpp v8, v7 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0d340: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x220e1107    ; 0d344: v_min_i32_e32 v7, v7, v8
    dd 0x7e1002fa, 0xff016407    ; 0d348: v_mov_b32_dpp v8, v7 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0d350: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x220e1107    ; 0d354: v_min_i32_e32 v7, v7, v8
    dd 0x7e1002fa, 0xff016807    ; 0d358: v_mov_b32_dpp v8, v7 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf8700d1    ; 0d360: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_4) | instid1(VALU_DEP_1)
    dd 0x220e1107    ; 0d364: v_min_i32_e32 v7, v7, v8
    dd 0xbf880f9f    ; 0d368: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x0800070d    ; 0d36c: ds_bpermute_b32 v8, v13, v7
    dd 0xbfc60000    ; 0d374: s_wait_dscnt 0x0
    dd 0x220e1107    ; 0d378: v_min_i32_e32 v7, v7, v8
    dd 0xd44a0002, 0x02020f06    ; 0d37c: v_cmp_eq_u32_e64 s2, v6, v7
    dd 0x8b020207    ; 0d384: s_and_b32 s2, s7, s2
    dd 0xbf88ff83    ; 0d388: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd5010007, 0x00090280    ; 0d38c: v_cndmask_b32_e64 v7, 0, 1, s2
    dd 0xbf8704b1    ; 0d394: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xd44d0002, 0x02020e80    ; 0d398: v_cmp_ne_u32_e64 s2, 0, v7
    dd 0xbf068002    ; 0d3a0: s_cmp_eq_u32 s2, 0
    dd 0xbe820802    ; 0d3a4: s_ctz_i32_b32 s2, s2
    dd 0x98150205    ; 0d3a8: s_cselect_b32 s21, s5, s2
    dd 0xbfa0fa15    ; 0d3ac: s_branch 64021
