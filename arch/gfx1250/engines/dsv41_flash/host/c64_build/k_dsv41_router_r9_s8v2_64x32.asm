; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT
; BF16 router, 64 x 32 tile, cluster of eight.
; LDS 130560 B, kernarg 96 B, code 15024 B.
bits 64

    db 0x00, 0xfe, 0x01, 0x00, 0x00, 0x00, 0x00, 0x00, 0x60, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00
    db 0x00, 0x01, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00
    db 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x60, 0x07, 0x00, 0x00
    db 0x0c, 0x00, 0x0f, 0xc0, 0x84, 0x00, 0x00, 0x00, 0x08, 0x04, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00
    times (256 - 64) db 0

    dd 0xb9800641, 0x00000001    ; 00000: s_setreg_imm32_b32 hwreg(HW_REG_WAVE_MODE, 25, 1), 1
    dd 0xbec00180    ; 00008: s_mov_b64 s[64:65], 0
    dd 0x7e000000    ; 0000c: v_nop
    dd 0xee174040, 0x00040000, 0x00000000    ; 00010: global_prefetch_b8 v0, s[64:65] scope:SCOPE_SE
    dd 0xb980081a, 0x00000002    ; 0001c: s_setreg_imm32_b32 hwreg(HW_REG_WAVE_SCHED_MODE, 0, 2), 2
    dd 0xf4103200, 0xf8000040    ; 00024: s_load_b64 s[72:73], s[0:1], 0x40 nv
    dd 0x8b028f72    ; 0002c: s_and_b32 s2, ttmp6, 15
    dd 0xf4104d00, 0xf8000048    ; 00030: s_load_b128 s[52:55], s[0:1], 0x48 nv
    dd 0x9323ff72, 0x0004000c    ; 00038: s_bfe_u32 s35, ttmp6, 0x4000c
    dd 0xb883199c    ; 00040: s_getreg_b32 s3, hwreg(HW_REG_IB_STS2, 6, 4)
    dd 0x81048123    ; 00044: s_add_co_i32 s4, s35, 1
    dd 0xbf88ff83    ; 00048: s_wait_alu depctr_vm_vsrc(0)
    dd 0x96040475    ; 0004c: s_mul_i32 s4, ttmp9, s4
    dd 0xbf8704d9    ; 00050: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_4) | instid1(SALU_CYCLE_1)
    dd 0x81020402    ; 00054: s_add_co_i32 s2, s2, s4
    dd 0xbf068003    ; 00058: s_cmp_eq_u32 s3, 0
    dd 0x984c0275    ; 0005c: s_cselect_b32 s76, ttmp9, s2
    dd 0xbfc70000    ; 00060: s_wait_kmcnt 0x0
    dd 0x8102ff34, 0xffffff7f    ; 00064: s_add_co_i32 s2, s52, 0xffffff7f
    dd 0xbf0aff02, 0xffffff80    ; 0006c: s_cmp_lt_u32 s2, 0xffffff80
    dd 0x980280c1    ; 00074: s_cselect_b32 s2, -1, 0
    dd 0xbf07ff35, 0x00000180    ; 00078: s_cmp_lg_u32 s53, 0x180
    dd 0x980380c1    ; 00080: s_cselect_b32 s3, -1, 0
    dd 0xbf078636    ; 00084: s_cmp_lg_u32 s54, 6
    dd 0x980480c1    ; 00088: s_cselect_b32 s4, -1, 0
    dd 0xbf870499    ; 0008c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8c030403    ; 00090: s_or_b32 s3, s3, s4
    dd 0x8c020203    ; 00094: s_or_b32 s2, s3, s2
    dd 0xbf048137    ; 00098: s_cmp_lt_i32 s55, 1
    dd 0x980380c1    ; 0009c: s_cselect_b32 s3, -1, 0
    dd 0xbf870499    ; 000a0: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8c020302    ; 000a4: s_or_b32 s2, s2, s3
    dd 0x8b027e02    ; 000a8: s_and_b32 s2, s2, exec_lo
    dd 0xbfa20e0c    ; 000ac: s_cbranch_scc1 3596
    dd 0x8102bf34    ; 000b0: s_add_co_i32 s2, s52, 63
    dd 0xbf870499    ; 000b4: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x85218602    ; 000b8: s_lshr_b32 s33, s2, 6
    dd 0xb8210060    ; 000bc: s_mulk_i32 s33, 0x60
    dd 0xbf870009    ; 000c0: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbf09214c    ; 000c4: s_cmp_ge_u32 s76, s33
    dd 0xbfa2041c    ; 000c8: s_cbranch_scc1 1052
    dd 0xb8cf199c    ; 000cc: s_getreg_b32 s79, hwreg(HW_REG_IB_STS2, 6, 4)
    dd 0x854d834c    ; 000d0: s_lshr_b32 s77, s76, 3
    dd 0x8b35874c    ; 000d4: s_and_b32 s53, s76, 7
    dd 0xbe8b0080    ; 000d8: s_mov_b32 s11, 0
    dd 0xbe880088    ; 000dc: s_mov_b32 s8, 8
    dd 0xbe940081    ; 000e0: s_mov_b32 s20, 1
    dd 0xb0092800    ; 000e4: s_movk_i32 s9, 0x2800
    dd 0xbe8500ff, 0x01000000    ; 000e8: s_mov_b32 s5, 0x1000000
    dd 0xbe8400ff, 0x07500000    ; 000f0: s_mov_b32 s4, 0x7500000
    dd 0xbe900084    ; 000f8: s_mov_b32 s16, 4
    dd 0xbe8e00ff, 0x00040000    ; 000fc: s_mov_b32 s14, 0x40000
    dd 0xbf08ff4c, 0x0000005f    ; 00104: s_cmp_gt_u32 s76, 0x5f
    dd 0xf4103280, 0xf8000058    ; 0010c: s_load_b64 s[74:75], s[0:1], 0x58 nv
    dd 0x980280cc    ; 00114: s_cselect_b32 s2, -12, 0
    dd 0x982280c0    ; 00118: s_cselect_b32 s34, 64, 0
    dd 0x81024d02    ; 0011c: s_add_co_i32 s2, s2, s77
    dd 0x81832234    ; 00120: s_sub_co_i32 s3, s52, s34
    dd 0x844e8502    ; 00124: s_lshl_b32 s78, s2, 5
    dd 0x8950c003    ; 00128: s_min_i32 s80, s3, 64
    dd 0xbe83000b    ; 0012c: s_mov_b32 s3, s11
    dd 0xf4108900, 0xf8000000    ; 00130: s_load_b512 s[36:51], s[0:1], 0x0 nv
    dd 0xbe870005    ; 00138: s_mov_b32 s7, s5
    dd 0xbfc50000    ; 0013c: s_wait_xcnt 0x0
    dd 0xbe800014    ; 00140: s_mov_b32 s0, s20
    dd 0xbe8c0004    ; 00144: s_mov_b32 s12, s4
    dd 0xbe8d0005    ; 00148: s_mov_b32 s13, s5
    dd 0xbe8f0005    ; 0014c: s_mov_b32 s15, s5
    dd 0xbe910009    ; 00150: s_mov_b32 s17, s9
    dd 0xbe93000b    ; 00154: s_mov_b32 s19, s11
    dd 0xbe980014    ; 00158: s_mov_b32 s24, s20
    dd 0xbe9c0014    ; 0015c: s_mov_b32 s28, s20
    dd 0xbeb80014    ; 00160: s_mov_b32 s56, s20
    dd 0xbebc0014    ; 00164: s_mov_b32 s60, s20
    dd 0x7e040500    ; 00168: v_readfirstlane_b32 s2, v0
    dd 0xbec00014    ; 0016c: s_mov_b32 s64, s20
    dd 0x361a009f    ; 00170: v_and_b32_e32 v13, 31, v0
    dd 0xbec40014    ; 00174: s_mov_b32 s68, s20
    dd 0x7e160280    ; 00178: v_mov_b32_e32 v11, 0
    dd 0x85368502    ; 0017c: s_lshr_b32 s54, s2, 5
    dd 0x36020090    ; 00180: v_and_b32_e32 v1, 16, v0
    dd 0x84018336    ; 00184: s_lshl_b32 s1, s54, 3
    dd 0x9615ff36, 0x00000880    ; 00188: s_mul_i32 s21, s54, 0x880
    dd 0x9652ff36, 0x00000440    ; 00190: s_mul_i32 s82, s54, 0x440
    dd 0xbf045001    ; 00198: s_cmp_lt_i32 s1, s80
    dd 0x3622008f    ; 0019c: v_and_b32_e32 v17, 15, v0
    dd 0x98068001    ; 001a0: s_cselect_b32 s6, s1, 0
    dd 0x84128236    ; 001a4: s_lshl_b32 s18, s54, 2
    dd 0x8101ff52, 0x00015400    ; 001a8: s_add_co_i32 s1, s82, 0x15400
    dd 0x8119ff15, 0x00004400    ; 001b0: s_add_co_i32 s25, s21, 0x4400
    dd 0x811dff52, 0x00017600    ; 001b8: s_add_co_i32 s29, s82, 0x17600
    dd 0x8139ff15, 0x00008800    ; 001c0: s_add_co_i32 s57, s21, 0x8800
    dd 0x813dff52, 0x00019800    ; 001c8: s_add_co_i32 s61, s82, 0x19800
    dd 0x8141ff15, 0x0000cc00    ; 001d0: s_add_co_i32 s65, s21, 0xcc00
    dd 0x8145ff52, 0x0001ba00    ; 001d8: s_add_co_i32 s69, s82, 0x1ba00
    dd 0x85538602    ; 001e0: s_lshr_b32 s83, s2, 6
    dd 0x9351ff02, 0x00010005    ; 001e4: s_bfe_u32 s81, s2, 0x10005
    dd 0x81960650    ; 001ec: s_sub_co_i32 s22, s80, s6
    dd 0x8c0a2206    ; 001f0: s_or_b32 s10, s6, s34
    dd 0x8c024e12    ; 001f4: s_or_b32 s2, s18, s78
    dd 0x9654ff53, 0x00001100    ; 001f8: s_mul_i32 s84, s83, 0x1100
    dd 0x9606ff51, 0x00001100    ; 00200: s_mul_i32 s6, s81, 0x1100
    dd 0x89128816    ; 00208: s_min_i32 s18, s22, 8
    dd 0xaa96ff0a, 0x00002800    ; 0020c: s_mul_u64 s[22:23], s[10:11], 0x2800
    dd 0x960aff35, 0x00000500    ; 00214: s_mul_i32 s10, s53, 0x500
    dd 0xaa82ff02, 0x00002800    ; 0021c: s_mul_u64 s[2:3], s[2:3], 0x2800
    dd 0x8155ff06, 0x00015400    ; 00224: s_add_co_i32 s85, s6, 0x15400
    dd 0x84069012    ; 0022c: s_lshl_b32 s6, s18, 16
    dd 0xbfc70000    ; 00230: s_wait_kmcnt 0x0
    dd 0xa9961624    ; 00234: s_add_nc_u64 s[22:23], s[36:37], s[22:23]
    dd 0x160422ff, 0x00000110    ; 00238: v_mul_u32_u24_e32 v2, 0x110, v17
    dd 0xa9820226    ; 00240: s_add_nc_u64 s[2:3], s[38:39], s[2:3]
    dd 0xa9a40a16    ; 00244: s_add_nc_u64 s[36:37], s[22:23], s[10:11]
    dd 0xa9a60a02    ; 00248: s_add_nc_u64 s[38:39], s[2:3], s[10:11]
    dd 0xbe8a00ff, 0x00010000    ; 0024c: s_mov_b32 s10, 0x10000
    dd 0x8b02ff25, 0x01ffffff    ; 00254: s_and_b32 s2, s37, 0x1ffffff
    dd 0x8b03ff27, 0x01ffffff    ; 0025c: s_and_b32 s3, s39, 0x1ffffff
    dd 0xa99aff24, 0x00000100    ; 00264: s_add_nc_u64 s[26:27], s[36:37], 0x100
    dd 0xa99eff26, 0x00000100    ; 0026c: s_add_nc_u64 s[30:31], s[38:39], 0x100
    dd 0xa9baff24, 0x00000200    ; 00274: s_add_nc_u64 s[58:59], s[36:37], 0x200
    dd 0xa9beff26, 0x00000200    ; 0027c: s_add_nc_u64 s[62:63], s[38:39], 0x200
    dd 0xa9c2ff24, 0x00000300    ; 00284: s_add_nc_u64 s[66:67], s[36:37], 0x300
    dd 0xa9c6ff26, 0x00000300    ; 0028c: s_add_nc_u64 s[70:71], s[38:39], 0x300
    dd 0x8c17ff02, 0x80000000    ; 00294: s_or_b32 s23, s2, 0x80000000
    dd 0xbe83129f    ; 0029c: s_bitset1_b32 s3, 31
    dd 0x8b02ff1b, 0x01ffffff    ; 002a0: s_and_b32 s2, s27, 0x1ffffff
    dd 0x8b12ff1f, 0x01ffffff    ; 002a8: s_and_b32 s18, s31, 0x1ffffff
    dd 0x8b16ff3b, 0x01ffffff    ; 002b0: s_and_b32 s22, s59, 0x1ffffff
    dd 0x8b3fff3f, 0x01ffffff    ; 002b8: s_and_b32 s63, s63, 0x1ffffff
    dd 0x8b43ff43, 0x01ffffff    ; 002c0: s_and_b32 s67, s67, 0x1ffffff
    dd 0x8b47ff47, 0x01ffffff    ; 002c8: s_and_b32 s71, s71, 0x1ffffff
    dd 0x8c1bff02, 0x80000000    ; 002d0: s_or_b32 s27, s2, 0x80000000
    dd 0x8c1fff12, 0x80000000    ; 002d8: s_or_b32 s31, s18, 0x80000000
    dd 0x8c3bff16, 0x80000000    ; 002e0: s_or_b32 s59, s22, 0x80000000
    dd 0xbebf129f    ; 002e8: s_bitset1_b32 s63, 31
    dd 0xbec3129f    ; 002ec: s_bitset1_b32 s67, 31
    dd 0xbec7129f    ; 002f0: s_bitset1_b32 s71, 31
    dd 0xbe960024    ; 002f4: s_mov_b32 s22, s36
    dd 0xbe820026    ; 002f8: s_mov_b32 s2, s38
    dd 0xbe92000a    ; 002fc: s_mov_b32 s18, s10
    dd 0x30060281    ; 00300: v_lshlrev_b32_e32 v3, 1, v1
    dd 0x38141a4e    ; 00304: v_or_b32_e32 v10, s78, v13
    dd 0xbf870002    ; 00308: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd655000c, 0x040e0454    ; 0030c: v_add3_u32 v12, s84, v2, v3
    dd 0xbf881f9f    ; 00314: s_wait_alu depctr_va_vdst(1)
    dd 0xee050028, 0x00010001, 0x0000000a    ; 00318: global_load_b32 v1, v10, s[40:41] scale_offset
    dd 0xd0710001, 0x7c000000, 0x7c7c0414    ; 00324: tensor_load_to_lds s[20:23], s[4:11]
    dd 0x7e000000    ; 00330: v_nop
    dd 0xbfcb000a    ; 00334: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c100000, 0x7c7c0c00    ; 00338: tensor_load_to_lds s[0:3], s[12:19] th:TH_LOAD_NT
    dd 0x7e000000    ; 00344: v_nop
    dd 0xbfcb000a    ; 00348: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x7c7c0418    ; 0034c: tensor_load_to_lds s[24:27], s[4:11]
    dd 0x7e000000    ; 00358: v_nop
    dd 0xbfcb000a    ; 0035c: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c100000, 0x7c7c0c1c    ; 00360: tensor_load_to_lds s[28:31], s[12:19] th:TH_LOAD_NT
    dd 0x7e000000    ; 0036c: v_nop
    dd 0xbfcb000a    ; 00370: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x7c7c0438    ; 00374: tensor_load_to_lds s[56:59], s[4:11]
    dd 0x7e000000    ; 00380: v_nop
    dd 0xbfcb000a    ; 00384: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c100000, 0x7c7c0c3c    ; 00388: tensor_load_to_lds s[60:63], s[12:19] th:TH_LOAD_NT
    dd 0x7e000000    ; 00394: v_nop
    dd 0xbfcb000a    ; 00398: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x7c7c0440    ; 0039c: tensor_load_to_lds s[64:67], s[4:11]
    dd 0x7e000000    ; 003a8: v_nop
    dd 0xbfcb000a    ; 003ac: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c100000, 0x7c7c0c44    ; 003b0: tensor_load_to_lds s[68:71], s[12:19] th:TH_LOAD_NT
    dd 0x7e000000    ; 003bc: v_nop
    dd 0x8115ff15, 0x00011000    ; 003c0: s_add_co_i32 s21, s21, 0x11000
    dd 0xa996ff24, 0x00000400    ; 003c8: s_add_nc_u64 s[22:23], s[36:37], 0x400
    dd 0xd655000e, 0x040e0455    ; 003d0: v_add3_u32 v14, s85, v2, v3
    dd 0x8b00ff17, 0x01ffffff    ; 003d8: s_and_b32 s0, s23, 0x1ffffff
    dd 0xbf8704d9    ; 003e0: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_4) | instid1(SALU_CYCLE_1)
    dd 0x8c17ff00, 0x80000000    ; 003e4: s_or_b32 s23, s0, 0x80000000
    dd 0xbfcb000a    ; 003ec: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x7c7c0414    ; 003f0: tensor_load_to_lds s[20:23], s[4:11]
    dd 0x7e000000    ; 003fc: v_nop
    dd 0x8115ff52, 0x0001dc00    ; 00400: s_add_co_i32 s21, s82, 0x1dc00
    dd 0xa996ff26, 0x00000400    ; 00408: s_add_nc_u64 s[22:23], s[38:39], 0x400
    dd 0x8b00ff17, 0x01ffffff    ; 00410: s_and_b32 s0, s23, 0x1ffffff
    dd 0xbf870009    ; 00418: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8c17ff00, 0x80000000    ; 0041c: s_or_b32 s23, s0, 0x80000000
    dd 0xbfcb000a    ; 00424: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c100000, 0x7c7c0c14    ; 00428: tensor_load_to_lds s[20:23], s[12:19] th:TH_LOAD_NT
    dd 0x7e000000    ; 00434: v_nop
    dd 0xbfcb0008    ; 00438: s_wait_tensorcnt 0x8
    dd 0xbfc60000    ; 0043c: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 00440: s_barrier_signal -1
    dd 0xbf94ffff    ; 00444: s_barrier_wait 0xffff
    dd 0xbf880f9f    ; 00448: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc0010, 0x1600000e    ; 0044c: ds_load_b128 v[22:25], v14 offset:16
    dd 0xdbfc0000, 0x1a00000c    ; 00454: ds_load_b128 v[26:29], v12
    dd 0xdbfc0010, 0x1e00000c    ; 0045c: ds_load_b128 v[30:33], v12 offset:16
    dd 0xdbfc0000, 0x1200000e    ; 00464: ds_load_b128 v[18:21], v14
    dd 0xdbfc0040, 0x2200000e    ; 0046c: ds_load_b128 v[34:37], v14 offset:64
    dd 0xdbfc0050, 0x2600000e    ; 00474: ds_load_b128 v[38:41], v14 offset:80
    dd 0xdbfc0050, 0x2e00000c    ; 0047c: ds_load_b128 v[46:49], v12 offset:80
    dd 0xdbfc0040, 0x2a00000c    ; 00484: ds_load_b128 v[42:45], v12 offset:64
    dd 0xdbfc0090, 0x3600000c    ; 0048c: ds_load_b128 v[54:57], v12 offset:144
    dd 0xdbfc0080, 0x3200000c    ; 00494: ds_load_b128 v[50:53], v12 offset:128
    dd 0xdbfc0090, 0x3e00000e    ; 0049c: ds_load_b128 v[62:65], v14 offset:144
    dd 0xdbfc0080, 0x3a00000e    ; 004a4: ds_load_b128 v[58:61], v14 offset:128
    dd 0xdbfc00d0, 0x4600000c    ; 004ac: ds_load_b128 v[70:73], v12 offset:208
    dd 0xdbfc00c0, 0x4200000c    ; 004b4: ds_load_b128 v[66:69], v12 offset:192
    dd 0xdbfc00d0, 0x4e00000e    ; 004bc: ds_load_b128 v[78:81], v14 offset:208
    dd 0xdbfc00c0, 0x4a00000e    ; 004c4: ds_load_b128 v[74:77], v14 offset:192
    dd 0xbfc6000c    ; 004cc: s_wait_dscnt 0xc
    dd 0xcc620002, 0x1a023512    ; 004d0: v_wmma_f32_16x16x32_bf16 v[2:9], v[18:25], v[26:33], 0
    dd 0xbfc60008    ; 004d8: s_wait_dscnt 0x8
    dd 0xbf8702a5    ; 004dc: s_delay_alu instid0(TRANS32_DEP_1) | instskip(SKIP_1) | instid1(TRANS32_DEP_1)
    dd 0xcc620002, 0x1c0a5522    ; 004e0: v_wmma_f32_16x16x32_bf16 v[2:9], v[34:41], v[42:49], v[2:9]
    dd 0xbfc60004    ; 004e8: s_wait_dscnt 0x4
    dd 0xcc620002, 0x1c0a653a    ; 004ec: v_wmma_f32_16x16x32_bf16 v[2:9], v[58:65], v[50:57], v[2:9]
    dd 0xbfc60000    ; 004f4: s_wait_dscnt 0x0
    dd 0xbf870005    ; 004f8: s_delay_alu instid0(TRANS32_DEP_1)
    dd 0xcc620002, 0x1c0a854a    ; 004fc: v_wmma_f32_16x16x32_bf16 v[2:9], v[74:81], v[66:73], v[2:9]
    dd 0xbfcb0006    ; 00504: s_wait_tensorcnt 0x6
    dd 0xbfc60000    ; 00508: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 0050c: s_barrier_signal -1
    dd 0xbf94ffff    ; 00510: s_barrier_wait 0xffff
    dd 0xdbfc2210, 0x5600000e    ; 00514: ds_load_b128 v[86:89], v14 offset:8720
    dd 0xbf883f9f    ; 0051c: s_wait_alu depctr_va_vdst(3)
    dd 0xdbfc4400, 0x1200000c    ; 00520: ds_load_b128 v[18:21], v12 offset:17408
    dd 0xdbfc4410, 0x1600000c    ; 00528: ds_load_b128 v[22:25], v12 offset:17424
    dd 0xdbfc2200, 0x5200000e    ; 00530: ds_load_b128 v[82:85], v14 offset:8704
    dd 0xdbfc2240, 0x1a00000e    ; 00538: ds_load_b128 v[26:29], v14 offset:8768
    dd 0xdbfc2250, 0x1e00000e    ; 00540: ds_load_b128 v[30:33], v14 offset:8784
    dd 0xbf882f9f    ; 00548: s_wait_alu depctr_va_vdst(2)
    dd 0xdbfc4450, 0x2600000c    ; 0054c: ds_load_b128 v[38:41], v12 offset:17488
    dd 0xdbfc4440, 0x2200000c    ; 00554: ds_load_b128 v[34:37], v12 offset:17472
    dd 0xdbfc4490, 0x2e00000c    ; 0055c: ds_load_b128 v[46:49], v12 offset:17552
    dd 0xdbfc4480, 0x2a00000c    ; 00564: ds_load_b128 v[42:45], v12 offset:17536
    dd 0xbf881f9f    ; 0056c: s_wait_alu depctr_va_vdst(1)
    dd 0xdbfc2290, 0x3600000e    ; 00570: ds_load_b128 v[54:57], v14 offset:8848
    dd 0xdbfc2280, 0x3200000e    ; 00578: ds_load_b128 v[50:53], v14 offset:8832
    dd 0xdbfc44d0, 0x3e00000c    ; 00580: ds_load_b128 v[62:65], v12 offset:17616
    dd 0xdbfc44c0, 0x3a00000c    ; 00588: ds_load_b128 v[58:61], v12 offset:17600
    dd 0xbf880f9f    ; 00590: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc22d0, 0x4600000e    ; 00594: ds_load_b128 v[70:73], v14 offset:8912
    dd 0xdbfc22c0, 0x4200000e    ; 0059c: ds_load_b128 v[66:69], v14 offset:8896
    dd 0xbfc6000c    ; 005a4: s_wait_dscnt 0xc
    dd 0xcc620002, 0x1c0a2552    ; 005a8: v_wmma_f32_16x16x32_bf16 v[2:9], v[82:89], v[18:25], v[2:9]
    dd 0xbfc60008    ; 005b0: s_wait_dscnt 0x8
    dd 0xbf8702a5    ; 005b4: s_delay_alu instid0(TRANS32_DEP_1) | instskip(SKIP_1) | instid1(TRANS32_DEP_1)
    dd 0xcc620002, 0x1c0a451a    ; 005b8: v_wmma_f32_16x16x32_bf16 v[2:9], v[26:33], v[34:41], v[2:9]
    dd 0xbfc60004    ; 005c0: s_wait_dscnt 0x4
    dd 0xcc620002, 0x1c0a5532    ; 005c4: v_wmma_f32_16x16x32_bf16 v[2:9], v[50:57], v[42:49], v[2:9]
    dd 0xbfc60000    ; 005cc: s_wait_dscnt 0x0
    dd 0xbf870005    ; 005d0: s_delay_alu instid0(TRANS32_DEP_1)
    dd 0xcc620002, 0x1c0a7542    ; 005d4: v_wmma_f32_16x16x32_bf16 v[2:9], v[66:73], v[58:65], v[2:9]
    dd 0xbfcb0004    ; 005dc: s_wait_tensorcnt 0x4
    dd 0xbfc60000    ; 005e0: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 005e4: s_barrier_signal -1
    dd 0xbf94ffff    ; 005e8: s_barrier_wait 0xffff
    dd 0xdbfc4410, 0x4e00000e    ; 005ec: ds_load_b128 v[78:81], v14 offset:17424
    dd 0xbf883f9f    ; 005f4: s_wait_alu depctr_va_vdst(3)
    dd 0xdbfc8800, 0x1200000c    ; 005f8: ds_load_b128 v[18:21], v12 offset:34816
    dd 0xdbfc8810, 0x1600000c    ; 00600: ds_load_b128 v[22:25], v12 offset:34832
    dd 0xdbfc4400, 0x4a00000e    ; 00608: ds_load_b128 v[74:77], v14 offset:17408
    dd 0xbf882f9f    ; 00610: s_wait_alu depctr_va_vdst(2)
    dd 0xdbfc4440, 0x1a00000e    ; 00614: ds_load_b128 v[26:29], v14 offset:17472
    dd 0xdbfc4450, 0x1e00000e    ; 0061c: ds_load_b128 v[30:33], v14 offset:17488
    dd 0xdbfc8850, 0x2600000c    ; 00624: ds_load_b128 v[38:41], v12 offset:34896
    dd 0xdbfc8840, 0x2200000c    ; 0062c: ds_load_b128 v[34:37], v12 offset:34880
    dd 0xbf881f9f    ; 00634: s_wait_alu depctr_va_vdst(1)
    dd 0xdbfc8890, 0x2e00000c    ; 00638: ds_load_b128 v[46:49], v12 offset:34960
    dd 0xdbfc8880, 0x2a00000c    ; 00640: ds_load_b128 v[42:45], v12 offset:34944
    dd 0xdbfc4490, 0x3600000e    ; 00648: ds_load_b128 v[54:57], v14 offset:17552
    dd 0xdbfc4480, 0x3200000e    ; 00650: ds_load_b128 v[50:53], v14 offset:17536
    dd 0xbf880f9f    ; 00658: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc88d0, 0x3e00000c    ; 0065c: ds_load_b128 v[62:65], v12 offset:35024
    dd 0xdbfc88c0, 0x3a00000c    ; 00664: ds_load_b128 v[58:61], v12 offset:35008
    dd 0xdbfc44d0, 0x4600000e    ; 0066c: ds_load_b128 v[70:73], v14 offset:17616
    dd 0xdbfc44c0, 0x4200000e    ; 00674: ds_load_b128 v[66:69], v14 offset:17600
    dd 0xbfc6000c    ; 0067c: s_wait_dscnt 0xc
    dd 0xcc620002, 0x1c0a254a    ; 00680: v_wmma_f32_16x16x32_bf16 v[2:9], v[74:81], v[18:25], v[2:9]
    dd 0xbfc60008    ; 00688: s_wait_dscnt 0x8
    dd 0xbf8702a5    ; 0068c: s_delay_alu instid0(TRANS32_DEP_1) | instskip(SKIP_1) | instid1(TRANS32_DEP_1)
    dd 0xcc620002, 0x1c0a451a    ; 00690: v_wmma_f32_16x16x32_bf16 v[2:9], v[26:33], v[34:41], v[2:9]
    dd 0xbfc60004    ; 00698: s_wait_dscnt 0x4
    dd 0xcc620002, 0x1c0a5532    ; 0069c: v_wmma_f32_16x16x32_bf16 v[2:9], v[50:57], v[42:49], v[2:9]
    dd 0xbfc60000    ; 006a4: s_wait_dscnt 0x0
    dd 0xbf870005    ; 006a8: s_delay_alu instid0(TRANS32_DEP_1)
    dd 0xcc620002, 0x1c0a7542    ; 006ac: v_wmma_f32_16x16x32_bf16 v[2:9], v[66:73], v[58:65], v[2:9]
    dd 0xbfcb0002    ; 006b4: s_wait_tensorcnt 0x2
    dd 0xbfc60000    ; 006b8: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 006bc: s_barrier_signal -1
    dd 0xbf94ffff    ; 006c0: s_barrier_wait 0xffff
    dd 0xdbfc6610, 0x5600000e    ; 006c4: ds_load_b128 v[86:89], v14 offset:26128
    dd 0xbf883f9f    ; 006cc: s_wait_alu depctr_va_vdst(3)
    dd 0xdbfccc00, 0x1200000c    ; 006d0: ds_load_b128 v[18:21], v12 offset:52224
    dd 0xdbfccc10, 0x1600000c    ; 006d8: ds_load_b128 v[22:25], v12 offset:52240
    dd 0xdbfc6600, 0x5200000e    ; 006e0: ds_load_b128 v[82:85], v14 offset:26112
    dd 0xbf882f9f    ; 006e8: s_wait_alu depctr_va_vdst(2)
    dd 0xdbfc6640, 0x1a00000e    ; 006ec: ds_load_b128 v[26:29], v14 offset:26176
    dd 0xdbfc6650, 0x1e00000e    ; 006f4: ds_load_b128 v[30:33], v14 offset:26192
    dd 0xdbfccc50, 0x2600000c    ; 006fc: ds_load_b128 v[38:41], v12 offset:52304
    dd 0xdbfccc40, 0x2200000c    ; 00704: ds_load_b128 v[34:37], v12 offset:52288
    dd 0xbf881f9f    ; 0070c: s_wait_alu depctr_va_vdst(1)
    dd 0xdbfccc90, 0x2e00000c    ; 00710: ds_load_b128 v[46:49], v12 offset:52368
    dd 0xdbfccc80, 0x2a00000c    ; 00718: ds_load_b128 v[42:45], v12 offset:52352
    dd 0xdbfc6690, 0x3600000e    ; 00720: ds_load_b128 v[54:57], v14 offset:26256
    dd 0xdbfc6680, 0x3200000e    ; 00728: ds_load_b128 v[50:53], v14 offset:26240
    dd 0xbf880f9f    ; 00730: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfcccd0, 0x3e00000c    ; 00734: ds_load_b128 v[62:65], v12 offset:52432
    dd 0xdbfcccc0, 0x3a00000c    ; 0073c: ds_load_b128 v[58:61], v12 offset:52416
    dd 0xdbfc66d0, 0x4600000e    ; 00744: ds_load_b128 v[70:73], v14 offset:26320
    dd 0xdbfc66c0, 0x4200000e    ; 0074c: ds_load_b128 v[66:69], v14 offset:26304
    dd 0xbfc6000c    ; 00754: s_wait_dscnt 0xc
    dd 0xcc620002, 0x1c0a2552    ; 00758: v_wmma_f32_16x16x32_bf16 v[2:9], v[82:89], v[18:25], v[2:9]
    dd 0xbfc60008    ; 00760: s_wait_dscnt 0x8
    dd 0xbf8702a5    ; 00764: s_delay_alu instid0(TRANS32_DEP_1) | instskip(SKIP_1) | instid1(TRANS32_DEP_1)
    dd 0xcc620002, 0x1c0a451a    ; 00768: v_wmma_f32_16x16x32_bf16 v[2:9], v[26:33], v[34:41], v[2:9]
    dd 0xbfc60004    ; 00770: s_wait_dscnt 0x4
    dd 0xcc620002, 0x1c0a5532    ; 00774: v_wmma_f32_16x16x32_bf16 v[2:9], v[50:57], v[42:49], v[2:9]
    dd 0xbfc60000    ; 0077c: s_wait_dscnt 0x0
    dd 0xbf870005    ; 00780: s_delay_alu instid0(TRANS32_DEP_1)
    dd 0xcc620002, 0x1c0a7542    ; 00784: v_wmma_f32_16x16x32_bf16 v[2:9], v[66:73], v[58:65], v[2:9]
    dd 0xbfcb0000    ; 0078c: s_wait_tensorcnt 0x0
    dd 0xbfc60000    ; 00790: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 00794: s_barrier_signal -1
    dd 0xbf88ff83    ; 00798: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a1818ff, 0x00011000    ; 0079c: v_add_nc_u32_e32 v12, 0x11000, v12
    dd 0xbf94ffff    ; 007a4: s_barrier_wait 0xffff
    dd 0xbf880f9f    ; 007a8: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc8810, 0x1600000e    ; 007ac: ds_load_b128 v[22:25], v14 offset:34832
    dd 0xdbfc0000, 0x4a00000c    ; 007b4: ds_load_b128 v[74:77], v12
    dd 0xdbfc0010, 0x4e00000c    ; 007bc: ds_load_b128 v[78:81], v12 offset:16
    dd 0xdbfc8800, 0x1200000e    ; 007c4: ds_load_b128 v[18:21], v14 offset:34816
    dd 0xdbfc8840, 0x5200000e    ; 007cc: ds_load_b128 v[82:85], v14 offset:34880
    dd 0xdbfc8850, 0x5600000e    ; 007d4: ds_load_b128 v[86:89], v14 offset:34896
    dd 0xdbfc0050, 0x1e00000c    ; 007dc: ds_load_b128 v[30:33], v12 offset:80
    dd 0xdbfc0040, 0x1a00000c    ; 007e4: ds_load_b128 v[26:29], v12 offset:64
    dd 0xdbfc0090, 0x2600000c    ; 007ec: ds_load_b128 v[38:41], v12 offset:144
    dd 0xdbfc0080, 0x2200000c    ; 007f4: ds_load_b128 v[34:37], v12 offset:128
    dd 0xdbfc8890, 0x2e00000e    ; 007fc: ds_load_b128 v[46:49], v14 offset:34960
    dd 0xdbfc8880, 0x2a00000e    ; 00804: ds_load_b128 v[42:45], v14 offset:34944
    dd 0xdbfc00d0, 0x3600000c    ; 0080c: ds_load_b128 v[54:57], v12 offset:208
    dd 0xdbfc00c0, 0x3200000c    ; 00814: ds_load_b128 v[50:53], v12 offset:192
    dd 0xdbfc88d0, 0x3e00000e    ; 0081c: ds_load_b128 v[62:65], v14 offset:35024
    dd 0xdbfc88c0, 0x3a00000e    ; 00824: ds_load_b128 v[58:61], v14 offset:35008
    dd 0xbfc6000c    ; 0082c: s_wait_dscnt 0xc
    dd 0xcc620002, 0x1c0a9512    ; 00830: v_wmma_f32_16x16x32_bf16 v[2:9], v[18:25], v[74:81], v[2:9]
    dd 0xbfc60008    ; 00838: s_wait_dscnt 0x8
    dd 0xbf8702a5    ; 0083c: s_delay_alu instid0(TRANS32_DEP_1) | instskip(SKIP_1) | instid1(TRANS32_DEP_1)
    dd 0xcc620002, 0x1c0a3552    ; 00840: v_wmma_f32_16x16x32_bf16 v[2:9], v[82:89], v[26:33], v[2:9]
    dd 0xbfc60004    ; 00848: s_wait_dscnt 0x4
    dd 0xcc620002, 0x1c0a452a    ; 0084c: v_wmma_f32_16x16x32_bf16 v[2:9], v[42:49], v[34:41], v[2:9]
    dd 0xbfc60000    ; 00854: s_wait_dscnt 0x0
    dd 0xbf8700c5    ; 00858: s_delay_alu instid0(TRANS32_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_1)
    dd 0xcc620002, 0x1c0a653a    ; 0085c: v_wmma_f32_16x16x32_bf16 v[2:9], v[58:65], v[50:57], v[2:9]
    dd 0xbf88ff8b    ; 00864: s_wait_alu depctr_vm_vsrc(2)
    dd 0xd656000c, 0x04450853    ; 00868: v_lshl_or_b32 v12, s83, 4, v17
    dd 0xbe80007e    ; 00870: s_mov_b32 s0, exec_lo
    dd 0x7d881850    ; 00874: v_cmpx_gt_i32_e32 s80, v12
    dd 0xbfa50020    ; 00878: s_cbranch_execz 32
    dd 0xbf88ff83    ; 0087c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xca2a010b, 0x0f0e0081    ; 00880: v_dual_mov_b32 v15, v11 :: v_dual_lshrrev_b32 v14, 1, v0
    dd 0x84018451    ; 00888: s_lshl_b32 s1, s81, 4
    dd 0x96023534    ; 0088c: s_mul_i32 s2, s52, s53
    dd 0xbf870119    ; 00890: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd655000c, 0x04304402    ; 00894: v_add3_u32 v12, s2, s34, v12
    dd 0x361c1c88    ; 0089c: v_and_b32_e32 v14, 8, v14
    dd 0xbf870112    ; 008a0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd6fa0012, 0x00a9ff0c, 0x00000600    ; 008a4: v_mad_nc_u64_u32 v[18:19], v12, 0x600, s[42:43]
    dd 0xd658000e, 0x013a1c01    ; 008b0: v_or3_b32 v14, s1, v14, s78
    dd 0xbf870091    ; 008b8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd652000e, 0x0449050e    ; 008bc: v_lshl_add_u64 v[14:15], v[14:15], 2, v[18:19]
    dd 0x50241c90    ; 008c4: v_add_nc_u64_e32 v[18:19], 16, v[14:15]
    dd 0xbf880f9f    ; 008c8: s_wait_alu depctr_va_vdst(0)
    dd 0xbf880f9f    ; 008cc: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x01080000, 0x0000000e    ; 008d0: global_store_b128 v[14:15], v[2:5], off scope:SCOPE_DEV
    dd 0xbfc50000    ; 008dc: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 008e0: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf880f9f    ; 008e4: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x03080000, 0x00000012    ; 008e8: global_store_b128 v[18:19], v[6:9], off scope:SCOPE_DEV
    dd 0xbfc50000    ; 008f4: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 008f8: s_wait_alu depctr_vm_vsrc(0)
    dd 0x8c7e007e    ; 008fc: s_or_b32 exec_lo, exec_lo, s0
    dd 0xbfc10000    ; 00900: s_wait_storecnt 0x0
    dd 0xbf068723    ; 00904: s_cmp_eq_u32 s35, 7
    dd 0xbfc60000    ; 00908: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 0090c: s_barrier_signal -1
    dd 0x980080c1    ; 00910: s_cselect_b32 s0, -1, 0
    dd 0xbf07804f    ; 00914: s_cmp_lg_u32 s79, 0
    dd 0x980180c1    ; 00918: s_cselect_b32 s1, -1, 0
    dd 0xbf870499    ; 0091c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8b380100    ; 00920: s_and_b32 s56, s0, s1
    dd 0x8b007e38    ; 00924: s_and_b32 s0, s56, exec_lo
    dd 0xbf94ffff    ; 00928: s_barrier_wait 0xffff
    dd 0xbfa10bf9    ; 0092c: s_cbranch_scc0 3065
    dd 0xbf078036    ; 00930: s_cmp_lg_u32 s54, 0
    dd 0xbfa20001    ; 00934: s_cbranch_scc1 1
    dd 0xbe804ec3    ; 00938: s_barrier_signal -3
    dd 0xbf94fffd    ; 0093c: s_barrier_wait 0xfffd
    dd 0xbfc00000    ; 00940: s_wait_loadcnt 0x0
    dd 0xbfc10000    ; 00944: s_wait_storecnt 0x0
    dd 0xee0ac07c, 0x00040000, 0x00000000    ; 00948: global_inv scope:SCOPE_SE
    dd 0xbfc00000    ; 00954: s_wait_loadcnt 0x0
    dd 0x84008335    ; 00958: s_lshl_b32 s0, s53, 3
    dd 0xbf870499    ; 0095c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8c000022    ; 00960: s_or_b32 s0, s34, s0
    dd 0x811e3600    ; 00964: s_add_co_i32 s30, s0, s54
    dd 0xbf870009    ; 00968: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbf09341e    ; 0096c: s_cmp_ge_u32 s30, s52
    dd 0xbfa201de    ; 00970: s_cbranch_scc1 478
    dd 0xbe9f0080    ; 00974: s_mov_b32 s31, 0
    dd 0x9600ff34, 0x00000300    ; 00978: s_mul_i32 s0, s52, 0x300
    dd 0x9602ff34, 0x00000480    ; 00980: s_mul_i32 s2, s52, 0x480
    dd 0x9604ff34, 0x00000600    ; 00988: s_mul_i32 s4, s52, 0x600
    dd 0x9606ff34, 0x00000780    ; 00990: s_mul_i32 s6, s52, 0x780
    dd 0x9608ff34, 0x00000900    ; 00998: s_mul_i32 s8, s52, 0x900
    dd 0x960aff34, 0x00000a80    ; 009a0: s_mul_i32 s10, s52, 0xa80
    dd 0xbe81001f    ; 009a8: s_mov_b32 s1, s31
    dd 0xaaa2ff1e, 0x00000180    ; 009ac: s_mul_u64 s[34:35], s[30:31], 0x180
    dd 0xbe83001f    ; 009b4: s_mov_b32 s3, s31
    dd 0xbe85001f    ; 009b8: s_mov_b32 s5, s31
    dd 0xbe87001f    ; 009bc: s_mov_b32 s7, s31
    dd 0xbe89001f    ; 009c0: s_mov_b32 s9, s31
    dd 0x841e8222    ; 009c4: s_lshl_b32 s30, s34, 2
    dd 0xbf42f24a    ; 009c8: s_cmp_eq_f32 s74, 1.0
    dd 0xa98c1e2a    ; 009cc: s_add_nc_u64 s[12:13], s[42:43], s[30:31]
    dd 0x961eff34, 0x00000180    ; 009d0: s_mul_i32 s30, s52, 0x180
    dd 0xbf88ff83    ; 009d8: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e000000    ; 009dc: v_nop
    dd 0x7e000000    ; 009e0: v_nop
    dd 0xd6520002, 0x0031050a    ; 009e4: v_lshl_add_u64 v[2:3], v[10:11], 2, s[12:13]
    dd 0xbe8b001f    ; 009ec: s_mov_b32 s11, s31
    dd 0xbf870001    ; 009f0: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd6520006, 0x0409041e    ; 009f4: v_lshl_add_u64 v[6:7], s[30:31], 2, v[2:3]
    dd 0xd6520008, 0x04090400    ; 009fc: v_lshl_add_u64 v[8:9], s[0:1], 2, v[2:3]
    dd 0xd652000e, 0x04090402    ; 00a04: v_lshl_add_u64 v[14:15], s[2:3], 2, v[2:3]
    dd 0xd6520012, 0x04090404    ; 00a0c: v_lshl_add_u64 v[18:19], s[4:5], 2, v[2:3]
    dd 0xd6520014, 0x04090406    ; 00a14: v_lshl_add_u64 v[20:21], s[6:7], 2, v[2:3]
    dd 0xd6520016, 0x04090408    ; 00a1c: v_lshl_add_u64 v[22:23], s[8:9], 2, v[2:3]
    dd 0xd6520018, 0x0409040a    ; 00a24: v_lshl_add_u64 v[24:25], s[10:11], 2, v[2:3]
    dd 0xbf880f9f    ; 00a2c: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850007    ; 00a30: s_clause 0x7
    dd 0xee05007c, 0x00000004, 0x00000002    ; 00a34: global_load_b32 v4, v[2:3], off
    dd 0xee05007c, 0x00000005, 0x00000006    ; 00a40: global_load_b32 v5, v[6:7], off
    dd 0xee05007c, 0x0000000b, 0x00000008    ; 00a4c: global_load_b32 v11, v[8:9], off
    dd 0xee05007c, 0x0000000c, 0x0000000e    ; 00a58: global_load_b32 v12, v[14:15], off
    dd 0xee05007c, 0x00000010, 0x00000012    ; 00a64: global_load_b32 v16, v[18:19], off
    dd 0xee05007c, 0x0000001a, 0x00000014    ; 00a70: global_load_b32 v26, v[20:21], off
    dd 0xee05007c, 0x0000001b, 0x00000016    ; 00a7c: global_load_b32 v27, v[22:23], off
    dd 0xee05007c, 0x0000001c, 0x00000018    ; 00a88: global_load_b32 v28, v[24:25], off
    dd 0xbfc00007    ; 00a94: s_wait_loadcnt 0x7
    dd 0x06080880    ; 00a98: v_add_f32_e32 v4, 0, v4
    dd 0xbfc00006    ; 00a9c: s_wait_loadcnt 0x6
    dd 0xbf8700a1    ; 00aa0: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x06080b04    ; 00aa4: v_add_f32_e32 v4, v4, v5
    dd 0xbfc00005    ; 00aa8: s_wait_loadcnt 0x5
    dd 0x06081704    ; 00aac: v_add_f32_e32 v4, v4, v11
    dd 0xbfc00004    ; 00ab0: s_wait_loadcnt 0x4
    dd 0xbf8700a1    ; 00ab4: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x06081904    ; 00ab8: v_add_f32_e32 v4, v4, v12
    dd 0xbfc00003    ; 00abc: s_wait_loadcnt 0x3
    dd 0x06082104    ; 00ac0: v_add_f32_e32 v4, v4, v16
    dd 0xbfc00002    ; 00ac4: s_wait_loadcnt 0x2
    dd 0xbf8700a1    ; 00ac8: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x06083504    ; 00acc: v_add_f32_e32 v4, v4, v26
    dd 0xbfc00001    ; 00ad0: s_wait_loadcnt 0x1
    dd 0x06083704    ; 00ad4: v_add_f32_e32 v4, v4, v27
    dd 0xbfc00000    ; 00ad8: s_wait_loadcnt 0x0
    dd 0xbf870001    ; 00adc: s_delay_alu instid0(VALU_DEP_1)
    dd 0x06083904    ; 00ae0: v_add_f32_e32 v4, v4, v28
    dd 0xbfa10bb4    ; 00ae4: s_cbranch_scc0 2996
    dd 0xbf870001    ; 00ae8: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd5080105, 0x0201ff04, 0xbfb8aa3b    ; 00aec: v_mul_f32_e64 v5, |v4|, 0xbfb8aa3b
    dd 0xd41b016a, 0x0201ff04, 0x42ce8ed0    ; 00af8: v_cmp_ngt_f32_e64 vcc_lo, |v4|, 0x42ce8ed0
    dd 0xd41e0100, 0x0201ff04, 0xc2b17218    ; 00b04: v_cmp_nlt_f32_e64 s0, |v4|, 0xc2b17218
    dd 0xbf88ff9b    ; 00b10: s_wait_alu depctr_vm_vsrc(6)
    dd 0x2c0c0880    ; 00b14: v_max_num_f32_e32 v6, 0, v4
    dd 0xd4110001, 0x020208ff, 0x41a00000    ; 00b18: v_cmp_lt_f32_e64 s1, 0x41a00000, v4
    dd 0x360e0081    ; 00b24: v_and_b32_e32 v7, 1, v0
    dd 0xbf88ff97    ; 00b28: s_wait_alu depctr_vm_vsrc(5)
    dd 0x36100082    ; 00b2c: v_and_b32_e32 v8, 2, v0
    dd 0x36120084    ; 00b30: v_and_b32_e32 v9, 4, v0
    dd 0xcf452082, 0x000d0088, 0x0b40000c    ; 00b34: v_dual_lshlrev_b32 v12, 2, v13 :: v_dual_bitop2_b32 v11, 8, v0 bitop3:0x40
    dd 0xd4490002, 0x02021a8f    ; 00b40: v_cmp_lt_u32_e64 s2, 15, v13
    dd 0xbf88ff93    ; 00b48: s_wait_alu depctr_vm_vsrc(4)
    dd 0x7e1c4705    ; 00b4c: v_rndne_f32_e32 v14, v5
    dd 0xd613010f, 0x8415ff04, 0xbfb8aa3b    ; 00b50: v_fma_f32 v15, |v4|, 0xbfb8aa3b, -v5
    dd 0xd44a0003, 0x02020e80    ; 00b5c: v_cmp_eq_u32_e64 s3, 0, v7
    dd 0xd44a0004, 0x02021080    ; 00b64: v_cmp_eq_u32_e64 s4, 0, v8
    dd 0xd44a0005, 0x02021280    ; 00b6c: v_cmp_eq_u32_e64 s5, 0, v9
    dd 0xd44a0006, 0x02021680    ; 00b74: v_cmp_eq_u32_e64 s6, 0, v11
    dd 0xcf152105, 0x000e00c0, 0x07140c05    ; 00b7c: v_dual_sub_f32 v5, v5, v14 :: v_dual_bitop2_b32 v7, 64, v12 bitop3:0x14
    dd 0xd6130108, 0x043dff04, 0xb2a5705f    ; 00b88: v_fma_f32 v8, |v4|, 0xb2a5705f, v15
    dd 0x7e12110e    ; 00b94: v_cvt_i32_f32_e32 v9, v14
    dd 0xbf870092    ; 00b98: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x060a1105    ; 00b9c: v_add_f32_e32 v5, v5, v8
    dd 0x7e0a4b05    ; 00ba0: v_exp_f32_e32 v5, v5
    dd 0x7e000000    ; 00ba4: v_nop
    dd 0xbf870095    ; 00ba8: s_delay_alu instid0(TRANS32_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd71c0008, 0x02021305    ; 00bac: v_ldexp_f32 v8, v5, v9
    dd 0x020a1080    ; 00bb4: v_cndmask_b32_e32 v5, 0, v8, vcc_lo
    dd 0xbf870091    ; 00bb8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010005, 0x00020aff, 0x7f800000    ; 00bbc: v_cndmask_b32_e64 v5, 0x7f800000, v5, s0
    dd 0xc9060af2, 0x08080aff, 0xbeaaaaab    ; 00bc8: v_dual_add_f32 v8, 1.0, v5 :: v_dual_mul_f32 v9, 0xbeaaaaab, v5
    dd 0x7c280aff, 0x3c23d70a    ; 00bd4: v_cmp_gt_f32_e32 vcc_lo, 0x3c23d70a, v5
    dd 0xbf870192    ; 00bdc: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd4140000, 0x020210ff, 0x00800000    ; 00be0: v_cmp_gt_f32_e64 s0, 0x800000, v8
    dd 0x061212f0    ; 00bec: v_add_f32_e32 v9, 0.5, v9
    dd 0xbf8701a2    ; 00bf0: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xd501000b, 0x00014080    ; 00bf4: v_cndmask_b32_e64 v11, 0, 32, s0
    dd 0xd501000c, 0x0001fe80, 0x41b17218    ; 00bfc: v_cndmask_b32_e64 v12, 0, 0x41b17218, s0
    dd 0x10121305    ; 00c08: v_mul_f32_e32 v9, v5, v9
    dd 0xbf870113    ; 00c0c: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd71c0008, 0x02021708    ; 00c10: v_ldexp_f32 v8, v8, v11
    dd 0x081212f2    ; 00c18: v_sub_f32_e32 v9, 1.0, v9
    dd 0xbf8702b2    ; 00c1c: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(TRANS32_DEP_1)
    dd 0x7e104f08    ; 00c20: v_log_f32_e32 v8, v8
    dd 0xbe8000ff, 0x3f317217    ; 00c24: s_mov_b32 s0, 0x3f317217
    dd 0x7e000000    ; 00c2c: v_nop
    dd 0xcf0c3105, 0x00090000, 0x09000805    ; 00c30: v_dual_mul_f32 v5, v5, v9 :: v_dual_mul_f32 v9, s0, v8
    dd 0xd4110100, 0x0201ff08, 0x7f800000    ; 00c3c: v_cmp_lt_f32_e64 s0, |v8|, 0x7f800000
    dd 0xbf870092    ; 00c48: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd613000b, 0x8425ff08, 0x3f317217    ; 00c4c: v_fma_f32 v11, v8, 0x3f317217, -v9
    dd 0x58161708, 0x3377d1cf    ; 00c58: v_fmamk_f32 v11, v8, 0x3377d1cf, v11
    dd 0xbf870091    ; 00c60: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06121709    ; 00c64: v_add_f32_e32 v9, v9, v11
    dd 0xd5010008, 0x00021308    ; 00c68: v_cndmask_b32_e64 v8, v8, v9, s0
    dd 0xbf870091    ; 00c70: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x08101908    ; 00c74: v_sub_f32_e32 v8, v8, v12
    dd 0x020a0b08    ; 00c78: v_cndmask_b32_e32 v5, v8, v5, vcc_lo
    dd 0xbf870091    ; 00c7c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x060a0b06    ; 00c80: v_add_f32_e32 v5, v6, v5
    dd 0xd5010004, 0x00060905    ; 00c84: v_cndmask_b32_e64 v4, v5, v4, s1
    dd 0xbf8700a1    ; 00c8c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x7c2808ff, 0x0f800000    ; 00c90: v_cmp_gt_f32_e32 vcc_lo, 0xf800000, v4
    dd 0x100a08ff, 0x4f800000    ; 00c98: v_mul_f32_e32 v5, 0x4f800000, v4
    dd 0x02080b04    ; 00ca0: v_cndmask_b32_e32 v4, v4, v5, vcc_lo
    dd 0xbf8702a1    ; 00ca4: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(TRANS32_DEP_1)
    dd 0x7e0a6704    ; 00ca8: v_sqrt_f32_e32 v5, v4
    dd 0xd47e0000, 0x0201ff04, 0x00000260    ; 00cac: v_cmp_class_f32_e64 s0, v4, 0x260
    dd 0xcf4100c1, 0x00050081, 0x08000506    ; 00cb8: v_dual_add_nc_u32 v6, -1, v5 :: v_dual_add_nc_u32 v8, 1, v5
    dd 0xbf870091    ; 00cc4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf4d3106, 0x04051308, 0x0b040509    ; 00cc8: v_dual_fma_f32 v9, -v6, v5, v4 :: v_dual_fma_f32 v11, -v8, v5, v4
    dd 0xd4160001, 0x02021280    ; 00cd4: v_cmp_ge_f32_e64 s1, 0, v9
    dd 0xbf870112    ; 00cdc: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd4110007, 0x02021680    ; 00ce0: v_cmp_lt_f32_e64 s7, 0, v11
    dd 0xd5010005, 0x00060d05    ; 00ce8: v_cndmask_b32_e64 v5, v5, v6, s1
    dd 0xbf870091    ; 00cf0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010005, 0x001e1105    ; 00cf4: v_cndmask_b32_e64 v5, v5, v8, s7
    dd 0x100c0aff, 0x37800000    ; 00cfc: v_mul_f32_e32 v6, 0x37800000, v5
    dd 0xbf870091    ; 00d04: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x020a0d05    ; 00d08: v_cndmask_b32_e32 v5, v5, v6, vcc_lo
    dd 0xd5010009, 0x00020905    ; 00d0c: v_cndmask_b32_e64 v9, v5, v4, s0
    dd 0xbf870001    ; 00d14: s_delay_alu instid0(VALU_DEP_1)
    dd 0x06101301    ; 00d18: v_add_f32_e32 v8, v1, v9
    dd 0xbf880f9f    ; 00d1c: s_wait_alu depctr_va_vdst(0)
    dd 0xbf880f9f    ; 00d20: s_wait_alu depctr_va_vdst(0)
    dd 0xee06807c, 0x04880000, 0x00000002    ; 00d24: global_store_b32 v[2:3], v9, off scope:SCOPE_DEV
    dd 0xbfc50000    ; 00d30: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 00d34: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e0202fa, 0xff016108    ; 00d38: v_mov_b32_dpp v1, v8 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0x7e0402fa, 0xff016208    ; 00d40: v_mov_b32_dpp v2, v8 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0x7e0602fa, 0xff016308    ; 00d48: v_mov_b32_dpp v3, v8 row_xmask:3 row_mask:0xf bank_mask:0xf
    dd 0x7e0802fa, 0xff016408    ; 00d50: v_mov_b32_dpp v4, v8 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0x7e0a02fa, 0xff016508    ; 00d58: v_mov_b32_dpp v5, v8 row_xmask:5 row_mask:0xf bank_mask:0xf
    dd 0x7e0c02fa, 0xff016608    ; 00d60: v_mov_b32_dpp v6, v8 row_xmask:6 row_mask:0xf bank_mask:0xf
    dd 0x7e1602fa, 0xff016708    ; 00d68: v_mov_b32_dpp v11, v8 row_xmask:7 row_mask:0xf bank_mask:0xf
    dd 0x7e1802fa, 0xff016808    ; 00d70: v_mov_b32_dpp v12, v8 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0x7e1c02fa, 0xff016908    ; 00d78: v_mov_b32_dpp v14, v8 row_xmask:9 row_mask:0xf bank_mask:0xf
    dd 0x7e1e02fa, 0xff016a08    ; 00d80: v_mov_b32_dpp v15, v8 row_xmask:10 row_mask:0xf bank_mask:0xf
    dd 0x7e2002fa, 0xff016b08    ; 00d88: v_mov_b32_dpp v16, v8 row_xmask:11 row_mask:0xf bank_mask:0xf
    dd 0xbf88ff8f    ; 00d90: s_wait_alu depctr_vm_vsrc(3)
    dd 0x7e2402fa, 0xff016c08    ; 00d94: v_mov_b32_dpp v18, v8 row_xmask:12 row_mask:0xf bank_mask:0xf
    dd 0x7e2602fa, 0xff016d08    ; 00d9c: v_mov_b32_dpp v19, v8 row_xmask:13 row_mask:0xf bank_mask:0xf
    dd 0xbf88ff8b    ; 00da4: s_wait_alu depctr_vm_vsrc(2)
    dd 0x7e2802fa, 0xff016e08    ; 00da8: v_mov_b32_dpp v20, v8 row_xmask:14 row_mask:0xf bank_mask:0xf
    dd 0x7e2a02fa, 0xff016f08    ; 00db0: v_mov_b32_dpp v21, v8 row_xmask:15 row_mask:0xf bank_mask:0xf
    dd 0x7c8210c1    ; 00db8: v_cmp_lt_i32_e32 vcc_lo, -1, v8
    dd 0xd41d0000, 0x02021080    ; 00dbc: v_cmp_neq_f32_e64 s0, 0, v8
    dd 0xdacc0000, 0x07000807    ; 00dc4: ds_bpermute_b32 v7, v7, v8
    dd 0xbf88ff83    ; 00dcc: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd5010016, 0x01a98281    ; 00dd0: v_cndmask_b32_e64 v22, 1, -1, vcc_lo
    dd 0xbf870091    ; 00dd8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a2c1116    ; 00ddc: v_add_nc_u32_e32 v22, v22, v8
    dd 0xd5010016, 0x00022cff, 0x80000001    ; 00de0: v_cndmask_b32_e64 v22, 0x80000001, v22, s0
    dd 0xbf870001    ; 00dec: s_delay_alu instid0(VALU_DEP_1)
    dd 0xcf249116, 0x03080116, 0x18040817    ; 00df0: v_dual_cndmask_b32 v23, v22, v8, s3 :: v_dual_cndmask_b32 v24, v22, v8, s4
    dd 0xbfc60000    ; 00dfc: s_wait_dscnt 0x0
    dd 0x7e3202fa, 0xff016107    ; 00e00: v_mov_b32_dpp v25, v7 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0x7e3402fa, 0xff016207    ; 00e08: v_mov_b32_dpp v26, v7 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0x7e3602fa, 0xff016307    ; 00e10: v_mov_b32_dpp v27, v7 row_xmask:3 row_mask:0xf bank_mask:0xf
    dd 0x7e3802fa, 0xff016407    ; 00e18: v_mov_b32_dpp v28, v7 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0x7e3a02fa, 0xff016507    ; 00e20: v_mov_b32_dpp v29, v7 row_xmask:5 row_mask:0xf bank_mask:0xf
    dd 0x7e3c02fa, 0xff016607    ; 00e28: v_mov_b32_dpp v30, v7 row_xmask:6 row_mask:0xf bank_mask:0xf
    dd 0x7e3e02fa, 0xff016707    ; 00e30: v_mov_b32_dpp v31, v7 row_xmask:7 row_mask:0xf bank_mask:0xf
    dd 0x7e4002fa, 0xff016807    ; 00e38: v_mov_b32_dpp v32, v7 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0x7e4202fa, 0xff016907    ; 00e40: v_mov_b32_dpp v33, v7 row_xmask:9 row_mask:0xf bank_mask:0xf
    dd 0x7e4402fa, 0xff016a07    ; 00e48: v_mov_b32_dpp v34, v7 row_xmask:10 row_mask:0xf bank_mask:0xf
    dd 0x7e4602fa, 0xff016b07    ; 00e50: v_mov_b32_dpp v35, v7 row_xmask:11 row_mask:0xf bank_mask:0xf
    dd 0x7e4802fa, 0xff016c07    ; 00e58: v_mov_b32_dpp v36, v7 row_xmask:12 row_mask:0xf bank_mask:0xf
    dd 0x7e4a02fa, 0xff016d07    ; 00e60: v_mov_b32_dpp v37, v7 row_xmask:13 row_mask:0xf bank_mask:0xf
    dd 0x7e4c02fa, 0xff016e07    ; 00e68: v_mov_b32_dpp v38, v7 row_xmask:14 row_mask:0xf bank_mask:0xf
    dd 0x7e4e02fa, 0xff016f07    ; 00e70: v_mov_b32_dpp v39, v7 row_xmask:15 row_mask:0xf bank_mask:0xf
    dd 0xcf249116, 0x05080116, 0x29060828    ; 00e78: v_dual_cndmask_b32 v40, v22, v8, s5 :: v_dual_cndmask_b32 v41, v22, v8, s6
    dd 0xd5010016, 0x000a2d08    ; 00e84: v_cndmask_b32_e64 v22, v8, v22, s2
    dd 0x7c220317    ; 00e8c: v_cmp_lt_f32_e32 vcc_lo, v23, v1
    dd 0xd4110000, 0x02020518    ; 00e90: v_cmp_lt_f32_e64 s0, v24, v2
    dd 0xd4110001, 0x02020718    ; 00e98: v_cmp_lt_f32_e64 s1, v24, v3
    dd 0xd4110002, 0x02020928    ; 00ea0: v_cmp_lt_f32_e64 s2, v40, v4
    dd 0xd4110003, 0x02020b28    ; 00ea8: v_cmp_lt_f32_e64 s3, v40, v5
    dd 0xd4110004, 0x02020d28    ; 00eb0: v_cmp_lt_f32_e64 s4, v40, v6
    dd 0xd4110005, 0x02021728    ; 00eb8: v_cmp_lt_f32_e64 s5, v40, v11
    dd 0xd4110006, 0x02021929    ; 00ec0: v_cmp_lt_f32_e64 s6, v41, v12
    dd 0xd4110007, 0x02021d29    ; 00ec8: v_cmp_lt_f32_e64 s7, v41, v14
    dd 0xd4110008, 0x02021f29    ; 00ed0: v_cmp_lt_f32_e64 s8, v41, v15
    dd 0xd4110009, 0x02022129    ; 00ed8: v_cmp_lt_f32_e64 s9, v41, v16
    dd 0xd411000a, 0x02022529    ; 00ee0: v_cmp_lt_f32_e64 s10, v41, v18
    dd 0xd411000b, 0x02022729    ; 00ee8: v_cmp_lt_f32_e64 s11, v41, v19
    dd 0xd411000c, 0x02022929    ; 00ef0: v_cmp_lt_f32_e64 s12, v41, v20
    dd 0xd411000d, 0x02022b29    ; 00ef8: v_cmp_lt_f32_e64 s13, v41, v21
    dd 0xd411000e, 0x02020f16    ; 00f00: v_cmp_lt_f32_e64 s14, v22, v7
    dd 0xd411000f, 0x02023316    ; 00f08: v_cmp_lt_f32_e64 s15, v22, v25
    dd 0xd4110010, 0x02023516    ; 00f10: v_cmp_lt_f32_e64 s16, v22, v26
    dd 0xd4110011, 0x02023716    ; 00f18: v_cmp_lt_f32_e64 s17, v22, v27
    dd 0xd4110012, 0x02023916    ; 00f20: v_cmp_lt_f32_e64 s18, v22, v28
    dd 0xd4110013, 0x02023b16    ; 00f28: v_cmp_lt_f32_e64 s19, v22, v29
    dd 0xd4110014, 0x02023d16    ; 00f30: v_cmp_lt_f32_e64 s20, v22, v30
    dd 0xd4110015, 0x02023f16    ; 00f38: v_cmp_lt_f32_e64 s21, v22, v31
    dd 0xd4110016, 0x02024116    ; 00f40: v_cmp_lt_f32_e64 s22, v22, v32
    dd 0xd4110017, 0x02024316    ; 00f48: v_cmp_lt_f32_e64 s23, v22, v33
    dd 0xd4110018, 0x02024516    ; 00f50: v_cmp_lt_f32_e64 s24, v22, v34
    dd 0xd4110019, 0x02024716    ; 00f58: v_cmp_lt_f32_e64 s25, v22, v35
    dd 0xd411001a, 0x02024916    ; 00f60: v_cmp_lt_f32_e64 s26, v22, v36
    dd 0xd411001b, 0x02024b16    ; 00f68: v_cmp_lt_f32_e64 s27, v22, v37
    dd 0xd411001c, 0x02024d16    ; 00f70: v_cmp_lt_f32_e64 s28, v22, v38
    dd 0xd411001d, 0x02024f16    ; 00f78: v_cmp_lt_f32_e64 s29, v22, v39
    dd 0xd5010001, 0x01a90280    ; 00f80: v_cndmask_b32_e64 v1, 0, 1, vcc_lo
    dd 0xd5010002, 0x00010280    ; 00f88: v_cndmask_b32_e64 v2, 0, 1, s0
    dd 0xd5010003, 0x00090280    ; 00f90: v_cndmask_b32_e64 v3, 0, 1, s2
    dd 0xd5010004, 0x00110280    ; 00f98: v_cndmask_b32_e64 v4, 0, 1, s4
    dd 0xd5010005, 0x00190280    ; 00fa0: v_cndmask_b32_e64 v5, 0, 1, s6
    dd 0xd5010006, 0x00210280    ; 00fa8: v_cndmask_b32_e64 v6, 0, 1, s8
    dd 0xd5010007, 0x00290280    ; 00fb0: v_cndmask_b32_e64 v7, 0, 1, s10
    dd 0xd501000b, 0x00310280    ; 00fb8: v_cndmask_b32_e64 v11, 0, 1, s12
    dd 0xd501000c, 0x00390280    ; 00fc0: v_cndmask_b32_e64 v12, 0, 1, s14
    dd 0xd501000e, 0x00410280    ; 00fc8: v_cndmask_b32_e64 v14, 0, 1, s16
    dd 0xd501000f, 0x00490280    ; 00fd0: v_cndmask_b32_e64 v15, 0, 1, s18
    dd 0xd5010010, 0x00510280    ; 00fd8: v_cndmask_b32_e64 v16, 0, 1, s20
    dd 0xd5010012, 0x00590280    ; 00fe0: v_cndmask_b32_e64 v18, 0, 1, s22
    dd 0xd5010013, 0x00610280    ; 00fe8: v_cndmask_b32_e64 v19, 0, 1, s24
    dd 0xd5010014, 0x00690280    ; 00ff0: v_cndmask_b32_e64 v20, 0, 1, s26
    dd 0xd5010015, 0x00710280    ; 00ff8: v_cndmask_b32_e64 v21, 0, 1, s28
    dd 0xd5207c01, 0x00060302    ; 01000: v_add_co_ci_u32_e64 v1, null, v2, v1, s1
    dd 0xbf870091    ; 01008: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c01, 0x000e0701    ; 0100c: v_add_co_ci_u32_e64 v1, null, v1, v3, s3
    dd 0xd5207c01, 0x00160901    ; 01014: v_add_co_ci_u32_e64 v1, null, v1, v4, s5
    dd 0xbf870091    ; 0101c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c01, 0x001e0b01    ; 01020: v_add_co_ci_u32_e64 v1, null, v1, v5, s7
    dd 0xd5207c01, 0x00260d01    ; 01028: v_add_co_ci_u32_e64 v1, null, v1, v6, s9
    dd 0xbf870091    ; 01030: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c01, 0x002e0f01    ; 01034: v_add_co_ci_u32_e64 v1, null, v1, v7, s11
    dd 0xd5207c01, 0x00361701    ; 0103c: v_add_co_ci_u32_e64 v1, null, v1, v11, s13
    dd 0xbf870091    ; 01044: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c01, 0x003e1901    ; 01048: v_add_co_ci_u32_e64 v1, null, v1, v12, s15
    dd 0xd5207c01, 0x00461d01    ; 01050: v_add_co_ci_u32_e64 v1, null, v1, v14, s17
    dd 0xbf870091    ; 01058: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c01, 0x004e1f01    ; 0105c: v_add_co_ci_u32_e64 v1, null, v1, v15, s19
    dd 0xd5207c01, 0x00562101    ; 01064: v_add_co_ci_u32_e64 v1, null, v1, v16, s21
    dd 0xbf870091    ; 0106c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c01, 0x005e2501    ; 01070: v_add_co_ci_u32_e64 v1, null, v1, v18, s23
    dd 0xd5207c01, 0x00662701    ; 01078: v_add_co_ci_u32_e64 v1, null, v1, v19, s25
    dd 0xbf870091    ; 01080: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c01, 0x006e2901    ; 01084: v_add_co_ci_u32_e64 v1, null, v1, v20, s27
    dd 0xd5207c01, 0x00762b01    ; 0108c: v_add_co_ci_u32_e64 v1, null, v1, v21, s29
    dd 0xbe80007e    ; 01094: s_mov_b32 s0, exec_lo
    dd 0x7d980286    ; 01098: v_cmpx_gt_u32_e32 6, v1
    dd 0xbfa50012    ; 0109c: s_cbranch_execz 18
    dd 0x8482821e    ; 010a0: s_lshl_b64 s[2:3], s[30:31], 2
    dd 0x84848222    ; 010a4: s_lshl_b64 s[4:5], s[34:35], 2
    dd 0x7e160280    ; 010a8: v_mov_b32_e32 v11, 0
    dd 0xa982022a    ; 010ac: s_add_nc_u64 s[2:3], s[42:43], s[2:3]
    dd 0xd6560002, 0x01390501    ; 010b0: v_lshl_or_b32 v2, v1, 2, s78
    dd 0xa9820402    ; 010b8: s_add_nc_u64 s[2:3], s[2:3], s[4:5]
    dd 0xbf870092    ; 010bc: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x7e06030b    ; 010c0: v_mov_b32_e32 v3, v11
    dd 0xd6520002, 0x00090502    ; 010c4: v_lshl_add_u64 v[2:3], v[2:3], 2, s[2:3]
    dd 0xbf880f9f    ; 010cc: s_wait_alu depctr_va_vdst(0)
    dd 0xbf880f9f    ; 010d0: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x04080000, 0x00000002    ; 010d4: global_store_b128 v[2:3], v[8:11], off scope:SCOPE_DEV
    dd 0xbfc50000    ; 010e0: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 010e4: s_wait_alu depctr_vm_vsrc(0)
    dd 0x8c7e007e    ; 010e8: s_or_b32 exec_lo, exec_lo, s0
    dd 0xbfc10000    ; 010ec: s_wait_storecnt 0x0
    dd 0xbfc60000    ; 010f0: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 010f4: s_barrier_signal -1
    dd 0xd44a0000, 0x02020080    ; 010f8: v_cmp_eq_u32_e64 s0, 0, v0
    dd 0xbf94ffff    ; 01100: s_barrier_wait 0xffff
    dd 0xbe812000    ; 01104: s_and_saveexec_b32 s1, s0
    dd 0xbfa50008    ; 01108: s_cbranch_execz 8
    dd 0x7e020280    ; 0110c: v_mov_b32_e32 v1, 0
    dd 0x8c028721    ; 01110: s_or_b32 s2, s33, 7
    dd 0xbf88ff83    ; 01114: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e040202    ; 01118: v_mov_b32_e32 v2, s2
    dd 0xbf880f9f    ; 0111c: s_wait_alu depctr_va_vdst(0)
    dd 0xee0fc02c, 0x01080000, 0x00000001    ; 01120: global_atomic_inc_u32 v1, v2, s[44:45] scope:SCOPE_DEV
    dd 0xbfc50000    ; 0112c: s_wait_xcnt 0x0
    dd 0x8c7e017e    ; 01130: s_or_b32 exec_lo, exec_lo, s1
    dd 0xbf07804d    ; 01134: s_cmp_lg_u32 s77, 0
    dd 0xbfa10002    ; 01138: s_cbranch_scc0 2
    dd 0xbfb60003    ; 0113c: s_sendmsg sendmsg(MSG_DEALLOC_VGPRS)
    dd 0xbfb00000    ; 01140: s_endpgm
    dd 0xbe812000    ; 01144: s_and_saveexec_b32 s1, s0
    dd 0xbfa50018    ; 01148: s_cbranch_execz 24
    dd 0xbf88ff83    ; 0114c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e020280    ; 01150: v_mov_b32_e32 v1, 0
    dd 0xbf880f9f    ; 01154: s_wait_alu depctr_va_vdst(0)
    dd 0xee05002c, 0x00080002, 0x00000001    ; 01158: global_load_b32 v2, v1, s[44:45] scope:SCOPE_DEV
    dd 0xbfc00000    ; 01164: s_wait_loadcnt 0x0
    dd 0x7c960421    ; 01168: v_cmp_le_u32_e32 vcc_lo, s33, v2
    dd 0xbfa40008    ; 0116c: s_cbranch_vccnz 8
    dd 0xbf830000    ; 01170: s_sleep 0
    dd 0xbf880f9f    ; 01174: s_wait_alu depctr_va_vdst(0)
    dd 0xee05002c, 0x00080002, 0x00000001    ; 01178: global_load_b32 v2, v1, s[44:45] scope:SCOPE_DEV
    dd 0xbfc00000    ; 01184: s_wait_loadcnt 0x0
    dd 0x7c980421    ; 01188: v_cmp_gt_u32_e32 vcc_lo, s33, v2
    dd 0xbfa4fff8    ; 0118c: s_cbranch_vccnz 65528
    dd 0x8c028721    ; 01190: s_or_b32 s2, s33, 7
    dd 0xbf870009    ; 01194: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x7e040202    ; 01198: v_mov_b32_e32 v2, s2
    dd 0xbf880f9f    ; 0119c: s_wait_alu depctr_va_vdst(0)
    dd 0xee0fc02c, 0x01080000, 0x00000001    ; 011a0: global_atomic_inc_u32 v1, v2, s[44:45] scope:SCOPE_DEV
    dd 0xbfc50000    ; 011ac: s_wait_xcnt 0x0
    dd 0x8c7e017e    ; 011b0: s_or_b32 exec_lo, exec_lo, s1
    dd 0xbfc60000    ; 011b4: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 011b8: s_barrier_signal -1
    dd 0x7e000000    ; 011bc: v_nop
    dd 0x32120084    ; 011c0: v_lshrrev_b32_e32 v9, 4, v0
    dd 0xbf870001    ; 011c4: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd6560015, 0x01310709    ; 011c8: v_lshl_or_b32 v21, v9, 3, s76
    dd 0xbf94ffff    ; 011d0: s_barrier_wait 0xffff
    dd 0xbfc10000    ; 011d4: s_wait_storecnt 0x0
    dd 0xee0ac07c, 0x00040000, 0x00000000    ; 011d8: global_inv scope:SCOPE_SE
    dd 0xbfc00000    ; 011e4: s_wait_loadcnt 0x0
    dd 0xbeb9007e    ; 011e8: s_mov_b32 s57, exec_lo
    dd 0x7d982a34    ; 011ec: v_cmpx_gt_u32_e32 s52, v21
    dd 0xbfa50711    ; 011f0: s_cbranch_execz 1809
    dd 0xca1000ff, 0x1a1a0080, 0xff7fffff    ; 011f4: v_dual_mov_b32 v26, 0xff7fffff :: v_dual_mov_b32 v27, 0
    dd 0xcf208080, 0x00000080, 0x13000017    ; 01200: v_dual_mov_b32 v23, 0 :: v_dual_mov_b32 v19, 0
    dd 0xcf208080, 0x00000080, 0x0b00000f    ; 0120c: v_dual_mov_b32 v15, 0 :: v_dual_mov_b32 v11, 0
    dd 0xca100080, 0x071c0080    ; 01218: v_dual_mov_b32 v7, 0 :: v_dual_mov_b32 v28, 0
    dd 0xcf208080, 0x00000080, 0x14000018    ; 01220: v_dual_mov_b32 v24, 0 :: v_dual_mov_b32 v20, 0
    dd 0xcf208080, 0x00000080, 0x0c000010    ; 0122c: v_dual_mov_b32 v16, 0 :: v_dual_mov_b32 v12, 0
    dd 0xbe8100ff, 0xff7fffff    ; 01238: s_mov_b32 s1, 0xff7fffff
    dd 0xbf8704d9    ; 01240: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_4) | instid1(SALU_CYCLE_1)
    dd 0xcf208080, 0x00000001, 0x16000008    ; 01244: v_dual_mov_b32 v8, 0 :: v_dual_mov_b32 v22, s1
    dd 0xbe8100ff, 0xff7fffff    ; 01250: s_mov_b32 s1, 0xff7fffff
    dd 0xbf88ff83    ; 01258: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf208001, 0x00000001, 0x0e000012    ; 0125c: v_dual_mov_b32 v18, s1 :: v_dual_mov_b32 v14, s1
    dd 0xbe8100ff, 0xff7fffff    ; 01268: s_mov_b32 s1, 0xff7fffff
    dd 0xcf208001, 0x00000001, 0x0600000a    ; 01270: v_dual_mov_b32 v10, s1 :: v_dual_mov_b32 v6, s1
    dd 0xbe81007e    ; 0127c: s_mov_b32 s1, exec_lo
    dd 0x7d98228c    ; 01280: v_cmpx_gt_u32_e32 12, v17
    dd 0xbfa50023    ; 01284: s_cbranch_execz 35
    dd 0xd72c0002, 0x0201ff15, 0x00000180    ; 01288: v_mul_lo_u32 v2, v21, 0x180
    dd 0x9602ff34, 0x00000600    ; 01294: s_mul_i32 s2, s52, 0x600
    dd 0x7e060280    ; 0129c: v_mov_b32_e32 v3, 0
    dd 0xbe830080    ; 012a0: s_mov_b32 s3, 0
    dd 0xbf870009    ; 012a4: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xa982022a    ; 012a8: s_add_nc_u64 s[2:3], s[42:43], s[2:3]
    dd 0xbf870481    ; 012ac: s_delay_alu instid0(VALU_DEP_1) | instid1(SALU_CYCLE_1)
    dd 0xd6520004, 0x00090502    ; 012b0: v_lshl_add_u64 v[4:5], v[2:3], 2, s[2:3]
    dd 0x30042287    ; 012b8: v_lshlrev_b32_e32 v2, 7, v17
    dd 0xbf870001    ; 012bc: s_delay_alu instid0(VALU_DEP_1)
    dd 0x50040504    ; 012c0: v_add_nc_u64_e32 v[2:3], v[4:5], v[2:3]
    dd 0xbf880f9f    ; 012c4: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850005    ; 012c8: s_clause 0x5
    dd 0xee05807c, 0x0000001a, 0x00000002    ; 012cc: global_load_b96 v[26:28], v[2:3], off
    dd 0xee05807c, 0x00000016, 0x00001002    ; 012d8: global_load_b96 v[22:24], v[2:3], off offset:16
    dd 0xee05807c, 0x00000012, 0x00002002    ; 012e4: global_load_b96 v[18:20], v[2:3], off offset:32
    dd 0xee05807c, 0x0000000e, 0x00003002    ; 012f0: global_load_b96 v[14:16], v[2:3], off offset:48
    dd 0xee05807c, 0x0000000a, 0x00004002    ; 012fc: global_load_b96 v[10:12], v[2:3], off offset:64
    dd 0xee05807c, 0x00000006, 0x00005002    ; 01308: global_load_b96 v[6:8], v[2:3], off offset:80
    dd 0xbfc50000    ; 01314: s_wait_xcnt 0x0
    dd 0x8c7e017e    ; 01318: s_or_b32 exec_lo, exec_lo, s1
    dd 0xbfc00003    ; 0131c: s_wait_loadcnt 0x3
    dd 0x7e0202fa, 0xff016112    ; 01320: v_mov_b32_dpp v1, v18 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbfc00002    ; 01328: s_wait_loadcnt 0x2
    dd 0xbf88ff83    ; 0132c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e0402fa, 0xff01610e    ; 01330: v_mov_b32_dpp v2, v14 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbfc00001    ; 01338: s_wait_loadcnt 0x1
    dd 0x7e0602fa, 0xff01610a    ; 0133c: v_mov_b32_dpp v3, v10 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbfc00000    ; 01344: s_wait_loadcnt 0x0
    dd 0x7e0802fa, 0xff016106    ; 01348: v_mov_b32_dpp v4, v6 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0x7e0a02fa, 0xff01611a    ; 01350: v_mov_b32_dpp v5, v26 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0x7e3202fa, 0xff016116    ; 01358: v_mov_b32_dpp v25, v22 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0x363a0081    ; 01360: v_and_b32_e32 v29, 1, v0
    dd 0x363c0082    ; 01364: v_and_b32_e32 v30, 2, v0
    dd 0x363e0084    ; 01368: v_and_b32_e32 v31, 4, v0
    dd 0x7c982288    ; 0136c: v_cmp_gt_u32_e32 vcc_lo, 8, v17
    dd 0xd4410001, 0x020224c1    ; 01370: v_cmp_lt_i32_e64 s1, -1, v18
    dd 0xd41d0002, 0x02022480    ; 01378: v_cmp_neq_f32_e64 s2, 0, v18
    dd 0xd4410003, 0x02021cc1    ; 01380: v_cmp_lt_i32_e64 s3, -1, v14
    dd 0xd41d0004, 0x02021c80    ; 01388: v_cmp_neq_f32_e64 s4, 0, v14
    dd 0xd4410005, 0x020214c1    ; 01390: v_cmp_lt_i32_e64 s5, -1, v10
    dd 0xd41d0006, 0x02021480    ; 01398: v_cmp_neq_f32_e64 s6, 0, v10
    dd 0xd4410007, 0x02020cc1    ; 013a0: v_cmp_lt_i32_e64 s7, -1, v6
    dd 0xd41d0008, 0x02020c80    ; 013a8: v_cmp_neq_f32_e64 s8, 0, v6
    dd 0xd4410009, 0x020234c1    ; 013b0: v_cmp_lt_i32_e64 s9, -1, v26
    dd 0xd441000a, 0x02022cc1    ; 013b8: v_cmp_lt_i32_e64 s10, -1, v22
    dd 0xd41d000b, 0x02022c80    ; 013c0: v_cmp_neq_f32_e64 s11, 0, v22
    dd 0xd41d000c, 0x02023480    ; 013c8: v_cmp_neq_f32_e64 s12, 0, v26
    dd 0xd44a000d, 0x02023a80    ; 013d0: v_cmp_eq_u32_e64 s13, 0, v29
    dd 0xd44a000e, 0x02023c80    ; 013d8: v_cmp_eq_u32_e64 s14, 0, v30
    dd 0xd44a000f, 0x02023e80    ; 013e0: v_cmp_eq_u32_e64 s15, 0, v31
    dd 0xd501001d, 0x00058281    ; 013e8: v_cndmask_b32_e64 v29, 1, -1, s1
    dd 0xd501001e, 0x000d8281    ; 013f0: v_cndmask_b32_e64 v30, 1, -1, s3
    dd 0xd501001f, 0x00158281    ; 013f8: v_cndmask_b32_e64 v31, 1, -1, s5
    dd 0xd5010020, 0x001d8281    ; 01400: v_cndmask_b32_e64 v32, 1, -1, s7
    dd 0xd5010021, 0x00298281    ; 01408: v_cndmask_b32_e64 v33, 1, -1, s10
    dd 0xd5010022, 0x00258281    ; 01410: v_cndmask_b32_e64 v34, 1, -1, s9
    dd 0x4a3a251d    ; 01418: v_add_nc_u32_e32 v29, v29, v18
    dd 0x4a3c1d1e    ; 0141c: v_add_nc_u32_e32 v30, v30, v14
    dd 0x4a3e151f    ; 01420: v_add_nc_u32_e32 v31, v31, v10
    dd 0x4a400d20    ; 01424: v_add_nc_u32_e32 v32, v32, v6
    dd 0x4a443522    ; 01428: v_add_nc_u32_e32 v34, v34, v26
    dd 0xbe8100ff, 0x80000001    ; 0142c: s_mov_b32 s1, 0x80000001
    dd 0xbf870249    ; 01434: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_3) | instid1(VALU_DEP_4)
    dd 0xcf409121, 0x00160001, 0x1d021d21    ; 01438: v_dual_add_nc_u32 v33, v33, v22 :: v_dual_cndmask_b32 v29, s1, v29, s2
    dd 0xd501001e, 0x00123cff, 0x80000001    ; 01444: v_cndmask_b32_e64 v30, 0x80000001, v30, s4
    dd 0xd501001f, 0x001a3eff, 0x80000001    ; 01450: v_cndmask_b32_e64 v31, 0x80000001, v31, s6
    dd 0xd5010020, 0x002240ff, 0x80000001    ; 0145c: v_cndmask_b32_e64 v32, 0x80000001, v32, s8
    dd 0xd5010021, 0x002e42ff, 0x80000001    ; 01468: v_cndmask_b32_e64 v33, 0x80000001, v33, s11
    dd 0xd5010022, 0x003244ff, 0x80000001    ; 01474: v_cndmask_b32_e64 v34, 0x80000001, v34, s12
    dd 0xcf24911d, 0x0d12011d, 0x240e1223    ; 01480: v_dual_cndmask_b32 v35, v29, v18, s13 :: v_dual_cndmask_b32 v36, v29, v18, s14
    dd 0xcf24911d, 0x0f12011d, 0x1d6a1225    ; 0148c: v_dual_cndmask_b32 v37, v29, v18, s15 :: v_dual_cndmask_b32 v29, v29, v18, vcc_lo
    dd 0xcf24911e, 0x0d0e011e, 0x270e0e26    ; 01498: v_dual_cndmask_b32 v38, v30, v14, s13 :: v_dual_cndmask_b32 v39, v30, v14, s14
    dd 0xcf24911e, 0x0f0e011e, 0x1e6a0e28    ; 014a4: v_dual_cndmask_b32 v40, v30, v14, s15 :: v_dual_cndmask_b32 v30, v30, v14, vcc_lo
    dd 0xcf24911f, 0x0d0a011f, 0x2a0e0a29    ; 014b0: v_dual_cndmask_b32 v41, v31, v10, s13 :: v_dual_cndmask_b32 v42, v31, v10, s14
    dd 0xcf24911f, 0x0f0a011f, 0x1f6a0a2b    ; 014bc: v_dual_cndmask_b32 v43, v31, v10, s15 :: v_dual_cndmask_b32 v31, v31, v10, vcc_lo
    dd 0xcf249120, 0x0d060120, 0x2d0e062c    ; 014c8: v_dual_cndmask_b32 v44, v32, v6, s13 :: v_dual_cndmask_b32 v45, v32, v6, s14
    dd 0xcf249120, 0x0f060120, 0x206a062e    ; 014d4: v_dual_cndmask_b32 v46, v32, v6, s15 :: v_dual_cndmask_b32 v32, v32, v6, vcc_lo
    dd 0xcf249122, 0x0d1a0122, 0x300e1a2f    ; 014e0: v_dual_cndmask_b32 v47, v34, v26, s13 :: v_dual_cndmask_b32 v48, v34, v26, s14
    dd 0xd5010031, 0x003e3522    ; 014ec: v_cndmask_b32_e64 v49, v34, v26, s15
    dd 0xcf249121, 0x0d160121, 0x330e1632    ; 014f4: v_dual_cndmask_b32 v50, v33, v22, s13 :: v_dual_cndmask_b32 v51, v33, v22, s14
    dd 0xcf249121, 0x0f160121, 0x216a1634    ; 01500: v_dual_cndmask_b32 v52, v33, v22, s15 :: v_dual_cndmask_b32 v33, v33, v22, vcc_lo
    dd 0x02443522    ; 0150c: v_cndmask_b32_e32 v34, v34, v26, vcc_lo
    dd 0x7c220323    ; 01510: v_cmp_lt_f32_e32 vcc_lo, v35, v1
    dd 0xd4110001, 0x02020326    ; 01514: v_cmp_lt_f32_e64 s1, v38, v1
    dd 0xd4110002, 0x02020523    ; 0151c: v_cmp_lt_f32_e64 s2, v35, v2
    dd 0xd4110003, 0x02020b2f    ; 01524: v_cmp_lt_f32_e64 s3, v47, v5
    dd 0xd4110004, 0x02020b32    ; 0152c: v_cmp_lt_f32_e64 s4, v50, v5
    dd 0xd4110005, 0x02020b23    ; 01534: v_cmp_lt_f32_e64 s5, v35, v5
    dd 0xd4110006, 0x02020b26    ; 0153c: v_cmp_lt_f32_e64 s6, v38, v5
    dd 0xd4110007, 0x02020b29    ; 01544: v_cmp_lt_f32_e64 s7, v41, v5
    dd 0xd4110008, 0x02020b2c    ; 0154c: v_cmp_lt_f32_e64 s8, v44, v5
    dd 0xd4110009, 0x0202332f    ; 01554: v_cmp_lt_f32_e64 s9, v47, v25
    dd 0xd411000a, 0x02023332    ; 0155c: v_cmp_lt_f32_e64 s10, v50, v25
    dd 0xd411000b, 0x02023323    ; 01564: v_cmp_lt_f32_e64 s11, v35, v25
    dd 0xd411000c, 0x02023326    ; 0156c: v_cmp_lt_f32_e64 s12, v38, v25
    dd 0xd411000d, 0x02023329    ; 01574: v_cmp_lt_f32_e64 s13, v41, v25
    dd 0xd411000e, 0x0202032f    ; 0157c: v_cmp_lt_f32_e64 s14, v47, v1
    dd 0xd411000f, 0x02020332    ; 01584: v_cmp_lt_f32_e64 s15, v50, v1
    dd 0xd4110010, 0x0202052f    ; 0158c: v_cmp_lt_f32_e64 s16, v47, v2
    dd 0xd4110011, 0x02020532    ; 01594: v_cmp_lt_f32_e64 s17, v50, v2
    dd 0xd4110012, 0x0202072f    ; 0159c: v_cmp_lt_f32_e64 s18, v47, v3
    dd 0xd4110013, 0x02020732    ; 015a4: v_cmp_lt_f32_e64 s19, v50, v3
    dd 0xd4110014, 0x0202092f    ; 015ac: v_cmp_lt_f32_e64 s20, v47, v4
    dd 0xd5010004, 0x01a90280    ; 015b4: v_cndmask_b32_e64 v4, 0, 1, vcc_lo
    dd 0xd5010003, 0x00110481    ; 015bc: v_cndmask_b32_e64 v3, 1, 2, s4
    dd 0xd5010002, 0x00150682    ; 015c4: v_cndmask_b32_e64 v2, 2, 3, s5
    dd 0xd5010005, 0x00190883    ; 015cc: v_cndmask_b32_e64 v5, 3, 4, s6
    dd 0xd5010019, 0x001d0a84    ; 015d4: v_cndmask_b32_e64 v25, 4, 5, s7
    dd 0xd5010001, 0x00210c85    ; 015dc: v_cndmask_b32_e64 v1, 5, 6, s8
    dd 0xd5010023, 0x00250280    ; 015e4: v_cndmask_b32_e64 v35, 0, 1, s9
    dd 0xd5010026, 0x00290280    ; 015ec: v_cndmask_b32_e64 v38, 0, 1, s10
    dd 0xd5010029, 0x00310280    ; 015f4: v_cndmask_b32_e64 v41, 0, 1, s12
    dd 0xd501002c, 0x00390280    ; 015fc: v_cndmask_b32_e64 v44, 0, 1, s14
    dd 0xd501002f, 0x00450280    ; 01604: v_cndmask_b32_e64 v47, 0, 1, s17
    dd 0xd5010032, 0x00490280    ; 0160c: v_cndmask_b32_e64 v50, 0, 1, s18
    dd 0xd5207c23, 0x000e4680    ; 01614: v_add_co_ci_u32_e64 v35, null, 0, v35, s3
    dd 0xd5207c35, 0x002e0480    ; 0161c: v_add_co_ci_u32_e64 v53, null, 0, v2, s11
    dd 0xd5207c02, 0x00363280    ; 01624: v_add_co_ci_u32_e64 v2, null, 0, v25, s13
    dd 0xd5207c19, 0x003e4d03    ; 0162c: v_add_co_ci_u32_e64 v25, null, v3, v38, s15
    dd 0xd5207c03, 0x00065305    ; 01634: v_add_co_ci_u32_e64 v3, null, v5, v41, s1
    dd 0xd5207c23, 0x00425923    ; 0163c: v_add_co_ci_u32_e64 v35, null, v35, v44, s16
    dd 0xd5207c04, 0x000a0935    ; 01644: v_add_co_ci_u32_e64 v4, null, v53, v4, s2
    dd 0xbf870194    ; 0164c: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd5207c05, 0x004e5f19    ; 01650: v_add_co_ci_u32_e64 v5, null, v25, v47, s19
    dd 0xd5207c19, 0x00526523    ; 01658: v_add_co_ci_u32_e64 v25, null, v35, v50, s20
    dd 0xbf880f9f    ; 01660: s_wait_alu depctr_va_vdst(0)
    dd 0x7e4602fa, 0xff01621a    ; 01664: v_mov_b32_dpp v35, v26 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0x7e4c02fa, 0xff016216    ; 0166c: v_mov_b32_dpp v38, v22 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0x7e5202fa, 0xff016212    ; 01674: v_mov_b32_dpp v41, v18 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0x7e5802fa, 0xff01620e    ; 0167c: v_mov_b32_dpp v44, v14 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0x7e5e02fa, 0xff01620a    ; 01684: v_mov_b32_dpp v47, v10 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0x7e6402fa, 0xff016206    ; 0168c: v_mov_b32_dpp v50, v6 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0x7e6a02fa, 0xff01631a    ; 01694: v_mov_b32_dpp v53, v26 row_xmask:3 row_mask:0xf bank_mask:0xf
    dd 0x7e6c02fa, 0xff016316    ; 0169c: v_mov_b32_dpp v54, v22 row_xmask:3 row_mask:0xf bank_mask:0xf
    dd 0x7e6e02fa, 0xff016312    ; 016a4: v_mov_b32_dpp v55, v18 row_xmask:3 row_mask:0xf bank_mask:0xf
    dd 0x7e7002fa, 0xff01630e    ; 016ac: v_mov_b32_dpp v56, v14 row_xmask:3 row_mask:0xf bank_mask:0xf
    dd 0x7e7202fa, 0xff01630a    ; 016b4: v_mov_b32_dpp v57, v10 row_xmask:3 row_mask:0xf bank_mask:0xf
    dd 0x7e7402fa, 0xff016306    ; 016bc: v_mov_b32_dpp v58, v6 row_xmask:3 row_mask:0xf bank_mask:0xf
    dd 0x7c224730    ; 016c4: v_cmp_lt_f32_e32 vcc_lo, v48, v35
    dd 0xd4110001, 0x02024733    ; 016c8: v_cmp_lt_f32_e64 s1, v51, v35
    dd 0xd4110002, 0x02024724    ; 016d0: v_cmp_lt_f32_e64 s2, v36, v35
    dd 0xd4110003, 0x02024727    ; 016d8: v_cmp_lt_f32_e64 s3, v39, v35
    dd 0xd4110004, 0x0202472a    ; 016e0: v_cmp_lt_f32_e64 s4, v42, v35
    dd 0xd4110005, 0x0202472d    ; 016e8: v_cmp_lt_f32_e64 s5, v45, v35
    dd 0xd4110006, 0x02024d30    ; 016f0: v_cmp_lt_f32_e64 s6, v48, v38
    dd 0xd4110007, 0x02024d33    ; 016f8: v_cmp_lt_f32_e64 s7, v51, v38
    dd 0xd4110008, 0x02024d24    ; 01700: v_cmp_lt_f32_e64 s8, v36, v38
    dd 0xd4110009, 0x02024d27    ; 01708: v_cmp_lt_f32_e64 s9, v39, v38
    dd 0xd411000a, 0x02024d2a    ; 01710: v_cmp_lt_f32_e64 s10, v42, v38
    dd 0xd411000b, 0x02025330    ; 01718: v_cmp_lt_f32_e64 s11, v48, v41
    dd 0xd411000c, 0x02025333    ; 01720: v_cmp_lt_f32_e64 s12, v51, v41
    dd 0xd411000d, 0x02025324    ; 01728: v_cmp_lt_f32_e64 s13, v36, v41
    dd 0xd411000e, 0x02025327    ; 01730: v_cmp_lt_f32_e64 s14, v39, v41
    dd 0xd411000f, 0x02025930    ; 01738: v_cmp_lt_f32_e64 s15, v48, v44
    dd 0xd4110010, 0x02025933    ; 01740: v_cmp_lt_f32_e64 s16, v51, v44
    dd 0xd4110011, 0x02025924    ; 01748: v_cmp_lt_f32_e64 s17, v36, v44
    dd 0xd4110012, 0x02025f30    ; 01750: v_cmp_lt_f32_e64 s18, v48, v47
    dd 0xd4110013, 0x02025f33    ; 01758: v_cmp_lt_f32_e64 s19, v51, v47
    dd 0xd4110014, 0x02026530    ; 01760: v_cmp_lt_f32_e64 s20, v48, v50
    dd 0xd4110015, 0x02026b30    ; 01768: v_cmp_lt_f32_e64 s21, v48, v53
    dd 0xd4110016, 0x02026b33    ; 01770: v_cmp_lt_f32_e64 s22, v51, v53
    dd 0xd4110017, 0x02026b24    ; 01778: v_cmp_lt_f32_e64 s23, v36, v53
    dd 0xd4110018, 0x02026b27    ; 01780: v_cmp_lt_f32_e64 s24, v39, v53
    dd 0xd4110019, 0x02026b2a    ; 01788: v_cmp_lt_f32_e64 s25, v42, v53
    dd 0xd411001a, 0x02026b2d    ; 01790: v_cmp_lt_f32_e64 s26, v45, v53
    dd 0xd411001b, 0x02026d30    ; 01798: v_cmp_lt_f32_e64 s27, v48, v54
    dd 0xd411001c, 0x02026d33    ; 017a0: v_cmp_lt_f32_e64 s28, v51, v54
    dd 0xd411001d, 0x02026d24    ; 017a8: v_cmp_lt_f32_e64 s29, v36, v54
    dd 0xd411001e, 0x02026d27    ; 017b0: v_cmp_lt_f32_e64 s30, v39, v54
    dd 0xd411001f, 0x02026d2a    ; 017b8: v_cmp_lt_f32_e64 s31, v42, v54
    dd 0xd4110021, 0x02026f30    ; 017c0: v_cmp_lt_f32_e64 s33, v48, v55
    dd 0xd4110022, 0x02026f33    ; 017c8: v_cmp_lt_f32_e64 s34, v51, v55
    dd 0xd4110023, 0x02026f24    ; 017d0: v_cmp_lt_f32_e64 s35, v36, v55
    dd 0xd4110024, 0x02026f27    ; 017d8: v_cmp_lt_f32_e64 s36, v39, v55
    dd 0xd4110025, 0x02027130    ; 017e0: v_cmp_lt_f32_e64 s37, v48, v56
    dd 0xd4110026, 0x02027133    ; 017e8: v_cmp_lt_f32_e64 s38, v51, v56
    dd 0xd4110027, 0x02027124    ; 017f0: v_cmp_lt_f32_e64 s39, v36, v56
    dd 0xd4110028, 0x02027330    ; 017f8: v_cmp_lt_f32_e64 s40, v48, v57
    dd 0xd4110029, 0x02027333    ; 01800: v_cmp_lt_f32_e64 s41, v51, v57
    dd 0xd411002a, 0x02027530    ; 01808: v_cmp_lt_f32_e64 s42, v48, v58
    dd 0xd5010023, 0x01a90280    ; 01810: v_cndmask_b32_e64 v35, 0, 1, vcc_lo
    dd 0xd5010024, 0x00050280    ; 01818: v_cndmask_b32_e64 v36, 0, 1, s1
    dd 0xd5010026, 0x00090280    ; 01820: v_cndmask_b32_e64 v38, 0, 1, s2
    dd 0xd5010027, 0x000d0280    ; 01828: v_cndmask_b32_e64 v39, 0, 1, s3
    dd 0xd5010029, 0x00110280    ; 01830: v_cndmask_b32_e64 v41, 0, 1, s4
    dd 0xd501002a, 0x00150280    ; 01838: v_cndmask_b32_e64 v42, 0, 1, s5
    dd 0xd501002c, 0x002d0280    ; 01840: v_cndmask_b32_e64 v44, 0, 1, s11
    dd 0xd501002d, 0x00310280    ; 01848: v_cndmask_b32_e64 v45, 0, 1, s12
    dd 0xd501002f, 0x00350280    ; 01850: v_cndmask_b32_e64 v47, 0, 1, s13
    dd 0xd5010030, 0x00390280    ; 01858: v_cndmask_b32_e64 v48, 0, 1, s14
    dd 0xd5010032, 0x00490280    ; 01860: v_cndmask_b32_e64 v50, 0, 1, s18
    dd 0xd5010033, 0x004d0280    ; 01868: v_cndmask_b32_e64 v51, 0, 1, s19
    dd 0xd5010035, 0x00550280    ; 01870: v_cndmask_b32_e64 v53, 0, 1, s21
    dd 0xd5010036, 0x005d0280    ; 01878: v_cndmask_b32_e64 v54, 0, 1, s23
    dd 0xd5010037, 0x00650280    ; 01880: v_cndmask_b32_e64 v55, 0, 1, s25
    dd 0xd5010038, 0x00710280    ; 01888: v_cndmask_b32_e64 v56, 0, 1, s28
    dd 0xd5010039, 0x00790280    ; 01890: v_cndmask_b32_e64 v57, 0, 1, s30
    dd 0xd501003a, 0x00850280    ; 01898: v_cndmask_b32_e64 v58, 0, 1, s33
    dd 0xd501003b, 0x008d0280    ; 018a0: v_cndmask_b32_e64 v59, 0, 1, s35
    dd 0xd501003c, 0x00990280    ; 018a8: v_cndmask_b32_e64 v60, 0, 1, s38
    dd 0xd501003d, 0x00a10280    ; 018b0: v_cndmask_b32_e64 v61, 0, 1, s40
    dd 0xd5207c19, 0x001a4719    ; 018b8: v_add_co_ci_u32_e64 v25, null, v25, v35, s6
    dd 0xd5207c05, 0x001e4905    ; 018c0: v_add_co_ci_u32_e64 v5, null, v5, v36, s7
    dd 0xd5207c04, 0x00224d04    ; 018c8: v_add_co_ci_u32_e64 v4, null, v4, v38, s8
    dd 0xd5207c03, 0x00264f03    ; 018d0: v_add_co_ci_u32_e64 v3, null, v3, v39, s9
    dd 0xd5207c02, 0x002a5302    ; 018d8: v_add_co_ci_u32_e64 v2, null, v2, v41, s10
    dd 0xd5207c01, 0x006a5501    ; 018e0: v_add_co_ci_u32_e64 v1, null, v1, v42, s26
    dd 0xd5207c19, 0x003e5919    ; 018e8: v_add_co_ci_u32_e64 v25, null, v25, v44, s15
    dd 0xd5207c05, 0x00425b05    ; 018f0: v_add_co_ci_u32_e64 v5, null, v5, v45, s16
    dd 0xd5207c04, 0x00465f04    ; 018f8: v_add_co_ci_u32_e64 v4, null, v4, v47, s17
    dd 0xd5207c03, 0x00626103    ; 01900: v_add_co_ci_u32_e64 v3, null, v3, v48, s24
    dd 0xd5207c02, 0x007e6f02    ; 01908: v_add_co_ci_u32_e64 v2, null, v2, v55, s31
    dd 0xd5207c19, 0x00526519    ; 01910: v_add_co_ci_u32_e64 v25, null, v25, v50, s20
    dd 0xd5207c05, 0x005a6705    ; 01918: v_add_co_ci_u32_e64 v5, null, v5, v51, s22
    dd 0xd5207c04, 0x00766d04    ; 01920: v_add_co_ci_u32_e64 v4, null, v4, v54, s29
    dd 0xd5207c03, 0x00927303    ; 01928: v_add_co_ci_u32_e64 v3, null, v3, v57, s36
    dd 0xbf870214    ; 01930: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd5207c19, 0x006e6b19    ; 01934: v_add_co_ci_u32_e64 v25, null, v25, v53, s27
    dd 0xd5207c05, 0x008a7105    ; 0193c: v_add_co_ci_u32_e64 v5, null, v5, v56, s34
    dd 0xbf870194    ; 01944: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd5207c04, 0x009e7704    ; 01948: v_add_co_ci_u32_e64 v4, null, v4, v59, s39
    dd 0xd5207c19, 0x00967519    ; 01950: v_add_co_ci_u32_e64 v25, null, v25, v58, s37
    dd 0xbf870113    ; 01958: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5207c05, 0x00a67905    ; 0195c: v_add_co_ci_u32_e64 v5, null, v5, v60, s41
    dd 0xd5207c19, 0x00aa7b19    ; 01964: v_add_co_ci_u32_e64 v25, null, v25, v61, s42
    dd 0xbf880f9f    ; 0196c: s_wait_alu depctr_va_vdst(0)
    dd 0x7e4602fa, 0xff01641a    ; 01970: v_mov_b32_dpp v35, v26 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0x7e4802fa, 0xff016416    ; 01978: v_mov_b32_dpp v36, v22 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0x7e4c02fa, 0xff016412    ; 01980: v_mov_b32_dpp v38, v18 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0x7e4e02fa, 0xff01640e    ; 01988: v_mov_b32_dpp v39, v14 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0x7e5202fa, 0xff01640a    ; 01990: v_mov_b32_dpp v41, v10 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0x7e5402fa, 0xff016406    ; 01998: v_mov_b32_dpp v42, v6 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0x7e5802fa, 0xff01651a    ; 019a0: v_mov_b32_dpp v44, v26 row_xmask:5 row_mask:0xf bank_mask:0xf
    dd 0x7e5a02fa, 0xff016516    ; 019a8: v_mov_b32_dpp v45, v22 row_xmask:5 row_mask:0xf bank_mask:0xf
    dd 0x7e5e02fa, 0xff016512    ; 019b0: v_mov_b32_dpp v47, v18 row_xmask:5 row_mask:0xf bank_mask:0xf
    dd 0x7e6002fa, 0xff01650e    ; 019b8: v_mov_b32_dpp v48, v14 row_xmask:5 row_mask:0xf bank_mask:0xf
    dd 0x7e6402fa, 0xff01650a    ; 019c0: v_mov_b32_dpp v50, v10 row_xmask:5 row_mask:0xf bank_mask:0xf
    dd 0x7e6602fa, 0xff016506    ; 019c8: v_mov_b32_dpp v51, v6 row_xmask:5 row_mask:0xf bank_mask:0xf
    dd 0x7c224731    ; 019d0: v_cmp_lt_f32_e32 vcc_lo, v49, v35
    dd 0xd4110001, 0x02024734    ; 019d4: v_cmp_lt_f32_e64 s1, v52, v35
    dd 0xd4110002, 0x02024725    ; 019dc: v_cmp_lt_f32_e64 s2, v37, v35
    dd 0xd4110003, 0x02024728    ; 019e4: v_cmp_lt_f32_e64 s3, v40, v35
    dd 0xd4110004, 0x0202472b    ; 019ec: v_cmp_lt_f32_e64 s4, v43, v35
    dd 0xd4110005, 0x0202472e    ; 019f4: v_cmp_lt_f32_e64 s5, v46, v35
    dd 0xd4110006, 0x02024931    ; 019fc: v_cmp_lt_f32_e64 s6, v49, v36
    dd 0xd4110007, 0x02024934    ; 01a04: v_cmp_lt_f32_e64 s7, v52, v36
    dd 0xd4110008, 0x02024925    ; 01a0c: v_cmp_lt_f32_e64 s8, v37, v36
    dd 0xd4110009, 0x02024928    ; 01a14: v_cmp_lt_f32_e64 s9, v40, v36
    dd 0xd411000a, 0x0202492b    ; 01a1c: v_cmp_lt_f32_e64 s10, v43, v36
    dd 0xd411000b, 0x02024d31    ; 01a24: v_cmp_lt_f32_e64 s11, v49, v38
    dd 0xd411000c, 0x02024d34    ; 01a2c: v_cmp_lt_f32_e64 s12, v52, v38
    dd 0xd411000d, 0x02024d25    ; 01a34: v_cmp_lt_f32_e64 s13, v37, v38
    dd 0xd411000e, 0x02024d28    ; 01a3c: v_cmp_lt_f32_e64 s14, v40, v38
    dd 0xd411000f, 0x02024f31    ; 01a44: v_cmp_lt_f32_e64 s15, v49, v39
    dd 0xd4110010, 0x02024f34    ; 01a4c: v_cmp_lt_f32_e64 s16, v52, v39
    dd 0xd4110011, 0x02024f25    ; 01a54: v_cmp_lt_f32_e64 s17, v37, v39
    dd 0xd4110012, 0x02025331    ; 01a5c: v_cmp_lt_f32_e64 s18, v49, v41
    dd 0xd4110013, 0x02025334    ; 01a64: v_cmp_lt_f32_e64 s19, v52, v41
    dd 0xd4110014, 0x02025531    ; 01a6c: v_cmp_lt_f32_e64 s20, v49, v42
    dd 0xd4110015, 0x02025931    ; 01a74: v_cmp_lt_f32_e64 s21, v49, v44
    dd 0xd4110016, 0x02025934    ; 01a7c: v_cmp_lt_f32_e64 s22, v52, v44
    dd 0xd4110017, 0x02025925    ; 01a84: v_cmp_lt_f32_e64 s23, v37, v44
    dd 0xd4110018, 0x02025928    ; 01a8c: v_cmp_lt_f32_e64 s24, v40, v44
    dd 0xd4110019, 0x0202592b    ; 01a94: v_cmp_lt_f32_e64 s25, v43, v44
    dd 0xd411001a, 0x0202592e    ; 01a9c: v_cmp_lt_f32_e64 s26, v46, v44
    dd 0xd411001b, 0x02025b31    ; 01aa4: v_cmp_lt_f32_e64 s27, v49, v45
    dd 0xd411001c, 0x02025b34    ; 01aac: v_cmp_lt_f32_e64 s28, v52, v45
    dd 0xd411001d, 0x02025b25    ; 01ab4: v_cmp_lt_f32_e64 s29, v37, v45
    dd 0xd411001e, 0x02025b28    ; 01abc: v_cmp_lt_f32_e64 s30, v40, v45
    dd 0xd411001f, 0x02025b2b    ; 01ac4: v_cmp_lt_f32_e64 s31, v43, v45
    dd 0xd4110021, 0x02025f31    ; 01acc: v_cmp_lt_f32_e64 s33, v49, v47
    dd 0xd4110022, 0x02025f34    ; 01ad4: v_cmp_lt_f32_e64 s34, v52, v47
    dd 0xd4110023, 0x02025f25    ; 01adc: v_cmp_lt_f32_e64 s35, v37, v47
    dd 0xd4110024, 0x02025f28    ; 01ae4: v_cmp_lt_f32_e64 s36, v40, v47
    dd 0xd4110025, 0x02026131    ; 01aec: v_cmp_lt_f32_e64 s37, v49, v48
    dd 0xd4110026, 0x02026134    ; 01af4: v_cmp_lt_f32_e64 s38, v52, v48
    dd 0xd4110027, 0x02026125    ; 01afc: v_cmp_lt_f32_e64 s39, v37, v48
    dd 0xd4110028, 0x02026531    ; 01b04: v_cmp_lt_f32_e64 s40, v49, v50
    dd 0xd4110029, 0x02026534    ; 01b0c: v_cmp_lt_f32_e64 s41, v52, v50
    dd 0xd411002a, 0x02026731    ; 01b14: v_cmp_lt_f32_e64 s42, v49, v51
    dd 0xd5010023, 0x01a90280    ; 01b1c: v_cndmask_b32_e64 v35, 0, 1, vcc_lo
    dd 0xd5010024, 0x00050280    ; 01b24: v_cndmask_b32_e64 v36, 0, 1, s1
    dd 0xd5010026, 0x00090280    ; 01b2c: v_cndmask_b32_e64 v38, 0, 1, s2
    dd 0xd5010027, 0x000d0280    ; 01b34: v_cndmask_b32_e64 v39, 0, 1, s3
    dd 0xd5010029, 0x00110280    ; 01b3c: v_cndmask_b32_e64 v41, 0, 1, s4
    dd 0xd501002a, 0x00150280    ; 01b44: v_cndmask_b32_e64 v42, 0, 1, s5
    dd 0xd501002c, 0x002d0280    ; 01b4c: v_cndmask_b32_e64 v44, 0, 1, s11
    dd 0xd501002d, 0x00310280    ; 01b54: v_cndmask_b32_e64 v45, 0, 1, s12
    dd 0xd501002f, 0x00350280    ; 01b5c: v_cndmask_b32_e64 v47, 0, 1, s13
    dd 0xd5010030, 0x00390280    ; 01b64: v_cndmask_b32_e64 v48, 0, 1, s14
    dd 0xd5010032, 0x00490280    ; 01b6c: v_cndmask_b32_e64 v50, 0, 1, s18
    dd 0xd5010033, 0x004d0280    ; 01b74: v_cndmask_b32_e64 v51, 0, 1, s19
    dd 0xd5010035, 0x00550280    ; 01b7c: v_cndmask_b32_e64 v53, 0, 1, s21
    dd 0xd5010036, 0x005d0280    ; 01b84: v_cndmask_b32_e64 v54, 0, 1, s23
    dd 0xd5010037, 0x00650280    ; 01b8c: v_cndmask_b32_e64 v55, 0, 1, s25
    dd 0xd5010038, 0x00710280    ; 01b94: v_cndmask_b32_e64 v56, 0, 1, s28
    dd 0xd5010039, 0x00790280    ; 01b9c: v_cndmask_b32_e64 v57, 0, 1, s30
    dd 0xd501003a, 0x00850280    ; 01ba4: v_cndmask_b32_e64 v58, 0, 1, s33
    dd 0xd501003b, 0x008d0280    ; 01bac: v_cndmask_b32_e64 v59, 0, 1, s35
    dd 0xd501003c, 0x00990280    ; 01bb4: v_cndmask_b32_e64 v60, 0, 1, s38
    dd 0xd501003d, 0x00a10280    ; 01bbc: v_cndmask_b32_e64 v61, 0, 1, s40
    dd 0xd5207c19, 0x001a4719    ; 01bc4: v_add_co_ci_u32_e64 v25, null, v25, v35, s6
    dd 0xd5207c05, 0x001e4905    ; 01bcc: v_add_co_ci_u32_e64 v5, null, v5, v36, s7
    dd 0xd5207c04, 0x00224d04    ; 01bd4: v_add_co_ci_u32_e64 v4, null, v4, v38, s8
    dd 0xd5207c03, 0x00264f03    ; 01bdc: v_add_co_ci_u32_e64 v3, null, v3, v39, s9
    dd 0xd5207c02, 0x002a5302    ; 01be4: v_add_co_ci_u32_e64 v2, null, v2, v41, s10
    dd 0xd5207c01, 0x006a5501    ; 01bec: v_add_co_ci_u32_e64 v1, null, v1, v42, s26
    dd 0xd5207c19, 0x003e5919    ; 01bf4: v_add_co_ci_u32_e64 v25, null, v25, v44, s15
    dd 0xd5207c05, 0x00425b05    ; 01bfc: v_add_co_ci_u32_e64 v5, null, v5, v45, s16
    dd 0xd5207c04, 0x00465f04    ; 01c04: v_add_co_ci_u32_e64 v4, null, v4, v47, s17
    dd 0xd5207c03, 0x00626103    ; 01c0c: v_add_co_ci_u32_e64 v3, null, v3, v48, s24
    dd 0xd5207c02, 0x007e6f02    ; 01c14: v_add_co_ci_u32_e64 v2, null, v2, v55, s31
    dd 0xd5207c19, 0x00526519    ; 01c1c: v_add_co_ci_u32_e64 v25, null, v25, v50, s20
    dd 0xd5207c05, 0x005a6705    ; 01c24: v_add_co_ci_u32_e64 v5, null, v5, v51, s22
    dd 0xd5207c04, 0x00766d04    ; 01c2c: v_add_co_ci_u32_e64 v4, null, v4, v54, s29
    dd 0xd5207c03, 0x00927303    ; 01c34: v_add_co_ci_u32_e64 v3, null, v3, v57, s36
    dd 0xbf870214    ; 01c3c: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd5207c19, 0x006e6b19    ; 01c40: v_add_co_ci_u32_e64 v25, null, v25, v53, s27
    dd 0xd5207c05, 0x008a7105    ; 01c48: v_add_co_ci_u32_e64 v5, null, v5, v56, s34
    dd 0xbf870194    ; 01c50: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd5207c04, 0x009e7704    ; 01c54: v_add_co_ci_u32_e64 v4, null, v4, v59, s39
    dd 0xd5207c19, 0x00967519    ; 01c5c: v_add_co_ci_u32_e64 v25, null, v25, v58, s37
    dd 0xbf870113    ; 01c64: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5207c05, 0x00a67905    ; 01c68: v_add_co_ci_u32_e64 v5, null, v5, v60, s41
    dd 0xd5207c19, 0x00aa7b19    ; 01c70: v_add_co_ci_u32_e64 v25, null, v25, v61, s42
    dd 0xbf880f9f    ; 01c78: s_wait_alu depctr_va_vdst(0)
    dd 0x7e4602fa, 0xff01661a    ; 01c7c: v_mov_b32_dpp v35, v26 row_xmask:6 row_mask:0xf bank_mask:0xf
    dd 0x7e4802fa, 0xff016616    ; 01c84: v_mov_b32_dpp v36, v22 row_xmask:6 row_mask:0xf bank_mask:0xf
    dd 0x7e4c02fa, 0xff016612    ; 01c8c: v_mov_b32_dpp v38, v18 row_xmask:6 row_mask:0xf bank_mask:0xf
    dd 0x7e4e02fa, 0xff01660e    ; 01c94: v_mov_b32_dpp v39, v14 row_xmask:6 row_mask:0xf bank_mask:0xf
    dd 0x7e5202fa, 0xff01660a    ; 01c9c: v_mov_b32_dpp v41, v10 row_xmask:6 row_mask:0xf bank_mask:0xf
    dd 0x7e5402fa, 0xff016606    ; 01ca4: v_mov_b32_dpp v42, v6 row_xmask:6 row_mask:0xf bank_mask:0xf
    dd 0x7e5802fa, 0xff01671a    ; 01cac: v_mov_b32_dpp v44, v26 row_xmask:7 row_mask:0xf bank_mask:0xf
    dd 0x7e5a02fa, 0xff016716    ; 01cb4: v_mov_b32_dpp v45, v22 row_xmask:7 row_mask:0xf bank_mask:0xf
    dd 0x7e5e02fa, 0xff016712    ; 01cbc: v_mov_b32_dpp v47, v18 row_xmask:7 row_mask:0xf bank_mask:0xf
    dd 0x7e6002fa, 0xff01670e    ; 01cc4: v_mov_b32_dpp v48, v14 row_xmask:7 row_mask:0xf bank_mask:0xf
    dd 0x7e6402fa, 0xff01670a    ; 01ccc: v_mov_b32_dpp v50, v10 row_xmask:7 row_mask:0xf bank_mask:0xf
    dd 0x7e6602fa, 0xff016706    ; 01cd4: v_mov_b32_dpp v51, v6 row_xmask:7 row_mask:0xf bank_mask:0xf
    dd 0x7c224731    ; 01cdc: v_cmp_lt_f32_e32 vcc_lo, v49, v35
    dd 0xd4110001, 0x02024734    ; 01ce0: v_cmp_lt_f32_e64 s1, v52, v35
    dd 0xd4110002, 0x02024725    ; 01ce8: v_cmp_lt_f32_e64 s2, v37, v35
    dd 0xd4110003, 0x02024728    ; 01cf0: v_cmp_lt_f32_e64 s3, v40, v35
    dd 0xd4110004, 0x0202472b    ; 01cf8: v_cmp_lt_f32_e64 s4, v43, v35
    dd 0xd4110005, 0x0202472e    ; 01d00: v_cmp_lt_f32_e64 s5, v46, v35
    dd 0xd4110006, 0x02024931    ; 01d08: v_cmp_lt_f32_e64 s6, v49, v36
    dd 0xd4110007, 0x02024934    ; 01d10: v_cmp_lt_f32_e64 s7, v52, v36
    dd 0xd4110008, 0x02024925    ; 01d18: v_cmp_lt_f32_e64 s8, v37, v36
    dd 0xd4110009, 0x02024928    ; 01d20: v_cmp_lt_f32_e64 s9, v40, v36
    dd 0xd411000a, 0x0202492b    ; 01d28: v_cmp_lt_f32_e64 s10, v43, v36
    dd 0xd411000b, 0x02024d31    ; 01d30: v_cmp_lt_f32_e64 s11, v49, v38
    dd 0xd411000c, 0x02024d34    ; 01d38: v_cmp_lt_f32_e64 s12, v52, v38
    dd 0xd411000d, 0x02024d25    ; 01d40: v_cmp_lt_f32_e64 s13, v37, v38
    dd 0xd411000e, 0x02024d28    ; 01d48: v_cmp_lt_f32_e64 s14, v40, v38
    dd 0xd411000f, 0x02024f31    ; 01d50: v_cmp_lt_f32_e64 s15, v49, v39
    dd 0xd4110010, 0x02024f34    ; 01d58: v_cmp_lt_f32_e64 s16, v52, v39
    dd 0xd4110011, 0x02024f25    ; 01d60: v_cmp_lt_f32_e64 s17, v37, v39
    dd 0xd4110012, 0x02025331    ; 01d68: v_cmp_lt_f32_e64 s18, v49, v41
    dd 0xd4110013, 0x02025334    ; 01d70: v_cmp_lt_f32_e64 s19, v52, v41
    dd 0xd4110014, 0x02025531    ; 01d78: v_cmp_lt_f32_e64 s20, v49, v42
    dd 0xd4110015, 0x02025931    ; 01d80: v_cmp_lt_f32_e64 s21, v49, v44
    dd 0xd4110016, 0x02025934    ; 01d88: v_cmp_lt_f32_e64 s22, v52, v44
    dd 0xd4110017, 0x02025925    ; 01d90: v_cmp_lt_f32_e64 s23, v37, v44
    dd 0xd4110018, 0x02025928    ; 01d98: v_cmp_lt_f32_e64 s24, v40, v44
    dd 0xd4110019, 0x0202592b    ; 01da0: v_cmp_lt_f32_e64 s25, v43, v44
    dd 0xd411001a, 0x0202592e    ; 01da8: v_cmp_lt_f32_e64 s26, v46, v44
    dd 0xd411001b, 0x02025b31    ; 01db0: v_cmp_lt_f32_e64 s27, v49, v45
    dd 0xd411001c, 0x02025b34    ; 01db8: v_cmp_lt_f32_e64 s28, v52, v45
    dd 0xd411001d, 0x02025b25    ; 01dc0: v_cmp_lt_f32_e64 s29, v37, v45
    dd 0xd411001e, 0x02025b28    ; 01dc8: v_cmp_lt_f32_e64 s30, v40, v45
    dd 0xd411001f, 0x02025b2b    ; 01dd0: v_cmp_lt_f32_e64 s31, v43, v45
    dd 0xd4110021, 0x02025f31    ; 01dd8: v_cmp_lt_f32_e64 s33, v49, v47
    dd 0xd4110022, 0x02025f34    ; 01de0: v_cmp_lt_f32_e64 s34, v52, v47
    dd 0xd4110023, 0x02025f25    ; 01de8: v_cmp_lt_f32_e64 s35, v37, v47
    dd 0xd4110024, 0x02025f28    ; 01df0: v_cmp_lt_f32_e64 s36, v40, v47
    dd 0xd4110025, 0x02026131    ; 01df8: v_cmp_lt_f32_e64 s37, v49, v48
    dd 0xd4110026, 0x02026134    ; 01e00: v_cmp_lt_f32_e64 s38, v52, v48
    dd 0xd4110027, 0x02026125    ; 01e08: v_cmp_lt_f32_e64 s39, v37, v48
    dd 0xd4110028, 0x02026531    ; 01e10: v_cmp_lt_f32_e64 s40, v49, v50
    dd 0xd4110029, 0x02026534    ; 01e18: v_cmp_lt_f32_e64 s41, v52, v50
    dd 0xd411002a, 0x02026731    ; 01e20: v_cmp_lt_f32_e64 s42, v49, v51
    dd 0xd5010023, 0x01a90280    ; 01e28: v_cndmask_b32_e64 v35, 0, 1, vcc_lo
    dd 0xd5010024, 0x00050280    ; 01e30: v_cndmask_b32_e64 v36, 0, 1, s1
    dd 0xd5010025, 0x00090280    ; 01e38: v_cndmask_b32_e64 v37, 0, 1, s2
    dd 0xd5010026, 0x000d0280    ; 01e40: v_cndmask_b32_e64 v38, 0, 1, s3
    dd 0xd5010027, 0x00110280    ; 01e48: v_cndmask_b32_e64 v39, 0, 1, s4
    dd 0xd5010028, 0x00150280    ; 01e50: v_cndmask_b32_e64 v40, 0, 1, s5
    dd 0xd5010029, 0x002d0280    ; 01e58: v_cndmask_b32_e64 v41, 0, 1, s11
    dd 0xd501002a, 0x00310280    ; 01e60: v_cndmask_b32_e64 v42, 0, 1, s12
    dd 0xd501002b, 0x00350280    ; 01e68: v_cndmask_b32_e64 v43, 0, 1, s13
    dd 0xd501002c, 0x00390280    ; 01e70: v_cndmask_b32_e64 v44, 0, 1, s14
    dd 0xd501002d, 0x00490280    ; 01e78: v_cndmask_b32_e64 v45, 0, 1, s18
    dd 0xd501002e, 0x004d0280    ; 01e80: v_cndmask_b32_e64 v46, 0, 1, s19
    dd 0xd501002f, 0x00550280    ; 01e88: v_cndmask_b32_e64 v47, 0, 1, s21
    dd 0xd5010030, 0x005d0280    ; 01e90: v_cndmask_b32_e64 v48, 0, 1, s23
    dd 0xd5010031, 0x00650280    ; 01e98: v_cndmask_b32_e64 v49, 0, 1, s25
    dd 0xd5010032, 0x00710280    ; 01ea0: v_cndmask_b32_e64 v50, 0, 1, s28
    dd 0xd5010033, 0x00790280    ; 01ea8: v_cndmask_b32_e64 v51, 0, 1, s30
    dd 0xd5010034, 0x00850280    ; 01eb0: v_cndmask_b32_e64 v52, 0, 1, s33
    dd 0xd5010035, 0x008d0280    ; 01eb8: v_cndmask_b32_e64 v53, 0, 1, s35
    dd 0xd5010036, 0x00990280    ; 01ec0: v_cndmask_b32_e64 v54, 0, 1, s38
    dd 0xd5010037, 0x00a10280    ; 01ec8: v_cndmask_b32_e64 v55, 0, 1, s40
    dd 0xd5207c19, 0x001a4719    ; 01ed0: v_add_co_ci_u32_e64 v25, null, v25, v35, s6
    dd 0xd5207c05, 0x001e4905    ; 01ed8: v_add_co_ci_u32_e64 v5, null, v5, v36, s7
    dd 0xd5207c04, 0x00224b04    ; 01ee0: v_add_co_ci_u32_e64 v4, null, v4, v37, s8
    dd 0xd5207c03, 0x00264d03    ; 01ee8: v_add_co_ci_u32_e64 v3, null, v3, v38, s9
    dd 0xd5207c02, 0x002a4f02    ; 01ef0: v_add_co_ci_u32_e64 v2, null, v2, v39, s10
    dd 0xd5207c01, 0x006a5101    ; 01ef8: v_add_co_ci_u32_e64 v1, null, v1, v40, s26
    dd 0xd5207c19, 0x003e5319    ; 01f00: v_add_co_ci_u32_e64 v25, null, v25, v41, s15
    dd 0xd5207c05, 0x00425505    ; 01f08: v_add_co_ci_u32_e64 v5, null, v5, v42, s16
    dd 0xd5207c04, 0x00465704    ; 01f10: v_add_co_ci_u32_e64 v4, null, v4, v43, s17
    dd 0xd5207c03, 0x00625903    ; 01f18: v_add_co_ci_u32_e64 v3, null, v3, v44, s24
    dd 0xd5207c02, 0x007e6302    ; 01f20: v_add_co_ci_u32_e64 v2, null, v2, v49, s31
    dd 0xd5207c19, 0x00525b19    ; 01f28: v_add_co_ci_u32_e64 v25, null, v25, v45, s20
    dd 0xd5207c05, 0x005a5d05    ; 01f30: v_add_co_ci_u32_e64 v5, null, v5, v46, s22
    dd 0xd5207c04, 0x00766104    ; 01f38: v_add_co_ci_u32_e64 v4, null, v4, v48, s29
    dd 0xd5207c03, 0x00926703    ; 01f40: v_add_co_ci_u32_e64 v3, null, v3, v51, s36
    dd 0xbf870214    ; 01f48: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd5207c19, 0x006e5f19    ; 01f4c: v_add_co_ci_u32_e64 v25, null, v25, v47, s27
    dd 0xd5207c05, 0x008a6505    ; 01f54: v_add_co_ci_u32_e64 v5, null, v5, v50, s34
    dd 0xbf870194    ; 01f5c: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd5207c04, 0x009e6b04    ; 01f60: v_add_co_ci_u32_e64 v4, null, v4, v53, s39
    dd 0xd5207c19, 0x00966919    ; 01f68: v_add_co_ci_u32_e64 v25, null, v25, v52, s37
    dd 0xbf870113    ; 01f70: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5207c05, 0x00a66d05    ; 01f74: v_add_co_ci_u32_e64 v5, null, v5, v54, s41
    dd 0xd5207c19, 0x00aa6f19    ; 01f7c: v_add_co_ci_u32_e64 v25, null, v25, v55, s42
    dd 0xbf880f9f    ; 01f84: s_wait_alu depctr_va_vdst(0)
    dd 0x7e4602fa, 0xff01681a    ; 01f88: v_mov_b32_dpp v35, v26 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0x7e4802fa, 0xff016816    ; 01f90: v_mov_b32_dpp v36, v22 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0x7e4a02fa, 0xff016812    ; 01f98: v_mov_b32_dpp v37, v18 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0x7e4c02fa, 0xff01680e    ; 01fa0: v_mov_b32_dpp v38, v14 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0x7e4e02fa, 0xff01680a    ; 01fa8: v_mov_b32_dpp v39, v10 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0x7e5002fa, 0xff016806    ; 01fb0: v_mov_b32_dpp v40, v6 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0x7e5202fa, 0xff01691a    ; 01fb8: v_mov_b32_dpp v41, v26 row_xmask:9 row_mask:0xf bank_mask:0xf
    dd 0x7e5402fa, 0xff016916    ; 01fc0: v_mov_b32_dpp v42, v22 row_xmask:9 row_mask:0xf bank_mask:0xf
    dd 0x7e5602fa, 0xff016912    ; 01fc8: v_mov_b32_dpp v43, v18 row_xmask:9 row_mask:0xf bank_mask:0xf
    dd 0x7e5802fa, 0xff01690e    ; 01fd0: v_mov_b32_dpp v44, v14 row_xmask:9 row_mask:0xf bank_mask:0xf
    dd 0x7e5a02fa, 0xff01690a    ; 01fd8: v_mov_b32_dpp v45, v10 row_xmask:9 row_mask:0xf bank_mask:0xf
    dd 0x7e5c02fa, 0xff016906    ; 01fe0: v_mov_b32_dpp v46, v6 row_xmask:9 row_mask:0xf bank_mask:0xf
    dd 0x7c224722    ; 01fe8: v_cmp_lt_f32_e32 vcc_lo, v34, v35
    dd 0xd4110001, 0x02024721    ; 01fec: v_cmp_lt_f32_e64 s1, v33, v35
    dd 0xd4110002, 0x0202471d    ; 01ff4: v_cmp_lt_f32_e64 s2, v29, v35
    dd 0xd4110003, 0x0202471e    ; 01ffc: v_cmp_lt_f32_e64 s3, v30, v35
    dd 0xd4110004, 0x0202471f    ; 02004: v_cmp_lt_f32_e64 s4, v31, v35
    dd 0xd4110005, 0x02024720    ; 0200c: v_cmp_lt_f32_e64 s5, v32, v35
    dd 0xd4110006, 0x02024922    ; 02014: v_cmp_lt_f32_e64 s6, v34, v36
    dd 0xd4110007, 0x02024921    ; 0201c: v_cmp_lt_f32_e64 s7, v33, v36
    dd 0xd4110008, 0x0202491d    ; 02024: v_cmp_lt_f32_e64 s8, v29, v36
    dd 0xd4110009, 0x0202491e    ; 0202c: v_cmp_lt_f32_e64 s9, v30, v36
    dd 0xd411000a, 0x0202491f    ; 02034: v_cmp_lt_f32_e64 s10, v31, v36
    dd 0xd411000b, 0x02024b22    ; 0203c: v_cmp_lt_f32_e64 s11, v34, v37
    dd 0xd411000c, 0x02024b21    ; 02044: v_cmp_lt_f32_e64 s12, v33, v37
    dd 0xd411000d, 0x02024b1d    ; 0204c: v_cmp_lt_f32_e64 s13, v29, v37
    dd 0xd411000e, 0x02024b1e    ; 02054: v_cmp_lt_f32_e64 s14, v30, v37
    dd 0xd411000f, 0x02024d22    ; 0205c: v_cmp_lt_f32_e64 s15, v34, v38
    dd 0xd4110010, 0x02024d21    ; 02064: v_cmp_lt_f32_e64 s16, v33, v38
    dd 0xd4110011, 0x02024d1d    ; 0206c: v_cmp_lt_f32_e64 s17, v29, v38
    dd 0xd4110012, 0x02024f22    ; 02074: v_cmp_lt_f32_e64 s18, v34, v39
    dd 0xd4110013, 0x02024f21    ; 0207c: v_cmp_lt_f32_e64 s19, v33, v39
    dd 0xd4110014, 0x02025122    ; 02084: v_cmp_lt_f32_e64 s20, v34, v40
    dd 0xd4110015, 0x02025322    ; 0208c: v_cmp_lt_f32_e64 s21, v34, v41
    dd 0xd4110016, 0x02025321    ; 02094: v_cmp_lt_f32_e64 s22, v33, v41
    dd 0xd4110017, 0x0202531d    ; 0209c: v_cmp_lt_f32_e64 s23, v29, v41
    dd 0xd4110018, 0x0202531e    ; 020a4: v_cmp_lt_f32_e64 s24, v30, v41
    dd 0xd4110019, 0x0202531f    ; 020ac: v_cmp_lt_f32_e64 s25, v31, v41
    dd 0xd411001a, 0x02025320    ; 020b4: v_cmp_lt_f32_e64 s26, v32, v41
    dd 0xd411001b, 0x02025522    ; 020bc: v_cmp_lt_f32_e64 s27, v34, v42
    dd 0xd411001c, 0x02025521    ; 020c4: v_cmp_lt_f32_e64 s28, v33, v42
    dd 0xd411001d, 0x0202551d    ; 020cc: v_cmp_lt_f32_e64 s29, v29, v42
    dd 0xd411001e, 0x0202551e    ; 020d4: v_cmp_lt_f32_e64 s30, v30, v42
    dd 0xd411001f, 0x0202551f    ; 020dc: v_cmp_lt_f32_e64 s31, v31, v42
    dd 0xd4110021, 0x02025722    ; 020e4: v_cmp_lt_f32_e64 s33, v34, v43
    dd 0xd4110022, 0x02025721    ; 020ec: v_cmp_lt_f32_e64 s34, v33, v43
    dd 0xd4110023, 0x0202571d    ; 020f4: v_cmp_lt_f32_e64 s35, v29, v43
    dd 0xd4110024, 0x0202571e    ; 020fc: v_cmp_lt_f32_e64 s36, v30, v43
    dd 0xd4110025, 0x02025922    ; 02104: v_cmp_lt_f32_e64 s37, v34, v44
    dd 0xd4110026, 0x02025921    ; 0210c: v_cmp_lt_f32_e64 s38, v33, v44
    dd 0xd4110027, 0x0202591d    ; 02114: v_cmp_lt_f32_e64 s39, v29, v44
    dd 0xd4110028, 0x02025b22    ; 0211c: v_cmp_lt_f32_e64 s40, v34, v45
    dd 0xd4110029, 0x02025b21    ; 02124: v_cmp_lt_f32_e64 s41, v33, v45
    dd 0xd411002a, 0x02025d22    ; 0212c: v_cmp_lt_f32_e64 s42, v34, v46
    dd 0xd5010023, 0x01a90280    ; 02134: v_cndmask_b32_e64 v35, 0, 1, vcc_lo
    dd 0xd5010024, 0x00050280    ; 0213c: v_cndmask_b32_e64 v36, 0, 1, s1
    dd 0xd5010025, 0x00090280    ; 02144: v_cndmask_b32_e64 v37, 0, 1, s2
    dd 0xd5010026, 0x000d0280    ; 0214c: v_cndmask_b32_e64 v38, 0, 1, s3
    dd 0xd5010027, 0x00110280    ; 02154: v_cndmask_b32_e64 v39, 0, 1, s4
    dd 0xd5010028, 0x00150280    ; 0215c: v_cndmask_b32_e64 v40, 0, 1, s5
    dd 0xd5010029, 0x002d0280    ; 02164: v_cndmask_b32_e64 v41, 0, 1, s11
    dd 0xd501002a, 0x00310280    ; 0216c: v_cndmask_b32_e64 v42, 0, 1, s12
    dd 0xd501002b, 0x00350280    ; 02174: v_cndmask_b32_e64 v43, 0, 1, s13
    dd 0xd501002c, 0x00390280    ; 0217c: v_cndmask_b32_e64 v44, 0, 1, s14
    dd 0xd501002d, 0x00490280    ; 02184: v_cndmask_b32_e64 v45, 0, 1, s18
    dd 0xd501002e, 0x004d0280    ; 0218c: v_cndmask_b32_e64 v46, 0, 1, s19
    dd 0xd501002f, 0x00550280    ; 02194: v_cndmask_b32_e64 v47, 0, 1, s21
    dd 0xd5010030, 0x005d0280    ; 0219c: v_cndmask_b32_e64 v48, 0, 1, s23
    dd 0xd5010031, 0x00650280    ; 021a4: v_cndmask_b32_e64 v49, 0, 1, s25
    dd 0xd5010032, 0x00710280    ; 021ac: v_cndmask_b32_e64 v50, 0, 1, s28
    dd 0xd5010033, 0x00790280    ; 021b4: v_cndmask_b32_e64 v51, 0, 1, s30
    dd 0xd5010034, 0x00850280    ; 021bc: v_cndmask_b32_e64 v52, 0, 1, s33
    dd 0xd5010035, 0x008d0280    ; 021c4: v_cndmask_b32_e64 v53, 0, 1, s35
    dd 0xd5010036, 0x00990280    ; 021cc: v_cndmask_b32_e64 v54, 0, 1, s38
    dd 0xd5010037, 0x00a10280    ; 021d4: v_cndmask_b32_e64 v55, 0, 1, s40
    dd 0xd5207c19, 0x001a4719    ; 021dc: v_add_co_ci_u32_e64 v25, null, v25, v35, s6
    dd 0xd5207c05, 0x001e4905    ; 021e4: v_add_co_ci_u32_e64 v5, null, v5, v36, s7
    dd 0xd5207c04, 0x00224b04    ; 021ec: v_add_co_ci_u32_e64 v4, null, v4, v37, s8
    dd 0xd5207c03, 0x00264d03    ; 021f4: v_add_co_ci_u32_e64 v3, null, v3, v38, s9
    dd 0xd5207c02, 0x002a4f02    ; 021fc: v_add_co_ci_u32_e64 v2, null, v2, v39, s10
    dd 0xd5207c01, 0x006a5101    ; 02204: v_add_co_ci_u32_e64 v1, null, v1, v40, s26
    dd 0xd5207c19, 0x003e5319    ; 0220c: v_add_co_ci_u32_e64 v25, null, v25, v41, s15
    dd 0xd5207c05, 0x00425505    ; 02214: v_add_co_ci_u32_e64 v5, null, v5, v42, s16
    dd 0xd5207c04, 0x00465704    ; 0221c: v_add_co_ci_u32_e64 v4, null, v4, v43, s17
    dd 0xd5207c03, 0x00625903    ; 02224: v_add_co_ci_u32_e64 v3, null, v3, v44, s24
    dd 0xd5207c02, 0x007e6302    ; 0222c: v_add_co_ci_u32_e64 v2, null, v2, v49, s31
    dd 0xd5207c19, 0x00525b19    ; 02234: v_add_co_ci_u32_e64 v25, null, v25, v45, s20
    dd 0xd5207c05, 0x005a5d05    ; 0223c: v_add_co_ci_u32_e64 v5, null, v5, v46, s22
    dd 0xd5207c04, 0x00766104    ; 02244: v_add_co_ci_u32_e64 v4, null, v4, v48, s29
    dd 0xd5207c03, 0x00926703    ; 0224c: v_add_co_ci_u32_e64 v3, null, v3, v51, s36
    dd 0xbf870214    ; 02254: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd5207c19, 0x006e5f19    ; 02258: v_add_co_ci_u32_e64 v25, null, v25, v47, s27
    dd 0xd5207c05, 0x008a6505    ; 02260: v_add_co_ci_u32_e64 v5, null, v5, v50, s34
    dd 0xbf870194    ; 02268: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd5207c04, 0x009e6b04    ; 0226c: v_add_co_ci_u32_e64 v4, null, v4, v53, s39
    dd 0xd5207c19, 0x00966919    ; 02274: v_add_co_ci_u32_e64 v25, null, v25, v52, s37
    dd 0xbf870113    ; 0227c: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5207c05, 0x00a66d05    ; 02280: v_add_co_ci_u32_e64 v5, null, v5, v54, s41
    dd 0xd5207c19, 0x00aa6f19    ; 02288: v_add_co_ci_u32_e64 v25, null, v25, v55, s42
    dd 0xbf880f9f    ; 02290: s_wait_alu depctr_va_vdst(0)
    dd 0x7e4602fa, 0xff016a1a    ; 02294: v_mov_b32_dpp v35, v26 row_xmask:10 row_mask:0xf bank_mask:0xf
    dd 0x7e4802fa, 0xff016a16    ; 0229c: v_mov_b32_dpp v36, v22 row_xmask:10 row_mask:0xf bank_mask:0xf
    dd 0x7e4a02fa, 0xff016a12    ; 022a4: v_mov_b32_dpp v37, v18 row_xmask:10 row_mask:0xf bank_mask:0xf
    dd 0x7e4c02fa, 0xff016a0e    ; 022ac: v_mov_b32_dpp v38, v14 row_xmask:10 row_mask:0xf bank_mask:0xf
    dd 0x7e4e02fa, 0xff016a0a    ; 022b4: v_mov_b32_dpp v39, v10 row_xmask:10 row_mask:0xf bank_mask:0xf
    dd 0x7e5002fa, 0xff016a06    ; 022bc: v_mov_b32_dpp v40, v6 row_xmask:10 row_mask:0xf bank_mask:0xf
    dd 0x7e5202fa, 0xff016b1a    ; 022c4: v_mov_b32_dpp v41, v26 row_xmask:11 row_mask:0xf bank_mask:0xf
    dd 0x7e5402fa, 0xff016b16    ; 022cc: v_mov_b32_dpp v42, v22 row_xmask:11 row_mask:0xf bank_mask:0xf
    dd 0x7e5602fa, 0xff016b12    ; 022d4: v_mov_b32_dpp v43, v18 row_xmask:11 row_mask:0xf bank_mask:0xf
    dd 0x7e5802fa, 0xff016b0e    ; 022dc: v_mov_b32_dpp v44, v14 row_xmask:11 row_mask:0xf bank_mask:0xf
    dd 0x7e5a02fa, 0xff016b0a    ; 022e4: v_mov_b32_dpp v45, v10 row_xmask:11 row_mask:0xf bank_mask:0xf
    dd 0x7e5c02fa, 0xff016b06    ; 022ec: v_mov_b32_dpp v46, v6 row_xmask:11 row_mask:0xf bank_mask:0xf
    dd 0x7c224722    ; 022f4: v_cmp_lt_f32_e32 vcc_lo, v34, v35
    dd 0xd4110001, 0x02024721    ; 022f8: v_cmp_lt_f32_e64 s1, v33, v35
    dd 0xd4110002, 0x0202471d    ; 02300: v_cmp_lt_f32_e64 s2, v29, v35
    dd 0xd4110003, 0x0202471e    ; 02308: v_cmp_lt_f32_e64 s3, v30, v35
    dd 0xd4110004, 0x0202471f    ; 02310: v_cmp_lt_f32_e64 s4, v31, v35
    dd 0xd4110005, 0x02024720    ; 02318: v_cmp_lt_f32_e64 s5, v32, v35
    dd 0xd4110006, 0x02024922    ; 02320: v_cmp_lt_f32_e64 s6, v34, v36
    dd 0xd4110007, 0x02024921    ; 02328: v_cmp_lt_f32_e64 s7, v33, v36
    dd 0xd4110008, 0x0202491d    ; 02330: v_cmp_lt_f32_e64 s8, v29, v36
    dd 0xd4110009, 0x0202491e    ; 02338: v_cmp_lt_f32_e64 s9, v30, v36
    dd 0xd411000a, 0x0202491f    ; 02340: v_cmp_lt_f32_e64 s10, v31, v36
    dd 0xd411000b, 0x02024b22    ; 02348: v_cmp_lt_f32_e64 s11, v34, v37
    dd 0xd411000c, 0x02024b21    ; 02350: v_cmp_lt_f32_e64 s12, v33, v37
    dd 0xd411000d, 0x02024b1d    ; 02358: v_cmp_lt_f32_e64 s13, v29, v37
    dd 0xd411000e, 0x02024b1e    ; 02360: v_cmp_lt_f32_e64 s14, v30, v37
    dd 0xd411000f, 0x02024d22    ; 02368: v_cmp_lt_f32_e64 s15, v34, v38
    dd 0xd4110010, 0x02024d21    ; 02370: v_cmp_lt_f32_e64 s16, v33, v38
    dd 0xd4110011, 0x02024d1d    ; 02378: v_cmp_lt_f32_e64 s17, v29, v38
    dd 0xd4110012, 0x02024f22    ; 02380: v_cmp_lt_f32_e64 s18, v34, v39
    dd 0xd4110013, 0x02024f21    ; 02388: v_cmp_lt_f32_e64 s19, v33, v39
    dd 0xd4110014, 0x02025122    ; 02390: v_cmp_lt_f32_e64 s20, v34, v40
    dd 0xd4110015, 0x02025322    ; 02398: v_cmp_lt_f32_e64 s21, v34, v41
    dd 0xd4110016, 0x02025321    ; 023a0: v_cmp_lt_f32_e64 s22, v33, v41
    dd 0xd4110017, 0x0202531d    ; 023a8: v_cmp_lt_f32_e64 s23, v29, v41
    dd 0xd4110018, 0x0202531e    ; 023b0: v_cmp_lt_f32_e64 s24, v30, v41
    dd 0xd4110019, 0x0202531f    ; 023b8: v_cmp_lt_f32_e64 s25, v31, v41
    dd 0xd411001a, 0x02025320    ; 023c0: v_cmp_lt_f32_e64 s26, v32, v41
    dd 0xd411001b, 0x02025522    ; 023c8: v_cmp_lt_f32_e64 s27, v34, v42
    dd 0xd411001c, 0x02025521    ; 023d0: v_cmp_lt_f32_e64 s28, v33, v42
    dd 0xd411001d, 0x0202551d    ; 023d8: v_cmp_lt_f32_e64 s29, v29, v42
    dd 0xd411001e, 0x0202551e    ; 023e0: v_cmp_lt_f32_e64 s30, v30, v42
    dd 0xd411001f, 0x0202551f    ; 023e8: v_cmp_lt_f32_e64 s31, v31, v42
    dd 0xd4110021, 0x02025722    ; 023f0: v_cmp_lt_f32_e64 s33, v34, v43
    dd 0xd4110022, 0x02025721    ; 023f8: v_cmp_lt_f32_e64 s34, v33, v43
    dd 0xd4110023, 0x0202571d    ; 02400: v_cmp_lt_f32_e64 s35, v29, v43
    dd 0xd4110024, 0x0202571e    ; 02408: v_cmp_lt_f32_e64 s36, v30, v43
    dd 0xd4110025, 0x02025922    ; 02410: v_cmp_lt_f32_e64 s37, v34, v44
    dd 0xd4110026, 0x02025921    ; 02418: v_cmp_lt_f32_e64 s38, v33, v44
    dd 0xd4110027, 0x0202591d    ; 02420: v_cmp_lt_f32_e64 s39, v29, v44
    dd 0xd4110028, 0x02025b22    ; 02428: v_cmp_lt_f32_e64 s40, v34, v45
    dd 0xd4110029, 0x02025b21    ; 02430: v_cmp_lt_f32_e64 s41, v33, v45
    dd 0xd411002a, 0x02025d22    ; 02438: v_cmp_lt_f32_e64 s42, v34, v46
    dd 0xd5010023, 0x01a90280    ; 02440: v_cndmask_b32_e64 v35, 0, 1, vcc_lo
    dd 0xd5010024, 0x00050280    ; 02448: v_cndmask_b32_e64 v36, 0, 1, s1
    dd 0xd5010025, 0x00090280    ; 02450: v_cndmask_b32_e64 v37, 0, 1, s2
    dd 0xd5010026, 0x000d0280    ; 02458: v_cndmask_b32_e64 v38, 0, 1, s3
    dd 0xd5010027, 0x00110280    ; 02460: v_cndmask_b32_e64 v39, 0, 1, s4
    dd 0xd5010028, 0x00150280    ; 02468: v_cndmask_b32_e64 v40, 0, 1, s5
    dd 0xd5010029, 0x002d0280    ; 02470: v_cndmask_b32_e64 v41, 0, 1, s11
    dd 0xd501002a, 0x00310280    ; 02478: v_cndmask_b32_e64 v42, 0, 1, s12
    dd 0xd501002b, 0x00350280    ; 02480: v_cndmask_b32_e64 v43, 0, 1, s13
    dd 0xd501002c, 0x00390280    ; 02488: v_cndmask_b32_e64 v44, 0, 1, s14
    dd 0xd501002d, 0x00490280    ; 02490: v_cndmask_b32_e64 v45, 0, 1, s18
    dd 0xd501002e, 0x004d0280    ; 02498: v_cndmask_b32_e64 v46, 0, 1, s19
    dd 0xd501002f, 0x00550280    ; 024a0: v_cndmask_b32_e64 v47, 0, 1, s21
    dd 0xd5010030, 0x005d0280    ; 024a8: v_cndmask_b32_e64 v48, 0, 1, s23
    dd 0xd5010031, 0x00650280    ; 024b0: v_cndmask_b32_e64 v49, 0, 1, s25
    dd 0xd5010032, 0x00710280    ; 024b8: v_cndmask_b32_e64 v50, 0, 1, s28
    dd 0xd5010033, 0x00790280    ; 024c0: v_cndmask_b32_e64 v51, 0, 1, s30
    dd 0xd5010034, 0x00850280    ; 024c8: v_cndmask_b32_e64 v52, 0, 1, s33
    dd 0xd5010035, 0x008d0280    ; 024d0: v_cndmask_b32_e64 v53, 0, 1, s35
    dd 0xd5010036, 0x00990280    ; 024d8: v_cndmask_b32_e64 v54, 0, 1, s38
    dd 0xd5010037, 0x00a10280    ; 024e0: v_cndmask_b32_e64 v55, 0, 1, s40
    dd 0xd5207c19, 0x001a4719    ; 024e8: v_add_co_ci_u32_e64 v25, null, v25, v35, s6
    dd 0xd5207c05, 0x001e4905    ; 024f0: v_add_co_ci_u32_e64 v5, null, v5, v36, s7
    dd 0xd5207c04, 0x00224b04    ; 024f8: v_add_co_ci_u32_e64 v4, null, v4, v37, s8
    dd 0xd5207c03, 0x00264d03    ; 02500: v_add_co_ci_u32_e64 v3, null, v3, v38, s9
    dd 0xd5207c02, 0x002a4f02    ; 02508: v_add_co_ci_u32_e64 v2, null, v2, v39, s10
    dd 0xd5207c01, 0x006a5101    ; 02510: v_add_co_ci_u32_e64 v1, null, v1, v40, s26
    dd 0xd5207c19, 0x003e5319    ; 02518: v_add_co_ci_u32_e64 v25, null, v25, v41, s15
    dd 0xd5207c05, 0x00425505    ; 02520: v_add_co_ci_u32_e64 v5, null, v5, v42, s16
    dd 0xd5207c04, 0x00465704    ; 02528: v_add_co_ci_u32_e64 v4, null, v4, v43, s17
    dd 0xd5207c03, 0x00625903    ; 02530: v_add_co_ci_u32_e64 v3, null, v3, v44, s24
    dd 0xd5207c02, 0x007e6302    ; 02538: v_add_co_ci_u32_e64 v2, null, v2, v49, s31
    dd 0xd5207c19, 0x00525b19    ; 02540: v_add_co_ci_u32_e64 v25, null, v25, v45, s20
    dd 0xd5207c05, 0x005a5d05    ; 02548: v_add_co_ci_u32_e64 v5, null, v5, v46, s22
    dd 0xd5207c04, 0x00766104    ; 02550: v_add_co_ci_u32_e64 v4, null, v4, v48, s29
    dd 0xd5207c03, 0x00926703    ; 02558: v_add_co_ci_u32_e64 v3, null, v3, v51, s36
    dd 0xbf870214    ; 02560: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd5207c19, 0x006e5f19    ; 02564: v_add_co_ci_u32_e64 v25, null, v25, v47, s27
    dd 0xd5207c05, 0x008a6505    ; 0256c: v_add_co_ci_u32_e64 v5, null, v5, v50, s34
    dd 0xbf870194    ; 02574: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd5207c04, 0x009e6b04    ; 02578: v_add_co_ci_u32_e64 v4, null, v4, v53, s39
    dd 0xd5207c19, 0x00966919    ; 02580: v_add_co_ci_u32_e64 v25, null, v25, v52, s37
    dd 0xbf870113    ; 02588: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5207c05, 0x00a66d05    ; 0258c: v_add_co_ci_u32_e64 v5, null, v5, v54, s41
    dd 0xd5207c19, 0x00aa6f19    ; 02594: v_add_co_ci_u32_e64 v25, null, v25, v55, s42
    dd 0xbf880f9f    ; 0259c: s_wait_alu depctr_va_vdst(0)
    dd 0x7e4602fa, 0xff016c1a    ; 025a0: v_mov_b32_dpp v35, v26 row_xmask:12 row_mask:0xf bank_mask:0xf
    dd 0x7e4802fa, 0xff016c16    ; 025a8: v_mov_b32_dpp v36, v22 row_xmask:12 row_mask:0xf bank_mask:0xf
    dd 0x7e4a02fa, 0xff016c12    ; 025b0: v_mov_b32_dpp v37, v18 row_xmask:12 row_mask:0xf bank_mask:0xf
    dd 0x7e4c02fa, 0xff016c0e    ; 025b8: v_mov_b32_dpp v38, v14 row_xmask:12 row_mask:0xf bank_mask:0xf
    dd 0x7e4e02fa, 0xff016c0a    ; 025c0: v_mov_b32_dpp v39, v10 row_xmask:12 row_mask:0xf bank_mask:0xf
    dd 0x7e5002fa, 0xff016c06    ; 025c8: v_mov_b32_dpp v40, v6 row_xmask:12 row_mask:0xf bank_mask:0xf
    dd 0x7e5202fa, 0xff016d1a    ; 025d0: v_mov_b32_dpp v41, v26 row_xmask:13 row_mask:0xf bank_mask:0xf
    dd 0x7e5402fa, 0xff016d16    ; 025d8: v_mov_b32_dpp v42, v22 row_xmask:13 row_mask:0xf bank_mask:0xf
    dd 0x7e5602fa, 0xff016d12    ; 025e0: v_mov_b32_dpp v43, v18 row_xmask:13 row_mask:0xf bank_mask:0xf
    dd 0x7e5802fa, 0xff016d0e    ; 025e8: v_mov_b32_dpp v44, v14 row_xmask:13 row_mask:0xf bank_mask:0xf
    dd 0x7e5a02fa, 0xff016d0a    ; 025f0: v_mov_b32_dpp v45, v10 row_xmask:13 row_mask:0xf bank_mask:0xf
    dd 0x7e5c02fa, 0xff016d06    ; 025f8: v_mov_b32_dpp v46, v6 row_xmask:13 row_mask:0xf bank_mask:0xf
    dd 0x7c224722    ; 02600: v_cmp_lt_f32_e32 vcc_lo, v34, v35
    dd 0xd4110001, 0x02024721    ; 02604: v_cmp_lt_f32_e64 s1, v33, v35
    dd 0xd4110002, 0x0202471d    ; 0260c: v_cmp_lt_f32_e64 s2, v29, v35
    dd 0xd4110003, 0x0202471e    ; 02614: v_cmp_lt_f32_e64 s3, v30, v35
    dd 0xd4110004, 0x0202471f    ; 0261c: v_cmp_lt_f32_e64 s4, v31, v35
    dd 0xd4110005, 0x02024720    ; 02624: v_cmp_lt_f32_e64 s5, v32, v35
    dd 0xd4110006, 0x02024922    ; 0262c: v_cmp_lt_f32_e64 s6, v34, v36
    dd 0xd4110007, 0x02024921    ; 02634: v_cmp_lt_f32_e64 s7, v33, v36
    dd 0xd4110008, 0x0202491d    ; 0263c: v_cmp_lt_f32_e64 s8, v29, v36
    dd 0xd4110009, 0x0202491e    ; 02644: v_cmp_lt_f32_e64 s9, v30, v36
    dd 0xd411000a, 0x0202491f    ; 0264c: v_cmp_lt_f32_e64 s10, v31, v36
    dd 0xd411000b, 0x02024b22    ; 02654: v_cmp_lt_f32_e64 s11, v34, v37
    dd 0xd411000c, 0x02024b21    ; 0265c: v_cmp_lt_f32_e64 s12, v33, v37
    dd 0xd411000d, 0x02024b1d    ; 02664: v_cmp_lt_f32_e64 s13, v29, v37
    dd 0xd411000e, 0x02024b1e    ; 0266c: v_cmp_lt_f32_e64 s14, v30, v37
    dd 0xd411000f, 0x02024d22    ; 02674: v_cmp_lt_f32_e64 s15, v34, v38
    dd 0xd4110010, 0x02024d21    ; 0267c: v_cmp_lt_f32_e64 s16, v33, v38
    dd 0xd4110011, 0x02024d1d    ; 02684: v_cmp_lt_f32_e64 s17, v29, v38
    dd 0xd4110012, 0x02024f22    ; 0268c: v_cmp_lt_f32_e64 s18, v34, v39
    dd 0xd4110013, 0x02024f21    ; 02694: v_cmp_lt_f32_e64 s19, v33, v39
    dd 0xd4110014, 0x02025122    ; 0269c: v_cmp_lt_f32_e64 s20, v34, v40
    dd 0xd4110015, 0x02025322    ; 026a4: v_cmp_lt_f32_e64 s21, v34, v41
    dd 0xd4110016, 0x02025321    ; 026ac: v_cmp_lt_f32_e64 s22, v33, v41
    dd 0xd4110017, 0x0202531d    ; 026b4: v_cmp_lt_f32_e64 s23, v29, v41
    dd 0xd4110018, 0x0202531e    ; 026bc: v_cmp_lt_f32_e64 s24, v30, v41
    dd 0xd4110019, 0x0202531f    ; 026c4: v_cmp_lt_f32_e64 s25, v31, v41
    dd 0xd411001a, 0x02025320    ; 026cc: v_cmp_lt_f32_e64 s26, v32, v41
    dd 0xd411001b, 0x02025522    ; 026d4: v_cmp_lt_f32_e64 s27, v34, v42
    dd 0xd411001c, 0x02025521    ; 026dc: v_cmp_lt_f32_e64 s28, v33, v42
    dd 0xd411001d, 0x0202551d    ; 026e4: v_cmp_lt_f32_e64 s29, v29, v42
    dd 0xd411001e, 0x0202551e    ; 026ec: v_cmp_lt_f32_e64 s30, v30, v42
    dd 0xd411001f, 0x0202551f    ; 026f4: v_cmp_lt_f32_e64 s31, v31, v42
    dd 0xd4110021, 0x02025722    ; 026fc: v_cmp_lt_f32_e64 s33, v34, v43
    dd 0xd4110022, 0x02025721    ; 02704: v_cmp_lt_f32_e64 s34, v33, v43
    dd 0xd4110023, 0x0202571d    ; 0270c: v_cmp_lt_f32_e64 s35, v29, v43
    dd 0xd4110024, 0x0202571e    ; 02714: v_cmp_lt_f32_e64 s36, v30, v43
    dd 0xd4110025, 0x02025922    ; 0271c: v_cmp_lt_f32_e64 s37, v34, v44
    dd 0xd4110026, 0x02025921    ; 02724: v_cmp_lt_f32_e64 s38, v33, v44
    dd 0xd4110027, 0x0202591d    ; 0272c: v_cmp_lt_f32_e64 s39, v29, v44
    dd 0xd4110028, 0x02025b22    ; 02734: v_cmp_lt_f32_e64 s40, v34, v45
    dd 0xd4110029, 0x02025b21    ; 0273c: v_cmp_lt_f32_e64 s41, v33, v45
    dd 0xd411002a, 0x02025d22    ; 02744: v_cmp_lt_f32_e64 s42, v34, v46
    dd 0xd5010023, 0x01a90280    ; 0274c: v_cndmask_b32_e64 v35, 0, 1, vcc_lo
    dd 0xd5010024, 0x00050280    ; 02754: v_cndmask_b32_e64 v36, 0, 1, s1
    dd 0xd5010025, 0x00090280    ; 0275c: v_cndmask_b32_e64 v37, 0, 1, s2
    dd 0xd5010026, 0x000d0280    ; 02764: v_cndmask_b32_e64 v38, 0, 1, s3
    dd 0xd5010027, 0x00110280    ; 0276c: v_cndmask_b32_e64 v39, 0, 1, s4
    dd 0xd5010028, 0x00150280    ; 02774: v_cndmask_b32_e64 v40, 0, 1, s5
    dd 0xd5010029, 0x002d0280    ; 0277c: v_cndmask_b32_e64 v41, 0, 1, s11
    dd 0xd501002a, 0x00310280    ; 02784: v_cndmask_b32_e64 v42, 0, 1, s12
    dd 0xd501002b, 0x00350280    ; 0278c: v_cndmask_b32_e64 v43, 0, 1, s13
    dd 0xd501002c, 0x00390280    ; 02794: v_cndmask_b32_e64 v44, 0, 1, s14
    dd 0xd501002d, 0x00490280    ; 0279c: v_cndmask_b32_e64 v45, 0, 1, s18
    dd 0xd501002e, 0x004d0280    ; 027a4: v_cndmask_b32_e64 v46, 0, 1, s19
    dd 0xd501002f, 0x00550280    ; 027ac: v_cndmask_b32_e64 v47, 0, 1, s21
    dd 0xd5010030, 0x005d0280    ; 027b4: v_cndmask_b32_e64 v48, 0, 1, s23
    dd 0xd5010031, 0x00650280    ; 027bc: v_cndmask_b32_e64 v49, 0, 1, s25
    dd 0xd5010032, 0x00710280    ; 027c4: v_cndmask_b32_e64 v50, 0, 1, s28
    dd 0xd5010033, 0x00790280    ; 027cc: v_cndmask_b32_e64 v51, 0, 1, s30
    dd 0xd5010034, 0x00850280    ; 027d4: v_cndmask_b32_e64 v52, 0, 1, s33
    dd 0xd5010035, 0x008d0280    ; 027dc: v_cndmask_b32_e64 v53, 0, 1, s35
    dd 0xd5010036, 0x00990280    ; 027e4: v_cndmask_b32_e64 v54, 0, 1, s38
    dd 0xd5010037, 0x00a10280    ; 027ec: v_cndmask_b32_e64 v55, 0, 1, s40
    dd 0xd5207c19, 0x001a4719    ; 027f4: v_add_co_ci_u32_e64 v25, null, v25, v35, s6
    dd 0xd5207c05, 0x001e4905    ; 027fc: v_add_co_ci_u32_e64 v5, null, v5, v36, s7
    dd 0xd5207c04, 0x00224b04    ; 02804: v_add_co_ci_u32_e64 v4, null, v4, v37, s8
    dd 0xd5207c03, 0x00264d03    ; 0280c: v_add_co_ci_u32_e64 v3, null, v3, v38, s9
    dd 0xd5207c02, 0x002a4f02    ; 02814: v_add_co_ci_u32_e64 v2, null, v2, v39, s10
    dd 0xd5207c01, 0x006a5101    ; 0281c: v_add_co_ci_u32_e64 v1, null, v1, v40, s26
    dd 0xd5207c19, 0x003e5319    ; 02824: v_add_co_ci_u32_e64 v25, null, v25, v41, s15
    dd 0xd5207c05, 0x00425505    ; 0282c: v_add_co_ci_u32_e64 v5, null, v5, v42, s16
    dd 0xd5207c04, 0x00465704    ; 02834: v_add_co_ci_u32_e64 v4, null, v4, v43, s17
    dd 0xd5207c03, 0x00625903    ; 0283c: v_add_co_ci_u32_e64 v3, null, v3, v44, s24
    dd 0xd5207c02, 0x007e6302    ; 02844: v_add_co_ci_u32_e64 v2, null, v2, v49, s31
    dd 0xd5207c19, 0x00525b19    ; 0284c: v_add_co_ci_u32_e64 v25, null, v25, v45, s20
    dd 0xd5207c05, 0x005a5d05    ; 02854: v_add_co_ci_u32_e64 v5, null, v5, v46, s22
    dd 0xd5207c04, 0x00766104    ; 0285c: v_add_co_ci_u32_e64 v4, null, v4, v48, s29
    dd 0xd5207c03, 0x00926703    ; 02864: v_add_co_ci_u32_e64 v3, null, v3, v51, s36
    dd 0xbf870214    ; 0286c: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd5207c19, 0x006e5f19    ; 02870: v_add_co_ci_u32_e64 v25, null, v25, v47, s27
    dd 0xd5207c05, 0x008a6505    ; 02878: v_add_co_ci_u32_e64 v5, null, v5, v50, s34
    dd 0xbf870194    ; 02880: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd5207c04, 0x009e6b04    ; 02884: v_add_co_ci_u32_e64 v4, null, v4, v53, s39
    dd 0xd5207c19, 0x00966919    ; 0288c: v_add_co_ci_u32_e64 v25, null, v25, v52, s37
    dd 0xbf870113    ; 02894: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5207c05, 0x00a66d05    ; 02898: v_add_co_ci_u32_e64 v5, null, v5, v54, s41
    dd 0xd5207c19, 0x00aa6f19    ; 028a0: v_add_co_ci_u32_e64 v25, null, v25, v55, s42
    dd 0xbf880f9f    ; 028a8: s_wait_alu depctr_va_vdst(0)
    dd 0x7e4602fa, 0xff016e1a    ; 028ac: v_mov_b32_dpp v35, v26 row_xmask:14 row_mask:0xf bank_mask:0xf
    dd 0x7e4802fa, 0xff016e16    ; 028b4: v_mov_b32_dpp v36, v22 row_xmask:14 row_mask:0xf bank_mask:0xf
    dd 0x7e4a02fa, 0xff016e12    ; 028bc: v_mov_b32_dpp v37, v18 row_xmask:14 row_mask:0xf bank_mask:0xf
    dd 0x7e4c02fa, 0xff016e0e    ; 028c4: v_mov_b32_dpp v38, v14 row_xmask:14 row_mask:0xf bank_mask:0xf
    dd 0x7e4e02fa, 0xff016e0a    ; 028cc: v_mov_b32_dpp v39, v10 row_xmask:14 row_mask:0xf bank_mask:0xf
    dd 0x7e5002fa, 0xff016e06    ; 028d4: v_mov_b32_dpp v40, v6 row_xmask:14 row_mask:0xf bank_mask:0xf
    dd 0x7e3402fa, 0xff016f1a    ; 028dc: v_mov_b32_dpp v26, v26 row_xmask:15 row_mask:0xf bank_mask:0xf
    dd 0x7e2c02fa, 0xff016f16    ; 028e4: v_mov_b32_dpp v22, v22 row_xmask:15 row_mask:0xf bank_mask:0xf
    dd 0x7e2402fa, 0xff016f12    ; 028ec: v_mov_b32_dpp v18, v18 row_xmask:15 row_mask:0xf bank_mask:0xf
    dd 0x7e1c02fa, 0xff016f0e    ; 028f4: v_mov_b32_dpp v14, v14 row_xmask:15 row_mask:0xf bank_mask:0xf
    dd 0x7e1402fa, 0xff016f0a    ; 028fc: v_mov_b32_dpp v10, v10 row_xmask:15 row_mask:0xf bank_mask:0xf
    dd 0x7e0c02fa, 0xff016f06    ; 02904: v_mov_b32_dpp v6, v6 row_xmask:15 row_mask:0xf bank_mask:0xf
    dd 0x7c224722    ; 0290c: v_cmp_lt_f32_e32 vcc_lo, v34, v35
    dd 0xd4110001, 0x02024721    ; 02910: v_cmp_lt_f32_e64 s1, v33, v35
    dd 0xd4110002, 0x0202471d    ; 02918: v_cmp_lt_f32_e64 s2, v29, v35
    dd 0xd4110003, 0x0202471e    ; 02920: v_cmp_lt_f32_e64 s3, v30, v35
    dd 0xd4110004, 0x0202471f    ; 02928: v_cmp_lt_f32_e64 s4, v31, v35
    dd 0xd4110005, 0x02024720    ; 02930: v_cmp_lt_f32_e64 s5, v32, v35
    dd 0xd4110006, 0x02024922    ; 02938: v_cmp_lt_f32_e64 s6, v34, v36
    dd 0xd4110007, 0x02024921    ; 02940: v_cmp_lt_f32_e64 s7, v33, v36
    dd 0xd4110008, 0x0202491d    ; 02948: v_cmp_lt_f32_e64 s8, v29, v36
    dd 0xd4110009, 0x0202491e    ; 02950: v_cmp_lt_f32_e64 s9, v30, v36
    dd 0xd411000a, 0x0202491f    ; 02958: v_cmp_lt_f32_e64 s10, v31, v36
    dd 0xd411000b, 0x02024b22    ; 02960: v_cmp_lt_f32_e64 s11, v34, v37
    dd 0xd411000c, 0x02024b21    ; 02968: v_cmp_lt_f32_e64 s12, v33, v37
    dd 0xd411000d, 0x02024b1d    ; 02970: v_cmp_lt_f32_e64 s13, v29, v37
    dd 0xd411000e, 0x02024b1e    ; 02978: v_cmp_lt_f32_e64 s14, v30, v37
    dd 0xd411000f, 0x02024d22    ; 02980: v_cmp_lt_f32_e64 s15, v34, v38
    dd 0xd4110010, 0x02024d21    ; 02988: v_cmp_lt_f32_e64 s16, v33, v38
    dd 0xd4110011, 0x02024d1d    ; 02990: v_cmp_lt_f32_e64 s17, v29, v38
    dd 0xd4110012, 0x02024f22    ; 02998: v_cmp_lt_f32_e64 s18, v34, v39
    dd 0xd4110013, 0x02024f21    ; 029a0: v_cmp_lt_f32_e64 s19, v33, v39
    dd 0xd4110014, 0x02025122    ; 029a8: v_cmp_lt_f32_e64 s20, v34, v40
    dd 0xd4110015, 0x02023522    ; 029b0: v_cmp_lt_f32_e64 s21, v34, v26
    dd 0xd4110016, 0x02023521    ; 029b8: v_cmp_lt_f32_e64 s22, v33, v26
    dd 0xd4110017, 0x0202351d    ; 029c0: v_cmp_lt_f32_e64 s23, v29, v26
    dd 0xd4110018, 0x0202351e    ; 029c8: v_cmp_lt_f32_e64 s24, v30, v26
    dd 0xd4110019, 0x0202351f    ; 029d0: v_cmp_lt_f32_e64 s25, v31, v26
    dd 0xd411001a, 0x02023520    ; 029d8: v_cmp_lt_f32_e64 s26, v32, v26
    dd 0xd411001b, 0x02022d22    ; 029e0: v_cmp_lt_f32_e64 s27, v34, v22
    dd 0xd411001c, 0x02022d21    ; 029e8: v_cmp_lt_f32_e64 s28, v33, v22
    dd 0xd411001d, 0x02022d1d    ; 029f0: v_cmp_lt_f32_e64 s29, v29, v22
    dd 0xd411001e, 0x02022d1e    ; 029f8: v_cmp_lt_f32_e64 s30, v30, v22
    dd 0xd411001f, 0x02022d1f    ; 02a00: v_cmp_lt_f32_e64 s31, v31, v22
    dd 0xd4110021, 0x02022522    ; 02a08: v_cmp_lt_f32_e64 s33, v34, v18
    dd 0xd4110022, 0x02022521    ; 02a10: v_cmp_lt_f32_e64 s34, v33, v18
    dd 0xd4110023, 0x0202251d    ; 02a18: v_cmp_lt_f32_e64 s35, v29, v18
    dd 0xd4110024, 0x0202251e    ; 02a20: v_cmp_lt_f32_e64 s36, v30, v18
    dd 0xd4110025, 0x02021d22    ; 02a28: v_cmp_lt_f32_e64 s37, v34, v14
    dd 0xd4110026, 0x02021d21    ; 02a30: v_cmp_lt_f32_e64 s38, v33, v14
    dd 0xd4110027, 0x02021d1d    ; 02a38: v_cmp_lt_f32_e64 s39, v29, v14
    dd 0xd4110028, 0x02021522    ; 02a40: v_cmp_lt_f32_e64 s40, v34, v10
    dd 0xd4110029, 0x02020d22    ; 02a48: v_cmp_lt_f32_e64 s41, v34, v6
    dd 0xd411002a, 0x02021521    ; 02a50: v_cmp_lt_f32_e64 s42, v33, v10
    dd 0xd5010006, 0x01a90280    ; 02a58: v_cndmask_b32_e64 v6, 0, 1, vcc_lo
    dd 0xd501000a, 0x00050280    ; 02a60: v_cndmask_b32_e64 v10, 0, 1, s1
    dd 0xd501000e, 0x00090280    ; 02a68: v_cndmask_b32_e64 v14, 0, 1, s2
    dd 0xd5010012, 0x000d0280    ; 02a70: v_cndmask_b32_e64 v18, 0, 1, s3
    dd 0xd5010016, 0x00110280    ; 02a78: v_cndmask_b32_e64 v22, 0, 1, s4
    dd 0xd501001a, 0x00150280    ; 02a80: v_cndmask_b32_e64 v26, 0, 1, s5
    dd 0xd501001d, 0x002d0280    ; 02a88: v_cndmask_b32_e64 v29, 0, 1, s11
    dd 0xd501001e, 0x00310280    ; 02a90: v_cndmask_b32_e64 v30, 0, 1, s12
    dd 0xd501001f, 0x00350280    ; 02a98: v_cndmask_b32_e64 v31, 0, 1, s13
    dd 0xd5010020, 0x00390280    ; 02aa0: v_cndmask_b32_e64 v32, 0, 1, s14
    dd 0xd5010021, 0x00490280    ; 02aa8: v_cndmask_b32_e64 v33, 0, 1, s18
    dd 0xd5010022, 0x004d0280    ; 02ab0: v_cndmask_b32_e64 v34, 0, 1, s19
    dd 0xd5010023, 0x00550280    ; 02ab8: v_cndmask_b32_e64 v35, 0, 1, s21
    dd 0xd5010024, 0x005d0280    ; 02ac0: v_cndmask_b32_e64 v36, 0, 1, s23
    dd 0xd5010025, 0x00650280    ; 02ac8: v_cndmask_b32_e64 v37, 0, 1, s25
    dd 0xd5010026, 0x00710280    ; 02ad0: v_cndmask_b32_e64 v38, 0, 1, s28
    dd 0xd5010027, 0x00790280    ; 02ad8: v_cndmask_b32_e64 v39, 0, 1, s30
    dd 0xd5010028, 0x00850280    ; 02ae0: v_cndmask_b32_e64 v40, 0, 1, s33
    dd 0xd5010029, 0x008d0280    ; 02ae8: v_cndmask_b32_e64 v41, 0, 1, s35
    dd 0xd501002a, 0x00990280    ; 02af0: v_cndmask_b32_e64 v42, 0, 1, s38
    dd 0xd501002b, 0x00a10280    ; 02af8: v_cndmask_b32_e64 v43, 0, 1, s40
    dd 0xd5207c06, 0x001a0d19    ; 02b00: v_add_co_ci_u32_e64 v6, null, v25, v6, s6
    dd 0xd5207c05, 0x001e1505    ; 02b08: v_add_co_ci_u32_e64 v5, null, v5, v10, s7
    dd 0xd5207c04, 0x00221d04    ; 02b10: v_add_co_ci_u32_e64 v4, null, v4, v14, s8
    dd 0xd5207c03, 0x00262503    ; 02b18: v_add_co_ci_u32_e64 v3, null, v3, v18, s9
    dd 0xd5207c02, 0x002a2d02    ; 02b20: v_add_co_ci_u32_e64 v2, null, v2, v22, s10
    dd 0xd5207c01, 0x006a3501    ; 02b28: v_add_co_ci_u32_e64 v1, null, v1, v26, s26
    dd 0xd5207c06, 0x003e3b06    ; 02b30: v_add_co_ci_u32_e64 v6, null, v6, v29, s15
    dd 0xd5207c05, 0x00423d05    ; 02b38: v_add_co_ci_u32_e64 v5, null, v5, v30, s16
    dd 0xd5207c04, 0x00463f04    ; 02b40: v_add_co_ci_u32_e64 v4, null, v4, v31, s17
    dd 0xd5207c03, 0x00624103    ; 02b48: v_add_co_ci_u32_e64 v3, null, v3, v32, s24
    dd 0xd5207c02, 0x007e4b02    ; 02b50: v_add_co_ci_u32_e64 v2, null, v2, v37, s31
    dd 0xd5207c06, 0x00524306    ; 02b58: v_add_co_ci_u32_e64 v6, null, v6, v33, s20
    dd 0xd5207c05, 0x005a4505    ; 02b60: v_add_co_ci_u32_e64 v5, null, v5, v34, s22
    dd 0xd5207c04, 0x00764904    ; 02b68: v_add_co_ci_u32_e64 v4, null, v4, v36, s29
    dd 0xd5207c03, 0x00924f03    ; 02b70: v_add_co_ci_u32_e64 v3, null, v3, v39, s36
    dd 0xbf870214    ; 02b78: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd5207c06, 0x006e4706    ; 02b7c: v_add_co_ci_u32_e64 v6, null, v6, v35, s27
    dd 0xd5207c05, 0x008a4d05    ; 02b84: v_add_co_ci_u32_e64 v5, null, v5, v38, s34
    dd 0xbf870194    ; 02b8c: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd5207c04, 0x009e5304    ; 02b90: v_add_co_ci_u32_e64 v4, null, v4, v41, s39
    dd 0xd5207c06, 0x00965106    ; 02b98: v_add_co_ci_u32_e64 v6, null, v6, v40, s37
    dd 0xbf870113    ; 02ba0: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5207c05, 0x00aa5505    ; 02ba4: v_add_co_ci_u32_e64 v5, null, v5, v42, s42
    dd 0xd5207c06, 0x00a65706    ; 02bac: v_add_co_ci_u32_e64 v6, null, v6, v43, s41
    dd 0xbf880f9f    ; 02bb4: s_wait_alu depctr_va_vdst(0)
    dd 0x30141285    ; 02bb8: v_lshlrev_b32_e32 v10, 5, v9
    dd 0xbe81007e    ; 02bbc: s_mov_b32 s1, exec_lo
    dd 0x7d980c86    ; 02bc0: v_cmpx_gt_u32_e32 6, v6
    dd 0xbf870002    ; 02bc4: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd6460006, 0x04290506    ; 02bc8: v_lshl_add_u32 v6, v6, 2, v10
    dd 0xbf880f9f    ; 02bd0: s_wait_alu depctr_va_vdst(0)
    dd 0xd83c2321, 0x001c1b06    ; 02bd4: ds_store_2addr_stride64_b32 v6, v27, v28 offset0:33 offset1:35
    dd 0x8c7e017e    ; 02bdc: s_or_b32 exec_lo, exec_lo, s1
    dd 0xbf870009    ; 02be0: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe81007e    ; 02be4: s_mov_b32 s1, exec_lo
    dd 0x7d980a86    ; 02be8: v_cmpx_gt_u32_e32 6, v5
    dd 0xd6460005, 0x04290505    ; 02bec: v_lshl_add_u32 v5, v5, 2, v10
    dd 0xbf880f9f    ; 02bf4: s_wait_alu depctr_va_vdst(0)
    dd 0xd83c2321, 0x00181705    ; 02bf8: ds_store_2addr_stride64_b32 v5, v23, v24 offset0:33 offset1:35
    dd 0x8c7e017e    ; 02c00: s_or_b32 exec_lo, exec_lo, s1
    dd 0xbf870009    ; 02c04: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe81007e    ; 02c08: s_mov_b32 s1, exec_lo
    dd 0x7d980886    ; 02c0c: v_cmpx_gt_u32_e32 6, v4
    dd 0xd6460004, 0x04290504    ; 02c10: v_lshl_add_u32 v4, v4, 2, v10
    dd 0xbf880f9f    ; 02c18: s_wait_alu depctr_va_vdst(0)
    dd 0xd83c2321, 0x00141304    ; 02c1c: ds_store_2addr_stride64_b32 v4, v19, v20 offset0:33 offset1:35
    dd 0x8c7e017e    ; 02c24: s_or_b32 exec_lo, exec_lo, s1
    dd 0xbf870009    ; 02c28: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe81007e    ; 02c2c: s_mov_b32 s1, exec_lo
    dd 0x7d980686    ; 02c30: v_cmpx_gt_u32_e32 6, v3
    dd 0xd6460003, 0x04290503    ; 02c34: v_lshl_add_u32 v3, v3, 2, v10
    dd 0xbf880f9f    ; 02c3c: s_wait_alu depctr_va_vdst(0)
    dd 0xd83c2321, 0x00100f03    ; 02c40: ds_store_2addr_stride64_b32 v3, v15, v16 offset0:33 offset1:35
    dd 0x8c7e017e    ; 02c48: s_or_b32 exec_lo, exec_lo, s1
    dd 0xbf870009    ; 02c4c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe81007e    ; 02c50: s_mov_b32 s1, exec_lo
    dd 0x7d980486    ; 02c54: v_cmpx_gt_u32_e32 6, v2
    dd 0xd6460002, 0x04290502    ; 02c58: v_lshl_add_u32 v2, v2, 2, v10
    dd 0xbf880f9f    ; 02c60: s_wait_alu depctr_va_vdst(0)
    dd 0xd83c2321, 0x000c0b02    ; 02c64: ds_store_2addr_stride64_b32 v2, v11, v12 offset0:33 offset1:35
    dd 0x8c7e017e    ; 02c6c: s_or_b32 exec_lo, exec_lo, s1
    dd 0xbf870009    ; 02c70: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe81007e    ; 02c74: s_mov_b32 s1, exec_lo
    dd 0x7d980286    ; 02c78: v_cmpx_gt_u32_e32 6, v1
    dd 0xd6460001, 0x04290501    ; 02c7c: v_lshl_add_u32 v1, v1, 2, v10
    dd 0xbf880f9f    ; 02c84: s_wait_alu depctr_va_vdst(0)
    dd 0xd83c2321, 0x00080701    ; 02c88: ds_store_2addr_stride64_b32 v1, v7, v8 offset0:33 offset1:35
    dd 0x8c7e017e    ; 02c90: s_or_b32 exec_lo, exec_lo, s1
    dd 0xbfc60000    ; 02c94: s_wait_dscnt 0x0
    dd 0x7c982286    ; 02c98: v_cmp_gt_u32_e32 vcc_lo, 6, v17
    dd 0x8b7e6a7e    ; 02c9c: s_and_b32 exec_lo, exec_lo, vcc_lo
    dd 0xbfa50065    ; 02ca0: s_cbranch_execz 101
    dd 0xbf88ff83    ; 02ca4: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd6350006, 0x04450d15    ; 02ca8: v_mad_u32 v6, v21, 6, v17
    dd 0x30022282    ; 02cb0: v_lshlrev_b32_e32 v1, 2, v17
    dd 0x7c942281    ; 02cb4: v_cmp_eq_u32_e32 vcc_lo, 1, v17
    dd 0xd44a0001, 0x02022282    ; 02cb8: v_cmp_eq_u32_e64 s1, 2, v17
    dd 0xd44a0002, 0x02022283    ; 02cc0: v_cmp_eq_u32_e64 s2, 3, v17
    dd 0xd44a0003, 0x02022284    ; 02cc8: v_cmp_eq_u32_e64 s3, 4, v17
    dd 0xd44a0004, 0x02022285    ; 02cd0: v_cmp_eq_u32_e64 s4, 5, v17
    dd 0x7e0e0280    ; 02cd8: v_mov_b32_e32 v7, 0
    dd 0xd60a0008, 0x0429ff09, 0xffffffec    ; 02cdc: v_mad_i32_i24 v8, v9, 0xffffffec, v10
    dd 0x1612128c    ; 02ce8: v_mul_u32_u24_e32 v9, 12, v9
    dd 0x4a16030a    ; 02cec: v_add_nc_u32_e32 v11, v10, v1
    dd 0xbf88df9f    ; 02cf0: s_wait_alu depctr_va_vdst(13)
    dd 0xdbfc2100, 0x0200000a    ; 02cf4: ds_load_b128 v[2:5], v10 offset:8448
    dd 0x3e0c0c82    ; 02cfc: v_lshlrev_b64_e32 v[6:7], 2, v[6:7]
    dd 0xd646000c, 0x04210311    ; 02d00: v_lshl_add_u32 v12, v17, 1, v8
    dd 0xd655000e, 0x04061308    ; 02d08: v_add3_u32 v14, v8, v9, v1
    dd 0xbf880f9f    ; 02d10: s_wait_alu depctr_va_vdst(0)
    dd 0xd9d82110, 0x0800000a    ; 02d14: ds_load_b64 v[8:9], v10 offset:8464
    dd 0xd8d82300, 0x0100000b    ; 02d1c: ds_load_b32 v1, v11 offset:8960
    dd 0xbf88ff83    ; 02d24: s_wait_alu depctr_vm_vsrc(0)
    dd 0x50140c2e    ; 02d28: v_add_nc_u64_e32 v[10:11], s[46:47], v[6:7]
    dd 0x500c0c30    ; 02d2c: v_add_nc_u64_e32 v[6:7], s[48:49], v[6:7]
    dd 0xbfc60002    ; 02d30: s_wait_dscnt 0x2
    dd 0xc9120480, 0x0f020702    ; 02d34: v_dual_add_f32 v15, 0, v2 :: v_dual_cndmask_b32 v2, v2, v3
    dd 0xbf8700c1    ; 02d3c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_1)
    dd 0xcf10910f, 0x00030102, 0x02010403    ; 02d40: v_dual_add_f32 v3, v15, v3 :: v_dual_cndmask_b32 v2, v2, v4, s1
    dd 0xbfc60000    ; 02d4c: s_wait_dscnt 0x0
    dd 0xbf883f9f    ; 02d50: s_wait_alu depctr_va_vdst(3)
    dd 0xbf880f9f    ; 02d54: s_wait_alu depctr_va_vdst(0)
    dd 0xee06807c, 0x00880000, 0x0000000a    ; 02d58: global_store_b32 v[10:11], v1, off scope:SCOPE_DEV
    dd 0xbfc50000    ; 02d64: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 02d68: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf109103, 0x00040102, 0x02020503    ; 02d6c: v_dual_add_f32 v3, v3, v4 :: v_dual_cndmask_b32 v2, v2, v5, s2
    dd 0xbf870091    ; 02d78: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf109103, 0x00050102, 0x02030803    ; 02d7c: v_dual_add_f32 v3, v3, v5 :: v_dual_cndmask_b32 v2, v2, v8, s3
    dd 0xcf109103, 0x00080102, 0x02040903    ; 02d88: v_dual_add_f32 v3, v3, v8 :: v_dual_cndmask_b32 v2, v2, v9, s4
    dd 0xbf870091    ; 02d94: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06061303    ; 02d98: v_add_f32_e32 v3, v3, v9
    dd 0x060606ff, 0x1e3ce508    ; 02d9c: v_add_f32_e32 v3, 0x1e3ce508, v3
    dd 0xbf870121    ; 02da4: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xd6fc7c04, 0x040a0703    ; 02da8: v_div_scale_f32 v4, null, v3, v3, v2
    dd 0xd6fc6a05, 0x040a0702    ; 02db0: v_div_scale_f32 v5, vcc_lo, v2, v3, v2
    dd 0x7e105504    ; 02db8: v_rcp_f32_e32 v8, v4
    dd 0x7e000000    ; 02dbc: v_nop
    dd 0xbf870095    ; 02dc0: s_delay_alu instid0(TRANS32_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6130009, 0x23ca1104    ; 02dc4: v_fma_f32 v9, -v4, v8, 1.0
    dd 0x56101109    ; 02dcc: v_fmac_f32_e32 v8, v9, v8
    dd 0xbf870091    ; 02dd0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x10121105    ; 02dd4: v_mul_f32_e32 v9, v5, v8
    dd 0xd613000a, 0x24161304    ; 02dd8: v_fma_f32 v10, -v4, v9, v5
    dd 0xbf870091    ; 02de0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x5612110a    ; 02de4: v_fmac_f32_e32 v9, v10, v8
    dd 0xd6130004, 0x24161304    ; 02de8: v_fma_f32 v4, -v4, v9, v5
    dd 0xbf870091    ; 02df0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6370004, 0x04261104    ; 02df4: v_div_fmas_f32 v4, v4, v8, v9
    dd 0xd6270002, 0x040a0704    ; 02dfc: v_div_fixup_f32 v2, v4, v3, v2
    dd 0xbf870001    ; 02e04: s_delay_alu instid0(VALU_DEP_1)
    dd 0x1004044b    ; 02e08: v_mul_f32_e32 v2, s75, v2
    dd 0xbf880f9f    ; 02e0c: s_wait_alu depctr_va_vdst(0)
    dd 0xbf880f9f    ; 02e10: s_wait_alu depctr_va_vdst(0)
    dd 0xee06807c, 0x01080000, 0x00000006    ; 02e14: global_store_b32 v[6:7], v2, off scope:SCOPE_DEV
    dd 0xbfc50000    ; 02e20: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 02e24: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd87c2680, 0x0000010c    ; 02e28: ds_store_b16 v12, v1 offset:9856
    dd 0xd8342500, 0x0000020e    ; 02e30: ds_store_b32 v14, v2 offset:9472
    dd 0x8c7e397e    ; 02e38: s_or_b32 exec_lo, exec_lo, s57
    dd 0xbfc10000    ; 02e3c: s_wait_storecnt 0x0
    dd 0xbfc60000    ; 02e40: s_wait_dscnt 0x0
    dd 0xbfc60000    ; 02e44: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 02e48: s_barrier_signal -1
    dd 0x8b017e38    ; 02e4c: s_and_b32 s1, s56, exec_lo
    dd 0xbf94ffff    ; 02e50: s_barrier_wait 0xffff
    dd 0xbfa102f3    ; 02e54: s_cbranch_scc0 755
    dd 0xbf078036    ; 02e58: s_cmp_lg_u32 s54, 0
    dd 0xbfa20001    ; 02e5c: s_cbranch_scc1 1
    dd 0xbe804ec3    ; 02e60: s_barrier_signal -3
    dd 0xbf94fffd    ; 02e64: s_barrier_wait 0xfffd
    dd 0xbfc10000    ; 02e68: s_wait_storecnt 0x0
    dd 0xee0ac07c, 0x00040000, 0x00000000    ; 02e6c: global_inv scope:SCOPE_SE
    dd 0xbfc00000    ; 02e78: s_wait_loadcnt 0x0
    dd 0xca220080, 0x03020082    ; 02e7c: v_dual_mov_b32 v3, 0 :: v_dual_lshlrev_b32 v2, 2, v0
    dd 0x96008634    ; 02e84: s_mul_i32 s0, s52, 6
    dd 0xbf880f9f    ; 02e88: s_wait_alu depctr_va_vdst(0)
    dd 0xd83c0400, 0x00030302    ; 02e8c: ds_store_2addr_stride64_b32 v2, v3, v3 offset1:4
    dd 0xd83c0c08, 0x00030302    ; 02e94: ds_store_2addr_stride64_b32 v2, v3, v3 offset0:8 offset1:12
    dd 0xd83c1410, 0x00030302    ; 02e9c: ds_store_2addr_stride64_b32 v2, v3, v3 offset0:16 offset1:20
    dd 0xbfc60000    ; 02ea4: s_wait_dscnt 0x0
    dd 0xbfc60000    ; 02ea8: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 02eac: s_barrier_signal -1
    dd 0xbf94ffff    ; 02eb0: s_barrier_wait 0xffff
    dd 0xbe81007e    ; 02eb4: s_mov_b32 s1, exec_lo
    dd 0x7d980000    ; 02eb8: v_cmpx_gt_u32_e32 s0, v0
    dd 0xbfa50025    ; 02ebc: s_cbranch_execz 37
    dd 0xbf88ff83    ; 02ec0: s_wait_alu depctr_vm_vsrc(0)
    dd 0x5004042e    ; 02ec4: v_add_nc_u64_e32 v[2:3], s[46:47], v[2:3]
    dd 0x160200ff, 0x00002aab    ; 02ec8: v_mul_u32_u24_e32 v1, 0x2aab, v0
    dd 0xbe820080    ; 02ed0: s_mov_b32 s2, 0
    dd 0x7e080300    ; 02ed4: v_mov_b32_e32 v4, v0
    dd 0xbf882f83    ; 02ed8: s_wait_alu depctr_va_vdst(2) depctr_vm_vsrc(0)
    dd 0xee05007c, 0x00000005, 0x00000002    ; 02edc: global_load_b32 v5, v[2:3], off
    dd 0xbfc50000    ; 02ee8: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 02eec: s_wait_alu depctr_vm_vsrc(0)
    dd 0x500404ff, 0x00000400    ; 02ef0: v_add_nc_u64_e32 v[2:3], 0x400, v[2:3]
    dd 0xcf555090, 0x00010093, 0x07000106    ; 02ef8: v_dual_lshrrev_b32 v6, 16, v1 :: v_dual_lshrrev_b32 v7, 19, v1
    dd 0x4a0808ff, 0x00000100    ; 02f04: v_add_nc_u32_e32 v4, 0x100, v4
    dd 0x4a0202ff, 0x002aab00    ; 02f0c: v_add_nc_u32_e32 v1, 0x2aab00, v1
    dd 0xbf870213    ; 02f14: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd5180006, 0x02010306    ; 02f18: v_lshlrev_b32_e64 v6, v6, 1
    dd 0x360e0eff, 0x00001ffc    ; 02f20: v_and_b32_e32 v7, 0x1ffc, v7
    dd 0xbf870134    ; 02f28: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0x7c960800    ; 02f2c: v_cmp_le_u32_e32 vcc_lo, s0, v4
    dd 0x8c02026a    ; 02f30: s_or_b32 s2, vcc_lo, s2
    dd 0xbfc00000    ; 02f34: s_wait_loadcnt 0x0
    dd 0xd6460005, 0x041d0905    ; 02f38: v_lshl_add_u32 v5, v5, 4, v7
    dd 0xbf880f9f    ; 02f40: s_wait_alu depctr_va_vdst(0)
    dd 0xd8280000, 0x00000605    ; 02f44: ds_or_b32 v5, v6
    dd 0x917e027e    ; 02f4c: s_and_not1_b32 exec_lo, exec_lo, s2
    dd 0xbfa6ffe1    ; 02f50: s_cbranch_execnz 65505
    dd 0x8c7e017e    ; 02f54: s_or_b32 exec_lo, exec_lo, s1
    dd 0xbfc60000    ; 02f58: s_wait_dscnt 0x0
    dd 0xbfc60000    ; 02f5c: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 02f60: s_barrier_signal -1
    dd 0xbf068036    ; 02f64: s_cmp_eq_u32 s54, 0
    dd 0xbf94ffff    ; 02f68: s_barrier_wait 0xffff
    dd 0xbfa1015f    ; 02f6c: s_cbranch_scc0 351
    dd 0xbf88ff83    ; 02f70: s_wait_alu depctr_vm_vsrc(0)
    dd 0x16021a8c    ; 02f74: v_mul_u32_u24_e32 v1, 12, v13
    dd 0x7c9a2280    ; 02f78: v_cmp_ne_u32_e32 vcc_lo, 0, v17
    dd 0xd4490000, 0x02022281    ; 02f7c: v_cmp_lt_u32_e64 s0, 1, v17
    dd 0xd4490001, 0x02022283    ; 02f84: v_cmp_lt_u32_e64 s1, 3, v17
    dd 0xd4490002, 0x02022287    ; 02f8c: v_cmp_lt_u32_e64 s2, 7, v17
    dd 0xd4490003, 0x02021a8f    ; 02f94: v_cmp_lt_u32_e64 s3, 15, v13
    dd 0xd44a0004, 0x02021a9f    ; 02f9c: v_cmp_eq_u32_e64 s4, 31, v13
    dd 0x30240284    ; 02fa4: v_lshlrev_b32_e32 v18, 4, v1
    dd 0xbf870001    ; 02fa8: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd60a0013, 0x04499d01    ; 02fac: v_mad_i32_i24 v19, v1, -14, v18
    dd 0xbf881f9f    ; 02fb4: s_wait_alu depctr_va_vdst(1)
    dd 0xdbfc0030, 0x02000012    ; 02fb8: ds_load_b128 v[2:5], v18 offset:48
    dd 0xdbfc0020, 0x06000012    ; 02fc0: ds_load_b128 v[6:9], v18 offset:32
    dd 0xdbfc0010, 0x0a000012    ; 02fc8: ds_load_b128 v[10:13], v18 offset:16
    dd 0xdbfc0000, 0x0e000012    ; 02fd0: ds_load_b128 v[14:17], v18
    dd 0xd6460001, 0x044d0301    ; 02fd8: v_lshl_add_u32 v1, v1, 1, v19
    dd 0xbf870001    ; 02fe0: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4a2802ff, 0x00001808    ; 02fe4: v_add_nc_u32_e32 v20, 0x1808, v1
    dd 0x4a2a02ff, 0x00001818    ; 02fec: v_add_nc_u32_e32 v21, 0x1818, v1
    dd 0x4a2c02ff, 0x00001800    ; 02ff4: v_add_nc_u32_e32 v22, 0x1800, v1
    dd 0xbfc60003    ; 02ffc: s_wait_dscnt 0x3
    dd 0xd71e0001, 0x02010105    ; 03000: v_bcnt_u32_b32 v1, v5, 0
    dd 0xbfc60002    ; 03008: s_wait_dscnt 0x2
    dd 0xd71e0005, 0x02010109    ; 0300c: v_bcnt_u32_b32 v5, v9, 0
    dd 0xbfc60001    ; 03014: s_wait_dscnt 0x1
    dd 0xd71e0009, 0x0201010d    ; 03018: v_bcnt_u32_b32 v9, v13, 0
    dd 0xbfc60000    ; 03020: s_wait_dscnt 0x0
    dd 0xd71e000d, 0x02010111    ; 03024: v_bcnt_u32_b32 v13, v17, 0
    dd 0xd71e0010, 0x02010110    ; 0302c: v_bcnt_u32_b32 v16, v16, 0
    dd 0xd71e000c, 0x0201010c    ; 03034: v_bcnt_u32_b32 v12, v12, 0
    dd 0xd71e0008, 0x02010108    ; 0303c: v_bcnt_u32_b32 v8, v8, 0
    dd 0xd71e0004, 0x02010104    ; 03044: v_bcnt_u32_b32 v4, v4, 0
    dd 0xd71e0002, 0x02010102    ; 0304c: v_bcnt_u32_b32 v2, v2, 0
    dd 0xd71e0006, 0x02010106    ; 03054: v_bcnt_u32_b32 v6, v6, 0
    dd 0xd71e000a, 0x0201010a    ; 0305c: v_bcnt_u32_b32 v10, v10, 0
    dd 0xd71e000e, 0x0201010e    ; 03064: v_bcnt_u32_b32 v14, v14, 0
    dd 0xbf870214    ; 0306c: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd71e0002, 0x02020503    ; 03070: v_bcnt_u32_b32 v2, v3, v2
    dd 0xd71e0003, 0x02020d07    ; 03078: v_bcnt_u32_b32 v3, v7, v6
    dd 0xbf870214    ; 03080: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd71e0006, 0x0202150b    ; 03084: v_bcnt_u32_b32 v6, v11, v10
    dd 0xd71e0007, 0x02021d0f    ; 0308c: v_bcnt_u32_b32 v7, v15, v14
    dd 0xbf870214    ; 03094: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd6550001, 0x04060902    ; 03098: v_add3_u32 v1, v2, v4, v1
    dd 0xd6550003, 0x04161103    ; 030a0: v_add3_u32 v3, v3, v8, v5
    dd 0xbf870214    ; 030a8: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd6550004, 0x04261906    ; 030ac: v_add3_u32 v4, v6, v12, v9
    dd 0xd6550002, 0x04362107    ; 030b4: v_add3_u32 v2, v7, v16, v13
    dd 0xbf870113    ; 030bc: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcf41008f, 0x0001008f, 0x06000305    ; 030c0: v_dual_add_nc_u32 v5, 15, v1 :: v_dual_add_nc_u32 v6, 15, v3
    dd 0xcf41008f, 0x0004008f, 0x08000207    ; 030cc: v_dual_add_nc_u32 v7, 15, v4 :: v_dual_add_nc_u32 v8, 15, v2
    dd 0x7f063901    ; 030d8: v_mov_b16_e32 v3.h, v1.l
    dd 0xbf870193    ; 030dc: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf555084, 0x00050084, 0x0e000601    ; 030e0: v_dual_lshrrev_b32 v1, 4, v5 :: v_dual_lshrrev_b32 v14, 4, v6
    dd 0xcf555084, 0x00070084, 0x17000805    ; 030ec: v_dual_lshrrev_b32 v5, 4, v7 :: v_dual_lshrrev_b32 v23, 4, v8
    dd 0x7f043904    ; 030f8: v_mov_b16_e32 v2.h, v4.l
    dd 0xbf870002    ; 030fc: s_delay_alu instid0(VALU_DEP_2)
    dd 0x4a302f05    ; 03100: v_add_nc_u32_e32 v24, v5, v23
    dd 0xbf881f9f    ; 03104: s_wait_alu depctr_va_vdst(1)
    dd 0xd9341e00, 0x00000213    ; 03108: ds_store_b64 v19, v[2:3] offset:7680
    dd 0xbf880f83    ; 03110: s_wait_alu depctr_va_vdst(0) depctr_vm_vsrc(0)
    dd 0xdbfc0070, 0x02000012    ; 03114: ds_load_b128 v[2:5], v18 offset:112
    dd 0xdbfc0040, 0x06000012    ; 0311c: ds_load_b128 v[6:9], v18 offset:64
    dd 0xdbfc0060, 0x0a000012    ; 03124: ds_load_b128 v[10:13], v18 offset:96
    dd 0x4a32310e    ; 0312c: v_add_nc_u32_e32 v25, v14, v24
    dd 0xbf880f9f    ; 03130: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc0050, 0x0e000012    ; 03134: ds_load_b128 v[14:17], v18 offset:80
    dd 0x4a343301    ; 0313c: v_add_nc_u32_e32 v26, v1, v25
    dd 0xbfc60003    ; 03140: s_wait_dscnt 0x3
    dd 0xd71e0001, 0x02010105    ; 03144: v_bcnt_u32_b32 v1, v5, 0
    dd 0xbfc60002    ; 0314c: s_wait_dscnt 0x2
    dd 0xd71e0005, 0x02010109    ; 03150: v_bcnt_u32_b32 v5, v9, 0
    dd 0xd71e0008, 0x02010108    ; 03158: v_bcnt_u32_b32 v8, v8, 0
    dd 0xbfc60001    ; 03160: s_wait_dscnt 0x1
    dd 0xd71e0009, 0x0201010d    ; 03164: v_bcnt_u32_b32 v9, v13, 0
    dd 0xbfc60000    ; 0316c: s_wait_dscnt 0x0
    dd 0xd71e000d, 0x02010111    ; 03170: v_bcnt_u32_b32 v13, v17, 0
    dd 0xd71e0010, 0x02010110    ; 03178: v_bcnt_u32_b32 v16, v16, 0
    dd 0xd71e000c, 0x0201010c    ; 03180: v_bcnt_u32_b32 v12, v12, 0
    dd 0xd71e0004, 0x02010104    ; 03188: v_bcnt_u32_b32 v4, v4, 0
    dd 0xd71e0002, 0x02010102    ; 03190: v_bcnt_u32_b32 v2, v2, 0
    dd 0xd71e000a, 0x0201010a    ; 03198: v_bcnt_u32_b32 v10, v10, 0
    dd 0xd71e000e, 0x0201010e    ; 031a0: v_bcnt_u32_b32 v14, v14, 0
    dd 0xd71e0006, 0x02010106    ; 031a8: v_bcnt_u32_b32 v6, v6, 0
    dd 0xbf870214    ; 031b0: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd71e0002, 0x02020503    ; 031b4: v_bcnt_u32_b32 v2, v3, v2
    dd 0xd71e0003, 0x0202150b    ; 031bc: v_bcnt_u32_b32 v3, v11, v10
    dd 0xbf870214    ; 031c4: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd71e000a, 0x02021d0f    ; 031c8: v_bcnt_u32_b32 v10, v15, v14
    dd 0xd71e0006, 0x02020d07    ; 031d0: v_bcnt_u32_b32 v6, v7, v6
    dd 0xbf870214    ; 031d8: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd6550001, 0x04060902    ; 031dc: v_add3_u32 v1, v2, v4, v1
    dd 0xd6550003, 0x04261903    ; 031e4: v_add3_u32 v3, v3, v12, v9
    dd 0xbf870214    ; 031ec: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd6550004, 0x0436210a    ; 031f0: v_add3_u32 v4, v10, v16, v13
    dd 0xd6550002, 0x04161106    ; 031f8: v_add3_u32 v2, v6, v8, v5
    dd 0xbf870113    ; 03200: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcf41008f, 0x0001008f, 0x06000305    ; 03204: v_dual_add_nc_u32 v5, 15, v1 :: v_dual_add_nc_u32 v6, 15, v3
    dd 0xcf41008f, 0x0004008f, 0x08000207    ; 03210: v_dual_add_nc_u32 v7, 15, v4 :: v_dual_add_nc_u32 v8, 15, v2
    dd 0x7f063901    ; 0321c: v_mov_b16_e32 v3.h, v1.l
    dd 0xbf870193    ; 03220: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf555084, 0x00050084, 0x1b000601    ; 03224: v_dual_lshrrev_b32 v1, 4, v5 :: v_dual_lshrrev_b32 v27, 4, v6
    dd 0xcf555084, 0x00070084, 0x0500080e    ; 03230: v_dual_lshrrev_b32 v14, 4, v7 :: v_dual_lshrrev_b32 v5, 4, v8
    dd 0x7f043904    ; 0323c: v_mov_b16_e32 v2.h, v4.l
    dd 0xbf870002    ; 03240: s_delay_alu instid0(VALU_DEP_2)
    dd 0x4a383505    ; 03244: v_add_nc_u32_e32 v28, v5, v26
    dd 0xbf881f9f    ; 03248: s_wait_alu depctr_va_vdst(1)
    dd 0xd9341e08, 0x00000213    ; 0324c: ds_store_b64 v19, v[2:3] offset:7688
    dd 0xbf880f83    ; 03254: s_wait_alu depctr_va_vdst(0) depctr_vm_vsrc(0)
    dd 0xdbfc0080, 0x02000012    ; 03258: ds_load_b128 v[2:5], v18 offset:128
    dd 0xdbfc0090, 0x06000012    ; 03260: ds_load_b128 v[6:9], v18 offset:144
    dd 0xdbfc00a0, 0x0a000012    ; 03268: ds_load_b128 v[10:13], v18 offset:160
    dd 0x4a3a390e    ; 03270: v_add_nc_u32_e32 v29, v14, v28
    dd 0xbf880f9f    ; 03274: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc00b0, 0x0e000012    ; 03278: ds_load_b128 v[14:17], v18 offset:176
    dd 0xbf88ff83    ; 03280: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a243b1b    ; 03284: v_add_nc_u32_e32 v18, v27, v29
    dd 0xbf870001    ; 03288: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4a362501    ; 0328c: v_add_nc_u32_e32 v27, v1, v18
    dd 0xbfc60003    ; 03290: s_wait_dscnt 0x3
    dd 0xd71e0001, 0x02010105    ; 03294: v_bcnt_u32_b32 v1, v5, 0
    dd 0xd71e0004, 0x02010104    ; 0329c: v_bcnt_u32_b32 v4, v4, 0
    dd 0xbfc60002    ; 032a4: s_wait_dscnt 0x2
    dd 0xd71e0005, 0x02010109    ; 032a8: v_bcnt_u32_b32 v5, v9, 0
    dd 0xd71e0008, 0x02010108    ; 032b0: v_bcnt_u32_b32 v8, v8, 0
    dd 0xbfc60001    ; 032b8: s_wait_dscnt 0x1
    dd 0xd71e0009, 0x0201010d    ; 032bc: v_bcnt_u32_b32 v9, v13, 0
    dd 0xd71e000c, 0x0201010c    ; 032c4: v_bcnt_u32_b32 v12, v12, 0
    dd 0xbfc60000    ; 032cc: s_wait_dscnt 0x0
    dd 0xd71e000d, 0x02010111    ; 032d0: v_bcnt_u32_b32 v13, v17, 0
    dd 0xd71e0010, 0x02010110    ; 032d8: v_bcnt_u32_b32 v16, v16, 0
    dd 0xd71e000e, 0x0201010e    ; 032e0: v_bcnt_u32_b32 v14, v14, 0
    dd 0xd71e000a, 0x0201010a    ; 032e8: v_bcnt_u32_b32 v10, v10, 0
    dd 0xd71e0006, 0x02010106    ; 032f0: v_bcnt_u32_b32 v6, v6, 0
    dd 0xd71e0002, 0x02010102    ; 032f8: v_bcnt_u32_b32 v2, v2, 0
    dd 0xbf870214    ; 03300: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd71e000e, 0x02021d0f    ; 03304: v_bcnt_u32_b32 v14, v15, v14
    dd 0xd71e000a, 0x0202150b    ; 0330c: v_bcnt_u32_b32 v10, v11, v10
    dd 0xbf870214    ; 03314: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd71e0006, 0x02020d07    ; 03318: v_bcnt_u32_b32 v6, v7, v6
    dd 0xd71e0002, 0x02020503    ; 03320: v_bcnt_u32_b32 v2, v3, v2
    dd 0xbf870214    ; 03328: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd6550007, 0x0436210e    ; 0332c: v_add3_u32 v7, v14, v16, v13
    dd 0xd6550003, 0x0426190a    ; 03334: v_add3_u32 v3, v10, v12, v9
    dd 0xbf870214    ; 0333c: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd6550005, 0x04161106    ; 03340: v_add3_u32 v5, v6, v8, v5
    dd 0xd6550002, 0x04060902    ; 03348: v_add3_u32 v2, v2, v4, v1
    dd 0xbf870194    ; 03350: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x4a020e8f    ; 03354: v_add_nc_u32_e32 v1, 15, v7
    dd 0xcf41008f, 0x0003008f, 0x06000504    ; 03358: v_dual_add_nc_u32 v4, 15, v3 :: v_dual_add_nc_u32 v6, 15, v5
    dd 0xbf8701a3    ; 03364: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0x4a10048f    ; 03368: v_add_nc_u32_e32 v8, 15, v2
    dd 0x7f063907    ; 0336c: v_mov_b16_e32 v3.h, v7.l
    dd 0xcf555084, 0x00010084, 0x04000401    ; 03370: v_dual_lshrrev_b32 v1, 4, v1 :: v_dual_lshrrev_b32 v4, 4, v4
    dd 0xbf870123    ; 0337c: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xcf555084, 0x00060084, 0x07000806    ; 03380: v_dual_lshrrev_b32 v6, 4, v6 :: v_dual_lshrrev_b32 v7, 4, v8
    dd 0x7f043905    ; 0338c: v_mov_b16_e32 v2.h, v5.l
    dd 0x4a103707    ; 03390: v_add_nc_u32_e32 v8, v7, v27
    dd 0xbf881f9f    ; 03394: s_wait_alu depctr_va_vdst(1)
    dd 0xd9341e10, 0x00000213    ; 03398: ds_store_b64 v19, v[2:3] offset:7696
    dd 0x4a181106    ; 033a0: v_add_nc_u32_e32 v12, v6, v8
    dd 0xbf8700a1    ; 033a4: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x4a1a1904    ; 033a8: v_add_nc_u32_e32 v13, v4, v12
    dd 0xbf88ff83    ; 033ac: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a041b01    ; 033b0: v_add_nc_u32_e32 v2, v1, v13
    dd 0xbf870091    ; 033b4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x7e0202fa, 0xff011102    ; 033b8: v_mov_b32_dpp v1, v2 row_shr:1 row_mask:0xf bank_mask:0xf
    dd 0x02020280    ; 033c0: v_cndmask_b32_e32 v1, 0, v1, vcc_lo
    dd 0xbf870091    ; 033c4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a020501    ; 033c8: v_add_nc_u32_e32 v1, v1, v2
    dd 0x7e0602fa, 0xff011201    ; 033cc: v_mov_b32_dpp v3, v1 row_shr:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 033d4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010003, 0x00020680    ; 033d8: v_cndmask_b32_e64 v3, 0, v3, s0
    dd 0x4a020701    ; 033e0: v_add_nc_u32_e32 v1, v1, v3
    dd 0xbf870091    ; 033e4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x7e0602fa, 0xff011401    ; 033e8: v_mov_b32_dpp v3, v1 row_shr:4 row_mask:0xf bank_mask:0xf
    dd 0xd5010003, 0x00060680    ; 033f0: v_cndmask_b32_e64 v3, 0, v3, s1
    dd 0xbf870091    ; 033f8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a020701    ; 033fc: v_add_nc_u32_e32 v1, v1, v3
    dd 0x7e0602fa, 0xff011801    ; 03400: v_mov_b32_dpp v3, v1 row_shr:8 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 03408: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010003, 0x000a0680    ; 0340c: v_cndmask_b32_e64 v3, 0, v3, s2
    dd 0x4a020701    ; 03414: v_add_nc_u32_e32 v1, v1, v3
    dd 0xbf870091    ; 03418: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd7600000, 0x02011f01    ; 0341c: v_readlane_b32 s0, v1, 15
    dd 0xd5010003, 0x000c0080    ; 03424: v_cndmask_b32_e64 v3, 0, s0, s3
    dd 0xbf870091    ; 0342c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a020701    ; 03430: v_add_nc_u32_e32 v1, v1, v3
    dd 0x4c040501    ; 03434: v_sub_nc_u32_e32 v2, v1, v2
    dd 0xbf870001    ; 03438: s_delay_alu instid0(VALU_DEP_1)
    dd 0xcf410102, 0x00170102, 0x05001c03    ; 0343c: v_dual_add_nc_u32 v3, v2, v23 :: v_dual_add_nc_u32 v5, v2, v28
    dd 0xcf410102, 0x001a0102, 0x07001904    ; 03448: v_dual_add_nc_u32 v4, v2, v26 :: v_dual_add_nc_u32 v7, v2, v25
    dd 0x4a0c3102    ; 03454: v_add_nc_u32_e32 v6, v2, v24
    dd 0xcf410102, 0x00080102, 0x08001b09    ; 03458: v_dual_add_nc_u32 v9, v2, v8 :: v_dual_add_nc_u32 v8, v2, v27
    dd 0xcf410102, 0x00120102, 0x0a001d0b    ; 03464: v_dual_add_nc_u32 v11, v2, v18 :: v_dual_add_nc_u32 v10, v2, v29
    dd 0xbf882f9f    ; 03470: s_wait_alu depctr_va_vdst(2)
    dd 0xd9380100, 0x00040614    ; 03474: ds_store_2addr_b64 v20, v[6:7], v[4:5] offset1:1
    dd 0xbf88ff83    ; 0347c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf410102, 0x000c0102, 0x05000d04    ; 03480: v_dual_add_nc_u32 v4, v2, v12 :: v_dual_add_nc_u32 v5, v2, v13
    dd 0xbf881f9f    ; 0348c: s_wait_alu depctr_va_vdst(1)
    dd 0xd9380100, 0x00080a15    ; 03490: ds_store_2addr_b64 v21, v[10:11], v[8:9] offset1:1
    dd 0xbf880f9f    ; 03498: s_wait_alu depctr_va_vdst(0)
    dd 0xd9380500, 0x00040216    ; 0349c: ds_store_2addr_b64 v22, v[2:3], v[4:5] offset1:5
    dd 0xbe802004    ; 034a4: s_and_saveexec_b32 s0, s4
    dd 0xbfa5000e    ; 034a8: s_cbranch_execz 14
    dd 0xbf88ff83    ; 034ac: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e040280    ; 034b0: v_mov_b32_e32 v2, 0
    dd 0xbf078035    ; 034b4: s_cmp_lg_u32 s53, 0
    dd 0xbf880f9f    ; 034b8: s_wait_alu depctr_va_vdst(0)
    dd 0xd8342740, 0x00000102    ; 034bc: ds_store_b32 v2, v1 offset:10048
    dd 0xbfa20007    ; 034c4: s_cbranch_scc1 7
    dd 0x7c9c0237    ; 034c8: v_cmp_ge_u32_e32 vcc_lo, s55, v1
    dd 0xbf88ff83    ; 034cc: s_wait_alu depctr_vm_vsrc(0)
    dd 0x020202c1    ; 034d0: v_cndmask_b32_e32 v1, -1, v1, vcc_lo
    dd 0xbf880f9f    ; 034d4: s_wait_alu depctr_va_vdst(0)
    dd 0xee068048, 0x00800000, 0x00000002    ; 034d8: global_store_b32 v2, v1, s[72:73]
    dd 0xbfc50000    ; 034e4: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 034e8: s_or_b32 exec_lo, exec_lo, s0
    dd 0xbfc60000    ; 034ec: s_wait_dscnt 0x0
    dd 0xbfc60000    ; 034f0: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 034f4: s_barrier_signal -1
    dd 0xbf88ff83    ; 034f8: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e020280    ; 034fc: v_mov_b32_e32 v1, 0
    dd 0xbf94ffff    ; 03500: s_barrier_wait 0xffff
    dd 0xbf880f9f    ; 03504: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d82740, 0x01000001    ; 03508: ds_load_b32 v1, v1 offset:10048
    dd 0xbfc60000    ; 03510: s_wait_dscnt 0x0
    dd 0x7c9c0237    ; 03514: v_cmp_ge_u32_e32 vcc_lo, s55, v1
    dd 0xbfa30162    ; 03518: s_cbranch_vccz 354
    dd 0xbe80007e    ; 0351c: s_mov_b32 s0, exec_lo
    dd 0x7d9800ff, 0x00000060    ; 03520: v_cmpx_gt_u32_e32 0x60, v0
    dd 0xbfa500e9    ; 03528: s_cbranch_execz 233
    dd 0x160600ff, 0x00002aab    ; 0352c: v_mul_u32_u24_e32 v3, 0x2aab, v0
    dd 0xbf870091    ; 03534: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x32040690    ; 03538: v_lshrrev_b32_e32 v2, 16, v3
    dd 0xd6560006, 0x01310702    ; 0353c: v_lshl_or_b32 v6, v2, 3, s76
    dd 0xbf870001    ; 03544: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7c980c34    ; 03548: v_cmp_gt_u32_e32 vcc_lo, s52, v6
    dd 0x8b7e6a7e    ; 0354c: s_and_b32 exec_lo, exec_lo, vcc_lo
    dd 0xbfa500df    ; 03550: s_cbranch_execz 223
    dd 0xbf88ff83    ; 03554: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd60a0001, 0x04018d02    ; 03558: v_mad_i32_i24 v1, v2, -6, v0
    dd 0x160e048c    ; 03560: v_mul_u32_u24_e32 v7, 12, v2
    dd 0xca2a0080, 0x04040692    ; 03564: v_dual_mov_b32 v4, 0 :: v_dual_lshrrev_b32 v5, 18, v3
    dd 0xbf870093    ; 0356c: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf451081, 0x00010082, 0x08000103    ; 03570: v_dual_lshlrev_b32 v3, 1, v1 :: v_dual_lshlrev_b32 v8, 2, v1
    dd 0xd60b0002, 0x040d1902    ; 0357c: v_mad_u32_u24 v2, v2, 12, v3
    dd 0xbf870002    ; 03584: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd6550003, 0x04220f07    ; 03588: v_add3_u32 v3, v7, v7, v8
    dd 0xbf881f9f    ; 03590: s_wait_alu depctr_va_vdst(1)
    dd 0xd8f02680, 0x02000002    ; 03594: ds_load_u16 v2, v2 offset:9856
    dd 0xbf880f9f    ; 0359c: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d82500, 0x03000003    ; 035a0: ds_load_b32 v3, v3 offset:9472
    dd 0xbfc60001    ; 035a8: s_wait_dscnt 0x1
    dd 0x300e0484    ; 035ac: v_lshlrev_b32_e32 v7, 4, v2
    dd 0xbe81007e    ; 035b0: s_mov_b32 s1, exec_lo
    dd 0x7d9a0a80    ; 035b4: v_cmpx_ne_u32_e32 0, v5
    dd 0xbfa50006    ; 035b8: s_cbranch_execz 6
    dd 0xbf881f9f    ; 035bc: s_wait_alu depctr_va_vdst(1)
    dd 0xd8d80000, 0x04000007    ; 035c0: ds_load_b32 v4, v7
    dd 0xbfc60000    ; 035c8: s_wait_dscnt 0x0
    dd 0xd71e0004, 0x02010104    ; 035cc: v_bcnt_u32_b32 v4, v4, 0
    dd 0x8c7e017e    ; 035d4: s_or_b32 exec_lo, exec_lo, s1
    dd 0xbf870009    ; 035d8: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe81007e    ; 035dc: s_mov_b32 s1, exec_lo
    dd 0x7d9200af    ; 035e0: v_cmpx_lt_u32_e32 47, v0
    dd 0xbfa50006    ; 035e4: s_cbranch_execz 6
    dd 0xbf882f9f    ; 035e8: s_wait_alu depctr_va_vdst(2)
    dd 0xd8d80004, 0x08000007    ; 035ec: ds_load_b32 v8, v7 offset:4
    dd 0xbfc60000    ; 035f4: s_wait_dscnt 0x0
    dd 0xd71e0004, 0x02020908    ; 035f8: v_bcnt_u32_b32 v4, v8, v4
    dd 0x8c7e017e    ; 03600: s_or_b32 exec_lo, exec_lo, s1
    dd 0xbf870009    ; 03604: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe81007e    ; 03608: s_mov_b32 s1, exec_lo
    dd 0x7d9200ff, 0x00000047    ; 0360c: v_cmpx_lt_u32_e32 0x47, v0
    dd 0xbfa50006    ; 03614: s_cbranch_execz 6
    dd 0xbf880f9f    ; 03618: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d80008, 0x00000007    ; 0361c: ds_load_b32 v0, v7 offset:8
    dd 0xbfc60000    ; 03624: s_wait_dscnt 0x0
    dd 0xd71e0004, 0x02020900    ; 03628: v_bcnt_u32_b32 v4, v0, v4
    dd 0x8c7e017e    ; 03630: s_or_b32 exec_lo, exec_lo, s1
    dd 0xd635000b, 0x04050d06    ; 03634: v_mad_u32 v11, v6, 6, v1
    dd 0x36000c9f    ; 0363c: v_and_b32_e32 v0, 31, v6
    dd 0xd6460005, 0x041d0505    ; 03640: v_lshl_add_u32 v5, v5, 2, v7
    dd 0xbf88ff83    ; 03648: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd60a0007, 0x041d9902    ; 0364c: v_mad_i32_i24 v7, v2, -12, v7
    dd 0x7e020280    ; 03654: v_mov_b32_e32 v1, 0
    dd 0xbf882f9f    ; 03658: s_wait_alu depctr_va_vdst(2)
    dd 0xd8d80000, 0x05000005    ; 0365c: ds_load_b32 v5, v5
    dd 0xbf881f9f    ; 03664: s_wait_alu depctr_va_vdst(1)
    dd 0xd8d81800, 0x08000007    ; 03668: ds_load_b32 v8, v7 offset:6144
    dd 0xbfc60001    ; 03670: s_wait_dscnt 0x1
    dd 0xd6100000, 0x04010105    ; 03674: v_bfe_u32 v0, v5, 0, v0
    dd 0xbf8700a1    ; 0367c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd71e000a, 0x02020900    ; 03680: v_bcnt_u32_b32 v10, v0, v4
    dd 0xbf88ff87    ; 03688: s_wait_alu depctr_vm_vsrc(1)
    dd 0xcf552084, 0x000a008f, 0x05400a00    ; 0368c: v_dual_lshrrev_b32 v0, 4, v10 :: v_dual_bitop2_b32 v5, 15, v10 bitop3:0x40
    dd 0xbfc60000    ; 03698: s_wait_dscnt 0x0
    dd 0xbf870121    ; 0369c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xcf411100, 0x00080082, 0x00000504    ; 036a0: v_dual_add_nc_u32 v4, v0, v8 :: v_dual_lshlrev_b32 v0, 2, v5
    dd 0x7c940a80    ; 036ac: v_cmp_eq_u32_e32 vcc_lo, 0, v5
    dd 0xd6fa0008, 0x00c9ff04, 0x000000d0    ; 036b0: v_mad_nc_u64_u32 v[8:9], v4, 0xd0, s[50:51]
    dd 0xbf870001    ; 036bc: s_delay_alu instid0(VALU_DEP_1)
    dd 0x50180108    ; 036c0: v_add_nc_u64_e32 v[12:13], v[8:9], v[0:1]
    dd 0xbf880f9f    ; 036c4: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850002    ; 036c8: s_clause 0x2
    dd 0xee06807c, 0x03000000, 0x0000100c    ; 036cc: global_store_b32 v[12:13], v6, off offset:16
    dd 0xee06807c, 0x01800000, 0x0000500c    ; 036d8: global_store_b32 v[12:13], v3, off offset:80
    dd 0xee06807c, 0x05800000, 0x0000900c    ; 036e4: global_store_b32 v[12:13], v11, off offset:144
    dd 0xbfc50000    ; 036f0: s_wait_xcnt 0x0
    dd 0x8b7e6a7e    ; 036f4: s_and_b32 exec_lo, exec_lo, vcc_lo
    dd 0xbfa50075    ; 036f8: s_cbranch_execz 117
    dd 0xca220101, 0x05000481    ; 036fc: v_dual_mov_b32 v5, v1 :: v_dual_lshlrev_b32 v0, 1, v2
    dd 0xbf870001    ; 03704: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4c000107    ; 03708: v_sub_nc_u32_e32 v0, v7, v0
    dd 0xbf880f9f    ; 0370c: s_wait_alu depctr_va_vdst(0)
    dd 0xd8f01e00, 0x00000000    ; 03710: ds_load_u16 v0, v0 offset:7680
    dd 0xbfc60000    ; 03718: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 0371c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4c161500    ; 03720: v_sub_nc_u32_e32 v11, v0, v10
    dd 0xbf870001    ; 03724: s_delay_alu instid0(VALU_DEP_1)
    dd 0x26061690    ; 03728: v_min_u32_e32 v3, 16, v11
    dd 0x7c981690    ; 0372c: v_cmp_gt_u32_e32 vcc_lo, 16, v11
    dd 0xbf881f9f    ; 03730: s_wait_alu depctr_va_vdst(1)
    dd 0xbf880f9f    ; 03734: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x01080000, 0x00000008    ; 03738: global_store_b128 v[8:9], v[2:5], off scope:SCOPE_DEV
    dd 0xbfc50000    ; 03744: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 03748: s_wait_alu depctr_vm_vsrc(0)
    dd 0x8b7e6a7e    ; 0374c: s_and_b32 exec_lo, exec_lo, vcc_lo
    dd 0xbfa5005f    ; 03750: s_cbranch_execz 95
    dd 0xd6fa0000, 0x0201ff04, 0x000000d0    ; 03754: v_mad_nc_u64_u32 v[0:1], v4, 0xd0, 0
    dd 0xbe820080    ; 03760: s_mov_b32 s2, 0
    dd 0xbe81007e    ; 03764: s_mov_b32 s1, exec_lo
    dd 0x7d9a168f    ; 03768: v_cmpx_ne_u32_e32 15, v11
    dd 0x8d01017e    ; 0376c: s_xor_b32 s1, exec_lo, s1
    dd 0xbfa60007    ; 03770: s_cbranch_execnz 7
    dd 0xbe813001    ; 03774: s_and_not1_saveexec_b32 s1, s1
    dd 0xbfa60031    ; 03778: s_cbranch_execnz 49
    dd 0x8c7e017e    ; 0377c: s_or_b32 exec_lo, exec_lo, s1
    dd 0xbf870009    ; 03780: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b7e027e    ; 03784: s_and_b32 exec_lo, exec_lo, s2
    dd 0xbfa60033    ; 03788: s_cbranch_execnz 51
    dd 0xbfa00050    ; 0378c: s_branch 80
    dd 0x4c140690    ; 03790: v_sub_nc_u32_e32 v10, 16, v3
    dd 0x7c981690    ; 03794: v_cmp_gt_u32_e32 vcc_lo, 16, v11
    dd 0x7e120280    ; 03798: v_mov_b32_e32 v9, 0
    dd 0x7e083a80    ; 0379c: v_mov_b64_e32 v[4:5], 0
    dd 0xbf870094    ; 037a0: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf212106, 0x0000009e, 0x0c400a07    ; 037a4: v_dual_mov_b32 v7, v6 :: v_dual_bitop2_b32 v12, 30, v10 bitop3:0x40
    dd 0xcf248090, 0x6a0b010c, 0x02000008    ; 037b0: v_dual_cndmask_b32 v8, 16, v11, vcc_lo :: v_dual_mov_b32 v2, v12
    dd 0xbf870091    ; 037bc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x30101082    ; 037c0: v_lshlrev_b32_e32 v8, 2, v8
    dd 0x50101100    ; 037c4: v_add_nc_u64_e32 v[8:9], v[0:1], v[8:9]
    dd 0xbf870091    ; 037c8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x50101032    ; 037cc: v_add_nc_u64_e32 v[8:9], s[50:51], v[8:9]
    dd 0x501010ff, 0x00000050    ; 037d0: v_add_nc_u64_e32 v[8:9], 0x50, v[8:9]
    dd 0xbf880f9f    ; 037d8: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850002    ; 037dc: s_clause 0x2
    dd 0xee06c07c, 0x03000000, 0xffffc008    ; 037e0: global_store_b64 v[8:9], v[6:7], off offset:-64
    dd 0xee06c07c, 0x02000000, 0x00000008    ; 037ec: global_store_b64 v[8:9], v[4:5], off
    dd 0xee06c07c, 0x02000000, 0x00004008    ; 037f8: global_store_b64 v[8:9], v[4:5], off offset:64
    dd 0xbfc50000    ; 03804: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 03808: s_wait_alu depctr_vm_vsrc(0)
    dd 0x50101088    ; 0380c: v_add_nc_u64_e32 v[8:9], 8, v[8:9]
    dd 0x4a0404c2    ; 03810: v_add_nc_u32_e32 v2, -2, v2
    dd 0xbf8704a1    ; 03814: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x7c940480    ; 03818: v_cmp_eq_u32_e32 vcc_lo, 0, v2
    dd 0x8c02026a    ; 0381c: s_or_b32 s2, vcc_lo, s2
    dd 0x917e027e    ; 03820: s_and_not1_b32 exec_lo, exec_lo, s2
    dd 0xbfa6ffec    ; 03824: s_cbranch_execnz 65516
    dd 0x8c7e027e    ; 03828: s_or_b32 exec_lo, exec_lo, s2
    dd 0x4a041903    ; 0382c: v_add_nc_u32_e32 v2, v3, v12
    dd 0xd44d0002, 0x0202190a    ; 03830: v_cmp_ne_u32_e64 s2, v10, v12
    dd 0xbe813001    ; 03838: s_and_not1_saveexec_b32 s1, s1
    dd 0xbfa5ffcf    ; 0383c: s_cbranch_execz 65487
    dd 0x8c027e02    ; 03840: s_or_b32 s2, s2, exec_lo
    dd 0x7e040303    ; 03844: v_mov_b32_e32 v2, v3
    dd 0x8c7e017e    ; 03848: s_or_b32 exec_lo, exec_lo, s1
    dd 0xbf870009    ; 0384c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b7e027e    ; 03850: s_and_b32 exec_lo, exec_lo, s2
    dd 0xbfa5001e    ; 03854: s_cbranch_execz 30
    dd 0xbf8700a1    ; 03858: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xca200080, 0x030404d0    ; 0385c: v_dual_mov_b32 v3, 0 :: v_dual_add_nc_u32 v4, -16, v2
    dd 0xbe810080    ; 03864: s_mov_b32 s1, 0
    dd 0xd6520000, 0x04010502    ; 03868: v_lshl_add_u64 v[0:1], v[2:3], 2, v[0:1]
    dd 0xbf870091    ; 03870: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x50000032    ; 03874: v_add_nc_u64_e32 v[0:1], s[50:51], v[0:1]
    dd 0x500000ff, 0x00000050    ; 03878: v_add_nc_u64_e32 v[0:1], 0x50, v[0:1]
    dd 0xbf880f9f    ; 03880: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850002    ; 03884: s_clause 0x2
    dd 0xee06807c, 0x03000000, 0xffffc000    ; 03888: global_store_b32 v[0:1], v6, off offset:-64
    dd 0xee06807c, 0x01800000, 0x00000000    ; 03894: global_store_b32 v[0:1], v3, off
    dd 0xee06807c, 0x01800000, 0x00004000    ; 038a0: global_store_b32 v[0:1], v3, off offset:64
    dd 0xbfc50000    ; 038ac: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 038b0: s_wait_alu depctr_vm_vsrc(0)
    dd 0x50000084    ; 038b4: v_add_nc_u64_e32 v[0:1], 4, v[0:1]
    dd 0xd7000204, 0x02010304    ; 038b8: v_add_co_u32 v4, s2, v4, 1
    dd 0x8c010102    ; 038c0: s_or_b32 s1, s2, s1
    dd 0xbf870009    ; 038c4: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x917e017e    ; 038c8: s_and_not1_b32 exec_lo, exec_lo, s1
    dd 0xbfa6ffec    ; 038cc: s_cbranch_execnz 65516
    dd 0x8c7e007e    ; 038d0: s_or_b32 exec_lo, exec_lo, s0
    dd 0xbfc10000    ; 038d4: s_wait_storecnt 0x0
    dd 0xbfb60003    ; 038d8: s_sendmsg sendmsg(MSG_DEALLOC_VGPRS)
    dd 0xbfb00000    ; 038dc: s_endpgm
    dd 0x3800004c    ; 038e0: v_or_b32_e32 v0, s76, v0
    dd 0xbe80007e    ; 038e4: s_mov_b32 s0, exec_lo
    dd 0xbf870001    ; 038e8: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d940080    ; 038ec: v_cmpx_eq_u32_e32 0, v0
    dd 0xbfa5f612    ; 038f0: s_cbranch_execz 62994
    dd 0xca100080, 0x000000c1    ; 038f4: v_dual_mov_b32 v0, 0 :: v_dual_mov_b32 v1, -1
    dd 0xbf880f9f    ; 038fc: s_wait_alu depctr_va_vdst(0)
    dd 0xee068048, 0x00800000, 0x00000000    ; 03900: global_store_b32 v0, v1, s[72:73]
    dd 0xbfb60003    ; 0390c: s_sendmsg sendmsg(MSG_DEALLOC_VGPRS)
    dd 0xbfb00000    ; 03910: s_endpgm
    dd 0xbe810080    ; 03914: s_mov_b32 s1, 0
    dd 0xbe82007e    ; 03918: s_mov_b32 s2, exec_lo
    dd 0x7d940080    ; 0391c: v_cmpx_eq_u32_e32 0, v0
    dd 0xbfa5001f    ; 03920: s_cbranch_execz 31
    dd 0x7e000000    ; 03924: v_nop
    dd 0x7e04028f    ; 03928: v_mov_b32_e32 v2, 15
    dd 0x8400824d    ; 0392c: s_lshl_b32 s0, s77, 2
    dd 0x7e06024d    ; 03930: v_mov_b32_e32 v3, s77
    dd 0xa980002c    ; 03934: s_add_nc_u64 s[0:1], s[44:45], s[0:1]
    dd 0xbf880f9f    ; 03938: s_wait_alu depctr_va_vdst(0)
    dd 0xee0fc02c, 0x01090000, 0x00000403    ; 0393c: global_atomic_inc_u32 v3, v2, s[44:45] offset:4 scale_offset scope:SCOPE_DEV
    dd 0xee05002c, 0x00090004, 0x00000403    ; 03948: global_load_b32 v4, v3, s[44:45] offset:4 scale_offset scope:SCOPE_DEV
    dd 0xbfc00000    ; 03954: s_wait_loadcnt 0x0
    dd 0x7c920887    ; 03958: v_cmp_lt_u32_e32 vcc_lo, 7, v4
    dd 0xbfa4000a    ; 0395c: s_cbranch_vccnz 10
    dd 0xbf88ff83    ; 03960: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e060280    ; 03964: v_mov_b32_e32 v3, 0
    dd 0xbf830000    ; 03968: s_sleep 0
    dd 0xbf880f9f    ; 0396c: s_wait_alu depctr_va_vdst(0)
    dd 0xee050000, 0x00080004, 0x00000403    ; 03970: global_load_b32 v4, v3, s[0:1] offset:4 scope:SCOPE_DEV
    dd 0xbfc00000    ; 0397c: s_wait_loadcnt 0x0
    dd 0x7c980888    ; 03980: v_cmp_gt_u32_e32 vcc_lo, 8, v4
    dd 0xbfa4fff8    ; 03984: s_cbranch_vccnz 65528
    dd 0xbf88ff83    ; 03988: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e060280    ; 0398c: v_mov_b32_e32 v3, 0
    dd 0xbf880f9f    ; 03990: s_wait_alu depctr_va_vdst(0)
    dd 0xee0fc000, 0x01080000, 0x00000403    ; 03994: global_atomic_inc_u32 v3, v2, s[0:1] offset:4 scope:SCOPE_DEV
    dd 0xbfc50000    ; 039a0: s_wait_xcnt 0x0
    dd 0x8c7e027e    ; 039a4: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbfc60000    ; 039a8: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 039ac: s_barrier_signal -1
    dd 0xbf94ffff    ; 039b0: s_barrier_wait 0xffff
    dd 0xbfa0f3e2    ; 039b4: s_branch 62434
    dd 0xbf870141    ; 039b8: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_2)
    dd 0xd6fc7c05, 0x0410944a    ; 039bc: v_div_scale_f32 v5, null, s74, s74, v4
    dd 0xbf88ff9b    ; 039c4: s_wait_alu depctr_vm_vsrc(6)
    dd 0xd6fc6a06, 0x04109504    ; 039c8: v_div_scale_f32 v6, vcc_lo, v4, s74, v4
    dd 0x7e0e5505    ; 039d0: v_rcp_f32_e32 v7, v5
    dd 0xbf88ff97    ; 039d4: s_wait_alu depctr_vm_vsrc(5)
    dd 0x7e000000    ; 039d8: v_nop
    dd 0xbf870095    ; 039dc: s_delay_alu instid0(TRANS32_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6130008, 0x23ca0f05    ; 039e0: v_fma_f32 v8, -v5, v7, 1.0
    dd 0x560e0f08    ; 039e8: v_fmac_f32_e32 v7, v8, v7
    dd 0xbf870091    ; 039ec: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x10100f06    ; 039f0: v_mul_f32_e32 v8, v6, v7
    dd 0xd6130009, 0x241a1105    ; 039f4: v_fma_f32 v9, -v5, v8, v6
    dd 0xbf870091    ; 039fc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x56100f09    ; 03a00: v_fmac_f32_e32 v8, v9, v7
    dd 0xd6130005, 0x241a1105    ; 03a04: v_fma_f32 v5, -v5, v8, v6
    dd 0xbf870091    ; 03a0c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6370005, 0x04220f05    ; 03a10: v_div_fmas_f32 v5, v5, v7, v8
    dd 0xd6270004, 0x04109505    ; 03a18: v_div_fixup_f32 v4, v5, s74, v4
    dd 0xbfa0f431    ; 03a20: s_branch 62513
    dd 0xbe812000    ; 03a24: s_and_saveexec_b32 s1, s0
    dd 0xbfa50018    ; 03a28: s_cbranch_execz 24
    dd 0xbf88ff83    ; 03a2c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xca100080, 0x0102008f    ; 03a30: v_dual_mov_b32 v1, 0 :: v_dual_mov_b32 v2, 15
    dd 0xbf880f9f    ; 03a38: s_wait_alu depctr_va_vdst(0)
    dd 0xee0fc02c, 0x01080000, 0x00000401    ; 03a3c: global_atomic_inc_u32 v1, v2, s[44:45] offset:4 scope:SCOPE_DEV
    dd 0xee05002c, 0x00080003, 0x00000401    ; 03a48: global_load_b32 v3, v1, s[44:45] offset:4 scope:SCOPE_DEV
    dd 0xbfc00000    ; 03a54: s_wait_loadcnt 0x0
    dd 0x7c920687    ; 03a58: v_cmp_lt_u32_e32 vcc_lo, 7, v3
    dd 0xbfa40008    ; 03a5c: s_cbranch_vccnz 8
    dd 0xbf830000    ; 03a60: s_sleep 0
    dd 0xbf880f9f    ; 03a64: s_wait_alu depctr_va_vdst(0)
    dd 0xee05002c, 0x00080003, 0x00000401    ; 03a68: global_load_b32 v3, v1, s[44:45] offset:4 scope:SCOPE_DEV
    dd 0xbfc00000    ; 03a74: s_wait_loadcnt 0x0
    dd 0x7c980688    ; 03a78: v_cmp_gt_u32_e32 vcc_lo, 8, v3
    dd 0xbfa4fff8    ; 03a7c: s_cbranch_vccnz 65528
    dd 0xee0fc02c, 0x01080000, 0x00000401    ; 03a80: global_atomic_inc_u32 v1, v2, s[44:45] offset:4 scope:SCOPE_DEV
    dd 0xbfc50000    ; 03a8c: s_wait_xcnt 0x0
    dd 0x8c7e017e    ; 03a90: s_or_b32 exec_lo, exec_lo, s1
    dd 0xbfc60000    ; 03a94: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 03a98: s_barrier_signal -1
    dd 0xbf94ffff    ; 03a9c: s_barrier_wait 0xffff
    dd 0xbfa0fcf1    ; 03aa0: s_branch 64753
    dd 0xbfc10000    ; 03aa4: s_wait_storecnt 0x0
    dd 0xbfb60003    ; 03aa8: s_sendmsg sendmsg(MSG_DEALLOC_VGPRS)
    dd 0xbfb00000    ; 03aac: s_endpgm
