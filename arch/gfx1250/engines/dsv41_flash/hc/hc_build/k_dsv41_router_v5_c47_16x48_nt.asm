; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT
;
; BF16 target router (E = 384), 16x48 tile, TDM weight loads. Arguments of k_dsv41_router_v3.
; LDS 278544 B, kernarg 96 B, code 36808 B.
bits 64

    db 0x10, 0x40, 0x04, 0x00, 0x00, 0x00, 0x00, 0x00, 0x60, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00
    db 0x00, 0x01, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00
    db 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0xf0, 0x0f, 0x00, 0x00
    db 0x15, 0x00, 0x0f, 0xc0, 0x84, 0x00, 0x00, 0x00, 0x08, 0x04, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00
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
    dd 0xf4102f00, 0xf8000058    ; 0005c: s_load_b64 s[60:61], s[0:1], 0x58 nv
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
    dd 0xbfa523b3    ; 000f0: s_cbranch_execz 9139
    dd 0xca100080, 0x000000c1    ; 000f4: v_dual_mov_b32 v0, 0 :: v_dual_mov_b32 v1, -1
    dd 0xbf880f9f    ; 000fc: s_wait_alu depctr_va_vdst(0)
    dd 0xee068022, 0x00800000, 0x00000000    ; 00100: global_store_b32 v0, v1, s[34:35]
    dd 0xbfb60003    ; 0010c: s_sendmsg sendmsg(MSG_DEALLOC_VGPRS)
    dd 0xbfb00000    ; 00110: s_endpgm
    dd 0x8103a01d    ; 00114: s_add_co_i32 s3, s29, 32
    dd 0x81048f1c    ; 00118: s_add_co_i32 s4, s28, 15
    dd 0x8b058f72    ; 0011c: s_and_b32 s5, ttmp6, 15
    dd 0x9306ff72, 0x0004000c    ; 00120: s_bfe_u32 s6, ttmp6, 0x4000c
    dd 0xbec10080    ; 00128: s_mov_b32 s65, 0
    dd 0x8b03ff03, 0x0000ffff    ; 0012c: s_and_b32 s3, s3, 0xffff
    dd 0x85218404    ; 00134: s_lshr_b32 s33, s4, 4
    dd 0x81068106    ; 00138: s_add_co_i32 s6, s6, 1
    dd 0x9603ff03, 0x0000aaab    ; 0013c: s_mul_i32 s3, s3, 0xaaab
    dd 0x96040675    ; 00144: s_mul_i32 s4, ttmp9, s6
    dd 0x85439503    ; 00148: s_lshr_b32 s67, s3, 21
    dd 0x81050405    ; 0014c: s_add_co_i32 s5, s5, s4
    dd 0xbf068002    ; 00150: s_cmp_eq_u32 s2, 0
    dd 0x96424321    ; 00154: s_mul_i32 s66, s33, s67
    dd 0x98020575    ; 00158: s_cselect_b32 s2, ttmp9, s5
    dd 0xbf870009    ; 0015c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbf034202    ; 00160: s_cmp_ge_i32 s2, s66
    dd 0xbfa22396    ; 00164: s_cbranch_scc1 9110
    dd 0x86039f02    ; 00168: s_ashr_i32 s3, s2, 31
    dd 0xbe861502    ; 0016c: s_abs_i32 s6, s2
    dd 0xbe846543    ; 00170: s_cvt_f32_u32 s4, s67
    dd 0x818e4380    ; 00174: s_sub_co_i32 s14, 0, s67
    dd 0xbe940081    ; 00178: s_mov_b32 s20, 1
    dd 0xbe880090    ; 0017c: s_mov_b32 s8, 16
    dd 0xd6840007, 0x02010004    ; 00180: v_s_rcp_f32 s7, s4
    dd 0xbe9000b0    ; 00188: s_mov_b32 s16, 48
    dd 0xbe8a00ff, 0x00010000    ; 0018c: s_mov_b32 s10, 0x10000
    dd 0xb0092800    ; 00194: s_movk_i32 s9, 0x2800
    dd 0xbe8500ff, 0x01000000    ; 00198: s_mov_b32 s5, 0x1000000
    dd 0xbe8400ff, 0x07500000    ; 001a0: s_mov_b32 s4, 0x7500000
    dd 0xf4108900, 0xf8000000    ; 001a8: s_load_b512 s[36:51], s[0:1], 0x0 nv
    dd 0xbe8b0041    ; 001b0: s_mov_b32 s11, s65
    dd 0xbfc50000    ; 001b4: s_wait_xcnt 0x0
    dd 0xa201ff07, 0x4f7ffffe    ; 001b8: s_mul_f32 s1, s7, 0x4f7ffffe
    dd 0xbe930041    ; 001c0: s_mov_b32 s19, s65
    dd 0xbe870005    ; 001c4: s_mov_b32 s7, s5
    dd 0xbe800014    ; 001c8: s_mov_b32 s0, s20
    dd 0xbe816701    ; 001cc: s_cvt_u32_f32 s1, s1
    dd 0xbe8c0004    ; 001d0: s_mov_b32 s12, s4
    dd 0xbe8d0005    ; 001d4: s_mov_b32 s13, s5
    dd 0xbe8f0005    ; 001d8: s_mov_b32 s15, s5
    dd 0x960e010e    ; 001dc: s_mul_i32 s14, s14, s1
    dd 0xbe910009    ; 001e0: s_mov_b32 s17, s9
    dd 0x968e0e01    ; 001e4: s_mul_hi_u32 s14, s1, s14
    dd 0xbe92000a    ; 001e8: s_mov_b32 s18, s10
    dd 0x81010e01    ; 001ec: s_add_co_i32 s1, s1, s14
    dd 0xbe980014    ; 001f0: s_mov_b32 s24, s20
    dd 0x96810106    ; 001f4: s_mul_hi_u32 s1, s6, s1
    dd 0xbeb40014    ; 001f8: s_mov_b32 s52, s20
    dd 0x960e4301    ; 001fc: s_mul_i32 s14, s1, s67
    dd 0x81158101    ; 00200: s_add_co_i32 s21, s1, 1
    dd 0x81860e06    ; 00204: s_sub_co_i32 s6, s6, s14
    dd 0x7e1c0500    ; 00208: v_readfirstlane_b32 s14, v0
    dd 0x81964306    ; 0020c: s_sub_co_i32 s22, s6, s67
    dd 0xbf094306    ; 00210: s_cmp_ge_u32 s6, s67
    dd 0x36020090    ; 00214: v_and_b32_e32 v1, 16, v0
    dd 0x98010115    ; 00218: s_cselect_b32 s1, s21, s1
    dd 0x98060616    ; 0021c: s_cselect_b32 s6, s22, s6
    dd 0x81158101    ; 00220: s_add_co_i32 s21, s1, 1
    dd 0xbf094306    ; 00224: s_cmp_ge_u32 s6, s67
    dd 0x366c008f    ; 00228: v_and_b32_e32 v54, 15, v0
    dd 0x98010115    ; 0022c: s_cselect_b32 s1, s21, s1
    dd 0x8540850e    ; 00230: s_lshr_b32 s64, s14, 5
    dd 0x8d010301    ; 00234: s_xor_b32 s1, s1, s3
    dd 0x9615ff40, 0x00002200    ; 00238: s_mul_i32 s21, s64, 0x2200
    dd 0x9606ff40, 0x00006600    ; 00240: s_mul_i32 s6, s64, 0x6600
    dd 0xaa96ff40, 0x00000500    ; 00248: s_mul_u64 s[22:23], s[64:65], 0x500
    dd 0x81ba0301    ; 00250: s_sub_co_i32 s58, s1, s3
    dd 0x8101ff06, 0x00011000    ; 00254: s_add_co_i32 s1, s6, 0x11000
    dd 0x8119ff15, 0x00001100    ; 0025c: s_add_co_i32 s25, s21, 0x1100
    dd 0x8135ff06, 0x00014300    ; 00264: s_add_co_i32 s53, s6, 0x14300
    dd 0x9603433a    ; 0026c: s_mul_i32 s3, s58, s67
    dd 0x8438843a    ; 00270: s_lshl_b32 s56, s58, 4
    dd 0x81820302    ; 00274: s_sub_co_i32 s2, s2, s3
    dd 0x8183381c    ; 00278: s_sub_co_i32 s3, s28, s56
    dd 0x86399f38    ; 0027c: s_ashr_i32 s57, s56, 31
    dd 0x89419003    ; 00280: s_min_i32 s65, s3, 16
    dd 0x963eb002    ; 00284: s_mul_i32 s62, s2, 48
    dd 0xaa82ff38, 0x00002800    ; 00288: s_mul_u64 s[2:3], s[56:57], 0x2800
    dd 0x818e3e1d    ; 00290: s_sub_co_i32 s14, s29, s62
    dd 0x863f9f3e    ; 00294: s_ashr_i32 s63, s62, 31
    dd 0x84069041    ; 00298: s_lshl_b32 s6, s65, 16
    dd 0x890eb00e    ; 0029c: s_min_i32 s14, s14, 48
    dd 0xaa9aff3e, 0x00002800    ; 002a0: s_mul_u64 s[26:27], s[62:63], 0x2800
    dd 0xbfc70000    ; 002a8: s_wait_kmcnt 0x0
    dd 0xa9820224    ; 002ac: s_add_nc_u64 s[2:3], s[36:37], s[2:3]
    dd 0x840e900e    ; 002b0: s_lshl_b32 s14, s14, 16
    dd 0xa9a41602    ; 002b4: s_add_nc_u64 s[36:37], s[2:3], s[22:23]
    dd 0x16046cff, 0x00000110    ; 002b8: v_mul_u32_u24_e32 v2, 0x110, v54
    dd 0xa9821a26    ; 002c0: s_add_nc_u64 s[2:3], s[38:39], s[26:27]
    dd 0x8b36ff25, 0x01ffffff    ; 002c4: s_and_b32 s54, s37, 0x1ffffff
    dd 0xa99aff24, 0x00000100    ; 002cc: s_add_nc_u64 s[26:27], s[36:37], 0x100
    dd 0xa9a61602    ; 002d4: s_add_nc_u64 s[38:39], s[2:3], s[22:23]
    dd 0x8c17ff36, 0x80000000    ; 002d8: s_or_b32 s23, s54, 0x80000000
    dd 0x8b03ff1b, 0x01ffffff    ; 002e0: s_and_b32 s3, s27, 0x1ffffff
    dd 0xbe960024    ; 002e8: s_mov_b32 s22, s36
    dd 0x8b3bff27, 0x01ffffff    ; 002ec: s_and_b32 s59, s39, 0x1ffffff
    dd 0xd0710001, 0x7c000000, 0x7c7c0414    ; 002f4: tensor_load_to_lds s[20:23], s[4:11]
    dd 0x7e000000    ; 00300: v_nop
    dd 0xbe820026    ; 00304: s_mov_b32 s2, s38
    dd 0x8c1bff03, 0x80000000    ; 00308: s_or_b32 s27, s3, 0x80000000
    dd 0xa9b6ff26, 0x00000100    ; 00310: s_add_nc_u64 s[54:55], s[38:39], 0x100
    dd 0x30020281    ; 00318: v_lshlrev_b32_e32 v1, 1, v1
    dd 0x8c03ff3b, 0x80000000    ; 0031c: s_or_b32 s3, s59, 0x80000000
    dd 0x8b16ff37, 0x01ffffff    ; 00324: s_and_b32 s22, s55, 0x1ffffff
    dd 0xbfcb000a    ; 0032c: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c100000, 0x7c7c0c00    ; 00330: tensor_load_to_lds s[0:3], s[12:19] th:TH_LOAD_NT
    dd 0x7e000000    ; 0033c: v_nop
    dd 0xbfcb000a    ; 00340: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x7c7c0418    ; 00344: tensor_load_to_lds s[24:27], s[4:11]
    dd 0x7e000000    ; 00350: v_nop
    dd 0xd6550032, 0x04060415    ; 00354: v_add3_u32 v50, s21, v2, v1
    dd 0xd6550001, 0x04060401    ; 0035c: v_add3_u32 v1, s1, v2, v1
    dd 0x8c37ff16, 0x80000000    ; 00364: s_or_b32 s55, s22, 0x80000000
    dd 0xbfcb000a    ; 0036c: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c100000, 0x7c7c0c34    ; 00370: tensor_load_to_lds s[52:55], s[12:19] th:TH_LOAD_NT
    dd 0x7e000000    ; 0037c: v_nop
    dd 0xbfcb0002    ; 00380: s_wait_tensorcnt 0x2
    dd 0xbf880f9f    ; 00384: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc0010, 0x06000001    ; 00388: ds_load_b128 v[6:9], v1 offset:16
    dd 0xdbfc0000, 0x0a000032    ; 00390: ds_load_b128 v[10:13], v50
    dd 0xdbfc0010, 0x0e000032    ; 00398: ds_load_b128 v[14:17], v50 offset:16
    dd 0xdbfc0000, 0x02000001    ; 003a0: ds_load_b128 v[2:5], v1
    dd 0xdbfc1100, 0x12000001    ; 003a8: ds_load_b128 v[18:21], v1 offset:4352
    dd 0xdbfc1110, 0x16000001    ; 003b0: ds_load_b128 v[22:25], v1 offset:4368
    dd 0xdbfc2200, 0x1a000001    ; 003b8: ds_load_b128 v[26:29], v1 offset:8704
    dd 0xdbfc2210, 0x1e000001    ; 003c0: ds_load_b128 v[30:33], v1 offset:8720
    dd 0xdbfc0040, 0x22000001    ; 003c8: ds_load_b128 v[34:37], v1 offset:64
    dd 0xdbfc0050, 0x26000001    ; 003d0: ds_load_b128 v[38:41], v1 offset:80
    dd 0xdbfc0040, 0x2a000032    ; 003d8: ds_load_b128 v[42:45], v50 offset:64
    dd 0xdbfc0050, 0x2e000032    ; 003e0: ds_load_b128 v[46:49], v50 offset:80
    dd 0xdbfc1150, 0x3c000001    ; 003e8: ds_load_b128 v[60:63], v1 offset:4432
    dd 0xdbfc1140, 0x38000001    ; 003f0: ds_load_b128 v[56:59], v1 offset:4416
    dd 0xdbfc2250, 0x44000001    ; 003f8: ds_load_b128 v[68:71], v1 offset:8784
    dd 0xdbfc2240, 0x40000001    ; 00400: ds_load_b128 v[64:67], v1 offset:8768
    dd 0xdbfc0090, 0x4c000032    ; 00408: ds_load_b128 v[76:79], v50 offset:144
    dd 0xdbfc0080, 0x48000032    ; 00410: ds_load_b128 v[72:75], v50 offset:128
    dd 0xdbfc0090, 0x54000001    ; 00418: ds_load_b128 v[84:87], v1 offset:144
    dd 0xbfc6000f    ; 00420: s_wait_dscnt 0xf
    dd 0xcc620058, 0x1a021502    ; 00424: v_wmma_f32_16x16x32_bf16 v[88:95], v[2:9], v[10:17], 0
    dd 0xdbfc0080, 0x50000001    ; 0042c: ds_load_b128 v[80:83], v1 offset:128
    dd 0xbf880f9f    ; 00434: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc1190, 0x06000001    ; 00438: ds_load_b128 v[6:9], v1 offset:4496
    dd 0xdbfc1180, 0x02000001    ; 00440: ds_load_b128 v[2:5], v1 offset:4480
    dd 0xdbfc2290, 0x64000001    ; 00448: ds_load_b128 v[100:103], v1 offset:8848
    dd 0xdbfc2280, 0x60000001    ; 00450: ds_load_b128 v[96:99], v1 offset:8832
    dd 0xdbfc00d0, 0x6c000032    ; 00458: ds_load_b128 v[108:111], v50 offset:208
    dd 0xdbfc00c0, 0x68000032    ; 00460: ds_load_b128 v[104:107], v50 offset:192
    dd 0xbfc60014    ; 00468: s_wait_dscnt 0x14
    dd 0xcc620070, 0x1a021512    ; 0046c: v_wmma_f32_16x16x32_bf16 v[112:119], v[18:25], v[10:17], 0
    dd 0xdbfc00d0, 0x7c000001    ; 00474: ds_load_b128 v[124:127], v1 offset:208
    dd 0xdbfc00c0, 0x78000001    ; 0047c: ds_load_b128 v[120:123], v1 offset:192
    dd 0xbf880f9f    ; 00484: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc11d0, 0x16000001    ; 00488: ds_load_b128 v[22:25], v1 offset:4560
    dd 0xdbfc11c0, 0x12000001    ; 00490: ds_load_b128 v[18:21], v1 offset:4544
    dd 0xdbfc22d0, 0x84000001    ; 00498: ds_load_b128 v[132:135], v1 offset:8912
    dd 0xdbfc22c0, 0x80000001    ; 004a0: ds_load_b128 v[128:131], v1 offset:8896
    dd 0xbfc60018    ; 004a8: s_wait_dscnt 0x18
    dd 0xcc620088, 0x1a02151a    ; 004ac: v_wmma_f32_16x16x32_bf16 v[136:143], v[26:33], v[10:17], 0
    dd 0xbfc60014    ; 004b4: s_wait_dscnt 0x14
    dd 0xcc620058, 0x1d625522    ; 004b8: v_wmma_f32_16x16x32_bf16 v[88:95], v[34:41], v[42:49], v[88:95]
    dd 0xbfc60012    ; 004c0: s_wait_dscnt 0x12
    dd 0xcc620070, 0x1dc25538    ; 004c4: v_wmma_f32_16x16x32_bf16 v[112:119], v[56:63], v[42:49], v[112:119]
    dd 0xbfc60010    ; 004cc: s_wait_dscnt 0x10
    dd 0xbf8703a7    ; 004d0: s_delay_alu instid0(TRANS32_DEP_3) | instskip(SKIP_1) | instid1(TRANS32_DEP_3)
    dd 0xcc620088, 0x1e225540    ; 004d4: v_wmma_f32_16x16x32_bf16 v[136:143], v[64:71], v[42:49], v[136:143]
    dd 0xbfc6000c    ; 004dc: s_wait_dscnt 0xc
    dd 0xcc620058, 0x1d629150    ; 004e0: v_wmma_f32_16x16x32_bf16 v[88:95], v[80:87], v[72:79], v[88:95]
    dd 0xbfc6000a    ; 004e8: s_wait_dscnt 0xa
    dd 0xbf8703a7    ; 004ec: s_delay_alu instid0(TRANS32_DEP_3) | instskip(SKIP_1) | instid1(TRANS32_DEP_3)
    dd 0xcc620070, 0x1dc29102    ; 004f0: v_wmma_f32_16x16x32_bf16 v[112:119], v[2:9], v[72:79], v[112:119]
    dd 0xbfc60008    ; 004f8: s_wait_dscnt 0x8
    dd 0xcc620088, 0x1e229160    ; 004fc: v_wmma_f32_16x16x32_bf16 v[136:143], v[96:103], v[72:79], v[136:143]
    dd 0xbfc60004    ; 00504: s_wait_dscnt 0x4
    dd 0xbf8703a7    ; 00508: s_delay_alu instid0(TRANS32_DEP_3) | instskip(SKIP_1) | instid1(TRANS32_DEP_3)
    dd 0xcc620058, 0x1d62d178    ; 0050c: v_wmma_f32_16x16x32_bf16 v[88:95], v[120:127], v[104:111], v[88:95]
    dd 0xbfc60002    ; 00514: s_wait_dscnt 0x2
    dd 0xcc620070, 0x1dc2d112    ; 00518: v_wmma_f32_16x16x32_bf16 v[112:119], v[18:25], v[104:111], v[112:119]
    dd 0xbfc60000    ; 00520: s_wait_dscnt 0x0
    dd 0xbf870007    ; 00524: s_delay_alu instid0(TRANS32_DEP_3)
    dd 0xcc620088, 0x1e22d180    ; 00528: v_wmma_f32_16x16x32_bf16 v[136:143], v[128:135], v[104:111], v[136:143]
    dd 0xbfc60000    ; 00530: s_wait_dscnt 0x0
    dd 0xa996ff24, 0x00000200    ; 00534: s_add_nc_u64 s[22:23], s[36:37], 0x200
    dd 0xa982ff26, 0x00000200    ; 0053c: s_add_nc_u64 s[2:3], s[38:39], 0x200
    dd 0x8b17ff17, 0x01ffffff    ; 00544: s_and_b32 s23, s23, 0x1ffffff
    dd 0x8b03ff03, 0x01ffffff    ; 0054c: s_and_b32 s3, s3, 0x1ffffff
    dd 0xbe97129f    ; 00554: s_bitset1_b32 s23, 31
    dd 0xbe83129f    ; 00558: s_bitset1_b32 s3, 31
    dd 0xd0710001, 0x7c000000, 0x7c7c0414    ; 0055c: tensor_load_to_lds s[20:23], s[4:11]
    dd 0x7e000000    ; 00568: v_nop
    dd 0xbfcb000a    ; 0056c: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c100000, 0x7c7c0c00    ; 00570: tensor_load_to_lds s[0:3], s[12:19] th:TH_LOAD_NT
    dd 0x7e000000    ; 0057c: v_nop
    dd 0xbfcb0002    ; 00580: s_wait_tensorcnt 0x2
    dd 0xbf884f9f    ; 00584: s_wait_alu depctr_va_vdst(4)
    dd 0xdbfc3310, 0x06000001    ; 00588: ds_load_b128 v[6:9], v1 offset:13072
    dd 0xdbfc1100, 0x0a000032    ; 00590: ds_load_b128 v[10:13], v50 offset:4352
    dd 0xdbfc1110, 0x0e000032    ; 00598: ds_load_b128 v[14:17], v50 offset:4368
    dd 0xdbfc3300, 0x02000001    ; 005a0: ds_load_b128 v[2:5], v1 offset:13056
    dd 0xbf881f9f    ; 005a8: s_wait_alu depctr_va_vdst(1)
    dd 0xdbfc4400, 0x12000001    ; 005ac: ds_load_b128 v[18:21], v1 offset:17408
    dd 0xdbfc4410, 0x16000001    ; 005b4: ds_load_b128 v[22:25], v1 offset:17424
    dd 0xdbfc5500, 0x1a000001    ; 005bc: ds_load_b128 v[26:29], v1 offset:21760
    dd 0xdbfc5510, 0x1e000001    ; 005c4: ds_load_b128 v[30:33], v1 offset:21776
    dd 0xdbfc3340, 0x22000001    ; 005cc: ds_load_b128 v[34:37], v1 offset:13120
    dd 0xdbfc3350, 0x26000001    ; 005d4: ds_load_b128 v[38:41], v1 offset:13136
    dd 0xdbfc1140, 0x2a000032    ; 005dc: ds_load_b128 v[42:45], v50 offset:4416
    dd 0xdbfc1150, 0x2e000032    ; 005e4: ds_load_b128 v[46:49], v50 offset:4432
    dd 0xdbfc4450, 0x3c000001    ; 005ec: ds_load_b128 v[60:63], v1 offset:17488
    dd 0xdbfc4440, 0x38000001    ; 005f4: ds_load_b128 v[56:59], v1 offset:17472
    dd 0xdbfc5550, 0x44000001    ; 005fc: ds_load_b128 v[68:71], v1 offset:21840
    dd 0xdbfc5540, 0x40000001    ; 00604: ds_load_b128 v[64:67], v1 offset:21824
    dd 0xdbfc1190, 0x4c000032    ; 0060c: ds_load_b128 v[76:79], v50 offset:4496
    dd 0xdbfc1180, 0x48000032    ; 00614: ds_load_b128 v[72:75], v50 offset:4480
    dd 0xdbfc3390, 0x54000001    ; 0061c: ds_load_b128 v[84:87], v1 offset:13200
    dd 0xbfc6000f    ; 00624: s_wait_dscnt 0xf
    dd 0xcc620058, 0x1d621502    ; 00628: v_wmma_f32_16x16x32_bf16 v[88:95], v[2:9], v[10:17], v[88:95]
    dd 0xdbfc3380, 0x50000001    ; 00630: ds_load_b128 v[80:83], v1 offset:13184
    dd 0xbf880f9f    ; 00638: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc4490, 0x06000001    ; 0063c: ds_load_b128 v[6:9], v1 offset:17552
    dd 0xdbfc4480, 0x02000001    ; 00644: ds_load_b128 v[2:5], v1 offset:17536
    dd 0xdbfc5590, 0x64000001    ; 0064c: ds_load_b128 v[100:103], v1 offset:21904
    dd 0xdbfc5580, 0x60000001    ; 00654: ds_load_b128 v[96:99], v1 offset:21888
    dd 0xdbfc11d0, 0x6c000032    ; 0065c: ds_load_b128 v[108:111], v50 offset:4560
    dd 0xdbfc11c0, 0x68000032    ; 00664: ds_load_b128 v[104:107], v50 offset:4544
    dd 0xbfc60014    ; 0066c: s_wait_dscnt 0x14
    dd 0xcc620070, 0x1dc21512    ; 00670: v_wmma_f32_16x16x32_bf16 v[112:119], v[18:25], v[10:17], v[112:119]
    dd 0xbf880f9f    ; 00678: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc33d0, 0x16000001    ; 0067c: ds_load_b128 v[22:25], v1 offset:13264
    dd 0xdbfc33c0, 0x12000001    ; 00684: ds_load_b128 v[18:21], v1 offset:13248
    dd 0xdbfc44d0, 0x7c000001    ; 0068c: ds_load_b128 v[124:127], v1 offset:17616
    dd 0xdbfc44c0, 0x78000001    ; 00694: ds_load_b128 v[120:123], v1 offset:17600
    dd 0xdbfc55d0, 0x84000001    ; 0069c: ds_load_b128 v[132:135], v1 offset:21968
    dd 0xdbfc55c0, 0x80000001    ; 006a4: ds_load_b128 v[128:131], v1 offset:21952
    dd 0xbfc60018    ; 006ac: s_wait_dscnt 0x18
    dd 0xcc620088, 0x1e22151a    ; 006b0: v_wmma_f32_16x16x32_bf16 v[136:143], v[26:33], v[10:17], v[136:143]
    dd 0xbfc60014    ; 006b8: s_wait_dscnt 0x14
    dd 0xcc620058, 0x1d625522    ; 006bc: v_wmma_f32_16x16x32_bf16 v[88:95], v[34:41], v[42:49], v[88:95]
    dd 0xbfc60012    ; 006c4: s_wait_dscnt 0x12
    dd 0xcc620070, 0x1dc25538    ; 006c8: v_wmma_f32_16x16x32_bf16 v[112:119], v[56:63], v[42:49], v[112:119]
    dd 0xbfc60010    ; 006d0: s_wait_dscnt 0x10
    dd 0xbf8703a7    ; 006d4: s_delay_alu instid0(TRANS32_DEP_3) | instskip(SKIP_1) | instid1(TRANS32_DEP_3)
    dd 0xcc620088, 0x1e225540    ; 006d8: v_wmma_f32_16x16x32_bf16 v[136:143], v[64:71], v[42:49], v[136:143]
    dd 0xbfc6000c    ; 006e0: s_wait_dscnt 0xc
    dd 0xcc620058, 0x1d629150    ; 006e4: v_wmma_f32_16x16x32_bf16 v[88:95], v[80:87], v[72:79], v[88:95]
    dd 0xbfc6000a    ; 006ec: s_wait_dscnt 0xa
    dd 0xbf8703a7    ; 006f0: s_delay_alu instid0(TRANS32_DEP_3) | instskip(SKIP_1) | instid1(TRANS32_DEP_3)
    dd 0xcc620070, 0x1dc29102    ; 006f4: v_wmma_f32_16x16x32_bf16 v[112:119], v[2:9], v[72:79], v[112:119]
    dd 0xbfc60008    ; 006fc: s_wait_dscnt 0x8
    dd 0xcc620088, 0x1e229160    ; 00700: v_wmma_f32_16x16x32_bf16 v[136:143], v[96:103], v[72:79], v[136:143]
    dd 0xbfc60004    ; 00708: s_wait_dscnt 0x4
    dd 0xbf8703a7    ; 0070c: s_delay_alu instid0(TRANS32_DEP_3) | instskip(SKIP_1) | instid1(TRANS32_DEP_3)
    dd 0xcc620058, 0x1d62d112    ; 00710: v_wmma_f32_16x16x32_bf16 v[88:95], v[18:25], v[104:111], v[88:95]
    dd 0xbfc60002    ; 00718: s_wait_dscnt 0x2
    dd 0xcc620070, 0x1dc2d178    ; 0071c: v_wmma_f32_16x16x32_bf16 v[112:119], v[120:127], v[104:111], v[112:119]
    dd 0xbfc60000    ; 00724: s_wait_dscnt 0x0
    dd 0xbf870007    ; 00728: s_delay_alu instid0(TRANS32_DEP_3)
    dd 0xcc620088, 0x1e22d180    ; 0072c: v_wmma_f32_16x16x32_bf16 v[136:143], v[128:135], v[104:111], v[136:143]
    dd 0xbfc60000    ; 00734: s_wait_dscnt 0x0
    dd 0xa99aff24, 0x00000300    ; 00738: s_add_nc_u64 s[26:27], s[36:37], 0x300
    dd 0xa9b6ff26, 0x00000300    ; 00740: s_add_nc_u64 s[54:55], s[38:39], 0x300
    dd 0x8b00ff1b, 0x01ffffff    ; 00748: s_and_b32 s0, s27, 0x1ffffff
    dd 0x8b02ff37, 0x01ffffff    ; 00750: s_and_b32 s2, s55, 0x1ffffff
    dd 0x8c1bff00, 0x80000000    ; 00758: s_or_b32 s27, s0, 0x80000000
    dd 0x8c37ff02, 0x80000000    ; 00760: s_or_b32 s55, s2, 0x80000000
    dd 0xd0710001, 0x7c000000, 0x7c7c0418    ; 00768: tensor_load_to_lds s[24:27], s[4:11]
    dd 0x7e000000    ; 00774: v_nop
    dd 0xbfcb000a    ; 00778: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c100000, 0x7c7c0c34    ; 0077c: tensor_load_to_lds s[52:55], s[12:19] th:TH_LOAD_NT
    dd 0x7e000000    ; 00788: v_nop
    dd 0xbfcb0002    ; 0078c: s_wait_tensorcnt 0x2
    dd 0xbf884f9f    ; 00790: s_wait_alu depctr_va_vdst(4)
    dd 0xdbfc0010, 0x06000001    ; 00794: ds_load_b128 v[6:9], v1 offset:16
    dd 0xdbfc0000, 0x0a000032    ; 0079c: ds_load_b128 v[10:13], v50
    dd 0xdbfc0010, 0x0e000032    ; 007a4: ds_load_b128 v[14:17], v50 offset:16
    dd 0xdbfc0000, 0x02000001    ; 007ac: ds_load_b128 v[2:5], v1
    dd 0xbf882f9f    ; 007b4: s_wait_alu depctr_va_vdst(2)
    dd 0xdbfc1100, 0x12000001    ; 007b8: ds_load_b128 v[18:21], v1 offset:4352
    dd 0xdbfc1110, 0x16000001    ; 007c0: ds_load_b128 v[22:25], v1 offset:4368
    dd 0xdbfc2200, 0x1a000001    ; 007c8: ds_load_b128 v[26:29], v1 offset:8704
    dd 0xdbfc2210, 0x1e000001    ; 007d0: ds_load_b128 v[30:33], v1 offset:8720
    dd 0xdbfc0040, 0x22000001    ; 007d8: ds_load_b128 v[34:37], v1 offset:64
    dd 0xdbfc0050, 0x26000001    ; 007e0: ds_load_b128 v[38:41], v1 offset:80
    dd 0xdbfc0040, 0x2a000032    ; 007e8: ds_load_b128 v[42:45], v50 offset:64
    dd 0xdbfc0050, 0x2e000032    ; 007f0: ds_load_b128 v[46:49], v50 offset:80
    dd 0xdbfc1150, 0x3c000001    ; 007f8: ds_load_b128 v[60:63], v1 offset:4432
    dd 0xdbfc1140, 0x38000001    ; 00800: ds_load_b128 v[56:59], v1 offset:4416
    dd 0xdbfc2250, 0x44000001    ; 00808: ds_load_b128 v[68:71], v1 offset:8784
    dd 0xdbfc2240, 0x40000001    ; 00810: ds_load_b128 v[64:67], v1 offset:8768
    dd 0xdbfc0090, 0x4c000032    ; 00818: ds_load_b128 v[76:79], v50 offset:144
    dd 0xdbfc0080, 0x48000032    ; 00820: ds_load_b128 v[72:75], v50 offset:128
    dd 0xdbfc0090, 0x54000001    ; 00828: ds_load_b128 v[84:87], v1 offset:144
    dd 0xbfc6000f    ; 00830: s_wait_dscnt 0xf
    dd 0xcc620058, 0x1d621502    ; 00834: v_wmma_f32_16x16x32_bf16 v[88:95], v[2:9], v[10:17], v[88:95]
    dd 0xdbfc0080, 0x50000001    ; 0083c: ds_load_b128 v[80:83], v1 offset:128
    dd 0xbf880f9f    ; 00844: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc1190, 0x06000001    ; 00848: ds_load_b128 v[6:9], v1 offset:4496
    dd 0xdbfc1180, 0x02000001    ; 00850: ds_load_b128 v[2:5], v1 offset:4480
    dd 0xdbfc2290, 0x64000001    ; 00858: ds_load_b128 v[100:103], v1 offset:8848
    dd 0xdbfc2280, 0x60000001    ; 00860: ds_load_b128 v[96:99], v1 offset:8832
    dd 0xdbfc00d0, 0x6c000032    ; 00868: ds_load_b128 v[108:111], v50 offset:208
    dd 0xdbfc00c0, 0x68000032    ; 00870: ds_load_b128 v[104:107], v50 offset:192
    dd 0xbfc60014    ; 00878: s_wait_dscnt 0x14
    dd 0xcc620070, 0x1dc21512    ; 0087c: v_wmma_f32_16x16x32_bf16 v[112:119], v[18:25], v[10:17], v[112:119]
    dd 0xbf880f9f    ; 00884: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc00d0, 0x16000001    ; 00888: ds_load_b128 v[22:25], v1 offset:208
    dd 0xdbfc00c0, 0x12000001    ; 00890: ds_load_b128 v[18:21], v1 offset:192
    dd 0xdbfc11d0, 0x7c000001    ; 00898: ds_load_b128 v[124:127], v1 offset:4560
    dd 0xdbfc11c0, 0x78000001    ; 008a0: ds_load_b128 v[120:123], v1 offset:4544
    dd 0xdbfc22d0, 0x84000001    ; 008a8: ds_load_b128 v[132:135], v1 offset:8912
    dd 0xdbfc22c0, 0x80000001    ; 008b0: ds_load_b128 v[128:131], v1 offset:8896
    dd 0xbfc60018    ; 008b8: s_wait_dscnt 0x18
    dd 0xcc620088, 0x1e22151a    ; 008bc: v_wmma_f32_16x16x32_bf16 v[136:143], v[26:33], v[10:17], v[136:143]
    dd 0xbfc60014    ; 008c4: s_wait_dscnt 0x14
    dd 0xcc620058, 0x1d625522    ; 008c8: v_wmma_f32_16x16x32_bf16 v[88:95], v[34:41], v[42:49], v[88:95]
    dd 0xbfc60012    ; 008d0: s_wait_dscnt 0x12
    dd 0xcc620070, 0x1dc25538    ; 008d4: v_wmma_f32_16x16x32_bf16 v[112:119], v[56:63], v[42:49], v[112:119]
    dd 0xbfc60010    ; 008dc: s_wait_dscnt 0x10
    dd 0xbf8703a7    ; 008e0: s_delay_alu instid0(TRANS32_DEP_3) | instskip(SKIP_1) | instid1(TRANS32_DEP_3)
    dd 0xcc620088, 0x1e225540    ; 008e4: v_wmma_f32_16x16x32_bf16 v[136:143], v[64:71], v[42:49], v[136:143]
    dd 0xbfc6000c    ; 008ec: s_wait_dscnt 0xc
    dd 0xcc620058, 0x1d629150    ; 008f0: v_wmma_f32_16x16x32_bf16 v[88:95], v[80:87], v[72:79], v[88:95]
    dd 0xbfc6000a    ; 008f8: s_wait_dscnt 0xa
    dd 0xbf8703a7    ; 008fc: s_delay_alu instid0(TRANS32_DEP_3) | instskip(SKIP_1) | instid1(TRANS32_DEP_3)
    dd 0xcc620070, 0x1dc29102    ; 00900: v_wmma_f32_16x16x32_bf16 v[112:119], v[2:9], v[72:79], v[112:119]
    dd 0xbfc60008    ; 00908: s_wait_dscnt 0x8
    dd 0xcc620088, 0x1e229160    ; 0090c: v_wmma_f32_16x16x32_bf16 v[136:143], v[96:103], v[72:79], v[136:143]
    dd 0xbfc60004    ; 00914: s_wait_dscnt 0x4
    dd 0xbf8703a7    ; 00918: s_delay_alu instid0(TRANS32_DEP_3) | instskip(SKIP_1) | instid1(TRANS32_DEP_3)
    dd 0xcc620058, 0x1d62d112    ; 0091c: v_wmma_f32_16x16x32_bf16 v[88:95], v[18:25], v[104:111], v[88:95]
    dd 0xbfc60002    ; 00924: s_wait_dscnt 0x2
    dd 0xcc620070, 0x1dc2d178    ; 00928: v_wmma_f32_16x16x32_bf16 v[112:119], v[120:127], v[104:111], v[112:119]
    dd 0xbfc60000    ; 00930: s_wait_dscnt 0x0
    dd 0xbf870007    ; 00934: s_delay_alu instid0(TRANS32_DEP_3)
    dd 0xcc620088, 0x1e22d180    ; 00938: v_wmma_f32_16x16x32_bf16 v[136:143], v[128:135], v[104:111], v[136:143]
    dd 0xbfc60000    ; 00940: s_wait_dscnt 0x0
    dd 0xa996ff24, 0x00000400    ; 00944: s_add_nc_u64 s[22:23], s[36:37], 0x400
    dd 0xbe800014    ; 0094c: s_mov_b32 s0, s20
    dd 0xa982ff26, 0x00000400    ; 00950: s_add_nc_u64 s[2:3], s[38:39], 0x400
    dd 0x8b17ff17, 0x01ffffff    ; 00958: s_and_b32 s23, s23, 0x1ffffff
    dd 0x8b03ff03, 0x01ffffff    ; 00960: s_and_b32 s3, s3, 0x1ffffff
    dd 0xbe97129f    ; 00968: s_bitset1_b32 s23, 31
    dd 0xbe83129f    ; 0096c: s_bitset1_b32 s3, 31
    dd 0xd0710001, 0x7c000000, 0x7c7c0414    ; 00970: tensor_load_to_lds s[20:23], s[4:11]
    dd 0x7e000000    ; 0097c: v_nop
    dd 0xbfcb000a    ; 00980: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c100000, 0x7c7c0c00    ; 00984: tensor_load_to_lds s[0:3], s[12:19] th:TH_LOAD_NT
    dd 0x7e000000    ; 00990: v_nop
    dd 0xbfcb0002    ; 00994: s_wait_tensorcnt 0x2
    dd 0xbf884f9f    ; 00998: s_wait_alu depctr_va_vdst(4)
    dd 0xdbfc3310, 0x06000001    ; 0099c: ds_load_b128 v[6:9], v1 offset:13072
    dd 0xdbfc1100, 0x0a000032    ; 009a4: ds_load_b128 v[10:13], v50 offset:4352
    dd 0xdbfc1110, 0x0e000032    ; 009ac: ds_load_b128 v[14:17], v50 offset:4368
    dd 0xdbfc3300, 0x02000001    ; 009b4: ds_load_b128 v[2:5], v1 offset:13056
    dd 0xbf882f9f    ; 009bc: s_wait_alu depctr_va_vdst(2)
    dd 0xdbfc4400, 0x12000001    ; 009c0: ds_load_b128 v[18:21], v1 offset:17408
    dd 0xdbfc4410, 0x16000001    ; 009c8: ds_load_b128 v[22:25], v1 offset:17424
    dd 0xdbfc5500, 0x1a000001    ; 009d0: ds_load_b128 v[26:29], v1 offset:21760
    dd 0xdbfc5510, 0x1e000001    ; 009d8: ds_load_b128 v[30:33], v1 offset:21776
    dd 0xdbfc3340, 0x22000001    ; 009e0: ds_load_b128 v[34:37], v1 offset:13120
    dd 0xdbfc3350, 0x26000001    ; 009e8: ds_load_b128 v[38:41], v1 offset:13136
    dd 0xdbfc1140, 0x2a000032    ; 009f0: ds_load_b128 v[42:45], v50 offset:4416
    dd 0xdbfc1150, 0x2e000032    ; 009f8: ds_load_b128 v[46:49], v50 offset:4432
    dd 0xdbfc4450, 0x3c000001    ; 00a00: ds_load_b128 v[60:63], v1 offset:17488
    dd 0xdbfc4440, 0x38000001    ; 00a08: ds_load_b128 v[56:59], v1 offset:17472
    dd 0xdbfc5550, 0x44000001    ; 00a10: ds_load_b128 v[68:71], v1 offset:21840
    dd 0xdbfc5540, 0x40000001    ; 00a18: ds_load_b128 v[64:67], v1 offset:21824
    dd 0xdbfc1190, 0x4c000032    ; 00a20: ds_load_b128 v[76:79], v50 offset:4496
    dd 0xdbfc1180, 0x48000032    ; 00a28: ds_load_b128 v[72:75], v50 offset:4480
    dd 0xdbfc3390, 0x54000001    ; 00a30: ds_load_b128 v[84:87], v1 offset:13200
    dd 0xbfc6000f    ; 00a38: s_wait_dscnt 0xf
    dd 0xcc620058, 0x1d621502    ; 00a3c: v_wmma_f32_16x16x32_bf16 v[88:95], v[2:9], v[10:17], v[88:95]
    dd 0xdbfc3380, 0x50000001    ; 00a44: ds_load_b128 v[80:83], v1 offset:13184
    dd 0xbf880f9f    ; 00a4c: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc4490, 0x06000001    ; 00a50: ds_load_b128 v[6:9], v1 offset:17552
    dd 0xdbfc4480, 0x02000001    ; 00a58: ds_load_b128 v[2:5], v1 offset:17536
    dd 0xdbfc5590, 0x64000001    ; 00a60: ds_load_b128 v[100:103], v1 offset:21904
    dd 0xdbfc5580, 0x60000001    ; 00a68: ds_load_b128 v[96:99], v1 offset:21888
    dd 0xdbfc11d0, 0x6c000032    ; 00a70: ds_load_b128 v[108:111], v50 offset:4560
    dd 0xdbfc11c0, 0x68000032    ; 00a78: ds_load_b128 v[104:107], v50 offset:4544
    dd 0xbfc60014    ; 00a80: s_wait_dscnt 0x14
    dd 0xcc620070, 0x1dc21512    ; 00a84: v_wmma_f32_16x16x32_bf16 v[112:119], v[18:25], v[10:17], v[112:119]
    dd 0xbf880f9f    ; 00a8c: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc33d0, 0x16000001    ; 00a90: ds_load_b128 v[22:25], v1 offset:13264
    dd 0xdbfc33c0, 0x12000001    ; 00a98: ds_load_b128 v[18:21], v1 offset:13248
    dd 0xdbfc44d0, 0x7c000001    ; 00aa0: ds_load_b128 v[124:127], v1 offset:17616
    dd 0xdbfc44c0, 0x78000001    ; 00aa8: ds_load_b128 v[120:123], v1 offset:17600
    dd 0xdbfc55d0, 0x84000001    ; 00ab0: ds_load_b128 v[132:135], v1 offset:21968
    dd 0xdbfc55c0, 0x80000001    ; 00ab8: ds_load_b128 v[128:131], v1 offset:21952
    dd 0xbfc60018    ; 00ac0: s_wait_dscnt 0x18
    dd 0xcc620088, 0x1e22151a    ; 00ac4: v_wmma_f32_16x16x32_bf16 v[136:143], v[26:33], v[10:17], v[136:143]
    dd 0xbfc60014    ; 00acc: s_wait_dscnt 0x14
    dd 0xcc620058, 0x1d625522    ; 00ad0: v_wmma_f32_16x16x32_bf16 v[88:95], v[34:41], v[42:49], v[88:95]
    dd 0xbfc60012    ; 00ad8: s_wait_dscnt 0x12
    dd 0xcc620070, 0x1dc25538    ; 00adc: v_wmma_f32_16x16x32_bf16 v[112:119], v[56:63], v[42:49], v[112:119]
    dd 0xbfc60010    ; 00ae4: s_wait_dscnt 0x10
    dd 0xbf8703a7    ; 00ae8: s_delay_alu instid0(TRANS32_DEP_3) | instskip(SKIP_1) | instid1(TRANS32_DEP_3)
    dd 0xcc620088, 0x1e225540    ; 00aec: v_wmma_f32_16x16x32_bf16 v[136:143], v[64:71], v[42:49], v[136:143]
    dd 0xbfc6000c    ; 00af4: s_wait_dscnt 0xc
    dd 0xcc620058, 0x1d629150    ; 00af8: v_wmma_f32_16x16x32_bf16 v[88:95], v[80:87], v[72:79], v[88:95]
    dd 0xbfc6000a    ; 00b00: s_wait_dscnt 0xa
    dd 0xbf8703a7    ; 00b04: s_delay_alu instid0(TRANS32_DEP_3) | instskip(SKIP_1) | instid1(TRANS32_DEP_3)
    dd 0xcc620070, 0x1dc29102    ; 00b08: v_wmma_f32_16x16x32_bf16 v[112:119], v[2:9], v[72:79], v[112:119]
    dd 0xbfc60008    ; 00b10: s_wait_dscnt 0x8
    dd 0xcc620088, 0x1e229160    ; 00b14: v_wmma_f32_16x16x32_bf16 v[136:143], v[96:103], v[72:79], v[136:143]
    dd 0xbfc60004    ; 00b1c: s_wait_dscnt 0x4
    dd 0xbf8703a7    ; 00b20: s_delay_alu instid0(TRANS32_DEP_3) | instskip(SKIP_1) | instid1(TRANS32_DEP_3)
    dd 0xcc620058, 0x1d62d112    ; 00b24: v_wmma_f32_16x16x32_bf16 v[88:95], v[18:25], v[104:111], v[88:95]
    dd 0xbfc60002    ; 00b2c: s_wait_dscnt 0x2
    dd 0xcc620070, 0x1dc2d178    ; 00b30: v_wmma_f32_16x16x32_bf16 v[112:119], v[120:127], v[104:111], v[112:119]
    dd 0xbfc60000    ; 00b38: s_wait_dscnt 0x0
    dd 0xbf870007    ; 00b3c: s_delay_alu instid0(TRANS32_DEP_3)
    dd 0xcc620088, 0x1e22d180    ; 00b40: v_wmma_f32_16x16x32_bf16 v[136:143], v[128:135], v[104:111], v[136:143]
    dd 0xbfcb0000    ; 00b48: s_wait_tensorcnt 0x0
    dd 0xbf884f9f    ; 00b4c: s_wait_alu depctr_va_vdst(4)
    dd 0xdbfc0010, 0x06000001    ; 00b50: ds_load_b128 v[6:9], v1 offset:16
    dd 0xdbfc0000, 0x0a000032    ; 00b58: ds_load_b128 v[10:13], v50
    dd 0xdbfc0010, 0x0e000032    ; 00b60: ds_load_b128 v[14:17], v50 offset:16
    dd 0xdbfc0000, 0x02000001    ; 00b68: ds_load_b128 v[2:5], v1
    dd 0xbf882f9f    ; 00b70: s_wait_alu depctr_va_vdst(2)
    dd 0xdbfc1100, 0x12000001    ; 00b74: ds_load_b128 v[18:21], v1 offset:4352
    dd 0xdbfc1110, 0x16000001    ; 00b7c: ds_load_b128 v[22:25], v1 offset:4368
    dd 0xdbfc2200, 0x1a000001    ; 00b84: ds_load_b128 v[26:29], v1 offset:8704
    dd 0xdbfc2210, 0x1e000001    ; 00b8c: ds_load_b128 v[30:33], v1 offset:8720
    dd 0xdbfc0040, 0x22000001    ; 00b94: ds_load_b128 v[34:37], v1 offset:64
    dd 0xdbfc0050, 0x26000001    ; 00b9c: ds_load_b128 v[38:41], v1 offset:80
    dd 0xdbfc0040, 0x2a000032    ; 00ba4: ds_load_b128 v[42:45], v50 offset:64
    dd 0xdbfc0050, 0x2e000032    ; 00bac: ds_load_b128 v[46:49], v50 offset:80
    dd 0xdbfc1150, 0x3c000001    ; 00bb4: ds_load_b128 v[60:63], v1 offset:4432
    dd 0xdbfc1140, 0x38000001    ; 00bbc: ds_load_b128 v[56:59], v1 offset:4416
    dd 0xdbfc2250, 0x44000001    ; 00bc4: ds_load_b128 v[68:71], v1 offset:8784
    dd 0xdbfc2240, 0x40000001    ; 00bcc: ds_load_b128 v[64:67], v1 offset:8768
    dd 0xdbfc0090, 0x4c000032    ; 00bd4: ds_load_b128 v[76:79], v50 offset:144
    dd 0xdbfc0080, 0x48000032    ; 00bdc: ds_load_b128 v[72:75], v50 offset:128
    dd 0xdbfc0090, 0x54000001    ; 00be4: ds_load_b128 v[84:87], v1 offset:144
    dd 0xbfc6000f    ; 00bec: s_wait_dscnt 0xf
    dd 0xcc620058, 0x1d621502    ; 00bf0: v_wmma_f32_16x16x32_bf16 v[88:95], v[2:9], v[10:17], v[88:95]
    dd 0xdbfc0080, 0x50000001    ; 00bf8: ds_load_b128 v[80:83], v1 offset:128
    dd 0xbf880f9f    ; 00c00: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc1190, 0x06000001    ; 00c04: ds_load_b128 v[6:9], v1 offset:4496
    dd 0xdbfc1180, 0x02000001    ; 00c0c: ds_load_b128 v[2:5], v1 offset:4480
    dd 0xdbfc2290, 0x64000001    ; 00c14: ds_load_b128 v[100:103], v1 offset:8848
    dd 0xdbfc2280, 0x60000001    ; 00c1c: ds_load_b128 v[96:99], v1 offset:8832
    dd 0xdbfc00d0, 0x6c000032    ; 00c24: ds_load_b128 v[108:111], v50 offset:208
    dd 0xdbfc00c0, 0x68000032    ; 00c2c: ds_load_b128 v[104:107], v50 offset:192
    dd 0xbfc60014    ; 00c34: s_wait_dscnt 0x14
    dd 0xcc620070, 0x1dc21512    ; 00c38: v_wmma_f32_16x16x32_bf16 v[112:119], v[18:25], v[10:17], v[112:119]
    dd 0xbf880f9f    ; 00c40: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc00d0, 0x16000001    ; 00c44: ds_load_b128 v[22:25], v1 offset:208
    dd 0xdbfc00c0, 0x12000001    ; 00c4c: ds_load_b128 v[18:21], v1 offset:192
    dd 0xdbfc11d0, 0x7c000001    ; 00c54: ds_load_b128 v[124:127], v1 offset:4560
    dd 0xdbfc11c0, 0x78000001    ; 00c5c: ds_load_b128 v[120:123], v1 offset:4544
    dd 0xdbfc22d0, 0x84000001    ; 00c64: ds_load_b128 v[132:135], v1 offset:8912
    dd 0xdbfc22c0, 0x80000001    ; 00c6c: ds_load_b128 v[128:131], v1 offset:8896
    dd 0xbfc60018    ; 00c74: s_wait_dscnt 0x18
    dd 0xcc620088, 0x1e22151a    ; 00c78: v_wmma_f32_16x16x32_bf16 v[136:143], v[26:33], v[10:17], v[136:143]
    dd 0xbfc60014    ; 00c80: s_wait_dscnt 0x14
    dd 0xcc620058, 0x1d625522    ; 00c84: v_wmma_f32_16x16x32_bf16 v[88:95], v[34:41], v[42:49], v[88:95]
    dd 0xbfc60012    ; 00c8c: s_wait_dscnt 0x12
    dd 0xcc620070, 0x1dc25538    ; 00c90: v_wmma_f32_16x16x32_bf16 v[112:119], v[56:63], v[42:49], v[112:119]
    dd 0xbfc60010    ; 00c98: s_wait_dscnt 0x10
    dd 0xbf8703a7    ; 00c9c: s_delay_alu instid0(TRANS32_DEP_3) | instskip(SKIP_1) | instid1(TRANS32_DEP_3)
    dd 0xcc620088, 0x1e225540    ; 00ca0: v_wmma_f32_16x16x32_bf16 v[136:143], v[64:71], v[42:49], v[136:143]
    dd 0xbfc6000c    ; 00ca8: s_wait_dscnt 0xc
    dd 0xcc620058, 0x1d629150    ; 00cac: v_wmma_f32_16x16x32_bf16 v[88:95], v[80:87], v[72:79], v[88:95]
    dd 0xbfc6000a    ; 00cb4: s_wait_dscnt 0xa
    dd 0xbf8703a7    ; 00cb8: s_delay_alu instid0(TRANS32_DEP_3) | instskip(SKIP_1) | instid1(TRANS32_DEP_3)
    dd 0xcc620070, 0x1dc29102    ; 00cbc: v_wmma_f32_16x16x32_bf16 v[112:119], v[2:9], v[72:79], v[112:119]
    dd 0xbfc60008    ; 00cc4: s_wait_dscnt 0x8
    dd 0xcc620088, 0x1e229160    ; 00cc8: v_wmma_f32_16x16x32_bf16 v[136:143], v[96:103], v[72:79], v[136:143]
    dd 0xbfc60004    ; 00cd0: s_wait_dscnt 0x4
    dd 0xbf8703a7    ; 00cd4: s_delay_alu instid0(TRANS32_DEP_3) | instskip(SKIP_1) | instid1(TRANS32_DEP_3)
    dd 0xcc620058, 0x1d62d112    ; 00cd8: v_wmma_f32_16x16x32_bf16 v[88:95], v[18:25], v[104:111], v[88:95]
    dd 0xbfc60002    ; 00ce0: s_wait_dscnt 0x2
    dd 0xcc620070, 0x1dc2d178    ; 00ce4: v_wmma_f32_16x16x32_bf16 v[112:119], v[120:127], v[104:111], v[112:119]
    dd 0xbfc60000    ; 00cec: s_wait_dscnt 0x0
    dd 0xbf870007    ; 00cf0: s_delay_alu instid0(TRANS32_DEP_3)
    dd 0xcc620088, 0x1e22d180    ; 00cf4: v_wmma_f32_16x16x32_bf16 v[136:143], v[128:135], v[104:111], v[136:143]
    dd 0xbe804ec1    ; 00cfc: s_barrier_signal -1
    dd 0x16046cff, 0x000000c4    ; 00d00: v_mul_u32_u24_e32 v2, 0xc4, v54
    dd 0xcf455081, 0x00000085, 0x37000003    ; 00d08: v_dual_lshlrev_b32 v3, 1, v0 :: v_dual_lshrrev_b32 v55, 5, v0
    dd 0xbf88ff83    ; 00d14: s_wait_alu depctr_vm_vsrc(0)
    dd 0x3602009f    ; 00d18: v_and_b32_e32 v1, 31, v0
    dd 0x9600ff40, 0xffffea40    ; 00d1c: s_mul_i32 s0, s64, 0xffffea40
    dd 0xbf870142    ; 00d24: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_3) | instid1(VALU_DEP_2)
    dd 0x360606a0    ; 00d28: v_and_b32_e32 v3, 32, v3
    dd 0x38086e38    ; 00d2c: v_or_b32_e32 v4, s56, v55
    dd 0x81000015    ; 00d30: s_add_co_i32 s0, s21, s0
    dd 0xbf42f23c    ; 00d34: s_cmp_eq_f32 s60, 1.0
    dd 0xd6550002, 0x040e0400    ; 00d38: v_add3_u32 v2, s0, v2, v3
    dd 0x980080c1    ; 00d40: s_cselect_b32 s0, -1, 0
    dd 0xbf94ffff    ; 00d44: s_barrier_wait 0xffff
    dd 0xbf880f9f    ; 00d48: s_wait_alu depctr_va_vdst(0)
    dd 0xd8382726, 0x008f8e02    ; 00d4c: ds_store_2addr_b32 v2, v142, v143 offset0:38 offset1:39
    dd 0xd8380100, 0x00595802    ; 00d54: ds_store_2addr_b32 v2, v88, v89 offset1:1
    dd 0xd8380302, 0x005b5a02    ; 00d5c: ds_store_2addr_b32 v2, v90, v91 offset0:2 offset1:3
    dd 0xd8380504, 0x005d5c02    ; 00d64: ds_store_2addr_b32 v2, v92, v93 offset0:4 offset1:5
    dd 0xd8380706, 0x005f5e02    ; 00d6c: ds_store_2addr_b32 v2, v94, v95 offset0:6 offset1:7
    dd 0xd8381110, 0x00717002    ; 00d74: ds_store_2addr_b32 v2, v112, v113 offset0:16 offset1:17
    dd 0xd8381312, 0x00737202    ; 00d7c: ds_store_2addr_b32 v2, v114, v115 offset0:18 offset1:19
    dd 0xd8381514, 0x00757402    ; 00d84: ds_store_2addr_b32 v2, v116, v117 offset0:20 offset1:21
    dd 0xd8381716, 0x00777602    ; 00d8c: ds_store_2addr_b32 v2, v118, v119 offset0:22 offset1:23
    dd 0xd8382120, 0x00898802    ; 00d94: ds_store_2addr_b32 v2, v136, v137 offset0:32 offset1:33
    dd 0xd8382322, 0x008b8a02    ; 00d9c: ds_store_2addr_b32 v2, v138, v139 offset0:34 offset1:35
    dd 0xd8382524, 0x008d8c02    ; 00da4: ds_store_2addr_b32 v2, v140, v141 offset0:36 offset1:37
    dd 0xbfc60000    ; 00dac: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 00db0: s_barrier_signal -1
    dd 0xbf94ffff    ; 00db4: s_barrier_wait 0xffff
    dd 0xbe84007e    ; 00db8: s_mov_b32 s4, exec_lo
    dd 0x7d88081c    ; 00dbc: v_cmpx_gt_i32_e32 s28, v4
    dd 0xbfa501ab    ; 00dc0: s_cbranch_execz 427
    dd 0x160c6eff, 0x000000c4    ; 00dc4: v_mul_u32_u24_e32 v6, 0xc4, v55
    dd 0xbf88ff83    ; 00dcc: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf59009f, 0x0004003e, 0x02000105    ; 00dd0: v_dual_ashrrev_i32 v5, 31, v4 :: v_dual_add_nc_u32 v2, s62, v1
    dd 0xbe85007e    ; 00ddc: s_mov_b32 s5, exec_lo
    dd 0xbf870001    ; 00de0: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d88041d    ; 00de4: v_cmpx_gt_i32_e32 s29, v2
    dd 0xbfa500cc    ; 00de8: s_cbranch_execz 204
    dd 0xd6460003, 0x04190501    ; 00dec: v_lshl_add_u32 v3, v1, 2, v6
    dd 0xbf880f9f    ; 00df4: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d80000, 0x07000003    ; 00df8: ds_load_b32 v7, v3
    dd 0xd8d80c40, 0x08000003    ; 00e00: ds_load_b32 v8, v3 offset:3136
    dd 0xd8d81880, 0x09000003    ; 00e08: ds_load_b32 v9, v3 offset:6272
    dd 0xd8d824c0, 0x0a000003    ; 00e10: ds_load_b32 v10, v3 offset:9408
    dd 0xd8d83100, 0x0b000003    ; 00e18: ds_load_b32 v11, v3 offset:12544
    dd 0xd8d83d40, 0x0c000003    ; 00e20: ds_load_b32 v12, v3 offset:15680
    dd 0xd8d84980, 0x0d000003    ; 00e28: ds_load_b32 v13, v3 offset:18816
    dd 0xbf88ff83    ; 00e30: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd8d855c0, 0x03000003    ; 00e34: ds_load_b32 v3, v3 offset:21952
    dd 0xbfc60007    ; 00e3c: s_wait_dscnt 0x7
    dd 0x060e0e80    ; 00e40: v_add_f32_e32 v7, 0, v7
    dd 0xbfc60006    ; 00e44: s_wait_dscnt 0x6
    dd 0xbf8700a1    ; 00e48: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x060e1107    ; 00e4c: v_add_f32_e32 v7, v7, v8
    dd 0xbfc60005    ; 00e50: s_wait_dscnt 0x5
    dd 0x060e1307    ; 00e54: v_add_f32_e32 v7, v7, v9
    dd 0xbfc60004    ; 00e58: s_wait_dscnt 0x4
    dd 0xbf8700a1    ; 00e5c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x060e1507    ; 00e60: v_add_f32_e32 v7, v7, v10
    dd 0xbfc60003    ; 00e64: s_wait_dscnt 0x3
    dd 0x060e1707    ; 00e68: v_add_f32_e32 v7, v7, v11
    dd 0xbfc60002    ; 00e6c: s_wait_dscnt 0x2
    dd 0xbf8700a1    ; 00e70: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x060e1907    ; 00e74: v_add_f32_e32 v7, v7, v12
    dd 0xbfc60001    ; 00e78: s_wait_dscnt 0x1
    dd 0x060e1b07    ; 00e7c: v_add_f32_e32 v7, v7, v13
    dd 0xbfc60000    ; 00e80: s_wait_dscnt 0x0
    dd 0xbf870091    ; 00e84: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06060707    ; 00e88: v_add_f32_e32 v3, v7, v3
    dd 0xd6fc7c07, 0x040c783c    ; 00e8c: v_div_scale_f32 v7, null, s60, s60, v3
    dd 0xd6fc6a08, 0x040c7903    ; 00e94: v_div_scale_f32 v8, vcc_lo, v3, s60, v3
    dd 0xbf8702a2    ; 00e9c: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(TRANS32_DEP_1)
    dd 0x7e125507    ; 00ea0: v_rcp_f32_e32 v9, v7
    dd 0x7e000000    ; 00ea4: v_nop
    dd 0xd613000a, 0x23ca1307    ; 00ea8: v_fma_f32 v10, -v7, v9, 1.0
    dd 0xbf870091    ; 00eb0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x5612130a    ; 00eb4: v_fmac_f32_e32 v9, v10, v9
    dd 0x10141308    ; 00eb8: v_mul_f32_e32 v10, v8, v9
    dd 0xbf870091    ; 00ebc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd613000b, 0x24221507    ; 00ec0: v_fma_f32 v11, -v7, v10, v8
    dd 0x5614130b    ; 00ec8: v_fmac_f32_e32 v10, v11, v9
    dd 0xbf870091    ; 00ecc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6130007, 0x24221507    ; 00ed0: v_fma_f32 v7, -v7, v10, v8
    dd 0xd6370007, 0x042a1307    ; 00ed8: v_div_fmas_f32 v7, v7, v9, v10
    dd 0xbf870091    ; 00ee0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6270007, 0x040c7907    ; 00ee4: v_div_fixup_f32 v7, v7, s60, v3
    dd 0xd5010007, 0x00020707    ; 00eec: v_cndmask_b32_e64 v7, v7, v3, s0
    dd 0xbe82007e    ; 00ef4: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 00ef8: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d3c0eff, 0x41a00000    ; 00efc: v_cmpx_nlt_f32_e32 0x41a00000, v7
    dd 0xbfa50051    ; 00f04: s_cbranch_execz 81
    dd 0xbf88ff83    ; 00f08: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd5080103, 0x0201ff07, 0xbfb8aa3b    ; 00f0c: v_mul_f32_e64 v3, |v7|, 0xbfb8aa3b
    dd 0xd41b016a, 0x0201ff07, 0x42ce8ed0    ; 00f18: v_cmp_ngt_f32_e64 vcc_lo, |v7|, 0x42ce8ed0
    dd 0xd41e0101, 0x0201ff07, 0xc2b17218    ; 00f24: v_cmp_nlt_f32_e64 s1, |v7|, 0xc2b17218
    dd 0xbf870123    ; 00f30: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x7e124703    ; 00f34: v_rndne_f32_e32 v9, v3
    dd 0xd613010a, 0x840dff07, 0xbfb8aa3b    ; 00f38: v_fma_f32 v10, |v7|, 0xbfb8aa3b, -v3
    dd 0x08061303    ; 00f44: v_sub_f32_e32 v3, v3, v9
    dd 0xbf870122    ; 00f48: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xd613010a, 0x0429ff07, 0xb2a5705f    ; 00f4c: v_fma_f32 v10, |v7|, 0xb2a5705f, v10
    dd 0x7e121109    ; 00f58: v_cvt_i32_f32_e32 v9, v9
    dd 0x06061503    ; 00f5c: v_add_f32_e32 v3, v3, v10
    dd 0xbf8702a1    ; 00f60: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(TRANS32_DEP_1)
    dd 0x7e064b03    ; 00f64: v_exp_f32_e32 v3, v3
    dd 0x7e000000    ; 00f68: v_nop
    dd 0xd71c0003, 0x02021303    ; 00f6c: v_ldexp_f32 v3, v3, v9
    dd 0xbf870091    ; 00f74: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x02060680    ; 00f78: v_cndmask_b32_e32 v3, 0, v3, vcc_lo
    dd 0xd5010003, 0x000606ff, 0x7f800000    ; 00f7c: v_cndmask_b32_e64 v3, 0x7f800000, v3, s1
    dd 0xbe81007e    ; 00f88: s_mov_b32 s1, exec_lo
    dd 0xbf870001    ; 00f8c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d3606ff, 0x3c23d70a    ; 00f90: v_cmpx_ngt_f32_e32 0x3c23d70a, v3
    dd 0x8d01017e    ; 00f98: s_xor_b32 s1, exec_lo, s1
    dd 0xbfa5001e    ; 00f9c: s_cbranch_execz 30
    dd 0x061006f2    ; 00fa0: v_add_f32_e32 v8, 1.0, v3
    dd 0xbf870131    ; 00fa4: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0x7c2810ff, 0x00800000    ; 00fa8: v_cmp_gt_f32_e32 vcc_lo, 0x800000, v8
    dd 0xd5010009, 0x01a94080    ; 00fb0: v_cndmask_b32_e64 v9, 0, 32, vcc_lo
    dd 0xd501000a, 0x01a9fe80, 0x41b17218    ; 00fb8: v_cndmask_b32_e64 v10, 0, 0x41b17218, vcc_lo
    dd 0xd71c0008, 0x02021308    ; 00fc4: v_ldexp_f32 v8, v8, v9
    dd 0xbf8702a1    ; 00fcc: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(TRANS32_DEP_1)
    dd 0x7e104f08    ; 00fd0: v_log_f32_e32 v8, v8
    dd 0x7e000000    ; 00fd4: v_nop
    dd 0x101210ff, 0x3f317217    ; 00fd8: v_mul_f32_e32 v9, 0x3f317217, v8
    dd 0xd411016a, 0x0201ff08, 0x7f800000    ; 00fe0: v_cmp_lt_f32_e64 vcc_lo, |v8|, 0x7f800000
    dd 0xbf870092    ; 00fec: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd613000b, 0x8425ff08, 0x3f317217    ; 00ff0: v_fma_f32 v11, v8, 0x3f317217, -v9
    dd 0x58161708, 0x3377d1cf    ; 00ffc: v_fmamk_f32 v11, v8, 0x3377d1cf, v11
    dd 0xbf870091    ; 01004: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06121709    ; 01008: v_add_f32_e32 v9, v9, v11
    dd 0x02101308    ; 0100c: v_cndmask_b32_e32 v8, v8, v9, vcc_lo
    dd 0xbf870001    ; 01010: s_delay_alu instid0(VALU_DEP_1)
    dd 0x08101508    ; 01014: v_sub_f32_e32 v8, v8, v10
    dd 0xbe813001    ; 01018: s_and_not1_saveexec_b32 s1, s1
    dd 0x101006ff, 0xbeaaaaab    ; 0101c: v_mul_f32_e32 v8, 0xbeaaaaab, v3
    dd 0xbf870091    ; 01024: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x061010f0    ; 01028: v_add_f32_e32 v8, 0.5, v8
    dd 0x10101103    ; 0102c: v_mul_f32_e32 v8, v3, v8
    dd 0xbf870091    ; 01030: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x081010f2    ; 01034: v_sub_f32_e32 v8, 1.0, v8
    dd 0x10101103    ; 01038: v_mul_f32_e32 v8, v3, v8
    dd 0x8c7e017e    ; 0103c: s_or_b32 exec_lo, exec_lo, s1
    dd 0x2c060e80    ; 01040: v_max_num_f32_e32 v3, 0, v7
    dd 0xbf870001    ; 01044: s_delay_alu instid0(VALU_DEP_1)
    dd 0x060e1103    ; 01048: v_add_f32_e32 v7, v3, v8
    dd 0x8c7e027e    ; 0104c: s_or_b32 exec_lo, exec_lo, s2
    dd 0xd6fa0008, 0x02003b04    ; 01050: v_mad_nc_u64_u32 v[8:9], v4, s29, 0
    dd 0xbf88ff83    ; 01058: s_wait_alu depctr_vm_vsrc(0)
    dd 0x3406049f    ; 0105c: v_ashrrev_i32_e32 v3, 31, v2
    dd 0x7c280eff, 0x0f800000    ; 01060: v_cmp_gt_f32_e32 vcc_lo, 0xf800000, v7
    dd 0x10140eff, 0x4f800000    ; 01068: v_mul_f32_e32 v10, 0x4f800000, v7
    dd 0xbf870114    ; 01070: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd6350009, 0x04243b05    ; 01074: v_mad_u32 v9, v5, s29, v9
    dd 0x020e1507    ; 0107c: v_cndmask_b32_e32 v7, v7, v10, vcc_lo
    dd 0xbf8701a1    ; 01080: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0x7e146707    ; 01084: v_sqrt_f32_e32 v10, v7
    dd 0xd47e0001, 0x0201ff07, 0x00000260    ; 01088: v_cmp_class_f32_e64 s1, v7, 0x260
    dd 0xd6520008, 0x00a90508    ; 01094: v_lshl_add_u64 v[8:9], v[8:9], 2, s[42:43]
    dd 0xbf870291    ; 0109c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(TRANS32_DEP_1)
    dd 0xd6520008, 0x04210502    ; 010a0: v_lshl_add_u64 v[8:9], v[2:3], 2, v[8:9]
    dd 0xcf4100c1, 0x000a0081, 0x0b000a03    ; 010a8: v_dual_add_nc_u32 v3, -1, v10 :: v_dual_add_nc_u32 v11, 1, v10
    dd 0xbf870111    ; 010b4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd613000c, 0x241e1503    ; 010b8: v_fma_f32 v12, -v3, v10, v7
    dd 0xd613000d, 0x241e150b    ; 010c0: v_fma_f32 v13, -v11, v10, v7
    dd 0xbf870112    ; 010c8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd4160002, 0x02021880    ; 010cc: v_cmp_ge_f32_e64 s2, 0, v12
    dd 0xd4110003, 0x02021a80    ; 010d4: v_cmp_lt_f32_e64 s3, 0, v13
    dd 0xbf870092    ; 010dc: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010003, 0x000a070a    ; 010e0: v_cndmask_b32_e64 v3, v10, v3, s2
    dd 0xd5010003, 0x000e1703    ; 010e8: v_cndmask_b32_e64 v3, v3, v11, s3
    dd 0xbf870091    ; 010f0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x101406ff, 0x37800000    ; 010f4: v_mul_f32_e32 v10, 0x37800000, v3
    dd 0x02061503    ; 010fc: v_cndmask_b32_e32 v3, v3, v10, vcc_lo
    dd 0xbf870001    ; 01100: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd5010003, 0x00060f03    ; 01104: v_cndmask_b32_e64 v3, v3, v7, s1
    dd 0xbf880f9f    ; 0110c: s_wait_alu depctr_va_vdst(0)
    dd 0xee06807c, 0x01880000, 0x00000008    ; 01110: global_store_b32 v[8:9], v3, off scope:SCOPE_DEV
    dd 0xbfc50000    ; 0111c: s_wait_xcnt 0x0
    dd 0x8c7e057e    ; 01120: s_or_b32 exec_lo, exec_lo, s5
    dd 0x7c980290    ; 01124: v_cmp_gt_u32_e32 vcc_lo, 16, v1
    dd 0x8b7e6a7e    ; 01128: s_and_b32 exec_lo, exec_lo, vcc_lo
    dd 0xbfa500d0    ; 0112c: s_cbranch_execz 208
    dd 0xbf88ff83    ; 01130: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a0604a0    ; 01134: v_add_nc_u32_e32 v3, 32, v2
    dd 0xbf870001    ; 01138: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7c88061d    ; 0113c: v_cmp_gt_i32_e32 vcc_lo, s29, v3
    dd 0x8b7e6a7e    ; 01140: s_and_b32 exec_lo, exec_lo, vcc_lo
    dd 0xbfa500ca    ; 01144: s_cbranch_execz 202
    dd 0xd6460003, 0x04190501    ; 01148: v_lshl_add_u32 v3, v1, 2, v6
    dd 0xbf880f9f    ; 01150: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d80080, 0x06000003    ; 01154: ds_load_b32 v6, v3 offset:128
    dd 0xd8d80cc0, 0x07000003    ; 0115c: ds_load_b32 v7, v3 offset:3264
    dd 0xd8d81900, 0x08000003    ; 01164: ds_load_b32 v8, v3 offset:6400
    dd 0xd8d82540, 0x09000003    ; 0116c: ds_load_b32 v9, v3 offset:9536
    dd 0xd8d83180, 0x0a000003    ; 01174: ds_load_b32 v10, v3 offset:12672
    dd 0xd8d83dc0, 0x0b000003    ; 0117c: ds_load_b32 v11, v3 offset:15808
    dd 0xd8d84a00, 0x0c000003    ; 01184: ds_load_b32 v12, v3 offset:18944
    dd 0xbf88ff83    ; 0118c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd8d85640, 0x03000003    ; 01190: ds_load_b32 v3, v3 offset:22080
    dd 0xbfc60007    ; 01198: s_wait_dscnt 0x7
    dd 0x060c0c80    ; 0119c: v_add_f32_e32 v6, 0, v6
    dd 0xbfc60006    ; 011a0: s_wait_dscnt 0x6
    dd 0xbf8700a1    ; 011a4: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x060c0f06    ; 011a8: v_add_f32_e32 v6, v6, v7
    dd 0xbfc60005    ; 011ac: s_wait_dscnt 0x5
    dd 0x060c1106    ; 011b0: v_add_f32_e32 v6, v6, v8
    dd 0xbfc60004    ; 011b4: s_wait_dscnt 0x4
    dd 0xbf8700a1    ; 011b8: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x060c1306    ; 011bc: v_add_f32_e32 v6, v6, v9
    dd 0xbfc60003    ; 011c0: s_wait_dscnt 0x3
    dd 0x060c1506    ; 011c4: v_add_f32_e32 v6, v6, v10
    dd 0xbfc60002    ; 011c8: s_wait_dscnt 0x2
    dd 0xbf8700a1    ; 011cc: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x060c1706    ; 011d0: v_add_f32_e32 v6, v6, v11
    dd 0xbfc60001    ; 011d4: s_wait_dscnt 0x1
    dd 0x060c1906    ; 011d8: v_add_f32_e32 v6, v6, v12
    dd 0xbfc60000    ; 011dc: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 011e0: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870091    ; 011e4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06060706    ; 011e8: v_add_f32_e32 v3, v6, v3
    dd 0xd6fc7c06, 0x040c783c    ; 011ec: v_div_scale_f32 v6, null, s60, s60, v3
    dd 0xd6fc6a07, 0x040c7903    ; 011f4: v_div_scale_f32 v7, vcc_lo, v3, s60, v3
    dd 0xbf8702a2    ; 011fc: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(TRANS32_DEP_1)
    dd 0x7e105506    ; 01200: v_rcp_f32_e32 v8, v6
    dd 0x7e000000    ; 01204: v_nop
    dd 0xd6130009, 0x23ca1106    ; 01208: v_fma_f32 v9, -v6, v8, 1.0
    dd 0xbf870091    ; 01210: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x56101109    ; 01214: v_fmac_f32_e32 v8, v9, v8
    dd 0x10121107    ; 01218: v_mul_f32_e32 v9, v7, v8
    dd 0xbf870091    ; 0121c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd613000a, 0x241e1306    ; 01220: v_fma_f32 v10, -v6, v9, v7
    dd 0x5612110a    ; 01228: v_fmac_f32_e32 v9, v10, v8
    dd 0xbf870091    ; 0122c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6130006, 0x241e1306    ; 01230: v_fma_f32 v6, -v6, v9, v7
    dd 0xd6370006, 0x04261106    ; 01238: v_div_fmas_f32 v6, v6, v8, v9
    dd 0xbf870091    ; 01240: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6270006, 0x040c7906    ; 01244: v_div_fixup_f32 v6, v6, s60, v3
    dd 0xd5010006, 0x00020706    ; 0124c: v_cndmask_b32_e64 v6, v6, v3, s0
    dd 0xbe82007e    ; 01254: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 01258: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d3c0cff, 0x41a00000    ; 0125c: v_cmpx_nlt_f32_e32 0x41a00000, v6
    dd 0xbfa50050    ; 01264: s_cbranch_execz 80
    dd 0xd5080103, 0x0201ff06, 0xbfb8aa3b    ; 01268: v_mul_f32_e64 v3, |v6|, 0xbfb8aa3b
    dd 0xd41b016a, 0x0201ff06, 0x42ce8ed0    ; 01274: v_cmp_ngt_f32_e64 vcc_lo, |v6|, 0x42ce8ed0
    dd 0xd41e0101, 0x0201ff06, 0xc2b17218    ; 01280: v_cmp_nlt_f32_e64 s1, |v6|, 0xc2b17218
    dd 0xbf870123    ; 0128c: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x7e104703    ; 01290: v_rndne_f32_e32 v8, v3
    dd 0xd6130109, 0x840dff06, 0xbfb8aa3b    ; 01294: v_fma_f32 v9, |v6|, 0xbfb8aa3b, -v3
    dd 0x08061103    ; 012a0: v_sub_f32_e32 v3, v3, v8
    dd 0xbf870122    ; 012a4: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xd6130109, 0x0425ff06, 0xb2a5705f    ; 012a8: v_fma_f32 v9, |v6|, 0xb2a5705f, v9
    dd 0x7e101108    ; 012b4: v_cvt_i32_f32_e32 v8, v8
    dd 0x06061303    ; 012b8: v_add_f32_e32 v3, v3, v9
    dd 0xbf8702a1    ; 012bc: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(TRANS32_DEP_1)
    dd 0x7e064b03    ; 012c0: v_exp_f32_e32 v3, v3
    dd 0x7e000000    ; 012c4: v_nop
    dd 0xd71c0003, 0x02021103    ; 012c8: v_ldexp_f32 v3, v3, v8
    dd 0xbf870091    ; 012d0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x02060680    ; 012d4: v_cndmask_b32_e32 v3, 0, v3, vcc_lo
    dd 0xd5010003, 0x000606ff, 0x7f800000    ; 012d8: v_cndmask_b32_e64 v3, 0x7f800000, v3, s1
    dd 0xbe81007e    ; 012e4: s_mov_b32 s1, exec_lo
    dd 0xbf870001    ; 012e8: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d3606ff, 0x3c23d70a    ; 012ec: v_cmpx_ngt_f32_e32 0x3c23d70a, v3
    dd 0x8d01017e    ; 012f4: s_xor_b32 s1, exec_lo, s1
    dd 0xbfa5001e    ; 012f8: s_cbranch_execz 30
    dd 0x060e06f2    ; 012fc: v_add_f32_e32 v7, 1.0, v3
    dd 0xbf870131    ; 01300: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0x7c280eff, 0x00800000    ; 01304: v_cmp_gt_f32_e32 vcc_lo, 0x800000, v7
    dd 0xd5010008, 0x01a94080    ; 0130c: v_cndmask_b32_e64 v8, 0, 32, vcc_lo
    dd 0xd5010009, 0x01a9fe80, 0x41b17218    ; 01314: v_cndmask_b32_e64 v9, 0, 0x41b17218, vcc_lo
    dd 0xd71c0007, 0x02021107    ; 01320: v_ldexp_f32 v7, v7, v8
    dd 0xbf8702a1    ; 01328: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(TRANS32_DEP_1)
    dd 0x7e0e4f07    ; 0132c: v_log_f32_e32 v7, v7
    dd 0x7e000000    ; 01330: v_nop
    dd 0x10100eff, 0x3f317217    ; 01334: v_mul_f32_e32 v8, 0x3f317217, v7
    dd 0xd411016a, 0x0201ff07, 0x7f800000    ; 0133c: v_cmp_lt_f32_e64 vcc_lo, |v7|, 0x7f800000
    dd 0xbf870092    ; 01348: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd613000a, 0x8421ff07, 0x3f317217    ; 0134c: v_fma_f32 v10, v7, 0x3f317217, -v8
    dd 0x58141507, 0x3377d1cf    ; 01358: v_fmamk_f32 v10, v7, 0x3377d1cf, v10
    dd 0xbf870091    ; 01360: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06101508    ; 01364: v_add_f32_e32 v8, v8, v10
    dd 0x020e1107    ; 01368: v_cndmask_b32_e32 v7, v7, v8, vcc_lo
    dd 0xbf870001    ; 0136c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x080e1307    ; 01370: v_sub_f32_e32 v7, v7, v9
    dd 0xbe813001    ; 01374: s_and_not1_saveexec_b32 s1, s1
    dd 0x100e06ff, 0xbeaaaaab    ; 01378: v_mul_f32_e32 v7, 0xbeaaaaab, v3
    dd 0xbf870091    ; 01380: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x060e0ef0    ; 01384: v_add_f32_e32 v7, 0.5, v7
    dd 0x100e0f03    ; 01388: v_mul_f32_e32 v7, v3, v7
    dd 0xbf870091    ; 0138c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x080e0ef2    ; 01390: v_sub_f32_e32 v7, 1.0, v7
    dd 0x100e0f03    ; 01394: v_mul_f32_e32 v7, v3, v7
    dd 0x8c7e017e    ; 01398: s_or_b32 exec_lo, exec_lo, s1
    dd 0x2c060c80    ; 0139c: v_max_num_f32_e32 v3, 0, v6
    dd 0xbf870001    ; 013a0: s_delay_alu instid0(VALU_DEP_1)
    dd 0x060c0f03    ; 013a4: v_add_f32_e32 v6, v3, v7
    dd 0x8c7e027e    ; 013a8: s_or_b32 exec_lo, exec_lo, s2
    dd 0xd6fa0008, 0x02003b04    ; 013ac: v_mad_nc_u64_u32 v[8:9], v4, s29, 0
    dd 0x3406049f    ; 013b4: v_ashrrev_i32_e32 v3, 31, v2
    dd 0xbf870223    ; 013b8: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0x7c280cff, 0x0f800000    ; 013bc: v_cmp_gt_f32_e32 vcc_lo, 0xf800000, v6
    dd 0x100e0cff, 0x4f800000    ; 013c4: v_mul_f32_e32 v7, 0x4f800000, v6
    dd 0xd6350009, 0x04243b05    ; 013cc: v_mad_u32 v9, v5, s29, v9
    dd 0xbf870092    ; 013d4: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x020a0f06    ; 013d8: v_cndmask_b32_e32 v5, v6, v7, vcc_lo
    dd 0x7e146705    ; 013dc: v_sqrt_f32_e32 v10, v5
    dd 0xd47e0001, 0x0201ff05, 0x00000260    ; 013e0: v_cmp_class_f32_e64 s1, v5, 0x260
    dd 0xbf870093    ; 013ec: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6520006, 0x00a90508    ; 013f0: v_lshl_add_u64 v[6:7], v[8:9], 2, s[42:43]
    dd 0xd6520002, 0x04190502    ; 013f8: v_lshl_add_u64 v[2:3], v[2:3], 2, v[6:7]
    dd 0xbf870095    ; 01400: s_delay_alu instid0(TRANS32_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf4100c1, 0x000a0081, 0x07000a06    ; 01404: v_dual_add_nc_u32 v6, -1, v10 :: v_dual_add_nc_u32 v7, 1, v10
    dd 0xcf4d3106, 0x050a1307, 0x09050a08    ; 01410: v_dual_fma_f32 v8, -v6, v10, v5 :: v_dual_fma_f32 v9, -v7, v10, v5
    dd 0xbf870111    ; 0141c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd4160002, 0x02021080    ; 01420: v_cmp_ge_f32_e64 s2, 0, v8
    dd 0xd4110003, 0x02021280    ; 01428: v_cmp_lt_f32_e64 s3, 0, v9
    dd 0xbf870092    ; 01430: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010006, 0x000a0d0a    ; 01434: v_cndmask_b32_e64 v6, v10, v6, s2
    dd 0xd5010006, 0x000e0f06    ; 0143c: v_cndmask_b32_e64 v6, v6, v7, s3
    dd 0xbf870091    ; 01444: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x100e0cff, 0x37800000    ; 01448: v_mul_f32_e32 v7, 0x37800000, v6
    dd 0x020c0f06    ; 01450: v_cndmask_b32_e32 v6, v6, v7, vcc_lo
    dd 0xbf870001    ; 01454: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd5010005, 0x00060b06    ; 01458: v_cndmask_b32_e64 v5, v6, v5, s1
    dd 0xbf880f9f    ; 01460: s_wait_alu depctr_va_vdst(0)
    dd 0xee06807c, 0x02880000, 0x00008002    ; 01464: global_store_b32 v[2:3], v5, off offset:128 scope:SCOPE_DEV
    dd 0xbfc50000    ; 01470: s_wait_xcnt 0x0
    dd 0x8c7e047e    ; 01474: s_or_b32 exec_lo, exec_lo, s4
    dd 0x4a080888    ; 01478: v_add_nc_u32_e32 v4, 8, v4
    dd 0xbe84007e    ; 0147c: s_mov_b32 s4, exec_lo
    dd 0xbf870001    ; 01480: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d88081c    ; 01484: v_cmpx_gt_i32_e32 s28, v4
    dd 0xbfa501aa    ; 01488: s_cbranch_execz 426
    dd 0x160c6eff, 0x000000c4    ; 0148c: v_mul_u32_u24_e32 v6, 0xc4, v55
    dd 0xbf88ff83    ; 01494: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf59009f, 0x0004003e, 0x02000105    ; 01498: v_dual_ashrrev_i32 v5, 31, v4 :: v_dual_add_nc_u32 v2, s62, v1
    dd 0xbe85007e    ; 014a4: s_mov_b32 s5, exec_lo
    dd 0xbf870001    ; 014a8: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d88041d    ; 014ac: v_cmpx_gt_i32_e32 s29, v2
    dd 0xbfa500cb    ; 014b0: s_cbranch_execz 203
    dd 0xd6460003, 0x04190501    ; 014b4: v_lshl_add_u32 v3, v1, 2, v6
    dd 0xbf880f9f    ; 014bc: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d80620, 0x07000003    ; 014c0: ds_load_b32 v7, v3 offset:1568
    dd 0xd8d81260, 0x08000003    ; 014c8: ds_load_b32 v8, v3 offset:4704
    dd 0xd8d81ea0, 0x09000003    ; 014d0: ds_load_b32 v9, v3 offset:7840
    dd 0xd8d82ae0, 0x0a000003    ; 014d8: ds_load_b32 v10, v3 offset:10976
    dd 0xd8d83720, 0x0b000003    ; 014e0: ds_load_b32 v11, v3 offset:14112
    dd 0xd8d84360, 0x0c000003    ; 014e8: ds_load_b32 v12, v3 offset:17248
    dd 0xd8d84fa0, 0x0d000003    ; 014f0: ds_load_b32 v13, v3 offset:20384
    dd 0xbf88ff83    ; 014f8: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd8d85be0, 0x03000003    ; 014fc: ds_load_b32 v3, v3 offset:23520
    dd 0xbfc60007    ; 01504: s_wait_dscnt 0x7
    dd 0x060e0e80    ; 01508: v_add_f32_e32 v7, 0, v7
    dd 0xbfc60006    ; 0150c: s_wait_dscnt 0x6
    dd 0xbf8700a1    ; 01510: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x060e1107    ; 01514: v_add_f32_e32 v7, v7, v8
    dd 0xbfc60005    ; 01518: s_wait_dscnt 0x5
    dd 0x060e1307    ; 0151c: v_add_f32_e32 v7, v7, v9
    dd 0xbfc60004    ; 01520: s_wait_dscnt 0x4
    dd 0xbf8700a1    ; 01524: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x060e1507    ; 01528: v_add_f32_e32 v7, v7, v10
    dd 0xbfc60003    ; 0152c: s_wait_dscnt 0x3
    dd 0x060e1707    ; 01530: v_add_f32_e32 v7, v7, v11
    dd 0xbfc60002    ; 01534: s_wait_dscnt 0x2
    dd 0xbf8700a1    ; 01538: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x060e1907    ; 0153c: v_add_f32_e32 v7, v7, v12
    dd 0xbfc60001    ; 01540: s_wait_dscnt 0x1
    dd 0x060e1b07    ; 01544: v_add_f32_e32 v7, v7, v13
    dd 0xbfc60000    ; 01548: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 0154c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870091    ; 01550: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06060707    ; 01554: v_add_f32_e32 v3, v7, v3
    dd 0xd6fc7c07, 0x040c783c    ; 01558: v_div_scale_f32 v7, null, s60, s60, v3
    dd 0xd6fc6a08, 0x040c7903    ; 01560: v_div_scale_f32 v8, vcc_lo, v3, s60, v3
    dd 0xbf8702a2    ; 01568: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(TRANS32_DEP_1)
    dd 0x7e125507    ; 0156c: v_rcp_f32_e32 v9, v7
    dd 0x7e000000    ; 01570: v_nop
    dd 0xd613000a, 0x23ca1307    ; 01574: v_fma_f32 v10, -v7, v9, 1.0
    dd 0xbf870091    ; 0157c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x5612130a    ; 01580: v_fmac_f32_e32 v9, v10, v9
    dd 0x10141308    ; 01584: v_mul_f32_e32 v10, v8, v9
    dd 0xbf870091    ; 01588: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd613000b, 0x24221507    ; 0158c: v_fma_f32 v11, -v7, v10, v8
    dd 0x5614130b    ; 01594: v_fmac_f32_e32 v10, v11, v9
    dd 0xbf870091    ; 01598: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6130007, 0x24221507    ; 0159c: v_fma_f32 v7, -v7, v10, v8
    dd 0xd6370007, 0x042a1307    ; 015a4: v_div_fmas_f32 v7, v7, v9, v10
    dd 0xbf870091    ; 015ac: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6270007, 0x040c7907    ; 015b0: v_div_fixup_f32 v7, v7, s60, v3
    dd 0xd5010007, 0x00020707    ; 015b8: v_cndmask_b32_e64 v7, v7, v3, s0
    dd 0xbe82007e    ; 015c0: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 015c4: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d3c0eff, 0x41a00000    ; 015c8: v_cmpx_nlt_f32_e32 0x41a00000, v7
    dd 0xbfa50050    ; 015d0: s_cbranch_execz 80
    dd 0xd5080103, 0x0201ff07, 0xbfb8aa3b    ; 015d4: v_mul_f32_e64 v3, |v7|, 0xbfb8aa3b
    dd 0xd41b016a, 0x0201ff07, 0x42ce8ed0    ; 015e0: v_cmp_ngt_f32_e64 vcc_lo, |v7|, 0x42ce8ed0
    dd 0xd41e0101, 0x0201ff07, 0xc2b17218    ; 015ec: v_cmp_nlt_f32_e64 s1, |v7|, 0xc2b17218
    dd 0xbf870123    ; 015f8: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x7e124703    ; 015fc: v_rndne_f32_e32 v9, v3
    dd 0xd613010a, 0x840dff07, 0xbfb8aa3b    ; 01600: v_fma_f32 v10, |v7|, 0xbfb8aa3b, -v3
    dd 0x08061303    ; 0160c: v_sub_f32_e32 v3, v3, v9
    dd 0xbf870122    ; 01610: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xd613010a, 0x0429ff07, 0xb2a5705f    ; 01614: v_fma_f32 v10, |v7|, 0xb2a5705f, v10
    dd 0x7e121109    ; 01620: v_cvt_i32_f32_e32 v9, v9
    dd 0x06061503    ; 01624: v_add_f32_e32 v3, v3, v10
    dd 0xbf8702a1    ; 01628: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(TRANS32_DEP_1)
    dd 0x7e064b03    ; 0162c: v_exp_f32_e32 v3, v3
    dd 0x7e000000    ; 01630: v_nop
    dd 0xd71c0003, 0x02021303    ; 01634: v_ldexp_f32 v3, v3, v9
    dd 0xbf870091    ; 0163c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x02060680    ; 01640: v_cndmask_b32_e32 v3, 0, v3, vcc_lo
    dd 0xd5010003, 0x000606ff, 0x7f800000    ; 01644: v_cndmask_b32_e64 v3, 0x7f800000, v3, s1
    dd 0xbe81007e    ; 01650: s_mov_b32 s1, exec_lo
    dd 0xbf870001    ; 01654: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d3606ff, 0x3c23d70a    ; 01658: v_cmpx_ngt_f32_e32 0x3c23d70a, v3
    dd 0x8d01017e    ; 01660: s_xor_b32 s1, exec_lo, s1
    dd 0xbfa5001e    ; 01664: s_cbranch_execz 30
    dd 0x061006f2    ; 01668: v_add_f32_e32 v8, 1.0, v3
    dd 0xbf870131    ; 0166c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0x7c2810ff, 0x00800000    ; 01670: v_cmp_gt_f32_e32 vcc_lo, 0x800000, v8
    dd 0xd5010009, 0x01a94080    ; 01678: v_cndmask_b32_e64 v9, 0, 32, vcc_lo
    dd 0xd501000a, 0x01a9fe80, 0x41b17218    ; 01680: v_cndmask_b32_e64 v10, 0, 0x41b17218, vcc_lo
    dd 0xd71c0008, 0x02021308    ; 0168c: v_ldexp_f32 v8, v8, v9
    dd 0xbf8702a1    ; 01694: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(TRANS32_DEP_1)
    dd 0x7e104f08    ; 01698: v_log_f32_e32 v8, v8
    dd 0x7e000000    ; 0169c: v_nop
    dd 0x101210ff, 0x3f317217    ; 016a0: v_mul_f32_e32 v9, 0x3f317217, v8
    dd 0xd411016a, 0x0201ff08, 0x7f800000    ; 016a8: v_cmp_lt_f32_e64 vcc_lo, |v8|, 0x7f800000
    dd 0xbf870092    ; 016b4: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd613000b, 0x8425ff08, 0x3f317217    ; 016b8: v_fma_f32 v11, v8, 0x3f317217, -v9
    dd 0x58161708, 0x3377d1cf    ; 016c4: v_fmamk_f32 v11, v8, 0x3377d1cf, v11
    dd 0xbf870091    ; 016cc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06121709    ; 016d0: v_add_f32_e32 v9, v9, v11
    dd 0x02101308    ; 016d4: v_cndmask_b32_e32 v8, v8, v9, vcc_lo
    dd 0xbf870001    ; 016d8: s_delay_alu instid0(VALU_DEP_1)
    dd 0x08101508    ; 016dc: v_sub_f32_e32 v8, v8, v10
    dd 0xbe813001    ; 016e0: s_and_not1_saveexec_b32 s1, s1
    dd 0x101006ff, 0xbeaaaaab    ; 016e4: v_mul_f32_e32 v8, 0xbeaaaaab, v3
    dd 0xbf870091    ; 016ec: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x061010f0    ; 016f0: v_add_f32_e32 v8, 0.5, v8
    dd 0x10101103    ; 016f4: v_mul_f32_e32 v8, v3, v8
    dd 0xbf870091    ; 016f8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x081010f2    ; 016fc: v_sub_f32_e32 v8, 1.0, v8
    dd 0x10101103    ; 01700: v_mul_f32_e32 v8, v3, v8
    dd 0x8c7e017e    ; 01704: s_or_b32 exec_lo, exec_lo, s1
    dd 0x2c060e80    ; 01708: v_max_num_f32_e32 v3, 0, v7
    dd 0xbf870001    ; 0170c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x060e1103    ; 01710: v_add_f32_e32 v7, v3, v8
    dd 0x8c7e027e    ; 01714: s_or_b32 exec_lo, exec_lo, s2
    dd 0xd6fa0008, 0x02003b04    ; 01718: v_mad_nc_u64_u32 v[8:9], v4, s29, 0
    dd 0x3406049f    ; 01720: v_ashrrev_i32_e32 v3, 31, v2
    dd 0xbf870223    ; 01724: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0x7c280eff, 0x0f800000    ; 01728: v_cmp_gt_f32_e32 vcc_lo, 0xf800000, v7
    dd 0x10140eff, 0x4f800000    ; 01730: v_mul_f32_e32 v10, 0x4f800000, v7
    dd 0xd6350009, 0x04243b05    ; 01738: v_mad_u32 v9, v5, s29, v9
    dd 0xbf870092    ; 01740: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x020e1507    ; 01744: v_cndmask_b32_e32 v7, v7, v10, vcc_lo
    dd 0x7e146707    ; 01748: v_sqrt_f32_e32 v10, v7
    dd 0xd47e0001, 0x0201ff07, 0x00000260    ; 0174c: v_cmp_class_f32_e64 s1, v7, 0x260
    dd 0xbf870093    ; 01758: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6520008, 0x00a90508    ; 0175c: v_lshl_add_u64 v[8:9], v[8:9], 2, s[42:43]
    dd 0xd6520008, 0x04210502    ; 01764: v_lshl_add_u64 v[8:9], v[2:3], 2, v[8:9]
    dd 0xbf870095    ; 0176c: s_delay_alu instid0(TRANS32_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf4100c1, 0x000a0081, 0x0b000a03    ; 01770: v_dual_add_nc_u32 v3, -1, v10 :: v_dual_add_nc_u32 v11, 1, v10
    dd 0xd613000c, 0x241e1503    ; 0177c: v_fma_f32 v12, -v3, v10, v7
    dd 0xbf870112    ; 01784: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd613000d, 0x241e150b    ; 01788: v_fma_f32 v13, -v11, v10, v7
    dd 0xd4160002, 0x02021880    ; 01790: v_cmp_ge_f32_e64 s2, 0, v12
    dd 0xbf870112    ; 01798: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd4110003, 0x02021a80    ; 0179c: v_cmp_lt_f32_e64 s3, 0, v13
    dd 0xd5010003, 0x000a070a    ; 017a4: v_cndmask_b32_e64 v3, v10, v3, s2
    dd 0xbf870091    ; 017ac: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010003, 0x000e1703    ; 017b0: v_cndmask_b32_e64 v3, v3, v11, s3
    dd 0x101406ff, 0x37800000    ; 017b8: v_mul_f32_e32 v10, 0x37800000, v3
    dd 0xbf870091    ; 017c0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x02061503    ; 017c4: v_cndmask_b32_e32 v3, v3, v10, vcc_lo
    dd 0xd5010003, 0x00060f03    ; 017c8: v_cndmask_b32_e64 v3, v3, v7, s1
    dd 0xbf880f9f    ; 017d0: s_wait_alu depctr_va_vdst(0)
    dd 0xee06807c, 0x01880000, 0x00000008    ; 017d4: global_store_b32 v[8:9], v3, off scope:SCOPE_DEV
    dd 0xbfc50000    ; 017e0: s_wait_xcnt 0x0
    dd 0x8c7e057e    ; 017e4: s_or_b32 exec_lo, exec_lo, s5
    dd 0x7c980290    ; 017e8: v_cmp_gt_u32_e32 vcc_lo, 16, v1
    dd 0x8b7e6a7e    ; 017ec: s_and_b32 exec_lo, exec_lo, vcc_lo
    dd 0xbfa500d0    ; 017f0: s_cbranch_execz 208
    dd 0xbf88ff83    ; 017f4: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a0604a0    ; 017f8: v_add_nc_u32_e32 v3, 32, v2
    dd 0xbf870001    ; 017fc: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7c88061d    ; 01800: v_cmp_gt_i32_e32 vcc_lo, s29, v3
    dd 0x8b7e6a7e    ; 01804: s_and_b32 exec_lo, exec_lo, vcc_lo
    dd 0xbfa500ca    ; 01808: s_cbranch_execz 202
    dd 0xd6460003, 0x04190501    ; 0180c: v_lshl_add_u32 v3, v1, 2, v6
    dd 0xbf880f9f    ; 01814: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d806a0, 0x06000003    ; 01818: ds_load_b32 v6, v3 offset:1696
    dd 0xd8d812e0, 0x07000003    ; 01820: ds_load_b32 v7, v3 offset:4832
    dd 0xd8d81f20, 0x08000003    ; 01828: ds_load_b32 v8, v3 offset:7968
    dd 0xd8d82b60, 0x09000003    ; 01830: ds_load_b32 v9, v3 offset:11104
    dd 0xd8d837a0, 0x0a000003    ; 01838: ds_load_b32 v10, v3 offset:14240
    dd 0xd8d843e0, 0x0b000003    ; 01840: ds_load_b32 v11, v3 offset:17376
    dd 0xd8d85020, 0x0c000003    ; 01848: ds_load_b32 v12, v3 offset:20512
    dd 0xbf88ff83    ; 01850: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd8d85c60, 0x03000003    ; 01854: ds_load_b32 v3, v3 offset:23648
    dd 0xbfc60007    ; 0185c: s_wait_dscnt 0x7
    dd 0x060c0c80    ; 01860: v_add_f32_e32 v6, 0, v6
    dd 0xbfc60006    ; 01864: s_wait_dscnt 0x6
    dd 0xbf8700a1    ; 01868: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x060c0f06    ; 0186c: v_add_f32_e32 v6, v6, v7
    dd 0xbfc60005    ; 01870: s_wait_dscnt 0x5
    dd 0x060c1106    ; 01874: v_add_f32_e32 v6, v6, v8
    dd 0xbfc60004    ; 01878: s_wait_dscnt 0x4
    dd 0xbf8700a1    ; 0187c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x060c1306    ; 01880: v_add_f32_e32 v6, v6, v9
    dd 0xbfc60003    ; 01884: s_wait_dscnt 0x3
    dd 0x060c1506    ; 01888: v_add_f32_e32 v6, v6, v10
    dd 0xbfc60002    ; 0188c: s_wait_dscnt 0x2
    dd 0xbf8700a1    ; 01890: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x060c1706    ; 01894: v_add_f32_e32 v6, v6, v11
    dd 0xbfc60001    ; 01898: s_wait_dscnt 0x1
    dd 0x060c1906    ; 0189c: v_add_f32_e32 v6, v6, v12
    dd 0xbfc60000    ; 018a0: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 018a4: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870091    ; 018a8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06060706    ; 018ac: v_add_f32_e32 v3, v6, v3
    dd 0xd6fc7c06, 0x040c783c    ; 018b0: v_div_scale_f32 v6, null, s60, s60, v3
    dd 0xd6fc6a07, 0x040c7903    ; 018b8: v_div_scale_f32 v7, vcc_lo, v3, s60, v3
    dd 0xbf8702a2    ; 018c0: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(TRANS32_DEP_1)
    dd 0x7e105506    ; 018c4: v_rcp_f32_e32 v8, v6
    dd 0x7e000000    ; 018c8: v_nop
    dd 0xd6130009, 0x23ca1106    ; 018cc: v_fma_f32 v9, -v6, v8, 1.0
    dd 0xbf870091    ; 018d4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x56101109    ; 018d8: v_fmac_f32_e32 v8, v9, v8
    dd 0x10121107    ; 018dc: v_mul_f32_e32 v9, v7, v8
    dd 0xbf870091    ; 018e0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd613000a, 0x241e1306    ; 018e4: v_fma_f32 v10, -v6, v9, v7
    dd 0x5612110a    ; 018ec: v_fmac_f32_e32 v9, v10, v8
    dd 0xbf870091    ; 018f0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6130006, 0x241e1306    ; 018f4: v_fma_f32 v6, -v6, v9, v7
    dd 0xd6370006, 0x04261106    ; 018fc: v_div_fmas_f32 v6, v6, v8, v9
    dd 0xbf870091    ; 01904: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6270006, 0x040c7906    ; 01908: v_div_fixup_f32 v6, v6, s60, v3
    dd 0xd5010006, 0x00020706    ; 01910: v_cndmask_b32_e64 v6, v6, v3, s0
    dd 0xbe81007e    ; 01918: s_mov_b32 s1, exec_lo
    dd 0xbf870001    ; 0191c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d3c0cff, 0x41a00000    ; 01920: v_cmpx_nlt_f32_e32 0x41a00000, v6
    dd 0xbfa50050    ; 01928: s_cbranch_execz 80
    dd 0xd5080103, 0x0201ff06, 0xbfb8aa3b    ; 0192c: v_mul_f32_e64 v3, |v6|, 0xbfb8aa3b
    dd 0xd41b016a, 0x0201ff06, 0x42ce8ed0    ; 01938: v_cmp_ngt_f32_e64 vcc_lo, |v6|, 0x42ce8ed0
    dd 0xd41e0100, 0x0201ff06, 0xc2b17218    ; 01944: v_cmp_nlt_f32_e64 s0, |v6|, 0xc2b17218
    dd 0xbf870123    ; 01950: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x7e104703    ; 01954: v_rndne_f32_e32 v8, v3
    dd 0xd6130109, 0x840dff06, 0xbfb8aa3b    ; 01958: v_fma_f32 v9, |v6|, 0xbfb8aa3b, -v3
    dd 0x08061103    ; 01964: v_sub_f32_e32 v3, v3, v8
    dd 0xbf870122    ; 01968: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xd6130109, 0x0425ff06, 0xb2a5705f    ; 0196c: v_fma_f32 v9, |v6|, 0xb2a5705f, v9
    dd 0x7e101108    ; 01978: v_cvt_i32_f32_e32 v8, v8
    dd 0x06061303    ; 0197c: v_add_f32_e32 v3, v3, v9
    dd 0xbf8702a1    ; 01980: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(TRANS32_DEP_1)
    dd 0x7e064b03    ; 01984: v_exp_f32_e32 v3, v3
    dd 0x7e000000    ; 01988: v_nop
    dd 0xd71c0003, 0x02021103    ; 0198c: v_ldexp_f32 v3, v3, v8
    dd 0xbf870091    ; 01994: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x02060680    ; 01998: v_cndmask_b32_e32 v3, 0, v3, vcc_lo
    dd 0xd5010003, 0x000206ff, 0x7f800000    ; 0199c: v_cndmask_b32_e64 v3, 0x7f800000, v3, s0
    dd 0xbe80007e    ; 019a8: s_mov_b32 s0, exec_lo
    dd 0xbf870001    ; 019ac: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d3606ff, 0x3c23d70a    ; 019b0: v_cmpx_ngt_f32_e32 0x3c23d70a, v3
    dd 0x8d00007e    ; 019b8: s_xor_b32 s0, exec_lo, s0
    dd 0xbfa5001e    ; 019bc: s_cbranch_execz 30
    dd 0x060e06f2    ; 019c0: v_add_f32_e32 v7, 1.0, v3
    dd 0xbf870131    ; 019c4: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0x7c280eff, 0x00800000    ; 019c8: v_cmp_gt_f32_e32 vcc_lo, 0x800000, v7
    dd 0xd5010008, 0x01a94080    ; 019d0: v_cndmask_b32_e64 v8, 0, 32, vcc_lo
    dd 0xd5010009, 0x01a9fe80, 0x41b17218    ; 019d8: v_cndmask_b32_e64 v9, 0, 0x41b17218, vcc_lo
    dd 0xd71c0007, 0x02021107    ; 019e4: v_ldexp_f32 v7, v7, v8
    dd 0xbf8702a1    ; 019ec: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(TRANS32_DEP_1)
    dd 0x7e0e4f07    ; 019f0: v_log_f32_e32 v7, v7
    dd 0x7e000000    ; 019f4: v_nop
    dd 0x10100eff, 0x3f317217    ; 019f8: v_mul_f32_e32 v8, 0x3f317217, v7
    dd 0xd411016a, 0x0201ff07, 0x7f800000    ; 01a00: v_cmp_lt_f32_e64 vcc_lo, |v7|, 0x7f800000
    dd 0xbf870092    ; 01a0c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd613000a, 0x8421ff07, 0x3f317217    ; 01a10: v_fma_f32 v10, v7, 0x3f317217, -v8
    dd 0x58141507, 0x3377d1cf    ; 01a1c: v_fmamk_f32 v10, v7, 0x3377d1cf, v10
    dd 0xbf870091    ; 01a24: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06101508    ; 01a28: v_add_f32_e32 v8, v8, v10
    dd 0x020e1107    ; 01a2c: v_cndmask_b32_e32 v7, v7, v8, vcc_lo
    dd 0xbf870001    ; 01a30: s_delay_alu instid0(VALU_DEP_1)
    dd 0x080e1307    ; 01a34: v_sub_f32_e32 v7, v7, v9
    dd 0xbe803000    ; 01a38: s_and_not1_saveexec_b32 s0, s0
    dd 0x100e06ff, 0xbeaaaaab    ; 01a3c: v_mul_f32_e32 v7, 0xbeaaaaab, v3
    dd 0xbf870091    ; 01a44: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x060e0ef0    ; 01a48: v_add_f32_e32 v7, 0.5, v7
    dd 0x100e0f03    ; 01a4c: v_mul_f32_e32 v7, v3, v7
    dd 0xbf870091    ; 01a50: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x080e0ef2    ; 01a54: v_sub_f32_e32 v7, 1.0, v7
    dd 0x100e0f03    ; 01a58: v_mul_f32_e32 v7, v3, v7
    dd 0x8c7e007e    ; 01a5c: s_or_b32 exec_lo, exec_lo, s0
    dd 0x2c060c80    ; 01a60: v_max_num_f32_e32 v3, 0, v6
    dd 0xbf870001    ; 01a64: s_delay_alu instid0(VALU_DEP_1)
    dd 0x060c0f03    ; 01a68: v_add_f32_e32 v6, v3, v7
    dd 0x8c7e017e    ; 01a6c: s_or_b32 exec_lo, exec_lo, s1
    dd 0xd6fa0008, 0x02003b04    ; 01a70: v_mad_nc_u64_u32 v[8:9], v4, s29, 0
    dd 0x3406049f    ; 01a78: v_ashrrev_i32_e32 v3, 31, v2
    dd 0xbf870223    ; 01a7c: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0x7c280cff, 0x0f800000    ; 01a80: v_cmp_gt_f32_e32 vcc_lo, 0xf800000, v6
    dd 0x10080cff, 0x4f800000    ; 01a88: v_mul_f32_e32 v4, 0x4f800000, v6
    dd 0xd6350009, 0x04243b05    ; 01a90: v_mad_u32 v9, v5, s29, v9
    dd 0xbf870092    ; 01a98: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x020c0906    ; 01a9c: v_cndmask_b32_e32 v6, v6, v4, vcc_lo
    dd 0x7e0e6706    ; 01aa0: v_sqrt_f32_e32 v7, v6
    dd 0xd47e0000, 0x0201ff06, 0x00000260    ; 01aa4: v_cmp_class_f32_e64 s0, v6, 0x260
    dd 0xbf870093    ; 01ab0: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6520004, 0x00a90508    ; 01ab4: v_lshl_add_u64 v[4:5], v[8:9], 2, s[42:43]
    dd 0xd6520002, 0x04110502    ; 01abc: v_lshl_add_u64 v[2:3], v[2:3], 2, v[4:5]
    dd 0xbf870095    ; 01ac4: s_delay_alu instid0(TRANS32_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf4100c1, 0x00070081, 0x05000704    ; 01ac8: v_dual_add_nc_u32 v4, -1, v7 :: v_dual_add_nc_u32 v5, 1, v7
    dd 0xcf4d3104, 0x06071305, 0x09060708    ; 01ad4: v_dual_fma_f32 v8, -v4, v7, v6 :: v_dual_fma_f32 v9, -v5, v7, v6
    dd 0xbf870111    ; 01ae0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd4160001, 0x02021080    ; 01ae4: v_cmp_ge_f32_e64 s1, 0, v8
    dd 0xd4110002, 0x02021280    ; 01aec: v_cmp_lt_f32_e64 s2, 0, v9
    dd 0xbf870092    ; 01af4: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010004, 0x00060907    ; 01af8: v_cndmask_b32_e64 v4, v7, v4, s1
    dd 0xd5010004, 0x000a0b04    ; 01b00: v_cndmask_b32_e64 v4, v4, v5, s2
    dd 0xbf870091    ; 01b08: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x100a08ff, 0x37800000    ; 01b0c: v_mul_f32_e32 v5, 0x37800000, v4
    dd 0x02080b04    ; 01b14: v_cndmask_b32_e32 v4, v4, v5, vcc_lo
    dd 0xbf870001    ; 01b18: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd5010004, 0x00020d04    ; 01b1c: v_cndmask_b32_e64 v4, v4, v6, s0
    dd 0xbf880f9f    ; 01b24: s_wait_alu depctr_va_vdst(0)
    dd 0xee06807c, 0x02080000, 0x00008002    ; 01b28: global_store_b32 v[2:3], v4, off offset:128 scope:SCOPE_DEV
    dd 0xbfc50000    ; 01b34: s_wait_xcnt 0x0
    dd 0x8c7e047e    ; 01b38: s_or_b32 exec_lo, exec_lo, s4
    dd 0xbfc10000    ; 01b3c: s_wait_storecnt 0x0
    dd 0xbe804ec1    ; 01b40: s_barrier_signal -1
    dd 0xd44a0000, 0x02020080    ; 01b44: v_cmp_eq_u32_e64 s0, 0, v0
    dd 0xbf94ffff    ; 01b4c: s_barrier_wait 0xffff
    dd 0xbe812000    ; 01b50: s_and_saveexec_b32 s1, s0
    dd 0xbfa5002b    ; 01b54: s_cbranch_execz 43
    dd 0x863b9f3a    ; 01b58: s_ashr_i32 s59, s58, 31
    dd 0xbe84007e    ; 01b5c: s_mov_b32 s4, exec_lo
    dd 0xbf88ff83    ; 01b60: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd71f0002, 0x0201007e    ; 01b64: v_mbcnt_lo_u32_b32 v2, exec_lo, 0
    dd 0x8482823a    ; 01b6c: s_lshl_b64 s[2:3], s[58:59], 2
    dd 0xbf8700a9    ; 01b70: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xa982022c    ; 01b74: s_add_nc_u64 s[2:3], s[44:45], s[2:3]
    dd 0xbe85007e    ; 01b78: s_mov_b32 s5, exec_lo
    dd 0x7d940480    ; 01b7c: v_cmpx_eq_u32_e32 0, v2
    dd 0xbfa50008    ; 01b80: s_cbranch_execz 8
    dd 0x7e060280    ; 01b84: v_mov_b32_e32 v3, 0
    dd 0xbe841804    ; 01b88: s_bcnt1_i32_b32 s4, s4
    dd 0xbf870009    ; 01b8c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x7e080204    ; 01b90: v_mov_b32_e32 v4, s4
    dd 0xbf880f9f    ; 01b94: s_wait_alu depctr_va_vdst(0)
    dd 0xee0d4002, 0x02180003, 0x00000403    ; 01b98: global_atomic_add_u32 v3, v3, v4, s[2:3] offset:4 th:TH_ATOMIC_RETURN scope:SCOPE_DEV
    dd 0xbfc50000    ; 01ba4: s_wait_xcnt 0x0
    dd 0x8c7e057e    ; 01ba8: s_or_b32 exec_lo, exec_lo, s5
    dd 0xbfc00000    ; 01bac: s_wait_loadcnt 0x0
    dd 0x7e080503    ; 01bb0: v_readfirstlane_b32 s4, v3
    dd 0xbf88ff83    ; 01bb4: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e0602ff, 0x00044000    ; 01bb8: v_mov_b32_e32 v3, 0x44000
    dd 0x8143c143    ; 01bc0: s_add_co_i32 s67, s67, -1
    dd 0x4a040404    ; 01bc4: v_add_nc_u32_e32 v2, s4, v2
    dd 0xbf870001    ; 01bc8: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7c940443    ; 01bcc: v_cmp_eq_u32_e32 vcc_lo, s67, v2
    dd 0xd5010002, 0x01a90280    ; 01bd0: v_cndmask_b32_e64 v2, 0, 1, vcc_lo
    dd 0xbf880f9f    ; 01bd8: s_wait_alu depctr_va_vdst(0)
    dd 0xd8340000, 0x00000203    ; 01bdc: ds_store_b32 v3, v2
    dd 0x8b7e6a7e    ; 01be4: s_and_b32 exec_lo, exec_lo, vcc_lo
    dd 0xbfa50006    ; 01be8: s_cbranch_execz 6
    dd 0xbf88ff83    ; 01bec: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e040280    ; 01bf0: v_mov_b32_e32 v2, 0
    dd 0xbf880f9f    ; 01bf4: s_wait_alu depctr_va_vdst(0)
    dd 0xee068002, 0x01080000, 0x00000402    ; 01bf8: global_store_b32 v2, v2, s[2:3] offset:4 scope:SCOPE_DEV
    dd 0xbfc50000    ; 01c04: s_wait_xcnt 0x0
    dd 0x8c7e017e    ; 01c08: s_or_b32 exec_lo, exec_lo, s1
    dd 0xbfc90000    ; 01c0c: s_wait_storecnt_dscnt 0x0
    dd 0xbe804ec1    ; 01c10: s_barrier_signal -1
    dd 0xbf88ff83    ; 01c14: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e0402ff, 0x00044000    ; 01c18: v_mov_b32_e32 v2, 0x44000
    dd 0xbf94ffff    ; 01c20: s_barrier_wait 0xffff
    dd 0xbf880f9f    ; 01c24: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d80000, 0x02000002    ; 01c28: ds_load_b32 v2, v2
    dd 0xbfc60000    ; 01c30: s_wait_dscnt 0x0
    dd 0x7c940480    ; 01c34: v_cmp_eq_u32_e32 vcc_lo, 0, v2
    dd 0xbfa41ce1    ; 01c38: s_cbranch_vccnz 7393
    dd 0xee0ac07c, 0x00040000, 0x00000000    ; 01c3c: global_inv scope:SCOPE_SE
    dd 0xbfc00000    ; 01c48: s_wait_loadcnt 0x0
    dd 0xbf08ff1c, 0x00000200    ; 01c4c: s_cmp_gt_u32 s28, 0x200
    dd 0x980180c1    ; 01c54: s_cselect_b32 s1, -1, 0
    dd 0xbf08ff42, 0x00000100    ; 01c58: s_cmp_gt_u32 s66, 0x100
    dd 0x980280c1    ; 01c60: s_cselect_b32 s2, -1, 0
    dd 0xbf870009    ; 01c64: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8c1a0201    ; 01c68: s_or_b32 s26, s1, s2
    dd 0xbf07ff1d, 0x00000180    ; 01c6c: s_cmp_lg_u32 s29, 0x180
    dd 0x981b80c1    ; 01c74: s_cselect_b32 s27, -1, 0
    dd 0xbf06ff1d, 0x00000180    ; 01c78: s_cmp_eq_u32 s29, 0x180
    dd 0x980180c1    ; 01c80: s_cselect_b32 s1, -1, 0
    dd 0xbf06861e    ; 01c84: s_cmp_eq_u32 s30, 6
    dd 0x980280c1    ; 01c88: s_cselect_b32 s2, -1, 0
    dd 0xbf8704d9    ; 01c8c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_4) | instid1(SALU_CYCLE_1)
    dd 0x8b010201    ; 01c90: s_and_b32 s1, s1, s2
    dd 0xbf06ff1d, 0x00000080    ; 01c94: s_cmp_eq_u32 s29, 0x80
    dd 0x980280c1    ; 01c9c: s_cselect_b32 s2, -1, 0
    dd 0xbf06831e    ; 01ca0: s_cmp_eq_u32 s30, 3
    dd 0x980380c1    ; 01ca4: s_cselect_b32 s3, -1, 0
    dd 0x8b020302    ; 01ca8: s_and_b32 s2, s2, s3
    dd 0xbf870499    ; 01cac: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8f240201    ; 01cb0: s_nor_b32 s36, s1, s2
    dd 0x8b6a247e    ; 01cb4: s_and_b32 vcc_lo, exec_lo, s36
    dd 0xbfa40377    ; 01cb8: s_cbranch_vccnz 887
    dd 0xee05c028, 0x0001001a, 0x00000001    ; 01cbc: global_load_b128 v[26:29], v1, s[40:41] scale_offset
    dd 0xcf452082, 0x00010088, 0x38543739    ; 01cc8: v_dual_lshlrev_b32 v57, 2, v1 :: v_dual_bitop2_b32 v56, 8, v55 bitop3:0x54
    dd 0x7e1e0280    ; 01cd4: v_mov_b32_e32 v15, 0
    dd 0xd4440002, 0x02026e41    ; 01cd8: v_cmp_gt_i32_e64 s2, s65, v55
    dd 0x8b6a1b7e    ; 01ce0: s_and_b32 vcc_lo, exec_lo, s27
    dd 0xd4440001, 0x02027041    ; 01ce4: v_cmp_gt_i32_e64 s1, s65, v56
    dd 0x303c7282    ; 01cec: v_lshlrev_b32_e32 v30, 2, v57
    dd 0xbfa30482    ; 01cf0: s_cbranch_vccz 1154
    dd 0xbf88ff83    ; 01cf4: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf249080, 0x02370080, 0x03013802    ; 01cf8: v_dual_cndmask_b32 v2, 0, v55, s2 :: v_dual_cndmask_b32 v3, 0, v56, s1
    dd 0xbe980080    ; 01d04: s_mov_b32 s24, 0
    dd 0xbf870111    ; 01d08: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xca20010f, 0x1f080438    ; 01d0c: v_dual_mov_b32 v31, v15 :: v_dual_add_nc_u32 v8, s56, v2
    dd 0x4a120638    ; 01d14: v_add_nc_u32_e32 v9, s56, v3
    dd 0xbf870192    ; 01d18: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x50043c2a    ; 01d1c: v_add_nc_u64_e32 v[2:3], s[42:43], v[30:31]
    dd 0xd6fa0004, 0x02003b08    ; 01d20: v_mad_nc_u64_u32 v[4:5], v8, s29, 0
    dd 0xbf8700a3    ; 01d28: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd6fa0006, 0x02003b09    ; 01d2c: v_mad_nc_u64_u32 v[6:7], v9, s29, 0
    dd 0xcf59609f, 0x0008009f, 0x09000908    ; 01d34: v_dual_ashrrev_i32 v8, 31, v8 :: v_dual_ashrrev_i32 v9, 31, v9
    dd 0xd6350005, 0x04143b08    ; 01d40: v_mad_u32 v5, v8, s29, v5
    dd 0xbf870112    ; 01d48: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd6350007, 0x041c3b09    ; 01d4c: v_mad_u32 v7, v9, s29, v7
    dd 0xd652000a, 0x04090504    ; 01d54: v_lshl_add_u64 v[10:11], v[4:5], 2, v[2:3]
    dd 0xbf870002    ; 01d5c: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd652000c, 0x04090506    ; 01d60: v_lshl_add_u64 v[12:13], v[6:7], 2, v[2:3]
    dd 0xbf880f9f    ; 01d68: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850001    ; 01d6c: s_clause 0x1
    dd 0xee05c07c, 0x00000006, 0x0000000a    ; 01d70: global_load_b128 v[6:9], v[10:11], off
    dd 0xee05c07c, 0x00000002, 0x0000000c    ; 01d7c: global_load_b128 v[2:5], v[12:13], off
    dd 0xbe83007e    ; 01d88: s_mov_b32 s3, exec_lo
    dd 0xbfc50000    ; 01d8c: s_wait_xcnt 0x0
    dd 0x7d9800ff, 0x00000120    ; 01d90: v_cmpx_gt_u32_e32 0x120, v0
    dd 0xbfa50010    ; 01d98: s_cbranch_execz 16
    dd 0xbf88ff87    ; 01d9c: s_wait_alu depctr_vm_vsrc(1)
    dd 0xcf448084, 0x00000080, 0x0a00000e    ; 01da0: v_dual_lshlrev_b32 v14, 4, v0 :: v_dual_mov_b32 v10, 0
    dd 0x7c9800a0    ; 01dac: v_cmp_gt_u32_e32 vcc_lo, 32, v0
    dd 0xbf88ff83    ; 01db0: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870002    ; 01db4: s_delay_alu instid0(VALU_DEP_2)
    dd 0xca10010a, 0x0b0c010a    ; 01db8: v_dual_mov_b32 v11, v10 :: v_dual_mov_b32 v12, v10
    dd 0x7e1a030a    ; 01dc0: v_mov_b32_e32 v13, v10
    dd 0xbf880f9f    ; 01dc4: s_wait_alu depctr_va_vdst(0)
    dd 0xdb7c0000, 0x00000a0e    ; 01dc8: ds_store_b128 v14, v[10:13]
    dd 0x8b7e6a7e    ; 01dd0: s_and_b32 exec_lo, exec_lo, vcc_lo
    dd 0xdb7c1000, 0x00000a0e    ; 01dd4: ds_store_b128 v14, v[10:13] offset:4096
    dd 0x8c7e037e    ; 01ddc: s_or_b32 exec_lo, exec_lo, s3
    dd 0xbfc80000    ; 01de0: s_wait_loadcnt_dscnt 0x0
    dd 0xbe804ec1    ; 01de4: s_barrier_signal -1
    dd 0xbf94ffff    ; 01de8: s_barrier_wait 0xffff
    dd 0xbe892002    ; 01dec: s_and_saveexec_b32 s9, s2
    dd 0xbfa50557    ; 01df0: s_cbranch_execz 1367
    dd 0xc9080d1a, 0x13140f1b    ; 01df4: v_dual_add_f32 v19, v26, v6 :: v_dual_add_f32 v20, v27, v7
    dd 0xbf88ff83    ; 01dfc: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcc29400a, 0x1a02111c    ; 01e00: v_pk_add_f32 v[10:11], v[28:29], v[8:9]
    dd 0xc908051a, 0x0d0e071b    ; 01e08: v_dual_add_f32 v13, v26, v2 :: v_dual_add_f32 v14, v27, v3
    dd 0xc908091c, 0x10100b1d    ; 01e10: v_dual_add_f32 v16, v28, v4 :: v_dual_add_f32 v17, v29, v5
    dd 0x3a1872c0    ; 01e18: v_xor_b32_e32 v12, 64, v57
    dd 0xbf870194    ; 01e1c: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd62a0012, 0x042a2913    ; 01e20: v_max3_num_f32 v18, v19, v20, v10
    dd 0xd62a0015, 0x04421d0d    ; 01e28: v_max3_num_f32 v21, v13, v14, v16
    dd 0xbf870091    ; 01e30: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xca941712, 0x17122315    ; 01e34: v_dual_max_num_f32 v23, v18, v11 :: v_dual_max_num_f32 v18, v21, v17
    dd 0x7e2a02fa, 0xff016117    ; 01e3c: v_mov_b32_dpp v21, v23 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf870092    ; 01e44: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x7e2c02fa, 0xff016112    ; 01e48: v_mov_b32_dpp v22, v18 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xca942b17, 0x15162d12    ; 01e50: v_dual_max_num_f32 v21, v23, v21 :: v_dual_max_num_f32 v22, v18, v22
    dd 0xbf870111    ; 01e58: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x7e3002fa, 0xff016215    ; 01e5c: v_mov_b32_dpp v24, v21 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0x7e3202fa, 0xff016216    ; 01e64: v_mov_b32_dpp v25, v22 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 01e6c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xca943115, 0x15163316    ; 01e70: v_dual_max_num_f32 v21, v21, v24 :: v_dual_max_num_f32 v22, v22, v25
    dd 0x7e3002fa, 0xff016415    ; 01e78: v_mov_b32_dpp v24, v21 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870092    ; 01e80: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x7e3202fa, 0xff016416    ; 01e84: v_mov_b32_dpp v25, v22 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xca943115, 0x15163316    ; 01e8c: v_dual_max_num_f32 v21, v21, v24 :: v_dual_max_num_f32 v22, v22, v25
    dd 0xbf870111    ; 01e94: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x7e3002fa, 0xff016815    ; 01e98: v_mov_b32_dpp v24, v21 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0x7e3202fa, 0xff016816    ; 01ea0: v_mov_b32_dpp v25, v22 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf870001    ; 01ea8: s_delay_alu instid0(VALU_DEP_1)
    dd 0xca943115, 0x18143316    ; 01eac: v_dual_max_num_f32 v24, v21, v24 :: v_dual_max_num_f32 v21, v22, v25
    dd 0xbf880f9f    ; 01eb4: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x1900180c    ; 01eb8: ds_bpermute_b32 v25, v12, v24
    dd 0xdacc0000, 0x1600150c    ; 01ec0: ds_bpermute_b32 v22, v12, v21
    dd 0xbfc60001    ; 01ec8: s_wait_dscnt 0x1
    dd 0x2c303318    ; 01ecc: v_max_num_f32_e32 v24, v24, v25
    dd 0xbf870001    ; 01ed0: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd4120005, 0x02023117    ; 01ed4: v_cmp_eq_f32_e64 s5, v23, v24
    dd 0xd4120004, 0x0202310b    ; 01edc: v_cmp_eq_f32_e64 s4, v11, v24
    dd 0xd4120003, 0x0202310a    ; 01ee4: v_cmp_eq_f32_e64 s3, v10, v24
    dd 0x7c243114    ; 01eec: v_cmp_eq_f32_e32 vcc_lo, v20, v24
    dd 0xd41d0002, 0x02023113    ; 01ef0: v_cmp_neq_f32_e64 s2, v19, v24
    dd 0xbe870805    ; 01ef8: s_ctz_i32_b32 s7, s5
    dd 0xd5010017, 0x00110680    ; 01efc: v_cndmask_b32_e64 v23, 0, 3, s4
    dd 0xbf078005    ; 01f04: s_cmp_lg_u32 s5, 0
    dd 0x98068007    ; 01f08: s_cselect_b32 s6, s7, 0
    dd 0x8108c105    ; 01f0c: s_add_co_i32 s8, s5, -1
    dd 0xbf8700a1    ; 01f10: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd5010017, 0x000d0517    ; 01f14: v_cndmask_b32_e64 v23, v23, 2, s3
    dd 0x8b080805    ; 01f1c: s_and_b32 s8, s5, s8
    dd 0xd5010017, 0x01a90317    ; 01f20: v_cndmask_b32_e64 v23, v23, 1, vcc_lo
    dd 0xbf8700a1    ; 01f28: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd5010017, 0x000a2e80    ; 01f2c: v_cndmask_b32_e64 v23, 0, v23, s2
    dd 0xbf88ff87    ; 01f34: s_wait_alu depctr_vm_vsrc(1)
    dd 0x38307317    ; 01f38: v_or_b32_e32 v24, v23, v57
    dd 0xbfa10025    ; 01f3c: s_cbranch_scc0 37
    dd 0xbf870091    ; 01f40: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010019, 0x001630ff, 0x7fffffff    ; 01f44: v_cndmask_b32_e64 v25, 0x7fffffff, v24, s5
    dd 0x7e3e02fa, 0xff016119    ; 01f50: v_mov_b32_dpp v31, v25 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 01f58: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x22323f19    ; 01f5c: v_min_i32_e32 v25, v25, v31
    dd 0x7e3e02fa, 0xff016219    ; 01f60: v_mov_b32_dpp v31, v25 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 01f68: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x22323f19    ; 01f6c: v_min_i32_e32 v25, v25, v31
    dd 0x7e3e02fa, 0xff016419    ; 01f70: v_mov_b32_dpp v31, v25 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 01f78: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x22323f19    ; 01f7c: v_min_i32_e32 v25, v25, v31
    dd 0x7e3e02fa, 0xff016819    ; 01f80: v_mov_b32_dpp v31, v25 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf8700d1    ; 01f88: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_4) | instid1(VALU_DEP_1)
    dd 0x22323f19    ; 01f8c: v_min_i32_e32 v25, v25, v31
    dd 0xbf880f9f    ; 01f90: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x1f00190c    ; 01f94: ds_bpermute_b32 v31, v12, v25
    dd 0xbfc60000    ; 01f9c: s_wait_dscnt 0x0
    dd 0x22323f19    ; 01fa0: v_min_i32_e32 v25, v25, v31
    dd 0xd44a0006, 0x02023318    ; 01fa4: v_cmp_eq_u32_e64 s6, v24, v25
    dd 0x8b050605    ; 01fac: s_and_b32 s5, s5, s6
    dd 0xbf88ff83    ; 01fb0: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd5010019, 0x00150280    ; 01fb4: v_cndmask_b32_e64 v25, 0, 1, s5
    dd 0xbf8704b1    ; 01fbc: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xd44d0005, 0x02023280    ; 01fc0: v_cmp_ne_u32_e64 s5, 0, v25
    dd 0xbf068005    ; 01fc8: s_cmp_eq_u32 s5, 0
    dd 0xbe850805    ; 01fcc: s_ctz_i32_b32 s5, s5
    dd 0x98060507    ; 01fd0: s_cselect_b32 s6, s7, s5
    dd 0xd5010019, 0x00121306    ; 01fd4: v_cndmask_b32_e64 v25, v6, v9, s4
    dd 0xbf8701a2    ; 01fdc: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xd760000c, 0x02000d18    ; 01fe0: v_readlane_b32 s12, v24, s6
    dd 0xd44a0004, 0x02020206    ; 01fe8: v_cmp_eq_u32_e64 s4, s6, v1
    dd 0xd5010018, 0x000e1119    ; 01ff0: v_cndmask_b32_e64 v24, v25, v8, s3
    dd 0xbf870091    ; 01ff8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x02300f18    ; 01ffc: v_cndmask_b32_e32 v24, v24, v7, vcc_lo
    dd 0xd5010018, 0x000a3106    ; 02000: v_cndmask_b32_e64 v24, v6, v24, s2
    dd 0xbf870001    ; 02008: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd760000a, 0x02000d18    ; 0200c: v_readlane_b32 s10, v24, s6
    dd 0xbe862004    ; 02014: s_and_saveexec_b32 s6, s4
    dd 0xbfa50014    ; 02018: s_cbranch_execz 20
    dd 0xd44d0003, 0x02022e80    ; 0201c: v_cmp_ne_u32_e64 s3, 0, v23
    dd 0xd44d0004, 0x02022e83    ; 02024: v_cmp_ne_u32_e64 s4, 3, v23
    dd 0xd44d0005, 0x02022e82    ; 0202c: v_cmp_ne_u32_e64 s5, 2, v23
    dd 0x8b026a02    ; 02034: s_and_b32 s2, s2, vcc_lo
    dd 0xbf870009    ; 02038: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xd5010014, 0x0009ff14, 0xff800000    ; 0203c: v_cndmask_b32_e64 v20, v20, 0xff800000, s2
    dd 0xd5010013, 0x000e26ff, 0xff800000    ; 02048: v_cndmask_b32_e64 v19, 0xff800000, v19, s3
    dd 0xd501000b, 0x001216ff, 0xff800000    ; 02054: v_cndmask_b32_e64 v11, 0xff800000, v11, s4
    dd 0xd501000a, 0x001614ff, 0xff800000    ; 02060: v_cndmask_b32_e64 v10, 0xff800000, v10, s5
    dd 0x8c7e067e    ; 0206c: s_or_b32 exec_lo, exec_lo, s6
    dd 0xbfc60000    ; 02070: s_wait_dscnt 0x0
    dd 0x2c2a2d15    ; 02074: v_max_num_f32_e32 v21, v21, v22
    dd 0xbf870001    ; 02078: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd4120005, 0x02022b12    ; 0207c: v_cmp_eq_f32_e64 s5, v18, v21
    dd 0xd4120004, 0x02022b11    ; 02084: v_cmp_eq_f32_e64 s4, v17, v21
    dd 0xd4120003, 0x02022b10    ; 0208c: v_cmp_eq_f32_e64 s3, v16, v21
    dd 0x7c242b0e    ; 02094: v_cmp_eq_f32_e32 vcc_lo, v14, v21
    dd 0xd41d0002, 0x02022b0d    ; 02098: v_cmp_neq_f32_e64 s2, v13, v21
    dd 0xbe870805    ; 020a0: s_ctz_i32_b32 s7, s5
    dd 0xbf88ff83    ; 020a4: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd5010015, 0x00110680    ; 020a8: v_cndmask_b32_e64 v21, 0, 3, s4
    dd 0xbf078005    ; 020b0: s_cmp_lg_u32 s5, 0
    dd 0x98068007    ; 020b4: s_cselect_b32 s6, s7, 0
    dd 0x8108c105    ; 020b8: s_add_co_i32 s8, s5, -1
    dd 0xbf8700a1    ; 020bc: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd5010015, 0x000d0515    ; 020c0: v_cndmask_b32_e64 v21, v21, 2, s3
    dd 0x8b080805    ; 020c8: s_and_b32 s8, s5, s8
    dd 0xd5010015, 0x01a90315    ; 020cc: v_cndmask_b32_e64 v21, v21, 1, vcc_lo
    dd 0xbf870091    ; 020d4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010015, 0x000a2a80    ; 020d8: v_cndmask_b32_e64 v21, 0, v21, s2
    dd 0x382c7315    ; 020e0: v_or_b32_e32 v22, v21, v57
    dd 0xbfa10025    ; 020e4: s_cbranch_scc0 37
    dd 0xbf870091    ; 020e8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010017, 0x00162cff, 0x7fffffff    ; 020ec: v_cndmask_b32_e64 v23, 0x7fffffff, v22, s5
    dd 0x7e3002fa, 0xff016117    ; 020f8: v_mov_b32_dpp v24, v23 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 02100: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x222e3117    ; 02104: v_min_i32_e32 v23, v23, v24
    dd 0x7e3002fa, 0xff016217    ; 02108: v_mov_b32_dpp v24, v23 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 02110: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x222e3117    ; 02114: v_min_i32_e32 v23, v23, v24
    dd 0x7e3002fa, 0xff016417    ; 02118: v_mov_b32_dpp v24, v23 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 02120: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x222e3117    ; 02124: v_min_i32_e32 v23, v23, v24
    dd 0x7e3002fa, 0xff016817    ; 02128: v_mov_b32_dpp v24, v23 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf8700d1    ; 02130: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_4) | instid1(VALU_DEP_1)
    dd 0x222e3117    ; 02134: v_min_i32_e32 v23, v23, v24
    dd 0xbf880f9f    ; 02138: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x1800170c    ; 0213c: ds_bpermute_b32 v24, v12, v23
    dd 0xbfc60000    ; 02144: s_wait_dscnt 0x0
    dd 0x222e3117    ; 02148: v_min_i32_e32 v23, v23, v24
    dd 0xd44a0006, 0x02022f16    ; 0214c: v_cmp_eq_u32_e64 s6, v22, v23
    dd 0x8b050605    ; 02154: s_and_b32 s5, s5, s6
    dd 0xbf88ff83    ; 02158: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd5010017, 0x00150280    ; 0215c: v_cndmask_b32_e64 v23, 0, 1, s5
    dd 0xbf8704b1    ; 02164: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xd44d0005, 0x02022e80    ; 02168: v_cmp_ne_u32_e64 s5, 0, v23
    dd 0xbf068005    ; 02170: s_cmp_eq_u32 s5, 0
    dd 0xbe850805    ; 02174: s_ctz_i32_b32 s5, s5
    dd 0x98060507    ; 02178: s_cselect_b32 s6, s7, s5
    dd 0xd5010017, 0x00120b02    ; 0217c: v_cndmask_b32_e64 v23, v2, v5, s4
    dd 0xbf8701a2    ; 02184: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xd760000d, 0x02000d16    ; 02188: v_readlane_b32 s13, v22, s6
    dd 0xd44a0004, 0x02020206    ; 02190: v_cmp_eq_u32_e64 s4, s6, v1
    dd 0xd5010016, 0x000e0917    ; 02198: v_cndmask_b32_e64 v22, v23, v4, s3
    dd 0xbf870091    ; 021a0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x022c0716    ; 021a4: v_cndmask_b32_e32 v22, v22, v3, vcc_lo
    dd 0xd5010016, 0x000a2d02    ; 021a8: v_cndmask_b32_e64 v22, v2, v22, s2
    dd 0xbf870001    ; 021b0: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd760000b, 0x02000d16    ; 021b4: v_readlane_b32 s11, v22, s6
    dd 0xbe862004    ; 021bc: s_and_saveexec_b32 s6, s4
    dd 0xbfa50018    ; 021c0: s_cbranch_execz 24
    dd 0xd44d0003, 0x02022a80    ; 021c4: v_cmp_ne_u32_e64 s3, 0, v21
    dd 0xd44d0004, 0x02022a82    ; 021cc: v_cmp_ne_u32_e64 s4, 2, v21
    dd 0xd44d0005, 0x02022a83    ; 021d4: v_cmp_ne_u32_e64 s5, 3, v21
    dd 0x8b026a02    ; 021dc: s_and_b32 s2, s2, vcc_lo
    dd 0xbf870149    ; 021e0: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_3) | instid1(VALU_DEP_2)
    dd 0xd501000e, 0x0009ff0e, 0xff800000    ; 021e4: v_cndmask_b32_e64 v14, v14, 0xff800000, s2
    dd 0xd501000d, 0x000e1aff, 0xff800000    ; 021f0: v_cndmask_b32_e64 v13, 0xff800000, v13, s3
    dd 0xd5010010, 0x001220ff, 0xff800000    ; 021fc: v_cndmask_b32_e64 v16, 0xff800000, v16, s4
    dd 0xd5010011, 0x001622ff, 0xff800000    ; 02208: v_cndmask_b32_e64 v17, 0xff800000, v17, s5
    dd 0xd62a0012, 0x04421d0d    ; 02214: v_max3_num_f32 v18, v13, v14, v16
    dd 0xbf870001    ; 0221c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x2c242312    ; 02220: v_max_num_f32_e32 v18, v18, v17
    dd 0x8c7e067e    ; 02224: s_or_b32 exec_lo, exec_lo, s6
    dd 0xbf870121    ; 02228: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x7e2a02fa, 0xff016112    ; 0222c: v_mov_b32_dpp v21, v18 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xd62a0016, 0x042a2913    ; 02234: v_max3_num_f32 v22, v19, v20, v10
    dd 0x2c2a2b12    ; 0223c: v_max_num_f32_e32 v21, v18, v21
    dd 0xbf870112    ; 02240: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x2c2e1716    ; 02244: v_max_num_f32_e32 v23, v22, v11
    dd 0x7e2c02fa, 0xff016215    ; 02248: v_mov_b32_dpp v22, v21 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870092    ; 02250: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x7e3002fa, 0xff016117    ; 02254: v_mov_b32_dpp v24, v23 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xca942d15, 0x15163117    ; 0225c: v_dual_max_num_f32 v21, v21, v22 :: v_dual_max_num_f32 v22, v23, v24
    dd 0xbf870111    ; 02264: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x7e3002fa, 0xff016415    ; 02268: v_mov_b32_dpp v24, v21 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0x7e3202fa, 0xff016216    ; 02270: v_mov_b32_dpp v25, v22 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 02278: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xca943115, 0x15163316    ; 0227c: v_dual_max_num_f32 v21, v21, v24 :: v_dual_max_num_f32 v22, v22, v25
    dd 0x7e3002fa, 0xff016815    ; 02284: v_mov_b32_dpp v24, v21 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf870092    ; 0228c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x7e3202fa, 0xff016416    ; 02290: v_mov_b32_dpp v25, v22 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xca943115, 0x15183316    ; 02298: v_dual_max_num_f32 v21, v21, v24 :: v_dual_max_num_f32 v24, v22, v25
    dd 0xbf880f9f    ; 022a0: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x1600150c    ; 022a4: ds_bpermute_b32 v22, v12, v21
    dd 0x7e3202fa, 0xff016818    ; 022ac: v_mov_b32_dpp v25, v24 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf8700d1    ; 022b4: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_4) | instid1(VALU_DEP_1)
    dd 0x2c303318    ; 022b8: v_max_num_f32_e32 v24, v24, v25
    dd 0xbf880f9f    ; 022bc: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x1900180c    ; 022c0: ds_bpermute_b32 v25, v12, v24
    dd 0xbfc60000    ; 022c8: s_wait_dscnt 0x0
    dd 0x2c303318    ; 022cc: v_max_num_f32_e32 v24, v24, v25
    dd 0xd4120005, 0x02023117    ; 022d0: v_cmp_eq_f32_e64 s5, v23, v24
    dd 0xd4120004, 0x0202310b    ; 022d8: v_cmp_eq_f32_e64 s4, v11, v24
    dd 0xd4120003, 0x0202310a    ; 022e0: v_cmp_eq_f32_e64 s3, v10, v24
    dd 0x7c243114    ; 022e8: v_cmp_eq_f32_e32 vcc_lo, v20, v24
    dd 0xd41d0002, 0x02023113    ; 022ec: v_cmp_neq_f32_e64 s2, v19, v24
    dd 0xbe870805    ; 022f4: s_ctz_i32_b32 s7, s5
    dd 0xd5010017, 0x00110680    ; 022f8: v_cndmask_b32_e64 v23, 0, 3, s4
    dd 0xbf078005    ; 02300: s_cmp_lg_u32 s5, 0
    dd 0x98068007    ; 02304: s_cselect_b32 s6, s7, 0
    dd 0x8108c105    ; 02308: s_add_co_i32 s8, s5, -1
    dd 0xbf8700a1    ; 0230c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd5010017, 0x000d0517    ; 02310: v_cndmask_b32_e64 v23, v23, 2, s3
    dd 0x8b080805    ; 02318: s_and_b32 s8, s5, s8
    dd 0xd5010017, 0x01a90317    ; 0231c: v_cndmask_b32_e64 v23, v23, 1, vcc_lo
    dd 0xbf8700a1    ; 02324: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd5010017, 0x000a2e80    ; 02328: v_cndmask_b32_e64 v23, 0, v23, s2
    dd 0xbf88ff83    ; 02330: s_wait_alu depctr_vm_vsrc(0)
    dd 0x38307317    ; 02334: v_or_b32_e32 v24, v23, v57
    dd 0xbfa10025    ; 02338: s_cbranch_scc0 37
    dd 0xbf870091    ; 0233c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010019, 0x001630ff, 0x7fffffff    ; 02340: v_cndmask_b32_e64 v25, 0x7fffffff, v24, s5
    dd 0x7e3e02fa, 0xff016119    ; 0234c: v_mov_b32_dpp v31, v25 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 02354: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x22323f19    ; 02358: v_min_i32_e32 v25, v25, v31
    dd 0x7e3e02fa, 0xff016219    ; 0235c: v_mov_b32_dpp v31, v25 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 02364: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x22323f19    ; 02368: v_min_i32_e32 v25, v25, v31
    dd 0x7e3e02fa, 0xff016419    ; 0236c: v_mov_b32_dpp v31, v25 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 02374: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x22323f19    ; 02378: v_min_i32_e32 v25, v25, v31
    dd 0x7e3e02fa, 0xff016819    ; 0237c: v_mov_b32_dpp v31, v25 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf8700d1    ; 02384: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_4) | instid1(VALU_DEP_1)
    dd 0x22323f19    ; 02388: v_min_i32_e32 v25, v25, v31
    dd 0xbf880f9f    ; 0238c: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x1f00190c    ; 02390: ds_bpermute_b32 v31, v12, v25
    dd 0xbfc60000    ; 02398: s_wait_dscnt 0x0
    dd 0x22323f19    ; 0239c: v_min_i32_e32 v25, v25, v31
    dd 0xd44a0006, 0x02023318    ; 023a0: v_cmp_eq_u32_e64 s6, v24, v25
    dd 0x8b050605    ; 023a8: s_and_b32 s5, s5, s6
    dd 0xbf88ff83    ; 023ac: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd5010019, 0x00150280    ; 023b0: v_cndmask_b32_e64 v25, 0, 1, s5
    dd 0xbf8704b1    ; 023b8: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xd44d0005, 0x02023280    ; 023bc: v_cmp_ne_u32_e64 s5, 0, v25
    dd 0xbf068005    ; 023c4: s_cmp_eq_u32 s5, 0
    dd 0xbe850805    ; 023c8: s_ctz_i32_b32 s5, s5
    dd 0x98060507    ; 023cc: s_cselect_b32 s6, s7, s5
    dd 0xd5010019, 0x00121306    ; 023d0: v_cndmask_b32_e64 v25, v6, v9, s4
    dd 0xbf8701a2    ; 023d8: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xd7600010, 0x02000d18    ; 023dc: v_readlane_b32 s16, v24, s6
    dd 0xd44a0004, 0x02020206    ; 023e4: v_cmp_eq_u32_e64 s4, s6, v1
    dd 0xd5010018, 0x000e1119    ; 023ec: v_cndmask_b32_e64 v24, v25, v8, s3
    dd 0xbf870091    ; 023f4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x02300f18    ; 023f8: v_cndmask_b32_e32 v24, v24, v7, vcc_lo
    dd 0xd5010018, 0x000a3106    ; 023fc: v_cndmask_b32_e64 v24, v6, v24, s2
    dd 0xbf870001    ; 02404: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd760000e, 0x02000d18    ; 02408: v_readlane_b32 s14, v24, s6
    dd 0xbe862004    ; 02410: s_and_saveexec_b32 s6, s4
    dd 0xbfa50014    ; 02414: s_cbranch_execz 20
    dd 0xd44d0003, 0x02022e80    ; 02418: v_cmp_ne_u32_e64 s3, 0, v23
    dd 0xd44d0004, 0x02022e82    ; 02420: v_cmp_ne_u32_e64 s4, 2, v23
    dd 0xd44d0005, 0x02022e83    ; 02428: v_cmp_ne_u32_e64 s5, 3, v23
    dd 0x8b026a02    ; 02430: s_and_b32 s2, s2, vcc_lo
    dd 0xbf870009    ; 02434: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xd5010014, 0x0009ff14, 0xff800000    ; 02438: v_cndmask_b32_e64 v20, v20, 0xff800000, s2
    dd 0xd5010013, 0x000e26ff, 0xff800000    ; 02444: v_cndmask_b32_e64 v19, 0xff800000, v19, s3
    dd 0xd501000a, 0x001214ff, 0xff800000    ; 02450: v_cndmask_b32_e64 v10, 0xff800000, v10, s4
    dd 0xd501000b, 0x001616ff, 0xff800000    ; 0245c: v_cndmask_b32_e64 v11, 0xff800000, v11, s5
    dd 0x8c7e067e    ; 02468: s_or_b32 exec_lo, exec_lo, s6
    dd 0x2c2a2d15    ; 0246c: v_max_num_f32_e32 v21, v21, v22
    dd 0xbf870001    ; 02470: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd4120005, 0x02022b12    ; 02474: v_cmp_eq_f32_e64 s5, v18, v21
    dd 0xd4120004, 0x02022b11    ; 0247c: v_cmp_eq_f32_e64 s4, v17, v21
    dd 0xd4120003, 0x02022b10    ; 02484: v_cmp_eq_f32_e64 s3, v16, v21
    dd 0x7c242b0e    ; 0248c: v_cmp_eq_f32_e32 vcc_lo, v14, v21
    dd 0xd41d0002, 0x02022b0d    ; 02490: v_cmp_neq_f32_e64 s2, v13, v21
    dd 0xbe870805    ; 02498: s_ctz_i32_b32 s7, s5
    dd 0xd5010015, 0x00110680    ; 0249c: v_cndmask_b32_e64 v21, 0, 3, s4
    dd 0xbf078005    ; 024a4: s_cmp_lg_u32 s5, 0
    dd 0x98068007    ; 024a8: s_cselect_b32 s6, s7, 0
    dd 0x8108c105    ; 024ac: s_add_co_i32 s8, s5, -1
    dd 0xbf8700a1    ; 024b0: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd5010015, 0x000d0515    ; 024b4: v_cndmask_b32_e64 v21, v21, 2, s3
    dd 0x8b080805    ; 024bc: s_and_b32 s8, s5, s8
    dd 0xd5010015, 0x01a90315    ; 024c0: v_cndmask_b32_e64 v21, v21, 1, vcc_lo
    dd 0xbf870091    ; 024c8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010015, 0x000a2a80    ; 024cc: v_cndmask_b32_e64 v21, 0, v21, s2
    dd 0x382c7315    ; 024d4: v_or_b32_e32 v22, v21, v57
    dd 0xbfa10025    ; 024d8: s_cbranch_scc0 37
    dd 0xbf870091    ; 024dc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010017, 0x00162cff, 0x7fffffff    ; 024e0: v_cndmask_b32_e64 v23, 0x7fffffff, v22, s5
    dd 0x7e3002fa, 0xff016117    ; 024ec: v_mov_b32_dpp v24, v23 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 024f4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x222e3117    ; 024f8: v_min_i32_e32 v23, v23, v24
    dd 0x7e3002fa, 0xff016217    ; 024fc: v_mov_b32_dpp v24, v23 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 02504: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x222e3117    ; 02508: v_min_i32_e32 v23, v23, v24
    dd 0x7e3002fa, 0xff016417    ; 0250c: v_mov_b32_dpp v24, v23 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 02514: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x222e3117    ; 02518: v_min_i32_e32 v23, v23, v24
    dd 0x7e3002fa, 0xff016817    ; 0251c: v_mov_b32_dpp v24, v23 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf8700d1    ; 02524: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_4) | instid1(VALU_DEP_1)
    dd 0x222e3117    ; 02528: v_min_i32_e32 v23, v23, v24
    dd 0xbf880f9f    ; 0252c: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x1800170c    ; 02530: ds_bpermute_b32 v24, v12, v23
    dd 0xbfc60000    ; 02538: s_wait_dscnt 0x0
    dd 0x222e3117    ; 0253c: v_min_i32_e32 v23, v23, v24
    dd 0xd44a0006, 0x02022f16    ; 02540: v_cmp_eq_u32_e64 s6, v22, v23
    dd 0x8b050605    ; 02548: s_and_b32 s5, s5, s6
    dd 0xbf88ff83    ; 0254c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd5010017, 0x00150280    ; 02550: v_cndmask_b32_e64 v23, 0, 1, s5
    dd 0xbf8704b1    ; 02558: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xd44d0005, 0x02022e80    ; 0255c: v_cmp_ne_u32_e64 s5, 0, v23
    dd 0xbf068005    ; 02564: s_cmp_eq_u32 s5, 0
    dd 0xbe850805    ; 02568: s_ctz_i32_b32 s5, s5
    dd 0x98060507    ; 0256c: s_cselect_b32 s6, s7, s5
    dd 0xd5010017, 0x00120b02    ; 02570: v_cndmask_b32_e64 v23, v2, v5, s4
    dd 0xbf8701a2    ; 02578: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xd7600011, 0x02000d16    ; 0257c: v_readlane_b32 s17, v22, s6
    dd 0xd44a0004, 0x02020206    ; 02584: v_cmp_eq_u32_e64 s4, s6, v1
    dd 0xd5010016, 0x000e0917    ; 0258c: v_cndmask_b32_e64 v22, v23, v4, s3
    dd 0xbf870091    ; 02594: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x022c0716    ; 02598: v_cndmask_b32_e32 v22, v22, v3, vcc_lo
    dd 0xd5010016, 0x000a2d02    ; 0259c: v_cndmask_b32_e64 v22, v2, v22, s2
    dd 0xbf870001    ; 025a4: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd760000f, 0x02000d16    ; 025a8: v_readlane_b32 s15, v22, s6
    dd 0xbe862004    ; 025b0: s_and_saveexec_b32 s6, s4
    dd 0xbfa50018    ; 025b4: s_cbranch_execz 24
    dd 0xd44d0003, 0x02022a80    ; 025b8: v_cmp_ne_u32_e64 s3, 0, v21
    dd 0xd44d0004, 0x02022a82    ; 025c0: v_cmp_ne_u32_e64 s4, 2, v21
    dd 0xd44d0005, 0x02022a83    ; 025c8: v_cmp_ne_u32_e64 s5, 3, v21
    dd 0x8b026a02    ; 025d0: s_and_b32 s2, s2, vcc_lo
    dd 0xbf870149    ; 025d4: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_3) | instid1(VALU_DEP_2)
    dd 0xd501000e, 0x0009ff0e, 0xff800000    ; 025d8: v_cndmask_b32_e64 v14, v14, 0xff800000, s2
    dd 0xd501000d, 0x000e1aff, 0xff800000    ; 025e4: v_cndmask_b32_e64 v13, 0xff800000, v13, s3
    dd 0xd5010010, 0x001220ff, 0xff800000    ; 025f0: v_cndmask_b32_e64 v16, 0xff800000, v16, s4
    dd 0xd5010011, 0x001622ff, 0xff800000    ; 025fc: v_cndmask_b32_e64 v17, 0xff800000, v17, s5
    dd 0xd62a0012, 0x04421d0d    ; 02608: v_max3_num_f32 v18, v13, v14, v16
    dd 0xbf870001    ; 02610: s_delay_alu instid0(VALU_DEP_1)
    dd 0x2c242312    ; 02614: v_max_num_f32_e32 v18, v18, v17
    dd 0x8c7e067e    ; 02618: s_or_b32 exec_lo, exec_lo, s6
    dd 0xbf870121    ; 0261c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x7e2a02fa, 0xff016112    ; 02620: v_mov_b32_dpp v21, v18 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xd62a0016, 0x042a2913    ; 02628: v_max3_num_f32 v22, v19, v20, v10
    dd 0x2c2a2b12    ; 02630: v_max_num_f32_e32 v21, v18, v21
    dd 0xbf870112    ; 02634: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x2c2e1716    ; 02638: v_max_num_f32_e32 v23, v22, v11
    dd 0x7e2c02fa, 0xff016215    ; 0263c: v_mov_b32_dpp v22, v21 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870092    ; 02644: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x7e3002fa, 0xff016117    ; 02648: v_mov_b32_dpp v24, v23 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xca942d15, 0x15163117    ; 02650: v_dual_max_num_f32 v21, v21, v22 :: v_dual_max_num_f32 v22, v23, v24
    dd 0xbf870111    ; 02658: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x7e3002fa, 0xff016415    ; 0265c: v_mov_b32_dpp v24, v21 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0x7e3202fa, 0xff016216    ; 02664: v_mov_b32_dpp v25, v22 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0266c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xca943115, 0x15163316    ; 02670: v_dual_max_num_f32 v21, v21, v24 :: v_dual_max_num_f32 v22, v22, v25
    dd 0x7e3002fa, 0xff016815    ; 02678: v_mov_b32_dpp v24, v21 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf870092    ; 02680: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x7e3202fa, 0xff016416    ; 02684: v_mov_b32_dpp v25, v22 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xca943115, 0x15183316    ; 0268c: v_dual_max_num_f32 v21, v21, v24 :: v_dual_max_num_f32 v24, v22, v25
    dd 0xbf880f9f    ; 02694: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x1600150c    ; 02698: ds_bpermute_b32 v22, v12, v21
    dd 0x7e3202fa, 0xff016818    ; 026a0: v_mov_b32_dpp v25, v24 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf8700d1    ; 026a8: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_4) | instid1(VALU_DEP_1)
    dd 0x2c303318    ; 026ac: v_max_num_f32_e32 v24, v24, v25
    dd 0xbf880f9f    ; 026b0: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x1900180c    ; 026b4: ds_bpermute_b32 v25, v12, v24
    dd 0xbfc60000    ; 026bc: s_wait_dscnt 0x0
    dd 0x2c303318    ; 026c0: v_max_num_f32_e32 v24, v24, v25
    dd 0xd4120004, 0x02023117    ; 026c4: v_cmp_eq_f32_e64 s4, v23, v24
    dd 0xd4120003, 0x0202310b    ; 026cc: v_cmp_eq_f32_e64 s3, v11, v24
    dd 0x7c24310a    ; 026d4: v_cmp_eq_f32_e32 vcc_lo, v10, v24
    dd 0xd4120005, 0x02023114    ; 026d8: v_cmp_eq_f32_e64 s5, v20, v24
    dd 0xd4120002, 0x02023113    ; 026e0: v_cmp_eq_f32_e64 s2, v19, v24
    dd 0xbe870804    ; 026e8: s_ctz_i32_b32 s7, s4
    dd 0xd501000a, 0x000d0680    ; 026ec: v_cndmask_b32_e64 v10, 0, 3, s3
    dd 0xbf078004    ; 026f4: s_cmp_lg_u32 s4, 0
    dd 0x98088007    ; 026f8: s_cselect_b32 s8, s7, 0
    dd 0x8106c104    ; 026fc: s_add_co_i32 s6, s4, -1
    dd 0xbf8700a1    ; 02700: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd501000a, 0x01a9050a    ; 02704: v_cndmask_b32_e64 v10, v10, 2, vcc_lo
    dd 0x8b060604    ; 0270c: s_and_b32 s6, s4, s6
    dd 0xd501000a, 0x0015030a    ; 02710: v_cndmask_b32_e64 v10, v10, 1, s5
    dd 0xbf870091    ; 02718: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501000a, 0x0009010a    ; 0271c: v_cndmask_b32_e64 v10, v10, 0, s2
    dd 0x3814730a    ; 02724: v_or_b32_e32 v10, v10, v57
    dd 0xbfa10025    ; 02728: s_cbranch_scc0 37
    dd 0xbf870091    ; 0272c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501000b, 0x001214ff, 0x7fffffff    ; 02730: v_cndmask_b32_e64 v11, 0x7fffffff, v10, s4
    dd 0x7e2602fa, 0xff01610b    ; 0273c: v_mov_b32_dpp v19, v11 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 02744: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2216270b    ; 02748: v_min_i32_e32 v11, v11, v19
    dd 0x7e2602fa, 0xff01620b    ; 0274c: v_mov_b32_dpp v19, v11 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 02754: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2216270b    ; 02758: v_min_i32_e32 v11, v11, v19
    dd 0x7e2602fa, 0xff01640b    ; 0275c: v_mov_b32_dpp v19, v11 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 02764: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2216270b    ; 02768: v_min_i32_e32 v11, v11, v19
    dd 0x7e2602fa, 0xff01680b    ; 0276c: v_mov_b32_dpp v19, v11 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf8700d1    ; 02774: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_4) | instid1(VALU_DEP_1)
    dd 0x2216270b    ; 02778: v_min_i32_e32 v11, v11, v19
    dd 0xbf880f9f    ; 0277c: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x13000b0c    ; 02780: ds_bpermute_b32 v19, v12, v11
    dd 0xbfc60000    ; 02788: s_wait_dscnt 0x0
    dd 0x2216270b    ; 0278c: v_min_i32_e32 v11, v11, v19
    dd 0xd44a0006, 0x0202170a    ; 02790: v_cmp_eq_u32_e64 s6, v10, v11
    dd 0x8b040604    ; 02798: s_and_b32 s4, s4, s6
    dd 0xbf88ff83    ; 0279c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd501000b, 0x00110280    ; 027a0: v_cndmask_b32_e64 v11, 0, 1, s4
    dd 0xbf8704b1    ; 027a8: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xd44d0004, 0x02021680    ; 027ac: v_cmp_ne_u32_e64 s4, 0, v11
    dd 0xbf068004    ; 027b4: s_cmp_eq_u32 s4, 0
    dd 0xbe840804    ; 027b8: s_ctz_i32_b32 s4, s4
    dd 0x98080407    ; 027bc: s_cselect_b32 s8, s7, s4
    dd 0xcf289115, 0x00160106, 0x0903090b    ; 027c0: v_dual_max_num_f32 v11, v21, v22 :: v_dual_cndmask_b32 v9, v6, v9, s3
    dd 0xbf870112    ; 027cc: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd7600013, 0x0200110a    ; 027d0: v_readlane_b32 s19, v10, s8
    dd 0xd4120007, 0x02021712    ; 027d8: v_cmp_eq_f32_e64 s7, v18, v11
    dd 0xbf870003    ; 027e0: s_delay_alu instid0(VALU_DEP_3)
    dd 0x02101109    ; 027e4: v_cndmask_b32_e32 v8, v9, v8, vcc_lo
    dd 0xd4120006, 0x02021711    ; 027e8: v_cmp_eq_f32_e64 s6, v17, v11
    dd 0xd4120004, 0x02021710    ; 027f0: v_cmp_eq_f32_e64 s4, v16, v11
    dd 0xd4120003, 0x0202170e    ; 027f8: v_cmp_eq_f32_e64 s3, v14, v11
    dd 0x7c24170d    ; 02800: v_cmp_eq_f32_e32 vcc_lo, v13, v11
    dd 0xd5010007, 0x00160f08    ; 02804: v_cndmask_b32_e64 v7, v8, v7, s5
    dd 0xd5010008, 0x00190680    ; 0280c: v_cndmask_b32_e64 v8, 0, 3, s6
    dd 0xbe850807    ; 02814: s_ctz_i32_b32 s5, s7
    dd 0xbf078007    ; 02818: s_cmp_lg_u32 s7, 0
    dd 0xbf870112    ; 0281c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010006, 0x000a0d07    ; 02820: v_cndmask_b32_e64 v6, v7, v6, s2
    dd 0xd5010007, 0x00110508    ; 02828: v_cndmask_b32_e64 v7, v8, 2, s4
    dd 0x98148005    ; 02830: s_cselect_b32 s20, s5, 0
    dd 0x8102c107    ; 02834: s_add_co_i32 s2, s7, -1
    dd 0xbf870112    ; 02838: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd7600012, 0x02001106    ; 0283c: v_readlane_b32 s18, v6, s8
    dd 0xd5010006, 0x000d0307    ; 02844: v_cndmask_b32_e64 v6, v7, 1, s3
    dd 0x8b020207    ; 0284c: s_and_b32 s2, s7, s2
    dd 0xbf870091    ; 02850: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010006, 0x01a90106    ; 02854: v_cndmask_b32_e64 v6, v6, 0, vcc_lo
    dd 0x380c7306    ; 0285c: v_or_b32_e32 v6, v6, v57
    dd 0xbfa10025    ; 02860: s_cbranch_scc0 37
    dd 0xbf870091    ; 02864: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010007, 0x001e0cff, 0x7fffffff    ; 02868: v_cndmask_b32_e64 v7, 0x7fffffff, v6, s7
    dd 0x7e1002fa, 0xff016107    ; 02874: v_mov_b32_dpp v8, v7 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0287c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x220e1107    ; 02880: v_min_i32_e32 v7, v7, v8
    dd 0x7e1002fa, 0xff016207    ; 02884: v_mov_b32_dpp v8, v7 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0288c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x220e1107    ; 02890: v_min_i32_e32 v7, v7, v8
    dd 0x7e1002fa, 0xff016407    ; 02894: v_mov_b32_dpp v8, v7 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0289c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x220e1107    ; 028a0: v_min_i32_e32 v7, v7, v8
    dd 0x7e1002fa, 0xff016807    ; 028a4: v_mov_b32_dpp v8, v7 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf8700d1    ; 028ac: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_4) | instid1(VALU_DEP_1)
    dd 0x220e1107    ; 028b0: v_min_i32_e32 v7, v7, v8
    dd 0xbf880f9f    ; 028b4: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x0800070c    ; 028b8: ds_bpermute_b32 v8, v12, v7
    dd 0xbfc60000    ; 028c0: s_wait_dscnt 0x0
    dd 0x220e1107    ; 028c4: v_min_i32_e32 v7, v7, v8
    dd 0xd44a0002, 0x02020f06    ; 028c8: v_cmp_eq_u32_e64 s2, v6, v7
    dd 0x8b020207    ; 028d0: s_and_b32 s2, s7, s2
    dd 0xbf88ff83    ; 028d4: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd5010007, 0x00090280    ; 028d8: v_cndmask_b32_e64 v7, 0, 1, s2
    dd 0xbf8704b1    ; 028e0: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xd44d0002, 0x02020e80    ; 028e4: v_cmp_ne_u32_e64 s2, 0, v7
    dd 0xbf068002    ; 028ec: s_cmp_eq_u32 s2, 0
    dd 0xbe820802    ; 028f0: s_ctz_i32_b32 s2, s2
    dd 0x98140205    ; 028f4: s_cselect_b32 s20, s5, s2
    dd 0xd44a0005, 0x02020280    ; 028f8: v_cmp_eq_u32_e64 s5, 0, v1
    dd 0xd44a0007, 0x02020281    ; 02900: v_cmp_eq_u32_e64 s7, 1, v1
    dd 0xd44a0008, 0x02020282    ; 02908: v_cmp_eq_u32_e64 s8, 2, v1
    dd 0xd5010005, 0x001a0b02    ; 02910: v_cndmask_b32_e64 v5, v2, v5, s6
    dd 0xd7600006, 0x02002906    ; 02918: v_readlane_b32 s6, v6, s20
    dd 0xd44c0002, 0x02020283    ; 02920: v_cmp_gt_u32_e64 s2, 3, v1
    dd 0xd5010006, 0x00141680    ; 02928: v_cndmask_b32_e64 v6, 0, s11, s5
    dd 0xd5010007, 0x00141480    ; 02930: v_cndmask_b32_e64 v7, 0, s10, s5
    dd 0xd5010008, 0x00141a80    ; 02938: v_cndmask_b32_e64 v8, 0, s13, s5
    dd 0xd5010009, 0x00141880    ; 02940: v_cndmask_b32_e64 v9, 0, s12, s5
    dd 0xd5010004, 0x00120905    ; 02948: v_cndmask_b32_e64 v4, v5, v4, s4
    dd 0xd5010005, 0x001c1f06    ; 02950: v_cndmask_b32_e64 v5, v6, s15, s7
    dd 0xd5010006, 0x001c1d07    ; 02958: v_cndmask_b32_e64 v6, v7, s14, s7
    dd 0xd5010007, 0x001c2308    ; 02960: v_cndmask_b32_e64 v7, v8, s17, s7
    dd 0xd5010008, 0x001c2109    ; 02968: v_cndmask_b32_e64 v8, v9, s16, s7
    dd 0xd5010003, 0x000e0704    ; 02970: v_cndmask_b32_e64 v3, v4, v3, s3
    dd 0xaa848338    ; 02978: s_mul_u64 s[4:5], s[56:57], 3
    dd 0xd501000a, 0x00202506    ; 0297c: v_cndmask_b32_e64 v10, v6, s18, s8
    dd 0xd501001f, 0x00200d07    ; 02984: v_cndmask_b32_e64 v31, v7, s6, s8
    dd 0xd5010009, 0x00202708    ; 0298c: v_cndmask_b32_e64 v9, v8, s19, s8
    dd 0x02040503    ; 02994: v_cndmask_b32_e32 v2, v3, v2, vcc_lo
    dd 0xbf870091    ; 02998: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd7600006, 0x02002902    ; 0299c: v_readlane_b32 s6, v2, s20
    dd 0xd5010008, 0x00200d05    ; 029a4: v_cndmask_b32_e64 v8, v5, s6, s8
    dd 0xbe872002    ; 029ac: s_and_saveexec_b32 s7, s2
    dd 0xbfa50216    ; 029b0: s_cbranch_execz 534
    dd 0xd60b0002, 0x04050737    ; 029b4: v_mad_u32_u24 v2, v55, 3, v1
    dd 0x7e060280    ; 029bc: v_mov_b32_e32 v3, 0
    dd 0xa008800a    ; 029c0: s_add_f32 s8, s10, 0
    dd 0x8b031a7e    ; 029c4: s_and_b32 s3, exec_lo, s26
    dd 0xbf870112    ; 029c8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x30160482    ; 029cc: v_lshlrev_b32_e32 v11, 2, v2
    dd 0x50080404    ; 029d0: v_add_nc_u64_e32 v[4:5], s[4:5], v[2:3]
    dd 0xa0080e08    ; 029d4: s_add_f32 s8, s8, s14
    dd 0xbf881f9f    ; 029d8: s_wait_alu depctr_va_vdst(1)
    dd 0xd8341200, 0x0000090b    ; 029dc: ds_store_b32 v11, v9 offset:4608
    dd 0xa0081208    ; 029e4: s_add_f32 s8, s8, s18
    dd 0x3e080882    ; 029e8: v_lshlrev_b64_e32 v[4:5], 2, v[4:5]
    dd 0xbf87009a    ; 029ec: s_delay_alu instid0(SALU_CYCLE_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xa008ff08, 0x1e3ce508    ; 029f0: s_add_f32 s8, s8, 0x1e3ce508
    dd 0x500c082e    ; 029f8: v_add_nc_u64_e32 v[6:7], s[46:47], v[4:5]
    dd 0x50080830    ; 029fc: v_add_nc_u64_e32 v[4:5], s[48:49], v[4:5]
    dd 0xbf870139    ; 02a00: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0xd6fc7c03, 0x04281008    ; 02a04: v_div_scale_f32 v3, null, s8, s8, v10
    dd 0xbf88ff87    ; 02a0c: s_wait_alu depctr_vm_vsrc(1)
    dd 0xd6fc6a0c, 0x0428110a    ; 02a10: v_div_scale_f32 v12, vcc_lo, v10, s8, v10
    dd 0x7e1a5503    ; 02a18: v_rcp_f32_e32 v13, v3
    dd 0x7e000000    ; 02a1c: v_nop
    dd 0xbf870095    ; 02a20: s_delay_alu instid0(TRANS32_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd613000e, 0x23ca1b03    ; 02a24: v_fma_f32 v14, -v3, v13, 1.0
    dd 0x561a1b0e    ; 02a2c: v_fmac_f32_e32 v13, v14, v13
    dd 0xbf870091    ; 02a30: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x101c1b0c    ; 02a34: v_mul_f32_e32 v14, v12, v13
    dd 0xd6130010, 0x24321d03    ; 02a38: v_fma_f32 v16, -v3, v14, v12
    dd 0xbf870091    ; 02a40: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x561c1b10    ; 02a44: v_fmac_f32_e32 v14, v16, v13
    dd 0xd6130003, 0x24321d03    ; 02a48: v_fma_f32 v3, -v3, v14, v12
    dd 0xbf870091    ; 02a50: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6370003, 0x043a1b03    ; 02a54: v_div_fmas_f32 v3, v3, v13, v14
    dd 0xd6270003, 0x04281103    ; 02a5c: v_div_fixup_f32 v3, v3, s8, v10
    dd 0xbf870001    ; 02a64: s_delay_alu instid0(VALU_DEP_1)
    dd 0x1006063d    ; 02a68: v_mul_f32_e32 v3, s61, v3
    dd 0xbeea0003    ; 02a6c: s_mov_b32 vcc_lo, s3
    dd 0xbfa301cd    ; 02a70: s_cbranch_vccz 461
    dd 0xbf880f9f    ; 02a74: s_wait_alu depctr_va_vdst(0)
    dd 0xee06807c, 0x04880000, 0x00000006    ; 02a78: global_store_b32 v[6:7], v9, off scope:SCOPE_DEV
    dd 0xbfc50000    ; 02a84: s_wait_xcnt 0x0
    dd 0xee06807c, 0x01880000, 0x00000004    ; 02a88: global_store_b32 v[4:5], v3, off scope:SCOPE_DEV
    dd 0xbfa001d2    ; 02a94: s_branch 466
    dd 0xbe81007e    ; 02a98: s_mov_b32 s1, exec_lo
    dd 0x7d9800ff, 0x00000120    ; 02a9c: v_cmpx_gt_u32_e32 0x120, v0
    dd 0xbfa5000f    ; 02aa4: s_cbranch_execz 15
    dd 0xbf88ff83    ; 02aa8: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf448084, 0x00000080, 0x02000006    ; 02aac: v_dual_lshlrev_b32 v6, 4, v0 :: v_dual_mov_b32 v2, 0
    dd 0x7c9800a0    ; 02ab8: v_cmp_gt_u32_e32 vcc_lo, 32, v0
    dd 0xbf870002    ; 02abc: s_delay_alu instid0(VALU_DEP_2)
    dd 0xca100102, 0x03040102    ; 02ac0: v_dual_mov_b32 v3, v2 :: v_dual_mov_b32 v4, v2
    dd 0x7e0a0302    ; 02ac8: v_mov_b32_e32 v5, v2
    dd 0xbf880f9f    ; 02acc: s_wait_alu depctr_va_vdst(0)
    dd 0xdb7c0000, 0x00000206    ; 02ad0: ds_store_b128 v6, v[2:5]
    dd 0x8b7e6a7e    ; 02ad8: s_and_b32 exec_lo, exec_lo, vcc_lo
    dd 0xdb7c1000, 0x00000206    ; 02adc: ds_store_b128 v6, v[2:5] offset:4096
    dd 0x8c7e017e    ; 02ae4: s_or_b32 exec_lo, exec_lo, s1
    dd 0xbfc60000    ; 02ae8: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 02aec: s_barrier_signal -1
    dd 0xbf94ffff    ; 02af0: s_barrier_wait 0xffff
    dd 0xbe92007e    ; 02af4: s_mov_b32 s18, exec_lo
    dd 0x7d880041    ; 02af8: v_cmpx_gt_i32_e32 s65, v0
    dd 0xbfa501a8    ; 02afc: s_cbranch_execz 424
    dd 0xbf88ff83    ; 02b00: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf408038, 0x00000080, 0x10000002    ; 02b04: v_dual_add_nc_u32 v2, s56, v0 :: v_dual_mov_b32 v16, 0
    dd 0x7e220280    ; 02b10: v_mov_b32_e32 v17, 0
    dd 0xbe950080    ; 02b14: s_mov_b32 s21, 0
    dd 0xbf870002    ; 02b18: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd6fa000e, 0x02003b02    ; 02b1c: v_mad_nc_u64_u32 v[14:15], v2, s29, 0
    dd 0xbe940015    ; 02b24: s_mov_b32 s20, s21
    dd 0xbe960015    ; 02b28: s_mov_b32 s22, s21
    dd 0xbe970015    ; 02b2c: s_mov_b32 s23, s21
    dd 0xbe980015    ; 02b30: s_mov_b32 s24, s21
    dd 0xbe990015    ; 02b34: s_mov_b32 s25, s21
    dd 0x3410049f    ; 02b38: v_ashrrev_i32_e32 v8, 31, v2
    dd 0x7e043a14    ; 02b3c: v_mov_b64_e32 v[2:3], s[20:21]
    dd 0x7e083a16    ; 02b40: v_mov_b64_e32 v[4:5], s[22:23]
    dd 0x7e0c3a18    ; 02b44: v_mov_b64_e32 v[6:7], s[24:25]
    dd 0xbf870114    ; 02b48: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd635000f, 0x043c3b08    ; 02b4c: v_mad_u32 v15, v8, s29, v15
    dd 0x7e183b06    ; 02b54: v_mov_b64_e32 v[12:13], v[6:7]
    dd 0xbf870224    ; 02b58: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0x7e143b04    ; 02b5c: v_mov_b64_e32 v[10:11], v[4:5]
    dd 0x7e103b02    ; 02b60: v_mov_b64_e32 v[8:9], v[2:3]
    dd 0xd652000e, 0x00a9050e    ; 02b64: v_lshl_add_u64 v[14:15], v[14:15], 2, s[42:43]
    dd 0xbfa0002a    ; 02b6c: s_branch 42
    dd 0x8c7e167e    ; 02b70: s_or_b32 exec_lo, exec_lo, s22
    dd 0xd5010014, 0x01a90280    ; 02b74: v_cndmask_b32_e64 v20, 0, 1, vcc_lo
    dd 0x7c942685    ; 02b7c: v_cmp_eq_u32_e32 vcc_lo, 5, v19
    dd 0xd44a0001, 0x02022684    ; 02b80: v_cmp_eq_u32_e64 s1, 4, v19
    dd 0xd44a0002, 0x02022683    ; 02b88: v_cmp_eq_u32_e64 s2, 3, v19
    dd 0xd44a0003, 0x02022682    ; 02b90: v_cmp_eq_u32_e64 s3, 2, v19
    dd 0xd44a0004, 0x02022681    ; 02b98: v_cmp_eq_u32_e64 s4, 1, v19
    dd 0xd44a0005, 0x02022680    ; 02ba0: v_cmp_eq_u32_e64 s5, 0, v19
    dd 0x4a262911    ; 02ba8: v_add_nc_u32_e32 v19, v17, v20
    dd 0xcf24910d, 0x6a12010c, 0x0c01120d    ; 02bac: v_dual_cndmask_b32 v13, v13, v18, vcc_lo :: v_dual_cndmask_b32 v12, v12, v18, s1
    dd 0xcf24910b, 0x0212010a, 0x0a03120b    ; 02bb8: v_dual_cndmask_b32 v11, v11, v18, s2 :: v_dual_cndmask_b32 v10, v10, v18, s3
    dd 0xbf870004    ; 02bc4: s_delay_alu instid0(VALU_DEP_4)
    dd 0xcf249109, 0x04120108, 0x08051209    ; 02bc8: v_dual_cndmask_b32 v9, v9, v18, s4 :: v_dual_cndmask_b32 v8, v8, v18, s5
    dd 0xd5010007, 0x01a82907    ; 02bd4: v_cndmask_b32_e64 v7, v7, s20, vcc_lo
    dd 0xd5010006, 0x00042906    ; 02bdc: v_cndmask_b32_e64 v6, v6, s20, s1
    dd 0xd5010005, 0x00082905    ; 02be4: v_cndmask_b32_e64 v5, v5, s20, s2
    dd 0xd5010004, 0x000c2904    ; 02bec: v_cndmask_b32_e64 v4, v4, s20, s3
    dd 0xd5010003, 0x00102903    ; 02bf4: v_cndmask_b32_e64 v3, v3, s20, s4
    dd 0xd5010002, 0x00142902    ; 02bfc: v_cndmask_b32_e64 v2, v2, s20, s5
    dd 0x8c7e137e    ; 02c04: s_or_b32 exec_lo, exec_lo, s19
    dd 0x81148114    ; 02c08: s_add_co_i32 s20, s20, 1
    dd 0x7e220313    ; 02c0c: v_mov_b32_e32 v17, v19
    dd 0xbf071d14    ; 02c10: s_cmp_lg_u32 s20, s29
    dd 0xbfa100bc    ; 02c14: s_cbranch_scc0 188
    dd 0xbf870001    ; 02c18: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7c9a221e    ; 02c1c: v_cmp_ne_u32_e32 vcc_lo, s30, v17
    dd 0x4a2422c1    ; 02c20: v_add_nc_u32_e32 v18, -1, v17
    dd 0x84828214    ; 02c24: s_lshl_b64 s[2:3], s[20:21], 2
    dd 0x7e26021e    ; 02c28: v_mov_b32_e32 v19, s30
    dd 0xbf88ff83    ; 02c2c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x50281c02    ; 02c30: v_add_nc_u64_e32 v[20:21], s[2:3], v[14:15]
    dd 0xa9820228    ; 02c34: s_add_nc_u64 s[2:3], s[40:41], s[2:3]
    dd 0xd44a0001, 0x02022481    ; 02c38: v_cmp_eq_u32_e64 s1, 1, v18
    dd 0xbf887f9f    ; 02c40: s_wait_alu depctr_va_vdst(7)
    dd 0xee050002, 0x00000016, 0x00000010    ; 02c44: global_load_b32 v22, v16, s[2:3]
    dd 0xbfc50000    ; 02c50: s_wait_xcnt 0x0
    dd 0xd44a0002, 0x02022482    ; 02c54: v_cmp_eq_u32_e64 s2, 2, v18
    dd 0xd44a0003, 0x02022483    ; 02c5c: v_cmp_eq_u32_e64 s3, 3, v18
    dd 0xbf883f9f    ; 02c64: s_wait_alu depctr_va_vdst(3)
    dd 0xee05007c, 0x00000014, 0x00000014    ; 02c68: global_load_b32 v20, v[20:21], off
    dd 0xd44a0004, 0x02022484    ; 02c74: v_cmp_eq_u32_e64 s4, 4, v18
    dd 0xd44a0005, 0x02022485    ; 02c7c: v_cmp_eq_u32_e64 s5, 5, v18
    dd 0xd5010012, 0x00061308    ; 02c84: v_cndmask_b32_e64 v18, v8, v9, s1
    dd 0xbf870091    ; 02c8c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010012, 0x000a1512    ; 02c90: v_cndmask_b32_e64 v18, v18, v10, s2
    dd 0xd5010012, 0x000e1712    ; 02c98: v_cndmask_b32_e64 v18, v18, v11, s3
    dd 0xbf8700a1    ; 02ca0: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd5010012, 0x00121912    ; 02ca4: v_cndmask_b32_e64 v18, v18, v12, s4
    dd 0xbfc00000    ; 02cac: s_wait_loadcnt 0x0
    dd 0xcf244112, 0x050d0114, 0x12001615    ; 02cb0: v_dual_cndmask_b32 v21, v18, v13, s5 :: v_dual_add_f32 v18, v20, v22
    dd 0xbf8704a1    ; 02cbc: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xd4140001, 0x02022b12    ; 02cc0: v_cmp_gt_f32_e64 s1, v18, v21
    dd 0x8c01016a    ; 02cc8: s_or_b32 s1, vcc_lo, s1
    dd 0xbe932001    ; 02ccc: s_and_saveexec_b32 s19, s1
    dd 0xbfa5ffcc    ; 02cd0: s_cbranch_execz 65484
    dd 0x7c88221e    ; 02cd4: v_cmp_gt_i32_e32 vcc_lo, s30, v17
    dd 0xd4430001, 0x0202221e    ; 02cd8: v_cmp_le_i32_e64 s1, s30, v17
    dd 0xbf870091    ; 02ce0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5227c13, 0x00062280    ; 02ce4: v_subrev_co_ci_u32_e64 v19, null, 0, v17, s1
    dd 0xd4410001, 0x02022680    ; 02cec: v_cmp_lt_i32_e64 s1, 0, v19
    dd 0xbf88ff83    ; 02cf4: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a2826c1    ; 02cf8: v_add_nc_u32_e32 v20, -1, v19
    dd 0xbf870001    ; 02cfc: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd44a0002, 0x02022881    ; 02d00: v_cmp_eq_u32_e64 s2, 1, v20
    dd 0xd44a0003, 0x02022882    ; 02d08: v_cmp_eq_u32_e64 s3, 2, v20
    dd 0xd44a0004, 0x02022883    ; 02d10: v_cmp_eq_u32_e64 s4, 3, v20
    dd 0xd44a0005, 0x02022884    ; 02d18: v_cmp_eq_u32_e64 s5, 4, v20
    dd 0xd44a0006, 0x02022885    ; 02d20: v_cmp_eq_u32_e64 s6, 5, v20
    dd 0xd5010014, 0x000a1308    ; 02d28: v_cndmask_b32_e64 v20, v8, v9, s2
    dd 0xbf870091    ; 02d30: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010014, 0x000e1514    ; 02d34: v_cndmask_b32_e64 v20, v20, v10, s3
    dd 0xd5010014, 0x00121714    ; 02d3c: v_cndmask_b32_e64 v20, v20, v11, s4
    dd 0xbf870091    ; 02d44: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010014, 0x00161914    ; 02d48: v_cndmask_b32_e64 v20, v20, v12, s5
    dd 0xd5010014, 0x001a1b14    ; 02d50: v_cndmask_b32_e64 v20, v20, v13, s6
    dd 0xbf8704a1    ; 02d58: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xd4140002, 0x02022912    ; 02d5c: v_cmp_gt_f32_e64 s2, v18, v20
    dd 0x8b010201    ; 02d64: s_and_b32 s1, s1, s2
    dd 0xbe962001    ; 02d68: s_and_saveexec_b32 s22, s1
    dd 0xbfa5ff80    ; 02d6c: s_cbranch_execz 65408
    dd 0xbe970080    ; 02d70: s_mov_b32 s23, 0
    dd 0x7e280313    ; 02d74: v_mov_b32_e32 v20, v19
    dd 0xbf870001    ; 02d78: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4a2628c1    ; 02d7c: v_add_nc_u32_e32 v19, -1, v20
    dd 0xd44a0001, 0x02022885    ; 02d80: v_cmp_eq_u32_e64 s1, 5, v20
    dd 0xd44a0002, 0x02022884    ; 02d88: v_cmp_eq_u32_e64 s2, 4, v20
    dd 0xd44a0003, 0x02022883    ; 02d90: v_cmp_eq_u32_e64 s3, 3, v20
    dd 0xd44a0004, 0x02022882    ; 02d98: v_cmp_eq_u32_e64 s4, 2, v20
    dd 0xd44a0005, 0x02022881    ; 02da0: v_cmp_eq_u32_e64 s5, 1, v20
    dd 0xd44a0006, 0x02022880    ; 02da8: v_cmp_eq_u32_e64 s6, 0, v20
    dd 0xd44c0007, 0x02022882    ; 02db0: v_cmp_gt_u32_e64 s7, 2, v20
    dd 0x4a2828c2    ; 02db8: v_add_nc_u32_e32 v20, -2, v20
    dd 0xd44a0008, 0x02022681    ; 02dbc: v_cmp_eq_u32_e64 s8, 1, v19
    dd 0xd44a0009, 0x02022682    ; 02dc4: v_cmp_eq_u32_e64 s9, 2, v19
    dd 0xd44a000a, 0x02022683    ; 02dcc: v_cmp_eq_u32_e64 s10, 3, v19
    dd 0xd44a000b, 0x02022684    ; 02dd4: v_cmp_eq_u32_e64 s11, 4, v19
    dd 0xd44a000c, 0x02022685    ; 02ddc: v_cmp_eq_u32_e64 s12, 5, v19
    dd 0xd44a000d, 0x02022881    ; 02de4: v_cmp_eq_u32_e64 s13, 1, v20
    dd 0xd44a000e, 0x02022882    ; 02dec: v_cmp_eq_u32_e64 s14, 2, v20
    dd 0xd44a000f, 0x02022883    ; 02df4: v_cmp_eq_u32_e64 s15, 3, v20
    dd 0xd44a0010, 0x02022884    ; 02dfc: v_cmp_eq_u32_e64 s16, 4, v20
    dd 0xd44a0011, 0x02022885    ; 02e04: v_cmp_eq_u32_e64 s17, 5, v20
    dd 0xcf249108, 0x08090102, 0x15080314    ; 02e0c: v_dual_cndmask_b32 v20, v8, v9, s8 :: v_dual_cndmask_b32 v21, v2, v3, s8
    dd 0xbf870091    ; 02e18: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf249114, 0x090a0115, 0x15090414    ; 02e1c: v_dual_cndmask_b32 v20, v20, v10, s9 :: v_dual_cndmask_b32 v21, v21, v4, s9
    dd 0xcf249114, 0x0a0b0115, 0x150a0514    ; 02e28: v_dual_cndmask_b32 v20, v20, v11, s10 :: v_dual_cndmask_b32 v21, v21, v5, s10
    dd 0xbf870091    ; 02e34: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf249114, 0x0b0c0115, 0x150b0614    ; 02e38: v_dual_cndmask_b32 v20, v20, v12, s11 :: v_dual_cndmask_b32 v21, v21, v6, s11
    dd 0xcf249114, 0x0c0d0115, 0x150c0714    ; 02e44: v_dual_cndmask_b32 v20, v20, v13, s12 :: v_dual_cndmask_b32 v21, v21, v7, s12
    dd 0xbf870231    ; 02e50: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_4)
    dd 0xcf24910d, 0x0114010c, 0x0c02140d    ; 02e54: v_dual_cndmask_b32 v13, v13, v20, s1 :: v_dual_cndmask_b32 v12, v12, v20, s2
    dd 0xcf24910b, 0x0314010a, 0x0a04140b    ; 02e60: v_dual_cndmask_b32 v11, v11, v20, s3 :: v_dual_cndmask_b32 v10, v10, v20, s4
    dd 0xcf249109, 0x05140108, 0x08061409    ; 02e6c: v_dual_cndmask_b32 v9, v9, v20, s5 :: v_dual_cndmask_b32 v8, v8, v20, s6
    dd 0xcf249107, 0x01150106, 0x06021507    ; 02e78: v_dual_cndmask_b32 v7, v7, v21, s1 :: v_dual_cndmask_b32 v6, v6, v21, s2
    dd 0xcf249105, 0x03150104, 0x04041505    ; 02e84: v_dual_cndmask_b32 v5, v5, v21, s3 :: v_dual_cndmask_b32 v4, v4, v21, s4
    dd 0xcf249103, 0x05150102, 0x02061503    ; 02e90: v_dual_cndmask_b32 v3, v3, v21, s5 :: v_dual_cndmask_b32 v2, v2, v21, s6
    dd 0xbf870094    ; 02e9c: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010014, 0x00361308    ; 02ea0: v_cndmask_b32_e64 v20, v8, v9, s13
    dd 0xd5010014, 0x003a1514    ; 02ea8: v_cndmask_b32_e64 v20, v20, v10, s14
    dd 0xbf870091    ; 02eb0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010014, 0x003e1714    ; 02eb4: v_cndmask_b32_e64 v20, v20, v11, s15
    dd 0xd5010014, 0x00421914    ; 02ebc: v_cndmask_b32_e64 v20, v20, v12, s16
    dd 0xbf870091    ; 02ec4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010014, 0x00461b14    ; 02ec8: v_cndmask_b32_e64 v20, v20, v13, s17
    dd 0xd41b0001, 0x02022912    ; 02ed0: v_cmp_ngt_f32_e64 s1, v18, v20
    dd 0x8c010107    ; 02ed8: s_or_b32 s1, s7, s1
    dd 0xbf870499    ; 02edc: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8b01017e    ; 02ee0: s_and_b32 s1, exec_lo, s1
    dd 0x8c171701    ; 02ee4: s_or_b32 s23, s1, s23
    dd 0xbf870009    ; 02ee8: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x917e177e    ; 02eec: s_and_not1_b32 exec_lo, exec_lo, s23
    dd 0xbfa6ffa0    ; 02ef0: s_cbranch_execnz 65440
    dd 0x8c7e177e    ; 02ef4: s_or_b32 exec_lo, exec_lo, s23
    dd 0xbfa0ff1d    ; 02ef8: s_branch 65309
    dd 0xbe8100c1    ; 02efc: s_mov_b32 s1, -1
    dd 0xbe980080    ; 02f00: s_mov_b32 s24, 0
    dd 0xbfa00114    ; 02f04: s_branch 276
    dd 0x7e120280    ; 02f08: v_mov_b32_e32 v9, 0
    dd 0xbe820080    ; 02f0c: s_mov_b32 s2, 0
    dd 0xbf870009    ; 02f10: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbf068102    ; 02f14: s_cmp_eq_u32 s2, 1
    dd 0x986a80c1    ; 02f18: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf068202    ; 02f1c: s_cmp_eq_u32 s2, 2
    dd 0x02100702    ; 02f20: v_cndmask_b32_e32 v8, v2, v3, vcc_lo
    dd 0x986a80c1    ; 02f24: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf068302    ; 02f28: s_cmp_eq_u32 s2, 3
    dd 0x980180c1    ; 02f2c: s_cselect_b32 s1, -1, 0
    dd 0xbf8700c1    ; 02f30: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_1)
    dd 0x02100908    ; 02f34: v_cndmask_b32_e32 v8, v8, v4, vcc_lo
    dd 0xbf068402    ; 02f38: s_cmp_eq_u32 s2, 4
    dd 0x986a80c1    ; 02f3c: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf068502    ; 02f40: s_cmp_eq_u32 s2, 5
    dd 0xd5010008, 0x00060b08    ; 02f44: v_cndmask_b32_e64 v8, v8, v5, s1
    dd 0x980180c1    ; 02f4c: s_cselect_b32 s1, -1, 0
    dd 0x81028102    ; 02f50: s_add_co_i32 s2, s2, 1
    dd 0xbf870099    ; 02f54: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xbf06021e    ; 02f58: s_cmp_eq_u32 s30, s2
    dd 0x02100d08    ; 02f5c: v_cndmask_b32_e32 v8, v8, v6, vcc_lo
    dd 0xbf88ff83    ; 02f60: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870091    ; 02f64: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501000a, 0x00060f08    ; 02f68: v_cndmask_b32_e64 v10, v8, v7, s1
    dd 0x3416149f    ; 02f70: v_ashrrev_i32_e32 v11, 31, v10
    dd 0xbf870001    ; 02f74: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd652000a, 0x0439050a    ; 02f78: v_lshl_add_u64 v[10:11], v[10:11], 2, v[14:15]
    dd 0xbf880f9f    ; 02f80: s_wait_alu depctr_va_vdst(0)
    dd 0xee05007c, 0x00000008, 0x0000000a    ; 02f84: global_load_b32 v8, v[10:11], off
    dd 0xbfc00000    ; 02f90: s_wait_loadcnt 0x0
    dd 0x06121109    ; 02f94: v_add_f32_e32 v9, v9, v8
    dd 0xbfa1ffdd    ; 02f98: s_cbranch_scc0 65501
    dd 0xd72c0008, 0x02003d00    ; 02f9c: v_mul_lo_u32 v8, v0, s30
    dd 0xbf06811e    ; 02fa4: s_cmp_eq_u32 s30, 1
    dd 0xbf8701d2    ; 02fa8: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_4) | instid1(VALU_DEP_3)
    dd 0x062412ff, 0x1e3ce508    ; 02fac: v_add_f32_e32 v18, 0x1e3ce508, v9
    dd 0xbe850080    ; 02fb4: s_mov_b32 s5, 0
    dd 0x7e120280    ; 02fb8: v_mov_b32_e32 v9, 0
    dd 0x980180c1    ; 02fbc: s_cselect_b32 s1, -1, 0
    dd 0xbe84001e    ; 02fc0: s_mov_b32 s4, s30
    dd 0x30261082    ; 02fc4: v_lshlrev_b32_e32 v19, 2, v8
    dd 0xbf88ff83    ; 02fc8: s_wait_alu depctr_vm_vsrc(0)
    dd 0x3e141082    ; 02fcc: v_lshlrev_b64_e32 v[10:11], 2, v[8:9]
    dd 0xaa820438    ; 02fd0: s_mul_u64 s[2:3], s[56:57], s[4:5]
    dd 0xbf870481    ; 02fd4: s_delay_alu instid0(VALU_DEP_1) | instid1(SALU_CYCLE_1)
    dd 0xd652000c, 0x04290402    ; 02fd8: v_lshl_add_u64 v[12:13], s[2:3], 2, v[10:11]
    dd 0xbf870001    ; 02fe0: s_delay_alu instid0(VALU_DEP_1)
    dd 0x5014182e    ; 02fe4: v_add_nc_u64_e32 v[10:11], s[46:47], v[12:13]
    dd 0x50181830    ; 02fe8: v_add_nc_u64_e32 v[12:13], s[48:49], v[12:13]
    dd 0xbfa0001e    ; 02fec: s_branch 30
    dd 0xee06807c, 0x08080000, 0x0000000a    ; 02ff0: global_store_b32 v[10:11], v16, off scope:SCOPE_DEV
    dd 0xbfc50000    ; 02ffc: s_wait_xcnt 0x0
    dd 0xbf880f9f    ; 03000: s_wait_alu depctr_va_vdst(0)
    dd 0xee06807c, 0x04880000, 0x0000000c    ; 03004: global_store_b32 v[12:13], v9, off scope:SCOPE_DEV
    dd 0xbf88ff83    ; 03010: s_wait_alu depctr_vm_vsrc(0)
    dd 0x50141484    ; 03014: v_add_nc_u64_e32 v[10:11], 4, v[10:11]
    dd 0xbfc50000    ; 03018: s_wait_xcnt 0x0
    dd 0x50181884    ; 0301c: v_add_nc_u64_e32 v[12:13], 4, v[12:13]
    dd 0xcf410005, 0x00080084, 0x13001309    ; 03020: v_dual_add_nc_u32 v9, s5, v8 :: v_dual_add_nc_u32 v19, 4, v19
    dd 0x81058105    ; 0302c: s_add_co_i32 s5, s5, 1
    dd 0xbf870099    ; 03030: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xbf06051e    ; 03034: s_cmp_eq_u32 s30, s5
    dd 0x32221283    ; 03038: v_lshrrev_b32_e32 v17, 3, v9
    dd 0xd5180009, 0x02010309    ; 0303c: v_lshlrev_b32_e64 v9, v9, 1
    dd 0xbf870092    ; 03044: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x362222ff, 0x1ffffffc    ; 03048: v_and_b32_e32 v17, 0x1ffffffc, v17
    dd 0xd6350010, 0x04451910    ; 03050: v_mad_u32 v16, v16, 12, v17
    dd 0xbf880f9f    ; 03058: s_wait_alu depctr_va_vdst(0)
    dd 0xd8280000, 0x00000910    ; 0305c: ds_or_b32 v16, v9
    dd 0xbfa2004e    ; 03064: s_cbranch_scc1 78
    dd 0xbf068105    ; 03068: s_cmp_eq_u32 s5, 1
    dd 0x986a80c1    ; 0306c: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf068205    ; 03070: s_cmp_eq_u32 s5, 2
    dd 0xbf88ff83    ; 03074: s_wait_alu depctr_vm_vsrc(0)
    dd 0x02120702    ; 03078: v_cndmask_b32_e32 v9, v2, v3, vcc_lo
    dd 0x986a80c1    ; 0307c: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf068305    ; 03080: s_cmp_eq_u32 s5, 3
    dd 0x980280c1    ; 03084: s_cselect_b32 s2, -1, 0
    dd 0xbf8700c1    ; 03088: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_1)
    dd 0x02120909    ; 0308c: v_cndmask_b32_e32 v9, v9, v4, vcc_lo
    dd 0xbf068405    ; 03090: s_cmp_eq_u32 s5, 4
    dd 0x986a80c1    ; 03094: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf068505    ; 03098: s_cmp_eq_u32 s5, 5
    dd 0xd5010009, 0x000a0b09    ; 0309c: v_cndmask_b32_e64 v9, v9, v5, s2
    dd 0x980280c1    ; 030a4: s_cselect_b32 s2, -1, 0
    dd 0x8b031a7e    ; 030a8: s_and_b32 s3, exec_lo, s26
    dd 0xbf870091    ; 030ac: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x02120d09    ; 030b0: v_cndmask_b32_e32 v9, v9, v6, vcc_lo
    dd 0xd5010010, 0x000a0f09    ; 030b4: v_cndmask_b32_e64 v16, v9, v7, s2
    dd 0xbf870001    ; 030bc: s_delay_alu instid0(VALU_DEP_1)
    dd 0x3422209f    ; 030c0: v_ashrrev_i32_e32 v17, 31, v16
    dd 0xbf881f9f    ; 030c4: s_wait_alu depctr_va_vdst(1)
    dd 0xd8341200, 0x00001013    ; 030c8: ds_store_b32 v19, v16 offset:4608
    dd 0xd6520014, 0x04390510    ; 030d0: v_lshl_add_u64 v[20:21], v[16:17], 2, v[14:15]
    dd 0xbf880f9f    ; 030d8: s_wait_alu depctr_va_vdst(0)
    dd 0xee05007c, 0x00000009, 0x00000014    ; 030dc: global_load_b32 v9, v[20:21], off
    dd 0xbfc00000    ; 030e8: s_wait_loadcnt 0x0
    dd 0xd6fc7c11, 0x04262512    ; 030ec: v_div_scale_f32 v17, null, v18, v18, v9
    dd 0xbf88ff83    ; 030f4: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbfc50000    ; 030f8: s_wait_xcnt 0x0
    dd 0xd6fc6a14, 0x04262509    ; 030fc: v_div_scale_f32 v20, vcc_lo, v9, v18, v9
    dd 0xbf8702a2    ; 03104: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(TRANS32_DEP_1)
    dd 0x7e2a5511    ; 03108: v_rcp_f32_e32 v21, v17
    dd 0x7e000000    ; 0310c: v_nop
    dd 0xd6130016, 0x23ca2b11    ; 03110: v_fma_f32 v22, -v17, v21, 1.0
    dd 0xbf870091    ; 03118: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x562a2b16    ; 0311c: v_fmac_f32_e32 v21, v22, v21
    dd 0x102c2b14    ; 03120: v_mul_f32_e32 v22, v20, v21
    dd 0xbf870091    ; 03124: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6130017, 0x24522d11    ; 03128: v_fma_f32 v23, -v17, v22, v20
    dd 0x562c2b17    ; 03130: v_fmac_f32_e32 v22, v23, v21
    dd 0xbf870091    ; 03134: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6130011, 0x24522d11    ; 03138: v_fma_f32 v17, -v17, v22, v20
    dd 0xd6370011, 0x045a2b11    ; 03140: v_div_fmas_f32 v17, v17, v21, v22
    dd 0xbf870091    ; 03148: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6270011, 0x04262511    ; 0314c: v_div_fixup_f32 v17, v17, v18, v9
    dd 0xd5010009, 0x00061311    ; 03154: v_cndmask_b32_e64 v9, v17, v9, s1
    dd 0xbf870001    ; 0315c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x1012123d    ; 03160: v_mul_f32_e32 v9, s61, v9
    dd 0xbeea0003    ; 03164: s_mov_b32 vcc_lo, s3
    dd 0xbfa4ffa1    ; 03168: s_cbranch_vccnz 65441
    dd 0xee06807c, 0x08000000, 0x0000000a    ; 0316c: global_store_b32 v[10:11], v16, off
    dd 0xbf880f9f    ; 03178: s_wait_alu depctr_va_vdst(0)
    dd 0xee06807c, 0x04800000, 0x0000000c    ; 0317c: global_store_b32 v[12:13], v9, off
    dd 0x4a2226ff, 0x0000a800    ; 03188: v_add_nc_u32_e32 v17, 0xa800, v19
    dd 0xbf880f9f    ; 03190: s_wait_alu depctr_va_vdst(0)
    dd 0xd8386000, 0x00091011    ; 03194: ds_store_2addr_b32 v17, v16, v9 offset1:96
    dd 0xbfa0ff9c    ; 0319c: s_branch 65436
    dd 0x8c7e127e    ; 031a0: s_or_b32 exec_lo, exec_lo, s18
    dd 0xbfa00cb2    ; 031a4: s_branch 3250
    dd 0xbf880f9f    ; 031a8: s_wait_alu depctr_va_vdst(0)
    dd 0xee06807c, 0x04800000, 0x00000006    ; 031ac: global_store_b32 v[6:7], v9, off
    dd 0xee06807c, 0x01800000, 0x00000004    ; 031b8: global_store_b32 v[4:5], v3, off
    dd 0xbfc50000    ; 031c4: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 031c8: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a0816ff, 0x0000a800    ; 031cc: v_add_nc_u32_e32 v4, 0xa800, v11
    dd 0xbf880f9f    ; 031d4: s_wait_alu depctr_va_vdst(0)
    dd 0xd8386000, 0x00030904    ; 031d8: ds_store_2addr_b32 v4, v9, v3 offset1:96
    dd 0xbf88ff83    ; 031e0: s_wait_alu depctr_vm_vsrc(0)
    dd 0x32060483    ; 031e4: v_lshrrev_b32_e32 v3, 3, v2
    dd 0xd5180002, 0x02010302    ; 031e8: v_lshlrev_b32_e64 v2, v2, 1
    dd 0xbf870092    ; 031f0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x36060684    ; 031f4: v_and_b32_e32 v3, 4, v3
    dd 0xd60b0003, 0x040d1909    ; 031f8: v_mad_u32_u24 v3, v9, 12, v3
    dd 0xbf880f9f    ; 03200: s_wait_alu depctr_va_vdst(0)
    dd 0xd8280000, 0x00000203    ; 03204: ds_or_b32 v3, v2
    dd 0x8c7e077e    ; 0320c: s_or_b32 exec_lo, exec_lo, s7
    dd 0x8b010102    ; 03210: s_and_b32 s1, s2, s1
    dd 0xbe820080    ; 03214: s_mov_b32 s2, 0
    dd 0xbe832001    ; 03218: s_and_saveexec_b32 s3, s1
    dd 0xbf870009    ; 0321c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8d01037e    ; 03220: s_xor_b32 s1, exec_lo, s3
    dd 0xbfa50047    ; 03224: s_cbranch_execz 71
    dd 0xd60b0020, 0x04050738    ; 03228: v_mad_u32_u24 v32, v56, 3, v1
    dd 0x7e420280    ; 03230: v_mov_b32_e32 v33, 0
    dd 0xa002800b    ; 03234: s_add_f32 s2, s11, 0
    dd 0x8b037e1a    ; 03238: s_and_b32 s3, s26, exec_lo
    dd 0xbf870002    ; 0323c: s_delay_alu instid0(VALU_DEP_2)
    dd 0x300c4082    ; 03240: v_lshlrev_b32_e32 v6, 2, v32
    dd 0xbf88ff83    ; 03244: s_wait_alu depctr_vm_vsrc(0)
    dd 0x50044004    ; 03248: v_add_nc_u64_e32 v[2:3], s[4:5], v[32:33]
    dd 0xa0020f02    ; 0324c: s_add_f32 s2, s2, s15
    dd 0xbf881f9f    ; 03250: s_wait_alu depctr_va_vdst(1)
    dd 0xd8341200, 0x00001f06    ; 03254: ds_store_b32 v6, v31 offset:4608
    dd 0xa0020602    ; 0325c: s_add_f32 s2, s2, s6
    dd 0x3e040482    ; 03260: v_lshlrev_b64_e32 v[2:3], 2, v[2:3]
    dd 0xbf87009a    ; 03264: s_delay_alu instid0(SALU_CYCLE_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xa002ff02, 0x1e3ce508    ; 03268: s_add_f32 s2, s2, 0x1e3ce508
    dd 0x5008042e    ; 03270: v_add_nc_u64_e32 v[4:5], s[46:47], v[2:3]
    dd 0x50040430    ; 03274: v_add_nc_u64_e32 v[2:3], s[48:49], v[2:3]
    dd 0xbf870129    ; 03278: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xd6fc7c07, 0x04200402    ; 0327c: v_div_scale_f32 v7, null, s2, s2, v8
    dd 0xd6fc6a09, 0x04200508    ; 03284: v_div_scale_f32 v9, vcc_lo, v8, s2, v8
    dd 0x7e145507    ; 0328c: v_rcp_f32_e32 v10, v7
    dd 0x7e000000    ; 03290: v_nop
    dd 0xbf870095    ; 03294: s_delay_alu instid0(TRANS32_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd613000b, 0x23ca1507    ; 03298: v_fma_f32 v11, -v7, v10, 1.0
    dd 0x5614150b    ; 032a0: v_fmac_f32_e32 v10, v11, v10
    dd 0xbf870091    ; 032a4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x10161509    ; 032a8: v_mul_f32_e32 v11, v9, v10
    dd 0xd613000c, 0x24261707    ; 032ac: v_fma_f32 v12, -v7, v11, v9
    dd 0xbf870091    ; 032b4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x5616150c    ; 032b8: v_fmac_f32_e32 v11, v12, v10
    dd 0xd6130007, 0x24261707    ; 032bc: v_fma_f32 v7, -v7, v11, v9
    dd 0xbf870091    ; 032c4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6370007, 0x042e1507    ; 032c8: v_div_fmas_f32 v7, v7, v10, v11
    dd 0xd6270007, 0x04200507    ; 032d0: v_div_fixup_f32 v7, v7, s2, v8
    dd 0xbf870001    ; 032d8: s_delay_alu instid0(VALU_DEP_1)
    dd 0x100e0e3d    ; 032dc: v_mul_f32_e32 v7, s61, v7
    dd 0xbe82007e    ; 032e0: s_mov_b32 s2, exec_lo
    dd 0xbfa10009    ; 032e4: s_cbranch_scc0 9
    dd 0xbf880f9f    ; 032e8: s_wait_alu depctr_va_vdst(0)
    dd 0xee06807c, 0x0f880000, 0x00000004    ; 032ec: global_store_b32 v[4:5], v31, off scope:SCOPE_DEV
    dd 0xbfc50000    ; 032f8: s_wait_xcnt 0x0
    dd 0xee06807c, 0x03880000, 0x00000002    ; 032fc: global_store_b32 v[2:3], v7, off scope:SCOPE_DEV
    dd 0xbfa0000e    ; 03308: s_branch 14
    dd 0xbf880f9f    ; 0330c: s_wait_alu depctr_va_vdst(0)
    dd 0xee06807c, 0x0f800000, 0x00000004    ; 03310: global_store_b32 v[4:5], v31, off
    dd 0xee06807c, 0x03800000, 0x00000002    ; 0331c: global_store_b32 v[2:3], v7, off
    dd 0xbfc50000    ; 03328: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 0332c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a040cff, 0x0000a800    ; 03330: v_add_nc_u32_e32 v2, 0xa800, v6
    dd 0xbf880f9f    ; 03338: s_wait_alu depctr_va_vdst(0)
    dd 0xd8386000, 0x00071f02    ; 0333c: ds_store_2addr_b32 v2, v31, v7 offset1:96
    dd 0x8c7e017e    ; 03344: s_or_b32 exec_lo, exec_lo, s1
    dd 0xbf870009    ; 03348: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b187e02    ; 0334c: s_and_b32 s24, s2, exec_lo
    dd 0x8c7e097e    ; 03350: s_or_b32 exec_lo, exec_lo, s9
    dd 0xbe810080    ; 03354: s_mov_b32 s1, 0
    dd 0xbf870009    ; 03358: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b6a017e    ; 0335c: s_and_b32 vcc_lo, exec_lo, s1
    dd 0xbfa30c34    ; 03360: s_cbranch_vccz 3124
    dd 0xbf88ff83    ; 03364: s_wait_alu depctr_vm_vsrc(0)
    dd 0xca220080, 0x1f0e0284    ; 03368: v_dual_mov_b32 v31, 0 :: v_dual_lshlrev_b32 v14, 4, v1
    dd 0x7c886e41    ; 03370: v_cmp_gt_i32_e32 vcc_lo, s65, v55
    dd 0xd4440001, 0x02027041    ; 03374: v_cmp_gt_i32_e64 s1, s65, v56
    dd 0xbf870213    ; 0337c: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x50041c28    ; 03380: v_add_nc_u64_e32 v[2:3], s[40:41], v[14:15]
    dd 0x50083c2a    ; 03384: v_add_nc_u64_e32 v[4:5], s[42:43], v[30:31]
    dd 0xbf870003    ; 03388: s_delay_alu instid0(VALU_DEP_3)
    dd 0xcf249080, 0x6a370080, 0x07013806    ; 0338c: v_dual_cndmask_b32 v6, 0, v55, vcc_lo :: v_dual_cndmask_b32 v7, 0, v56, s1
    dd 0xbf882f9f    ; 03398: s_wait_alu depctr_va_vdst(2)
    dd 0xbf850001    ; 0339c: s_clause 0x1
    dd 0xee05c07c, 0x00000026, 0x00020002    ; 033a0: global_load_b128 v[38:41], v[2:3], off offset:512
    dd 0xee05c07c, 0x00000022, 0x00040002    ; 033ac: global_load_b128 v[34:37], v[2:3], off offset:1024
    dd 0xbfc50000    ; 033b8: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 033bc: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf410038, 0x00060038, 0x03000702    ; 033c0: v_dual_add_nc_u32 v2, s56, v6 :: v_dual_add_nc_u32 v3, s56, v7
    dd 0xbf870111    ; 033cc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd6fb0020, 0x0411ff02, 0x00000600    ; 033d0: v_mad_nc_i64_i32 v[32:33], v2, 0x600, v[4:5]
    dd 0xd6fb002a, 0x0411ff03, 0x00000600    ; 033dc: v_mad_nc_i64_i32 v[42:43], v3, 0x600, v[4:5]
    dd 0xbf881f9f    ; 033e8: s_wait_alu depctr_va_vdst(1)
    dd 0xbf850002    ; 033ec: s_clause 0x2
    dd 0xee05c07c, 0x0000000e, 0x00000020    ; 033f0: global_load_b128 v[14:17], v[32:33], off
    dd 0xee05c07c, 0x00000012, 0x00020020    ; 033fc: global_load_b128 v[18:21], v[32:33], off offset:512
    dd 0xee05c07c, 0x00000016, 0x00040020    ; 03408: global_load_b128 v[22:25], v[32:33], off offset:1024
    dd 0xbf880f9f    ; 03414: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850002    ; 03418: s_clause 0x2
    dd 0xee05c07c, 0x00000002, 0x0000002a    ; 0341c: global_load_b128 v[2:5], v[42:43], off
    dd 0xee05c07c, 0x00000006, 0x0002002a    ; 03428: global_load_b128 v[6:9], v[42:43], off offset:512
    dd 0xee05c07c, 0x0000000a, 0x0004002a    ; 03434: global_load_b128 v[10:13], v[42:43], off offset:1024
    dd 0xbe83007e    ; 03440: s_mov_b32 s3, exec_lo
    dd 0xbfc50000    ; 03444: s_wait_xcnt 0x0
    dd 0x7d9800ff, 0x00000120    ; 03448: v_cmpx_gt_u32_e32 0x120, v0
    dd 0xbfa50016    ; 03450: s_cbranch_execz 22
    dd 0xbf88ff83    ; 03454: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf21111f, 0x00000084, 0x2a00001e    ; 03458: v_dual_mov_b32 v30, v31 :: v_dual_lshlrev_b32 v42, 4, v0
    dd 0x7e40031f    ; 03464: v_mov_b32_e32 v32, v31
    dd 0xd44c0002, 0x020200a0    ; 03468: v_cmp_gt_u32_e64 s2, 32, v0
    dd 0x7e42031f    ; 03470: v_mov_b32_e32 v33, v31
    dd 0xbf880f9f    ; 03474: s_wait_alu depctr_va_vdst(0)
    dd 0xdb7c0000, 0x00001e2a    ; 03478: ds_store_b128 v42, v[30:33]
    dd 0x8b7e027e    ; 03480: s_and_b32 exec_lo, exec_lo, s2
    dd 0xbfa50009    ; 03484: s_cbranch_execz 9
    dd 0xbf88ff83    ; 03488: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e3c0280    ; 0348c: v_mov_b32_e32 v30, 0
    dd 0xbf870001    ; 03490: s_delay_alu instid0(VALU_DEP_1)
    dd 0xca10011e, 0x1f20011e    ; 03494: v_dual_mov_b32 v31, v30 :: v_dual_mov_b32 v32, v30
    dd 0x7e42031e    ; 0349c: v_mov_b32_e32 v33, v30
    dd 0xbf880f9f    ; 034a0: s_wait_alu depctr_va_vdst(0)
    dd 0xdb7c1000, 0x00001e2a    ; 034a4: ds_store_b128 v42, v[30:33] offset:4096
    dd 0x8c7e037e    ; 034ac: s_or_b32 exec_lo, exec_lo, s3
    dd 0xbfc10000    ; 034b0: s_wait_storecnt 0x0
    dd 0xbfc80000    ; 034b4: s_wait_loadcnt_dscnt 0x0
    dd 0xbe804ec1    ; 034b8: s_barrier_signal -1
    dd 0xbf94ffff    ; 034bc: s_barrier_wait 0xffff
    dd 0xbe99206a    ; 034c0: s_and_saveexec_b32 s25, vcc_lo
    dd 0xbfa50bda    ; 034c4: s_cbranch_execz 3034
    dd 0xcc294032, 0x1a022928    ; 034c8: v_pk_add_f32 v[50:51], v[40:41], v[20:21]
    dd 0xcc29402e, 0x1a02211c    ; 034d0: v_pk_add_f32 v[46:47], v[28:29], v[16:17]
    dd 0xcc294034, 0x1a022526    ; 034d8: v_pk_add_f32 v[52:53], v[38:39], v[18:19]
    dd 0xcc294030, 0x1a021d1a    ; 034e0: v_pk_add_f32 v[48:49], v[26:27], v[14:15]
    dd 0xcc29402c, 0x1a023124    ; 034e8: v_pk_add_f32 v[44:45], v[36:37], v[24:25]
    dd 0xbf88ff83    ; 034f0: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcc29402a, 0x1a022d22    ; 034f4: v_pk_add_f32 v[42:43], v[34:35], v[22:23]
    dd 0xcc294020, 0x1a021128    ; 034fc: v_pk_add_f32 v[32:33], v[40:41], v[8:9]
    dd 0xcc29401c, 0x1a02091c    ; 03504: v_pk_add_f32 v[28:29], v[28:29], v[4:5]
    dd 0xcc29401e, 0x1a020d26    ; 0350c: v_pk_add_f32 v[30:31], v[38:39], v[6:7]
    dd 0xcc29401a, 0x1a02051a    ; 03514: v_pk_add_f32 v[26:27], v[26:27], v[2:3]
    dd 0xcc294024, 0x1a021924    ; 0351c: v_pk_add_f32 v[36:37], v[36:37], v[12:13]
    dd 0xcc294022, 0x1a021522    ; 03524: v_pk_add_f32 v[34:35], v[34:35], v[10:11]
    dd 0x3a4c72c0    ; 0352c: v_xor_b32_e32 v38, 64, v57
    dd 0xd62a0027, 0x04ba6330    ; 03530: v_max3_num_f32 v39, v48, v49, v46
    dd 0xd62a0028, 0x04ca6b34    ; 03538: v_max3_num_f32 v40, v52, v53, v50
    dd 0xd62a0029, 0x04b2572a    ; 03540: v_max3_num_f32 v41, v42, v43, v44
    dd 0xd62a003a, 0x0472371a    ; 03548: v_max3_num_f32 v58, v26, v27, v28
    dd 0xd62a003b, 0x04823f1e    ; 03550: v_max3_num_f32 v59, v30, v31, v32
    dd 0xd62a003c, 0x04924722    ; 03558: v_max3_num_f32 v60, v34, v35, v36
    dd 0xd62a0027, 0x04a25f27    ; 03560: v_max3_num_f32 v39, v39, v47, v40
    dd 0xbf870113    ; 03568: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd62a0028, 0x04ee3b3a    ; 0356c: v_max3_num_f32 v40, v58, v29, v59
    dd 0xd62a0027, 0x04a66727    ; 03574: v_max3_num_f32 v39, v39, v51, v41
    dd 0xbf870112    ; 0357c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd62a0028, 0x04f24328    ; 03580: v_max3_num_f32 v40, v40, v33, v60
    dd 0x2c765b27    ; 03588: v_max_num_f32_e32 v59, v39, v45
    dd 0xbf870112    ; 0358c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x2c4e4b28    ; 03590: v_max_num_f32_e32 v39, v40, v37
    dd 0x7e5002fa, 0xff01613b    ; 03594: v_mov_b32_dpp v40, v59 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf870112    ; 0359c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x7e5202fa, 0xff016127    ; 035a0: v_mov_b32_dpp v41, v39 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0x2c50513b    ; 035a8: v_max_num_f32_e32 v40, v59, v40
    dd 0xbf870112    ; 035ac: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x2c525327    ; 035b0: v_max_num_f32_e32 v41, v39, v41
    dd 0x7e7402fa, 0xff016228    ; 035b4: v_mov_b32_dpp v58, v40 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870092    ; 035bc: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x7e7802fa, 0xff016229    ; 035c0: v_mov_b32_dpp v60, v41 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xca947528, 0x28287929    ; 035c8: v_dual_max_num_f32 v40, v40, v58 :: v_dual_max_num_f32 v41, v41, v60
    dd 0xbf870111    ; 035d0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x7e7402fa, 0xff016428    ; 035d4: v_mov_b32_dpp v58, v40 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0x7e7802fa, 0xff016429    ; 035dc: v_mov_b32_dpp v60, v41 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 035e4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xca947528, 0x28287929    ; 035e8: v_dual_max_num_f32 v40, v40, v58 :: v_dual_max_num_f32 v41, v41, v60
    dd 0x7e7402fa, 0xff016828    ; 035f0: v_mov_b32_dpp v58, v40 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf870092    ; 035f8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x7e7802fa, 0xff016829    ; 035fc: v_mov_b32_dpp v60, v41 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xca947528, 0x28287929    ; 03604: v_dual_max_num_f32 v40, v40, v58 :: v_dual_max_num_f32 v41, v41, v60
    dd 0xbf880f9f    ; 0360c: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x3c002826    ; 03610: ds_bpermute_b32 v60, v38, v40
    dd 0xdacc0000, 0x3a002926    ; 03618: ds_bpermute_b32 v58, v38, v41
    dd 0xbfc60001    ; 03620: s_wait_dscnt 0x1
    dd 0x2c507928    ; 03624: v_max_num_f32_e32 v40, v40, v60
    dd 0xbf870001    ; 03628: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd412000d, 0x0202513b    ; 0362c: v_cmp_eq_f32_e64 s13, v59, v40
    dd 0xd412000c, 0x0202512d    ; 03634: v_cmp_eq_f32_e64 s12, v45, v40
    dd 0xd412000b, 0x0202512c    ; 0363c: v_cmp_eq_f32_e64 s11, v44, v40
    dd 0xd412000a, 0x0202512b    ; 03644: v_cmp_eq_f32_e64 s10, v43, v40
    dd 0xd4120009, 0x0202512a    ; 0364c: v_cmp_eq_f32_e64 s9, v42, v40
    dd 0xd4120008, 0x02025133    ; 03654: v_cmp_eq_f32_e64 s8, v51, v40
    dd 0xd4120007, 0x02025132    ; 0365c: v_cmp_eq_f32_e64 s7, v50, v40
    dd 0xd4120006, 0x02025135    ; 03664: v_cmp_eq_f32_e64 s6, v53, v40
    dd 0xd4120005, 0x02025134    ; 0366c: v_cmp_eq_f32_e64 s5, v52, v40
    dd 0xd4120004, 0x0202512f    ; 03674: v_cmp_eq_f32_e64 s4, v47, v40
    dd 0xd4120003, 0x0202512e    ; 0367c: v_cmp_eq_f32_e64 s3, v46, v40
    dd 0xd4120002, 0x02025131    ; 03684: v_cmp_eq_f32_e64 s2, v49, v40
    dd 0x7c245130    ; 0368c: v_cmp_eq_f32_e32 vcc_lo, v48, v40
    dd 0xbf88ff87    ; 03690: s_wait_alu depctr_vm_vsrc(1)
    dd 0xd5010028, 0x00311680    ; 03694: v_cndmask_b32_e64 v40, 0, 11, s12
    dd 0xbe8f080d    ; 0369c: s_ctz_i32_b32 s15, s13
    dd 0xbf07800d    ; 036a0: s_cmp_lg_u32 s13, 0
    dd 0x9829800f    ; 036a4: s_cselect_b32 s41, s15, 0
    dd 0xbf8704a1    ; 036a8: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xd5010028, 0x002d1528    ; 036ac: v_cndmask_b32_e64 v40, v40, 10, s11
    dd 0x810ec10d    ; 036b4: s_add_co_i32 s14, s13, -1
    dd 0x8b0e0e0d    ; 036b8: s_and_b32 s14, s13, s14
    dd 0xbf870091    ; 036bc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010028, 0x00291328    ; 036c0: v_cndmask_b32_e64 v40, v40, 9, s10
    dd 0xd5010028, 0x00251128    ; 036c8: v_cndmask_b32_e64 v40, v40, 8, s9
    dd 0xbf870091    ; 036d0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010028, 0x00210f28    ; 036d4: v_cndmask_b32_e64 v40, v40, 7, s8
    dd 0xd5010028, 0x001d0d28    ; 036dc: v_cndmask_b32_e64 v40, v40, 6, s7
    dd 0xbf870091    ; 036e4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010028, 0x00190b28    ; 036e8: v_cndmask_b32_e64 v40, v40, 5, s6
    dd 0xd5010028, 0x00150928    ; 036f0: v_cndmask_b32_e64 v40, v40, 4, s5
    dd 0xbf870091    ; 036f8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010028, 0x00110728    ; 036fc: v_cndmask_b32_e64 v40, v40, 3, s4
    dd 0xd5010028, 0x000d0528    ; 03704: v_cndmask_b32_e64 v40, v40, 2, s3
    dd 0xbf870091    ; 0370c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010028, 0x00090328    ; 03710: v_cndmask_b32_e64 v40, v40, 1, s2
    dd 0xd5010028, 0x01a90128    ; 03718: v_cndmask_b32_e64 v40, v40, 0, vcc_lo
    dd 0xbf870091    ; 03720: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf452085, 0x00280083, 0x3c40283b    ; 03724: v_dual_lshlrev_b32 v59, 5, v40 :: v_dual_bitop2_b32 v60, 3, v40 bitop3:0x40
    dd 0x367676ff, 0x7fffff80    ; 03730: v_and_b32_e32 v59, 0x7fffff80, v59
    dd 0xbf870001    ; 03738: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd658003b, 0x04e6773c    ; 0373c: v_or3_b32 v59, v60, v59, v57
    dd 0xbfa10025    ; 03744: s_cbranch_scc0 37
    dd 0xbf870091    ; 03748: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003c, 0x003676ff, 0x7fffffff    ; 0374c: v_cndmask_b32_e64 v60, 0x7fffffff, v59, s13
    dd 0x7e7a02fa, 0xff01613c    ; 03758: v_mov_b32_dpp v61, v60 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 03760: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x22787b3c    ; 03764: v_min_i32_e32 v60, v60, v61
    dd 0x7e7a02fa, 0xff01623c    ; 03768: v_mov_b32_dpp v61, v60 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 03770: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x22787b3c    ; 03774: v_min_i32_e32 v60, v60, v61
    dd 0x7e7a02fa, 0xff01643c    ; 03778: v_mov_b32_dpp v61, v60 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 03780: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x22787b3c    ; 03784: v_min_i32_e32 v60, v60, v61
    dd 0x7e7a02fa, 0xff01683c    ; 03788: v_mov_b32_dpp v61, v60 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf8700d1    ; 03790: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_4) | instid1(VALU_DEP_1)
    dd 0x22787b3c    ; 03794: v_min_i32_e32 v60, v60, v61
    dd 0xbf880f9f    ; 03798: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x3d003c26    ; 0379c: ds_bpermute_b32 v61, v38, v60
    dd 0xbfc60000    ; 037a4: s_wait_dscnt 0x0
    dd 0x22787b3c    ; 037a8: v_min_i32_e32 v60, v60, v61
    dd 0xd44a000e, 0x0202793b    ; 037ac: v_cmp_eq_u32_e64 s14, v59, v60
    dd 0x8b0d0e0d    ; 037b4: s_and_b32 s13, s13, s14
    dd 0xbf88ff83    ; 037b8: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd501003c, 0x00350280    ; 037bc: v_cndmask_b32_e64 v60, 0, 1, s13
    dd 0xbf8704b1    ; 037c4: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xd44d000d, 0x02027880    ; 037c8: v_cmp_ne_u32_e64 s13, 0, v60
    dd 0xbf06800d    ; 037d0: s_cmp_eq_u32 s13, 0
    dd 0xbe8d080d    ; 037d4: s_ctz_i32_b32 s13, s13
    dd 0x98290d0f    ; 037d8: s_cselect_b32 s41, s15, s13
    dd 0xbfc60000    ; 037dc: s_wait_dscnt 0x0
    dd 0xcf289129, 0x003a010e, 0x3a0c1929    ; 037e0: v_dual_max_num_f32 v41, v41, v58 :: v_dual_cndmask_b32 v58, v14, v25, s12
    dd 0xbf870112    ; 037ec: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd7600027, 0x0200533b    ; 037f0: v_readlane_b32 s39, v59, s41
    dd 0xd4120017, 0x02025327    ; 037f8: v_cmp_eq_f32_e64 s23, v39, v41
    dd 0xbf870003    ; 03800: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd501003a, 0x002e313a    ; 03804: v_cndmask_b32_e64 v58, v58, v24, s11
    dd 0xd4120016, 0x02025325    ; 0380c: v_cmp_eq_f32_e64 s22, v37, v41
    dd 0xd412000b, 0x02025324    ; 03814: v_cmp_eq_f32_e64 s11, v36, v41
    dd 0xd412000c, 0x02025323    ; 0381c: v_cmp_eq_f32_e64 s12, v35, v41
    dd 0xd412000d, 0x02025322    ; 03824: v_cmp_eq_f32_e64 s13, v34, v41
    dd 0xd412000e, 0x02025321    ; 0382c: v_cmp_eq_f32_e64 s14, v33, v41
    dd 0xd412000f, 0x02025320    ; 03834: v_cmp_eq_f32_e64 s15, v32, v41
    dd 0xd4120010, 0x0202531f    ; 0383c: v_cmp_eq_f32_e64 s16, v31, v41
    dd 0xd4120011, 0x0202531e    ; 03844: v_cmp_eq_f32_e64 s17, v30, v41
    dd 0xd4120012, 0x0202531d    ; 0384c: v_cmp_eq_f32_e64 s18, v29, v41
    dd 0xd4120013, 0x0202531c    ; 03854: v_cmp_eq_f32_e64 s19, v28, v41
    dd 0xd4120014, 0x0202531b    ; 0385c: v_cmp_eq_f32_e64 s20, v27, v41
    dd 0xd4120015, 0x0202531a    ; 03864: v_cmp_eq_f32_e64 s21, v26, v41
    dd 0xbf88ff83    ; 0386c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd5010029, 0x002a2f3a    ; 03870: v_cndmask_b32_e64 v41, v58, v23, s10
    dd 0xd501003a, 0x00591680    ; 03878: v_cndmask_b32_e64 v58, 0, 11, s22
    dd 0xbe8a0817    ; 03880: s_ctz_i32_b32 s10, s23
    dd 0xbf078017    ; 03884: s_cmp_lg_u32 s23, 0
    dd 0xbf870112    ; 03888: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010029, 0x00262d29    ; 0388c: v_cndmask_b32_e64 v41, v41, v22, s9
    dd 0xd501003a, 0x002d153a    ; 03894: v_cndmask_b32_e64 v58, v58, 10, s11
    dd 0x9809800a    ; 0389c: s_cselect_b32 s9, s10, 0
    dd 0x8125c117    ; 038a0: s_add_co_i32 s37, s23, -1
    dd 0xbf870112    ; 038a4: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010029, 0x00222b29    ; 038a8: v_cndmask_b32_e64 v41, v41, v21, s8
    dd 0xd501003a, 0x0031133a    ; 038b0: v_cndmask_b32_e64 v58, v58, 9, s12
    dd 0x8b082517    ; 038b8: s_and_b32 s8, s23, s37
    dd 0xbf870112    ; 038bc: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010029, 0x001e2929    ; 038c0: v_cndmask_b32_e64 v41, v41, v20, s7
    dd 0xd501003a, 0x0035113a    ; 038c8: v_cndmask_b32_e64 v58, v58, 8, s13
    dd 0xbf870112    ; 038d0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010029, 0x001a2729    ; 038d4: v_cndmask_b32_e64 v41, v41, v19, s6
    dd 0xd501003a, 0x00390f3a    ; 038dc: v_cndmask_b32_e64 v58, v58, 7, s14
    dd 0xbf870112    ; 038e4: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010029, 0x00162529    ; 038e8: v_cndmask_b32_e64 v41, v41, v18, s5
    dd 0xd501003a, 0x003d0d3a    ; 038f0: v_cndmask_b32_e64 v58, v58, 6, s15
    dd 0xbf870112    ; 038f8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010029, 0x00122329    ; 038fc: v_cndmask_b32_e64 v41, v41, v17, s4
    dd 0xd501003a, 0x00410b3a    ; 03904: v_cndmask_b32_e64 v58, v58, 5, s16
    dd 0xbf870112    ; 0390c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010029, 0x000e2129    ; 03910: v_cndmask_b32_e64 v41, v41, v16, s3
    dd 0xd501003a, 0x0045093a    ; 03918: v_cndmask_b32_e64 v58, v58, 4, s17
    dd 0xbf870112    ; 03920: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010029, 0x000a1f29    ; 03924: v_cndmask_b32_e64 v41, v41, v15, s2
    dd 0xd501003a, 0x0049073a    ; 0392c: v_cndmask_b32_e64 v58, v58, 3, s18
    dd 0xbf870112    ; 03934: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x02521d29    ; 03938: v_cndmask_b32_e32 v41, v41, v14, vcc_lo
    dd 0xd501003a, 0x004d053a    ; 0393c: v_cndmask_b32_e64 v58, v58, 2, s19
    dd 0xbf870112    ; 03944: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd7600026, 0x02005329    ; 03948: v_readlane_b32 s38, v41, s41
    dd 0xd5010029, 0x0051033a    ; 03950: v_cndmask_b32_e64 v41, v58, 1, s20
    dd 0xbf870091    ; 03958: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010029, 0x00550129    ; 0395c: v_cndmask_b32_e64 v41, v41, 0, s21
    dd 0xcf452085, 0x00290083, 0x3b40293a    ; 03964: v_dual_lshlrev_b32 v58, 5, v41 :: v_dual_bitop2_b32 v59, 3, v41 bitop3:0x40
    dd 0xbf870091    ; 03970: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x367474ff, 0x7fffff80    ; 03974: v_and_b32_e32 v58, 0x7fffff80, v58
    dd 0xd658003a, 0x04e6753b    ; 0397c: v_or3_b32 v58, v59, v58, v57
    dd 0xbfa10023    ; 03984: s_cbranch_scc0 35
    dd 0xbf870091    ; 03988: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003b, 0x005e74ff, 0x7fffffff    ; 0398c: v_cndmask_b32_e64 v59, 0x7fffffff, v58, s23
    dd 0x7e7802fa, 0xff01613b    ; 03998: v_mov_b32_dpp v60, v59 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 039a0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2276793b    ; 039a4: v_min_i32_e32 v59, v59, v60
    dd 0x7e7802fa, 0xff01623b    ; 039a8: v_mov_b32_dpp v60, v59 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 039b0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2276793b    ; 039b4: v_min_i32_e32 v59, v59, v60
    dd 0x7e7802fa, 0xff01643b    ; 039b8: v_mov_b32_dpp v60, v59 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 039c0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2276793b    ; 039c4: v_min_i32_e32 v59, v59, v60
    dd 0x7e7802fa, 0xff01683b    ; 039c8: v_mov_b32_dpp v60, v59 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf8700d1    ; 039d0: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_4) | instid1(VALU_DEP_1)
    dd 0x2276793b    ; 039d4: v_min_i32_e32 v59, v59, v60
    dd 0xbf880f9f    ; 039d8: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x3c003b26    ; 039dc: ds_bpermute_b32 v60, v38, v59
    dd 0xbfc60000    ; 039e4: s_wait_dscnt 0x0
    dd 0x2276793b    ; 039e8: v_min_i32_e32 v59, v59, v60
    dd 0x7c94773a    ; 039ec: v_cmp_eq_u32_e32 vcc_lo, v58, v59
    dd 0x8b026a17    ; 039f0: s_and_b32 s2, s23, vcc_lo
    dd 0xbf88ff83    ; 039f4: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd501003b, 0x00090280    ; 039f8: v_cndmask_b32_e64 v59, 0, 1, s2
    dd 0xbf8704b1    ; 03a00: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0x7c9a7680    ; 03a04: v_cmp_ne_u32_e32 vcc_lo, 0, v59
    dd 0xbf06806a    ; 03a08: s_cmp_eq_u32 vcc_lo, 0
    dd 0xbe82086a    ; 03a0c: s_ctz_i32_b32 s2, vcc_lo
    dd 0x9809020a    ; 03a10: s_cselect_b32 s9, s10, s2
    dd 0xd501003b, 0x005a1b02    ; 03a14: v_cndmask_b32_e64 v59, v2, v13, s22
    dd 0xbf870112    ; 03a1c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd7600028, 0x0200133a    ; 03a20: v_readlane_b32 s40, v58, s9
    dd 0xd501003a, 0x002e193b    ; 03a28: v_cndmask_b32_e64 v58, v59, v12, s11
    dd 0xbf870091    ; 03a30: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003a, 0x0032173a    ; 03a34: v_cndmask_b32_e64 v58, v58, v11, s12
    dd 0xd501003a, 0x0036153a    ; 03a3c: v_cndmask_b32_e64 v58, v58, v10, s13
    dd 0xbf870091    ; 03a44: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003a, 0x003a133a    ; 03a48: v_cndmask_b32_e64 v58, v58, v9, s14
    dd 0xd501003a, 0x003e113a    ; 03a50: v_cndmask_b32_e64 v58, v58, v8, s15
    dd 0xbf870091    ; 03a58: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003a, 0x00420f3a    ; 03a5c: v_cndmask_b32_e64 v58, v58, v7, s16
    dd 0xd501003a, 0x00460d3a    ; 03a64: v_cndmask_b32_e64 v58, v58, v6, s17
    dd 0xbf870091    ; 03a6c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003a, 0x004a0b3a    ; 03a70: v_cndmask_b32_e64 v58, v58, v5, s18
    dd 0xd501003a, 0x004e093a    ; 03a78: v_cndmask_b32_e64 v58, v58, v4, s19
    dd 0xbf870091    ; 03a80: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003a, 0x0052073a    ; 03a84: v_cndmask_b32_e64 v58, v58, v3, s20
    dd 0xd501003a, 0x0056053a    ; 03a8c: v_cndmask_b32_e64 v58, v58, v2, s21
    dd 0xbf870001    ; 03a94: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd7600025, 0x0200133a    ; 03a98: v_readlane_b32 s37, v58, s9
    dd 0xbe8d007e    ; 03aa0: s_mov_b32 s13, exec_lo
    dd 0x7d940209    ; 03aa4: v_cmpx_eq_u32_e32 s9, v1
    dd 0xbfa50047    ; 03aa8: s_cbranch_execz 71
    dd 0x7c9a5287    ; 03aac: v_cmp_ne_u32_e32 vcc_lo, 7, v41
    dd 0xd44d0002, 0x02025286    ; 03ab0: v_cmp_ne_u32_e64 s2, 6, v41
    dd 0xd44d0003, 0x02025285    ; 03ab8: v_cmp_ne_u32_e64 s3, 5, v41
    dd 0xd44d0004, 0x02025284    ; 03ac0: v_cmp_ne_u32_e64 s4, 4, v41
    dd 0xd44d0005, 0x02025283    ; 03ac8: v_cmp_ne_u32_e64 s5, 3, v41
    dd 0xd44d0006, 0x02025282    ; 03ad0: v_cmp_ne_u32_e64 s6, 2, v41
    dd 0xd44d0007, 0x02025281    ; 03ad8: v_cmp_ne_u32_e64 s7, 1, v41
    dd 0xd44d0008, 0x02025280    ; 03ae0: v_cmp_ne_u32_e64 s8, 0, v41
    dd 0xd44d0009, 0x0202528b    ; 03ae8: v_cmp_ne_u32_e64 s9, 11, v41
    dd 0xd44d000a, 0x0202528a    ; 03af0: v_cmp_ne_u32_e64 s10, 10, v41
    dd 0xd44d000b, 0x02025289    ; 03af8: v_cmp_ne_u32_e64 s11, 9, v41
    dd 0xd44d000c, 0x02025288    ; 03b00: v_cmp_ne_u32_e64 s12, 8, v41
    dd 0x024242ff, 0xff800000    ; 03b08: v_cndmask_b32_e32 v33, 0xff800000, v33, vcc_lo
    dd 0xd5010020, 0x000a40ff, 0xff800000    ; 03b10: v_cndmask_b32_e64 v32, 0xff800000, v32, s2
    dd 0xd501001f, 0x000e3eff, 0xff800000    ; 03b1c: v_cndmask_b32_e64 v31, 0xff800000, v31, s3
    dd 0xd501001e, 0x00123cff, 0xff800000    ; 03b28: v_cndmask_b32_e64 v30, 0xff800000, v30, s4
    dd 0xd501001d, 0x00163aff, 0xff800000    ; 03b34: v_cndmask_b32_e64 v29, 0xff800000, v29, s5
    dd 0xd501001c, 0x001a38ff, 0xff800000    ; 03b40: v_cndmask_b32_e64 v28, 0xff800000, v28, s6
    dd 0xd501001b, 0x001e36ff, 0xff800000    ; 03b4c: v_cndmask_b32_e64 v27, 0xff800000, v27, s7
    dd 0xd501001a, 0x002234ff, 0xff800000    ; 03b58: v_cndmask_b32_e64 v26, 0xff800000, v26, s8
    dd 0xd5010025, 0x00264aff, 0xff800000    ; 03b64: v_cndmask_b32_e64 v37, 0xff800000, v37, s9
    dd 0xd5010024, 0x002a48ff, 0xff800000    ; 03b70: v_cndmask_b32_e64 v36, 0xff800000, v36, s10
    dd 0xd5010023, 0x002e46ff, 0xff800000    ; 03b7c: v_cndmask_b32_e64 v35, 0xff800000, v35, s11
    dd 0xd5010022, 0x003244ff, 0xff800000    ; 03b88: v_cndmask_b32_e64 v34, 0xff800000, v34, s12
    dd 0xd62a0027, 0x0472371a    ; 03b94: v_max3_num_f32 v39, v26, v27, v28
    dd 0xd62a0029, 0x04823f1e    ; 03b9c: v_max3_num_f32 v41, v30, v31, v32
    dd 0xbf870113    ; 03ba4: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd62a003a, 0x04924722    ; 03ba8: v_max3_num_f32 v58, v34, v35, v36
    dd 0xd62a0027, 0x04a63b27    ; 03bb0: v_max3_num_f32 v39, v39, v29, v41
    dd 0xbf870091    ; 03bb8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd62a0027, 0x04ea4327    ; 03bbc: v_max3_num_f32 v39, v39, v33, v58
    dd 0x2c4e4b27    ; 03bc4: v_max_num_f32_e32 v39, v39, v37
    dd 0x8c7e0d7e    ; 03bc8: s_or_b32 exec_lo, exec_lo, s13
    dd 0xbf870001    ; 03bcc: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7e5202fa, 0xff016127    ; 03bd0: v_mov_b32_dpp v41, v39 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0x7c940229    ; 03bd8: v_cmp_eq_u32_e32 vcc_lo, s41, v1
    dd 0xd44d0002, 0x02025080    ; 03bdc: v_cmp_ne_u32_e64 s2, 0, v40
    dd 0xd44d0003, 0x02025081    ; 03be4: v_cmp_ne_u32_e64 s3, 1, v40
    dd 0xd44d0004, 0x02025082    ; 03bec: v_cmp_ne_u32_e64 s4, 2, v40
    dd 0xd44d0005, 0x02025083    ; 03bf4: v_cmp_ne_u32_e64 s5, 3, v40
    dd 0xd44d0006, 0x02025084    ; 03bfc: v_cmp_ne_u32_e64 s6, 4, v40
    dd 0xd44d0007, 0x02025085    ; 03c04: v_cmp_ne_u32_e64 s7, 5, v40
    dd 0xd44d0008, 0x02025086    ; 03c0c: v_cmp_ne_u32_e64 s8, 6, v40
    dd 0xd44d0009, 0x02025087    ; 03c14: v_cmp_ne_u32_e64 s9, 7, v40
    dd 0xd44d000a, 0x02025088    ; 03c1c: v_cmp_ne_u32_e64 s10, 8, v40
    dd 0xd44d000b, 0x02025089    ; 03c24: v_cmp_ne_u32_e64 s11, 9, v40
    dd 0xd44d000c, 0x0202508a    ; 03c2c: v_cmp_ne_u32_e64 s12, 10, v40
    dd 0xd44d000d, 0x0202508b    ; 03c34: v_cmp_ne_u32_e64 s13, 11, v40
    dd 0xd501003a, 0x000a60ff, 0xff800000    ; 03c3c: v_cndmask_b32_e64 v58, 0xff800000, v48, s2
    dd 0xd501003b, 0x000e62ff, 0xff800000    ; 03c48: v_cndmask_b32_e64 v59, 0xff800000, v49, s3
    dd 0xd501003c, 0x00125cff, 0xff800000    ; 03c54: v_cndmask_b32_e64 v60, 0xff800000, v46, s4
    dd 0xd501003d, 0x00165eff, 0xff800000    ; 03c60: v_cndmask_b32_e64 v61, 0xff800000, v47, s5
    dd 0xd501003e, 0x001a68ff, 0xff800000    ; 03c6c: v_cndmask_b32_e64 v62, 0xff800000, v52, s6
    dd 0xd501003f, 0x001e6aff, 0xff800000    ; 03c78: v_cndmask_b32_e64 v63, 0xff800000, v53, s7
    dd 0xd5010040, 0x002264ff, 0xff800000    ; 03c84: v_cndmask_b32_e64 v64, 0xff800000, v50, s8
    dd 0xd5010028, 0x002666ff, 0xff800000    ; 03c90: v_cndmask_b32_e64 v40, 0xff800000, v51, s9
    dd 0xd5010041, 0x002a54ff, 0xff800000    ; 03c9c: v_cndmask_b32_e64 v65, 0xff800000, v42, s10
    dd 0xd5010042, 0x002e56ff, 0xff800000    ; 03ca8: v_cndmask_b32_e64 v66, 0xff800000, v43, s11
    dd 0xd5010043, 0x003258ff, 0xff800000    ; 03cb4: v_cndmask_b32_e64 v67, 0xff800000, v44, s12
    dd 0xd5010044, 0x00365aff, 0xff800000    ; 03cc0: v_cndmask_b32_e64 v68, 0xff800000, v45, s13
    dd 0x2c8a5327    ; 03ccc: v_max_num_f32_e32 v69, v39, v41
    dd 0x02505133    ; 03cd0: v_cndmask_b32_e32 v40, v51, v40, vcc_lo
    dd 0xca528132, 0x29327f35    ; 03cd4: v_dual_cndmask_b32 v41, v50, v64 :: v_dual_cndmask_b32 v50, v53, v63
    dd 0x02667d34    ; 03cdc: v_cndmask_b32_e32 v51, v52, v62, vcc_lo
    dd 0xbf8701d4    ; 03ce0: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_4) | instid1(VALU_DEP_3)
    dd 0x7e6802fa, 0xff016245    ; 03ce4: v_mov_b32_dpp v52, v69 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xca527b2f, 0x2f2e792e    ; 03cec: v_dual_cndmask_b32 v47, v47, v61 :: v_dual_cndmask_b32 v46, v46, v60
    dd 0xca527731, 0x31307530    ; 03cf4: v_dual_cndmask_b32 v49, v49, v59 :: v_dual_cndmask_b32 v48, v48, v58
    dd 0xca52892d, 0x2d2c872c    ; 03cfc: v_dual_cndmask_b32 v45, v45, v68 :: v_dual_cndmask_b32 v44, v44, v67
    dd 0xca52852b, 0x2b2a832a    ; 03d04: v_dual_cndmask_b32 v43, v43, v66 :: v_dual_cndmask_b32 v42, v42, v65
    dd 0xd62a0035, 0x04ba6330    ; 03d0c: v_max3_num_f32 v53, v48, v49, v46
    dd 0xd62a003a, 0x04a66533    ; 03d14: v_max3_num_f32 v58, v51, v50, v41
    dd 0x2c686945    ; 03d1c: v_max_num_f32_e32 v52, v69, v52
    dd 0xbf870194    ; 03d20: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd62a003b, 0x04b2572a    ; 03d24: v_max3_num_f32 v59, v42, v43, v44
    dd 0xd62a0035, 0x04ea5f35    ; 03d2c: v_max3_num_f32 v53, v53, v47, v58
    dd 0xbf870113    ; 03d34: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x7e7402fa, 0xff016434    ; 03d38: v_mov_b32_dpp v58, v52 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xd62a0035, 0x04ee5135    ; 03d40: v_max3_num_f32 v53, v53, v40, v59
    dd 0xbf870091    ; 03d48: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xca947534, 0x343a5b35    ; 03d4c: v_dual_max_num_f32 v52, v52, v58 :: v_dual_max_num_f32 v59, v53, v45
    dd 0x7e6a02fa, 0xff016834    ; 03d54: v_mov_b32_dpp v53, v52 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf870092    ; 03d5c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x7e7402fa, 0xff01613b    ; 03d60: v_mov_b32_dpp v58, v59 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xca946b34, 0x3534753b    ; 03d68: v_dual_max_num_f32 v53, v52, v53 :: v_dual_max_num_f32 v52, v59, v58
    dd 0xbf880f9f    ; 03d70: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x3a003526    ; 03d74: ds_bpermute_b32 v58, v38, v53
    dd 0x7e7802fa, 0xff016234    ; 03d7c: v_mov_b32_dpp v60, v52 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 03d84: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2c687934    ; 03d88: v_max_num_f32_e32 v52, v52, v60
    dd 0x7e7802fa, 0xff016434    ; 03d8c: v_mov_b32_dpp v60, v52 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 03d94: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2c687934    ; 03d98: v_max_num_f32_e32 v52, v52, v60
    dd 0x7e7802fa, 0xff016834    ; 03d9c: v_mov_b32_dpp v60, v52 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf8700d1    ; 03da4: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_4) | instid1(VALU_DEP_1)
    dd 0x2c687934    ; 03da8: v_max_num_f32_e32 v52, v52, v60
    dd 0xbf880f9f    ; 03dac: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x3c003426    ; 03db0: ds_bpermute_b32 v60, v38, v52
    dd 0xbfc60000    ; 03db8: s_wait_dscnt 0x0
    dd 0x2c687934    ; 03dbc: v_max_num_f32_e32 v52, v52, v60
    dd 0xd412000d, 0x0202693b    ; 03dc0: v_cmp_eq_f32_e64 s13, v59, v52
    dd 0xd412000c, 0x0202692d    ; 03dc8: v_cmp_eq_f32_e64 s12, v45, v52
    dd 0xd412000b, 0x0202692c    ; 03dd0: v_cmp_eq_f32_e64 s11, v44, v52
    dd 0xd412000a, 0x0202692b    ; 03dd8: v_cmp_eq_f32_e64 s10, v43, v52
    dd 0xd4120009, 0x0202692a    ; 03de0: v_cmp_eq_f32_e64 s9, v42, v52
    dd 0xd4120008, 0x02026928    ; 03de8: v_cmp_eq_f32_e64 s8, v40, v52
    dd 0xd4120007, 0x02026929    ; 03df0: v_cmp_eq_f32_e64 s7, v41, v52
    dd 0xd4120006, 0x02026932    ; 03df8: v_cmp_eq_f32_e64 s6, v50, v52
    dd 0xd4120005, 0x02026933    ; 03e00: v_cmp_eq_f32_e64 s5, v51, v52
    dd 0xd4120004, 0x0202692f    ; 03e08: v_cmp_eq_f32_e64 s4, v47, v52
    dd 0xd4120003, 0x0202692e    ; 03e10: v_cmp_eq_f32_e64 s3, v46, v52
    dd 0xd4120002, 0x02026931    ; 03e18: v_cmp_eq_f32_e64 s2, v49, v52
    dd 0x7c246930    ; 03e20: v_cmp_eq_f32_e32 vcc_lo, v48, v52
    dd 0xbf88ff83    ; 03e24: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd5010034, 0x00311680    ; 03e28: v_cndmask_b32_e64 v52, 0, 11, s12
    dd 0xbe8f080d    ; 03e30: s_ctz_i32_b32 s15, s13
    dd 0xbf07800d    ; 03e34: s_cmp_lg_u32 s13, 0
    dd 0x9837800f    ; 03e38: s_cselect_b32 s55, s15, 0
    dd 0xbf8704a1    ; 03e3c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xd5010034, 0x002d1534    ; 03e40: v_cndmask_b32_e64 v52, v52, 10, s11
    dd 0x810ec10d    ; 03e48: s_add_co_i32 s14, s13, -1
    dd 0x8b0e0e0d    ; 03e4c: s_and_b32 s14, s13, s14
    dd 0xbf870091    ; 03e50: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010034, 0x00291334    ; 03e54: v_cndmask_b32_e64 v52, v52, 9, s10
    dd 0xd5010034, 0x00251134    ; 03e5c: v_cndmask_b32_e64 v52, v52, 8, s9
    dd 0xbf870091    ; 03e64: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010034, 0x00210f34    ; 03e68: v_cndmask_b32_e64 v52, v52, 7, s8
    dd 0xd5010034, 0x001d0d34    ; 03e70: v_cndmask_b32_e64 v52, v52, 6, s7
    dd 0xbf870091    ; 03e78: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010034, 0x00190b34    ; 03e7c: v_cndmask_b32_e64 v52, v52, 5, s6
    dd 0xd5010034, 0x00150934    ; 03e84: v_cndmask_b32_e64 v52, v52, 4, s5
    dd 0xbf870091    ; 03e8c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010034, 0x00110734    ; 03e90: v_cndmask_b32_e64 v52, v52, 3, s4
    dd 0xd5010034, 0x000d0534    ; 03e98: v_cndmask_b32_e64 v52, v52, 2, s3
    dd 0xbf870091    ; 03ea0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010034, 0x00090334    ; 03ea4: v_cndmask_b32_e64 v52, v52, 1, s2
    dd 0xd5010034, 0x01a90134    ; 03eac: v_cndmask_b32_e64 v52, v52, 0, vcc_lo
    dd 0xbf870091    ; 03eb4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf452085, 0x00340083, 0x3c40343b    ; 03eb8: v_dual_lshlrev_b32 v59, 5, v52 :: v_dual_bitop2_b32 v60, 3, v52 bitop3:0x40
    dd 0x367676ff, 0x7fffff80    ; 03ec4: v_and_b32_e32 v59, 0x7fffff80, v59
    dd 0xbf870001    ; 03ecc: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd658003b, 0x04e6773c    ; 03ed0: v_or3_b32 v59, v60, v59, v57
    dd 0xbfa10025    ; 03ed8: s_cbranch_scc0 37
    dd 0xbf870091    ; 03edc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003c, 0x003676ff, 0x7fffffff    ; 03ee0: v_cndmask_b32_e64 v60, 0x7fffffff, v59, s13
    dd 0x7e7a02fa, 0xff01613c    ; 03eec: v_mov_b32_dpp v61, v60 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 03ef4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x22787b3c    ; 03ef8: v_min_i32_e32 v60, v60, v61
    dd 0x7e7a02fa, 0xff01623c    ; 03efc: v_mov_b32_dpp v61, v60 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 03f04: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x22787b3c    ; 03f08: v_min_i32_e32 v60, v60, v61
    dd 0x7e7a02fa, 0xff01643c    ; 03f0c: v_mov_b32_dpp v61, v60 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 03f14: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x22787b3c    ; 03f18: v_min_i32_e32 v60, v60, v61
    dd 0x7e7a02fa, 0xff01683c    ; 03f1c: v_mov_b32_dpp v61, v60 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf8700d1    ; 03f24: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_4) | instid1(VALU_DEP_1)
    dd 0x22787b3c    ; 03f28: v_min_i32_e32 v60, v60, v61
    dd 0xbf880f9f    ; 03f2c: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x3d003c26    ; 03f30: ds_bpermute_b32 v61, v38, v60
    dd 0xbfc60000    ; 03f38: s_wait_dscnt 0x0
    dd 0x22787b3c    ; 03f3c: v_min_i32_e32 v60, v60, v61
    dd 0xd44a000e, 0x0202793b    ; 03f40: v_cmp_eq_u32_e64 s14, v59, v60
    dd 0x8b0d0e0d    ; 03f48: s_and_b32 s13, s13, s14
    dd 0xbf88ff83    ; 03f4c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd501003c, 0x00350280    ; 03f50: v_cndmask_b32_e64 v60, 0, 1, s13
    dd 0xbf8704b1    ; 03f58: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xd44d000d, 0x02027880    ; 03f5c: v_cmp_ne_u32_e64 s13, 0, v60
    dd 0xbf06800d    ; 03f64: s_cmp_eq_u32 s13, 0
    dd 0xbe8d080d    ; 03f68: s_ctz_i32_b32 s13, s13
    dd 0x98370d0f    ; 03f6c: s_cselect_b32 s55, s15, s13
    dd 0xcf289135, 0x003a010e, 0x3a0c1935    ; 03f70: v_dual_max_num_f32 v53, v53, v58 :: v_dual_cndmask_b32 v58, v14, v25, s12
    dd 0xbf870112    ; 03f7c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd7600035, 0x02006f3b    ; 03f80: v_readlane_b32 s53, v59, s55
    dd 0xd4120017, 0x02026b27    ; 03f88: v_cmp_eq_f32_e64 s23, v39, v53
    dd 0xbf870003    ; 03f90: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd501003a, 0x002e313a    ; 03f94: v_cndmask_b32_e64 v58, v58, v24, s11
    dd 0xd4120016, 0x02026b25    ; 03f9c: v_cmp_eq_f32_e64 s22, v37, v53
    dd 0xd412000b, 0x02026b24    ; 03fa4: v_cmp_eq_f32_e64 s11, v36, v53
    dd 0xd412000c, 0x02026b23    ; 03fac: v_cmp_eq_f32_e64 s12, v35, v53
    dd 0xd412000d, 0x02026b22    ; 03fb4: v_cmp_eq_f32_e64 s13, v34, v53
    dd 0xd412000e, 0x02026b21    ; 03fbc: v_cmp_eq_f32_e64 s14, v33, v53
    dd 0xd412000f, 0x02026b20    ; 03fc4: v_cmp_eq_f32_e64 s15, v32, v53
    dd 0xd4120010, 0x02026b1f    ; 03fcc: v_cmp_eq_f32_e64 s16, v31, v53
    dd 0xd4120011, 0x02026b1e    ; 03fd4: v_cmp_eq_f32_e64 s17, v30, v53
    dd 0xd4120012, 0x02026b1d    ; 03fdc: v_cmp_eq_f32_e64 s18, v29, v53
    dd 0xd4120013, 0x02026b1c    ; 03fe4: v_cmp_eq_f32_e64 s19, v28, v53
    dd 0xd4120014, 0x02026b1b    ; 03fec: v_cmp_eq_f32_e64 s20, v27, v53
    dd 0xd4120015, 0x02026b1a    ; 03ff4: v_cmp_eq_f32_e64 s21, v26, v53
    dd 0xd5010035, 0x002a2f3a    ; 03ffc: v_cndmask_b32_e64 v53, v58, v23, s10
    dd 0xd501003a, 0x00591680    ; 04004: v_cndmask_b32_e64 v58, 0, 11, s22
    dd 0xbe8a0817    ; 0400c: s_ctz_i32_b32 s10, s23
    dd 0xbf078017    ; 04010: s_cmp_lg_u32 s23, 0
    dd 0xbf870112    ; 04014: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010035, 0x00262d35    ; 04018: v_cndmask_b32_e64 v53, v53, v22, s9
    dd 0xd501003a, 0x002d153a    ; 04020: v_cndmask_b32_e64 v58, v58, 10, s11
    dd 0x9809800a    ; 04028: s_cselect_b32 s9, s10, 0
    dd 0x8129c117    ; 0402c: s_add_co_i32 s41, s23, -1
    dd 0xbf870112    ; 04030: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010035, 0x00222b35    ; 04034: v_cndmask_b32_e64 v53, v53, v21, s8
    dd 0xd501003a, 0x0031133a    ; 0403c: v_cndmask_b32_e64 v58, v58, 9, s12
    dd 0x8b082917    ; 04044: s_and_b32 s8, s23, s41
    dd 0xbf870112    ; 04048: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010035, 0x001e2935    ; 0404c: v_cndmask_b32_e64 v53, v53, v20, s7
    dd 0xd501003a, 0x0035113a    ; 04054: v_cndmask_b32_e64 v58, v58, 8, s13
    dd 0xbf870112    ; 0405c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010035, 0x001a2735    ; 04060: v_cndmask_b32_e64 v53, v53, v19, s6
    dd 0xd501003a, 0x00390f3a    ; 04068: v_cndmask_b32_e64 v58, v58, 7, s14
    dd 0xbf870112    ; 04070: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010035, 0x00162535    ; 04074: v_cndmask_b32_e64 v53, v53, v18, s5
    dd 0xd501003a, 0x003d0d3a    ; 0407c: v_cndmask_b32_e64 v58, v58, 6, s15
    dd 0xbf870112    ; 04084: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010035, 0x00122335    ; 04088: v_cndmask_b32_e64 v53, v53, v17, s4
    dd 0xd501003a, 0x00410b3a    ; 04090: v_cndmask_b32_e64 v58, v58, 5, s16
    dd 0xbf870112    ; 04098: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010035, 0x000e2135    ; 0409c: v_cndmask_b32_e64 v53, v53, v16, s3
    dd 0xd501003a, 0x0045093a    ; 040a4: v_cndmask_b32_e64 v58, v58, 4, s17
    dd 0xbf870112    ; 040ac: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010035, 0x000a1f35    ; 040b0: v_cndmask_b32_e64 v53, v53, v15, s2
    dd 0xd501003a, 0x0049073a    ; 040b8: v_cndmask_b32_e64 v58, v58, 3, s18
    dd 0xbf870112    ; 040c0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x026a1d35    ; 040c4: v_cndmask_b32_e32 v53, v53, v14, vcc_lo
    dd 0xd501003a, 0x004d053a    ; 040c8: v_cndmask_b32_e64 v58, v58, 2, s19
    dd 0xbf870112    ; 040d0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd7600034, 0x02006f35    ; 040d4: v_readlane_b32 s52, v53, s55
    dd 0xd5010035, 0x0051033a    ; 040dc: v_cndmask_b32_e64 v53, v58, 1, s20
    dd 0xbf870091    ; 040e4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010035, 0x00550135    ; 040e8: v_cndmask_b32_e64 v53, v53, 0, s21
    dd 0xcf452085, 0x00350083, 0x3b40353a    ; 040f0: v_dual_lshlrev_b32 v58, 5, v53 :: v_dual_bitop2_b32 v59, 3, v53 bitop3:0x40
    dd 0xbf870091    ; 040fc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x367474ff, 0x7fffff80    ; 04100: v_and_b32_e32 v58, 0x7fffff80, v58
    dd 0xd658003a, 0x04e6753b    ; 04108: v_or3_b32 v58, v59, v58, v57
    dd 0xbfa10023    ; 04110: s_cbranch_scc0 35
    dd 0xbf870091    ; 04114: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003b, 0x005e74ff, 0x7fffffff    ; 04118: v_cndmask_b32_e64 v59, 0x7fffffff, v58, s23
    dd 0x7e7802fa, 0xff01613b    ; 04124: v_mov_b32_dpp v60, v59 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0412c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2276793b    ; 04130: v_min_i32_e32 v59, v59, v60
    dd 0x7e7802fa, 0xff01623b    ; 04134: v_mov_b32_dpp v60, v59 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0413c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2276793b    ; 04140: v_min_i32_e32 v59, v59, v60
    dd 0x7e7802fa, 0xff01643b    ; 04144: v_mov_b32_dpp v60, v59 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0414c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2276793b    ; 04150: v_min_i32_e32 v59, v59, v60
    dd 0x7e7802fa, 0xff01683b    ; 04154: v_mov_b32_dpp v60, v59 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf8700d1    ; 0415c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_4) | instid1(VALU_DEP_1)
    dd 0x2276793b    ; 04160: v_min_i32_e32 v59, v59, v60
    dd 0xbf880f9f    ; 04164: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x3c003b26    ; 04168: ds_bpermute_b32 v60, v38, v59
    dd 0xbfc60000    ; 04170: s_wait_dscnt 0x0
    dd 0x2276793b    ; 04174: v_min_i32_e32 v59, v59, v60
    dd 0x7c94773a    ; 04178: v_cmp_eq_u32_e32 vcc_lo, v58, v59
    dd 0x8b026a17    ; 0417c: s_and_b32 s2, s23, vcc_lo
    dd 0xbf88ff83    ; 04180: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd501003b, 0x00090280    ; 04184: v_cndmask_b32_e64 v59, 0, 1, s2
    dd 0xbf8704b1    ; 0418c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0x7c9a7680    ; 04190: v_cmp_ne_u32_e32 vcc_lo, 0, v59
    dd 0xbf06806a    ; 04194: s_cmp_eq_u32 vcc_lo, 0
    dd 0xbe82086a    ; 04198: s_ctz_i32_b32 s2, vcc_lo
    dd 0x9809020a    ; 0419c: s_cselect_b32 s9, s10, s2
    dd 0xd501003b, 0x005a1b02    ; 041a0: v_cndmask_b32_e64 v59, v2, v13, s22
    dd 0xbf870112    ; 041a8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd7600036, 0x0200133a    ; 041ac: v_readlane_b32 s54, v58, s9
    dd 0xd501003a, 0x002e193b    ; 041b4: v_cndmask_b32_e64 v58, v59, v12, s11
    dd 0xbf870091    ; 041bc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003a, 0x0032173a    ; 041c0: v_cndmask_b32_e64 v58, v58, v11, s12
    dd 0xd501003a, 0x0036153a    ; 041c8: v_cndmask_b32_e64 v58, v58, v10, s13
    dd 0xbf870091    ; 041d0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003a, 0x003a133a    ; 041d4: v_cndmask_b32_e64 v58, v58, v9, s14
    dd 0xd501003a, 0x003e113a    ; 041dc: v_cndmask_b32_e64 v58, v58, v8, s15
    dd 0xbf870091    ; 041e4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003a, 0x00420f3a    ; 041e8: v_cndmask_b32_e64 v58, v58, v7, s16
    dd 0xd501003a, 0x00460d3a    ; 041f0: v_cndmask_b32_e64 v58, v58, v6, s17
    dd 0xbf870091    ; 041f8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003a, 0x004a0b3a    ; 041fc: v_cndmask_b32_e64 v58, v58, v5, s18
    dd 0xd501003a, 0x004e093a    ; 04204: v_cndmask_b32_e64 v58, v58, v4, s19
    dd 0xbf870091    ; 0420c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003a, 0x0052073a    ; 04210: v_cndmask_b32_e64 v58, v58, v3, s20
    dd 0xd501003a, 0x0056053a    ; 04218: v_cndmask_b32_e64 v58, v58, v2, s21
    dd 0xbf870001    ; 04220: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd7600029, 0x0200133a    ; 04224: v_readlane_b32 s41, v58, s9
    dd 0xbe8d007e    ; 0422c: s_mov_b32 s13, exec_lo
    dd 0x7d940209    ; 04230: v_cmpx_eq_u32_e32 s9, v1
    dd 0xbfa50047    ; 04234: s_cbranch_execz 71
    dd 0x7c9a6a87    ; 04238: v_cmp_ne_u32_e32 vcc_lo, 7, v53
    dd 0xd44d0002, 0x02026a86    ; 0423c: v_cmp_ne_u32_e64 s2, 6, v53
    dd 0xd44d0003, 0x02026a85    ; 04244: v_cmp_ne_u32_e64 s3, 5, v53
    dd 0xd44d0004, 0x02026a84    ; 0424c: v_cmp_ne_u32_e64 s4, 4, v53
    dd 0xd44d0005, 0x02026a83    ; 04254: v_cmp_ne_u32_e64 s5, 3, v53
    dd 0xd44d0006, 0x02026a82    ; 0425c: v_cmp_ne_u32_e64 s6, 2, v53
    dd 0xd44d0007, 0x02026a81    ; 04264: v_cmp_ne_u32_e64 s7, 1, v53
    dd 0xd44d0008, 0x02026a80    ; 0426c: v_cmp_ne_u32_e64 s8, 0, v53
    dd 0xd44d0009, 0x02026a8b    ; 04274: v_cmp_ne_u32_e64 s9, 11, v53
    dd 0xd44d000a, 0x02026a8a    ; 0427c: v_cmp_ne_u32_e64 s10, 10, v53
    dd 0xd44d000b, 0x02026a89    ; 04284: v_cmp_ne_u32_e64 s11, 9, v53
    dd 0xd44d000c, 0x02026a88    ; 0428c: v_cmp_ne_u32_e64 s12, 8, v53
    dd 0x024242ff, 0xff800000    ; 04294: v_cndmask_b32_e32 v33, 0xff800000, v33, vcc_lo
    dd 0xd5010020, 0x000a40ff, 0xff800000    ; 0429c: v_cndmask_b32_e64 v32, 0xff800000, v32, s2
    dd 0xd501001f, 0x000e3eff, 0xff800000    ; 042a8: v_cndmask_b32_e64 v31, 0xff800000, v31, s3
    dd 0xd501001e, 0x00123cff, 0xff800000    ; 042b4: v_cndmask_b32_e64 v30, 0xff800000, v30, s4
    dd 0xd501001d, 0x00163aff, 0xff800000    ; 042c0: v_cndmask_b32_e64 v29, 0xff800000, v29, s5
    dd 0xd501001c, 0x001a38ff, 0xff800000    ; 042cc: v_cndmask_b32_e64 v28, 0xff800000, v28, s6
    dd 0xd501001b, 0x001e36ff, 0xff800000    ; 042d8: v_cndmask_b32_e64 v27, 0xff800000, v27, s7
    dd 0xd501001a, 0x002234ff, 0xff800000    ; 042e4: v_cndmask_b32_e64 v26, 0xff800000, v26, s8
    dd 0xd5010025, 0x00264aff, 0xff800000    ; 042f0: v_cndmask_b32_e64 v37, 0xff800000, v37, s9
    dd 0xd5010024, 0x002a48ff, 0xff800000    ; 042fc: v_cndmask_b32_e64 v36, 0xff800000, v36, s10
    dd 0xd5010023, 0x002e46ff, 0xff800000    ; 04308: v_cndmask_b32_e64 v35, 0xff800000, v35, s11
    dd 0xd5010022, 0x003244ff, 0xff800000    ; 04314: v_cndmask_b32_e64 v34, 0xff800000, v34, s12
    dd 0xd62a0027, 0x0472371a    ; 04320: v_max3_num_f32 v39, v26, v27, v28
    dd 0xd62a0035, 0x04823f1e    ; 04328: v_max3_num_f32 v53, v30, v31, v32
    dd 0xbf870113    ; 04330: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd62a003a, 0x04924722    ; 04334: v_max3_num_f32 v58, v34, v35, v36
    dd 0xd62a0027, 0x04d63b27    ; 0433c: v_max3_num_f32 v39, v39, v29, v53
    dd 0xbf870091    ; 04344: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd62a0027, 0x04ea4327    ; 04348: v_max3_num_f32 v39, v39, v33, v58
    dd 0x2c4e4b27    ; 04350: v_max_num_f32_e32 v39, v39, v37
    dd 0x8c7e0d7e    ; 04354: s_or_b32 exec_lo, exec_lo, s13
    dd 0xbf870001    ; 04358: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7e6a02fa, 0xff016127    ; 0435c: v_mov_b32_dpp v53, v39 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0x7c940237    ; 04364: v_cmp_eq_u32_e32 vcc_lo, s55, v1
    dd 0xd44d0002, 0x02026880    ; 04368: v_cmp_ne_u32_e64 s2, 0, v52
    dd 0xd44d0003, 0x02026881    ; 04370: v_cmp_ne_u32_e64 s3, 1, v52
    dd 0xd44d0004, 0x02026882    ; 04378: v_cmp_ne_u32_e64 s4, 2, v52
    dd 0xd44d0005, 0x02026883    ; 04380: v_cmp_ne_u32_e64 s5, 3, v52
    dd 0xd44d0006, 0x02026884    ; 04388: v_cmp_ne_u32_e64 s6, 4, v52
    dd 0xd44d0007, 0x02026885    ; 04390: v_cmp_ne_u32_e64 s7, 5, v52
    dd 0xd44d0008, 0x02026886    ; 04398: v_cmp_ne_u32_e64 s8, 6, v52
    dd 0xd44d0009, 0x02026887    ; 043a0: v_cmp_ne_u32_e64 s9, 7, v52
    dd 0xd44d000a, 0x02026888    ; 043a8: v_cmp_ne_u32_e64 s10, 8, v52
    dd 0xd44d000b, 0x02026889    ; 043b0: v_cmp_ne_u32_e64 s11, 9, v52
    dd 0xd44d000c, 0x0202688a    ; 043b8: v_cmp_ne_u32_e64 s12, 10, v52
    dd 0xd44d000d, 0x0202688b    ; 043c0: v_cmp_ne_u32_e64 s13, 11, v52
    dd 0xd5010034, 0x000a60ff, 0xff800000    ; 043c8: v_cndmask_b32_e64 v52, 0xff800000, v48, s2
    dd 0xd501003a, 0x000e62ff, 0xff800000    ; 043d4: v_cndmask_b32_e64 v58, 0xff800000, v49, s3
    dd 0xd501003b, 0x00125cff, 0xff800000    ; 043e0: v_cndmask_b32_e64 v59, 0xff800000, v46, s4
    dd 0xd501003c, 0x00165eff, 0xff800000    ; 043ec: v_cndmask_b32_e64 v60, 0xff800000, v47, s5
    dd 0xd501003d, 0x001a66ff, 0xff800000    ; 043f8: v_cndmask_b32_e64 v61, 0xff800000, v51, s6
    dd 0xd501003e, 0x001e64ff, 0xff800000    ; 04404: v_cndmask_b32_e64 v62, 0xff800000, v50, s7
    dd 0xd501003f, 0x002252ff, 0xff800000    ; 04410: v_cndmask_b32_e64 v63, 0xff800000, v41, s8
    dd 0xd5010040, 0x002650ff, 0xff800000    ; 0441c: v_cndmask_b32_e64 v64, 0xff800000, v40, s9
    dd 0xd5010041, 0x002a54ff, 0xff800000    ; 04428: v_cndmask_b32_e64 v65, 0xff800000, v42, s10
    dd 0xd5010042, 0x002e56ff, 0xff800000    ; 04434: v_cndmask_b32_e64 v66, 0xff800000, v43, s11
    dd 0xd5010043, 0x003258ff, 0xff800000    ; 04440: v_cndmask_b32_e64 v67, 0xff800000, v44, s12
    dd 0xd5010044, 0x00365aff, 0xff800000    ; 0444c: v_cndmask_b32_e64 v68, 0xff800000, v45, s13
    dd 0xca926b27, 0x35288128    ; 04458: v_dual_max_num_f32 v53, v39, v53 :: v_dual_cndmask_b32 v40, v40, v64
    dd 0xca527f29, 0x29327d32    ; 04460: v_dual_cndmask_b32 v41, v41, v63 :: v_dual_cndmask_b32 v50, v50, v62
    dd 0x02667b33    ; 04468: v_cndmask_b32_e32 v51, v51, v61, vcc_lo
    dd 0xbf8701d3    ; 0446c: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_4) | instid1(VALU_DEP_3)
    dd 0x7e7a02fa, 0xff016235    ; 04470: v_mov_b32_dpp v61, v53 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xca52792f, 0x2f2e772e    ; 04478: v_dual_cndmask_b32 v47, v47, v60 :: v_dual_cndmask_b32 v46, v46, v59
    dd 0xca527531, 0x31306930    ; 04480: v_dual_cndmask_b32 v49, v49, v58 :: v_dual_cndmask_b32 v48, v48, v52
    dd 0xca52892d, 0x2d2c872c    ; 04488: v_dual_cndmask_b32 v45, v45, v68 :: v_dual_cndmask_b32 v44, v44, v67
    dd 0xca52852b, 0x2b2a832a    ; 04490: v_dual_cndmask_b32 v43, v43, v66 :: v_dual_cndmask_b32 v42, v42, v65
    dd 0xd62a0034, 0x04ba6330    ; 04498: v_max3_num_f32 v52, v48, v49, v46
    dd 0xd62a003a, 0x04a66533    ; 044a0: v_max3_num_f32 v58, v51, v50, v41
    dd 0x2c6a7b35    ; 044a8: v_max_num_f32_e32 v53, v53, v61
    dd 0xbf870194    ; 044ac: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd62a003b, 0x04b2572a    ; 044b0: v_max3_num_f32 v59, v42, v43, v44
    dd 0xd62a0034, 0x04ea5f34    ; 044b8: v_max3_num_f32 v52, v52, v47, v58
    dd 0xbf870113    ; 044c0: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x7e7402fa, 0xff016435    ; 044c4: v_mov_b32_dpp v58, v53 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xd62a0034, 0x04ee5134    ; 044cc: v_max3_num_f32 v52, v52, v40, v59
    dd 0xbf870091    ; 044d4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xca947535, 0x35345b34    ; 044d8: v_dual_max_num_f32 v53, v53, v58 :: v_dual_max_num_f32 v52, v52, v45
    dd 0x7e7402fa, 0xff016835    ; 044e0: v_mov_b32_dpp v58, v53 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf870092    ; 044e8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x7e7602fa, 0xff016134    ; 044ec: v_mov_b32_dpp v59, v52 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xcf28a135, 0x003a0134, 0x3b003b35    ; 044f4: v_dual_max_num_f32 v53, v53, v58 :: v_dual_max_num_f32 v59, v52, v59
    dd 0xbf880f9f    ; 04500: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x3a003526    ; 04504: ds_bpermute_b32 v58, v38, v53
    dd 0x7e7802fa, 0xff01623b    ; 0450c: v_mov_b32_dpp v60, v59 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 04514: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2c76793b    ; 04518: v_max_num_f32_e32 v59, v59, v60
    dd 0x7e7802fa, 0xff01643b    ; 0451c: v_mov_b32_dpp v60, v59 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 04524: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2c76793b    ; 04528: v_max_num_f32_e32 v59, v59, v60
    dd 0x7e7802fa, 0xff01683b    ; 0452c: v_mov_b32_dpp v60, v59 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf8700d1    ; 04534: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_4) | instid1(VALU_DEP_1)
    dd 0x2c76793b    ; 04538: v_max_num_f32_e32 v59, v59, v60
    dd 0xbf880f9f    ; 0453c: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x3c003b26    ; 04540: ds_bpermute_b32 v60, v38, v59
    dd 0xbfc60000    ; 04548: s_wait_dscnt 0x0
    dd 0x2c76793b    ; 0454c: v_max_num_f32_e32 v59, v59, v60
    dd 0xd412000d, 0x02027734    ; 04550: v_cmp_eq_f32_e64 s13, v52, v59
    dd 0xd412000c, 0x0202772d    ; 04558: v_cmp_eq_f32_e64 s12, v45, v59
    dd 0xd412000b, 0x0202772c    ; 04560: v_cmp_eq_f32_e64 s11, v44, v59
    dd 0xd412000a, 0x0202772b    ; 04568: v_cmp_eq_f32_e64 s10, v43, v59
    dd 0xd4120009, 0x0202772a    ; 04570: v_cmp_eq_f32_e64 s9, v42, v59
    dd 0xd4120008, 0x02027728    ; 04578: v_cmp_eq_f32_e64 s8, v40, v59
    dd 0xd4120007, 0x02027729    ; 04580: v_cmp_eq_f32_e64 s7, v41, v59
    dd 0xd4120006, 0x02027732    ; 04588: v_cmp_eq_f32_e64 s6, v50, v59
    dd 0xd4120005, 0x02027733    ; 04590: v_cmp_eq_f32_e64 s5, v51, v59
    dd 0xd4120004, 0x0202772f    ; 04598: v_cmp_eq_f32_e64 s4, v47, v59
    dd 0xd4120003, 0x0202772e    ; 045a0: v_cmp_eq_f32_e64 s3, v46, v59
    dd 0xd4120002, 0x02027731    ; 045a8: v_cmp_eq_f32_e64 s2, v49, v59
    dd 0x7c247730    ; 045b0: v_cmp_eq_f32_e32 vcc_lo, v48, v59
    dd 0xd5010034, 0x00311680    ; 045b4: v_cndmask_b32_e64 v52, 0, 11, s12
    dd 0xbe8f080d    ; 045bc: s_ctz_i32_b32 s15, s13
    dd 0xbf07800d    ; 045c0: s_cmp_lg_u32 s13, 0
    dd 0x983f800f    ; 045c4: s_cselect_b32 s63, s15, 0
    dd 0xbf8704a1    ; 045c8: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xd5010034, 0x002d1534    ; 045cc: v_cndmask_b32_e64 v52, v52, 10, s11
    dd 0x810ec10d    ; 045d4: s_add_co_i32 s14, s13, -1
    dd 0x8b0e0e0d    ; 045d8: s_and_b32 s14, s13, s14
    dd 0xbf870091    ; 045dc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010034, 0x00291334    ; 045e0: v_cndmask_b32_e64 v52, v52, 9, s10
    dd 0xd5010034, 0x00251134    ; 045e8: v_cndmask_b32_e64 v52, v52, 8, s9
    dd 0xbf870091    ; 045f0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010034, 0x00210f34    ; 045f4: v_cndmask_b32_e64 v52, v52, 7, s8
    dd 0xd5010034, 0x001d0d34    ; 045fc: v_cndmask_b32_e64 v52, v52, 6, s7
    dd 0xbf870091    ; 04604: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010034, 0x00190b34    ; 04608: v_cndmask_b32_e64 v52, v52, 5, s6
    dd 0xd5010034, 0x00150934    ; 04610: v_cndmask_b32_e64 v52, v52, 4, s5
    dd 0xbf870091    ; 04618: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010034, 0x00110734    ; 0461c: v_cndmask_b32_e64 v52, v52, 3, s4
    dd 0xd5010034, 0x000d0534    ; 04624: v_cndmask_b32_e64 v52, v52, 2, s3
    dd 0xbf870091    ; 0462c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010034, 0x00090334    ; 04630: v_cndmask_b32_e64 v52, v52, 1, s2
    dd 0xd5010034, 0x01a90134    ; 04638: v_cndmask_b32_e64 v52, v52, 0, vcc_lo
    dd 0xbf88ff83    ; 04640: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870091    ; 04644: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf452085, 0x00340083, 0x3c40343b    ; 04648: v_dual_lshlrev_b32 v59, 5, v52 :: v_dual_bitop2_b32 v60, 3, v52 bitop3:0x40
    dd 0x367676ff, 0x7fffff80    ; 04654: v_and_b32_e32 v59, 0x7fffff80, v59
    dd 0xbf870001    ; 0465c: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd658003b, 0x04e6773c    ; 04660: v_or3_b32 v59, v60, v59, v57
    dd 0xbfa10025    ; 04668: s_cbranch_scc0 37
    dd 0xbf870091    ; 0466c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003c, 0x003676ff, 0x7fffffff    ; 04670: v_cndmask_b32_e64 v60, 0x7fffffff, v59, s13
    dd 0x7e7a02fa, 0xff01613c    ; 0467c: v_mov_b32_dpp v61, v60 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 04684: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x22787b3c    ; 04688: v_min_i32_e32 v60, v60, v61
    dd 0x7e7a02fa, 0xff01623c    ; 0468c: v_mov_b32_dpp v61, v60 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 04694: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x22787b3c    ; 04698: v_min_i32_e32 v60, v60, v61
    dd 0x7e7a02fa, 0xff01643c    ; 0469c: v_mov_b32_dpp v61, v60 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 046a4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x22787b3c    ; 046a8: v_min_i32_e32 v60, v60, v61
    dd 0x7e7a02fa, 0xff01683c    ; 046ac: v_mov_b32_dpp v61, v60 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf8700d1    ; 046b4: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_4) | instid1(VALU_DEP_1)
    dd 0x22787b3c    ; 046b8: v_min_i32_e32 v60, v60, v61
    dd 0xbf880f9f    ; 046bc: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x3d003c26    ; 046c0: ds_bpermute_b32 v61, v38, v60
    dd 0xbfc60000    ; 046c8: s_wait_dscnt 0x0
    dd 0x22787b3c    ; 046cc: v_min_i32_e32 v60, v60, v61
    dd 0xd44a000e, 0x0202793b    ; 046d0: v_cmp_eq_u32_e64 s14, v59, v60
    dd 0x8b0d0e0d    ; 046d8: s_and_b32 s13, s13, s14
    dd 0xbf88ff83    ; 046dc: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd501003c, 0x00350280    ; 046e0: v_cndmask_b32_e64 v60, 0, 1, s13
    dd 0xbf8704b1    ; 046e8: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xd44d000d, 0x02027880    ; 046ec: v_cmp_ne_u32_e64 s13, 0, v60
    dd 0xbf06800d    ; 046f4: s_cmp_eq_u32 s13, 0
    dd 0xbe8d080d    ; 046f8: s_ctz_i32_b32 s13, s13
    dd 0x983f0d0f    ; 046fc: s_cselect_b32 s63, s15, s13
    dd 0xcf289135, 0x003a010e, 0x3a0c1935    ; 04700: v_dual_max_num_f32 v53, v53, v58 :: v_dual_cndmask_b32 v58, v14, v25, s12
    dd 0xbf870112    ; 0470c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd760003b, 0x02007f3b    ; 04710: v_readlane_b32 s59, v59, s63
    dd 0xd4120017, 0x02026b27    ; 04718: v_cmp_eq_f32_e64 s23, v39, v53
    dd 0xbf870003    ; 04720: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd501003a, 0x002e313a    ; 04724: v_cndmask_b32_e64 v58, v58, v24, s11
    dd 0xd4120016, 0x02026b25    ; 0472c: v_cmp_eq_f32_e64 s22, v37, v53
    dd 0xd412000b, 0x02026b24    ; 04734: v_cmp_eq_f32_e64 s11, v36, v53
    dd 0xd412000c, 0x02026b23    ; 0473c: v_cmp_eq_f32_e64 s12, v35, v53
    dd 0xd412000d, 0x02026b22    ; 04744: v_cmp_eq_f32_e64 s13, v34, v53
    dd 0xd412000e, 0x02026b21    ; 0474c: v_cmp_eq_f32_e64 s14, v33, v53
    dd 0xd412000f, 0x02026b20    ; 04754: v_cmp_eq_f32_e64 s15, v32, v53
    dd 0xd4120010, 0x02026b1f    ; 0475c: v_cmp_eq_f32_e64 s16, v31, v53
    dd 0xd4120011, 0x02026b1e    ; 04764: v_cmp_eq_f32_e64 s17, v30, v53
    dd 0xd4120012, 0x02026b1d    ; 0476c: v_cmp_eq_f32_e64 s18, v29, v53
    dd 0xd4120013, 0x02026b1c    ; 04774: v_cmp_eq_f32_e64 s19, v28, v53
    dd 0xd4120014, 0x02026b1b    ; 0477c: v_cmp_eq_f32_e64 s20, v27, v53
    dd 0xd4120015, 0x02026b1a    ; 04784: v_cmp_eq_f32_e64 s21, v26, v53
    dd 0xd5010035, 0x002a2f3a    ; 0478c: v_cndmask_b32_e64 v53, v58, v23, s10
    dd 0xd501003a, 0x00591680    ; 04794: v_cndmask_b32_e64 v58, 0, 11, s22
    dd 0xbe8a0817    ; 0479c: s_ctz_i32_b32 s10, s23
    dd 0xbf078017    ; 047a0: s_cmp_lg_u32 s23, 0
    dd 0xbf870112    ; 047a4: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010035, 0x00262d35    ; 047a8: v_cndmask_b32_e64 v53, v53, v22, s9
    dd 0xd501003a, 0x002d153a    ; 047b0: v_cndmask_b32_e64 v58, v58, 10, s11
    dd 0x9809800a    ; 047b8: s_cselect_b32 s9, s10, 0
    dd 0x8137c117    ; 047bc: s_add_co_i32 s55, s23, -1
    dd 0xbf870112    ; 047c0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010035, 0x00222b35    ; 047c4: v_cndmask_b32_e64 v53, v53, v21, s8
    dd 0xd501003a, 0x0031133a    ; 047cc: v_cndmask_b32_e64 v58, v58, 9, s12
    dd 0x8b083717    ; 047d4: s_and_b32 s8, s23, s55
    dd 0xbf870112    ; 047d8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010035, 0x001e2935    ; 047dc: v_cndmask_b32_e64 v53, v53, v20, s7
    dd 0xd501003a, 0x0035113a    ; 047e4: v_cndmask_b32_e64 v58, v58, 8, s13
    dd 0xbf870112    ; 047ec: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010035, 0x001a2735    ; 047f0: v_cndmask_b32_e64 v53, v53, v19, s6
    dd 0xd501003a, 0x00390f3a    ; 047f8: v_cndmask_b32_e64 v58, v58, 7, s14
    dd 0xbf870112    ; 04800: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010035, 0x00162535    ; 04804: v_cndmask_b32_e64 v53, v53, v18, s5
    dd 0xd501003a, 0x003d0d3a    ; 0480c: v_cndmask_b32_e64 v58, v58, 6, s15
    dd 0xbf870112    ; 04814: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010035, 0x00122335    ; 04818: v_cndmask_b32_e64 v53, v53, v17, s4
    dd 0xd501003a, 0x00410b3a    ; 04820: v_cndmask_b32_e64 v58, v58, 5, s16
    dd 0xbf870112    ; 04828: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010035, 0x000e2135    ; 0482c: v_cndmask_b32_e64 v53, v53, v16, s3
    dd 0xd501003a, 0x0045093a    ; 04834: v_cndmask_b32_e64 v58, v58, 4, s17
    dd 0xbf870112    ; 0483c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010035, 0x000a1f35    ; 04840: v_cndmask_b32_e64 v53, v53, v15, s2
    dd 0xd501003a, 0x0049073a    ; 04848: v_cndmask_b32_e64 v58, v58, 3, s18
    dd 0xbf870112    ; 04850: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x026a1d35    ; 04854: v_cndmask_b32_e32 v53, v53, v14, vcc_lo
    dd 0xd501003a, 0x004d053a    ; 04858: v_cndmask_b32_e64 v58, v58, 2, s19
    dd 0xbf870112    ; 04860: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd760003c, 0x02007f35    ; 04864: v_readlane_b32 s60, v53, s63
    dd 0xd5010035, 0x0051033a    ; 0486c: v_cndmask_b32_e64 v53, v58, 1, s20
    dd 0xbf870091    ; 04874: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010035, 0x00550135    ; 04878: v_cndmask_b32_e64 v53, v53, 0, s21
    dd 0xcf452085, 0x00350083, 0x3b40353a    ; 04880: v_dual_lshlrev_b32 v58, 5, v53 :: v_dual_bitop2_b32 v59, 3, v53 bitop3:0x40
    dd 0xbf870091    ; 0488c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x367474ff, 0x7fffff80    ; 04890: v_and_b32_e32 v58, 0x7fffff80, v58
    dd 0xd658003a, 0x04e6753b    ; 04898: v_or3_b32 v58, v59, v58, v57
    dd 0xbfa10023    ; 048a0: s_cbranch_scc0 35
    dd 0xbf870091    ; 048a4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003b, 0x005e74ff, 0x7fffffff    ; 048a8: v_cndmask_b32_e64 v59, 0x7fffffff, v58, s23
    dd 0x7e7802fa, 0xff01613b    ; 048b4: v_mov_b32_dpp v60, v59 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 048bc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2276793b    ; 048c0: v_min_i32_e32 v59, v59, v60
    dd 0x7e7802fa, 0xff01623b    ; 048c4: v_mov_b32_dpp v60, v59 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 048cc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2276793b    ; 048d0: v_min_i32_e32 v59, v59, v60
    dd 0x7e7802fa, 0xff01643b    ; 048d4: v_mov_b32_dpp v60, v59 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 048dc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2276793b    ; 048e0: v_min_i32_e32 v59, v59, v60
    dd 0x7e7802fa, 0xff01683b    ; 048e4: v_mov_b32_dpp v60, v59 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf8700d1    ; 048ec: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_4) | instid1(VALU_DEP_1)
    dd 0x2276793b    ; 048f0: v_min_i32_e32 v59, v59, v60
    dd 0xbf880f9f    ; 048f4: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x3c003b26    ; 048f8: ds_bpermute_b32 v60, v38, v59
    dd 0xbfc60000    ; 04900: s_wait_dscnt 0x0
    dd 0x2276793b    ; 04904: v_min_i32_e32 v59, v59, v60
    dd 0x7c94773a    ; 04908: v_cmp_eq_u32_e32 vcc_lo, v58, v59
    dd 0x8b026a17    ; 0490c: s_and_b32 s2, s23, vcc_lo
    dd 0xbf88ff83    ; 04910: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd501003b, 0x00090280    ; 04914: v_cndmask_b32_e64 v59, 0, 1, s2
    dd 0xbf8704b1    ; 0491c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0x7c9a7680    ; 04920: v_cmp_ne_u32_e32 vcc_lo, 0, v59
    dd 0xbf06806a    ; 04924: s_cmp_eq_u32 vcc_lo, 0
    dd 0xbe82086a    ; 04928: s_ctz_i32_b32 s2, vcc_lo
    dd 0x9809020a    ; 0492c: s_cselect_b32 s9, s10, s2
    dd 0xd501003b, 0x005a1b02    ; 04930: v_cndmask_b32_e64 v59, v2, v13, s22
    dd 0xbf870112    ; 04938: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd760003e, 0x0200133a    ; 0493c: v_readlane_b32 s62, v58, s9
    dd 0xd501003a, 0x002e193b    ; 04944: v_cndmask_b32_e64 v58, v59, v12, s11
    dd 0xbf870091    ; 0494c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003a, 0x0032173a    ; 04950: v_cndmask_b32_e64 v58, v58, v11, s12
    dd 0xd501003a, 0x0036153a    ; 04958: v_cndmask_b32_e64 v58, v58, v10, s13
    dd 0xbf870091    ; 04960: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003a, 0x003a133a    ; 04964: v_cndmask_b32_e64 v58, v58, v9, s14
    dd 0xd501003a, 0x003e113a    ; 0496c: v_cndmask_b32_e64 v58, v58, v8, s15
    dd 0xbf870091    ; 04974: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003a, 0x00420f3a    ; 04978: v_cndmask_b32_e64 v58, v58, v7, s16
    dd 0xd501003a, 0x00460d3a    ; 04980: v_cndmask_b32_e64 v58, v58, v6, s17
    dd 0xbf870091    ; 04988: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003a, 0x004a0b3a    ; 0498c: v_cndmask_b32_e64 v58, v58, v5, s18
    dd 0xd501003a, 0x004e093a    ; 04994: v_cndmask_b32_e64 v58, v58, v4, s19
    dd 0xbf870091    ; 0499c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003a, 0x0052073a    ; 049a0: v_cndmask_b32_e64 v58, v58, v3, s20
    dd 0xd501003a, 0x0056053a    ; 049a8: v_cndmask_b32_e64 v58, v58, v2, s21
    dd 0xbf870001    ; 049b0: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd7600037, 0x0200133a    ; 049b4: v_readlane_b32 s55, v58, s9
    dd 0xbe8d007e    ; 049bc: s_mov_b32 s13, exec_lo
    dd 0x7d940209    ; 049c0: v_cmpx_eq_u32_e32 s9, v1
    dd 0xbfa50047    ; 049c4: s_cbranch_execz 71
    dd 0x7c9a6a87    ; 049c8: v_cmp_ne_u32_e32 vcc_lo, 7, v53
    dd 0xd44d0002, 0x02026a86    ; 049cc: v_cmp_ne_u32_e64 s2, 6, v53
    dd 0xd44d0003, 0x02026a85    ; 049d4: v_cmp_ne_u32_e64 s3, 5, v53
    dd 0xd44d0004, 0x02026a84    ; 049dc: v_cmp_ne_u32_e64 s4, 4, v53
    dd 0xd44d0005, 0x02026a83    ; 049e4: v_cmp_ne_u32_e64 s5, 3, v53
    dd 0xd44d0006, 0x02026a82    ; 049ec: v_cmp_ne_u32_e64 s6, 2, v53
    dd 0xd44d0007, 0x02026a81    ; 049f4: v_cmp_ne_u32_e64 s7, 1, v53
    dd 0xd44d0008, 0x02026a80    ; 049fc: v_cmp_ne_u32_e64 s8, 0, v53
    dd 0xd44d0009, 0x02026a8b    ; 04a04: v_cmp_ne_u32_e64 s9, 11, v53
    dd 0xd44d000a, 0x02026a8a    ; 04a0c: v_cmp_ne_u32_e64 s10, 10, v53
    dd 0xd44d000b, 0x02026a89    ; 04a14: v_cmp_ne_u32_e64 s11, 9, v53
    dd 0xd44d000c, 0x02026a88    ; 04a1c: v_cmp_ne_u32_e64 s12, 8, v53
    dd 0x024242ff, 0xff800000    ; 04a24: v_cndmask_b32_e32 v33, 0xff800000, v33, vcc_lo
    dd 0xd5010020, 0x000a40ff, 0xff800000    ; 04a2c: v_cndmask_b32_e64 v32, 0xff800000, v32, s2
    dd 0xd501001f, 0x000e3eff, 0xff800000    ; 04a38: v_cndmask_b32_e64 v31, 0xff800000, v31, s3
    dd 0xd501001e, 0x00123cff, 0xff800000    ; 04a44: v_cndmask_b32_e64 v30, 0xff800000, v30, s4
    dd 0xd501001d, 0x00163aff, 0xff800000    ; 04a50: v_cndmask_b32_e64 v29, 0xff800000, v29, s5
    dd 0xd501001c, 0x001a38ff, 0xff800000    ; 04a5c: v_cndmask_b32_e64 v28, 0xff800000, v28, s6
    dd 0xd501001b, 0x001e36ff, 0xff800000    ; 04a68: v_cndmask_b32_e64 v27, 0xff800000, v27, s7
    dd 0xd501001a, 0x002234ff, 0xff800000    ; 04a74: v_cndmask_b32_e64 v26, 0xff800000, v26, s8
    dd 0xd5010025, 0x00264aff, 0xff800000    ; 04a80: v_cndmask_b32_e64 v37, 0xff800000, v37, s9
    dd 0xd5010024, 0x002a48ff, 0xff800000    ; 04a8c: v_cndmask_b32_e64 v36, 0xff800000, v36, s10
    dd 0xd5010023, 0x002e46ff, 0xff800000    ; 04a98: v_cndmask_b32_e64 v35, 0xff800000, v35, s11
    dd 0xd5010022, 0x003244ff, 0xff800000    ; 04aa4: v_cndmask_b32_e64 v34, 0xff800000, v34, s12
    dd 0xd62a0027, 0x0472371a    ; 04ab0: v_max3_num_f32 v39, v26, v27, v28
    dd 0xd62a0035, 0x04823f1e    ; 04ab8: v_max3_num_f32 v53, v30, v31, v32
    dd 0xbf870113    ; 04ac0: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd62a003a, 0x04924722    ; 04ac4: v_max3_num_f32 v58, v34, v35, v36
    dd 0xd62a0027, 0x04d63b27    ; 04acc: v_max3_num_f32 v39, v39, v29, v53
    dd 0xbf870091    ; 04ad4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd62a0027, 0x04ea4327    ; 04ad8: v_max3_num_f32 v39, v39, v33, v58
    dd 0x2c4e4b27    ; 04ae0: v_max_num_f32_e32 v39, v39, v37
    dd 0x8c7e0d7e    ; 04ae4: s_or_b32 exec_lo, exec_lo, s13
    dd 0xbf870001    ; 04ae8: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7e6a02fa, 0xff016127    ; 04aec: v_mov_b32_dpp v53, v39 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0x7c94023f    ; 04af4: v_cmp_eq_u32_e32 vcc_lo, s63, v1
    dd 0xd44d0002, 0x02026880    ; 04af8: v_cmp_ne_u32_e64 s2, 0, v52
    dd 0xd44d0003, 0x02026881    ; 04b00: v_cmp_ne_u32_e64 s3, 1, v52
    dd 0xd44d0004, 0x02026882    ; 04b08: v_cmp_ne_u32_e64 s4, 2, v52
    dd 0xd44d0005, 0x02026883    ; 04b10: v_cmp_ne_u32_e64 s5, 3, v52
    dd 0xd44d0006, 0x02026884    ; 04b18: v_cmp_ne_u32_e64 s6, 4, v52
    dd 0xd44d0007, 0x02026885    ; 04b20: v_cmp_ne_u32_e64 s7, 5, v52
    dd 0xd44d0008, 0x02026886    ; 04b28: v_cmp_ne_u32_e64 s8, 6, v52
    dd 0xd44d0009, 0x02026887    ; 04b30: v_cmp_ne_u32_e64 s9, 7, v52
    dd 0xd44d000a, 0x02026888    ; 04b38: v_cmp_ne_u32_e64 s10, 8, v52
    dd 0xd44d000b, 0x02026889    ; 04b40: v_cmp_ne_u32_e64 s11, 9, v52
    dd 0xd44d000c, 0x0202688a    ; 04b48: v_cmp_ne_u32_e64 s12, 10, v52
    dd 0xd44d000d, 0x0202688b    ; 04b50: v_cmp_ne_u32_e64 s13, 11, v52
    dd 0xd5010034, 0x000a60ff, 0xff800000    ; 04b58: v_cndmask_b32_e64 v52, 0xff800000, v48, s2
    dd 0xd501003a, 0x000e62ff, 0xff800000    ; 04b64: v_cndmask_b32_e64 v58, 0xff800000, v49, s3
    dd 0xd501003b, 0x00125cff, 0xff800000    ; 04b70: v_cndmask_b32_e64 v59, 0xff800000, v46, s4
    dd 0xd501003c, 0x00165eff, 0xff800000    ; 04b7c: v_cndmask_b32_e64 v60, 0xff800000, v47, s5
    dd 0xd501003d, 0x001a66ff, 0xff800000    ; 04b88: v_cndmask_b32_e64 v61, 0xff800000, v51, s6
    dd 0xd501003e, 0x001e64ff, 0xff800000    ; 04b94: v_cndmask_b32_e64 v62, 0xff800000, v50, s7
    dd 0xd501003f, 0x002252ff, 0xff800000    ; 04ba0: v_cndmask_b32_e64 v63, 0xff800000, v41, s8
    dd 0xd5010040, 0x002650ff, 0xff800000    ; 04bac: v_cndmask_b32_e64 v64, 0xff800000, v40, s9
    dd 0xd5010041, 0x002a54ff, 0xff800000    ; 04bb8: v_cndmask_b32_e64 v65, 0xff800000, v42, s10
    dd 0xd5010042, 0x002e56ff, 0xff800000    ; 04bc4: v_cndmask_b32_e64 v66, 0xff800000, v43, s11
    dd 0xd5010043, 0x003258ff, 0xff800000    ; 04bd0: v_cndmask_b32_e64 v67, 0xff800000, v44, s12
    dd 0xd5010044, 0x00365aff, 0xff800000    ; 04bdc: v_cndmask_b32_e64 v68, 0xff800000, v45, s13
    dd 0xca926b27, 0x35288128    ; 04be8: v_dual_max_num_f32 v53, v39, v53 :: v_dual_cndmask_b32 v40, v40, v64
    dd 0xca527f29, 0x29327d32    ; 04bf0: v_dual_cndmask_b32 v41, v41, v63 :: v_dual_cndmask_b32 v50, v50, v62
    dd 0x02667b33    ; 04bf8: v_cndmask_b32_e32 v51, v51, v61, vcc_lo
    dd 0xbf8701d3    ; 04bfc: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_4) | instid1(VALU_DEP_3)
    dd 0x7e7a02fa, 0xff016235    ; 04c00: v_mov_b32_dpp v61, v53 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xca52792f, 0x2f2e772e    ; 04c08: v_dual_cndmask_b32 v47, v47, v60 :: v_dual_cndmask_b32 v46, v46, v59
    dd 0xca527531, 0x31306930    ; 04c10: v_dual_cndmask_b32 v49, v49, v58 :: v_dual_cndmask_b32 v48, v48, v52
    dd 0xca52892d, 0x2d2c872c    ; 04c18: v_dual_cndmask_b32 v45, v45, v68 :: v_dual_cndmask_b32 v44, v44, v67
    dd 0xca52852b, 0x2b34832a    ; 04c20: v_dual_cndmask_b32 v43, v43, v66 :: v_dual_cndmask_b32 v52, v42, v65
    dd 0xd62a002a, 0x04ba6330    ; 04c28: v_max3_num_f32 v42, v48, v49, v46
    dd 0xd62a003a, 0x04a66533    ; 04c30: v_max3_num_f32 v58, v51, v50, v41
    dd 0x2c6a7b35    ; 04c38: v_max_num_f32_e32 v53, v53, v61
    dd 0xbf870194    ; 04c3c: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd62a003b, 0x04b25734    ; 04c40: v_max3_num_f32 v59, v52, v43, v44
    dd 0xd62a002a, 0x04ea5f2a    ; 04c48: v_max3_num_f32 v42, v42, v47, v58
    dd 0xbf870113    ; 04c50: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x7e7402fa, 0xff016435    ; 04c54: v_mov_b32_dpp v58, v53 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xd62a002a, 0x04ee512a    ; 04c5c: v_max3_num_f32 v42, v42, v40, v59
    dd 0xbf870091    ; 04c64: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xca947535, 0x352a5b2a    ; 04c68: v_dual_max_num_f32 v53, v53, v58 :: v_dual_max_num_f32 v42, v42, v45
    dd 0x7e7402fa, 0xff016835    ; 04c70: v_mov_b32_dpp v58, v53 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf870092    ; 04c78: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x7e7602fa, 0xff01612a    ; 04c7c: v_mov_b32_dpp v59, v42 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xcf28a135, 0x003a012a, 0x3b003b35    ; 04c84: v_dual_max_num_f32 v53, v53, v58 :: v_dual_max_num_f32 v59, v42, v59
    dd 0xbf880f9f    ; 04c90: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x3a003526    ; 04c94: ds_bpermute_b32 v58, v38, v53
    dd 0x7e7802fa, 0xff01623b    ; 04c9c: v_mov_b32_dpp v60, v59 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 04ca4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2c76793b    ; 04ca8: v_max_num_f32_e32 v59, v59, v60
    dd 0x7e7802fa, 0xff01643b    ; 04cac: v_mov_b32_dpp v60, v59 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 04cb4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2c76793b    ; 04cb8: v_max_num_f32_e32 v59, v59, v60
    dd 0x7e7802fa, 0xff01683b    ; 04cbc: v_mov_b32_dpp v60, v59 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf8700d1    ; 04cc4: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_4) | instid1(VALU_DEP_1)
    dd 0x2c76793b    ; 04cc8: v_max_num_f32_e32 v59, v59, v60
    dd 0xbf880f9f    ; 04ccc: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x3c003b26    ; 04cd0: ds_bpermute_b32 v60, v38, v59
    dd 0xbfc60000    ; 04cd8: s_wait_dscnt 0x0
    dd 0x2c76793b    ; 04cdc: v_max_num_f32_e32 v59, v59, v60
    dd 0xd412000d, 0x0202772a    ; 04ce0: v_cmp_eq_f32_e64 s13, v42, v59
    dd 0xd412000c, 0x0202772d    ; 04ce8: v_cmp_eq_f32_e64 s12, v45, v59
    dd 0xd412000b, 0x0202772c    ; 04cf0: v_cmp_eq_f32_e64 s11, v44, v59
    dd 0xd412000a, 0x0202772b    ; 04cf8: v_cmp_eq_f32_e64 s10, v43, v59
    dd 0xd4120009, 0x02027734    ; 04d00: v_cmp_eq_f32_e64 s9, v52, v59
    dd 0xd4120008, 0x02027728    ; 04d08: v_cmp_eq_f32_e64 s8, v40, v59
    dd 0xd4120007, 0x02027729    ; 04d10: v_cmp_eq_f32_e64 s7, v41, v59
    dd 0xd4120006, 0x02027732    ; 04d18: v_cmp_eq_f32_e64 s6, v50, v59
    dd 0xd4120005, 0x02027733    ; 04d20: v_cmp_eq_f32_e64 s5, v51, v59
    dd 0xd4120004, 0x0202772f    ; 04d28: v_cmp_eq_f32_e64 s4, v47, v59
    dd 0xd4120003, 0x0202772e    ; 04d30: v_cmp_eq_f32_e64 s3, v46, v59
    dd 0xd4120002, 0x02027731    ; 04d38: v_cmp_eq_f32_e64 s2, v49, v59
    dd 0x7c247730    ; 04d40: v_cmp_eq_f32_e32 vcc_lo, v48, v59
    dd 0xd501002a, 0x00311680    ; 04d44: v_cndmask_b32_e64 v42, 0, 11, s12
    dd 0xbe8f080d    ; 04d4c: s_ctz_i32_b32 s15, s13
    dd 0xbf07800d    ; 04d50: s_cmp_lg_u32 s13, 0
    dd 0x9844800f    ; 04d54: s_cselect_b32 s68, s15, 0
    dd 0xbf8704a1    ; 04d58: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xd501002a, 0x002d152a    ; 04d5c: v_cndmask_b32_e64 v42, v42, 10, s11
    dd 0x810ec10d    ; 04d64: s_add_co_i32 s14, s13, -1
    dd 0x8b0e0e0d    ; 04d68: s_and_b32 s14, s13, s14
    dd 0xbf870091    ; 04d6c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501002a, 0x0029132a    ; 04d70: v_cndmask_b32_e64 v42, v42, 9, s10
    dd 0xd501002a, 0x0025112a    ; 04d78: v_cndmask_b32_e64 v42, v42, 8, s9
    dd 0xbf870091    ; 04d80: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501002a, 0x00210f2a    ; 04d84: v_cndmask_b32_e64 v42, v42, 7, s8
    dd 0xd501002a, 0x001d0d2a    ; 04d8c: v_cndmask_b32_e64 v42, v42, 6, s7
    dd 0xbf870091    ; 04d94: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501002a, 0x00190b2a    ; 04d98: v_cndmask_b32_e64 v42, v42, 5, s6
    dd 0xd501002a, 0x0015092a    ; 04da0: v_cndmask_b32_e64 v42, v42, 4, s5
    dd 0xbf870091    ; 04da8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501002a, 0x0011072a    ; 04dac: v_cndmask_b32_e64 v42, v42, 3, s4
    dd 0xd501002a, 0x000d052a    ; 04db4: v_cndmask_b32_e64 v42, v42, 2, s3
    dd 0xbf870091    ; 04dbc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501002a, 0x0009032a    ; 04dc0: v_cndmask_b32_e64 v42, v42, 1, s2
    dd 0xd501002a, 0x01a9012a    ; 04dc8: v_cndmask_b32_e64 v42, v42, 0, vcc_lo
    dd 0xbf88ff83    ; 04dd0: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870091    ; 04dd4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf452085, 0x002a0083, 0x3c402a3b    ; 04dd8: v_dual_lshlrev_b32 v59, 5, v42 :: v_dual_bitop2_b32 v60, 3, v42 bitop3:0x40
    dd 0x367676ff, 0x7fffff80    ; 04de4: v_and_b32_e32 v59, 0x7fffff80, v59
    dd 0xbf870001    ; 04dec: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd658003b, 0x04e6773c    ; 04df0: v_or3_b32 v59, v60, v59, v57
    dd 0xbfa10025    ; 04df8: s_cbranch_scc0 37
    dd 0xbf870091    ; 04dfc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003c, 0x003676ff, 0x7fffffff    ; 04e00: v_cndmask_b32_e64 v60, 0x7fffffff, v59, s13
    dd 0x7e7a02fa, 0xff01613c    ; 04e0c: v_mov_b32_dpp v61, v60 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 04e14: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x22787b3c    ; 04e18: v_min_i32_e32 v60, v60, v61
    dd 0x7e7a02fa, 0xff01623c    ; 04e1c: v_mov_b32_dpp v61, v60 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 04e24: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x22787b3c    ; 04e28: v_min_i32_e32 v60, v60, v61
    dd 0x7e7a02fa, 0xff01643c    ; 04e2c: v_mov_b32_dpp v61, v60 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 04e34: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x22787b3c    ; 04e38: v_min_i32_e32 v60, v60, v61
    dd 0x7e7a02fa, 0xff01683c    ; 04e3c: v_mov_b32_dpp v61, v60 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf8700d1    ; 04e44: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_4) | instid1(VALU_DEP_1)
    dd 0x22787b3c    ; 04e48: v_min_i32_e32 v60, v60, v61
    dd 0xbf880f9f    ; 04e4c: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x3d003c26    ; 04e50: ds_bpermute_b32 v61, v38, v60
    dd 0xbfc60000    ; 04e58: s_wait_dscnt 0x0
    dd 0x22787b3c    ; 04e5c: v_min_i32_e32 v60, v60, v61
    dd 0xd44a000e, 0x0202793b    ; 04e60: v_cmp_eq_u32_e64 s14, v59, v60
    dd 0x8b0d0e0d    ; 04e68: s_and_b32 s13, s13, s14
    dd 0xbf88ff83    ; 04e6c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd501003c, 0x00350280    ; 04e70: v_cndmask_b32_e64 v60, 0, 1, s13
    dd 0xbf8704b1    ; 04e78: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xd44d000d, 0x02027880    ; 04e7c: v_cmp_ne_u32_e64 s13, 0, v60
    dd 0xbf06800d    ; 04e84: s_cmp_eq_u32 s13, 0
    dd 0xbe8d080d    ; 04e88: s_ctz_i32_b32 s13, s13
    dd 0x98440d0f    ; 04e8c: s_cselect_b32 s68, s15, s13
    dd 0xcf289135, 0x003a010e, 0x3a0c1935    ; 04e90: v_dual_max_num_f32 v53, v53, v58 :: v_dual_cndmask_b32 v58, v14, v25, s12
    dd 0xbf870112    ; 04e9c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd7600040, 0x0200893b    ; 04ea0: v_readlane_b32 s64, v59, s68
    dd 0xd4120017, 0x02026b27    ; 04ea8: v_cmp_eq_f32_e64 s23, v39, v53
    dd 0xbf870003    ; 04eb0: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd501003a, 0x002e313a    ; 04eb4: v_cndmask_b32_e64 v58, v58, v24, s11
    dd 0xd4120016, 0x02026b25    ; 04ebc: v_cmp_eq_f32_e64 s22, v37, v53
    dd 0xd412000b, 0x02026b24    ; 04ec4: v_cmp_eq_f32_e64 s11, v36, v53
    dd 0xd412000c, 0x02026b23    ; 04ecc: v_cmp_eq_f32_e64 s12, v35, v53
    dd 0xd412000d, 0x02026b22    ; 04ed4: v_cmp_eq_f32_e64 s13, v34, v53
    dd 0xd412000e, 0x02026b21    ; 04edc: v_cmp_eq_f32_e64 s14, v33, v53
    dd 0xd412000f, 0x02026b20    ; 04ee4: v_cmp_eq_f32_e64 s15, v32, v53
    dd 0xd4120010, 0x02026b1f    ; 04eec: v_cmp_eq_f32_e64 s16, v31, v53
    dd 0xd4120011, 0x02026b1e    ; 04ef4: v_cmp_eq_f32_e64 s17, v30, v53
    dd 0xd4120012, 0x02026b1d    ; 04efc: v_cmp_eq_f32_e64 s18, v29, v53
    dd 0xd4120013, 0x02026b1c    ; 04f04: v_cmp_eq_f32_e64 s19, v28, v53
    dd 0xd4120014, 0x02026b1b    ; 04f0c: v_cmp_eq_f32_e64 s20, v27, v53
    dd 0xd4120015, 0x02026b1a    ; 04f14: v_cmp_eq_f32_e64 s21, v26, v53
    dd 0xd5010035, 0x002a2f3a    ; 04f1c: v_cndmask_b32_e64 v53, v58, v23, s10
    dd 0xd501003a, 0x00591680    ; 04f24: v_cndmask_b32_e64 v58, 0, 11, s22
    dd 0xbe8a0817    ; 04f2c: s_ctz_i32_b32 s10, s23
    dd 0xbf078017    ; 04f30: s_cmp_lg_u32 s23, 0
    dd 0xbf870112    ; 04f34: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010035, 0x00262d35    ; 04f38: v_cndmask_b32_e64 v53, v53, v22, s9
    dd 0xd501003a, 0x002d153a    ; 04f40: v_cndmask_b32_e64 v58, v58, 10, s11
    dd 0x9809800a    ; 04f48: s_cselect_b32 s9, s10, 0
    dd 0x813fc117    ; 04f4c: s_add_co_i32 s63, s23, -1
    dd 0xbf870112    ; 04f50: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010035, 0x00222b35    ; 04f54: v_cndmask_b32_e64 v53, v53, v21, s8
    dd 0xd501003a, 0x0031133a    ; 04f5c: v_cndmask_b32_e64 v58, v58, 9, s12
    dd 0x8b083f17    ; 04f64: s_and_b32 s8, s23, s63
    dd 0xbf870112    ; 04f68: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010035, 0x001e2935    ; 04f6c: v_cndmask_b32_e64 v53, v53, v20, s7
    dd 0xd501003a, 0x0035113a    ; 04f74: v_cndmask_b32_e64 v58, v58, 8, s13
    dd 0xbf870112    ; 04f7c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010035, 0x001a2735    ; 04f80: v_cndmask_b32_e64 v53, v53, v19, s6
    dd 0xd501003a, 0x00390f3a    ; 04f88: v_cndmask_b32_e64 v58, v58, 7, s14
    dd 0xbf870112    ; 04f90: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010035, 0x00162535    ; 04f94: v_cndmask_b32_e64 v53, v53, v18, s5
    dd 0xd501003a, 0x003d0d3a    ; 04f9c: v_cndmask_b32_e64 v58, v58, 6, s15
    dd 0xbf870112    ; 04fa4: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010035, 0x00122335    ; 04fa8: v_cndmask_b32_e64 v53, v53, v17, s4
    dd 0xd501003a, 0x00410b3a    ; 04fb0: v_cndmask_b32_e64 v58, v58, 5, s16
    dd 0xbf870112    ; 04fb8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010035, 0x000e2135    ; 04fbc: v_cndmask_b32_e64 v53, v53, v16, s3
    dd 0xd501003a, 0x0045093a    ; 04fc4: v_cndmask_b32_e64 v58, v58, 4, s17
    dd 0xbf870112    ; 04fcc: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010035, 0x000a1f35    ; 04fd0: v_cndmask_b32_e64 v53, v53, v15, s2
    dd 0xd501003a, 0x0049073a    ; 04fd8: v_cndmask_b32_e64 v58, v58, 3, s18
    dd 0xbf870112    ; 04fe0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x026a1d35    ; 04fe4: v_cndmask_b32_e32 v53, v53, v14, vcc_lo
    dd 0xd501003a, 0x004d053a    ; 04fe8: v_cndmask_b32_e64 v58, v58, 2, s19
    dd 0xbf870112    ; 04ff0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd7600042, 0x02008935    ; 04ff4: v_readlane_b32 s66, v53, s68
    dd 0xd5010035, 0x0051033a    ; 04ffc: v_cndmask_b32_e64 v53, v58, 1, s20
    dd 0xbf870091    ; 05004: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010035, 0x00550135    ; 05008: v_cndmask_b32_e64 v53, v53, 0, s21
    dd 0xcf452085, 0x00350083, 0x3b40353a    ; 05010: v_dual_lshlrev_b32 v58, 5, v53 :: v_dual_bitop2_b32 v59, 3, v53 bitop3:0x40
    dd 0xbf870091    ; 0501c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x367474ff, 0x7fffff80    ; 05020: v_and_b32_e32 v58, 0x7fffff80, v58
    dd 0xd658003a, 0x04e6753b    ; 05028: v_or3_b32 v58, v59, v58, v57
    dd 0xbfa10023    ; 05030: s_cbranch_scc0 35
    dd 0xbf870091    ; 05034: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003b, 0x005e74ff, 0x7fffffff    ; 05038: v_cndmask_b32_e64 v59, 0x7fffffff, v58, s23
    dd 0x7e7802fa, 0xff01613b    ; 05044: v_mov_b32_dpp v60, v59 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0504c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2276793b    ; 05050: v_min_i32_e32 v59, v59, v60
    dd 0x7e7802fa, 0xff01623b    ; 05054: v_mov_b32_dpp v60, v59 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0505c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2276793b    ; 05060: v_min_i32_e32 v59, v59, v60
    dd 0x7e7802fa, 0xff01643b    ; 05064: v_mov_b32_dpp v60, v59 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0506c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2276793b    ; 05070: v_min_i32_e32 v59, v59, v60
    dd 0x7e7802fa, 0xff01683b    ; 05074: v_mov_b32_dpp v60, v59 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf8700d1    ; 0507c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_4) | instid1(VALU_DEP_1)
    dd 0x2276793b    ; 05080: v_min_i32_e32 v59, v59, v60
    dd 0xbf880f9f    ; 05084: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x3c003b26    ; 05088: ds_bpermute_b32 v60, v38, v59
    dd 0xbfc60000    ; 05090: s_wait_dscnt 0x0
    dd 0x2276793b    ; 05094: v_min_i32_e32 v59, v59, v60
    dd 0x7c94773a    ; 05098: v_cmp_eq_u32_e32 vcc_lo, v58, v59
    dd 0x8b026a17    ; 0509c: s_and_b32 s2, s23, vcc_lo
    dd 0xbf88ff83    ; 050a0: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd501003b, 0x00090280    ; 050a4: v_cndmask_b32_e64 v59, 0, 1, s2
    dd 0xbf8704b1    ; 050ac: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0x7c9a7680    ; 050b0: v_cmp_ne_u32_e32 vcc_lo, 0, v59
    dd 0xbf06806a    ; 050b4: s_cmp_eq_u32 vcc_lo, 0
    dd 0xbe82086a    ; 050b8: s_ctz_i32_b32 s2, vcc_lo
    dd 0x9809020a    ; 050bc: s_cselect_b32 s9, s10, s2
    dd 0xd501003b, 0x005a1b02    ; 050c0: v_cndmask_b32_e64 v59, v2, v13, s22
    dd 0xbf870112    ; 050c8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd7600043, 0x0200133a    ; 050cc: v_readlane_b32 s67, v58, s9
    dd 0xd501003a, 0x002e193b    ; 050d4: v_cndmask_b32_e64 v58, v59, v12, s11
    dd 0xbf870091    ; 050dc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003a, 0x0032173a    ; 050e0: v_cndmask_b32_e64 v58, v58, v11, s12
    dd 0xd501003a, 0x0036153a    ; 050e8: v_cndmask_b32_e64 v58, v58, v10, s13
    dd 0xbf870091    ; 050f0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003a, 0x003a133a    ; 050f4: v_cndmask_b32_e64 v58, v58, v9, s14
    dd 0xd501003a, 0x003e113a    ; 050fc: v_cndmask_b32_e64 v58, v58, v8, s15
    dd 0xbf870091    ; 05104: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003a, 0x00420f3a    ; 05108: v_cndmask_b32_e64 v58, v58, v7, s16
    dd 0xd501003a, 0x00460d3a    ; 05110: v_cndmask_b32_e64 v58, v58, v6, s17
    dd 0xbf870091    ; 05118: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003a, 0x004a0b3a    ; 0511c: v_cndmask_b32_e64 v58, v58, v5, s18
    dd 0xd501003a, 0x004e093a    ; 05124: v_cndmask_b32_e64 v58, v58, v4, s19
    dd 0xbf870091    ; 0512c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003a, 0x0052073a    ; 05130: v_cndmask_b32_e64 v58, v58, v3, s20
    dd 0xd501003a, 0x0056053a    ; 05138: v_cndmask_b32_e64 v58, v58, v2, s21
    dd 0xbf870001    ; 05140: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd760003f, 0x0200133a    ; 05144: v_readlane_b32 s63, v58, s9
    dd 0xbe8d007e    ; 0514c: s_mov_b32 s13, exec_lo
    dd 0x7d940209    ; 05150: v_cmpx_eq_u32_e32 s9, v1
    dd 0xbfa50047    ; 05154: s_cbranch_execz 71
    dd 0x7c9a6a87    ; 05158: v_cmp_ne_u32_e32 vcc_lo, 7, v53
    dd 0xd44d0002, 0x02026a86    ; 0515c: v_cmp_ne_u32_e64 s2, 6, v53
    dd 0xd44d0003, 0x02026a85    ; 05164: v_cmp_ne_u32_e64 s3, 5, v53
    dd 0xd44d0004, 0x02026a84    ; 0516c: v_cmp_ne_u32_e64 s4, 4, v53
    dd 0xd44d0005, 0x02026a83    ; 05174: v_cmp_ne_u32_e64 s5, 3, v53
    dd 0xd44d0006, 0x02026a82    ; 0517c: v_cmp_ne_u32_e64 s6, 2, v53
    dd 0xd44d0007, 0x02026a81    ; 05184: v_cmp_ne_u32_e64 s7, 1, v53
    dd 0xd44d0008, 0x02026a80    ; 0518c: v_cmp_ne_u32_e64 s8, 0, v53
    dd 0xd44d0009, 0x02026a8b    ; 05194: v_cmp_ne_u32_e64 s9, 11, v53
    dd 0xd44d000a, 0x02026a8a    ; 0519c: v_cmp_ne_u32_e64 s10, 10, v53
    dd 0xd44d000b, 0x02026a89    ; 051a4: v_cmp_ne_u32_e64 s11, 9, v53
    dd 0xd44d000c, 0x02026a88    ; 051ac: v_cmp_ne_u32_e64 s12, 8, v53
    dd 0x024242ff, 0xff800000    ; 051b4: v_cndmask_b32_e32 v33, 0xff800000, v33, vcc_lo
    dd 0xd5010020, 0x000a40ff, 0xff800000    ; 051bc: v_cndmask_b32_e64 v32, 0xff800000, v32, s2
    dd 0xd501001f, 0x000e3eff, 0xff800000    ; 051c8: v_cndmask_b32_e64 v31, 0xff800000, v31, s3
    dd 0xd501001e, 0x00123cff, 0xff800000    ; 051d4: v_cndmask_b32_e64 v30, 0xff800000, v30, s4
    dd 0xd501001d, 0x00163aff, 0xff800000    ; 051e0: v_cndmask_b32_e64 v29, 0xff800000, v29, s5
    dd 0xd501001c, 0x001a38ff, 0xff800000    ; 051ec: v_cndmask_b32_e64 v28, 0xff800000, v28, s6
    dd 0xd501001b, 0x001e36ff, 0xff800000    ; 051f8: v_cndmask_b32_e64 v27, 0xff800000, v27, s7
    dd 0xd501001a, 0x002234ff, 0xff800000    ; 05204: v_cndmask_b32_e64 v26, 0xff800000, v26, s8
    dd 0xd5010025, 0x00264aff, 0xff800000    ; 05210: v_cndmask_b32_e64 v37, 0xff800000, v37, s9
    dd 0xd5010024, 0x002a48ff, 0xff800000    ; 0521c: v_cndmask_b32_e64 v36, 0xff800000, v36, s10
    dd 0xd5010023, 0x002e46ff, 0xff800000    ; 05228: v_cndmask_b32_e64 v35, 0xff800000, v35, s11
    dd 0xd5010022, 0x003244ff, 0xff800000    ; 05234: v_cndmask_b32_e64 v34, 0xff800000, v34, s12
    dd 0xd62a0027, 0x0472371a    ; 05240: v_max3_num_f32 v39, v26, v27, v28
    dd 0xd62a0035, 0x04823f1e    ; 05248: v_max3_num_f32 v53, v30, v31, v32
    dd 0xbf870113    ; 05250: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd62a003a, 0x04924722    ; 05254: v_max3_num_f32 v58, v34, v35, v36
    dd 0xd62a0027, 0x04d63b27    ; 0525c: v_max3_num_f32 v39, v39, v29, v53
    dd 0xbf870091    ; 05264: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd62a0027, 0x04ea4327    ; 05268: v_max3_num_f32 v39, v39, v33, v58
    dd 0x2c4e4b27    ; 05270: v_max_num_f32_e32 v39, v39, v37
    dd 0x8c7e0d7e    ; 05274: s_or_b32 exec_lo, exec_lo, s13
    dd 0xbf870001    ; 05278: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7e6a02fa, 0xff016127    ; 0527c: v_mov_b32_dpp v53, v39 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0x7c940244    ; 05284: v_cmp_eq_u32_e32 vcc_lo, s68, v1
    dd 0xd44d0002, 0x02025480    ; 05288: v_cmp_ne_u32_e64 s2, 0, v42
    dd 0xd44d0003, 0x02025481    ; 05290: v_cmp_ne_u32_e64 s3, 1, v42
    dd 0xd44d0004, 0x02025482    ; 05298: v_cmp_ne_u32_e64 s4, 2, v42
    dd 0xd44d0005, 0x02025483    ; 052a0: v_cmp_ne_u32_e64 s5, 3, v42
    dd 0xd44d0006, 0x02025484    ; 052a8: v_cmp_ne_u32_e64 s6, 4, v42
    dd 0xd44d0007, 0x02025485    ; 052b0: v_cmp_ne_u32_e64 s7, 5, v42
    dd 0xd44d0008, 0x02025486    ; 052b8: v_cmp_ne_u32_e64 s8, 6, v42
    dd 0xd44d0009, 0x02025487    ; 052c0: v_cmp_ne_u32_e64 s9, 7, v42
    dd 0xd44d000a, 0x02025488    ; 052c8: v_cmp_ne_u32_e64 s10, 8, v42
    dd 0xd44d000b, 0x02025489    ; 052d0: v_cmp_ne_u32_e64 s11, 9, v42
    dd 0xd44d000c, 0x0202548a    ; 052d8: v_cmp_ne_u32_e64 s12, 10, v42
    dd 0xd44d000d, 0x0202548b    ; 052e0: v_cmp_ne_u32_e64 s13, 11, v42
    dd 0xd501003a, 0x000a60ff, 0xff800000    ; 052e8: v_cndmask_b32_e64 v58, 0xff800000, v48, s2
    dd 0xd501003b, 0x000e62ff, 0xff800000    ; 052f4: v_cndmask_b32_e64 v59, 0xff800000, v49, s3
    dd 0xd501003c, 0x00125cff, 0xff800000    ; 05300: v_cndmask_b32_e64 v60, 0xff800000, v46, s4
    dd 0xd501003d, 0x00165eff, 0xff800000    ; 0530c: v_cndmask_b32_e64 v61, 0xff800000, v47, s5
    dd 0xd501003e, 0x001a66ff, 0xff800000    ; 05318: v_cndmask_b32_e64 v62, 0xff800000, v51, s6
    dd 0xd501002a, 0x001e64ff, 0xff800000    ; 05324: v_cndmask_b32_e64 v42, 0xff800000, v50, s7
    dd 0xd501003f, 0x002252ff, 0xff800000    ; 05330: v_cndmask_b32_e64 v63, 0xff800000, v41, s8
    dd 0xd5010040, 0x002650ff, 0xff800000    ; 0533c: v_cndmask_b32_e64 v64, 0xff800000, v40, s9
    dd 0xd5010041, 0x002a68ff, 0xff800000    ; 05348: v_cndmask_b32_e64 v65, 0xff800000, v52, s10
    dd 0xd5010042, 0x002e56ff, 0xff800000    ; 05354: v_cndmask_b32_e64 v66, 0xff800000, v43, s11
    dd 0xd5010043, 0x003258ff, 0xff800000    ; 05360: v_cndmask_b32_e64 v67, 0xff800000, v44, s12
    dd 0xd5010044, 0x00365aff, 0xff800000    ; 0536c: v_cndmask_b32_e64 v68, 0xff800000, v45, s13
    dd 0xcf289127, 0x00350128, 0x356a4045    ; 05378: v_dual_max_num_f32 v69, v39, v53 :: v_dual_cndmask_b32 v53, v40, v64, vcc_lo
    dd 0xca527f29, 0x292a5532    ; 05384: v_dual_cndmask_b32 v41, v41, v63 :: v_dual_cndmask_b32 v42, v50, v42
    dd 0x02507d33    ; 0538c: v_cndmask_b32_e32 v40, v51, v62, vcc_lo
    dd 0xbf8701d3    ; 05390: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_4) | instid1(VALU_DEP_3)
    dd 0x7e6602fa, 0xff016245    ; 05394: v_mov_b32_dpp v51, v69 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xcf24912f, 0x6a3d012e, 0x2e6a3c32    ; 0539c: v_dual_cndmask_b32 v50, v47, v61, vcc_lo :: v_dual_cndmask_b32 v46, v46, v60, vcc_lo
    dd 0xca527731, 0x2f307530    ; 053a8: v_dual_cndmask_b32 v47, v49, v59 :: v_dual_cndmask_b32 v48, v48, v58
    dd 0xca52892d, 0x2d2c872c    ; 053b0: v_dual_cndmask_b32 v45, v45, v68 :: v_dual_cndmask_b32 v44, v44, v67
    dd 0xcf24912b, 0x6a420134, 0x316a412b    ; 053b8: v_dual_cndmask_b32 v43, v43, v66, vcc_lo :: v_dual_cndmask_b32 v49, v52, v65, vcc_lo
    dd 0xd62a0034, 0x04ba5f30    ; 053c4: v_max3_num_f32 v52, v48, v47, v46
    dd 0xd62a003a, 0x04a65528    ; 053cc: v_max3_num_f32 v58, v40, v42, v41
    dd 0x2c666745    ; 053d4: v_max_num_f32_e32 v51, v69, v51
    dd 0xbf870194    ; 053d8: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd62a003b, 0x04b25731    ; 053dc: v_max3_num_f32 v59, v49, v43, v44
    dd 0xd62a0034, 0x04ea6534    ; 053e4: v_max3_num_f32 v52, v52, v50, v58
    dd 0xbf870113    ; 053ec: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x7e7402fa, 0xff016433    ; 053f0: v_mov_b32_dpp v58, v51 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xd62a0034, 0x04ee6b34    ; 053f8: v_max3_num_f32 v52, v52, v53, v59
    dd 0xbf870091    ; 05400: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf28a133, 0x003a0134, 0x3b002d33    ; 05404: v_dual_max_num_f32 v51, v51, v58 :: v_dual_max_num_f32 v59, v52, v45
    dd 0x7e6802fa, 0xff016833    ; 05410: v_mov_b32_dpp v52, v51 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf870112    ; 05418: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x7e7402fa, 0xff01613b    ; 0541c: v_mov_b32_dpp v58, v59 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0x2c686933    ; 05424: v_max_num_f32_e32 v52, v51, v52
    dd 0xbf8700c2    ; 05428: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_3) | instid1(VALU_DEP_1)
    dd 0x2c66753b    ; 0542c: v_max_num_f32_e32 v51, v59, v58
    dd 0xbf880f9f    ; 05430: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x3a003426    ; 05434: ds_bpermute_b32 v58, v38, v52
    dd 0x7e7802fa, 0xff016233    ; 0543c: v_mov_b32_dpp v60, v51 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0x2c667933    ; 05444: v_max_num_f32_e32 v51, v51, v60
    dd 0xbf870091    ; 05448: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x7e7802fa, 0xff016433    ; 0544c: v_mov_b32_dpp v60, v51 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0x2c667933    ; 05454: v_max_num_f32_e32 v51, v51, v60
    dd 0xbf870091    ; 05458: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x7e7802fa, 0xff016833    ; 0545c: v_mov_b32_dpp v60, v51 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0x2c667933    ; 05464: v_max_num_f32_e32 v51, v51, v60
    dd 0xbf880f9f    ; 05468: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x3c003326    ; 0546c: ds_bpermute_b32 v60, v38, v51
    dd 0xbfc60000    ; 05474: s_wait_dscnt 0x0
    dd 0x2c667933    ; 05478: v_max_num_f32_e32 v51, v51, v60
    dd 0xbf870001    ; 0547c: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd412000d, 0x0202673b    ; 05480: v_cmp_eq_f32_e64 s13, v59, v51
    dd 0xd412000c, 0x0202672d    ; 05488: v_cmp_eq_f32_e64 s12, v45, v51
    dd 0xd412000b, 0x0202672c    ; 05490: v_cmp_eq_f32_e64 s11, v44, v51
    dd 0xd412000a, 0x0202672b    ; 05498: v_cmp_eq_f32_e64 s10, v43, v51
    dd 0xd4120009, 0x02026731    ; 054a0: v_cmp_eq_f32_e64 s9, v49, v51
    dd 0xd4120008, 0x02026735    ; 054a8: v_cmp_eq_f32_e64 s8, v53, v51
    dd 0xd4120007, 0x02026729    ; 054b0: v_cmp_eq_f32_e64 s7, v41, v51
    dd 0xd4120006, 0x0202672a    ; 054b8: v_cmp_eq_f32_e64 s6, v42, v51
    dd 0xd4120005, 0x02026728    ; 054c0: v_cmp_eq_f32_e64 s5, v40, v51
    dd 0xd4120004, 0x02026732    ; 054c8: v_cmp_eq_f32_e64 s4, v50, v51
    dd 0xd4120003, 0x0202672e    ; 054d0: v_cmp_eq_f32_e64 s3, v46, v51
    dd 0xd4120002, 0x0202672f    ; 054d8: v_cmp_eq_f32_e64 s2, v47, v51
    dd 0x7c246730    ; 054e0: v_cmp_eq_f32_e32 vcc_lo, v48, v51
    dd 0xbf88ff83    ; 054e4: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd5010033, 0x00311680    ; 054e8: v_cndmask_b32_e64 v51, 0, 11, s12
    dd 0xbe8f080d    ; 054f0: s_ctz_i32_b32 s15, s13
    dd 0xbf07800d    ; 054f4: s_cmp_lg_u32 s13, 0
    dd 0x9848800f    ; 054f8: s_cselect_b32 s72, s15, 0
    dd 0xbf8704a1    ; 054fc: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xd5010033, 0x002d1533    ; 05500: v_cndmask_b32_e64 v51, v51, 10, s11
    dd 0x810ec10d    ; 05508: s_add_co_i32 s14, s13, -1
    dd 0x8b0e0e0d    ; 0550c: s_and_b32 s14, s13, s14
    dd 0xbf870091    ; 05510: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010033, 0x00291333    ; 05514: v_cndmask_b32_e64 v51, v51, 9, s10
    dd 0xd5010033, 0x00251133    ; 0551c: v_cndmask_b32_e64 v51, v51, 8, s9
    dd 0xbf870091    ; 05524: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010033, 0x00210f33    ; 05528: v_cndmask_b32_e64 v51, v51, 7, s8
    dd 0xd5010033, 0x001d0d33    ; 05530: v_cndmask_b32_e64 v51, v51, 6, s7
    dd 0xbf870091    ; 05538: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010033, 0x00190b33    ; 0553c: v_cndmask_b32_e64 v51, v51, 5, s6
    dd 0xd5010033, 0x00150933    ; 05544: v_cndmask_b32_e64 v51, v51, 4, s5
    dd 0xbf870091    ; 0554c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010033, 0x00110733    ; 05550: v_cndmask_b32_e64 v51, v51, 3, s4
    dd 0xd5010033, 0x000d0533    ; 05558: v_cndmask_b32_e64 v51, v51, 2, s3
    dd 0xbf870091    ; 05560: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010033, 0x00090333    ; 05564: v_cndmask_b32_e64 v51, v51, 1, s2
    dd 0xd5010033, 0x01a90133    ; 0556c: v_cndmask_b32_e64 v51, v51, 0, vcc_lo
    dd 0xbf870091    ; 05574: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf452085, 0x00330083, 0x3c40333b    ; 05578: v_dual_lshlrev_b32 v59, 5, v51 :: v_dual_bitop2_b32 v60, 3, v51 bitop3:0x40
    dd 0x367676ff, 0x7fffff80    ; 05584: v_and_b32_e32 v59, 0x7fffff80, v59
    dd 0xbf870001    ; 0558c: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd658003b, 0x04e6773c    ; 05590: v_or3_b32 v59, v60, v59, v57
    dd 0xbfa10025    ; 05598: s_cbranch_scc0 37
    dd 0xbf870091    ; 0559c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003c, 0x003676ff, 0x7fffffff    ; 055a0: v_cndmask_b32_e64 v60, 0x7fffffff, v59, s13
    dd 0x7e7a02fa, 0xff01613c    ; 055ac: v_mov_b32_dpp v61, v60 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 055b4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x22787b3c    ; 055b8: v_min_i32_e32 v60, v60, v61
    dd 0x7e7a02fa, 0xff01623c    ; 055bc: v_mov_b32_dpp v61, v60 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 055c4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x22787b3c    ; 055c8: v_min_i32_e32 v60, v60, v61
    dd 0x7e7a02fa, 0xff01643c    ; 055cc: v_mov_b32_dpp v61, v60 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 055d4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x22787b3c    ; 055d8: v_min_i32_e32 v60, v60, v61
    dd 0x7e7a02fa, 0xff01683c    ; 055dc: v_mov_b32_dpp v61, v60 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf8700d1    ; 055e4: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_4) | instid1(VALU_DEP_1)
    dd 0x22787b3c    ; 055e8: v_min_i32_e32 v60, v60, v61
    dd 0xbf880f9f    ; 055ec: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x3d003c26    ; 055f0: ds_bpermute_b32 v61, v38, v60
    dd 0xbfc60000    ; 055f8: s_wait_dscnt 0x0
    dd 0x22787b3c    ; 055fc: v_min_i32_e32 v60, v60, v61
    dd 0xd44a000e, 0x0202793b    ; 05600: v_cmp_eq_u32_e64 s14, v59, v60
    dd 0x8b0d0e0d    ; 05608: s_and_b32 s13, s13, s14
    dd 0xbf88ff83    ; 0560c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd501003c, 0x00350280    ; 05610: v_cndmask_b32_e64 v60, 0, 1, s13
    dd 0xbf8704b1    ; 05618: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xd44d000d, 0x02027880    ; 0561c: v_cmp_ne_u32_e64 s13, 0, v60
    dd 0xbf06800d    ; 05624: s_cmp_eq_u32 s13, 0
    dd 0xbe8d080d    ; 05628: s_ctz_i32_b32 s13, s13
    dd 0x98480d0f    ; 0562c: s_cselect_b32 s72, s15, s13
    dd 0xcf289134, 0x003a010e, 0x3a0c1934    ; 05630: v_dual_max_num_f32 v52, v52, v58 :: v_dual_cndmask_b32 v58, v14, v25, s12
    dd 0xbf870112    ; 0563c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd7600045, 0x0200913b    ; 05640: v_readlane_b32 s69, v59, s72
    dd 0xd4120017, 0x02026927    ; 05648: v_cmp_eq_f32_e64 s23, v39, v52
    dd 0xbf870003    ; 05650: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd501003a, 0x002e313a    ; 05654: v_cndmask_b32_e64 v58, v58, v24, s11
    dd 0xd4120016, 0x02026925    ; 0565c: v_cmp_eq_f32_e64 s22, v37, v52
    dd 0xd412000b, 0x02026924    ; 05664: v_cmp_eq_f32_e64 s11, v36, v52
    dd 0xd412000c, 0x02026923    ; 0566c: v_cmp_eq_f32_e64 s12, v35, v52
    dd 0xd412000d, 0x02026922    ; 05674: v_cmp_eq_f32_e64 s13, v34, v52
    dd 0xd412000e, 0x02026921    ; 0567c: v_cmp_eq_f32_e64 s14, v33, v52
    dd 0xd412000f, 0x02026920    ; 05684: v_cmp_eq_f32_e64 s15, v32, v52
    dd 0xd4120010, 0x0202691f    ; 0568c: v_cmp_eq_f32_e64 s16, v31, v52
    dd 0xd4120011, 0x0202691e    ; 05694: v_cmp_eq_f32_e64 s17, v30, v52
    dd 0xd4120012, 0x0202691d    ; 0569c: v_cmp_eq_f32_e64 s18, v29, v52
    dd 0xd4120013, 0x0202691c    ; 056a4: v_cmp_eq_f32_e64 s19, v28, v52
    dd 0xd4120014, 0x0202691b    ; 056ac: v_cmp_eq_f32_e64 s20, v27, v52
    dd 0xd4120015, 0x0202691a    ; 056b4: v_cmp_eq_f32_e64 s21, v26, v52
    dd 0xd5010034, 0x002a2f3a    ; 056bc: v_cndmask_b32_e64 v52, v58, v23, s10
    dd 0xd501003a, 0x00591680    ; 056c4: v_cndmask_b32_e64 v58, 0, 11, s22
    dd 0xbe8a0817    ; 056cc: s_ctz_i32_b32 s10, s23
    dd 0xbf078017    ; 056d0: s_cmp_lg_u32 s23, 0
    dd 0xbf870112    ; 056d4: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010034, 0x00262d34    ; 056d8: v_cndmask_b32_e64 v52, v52, v22, s9
    dd 0xd501003a, 0x002d153a    ; 056e0: v_cndmask_b32_e64 v58, v58, 10, s11
    dd 0x9809800a    ; 056e8: s_cselect_b32 s9, s10, 0
    dd 0x8144c117    ; 056ec: s_add_co_i32 s68, s23, -1
    dd 0xbf870112    ; 056f0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010034, 0x00222b34    ; 056f4: v_cndmask_b32_e64 v52, v52, v21, s8
    dd 0xd501003a, 0x0031133a    ; 056fc: v_cndmask_b32_e64 v58, v58, 9, s12
    dd 0x8b084417    ; 05704: s_and_b32 s8, s23, s68
    dd 0xbf870112    ; 05708: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010034, 0x001e2934    ; 0570c: v_cndmask_b32_e64 v52, v52, v20, s7
    dd 0xd501003a, 0x0035113a    ; 05714: v_cndmask_b32_e64 v58, v58, 8, s13
    dd 0xbf870112    ; 0571c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010034, 0x001a2734    ; 05720: v_cndmask_b32_e64 v52, v52, v19, s6
    dd 0xd501003a, 0x00390f3a    ; 05728: v_cndmask_b32_e64 v58, v58, 7, s14
    dd 0xbf870112    ; 05730: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010034, 0x00162534    ; 05734: v_cndmask_b32_e64 v52, v52, v18, s5
    dd 0xd501003a, 0x003d0d3a    ; 0573c: v_cndmask_b32_e64 v58, v58, 6, s15
    dd 0xbf870112    ; 05744: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010034, 0x00122334    ; 05748: v_cndmask_b32_e64 v52, v52, v17, s4
    dd 0xd501003a, 0x00410b3a    ; 05750: v_cndmask_b32_e64 v58, v58, 5, s16
    dd 0xbf870112    ; 05758: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010034, 0x000e2134    ; 0575c: v_cndmask_b32_e64 v52, v52, v16, s3
    dd 0xd501003a, 0x0045093a    ; 05764: v_cndmask_b32_e64 v58, v58, 4, s17
    dd 0xbf870112    ; 0576c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010034, 0x000a1f34    ; 05770: v_cndmask_b32_e64 v52, v52, v15, s2
    dd 0xd501003a, 0x0049073a    ; 05778: v_cndmask_b32_e64 v58, v58, 3, s18
    dd 0xbf870112    ; 05780: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x02681d34    ; 05784: v_cndmask_b32_e32 v52, v52, v14, vcc_lo
    dd 0xd501003a, 0x004d053a    ; 05788: v_cndmask_b32_e64 v58, v58, 2, s19
    dd 0xbf870112    ; 05790: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd7600046, 0x02009134    ; 05794: v_readlane_b32 s70, v52, s72
    dd 0xd5010034, 0x0051033a    ; 0579c: v_cndmask_b32_e64 v52, v58, 1, s20
    dd 0xbf870091    ; 057a4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010034, 0x00550134    ; 057a8: v_cndmask_b32_e64 v52, v52, 0, s21
    dd 0xcf452085, 0x00340083, 0x3b40343a    ; 057b0: v_dual_lshlrev_b32 v58, 5, v52 :: v_dual_bitop2_b32 v59, 3, v52 bitop3:0x40
    dd 0xbf870091    ; 057bc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x367474ff, 0x7fffff80    ; 057c0: v_and_b32_e32 v58, 0x7fffff80, v58
    dd 0xd658003a, 0x04e6753b    ; 057c8: v_or3_b32 v58, v59, v58, v57
    dd 0xbfa10023    ; 057d0: s_cbranch_scc0 35
    dd 0xbf870091    ; 057d4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003b, 0x005e74ff, 0x7fffffff    ; 057d8: v_cndmask_b32_e64 v59, 0x7fffffff, v58, s23
    dd 0x7e7802fa, 0xff01613b    ; 057e4: v_mov_b32_dpp v60, v59 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 057ec: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2276793b    ; 057f0: v_min_i32_e32 v59, v59, v60
    dd 0x7e7802fa, 0xff01623b    ; 057f4: v_mov_b32_dpp v60, v59 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 057fc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2276793b    ; 05800: v_min_i32_e32 v59, v59, v60
    dd 0x7e7802fa, 0xff01643b    ; 05804: v_mov_b32_dpp v60, v59 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0580c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2276793b    ; 05810: v_min_i32_e32 v59, v59, v60
    dd 0x7e7802fa, 0xff01683b    ; 05814: v_mov_b32_dpp v60, v59 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf8700d1    ; 0581c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_4) | instid1(VALU_DEP_1)
    dd 0x2276793b    ; 05820: v_min_i32_e32 v59, v59, v60
    dd 0xbf880f9f    ; 05824: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x3c003b26    ; 05828: ds_bpermute_b32 v60, v38, v59
    dd 0xbfc60000    ; 05830: s_wait_dscnt 0x0
    dd 0x2276793b    ; 05834: v_min_i32_e32 v59, v59, v60
    dd 0x7c94773a    ; 05838: v_cmp_eq_u32_e32 vcc_lo, v58, v59
    dd 0x8b026a17    ; 0583c: s_and_b32 s2, s23, vcc_lo
    dd 0xbf88ff83    ; 05840: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd501003b, 0x00090280    ; 05844: v_cndmask_b32_e64 v59, 0, 1, s2
    dd 0xbf8704b1    ; 0584c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0x7c9a7680    ; 05850: v_cmp_ne_u32_e32 vcc_lo, 0, v59
    dd 0xbf06806a    ; 05854: s_cmp_eq_u32 vcc_lo, 0
    dd 0xbe82086a    ; 05858: s_ctz_i32_b32 s2, vcc_lo
    dd 0x9809020a    ; 0585c: s_cselect_b32 s9, s10, s2
    dd 0xd501003b, 0x005a1b02    ; 05860: v_cndmask_b32_e64 v59, v2, v13, s22
    dd 0xbf870112    ; 05868: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd7600047, 0x0200133a    ; 0586c: v_readlane_b32 s71, v58, s9
    dd 0xd501003a, 0x002e193b    ; 05874: v_cndmask_b32_e64 v58, v59, v12, s11
    dd 0xbf870091    ; 0587c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003a, 0x0032173a    ; 05880: v_cndmask_b32_e64 v58, v58, v11, s12
    dd 0xd501003a, 0x0036153a    ; 05888: v_cndmask_b32_e64 v58, v58, v10, s13
    dd 0xbf870091    ; 05890: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003a, 0x003a133a    ; 05894: v_cndmask_b32_e64 v58, v58, v9, s14
    dd 0xd501003a, 0x003e113a    ; 0589c: v_cndmask_b32_e64 v58, v58, v8, s15
    dd 0xbf870091    ; 058a4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003a, 0x00420f3a    ; 058a8: v_cndmask_b32_e64 v58, v58, v7, s16
    dd 0xd501003a, 0x00460d3a    ; 058b0: v_cndmask_b32_e64 v58, v58, v6, s17
    dd 0xbf870091    ; 058b8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003a, 0x004a0b3a    ; 058bc: v_cndmask_b32_e64 v58, v58, v5, s18
    dd 0xd501003a, 0x004e093a    ; 058c4: v_cndmask_b32_e64 v58, v58, v4, s19
    dd 0xbf870091    ; 058cc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003a, 0x0052073a    ; 058d0: v_cndmask_b32_e64 v58, v58, v3, s20
    dd 0xd501003a, 0x0056053a    ; 058d8: v_cndmask_b32_e64 v58, v58, v2, s21
    dd 0xbf870001    ; 058e0: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd7600044, 0x0200133a    ; 058e4: v_readlane_b32 s68, v58, s9
    dd 0xbe8d007e    ; 058ec: s_mov_b32 s13, exec_lo
    dd 0x7d940209    ; 058f0: v_cmpx_eq_u32_e32 s9, v1
    dd 0xbfa50047    ; 058f4: s_cbranch_execz 71
    dd 0x7c9a6887    ; 058f8: v_cmp_ne_u32_e32 vcc_lo, 7, v52
    dd 0xd44d0002, 0x02026883    ; 058fc: v_cmp_ne_u32_e64 s2, 3, v52
    dd 0xd44d0003, 0x02026884    ; 05904: v_cmp_ne_u32_e64 s3, 4, v52
    dd 0xd44d0004, 0x02026885    ; 0590c: v_cmp_ne_u32_e64 s4, 5, v52
    dd 0xd44d0005, 0x02026886    ; 05914: v_cmp_ne_u32_e64 s5, 6, v52
    dd 0xd44d0006, 0x02026880    ; 0591c: v_cmp_ne_u32_e64 s6, 0, v52
    dd 0xd44d0007, 0x02026881    ; 05924: v_cmp_ne_u32_e64 s7, 1, v52
    dd 0xd44d0008, 0x02026882    ; 0592c: v_cmp_ne_u32_e64 s8, 2, v52
    dd 0xd44d0009, 0x0202688b    ; 05934: v_cmp_ne_u32_e64 s9, 11, v52
    dd 0xd44d000a, 0x02026888    ; 0593c: v_cmp_ne_u32_e64 s10, 8, v52
    dd 0xd44d000b, 0x02026889    ; 05944: v_cmp_ne_u32_e64 s11, 9, v52
    dd 0xd44d000c, 0x0202688a    ; 0594c: v_cmp_ne_u32_e64 s12, 10, v52
    dd 0x024242ff, 0xff800000    ; 05954: v_cndmask_b32_e32 v33, 0xff800000, v33, vcc_lo
    dd 0xd501001d, 0x000a3aff, 0xff800000    ; 0595c: v_cndmask_b32_e64 v29, 0xff800000, v29, s2
    dd 0xd501001e, 0x000e3cff, 0xff800000    ; 05968: v_cndmask_b32_e64 v30, 0xff800000, v30, s3
    dd 0xd501001f, 0x00123eff, 0xff800000    ; 05974: v_cndmask_b32_e64 v31, 0xff800000, v31, s4
    dd 0xd5010020, 0x001640ff, 0xff800000    ; 05980: v_cndmask_b32_e64 v32, 0xff800000, v32, s5
    dd 0xd501001a, 0x001a34ff, 0xff800000    ; 0598c: v_cndmask_b32_e64 v26, 0xff800000, v26, s6
    dd 0xd501001b, 0x001e36ff, 0xff800000    ; 05998: v_cndmask_b32_e64 v27, 0xff800000, v27, s7
    dd 0xd501001c, 0x002238ff, 0xff800000    ; 059a4: v_cndmask_b32_e64 v28, 0xff800000, v28, s8
    dd 0xd5010025, 0x00264aff, 0xff800000    ; 059b0: v_cndmask_b32_e64 v37, 0xff800000, v37, s9
    dd 0xd5010022, 0x002a44ff, 0xff800000    ; 059bc: v_cndmask_b32_e64 v34, 0xff800000, v34, s10
    dd 0xd5010023, 0x002e46ff, 0xff800000    ; 059c8: v_cndmask_b32_e64 v35, 0xff800000, v35, s11
    dd 0xd5010024, 0x003248ff, 0xff800000    ; 059d4: v_cndmask_b32_e64 v36, 0xff800000, v36, s12
    dd 0xd62a0027, 0x0472371a    ; 059e0: v_max3_num_f32 v39, v26, v27, v28
    dd 0xd62a0034, 0x04823f1e    ; 059e8: v_max3_num_f32 v52, v30, v31, v32
    dd 0xbf870113    ; 059f0: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd62a003a, 0x04924722    ; 059f4: v_max3_num_f32 v58, v34, v35, v36
    dd 0xd62a0027, 0x04d23b27    ; 059fc: v_max3_num_f32 v39, v39, v29, v52
    dd 0xbf870091    ; 05a04: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd62a0027, 0x04ea4327    ; 05a08: v_max3_num_f32 v39, v39, v33, v58
    dd 0x2c4e4b27    ; 05a10: v_max_num_f32_e32 v39, v39, v37
    dd 0x8c7e0d7e    ; 05a14: s_or_b32 exec_lo, exec_lo, s13
    dd 0xbf870001    ; 05a18: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7e6802fa, 0xff016127    ; 05a1c: v_mov_b32_dpp v52, v39 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0x7c940248    ; 05a24: v_cmp_eq_u32_e32 vcc_lo, s72, v1
    dd 0xd44d0002, 0x02026680    ; 05a28: v_cmp_ne_u32_e64 s2, 0, v51
    dd 0xd44d0003, 0x02026681    ; 05a30: v_cmp_ne_u32_e64 s3, 1, v51
    dd 0xd44d0004, 0x02026682    ; 05a38: v_cmp_ne_u32_e64 s4, 2, v51
    dd 0xd44d0005, 0x02026684    ; 05a40: v_cmp_ne_u32_e64 s5, 4, v51
    dd 0xd44d0006, 0x02026685    ; 05a48: v_cmp_ne_u32_e64 s6, 5, v51
    dd 0xd44d0007, 0x02026686    ; 05a50: v_cmp_ne_u32_e64 s7, 6, v51
    dd 0xd44d0008, 0x02026683    ; 05a58: v_cmp_ne_u32_e64 s8, 3, v51
    dd 0xd44d0009, 0x02026687    ; 05a60: v_cmp_ne_u32_e64 s9, 7, v51
    dd 0xd44d000a, 0x02026688    ; 05a68: v_cmp_ne_u32_e64 s10, 8, v51
    dd 0xd44d000b, 0x02026689    ; 05a70: v_cmp_ne_u32_e64 s11, 9, v51
    dd 0xd44d000c, 0x0202668a    ; 05a78: v_cmp_ne_u32_e64 s12, 10, v51
    dd 0xd44d000d, 0x0202668b    ; 05a80: v_cmp_ne_u32_e64 s13, 11, v51
    dd 0xd5010033, 0x000a60ff, 0xff800000    ; 05a88: v_cndmask_b32_e64 v51, 0xff800000, v48, s2
    dd 0xd501003a, 0x000e5eff, 0xff800000    ; 05a94: v_cndmask_b32_e64 v58, 0xff800000, v47, s3
    dd 0xd501003b, 0x00125cff, 0xff800000    ; 05aa0: v_cndmask_b32_e64 v59, 0xff800000, v46, s4
    dd 0xd501003c, 0x001650ff, 0xff800000    ; 05aac: v_cndmask_b32_e64 v60, 0xff800000, v40, s5
    dd 0xd501003d, 0x001a54ff, 0xff800000    ; 05ab8: v_cndmask_b32_e64 v61, 0xff800000, v42, s6
    dd 0xd501003e, 0x001e52ff, 0xff800000    ; 05ac4: v_cndmask_b32_e64 v62, 0xff800000, v41, s7
    dd 0xd501003f, 0x002264ff, 0xff800000    ; 05ad0: v_cndmask_b32_e64 v63, 0xff800000, v50, s8
    dd 0xd5010040, 0x00266aff, 0xff800000    ; 05adc: v_cndmask_b32_e64 v64, 0xff800000, v53, s9
    dd 0xd5010041, 0x002a62ff, 0xff800000    ; 05ae8: v_cndmask_b32_e64 v65, 0xff800000, v49, s10
    dd 0xd5010042, 0x002e56ff, 0xff800000    ; 05af4: v_cndmask_b32_e64 v66, 0xff800000, v43, s11
    dd 0xd5010043, 0x003258ff, 0xff800000    ; 05b00: v_cndmask_b32_e64 v67, 0xff800000, v44, s12
    dd 0xbe8200ff, 0xff800000    ; 05b0c: s_mov_b32 s2, 0xff800000
    dd 0xbf8701b9    ; 05b14: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(VALU_DEP_3)
    dd 0xcf24a002, 0x0d2d0127, 0x34003444    ; 05b18: v_dual_cndmask_b32 v68, s2, v45, s13 :: v_dual_max_num_f32 v52, v39, v52
    dd 0xca528135, 0x35327f32    ; 05b24: v_dual_cndmask_b32 v53, v53, v64 :: v_dual_cndmask_b32 v50, v50, v63
    dd 0xcf249129, 0x6a3e012a, 0x2a6a3d3e    ; 05b2c: v_dual_cndmask_b32 v62, v41, v62, vcc_lo :: v_dual_cndmask_b32 v42, v42, v61, vcc_lo
    dd 0x7e5202fa, 0xff016234    ; 05b38: v_mov_b32_dpp v41, v52 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xcf249128, 0x6a3c012e, 0x2e6a3b3c    ; 05b40: v_dual_cndmask_b32 v60, v40, v60, vcc_lo :: v_dual_cndmask_b32 v46, v46, v59, vcc_lo
    dd 0xca52752f, 0x2f306730    ; 05b4c: v_dual_cndmask_b32 v47, v47, v58 :: v_dual_cndmask_b32 v48, v48, v51
    dd 0xca52892d, 0x2d2c872c    ; 05b54: v_dual_cndmask_b32 v45, v45, v68 :: v_dual_cndmask_b32 v44, v44, v67
    dd 0xcf24912b, 0x6a420131, 0x316a412b    ; 05b5c: v_dual_cndmask_b32 v43, v43, v66, vcc_lo :: v_dual_cndmask_b32 v49, v49, v65, vcc_lo
    dd 0xbf870233    ; 05b68: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(VALU_DEP_4)
    dd 0xd62a0028, 0x04ba5f30    ; 05b6c: v_max3_num_f32 v40, v48, v47, v46
    dd 0xd62a0033, 0x04fa553c    ; 05b74: v_max3_num_f32 v51, v60, v42, v62
    dd 0x2c525334    ; 05b7c: v_max_num_f32_e32 v41, v52, v41
    dd 0xd62a0034, 0x04b25731    ; 05b80: v_max3_num_f32 v52, v49, v43, v44
    dd 0xbf870193    ; 05b88: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd62a0028, 0x04ce6528    ; 05b8c: v_max3_num_f32 v40, v40, v50, v51
    dd 0x7e6602fa, 0xff016429    ; 05b94: v_mov_b32_dpp v51, v41 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870092    ; 05b9c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd62a0028, 0x04d26b28    ; 05ba0: v_max3_num_f32 v40, v40, v53, v52
    dd 0xcf28a129, 0x00330128, 0x33002d29    ; 05ba8: v_dual_max_num_f32 v41, v41, v51 :: v_dual_max_num_f32 v51, v40, v45
    dd 0xbf870111    ; 05bb4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x7e5002fa, 0xff016829    ; 05bb8: v_mov_b32_dpp v40, v41 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0x7e6802fa, 0xff016133    ; 05bc0: v_mov_b32_dpp v52, v51 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf870112    ; 05bc8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x2c505129    ; 05bcc: v_max_num_f32_e32 v40, v41, v40
    dd 0x2c686933    ; 05bd0: v_max_num_f32_e32 v52, v51, v52
    dd 0xbf881f9f    ; 05bd4: s_wait_alu depctr_va_vdst(1)
    dd 0xdacc0000, 0x29002826    ; 05bd8: ds_bpermute_b32 v41, v38, v40
    dd 0x7e7402fa, 0xff016234    ; 05be0: v_mov_b32_dpp v58, v52 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 05be8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2c687534    ; 05bec: v_max_num_f32_e32 v52, v52, v58
    dd 0x7e7402fa, 0xff016434    ; 05bf0: v_mov_b32_dpp v58, v52 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 05bf8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2c687534    ; 05bfc: v_max_num_f32_e32 v52, v52, v58
    dd 0x7e7402fa, 0xff016834    ; 05c00: v_mov_b32_dpp v58, v52 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf8700d1    ; 05c08: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_4) | instid1(VALU_DEP_1)
    dd 0x2c687534    ; 05c0c: v_max_num_f32_e32 v52, v52, v58
    dd 0xbf880f9f    ; 05c10: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x3a003426    ; 05c14: ds_bpermute_b32 v58, v38, v52
    dd 0xbfc60000    ; 05c1c: s_wait_dscnt 0x0
    dd 0x2c687534    ; 05c20: v_max_num_f32_e32 v52, v52, v58
    dd 0xd4120003, 0x02026933    ; 05c24: v_cmp_eq_f32_e64 s3, v51, v52
    dd 0xd4120002, 0x0202692d    ; 05c2c: v_cmp_eq_f32_e64 s2, v45, v52
    dd 0x7c24692c    ; 05c34: v_cmp_eq_f32_e32 vcc_lo, v44, v52
    dd 0xd4120016, 0x0202692b    ; 05c38: v_cmp_eq_f32_e64 s22, v43, v52
    dd 0xd4120014, 0x02026931    ; 05c40: v_cmp_eq_f32_e64 s20, v49, v52
    dd 0xd4120013, 0x02026935    ; 05c48: v_cmp_eq_f32_e64 s19, v53, v52
    dd 0xd4120011, 0x0202693e    ; 05c50: v_cmp_eq_f32_e64 s17, v62, v52
    dd 0xd4120010, 0x0202692a    ; 05c58: v_cmp_eq_f32_e64 s16, v42, v52
    dd 0xd412000f, 0x0202693c    ; 05c60: v_cmp_eq_f32_e64 s15, v60, v52
    dd 0xd412000e, 0x02026932    ; 05c68: v_cmp_eq_f32_e64 s14, v50, v52
    dd 0xd412000c, 0x0202692e    ; 05c70: v_cmp_eq_f32_e64 s12, v46, v52
    dd 0xd412000b, 0x0202692f    ; 05c78: v_cmp_eq_f32_e64 s11, v47, v52
    dd 0xd4120007, 0x02026930    ; 05c80: v_cmp_eq_f32_e64 s7, v48, v52
    dd 0xd501002a, 0x00091680    ; 05c88: v_cndmask_b32_e64 v42, 0, 11, s2
    dd 0xbe850803    ; 05c90: s_ctz_i32_b32 s5, s3
    dd 0xbf078003    ; 05c94: s_cmp_lg_u32 s3, 0
    dd 0x98498005    ; 05c98: s_cselect_b32 s73, s5, 0
    dd 0xbf8704a1    ; 05c9c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xd501002a, 0x01a9152a    ; 05ca0: v_cndmask_b32_e64 v42, v42, 10, vcc_lo
    dd 0x8104c103    ; 05ca8: s_add_co_i32 s4, s3, -1
    dd 0x8b040403    ; 05cac: s_and_b32 s4, s3, s4
    dd 0xbf870091    ; 05cb0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501002a, 0x0059132a    ; 05cb4: v_cndmask_b32_e64 v42, v42, 9, s22
    dd 0xd501002a, 0x0051112a    ; 05cbc: v_cndmask_b32_e64 v42, v42, 8, s20
    dd 0xbf870091    ; 05cc4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501002a, 0x004d0f2a    ; 05cc8: v_cndmask_b32_e64 v42, v42, 7, s19
    dd 0xd501002a, 0x00450d2a    ; 05cd0: v_cndmask_b32_e64 v42, v42, 6, s17
    dd 0xbf870091    ; 05cd8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501002a, 0x00410b2a    ; 05cdc: v_cndmask_b32_e64 v42, v42, 5, s16
    dd 0xd501002a, 0x003d092a    ; 05ce4: v_cndmask_b32_e64 v42, v42, 4, s15
    dd 0xbf870091    ; 05cec: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501002a, 0x0039072a    ; 05cf0: v_cndmask_b32_e64 v42, v42, 3, s14
    dd 0xd501002a, 0x0031052a    ; 05cf8: v_cndmask_b32_e64 v42, v42, 2, s12
    dd 0xbf870091    ; 05d00: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501002a, 0x002d032a    ; 05d04: v_cndmask_b32_e64 v42, v42, 1, s11
    dd 0xd501002a, 0x001d012a    ; 05d0c: v_cndmask_b32_e64 v42, v42, 0, s7
    dd 0xbf870091    ; 05d14: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf452085, 0x002a0083, 0x2a402a2b    ; 05d18: v_dual_lshlrev_b32 v43, 5, v42 :: v_dual_bitop2_b32 v42, 3, v42 bitop3:0x40
    dd 0x365656ff, 0x7fffff80    ; 05d24: v_and_b32_e32 v43, 0x7fffff80, v43
    dd 0xbf870001    ; 05d2c: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd658002a, 0x04e6572a    ; 05d30: v_or3_b32 v42, v42, v43, v57
    dd 0xbfa10025    ; 05d38: s_cbranch_scc0 37
    dd 0xbf870091    ; 05d3c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501002b, 0x000e54ff, 0x7fffffff    ; 05d40: v_cndmask_b32_e64 v43, 0x7fffffff, v42, s3
    dd 0x7e5802fa, 0xff01612b    ; 05d4c: v_mov_b32_dpp v44, v43 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 05d54: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2256592b    ; 05d58: v_min_i32_e32 v43, v43, v44
    dd 0x7e5802fa, 0xff01622b    ; 05d5c: v_mov_b32_dpp v44, v43 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 05d64: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2256592b    ; 05d68: v_min_i32_e32 v43, v43, v44
    dd 0x7e5802fa, 0xff01642b    ; 05d6c: v_mov_b32_dpp v44, v43 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 05d74: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2256592b    ; 05d78: v_min_i32_e32 v43, v43, v44
    dd 0x7e5802fa, 0xff01682b    ; 05d7c: v_mov_b32_dpp v44, v43 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf8700d1    ; 05d84: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_4) | instid1(VALU_DEP_1)
    dd 0x2256592b    ; 05d88: v_min_i32_e32 v43, v43, v44
    dd 0xbf880f9f    ; 05d8c: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x2c002b26    ; 05d90: ds_bpermute_b32 v44, v38, v43
    dd 0xbfc60000    ; 05d98: s_wait_dscnt 0x0
    dd 0x2256592b    ; 05d9c: v_min_i32_e32 v43, v43, v44
    dd 0xd44a0004, 0x0202572a    ; 05da0: v_cmp_eq_u32_e64 s4, v42, v43
    dd 0x8b030403    ; 05da8: s_and_b32 s3, s3, s4
    dd 0xbf88ff83    ; 05dac: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd501002b, 0x000d0280    ; 05db0: v_cndmask_b32_e64 v43, 0, 1, s3
    dd 0xbf8704b1    ; 05db8: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xd44d0003, 0x02025680    ; 05dbc: v_cmp_ne_u32_e64 s3, 0, v43
    dd 0xbf068003    ; 05dc4: s_cmp_eq_u32 s3, 0
    dd 0xbe830803    ; 05dc8: s_ctz_i32_b32 s3, s3
    dd 0x98490305    ; 05dcc: s_cselect_b32 s73, s5, s3
    dd 0xbf88ff87    ; 05dd0: s_wait_alu depctr_vm_vsrc(1)
    dd 0x2c505328    ; 05dd4: v_max_num_f32_e32 v40, v40, v41
    dd 0xd5010019, 0x000a330e    ; 05dd8: v_cndmask_b32_e64 v25, v14, v25, s2
    dd 0xd7600048, 0x0200932a    ; 05de0: v_readlane_b32 s72, v42, s73
    dd 0xbf870193    ; 05de8: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd4120017, 0x02025127    ; 05dec: v_cmp_eq_f32_e64 s23, v39, v40
    dd 0x02303119    ; 05df4: v_cndmask_b32_e32 v24, v25, v24, vcc_lo
    dd 0xd4120015, 0x02025125    ; 05df8: v_cmp_eq_f32_e64 s21, v37, v40
    dd 0xd4120012, 0x02025124    ; 05e00: v_cmp_eq_f32_e64 s18, v36, v40
    dd 0xd412000d, 0x02025123    ; 05e08: v_cmp_eq_f32_e64 s13, v35, v40
    dd 0xd412000a, 0x02025122    ; 05e10: v_cmp_eq_f32_e64 s10, v34, v40
    dd 0xd4120009, 0x02025121    ; 05e18: v_cmp_eq_f32_e64 s9, v33, v40
    dd 0xd4120008, 0x02025120    ; 05e20: v_cmp_eq_f32_e64 s8, v32, v40
    dd 0x7c24511f    ; 05e28: v_cmp_eq_f32_e32 vcc_lo, v31, v40
    dd 0xd4120002, 0x0202511e    ; 05e2c: v_cmp_eq_f32_e64 s2, v30, v40
    dd 0xd4120003, 0x0202511d    ; 05e34: v_cmp_eq_f32_e64 s3, v29, v40
    dd 0xd4120004, 0x0202511c    ; 05e3c: v_cmp_eq_f32_e64 s4, v28, v40
    dd 0xd4120005, 0x0202511b    ; 05e44: v_cmp_eq_f32_e64 s5, v27, v40
    dd 0xd4120006, 0x0202511a    ; 05e4c: v_cmp_eq_f32_e64 s6, v26, v40
    dd 0xd5010017, 0x005a2f18    ; 05e54: v_cndmask_b32_e64 v23, v24, v23, s22
    dd 0xd5010018, 0x00551680    ; 05e5c: v_cndmask_b32_e64 v24, 0, 11, s21
    dd 0xbe960817    ; 05e64: s_ctz_i32_b32 s22, s23
    dd 0xbf078017    ; 05e68: s_cmp_lg_u32 s23, 0
    dd 0xbf870112    ; 05e6c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010016, 0x00522d17    ; 05e70: v_cndmask_b32_e64 v22, v23, v22, s20
    dd 0xd5010017, 0x00491518    ; 05e78: v_cndmask_b32_e64 v23, v24, 10, s18
    dd 0x98148016    ; 05e80: s_cselect_b32 s20, s22, 0
    dd 0x814ac117    ; 05e84: s_add_co_i32 s74, s23, -1
    dd 0xbf870112    ; 05e88: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010015, 0x004e2b16    ; 05e8c: v_cndmask_b32_e64 v21, v22, v21, s19
    dd 0xd5010016, 0x00351317    ; 05e94: v_cndmask_b32_e64 v22, v23, 9, s13
    dd 0x8b134a17    ; 05e9c: s_and_b32 s19, s23, s74
    dd 0xbf870112    ; 05ea0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010014, 0x00462915    ; 05ea4: v_cndmask_b32_e64 v20, v21, v20, s17
    dd 0xd5010015, 0x00291116    ; 05eac: v_cndmask_b32_e64 v21, v22, 8, s10
    dd 0xbf870112    ; 05eb4: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010013, 0x00422714    ; 05eb8: v_cndmask_b32_e64 v19, v20, v19, s16
    dd 0xd5010014, 0x00250f15    ; 05ec0: v_cndmask_b32_e64 v20, v21, 7, s9
    dd 0xbf870112    ; 05ec8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010012, 0x003e2513    ; 05ecc: v_cndmask_b32_e64 v18, v19, v18, s15
    dd 0xd5010013, 0x00210d14    ; 05ed4: v_cndmask_b32_e64 v19, v20, 6, s8
    dd 0xbf870112    ; 05edc: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010011, 0x003a2312    ; 05ee0: v_cndmask_b32_e64 v17, v18, v17, s14
    dd 0xd5010012, 0x01a90b13    ; 05ee8: v_cndmask_b32_e64 v18, v19, 5, vcc_lo
    dd 0xbf870112    ; 05ef0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010010, 0x00322111    ; 05ef4: v_cndmask_b32_e64 v16, v17, v16, s12
    dd 0xd5010011, 0x00090912    ; 05efc: v_cndmask_b32_e64 v17, v18, 4, s2
    dd 0xbf870112    ; 05f04: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd501000f, 0x002e1f10    ; 05f08: v_cndmask_b32_e64 v15, v16, v15, s11
    dd 0xd5010010, 0x000d0711    ; 05f10: v_cndmask_b32_e64 v16, v17, 3, s3
    dd 0xbf870112    ; 05f18: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd501000e, 0x001e1d0f    ; 05f1c: v_cndmask_b32_e64 v14, v15, v14, s7
    dd 0xd501000f, 0x00110510    ; 05f24: v_cndmask_b32_e64 v15, v16, 2, s4
    dd 0xbf870112    ; 05f2c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd7600013, 0x0200930e    ; 05f30: v_readlane_b32 s19, v14, s73
    dd 0xd501000e, 0x0015030f    ; 05f38: v_cndmask_b32_e64 v14, v15, 1, s5
    dd 0xbf870091    ; 05f40: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501000e, 0x0019010e    ; 05f44: v_cndmask_b32_e64 v14, v14, 0, s6
    dd 0xcf452085, 0x000e0083, 0x0e400e0f    ; 05f4c: v_dual_lshlrev_b32 v15, 5, v14 :: v_dual_bitop2_b32 v14, 3, v14 bitop3:0x40
    dd 0xbf870091    ; 05f58: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x361e1eff, 0x7fffff80    ; 05f5c: v_and_b32_e32 v15, 0x7fffff80, v15
    dd 0xd658000e, 0x04e61f0e    ; 05f64: v_or3_b32 v14, v14, v15, v57
    dd 0xbfa10025    ; 05f6c: s_cbranch_scc0 37
    dd 0xbf870091    ; 05f70: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501000f, 0x005e1cff, 0x7fffffff    ; 05f74: v_cndmask_b32_e64 v15, 0x7fffffff, v14, s23
    dd 0x7e2002fa, 0xff01610f    ; 05f80: v_mov_b32_dpp v16, v15 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 05f88: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x221e210f    ; 05f8c: v_min_i32_e32 v15, v15, v16
    dd 0x7e2002fa, 0xff01620f    ; 05f90: v_mov_b32_dpp v16, v15 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 05f98: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x221e210f    ; 05f9c: v_min_i32_e32 v15, v15, v16
    dd 0x7e2002fa, 0xff01640f    ; 05fa0: v_mov_b32_dpp v16, v15 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 05fa8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x221e210f    ; 05fac: v_min_i32_e32 v15, v15, v16
    dd 0x7e2002fa, 0xff01680f    ; 05fb0: v_mov_b32_dpp v16, v15 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf8700d1    ; 05fb8: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_4) | instid1(VALU_DEP_1)
    dd 0x221e210f    ; 05fbc: v_min_i32_e32 v15, v15, v16
    dd 0xbf880f9f    ; 05fc0: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x10000f26    ; 05fc4: ds_bpermute_b32 v16, v38, v15
    dd 0xbfc60000    ; 05fcc: s_wait_dscnt 0x0
    dd 0x221e210f    ; 05fd0: v_min_i32_e32 v15, v15, v16
    dd 0xd44a0007, 0x02021f0e    ; 05fd4: v_cmp_eq_u32_e64 s7, v14, v15
    dd 0x8b070717    ; 05fdc: s_and_b32 s7, s23, s7
    dd 0xbf88ff83    ; 05fe0: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd501000f, 0x001d0280    ; 05fe4: v_cndmask_b32_e64 v15, 0, 1, s7
    dd 0xbf8704b1    ; 05fec: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xd44d0007, 0x02021e80    ; 05ff0: v_cmp_ne_u32_e64 s7, 0, v15
    dd 0xbf068007    ; 05ff8: s_cmp_eq_u32 s7, 0
    dd 0xbe870807    ; 05ffc: s_ctz_i32_b32 s7, s7
    dd 0x98140716    ; 06000: s_cselect_b32 s20, s22, s7
    dd 0xd44a000b, 0x02020280    ; 06004: v_cmp_eq_u32_e64 s11, 0, v1
    dd 0xd44a000c, 0x02020281    ; 0600c: v_cmp_eq_u32_e64 s12, 1, v1
    dd 0xd44a000e, 0x02020282    ; 06014: v_cmp_eq_u32_e64 s14, 2, v1
    dd 0xd44a000f, 0x02020283    ; 0601c: v_cmp_eq_u32_e64 s15, 3, v1
    dd 0xd44a0010, 0x02020284    ; 06024: v_cmp_eq_u32_e64 s16, 4, v1
    dd 0xd44a0011, 0x02020285    ; 0602c: v_cmp_eq_u32_e64 s17, 5, v1
    dd 0xd501000d, 0x00561b02    ; 06034: v_cndmask_b32_e64 v13, v2, v13, s21
    dd 0xd7600015, 0x0200290e    ; 0603c: v_readlane_b32 s21, v14, s20
    dd 0xd44c0007, 0x02020286    ; 06044: v_cmp_gt_u32_e64 s7, 6, v1
    dd 0xd501000e, 0x002c4c80    ; 0604c: v_cndmask_b32_e64 v14, 0, s38, s11
    dd 0xd501000f, 0x002c4a80    ; 06054: v_cndmask_b32_e64 v15, 0, s37, s11
    dd 0xd5010010, 0x002c4e80    ; 0605c: v_cndmask_b32_e64 v16, 0, s39, s11
    dd 0xd5010011, 0x002c5080    ; 06064: v_cndmask_b32_e64 v17, 0, s40, s11
    dd 0xd501000c, 0x004a190d    ; 0606c: v_cndmask_b32_e64 v12, v13, v12, s18
    dd 0xd501000d, 0x0030690e    ; 06074: v_cndmask_b32_e64 v13, v14, s52, s12
    dd 0xd501000e, 0x0030530f    ; 0607c: v_cndmask_b32_e64 v14, v15, s41, s12
    dd 0xd501000f, 0x00306b10    ; 06084: v_cndmask_b32_e64 v15, v16, s53, s12
    dd 0xd5010010, 0x00306d11    ; 0608c: v_cndmask_b32_e64 v16, v17, s54, s12
    dd 0xd501000b, 0x0036170c    ; 06094: v_cndmask_b32_e64 v11, v12, v11, s13
    dd 0xd501000c, 0x0038790d    ; 0609c: v_cndmask_b32_e64 v12, v13, s60, s14
    dd 0xd501000d, 0x00386f0e    ; 060a4: v_cndmask_b32_e64 v13, v14, s55, s14
    dd 0xd501000e, 0x0038770f    ; 060ac: v_cndmask_b32_e64 v14, v15, s59, s14
    dd 0xd501000f, 0x00387d10    ; 060b4: v_cndmask_b32_e64 v15, v16, s62, s14
    dd 0xd501000a, 0x002a150b    ; 060bc: v_cndmask_b32_e64 v10, v11, v10, s10
    dd 0xd501000b, 0x003c850c    ; 060c4: v_cndmask_b32_e64 v11, v12, s66, s15
    dd 0xd501000c, 0x003c7f0d    ; 060cc: v_cndmask_b32_e64 v12, v13, s63, s15
    dd 0xd501000d, 0x003c810e    ; 060d4: v_cndmask_b32_e64 v13, v14, s64, s15
    dd 0xd501000e, 0x003c870f    ; 060dc: v_cndmask_b32_e64 v14, v15, s67, s15
    dd 0xd5010009, 0x0026130a    ; 060e4: v_cndmask_b32_e64 v9, v10, v9, s9
    dd 0xd501000a, 0x00408d0b    ; 060ec: v_cndmask_b32_e64 v10, v11, s70, s16
    dd 0xd501000b, 0x0040890c    ; 060f4: v_cndmask_b32_e64 v11, v12, s68, s16
    dd 0xd501000c, 0x00408b0d    ; 060fc: v_cndmask_b32_e64 v12, v13, s69, s16
    dd 0xd501000d, 0x00408f0e    ; 06104: v_cndmask_b32_e64 v13, v14, s71, s16
    dd 0xd5010008, 0x00221109    ; 0610c: v_cndmask_b32_e64 v8, v9, v8, s8
    dd 0xd501000a, 0x0044270a    ; 06114: v_cndmask_b32_e64 v10, v10, s19, s17
    dd 0xaa888638    ; 0611c: s_mul_u64 s[8:9], s[56:57], 6
    dd 0xd5010009, 0x0044910c    ; 06120: v_cndmask_b32_e64 v9, v12, s72, s17
    dd 0xd501001f, 0x00442b0d    ; 06128: v_cndmask_b32_e64 v31, v13, s21, s17
    dd 0x020e0f08    ; 06130: v_cndmask_b32_e32 v7, v8, v7, vcc_lo
    dd 0xbf870091    ; 06134: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010006, 0x000a0d07    ; 06138: v_cndmask_b32_e64 v6, v7, v6, s2
    dd 0xd5010005, 0x000e0b06    ; 06140: v_cndmask_b32_e64 v5, v6, v5, s3
    dd 0xbf870091    ; 06148: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010004, 0x00120905    ; 0614c: v_cndmask_b32_e64 v4, v5, v4, s4
    dd 0xd5010003, 0x00160704    ; 06154: v_cndmask_b32_e64 v3, v4, v3, s5
    dd 0xbf870091    ; 0615c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010002, 0x001a0503    ; 06160: v_cndmask_b32_e64 v2, v3, v2, s6
    dd 0xd7600003, 0x02002902    ; 06168: v_readlane_b32 s3, v2, s20
    dd 0xbf870001    ; 06170: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd5010008, 0x0044070b    ; 06174: v_cndmask_b32_e64 v8, v11, s3, s17
    dd 0xbe842007    ; 0617c: s_and_saveexec_b32 s4, s7
    dd 0xbfa50055    ; 06180: s_cbranch_execz 85
    dd 0xd60b0002, 0x04050d37    ; 06184: v_mad_u32_u24 v2, v55, 6, v1
    dd 0x7e060280    ; 0618c: v_mov_b32_e32 v3, 0
    dd 0xa0058026    ; 06190: s_add_f32 s5, s38, 0
    dd 0x8b021a7e    ; 06194: s_and_b32 s2, exec_lo, s26
    dd 0xbf870112    ; 06198: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x30160482    ; 0619c: v_lshlrev_b32_e32 v11, 2, v2
    dd 0x50080408    ; 061a0: v_add_nc_u64_e32 v[4:5], s[8:9], v[2:3]
    dd 0xa0053405    ; 061a4: s_add_f32 s5, s5, s52
    dd 0xbf881f9f    ; 061a8: s_wait_alu depctr_va_vdst(1)
    dd 0xd8341200, 0x0000090b    ; 061ac: ds_store_b32 v11, v9 offset:4608
    dd 0xa0053c05    ; 061b4: s_add_f32 s5, s5, s60
    dd 0x3e080882    ; 061b8: v_lshlrev_b64_e32 v[4:5], 2, v[4:5]
    dd 0xbf87009a    ; 061bc: s_delay_alu instid0(SALU_CYCLE_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xa0054205    ; 061c0: s_add_f32 s5, s5, s66
    dd 0x500c082e    ; 061c4: v_add_nc_u64_e32 v[6:7], s[46:47], v[4:5]
    dd 0x50080830    ; 061c8: v_add_nc_u64_e32 v[4:5], s[48:49], v[4:5]
    dd 0xbf870599    ; 061cc: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_3)
    dd 0xa0054605    ; 061d0: s_add_f32 s5, s5, s70
    dd 0xa0051305    ; 061d4: s_add_f32 s5, s5, s19
    dd 0xbf87059b    ; 061d8: s_delay_alu instid0(SALU_CYCLE_3) | instskip(NEXT) | instid1(SALU_CYCLE_3)
    dd 0xa005ff05, 0x1e3ce508    ; 061dc: s_add_f32 s5, s5, 0x1e3ce508
    dd 0xd6fc7c03, 0x04280a05    ; 061e4: v_div_scale_f32 v3, null, s5, s5, v10
    dd 0xd6fc6a0c, 0x04280b0a    ; 061ec: v_div_scale_f32 v12, vcc_lo, v10, s5, v10
    dd 0xbf8702a2    ; 061f4: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(TRANS32_DEP_1)
    dd 0x7e1a5503    ; 061f8: v_rcp_f32_e32 v13, v3
    dd 0x7e000000    ; 061fc: v_nop
    dd 0xd613000e, 0x23ca1b03    ; 06200: v_fma_f32 v14, -v3, v13, 1.0
    dd 0xbf870091    ; 06208: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x561a1b0e    ; 0620c: v_fmac_f32_e32 v13, v14, v13
    dd 0x101c1b0c    ; 06210: v_mul_f32_e32 v14, v12, v13
    dd 0xbf870091    ; 06214: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd613000f, 0x24321d03    ; 06218: v_fma_f32 v15, -v3, v14, v12
    dd 0x561c1b0f    ; 06220: v_fmac_f32_e32 v14, v15, v13
    dd 0xbf870091    ; 06224: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6130003, 0x24321d03    ; 06228: v_fma_f32 v3, -v3, v14, v12
    dd 0xd6370003, 0x043a1b03    ; 06230: v_div_fmas_f32 v3, v3, v13, v14
    dd 0xbf870091    ; 06238: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6270003, 0x04280b03    ; 0623c: v_div_fixup_f32 v3, v3, s5, v10
    dd 0x1006063d    ; 06244: v_mul_f32_e32 v3, s61, v3
    dd 0xbeea0002    ; 06248: s_mov_b32 vcc_lo, s2
    dd 0xbfa30009    ; 0624c: s_cbranch_vccz 9
    dd 0xbf880f9f    ; 06250: s_wait_alu depctr_va_vdst(0)
    dd 0xee06807c, 0x04880000, 0x00000006    ; 06254: global_store_b32 v[6:7], v9, off scope:SCOPE_DEV
    dd 0xbfc50000    ; 06260: s_wait_xcnt 0x0
    dd 0xee06807c, 0x01880000, 0x00000004    ; 06264: global_store_b32 v[4:5], v3, off scope:SCOPE_DEV
    dd 0xbfa0000e    ; 06270: s_branch 14
    dd 0xbf880f9f    ; 06274: s_wait_alu depctr_va_vdst(0)
    dd 0xee06807c, 0x04800000, 0x00000006    ; 06278: global_store_b32 v[6:7], v9, off
    dd 0xee06807c, 0x01800000, 0x00000004    ; 06284: global_store_b32 v[4:5], v3, off
    dd 0xbfc50000    ; 06290: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 06294: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a0816ff, 0x0000a800    ; 06298: v_add_nc_u32_e32 v4, 0xa800, v11
    dd 0xbf880f9f    ; 062a0: s_wait_alu depctr_va_vdst(0)
    dd 0xd8386000, 0x00030904    ; 062a4: ds_store_2addr_b32 v4, v9, v3 offset1:96
    dd 0xbf88ff83    ; 062ac: s_wait_alu depctr_vm_vsrc(0)
    dd 0x32060483    ; 062b0: v_lshrrev_b32_e32 v3, 3, v2
    dd 0xd5180002, 0x02010302    ; 062b4: v_lshlrev_b32_e64 v2, v2, 1
    dd 0xbf870092    ; 062bc: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x3606068c    ; 062c0: v_and_b32_e32 v3, 12, v3
    dd 0xd6350003, 0x040d1909    ; 062c4: v_mad_u32 v3, v9, 12, v3
    dd 0xbf880f9f    ; 062cc: s_wait_alu depctr_va_vdst(0)
    dd 0xd8280000, 0x00000203    ; 062d0: ds_or_b32 v3, v2
    dd 0x8c7e047e    ; 062d8: s_or_b32 exec_lo, exec_lo, s4
    dd 0x8b040107    ; 062dc: s_and_b32 s4, s7, s1
    dd 0xbe820018    ; 062e0: s_mov_b32 s2, s24
    dd 0xbe812004    ; 062e4: s_and_saveexec_b32 s1, s4
    dd 0xbfa5004c    ; 062e8: s_cbranch_execz 76
    dd 0xd60b0020, 0x04050d38    ; 062ec: v_mad_u32_u24 v32, v56, 6, v1
    dd 0x7e420280    ; 062f4: v_mov_b32_e32 v33, 0
    dd 0xa0028025    ; 062f8: s_add_f32 s2, s37, 0
    dd 0x8b047e1a    ; 062fc: s_and_b32 s4, s26, exec_lo
    dd 0xbf870002    ; 06300: s_delay_alu instid0(VALU_DEP_2)
    dd 0x300c4082    ; 06304: v_lshlrev_b32_e32 v6, 2, v32
    dd 0xbf88ff83    ; 06308: s_wait_alu depctr_vm_vsrc(0)
    dd 0x50044008    ; 0630c: v_add_nc_u64_e32 v[2:3], s[8:9], v[32:33]
    dd 0xa0022902    ; 06310: s_add_f32 s2, s2, s41
    dd 0xbf881f9f    ; 06314: s_wait_alu depctr_va_vdst(1)
    dd 0xd8341200, 0x00001f06    ; 06318: ds_store_b32 v6, v31 offset:4608
    dd 0xa0023702    ; 06320: s_add_f32 s2, s2, s55
    dd 0x3e040482    ; 06324: v_lshlrev_b64_e32 v[2:3], 2, v[2:3]
    dd 0xbf87009a    ; 06328: s_delay_alu instid0(SALU_CYCLE_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xa0023f02    ; 0632c: s_add_f32 s2, s2, s63
    dd 0x5008042e    ; 06330: v_add_nc_u64_e32 v[4:5], s[46:47], v[2:3]
    dd 0x50040430    ; 06334: v_add_nc_u64_e32 v[2:3], s[48:49], v[2:3]
    dd 0xbf870599    ; 06338: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_3)
    dd 0xa0024402    ; 0633c: s_add_f32 s2, s2, s68
    dd 0xa0020302    ; 06340: s_add_f32 s2, s2, s3
    dd 0xbf87059b    ; 06344: s_delay_alu instid0(SALU_CYCLE_3) | instskip(NEXT) | instid1(SALU_CYCLE_3)
    dd 0xa002ff02, 0x1e3ce508    ; 06348: s_add_f32 s2, s2, 0x1e3ce508
    dd 0xd6fc7c07, 0x04200402    ; 06350: v_div_scale_f32 v7, null, s2, s2, v8
    dd 0xd6fc6a09, 0x04200508    ; 06358: v_div_scale_f32 v9, vcc_lo, v8, s2, v8
    dd 0xbf8702a2    ; 06360: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(TRANS32_DEP_1)
    dd 0x7e145507    ; 06364: v_rcp_f32_e32 v10, v7
    dd 0x7e000000    ; 06368: v_nop
    dd 0xd613000b, 0x23ca1507    ; 0636c: v_fma_f32 v11, -v7, v10, 1.0
    dd 0xbf870091    ; 06374: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x5614150b    ; 06378: v_fmac_f32_e32 v10, v11, v10
    dd 0x10161509    ; 0637c: v_mul_f32_e32 v11, v9, v10
    dd 0xbf870091    ; 06380: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd613000c, 0x24261707    ; 06384: v_fma_f32 v12, -v7, v11, v9
    dd 0x5616150c    ; 0638c: v_fmac_f32_e32 v11, v12, v10
    dd 0xbf870091    ; 06390: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6130007, 0x24261707    ; 06394: v_fma_f32 v7, -v7, v11, v9
    dd 0xd6370007, 0x042e1507    ; 0639c: v_div_fmas_f32 v7, v7, v10, v11
    dd 0xbf870091    ; 063a4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6270007, 0x04200507    ; 063a8: v_div_fixup_f32 v7, v7, s2, v8
    dd 0x100e0e3d    ; 063b0: v_mul_f32_e32 v7, s61, v7
    dd 0xbfa1000a    ; 063b4: s_cbranch_scc0 10
    dd 0xbf880f9f    ; 063b8: s_wait_alu depctr_va_vdst(0)
    dd 0xee06807c, 0x0f880000, 0x00000004    ; 063bc: global_store_b32 v[4:5], v31, off scope:SCOPE_DEV
    dd 0xbfc50000    ; 063c8: s_wait_xcnt 0x0
    dd 0xee06807c, 0x03880000, 0x00000002    ; 063cc: global_store_b32 v[2:3], v7, off scope:SCOPE_DEV
    dd 0x8c027e18    ; 063d8: s_or_b32 s2, s24, exec_lo
    dd 0xbfa0000f    ; 063dc: s_branch 15
    dd 0xbf880f9f    ; 063e0: s_wait_alu depctr_va_vdst(0)
    dd 0xee06807c, 0x0f800000, 0x00000004    ; 063e4: global_store_b32 v[4:5], v31, off
    dd 0xee06807c, 0x03800000, 0x00000002    ; 063f0: global_store_b32 v[2:3], v7, off
    dd 0xbfc50000    ; 063fc: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 06400: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a040cff, 0x0000a800    ; 06404: v_add_nc_u32_e32 v2, 0xa800, v6
    dd 0x8c027e18    ; 0640c: s_or_b32 s2, s24, exec_lo
    dd 0xbf880f9f    ; 06410: s_wait_alu depctr_va_vdst(0)
    dd 0xd8386000, 0x00071f02    ; 06414: ds_store_2addr_b32 v2, v31, v7 offset1:96
    dd 0x8c7e017e    ; 0641c: s_or_b32 exec_lo, exec_lo, s1
    dd 0xbf8704a9    ; 06420: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x91017e18    ; 06424: s_and_not1_b32 s1, s24, exec_lo
    dd 0x8b027e02    ; 06428: s_and_b32 s2, s2, exec_lo
    dd 0x8c180201    ; 0642c: s_or_b32 s24, s1, s2
    dd 0x8c7e197e    ; 06430: s_or_b32 exec_lo, exec_lo, s25
    dd 0xbe812018    ; 06434: s_and_saveexec_b32 s1, s24
    dd 0xbfa5000c    ; 06438: s_cbranch_execz 12
    dd 0xbf88ff83    ; 0643c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x32044083    ; 06440: v_lshrrev_b32_e32 v2, 3, v32
    dd 0xd5180003, 0x02010320    ; 06444: v_lshlrev_b32_e64 v3, v32, 1
    dd 0xbf870092    ; 0644c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x360404ff, 0x1ffffffc    ; 06450: v_and_b32_e32 v2, 0x1ffffffc, v2
    dd 0xd6350002, 0x0409191f    ; 06458: v_mad_u32 v2, v31, 12, v2
    dd 0xbf880f9f    ; 06460: s_wait_alu depctr_va_vdst(0)
    dd 0xd8280000, 0x00000302    ; 06464: ds_or_b32 v2, v3
    dd 0x8c7e017e    ; 0646c: s_or_b32 exec_lo, exec_lo, s1
    dd 0xbfc10000    ; 06470: s_wait_storecnt 0x0
    dd 0xbfc80000    ; 06474: s_wait_loadcnt_dscnt 0x0
    dd 0xbe804ec1    ; 06478: s_barrier_signal -1
    dd 0x8502821d    ; 0647c: s_lshr_b32 s2, s29, 2
    dd 0x96041c1d    ; 06480: s_mul_i32 s4, s29, s28
    dd 0xbf94ffff    ; 06484: s_barrier_wait 0xffff
    dd 0xbe81007e    ; 06488: s_mov_b32 s1, exec_lo
    dd 0x7d980002    ; 0648c: v_cmpx_gt_u32_e32 s2, v0
    dd 0xbfa50047    ; 06490: s_cbranch_execz 71
    dd 0xbf88ff83    ; 06494: s_wait_alu depctr_vm_vsrc(0)
    dd 0x161400b0    ; 06498: v_mul_u32_u24_e32 v10, 48, v0
    dd 0xbe850080    ; 0649c: s_mov_b32 s5, 0
    dd 0x863b9f3a    ; 064a0: s_ashr_i32 s59, s58, 31
    dd 0x84868204    ; 064a4: s_lshl_b64 s[6:7], s[4:5], 2
    dd 0xbe830005    ; 064a8: s_mov_b32 s3, s5
    dd 0xa986062a    ; 064ac: s_add_nc_u64 s[6:7], s[42:43], s[6:7]
    dd 0xbf880f9f    ; 064b0: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc0000, 0x0200000a    ; 064b4: ds_load_b128 v[2:5], v10
    dd 0xdbfc0010, 0x0600000a    ; 064bc: ds_load_b128 v[6:9], v10 offset:16
    dd 0xbf88ff83    ; 064c4: s_wait_alu depctr_vm_vsrc(0)
    dd 0xdbfc0020, 0x0a00000a    ; 064c8: ds_load_b128 v[10:13], v10 offset:32
    dd 0xaa82023a    ; 064d0: s_mul_u64 s[2:3], s[58:59], s[2:3]
    dd 0xbf870499    ; 064d4: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x84828202    ; 064d8: s_lshl_b64 s[2:3], s[2:3], 2
    dd 0xa9820206    ; 064dc: s_add_nc_u64 s[2:3], s[6:7], s[2:3]
    dd 0xbfc60002    ; 064e0: s_wait_dscnt 0x2
    dd 0xd71e0005, 0x02010105    ; 064e4: v_bcnt_u32_b32 v5, v5, 0
    dd 0xbfc60001    ; 064ec: s_wait_dscnt 0x1
    dd 0xd71e0008, 0x02010108    ; 064f0: v_bcnt_u32_b32 v8, v8, 0
    dd 0xbfc60000    ; 064f8: s_wait_dscnt 0x0
    dd 0xd71e000b, 0x0201010b    ; 064fc: v_bcnt_u32_b32 v11, v11, 0
    dd 0xd71e0002, 0x02010102    ; 06504: v_bcnt_u32_b32 v2, v2, 0
    dd 0xd71e000c, 0x0201010c    ; 0650c: v_bcnt_u32_b32 v12, v12, 0
    dd 0xd71e0009, 0x02010109    ; 06514: v_bcnt_u32_b32 v9, v9, 0
    dd 0xd71e0006, 0x02010106    ; 0651c: v_bcnt_u32_b32 v6, v6, 0
    dd 0xd71e0003, 0x02010103    ; 06524: v_bcnt_u32_b32 v3, v3, 0
    dd 0xd71e000d, 0x0201010d    ; 0652c: v_bcnt_u32_b32 v13, v13, 0
    dd 0xbf88ff83    ; 06534: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd71e000a, 0x0201010a    ; 06538: v_bcnt_u32_b32 v10, v10, 0
    dd 0xd71e0007, 0x02010107    ; 06540: v_bcnt_u32_b32 v7, v7, 0
    dd 0xd71e0004, 0x02010104    ; 06548: v_bcnt_u32_b32 v4, v4, 0
    dd 0xd655000b, 0x0436170c    ; 06550: v_add3_u32 v11, v12, v11, v13
    dd 0xbf870214    ; 06558: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd6550008, 0x042a1109    ; 0655c: v_add3_u32 v8, v9, v8, v10
    dd 0xd6550005, 0x041e0b06    ; 06564: v_add3_u32 v5, v6, v5, v7
    dd 0xbf870214    ; 0656c: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd6550003, 0x04120503    ; 06570: v_add3_u32 v3, v3, v2, v4
    dd 0xd7380002, 0x02021688    ; 06578: v_lshlrev_b16 v2.l, 8, v11.l
    dd 0xbf870113    ; 06580: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd7384002, 0x02020a88    ; 06584: v_lshlrev_b16 v2.h, 8, v5.l op_sel:[0,0,1]
    dd 0xd7634003, 0x02020508    ; 0658c: v_or_b16 v3.h, v8.l, v2.l op_sel:[0,0,1]
    dd 0xbf870002    ; 06594: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd7631003, 0x02020503    ; 06598: v_or_b16 v3.l, v3.l, v2.h op_sel:[0,1,0]
    dd 0xbf880f9f    ; 065a0: s_wait_alu depctr_va_vdst(0)
    dd 0xee068002, 0x01890000, 0x00000000    ; 065a4: global_store_b32 v0, v3, s[2:3] scale_offset scope:SCOPE_DEV
    dd 0xbfc50000    ; 065b0: s_wait_xcnt 0x0
    dd 0x8c7e017e    ; 065b4: s_or_b32 exec_lo, exec_lo, s1
    dd 0x96411e41    ; 065b8: s_mul_i32 s65, s65, s30
    dd 0xbf870009    ; 065bc: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xd4430001, 0x02020041    ; 065c0: v_cmp_le_i32_e64 s1, s65, v0
    dd 0xbe82007e    ; 065c8: s_mov_b32 s2, exec_lo
    dd 0x7d880041    ; 065cc: v_cmpx_gt_i32_e32 s65, v0
    dd 0xbfa50071    ; 065d0: s_cbranch_execz 113
    dd 0xbf88ff83    ; 065d4: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf448082, 0x00000080, 0x04000002    ; 065d8: v_dual_lshlrev_b32 v2, 2, v0 :: v_dual_mov_b32 v4, 0
    dd 0xbf880f9f    ; 065e4: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d81200, 0x03000002    ; 065e8: ds_load_b32 v3, v2 offset:4608
    dd 0xbe83007e    ; 065f0: s_mov_b32 s3, exec_lo
    dd 0x7d9a6e80    ; 065f4: v_cmpx_ne_u32_e32 0, v55
    dd 0xbfa50041    ; 065f8: s_cbranch_execz 65
    dd 0xca100080, 0x04040080    ; 065fc: v_dual_mov_b32 v4, 0 :: v_dual_mov_b32 v5, 0
    dd 0xbe8600c1    ; 06604: s_mov_b32 s6, -1
    dd 0xbe85007e    ; 06608: s_mov_b32 s5, exec_lo
    dd 0x7d9a6e81    ; 0660c: v_cmpx_ne_u32_e32 1, v55
    dd 0xbfa5001f    ; 06610: s_cbranch_execz 31
    dd 0xbfc60000    ; 06614: s_wait_dscnt 0x0
    dd 0xd72c0006, 0x02011903    ; 06618: v_mul_lo_u32 v6, v3, 12
    dd 0xcf212080, 0x00000086, 0x05403704    ; 06620: v_dual_mov_b32 v4, 0 :: v_dual_bitop2_b32 v5, 6, v55 bitop3:0x40
    dd 0x7e0e0280    ; 0662c: v_mov_b32_e32 v7, 0
    dd 0xbe860080    ; 06630: s_mov_b32 s6, 0
    dd 0xbf870002    ; 06634: s_delay_alu instid0(VALU_DEP_2)
    dd 0x7e100305    ; 06638: v_mov_b32_e32 v8, v5
    dd 0xbf870001    ; 0663c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4a1010c2    ; 06640: v_add_nc_u32_e32 v8, -2, v8
    dd 0xbf881f9f    ; 06644: s_wait_alu depctr_va_vdst(1)
    dd 0xd8dc0100, 0x0a000006    ; 06648: ds_load_2addr_b32 v[10:11], v6 offset1:1
    dd 0xbf88ff83    ; 06650: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a0c0c88    ; 06654: v_add_nc_u32_e32 v6, 8, v6
    dd 0x7c941080    ; 06658: v_cmp_eq_u32_e32 vcc_lo, 0, v8
    dd 0x8c06066a    ; 0665c: s_or_b32 s6, vcc_lo, s6
    dd 0xbfc60000    ; 06660: s_wait_dscnt 0x0
    dd 0xd71e0007, 0x02020f0b    ; 06664: v_bcnt_u32_b32 v7, v11, v7
    dd 0xd71e0004, 0x0202090a    ; 0666c: v_bcnt_u32_b32 v4, v10, v4
    dd 0x917e067e    ; 06674: s_and_not1_b32 exec_lo, exec_lo, s6
    dd 0xbfa6fff0    ; 06678: s_cbranch_execnz 65520
    dd 0x8c7e067e    ; 0667c: s_or_b32 exec_lo, exec_lo, s6
    dd 0xbf870001    ; 06680: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4a080f04    ; 06684: v_add_nc_u32_e32 v4, v4, v7
    dd 0x7c9a0b37    ; 06688: v_cmp_ne_u32_e32 vcc_lo, v55, v5
    dd 0x92067e6a    ; 0668c: s_or_not1_b32 s6, vcc_lo, exec_lo
    dd 0x8c7e057e    ; 06690: s_or_b32 exec_lo, exec_lo, s5
    dd 0xbe852006    ; 06694: s_and_saveexec_b32 s5, s6
    dd 0xbfa50017    ; 06698: s_cbranch_execz 23
    dd 0xcf511137, 0x00050082, 0x05000506    ; 0669c: v_dual_sub_nc_u32 v6, v55, v5 :: v_dual_lshlrev_b32 v5, 2, v5
    dd 0xbe860080    ; 066a8: s_mov_b32 s6, 0
    dd 0xbfc60000    ; 066ac: s_wait_dscnt 0x0
    dd 0xbf870001    ; 066b0: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd6350005, 0x04151903    ; 066b4: v_mad_u32 v5, v3, 12, v5
    dd 0xbf870002    ; 066bc: s_delay_alu instid0(VALU_DEP_2)
    dd 0x4a0c0cc1    ; 066c0: v_add_nc_u32_e32 v6, -1, v6
    dd 0xbf881f9f    ; 066c4: s_wait_alu depctr_va_vdst(1)
    dd 0xd8d80000, 0x07000005    ; 066c8: ds_load_b32 v7, v5
    dd 0xbf88ff83    ; 066d0: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a0a0a84    ; 066d4: v_add_nc_u32_e32 v5, 4, v5
    dd 0x7c940c80    ; 066d8: v_cmp_eq_u32_e32 vcc_lo, 0, v6
    dd 0x8c06066a    ; 066dc: s_or_b32 s6, vcc_lo, s6
    dd 0xbfc60000    ; 066e0: s_wait_dscnt 0x0
    dd 0xd71e0004, 0x02020907    ; 066e4: v_bcnt_u32_b32 v4, v7, v4
    dd 0x917e067e    ; 066ec: s_and_not1_b32 exec_lo, exec_lo, s6
    dd 0xbfa6fff2    ; 066f0: s_cbranch_execnz 65522
    dd 0x8c7e067e    ; 066f4: s_or_b32 exec_lo, exec_lo, s6
    dd 0xbf870009    ; 066f8: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8c7e057e    ; 066fc: s_or_b32 exec_lo, exec_lo, s5
    dd 0xbf8700c9    ; 06700: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_3) | instid1(VALU_DEP_1)
    dd 0x8c7e037e    ; 06704: s_or_b32 exec_lo, exec_lo, s3
    dd 0x300a6e82    ; 06708: v_lshlrev_b32_e32 v5, 2, v55
    dd 0x8b6a1a7e    ; 0670c: s_and_b32 vcc_lo, exec_lo, s26
    dd 0xbfc60000    ; 06710: s_wait_dscnt 0x0
    dd 0xd6350003, 0x04151903    ; 06714: v_mad_u32 v3, v3, 12, v5
    dd 0xbf880f9f    ; 0671c: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d80000, 0x03000003    ; 06720: ds_load_b32 v3, v3
    dd 0xbfc60000    ; 06728: s_wait_dscnt 0x0
    dd 0xd6100001, 0x04050103    ; 0672c: v_bfe_u32 v1, v3, 0, v1
    dd 0xbf870001    ; 06734: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd71e0001, 0x02020901    ; 06738: v_bcnt_u32_b32 v1, v1, v4
    dd 0xbfa30012    ; 06740: s_cbranch_vccz 18
    dd 0xbe850080    ; 06744: s_mov_b32 s5, 0
    dd 0x96061d21    ; 06748: s_mul_i32 s6, s33, s29
    dd 0x84888204    ; 0674c: s_lshl_b64 s[8:9], s[4:5], 2
    dd 0xbe8a001e    ; 06750: s_mov_b32 s10, s30
    dd 0xa988082a    ; 06754: s_add_nc_u64 s[8:9], s[42:43], s[8:9]
    dd 0xbe870005    ; 06758: s_mov_b32 s7, s5
    dd 0xbe8b0005    ; 0675c: s_mov_b32 s11, s5
    dd 0x84868206    ; 06760: s_lshl_b64 s[6:7], s[6:7], 2
    dd 0xaa8a0a38    ; 06764: s_mul_u64 s[10:11], s[56:57], s[10:11]
    dd 0xa9860608    ; 06768: s_add_nc_u64 s[6:7], s[8:9], s[6:7]
    dd 0x8488820a    ; 0676c: s_lshl_b64 s[8:9], s[10:11], 2
    dd 0xbf870009    ; 06770: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xa9860806    ; 06774: s_add_nc_u64 s[6:7], s[6:7], s[8:9]
    dd 0xbf880f9f    ; 06778: s_wait_alu depctr_va_vdst(0)
    dd 0xee068006, 0x00890000, 0x00000000    ; 0677c: global_store_b32 v0, v1, s[6:7] scale_offset scope:SCOPE_DEV
    dd 0xbfa00003    ; 06788: s_branch 3
    dd 0xbf880f9f    ; 0678c: s_wait_alu depctr_va_vdst(0)
    dd 0xd834ab00, 0x00000102    ; 06790: ds_store_b32 v2, v1 offset:43776
    dd 0x8c7e027e    ; 06798: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbfc10000    ; 0679c: s_wait_storecnt 0x0
    dd 0xbe804ec1    ; 067a0: s_barrier_signal -1
    dd 0x8b6a1a7e    ; 067a4: s_and_b32 vcc_lo, exec_lo, s26
    dd 0xbf94ffff    ; 067a8: s_barrier_wait 0xffff
    dd 0xbfa30030    ; 067ac: s_cbranch_vccz 48
    dd 0xbe822000    ; 067b0: s_and_saveexec_b32 s2, s0
    dd 0xbfa50020    ; 067b4: s_cbranch_execz 32
    dd 0xbf88ff83    ; 067b8: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd71f0001, 0x0201007e    ; 067bc: v_mbcnt_lo_u32_b32 v1, exec_lo, 0
    dd 0xbe85007e    ; 067c4: s_mov_b32 s5, exec_lo
    dd 0xbe83007e    ; 067c8: s_mov_b32 s3, exec_lo
    dd 0xbf870001    ; 067cc: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d940280    ; 067d0: v_cmpx_eq_u32_e32 0, v1
    dd 0xbfa50008    ; 067d4: s_cbranch_execz 8
    dd 0x7e040280    ; 067d8: v_mov_b32_e32 v2, 0
    dd 0xbe851805    ; 067dc: s_bcnt1_i32_b32 s5, s5
    dd 0xbf870009    ; 067e0: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x7e060205    ; 067e4: v_mov_b32_e32 v3, s5
    dd 0xbf880f9f    ; 067e8: s_wait_alu depctr_va_vdst(0)
    dd 0xee0d402c, 0x01980002, 0x00000002    ; 067ec: global_atomic_add_u32 v2, v2, v3, s[44:45] th:TH_ATOMIC_RETURN scope:SCOPE_DEV
    dd 0xbfc50000    ; 067f8: s_wait_xcnt 0x0
    dd 0x8c7e037e    ; 067fc: s_or_b32 exec_lo, exec_lo, s3
    dd 0xbfc00000    ; 06800: s_wait_loadcnt 0x0
    dd 0x7e060502    ; 06804: v_readfirstlane_b32 s3, v2
    dd 0xbf88ff83    ; 06808: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e0402ff, 0x00044000    ; 0680c: v_mov_b32_e32 v2, 0x44000
    dd 0x8105c121    ; 06814: s_add_co_i32 s5, s33, -1
    dd 0x4a020203    ; 06818: v_add_nc_u32_e32 v1, s3, v1
    dd 0xbf870001    ; 0681c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7c940205    ; 06820: v_cmp_eq_u32_e32 vcc_lo, s5, v1
    dd 0xd5010001, 0x01a90280    ; 06824: v_cndmask_b32_e64 v1, 0, 1, vcc_lo
    dd 0xbf880f9f    ; 0682c: s_wait_alu depctr_va_vdst(0)
    dd 0xd8340000, 0x00000102    ; 06830: ds_store_b32 v2, v1
    dd 0x8c7e027e    ; 06838: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbfc90000    ; 0683c: s_wait_storecnt_dscnt 0x0
    dd 0xbe804ec1    ; 06840: s_barrier_signal -1
    dd 0xbf88ff83    ; 06844: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e0202ff, 0x00044000    ; 06848: v_mov_b32_e32 v1, 0x44000
    dd 0xbf94ffff    ; 06850: s_barrier_wait 0xffff
    dd 0xbf880f9f    ; 06854: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d80000, 0x01000001    ; 06858: ds_load_b32 v1, v1
    dd 0xbfc60000    ; 06860: s_wait_dscnt 0x0
    dd 0x7c940280    ; 06864: v_cmp_eq_u32_e32 vcc_lo, 0, v1
    dd 0xbfa30059    ; 06868: s_cbranch_vccz 89
    dd 0xbfa009d4    ; 0686c: s_branch 2516
    dd 0xbf08901c    ; 06870: s_cmp_gt_u32 s28, 16
    dd 0x980280c1    ; 06874: s_cselect_b32 s2, -1, 0
    dd 0xbf870499    ; 06878: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8b030200    ; 0687c: s_and_b32 s3, s0, s2
    dd 0xbe822003    ; 06880: s_and_saveexec_b32 s2, s3
    dd 0xbfa5004d    ; 06884: s_cbranch_execz 77
    dd 0xbf88ff83    ; 06888: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd71f0001, 0x0201007e    ; 0688c: v_mbcnt_lo_u32_b32 v1, exec_lo, 0
    dd 0xbe85007e    ; 06894: s_mov_b32 s5, exec_lo
    dd 0xbe83007e    ; 06898: s_mov_b32 s3, exec_lo
    dd 0xbf870001    ; 0689c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d940280    ; 068a0: v_cmpx_eq_u32_e32 0, v1
    dd 0xbfa50008    ; 068a4: s_cbranch_execz 8
    dd 0x7e040280    ; 068a8: v_mov_b32_e32 v2, 0
    dd 0xbe851805    ; 068ac: s_bcnt1_i32_b32 s5, s5
    dd 0xbf870009    ; 068b0: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x7e060205    ; 068b4: v_mov_b32_e32 v3, s5
    dd 0xbf880f9f    ; 068b8: s_wait_alu depctr_va_vdst(0)
    dd 0xee0d402c, 0x01980002, 0x00000002    ; 068bc: global_atomic_add_u32 v2, v2, v3, s[44:45] th:TH_ATOMIC_RETURN scope:SCOPE_DEV
    dd 0xbfc50000    ; 068c8: s_wait_xcnt 0x0
    dd 0x8c7e037e    ; 068cc: s_or_b32 exec_lo, exec_lo, s3
    dd 0xbfc00000    ; 068d0: s_wait_loadcnt 0x0
    dd 0x7e0a0502    ; 068d4: v_readfirstlane_b32 s5, v2
    dd 0x8103c121    ; 068d8: s_add_co_i32 s3, s33, -1
    dd 0x4a020205    ; 068dc: v_add_nc_u32_e32 v1, s5, v1
    dd 0xbe85007e    ; 068e0: s_mov_b32 s5, exec_lo
    dd 0xbf870001    ; 068e4: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a0203    ; 068e8: v_cmpx_ne_u32_e32 s3, v1
    dd 0xbfa50010    ; 068ec: s_cbranch_execz 16
    dd 0x7e020280    ; 068f0: v_mov_b32_e32 v1, 0
    dd 0xbf880f83    ; 068f4: s_wait_alu depctr_va_vdst(0) depctr_vm_vsrc(0)
    dd 0xee05002c, 0x00080002, 0x00000001    ; 068f8: global_load_b32 v2, v1, s[44:45] scope:SCOPE_DEV
    dd 0xbfc00000    ; 06904: s_wait_loadcnt 0x0
    dd 0x7c940421    ; 06908: v_cmp_eq_u32_e32 vcc_lo, s33, v2
    dd 0xbfa40008    ; 0690c: s_cbranch_vccnz 8
    dd 0xbf830000    ; 06910: s_sleep 0
    dd 0xbf880f9f    ; 06914: s_wait_alu depctr_va_vdst(0)
    dd 0xee05002c, 0x00080002, 0x00000001    ; 06918: global_load_b32 v2, v1, s[44:45] scope:SCOPE_DEV
    dd 0xbfc00000    ; 06924: s_wait_loadcnt 0x0
    dd 0x7c9a0421    ; 06928: v_cmp_ne_u32_e32 vcc_lo, s33, v2
    dd 0xbfa4fff8    ; 0692c: s_cbranch_vccnz 65528
    dd 0x8c7e057e    ; 06930: s_or_b32 exec_lo, exec_lo, s5
    dd 0xbf88ff83    ; 06934: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd71f0001, 0x0201007e    ; 06938: v_mbcnt_lo_u32_b32 v1, exec_lo, 0
    dd 0xbe86007e    ; 06940: s_mov_b32 s6, exec_lo
    dd 0xbe85007e    ; 06944: s_mov_b32 s5, exec_lo
    dd 0xbf870001    ; 06948: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d940280    ; 0694c: v_cmpx_eq_u32_e32 0, v1
    dd 0xbfa50008    ; 06950: s_cbranch_execz 8
    dd 0x7e040280    ; 06954: v_mov_b32_e32 v2, 0
    dd 0xbe861806    ; 06958: s_bcnt1_i32_b32 s6, s6
    dd 0xbf870009    ; 0695c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x7e060206    ; 06960: v_mov_b32_e32 v3, s6
    dd 0xbf880f9f    ; 06964: s_wait_alu depctr_va_vdst(0)
    dd 0xee0d402c, 0x01980002, 0x00010402    ; 06968: global_atomic_add_u32 v2, v2, v3, s[44:45] offset:260 th:TH_ATOMIC_RETURN scope:SCOPE_DEV
    dd 0xbfc50000    ; 06974: s_wait_xcnt 0x0
    dd 0x8c7e057e    ; 06978: s_or_b32 exec_lo, exec_lo, s5
    dd 0xbfc00000    ; 0697c: s_wait_loadcnt 0x0
    dd 0x7e0a0502    ; 06980: v_readfirstlane_b32 s5, v2
    dd 0xbf870091    ; 06984: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a020205    ; 06988: v_add_nc_u32_e32 v1, s5, v1
    dd 0x7c940203    ; 0698c: v_cmp_eq_u32_e32 vcc_lo, s3, v1
    dd 0x8b7e6a7e    ; 06990: s_and_b32 exec_lo, exec_lo, vcc_lo
    dd 0xbfa50009    ; 06994: s_cbranch_execz 9
    dd 0x7e020280    ; 06998: v_mov_b32_e32 v1, 0
    dd 0xbf880f9f    ; 0699c: s_wait_alu depctr_va_vdst(0)
    dd 0xee06802c, 0x00880000, 0x00000001    ; 069a0: global_store_b32 v1, v1, s[44:45] scope:SCOPE_DEV
    dd 0xbfc50000    ; 069ac: s_wait_xcnt 0x0
    dd 0xee06802c, 0x00880000, 0x00010401    ; 069b0: global_store_b32 v1, v1, s[44:45] offset:260 scope:SCOPE_DEV
    dd 0xbfc50000    ; 069bc: s_wait_xcnt 0x0
    dd 0x8c7e027e    ; 069c0: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbfc90000    ; 069c4: s_wait_storecnt_dscnt 0x0
    dd 0xbe804ec1    ; 069c8: s_barrier_signal -1
    dd 0xbf94ffff    ; 069cc: s_barrier_wait 0xffff
    dd 0xee0ac07c, 0x00040000, 0x00000000    ; 069d0: global_inv scope:SCOPE_SE
    dd 0xbfc00000    ; 069dc: s_wait_loadcnt 0x0
    dd 0x850c841d    ; 069e0: s_lshr_b32 s12, s29, 4
    dd 0x81028721    ; 069e4: s_add_co_i32 s2, s33, 7
    dd 0xbe850080    ; 069e8: s_mov_b32 s5, 0
    dd 0x960d210c    ; 069ec: s_mul_i32 s13, s12, s33
    dd 0x8b0eff02, 0x000001f8    ; 069f0: s_and_b32 s14, s2, 0x1f8
    dd 0x84888204    ; 069f8: s_lshl_b64 s[8:9], s[4:5], 2
    dd 0x960e0c0e    ; 069fc: s_mul_i32 s14, s14, s12
    dd 0xa98a082a    ; 06a00: s_add_nc_u64 s[10:11], s[42:43], s[8:9]
    dd 0xbf08ff0e, 0x00000100    ; 06a04: s_cmp_gt_u32 s14, 0x100
    dd 0xbfa1021a    ; 06a0c: s_cbranch_scc0 538
    dd 0xbf08ff0e, 0x00000200    ; 06a10: s_cmp_gt_u32 s14, 0x200
    dd 0xbfa10219    ; 06a18: s_cbranch_scc0 537
    dd 0xbe8200c1    ; 06a1c: s_mov_b32 s2, -1
    dd 0xbf08ff0e, 0x00000300    ; 06a20: s_cmp_gt_u32 s14, 0x300
    dd 0xbfa10099    ; 06a28: s_cbranch_scc0 153
    dd 0xbe8f007e    ; 06a2c: s_mov_b32 s15, exec_lo
    dd 0x7d98000e    ; 06a30: v_cmpx_gt_u32_e32 s14, v0
    dd 0xbfa50094    ; 06a34: s_cbranch_execz 148
    dd 0xbe82650c    ; 06a38: s_cvt_f32_u32 s2, s12
    dd 0x81900c80    ; 06a3c: s_sub_co_i32 s16, 0, s12
    dd 0x8403850c    ; 06a40: s_lshl_b32 s3, s12, 5
    dd 0xbf8702d9    ; 06a44: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_4) | instid1(TRANS32_DEP_1)
    dd 0xd6840002, 0x02010002    ; 06a48: v_s_rcp_f32 s2, s2
    dd 0x819103ff, 0x00000300    ; 06a50: s_sub_co_i32 s17, 0x300, s3
    dd 0xbf88ff83    ; 06a58: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf451085, 0x00000082, 0x06000001    ; 06a5c: v_dual_lshlrev_b32 v1, 5, v0 :: v_dual_lshlrev_b32 v6, 2, v0
    dd 0xcf208080, 0x00000100, 0x07000003    ; 06a68: v_dual_mov_b32 v3, 0 :: v_dual_mov_b32 v7, v0
    dd 0xa202ff02, 0x4f7ffffe    ; 06a74: s_mul_f32 s2, s2, 0x4f7ffffe
    dd 0xbf87059b    ; 06a7c: s_delay_alu instid0(SALU_CYCLE_3) | instskip(NEXT) | instid1(SALU_CYCLE_3)
    dd 0xbe826702    ; 06a80: s_cvt_u32_f32 s2, s2
    dd 0x96030210    ; 06a84: s_mul_i32 s3, s16, s2
    dd 0xbf870499    ; 06a88: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x96830302    ; 06a8c: s_mul_hi_u32 s3, s2, s3
    dd 0x81040302    ; 06a90: s_add_co_i32 s4, s2, s3
    dd 0xbf870009    ; 06a94: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xd6fa0004, 0x02000900    ; 06a98: v_mad_nc_u64_u32 v[4:5], v0, s4, 0
    dd 0x84868804    ; 06aa0: s_lshl_b64 s[6:7], s[4:5], 8
    dd 0xbf88ff83    ; 06aa4: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf8701c1    ; 06aa8: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_3)
    dd 0xd635000c, 0x041e0a10    ; 06aac: v_mad_u32 v12, s16, v5, v7
    dd 0x7e046f05    ; 06ab4: v_not_b32_e32 v2, v5
    dd 0x7c980e0d    ; 06ab8: v_cmp_gt_u32_e32 vcc_lo, s13, v7
    dd 0x4a140a81    ; 06abc: v_add_nc_u32_e32 v10, 1, v5
    dd 0xd635000d, 0x041e040c    ; 06ac0: v_mad_u32 v13, s12, v2, v7
    dd 0xca600c80, 0x02060eff, 0x00000100    ; 06ac8: v_dual_cndmask_b32 v2, 0, v6 :: v_dual_add_nc_u32 v7, 0x100, v7
    dd 0x4a0c0cff, 0x00000400    ; 06ad4: v_add_nc_u32_e32 v6, 0x400, v6
    dd 0xd44b0002, 0x0202180c    ; 06adc: v_cmp_le_u32_e64 s2, s12, v12
    dd 0xbf870213    ; 06ae4: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd6520008, 0x00290502    ; 06ae8: v_lshl_add_u64 v[8:9], v[2:3], 2, s[10:11]
    dd 0xd44b0003, 0x02020e0e    ; 06af0: v_cmp_le_u32_e64 s3, s14, v7
    dd 0xbf870003    ; 06af8: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd5010002, 0x000a1505    ; 06afc: v_cndmask_b32_e64 v2, v5, v10, s2
    dd 0x50080806    ; 06b04: v_add_nc_u64_e32 v[4:5], s[6:7], v[4:5]
    dd 0xbf880f9f    ; 06b08: s_wait_alu depctr_va_vdst(0)
    dd 0xee05c07c, 0x00000008, 0x00000008    ; 06b0c: global_load_b128 v[8:11], v[8:9], off
    dd 0xd501000c, 0x000a1b0c    ; 06b18: v_cndmask_b32_e64 v12, v12, v13, s2
    dd 0x8c050503    ; 06b20: s_or_b32 s5, s3, s5
    dd 0x4a1a0481    ; 06b24: v_add_nc_u32_e32 v13, 1, v2
    dd 0xbf870092    ; 06b28: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd44b0002, 0x0202180c    ; 06b2c: v_cmp_le_u32_e64 s2, s12, v12
    dd 0xd5010002, 0x000a1b02    ; 06b34: v_cndmask_b32_e64 v2, v2, v13, s2
    dd 0xbf870151    ; 06b3c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_4) | instid1(VALU_DEP_2)
    dd 0xd6350002, 0x04060411    ; 06b40: v_mad_u32 v2, s17, v2, v1
    dd 0xbfc00000    ; 06b48: s_wait_loadcnt 0x0
    dd 0xbf88ff83    ; 06b4c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xca601080, 0x080002ff, 0x00002000    ; 06b50: v_dual_cndmask_b32 v8, 0, v8 :: v_dual_add_nc_u32 v1, 0x2000, v1
    dd 0xca521280, 0x090a1480    ; 06b5c: v_dual_cndmask_b32 v9, 0, v9 :: v_dual_cndmask_b32 v10, 0, v10
    dd 0xca6a1680, 0x0b0c1088    ; 06b64: v_dual_cndmask_b32 v11, 0, v11 :: v_dual_lshrrev_b32 v12, 8, v8
    dd 0xcf455088, 0x00080090, 0x0f00080d    ; 06b6c: v_dual_lshlrev_b32 v13, 8, v8 :: v_dual_lshrrev_b32 v15, 16, v8
    dd 0xbe8200ff, 0x000000ff    ; 06b78: s_mov_b32 s2, 0xff
    dd 0xbf870483    ; 06b80: s_delay_alu instid0(VALU_DEP_3) | instid1(SALU_CYCLE_1)
    dd 0xcf552088, 0x00090002, 0x0840080e    ; 06b84: v_dual_lshrrev_b32 v14, 8, v9 :: v_dual_bitop2_b32 v8, s2, v8 bitop3:0x40
    dd 0xcf455088, 0x00090090, 0x11000910    ; 06b90: v_dual_lshlrev_b32 v16, 8, v9 :: v_dual_lshrrev_b32 v17, 16, v9
    dd 0xbe8200ff, 0x000000ff    ; 06b9c: s_mov_b32 s2, 0xff
    dd 0xbf8704b9    ; 06ba4: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf552088, 0x000a0002, 0x09400912    ; 06ba8: v_dual_lshrrev_b32 v18, 8, v10 :: v_dual_bitop2_b32 v9, s2, v9 bitop3:0x40
    dd 0xcf455088, 0x000a0090, 0x14000a13    ; 06bb4: v_dual_lshlrev_b32 v19, 8, v10 :: v_dual_lshrrev_b32 v20, 16, v10
    dd 0xbe8200ff, 0x000000ff    ; 06bc0: s_mov_b32 s2, 0xff
    dd 0xcf552088, 0x000b0002, 0x15400a16    ; 06bc8: v_dual_lshrrev_b32 v22, 8, v11 :: v_dual_bitop2_b32 v21, s2, v10 bitop3:0x40
    dd 0xcf455088, 0x000b0090, 0x18000b17    ; 06bd4: v_dual_lshlrev_b32 v23, 8, v11 :: v_dual_lshrrev_b32 v24, 16, v11
    dd 0x361616ff, 0x000000ff    ; 06be0: v_and_b32_e32 v11, 0xff, v11
    dd 0x363218ff, 0x00ff0000    ; 06be8: v_and_b32_e32 v25, 0xff0000, v12
    dd 0xd6570008, 0x0421ff0d, 0x00ff0000    ; 06bf0: v_and_or_b32 v8, v13, 0xff0000, v8
    dd 0x361a1cff, 0x00ff0000    ; 06bfc: v_and_b32_e32 v13, 0xff0000, v14
    dd 0xd657000a, 0x0425ff10, 0x00ff0000    ; 06c04: v_and_or_b32 v10, v16, 0xff0000, v9
    dd 0x362024ff, 0x00ff0000    ; 06c10: v_and_b32_e32 v16, 0xff0000, v18
    dd 0xd657000c, 0x0455ff13, 0x00ff0000    ; 06c18: v_and_or_b32 v12, v19, 0xff0000, v21
    dd 0x36242cff, 0x00ff0000    ; 06c24: v_and_b32_e32 v18, 0xff0000, v22
    dd 0xd657000e, 0x042dff17, 0x00ff0000    ; 06c2c: v_and_or_b32 v14, v23, 0xff0000, v11
    dd 0xd6570009, 0x0465ff0f, 0x000000ff    ; 06c38: v_and_or_b32 v9, v15, 0xff, v25
    dd 0xd657000b, 0x0435ff11, 0x000000ff    ; 06c44: v_and_or_b32 v11, v17, 0xff, v13
    dd 0xd657000d, 0x0441ff14, 0x000000ff    ; 06c50: v_and_or_b32 v13, v20, 0xff, v16
    dd 0xd657000f, 0x0449ff18, 0x000000ff    ; 06c5c: v_and_or_b32 v15, v24, 0xff, v18
    dd 0xbf882f9f    ; 06c68: s_wait_alu depctr_va_vdst(2)
    dd 0xdb7c0000, 0x00000802    ; 06c6c: ds_store_b128 v2, v[8:11]
    dd 0xbf880f9f    ; 06c74: s_wait_alu depctr_va_vdst(0)
    dd 0xdb7c0010, 0x00000c02    ; 06c78: ds_store_b128 v2, v[12:15] offset:16
    dd 0x917e057e    ; 06c80: s_and_not1_b32 exec_lo, exec_lo, s5
    dd 0xbfa6ff87    ; 06c84: s_cbranch_execnz 65415
    dd 0x8c7e0f7e    ; 06c88: s_or_b32 exec_lo, exec_lo, s15
    dd 0xbe820080    ; 06c8c: s_mov_b32 s2, 0
    dd 0xbe860080    ; 06c90: s_mov_b32 s6, 0
    dd 0x8b027e02    ; 06c94: s_and_b32 s2, s2, exec_lo
    dd 0xbfa1017b    ; 06c98: s_cbranch_scc0 379
    dd 0xbf88ff83    ; 06c9c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x380200ff, 0x00000100    ; 06ca0: v_or_b32_e32 v1, 0x100, v0
    dd 0x380e00ff, 0x00000200    ; 06ca8: v_or_b32_e32 v7, 0x200, v0
    dd 0xd44c0002, 0x0202000d    ; 06cb0: v_cmp_gt_u32_e64 s2, s13, v0
    dd 0x30040082    ; 06cb8: v_lshlrev_b32_e32 v2, 2, v0
    dd 0xbe850080    ; 06cbc: s_mov_b32 s5, 0
    dd 0xd44c0003, 0x0202020e    ; 06cc0: v_cmp_gt_u32_e64 s3, s14, v1
    dd 0x7c980e0d    ; 06cc8: v_cmp_gt_u32_e32 vcc_lo, s13, v7
    dd 0xbf8700b3    ; 06ccc: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(VALU_DEP_1)
    dd 0xcf449082, 0x00070080, 0x02020203    ; 06cd0: v_dual_lshlrev_b32 v3, 2, v7 :: v_dual_cndmask_b32 v2, 0, v2, s2
    dd 0xbe84650c    ; 06cdc: s_cvt_f32_u32 s4, s12
    dd 0x81870c80    ; 06ce0: s_sub_co_i32 s7, 0, s12
    dd 0x02060680    ; 06ce4: v_cndmask_b32_e32 v3, 0, v3, vcc_lo
    dd 0xbf870099    ; 06ce8: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6840004, 0x02010004    ; 06cec: v_s_rcp_f32 s4, s4
    dd 0xcf451082, 0x00020082, 0x03000302    ; 06cf4: v_dual_lshlrev_b32 v2, 2, v2 :: v_dual_lshlrev_b32 v3, 2, v3
    dd 0xbf880f9f    ; 06d00: s_wait_alu depctr_va_vdst(0)
    dd 0xee05c00a, 0x00000008, 0x00000002    ; 06d04: global_load_b128 v[8:11], v2, s[10:11]
    dd 0xa204ff04, 0x4f7ffffe    ; 06d10: s_mul_f32 s4, s4, 0x4f7ffffe
    dd 0xbf88ff83    ; 06d18: s_wait_alu depctr_vm_vsrc(0)
    dd 0xee05c00a, 0x00000002, 0x00000003    ; 06d1c: global_load_b128 v[2:5], v3, s[10:11]
    dd 0xbe846704    ; 06d28: s_cvt_u32_f32 s4, s4
    dd 0xbf87049b    ; 06d2c: s_delay_alu instid0(SALU_CYCLE_3) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x96070407    ; 06d30: s_mul_i32 s7, s7, s4
    dd 0x96870704    ; 06d34: s_mul_hi_u32 s7, s4, s7
    dd 0xbf870499    ; 06d38: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x81070704    ; 06d3c: s_add_co_i32 s7, s4, s7
    dd 0xd72d0006, 0x02000f00    ; 06d40: v_mul_hi_u32 v6, v0, s7
    dd 0xbf870091    ; 06d48: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd72c000c, 0x02001906    ; 06d4c: v_mul_lo_u32 v12, v6, s12
    dd 0xcf414081, 0x00060100, 0x0c000c0d    ; 06d54: v_dual_add_nc_u32 v13, 1, v6 :: v_dual_sub_nc_u32 v12, v0, v12
    dd 0xbf8700a1    ; 06d60: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd44b0004, 0x0202180c    ; 06d64: v_cmp_le_u32_e64 s4, s12, v12
    dd 0x4e1c180c    ; 06d6c: v_subrev_nc_u32_e32 v14, s12, v12
    dd 0xcf249106, 0x040d010c, 0x0c040e06    ; 06d70: v_dual_cndmask_b32 v6, v6, v13, s4 :: v_dual_cndmask_b32 v12, v12, v14, s4
    dd 0xbf870111    ; 06d7c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x4a1a0c81    ; 06d80: v_add_nc_u32_e32 v13, 1, v6
    dd 0xd44b0004, 0x0202180c    ; 06d84: v_cmp_le_u32_e64 s4, s12, v12
    dd 0xbf870091    ; 06d8c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010006, 0x00121b06    ; 06d90: v_cndmask_b32_e64 v6, v6, v13, s4
    dd 0xd72c000c, 0x02001906    ; 06d98: v_mul_lo_u32 v12, v6, s12
    dd 0xbf870091    ; 06da0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4c181900    ; 06da4: v_sub_nc_u32_e32 v12, v0, v12
    dd 0x30181885    ; 06da8: v_lshlrev_b32_e32 v12, 5, v12
    dd 0xbf870141    ; 06dac: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_2)
    dd 0xd60b0006, 0x0431ff06, 0x00000300    ; 06db0: v_mad_u32_u24 v6, v6, 0x300, v12
    dd 0xbfc00001    ; 06dbc: s_wait_loadcnt 0x1
    dd 0xcf249080, 0x02080080, 0x09020908    ; 06dc0: v_dual_cndmask_b32 v8, 0, v8, s2 :: v_dual_cndmask_b32 v9, 0, v9, s2
    dd 0xcf249080, 0x020a0080, 0x0b020b0a    ; 06dcc: v_dual_cndmask_b32 v10, 0, v10, s2 :: v_dual_cndmask_b32 v11, 0, v11, s2
    dd 0xcf551088, 0x00080088, 0x0d00080c    ; 06dd8: v_dual_lshrrev_b32 v12, 8, v8 :: v_dual_lshlrev_b32 v13, 8, v8
    dd 0xbe8200ff, 0x000000ff    ; 06de4: s_mov_b32 s2, 0xff
    dd 0xbf8704b9    ; 06dec: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf552090, 0x00080002, 0x0840080f    ; 06df0: v_dual_lshrrev_b32 v15, 16, v8 :: v_dual_bitop2_b32 v8, s2, v8 bitop3:0x40
    dd 0xcf551088, 0x00090088, 0x1000090e    ; 06dfc: v_dual_lshrrev_b32 v14, 8, v9 :: v_dual_lshlrev_b32 v16, 8, v9
    dd 0xbe8200ff, 0x000000ff    ; 06e08: s_mov_b32 s2, 0xff
    dd 0xcf552090, 0x00090002, 0x09400911    ; 06e10: v_dual_lshrrev_b32 v17, 16, v9 :: v_dual_bitop2_b32 v9, s2, v9 bitop3:0x40
    dd 0xcf551088, 0x000a0088, 0x13000a12    ; 06e1c: v_dual_lshrrev_b32 v18, 8, v10 :: v_dual_lshlrev_b32 v19, 8, v10
    dd 0xbe8200ff, 0x000000ff    ; 06e28: s_mov_b32 s2, 0xff
    dd 0xbf8704b9    ; 06e30: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf552090, 0x000a0002, 0x15400a14    ; 06e34: v_dual_lshrrev_b32 v20, 16, v10 :: v_dual_bitop2_b32 v21, s2, v10 bitop3:0x40
    dd 0xcf551088, 0x000b0088, 0x17000b16    ; 06e40: v_dual_lshrrev_b32 v22, 8, v11 :: v_dual_lshlrev_b32 v23, 8, v11
    dd 0xbe8200ff, 0x000000ff    ; 06e4c: s_mov_b32 s2, 0xff
    dd 0xcf552090, 0x000b0002, 0x0b400b18    ; 06e54: v_dual_lshrrev_b32 v24, 16, v11 :: v_dual_bitop2_b32 v11, s2, v11 bitop3:0x40
    dd 0x363218ff, 0x00ff0000    ; 06e60: v_and_b32_e32 v25, 0xff0000, v12
    dd 0xd6570008, 0x0421ff0d, 0x00ff0000    ; 06e68: v_and_or_b32 v8, v13, 0xff0000, v8
    dd 0x361a1cff, 0x00ff0000    ; 06e74: v_and_b32_e32 v13, 0xff0000, v14
    dd 0xd657000a, 0x0425ff10, 0x00ff0000    ; 06e7c: v_and_or_b32 v10, v16, 0xff0000, v9
    dd 0x362024ff, 0x00ff0000    ; 06e88: v_and_b32_e32 v16, 0xff0000, v18
    dd 0xd657000c, 0x0455ff13, 0x00ff0000    ; 06e90: v_and_or_b32 v12, v19, 0xff0000, v21
    dd 0x36242cff, 0x00ff0000    ; 06e9c: v_and_b32_e32 v18, 0xff0000, v22
    dd 0xd657000e, 0x042dff17, 0x00ff0000    ; 06ea4: v_and_or_b32 v14, v23, 0xff0000, v11
    dd 0xd6570009, 0x0465ff0f, 0x000000ff    ; 06eb0: v_and_or_b32 v9, v15, 0xff, v25
    dd 0xd657000b, 0x0435ff11, 0x000000ff    ; 06ebc: v_and_or_b32 v11, v17, 0xff, v13
    dd 0xd657000d, 0x0441ff14, 0x000000ff    ; 06ec8: v_and_or_b32 v13, v20, 0xff, v16
    dd 0xd657000f, 0x0449ff18, 0x000000ff    ; 06ed4: v_and_or_b32 v15, v24, 0xff, v18
    dd 0xbf882f9f    ; 06ee0: s_wait_alu depctr_va_vdst(2)
    dd 0xdb7c0000, 0x00000806    ; 06ee4: ds_store_b128 v6, v[8:11]
    dd 0xbf880f9f    ; 06eec: s_wait_alu depctr_va_vdst(0)
    dd 0xdb7c0010, 0x00000c06    ; 06ef0: ds_store_b128 v6, v[12:15] offset:16
    dd 0xbfc50000    ; 06ef8: s_wait_xcnt 0x0
    dd 0xbe842003    ; 06efc: s_and_saveexec_b32 s4, s3
    dd 0xbfa5007b    ; 06f00: s_cbranch_execz 123
    dd 0xbf88ff83    ; 06f04: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd72d0006, 0x02000f01    ; 06f08: v_mul_hi_u32 v6, v1, s7
    dd 0xd44c0002, 0x0202020d    ; 06f10: v_cmp_gt_u32_e64 s2, s13, v1
    dd 0x30100282    ; 06f18: v_lshlrev_b32_e32 v8, 2, v1
    dd 0xbf870211    ; 06f1c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd5010008, 0x000a1080    ; 06f20: v_cndmask_b32_e64 v8, 0, v8, s2
    dd 0xd72c0009, 0x02001906    ; 06f28: v_mul_lo_u32 v9, v6, s12
    dd 0xbf870112    ; 06f30: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcf411081, 0x00060082, 0x0800080c    ; 06f34: v_dual_add_nc_u32 v12, 1, v6 :: v_dual_lshlrev_b32 v8, 2, v8
    dd 0x4c1a1301    ; 06f40: v_sub_nc_u32_e32 v13, v1, v9
    dd 0xbf880f9f    ; 06f44: s_wait_alu depctr_va_vdst(0)
    dd 0xee05c00a, 0x00000008, 0x00000008    ; 06f48: global_load_b128 v[8:11], v8, s[10:11]
    dd 0xd44b0003, 0x02021a0c    ; 06f54: v_cmp_le_u32_e64 s3, s12, v13
    dd 0x4e1c1a0c    ; 06f5c: v_subrev_nc_u32_e32 v14, s12, v13
    dd 0xbf870091    ; 06f60: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf249106, 0x030c010d, 0x0c030e06    ; 06f64: v_dual_cndmask_b32 v6, v6, v12, s3 :: v_dual_cndmask_b32 v12, v13, v14, s3
    dd 0x4a1a0c81    ; 06f70: v_add_nc_u32_e32 v13, 1, v6
    dd 0xbf870092    ; 06f74: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd44b0003, 0x0202180c    ; 06f78: v_cmp_le_u32_e64 s3, s12, v12
    dd 0xd5010006, 0x000e1b06    ; 06f80: v_cndmask_b32_e64 v6, v6, v13, s3
    dd 0xbf870091    ; 06f88: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd72c000c, 0x02001906    ; 06f8c: v_mul_lo_u32 v12, v6, s12
    dd 0x4c021901    ; 06f94: v_sub_nc_u32_e32 v1, v1, v12
    dd 0xbf870091    ; 06f98: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x30020285    ; 06f9c: v_lshlrev_b32_e32 v1, 5, v1
    dd 0xd60b0001, 0x0405ff06, 0x00000300    ; 06fa0: v_mad_u32_u24 v1, v6, 0x300, v1
    dd 0xbfc00000    ; 06fac: s_wait_loadcnt 0x0
    dd 0xbf88ff83    ; 06fb0: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf249080, 0x02080080, 0x08020906    ; 06fb4: v_dual_cndmask_b32 v6, 0, v8, s2 :: v_dual_cndmask_b32 v8, 0, v9, s2
    dd 0xcf249080, 0x020a0080, 0x0a020b09    ; 06fc0: v_dual_cndmask_b32 v9, 0, v10, s2 :: v_dual_cndmask_b32 v10, 0, v11, s2
    dd 0xbf8704a2    ; 06fcc: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf551088, 0x00060088, 0x0c00060b    ; 06fd0: v_dual_lshrrev_b32 v11, 8, v6 :: v_dual_lshlrev_b32 v12, 8, v6
    dd 0xbe8200ff, 0x000000ff    ; 06fdc: s_mov_b32 s2, 0xff
    dd 0xcf552090, 0x00060002, 0x0640060d    ; 06fe4: v_dual_lshrrev_b32 v13, 16, v6 :: v_dual_bitop2_b32 v6, s2, v6 bitop3:0x40
    dd 0xcf551088, 0x00080088, 0x0f00080e    ; 06ff0: v_dual_lshrrev_b32 v14, 8, v8 :: v_dual_lshlrev_b32 v15, 8, v8
    dd 0xbe8200ff, 0x000000ff    ; 06ffc: s_mov_b32 s2, 0xff
    dd 0xbf8704b9    ; 07004: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf552090, 0x00080002, 0x11400810    ; 07008: v_dual_lshrrev_b32 v16, 16, v8 :: v_dual_bitop2_b32 v17, s2, v8 bitop3:0x40
    dd 0xcf551088, 0x00090088, 0x13000912    ; 07014: v_dual_lshrrev_b32 v18, 8, v9 :: v_dual_lshlrev_b32 v19, 8, v9
    dd 0xbe8200ff, 0x000000ff    ; 07020: s_mov_b32 s2, 0xff
    dd 0xcf552090, 0x00090002, 0x09400914    ; 07028: v_dual_lshrrev_b32 v20, 16, v9 :: v_dual_bitop2_b32 v9, s2, v9 bitop3:0x40
    dd 0xcf551088, 0x000a0088, 0x16000a15    ; 07034: v_dual_lshrrev_b32 v21, 8, v10 :: v_dual_lshlrev_b32 v22, 8, v10
    dd 0xbe8200ff, 0x000000ff    ; 07040: s_mov_b32 s2, 0xff
    dd 0xbf870009    ; 07048: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf552090, 0x000a0002, 0x18400a17    ; 0704c: v_dual_lshrrev_b32 v23, 16, v10 :: v_dual_bitop2_b32 v24, s2, v10 bitop3:0x40
    dd 0x361616ff, 0x00ff0000    ; 07058: v_and_b32_e32 v11, 0xff0000, v11
    dd 0xd6570008, 0x0419ff0c, 0x00ff0000    ; 07060: v_and_or_b32 v8, v12, 0xff0000, v6
    dd 0x360c1cff, 0x00ff0000    ; 0706c: v_and_b32_e32 v6, 0xff0000, v14
    dd 0xd657000a, 0x0445ff0f, 0x00ff0000    ; 07074: v_and_or_b32 v10, v15, 0xff0000, v17
    dd 0x361e24ff, 0x00ff0000    ; 07080: v_and_b32_e32 v15, 0xff0000, v18
    dd 0xd657000c, 0x0425ff13, 0x00ff0000    ; 07088: v_and_or_b32 v12, v19, 0xff0000, v9
    dd 0x36222aff, 0x00ff0000    ; 07094: v_and_b32_e32 v17, 0xff0000, v21
    dd 0xd657000e, 0x0461ff16, 0x00ff0000    ; 0709c: v_and_or_b32 v14, v22, 0xff0000, v24
    dd 0xd6570009, 0x042dff0d, 0x000000ff    ; 070a8: v_and_or_b32 v9, v13, 0xff, v11
    dd 0xd657000b, 0x0419ff10, 0x000000ff    ; 070b4: v_and_or_b32 v11, v16, 0xff, v6
    dd 0xd657000d, 0x043dff14, 0x000000ff    ; 070c0: v_and_or_b32 v13, v20, 0xff, v15
    dd 0xd657000f, 0x0445ff17, 0x000000ff    ; 070cc: v_and_or_b32 v15, v23, 0xff, v17
    dd 0xbf882f9f    ; 070d8: s_wait_alu depctr_va_vdst(2)
    dd 0xdb7c0000, 0x00000801    ; 070dc: ds_store_b128 v1, v[8:11]
    dd 0xbf880f9f    ; 070e4: s_wait_alu depctr_va_vdst(0)
    dd 0xdb7c0010, 0x00000c01    ; 070e8: ds_store_b128 v1, v[12:15] offset:16
    dd 0x8c7e047e    ; 070f0: s_or_b32 exec_lo, exec_lo, s4
    dd 0xd44c0002, 0x02020e0e    ; 070f4: v_cmp_gt_u32_e64 s2, s14, v7
    dd 0xbe832002    ; 070fc: s_and_saveexec_b32 s3, s2
    dd 0xbf870009    ; 07100: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8d02037e    ; 07104: s_xor_b32 s2, exec_lo, s3
    dd 0xbfa50059    ; 07108: s_cbranch_execz 89
    dd 0xbe85007e    ; 0710c: s_mov_b32 s5, exec_lo
    dd 0xbf88ff83    ; 07110: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd72d0006, 0x02000f07    ; 07114: v_mul_hi_u32 v6, v7, s7
    dd 0xbfc00000    ; 0711c: s_wait_loadcnt 0x0
    dd 0xca520480, 0x02020680    ; 07120: v_dual_cndmask_b32 v2, 0, v2 :: v_dual_cndmask_b32 v3, 0, v3
    dd 0xca520880, 0x04000a80    ; 07128: v_dual_cndmask_b32 v4, 0, v4 :: v_dual_cndmask_b32 v1, 0, v5
    dd 0xbf870212    ; 07130: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xcf551088, 0x00020088, 0x08000205    ; 07134: v_dual_lshrrev_b32 v5, 8, v2 :: v_dual_lshlrev_b32 v8, 8, v2
    dd 0xd72c0009, 0x02001906    ; 07140: v_mul_lo_u32 v9, v6, s12
    dd 0xbe8300ff, 0x000000ff    ; 07148: s_mov_b32 s3, 0xff
    dd 0xbf8704b9    ; 07150: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf552090, 0x00020003, 0x0240020a    ; 07154: v_dual_lshrrev_b32 v10, 16, v2 :: v_dual_bitop2_b32 v2, s3, v2 bitop3:0x40
    dd 0xcf551088, 0x00030088, 0x0c00030b    ; 07160: v_dual_lshrrev_b32 v11, 8, v3 :: v_dual_lshlrev_b32 v12, 8, v3
    dd 0xbe8300ff, 0x000000ff    ; 0716c: s_mov_b32 s3, 0xff
    dd 0xcf552090, 0x00030003, 0x0340030d    ; 07174: v_dual_lshrrev_b32 v13, 16, v3 :: v_dual_bitop2_b32 v3, s3, v3 bitop3:0x40
    dd 0xcf551088, 0x00040088, 0x0f00040e    ; 07180: v_dual_lshrrev_b32 v14, 8, v4 :: v_dual_lshlrev_b32 v15, 8, v4
    dd 0xbe8300ff, 0x000000ff    ; 0718c: s_mov_b32 s3, 0xff
    dd 0xbf8704a9    ; 07194: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf552090, 0x00040003, 0x11400410    ; 07198: v_dual_lshrrev_b32 v16, 16, v4 :: v_dual_bitop2_b32 v17, s3, v4 bitop3:0x40
    dd 0xbe8300ff, 0x00ff0000    ; 071a4: s_mov_b32 s3, 0xff0000
    dd 0xcf412081, 0x00060003, 0x05400512    ; 071ac: v_dual_add_nc_u32 v18, 1, v6 :: v_dual_bitop2_b32 v5, s3, v5 bitop3:0x40
    dd 0xd6570002, 0x0409ff08, 0x00ff0000    ; 071b8: v_and_or_b32 v2, v8, 0xff0000, v2
    dd 0x361616ff, 0x00ff0000    ; 071c4: v_and_b32_e32 v11, 0xff0000, v11
    dd 0xd6570004, 0x040dff0c, 0x00ff0000    ; 071cc: v_and_or_b32 v4, v12, 0xff0000, v3
    dd 0x36181cff, 0x00ff0000    ; 071d8: v_and_b32_e32 v12, 0xff0000, v14
    dd 0xd6570008, 0x0445ff0f, 0x00ff0000    ; 071e0: v_and_or_b32 v8, v15, 0xff0000, v17
    dd 0xd6570003, 0x0415ff0a, 0x000000ff    ; 071ec: v_and_or_b32 v3, v10, 0xff, v5
    dd 0xd6570005, 0x042dff0d, 0x000000ff    ; 071f8: v_and_or_b32 v5, v13, 0xff, v11
    dd 0x4c141307    ; 07204: v_sub_nc_u32_e32 v10, v7, v9
    dd 0xd6570009, 0x0431ff10, 0x000000ff    ; 07208: v_and_or_b32 v9, v16, 0xff, v12
    dd 0xbf8700b2    ; 07214: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(VALU_DEP_1)
    dd 0x7c96140c    ; 07218: v_cmp_le_u32_e32 vcc_lo, s12, v10
    dd 0x4e16140c    ; 0721c: v_subrev_nc_u32_e32 v11, s12, v10
    dd 0x020c2506    ; 07220: v_cndmask_b32_e32 v6, v6, v18, vcc_lo
    dd 0xca60170a, 0x0a0a0c81    ; 07224: v_dual_cndmask_b32 v10, v10, v11 :: v_dual_add_nc_u32 v11, 1, v6
    dd 0xbf870111    ; 0722c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x7c96140c    ; 07230: v_cmp_le_u32_e32 vcc_lo, s12, v10
    dd 0x020c1706    ; 07234: v_cndmask_b32_e32 v6, v6, v11, vcc_lo
    dd 0xbf870091    ; 07238: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd72c000a, 0x02001906    ; 0723c: v_mul_lo_u32 v10, v6, s12
    dd 0x4c0e1507    ; 07244: v_sub_nc_u32_e32 v7, v7, v10
    dd 0xbf870091    ; 07248: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x300e0e85    ; 0724c: v_lshlrev_b32_e32 v7, 5, v7
    dd 0xd60b0006, 0x041dff06, 0x00000300    ; 07250: v_mad_u32_u24 v6, v6, 0x300, v7
    dd 0xbf880f9f    ; 0725c: s_wait_alu depctr_va_vdst(0)
    dd 0xdb7c0000, 0x00000206    ; 07260: ds_store_b128 v6, v[2:5]
    dd 0xd9340010, 0x00000806    ; 07268: ds_store_b64 v6, v[8:9] offset:16
    dd 0x8c7e027e    ; 07270: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbfa00005    ; 07274: s_branch 5
    dd 0xbe8200c1    ; 07278: s_mov_b32 s2, -1
    dd 0xbfa00105    ; 0727c: s_branch 261
    dd 0xbe8600c1    ; 07280: s_mov_b32 s6, -1
    dd 0xbfa00001    ; 07284: s_branch 1
    dd 0xbe850080    ; 07288: s_mov_b32 s5, 0
    dd 0x8b6a067e    ; 0728c: s_and_b32 vcc_lo, exec_lo, s6
    dd 0xbfa300ff    ; 07290: s_cbranch_vccz 255
    dd 0xbfc00000    ; 07294: s_wait_loadcnt 0x0
    dd 0xbf88ff83    ; 07298: s_wait_alu depctr_vm_vsrc(0)
    dd 0x380400ff, 0x00000100    ; 0729c: v_or_b32_e32 v2, 0x100, v0
    dd 0x7c98000d    ; 072a4: v_cmp_gt_u32_e32 vcc_lo, s13, v0
    dd 0x30060082    ; 072a8: v_lshlrev_b32_e32 v3, 2, v0
    dd 0xbe86650c    ; 072ac: s_cvt_f32_u32 s6, s12
    dd 0x81840c80    ; 072b0: s_sub_co_i32 s4, 0, s12
    dd 0xd44c0002, 0x0202040e    ; 072b4: v_cmp_gt_u32_e64 s2, s14, v2
    dd 0xbf8700a9    ; 072bc: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd6840003, 0x02010006    ; 072c0: v_s_rcp_f32 s3, s6
    dd 0x02060680    ; 072c8: v_cndmask_b32_e32 v3, 0, v3, vcc_lo
    dd 0x30060682    ; 072cc: v_lshlrev_b32_e32 v3, 2, v3
    dd 0xbf8705c5    ; 072d0: s_delay_alu instid0(TRANS32_DEP_1) | instskip(SKIP_3) | instid1(SALU_CYCLE_3)
    dd 0xa203ff03, 0x4f7ffffe    ; 072d4: s_mul_f32 s3, s3, 0x4f7ffffe
    dd 0xbf880f9f    ; 072dc: s_wait_alu depctr_va_vdst(0)
    dd 0xee05c00a, 0x00000008, 0x00000003    ; 072e0: global_load_b128 v[8:11], v3, s[10:11]
    dd 0xbe836703    ; 072ec: s_cvt_u32_f32 s3, s3
    dd 0x96070304    ; 072f0: s_mul_i32 s7, s4, s3
    dd 0xbf870499    ; 072f4: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x96870703    ; 072f8: s_mul_hi_u32 s7, s3, s7
    dd 0x81030703    ; 072fc: s_add_co_i32 s3, s3, s7
    dd 0xbfc50000    ; 07300: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 07304: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd72d0003, 0x02000700    ; 07308: v_mul_hi_u32 v3, v0, s3
    dd 0xbf870091    ; 07310: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd72c0004, 0x02001903    ; 07314: v_mul_lo_u32 v4, v3, s12
    dd 0xcf414081, 0x00030100, 0x04000405    ; 0731c: v_dual_add_nc_u32 v5, 1, v3 :: v_dual_sub_nc_u32 v4, v0, v4
    dd 0xbf8700a1    ; 07328: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd44b0003, 0x0202080c    ; 0732c: v_cmp_le_u32_e64 s3, s12, v4
    dd 0x4e0e080c    ; 07334: v_subrev_nc_u32_e32 v7, s12, v4
    dd 0xcf249103, 0x03050104, 0x04030703    ; 07338: v_dual_cndmask_b32 v3, v3, v5, s3 :: v_dual_cndmask_b32 v4, v4, v7, s3
    dd 0xbf870111    ; 07344: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x4a0a0681    ; 07348: v_add_nc_u32_e32 v5, 1, v3
    dd 0xd44b0003, 0x0202080c    ; 0734c: v_cmp_le_u32_e64 s3, s12, v4
    dd 0x4e0e080c    ; 07354: v_subrev_nc_u32_e32 v7, s12, v4
    dd 0xbf870091    ; 07358: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf249103, 0x03050104, 0x04030703    ; 0735c: v_dual_cndmask_b32 v3, v3, v5, s3 :: v_dual_cndmask_b32 v4, v4, v7, s3
    dd 0x30080885    ; 07368: v_lshlrev_b32_e32 v4, 5, v4
    dd 0xbf870141    ; 0736c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_2)
    dd 0xd60b0003, 0x0411ff03, 0x00000300    ; 07370: v_mad_u32_u24 v3, v3, 0x300, v4
    dd 0xbfc00000    ; 0737c: s_wait_loadcnt 0x0
    dd 0xca521080, 0x04041280    ; 07380: v_dual_cndmask_b32 v4, 0, v8 :: v_dual_cndmask_b32 v5, 0, v9
    dd 0xca521480, 0x07081680    ; 07388: v_dual_cndmask_b32 v7, 0, v10 :: v_dual_cndmask_b32 v8, 0, v11
    dd 0xcf551088, 0x00040088, 0x0a000409    ; 07390: v_dual_lshrrev_b32 v9, 8, v4 :: v_dual_lshlrev_b32 v10, 8, v4
    dd 0xbe8300ff, 0x000000ff    ; 0739c: s_mov_b32 s3, 0xff
    dd 0xbf8704b9    ; 073a4: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf552090, 0x00040003, 0x0440040b    ; 073a8: v_dual_lshrrev_b32 v11, 16, v4 :: v_dual_bitop2_b32 v4, s3, v4 bitop3:0x40
    dd 0xcf551088, 0x00050088, 0x0d00050c    ; 073b4: v_dual_lshrrev_b32 v12, 8, v5 :: v_dual_lshlrev_b32 v13, 8, v5
    dd 0xbe8300ff, 0x000000ff    ; 073c0: s_mov_b32 s3, 0xff
    dd 0xcf552090, 0x00050003, 0x0540050f    ; 073c8: v_dual_lshrrev_b32 v15, 16, v5 :: v_dual_bitop2_b32 v5, s3, v5 bitop3:0x40
    dd 0xcf551088, 0x00070088, 0x1000070e    ; 073d4: v_dual_lshrrev_b32 v14, 8, v7 :: v_dual_lshlrev_b32 v16, 8, v7
    dd 0xbe8300ff, 0x000000ff    ; 073e0: s_mov_b32 s3, 0xff
    dd 0xbf8704b9    ; 073e8: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf552090, 0x00070003, 0x07400711    ; 073ec: v_dual_lshrrev_b32 v17, 16, v7 :: v_dual_bitop2_b32 v7, s3, v7 bitop3:0x40
    dd 0xcf551088, 0x00080088, 0x13000812    ; 073f8: v_dual_lshrrev_b32 v18, 8, v8 :: v_dual_lshlrev_b32 v19, 8, v8
    dd 0xbe8300ff, 0x000000ff    ; 07404: s_mov_b32 s3, 0xff
    dd 0xcf552090, 0x00080003, 0x15400814    ; 0740c: v_dual_lshrrev_b32 v20, 16, v8 :: v_dual_bitop2_b32 v21, s3, v8 bitop3:0x40
    dd 0x361212ff, 0x00ff0000    ; 07418: v_and_b32_e32 v9, 0xff0000, v9
    dd 0xd6570008, 0x0411ff0a, 0x00ff0000    ; 07420: v_and_or_b32 v8, v10, 0xff0000, v4
    dd 0x360818ff, 0x00ff0000    ; 0742c: v_and_b32_e32 v4, 0xff0000, v12
    dd 0xd657000a, 0x0415ff0d, 0x00ff0000    ; 07434: v_and_or_b32 v10, v13, 0xff0000, v5
    dd 0x360a1cff, 0x00ff0000    ; 07440: v_and_b32_e32 v5, 0xff0000, v14
    dd 0xd657000c, 0x041dff10, 0x00ff0000    ; 07448: v_and_or_b32 v12, v16, 0xff0000, v7
    dd 0x360e24ff, 0x00ff0000    ; 07454: v_and_b32_e32 v7, 0xff0000, v18
    dd 0xd657000e, 0x0455ff13, 0x00ff0000    ; 0745c: v_and_or_b32 v14, v19, 0xff0000, v21
    dd 0xd6570009, 0x0425ff0b, 0x000000ff    ; 07468: v_and_or_b32 v9, v11, 0xff, v9
    dd 0xd657000b, 0x0411ff0f, 0x000000ff    ; 07474: v_and_or_b32 v11, v15, 0xff, v4
    dd 0xd657000d, 0x0415ff11, 0x000000ff    ; 07480: v_and_or_b32 v13, v17, 0xff, v5
    dd 0xd657000f, 0x041dff14, 0x000000ff    ; 0748c: v_and_or_b32 v15, v20, 0xff, v7
    dd 0xbf882f9f    ; 07498: s_wait_alu depctr_va_vdst(2)
    dd 0xdb7c0000, 0x00000803    ; 0749c: ds_store_b128 v3, v[8:11]
    dd 0xbf880f9f    ; 074a4: s_wait_alu depctr_va_vdst(0)
    dd 0xdb7c0010, 0x00000c03    ; 074a8: ds_store_b128 v3, v[12:15] offset:16
    dd 0xbe832002    ; 074b0: s_and_saveexec_b32 s3, s2
    dd 0xbf870009    ; 074b4: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8d03037e    ; 074b8: s_xor_b32 s3, exec_lo, s3
    dd 0xbfa50073    ; 074bc: s_cbranch_execz 115
    dd 0xd6840002, 0x02010006    ; 074c0: v_s_rcp_f32 s2, s6
    dd 0x7c98040d    ; 074c8: v_cmp_gt_u32_e32 vcc_lo, s13, v2
    dd 0x30020482    ; 074cc: v_lshlrev_b32_e32 v1, 2, v2
    dd 0x8c057e05    ; 074d0: s_or_b32 s5, s5, exec_lo
    dd 0xbf870291    ; 074d4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(TRANS32_DEP_1)
    dd 0x02020280    ; 074d8: v_cndmask_b32_e32 v1, 0, v1, vcc_lo
    dd 0xa202ff02, 0x4f7ffffe    ; 074dc: s_mul_f32 s2, s2, 0x4f7ffffe
    dd 0xbf870511    ; 074e4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(SALU_CYCLE_2)
    dd 0x30020282    ; 074e8: v_lshlrev_b32_e32 v1, 2, v1
    dd 0xbe826702    ; 074ec: s_cvt_u32_f32 s2, s2
    dd 0xbf880f87    ; 074f0: s_wait_alu depctr_va_vdst(0) depctr_vm_vsrc(1)
    dd 0xee05c00a, 0x00000008, 0x00000001    ; 074f4: global_load_b128 v[8:11], v1, s[10:11]
    dd 0x96040204    ; 07500: s_mul_i32 s4, s4, s2
    dd 0xbf870499    ; 07504: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x96840402    ; 07508: s_mul_hi_u32 s4, s2, s4
    dd 0x81020402    ; 0750c: s_add_co_i32 s2, s2, s4
    dd 0xbfc50000    ; 07510: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 07514: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd72d0001, 0x02000502    ; 07518: v_mul_hi_u32 v1, v2, s2
    dd 0xbf870091    ; 07520: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd72c0003, 0x02001901    ; 07524: v_mul_lo_u32 v3, v1, s12
    dd 0xcf414081, 0x00010102, 0x03000304    ; 0752c: v_dual_add_nc_u32 v4, 1, v1 :: v_dual_sub_nc_u32 v3, v2, v3
    dd 0xbf8700a1    ; 07538: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd44b0002, 0x0202060c    ; 0753c: v_cmp_le_u32_e64 s2, s12, v3
    dd 0x4e0a060c    ; 07544: v_subrev_nc_u32_e32 v5, s12, v3
    dd 0xcf249101, 0x02040103, 0x03020501    ; 07548: v_dual_cndmask_b32 v1, v1, v4, s2 :: v_dual_cndmask_b32 v3, v3, v5, s2
    dd 0xbf870111    ; 07554: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x4a080281    ; 07558: v_add_nc_u32_e32 v4, 1, v1
    dd 0xd44b0002, 0x0202060c    ; 0755c: v_cmp_le_u32_e64 s2, s12, v3
    dd 0xbf870091    ; 07564: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010001, 0x000a0901    ; 07568: v_cndmask_b32_e64 v1, v1, v4, s2
    dd 0xd72c0003, 0x02001901    ; 07570: v_mul_lo_u32 v3, v1, s12
    dd 0xbf870091    ; 07578: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4c040702    ; 0757c: v_sub_nc_u32_e32 v2, v2, v3
    dd 0x30040485    ; 07580: v_lshlrev_b32_e32 v2, 5, v2
    dd 0xbf870141    ; 07584: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_2)
    dd 0xd60b0006, 0x0409ff01, 0x00000300    ; 07588: v_mad_u32_u24 v6, v1, 0x300, v2
    dd 0xbfc00000    ; 07594: s_wait_loadcnt 0x0
    dd 0xca521080, 0x02021280    ; 07598: v_dual_cndmask_b32 v2, 0, v8 :: v_dual_cndmask_b32 v3, 0, v9
    dd 0xca521480, 0x04001680    ; 075a0: v_dual_cndmask_b32 v4, 0, v10 :: v_dual_cndmask_b32 v1, 0, v11
    dd 0xcf551088, 0x00020088, 0x07000205    ; 075a8: v_dual_lshrrev_b32 v5, 8, v2 :: v_dual_lshlrev_b32 v7, 8, v2
    dd 0xbe8200ff, 0x000000ff    ; 075b4: s_mov_b32 s2, 0xff
    dd 0xbf8704b9    ; 075bc: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf552090, 0x00020002, 0x02400209    ; 075c0: v_dual_lshrrev_b32 v9, 16, v2 :: v_dual_bitop2_b32 v2, s2, v2 bitop3:0x40
    dd 0xcf551088, 0x00030088, 0x0a000308    ; 075cc: v_dual_lshrrev_b32 v8, 8, v3 :: v_dual_lshlrev_b32 v10, 8, v3
    dd 0xbe8200ff, 0x000000ff    ; 075d8: s_mov_b32 s2, 0xff
    dd 0xcf552090, 0x00030002, 0x0340030b    ; 075e0: v_dual_lshrrev_b32 v11, 16, v3 :: v_dual_bitop2_b32 v3, s2, v3 bitop3:0x40
    dd 0xcf551088, 0x00040088, 0x0d00040c    ; 075ec: v_dual_lshrrev_b32 v12, 8, v4 :: v_dual_lshlrev_b32 v13, 8, v4
    dd 0xbe8200ff, 0x000000ff    ; 075f8: s_mov_b32 s2, 0xff
    dd 0xbf870009    ; 07600: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf552090, 0x00040002, 0x0f40040e    ; 07604: v_dual_lshrrev_b32 v14, 16, v4 :: v_dual_bitop2_b32 v15, s2, v4 bitop3:0x40
    dd 0x360a0aff, 0x00ff0000    ; 07610: v_and_b32_e32 v5, 0xff0000, v5
    dd 0xd6570002, 0x0409ff07, 0x00ff0000    ; 07618: v_and_or_b32 v2, v7, 0xff0000, v2
    dd 0x360e10ff, 0x00ff0000    ; 07624: v_and_b32_e32 v7, 0xff0000, v8
    dd 0xd6570004, 0x040dff0a, 0x00ff0000    ; 0762c: v_and_or_b32 v4, v10, 0xff0000, v3
    dd 0x361418ff, 0x00ff0000    ; 07638: v_and_b32_e32 v10, 0xff0000, v12
    dd 0xd6570008, 0x043dff0d, 0x00ff0000    ; 07640: v_and_or_b32 v8, v13, 0xff0000, v15
    dd 0xd6570003, 0x0415ff09, 0x000000ff    ; 0764c: v_and_or_b32 v3, v9, 0xff, v5
    dd 0xd6570005, 0x041dff0b, 0x000000ff    ; 07658: v_and_or_b32 v5, v11, 0xff, v7
    dd 0xbf870004    ; 07664: s_delay_alu instid0(VALU_DEP_4)
    dd 0xd6570009, 0x0429ff0e, 0x000000ff    ; 07668: v_and_or_b32 v9, v14, 0xff, v10
    dd 0xbf881f9f    ; 07674: s_wait_alu depctr_va_vdst(1)
    dd 0xdb7c0000, 0x00000206    ; 07678: ds_store_b128 v6, v[2:5]
    dd 0xbf880f9f    ; 07680: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340010, 0x00000806    ; 07684: ds_store_b64 v6, v[8:9] offset:16
    dd 0x8c7e037e    ; 0768c: s_or_b32 exec_lo, exec_lo, s3
    dd 0xbe820080    ; 07690: s_mov_b32 s2, 0
    dd 0xbf870009    ; 07694: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b6a027e    ; 07698: s_and_b32 vcc_lo, exec_lo, s2
    dd 0xbfa30079    ; 0769c: s_cbranch_vccz 121
    dd 0xbe83007e    ; 076a0: s_mov_b32 s3, exec_lo
    dd 0x7d98000e    ; 076a4: v_cmpx_gt_u32_e32 s14, v0
    dd 0xbfa50075    ; 076a8: s_cbranch_execz 117
    dd 0x7c98000d    ; 076ac: v_cmp_gt_u32_e32 vcc_lo, s13, v0
    dd 0xbf88ff83    ; 076b0: s_wait_alu depctr_vm_vsrc(0)
    dd 0x30020082    ; 076b4: v_lshlrev_b32_e32 v1, 2, v0
    dd 0xbe82650c    ; 076b8: s_cvt_f32_u32 s2, s12
    dd 0x81840c80    ; 076bc: s_sub_co_i32 s4, 0, s12
    dd 0x8c057e05    ; 076c0: s_or_b32 s5, s5, exec_lo
    dd 0xbf8700a9    ; 076c4: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd6840002, 0x02010002    ; 076c8: v_s_rcp_f32 s2, s2
    dd 0x02020280    ; 076d0: v_cndmask_b32_e32 v1, 0, v1, vcc_lo
    dd 0x30020282    ; 076d4: v_lshlrev_b32_e32 v1, 2, v1
    dd 0xbf8705d5    ; 076d8: s_delay_alu instid0(TRANS32_DEP_1) | instskip(SKIP_4) | instid1(SALU_CYCLE_3)
    dd 0xa202ff02, 0x4f7ffffe    ; 076dc: s_mul_f32 s2, s2, 0x4f7ffffe
    dd 0xbfc00000    ; 076e4: s_wait_loadcnt 0x0
    dd 0xbf880f9f    ; 076e8: s_wait_alu depctr_va_vdst(0)
    dd 0xee05c00a, 0x00000002, 0x00000001    ; 076ec: global_load_b128 v[2:5], v1, s[10:11]
    dd 0xbe826702    ; 076f8: s_cvt_u32_f32 s2, s2
    dd 0x96040204    ; 076fc: s_mul_i32 s4, s4, s2
    dd 0xbf870499    ; 07700: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x96840402    ; 07704: s_mul_hi_u32 s4, s2, s4
    dd 0x81020402    ; 07708: s_add_co_i32 s2, s2, s4
    dd 0xbfc50000    ; 0770c: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 07710: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd72d0001, 0x02000500    ; 07714: v_mul_hi_u32 v1, v0, s2
    dd 0xbf870091    ; 0771c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd72c0006, 0x02001901    ; 07720: v_mul_lo_u32 v6, v1, s12
    dd 0xcf414081, 0x00010100, 0x06000607    ; 07728: v_dual_add_nc_u32 v7, 1, v1 :: v_dual_sub_nc_u32 v6, v0, v6
    dd 0xbf8700a1    ; 07734: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd44b0002, 0x02020c0c    ; 07738: v_cmp_le_u32_e64 s2, s12, v6
    dd 0x4e100c0c    ; 07740: v_subrev_nc_u32_e32 v8, s12, v6
    dd 0xcf249101, 0x02070106, 0x06020801    ; 07744: v_dual_cndmask_b32 v1, v1, v7, s2 :: v_dual_cndmask_b32 v6, v6, v8, s2
    dd 0xbf870111    ; 07750: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x4a0e0281    ; 07754: v_add_nc_u32_e32 v7, 1, v1
    dd 0xd44b0002, 0x02020c0c    ; 07758: v_cmp_le_u32_e64 s2, s12, v6
    dd 0x4e100c0c    ; 07760: v_subrev_nc_u32_e32 v8, s12, v6
    dd 0xbf870091    ; 07764: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf249101, 0x02070106, 0x06020801    ; 07768: v_dual_cndmask_b32 v1, v1, v7, s2 :: v_dual_cndmask_b32 v6, v6, v8, s2
    dd 0x300c0c85    ; 07774: v_lshlrev_b32_e32 v6, 5, v6
    dd 0xbf870141    ; 07778: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_2)
    dd 0xd60b0006, 0x0419ff01, 0x00000300    ; 0777c: v_mad_u32_u24 v6, v1, 0x300, v6
    dd 0xbfc00000    ; 07788: s_wait_loadcnt 0x0
    dd 0xca520480, 0x02020680    ; 0778c: v_dual_cndmask_b32 v2, 0, v2 :: v_dual_cndmask_b32 v3, 0, v3
    dd 0xca520880, 0x04000a80    ; 07794: v_dual_cndmask_b32 v4, 0, v4 :: v_dual_cndmask_b32 v1, 0, v5
    dd 0xcf551088, 0x00020088, 0x07000205    ; 0779c: v_dual_lshrrev_b32 v5, 8, v2 :: v_dual_lshlrev_b32 v7, 8, v2
    dd 0xbe8200ff, 0x000000ff    ; 077a8: s_mov_b32 s2, 0xff
    dd 0xbf8704b9    ; 077b0: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf552090, 0x00020002, 0x02400209    ; 077b4: v_dual_lshrrev_b32 v9, 16, v2 :: v_dual_bitop2_b32 v2, s2, v2 bitop3:0x40
    dd 0xcf551088, 0x00030088, 0x0a000308    ; 077c0: v_dual_lshrrev_b32 v8, 8, v3 :: v_dual_lshlrev_b32 v10, 8, v3
    dd 0xbe8200ff, 0x000000ff    ; 077cc: s_mov_b32 s2, 0xff
    dd 0xcf552090, 0x00030002, 0x0340030b    ; 077d4: v_dual_lshrrev_b32 v11, 16, v3 :: v_dual_bitop2_b32 v3, s2, v3 bitop3:0x40
    dd 0xcf551088, 0x00040088, 0x0d00040c    ; 077e0: v_dual_lshrrev_b32 v12, 8, v4 :: v_dual_lshlrev_b32 v13, 8, v4
    dd 0xbe8200ff, 0x000000ff    ; 077ec: s_mov_b32 s2, 0xff
    dd 0xbf870009    ; 077f4: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf552090, 0x00040002, 0x0f40040e    ; 077f8: v_dual_lshrrev_b32 v14, 16, v4 :: v_dual_bitop2_b32 v15, s2, v4 bitop3:0x40
    dd 0x360a0aff, 0x00ff0000    ; 07804: v_and_b32_e32 v5, 0xff0000, v5
    dd 0xd6570002, 0x0409ff07, 0x00ff0000    ; 0780c: v_and_or_b32 v2, v7, 0xff0000, v2
    dd 0x360e10ff, 0x00ff0000    ; 07818: v_and_b32_e32 v7, 0xff0000, v8
    dd 0xd6570004, 0x040dff0a, 0x00ff0000    ; 07820: v_and_or_b32 v4, v10, 0xff0000, v3
    dd 0x361418ff, 0x00ff0000    ; 0782c: v_and_b32_e32 v10, 0xff0000, v12
    dd 0xd6570008, 0x043dff0d, 0x00ff0000    ; 07834: v_and_or_b32 v8, v13, 0xff0000, v15
    dd 0xd6570003, 0x0415ff09, 0x000000ff    ; 07840: v_and_or_b32 v3, v9, 0xff, v5
    dd 0xd6570005, 0x041dff0b, 0x000000ff    ; 0784c: v_and_or_b32 v5, v11, 0xff, v7
    dd 0xbf870004    ; 07858: s_delay_alu instid0(VALU_DEP_4)
    dd 0xd6570009, 0x0429ff0e, 0x000000ff    ; 0785c: v_and_or_b32 v9, v14, 0xff, v10
    dd 0xbf881f9f    ; 07868: s_wait_alu depctr_va_vdst(1)
    dd 0xdb7c0000, 0x00000206    ; 0786c: ds_store_b128 v6, v[2:5]
    dd 0xbf880f9f    ; 07874: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340010, 0x00000806    ; 07878: ds_store_b64 v6, v[8:9] offset:16
    dd 0x8c7e037e    ; 07880: s_or_b32 exec_lo, exec_lo, s3
    dd 0xbe822005    ; 07884: s_and_saveexec_b32 s2, s5
    dd 0xbfa50017    ; 07888: s_cbranch_execz 23
    dd 0xbfc00000    ; 0788c: s_wait_loadcnt 0x0
    dd 0xbf88ff83    ; 07890: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf455088, 0x00010090, 0x03000102    ; 07894: v_dual_lshlrev_b32 v2, 8, v1 :: v_dual_lshrrev_b32 v3, 16, v1
    dd 0xbe8300ff, 0x000000ff    ; 078a0: s_mov_b32 s3, 0xff
    dd 0xbf870099    ; 078a8: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf552088, 0x00010003, 0x01400104    ; 078ac: v_dual_lshrrev_b32 v4, 8, v1 :: v_dual_bitop2_b32 v1, s3, v1 bitop3:0x40
    dd 0x360808ff, 0x00ff0000    ; 078b8: v_and_b32_e32 v4, 0xff0000, v4
    dd 0xbf870112    ; 078c0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd6570001, 0x0405ff02, 0x00ff0000    ; 078c4: v_and_or_b32 v1, v2, 0xff0000, v1
    dd 0xd6570002, 0x0411ff03, 0x000000ff    ; 078d0: v_and_or_b32 v2, v3, 0xff, v4
    dd 0xbf880f9f    ; 078dc: s_wait_alu depctr_va_vdst(0)
    dd 0xd8380706, 0x00020106    ; 078e0: ds_store_2addr_b32 v6, v1, v2 offset0:6 offset1:7
    dd 0x8c7e027e    ; 078e8: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbfc80000    ; 078ec: s_wait_loadcnt_dscnt 0x0
    dd 0xbe804ec1    ; 078f0: s_barrier_signal -1
    dd 0x8502811d    ; 078f4: s_lshr_b32 s2, s29, 1
    dd 0xbf94ffff    ; 078f8: s_barrier_wait 0xffff
    dd 0xbe8c007e    ; 078fc: s_mov_b32 s12, exec_lo
    dd 0x7d980002    ; 07900: v_cmpx_gt_u32_e32 s2, v0
    dd 0xbfa500a0    ; 07904: s_cbranch_execz 160
    dd 0xbf02801c    ; 07908: s_cmp_gt_i32 s28, 0
    dd 0xbf88ff83    ; 0790c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x30020082    ; 07910: v_lshlrev_b32_e32 v1, 2, v0
    dd 0x980280c1    ; 07914: s_cselect_b32 s2, -1, 0
    dd 0x8b031a7e    ; 07918: s_and_b32 s3, exec_lo, s26
    dd 0xbfa10034    ; 0791c: s_cbranch_scc0 52
    dd 0x7e040280    ; 07920: v_mov_b32_e32 v2, 0
    dd 0x8b027e02    ; 07924: s_and_b32 s2, s2, exec_lo
    dd 0xbfa10084    ; 07928: s_cbranch_scc0 132
    dd 0xbe820080    ; 0792c: s_mov_b32 s2, 0
    dd 0xbf8704a9    ; 07930: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xd6350003, 0x0405fe02, 0x00000300    ; 07934: v_mad_u32 v3, s2, 0x300, v1
    dd 0x81028802    ; 07940: s_add_co_i32 s2, s2, 8
    dd 0xbf0a2102    ; 07944: s_cmp_lt_u32 s2, s33
    dd 0xbf880f9f    ; 07948: s_wait_alu depctr_va_vdst(0)
    dd 0xd8e00300, 0x04000003    ; 0794c: ds_load_2addr_stride64_b32 v[4:5], v3 offset1:3
    dd 0xd8e00906, 0x06000003    ; 07954: ds_load_2addr_stride64_b32 v[6:7], v3 offset0:6 offset1:9
    dd 0xd8e00f0c, 0x08000003    ; 0795c: ds_load_2addr_stride64_b32 v[8:9], v3 offset0:12 offset1:15
    dd 0xd8e01512, 0x0a000003    ; 07964: ds_load_2addr_stride64_b32 v[10:11], v3 offset0:18 offset1:21
    dd 0xbfc60003    ; 0796c: s_wait_dscnt 0x3
    dd 0x4a080504    ; 07970: v_add_nc_u32_e32 v4, v4, v2
    dd 0xbf880f9f    ; 07974: s_wait_alu depctr_va_vdst(0)
    dd 0xd83c0300, 0x00040203    ; 07978: ds_store_2addr_stride64_b32 v3, v2, v4 offset1:3
    dd 0xbf88ff83    ; 07980: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a040905    ; 07984: v_add_nc_u32_e32 v2, v5, v4
    dd 0xbfc60003    ; 07988: s_wait_dscnt 0x3
    dd 0xbf870001    ; 0798c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4a080506    ; 07990: v_add_nc_u32_e32 v4, v6, v2
    dd 0xbf880f9f    ; 07994: s_wait_alu depctr_va_vdst(0)
    dd 0xd83c0906, 0x00040203    ; 07998: ds_store_2addr_stride64_b32 v3, v2, v4 offset0:6 offset1:9
    dd 0xbf88ff83    ; 079a0: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a040907    ; 079a4: v_add_nc_u32_e32 v2, v7, v4
    dd 0xbfc60003    ; 079a8: s_wait_dscnt 0x3
    dd 0xbf870001    ; 079ac: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4a080508    ; 079b0: v_add_nc_u32_e32 v4, v8, v2
    dd 0xbf880f9f    ; 079b4: s_wait_alu depctr_va_vdst(0)
    dd 0xd83c0f0c, 0x00040203    ; 079b8: ds_store_2addr_stride64_b32 v3, v2, v4 offset0:12 offset1:15
    dd 0xbf88ff83    ; 079c0: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a040909    ; 079c4: v_add_nc_u32_e32 v2, v9, v4
    dd 0xbfc60003    ; 079c8: s_wait_dscnt 0x3
    dd 0xbf870001    ; 079cc: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4a08050a    ; 079d0: v_add_nc_u32_e32 v4, v10, v2
    dd 0xbf880f9f    ; 079d4: s_wait_alu depctr_va_vdst(0)
    dd 0xd83c1512, 0x00040203    ; 079d8: ds_store_2addr_stride64_b32 v3, v2, v4 offset0:18 offset1:21
    dd 0xbf88ff83    ; 079e0: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a04090b    ; 079e4: v_add_nc_u32_e32 v2, v11, v4
    dd 0xbfa2ffd1    ; 079e8: s_cbranch_scc1 65489
    dd 0xbfa00053    ; 079ec: s_branch 83
    dd 0x8b027e02    ; 079f0: s_and_b32 s2, s2, exec_lo
    dd 0xbfa1004b    ; 079f4: s_cbranch_scc0 75
    dd 0x810dc73a    ; 079f8: s_add_co_i32 s13, s58, -7
    dd 0x810ec63a    ; 079fc: s_add_co_i32 s14, s58, -6
    dd 0x810fc53a    ; 07a00: s_add_co_i32 s15, s58, -5
    dd 0x8110c43a    ; 07a04: s_add_co_i32 s16, s58, -4
    dd 0x8111c33a    ; 07a08: s_add_co_i32 s17, s58, -3
    dd 0x8112c23a    ; 07a0c: s_add_co_i32 s18, s58, -2
    dd 0x7e080280    ; 07a10: v_mov_b32_e32 v4, 0
    dd 0x8113c13a    ; 07a14: s_add_co_i32 s19, s58, -1
    dd 0x7e040280    ; 07a18: v_mov_b32_e32 v2, 0
    dd 0xbe940080    ; 07a1c: s_mov_b32 s20, 0
    dd 0x7e060301    ; 07a20: v_mov_b32_e32 v3, v1
    dd 0xbf06143a    ; 07a24: s_cmp_eq_u32 s58, s20
    dd 0xbf880f9f    ; 07a28: s_wait_alu depctr_va_vdst(0)
    dd 0xd8e00300, 0x06000003    ; 07a2c: ds_load_2addr_stride64_b32 v[6:7], v3 offset1:3
    dd 0x986a80c1    ; 07a34: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf061413    ; 07a38: s_cmp_eq_u32 s19, s20
    dd 0x02180504    ; 07a3c: v_cndmask_b32_e32 v12, v4, v2, vcc_lo
    dd 0x986a80c1    ; 07a40: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf061412    ; 07a44: s_cmp_eq_u32 s18, s20
    dd 0xbf880f9f    ; 07a48: s_wait_alu depctr_va_vdst(0)
    dd 0xd8e00906, 0x04000003    ; 07a4c: ds_load_2addr_stride64_b32 v[4:5], v3 offset0:6 offset1:9
    dd 0x980280c1    ; 07a54: s_cselect_b32 s2, -1, 0
    dd 0xbf061411    ; 07a58: s_cmp_eq_u32 s17, s20
    dd 0xd8e00f0c, 0x08000003    ; 07a5c: ds_load_2addr_stride64_b32 v[8:9], v3 offset0:12 offset1:15
    dd 0x980380c1    ; 07a64: s_cselect_b32 s3, -1, 0
    dd 0xbf061410    ; 07a68: s_cmp_eq_u32 s16, s20
    dd 0xd8e01512, 0x0a000003    ; 07a6c: ds_load_2addr_stride64_b32 v[10:11], v3 offset0:18 offset1:21
    dd 0xbf88ff83    ; 07a74: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a0606ff, 0x00001800    ; 07a78: v_add_nc_u32_e32 v3, 0x1800, v3
    dd 0x980480c1    ; 07a80: s_cselect_b32 s4, -1, 0
    dd 0xbf06140f    ; 07a84: s_cmp_eq_u32 s15, s20
    dd 0x980580c1    ; 07a88: s_cselect_b32 s5, -1, 0
    dd 0xbf06140e    ; 07a8c: s_cmp_eq_u32 s14, s20
    dd 0xbfc60003    ; 07a90: s_wait_dscnt 0x3
    dd 0x4a040506    ; 07a94: v_add_nc_u32_e32 v2, v6, v2
    dd 0x980680c1    ; 07a98: s_cselect_b32 s6, -1, 0
    dd 0xbf06140d    ; 07a9c: s_cmp_eq_u32 s13, s20
    dd 0x980780c1    ; 07aa0: s_cselect_b32 s7, -1, 0
    dd 0xbf8704a1    ; 07aa4: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf25010c, 0x6a020107, 0x02000206    ; 07aa8: v_dual_cndmask_b32 v6, v12, v2, vcc_lo :: v_dual_add_nc_u32 v2, v7, v2
    dd 0x81148814    ; 07ab4: s_add_co_i32 s20, s20, 8
    dd 0xbf0a2114    ; 07ab8: s_cmp_lt_u32 s20, s33
    dd 0xbfc60002    ; 07abc: s_wait_dscnt 0x2
    dd 0xbf870091    ; 07ac0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf250106, 0x02020104, 0x02000206    ; 07ac4: v_dual_cndmask_b32 v6, v6, v2, s2 :: v_dual_add_nc_u32 v2, v4, v2
    dd 0xcf250106, 0x03020105, 0x02000204    ; 07ad0: v_dual_cndmask_b32 v4, v6, v2, s3 :: v_dual_add_nc_u32 v2, v5, v2
    dd 0xbf8700b1    ; 07adc: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_1)
    dd 0xd5010004, 0x00120504    ; 07ae0: v_cndmask_b32_e64 v4, v4, v2, s4
    dd 0xbfc60001    ; 07ae8: s_wait_dscnt 0x1
    dd 0x4a040508    ; 07aec: v_add_nc_u32_e32 v2, v8, v2
    dd 0xcf250104, 0x05020109, 0x02000204    ; 07af0: v_dual_cndmask_b32 v4, v4, v2, s5 :: v_dual_add_nc_u32 v2, v9, v2
    dd 0xbfc60000    ; 07afc: s_wait_dscnt 0x0
    dd 0xbf870091    ; 07b00: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf250104, 0x0602010a, 0x02000204    ; 07b04: v_dual_cndmask_b32 v4, v4, v2, s6 :: v_dual_add_nc_u32 v2, v10, v2
    dd 0xcf250104, 0x0702010b, 0x02000204    ; 07b10: v_dual_cndmask_b32 v4, v4, v2, s7 :: v_dual_add_nc_u32 v2, v11, v2
    dd 0xbfa2ffc1    ; 07b1c: s_cbranch_scc1 65473
    dd 0xbfa00003    ; 07b20: s_branch 3
    dd 0xcf208080, 0x00000080, 0x04000002    ; 07b24: v_dual_mov_b32 v2, 0 :: v_dual_mov_b32 v4, 0
    dd 0xbf880f9f    ; 07b30: s_wait_alu depctr_va_vdst(0)
    dd 0xd8340000, 0x00000401    ; 07b34: ds_store_b32 v1, v4
    dd 0xbe8200ff, 0x0000ffff    ; 07b3c: s_mov_b32 s2, 0xffff
    dd 0xbf88ff83    ; 07b44: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf452082, 0x00000002, 0x03400201    ; 07b48: v_dual_lshlrev_b32 v1, 2, v0 :: v_dual_bitop2_b32 v3, s2, v2 bitop3:0x40
    dd 0xbf870091    ; 07b54: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf550090, 0x0002008f, 0x03000304    ; 07b58: v_dual_lshrrev_b32 v4, 16, v2 :: v_dual_add_nc_u32 v3, 15, v3
    dd 0xcf41508f, 0x00040084, 0x03000304    ; 07b64: v_dual_add_nc_u32 v4, 15, v4 :: v_dual_lshrrev_b32 v3, 4, v3
    dd 0xbf870091    ; 07b70: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x32080884    ; 07b74: v_lshrrev_b32_e32 v4, 4, v4
    dd 0x7f063904    ; 07b78: v_mov_b16_e32 v3.h, v4.l
    dd 0xbf880f9f    ; 07b7c: s_wait_alu depctr_va_vdst(0)
    dd 0xd83cc3c0, 0x00030201    ; 07b80: ds_store_2addr_stride64_b32 v1, v2, v3 offset0:192 offset1:195
    dd 0x8c7e0c7e    ; 07b88: s_or_b32 exec_lo, exec_lo, s12
    dd 0xbfc60000    ; 07b8c: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 07b90: s_barrier_signal -1
    dd 0xbe870080    ; 07b94: s_mov_b32 s7, 0
    dd 0xbf06803a    ; 07b98: s_cmp_eq_u32 s58, 0
    dd 0x980280c1    ; 07b9c: s_cselect_b32 s2, -1, 0
    dd 0x8b6a247e    ; 07ba0: s_and_b32 vcc_lo, exec_lo, s36
    dd 0x8c0c021a    ; 07ba4: s_or_b32 s12, s26, s2
    dd 0xbf94ffff    ; 07ba8: s_barrier_wait 0xffff
    dd 0xbfa30019    ; 07bac: s_cbranch_vccz 25
    dd 0xbe820080    ; 07bb0: s_mov_b32 s2, 0
    dd 0xbe832000    ; 07bb4: s_and_saveexec_b32 s3, s0
    dd 0xbfa50014    ; 07bb8: s_cbranch_execz 20
    dd 0xbf88ff83    ; 07bbc: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e020280    ; 07bc0: v_mov_b32_e32 v1, 0
    dd 0xbf04811d    ; 07bc4: s_cmp_lt_i32 s29, 1
    dd 0xbfa2000f    ; 07bc8: s_cbranch_scc1 15
    dd 0xbe840080    ; 07bcc: s_mov_b32 s4, 0
    dd 0xbf870009    ; 07bd0: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x84058104    ; 07bd4: s_lshl_b32 s5, s4, 1
    dd 0x81048104    ; 07bd8: s_add_co_i32 s4, s4, 1
    dd 0x7e040205    ; 07bdc: v_mov_b32_e32 v2, s5
    dd 0xbf061d04    ; 07be0: s_cmp_eq_u32 s4, s29
    dd 0xbf880f9f    ; 07be4: s_wait_alu depctr_va_vdst(0)
    dd 0xd8f0c300, 0x03000002    ; 07be8: ds_load_u16 v3, v2 offset:49920
    dd 0xd87cc600, 0x00000102    ; 07bf0: ds_store_b16 v2, v1 offset:50688
    dd 0xbfc60001    ; 07bf8: s_wait_dscnt 0x1
    dd 0xbf88ff83    ; 07bfc: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a020701    ; 07c00: v_add_nc_u32_e32 v1, v1, v3
    dd 0xbfa1fff2    ; 07c04: s_cbranch_scc0 65522
    dd 0x8b077e0c    ; 07c08: s_and_b32 s7, s12, exec_lo
    dd 0x8c7e037e    ; 07c0c: s_or_b32 exec_lo, exec_lo, s3
    dd 0xbfa00001    ; 07c10: s_branch 1
    dd 0xbe8200c1    ; 07c14: s_mov_b32 s2, -1
    dd 0xbf870009    ; 07c18: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b6a027e    ; 07c1c: s_and_b32 vcc_lo, exec_lo, s2
    dd 0xbfa3012b    ; 07c20: s_cbranch_vccz 299
    dd 0xd44c0002, 0x020200a0    ; 07c24: v_cmp_gt_u32_e64 s2, 32, v0
    dd 0x8b6a1b7e    ; 07c2c: s_and_b32 vcc_lo, exec_lo, s27
    dd 0xbfa30074    ; 07c30: s_cbranch_vccz 116
    dd 0xbe832002    ; 07c34: s_and_saveexec_b32 s3, s2
    dd 0xbf870009    ; 07c38: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8d0d037e    ; 07c3c: s_xor_b32 s13, exec_lo, s3
    dd 0xbfa5006d    ; 07c40: s_cbranch_execz 109
    dd 0xbf88ff83    ; 07c44: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf451083, 0x00000082, 0x01000004    ; 07c48: v_dual_lshlrev_b32 v4, 3, v0 :: v_dual_lshlrev_b32 v1, 2, v0
    dd 0x7c920081    ; 07c54: v_cmp_lt_u32_e32 vcc_lo, 1, v0
    dd 0xd4490003, 0x02020083    ; 07c58: v_cmp_lt_u32_e64 s3, 3, v0
    dd 0xd4490004, 0x02020087    ; 07c60: v_cmp_lt_u32_e64 s4, 7, v0
    dd 0xd4490005, 0x0202008f    ; 07c68: v_cmp_lt_u32_e64 s5, 15, v0
    dd 0xd44a0006, 0x0202009f    ; 07c70: v_cmp_eq_u32_e64 s6, 31, v0
    dd 0x4a0402ff, 0x0000007c    ; 07c78: v_add_nc_u32_e32 v2, 0x7c, v1
    dd 0x4a0602ff, 0x00000078    ; 07c80: v_add_nc_u32_e32 v3, 0x78, v1
    dd 0x4a0a02ff, 0x00000070    ; 07c88: v_add_nc_u32_e32 v5, 0x70, v1
    dd 0xbe8e00ff, 0x00000060    ; 07c90: s_mov_b32 s14, 0x60
    dd 0xbf870249    ; 07c98: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_3) | instid1(VALU_DEP_4)
    dd 0xcf41200e, 0x000100c0, 0x01140106    ; 07c9c: v_dual_add_nc_u32 v6, s14, v1 :: v_dual_bitop2_b32 v1, 64, v1 bitop3:0x14
    dd 0x360e04ff, 0x0000007c    ; 07ca8: v_and_b32_e32 v7, 0x7c, v2
    dd 0x361006ff, 0x0000007c    ; 07cb0: v_and_b32_e32 v8, 0x7c, v3
    dd 0x360a0aff, 0x0000007c    ; 07cb8: v_and_b32_e32 v5, 0x7c, v5
    dd 0x360c0cff, 0x0000007c    ; 07cc0: v_and_b32_e32 v6, 0x7c, v6
    dd 0x91077e07    ; 07cc8: s_and_not1_b32 s7, s7, exec_lo
    dd 0x8b060c06    ; 07ccc: s_and_b32 s6, s6, s12
    dd 0xbf882f9f    ; 07cd0: s_wait_alu depctr_va_vdst(2)
    dd 0xd9d8c300, 0x02000004    ; 07cd4: ds_load_b64 v[2:3], v4 offset:49920
    dd 0x8c070607    ; 07cdc: s_or_b32 s7, s7, s6
    dd 0xbfc60000    ; 07ce0: s_wait_dscnt 0x0
    dd 0xcf555090, 0x00020090, 0x0a000309    ; 07ce4: v_dual_lshrrev_b32 v9, 16, v2 :: v_dual_lshrrev_b32 v10, 16, v3
    dd 0x361604ff, 0x0000ffff    ; 07cf0: v_and_b32_e32 v11, 0xffff, v2
    dd 0x360606ff, 0x0000ffff    ; 07cf8: v_and_b32_e32 v3, 0xffff, v3
    dd 0xbf870092    ; 07d00: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf450090, 0x00020109, 0x09000b02    ; 07d04: v_dual_lshlrev_b32 v2, 16, v2 :: v_dual_add_nc_u32 v9, v9, v11
    dd 0x4a160709    ; 07d10: v_add_nc_u32_e32 v11, v9, v3
    dd 0xbf870001    ; 07d14: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4a06150b    ; 07d18: v_add_nc_u32_e32 v3, v11, v10
    dd 0xbf880f9f    ; 07d1c: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x07000307    ; 07d20: ds_bpermute_b32 v7, v7, v3
    dd 0xbfc60000    ; 07d28: s_wait_dscnt 0x0
    dd 0xd5010007, 0x00010107    ; 07d2c: v_cndmask_b32_e64 v7, v7, 0, s0
    dd 0xbf88ff83    ; 07d34: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870001    ; 07d38: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4a0e0707    ; 07d3c: v_add_nc_u32_e32 v7, v7, v3
    dd 0xbf880f9f    ; 07d40: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x08000708    ; 07d44: ds_bpermute_b32 v8, v8, v7
    dd 0xbfc60000    ; 07d4c: s_wait_dscnt 0x0
    dd 0x02101080    ; 07d50: v_cndmask_b32_e32 v8, 0, v8, vcc_lo
    dd 0xbf88ff83    ; 07d54: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870001    ; 07d58: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4a0e0f08    ; 07d5c: v_add_nc_u32_e32 v7, v8, v7
    dd 0xbf880f9f    ; 07d60: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x05000705    ; 07d64: ds_bpermute_b32 v5, v5, v7
    dd 0xbfc60000    ; 07d6c: s_wait_dscnt 0x0
    dd 0xd5010005, 0x000e0a80    ; 07d70: v_cndmask_b32_e64 v5, 0, v5, s3
    dd 0xbf88ff83    ; 07d78: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870001    ; 07d7c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4a0a0f05    ; 07d80: v_add_nc_u32_e32 v5, v5, v7
    dd 0xbf880f9f    ; 07d84: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x06000506    ; 07d88: ds_bpermute_b32 v6, v6, v5
    dd 0xbfc60000    ; 07d90: s_wait_dscnt 0x0
    dd 0xd5010006, 0x00120c80    ; 07d94: v_cndmask_b32_e64 v6, 0, v6, s4
    dd 0xbf88ff83    ; 07d9c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870001    ; 07da0: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4a0a0b06    ; 07da4: v_add_nc_u32_e32 v5, v6, v5
    dd 0xbf880f9f    ; 07da8: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x01000501    ; 07dac: ds_bpermute_b32 v1, v1, v5
    dd 0xbfc60000    ; 07db4: s_wait_dscnt 0x0
    dd 0xd5010001, 0x00160280    ; 07db8: v_cndmask_b32_e64 v1, 0, v1, s5
    dd 0xbf88ff83    ; 07dc0: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870091    ; 07dc4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a020b01    ; 07dc8: v_add_nc_u32_e32 v1, v1, v5
    dd 0x4c0a0701    ; 07dcc: v_sub_nc_u32_e32 v5, v1, v3
    dd 0xbf870121    ; 07dd0: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xcf410105, 0x00090105, 0x06000b03    ; 07dd4: v_dual_add_nc_u32 v3, v5, v9 :: v_dual_add_nc_u32 v6, v5, v11
    dd 0xcc0a4002, 0x0a020b02    ; 07de0: v_pk_add_u16 v2, v2, v5 op_sel_hi:[1,0]
    dd 0x7f063906    ; 07de8: v_mov_b16_e32 v3.h, v6.l
    dd 0xbf880f9f    ; 07dec: s_wait_alu depctr_va_vdst(0)
    dd 0xd934c600, 0x00000204    ; 07df0: ds_store_b64 v4, v[2:3] offset:50688
    dd 0x8c7e0d7e    ; 07df8: s_or_b32 exec_lo, exec_lo, s13
    dd 0xbe830080    ; 07dfc: s_mov_b32 s3, 0
    dd 0xbfa00001    ; 07e00: s_branch 1
    dd 0xbe8300c1    ; 07e04: s_mov_b32 s3, -1
    dd 0xbf870009    ; 07e08: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b6a037e    ; 07e0c: s_and_b32 vcc_lo, exec_lo, s3
    dd 0xbfa300af    ; 07e10: s_cbranch_vccz 175
    dd 0xbe862002    ; 07e14: s_and_saveexec_b32 s6, s2
    dd 0xbfa500ac    ; 07e18: s_cbranch_execz 172
    dd 0xbf88ff83    ; 07e1c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x16020098    ; 07e20: v_mul_u32_u24_e32 v1, 24, v0
    dd 0xd60b0002, 0x03fd3100, 0x0000c300    ; 07e24: v_mad_u32_u24 v2, v0, 24, 0xc300
    dd 0x30060082    ; 07e30: v_lshlrev_b32_e32 v3, 2, v0
    dd 0x7c920081    ; 07e34: v_cmp_lt_u32_e32 vcc_lo, 1, v0
    dd 0xd4490002, 0x02020083    ; 07e38: v_cmp_lt_u32_e64 s2, 3, v0
    dd 0xd4490003, 0x02020087    ; 07e40: v_cmp_lt_u32_e64 s3, 7, v0
    dd 0xd4490004, 0x0202008f    ; 07e48: v_cmp_lt_u32_e64 s4, 15, v0
    dd 0xd60b0008, 0x03fd3100, 0x0000c604    ; 07e50: v_mad_u32_u24 v8, v0, 24, 0xc604
    dd 0xd60b0009, 0x03fd3100, 0x0000c60c    ; 07e5c: v_mad_u32_u24 v9, v0, 24, 0xc60c
    dd 0xd44a0005, 0x0202009f    ; 07e68: v_cmp_eq_u32_e64 s5, 31, v0
    dd 0x4a0806ff, 0x0000007c    ; 07e70: v_add_nc_u32_e32 v4, 0x7c, v3
    dd 0x4a0a06ff, 0x00000078    ; 07e78: v_add_nc_u32_e32 v5, 0x78, v3
    dd 0x4a0c06ff, 0x00000070    ; 07e80: v_add_nc_u32_e32 v6, 0x70, v3
    dd 0xbe8d00ff, 0x00000060    ; 07e88: s_mov_b32 s13, 0x60
    dd 0xbf870009    ; 07e90: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf41200d, 0x000300c0, 0x0a140307    ; 07e94: v_dual_add_nc_u32 v7, s13, v3 :: v_dual_bitop2_b32 v10, 64, v3 bitop3:0x14
    dd 0x4a1602ff, 0x0000c400    ; 07ea0: v_add_nc_u32_e32 v11, 0xc400, v1
    dd 0x361808ff, 0x0000007c    ; 07ea8: v_and_b32_e32 v12, 0x7c, v4
    dd 0x361a0aff, 0x0000007c    ; 07eb0: v_and_b32_e32 v13, 0x7c, v5
    dd 0x361c0cff, 0x0000007c    ; 07eb8: v_and_b32_e32 v14, 0x7c, v6
    dd 0x361e0eff, 0x0000007c    ; 07ec0: v_and_b32_e32 v15, 0x7c, v7
    dd 0xbf882f9f    ; 07ec8: s_wait_alu depctr_va_vdst(2)
    dd 0xd9dc0100, 0x02000002    ; 07ecc: ds_load_2addr_b64 v[2:5], v2 offset1:1
    dd 0xbf880f9f    ; 07ed4: s_wait_alu depctr_va_vdst(0)
    dd 0xd9d8c310, 0x06000001    ; 07ed8: ds_load_b64 v[6:7], v1 offset:49936
    dd 0x91077e07    ; 07ee0: s_and_not1_b32 s7, s7, exec_lo
    dd 0x8b050c05    ; 07ee4: s_and_b32 s5, s5, s12
    dd 0xbf870009    ; 07ee8: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8c070507    ; 07eec: s_or_b32 s7, s7, s5
    dd 0xbfc60001    ; 07ef0: s_wait_dscnt 0x1
    dd 0xbf88ff83    ; 07ef4: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf555090, 0x00020090, 0x10000301    ; 07ef8: v_dual_lshrrev_b32 v1, 16, v2 :: v_dual_lshrrev_b32 v16, 16, v3
    dd 0xcf555090, 0x00040090, 0x12000511    ; 07f04: v_dual_lshrrev_b32 v17, 16, v4 :: v_dual_lshrrev_b32 v18, 16, v5
    dd 0x362604ff, 0x0000ffff    ; 07f10: v_and_b32_e32 v19, 0xffff, v2
    dd 0x360606ff, 0x0000ffff    ; 07f18: v_and_b32_e32 v3, 0xffff, v3
    dd 0x360808ff, 0x0000ffff    ; 07f20: v_and_b32_e32 v4, 0xffff, v4
    dd 0xbe8500ff, 0x0000ffff    ; 07f28: s_mov_b32 s5, 0xffff
    dd 0xbfc60000    ; 07f30: s_wait_dscnt 0x0
    dd 0xcf552090, 0x00060005, 0x05400514    ; 07f34: v_dual_lshrrev_b32 v20, 16, v6 :: v_dual_bitop2_b32 v5, s5, v5 bitop3:0x40
    dd 0xbe8500ff, 0x0000ffff    ; 07f40: s_mov_b32 s5, 0xffff
    dd 0xbf8700b9    ; 07f48: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(VALU_DEP_1)
    dd 0xcf552090, 0x00070005, 0x06400615    ; 07f4c: v_dual_lshrrev_b32 v21, 16, v7 :: v_dual_bitop2_b32 v6, s5, v6 bitop3:0x40
    dd 0x360e0eff, 0x0000ffff    ; 07f58: v_and_b32_e32 v7, 0xffff, v7
    dd 0x4a262701    ; 07f60: v_add_nc_u32_e32 v19, v1, v19
    dd 0x4a060713    ; 07f64: v_add_nc_u32_e32 v3, v19, v3
    dd 0xbf870091    ; 07f68: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a202103    ; 07f6c: v_add_nc_u32_e32 v16, v3, v16
    dd 0x4a080910    ; 07f70: v_add_nc_u32_e32 v4, v16, v4
    dd 0xbf870091    ; 07f74: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a222304    ; 07f78: v_add_nc_u32_e32 v17, v4, v17
    dd 0x4a0a0b11    ; 07f7c: v_add_nc_u32_e32 v5, v17, v5
    dd 0xbf870091    ; 07f80: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a242505    ; 07f84: v_add_nc_u32_e32 v18, v5, v18
    dd 0x4a0c0d12    ; 07f88: v_add_nc_u32_e32 v6, v18, v6
    dd 0xbf870091    ; 07f8c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a282906    ; 07f90: v_add_nc_u32_e32 v20, v6, v20
    dd 0x4a0e0f14    ; 07f94: v_add_nc_u32_e32 v7, v20, v7
    dd 0xbf8700d1    ; 07f98: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_4) | instid1(VALU_DEP_1)
    dd 0x4a2a2b07    ; 07f9c: v_add_nc_u32_e32 v21, v7, v21
    dd 0xbf880f9f    ; 07fa0: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x0100150c    ; 07fa4: ds_bpermute_b32 v1, v12, v21
    dd 0xbfc60000    ; 07fac: s_wait_dscnt 0x0
    dd 0xd5010001, 0x00010101    ; 07fb0: v_cndmask_b32_e64 v1, v1, 0, s0
    dd 0x4a022b01    ; 07fb8: v_add_nc_u32_e32 v1, v1, v21
    dd 0xbf880f83    ; 07fbc: s_wait_alu depctr_va_vdst(0) depctr_vm_vsrc(0)
    dd 0xdacc0000, 0x0c00010d    ; 07fc0: ds_bpermute_b32 v12, v13, v1
    dd 0xbfc60000    ; 07fc8: s_wait_dscnt 0x0
    dd 0x02181880    ; 07fcc: v_cndmask_b32_e32 v12, 0, v12, vcc_lo
    dd 0xbf88ff83    ; 07fd0: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870001    ; 07fd4: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4a02030c    ; 07fd8: v_add_nc_u32_e32 v1, v12, v1
    dd 0xbf880f9f    ; 07fdc: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x0c00010e    ; 07fe0: ds_bpermute_b32 v12, v14, v1
    dd 0xbfc60000    ; 07fe8: s_wait_dscnt 0x0
    dd 0xd501000c, 0x000a1880    ; 07fec: v_cndmask_b32_e64 v12, 0, v12, s2
    dd 0xbf88ff83    ; 07ff4: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870001    ; 07ff8: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4a02030c    ; 07ffc: v_add_nc_u32_e32 v1, v12, v1
    dd 0xbf880f9f    ; 08000: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x0c00010f    ; 08004: ds_bpermute_b32 v12, v15, v1
    dd 0xbfc60000    ; 0800c: s_wait_dscnt 0x0
    dd 0xd501000c, 0x000e1880    ; 08010: v_cndmask_b32_e64 v12, 0, v12, s3
    dd 0xbf88ff83    ; 08018: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870001    ; 0801c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4a02030c    ; 08020: v_add_nc_u32_e32 v1, v12, v1
    dd 0xbf880f9f    ; 08024: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x0a00010a    ; 08028: ds_bpermute_b32 v10, v10, v1
    dd 0xbfc60000    ; 08030: s_wait_dscnt 0x0
    dd 0xd501000a, 0x00121480    ; 08034: v_cndmask_b32_e64 v10, 0, v10, s4
    dd 0xbf88ff83    ; 0803c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870091    ; 08040: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a02030a    ; 08044: v_add_nc_u32_e32 v1, v10, v1
    dd 0x4c142b01    ; 08048: v_sub_nc_u32_e32 v10, v1, v21
    dd 0xbf870111    ; 0804c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd7034002, 0x02021502    ; 08050: v_add_nc_u16 v2.h, v2.l, v10.l op_sel:[0,0,1]
    dd 0x4a18270a    ; 08058: v_add_nc_u32_e32 v12, v10, v19
    dd 0xcf41010a, 0x0003010a, 0x0d001003    ; 0805c: v_dual_add_nc_u32 v3, v10, v3 :: v_dual_add_nc_u32 v13, v10, v16
    dd 0xcf41010a, 0x0004010a, 0x0e001104    ; 08068: v_dual_add_nc_u32 v4, v10, v4 :: v_dual_add_nc_u32 v14, v10, v17
    dd 0x7e04390a    ; 08074: v_mov_b16_e32 v2.l, v10.l
    dd 0x4a0a0b0a    ; 08078: v_add_nc_u32_e32 v5, v10, v5
    dd 0xbf870004    ; 0807c: s_delay_alu instid0(VALU_DEP_4)
    dd 0x7f183903    ; 08080: v_mov_b16_e32 v12.h, v3.l
    dd 0x4a06250a    ; 08084: v_add_nc_u32_e32 v3, v10, v18
    dd 0x7f1a3904    ; 08088: v_mov_b16_e32 v13.h, v4.l
    dd 0x4a080d0a    ; 0808c: v_add_nc_u32_e32 v4, v10, v6
    dd 0x7f1c3905    ; 08090: v_mov_b16_e32 v14.h, v5.l
    dd 0xcf41010a, 0x0014010a, 0x06000705    ; 08094: v_dual_add_nc_u32 v5, v10, v20 :: v_dual_add_nc_u32 v6, v10, v7
    dd 0xbf883f9f    ; 080a0: s_wait_alu depctr_va_vdst(3)
    dd 0xd8380100, 0x000d0c08    ; 080a4: ds_store_2addr_b32 v8, v12, v13 offset1:1
    dd 0x7f063904    ; 080ac: v_mov_b16_e32 v3.h, v4.l
    dd 0x7f0a3906    ; 080b0: v_mov_b16_e32 v5.h, v6.l
    dd 0xbf881f9f    ; 080b4: s_wait_alu depctr_va_vdst(1)
    dd 0xd8380100, 0x00030e09    ; 080b8: ds_store_2addr_b32 v9, v14, v3 offset1:1
    dd 0xbf880f9f    ; 080c0: s_wait_alu depctr_va_vdst(0)
    dd 0xd8388580, 0x0005020b    ; 080c4: ds_store_2addr_b32 v11, v2, v5 offset0:128 offset1:133
    dd 0x8c7e067e    ; 080cc: s_or_b32 exec_lo, exec_lo, s6
    dd 0xbe822007    ; 080d0: s_and_saveexec_b32 s2, s7
    dd 0xbfa50008    ; 080d4: s_cbranch_execz 8
    dd 0xbf88ff83    ; 080d8: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e040280    ; 080dc: v_mov_b32_e32 v2, 0
    dd 0x7c9c021f    ; 080e0: v_cmp_ge_u32_e32 vcc_lo, s31, v1
    dd 0x020202c1    ; 080e4: v_cndmask_b32_e32 v1, -1, v1, vcc_lo
    dd 0xbf880f9f    ; 080e8: s_wait_alu depctr_va_vdst(0)
    dd 0xee068022, 0x00800000, 0x00000002    ; 080ec: global_store_b32 v2, v1, s[34:35]
    dd 0xbfc50000    ; 080f8: s_wait_xcnt 0x0
    dd 0x8c7e027e    ; 080fc: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbfc90000    ; 08100: s_wait_storecnt_dscnt 0x0
    dd 0xbe804ec1    ; 08104: s_barrier_signal -1
    dd 0x8404811d    ; 08108: s_lshl_b32 s4, s29, 1
    dd 0xbf88ff83    ; 0810c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e020204    ; 08110: v_mov_b32_e32 v1, s4
    dd 0xbf94ffff    ; 08114: s_barrier_wait 0xffff
    dd 0xbf880f9f    ; 08118: s_wait_alu depctr_va_vdst(0)
    dd 0xd8f0c2fe, 0x02000001    ; 0811c: ds_load_u16 v2, v1 offset:49918
    dd 0xbf88ff83    ; 08124: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd8f0c5fe, 0x01000001    ; 08128: ds_load_u16 v1, v1 offset:50686
    dd 0xbfc60001    ; 08130: s_wait_dscnt 0x1
    dd 0x7e040502    ; 08134: v_readfirstlane_b32 s2, v2
    dd 0xbfc60000    ; 08138: s_wait_dscnt 0x0
    dd 0x7e060501    ; 0813c: v_readfirstlane_b32 s3, v1
    dd 0x81020302    ; 08140: s_add_co_i32 s2, s2, s3
    dd 0xbf870009    ; 08144: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbf081f02    ; 08148: s_cmp_gt_u32 s2, s31
    dd 0x980380c1    ; 0814c: s_cselect_b32 s3, -1, 0
    dd 0x8b6a1a7e    ; 08150: s_and_b32 vcc_lo, exec_lo, s26
    dd 0xbfa301a9    ; 08154: s_cbranch_vccz 425
    dd 0x8b6a037e    ; 08158: s_and_b32 vcc_lo, exec_lo, s3
    dd 0xbfa40390    ; 0815c: s_cbranch_vccnz 912
    dd 0xbf0aff1c, 0x00000101    ; 08160: s_cmp_lt_u32 s28, 0x101
    dd 0x960d1c1e    ; 08168: s_mul_i32 s13, s30, s28
    dd 0x96061d21    ; 0816c: s_mul_i32 s6, s33, s29
    dd 0xbe870080    ; 08170: s_mov_b32 s7, 0
    dd 0xbe81651e    ; 08174: s_cvt_f32_u32 s1, s30
    dd 0x980380c1    ; 08178: s_cselect_b32 s3, -1, 0
    dd 0xbf0aff02, 0x000001c9    ; 0817c: s_cmp_lt_u32 s2, 0x1c9
    dd 0xbf8704a9    ; 08184: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xd6840001, 0x02010001    ; 08188: v_s_rcp_f32 s1, s1
    dd 0x980280c1    ; 08190: s_cselect_b32 s2, -1, 0
    dd 0x8b050203    ; 08194: s_and_b32 s5, s3, s2
    dd 0xbf04ff0d, 0x00000601    ; 08198: s_cmp_lt_i32 s13, 0x601
    dd 0x980c80c1    ; 081a0: s_cselect_b32 s12, -1, 0
    dd 0x84828206    ; 081a4: s_lshl_b64 s[2:3], s[6:7], 2
    dd 0x8106ff1e, 0x0001ffff    ; 081a8: s_add_co_i32 s6, s30, 0x1ffff
    dd 0x81871e80    ; 081b0: s_sub_co_i32 s7, 0, s30
    dd 0x8b050c05    ; 081b4: s_and_b32 s5, s5, s12
    dd 0xa98a020a    ; 081b8: s_add_nc_u64 s[10:11], s[10:11], s[2:3]
    dd 0xa201ff01, 0x4f7ffffe    ; 081bc: s_mul_f32 s1, s1, 0x4f7ffffe
    dd 0xbf87059b    ; 081c4: s_delay_alu instid0(SALU_CYCLE_3) | instskip(NEXT) | instid1(SALU_CYCLE_3)
    dd 0xbe816701    ; 081c8: s_cvt_u32_f32 s1, s1
    dd 0x96070107    ; 081cc: s_mul_i32 s7, s7, s1
    dd 0xbf870499    ; 081d0: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x96870701    ; 081d4: s_mul_hi_u32 s7, s1, s7
    dd 0x81010701    ; 081d8: s_add_co_i32 s1, s1, s7
    dd 0xbf870499    ; 081dc: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x96810106    ; 081e0: s_mul_hi_u32 s1, s6, s1
    dd 0x96071e01    ; 081e4: s_mul_i32 s7, s1, s30
    dd 0x810c8101    ; 081e8: s_add_co_i32 s12, s1, 1
    dd 0x81860706    ; 081ec: s_sub_co_i32 s6, s6, s7
    dd 0xbf870009    ; 081f0: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x81871e06    ; 081f4: s_sub_co_i32 s7, s6, s30
    dd 0xbf091e06    ; 081f8: s_cmp_ge_u32 s6, s30
    dd 0x9801010c    ; 081fc: s_cselect_b32 s1, s12, s1
    dd 0x98060607    ; 08200: s_cselect_b32 s6, s7, s6
    dd 0x81078101    ; 08204: s_add_co_i32 s7, s1, 1
    dd 0xbf091e06    ; 08208: s_cmp_ge_u32 s6, s30
    dd 0x980c0107    ; 0820c: s_cselect_b32 s12, s7, s1
    dd 0x8b017e05    ; 08210: s_and_b32 s1, s5, exec_lo
    dd 0xbfa1023e    ; 08214: s_cbranch_scc0 574
    dd 0xbf04810d    ; 08218: s_cmp_lt_i32 s13, 1
    dd 0xbfa202fa    ; 0821c: s_cbranch_scc1 762
    dd 0xbf88ff83    ; 08220: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd72c0001, 0x0202000c    ; 08224: v_mul_lo_u32 v1, s12, v0
    dd 0x30040082    ; 0822c: v_lshlrev_b32_e32 v2, 2, v0
    dd 0xa982022a    ; 08230: s_add_nc_u64 s[2:3], s[42:43], s[2:3]
    dd 0x7e060280    ; 08234: v_mov_b32_e32 v3, 0
    dd 0x84058a0c    ; 08238: s_lshl_b32 s5, s12, 10
    dd 0x381000ff, 0x00000300    ; 0823c: v_or_b32_e32 v8, 0x300, v0
    dd 0xbe860080    ; 08244: s_mov_b32 s6, 0
    dd 0x381200ff, 0x00000200    ; 08248: v_or_b32_e32 v9, 0x200, v0
    dd 0x5008042e    ; 08250: v_add_nc_u64_e32 v[4:5], s[46:47], v[2:3]
    dd 0x500c0430    ; 08254: v_add_nc_u64_e32 v[6:7], s[48:49], v[2:3]
    dd 0xd72c000a, 0x0202100c    ; 08258: v_mul_lo_u32 v10, s12, v8
    dd 0xbe870080    ; 08260: s_mov_b32 s7, 0
    dd 0xd72c000b, 0x0202120c    ; 08264: v_mul_lo_u32 v11, s12, v9
    dd 0x381a00ff, 0x00000100    ; 0826c: v_or_b32_e32 v13, 0x100, v0
    dd 0xa9820802    ; 08274: s_add_nc_u64 s[2:3], s[2:3], s[8:9]
    dd 0x7e180302    ; 08278: v_mov_b32_e32 v12, v2
    dd 0x50100402    ; 0827c: v_add_nc_u64_e32 v[8:9], s[2:3], v[2:3]
    dd 0xbf870003    ; 08280: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd72c000d, 0x02021a0c    ; 08284: v_mul_lo_u32 v13, s12, v13
    dd 0xbfa0000d    ; 0828c: s_branch 13
    dd 0x8c7e017e    ; 08290: s_or_b32 exec_lo, exec_lo, s1
    dd 0x500808ff, 0x00001000    ; 08294: v_add_nc_u64_e32 v[4:5], 0x1000, v[4:5]
    dd 0x500c0cff, 0x00001000    ; 0829c: v_add_nc_u64_e32 v[6:7], 0x1000, v[6:7]
    dd 0x501010ff, 0x00001000    ; 082a4: v_add_nc_u64_e32 v[8:9], 0x1000, v[8:9]
    dd 0xb7870400    ; 082ac: s_addk_co_i32 s7, 0x400
    dd 0x81060506    ; 082b0: s_add_co_i32 s6, s6, s5
    dd 0x4a1818ff, 0x00001000    ; 082b4: v_add_nc_u32_e32 v12, 0x1000, v12
    dd 0xbf040d07    ; 082bc: s_cmp_lt_i32 s7, s13
    dd 0xbfa102d1    ; 082c0: s_cbranch_scc0 721
    dd 0xbf88ff83    ; 082c4: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a320007    ; 082c8: v_add_nc_u32_e32 v25, s7, v0
    dd 0xbf8701c1    ; 082cc: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_3)
    dd 0xd4440003, 0x0202320d    ; 082d0: v_cmp_gt_i32_e64 s3, s13, v25
    dd 0x4a2832ff, 0x00000100    ; 082d8: v_add_nc_u32_e32 v20, 0x100, v25
    dd 0x4a1e32ff, 0x00000200    ; 082e0: v_add_nc_u32_e32 v15, 0x200, v25
    dd 0x4a1c32ff, 0x00000300    ; 082e8: v_add_nc_u32_e32 v14, 0x300, v25
    dd 0xd4440002, 0x0202280d    ; 082f0: v_cmp_gt_i32_e64 s2, s13, v20
    dd 0xbf870193    ; 082f8: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd4440001, 0x02021e0d    ; 082fc: v_cmp_gt_i32_e64 s1, s13, v15
    dd 0x7c881c0d    ; 08304: v_cmp_gt_i32_e32 vcc_lo, s13, v14
    dd 0xbfc00002    ; 08308: s_wait_loadcnt 0x2
    dd 0xbf8700a3    ; 0830c: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd5010002, 0x000a2880    ; 08310: v_cndmask_b32_e64 v2, 0, v20, s2
    dd 0xbfc00000    ; 08318: s_wait_loadcnt 0x0
    dd 0x3e200482    ; 0831c: v_lshlrev_b64_e32 v[16:17], 2, v[2:3]
    dd 0xd5010002, 0x00061e80    ; 08320: v_cndmask_b32_e64 v2, 0, v15, s1
    dd 0xbf870191    ; 08328: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x3e240482    ; 0832c: v_lshlrev_b64_e32 v[18:19], 2, v[2:3]
    dd 0x5034202e    ; 08330: v_add_nc_u64_e32 v[26:27], s[46:47], v[16:17]
    dd 0x5038200a    ; 08334: v_add_nc_u64_e32 v[28:29], s[10:11], v[16:17]
    dd 0x50202030    ; 08338: v_add_nc_u64_e32 v[16:17], s[48:49], v[16:17]
    dd 0x02041c80    ; 0833c: v_cndmask_b32_e32 v2, 0, v14, vcc_lo
    dd 0x503c242e    ; 08340: v_add_nc_u64_e32 v[30:31], s[46:47], v[18:19]
    dd 0x5040240a    ; 08344: v_add_nc_u64_e32 v[32:33], s[10:11], v[18:19]
    dd 0x50442430    ; 08348: v_add_nc_u64_e32 v[34:35], s[48:49], v[18:19]
    dd 0xbf870004    ; 0834c: s_delay_alu instid0(VALU_DEP_4)
    dd 0x3e480482    ; 08350: v_lshlrev_b64_e32 v[36:37], 2, v[2:3]
    dd 0xbf880f9f    ; 08354: s_wait_alu depctr_va_vdst(0)
    dd 0xee05007c, 0x00000016, 0x0000001a    ; 08358: global_load_b32 v22, v[26:27], off
    dd 0xee05007c, 0x00000017, 0x0000001c    ; 08364: global_load_b32 v23, v[28:29], off
    dd 0xee05007c, 0x00000018, 0x00000010    ; 08370: global_load_b32 v24, v[16:17], off
    dd 0xee05007c, 0x00000012, 0x0000001e    ; 0837c: global_load_b32 v18, v[30:31], off
    dd 0xee05007c, 0x00000013, 0x00000020    ; 08388: global_load_b32 v19, v[32:33], off
    dd 0xbfc50004    ; 08394: s_wait_xcnt 0x4
    dd 0xbf88ff93    ; 08398: s_wait_alu depctr_vm_vsrc(4)
    dd 0x5034482e    ; 0839c: v_add_nc_u64_e32 v[26:27], s[46:47], v[36:37]
    dd 0xbfc50003    ; 083a0: s_wait_xcnt 0x3
    dd 0xbf88ff8f    ; 083a4: s_wait_alu depctr_vm_vsrc(3)
    dd 0x5038480a    ; 083a8: v_add_nc_u64_e32 v[28:29], s[10:11], v[36:37]
    dd 0xbfc50001    ; 083ac: s_wait_xcnt 0x1
    dd 0xbf88ff87    ; 083b0: s_wait_alu depctr_vm_vsrc(1)
    dd 0x503c4830    ; 083b4: v_add_nc_u64_e32 v[30:31], s[48:49], v[36:37]
    dd 0xee05007c, 0x00000015, 0x00000022    ; 083b8: global_load_b32 v21, v[34:35], off
    dd 0xbf882f9f    ; 083c4: s_wait_alu depctr_va_vdst(2)
    dd 0xee05007c, 0x00000002, 0x0000001a    ; 083c8: global_load_b32 v2, v[26:27], off
    dd 0xbf881f9f    ; 083d4: s_wait_alu depctr_va_vdst(1)
    dd 0xee05007c, 0x00000010, 0x0000001c    ; 083d8: global_load_b32 v16, v[28:29], off
    dd 0xbf880f9f    ; 083e4: s_wait_alu depctr_va_vdst(0)
    dd 0xee05007c, 0x00000011, 0x0000001e    ; 083e8: global_load_b32 v17, v[30:31], off
    dd 0xbfc50000    ; 083f4: s_wait_xcnt 0x0
    dd 0xbe882003    ; 083f8: s_and_saveexec_b32 s8, s3
    dd 0xbfa50045    ; 083fc: s_cbranch_execz 69
    dd 0xbf88ff8b    ; 08400: s_wait_alu depctr_vm_vsrc(2)
    dd 0xee05007c, 0x0000001a, 0x00000004    ; 08404: global_load_b32 v26, v[4:5], off
    dd 0xbf88ff8b    ; 08410: s_wait_alu depctr_vm_vsrc(2)
    dd 0xee05007c, 0x0000001c, 0x00000006    ; 08414: global_load_b32 v28, v[6:7], off
    dd 0xee05007c, 0x0000001d, 0x00000008    ; 08420: global_load_b32 v29, v[8:9], off
    dd 0x4a360206    ; 0842c: v_add_nc_u32_e32 v27, s6, v1
    dd 0xbfc00002    ; 08430: s_wait_loadcnt 0x2
    dd 0xbf88ff8f    ; 08434: s_wait_alu depctr_vm_vsrc(3)
    dd 0xbf870091    ; 08438: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf551095, 0x001b0081, 0x1e001a1b    ; 0843c: v_dual_lshrrev_b32 v27, 21, v27 :: v_dual_lshlrev_b32 v30, 1, v26
    dd 0xd60b001f, 0x0479ff1b, 0x00000300    ; 08448: v_mad_u32_u24 v31, v27, 0x300, v30
    dd 0xbf880f9f    ; 08454: s_wait_alu depctr_va_vdst(0)
    dd 0xd8f0c000, 0x1b00001e    ; 08458: ds_load_u16 v27, v30 offset:49152
    dd 0xbf88ff83    ; 08460: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd8f0c600, 0x1e00001e    ; 08464: ds_load_u16 v30, v30 offset:50688
    dd 0xd8f00000, 0x1f00001f    ; 0846c: ds_load_u16 v31, v31
    dd 0xbfc00001    ; 08474: s_wait_loadcnt 0x1
    dd 0xd8347020, 0x00001c0c    ; 08478: ds_store_b32 v12, v28 offset:28704
    dd 0xbfc80001    ; 08480: s_wait_loadcnt_dscnt 0x1
    dd 0xbf88ff83    ; 08484: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a383f1d    ; 08488: v_add_nc_u32_e32 v28, v29, v31
    dd 0xbf870091    ; 0848c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf552084, 0x001c008f, 0x20401c1d    ; 08490: v_dual_lshrrev_b32 v29, 4, v28 :: v_dual_bitop2_b32 v32, 15, v28 bitop3:0x40
    dd 0x4a3c3d1d    ; 0849c: v_add_nc_u32_e32 v30, v29, v30
    dd 0xbf870112    ; 084a0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd44a0003, 0x02024080    ; 084a4: v_cmp_eq_u32_e64 s3, 0, v32
    dd 0x303e3c85    ; 084ac: v_lshlrev_b32_e32 v31, 5, v30
    dd 0xbf870001    ; 084b0: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd6560020, 0x047d0320    ; 084b4: v_lshl_or_b32 v32, v32, 1, v31
    dd 0xbf880f9f    ; 084bc: s_wait_alu depctr_va_vdst(0)
    dd 0xd87c3000, 0x00001920    ; 084c0: ds_store_b16 v32, v25 offset:12288
    dd 0x8b7e037e    ; 084c8: s_and_b32 exec_lo, exec_lo, s3
    dd 0xbfa50011    ; 084cc: s_cbranch_execz 17
    dd 0xbf88ff83    ; 084d0: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd6350019, 0x047dff1e, 0xffffffe4    ; 084d4: v_mad_u32 v25, v30, 0xffffffe4, v31
    dd 0x7e36d71b    ; 084e0: v_cvt_u32_u16_e32 v27, v27.l
    dd 0xbf870091    ; 084e4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf45408c, 0x001d011b, 0x1b001c1d    ; 084e8: v_dual_lshlrev_b32 v29, 12, v29 :: v_dual_sub_nc_u32 v27, v27, v28
    dd 0x26363690    ; 084f4: v_min_u32_e32 v27, 16, v27
    dd 0xbf870091    ; 084f8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x30363698    ; 084fc: v_lshlrev_b32_e32 v27, 24, v27
    dd 0xd658001a, 0x046a371d    ; 08500: v_or3_b32 v26, v29, v27, v26
    dd 0xbf880f9f    ; 08508: s_wait_alu depctr_va_vdst(0)
    dd 0xd8346900, 0x00001a19    ; 0850c: ds_store_b32 v25, v26 offset:26880
    dd 0x8c7e087e    ; 08514: s_or_b32 exec_lo, exec_lo, s8
    dd 0xbe832002    ; 08518: s_and_saveexec_b32 s3, s2
    dd 0xbfa5003b    ; 0851c: s_cbranch_execz 59
    dd 0xbfc00008    ; 08520: s_wait_loadcnt 0x8
    dd 0xbf88ff83    ; 08524: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf411006, 0x000d0081, 0x1a001619    ; 08528: v_dual_add_nc_u32 v25, s6, v13 :: v_dual_lshlrev_b32 v26, 1, v22
    dd 0xbf870001    ; 08534: s_delay_alu instid0(VALU_DEP_1)
    dd 0x32363295    ; 08538: v_lshrrev_b32_e32 v27, 21, v25
    dd 0xbf880f9f    ; 0853c: s_wait_alu depctr_va_vdst(0)
    dd 0xd8f0c000, 0x1900001a    ; 08540: ds_load_u16 v25, v26 offset:49152
    dd 0xd8f0c600, 0x1c00001a    ; 08548: ds_load_u16 v28, v26 offset:50688
    dd 0xbf88ff83    ; 08550: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd60b001a, 0x0469ff1b, 0x00000300    ; 08554: v_mad_u32_u24 v26, v27, 0x300, v26
    dd 0xbf880f9f    ; 08560: s_wait_alu depctr_va_vdst(0)
    dd 0xd8f00000, 0x1a00001a    ; 08564: ds_load_u16 v26, v26
    dd 0xbfc00006    ; 0856c: s_wait_loadcnt 0x6
    dd 0xd8347420, 0x0000180c    ; 08570: ds_store_b32 v12, v24 offset:29728
    dd 0xbfc60001    ; 08578: s_wait_dscnt 0x1
    dd 0x4a2e3517    ; 0857c: v_add_nc_u32_e32 v23, v23, v26
    dd 0xbf88ff83    ; 08580: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870091    ; 08584: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf552084, 0x0017008f, 0x1d401718    ; 08588: v_dual_lshrrev_b32 v24, 4, v23 :: v_dual_bitop2_b32 v29, 15, v23 bitop3:0x40
    dd 0x4a343918    ; 08594: v_add_nc_u32_e32 v26, v24, v28
    dd 0xbf870112    ; 08598: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd44a0002, 0x02023a80    ; 0859c: v_cmp_eq_u32_e64 s2, 0, v29
    dd 0x30363485    ; 085a4: v_lshlrev_b32_e32 v27, 5, v26
    dd 0xbf870001    ; 085a8: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd656001c, 0x046d031d    ; 085ac: v_lshl_or_b32 v28, v29, 1, v27
    dd 0xbf880f9f    ; 085b4: s_wait_alu depctr_va_vdst(0)
    dd 0xd87c3000, 0x0000141c    ; 085b8: ds_store_b16 v28, v20 offset:12288
    dd 0x8b7e027e    ; 085c0: s_and_b32 exec_lo, exec_lo, s2
    dd 0xbfa50011    ; 085c4: s_cbranch_execz 17
    dd 0xbf88ff83    ; 085c8: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd6350014, 0x046dff1a, 0xffffffe4    ; 085cc: v_mad_u32 v20, v26, 0xffffffe4, v27
    dd 0x7e32d719    ; 085d8: v_cvt_u32_u16_e32 v25, v25.l
    dd 0xbf870091    ; 085dc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf45408c, 0x00180119, 0x17001718    ; 085e0: v_dual_lshlrev_b32 v24, 12, v24 :: v_dual_sub_nc_u32 v23, v25, v23
    dd 0x262e2e90    ; 085ec: v_min_u32_e32 v23, 16, v23
    dd 0xbf870091    ; 085f0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x302e2e98    ; 085f4: v_lshlrev_b32_e32 v23, 24, v23
    dd 0xd6580016, 0x045a2f18    ; 085f8: v_or3_b32 v22, v24, v23, v22
    dd 0xbf880f9f    ; 08600: s_wait_alu depctr_va_vdst(0)
    dd 0xd8346900, 0x00001614    ; 08604: ds_store_b32 v20, v22 offset:26880
    dd 0x8c7e037e    ; 0860c: s_or_b32 exec_lo, exec_lo, s3
    dd 0xbe822001    ; 08610: s_and_saveexec_b32 s2, s1
    dd 0xbfa5003b    ; 08614: s_cbranch_execz 59
    dd 0xbfc00005    ; 08618: s_wait_loadcnt 0x5
    dd 0xbf88ff83    ; 0861c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf411006, 0x000b0081, 0x16001214    ; 08620: v_dual_add_nc_u32 v20, s6, v11 :: v_dual_lshlrev_b32 v22, 1, v18
    dd 0xbf870001    ; 0862c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x322e2895    ; 08630: v_lshrrev_b32_e32 v23, 21, v20
    dd 0xbf880f9f    ; 08634: s_wait_alu depctr_va_vdst(0)
    dd 0xd8f0c000, 0x14000016    ; 08638: ds_load_u16 v20, v22 offset:49152
    dd 0xd8f0c600, 0x18000016    ; 08640: ds_load_u16 v24, v22 offset:50688
    dd 0xbf88ff83    ; 08648: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd60b0016, 0x0459ff17, 0x00000300    ; 0864c: v_mad_u32_u24 v22, v23, 0x300, v22
    dd 0xbf880f9f    ; 08658: s_wait_alu depctr_va_vdst(0)
    dd 0xd8f00000, 0x16000016    ; 0865c: ds_load_u16 v22, v22
    dd 0xbfc00003    ; 08664: s_wait_loadcnt 0x3
    dd 0xd8347820, 0x0000150c    ; 08668: ds_store_b32 v12, v21 offset:30752
    dd 0xbfc60001    ; 08670: s_wait_dscnt 0x1
    dd 0x4a262d13    ; 08674: v_add_nc_u32_e32 v19, v19, v22
    dd 0xbf88ff83    ; 08678: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870091    ; 0867c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf552084, 0x0013008f, 0x19401315    ; 08680: v_dual_lshrrev_b32 v21, 4, v19 :: v_dual_bitop2_b32 v25, 15, v19 bitop3:0x40
    dd 0x4a2c3115    ; 0868c: v_add_nc_u32_e32 v22, v21, v24
    dd 0xbf870112    ; 08690: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd44a0001, 0x02023280    ; 08694: v_cmp_eq_u32_e64 s1, 0, v25
    dd 0x302e2c85    ; 0869c: v_lshlrev_b32_e32 v23, 5, v22
    dd 0xbf870001    ; 086a0: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd6560018, 0x045d0319    ; 086a4: v_lshl_or_b32 v24, v25, 1, v23
    dd 0xbf880f9f    ; 086ac: s_wait_alu depctr_va_vdst(0)
    dd 0xd87c3000, 0x00000f18    ; 086b0: ds_store_b16 v24, v15 offset:12288
    dd 0x8b7e017e    ; 086b8: s_and_b32 exec_lo, exec_lo, s1
    dd 0xbfa50011    ; 086bc: s_cbranch_execz 17
    dd 0xbf88ff83    ; 086c0: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd635000f, 0x045dff16, 0xffffffe4    ; 086c4: v_mad_u32 v15, v22, 0xffffffe4, v23
    dd 0x7e28d714    ; 086d0: v_cvt_u32_u16_e32 v20, v20.l
    dd 0xbf870091    ; 086d4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf45408c, 0x00150114, 0x13001315    ; 086d8: v_dual_lshlrev_b32 v21, 12, v21 :: v_dual_sub_nc_u32 v19, v20, v19
    dd 0x26262690    ; 086e4: v_min_u32_e32 v19, 16, v19
    dd 0xbf870091    ; 086e8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x30262698    ; 086ec: v_lshlrev_b32_e32 v19, 24, v19
    dd 0xd6580012, 0x044a2715    ; 086f0: v_or3_b32 v18, v21, v19, v18
    dd 0xbf880f9f    ; 086f8: s_wait_alu depctr_va_vdst(0)
    dd 0xd8346900, 0x0000120f    ; 086fc: ds_store_b32 v15, v18 offset:26880
    dd 0x8c7e027e    ; 08704: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbe81206a    ; 08708: s_and_saveexec_b32 s1, vcc_lo
    dd 0xbfa5fee0    ; 0870c: s_cbranch_execz 65248
    dd 0xbf88ff83    ; 08710: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a1e1406    ; 08714: v_add_nc_u32_e32 v15, s6, v10
    dd 0xbfc00002    ; 08718: s_wait_loadcnt 0x2
    dd 0xbf870001    ; 0871c: s_delay_alu instid0(VALU_DEP_1)
    dd 0xcf455081, 0x00020095, 0x13000f12    ; 08720: v_dual_lshlrev_b32 v18, 1, v2 :: v_dual_lshrrev_b32 v19, 21, v15
    dd 0xbf880f9f    ; 0872c: s_wait_alu depctr_va_vdst(0)
    dd 0xd8f0c000, 0x0f000012    ; 08730: ds_load_u16 v15, v18 offset:49152
    dd 0xd8f0c600, 0x14000012    ; 08738: ds_load_u16 v20, v18 offset:50688
    dd 0xbf88ff83    ; 08740: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd60b0012, 0x0449ff13, 0x00000300    ; 08744: v_mad_u32_u24 v18, v19, 0x300, v18
    dd 0xbf880f9f    ; 08750: s_wait_alu depctr_va_vdst(0)
    dd 0xd8f00000, 0x12000012    ; 08754: ds_load_u16 v18, v18
    dd 0xbfc00000    ; 0875c: s_wait_loadcnt 0x0
    dd 0xd8347c20, 0x0000110c    ; 08760: ds_store_b32 v12, v17 offset:31776
    dd 0xbfc60001    ; 08768: s_wait_dscnt 0x1
    dd 0x4a202510    ; 0876c: v_add_nc_u32_e32 v16, v16, v18
    dd 0xbf88ff83    ; 08770: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870091    ; 08774: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf552084, 0x0010008f, 0x15401011    ; 08778: v_dual_lshrrev_b32 v17, 4, v16 :: v_dual_bitop2_b32 v21, 15, v16 bitop3:0x40
    dd 0x4a242911    ; 08784: v_add_nc_u32_e32 v18, v17, v20
    dd 0xbf870112    ; 08788: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x7c942a80    ; 0878c: v_cmp_eq_u32_e32 vcc_lo, 0, v21
    dd 0x30262485    ; 08790: v_lshlrev_b32_e32 v19, 5, v18
    dd 0xbf870001    ; 08794: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd6560014, 0x044d0315    ; 08798: v_lshl_or_b32 v20, v21, 1, v19
    dd 0xbf880f9f    ; 087a0: s_wait_alu depctr_va_vdst(0)
    dd 0xd87c3000, 0x00000e14    ; 087a4: ds_store_b16 v20, v14 offset:12288
    dd 0x8b7e6a7e    ; 087ac: s_and_b32 exec_lo, exec_lo, vcc_lo
    dd 0xbfa5feb7    ; 087b0: s_cbranch_execz 65207
    dd 0xbf88ff83    ; 087b4: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd635000e, 0x044dff12, 0xffffffe4    ; 087b8: v_mad_u32 v14, v18, 0xffffffe4, v19
    dd 0x7e1ed70f    ; 087c4: v_cvt_u32_u16_e32 v15, v15.l
    dd 0xbf870091    ; 087c8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf45408c, 0x0011010f, 0x0f001011    ; 087cc: v_dual_lshlrev_b32 v17, 12, v17 :: v_dual_sub_nc_u32 v15, v15, v16
    dd 0x261e1e90    ; 087d8: v_min_u32_e32 v15, 16, v15
    dd 0xbf870091    ; 087dc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x301e1e98    ; 087e0: v_lshlrev_b32_e32 v15, 24, v15
    dd 0xd6580002, 0x040a1f11    ; 087e4: v_or3_b32 v2, v17, v15, v2
    dd 0xbf880f9f    ; 087ec: s_wait_alu depctr_va_vdst(0)
    dd 0xd8346900, 0x0000020e    ; 087f0: ds_store_b32 v14, v2 offset:26880
    dd 0xbfa0fea5    ; 087f8: s_branch 65189
    dd 0x8f000301    ; 087fc: s_nor_b32 s0, s1, s3
    dd 0xbf870009    ; 08800: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe812000    ; 08804: s_and_saveexec_b32 s1, s0
    dd 0xbfa501ed    ; 08808: s_cbranch_execz 493
    dd 0xd6350010, 0x04003c38    ; 0880c: v_mad_u32 v16, s56, s30, v0
    dd 0x8100ff1e, 0x0001ffff    ; 08814: s_add_co_i32 s0, s30, 0x1ffff
    dd 0xbe81651e    ; 0881c: s_cvt_f32_u32 s1, s30
    dd 0x81821e80    ; 08820: s_sub_co_i32 s2, 0, s30
    dd 0xca220080, 0x03000082    ; 08824: v_dual_mov_b32 v3, 0 :: v_dual_lshlrev_b32 v0, 2, v0
    dd 0xbf8700a9    ; 0882c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd6840001, 0x02010001    ; 08830: v_s_rcp_f32 s1, s1
    dd 0xbf88ff83    ; 08838: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a0200ff, 0x0000a800    ; 0883c: v_add_nc_u32_e32 v1, 0xa800, v0
    dd 0xbf880f9f    ; 08844: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d8ab00, 0x02000000    ; 08848: ds_load_b32 v2, v0 offset:43776
    dd 0xa201ff01, 0x4f7ffffe    ; 08850: s_mul_f32 s1, s1, 0x4f7ffffe
    dd 0xd8dc6000, 0x0c000001    ; 08858: ds_load_2addr_b32 v[12:13], v1 offset1:96
    dd 0xbe816701    ; 08860: s_cvt_u32_f32 s1, s1
    dd 0xbf87049b    ; 08864: s_delay_alu instid0(SALU_CYCLE_3) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x96020102    ; 08868: s_mul_i32 s2, s2, s1
    dd 0x96820201    ; 0886c: s_mul_hi_u32 s2, s1, s2
    dd 0xbf870499    ; 08870: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x81010201    ; 08874: s_add_co_i32 s1, s1, s2
    dd 0x96810100    ; 08878: s_mul_hi_u32 s1, s0, s1
    dd 0xbf8704b9    ; 0887c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0x96021e01    ; 08880: s_mul_i32 s2, s1, s30
    dd 0x81038101    ; 08884: s_add_co_i32 s3, s1, 1
    dd 0x81800200    ; 08888: s_sub_co_i32 s0, s0, s2
    dd 0x81821e00    ; 0888c: s_sub_co_i32 s2, s0, s30
    dd 0xbfc60000    ; 08890: s_wait_dscnt 0x0
    dd 0x30001881    ; 08894: v_lshlrev_b32_e32 v0, 1, v12
    dd 0xbf091e00    ; 08898: s_cmp_ge_u32 s0, s30
    dd 0x98010103    ; 0889c: s_cselect_b32 s1, s3, s1
    dd 0x98000002    ; 088a0: s_cselect_b32 s0, s2, s0
    dd 0xbf880f83    ; 088a4: s_wait_alu depctr_va_vdst(0) depctr_vm_vsrc(0)
    dd 0xd8f00000, 0x01000000    ; 088a8: ds_load_u16 v1, v0
    dd 0xd8f0c600, 0x05000000    ; 088b0: ds_load_u16 v5, v0 offset:50688
    dd 0x81028101    ; 088b8: s_add_co_i32 s2, s1, 1
    dd 0xbf091e00    ; 088bc: s_cmp_ge_u32 s0, s30
    dd 0x98000102    ; 088c0: s_cselect_b32 s0, s2, s1
    dd 0xbf8700a9    ; 088c4: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd72c0004, 0x02022000    ; 088c8: v_mul_lo_u32 v4, s0, v16
    dd 0xbfc60001    ; 088d0: s_wait_dscnt 0x1
    dd 0xcf550091, 0x00040102, 0x01000104    ; 088d4: v_dual_lshrrev_b32 v4, 17, v4 :: v_dual_add_nc_u32 v1, v2, v1
    dd 0xbf8700a1    ; 088e0: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xcf552084, 0x0001008f, 0x11400102    ; 088e4: v_dual_lshrrev_b32 v2, 4, v1 :: v_dual_bitop2_b32 v17, 15, v1 bitop3:0x40
    dd 0xbfc60000    ; 088f0: s_wait_dscnt 0x0
    dd 0x4a040b02    ; 088f4: v_add_nc_u32_e32 v2, v2, v5
    dd 0xbf870001    ; 088f8: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd6fa000e, 0x00c9ff02, 0x000000d0    ; 088fc: v_mad_nc_u64_u32 v[14:15], v2, 0xd0, s[50:51]
    dd 0xbe84007e    ; 08908: s_mov_b32 s4, exec_lo
    dd 0x7d942280    ; 0890c: v_cmpx_eq_u32_e32 0, v17
    dd 0xbfa5006d    ; 08910: s_cbranch_execz 109
    dd 0xbf882f9f    ; 08914: s_wait_alu depctr_va_vdst(2)
    dd 0xd8f0c000, 0x05000000    ; 08918: ds_load_u16 v5, v0 offset:49152
    dd 0xbfc60000    ; 08920: s_wait_dscnt 0x0
    dd 0xcf21410c, 0x00000105, 0x08000100    ; 08924: v_dual_mov_b32 v0, v12 :: v_dual_sub_nc_u32 v8, v5, v1
    dd 0xbf870001    ; 08930: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7c981090    ; 08934: v_cmp_gt_u32_e32 vcc_lo, 16, v8
    dd 0x26021090    ; 08938: v_min_u32_e32 v1, 16, v8
    dd 0xbf880f9f    ; 0893c: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x00000000, 0x0000000e    ; 08940: global_store_b128 v[14:15], v[0:3], off
    dd 0xbfc50000    ; 0894c: s_wait_xcnt 0x0
    dd 0x8b7e6a7e    ; 08950: s_and_b32 exec_lo, exec_lo, vcc_lo
    dd 0xbfa5005c    ; 08954: s_cbranch_execz 92
    dd 0xbf88ff83    ; 08958: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a000283    ; 0895c: v_add_nc_u32_e32 v0, 3, v1
    dd 0xbf8700a1    ; 08960: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x3612009c    ; 08964: v_and_b32_e32 v9, 28, v0
    dd 0xbe80007e    ; 08968: s_mov_b32 s0, exec_lo
    dd 0x7d980309    ; 0896c: v_cmpx_gt_u32_e32 v9, v1
    dd 0xbfa50022    ; 08970: s_cbranch_execz 34
    dd 0x4c0a0309    ; 08974: v_sub_nc_u32_e32 v5, v9, v1
    dd 0x7c981090    ; 08978: v_cmp_gt_u32_e32 vcc_lo, 16, v8
    dd 0x7e020280    ; 0897c: v_mov_b32_e32 v1, 0
    dd 0xbe810080    ; 08980: s_mov_b32 s1, 0
    dd 0x02001090    ; 08984: v_cndmask_b32_e32 v0, 16, v8, vcc_lo
    dd 0xbf870091    ; 08988: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x30000082    ; 0898c: v_lshlrev_b32_e32 v0, 2, v0
    dd 0xd6fa0006, 0x0401ff02, 0x000000d0    ; 08990: v_mad_nc_u64_u32 v[6:7], v2, 0xd0, v[0:1]
    dd 0xbf870091    ; 0899c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x500c0c32    ; 089a0: v_add_nc_u64_e32 v[6:7], s[50:51], v[6:7]
    dd 0x500c0cff, 0x00000050    ; 089a4: v_add_nc_u64_e32 v[6:7], 0x50, v[6:7]
    dd 0xbf880f9f    ; 089ac: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850002    ; 089b0: s_clause 0x2
    dd 0xee06807c, 0x02000000, 0xffffc006    ; 089b4: global_store_b32 v[6:7], v4, off offset:-64
    dd 0xee06807c, 0x00800000, 0x00000006    ; 089c0: global_store_b32 v[6:7], v1, off
    dd 0xee06807c, 0x00800000, 0x00004006    ; 089cc: global_store_b32 v[6:7], v1, off offset:64
    dd 0xbfc50000    ; 089d8: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 089dc: s_wait_alu depctr_vm_vsrc(0)
    dd 0x500c0c84    ; 089e0: v_add_nc_u64_e32 v[6:7], 4, v[6:7]
    dd 0x4a0a0ac1    ; 089e4: v_add_nc_u32_e32 v5, -1, v5
    dd 0xbf8704a1    ; 089e8: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x7c940a80    ; 089ec: v_cmp_eq_u32_e32 vcc_lo, 0, v5
    dd 0x8c01016a    ; 089f0: s_or_b32 s1, vcc_lo, s1
    dd 0x917e017e    ; 089f4: s_and_not1_b32 exec_lo, exec_lo, s1
    dd 0xbfa6ffec    ; 089f8: s_cbranch_execnz 65516
    dd 0x8c7e007e    ; 089fc: s_or_b32 exec_lo, exec_lo, s0
    dd 0x7c981290    ; 08a00: v_cmp_gt_u32_e32 vcc_lo, 16, v9
    dd 0x8b7e6a7e    ; 08a04: s_and_b32 exec_lo, exec_lo, vcc_lo
    dd 0xbfa5002f    ; 08a08: s_cbranch_execz 47
    dd 0xca200104, 0x050c12c4    ; 08a0c: v_dual_mov_b32 v5, v4 :: v_dual_add_nc_u32 v12, -4, v9
    dd 0x7e0c0304    ; 08a14: v_mov_b32_e32 v6, v4
    dd 0x7c981090    ; 08a18: v_cmp_gt_u32_e32 vcc_lo, 16, v8
    dd 0xcf208104, 0x00000080, 0x01000007    ; 08a1c: v_dual_mov_b32 v7, v4 :: v_dual_mov_b32 v1, 0
    dd 0xbe800080    ; 08a28: s_mov_b32 s0, 0
    dd 0xbf8704c9    ; 08a2c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_3) | instid1(SALU_CYCLE_1)
    dd 0xbe810000    ; 08a30: s_mov_b32 s1, s0
    dd 0x02001090    ; 08a34: v_cndmask_b32_e32 v0, 16, v8, vcc_lo
    dd 0xbe820000    ; 08a38: s_mov_b32 s2, s0
    dd 0xbe830000    ; 08a3c: s_mov_b32 s3, s0
    dd 0x7e143a02    ; 08a40: v_mov_b64_e32 v[10:11], s[2:3]
    dd 0x7e103a00    ; 08a44: v_mov_b64_e32 v[8:9], s[0:1]
    dd 0xd6460000, 0x02310500    ; 08a48: v_lshl_add_u32 v0, v0, 2, 12
    dd 0xbf870091    ; 08a50: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x360000ff, 0x000000f0    ; 08a54: v_and_b32_e32 v0, 0xf0, v0
    dd 0xd6fa0000, 0x0401ff02, 0x000000d0    ; 08a5c: v_mad_nc_u64_u32 v[0:1], v2, 0xd0, v[0:1]
    dd 0xbf870091    ; 08a68: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x50000032    ; 08a6c: v_add_nc_u64_e32 v[0:1], s[50:51], v[0:1]
    dd 0x500000ff, 0x00000050    ; 08a70: v_add_nc_u64_e32 v[0:1], 0x50, v[0:1]
    dd 0xbf880f9f    ; 08a78: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850002    ; 08a7c: s_clause 0x2
    dd 0xee07407c, 0x02000000, 0xffffc000    ; 08a80: global_store_b128 v[0:1], v[4:7], off offset:-64
    dd 0xee07407c, 0x04000000, 0x00000000    ; 08a8c: global_store_b128 v[0:1], v[8:11], off
    dd 0xee07407c, 0x04000000, 0x00004000    ; 08a98: global_store_b128 v[0:1], v[8:11], off offset:64
    dd 0xbfc50000    ; 08aa4: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 08aa8: s_wait_alu depctr_vm_vsrc(0)
    dd 0x50000090    ; 08aac: v_add_nc_u64_e32 v[0:1], 16, v[0:1]
    dd 0x4a181884    ; 08ab0: v_add_nc_u32_e32 v12, 4, v12
    dd 0xbf8704a1    ; 08ab4: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x7c92188b    ; 08ab8: v_cmp_lt_u32_e32 vcc_lo, 11, v12
    dd 0x8c00006a    ; 08abc: s_or_b32 s0, vcc_lo, s0
    dd 0x917e007e    ; 08ac0: s_and_not1_b32 exec_lo, exec_lo, s0
    dd 0xbfa6ffec    ; 08ac4: s_cbranch_execnz 65516
    dd 0x8c7e047e    ; 08ac8: s_or_b32 exec_lo, exec_lo, s4
    dd 0xbf88ff83    ; 08acc: s_wait_alu depctr_vm_vsrc(0)
    dd 0x30042282    ; 08ad0: v_lshlrev_b32_e32 v2, 2, v17
    dd 0xbf870001    ; 08ad4: s_delay_alu instid0(VALU_DEP_1)
    dd 0x5000050e    ; 08ad8: v_add_nc_u64_e32 v[0:1], v[14:15], v[2:3]
    dd 0xbf880f9f    ; 08adc: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850002    ; 08ae0: s_clause 0x2
    dd 0xee06807c, 0x02000000, 0x00001000    ; 08ae4: global_store_b32 v[0:1], v4, off offset:16
    dd 0xee06807c, 0x06800000, 0x00005000    ; 08af0: global_store_b32 v[0:1], v13, off offset:80
    dd 0xee06807c, 0x08000000, 0x00009000    ; 08afc: global_store_b32 v[0:1], v16, off offset:144
    dd 0xbfb60003    ; 08b08: s_sendmsg sendmsg(MSG_DEALLOC_VGPRS)
    dd 0xbfb00000    ; 08b0c: s_endpgm
    dd 0xbe81007e    ; 08b10: s_mov_b32 s1, exec_lo
    dd 0x7d88000d    ; 08b14: v_cmpx_gt_i32_e32 s13, v0
    dd 0xbfa5011e    ; 08b18: s_cbranch_execz 286
    dd 0xa982ff32, 0x00000050    ; 08b1c: s_add_nc_u64 s[2:3], s[50:51], 0x50
    dd 0xbe840080    ; 08b24: s_mov_b32 s4, 0
    dd 0x7e0a0280    ; 08b28: v_mov_b32_e32 v5, 0
    dd 0xbe880080    ; 08b2c: s_mov_b32 s8, 0
    dd 0xbfa0001a    ; 08b30: s_branch 26
    dd 0x8c7e097e    ; 08b34: s_or_b32 exec_lo, exec_lo, s9
    dd 0xbf88ff83    ; 08b38: s_wait_alu depctr_vm_vsrc(0)
    dd 0x30080282    ; 08b3c: v_lshlrev_b32_e32 v4, 2, v1
    dd 0xbf870001    ; 08b40: s_delay_alu instid0(VALU_DEP_1)
    dd 0x5004090e    ; 08b44: v_add_nc_u64_e32 v[2:3], v[14:15], v[4:5]
    dd 0xbf880f9f    ; 08b48: s_wait_alu depctr_va_vdst(0)
    dd 0xee06807c, 0x03000000, 0x00001002    ; 08b4c: global_store_b32 v[2:3], v6, off offset:16
    dd 0xbfc00000    ; 08b58: s_wait_loadcnt 0x0
    dd 0xbf850001    ; 08b5c: s_clause 0x1
    dd 0xee06807c, 0x08000000, 0x00005002    ; 08b60: global_store_b32 v[2:3], v16, off offset:80
    dd 0xee06807c, 0x00000000, 0x00009002    ; 08b6c: global_store_b32 v[2:3], v0, off offset:144
    dd 0xbfc50000    ; 08b78: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 08b7c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a0000ff, 0x00000100    ; 08b80: v_add_nc_u32_e32 v0, 0x100, v0
    dd 0xbf8704a1    ; 08b88: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x7c86000d    ; 08b8c: v_cmp_le_i32_e32 vcc_lo, s13, v0
    dd 0x8c08086a    ; 08b90: s_or_b32 s8, vcc_lo, s8
    dd 0x917e087e    ; 08b94: s_and_not1_b32 exec_lo, exec_lo, s8
    dd 0xbfa500fe    ; 08b98: s_cbranch_execz 254
    dd 0xd72c0004, 0x02001900    ; 08b9c: v_mul_lo_u32 v4, v0, s12
    dd 0xbf88ff83    ; 08ba4: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e020305    ; 08ba8: v_mov_b32_e32 v1, v5
    dd 0xbf870191    ; 08bac: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x3e040082    ; 08bb0: v_lshlrev_b64_e32 v[2:3], 2, v[0:1]
    dd 0xcf555091, 0x00040095, 0x01000406    ; 08bb4: v_dual_lshrrev_b32 v6, 17, v4 :: v_dual_lshrrev_b32 v1, 21, v4
    dd 0xbf870002    ; 08bc0: s_delay_alu instid0(VALU_DEP_2)
    dd 0x5010042e    ; 08bc4: v_add_nc_u64_e32 v[8:9], s[46:47], v[2:3]
    dd 0x5014040a    ; 08bc8: v_add_nc_u64_e32 v[10:11], s[10:11], v[2:3]
    dd 0x50180430    ; 08bcc: v_add_nc_u64_e32 v[12:13], s[48:49], v[2:3]
    dd 0xbf880f9f    ; 08bd0: s_wait_alu depctr_va_vdst(0)
    dd 0xee05007c, 0x00000002, 0x00000008    ; 08bd4: global_load_b32 v2, v[8:9], off
    dd 0xee05007c, 0x00000004, 0x0000000a    ; 08be0: global_load_b32 v4, v[10:11], off
    dd 0xee05007c, 0x00000010, 0x0000000c    ; 08bec: global_load_b32 v16, v[12:13], off
    dd 0xbfc00002    ; 08bf8: s_wait_loadcnt 0x2
    dd 0x30060481    ; 08bfc: v_lshlrev_b32_e32 v3, 1, v2
    dd 0xbf870001    ; 08c00: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd60b0001, 0x040dff01, 0x00000300    ; 08c04: v_mad_u32_u24 v1, v1, 0x300, v3
    dd 0xbf881f8b    ; 08c10: s_wait_alu depctr_va_vdst(1) depctr_vm_vsrc(2)
    dd 0xbfc50002    ; 08c14: s_wait_xcnt 0x2
    dd 0xd8f0c600, 0x08000003    ; 08c18: ds_load_u16 v8, v3 offset:50688
    dd 0xbf880f9f    ; 08c20: s_wait_alu depctr_va_vdst(0)
    dd 0xd8f00000, 0x01000001    ; 08c24: ds_load_u16 v1, v1
    dd 0xbfc80100    ; 08c2c: s_wait_loadcnt_dscnt 0x100
    dd 0x4a0e0304    ; 08c30: v_add_nc_u32_e32 v7, v4, v1
    dd 0xbf88ff83    ; 08c34: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870091    ; 08c38: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf552084, 0x0007008f, 0x01400704    ; 08c3c: v_dual_lshrrev_b32 v4, 4, v7 :: v_dual_bitop2_b32 v1, 15, v7 bitop3:0x40
    dd 0x4a081104    ; 08c48: v_add_nc_u32_e32 v4, v4, v8
    dd 0xbf870001    ; 08c4c: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd6fa000e, 0x00c9ff04, 0x000000d0    ; 08c50: v_mad_nc_u64_u32 v[14:15], v4, 0xd0, s[50:51]
    dd 0xbe89007e    ; 08c5c: s_mov_b32 s9, exec_lo
    dd 0xbfc50000    ; 08c60: s_wait_xcnt 0x0
    dd 0x7d940280    ; 08c64: v_cmpx_eq_u32_e32 0, v1
    dd 0xbfa5ffb2    ; 08c68: s_cbranch_execz 65458
    dd 0xd8f0c000, 0x03000003    ; 08c6c: ds_load_u16 v3, v3 offset:49152
    dd 0xbfc60000    ; 08c74: s_wait_dscnt 0x0
    dd 0x4c140f03    ; 08c78: v_sub_nc_u32_e32 v10, v3, v7
    dd 0xbf870001    ; 08c7c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7c981490    ; 08c80: v_cmp_gt_u32_e32 vcc_lo, 16, v10
    dd 0xbf88ff83    ; 08c84: s_wait_alu depctr_vm_vsrc(0)
    dd 0x26061490    ; 08c88: v_min_u32_e32 v3, 16, v10
    dd 0xbf880f9f    ; 08c8c: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x01000000, 0x0000000e    ; 08c90: global_store_b128 v[14:15], v[2:5], off
    dd 0xbfc50000    ; 08c9c: s_wait_xcnt 0x0
    dd 0x8b7e6a7e    ; 08ca0: s_and_b32 exec_lo, exec_lo, vcc_lo
    dd 0xbfa5ffa3    ; 08ca4: s_cbranch_execz 65443
    dd 0xbf88ff83    ; 08ca8: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a040683    ; 08cac: v_add_nc_u32_e32 v2, 3, v3
    dd 0xbf8700a1    ; 08cb0: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x3616049c    ; 08cb4: v_and_b32_e32 v11, 28, v2
    dd 0xbe85007e    ; 08cb8: s_mov_b32 s5, exec_lo
    dd 0x7d98070b    ; 08cbc: v_cmpx_gt_u32_e32 v11, v3
    dd 0xbfa50020    ; 08cc0: s_cbranch_execz 32
    dd 0x4c0e070b    ; 08cc4: v_sub_nc_u32_e32 v7, v11, v3
    dd 0x7c981490    ; 08cc8: v_cmp_gt_u32_e32 vcc_lo, 16, v10
    dd 0xbe860080    ; 08ccc: s_mov_b32 s6, 0
    dd 0xca120105, 0x03021490    ; 08cd0: v_dual_mov_b32 v3, v5 :: v_dual_cndmask_b32 v2, 16, v10
    dd 0xbf870091    ; 08cd8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x30040482    ; 08cdc: v_lshlrev_b32_e32 v2, 2, v2
    dd 0xd6fa0002, 0x0409ff04, 0x000000d0    ; 08ce0: v_mad_nc_u64_u32 v[2:3], v4, 0xd0, v[2:3]
    dd 0xbf870001    ; 08cec: s_delay_alu instid0(VALU_DEP_1)
    dd 0x50040402    ; 08cf0: v_add_nc_u64_e32 v[2:3], s[2:3], v[2:3]
    dd 0xbf880f9f    ; 08cf4: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850002    ; 08cf8: s_clause 0x2
    dd 0xee06807c, 0x03000000, 0xffffc002    ; 08cfc: global_store_b32 v[2:3], v6, off offset:-64
    dd 0xee06807c, 0x02800000, 0x00000002    ; 08d08: global_store_b32 v[2:3], v5, off
    dd 0xee06807c, 0x02800000, 0x00004002    ; 08d14: global_store_b32 v[2:3], v5, off offset:64
    dd 0xbfc50000    ; 08d20: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 08d24: s_wait_alu depctr_vm_vsrc(0)
    dd 0x50040484    ; 08d28: v_add_nc_u64_e32 v[2:3], 4, v[2:3]
    dd 0x4a0e0ec1    ; 08d2c: v_add_nc_u32_e32 v7, -1, v7
    dd 0xbf8704a1    ; 08d30: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x7c940e80    ; 08d34: v_cmp_eq_u32_e32 vcc_lo, 0, v7
    dd 0x8c06066a    ; 08d38: s_or_b32 s6, vcc_lo, s6
    dd 0x917e067e    ; 08d3c: s_and_not1_b32 exec_lo, exec_lo, s6
    dd 0xbfa6ffec    ; 08d40: s_cbranch_execnz 65516
    dd 0x8c7e057e    ; 08d44: s_or_b32 exec_lo, exec_lo, s5
    dd 0x7c981690    ; 08d48: v_cmp_gt_u32_e32 vcc_lo, 16, v11
    dd 0x8b7e6a7e    ; 08d4c: s_and_b32 exec_lo, exec_lo, vcc_lo
    dd 0xbfa5ff78    ; 08d50: s_cbranch_execz 65400
    dd 0xca100106, 0x07080106    ; 08d54: v_dual_mov_b32 v7, v6 :: v_dual_mov_b32 v8, v6
    dd 0xcf210106, 0x000000c4, 0x11000b09    ; 08d5c: v_dual_mov_b32 v9, v6 :: v_dual_add_nc_u32 v17, -4, v11
    dd 0x7e060305    ; 08d68: v_mov_b32_e32 v3, v5
    dd 0x7c981490    ; 08d6c: v_cmp_gt_u32_e32 vcc_lo, 16, v10
    dd 0xbe850004    ; 08d70: s_mov_b32 s5, s4
    dd 0xbe860004    ; 08d74: s_mov_b32 s6, s4
    dd 0xbe870004    ; 08d78: s_mov_b32 s7, s4
    dd 0xbe8e0080    ; 08d7c: s_mov_b32 s14, 0
    dd 0x02041490    ; 08d80: v_cndmask_b32_e32 v2, 16, v10, vcc_lo
    dd 0x7e183a06    ; 08d84: v_mov_b64_e32 v[12:13], s[6:7]
    dd 0x7e143a04    ; 08d88: v_mov_b64_e32 v[10:11], s[4:5]
    dd 0xbf870093    ; 08d8c: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6460002, 0x02310502    ; 08d90: v_lshl_add_u32 v2, v2, 2, 12
    dd 0x360404ff, 0x000000f0    ; 08d98: v_and_b32_e32 v2, 0xf0, v2
    dd 0xbf870091    ; 08da0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6fa0002, 0x0409ff04, 0x000000d0    ; 08da4: v_mad_nc_u64_u32 v[2:3], v4, 0xd0, v[2:3]
    dd 0x50040402    ; 08db0: v_add_nc_u64_e32 v[2:3], s[2:3], v[2:3]
    dd 0xbf880f9f    ; 08db4: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850002    ; 08db8: s_clause 0x2
    dd 0xee07407c, 0x03000000, 0xffffc002    ; 08dbc: global_store_b128 v[2:3], v[6:9], off offset:-64
    dd 0xee07407c, 0x05000000, 0x00000002    ; 08dc8: global_store_b128 v[2:3], v[10:13], off
    dd 0xee07407c, 0x05000000, 0x00004002    ; 08dd4: global_store_b128 v[2:3], v[10:13], off offset:64
    dd 0xbfc50000    ; 08de0: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 08de4: s_wait_alu depctr_vm_vsrc(0)
    dd 0x50040490    ; 08de8: v_add_nc_u64_e32 v[2:3], 16, v[2:3]
    dd 0x4a222284    ; 08dec: v_add_nc_u32_e32 v17, 4, v17
    dd 0xbf8704a1    ; 08df0: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x7c92228b    ; 08df4: v_cmp_lt_u32_e32 vcc_lo, 11, v17
    dd 0x8c0e0e6a    ; 08df8: s_or_b32 s14, vcc_lo, s14
    dd 0x917e0e7e    ; 08dfc: s_and_not1_b32 exec_lo, exec_lo, s14
    dd 0xbfa6ffec    ; 08e00: s_cbranch_execnz 65516
    dd 0xbfa0ff4b    ; 08e04: s_branch 65355
    dd 0xbfc80000    ; 08e08: s_wait_loadcnt_dscnt 0x0
    dd 0xbe804ec1    ; 08e0c: s_barrier_signal -1
    dd 0xbf88ff83    ; 08e10: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf548084, 0x00000004, 0x00000002    ; 08e14: v_dual_lshrrev_b32 v2, 4, v0 :: v_dual_mov_b32 v0, s4
    dd 0xbf94ffff    ; 08e20: s_barrier_wait 0xffff
    dd 0xbf880f9f    ; 08e24: s_wait_alu depctr_va_vdst(0)
    dd 0xd8f0c2fe, 0x01000000    ; 08e28: ds_load_u16 v1, v0 offset:49918
    dd 0xbf88ff83    ; 08e30: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd8f0c5fe, 0x00000000    ; 08e34: ds_load_u16 v0, v0 offset:50686
    dd 0xbfc60000    ; 08e3c: s_wait_dscnt 0x0
    dd 0x4a100101    ; 08e40: v_add_nc_u32_e32 v8, v1, v0
    dd 0xbe82007e    ; 08e44: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 08e48: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d921102    ; 08e4c: v_cmpx_lt_u32_e32 v2, v8
    dd 0xbfa50052    ; 08e50: s_cbranch_execz 82
    dd 0x7c946c80    ; 08e54: v_cmp_eq_u32_e32 vcc_lo, 0, v54
    dd 0xca220080, 0x03046c82    ; 08e58: v_dual_mov_b32 v3, 0 :: v_dual_lshlrev_b32 v4, 2, v54
    dd 0xbe830080    ; 08e60: s_mov_b32 s3, 0
    dd 0xbf870001    ; 08e64: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7e0a0303    ; 08e68: v_mov_b32_e32 v5, v3
    dd 0xbfa0001b    ; 08e6c: s_branch 27
    dd 0x8c7e017e    ; 08e70: s_or_b32 exec_lo, exec_lo, s1
    dd 0xbfc60000    ; 08e74: s_wait_dscnt 0x0
    dd 0xd72c000b, 0x0202160c    ; 08e78: v_mul_lo_u32 v11, s12, v11
    dd 0xbf88ff83    ; 08e80: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870002    ; 08e84: s_delay_alu instid0(VALU_DEP_2)
    dd 0x50000906    ; 08e88: v_add_nc_u64_e32 v[0:1], v[6:7], v[4:5]
    dd 0x4a040490    ; 08e8c: v_add_nc_u32_e32 v2, 16, v2
    dd 0xbf881f9f    ; 08e90: s_wait_alu depctr_va_vdst(1)
    dd 0xbf850001    ; 08e94: s_clause 0x1
    dd 0xee06807c, 0x05000000, 0x00005000    ; 08e98: global_store_b32 v[0:1], v10, off offset:80
    dd 0xee06807c, 0x04800000, 0x00009000    ; 08ea4: global_store_b32 v[0:1], v9, off offset:144
    dd 0xd44e0001, 0x02021102    ; 08eb0: v_cmp_ge_u32_e64 s1, v2, v8
    dd 0x320c1691    ; 08eb8: v_lshrrev_b32_e32 v6, 17, v11
    dd 0x8c030301    ; 08ebc: s_or_b32 s3, s1, s3
    dd 0xbf880f9f    ; 08ec0: s_wait_alu depctr_va_vdst(0)
    dd 0xee06807c, 0x03000000, 0x00001000    ; 08ec4: global_store_b32 v[0:1], v6, off offset:16
    dd 0xbfc50000    ; 08ed0: s_wait_xcnt 0x0
    dd 0x917e037e    ; 08ed4: s_and_not1_b32 exec_lo, exec_lo, s3
    dd 0xbfa50030    ; 08ed8: s_cbranch_execz 48
    dd 0xbf88ff83    ; 08edc: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd72c0006, 0x02013902    ; 08ee0: v_mul_lo_u32 v6, v2, 28
    dd 0xca220080, 0x0a060482    ; 08ee8: v_dual_mov_b32 v10, 0 :: v_dual_lshlrev_b32 v7, 2, v2
    dd 0x7e120280    ; 08ef0: v_mov_b32_e32 v9, 0
    dd 0xbf881f9f    ; 08ef4: s_wait_alu depctr_va_vdst(1)
    dd 0xd8d86900, 0x00000007    ; 08ef8: ds_load_b32 v0, v7 offset:26880
    dd 0xbfc60000    ; 08f00: s_wait_dscnt 0x0
    dd 0x32020098    ; 08f04: v_lshrrev_b32_e32 v1, 24, v0
    dd 0xbf870091    ; 08f08: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd4490001, 0x02020336    ; 08f0c: v_cmp_lt_u32_e64 s1, v54, v1
    dd 0xd501000b, 0x00066c80    ; 08f14: v_cndmask_b32_e64 v11, 0, v54, s1
    dd 0xbf870091    ; 08f1c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x30161681    ; 08f20: v_lshlrev_b32_e32 v11, 1, v11
    dd 0xd6550006, 0x042e0d07    ; 08f24: v_add3_u32 v6, v7, v6, v11
    dd 0xbf880f9f    ; 08f2c: s_wait_alu depctr_va_vdst(0)
    dd 0xd8f03000, 0x0b000006    ; 08f30: ds_load_u16 v11, v6 offset:12288
    dd 0xbe842001    ; 08f38: s_and_saveexec_b32 s4, s1
    dd 0xbfa50007    ; 08f3c: s_cbranch_execz 7
    dd 0xbfc60000    ; 08f40: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 08f44: s_wait_alu depctr_vm_vsrc(0)
    dd 0xca22010b, 0x09061682    ; 08f48: v_dual_mov_b32 v9, v11 :: v_dual_lshlrev_b32 v6, 2, v11
    dd 0xbf880f9f    ; 08f50: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d87020, 0x0a000006    ; 08f54: ds_load_b32 v10, v6 offset:28704
    dd 0x8c7e047e    ; 08f5c: s_or_b32 exec_lo, exec_lo, s4
    dd 0xbf88ff83    ; 08f60: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd6fa0006, 0x00c9ff02, 0x000000d0    ; 08f64: v_mad_nc_u64_u32 v[6:7], v2, 0xd0, s[50:51]
    dd 0xbe81206a    ; 08f70: s_and_saveexec_b32 s1, vcc_lo
    dd 0xbfa5ffbe    ; 08f74: s_cbranch_execz 65470
    dd 0x360000ff, 0x00000fff    ; 08f78: v_and_b32_e32 v0, 0xfff, v0
    dd 0xbf880f9f    ; 08f80: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x00000000, 0x00000006    ; 08f84: global_store_b128 v[6:7], v[0:3], off
    dd 0xbfa0ffb7    ; 08f90: s_branch 65463
    dd 0x8c7e017e    ; 08f94: s_or_b32 exec_lo, exec_lo, s1
    dd 0xbfa00001    ; 08f98: s_branch 1
    dd 0x8c7e027e    ; 08f9c: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbe812000    ; 08fa0: s_and_saveexec_b32 s1, s0
    dd 0xbfa50006    ; 08fa4: s_cbranch_execz 6
    dd 0xbf88ff83    ; 08fa8: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e000280    ; 08fac: v_mov_b32_e32 v0, 0
    dd 0xbf880f9f    ; 08fb0: s_wait_alu depctr_va_vdst(0)
    dd 0xee06802c, 0x00080000, 0x00000000    ; 08fb4: global_store_b32 v0, v0, s[44:45] scope:SCOPE_DEV
    dd 0xbfb60003    ; 08fc0: s_sendmsg sendmsg(MSG_DEALLOC_VGPRS)
    dd 0xbfb00000    ; 08fc4: s_endpgm
