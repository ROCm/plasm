; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT
;
; BF16 draft router (E = 128), 16x16 tile, TDM weight loads. Arguments of k_dsv41_router_v3.
; LDS 139280 B, kernarg 96 B, code 32724 B.
bits 64

    db 0x10, 0x20, 0x02, 0x00, 0x00, 0x00, 0x00, 0x00, 0x60, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00
    db 0x00, 0x01, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00
    db 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0xf0, 0x0f, 0x00, 0x00
    db 0x0c, 0x00, 0x0f, 0xc0, 0x84, 0x00, 0x00, 0x00, 0x08, 0x04, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00
    times (256 - 64) db 0

; ---- code ----
    dd 0xb9800641, 0x00000001    ; 00000: s_setreg_imm32_b32 hwreg(HW_REG_WAVE_MODE, 25, 1), 1
    dd 0xbec00180    ; 00008: s_mov_b64 s[64:65], 0
    dd 0x7e000000    ; 0000c: v_nop
    dd 0xee174040, 0x00040000, 0x00000000    ; 00010: global_prefetch_b8 v0, s[64:65] scope:SCOPE_SE
    dd 0xb980081a, 0x00000002    ; 0001c: s_setreg_imm32_b32 hwreg(HW_REG_WAVE_SCHED_MODE, 0, 2), 2
    dd 0xbf850001    ; 00024: s_clause 0x1
    dd 0xf4102880, 0xf8000040    ; 00028: s_load_b64 s[34:35], s[0:1], 0x40 nv
    dd 0xf4104700, 0xf8000048    ; 00030: s_load_b128 s[28:31], s[0:1], 0x48 nv
    dd 0xbf88ff83    ; 00038: s_wait_alu depctr_vm_vsrc(0)
    dd 0xb882199c    ; 0003c: s_getreg_b32 s2, hwreg(HW_REG_IB_STS2, 6, 4)
    dd 0xbfc70000    ; 00040: s_wait_kmcnt 0x0
    dd 0x8103ff1c, 0xfffffbff    ; 00044: s_add_co_i32 s3, s28, 0xfffffbff
    dd 0xbf870009    ; 0004c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbf0aff03, 0xfffffc00    ; 00050: s_cmp_lt_u32 s3, 0xfffffc00
    dd 0xbfa20017    ; 00058: s_cbranch_scc1 23
    dd 0xf4102f80, 0xf8000058    ; 0005c: s_load_b64 s[62:63], s[0:1], 0x58 nv
    dd 0x8183a01d    ; 00064: s_sub_co_i32 s3, s29, 32
    dd 0xbf8704c9    ; 00068: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_3) | instid1(SALU_CYCLE_1)
    dd 0xbf08ff03, 0x00000160    ; 0006c: s_cmp_gt_u32 s3, 0x160
    dd 0x980380c1    ; 00074: s_cselect_b32 s3, -1, 0
    dd 0x8b049f1d    ; 00078: s_and_b32 s4, s29, 31
    dd 0x980480c1    ; 0007c: s_cselect_b32 s4, -1, 0
    dd 0x8c030403    ; 00080: s_or_b32 s3, s3, s4
    dd 0xbf870009    ; 00084: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b6a037e    ; 00088: s_and_b32 vcc_lo, exec_lo, s3
    dd 0xbfa4000a    ; 0008c: s_cbranch_vccnz 10
    dd 0x8103c71e    ; 00090: s_add_co_i32 s3, s30, -7
    dd 0xbf8704c9    ; 00094: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_3) | instid1(SALU_CYCLE_1)
    dd 0xbf0ac603    ; 00098: s_cmp_lt_u32 s3, -6
    dd 0x980380c1    ; 0009c: s_cselect_b32 s3, -1, 0
    dd 0xbf04811f    ; 000a0: s_cmp_lt_i32 s31, 1
    dd 0x980480c1    ; 000a4: s_cselect_b32 s4, -1, 0
    dd 0x8c030403    ; 000a8: s_or_b32 s3, s3, s4
    dd 0xbf870009    ; 000ac: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b037e03    ; 000b0: s_and_b32 s3, s3, exec_lo
    dd 0xbfa10017    ; 000b4: s_cbranch_scc0 23
    dd 0x8b008f72    ; 000b8: s_and_b32 s0, ttmp6, 15
    dd 0x9301ff72, 0x0004000c    ; 000bc: s_bfe_u32 s1, ttmp6, 0x4000c
    dd 0xbf870499    ; 000c4: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x81018101    ; 000c8: s_add_co_i32 s1, s1, 1
    dd 0x96010175    ; 000cc: s_mul_i32 s1, ttmp9, s1
    dd 0xbf8704b9    ; 000d0: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0x81000100    ; 000d4: s_add_co_i32 s0, s0, s1
    dd 0xbf068002    ; 000d8: s_cmp_eq_u32 s2, 0
    dd 0x98000075    ; 000dc: s_cselect_b32 s0, ttmp9, s0
    dd 0x38000000    ; 000e0: v_or_b32_e32 v0, s0, v0
    dd 0xbe80007e    ; 000e4: s_mov_b32 s0, exec_lo
    dd 0xbf870001    ; 000e8: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d940080    ; 000ec: v_cmpx_eq_u32_e32 0, v0
    dd 0xbfa51fb6    ; 000f0: s_cbranch_execz 8118
    dd 0xca100080, 0x000000c1    ; 000f4: v_dual_mov_b32 v0, 0 :: v_dual_mov_b32 v1, -1
    dd 0xbf880f9f    ; 000fc: s_wait_alu depctr_va_vdst(0)
    dd 0xee068022, 0x00800000, 0x00000000    ; 00100: global_store_b32 v0, v1, s[34:35]
    dd 0xbfb60003    ; 0010c: s_sendmsg sendmsg(MSG_DEALLOC_VGPRS)
    dd 0xbfb00000    ; 00110: s_endpgm
    dd 0x8544841d    ; 00114: s_lshr_b32 s68, s29, 4
    dd 0x81038f1c    ; 00118: s_add_co_i32 s3, s28, 15
    dd 0x8b048f72    ; 0011c: s_and_b32 s4, ttmp6, 15
    dd 0x9305ff72, 0x0004000c    ; 00120: s_bfe_u32 s5, ttmp6, 0x4000c
    dd 0xbebd0080    ; 00128: s_mov_b32 s61, 0
    dd 0x85218403    ; 0012c: s_lshr_b32 s33, s3, 4
    dd 0x81058105    ; 00130: s_add_co_i32 s5, s5, 1
    dd 0x96454421    ; 00134: s_mul_i32 s69, s33, s68
    dd 0x96030575    ; 00138: s_mul_i32 s3, ttmp9, s5
    dd 0xbf8704b9    ; 0013c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0x81040304    ; 00140: s_add_co_i32 s4, s4, s3
    dd 0xbf068002    ; 00144: s_cmp_eq_u32 s2, 0
    dd 0x98020475    ; 00148: s_cselect_b32 s2, ttmp9, s4
    dd 0xbf034502    ; 0014c: s_cmp_ge_i32 s2, s69
    dd 0xbfa21f9e    ; 00150: s_cbranch_scc1 8094
    dd 0x86039f02    ; 00154: s_ashr_i32 s3, s2, 31
    dd 0xbe861502    ; 00158: s_abs_i32 s6, s2
    dd 0xbec76544    ; 0015c: s_cvt_f32_u32 s71, s68
    dd 0x81c64480    ; 00160: s_sub_co_i32 s70, 0, s68
    dd 0xbe940081    ; 00164: s_mov_b32 s20, 1
    dd 0xbe880090    ; 00168: s_mov_b32 s8, 16
    dd 0xd6840007, 0x02010047    ; 0016c: v_s_rcp_f32 s7, s71
    dd 0xbe8a00ff, 0x00010000    ; 00174: s_mov_b32 s10, 0x10000
    dd 0xb0092800    ; 0017c: s_movk_i32 s9, 0x2800
    dd 0xbe8500ff, 0x01000000    ; 00180: s_mov_b32 s5, 0x1000000
    dd 0xbe8400ff, 0x07500000    ; 00188: s_mov_b32 s4, 0x7500000
    dd 0xbe8e00ff, 0x00100000    ; 00190: s_mov_b32 s14, 0x100000
    dd 0xf4108900, 0xf8000000    ; 00198: s_load_b512 s[36:51], s[0:1], 0x0 nv
    dd 0xbec3003d    ; 001a0: s_mov_b32 s67, s61
    dd 0xbfc50000    ; 001a4: s_wait_xcnt 0x0
    dd 0xa200ff07, 0x4f7ffffe    ; 001a8: s_mul_f32 s0, s7, 0x4f7ffffe
    dd 0xbe8b003d    ; 001b0: s_mov_b32 s11, s61
    dd 0xbe93003d    ; 001b4: s_mov_b32 s19, s61
    dd 0xbe870005    ; 001b8: s_mov_b32 s7, s5
    dd 0xbe816700    ; 001bc: s_cvt_u32_f32 s1, s0
    dd 0xbe800014    ; 001c0: s_mov_b32 s0, s20
    dd 0xbe8c0004    ; 001c4: s_mov_b32 s12, s4
    dd 0xbe8d0005    ; 001c8: s_mov_b32 s13, s5
    dd 0x96100146    ; 001cc: s_mul_i32 s16, s70, s1
    dd 0xbe8f0005    ; 001d0: s_mov_b32 s15, s5
    dd 0x96911001    ; 001d4: s_mul_hi_u32 s17, s1, s16
    dd 0xbe900008    ; 001d8: s_mov_b32 s16, s8
    dd 0x813c1101    ; 001dc: s_add_co_i32 s60, s1, s17
    dd 0xbe910009    ; 001e0: s_mov_b32 s17, s9
    dd 0x96813c06    ; 001e4: s_mul_hi_u32 s1, s6, s60
    dd 0xbe92000a    ; 001e8: s_mov_b32 s18, s10
    dd 0x96154401    ; 001ec: s_mul_i32 s21, s1, s68
    dd 0x81168101    ; 001f0: s_add_co_i32 s22, s1, 1
    dd 0x81861506    ; 001f4: s_sub_co_i32 s6, s6, s21
    dd 0xbe980014    ; 001f8: s_mov_b32 s24, s20
    dd 0x81954406    ; 001fc: s_sub_co_i32 s21, s6, s68
    dd 0xbf094406    ; 00200: s_cmp_ge_u32 s6, s68
    dd 0xbeb40014    ; 00204: s_mov_b32 s52, s20
    dd 0x98010116    ; 00208: s_cselect_b32 s1, s22, s1
    dd 0x98060615    ; 0020c: s_cselect_b32 s6, s21, s6
    dd 0x81158101    ; 00210: s_add_co_i32 s21, s1, 1
    dd 0xbf094406    ; 00214: s_cmp_ge_u32 s6, s68
    dd 0x7e0c0500    ; 00218: v_readfirstlane_b32 s6, v0
    dd 0x98010115    ; 0021c: s_cselect_b32 s1, s21, s1
    dd 0x36020090    ; 00220: v_and_b32_e32 v1, 16, v0
    dd 0x8d010301    ; 00224: s_xor_b32 s1, s1, s3
    dd 0x3670008f    ; 00228: v_and_b32_e32 v56, 15, v0
    dd 0x85428506    ; 0022c: s_lshr_b32 s66, s6, 5
    dd 0x81ba0301    ; 00230: s_sub_co_i32 s58, s1, s3
    dd 0x9615ff42, 0x00002200    ; 00234: s_mul_i32 s21, s66, 0x2200
    dd 0xaa96ff42, 0x00000500    ; 0023c: s_mul_u64 s[22:23], s[66:67], 0x500
    dd 0x8101ff15, 0x00011000    ; 00244: s_add_co_i32 s1, s21, 0x11000
    dd 0x8119ff15, 0x00001100    ; 0024c: s_add_co_i32 s25, s21, 0x1100
    dd 0x8135ff15, 0x00012100    ; 00254: s_add_co_i32 s53, s21, 0x12100
    dd 0x9603443a    ; 0025c: s_mul_i32 s3, s58, s68
    dd 0x8438843a    ; 00260: s_lshl_b32 s56, s58, 4
    dd 0x81860302    ; 00264: s_sub_co_i32 s6, s2, s3
    dd 0x8182381c    ; 00268: s_sub_co_i32 s2, s28, s56
    dd 0x86399f38    ; 0026c: s_ashr_i32 s57, s56, 31
    dd 0x89439002    ; 00270: s_min_i32 s67, s2, 16
    dd 0xaa82ff38, 0x00002800    ; 00274: s_mul_u64 s[2:3], s[56:57], 0x2800
    dd 0x84408406    ; 0027c: s_lshl_b32 s64, s6, 4
    dd 0x84069043    ; 00280: s_lshl_b32 s6, s67, 16
    dd 0x86419f40    ; 00284: s_ashr_i32 s65, s64, 31
    dd 0x160470ff, 0x00000110    ; 00288: v_mul_u32_u24_e32 v2, 0x110, v56
    dd 0xaa9aff40, 0x00002800    ; 00290: s_mul_u64 s[26:27], s[64:65], 0x2800
    dd 0xbfc70000    ; 00298: s_wait_kmcnt 0x0
    dd 0xa9820224    ; 0029c: s_add_nc_u64 s[2:3], s[36:37], s[2:3]
    dd 0x30020281    ; 002a0: v_lshlrev_b32_e32 v1, 1, v1
    dd 0xa9a41602    ; 002a4: s_add_nc_u64 s[36:37], s[2:3], s[22:23]
    dd 0xa9821a26    ; 002a8: s_add_nc_u64 s[2:3], s[38:39], s[26:27]
    dd 0x8b36ff25, 0x01ffffff    ; 002ac: s_and_b32 s54, s37, 0x1ffffff
    dd 0xa99aff24, 0x00000100    ; 002b4: s_add_nc_u64 s[26:27], s[36:37], 0x100
    dd 0xa9a61602    ; 002bc: s_add_nc_u64 s[38:39], s[2:3], s[22:23]
    dd 0x8c17ff36, 0x80000000    ; 002c0: s_or_b32 s23, s54, 0x80000000
    dd 0x8b03ff1b, 0x01ffffff    ; 002c8: s_and_b32 s3, s27, 0x1ffffff
    dd 0xbe960024    ; 002d0: s_mov_b32 s22, s36
    dd 0x8b3bff27, 0x01ffffff    ; 002d4: s_and_b32 s59, s39, 0x1ffffff
    dd 0xd0710001, 0x7c000000, 0x7c7c0414    ; 002dc: tensor_load_to_lds s[20:23], s[4:11]
    dd 0x7e000000    ; 002e8: v_nop
    dd 0xbe820026    ; 002ec: s_mov_b32 s2, s38
    dd 0x8c1bff03, 0x80000000    ; 002f0: s_or_b32 s27, s3, 0x80000000
    dd 0xa9b6ff26, 0x00000100    ; 002f8: s_add_nc_u64 s[54:55], s[38:39], 0x100
    dd 0x8c03ff3b, 0x80000000    ; 00300: s_or_b32 s3, s59, 0x80000000
    dd 0xd6550001, 0x04060415    ; 00308: v_add3_u32 v1, s21, v2, v1
    dd 0xbfcb000a    ; 00310: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c100000, 0x7c7c0c00    ; 00314: tensor_load_to_lds s[0:3], s[12:19] th:TH_LOAD_NT
    dd 0x7e000000    ; 00320: v_nop
    dd 0xbfcb000a    ; 00324: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x7c7c0418    ; 00328: tensor_load_to_lds s[24:27], s[4:11]
    dd 0x7e000000    ; 00334: v_nop
    dd 0x8b00ff37, 0x01ffffff    ; 00338: s_and_b32 s0, s55, 0x1ffffff
    dd 0x4a6402ff, 0x00011000    ; 00340: v_add_nc_u32_e32 v50, 0x11000, v1
    dd 0x8c37ff00, 0x80000000    ; 00348: s_or_b32 s55, s0, 0x80000000
    dd 0xbfcb000a    ; 00350: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c100000, 0x7c7c0c34    ; 00354: tensor_load_to_lds s[52:55], s[12:19] th:TH_LOAD_NT
    dd 0x7e000000    ; 00360: v_nop
    dd 0xbfcb0002    ; 00364: s_wait_tensorcnt 0x2
    dd 0xbf880f9f    ; 00368: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc0010, 0x06000032    ; 0036c: ds_load_b128 v[6:9], v50 offset:16
    dd 0xdbfc0000, 0x0a000001    ; 00374: ds_load_b128 v[10:13], v1
    dd 0xdbfc0010, 0x0e000001    ; 0037c: ds_load_b128 v[14:17], v1 offset:16
    dd 0xdbfc0000, 0x02000032    ; 00384: ds_load_b128 v[2:5], v50
    dd 0xdbfc0040, 0x12000032    ; 0038c: ds_load_b128 v[18:21], v50 offset:64
    dd 0xdbfc0050, 0x16000032    ; 00394: ds_load_b128 v[22:25], v50 offset:80
    dd 0xdbfc0050, 0x1e000001    ; 0039c: ds_load_b128 v[30:33], v1 offset:80
    dd 0xdbfc0040, 0x1a000001    ; 003a4: ds_load_b128 v[26:29], v1 offset:64
    dd 0xdbfc0090, 0x26000001    ; 003ac: ds_load_b128 v[38:41], v1 offset:144
    dd 0xdbfc0080, 0x22000001    ; 003b4: ds_load_b128 v[34:37], v1 offset:128
    dd 0xdbfc0090, 0x2e000032    ; 003bc: ds_load_b128 v[46:49], v50 offset:144
    dd 0xdbfc0080, 0x2a000032    ; 003c4: ds_load_b128 v[42:45], v50 offset:128
    dd 0xdbfc00d0, 0x3e000001    ; 003cc: ds_load_b128 v[62:65], v1 offset:208
    dd 0xdbfc00c0, 0x3a000001    ; 003d4: ds_load_b128 v[58:61], v1 offset:192
    dd 0xdbfc00d0, 0x46000032    ; 003dc: ds_load_b128 v[70:73], v50 offset:208
    dd 0xdbfc00c0, 0x42000032    ; 003e4: ds_load_b128 v[66:69], v50 offset:192
    dd 0xbfc6000c    ; 003ec: s_wait_dscnt 0xc
    dd 0xcc62004a, 0x1a021502    ; 003f0: v_wmma_f32_16x16x32_bf16 v[74:81], v[2:9], v[10:17], 0
    dd 0xbfc60008    ; 003f8: s_wait_dscnt 0x8
    dd 0xbf8702a5    ; 003fc: s_delay_alu instid0(TRANS32_DEP_1) | instskip(SKIP_1) | instid1(TRANS32_DEP_1)
    dd 0xcc62004a, 0x1d2a3512    ; 00400: v_wmma_f32_16x16x32_bf16 v[74:81], v[18:25], v[26:33], v[74:81]
    dd 0xbfc60004    ; 00408: s_wait_dscnt 0x4
    dd 0xcc62004a, 0x1d2a452a    ; 0040c: v_wmma_f32_16x16x32_bf16 v[74:81], v[42:49], v[34:41], v[74:81]
    dd 0xbfc60000    ; 00414: s_wait_dscnt 0x0
    dd 0xbf870005    ; 00418: s_delay_alu instid0(TRANS32_DEP_1)
    dd 0xcc62004a, 0x1d2a7542    ; 0041c: v_wmma_f32_16x16x32_bf16 v[74:81], v[66:73], v[58:65], v[74:81]
    dd 0xbfc60000    ; 00424: s_wait_dscnt 0x0
    dd 0xa996ff24, 0x00000200    ; 00428: s_add_nc_u64 s[22:23], s[36:37], 0x200
    dd 0xbe800014    ; 00430: s_mov_b32 s0, s20
    dd 0xa982ff26, 0x00000200    ; 00434: s_add_nc_u64 s[2:3], s[38:39], 0x200
    dd 0x8b17ff17, 0x01ffffff    ; 0043c: s_and_b32 s23, s23, 0x1ffffff
    dd 0x8b03ff03, 0x01ffffff    ; 00444: s_and_b32 s3, s3, 0x1ffffff
    dd 0xbe97129f    ; 0044c: s_bitset1_b32 s23, 31
    dd 0xbe83129f    ; 00450: s_bitset1_b32 s3, 31
    dd 0xd0710001, 0x7c000000, 0x7c7c0414    ; 00454: tensor_load_to_lds s[20:23], s[4:11]
    dd 0x7e000000    ; 00460: v_nop
    dd 0xbfcb000a    ; 00464: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c100000, 0x7c7c0c00    ; 00468: tensor_load_to_lds s[0:3], s[12:19] th:TH_LOAD_NT
    dd 0x7e000000    ; 00474: v_nop
    dd 0xbfcb0002    ; 00478: s_wait_tensorcnt 0x2
    dd 0xbf883f9f    ; 0047c: s_wait_alu depctr_va_vdst(3)
    dd 0xdbfc1110, 0x06000032    ; 00480: ds_load_b128 v[6:9], v50 offset:4368
    dd 0xdbfc1100, 0x0a000001    ; 00488: ds_load_b128 v[10:13], v1 offset:4352
    dd 0xdbfc1110, 0x0e000001    ; 00490: ds_load_b128 v[14:17], v1 offset:4368
    dd 0xdbfc1100, 0x02000032    ; 00498: ds_load_b128 v[2:5], v50 offset:4352
    dd 0xbf882f9f    ; 004a0: s_wait_alu depctr_va_vdst(2)
    dd 0xdbfc1140, 0x12000032    ; 004a4: ds_load_b128 v[18:21], v50 offset:4416
    dd 0xdbfc1150, 0x16000032    ; 004ac: ds_load_b128 v[22:25], v50 offset:4432
    dd 0xdbfc1150, 0x1e000001    ; 004b4: ds_load_b128 v[30:33], v1 offset:4432
    dd 0xdbfc1140, 0x1a000001    ; 004bc: ds_load_b128 v[26:29], v1 offset:4416
    dd 0xdbfc1190, 0x56000001    ; 004c4: ds_load_b128 v[86:89], v1 offset:4496
    dd 0xdbfc1180, 0x52000001    ; 004cc: ds_load_b128 v[82:85], v1 offset:4480
    dd 0xbf881f9f    ; 004d4: s_wait_alu depctr_va_vdst(1)
    dd 0xdbfc1190, 0x26000032    ; 004d8: ds_load_b128 v[38:41], v50 offset:4496
    dd 0xdbfc1180, 0x22000032    ; 004e0: ds_load_b128 v[34:37], v50 offset:4480
    dd 0xdbfc11d0, 0x2e000001    ; 004e8: ds_load_b128 v[46:49], v1 offset:4560
    dd 0xdbfc11c0, 0x2a000001    ; 004f0: ds_load_b128 v[42:45], v1 offset:4544
    dd 0xbf880f9f    ; 004f8: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc11d0, 0x3e000032    ; 004fc: ds_load_b128 v[62:65], v50 offset:4560
    dd 0xdbfc11c0, 0x3a000032    ; 00504: ds_load_b128 v[58:61], v50 offset:4544
    dd 0xbfc6000c    ; 0050c: s_wait_dscnt 0xc
    dd 0xcc62004a, 0x1d2a1502    ; 00510: v_wmma_f32_16x16x32_bf16 v[74:81], v[2:9], v[10:17], v[74:81]
    dd 0xbfc60008    ; 00518: s_wait_dscnt 0x8
    dd 0xbf8702a5    ; 0051c: s_delay_alu instid0(TRANS32_DEP_1) | instskip(SKIP_1) | instid1(TRANS32_DEP_1)
    dd 0xcc62004a, 0x1d2a3512    ; 00520: v_wmma_f32_16x16x32_bf16 v[74:81], v[18:25], v[26:33], v[74:81]
    dd 0xbfc60004    ; 00528: s_wait_dscnt 0x4
    dd 0xcc62004a, 0x1d2aa522    ; 0052c: v_wmma_f32_16x16x32_bf16 v[74:81], v[34:41], v[82:89], v[74:81]
    dd 0xbfc60000    ; 00534: s_wait_dscnt 0x0
    dd 0xbf870005    ; 00538: s_delay_alu instid0(TRANS32_DEP_1)
    dd 0xcc62004a, 0x1d2a553a    ; 0053c: v_wmma_f32_16x16x32_bf16 v[74:81], v[58:65], v[42:49], v[74:81]
    dd 0xbfc60000    ; 00544: s_wait_dscnt 0x0
    dd 0xa99aff24, 0x00000300    ; 00548: s_add_nc_u64 s[26:27], s[36:37], 0x300
    dd 0xa9b6ff26, 0x00000300    ; 00550: s_add_nc_u64 s[54:55], s[38:39], 0x300
    dd 0x8b00ff1b, 0x01ffffff    ; 00558: s_and_b32 s0, s27, 0x1ffffff
    dd 0x8b02ff37, 0x01ffffff    ; 00560: s_and_b32 s2, s55, 0x1ffffff
    dd 0x8c1bff00, 0x80000000    ; 00568: s_or_b32 s27, s0, 0x80000000
    dd 0x8c37ff02, 0x80000000    ; 00570: s_or_b32 s55, s2, 0x80000000
    dd 0xd0710001, 0x7c000000, 0x7c7c0418    ; 00578: tensor_load_to_lds s[24:27], s[4:11]
    dd 0x7e000000    ; 00584: v_nop
    dd 0xbfcb000a    ; 00588: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c100000, 0x7c7c0c34    ; 0058c: tensor_load_to_lds s[52:55], s[12:19] th:TH_LOAD_NT
    dd 0x7e000000    ; 00598: v_nop
    dd 0xbfcb0002    ; 0059c: s_wait_tensorcnt 0x2
    dd 0xbf883f9f    ; 005a0: s_wait_alu depctr_va_vdst(3)
    dd 0xdbfc0010, 0x06000032    ; 005a4: ds_load_b128 v[6:9], v50 offset:16
    dd 0xdbfc0000, 0x0a000001    ; 005ac: ds_load_b128 v[10:13], v1
    dd 0xdbfc0010, 0x0e000001    ; 005b4: ds_load_b128 v[14:17], v1 offset:16
    dd 0xdbfc0000, 0x02000032    ; 005bc: ds_load_b128 v[2:5], v50
    dd 0xbf882f9f    ; 005c4: s_wait_alu depctr_va_vdst(2)
    dd 0xdbfc0040, 0x12000032    ; 005c8: ds_load_b128 v[18:21], v50 offset:64
    dd 0xdbfc0050, 0x16000032    ; 005d0: ds_load_b128 v[22:25], v50 offset:80
    dd 0xdbfc0050, 0x1e000001    ; 005d8: ds_load_b128 v[30:33], v1 offset:80
    dd 0xdbfc0040, 0x1a000001    ; 005e0: ds_load_b128 v[26:29], v1 offset:64
    dd 0xdbfc0090, 0x46000001    ; 005e8: ds_load_b128 v[70:73], v1 offset:144
    dd 0xdbfc0080, 0x42000001    ; 005f0: ds_load_b128 v[66:69], v1 offset:128
    dd 0xbf881f9f    ; 005f8: s_wait_alu depctr_va_vdst(1)
    dd 0xdbfc0090, 0x26000032    ; 005fc: ds_load_b128 v[38:41], v50 offset:144
    dd 0xdbfc0080, 0x22000032    ; 00604: ds_load_b128 v[34:37], v50 offset:128
    dd 0xbf880f9f    ; 0060c: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc00d0, 0x2e000001    ; 00610: ds_load_b128 v[46:49], v1 offset:208
    dd 0xdbfc00c0, 0x2a000001    ; 00618: ds_load_b128 v[42:45], v1 offset:192
    dd 0xdbfc00d0, 0x3e000032    ; 00620: ds_load_b128 v[62:65], v50 offset:208
    dd 0xdbfc00c0, 0x3a000032    ; 00628: ds_load_b128 v[58:61], v50 offset:192
    dd 0xbfc6000c    ; 00630: s_wait_dscnt 0xc
    dd 0xcc62004a, 0x1d2a1502    ; 00634: v_wmma_f32_16x16x32_bf16 v[74:81], v[2:9], v[10:17], v[74:81]
    dd 0xbfc60008    ; 0063c: s_wait_dscnt 0x8
    dd 0xbf8702a5    ; 00640: s_delay_alu instid0(TRANS32_DEP_1) | instskip(SKIP_1) | instid1(TRANS32_DEP_1)
    dd 0xcc62004a, 0x1d2a3512    ; 00644: v_wmma_f32_16x16x32_bf16 v[74:81], v[18:25], v[26:33], v[74:81]
    dd 0xbfc60004    ; 0064c: s_wait_dscnt 0x4
    dd 0xcc62004a, 0x1d2a8522    ; 00650: v_wmma_f32_16x16x32_bf16 v[74:81], v[34:41], v[66:73], v[74:81]
    dd 0xbfc60000    ; 00658: s_wait_dscnt 0x0
    dd 0xbf870005    ; 0065c: s_delay_alu instid0(TRANS32_DEP_1)
    dd 0xcc62004a, 0x1d2a553a    ; 00660: v_wmma_f32_16x16x32_bf16 v[74:81], v[58:65], v[42:49], v[74:81]
    dd 0xbfc60000    ; 00668: s_wait_dscnt 0x0
    dd 0xa996ff24, 0x00000400    ; 0066c: s_add_nc_u64 s[22:23], s[36:37], 0x400
    dd 0xbe800014    ; 00674: s_mov_b32 s0, s20
    dd 0xa982ff26, 0x00000400    ; 00678: s_add_nc_u64 s[2:3], s[38:39], 0x400
    dd 0x8b17ff17, 0x01ffffff    ; 00680: s_and_b32 s23, s23, 0x1ffffff
    dd 0x8b03ff03, 0x01ffffff    ; 00688: s_and_b32 s3, s3, 0x1ffffff
    dd 0xbe97129f    ; 00690: s_bitset1_b32 s23, 31
    dd 0xbe83129f    ; 00694: s_bitset1_b32 s3, 31
    dd 0xd0710001, 0x7c000000, 0x7c7c0414    ; 00698: tensor_load_to_lds s[20:23], s[4:11]
    dd 0x7e000000    ; 006a4: v_nop
    dd 0xbfcb000a    ; 006a8: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c100000, 0x7c7c0c00    ; 006ac: tensor_load_to_lds s[0:3], s[12:19] th:TH_LOAD_NT
    dd 0x7e000000    ; 006b8: v_nop
    dd 0xbfcb0002    ; 006bc: s_wait_tensorcnt 0x2
    dd 0xbf883f9f    ; 006c0: s_wait_alu depctr_va_vdst(3)
    dd 0xdbfc1110, 0x06000032    ; 006c4: ds_load_b128 v[6:9], v50 offset:4368
    dd 0xdbfc1100, 0x0a000001    ; 006cc: ds_load_b128 v[10:13], v1 offset:4352
    dd 0xdbfc1110, 0x0e000001    ; 006d4: ds_load_b128 v[14:17], v1 offset:4368
    dd 0xdbfc1100, 0x02000032    ; 006dc: ds_load_b128 v[2:5], v50 offset:4352
    dd 0xbf882f9f    ; 006e4: s_wait_alu depctr_va_vdst(2)
    dd 0xdbfc1140, 0x12000032    ; 006e8: ds_load_b128 v[18:21], v50 offset:4416
    dd 0xdbfc1150, 0x16000032    ; 006f0: ds_load_b128 v[22:25], v50 offset:4432
    dd 0xdbfc1150, 0x1e000001    ; 006f8: ds_load_b128 v[30:33], v1 offset:4432
    dd 0xdbfc1140, 0x1a000001    ; 00700: ds_load_b128 v[26:29], v1 offset:4416
    dd 0xdbfc1190, 0x56000001    ; 00708: ds_load_b128 v[86:89], v1 offset:4496
    dd 0xdbfc1180, 0x52000001    ; 00710: ds_load_b128 v[82:85], v1 offset:4480
    dd 0xbf881f9f    ; 00718: s_wait_alu depctr_va_vdst(1)
    dd 0xdbfc1190, 0x26000032    ; 0071c: ds_load_b128 v[38:41], v50 offset:4496
    dd 0xdbfc1180, 0x22000032    ; 00724: ds_load_b128 v[34:37], v50 offset:4480
    dd 0xbf880f9f    ; 0072c: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc11d0, 0x2e000001    ; 00730: ds_load_b128 v[46:49], v1 offset:4560
    dd 0xdbfc11c0, 0x2a000001    ; 00738: ds_load_b128 v[42:45], v1 offset:4544
    dd 0xdbfc11d0, 0x3e000032    ; 00740: ds_load_b128 v[62:65], v50 offset:4560
    dd 0xdbfc11c0, 0x3a000032    ; 00748: ds_load_b128 v[58:61], v50 offset:4544
    dd 0xbfc6000c    ; 00750: s_wait_dscnt 0xc
    dd 0xcc62004a, 0x1d2a1502    ; 00754: v_wmma_f32_16x16x32_bf16 v[74:81], v[2:9], v[10:17], v[74:81]
    dd 0xbfc60008    ; 0075c: s_wait_dscnt 0x8
    dd 0xbf8702a5    ; 00760: s_delay_alu instid0(TRANS32_DEP_1) | instskip(SKIP_1) | instid1(TRANS32_DEP_1)
    dd 0xcc62004a, 0x1d2a3512    ; 00764: v_wmma_f32_16x16x32_bf16 v[74:81], v[18:25], v[26:33], v[74:81]
    dd 0xbfc60004    ; 0076c: s_wait_dscnt 0x4
    dd 0xcc62004a, 0x1d2aa522    ; 00770: v_wmma_f32_16x16x32_bf16 v[74:81], v[34:41], v[82:89], v[74:81]
    dd 0xbfc60000    ; 00778: s_wait_dscnt 0x0
    dd 0xbf870005    ; 0077c: s_delay_alu instid0(TRANS32_DEP_1)
    dd 0xcc62004a, 0x1d2a553a    ; 00780: v_wmma_f32_16x16x32_bf16 v[74:81], v[58:65], v[42:49], v[74:81]
    dd 0xbfcb0000    ; 00788: s_wait_tensorcnt 0x0
    dd 0xdbfc0010, 0x46000032    ; 0078c: ds_load_b128 v[70:73], v50 offset:16
    dd 0xbf883f9f    ; 00794: s_wait_alu depctr_va_vdst(3)
    dd 0xdbfc0000, 0x02000001    ; 00798: ds_load_b128 v[2:5], v1
    dd 0xdbfc0010, 0x06000001    ; 007a0: ds_load_b128 v[6:9], v1 offset:16
    dd 0xdbfc0000, 0x42000032    ; 007a8: ds_load_b128 v[66:69], v50
    dd 0xdbfc0040, 0x0a000032    ; 007b0: ds_load_b128 v[10:13], v50 offset:64
    dd 0xdbfc0050, 0x0e000032    ; 007b8: ds_load_b128 v[14:17], v50 offset:80
    dd 0xbf882f9f    ; 007c0: s_wait_alu depctr_va_vdst(2)
    dd 0xdbfc0050, 0x16000001    ; 007c4: ds_load_b128 v[22:25], v1 offset:80
    dd 0xdbfc0040, 0x12000001    ; 007cc: ds_load_b128 v[18:21], v1 offset:64
    dd 0xdbfc0090, 0x1e000001    ; 007d4: ds_load_b128 v[30:33], v1 offset:144
    dd 0xdbfc0080, 0x1a000001    ; 007dc: ds_load_b128 v[26:29], v1 offset:128
    dd 0xbf881f9f    ; 007e4: s_wait_alu depctr_va_vdst(1)
    dd 0xdbfc0090, 0x26000032    ; 007e8: ds_load_b128 v[38:41], v50 offset:144
    dd 0xdbfc0080, 0x22000032    ; 007f0: ds_load_b128 v[34:37], v50 offset:128
    dd 0xbf880f9f    ; 007f8: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc00d0, 0x2e000001    ; 007fc: ds_load_b128 v[46:49], v1 offset:208
    dd 0xdbfc00c0, 0x2a000001    ; 00804: ds_load_b128 v[42:45], v1 offset:192
    dd 0xdbfc00d0, 0x3e000032    ; 0080c: ds_load_b128 v[62:65], v50 offset:208
    dd 0xdbfc00c0, 0x3a000032    ; 00814: ds_load_b128 v[58:61], v50 offset:192
    dd 0xbfc6000c    ; 0081c: s_wait_dscnt 0xc
    dd 0xcc62004a, 0x1d2a0542    ; 00820: v_wmma_f32_16x16x32_bf16 v[74:81], v[66:73], v[2:9], v[74:81]
    dd 0xbfc60008    ; 00828: s_wait_dscnt 0x8
    dd 0xbf8702a5    ; 0082c: s_delay_alu instid0(TRANS32_DEP_1) | instskip(SKIP_1) | instid1(TRANS32_DEP_1)
    dd 0xcc62004a, 0x1d2a250a    ; 00830: v_wmma_f32_16x16x32_bf16 v[74:81], v[10:17], v[18:25], v[74:81]
    dd 0xbfc60004    ; 00838: s_wait_dscnt 0x4
    dd 0xcc62004a, 0x1d2a3522    ; 0083c: v_wmma_f32_16x16x32_bf16 v[74:81], v[34:41], v[26:33], v[74:81]
    dd 0xbfc60000    ; 00844: s_wait_dscnt 0x0
    dd 0xbf870005    ; 00848: s_delay_alu instid0(TRANS32_DEP_1)
    dd 0xcc62004a, 0x1d2a553a    ; 0084c: v_wmma_f32_16x16x32_bf16 v[74:81], v[58:65], v[42:49], v[74:81]
    dd 0xbe804ec1    ; 00854: s_barrier_signal -1
    dd 0xbf88ff83    ; 00858: s_wait_alu depctr_vm_vsrc(0)
    dd 0x166470ff, 0x00000044    ; 0085c: v_mul_u32_u24_e32 v50, 0x44, v56
    dd 0x7e000000    ; 00864: v_nop
    dd 0xcf455081, 0x00000084, 0x0e000001    ; 00868: v_dual_lshlrev_b32 v1, 1, v0 :: v_dual_lshrrev_b32 v14, 4, v0
    dd 0x9600ff42, 0xffffe240    ; 00874: s_mul_i32 s0, s66, 0xffffe240
    dd 0xbf870099    ; 0087c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x81000015    ; 00880: s_add_co_i32 s0, s21, s0
    dd 0x360402a0    ; 00884: v_and_b32_e32 v2, 32, v1
    dd 0xbf870112    ; 00888: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x38021c38    ; 0088c: v_or_b32_e32 v1, s56, v14
    dd 0xd6550002, 0x040a6400    ; 00890: v_add3_u32 v2, s0, v50, v2
    dd 0xbf94ffff    ; 00898: s_barrier_wait 0xffff
    dd 0xbf880f9f    ; 0089c: s_wait_alu depctr_va_vdst(0)
    dd 0xd8380706, 0x00515002    ; 008a0: ds_store_2addr_b32 v2, v80, v81 offset0:6 offset1:7
    dd 0xd8380100, 0x004b4a02    ; 008a8: ds_store_2addr_b32 v2, v74, v75 offset1:1
    dd 0xd8380302, 0x004d4c02    ; 008b0: ds_store_2addr_b32 v2, v76, v77 offset0:2 offset1:3
    dd 0xd8380504, 0x004f4e02    ; 008b8: ds_store_2addr_b32 v2, v78, v79 offset0:4 offset1:5
    dd 0xbfc60000    ; 008c0: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 008c4: s_barrier_signal -1
    dd 0xbf94ffff    ; 008c8: s_barrier_wait 0xffff
    dd 0xbe83007e    ; 008cc: s_mov_b32 s3, exec_lo
    dd 0x7d88021c    ; 008d0: v_cmpx_gt_i32_e32 s28, v1
    dd 0xbfa500d4    ; 008d4: s_cbranch_execz 212
    dd 0xbf88ff83    ; 008d8: s_wait_alu depctr_vm_vsrc(0)
    dd 0x30047082    ; 008dc: v_lshlrev_b32_e32 v2, 2, v56
    dd 0xbf42f23e    ; 008e0: s_cmp_eq_f32 s62, 1.0
    dd 0xbf870001    ; 008e4: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd60b0003, 0x0409ff0e, 0x00000044    ; 008e8: v_mad_u32_u24 v3, v14, 0x44, v2
    dd 0x980080c1    ; 008f4: s_cselect_b32 s0, -1, 0
    dd 0xbf880f9f    ; 008f8: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d80000, 0x04000003    ; 008fc: ds_load_b32 v4, v3
    dd 0xd8d80440, 0x05000003    ; 00904: ds_load_b32 v5, v3 offset:1088
    dd 0xd8d80880, 0x06000003    ; 0090c: ds_load_b32 v6, v3 offset:2176
    dd 0xd8d80cc0, 0x07000003    ; 00914: ds_load_b32 v7, v3 offset:3264
    dd 0xd8d81100, 0x08000003    ; 0091c: ds_load_b32 v8, v3 offset:4352
    dd 0xd8d81540, 0x09000003    ; 00924: ds_load_b32 v9, v3 offset:5440
    dd 0xd8d81980, 0x0a000003    ; 0092c: ds_load_b32 v10, v3 offset:6528
    dd 0xbf88ff83    ; 00934: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd8d81dc0, 0x03000003    ; 00938: ds_load_b32 v3, v3 offset:7616
    dd 0xbfc60007    ; 00940: s_wait_dscnt 0x7
    dd 0x06080880    ; 00944: v_add_f32_e32 v4, 0, v4
    dd 0xbfc60006    ; 00948: s_wait_dscnt 0x6
    dd 0xbf8700a1    ; 0094c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x06080b04    ; 00950: v_add_f32_e32 v4, v4, v5
    dd 0xbfc60005    ; 00954: s_wait_dscnt 0x5
    dd 0x06080d04    ; 00958: v_add_f32_e32 v4, v4, v6
    dd 0xbfc60004    ; 0095c: s_wait_dscnt 0x4
    dd 0xbf8700a1    ; 00960: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x06080f04    ; 00964: v_add_f32_e32 v4, v4, v7
    dd 0xbfc60003    ; 00968: s_wait_dscnt 0x3
    dd 0x06081104    ; 0096c: v_add_f32_e32 v4, v4, v8
    dd 0xbfc60002    ; 00970: s_wait_dscnt 0x2
    dd 0xbf8700a1    ; 00974: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x06081304    ; 00978: v_add_f32_e32 v4, v4, v9
    dd 0xbfc60001    ; 0097c: s_wait_dscnt 0x1
    dd 0x06081504    ; 00980: v_add_f32_e32 v4, v4, v10
    dd 0xbfc60000    ; 00984: s_wait_dscnt 0x0
    dd 0xbf870091    ; 00988: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06060704    ; 0098c: v_add_f32_e32 v3, v4, v3
    dd 0xd6fc7c04, 0x040c7c3e    ; 00990: v_div_scale_f32 v4, null, s62, s62, v3
    dd 0xd6fc6a05, 0x040c7d03    ; 00998: v_div_scale_f32 v5, vcc_lo, v3, s62, v3
    dd 0xbf8702a2    ; 009a0: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(TRANS32_DEP_1)
    dd 0x7e0c5504    ; 009a4: v_rcp_f32_e32 v6, v4
    dd 0x7e000000    ; 009a8: v_nop
    dd 0xd6130007, 0x23ca0d04    ; 009ac: v_fma_f32 v7, -v4, v6, 1.0
    dd 0xbf870091    ; 009b4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x560c0d07    ; 009b8: v_fmac_f32_e32 v6, v7, v6
    dd 0x100e0d05    ; 009bc: v_mul_f32_e32 v7, v5, v6
    dd 0xbf870091    ; 009c0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6130008, 0x24160f04    ; 009c4: v_fma_f32 v8, -v4, v7, v5
    dd 0x560e0d08    ; 009cc: v_fmac_f32_e32 v7, v8, v6
    dd 0xbf870091    ; 009d0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6130004, 0x24160f04    ; 009d4: v_fma_f32 v4, -v4, v7, v5
    dd 0xd6370004, 0x041e0d04    ; 009dc: v_div_fmas_f32 v4, v4, v6, v7
    dd 0xbf870091    ; 009e4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6270004, 0x040c7d04    ; 009e8: v_div_fixup_f32 v4, v4, s62, v3
    dd 0xd5010004, 0x00020704    ; 009f0: v_cndmask_b32_e64 v4, v4, v3, s0
    dd 0xbe81007e    ; 009f8: s_mov_b32 s1, exec_lo
    dd 0xbf870001    ; 009fc: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d3c08ff, 0x41a00000    ; 00a00: v_cmpx_nlt_f32_e32 0x41a00000, v4
    dd 0xbfa50051    ; 00a08: s_cbranch_execz 81
    dd 0xbf88ff83    ; 00a0c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd5080103, 0x0201ff04, 0xbfb8aa3b    ; 00a10: v_mul_f32_e64 v3, |v4|, 0xbfb8aa3b
    dd 0xd41b016a, 0x0201ff04, 0x42ce8ed0    ; 00a1c: v_cmp_ngt_f32_e64 vcc_lo, |v4|, 0x42ce8ed0
    dd 0xd41e0100, 0x0201ff04, 0xc2b17218    ; 00a28: v_cmp_nlt_f32_e64 s0, |v4|, 0xc2b17218
    dd 0xbf870123    ; 00a34: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x7e0c4703    ; 00a38: v_rndne_f32_e32 v6, v3
    dd 0xd6130107, 0x840dff04, 0xbfb8aa3b    ; 00a3c: v_fma_f32 v7, |v4|, 0xbfb8aa3b, -v3
    dd 0x08060d03    ; 00a48: v_sub_f32_e32 v3, v3, v6
    dd 0xbf870122    ; 00a4c: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xd6130107, 0x041dff04, 0xb2a5705f    ; 00a50: v_fma_f32 v7, |v4|, 0xb2a5705f, v7
    dd 0x7e0c1106    ; 00a5c: v_cvt_i32_f32_e32 v6, v6
    dd 0x06060f03    ; 00a60: v_add_f32_e32 v3, v3, v7
    dd 0xbf8702a1    ; 00a64: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(TRANS32_DEP_1)
    dd 0x7e064b03    ; 00a68: v_exp_f32_e32 v3, v3
    dd 0x7e000000    ; 00a6c: v_nop
    dd 0xd71c0006, 0x02020d03    ; 00a70: v_ldexp_f32 v6, v3, v6
    dd 0xbf870091    ; 00a78: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x02060c80    ; 00a7c: v_cndmask_b32_e32 v3, 0, v6, vcc_lo
    dd 0xd5010003, 0x000206ff, 0x7f800000    ; 00a80: v_cndmask_b32_e64 v3, 0x7f800000, v3, s0
    dd 0xbe80007e    ; 00a8c: s_mov_b32 s0, exec_lo
    dd 0xbf870001    ; 00a90: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d3606ff, 0x3c23d70a    ; 00a94: v_cmpx_ngt_f32_e32 0x3c23d70a, v3
    dd 0x8d00007e    ; 00a9c: s_xor_b32 s0, exec_lo, s0
    dd 0xbfa5001e    ; 00aa0: s_cbranch_execz 30
    dd 0x060a06f2    ; 00aa4: v_add_f32_e32 v5, 1.0, v3
    dd 0xbf870131    ; 00aa8: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0x7c280aff, 0x00800000    ; 00aac: v_cmp_gt_f32_e32 vcc_lo, 0x800000, v5
    dd 0xd5010006, 0x01a94080    ; 00ab4: v_cndmask_b32_e64 v6, 0, 32, vcc_lo
    dd 0xd5010007, 0x01a9fe80, 0x41b17218    ; 00abc: v_cndmask_b32_e64 v7, 0, 0x41b17218, vcc_lo
    dd 0xd71c0005, 0x02020d05    ; 00ac8: v_ldexp_f32 v5, v5, v6
    dd 0xbf8702a1    ; 00ad0: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(TRANS32_DEP_1)
    dd 0x7e0a4f05    ; 00ad4: v_log_f32_e32 v5, v5
    dd 0x7e000000    ; 00ad8: v_nop
    dd 0x100c0aff, 0x3f317217    ; 00adc: v_mul_f32_e32 v6, 0x3f317217, v5
    dd 0xd411016a, 0x0201ff05, 0x7f800000    ; 00ae4: v_cmp_lt_f32_e64 vcc_lo, |v5|, 0x7f800000
    dd 0xbf870092    ; 00af0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6130008, 0x8419ff05, 0x3f317217    ; 00af4: v_fma_f32 v8, v5, 0x3f317217, -v6
    dd 0x58101105, 0x3377d1cf    ; 00b00: v_fmamk_f32 v8, v5, 0x3377d1cf, v8
    dd 0xbf870091    ; 00b08: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x060c1106    ; 00b0c: v_add_f32_e32 v6, v6, v8
    dd 0x020a0d05    ; 00b10: v_cndmask_b32_e32 v5, v5, v6, vcc_lo
    dd 0xbf870001    ; 00b14: s_delay_alu instid0(VALU_DEP_1)
    dd 0x080a0f05    ; 00b18: v_sub_f32_e32 v5, v5, v7
    dd 0xbe803000    ; 00b1c: s_and_not1_saveexec_b32 s0, s0
    dd 0x100a06ff, 0xbeaaaaab    ; 00b20: v_mul_f32_e32 v5, 0xbeaaaaab, v3
    dd 0xbf870091    ; 00b28: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x060a0af0    ; 00b2c: v_add_f32_e32 v5, 0.5, v5
    dd 0x100a0b03    ; 00b30: v_mul_f32_e32 v5, v3, v5
    dd 0xbf870091    ; 00b34: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x080a0af2    ; 00b38: v_sub_f32_e32 v5, 1.0, v5
    dd 0x100a0b03    ; 00b3c: v_mul_f32_e32 v5, v3, v5
    dd 0x8c7e007e    ; 00b40: s_or_b32 exec_lo, exec_lo, s0
    dd 0x2c060880    ; 00b44: v_max_num_f32_e32 v3, 0, v4
    dd 0xbf870001    ; 00b48: s_delay_alu instid0(VALU_DEP_1)
    dd 0x06080b03    ; 00b4c: v_add_f32_e32 v4, v3, v5
    dd 0x8c7e017e    ; 00b50: s_or_b32 exec_lo, exec_lo, s1
    dd 0xd6fa0006, 0x02003b01    ; 00b54: v_mad_nc_u64_u32 v[6:7], v1, s29, 0
    dd 0xbf88ff83    ; 00b5c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf58809f, 0x00010080, 0x03000001    ; 00b60: v_dual_ashrrev_i32 v1, 31, v1 :: v_dual_mov_b32 v3, 0
    dd 0x7c2808ff, 0x0f800000    ; 00b6c: v_cmp_gt_f32_e32 vcc_lo, 0xf800000, v4
    dd 0x100a08ff, 0x4f800000    ; 00b74: v_mul_f32_e32 v5, 0x4f800000, v4
    dd 0xbf870113    ; 00b7c: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd6350007, 0x041c3b01    ; 00b80: v_mad_u32 v7, v1, s29, v7
    dd 0x02020b04    ; 00b88: v_cndmask_b32_e32 v1, v4, v5, vcc_lo
    dd 0xbf8701a1    ; 00b8c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0x7e106701    ; 00b90: v_sqrt_f32_e32 v8, v1
    dd 0xd47e0000, 0x0201ff01, 0x00000260    ; 00b94: v_cmp_class_f32_e64 s0, v1, 0x260
    dd 0xd6520004, 0x00a90506    ; 00ba0: v_lshl_add_u64 v[4:5], v[6:7], 2, s[42:43]
    dd 0xbf870291    ; 00ba8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(TRANS32_DEP_1)
    dd 0xd6520004, 0x04110440    ; 00bac: v_lshl_add_u64 v[4:5], s[64:65], 2, v[4:5]
    dd 0xcf4100c1, 0x00080081, 0x07000806    ; 00bb4: v_dual_add_nc_u32 v6, -1, v8 :: v_dual_add_nc_u32 v7, 1, v8
    dd 0xbf870112    ; 00bc0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x50040504    ; 00bc4: v_add_nc_u64_e32 v[2:3], v[4:5], v[2:3]
    dd 0xcf4d3106, 0x01081307, 0x05010804    ; 00bc8: v_dual_fma_f32 v4, -v6, v8, v1 :: v_dual_fma_f32 v5, -v7, v8, v1
    dd 0xbf870111    ; 00bd4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd4160001, 0x02020880    ; 00bd8: v_cmp_ge_f32_e64 s1, 0, v4
    dd 0xd4110002, 0x02020a80    ; 00be0: v_cmp_lt_f32_e64 s2, 0, v5
    dd 0xbf870092    ; 00be8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010004, 0x00060d08    ; 00bec: v_cndmask_b32_e64 v4, v8, v6, s1
    dd 0xd5010004, 0x000a0f04    ; 00bf4: v_cndmask_b32_e64 v4, v4, v7, s2
    dd 0xbf870091    ; 00bfc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x100a08ff, 0x37800000    ; 00c00: v_mul_f32_e32 v5, 0x37800000, v4
    dd 0x02080b04    ; 00c08: v_cndmask_b32_e32 v4, v4, v5, vcc_lo
    dd 0xbf870001    ; 00c0c: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd5010001, 0x00020304    ; 00c10: v_cndmask_b32_e64 v1, v4, v1, s0
    dd 0xbf880f9f    ; 00c18: s_wait_alu depctr_va_vdst(0)
    dd 0xee06807c, 0x00880000, 0x00000002    ; 00c1c: global_store_b32 v[2:3], v1, off scope:SCOPE_DEV
    dd 0xbfc50000    ; 00c28: s_wait_xcnt 0x0
    dd 0x8c7e037e    ; 00c2c: s_or_b32 exec_lo, exec_lo, s3
    dd 0xbfc10000    ; 00c30: s_wait_storecnt 0x0
    dd 0xbe804ec1    ; 00c34: s_barrier_signal -1
    dd 0xd44a0000, 0x02020080    ; 00c38: v_cmp_eq_u32_e64 s0, 0, v0
    dd 0xbf94ffff    ; 00c40: s_barrier_wait 0xffff
    dd 0xbe812000    ; 00c44: s_and_saveexec_b32 s1, s0
    dd 0xbfa5002b    ; 00c48: s_cbranch_execz 43
    dd 0x863b9f3a    ; 00c4c: s_ashr_i32 s59, s58, 31
    dd 0xbe84007e    ; 00c50: s_mov_b32 s4, exec_lo
    dd 0xbf88ff83    ; 00c54: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd71f0001, 0x0201007e    ; 00c58: v_mbcnt_lo_u32_b32 v1, exec_lo, 0
    dd 0x8482823a    ; 00c60: s_lshl_b64 s[2:3], s[58:59], 2
    dd 0xbf8700a9    ; 00c64: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xa982022c    ; 00c68: s_add_nc_u64 s[2:3], s[44:45], s[2:3]
    dd 0xbe85007e    ; 00c6c: s_mov_b32 s5, exec_lo
    dd 0x7d940280    ; 00c70: v_cmpx_eq_u32_e32 0, v1
    dd 0xbfa50008    ; 00c74: s_cbranch_execz 8
    dd 0x7e040280    ; 00c78: v_mov_b32_e32 v2, 0
    dd 0xbe841804    ; 00c7c: s_bcnt1_i32_b32 s4, s4
    dd 0xbf870009    ; 00c80: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x7e060204    ; 00c84: v_mov_b32_e32 v3, s4
    dd 0xbf880f9f    ; 00c88: s_wait_alu depctr_va_vdst(0)
    dd 0xee0d4002, 0x01980002, 0x00000402    ; 00c8c: global_atomic_add_u32 v2, v2, v3, s[2:3] offset:4 th:TH_ATOMIC_RETURN scope:SCOPE_DEV
    dd 0xbfc50000    ; 00c98: s_wait_xcnt 0x0
    dd 0x8c7e057e    ; 00c9c: s_or_b32 exec_lo, exec_lo, s5
    dd 0xbfc00000    ; 00ca0: s_wait_loadcnt 0x0
    dd 0x7e080502    ; 00ca4: v_readfirstlane_b32 s4, v2
    dd 0xbf88ff83    ; 00ca8: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e0402ff, 0x00022000    ; 00cac: v_mov_b32_e32 v2, 0x22000
    dd 0x8105c144    ; 00cb4: s_add_co_i32 s5, s68, -1
    dd 0x4a020204    ; 00cb8: v_add_nc_u32_e32 v1, s4, v1
    dd 0xbf870001    ; 00cbc: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7c940205    ; 00cc0: v_cmp_eq_u32_e32 vcc_lo, s5, v1
    dd 0xd5010001, 0x01a90280    ; 00cc4: v_cndmask_b32_e64 v1, 0, 1, vcc_lo
    dd 0xbf880f9f    ; 00ccc: s_wait_alu depctr_va_vdst(0)
    dd 0xd8340000, 0x00000102    ; 00cd0: ds_store_b32 v2, v1
    dd 0x8b7e6a7e    ; 00cd8: s_and_b32 exec_lo, exec_lo, vcc_lo
    dd 0xbfa50006    ; 00cdc: s_cbranch_execz 6
    dd 0xbf88ff83    ; 00ce0: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e020280    ; 00ce4: v_mov_b32_e32 v1, 0
    dd 0xbf880f9f    ; 00ce8: s_wait_alu depctr_va_vdst(0)
    dd 0xee068002, 0x00880000, 0x00000401    ; 00cec: global_store_b32 v1, v1, s[2:3] offset:4 scope:SCOPE_DEV
    dd 0xbfc50000    ; 00cf8: s_wait_xcnt 0x0
    dd 0x8c7e017e    ; 00cfc: s_or_b32 exec_lo, exec_lo, s1
    dd 0xbfc90000    ; 00d00: s_wait_storecnt_dscnt 0x0
    dd 0xbe804ec1    ; 00d04: s_barrier_signal -1
    dd 0xbf88ff83    ; 00d08: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e0202ff, 0x00022000    ; 00d0c: v_mov_b32_e32 v1, 0x22000
    dd 0xbf94ffff    ; 00d14: s_barrier_wait 0xffff
    dd 0xbf880f9f    ; 00d18: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d80000, 0x01000001    ; 00d1c: ds_load_b32 v1, v1
    dd 0xbfc60000    ; 00d24: s_wait_dscnt 0x0
    dd 0x7c940280    ; 00d28: v_cmp_eq_u32_e32 vcc_lo, 0, v1
    dd 0xbfa41ca7    ; 00d2c: s_cbranch_vccnz 7335
    dd 0xee0ac07c, 0x00040000, 0x00000000    ; 00d30: global_inv scope:SCOPE_SE
    dd 0xbfc00000    ; 00d3c: s_wait_loadcnt 0x0
    dd 0xbf08ff1c, 0x00000200    ; 00d40: s_cmp_gt_u32 s28, 0x200
    dd 0xbf88ff83    ; 00d48: s_wait_alu depctr_vm_vsrc(0)
    dd 0x3602009f    ; 00d4c: v_and_b32_e32 v1, 31, v0
    dd 0x980180c1    ; 00d50: s_cselect_b32 s1, -1, 0
    dd 0xbf08ff45, 0x00000100    ; 00d54: s_cmp_gt_u32 s69, 0x100
    dd 0x980280c1    ; 00d5c: s_cselect_b32 s2, -1, 0
    dd 0xbf870009    ; 00d60: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8c1a0201    ; 00d64: s_or_b32 s26, s1, s2
    dd 0xbf07ff1d, 0x00000180    ; 00d68: s_cmp_lg_u32 s29, 0x180
    dd 0x981b80c1    ; 00d70: s_cselect_b32 s27, -1, 0
    dd 0xbf06ff1d, 0x00000180    ; 00d74: s_cmp_eq_u32 s29, 0x180
    dd 0x980180c1    ; 00d7c: s_cselect_b32 s1, -1, 0
    dd 0xbf06861e    ; 00d80: s_cmp_eq_u32 s30, 6
    dd 0x980280c1    ; 00d84: s_cselect_b32 s2, -1, 0
    dd 0xbf8704d9    ; 00d88: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_4) | instid1(SALU_CYCLE_1)
    dd 0x8b010201    ; 00d8c: s_and_b32 s1, s1, s2
    dd 0xbf06ff1d, 0x00000080    ; 00d90: s_cmp_eq_u32 s29, 0x80
    dd 0x980280c1    ; 00d98: s_cselect_b32 s2, -1, 0
    dd 0xbf06831e    ; 00d9c: s_cmp_eq_u32 s30, 3
    dd 0x980380c1    ; 00da0: s_cselect_b32 s3, -1, 0
    dd 0x8b020302    ; 00da4: s_and_b32 s2, s2, s3
    dd 0xbf870499    ; 00da8: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8f240201    ; 00dac: s_nor_b32 s36, s1, s2
    dd 0x8b6a247e    ; 00db0: s_and_b32 vcc_lo, exec_lo, s36
    dd 0xbfa4037c    ; 00db4: s_cbranch_vccnz 892
    dd 0x30380284    ; 00db8: v_lshlrev_b32_e32 v28, 4, v1
    dd 0x8b6a1b7e    ; 00dbc: s_and_b32 vcc_lo, exec_lo, s27
    dd 0xbfa30490    ; 00dc0: s_cbranch_vccz 1168
    dd 0xbf881f9f    ; 00dc4: s_wait_alu depctr_va_vdst(1)
    dd 0xee05c028, 0x0001000a, 0x00000001    ; 00dc8: global_load_b128 v[10:13], v1, s[40:41] scale_offset
    dd 0xca2a0080, 0x1d120085    ; 00dd4: v_dual_mov_b32 v29, 0 :: v_dual_lshrrev_b32 v18, 5, v0
    dd 0xbe980080    ; 00ddc: s_mov_b32 s24, 0
    dd 0xbf870111    ; 00de0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x7c882443    ; 00de4: v_cmp_gt_i32_e32 vcc_lo, s67, v18
    dd 0x5004382a    ; 00de8: v_add_nc_u64_e32 v[2:3], s[42:43], v[28:29]
    dd 0xcf252080, 0x6a120088, 0x0f541204    ; 00dec: v_dual_cndmask_b32 v4, 0, v18, vcc_lo :: v_dual_bitop2_b32 v15, 8, v18 bitop3:0x54
    dd 0xbf870091    ; 00df8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd4440001, 0x02021e43    ; 00dfc: v_cmp_gt_i32_e64 s1, s67, v15
    dd 0xcf409038, 0x00040080, 0x07010f06    ; 00e04: v_dual_add_nc_u32 v6, s56, v4 :: v_dual_cndmask_b32 v7, 0, v15, s1
    dd 0xbf870111    ; 00e10: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd6fa0004, 0x02003b06    ; 00e14: v_mad_nc_u64_u32 v[4:5], v6, s29, 0
    dd 0xcf59009f, 0x00060038, 0x07000706    ; 00e1c: v_dual_ashrrev_i32 v6, 31, v6 :: v_dual_add_nc_u32 v7, s56, v7
    dd 0xbf870111    ; 00e28: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd6fa0010, 0x02003b07    ; 00e2c: v_mad_nc_u64_u32 v[16:17], v7, s29, 0
    dd 0xd6350005, 0x04143b06    ; 00e34: v_mad_u32 v5, v6, s29, v5
    dd 0x340c0e9f    ; 00e3c: v_ashrrev_i32_e32 v6, 31, v7
    dd 0xbf870191    ; 00e40: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd6350011, 0x04443b06    ; 00e44: v_mad_u32 v17, v6, s29, v17
    dd 0xd6520006, 0x04090504    ; 00e4c: v_lshl_add_u64 v[6:7], v[4:5], 2, v[2:3]
    dd 0xbf880f9f    ; 00e54: s_wait_alu depctr_va_vdst(0)
    dd 0xee05c07c, 0x00000006, 0x00000006    ; 00e58: global_load_b128 v[6:9], v[6:7], off
    dd 0xd6520002, 0x04090510    ; 00e64: v_lshl_add_u64 v[2:3], v[16:17], 2, v[2:3]
    dd 0xbf880f9f    ; 00e6c: s_wait_alu depctr_va_vdst(0)
    dd 0xee05c07c, 0x00000002, 0x00000002    ; 00e70: global_load_b128 v[2:5], v[2:3], off
    dd 0xbe83007e    ; 00e7c: s_mov_b32 s3, exec_lo
    dd 0xbfc50000    ; 00e80: s_wait_xcnt 0x0
    dd 0x7d9800ff, 0x00000120    ; 00e84: v_cmpx_gt_u32_e32 0x120, v0
    dd 0xbfa50016    ; 00e8c: s_cbranch_execz 22
    dd 0xca10011d, 0x1414011d    ; 00e90: v_dual_mov_b32 v20, v29 :: v_dual_mov_b32 v21, v29
    dd 0xcf448084, 0x0000011d, 0x16000010    ; 00e98: v_dual_lshlrev_b32 v16, 4, v0 :: v_dual_mov_b32 v22, v29
    dd 0xd44c0002, 0x020200a0    ; 00ea4: v_cmp_gt_u32_e64 s2, 32, v0
    dd 0x7e2e031d    ; 00eac: v_mov_b32_e32 v23, v29
    dd 0xbf880f9f    ; 00eb0: s_wait_alu depctr_va_vdst(0)
    dd 0xdb7c0000, 0x00001410    ; 00eb4: ds_store_b128 v16, v[20:23]
    dd 0x8b7e027e    ; 00ebc: s_and_b32 exec_lo, exec_lo, s2
    dd 0xbfa50009    ; 00ec0: s_cbranch_execz 9
    dd 0xbf88ff83    ; 00ec4: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e280280    ; 00ec8: v_mov_b32_e32 v20, 0
    dd 0xbf870001    ; 00ecc: s_delay_alu instid0(VALU_DEP_1)
    dd 0xca100114, 0x15160114    ; 00ed0: v_dual_mov_b32 v21, v20 :: v_dual_mov_b32 v22, v20
    dd 0x7e2e0314    ; 00ed8: v_mov_b32_e32 v23, v20
    dd 0xbf880f9f    ; 00edc: s_wait_alu depctr_va_vdst(0)
    dd 0xdb7c1000, 0x00001410    ; 00ee0: ds_store_b128 v16, v[20:23] offset:4096
    dd 0x8c7e037e    ; 00ee8: s_or_b32 exec_lo, exec_lo, s3
    dd 0xbfc80000    ; 00eec: s_wait_loadcnt_dscnt 0x0
    dd 0xbe804ec1    ; 00ef0: s_barrier_signal -1
    dd 0xbf94ffff    ; 00ef4: s_barrier_wait 0xffff
    dd 0xbe89206a    ; 00ef8: s_and_saveexec_b32 s9, vcc_lo
    dd 0xbfa50552    ; 00efc: s_cbranch_execz 1362
    dd 0xbf88ff83    ; 00f00: s_wait_alu depctr_vm_vsrc(0)
    dd 0xc9220d0a, 0x16120282    ; 00f04: v_dual_add_f32 v22, v10, v6 :: v_dual_lshlrev_b32 v19, 2, v1
    dd 0x062e0f0b    ; 00f0c: v_add_f32_e32 v23, v11, v7
    dd 0xcc294010, 0x1a02110c    ; 00f10: v_pk_add_f32 v[16:17], v[12:13], v[8:9]
    dd 0xc908050a, 0x140a070b    ; 00f18: v_dual_add_f32 v20, v10, v2 :: v_dual_add_f32 v11, v11, v3
    dd 0xc908090c, 0x0c0c0b0d    ; 00f20: v_dual_add_f32 v12, v12, v4 :: v_dual_add_f32 v13, v13, v5
    dd 0x3a1426c0    ; 00f28: v_xor_b32_e32 v10, 64, v19
    dd 0xbf870194    ; 00f2c: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd62a0015, 0x04422f16    ; 00f30: v_max3_num_f32 v21, v22, v23, v16
    dd 0xd62a0018, 0x04321714    ; 00f38: v_max3_num_f32 v24, v20, v11, v12
    dd 0xbf870112    ; 00f40: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x2c342315    ; 00f44: v_max_num_f32_e32 v26, v21, v17
    dd 0x2c2a1b18    ; 00f48: v_max_num_f32_e32 v21, v24, v13
    dd 0xbf870112    ; 00f4c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x7e3002fa, 0xff01611a    ; 00f50: v_mov_b32_dpp v24, v26 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0x7e3202fa, 0xff016115    ; 00f58: v_mov_b32_dpp v25, v21 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 00f60: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xca94311a, 0x18183315    ; 00f64: v_dual_max_num_f32 v24, v26, v24 :: v_dual_max_num_f32 v25, v21, v25
    dd 0x7e3602fa, 0xff016218    ; 00f6c: v_mov_b32_dpp v27, v24 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870092    ; 00f74: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x7e3a02fa, 0xff016219    ; 00f78: v_mov_b32_dpp v29, v25 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xca943718, 0x18183b19    ; 00f80: v_dual_max_num_f32 v24, v24, v27 :: v_dual_max_num_f32 v25, v25, v29
    dd 0xbf870111    ; 00f88: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x7e3602fa, 0xff016418    ; 00f8c: v_mov_b32_dpp v27, v24 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0x7e3a02fa, 0xff016419    ; 00f94: v_mov_b32_dpp v29, v25 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 00f9c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xca943718, 0x18183b19    ; 00fa0: v_dual_max_num_f32 v24, v24, v27 :: v_dual_max_num_f32 v25, v25, v29
    dd 0x7e3602fa, 0xff016818    ; 00fa8: v_mov_b32_dpp v27, v24 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf870092    ; 00fb0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x7e3a02fa, 0xff016819    ; 00fb4: v_mov_b32_dpp v29, v25 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xca943718, 0x1b183b19    ; 00fbc: v_dual_max_num_f32 v27, v24, v27 :: v_dual_max_num_f32 v24, v25, v29
    dd 0xbf880f9f    ; 00fc4: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x1d001b0a    ; 00fc8: ds_bpermute_b32 v29, v10, v27
    dd 0xdacc0000, 0x1900180a    ; 00fd0: ds_bpermute_b32 v25, v10, v24
    dd 0xbfc60001    ; 00fd8: s_wait_dscnt 0x1
    dd 0x2c363b1b    ; 00fdc: v_max_num_f32_e32 v27, v27, v29
    dd 0xbf870001    ; 00fe0: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd4120005, 0x0202371a    ; 00fe4: v_cmp_eq_f32_e64 s5, v26, v27
    dd 0xd4120004, 0x02023711    ; 00fec: v_cmp_eq_f32_e64 s4, v17, v27
    dd 0xd4120003, 0x02023710    ; 00ff4: v_cmp_eq_f32_e64 s3, v16, v27
    dd 0x7c243717    ; 00ffc: v_cmp_eq_f32_e32 vcc_lo, v23, v27
    dd 0xd41d0002, 0x02023716    ; 01000: v_cmp_neq_f32_e64 s2, v22, v27
    dd 0xbe870805    ; 01008: s_ctz_i32_b32 s7, s5
    dd 0xd501001a, 0x00110680    ; 0100c: v_cndmask_b32_e64 v26, 0, 3, s4
    dd 0xbf078005    ; 01014: s_cmp_lg_u32 s5, 0
    dd 0x98068007    ; 01018: s_cselect_b32 s6, s7, 0
    dd 0x8108c105    ; 0101c: s_add_co_i32 s8, s5, -1
    dd 0xbf8700a1    ; 01020: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd501001a, 0x000d051a    ; 01024: v_cndmask_b32_e64 v26, v26, 2, s3
    dd 0x8b080805    ; 0102c: s_and_b32 s8, s5, s8
    dd 0xd501001a, 0x01a9031a    ; 01030: v_cndmask_b32_e64 v26, v26, 1, vcc_lo
    dd 0xbf8700a1    ; 01038: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd501001a, 0x000a3480    ; 0103c: v_cndmask_b32_e64 v26, 0, v26, s2
    dd 0xbf88ff87    ; 01044: s_wait_alu depctr_vm_vsrc(1)
    dd 0x3836271a    ; 01048: v_or_b32_e32 v27, v26, v19
    dd 0xbfa10025    ; 0104c: s_cbranch_scc0 37
    dd 0xbf870091    ; 01050: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501001d, 0x001636ff, 0x7fffffff    ; 01054: v_cndmask_b32_e64 v29, 0x7fffffff, v27, s5
    dd 0x7e3c02fa, 0xff01611d    ; 01060: v_mov_b32_dpp v30, v29 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 01068: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x223a3d1d    ; 0106c: v_min_i32_e32 v29, v29, v30
    dd 0x7e3c02fa, 0xff01621d    ; 01070: v_mov_b32_dpp v30, v29 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 01078: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x223a3d1d    ; 0107c: v_min_i32_e32 v29, v29, v30
    dd 0x7e3c02fa, 0xff01641d    ; 01080: v_mov_b32_dpp v30, v29 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 01088: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x223a3d1d    ; 0108c: v_min_i32_e32 v29, v29, v30
    dd 0x7e3c02fa, 0xff01681d    ; 01090: v_mov_b32_dpp v30, v29 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf8700d1    ; 01098: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_4) | instid1(VALU_DEP_1)
    dd 0x223a3d1d    ; 0109c: v_min_i32_e32 v29, v29, v30
    dd 0xbf880f9f    ; 010a0: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x1e001d0a    ; 010a4: ds_bpermute_b32 v30, v10, v29
    dd 0xbfc60000    ; 010ac: s_wait_dscnt 0x0
    dd 0x223a3d1d    ; 010b0: v_min_i32_e32 v29, v29, v30
    dd 0xd44a0006, 0x02023b1b    ; 010b4: v_cmp_eq_u32_e64 s6, v27, v29
    dd 0x8b050605    ; 010bc: s_and_b32 s5, s5, s6
    dd 0xbf88ff83    ; 010c0: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd501001d, 0x00150280    ; 010c4: v_cndmask_b32_e64 v29, 0, 1, s5
    dd 0xbf8704b1    ; 010cc: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xd44d0005, 0x02023a80    ; 010d0: v_cmp_ne_u32_e64 s5, 0, v29
    dd 0xbf068005    ; 010d8: s_cmp_eq_u32 s5, 0
    dd 0xbe850805    ; 010dc: s_ctz_i32_b32 s5, s5
    dd 0x98060507    ; 010e0: s_cselect_b32 s6, s7, s5
    dd 0xd501001d, 0x00121306    ; 010e4: v_cndmask_b32_e64 v29, v6, v9, s4
    dd 0xbf8701a2    ; 010ec: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xd760000c, 0x02000d1b    ; 010f0: v_readlane_b32 s12, v27, s6
    dd 0xd44a0004, 0x02020206    ; 010f8: v_cmp_eq_u32_e64 s4, s6, v1
    dd 0xd501001b, 0x000e111d    ; 01100: v_cndmask_b32_e64 v27, v29, v8, s3
    dd 0xbf870091    ; 01108: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x02360f1b    ; 0110c: v_cndmask_b32_e32 v27, v27, v7, vcc_lo
    dd 0xd501001b, 0x000a3706    ; 01110: v_cndmask_b32_e64 v27, v6, v27, s2
    dd 0xbf870001    ; 01118: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd760000a, 0x02000d1b    ; 0111c: v_readlane_b32 s10, v27, s6
    dd 0xbe862004    ; 01124: s_and_saveexec_b32 s6, s4
    dd 0xbfa50014    ; 01128: s_cbranch_execz 20
    dd 0xd44d0003, 0x02023480    ; 0112c: v_cmp_ne_u32_e64 s3, 0, v26
    dd 0xd44d0004, 0x02023483    ; 01134: v_cmp_ne_u32_e64 s4, 3, v26
    dd 0xd44d0005, 0x02023482    ; 0113c: v_cmp_ne_u32_e64 s5, 2, v26
    dd 0x8b026a02    ; 01144: s_and_b32 s2, s2, vcc_lo
    dd 0xbf870009    ; 01148: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xd5010017, 0x0009ff17, 0xff800000    ; 0114c: v_cndmask_b32_e64 v23, v23, 0xff800000, s2
    dd 0xd5010016, 0x000e2cff, 0xff800000    ; 01158: v_cndmask_b32_e64 v22, 0xff800000, v22, s3
    dd 0xd5010011, 0x001222ff, 0xff800000    ; 01164: v_cndmask_b32_e64 v17, 0xff800000, v17, s4
    dd 0xd5010010, 0x001620ff, 0xff800000    ; 01170: v_cndmask_b32_e64 v16, 0xff800000, v16, s5
    dd 0x8c7e067e    ; 0117c: s_or_b32 exec_lo, exec_lo, s6
    dd 0xbfc60000    ; 01180: s_wait_dscnt 0x0
    dd 0x2c303318    ; 01184: v_max_num_f32_e32 v24, v24, v25
    dd 0xbf870001    ; 01188: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd4120005, 0x02023115    ; 0118c: v_cmp_eq_f32_e64 s5, v21, v24
    dd 0xd4120004, 0x0202310d    ; 01194: v_cmp_eq_f32_e64 s4, v13, v24
    dd 0xd4120003, 0x0202310c    ; 0119c: v_cmp_eq_f32_e64 s3, v12, v24
    dd 0x7c24310b    ; 011a4: v_cmp_eq_f32_e32 vcc_lo, v11, v24
    dd 0xd41d0002, 0x02023114    ; 011a8: v_cmp_neq_f32_e64 s2, v20, v24
    dd 0xbe870805    ; 011b0: s_ctz_i32_b32 s7, s5
    dd 0xbf88ff83    ; 011b4: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd5010018, 0x00110680    ; 011b8: v_cndmask_b32_e64 v24, 0, 3, s4
    dd 0xbf078005    ; 011c0: s_cmp_lg_u32 s5, 0
    dd 0x98068007    ; 011c4: s_cselect_b32 s6, s7, 0
    dd 0x8108c105    ; 011c8: s_add_co_i32 s8, s5, -1
    dd 0xbf8700a1    ; 011cc: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd5010018, 0x000d0518    ; 011d0: v_cndmask_b32_e64 v24, v24, 2, s3
    dd 0x8b080805    ; 011d8: s_and_b32 s8, s5, s8
    dd 0xd5010018, 0x01a90318    ; 011dc: v_cndmask_b32_e64 v24, v24, 1, vcc_lo
    dd 0xbf870091    ; 011e4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010018, 0x000a3080    ; 011e8: v_cndmask_b32_e64 v24, 0, v24, s2
    dd 0x38322718    ; 011f0: v_or_b32_e32 v25, v24, v19
    dd 0xbfa10025    ; 011f4: s_cbranch_scc0 37
    dd 0xbf870091    ; 011f8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501001a, 0x001632ff, 0x7fffffff    ; 011fc: v_cndmask_b32_e64 v26, 0x7fffffff, v25, s5
    dd 0x7e3602fa, 0xff01611a    ; 01208: v_mov_b32_dpp v27, v26 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 01210: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2234371a    ; 01214: v_min_i32_e32 v26, v26, v27
    dd 0x7e3602fa, 0xff01621a    ; 01218: v_mov_b32_dpp v27, v26 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 01220: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2234371a    ; 01224: v_min_i32_e32 v26, v26, v27
    dd 0x7e3602fa, 0xff01641a    ; 01228: v_mov_b32_dpp v27, v26 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 01230: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2234371a    ; 01234: v_min_i32_e32 v26, v26, v27
    dd 0x7e3602fa, 0xff01681a    ; 01238: v_mov_b32_dpp v27, v26 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf8700d1    ; 01240: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_4) | instid1(VALU_DEP_1)
    dd 0x2234371a    ; 01244: v_min_i32_e32 v26, v26, v27
    dd 0xbf880f9f    ; 01248: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x1b001a0a    ; 0124c: ds_bpermute_b32 v27, v10, v26
    dd 0xbfc60000    ; 01254: s_wait_dscnt 0x0
    dd 0x2234371a    ; 01258: v_min_i32_e32 v26, v26, v27
    dd 0xd44a0006, 0x02023519    ; 0125c: v_cmp_eq_u32_e64 s6, v25, v26
    dd 0x8b050605    ; 01264: s_and_b32 s5, s5, s6
    dd 0xbf88ff83    ; 01268: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd501001a, 0x00150280    ; 0126c: v_cndmask_b32_e64 v26, 0, 1, s5
    dd 0xbf8704b1    ; 01274: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xd44d0005, 0x02023480    ; 01278: v_cmp_ne_u32_e64 s5, 0, v26
    dd 0xbf068005    ; 01280: s_cmp_eq_u32 s5, 0
    dd 0xbe850805    ; 01284: s_ctz_i32_b32 s5, s5
    dd 0x98060507    ; 01288: s_cselect_b32 s6, s7, s5
    dd 0xd501001a, 0x00120b02    ; 0128c: v_cndmask_b32_e64 v26, v2, v5, s4
    dd 0xbf8701a2    ; 01294: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xd760000d, 0x02000d19    ; 01298: v_readlane_b32 s13, v25, s6
    dd 0xd44a0004, 0x02020206    ; 012a0: v_cmp_eq_u32_e64 s4, s6, v1
    dd 0xd5010019, 0x000e091a    ; 012a8: v_cndmask_b32_e64 v25, v26, v4, s3
    dd 0xbf870091    ; 012b0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x02320719    ; 012b4: v_cndmask_b32_e32 v25, v25, v3, vcc_lo
    dd 0xd5010019, 0x000a3302    ; 012b8: v_cndmask_b32_e64 v25, v2, v25, s2
    dd 0xbf870001    ; 012c0: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd760000b, 0x02000d19    ; 012c4: v_readlane_b32 s11, v25, s6
    dd 0xbe862004    ; 012cc: s_and_saveexec_b32 s6, s4
    dd 0xbfa50018    ; 012d0: s_cbranch_execz 24
    dd 0xd44d0003, 0x02023080    ; 012d4: v_cmp_ne_u32_e64 s3, 0, v24
    dd 0xd44d0004, 0x02023082    ; 012dc: v_cmp_ne_u32_e64 s4, 2, v24
    dd 0xd44d0005, 0x02023083    ; 012e4: v_cmp_ne_u32_e64 s5, 3, v24
    dd 0x8b026a02    ; 012ec: s_and_b32 s2, s2, vcc_lo
    dd 0xbf870149    ; 012f0: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_3) | instid1(VALU_DEP_2)
    dd 0xd501000b, 0x0009ff0b, 0xff800000    ; 012f4: v_cndmask_b32_e64 v11, v11, 0xff800000, s2
    dd 0xd5010014, 0x000e28ff, 0xff800000    ; 01300: v_cndmask_b32_e64 v20, 0xff800000, v20, s3
    dd 0xd501000c, 0x001218ff, 0xff800000    ; 0130c: v_cndmask_b32_e64 v12, 0xff800000, v12, s4
    dd 0xd501000d, 0x00161aff, 0xff800000    ; 01318: v_cndmask_b32_e64 v13, 0xff800000, v13, s5
    dd 0xd62a0015, 0x04321714    ; 01324: v_max3_num_f32 v21, v20, v11, v12
    dd 0xbf870001    ; 0132c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x2c2a1b15    ; 01330: v_max_num_f32_e32 v21, v21, v13
    dd 0x8c7e067e    ; 01334: s_or_b32 exec_lo, exec_lo, s6
    dd 0xbf870121    ; 01338: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x7e3002fa, 0xff016115    ; 0133c: v_mov_b32_dpp v24, v21 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xd62a0019, 0x04422f16    ; 01344: v_max3_num_f32 v25, v22, v23, v16
    dd 0x2c303115    ; 0134c: v_max_num_f32_e32 v24, v21, v24
    dd 0xbf870112    ; 01350: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x2c342319    ; 01354: v_max_num_f32_e32 v26, v25, v17
    dd 0x7e3202fa, 0xff016218    ; 01358: v_mov_b32_dpp v25, v24 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870092    ; 01360: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x7e3602fa, 0xff01611a    ; 01364: v_mov_b32_dpp v27, v26 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xca943318, 0x1818371a    ; 0136c: v_dual_max_num_f32 v24, v24, v25 :: v_dual_max_num_f32 v25, v26, v27
    dd 0xbf870111    ; 01374: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x7e3602fa, 0xff016418    ; 01378: v_mov_b32_dpp v27, v24 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0x7e3a02fa, 0xff016219    ; 01380: v_mov_b32_dpp v29, v25 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 01388: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xca943718, 0x18183b19    ; 0138c: v_dual_max_num_f32 v24, v24, v27 :: v_dual_max_num_f32 v25, v25, v29
    dd 0x7e3602fa, 0xff016818    ; 01394: v_mov_b32_dpp v27, v24 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf870092    ; 0139c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x7e3a02fa, 0xff016419    ; 013a0: v_mov_b32_dpp v29, v25 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xca943718, 0x181a3b19    ; 013a8: v_dual_max_num_f32 v24, v24, v27 :: v_dual_max_num_f32 v27, v25, v29
    dd 0xbf880f9f    ; 013b0: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x1900180a    ; 013b4: ds_bpermute_b32 v25, v10, v24
    dd 0x7e3a02fa, 0xff01681b    ; 013bc: v_mov_b32_dpp v29, v27 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf8700d1    ; 013c4: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_4) | instid1(VALU_DEP_1)
    dd 0x2c363b1b    ; 013c8: v_max_num_f32_e32 v27, v27, v29
    dd 0xbf880f9f    ; 013cc: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x1d001b0a    ; 013d0: ds_bpermute_b32 v29, v10, v27
    dd 0xbfc60000    ; 013d8: s_wait_dscnt 0x0
    dd 0x2c363b1b    ; 013dc: v_max_num_f32_e32 v27, v27, v29
    dd 0xd4120005, 0x0202371a    ; 013e0: v_cmp_eq_f32_e64 s5, v26, v27
    dd 0xd4120004, 0x02023711    ; 013e8: v_cmp_eq_f32_e64 s4, v17, v27
    dd 0xd4120003, 0x02023710    ; 013f0: v_cmp_eq_f32_e64 s3, v16, v27
    dd 0x7c243717    ; 013f8: v_cmp_eq_f32_e32 vcc_lo, v23, v27
    dd 0xd41d0002, 0x02023716    ; 013fc: v_cmp_neq_f32_e64 s2, v22, v27
    dd 0xbe870805    ; 01404: s_ctz_i32_b32 s7, s5
    dd 0xd501001a, 0x00110680    ; 01408: v_cndmask_b32_e64 v26, 0, 3, s4
    dd 0xbf078005    ; 01410: s_cmp_lg_u32 s5, 0
    dd 0x98068007    ; 01414: s_cselect_b32 s6, s7, 0
    dd 0x8108c105    ; 01418: s_add_co_i32 s8, s5, -1
    dd 0xbf8700a1    ; 0141c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd501001a, 0x000d051a    ; 01420: v_cndmask_b32_e64 v26, v26, 2, s3
    dd 0x8b080805    ; 01428: s_and_b32 s8, s5, s8
    dd 0xd501001a, 0x01a9031a    ; 0142c: v_cndmask_b32_e64 v26, v26, 1, vcc_lo
    dd 0xbf8700a1    ; 01434: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd501001a, 0x000a3480    ; 01438: v_cndmask_b32_e64 v26, 0, v26, s2
    dd 0xbf88ff83    ; 01440: s_wait_alu depctr_vm_vsrc(0)
    dd 0x3836271a    ; 01444: v_or_b32_e32 v27, v26, v19
    dd 0xbfa10025    ; 01448: s_cbranch_scc0 37
    dd 0xbf870091    ; 0144c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501001d, 0x001636ff, 0x7fffffff    ; 01450: v_cndmask_b32_e64 v29, 0x7fffffff, v27, s5
    dd 0x7e3c02fa, 0xff01611d    ; 0145c: v_mov_b32_dpp v30, v29 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 01464: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x223a3d1d    ; 01468: v_min_i32_e32 v29, v29, v30
    dd 0x7e3c02fa, 0xff01621d    ; 0146c: v_mov_b32_dpp v30, v29 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 01474: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x223a3d1d    ; 01478: v_min_i32_e32 v29, v29, v30
    dd 0x7e3c02fa, 0xff01641d    ; 0147c: v_mov_b32_dpp v30, v29 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 01484: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x223a3d1d    ; 01488: v_min_i32_e32 v29, v29, v30
    dd 0x7e3c02fa, 0xff01681d    ; 0148c: v_mov_b32_dpp v30, v29 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf8700d1    ; 01494: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_4) | instid1(VALU_DEP_1)
    dd 0x223a3d1d    ; 01498: v_min_i32_e32 v29, v29, v30
    dd 0xbf880f9f    ; 0149c: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x1e001d0a    ; 014a0: ds_bpermute_b32 v30, v10, v29
    dd 0xbfc60000    ; 014a8: s_wait_dscnt 0x0
    dd 0x223a3d1d    ; 014ac: v_min_i32_e32 v29, v29, v30
    dd 0xd44a0006, 0x02023b1b    ; 014b0: v_cmp_eq_u32_e64 s6, v27, v29
    dd 0x8b050605    ; 014b8: s_and_b32 s5, s5, s6
    dd 0xbf88ff83    ; 014bc: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd501001d, 0x00150280    ; 014c0: v_cndmask_b32_e64 v29, 0, 1, s5
    dd 0xbf8704b1    ; 014c8: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xd44d0005, 0x02023a80    ; 014cc: v_cmp_ne_u32_e64 s5, 0, v29
    dd 0xbf068005    ; 014d4: s_cmp_eq_u32 s5, 0
    dd 0xbe850805    ; 014d8: s_ctz_i32_b32 s5, s5
    dd 0x98060507    ; 014dc: s_cselect_b32 s6, s7, s5
    dd 0xd501001d, 0x00121306    ; 014e0: v_cndmask_b32_e64 v29, v6, v9, s4
    dd 0xbf8701a2    ; 014e8: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xd7600010, 0x02000d1b    ; 014ec: v_readlane_b32 s16, v27, s6
    dd 0xd44a0004, 0x02020206    ; 014f4: v_cmp_eq_u32_e64 s4, s6, v1
    dd 0xd501001b, 0x000e111d    ; 014fc: v_cndmask_b32_e64 v27, v29, v8, s3
    dd 0xbf870091    ; 01504: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x02360f1b    ; 01508: v_cndmask_b32_e32 v27, v27, v7, vcc_lo
    dd 0xd501001b, 0x000a3706    ; 0150c: v_cndmask_b32_e64 v27, v6, v27, s2
    dd 0xbf870001    ; 01514: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd760000e, 0x02000d1b    ; 01518: v_readlane_b32 s14, v27, s6
    dd 0xbe862004    ; 01520: s_and_saveexec_b32 s6, s4
    dd 0xbfa50014    ; 01524: s_cbranch_execz 20
    dd 0xd44d0003, 0x02023480    ; 01528: v_cmp_ne_u32_e64 s3, 0, v26
    dd 0xd44d0004, 0x02023482    ; 01530: v_cmp_ne_u32_e64 s4, 2, v26
    dd 0xd44d0005, 0x02023483    ; 01538: v_cmp_ne_u32_e64 s5, 3, v26
    dd 0x8b026a02    ; 01540: s_and_b32 s2, s2, vcc_lo
    dd 0xbf870009    ; 01544: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xd5010017, 0x0009ff17, 0xff800000    ; 01548: v_cndmask_b32_e64 v23, v23, 0xff800000, s2
    dd 0xd5010016, 0x000e2cff, 0xff800000    ; 01554: v_cndmask_b32_e64 v22, 0xff800000, v22, s3
    dd 0xd5010010, 0x001220ff, 0xff800000    ; 01560: v_cndmask_b32_e64 v16, 0xff800000, v16, s4
    dd 0xd5010011, 0x001622ff, 0xff800000    ; 0156c: v_cndmask_b32_e64 v17, 0xff800000, v17, s5
    dd 0x8c7e067e    ; 01578: s_or_b32 exec_lo, exec_lo, s6
    dd 0x2c303318    ; 0157c: v_max_num_f32_e32 v24, v24, v25
    dd 0xbf870001    ; 01580: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd4120005, 0x02023115    ; 01584: v_cmp_eq_f32_e64 s5, v21, v24
    dd 0xd4120004, 0x0202310d    ; 0158c: v_cmp_eq_f32_e64 s4, v13, v24
    dd 0xd4120003, 0x0202310c    ; 01594: v_cmp_eq_f32_e64 s3, v12, v24
    dd 0x7c24310b    ; 0159c: v_cmp_eq_f32_e32 vcc_lo, v11, v24
    dd 0xd41d0002, 0x02023114    ; 015a0: v_cmp_neq_f32_e64 s2, v20, v24
    dd 0xbe870805    ; 015a8: s_ctz_i32_b32 s7, s5
    dd 0xd5010018, 0x00110680    ; 015ac: v_cndmask_b32_e64 v24, 0, 3, s4
    dd 0xbf078005    ; 015b4: s_cmp_lg_u32 s5, 0
    dd 0x98068007    ; 015b8: s_cselect_b32 s6, s7, 0
    dd 0x8108c105    ; 015bc: s_add_co_i32 s8, s5, -1
    dd 0xbf8700a1    ; 015c0: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd5010018, 0x000d0518    ; 015c4: v_cndmask_b32_e64 v24, v24, 2, s3
    dd 0x8b080805    ; 015cc: s_and_b32 s8, s5, s8
    dd 0xd5010018, 0x01a90318    ; 015d0: v_cndmask_b32_e64 v24, v24, 1, vcc_lo
    dd 0xbf870091    ; 015d8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010018, 0x000a3080    ; 015dc: v_cndmask_b32_e64 v24, 0, v24, s2
    dd 0x38322718    ; 015e4: v_or_b32_e32 v25, v24, v19
    dd 0xbfa10025    ; 015e8: s_cbranch_scc0 37
    dd 0xbf870091    ; 015ec: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501001a, 0x001632ff, 0x7fffffff    ; 015f0: v_cndmask_b32_e64 v26, 0x7fffffff, v25, s5
    dd 0x7e3602fa, 0xff01611a    ; 015fc: v_mov_b32_dpp v27, v26 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 01604: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2234371a    ; 01608: v_min_i32_e32 v26, v26, v27
    dd 0x7e3602fa, 0xff01621a    ; 0160c: v_mov_b32_dpp v27, v26 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 01614: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2234371a    ; 01618: v_min_i32_e32 v26, v26, v27
    dd 0x7e3602fa, 0xff01641a    ; 0161c: v_mov_b32_dpp v27, v26 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 01624: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2234371a    ; 01628: v_min_i32_e32 v26, v26, v27
    dd 0x7e3602fa, 0xff01681a    ; 0162c: v_mov_b32_dpp v27, v26 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf8700d1    ; 01634: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_4) | instid1(VALU_DEP_1)
    dd 0x2234371a    ; 01638: v_min_i32_e32 v26, v26, v27
    dd 0xbf880f9f    ; 0163c: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x1b001a0a    ; 01640: ds_bpermute_b32 v27, v10, v26
    dd 0xbfc60000    ; 01648: s_wait_dscnt 0x0
    dd 0x2234371a    ; 0164c: v_min_i32_e32 v26, v26, v27
    dd 0xd44a0006, 0x02023519    ; 01650: v_cmp_eq_u32_e64 s6, v25, v26
    dd 0x8b050605    ; 01658: s_and_b32 s5, s5, s6
    dd 0xbf88ff83    ; 0165c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd501001a, 0x00150280    ; 01660: v_cndmask_b32_e64 v26, 0, 1, s5
    dd 0xbf8704b1    ; 01668: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xd44d0005, 0x02023480    ; 0166c: v_cmp_ne_u32_e64 s5, 0, v26
    dd 0xbf068005    ; 01674: s_cmp_eq_u32 s5, 0
    dd 0xbe850805    ; 01678: s_ctz_i32_b32 s5, s5
    dd 0x98060507    ; 0167c: s_cselect_b32 s6, s7, s5
    dd 0xd501001a, 0x00120b02    ; 01680: v_cndmask_b32_e64 v26, v2, v5, s4
    dd 0xbf8701a2    ; 01688: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xd7600011, 0x02000d19    ; 0168c: v_readlane_b32 s17, v25, s6
    dd 0xd44a0004, 0x02020206    ; 01694: v_cmp_eq_u32_e64 s4, s6, v1
    dd 0xd5010019, 0x000e091a    ; 0169c: v_cndmask_b32_e64 v25, v26, v4, s3
    dd 0xbf870091    ; 016a4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x02320719    ; 016a8: v_cndmask_b32_e32 v25, v25, v3, vcc_lo
    dd 0xd5010019, 0x000a3302    ; 016ac: v_cndmask_b32_e64 v25, v2, v25, s2
    dd 0xbf870001    ; 016b4: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd760000f, 0x02000d19    ; 016b8: v_readlane_b32 s15, v25, s6
    dd 0xbe862004    ; 016c0: s_and_saveexec_b32 s6, s4
    dd 0xbfa50018    ; 016c4: s_cbranch_execz 24
    dd 0xd44d0003, 0x02023080    ; 016c8: v_cmp_ne_u32_e64 s3, 0, v24
    dd 0xd44d0004, 0x02023082    ; 016d0: v_cmp_ne_u32_e64 s4, 2, v24
    dd 0xd44d0005, 0x02023083    ; 016d8: v_cmp_ne_u32_e64 s5, 3, v24
    dd 0x8b026a02    ; 016e0: s_and_b32 s2, s2, vcc_lo
    dd 0xbf870149    ; 016e4: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_3) | instid1(VALU_DEP_2)
    dd 0xd501000b, 0x0009ff0b, 0xff800000    ; 016e8: v_cndmask_b32_e64 v11, v11, 0xff800000, s2
    dd 0xd5010014, 0x000e28ff, 0xff800000    ; 016f4: v_cndmask_b32_e64 v20, 0xff800000, v20, s3
    dd 0xd501000c, 0x001218ff, 0xff800000    ; 01700: v_cndmask_b32_e64 v12, 0xff800000, v12, s4
    dd 0xd501000d, 0x00161aff, 0xff800000    ; 0170c: v_cndmask_b32_e64 v13, 0xff800000, v13, s5
    dd 0xd62a0015, 0x04321714    ; 01718: v_max3_num_f32 v21, v20, v11, v12
    dd 0xbf870001    ; 01720: s_delay_alu instid0(VALU_DEP_1)
    dd 0x2c2a1b15    ; 01724: v_max_num_f32_e32 v21, v21, v13
    dd 0x8c7e067e    ; 01728: s_or_b32 exec_lo, exec_lo, s6
    dd 0xbf870121    ; 0172c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x7e3002fa, 0xff016115    ; 01730: v_mov_b32_dpp v24, v21 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xd62a0019, 0x04422f16    ; 01738: v_max3_num_f32 v25, v22, v23, v16
    dd 0x2c303115    ; 01740: v_max_num_f32_e32 v24, v21, v24
    dd 0xbf870112    ; 01744: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x2c342319    ; 01748: v_max_num_f32_e32 v26, v25, v17
    dd 0x7e3202fa, 0xff016218    ; 0174c: v_mov_b32_dpp v25, v24 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870092    ; 01754: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x7e3602fa, 0xff01611a    ; 01758: v_mov_b32_dpp v27, v26 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xca943318, 0x1818371a    ; 01760: v_dual_max_num_f32 v24, v24, v25 :: v_dual_max_num_f32 v25, v26, v27
    dd 0xbf870111    ; 01768: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x7e3602fa, 0xff016418    ; 0176c: v_mov_b32_dpp v27, v24 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0x7e3a02fa, 0xff016219    ; 01774: v_mov_b32_dpp v29, v25 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0177c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xca943718, 0x18183b19    ; 01780: v_dual_max_num_f32 v24, v24, v27 :: v_dual_max_num_f32 v25, v25, v29
    dd 0x7e3602fa, 0xff016818    ; 01788: v_mov_b32_dpp v27, v24 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf870092    ; 01790: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x7e3a02fa, 0xff016419    ; 01794: v_mov_b32_dpp v29, v25 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xca943718, 0x181a3b19    ; 0179c: v_dual_max_num_f32 v24, v24, v27 :: v_dual_max_num_f32 v27, v25, v29
    dd 0xbf880f9f    ; 017a4: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x1900180a    ; 017a8: ds_bpermute_b32 v25, v10, v24
    dd 0x7e3a02fa, 0xff01681b    ; 017b0: v_mov_b32_dpp v29, v27 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf8700d1    ; 017b8: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_4) | instid1(VALU_DEP_1)
    dd 0x2c363b1b    ; 017bc: v_max_num_f32_e32 v27, v27, v29
    dd 0xbf880f9f    ; 017c0: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x1d001b0a    ; 017c4: ds_bpermute_b32 v29, v10, v27
    dd 0xbfc60000    ; 017cc: s_wait_dscnt 0x0
    dd 0x2c363b1b    ; 017d0: v_max_num_f32_e32 v27, v27, v29
    dd 0xd4120004, 0x0202371a    ; 017d4: v_cmp_eq_f32_e64 s4, v26, v27
    dd 0xd4120003, 0x02023711    ; 017dc: v_cmp_eq_f32_e64 s3, v17, v27
    dd 0x7c243710    ; 017e4: v_cmp_eq_f32_e32 vcc_lo, v16, v27
    dd 0xd4120005, 0x02023717    ; 017e8: v_cmp_eq_f32_e64 s5, v23, v27
    dd 0xd4120002, 0x02023716    ; 017f0: v_cmp_eq_f32_e64 s2, v22, v27
    dd 0xbe870804    ; 017f8: s_ctz_i32_b32 s7, s4
    dd 0xd5010010, 0x000d0680    ; 017fc: v_cndmask_b32_e64 v16, 0, 3, s3
    dd 0xbf078004    ; 01804: s_cmp_lg_u32 s4, 0
    dd 0x98088007    ; 01808: s_cselect_b32 s8, s7, 0
    dd 0x8106c104    ; 0180c: s_add_co_i32 s6, s4, -1
    dd 0xbf8700a1    ; 01810: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd5010010, 0x01a90510    ; 01814: v_cndmask_b32_e64 v16, v16, 2, vcc_lo
    dd 0x8b060604    ; 0181c: s_and_b32 s6, s4, s6
    dd 0xd5010010, 0x00150310    ; 01820: v_cndmask_b32_e64 v16, v16, 1, s5
    dd 0xbf870091    ; 01828: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010010, 0x00090110    ; 0182c: v_cndmask_b32_e64 v16, v16, 0, s2
    dd 0x38202710    ; 01834: v_or_b32_e32 v16, v16, v19
    dd 0xbfa10025    ; 01838: s_cbranch_scc0 37
    dd 0xbf870091    ; 0183c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010011, 0x001220ff, 0x7fffffff    ; 01840: v_cndmask_b32_e64 v17, 0x7fffffff, v16, s4
    dd 0x7e2c02fa, 0xff016111    ; 0184c: v_mov_b32_dpp v22, v17 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 01854: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x22222d11    ; 01858: v_min_i32_e32 v17, v17, v22
    dd 0x7e2c02fa, 0xff016211    ; 0185c: v_mov_b32_dpp v22, v17 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 01864: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x22222d11    ; 01868: v_min_i32_e32 v17, v17, v22
    dd 0x7e2c02fa, 0xff016411    ; 0186c: v_mov_b32_dpp v22, v17 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 01874: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x22222d11    ; 01878: v_min_i32_e32 v17, v17, v22
    dd 0x7e2c02fa, 0xff016811    ; 0187c: v_mov_b32_dpp v22, v17 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf8700d1    ; 01884: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_4) | instid1(VALU_DEP_1)
    dd 0x22222d11    ; 01888: v_min_i32_e32 v17, v17, v22
    dd 0xbf880f9f    ; 0188c: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x1600110a    ; 01890: ds_bpermute_b32 v22, v10, v17
    dd 0xbfc60000    ; 01898: s_wait_dscnt 0x0
    dd 0x22222d11    ; 0189c: v_min_i32_e32 v17, v17, v22
    dd 0xd44a0006, 0x02022310    ; 018a0: v_cmp_eq_u32_e64 s6, v16, v17
    dd 0x8b040604    ; 018a8: s_and_b32 s4, s4, s6
    dd 0xbf88ff83    ; 018ac: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd5010011, 0x00110280    ; 018b0: v_cndmask_b32_e64 v17, 0, 1, s4
    dd 0xbf8704b1    ; 018b8: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xd44d0004, 0x02022280    ; 018bc: v_cmp_ne_u32_e64 s4, 0, v17
    dd 0xbf068004    ; 018c4: s_cmp_eq_u32 s4, 0
    dd 0xbe840804    ; 018c8: s_ctz_i32_b32 s4, s4
    dd 0x98080407    ; 018cc: s_cselect_b32 s8, s7, s4
    dd 0x2c223318    ; 018d0: v_max_num_f32_e32 v17, v24, v25
    dd 0xd5010009, 0x000e1306    ; 018d4: v_cndmask_b32_e64 v9, v6, v9, s3
    dd 0xbf870193    ; 018dc: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd7600013, 0x02001110    ; 018e0: v_readlane_b32 s19, v16, s8
    dd 0xd4120007, 0x02022315    ; 018e8: v_cmp_eq_f32_e64 s7, v21, v17
    dd 0xbf870003    ; 018f0: s_delay_alu instid0(VALU_DEP_3)
    dd 0x02101109    ; 018f4: v_cndmask_b32_e32 v8, v9, v8, vcc_lo
    dd 0xd4120006, 0x0202230d    ; 018f8: v_cmp_eq_f32_e64 s6, v13, v17
    dd 0xd4120004, 0x0202230c    ; 01900: v_cmp_eq_f32_e64 s4, v12, v17
    dd 0xd4120003, 0x0202230b    ; 01908: v_cmp_eq_f32_e64 s3, v11, v17
    dd 0x7c242314    ; 01910: v_cmp_eq_f32_e32 vcc_lo, v20, v17
    dd 0xd5010007, 0x00160f08    ; 01914: v_cndmask_b32_e64 v7, v8, v7, s5
    dd 0xd5010008, 0x00190680    ; 0191c: v_cndmask_b32_e64 v8, 0, 3, s6
    dd 0xbe850807    ; 01924: s_ctz_i32_b32 s5, s7
    dd 0xbf078007    ; 01928: s_cmp_lg_u32 s7, 0
    dd 0xbf870112    ; 0192c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010006, 0x000a0d07    ; 01930: v_cndmask_b32_e64 v6, v7, v6, s2
    dd 0xd5010007, 0x00110508    ; 01938: v_cndmask_b32_e64 v7, v8, 2, s4
    dd 0x98148005    ; 01940: s_cselect_b32 s20, s5, 0
    dd 0x8102c107    ; 01944: s_add_co_i32 s2, s7, -1
    dd 0xbf870112    ; 01948: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd7600012, 0x02001106    ; 0194c: v_readlane_b32 s18, v6, s8
    dd 0xd5010006, 0x000d0307    ; 01954: v_cndmask_b32_e64 v6, v7, 1, s3
    dd 0x8b020207    ; 0195c: s_and_b32 s2, s7, s2
    dd 0xbf870091    ; 01960: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010006, 0x01a90106    ; 01964: v_cndmask_b32_e64 v6, v6, 0, vcc_lo
    dd 0x380c2706    ; 0196c: v_or_b32_e32 v6, v6, v19
    dd 0xbfa10025    ; 01970: s_cbranch_scc0 37
    dd 0xbf870091    ; 01974: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010007, 0x001e0cff, 0x7fffffff    ; 01978: v_cndmask_b32_e64 v7, 0x7fffffff, v6, s7
    dd 0x7e1002fa, 0xff016107    ; 01984: v_mov_b32_dpp v8, v7 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0198c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x220e1107    ; 01990: v_min_i32_e32 v7, v7, v8
    dd 0x7e1002fa, 0xff016207    ; 01994: v_mov_b32_dpp v8, v7 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0199c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x220e1107    ; 019a0: v_min_i32_e32 v7, v7, v8
    dd 0x7e1002fa, 0xff016407    ; 019a4: v_mov_b32_dpp v8, v7 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 019ac: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x220e1107    ; 019b0: v_min_i32_e32 v7, v7, v8
    dd 0x7e1002fa, 0xff016807    ; 019b4: v_mov_b32_dpp v8, v7 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf8700d1    ; 019bc: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_4) | instid1(VALU_DEP_1)
    dd 0x220e1107    ; 019c0: v_min_i32_e32 v7, v7, v8
    dd 0xbf880f9f    ; 019c4: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x0800070a    ; 019c8: ds_bpermute_b32 v8, v10, v7
    dd 0xbfc60000    ; 019d0: s_wait_dscnt 0x0
    dd 0x220e1107    ; 019d4: v_min_i32_e32 v7, v7, v8
    dd 0xd44a0002, 0x02020f06    ; 019d8: v_cmp_eq_u32_e64 s2, v6, v7
    dd 0x8b020207    ; 019e0: s_and_b32 s2, s7, s2
    dd 0xbf88ff83    ; 019e4: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd5010007, 0x00090280    ; 019e8: v_cndmask_b32_e64 v7, 0, 1, s2
    dd 0xbf8704b1    ; 019f0: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xd44d0002, 0x02020e80    ; 019f4: v_cmp_ne_u32_e64 s2, 0, v7
    dd 0xbf068002    ; 019fc: s_cmp_eq_u32 s2, 0
    dd 0xbe820802    ; 01a00: s_ctz_i32_b32 s2, s2
    dd 0x98140205    ; 01a04: s_cselect_b32 s20, s5, s2
    dd 0xd44a0005, 0x02020280    ; 01a08: v_cmp_eq_u32_e64 s5, 0, v1
    dd 0xd44a0007, 0x02020281    ; 01a10: v_cmp_eq_u32_e64 s7, 1, v1
    dd 0xd44a0008, 0x02020282    ; 01a18: v_cmp_eq_u32_e64 s8, 2, v1
    dd 0xd5010005, 0x001a0b02    ; 01a20: v_cndmask_b32_e64 v5, v2, v5, s6
    dd 0xd7600006, 0x02002906    ; 01a28: v_readlane_b32 s6, v6, s20
    dd 0xd44c0002, 0x02020283    ; 01a30: v_cmp_gt_u32_e64 s2, 3, v1
    dd 0xd5010006, 0x00141680    ; 01a38: v_cndmask_b32_e64 v6, 0, s11, s5
    dd 0xd5010007, 0x00141480    ; 01a40: v_cndmask_b32_e64 v7, 0, s10, s5
    dd 0xd5010008, 0x00141a80    ; 01a48: v_cndmask_b32_e64 v8, 0, s13, s5
    dd 0xd5010009, 0x00141880    ; 01a50: v_cndmask_b32_e64 v9, 0, s12, s5
    dd 0xd5010004, 0x00120905    ; 01a58: v_cndmask_b32_e64 v4, v5, v4, s4
    dd 0xd5010005, 0x001c1f06    ; 01a60: v_cndmask_b32_e64 v5, v6, s15, s7
    dd 0xd5010006, 0x001c1d07    ; 01a68: v_cndmask_b32_e64 v6, v7, s14, s7
    dd 0xd5010007, 0x001c2308    ; 01a70: v_cndmask_b32_e64 v7, v8, s17, s7
    dd 0xd5010008, 0x001c2109    ; 01a78: v_cndmask_b32_e64 v8, v9, s16, s7
    dd 0xd5010003, 0x000e0704    ; 01a80: v_cndmask_b32_e64 v3, v4, v3, s3
    dd 0xaa848338    ; 01a88: s_mul_u64 s[4:5], s[56:57], 3
    dd 0xbf88ff83    ; 01a8c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd501000a, 0x00202506    ; 01a90: v_cndmask_b32_e64 v10, v6, s18, s8
    dd 0xd501001d, 0x00200d07    ; 01a98: v_cndmask_b32_e64 v29, v7, s6, s8
    dd 0xd5010009, 0x00202708    ; 01aa0: v_cndmask_b32_e64 v9, v8, s19, s8
    dd 0x02040503    ; 01aa8: v_cndmask_b32_e32 v2, v3, v2, vcc_lo
    dd 0xbf870091    ; 01aac: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd7600006, 0x02002902    ; 01ab0: v_readlane_b32 s6, v2, s20
    dd 0xd5010008, 0x00200d05    ; 01ab8: v_cndmask_b32_e64 v8, v5, s6, s8
    dd 0xbe872002    ; 01ac0: s_and_saveexec_b32 s7, s2
    dd 0xbfa5020f    ; 01ac4: s_cbranch_execz 527
    dd 0xd60b0002, 0x04050712    ; 01ac8: v_mad_u32_u24 v2, v18, 3, v1
    dd 0x7e060280    ; 01ad0: v_mov_b32_e32 v3, 0
    dd 0xa008800a    ; 01ad4: s_add_f32 s8, s10, 0
    dd 0x8b031a7e    ; 01ad8: s_and_b32 s3, exec_lo, s26
    dd 0xbf870112    ; 01adc: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x30160482    ; 01ae0: v_lshlrev_b32_e32 v11, 2, v2
    dd 0x50080404    ; 01ae4: v_add_nc_u64_e32 v[4:5], s[4:5], v[2:3]
    dd 0xa0080e08    ; 01ae8: s_add_f32 s8, s8, s14
    dd 0xbf881f9f    ; 01aec: s_wait_alu depctr_va_vdst(1)
    dd 0xd8341200, 0x0000090b    ; 01af0: ds_store_b32 v11, v9 offset:4608
    dd 0xa0081208    ; 01af8: s_add_f32 s8, s8, s18
    dd 0x3e080882    ; 01afc: v_lshlrev_b64_e32 v[4:5], 2, v[4:5]
    dd 0xbf87009a    ; 01b00: s_delay_alu instid0(SALU_CYCLE_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xa008ff08, 0x1e3ce508    ; 01b04: s_add_f32 s8, s8, 0x1e3ce508
    dd 0x500c082e    ; 01b0c: v_add_nc_u64_e32 v[6:7], s[46:47], v[4:5]
    dd 0x50080830    ; 01b10: v_add_nc_u64_e32 v[4:5], s[48:49], v[4:5]
    dd 0xbf870129    ; 01b14: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xd6fc7c03, 0x04281008    ; 01b18: v_div_scale_f32 v3, null, s8, s8, v10
    dd 0xd6fc6a0c, 0x0428110a    ; 01b20: v_div_scale_f32 v12, vcc_lo, v10, s8, v10
    dd 0x7e1a5503    ; 01b28: v_rcp_f32_e32 v13, v3
    dd 0x7e000000    ; 01b2c: v_nop
    dd 0xbf870095    ; 01b30: s_delay_alu instid0(TRANS32_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6130010, 0x23ca1b03    ; 01b34: v_fma_f32 v16, -v3, v13, 1.0
    dd 0x561a1b10    ; 01b3c: v_fmac_f32_e32 v13, v16, v13
    dd 0xbf870091    ; 01b40: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x10201b0c    ; 01b44: v_mul_f32_e32 v16, v12, v13
    dd 0xd6130011, 0x24322103    ; 01b48: v_fma_f32 v17, -v3, v16, v12
    dd 0xbf870091    ; 01b50: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x56201b11    ; 01b54: v_fmac_f32_e32 v16, v17, v13
    dd 0xd6130003, 0x24322103    ; 01b58: v_fma_f32 v3, -v3, v16, v12
    dd 0xbf870091    ; 01b60: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6370003, 0x04421b03    ; 01b64: v_div_fmas_f32 v3, v3, v13, v16
    dd 0xd6270003, 0x04281103    ; 01b6c: v_div_fixup_f32 v3, v3, s8, v10
    dd 0xbf870001    ; 01b74: s_delay_alu instid0(VALU_DEP_1)
    dd 0x1006063f    ; 01b78: v_mul_f32_e32 v3, s63, v3
    dd 0xbeea0003    ; 01b7c: s_mov_b32 vcc_lo, s3
    dd 0xbfa301c8    ; 01b80: s_cbranch_vccz 456
    dd 0xbf880f9f    ; 01b84: s_wait_alu depctr_va_vdst(0)
    dd 0xee06807c, 0x04880000, 0x00000006    ; 01b88: global_store_b32 v[6:7], v9, off scope:SCOPE_DEV
    dd 0xbfc50000    ; 01b94: s_wait_xcnt 0x0
    dd 0xee06807c, 0x01880000, 0x00000004    ; 01b98: global_store_b32 v[4:5], v3, off scope:SCOPE_DEV
    dd 0xbfa001cb    ; 01ba4: s_branch 459
    dd 0xbe81007e    ; 01ba8: s_mov_b32 s1, exec_lo
    dd 0x7d9800ff, 0x00000120    ; 01bac: v_cmpx_gt_u32_e32 0x120, v0
    dd 0xbfa5000e    ; 01bb4: s_cbranch_execz 14
    dd 0xcf448084, 0x00000080, 0x02000006    ; 01bb8: v_dual_lshlrev_b32 v6, 4, v0 :: v_dual_mov_b32 v2, 0
    dd 0x7c9800a0    ; 01bc4: v_cmp_gt_u32_e32 vcc_lo, 32, v0
    dd 0xbf870002    ; 01bc8: s_delay_alu instid0(VALU_DEP_2)
    dd 0xca100102, 0x03040102    ; 01bcc: v_dual_mov_b32 v3, v2 :: v_dual_mov_b32 v4, v2
    dd 0x7e0a0302    ; 01bd4: v_mov_b32_e32 v5, v2
    dd 0xbf880f9f    ; 01bd8: s_wait_alu depctr_va_vdst(0)
    dd 0xdb7c0000, 0x00000206    ; 01bdc: ds_store_b128 v6, v[2:5]
    dd 0x8b7e6a7e    ; 01be4: s_and_b32 exec_lo, exec_lo, vcc_lo
    dd 0xdb7c1000, 0x00000206    ; 01be8: ds_store_b128 v6, v[2:5] offset:4096
    dd 0x8c7e017e    ; 01bf0: s_or_b32 exec_lo, exec_lo, s1
    dd 0xbfc60000    ; 01bf4: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 01bf8: s_barrier_signal -1
    dd 0xbf94ffff    ; 01bfc: s_barrier_wait 0xffff
    dd 0xbe92007e    ; 01c00: s_mov_b32 s18, exec_lo
    dd 0x7d880043    ; 01c04: v_cmpx_gt_i32_e32 s67, v0
    dd 0xbfa501a4    ; 01c08: s_cbranch_execz 420
    dd 0xbf88ff83    ; 01c0c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xca200080, 0x0f020038    ; 01c10: v_dual_mov_b32 v15, 0 :: v_dual_add_nc_u32 v2, s56, v0
    dd 0x7e240280    ; 01c18: v_mov_b32_e32 v18, 0
    dd 0xbe950080    ; 01c1c: s_mov_b32 s21, 0
    dd 0xbf870002    ; 01c20: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd6fa0010, 0x02003b02    ; 01c24: v_mad_nc_u64_u32 v[16:17], v2, s29, 0
    dd 0xbe940015    ; 01c2c: s_mov_b32 s20, s21
    dd 0xbe960015    ; 01c30: s_mov_b32 s22, s21
    dd 0xbe970015    ; 01c34: s_mov_b32 s23, s21
    dd 0xbe980015    ; 01c38: s_mov_b32 s24, s21
    dd 0xbe990015    ; 01c3c: s_mov_b32 s25, s21
    dd 0x3410049f    ; 01c40: v_ashrrev_i32_e32 v8, 31, v2
    dd 0x7e043a14    ; 01c44: v_mov_b64_e32 v[2:3], s[20:21]
    dd 0x7e083a16    ; 01c48: v_mov_b64_e32 v[4:5], s[22:23]
    dd 0x7e0c3a18    ; 01c4c: v_mov_b64_e32 v[6:7], s[24:25]
    dd 0xbf870114    ; 01c50: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd6350011, 0x04443b08    ; 01c54: v_mad_u32 v17, v8, s29, v17
    dd 0x7e183b06    ; 01c5c: v_mov_b64_e32 v[12:13], v[6:7]
    dd 0xbf870224    ; 01c60: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0x7e143b04    ; 01c64: v_mov_b64_e32 v[10:11], v[4:5]
    dd 0x7e103b02    ; 01c68: v_mov_b64_e32 v[8:9], v[2:3]
    dd 0xd6520010, 0x00a90510    ; 01c6c: v_lshl_add_u64 v[16:17], v[16:17], 2, s[42:43]
    dd 0xbfa0002a    ; 01c74: s_branch 42
    dd 0x8c7e167e    ; 01c78: s_or_b32 exec_lo, exec_lo, s22
    dd 0xd5010015, 0x01a90280    ; 01c7c: v_cndmask_b32_e64 v21, 0, 1, vcc_lo
    dd 0x7c942885    ; 01c84: v_cmp_eq_u32_e32 vcc_lo, 5, v20
    dd 0xd44a0001, 0x02022884    ; 01c88: v_cmp_eq_u32_e64 s1, 4, v20
    dd 0xd44a0002, 0x02022883    ; 01c90: v_cmp_eq_u32_e64 s2, 3, v20
    dd 0xd44a0003, 0x02022882    ; 01c98: v_cmp_eq_u32_e64 s3, 2, v20
    dd 0xd44a0004, 0x02022881    ; 01ca0: v_cmp_eq_u32_e64 s4, 1, v20
    dd 0xd44a0005, 0x02022880    ; 01ca8: v_cmp_eq_u32_e64 s5, 0, v20
    dd 0xca60270d, 0x0d142b12    ; 01cb0: v_dual_cndmask_b32 v13, v13, v19 :: v_dual_add_nc_u32 v20, v18, v21
    dd 0xcf24910c, 0x0113010b, 0x0b02130c    ; 01cb8: v_dual_cndmask_b32 v12, v12, v19, s1 :: v_dual_cndmask_b32 v11, v11, v19, s2
    dd 0xbf870214    ; 01cc4: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xcf24910a, 0x03130109, 0x0904130a    ; 01cc8: v_dual_cndmask_b32 v10, v10, v19, s3 :: v_dual_cndmask_b32 v9, v9, v19, s4
    dd 0xd5010008, 0x00162708    ; 01cd4: v_cndmask_b32_e64 v8, v8, v19, s5
    dd 0xd5010007, 0x01a82907    ; 01cdc: v_cndmask_b32_e64 v7, v7, s20, vcc_lo
    dd 0xd5010006, 0x00042906    ; 01ce4: v_cndmask_b32_e64 v6, v6, s20, s1
    dd 0xd5010005, 0x00082905    ; 01cec: v_cndmask_b32_e64 v5, v5, s20, s2
    dd 0xd5010004, 0x000c2904    ; 01cf4: v_cndmask_b32_e64 v4, v4, s20, s3
    dd 0xd5010003, 0x00102903    ; 01cfc: v_cndmask_b32_e64 v3, v3, s20, s4
    dd 0xd5010002, 0x00142902    ; 01d04: v_cndmask_b32_e64 v2, v2, s20, s5
    dd 0x8c7e137e    ; 01d0c: s_or_b32 exec_lo, exec_lo, s19
    dd 0x81148114    ; 01d10: s_add_co_i32 s20, s20, 1
    dd 0x7e240314    ; 01d14: v_mov_b32_e32 v18, v20
    dd 0xbf071d14    ; 01d18: s_cmp_lg_u32 s20, s29
    dd 0xbfa100bc    ; 01d1c: s_cbranch_scc0 188
    dd 0xbf870001    ; 01d20: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7c9a241e    ; 01d24: v_cmp_ne_u32_e32 vcc_lo, s30, v18
    dd 0x4a2624c1    ; 01d28: v_add_nc_u32_e32 v19, -1, v18
    dd 0x84828214    ; 01d2c: s_lshl_b64 s[2:3], s[20:21], 2
    dd 0x7e28021e    ; 01d30: v_mov_b32_e32 v20, s30
    dd 0xbf88ff83    ; 01d34: s_wait_alu depctr_vm_vsrc(0)
    dd 0x502c2002    ; 01d38: v_add_nc_u64_e32 v[22:23], s[2:3], v[16:17]
    dd 0xa9820228    ; 01d3c: s_add_nc_u64 s[2:3], s[40:41], s[2:3]
    dd 0xd44a0001, 0x02022681    ; 01d40: v_cmp_eq_u32_e64 s1, 1, v19
    dd 0xbf887f9f    ; 01d48: s_wait_alu depctr_va_vdst(7)
    dd 0xee050002, 0x00000015, 0x0000000f    ; 01d4c: global_load_b32 v21, v15, s[2:3]
    dd 0xbfc50000    ; 01d58: s_wait_xcnt 0x0
    dd 0xd44a0002, 0x02022682    ; 01d5c: v_cmp_eq_u32_e64 s2, 2, v19
    dd 0xd44a0003, 0x02022683    ; 01d64: v_cmp_eq_u32_e64 s3, 3, v19
    dd 0xbf883f9f    ; 01d6c: s_wait_alu depctr_va_vdst(3)
    dd 0xee05007c, 0x00000016, 0x00000016    ; 01d70: global_load_b32 v22, v[22:23], off
    dd 0xd44a0004, 0x02022684    ; 01d7c: v_cmp_eq_u32_e64 s4, 4, v19
    dd 0xd44a0005, 0x02022685    ; 01d84: v_cmp_eq_u32_e64 s5, 5, v19
    dd 0xd5010013, 0x00061308    ; 01d8c: v_cndmask_b32_e64 v19, v8, v9, s1
    dd 0xbf870091    ; 01d94: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010013, 0x000a1513    ; 01d98: v_cndmask_b32_e64 v19, v19, v10, s2
    dd 0xd5010013, 0x000e1713    ; 01da0: v_cndmask_b32_e64 v19, v19, v11, s3
    dd 0xbf870091    ; 01da8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010013, 0x00121913    ; 01dac: v_cndmask_b32_e64 v19, v19, v12, s4
    dd 0xd5010018, 0x00161b13    ; 01db4: v_cndmask_b32_e64 v24, v19, v13, s5
    dd 0xbfc00000    ; 01dbc: s_wait_loadcnt 0x0
    dd 0x06262b16    ; 01dc0: v_add_f32_e32 v19, v22, v21
    dd 0xbf8704a1    ; 01dc4: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xd4140001, 0x02023113    ; 01dc8: v_cmp_gt_f32_e64 s1, v19, v24
    dd 0x8c01016a    ; 01dd0: s_or_b32 s1, vcc_lo, s1
    dd 0xbe932001    ; 01dd4: s_and_saveexec_b32 s19, s1
    dd 0xbfa5ffcc    ; 01dd8: s_cbranch_execz 65484
    dd 0x7c88241e    ; 01ddc: v_cmp_gt_i32_e32 vcc_lo, s30, v18
    dd 0xd4430001, 0x0202241e    ; 01de0: v_cmp_le_i32_e64 s1, s30, v18
    dd 0xbf870091    ; 01de8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5227c14, 0x00062480    ; 01dec: v_subrev_co_ci_u32_e64 v20, null, 0, v18, s1
    dd 0xd4410001, 0x02022880    ; 01df4: v_cmp_lt_i32_e64 s1, 0, v20
    dd 0x4a2a28c1    ; 01dfc: v_add_nc_u32_e32 v21, -1, v20
    dd 0xbf870001    ; 01e00: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd44a0002, 0x02022a81    ; 01e04: v_cmp_eq_u32_e64 s2, 1, v21
    dd 0xd44a0003, 0x02022a82    ; 01e0c: v_cmp_eq_u32_e64 s3, 2, v21
    dd 0xd44a0004, 0x02022a83    ; 01e14: v_cmp_eq_u32_e64 s4, 3, v21
    dd 0xd44a0005, 0x02022a84    ; 01e1c: v_cmp_eq_u32_e64 s5, 4, v21
    dd 0xd44a0006, 0x02022a85    ; 01e24: v_cmp_eq_u32_e64 s6, 5, v21
    dd 0xd5010015, 0x000a1308    ; 01e2c: v_cndmask_b32_e64 v21, v8, v9, s2
    dd 0xbf870091    ; 01e34: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010015, 0x000e1515    ; 01e38: v_cndmask_b32_e64 v21, v21, v10, s3
    dd 0xd5010015, 0x00121715    ; 01e40: v_cndmask_b32_e64 v21, v21, v11, s4
    dd 0xbf870091    ; 01e48: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010015, 0x00161915    ; 01e4c: v_cndmask_b32_e64 v21, v21, v12, s5
    dd 0xd5010015, 0x001a1b15    ; 01e54: v_cndmask_b32_e64 v21, v21, v13, s6
    dd 0xbf8704a1    ; 01e5c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xd4140002, 0x02022b13    ; 01e60: v_cmp_gt_f32_e64 s2, v19, v21
    dd 0x8b010201    ; 01e68: s_and_b32 s1, s1, s2
    dd 0xbe962001    ; 01e6c: s_and_saveexec_b32 s22, s1
    dd 0xbfa5ff81    ; 01e70: s_cbranch_execz 65409
    dd 0xbe970080    ; 01e74: s_mov_b32 s23, 0
    dd 0x7e2a0314    ; 01e78: v_mov_b32_e32 v21, v20
    dd 0xbf870001    ; 01e7c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4a282ac1    ; 01e80: v_add_nc_u32_e32 v20, -1, v21
    dd 0xd44a0001, 0x02022a85    ; 01e84: v_cmp_eq_u32_e64 s1, 5, v21
    dd 0xd44a0002, 0x02022a84    ; 01e8c: v_cmp_eq_u32_e64 s2, 4, v21
    dd 0xd44a0003, 0x02022a83    ; 01e94: v_cmp_eq_u32_e64 s3, 3, v21
    dd 0xd44a0004, 0x02022a82    ; 01e9c: v_cmp_eq_u32_e64 s4, 2, v21
    dd 0xd44a0005, 0x02022a81    ; 01ea4: v_cmp_eq_u32_e64 s5, 1, v21
    dd 0xd44a0006, 0x02022a80    ; 01eac: v_cmp_eq_u32_e64 s6, 0, v21
    dd 0xd44c0007, 0x02022a82    ; 01eb4: v_cmp_gt_u32_e64 s7, 2, v21
    dd 0x4a2a2ac2    ; 01ebc: v_add_nc_u32_e32 v21, -2, v21
    dd 0xd44a0008, 0x02022881    ; 01ec0: v_cmp_eq_u32_e64 s8, 1, v20
    dd 0xd44a0009, 0x02022882    ; 01ec8: v_cmp_eq_u32_e64 s9, 2, v20
    dd 0xd44a000a, 0x02022883    ; 01ed0: v_cmp_eq_u32_e64 s10, 3, v20
    dd 0xd44a000b, 0x02022884    ; 01ed8: v_cmp_eq_u32_e64 s11, 4, v20
    dd 0xd44a000c, 0x02022885    ; 01ee0: v_cmp_eq_u32_e64 s12, 5, v20
    dd 0xd44a000d, 0x02022a81    ; 01ee8: v_cmp_eq_u32_e64 s13, 1, v21
    dd 0xd44a000e, 0x02022a82    ; 01ef0: v_cmp_eq_u32_e64 s14, 2, v21
    dd 0xd44a000f, 0x02022a83    ; 01ef8: v_cmp_eq_u32_e64 s15, 3, v21
    dd 0xd44a0010, 0x02022a84    ; 01f00: v_cmp_eq_u32_e64 s16, 4, v21
    dd 0xd44a0011, 0x02022a85    ; 01f08: v_cmp_eq_u32_e64 s17, 5, v21
    dd 0xbf88ff83    ; 01f10: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf249108, 0x08090102, 0x16080315    ; 01f14: v_dual_cndmask_b32 v21, v8, v9, s8 :: v_dual_cndmask_b32 v22, v2, v3, s8
    dd 0xbf870091    ; 01f20: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf249115, 0x090a0116, 0x16090415    ; 01f24: v_dual_cndmask_b32 v21, v21, v10, s9 :: v_dual_cndmask_b32 v22, v22, v4, s9
    dd 0xcf249115, 0x0a0b0116, 0x160a0515    ; 01f30: v_dual_cndmask_b32 v21, v21, v11, s10 :: v_dual_cndmask_b32 v22, v22, v5, s10
    dd 0xbf870091    ; 01f3c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf249115, 0x0b0c0116, 0x160b0615    ; 01f40: v_dual_cndmask_b32 v21, v21, v12, s11 :: v_dual_cndmask_b32 v22, v22, v6, s11
    dd 0xcf249115, 0x0c0d0116, 0x160c0715    ; 01f4c: v_dual_cndmask_b32 v21, v21, v13, s12 :: v_dual_cndmask_b32 v22, v22, v7, s12
    dd 0xbf870231    ; 01f58: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_4)
    dd 0xcf24910d, 0x0115010c, 0x0c02150d    ; 01f5c: v_dual_cndmask_b32 v13, v13, v21, s1 :: v_dual_cndmask_b32 v12, v12, v21, s2
    dd 0xcf24910b, 0x0315010a, 0x0a04150b    ; 01f68: v_dual_cndmask_b32 v11, v11, v21, s3 :: v_dual_cndmask_b32 v10, v10, v21, s4
    dd 0xcf249109, 0x05150108, 0x08061509    ; 01f74: v_dual_cndmask_b32 v9, v9, v21, s5 :: v_dual_cndmask_b32 v8, v8, v21, s6
    dd 0xcf249107, 0x01160106, 0x06021607    ; 01f80: v_dual_cndmask_b32 v7, v7, v22, s1 :: v_dual_cndmask_b32 v6, v6, v22, s2
    dd 0xcf249105, 0x03160104, 0x04041605    ; 01f8c: v_dual_cndmask_b32 v5, v5, v22, s3 :: v_dual_cndmask_b32 v4, v4, v22, s4
    dd 0xcf249103, 0x05160102, 0x02061603    ; 01f98: v_dual_cndmask_b32 v3, v3, v22, s5 :: v_dual_cndmask_b32 v2, v2, v22, s6
    dd 0xbf870094    ; 01fa4: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010015, 0x00361308    ; 01fa8: v_cndmask_b32_e64 v21, v8, v9, s13
    dd 0xd5010015, 0x003a1515    ; 01fb0: v_cndmask_b32_e64 v21, v21, v10, s14
    dd 0xbf870091    ; 01fb8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010015, 0x003e1715    ; 01fbc: v_cndmask_b32_e64 v21, v21, v11, s15
    dd 0xd5010015, 0x00421915    ; 01fc4: v_cndmask_b32_e64 v21, v21, v12, s16
    dd 0xbf870091    ; 01fcc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010015, 0x00461b15    ; 01fd0: v_cndmask_b32_e64 v21, v21, v13, s17
    dd 0xd41b0001, 0x02022b13    ; 01fd8: v_cmp_ngt_f32_e64 s1, v19, v21
    dd 0x8c010107    ; 01fe0: s_or_b32 s1, s7, s1
    dd 0xbf870499    ; 01fe4: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8b01017e    ; 01fe8: s_and_b32 s1, exec_lo, s1
    dd 0x8c171701    ; 01fec: s_or_b32 s23, s1, s23
    dd 0xbf870009    ; 01ff0: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x917e177e    ; 01ff4: s_and_not1_b32 exec_lo, exec_lo, s23
    dd 0xbfa6ff9f    ; 01ff8: s_cbranch_execnz 65439
    dd 0x8c7e177e    ; 01ffc: s_or_b32 exec_lo, exec_lo, s23
    dd 0xbfa0ff1d    ; 02000: s_branch 65309
    dd 0xbe8100c1    ; 02004: s_mov_b32 s1, -1
    dd 0xbe980080    ; 02008: s_mov_b32 s24, 0
    dd 0xbfa00110    ; 0200c: s_branch 272
    dd 0x7e120280    ; 02010: v_mov_b32_e32 v9, 0
    dd 0xbe820080    ; 02014: s_mov_b32 s2, 0
    dd 0xbf870009    ; 02018: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbf068102    ; 0201c: s_cmp_eq_u32 s2, 1
    dd 0x986a80c1    ; 02020: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf068202    ; 02024: s_cmp_eq_u32 s2, 2
    dd 0x02100702    ; 02028: v_cndmask_b32_e32 v8, v2, v3, vcc_lo
    dd 0x986a80c1    ; 0202c: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf068302    ; 02030: s_cmp_eq_u32 s2, 3
    dd 0x980180c1    ; 02034: s_cselect_b32 s1, -1, 0
    dd 0xbf8700c1    ; 02038: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_1)
    dd 0x02100908    ; 0203c: v_cndmask_b32_e32 v8, v8, v4, vcc_lo
    dd 0xbf068402    ; 02040: s_cmp_eq_u32 s2, 4
    dd 0x986a80c1    ; 02044: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf068502    ; 02048: s_cmp_eq_u32 s2, 5
    dd 0xd5010008, 0x00060b08    ; 0204c: v_cndmask_b32_e64 v8, v8, v5, s1
    dd 0x980180c1    ; 02054: s_cselect_b32 s1, -1, 0
    dd 0x81028102    ; 02058: s_add_co_i32 s2, s2, 1
    dd 0xbf870099    ; 0205c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xbf06021e    ; 02060: s_cmp_eq_u32 s30, s2
    dd 0x02100d08    ; 02064: v_cndmask_b32_e32 v8, v8, v6, vcc_lo
    dd 0xbf88ff83    ; 02068: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870091    ; 0206c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501000a, 0x00060f08    ; 02070: v_cndmask_b32_e64 v10, v8, v7, s1
    dd 0x3416149f    ; 02078: v_ashrrev_i32_e32 v11, 31, v10
    dd 0xbf870001    ; 0207c: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd652000a, 0x0441050a    ; 02080: v_lshl_add_u64 v[10:11], v[10:11], 2, v[16:17]
    dd 0xbf880f9f    ; 02088: s_wait_alu depctr_va_vdst(0)
    dd 0xee05007c, 0x00000008, 0x0000000a    ; 0208c: global_load_b32 v8, v[10:11], off
    dd 0xbfc00000    ; 02098: s_wait_loadcnt 0x0
    dd 0x06121109    ; 0209c: v_add_f32_e32 v9, v9, v8
    dd 0xbfa1ffdd    ; 020a0: s_cbranch_scc0 65501
    dd 0xd72c0008, 0x02003d00    ; 020a4: v_mul_lo_u32 v8, v0, s30
    dd 0xbf06811e    ; 020ac: s_cmp_eq_u32 s30, 1
    dd 0xbf88ff8b    ; 020b0: s_wait_alu depctr_vm_vsrc(2)
    dd 0x061e12ff, 0x1e3ce508    ; 020b4: v_add_f32_e32 v15, 0x1e3ce508, v9
    dd 0xbe850080    ; 020bc: s_mov_b32 s5, 0
    dd 0x7e120280    ; 020c0: v_mov_b32_e32 v9, 0
    dd 0x980180c1    ; 020c4: s_cselect_b32 s1, -1, 0
    dd 0xbe84001e    ; 020c8: s_mov_b32 s4, s30
    dd 0x30281082    ; 020cc: v_lshlrev_b32_e32 v20, 2, v8
    dd 0xbf88ff83    ; 020d0: s_wait_alu depctr_vm_vsrc(0)
    dd 0x3e141082    ; 020d4: v_lshlrev_b64_e32 v[10:11], 2, v[8:9]
    dd 0xaa820438    ; 020d8: s_mul_u64 s[2:3], s[56:57], s[4:5]
    dd 0xbf870481    ; 020dc: s_delay_alu instid0(VALU_DEP_1) | instid1(SALU_CYCLE_1)
    dd 0xd652000c, 0x04290402    ; 020e0: v_lshl_add_u64 v[12:13], s[2:3], 2, v[10:11]
    dd 0xbf870001    ; 020e8: s_delay_alu instid0(VALU_DEP_1)
    dd 0x5014182e    ; 020ec: v_add_nc_u64_e32 v[10:11], s[46:47], v[12:13]
    dd 0x50181830    ; 020f0: v_add_nc_u64_e32 v[12:13], s[48:49], v[12:13]
    dd 0xbfa0001d    ; 020f4: s_branch 29
    dd 0xee06807c, 0x09080000, 0x0000000a    ; 020f8: global_store_b32 v[10:11], v18, off scope:SCOPE_DEV
    dd 0xbfc50000    ; 02104: s_wait_xcnt 0x0
    dd 0xbf880f9f    ; 02108: s_wait_alu depctr_va_vdst(0)
    dd 0xee06807c, 0x04880000, 0x0000000c    ; 0210c: global_store_b32 v[12:13], v9, off scope:SCOPE_DEV
    dd 0xbf88ff83    ; 02118: s_wait_alu depctr_vm_vsrc(0)
    dd 0x50141484    ; 0211c: v_add_nc_u64_e32 v[10:11], 4, v[10:11]
    dd 0xbfc50000    ; 02120: s_wait_xcnt 0x0
    dd 0x50181884    ; 02124: v_add_nc_u64_e32 v[12:13], 4, v[12:13]
    dd 0x4a121005    ; 02128: v_add_nc_u32_e32 v9, s5, v8
    dd 0x4a282884    ; 0212c: v_add_nc_u32_e32 v20, 4, v20
    dd 0x81058105    ; 02130: s_add_co_i32 s5, s5, 1
    dd 0xbf870119    ; 02134: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xbf06051e    ; 02138: s_cmp_eq_u32 s30, s5
    dd 0x32261283    ; 0213c: v_lshrrev_b32_e32 v19, 3, v9
    dd 0xd5180009, 0x02010309    ; 02140: v_lshlrev_b32_e64 v9, v9, 1
    dd 0xbf870092    ; 02148: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x362626ff, 0x1ffffffc    ; 0214c: v_and_b32_e32 v19, 0x1ffffffc, v19
    dd 0xd6350012, 0x044d1912    ; 02154: v_mad_u32 v18, v18, 12, v19
    dd 0xbf880f9f    ; 0215c: s_wait_alu depctr_va_vdst(0)
    dd 0xd8280000, 0x00000912    ; 02160: ds_or_b32 v18, v9
    dd 0xbfa2004c    ; 02168: s_cbranch_scc1 76
    dd 0xbf068105    ; 0216c: s_cmp_eq_u32 s5, 1
    dd 0x986a80c1    ; 02170: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf068205    ; 02174: s_cmp_eq_u32 s5, 2
    dd 0xbf88ff83    ; 02178: s_wait_alu depctr_vm_vsrc(0)
    dd 0x02120702    ; 0217c: v_cndmask_b32_e32 v9, v2, v3, vcc_lo
    dd 0x986a80c1    ; 02180: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf068305    ; 02184: s_cmp_eq_u32 s5, 3
    dd 0x980280c1    ; 02188: s_cselect_b32 s2, -1, 0
    dd 0xbf8700c1    ; 0218c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_1)
    dd 0x02120909    ; 02190: v_cndmask_b32_e32 v9, v9, v4, vcc_lo
    dd 0xbf068405    ; 02194: s_cmp_eq_u32 s5, 4
    dd 0x986a80c1    ; 02198: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf068505    ; 0219c: s_cmp_eq_u32 s5, 5
    dd 0xd5010009, 0x000a0b09    ; 021a0: v_cndmask_b32_e64 v9, v9, v5, s2
    dd 0x980280c1    ; 021a8: s_cselect_b32 s2, -1, 0
    dd 0x8b031a7e    ; 021ac: s_and_b32 s3, exec_lo, s26
    dd 0xbf870091    ; 021b0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x02120d09    ; 021b4: v_cndmask_b32_e32 v9, v9, v6, vcc_lo
    dd 0xd5010012, 0x000a0f09    ; 021b8: v_cndmask_b32_e64 v18, v9, v7, s2
    dd 0xbf870001    ; 021c0: s_delay_alu instid0(VALU_DEP_1)
    dd 0x3426249f    ; 021c4: v_ashrrev_i32_e32 v19, 31, v18
    dd 0xbf881f9f    ; 021c8: s_wait_alu depctr_va_vdst(1)
    dd 0xd8341200, 0x00001214    ; 021cc: ds_store_b32 v20, v18 offset:4608
    dd 0xd6520016, 0x04410512    ; 021d4: v_lshl_add_u64 v[22:23], v[18:19], 2, v[16:17]
    dd 0xbf880f9f    ; 021dc: s_wait_alu depctr_va_vdst(0)
    dd 0xee05007c, 0x00000009, 0x00000016    ; 021e0: global_load_b32 v9, v[22:23], off
    dd 0xbfc00000    ; 021ec: s_wait_loadcnt 0x0
    dd 0xd6fc7c13, 0x04261f0f    ; 021f0: v_div_scale_f32 v19, null, v15, v15, v9
    dd 0xd6fc6a15, 0x04261f09    ; 021f8: v_div_scale_f32 v21, vcc_lo, v9, v15, v9
    dd 0xbf8702a2    ; 02200: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(TRANS32_DEP_1)
    dd 0x7e305513    ; 02204: v_rcp_f32_e32 v24, v19
    dd 0x7e000000    ; 02208: v_nop
    dd 0xd6130019, 0x23ca3113    ; 0220c: v_fma_f32 v25, -v19, v24, 1.0
    dd 0xbf870091    ; 02214: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x56303119    ; 02218: v_fmac_f32_e32 v24, v25, v24
    dd 0x10323115    ; 0221c: v_mul_f32_e32 v25, v21, v24
    dd 0xbf870091    ; 02220: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd613001a, 0x24563313    ; 02224: v_fma_f32 v26, -v19, v25, v21
    dd 0x5632311a    ; 0222c: v_fmac_f32_e32 v25, v26, v24
    dd 0xbf870091    ; 02230: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6130013, 0x24563313    ; 02234: v_fma_f32 v19, -v19, v25, v21
    dd 0xd6370013, 0x04663113    ; 0223c: v_div_fmas_f32 v19, v19, v24, v25
    dd 0xbf870091    ; 02244: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6270013, 0x04261f13    ; 02248: v_div_fixup_f32 v19, v19, v15, v9
    dd 0xd5010009, 0x00061313    ; 02250: v_cndmask_b32_e64 v9, v19, v9, s1
    dd 0xbf870001    ; 02258: s_delay_alu instid0(VALU_DEP_1)
    dd 0x1012123f    ; 0225c: v_mul_f32_e32 v9, s63, v9
    dd 0xbeea0003    ; 02260: s_mov_b32 vcc_lo, s3
    dd 0xbfa4ffa4    ; 02264: s_cbranch_vccnz 65444
    dd 0xee06807c, 0x09000000, 0x0000000a    ; 02268: global_store_b32 v[10:11], v18, off
    dd 0xbf880f9f    ; 02274: s_wait_alu depctr_va_vdst(0)
    dd 0xee06807c, 0x04800000, 0x0000000c    ; 02278: global_store_b32 v[12:13], v9, off
    dd 0x4a2628ff, 0x0000a800    ; 02284: v_add_nc_u32_e32 v19, 0xa800, v20
    dd 0xbf880f9f    ; 0228c: s_wait_alu depctr_va_vdst(0)
    dd 0xd8386000, 0x00091213    ; 02290: ds_store_2addr_b32 v19, v18, v9 offset1:96
    dd 0xbfa0ff9f    ; 02298: s_branch 65439
    dd 0x8c7e127e    ; 0229c: s_or_b32 exec_lo, exec_lo, s18
    dd 0xbfa00cb3    ; 022a0: s_branch 3251
    dd 0xbf880f9f    ; 022a4: s_wait_alu depctr_va_vdst(0)
    dd 0xee06807c, 0x04800000, 0x00000006    ; 022a8: global_store_b32 v[6:7], v9, off
    dd 0xee06807c, 0x01800000, 0x00000004    ; 022b4: global_store_b32 v[4:5], v3, off
    dd 0x4a1416ff, 0x0000a800    ; 022c0: v_add_nc_u32_e32 v10, 0xa800, v11
    dd 0xbf880f9f    ; 022c8: s_wait_alu depctr_va_vdst(0)
    dd 0xd8386000, 0x0003090a    ; 022cc: ds_store_2addr_b32 v10, v9, v3 offset1:96
    dd 0xbfc50000    ; 022d4: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 022d8: s_wait_alu depctr_vm_vsrc(0)
    dd 0x32060483    ; 022dc: v_lshrrev_b32_e32 v3, 3, v2
    dd 0xd5180002, 0x02010302    ; 022e0: v_lshlrev_b32_e64 v2, v2, 1
    dd 0xbf870092    ; 022e8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x36060684    ; 022ec: v_and_b32_e32 v3, 4, v3
    dd 0xd60b0003, 0x040d1909    ; 022f0: v_mad_u32_u24 v3, v9, 12, v3
    dd 0xbf880f9f    ; 022f8: s_wait_alu depctr_va_vdst(0)
    dd 0xd8280000, 0x00000203    ; 022fc: ds_or_b32 v3, v2
    dd 0x8c7e077e    ; 02304: s_or_b32 exec_lo, exec_lo, s7
    dd 0x8b010102    ; 02308: s_and_b32 s1, s2, s1
    dd 0xbe820080    ; 0230c: s_mov_b32 s2, 0
    dd 0xbe832001    ; 02310: s_and_saveexec_b32 s3, s1
    dd 0xbf870009    ; 02314: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8d01037e    ; 02318: s_xor_b32 s1, exec_lo, s3
    dd 0xbfa50046    ; 0231c: s_cbranch_execz 70
    dd 0xd60b001e, 0x0405070f    ; 02320: v_mad_u32_u24 v30, v15, 3, v1
    dd 0x7e3e0280    ; 02328: v_mov_b32_e32 v31, 0
    dd 0xa002800b    ; 0232c: s_add_f32 s2, s11, 0
    dd 0x8b037e1a    ; 02330: s_and_b32 s3, s26, exec_lo
    dd 0xbf870002    ; 02334: s_delay_alu instid0(VALU_DEP_2)
    dd 0x300c3c82    ; 02338: v_lshlrev_b32_e32 v6, 2, v30
    dd 0xbf88ff83    ; 0233c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x50043c04    ; 02340: v_add_nc_u64_e32 v[2:3], s[4:5], v[30:31]
    dd 0xa0020f02    ; 02344: s_add_f32 s2, s2, s15
    dd 0xbf881f9f    ; 02348: s_wait_alu depctr_va_vdst(1)
    dd 0xd8341200, 0x00001d06    ; 0234c: ds_store_b32 v6, v29 offset:4608
    dd 0xa0020602    ; 02354: s_add_f32 s2, s2, s6
    dd 0x3e040482    ; 02358: v_lshlrev_b64_e32 v[2:3], 2, v[2:3]
    dd 0xbf87009a    ; 0235c: s_delay_alu instid0(SALU_CYCLE_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xa002ff02, 0x1e3ce508    ; 02360: s_add_f32 s2, s2, 0x1e3ce508
    dd 0x5008042e    ; 02368: v_add_nc_u64_e32 v[4:5], s[46:47], v[2:3]
    dd 0x50040430    ; 0236c: v_add_nc_u64_e32 v[2:3], s[48:49], v[2:3]
    dd 0xbf870129    ; 02370: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xd6fc7c07, 0x04200402    ; 02374: v_div_scale_f32 v7, null, s2, s2, v8
    dd 0xd6fc6a09, 0x04200508    ; 0237c: v_div_scale_f32 v9, vcc_lo, v8, s2, v8
    dd 0x7e145507    ; 02384: v_rcp_f32_e32 v10, v7
    dd 0x7e000000    ; 02388: v_nop
    dd 0xbf870095    ; 0238c: s_delay_alu instid0(TRANS32_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd613000b, 0x23ca1507    ; 02390: v_fma_f32 v11, -v7, v10, 1.0
    dd 0x5614150b    ; 02398: v_fmac_f32_e32 v10, v11, v10
    dd 0xbf870091    ; 0239c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x10161509    ; 023a0: v_mul_f32_e32 v11, v9, v10
    dd 0xd613000c, 0x24261707    ; 023a4: v_fma_f32 v12, -v7, v11, v9
    dd 0xbf870091    ; 023ac: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x5616150c    ; 023b0: v_fmac_f32_e32 v11, v12, v10
    dd 0xd6130007, 0x24261707    ; 023b4: v_fma_f32 v7, -v7, v11, v9
    dd 0xbf870091    ; 023bc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6370007, 0x042e1507    ; 023c0: v_div_fmas_f32 v7, v7, v10, v11
    dd 0xd6270007, 0x04200507    ; 023c8: v_div_fixup_f32 v7, v7, s2, v8
    dd 0xbf870001    ; 023d0: s_delay_alu instid0(VALU_DEP_1)
    dd 0x100e0e3f    ; 023d4: v_mul_f32_e32 v7, s63, v7
    dd 0xbe82007e    ; 023d8: s_mov_b32 s2, exec_lo
    dd 0xbfa10009    ; 023dc: s_cbranch_scc0 9
    dd 0xbf880f9f    ; 023e0: s_wait_alu depctr_va_vdst(0)
    dd 0xee06807c, 0x0e880000, 0x00000004    ; 023e4: global_store_b32 v[4:5], v29, off scope:SCOPE_DEV
    dd 0xbfc50000    ; 023f0: s_wait_xcnt 0x0
    dd 0xee06807c, 0x03880000, 0x00000002    ; 023f4: global_store_b32 v[2:3], v7, off scope:SCOPE_DEV
    dd 0xbfa0000d    ; 02400: s_branch 13
    dd 0xbf880f9f    ; 02404: s_wait_alu depctr_va_vdst(0)
    dd 0xee06807c, 0x0e800000, 0x00000004    ; 02408: global_store_b32 v[4:5], v29, off
    dd 0xee06807c, 0x03800000, 0x00000002    ; 02414: global_store_b32 v[2:3], v7, off
    dd 0xbf88ff83    ; 02420: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a0c0cff, 0x0000a800    ; 02424: v_add_nc_u32_e32 v6, 0xa800, v6
    dd 0xbf880f9f    ; 0242c: s_wait_alu depctr_va_vdst(0)
    dd 0xd8386000, 0x00071d06    ; 02430: ds_store_2addr_b32 v6, v29, v7 offset1:96
    dd 0xbfc50000    ; 02438: s_wait_xcnt 0x0
    dd 0x8c7e017e    ; 0243c: s_or_b32 exec_lo, exec_lo, s1
    dd 0xbf870009    ; 02440: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b187e02    ; 02444: s_and_b32 s24, s2, exec_lo
    dd 0x8c7e097e    ; 02448: s_or_b32 exec_lo, exec_lo, s9
    dd 0xbe810080    ; 0244c: s_mov_b32 s1, 0
    dd 0xbf870009    ; 02450: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b6a017e    ; 02454: s_and_b32 vcc_lo, exec_lo, s1
    dd 0xbfa30c36    ; 02458: s_cbranch_vccz 3126
    dd 0xbf881f9f    ; 0245c: s_wait_alu depctr_va_vdst(1)
    dd 0xbf850002    ; 02460: s_clause 0x2
    dd 0xee05c028, 0x00010020, 0x00000001    ; 02464: global_load_b128 v[32:35], v1, s[40:41] scale_offset
    dd 0xee05c028, 0x00010028, 0x00020001    ; 02470: global_load_b128 v[40:43], v1, s[40:41] offset:512 scale_offset
    dd 0xee05c028, 0x00010024, 0x00040001    ; 0247c: global_load_b128 v[36:39], v1, s[40:41] offset:1024 scale_offset
    dd 0xbf88ff83    ; 02488: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf215080, 0x00000085, 0x3900001d    ; 0248c: v_dual_mov_b32 v29, 0 :: v_dual_lshrrev_b32 v57, 5, v0
    dd 0xbf870111    ; 02498: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x5004382a    ; 0249c: v_add_nc_u64_e32 v[2:3], s[42:43], v[28:29]
    dd 0x7c887243    ; 024a0: v_cmp_gt_i32_e32 vcc_lo, s67, v57
    dd 0xcf252080, 0x6a390088, 0x0f543904    ; 024a4: v_dual_cndmask_b32 v4, 0, v57, vcc_lo :: v_dual_bitop2_b32 v15, 8, v57 bitop3:0x54
    dd 0xbf870091    ; 024b0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd4440001, 0x02021e43    ; 024b4: v_cmp_gt_i32_e64 s1, s67, v15
    dd 0xcf409038, 0x00040080, 0x05010f04    ; 024bc: v_dual_add_nc_u32 v4, s56, v4 :: v_dual_cndmask_b32 v5, 0, v15, s1
    dd 0xbf870111    ; 024c8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd6fb001e, 0x0409ff04, 0x00000600    ; 024cc: v_mad_nc_i64_i32 v[30:31], v4, 0x600, v[2:3]
    dd 0x4a080a38    ; 024d8: v_add_nc_u32_e32 v4, s56, v5
    dd 0xbf870001    ; 024dc: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd6fb002c, 0x0409ff04, 0x00000600    ; 024e0: v_mad_nc_i64_i32 v[44:45], v4, 0x600, v[2:3]
    dd 0xbf882f9f    ; 024ec: s_wait_alu depctr_va_vdst(2)
    dd 0xbf850002    ; 024f0: s_clause 0x2
    dd 0xee05c07c, 0x00000010, 0x0000001e    ; 024f4: global_load_b128 v[16:19], v[30:31], off
    dd 0xee05c07c, 0x00000014, 0x0002001e    ; 02500: global_load_b128 v[20:23], v[30:31], off offset:512
    dd 0xee05c07c, 0x00000018, 0x0004001e    ; 0250c: global_load_b128 v[24:27], v[30:31], off offset:1024
    dd 0xbf880f9f    ; 02518: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850002    ; 0251c: s_clause 0x2
    dd 0xee05c07c, 0x00000002, 0x0000002c    ; 02520: global_load_b128 v[2:5], v[44:45], off
    dd 0xee05c07c, 0x00000006, 0x0002002c    ; 0252c: global_load_b128 v[6:9], v[44:45], off offset:512
    dd 0xee05c07c, 0x0000000a, 0x0004002c    ; 02538: global_load_b128 v[10:13], v[44:45], off offset:1024
    dd 0xbe83007e    ; 02544: s_mov_b32 s3, exec_lo
    dd 0xbfc50000    ; 02548: s_wait_xcnt 0x0
    dd 0x7d9800ff, 0x00000120    ; 0254c: v_cmpx_gt_u32_e32 0x120, v0
    dd 0xbfa50016    ; 02554: s_cbranch_execz 22
    dd 0xbf88ff83    ; 02558: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf21111d, 0x00000084, 0x2c00001c    ; 0255c: v_dual_mov_b32 v28, v29 :: v_dual_lshlrev_b32 v44, 4, v0
    dd 0x7e3c031d    ; 02568: v_mov_b32_e32 v30, v29
    dd 0xd44c0002, 0x020200a0    ; 0256c: v_cmp_gt_u32_e64 s2, 32, v0
    dd 0x7e3e031d    ; 02574: v_mov_b32_e32 v31, v29
    dd 0xbf880f9f    ; 02578: s_wait_alu depctr_va_vdst(0)
    dd 0xdb7c0000, 0x00001c2c    ; 0257c: ds_store_b128 v44, v[28:31]
    dd 0x8b7e027e    ; 02584: s_and_b32 exec_lo, exec_lo, s2
    dd 0xbfa50009    ; 02588: s_cbranch_execz 9
    dd 0xbf88ff83    ; 0258c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e380280    ; 02590: v_mov_b32_e32 v28, 0
    dd 0xbf870001    ; 02594: s_delay_alu instid0(VALU_DEP_1)
    dd 0xca10011c, 0x1d1e011c    ; 02598: v_dual_mov_b32 v29, v28 :: v_dual_mov_b32 v30, v28
    dd 0x7e3e031c    ; 025a0: v_mov_b32_e32 v31, v28
    dd 0xbf880f9f    ; 025a4: s_wait_alu depctr_va_vdst(0)
    dd 0xdb7c1000, 0x00001c2c    ; 025a8: ds_store_b128 v44, v[28:31] offset:4096
    dd 0x8c7e037e    ; 025b0: s_or_b32 exec_lo, exec_lo, s3
    dd 0xbfc10000    ; 025b4: s_wait_storecnt 0x0
    dd 0xbfc80000    ; 025b8: s_wait_loadcnt_dscnt 0x0
    dd 0xbe804ec1    ; 025bc: s_barrier_signal -1
    dd 0xbf94ffff    ; 025c0: s_barrier_wait 0xffff
    dd 0xbe99206a    ; 025c4: s_and_saveexec_b32 s25, vcc_lo
    dd 0xbfa50bd9    ; 025c8: s_cbranch_execz 3033
    dd 0x30740282    ; 025cc: v_lshlrev_b32_e32 v58, 2, v1
    dd 0xcc294034, 0x1a022d2a    ; 025d0: v_pk_add_f32 v[52:53], v[42:43], v[22:23]
    dd 0xcc294030, 0x1a022522    ; 025d8: v_pk_add_f32 v[48:49], v[34:35], v[18:19]
    dd 0xcc294036, 0x1a022928    ; 025e0: v_pk_add_f32 v[54:55], v[40:41], v[20:21]
    dd 0xcc294032, 0x1a022120    ; 025e8: v_pk_add_f32 v[50:51], v[32:33], v[16:17]
    dd 0xcc29402e, 0x1a023526    ; 025f0: v_pk_add_f32 v[46:47], v[38:39], v[26:27]
    dd 0xbf88ff83    ; 025f8: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcc29402c, 0x1a023124    ; 025fc: v_pk_add_f32 v[44:45], v[36:37], v[24:25]
    dd 0xcc29402a, 0x1a02112a    ; 02604: v_pk_add_f32 v[42:43], v[42:43], v[8:9]
    dd 0xcc29401e, 0x1a020922    ; 0260c: v_pk_add_f32 v[30:31], v[34:35], v[4:5]
    dd 0xcc294022, 0x1a020d28    ; 02614: v_pk_add_f32 v[34:35], v[40:41], v[6:7]
    dd 0xcc29401c, 0x1a020520    ; 0261c: v_pk_add_f32 v[28:29], v[32:33], v[2:3]
    dd 0xcc294026, 0x1a021926    ; 02624: v_pk_add_f32 v[38:39], v[38:39], v[12:13]
    dd 0xcc294020, 0x1a021524    ; 0262c: v_pk_add_f32 v[32:33], v[36:37], v[10:11]
    dd 0x3a4874c0    ; 02634: v_xor_b32_e32 v36, 64, v58
    dd 0xd62a0025, 0x04c26732    ; 02638: v_max3_num_f32 v37, v50, v51, v48
    dd 0xd62a0028, 0x04d26f36    ; 02640: v_max3_num_f32 v40, v54, v55, v52
    dd 0xd62a0029, 0x04ba5b2c    ; 02648: v_max3_num_f32 v41, v44, v45, v46
    dd 0xd62a003b, 0x047a3b1c    ; 02650: v_max3_num_f32 v59, v28, v29, v30
    dd 0xd62a003c, 0x04aa4722    ; 02658: v_max3_num_f32 v60, v34, v35, v42
    dd 0xd62a003d, 0x049a4320    ; 02660: v_max3_num_f32 v61, v32, v33, v38
    dd 0xd62a0025, 0x04a26325    ; 02668: v_max3_num_f32 v37, v37, v49, v40
    dd 0xbf870113    ; 02670: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd62a0028, 0x04f23f3b    ; 02674: v_max3_num_f32 v40, v59, v31, v60
    dd 0xd62a0025, 0x04a66b25    ; 0267c: v_max3_num_f32 v37, v37, v53, v41
    dd 0xbf870112    ; 02684: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd62a0028, 0x04f65728    ; 02688: v_max3_num_f32 v40, v40, v43, v61
    dd 0x2c785f25    ; 02690: v_max_num_f32_e32 v60, v37, v47
    dd 0xbf870112    ; 02694: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x2c4a4f28    ; 02698: v_max_num_f32_e32 v37, v40, v39
    dd 0x7e5002fa, 0xff01613c    ; 0269c: v_mov_b32_dpp v40, v60 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf870092    ; 026a4: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x7e5202fa, 0xff016125    ; 026a8: v_mov_b32_dpp v41, v37 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xca94513c, 0x28285325    ; 026b0: v_dual_max_num_f32 v40, v60, v40 :: v_dual_max_num_f32 v41, v37, v41
    dd 0xbf870111    ; 026b8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x7e7602fa, 0xff016228    ; 026bc: v_mov_b32_dpp v59, v40 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0x7e7a02fa, 0xff016229    ; 026c4: v_mov_b32_dpp v61, v41 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 026cc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xca947728, 0x28287b29    ; 026d0: v_dual_max_num_f32 v40, v40, v59 :: v_dual_max_num_f32 v41, v41, v61
    dd 0x7e7602fa, 0xff016428    ; 026d8: v_mov_b32_dpp v59, v40 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870092    ; 026e0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x7e7a02fa, 0xff016429    ; 026e4: v_mov_b32_dpp v61, v41 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xca947728, 0x28287b29    ; 026ec: v_dual_max_num_f32 v40, v40, v59 :: v_dual_max_num_f32 v41, v41, v61
    dd 0xbf870111    ; 026f4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x7e7602fa, 0xff016828    ; 026f8: v_mov_b32_dpp v59, v40 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0x7e7a02fa, 0xff016829    ; 02700: v_mov_b32_dpp v61, v41 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf870001    ; 02708: s_delay_alu instid0(VALU_DEP_1)
    dd 0xca947728, 0x28287b29    ; 0270c: v_dual_max_num_f32 v40, v40, v59 :: v_dual_max_num_f32 v41, v41, v61
    dd 0xbf880f9f    ; 02714: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x3d002824    ; 02718: ds_bpermute_b32 v61, v36, v40
    dd 0xdacc0000, 0x3b002924    ; 02720: ds_bpermute_b32 v59, v36, v41
    dd 0xbfc60001    ; 02728: s_wait_dscnt 0x1
    dd 0x2c507b28    ; 0272c: v_max_num_f32_e32 v40, v40, v61
    dd 0xbf870001    ; 02730: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd412000d, 0x0202513c    ; 02734: v_cmp_eq_f32_e64 s13, v60, v40
    dd 0xd412000c, 0x0202512f    ; 0273c: v_cmp_eq_f32_e64 s12, v47, v40
    dd 0xd412000b, 0x0202512e    ; 02744: v_cmp_eq_f32_e64 s11, v46, v40
    dd 0xd412000a, 0x0202512d    ; 0274c: v_cmp_eq_f32_e64 s10, v45, v40
    dd 0xd4120009, 0x0202512c    ; 02754: v_cmp_eq_f32_e64 s9, v44, v40
    dd 0xd4120008, 0x02025135    ; 0275c: v_cmp_eq_f32_e64 s8, v53, v40
    dd 0xd4120007, 0x02025134    ; 02764: v_cmp_eq_f32_e64 s7, v52, v40
    dd 0xd4120006, 0x02025137    ; 0276c: v_cmp_eq_f32_e64 s6, v55, v40
    dd 0xd4120005, 0x02025136    ; 02774: v_cmp_eq_f32_e64 s5, v54, v40
    dd 0xd4120004, 0x02025131    ; 0277c: v_cmp_eq_f32_e64 s4, v49, v40
    dd 0xd4120003, 0x02025130    ; 02784: v_cmp_eq_f32_e64 s3, v48, v40
    dd 0xd4120002, 0x02025133    ; 0278c: v_cmp_eq_f32_e64 s2, v51, v40
    dd 0x7c245132    ; 02794: v_cmp_eq_f32_e32 vcc_lo, v50, v40
    dd 0xbf88ff87    ; 02798: s_wait_alu depctr_vm_vsrc(1)
    dd 0xd5010028, 0x00311680    ; 0279c: v_cndmask_b32_e64 v40, 0, 11, s12
    dd 0xbe8f080d    ; 027a4: s_ctz_i32_b32 s15, s13
    dd 0xbf07800d    ; 027a8: s_cmp_lg_u32 s13, 0
    dd 0x9829800f    ; 027ac: s_cselect_b32 s41, s15, 0
    dd 0xbf8704a1    ; 027b0: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xd5010028, 0x002d1528    ; 027b4: v_cndmask_b32_e64 v40, v40, 10, s11
    dd 0x810ec10d    ; 027bc: s_add_co_i32 s14, s13, -1
    dd 0x8b0e0e0d    ; 027c0: s_and_b32 s14, s13, s14
    dd 0xbf870091    ; 027c4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010028, 0x00291328    ; 027c8: v_cndmask_b32_e64 v40, v40, 9, s10
    dd 0xd5010028, 0x00251128    ; 027d0: v_cndmask_b32_e64 v40, v40, 8, s9
    dd 0xbf870091    ; 027d8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010028, 0x00210f28    ; 027dc: v_cndmask_b32_e64 v40, v40, 7, s8
    dd 0xd5010028, 0x001d0d28    ; 027e4: v_cndmask_b32_e64 v40, v40, 6, s7
    dd 0xbf870091    ; 027ec: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010028, 0x00190b28    ; 027f0: v_cndmask_b32_e64 v40, v40, 5, s6
    dd 0xd5010028, 0x00150928    ; 027f8: v_cndmask_b32_e64 v40, v40, 4, s5
    dd 0xbf870091    ; 02800: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010028, 0x00110728    ; 02804: v_cndmask_b32_e64 v40, v40, 3, s4
    dd 0xd5010028, 0x000d0528    ; 0280c: v_cndmask_b32_e64 v40, v40, 2, s3
    dd 0xbf870091    ; 02814: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010028, 0x00090328    ; 02818: v_cndmask_b32_e64 v40, v40, 1, s2
    dd 0xd5010028, 0x01a90128    ; 02820: v_cndmask_b32_e64 v40, v40, 0, vcc_lo
    dd 0xbf870091    ; 02828: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf452085, 0x00280083, 0x3d40283c    ; 0282c: v_dual_lshlrev_b32 v60, 5, v40 :: v_dual_bitop2_b32 v61, 3, v40 bitop3:0x40
    dd 0x367878ff, 0x7fffff80    ; 02838: v_and_b32_e32 v60, 0x7fffff80, v60
    dd 0xbf870001    ; 02840: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd658003c, 0x04ea793d    ; 02844: v_or3_b32 v60, v61, v60, v58
    dd 0xbfa10025    ; 0284c: s_cbranch_scc0 37
    dd 0xbf870091    ; 02850: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003d, 0x003678ff, 0x7fffffff    ; 02854: v_cndmask_b32_e64 v61, 0x7fffffff, v60, s13
    dd 0x7e7c02fa, 0xff01613d    ; 02860: v_mov_b32_dpp v62, v61 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 02868: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x227a7d3d    ; 0286c: v_min_i32_e32 v61, v61, v62
    dd 0x7e7c02fa, 0xff01623d    ; 02870: v_mov_b32_dpp v62, v61 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 02878: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x227a7d3d    ; 0287c: v_min_i32_e32 v61, v61, v62
    dd 0x7e7c02fa, 0xff01643d    ; 02880: v_mov_b32_dpp v62, v61 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 02888: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x227a7d3d    ; 0288c: v_min_i32_e32 v61, v61, v62
    dd 0x7e7c02fa, 0xff01683d    ; 02890: v_mov_b32_dpp v62, v61 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf8700d1    ; 02898: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_4) | instid1(VALU_DEP_1)
    dd 0x227a7d3d    ; 0289c: v_min_i32_e32 v61, v61, v62
    dd 0xbf880f9f    ; 028a0: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x3e003d24    ; 028a4: ds_bpermute_b32 v62, v36, v61
    dd 0xbfc60000    ; 028ac: s_wait_dscnt 0x0
    dd 0x227a7d3d    ; 028b0: v_min_i32_e32 v61, v61, v62
    dd 0xd44a000e, 0x02027b3c    ; 028b4: v_cmp_eq_u32_e64 s14, v60, v61
    dd 0x8b0d0e0d    ; 028bc: s_and_b32 s13, s13, s14
    dd 0xbf88ff83    ; 028c0: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd501003d, 0x00350280    ; 028c4: v_cndmask_b32_e64 v61, 0, 1, s13
    dd 0xbf8704b1    ; 028cc: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xd44d000d, 0x02027a80    ; 028d0: v_cmp_ne_u32_e64 s13, 0, v61
    dd 0xbf06800d    ; 028d8: s_cmp_eq_u32 s13, 0
    dd 0xbe8d080d    ; 028dc: s_ctz_i32_b32 s13, s13
    dd 0x98290d0f    ; 028e0: s_cselect_b32 s41, s15, s13
    dd 0xbfc60000    ; 028e4: s_wait_dscnt 0x0
    dd 0x2c527729    ; 028e8: v_max_num_f32_e32 v41, v41, v59
    dd 0xd501003b, 0x00323710    ; 028ec: v_cndmask_b32_e64 v59, v16, v27, s12
    dd 0xd7600027, 0x0200533c    ; 028f4: v_readlane_b32 s39, v60, s41
    dd 0xbf870193    ; 028fc: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd4120017, 0x02025325    ; 02900: v_cmp_eq_f32_e64 s23, v37, v41
    dd 0xd501003b, 0x002e353b    ; 02908: v_cndmask_b32_e64 v59, v59, v26, s11
    dd 0xd4120016, 0x02025327    ; 02910: v_cmp_eq_f32_e64 s22, v39, v41
    dd 0xd412000b, 0x02025326    ; 02918: v_cmp_eq_f32_e64 s11, v38, v41
    dd 0xd412000c, 0x02025321    ; 02920: v_cmp_eq_f32_e64 s12, v33, v41
    dd 0xd412000d, 0x02025320    ; 02928: v_cmp_eq_f32_e64 s13, v32, v41
    dd 0xd412000e, 0x0202532b    ; 02930: v_cmp_eq_f32_e64 s14, v43, v41
    dd 0xd412000f, 0x0202532a    ; 02938: v_cmp_eq_f32_e64 s15, v42, v41
    dd 0xd4120010, 0x02025323    ; 02940: v_cmp_eq_f32_e64 s16, v35, v41
    dd 0xd4120011, 0x02025322    ; 02948: v_cmp_eq_f32_e64 s17, v34, v41
    dd 0xd4120012, 0x0202531f    ; 02950: v_cmp_eq_f32_e64 s18, v31, v41
    dd 0xd4120013, 0x0202531e    ; 02958: v_cmp_eq_f32_e64 s19, v30, v41
    dd 0xd4120014, 0x0202531d    ; 02960: v_cmp_eq_f32_e64 s20, v29, v41
    dd 0xd4120015, 0x0202531c    ; 02968: v_cmp_eq_f32_e64 s21, v28, v41
    dd 0xbf88ff83    ; 02970: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd5010029, 0x002a333b    ; 02974: v_cndmask_b32_e64 v41, v59, v25, s10
    dd 0xd501003b, 0x00591680    ; 0297c: v_cndmask_b32_e64 v59, 0, 11, s22
    dd 0xbe8a0817    ; 02984: s_ctz_i32_b32 s10, s23
    dd 0xbf078017    ; 02988: s_cmp_lg_u32 s23, 0
    dd 0xbf870112    ; 0298c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010029, 0x00263129    ; 02990: v_cndmask_b32_e64 v41, v41, v24, s9
    dd 0xd501003b, 0x002d153b    ; 02998: v_cndmask_b32_e64 v59, v59, 10, s11
    dd 0x9809800a    ; 029a0: s_cselect_b32 s9, s10, 0
    dd 0x8125c117    ; 029a4: s_add_co_i32 s37, s23, -1
    dd 0xbf870112    ; 029a8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010029, 0x00222f29    ; 029ac: v_cndmask_b32_e64 v41, v41, v23, s8
    dd 0xd501003b, 0x0031133b    ; 029b4: v_cndmask_b32_e64 v59, v59, 9, s12
    dd 0x8b082517    ; 029bc: s_and_b32 s8, s23, s37
    dd 0xbf870112    ; 029c0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010029, 0x001e2d29    ; 029c4: v_cndmask_b32_e64 v41, v41, v22, s7
    dd 0xd501003b, 0x0035113b    ; 029cc: v_cndmask_b32_e64 v59, v59, 8, s13
    dd 0xbf870112    ; 029d4: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010029, 0x001a2b29    ; 029d8: v_cndmask_b32_e64 v41, v41, v21, s6
    dd 0xd501003b, 0x00390f3b    ; 029e0: v_cndmask_b32_e64 v59, v59, 7, s14
    dd 0xbf870112    ; 029e8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010029, 0x00162929    ; 029ec: v_cndmask_b32_e64 v41, v41, v20, s5
    dd 0xd501003b, 0x003d0d3b    ; 029f4: v_cndmask_b32_e64 v59, v59, 6, s15
    dd 0xbf870112    ; 029fc: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010029, 0x00122729    ; 02a00: v_cndmask_b32_e64 v41, v41, v19, s4
    dd 0xd501003b, 0x00410b3b    ; 02a08: v_cndmask_b32_e64 v59, v59, 5, s16
    dd 0xbf870112    ; 02a10: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010029, 0x000e2529    ; 02a14: v_cndmask_b32_e64 v41, v41, v18, s3
    dd 0xd501003b, 0x0045093b    ; 02a1c: v_cndmask_b32_e64 v59, v59, 4, s17
    dd 0xbf870112    ; 02a24: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010029, 0x000a2329    ; 02a28: v_cndmask_b32_e64 v41, v41, v17, s2
    dd 0xd501003b, 0x0049073b    ; 02a30: v_cndmask_b32_e64 v59, v59, 3, s18
    dd 0xbf870112    ; 02a38: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x02522129    ; 02a3c: v_cndmask_b32_e32 v41, v41, v16, vcc_lo
    dd 0xd501003b, 0x004d053b    ; 02a40: v_cndmask_b32_e64 v59, v59, 2, s19
    dd 0xbf870112    ; 02a48: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd7600026, 0x02005329    ; 02a4c: v_readlane_b32 s38, v41, s41
    dd 0xd5010029, 0x0051033b    ; 02a54: v_cndmask_b32_e64 v41, v59, 1, s20
    dd 0xbf870091    ; 02a5c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010029, 0x00550129    ; 02a60: v_cndmask_b32_e64 v41, v41, 0, s21
    dd 0xcf452085, 0x00290083, 0x3c40293b    ; 02a68: v_dual_lshlrev_b32 v59, 5, v41 :: v_dual_bitop2_b32 v60, 3, v41 bitop3:0x40
    dd 0xbf870091    ; 02a74: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x367676ff, 0x7fffff80    ; 02a78: v_and_b32_e32 v59, 0x7fffff80, v59
    dd 0xd658003b, 0x04ea773c    ; 02a80: v_or3_b32 v59, v60, v59, v58
    dd 0xbfa10023    ; 02a88: s_cbranch_scc0 35
    dd 0xbf870091    ; 02a8c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003c, 0x005e76ff, 0x7fffffff    ; 02a90: v_cndmask_b32_e64 v60, 0x7fffffff, v59, s23
    dd 0x7e7a02fa, 0xff01613c    ; 02a9c: v_mov_b32_dpp v61, v60 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 02aa4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x22787b3c    ; 02aa8: v_min_i32_e32 v60, v60, v61
    dd 0x7e7a02fa, 0xff01623c    ; 02aac: v_mov_b32_dpp v61, v60 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 02ab4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x22787b3c    ; 02ab8: v_min_i32_e32 v60, v60, v61
    dd 0x7e7a02fa, 0xff01643c    ; 02abc: v_mov_b32_dpp v61, v60 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 02ac4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x22787b3c    ; 02ac8: v_min_i32_e32 v60, v60, v61
    dd 0x7e7a02fa, 0xff01683c    ; 02acc: v_mov_b32_dpp v61, v60 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf8700d1    ; 02ad4: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_4) | instid1(VALU_DEP_1)
    dd 0x22787b3c    ; 02ad8: v_min_i32_e32 v60, v60, v61
    dd 0xbf880f9f    ; 02adc: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x3d003c24    ; 02ae0: ds_bpermute_b32 v61, v36, v60
    dd 0xbfc60000    ; 02ae8: s_wait_dscnt 0x0
    dd 0x22787b3c    ; 02aec: v_min_i32_e32 v60, v60, v61
    dd 0x7c94793b    ; 02af0: v_cmp_eq_u32_e32 vcc_lo, v59, v60
    dd 0x8b026a17    ; 02af4: s_and_b32 s2, s23, vcc_lo
    dd 0xbf88ff83    ; 02af8: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd501003c, 0x00090280    ; 02afc: v_cndmask_b32_e64 v60, 0, 1, s2
    dd 0xbf8704b1    ; 02b04: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0x7c9a7880    ; 02b08: v_cmp_ne_u32_e32 vcc_lo, 0, v60
    dd 0xbf06806a    ; 02b0c: s_cmp_eq_u32 vcc_lo, 0
    dd 0xbe82086a    ; 02b10: s_ctz_i32_b32 s2, vcc_lo
    dd 0x9809020a    ; 02b14: s_cselect_b32 s9, s10, s2
    dd 0xd501003c, 0x005a1b02    ; 02b18: v_cndmask_b32_e64 v60, v2, v13, s22
    dd 0xbf870112    ; 02b20: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd7600028, 0x0200133b    ; 02b24: v_readlane_b32 s40, v59, s9
    dd 0xd501003b, 0x002e193c    ; 02b2c: v_cndmask_b32_e64 v59, v60, v12, s11
    dd 0xbf870091    ; 02b34: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003b, 0x0032173b    ; 02b38: v_cndmask_b32_e64 v59, v59, v11, s12
    dd 0xd501003b, 0x0036153b    ; 02b40: v_cndmask_b32_e64 v59, v59, v10, s13
    dd 0xbf870091    ; 02b48: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003b, 0x003a133b    ; 02b4c: v_cndmask_b32_e64 v59, v59, v9, s14
    dd 0xd501003b, 0x003e113b    ; 02b54: v_cndmask_b32_e64 v59, v59, v8, s15
    dd 0xbf870091    ; 02b5c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003b, 0x00420f3b    ; 02b60: v_cndmask_b32_e64 v59, v59, v7, s16
    dd 0xd501003b, 0x00460d3b    ; 02b68: v_cndmask_b32_e64 v59, v59, v6, s17
    dd 0xbf870091    ; 02b70: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003b, 0x004a0b3b    ; 02b74: v_cndmask_b32_e64 v59, v59, v5, s18
    dd 0xd501003b, 0x004e093b    ; 02b7c: v_cndmask_b32_e64 v59, v59, v4, s19
    dd 0xbf870091    ; 02b84: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003b, 0x0052073b    ; 02b88: v_cndmask_b32_e64 v59, v59, v3, s20
    dd 0xd501003b, 0x0056053b    ; 02b90: v_cndmask_b32_e64 v59, v59, v2, s21
    dd 0xbf870001    ; 02b98: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd7600025, 0x0200133b    ; 02b9c: v_readlane_b32 s37, v59, s9
    dd 0xbe8d007e    ; 02ba4: s_mov_b32 s13, exec_lo
    dd 0x7d940209    ; 02ba8: v_cmpx_eq_u32_e32 s9, v1
    dd 0xbfa50047    ; 02bac: s_cbranch_execz 71
    dd 0x7c9a5287    ; 02bb0: v_cmp_ne_u32_e32 vcc_lo, 7, v41
    dd 0xd44d0002, 0x02025286    ; 02bb4: v_cmp_ne_u32_e64 s2, 6, v41
    dd 0xd44d0003, 0x02025285    ; 02bbc: v_cmp_ne_u32_e64 s3, 5, v41
    dd 0xd44d0004, 0x02025284    ; 02bc4: v_cmp_ne_u32_e64 s4, 4, v41
    dd 0xd44d0005, 0x02025283    ; 02bcc: v_cmp_ne_u32_e64 s5, 3, v41
    dd 0xd44d0006, 0x02025282    ; 02bd4: v_cmp_ne_u32_e64 s6, 2, v41
    dd 0xd44d0007, 0x02025281    ; 02bdc: v_cmp_ne_u32_e64 s7, 1, v41
    dd 0xd44d0008, 0x02025280    ; 02be4: v_cmp_ne_u32_e64 s8, 0, v41
    dd 0xd44d0009, 0x0202528b    ; 02bec: v_cmp_ne_u32_e64 s9, 11, v41
    dd 0xd44d000a, 0x0202528a    ; 02bf4: v_cmp_ne_u32_e64 s10, 10, v41
    dd 0xd44d000b, 0x02025289    ; 02bfc: v_cmp_ne_u32_e64 s11, 9, v41
    dd 0xd44d000c, 0x02025288    ; 02c04: v_cmp_ne_u32_e64 s12, 8, v41
    dd 0x025656ff, 0xff800000    ; 02c0c: v_cndmask_b32_e32 v43, 0xff800000, v43, vcc_lo
    dd 0xd501002a, 0x000a54ff, 0xff800000    ; 02c14: v_cndmask_b32_e64 v42, 0xff800000, v42, s2
    dd 0xd5010023, 0x000e46ff, 0xff800000    ; 02c20: v_cndmask_b32_e64 v35, 0xff800000, v35, s3
    dd 0xd5010022, 0x001244ff, 0xff800000    ; 02c2c: v_cndmask_b32_e64 v34, 0xff800000, v34, s4
    dd 0xd501001f, 0x00163eff, 0xff800000    ; 02c38: v_cndmask_b32_e64 v31, 0xff800000, v31, s5
    dd 0xd501001e, 0x001a3cff, 0xff800000    ; 02c44: v_cndmask_b32_e64 v30, 0xff800000, v30, s6
    dd 0xd501001d, 0x001e3aff, 0xff800000    ; 02c50: v_cndmask_b32_e64 v29, 0xff800000, v29, s7
    dd 0xd501001c, 0x002238ff, 0xff800000    ; 02c5c: v_cndmask_b32_e64 v28, 0xff800000, v28, s8
    dd 0xd5010027, 0x00264eff, 0xff800000    ; 02c68: v_cndmask_b32_e64 v39, 0xff800000, v39, s9
    dd 0xd5010026, 0x002a4cff, 0xff800000    ; 02c74: v_cndmask_b32_e64 v38, 0xff800000, v38, s10
    dd 0xd5010021, 0x002e42ff, 0xff800000    ; 02c80: v_cndmask_b32_e64 v33, 0xff800000, v33, s11
    dd 0xd5010020, 0x003240ff, 0xff800000    ; 02c8c: v_cndmask_b32_e64 v32, 0xff800000, v32, s12
    dd 0xd62a0025, 0x047a3b1c    ; 02c98: v_max3_num_f32 v37, v28, v29, v30
    dd 0xd62a0029, 0x04aa4722    ; 02ca0: v_max3_num_f32 v41, v34, v35, v42
    dd 0xbf870113    ; 02ca8: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd62a003b, 0x049a4320    ; 02cac: v_max3_num_f32 v59, v32, v33, v38
    dd 0xd62a0025, 0x04a63f25    ; 02cb4: v_max3_num_f32 v37, v37, v31, v41
    dd 0xbf870091    ; 02cbc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd62a0025, 0x04ee5725    ; 02cc0: v_max3_num_f32 v37, v37, v43, v59
    dd 0x2c4a4f25    ; 02cc8: v_max_num_f32_e32 v37, v37, v39
    dd 0x8c7e0d7e    ; 02ccc: s_or_b32 exec_lo, exec_lo, s13
    dd 0xbf870001    ; 02cd0: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7e5202fa, 0xff016125    ; 02cd4: v_mov_b32_dpp v41, v37 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0x7c940229    ; 02cdc: v_cmp_eq_u32_e32 vcc_lo, s41, v1
    dd 0xd44d0002, 0x02025080    ; 02ce0: v_cmp_ne_u32_e64 s2, 0, v40
    dd 0xd44d0003, 0x02025081    ; 02ce8: v_cmp_ne_u32_e64 s3, 1, v40
    dd 0xd44d0004, 0x02025082    ; 02cf0: v_cmp_ne_u32_e64 s4, 2, v40
    dd 0xd44d0005, 0x02025083    ; 02cf8: v_cmp_ne_u32_e64 s5, 3, v40
    dd 0xd44d0006, 0x02025084    ; 02d00: v_cmp_ne_u32_e64 s6, 4, v40
    dd 0xd44d0007, 0x02025085    ; 02d08: v_cmp_ne_u32_e64 s7, 5, v40
    dd 0xd44d0008, 0x02025086    ; 02d10: v_cmp_ne_u32_e64 s8, 6, v40
    dd 0xd44d0009, 0x02025087    ; 02d18: v_cmp_ne_u32_e64 s9, 7, v40
    dd 0xd44d000a, 0x02025088    ; 02d20: v_cmp_ne_u32_e64 s10, 8, v40
    dd 0xd44d000b, 0x02025089    ; 02d28: v_cmp_ne_u32_e64 s11, 9, v40
    dd 0xd44d000c, 0x0202508a    ; 02d30: v_cmp_ne_u32_e64 s12, 10, v40
    dd 0xd44d000d, 0x0202508b    ; 02d38: v_cmp_ne_u32_e64 s13, 11, v40
    dd 0xd501003b, 0x000a64ff, 0xff800000    ; 02d40: v_cndmask_b32_e64 v59, 0xff800000, v50, s2
    dd 0xd501003c, 0x000e66ff, 0xff800000    ; 02d4c: v_cndmask_b32_e64 v60, 0xff800000, v51, s3
    dd 0xd501003d, 0x001260ff, 0xff800000    ; 02d58: v_cndmask_b32_e64 v61, 0xff800000, v48, s4
    dd 0xd501003e, 0x001662ff, 0xff800000    ; 02d64: v_cndmask_b32_e64 v62, 0xff800000, v49, s5
    dd 0xd501003f, 0x001a6cff, 0xff800000    ; 02d70: v_cndmask_b32_e64 v63, 0xff800000, v54, s6
    dd 0xd5010040, 0x001e6eff, 0xff800000    ; 02d7c: v_cndmask_b32_e64 v64, 0xff800000, v55, s7
    dd 0xd5010041, 0x002268ff, 0xff800000    ; 02d88: v_cndmask_b32_e64 v65, 0xff800000, v52, s8
    dd 0xd5010028, 0x00266aff, 0xff800000    ; 02d94: v_cndmask_b32_e64 v40, 0xff800000, v53, s9
    dd 0xd5010042, 0x002a58ff, 0xff800000    ; 02da0: v_cndmask_b32_e64 v66, 0xff800000, v44, s10
    dd 0xd5010043, 0x002e5aff, 0xff800000    ; 02dac: v_cndmask_b32_e64 v67, 0xff800000, v45, s11
    dd 0xd5010044, 0x00325cff, 0xff800000    ; 02db8: v_cndmask_b32_e64 v68, 0xff800000, v46, s12
    dd 0xbe8200ff, 0xff800000    ; 02dc4: s_mov_b32 s2, 0xff800000
    dd 0xbf8701b9    ; 02dcc: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(VALU_DEP_3)
    dd 0xcf24a002, 0x0d2f0125, 0x46002945    ; 02dd0: v_dual_cndmask_b32 v69, s2, v47, s13 :: v_dual_max_num_f32 v70, v37, v41
    dd 0xca525135, 0x28288334    ; 02ddc: v_dual_cndmask_b32 v40, v53, v40 :: v_dual_cndmask_b32 v41, v52, v65
    dd 0xca528137, 0x34347f36    ; 02de4: v_dual_cndmask_b32 v52, v55, v64 :: v_dual_cndmask_b32 v53, v54, v63
    dd 0x7e6c02fa, 0xff016246    ; 02dec: v_mov_b32_dpp v54, v70 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xca527d31, 0x31307b30    ; 02df4: v_dual_cndmask_b32 v49, v49, v62 :: v_dual_cndmask_b32 v48, v48, v61
    dd 0xca527933, 0x33327732    ; 02dfc: v_dual_cndmask_b32 v51, v51, v60 :: v_dual_cndmask_b32 v50, v50, v59
    dd 0xca528b2f, 0x2f2e892e    ; 02e04: v_dual_cndmask_b32 v47, v47, v69 :: v_dual_cndmask_b32 v46, v46, v68
    dd 0xca52872d, 0x2d2c852c    ; 02e0c: v_dual_cndmask_b32 v45, v45, v67 :: v_dual_cndmask_b32 v44, v44, v66
    dd 0xbf870233    ; 02e14: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(VALU_DEP_4)
    dd 0xd62a0037, 0x04c26732    ; 02e18: v_max3_num_f32 v55, v50, v51, v48
    dd 0xd62a003b, 0x04a66935    ; 02e20: v_max3_num_f32 v59, v53, v52, v41
    dd 0x2c6c6d46    ; 02e28: v_max_num_f32_e32 v54, v70, v54
    dd 0xd62a003c, 0x04ba5b2c    ; 02e2c: v_max3_num_f32 v60, v44, v45, v46
    dd 0xbf870193    ; 02e34: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd62a0037, 0x04ee6337    ; 02e38: v_max3_num_f32 v55, v55, v49, v59
    dd 0x7e7602fa, 0xff016436    ; 02e40: v_mov_b32_dpp v59, v54 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870112    ; 02e48: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd62a0037, 0x04f25137    ; 02e4c: v_max3_num_f32 v55, v55, v40, v60
    dd 0x2c6c7736    ; 02e54: v_max_num_f32_e32 v54, v54, v59
    dd 0xbf870112    ; 02e58: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x2c785f37    ; 02e5c: v_max_num_f32_e32 v60, v55, v47
    dd 0x7e6e02fa, 0xff016836    ; 02e60: v_mov_b32_dpp v55, v54 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf870112    ; 02e68: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x7e7602fa, 0xff01613c    ; 02e6c: v_mov_b32_dpp v59, v60 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0x2c6e6f36    ; 02e74: v_max_num_f32_e32 v55, v54, v55
    dd 0xbf8700c2    ; 02e78: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_3) | instid1(VALU_DEP_1)
    dd 0x2c6c773c    ; 02e7c: v_max_num_f32_e32 v54, v60, v59
    dd 0xbf880f9f    ; 02e80: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x3b003724    ; 02e84: ds_bpermute_b32 v59, v36, v55
    dd 0x7e7a02fa, 0xff016236    ; 02e8c: v_mov_b32_dpp v61, v54 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0x2c6c7b36    ; 02e94: v_max_num_f32_e32 v54, v54, v61
    dd 0xbf870091    ; 02e98: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x7e7a02fa, 0xff016436    ; 02e9c: v_mov_b32_dpp v61, v54 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0x2c6c7b36    ; 02ea4: v_max_num_f32_e32 v54, v54, v61
    dd 0xbf870091    ; 02ea8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x7e7a02fa, 0xff016836    ; 02eac: v_mov_b32_dpp v61, v54 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0x2c6c7b36    ; 02eb4: v_max_num_f32_e32 v54, v54, v61
    dd 0xbf880f9f    ; 02eb8: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x3d003624    ; 02ebc: ds_bpermute_b32 v61, v36, v54
    dd 0xbfc60000    ; 02ec4: s_wait_dscnt 0x0
    dd 0x2c6c7b36    ; 02ec8: v_max_num_f32_e32 v54, v54, v61
    dd 0xbf870001    ; 02ecc: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd412000d, 0x02026d3c    ; 02ed0: v_cmp_eq_f32_e64 s13, v60, v54
    dd 0xd412000c, 0x02026d2f    ; 02ed8: v_cmp_eq_f32_e64 s12, v47, v54
    dd 0xd412000b, 0x02026d2e    ; 02ee0: v_cmp_eq_f32_e64 s11, v46, v54
    dd 0xd412000a, 0x02026d2d    ; 02ee8: v_cmp_eq_f32_e64 s10, v45, v54
    dd 0xd4120009, 0x02026d2c    ; 02ef0: v_cmp_eq_f32_e64 s9, v44, v54
    dd 0xd4120008, 0x02026d28    ; 02ef8: v_cmp_eq_f32_e64 s8, v40, v54
    dd 0xd4120007, 0x02026d29    ; 02f00: v_cmp_eq_f32_e64 s7, v41, v54
    dd 0xd4120006, 0x02026d34    ; 02f08: v_cmp_eq_f32_e64 s6, v52, v54
    dd 0xd4120005, 0x02026d35    ; 02f10: v_cmp_eq_f32_e64 s5, v53, v54
    dd 0xd4120004, 0x02026d31    ; 02f18: v_cmp_eq_f32_e64 s4, v49, v54
    dd 0xd4120003, 0x02026d30    ; 02f20: v_cmp_eq_f32_e64 s3, v48, v54
    dd 0xd4120002, 0x02026d33    ; 02f28: v_cmp_eq_f32_e64 s2, v51, v54
    dd 0x7c246d32    ; 02f30: v_cmp_eq_f32_e32 vcc_lo, v50, v54
    dd 0xbf88ff83    ; 02f34: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd5010036, 0x00311680    ; 02f38: v_cndmask_b32_e64 v54, 0, 11, s12
    dd 0xbe8f080d    ; 02f40: s_ctz_i32_b32 s15, s13
    dd 0xbf07800d    ; 02f44: s_cmp_lg_u32 s13, 0
    dd 0x9837800f    ; 02f48: s_cselect_b32 s55, s15, 0
    dd 0xbf8704a1    ; 02f4c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xd5010036, 0x002d1536    ; 02f50: v_cndmask_b32_e64 v54, v54, 10, s11
    dd 0x810ec10d    ; 02f58: s_add_co_i32 s14, s13, -1
    dd 0x8b0e0e0d    ; 02f5c: s_and_b32 s14, s13, s14
    dd 0xbf870091    ; 02f60: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010036, 0x00291336    ; 02f64: v_cndmask_b32_e64 v54, v54, 9, s10
    dd 0xd5010036, 0x00251136    ; 02f6c: v_cndmask_b32_e64 v54, v54, 8, s9
    dd 0xbf870091    ; 02f74: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010036, 0x00210f36    ; 02f78: v_cndmask_b32_e64 v54, v54, 7, s8
    dd 0xd5010036, 0x001d0d36    ; 02f80: v_cndmask_b32_e64 v54, v54, 6, s7
    dd 0xbf870091    ; 02f88: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010036, 0x00190b36    ; 02f8c: v_cndmask_b32_e64 v54, v54, 5, s6
    dd 0xd5010036, 0x00150936    ; 02f94: v_cndmask_b32_e64 v54, v54, 4, s5
    dd 0xbf870091    ; 02f9c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010036, 0x00110736    ; 02fa0: v_cndmask_b32_e64 v54, v54, 3, s4
    dd 0xd5010036, 0x000d0536    ; 02fa8: v_cndmask_b32_e64 v54, v54, 2, s3
    dd 0xbf870091    ; 02fb0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010036, 0x00090336    ; 02fb4: v_cndmask_b32_e64 v54, v54, 1, s2
    dd 0xd5010036, 0x01a90136    ; 02fbc: v_cndmask_b32_e64 v54, v54, 0, vcc_lo
    dd 0xbf870091    ; 02fc4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf452085, 0x00360083, 0x3d40363c    ; 02fc8: v_dual_lshlrev_b32 v60, 5, v54 :: v_dual_bitop2_b32 v61, 3, v54 bitop3:0x40
    dd 0x367878ff, 0x7fffff80    ; 02fd4: v_and_b32_e32 v60, 0x7fffff80, v60
    dd 0xbf870001    ; 02fdc: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd658003c, 0x04ea793d    ; 02fe0: v_or3_b32 v60, v61, v60, v58
    dd 0xbfa10025    ; 02fe8: s_cbranch_scc0 37
    dd 0xbf870091    ; 02fec: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003d, 0x003678ff, 0x7fffffff    ; 02ff0: v_cndmask_b32_e64 v61, 0x7fffffff, v60, s13
    dd 0x7e7c02fa, 0xff01613d    ; 02ffc: v_mov_b32_dpp v62, v61 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 03004: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x227a7d3d    ; 03008: v_min_i32_e32 v61, v61, v62
    dd 0x7e7c02fa, 0xff01623d    ; 0300c: v_mov_b32_dpp v62, v61 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 03014: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x227a7d3d    ; 03018: v_min_i32_e32 v61, v61, v62
    dd 0x7e7c02fa, 0xff01643d    ; 0301c: v_mov_b32_dpp v62, v61 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 03024: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x227a7d3d    ; 03028: v_min_i32_e32 v61, v61, v62
    dd 0x7e7c02fa, 0xff01683d    ; 0302c: v_mov_b32_dpp v62, v61 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf8700d1    ; 03034: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_4) | instid1(VALU_DEP_1)
    dd 0x227a7d3d    ; 03038: v_min_i32_e32 v61, v61, v62
    dd 0xbf880f9f    ; 0303c: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x3e003d24    ; 03040: ds_bpermute_b32 v62, v36, v61
    dd 0xbfc60000    ; 03048: s_wait_dscnt 0x0
    dd 0x227a7d3d    ; 0304c: v_min_i32_e32 v61, v61, v62
    dd 0xd44a000e, 0x02027b3c    ; 03050: v_cmp_eq_u32_e64 s14, v60, v61
    dd 0x8b0d0e0d    ; 03058: s_and_b32 s13, s13, s14
    dd 0xbf88ff83    ; 0305c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd501003d, 0x00350280    ; 03060: v_cndmask_b32_e64 v61, 0, 1, s13
    dd 0xbf8704b1    ; 03068: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xd44d000d, 0x02027a80    ; 0306c: v_cmp_ne_u32_e64 s13, 0, v61
    dd 0xbf06800d    ; 03074: s_cmp_eq_u32 s13, 0
    dd 0xbe8d080d    ; 03078: s_ctz_i32_b32 s13, s13
    dd 0x98370d0f    ; 0307c: s_cselect_b32 s55, s15, s13
    dd 0x2c6e7737    ; 03080: v_max_num_f32_e32 v55, v55, v59
    dd 0xd501003b, 0x00323710    ; 03084: v_cndmask_b32_e64 v59, v16, v27, s12
    dd 0xbf870193    ; 0308c: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd7600035, 0x02006f3c    ; 03090: v_readlane_b32 s53, v60, s55
    dd 0xd4120017, 0x02026f25    ; 03098: v_cmp_eq_f32_e64 s23, v37, v55
    dd 0xbf870003    ; 030a0: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd501003b, 0x002e353b    ; 030a4: v_cndmask_b32_e64 v59, v59, v26, s11
    dd 0xd4120016, 0x02026f27    ; 030ac: v_cmp_eq_f32_e64 s22, v39, v55
    dd 0xd412000b, 0x02026f26    ; 030b4: v_cmp_eq_f32_e64 s11, v38, v55
    dd 0xd412000c, 0x02026f21    ; 030bc: v_cmp_eq_f32_e64 s12, v33, v55
    dd 0xd412000d, 0x02026f20    ; 030c4: v_cmp_eq_f32_e64 s13, v32, v55
    dd 0xd412000e, 0x02026f2b    ; 030cc: v_cmp_eq_f32_e64 s14, v43, v55
    dd 0xd412000f, 0x02026f2a    ; 030d4: v_cmp_eq_f32_e64 s15, v42, v55
    dd 0xd4120010, 0x02026f23    ; 030dc: v_cmp_eq_f32_e64 s16, v35, v55
    dd 0xd4120011, 0x02026f22    ; 030e4: v_cmp_eq_f32_e64 s17, v34, v55
    dd 0xd4120012, 0x02026f1f    ; 030ec: v_cmp_eq_f32_e64 s18, v31, v55
    dd 0xd4120013, 0x02026f1e    ; 030f4: v_cmp_eq_f32_e64 s19, v30, v55
    dd 0xd4120014, 0x02026f1d    ; 030fc: v_cmp_eq_f32_e64 s20, v29, v55
    dd 0xd4120015, 0x02026f1c    ; 03104: v_cmp_eq_f32_e64 s21, v28, v55
    dd 0xd5010037, 0x002a333b    ; 0310c: v_cndmask_b32_e64 v55, v59, v25, s10
    dd 0xd501003b, 0x00591680    ; 03114: v_cndmask_b32_e64 v59, 0, 11, s22
    dd 0xbe8a0817    ; 0311c: s_ctz_i32_b32 s10, s23
    dd 0xbf078017    ; 03120: s_cmp_lg_u32 s23, 0
    dd 0xbf870112    ; 03124: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010037, 0x00263137    ; 03128: v_cndmask_b32_e64 v55, v55, v24, s9
    dd 0xd501003b, 0x002d153b    ; 03130: v_cndmask_b32_e64 v59, v59, 10, s11
    dd 0x9809800a    ; 03138: s_cselect_b32 s9, s10, 0
    dd 0x8129c117    ; 0313c: s_add_co_i32 s41, s23, -1
    dd 0xbf870112    ; 03140: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010037, 0x00222f37    ; 03144: v_cndmask_b32_e64 v55, v55, v23, s8
    dd 0xd501003b, 0x0031133b    ; 0314c: v_cndmask_b32_e64 v59, v59, 9, s12
    dd 0x8b082917    ; 03154: s_and_b32 s8, s23, s41
    dd 0xbf870112    ; 03158: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010037, 0x001e2d37    ; 0315c: v_cndmask_b32_e64 v55, v55, v22, s7
    dd 0xd501003b, 0x0035113b    ; 03164: v_cndmask_b32_e64 v59, v59, 8, s13
    dd 0xbf870112    ; 0316c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010037, 0x001a2b37    ; 03170: v_cndmask_b32_e64 v55, v55, v21, s6
    dd 0xd501003b, 0x00390f3b    ; 03178: v_cndmask_b32_e64 v59, v59, 7, s14
    dd 0xbf870112    ; 03180: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010037, 0x00162937    ; 03184: v_cndmask_b32_e64 v55, v55, v20, s5
    dd 0xd501003b, 0x003d0d3b    ; 0318c: v_cndmask_b32_e64 v59, v59, 6, s15
    dd 0xbf870112    ; 03194: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010037, 0x00122737    ; 03198: v_cndmask_b32_e64 v55, v55, v19, s4
    dd 0xd501003b, 0x00410b3b    ; 031a0: v_cndmask_b32_e64 v59, v59, 5, s16
    dd 0xbf870112    ; 031a8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010037, 0x000e2537    ; 031ac: v_cndmask_b32_e64 v55, v55, v18, s3
    dd 0xd501003b, 0x0045093b    ; 031b4: v_cndmask_b32_e64 v59, v59, 4, s17
    dd 0xbf870112    ; 031bc: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010037, 0x000a2337    ; 031c0: v_cndmask_b32_e64 v55, v55, v17, s2
    dd 0xd501003b, 0x0049073b    ; 031c8: v_cndmask_b32_e64 v59, v59, 3, s18
    dd 0xbf870112    ; 031d0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x026e2137    ; 031d4: v_cndmask_b32_e32 v55, v55, v16, vcc_lo
    dd 0xd501003b, 0x004d053b    ; 031d8: v_cndmask_b32_e64 v59, v59, 2, s19
    dd 0xbf870112    ; 031e0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd7600034, 0x02006f37    ; 031e4: v_readlane_b32 s52, v55, s55
    dd 0xd5010037, 0x0051033b    ; 031ec: v_cndmask_b32_e64 v55, v59, 1, s20
    dd 0xbf870091    ; 031f4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010037, 0x00550137    ; 031f8: v_cndmask_b32_e64 v55, v55, 0, s21
    dd 0xcf452085, 0x00370083, 0x3c40373b    ; 03200: v_dual_lshlrev_b32 v59, 5, v55 :: v_dual_bitop2_b32 v60, 3, v55 bitop3:0x40
    dd 0xbf870091    ; 0320c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x367676ff, 0x7fffff80    ; 03210: v_and_b32_e32 v59, 0x7fffff80, v59
    dd 0xd658003b, 0x04ea773c    ; 03218: v_or3_b32 v59, v60, v59, v58
    dd 0xbfa10023    ; 03220: s_cbranch_scc0 35
    dd 0xbf870091    ; 03224: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003c, 0x005e76ff, 0x7fffffff    ; 03228: v_cndmask_b32_e64 v60, 0x7fffffff, v59, s23
    dd 0x7e7a02fa, 0xff01613c    ; 03234: v_mov_b32_dpp v61, v60 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0323c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x22787b3c    ; 03240: v_min_i32_e32 v60, v60, v61
    dd 0x7e7a02fa, 0xff01623c    ; 03244: v_mov_b32_dpp v61, v60 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0324c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x22787b3c    ; 03250: v_min_i32_e32 v60, v60, v61
    dd 0x7e7a02fa, 0xff01643c    ; 03254: v_mov_b32_dpp v61, v60 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0325c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x22787b3c    ; 03260: v_min_i32_e32 v60, v60, v61
    dd 0x7e7a02fa, 0xff01683c    ; 03264: v_mov_b32_dpp v61, v60 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf8700d1    ; 0326c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_4) | instid1(VALU_DEP_1)
    dd 0x22787b3c    ; 03270: v_min_i32_e32 v60, v60, v61
    dd 0xbf880f9f    ; 03274: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x3d003c24    ; 03278: ds_bpermute_b32 v61, v36, v60
    dd 0xbfc60000    ; 03280: s_wait_dscnt 0x0
    dd 0x22787b3c    ; 03284: v_min_i32_e32 v60, v60, v61
    dd 0x7c94793b    ; 03288: v_cmp_eq_u32_e32 vcc_lo, v59, v60
    dd 0x8b026a17    ; 0328c: s_and_b32 s2, s23, vcc_lo
    dd 0xbf88ff83    ; 03290: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd501003c, 0x00090280    ; 03294: v_cndmask_b32_e64 v60, 0, 1, s2
    dd 0xbf8704b1    ; 0329c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0x7c9a7880    ; 032a0: v_cmp_ne_u32_e32 vcc_lo, 0, v60
    dd 0xbf06806a    ; 032a4: s_cmp_eq_u32 vcc_lo, 0
    dd 0xbe82086a    ; 032a8: s_ctz_i32_b32 s2, vcc_lo
    dd 0x9809020a    ; 032ac: s_cselect_b32 s9, s10, s2
    dd 0xd501003c, 0x005a1b02    ; 032b0: v_cndmask_b32_e64 v60, v2, v13, s22
    dd 0xbf870112    ; 032b8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd7600036, 0x0200133b    ; 032bc: v_readlane_b32 s54, v59, s9
    dd 0xd501003b, 0x002e193c    ; 032c4: v_cndmask_b32_e64 v59, v60, v12, s11
    dd 0xbf870091    ; 032cc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003b, 0x0032173b    ; 032d0: v_cndmask_b32_e64 v59, v59, v11, s12
    dd 0xd501003b, 0x0036153b    ; 032d8: v_cndmask_b32_e64 v59, v59, v10, s13
    dd 0xbf870091    ; 032e0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003b, 0x003a133b    ; 032e4: v_cndmask_b32_e64 v59, v59, v9, s14
    dd 0xd501003b, 0x003e113b    ; 032ec: v_cndmask_b32_e64 v59, v59, v8, s15
    dd 0xbf870091    ; 032f4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003b, 0x00420f3b    ; 032f8: v_cndmask_b32_e64 v59, v59, v7, s16
    dd 0xd501003b, 0x00460d3b    ; 03300: v_cndmask_b32_e64 v59, v59, v6, s17
    dd 0xbf870091    ; 03308: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003b, 0x004a0b3b    ; 0330c: v_cndmask_b32_e64 v59, v59, v5, s18
    dd 0xd501003b, 0x004e093b    ; 03314: v_cndmask_b32_e64 v59, v59, v4, s19
    dd 0xbf870091    ; 0331c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003b, 0x0052073b    ; 03320: v_cndmask_b32_e64 v59, v59, v3, s20
    dd 0xd501003b, 0x0056053b    ; 03328: v_cndmask_b32_e64 v59, v59, v2, s21
    dd 0xbf870001    ; 03330: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd7600029, 0x0200133b    ; 03334: v_readlane_b32 s41, v59, s9
    dd 0xbe8d007e    ; 0333c: s_mov_b32 s13, exec_lo
    dd 0x7d940209    ; 03340: v_cmpx_eq_u32_e32 s9, v1
    dd 0xbfa50047    ; 03344: s_cbranch_execz 71
    dd 0x7c9a6e87    ; 03348: v_cmp_ne_u32_e32 vcc_lo, 7, v55
    dd 0xd44d0002, 0x02026e86    ; 0334c: v_cmp_ne_u32_e64 s2, 6, v55
    dd 0xd44d0003, 0x02026e85    ; 03354: v_cmp_ne_u32_e64 s3, 5, v55
    dd 0xd44d0004, 0x02026e84    ; 0335c: v_cmp_ne_u32_e64 s4, 4, v55
    dd 0xd44d0005, 0x02026e83    ; 03364: v_cmp_ne_u32_e64 s5, 3, v55
    dd 0xd44d0006, 0x02026e82    ; 0336c: v_cmp_ne_u32_e64 s6, 2, v55
    dd 0xd44d0007, 0x02026e81    ; 03374: v_cmp_ne_u32_e64 s7, 1, v55
    dd 0xd44d0008, 0x02026e80    ; 0337c: v_cmp_ne_u32_e64 s8, 0, v55
    dd 0xd44d0009, 0x02026e8b    ; 03384: v_cmp_ne_u32_e64 s9, 11, v55
    dd 0xd44d000a, 0x02026e8a    ; 0338c: v_cmp_ne_u32_e64 s10, 10, v55
    dd 0xd44d000b, 0x02026e89    ; 03394: v_cmp_ne_u32_e64 s11, 9, v55
    dd 0xd44d000c, 0x02026e88    ; 0339c: v_cmp_ne_u32_e64 s12, 8, v55
    dd 0x025656ff, 0xff800000    ; 033a4: v_cndmask_b32_e32 v43, 0xff800000, v43, vcc_lo
    dd 0xd501002a, 0x000a54ff, 0xff800000    ; 033ac: v_cndmask_b32_e64 v42, 0xff800000, v42, s2
    dd 0xd5010023, 0x000e46ff, 0xff800000    ; 033b8: v_cndmask_b32_e64 v35, 0xff800000, v35, s3
    dd 0xd5010022, 0x001244ff, 0xff800000    ; 033c4: v_cndmask_b32_e64 v34, 0xff800000, v34, s4
    dd 0xd501001f, 0x00163eff, 0xff800000    ; 033d0: v_cndmask_b32_e64 v31, 0xff800000, v31, s5
    dd 0xd501001e, 0x001a3cff, 0xff800000    ; 033dc: v_cndmask_b32_e64 v30, 0xff800000, v30, s6
    dd 0xd501001d, 0x001e3aff, 0xff800000    ; 033e8: v_cndmask_b32_e64 v29, 0xff800000, v29, s7
    dd 0xd501001c, 0x002238ff, 0xff800000    ; 033f4: v_cndmask_b32_e64 v28, 0xff800000, v28, s8
    dd 0xd5010027, 0x00264eff, 0xff800000    ; 03400: v_cndmask_b32_e64 v39, 0xff800000, v39, s9
    dd 0xd5010026, 0x002a4cff, 0xff800000    ; 0340c: v_cndmask_b32_e64 v38, 0xff800000, v38, s10
    dd 0xd5010021, 0x002e42ff, 0xff800000    ; 03418: v_cndmask_b32_e64 v33, 0xff800000, v33, s11
    dd 0xd5010020, 0x003240ff, 0xff800000    ; 03424: v_cndmask_b32_e64 v32, 0xff800000, v32, s12
    dd 0xd62a0025, 0x047a3b1c    ; 03430: v_max3_num_f32 v37, v28, v29, v30
    dd 0xd62a0037, 0x04aa4722    ; 03438: v_max3_num_f32 v55, v34, v35, v42
    dd 0xbf870113    ; 03440: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd62a003b, 0x049a4320    ; 03444: v_max3_num_f32 v59, v32, v33, v38
    dd 0xd62a0025, 0x04de3f25    ; 0344c: v_max3_num_f32 v37, v37, v31, v55
    dd 0xbf870091    ; 03454: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd62a0025, 0x04ee5725    ; 03458: v_max3_num_f32 v37, v37, v43, v59
    dd 0x2c4a4f25    ; 03460: v_max_num_f32_e32 v37, v37, v39
    dd 0x8c7e0d7e    ; 03464: s_or_b32 exec_lo, exec_lo, s13
    dd 0xbf870001    ; 03468: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7e6e02fa, 0xff016125    ; 0346c: v_mov_b32_dpp v55, v37 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0x7c940237    ; 03474: v_cmp_eq_u32_e32 vcc_lo, s55, v1
    dd 0xd44d0002, 0x02026c80    ; 03478: v_cmp_ne_u32_e64 s2, 0, v54
    dd 0xd44d0003, 0x02026c81    ; 03480: v_cmp_ne_u32_e64 s3, 1, v54
    dd 0xd44d0004, 0x02026c82    ; 03488: v_cmp_ne_u32_e64 s4, 2, v54
    dd 0xd44d0005, 0x02026c83    ; 03490: v_cmp_ne_u32_e64 s5, 3, v54
    dd 0xd44d0006, 0x02026c84    ; 03498: v_cmp_ne_u32_e64 s6, 4, v54
    dd 0xd44d0007, 0x02026c85    ; 034a0: v_cmp_ne_u32_e64 s7, 5, v54
    dd 0xd44d0008, 0x02026c86    ; 034a8: v_cmp_ne_u32_e64 s8, 6, v54
    dd 0xd44d0009, 0x02026c87    ; 034b0: v_cmp_ne_u32_e64 s9, 7, v54
    dd 0xd44d000a, 0x02026c88    ; 034b8: v_cmp_ne_u32_e64 s10, 8, v54
    dd 0xd44d000b, 0x02026c89    ; 034c0: v_cmp_ne_u32_e64 s11, 9, v54
    dd 0xd44d000c, 0x02026c8a    ; 034c8: v_cmp_ne_u32_e64 s12, 10, v54
    dd 0xd44d000d, 0x02026c8b    ; 034d0: v_cmp_ne_u32_e64 s13, 11, v54
    dd 0xd5010036, 0x000a64ff, 0xff800000    ; 034d8: v_cndmask_b32_e64 v54, 0xff800000, v50, s2
    dd 0xd501003b, 0x000e66ff, 0xff800000    ; 034e4: v_cndmask_b32_e64 v59, 0xff800000, v51, s3
    dd 0xd501003c, 0x001260ff, 0xff800000    ; 034f0: v_cndmask_b32_e64 v60, 0xff800000, v48, s4
    dd 0xd501003d, 0x001662ff, 0xff800000    ; 034fc: v_cndmask_b32_e64 v61, 0xff800000, v49, s5
    dd 0xd501003e, 0x001a6aff, 0xff800000    ; 03508: v_cndmask_b32_e64 v62, 0xff800000, v53, s6
    dd 0xd501003f, 0x001e68ff, 0xff800000    ; 03514: v_cndmask_b32_e64 v63, 0xff800000, v52, s7
    dd 0xd5010040, 0x002252ff, 0xff800000    ; 03520: v_cndmask_b32_e64 v64, 0xff800000, v41, s8
    dd 0xd5010041, 0x002650ff, 0xff800000    ; 0352c: v_cndmask_b32_e64 v65, 0xff800000, v40, s9
    dd 0xd5010042, 0x002a58ff, 0xff800000    ; 03538: v_cndmask_b32_e64 v66, 0xff800000, v44, s10
    dd 0xd5010043, 0x002e5aff, 0xff800000    ; 03544: v_cndmask_b32_e64 v67, 0xff800000, v45, s11
    dd 0xd5010044, 0x00325cff, 0xff800000    ; 03550: v_cndmask_b32_e64 v68, 0xff800000, v46, s12
    dd 0xd5010045, 0x00365eff, 0xff800000    ; 0355c: v_cndmask_b32_e64 v69, 0xff800000, v47, s13
    dd 0xca926f25, 0x37288328    ; 03568: v_dual_max_num_f32 v55, v37, v55 :: v_dual_cndmask_b32 v40, v40, v65
    dd 0xca528129, 0x29347f34    ; 03570: v_dual_cndmask_b32 v41, v41, v64 :: v_dual_cndmask_b32 v52, v52, v63
    dd 0x026a7d35    ; 03578: v_cndmask_b32_e32 v53, v53, v62, vcc_lo
    dd 0xbf8701d3    ; 0357c: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_4) | instid1(VALU_DEP_3)
    dd 0x7e7c02fa, 0xff016237    ; 03580: v_mov_b32_dpp v62, v55 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xca527b31, 0x31307930    ; 03588: v_dual_cndmask_b32 v49, v49, v61 :: v_dual_cndmask_b32 v48, v48, v60
    dd 0xca527733, 0x33326d32    ; 03590: v_dual_cndmask_b32 v51, v51, v59 :: v_dual_cndmask_b32 v50, v50, v54
    dd 0xca528b2f, 0x2f2e892e    ; 03598: v_dual_cndmask_b32 v47, v47, v69 :: v_dual_cndmask_b32 v46, v46, v68
    dd 0xca52872d, 0x2d2c852c    ; 035a0: v_dual_cndmask_b32 v45, v45, v67 :: v_dual_cndmask_b32 v44, v44, v66
    dd 0xd62a0036, 0x04c26732    ; 035a8: v_max3_num_f32 v54, v50, v51, v48
    dd 0xd62a003b, 0x04a66935    ; 035b0: v_max3_num_f32 v59, v53, v52, v41
    dd 0x2c6e7d37    ; 035b8: v_max_num_f32_e32 v55, v55, v62
    dd 0xbf870194    ; 035bc: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd62a003c, 0x04ba5b2c    ; 035c0: v_max3_num_f32 v60, v44, v45, v46
    dd 0xd62a0036, 0x04ee6336    ; 035c8: v_max3_num_f32 v54, v54, v49, v59
    dd 0xbf870113    ; 035d0: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x7e7602fa, 0xff016437    ; 035d4: v_mov_b32_dpp v59, v55 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xd62a0036, 0x04f25136    ; 035dc: v_max3_num_f32 v54, v54, v40, v60
    dd 0xbf870112    ; 035e4: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x2c6e7737    ; 035e8: v_max_num_f32_e32 v55, v55, v59
    dd 0x2c6c5f36    ; 035ec: v_max_num_f32_e32 v54, v54, v47
    dd 0xbf870112    ; 035f0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x7e7602fa, 0xff016837    ; 035f4: v_mov_b32_dpp v59, v55 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0x7e7802fa, 0xff016136    ; 035fc: v_mov_b32_dpp v60, v54 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf8700c1    ; 03604: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_1)
    dd 0xca947737, 0x373c7936    ; 03608: v_dual_max_num_f32 v55, v55, v59 :: v_dual_max_num_f32 v60, v54, v60
    dd 0xbf880f9f    ; 03610: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x3b003724    ; 03614: ds_bpermute_b32 v59, v36, v55
    dd 0x7e7a02fa, 0xff01623c    ; 0361c: v_mov_b32_dpp v61, v60 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0x2c787b3c    ; 03624: v_max_num_f32_e32 v60, v60, v61
    dd 0xbf870091    ; 03628: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x7e7a02fa, 0xff01643c    ; 0362c: v_mov_b32_dpp v61, v60 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0x2c787b3c    ; 03634: v_max_num_f32_e32 v60, v60, v61
    dd 0xbf870091    ; 03638: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x7e7a02fa, 0xff01683c    ; 0363c: v_mov_b32_dpp v61, v60 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0x2c787b3c    ; 03644: v_max_num_f32_e32 v60, v60, v61
    dd 0xbf880f9f    ; 03648: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x3d003c24    ; 0364c: ds_bpermute_b32 v61, v36, v60
    dd 0xbfc60000    ; 03654: s_wait_dscnt 0x0
    dd 0x2c787b3c    ; 03658: v_max_num_f32_e32 v60, v60, v61
    dd 0xbf870001    ; 0365c: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd412000d, 0x02027936    ; 03660: v_cmp_eq_f32_e64 s13, v54, v60
    dd 0xd412000c, 0x0202792f    ; 03668: v_cmp_eq_f32_e64 s12, v47, v60
    dd 0xd412000b, 0x0202792e    ; 03670: v_cmp_eq_f32_e64 s11, v46, v60
    dd 0xd412000a, 0x0202792d    ; 03678: v_cmp_eq_f32_e64 s10, v45, v60
    dd 0xd4120009, 0x0202792c    ; 03680: v_cmp_eq_f32_e64 s9, v44, v60
    dd 0xd4120008, 0x02027928    ; 03688: v_cmp_eq_f32_e64 s8, v40, v60
    dd 0xd4120007, 0x02027929    ; 03690: v_cmp_eq_f32_e64 s7, v41, v60
    dd 0xd4120006, 0x02027934    ; 03698: v_cmp_eq_f32_e64 s6, v52, v60
    dd 0xd4120005, 0x02027935    ; 036a0: v_cmp_eq_f32_e64 s5, v53, v60
    dd 0xd4120004, 0x02027931    ; 036a8: v_cmp_eq_f32_e64 s4, v49, v60
    dd 0xd4120003, 0x02027930    ; 036b0: v_cmp_eq_f32_e64 s3, v48, v60
    dd 0xd4120002, 0x02027933    ; 036b8: v_cmp_eq_f32_e64 s2, v51, v60
    dd 0x7c247932    ; 036c0: v_cmp_eq_f32_e32 vcc_lo, v50, v60
    dd 0xd5010036, 0x00311680    ; 036c4: v_cndmask_b32_e64 v54, 0, 11, s12
    dd 0xbe8f080d    ; 036cc: s_ctz_i32_b32 s15, s13
    dd 0xbf07800d    ; 036d0: s_cmp_lg_u32 s13, 0
    dd 0x9841800f    ; 036d4: s_cselect_b32 s65, s15, 0
    dd 0xbf8704a1    ; 036d8: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xd5010036, 0x002d1536    ; 036dc: v_cndmask_b32_e64 v54, v54, 10, s11
    dd 0x810ec10d    ; 036e4: s_add_co_i32 s14, s13, -1
    dd 0x8b0e0e0d    ; 036e8: s_and_b32 s14, s13, s14
    dd 0xbf870091    ; 036ec: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010036, 0x00291336    ; 036f0: v_cndmask_b32_e64 v54, v54, 9, s10
    dd 0xd5010036, 0x00251136    ; 036f8: v_cndmask_b32_e64 v54, v54, 8, s9
    dd 0xbf870091    ; 03700: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010036, 0x00210f36    ; 03704: v_cndmask_b32_e64 v54, v54, 7, s8
    dd 0xd5010036, 0x001d0d36    ; 0370c: v_cndmask_b32_e64 v54, v54, 6, s7
    dd 0xbf870091    ; 03714: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010036, 0x00190b36    ; 03718: v_cndmask_b32_e64 v54, v54, 5, s6
    dd 0xd5010036, 0x00150936    ; 03720: v_cndmask_b32_e64 v54, v54, 4, s5
    dd 0xbf870091    ; 03728: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010036, 0x00110736    ; 0372c: v_cndmask_b32_e64 v54, v54, 3, s4
    dd 0xd5010036, 0x000d0536    ; 03734: v_cndmask_b32_e64 v54, v54, 2, s3
    dd 0xbf870091    ; 0373c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010036, 0x00090336    ; 03740: v_cndmask_b32_e64 v54, v54, 1, s2
    dd 0xd5010036, 0x01a90136    ; 03748: v_cndmask_b32_e64 v54, v54, 0, vcc_lo
    dd 0xbf88ff83    ; 03750: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870091    ; 03754: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf452085, 0x00360083, 0x3d40363c    ; 03758: v_dual_lshlrev_b32 v60, 5, v54 :: v_dual_bitop2_b32 v61, 3, v54 bitop3:0x40
    dd 0x367878ff, 0x7fffff80    ; 03764: v_and_b32_e32 v60, 0x7fffff80, v60
    dd 0xbf870001    ; 0376c: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd658003c, 0x04ea793d    ; 03770: v_or3_b32 v60, v61, v60, v58
    dd 0xbfa10025    ; 03778: s_cbranch_scc0 37
    dd 0xbf870091    ; 0377c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003d, 0x003678ff, 0x7fffffff    ; 03780: v_cndmask_b32_e64 v61, 0x7fffffff, v60, s13
    dd 0x7e7c02fa, 0xff01613d    ; 0378c: v_mov_b32_dpp v62, v61 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 03794: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x227a7d3d    ; 03798: v_min_i32_e32 v61, v61, v62
    dd 0x7e7c02fa, 0xff01623d    ; 0379c: v_mov_b32_dpp v62, v61 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 037a4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x227a7d3d    ; 037a8: v_min_i32_e32 v61, v61, v62
    dd 0x7e7c02fa, 0xff01643d    ; 037ac: v_mov_b32_dpp v62, v61 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 037b4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x227a7d3d    ; 037b8: v_min_i32_e32 v61, v61, v62
    dd 0x7e7c02fa, 0xff01683d    ; 037bc: v_mov_b32_dpp v62, v61 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf8700d1    ; 037c4: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_4) | instid1(VALU_DEP_1)
    dd 0x227a7d3d    ; 037c8: v_min_i32_e32 v61, v61, v62
    dd 0xbf880f9f    ; 037cc: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x3e003d24    ; 037d0: ds_bpermute_b32 v62, v36, v61
    dd 0xbfc60000    ; 037d8: s_wait_dscnt 0x0
    dd 0x227a7d3d    ; 037dc: v_min_i32_e32 v61, v61, v62
    dd 0xd44a000e, 0x02027b3c    ; 037e0: v_cmp_eq_u32_e64 s14, v60, v61
    dd 0x8b0d0e0d    ; 037e8: s_and_b32 s13, s13, s14
    dd 0xbf88ff83    ; 037ec: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd501003d, 0x00350280    ; 037f0: v_cndmask_b32_e64 v61, 0, 1, s13
    dd 0xbf8704b1    ; 037f8: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xd44d000d, 0x02027a80    ; 037fc: v_cmp_ne_u32_e64 s13, 0, v61
    dd 0xbf06800d    ; 03804: s_cmp_eq_u32 s13, 0
    dd 0xbe8d080d    ; 03808: s_ctz_i32_b32 s13, s13
    dd 0x98410d0f    ; 0380c: s_cselect_b32 s65, s15, s13
    dd 0x2c6e7737    ; 03810: v_max_num_f32_e32 v55, v55, v59
    dd 0xd501003b, 0x00323710    ; 03814: v_cndmask_b32_e64 v59, v16, v27, s12
    dd 0xbf870193    ; 0381c: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd760003b, 0x0200833c    ; 03820: v_readlane_b32 s59, v60, s65
    dd 0xd4120017, 0x02026f25    ; 03828: v_cmp_eq_f32_e64 s23, v37, v55
    dd 0xbf870003    ; 03830: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd501003b, 0x002e353b    ; 03834: v_cndmask_b32_e64 v59, v59, v26, s11
    dd 0xd4120016, 0x02026f27    ; 0383c: v_cmp_eq_f32_e64 s22, v39, v55
    dd 0xd412000b, 0x02026f26    ; 03844: v_cmp_eq_f32_e64 s11, v38, v55
    dd 0xd412000c, 0x02026f21    ; 0384c: v_cmp_eq_f32_e64 s12, v33, v55
    dd 0xd412000d, 0x02026f20    ; 03854: v_cmp_eq_f32_e64 s13, v32, v55
    dd 0xd412000e, 0x02026f2b    ; 0385c: v_cmp_eq_f32_e64 s14, v43, v55
    dd 0xd412000f, 0x02026f2a    ; 03864: v_cmp_eq_f32_e64 s15, v42, v55
    dd 0xd4120010, 0x02026f23    ; 0386c: v_cmp_eq_f32_e64 s16, v35, v55
    dd 0xd4120011, 0x02026f22    ; 03874: v_cmp_eq_f32_e64 s17, v34, v55
    dd 0xd4120012, 0x02026f1f    ; 0387c: v_cmp_eq_f32_e64 s18, v31, v55
    dd 0xd4120013, 0x02026f1e    ; 03884: v_cmp_eq_f32_e64 s19, v30, v55
    dd 0xd4120014, 0x02026f1d    ; 0388c: v_cmp_eq_f32_e64 s20, v29, v55
    dd 0xd4120015, 0x02026f1c    ; 03894: v_cmp_eq_f32_e64 s21, v28, v55
    dd 0xd5010037, 0x002a333b    ; 0389c: v_cndmask_b32_e64 v55, v59, v25, s10
    dd 0xd501003b, 0x00591680    ; 038a4: v_cndmask_b32_e64 v59, 0, 11, s22
    dd 0xbe8a0817    ; 038ac: s_ctz_i32_b32 s10, s23
    dd 0xbf078017    ; 038b0: s_cmp_lg_u32 s23, 0
    dd 0xbf870112    ; 038b4: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010037, 0x00263137    ; 038b8: v_cndmask_b32_e64 v55, v55, v24, s9
    dd 0xd501003b, 0x002d153b    ; 038c0: v_cndmask_b32_e64 v59, v59, 10, s11
    dd 0x9809800a    ; 038c8: s_cselect_b32 s9, s10, 0
    dd 0x8137c117    ; 038cc: s_add_co_i32 s55, s23, -1
    dd 0xbf870112    ; 038d0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010037, 0x00222f37    ; 038d4: v_cndmask_b32_e64 v55, v55, v23, s8
    dd 0xd501003b, 0x0031133b    ; 038dc: v_cndmask_b32_e64 v59, v59, 9, s12
    dd 0x8b083717    ; 038e4: s_and_b32 s8, s23, s55
    dd 0xbf870112    ; 038e8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010037, 0x001e2d37    ; 038ec: v_cndmask_b32_e64 v55, v55, v22, s7
    dd 0xd501003b, 0x0035113b    ; 038f4: v_cndmask_b32_e64 v59, v59, 8, s13
    dd 0xbf870112    ; 038fc: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010037, 0x001a2b37    ; 03900: v_cndmask_b32_e64 v55, v55, v21, s6
    dd 0xd501003b, 0x00390f3b    ; 03908: v_cndmask_b32_e64 v59, v59, 7, s14
    dd 0xbf870112    ; 03910: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010037, 0x00162937    ; 03914: v_cndmask_b32_e64 v55, v55, v20, s5
    dd 0xd501003b, 0x003d0d3b    ; 0391c: v_cndmask_b32_e64 v59, v59, 6, s15
    dd 0xbf870112    ; 03924: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010037, 0x00122737    ; 03928: v_cndmask_b32_e64 v55, v55, v19, s4
    dd 0xd501003b, 0x00410b3b    ; 03930: v_cndmask_b32_e64 v59, v59, 5, s16
    dd 0xbf870112    ; 03938: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010037, 0x000e2537    ; 0393c: v_cndmask_b32_e64 v55, v55, v18, s3
    dd 0xd501003b, 0x0045093b    ; 03944: v_cndmask_b32_e64 v59, v59, 4, s17
    dd 0xbf870112    ; 0394c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010037, 0x000a2337    ; 03950: v_cndmask_b32_e64 v55, v55, v17, s2
    dd 0xd501003b, 0x0049073b    ; 03958: v_cndmask_b32_e64 v59, v59, 3, s18
    dd 0xbf870112    ; 03960: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x026e2137    ; 03964: v_cndmask_b32_e32 v55, v55, v16, vcc_lo
    dd 0xd501003b, 0x004d053b    ; 03968: v_cndmask_b32_e64 v59, v59, 2, s19
    dd 0xbf870112    ; 03970: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd760003e, 0x02008337    ; 03974: v_readlane_b32 s62, v55, s65
    dd 0xd5010037, 0x0051033b    ; 0397c: v_cndmask_b32_e64 v55, v59, 1, s20
    dd 0xbf870091    ; 03984: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010037, 0x00550137    ; 03988: v_cndmask_b32_e64 v55, v55, 0, s21
    dd 0xcf452085, 0x00370083, 0x3c40373b    ; 03990: v_dual_lshlrev_b32 v59, 5, v55 :: v_dual_bitop2_b32 v60, 3, v55 bitop3:0x40
    dd 0xbf870091    ; 0399c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x367676ff, 0x7fffff80    ; 039a0: v_and_b32_e32 v59, 0x7fffff80, v59
    dd 0xd658003b, 0x04ea773c    ; 039a8: v_or3_b32 v59, v60, v59, v58
    dd 0xbfa10023    ; 039b0: s_cbranch_scc0 35
    dd 0xbf870091    ; 039b4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003c, 0x005e76ff, 0x7fffffff    ; 039b8: v_cndmask_b32_e64 v60, 0x7fffffff, v59, s23
    dd 0x7e7a02fa, 0xff01613c    ; 039c4: v_mov_b32_dpp v61, v60 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 039cc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x22787b3c    ; 039d0: v_min_i32_e32 v60, v60, v61
    dd 0x7e7a02fa, 0xff01623c    ; 039d4: v_mov_b32_dpp v61, v60 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 039dc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x22787b3c    ; 039e0: v_min_i32_e32 v60, v60, v61
    dd 0x7e7a02fa, 0xff01643c    ; 039e4: v_mov_b32_dpp v61, v60 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 039ec: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x22787b3c    ; 039f0: v_min_i32_e32 v60, v60, v61
    dd 0x7e7a02fa, 0xff01683c    ; 039f4: v_mov_b32_dpp v61, v60 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf8700d1    ; 039fc: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_4) | instid1(VALU_DEP_1)
    dd 0x22787b3c    ; 03a00: v_min_i32_e32 v60, v60, v61
    dd 0xbf880f9f    ; 03a04: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x3d003c24    ; 03a08: ds_bpermute_b32 v61, v36, v60
    dd 0xbfc60000    ; 03a10: s_wait_dscnt 0x0
    dd 0x22787b3c    ; 03a14: v_min_i32_e32 v60, v60, v61
    dd 0x7c94793b    ; 03a18: v_cmp_eq_u32_e32 vcc_lo, v59, v60
    dd 0x8b026a17    ; 03a1c: s_and_b32 s2, s23, vcc_lo
    dd 0xbf88ff83    ; 03a20: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd501003c, 0x00090280    ; 03a24: v_cndmask_b32_e64 v60, 0, 1, s2
    dd 0xbf8704b1    ; 03a2c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0x7c9a7880    ; 03a30: v_cmp_ne_u32_e32 vcc_lo, 0, v60
    dd 0xbf06806a    ; 03a34: s_cmp_eq_u32 vcc_lo, 0
    dd 0xbe82086a    ; 03a38: s_ctz_i32_b32 s2, vcc_lo
    dd 0x9809020a    ; 03a3c: s_cselect_b32 s9, s10, s2
    dd 0xd501003c, 0x005a1b02    ; 03a40: v_cndmask_b32_e64 v60, v2, v13, s22
    dd 0xbf870112    ; 03a48: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd7600040, 0x0200133b    ; 03a4c: v_readlane_b32 s64, v59, s9
    dd 0xd501003b, 0x002e193c    ; 03a54: v_cndmask_b32_e64 v59, v60, v12, s11
    dd 0xbf870091    ; 03a5c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003b, 0x0032173b    ; 03a60: v_cndmask_b32_e64 v59, v59, v11, s12
    dd 0xd501003b, 0x0036153b    ; 03a68: v_cndmask_b32_e64 v59, v59, v10, s13
    dd 0xbf870091    ; 03a70: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003b, 0x003a133b    ; 03a74: v_cndmask_b32_e64 v59, v59, v9, s14
    dd 0xd501003b, 0x003e113b    ; 03a7c: v_cndmask_b32_e64 v59, v59, v8, s15
    dd 0xbf870091    ; 03a84: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003b, 0x00420f3b    ; 03a88: v_cndmask_b32_e64 v59, v59, v7, s16
    dd 0xd501003b, 0x00460d3b    ; 03a90: v_cndmask_b32_e64 v59, v59, v6, s17
    dd 0xbf870091    ; 03a98: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003b, 0x004a0b3b    ; 03a9c: v_cndmask_b32_e64 v59, v59, v5, s18
    dd 0xd501003b, 0x004e093b    ; 03aa4: v_cndmask_b32_e64 v59, v59, v4, s19
    dd 0xbf870091    ; 03aac: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003b, 0x0052073b    ; 03ab0: v_cndmask_b32_e64 v59, v59, v3, s20
    dd 0xd501003b, 0x0056053b    ; 03ab8: v_cndmask_b32_e64 v59, v59, v2, s21
    dd 0xbf870001    ; 03ac0: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd7600037, 0x0200133b    ; 03ac4: v_readlane_b32 s55, v59, s9
    dd 0xbe8d007e    ; 03acc: s_mov_b32 s13, exec_lo
    dd 0x7d940209    ; 03ad0: v_cmpx_eq_u32_e32 s9, v1
    dd 0xbfa50047    ; 03ad4: s_cbranch_execz 71
    dd 0x7c9a6e87    ; 03ad8: v_cmp_ne_u32_e32 vcc_lo, 7, v55
    dd 0xd44d0002, 0x02026e86    ; 03adc: v_cmp_ne_u32_e64 s2, 6, v55
    dd 0xd44d0003, 0x02026e85    ; 03ae4: v_cmp_ne_u32_e64 s3, 5, v55
    dd 0xd44d0004, 0x02026e84    ; 03aec: v_cmp_ne_u32_e64 s4, 4, v55
    dd 0xd44d0005, 0x02026e83    ; 03af4: v_cmp_ne_u32_e64 s5, 3, v55
    dd 0xd44d0006, 0x02026e82    ; 03afc: v_cmp_ne_u32_e64 s6, 2, v55
    dd 0xd44d0007, 0x02026e81    ; 03b04: v_cmp_ne_u32_e64 s7, 1, v55
    dd 0xd44d0008, 0x02026e80    ; 03b0c: v_cmp_ne_u32_e64 s8, 0, v55
    dd 0xd44d0009, 0x02026e8b    ; 03b14: v_cmp_ne_u32_e64 s9, 11, v55
    dd 0xd44d000a, 0x02026e8a    ; 03b1c: v_cmp_ne_u32_e64 s10, 10, v55
    dd 0xd44d000b, 0x02026e89    ; 03b24: v_cmp_ne_u32_e64 s11, 9, v55
    dd 0xd44d000c, 0x02026e88    ; 03b2c: v_cmp_ne_u32_e64 s12, 8, v55
    dd 0x025656ff, 0xff800000    ; 03b34: v_cndmask_b32_e32 v43, 0xff800000, v43, vcc_lo
    dd 0xd501002a, 0x000a54ff, 0xff800000    ; 03b3c: v_cndmask_b32_e64 v42, 0xff800000, v42, s2
    dd 0xd5010023, 0x000e46ff, 0xff800000    ; 03b48: v_cndmask_b32_e64 v35, 0xff800000, v35, s3
    dd 0xd5010022, 0x001244ff, 0xff800000    ; 03b54: v_cndmask_b32_e64 v34, 0xff800000, v34, s4
    dd 0xd501001f, 0x00163eff, 0xff800000    ; 03b60: v_cndmask_b32_e64 v31, 0xff800000, v31, s5
    dd 0xd501001e, 0x001a3cff, 0xff800000    ; 03b6c: v_cndmask_b32_e64 v30, 0xff800000, v30, s6
    dd 0xd501001d, 0x001e3aff, 0xff800000    ; 03b78: v_cndmask_b32_e64 v29, 0xff800000, v29, s7
    dd 0xd501001c, 0x002238ff, 0xff800000    ; 03b84: v_cndmask_b32_e64 v28, 0xff800000, v28, s8
    dd 0xd5010027, 0x00264eff, 0xff800000    ; 03b90: v_cndmask_b32_e64 v39, 0xff800000, v39, s9
    dd 0xd5010026, 0x002a4cff, 0xff800000    ; 03b9c: v_cndmask_b32_e64 v38, 0xff800000, v38, s10
    dd 0xd5010021, 0x002e42ff, 0xff800000    ; 03ba8: v_cndmask_b32_e64 v33, 0xff800000, v33, s11
    dd 0xd5010020, 0x003240ff, 0xff800000    ; 03bb4: v_cndmask_b32_e64 v32, 0xff800000, v32, s12
    dd 0xd62a0025, 0x047a3b1c    ; 03bc0: v_max3_num_f32 v37, v28, v29, v30
    dd 0xd62a0037, 0x04aa4722    ; 03bc8: v_max3_num_f32 v55, v34, v35, v42
    dd 0xbf870113    ; 03bd0: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd62a003b, 0x049a4320    ; 03bd4: v_max3_num_f32 v59, v32, v33, v38
    dd 0xd62a0025, 0x04de3f25    ; 03bdc: v_max3_num_f32 v37, v37, v31, v55
    dd 0xbf870091    ; 03be4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd62a0025, 0x04ee5725    ; 03be8: v_max3_num_f32 v37, v37, v43, v59
    dd 0x2c4a4f25    ; 03bf0: v_max_num_f32_e32 v37, v37, v39
    dd 0x8c7e0d7e    ; 03bf4: s_or_b32 exec_lo, exec_lo, s13
    dd 0xbf870001    ; 03bf8: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7e6e02fa, 0xff016125    ; 03bfc: v_mov_b32_dpp v55, v37 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0x7c940241    ; 03c04: v_cmp_eq_u32_e32 vcc_lo, s65, v1
    dd 0xd44d0002, 0x02026c80    ; 03c08: v_cmp_ne_u32_e64 s2, 0, v54
    dd 0xd44d0003, 0x02026c81    ; 03c10: v_cmp_ne_u32_e64 s3, 1, v54
    dd 0xd44d0004, 0x02026c82    ; 03c18: v_cmp_ne_u32_e64 s4, 2, v54
    dd 0xd44d0005, 0x02026c83    ; 03c20: v_cmp_ne_u32_e64 s5, 3, v54
    dd 0xd44d0006, 0x02026c84    ; 03c28: v_cmp_ne_u32_e64 s6, 4, v54
    dd 0xd44d0007, 0x02026c85    ; 03c30: v_cmp_ne_u32_e64 s7, 5, v54
    dd 0xd44d0008, 0x02026c86    ; 03c38: v_cmp_ne_u32_e64 s8, 6, v54
    dd 0xd44d0009, 0x02026c87    ; 03c40: v_cmp_ne_u32_e64 s9, 7, v54
    dd 0xd44d000a, 0x02026c88    ; 03c48: v_cmp_ne_u32_e64 s10, 8, v54
    dd 0xd44d000b, 0x02026c89    ; 03c50: v_cmp_ne_u32_e64 s11, 9, v54
    dd 0xd44d000c, 0x02026c8a    ; 03c58: v_cmp_ne_u32_e64 s12, 10, v54
    dd 0xd44d000d, 0x02026c8b    ; 03c60: v_cmp_ne_u32_e64 s13, 11, v54
    dd 0xd5010036, 0x000a64ff, 0xff800000    ; 03c68: v_cndmask_b32_e64 v54, 0xff800000, v50, s2
    dd 0xd501003b, 0x000e66ff, 0xff800000    ; 03c74: v_cndmask_b32_e64 v59, 0xff800000, v51, s3
    dd 0xd501003c, 0x001260ff, 0xff800000    ; 03c80: v_cndmask_b32_e64 v60, 0xff800000, v48, s4
    dd 0xd501003d, 0x001662ff, 0xff800000    ; 03c8c: v_cndmask_b32_e64 v61, 0xff800000, v49, s5
    dd 0xd501003e, 0x001a6aff, 0xff800000    ; 03c98: v_cndmask_b32_e64 v62, 0xff800000, v53, s6
    dd 0xd501003f, 0x001e68ff, 0xff800000    ; 03ca4: v_cndmask_b32_e64 v63, 0xff800000, v52, s7
    dd 0xd5010040, 0x002252ff, 0xff800000    ; 03cb0: v_cndmask_b32_e64 v64, 0xff800000, v41, s8
    dd 0xd5010041, 0x002650ff, 0xff800000    ; 03cbc: v_cndmask_b32_e64 v65, 0xff800000, v40, s9
    dd 0xd5010042, 0x002a58ff, 0xff800000    ; 03cc8: v_cndmask_b32_e64 v66, 0xff800000, v44, s10
    dd 0xd5010043, 0x002e5aff, 0xff800000    ; 03cd4: v_cndmask_b32_e64 v67, 0xff800000, v45, s11
    dd 0xd5010044, 0x00325cff, 0xff800000    ; 03ce0: v_cndmask_b32_e64 v68, 0xff800000, v46, s12
    dd 0xd5010045, 0x00365eff, 0xff800000    ; 03cec: v_cndmask_b32_e64 v69, 0xff800000, v47, s13
    dd 0xca926f25, 0x37288328    ; 03cf8: v_dual_max_num_f32 v55, v37, v55 :: v_dual_cndmask_b32 v40, v40, v65
    dd 0xca528129, 0x29347f34    ; 03d00: v_dual_cndmask_b32 v41, v41, v64 :: v_dual_cndmask_b32 v52, v52, v63
    dd 0x026a7d35    ; 03d08: v_cndmask_b32_e32 v53, v53, v62, vcc_lo
    dd 0xbf8701d3    ; 03d0c: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_4) | instid1(VALU_DEP_3)
    dd 0x7e7c02fa, 0xff016237    ; 03d10: v_mov_b32_dpp v62, v55 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xca527b31, 0x31307930    ; 03d18: v_dual_cndmask_b32 v49, v49, v61 :: v_dual_cndmask_b32 v48, v48, v60
    dd 0xca527733, 0x33326d32    ; 03d20: v_dual_cndmask_b32 v51, v51, v59 :: v_dual_cndmask_b32 v50, v50, v54
    dd 0xca528b2f, 0x2f2e892e    ; 03d28: v_dual_cndmask_b32 v47, v47, v69 :: v_dual_cndmask_b32 v46, v46, v68
    dd 0xca52872d, 0x2d36852c    ; 03d30: v_dual_cndmask_b32 v45, v45, v67 :: v_dual_cndmask_b32 v54, v44, v66
    dd 0xd62a002c, 0x04c26732    ; 03d38: v_max3_num_f32 v44, v50, v51, v48
    dd 0xd62a003b, 0x04a66935    ; 03d40: v_max3_num_f32 v59, v53, v52, v41
    dd 0x2c6e7d37    ; 03d48: v_max_num_f32_e32 v55, v55, v62
    dd 0xbf870194    ; 03d4c: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd62a003c, 0x04ba5b36    ; 03d50: v_max3_num_f32 v60, v54, v45, v46
    dd 0xd62a002c, 0x04ee632c    ; 03d58: v_max3_num_f32 v44, v44, v49, v59
    dd 0xbf870113    ; 03d60: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x7e7602fa, 0xff016437    ; 03d64: v_mov_b32_dpp v59, v55 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xd62a002c, 0x04f2512c    ; 03d6c: v_max3_num_f32 v44, v44, v40, v60
    dd 0xbf870112    ; 03d74: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x2c6e7737    ; 03d78: v_max_num_f32_e32 v55, v55, v59
    dd 0x2c585f2c    ; 03d7c: v_max_num_f32_e32 v44, v44, v47
    dd 0xbf870112    ; 03d80: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x7e7602fa, 0xff016837    ; 03d84: v_mov_b32_dpp v59, v55 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0x7e7802fa, 0xff01612c    ; 03d8c: v_mov_b32_dpp v60, v44 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf8700c1    ; 03d94: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_1)
    dd 0xca947737, 0x373c792c    ; 03d98: v_dual_max_num_f32 v55, v55, v59 :: v_dual_max_num_f32 v60, v44, v60
    dd 0xbf880f9f    ; 03da0: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x3b003724    ; 03da4: ds_bpermute_b32 v59, v36, v55
    dd 0x7e7a02fa, 0xff01623c    ; 03dac: v_mov_b32_dpp v61, v60 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0x2c787b3c    ; 03db4: v_max_num_f32_e32 v60, v60, v61
    dd 0xbf870091    ; 03db8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x7e7a02fa, 0xff01643c    ; 03dbc: v_mov_b32_dpp v61, v60 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0x2c787b3c    ; 03dc4: v_max_num_f32_e32 v60, v60, v61
    dd 0xbf870091    ; 03dc8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x7e7a02fa, 0xff01683c    ; 03dcc: v_mov_b32_dpp v61, v60 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0x2c787b3c    ; 03dd4: v_max_num_f32_e32 v60, v60, v61
    dd 0xbf880f9f    ; 03dd8: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x3d003c24    ; 03ddc: ds_bpermute_b32 v61, v36, v60
    dd 0xbfc60000    ; 03de4: s_wait_dscnt 0x0
    dd 0x2c787b3c    ; 03de8: v_max_num_f32_e32 v60, v60, v61
    dd 0xbf870001    ; 03dec: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd412000d, 0x0202792c    ; 03df0: v_cmp_eq_f32_e64 s13, v44, v60
    dd 0xd412000c, 0x0202792f    ; 03df8: v_cmp_eq_f32_e64 s12, v47, v60
    dd 0xd412000b, 0x0202792e    ; 03e00: v_cmp_eq_f32_e64 s11, v46, v60
    dd 0xd412000a, 0x0202792d    ; 03e08: v_cmp_eq_f32_e64 s10, v45, v60
    dd 0xd4120009, 0x02027936    ; 03e10: v_cmp_eq_f32_e64 s9, v54, v60
    dd 0xd4120008, 0x02027928    ; 03e18: v_cmp_eq_f32_e64 s8, v40, v60
    dd 0xd4120007, 0x02027929    ; 03e20: v_cmp_eq_f32_e64 s7, v41, v60
    dd 0xd4120006, 0x02027934    ; 03e28: v_cmp_eq_f32_e64 s6, v52, v60
    dd 0xd4120005, 0x02027935    ; 03e30: v_cmp_eq_f32_e64 s5, v53, v60
    dd 0xd4120004, 0x02027931    ; 03e38: v_cmp_eq_f32_e64 s4, v49, v60
    dd 0xd4120003, 0x02027930    ; 03e40: v_cmp_eq_f32_e64 s3, v48, v60
    dd 0xd4120002, 0x02027933    ; 03e48: v_cmp_eq_f32_e64 s2, v51, v60
    dd 0x7c247932    ; 03e50: v_cmp_eq_f32_e32 vcc_lo, v50, v60
    dd 0xd501002c, 0x00311680    ; 03e54: v_cndmask_b32_e64 v44, 0, 11, s12
    dd 0xbe8f080d    ; 03e5c: s_ctz_i32_b32 s15, s13
    dd 0xbf07800d    ; 03e60: s_cmp_lg_u32 s13, 0
    dd 0x984a800f    ; 03e64: s_cselect_b32 s74, s15, 0
    dd 0xbf8704a1    ; 03e68: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xd501002c, 0x002d152c    ; 03e6c: v_cndmask_b32_e64 v44, v44, 10, s11
    dd 0x810ec10d    ; 03e74: s_add_co_i32 s14, s13, -1
    dd 0x8b0e0e0d    ; 03e78: s_and_b32 s14, s13, s14
    dd 0xbf870091    ; 03e7c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501002c, 0x0029132c    ; 03e80: v_cndmask_b32_e64 v44, v44, 9, s10
    dd 0xd501002c, 0x0025112c    ; 03e88: v_cndmask_b32_e64 v44, v44, 8, s9
    dd 0xbf870091    ; 03e90: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501002c, 0x00210f2c    ; 03e94: v_cndmask_b32_e64 v44, v44, 7, s8
    dd 0xd501002c, 0x001d0d2c    ; 03e9c: v_cndmask_b32_e64 v44, v44, 6, s7
    dd 0xbf870091    ; 03ea4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501002c, 0x00190b2c    ; 03ea8: v_cndmask_b32_e64 v44, v44, 5, s6
    dd 0xd501002c, 0x0015092c    ; 03eb0: v_cndmask_b32_e64 v44, v44, 4, s5
    dd 0xbf870091    ; 03eb8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501002c, 0x0011072c    ; 03ebc: v_cndmask_b32_e64 v44, v44, 3, s4
    dd 0xd501002c, 0x000d052c    ; 03ec4: v_cndmask_b32_e64 v44, v44, 2, s3
    dd 0xbf870091    ; 03ecc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501002c, 0x0009032c    ; 03ed0: v_cndmask_b32_e64 v44, v44, 1, s2
    dd 0xd501002c, 0x01a9012c    ; 03ed8: v_cndmask_b32_e64 v44, v44, 0, vcc_lo
    dd 0xbf88ff83    ; 03ee0: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870091    ; 03ee4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf452085, 0x002c0083, 0x3d402c3c    ; 03ee8: v_dual_lshlrev_b32 v60, 5, v44 :: v_dual_bitop2_b32 v61, 3, v44 bitop3:0x40
    dd 0x367878ff, 0x7fffff80    ; 03ef4: v_and_b32_e32 v60, 0x7fffff80, v60
    dd 0xbf870001    ; 03efc: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd658003c, 0x04ea793d    ; 03f00: v_or3_b32 v60, v61, v60, v58
    dd 0xbfa10025    ; 03f08: s_cbranch_scc0 37
    dd 0xbf870091    ; 03f0c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003d, 0x003678ff, 0x7fffffff    ; 03f10: v_cndmask_b32_e64 v61, 0x7fffffff, v60, s13
    dd 0x7e7c02fa, 0xff01613d    ; 03f1c: v_mov_b32_dpp v62, v61 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 03f24: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x227a7d3d    ; 03f28: v_min_i32_e32 v61, v61, v62
    dd 0x7e7c02fa, 0xff01623d    ; 03f2c: v_mov_b32_dpp v62, v61 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 03f34: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x227a7d3d    ; 03f38: v_min_i32_e32 v61, v61, v62
    dd 0x7e7c02fa, 0xff01643d    ; 03f3c: v_mov_b32_dpp v62, v61 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 03f44: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x227a7d3d    ; 03f48: v_min_i32_e32 v61, v61, v62
    dd 0x7e7c02fa, 0xff01683d    ; 03f4c: v_mov_b32_dpp v62, v61 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf8700d1    ; 03f54: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_4) | instid1(VALU_DEP_1)
    dd 0x227a7d3d    ; 03f58: v_min_i32_e32 v61, v61, v62
    dd 0xbf880f9f    ; 03f5c: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x3e003d24    ; 03f60: ds_bpermute_b32 v62, v36, v61
    dd 0xbfc60000    ; 03f68: s_wait_dscnt 0x0
    dd 0x227a7d3d    ; 03f6c: v_min_i32_e32 v61, v61, v62
    dd 0xd44a000e, 0x02027b3c    ; 03f70: v_cmp_eq_u32_e64 s14, v60, v61
    dd 0x8b0d0e0d    ; 03f78: s_and_b32 s13, s13, s14
    dd 0xbf88ff83    ; 03f7c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd501003d, 0x00350280    ; 03f80: v_cndmask_b32_e64 v61, 0, 1, s13
    dd 0xbf8704b1    ; 03f88: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xd44d000d, 0x02027a80    ; 03f8c: v_cmp_ne_u32_e64 s13, 0, v61
    dd 0xbf06800d    ; 03f94: s_cmp_eq_u32 s13, 0
    dd 0xbe8d080d    ; 03f98: s_ctz_i32_b32 s13, s13
    dd 0x984a0d0f    ; 03f9c: s_cselect_b32 s74, s15, s13
    dd 0x2c6e7737    ; 03fa0: v_max_num_f32_e32 v55, v55, v59
    dd 0xd501003b, 0x00323710    ; 03fa4: v_cndmask_b32_e64 v59, v16, v27, s12
    dd 0xbf870193    ; 03fac: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd7600042, 0x0200953c    ; 03fb0: v_readlane_b32 s66, v60, s74
    dd 0xd4120017, 0x02026f25    ; 03fb8: v_cmp_eq_f32_e64 s23, v37, v55
    dd 0xbf870003    ; 03fc0: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd501003b, 0x002e353b    ; 03fc4: v_cndmask_b32_e64 v59, v59, v26, s11
    dd 0xd4120016, 0x02026f27    ; 03fcc: v_cmp_eq_f32_e64 s22, v39, v55
    dd 0xd412000b, 0x02026f26    ; 03fd4: v_cmp_eq_f32_e64 s11, v38, v55
    dd 0xd412000c, 0x02026f21    ; 03fdc: v_cmp_eq_f32_e64 s12, v33, v55
    dd 0xd412000d, 0x02026f20    ; 03fe4: v_cmp_eq_f32_e64 s13, v32, v55
    dd 0xd412000e, 0x02026f2b    ; 03fec: v_cmp_eq_f32_e64 s14, v43, v55
    dd 0xd412000f, 0x02026f2a    ; 03ff4: v_cmp_eq_f32_e64 s15, v42, v55
    dd 0xd4120010, 0x02026f23    ; 03ffc: v_cmp_eq_f32_e64 s16, v35, v55
    dd 0xd4120011, 0x02026f22    ; 04004: v_cmp_eq_f32_e64 s17, v34, v55
    dd 0xd4120012, 0x02026f1f    ; 0400c: v_cmp_eq_f32_e64 s18, v31, v55
    dd 0xd4120013, 0x02026f1e    ; 04014: v_cmp_eq_f32_e64 s19, v30, v55
    dd 0xd4120014, 0x02026f1d    ; 0401c: v_cmp_eq_f32_e64 s20, v29, v55
    dd 0xd4120015, 0x02026f1c    ; 04024: v_cmp_eq_f32_e64 s21, v28, v55
    dd 0xd5010037, 0x002a333b    ; 0402c: v_cndmask_b32_e64 v55, v59, v25, s10
    dd 0xd501003b, 0x00591680    ; 04034: v_cndmask_b32_e64 v59, 0, 11, s22
    dd 0xbe8a0817    ; 0403c: s_ctz_i32_b32 s10, s23
    dd 0xbf078017    ; 04040: s_cmp_lg_u32 s23, 0
    dd 0xbf870112    ; 04044: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010037, 0x00263137    ; 04048: v_cndmask_b32_e64 v55, v55, v24, s9
    dd 0xd501003b, 0x002d153b    ; 04050: v_cndmask_b32_e64 v59, v59, 10, s11
    dd 0x9809800a    ; 04058: s_cselect_b32 s9, s10, 0
    dd 0x8141c117    ; 0405c: s_add_co_i32 s65, s23, -1
    dd 0xbf870112    ; 04060: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010037, 0x00222f37    ; 04064: v_cndmask_b32_e64 v55, v55, v23, s8
    dd 0xd501003b, 0x0031133b    ; 0406c: v_cndmask_b32_e64 v59, v59, 9, s12
    dd 0x8b084117    ; 04074: s_and_b32 s8, s23, s65
    dd 0xbf870112    ; 04078: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010037, 0x001e2d37    ; 0407c: v_cndmask_b32_e64 v55, v55, v22, s7
    dd 0xd501003b, 0x0035113b    ; 04084: v_cndmask_b32_e64 v59, v59, 8, s13
    dd 0xbf870112    ; 0408c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010037, 0x001a2b37    ; 04090: v_cndmask_b32_e64 v55, v55, v21, s6
    dd 0xd501003b, 0x00390f3b    ; 04098: v_cndmask_b32_e64 v59, v59, 7, s14
    dd 0xbf870112    ; 040a0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010037, 0x00162937    ; 040a4: v_cndmask_b32_e64 v55, v55, v20, s5
    dd 0xd501003b, 0x003d0d3b    ; 040ac: v_cndmask_b32_e64 v59, v59, 6, s15
    dd 0xbf870112    ; 040b4: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010037, 0x00122737    ; 040b8: v_cndmask_b32_e64 v55, v55, v19, s4
    dd 0xd501003b, 0x00410b3b    ; 040c0: v_cndmask_b32_e64 v59, v59, 5, s16
    dd 0xbf870112    ; 040c8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010037, 0x000e2537    ; 040cc: v_cndmask_b32_e64 v55, v55, v18, s3
    dd 0xd501003b, 0x0045093b    ; 040d4: v_cndmask_b32_e64 v59, v59, 4, s17
    dd 0xbf870112    ; 040dc: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010037, 0x000a2337    ; 040e0: v_cndmask_b32_e64 v55, v55, v17, s2
    dd 0xd501003b, 0x0049073b    ; 040e8: v_cndmask_b32_e64 v59, v59, 3, s18
    dd 0xbf870112    ; 040f0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x026e2137    ; 040f4: v_cndmask_b32_e32 v55, v55, v16, vcc_lo
    dd 0xd501003b, 0x004d053b    ; 040f8: v_cndmask_b32_e64 v59, v59, 2, s19
    dd 0xbf870112    ; 04100: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd7600048, 0x02009537    ; 04104: v_readlane_b32 s72, v55, s74
    dd 0xd5010037, 0x0051033b    ; 0410c: v_cndmask_b32_e64 v55, v59, 1, s20
    dd 0xbf870091    ; 04114: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010037, 0x00550137    ; 04118: v_cndmask_b32_e64 v55, v55, 0, s21
    dd 0xcf452085, 0x00370083, 0x3c40373b    ; 04120: v_dual_lshlrev_b32 v59, 5, v55 :: v_dual_bitop2_b32 v60, 3, v55 bitop3:0x40
    dd 0xbf870091    ; 0412c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x367676ff, 0x7fffff80    ; 04130: v_and_b32_e32 v59, 0x7fffff80, v59
    dd 0xd658003b, 0x04ea773c    ; 04138: v_or3_b32 v59, v60, v59, v58
    dd 0xbfa10023    ; 04140: s_cbranch_scc0 35
    dd 0xbf870091    ; 04144: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003c, 0x005e76ff, 0x7fffffff    ; 04148: v_cndmask_b32_e64 v60, 0x7fffffff, v59, s23
    dd 0x7e7a02fa, 0xff01613c    ; 04154: v_mov_b32_dpp v61, v60 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0415c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x22787b3c    ; 04160: v_min_i32_e32 v60, v60, v61
    dd 0x7e7a02fa, 0xff01623c    ; 04164: v_mov_b32_dpp v61, v60 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0416c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x22787b3c    ; 04170: v_min_i32_e32 v60, v60, v61
    dd 0x7e7a02fa, 0xff01643c    ; 04174: v_mov_b32_dpp v61, v60 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0417c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x22787b3c    ; 04180: v_min_i32_e32 v60, v60, v61
    dd 0x7e7a02fa, 0xff01683c    ; 04184: v_mov_b32_dpp v61, v60 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf8700d1    ; 0418c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_4) | instid1(VALU_DEP_1)
    dd 0x22787b3c    ; 04190: v_min_i32_e32 v60, v60, v61
    dd 0xbf880f9f    ; 04194: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x3d003c24    ; 04198: ds_bpermute_b32 v61, v36, v60
    dd 0xbfc60000    ; 041a0: s_wait_dscnt 0x0
    dd 0x22787b3c    ; 041a4: v_min_i32_e32 v60, v60, v61
    dd 0x7c94793b    ; 041a8: v_cmp_eq_u32_e32 vcc_lo, v59, v60
    dd 0x8b026a17    ; 041ac: s_and_b32 s2, s23, vcc_lo
    dd 0xbf88ff83    ; 041b0: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd501003c, 0x00090280    ; 041b4: v_cndmask_b32_e64 v60, 0, 1, s2
    dd 0xbf8704b1    ; 041bc: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0x7c9a7880    ; 041c0: v_cmp_ne_u32_e32 vcc_lo, 0, v60
    dd 0xbf06806a    ; 041c4: s_cmp_eq_u32 vcc_lo, 0
    dd 0xbe82086a    ; 041c8: s_ctz_i32_b32 s2, vcc_lo
    dd 0x9809020a    ; 041cc: s_cselect_b32 s9, s10, s2
    dd 0xd501003c, 0x005a1b02    ; 041d0: v_cndmask_b32_e64 v60, v2, v13, s22
    dd 0xbf870112    ; 041d8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd7600049, 0x0200133b    ; 041dc: v_readlane_b32 s73, v59, s9
    dd 0xd501003b, 0x002e193c    ; 041e4: v_cndmask_b32_e64 v59, v60, v12, s11
    dd 0xbf870091    ; 041ec: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003b, 0x0032173b    ; 041f0: v_cndmask_b32_e64 v59, v59, v11, s12
    dd 0xd501003b, 0x0036153b    ; 041f8: v_cndmask_b32_e64 v59, v59, v10, s13
    dd 0xbf870091    ; 04200: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003b, 0x003a133b    ; 04204: v_cndmask_b32_e64 v59, v59, v9, s14
    dd 0xd501003b, 0x003e113b    ; 0420c: v_cndmask_b32_e64 v59, v59, v8, s15
    dd 0xbf870091    ; 04214: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003b, 0x00420f3b    ; 04218: v_cndmask_b32_e64 v59, v59, v7, s16
    dd 0xd501003b, 0x00460d3b    ; 04220: v_cndmask_b32_e64 v59, v59, v6, s17
    dd 0xbf870091    ; 04228: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003b, 0x004a0b3b    ; 0422c: v_cndmask_b32_e64 v59, v59, v5, s18
    dd 0xd501003b, 0x004e093b    ; 04234: v_cndmask_b32_e64 v59, v59, v4, s19
    dd 0xbf870091    ; 0423c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003b, 0x0052073b    ; 04240: v_cndmask_b32_e64 v59, v59, v3, s20
    dd 0xd501003b, 0x0056053b    ; 04248: v_cndmask_b32_e64 v59, v59, v2, s21
    dd 0xbf870001    ; 04250: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd7600041, 0x0200133b    ; 04254: v_readlane_b32 s65, v59, s9
    dd 0xbe8d007e    ; 0425c: s_mov_b32 s13, exec_lo
    dd 0x7d940209    ; 04260: v_cmpx_eq_u32_e32 s9, v1
    dd 0xbfa50047    ; 04264: s_cbranch_execz 71
    dd 0x7c9a6e87    ; 04268: v_cmp_ne_u32_e32 vcc_lo, 7, v55
    dd 0xd44d0002, 0x02026e86    ; 0426c: v_cmp_ne_u32_e64 s2, 6, v55
    dd 0xd44d0003, 0x02026e85    ; 04274: v_cmp_ne_u32_e64 s3, 5, v55
    dd 0xd44d0004, 0x02026e84    ; 0427c: v_cmp_ne_u32_e64 s4, 4, v55
    dd 0xd44d0005, 0x02026e83    ; 04284: v_cmp_ne_u32_e64 s5, 3, v55
    dd 0xd44d0006, 0x02026e82    ; 0428c: v_cmp_ne_u32_e64 s6, 2, v55
    dd 0xd44d0007, 0x02026e81    ; 04294: v_cmp_ne_u32_e64 s7, 1, v55
    dd 0xd44d0008, 0x02026e80    ; 0429c: v_cmp_ne_u32_e64 s8, 0, v55
    dd 0xd44d0009, 0x02026e8b    ; 042a4: v_cmp_ne_u32_e64 s9, 11, v55
    dd 0xd44d000a, 0x02026e8a    ; 042ac: v_cmp_ne_u32_e64 s10, 10, v55
    dd 0xd44d000b, 0x02026e89    ; 042b4: v_cmp_ne_u32_e64 s11, 9, v55
    dd 0xd44d000c, 0x02026e88    ; 042bc: v_cmp_ne_u32_e64 s12, 8, v55
    dd 0x025656ff, 0xff800000    ; 042c4: v_cndmask_b32_e32 v43, 0xff800000, v43, vcc_lo
    dd 0xd501002a, 0x000a54ff, 0xff800000    ; 042cc: v_cndmask_b32_e64 v42, 0xff800000, v42, s2
    dd 0xd5010023, 0x000e46ff, 0xff800000    ; 042d8: v_cndmask_b32_e64 v35, 0xff800000, v35, s3
    dd 0xd5010022, 0x001244ff, 0xff800000    ; 042e4: v_cndmask_b32_e64 v34, 0xff800000, v34, s4
    dd 0xd501001f, 0x00163eff, 0xff800000    ; 042f0: v_cndmask_b32_e64 v31, 0xff800000, v31, s5
    dd 0xd501001e, 0x001a3cff, 0xff800000    ; 042fc: v_cndmask_b32_e64 v30, 0xff800000, v30, s6
    dd 0xd501001d, 0x001e3aff, 0xff800000    ; 04308: v_cndmask_b32_e64 v29, 0xff800000, v29, s7
    dd 0xd501001c, 0x002238ff, 0xff800000    ; 04314: v_cndmask_b32_e64 v28, 0xff800000, v28, s8
    dd 0xd5010027, 0x00264eff, 0xff800000    ; 04320: v_cndmask_b32_e64 v39, 0xff800000, v39, s9
    dd 0xd5010026, 0x002a4cff, 0xff800000    ; 0432c: v_cndmask_b32_e64 v38, 0xff800000, v38, s10
    dd 0xd5010021, 0x002e42ff, 0xff800000    ; 04338: v_cndmask_b32_e64 v33, 0xff800000, v33, s11
    dd 0xd5010020, 0x003240ff, 0xff800000    ; 04344: v_cndmask_b32_e64 v32, 0xff800000, v32, s12
    dd 0xd62a0025, 0x047a3b1c    ; 04350: v_max3_num_f32 v37, v28, v29, v30
    dd 0xd62a0037, 0x04aa4722    ; 04358: v_max3_num_f32 v55, v34, v35, v42
    dd 0xbf870113    ; 04360: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd62a003b, 0x049a4320    ; 04364: v_max3_num_f32 v59, v32, v33, v38
    dd 0xd62a0025, 0x04de3f25    ; 0436c: v_max3_num_f32 v37, v37, v31, v55
    dd 0xbf870091    ; 04374: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd62a0025, 0x04ee5725    ; 04378: v_max3_num_f32 v37, v37, v43, v59
    dd 0x2c4a4f25    ; 04380: v_max_num_f32_e32 v37, v37, v39
    dd 0x8c7e0d7e    ; 04384: s_or_b32 exec_lo, exec_lo, s13
    dd 0xbf870001    ; 04388: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7e6e02fa, 0xff016125    ; 0438c: v_mov_b32_dpp v55, v37 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0x7c94024a    ; 04394: v_cmp_eq_u32_e32 vcc_lo, s74, v1
    dd 0xd44d0002, 0x02025880    ; 04398: v_cmp_ne_u32_e64 s2, 0, v44
    dd 0xd44d0003, 0x02025881    ; 043a0: v_cmp_ne_u32_e64 s3, 1, v44
    dd 0xd44d0004, 0x02025882    ; 043a8: v_cmp_ne_u32_e64 s4, 2, v44
    dd 0xd44d0005, 0x02025883    ; 043b0: v_cmp_ne_u32_e64 s5, 3, v44
    dd 0xd44d0006, 0x02025884    ; 043b8: v_cmp_ne_u32_e64 s6, 4, v44
    dd 0xd44d0007, 0x02025885    ; 043c0: v_cmp_ne_u32_e64 s7, 5, v44
    dd 0xd44d0008, 0x02025886    ; 043c8: v_cmp_ne_u32_e64 s8, 6, v44
    dd 0xd44d0009, 0x02025887    ; 043d0: v_cmp_ne_u32_e64 s9, 7, v44
    dd 0xd44d000a, 0x02025888    ; 043d8: v_cmp_ne_u32_e64 s10, 8, v44
    dd 0xd44d000b, 0x02025889    ; 043e0: v_cmp_ne_u32_e64 s11, 9, v44
    dd 0xd44d000c, 0x0202588a    ; 043e8: v_cmp_ne_u32_e64 s12, 10, v44
    dd 0xd44d000d, 0x0202588b    ; 043f0: v_cmp_ne_u32_e64 s13, 11, v44
    dd 0xd501003b, 0x000a64ff, 0xff800000    ; 043f8: v_cndmask_b32_e64 v59, 0xff800000, v50, s2
    dd 0xd501003c, 0x000e66ff, 0xff800000    ; 04404: v_cndmask_b32_e64 v60, 0xff800000, v51, s3
    dd 0xd501003d, 0x001260ff, 0xff800000    ; 04410: v_cndmask_b32_e64 v61, 0xff800000, v48, s4
    dd 0xd501003e, 0x001662ff, 0xff800000    ; 0441c: v_cndmask_b32_e64 v62, 0xff800000, v49, s5
    dd 0xd501003f, 0x001a6aff, 0xff800000    ; 04428: v_cndmask_b32_e64 v63, 0xff800000, v53, s6
    dd 0xd501002c, 0x001e68ff, 0xff800000    ; 04434: v_cndmask_b32_e64 v44, 0xff800000, v52, s7
    dd 0xd5010040, 0x002252ff, 0xff800000    ; 04440: v_cndmask_b32_e64 v64, 0xff800000, v41, s8
    dd 0xd5010041, 0x002650ff, 0xff800000    ; 0444c: v_cndmask_b32_e64 v65, 0xff800000, v40, s9
    dd 0xd5010042, 0x002a6cff, 0xff800000    ; 04458: v_cndmask_b32_e64 v66, 0xff800000, v54, s10
    dd 0xd5010043, 0x002e5aff, 0xff800000    ; 04464: v_cndmask_b32_e64 v67, 0xff800000, v45, s11
    dd 0xd5010044, 0x00325cff, 0xff800000    ; 04470: v_cndmask_b32_e64 v68, 0xff800000, v46, s12
    dd 0xd5010045, 0x00365eff, 0xff800000    ; 0447c: v_cndmask_b32_e64 v69, 0xff800000, v47, s13
    dd 0xca926f25, 0x46368328    ; 04488: v_dual_max_num_f32 v70, v37, v55 :: v_dual_cndmask_b32 v55, v40, v65
    dd 0x02528129    ; 04490: v_cndmask_b32_e32 v41, v41, v64, vcc_lo
    dd 0xcf249134, 0x6a2c0135, 0x286a3f2c    ; 04494: v_dual_cndmask_b32 v44, v52, v44, vcc_lo :: v_dual_cndmask_b32 v40, v53, v63, vcc_lo
    dd 0xbf8701d3    ; 044a0: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_4) | instid1(VALU_DEP_3)
    dd 0x7e6a02fa, 0xff016246    ; 044a4: v_mov_b32_dpp v53, v70 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xcf249131, 0x6a3e0130, 0x306a3d34    ; 044ac: v_dual_cndmask_b32 v52, v49, v62, vcc_lo :: v_dual_cndmask_b32 v48, v48, v61, vcc_lo
    dd 0xca527933, 0x31327732    ; 044b8: v_dual_cndmask_b32 v49, v51, v60 :: v_dual_cndmask_b32 v50, v50, v59
    dd 0xca528b2f, 0x2f2e892e    ; 044c0: v_dual_cndmask_b32 v47, v47, v69 :: v_dual_cndmask_b32 v46, v46, v68
    dd 0xcf24912d, 0x6a430136, 0x336a422d    ; 044c8: v_dual_cndmask_b32 v45, v45, v67, vcc_lo :: v_dual_cndmask_b32 v51, v54, v66, vcc_lo
    dd 0xd62a0036, 0x04c26332    ; 044d4: v_max3_num_f32 v54, v50, v49, v48
    dd 0xd62a003b, 0x04a65928    ; 044dc: v_max3_num_f32 v59, v40, v44, v41
    dd 0x2c6a6b46    ; 044e4: v_max_num_f32_e32 v53, v70, v53
    dd 0xbf870194    ; 044e8: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd62a003c, 0x04ba5b33    ; 044ec: v_max3_num_f32 v60, v51, v45, v46
    dd 0xd62a0036, 0x04ee6936    ; 044f4: v_max3_num_f32 v54, v54, v52, v59
    dd 0xbf870113    ; 044fc: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x7e7602fa, 0xff016435    ; 04500: v_mov_b32_dpp v59, v53 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xd62a0036, 0x04f26f36    ; 04508: v_max3_num_f32 v54, v54, v55, v60
    dd 0xbf870112    ; 04510: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x2c6a7735    ; 04514: v_max_num_f32_e32 v53, v53, v59
    dd 0x2c785f36    ; 04518: v_max_num_f32_e32 v60, v54, v47
    dd 0xbf870112    ; 0451c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x7e6c02fa, 0xff016835    ; 04520: v_mov_b32_dpp v54, v53 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0x7e7602fa, 0xff01613c    ; 04528: v_mov_b32_dpp v59, v60 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf8700c1    ; 04530: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_1)
    dd 0xca946d35, 0x3634773c    ; 04534: v_dual_max_num_f32 v54, v53, v54 :: v_dual_max_num_f32 v53, v60, v59
    dd 0xbf880f9f    ; 0453c: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x3b003624    ; 04540: ds_bpermute_b32 v59, v36, v54
    dd 0x7e7a02fa, 0xff016235    ; 04548: v_mov_b32_dpp v61, v53 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0x2c6a7b35    ; 04550: v_max_num_f32_e32 v53, v53, v61
    dd 0xbf870091    ; 04554: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x7e7a02fa, 0xff016435    ; 04558: v_mov_b32_dpp v61, v53 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0x2c6a7b35    ; 04560: v_max_num_f32_e32 v53, v53, v61
    dd 0xbf870091    ; 04564: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x7e7a02fa, 0xff016835    ; 04568: v_mov_b32_dpp v61, v53 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0x2c6a7b35    ; 04570: v_max_num_f32_e32 v53, v53, v61
    dd 0xbf880f9f    ; 04574: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x3d003524    ; 04578: ds_bpermute_b32 v61, v36, v53
    dd 0xbfc60000    ; 04580: s_wait_dscnt 0x0
    dd 0x2c6a7b35    ; 04584: v_max_num_f32_e32 v53, v53, v61
    dd 0xbf870001    ; 04588: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd412000d, 0x02026b3c    ; 0458c: v_cmp_eq_f32_e64 s13, v60, v53
    dd 0xd412000c, 0x02026b2f    ; 04594: v_cmp_eq_f32_e64 s12, v47, v53
    dd 0xd412000b, 0x02026b2e    ; 0459c: v_cmp_eq_f32_e64 s11, v46, v53
    dd 0xd412000a, 0x02026b2d    ; 045a4: v_cmp_eq_f32_e64 s10, v45, v53
    dd 0xd4120009, 0x02026b33    ; 045ac: v_cmp_eq_f32_e64 s9, v51, v53
    dd 0xd4120008, 0x02026b37    ; 045b4: v_cmp_eq_f32_e64 s8, v55, v53
    dd 0xd4120007, 0x02026b29    ; 045bc: v_cmp_eq_f32_e64 s7, v41, v53
    dd 0xd4120006, 0x02026b2c    ; 045c4: v_cmp_eq_f32_e64 s6, v44, v53
    dd 0xd4120005, 0x02026b28    ; 045cc: v_cmp_eq_f32_e64 s5, v40, v53
    dd 0xd4120004, 0x02026b34    ; 045d4: v_cmp_eq_f32_e64 s4, v52, v53
    dd 0xd4120003, 0x02026b30    ; 045dc: v_cmp_eq_f32_e64 s3, v48, v53
    dd 0xd4120002, 0x02026b31    ; 045e4: v_cmp_eq_f32_e64 s2, v49, v53
    dd 0x7c246b32    ; 045ec: v_cmp_eq_f32_e32 vcc_lo, v50, v53
    dd 0xbf88ff83    ; 045f0: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd5010035, 0x00311680    ; 045f4: v_cndmask_b32_e64 v53, 0, 11, s12
    dd 0xbe8f080d    ; 045fc: s_ctz_i32_b32 s15, s13
    dd 0xbf07800d    ; 04600: s_cmp_lg_u32 s13, 0
    dd 0x984e800f    ; 04604: s_cselect_b32 s78, s15, 0
    dd 0xbf8704a1    ; 04608: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xd5010035, 0x002d1535    ; 0460c: v_cndmask_b32_e64 v53, v53, 10, s11
    dd 0x810ec10d    ; 04614: s_add_co_i32 s14, s13, -1
    dd 0x8b0e0e0d    ; 04618: s_and_b32 s14, s13, s14
    dd 0xbf870091    ; 0461c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010035, 0x00291335    ; 04620: v_cndmask_b32_e64 v53, v53, 9, s10
    dd 0xd5010035, 0x00251135    ; 04628: v_cndmask_b32_e64 v53, v53, 8, s9
    dd 0xbf870091    ; 04630: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010035, 0x00210f35    ; 04634: v_cndmask_b32_e64 v53, v53, 7, s8
    dd 0xd5010035, 0x001d0d35    ; 0463c: v_cndmask_b32_e64 v53, v53, 6, s7
    dd 0xbf870091    ; 04644: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010035, 0x00190b35    ; 04648: v_cndmask_b32_e64 v53, v53, 5, s6
    dd 0xd5010035, 0x00150935    ; 04650: v_cndmask_b32_e64 v53, v53, 4, s5
    dd 0xbf870091    ; 04658: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010035, 0x00110735    ; 0465c: v_cndmask_b32_e64 v53, v53, 3, s4
    dd 0xd5010035, 0x000d0535    ; 04664: v_cndmask_b32_e64 v53, v53, 2, s3
    dd 0xbf870091    ; 0466c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010035, 0x00090335    ; 04670: v_cndmask_b32_e64 v53, v53, 1, s2
    dd 0xd5010035, 0x01a90135    ; 04678: v_cndmask_b32_e64 v53, v53, 0, vcc_lo
    dd 0xbf870091    ; 04680: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf452085, 0x00350083, 0x3d40353c    ; 04684: v_dual_lshlrev_b32 v60, 5, v53 :: v_dual_bitop2_b32 v61, 3, v53 bitop3:0x40
    dd 0x367878ff, 0x7fffff80    ; 04690: v_and_b32_e32 v60, 0x7fffff80, v60
    dd 0xbf870001    ; 04698: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd658003c, 0x04ea793d    ; 0469c: v_or3_b32 v60, v61, v60, v58
    dd 0xbfa10025    ; 046a4: s_cbranch_scc0 37
    dd 0xbf870091    ; 046a8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003d, 0x003678ff, 0x7fffffff    ; 046ac: v_cndmask_b32_e64 v61, 0x7fffffff, v60, s13
    dd 0x7e7c02fa, 0xff01613d    ; 046b8: v_mov_b32_dpp v62, v61 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 046c0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x227a7d3d    ; 046c4: v_min_i32_e32 v61, v61, v62
    dd 0x7e7c02fa, 0xff01623d    ; 046c8: v_mov_b32_dpp v62, v61 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 046d0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x227a7d3d    ; 046d4: v_min_i32_e32 v61, v61, v62
    dd 0x7e7c02fa, 0xff01643d    ; 046d8: v_mov_b32_dpp v62, v61 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 046e0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x227a7d3d    ; 046e4: v_min_i32_e32 v61, v61, v62
    dd 0x7e7c02fa, 0xff01683d    ; 046e8: v_mov_b32_dpp v62, v61 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf8700d1    ; 046f0: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_4) | instid1(VALU_DEP_1)
    dd 0x227a7d3d    ; 046f4: v_min_i32_e32 v61, v61, v62
    dd 0xbf880f9f    ; 046f8: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x3e003d24    ; 046fc: ds_bpermute_b32 v62, v36, v61
    dd 0xbfc60000    ; 04704: s_wait_dscnt 0x0
    dd 0x227a7d3d    ; 04708: v_min_i32_e32 v61, v61, v62
    dd 0xd44a000e, 0x02027b3c    ; 0470c: v_cmp_eq_u32_e64 s14, v60, v61
    dd 0x8b0d0e0d    ; 04714: s_and_b32 s13, s13, s14
    dd 0xbf88ff83    ; 04718: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd501003d, 0x00350280    ; 0471c: v_cndmask_b32_e64 v61, 0, 1, s13
    dd 0xbf8704b1    ; 04724: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xd44d000d, 0x02027a80    ; 04728: v_cmp_ne_u32_e64 s13, 0, v61
    dd 0xbf06800d    ; 04730: s_cmp_eq_u32 s13, 0
    dd 0xbe8d080d    ; 04734: s_ctz_i32_b32 s13, s13
    dd 0x984e0d0f    ; 04738: s_cselect_b32 s78, s15, s13
    dd 0x2c6c7736    ; 0473c: v_max_num_f32_e32 v54, v54, v59
    dd 0xd501003b, 0x00323710    ; 04740: v_cndmask_b32_e64 v59, v16, v27, s12
    dd 0xbf870193    ; 04748: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd760004b, 0x02009d3c    ; 0474c: v_readlane_b32 s75, v60, s78
    dd 0xd4120017, 0x02026d25    ; 04754: v_cmp_eq_f32_e64 s23, v37, v54
    dd 0xbf870003    ; 0475c: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd501003b, 0x002e353b    ; 04760: v_cndmask_b32_e64 v59, v59, v26, s11
    dd 0xd4120016, 0x02026d27    ; 04768: v_cmp_eq_f32_e64 s22, v39, v54
    dd 0xd412000b, 0x02026d26    ; 04770: v_cmp_eq_f32_e64 s11, v38, v54
    dd 0xd412000c, 0x02026d21    ; 04778: v_cmp_eq_f32_e64 s12, v33, v54
    dd 0xd412000d, 0x02026d20    ; 04780: v_cmp_eq_f32_e64 s13, v32, v54
    dd 0xd412000e, 0x02026d2b    ; 04788: v_cmp_eq_f32_e64 s14, v43, v54
    dd 0xd412000f, 0x02026d2a    ; 04790: v_cmp_eq_f32_e64 s15, v42, v54
    dd 0xd4120010, 0x02026d23    ; 04798: v_cmp_eq_f32_e64 s16, v35, v54
    dd 0xd4120011, 0x02026d22    ; 047a0: v_cmp_eq_f32_e64 s17, v34, v54
    dd 0xd4120012, 0x02026d1f    ; 047a8: v_cmp_eq_f32_e64 s18, v31, v54
    dd 0xd4120013, 0x02026d1e    ; 047b0: v_cmp_eq_f32_e64 s19, v30, v54
    dd 0xd4120014, 0x02026d1d    ; 047b8: v_cmp_eq_f32_e64 s20, v29, v54
    dd 0xd4120015, 0x02026d1c    ; 047c0: v_cmp_eq_f32_e64 s21, v28, v54
    dd 0xd5010036, 0x002a333b    ; 047c8: v_cndmask_b32_e64 v54, v59, v25, s10
    dd 0xd501003b, 0x00591680    ; 047d0: v_cndmask_b32_e64 v59, 0, 11, s22
    dd 0xbe8a0817    ; 047d8: s_ctz_i32_b32 s10, s23
    dd 0xbf078017    ; 047dc: s_cmp_lg_u32 s23, 0
    dd 0xbf870112    ; 047e0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010036, 0x00263136    ; 047e4: v_cndmask_b32_e64 v54, v54, v24, s9
    dd 0xd501003b, 0x002d153b    ; 047ec: v_cndmask_b32_e64 v59, v59, 10, s11
    dd 0x9809800a    ; 047f4: s_cselect_b32 s9, s10, 0
    dd 0x814ac117    ; 047f8: s_add_co_i32 s74, s23, -1
    dd 0xbf870112    ; 047fc: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010036, 0x00222f36    ; 04800: v_cndmask_b32_e64 v54, v54, v23, s8
    dd 0xd501003b, 0x0031133b    ; 04808: v_cndmask_b32_e64 v59, v59, 9, s12
    dd 0x8b084a17    ; 04810: s_and_b32 s8, s23, s74
    dd 0xbf870112    ; 04814: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010036, 0x001e2d36    ; 04818: v_cndmask_b32_e64 v54, v54, v22, s7
    dd 0xd501003b, 0x0035113b    ; 04820: v_cndmask_b32_e64 v59, v59, 8, s13
    dd 0xbf870112    ; 04828: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010036, 0x001a2b36    ; 0482c: v_cndmask_b32_e64 v54, v54, v21, s6
    dd 0xd501003b, 0x00390f3b    ; 04834: v_cndmask_b32_e64 v59, v59, 7, s14
    dd 0xbf870112    ; 0483c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010036, 0x00162936    ; 04840: v_cndmask_b32_e64 v54, v54, v20, s5
    dd 0xd501003b, 0x003d0d3b    ; 04848: v_cndmask_b32_e64 v59, v59, 6, s15
    dd 0xbf870112    ; 04850: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010036, 0x00122736    ; 04854: v_cndmask_b32_e64 v54, v54, v19, s4
    dd 0xd501003b, 0x00410b3b    ; 0485c: v_cndmask_b32_e64 v59, v59, 5, s16
    dd 0xbf870112    ; 04864: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010036, 0x000e2536    ; 04868: v_cndmask_b32_e64 v54, v54, v18, s3
    dd 0xd501003b, 0x0045093b    ; 04870: v_cndmask_b32_e64 v59, v59, 4, s17
    dd 0xbf870112    ; 04878: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010036, 0x000a2336    ; 0487c: v_cndmask_b32_e64 v54, v54, v17, s2
    dd 0xd501003b, 0x0049073b    ; 04884: v_cndmask_b32_e64 v59, v59, 3, s18
    dd 0xbf870112    ; 0488c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x026c2136    ; 04890: v_cndmask_b32_e32 v54, v54, v16, vcc_lo
    dd 0xd501003b, 0x004d053b    ; 04894: v_cndmask_b32_e64 v59, v59, 2, s19
    dd 0xbf870112    ; 0489c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd760004c, 0x02009d36    ; 048a0: v_readlane_b32 s76, v54, s78
    dd 0xd5010036, 0x0051033b    ; 048a8: v_cndmask_b32_e64 v54, v59, 1, s20
    dd 0xbf870091    ; 048b0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010036, 0x00550136    ; 048b4: v_cndmask_b32_e64 v54, v54, 0, s21
    dd 0xcf452085, 0x00360083, 0x3c40363b    ; 048bc: v_dual_lshlrev_b32 v59, 5, v54 :: v_dual_bitop2_b32 v60, 3, v54 bitop3:0x40
    dd 0xbf870091    ; 048c8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x367676ff, 0x7fffff80    ; 048cc: v_and_b32_e32 v59, 0x7fffff80, v59
    dd 0xd658003b, 0x04ea773c    ; 048d4: v_or3_b32 v59, v60, v59, v58
    dd 0xbfa10023    ; 048dc: s_cbranch_scc0 35
    dd 0xbf870091    ; 048e0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003c, 0x005e76ff, 0x7fffffff    ; 048e4: v_cndmask_b32_e64 v60, 0x7fffffff, v59, s23
    dd 0x7e7a02fa, 0xff01613c    ; 048f0: v_mov_b32_dpp v61, v60 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 048f8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x22787b3c    ; 048fc: v_min_i32_e32 v60, v60, v61
    dd 0x7e7a02fa, 0xff01623c    ; 04900: v_mov_b32_dpp v61, v60 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 04908: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x22787b3c    ; 0490c: v_min_i32_e32 v60, v60, v61
    dd 0x7e7a02fa, 0xff01643c    ; 04910: v_mov_b32_dpp v61, v60 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 04918: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x22787b3c    ; 0491c: v_min_i32_e32 v60, v60, v61
    dd 0x7e7a02fa, 0xff01683c    ; 04920: v_mov_b32_dpp v61, v60 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf8700d1    ; 04928: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_4) | instid1(VALU_DEP_1)
    dd 0x22787b3c    ; 0492c: v_min_i32_e32 v60, v60, v61
    dd 0xbf880f9f    ; 04930: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x3d003c24    ; 04934: ds_bpermute_b32 v61, v36, v60
    dd 0xbfc60000    ; 0493c: s_wait_dscnt 0x0
    dd 0x22787b3c    ; 04940: v_min_i32_e32 v60, v60, v61
    dd 0x7c94793b    ; 04944: v_cmp_eq_u32_e32 vcc_lo, v59, v60
    dd 0x8b026a17    ; 04948: s_and_b32 s2, s23, vcc_lo
    dd 0xbf88ff83    ; 0494c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd501003c, 0x00090280    ; 04950: v_cndmask_b32_e64 v60, 0, 1, s2
    dd 0xbf8704b1    ; 04958: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0x7c9a7880    ; 0495c: v_cmp_ne_u32_e32 vcc_lo, 0, v60
    dd 0xbf06806a    ; 04960: s_cmp_eq_u32 vcc_lo, 0
    dd 0xbe82086a    ; 04964: s_ctz_i32_b32 s2, vcc_lo
    dd 0x9809020a    ; 04968: s_cselect_b32 s9, s10, s2
    dd 0xd501003c, 0x005a1b02    ; 0496c: v_cndmask_b32_e64 v60, v2, v13, s22
    dd 0xbf870112    ; 04974: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd760004d, 0x0200133b    ; 04978: v_readlane_b32 s77, v59, s9
    dd 0xd501003b, 0x002e193c    ; 04980: v_cndmask_b32_e64 v59, v60, v12, s11
    dd 0xbf870091    ; 04988: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003b, 0x0032173b    ; 0498c: v_cndmask_b32_e64 v59, v59, v11, s12
    dd 0xd501003b, 0x0036153b    ; 04994: v_cndmask_b32_e64 v59, v59, v10, s13
    dd 0xbf870091    ; 0499c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003b, 0x003a133b    ; 049a0: v_cndmask_b32_e64 v59, v59, v9, s14
    dd 0xd501003b, 0x003e113b    ; 049a8: v_cndmask_b32_e64 v59, v59, v8, s15
    dd 0xbf870091    ; 049b0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003b, 0x00420f3b    ; 049b4: v_cndmask_b32_e64 v59, v59, v7, s16
    dd 0xd501003b, 0x00460d3b    ; 049bc: v_cndmask_b32_e64 v59, v59, v6, s17
    dd 0xbf870091    ; 049c4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003b, 0x004a0b3b    ; 049c8: v_cndmask_b32_e64 v59, v59, v5, s18
    dd 0xd501003b, 0x004e093b    ; 049d0: v_cndmask_b32_e64 v59, v59, v4, s19
    dd 0xbf870091    ; 049d8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003b, 0x0052073b    ; 049dc: v_cndmask_b32_e64 v59, v59, v3, s20
    dd 0xd501003b, 0x0056053b    ; 049e4: v_cndmask_b32_e64 v59, v59, v2, s21
    dd 0xbf870001    ; 049ec: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd760004a, 0x0200133b    ; 049f0: v_readlane_b32 s74, v59, s9
    dd 0xbe8d007e    ; 049f8: s_mov_b32 s13, exec_lo
    dd 0x7d940209    ; 049fc: v_cmpx_eq_u32_e32 s9, v1
    dd 0xbfa50047    ; 04a00: s_cbranch_execz 71
    dd 0x7c9a6c87    ; 04a04: v_cmp_ne_u32_e32 vcc_lo, 7, v54
    dd 0xd44d0002, 0x02026c83    ; 04a08: v_cmp_ne_u32_e64 s2, 3, v54
    dd 0xd44d0003, 0x02026c84    ; 04a10: v_cmp_ne_u32_e64 s3, 4, v54
    dd 0xd44d0004, 0x02026c85    ; 04a18: v_cmp_ne_u32_e64 s4, 5, v54
    dd 0xd44d0005, 0x02026c86    ; 04a20: v_cmp_ne_u32_e64 s5, 6, v54
    dd 0xd44d0006, 0x02026c80    ; 04a28: v_cmp_ne_u32_e64 s6, 0, v54
    dd 0xd44d0007, 0x02026c81    ; 04a30: v_cmp_ne_u32_e64 s7, 1, v54
    dd 0xd44d0008, 0x02026c82    ; 04a38: v_cmp_ne_u32_e64 s8, 2, v54
    dd 0xd44d0009, 0x02026c8b    ; 04a40: v_cmp_ne_u32_e64 s9, 11, v54
    dd 0xd44d000a, 0x02026c88    ; 04a48: v_cmp_ne_u32_e64 s10, 8, v54
    dd 0xd44d000b, 0x02026c89    ; 04a50: v_cmp_ne_u32_e64 s11, 9, v54
    dd 0xd44d000c, 0x02026c8a    ; 04a58: v_cmp_ne_u32_e64 s12, 10, v54
    dd 0x025656ff, 0xff800000    ; 04a60: v_cndmask_b32_e32 v43, 0xff800000, v43, vcc_lo
    dd 0xd501001f, 0x000a3eff, 0xff800000    ; 04a68: v_cndmask_b32_e64 v31, 0xff800000, v31, s2
    dd 0xd5010022, 0x000e44ff, 0xff800000    ; 04a74: v_cndmask_b32_e64 v34, 0xff800000, v34, s3
    dd 0xd5010023, 0x001246ff, 0xff800000    ; 04a80: v_cndmask_b32_e64 v35, 0xff800000, v35, s4
    dd 0xd501002a, 0x001654ff, 0xff800000    ; 04a8c: v_cndmask_b32_e64 v42, 0xff800000, v42, s5
    dd 0xd501001c, 0x001a38ff, 0xff800000    ; 04a98: v_cndmask_b32_e64 v28, 0xff800000, v28, s6
    dd 0xd501001d, 0x001e3aff, 0xff800000    ; 04aa4: v_cndmask_b32_e64 v29, 0xff800000, v29, s7
    dd 0xd501001e, 0x00223cff, 0xff800000    ; 04ab0: v_cndmask_b32_e64 v30, 0xff800000, v30, s8
    dd 0xd5010027, 0x00264eff, 0xff800000    ; 04abc: v_cndmask_b32_e64 v39, 0xff800000, v39, s9
    dd 0xd5010020, 0x002a40ff, 0xff800000    ; 04ac8: v_cndmask_b32_e64 v32, 0xff800000, v32, s10
    dd 0xd5010021, 0x002e42ff, 0xff800000    ; 04ad4: v_cndmask_b32_e64 v33, 0xff800000, v33, s11
    dd 0xd5010026, 0x00324cff, 0xff800000    ; 04ae0: v_cndmask_b32_e64 v38, 0xff800000, v38, s12
    dd 0xd62a0025, 0x047a3b1c    ; 04aec: v_max3_num_f32 v37, v28, v29, v30
    dd 0xd62a0036, 0x04aa4722    ; 04af4: v_max3_num_f32 v54, v34, v35, v42
    dd 0xbf870113    ; 04afc: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd62a003b, 0x049a4320    ; 04b00: v_max3_num_f32 v59, v32, v33, v38
    dd 0xd62a0025, 0x04da3f25    ; 04b08: v_max3_num_f32 v37, v37, v31, v54
    dd 0xbf870091    ; 04b10: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd62a0025, 0x04ee5725    ; 04b14: v_max3_num_f32 v37, v37, v43, v59
    dd 0x2c4a4f25    ; 04b1c: v_max_num_f32_e32 v37, v37, v39
    dd 0x8c7e0d7e    ; 04b20: s_or_b32 exec_lo, exec_lo, s13
    dd 0xbf870001    ; 04b24: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7e6c02fa, 0xff016125    ; 04b28: v_mov_b32_dpp v54, v37 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0x7c94024e    ; 04b30: v_cmp_eq_u32_e32 vcc_lo, s78, v1
    dd 0xd44d0002, 0x02026a80    ; 04b34: v_cmp_ne_u32_e64 s2, 0, v53
    dd 0xd44d0003, 0x02026a81    ; 04b3c: v_cmp_ne_u32_e64 s3, 1, v53
    dd 0xd44d0004, 0x02026a82    ; 04b44: v_cmp_ne_u32_e64 s4, 2, v53
    dd 0xd44d0005, 0x02026a84    ; 04b4c: v_cmp_ne_u32_e64 s5, 4, v53
    dd 0xd44d0006, 0x02026a85    ; 04b54: v_cmp_ne_u32_e64 s6, 5, v53
    dd 0xd44d0007, 0x02026a86    ; 04b5c: v_cmp_ne_u32_e64 s7, 6, v53
    dd 0xd44d0008, 0x02026a83    ; 04b64: v_cmp_ne_u32_e64 s8, 3, v53
    dd 0xd44d0009, 0x02026a87    ; 04b6c: v_cmp_ne_u32_e64 s9, 7, v53
    dd 0xd44d000a, 0x02026a88    ; 04b74: v_cmp_ne_u32_e64 s10, 8, v53
    dd 0xd44d000b, 0x02026a89    ; 04b7c: v_cmp_ne_u32_e64 s11, 9, v53
    dd 0xd44d000c, 0x02026a8a    ; 04b84: v_cmp_ne_u32_e64 s12, 10, v53
    dd 0xd44d000d, 0x02026a8b    ; 04b8c: v_cmp_ne_u32_e64 s13, 11, v53
    dd 0xd5010035, 0x000a64ff, 0xff800000    ; 04b94: v_cndmask_b32_e64 v53, 0xff800000, v50, s2
    dd 0xd501003b, 0x000e62ff, 0xff800000    ; 04ba0: v_cndmask_b32_e64 v59, 0xff800000, v49, s3
    dd 0xd501003c, 0x001260ff, 0xff800000    ; 04bac: v_cndmask_b32_e64 v60, 0xff800000, v48, s4
    dd 0xd501003d, 0x001650ff, 0xff800000    ; 04bb8: v_cndmask_b32_e64 v61, 0xff800000, v40, s5
    dd 0xd501003e, 0x001a58ff, 0xff800000    ; 04bc4: v_cndmask_b32_e64 v62, 0xff800000, v44, s6
    dd 0xd501003f, 0x001e52ff, 0xff800000    ; 04bd0: v_cndmask_b32_e64 v63, 0xff800000, v41, s7
    dd 0xd5010040, 0x002268ff, 0xff800000    ; 04bdc: v_cndmask_b32_e64 v64, 0xff800000, v52, s8
    dd 0xd5010041, 0x00266eff, 0xff800000    ; 04be8: v_cndmask_b32_e64 v65, 0xff800000, v55, s9
    dd 0xd5010042, 0x002a66ff, 0xff800000    ; 04bf4: v_cndmask_b32_e64 v66, 0xff800000, v51, s10
    dd 0xd5010043, 0x002e5aff, 0xff800000    ; 04c00: v_cndmask_b32_e64 v67, 0xff800000, v45, s11
    dd 0xd5010044, 0x00325cff, 0xff800000    ; 04c0c: v_cndmask_b32_e64 v68, 0xff800000, v46, s12
    dd 0xbe8200ff, 0xff800000    ; 04c18: s_mov_b32 s2, 0xff800000
    dd 0xbf8701b9    ; 04c20: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(VALU_DEP_3)
    dd 0xcf24a002, 0x0d2f0125, 0x36003645    ; 04c24: v_dual_cndmask_b32 v69, s2, v47, s13 :: v_dual_max_num_f32 v54, v37, v54
    dd 0xca528337, 0x37348134    ; 04c30: v_dual_cndmask_b32 v55, v55, v65 :: v_dual_cndmask_b32 v52, v52, v64
    dd 0xca527f29, 0x3f2c7d2c    ; 04c38: v_dual_cndmask_b32 v63, v41, v63 :: v_dual_cndmask_b32 v44, v44, v62
    dd 0x7e5202fa, 0xff016236    ; 04c40: v_mov_b32_dpp v41, v54 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0x027a7b28    ; 04c48: v_cndmask_b32_e32 v61, v40, v61, vcc_lo
    dd 0xca527930, 0x30307731    ; 04c4c: v_dual_cndmask_b32 v48, v48, v60 :: v_dual_cndmask_b32 v49, v49, v59
    dd 0x02646b32    ; 04c54: v_cndmask_b32_e32 v50, v50, v53, vcc_lo
    dd 0xca528b2f, 0x2f2e892e    ; 04c58: v_dual_cndmask_b32 v47, v47, v69 :: v_dual_cndmask_b32 v46, v46, v68
    dd 0xcf24912d, 0x6a430133, 0x336a422d    ; 04c60: v_dual_cndmask_b32 v45, v45, v67, vcc_lo :: v_dual_cndmask_b32 v51, v51, v66, vcc_lo
    dd 0xbf870233    ; 04c6c: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(VALU_DEP_4)
    dd 0xd62a0028, 0x04c26332    ; 04c70: v_max3_num_f32 v40, v50, v49, v48
    dd 0xd62a0035, 0x04fe593d    ; 04c78: v_max3_num_f32 v53, v61, v44, v63
    dd 0x2c525336    ; 04c80: v_max_num_f32_e32 v41, v54, v41
    dd 0xd62a0036, 0x04ba5b33    ; 04c84: v_max3_num_f32 v54, v51, v45, v46
    dd 0xbf870193    ; 04c8c: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd62a0028, 0x04d66928    ; 04c90: v_max3_num_f32 v40, v40, v52, v53
    dd 0x7e6a02fa, 0xff016429    ; 04c98: v_mov_b32_dpp v53, v41 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870092    ; 04ca0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd62a0028, 0x04da6f28    ; 04ca4: v_max3_num_f32 v40, v40, v55, v54
    dd 0xcf28a129, 0x00350128, 0x35002f29    ; 04cac: v_dual_max_num_f32 v41, v41, v53 :: v_dual_max_num_f32 v53, v40, v47
    dd 0xbf870111    ; 04cb8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x7e5002fa, 0xff016829    ; 04cbc: v_mov_b32_dpp v40, v41 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0x7e6c02fa, 0xff016135    ; 04cc4: v_mov_b32_dpp v54, v53 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf870112    ; 04ccc: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x2c505129    ; 04cd0: v_max_num_f32_e32 v40, v41, v40
    dd 0x2c6c6d35    ; 04cd4: v_max_num_f32_e32 v54, v53, v54
    dd 0xbf881f9f    ; 04cd8: s_wait_alu depctr_va_vdst(1)
    dd 0xdacc0000, 0x29002824    ; 04cdc: ds_bpermute_b32 v41, v36, v40
    dd 0x7e7602fa, 0xff016236    ; 04ce4: v_mov_b32_dpp v59, v54 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 04cec: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2c6c7736    ; 04cf0: v_max_num_f32_e32 v54, v54, v59
    dd 0x7e7602fa, 0xff016436    ; 04cf4: v_mov_b32_dpp v59, v54 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 04cfc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2c6c7736    ; 04d00: v_max_num_f32_e32 v54, v54, v59
    dd 0x7e7602fa, 0xff016836    ; 04d04: v_mov_b32_dpp v59, v54 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf8700d1    ; 04d0c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_4) | instid1(VALU_DEP_1)
    dd 0x2c6c7736    ; 04d10: v_max_num_f32_e32 v54, v54, v59
    dd 0xbf880f9f    ; 04d14: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x3b003624    ; 04d18: ds_bpermute_b32 v59, v36, v54
    dd 0xbfc60000    ; 04d20: s_wait_dscnt 0x0
    dd 0x2c6c7736    ; 04d24: v_max_num_f32_e32 v54, v54, v59
    dd 0xd4120003, 0x02026d35    ; 04d28: v_cmp_eq_f32_e64 s3, v53, v54
    dd 0xd4120002, 0x02026d2f    ; 04d30: v_cmp_eq_f32_e64 s2, v47, v54
    dd 0x7c246d2e    ; 04d38: v_cmp_eq_f32_e32 vcc_lo, v46, v54
    dd 0xd4120016, 0x02026d2d    ; 04d3c: v_cmp_eq_f32_e64 s22, v45, v54
    dd 0xd4120014, 0x02026d33    ; 04d44: v_cmp_eq_f32_e64 s20, v51, v54
    dd 0xd4120013, 0x02026d37    ; 04d4c: v_cmp_eq_f32_e64 s19, v55, v54
    dd 0xd4120011, 0x02026d3f    ; 04d54: v_cmp_eq_f32_e64 s17, v63, v54
    dd 0xd4120010, 0x02026d2c    ; 04d5c: v_cmp_eq_f32_e64 s16, v44, v54
    dd 0xd412000f, 0x02026d3d    ; 04d64: v_cmp_eq_f32_e64 s15, v61, v54
    dd 0xd412000e, 0x02026d34    ; 04d6c: v_cmp_eq_f32_e64 s14, v52, v54
    dd 0xd412000c, 0x02026d30    ; 04d74: v_cmp_eq_f32_e64 s12, v48, v54
    dd 0xd412000b, 0x02026d31    ; 04d7c: v_cmp_eq_f32_e64 s11, v49, v54
    dd 0xd4120007, 0x02026d32    ; 04d84: v_cmp_eq_f32_e64 s7, v50, v54
    dd 0xd501002c, 0x00091680    ; 04d8c: v_cndmask_b32_e64 v44, 0, 11, s2
    dd 0xbe850803    ; 04d94: s_ctz_i32_b32 s5, s3
    dd 0xbf078003    ; 04d98: s_cmp_lg_u32 s3, 0
    dd 0x984f8005    ; 04d9c: s_cselect_b32 s79, s5, 0
    dd 0xbf8704a1    ; 04da0: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xd501002c, 0x01a9152c    ; 04da4: v_cndmask_b32_e64 v44, v44, 10, vcc_lo
    dd 0x8104c103    ; 04dac: s_add_co_i32 s4, s3, -1
    dd 0x8b040403    ; 04db0: s_and_b32 s4, s3, s4
    dd 0xbf870091    ; 04db4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501002c, 0x0059132c    ; 04db8: v_cndmask_b32_e64 v44, v44, 9, s22
    dd 0xd501002c, 0x0051112c    ; 04dc0: v_cndmask_b32_e64 v44, v44, 8, s20
    dd 0xbf870091    ; 04dc8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501002c, 0x004d0f2c    ; 04dcc: v_cndmask_b32_e64 v44, v44, 7, s19
    dd 0xd501002c, 0x00450d2c    ; 04dd4: v_cndmask_b32_e64 v44, v44, 6, s17
    dd 0xbf870091    ; 04ddc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501002c, 0x00410b2c    ; 04de0: v_cndmask_b32_e64 v44, v44, 5, s16
    dd 0xd501002c, 0x003d092c    ; 04de8: v_cndmask_b32_e64 v44, v44, 4, s15
    dd 0xbf870091    ; 04df0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501002c, 0x0039072c    ; 04df4: v_cndmask_b32_e64 v44, v44, 3, s14
    dd 0xd501002c, 0x0031052c    ; 04dfc: v_cndmask_b32_e64 v44, v44, 2, s12
    dd 0xbf870091    ; 04e04: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501002c, 0x002d032c    ; 04e08: v_cndmask_b32_e64 v44, v44, 1, s11
    dd 0xd501002c, 0x001d012c    ; 04e10: v_cndmask_b32_e64 v44, v44, 0, s7
    dd 0xbf870091    ; 04e18: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf452085, 0x002c0083, 0x2c402c2d    ; 04e1c: v_dual_lshlrev_b32 v45, 5, v44 :: v_dual_bitop2_b32 v44, 3, v44 bitop3:0x40
    dd 0x365a5aff, 0x7fffff80    ; 04e28: v_and_b32_e32 v45, 0x7fffff80, v45
    dd 0xbf870001    ; 04e30: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd658002c, 0x04ea5b2c    ; 04e34: v_or3_b32 v44, v44, v45, v58
    dd 0xbfa10025    ; 04e3c: s_cbranch_scc0 37
    dd 0xbf870091    ; 04e40: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501002d, 0x000e58ff, 0x7fffffff    ; 04e44: v_cndmask_b32_e64 v45, 0x7fffffff, v44, s3
    dd 0x7e5c02fa, 0xff01612d    ; 04e50: v_mov_b32_dpp v46, v45 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 04e58: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x225a5d2d    ; 04e5c: v_min_i32_e32 v45, v45, v46
    dd 0x7e5c02fa, 0xff01622d    ; 04e60: v_mov_b32_dpp v46, v45 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 04e68: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x225a5d2d    ; 04e6c: v_min_i32_e32 v45, v45, v46
    dd 0x7e5c02fa, 0xff01642d    ; 04e70: v_mov_b32_dpp v46, v45 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 04e78: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x225a5d2d    ; 04e7c: v_min_i32_e32 v45, v45, v46
    dd 0x7e5c02fa, 0xff01682d    ; 04e80: v_mov_b32_dpp v46, v45 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf8700d1    ; 04e88: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_4) | instid1(VALU_DEP_1)
    dd 0x225a5d2d    ; 04e8c: v_min_i32_e32 v45, v45, v46
    dd 0xbf880f9f    ; 04e90: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x2e002d24    ; 04e94: ds_bpermute_b32 v46, v36, v45
    dd 0xbfc60000    ; 04e9c: s_wait_dscnt 0x0
    dd 0x225a5d2d    ; 04ea0: v_min_i32_e32 v45, v45, v46
    dd 0xd44a0004, 0x02025b2c    ; 04ea4: v_cmp_eq_u32_e64 s4, v44, v45
    dd 0x8b030403    ; 04eac: s_and_b32 s3, s3, s4
    dd 0xbf88ff83    ; 04eb0: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd501002d, 0x000d0280    ; 04eb4: v_cndmask_b32_e64 v45, 0, 1, s3
    dd 0xbf8704b1    ; 04ebc: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xd44d0003, 0x02025a80    ; 04ec0: v_cmp_ne_u32_e64 s3, 0, v45
    dd 0xbf068003    ; 04ec8: s_cmp_eq_u32 s3, 0
    dd 0xbe830803    ; 04ecc: s_ctz_i32_b32 s3, s3
    dd 0x984f0305    ; 04ed0: s_cselect_b32 s79, s5, s3
    dd 0xbf88ff87    ; 04ed4: s_wait_alu depctr_vm_vsrc(1)
    dd 0x2c505328    ; 04ed8: v_max_num_f32_e32 v40, v40, v41
    dd 0xd501001b, 0x000a3710    ; 04edc: v_cndmask_b32_e64 v27, v16, v27, s2
    dd 0xd760004e, 0x02009f2c    ; 04ee4: v_readlane_b32 s78, v44, s79
    dd 0xbf870193    ; 04eec: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd4120017, 0x02025125    ; 04ef0: v_cmp_eq_f32_e64 s23, v37, v40
    dd 0x0234351b    ; 04ef8: v_cndmask_b32_e32 v26, v27, v26, vcc_lo
    dd 0xd4120015, 0x02025127    ; 04efc: v_cmp_eq_f32_e64 s21, v39, v40
    dd 0xd4120012, 0x02025126    ; 04f04: v_cmp_eq_f32_e64 s18, v38, v40
    dd 0xd412000d, 0x02025121    ; 04f0c: v_cmp_eq_f32_e64 s13, v33, v40
    dd 0xd412000a, 0x02025120    ; 04f14: v_cmp_eq_f32_e64 s10, v32, v40
    dd 0xd4120009, 0x0202512b    ; 04f1c: v_cmp_eq_f32_e64 s9, v43, v40
    dd 0xd4120008, 0x0202512a    ; 04f24: v_cmp_eq_f32_e64 s8, v42, v40
    dd 0x7c245123    ; 04f2c: v_cmp_eq_f32_e32 vcc_lo, v35, v40
    dd 0xd4120002, 0x02025122    ; 04f30: v_cmp_eq_f32_e64 s2, v34, v40
    dd 0xd4120003, 0x0202511f    ; 04f38: v_cmp_eq_f32_e64 s3, v31, v40
    dd 0xd4120004, 0x0202511e    ; 04f40: v_cmp_eq_f32_e64 s4, v30, v40
    dd 0xd4120005, 0x0202511d    ; 04f48: v_cmp_eq_f32_e64 s5, v29, v40
    dd 0xd4120006, 0x0202511c    ; 04f50: v_cmp_eq_f32_e64 s6, v28, v40
    dd 0xd5010019, 0x005a331a    ; 04f58: v_cndmask_b32_e64 v25, v26, v25, s22
    dd 0xd501001a, 0x00551680    ; 04f60: v_cndmask_b32_e64 v26, 0, 11, s21
    dd 0xbe960817    ; 04f68: s_ctz_i32_b32 s22, s23
    dd 0xbf078017    ; 04f6c: s_cmp_lg_u32 s23, 0
    dd 0xbf870112    ; 04f70: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010018, 0x00523119    ; 04f74: v_cndmask_b32_e64 v24, v25, v24, s20
    dd 0xd5010019, 0x0049151a    ; 04f7c: v_cndmask_b32_e64 v25, v26, 10, s18
    dd 0x98148016    ; 04f84: s_cselect_b32 s20, s22, 0
    dd 0x8150c117    ; 04f88: s_add_co_i32 s80, s23, -1
    dd 0xbf870112    ; 04f8c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010017, 0x004e2f18    ; 04f90: v_cndmask_b32_e64 v23, v24, v23, s19
    dd 0xd5010018, 0x00351319    ; 04f98: v_cndmask_b32_e64 v24, v25, 9, s13
    dd 0x8b135017    ; 04fa0: s_and_b32 s19, s23, s80
    dd 0xbf870112    ; 04fa4: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010016, 0x00462d17    ; 04fa8: v_cndmask_b32_e64 v22, v23, v22, s17
    dd 0xd5010017, 0x00291118    ; 04fb0: v_cndmask_b32_e64 v23, v24, 8, s10
    dd 0xbf870112    ; 04fb8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010015, 0x00422b16    ; 04fbc: v_cndmask_b32_e64 v21, v22, v21, s16
    dd 0xd5010016, 0x00250f17    ; 04fc4: v_cndmask_b32_e64 v22, v23, 7, s9
    dd 0xbf870112    ; 04fcc: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010014, 0x003e2915    ; 04fd0: v_cndmask_b32_e64 v20, v21, v20, s15
    dd 0xd5010015, 0x00210d16    ; 04fd8: v_cndmask_b32_e64 v21, v22, 6, s8
    dd 0xbf870112    ; 04fe0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010013, 0x003a2714    ; 04fe4: v_cndmask_b32_e64 v19, v20, v19, s14
    dd 0xd5010014, 0x01a90b15    ; 04fec: v_cndmask_b32_e64 v20, v21, 5, vcc_lo
    dd 0xbf870112    ; 04ff4: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010012, 0x00322513    ; 04ff8: v_cndmask_b32_e64 v18, v19, v18, s12
    dd 0xd5010013, 0x00090914    ; 05000: v_cndmask_b32_e64 v19, v20, 4, s2
    dd 0xbf870112    ; 05008: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010011, 0x002e2312    ; 0500c: v_cndmask_b32_e64 v17, v18, v17, s11
    dd 0xd5010012, 0x000d0713    ; 05014: v_cndmask_b32_e64 v18, v19, 3, s3
    dd 0xbf870112    ; 0501c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010010, 0x001e2111    ; 05020: v_cndmask_b32_e64 v16, v17, v16, s7
    dd 0xd5010011, 0x00110512    ; 05028: v_cndmask_b32_e64 v17, v18, 2, s4
    dd 0xbf870112    ; 05030: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd7600013, 0x02009f10    ; 05034: v_readlane_b32 s19, v16, s79
    dd 0xd5010010, 0x00150311    ; 0503c: v_cndmask_b32_e64 v16, v17, 1, s5
    dd 0xbf870091    ; 05044: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010010, 0x00190110    ; 05048: v_cndmask_b32_e64 v16, v16, 0, s6
    dd 0xcf452085, 0x00100083, 0x10401011    ; 05050: v_dual_lshlrev_b32 v17, 5, v16 :: v_dual_bitop2_b32 v16, 3, v16 bitop3:0x40
    dd 0xbf870091    ; 0505c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x362222ff, 0x7fffff80    ; 05060: v_and_b32_e32 v17, 0x7fffff80, v17
    dd 0xd6580010, 0x04ea2310    ; 05068: v_or3_b32 v16, v16, v17, v58
    dd 0xbfa10025    ; 05070: s_cbranch_scc0 37
    dd 0xbf870091    ; 05074: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010011, 0x005e20ff, 0x7fffffff    ; 05078: v_cndmask_b32_e64 v17, 0x7fffffff, v16, s23
    dd 0x7e2402fa, 0xff016111    ; 05084: v_mov_b32_dpp v18, v17 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0508c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x22222511    ; 05090: v_min_i32_e32 v17, v17, v18
    dd 0x7e2402fa, 0xff016211    ; 05094: v_mov_b32_dpp v18, v17 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0509c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x22222511    ; 050a0: v_min_i32_e32 v17, v17, v18
    dd 0x7e2402fa, 0xff016411    ; 050a4: v_mov_b32_dpp v18, v17 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 050ac: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x22222511    ; 050b0: v_min_i32_e32 v17, v17, v18
    dd 0x7e2402fa, 0xff016811    ; 050b4: v_mov_b32_dpp v18, v17 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf8700d1    ; 050bc: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_4) | instid1(VALU_DEP_1)
    dd 0x22222511    ; 050c0: v_min_i32_e32 v17, v17, v18
    dd 0xbf880f9f    ; 050c4: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x12001124    ; 050c8: ds_bpermute_b32 v18, v36, v17
    dd 0xbfc60000    ; 050d0: s_wait_dscnt 0x0
    dd 0x22222511    ; 050d4: v_min_i32_e32 v17, v17, v18
    dd 0xd44a0007, 0x02022310    ; 050d8: v_cmp_eq_u32_e64 s7, v16, v17
    dd 0x8b070717    ; 050e0: s_and_b32 s7, s23, s7
    dd 0xbf88ff83    ; 050e4: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd5010011, 0x001d0280    ; 050e8: v_cndmask_b32_e64 v17, 0, 1, s7
    dd 0xbf8704b1    ; 050f0: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xd44d0007, 0x02022280    ; 050f4: v_cmp_ne_u32_e64 s7, 0, v17
    dd 0xbf068007    ; 050fc: s_cmp_eq_u32 s7, 0
    dd 0xbe870807    ; 05100: s_ctz_i32_b32 s7, s7
    dd 0x98140716    ; 05104: s_cselect_b32 s20, s22, s7
    dd 0xd44a000b, 0x02020280    ; 05108: v_cmp_eq_u32_e64 s11, 0, v1
    dd 0xd44a000c, 0x02020281    ; 05110: v_cmp_eq_u32_e64 s12, 1, v1
    dd 0xd44a000e, 0x02020282    ; 05118: v_cmp_eq_u32_e64 s14, 2, v1
    dd 0xd44a000f, 0x02020283    ; 05120: v_cmp_eq_u32_e64 s15, 3, v1
    dd 0xd44a0010, 0x02020284    ; 05128: v_cmp_eq_u32_e64 s16, 4, v1
    dd 0xd44a0011, 0x02020285    ; 05130: v_cmp_eq_u32_e64 s17, 5, v1
    dd 0xd501000d, 0x00561b02    ; 05138: v_cndmask_b32_e64 v13, v2, v13, s21
    dd 0xd7600015, 0x02002910    ; 05140: v_readlane_b32 s21, v16, s20
    dd 0xd44c0007, 0x02020286    ; 05148: v_cmp_gt_u32_e64 s7, 6, v1
    dd 0xd5010010, 0x002c4c80    ; 05150: v_cndmask_b32_e64 v16, 0, s38, s11
    dd 0xd5010011, 0x002c4a80    ; 05158: v_cndmask_b32_e64 v17, 0, s37, s11
    dd 0xd5010012, 0x002c4e80    ; 05160: v_cndmask_b32_e64 v18, 0, s39, s11
    dd 0xd5010013, 0x002c5080    ; 05168: v_cndmask_b32_e64 v19, 0, s40, s11
    dd 0xd501000c, 0x004a190d    ; 05170: v_cndmask_b32_e64 v12, v13, v12, s18
    dd 0xd501000d, 0x00306910    ; 05178: v_cndmask_b32_e64 v13, v16, s52, s12
    dd 0xd5010010, 0x00305311    ; 05180: v_cndmask_b32_e64 v16, v17, s41, s12
    dd 0xd5010011, 0x00306b12    ; 05188: v_cndmask_b32_e64 v17, v18, s53, s12
    dd 0xd5010012, 0x00306d13    ; 05190: v_cndmask_b32_e64 v18, v19, s54, s12
    dd 0xd501000b, 0x0036170c    ; 05198: v_cndmask_b32_e64 v11, v12, v11, s13
    dd 0xd501000c, 0x00387d0d    ; 051a0: v_cndmask_b32_e64 v12, v13, s62, s14
    dd 0xd501000d, 0x00386f10    ; 051a8: v_cndmask_b32_e64 v13, v16, s55, s14
    dd 0xd5010010, 0x00387711    ; 051b0: v_cndmask_b32_e64 v16, v17, s59, s14
    dd 0xd5010011, 0x00388112    ; 051b8: v_cndmask_b32_e64 v17, v18, s64, s14
    dd 0xd501000a, 0x002a150b    ; 051c0: v_cndmask_b32_e64 v10, v11, v10, s10
    dd 0xd501000b, 0x003c910c    ; 051c8: v_cndmask_b32_e64 v11, v12, s72, s15
    dd 0xd501000c, 0x003c830d    ; 051d0: v_cndmask_b32_e64 v12, v13, s65, s15
    dd 0xd501000d, 0x003c8510    ; 051d8: v_cndmask_b32_e64 v13, v16, s66, s15
    dd 0xd5010010, 0x003c9311    ; 051e0: v_cndmask_b32_e64 v16, v17, s73, s15
    dd 0xd5010009, 0x0026130a    ; 051e8: v_cndmask_b32_e64 v9, v10, v9, s9
    dd 0xd501000a, 0x0040990b    ; 051f0: v_cndmask_b32_e64 v10, v11, s76, s16
    dd 0xd501000b, 0x0040950c    ; 051f8: v_cndmask_b32_e64 v11, v12, s74, s16
    dd 0xd501000c, 0x0040970d    ; 05200: v_cndmask_b32_e64 v12, v13, s75, s16
    dd 0xd501000d, 0x00409b10    ; 05208: v_cndmask_b32_e64 v13, v16, s77, s16
    dd 0xd5010008, 0x00221109    ; 05210: v_cndmask_b32_e64 v8, v9, v8, s8
    dd 0xd501000a, 0x0044270a    ; 05218: v_cndmask_b32_e64 v10, v10, s19, s17
    dd 0xaa888638    ; 05220: s_mul_u64 s[8:9], s[56:57], 6
    dd 0xd5010009, 0x00449d0c    ; 05224: v_cndmask_b32_e64 v9, v12, s78, s17
    dd 0xd501001d, 0x00442b0d    ; 0522c: v_cndmask_b32_e64 v29, v13, s21, s17
    dd 0x020e0f08    ; 05234: v_cndmask_b32_e32 v7, v8, v7, vcc_lo
    dd 0xbf870091    ; 05238: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010006, 0x000a0d07    ; 0523c: v_cndmask_b32_e64 v6, v7, v6, s2
    dd 0xd5010005, 0x000e0b06    ; 05244: v_cndmask_b32_e64 v5, v6, v5, s3
    dd 0xbf870091    ; 0524c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010004, 0x00120905    ; 05250: v_cndmask_b32_e64 v4, v5, v4, s4
    dd 0xd5010003, 0x00160704    ; 05258: v_cndmask_b32_e64 v3, v4, v3, s5
    dd 0xbf870091    ; 05260: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010002, 0x001a0503    ; 05264: v_cndmask_b32_e64 v2, v3, v2, s6
    dd 0xd7600003, 0x02002902    ; 0526c: v_readlane_b32 s3, v2, s20
    dd 0xbf870001    ; 05274: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd5010008, 0x0044070b    ; 05278: v_cndmask_b32_e64 v8, v11, s3, s17
    dd 0xbe842007    ; 05280: s_and_saveexec_b32 s4, s7
    dd 0xbfa50054    ; 05284: s_cbranch_execz 84
    dd 0xd60b0002, 0x04050d39    ; 05288: v_mad_u32_u24 v2, v57, 6, v1
    dd 0x7e060280    ; 05290: v_mov_b32_e32 v3, 0
    dd 0xa0058026    ; 05294: s_add_f32 s5, s38, 0
    dd 0x8b021a7e    ; 05298: s_and_b32 s2, exec_lo, s26
    dd 0xbf870112    ; 0529c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x30160482    ; 052a0: v_lshlrev_b32_e32 v11, 2, v2
    dd 0x50080408    ; 052a4: v_add_nc_u64_e32 v[4:5], s[8:9], v[2:3]
    dd 0xa0053405    ; 052a8: s_add_f32 s5, s5, s52
    dd 0xbf881f9f    ; 052ac: s_wait_alu depctr_va_vdst(1)
    dd 0xd8341200, 0x0000090b    ; 052b0: ds_store_b32 v11, v9 offset:4608
    dd 0xa0053e05    ; 052b8: s_add_f32 s5, s5, s62
    dd 0x3e080882    ; 052bc: v_lshlrev_b64_e32 v[4:5], 2, v[4:5]
    dd 0xbf87009a    ; 052c0: s_delay_alu instid0(SALU_CYCLE_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xa0054805    ; 052c4: s_add_f32 s5, s5, s72
    dd 0x500c082e    ; 052c8: v_add_nc_u64_e32 v[6:7], s[46:47], v[4:5]
    dd 0x50080830    ; 052cc: v_add_nc_u64_e32 v[4:5], s[48:49], v[4:5]
    dd 0xbf870599    ; 052d0: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_3)
    dd 0xa0054c05    ; 052d4: s_add_f32 s5, s5, s76
    dd 0xa0051305    ; 052d8: s_add_f32 s5, s5, s19
    dd 0xbf87059b    ; 052dc: s_delay_alu instid0(SALU_CYCLE_3) | instskip(NEXT) | instid1(SALU_CYCLE_3)
    dd 0xa005ff05, 0x1e3ce508    ; 052e0: s_add_f32 s5, s5, 0x1e3ce508
    dd 0xd6fc7c03, 0x04280a05    ; 052e8: v_div_scale_f32 v3, null, s5, s5, v10
    dd 0xd6fc6a0c, 0x04280b0a    ; 052f0: v_div_scale_f32 v12, vcc_lo, v10, s5, v10
    dd 0xbf8702a2    ; 052f8: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(TRANS32_DEP_1)
    dd 0x7e1a5503    ; 052fc: v_rcp_f32_e32 v13, v3
    dd 0x7e000000    ; 05300: v_nop
    dd 0xd6130010, 0x23ca1b03    ; 05304: v_fma_f32 v16, -v3, v13, 1.0
    dd 0xbf870091    ; 0530c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x561a1b10    ; 05310: v_fmac_f32_e32 v13, v16, v13
    dd 0x10201b0c    ; 05314: v_mul_f32_e32 v16, v12, v13
    dd 0xbf870091    ; 05318: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6130011, 0x24322103    ; 0531c: v_fma_f32 v17, -v3, v16, v12
    dd 0x56201b11    ; 05324: v_fmac_f32_e32 v16, v17, v13
    dd 0xbf870091    ; 05328: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6130003, 0x24322103    ; 0532c: v_fma_f32 v3, -v3, v16, v12
    dd 0xd6370003, 0x04421b03    ; 05334: v_div_fmas_f32 v3, v3, v13, v16
    dd 0xbf870091    ; 0533c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6270003, 0x04280b03    ; 05340: v_div_fixup_f32 v3, v3, s5, v10
    dd 0x1006063f    ; 05348: v_mul_f32_e32 v3, s63, v3
    dd 0xbeea0002    ; 0534c: s_mov_b32 vcc_lo, s2
    dd 0xbfa30009    ; 05350: s_cbranch_vccz 9
    dd 0xbf880f9f    ; 05354: s_wait_alu depctr_va_vdst(0)
    dd 0xee06807c, 0x04880000, 0x00000006    ; 05358: global_store_b32 v[6:7], v9, off scope:SCOPE_DEV
    dd 0xbfc50000    ; 05364: s_wait_xcnt 0x0
    dd 0xee06807c, 0x01880000, 0x00000004    ; 05368: global_store_b32 v[4:5], v3, off scope:SCOPE_DEV
    dd 0xbfa0000c    ; 05374: s_branch 12
    dd 0xbf880f9f    ; 05378: s_wait_alu depctr_va_vdst(0)
    dd 0xee06807c, 0x04800000, 0x00000006    ; 0537c: global_store_b32 v[6:7], v9, off
    dd 0xee06807c, 0x01800000, 0x00000004    ; 05388: global_store_b32 v[4:5], v3, off
    dd 0x4a1416ff, 0x0000a800    ; 05394: v_add_nc_u32_e32 v10, 0xa800, v11
    dd 0xbf880f9f    ; 0539c: s_wait_alu depctr_va_vdst(0)
    dd 0xd8386000, 0x0003090a    ; 053a0: ds_store_2addr_b32 v10, v9, v3 offset1:96
    dd 0xbfc50000    ; 053a8: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 053ac: s_wait_alu depctr_vm_vsrc(0)
    dd 0x32060483    ; 053b0: v_lshrrev_b32_e32 v3, 3, v2
    dd 0xd5180002, 0x02010302    ; 053b4: v_lshlrev_b32_e64 v2, v2, 1
    dd 0xbf870092    ; 053bc: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x3606068c    ; 053c0: v_and_b32_e32 v3, 12, v3
    dd 0xd6350003, 0x040d1909    ; 053c4: v_mad_u32 v3, v9, 12, v3
    dd 0xbf880f9f    ; 053cc: s_wait_alu depctr_va_vdst(0)
    dd 0xd8280000, 0x00000203    ; 053d0: ds_or_b32 v3, v2
    dd 0x8c7e047e    ; 053d8: s_or_b32 exec_lo, exec_lo, s4
    dd 0x8b040107    ; 053dc: s_and_b32 s4, s7, s1
    dd 0xbe820018    ; 053e0: s_mov_b32 s2, s24
    dd 0xbe812004    ; 053e4: s_and_saveexec_b32 s1, s4
    dd 0xbfa5004b    ; 053e8: s_cbranch_execz 75
    dd 0xd60b001e, 0x04050d0f    ; 053ec: v_mad_u32_u24 v30, v15, 6, v1
    dd 0x7e3e0280    ; 053f4: v_mov_b32_e32 v31, 0
    dd 0xa0028025    ; 053f8: s_add_f32 s2, s37, 0
    dd 0x8b047e1a    ; 053fc: s_and_b32 s4, s26, exec_lo
    dd 0xbf870002    ; 05400: s_delay_alu instid0(VALU_DEP_2)
    dd 0x300c3c82    ; 05404: v_lshlrev_b32_e32 v6, 2, v30
    dd 0xbf88ff83    ; 05408: s_wait_alu depctr_vm_vsrc(0)
    dd 0x50043c08    ; 0540c: v_add_nc_u64_e32 v[2:3], s[8:9], v[30:31]
    dd 0xa0022902    ; 05410: s_add_f32 s2, s2, s41
    dd 0xbf881f9f    ; 05414: s_wait_alu depctr_va_vdst(1)
    dd 0xd8341200, 0x00001d06    ; 05418: ds_store_b32 v6, v29 offset:4608
    dd 0xa0023702    ; 05420: s_add_f32 s2, s2, s55
    dd 0x3e040482    ; 05424: v_lshlrev_b64_e32 v[2:3], 2, v[2:3]
    dd 0xbf87009a    ; 05428: s_delay_alu instid0(SALU_CYCLE_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xa0024102    ; 0542c: s_add_f32 s2, s2, s65
    dd 0x5008042e    ; 05430: v_add_nc_u64_e32 v[4:5], s[46:47], v[2:3]
    dd 0x50040430    ; 05434: v_add_nc_u64_e32 v[2:3], s[48:49], v[2:3]
    dd 0xbf870599    ; 05438: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_3)
    dd 0xa0024a02    ; 0543c: s_add_f32 s2, s2, s74
    dd 0xa0020302    ; 05440: s_add_f32 s2, s2, s3
    dd 0xbf87059b    ; 05444: s_delay_alu instid0(SALU_CYCLE_3) | instskip(NEXT) | instid1(SALU_CYCLE_3)
    dd 0xa002ff02, 0x1e3ce508    ; 05448: s_add_f32 s2, s2, 0x1e3ce508
    dd 0xd6fc7c07, 0x04200402    ; 05450: v_div_scale_f32 v7, null, s2, s2, v8
    dd 0xd6fc6a09, 0x04200508    ; 05458: v_div_scale_f32 v9, vcc_lo, v8, s2, v8
    dd 0xbf8702a2    ; 05460: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(TRANS32_DEP_1)
    dd 0x7e145507    ; 05464: v_rcp_f32_e32 v10, v7
    dd 0x7e000000    ; 05468: v_nop
    dd 0xd613000b, 0x23ca1507    ; 0546c: v_fma_f32 v11, -v7, v10, 1.0
    dd 0xbf870091    ; 05474: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x5614150b    ; 05478: v_fmac_f32_e32 v10, v11, v10
    dd 0x10161509    ; 0547c: v_mul_f32_e32 v11, v9, v10
    dd 0xbf870091    ; 05480: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd613000c, 0x24261707    ; 05484: v_fma_f32 v12, -v7, v11, v9
    dd 0x5616150c    ; 0548c: v_fmac_f32_e32 v11, v12, v10
    dd 0xbf870091    ; 05490: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6130007, 0x24261707    ; 05494: v_fma_f32 v7, -v7, v11, v9
    dd 0xd6370007, 0x042e1507    ; 0549c: v_div_fmas_f32 v7, v7, v10, v11
    dd 0xbf870091    ; 054a4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6270007, 0x04200507    ; 054a8: v_div_fixup_f32 v7, v7, s2, v8
    dd 0x100e0e3f    ; 054b0: v_mul_f32_e32 v7, s63, v7
    dd 0xbfa1000a    ; 054b4: s_cbranch_scc0 10
    dd 0xbf880f9f    ; 054b8: s_wait_alu depctr_va_vdst(0)
    dd 0xee06807c, 0x0e880000, 0x00000004    ; 054bc: global_store_b32 v[4:5], v29, off scope:SCOPE_DEV
    dd 0xbfc50000    ; 054c8: s_wait_xcnt 0x0
    dd 0xee06807c, 0x03880000, 0x00000002    ; 054cc: global_store_b32 v[2:3], v7, off scope:SCOPE_DEV
    dd 0x8c027e18    ; 054d8: s_or_b32 s2, s24, exec_lo
    dd 0xbfa0000e    ; 054dc: s_branch 14
    dd 0xbf880f9f    ; 054e0: s_wait_alu depctr_va_vdst(0)
    dd 0xee06807c, 0x0e800000, 0x00000004    ; 054e4: global_store_b32 v[4:5], v29, off
    dd 0xee06807c, 0x03800000, 0x00000002    ; 054f0: global_store_b32 v[2:3], v7, off
    dd 0xbf88ff83    ; 054fc: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a0c0cff, 0x0000a800    ; 05500: v_add_nc_u32_e32 v6, 0xa800, v6
    dd 0x8c027e18    ; 05508: s_or_b32 s2, s24, exec_lo
    dd 0xbf880f9f    ; 0550c: s_wait_alu depctr_va_vdst(0)
    dd 0xd8386000, 0x00071d06    ; 05510: ds_store_2addr_b32 v6, v29, v7 offset1:96
    dd 0xbfc50000    ; 05518: s_wait_xcnt 0x0
    dd 0x8c7e017e    ; 0551c: s_or_b32 exec_lo, exec_lo, s1
    dd 0xbf8704a9    ; 05520: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x91017e18    ; 05524: s_and_not1_b32 s1, s24, exec_lo
    dd 0x8b027e02    ; 05528: s_and_b32 s2, s2, exec_lo
    dd 0x8c180201    ; 0552c: s_or_b32 s24, s1, s2
    dd 0x8c7e197e    ; 05530: s_or_b32 exec_lo, exec_lo, s25
    dd 0xbe812018    ; 05534: s_and_saveexec_b32 s1, s24
    dd 0xbfa5000c    ; 05538: s_cbranch_execz 12
    dd 0xbf88ff83    ; 0553c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x32043c83    ; 05540: v_lshrrev_b32_e32 v2, 3, v30
    dd 0xd5180003, 0x0201031e    ; 05544: v_lshlrev_b32_e64 v3, v30, 1
    dd 0xbf870092    ; 0554c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x360404ff, 0x1ffffffc    ; 05550: v_and_b32_e32 v2, 0x1ffffffc, v2
    dd 0xd6350002, 0x0409191d    ; 05558: v_mad_u32 v2, v29, 12, v2
    dd 0xbf880f9f    ; 05560: s_wait_alu depctr_va_vdst(0)
    dd 0xd8280000, 0x00000302    ; 05564: ds_or_b32 v2, v3
    dd 0x8c7e017e    ; 0556c: s_or_b32 exec_lo, exec_lo, s1
    dd 0xbfc90000    ; 05570: s_wait_storecnt_dscnt 0x0
    dd 0xbe804ec1    ; 05574: s_barrier_signal -1
    dd 0x8502821d    ; 05578: s_lshr_b32 s2, s29, 2
    dd 0x96041c1d    ; 0557c: s_mul_i32 s4, s29, s28
    dd 0xbf94ffff    ; 05580: s_barrier_wait 0xffff
    dd 0xbe81007e    ; 05584: s_mov_b32 s1, exec_lo
    dd 0x7d980002    ; 05588: v_cmpx_gt_u32_e32 s2, v0
    dd 0xbfa50046    ; 0558c: s_cbranch_execz 70
    dd 0x161400b0    ; 05590: v_mul_u32_u24_e32 v10, 48, v0
    dd 0xbe850080    ; 05594: s_mov_b32 s5, 0
    dd 0x863b9f3a    ; 05598: s_ashr_i32 s59, s58, 31
    dd 0x84868204    ; 0559c: s_lshl_b64 s[6:7], s[4:5], 2
    dd 0xbe830005    ; 055a0: s_mov_b32 s3, s5
    dd 0xa986062a    ; 055a4: s_add_nc_u64 s[6:7], s[42:43], s[6:7]
    dd 0xbf880f83    ; 055a8: s_wait_alu depctr_va_vdst(0) depctr_vm_vsrc(0)
    dd 0xdbfc0000, 0x0200000a    ; 055ac: ds_load_b128 v[2:5], v10
    dd 0xdbfc0010, 0x0600000a    ; 055b4: ds_load_b128 v[6:9], v10 offset:16
    dd 0xbf88ff83    ; 055bc: s_wait_alu depctr_vm_vsrc(0)
    dd 0xdbfc0020, 0x0a00000a    ; 055c0: ds_load_b128 v[10:13], v10 offset:32
    dd 0xaa82023a    ; 055c8: s_mul_u64 s[2:3], s[58:59], s[2:3]
    dd 0xbf870499    ; 055cc: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x84828202    ; 055d0: s_lshl_b64 s[2:3], s[2:3], 2
    dd 0xa9820206    ; 055d4: s_add_nc_u64 s[2:3], s[6:7], s[2:3]
    dd 0xbfc60002    ; 055d8: s_wait_dscnt 0x2
    dd 0xd71e0005, 0x02010105    ; 055dc: v_bcnt_u32_b32 v5, v5, 0
    dd 0xbfc60001    ; 055e4: s_wait_dscnt 0x1
    dd 0xd71e0008, 0x02010108    ; 055e8: v_bcnt_u32_b32 v8, v8, 0
    dd 0xbfc60000    ; 055f0: s_wait_dscnt 0x0
    dd 0xd71e000b, 0x0201010b    ; 055f4: v_bcnt_u32_b32 v11, v11, 0
    dd 0xd71e0002, 0x02010102    ; 055fc: v_bcnt_u32_b32 v2, v2, 0
    dd 0xd71e000c, 0x0201010c    ; 05604: v_bcnt_u32_b32 v12, v12, 0
    dd 0xd71e0009, 0x02010109    ; 0560c: v_bcnt_u32_b32 v9, v9, 0
    dd 0xd71e0006, 0x02010106    ; 05614: v_bcnt_u32_b32 v6, v6, 0
    dd 0xd71e0003, 0x02010103    ; 0561c: v_bcnt_u32_b32 v3, v3, 0
    dd 0xd71e000d, 0x0201010d    ; 05624: v_bcnt_u32_b32 v13, v13, 0
    dd 0xbf88ff83    ; 0562c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd71e000a, 0x0201010a    ; 05630: v_bcnt_u32_b32 v10, v10, 0
    dd 0xd71e0007, 0x02010107    ; 05638: v_bcnt_u32_b32 v7, v7, 0
    dd 0xd71e0004, 0x02010104    ; 05640: v_bcnt_u32_b32 v4, v4, 0
    dd 0xd655000b, 0x0436170c    ; 05648: v_add3_u32 v11, v12, v11, v13
    dd 0xbf870214    ; 05650: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd6550008, 0x042a1109    ; 05654: v_add3_u32 v8, v9, v8, v10
    dd 0xd6550005, 0x041e0b06    ; 0565c: v_add3_u32 v5, v6, v5, v7
    dd 0xbf870214    ; 05664: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd6550003, 0x04120503    ; 05668: v_add3_u32 v3, v3, v2, v4
    dd 0xd7380002, 0x02021688    ; 05670: v_lshlrev_b16 v2.l, 8, v11.l
    dd 0xbf870113    ; 05678: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd7384002, 0x02020a88    ; 0567c: v_lshlrev_b16 v2.h, 8, v5.l op_sel:[0,0,1]
    dd 0xd7634003, 0x02020508    ; 05684: v_or_b16 v3.h, v8.l, v2.l op_sel:[0,0,1]
    dd 0xbf870002    ; 0568c: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd7631003, 0x02020503    ; 05690: v_or_b16 v3.l, v3.l, v2.h op_sel:[0,1,0]
    dd 0xbf880f9f    ; 05698: s_wait_alu depctr_va_vdst(0)
    dd 0xee068002, 0x01890000, 0x00000000    ; 0569c: global_store_b32 v0, v3, s[2:3] scale_offset scope:SCOPE_DEV
    dd 0xbfc50000    ; 056a8: s_wait_xcnt 0x0
    dd 0x8c7e017e    ; 056ac: s_or_b32 exec_lo, exec_lo, s1
    dd 0x96431e43    ; 056b0: s_mul_i32 s67, s67, s30
    dd 0xbf870009    ; 056b4: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xd4430001, 0x02020043    ; 056b8: v_cmp_le_i32_e64 s1, s67, v0
    dd 0xbe82007e    ; 056c0: s_mov_b32 s2, exec_lo
    dd 0x7d880043    ; 056c4: v_cmpx_gt_i32_e32 s67, v0
    dd 0xbfa50072    ; 056c8: s_cbranch_execz 114
    dd 0xbf88ff83    ; 056cc: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf455082, 0x00000085, 0x04000002    ; 056d0: v_dual_lshlrev_b32 v2, 2, v0 :: v_dual_lshrrev_b32 v4, 5, v0
    dd 0x7e0a0280    ; 056dc: v_mov_b32_e32 v5, 0
    dd 0xbf881f9f    ; 056e0: s_wait_alu depctr_va_vdst(1)
    dd 0xd8d81200, 0x03000002    ; 056e4: ds_load_b32 v3, v2 offset:4608
    dd 0xbe83007e    ; 056ec: s_mov_b32 s3, exec_lo
    dd 0x7d9a0880    ; 056f0: v_cmpx_ne_u32_e32 0, v4
    dd 0xbfa50041    ; 056f4: s_cbranch_execz 65
    dd 0xca100080, 0x05060080    ; 056f8: v_dual_mov_b32 v5, 0 :: v_dual_mov_b32 v6, 0
    dd 0xbe8600c1    ; 05700: s_mov_b32 s6, -1
    dd 0xbe85007e    ; 05704: s_mov_b32 s5, exec_lo
    dd 0x7d9a0881    ; 05708: v_cmpx_ne_u32_e32 1, v4
    dd 0xbfa5001f    ; 0570c: s_cbranch_execz 31
    dd 0xbfc60000    ; 05710: s_wait_dscnt 0x0
    dd 0xd72c0007, 0x02011903    ; 05714: v_mul_lo_u32 v7, v3, 12
    dd 0xcf212080, 0x00000086, 0x06400405    ; 0571c: v_dual_mov_b32 v5, 0 :: v_dual_bitop2_b32 v6, 6, v4 bitop3:0x40
    dd 0x7e100280    ; 05728: v_mov_b32_e32 v8, 0
    dd 0xbe860080    ; 0572c: s_mov_b32 s6, 0
    dd 0xbf870002    ; 05730: s_delay_alu instid0(VALU_DEP_2)
    dd 0x7e120306    ; 05734: v_mov_b32_e32 v9, v6
    dd 0xbf870001    ; 05738: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4a1212c2    ; 0573c: v_add_nc_u32_e32 v9, -2, v9
    dd 0xbf881f9f    ; 05740: s_wait_alu depctr_va_vdst(1)
    dd 0xd8dc0100, 0x0a000007    ; 05744: ds_load_2addr_b32 v[10:11], v7 offset1:1
    dd 0xbf88ff83    ; 0574c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a0e0e88    ; 05750: v_add_nc_u32_e32 v7, 8, v7
    dd 0x7c941280    ; 05754: v_cmp_eq_u32_e32 vcc_lo, 0, v9
    dd 0x8c06066a    ; 05758: s_or_b32 s6, vcc_lo, s6
    dd 0xbfc60000    ; 0575c: s_wait_dscnt 0x0
    dd 0xd71e0008, 0x0202110b    ; 05760: v_bcnt_u32_b32 v8, v11, v8
    dd 0xd71e0005, 0x02020b0a    ; 05768: v_bcnt_u32_b32 v5, v10, v5
    dd 0x917e067e    ; 05770: s_and_not1_b32 exec_lo, exec_lo, s6
    dd 0xbfa6fff0    ; 05774: s_cbranch_execnz 65520
    dd 0x8c7e067e    ; 05778: s_or_b32 exec_lo, exec_lo, s6
    dd 0xbf870001    ; 0577c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4a0a1105    ; 05780: v_add_nc_u32_e32 v5, v5, v8
    dd 0x7c9a0d04    ; 05784: v_cmp_ne_u32_e32 vcc_lo, v4, v6
    dd 0x92067e6a    ; 05788: s_or_not1_b32 s6, vcc_lo, exec_lo
    dd 0x8c7e057e    ; 0578c: s_or_b32 exec_lo, exec_lo, s5
    dd 0xbe852006    ; 05790: s_and_saveexec_b32 s5, s6
    dd 0xbfa50017    ; 05794: s_cbranch_execz 23
    dd 0xcf511104, 0x00060082, 0x06000607    ; 05798: v_dual_sub_nc_u32 v7, v4, v6 :: v_dual_lshlrev_b32 v6, 2, v6
    dd 0xbe860080    ; 057a4: s_mov_b32 s6, 0
    dd 0xbfc60000    ; 057a8: s_wait_dscnt 0x0
    dd 0xbf870001    ; 057ac: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd6350006, 0x04191903    ; 057b0: v_mad_u32 v6, v3, 12, v6
    dd 0xbf870002    ; 057b8: s_delay_alu instid0(VALU_DEP_2)
    dd 0x4a0e0ec1    ; 057bc: v_add_nc_u32_e32 v7, -1, v7
    dd 0xbf881f9f    ; 057c0: s_wait_alu depctr_va_vdst(1)
    dd 0xd8d80000, 0x08000006    ; 057c4: ds_load_b32 v8, v6
    dd 0xbf88ff83    ; 057cc: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a0c0c84    ; 057d0: v_add_nc_u32_e32 v6, 4, v6
    dd 0x7c940e80    ; 057d4: v_cmp_eq_u32_e32 vcc_lo, 0, v7
    dd 0x8c06066a    ; 057d8: s_or_b32 s6, vcc_lo, s6
    dd 0xbfc60000    ; 057dc: s_wait_dscnt 0x0
    dd 0xd71e0005, 0x02020b08    ; 057e0: v_bcnt_u32_b32 v5, v8, v5
    dd 0x917e067e    ; 057e8: s_and_not1_b32 exec_lo, exec_lo, s6
    dd 0xbfa6fff2    ; 057ec: s_cbranch_execnz 65522
    dd 0x8c7e067e    ; 057f0: s_or_b32 exec_lo, exec_lo, s6
    dd 0xbf870009    ; 057f4: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8c7e057e    ; 057f8: s_or_b32 exec_lo, exec_lo, s5
    dd 0xbf8700c9    ; 057fc: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_3) | instid1(VALU_DEP_1)
    dd 0x8c7e037e    ; 05800: s_or_b32 exec_lo, exec_lo, s3
    dd 0x30080882    ; 05804: v_lshlrev_b32_e32 v4, 2, v4
    dd 0x8b6a1a7e    ; 05808: s_and_b32 vcc_lo, exec_lo, s26
    dd 0xbfc60000    ; 0580c: s_wait_dscnt 0x0
    dd 0xd6350003, 0x04111903    ; 05810: v_mad_u32 v3, v3, 12, v4
    dd 0xbf880f9f    ; 05818: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d80000, 0x03000003    ; 0581c: ds_load_b32 v3, v3
    dd 0xbfc60000    ; 05824: s_wait_dscnt 0x0
    dd 0xd6100001, 0x04050103    ; 05828: v_bfe_u32 v1, v3, 0, v1
    dd 0xbf870001    ; 05830: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd71e0001, 0x02020b01    ; 05834: v_bcnt_u32_b32 v1, v1, v5
    dd 0xbfa30012    ; 0583c: s_cbranch_vccz 18
    dd 0xbe850080    ; 05840: s_mov_b32 s5, 0
    dd 0x96061d21    ; 05844: s_mul_i32 s6, s33, s29
    dd 0x84888204    ; 05848: s_lshl_b64 s[8:9], s[4:5], 2
    dd 0xbe8a001e    ; 0584c: s_mov_b32 s10, s30
    dd 0xa988082a    ; 05850: s_add_nc_u64 s[8:9], s[42:43], s[8:9]
    dd 0xbe870005    ; 05854: s_mov_b32 s7, s5
    dd 0xbe8b0005    ; 05858: s_mov_b32 s11, s5
    dd 0x84868206    ; 0585c: s_lshl_b64 s[6:7], s[6:7], 2
    dd 0xaa8a0a38    ; 05860: s_mul_u64 s[10:11], s[56:57], s[10:11]
    dd 0xa9860608    ; 05864: s_add_nc_u64 s[6:7], s[8:9], s[6:7]
    dd 0x8488820a    ; 05868: s_lshl_b64 s[8:9], s[10:11], 2
    dd 0xbf870009    ; 0586c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xa9860806    ; 05870: s_add_nc_u64 s[6:7], s[6:7], s[8:9]
    dd 0xbf880f9f    ; 05874: s_wait_alu depctr_va_vdst(0)
    dd 0xee068006, 0x00890000, 0x00000000    ; 05878: global_store_b32 v0, v1, s[6:7] scale_offset scope:SCOPE_DEV
    dd 0xbfa00003    ; 05884: s_branch 3
    dd 0xbf880f9f    ; 05888: s_wait_alu depctr_va_vdst(0)
    dd 0xd834ab00, 0x00000102    ; 0588c: ds_store_b32 v2, v1 offset:43776
    dd 0x8c7e027e    ; 05894: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbfc10000    ; 05898: s_wait_storecnt 0x0
    dd 0xbe804ec1    ; 0589c: s_barrier_signal -1
    dd 0x8b6a1a7e    ; 058a0: s_and_b32 vcc_lo, exec_lo, s26
    dd 0xbf94ffff    ; 058a4: s_barrier_wait 0xffff
    dd 0xbfa30030    ; 058a8: s_cbranch_vccz 48
    dd 0xbe822000    ; 058ac: s_and_saveexec_b32 s2, s0
    dd 0xbfa50020    ; 058b0: s_cbranch_execz 32
    dd 0xbf88ff83    ; 058b4: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd71f0001, 0x0201007e    ; 058b8: v_mbcnt_lo_u32_b32 v1, exec_lo, 0
    dd 0xbe85007e    ; 058c0: s_mov_b32 s5, exec_lo
    dd 0xbe83007e    ; 058c4: s_mov_b32 s3, exec_lo
    dd 0xbf870001    ; 058c8: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d940280    ; 058cc: v_cmpx_eq_u32_e32 0, v1
    dd 0xbfa50008    ; 058d0: s_cbranch_execz 8
    dd 0x7e040280    ; 058d4: v_mov_b32_e32 v2, 0
    dd 0xbe851805    ; 058d8: s_bcnt1_i32_b32 s5, s5
    dd 0xbf870009    ; 058dc: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x7e060205    ; 058e0: v_mov_b32_e32 v3, s5
    dd 0xbf880f9f    ; 058e4: s_wait_alu depctr_va_vdst(0)
    dd 0xee0d402c, 0x01980002, 0x00000002    ; 058e8: global_atomic_add_u32 v2, v2, v3, s[44:45] th:TH_ATOMIC_RETURN scope:SCOPE_DEV
    dd 0xbfc50000    ; 058f4: s_wait_xcnt 0x0
    dd 0x8c7e037e    ; 058f8: s_or_b32 exec_lo, exec_lo, s3
    dd 0xbfc00000    ; 058fc: s_wait_loadcnt 0x0
    dd 0x7e060502    ; 05900: v_readfirstlane_b32 s3, v2
    dd 0xbf88ff83    ; 05904: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e0402ff, 0x00022000    ; 05908: v_mov_b32_e32 v2, 0x22000
    dd 0x8105c121    ; 05910: s_add_co_i32 s5, s33, -1
    dd 0x4a020203    ; 05914: v_add_nc_u32_e32 v1, s3, v1
    dd 0xbf870001    ; 05918: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7c940205    ; 0591c: v_cmp_eq_u32_e32 vcc_lo, s5, v1
    dd 0xd5010001, 0x01a90280    ; 05920: v_cndmask_b32_e64 v1, 0, 1, vcc_lo
    dd 0xbf880f9f    ; 05928: s_wait_alu depctr_va_vdst(0)
    dd 0xd8340000, 0x00000102    ; 0592c: ds_store_b32 v2, v1
    dd 0x8c7e027e    ; 05934: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbfc90000    ; 05938: s_wait_storecnt_dscnt 0x0
    dd 0xbe804ec1    ; 0593c: s_barrier_signal -1
    dd 0xbf88ff83    ; 05940: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e0202ff, 0x00022000    ; 05944: v_mov_b32_e32 v1, 0x22000
    dd 0xbf94ffff    ; 0594c: s_barrier_wait 0xffff
    dd 0xbf880f9f    ; 05950: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d80000, 0x01000001    ; 05954: ds_load_b32 v1, v1
    dd 0xbfc60000    ; 0595c: s_wait_dscnt 0x0
    dd 0x7c940280    ; 05960: v_cmp_eq_u32_e32 vcc_lo, 0, v1
    dd 0xbfa30059    ; 05964: s_cbranch_vccz 89
    dd 0xbfa00998    ; 05968: s_branch 2456
    dd 0xbf08901c    ; 0596c: s_cmp_gt_u32 s28, 16
    dd 0x980280c1    ; 05970: s_cselect_b32 s2, -1, 0
    dd 0xbf870499    ; 05974: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8b030200    ; 05978: s_and_b32 s3, s0, s2
    dd 0xbe822003    ; 0597c: s_and_saveexec_b32 s2, s3
    dd 0xbfa5004d    ; 05980: s_cbranch_execz 77
    dd 0xbf88ff83    ; 05984: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd71f0001, 0x0201007e    ; 05988: v_mbcnt_lo_u32_b32 v1, exec_lo, 0
    dd 0xbe85007e    ; 05990: s_mov_b32 s5, exec_lo
    dd 0xbe83007e    ; 05994: s_mov_b32 s3, exec_lo
    dd 0xbf870001    ; 05998: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d940280    ; 0599c: v_cmpx_eq_u32_e32 0, v1
    dd 0xbfa50008    ; 059a0: s_cbranch_execz 8
    dd 0x7e040280    ; 059a4: v_mov_b32_e32 v2, 0
    dd 0xbe851805    ; 059a8: s_bcnt1_i32_b32 s5, s5
    dd 0xbf870009    ; 059ac: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x7e060205    ; 059b0: v_mov_b32_e32 v3, s5
    dd 0xbf880f9f    ; 059b4: s_wait_alu depctr_va_vdst(0)
    dd 0xee0d402c, 0x01980002, 0x00000002    ; 059b8: global_atomic_add_u32 v2, v2, v3, s[44:45] th:TH_ATOMIC_RETURN scope:SCOPE_DEV
    dd 0xbfc50000    ; 059c4: s_wait_xcnt 0x0
    dd 0x8c7e037e    ; 059c8: s_or_b32 exec_lo, exec_lo, s3
    dd 0xbfc00000    ; 059cc: s_wait_loadcnt 0x0
    dd 0x7e0a0502    ; 059d0: v_readfirstlane_b32 s5, v2
    dd 0x8103c121    ; 059d4: s_add_co_i32 s3, s33, -1
    dd 0x4a020205    ; 059d8: v_add_nc_u32_e32 v1, s5, v1
    dd 0xbe85007e    ; 059dc: s_mov_b32 s5, exec_lo
    dd 0xbf870001    ; 059e0: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a0203    ; 059e4: v_cmpx_ne_u32_e32 s3, v1
    dd 0xbfa50010    ; 059e8: s_cbranch_execz 16
    dd 0x7e020280    ; 059ec: v_mov_b32_e32 v1, 0
    dd 0xbf880f83    ; 059f0: s_wait_alu depctr_va_vdst(0) depctr_vm_vsrc(0)
    dd 0xee05002c, 0x00080002, 0x00000001    ; 059f4: global_load_b32 v2, v1, s[44:45] scope:SCOPE_DEV
    dd 0xbfc00000    ; 05a00: s_wait_loadcnt 0x0
    dd 0x7c940421    ; 05a04: v_cmp_eq_u32_e32 vcc_lo, s33, v2
    dd 0xbfa40008    ; 05a08: s_cbranch_vccnz 8
    dd 0xbf830000    ; 05a0c: s_sleep 0
    dd 0xbf880f9f    ; 05a10: s_wait_alu depctr_va_vdst(0)
    dd 0xee05002c, 0x00080002, 0x00000001    ; 05a14: global_load_b32 v2, v1, s[44:45] scope:SCOPE_DEV
    dd 0xbfc00000    ; 05a20: s_wait_loadcnt 0x0
    dd 0x7c9a0421    ; 05a24: v_cmp_ne_u32_e32 vcc_lo, s33, v2
    dd 0xbfa4fff8    ; 05a28: s_cbranch_vccnz 65528
    dd 0x8c7e057e    ; 05a2c: s_or_b32 exec_lo, exec_lo, s5
    dd 0xbf88ff83    ; 05a30: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd71f0001, 0x0201007e    ; 05a34: v_mbcnt_lo_u32_b32 v1, exec_lo, 0
    dd 0xbe86007e    ; 05a3c: s_mov_b32 s6, exec_lo
    dd 0xbe85007e    ; 05a40: s_mov_b32 s5, exec_lo
    dd 0xbf870001    ; 05a44: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d940280    ; 05a48: v_cmpx_eq_u32_e32 0, v1
    dd 0xbfa50008    ; 05a4c: s_cbranch_execz 8
    dd 0x7e040280    ; 05a50: v_mov_b32_e32 v2, 0
    dd 0xbe861806    ; 05a54: s_bcnt1_i32_b32 s6, s6
    dd 0xbf870009    ; 05a58: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x7e060206    ; 05a5c: v_mov_b32_e32 v3, s6
    dd 0xbf880f9f    ; 05a60: s_wait_alu depctr_va_vdst(0)
    dd 0xee0d402c, 0x01980002, 0x00010402    ; 05a64: global_atomic_add_u32 v2, v2, v3, s[44:45] offset:260 th:TH_ATOMIC_RETURN scope:SCOPE_DEV
    dd 0xbfc50000    ; 05a70: s_wait_xcnt 0x0
    dd 0x8c7e057e    ; 05a74: s_or_b32 exec_lo, exec_lo, s5
    dd 0xbfc00000    ; 05a78: s_wait_loadcnt 0x0
    dd 0x7e0a0502    ; 05a7c: v_readfirstlane_b32 s5, v2
    dd 0xbf870091    ; 05a80: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a020205    ; 05a84: v_add_nc_u32_e32 v1, s5, v1
    dd 0x7c940203    ; 05a88: v_cmp_eq_u32_e32 vcc_lo, s3, v1
    dd 0x8b7e6a7e    ; 05a8c: s_and_b32 exec_lo, exec_lo, vcc_lo
    dd 0xbfa50009    ; 05a90: s_cbranch_execz 9
    dd 0x7e020280    ; 05a94: v_mov_b32_e32 v1, 0
    dd 0xbf880f9f    ; 05a98: s_wait_alu depctr_va_vdst(0)
    dd 0xee06802c, 0x00880000, 0x00000001    ; 05a9c: global_store_b32 v1, v1, s[44:45] scope:SCOPE_DEV
    dd 0xbfc50000    ; 05aa8: s_wait_xcnt 0x0
    dd 0xee06802c, 0x00880000, 0x00010401    ; 05aac: global_store_b32 v1, v1, s[44:45] offset:260 scope:SCOPE_DEV
    dd 0xbfc50000    ; 05ab8: s_wait_xcnt 0x0
    dd 0x8c7e027e    ; 05abc: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbfc90000    ; 05ac0: s_wait_storecnt_dscnt 0x0
    dd 0xbe804ec1    ; 05ac4: s_barrier_signal -1
    dd 0xbf94ffff    ; 05ac8: s_barrier_wait 0xffff
    dd 0xee0ac07c, 0x00040000, 0x00000000    ; 05acc: global_inv scope:SCOPE_SE
    dd 0xbfc00000    ; 05ad8: s_wait_loadcnt 0x0
    dd 0x81028721    ; 05adc: s_add_co_i32 s2, s33, 7
    dd 0xbe850080    ; 05ae0: s_mov_b32 s5, 0
    dd 0x8b06ff02, 0x000001f8    ; 05ae4: s_and_b32 s6, s2, 0x1f8
    dd 0x84888204    ; 05aec: s_lshl_b64 s[8:9], s[4:5], 2
    dd 0x96064406    ; 05af0: s_mul_i32 s6, s6, s68
    dd 0xa98a082a    ; 05af4: s_add_nc_u64 s[10:11], s[42:43], s[8:9]
    dd 0xbf08ff06, 0x00000100    ; 05af8: s_cmp_gt_u32 s6, 0x100
    dd 0xbfa101fb    ; 05b00: s_cbranch_scc0 507
    dd 0xbf08ff06, 0x00000200    ; 05b04: s_cmp_gt_u32 s6, 0x200
    dd 0xbfa101fa    ; 05b0c: s_cbranch_scc0 506
    dd 0xbe8200c1    ; 05b10: s_mov_b32 s2, -1
    dd 0xbf08ff06, 0x00000300    ; 05b14: s_cmp_gt_u32 s6, 0x300
    dd 0xbfa1008a    ; 05b1c: s_cbranch_scc0 138
    dd 0xbe87007e    ; 05b20: s_mov_b32 s7, exec_lo
    dd 0x7d980006    ; 05b24: v_cmpx_gt_u32_e32 s6, v0
    dd 0xbfa50085    ; 05b28: s_cbranch_execz 133
    dd 0xbf88ff83    ; 05b2c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd6fa0002, 0x02007900    ; 05b30: v_mad_nc_u64_u32 v[2:3], v0, s60, 0
    dd 0x84028544    ; 05b38: s_lshl_b32 s2, s68, 5
    dd 0x30020085    ; 05b3c: v_lshlrev_b32_e32 v1, 5, v0
    dd 0x8484883c    ; 05b40: s_lshl_b64 s[4:5], s[60:61], 8
    dd 0x300c0082    ; 05b44: v_lshlrev_b32_e32 v6, 2, v0
    dd 0xbe8c0080    ; 05b48: s_mov_b32 s12, 0
    dd 0x7e0a0280    ; 05b4c: v_mov_b32_e32 v5, 0
    dd 0x818d02ff, 0x00000300    ; 05b50: s_sub_co_i32 s13, 0x300, s2
    dd 0x7e0e0300    ; 05b58: v_mov_b32_e32 v7, v0
    dd 0xbf8701d1    ; 05b5c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_4) | instid1(VALU_DEP_3)
    dd 0xd635000f, 0x041e0646    ; 05b60: v_mad_u32 v15, s70, v3, v7
    dd 0xbf88ff83    ; 05b68: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e086f03    ; 05b6c: v_not_b32_e32 v4, v3
    dd 0x7c980e45    ; 05b70: v_cmp_gt_u32_e32 vcc_lo, s69, v7
    dd 0x4a100681    ; 05b74: v_add_nc_u32_e32 v8, 1, v3
    dd 0xd6350010, 0x041e0844    ; 05b78: v_mad_u32 v16, s68, v4, v7
    dd 0xca600c80, 0x04060eff, 0x00000100    ; 05b80: v_dual_cndmask_b32 v4, 0, v6 :: v_dual_add_nc_u32 v7, 0x100, v7
    dd 0x4a0c0cff, 0x00000400    ; 05b8c: v_add_nc_u32_e32 v6, 0x400, v6
    dd 0xd44b0002, 0x02021e44    ; 05b94: v_cmp_le_u32_e64 s2, s68, v15
    dd 0xbf870213    ; 05b9c: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd652000c, 0x00290504    ; 05ba0: v_lshl_add_u64 v[12:13], v[4:5], 2, s[10:11]
    dd 0xd44b0003, 0x02020e06    ; 05ba8: v_cmp_le_u32_e64 s3, s6, v7
    dd 0xbf870003    ; 05bb0: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd5010004, 0x000a1103    ; 05bb4: v_cndmask_b32_e64 v4, v3, v8, s2
    dd 0x50040404    ; 05bbc: v_add_nc_u64_e32 v[2:3], s[4:5], v[2:3]
    dd 0xbf881f9f    ; 05bc0: s_wait_alu depctr_va_vdst(1)
    dd 0xee05c07c, 0x00000008, 0x0000000c    ; 05bc4: global_load_b128 v[8:11], v[12:13], off
    dd 0xd501000f, 0x000a210f    ; 05bd0: v_cndmask_b32_e64 v15, v15, v16, s2
    dd 0x8c0c0c03    ; 05bd8: s_or_b32 s12, s3, s12
    dd 0x4a200881    ; 05bdc: v_add_nc_u32_e32 v16, 1, v4
    dd 0xbf870092    ; 05be0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd44b0002, 0x02021e44    ; 05be4: v_cmp_le_u32_e64 s2, s68, v15
    dd 0xd5010004, 0x000a2104    ; 05bec: v_cndmask_b32_e64 v4, v4, v16, s2
    dd 0xbf870141    ; 05bf4: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_2)
    dd 0xd6350004, 0x0406080d    ; 05bf8: v_mad_u32 v4, s13, v4, v1
    dd 0xbfc00000    ; 05c00: s_wait_loadcnt 0x0
    dd 0xca601080, 0x080002ff, 0x00002000    ; 05c04: v_dual_cndmask_b32 v8, 0, v8 :: v_dual_add_nc_u32 v1, 0x2000, v1
    dd 0xca521280, 0x090a1480    ; 05c10: v_dual_cndmask_b32 v9, 0, v9 :: v_dual_cndmask_b32 v10, 0, v10
    dd 0xcf255080, 0x6a0b0088, 0x0f00080b    ; 05c18: v_dual_cndmask_b32 v11, 0, v11, vcc_lo :: v_dual_lshrrev_b32 v15, 8, v8
    dd 0xcf455088, 0x00080090, 0x11000810    ; 05c24: v_dual_lshlrev_b32 v16, 8, v8 :: v_dual_lshrrev_b32 v17, 16, v8
    dd 0xbe8200ff, 0x000000ff    ; 05c30: s_mov_b32 s2, 0xff
    dd 0xbf870483    ; 05c38: s_delay_alu instid0(VALU_DEP_3) | instid1(SALU_CYCLE_1)
    dd 0xcf552088, 0x00090002, 0x08400812    ; 05c3c: v_dual_lshrrev_b32 v18, 8, v9 :: v_dual_bitop2_b32 v8, s2, v8 bitop3:0x40
    dd 0xcf455088, 0x00090090, 0x14000913    ; 05c48: v_dual_lshlrev_b32 v19, 8, v9 :: v_dual_lshrrev_b32 v20, 16, v9
    dd 0xbe8200ff, 0x000000ff    ; 05c54: s_mov_b32 s2, 0xff
    dd 0xbf8704b9    ; 05c5c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf552088, 0x000a0002, 0x09400915    ; 05c60: v_dual_lshrrev_b32 v21, 8, v10 :: v_dual_bitop2_b32 v9, s2, v9 bitop3:0x40
    dd 0xcf455088, 0x000a0090, 0x17000a16    ; 05c6c: v_dual_lshlrev_b32 v22, 8, v10 :: v_dual_lshrrev_b32 v23, 16, v10
    dd 0xbe8200ff, 0x000000ff    ; 05c78: s_mov_b32 s2, 0xff
    dd 0xcf552088, 0x000b0002, 0x18400a19    ; 05c80: v_dual_lshrrev_b32 v25, 8, v11 :: v_dual_bitop2_b32 v24, s2, v10 bitop3:0x40
    dd 0xcf455088, 0x000b0090, 0x1b000b1a    ; 05c8c: v_dual_lshlrev_b32 v26, 8, v11 :: v_dual_lshrrev_b32 v27, 16, v11
    dd 0x361616ff, 0x000000ff    ; 05c98: v_and_b32_e32 v11, 0xff, v11
    dd 0x361e1eff, 0x00ff0000    ; 05ca0: v_and_b32_e32 v15, 0xff0000, v15
    dd 0xd6570008, 0x0421ff10, 0x00ff0000    ; 05ca8: v_and_or_b32 v8, v16, 0xff0000, v8
    dd 0x363824ff, 0x00ff0000    ; 05cb4: v_and_b32_e32 v28, 0xff0000, v18
    dd 0xd657000a, 0x0425ff13, 0x00ff0000    ; 05cbc: v_and_or_b32 v10, v19, 0xff0000, v9
    dd 0x36262aff, 0x00ff0000    ; 05cc8: v_and_b32_e32 v19, 0xff0000, v21
    dd 0xd6570010, 0x0461ff16, 0x00ff0000    ; 05cd0: v_and_or_b32 v16, v22, 0xff0000, v24
    dd 0x362a32ff, 0x00ff0000    ; 05cdc: v_and_b32_e32 v21, 0xff0000, v25
    dd 0xd6570012, 0x042dff1a, 0x00ff0000    ; 05ce4: v_and_or_b32 v18, v26, 0xff0000, v11
    dd 0xd6570009, 0x043dff11, 0x000000ff    ; 05cf0: v_and_or_b32 v9, v17, 0xff, v15
    dd 0xd657000b, 0x0471ff14, 0x000000ff    ; 05cfc: v_and_or_b32 v11, v20, 0xff, v28
    dd 0xd6570011, 0x044dff17, 0x000000ff    ; 05d08: v_and_or_b32 v17, v23, 0xff, v19
    dd 0xd6570013, 0x0455ff1b, 0x000000ff    ; 05d14: v_and_or_b32 v19, v27, 0xff, v21
    dd 0xbf882f9f    ; 05d20: s_wait_alu depctr_va_vdst(2)
    dd 0xdb7c0000, 0x00000804    ; 05d24: ds_store_b128 v4, v[8:11]
    dd 0xbf880f9f    ; 05d2c: s_wait_alu depctr_va_vdst(0)
    dd 0xdb7c0010, 0x00001004    ; 05d30: ds_store_b128 v4, v[16:19] offset:16
    dd 0x917e0c7e    ; 05d38: s_and_not1_b32 exec_lo, exec_lo, s12
    dd 0xbfa6ff87    ; 05d3c: s_cbranch_execnz 65415
    dd 0x8c7e077e    ; 05d40: s_or_b32 exec_lo, exec_lo, s7
    dd 0xbe820080    ; 05d44: s_mov_b32 s2, 0
    dd 0xbe870080    ; 05d48: s_mov_b32 s7, 0
    dd 0x8b027e02    ; 05d4c: s_and_b32 s2, s2, exec_lo
    dd 0xbfa1016b    ; 05d50: s_cbranch_scc0 363
    dd 0xbf88ff83    ; 05d54: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd72d0006, 0x02007900    ; 05d58: v_mul_hi_u32 v6, v0, s60
    dd 0x380200ff, 0x00000100    ; 05d60: v_or_b32_e32 v1, 0x100, v0
    dd 0x380e00ff, 0x00000200    ; 05d68: v_or_b32_e32 v7, 0x200, v0
    dd 0xd44c0002, 0x02020045    ; 05d70: v_cmp_gt_u32_e64 s2, s69, v0
    dd 0x30040082    ; 05d78: v_lshlrev_b32_e32 v2, 2, v0
    dd 0xbe850080    ; 05d7c: s_mov_b32 s5, 0
    dd 0xd44c0003, 0x02020206    ; 05d80: v_cmp_gt_u32_e64 s3, s6, v1
    dd 0x7c980e45    ; 05d88: v_cmp_gt_u32_e32 vcc_lo, s69, v7
    dd 0xd72c0003, 0x02008906    ; 05d8c: v_mul_lo_u32 v3, v6, s68
    dd 0xcf251080, 0x02020082, 0x04000702    ; 05d94: v_dual_cndmask_b32 v2, 0, v2, s2 :: v_dual_lshlrev_b32 v4, 2, v7
    dd 0x4a180c81    ; 05da0: v_add_nc_u32_e32 v12, 1, v6
    dd 0xbf870212    ; 05da4: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xca620880, 0x020c0482    ; 05da8: v_dual_cndmask_b32 v2, 0, v4 :: v_dual_lshlrev_b32 v13, 2, v2
    dd 0x4c1e0700    ; 05db0: v_sub_nc_u32_e32 v15, v0, v3
    dd 0xbf881f9f    ; 05db4: s_wait_alu depctr_va_vdst(1)
    dd 0xee05c00a, 0x00000008, 0x0000000d    ; 05db8: global_load_b128 v[8:11], v13, s[10:11]
    dd 0x30040482    ; 05dc4: v_lshlrev_b32_e32 v2, 2, v2
    dd 0xd44b0004, 0x02021e44    ; 05dc8: v_cmp_le_u32_e64 s4, s68, v15
    dd 0x4e201e44    ; 05dd0: v_subrev_nc_u32_e32 v16, s68, v15
    dd 0xbf882f9f    ; 05dd4: s_wait_alu depctr_va_vdst(2)
    dd 0xee05c00a, 0x00000002, 0x00000002    ; 05dd8: global_load_b128 v[2:5], v2, s[10:11]
    dd 0xd5010006, 0x00121906    ; 05de4: v_cndmask_b32_e64 v6, v6, v12, s4
    dd 0xbf870091    ; 05dec: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf25010f, 0x04100081, 0x0f00060c    ; 05df0: v_dual_cndmask_b32 v12, v15, v16, s4 :: v_dual_add_nc_u32 v15, 1, v6
    dd 0xd44b0004, 0x02021844    ; 05dfc: v_cmp_le_u32_e64 s4, s68, v12
    dd 0xbf870091    ; 05e04: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010006, 0x00121f06    ; 05e08: v_cndmask_b32_e64 v6, v6, v15, s4
    dd 0xd72c000c, 0x02008906    ; 05e10: v_mul_lo_u32 v12, v6, s68
    dd 0xbf870091    ; 05e18: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4c181900    ; 05e1c: v_sub_nc_u32_e32 v12, v0, v12
    dd 0x30181885    ; 05e20: v_lshlrev_b32_e32 v12, 5, v12
    dd 0xbf870141    ; 05e24: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_2)
    dd 0xd60b0006, 0x0431ff06, 0x00000300    ; 05e28: v_mad_u32_u24 v6, v6, 0x300, v12
    dd 0xbfc00001    ; 05e34: s_wait_loadcnt 0x1
    dd 0xcf249080, 0x02080080, 0x09020908    ; 05e38: v_dual_cndmask_b32 v8, 0, v8, s2 :: v_dual_cndmask_b32 v9, 0, v9, s2
    dd 0xcf249080, 0x020a0080, 0x0b020b0a    ; 05e44: v_dual_cndmask_b32 v10, 0, v10, s2 :: v_dual_cndmask_b32 v11, 0, v11, s2
    dd 0xcf551088, 0x00080088, 0x0f00080c    ; 05e50: v_dual_lshrrev_b32 v12, 8, v8 :: v_dual_lshlrev_b32 v15, 8, v8
    dd 0xbe8200ff, 0x000000ff    ; 05e5c: s_mov_b32 s2, 0xff
    dd 0xbf8704b9    ; 05e64: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf552090, 0x00080002, 0x08400811    ; 05e68: v_dual_lshrrev_b32 v17, 16, v8 :: v_dual_bitop2_b32 v8, s2, v8 bitop3:0x40
    dd 0xcf551088, 0x00090088, 0x12000910    ; 05e74: v_dual_lshrrev_b32 v16, 8, v9 :: v_dual_lshlrev_b32 v18, 8, v9
    dd 0xbe8200ff, 0x000000ff    ; 05e80: s_mov_b32 s2, 0xff
    dd 0xcf552090, 0x00090002, 0x09400913    ; 05e88: v_dual_lshrrev_b32 v19, 16, v9 :: v_dual_bitop2_b32 v9, s2, v9 bitop3:0x40
    dd 0xcf551088, 0x000a0088, 0x15000a14    ; 05e94: v_dual_lshrrev_b32 v20, 8, v10 :: v_dual_lshlrev_b32 v21, 8, v10
    dd 0xbe8200ff, 0x000000ff    ; 05ea0: s_mov_b32 s2, 0xff
    dd 0xbf8704b9    ; 05ea8: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf552090, 0x000a0002, 0x17400a16    ; 05eac: v_dual_lshrrev_b32 v22, 16, v10 :: v_dual_bitop2_b32 v23, s2, v10 bitop3:0x40
    dd 0xcf551088, 0x000b0088, 0x19000b18    ; 05eb8: v_dual_lshrrev_b32 v24, 8, v11 :: v_dual_lshlrev_b32 v25, 8, v11
    dd 0xbe8200ff, 0x000000ff    ; 05ec4: s_mov_b32 s2, 0xff
    dd 0xcf552090, 0x000b0002, 0x0b400b1a    ; 05ecc: v_dual_lshrrev_b32 v26, 16, v11 :: v_dual_bitop2_b32 v11, s2, v11 bitop3:0x40
    dd 0x361818ff, 0x00ff0000    ; 05ed8: v_and_b32_e32 v12, 0xff0000, v12
    dd 0xd6570008, 0x0421ff0f, 0x00ff0000    ; 05ee0: v_and_or_b32 v8, v15, 0xff0000, v8
    dd 0x361e20ff, 0x00ff0000    ; 05eec: v_and_b32_e32 v15, 0xff0000, v16
    dd 0xd657000a, 0x0425ff12, 0x00ff0000    ; 05ef4: v_and_or_b32 v10, v18, 0xff0000, v9
    dd 0x362828ff, 0x00ff0000    ; 05f00: v_and_b32_e32 v20, 0xff0000, v20
    dd 0xd6570010, 0x045dff15, 0x00ff0000    ; 05f08: v_and_or_b32 v16, v21, 0xff0000, v23
    dd 0x362a30ff, 0x00ff0000    ; 05f14: v_and_b32_e32 v21, 0xff0000, v24
    dd 0xd6570012, 0x042dff19, 0x00ff0000    ; 05f1c: v_and_or_b32 v18, v25, 0xff0000, v11
    dd 0xd6570009, 0x0431ff11, 0x000000ff    ; 05f28: v_and_or_b32 v9, v17, 0xff, v12
    dd 0xd657000b, 0x043dff13, 0x000000ff    ; 05f34: v_and_or_b32 v11, v19, 0xff, v15
    dd 0xd6570011, 0x0451ff16, 0x000000ff    ; 05f40: v_and_or_b32 v17, v22, 0xff, v20
    dd 0xd6570013, 0x0455ff1a, 0x000000ff    ; 05f4c: v_and_or_b32 v19, v26, 0xff, v21
    dd 0xbf882f9f    ; 05f58: s_wait_alu depctr_va_vdst(2)
    dd 0xdb7c0000, 0x00000806    ; 05f5c: ds_store_b128 v6, v[8:11]
    dd 0xbf880f9f    ; 05f64: s_wait_alu depctr_va_vdst(0)
    dd 0xdb7c0010, 0x00001006    ; 05f68: ds_store_b128 v6, v[16:19] offset:16
    dd 0xbfc50000    ; 05f70: s_wait_xcnt 0x0
    dd 0xbe842003    ; 05f74: s_and_saveexec_b32 s4, s3
    dd 0xbfa5007b    ; 05f78: s_cbranch_execz 123
    dd 0xbf88ff83    ; 05f7c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd72d0006, 0x02007901    ; 05f80: v_mul_hi_u32 v6, v1, s60
    dd 0xd44c0002, 0x02020245    ; 05f88: v_cmp_gt_u32_e64 s2, s69, v1
    dd 0x30100282    ; 05f90: v_lshlrev_b32_e32 v8, 2, v1
    dd 0xbf870211    ; 05f94: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd5010008, 0x000a1080    ; 05f98: v_cndmask_b32_e64 v8, 0, v8, s2
    dd 0xd72c0009, 0x02008906    ; 05fa0: v_mul_lo_u32 v9, v6, s68
    dd 0xbf870112    ; 05fa8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcf411081, 0x00060082, 0x0d00080c    ; 05fac: v_dual_add_nc_u32 v12, 1, v6 :: v_dual_lshlrev_b32 v13, 2, v8
    dd 0x4c1e1301    ; 05fb8: v_sub_nc_u32_e32 v15, v1, v9
    dd 0xbf880f9f    ; 05fbc: s_wait_alu depctr_va_vdst(0)
    dd 0xee05c00a, 0x00000008, 0x0000000d    ; 05fc0: global_load_b128 v[8:11], v13, s[10:11]
    dd 0xd44b0003, 0x02021e44    ; 05fcc: v_cmp_le_u32_e64 s3, s68, v15
    dd 0x4e201e44    ; 05fd4: v_subrev_nc_u32_e32 v16, s68, v15
    dd 0xbf870092    ; 05fd8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010006, 0x000e1906    ; 05fdc: v_cndmask_b32_e64 v6, v6, v12, s3
    dd 0xcf25010f, 0x03100081, 0x0f00060c    ; 05fe4: v_dual_cndmask_b32 v12, v15, v16, s3 :: v_dual_add_nc_u32 v15, 1, v6
    dd 0xbf870091    ; 05ff0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd44b0003, 0x02021844    ; 05ff4: v_cmp_le_u32_e64 s3, s68, v12
    dd 0xd5010006, 0x000e1f06    ; 05ffc: v_cndmask_b32_e64 v6, v6, v15, s3
    dd 0xbf870091    ; 06004: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd72c000c, 0x02008906    ; 06008: v_mul_lo_u32 v12, v6, s68
    dd 0x4c021901    ; 06010: v_sub_nc_u32_e32 v1, v1, v12
    dd 0xbf870091    ; 06014: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x30020285    ; 06018: v_lshlrev_b32_e32 v1, 5, v1
    dd 0xd60b0001, 0x0405ff06, 0x00000300    ; 0601c: v_mad_u32_u24 v1, v6, 0x300, v1
    dd 0xbfc00000    ; 06028: s_wait_loadcnt 0x0
    dd 0xcf249080, 0x02080080, 0x08020906    ; 0602c: v_dual_cndmask_b32 v6, 0, v8, s2 :: v_dual_cndmask_b32 v8, 0, v9, s2
    dd 0xcf249080, 0x020a0080, 0x0a020b09    ; 06038: v_dual_cndmask_b32 v9, 0, v10, s2 :: v_dual_cndmask_b32 v10, 0, v11, s2
    dd 0xbf8704a2    ; 06044: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf551088, 0x00060088, 0x0c00060b    ; 06048: v_dual_lshrrev_b32 v11, 8, v6 :: v_dual_lshlrev_b32 v12, 8, v6
    dd 0xbe8200ff, 0x000000ff    ; 06054: s_mov_b32 s2, 0xff
    dd 0xcf552090, 0x00060002, 0x0640060f    ; 0605c: v_dual_lshrrev_b32 v15, 16, v6 :: v_dual_bitop2_b32 v6, s2, v6 bitop3:0x40
    dd 0xcf551088, 0x00080088, 0x11000810    ; 06068: v_dual_lshrrev_b32 v16, 8, v8 :: v_dual_lshlrev_b32 v17, 8, v8
    dd 0xbe8200ff, 0x000000ff    ; 06074: s_mov_b32 s2, 0xff
    dd 0xbf8704b9    ; 0607c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf552090, 0x00080002, 0x12400813    ; 06080: v_dual_lshrrev_b32 v19, 16, v8 :: v_dual_bitop2_b32 v18, s2, v8 bitop3:0x40
    dd 0xcf551088, 0x00090088, 0x15000914    ; 0608c: v_dual_lshrrev_b32 v20, 8, v9 :: v_dual_lshlrev_b32 v21, 8, v9
    dd 0xbe8200ff, 0x000000ff    ; 06098: s_mov_b32 s2, 0xff
    dd 0xcf552090, 0x00090002, 0x09400916    ; 060a0: v_dual_lshrrev_b32 v22, 16, v9 :: v_dual_bitop2_b32 v9, s2, v9 bitop3:0x40
    dd 0xcf551088, 0x000a0088, 0x18000a17    ; 060ac: v_dual_lshrrev_b32 v23, 8, v10 :: v_dual_lshlrev_b32 v24, 8, v10
    dd 0xbe8200ff, 0x000000ff    ; 060b8: s_mov_b32 s2, 0xff
    dd 0xbf870009    ; 060c0: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf552090, 0x000a0002, 0x1a400a19    ; 060c4: v_dual_lshrrev_b32 v25, 16, v10 :: v_dual_bitop2_b32 v26, s2, v10 bitop3:0x40
    dd 0x361616ff, 0x00ff0000    ; 060d0: v_and_b32_e32 v11, 0xff0000, v11
    dd 0xd6570008, 0x0419ff0c, 0x00ff0000    ; 060d8: v_and_or_b32 v8, v12, 0xff0000, v6
    dd 0x360c20ff, 0x00ff0000    ; 060e4: v_and_b32_e32 v6, 0xff0000, v16
    dd 0xd657000a, 0x0449ff11, 0x00ff0000    ; 060ec: v_and_or_b32 v10, v17, 0xff0000, v18
    dd 0x361828ff, 0x00ff0000    ; 060f8: v_and_b32_e32 v12, 0xff0000, v20
    dd 0xd6570010, 0x0425ff15, 0x00ff0000    ; 06100: v_and_or_b32 v16, v21, 0xff0000, v9
    dd 0x36282eff, 0x00ff0000    ; 0610c: v_and_b32_e32 v20, 0xff0000, v23
    dd 0xd6570012, 0x0469ff18, 0x00ff0000    ; 06114: v_and_or_b32 v18, v24, 0xff0000, v26
    dd 0xd6570009, 0x042dff0f, 0x000000ff    ; 06120: v_and_or_b32 v9, v15, 0xff, v11
    dd 0xd657000b, 0x0419ff13, 0x000000ff    ; 0612c: v_and_or_b32 v11, v19, 0xff, v6
    dd 0xd6570011, 0x0431ff16, 0x000000ff    ; 06138: v_and_or_b32 v17, v22, 0xff, v12
    dd 0xd6570013, 0x0451ff19, 0x000000ff    ; 06144: v_and_or_b32 v19, v25, 0xff, v20
    dd 0xbf882f9f    ; 06150: s_wait_alu depctr_va_vdst(2)
    dd 0xdb7c0000, 0x00000801    ; 06154: ds_store_b128 v1, v[8:11]
    dd 0xbf880f9f    ; 0615c: s_wait_alu depctr_va_vdst(0)
    dd 0xdb7c0010, 0x00001001    ; 06160: ds_store_b128 v1, v[16:19] offset:16
    dd 0x8c7e047e    ; 06168: s_or_b32 exec_lo, exec_lo, s4
    dd 0xd44c0002, 0x02020e06    ; 0616c: v_cmp_gt_u32_e64 s2, s6, v7
    dd 0xbe832002    ; 06174: s_and_saveexec_b32 s3, s2
    dd 0xbf870009    ; 06178: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8d02037e    ; 0617c: s_xor_b32 s2, exec_lo, s3
    dd 0xbfa50059    ; 06180: s_cbranch_execz 89
    dd 0xbe85007e    ; 06184: s_mov_b32 s5, exec_lo
    dd 0xbf88ff83    ; 06188: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd72d0006, 0x02007907    ; 0618c: v_mul_hi_u32 v6, v7, s60
    dd 0xbfc00000    ; 06194: s_wait_loadcnt 0x0
    dd 0xca520480, 0x02020680    ; 06198: v_dual_cndmask_b32 v2, 0, v2 :: v_dual_cndmask_b32 v3, 0, v3
    dd 0xca520880, 0x04000a80    ; 061a0: v_dual_cndmask_b32 v4, 0, v4 :: v_dual_cndmask_b32 v1, 0, v5
    dd 0xbf870212    ; 061a8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xcf551088, 0x00020088, 0x08000205    ; 061ac: v_dual_lshrrev_b32 v5, 8, v2 :: v_dual_lshlrev_b32 v8, 8, v2
    dd 0xd72c0009, 0x02008906    ; 061b8: v_mul_lo_u32 v9, v6, s68
    dd 0xbe8300ff, 0x000000ff    ; 061c0: s_mov_b32 s3, 0xff
    dd 0xbf8704b9    ; 061c8: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf552090, 0x00020003, 0x0240020a    ; 061cc: v_dual_lshrrev_b32 v10, 16, v2 :: v_dual_bitop2_b32 v2, s3, v2 bitop3:0x40
    dd 0xcf551088, 0x00030088, 0x0c00030b    ; 061d8: v_dual_lshrrev_b32 v11, 8, v3 :: v_dual_lshlrev_b32 v12, 8, v3
    dd 0xbe8300ff, 0x000000ff    ; 061e4: s_mov_b32 s3, 0xff
    dd 0xcf552090, 0x00030003, 0x0340030d    ; 061ec: v_dual_lshrrev_b32 v13, 16, v3 :: v_dual_bitop2_b32 v3, s3, v3 bitop3:0x40
    dd 0xcf551088, 0x00040088, 0x1000040f    ; 061f8: v_dual_lshrrev_b32 v15, 8, v4 :: v_dual_lshlrev_b32 v16, 8, v4
    dd 0xbe8300ff, 0x000000ff    ; 06204: s_mov_b32 s3, 0xff
    dd 0xbf8704a9    ; 0620c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf552090, 0x00040003, 0x12400411    ; 06210: v_dual_lshrrev_b32 v17, 16, v4 :: v_dual_bitop2_b32 v18, s3, v4 bitop3:0x40
    dd 0xbe8300ff, 0x00ff0000    ; 0621c: s_mov_b32 s3, 0xff0000
    dd 0xcf412081, 0x00060003, 0x05400513    ; 06224: v_dual_add_nc_u32 v19, 1, v6 :: v_dual_bitop2_b32 v5, s3, v5 bitop3:0x40
    dd 0xd6570002, 0x0409ff08, 0x00ff0000    ; 06230: v_and_or_b32 v2, v8, 0xff0000, v2
    dd 0x361616ff, 0x00ff0000    ; 0623c: v_and_b32_e32 v11, 0xff0000, v11
    dd 0xd6570004, 0x040dff0c, 0x00ff0000    ; 06244: v_and_or_b32 v4, v12, 0xff0000, v3
    dd 0x36181eff, 0x00ff0000    ; 06250: v_and_b32_e32 v12, 0xff0000, v15
    dd 0xd6570008, 0x0449ff10, 0x00ff0000    ; 06258: v_and_or_b32 v8, v16, 0xff0000, v18
    dd 0xd6570003, 0x0415ff0a, 0x000000ff    ; 06264: v_and_or_b32 v3, v10, 0xff, v5
    dd 0xd6570005, 0x042dff0d, 0x000000ff    ; 06270: v_and_or_b32 v5, v13, 0xff, v11
    dd 0x4c141307    ; 0627c: v_sub_nc_u32_e32 v10, v7, v9
    dd 0xd6570009, 0x0431ff11, 0x000000ff    ; 06280: v_and_or_b32 v9, v17, 0xff, v12
    dd 0xbf8700b2    ; 0628c: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(VALU_DEP_1)
    dd 0x7c961444    ; 06290: v_cmp_le_u32_e32 vcc_lo, s68, v10
    dd 0x4e161444    ; 06294: v_subrev_nc_u32_e32 v11, s68, v10
    dd 0x020c2706    ; 06298: v_cndmask_b32_e32 v6, v6, v19, vcc_lo
    dd 0xca60170a, 0x0a0a0c81    ; 0629c: v_dual_cndmask_b32 v10, v10, v11 :: v_dual_add_nc_u32 v11, 1, v6
    dd 0xbf870111    ; 062a4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x7c961444    ; 062a8: v_cmp_le_u32_e32 vcc_lo, s68, v10
    dd 0x020c1706    ; 062ac: v_cndmask_b32_e32 v6, v6, v11, vcc_lo
    dd 0xbf870091    ; 062b0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd72c000a, 0x02008906    ; 062b4: v_mul_lo_u32 v10, v6, s68
    dd 0x4c0e1507    ; 062bc: v_sub_nc_u32_e32 v7, v7, v10
    dd 0xbf870091    ; 062c0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x300e0e85    ; 062c4: v_lshlrev_b32_e32 v7, 5, v7
    dd 0xd60b0006, 0x041dff06, 0x00000300    ; 062c8: v_mad_u32_u24 v6, v6, 0x300, v7
    dd 0xbf880f9f    ; 062d4: s_wait_alu depctr_va_vdst(0)
    dd 0xdb7c0000, 0x00000206    ; 062d8: ds_store_b128 v6, v[2:5]
    dd 0xd9340010, 0x00000806    ; 062e0: ds_store_b64 v6, v[8:9] offset:16
    dd 0x8c7e027e    ; 062e8: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbfa00005    ; 062ec: s_branch 5
    dd 0xbe8200c1    ; 062f0: s_mov_b32 s2, -1
    dd 0xbfa000f7    ; 062f4: s_branch 247
    dd 0xbe8700c1    ; 062f8: s_mov_b32 s7, -1
    dd 0xbfa00001    ; 062fc: s_branch 1
    dd 0xbe850080    ; 06300: s_mov_b32 s5, 0
    dd 0x8b6a077e    ; 06304: s_and_b32 vcc_lo, exec_lo, s7
    dd 0xbfa300f1    ; 06308: s_cbranch_vccz 241
    dd 0xd6840003, 0x02010047    ; 0630c: v_s_rcp_f32 s3, s71
    dd 0xbfc00000    ; 06314: s_wait_loadcnt 0x0
    dd 0xbf88ff83    ; 06318: s_wait_alu depctr_vm_vsrc(0)
    dd 0x380400ff, 0x00000100    ; 0631c: v_or_b32_e32 v2, 0x100, v0
    dd 0x7c980045    ; 06324: v_cmp_gt_u32_e32 vcc_lo, s69, v0
    dd 0x30060082    ; 06328: v_lshlrev_b32_e32 v3, 2, v0
    dd 0xbf870113    ; 0632c: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd44c0002, 0x02020406    ; 06330: v_cmp_gt_u32_e64 s2, s6, v2
    dd 0x02060680    ; 06338: v_cndmask_b32_e32 v3, 0, v3, vcc_lo
    dd 0xa203ff03, 0x4f7ffffe    ; 0633c: s_mul_f32 s3, s3, 0x4f7ffffe
    dd 0xbf870511    ; 06344: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(SALU_CYCLE_2)
    dd 0x30060682    ; 06348: v_lshlrev_b32_e32 v3, 2, v3
    dd 0xbe836703    ; 0634c: s_cvt_u32_f32 s3, s3
    dd 0xbf880f9f    ; 06350: s_wait_alu depctr_va_vdst(0)
    dd 0xee05c00a, 0x00000008, 0x00000003    ; 06354: global_load_b128 v[8:11], v3, s[10:11]
    dd 0x96040346    ; 06360: s_mul_i32 s4, s70, s3
    dd 0xbf870499    ; 06364: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x96840403    ; 06368: s_mul_hi_u32 s4, s3, s4
    dd 0x81030403    ; 0636c: s_add_co_i32 s3, s3, s4
    dd 0xbf870099    ; 06370: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd72d0004, 0x02000700    ; 06374: v_mul_hi_u32 v4, v0, s3
    dd 0xd72c0005, 0x02008904    ; 0637c: v_mul_lo_u32 v5, v4, s68
    dd 0xbf870091    ; 06384: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf414081, 0x00040100, 0x05000507    ; 06388: v_dual_add_nc_u32 v7, 1, v4 :: v_dual_sub_nc_u32 v5, v0, v5
    dd 0xd44b0003, 0x02020a44    ; 06394: v_cmp_le_u32_e64 s3, s68, v5
    dd 0x4e180a44    ; 0639c: v_subrev_nc_u32_e32 v12, s68, v5
    dd 0xbf870091    ; 063a0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf249104, 0x03070105, 0x05030c04    ; 063a4: v_dual_cndmask_b32 v4, v4, v7, s3 :: v_dual_cndmask_b32 v5, v5, v12, s3
    dd 0x4a0e0881    ; 063b0: v_add_nc_u32_e32 v7, 1, v4
    dd 0xbf8700a2    ; 063b4: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd44b0003, 0x02020a44    ; 063b8: v_cmp_le_u32_e64 s3, s68, v5
    dd 0x4e180a44    ; 063c0: v_subrev_nc_u32_e32 v12, s68, v5
    dd 0xcf249104, 0x03070105, 0x05030c04    ; 063c4: v_dual_cndmask_b32 v4, v4, v7, s3 :: v_dual_cndmask_b32 v5, v5, v12, s3
    dd 0xbf870091    ; 063d0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x300a0a85    ; 063d4: v_lshlrev_b32_e32 v5, 5, v5
    dd 0xd60b0004, 0x0415ff04, 0x00000300    ; 063d8: v_mad_u32_u24 v4, v4, 0x300, v5
    dd 0xbfc00000    ; 063e4: s_wait_loadcnt 0x0
    dd 0xcf249080, 0x6a080080, 0x076a0905    ; 063e8: v_dual_cndmask_b32 v5, 0, v8, vcc_lo :: v_dual_cndmask_b32 v7, 0, v9, vcc_lo
    dd 0xca521480, 0x08081680    ; 063f4: v_dual_cndmask_b32 v8, 0, v10 :: v_dual_cndmask_b32 v9, 0, v11
    dd 0xbf8704a2    ; 063fc: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf551088, 0x00050088, 0x0b00050a    ; 06400: v_dual_lshrrev_b32 v10, 8, v5 :: v_dual_lshlrev_b32 v11, 8, v5
    dd 0xbe8300ff, 0x000000ff    ; 0640c: s_mov_b32 s3, 0xff
    dd 0xcf552090, 0x00050003, 0x0540050c    ; 06414: v_dual_lshrrev_b32 v12, 16, v5 :: v_dual_bitop2_b32 v5, s3, v5 bitop3:0x40
    dd 0xcf551088, 0x00070088, 0x0f00070d    ; 06420: v_dual_lshrrev_b32 v13, 8, v7 :: v_dual_lshlrev_b32 v15, 8, v7
    dd 0xbe8300ff, 0x000000ff    ; 0642c: s_mov_b32 s3, 0xff
    dd 0xbf8704b9    ; 06434: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf552090, 0x00070003, 0x07400711    ; 06438: v_dual_lshrrev_b32 v17, 16, v7 :: v_dual_bitop2_b32 v7, s3, v7 bitop3:0x40
    dd 0xcf551088, 0x00080088, 0x12000810    ; 06444: v_dual_lshrrev_b32 v16, 8, v8 :: v_dual_lshlrev_b32 v18, 8, v8
    dd 0xbe8300ff, 0x000000ff    ; 06450: s_mov_b32 s3, 0xff
    dd 0xcf552090, 0x00080003, 0x14400813    ; 06458: v_dual_lshrrev_b32 v19, 16, v8 :: v_dual_bitop2_b32 v20, s3, v8 bitop3:0x40
    dd 0xcf551088, 0x00090088, 0x16000915    ; 06464: v_dual_lshrrev_b32 v21, 8, v9 :: v_dual_lshlrev_b32 v22, 8, v9
    dd 0xbe8300ff, 0x000000ff    ; 06470: s_mov_b32 s3, 0xff
    dd 0xbf870009    ; 06478: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf552090, 0x00090003, 0x09400917    ; 0647c: v_dual_lshrrev_b32 v23, 16, v9 :: v_dual_bitop2_b32 v9, s3, v9 bitop3:0x40
    dd 0x363014ff, 0x00ff0000    ; 06488: v_and_b32_e32 v24, 0xff0000, v10
    dd 0xd6570008, 0x0415ff0b, 0x00ff0000    ; 06490: v_and_or_b32 v8, v11, 0xff0000, v5
    dd 0x360a1aff, 0x00ff0000    ; 0649c: v_and_b32_e32 v5, 0xff0000, v13
    dd 0xd657000a, 0x041dff0f, 0x00ff0000    ; 064a4: v_and_or_b32 v10, v15, 0xff0000, v7
    dd 0x360e20ff, 0x00ff0000    ; 064b0: v_and_b32_e32 v7, 0xff0000, v16
    dd 0xd6570010, 0x0451ff12, 0x00ff0000    ; 064b8: v_and_or_b32 v16, v18, 0xff0000, v20
    dd 0x361a2aff, 0x00ff0000    ; 064c4: v_and_b32_e32 v13, 0xff0000, v21
    dd 0xd6570012, 0x0425ff16, 0x00ff0000    ; 064cc: v_and_or_b32 v18, v22, 0xff0000, v9
    dd 0xd6570009, 0x0461ff0c, 0x000000ff    ; 064d8: v_and_or_b32 v9, v12, 0xff, v24
    dd 0xd657000b, 0x0415ff11, 0x000000ff    ; 064e4: v_and_or_b32 v11, v17, 0xff, v5
    dd 0xd6570011, 0x041dff13, 0x000000ff    ; 064f0: v_and_or_b32 v17, v19, 0xff, v7
    dd 0xd6570013, 0x0435ff17, 0x000000ff    ; 064fc: v_and_or_b32 v19, v23, 0xff, v13
    dd 0xbf882f9f    ; 06508: s_wait_alu depctr_va_vdst(2)
    dd 0xdb7c0000, 0x00000804    ; 0650c: ds_store_b128 v4, v[8:11]
    dd 0xbf880f9f    ; 06514: s_wait_alu depctr_va_vdst(0)
    dd 0xdb7c0010, 0x00001004    ; 06518: ds_store_b128 v4, v[16:19] offset:16
    dd 0xbe832002    ; 06520: s_and_saveexec_b32 s3, s2
    dd 0xbf870009    ; 06524: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8d03037e    ; 06528: s_xor_b32 s3, exec_lo, s3
    dd 0xbfa50067    ; 0652c: s_cbranch_execz 103
    dd 0xd72d0001, 0x02007902    ; 06530: v_mul_hi_u32 v1, v2, s60
    dd 0x7c980445    ; 06538: v_cmp_gt_u32_e32 vcc_lo, s69, v2
    dd 0xbf88ff83    ; 0653c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x30060482    ; 06540: v_lshlrev_b32_e32 v3, 2, v2
    dd 0x8c057e05    ; 06544: s_or_b32 s5, s5, exec_lo
    dd 0xbf870211    ; 06548: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x02060680    ; 0654c: v_cndmask_b32_e32 v3, 0, v3, vcc_lo
    dd 0xd72c0004, 0x02008901    ; 06550: v_mul_lo_u32 v4, v1, s68
    dd 0xbf870112    ; 06558: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcf411081, 0x00010082, 0x07000305    ; 0655c: v_dual_add_nc_u32 v5, 1, v1 :: v_dual_lshlrev_b32 v7, 2, v3
    dd 0x4c060902    ; 06568: v_sub_nc_u32_e32 v3, v2, v4
    dd 0xbf881f9f    ; 0656c: s_wait_alu depctr_va_vdst(1)
    dd 0xee05c00a, 0x00000008, 0x00000007    ; 06570: global_load_b128 v[8:11], v7, s[10:11]
    dd 0xd44b0002, 0x02020644    ; 0657c: v_cmp_le_u32_e64 s2, s68, v3
    dd 0x4e080644    ; 06584: v_subrev_nc_u32_e32 v4, s68, v3
    dd 0xbf870091    ; 06588: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf249101, 0x02050103, 0x03020401    ; 0658c: v_dual_cndmask_b32 v1, v1, v5, s2 :: v_dual_cndmask_b32 v3, v3, v4, s2
    dd 0x4a080281    ; 06598: v_add_nc_u32_e32 v4, 1, v1
    dd 0xbf870092    ; 0659c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd44b0002, 0x02020644    ; 065a0: v_cmp_le_u32_e64 s2, s68, v3
    dd 0xd5010001, 0x000a0901    ; 065a8: v_cndmask_b32_e64 v1, v1, v4, s2
    dd 0xbf870091    ; 065b0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd72c0003, 0x02008901    ; 065b4: v_mul_lo_u32 v3, v1, s68
    dd 0x4c040702    ; 065bc: v_sub_nc_u32_e32 v2, v2, v3
    dd 0xbf870091    ; 065c0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x30040485    ; 065c4: v_lshlrev_b32_e32 v2, 5, v2
    dd 0xd60b0006, 0x0409ff01, 0x00000300    ; 065c8: v_mad_u32_u24 v6, v1, 0x300, v2
    dd 0xbfc00000    ; 065d4: s_wait_loadcnt 0x0
    dd 0xca521080, 0x02021280    ; 065d8: v_dual_cndmask_b32 v2, 0, v8 :: v_dual_cndmask_b32 v3, 0, v9
    dd 0xca521480, 0x04001680    ; 065e0: v_dual_cndmask_b32 v4, 0, v10 :: v_dual_cndmask_b32 v1, 0, v11
    dd 0xbf8704a2    ; 065e8: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf551088, 0x00020088, 0x08000205    ; 065ec: v_dual_lshrrev_b32 v5, 8, v2 :: v_dual_lshlrev_b32 v8, 8, v2
    dd 0xbe8200ff, 0x000000ff    ; 065f8: s_mov_b32 s2, 0xff
    dd 0xcf552090, 0x00020002, 0x02400209    ; 06600: v_dual_lshrrev_b32 v9, 16, v2 :: v_dual_bitop2_b32 v2, s2, v2 bitop3:0x40
    dd 0xcf551088, 0x00030088, 0x0b00030a    ; 0660c: v_dual_lshrrev_b32 v10, 8, v3 :: v_dual_lshlrev_b32 v11, 8, v3
    dd 0xbe8200ff, 0x000000ff    ; 06618: s_mov_b32 s2, 0xff
    dd 0xbf8704b9    ; 06620: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf552090, 0x00030002, 0x0340030c    ; 06624: v_dual_lshrrev_b32 v12, 16, v3 :: v_dual_bitop2_b32 v3, s2, v3 bitop3:0x40
    dd 0xcf551088, 0x00040088, 0x0f00040d    ; 06630: v_dual_lshrrev_b32 v13, 8, v4 :: v_dual_lshlrev_b32 v15, 8, v4
    dd 0xbe8200ff, 0x000000ff    ; 0663c: s_mov_b32 s2, 0xff
    dd 0xcf552090, 0x00040002, 0x11400410    ; 06644: v_dual_lshrrev_b32 v16, 16, v4 :: v_dual_bitop2_b32 v17, s2, v4 bitop3:0x40
    dd 0x360a0aff, 0x00ff0000    ; 06650: v_and_b32_e32 v5, 0xff0000, v5
    dd 0xd6570002, 0x0409ff08, 0x00ff0000    ; 06658: v_and_or_b32 v2, v8, 0xff0000, v2
    dd 0x361414ff, 0x00ff0000    ; 06664: v_and_b32_e32 v10, 0xff0000, v10
    dd 0xd6570004, 0x040dff0b, 0x00ff0000    ; 0666c: v_and_or_b32 v4, v11, 0xff0000, v3
    dd 0x36161aff, 0x00ff0000    ; 06678: v_and_b32_e32 v11, 0xff0000, v13
    dd 0xd6570008, 0x0445ff0f, 0x00ff0000    ; 06680: v_and_or_b32 v8, v15, 0xff0000, v17
    dd 0xd6570003, 0x0415ff09, 0x000000ff    ; 0668c: v_and_or_b32 v3, v9, 0xff, v5
    dd 0xd6570005, 0x0429ff0c, 0x000000ff    ; 06698: v_and_or_b32 v5, v12, 0xff, v10
    dd 0xbf870004    ; 066a4: s_delay_alu instid0(VALU_DEP_4)
    dd 0xd6570009, 0x042dff10, 0x000000ff    ; 066a8: v_and_or_b32 v9, v16, 0xff, v11
    dd 0xbf881f9f    ; 066b4: s_wait_alu depctr_va_vdst(1)
    dd 0xdb7c0000, 0x00000206    ; 066b8: ds_store_b128 v6, v[2:5]
    dd 0xbf880f9f    ; 066c0: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340010, 0x00000806    ; 066c4: ds_store_b64 v6, v[8:9] offset:16
    dd 0x8c7e037e    ; 066cc: s_or_b32 exec_lo, exec_lo, s3
    dd 0xbe820080    ; 066d0: s_mov_b32 s2, 0
    dd 0xbf870009    ; 066d4: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b6a027e    ; 066d8: s_and_b32 vcc_lo, exec_lo, s2
    dd 0xbfa30075    ; 066dc: s_cbranch_vccz 117
    dd 0xbe83007e    ; 066e0: s_mov_b32 s3, exec_lo
    dd 0x7d980006    ; 066e4: v_cmpx_gt_u32_e32 s6, v0
    dd 0xbfa50071    ; 066e8: s_cbranch_execz 113
    dd 0xd6840002, 0x02010047    ; 066ec: v_s_rcp_f32 s2, s71
    dd 0x7c980045    ; 066f4: v_cmp_gt_u32_e32 vcc_lo, s69, v0
    dd 0xbf88ff83    ; 066f8: s_wait_alu depctr_vm_vsrc(0)
    dd 0x30020082    ; 066fc: v_lshlrev_b32_e32 v1, 2, v0
    dd 0x8c057e05    ; 06700: s_or_b32 s5, s5, exec_lo
    dd 0xbf870291    ; 06704: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(TRANS32_DEP_1)
    dd 0x02020280    ; 06708: v_cndmask_b32_e32 v1, 0, v1, vcc_lo
    dd 0xa202ff02, 0x4f7ffffe    ; 0670c: s_mul_f32 s2, s2, 0x4f7ffffe
    dd 0xbf870511    ; 06714: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(SALU_CYCLE_2)
    dd 0x300e0282    ; 06718: v_lshlrev_b32_e32 v7, 2, v1
    dd 0xbe826702    ; 0671c: s_cvt_u32_f32 s2, s2
    dd 0xbfc00000    ; 06720: s_wait_loadcnt 0x0
    dd 0xbf880f9f    ; 06724: s_wait_alu depctr_va_vdst(0)
    dd 0xee05c00a, 0x00000002, 0x00000007    ; 06728: global_load_b128 v[2:5], v7, s[10:11]
    dd 0x96460246    ; 06734: s_mul_i32 s70, s70, s2
    dd 0xbf870499    ; 06738: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x96844602    ; 0673c: s_mul_hi_u32 s4, s2, s70
    dd 0x81020402    ; 06740: s_add_co_i32 s2, s2, s4
    dd 0xbf870099    ; 06744: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd72d0001, 0x02000500    ; 06748: v_mul_hi_u32 v1, v0, s2
    dd 0xd72c0006, 0x02008901    ; 06750: v_mul_lo_u32 v6, v1, s68
    dd 0xbf870091    ; 06758: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf414081, 0x00010100, 0x06000608    ; 0675c: v_dual_add_nc_u32 v8, 1, v1 :: v_dual_sub_nc_u32 v6, v0, v6
    dd 0xd44b0002, 0x02020c44    ; 06768: v_cmp_le_u32_e64 s2, s68, v6
    dd 0x4e120c44    ; 06770: v_subrev_nc_u32_e32 v9, s68, v6
    dd 0xbf870091    ; 06774: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf249101, 0x02080106, 0x06020901    ; 06778: v_dual_cndmask_b32 v1, v1, v8, s2 :: v_dual_cndmask_b32 v6, v6, v9, s2
    dd 0x4a100281    ; 06784: v_add_nc_u32_e32 v8, 1, v1
    dd 0xbf8700a2    ; 06788: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd44b0002, 0x02020c44    ; 0678c: v_cmp_le_u32_e64 s2, s68, v6
    dd 0x4e120c44    ; 06794: v_subrev_nc_u32_e32 v9, s68, v6
    dd 0xcf249101, 0x02080106, 0x06020901    ; 06798: v_dual_cndmask_b32 v1, v1, v8, s2 :: v_dual_cndmask_b32 v6, v6, v9, s2
    dd 0xbf870091    ; 067a4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x300c0c85    ; 067a8: v_lshlrev_b32_e32 v6, 5, v6
    dd 0xd60b0006, 0x0419ff01, 0x00000300    ; 067ac: v_mad_u32_u24 v6, v1, 0x300, v6
    dd 0xbfc00000    ; 067b8: s_wait_loadcnt 0x0
    dd 0xca520480, 0x02020680    ; 067bc: v_dual_cndmask_b32 v2, 0, v2 :: v_dual_cndmask_b32 v3, 0, v3
    dd 0xca520880, 0x04000a80    ; 067c4: v_dual_cndmask_b32 v4, 0, v4 :: v_dual_cndmask_b32 v1, 0, v5
    dd 0xbf8704a2    ; 067cc: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf551088, 0x00020088, 0x08000205    ; 067d0: v_dual_lshrrev_b32 v5, 8, v2 :: v_dual_lshlrev_b32 v8, 8, v2
    dd 0xbe8200ff, 0x000000ff    ; 067dc: s_mov_b32 s2, 0xff
    dd 0xcf552090, 0x00020002, 0x02400209    ; 067e4: v_dual_lshrrev_b32 v9, 16, v2 :: v_dual_bitop2_b32 v2, s2, v2 bitop3:0x40
    dd 0xcf551088, 0x00030088, 0x0b00030a    ; 067f0: v_dual_lshrrev_b32 v10, 8, v3 :: v_dual_lshlrev_b32 v11, 8, v3
    dd 0xbe8200ff, 0x000000ff    ; 067fc: s_mov_b32 s2, 0xff
    dd 0xbf8704b9    ; 06804: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf552090, 0x00030002, 0x0340030c    ; 06808: v_dual_lshrrev_b32 v12, 16, v3 :: v_dual_bitop2_b32 v3, s2, v3 bitop3:0x40
    dd 0xcf551088, 0x00040088, 0x0f00040d    ; 06814: v_dual_lshrrev_b32 v13, 8, v4 :: v_dual_lshlrev_b32 v15, 8, v4
    dd 0xbe8200ff, 0x000000ff    ; 06820: s_mov_b32 s2, 0xff
    dd 0xcf552090, 0x00040002, 0x11400410    ; 06828: v_dual_lshrrev_b32 v16, 16, v4 :: v_dual_bitop2_b32 v17, s2, v4 bitop3:0x40
    dd 0x360a0aff, 0x00ff0000    ; 06834: v_and_b32_e32 v5, 0xff0000, v5
    dd 0xd6570002, 0x0409ff08, 0x00ff0000    ; 0683c: v_and_or_b32 v2, v8, 0xff0000, v2
    dd 0x361414ff, 0x00ff0000    ; 06848: v_and_b32_e32 v10, 0xff0000, v10
    dd 0xd6570004, 0x040dff0b, 0x00ff0000    ; 06850: v_and_or_b32 v4, v11, 0xff0000, v3
    dd 0x36161aff, 0x00ff0000    ; 0685c: v_and_b32_e32 v11, 0xff0000, v13
    dd 0xd6570008, 0x0445ff0f, 0x00ff0000    ; 06864: v_and_or_b32 v8, v15, 0xff0000, v17
    dd 0xd6570003, 0x0415ff09, 0x000000ff    ; 06870: v_and_or_b32 v3, v9, 0xff, v5
    dd 0xd6570005, 0x0429ff0c, 0x000000ff    ; 0687c: v_and_or_b32 v5, v12, 0xff, v10
    dd 0xbf870004    ; 06888: s_delay_alu instid0(VALU_DEP_4)
    dd 0xd6570009, 0x042dff10, 0x000000ff    ; 0688c: v_and_or_b32 v9, v16, 0xff, v11
    dd 0xbf881f9f    ; 06898: s_wait_alu depctr_va_vdst(1)
    dd 0xdb7c0000, 0x00000206    ; 0689c: ds_store_b128 v6, v[2:5]
    dd 0xbf880f9f    ; 068a4: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340010, 0x00000806    ; 068a8: ds_store_b64 v6, v[8:9] offset:16
    dd 0x8c7e037e    ; 068b0: s_or_b32 exec_lo, exec_lo, s3
    dd 0xbe822005    ; 068b4: s_and_saveexec_b32 s2, s5
    dd 0xbfa50017    ; 068b8: s_cbranch_execz 23
    dd 0xbfc00000    ; 068bc: s_wait_loadcnt 0x0
    dd 0xbf88ff83    ; 068c0: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf455088, 0x00010090, 0x03000102    ; 068c4: v_dual_lshlrev_b32 v2, 8, v1 :: v_dual_lshrrev_b32 v3, 16, v1
    dd 0xbe8300ff, 0x000000ff    ; 068d0: s_mov_b32 s3, 0xff
    dd 0xbf870099    ; 068d8: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf552088, 0x00010003, 0x01400104    ; 068dc: v_dual_lshrrev_b32 v4, 8, v1 :: v_dual_bitop2_b32 v1, s3, v1 bitop3:0x40
    dd 0x360808ff, 0x00ff0000    ; 068e8: v_and_b32_e32 v4, 0xff0000, v4
    dd 0xbf870112    ; 068f0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd6570001, 0x0405ff02, 0x00ff0000    ; 068f4: v_and_or_b32 v1, v2, 0xff0000, v1
    dd 0xd6570002, 0x0411ff03, 0x000000ff    ; 06900: v_and_or_b32 v2, v3, 0xff, v4
    dd 0xbf880f9f    ; 0690c: s_wait_alu depctr_va_vdst(0)
    dd 0xd8380706, 0x00020106    ; 06910: ds_store_2addr_b32 v6, v1, v2 offset0:6 offset1:7
    dd 0x8c7e027e    ; 06918: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbfc80000    ; 0691c: s_wait_loadcnt_dscnt 0x0
    dd 0xbe804ec1    ; 06920: s_barrier_signal -1
    dd 0x8502811d    ; 06924: s_lshr_b32 s2, s29, 1
    dd 0xbf94ffff    ; 06928: s_barrier_wait 0xffff
    dd 0xbe8c007e    ; 0692c: s_mov_b32 s12, exec_lo
    dd 0x7d980002    ; 06930: v_cmpx_gt_u32_e32 s2, v0
    dd 0xbfa500a0    ; 06934: s_cbranch_execz 160
    dd 0xbf02801c    ; 06938: s_cmp_gt_i32 s28, 0
    dd 0xbf88ff83    ; 0693c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x30020082    ; 06940: v_lshlrev_b32_e32 v1, 2, v0
    dd 0x980280c1    ; 06944: s_cselect_b32 s2, -1, 0
    dd 0x8b031a7e    ; 06948: s_and_b32 s3, exec_lo, s26
    dd 0xbfa10034    ; 0694c: s_cbranch_scc0 52
    dd 0x7e040280    ; 06950: v_mov_b32_e32 v2, 0
    dd 0x8b027e02    ; 06954: s_and_b32 s2, s2, exec_lo
    dd 0xbfa10084    ; 06958: s_cbranch_scc0 132
    dd 0xbe820080    ; 0695c: s_mov_b32 s2, 0
    dd 0xbf8704a9    ; 06960: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xd6350003, 0x0405fe02, 0x00000300    ; 06964: v_mad_u32 v3, s2, 0x300, v1
    dd 0x81028802    ; 06970: s_add_co_i32 s2, s2, 8
    dd 0xbf0a2102    ; 06974: s_cmp_lt_u32 s2, s33
    dd 0xbf880f9f    ; 06978: s_wait_alu depctr_va_vdst(0)
    dd 0xd8e00300, 0x04000003    ; 0697c: ds_load_2addr_stride64_b32 v[4:5], v3 offset1:3
    dd 0xd8e00906, 0x06000003    ; 06984: ds_load_2addr_stride64_b32 v[6:7], v3 offset0:6 offset1:9
    dd 0xd8e00f0c, 0x08000003    ; 0698c: ds_load_2addr_stride64_b32 v[8:9], v3 offset0:12 offset1:15
    dd 0xd8e01512, 0x0a000003    ; 06994: ds_load_2addr_stride64_b32 v[10:11], v3 offset0:18 offset1:21
    dd 0xbfc60003    ; 0699c: s_wait_dscnt 0x3
    dd 0x4a080504    ; 069a0: v_add_nc_u32_e32 v4, v4, v2
    dd 0xbf880f9f    ; 069a4: s_wait_alu depctr_va_vdst(0)
    dd 0xd83c0300, 0x00040203    ; 069a8: ds_store_2addr_stride64_b32 v3, v2, v4 offset1:3
    dd 0xbf88ff83    ; 069b0: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a040905    ; 069b4: v_add_nc_u32_e32 v2, v5, v4
    dd 0xbfc60003    ; 069b8: s_wait_dscnt 0x3
    dd 0xbf870001    ; 069bc: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4a080506    ; 069c0: v_add_nc_u32_e32 v4, v6, v2
    dd 0xbf880f9f    ; 069c4: s_wait_alu depctr_va_vdst(0)
    dd 0xd83c0906, 0x00040203    ; 069c8: ds_store_2addr_stride64_b32 v3, v2, v4 offset0:6 offset1:9
    dd 0xbf88ff83    ; 069d0: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a040907    ; 069d4: v_add_nc_u32_e32 v2, v7, v4
    dd 0xbfc60003    ; 069d8: s_wait_dscnt 0x3
    dd 0xbf870001    ; 069dc: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4a080508    ; 069e0: v_add_nc_u32_e32 v4, v8, v2
    dd 0xbf880f9f    ; 069e4: s_wait_alu depctr_va_vdst(0)
    dd 0xd83c0f0c, 0x00040203    ; 069e8: ds_store_2addr_stride64_b32 v3, v2, v4 offset0:12 offset1:15
    dd 0xbf88ff83    ; 069f0: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a040909    ; 069f4: v_add_nc_u32_e32 v2, v9, v4
    dd 0xbfc60003    ; 069f8: s_wait_dscnt 0x3
    dd 0xbf870001    ; 069fc: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4a08050a    ; 06a00: v_add_nc_u32_e32 v4, v10, v2
    dd 0xbf880f9f    ; 06a04: s_wait_alu depctr_va_vdst(0)
    dd 0xd83c1512, 0x00040203    ; 06a08: ds_store_2addr_stride64_b32 v3, v2, v4 offset0:18 offset1:21
    dd 0xbf88ff83    ; 06a10: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a04090b    ; 06a14: v_add_nc_u32_e32 v2, v11, v4
    dd 0xbfa2ffd1    ; 06a18: s_cbranch_scc1 65489
    dd 0xbfa00053    ; 06a1c: s_branch 83
    dd 0x8b027e02    ; 06a20: s_and_b32 s2, s2, exec_lo
    dd 0xbfa1004b    ; 06a24: s_cbranch_scc0 75
    dd 0x810dc73a    ; 06a28: s_add_co_i32 s13, s58, -7
    dd 0x810ec63a    ; 06a2c: s_add_co_i32 s14, s58, -6
    dd 0x810fc53a    ; 06a30: s_add_co_i32 s15, s58, -5
    dd 0x8110c43a    ; 06a34: s_add_co_i32 s16, s58, -4
    dd 0x8111c33a    ; 06a38: s_add_co_i32 s17, s58, -3
    dd 0x8112c23a    ; 06a3c: s_add_co_i32 s18, s58, -2
    dd 0x7e080280    ; 06a40: v_mov_b32_e32 v4, 0
    dd 0x8113c13a    ; 06a44: s_add_co_i32 s19, s58, -1
    dd 0x7e040280    ; 06a48: v_mov_b32_e32 v2, 0
    dd 0xbe940080    ; 06a4c: s_mov_b32 s20, 0
    dd 0x7e060301    ; 06a50: v_mov_b32_e32 v3, v1
    dd 0xbf06143a    ; 06a54: s_cmp_eq_u32 s58, s20
    dd 0xbf880f9f    ; 06a58: s_wait_alu depctr_va_vdst(0)
    dd 0xd8e00300, 0x06000003    ; 06a5c: ds_load_2addr_stride64_b32 v[6:7], v3 offset1:3
    dd 0x986a80c1    ; 06a64: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf061413    ; 06a68: s_cmp_eq_u32 s19, s20
    dd 0x02180504    ; 06a6c: v_cndmask_b32_e32 v12, v4, v2, vcc_lo
    dd 0x986a80c1    ; 06a70: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf061412    ; 06a74: s_cmp_eq_u32 s18, s20
    dd 0xbf880f9f    ; 06a78: s_wait_alu depctr_va_vdst(0)
    dd 0xd8e00906, 0x04000003    ; 06a7c: ds_load_2addr_stride64_b32 v[4:5], v3 offset0:6 offset1:9
    dd 0x980280c1    ; 06a84: s_cselect_b32 s2, -1, 0
    dd 0xbf061411    ; 06a88: s_cmp_eq_u32 s17, s20
    dd 0xd8e00f0c, 0x08000003    ; 06a8c: ds_load_2addr_stride64_b32 v[8:9], v3 offset0:12 offset1:15
    dd 0x980380c1    ; 06a94: s_cselect_b32 s3, -1, 0
    dd 0xbf061410    ; 06a98: s_cmp_eq_u32 s16, s20
    dd 0xd8e01512, 0x0a000003    ; 06a9c: ds_load_2addr_stride64_b32 v[10:11], v3 offset0:18 offset1:21
    dd 0xbf88ff83    ; 06aa4: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a0606ff, 0x00001800    ; 06aa8: v_add_nc_u32_e32 v3, 0x1800, v3
    dd 0x980480c1    ; 06ab0: s_cselect_b32 s4, -1, 0
    dd 0xbf06140f    ; 06ab4: s_cmp_eq_u32 s15, s20
    dd 0x980580c1    ; 06ab8: s_cselect_b32 s5, -1, 0
    dd 0xbf06140e    ; 06abc: s_cmp_eq_u32 s14, s20
    dd 0xbfc60003    ; 06ac0: s_wait_dscnt 0x3
    dd 0x4a040506    ; 06ac4: v_add_nc_u32_e32 v2, v6, v2
    dd 0x980680c1    ; 06ac8: s_cselect_b32 s6, -1, 0
    dd 0xbf06140d    ; 06acc: s_cmp_eq_u32 s13, s20
    dd 0x980780c1    ; 06ad0: s_cselect_b32 s7, -1, 0
    dd 0xbf8704a1    ; 06ad4: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf25010c, 0x6a020107, 0x02000206    ; 06ad8: v_dual_cndmask_b32 v6, v12, v2, vcc_lo :: v_dual_add_nc_u32 v2, v7, v2
    dd 0x81148814    ; 06ae4: s_add_co_i32 s20, s20, 8
    dd 0xbf0a2114    ; 06ae8: s_cmp_lt_u32 s20, s33
    dd 0xbfc60002    ; 06aec: s_wait_dscnt 0x2
    dd 0xbf870091    ; 06af0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf250106, 0x02020104, 0x02000206    ; 06af4: v_dual_cndmask_b32 v6, v6, v2, s2 :: v_dual_add_nc_u32 v2, v4, v2
    dd 0xcf250106, 0x03020105, 0x02000204    ; 06b00: v_dual_cndmask_b32 v4, v6, v2, s3 :: v_dual_add_nc_u32 v2, v5, v2
    dd 0xbf8700b1    ; 06b0c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_1)
    dd 0xd5010004, 0x00120504    ; 06b10: v_cndmask_b32_e64 v4, v4, v2, s4
    dd 0xbfc60001    ; 06b18: s_wait_dscnt 0x1
    dd 0x4a040508    ; 06b1c: v_add_nc_u32_e32 v2, v8, v2
    dd 0xcf250104, 0x05020109, 0x02000204    ; 06b20: v_dual_cndmask_b32 v4, v4, v2, s5 :: v_dual_add_nc_u32 v2, v9, v2
    dd 0xbfc60000    ; 06b2c: s_wait_dscnt 0x0
    dd 0xbf870091    ; 06b30: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf250104, 0x0602010a, 0x02000204    ; 06b34: v_dual_cndmask_b32 v4, v4, v2, s6 :: v_dual_add_nc_u32 v2, v10, v2
    dd 0xcf250104, 0x0702010b, 0x02000204    ; 06b40: v_dual_cndmask_b32 v4, v4, v2, s7 :: v_dual_add_nc_u32 v2, v11, v2
    dd 0xbfa2ffc1    ; 06b4c: s_cbranch_scc1 65473
    dd 0xbfa00003    ; 06b50: s_branch 3
    dd 0xcf208080, 0x00000080, 0x04000002    ; 06b54: v_dual_mov_b32 v2, 0 :: v_dual_mov_b32 v4, 0
    dd 0xbf880f9f    ; 06b60: s_wait_alu depctr_va_vdst(0)
    dd 0xd8340000, 0x00000401    ; 06b64: ds_store_b32 v1, v4
    dd 0xbe8200ff, 0x0000ffff    ; 06b6c: s_mov_b32 s2, 0xffff
    dd 0xbf88ff83    ; 06b74: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf452082, 0x00000002, 0x03400201    ; 06b78: v_dual_lshlrev_b32 v1, 2, v0 :: v_dual_bitop2_b32 v3, s2, v2 bitop3:0x40
    dd 0xbf870091    ; 06b84: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf550090, 0x0002008f, 0x03000304    ; 06b88: v_dual_lshrrev_b32 v4, 16, v2 :: v_dual_add_nc_u32 v3, 15, v3
    dd 0xcf41508f, 0x00040084, 0x03000304    ; 06b94: v_dual_add_nc_u32 v4, 15, v4 :: v_dual_lshrrev_b32 v3, 4, v3
    dd 0xbf870091    ; 06ba0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x32080884    ; 06ba4: v_lshrrev_b32_e32 v4, 4, v4
    dd 0x7f063904    ; 06ba8: v_mov_b16_e32 v3.h, v4.l
    dd 0xbf880f9f    ; 06bac: s_wait_alu depctr_va_vdst(0)
    dd 0xd83cc3c0, 0x00030201    ; 06bb0: ds_store_2addr_stride64_b32 v1, v2, v3 offset0:192 offset1:195
    dd 0x8c7e0c7e    ; 06bb8: s_or_b32 exec_lo, exec_lo, s12
    dd 0xbfc60000    ; 06bbc: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 06bc0: s_barrier_signal -1
    dd 0xbe870080    ; 06bc4: s_mov_b32 s7, 0
    dd 0xbf06803a    ; 06bc8: s_cmp_eq_u32 s58, 0
    dd 0x980280c1    ; 06bcc: s_cselect_b32 s2, -1, 0
    dd 0x8b6a247e    ; 06bd0: s_and_b32 vcc_lo, exec_lo, s36
    dd 0x8c0c021a    ; 06bd4: s_or_b32 s12, s26, s2
    dd 0xbf94ffff    ; 06bd8: s_barrier_wait 0xffff
    dd 0xbfa30019    ; 06bdc: s_cbranch_vccz 25
    dd 0xbe820080    ; 06be0: s_mov_b32 s2, 0
    dd 0xbe832000    ; 06be4: s_and_saveexec_b32 s3, s0
    dd 0xbfa50014    ; 06be8: s_cbranch_execz 20
    dd 0xbf88ff83    ; 06bec: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e020280    ; 06bf0: v_mov_b32_e32 v1, 0
    dd 0xbf04811d    ; 06bf4: s_cmp_lt_i32 s29, 1
    dd 0xbfa2000f    ; 06bf8: s_cbranch_scc1 15
    dd 0xbe840080    ; 06bfc: s_mov_b32 s4, 0
    dd 0xbf870009    ; 06c00: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x84058104    ; 06c04: s_lshl_b32 s5, s4, 1
    dd 0x81048104    ; 06c08: s_add_co_i32 s4, s4, 1
    dd 0x7e040205    ; 06c0c: v_mov_b32_e32 v2, s5
    dd 0xbf061d04    ; 06c10: s_cmp_eq_u32 s4, s29
    dd 0xbf880f9f    ; 06c14: s_wait_alu depctr_va_vdst(0)
    dd 0xd8f0c300, 0x03000002    ; 06c18: ds_load_u16 v3, v2 offset:49920
    dd 0xd87cc600, 0x00000102    ; 06c20: ds_store_b16 v2, v1 offset:50688
    dd 0xbfc60001    ; 06c28: s_wait_dscnt 0x1
    dd 0xbf88ff83    ; 06c2c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a020701    ; 06c30: v_add_nc_u32_e32 v1, v1, v3
    dd 0xbfa1fff2    ; 06c34: s_cbranch_scc0 65522
    dd 0x8b077e0c    ; 06c38: s_and_b32 s7, s12, exec_lo
    dd 0x8c7e037e    ; 06c3c: s_or_b32 exec_lo, exec_lo, s3
    dd 0xbfa00001    ; 06c40: s_branch 1
    dd 0xbe8200c1    ; 06c44: s_mov_b32 s2, -1
    dd 0xbf870009    ; 06c48: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b6a027e    ; 06c4c: s_and_b32 vcc_lo, exec_lo, s2
    dd 0xbfa3012d    ; 06c50: s_cbranch_vccz 301
    dd 0xd44c0002, 0x020200a0    ; 06c54: v_cmp_gt_u32_e64 s2, 32, v0
    dd 0x8b6a1b7e    ; 06c5c: s_and_b32 vcc_lo, exec_lo, s27
    dd 0xbfa30074    ; 06c60: s_cbranch_vccz 116
    dd 0xbe832002    ; 06c64: s_and_saveexec_b32 s3, s2
    dd 0xbf870009    ; 06c68: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8d0d037e    ; 06c6c: s_xor_b32 s13, exec_lo, s3
    dd 0xbfa5006d    ; 06c70: s_cbranch_execz 109
    dd 0xbf88ff83    ; 06c74: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf451083, 0x00000082, 0x01000004    ; 06c78: v_dual_lshlrev_b32 v4, 3, v0 :: v_dual_lshlrev_b32 v1, 2, v0
    dd 0x7c920081    ; 06c84: v_cmp_lt_u32_e32 vcc_lo, 1, v0
    dd 0xd4490003, 0x02020083    ; 06c88: v_cmp_lt_u32_e64 s3, 3, v0
    dd 0xd4490004, 0x02020087    ; 06c90: v_cmp_lt_u32_e64 s4, 7, v0
    dd 0xd4490005, 0x0202008f    ; 06c98: v_cmp_lt_u32_e64 s5, 15, v0
    dd 0xd44a0006, 0x0202009f    ; 06ca0: v_cmp_eq_u32_e64 s6, 31, v0
    dd 0x4a0402ff, 0x0000007c    ; 06ca8: v_add_nc_u32_e32 v2, 0x7c, v1
    dd 0x4a0602ff, 0x00000078    ; 06cb0: v_add_nc_u32_e32 v3, 0x78, v1
    dd 0x4a0a02ff, 0x00000070    ; 06cb8: v_add_nc_u32_e32 v5, 0x70, v1
    dd 0xbe8e00ff, 0x00000060    ; 06cc0: s_mov_b32 s14, 0x60
    dd 0xbf870249    ; 06cc8: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_3) | instid1(VALU_DEP_4)
    dd 0xcf41200e, 0x000100c0, 0x01140106    ; 06ccc: v_dual_add_nc_u32 v6, s14, v1 :: v_dual_bitop2_b32 v1, 64, v1 bitop3:0x14
    dd 0x360e04ff, 0x0000007c    ; 06cd8: v_and_b32_e32 v7, 0x7c, v2
    dd 0x361006ff, 0x0000007c    ; 06ce0: v_and_b32_e32 v8, 0x7c, v3
    dd 0x360a0aff, 0x0000007c    ; 06ce8: v_and_b32_e32 v5, 0x7c, v5
    dd 0x360c0cff, 0x0000007c    ; 06cf0: v_and_b32_e32 v6, 0x7c, v6
    dd 0x91077e07    ; 06cf8: s_and_not1_b32 s7, s7, exec_lo
    dd 0x8b060c06    ; 06cfc: s_and_b32 s6, s6, s12
    dd 0xbf882f9f    ; 06d00: s_wait_alu depctr_va_vdst(2)
    dd 0xd9d8c300, 0x02000004    ; 06d04: ds_load_b64 v[2:3], v4 offset:49920
    dd 0x8c070607    ; 06d0c: s_or_b32 s7, s7, s6
    dd 0xbfc60000    ; 06d10: s_wait_dscnt 0x0
    dd 0xcf555090, 0x00020090, 0x0a000309    ; 06d14: v_dual_lshrrev_b32 v9, 16, v2 :: v_dual_lshrrev_b32 v10, 16, v3
    dd 0x361604ff, 0x0000ffff    ; 06d20: v_and_b32_e32 v11, 0xffff, v2
    dd 0x360606ff, 0x0000ffff    ; 06d28: v_and_b32_e32 v3, 0xffff, v3
    dd 0xbf870092    ; 06d30: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf450090, 0x00020109, 0x09000b02    ; 06d34: v_dual_lshlrev_b32 v2, 16, v2 :: v_dual_add_nc_u32 v9, v9, v11
    dd 0x4a160709    ; 06d40: v_add_nc_u32_e32 v11, v9, v3
    dd 0xbf870001    ; 06d44: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4a06150b    ; 06d48: v_add_nc_u32_e32 v3, v11, v10
    dd 0xbf880f9f    ; 06d4c: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x07000307    ; 06d50: ds_bpermute_b32 v7, v7, v3
    dd 0xbfc60000    ; 06d58: s_wait_dscnt 0x0
    dd 0xd5010007, 0x00010107    ; 06d5c: v_cndmask_b32_e64 v7, v7, 0, s0
    dd 0xbf88ff83    ; 06d64: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870001    ; 06d68: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4a0e0707    ; 06d6c: v_add_nc_u32_e32 v7, v7, v3
    dd 0xbf880f9f    ; 06d70: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x08000708    ; 06d74: ds_bpermute_b32 v8, v8, v7
    dd 0xbfc60000    ; 06d7c: s_wait_dscnt 0x0
    dd 0x02101080    ; 06d80: v_cndmask_b32_e32 v8, 0, v8, vcc_lo
    dd 0xbf88ff83    ; 06d84: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870001    ; 06d88: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4a0e0f08    ; 06d8c: v_add_nc_u32_e32 v7, v8, v7
    dd 0xbf880f9f    ; 06d90: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x05000705    ; 06d94: ds_bpermute_b32 v5, v5, v7
    dd 0xbfc60000    ; 06d9c: s_wait_dscnt 0x0
    dd 0xd5010005, 0x000e0a80    ; 06da0: v_cndmask_b32_e64 v5, 0, v5, s3
    dd 0xbf88ff83    ; 06da8: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870001    ; 06dac: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4a0a0f05    ; 06db0: v_add_nc_u32_e32 v5, v5, v7
    dd 0xbf880f9f    ; 06db4: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x06000506    ; 06db8: ds_bpermute_b32 v6, v6, v5
    dd 0xbfc60000    ; 06dc0: s_wait_dscnt 0x0
    dd 0xd5010006, 0x00120c80    ; 06dc4: v_cndmask_b32_e64 v6, 0, v6, s4
    dd 0xbf88ff83    ; 06dcc: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870001    ; 06dd0: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4a0a0b06    ; 06dd4: v_add_nc_u32_e32 v5, v6, v5
    dd 0xbf880f9f    ; 06dd8: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x01000501    ; 06ddc: ds_bpermute_b32 v1, v1, v5
    dd 0xbfc60000    ; 06de4: s_wait_dscnt 0x0
    dd 0xd5010001, 0x00160280    ; 06de8: v_cndmask_b32_e64 v1, 0, v1, s5
    dd 0xbf88ff83    ; 06df0: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870091    ; 06df4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a020b01    ; 06df8: v_add_nc_u32_e32 v1, v1, v5
    dd 0x4c0a0701    ; 06dfc: v_sub_nc_u32_e32 v5, v1, v3
    dd 0xbf870121    ; 06e00: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xcf410105, 0x00090105, 0x06000b03    ; 06e04: v_dual_add_nc_u32 v3, v5, v9 :: v_dual_add_nc_u32 v6, v5, v11
    dd 0xcc0a4002, 0x0a020b02    ; 06e10: v_pk_add_u16 v2, v2, v5 op_sel_hi:[1,0]
    dd 0x7f063906    ; 06e18: v_mov_b16_e32 v3.h, v6.l
    dd 0xbf880f9f    ; 06e1c: s_wait_alu depctr_va_vdst(0)
    dd 0xd934c600, 0x00000204    ; 06e20: ds_store_b64 v4, v[2:3] offset:50688
    dd 0x8c7e0d7e    ; 06e28: s_or_b32 exec_lo, exec_lo, s13
    dd 0xbe830080    ; 06e2c: s_mov_b32 s3, 0
    dd 0xbfa00001    ; 06e30: s_branch 1
    dd 0xbe8300c1    ; 06e34: s_mov_b32 s3, -1
    dd 0xbf870009    ; 06e38: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b6a037e    ; 06e3c: s_and_b32 vcc_lo, exec_lo, s3
    dd 0xbfa300b1    ; 06e40: s_cbranch_vccz 177
    dd 0xbe862002    ; 06e44: s_and_saveexec_b32 s6, s2
    dd 0xbfa500ae    ; 06e48: s_cbranch_execz 174
    dd 0xbf88ff83    ; 06e4c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x16020098    ; 06e50: v_mul_u32_u24_e32 v1, 24, v0
    dd 0xd60b0002, 0x03fd3100, 0x0000c300    ; 06e54: v_mad_u32_u24 v2, v0, 24, 0xc300
    dd 0x30060082    ; 06e60: v_lshlrev_b32_e32 v3, 2, v0
    dd 0x7c920081    ; 06e64: v_cmp_lt_u32_e32 vcc_lo, 1, v0
    dd 0xd4490002, 0x02020083    ; 06e68: v_cmp_lt_u32_e64 s2, 3, v0
    dd 0xd4490003, 0x02020087    ; 06e70: v_cmp_lt_u32_e64 s3, 7, v0
    dd 0xd4490004, 0x0202008f    ; 06e78: v_cmp_lt_u32_e64 s4, 15, v0
    dd 0xd60b0008, 0x03fd3100, 0x0000c604    ; 06e80: v_mad_u32_u24 v8, v0, 24, 0xc604
    dd 0xd60b0009, 0x03fd3100, 0x0000c60c    ; 06e8c: v_mad_u32_u24 v9, v0, 24, 0xc60c
    dd 0xd44a0005, 0x0202009f    ; 06e98: v_cmp_eq_u32_e64 s5, 31, v0
    dd 0x4a0806ff, 0x0000007c    ; 06ea0: v_add_nc_u32_e32 v4, 0x7c, v3
    dd 0x4a0a06ff, 0x00000078    ; 06ea8: v_add_nc_u32_e32 v5, 0x78, v3
    dd 0x4a0c06ff, 0x00000070    ; 06eb0: v_add_nc_u32_e32 v6, 0x70, v3
    dd 0xbe8d00ff, 0x00000060    ; 06eb8: s_mov_b32 s13, 0x60
    dd 0xbf870009    ; 06ec0: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf41200d, 0x000300c0, 0x0a140307    ; 06ec4: v_dual_add_nc_u32 v7, s13, v3 :: v_dual_bitop2_b32 v10, 64, v3 bitop3:0x14
    dd 0x4a1602ff, 0x0000c400    ; 06ed0: v_add_nc_u32_e32 v11, 0xc400, v1
    dd 0x361808ff, 0x0000007c    ; 06ed8: v_and_b32_e32 v12, 0x7c, v4
    dd 0x361a0aff, 0x0000007c    ; 06ee0: v_and_b32_e32 v13, 0x7c, v5
    dd 0x361e0cff, 0x0000007c    ; 06ee8: v_and_b32_e32 v15, 0x7c, v6
    dd 0x36200eff, 0x0000007c    ; 06ef0: v_and_b32_e32 v16, 0x7c, v7
    dd 0xbf882f9f    ; 06ef8: s_wait_alu depctr_va_vdst(2)
    dd 0xd9dc0100, 0x02000002    ; 06efc: ds_load_2addr_b64 v[2:5], v2 offset1:1
    dd 0xbf880f9f    ; 06f04: s_wait_alu depctr_va_vdst(0)
    dd 0xd9d8c310, 0x06000001    ; 06f08: ds_load_b64 v[6:7], v1 offset:49936
    dd 0x91077e07    ; 06f10: s_and_not1_b32 s7, s7, exec_lo
    dd 0x8b050c05    ; 06f14: s_and_b32 s5, s5, s12
    dd 0xbf870009    ; 06f18: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8c070507    ; 06f1c: s_or_b32 s7, s7, s5
    dd 0xbfc60001    ; 06f20: s_wait_dscnt 0x1
    dd 0xbf88ff83    ; 06f24: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf555090, 0x00020090, 0x11000301    ; 06f28: v_dual_lshrrev_b32 v1, 16, v2 :: v_dual_lshrrev_b32 v17, 16, v3
    dd 0xcf555090, 0x00040090, 0x13000512    ; 06f34: v_dual_lshrrev_b32 v18, 16, v4 :: v_dual_lshrrev_b32 v19, 16, v5
    dd 0x362804ff, 0x0000ffff    ; 06f40: v_and_b32_e32 v20, 0xffff, v2
    dd 0x360606ff, 0x0000ffff    ; 06f48: v_and_b32_e32 v3, 0xffff, v3
    dd 0x360808ff, 0x0000ffff    ; 06f50: v_and_b32_e32 v4, 0xffff, v4
    dd 0xbe8500ff, 0x0000ffff    ; 06f58: s_mov_b32 s5, 0xffff
    dd 0xbfc60000    ; 06f60: s_wait_dscnt 0x0
    dd 0xcf552090, 0x00060005, 0x05400515    ; 06f64: v_dual_lshrrev_b32 v21, 16, v6 :: v_dual_bitop2_b32 v5, s5, v5 bitop3:0x40
    dd 0xbe8500ff, 0x0000ffff    ; 06f70: s_mov_b32 s5, 0xffff
    dd 0xbf8704a9    ; 06f78: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf552090, 0x00070005, 0x06400616    ; 06f7c: v_dual_lshrrev_b32 v22, 16, v7 :: v_dual_bitop2_b32 v6, s5, v6 bitop3:0x40
    dd 0xbe8500ff, 0x0000ffff    ; 06f88: s_mov_b32 s5, 0xffff
    dd 0xcf412101, 0x00140005, 0x07400714    ; 06f90: v_dual_add_nc_u32 v20, v1, v20 :: v_dual_bitop2_b32 v7, s5, v7 bitop3:0x40
    dd 0xbf870091    ; 06f9c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a060714    ; 06fa0: v_add_nc_u32_e32 v3, v20, v3
    dd 0x4a222303    ; 06fa4: v_add_nc_u32_e32 v17, v3, v17
    dd 0xbf870091    ; 06fa8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a080911    ; 06fac: v_add_nc_u32_e32 v4, v17, v4
    dd 0x4a242504    ; 06fb0: v_add_nc_u32_e32 v18, v4, v18
    dd 0xbf870091    ; 06fb4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a0a0b12    ; 06fb8: v_add_nc_u32_e32 v5, v18, v5
    dd 0x4a262705    ; 06fbc: v_add_nc_u32_e32 v19, v5, v19
    dd 0xbf870091    ; 06fc0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a0c0d13    ; 06fc4: v_add_nc_u32_e32 v6, v19, v6
    dd 0x4a2a2b06    ; 06fc8: v_add_nc_u32_e32 v21, v6, v21
    dd 0xbf870091    ; 06fcc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a0e0f15    ; 06fd0: v_add_nc_u32_e32 v7, v21, v7
    dd 0x4a2c2d07    ; 06fd4: v_add_nc_u32_e32 v22, v7, v22
    dd 0xbf880f9f    ; 06fd8: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x0100160c    ; 06fdc: ds_bpermute_b32 v1, v12, v22
    dd 0xbfc60000    ; 06fe4: s_wait_dscnt 0x0
    dd 0xd5010001, 0x00010101    ; 06fe8: v_cndmask_b32_e64 v1, v1, 0, s0
    dd 0xbf870001    ; 06ff0: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4a022d01    ; 06ff4: v_add_nc_u32_e32 v1, v1, v22
    dd 0xbf880f83    ; 06ff8: s_wait_alu depctr_va_vdst(0) depctr_vm_vsrc(0)
    dd 0xdacc0000, 0x0c00010d    ; 06ffc: ds_bpermute_b32 v12, v13, v1
    dd 0xbfc60000    ; 07004: s_wait_dscnt 0x0
    dd 0x02181880    ; 07008: v_cndmask_b32_e32 v12, 0, v12, vcc_lo
    dd 0xbf88ff83    ; 0700c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870001    ; 07010: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4a02030c    ; 07014: v_add_nc_u32_e32 v1, v12, v1
    dd 0xbf880f9f    ; 07018: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x0c00010f    ; 0701c: ds_bpermute_b32 v12, v15, v1
    dd 0xbfc60000    ; 07024: s_wait_dscnt 0x0
    dd 0xd501000c, 0x000a1880    ; 07028: v_cndmask_b32_e64 v12, 0, v12, s2
    dd 0xbf88ff83    ; 07030: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870001    ; 07034: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4a02030c    ; 07038: v_add_nc_u32_e32 v1, v12, v1
    dd 0xbf880f9f    ; 0703c: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x0c000110    ; 07040: ds_bpermute_b32 v12, v16, v1
    dd 0xbfc60000    ; 07048: s_wait_dscnt 0x0
    dd 0xd501000c, 0x000e1880    ; 0704c: v_cndmask_b32_e64 v12, 0, v12, s3
    dd 0xbf88ff83    ; 07054: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870001    ; 07058: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4a02030c    ; 0705c: v_add_nc_u32_e32 v1, v12, v1
    dd 0xbf880f9f    ; 07060: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x0a00010a    ; 07064: ds_bpermute_b32 v10, v10, v1
    dd 0xbfc60000    ; 0706c: s_wait_dscnt 0x0
    dd 0xd501000a, 0x00121480    ; 07070: v_cndmask_b32_e64 v10, 0, v10, s4
    dd 0xbf88ff83    ; 07078: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870091    ; 0707c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a02030a    ; 07080: v_add_nc_u32_e32 v1, v10, v1
    dd 0x4c142d01    ; 07084: v_sub_nc_u32_e32 v10, v1, v22
    dd 0xbf870111    ; 07088: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd7034002, 0x02021502    ; 0708c: v_add_nc_u16 v2.h, v2.l, v10.l op_sel:[0,0,1]
    dd 0xcf41010a, 0x0014010a, 0x0300030c    ; 07094: v_dual_add_nc_u32 v12, v10, v20 :: v_dual_add_nc_u32 v3, v10, v3
    dd 0xcf41010a, 0x0011010a, 0x0400040d    ; 070a0: v_dual_add_nc_u32 v13, v10, v17 :: v_dual_add_nc_u32 v4, v10, v4
    dd 0x4a1e250a    ; 070ac: v_add_nc_u32_e32 v15, v10, v18
    dd 0x7e04390a    ; 070b0: v_mov_b16_e32 v2.l, v10.l
    dd 0x4a0a0b0a    ; 070b4: v_add_nc_u32_e32 v5, v10, v5
    dd 0x7f183903    ; 070b8: v_mov_b16_e32 v12.h, v3.l
    dd 0x4a06270a    ; 070bc: v_add_nc_u32_e32 v3, v10, v19
    dd 0x7f1a3904    ; 070c0: v_mov_b16_e32 v13.h, v4.l
    dd 0x4a080d0a    ; 070c4: v_add_nc_u32_e32 v4, v10, v6
    dd 0x7f1e3905    ; 070c8: v_mov_b16_e32 v15.h, v5.l
    dd 0xcf41010a, 0x0015010a, 0x06000705    ; 070cc: v_dual_add_nc_u32 v5, v10, v21 :: v_dual_add_nc_u32 v6, v10, v7
    dd 0xbf883f9f    ; 070d8: s_wait_alu depctr_va_vdst(3)
    dd 0xd8380100, 0x000d0c08    ; 070dc: ds_store_2addr_b32 v8, v12, v13 offset1:1
    dd 0x7f063904    ; 070e4: v_mov_b16_e32 v3.h, v4.l
    dd 0x7f0a3906    ; 070e8: v_mov_b16_e32 v5.h, v6.l
    dd 0xbf881f9f    ; 070ec: s_wait_alu depctr_va_vdst(1)
    dd 0xd8380100, 0x00030f09    ; 070f0: ds_store_2addr_b32 v9, v15, v3 offset1:1
    dd 0xbf880f9f    ; 070f8: s_wait_alu depctr_va_vdst(0)
    dd 0xd8388580, 0x0005020b    ; 070fc: ds_store_2addr_b32 v11, v2, v5 offset0:128 offset1:133
    dd 0x8c7e067e    ; 07104: s_or_b32 exec_lo, exec_lo, s6
    dd 0xbe822007    ; 07108: s_and_saveexec_b32 s2, s7
    dd 0xbfa50008    ; 0710c: s_cbranch_execz 8
    dd 0xbf88ff83    ; 07110: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e040280    ; 07114: v_mov_b32_e32 v2, 0
    dd 0x7c9c021f    ; 07118: v_cmp_ge_u32_e32 vcc_lo, s31, v1
    dd 0x020202c1    ; 0711c: v_cndmask_b32_e32 v1, -1, v1, vcc_lo
    dd 0xbf880f9f    ; 07120: s_wait_alu depctr_va_vdst(0)
    dd 0xee068022, 0x00800000, 0x00000002    ; 07124: global_store_b32 v2, v1, s[34:35]
    dd 0xbfc50000    ; 07130: s_wait_xcnt 0x0
    dd 0x8c7e027e    ; 07134: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbfc90000    ; 07138: s_wait_storecnt_dscnt 0x0
    dd 0xbe804ec1    ; 0713c: s_barrier_signal -1
    dd 0x8404811d    ; 07140: s_lshl_b32 s4, s29, 1
    dd 0xbf88ff83    ; 07144: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e020204    ; 07148: v_mov_b32_e32 v1, s4
    dd 0xbf94ffff    ; 0714c: s_barrier_wait 0xffff
    dd 0xbf880f9f    ; 07150: s_wait_alu depctr_va_vdst(0)
    dd 0xd8f0c2fe, 0x02000001    ; 07154: ds_load_u16 v2, v1 offset:49918
    dd 0xbf88ff83    ; 0715c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd8f0c5fe, 0x01000001    ; 07160: ds_load_u16 v1, v1 offset:50686
    dd 0xbfc60001    ; 07168: s_wait_dscnt 0x1
    dd 0x7e040502    ; 0716c: v_readfirstlane_b32 s2, v2
    dd 0xbfc60000    ; 07170: s_wait_dscnt 0x0
    dd 0x7e060501    ; 07174: v_readfirstlane_b32 s3, v1
    dd 0x81020302    ; 07178: s_add_co_i32 s2, s2, s3
    dd 0xbf870009    ; 0717c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbf081f02    ; 07180: s_cmp_gt_u32 s2, s31
    dd 0x980380c1    ; 07184: s_cselect_b32 s3, -1, 0
    dd 0x8b6a1a7e    ; 07188: s_and_b32 vcc_lo, exec_lo, s26
    dd 0xbfa301a1    ; 0718c: s_cbranch_vccz 417
    dd 0x8b6a037e    ; 07190: s_and_b32 vcc_lo, exec_lo, s3
    dd 0xbfa40385    ; 07194: s_cbranch_vccnz 901
    dd 0xbf0aff1c, 0x00000101    ; 07198: s_cmp_lt_u32 s28, 0x101
    dd 0x960d1c1e    ; 071a0: s_mul_i32 s13, s30, s28
    dd 0x96061d21    ; 071a4: s_mul_i32 s6, s33, s29
    dd 0xbe870080    ; 071a8: s_mov_b32 s7, 0
    dd 0xbe81651e    ; 071ac: s_cvt_f32_u32 s1, s30
    dd 0x980380c1    ; 071b0: s_cselect_b32 s3, -1, 0
    dd 0xbf0aff02, 0x000001c9    ; 071b4: s_cmp_lt_u32 s2, 0x1c9
    dd 0xbf8704a9    ; 071bc: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xd6840001, 0x02010001    ; 071c0: v_s_rcp_f32 s1, s1
    dd 0x980280c1    ; 071c8: s_cselect_b32 s2, -1, 0
    dd 0x8b050203    ; 071cc: s_and_b32 s5, s3, s2
    dd 0xbf04ff0d, 0x00000601    ; 071d0: s_cmp_lt_i32 s13, 0x601
    dd 0x980c80c1    ; 071d8: s_cselect_b32 s12, -1, 0
    dd 0x84828206    ; 071dc: s_lshl_b64 s[2:3], s[6:7], 2
    dd 0x8106ff1e, 0x0001ffff    ; 071e0: s_add_co_i32 s6, s30, 0x1ffff
    dd 0x81871e80    ; 071e8: s_sub_co_i32 s7, 0, s30
    dd 0x8b050c05    ; 071ec: s_and_b32 s5, s5, s12
    dd 0xa98a020a    ; 071f0: s_add_nc_u64 s[10:11], s[10:11], s[2:3]
    dd 0xa201ff01, 0x4f7ffffe    ; 071f4: s_mul_f32 s1, s1, 0x4f7ffffe
    dd 0xbf87059b    ; 071fc: s_delay_alu instid0(SALU_CYCLE_3) | instskip(NEXT) | instid1(SALU_CYCLE_3)
    dd 0xbe816701    ; 07200: s_cvt_u32_f32 s1, s1
    dd 0x96070107    ; 07204: s_mul_i32 s7, s7, s1
    dd 0xbf870499    ; 07208: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x96870701    ; 0720c: s_mul_hi_u32 s7, s1, s7
    dd 0x81010701    ; 07210: s_add_co_i32 s1, s1, s7
    dd 0xbf870499    ; 07214: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x96810106    ; 07218: s_mul_hi_u32 s1, s6, s1
    dd 0x96071e01    ; 0721c: s_mul_i32 s7, s1, s30
    dd 0x810c8101    ; 07220: s_add_co_i32 s12, s1, 1
    dd 0x81860706    ; 07224: s_sub_co_i32 s6, s6, s7
    dd 0xbf870009    ; 07228: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x81871e06    ; 0722c: s_sub_co_i32 s7, s6, s30
    dd 0xbf091e06    ; 07230: s_cmp_ge_u32 s6, s30
    dd 0x9801010c    ; 07234: s_cselect_b32 s1, s12, s1
    dd 0x98060607    ; 07238: s_cselect_b32 s6, s7, s6
    dd 0x81078101    ; 0723c: s_add_co_i32 s7, s1, 1
    dd 0xbf091e06    ; 07240: s_cmp_ge_u32 s6, s30
    dd 0x980c0107    ; 07244: s_cselect_b32 s12, s7, s1
    dd 0x8b017e05    ; 07248: s_and_b32 s1, s5, exec_lo
    dd 0xbfa10236    ; 0724c: s_cbranch_scc0 566
    dd 0xbf04810d    ; 07250: s_cmp_lt_i32 s13, 1
    dd 0xbfa202f1    ; 07254: s_cbranch_scc1 753
    dd 0xbf88ff83    ; 07258: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd72c0001, 0x0202000c    ; 0725c: v_mul_lo_u32 v1, s12, v0
    dd 0x30040082    ; 07264: v_lshlrev_b32_e32 v2, 2, v0
    dd 0xa982022a    ; 07268: s_add_nc_u64 s[2:3], s[42:43], s[2:3]
    dd 0x7e060280    ; 0726c: v_mov_b32_e32 v3, 0
    dd 0x84058a0c    ; 07270: s_lshl_b32 s5, s12, 10
    dd 0x381000ff, 0x00000300    ; 07274: v_or_b32_e32 v8, 0x300, v0
    dd 0xbe860080    ; 0727c: s_mov_b32 s6, 0
    dd 0x381200ff, 0x00000200    ; 07280: v_or_b32_e32 v9, 0x200, v0
    dd 0x5008042e    ; 07288: v_add_nc_u64_e32 v[4:5], s[46:47], v[2:3]
    dd 0x500c0430    ; 0728c: v_add_nc_u64_e32 v[6:7], s[48:49], v[2:3]
    dd 0xd72c000a, 0x0202100c    ; 07290: v_mul_lo_u32 v10, s12, v8
    dd 0xbe870080    ; 07298: s_mov_b32 s7, 0
    dd 0xd72c000b, 0x0202120c    ; 0729c: v_mul_lo_u32 v11, s12, v9
    dd 0x381a00ff, 0x00000100    ; 072a4: v_or_b32_e32 v13, 0x100, v0
    dd 0xa9820802    ; 072ac: s_add_nc_u64 s[2:3], s[2:3], s[8:9]
    dd 0x7e180302    ; 072b0: v_mov_b32_e32 v12, v2
    dd 0x50100402    ; 072b4: v_add_nc_u64_e32 v[8:9], s[2:3], v[2:3]
    dd 0xbf870003    ; 072b8: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd72c000d, 0x02021a0c    ; 072bc: v_mul_lo_u32 v13, s12, v13
    dd 0xbfa0000d    ; 072c4: s_branch 13
    dd 0x8c7e017e    ; 072c8: s_or_b32 exec_lo, exec_lo, s1
    dd 0x500808ff, 0x00001000    ; 072cc: v_add_nc_u64_e32 v[4:5], 0x1000, v[4:5]
    dd 0x500c0cff, 0x00001000    ; 072d4: v_add_nc_u64_e32 v[6:7], 0x1000, v[6:7]
    dd 0x501010ff, 0x00001000    ; 072dc: v_add_nc_u64_e32 v[8:9], 0x1000, v[8:9]
    dd 0xb7870400    ; 072e4: s_addk_co_i32 s7, 0x400
    dd 0x81060506    ; 072e8: s_add_co_i32 s6, s6, s5
    dd 0x4a1818ff, 0x00001000    ; 072ec: v_add_nc_u32_e32 v12, 0x1000, v12
    dd 0xbf040d07    ; 072f4: s_cmp_lt_i32 s7, s13
    dd 0xbfa102c8    ; 072f8: s_cbranch_scc0 712
    dd 0xbf88ff83    ; 072fc: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a340007    ; 07300: v_add_nc_u32_e32 v26, s7, v0
    dd 0xbf8701c1    ; 07304: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_3)
    dd 0xd4440003, 0x0202340d    ; 07308: v_cmp_gt_i32_e64 s3, s13, v26
    dd 0x4a2a34ff, 0x00000100    ; 07310: v_add_nc_u32_e32 v21, 0x100, v26
    dd 0x4a2034ff, 0x00000200    ; 07318: v_add_nc_u32_e32 v16, 0x200, v26
    dd 0x4a1e34ff, 0x00000300    ; 07320: v_add_nc_u32_e32 v15, 0x300, v26
    dd 0xd4440002, 0x02022a0d    ; 07328: v_cmp_gt_i32_e64 s2, s13, v21
    dd 0xbf870193    ; 07330: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd4440001, 0x0202200d    ; 07334: v_cmp_gt_i32_e64 s1, s13, v16
    dd 0x7c881e0d    ; 0733c: v_cmp_gt_i32_e32 vcc_lo, s13, v15
    dd 0xbfc00002    ; 07340: s_wait_loadcnt 0x2
    dd 0xbf8700a3    ; 07344: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd5010002, 0x000a2a80    ; 07348: v_cndmask_b32_e64 v2, 0, v21, s2
    dd 0xbfc00000    ; 07350: s_wait_loadcnt 0x0
    dd 0x3e240482    ; 07354: v_lshlrev_b64_e32 v[18:19], 2, v[2:3]
    dd 0xd5010002, 0x00062080    ; 07358: v_cndmask_b32_e64 v2, 0, v16, s1
    dd 0xbf870191    ; 07360: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x3e2c0482    ; 07364: v_lshlrev_b64_e32 v[22:23], 2, v[2:3]
    dd 0x5038242e    ; 07368: v_add_nc_u64_e32 v[28:29], s[46:47], v[18:19]
    dd 0x503c240a    ; 0736c: v_add_nc_u64_e32 v[30:31], s[10:11], v[18:19]
    dd 0x50402430    ; 07370: v_add_nc_u64_e32 v[32:33], s[48:49], v[18:19]
    dd 0x02041e80    ; 07374: v_cndmask_b32_e32 v2, 0, v15, vcc_lo
    dd 0x50442c2e    ; 07378: v_add_nc_u64_e32 v[34:35], s[46:47], v[22:23]
    dd 0x50482c0a    ; 0737c: v_add_nc_u64_e32 v[36:37], s[10:11], v[22:23]
    dd 0x504c2c30    ; 07380: v_add_nc_u64_e32 v[38:39], s[48:49], v[22:23]
    dd 0xbf870004    ; 07384: s_delay_alu instid0(VALU_DEP_4)
    dd 0x3e500482    ; 07388: v_lshlrev_b64_e32 v[40:41], 2, v[2:3]
    dd 0xbf880f9f    ; 0738c: s_wait_alu depctr_va_vdst(0)
    dd 0xee05007c, 0x00000017, 0x0000001c    ; 07390: global_load_b32 v23, v[28:29], off
    dd 0xee05007c, 0x00000018, 0x0000001e    ; 0739c: global_load_b32 v24, v[30:31], off
    dd 0xee05007c, 0x00000019, 0x00000020    ; 073a8: global_load_b32 v25, v[32:33], off
    dd 0xee05007c, 0x00000013, 0x00000022    ; 073b4: global_load_b32 v19, v[34:35], off
    dd 0xee05007c, 0x00000014, 0x00000024    ; 073c0: global_load_b32 v20, v[36:37], off
    dd 0x5054502e    ; 073cc: v_add_nc_u64_e32 v[42:43], s[46:47], v[40:41]
    dd 0x5058500a    ; 073d0: v_add_nc_u64_e32 v[44:45], s[10:11], v[40:41]
    dd 0x50505030    ; 073d4: v_add_nc_u64_e32 v[40:41], s[48:49], v[40:41]
    dd 0xee05007c, 0x00000016, 0x00000026    ; 073d8: global_load_b32 v22, v[38:39], off
    dd 0xbf882f9f    ; 073e4: s_wait_alu depctr_va_vdst(2)
    dd 0xee05007c, 0x00000002, 0x0000002a    ; 073e8: global_load_b32 v2, v[42:43], off
    dd 0xbf881f9f    ; 073f4: s_wait_alu depctr_va_vdst(1)
    dd 0xee05007c, 0x00000011, 0x0000002c    ; 073f8: global_load_b32 v17, v[44:45], off
    dd 0xbf880f9f    ; 07404: s_wait_alu depctr_va_vdst(0)
    dd 0xee05007c, 0x00000012, 0x00000028    ; 07408: global_load_b32 v18, v[40:41], off
    dd 0xbfc50000    ; 07414: s_wait_xcnt 0x0
    dd 0xbe882003    ; 07418: s_and_saveexec_b32 s8, s3
    dd 0xbfa50043    ; 0741c: s_cbranch_execz 67
    dd 0xee05007c, 0x0000001b, 0x00000004    ; 07420: global_load_b32 v27, v[4:5], off
    dd 0xbf88ff9b    ; 0742c: s_wait_alu depctr_vm_vsrc(6)
    dd 0xee05007c, 0x0000001d, 0x00000006    ; 07430: global_load_b32 v29, v[6:7], off
    dd 0xee05007c, 0x0000001e, 0x00000008    ; 0743c: global_load_b32 v30, v[8:9], off
    dd 0x4a380206    ; 07448: v_add_nc_u32_e32 v28, s6, v1
    dd 0xbfc00002    ; 0744c: s_wait_loadcnt 0x2
    dd 0xbf870091    ; 07450: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf551095, 0x001c0081, 0x1f001b1c    ; 07454: v_dual_lshrrev_b32 v28, 21, v28 :: v_dual_lshlrev_b32 v31, 1, v27
    dd 0xd60b0020, 0x047dff1c, 0x00000300    ; 07460: v_mad_u32_u24 v32, v28, 0x300, v31
    dd 0xbf880f9f    ; 0746c: s_wait_alu depctr_va_vdst(0)
    dd 0xd8f0c000, 0x1c00001f    ; 07470: ds_load_u16 v28, v31 offset:49152
    dd 0xbf88ff83    ; 07478: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd8f0c600, 0x1f00001f    ; 0747c: ds_load_u16 v31, v31 offset:50688
    dd 0xd8f00000, 0x20000020    ; 07484: ds_load_u16 v32, v32
    dd 0xbfc00001    ; 0748c: s_wait_loadcnt 0x1
    dd 0xd8347020, 0x00001d0c    ; 07490: ds_store_b32 v12, v29 offset:28704
    dd 0xbfc80001    ; 07498: s_wait_loadcnt_dscnt 0x1
    dd 0xbf88ff83    ; 0749c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a3a411e    ; 074a0: v_add_nc_u32_e32 v29, v30, v32
    dd 0xbf870091    ; 074a4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf552084, 0x001d008f, 0x21401d1e    ; 074a8: v_dual_lshrrev_b32 v30, 4, v29 :: v_dual_bitop2_b32 v33, 15, v29 bitop3:0x40
    dd 0x4a3e3f1e    ; 074b4: v_add_nc_u32_e32 v31, v30, v31
    dd 0xbf870112    ; 074b8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd44a0003, 0x02024280    ; 074bc: v_cmp_eq_u32_e64 s3, 0, v33
    dd 0x30403e85    ; 074c4: v_lshlrev_b32_e32 v32, 5, v31
    dd 0xbf870001    ; 074c8: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd6560021, 0x04810321    ; 074cc: v_lshl_or_b32 v33, v33, 1, v32
    dd 0xbf880f9f    ; 074d4: s_wait_alu depctr_va_vdst(0)
    dd 0xd87c3000, 0x00001a21    ; 074d8: ds_store_b16 v33, v26 offset:12288
    dd 0x8b7e037e    ; 074e0: s_and_b32 exec_lo, exec_lo, s3
    dd 0xbfa50011    ; 074e4: s_cbranch_execz 17
    dd 0xbf88ff83    ; 074e8: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd635001a, 0x0481ff1f, 0xffffffe4    ; 074ec: v_mad_u32 v26, v31, 0xffffffe4, v32
    dd 0x7e38d71c    ; 074f8: v_cvt_u32_u16_e32 v28, v28.l
    dd 0xbf870091    ; 074fc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf45408c, 0x001e011c, 0x1c001d1e    ; 07500: v_dual_lshlrev_b32 v30, 12, v30 :: v_dual_sub_nc_u32 v28, v28, v29
    dd 0x26383890    ; 0750c: v_min_u32_e32 v28, 16, v28
    dd 0xbf870091    ; 07510: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x30383898    ; 07514: v_lshlrev_b32_e32 v28, 24, v28
    dd 0xd658001b, 0x046e391e    ; 07518: v_or3_b32 v27, v30, v28, v27
    dd 0xbf880f9f    ; 07520: s_wait_alu depctr_va_vdst(0)
    dd 0xd8346900, 0x00001b1a    ; 07524: ds_store_b32 v26, v27 offset:26880
    dd 0x8c7e087e    ; 0752c: s_or_b32 exec_lo, exec_lo, s8
    dd 0xbe832002    ; 07530: s_and_saveexec_b32 s3, s2
    dd 0xbfa5003b    ; 07534: s_cbranch_execz 59
    dd 0xbfc00008    ; 07538: s_wait_loadcnt 0x8
    dd 0xbf88ff83    ; 0753c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf411006, 0x000d0081, 0x1b00171a    ; 07540: v_dual_add_nc_u32 v26, s6, v13 :: v_dual_lshlrev_b32 v27, 1, v23
    dd 0xbf870001    ; 0754c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x32383495    ; 07550: v_lshrrev_b32_e32 v28, 21, v26
    dd 0xbf880f9f    ; 07554: s_wait_alu depctr_va_vdst(0)
    dd 0xd8f0c000, 0x1a00001b    ; 07558: ds_load_u16 v26, v27 offset:49152
    dd 0xd8f0c600, 0x1d00001b    ; 07560: ds_load_u16 v29, v27 offset:50688
    dd 0xbf88ff83    ; 07568: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd60b001b, 0x046dff1c, 0x00000300    ; 0756c: v_mad_u32_u24 v27, v28, 0x300, v27
    dd 0xbf880f9f    ; 07578: s_wait_alu depctr_va_vdst(0)
    dd 0xd8f00000, 0x1b00001b    ; 0757c: ds_load_u16 v27, v27
    dd 0xbfc00006    ; 07584: s_wait_loadcnt 0x6
    dd 0xd8347420, 0x0000190c    ; 07588: ds_store_b32 v12, v25 offset:29728
    dd 0xbfc60001    ; 07590: s_wait_dscnt 0x1
    dd 0x4a303718    ; 07594: v_add_nc_u32_e32 v24, v24, v27
    dd 0xbf88ff83    ; 07598: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870091    ; 0759c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf552084, 0x0018008f, 0x1e401819    ; 075a0: v_dual_lshrrev_b32 v25, 4, v24 :: v_dual_bitop2_b32 v30, 15, v24 bitop3:0x40
    dd 0x4a363b19    ; 075ac: v_add_nc_u32_e32 v27, v25, v29
    dd 0xbf870112    ; 075b0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd44a0002, 0x02023c80    ; 075b4: v_cmp_eq_u32_e64 s2, 0, v30
    dd 0x30383685    ; 075bc: v_lshlrev_b32_e32 v28, 5, v27
    dd 0xbf870001    ; 075c0: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd656001d, 0x0471031e    ; 075c4: v_lshl_or_b32 v29, v30, 1, v28
    dd 0xbf880f9f    ; 075cc: s_wait_alu depctr_va_vdst(0)
    dd 0xd87c3000, 0x0000151d    ; 075d0: ds_store_b16 v29, v21 offset:12288
    dd 0x8b7e027e    ; 075d8: s_and_b32 exec_lo, exec_lo, s2
    dd 0xbfa50011    ; 075dc: s_cbranch_execz 17
    dd 0xbf88ff83    ; 075e0: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd6350015, 0x0471ff1b, 0xffffffe4    ; 075e4: v_mad_u32 v21, v27, 0xffffffe4, v28
    dd 0x7e34d71a    ; 075f0: v_cvt_u32_u16_e32 v26, v26.l
    dd 0xbf870091    ; 075f4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf45408c, 0x0019011a, 0x18001819    ; 075f8: v_dual_lshlrev_b32 v25, 12, v25 :: v_dual_sub_nc_u32 v24, v26, v24
    dd 0x26303090    ; 07604: v_min_u32_e32 v24, 16, v24
    dd 0xbf870091    ; 07608: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x30303098    ; 0760c: v_lshlrev_b32_e32 v24, 24, v24
    dd 0xd6580017, 0x045e3119    ; 07610: v_or3_b32 v23, v25, v24, v23
    dd 0xbf880f9f    ; 07618: s_wait_alu depctr_va_vdst(0)
    dd 0xd8346900, 0x00001715    ; 0761c: ds_store_b32 v21, v23 offset:26880
    dd 0x8c7e037e    ; 07624: s_or_b32 exec_lo, exec_lo, s3
    dd 0xbe822001    ; 07628: s_and_saveexec_b32 s2, s1
    dd 0xbfa5003b    ; 0762c: s_cbranch_execz 59
    dd 0xbf88ff83    ; 07630: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a2a1606    ; 07634: v_add_nc_u32_e32 v21, s6, v11
    dd 0xbfc00005    ; 07638: s_wait_loadcnt 0x5
    dd 0xbf870001    ; 0763c: s_delay_alu instid0(VALU_DEP_1)
    dd 0xcf455081, 0x00130095, 0x18001517    ; 07640: v_dual_lshlrev_b32 v23, 1, v19 :: v_dual_lshrrev_b32 v24, 21, v21
    dd 0xbf880f9f    ; 0764c: s_wait_alu depctr_va_vdst(0)
    dd 0xd8f0c000, 0x15000017    ; 07650: ds_load_u16 v21, v23 offset:49152
    dd 0xd8f0c600, 0x19000017    ; 07658: ds_load_u16 v25, v23 offset:50688
    dd 0xbf88ff83    ; 07660: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd60b0017, 0x045dff18, 0x00000300    ; 07664: v_mad_u32_u24 v23, v24, 0x300, v23
    dd 0xbf880f9f    ; 07670: s_wait_alu depctr_va_vdst(0)
    dd 0xd8f00000, 0x17000017    ; 07674: ds_load_u16 v23, v23
    dd 0xbfc00003    ; 0767c: s_wait_loadcnt 0x3
    dd 0xd8347820, 0x0000160c    ; 07680: ds_store_b32 v12, v22 offset:30752
    dd 0xbfc60001    ; 07688: s_wait_dscnt 0x1
    dd 0x4a282f14    ; 0768c: v_add_nc_u32_e32 v20, v20, v23
    dd 0xbf88ff83    ; 07690: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870091    ; 07694: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf552084, 0x0014008f, 0x1a401416    ; 07698: v_dual_lshrrev_b32 v22, 4, v20 :: v_dual_bitop2_b32 v26, 15, v20 bitop3:0x40
    dd 0x4a2e3316    ; 076a4: v_add_nc_u32_e32 v23, v22, v25
    dd 0xbf870112    ; 076a8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd44a0001, 0x02023480    ; 076ac: v_cmp_eq_u32_e64 s1, 0, v26
    dd 0x30302e85    ; 076b4: v_lshlrev_b32_e32 v24, 5, v23
    dd 0xbf870001    ; 076b8: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd6560019, 0x0461031a    ; 076bc: v_lshl_or_b32 v25, v26, 1, v24
    dd 0xbf880f9f    ; 076c4: s_wait_alu depctr_va_vdst(0)
    dd 0xd87c3000, 0x00001019    ; 076c8: ds_store_b16 v25, v16 offset:12288
    dd 0x8b7e017e    ; 076d0: s_and_b32 exec_lo, exec_lo, s1
    dd 0xbfa50011    ; 076d4: s_cbranch_execz 17
    dd 0xbf88ff83    ; 076d8: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd6350010, 0x0461ff17, 0xffffffe4    ; 076dc: v_mad_u32 v16, v23, 0xffffffe4, v24
    dd 0x7e2ad715    ; 076e8: v_cvt_u32_u16_e32 v21, v21.l
    dd 0xbf870091    ; 076ec: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf45408c, 0x00160115, 0x14001416    ; 076f0: v_dual_lshlrev_b32 v22, 12, v22 :: v_dual_sub_nc_u32 v20, v21, v20
    dd 0x26282890    ; 076fc: v_min_u32_e32 v20, 16, v20
    dd 0xbf870091    ; 07700: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x30282898    ; 07704: v_lshlrev_b32_e32 v20, 24, v20
    dd 0xd6580013, 0x044e2916    ; 07708: v_or3_b32 v19, v22, v20, v19
    dd 0xbf880f9f    ; 07710: s_wait_alu depctr_va_vdst(0)
    dd 0xd8346900, 0x00001310    ; 07714: ds_store_b32 v16, v19 offset:26880
    dd 0x8c7e027e    ; 0771c: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbe81206a    ; 07720: s_and_saveexec_b32 s1, vcc_lo
    dd 0xbfa5fee8    ; 07724: s_cbranch_execz 65256
    dd 0xbf88ff83    ; 07728: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a201406    ; 0772c: v_add_nc_u32_e32 v16, s6, v10
    dd 0xbfc00002    ; 07730: s_wait_loadcnt 0x2
    dd 0xbf870001    ; 07734: s_delay_alu instid0(VALU_DEP_1)
    dd 0xcf455081, 0x00020095, 0x14001013    ; 07738: v_dual_lshlrev_b32 v19, 1, v2 :: v_dual_lshrrev_b32 v20, 21, v16
    dd 0xbf880f9f    ; 07744: s_wait_alu depctr_va_vdst(0)
    dd 0xd8f0c000, 0x10000013    ; 07748: ds_load_u16 v16, v19 offset:49152
    dd 0xd8f0c600, 0x15000013    ; 07750: ds_load_u16 v21, v19 offset:50688
    dd 0xbf88ff83    ; 07758: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd60b0013, 0x044dff14, 0x00000300    ; 0775c: v_mad_u32_u24 v19, v20, 0x300, v19
    dd 0xbf880f9f    ; 07768: s_wait_alu depctr_va_vdst(0)
    dd 0xd8f00000, 0x13000013    ; 0776c: ds_load_u16 v19, v19
    dd 0xbfc00000    ; 07774: s_wait_loadcnt 0x0
    dd 0xd8347c20, 0x0000120c    ; 07778: ds_store_b32 v12, v18 offset:31776
    dd 0xbfc60001    ; 07780: s_wait_dscnt 0x1
    dd 0x4a222711    ; 07784: v_add_nc_u32_e32 v17, v17, v19
    dd 0xbf88ff83    ; 07788: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870091    ; 0778c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf552084, 0x0011008f, 0x16401112    ; 07790: v_dual_lshrrev_b32 v18, 4, v17 :: v_dual_bitop2_b32 v22, 15, v17 bitop3:0x40
    dd 0x4a262b12    ; 0779c: v_add_nc_u32_e32 v19, v18, v21
    dd 0xbf870112    ; 077a0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x7c942c80    ; 077a4: v_cmp_eq_u32_e32 vcc_lo, 0, v22
    dd 0x30282685    ; 077a8: v_lshlrev_b32_e32 v20, 5, v19
    dd 0xbf870001    ; 077ac: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd6560015, 0x04510316    ; 077b0: v_lshl_or_b32 v21, v22, 1, v20
    dd 0xbf880f9f    ; 077b8: s_wait_alu depctr_va_vdst(0)
    dd 0xd87c3000, 0x00000f15    ; 077bc: ds_store_b16 v21, v15 offset:12288
    dd 0x8b7e6a7e    ; 077c4: s_and_b32 exec_lo, exec_lo, vcc_lo
    dd 0xbfa5febf    ; 077c8: s_cbranch_execz 65215
    dd 0xbf88ff83    ; 077cc: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd635000f, 0x0451ff13, 0xffffffe4    ; 077d0: v_mad_u32 v15, v19, 0xffffffe4, v20
    dd 0x7e20d710    ; 077dc: v_cvt_u32_u16_e32 v16, v16.l
    dd 0xbf870091    ; 077e0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf45408c, 0x00120110, 0x10001112    ; 077e4: v_dual_lshlrev_b32 v18, 12, v18 :: v_dual_sub_nc_u32 v16, v16, v17
    dd 0x26202090    ; 077f0: v_min_u32_e32 v16, 16, v16
    dd 0xbf870091    ; 077f4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x30202098    ; 077f8: v_lshlrev_b32_e32 v16, 24, v16
    dd 0xd6580002, 0x040a2112    ; 077fc: v_or3_b32 v2, v18, v16, v2
    dd 0xbf880f9f    ; 07804: s_wait_alu depctr_va_vdst(0)
    dd 0xd8346900, 0x0000020f    ; 07808: ds_store_b32 v15, v2 offset:26880
    dd 0xbfa0fead    ; 07810: s_branch 65197
    dd 0x8f000301    ; 07814: s_nor_b32 s0, s1, s3
    dd 0xbf870009    ; 07818: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe812000    ; 0781c: s_and_saveexec_b32 s1, s0
    dd 0xbfa501ea    ; 07820: s_cbranch_execz 490
    dd 0xd6350010, 0x04003c38    ; 07824: v_mad_u32 v16, s56, s30, v0
    dd 0x8100ff1e, 0x0001ffff    ; 0782c: s_add_co_i32 s0, s30, 0x1ffff
    dd 0xbe81651e    ; 07834: s_cvt_f32_u32 s1, s30
    dd 0x81821e80    ; 07838: s_sub_co_i32 s2, 0, s30
    dd 0xca220080, 0x03000082    ; 0783c: v_dual_mov_b32 v3, 0 :: v_dual_lshlrev_b32 v0, 2, v0
    dd 0xbf8700a9    ; 07844: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd6840001, 0x02010001    ; 07848: v_s_rcp_f32 s1, s1
    dd 0xbf88ff83    ; 07850: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a0200ff, 0x0000a800    ; 07854: v_add_nc_u32_e32 v1, 0xa800, v0
    dd 0xbf880f9f    ; 0785c: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d8ab00, 0x02000000    ; 07860: ds_load_b32 v2, v0 offset:43776
    dd 0xa201ff01, 0x4f7ffffe    ; 07868: s_mul_f32 s1, s1, 0x4f7ffffe
    dd 0xd8dc6000, 0x0c000001    ; 07870: ds_load_2addr_b32 v[12:13], v1 offset1:96
    dd 0xbe816701    ; 07878: s_cvt_u32_f32 s1, s1
    dd 0xbf87049b    ; 0787c: s_delay_alu instid0(SALU_CYCLE_3) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x96020102    ; 07880: s_mul_i32 s2, s2, s1
    dd 0x96820201    ; 07884: s_mul_hi_u32 s2, s1, s2
    dd 0xbf870499    ; 07888: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x81010201    ; 0788c: s_add_co_i32 s1, s1, s2
    dd 0x96810100    ; 07890: s_mul_hi_u32 s1, s0, s1
    dd 0xbf8704b9    ; 07894: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0x96021e01    ; 07898: s_mul_i32 s2, s1, s30
    dd 0x81038101    ; 0789c: s_add_co_i32 s3, s1, 1
    dd 0x81800200    ; 078a0: s_sub_co_i32 s0, s0, s2
    dd 0x81821e00    ; 078a4: s_sub_co_i32 s2, s0, s30
    dd 0xbfc60000    ; 078a8: s_wait_dscnt 0x0
    dd 0x30001881    ; 078ac: v_lshlrev_b32_e32 v0, 1, v12
    dd 0xbf091e00    ; 078b0: s_cmp_ge_u32 s0, s30
    dd 0x98010103    ; 078b4: s_cselect_b32 s1, s3, s1
    dd 0x98000002    ; 078b8: s_cselect_b32 s0, s2, s0
    dd 0xbf880f83    ; 078bc: s_wait_alu depctr_va_vdst(0) depctr_vm_vsrc(0)
    dd 0xd8f00000, 0x01000000    ; 078c0: ds_load_u16 v1, v0
    dd 0xd8f0c600, 0x05000000    ; 078c8: ds_load_u16 v5, v0 offset:50688
    dd 0x81028101    ; 078d0: s_add_co_i32 s2, s1, 1
    dd 0xbf091e00    ; 078d4: s_cmp_ge_u32 s0, s30
    dd 0x98000102    ; 078d8: s_cselect_b32 s0, s2, s1
    dd 0xbf8700a9    ; 078dc: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd72c0004, 0x02022000    ; 078e0: v_mul_lo_u32 v4, s0, v16
    dd 0xbfc60001    ; 078e8: s_wait_dscnt 0x1
    dd 0xcf550091, 0x00040102, 0x01000104    ; 078ec: v_dual_lshrrev_b32 v4, 17, v4 :: v_dual_add_nc_u32 v1, v2, v1
    dd 0xbf8700a1    ; 078f8: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xcf552084, 0x0001008f, 0x11400102    ; 078fc: v_dual_lshrrev_b32 v2, 4, v1 :: v_dual_bitop2_b32 v17, 15, v1 bitop3:0x40
    dd 0xbfc60000    ; 07908: s_wait_dscnt 0x0
    dd 0x4a040b02    ; 0790c: v_add_nc_u32_e32 v2, v2, v5
    dd 0xbf870001    ; 07910: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd6fa000e, 0x00c9ff02, 0x000000d0    ; 07914: v_mad_nc_u64_u32 v[14:15], v2, 0xd0, s[50:51]
    dd 0xbe84007e    ; 07920: s_mov_b32 s4, exec_lo
    dd 0x7d942280    ; 07924: v_cmpx_eq_u32_e32 0, v17
    dd 0xbfa5006d    ; 07928: s_cbranch_execz 109
    dd 0xbf882f9f    ; 0792c: s_wait_alu depctr_va_vdst(2)
    dd 0xd8f0c000, 0x05000000    ; 07930: ds_load_u16 v5, v0 offset:49152
    dd 0xbfc60000    ; 07938: s_wait_dscnt 0x0
    dd 0xcf21410c, 0x00000105, 0x08000100    ; 0793c: v_dual_mov_b32 v0, v12 :: v_dual_sub_nc_u32 v8, v5, v1
    dd 0xbf870001    ; 07948: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7c981090    ; 0794c: v_cmp_gt_u32_e32 vcc_lo, 16, v8
    dd 0x26021090    ; 07950: v_min_u32_e32 v1, 16, v8
    dd 0xbf880f9f    ; 07954: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x00000000, 0x0000000e    ; 07958: global_store_b128 v[14:15], v[0:3], off
    dd 0xbfc50000    ; 07964: s_wait_xcnt 0x0
    dd 0x8b7e6a7e    ; 07968: s_and_b32 exec_lo, exec_lo, vcc_lo
    dd 0xbfa5005c    ; 0796c: s_cbranch_execz 92
    dd 0xbf88ff83    ; 07970: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a000283    ; 07974: v_add_nc_u32_e32 v0, 3, v1
    dd 0xbf8700a1    ; 07978: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x3612009c    ; 0797c: v_and_b32_e32 v9, 28, v0
    dd 0xbe80007e    ; 07980: s_mov_b32 s0, exec_lo
    dd 0x7d980309    ; 07984: v_cmpx_gt_u32_e32 v9, v1
    dd 0xbfa50022    ; 07988: s_cbranch_execz 34
    dd 0x4c0a0309    ; 0798c: v_sub_nc_u32_e32 v5, v9, v1
    dd 0x7c981090    ; 07990: v_cmp_gt_u32_e32 vcc_lo, 16, v8
    dd 0x7e020280    ; 07994: v_mov_b32_e32 v1, 0
    dd 0xbe810080    ; 07998: s_mov_b32 s1, 0
    dd 0x02001090    ; 0799c: v_cndmask_b32_e32 v0, 16, v8, vcc_lo
    dd 0xbf870091    ; 079a0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x30000082    ; 079a4: v_lshlrev_b32_e32 v0, 2, v0
    dd 0xd6fa0006, 0x0401ff02, 0x000000d0    ; 079a8: v_mad_nc_u64_u32 v[6:7], v2, 0xd0, v[0:1]
    dd 0xbf870091    ; 079b4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x500c0c32    ; 079b8: v_add_nc_u64_e32 v[6:7], s[50:51], v[6:7]
    dd 0x500c0cff, 0x00000050    ; 079bc: v_add_nc_u64_e32 v[6:7], 0x50, v[6:7]
    dd 0xbf880f9f    ; 079c4: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850002    ; 079c8: s_clause 0x2
    dd 0xee06807c, 0x02000000, 0xffffc006    ; 079cc: global_store_b32 v[6:7], v4, off offset:-64
    dd 0xee06807c, 0x00800000, 0x00000006    ; 079d8: global_store_b32 v[6:7], v1, off
    dd 0xee06807c, 0x00800000, 0x00004006    ; 079e4: global_store_b32 v[6:7], v1, off offset:64
    dd 0xbfc50000    ; 079f0: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 079f4: s_wait_alu depctr_vm_vsrc(0)
    dd 0x500c0c84    ; 079f8: v_add_nc_u64_e32 v[6:7], 4, v[6:7]
    dd 0x4a0a0ac1    ; 079fc: v_add_nc_u32_e32 v5, -1, v5
    dd 0xbf8704a1    ; 07a00: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x7c940a80    ; 07a04: v_cmp_eq_u32_e32 vcc_lo, 0, v5
    dd 0x8c01016a    ; 07a08: s_or_b32 s1, vcc_lo, s1
    dd 0x917e017e    ; 07a0c: s_and_not1_b32 exec_lo, exec_lo, s1
    dd 0xbfa6ffec    ; 07a10: s_cbranch_execnz 65516
    dd 0x8c7e007e    ; 07a14: s_or_b32 exec_lo, exec_lo, s0
    dd 0x7c981290    ; 07a18: v_cmp_gt_u32_e32 vcc_lo, 16, v9
    dd 0x8b7e6a7e    ; 07a1c: s_and_b32 exec_lo, exec_lo, vcc_lo
    dd 0xbfa5002f    ; 07a20: s_cbranch_execz 47
    dd 0xca200104, 0x050c12c4    ; 07a24: v_dual_mov_b32 v5, v4 :: v_dual_add_nc_u32 v12, -4, v9
    dd 0x7e0c0304    ; 07a2c: v_mov_b32_e32 v6, v4
    dd 0x7c981090    ; 07a30: v_cmp_gt_u32_e32 vcc_lo, 16, v8
    dd 0xcf208104, 0x00000080, 0x01000007    ; 07a34: v_dual_mov_b32 v7, v4 :: v_dual_mov_b32 v1, 0
    dd 0xbe800080    ; 07a40: s_mov_b32 s0, 0
    dd 0xbf8704c9    ; 07a44: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_3) | instid1(SALU_CYCLE_1)
    dd 0xbe810000    ; 07a48: s_mov_b32 s1, s0
    dd 0x02001090    ; 07a4c: v_cndmask_b32_e32 v0, 16, v8, vcc_lo
    dd 0xbe820000    ; 07a50: s_mov_b32 s2, s0
    dd 0xbe830000    ; 07a54: s_mov_b32 s3, s0
    dd 0x7e143a02    ; 07a58: v_mov_b64_e32 v[10:11], s[2:3]
    dd 0x7e103a00    ; 07a5c: v_mov_b64_e32 v[8:9], s[0:1]
    dd 0xd6460000, 0x02310500    ; 07a60: v_lshl_add_u32 v0, v0, 2, 12
    dd 0xbf870091    ; 07a68: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x360000ff, 0x000000f0    ; 07a6c: v_and_b32_e32 v0, 0xf0, v0
    dd 0xd6fa0000, 0x0401ff02, 0x000000d0    ; 07a74: v_mad_nc_u64_u32 v[0:1], v2, 0xd0, v[0:1]
    dd 0xbf870091    ; 07a80: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x50000032    ; 07a84: v_add_nc_u64_e32 v[0:1], s[50:51], v[0:1]
    dd 0x500000ff, 0x00000050    ; 07a88: v_add_nc_u64_e32 v[0:1], 0x50, v[0:1]
    dd 0xbf880f9f    ; 07a90: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850002    ; 07a94: s_clause 0x2
    dd 0xee07407c, 0x02000000, 0xffffc000    ; 07a98: global_store_b128 v[0:1], v[4:7], off offset:-64
    dd 0xee07407c, 0x04000000, 0x00000000    ; 07aa4: global_store_b128 v[0:1], v[8:11], off
    dd 0xee07407c, 0x04000000, 0x00004000    ; 07ab0: global_store_b128 v[0:1], v[8:11], off offset:64
    dd 0xbfc50000    ; 07abc: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 07ac0: s_wait_alu depctr_vm_vsrc(0)
    dd 0x50000090    ; 07ac4: v_add_nc_u64_e32 v[0:1], 16, v[0:1]
    dd 0x4a181884    ; 07ac8: v_add_nc_u32_e32 v12, 4, v12
    dd 0xbf8704a1    ; 07acc: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x7c92188b    ; 07ad0: v_cmp_lt_u32_e32 vcc_lo, 11, v12
    dd 0x8c00006a    ; 07ad4: s_or_b32 s0, vcc_lo, s0
    dd 0x917e007e    ; 07ad8: s_and_not1_b32 exec_lo, exec_lo, s0
    dd 0xbfa6ffec    ; 07adc: s_cbranch_execnz 65516
    dd 0x8c7e047e    ; 07ae0: s_or_b32 exec_lo, exec_lo, s4
    dd 0xbf88ff83    ; 07ae4: s_wait_alu depctr_vm_vsrc(0)
    dd 0x30042282    ; 07ae8: v_lshlrev_b32_e32 v2, 2, v17
    dd 0xbf870001    ; 07aec: s_delay_alu instid0(VALU_DEP_1)
    dd 0x5000050e    ; 07af0: v_add_nc_u64_e32 v[0:1], v[14:15], v[2:3]
    dd 0xbf880f9f    ; 07af4: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850002    ; 07af8: s_clause 0x2
    dd 0xee06807c, 0x02000000, 0x00001000    ; 07afc: global_store_b32 v[0:1], v4, off offset:16
    dd 0xee06807c, 0x06800000, 0x00005000    ; 07b08: global_store_b32 v[0:1], v13, off offset:80
    dd 0xee06807c, 0x08000000, 0x00009000    ; 07b14: global_store_b32 v[0:1], v16, off offset:144
    dd 0xbfb60003    ; 07b20: s_sendmsg sendmsg(MSG_DEALLOC_VGPRS)
    dd 0xbfb00000    ; 07b24: s_endpgm
    dd 0xbe81007e    ; 07b28: s_mov_b32 s1, exec_lo
    dd 0x7d88000d    ; 07b2c: v_cmpx_gt_i32_e32 s13, v0
    dd 0xbfa5011b    ; 07b30: s_cbranch_execz 283
    dd 0xa982ff32, 0x00000050    ; 07b34: s_add_nc_u64 s[2:3], s[50:51], 0x50
    dd 0xbe840080    ; 07b3c: s_mov_b32 s4, 0
    dd 0x7e0a0280    ; 07b40: v_mov_b32_e32 v5, 0
    dd 0xbe880080    ; 07b44: s_mov_b32 s8, 0
    dd 0xbfa0001a    ; 07b48: s_branch 26
    dd 0x8c7e097e    ; 07b4c: s_or_b32 exec_lo, exec_lo, s9
    dd 0xbf88ff83    ; 07b50: s_wait_alu depctr_vm_vsrc(0)
    dd 0x30080282    ; 07b54: v_lshlrev_b32_e32 v4, 2, v1
    dd 0xbf870001    ; 07b58: s_delay_alu instid0(VALU_DEP_1)
    dd 0x5004090e    ; 07b5c: v_add_nc_u64_e32 v[2:3], v[14:15], v[4:5]
    dd 0xbf880f9f    ; 07b60: s_wait_alu depctr_va_vdst(0)
    dd 0xee06807c, 0x03000000, 0x00001002    ; 07b64: global_store_b32 v[2:3], v6, off offset:16
    dd 0xbfc00000    ; 07b70: s_wait_loadcnt 0x0
    dd 0xbf850001    ; 07b74: s_clause 0x1
    dd 0xee06807c, 0x08000000, 0x00005002    ; 07b78: global_store_b32 v[2:3], v16, off offset:80
    dd 0xee06807c, 0x00000000, 0x00009002    ; 07b84: global_store_b32 v[2:3], v0, off offset:144
    dd 0xbfc50000    ; 07b90: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 07b94: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a0000ff, 0x00000100    ; 07b98: v_add_nc_u32_e32 v0, 0x100, v0
    dd 0xbf8704a1    ; 07ba0: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x7c86000d    ; 07ba4: v_cmp_le_i32_e32 vcc_lo, s13, v0
    dd 0x8c08086a    ; 07ba8: s_or_b32 s8, vcc_lo, s8
    dd 0x917e087e    ; 07bac: s_and_not1_b32 exec_lo, exec_lo, s8
    dd 0xbfa500fb    ; 07bb0: s_cbranch_execz 251
    dd 0xd72c0004, 0x02001900    ; 07bb4: v_mul_lo_u32 v4, v0, s12
    dd 0xbf88ff83    ; 07bbc: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e020305    ; 07bc0: v_mov_b32_e32 v1, v5
    dd 0xbf870191    ; 07bc4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x3e040082    ; 07bc8: v_lshlrev_b64_e32 v[2:3], 2, v[0:1]
    dd 0xcf555091, 0x00040095, 0x01000406    ; 07bcc: v_dual_lshrrev_b32 v6, 17, v4 :: v_dual_lshrrev_b32 v1, 21, v4
    dd 0xbf870002    ; 07bd8: s_delay_alu instid0(VALU_DEP_2)
    dd 0x5010042e    ; 07bdc: v_add_nc_u64_e32 v[8:9], s[46:47], v[2:3]
    dd 0x5014040a    ; 07be0: v_add_nc_u64_e32 v[10:11], s[10:11], v[2:3]
    dd 0x50180430    ; 07be4: v_add_nc_u64_e32 v[12:13], s[48:49], v[2:3]
    dd 0xbf880f9f    ; 07be8: s_wait_alu depctr_va_vdst(0)
    dd 0xee05007c, 0x00000002, 0x00000008    ; 07bec: global_load_b32 v2, v[8:9], off
    dd 0xee05007c, 0x00000004, 0x0000000a    ; 07bf8: global_load_b32 v4, v[10:11], off
    dd 0xee05007c, 0x00000010, 0x0000000c    ; 07c04: global_load_b32 v16, v[12:13], off
    dd 0xbfc00002    ; 07c10: s_wait_loadcnt 0x2
    dd 0x30060481    ; 07c14: v_lshlrev_b32_e32 v3, 1, v2
    dd 0xbf870001    ; 07c18: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd60b0001, 0x040dff01, 0x00000300    ; 07c1c: v_mad_u32_u24 v1, v1, 0x300, v3
    dd 0xbf881f9f    ; 07c28: s_wait_alu depctr_va_vdst(1)
    dd 0xd8f0c600, 0x0e000003    ; 07c2c: ds_load_u16 v14, v3 offset:50688
    dd 0xbf880f9f    ; 07c34: s_wait_alu depctr_va_vdst(0)
    dd 0xd8f00000, 0x01000001    ; 07c38: ds_load_u16 v1, v1
    dd 0xbfc80100    ; 07c40: s_wait_loadcnt_dscnt 0x100
    dd 0x4a0e0304    ; 07c44: v_add_nc_u32_e32 v7, v4, v1
    dd 0xbf88ff83    ; 07c48: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870091    ; 07c4c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf552084, 0x0007008f, 0x01400704    ; 07c50: v_dual_lshrrev_b32 v4, 4, v7 :: v_dual_bitop2_b32 v1, 15, v7 bitop3:0x40
    dd 0x4a081d04    ; 07c5c: v_add_nc_u32_e32 v4, v4, v14
    dd 0xbf870001    ; 07c60: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd6fa000e, 0x00c9ff04, 0x000000d0    ; 07c64: v_mad_nc_u64_u32 v[14:15], v4, 0xd0, s[50:51]
    dd 0xbe89007e    ; 07c70: s_mov_b32 s9, exec_lo
    dd 0xbfc50000    ; 07c74: s_wait_xcnt 0x0
    dd 0x7d940280    ; 07c78: v_cmpx_eq_u32_e32 0, v1
    dd 0xbfa5ffb3    ; 07c7c: s_cbranch_execz 65459
    dd 0xd8f0c000, 0x03000003    ; 07c80: ds_load_u16 v3, v3 offset:49152
    dd 0xbfc60000    ; 07c88: s_wait_dscnt 0x0
    dd 0x4c140f03    ; 07c8c: v_sub_nc_u32_e32 v10, v3, v7
    dd 0xbf870001    ; 07c90: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7c981490    ; 07c94: v_cmp_gt_u32_e32 vcc_lo, 16, v10
    dd 0xbf88ff83    ; 07c98: s_wait_alu depctr_vm_vsrc(0)
    dd 0x26061490    ; 07c9c: v_min_u32_e32 v3, 16, v10
    dd 0xbf880f9f    ; 07ca0: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x01000000, 0x0000000e    ; 07ca4: global_store_b128 v[14:15], v[2:5], off
    dd 0xbfc50000    ; 07cb0: s_wait_xcnt 0x0
    dd 0x8b7e6a7e    ; 07cb4: s_and_b32 exec_lo, exec_lo, vcc_lo
    dd 0xbfa5ffa4    ; 07cb8: s_cbranch_execz 65444
    dd 0xbf88ff83    ; 07cbc: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a040683    ; 07cc0: v_add_nc_u32_e32 v2, 3, v3
    dd 0xbf8700a1    ; 07cc4: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x3616049c    ; 07cc8: v_and_b32_e32 v11, 28, v2
    dd 0xbe85007e    ; 07ccc: s_mov_b32 s5, exec_lo
    dd 0x7d98070b    ; 07cd0: v_cmpx_gt_u32_e32 v11, v3
    dd 0xbfa50020    ; 07cd4: s_cbranch_execz 32
    dd 0x4c0e070b    ; 07cd8: v_sub_nc_u32_e32 v7, v11, v3
    dd 0x7c981490    ; 07cdc: v_cmp_gt_u32_e32 vcc_lo, 16, v10
    dd 0xbe860080    ; 07ce0: s_mov_b32 s6, 0
    dd 0xca120105, 0x03021490    ; 07ce4: v_dual_mov_b32 v3, v5 :: v_dual_cndmask_b32 v2, 16, v10
    dd 0xbf870091    ; 07cec: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x30040482    ; 07cf0: v_lshlrev_b32_e32 v2, 2, v2
    dd 0xd6fa0002, 0x0409ff04, 0x000000d0    ; 07cf4: v_mad_nc_u64_u32 v[2:3], v4, 0xd0, v[2:3]
    dd 0xbf870001    ; 07d00: s_delay_alu instid0(VALU_DEP_1)
    dd 0x50040402    ; 07d04: v_add_nc_u64_e32 v[2:3], s[2:3], v[2:3]
    dd 0xbf880f9f    ; 07d08: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850002    ; 07d0c: s_clause 0x2
    dd 0xee06807c, 0x03000000, 0xffffc002    ; 07d10: global_store_b32 v[2:3], v6, off offset:-64
    dd 0xee06807c, 0x02800000, 0x00000002    ; 07d1c: global_store_b32 v[2:3], v5, off
    dd 0xee06807c, 0x02800000, 0x00004002    ; 07d28: global_store_b32 v[2:3], v5, off offset:64
    dd 0xbfc50000    ; 07d34: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 07d38: s_wait_alu depctr_vm_vsrc(0)
    dd 0x50040484    ; 07d3c: v_add_nc_u64_e32 v[2:3], 4, v[2:3]
    dd 0x4a0e0ec1    ; 07d40: v_add_nc_u32_e32 v7, -1, v7
    dd 0xbf8704a1    ; 07d44: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x7c940e80    ; 07d48: v_cmp_eq_u32_e32 vcc_lo, 0, v7
    dd 0x8c06066a    ; 07d4c: s_or_b32 s6, vcc_lo, s6
    dd 0x917e067e    ; 07d50: s_and_not1_b32 exec_lo, exec_lo, s6
    dd 0xbfa6ffec    ; 07d54: s_cbranch_execnz 65516
    dd 0x8c7e057e    ; 07d58: s_or_b32 exec_lo, exec_lo, s5
    dd 0x7c981690    ; 07d5c: v_cmp_gt_u32_e32 vcc_lo, 16, v11
    dd 0x8b7e6a7e    ; 07d60: s_and_b32 exec_lo, exec_lo, vcc_lo
    dd 0xbfa5ff79    ; 07d64: s_cbranch_execz 65401
    dd 0xca100106, 0x07080106    ; 07d68: v_dual_mov_b32 v7, v6 :: v_dual_mov_b32 v8, v6
    dd 0xcf210106, 0x000000c4, 0x11000b09    ; 07d70: v_dual_mov_b32 v9, v6 :: v_dual_add_nc_u32 v17, -4, v11
    dd 0x7e060305    ; 07d7c: v_mov_b32_e32 v3, v5
    dd 0x7c981490    ; 07d80: v_cmp_gt_u32_e32 vcc_lo, 16, v10
    dd 0xbe850004    ; 07d84: s_mov_b32 s5, s4
    dd 0xbe860004    ; 07d88: s_mov_b32 s6, s4
    dd 0xbe870004    ; 07d8c: s_mov_b32 s7, s4
    dd 0xbe8e0080    ; 07d90: s_mov_b32 s14, 0
    dd 0x02041490    ; 07d94: v_cndmask_b32_e32 v2, 16, v10, vcc_lo
    dd 0x7e183a06    ; 07d98: v_mov_b64_e32 v[12:13], s[6:7]
    dd 0x7e143a04    ; 07d9c: v_mov_b64_e32 v[10:11], s[4:5]
    dd 0xbf870093    ; 07da0: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6460002, 0x02310502    ; 07da4: v_lshl_add_u32 v2, v2, 2, 12
    dd 0x360404ff, 0x000000f0    ; 07dac: v_and_b32_e32 v2, 0xf0, v2
    dd 0xbf870091    ; 07db4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6fa0002, 0x0409ff04, 0x000000d0    ; 07db8: v_mad_nc_u64_u32 v[2:3], v4, 0xd0, v[2:3]
    dd 0x50040402    ; 07dc4: v_add_nc_u64_e32 v[2:3], s[2:3], v[2:3]
    dd 0xbf880f9f    ; 07dc8: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850002    ; 07dcc: s_clause 0x2
    dd 0xee07407c, 0x03000000, 0xffffc002    ; 07dd0: global_store_b128 v[2:3], v[6:9], off offset:-64
    dd 0xee07407c, 0x05000000, 0x00000002    ; 07ddc: global_store_b128 v[2:3], v[10:13], off
    dd 0xee07407c, 0x05000000, 0x00004002    ; 07de8: global_store_b128 v[2:3], v[10:13], off offset:64
    dd 0xbfc50000    ; 07df4: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 07df8: s_wait_alu depctr_vm_vsrc(0)
    dd 0x50040490    ; 07dfc: v_add_nc_u64_e32 v[2:3], 16, v[2:3]
    dd 0x4a222284    ; 07e00: v_add_nc_u32_e32 v17, 4, v17
    dd 0xbf8704a1    ; 07e04: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x7c92228b    ; 07e08: v_cmp_lt_u32_e32 vcc_lo, 11, v17
    dd 0x8c0e0e6a    ; 07e0c: s_or_b32 s14, vcc_lo, s14
    dd 0x917e0e7e    ; 07e10: s_and_not1_b32 exec_lo, exec_lo, s14
    dd 0xbfa6ffec    ; 07e14: s_cbranch_execnz 65516
    dd 0xbfa0ff4c    ; 07e18: s_branch 65356
    dd 0xbfc80000    ; 07e1c: s_wait_loadcnt_dscnt 0x0
    dd 0xbe804ec1    ; 07e20: s_barrier_signal -1
    dd 0x7e000204    ; 07e24: v_mov_b32_e32 v0, s4
    dd 0xbf94ffff    ; 07e28: s_barrier_wait 0xffff
    dd 0xbf880f9f    ; 07e2c: s_wait_alu depctr_va_vdst(0)
    dd 0xd8f0c2fe, 0x01000000    ; 07e30: ds_load_u16 v1, v0 offset:49918
    dd 0xbf88ff83    ; 07e38: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd8f0c5fe, 0x00000000    ; 07e3c: ds_load_u16 v0, v0 offset:50686
    dd 0xbfc60000    ; 07e44: s_wait_dscnt 0x0
    dd 0x4a080101    ; 07e48: v_add_nc_u32_e32 v4, v1, v0
    dd 0xbe82007e    ; 07e4c: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 07e50: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d92090e    ; 07e54: v_cmpx_lt_u32_e32 v14, v4
    dd 0xbfa50053    ; 07e58: s_cbranch_execz 83
    dd 0x7c947080    ; 07e5c: v_cmp_eq_u32_e32 vcc_lo, 0, v56
    dd 0xbf88ff83    ; 07e60: s_wait_alu depctr_vm_vsrc(0)
    dd 0xca220080, 0x0f007082    ; 07e64: v_dual_mov_b32 v15, 0 :: v_dual_lshlrev_b32 v0, 2, v56
    dd 0xbe830080    ; 07e6c: s_mov_b32 s3, 0
    dd 0xbf870001    ; 07e70: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7e02030f    ; 07e74: v_mov_b32_e32 v1, v15
    dd 0xbfa0001b    ; 07e78: s_branch 27
    dd 0x8c7e017e    ; 07e7c: s_or_b32 exec_lo, exec_lo, s1
    dd 0xbfc60000    ; 07e80: s_wait_dscnt 0x0
    dd 0xd72c0007, 0x0202100c    ; 07e84: v_mul_lo_u32 v7, s12, v8
    dd 0xbf88ff83    ; 07e8c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870002    ; 07e90: s_delay_alu instid0(VALU_DEP_2)
    dd 0x50040102    ; 07e94: v_add_nc_u64_e32 v[2:3], v[2:3], v[0:1]
    dd 0x4a1c1c90    ; 07e98: v_add_nc_u32_e32 v14, 16, v14
    dd 0xbf881f9f    ; 07e9c: s_wait_alu depctr_va_vdst(1)
    dd 0xbf850001    ; 07ea0: s_clause 0x1
    dd 0xee06807c, 0x03000000, 0x00005002    ; 07ea4: global_store_b32 v[2:3], v6, off offset:80
    dd 0xee06807c, 0x02800000, 0x00009002    ; 07eb0: global_store_b32 v[2:3], v5, off offset:144
    dd 0xd44e0001, 0x0202090e    ; 07ebc: v_cmp_ge_u32_e64 s1, v14, v4
    dd 0x320e0e91    ; 07ec4: v_lshrrev_b32_e32 v7, 17, v7
    dd 0x8c030301    ; 07ec8: s_or_b32 s3, s1, s3
    dd 0xbf880f9f    ; 07ecc: s_wait_alu depctr_va_vdst(0)
    dd 0xee06807c, 0x03800000, 0x00001002    ; 07ed0: global_store_b32 v[2:3], v7, off offset:16
    dd 0xbfc50000    ; 07edc: s_wait_xcnt 0x0
    dd 0x917e037e    ; 07ee0: s_and_not1_b32 exec_lo, exec_lo, s3
    dd 0xbfa50030    ; 07ee4: s_cbranch_execz 48
    dd 0xbf88ff83    ; 07ee8: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd72c0002, 0x0201390e    ; 07eec: v_mul_lo_u32 v2, v14, 28
    dd 0xca220080, 0x06021c82    ; 07ef4: v_dual_mov_b32 v6, 0 :: v_dual_lshlrev_b32 v3, 2, v14
    dd 0x7e0a0280    ; 07efc: v_mov_b32_e32 v5, 0
    dd 0xbf881f9f    ; 07f00: s_wait_alu depctr_va_vdst(1)
    dd 0xd8d86900, 0x07000003    ; 07f04: ds_load_b32 v7, v3 offset:26880
    dd 0xbfc60000    ; 07f0c: s_wait_dscnt 0x0
    dd 0x321a0e98    ; 07f10: v_lshrrev_b32_e32 v13, 24, v7
    dd 0xbf870091    ; 07f14: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd4490001, 0x02021b38    ; 07f18: v_cmp_lt_u32_e64 s1, v56, v13
    dd 0xd5010008, 0x00067080    ; 07f20: v_cndmask_b32_e64 v8, 0, v56, s1
    dd 0xbf870091    ; 07f28: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x30101081    ; 07f2c: v_lshlrev_b32_e32 v8, 1, v8
    dd 0xd6550002, 0x04220503    ; 07f30: v_add3_u32 v2, v3, v2, v8
    dd 0xbf880f9f    ; 07f38: s_wait_alu depctr_va_vdst(0)
    dd 0xd8f03000, 0x08000002    ; 07f3c: ds_load_u16 v8, v2 offset:12288
    dd 0xbe842001    ; 07f44: s_and_saveexec_b32 s4, s1
    dd 0xbfa50007    ; 07f48: s_cbranch_execz 7
    dd 0xbfc60000    ; 07f4c: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 07f50: s_wait_alu depctr_vm_vsrc(0)
    dd 0xca220108, 0x05021082    ; 07f54: v_dual_mov_b32 v5, v8 :: v_dual_lshlrev_b32 v2, 2, v8
    dd 0xbf880f9f    ; 07f5c: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d87020, 0x06000002    ; 07f60: ds_load_b32 v6, v2 offset:28704
    dd 0x8c7e047e    ; 07f68: s_or_b32 exec_lo, exec_lo, s4
    dd 0xbf88ff83    ; 07f6c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd6fa0002, 0x00c9ff0e, 0x000000d0    ; 07f70: v_mad_nc_u64_u32 v[2:3], v14, 0xd0, s[50:51]
    dd 0xbe81206a    ; 07f7c: s_and_saveexec_b32 s1, vcc_lo
    dd 0xbfa5ffbe    ; 07f80: s_cbranch_execz 65470
    dd 0x36180eff, 0x00000fff    ; 07f84: v_and_b32_e32 v12, 0xfff, v7
    dd 0xbf880f9f    ; 07f8c: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x06000000, 0x00000002    ; 07f90: global_store_b128 v[2:3], v[12:15], off
    dd 0xbfa0ffb7    ; 07f9c: s_branch 65463
    dd 0x8c7e017e    ; 07fa0: s_or_b32 exec_lo, exec_lo, s1
    dd 0xbfa00001    ; 07fa4: s_branch 1
    dd 0x8c7e027e    ; 07fa8: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbe812000    ; 07fac: s_and_saveexec_b32 s1, s0
    dd 0xbfa50006    ; 07fb0: s_cbranch_execz 6
    dd 0xbf88ff83    ; 07fb4: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e000280    ; 07fb8: v_mov_b32_e32 v0, 0
    dd 0xbf880f9f    ; 07fbc: s_wait_alu depctr_va_vdst(0)
    dd 0xee06802c, 0x00080000, 0x00000000    ; 07fc0: global_store_b32 v0, v0, s[44:45] scope:SCOPE_DEV
    dd 0xbfb60003    ; 07fcc: s_sendmsg sendmsg(MSG_DEALLOC_VGPRS)
    dd 0xbfb00000    ; 07fd0: s_endpgm
