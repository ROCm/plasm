; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT
; Attention for all rows of a step with the rotation of the output in the same launch.
; LDS 152576 B, kernarg 184 B, code 14536 B. Layout: see arch/gfx1250/tools/co2plasm.py.
bits 64

; ---- kernel descriptor ----
    db 0x00, 0x54, 0x02, 0x00, 0x00, 0x00, 0x00, 0x00, 0xb8, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00
    db 0x00, 0x01, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00
    db 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x20, 0x07, 0x00, 0x00
    db 0x19, 0x00, 0x0f, 0xc0, 0x84, 0x01, 0x00, 0x00, 0x08, 0x04, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00
    times (256 - 64) db 0

; ---- code ----
    dd 0xb9800641, 0x00000001    ; 00000: s_setreg_imm32_b32 hwreg(HW_REG_WAVE_MODE, 25, 1), 1
    dd 0xbec00180    ; 00008: s_mov_b64 s[64:65], 0
    dd 0x7e000000    ; 0000c: v_nop
    dd 0xee174040, 0x00040000, 0x00000000    ; 00010: global_prefetch_b8 v0, s[64:65] scope:SCOPE_SE
    dd 0xb980081a, 0x00000002    ; 0001c: s_setreg_imm32_b32 hwreg(HW_REG_WAVE_SCHED_MODE, 0, 2), 2
    dd 0xbeba0100    ; 00024: s_mov_b64 s[58:59], s[0:1]
    dd 0xbf850002    ; 00028: s_clause 0x2
    dd 0xf4108100, 0xf8000000    ; 0002c: s_load_b512 s[4:19], s[0:1], 0x0 nv
    dd 0xf4106900, 0xf8000040    ; 00034: s_load_b256 s[36:43], s[0:1], 0x40 nv
    dd 0xf410a700, 0xf8000074    ; 0003c: s_load_b96 s[28:30], s[0:1], 0x74 nv
    dd 0xbfc50000    ; 00044: s_wait_xcnt 0x0
    dd 0x9301ff72, 0x0004000c    ; 00048: s_bfe_u32 s1, ttmp6, 0x4000c
    dd 0x9302ff72, 0x00040010    ; 00050: s_bfe_u32 s2, ttmp6, 0x40010
    dd 0xf410501d, 0xf8000064    ; 00058: s_load_b128 s[64:67], s[58:59], 0x64 nv
    dd 0x81018101    ; 00060: s_add_co_i32 s1, s1, 1
    dd 0x81028102    ; 00064: s_add_co_i32 s2, s2, 1
    dd 0x8b008f72    ; 00068: s_and_b32 s0, ttmp6, 15
    dd 0x9303ff72, 0x00040004    ; 0006c: s_bfe_u32 s3, ttmp6, 0x40004
    dd 0x96010175    ; 00074: s_mul_i32 s1, ttmp9, s1
    dd 0x96020273    ; 00078: s_mul_i32 s2, ttmp7, s2
    dd 0xb895199c    ; 0007c: s_getreg_b32 s21, hwreg(HW_REG_IB_STS2, 6, 4)
    dd 0x81000100    ; 00080: s_add_co_i32 s0, s0, s1
    dd 0x81030203    ; 00084: s_add_co_i32 s3, s3, s2
    dd 0xbf068015    ; 00088: s_cmp_eq_u32 s21, 0
    dd 0xbe9b0080    ; 0008c: s_mov_b32 s27, 0
    dd 0x98380075    ; 00090: s_cselect_b32 s56, ttmp9, s0
    dd 0x98000373    ; 00094: s_cselect_b32 s0, ttmp7, s3
    dd 0x86399f38    ; 00098: s_ashr_i32 s57, s56, 31
    dd 0x84028400    ; 0009c: s_lshl_b32 s2, s0, 4
    dd 0x7e000500    ; 000a0: v_readfirstlane_b32 s0, v0
    dd 0xbfc70000    ; 000a4: s_wait_kmcnt 0x0
    dd 0x86179f1c    ; 000a8: s_ashr_i32 s23, s28, 31
    dd 0xbe96001c    ; 000ac: s_mov_b32 s22, s28
    dd 0xb0300200    ; 000b0: s_movk_i32 s48, 0x200
    dd 0x86019f43    ; 000b4: s_ashr_i32 s1, s67, 31
    dd 0x853c8500    ; 000b8: s_lshr_b32 s60, s0, 5
    dd 0x80951b30    ; 000bc: s_sub_co_u32 s21, s48, s27
    dd 0x9600ff3c, 0x00000840    ; 000c0: s_mul_i32 s0, s60, 0x840
    dd 0x879a023c    ; 000c8: s_lshl2_add_u32 s26, s60, s2
    dd 0x812dff00, 0x00023300    ; 000cc: s_add_co_i32 s45, s0, 0x23300
    dd 0xbe800043    ; 000d4: s_mov_b32 s0, s67
    dd 0xaaae1a16    ; 000d8: s_mul_u64 s[46:47], s[22:23], s[26:27]
    dd 0xaa803800    ; 000dc: s_mul_u64 s[0:1], s[0:1], s[56:57]
    dd 0x809f1a40    ; 000e0: s_sub_co_u32 s31, s64, s26
    dd 0xa9800004    ; 000e4: s_add_nc_u64 s[0:1], s[4:5], s[0:1]
    dd 0x8a33801f    ; 000e8: s_max_i32 s51, s31, 0
    dd 0xa9ae002e    ; 000ec: s_add_nc_u64 s[46:47], s[46:47], s[0:1]
    dd 0x85019033    ; 000f0: s_lshr_b32 s1, s51, 16
    dd 0x8b00ff2f, 0x01ffffff    ; 000f4: s_and_b32 s0, s47, 0x1ffffff
    dd 0x8a328015    ; 000fc: s_max_i32 s50, s21, 0
    dd 0x8b1aff17, 0x0000ffff    ; 00100: s_and_b32 s26, s23, 0xffff
    dd 0x85969032    ; 00108: s_lshr_b64 s[22:23], s[50:51], 16
    dd 0x84038240    ; 0010c: s_lshl_b32 s3, s64, 2
    dd 0x37fc008f    ; 00110: v_and_b32_e32 v254, 15, v0
    dd 0x84159032    ; 00114: s_lshl_b32 s21, s50, 16
    dd 0x8c2fff00, 0x80000000    ; 00118: s_or_b32 s47, s0, 0x80000000
    dd 0x8c17ff01, 0x02000000    ; 00120: s_or_b32 s23, s1, 0x2000000
    dd 0xbf108010    ; 00128: s_cmp_eq_u64 s[16:17], 0
    dd 0x3805fc02    ; 0012c: v_or_b32_e32 v2, s2, v254
    dd 0x983d80c1    ; 00130: s_cselect_b32 s61, -1, 0
    dd 0xbeac0081    ; 00134: s_mov_b32 s44, 1
    dd 0x8b007e3d    ; 00138: s_and_b32 s0, s61, exec_lo
    dd 0xbe980084    ; 0013c: s_mov_b32 s24, 4
    dd 0xbe9400ff, 0x07900000    ; 00140: s_mov_b32 s20, 0x7900000
    dd 0xbe99001c    ; 00148: s_mov_b32 s25, s28
    dd 0x98000380    ; 0014c: s_cselect_b32 s0, 0, s3
    dd 0x84848238    ; 00150: s_lshl_b64 s[4:5], s[56:57], 2
    dd 0xd0710001, 0x7c080000, 0x7c7c142c    ; 00154: tensor_load_to_lds s[44:47], s[20:27] scope:SCOPE_DEV
    dd 0x7e000000    ; 00160: v_nop
    dd 0x851a8700    ; 00164: s_lshr_b32 s26, s0, 7
    dd 0x84239900    ; 00168: s_lshl_b32 s35, s0, 25
    dd 0xa9800424    ; 0016c: s_add_nc_u64 s[0:1], s[36:37], s[4:5]
    dd 0xbf860040    ; 00170: s_set_vgpr_msb 64
    dd 0xd7610000, 0x02010004    ; 00174: v_writelane_b32 v0 /*v256*/, s4, 0
    dd 0xbf864000    ; 0017c: s_set_vgpr_msb 0x4000
    dd 0xcf452082, 0x0002009f, 0x01400002    ; 00180: v_dual_lshlrev_b32 v2, 2, v2 :: v_dual_bitop2_b32 v1, 31, v0 bitop3:0x40
    dd 0xbea2001b    ; 0018c: s_mov_b32 s34, s27
    dd 0xa9980428    ; 00190: s_add_nc_u64 s[24:25], s[40:41], s[4:5]
    dd 0xbf860040    ; 00194: s_set_vgpr_msb 64
    dd 0xd7610000, 0x02010205    ; 00198: v_writelane_b32 v0 /*v256*/, s5, 1
    dd 0xf4002100, 0xf8000000    ; 001a0: s_load_b64 s[4:5], s[0:1], 0x0
    dd 0xf400258c, 0xf8000000    ; 001a8: s_load_b64 s[22:23], s[24:25], 0x0
    dd 0xbfc50000    ; 001b0: s_wait_xcnt 0x0
    dd 0x8c982210    ; 001b4: s_or_b64 s[24:25], s[16:17], s[34:35]
    dd 0xbeb10090    ; 001b8: s_mov_b32 s49, 16
    dd 0xbf881f9f    ; 001bc: s_wait_alu depctr_va_vdst(1)
    dd 0xbf864000    ; 001c0: s_set_vgpr_msb 0x4000
    dd 0xc405007c, 0x408030ff, 0x00000002    ; 001c4: buffer_load_b32 v255, v2, s[24:27], null offen
    dd 0xbfc70000    ; 001d0: s_wait_kmcnt 0x0
    dd 0x81e80405    ; 001d4: s_sub_co_i32 s104, s5, s4
    dd 0x81eb1617    ; 001d8: s_sub_co_i32 vcc_hi, s23, s22
    dd 0x8100bf68    ; 001dc: s_add_co_i32 s0, s104, 63
    dd 0x8101bf6b    ; 001e0: s_add_co_i32 s1, vcc_hi, 63
    dd 0x86039f00    ; 001e4: s_ashr_i32 s3, s0, 31
    dd 0x86059f01    ; 001e8: s_ashr_i32 s5, s1, 31
    dd 0x85039a03    ; 001ec: s_lshr_b32 s3, s3, 26
    dd 0x85059a05    ; 001f0: s_lshr_b32 s5, s5, 26
    dd 0x81000300    ; 001f4: s_add_co_i32 s0, s0, s3
    dd 0x81010501    ; 001f8: s_add_co_i32 s1, s1, s5
    dd 0x86218600    ; 001fc: s_ashr_i32 s33, s0, 6
    dd 0x86008601    ; 00200: s_ashr_i32 s0, s1, 6
    dd 0xbf870499    ; 00204: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x813e2100    ; 00208: s_add_co_i32 s62, s0, s33
    dd 0xbf04813e    ; 0020c: s_cmp_lt_i32 s62, 1
    dd 0xbfa2014c    ; 00210: s_cbranch_scc1 332
    dd 0x86059f04    ; 00214: s_ashr_i32 s5, s4, 31
    dd 0x86119f1d    ; 00218: s_ashr_i32 s17, s29, 31
    dd 0x84848204    ; 0021c: s_lshl_b64 s[4:5], s[4:5], 2
    dd 0xbe90001d    ; 00220: s_mov_b32 s16, s29
    dd 0xbf88ff83    ; 00224: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd72c0002, 0x0203fc1e    ; 00228: v_mul_lo_u32 v2, s30, v254
    dd 0x86039f02    ; 00230: s_ashr_i32 s3, s2, 31
    dd 0x861f9f1e    ; 00234: s_ashr_i32 s31, s30, 31
    dd 0x81810240    ; 00238: s_sub_co_i32 s1, s64, s2
    dd 0x84199b68    ; 0023c: s_lshl_b32 s25, s104, 27
    dd 0xa9840426    ; 00240: s_add_nc_u64 s[4:5], s[38:39], s[4:5]
    dd 0xaaa43810    ; 00244: s_mul_u64 s[36:37], s[16:17], s[56:57]
    dd 0xbe98001b    ; 00248: s_mov_b32 s24, s27
    dd 0xaa82021e    ; 0024c: s_mul_u64 s[2:3], s[30:31], s[2:3]
    dd 0x9601011e    ; 00250: s_mul_i32 s1, s30, s1
    dd 0x8c901804    ; 00254: s_or_b64 s[16:17], s[4:5], s[24:25]
    dd 0xa9842406    ; 00258: s_add_nc_u64 s[4:5], s[6:7], s[36:37]
    dd 0x841f9901    ; 0025c: s_lshl_b32 s31, s1, 25
    dd 0xbe9e001b    ; 00260: s_mov_b32 s30, s27
    dd 0xa9820204    ; 00264: s_add_nc_u64 s[2:3], s[4:5], s[2:3]
    dd 0x851a8701    ; 00268: s_lshr_b32 s26, s1, 7
    dd 0x8c981e02    ; 0026c: s_or_b64 s[24:25], s[2:3], s[30:31]
    dd 0x86179f16    ; 00270: s_ashr_i32 s23, s22, 31
    dd 0xbf880f9f    ; 00274: s_wait_alu depctr_va_vdst(0)
    dd 0xc405c07c, 0x408030fa, 0x00000002    ; 00278: buffer_load_b128 v[250:253], v2, s[24:27], null offen
    dd 0x84968216    ; 00284: s_lshl_b64 s[22:23], s[22:23], 2
    dd 0x7e020500    ; 00288: v_readfirstlane_b32 s1, v0
    dd 0xa996162a    ; 0028c: s_add_nc_u64 s[22:23], s[42:43], s[22:23]
    dd 0xf4104a1d, 0xf8000088    ; 00290: s_load_b128 s[40:43], s[58:59], 0x88 nv
    dd 0x84239b6b    ; 00298: s_lshl_b32 s35, vcc_hi, 27
    dd 0xbea2001b    ; 0029c: s_mov_b32 s34, s27
    dd 0x85028501    ; 002a0: s_lshr_b32 s2, s1, 5
    dd 0x9300ff68, 0x00190005    ; 002a4: s_bfe_u32 s0, s104, 0x190005
    dd 0x845c8802    ; 002ac: s_lshl_b32 s92, s2, 8
    dd 0x935dff6b, 0x00190005    ; 002b0: s_bfe_u32 s93, vcc_hi, 0x190005
    dd 0x8ca22216    ; 002b8: s_or_b64 s[34:35], s[22:23], s[34:35]
    dd 0x845e8402    ; 002bc: s_lshl_b32 s94, s2, 4
    dd 0x815cff5c, 0x00008400    ; 002c0: s_add_co_i32 s92, s92, 0x8400
    dd 0xbf028068    ; 002c8: s_cmp_gt_i32 s104, 0
    dd 0xbee000ff, 0xc0000001    ; 002cc: s_mov_b32 s96, 0xc0000001
    dd 0x98620c08    ; 002d4: s_cselect_b32 s98, s8, s12
    dd 0x98080f0b    ; 002d8: s_cselect_b32 s8, s11, s15
    dd 0x98660e0a    ; 002dc: s_cselect_b32 s102, s10, s14
    dd 0x98010d09    ; 002e0: s_cselect_b32 s1, s9, s13
    dd 0x981f4241    ; 002e4: s_cselect_b32 s31, s65, s66
    dd 0x98065d00    ; 002e8: s_cselect_b32 s6, s0, s93
    dd 0x98078080    ; 002ec: s_cselect_b32 s7, 0, 0
    dd 0x98042210    ; 002f0: s_cselect_b32 s4, s16, s34
    dd 0xbfc70000    ; 002f4: s_wait_kmcnt 0x0
    dd 0xbe8a012a    ; 002f8: s_mov_b64 s[10:11], s[42:43]
    dd 0xbf860040    ; 002fc: s_set_vgpr_msb 64
    dd 0xd7610000, 0x02010408    ; 00300: v_writelane_b32 v0 /*v256*/, s8, 2
    dd 0x98052311    ; 00308: s_cselect_b32 s5, s17, s35
    dd 0x98342180    ; 0030c: s_cselect_b32 s52, 0, s33
    dd 0x98036b68    ; 00310: s_cselect_b32 s3, s104, vcc_hi
    dd 0x98192a28    ; 00314: s_cselect_b32 s25, s40, s42
    dd 0xd7610000, 0x02010609    ; 00318: v_writelane_b32 v0 /*v256*/, s9, 3
    dd 0x98592b29    ; 00320: s_cselect_b32 s89, s41, s43
    dd 0x819e5e03    ; 00324: s_sub_co_i32 s30, s3, s94
    dd 0xbe980088    ; 00328: s_mov_b32 s24, 8
    dd 0xbe9c00c1    ; 0032c: s_mov_b32 s28, -1
    dd 0xd7610000, 0x0201080a    ; 00330: v_writelane_b32 v0 /*v256*/, s10, 4
    dd 0xbed4001b    ; 00338: s_mov_b32 s84, s27
    dd 0xbedb001b    ; 0033c: s_mov_b32 s91, s27
    dd 0xbee40060    ; 00340: s_mov_b32 s100, s96
    dd 0xbed80018    ; 00344: s_mov_b32 s88, s24
    dd 0xd7610000, 0x02010a0b    ; 00348: v_writelane_b32 v0 /*v256*/, s11, 5
    dd 0x8b09ff01, 0x01ffffff    ; 00350: s_and_b32 s9, s1, 0x1ffffff
    dd 0x8b08ff08, 0x01ffffff    ; 00358: s_and_b32 s8, s8, 0x1ffffff
    dd 0x8c63ff09, 0x80000000    ; 00360: s_or_b32 s99, s9, 0x80000000
    dd 0x86099f19    ; 00368: s_ashr_i32 s9, s25, 31
    dd 0x8c67ff08, 0x80000000    ; 0036c: s_or_b32 s103, s8, 0x80000000
    dd 0x86089f59    ; 00374: s_ashr_i32 s8, s89, 31
    dd 0x840b8634    ; 00378: s_lshl_b32 s11, s52, 6
    dd 0x8b1aff09, 0x0000ffff    ; 0037c: s_and_b32 s26, s9, 0xffff
    dd 0x8b5aff08, 0x0000ffff    ; 00384: s_and_b32 s90, s8, 0xffff
    dd 0x80891b1f    ; 0038c: s_sub_co_u32 s9, s31, s27
    dd 0x80881b30    ; 00390: s_sub_co_u32 s8, s48, s27
    dd 0x84018602    ; 00394: s_lshl_b32 s1, s2, 6
    dd 0x840a8834    ; 00398: s_lshl_b32 s10, s52, 8
    dd 0x8a088008    ; 0039c: s_max_i32 s8, s8, 0
    dd 0x8a098009    ; 003a0: s_max_i32 s9, s9, 0
    dd 0x851d9009    ; 003a4: s_lshr_b32 s29, s9, 16
    dd 0x811e0b1e    ; 003a8: s_add_co_i32 s30, s30, s11
    dd 0x808b1b31    ; 003ac: s_sub_co_u32 s11, s49, s27
    dd 0x84159008    ; 003b0: s_lshl_b32 s21, s8, 16
    dd 0x85969008    ; 003b4: s_lshr_b64 s[22:23], s[8:9], 16
    dd 0x8a08800b    ; 003b8: s_max_i32 s8, s11, 0
    dd 0x85d69008    ; 003bc: s_lshr_b64 s[86:87], s[8:9], 16
    dd 0x818a0a01    ; 003c0: s_sub_co_i32 s10, s1, s10
    dd 0x84559008    ; 003c4: s_lshl_b32 s85, s8, 16
    dd 0x8c17ff1d, 0x02000000    ; 003c8: s_or_b32 s23, s29, 0x2000000
    dd 0x8c57ff1d, 0x00100000    ; 003d0: s_or_b32 s87, s29, 0x100000
    dd 0x965fff02, 0x00002100    ; 003d8: s_mul_i32 s95, s2, 0x2100
    dd 0xbf028f1e    ; 003e0: s_cmp_gt_i32 s30, 15
    dd 0xf4128902, 0x14000000    ; 003e4: s_buffer_load_b512 s[36:51], s[4:7], s10 offset:0x0 nv
    dd 0xbfc70000    ; 003ec: s_wait_kmcnt 0x0
    dd 0xbf864000    ; 003f0: s_set_vgpr_msb 0x4000
    dd 0xbfa1001e    ; 003f4: s_cbranch_scc0 30
    dd 0xbee1005f    ; 003f8: s_mov_b32 s97, s95
    dd 0xbe840164    ; 003fc: s_mov_b64 s[4:5], s[100:101]
    dd 0xbe860166    ; 00400: s_mov_b64 s[6:7], s[102:103]
    dd 0xbe840060    ; 00404: s_mov_b32 s4, s96
    dd 0xbe85005c    ; 00408: s_mov_b32 s5, s92
    dd 0xbfcb000a    ; 0040c: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x28241460    ; 00410: tensor_load_to_lds s[96:99], s[20:27], s[36:39], s[40:43]
    dd 0x7e000000    ; 0041c: v_nop
    dd 0x8161ff5f, 0x00001080    ; 00420: s_add_co_i32 s97, s95, 0x1080
    dd 0xbfcb000a    ; 00428: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x28245404    ; 0042c: tensor_load_to_lds s[4:7], s[84:91], s[36:39], s[40:43]
    dd 0x7e000000    ; 00438: v_nop
    dd 0x8105ff5c, 0x00000080    ; 0043c: s_add_co_i32 s5, s92, 0x80
    dd 0xbfcb000a    ; 00444: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x302c1460    ; 00448: tensor_load_to_lds s[96:99], s[20:27], s[44:47], s[48:51]
    dd 0x7e000000    ; 00454: v_nop
    dd 0xbfcb000a    ; 00458: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x302c5404    ; 0045c: tensor_load_to_lds s[4:7], s[84:91], s[44:47], s[48:51]
    dd 0x7e000000    ; 00468: v_nop
    dd 0xbe9c0080    ; 0046c: s_mov_b32 s28, 0
    dd 0xbf8704a9    ; 00470: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x8b047e1c    ; 00474: s_and_b32 s4, s28, exec_lo
    dd 0x98048081    ; 00478: s_cselect_b32 s4, 1, 0
    dd 0xbf078104    ; 0047c: s_cmp_lg_u32 s4, 1
    dd 0xbfa20040    ; 00480: s_cbranch_scc1 64
    dd 0xbf02801e    ; 00484: s_cmp_gt_i32 s30, 0
    dd 0xbe9c00ff, 0xc0000001    ; 00488: s_mov_b32 s28, 0xc0000001
    dd 0x98241f24    ; 00490: s_cselect_b32 s36, s36, s31
    dd 0xbf02811e    ; 00494: s_cmp_gt_i32 s30, 1
    dd 0xbe880160    ; 00498: s_mov_b64 s[8:9], s[96:97]
    dd 0x98251f25    ; 0049c: s_cselect_b32 s37, s37, s31
    dd 0xbf02821e    ; 004a0: s_cmp_gt_i32 s30, 2
    dd 0xbe8a0162    ; 004a4: s_mov_b64 s[10:11], s[98:99]
    dd 0x98261f26    ; 004a8: s_cselect_b32 s38, s38, s31
    dd 0xbf02831e    ; 004ac: s_cmp_gt_i32 s30, 3
    dd 0xbe840164    ; 004b0: s_mov_b64 s[4:5], s[100:101]
    dd 0x98271f27    ; 004b4: s_cselect_b32 s39, s39, s31
    dd 0xbf02841e    ; 004b8: s_cmp_gt_i32 s30, 4
    dd 0xbe89005f    ; 004bc: s_mov_b32 s9, s95
    dd 0x98281f28    ; 004c0: s_cselect_b32 s40, s40, s31
    dd 0xbf02851e    ; 004c4: s_cmp_gt_i32 s30, 5
    dd 0xbe88001c    ; 004c8: s_mov_b32 s8, s28
    dd 0x98291f29    ; 004cc: s_cselect_b32 s41, s41, s31
    dd 0xbf02861e    ; 004d0: s_cmp_gt_i32 s30, 6
    dd 0xbe860166    ; 004d4: s_mov_b64 s[6:7], s[102:103]
    dd 0x982a1f2a    ; 004d8: s_cselect_b32 s42, s42, s31
    dd 0xbf02871e    ; 004dc: s_cmp_gt_i32 s30, 7
    dd 0xbe85005c    ; 004e0: s_mov_b32 s5, s92
    dd 0x982b1f2b    ; 004e4: s_cselect_b32 s43, s43, s31
    dd 0xbe84001c    ; 004e8: s_mov_b32 s4, s28
    dd 0xbf02881e    ; 004ec: s_cmp_gt_i32 s30, 8
    dd 0xbfcb000a    ; 004f0: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x28241408    ; 004f4: tensor_load_to_lds s[8:11], s[20:27], s[36:39], s[40:43]
    dd 0x7e000000    ; 00500: v_nop
    dd 0xbfcb000a    ; 00504: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x28245404    ; 00508: tensor_load_to_lds s[4:7], s[84:91], s[36:39], s[40:43]
    dd 0x7e000000    ; 00514: v_nop
    dd 0x98241f2c    ; 00518: s_cselect_b32 s36, s44, s31
    dd 0xbf02891e    ; 0051c: s_cmp_gt_i32 s30, 9
    dd 0x98251f2d    ; 00520: s_cselect_b32 s37, s45, s31
    dd 0xbf028a1e    ; 00524: s_cmp_gt_i32 s30, 10
    dd 0x98261f2e    ; 00528: s_cselect_b32 s38, s46, s31
    dd 0xbf028b1e    ; 0052c: s_cmp_gt_i32 s30, 11
    dd 0x98271f2f    ; 00530: s_cselect_b32 s39, s47, s31
    dd 0xbf028c1e    ; 00534: s_cmp_gt_i32 s30, 12
    dd 0x981c1f30    ; 00538: s_cselect_b32 s28, s48, s31
    dd 0xbf028d1e    ; 0053c: s_cmp_gt_i32 s30, 13
    dd 0x981d1f31    ; 00540: s_cselect_b32 s29, s49, s31
    dd 0xbf068f1e    ; 00544: s_cmp_eq_u32 s30, 15
    dd 0x981e1f32    ; 00548: s_cselect_b32 s30, s50, s31
    dd 0x8109ff5f, 0x00001080    ; 0054c: s_add_co_i32 s9, s95, 0x1080
    dd 0x8105ff5c, 0x00000080    ; 00554: s_add_co_i32 s5, s92, 0x80
    dd 0xbfcb000a    ; 0055c: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x1c241408    ; 00560: tensor_load_to_lds s[8:11], s[20:27], s[36:39], s[28:31]
    dd 0x7e000000    ; 0056c: v_nop
    dd 0xbfcb000a    ; 00570: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x1c245404    ; 00574: tensor_load_to_lds s[4:7], s[84:91], s[36:39], s[28:31]
    dd 0x7e000000    ; 00580: v_nop
    dd 0xbf02c068    ; 00584: s_cmp_gt_i32 s104, 64
    dd 0x1695fcff, 0x00000210    ; 00588: v_mul_u32_u24_e32 v74, 0x210, v254
    dd 0x981880c1    ; 00590: s_cselect_b32 s24, -1, 0
    dd 0x36960090    ; 00594: v_and_b32_e32 v75, 16, v0
    dd 0x8b047e18    ; 00598: s_and_b32 s4, s24, exec_lo
    dd 0x981b2180    ; 0059c: s_cselect_b32 s27, 0, s33
    dd 0x980b8080    ; 005a0: s_cselect_b32 s11, 0, 0
    dd 0x980a5d00    ; 005a4: s_cselect_b32 s10, s0, s93
    dd 0x98092311    ; 005a8: s_cselect_b32 s9, s17, s35
    dd 0x98082210    ; 005ac: s_cselect_b32 s8, s16, s34
    dd 0x8406881b    ; 005b0: s_lshl_b32 s6, s27, 8
    dd 0xbf88ff83    ; 005b4: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd6550002, 0x03fe974a, 0x00023300    ; 005b8: v_add3_u32 v2, v74, v75, 0x23300
    dd 0x81860601    ; 005c4: s_sub_co_i32 s6, s1, s6
    dd 0x8104c168    ; 005c8: s_add_co_i32 s4, s104, -1
    dd 0xb7860100    ; 005cc: s_addk_co_i32 s6, 0x100
    dd 0xf4128904, 0x0c000000    ; 005d0: s_buffer_load_b512 s[36:51], s[8:11], s6 offset:0x0 nv
    dd 0xbfcb0004    ; 005d8: s_wait_tensorcnt 0x4
    dd 0xbe804ec1    ; 005dc: s_barrier_signal -1
    dd 0xbed40080    ; 005e0: s_mov_b32 s84, 0
    dd 0xbed80088    ; 005e4: s_mov_b32 s88, 8
    dd 0xbe850090    ; 005e8: s_mov_b32 s5, 16
    dd 0xbe9c00c1    ; 005ec: s_mov_b32 s28, -1
    dd 0xbf08bf04    ; 005f0: s_cmp_gt_u32 s4, 63
    dd 0xbf94ffff    ; 005f4: s_barrier_wait 0xffff
    dd 0xbf880f9f    ; 005f8: s_wait_alu depctr_va_vdst(0)
    dd 0xbf860040    ; 005fc: s_set_vgpr_msb 64
    dd 0xdbfc0000, 0x62000002    ; 00600: ds_load_b128 v[98:101] /*v[354:357]*/, v2
    dd 0xdbfc0020, 0x66000002    ; 00608: ds_load_b128 v[102:105] /*v[358:361]*/, v2 offset:32
    dd 0xdbfc0040, 0x6a000002    ; 00610: ds_load_b128 v[106:109] /*v[362:365]*/, v2 offset:64
    dd 0xdbfc0060, 0x6e000002    ; 00618: ds_load_b128 v[110:113] /*v[366:369]*/, v2 offset:96
    dd 0xbf864000    ; 00620: s_set_vgpr_msb 0x4000
    dd 0xdbfc0080, 0x52000002    ; 00624: ds_load_b128 v[82:85], v2 offset:128
    dd 0xdbfc00a0, 0x56000002    ; 0062c: ds_load_b128 v[86:89], v2 offset:160
    dd 0xdbfc00c0, 0x5a000002    ; 00634: ds_load_b128 v[90:93], v2 offset:192
    dd 0xdbfc00e0, 0x5e000002    ; 0063c: ds_load_b128 v[94:97], v2 offset:224
    dd 0xdbfc0100, 0x62000002    ; 00644: ds_load_b128 v[98:101], v2 offset:256
    dd 0xdbfc0120, 0x66000002    ; 0064c: ds_load_b128 v[102:105], v2 offset:288
    dd 0xdbfc0140, 0x6a000002    ; 00654: ds_load_b128 v[106:109], v2 offset:320
    dd 0xdbfc0160, 0x6e000002    ; 0065c: ds_load_b128 v[110:113], v2 offset:352
    dd 0xdbfc0180, 0x72000002    ; 00664: ds_load_b128 v[114:117], v2 offset:384
    dd 0xdbfc01a0, 0x76000002    ; 0066c: ds_load_b128 v[118:121], v2 offset:416
    dd 0xdbfc01c0, 0x7a000002    ; 00674: ds_load_b128 v[122:125], v2 offset:448
    dd 0xdbfc01e0, 0x7e000002    ; 0067c: ds_load_b128 v[126:129], v2 offset:480
    dd 0xbfc70000    ; 00684: s_wait_kmcnt 0x0
    dd 0xbfa20077    ; 00688: s_cbranch_scc1 119
    dd 0xf410451d, 0xf8000088    ; 0068c: s_load_b128 s[20:23], s[58:59], 0x88 nv
    dd 0x8b06ff0d, 0x01ffffff    ; 00694: s_and_b32 s6, s13, 0x1ffffff
    dd 0x8b0aff0f, 0x01ffffff    ; 0069c: s_and_b32 s10, s15, 0x1ffffff
    dd 0xbe8400ff, 0xc0000001    ; 006a4: s_mov_b32 s4, 0xc0000001
    dd 0xb0080200    ; 006ac: s_movk_i32 s8, 0x200
    dd 0x8c07ff06, 0x80000000    ; 006b0: s_or_b32 s7, s6, 0x80000000
    dd 0x8c0bff0a, 0x80000000    ; 006b8: s_or_b32 s11, s10, 0x80000000
    dd 0x80855405    ; 006c0: s_sub_co_u32 s5, s5, s84
    dd 0xbe86000c    ; 006c4: s_mov_b32 s6, s12
    dd 0xbe8a000e    ; 006c8: s_mov_b32 s10, s14
    dd 0xbe9f0042    ; 006cc: s_mov_b32 s31, s66
    dd 0xbee6000e    ; 006d0: s_mov_b32 s102, s14
    dd 0xbee2000c    ; 006d4: s_mov_b32 s98, s12
    dd 0xbee7000b    ; 006d8: s_mov_b32 s103, s11
    dd 0xbee30007    ; 006dc: s_mov_b32 s99, s7
    dd 0xbfc70000    ; 006e0: s_wait_kmcnt 0x0
    dd 0x86099f16    ; 006e4: s_ashr_i32 s9, s22, 31
    dd 0x86149f17    ; 006e8: s_ashr_i32 s20, s23, 31
    dd 0x8b1aff09, 0x0000ffff    ; 006ec: s_and_b32 s26, s9, 0xffff
    dd 0x80895442    ; 006f4: s_sub_co_u32 s9, s66, s84
    dd 0x8b5aff14, 0x0000ffff    ; 006f8: s_and_b32 s90, s20, 0xffff
    dd 0x8a378009    ; 00700: s_max_i32 s55, s9, 0
    dd 0x85099037    ; 00704: s_lshr_b32 s9, s55, 16
    dd 0x80945408    ; 00708: s_sub_co_u32 s20, s8, s84
    dd 0x8a368014    ; 0070c: s_max_i32 s54, s20, 0
    dd 0xbe990016    ; 00710: s_mov_b32 s25, s22
    dd 0xbed90017    ; 00714: s_mov_b32 s89, s23
    dd 0x84159036    ; 00718: s_lshl_b32 s21, s54, 16
    dd 0x85969036    ; 0071c: s_lshr_b64 s[22:23], s[54:55], 16
    dd 0x8a368005    ; 00720: s_max_i32 s54, s5, 0
    dd 0x85d69036    ; 00724: s_lshr_b64 s[86:87], s[54:55], 16
    dd 0xbe880004    ; 00728: s_mov_b32 s8, s4
    dd 0x8c17ff09, 0x02000000    ; 0072c: s_or_b32 s23, s9, 0x2000000
    dd 0x84559036    ; 00734: s_lshl_b32 s85, s54, 16
    dd 0x8c57ff09, 0x00100000    ; 00738: s_or_b32 s87, s9, 0x100000
    dd 0xbfa0004d    ; 00740: s_branch 77
    dd 0x7e420280    ; 00744: v_mov_b32_e32 v33, 0
    dd 0xbf860040    ; 00748: s_set_vgpr_msb 64
    dd 0x7eea02ff, 0xff7fffff    ; 0074c: v_mov_b32_e32 v117 /*v373*/, 0xff7fffff
    dd 0xbf864000    ; 00754: s_set_vgpr_msb 0x4000
    dd 0xbf870002    ; 00758: s_delay_alu instid0(VALU_DEP_2)
    dd 0xca100121, 0x201e0121    ; 0075c: v_dual_mov_b32 v32, v33 :: v_dual_mov_b32 v31, v33
    dd 0xca100121, 0x1e1c0121    ; 00764: v_dual_mov_b32 v30, v33 :: v_dual_mov_b32 v29, v33
    dd 0xca100121, 0x1c1a0121    ; 0076c: v_dual_mov_b32 v28, v33 :: v_dual_mov_b32 v27, v33
    dd 0xca100121, 0x1a180121    ; 00774: v_dual_mov_b32 v26, v33 :: v_dual_mov_b32 v25, v33
    dd 0xca100121, 0x18160121    ; 0077c: v_dual_mov_b32 v24, v33 :: v_dual_mov_b32 v23, v33
    dd 0xca100121, 0x16140121    ; 00784: v_dual_mov_b32 v22, v33 :: v_dual_mov_b32 v21, v33
    dd 0xca100121, 0x14120121    ; 0078c: v_dual_mov_b32 v20, v33 :: v_dual_mov_b32 v19, v33
    dd 0xca100121, 0x12100121    ; 00794: v_dual_mov_b32 v18, v33 :: v_dual_mov_b32 v17, v33
    dd 0xca100121, 0x100e0121    ; 0079c: v_dual_mov_b32 v16, v33 :: v_dual_mov_b32 v15, v33
    dd 0xca100121, 0x0e0c0121    ; 007a4: v_dual_mov_b32 v14, v33 :: v_dual_mov_b32 v13, v33
    dd 0xca100121, 0x0c0a0121    ; 007ac: v_dual_mov_b32 v12, v33 :: v_dual_mov_b32 v11, v33
    dd 0xca100121, 0x0a080121    ; 007b4: v_dual_mov_b32 v10, v33 :: v_dual_mov_b32 v9, v33
    dd 0xca100121, 0x08060121    ; 007bc: v_dual_mov_b32 v8, v33 :: v_dual_mov_b32 v7, v33
    dd 0xca100121, 0x06040121    ; 007c4: v_dual_mov_b32 v6, v33 :: v_dual_mov_b32 v5, v33
    dd 0xca100121, 0x04020121    ; 007cc: v_dual_mov_b32 v4, v33 :: v_dual_mov_b32 v3, v33
    dd 0xbf88ff83    ; 007d4: s_wait_alu depctr_vm_vsrc(0)
    dd 0xca100121, 0x02400121    ; 007d8: v_dual_mov_b32 v2, v33 :: v_dual_mov_b32 v65, v33
    dd 0xca100121, 0x403e0121    ; 007e0: v_dual_mov_b32 v64, v33 :: v_dual_mov_b32 v63, v33
    dd 0xca100121, 0x3e3c0121    ; 007e8: v_dual_mov_b32 v62, v33 :: v_dual_mov_b32 v61, v33
    dd 0xca100121, 0x3c3a0121    ; 007f0: v_dual_mov_b32 v60, v33 :: v_dual_mov_b32 v59, v33
    dd 0xca100121, 0x3a380121    ; 007f8: v_dual_mov_b32 v58, v33 :: v_dual_mov_b32 v57, v33
    dd 0xca100121, 0x38360121    ; 00800: v_dual_mov_b32 v56, v33 :: v_dual_mov_b32 v55, v33
    dd 0xca100121, 0x36340121    ; 00808: v_dual_mov_b32 v54, v33 :: v_dual_mov_b32 v53, v33
    dd 0xca100121, 0x34320121    ; 00810: v_dual_mov_b32 v52, v33 :: v_dual_mov_b32 v51, v33
    dd 0xca100121, 0x32300121    ; 00818: v_dual_mov_b32 v50, v33 :: v_dual_mov_b32 v49, v33
    dd 0xca100121, 0x302e0121    ; 00820: v_dual_mov_b32 v48, v33 :: v_dual_mov_b32 v47, v33
    dd 0xca100121, 0x2e2c0121    ; 00828: v_dual_mov_b32 v46, v33 :: v_dual_mov_b32 v45, v33
    dd 0xca100121, 0x2c2a0121    ; 00830: v_dual_mov_b32 v44, v33 :: v_dual_mov_b32 v43, v33
    dd 0xca100121, 0x2a280121    ; 00838: v_dual_mov_b32 v42, v33 :: v_dual_mov_b32 v41, v33
    dd 0xca100121, 0x28260121    ; 00840: v_dual_mov_b32 v40, v33 :: v_dual_mov_b32 v39, v33
    dd 0xca100121, 0x26240121    ; 00848: v_dual_mov_b32 v38, v33 :: v_dual_mov_b32 v37, v33
    dd 0xca100121, 0x24220121    ; 00850: v_dual_mov_b32 v36, v33 :: v_dual_mov_b32 v35, v33
    dd 0xcf208121, 0x00000121, 0xca000022    ; 00858: v_dual_mov_b32 v34, v33 :: v_dual_mov_b32 v202, v33
    dd 0xbfa00864    ; 00864: s_branch 2148
    dd 0xbe880164    ; 00868: s_mov_b64 s[8:9], s[100:101]
    dd 0xbe8a0166    ; 0086c: s_mov_b64 s[10:11], s[102:103]
    dd 0xbe840160    ; 00870: s_mov_b64 s[4:5], s[96:97]
    dd 0xbe860162    ; 00874: s_mov_b64 s[6:7], s[98:99]
    dd 0xf4100d5d, 0xf8000098    ; 00878: s_load_b32 s53, s[58:59], 0x98 nv
    dd 0x8b057e18    ; 00880: s_and_b32 s5, s24, exec_lo
    dd 0x98056b68    ; 00884: s_cselect_b32 s5, s104, vcc_hi
    dd 0x8409861b    ; 00888: s_lshl_b32 s9, s27, 6
    dd 0x81855e05    ; 0088c: s_sub_co_i32 s5, s5, s94
    dd 0xbe9400ff, 0x07900000    ; 00890: s_mov_b32 s20, 0x7900000
    dd 0x81090509    ; 00898: s_add_co_i32 s9, s9, s5
    dd 0xbedb0054    ; 0089c: s_mov_b32 s91, s84
    dd 0x819ec009    ; 008a0: s_sub_co_i32 s30, s9, 64
    dd 0xbe980058    ; 008a4: s_mov_b32 s24, s88
    dd 0xbe9b0054    ; 008a8: s_mov_b32 s27, s84
    dd 0xbf028f1e    ; 008ac: s_cmp_gt_i32 s30, 15
    dd 0xbfa1001c    ; 008b0: s_cbranch_scc0 28
    dd 0x8105ff5f, 0x00008800    ; 008b4: s_add_co_i32 s5, s95, 0x8800
    dd 0x8109ff5c, 0x00008800    ; 008bc: s_add_co_i32 s9, s92, 0x8800
    dd 0xd0710001, 0x7c000000, 0x28241404    ; 008c4: tensor_load_to_lds s[4:7], s[20:27], s[36:39], s[40:43]
    dd 0x7e000000    ; 008d0: v_nop
    dd 0x8105ff5f, 0x00009880    ; 008d4: s_add_co_i32 s5, s95, 0x9880
    dd 0xbfcb000a    ; 008dc: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x28245408    ; 008e0: tensor_load_to_lds s[8:11], s[84:91], s[36:39], s[40:43]
    dd 0x7e000000    ; 008ec: v_nop
    dd 0x8109ff5c, 0x00008880    ; 008f0: s_add_co_i32 s9, s92, 0x8880
    dd 0xbfcb000a    ; 008f8: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x302c1404    ; 008fc: tensor_load_to_lds s[4:7], s[20:27], s[44:47], s[48:51]
    dd 0x7e000000    ; 00908: v_nop
    dd 0xbfcb000a    ; 0090c: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x302c5408    ; 00910: tensor_load_to_lds s[8:11], s[84:91], s[44:47], s[48:51]
    dd 0x7e000000    ; 0091c: v_nop
    dd 0xbe9c0080    ; 00920: s_mov_b32 s28, 0
    dd 0xbf860040    ; 00924: s_set_vgpr_msb 64
    dd 0xd7610000, 0x02010c40    ; 00928: v_writelane_b32 v0 /*v256*/, s64, 6
    dd 0x81b33480    ; 00930: s_sub_co_i32 s51, 0, s52
    dd 0x8b057e1c    ; 00934: s_and_b32 s5, s28, exec_lo
    dd 0x98058081    ; 00938: s_cselect_b32 s5, 1, 0
    dd 0xbf870009    ; 0093c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbf078105    ; 00940: s_cmp_lg_u32 s5, 1
    dd 0xd7610000, 0x02010e41    ; 00944: v_writelane_b32 v0 /*v256*/, s65, 7
    dd 0xd7610000, 0x02011042    ; 0094c: v_writelane_b32 v0 /*v256*/, s66, 8
    dd 0xd7610000, 0x02011243    ; 00954: v_writelane_b32 v0 /*v256*/, s67, 9
    dd 0xd7610000, 0x0201143d    ; 0095c: v_writelane_b32 v0 /*v256*/, s61, 10
    dd 0xd7610000, 0x0201163c    ; 00964: v_writelane_b32 v0 /*v256*/, s60, 11
    dd 0xbf864000    ; 0096c: s_set_vgpr_msb 0x4000
    dd 0xbfa2003a    ; 00970: s_cbranch_scc1 58
    dd 0xbf02801e    ; 00974: s_cmp_gt_i32 s30, 0
    dd 0x98241f24    ; 00978: s_cselect_b32 s36, s36, s31
    dd 0xbf02811e    ; 0097c: s_cmp_gt_i32 s30, 1
    dd 0x98251f25    ; 00980: s_cselect_b32 s37, s37, s31
    dd 0xbf02821e    ; 00984: s_cmp_gt_i32 s30, 2
    dd 0x98261f26    ; 00988: s_cselect_b32 s38, s38, s31
    dd 0xbf02831e    ; 0098c: s_cmp_gt_i32 s30, 3
    dd 0x98271f27    ; 00990: s_cselect_b32 s39, s39, s31
    dd 0xbf02841e    ; 00994: s_cmp_gt_i32 s30, 4
    dd 0x98281f28    ; 00998: s_cselect_b32 s40, s40, s31
    dd 0xbf02851e    ; 0099c: s_cmp_gt_i32 s30, 5
    dd 0x98291f29    ; 009a0: s_cselect_b32 s41, s41, s31
    dd 0xbf02861e    ; 009a4: s_cmp_gt_i32 s30, 6
    dd 0x982a1f2a    ; 009a8: s_cselect_b32 s42, s42, s31
    dd 0xbf02871e    ; 009ac: s_cmp_gt_i32 s30, 7
    dd 0x982b1f2b    ; 009b0: s_cselect_b32 s43, s43, s31
    dd 0x8105ff5f, 0x00008800    ; 009b4: s_add_co_i32 s5, s95, 0x8800
    dd 0x8109ff5c, 0x00008800    ; 009bc: s_add_co_i32 s9, s92, 0x8800
    dd 0xbf02881e    ; 009c4: s_cmp_gt_i32 s30, 8
    dd 0xbfcb000a    ; 009c8: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x28241404    ; 009cc: tensor_load_to_lds s[4:7], s[20:27], s[36:39], s[40:43]
    dd 0x7e000000    ; 009d8: v_nop
    dd 0xbfcb000a    ; 009dc: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x28245408    ; 009e0: tensor_load_to_lds s[8:11], s[84:91], s[36:39], s[40:43]
    dd 0x7e000000    ; 009ec: v_nop
    dd 0x98241f2c    ; 009f0: s_cselect_b32 s36, s44, s31
    dd 0xbf02891e    ; 009f4: s_cmp_gt_i32 s30, 9
    dd 0x98251f2d    ; 009f8: s_cselect_b32 s37, s45, s31
    dd 0xbf028a1e    ; 009fc: s_cmp_gt_i32 s30, 10
    dd 0x98261f2e    ; 00a00: s_cselect_b32 s38, s46, s31
    dd 0xbf028b1e    ; 00a04: s_cmp_gt_i32 s30, 11
    dd 0x98271f2f    ; 00a08: s_cselect_b32 s39, s47, s31
    dd 0xbf028c1e    ; 00a0c: s_cmp_gt_i32 s30, 12
    dd 0x981c1f30    ; 00a10: s_cselect_b32 s28, s48, s31
    dd 0xbf028d1e    ; 00a14: s_cmp_gt_i32 s30, 13
    dd 0x981d1f31    ; 00a18: s_cselect_b32 s29, s49, s31
    dd 0xbf068f1e    ; 00a1c: s_cmp_eq_u32 s30, 15
    dd 0x981e1f32    ; 00a20: s_cselect_b32 s30, s50, s31
    dd 0x8105ff5f, 0x00009880    ; 00a24: s_add_co_i32 s5, s95, 0x9880
    dd 0x8109ff5c, 0x00008880    ; 00a2c: s_add_co_i32 s9, s92, 0x8880
    dd 0xbfcb000a    ; 00a34: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x1c241404    ; 00a38: tensor_load_to_lds s[4:7], s[20:27], s[36:39], s[28:31]
    dd 0x7e000000    ; 00a44: v_nop
    dd 0xbfcb000a    ; 00a48: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x1c245408    ; 00a4c: tensor_load_to_lds s[8:11], s[84:91], s[36:39], s[28:31]
    dd 0x7e000000    ; 00a58: v_nop
    dd 0xcf451084, 0x00010082, 0x0400004c    ; 00a5c: v_dual_lshlrev_b32 v76, 4, v1 :: v_dual_lshlrev_b32 v4, 2, v0
    dd 0xbf88ff83    ; 00a68: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf452081, 0x0000005e, 0x0254fe03    ; 00a6c: v_dual_lshlrev_b32 v3, 1, v0 :: v_dual_bitop2_b32 v2, s94, v254 bitop3:0x54
    dd 0x9614ff02, 0x00004400    ; 00a78: s_mul_i32 s20, s2, 0x4400
    dd 0xbf860040    ; 00a80: s_set_vgpr_msb 64
    dd 0xd6560072, 0x05311202    ; 00a84: v_lshl_or_b32 v114 /*v370*/, s2, 9, v76
    dd 0xbf864000    ; 00a8c: s_set_vgpr_msb 0x4000
    dd 0xcf452084, 0x000200bc, 0x04400451    ; 00a90: v_dual_lshlrev_b32 v81, 4, v2 :: v_dual_bitop2_b32 v4, 60, v4 bitop3:0x40
    dd 0xd6550043, 0x052e945f    ; 00a9c: v_add3_u32 v67, s95, v74, v75
    dd 0xcf552081, 0x000000a0, 0x03400308    ; 00aa4: v_dual_lshrrev_b32 v8, 1, v0 :: v_dual_bitop2_b32 v3, 32, v3 bitop3:0x40
    dd 0xbf860040    ; 00ab0: s_set_vgpr_msb 64
    dd 0xbf870003    ; 00ab4: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd6470073, 0x020a0802    ; 00ab8: v_add_lshl_u32 v115 /*v371*/, s2, v4, 2
    dd 0x84028821    ; 00ac0: s_lshl_b32 s2, s33, 8
    dd 0xbf864000    ; 00ac4: s_set_vgpr_msb 0x4000
    dd 0xd72c0006, 0x0201ff02, 0x00000110    ; 00ac8: v_mul_lo_u32 v6, v2, 0x110
    dd 0x818202ff, 0x00000200    ; 00ad4: s_sub_co_i32 s2, 0x200, s2
    dd 0xbf02ff68, 0x00000080    ; 00adc: s_cmp_gt_i32 s104, 0x80
    dd 0x36841088    ; 00ae4: v_and_b32_e32 v66, 8, v8
    dd 0x980202ff, 0x00000200    ; 00ae8: s_cselect_b32 s2, 0x200, s2
    dd 0x98078080    ; 00af0: s_cselect_b32 s7, 0, 0
    dd 0x98065d00    ; 00af4: s_cselect_b32 s6, s0, s93
    dd 0x98052311    ; 00af8: s_cselect_b32 s5, s17, s35
    dd 0x98042210    ; 00afc: s_cselect_b32 s4, s16, s34
    dd 0x81020201    ; 00b00: s_add_co_i32 s2, s1, s2
    dd 0xf4129102, 0x04000000    ; 00b04: s_buffer_load_b512 s[68:83], s[4:7], s2 offset:0x0 nv
    dd 0xbfcb0004    ; 00b0c: s_wait_tensorcnt 0x4
    dd 0xbf885f9f    ; 00b10: s_wait_alu depctr_va_vdst(5)
    dd 0xdbfc8400, 0x44000051    ; 00b14: ds_load_b128 v[68:71], v81 offset:33792
    dd 0xbf884f9f    ; 00b1c: s_wait_alu depctr_va_vdst(4)
    dd 0xdbfc0000, 0x32000043    ; 00b20: ds_load_b128 v[50:53], v67
    dd 0x3804845e    ; 00b28: v_or_b32_e32 v2, s94, v66
    dd 0xdbfc0060, 0x3e000043    ; 00b2c: ds_load_b128 v[62:65], v67 offset:96
    dd 0xdbfc0040, 0x3a000043    ; 00b34: ds_load_b128 v[58:61], v67 offset:64
    dd 0xdbfc0020, 0x36000043    ; 00b3c: ds_load_b128 v[54:57], v67 offset:32
    dd 0xdbfc00e0, 0x1e000043    ; 00b44: ds_load_b128 v[30:33], v67 offset:224
    dd 0xdbfc00c0, 0x1a000043    ; 00b4c: ds_load_b128 v[26:29], v67 offset:192
    dd 0xdbfc00a0, 0x16000043    ; 00b54: ds_load_b128 v[22:25], v67 offset:160
    dd 0xdbfc0080, 0x12000043    ; 00b5c: ds_load_b128 v[18:21], v67 offset:128
    dd 0xdbfc0100, 0x22000043    ; 00b64: ds_load_b128 v[34:37], v67 offset:256
    dd 0xdbfc0160, 0x2e000043    ; 00b6c: ds_load_b128 v[46:49], v67 offset:352
    dd 0xdbfc0140, 0x2a000043    ; 00b74: ds_load_b128 v[42:45], v67 offset:320
    dd 0xdbfc0120, 0x26000043    ; 00b7c: ds_load_b128 v[38:41], v67 offset:288
    dd 0xcf552084, 0x00010087, 0x4f400005    ; 00b84: v_dual_lshrrev_b32 v5, 4, v1 :: v_dual_bitop2_b32 v79, 7, v0 bitop3:0x40
    dd 0xd6100007, 0x02050700    ; 00b90: v_bfe_u32 v7, v0, 3, 1
    dd 0x4c040403    ; 00b98: v_sub_nc_u32_e32 v2, s3, v2
    dd 0x84038633    ; 00b9c: s_lshl_b32 s3, s51, 6
    dd 0xbf860040    ; 00ba0: s_set_vgpr_msb 64
    dd 0xd6550074, 0x03fe0d03, 0x00011000    ; 00ba4: v_add3_u32 v116 /*v372*/, v3, v6, 0x11000
    dd 0xbe8200ff, 0x000000f0    ; 00bb0: s_mov_b32 s2, 0xf0
    dd 0xbf864000    ; 00bb8: s_set_vgpr_msb 0x4000
    dd 0xcf452086, 0x00070002, 0x4d404c50    ; 00bbc: v_dual_lshlrev_b32 v80, 6, v7 :: v_dual_bitop2_b32 v77, s2, v76 bitop3:0x40
    dd 0xd6450002, 0x04098203    ; 00bc8: v_xad_u32 v2, s3, -1, v2
    dd 0x169c0aff, 0x00000440    ; 00bd0: v_mul_u32_u24_e32 v78, 0x440, v5
    dd 0xbfc70000    ; 00bd8: s_wait_kmcnt 0x0
    dd 0xa209ff35, 0x3fb8aa3b    ; 00bdc: s_mul_f32 s9, s53, 0x3fb8aa3b
    dd 0xbf860004    ; 00be4: s_set_vgpr_msb 4
    dd 0x4a90e4ff, 0x00022000    ; 00be8: v_add_nc_u32_e32 v72, 0x22000, v114 /*v370*/
    dd 0x4a92e6ff, 0x00022800    ; 00bf0: v_add_nc_u32_e32 v73, 0x22800, v115 /*v371*/
    dd 0xd4440008, 0x02018302    ; 00bf8: v_cmp_gt_i32_e64 s8, v2, -1
    dd 0xd4440007, 0x02010102    ; 00c00: v_cmp_gt_i32_e64 s7, v2, 0
    dd 0xd4440006, 0x02010302    ; 00c08: v_cmp_gt_i32_e64 s6, v2, 1
    dd 0xd4440005, 0x02010502    ; 00c10: v_cmp_gt_i32_e64 s5, v2, 2
    dd 0xbf860400    ; 00c18: s_set_vgpr_msb 0x400
    dd 0xbfc6000b    ; 00c1c: s_wait_dscnt 0xb
    dd 0xd6a90082, 0x02028934    ; 00c20: v_cvt_scale_pk8_bf16_fp8 v[130:133], v[52:53], v68
    dd 0xd4410004, 0x02020483    ; 00c28: v_cmp_lt_i32_e64 s4, 3, v2
    dd 0xd4410003, 0x02020484    ; 00c30: v_cmp_lt_i32_e64 s3, 4, v2
    dd 0xd4410002, 0x02020485    ; 00c38: v_cmp_lt_i32_e64 s2, 5, v2
    dd 0x7c820486    ; 00c40: v_cmp_lt_i32_e32 vcc_lo, 6, v2
    dd 0xdbfc01e0, 0x0e000043    ; 00c44: ds_load_b128 v[14:17], v67 offset:480
    dd 0xdbfc01c0, 0x0a000043    ; 00c4c: ds_load_b128 v[10:13], v67 offset:448
    dd 0xbf88df9f    ; 00c54: s_wait_alu depctr_va_vdst(13)
    dd 0xdbfc01a0, 0x06000043    ; 00c58: ds_load_b128 v[6:9], v67 offset:416
    dd 0xbf880f9f    ; 00c60: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc0180, 0x02000043    ; 00c64: ds_load_b128 v[2:5], v67 offset:384
    dd 0xbf860001    ; 00c6c: s_set_vgpr_msb 1
    dd 0xdb7c0010, 0x00008274    ; 00c70: ds_store_b128 v116 /*v372*/, v[130:133] offset:16
    dd 0xbfc8000d    ; 00c78: s_wait_loadcnt_dscnt 0xd
    dd 0xbf88ff83    ; 00c7c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf860104    ; 00c80: s_set_vgpr_msb 0x104
    dd 0xcc350000, 0x0203f544, 0xcc330082, 0x0202c532    ; 00c84: v_wmma_scale_f32_16x16x128_f8f6f4 v[130:137], v[50:65], v[98:113] /*v[354:369]*/, 0, v68, v250
    dd 0xbe8a00c1    ; 00c94: s_mov_b32 s10, -1
    dd 0xbe8b0083    ; 00c98: s_mov_b32 s11, 3
    dd 0xbf860400    ; 00c9c: s_set_vgpr_msb 0x400
    dd 0xd6a9008a, 0x02028932    ; 00ca0: v_cvt_scale_pk8_bf16_fp8 v[138:141], v[50:51], v68
    dd 0xd6a9308e, 0x0202893e    ; 00ca8: v_cvt_scale_pk8_bf16_fp8 v[142:145], v[62:63], v68 scale_sel:6
    dd 0xd6a91092, 0x0202893a    ; 00cb0: v_cvt_scale_pk8_bf16_fp8 v[146:149], v[58:59], v68 scale_sel:2
    dd 0xbfc60009    ; 00cb8: s_wait_dscnt 0x9
    dd 0xcc350000, 0x0203f745, 0xcc330082, 0x060aa512    ; 00cbc: v_wmma_scale_f32_16x16x128_f8f6f4 v[130:137], v[18:33], v[82:97], v[130:137], v69, v251
    dd 0xbf880f9f    ; 00ccc: s_wait_alu depctr_va_vdst(0)
    dd 0xbf860001    ; 00cd0: s_set_vgpr_msb 1
    dd 0xdb7c00c0, 0x00008e74    ; 00cd4: ds_store_b128 v116 /*v372*/, v[142:145] offset:192
    dd 0xdb7c0080, 0x00009274    ; 00cdc: ds_store_b128 v116 /*v372*/, v[146:149] offset:128
    dd 0xbf860100    ; 00ce4: s_set_vgpr_msb 0x100
    dd 0xd6a92032, 0x02028936    ; 00ce8: v_cvt_scale_pk8_bf16_fp8 v[50:53], v[54:55], v68 scale_sel:4
    dd 0xbfc60005    ; 00cf0: s_wait_dscnt 0x5
    dd 0xbf88ff87    ; 00cf4: s_wait_alu depctr_vm_vsrc(1)
    dd 0xd6a9108e, 0x02028f0c    ; 00cf8: v_cvt_scale_pk8_bf16_fp8 v[142:145], v[12:13], v71 scale_sel:2
    dd 0xcc350000, 0x0203f946, 0xcc330082, 0x060ac522    ; 00d00: v_wmma_scale_f32_16x16x128_f8f6f4 v[130:137], v[34:49], v[98:113], v[130:137], v70, v252
    dd 0xbf880f9f    ; 00d10: s_wait_alu depctr_va_vdst(0)
    dd 0xbf860001    ; 00d14: s_set_vgpr_msb 1
    dd 0xdb7c0040, 0x00003274    ; 00d18: ds_store_b128 v116 /*v372*/, v[50:53] offset:64
    dd 0xbf88ff83    ; 00d20: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf860100    ; 00d24: s_set_vgpr_msb 0x100
    dd 0xd6a93032, 0x02028940    ; 00d28: v_cvt_scale_pk8_bf16_fp8 v[50:53], v[64:65], v68 scale_sel:6
    dd 0xbfc60004    ; 00d30: s_wait_dscnt 0x4
    dd 0xd6a9003e, 0x02028f04    ; 00d34: v_cvt_scale_pk8_bf16_fp8 v[62:65], v[4:5], v71
    dd 0xbf860001    ; 00d3c: s_set_vgpr_msb 1
    dd 0xdb7c0000, 0x00008a74    ; 00d40: ds_store_b128 v116 /*v372*/, v[138:141]
    dd 0xbf860100    ; 00d48: s_set_vgpr_msb 0x100
    dd 0xcc350000, 0x0203fb47, 0xcc330082, 0x060ae502    ; 00d4c: v_wmma_scale_f32_16x16x128_f8f6f4 v[130:137], v[2:17], v[114:129], v[130:137], v71, v253
    dd 0xbf880f9f    ; 00d5c: s_wait_alu depctr_va_vdst(0)
    dd 0xbf860001    ; 00d60: s_set_vgpr_msb 1
    dd 0xdb7ccc10, 0x00003e74    ; 00d64: ds_store_b128 v116 /*v372*/, v[62:65] offset:52240
    dd 0xbf88ff87    ; 00d6c: s_wait_alu depctr_vm_vsrc(1)
    dd 0xbf860100    ; 00d70: s_set_vgpr_msb 0x100
    dd 0xd6a9208a, 0x02028938    ; 00d74: v_cvt_scale_pk8_bf16_fp8 v[138:141], v[56:57], v68 scale_sel:4
    dd 0xd6a91036, 0x0202893c    ; 00d7c: v_cvt_scale_pk8_bf16_fp8 v[54:57], v[60:61], v68 scale_sel:2
    dd 0xbf880f9f    ; 00d84: s_wait_alu depctr_va_vdst(0)
    dd 0xbf860001    ; 00d88: s_set_vgpr_msb 1
    dd 0xdb7c0090, 0x00003674    ; 00d8c: ds_store_b128 v116 /*v372*/, v[54:57] offset:144
    dd 0xdb7c0050, 0x00008a74    ; 00d94: ds_store_b128 v116 /*v372*/, v[138:141] offset:80
    dd 0xbf88ff87    ; 00d9c: s_wait_alu depctr_vm_vsrc(1)
    dd 0xbf860100    ; 00da0: s_set_vgpr_msb 0x100
    dd 0xd6a90036, 0x02028b12    ; 00da4: v_cvt_scale_pk8_bf16_fp8 v[54:57], v[18:19], v69
    dd 0xd6a9003a, 0x02028b14    ; 00dac: v_cvt_scale_pk8_bf16_fp8 v[58:61], v[20:21], v69
    dd 0xd6a92012, 0x02028b16    ; 00db4: v_cvt_scale_pk8_bf16_fp8 v[18:21], v[22:23], v69 scale_sel:4
    dd 0xbf860001    ; 00dbc: s_set_vgpr_msb 1
    dd 0xdb7c00d0, 0x00003274    ; 00dc0: ds_store_b128 v116 /*v372*/, v[50:53] offset:208
    dd 0xbf88ff83    ; 00dc8: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf860100    ; 00dcc: s_set_vgpr_msb 0x100
    dd 0xd6a92032, 0x02028b18    ; 00dd0: v_cvt_scale_pk8_bf16_fp8 v[50:53], v[24:25], v69 scale_sel:4
    dd 0xd6a91016, 0x02028b1a    ; 00dd8: v_cvt_scale_pk8_bf16_fp8 v[22:25], v[26:27], v69 scale_sel:2
    dd 0xbf880f9f    ; 00de0: s_wait_alu depctr_va_vdst(0)
    dd 0xbf860001    ; 00de4: s_set_vgpr_msb 1
    dd 0xdb7c4480, 0x00001674    ; 00de8: ds_store_b128 v116 /*v372*/, v[22:25] offset:17536
    dd 0xdb7c4450, 0x00003274    ; 00df0: ds_store_b128 v116 /*v372*/, v[50:53] offset:17488
    dd 0xdb7c4440, 0x00001274    ; 00df8: ds_store_b128 v116 /*v372*/, v[18:21] offset:17472
    dd 0xbf88ff83    ; 00e00: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf860100    ; 00e04: s_set_vgpr_msb 0x100
    dd 0xd6a91012, 0x02028b1c    ; 00e08: v_cvt_scale_pk8_bf16_fp8 v[18:21], v[28:29], v69 scale_sel:2
    dd 0xd6a93016, 0x02028b1e    ; 00e10: v_cvt_scale_pk8_bf16_fp8 v[22:25], v[30:31], v69 scale_sel:6
    dd 0xd6a9301a, 0x02028b20    ; 00e18: v_cvt_scale_pk8_bf16_fp8 v[26:29], v[32:33], v69 scale_sel:6
    dd 0xd5010043, 0x00130cff, 0xff800000    ; 00e20: v_cndmask_b32_e64 v67, 0xff800000, v134, s4
    dd 0xd5010044, 0x000f0eff, 0xff800000    ; 00e2c: v_cndmask_b32_e64 v68, 0xff800000, v135, s3
    dd 0xd5010045, 0x000b10ff, 0xff800000    ; 00e38: v_cndmask_b32_e64 v69, 0xff800000, v136, s2
    dd 0xbf860001    ; 00e44: s_set_vgpr_msb 1
    dd 0xdb7c4410, 0x00003a74    ; 00e48: ds_store_b128 v116 /*v372*/, v[58:61] offset:17424
    dd 0xdb7c4400, 0x00003674    ; 00e50: ds_store_b128 v116 /*v372*/, v[54:57] offset:17408
    dd 0xbf885f9f    ; 00e58: s_wait_alu depctr_va_vdst(5)
    dd 0xdb7c4490, 0x00001274    ; 00e5c: ds_store_b128 v116 /*v372*/, v[18:21] offset:17552
    dd 0xbf884f9f    ; 00e64: s_wait_alu depctr_va_vdst(4)
    dd 0xdb7c44c0, 0x00001674    ; 00e68: ds_store_b128 v116 /*v372*/, v[22:25] offset:17600
    dd 0xbf88ff87    ; 00e70: s_wait_alu depctr_vm_vsrc(1)
    dd 0xbf860100    ; 00e74: s_set_vgpr_msb 0x100
    dd 0xd6a90012, 0x02028d22    ; 00e78: v_cvt_scale_pk8_bf16_fp8 v[18:21], v[34:35], v70
    dd 0xd6a9001e, 0x02028d24    ; 00e80: v_cvt_scale_pk8_bf16_fp8 v[30:33], v[36:37], v70
    dd 0xd6a92022, 0x02028d26    ; 00e88: v_cvt_scale_pk8_bf16_fp8 v[34:37], v[38:39], v70 scale_sel:4
    dd 0xd6a92032, 0x02028d28    ; 00e90: v_cvt_scale_pk8_bf16_fp8 v[50:53], v[40:41], v70 scale_sel:4
    dd 0xd6a91026, 0x02028d2a    ; 00e98: v_cvt_scale_pk8_bf16_fp8 v[38:41], v[42:43], v70 scale_sel:2
    dd 0xd6a91036, 0x02028d2c    ; 00ea0: v_cvt_scale_pk8_bf16_fp8 v[54:57], v[44:45], v70 scale_sel:2
    dd 0xd6a9302a, 0x02028d2e    ; 00ea8: v_cvt_scale_pk8_bf16_fp8 v[42:45], v[46:47], v70 scale_sel:6
    dd 0xd6a9303a, 0x02028d30    ; 00eb0: v_cvt_scale_pk8_bf16_fp8 v[58:61], v[48:49], v70 scale_sel:6
    dd 0xd6a9002e, 0x02028f02    ; 00eb8: v_cvt_scale_pk8_bf16_fp8 v[46:49], v[2:3], v71
    dd 0xd6a92002, 0x02028f06    ; 00ec0: v_cvt_scale_pk8_bf16_fp8 v[2:5], v[6:7], v71 scale_sel:4
    dd 0xd6a9208a, 0x02028f08    ; 00ec8: v_cvt_scale_pk8_bf16_fp8 v[138:141], v[8:9], v71 scale_sel:4
    dd 0xd6a91006, 0x02028f0a    ; 00ed0: v_cvt_scale_pk8_bf16_fp8 v[6:9], v[10:11], v71 scale_sel:2
    dd 0xd6a9300a, 0x02028f0e    ; 00ed8: v_cvt_scale_pk8_bf16_fp8 v[10:13], v[14:15], v71 scale_sel:6
    dd 0xbf88ff83    ; 00ee0: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd6a93016, 0x02028f10    ; 00ee4: v_cvt_scale_pk8_bf16_fp8 v[22:25], v[16:17], v71 scale_sel:6
    dd 0xd501000e, 0x002304ff, 0xff800000    ; 00eec: v_cndmask_b32_e64 v14, 0xff800000, v130, s8
    dd 0xd5010010, 0x001b08ff, 0xff800000    ; 00ef8: v_cndmask_b32_e64 v16, 0xff800000, v132, s6
    dd 0x028d12ff, 0xff800000    ; 00f04: v_cndmask_b32_e32 v70, 0xff800000, v137, vcc_lo
    dd 0xbf860001    ; 00f0c: s_set_vgpr_msb 1
    dd 0xdb7ccc90, 0x00008e74    ; 00f10: ds_store_b128 v116 /*v372*/, v[142:145] offset:52368
    dd 0xbf88ef9f    ; 00f18: s_wait_alu depctr_va_vdst(14)
    dd 0xdb7c44d0, 0x00001a74    ; 00f1c: ds_store_b128 v116 /*v372*/, v[26:29] offset:17616
    dd 0xbf88ff83    ; 00f24: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf860100    ; 00f28: s_set_vgpr_msb 0x100
    dd 0xd62a001a, 0x05168943    ; 00f2c: v_max3_num_f32 v26, v67, v68, v69
    dd 0xd501000f, 0x001f06ff, 0xff800000    ; 00f34: v_cndmask_b32_e64 v15, 0xff800000, v131, s7
    dd 0xd5010011, 0x00170aff, 0xff800000    ; 00f40: v_cndmask_b32_e64 v17, 0xff800000, v133, s5
    dd 0xbf889f9f    ; 00f4c: s_wait_alu depctr_va_vdst(9)
    dd 0xbf860001    ; 00f50: s_set_vgpr_msb 1
    dd 0xdb7ccc50, 0x00008a74    ; 00f54: ds_store_b128 v116 /*v372*/, v[138:141] offset:52304
    dd 0xdb7ccc40, 0x00000274    ; 00f5c: ds_store_b128 v116 /*v372*/, v[2:5] offset:52288
    dd 0xbf888f9f    ; 00f64: s_wait_alu depctr_va_vdst(8)
    dd 0xdb7ccc80, 0x00000674    ; 00f68: ds_store_b128 v116 /*v372*/, v[6:9] offset:52352
    dd 0xbf887f9f    ; 00f70: s_wait_alu depctr_va_vdst(7)
    dd 0xdb7cccc0, 0x00000a74    ; 00f74: ds_store_b128 v116 /*v372*/, v[10:13] offset:52416
    dd 0xdb7c8800, 0x00001274    ; 00f7c: ds_store_b128 v116 /*v372*/, v[18:21] offset:34816
    dd 0xdb7c8810, 0x00001e74    ; 00f84: ds_store_b128 v116 /*v372*/, v[30:33] offset:34832
    dd 0xbf88ff93    ; 00f8c: s_wait_alu depctr_vm_vsrc(4)
    dd 0xbf860100    ; 00f90: s_set_vgpr_msb 0x100
    dd 0x2c048d1a    ; 00f94: v_max_num_f32_e32 v2, v26, v70
    dd 0xd62a0047, 0x04421f0e    ; 00f98: v_max3_num_f32 v71, v14, v15, v16
    dd 0xbf860001    ; 00fa0: s_set_vgpr_msb 1
    dd 0xdb7c88d0, 0x00003a74    ; 00fa4: ds_store_b128 v116 /*v372*/, v[58:61] offset:35024
    dd 0xdb7c8880, 0x00002674    ; 00fac: ds_store_b128 v116 /*v372*/, v[38:41] offset:34944
    dd 0xdb7c8840, 0x00002274    ; 00fb4: ds_store_b128 v116 /*v372*/, v[34:37] offset:34880
    dd 0xdb7ccc00, 0x00002e74    ; 00fbc: ds_store_b128 v116 /*v372*/, v[46:49] offset:52224
    dd 0xdb7c8890, 0x00003674    ; 00fc4: ds_store_b128 v116 /*v372*/, v[54:57] offset:34960
    dd 0xdb7c8850, 0x00003274    ; 00fcc: ds_store_b128 v116 /*v372*/, v[50:53] offset:34896
    dd 0xbf888f9f    ; 00fd4: s_wait_alu depctr_va_vdst(8)
    dd 0xdb7cccd0, 0x00001674    ; 00fd8: ds_store_b128 v116 /*v372*/, v[22:25] offset:52432
    dd 0xdb7c88c0, 0x00002a74    ; 00fe0: ds_store_b128 v116 /*v372*/, v[42:45] offset:35008
    dd 0xbf860100    ; 00fe8: s_set_vgpr_msb 0x100
    dd 0x2c362347    ; 00fec: v_max_num_f32_e32 v27, v71, v17
    dd 0xbf870091    ; 00ff0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd62a0002, 0x03fe051b, 0xff7fffff    ; 00ff4: v_max3_num_f32 v2, v27, v2, 0xff7fffff
    dd 0xd6730003, 0x02812102    ; 01000: v_permlane_xor_b32 v3, v2, 16, 32
    dd 0xbf870091    ; 01008: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2c040702    ; 0100c: v_max_num_f32_e32 v2, v2, v3
    dd 0xc8c20409, 0x03020409, 0x7f7fffff    ; 01010: v_dual_mul_f32 v3, s9, v2 :: v_dual_fmaak_f32 v2, s9, v2, 0x7f7fffff
    dd 0xbf870111    ; 0101c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x2c0606ff, 0xff7fffff    ; 01020: v_max_num_f32_e32 v3, 0xff7fffff, v3
    dd 0x7c2c04ff, 0x41000000    ; 01028: v_cmp_ge_f32_e32 vcc_lo, 0x41000000, v2
    dd 0xbf077e6a    ; 01030: s_cmp_lg_u32 vcc_lo, exec_lo
    dd 0x986a80c1    ; 01034: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf07813e    ; 01038: s_cmp_lg_u32 s62, 1
    dd 0xbf860040    ; 0103c: s_set_vgpr_msb 64
    dd 0x02ee06ff, 0xff7fffff    ; 01040: v_cndmask_b32_e32 v119 /*v375*/, 0xff7fffff, v3, vcc_lo
    dd 0xbf864010    ; 01048: s_set_vgpr_msb 0x4010
    dd 0xbf870001    ; 0104c: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd6130002, 0x85dc130e    ; 01050: v_fma_f32 v2, v14, s9, -v119 /*v375*/
    dd 0xd6130003, 0x85dc130f    ; 01058: v_fma_f32 v3, v15, s9, -v119 /*v375*/
    dd 0xbf88ff9b    ; 01060: s_wait_alu depctr_vm_vsrc(6)
    dd 0xd6130006, 0x85dc1343    ; 01064: v_fma_f32 v6, v67, s9, -v119 /*v375*/
    dd 0xd6130007, 0x85dc1344    ; 0106c: v_fma_f32 v7, v68, s9, -v119 /*v375*/
    dd 0xd6130009, 0x85dc1346    ; 01074: v_fma_f32 v9, v70, s9, -v119 /*v375*/
    dd 0x7e044b02    ; 0107c: v_exp_f32_e32 v2, v2
    dd 0x7e064b03    ; 01080: v_exp_f32_e32 v3, v3
    dd 0x7e000000    ; 01084: v_nop
    dd 0xbf870005    ; 01088: s_delay_alu instid0(TRANS32_DEP_1)
    dd 0x06140702    ; 0108c: v_add_f32_e32 v10, v2, v3
    dd 0x7e0c4b06    ; 01090: v_exp_f32_e32 v6, v6
    dd 0xd6130004, 0x85dc1310    ; 01094: v_fma_f32 v4, v16, s9, -v119 /*v375*/
    dd 0x7e0e4b07    ; 0109c: v_exp_f32_e32 v7, v7
    dd 0xd76d0002, 0x02020702    ; 010a0: v_cvt_pk_bf16_f32 v2, v2, v3
    dd 0x7e124b09    ; 010a8: v_exp_f32_e32 v9, v9
    dd 0xbf8700b6    ; 010ac: s_delay_alu instid0(TRANS32_DEP_2) | instskip(SKIP_2) | instid1(VALU_DEP_1)
    dd 0x06180f06    ; 010b0: v_add_f32_e32 v12, v6, v7
    dd 0xd6130005, 0x85dc1311    ; 010b4: v_fma_f32 v5, v17, s9, -v119 /*v375*/
    dd 0x7e084b04    ; 010bc: v_exp_f32_e32 v4, v4
    dd 0x7e0a4b05    ; 010c0: v_exp_f32_e32 v5, v5
    dd 0x7e000000    ; 010c4: v_nop
    dd 0xbf8701b5    ; 010c8: s_delay_alu instid0(TRANS32_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_3)
    dd 0x06160b04    ; 010cc: v_add_f32_e32 v11, v4, v5
    dd 0xd76d0003, 0x02020b04    ; 010d0: v_cvt_pk_bf16_f32 v3, v4, v5
    dd 0xd76d0004, 0x02020f06    ; 010d8: v_cvt_pk_bf16_f32 v4, v6, v7
    dd 0x060c170a    ; 010e0: v_add_f32_e32 v6, v10, v11
    dd 0xd6130008, 0x85dc1345    ; 010e4: v_fma_f32 v8, v69, s9, -v119 /*v375*/
    dd 0xbf8702a1    ; 010ec: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(TRANS32_DEP_1)
    dd 0x7e104b08    ; 010f0: v_exp_f32_e32 v8, v8
    dd 0x7e000000    ; 010f4: v_nop
    dd 0x060e1308    ; 010f8: v_add_f32_e32 v7, v8, v9
    dd 0xd76d0005, 0x02021308    ; 010fc: v_cvt_pk_bf16_f32 v5, v8, v9
    dd 0xbf880f9f    ; 01104: s_wait_alu depctr_va_vdst(0)
    dd 0xdb7c0000, 0x00000248    ; 01108: ds_store_b128 v72, v[2:5]
    dd 0xbf861004    ; 01110: s_set_vgpr_msb 0x1004
    dd 0xd8340000, 0x00007749    ; 01114: ds_store_b32 v73, v119 /*v375*/
    dd 0xbf860400    ; 0111c: s_set_vgpr_msb 0x400
    dd 0x060e0f0c    ; 01120: v_add_f32_e32 v7, v12, v7
    dd 0xbfc60000    ; 01124: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 01128: s_barrier_signal -1
    dd 0xbf88ff87    ; 0112c: s_wait_alu depctr_vm_vsrc(1)
    dd 0xbf870091    ; 01130: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06040f06    ; 01134: v_add_f32_e32 v2, v6, v7
    dd 0xd6730003, 0x02812102    ; 01138: v_permlane_xor_b32 v3, v2, 16, 32
    dd 0xbf860040    ; 01140: s_set_vgpr_msb 64
    dd 0xbf870001    ; 01144: s_delay_alu instid0(VALU_DEP_1)
    dd 0x06f00702    ; 01148: v_add_f32_e32 v120 /*v376*/, v2, v3
    dd 0xbf864000    ; 0114c: s_set_vgpr_msb 0x4000
    dd 0xbfa1043b    ; 01150: s_cbranch_scc0 1083
    dd 0xbf860040    ; 01154: s_set_vgpr_msb 64
    dd 0xd7610000, 0x0201183a    ; 01158: v_writelane_b32 v0 /*v256*/, s58, 12
    dd 0xbea40054    ; 01160: s_mov_b32 s36, s84
    dd 0xbea50054    ; 01164: s_mov_b32 s37, s84
    dd 0xbea60054    ; 01168: s_mov_b32 s38, s84
    dd 0xbea70054    ; 0116c: s_mov_b32 s39, s84
    dd 0xd7610000, 0x02011a3b    ; 01170: v_writelane_b32 v0 /*v256*/, s59, 13
    dd 0xbea80054    ; 01178: s_mov_b32 s40, s84
    dd 0xbea90054    ; 0117c: s_mov_b32 s41, s84
    dd 0xbeaa0054    ; 01180: s_mov_b32 s42, s84
    dd 0xbeab0054    ; 01184: s_mov_b32 s43, s84
    dd 0xbeac0054    ; 01188: s_mov_b32 s44, s84
    dd 0xbead0054    ; 0118c: s_mov_b32 s45, s84
    dd 0xbeae0054    ; 01190: s_mov_b32 s46, s84
    dd 0xbeaf0054    ; 01194: s_mov_b32 s47, s84
    dd 0xbeb00054    ; 01198: s_mov_b32 s48, s84
    dd 0xbeb10054    ; 0119c: s_mov_b32 s49, s84
    dd 0xbeb20054    ; 011a0: s_mov_b32 s50, s84
    dd 0xbeb30054    ; 011a4: s_mov_b32 s51, s84
    dd 0xbeb40054    ; 011a8: s_mov_b32 s52, s84
    dd 0xbeb50054    ; 011ac: s_mov_b32 s53, s84
    dd 0xbeb60054    ; 011b0: s_mov_b32 s54, s84
    dd 0xbeb70054    ; 011b4: s_mov_b32 s55, s84
    dd 0xbe820138    ; 011b8: s_mov_b64 s[2:3], s[56:57]
    dd 0xbeb80054    ; 011bc: s_mov_b32 s56, s84
    dd 0xbeb90054    ; 011c0: s_mov_b32 s57, s84
    dd 0xbeba0054    ; 011c4: s_mov_b32 s58, s84
    dd 0xbebb0054    ; 011c8: s_mov_b32 s59, s84
    dd 0xbebc0054    ; 011cc: s_mov_b32 s60, s84
    dd 0xbebd0054    ; 011d0: s_mov_b32 s61, s84
    dd 0xbe84003e    ; 011d4: s_mov_b32 s4, s62
    dd 0xbebe0054    ; 011d8: s_mov_b32 s62, s84
    dd 0xbebf0054    ; 011dc: s_mov_b32 s63, s84
    dd 0xbec00054    ; 011e0: s_mov_b32 s64, s84
    dd 0xbec10054    ; 011e4: s_mov_b32 s65, s84
    dd 0xbec20054    ; 011e8: s_mov_b32 s66, s84
    dd 0xbec30054    ; 011ec: s_mov_b32 s67, s84
    dd 0xbf864000    ; 011f0: s_set_vgpr_msb 0x4000
    dd 0x7e443a24    ; 011f4: v_mov_b64_e32 v[34:35], s[36:37]
    dd 0x7e483a26    ; 011f8: v_mov_b64_e32 v[36:37], s[38:39]
    dd 0x7e4c3a28    ; 011fc: v_mov_b64_e32 v[38:39], s[40:41]
    dd 0x7e503a2a    ; 01200: v_mov_b64_e32 v[40:41], s[42:43]
    dd 0x7e543a2c    ; 01204: v_mov_b64_e32 v[42:43], s[44:45]
    dd 0x7e583a2e    ; 01208: v_mov_b64_e32 v[44:45], s[46:47]
    dd 0x7e5c3a30    ; 0120c: v_mov_b64_e32 v[46:47], s[48:49]
    dd 0x7e603a32    ; 01210: v_mov_b64_e32 v[48:49], s[50:51]
    dd 0x7e643a34    ; 01214: v_mov_b64_e32 v[50:51], s[52:53]
    dd 0x7e683a36    ; 01218: v_mov_b64_e32 v[52:53], s[54:55]
    dd 0x7e6c3a38    ; 0121c: v_mov_b64_e32 v[54:55], s[56:57]
    dd 0x7e703a3a    ; 01220: v_mov_b64_e32 v[56:57], s[58:59]
    dd 0x7e743a3c    ; 01224: v_mov_b64_e32 v[58:59], s[60:61]
    dd 0x7e783a3e    ; 01228: v_mov_b64_e32 v[60:61], s[62:63]
    dd 0x7e7c3a40    ; 0122c: v_mov_b64_e32 v[62:63], s[64:65]
    dd 0x7e803a42    ; 01230: v_mov_b64_e32 v[64:65], s[66:67]
    dd 0xd60b0002, 0x0541ff4f, 0x00000088    ; 01234: v_mad_u32_u24 v2, v79, 0x88, v80
    dd 0x4a84845e    ; 01240: v_add_nc_u32_e32 v66, s94, v66
    dd 0x7e083b24    ; 01244: v_mov_b64_e32 v[4:5], v[36:37]
    dd 0x7e0c3b26    ; 01248: v_mov_b64_e32 v[6:7], v[38:39]
    dd 0x7e103b28    ; 0124c: v_mov_b64_e32 v[8:9], v[40:41]
    dd 0xbf860040    ; 01250: s_set_vgpr_msb 64
    dd 0xd6470079, 0x02069d02    ; 01254: v_add_lshl_u32 v121 /*v377*/, v2, v78, 1
    dd 0xbf864000    ; 0125c: s_set_vgpr_msb 0x4000
    dd 0x7e043b22    ; 01260: v_mov_b64_e32 v[2:3], v[34:35]
    dd 0x7e143b2a    ; 01264: v_mov_b64_e32 v[10:11], v[42:43]
    dd 0x7e183b2c    ; 01268: v_mov_b64_e32 v[12:13], v[44:45]
    dd 0x7e1c3b2e    ; 0126c: v_mov_b64_e32 v[14:15], v[46:47]
    dd 0x7e203b30    ; 01270: v_mov_b64_e32 v[16:17], v[48:49]
    dd 0x7e243b32    ; 01274: v_mov_b64_e32 v[18:19], v[50:51]
    dd 0x7e283b34    ; 01278: v_mov_b64_e32 v[20:21], v[52:53]
    dd 0x7e2c3b36    ; 0127c: v_mov_b64_e32 v[22:23], v[54:55]
    dd 0x7e303b38    ; 01280: v_mov_b64_e32 v[24:25], v[56:57]
    dd 0x7e343b3a    ; 01284: v_mov_b64_e32 v[26:27], v[58:59]
    dd 0x7e383b3c    ; 01288: v_mov_b64_e32 v[28:29], v[60:61]
    dd 0x7e3c3b3e    ; 0128c: v_mov_b64_e32 v[30:31], v[62:63]
    dd 0x7e403b40    ; 01290: v_mov_b64_e32 v[32:33], v[64:65]
    dd 0xbf860041    ; 01294: s_set_vgpr_msb 0x41
    dd 0xca100177, 0x7b760178    ; 01298: v_dual_mov_b32 v123 /*v379*/, v119 /*v375*/ :: v_dual_mov_b32 v118 /*v374*/, v120 /*v376*/
    dd 0xd7610000, 0x02011c14    ; 012a0: v_writelane_b32 v0 /*v256*/, s20, 14
    dd 0x7eea02ff, 0xff7fffff    ; 012a8: v_mov_b32_e32 v117 /*v373*/, 0xff7fffff
    dd 0xca280080, 0x017a84ff, 0xffffffbf    ; 012b0: v_dual_mov_b32 v1 /*v257*/, 0 :: v_dual_sub_nc_u32 v122 /*v378*/, 0xffffffbf, v66
    dd 0x810aff14, 0x00011000    ; 012bc: s_add_co_i32 s10, s20, 0x11000
    dd 0xb7810300    ; 012c4: s_addk_co_i32 s1, 0x300
    dd 0xbedb0054    ; 012c8: s_mov_b32 s91, s84
    dd 0xbebe0004    ; 012cc: s_mov_b32 s62, s4
    dd 0xbeb80102    ; 012d0: s_mov_b64 s[56:57], s[2:3]
    dd 0x81a42182    ; 012d4: s_sub_co_i32 s36, 2, s33
    dd 0x81a50480    ; 012d8: s_sub_co_i32 s37, 0, s4
    dd 0xbe980058    ; 012dc: s_mov_b32 s24, s88
    dd 0xbe9400ff, 0x07900000    ; 012e0: s_mov_b32 s20, 0x7900000
    dd 0xbe9b0054    ; 012e8: s_mov_b32 s27, s84
    dd 0xbea600c2    ; 012ec: s_mov_b32 s38, -2
    dd 0xbee40060    ; 012f0: s_mov_b32 s100, s96
    dd 0xbf864100    ; 012f4: s_set_vgpr_msb 0x4100
    dd 0xbfa00154    ; 012f8: s_branch 340
    dd 0xbf860001    ; 012fc: s_set_vgpr_msb 1
    dd 0xbfc6001b    ; 01300: s_wait_dscnt 0x1b
    dd 0xcc620022, 0x1c8b955a    ; 01304: v_wmma_f32_16x16x32_bf16 v[34:41], v[90:97] /*v[346:353]*/, v[202:209], v[34:41]
    dd 0xbf042102    ; 0130c: s_cmp_lt_i32 s2, s33
    dd 0xbfc60000    ; 01310: s_wait_dscnt 0x0
    dd 0x98032180    ; 01314: s_cselect_b32 s3, 0, s33
    dd 0x98026b68    ; 01318: s_cselect_b32 s2, s104, vcc_hi
    dd 0x84038603    ; 0131c: s_lshl_b32 s3, s3, 6
    dd 0xbf860110    ; 01320: s_set_vgpr_msb 0x110
    dd 0xbe804ec1    ; 01324: s_barrier_signal -1
    dd 0xd6550046, 0x05e80602    ; 01328: v_add3_u32 v70, s2, s3, v122 /*v378*/
    dd 0xbf861001    ; 01330: s_set_vgpr_msb 0x1001
    dd 0xcc62002a, 0x1cab9552    ; 01334: v_wmma_f32_16x16x32_bf16 v[42:49], v[82:89] /*v[338:345]*/, v[202:209], v[42:49]
    dd 0xbf870001    ; 0133c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7c828cc1    ; 01340: v_cmp_lt_i32_e32 vcc_lo, -1, v70
    dd 0xd4410002, 0x02028c80    ; 01344: v_cmp_lt_i32_e64 s2, 0, v70
    dd 0xbf860145    ; 0134c: s_set_vgpr_msb 0x145
    dd 0x0602ed01    ; 01350: v_add_f32_e32 v1 /*v257*/, v1 /*v257*/, v118 /*v374*/
    dd 0xbf864501    ; 01354: s_set_vgpr_msb 0x4501
    dd 0xcc620032, 0x1ccb954a    ; 01358: v_wmma_f32_16x16x32_bf16 v[50:57], v[74:81] /*v[330:337]*/, v[202:209], v[50:57]
    dd 0xd4410003, 0x02028c81    ; 01360: v_cmp_lt_i32_e64 s3, 1, v70
    dd 0xd4410004, 0x02028c82    ; 01368: v_cmp_lt_i32_e64 s4, 2, v70
    dd 0xd4410005, 0x02028c83    ; 01370: v_cmp_lt_i32_e64 s5, 3, v70
    dd 0xd4410006, 0x02028c84    ; 01378: v_cmp_lt_i32_e64 s6, 4, v70
    dd 0xcc62003a, 0x1ceb953a    ; 01380: v_wmma_f32_16x16x32_bf16 v[58:65], v[58:65] /*v[314:321]*/, v[202:209], v[58:65]
    dd 0xd4410007, 0x02028c85    ; 01388: v_cmp_lt_i32_e64 s7, 5, v70
    dd 0xd4410008, 0x02028c86    ; 01390: v_cmp_lt_i32_e64 s8, 6, v70
    dd 0xbf860144    ; 01398: s_set_vgpr_msb 0x144
    dd 0x025454ff, 0xff800000    ; 0139c: v_cndmask_b32_e32 v42 /*v298*/, 0xff800000, v42 /*v298*/, vcc_lo
    dd 0xd501002b, 0x000a56ff, 0xff800000    ; 013a4: v_cndmask_b32_e64 v43 /*v299*/, 0xff800000, v43 /*v299*/, s2
    dd 0xbf864401    ; 013b0: s_set_vgpr_msb 0x4401
    dd 0xcc620002, 0x1c0b9542    ; 013b4: v_wmma_f32_16x16x32_bf16 v[2:9], v[66:73] /*v[322:329]*/, v[202:209], v[2:9]
    dd 0xbf860144    ; 013bc: s_set_vgpr_msb 0x144
    dd 0xd501002c, 0x000e58ff, 0xff800000    ; 013c0: v_cndmask_b32_e64 v44 /*v300*/, 0xff800000, v44 /*v300*/, s3
    dd 0xd501002d, 0x00125aff, 0xff800000    ; 013cc: v_cndmask_b32_e64 v45 /*v301*/, 0xff800000, v45 /*v301*/, s4
    dd 0xd501002e, 0x00165cff, 0xff800000    ; 013d8: v_cndmask_b32_e64 v46 /*v302*/, 0xff800000, v46 /*v302*/, s5
    dd 0xd501002f, 0x001a5eff, 0xff800000    ; 013e4: v_cndmask_b32_e64 v47 /*v303*/, 0xff800000, v47 /*v303*/, s6
    dd 0xbf864401    ; 013f0: s_set_vgpr_msb 0x4401
    dd 0xcc62000a, 0x1c2b9532    ; 013f4: v_wmma_f32_16x16x32_bf16 v[10:17], v[50:57] /*v[306:313]*/, v[202:209], v[10:17]
    dd 0xbf860144    ; 013fc: s_set_vgpr_msb 0x144
    dd 0xd5010030, 0x001e60ff, 0xff800000    ; 01400: v_cndmask_b32_e64 v48 /*v304*/, 0xff800000, v48 /*v304*/, s7
    dd 0xd5010031, 0x002262ff, 0xff800000    ; 0140c: v_cndmask_b32_e64 v49 /*v305*/, 0xff800000, v49 /*v305*/, s8
    dd 0xbf864401    ; 01418: s_set_vgpr_msb 0x4401
    dd 0xcc620012, 0x1c4b9522    ; 0141c: v_wmma_f32_16x16x32_bf16 v[18:25], v[34:41] /*v[290:297]*/, v[202:209], v[18:25]
    dd 0xbf860100    ; 01424: s_set_vgpr_msb 0x100
    dd 0xcc62001a, 0x1c6b95d2    ; 01428: v_wmma_f32_16x16x32_bf16 v[26:33], v[210:217], v[202:209], v[26:33]
    dd 0xcc620022, 0x1c8b85da    ; 01430: v_wmma_f32_16x16x32_bf16 v[34:41], v[218:225], v[194:201], v[34:41]
    dd 0xcc62002a, 0x1cab85e2    ; 01438: v_wmma_f32_16x16x32_bf16 v[42:49], v[226:233], v[194:201], v[42:49]
    dd 0xcc620032, 0x1ccb85ea    ; 01440: v_wmma_f32_16x16x32_bf16 v[50:57], v[234:241], v[194:201], v[50:57]
    dd 0xcc62003a, 0x1ceb85f2    ; 01448: v_wmma_f32_16x16x32_bf16 v[58:65], v[242:249], v[194:201], v[58:65]
    dd 0xbf860001    ; 01450: s_set_vgpr_msb 1
    dd 0xcc620002, 0x1c0b8502    ; 01454: v_wmma_f32_16x16x32_bf16 v[2:9], v[2:9] /*v[258:265]*/, v[194:201], v[2:9]
    dd 0xcc62000a, 0x1c2b850a    ; 0145c: v_wmma_f32_16x16x32_bf16 v[10:17], v[10:17] /*v[266:273]*/, v[194:201], v[10:17]
    dd 0xcc620012, 0x1c4b8512    ; 01464: v_wmma_f32_16x16x32_bf16 v[18:25], v[18:25] /*v[274:281]*/, v[194:201], v[18:25]
    dd 0xcc62001a, 0x1c6b851a    ; 0146c: v_wmma_f32_16x16x32_bf16 v[26:33], v[26:33] /*v[282:289]*/, v[194:201], v[26:33]
    dd 0xbf860115    ; 01474: s_set_vgpr_msb 0x115
    dd 0xd62a00f2, 0x04b2572a    ; 01478: v_max3_num_f32 v242, v42 /*v298*/, v43 /*v299*/, v44 /*v300*/
    dd 0xd62a00f3, 0x04c25f2e    ; 01480: v_max3_num_f32 v243, v46 /*v302*/, v47 /*v303*/, v48 /*v304*/
    dd 0xbf861500    ; 01488: s_set_vgpr_msb 0x1500
    dd 0xd6a90046, 0x020285b2    ; 0148c: v_cvt_scale_pk8_bf16_fp8 v[70:73], v[178:179], v66
    dd 0x7e000000    ; 01494: v_nop
    dd 0xd6a900c2, 0x020285b4    ; 01498: v_cvt_scale_pk8_bf16_fp8 v[194:197], v[180:181], v66
    dd 0xd6a920b2, 0x020285b6    ; 014a0: v_cvt_scale_pk8_bf16_fp8 v[178:181], v[182:183], v66 scale_sel:4
    dd 0xd6a920c6, 0x020285b8    ; 014a8: v_cvt_scale_pk8_bf16_fp8 v[198:201], v[184:185], v66 scale_sel:4
    dd 0xd6a910b6, 0x020285ba    ; 014b0: v_cvt_scale_pk8_bf16_fp8 v[182:185], v[186:187], v66 scale_sel:2
    dd 0xd6a910ca, 0x020285bc    ; 014b8: v_cvt_scale_pk8_bf16_fp8 v[202:205], v[188:189], v66 scale_sel:2
    dd 0xd6a930ba, 0x020285be    ; 014c0: v_cvt_scale_pk8_bf16_fp8 v[186:189], v[190:191], v66 scale_sel:6
    dd 0xd6a930ce, 0x020285c0    ; 014c8: v_cvt_scale_pk8_bf16_fp8 v[206:209], v[192:193], v66 scale_sel:6
    dd 0xd6a900be, 0x020287a2    ; 014d0: v_cvt_scale_pk8_bf16_fp8 v[190:193], v[162:163], v67
    dd 0xd6a900d2, 0x020287a4    ; 014d8: v_cvt_scale_pk8_bf16_fp8 v[210:213], v[164:165], v67
    dd 0xd6a920a2, 0x020287a6    ; 014e0: v_cvt_scale_pk8_bf16_fp8 v[162:165], v[166:167], v67 scale_sel:4
    dd 0xd6a920d6, 0x020287a8    ; 014e8: v_cvt_scale_pk8_bf16_fp8 v[214:217], v[168:169], v67 scale_sel:4
    dd 0xd6a910a6, 0x020287aa    ; 014f0: v_cvt_scale_pk8_bf16_fp8 v[166:169], v[170:171], v67 scale_sel:2
    dd 0xd6a910da, 0x020287ac    ; 014f8: v_cvt_scale_pk8_bf16_fp8 v[218:221], v[172:173], v67 scale_sel:2
    dd 0xd6a930aa, 0x020287ae    ; 01500: v_cvt_scale_pk8_bf16_fp8 v[170:173], v[174:175], v67 scale_sel:6
    dd 0xd6a930de, 0x020287b0    ; 01508: v_cvt_scale_pk8_bf16_fp8 v[222:225], v[176:177], v67 scale_sel:6
    dd 0xbf860004    ; 01510: s_set_vgpr_msb 4
    dd 0x2c845bf2    ; 01514: v_max_num_f32_e32 v66, v242, v45 /*v301*/
    dd 0x2c8663f3    ; 01518: v_max_num_f32_e32 v67, v243, v49 /*v305*/
    dd 0xbf860400    ; 0151c: s_set_vgpr_msb 0x400
    dd 0xd6a900ae, 0x02028992    ; 01520: v_cvt_scale_pk8_bf16_fp8 v[174:177], v[146:147], v68
    dd 0xd6a900e2, 0x02028994    ; 01528: v_cvt_scale_pk8_bf16_fp8 v[226:229], v[148:149], v68
    dd 0xd6a92092, 0x02028996    ; 01530: v_cvt_scale_pk8_bf16_fp8 v[146:149], v[150:151], v68 scale_sel:4
    dd 0xd6a920e6, 0x02028998    ; 01538: v_cvt_scale_pk8_bf16_fp8 v[230:233], v[152:153], v68 scale_sel:4
    dd 0xd62a0042, 0x03fe8742, 0xff7fffff    ; 01540: v_max3_num_f32 v66, v66, v67, 0xff7fffff
    dd 0xd6a91096, 0x0202899a    ; 0154c: v_cvt_scale_pk8_bf16_fp8 v[150:153], v[154:155], v68 scale_sel:2
    dd 0xd6a910ea, 0x0202899c    ; 01554: v_cvt_scale_pk8_bf16_fp8 v[234:237], v[156:157], v68 scale_sel:2
    dd 0xd6a9309a, 0x0202899e    ; 0155c: v_cvt_scale_pk8_bf16_fp8 v[154:157], v[158:159], v68 scale_sel:6
    dd 0xd6a930ee, 0x020289a0    ; 01564: v_cvt_scale_pk8_bf16_fp8 v[238:241], v[160:161], v68 scale_sel:6
    dd 0xd6730043, 0x02812142    ; 0156c: v_permlane_xor_b32 v67, v66, 16, 32
    dd 0xbf94ffff    ; 01574: s_barrier_wait 0xffff
    dd 0xbf880f9f    ; 01578: s_wait_alu depctr_va_vdst(0)
    dd 0xbf860001    ; 0157c: s_set_vgpr_msb 1
    dd 0xdb7c0000, 0x00004674    ; 01580: ds_store_b128 v116 /*v372*/, v[70:73]
    dd 0xdb7c0010, 0x0000c274    ; 01588: ds_store_b128 v116 /*v372*/, v[194:197] offset:16
    dd 0xdb7c0040, 0x0000b274    ; 01590: ds_store_b128 v116 /*v372*/, v[178:181] offset:64
    dd 0xdb7c0050, 0x0000c674    ; 01598: ds_store_b128 v116 /*v372*/, v[198:201] offset:80
    dd 0xdb7c88d0, 0x0000ee74    ; 015a0: ds_store_b128 v116 /*v372*/, v[238:241] offset:35024
    dd 0xdb7c0080, 0x0000b674    ; 015a8: ds_store_b128 v116 /*v372*/, v[182:185] offset:128
    dd 0xdb7c0090, 0x0000ca74    ; 015b0: ds_store_b128 v116 /*v372*/, v[202:205] offset:144
    dd 0xdb7c00c0, 0x0000ba74    ; 015b8: ds_store_b128 v116 /*v372*/, v[186:189] offset:192
    dd 0xdb7c00d0, 0x0000ce74    ; 015c0: ds_store_b128 v116 /*v372*/, v[206:209] offset:208
    dd 0xdb7c4400, 0x0000be74    ; 015c8: ds_store_b128 v116 /*v372*/, v[190:193] offset:17408
    dd 0xdb7c88c0, 0x00009a74    ; 015d0: ds_store_b128 v116 /*v372*/, v[154:157] offset:35008
    dd 0xdb7c8890, 0x0000ea74    ; 015d8: ds_store_b128 v116 /*v372*/, v[234:237] offset:34960
    dd 0xdb7c8880, 0x00009674    ; 015e0: ds_store_b128 v116 /*v372*/, v[150:153] offset:34944
    dd 0xdb7c8850, 0x0000e674    ; 015e8: ds_store_b128 v116 /*v372*/, v[230:233] offset:34896
    dd 0xdb7c8840, 0x00009274    ; 015f0: ds_store_b128 v116 /*v372*/, v[146:149] offset:34880
    dd 0xdb7c8810, 0x0000e274    ; 015f8: ds_store_b128 v116 /*v372*/, v[226:229] offset:34832
    dd 0xbf88ff9b    ; 01600: s_wait_alu depctr_vm_vsrc(6)
    dd 0xbf860110    ; 01604: s_set_vgpr_msb 0x110
    dd 0xd6a90046, 0x02028b82    ; 01608: v_cvt_scale_pk8_bf16_fp8 v[70:73], v[130:131], v69
    dd 0xbf88ff87    ; 01610: s_wait_alu depctr_vm_vsrc(1)
    dd 0xd6a90092, 0x02028b84    ; 01614: v_cvt_scale_pk8_bf16_fp8 v[146:149], v[132:133], v69
    dd 0x2c848742    ; 0161c: v_max_num_f32_e32 v66, v66, v67
    dd 0xd6a92082, 0x02028b86    ; 01620: v_cvt_scale_pk8_bf16_fp8 v[130:133], v[134:135], v69 scale_sel:4
    dd 0xd6a92096, 0x02028b88    ; 01628: v_cvt_scale_pk8_bf16_fp8 v[150:153], v[136:137], v69 scale_sel:4
    dd 0xd6a91086, 0x02028b8a    ; 01630: v_cvt_scale_pk8_bf16_fp8 v[134:137], v[138:139], v69 scale_sel:2
    dd 0xd6a9109a, 0x02028b8c    ; 01638: v_cvt_scale_pk8_bf16_fp8 v[154:157], v[140:141], v69 scale_sel:2
    dd 0xcf0d3009, 0x00424009, 0x42754243    ; 01640: v_dual_mul_f32 v67, s9, v66 :: v_dual_fma_f32 v66, s9, v66, -v117 /*v373*/
    dd 0xd6a9308a, 0x02028b8e    ; 0164c: v_cvt_scale_pk8_bf16_fp8 v[138:141], v[142:143], v69 scale_sel:6
    dd 0xd6a9309e, 0x02028b90    ; 01654: v_cvt_scale_pk8_bf16_fp8 v[158:161], v[144:145], v69 scale_sel:6
    dd 0xbf861001    ; 0165c: s_set_vgpr_msb 0x1001
    dd 0xdb7c44c0, 0x0000aa74    ; 01660: ds_store_b128 v116 /*v372*/, v[170:173] offset:17600
    dd 0xbf880f9f    ; 01668: s_wait_alu depctr_va_vdst(0)
    dd 0xdb7cccd0, 0x00009e74    ; 0166c: ds_store_b128 v116 /*v372*/, v[158:161] offset:52432
    dd 0xdb7c4480, 0x0000a674    ; 01674: ds_store_b128 v116 /*v372*/, v[166:169] offset:17536
    dd 0xdb7c4450, 0x0000d674    ; 0167c: ds_store_b128 v116 /*v372*/, v[214:217] offset:17488
    dd 0x7c2c84ff, 0x41000000    ; 01684: v_cmp_ge_f32_e32 vcc_lo, 0x41000000, v66
    dd 0x2c868775    ; 0168c: v_max_num_f32_e32 v67, v117 /*v373*/, v67
    dd 0xdb7c4440, 0x0000a274    ; 01690: ds_store_b128 v116 /*v372*/, v[162:165] offset:17472
    dd 0xdb7c4410, 0x0000d274    ; 01698: ds_store_b128 v116 /*v372*/, v[210:213] offset:17424
    dd 0xdb7c8800, 0x0000ae74    ; 016a0: ds_store_b128 v116 /*v372*/, v[174:177] offset:34816
    dd 0xdb7c44d0, 0x0000de74    ; 016a8: ds_store_b128 v116 /*v372*/, v[222:225] offset:17616
    dd 0xdb7ccc10, 0x00009274    ; 016b0: ds_store_b128 v116 /*v372*/, v[146:149] offset:52240
    dd 0xdb7ccc00, 0x00004674    ; 016b8: ds_store_b128 v116 /*v372*/, v[70:73] offset:52224
    dd 0xdb7ccc40, 0x00008274    ; 016c0: ds_store_b128 v116 /*v372*/, v[130:133] offset:52288
    dd 0xdb7ccc80, 0x00008674    ; 016c8: ds_store_b128 v116 /*v372*/, v[134:137] offset:52352
    dd 0xdb7cccc0, 0x00008a74    ; 016d0: ds_store_b128 v116 /*v372*/, v[138:141] offset:52416
    dd 0xdb7ccc90, 0x00009a74    ; 016d8: ds_store_b128 v116 /*v372*/, v[154:157] offset:52368
    dd 0xdb7c4490, 0x0000da74    ; 016e0: ds_store_b128 v116 /*v372*/, v[218:221] offset:17552
    dd 0xdb7ccc50, 0x00009674    ; 016e8: ds_store_b128 v116 /*v372*/, v[150:153] offset:52304
    dd 0xbf067e6a    ; 016f0: s_cmp_eq_u32 vcc_lo, exec_lo
    dd 0xbf860144    ; 016f4: s_set_vgpr_msb 0x144
    dd 0x4ef4f4c0    ; 016f8: v_subrev_nc_u32_e32 v122 /*v378*/, 64, v122 /*v378*/
    dd 0x986a80c1    ; 016fc: s_cselect_b32 vcc_lo, -1, 0
    dd 0x8b027e27    ; 01700: s_and_b32 s2, s39, exec_lo
    dd 0x02f6eb43    ; 01704: v_cndmask_b32_e32 v123 /*v379*/, v67, v117 /*v373*/, vcc_lo
    dd 0x980280ff, 0x00000900    ; 01708: s_cselect_b32 s2, 0x900, 0
    dd 0x810b810b    ; 01710: s_add_co_i32 s11, s11, 1
    dd 0xbf88ff9b    ; 01714: s_wait_alu depctr_vm_vsrc(6)
    dd 0xbf864415    ; 01718: s_set_vgpr_msb 0x4415
    dd 0xd6550046, 0x03fee402, 0x00022000    ; 0171c: v_add3_u32 v70, s2, v114 /*v370*/, 0x22000
    dd 0xd6550047, 0x03fee602, 0x00022800    ; 01728: v_add3_u32 v71, s2, v115 /*v371*/, 0x22800
    dd 0xd6130042, 0x85ec132a    ; 01734: v_fma_f32 v66, v42 /*v298*/, s9, -v123 /*v379*/
    dd 0xd6130043, 0x85ec132b    ; 0173c: v_fma_f32 v67, v43 /*v299*/, s9, -v123 /*v379*/
    dd 0xd6130044, 0x85ec132c    ; 01744: v_fma_f32 v68, v44 /*v300*/, s9, -v123 /*v379*/
    dd 0xd6130045, 0x85ec132d    ; 0174c: v_fma_f32 v69, v45 /*v301*/, s9, -v123 /*v379*/
    dd 0xd6130048, 0x85ec132e    ; 01754: v_fma_f32 v72, v46 /*v302*/, s9, -v123 /*v379*/
    dd 0xbf861500    ; 0175c: s_set_vgpr_msb 0x1500
    dd 0x7e844b42    ; 01760: v_exp_f32_e32 v66, v66
    dd 0xbf860011    ; 01764: s_set_vgpr_msb 17
    dd 0xd6130049, 0x85ec132f    ; 01768: v_fma_f32 v73, v47 /*v303*/, s9, -v123 /*v379*/
    dd 0xbf861100    ; 01770: s_set_vgpr_msb 0x1100
    dd 0x7e864b43    ; 01774: v_exp_f32_e32 v67, v67
    dd 0xbf88ff97    ; 01778: s_wait_alu depctr_vm_vsrc(5)
    dd 0xbf860011    ; 0177c: s_set_vgpr_msb 17
    dd 0xd6130082, 0x85ec1330    ; 01780: v_fma_f32 v130, v48 /*v304*/, s9, -v123 /*v379*/
    dd 0xbf861100    ; 01788: s_set_vgpr_msb 0x1100
    dd 0x7e884b44    ; 0178c: v_exp_f32_e32 v68, v68
    dd 0xbf860011    ; 01790: s_set_vgpr_msb 17
    dd 0xd6130083, 0x85ec1331    ; 01794: v_fma_f32 v131, v49 /*v305*/, s9, -v123 /*v379*/
    dd 0xbf861100    ; 0179c: s_set_vgpr_msb 0x1100
    dd 0x7e8a4b45    ; 017a0: v_exp_f32_e32 v69, v69
    dd 0x81020b25    ; 017a4: s_add_co_i32 s2, s37, s11
    dd 0x7e904b48    ; 017a8: v_exp_f32_e32 v72, v72
    dd 0xb7810100    ; 017ac: s_addk_co_i32 s1, 0x100
    dd 0x7e924b49    ; 017b0: v_exp_f32_e32 v73, v73
    dd 0x07088742    ; 017b4: v_add_f32_e32 v132, v66, v67
    dd 0x7f044b82    ; 017b8: v_exp_f32_e32 v130, v130
    dd 0xd76d0042, 0x02028742    ; 017bc: v_cvt_pk_bf16_f32 v66, v66, v67
    dd 0x7f064b83    ; 017c4: v_exp_f32_e32 v131, v131
    dd 0x070a8b44    ; 017c8: v_add_f32_e32 v133, v68, v69
    dd 0xd76d0043, 0x02028b44    ; 017cc: v_cvt_pk_bf16_f32 v67, v68, v69
    dd 0x8126c126    ; 017d4: s_add_co_i32 s38, s38, -1
    dd 0xbf88ff93    ; 017d8: s_wait_alu depctr_vm_vsrc(4)
    dd 0x070c9348    ; 017dc: v_add_f32_e32 v134, v72, v73
    dd 0xd76d0044, 0x02029348    ; 017e0: v_cvt_pk_bf16_f32 v68, v72, v73
    dd 0x06910b84    ; 017e8: v_add_f32_e32 v72, v132, v133
    dd 0xbf068202    ; 017ec: s_cmp_eq_u32 s2, 2
    dd 0x06930782    ; 017f0: v_add_f32_e32 v73, v130, v131
    dd 0xd76d0045, 0x02030782    ; 017f4: v_cvt_pk_bf16_f32 v69, v130, v131
    dd 0xbf880f9f    ; 017fc: s_wait_alu depctr_va_vdst(0)
    dd 0xdb7c0000, 0x00004246    ; 01800: ds_store_b128 v70, v[66:69]
    dd 0xbf860004    ; 01808: s_set_vgpr_msb 4
    dd 0xd8340000, 0x00007b47    ; 0180c: ds_store_b32 v71, v123 /*v379*/
    dd 0xbf860400    ; 01814: s_set_vgpr_msb 0x400
    dd 0x06929386    ; 01818: v_add_f32_e32 v73, v134, v73
    dd 0xbfc60000    ; 0181c: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 01820: s_barrier_signal -1
    dd 0xbf88ff87    ; 01824: s_wait_alu depctr_vm_vsrc(1)
    dd 0xbf870091    ; 01828: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06849348    ; 0182c: v_add_f32_e32 v66, v72, v73
    dd 0xd6730043, 0x02812142    ; 01830: v_permlane_xor_b32 v67, v66, 16, 32
    dd 0xbf860040    ; 01838: s_set_vgpr_msb 64
    dd 0xbf870001    ; 0183c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x06ec8742    ; 01840: v_add_f32_e32 v118 /*v374*/, v66, v67
    dd 0xbf864000    ; 01844: s_set_vgpr_msb 0x4000
    dd 0xbfa20280    ; 01848: s_cbranch_scc1 640
    dd 0x8102c20b    ; 0184c: s_add_co_i32 s2, s11, -2
    dd 0xbfcb0000    ; 01850: s_wait_tensorcnt 0x0
    dd 0xbf0d8002    ; 01854: s_bitcmp1_b32 s2, 0
    dd 0x982780c1    ; 01858: s_cselect_b32 s39, -1, 0
    dd 0xbf870009    ; 0185c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b037e27    ; 01860: s_and_b32 s3, s39, exec_lo
    dd 0x980380ff, 0x00008800    ; 01864: s_cselect_b32 s3, 0x8800, 0
    dd 0x81040b24    ; 0186c: s_add_co_i32 s4, s36, s11
    dd 0x4a84a203    ; 01870: v_add_nc_u32_e32 v66, s3, v81
    dd 0x81035f03    ; 01874: s_add_co_i32 s3, s3, s95
    dd 0xbf078304    ; 01878: s_cmp_lg_u32 s4, 3
    dd 0xd6550046, 0x052e9403    ; 0187c: v_add3_u32 v70, s3, v74, v75
    dd 0xbf881f9f    ; 01884: s_wait_alu depctr_va_vdst(1)
    dd 0xdbfc8400, 0x42000042    ; 01888: ds_load_b128 v[66:69], v66 offset:33792
    dd 0xbf880f9f    ; 01890: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc0000, 0xb2000046    ; 01894: ds_load_b128 v[178:181], v70
    dd 0xdbfc0020, 0xb6000046    ; 0189c: ds_load_b128 v[182:185], v70 offset:32
    dd 0xdbfc0040, 0xba000046    ; 018a4: ds_load_b128 v[186:189], v70 offset:64
    dd 0xdbfc0060, 0xbe000046    ; 018ac: ds_load_b128 v[190:193], v70 offset:96
    dd 0xdbfc0080, 0xa2000046    ; 018b4: ds_load_b128 v[162:165], v70 offset:128
    dd 0xdbfc00a0, 0xa6000046    ; 018bc: ds_load_b128 v[166:169], v70 offset:160
    dd 0xdbfc00c0, 0xaa000046    ; 018c4: ds_load_b128 v[170:173], v70 offset:192
    dd 0xdbfc00e0, 0xae000046    ; 018cc: ds_load_b128 v[174:177], v70 offset:224
    dd 0xdbfc0100, 0x92000046    ; 018d4: ds_load_b128 v[146:149], v70 offset:256
    dd 0xdbfc0120, 0x96000046    ; 018dc: ds_load_b128 v[150:153], v70 offset:288
    dd 0xdbfc0140, 0x9a000046    ; 018e4: ds_load_b128 v[154:157], v70 offset:320
    dd 0xdbfc0160, 0x9e000046    ; 018ec: ds_load_b128 v[158:161], v70 offset:352
    dd 0xdbfc0180, 0x82000046    ; 018f4: ds_load_b128 v[130:133], v70 offset:384
    dd 0xdbfc01a0, 0x86000046    ; 018fc: ds_load_b128 v[134:137], v70 offset:416
    dd 0xdbfc01c0, 0x8a000046    ; 01904: ds_load_b128 v[138:141], v70 offset:448
    dd 0xdbfc01e0, 0x8e000046    ; 0190c: ds_load_b128 v[142:145], v70 offset:480
    dd 0xbfc70000    ; 01914: s_wait_kmcnt 0x0
    dd 0xbfa20041    ; 01918: s_cbranch_scc1 65
    dd 0xbf860001    ; 0191c: s_set_vgpr_msb 1
    dd 0xd7600004, 0x02010500    ; 01920: v_readlane_b32 s4, v0 /*v256*/, 2
    dd 0xd7600006, 0x02010900    ; 01928: v_readlane_b32 s6, v0 /*v256*/, 4
    dd 0xd7600007, 0x02010b00    ; 01930: v_readlane_b32 s7, v0 /*v256*/, 5
    dd 0xd7600005, 0x02010700    ; 01938: v_readlane_b32 s5, v0 /*v256*/, 3
    dd 0xd760001c, 0x02010d00    ; 01940: v_readlane_b32 s28, v0 /*v256*/, 6
    dd 0x8b03ff0d, 0x01ffffff    ; 01948: s_and_b32 s3, s13, 0x1ffffff
    dd 0x8b05ff0f, 0x01ffffff    ; 01950: s_and_b32 s5, s15, 0x1ffffff
    dd 0xbeaa0106    ; 01958: s_mov_b64 s[42:43], s[6:7]
    dd 0xd760001e, 0x02011100    ; 0195c: v_readlane_b32 s30, v0 /*v256*/, 8
    dd 0x86049f2a    ; 01964: s_ashr_i32 s4, s42, 31
    dd 0x86069f2b    ; 01968: s_ashr_i32 s6, s43, 31
    dd 0x8b1aff04, 0x0000ffff    ; 0196c: s_and_b32 s26, s4, 0xffff
    dd 0xb0040200    ; 01974: s_movk_i32 s4, 0x200
    dd 0xbe9b0080    ; 01978: s_mov_b32 s27, 0
    dd 0x8c63ff03, 0x80000000    ; 0197c: s_or_b32 s99, s3, 0x80000000
    dd 0x8c67ff05, 0x80000000    ; 01984: s_or_b32 s103, s5, 0x80000000
    dd 0x80831b1e    ; 0198c: s_sub_co_u32 s3, s30, s27
    dd 0x80841b04    ; 01990: s_sub_co_u32 s4, s4, s27
    dd 0xbe850090    ; 01994: s_mov_b32 s5, 16
    dd 0xbee400ff, 0xc0000001    ; 01998: s_mov_b32 s100, 0xc0000001
    dd 0xbe980088    ; 019a0: s_mov_b32 s24, 8
    dd 0x8b5aff06, 0x0000ffff    ; 019a4: s_and_b32 s90, s6, 0xffff
    dd 0x80861b05    ; 019ac: s_sub_co_u32 s6, s5, s27
    dd 0x8a058003    ; 019b0: s_max_i32 s5, s3, 0
    dd 0x85039005    ; 019b4: s_lshr_b32 s3, s5, 16
    dd 0x8a048004    ; 019b8: s_max_i32 s4, s4, 0
    dd 0xd760001f, 0x02011300    ; 019bc: v_readlane_b32 s31, v0 /*v256*/, 9
    dd 0x84159004    ; 019c4: s_lshl_b32 s21, s4, 16
    dd 0x85969004    ; 019c8: s_lshr_b64 s[22:23], s[4:5], 16
    dd 0x8a048006    ; 019cc: s_max_i32 s4, s6, 0
    dd 0x85d69004    ; 019d0: s_lshr_b64 s[86:87], s[4:5], 16
    dd 0xbe9400ff, 0x07900000    ; 019d4: s_mov_b32 s20, 0x7900000
    dd 0xbe9f001e    ; 019dc: s_mov_b32 s31, s30
    dd 0xbe99002a    ; 019e0: s_mov_b32 s25, s42
    dd 0xbee6000e    ; 019e4: s_mov_b32 s102, s14
    dd 0xbee2000c    ; 019e8: s_mov_b32 s98, s12
    dd 0xbed9002b    ; 019ec: s_mov_b32 s89, s43
    dd 0xbee00064    ; 019f0: s_mov_b32 s96, s100
    dd 0xbed4001b    ; 019f4: s_mov_b32 s84, s27
    dd 0xbed80018    ; 019f8: s_mov_b32 s88, s24
    dd 0xbedb001b    ; 019fc: s_mov_b32 s91, s27
    dd 0x8c17ff03, 0x02000000    ; 01a00: s_or_b32 s23, s3, 0x2000000
    dd 0x84559004    ; 01a08: s_lshl_b32 s85, s4, 16
    dd 0x8c57ff03, 0x00100000    ; 01a0c: s_or_b32 s87, s3, 0x100000
    dd 0xd760001d, 0x02010f00    ; 01a14: v_readlane_b32 s29, v0 /*v256*/, 7
    dd 0xbf860100    ; 01a1c: s_set_vgpr_msb 0x100
    dd 0x8104c10b    ; 01a20: s_add_co_i32 s4, s11, -1
    dd 0xbe8600c1    ; 01a24: s_mov_b32 s6, -1
    dd 0xbf0d8004    ; 01a28: s_bitcmp1_b32 s4, 0
    dd 0x980380c1    ; 01a2c: s_cselect_b32 s3, -1, 0
    dd 0xbf870009    ; 01a30: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b057e03    ; 01a34: s_and_b32 s5, s3, exec_lo
    dd 0x980580ff, 0x00008800    ; 01a38: s_cselect_b32 s5, 0x8800, 0
    dd 0xbf042104    ; 01a40: s_cmp_lt_i32 s4, s33
    dd 0x98072180    ; 01a44: s_cselect_b32 s7, 0, s33
    dd 0x98046b68    ; 01a48: s_cselect_b32 s4, s104, vcc_hi
    dd 0x81072607    ; 01a4c: s_add_co_i32 s7, s7, s38
    dd 0x81845e04    ; 01a50: s_sub_co_i32 s4, s4, s94
    dd 0x84078607    ; 01a54: s_lshl_b32 s7, s7, 6
    dd 0xbf870499    ; 01a58: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x81040407    ; 01a5c: s_add_co_i32 s4, s7, s4
    dd 0xbf028f04    ; 01a60: s_cmp_gt_i32 s4, 15
    dd 0xbfa10018    ; 01a64: s_cbranch_scc0 24
    dd 0x81615f05    ; 01a68: s_add_co_i32 s97, s5, s95
    dd 0x81655c05    ; 01a6c: s_add_co_i32 s101, s5, s92
    dd 0xd0710001, 0x7c000000, 0x48441460    ; 01a70: tensor_load_to_lds s[96:99], s[20:27], s[68:71], s[72:75]
    dd 0x7e000000    ; 01a7c: v_nop
    dd 0xb7e11080    ; 01a80: s_addk_co_i32 s97, 0x1080
    dd 0xbfcb000a    ; 01a84: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x48445464    ; 01a88: tensor_load_to_lds s[100:103], s[84:91], s[68:71], s[72:75]
    dd 0x7e000000    ; 01a94: v_nop
    dd 0xb7e50080    ; 01a98: s_addk_co_i32 s101, 0x80
    dd 0xbfcb000a    ; 01a9c: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x504c1460    ; 01aa0: tensor_load_to_lds s[96:99], s[20:27], s[76:79], s[80:83]
    dd 0x7e000000    ; 01aac: v_nop
    dd 0xbfcb000a    ; 01ab0: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x504c5464    ; 01ab4: tensor_load_to_lds s[100:103], s[84:91], s[76:79], s[80:83]
    dd 0x7e000000    ; 01ac0: v_nop
    dd 0xbe860080    ; 01ac4: s_mov_b32 s6, 0
    dd 0xbf8704a9    ; 01ac8: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x8b067e06    ; 01acc: s_and_b32 s6, s6, exec_lo
    dd 0x98068081    ; 01ad0: s_cselect_b32 s6, 1, 0
    dd 0xbf078106    ; 01ad4: s_cmp_lg_u32 s6, 1
    dd 0xbfa20036    ; 01ad8: s_cbranch_scc1 54
    dd 0xbf028004    ; 01adc: s_cmp_gt_i32 s4, 0
    dd 0x98281f44    ; 01ae0: s_cselect_b32 s40, s68, s31
    dd 0xbf028104    ; 01ae4: s_cmp_gt_i32 s4, 1
    dd 0x98291f45    ; 01ae8: s_cselect_b32 s41, s69, s31
    dd 0xbf028204    ; 01aec: s_cmp_gt_i32 s4, 2
    dd 0x982a1f46    ; 01af0: s_cselect_b32 s42, s70, s31
    dd 0xbf028304    ; 01af4: s_cmp_gt_i32 s4, 3
    dd 0x982b1f47    ; 01af8: s_cselect_b32 s43, s71, s31
    dd 0xbf028404    ; 01afc: s_cmp_gt_i32 s4, 4
    dd 0x982c1f48    ; 01b00: s_cselect_b32 s44, s72, s31
    dd 0xbf028504    ; 01b04: s_cmp_gt_i32 s4, 5
    dd 0x982d1f49    ; 01b08: s_cselect_b32 s45, s73, s31
    dd 0xbf028604    ; 01b0c: s_cmp_gt_i32 s4, 6
    dd 0x982e1f4a    ; 01b10: s_cselect_b32 s46, s74, s31
    dd 0xbf028704    ; 01b14: s_cmp_gt_i32 s4, 7
    dd 0x982f1f4b    ; 01b18: s_cselect_b32 s47, s75, s31
    dd 0x81615f05    ; 01b1c: s_add_co_i32 s97, s5, s95
    dd 0x81655c05    ; 01b20: s_add_co_i32 s101, s5, s92
    dd 0xbf028804    ; 01b24: s_cmp_gt_i32 s4, 8
    dd 0xbfcb000a    ; 01b28: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x2c281460    ; 01b2c: tensor_load_to_lds s[96:99], s[20:27], s[40:43], s[44:47]
    dd 0x7e000000    ; 01b38: v_nop
    dd 0xbfcb000a    ; 01b3c: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x2c285464    ; 01b40: tensor_load_to_lds s[100:103], s[84:91], s[40:43], s[44:47]
    dd 0x7e000000    ; 01b4c: v_nop
    dd 0x98281f4c    ; 01b50: s_cselect_b32 s40, s76, s31
    dd 0xbf028904    ; 01b54: s_cmp_gt_i32 s4, 9
    dd 0x98291f4d    ; 01b58: s_cselect_b32 s41, s77, s31
    dd 0xbf028a04    ; 01b5c: s_cmp_gt_i32 s4, 10
    dd 0x982a1f4e    ; 01b60: s_cselect_b32 s42, s78, s31
    dd 0xbf028b04    ; 01b64: s_cmp_gt_i32 s4, 11
    dd 0x982b1f4f    ; 01b68: s_cselect_b32 s43, s79, s31
    dd 0xbf028c04    ; 01b6c: s_cmp_gt_i32 s4, 12
    dd 0x981c1f50    ; 01b70: s_cselect_b32 s28, s80, s31
    dd 0xbf028d04    ; 01b74: s_cmp_gt_i32 s4, 13
    dd 0x981d1f51    ; 01b78: s_cselect_b32 s29, s81, s31
    dd 0xbf068f04    ; 01b7c: s_cmp_eq_u32 s4, 15
    dd 0x981e1f52    ; 01b80: s_cselect_b32 s30, s82, s31
    dd 0xb7e11080    ; 01b84: s_addk_co_i32 s97, 0x1080
    dd 0xb7e50080    ; 01b88: s_addk_co_i32 s101, 0x80
    dd 0xbfcb000a    ; 01b8c: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x1c281460    ; 01b90: tensor_load_to_lds s[96:99], s[20:27], s[40:43], s[28:31]
    dd 0x7e000000    ; 01b9c: v_nop
    dd 0xbfcb000a    ; 01ba0: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x1c285464    ; 01ba4: tensor_load_to_lds s[100:103], s[84:91], s[40:43], s[28:31]
    dd 0x7e000000    ; 01bb0: v_nop
    dd 0xbf860044    ; 01bb4: s_set_vgpr_msb 0x44
    dd 0xbfc6000c    ; 01bb8: s_wait_dscnt 0xc
    dd 0xcc350000, 0x0203f542, 0xcc33002a, 0x0202c5b2    ; 01bbc: v_wmma_scale_f32_16x16x128_f8f6f4 v[42:49] /*v[298:305]*/, v[178:193], v[98:113] /*v[354:369]*/, 0, v66, v250
    dd 0xbf04210b    ; 01bcc: s_cmp_lt_i32 s11, s33
    dd 0x98082180    ; 01bd0: s_cselect_b32 s8, 0, s33
    dd 0x98078080    ; 01bd4: s_cselect_b32 s7, 0, 0
    dd 0x98065d00    ; 01bd8: s_cselect_b32 s6, s0, s93
    dd 0x98052311    ; 01bdc: s_cselect_b32 s5, s17, s35
    dd 0x98042210    ; 01be0: s_cselect_b32 s4, s16, s34
    dd 0xbf864450    ; 01be4: s_set_vgpr_msb 0x4450
    dd 0xbfc60008    ; 01be8: s_wait_dscnt 0x8
    dd 0xcc350000, 0x0203f743, 0xcc33002a, 0x04aaa5a2    ; 01bec: v_wmma_scale_f32_16x16x128_f8f6f4 v[42:49] /*v[298:305]*/, v[162:177], v[82:97], v[42:49] /*v[298:305]*/, v67, v251
    dd 0x84088808    ; 01bfc: s_lshl_b32 s8, s8, 8
    dd 0xbf8702b9    ; 01c00: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(TRANS32_DEP_1)
    dd 0x81880801    ; 01c04: s_sub_co_i32 s8, s1, s8
    dd 0xf4129102, 0x10000000    ; 01c08: s_buffer_load_b512 s[68:83], s[4:7], s8 offset:0x0 nv
    dd 0xbfc60004    ; 01c10: s_wait_dscnt 0x4
    dd 0xcc350000, 0x0203f944, 0xcc33002a, 0x04aac592    ; 01c14: v_wmma_scale_f32_16x16x128_f8f6f4 v[42:49] /*v[298:305]*/, v[146:161], v[98:113], v[42:49] /*v[298:305]*/, v68, v252
    dd 0xbfc60000    ; 01c24: s_wait_dscnt 0x0
    dd 0xbf870005    ; 01c28: s_delay_alu instid0(TRANS32_DEP_1)
    dd 0xcc350000, 0x0203fb45, 0xcc33002a, 0x04aae582    ; 01c2c: v_wmma_scale_f32_16x16x128_f8f6f4 v[42:49] /*v[298:305]*/, v[130:145], v[114:129], v[42:49] /*v[298:305]*/, v69, v253
    dd 0x8b037e03    ; 01c3c: s_and_b32 s3, s3, exec_lo
    dd 0x980380ff, 0x00000900    ; 01c40: s_cselect_b32 s3, 0x900, 0
    dd 0xbf94ffff    ; 01c48: s_barrier_wait 0xffff
    dd 0xbf88ff83    ; 01c4c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf865000    ; 01c50: s_set_vgpr_msb 0x5000
    dd 0xcf412003, 0x004c0003, 0x47544d46    ; 01c54: v_dual_add_nc_u32 v70, s3, v76 :: v_dual_bitop2_b32 v71, s3, v77 bitop3:0x54
    dd 0xbf870111    ; 01c60: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x38908cff, 0x00022000    ; 01c64: v_or_b32_e32 v72, 0x22000, v70
    dd 0x4a8e8eff, 0x00022800    ; 01c6c: v_add_nc_u32_e32 v71, 0x22800, v71
    dd 0x4b848cff, 0x00022200    ; 01c74: v_add_nc_u32_e32 v194, 0x22200, v70
    dd 0x39868cff, 0x00022400    ; 01c7c: v_or_b32_e32 v195, 0x22400, v70
    dd 0x4b8c8cff, 0x00022600    ; 01c84: v_add_nc_u32_e32 v198, 0x22600, v70
    dd 0xbf880f9f    ; 01c8c: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc0000, 0xca000048    ; 01c90: ds_load_b128 v[202:205], v72
    dd 0xbf88ff83    ; 01c98: s_wait_alu depctr_vm_vsrc(0)
    dd 0xdbfc0000, 0x46000047    ; 01c9c: ds_load_b128 v[70:73], v71
    dd 0xdbfc0000, 0xce0000c2    ; 01ca4: ds_load_b128 v[206:209], v194
    dd 0xbf88ff83    ; 01cac: s_wait_alu depctr_vm_vsrc(0)
    dd 0xdbfc0000, 0xc20000c3    ; 01cb0: ds_load_b128 v[194:197], v195
    dd 0xdbfc0000, 0xc60000c6    ; 01cb8: ds_load_b128 v[198:201], v198
    dd 0xbf860044    ; 01cc0: s_set_vgpr_msb 0x44
    dd 0x4a3cf20a    ; 01cc4: v_add_nc_u32_e32 v30 /*v286*/, s10, v121 /*v377*/
    dd 0xbf864400    ; 01cc8: s_set_vgpr_msb 0x4400
    dd 0xbfc60003    ; 01ccc: s_wait_dscnt 0x3
    dd 0xd62a00da, 0x05228f46    ; 01cd0: v_max3_num_f32 v218, v70, v71, v72
    dd 0xbf881f9f    ; 01cd8: s_wait_alu depctr_va_vdst(1)
    dd 0xbf860041    ; 01cdc: s_set_vgpr_msb 0x41
    dd 0xdbf00000, 0x5a00001e    ; 01ce0: ds_load_tr16_b128 v[90:93] /*v[346:349]*/, v30 /*v286*/
    dd 0xdbf00010, 0x5200001e    ; 01ce8: ds_load_tr16_b128 v[82:85] /*v[338:341]*/, v30 /*v286*/ offset:16
    dd 0xdbf00020, 0x4a00001e    ; 01cf0: ds_load_tr16_b128 v[74:77] /*v[330:333]*/, v30 /*v286*/ offset:32
    dd 0xdbf00030, 0x3a00001e    ; 01cf8: ds_load_tr16_b128 v[58:61] /*v[314:317]*/, v30 /*v286*/ offset:48
    dd 0xdbf01100, 0x5e00001e    ; 01d00: ds_load_tr16_b128 v[94:97] /*v[350:353]*/, v30 /*v286*/ offset:4352
    dd 0xdbf01110, 0x5600001e    ; 01d08: ds_load_tr16_b128 v[86:89] /*v[342:345]*/, v30 /*v286*/ offset:4368
    dd 0xdbf01120, 0x4e00001e    ; 01d10: ds_load_tr16_b128 v[78:81] /*v[334:337]*/, v30 /*v286*/ offset:4384
    dd 0xdbf01130, 0x3e00001e    ; 01d18: ds_load_tr16_b128 v[62:65] /*v[318:321]*/, v30 /*v286*/ offset:4400
    dd 0xdbf00040, 0x4200001e    ; 01d20: ds_load_tr16_b128 v[66:69] /*v[322:325]*/, v30 /*v286*/ offset:64
    dd 0xdbf01140, 0x4600001e    ; 01d28: ds_load_tr16_b128 v[70:73] /*v[326:329]*/, v30 /*v286*/ offset:4416
    dd 0xdbf00050, 0x3200001e    ; 01d30: ds_load_tr16_b128 v[50:53] /*v[306:309]*/, v30 /*v286*/ offset:80
    dd 0xdbf01150, 0x3600001e    ; 01d38: ds_load_tr16_b128 v[54:57] /*v[310:313]*/, v30 /*v286*/ offset:4432
    dd 0xdbf00060, 0x2200001e    ; 01d40: ds_load_tr16_b128 v[34:37] /*v[290:293]*/, v30 /*v286*/ offset:96
    dd 0xdbf01160, 0x2600001e    ; 01d48: ds_load_tr16_b128 v[38:41] /*v[294:297]*/, v30 /*v286*/ offset:4448
    dd 0xbf864101    ; 01d50: s_set_vgpr_msb 0x4101
    dd 0xdbf00070, 0xd200001e    ; 01d54: ds_load_tr16_b128 v[210:213], v30 /*v286*/ offset:112
    dd 0xdbf01170, 0xd600001e    ; 01d5c: ds_load_tr16_b128 v[214:217], v30 /*v286*/ offset:4464
    dd 0xbf860140    ; 01d64: s_set_vgpr_msb 0x140
    dd 0x2cf893da    ; 01d68: v_max_num_f32_e32 v124 /*v380*/, v218, v73
    dd 0xbf880f9f    ; 01d6c: s_wait_alu depctr_va_vdst(0)
    dd 0xbf864001    ; 01d70: s_set_vgpr_msb 0x4001
    dd 0xdbf02200, 0xda00001e    ; 01d74: ds_load_tr16_b128 v[218:221], v30 /*v286*/ offset:8704
    dd 0xdbf03300, 0xde00001e    ; 01d7c: ds_load_tr16_b128 v[222:225], v30 /*v286*/ offset:13056
    dd 0xdbf02210, 0xe200001e    ; 01d84: ds_load_tr16_b128 v[226:229], v30 /*v286*/ offset:8720
    dd 0xdbf03310, 0xe600001e    ; 01d8c: ds_load_tr16_b128 v[230:233], v30 /*v286*/ offset:13072
    dd 0xdbf02220, 0xea00001e    ; 01d94: ds_load_tr16_b128 v[234:237], v30 /*v286*/ offset:8736
    dd 0xdbf03320, 0xee00001e    ; 01d9c: ds_load_tr16_b128 v[238:241], v30 /*v286*/ offset:13088
    dd 0xdbf02230, 0xf200001e    ; 01da4: ds_load_tr16_b128 v[242:245], v30 /*v286*/ offset:8752
    dd 0xdbf03330, 0xf600001e    ; 01dac: ds_load_tr16_b128 v[246:249], v30 /*v286*/ offset:13104
    dd 0xbf860145    ; 01db4: s_set_vgpr_msb 0x145
    dd 0xdbf02240, 0x0200001e    ; 01db8: ds_load_tr16_b128 v[2:5] /*v[258:261]*/, v30 /*v286*/ offset:8768
    dd 0xdbf03340, 0x0600001e    ; 01dc0: ds_load_tr16_b128 v[6:9] /*v[262:265]*/, v30 /*v286*/ offset:13120
    dd 0xdbf02250, 0x0a00001e    ; 01dc8: ds_load_tr16_b128 v[10:13] /*v[266:269]*/, v30 /*v286*/ offset:8784
    dd 0xdbf03350, 0x0e00001e    ; 01dd0: ds_load_tr16_b128 v[14:17] /*v[270:273]*/, v30 /*v286*/ offset:13136
    dd 0xdbf02260, 0x1200001e    ; 01dd8: ds_load_tr16_b128 v[18:21] /*v[274:277]*/, v30 /*v286*/ offset:8800
    dd 0xdbf03360, 0x1600001e    ; 01de0: ds_load_tr16_b128 v[22:25] /*v[278:281]*/, v30 /*v286*/ offset:13152
    dd 0xdbf02270, 0x1a00001e    ; 01de8: ds_load_tr16_b128 v[26:29] /*v[282:285]*/, v30 /*v286*/ offset:8816
    dd 0xbf88ff83    ; 01df0: s_wait_alu depctr_vm_vsrc(0)
    dd 0xdbf03370, 0x1e00001e    ; 01df4: ds_load_tr16_b128 v[30:33] /*v[286:289]*/, v30 /*v286*/ offset:13168
    dd 0x7c3aeb7c    ; 01dfc: v_cmp_neq_f32_e32 vcc_lo, v124 /*v380*/, v117 /*v373*/
    dd 0xbf864500    ; 01e00: s_set_vgpr_msb 0x4500
    dd 0xbfa3fd3d    ; 01e04: s_cbranch_vccz 64829
    dd 0xbf860004    ; 01e08: s_set_vgpr_msb 4
    dd 0x088ef947    ; 01e0c: v_sub_f32_e32 v71, v71, v124 /*v380*/
    dd 0xbe8300ff, 0xffff0000    ; 01e10: s_mov_b32 s3, 0xffff0000
    dd 0xbf860440    ; 01e18: s_set_vgpr_msb 0x440
    dd 0xcf452090, 0x00cc0003, 0x8340cc82    ; 01e1c: v_dual_lshlrev_b32 v130 /*v386*/, 16, v204 :: v_dual_bitop2_b32 v131 /*v387*/, s3, v204 bitop3:0x40
    dd 0xbe8300ff, 0xffff0000    ; 01e28: s_mov_b32 s3, 0xffff0000
    dd 0xbf870009    ; 01e30: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf452090, 0x00cd0003, 0x8540cd84    ; 01e34: v_dual_lshlrev_b32 v132 /*v388*/, 16, v205 :: v_dual_bitop2_b32 v133 /*v389*/, s3, v205 bitop3:0x40
    dd 0xbe8300ff, 0xffff0000    ; 01e40: s_mov_b32 s3, 0xffff0000
    dd 0xbf864000    ; 01e48: s_set_vgpr_msb 0x4000
    dd 0xbfc60022    ; 01e4c: s_wait_dscnt 0x22
    dd 0xcf452090, 0x00ce0003, 0xcd40cecc    ; 01e50: v_dual_lshlrev_b32 v204, 16, v206 :: v_dual_bitop2_b32 v205, s3, v206 bitop3:0x40
    dd 0x7f9c4b47    ; 01e5c: v_exp_f32_e32 v206, v71
    dd 0x7e000000    ; 01e60: v_nop
    dd 0xbf860004    ; 01e64: s_set_vgpr_msb 4
    dd 0x088ef948    ; 01e68: v_sub_f32_e32 v71, v72, v124 /*v380*/
    dd 0xbf860445    ; 01e6c: s_set_vgpr_msb 0x445
    dd 0xcf145175, 0x007c017b, 0x7b007c75    ; 01e70: v_dual_sub_f32 v117 /*v373*/, v117 /*v373*/, v124 /*v380*/ :: v_dual_sub_f32 v123 /*v379*/, v123 /*v379*/, v124 /*v380*/
    dd 0xbf864544    ; 01e7c: s_set_vgpr_msb 0x4544
    dd 0x08faf946    ; 01e80: v_sub_f32_e32 v125 /*v381*/, v70, v124 /*v380*/
    dd 0xbe8300ff, 0xffff0000    ; 01e84: s_mov_b32 s3, 0xffff0000
    dd 0xbf864440    ; 01e8c: s_set_vgpr_msb 0x4440
    dd 0xcf452090, 0x00ca0003, 0x7f40ca7e    ; 01e90: v_dual_lshlrev_b32 v126 /*v382*/, 16, v202 :: v_dual_bitop2_b32 v127 /*v383*/, s3, v202 bitop3:0x40
    dd 0xbf864004    ; 01e9c: s_set_vgpr_msb 0x4004
    dd 0x7e904b47    ; 01ea0: v_exp_f32_e32 v72, v71
    dd 0x7e000000    ; 01ea4: v_nop
    dd 0x088ef949    ; 01ea8: v_sub_f32_e32 v71, v73, v124 /*v380*/
    dd 0xbf860401    ; 01eac: s_set_vgpr_msb 0x401
    dd 0x7e8c4b75    ; 01eb0: v_exp_f32_e32 v70, v117 /*v373*/
    dd 0xbe8300ff, 0xffff0000    ; 01eb4: s_mov_b32 s3, 0xffff0000
    dd 0xbf860140    ; 01ebc: s_set_vgpr_msb 0x140
    dd 0xcf452090, 0x00d00003, 0x8940d088    ; 01ec0: v_dual_lshlrev_b32 v136 /*v392*/, 16, v208 :: v_dual_bitop2_b32 v137 /*v393*/, s3, v208 bitop3:0x40
    dd 0xbf864001    ; 01ecc: s_set_vgpr_msb 0x4001
    dd 0x7f944b7d    ; 01ed0: v_exp_f32_e32 v202, v125 /*v381*/
    dd 0xbe8300ff, 0xffff0000    ; 01ed4: s_mov_b32 s3, 0xffff0000
    dd 0xbf860140    ; 01edc: s_set_vgpr_msb 0x140
    dd 0xcf452090, 0x00d10003, 0x8b40d18a    ; 01ee0: v_dual_lshlrev_b32 v138 /*v394*/, 16, v209 :: v_dual_bitop2_b32 v139 /*v395*/, s3, v209 bitop3:0x40
    dd 0xbe8300ff, 0xffff0000    ; 01eec: s_mov_b32 s3, 0xffff0000
    dd 0xbf864000    ; 01ef4: s_set_vgpr_msb 0x4000
    dd 0xbfc60021    ; 01ef8: s_wait_dscnt 0x21
    dd 0xcf452090, 0x00c20003, 0xd140c2d0    ; 01efc: v_dual_lshlrev_b32 v208, 16, v194 :: v_dual_bitop2_b32 v209, s3, v194 bitop3:0x40
    dd 0xbe8300ff, 0xffff0000    ; 01f08: s_mov_b32 s3, 0xffff0000
    dd 0xbf860040    ; 01f10: s_set_vgpr_msb 64
    dd 0xcf452090, 0x00c30003, 0x8d40c38c    ; 01f14: v_dual_lshlrev_b32 v140 /*v396*/, 16, v195 :: v_dual_bitop2_b32 v141 /*v397*/, s3, v195 bitop3:0x40
    dd 0xbe8300ff, 0xffff0000    ; 01f20: s_mov_b32 s3, 0xffff0000
    dd 0xbf864000    ; 01f28: s_set_vgpr_msb 0x4000
    dd 0xcf452090, 0x00c40003, 0xc340c4c2    ; 01f2c: v_dual_lshlrev_b32 v194, 16, v196 :: v_dual_bitop2_b32 v195, s3, v196 bitop3:0x40
    dd 0xbe8300ff, 0xffff0000    ; 01f38: s_mov_b32 s3, 0xffff0000
    dd 0xbf860040    ; 01f40: s_set_vgpr_msb 64
    dd 0xcf452090, 0x00c50003, 0x8f40c58e    ; 01f44: v_dual_lshlrev_b32 v142 /*v398*/, 16, v197 :: v_dual_bitop2_b32 v143 /*v399*/, s3, v197 bitop3:0x40
    dd 0xbe8300ff, 0xffff0000    ; 01f50: s_mov_b32 s3, 0xffff0000
    dd 0xbf864000    ; 01f58: s_set_vgpr_msb 0x4000
    dd 0xbfc60020    ; 01f5c: s_wait_dscnt 0x20
    dd 0xcf452090, 0x00c60003, 0xc540c6c4    ; 01f60: v_dual_lshlrev_b32 v196, 16, v198 :: v_dual_bitop2_b32 v197, s3, v198 bitop3:0x40
    dd 0x7f8c4b47    ; 01f6c: v_exp_f32_e32 v198, v71
    dd 0xbe8300ff, 0xffff0000    ; 01f70: s_mov_b32 s3, 0xffff0000
    dd 0xbf860041    ; 01f78: s_set_vgpr_msb 0x41
    dd 0xcf452090, 0x00cb0003, 0x8140cb80    ; 01f7c: v_dual_lshlrev_b32 v128 /*v384*/, 16, v203 :: v_dual_bitop2_b32 v129 /*v385*/, s3, v203 bitop3:0x40
    dd 0xbe8300ff, 0xffff0000    ; 01f88: s_mov_b32 s3, 0xffff0000
    dd 0xbf8704a9    ; 01f90: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x00cf0003, 0x8740cf86    ; 01f94: v_dual_lshlrev_b32 v134 /*v390*/, 16, v207 :: v_dual_bitop2_b32 v135 /*v391*/, s3, v207 bitop3:0x40
    dd 0xbe8300ff, 0xffff0000    ; 01fa0: s_mov_b32 s3, 0xffff0000
    dd 0xcf452090, 0x00c70003, 0x9140c790    ; 01fa8: v_dual_lshlrev_b32 v144 /*v400*/, 16, v199 :: v_dual_bitop2_b32 v145 /*v401*/, s3, v199 bitop3:0x40
    dd 0xbe8300ff, 0xffff0000    ; 01fb4: s_mov_b32 s3, 0xffff0000
    dd 0xbf8704a9    ; 01fbc: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x00c80003, 0x9340c892    ; 01fc0: v_dual_lshlrev_b32 v146 /*v402*/, 16, v200 :: v_dual_bitop2_b32 v147 /*v403*/, s3, v200 bitop3:0x40
    dd 0xbe8300ff, 0xffff0000    ; 01fcc: s_mov_b32 s3, 0xffff0000
    dd 0xcf452090, 0x00c90003, 0x9540c994    ; 01fd4: v_dual_lshlrev_b32 v148 /*v404*/, 16, v201 :: v_dual_bitop2_b32 v149 /*v405*/, s3, v201 bitop3:0x40
    dd 0x7eea4b7b    ; 01fe0: v_exp_f32_e32 v117 /*v373*/, v123 /*v379*/
    dd 0xbf864100    ; 01fe4: s_set_vgpr_msb 0x4100
    dd 0xcc284020, 0x0a028d20    ; 01fe8: v_pk_mul_f32 v[32:33], v[32:33], v[70:71] op_sel_hi:[1,0]
    dd 0xcc28401e, 0x0a028d1e    ; 01ff0: v_pk_mul_f32 v[30:31], v[30:31], v[70:71] op_sel_hi:[1,0]
    dd 0xcc28401c, 0x0a028d1c    ; 01ff8: v_pk_mul_f32 v[28:29], v[28:29], v[70:71] op_sel_hi:[1,0]
    dd 0xcc28401a, 0x0a028d1a    ; 02000: v_pk_mul_f32 v[26:27], v[26:27], v[70:71] op_sel_hi:[1,0]
    dd 0xcc284018, 0x0a028d18    ; 02008: v_pk_mul_f32 v[24:25], v[24:25], v[70:71] op_sel_hi:[1,0]
    dd 0xcc284016, 0x0a028d16    ; 02010: v_pk_mul_f32 v[22:23], v[22:23], v[70:71] op_sel_hi:[1,0]
    dd 0xcc284014, 0x0a028d14    ; 02018: v_pk_mul_f32 v[20:21], v[20:21], v[70:71] op_sel_hi:[1,0]
    dd 0xcc284012, 0x0a028d12    ; 02020: v_pk_mul_f32 v[18:19], v[18:19], v[70:71] op_sel_hi:[1,0]
    dd 0xcc284010, 0x0a028d10    ; 02028: v_pk_mul_f32 v[16:17], v[16:17], v[70:71] op_sel_hi:[1,0]
    dd 0xcc28400e, 0x0a028d0e    ; 02030: v_pk_mul_f32 v[14:15], v[14:15], v[70:71] op_sel_hi:[1,0]
    dd 0xcc28400c, 0x0a028d0c    ; 02038: v_pk_mul_f32 v[12:13], v[12:13], v[70:71] op_sel_hi:[1,0]
    dd 0xcc28400a, 0x0a028d0a    ; 02040: v_pk_mul_f32 v[10:11], v[10:11], v[70:71] op_sel_hi:[1,0]
    dd 0xcc284008, 0x0a028d08    ; 02048: v_pk_mul_f32 v[8:9], v[8:9], v[70:71] op_sel_hi:[1,0]
    dd 0xcc284006, 0x0a028d06    ; 02050: v_pk_mul_f32 v[6:7], v[6:7], v[70:71] op_sel_hi:[1,0]
    dd 0xcc284004, 0x0a028d04    ; 02058: v_pk_mul_f32 v[4:5], v[4:5], v[70:71] op_sel_hi:[1,0]
    dd 0xcc284002, 0x0a028d02    ; 02060: v_pk_mul_f32 v[2:3], v[2:3], v[70:71] op_sel_hi:[1,0]
    dd 0xcc284040, 0x0a028d40    ; 02068: v_pk_mul_f32 v[64:65], v[64:65], v[70:71] op_sel_hi:[1,0]
    dd 0xcc28403e, 0x0a028d3e    ; 02070: v_pk_mul_f32 v[62:63], v[62:63], v[70:71] op_sel_hi:[1,0]
    dd 0xcc28403c, 0x0a028d3c    ; 02078: v_pk_mul_f32 v[60:61], v[60:61], v[70:71] op_sel_hi:[1,0]
    dd 0xcc28403a, 0x0a028d3a    ; 02080: v_pk_mul_f32 v[58:59], v[58:59], v[70:71] op_sel_hi:[1,0]
    dd 0xcc284038, 0x0a028d38    ; 02088: v_pk_mul_f32 v[56:57], v[56:57], v[70:71] op_sel_hi:[1,0]
    dd 0xcc284036, 0x0a028d36    ; 02090: v_pk_mul_f32 v[54:55], v[54:55], v[70:71] op_sel_hi:[1,0]
    dd 0xcc284034, 0x0a028d34    ; 02098: v_pk_mul_f32 v[52:53], v[52:53], v[70:71] op_sel_hi:[1,0]
    dd 0xcc284032, 0x0a028d32    ; 020a0: v_pk_mul_f32 v[50:51], v[50:51], v[70:71] op_sel_hi:[1,0]
    dd 0xcc284030, 0x0a028d30    ; 020a8: v_pk_mul_f32 v[48:49], v[48:49], v[70:71] op_sel_hi:[1,0]
    dd 0xcc28402e, 0x0a028d2e    ; 020b0: v_pk_mul_f32 v[46:47], v[46:47], v[70:71] op_sel_hi:[1,0]
    dd 0xcc28402c, 0x0a028d2c    ; 020b8: v_pk_mul_f32 v[44:45], v[44:45], v[70:71] op_sel_hi:[1,0]
    dd 0xcc28402a, 0x0a028d2a    ; 020c0: v_pk_mul_f32 v[42:43], v[42:43], v[70:71] op_sel_hi:[1,0]
    dd 0xcc284028, 0x0a028d28    ; 020c8: v_pk_mul_f32 v[40:41], v[40:41], v[70:71] op_sel_hi:[1,0]
    dd 0xcc284026, 0x0a028d26    ; 020d0: v_pk_mul_f32 v[38:39], v[38:39], v[70:71] op_sel_hi:[1,0]
    dd 0xcc284024, 0x0a028d24    ; 020d8: v_pk_mul_f32 v[36:37], v[36:37], v[70:71] op_sel_hi:[1,0]
    dd 0xcc284022, 0x0a028d22    ; 020e0: v_pk_mul_f32 v[34:35], v[34:35], v[70:71] op_sel_hi:[1,0]
    dd 0xbf860041    ; 020e8: s_set_vgpr_msb 0x41
    dd 0x10028d01    ; 020ec: v_mul_f32_e32 v1 /*v257*/, v1 /*v257*/, v70
    dd 0xbf864104    ; 020f0: s_set_vgpr_msb 0x4104
    dd 0xcc284046, 0x1202fdca    ; 020f4: v_pk_mul_f32 v[70:71], v[202:203], v[126:127] /*v[382:383]*/ op_sel_hi:[0,1]
    dd 0xcc2840c8, 0x120301ca    ; 020fc: v_pk_mul_f32 v[200:201], v[202:203], v[128:129] /*v[384:385]*/ op_sel_hi:[0,1]
    dd 0xbf860444    ; 02104: s_set_vgpr_msb 0x444
    dd 0xcc28407e, 0x120305ca    ; 02108: v_pk_mul_f32 v[126:127] /*v[382:383]*/, v[202:203], v[130:131] /*v[386:387]*/ op_sel_hi:[0,1]
    dd 0xcc284080, 0x120309ca    ; 02110: v_pk_mul_f32 v[128:129] /*v[384:385]*/, v[202:203], v[132:133] /*v[388:389]*/ op_sel_hi:[0,1]
    dd 0xbf864440    ; 02118: s_set_vgpr_msb 0x4440
    dd 0xcc284082, 0x120399ce    ; 0211c: v_pk_mul_f32 v[130:131] /*v[386:387]*/, v[206:207], v[204:205] op_sel_hi:[0,1]
    dd 0xbf864044    ; 02124: s_set_vgpr_msb 0x4044
    dd 0xcc284084, 0x12030dce    ; 02128: v_pk_mul_f32 v[132:133] /*v[388:389]*/, v[206:207], v[134:135] /*v[390:391]*/ op_sel_hi:[0,1]
    dd 0xcc284086, 0x120311ce    ; 02130: v_pk_mul_f32 v[134:135] /*v[390:391]*/, v[206:207], v[136:137] /*v[392:393]*/ op_sel_hi:[0,1]
    dd 0xcc284088, 0x120315ce    ; 02138: v_pk_mul_f32 v[136:137] /*v[392:393]*/, v[206:207], v[138:139] /*v[394:395]*/ op_sel_hi:[0,1]
    dd 0xbf864440    ; 02140: s_set_vgpr_msb 0x4440
    dd 0xcc28408a, 0x1203a148    ; 02144: v_pk_mul_f32 v[138:139] /*v[394:395]*/, v[72:73], v[208:209] op_sel_hi:[0,1]
    dd 0xbf864044    ; 0214c: s_set_vgpr_msb 0x4044
    dd 0xcc28408c, 0x12031948    ; 02150: v_pk_mul_f32 v[140:141] /*v[396:397]*/, v[72:73], v[140:141] /*v[396:397]*/ op_sel_hi:[0,1]
    dd 0xbf864440    ; 02158: s_set_vgpr_msb 0x4440
    dd 0xcc284096, 0x12038548    ; 0215c: v_pk_mul_f32 v[150:151] /*v[406:407]*/, v[72:73], v[194:195] op_sel_hi:[0,1]
    dd 0xbf864004    ; 02164: s_set_vgpr_msb 0x4004
    dd 0xcc284048, 0x12031d48    ; 02168: v_pk_mul_f32 v[72:73], v[72:73], v[142:143] /*v[398:399]*/ op_sel_hi:[0,1]
    dd 0xbf860440    ; 02170: s_set_vgpr_msb 0x440
    dd 0xcc28408e, 0x120389c6    ; 02174: v_pk_mul_f32 v[142:143] /*v[398:399]*/, v[198:199], v[196:197] op_sel_hi:[0,1]
    dd 0xbf864044    ; 0217c: s_set_vgpr_msb 0x4044
    dd 0xcc284090, 0x120321c6    ; 02180: v_pk_mul_f32 v[144:145] /*v[400:401]*/, v[198:199], v[144:145] /*v[400:401]*/ op_sel_hi:[0,1]
    dd 0xcc284092, 0x120325c6    ; 02188: v_pk_mul_f32 v[146:147] /*v[402:403]*/, v[198:199], v[146:147] /*v[402:403]*/ op_sel_hi:[0,1]
    dd 0xcc284094, 0x120329c6    ; 02190: v_pk_mul_f32 v[148:149] /*v[404:405]*/, v[198:199], v[148:149] /*v[404:405]*/ op_sel_hi:[0,1]
    dd 0xbf864445    ; 02198: s_set_vgpr_msb 0x4445
    dd 0x10eceb76    ; 0219c: v_mul_f32_e32 v118 /*v374*/, v118 /*v374*/, v117 /*v373*/
    dd 0xbf864500    ; 021a0: s_set_vgpr_msb 0x4500
    dd 0xd76d00ca, 0x02028f46    ; 021a4: v_cvt_pk_bf16_f32 v202, v70, v71
    dd 0xd76d00cb, 0x020393c8    ; 021ac: v_cvt_pk_bf16_f32 v203, v200, v201
    dd 0xbf860005    ; 021b4: s_set_vgpr_msb 5
    dd 0xd76d00cc, 0x0202ff7e    ; 021b8: v_cvt_pk_bf16_f32 v204, v126 /*v382*/, v127 /*v383*/
    dd 0xd76d00cd, 0x02030380    ; 021c0: v_cvt_pk_bf16_f32 v205, v128 /*v384*/, v129 /*v385*/
    dd 0xd76d00ce, 0x02030782    ; 021c8: v_cvt_pk_bf16_f32 v206, v130 /*v386*/, v131 /*v387*/
    dd 0xd76d00cf, 0x02030b84    ; 021d0: v_cvt_pk_bf16_f32 v207, v132 /*v388*/, v133 /*v389*/
    dd 0xd76d00d0, 0x02030f86    ; 021d8: v_cvt_pk_bf16_f32 v208, v134 /*v390*/, v135 /*v391*/
    dd 0xd76d00d1, 0x02031388    ; 021e0: v_cvt_pk_bf16_f32 v209, v136 /*v392*/, v137 /*v393*/
    dd 0xd76d00c2, 0x0203178a    ; 021e8: v_cvt_pk_bf16_f32 v194, v138 /*v394*/, v139 /*v395*/
    dd 0xd76d00c3, 0x02031b8c    ; 021f0: v_cvt_pk_bf16_f32 v195, v140 /*v396*/, v141 /*v397*/
    dd 0xd76d00c4, 0x02032f96    ; 021f8: v_cvt_pk_bf16_f32 v196, v150 /*v406*/, v151 /*v407*/
    dd 0xbf860500    ; 02200: s_set_vgpr_msb 0x500
    dd 0xd76d00c5, 0x02029348    ; 02204: v_cvt_pk_bf16_f32 v197, v72, v73
    dd 0xbf860005    ; 0220c: s_set_vgpr_msb 5
    dd 0xd76d00c6, 0x02031f8e    ; 02210: v_cvt_pk_bf16_f32 v198, v142 /*v398*/, v143 /*v399*/
    dd 0xd76d00c7, 0x02032390    ; 02218: v_cvt_pk_bf16_f32 v199, v144 /*v400*/, v145 /*v401*/
    dd 0xd76d00c8, 0x02032792    ; 02220: v_cvt_pk_bf16_f32 v200, v146 /*v402*/, v147 /*v403*/
    dd 0xd76d00c9, 0x02032b94    ; 02228: v_cvt_pk_bf16_f32 v201, v148 /*v404*/, v149 /*v405*/
    dd 0xbf860541    ; 02230: s_set_vgpr_msb 0x541
    dd 0x7eea037c    ; 02234: v_mov_b32_e32 v117 /*v373*/, v124 /*v380*/
    dd 0xbf864100    ; 02238: s_set_vgpr_msb 0x4100
    dd 0xbfa0fc2f    ; 0223c: s_branch 64559
    dd 0x8b6a0a7e    ; 02240: s_and_b32 vcc_lo, exec_lo, s10
    dd 0xbfa4000a    ; 02244: s_cbranch_vccnz 10
    dd 0xbfa00061    ; 02248: s_branch 97
    dd 0xbf860001    ; 0224c: s_set_vgpr_msb 1
    dd 0xd760003a, 0x02011900    ; 02250: v_readlane_b32 s58, v0 /*v256*/, 12
    dd 0xd760003b, 0x02011b00    ; 02258: v_readlane_b32 s59, v0 /*v256*/, 13
    dd 0xd7600014, 0x02011d00    ; 02260: v_readlane_b32 s20, v0 /*v256*/, 14
    dd 0xbf860100    ; 02268: s_set_vgpr_msb 0x100
    dd 0xbfa00058    ; 0226c: s_branch 88
    dd 0xbea40080    ; 02270: s_mov_b32 s36, 0
    dd 0xbe800138    ; 02274: s_mov_b64 s[0:1], s[56:57]
    dd 0xbea50024    ; 02278: s_mov_b32 s37, s36
    dd 0xbea60024    ; 0227c: s_mov_b32 s38, s36
    dd 0xbea70024    ; 02280: s_mov_b32 s39, s36
    dd 0xbea80024    ; 02284: s_mov_b32 s40, s36
    dd 0xbea90024    ; 02288: s_mov_b32 s41, s36
    dd 0xbeaa0024    ; 0228c: s_mov_b32 s42, s36
    dd 0xbeab0024    ; 02290: s_mov_b32 s43, s36
    dd 0xbeac0024    ; 02294: s_mov_b32 s44, s36
    dd 0xbead0024    ; 02298: s_mov_b32 s45, s36
    dd 0xbeae0024    ; 0229c: s_mov_b32 s46, s36
    dd 0xbeaf0024    ; 022a0: s_mov_b32 s47, s36
    dd 0xbeb00024    ; 022a4: s_mov_b32 s48, s36
    dd 0xbeb10024    ; 022a8: s_mov_b32 s49, s36
    dd 0xbeb20024    ; 022ac: s_mov_b32 s50, s36
    dd 0xbeb30024    ; 022b0: s_mov_b32 s51, s36
    dd 0xbeb40024    ; 022b4: s_mov_b32 s52, s36
    dd 0xbeb50024    ; 022b8: s_mov_b32 s53, s36
    dd 0xbeb60024    ; 022bc: s_mov_b32 s54, s36
    dd 0xbeb70024    ; 022c0: s_mov_b32 s55, s36
    dd 0xbeb80024    ; 022c4: s_mov_b32 s56, s36
    dd 0xbeb90024    ; 022c8: s_mov_b32 s57, s36
    dd 0xbe82013a    ; 022cc: s_mov_b64 s[2:3], s[58:59]
    dd 0xbeba0024    ; 022d0: s_mov_b32 s58, s36
    dd 0xbebb0024    ; 022d4: s_mov_b32 s59, s36
    dd 0xbebc0024    ; 022d8: s_mov_b32 s60, s36
    dd 0xbebd0024    ; 022dc: s_mov_b32 s61, s36
    dd 0xbe84003e    ; 022e0: s_mov_b32 s4, s62
    dd 0xbebe0024    ; 022e4: s_mov_b32 s62, s36
    dd 0xbebf0024    ; 022e8: s_mov_b32 s63, s36
    dd 0xbec00024    ; 022ec: s_mov_b32 s64, s36
    dd 0xbec10024    ; 022f0: s_mov_b32 s65, s36
    dd 0xbec20024    ; 022f4: s_mov_b32 s66, s36
    dd 0xbec30024    ; 022f8: s_mov_b32 s67, s36
    dd 0x7e443a24    ; 022fc: v_mov_b64_e32 v[34:35], s[36:37]
    dd 0x7e483a26    ; 02300: v_mov_b64_e32 v[36:37], s[38:39]
    dd 0x7e4c3a28    ; 02304: v_mov_b64_e32 v[38:39], s[40:41]
    dd 0x7e503a2a    ; 02308: v_mov_b64_e32 v[40:41], s[42:43]
    dd 0x7e543a2c    ; 0230c: v_mov_b64_e32 v[42:43], s[44:45]
    dd 0x7e583a2e    ; 02310: v_mov_b64_e32 v[44:45], s[46:47]
    dd 0x7e5c3a30    ; 02314: v_mov_b64_e32 v[46:47], s[48:49]
    dd 0x7e603a32    ; 02318: v_mov_b64_e32 v[48:49], s[50:51]
    dd 0x7e643a34    ; 0231c: v_mov_b64_e32 v[50:51], s[52:53]
    dd 0x7e683a36    ; 02320: v_mov_b64_e32 v[52:53], s[54:55]
    dd 0x7e6c3a38    ; 02324: v_mov_b64_e32 v[54:55], s[56:57]
    dd 0x7e703a3a    ; 02328: v_mov_b64_e32 v[56:57], s[58:59]
    dd 0x7e743a3c    ; 0232c: v_mov_b64_e32 v[58:59], s[60:61]
    dd 0x7e783a3e    ; 02330: v_mov_b64_e32 v[60:61], s[62:63]
    dd 0x7e7c3a40    ; 02334: v_mov_b64_e32 v[62:63], s[64:65]
    dd 0x7e803a42    ; 02338: v_mov_b64_e32 v[64:65], s[66:67]
    dd 0xd60b0002, 0x0541ff4f, 0x00000088    ; 0233c: v_mad_u32_u24 v2, v79, 0x88, v80
    dd 0x7e083b24    ; 02348: v_mov_b64_e32 v[4:5], v[36:37]
    dd 0x7e0c3b26    ; 0234c: v_mov_b64_e32 v[6:7], v[38:39]
    dd 0x7e103b28    ; 02350: v_mov_b64_e32 v[8:9], v[40:41]
    dd 0x7e143b2a    ; 02354: v_mov_b64_e32 v[10:11], v[42:43]
    dd 0xbf860040    ; 02358: s_set_vgpr_msb 64
    dd 0xd6470079, 0x02069d02    ; 0235c: v_add_lshl_u32 v121 /*v377*/, v2, v78, 1
    dd 0xbf864000    ; 02364: s_set_vgpr_msb 0x4000
    dd 0x7e043b22    ; 02368: v_mov_b64_e32 v[2:3], v[34:35]
    dd 0x7e183b2c    ; 0236c: v_mov_b64_e32 v[12:13], v[44:45]
    dd 0x7e1c3b2e    ; 02370: v_mov_b64_e32 v[14:15], v[46:47]
    dd 0x7e203b30    ; 02374: v_mov_b64_e32 v[16:17], v[48:49]
    dd 0x7e243b32    ; 02378: v_mov_b64_e32 v[18:19], v[50:51]
    dd 0x7e283b34    ; 0237c: v_mov_b64_e32 v[20:21], v[52:53]
    dd 0x7e2c3b36    ; 02380: v_mov_b64_e32 v[22:23], v[54:55]
    dd 0x7e303b38    ; 02384: v_mov_b64_e32 v[24:25], v[56:57]
    dd 0x7e343b3a    ; 02388: v_mov_b64_e32 v[26:27], v[58:59]
    dd 0x7e383b3c    ; 0238c: v_mov_b64_e32 v[28:29], v[60:61]
    dd 0x7e3c3b3e    ; 02390: v_mov_b64_e32 v[30:31], v[62:63]
    dd 0x7e403b40    ; 02394: v_mov_b64_e32 v[32:33], v[64:65]
    dd 0xbf88ff83    ; 02398: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf860041    ; 0239c: s_set_vgpr_msb 0x41
    dd 0xca100178, 0x767a0177    ; 023a0: v_dual_mov_b32 v118 /*v374*/, v120 /*v376*/ :: v_dual_mov_b32 v123 /*v379*/, v119 /*v375*/
    dd 0xbe8500ff, 0xff7fffff    ; 023a8: s_mov_b32 s5, 0xff7fffff
    dd 0xbf870009    ; 023b0: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf208005, 0x00000080, 0x01000075    ; 023b4: v_dual_mov_b32 v117 /*v373*/, s5 :: v_dual_mov_b32 v1 /*v257*/, 0
    dd 0xbebe0004    ; 023c0: s_mov_b32 s62, s4
    dd 0xbeba0102    ; 023c4: s_mov_b64 s[58:59], s[2:3]
    dd 0xbeb80100    ; 023c8: s_mov_b64 s[56:57], s[0:1]
    dd 0xbf864100    ; 023cc: s_set_vgpr_msb 0x4100
    dd 0xbf0d803e    ; 023d0: s_bitcmp1_b32 s62, 0
    dd 0xbf94ffff    ; 023d4: s_barrier_wait 0xffff
    dd 0x9800ff80, 0x00000900    ; 023d8: s_cselect_b32 s0, 0, 0x900
    dd 0xbf870099    ; 023e0: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf412000, 0x004c0000, 0x43544d42    ; 023e4: v_dual_add_nc_u32 v66, s0, v76 :: v_dual_bitop2_b32 v67, s0, v77 bitop3:0x54
    dd 0x388884ff, 0x00022000    ; 023f0: v_or_b32_e32 v68, 0x22000, v66
    dd 0xbf870002    ; 023f8: s_delay_alu instid0(VALU_DEP_2)
    dd 0x4a8686ff, 0x00022800    ; 023fc: v_add_nc_u32_e32 v67, 0x22800, v67
    dd 0x4a8a84ff, 0x00022200    ; 02404: v_add_nc_u32_e32 v69, 0x22200, v66
    dd 0x388c84ff, 0x00022400    ; 0240c: v_or_b32_e32 v70, 0x22400, v66
    dd 0xbf88ff83    ; 02414: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a8e84ff, 0x00022600    ; 02418: v_add_nc_u32_e32 v71, 0x22600, v66
    dd 0xbf884f9f    ; 02420: s_wait_alu depctr_va_vdst(4)
    dd 0xdbfc0000, 0x4a000044    ; 02424: ds_load_b128 v[74:77], v68
    dd 0xbf883f9f    ; 0242c: s_wait_alu depctr_va_vdst(3)
    dd 0xdbfc0000, 0xd2000043    ; 02430: ds_load_b128 v[210:213], v67
    dd 0xbf882f9f    ; 02438: s_wait_alu depctr_va_vdst(2)
    dd 0xdbfc0000, 0x4e000045    ; 0243c: ds_load_b128 v[78:81], v69
    dd 0xbf880f83    ; 02444: s_wait_alu depctr_va_vdst(0) depctr_vm_vsrc(0)
    dd 0xdbfc0000, 0x42000046    ; 02448: ds_load_b128 v[66:69], v70
    dd 0xbf88ff83    ; 02450: s_wait_alu depctr_vm_vsrc(0)
    dd 0xdbfc0000, 0x46000047    ; 02454: ds_load_b128 v[70:73], v71
    dd 0xbf860004    ; 0245c: s_set_vgpr_msb 4
    dd 0xd6550096, 0x03fef214, 0x00011000    ; 02460: v_add3_u32 v150, s20, v121 /*v377*/, 0x11000
    dd 0xbf860400    ; 0246c: s_set_vgpr_msb 0x400
    dd 0xbfc60003    ; 02470: s_wait_dscnt 0x3
    dd 0xd62a005a, 0x0753a7d2    ; 02474: v_max3_num_f32 v90, v210, v211, v212
    dd 0xbf881f9f    ; 0247c: s_wait_alu depctr_va_vdst(1)
    dd 0xdbf00000, 0xca000096    ; 02480: ds_load_tr16_b128 v[202:205], v150
    dd 0xdbf00010, 0xc2000096    ; 02488: ds_load_tr16_b128 v[194:197], v150 offset:16
    dd 0xdbf00020, 0xba000096    ; 02490: ds_load_tr16_b128 v[186:189], v150 offset:32
    dd 0xdbf00030, 0xb2000096    ; 02498: ds_load_tr16_b128 v[178:181], v150 offset:48
    dd 0xdbf01100, 0xce000096    ; 024a0: ds_load_tr16_b128 v[206:209], v150 offset:4352
    dd 0xdbf01110, 0xc6000096    ; 024a8: ds_load_tr16_b128 v[198:201], v150 offset:4368
    dd 0xdbf01120, 0xbe000096    ; 024b0: ds_load_tr16_b128 v[190:193], v150 offset:4384
    dd 0xdbf01130, 0xb6000096    ; 024b8: ds_load_tr16_b128 v[182:185], v150 offset:4400
    dd 0xdbf00040, 0xaa000096    ; 024c0: ds_load_tr16_b128 v[170:173], v150 offset:64
    dd 0xdbf01140, 0xae000096    ; 024c8: ds_load_tr16_b128 v[174:177], v150 offset:4416
    dd 0xdbf00050, 0xa2000096    ; 024d0: ds_load_tr16_b128 v[162:165], v150 offset:80
    dd 0xdbf01150, 0xa6000096    ; 024d8: ds_load_tr16_b128 v[166:169], v150 offset:4432
    dd 0xdbf00060, 0x9a000096    ; 024e0: ds_load_tr16_b128 v[154:157], v150 offset:96
    dd 0xdbf01160, 0x9e000096    ; 024e8: ds_load_tr16_b128 v[158:161], v150 offset:4448
    dd 0xdbf00070, 0x52000096    ; 024f0: ds_load_tr16_b128 v[82:85], v150 offset:112
    dd 0xdbf01170, 0x56000096    ; 024f8: ds_load_tr16_b128 v[86:89], v150 offset:4464
    dd 0x2dadab5a    ; 02500: v_max_num_f32_e32 v214, v90, v213
    dd 0xbf880f9f    ; 02504: s_wait_alu depctr_va_vdst(0)
    dd 0xdbf02200, 0x5a000096    ; 02508: ds_load_tr16_b128 v[90:93], v150 offset:8704
    dd 0xdbf03300, 0x5e000096    ; 02510: ds_load_tr16_b128 v[94:97], v150 offset:13056
    dd 0xdbf02210, 0x62000096    ; 02518: ds_load_tr16_b128 v[98:101], v150 offset:8720
    dd 0xdbf03310, 0x66000096    ; 02520: ds_load_tr16_b128 v[102:105], v150 offset:13072
    dd 0xdbf02220, 0x6a000096    ; 02528: ds_load_tr16_b128 v[106:109], v150 offset:8736
    dd 0xdbf03320, 0x6e000096    ; 02530: ds_load_tr16_b128 v[110:113], v150 offset:13088
    dd 0xdbf02230, 0x72000096    ; 02538: ds_load_tr16_b128 v[114:117], v150 offset:8752
    dd 0xdbf03330, 0x76000096    ; 02540: ds_load_tr16_b128 v[118:121], v150 offset:13104
    dd 0xdbf02240, 0x7a000096    ; 02548: ds_load_tr16_b128 v[122:125], v150 offset:8768
    dd 0xdbf03340, 0x7e000096    ; 02550: ds_load_tr16_b128 v[126:129], v150 offset:13120
    dd 0xdbf02250, 0x82000096    ; 02558: ds_load_tr16_b128 v[130:133], v150 offset:8784
    dd 0xdbf03350, 0x86000096    ; 02560: ds_load_tr16_b128 v[134:137], v150 offset:13136
    dd 0xdbf02260, 0x8a000096    ; 02568: ds_load_tr16_b128 v[138:141], v150 offset:8800
    dd 0xdbf03360, 0x8e000096    ; 02570: ds_load_tr16_b128 v[142:145], v150 offset:13152
    dd 0xdbf02270, 0x92000096    ; 02578: ds_load_tr16_b128 v[146:149], v150 offset:8816
    dd 0xbf88ff83    ; 02580: s_wait_alu depctr_vm_vsrc(0)
    dd 0xdbf03370, 0x96000096    ; 02584: ds_load_tr16_b128 v[150:153], v150 offset:13168
    dd 0xbf860004    ; 0258c: s_set_vgpr_msb 4
    dd 0x7c3aebd6    ; 02590: v_cmp_neq_f32_e32 vcc_lo, v214, v117 /*v373*/
    dd 0xbf860400    ; 02594: s_set_vgpr_msb 0x400
    dd 0xbfa300ec    ; 02598: s_cbranch_vccz 236
    dd 0xbf860001    ; 0259c: s_set_vgpr_msb 1
    dd 0xc94bad75, 0xd7dbad7b    ; 025a0: v_dual_sub_f32 v215, v117 /*v373*/, v214 :: v_dual_sub_f32 v218, v123 /*v379*/, v214
    dd 0xbe8000ff, 0xffff0000    ; 025a8: s_mov_b32 s0, 0xffff0000
    dd 0xbf860100    ; 025b0: s_set_vgpr_msb 0x100
    dd 0xcf1521d2, 0x00d60000, 0xdb404bd2    ; 025b4: v_dual_sub_f32 v210, v210, v214 :: v_dual_bitop2_b32 v219, s0, v75 bitop3:0x40
    dd 0xbe8000ff, 0xffff0000    ; 025c0: s_mov_b32 s0, 0xffff0000
    dd 0xbf8704d9    ; 025c8: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_4) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x004a0000, 0xd9404ad8    ; 025cc: v_dual_lshlrev_b32 v216, 16, v74 :: v_dual_bitop2_b32 v217, s0, v74 bitop3:0x40
    dd 0x7e944bd7    ; 025d8: v_exp_f32_e32 v74, v215
    dd 0x31bc9a90    ; 025dc: v_lshlrev_b32_e32 v222, 16, v77
    dd 0x7fae4bda    ; 025e0: v_exp_f32_e32 v215, v218
    dd 0xbe8000ff, 0xffff0000    ; 025e4: s_mov_b32 s0, 0xffff0000
    dd 0xcf452090, 0x004b0000, 0xdd404cda    ; 025ec: v_dual_lshlrev_b32 v218, 16, v75 :: v_dual_bitop2_b32 v221, s0, v76 bitop3:0x40
    dd 0xc963add3, 0x4bdc9890    ; 025f8: v_dual_sub_f32 v75, v211, v214 :: v_dual_lshlrev_b32 v220, 16, v76
    dd 0x37be9aff, 0xffff0000    ; 02600: v_and_b32_e32 v223, 0xffff0000, v77
    dd 0xbe8000ff, 0xffff0000    ; 02608: s_mov_b32 s0, 0xffff0000
    dd 0xbfc60022    ; 02610: s_wait_dscnt 0x22
    dd 0xcf452090, 0x004e0000, 0x4d404e4c    ; 02614: v_dual_lshlrev_b32 v76, 16, v78 :: v_dual_bitop2_b32 v77, s0, v78 bitop3:0x40
    dd 0x7e9c4b4b    ; 02620: v_exp_f32_e32 v78, v75
    dd 0xbe8000ff, 0xffff0000    ; 02624: s_mov_b32 s0, 0xffff0000
    dd 0xbfc60021    ; 0262c: s_wait_dscnt 0x21
    dd 0xcf1521d4, 0x00d60000, 0xe740434b    ; 02630: v_dual_sub_f32 v75, v212, v214 :: v_dual_bitop2_b32 v231, s0, v67 bitop3:0x40
    dd 0xbe8000ff, 0xffff0000    ; 0263c: s_mov_b32 s0, 0xffff0000
    dd 0xbf8704c9    ; 02644: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_3) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x00430000, 0xe94044e6    ; 02648: v_dual_lshlrev_b32 v230, 16, v67 :: v_dual_bitop2_b32 v233, s0, v68 bitop3:0x40
    dd 0xc963add5, 0x43ea8a90    ; 02654: v_dual_sub_f32 v67, v213, v214 :: v_dual_lshlrev_b32 v234, 16, v69
    dd 0x7fa44bd2    ; 0265c: v_exp_f32_e32 v210, v210
    dd 0xbe8000ff, 0xffff0000    ; 02660: s_mov_b32 s0, 0xffff0000
    dd 0xcf452090, 0x00500000, 0xe34050e2    ; 02668: v_dual_lshlrev_b32 v226, 16, v80 :: v_dual_bitop2_b32 v227, s0, v80 bitop3:0x40
    dd 0xbe8000ff, 0xffff0000    ; 02674: s_mov_b32 s0, 0xffff0000
    dd 0xbf8704a9    ; 0267c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x00510000, 0xe54051e4    ; 02680: v_dual_lshlrev_b32 v228, 16, v81 :: v_dual_bitop2_b32 v229, s0, v81 bitop3:0x40
    dd 0xbe8000ff, 0xffff0000    ; 0268c: s_mov_b32 s0, 0xffff0000
    dd 0xcf452090, 0x00420000, 0x51404250    ; 02694: v_dual_lshlrev_b32 v80, 16, v66 :: v_dual_bitop2_b32 v81, s0, v66 bitop3:0x40
    dd 0x7e844b4b    ; 026a0: v_exp_f32_e32 v66, v75
    dd 0xbe8000ff, 0xffff0000    ; 026a4: s_mov_b32 s0, 0xffff0000
    dd 0xbf870009    ; 026ac: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf452090, 0x00440000, 0xeb4045e8    ; 026b0: v_dual_lshlrev_b32 v232, 16, v68 :: v_dual_bitop2_b32 v235, s0, v69 bitop3:0x40
    dd 0xbe8000ff, 0xffff0000    ; 026bc: s_mov_b32 s0, 0xffff0000
    dd 0xbfc60020    ; 026c4: s_wait_dscnt 0x20
    dd 0xcf452090, 0x00460000, 0x45404644    ; 026c8: v_dual_lshlrev_b32 v68, 16, v70 :: v_dual_bitop2_b32 v69, s0, v70 bitop3:0x40
    dd 0x7e8c4b43    ; 026d4: v_exp_f32_e32 v70, v67
    dd 0xbe8000ff, 0xffff0000    ; 026d8: s_mov_b32 s0, 0xffff0000
    dd 0xbf8704a9    ; 026e0: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x004f0000, 0xe1404fe0    ; 026e4: v_dual_lshlrev_b32 v224, 16, v79 :: v_dual_bitop2_b32 v225, s0, v79 bitop3:0x40
    dd 0xbe8000ff, 0xffff0000    ; 026f0: s_mov_b32 s0, 0xffff0000
    dd 0xcf452090, 0x00470000, 0xd54047d4    ; 026f8: v_dual_lshlrev_b32 v212, 16, v71 :: v_dual_bitop2_b32 v213, s0, v71 bitop3:0x40
    dd 0xbe8000ff, 0xffff0000    ; 02704: s_mov_b32 s0, 0xffff0000
    dd 0xbf8704a9    ; 0270c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x00480000, 0xed4048ec    ; 02710: v_dual_lshlrev_b32 v236, 16, v72 :: v_dual_bitop2_b32 v237, s0, v72 bitop3:0x40
    dd 0xbe8000ff, 0xffff0000    ; 0271c: s_mov_b32 s0, 0xffff0000
    dd 0xcf452090, 0x00490000, 0xef4049ee    ; 02724: v_dual_lshlrev_b32 v238, 16, v73 :: v_dual_bitop2_b32 v239, s0, v73 bitop3:0x40
    dd 0xcc284048, 0x1203b1d2    ; 02730: v_pk_mul_f32 v[72:73], v[210:211], v[216:217] op_sel_hi:[0,1]
    dd 0xcc2840d8, 0x1203b5d2    ; 02738: v_pk_mul_f32 v[216:217], v[210:211], v[218:219] op_sel_hi:[0,1]
    dd 0xcc2840da, 0x1203b9d2    ; 02740: v_pk_mul_f32 v[218:219], v[210:211], v[220:221] op_sel_hi:[0,1]
    dd 0xcc2840d2, 0x1203bdd2    ; 02748: v_pk_mul_f32 v[210:211], v[210:211], v[222:223] op_sel_hi:[0,1]
    dd 0xcc2840dc, 0x1202994e    ; 02750: v_pk_mul_f32 v[220:221], v[78:79], v[76:77] op_sel_hi:[0,1]
    dd 0xcc2840de, 0x1203c14e    ; 02758: v_pk_mul_f32 v[222:223], v[78:79], v[224:225] op_sel_hi:[0,1]
    dd 0xcc2840e0, 0x1203c54e    ; 02760: v_pk_mul_f32 v[224:225], v[78:79], v[226:227] op_sel_hi:[0,1]
    dd 0xcc2840e2, 0x1203c94e    ; 02768: v_pk_mul_f32 v[226:227], v[78:79], v[228:229] op_sel_hi:[0,1]
    dd 0xcc2840e4, 0x1202a142    ; 02770: v_pk_mul_f32 v[228:229], v[66:67], v[80:81] op_sel_hi:[0,1]
    dd 0xcc2840e6, 0x1203cd42    ; 02778: v_pk_mul_f32 v[230:231], v[66:67], v[230:231] op_sel_hi:[0,1]
    dd 0xcc2840e8, 0x1203d142    ; 02780: v_pk_mul_f32 v[232:233], v[66:67], v[232:233] op_sel_hi:[0,1]
    dd 0xcc2840ea, 0x1203d542    ; 02788: v_pk_mul_f32 v[234:235], v[66:67], v[234:235] op_sel_hi:[0,1]
    dd 0xcc2840f0, 0x12028946    ; 02790: v_pk_mul_f32 v[240:241], v[70:71], v[68:69] op_sel_hi:[0,1]
    dd 0xcc2840d4, 0x1203a946    ; 02798: v_pk_mul_f32 v[212:213], v[70:71], v[212:213] op_sel_hi:[0,1]
    dd 0xcc2840ec, 0x1203d946    ; 027a0: v_pk_mul_f32 v[236:237], v[70:71], v[236:237] op_sel_hi:[0,1]
    dd 0xcc2840ee, 0x1203dd46    ; 027a8: v_pk_mul_f32 v[238:239], v[70:71], v[238:239] op_sel_hi:[0,1]
    dd 0xcc284020, 0x0a029520    ; 027b0: v_pk_mul_f32 v[32:33], v[32:33], v[74:75] op_sel_hi:[1,0]
    dd 0xcc28401e, 0x0a02951e    ; 027b8: v_pk_mul_f32 v[30:31], v[30:31], v[74:75] op_sel_hi:[1,0]
    dd 0xcc28401c, 0x0a02951c    ; 027c0: v_pk_mul_f32 v[28:29], v[28:29], v[74:75] op_sel_hi:[1,0]
    dd 0xcc28401a, 0x0a02951a    ; 027c8: v_pk_mul_f32 v[26:27], v[26:27], v[74:75] op_sel_hi:[1,0]
    dd 0xcc284018, 0x0a029518    ; 027d0: v_pk_mul_f32 v[24:25], v[24:25], v[74:75] op_sel_hi:[1,0]
    dd 0xcc284016, 0x0a029516    ; 027d8: v_pk_mul_f32 v[22:23], v[22:23], v[74:75] op_sel_hi:[1,0]
    dd 0xcc284014, 0x0a029514    ; 027e0: v_pk_mul_f32 v[20:21], v[20:21], v[74:75] op_sel_hi:[1,0]
    dd 0xcc284012, 0x0a029512    ; 027e8: v_pk_mul_f32 v[18:19], v[18:19], v[74:75] op_sel_hi:[1,0]
    dd 0xcc284010, 0x0a029510    ; 027f0: v_pk_mul_f32 v[16:17], v[16:17], v[74:75] op_sel_hi:[1,0]
    dd 0xcc28400e, 0x0a02950e    ; 027f8: v_pk_mul_f32 v[14:15], v[14:15], v[74:75] op_sel_hi:[1,0]
    dd 0xcc28400c, 0x0a02950c    ; 02800: v_pk_mul_f32 v[12:13], v[12:13], v[74:75] op_sel_hi:[1,0]
    dd 0xcc28400a, 0x0a02950a    ; 02808: v_pk_mul_f32 v[10:11], v[10:11], v[74:75] op_sel_hi:[1,0]
    dd 0xcc284008, 0x0a029508    ; 02810: v_pk_mul_f32 v[8:9], v[8:9], v[74:75] op_sel_hi:[1,0]
    dd 0xcc284006, 0x0a029506    ; 02818: v_pk_mul_f32 v[6:7], v[6:7], v[74:75] op_sel_hi:[1,0]
    dd 0xcc284004, 0x0a029504    ; 02820: v_pk_mul_f32 v[4:5], v[4:5], v[74:75] op_sel_hi:[1,0]
    dd 0xcc284002, 0x0a029502    ; 02828: v_pk_mul_f32 v[2:3], v[2:3], v[74:75] op_sel_hi:[1,0]
    dd 0xcc284040, 0x0a029540    ; 02830: v_pk_mul_f32 v[64:65], v[64:65], v[74:75] op_sel_hi:[1,0]
    dd 0xcc28403e, 0x0a02953e    ; 02838: v_pk_mul_f32 v[62:63], v[62:63], v[74:75] op_sel_hi:[1,0]
    dd 0xcc28403c, 0x0a02953c    ; 02840: v_pk_mul_f32 v[60:61], v[60:61], v[74:75] op_sel_hi:[1,0]
    dd 0xcc28403a, 0x0a02953a    ; 02848: v_pk_mul_f32 v[58:59], v[58:59], v[74:75] op_sel_hi:[1,0]
    dd 0xcc284038, 0x0a029538    ; 02850: v_pk_mul_f32 v[56:57], v[56:57], v[74:75] op_sel_hi:[1,0]
    dd 0xcc284036, 0x0a029536    ; 02858: v_pk_mul_f32 v[54:55], v[54:55], v[74:75] op_sel_hi:[1,0]
    dd 0xcc284034, 0x0a029534    ; 02860: v_pk_mul_f32 v[52:53], v[52:53], v[74:75] op_sel_hi:[1,0]
    dd 0xcc284032, 0x0a029532    ; 02868: v_pk_mul_f32 v[50:51], v[50:51], v[74:75] op_sel_hi:[1,0]
    dd 0xcc284030, 0x0a029530    ; 02870: v_pk_mul_f32 v[48:49], v[48:49], v[74:75] op_sel_hi:[1,0]
    dd 0xcc28402e, 0x0a02952e    ; 02878: v_pk_mul_f32 v[46:47], v[46:47], v[74:75] op_sel_hi:[1,0]
    dd 0xcc28402c, 0x0a02952c    ; 02880: v_pk_mul_f32 v[44:45], v[44:45], v[74:75] op_sel_hi:[1,0]
    dd 0xcc28402a, 0x0a02952a    ; 02888: v_pk_mul_f32 v[42:43], v[42:43], v[74:75] op_sel_hi:[1,0]
    dd 0xcc284028, 0x0a029528    ; 02890: v_pk_mul_f32 v[40:41], v[40:41], v[74:75] op_sel_hi:[1,0]
    dd 0xcc284026, 0x0a029526    ; 02898: v_pk_mul_f32 v[38:39], v[38:39], v[74:75] op_sel_hi:[1,0]
    dd 0xcc284024, 0x0a029524    ; 028a0: v_pk_mul_f32 v[36:37], v[36:37], v[74:75] op_sel_hi:[1,0]
    dd 0xcc284022, 0x0a029522    ; 028a8: v_pk_mul_f32 v[34:35], v[34:35], v[74:75] op_sel_hi:[1,0]
    dd 0xbf860041    ; 028b0: s_set_vgpr_msb 0x41
    dd 0xc8c69501, 0x0177af76    ; 028b4: v_dual_mul_f32 v1 /*v257*/, v1 /*v257*/, v74 :: v_dual_mul_f32 v118 /*v374*/, v118 /*v374*/, v215
    dd 0xbf864100    ; 028bc: s_set_vgpr_msb 0x4100
    dd 0xd76d004a, 0x02029348    ; 028c0: v_cvt_pk_bf16_f32 v74, v72, v73
    dd 0xd76d004b, 0x0203b3d8    ; 028c8: v_cvt_pk_bf16_f32 v75, v216, v217
    dd 0xd76d004c, 0x0203b7da    ; 028d0: v_cvt_pk_bf16_f32 v76, v218, v219
    dd 0xd76d004d, 0x0203a7d2    ; 028d8: v_cvt_pk_bf16_f32 v77, v210, v211
    dd 0xd76d004e, 0x0203bbdc    ; 028e0: v_cvt_pk_bf16_f32 v78, v220, v221
    dd 0xd76d004f, 0x0203bfde    ; 028e8: v_cvt_pk_bf16_f32 v79, v222, v223
    dd 0xd76d0050, 0x0203c3e0    ; 028f0: v_cvt_pk_bf16_f32 v80, v224, v225
    dd 0xd76d0051, 0x0203c7e2    ; 028f8: v_cvt_pk_bf16_f32 v81, v226, v227
    dd 0xd76d0042, 0x0203cbe4    ; 02900: v_cvt_pk_bf16_f32 v66, v228, v229
    dd 0xd76d0043, 0x0203cfe6    ; 02908: v_cvt_pk_bf16_f32 v67, v230, v231
    dd 0xd76d0044, 0x0203d3e8    ; 02910: v_cvt_pk_bf16_f32 v68, v232, v233
    dd 0xd76d0045, 0x0203d7ea    ; 02918: v_cvt_pk_bf16_f32 v69, v234, v235
    dd 0xd76d0046, 0x0203e3f0    ; 02920: v_cvt_pk_bf16_f32 v70, v240, v241
    dd 0xd76d0047, 0x0203abd4    ; 02928: v_cvt_pk_bf16_f32 v71, v212, v213
    dd 0xd76d0048, 0x0203dbec    ; 02930: v_cvt_pk_bf16_f32 v72, v236, v237
    dd 0xd76d0049, 0x0203dfee    ; 02938: v_cvt_pk_bf16_f32 v73, v238, v239
    dd 0xbf860040    ; 02940: s_set_vgpr_msb 64
    dd 0x7eea03d6    ; 02944: v_mov_b32_e32 v117 /*v373*/, v214
    dd 0xbf864000    ; 02948: s_set_vgpr_msb 0x4000
    dd 0xbfc60000    ; 0294c: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 02950: s_barrier_signal -1
    dd 0xcc620022, 0x1c8a95ca    ; 02954: v_wmma_f32_16x16x32_bf16 v[34:41], v[202:209], v[74:81], v[34:41]
    dd 0xbf94ffff    ; 0295c: s_barrier_wait 0xffff
    dd 0xcc62002a, 0x1caa95c2    ; 02960: v_wmma_f32_16x16x32_bf16 v[42:49], v[194:201], v[74:81], v[42:49]
    dd 0xbf860005    ; 02968: s_set_vgpr_msb 5
    dd 0xd760003c, 0x02011700    ; 0296c: v_readlane_b32 s60, v0 /*v256*/, 11
    dd 0xd760003d, 0x02011500    ; 02974: v_readlane_b32 s61, v0 /*v256*/, 10
    dd 0x7e000000    ; 0297c: v_nop
    dd 0x0794ed01    ; 02980: v_add_f32_e32 v202, v1 /*v257*/, v118 /*v374*/
    dd 0xbf860500    ; 02984: s_set_vgpr_msb 0x500
    dd 0xcc620032, 0x1cca95ba    ; 02988: v_wmma_f32_16x16x32_bf16 v[50:57], v[186:193], v[74:81], v[50:57]
    dd 0xcc62003a, 0x1cea95b2    ; 02990: v_wmma_f32_16x16x32_bf16 v[58:65], v[178:185], v[74:81], v[58:65]
    dd 0xcc620002, 0x1c0a95aa    ; 02998: v_wmma_f32_16x16x32_bf16 v[2:9], v[170:177], v[74:81], v[2:9]
    dd 0xcc62000a, 0x1c2a95a2    ; 029a0: v_wmma_f32_16x16x32_bf16 v[10:17], v[162:169], v[74:81], v[10:17]
    dd 0xcc620012, 0x1c4a959a    ; 029a8: v_wmma_f32_16x16x32_bf16 v[18:25], v[154:161], v[74:81], v[18:25]
    dd 0xcc62001a, 0x1c6a9552    ; 029b0: v_wmma_f32_16x16x32_bf16 v[26:33], v[82:89], v[74:81], v[26:33]
    dd 0xcc620022, 0x1c8a855a    ; 029b8: v_wmma_f32_16x16x32_bf16 v[34:41], v[90:97], v[66:73], v[34:41]
    dd 0xcc62002a, 0x1caa8562    ; 029c0: v_wmma_f32_16x16x32_bf16 v[42:49], v[98:105], v[66:73], v[42:49]
    dd 0xcc620032, 0x1cca856a    ; 029c8: v_wmma_f32_16x16x32_bf16 v[50:57], v[106:113], v[66:73], v[50:57]
    dd 0xcc62003a, 0x1cea8572    ; 029d0: v_wmma_f32_16x16x32_bf16 v[58:65], v[114:121], v[66:73], v[58:65]
    dd 0xcc620002, 0x1c0a857a    ; 029d8: v_wmma_f32_16x16x32_bf16 v[2:9], v[122:129], v[66:73], v[2:9]
    dd 0xcc62000a, 0x1c2a8582    ; 029e0: v_wmma_f32_16x16x32_bf16 v[10:17], v[130:137], v[66:73], v[10:17]
    dd 0xcc620012, 0x1c4a858a    ; 029e8: v_wmma_f32_16x16x32_bf16 v[18:25], v[138:145], v[66:73], v[18:25]
    dd 0xcc62001a, 0x1c6a8592    ; 029f0: v_wmma_f32_16x16x32_bf16 v[26:33], v[146:153], v[66:73], v[26:33]
    dd 0xcf451082, 0x00010084, 0x00000001    ; 029f8: v_dual_lshlrev_b32 v1, 2, v1 :: v_dual_lshlrev_b32 v0, 4, v0
    dd 0xbfc00000    ; 02a04: s_wait_loadcnt 0x0
    dd 0x7e000000    ; 02a08: v_nop
    dd 0x7e000000    ; 02a0c: v_nop
    dd 0x7e000000    ; 02a10: v_nop
    dd 0x1087feff, 0x3fb8aa3b    ; 02a14: v_mul_f32_e32 v67, 0x3fb8aa3b, v255
    dd 0xbfcb0000    ; 02a1c: s_wait_tensorcnt 0x0
    dd 0x8408873c    ; 02a20: s_lshl_b32 s8, s60, 7
    dd 0x368802bc    ; 02a24: v_and_b32_e32 v68, 60, v1
    dd 0x368402c0    ; 02a28: v_and_b32_e32 v66, 64, v1
    dd 0xd5010001, 0x00f5ff43, 0xff800000    ; 02a2c: v_cndmask_b32_e64 v1, v67, 0xff800000, s61
    dd 0xb00000f0    ; 02a38: s_movk_i32 s0, 0xf0
    dd 0xbf850001    ; 02a3c: s_clause 0x1
    dd 0xf410411d, 0xf80000a0    ; 02a40: s_load_b128 s[4:7], s[58:59], 0xa0 nv
    dd 0xf410209d, 0xf80000b0    ; 02a48: s_load_b64 s[2:3], s[58:59], 0xb0 nv
    dd 0x4a86883c    ; 02a50: v_add_nc_u32_e32 v67, s60, v68
    dd 0xd6570000, 0x03fc0100, 0x00023200    ; 02a54: v_and_or_b32 v0, v0, s0, 0x23200
    dd 0xbf860001    ; 02a60: s_set_vgpr_msb 1
    dd 0xcf292175, 0x00010008, 0x44544245    ; 02a64: v_dual_max_num_f32 v69, v117 /*v373*/, v1 :: v_dual_bitop2_b32 v68, s8, v66 bitop3:0x54
    dd 0xd760000a, 0x02010100    ; 02a70: v_readlane_b32 s10, v0 /*v256*/, 0
    dd 0xbf860100    ; 02a78: s_set_vgpr_msb 0x100
    dd 0xd6460043, 0x03fd0543, 0x00023200    ; 02a7c: v_lshl_add_u32 v67, v67, 2, 0x23200
    dd 0xbf860001    ; 02a88: s_set_vgpr_msb 1
    dd 0xd760000b, 0x02010300    ; 02a8c: v_readlane_b32 s11, v0 /*v256*/, 1
    dd 0x088c8b75    ; 02a94: v_sub_f32_e32 v70, v117 /*v373*/, v69
    dd 0xd44a0000, 0x020288ff, 0x000001c0    ; 02a98: v_cmp_eq_u32_e64 s0, 0x1c0, v68
    dd 0xbe890080    ; 02aa4: s_mov_b32 s9, 0
    dd 0xbf880f9f    ; 02aa8: s_wait_alu depctr_va_vdst(0)
    dd 0xbf860100    ; 02aac: s_set_vgpr_msb 0x100
    dd 0xd8340000, 0x0000ca43    ; 02ab0: ds_store_b32 v67, v202
    dd 0xbfc60000    ; 02ab8: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 02abc: s_barrier_signal -1
    dd 0xbf88ff83    ; 02ac0: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e864b46    ; 02ac4: v_exp_f32_e32 v67, v70
    dd 0xbfc70000    ; 02ac8: s_wait_kmcnt 0x0
    dd 0xa9860a06    ; 02acc: s_add_nc_u64 s[6:7], s[6:7], s[10:11]
    dd 0xbf94ffff    ; 02ad0: s_barrier_wait 0xffff
    dd 0xbf880f9f    ; 02ad4: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc0000, 0x46000000    ; 02ad8: ds_load_b128 v[70:73], v0
    dd 0xbfc60000    ; 02ae0: s_wait_dscnt 0x0
    dd 0xc9508b01, 0x01000147    ; 02ae4: v_dual_sub_f32 v1, v1, v69 :: v_dual_mov_b32 v0, v71
    dd 0xbf8700b1    ; 02aec: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_1)
    dd 0x7e8a4b01    ; 02af0: v_exp_f32_e32 v69, v1
    dd 0xcf208148, 0x00000149, 0x47000001    ; 02af4: v_dual_mov_b32 v1, v72 :: v_dual_mov_b32 v71, v73
    dd 0xbf88ff83    ; 02b00: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcc294000, 0x1a028d00    ; 02b04: v_pk_add_f32 v[0:1], v[0:1], v[70:71]
    dd 0xbf870001    ; 02b0c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x06000300    ; 02b10: v_add_f32_e32 v0, v0, v1
    dd 0xbf870085    ; 02b14: s_delay_alu instid0(TRANS32_DEP_1) | instid1(VALU_DEP_1)
    dd 0x568a0143    ; 02b18: v_fmac_f32_e32 v69, v67, v0
    dd 0xbf870121    ; 02b1c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xd6fc7c00, 0x050e8b45    ; 02b20: v_div_scale_f32 v0, null, v69, v69, v67
    dd 0xd6fc6a01, 0x050e8b43    ; 02b28: v_div_scale_f32 v1, vcc_lo, v67, v69, v67
    dd 0x7e8c5500    ; 02b30: v_rcp_f32_e32 v70, v0
    dd 0x7e000000    ; 02b34: v_nop
    dd 0xbf870095    ; 02b38: s_delay_alu instid0(TRANS32_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6130047, 0x23ca8d00    ; 02b3c: v_fma_f32 v71, -v0, v70, 1.0
    dd 0x568c8d47    ; 02b44: v_fmac_f32_e32 v70, v71, v70
    dd 0xbf870121    ; 02b48: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x108e8d01    ; 02b4c: v_mul_f32_e32 v71, v1, v70
    dd 0xd4110001, 0x02028a80    ; 02b50: v_cmp_lt_f32_e64 s1, 0, v69
    dd 0xd6130048, 0x24068f00    ; 02b58: v_fma_f32 v72, -v0, v71, v1
    dd 0xbf870091    ; 02b60: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x568e8d48    ; 02b64: v_fmac_f32_e32 v71, v72, v70
    dd 0xd6130000, 0x24068f00    ; 02b68: v_fma_f32 v0, -v0, v71, v1
    dd 0xbf870091    ; 02b70: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6370000, 0x051e8d00    ; 02b74: v_div_fmas_f32 v0, v0, v70, v71
    dd 0xd6270000, 0x050e8b00    ; 02b7c: v_div_fixup_f32 v0, v0, v69, v67
    dd 0xbf870091    ; 02b84: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010000, 0x00060080    ; 02b88: v_cndmask_b32_e64 v0, 0, v0, s1
    dd 0xc8c60122, 0x01220123    ; 02b90: v_dual_mul_f32 v1, v34, v0 :: v_dual_mul_f32 v34, v35, v0
    dd 0xc8c60124, 0x23240125    ; 02b98: v_dual_mul_f32 v35, v36, v0 :: v_dual_mul_f32 v36, v37, v0
    dd 0xc8c60126, 0x25260127    ; 02ba0: v_dual_mul_f32 v37, v38, v0 :: v_dual_mul_f32 v38, v39, v0
    dd 0xc8c60128, 0x27280129    ; 02ba8: v_dual_mul_f32 v39, v40, v0 :: v_dual_mul_f32 v40, v41, v0
    dd 0xc8c6012a, 0x292a012b    ; 02bb0: v_dual_mul_f32 v41, v42, v0 :: v_dual_mul_f32 v42, v43, v0
    dd 0xc8c6012c, 0x2b2c012d    ; 02bb8: v_dual_mul_f32 v43, v44, v0 :: v_dual_mul_f32 v44, v45, v0
    dd 0xc8c6012e, 0x2d2e012f    ; 02bc0: v_dual_mul_f32 v45, v46, v0 :: v_dual_mul_f32 v46, v47, v0
    dd 0xc8c60130, 0x2f300131    ; 02bc8: v_dual_mul_f32 v47, v48, v0 :: v_dual_mul_f32 v48, v49, v0
    dd 0xc8c60132, 0x31320133    ; 02bd0: v_dual_mul_f32 v49, v50, v0 :: v_dual_mul_f32 v50, v51, v0
    dd 0xc8c60134, 0x33340135    ; 02bd8: v_dual_mul_f32 v51, v52, v0 :: v_dual_mul_f32 v52, v53, v0
    dd 0xc8c60136, 0x35360137    ; 02be0: v_dual_mul_f32 v53, v54, v0 :: v_dual_mul_f32 v54, v55, v0
    dd 0xc8c60138, 0x37380139    ; 02be8: v_dual_mul_f32 v55, v56, v0 :: v_dual_mul_f32 v56, v57, v0
    dd 0xc8c6013a, 0x393a013b    ; 02bf0: v_dual_mul_f32 v57, v58, v0 :: v_dual_mul_f32 v58, v59, v0
    dd 0xc8c6013c, 0x3b3c013d    ; 02bf8: v_dual_mul_f32 v59, v60, v0 :: v_dual_mul_f32 v60, v61, v0
    dd 0xc8c6013e, 0x3d3e013f    ; 02c00: v_dual_mul_f32 v61, v62, v0 :: v_dual_mul_f32 v62, v63, v0
    dd 0xc8c60140, 0x3f400141    ; 02c08: v_dual_mul_f32 v63, v64, v0 :: v_dual_mul_f32 v64, v65, v0
    dd 0xbf880f9f    ; 02c10: s_wait_alu depctr_va_vdst(0)
    dd 0xd76d0022, 0x02024501    ; 02c14: v_cvt_pk_bf16_f32 v34, v1, v34
    dd 0xd76d0023, 0x02024923    ; 02c1c: v_cvt_pk_bf16_f32 v35, v35, v36
    dd 0xd76d0024, 0x02024d25    ; 02c24: v_cvt_pk_bf16_f32 v36, v37, v38
    dd 0xd76d0025, 0x02025127    ; 02c2c: v_cvt_pk_bf16_f32 v37, v39, v40
    dd 0xd76d0026, 0x02025529    ; 02c34: v_cvt_pk_bf16_f32 v38, v41, v42
    dd 0xd76d0027, 0x0202592b    ; 02c3c: v_cvt_pk_bf16_f32 v39, v43, v44
    dd 0xd76d0028, 0x02025d2d    ; 02c44: v_cvt_pk_bf16_f32 v40, v45, v46
    dd 0xd76d0029, 0x0202612f    ; 02c4c: v_cvt_pk_bf16_f32 v41, v47, v48
    dd 0xd76d002a, 0x02026531    ; 02c54: v_cvt_pk_bf16_f32 v42, v49, v50
    dd 0xd76d002b, 0x02026933    ; 02c5c: v_cvt_pk_bf16_f32 v43, v51, v52
    dd 0xd76d002c, 0x02026d35    ; 02c64: v_cvt_pk_bf16_f32 v44, v53, v54
    dd 0xd76d002d, 0x02027137    ; 02c6c: v_cvt_pk_bf16_f32 v45, v55, v56
    dd 0xd76d002e, 0x02027539    ; 02c74: v_cvt_pk_bf16_f32 v46, v57, v58
    dd 0xd76d002f, 0x0202793b    ; 02c7c: v_cvt_pk_bf16_f32 v47, v59, v60
    dd 0xd76d0030, 0x02027d3d    ; 02c84: v_cvt_pk_bf16_f32 v48, v61, v62
    dd 0xd76d0031, 0x0202813f    ; 02c8c: v_cvt_pk_bf16_f32 v49, v63, v64
    dd 0xbe812000    ; 02c94: s_and_saveexec_b32 s1, s0
    dd 0xbfa50103    ; 02c98: s_cbranch_execz 259
    dd 0x7e660280    ; 02c9c: v_mov_b32_e32 v51, 0
    dd 0xbf880f9f    ; 02ca0: s_wait_alu depctr_va_vdst(0)
    dd 0xee050006, 0x00000032, 0x00000033    ; 02ca4: global_load_b32 v50, v51, s[6:7]
    dd 0xbfc00000    ; 02cb0: s_wait_loadcnt 0x0
    dd 0x3e646488    ; 02cb4: v_lshlrev_b64_e32 v[50:51], 8, v[50:51]
    dd 0xbf870001    ; 02cb8: s_delay_alu instid0(VALU_DEP_1)
    dd 0x50ac6404    ; 02cbc: v_add_nc_u64_e32 v[86:87], s[4:5], v[50:51]
    dd 0xbf880f83    ; 02cc0: s_wait_alu depctr_va_vdst(0) depctr_vm_vsrc(0)
    dd 0xbf850007    ; 02cc4: s_clause 0x7
    dd 0xee05c07c, 0x00000032, 0x00000056    ; 02cc8: global_load_b128 v[50:53], v[86:87], off
    dd 0xee05c07c, 0x00000036, 0x00001056    ; 02cd4: global_load_b128 v[54:57], v[86:87], off offset:16
    dd 0xee05c07c, 0x0000003a, 0x00002056    ; 02ce0: global_load_b128 v[58:61], v[86:87], off offset:32
    dd 0xee05c07c, 0x0000003e, 0x00003056    ; 02cec: global_load_b128 v[62:65], v[86:87], off offset:48
    dd 0xee05c07c, 0x00000046, 0x00004056    ; 02cf8: global_load_b128 v[70:73], v[86:87], off offset:64
    dd 0xee05c07c, 0x0000004a, 0x00005056    ; 02d04: global_load_b128 v[74:77], v[86:87], off offset:80
    dd 0xee05c07c, 0x0000004e, 0x00006056    ; 02d10: global_load_b128 v[78:81], v[86:87], off offset:96
    dd 0xee05c07c, 0x00000052, 0x00007056    ; 02d1c: global_load_b128 v[82:85], v[86:87], off offset:112
    dd 0xbfc00007    ; 02d28: s_wait_loadcnt 0x7
    dd 0xcc3d0001, 0x8a026522    ; 02d2c: v_fma_mix_f32_bf16 v1, v34, v50, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d0843, 0x8a026722    ; 02d34: v_fma_mix_f32_bf16 v67, v34, v51, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d0832, 0x8a026522    ; 02d3c: v_fma_mix_f32_bf16 v50, v34, v50, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d0022, 0x8a026722    ; 02d44: v_fma_mix_f32_bf16 v34, v34, v51, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d0033, 0x8a026923    ; 02d4c: v_fma_mix_f32_bf16 v51, v35, v52, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d0845, 0x8a026b23    ; 02d54: v_fma_mix_f32_bf16 v69, v35, v53, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d0834, 0x8a026923    ; 02d5c: v_fma_mix_f32_bf16 v52, v35, v52, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d0035, 0x8a026b23    ; 02d64: v_fma_mix_f32_bf16 v53, v35, v53, neg(0) op_sel_hi:[1,0,0]
    dd 0xbfc00006    ; 02d6c: s_wait_loadcnt 0x6
    dd 0xbfc50000    ; 02d70: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 02d74: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcc3d0056, 0x8a026d24    ; 02d78: v_fma_mix_f32_bf16 v86, v36, v54, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d0857, 0x8a026f24    ; 02d80: v_fma_mix_f32_bf16 v87, v36, v55, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d0836, 0x8a026d24    ; 02d88: v_fma_mix_f32_bf16 v54, v36, v54, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d0037, 0x8a026f24    ; 02d90: v_fma_mix_f32_bf16 v55, v36, v55, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d0058, 0x8a027125    ; 02d98: v_fma_mix_f32_bf16 v88, v37, v56, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d0859, 0x8a027325    ; 02da0: v_fma_mix_f32_bf16 v89, v37, v57, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d0838, 0x8a027125    ; 02da8: v_fma_mix_f32_bf16 v56, v37, v56, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d0039, 0x8a027325    ; 02db0: v_fma_mix_f32_bf16 v57, v37, v57, neg(0) op_sel_hi:[1,0,0]
    dd 0xbfc00005    ; 02db8: s_wait_loadcnt 0x5
    dd 0xcc3d005a, 0x8a027526    ; 02dbc: v_fma_mix_f32_bf16 v90, v38, v58, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d085b, 0x8a027726    ; 02dc4: v_fma_mix_f32_bf16 v91, v38, v59, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d083a, 0x8a027526    ; 02dcc: v_fma_mix_f32_bf16 v58, v38, v58, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d003b, 0x8a027726    ; 02dd4: v_fma_mix_f32_bf16 v59, v38, v59, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d005c, 0x8a027927    ; 02ddc: v_fma_mix_f32_bf16 v92, v39, v60, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d085d, 0x8a027b27    ; 02de4: v_fma_mix_f32_bf16 v93, v39, v61, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d083c, 0x8a027927    ; 02dec: v_fma_mix_f32_bf16 v60, v39, v60, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d003d, 0x8a027b27    ; 02df4: v_fma_mix_f32_bf16 v61, v39, v61, neg(0) op_sel_hi:[1,0,0]
    dd 0xbfc00004    ; 02dfc: s_wait_loadcnt 0x4
    dd 0xcc3d005e, 0x8a027d28    ; 02e00: v_fma_mix_f32_bf16 v94, v40, v62, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d085f, 0x8a027f28    ; 02e08: v_fma_mix_f32_bf16 v95, v40, v63, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d083e, 0x8a027d28    ; 02e10: v_fma_mix_f32_bf16 v62, v40, v62, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d003f, 0x8a027f28    ; 02e18: v_fma_mix_f32_bf16 v63, v40, v63, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d0060, 0x8a028129    ; 02e20: v_fma_mix_f32_bf16 v96, v41, v64, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d0861, 0x8a028329    ; 02e28: v_fma_mix_f32_bf16 v97, v41, v65, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d0840, 0x8a028129    ; 02e30: v_fma_mix_f32_bf16 v64, v41, v64, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d0041, 0x8a028329    ; 02e38: v_fma_mix_f32_bf16 v65, v41, v65, neg(0) op_sel_hi:[1,0,0]
    dd 0xbfc00003    ; 02e40: s_wait_loadcnt 0x3
    dd 0xcc3d0062, 0x8a028d2a    ; 02e44: v_fma_mix_f32_bf16 v98, v42, v70, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d0863, 0x8a028f2a    ; 02e4c: v_fma_mix_f32_bf16 v99, v42, v71, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d0846, 0x8a028d2a    ; 02e54: v_fma_mix_f32_bf16 v70, v42, v70, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d0047, 0x8a028f2a    ; 02e5c: v_fma_mix_f32_bf16 v71, v42, v71, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d0064, 0x8a02912b    ; 02e64: v_fma_mix_f32_bf16 v100, v43, v72, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d0865, 0x8a02932b    ; 02e6c: v_fma_mix_f32_bf16 v101, v43, v73, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d0848, 0x8a02912b    ; 02e74: v_fma_mix_f32_bf16 v72, v43, v72, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d0049, 0x8a02932b    ; 02e7c: v_fma_mix_f32_bf16 v73, v43, v73, neg(0) op_sel_hi:[1,0,0]
    dd 0xbfc00002    ; 02e84: s_wait_loadcnt 0x2
    dd 0xcc3d0066, 0x8a02952c    ; 02e88: v_fma_mix_f32_bf16 v102, v44, v74, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d0867, 0x8a02972c    ; 02e90: v_fma_mix_f32_bf16 v103, v44, v75, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d084a, 0x8a02952c    ; 02e98: v_fma_mix_f32_bf16 v74, v44, v74, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d004b, 0x8a02972c    ; 02ea0: v_fma_mix_f32_bf16 v75, v44, v75, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d0068, 0x8a02992d    ; 02ea8: v_fma_mix_f32_bf16 v104, v45, v76, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d0869, 0x8a029b2d    ; 02eb0: v_fma_mix_f32_bf16 v105, v45, v77, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d084c, 0x8a02992d    ; 02eb8: v_fma_mix_f32_bf16 v76, v45, v76, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d004d, 0x8a029b2d    ; 02ec0: v_fma_mix_f32_bf16 v77, v45, v77, neg(0) op_sel_hi:[1,0,0]
    dd 0xbfc00001    ; 02ec8: s_wait_loadcnt 0x1
    dd 0xcc3d006a, 0x8a029d2e    ; 02ecc: v_fma_mix_f32_bf16 v106, v46, v78, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d086b, 0x8a029f2e    ; 02ed4: v_fma_mix_f32_bf16 v107, v46, v79, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d084e, 0x8a029d2e    ; 02edc: v_fma_mix_f32_bf16 v78, v46, v78, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d004f, 0x8a029f2e    ; 02ee4: v_fma_mix_f32_bf16 v79, v46, v79, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d006c, 0x8a02a12f    ; 02eec: v_fma_mix_f32_bf16 v108, v47, v80, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d086d, 0x8a02a32f    ; 02ef4: v_fma_mix_f32_bf16 v109, v47, v81, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d0850, 0x8a02a12f    ; 02efc: v_fma_mix_f32_bf16 v80, v47, v80, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d0051, 0x8a02a32f    ; 02f04: v_fma_mix_f32_bf16 v81, v47, v81, neg(0) op_sel_hi:[1,0,0]
    dd 0xbfc00000    ; 02f0c: s_wait_loadcnt 0x0
    dd 0xcc3d006e, 0x8a02a530    ; 02f10: v_fma_mix_f32_bf16 v110, v48, v82, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d086f, 0x8a02a730    ; 02f18: v_fma_mix_f32_bf16 v111, v48, v83, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d0852, 0x8a02a530    ; 02f20: v_fma_mix_f32_bf16 v82, v48, v82, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d0053, 0x8a02a730    ; 02f28: v_fma_mix_f32_bf16 v83, v48, v83, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d0070, 0x8a02a931    ; 02f30: v_fma_mix_f32_bf16 v112, v49, v84, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d0871, 0x8a02ab31    ; 02f38: v_fma_mix_f32_bf16 v113, v49, v85, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d0854, 0x8a02a931    ; 02f40: v_fma_mix_f32_bf16 v84, v49, v84, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d0055, 0x8a02ab31    ; 02f48: v_fma_mix_f32_bf16 v85, v49, v85, neg(0) op_sel_hi:[1,0,0]
    dd 0xc90a8701, 0x01224532    ; 02f50: v_dual_add_f32 v1, v1, v67 :: v_dual_sub_f32 v34, v50, v34
    dd 0xcf104133, 0x00450156, 0x25005723    ; 02f58: v_dual_add_f32 v35, v51, v69 :: v_dual_add_f32 v37, v86, v87
    dd 0xcf145134, 0x00350136, 0x26003724    ; 02f64: v_dual_sub_f32 v36, v52, v53 :: v_dual_sub_f32 v38, v54, v55
    dd 0xcf104158, 0x0059015a, 0x29005b27    ; 02f70: v_dual_add_f32 v39, v88, v89 :: v_dual_add_f32 v41, v90, v91
    dd 0xcf145138, 0x0039013a, 0x2a003b28    ; 02f7c: v_dual_sub_f32 v40, v56, v57 :: v_dual_sub_f32 v42, v58, v59
    dd 0xcf10415c, 0x005d015e, 0x2d005f2b    ; 02f88: v_dual_add_f32 v43, v92, v93 :: v_dual_add_f32 v45, v94, v95
    dd 0xcf14513c, 0x003d013e, 0x2e003f2c    ; 02f94: v_dual_sub_f32 v44, v60, v61 :: v_dual_sub_f32 v46, v62, v63
    dd 0xcf104160, 0x00610162, 0x3100632f    ; 02fa0: v_dual_add_f32 v47, v96, v97 :: v_dual_add_f32 v49, v98, v99
    dd 0xcf145140, 0x00410146, 0x32004730    ; 02fac: v_dual_sub_f32 v48, v64, v65 :: v_dual_sub_f32 v50, v70, v71
    dd 0xcf104164, 0x00650166, 0x35006733    ; 02fb8: v_dual_add_f32 v51, v100, v101 :: v_dual_add_f32 v53, v102, v103
    dd 0xcf145148, 0x0049014a, 0x36004b34    ; 02fc4: v_dual_sub_f32 v52, v72, v73 :: v_dual_sub_f32 v54, v74, v75
    dd 0xcf104168, 0x0069016a, 0x39006b37    ; 02fd0: v_dual_add_f32 v55, v104, v105 :: v_dual_add_f32 v57, v106, v107
    dd 0xcf14514c, 0x004d014e, 0x3a004f38    ; 02fdc: v_dual_sub_f32 v56, v76, v77 :: v_dual_sub_f32 v58, v78, v79
    dd 0xcf10416c, 0x006d016e, 0x3d006f3b    ; 02fe8: v_dual_add_f32 v59, v108, v109 :: v_dual_add_f32 v61, v110, v111
    dd 0xcf145150, 0x00510152, 0x3e00533c    ; 02ff4: v_dual_sub_f32 v60, v80, v81 :: v_dual_sub_f32 v62, v82, v83
    dd 0x067ee370    ; 03000: v_add_f32_e32 v63, v112, v113
    dd 0x0880ab54    ; 03004: v_sub_f32_e32 v64, v84, v85
    dd 0xbf88ef9f    ; 03008: s_wait_alu depctr_va_vdst(14)
    dd 0xd76d0022, 0x02024501    ; 0300c: v_cvt_pk_bf16_f32 v34, v1, v34
    dd 0xd76d0023, 0x02024923    ; 03014: v_cvt_pk_bf16_f32 v35, v35, v36
    dd 0xd76d0024, 0x02024d25    ; 0301c: v_cvt_pk_bf16_f32 v36, v37, v38
    dd 0xbf88cf9f    ; 03024: s_wait_alu depctr_va_vdst(12)
    dd 0xd76d0025, 0x02025127    ; 03028: v_cvt_pk_bf16_f32 v37, v39, v40
    dd 0xd76d0026, 0x02025529    ; 03030: v_cvt_pk_bf16_f32 v38, v41, v42
    dd 0xbf88af9f    ; 03038: s_wait_alu depctr_va_vdst(10)
    dd 0xd76d0027, 0x0202592b    ; 0303c: v_cvt_pk_bf16_f32 v39, v43, v44
    dd 0xd76d0028, 0x02025d2d    ; 03044: v_cvt_pk_bf16_f32 v40, v45, v46
    dd 0xbf888f9f    ; 0304c: s_wait_alu depctr_va_vdst(8)
    dd 0xd76d0029, 0x0202612f    ; 03050: v_cvt_pk_bf16_f32 v41, v47, v48
    dd 0xd76d002a, 0x02026531    ; 03058: v_cvt_pk_bf16_f32 v42, v49, v50
    dd 0xbf886f9f    ; 03060: s_wait_alu depctr_va_vdst(6)
    dd 0xd76d002b, 0x02026933    ; 03064: v_cvt_pk_bf16_f32 v43, v51, v52
    dd 0xd76d002c, 0x02026d35    ; 0306c: v_cvt_pk_bf16_f32 v44, v53, v54
    dd 0xbf884f9f    ; 03074: s_wait_alu depctr_va_vdst(4)
    dd 0xd76d002d, 0x02027137    ; 03078: v_cvt_pk_bf16_f32 v45, v55, v56
    dd 0xd76d002e, 0x02027539    ; 03080: v_cvt_pk_bf16_f32 v46, v57, v58
    dd 0xbf882f9f    ; 03088: s_wait_alu depctr_va_vdst(2)
    dd 0xd76d002f, 0x0202793b    ; 0308c: v_cvt_pk_bf16_f32 v47, v59, v60
    dd 0xd76d0030, 0x02027d3d    ; 03094: v_cvt_pk_bf16_f32 v48, v61, v62
    dd 0xbf880f9f    ; 0309c: s_wait_alu depctr_va_vdst(0)
    dd 0xd76d0031, 0x0202813f    ; 030a0: v_cvt_pk_bf16_f32 v49, v63, v64
    dd 0x8c7e017e    ; 030a8: s_or_b32 exec_lo, exec_lo, s1
    dd 0xc8c60102, 0x01020103    ; 030ac: v_dual_mul_f32 v1, v2, v0 :: v_dual_mul_f32 v2, v3, v0
    dd 0xc8c60104, 0x03040105    ; 030b4: v_dual_mul_f32 v3, v4, v0 :: v_dual_mul_f32 v4, v5, v0
    dd 0xc8c60106, 0x05060107    ; 030bc: v_dual_mul_f32 v5, v6, v0 :: v_dual_mul_f32 v6, v7, v0
    dd 0xc8c60108, 0x07080109    ; 030c4: v_dual_mul_f32 v7, v8, v0 :: v_dual_mul_f32 v8, v9, v0
    dd 0xc8c6010a, 0x090a010b    ; 030cc: v_dual_mul_f32 v9, v10, v0 :: v_dual_mul_f32 v10, v11, v0
    dd 0xc8c6010c, 0x0b0c010d    ; 030d4: v_dual_mul_f32 v11, v12, v0 :: v_dual_mul_f32 v12, v13, v0
    dd 0xc8c6010e, 0x0d0e010f    ; 030dc: v_dual_mul_f32 v13, v14, v0 :: v_dual_mul_f32 v14, v15, v0
    dd 0xc8c60110, 0x0f320111    ; 030e4: v_dual_mul_f32 v15, v16, v0 :: v_dual_mul_f32 v50, v17, v0
    dd 0xc8c60112, 0x33340113    ; 030ec: v_dual_mul_f32 v51, v18, v0 :: v_dual_mul_f32 v52, v19, v0
    dd 0xc8c60114, 0x14140115    ; 030f4: v_dual_mul_f32 v20, v20, v0 :: v_dual_mul_f32 v21, v21, v0
    dd 0xc8c60116, 0x16160117    ; 030fc: v_dual_mul_f32 v22, v22, v0 :: v_dual_mul_f32 v23, v23, v0
    dd 0xc8c60118, 0x18180119    ; 03104: v_dual_mul_f32 v24, v24, v0 :: v_dual_mul_f32 v25, v25, v0
    dd 0xc8c6011a, 0x1a1a011b    ; 0310c: v_dual_mul_f32 v26, v26, v0 :: v_dual_mul_f32 v27, v27, v0
    dd 0xc8c6011c, 0x1c1c011d    ; 03114: v_dual_mul_f32 v28, v28, v0 :: v_dual_mul_f32 v29, v29, v0
    dd 0xc8c6011e, 0x1e1e011f    ; 0311c: v_dual_mul_f32 v30, v30, v0 :: v_dual_mul_f32 v31, v31, v0
    dd 0xc8c60120, 0x20200121    ; 03124: v_dual_mul_f32 v32, v32, v0 :: v_dual_mul_f32 v33, v33, v0
    dd 0xca220080, 0x1313fc89    ; 0312c: v_dual_mov_b32 v19, 0 :: v_dual_lshlrev_b32 v18, 9, v254
    dd 0x360044ff, 0x7fff7fff    ; 03134: v_and_b32_e32 v0, 0x7fff7fff, v34
    dd 0x362046ff, 0x7fff7fff    ; 0313c: v_and_b32_e32 v16, 0x7fff7fff, v35
    dd 0x362248ff, 0x7fff7fff    ; 03144: v_and_b32_e32 v17, 0x7fff7fff, v36
    dd 0xbe8100ff, 0x7fff7fff    ; 0314c: s_mov_b32 s1, 0x7fff7fff
    dd 0xbf870009    ; 03154: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf212113, 0x00000001, 0x35402543    ; 03158: v_dual_mov_b32 v67, v19 :: v_dual_bitop2_b32 v53, s1, v37 bitop3:0x40
    dd 0x366c4cff, 0x7fff7fff    ; 03164: v_and_b32_e32 v54, 0x7fff7fff, v38
    dd 0xcc0c4010, 0x1a022100    ; 0316c: v_pk_max_u16 v16, v0, v16
    dd 0x366e4eff, 0x7fff7fff    ; 03174: v_and_b32_e32 v55, 0x7fff7fff, v39
    dd 0x367050ff, 0x7fff7fff    ; 0317c: v_and_b32_e32 v56, 0x7fff7fff, v40
    dd 0x367252ff, 0x7fff7fff    ; 03184: v_and_b32_e32 v57, 0x7fff7fff, v41
    dd 0xbf883f9f    ; 0318c: s_wait_alu depctr_va_vdst(3)
    dd 0xd76d0000, 0x02020501    ; 03190: v_cvt_pk_bf16_f32 v0, v1, v2
    dd 0xcc304035, 0x1cd62310    ; 03198: v_pk_max3_u16 v53, v16, v17, v53
    dd 0xd76d0002, 0x02020d05    ; 031a0: v_cvt_pk_bf16_f32 v2, v5, v6
    dd 0x367454ff, 0x7fff7fff    ; 031a8: v_and_b32_e32 v58, 0x7fff7fff, v42
    dd 0x367656ff, 0x7fff7fff    ; 031b0: v_and_b32_e32 v59, 0x7fff7fff, v43
    dd 0xd76d0001, 0x02020903    ; 031b8: v_cvt_pk_bf16_f32 v1, v3, v4
    dd 0xcc304006, 0x1cde6d35    ; 031c0: v_pk_max3_u16 v6, v53, v54, v55
    dd 0xd76d0004, 0x02021509    ; 031c8: v_cvt_pk_bf16_f32 v4, v9, v10
    dd 0x848a8d38    ; 031d0: s_lshl_b64 s[10:11], s[56:57], 13
    dd 0x367858ff, 0x7fff7fff    ; 031d4: v_and_b32_e32 v60, 0x7fff7fff, v44
    dd 0x367a5aff, 0x7fff7fff    ; 031dc: v_and_b32_e32 v61, 0x7fff7fff, v45
    dd 0xcc30400a, 0x1ce67106    ; 031e4: v_pk_max3_u16 v10, v6, v56, v57
    dd 0xbf880f9f    ; 031ec: s_wait_alu depctr_va_vdst(0)
    dd 0xd76d0006, 0x02021d0d    ; 031f0: v_cvt_pk_bf16_f32 v6, v13, v14
    dd 0xa98a0a12    ; 031f8: s_add_nc_u64 s[10:11], s[18:19], s[10:11]
    dd 0x367c5cff, 0x7fff7fff    ; 031fc: v_and_b32_e32 v62, 0x7fff7fff, v46
    dd 0xa988080a    ; 03204: s_add_nc_u64 s[8:9], s[10:11], s[8:9]
    dd 0xcc30400e, 0x1cee750a    ; 03208: v_pk_max3_u16 v14, v10, v58, v59
    dd 0x367e5eff, 0x7fff7fff    ; 03210: v_and_b32_e32 v63, 0x7fff7fff, v47
    dd 0x50202408    ; 03218: v_add_nc_u64_e32 v[16:17], s[8:9], v[18:19]
    dd 0x368060ff, 0x7fff7fff    ; 0321c: v_and_b32_e32 v64, 0x7fff7fff, v48
    dd 0x368262ff, 0x7fff7fff    ; 03224: v_and_b32_e32 v65, 0x7fff7fff, v49
    dd 0xcc304012, 0x1cf6790e    ; 0322c: v_pk_max3_u16 v18, v14, v60, v61
    dd 0xd76d0009, 0x02022b14    ; 03234: v_cvt_pk_bf16_f32 v9, v20, v21
    dd 0xd76d0005, 0x0202190b    ; 0323c: v_cvt_pk_bf16_f32 v5, v11, v12
    dd 0x50208510    ; 03244: v_add_nc_u64_e32 v[16:17], v[16:17], v[66:67]
    dd 0xbf886f9f    ; 03248: s_wait_alu depctr_va_vdst(6)
    dd 0xd76d000a, 0x02022f16    ; 0324c: v_cvt_pk_bf16_f32 v10, v22, v23
    dd 0xcc304012, 0x1cfe7d12    ; 03254: v_pk_max3_u16 v18, v18, v62, v63
    dd 0xd76d000b, 0x02023318    ; 0325c: v_cvt_pk_bf16_f32 v11, v24, v25
    dd 0xd76d000c, 0x0202371a    ; 03264: v_cvt_pk_bf16_f32 v12, v26, v27
    dd 0xd76d000d, 0x02023b1c    ; 0326c: v_cvt_pk_bf16_f32 v13, v28, v29
    dd 0xd76d0003, 0x02021107    ; 03274: v_cvt_pk_bf16_f32 v3, v7, v8
    dd 0xcc304012, 0x1d068112    ; 0327c: v_pk_max3_u16 v18, v18, v64, v65
    dd 0xd76d0007, 0x0202650f    ; 03284: v_cvt_pk_bf16_f32 v7, v15, v50
    dd 0xd76d0008, 0x02026933    ; 0328c: v_cvt_pk_bf16_f32 v8, v51, v52
    dd 0xbf883f9f    ; 03294: s_wait_alu depctr_va_vdst(3)
    dd 0xd76d000e, 0x02023f1e    ; 03298: v_cvt_pk_bf16_f32 v14, v30, v31
    dd 0xd76d000f, 0x02024320    ; 032a0: v_cvt_pk_bf16_f32 v15, v32, v33
    dd 0xd7091012, 0x02022512    ; 032a8: v_max_u16 v18.l, v18.l, v18.h op_sel:[0,1,0]
    dd 0xbf870091    ; 032b0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x7e24d712    ; 032b4: v_cvt_u32_u16_e32 v18, v18.l
    dd 0x4a24249f    ; 032b8: v_add_nc_u32_e32 v18, 31, v18
    dd 0xbf870091    ; 032bc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x32242487    ; 032c0: v_lshrrev_b32_e32 v18, 7, v18
    dd 0x282424ff, 0x00000071    ; 032c4: v_max_u32_e32 v18, 0x71, v18
    dd 0xbf870091    ; 032cc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a2824c8    ; 032d0: v_add_nc_u32_e32 v20, -8, v18
    dd 0x30242897    ; 032d4: v_lshlrev_b32_e32 v18, 23, v20
    dd 0xbf870001    ; 032d8: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd6b40016, 0x02022522    ; 032dc: v_cvt_scalef32_pk8_fp8_bf16 v[22:23], v[34:37], v18
    dd 0xd6b40018, 0x02022526    ; 032e4: v_cvt_scalef32_pk8_fp8_bf16 v[24:25], v[38:41], v18
    dd 0xd6b4001a, 0x0202252a    ; 032ec: v_cvt_scalef32_pk8_fp8_bf16 v[26:27], v[42:45], v18
    dd 0xd6b4001c, 0x0202252e    ; 032f4: v_cvt_scalef32_pk8_fp8_bf16 v[28:29], v[46:49], v18
    dd 0xbf882f9f    ; 032fc: s_wait_alu depctr_va_vdst(2)
    dd 0xee07407c, 0x0b000000, 0x00000010    ; 03300: global_store_b128 v[16:17], v[22:25], off
    dd 0xbf880f9f    ; 0330c: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x0d000000, 0x00001010    ; 03310: global_store_b128 v[16:17], v[26:29], off offset:16
    dd 0xbfc50000    ; 0331c: s_wait_xcnt 0x0
    dd 0xbe812000    ; 03320: s_and_saveexec_b32 s1, s0
    dd 0xbfa50106    ; 03324: s_cbranch_execz 262
    dd 0xee050006, 0x00000012, 0x00000013    ; 03328: global_load_b32 v18, v19, s[6:7]
    dd 0xbfc00000    ; 03334: s_wait_loadcnt 0x0
    dd 0xbf88ff8b    ; 03338: s_wait_alu depctr_vm_vsrc(2)
    dd 0x3e2c2488    ; 0333c: v_lshlrev_b64_e32 v[22:23], 8, v[18:19]
    dd 0xbf870001    ; 03340: s_delay_alu instid0(VALU_DEP_1)
    dd 0x506c2c04    ; 03344: v_add_nc_u64_e32 v[54:55], s[4:5], v[22:23]
    dd 0xbf880f9f    ; 03348: s_wait_alu depctr_va_vdst(0)
    dd 0xee05c07c, 0x00000016, 0x00008036    ; 0334c: global_load_b128 v[22:25], v[54:55], off offset:128
    dd 0xbf88ff8b    ; 03358: s_wait_alu depctr_vm_vsrc(2)
    dd 0xbf850006    ; 0335c: s_clause 0x6
    dd 0xee05c07c, 0x0000001a, 0x00009036    ; 03360: global_load_b128 v[26:29], v[54:55], off offset:144
    dd 0xee05c07c, 0x0000001e, 0x0000a036    ; 0336c: global_load_b128 v[30:33], v[54:55], off offset:160
    dd 0xee05c07c, 0x00000022, 0x0000b036    ; 03378: global_load_b128 v[34:37], v[54:55], off offset:176
    dd 0xee05c07c, 0x00000026, 0x0000c036    ; 03384: global_load_b128 v[38:41], v[54:55], off offset:192
    dd 0xee05c07c, 0x0000002a, 0x0000d036    ; 03390: global_load_b128 v[42:45], v[54:55], off offset:208
    dd 0xee05c07c, 0x0000002e, 0x0000e036    ; 0339c: global_load_b128 v[46:49], v[54:55], off offset:224
    dd 0xee05c07c, 0x00000032, 0x0000f036    ; 033a8: global_load_b128 v[50:53], v[54:55], off offset:240
    dd 0xbfc00007    ; 033b4: s_wait_loadcnt 0x7
    dd 0xcc3d0012, 0x8a022d00    ; 033b8: v_fma_mix_f32_bf16 v18, v0, v22, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d0815, 0x8a022f00    ; 033c0: v_fma_mix_f32_bf16 v21, v0, v23, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d0816, 0x8a022d00    ; 033c8: v_fma_mix_f32_bf16 v22, v0, v22, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d0017, 0x8a022f00    ; 033d0: v_fma_mix_f32_bf16 v23, v0, v23, neg(0) op_sel_hi:[1,0,0]
    dd 0xbfc50000    ; 033d8: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 033dc: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcc3d0036, 0x8a023101    ; 033e0: v_fma_mix_f32_bf16 v54, v1, v24, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d0837, 0x8a023301    ; 033e8: v_fma_mix_f32_bf16 v55, v1, v25, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d0818, 0x8a023101    ; 033f0: v_fma_mix_f32_bf16 v24, v1, v24, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d0019, 0x8a023301    ; 033f8: v_fma_mix_f32_bf16 v25, v1, v25, neg(0) op_sel_hi:[1,0,0]
    dd 0xbfc00006    ; 03400: s_wait_loadcnt 0x6
    dd 0xcc3d0038, 0x8a023502    ; 03404: v_fma_mix_f32_bf16 v56, v2, v26, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d0839, 0x8a023702    ; 0340c: v_fma_mix_f32_bf16 v57, v2, v27, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d081a, 0x8a023502    ; 03414: v_fma_mix_f32_bf16 v26, v2, v26, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d001b, 0x8a023702    ; 0341c: v_fma_mix_f32_bf16 v27, v2, v27, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d003a, 0x8a023903    ; 03424: v_fma_mix_f32_bf16 v58, v3, v28, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d083b, 0x8a023b03    ; 0342c: v_fma_mix_f32_bf16 v59, v3, v29, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d081c, 0x8a023903    ; 03434: v_fma_mix_f32_bf16 v28, v3, v28, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d001d, 0x8a023b03    ; 0343c: v_fma_mix_f32_bf16 v29, v3, v29, neg(0) op_sel_hi:[1,0,0]
    dd 0xbfc00005    ; 03444: s_wait_loadcnt 0x5
    dd 0xcc3d003c, 0x8a023d04    ; 03448: v_fma_mix_f32_bf16 v60, v4, v30, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d083d, 0x8a023f04    ; 03450: v_fma_mix_f32_bf16 v61, v4, v31, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d081e, 0x8a023d04    ; 03458: v_fma_mix_f32_bf16 v30, v4, v30, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d001f, 0x8a023f04    ; 03460: v_fma_mix_f32_bf16 v31, v4, v31, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d003e, 0x8a024105    ; 03468: v_fma_mix_f32_bf16 v62, v5, v32, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d083f, 0x8a024305    ; 03470: v_fma_mix_f32_bf16 v63, v5, v33, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d0820, 0x8a024105    ; 03478: v_fma_mix_f32_bf16 v32, v5, v32, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d0021, 0x8a024305    ; 03480: v_fma_mix_f32_bf16 v33, v5, v33, neg(0) op_sel_hi:[1,0,0]
    dd 0xbfc00004    ; 03488: s_wait_loadcnt 0x4
    dd 0xcc3d0040, 0x8a024506    ; 0348c: v_fma_mix_f32_bf16 v64, v6, v34, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d0841, 0x8a024706    ; 03494: v_fma_mix_f32_bf16 v65, v6, v35, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d0822, 0x8a024506    ; 0349c: v_fma_mix_f32_bf16 v34, v6, v34, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d0023, 0x8a024706    ; 034a4: v_fma_mix_f32_bf16 v35, v6, v35, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d0042, 0x8a024907    ; 034ac: v_fma_mix_f32_bf16 v66, v7, v36, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d0843, 0x8a024b07    ; 034b4: v_fma_mix_f32_bf16 v67, v7, v37, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d0824, 0x8a024907    ; 034bc: v_fma_mix_f32_bf16 v36, v7, v36, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d0025, 0x8a024b07    ; 034c4: v_fma_mix_f32_bf16 v37, v7, v37, neg(0) op_sel_hi:[1,0,0]
    dd 0xbfc00003    ; 034cc: s_wait_loadcnt 0x3
    dd 0xcc3d0045, 0x8a024d08    ; 034d0: v_fma_mix_f32_bf16 v69, v8, v38, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d0846, 0x8a024f08    ; 034d8: v_fma_mix_f32_bf16 v70, v8, v39, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d0826, 0x8a024d08    ; 034e0: v_fma_mix_f32_bf16 v38, v8, v38, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d0027, 0x8a024f08    ; 034e8: v_fma_mix_f32_bf16 v39, v8, v39, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d0047, 0x8a025109    ; 034f0: v_fma_mix_f32_bf16 v71, v9, v40, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d0848, 0x8a025309    ; 034f8: v_fma_mix_f32_bf16 v72, v9, v41, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d0828, 0x8a025109    ; 03500: v_fma_mix_f32_bf16 v40, v9, v40, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d0029, 0x8a025309    ; 03508: v_fma_mix_f32_bf16 v41, v9, v41, neg(0) op_sel_hi:[1,0,0]
    dd 0xbfc00002    ; 03510: s_wait_loadcnt 0x2
    dd 0xcc3d0049, 0x8a02550a    ; 03514: v_fma_mix_f32_bf16 v73, v10, v42, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d084a, 0x8a02570a    ; 0351c: v_fma_mix_f32_bf16 v74, v10, v43, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d082a, 0x8a02550a    ; 03524: v_fma_mix_f32_bf16 v42, v10, v42, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d002b, 0x8a02570a    ; 0352c: v_fma_mix_f32_bf16 v43, v10, v43, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d004b, 0x8a02590b    ; 03534: v_fma_mix_f32_bf16 v75, v11, v44, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d084c, 0x8a025b0b    ; 0353c: v_fma_mix_f32_bf16 v76, v11, v45, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d082c, 0x8a02590b    ; 03544: v_fma_mix_f32_bf16 v44, v11, v44, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d002d, 0x8a025b0b    ; 0354c: v_fma_mix_f32_bf16 v45, v11, v45, neg(0) op_sel_hi:[1,0,0]
    dd 0xbfc00001    ; 03554: s_wait_loadcnt 0x1
    dd 0xcc3d004d, 0x8a025d0c    ; 03558: v_fma_mix_f32_bf16 v77, v12, v46, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d084e, 0x8a025f0c    ; 03560: v_fma_mix_f32_bf16 v78, v12, v47, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d082e, 0x8a025d0c    ; 03568: v_fma_mix_f32_bf16 v46, v12, v46, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d002f, 0x8a025f0c    ; 03570: v_fma_mix_f32_bf16 v47, v12, v47, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d004f, 0x8a02610d    ; 03578: v_fma_mix_f32_bf16 v79, v13, v48, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d0850, 0x8a02630d    ; 03580: v_fma_mix_f32_bf16 v80, v13, v49, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d0830, 0x8a02610d    ; 03588: v_fma_mix_f32_bf16 v48, v13, v48, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d0031, 0x8a02630d    ; 03590: v_fma_mix_f32_bf16 v49, v13, v49, neg(0) op_sel_hi:[1,0,0]
    dd 0xbfc00000    ; 03598: s_wait_loadcnt 0x0
    dd 0xcc3d0051, 0x8a02650e    ; 0359c: v_fma_mix_f32_bf16 v81, v14, v50, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d0852, 0x8a02670e    ; 035a4: v_fma_mix_f32_bf16 v82, v14, v51, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d0832, 0x8a02650e    ; 035ac: v_fma_mix_f32_bf16 v50, v14, v50, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d0033, 0x8a02670e    ; 035b4: v_fma_mix_f32_bf16 v51, v14, v51, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d0053, 0x8a02690f    ; 035bc: v_fma_mix_f32_bf16 v83, v15, v52, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d0854, 0x8a026b0f    ; 035c4: v_fma_mix_f32_bf16 v84, v15, v53, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d0834, 0x8a02690f    ; 035cc: v_fma_mix_f32_bf16 v52, v15, v52, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d0035, 0x8a026b0f    ; 035d4: v_fma_mix_f32_bf16 v53, v15, v53, neg(0) op_sel_hi:[1,0,0]
    dd 0xcf104112, 0x00150145, 0x12004600    ; 035dc: v_dual_add_f32 v0, v18, v21 :: v_dual_add_f32 v18, v69, v70
    dd 0xcf145116, 0x00170118, 0x03001901    ; 035e8: v_dual_sub_f32 v1, v22, v23 :: v_dual_sub_f32 v3, v24, v25
    dd 0xcf104136, 0x00370138, 0x04003902    ; 035f4: v_dual_add_f32 v2, v54, v55 :: v_dual_add_f32 v4, v56, v57
    dd 0xcf14511a, 0x001b011c, 0x07001d05    ; 03600: v_dual_sub_f32 v5, v26, v27 :: v_dual_sub_f32 v7, v28, v29
    dd 0xcf10413a, 0x003b013c, 0x08003d06    ; 0360c: v_dual_add_f32 v6, v58, v59 :: v_dual_add_f32 v8, v60, v61
    dd 0xcf14511e, 0x001f0120, 0x0b002109    ; 03618: v_dual_sub_f32 v9, v30, v31 :: v_dual_sub_f32 v11, v32, v33
    dd 0xcf10413e, 0x003f0140, 0x0c00410a    ; 03624: v_dual_add_f32 v10, v62, v63 :: v_dual_add_f32 v12, v64, v65
    dd 0xcf145122, 0x00230124, 0x0f00250d    ; 03630: v_dual_sub_f32 v13, v34, v35 :: v_dual_sub_f32 v15, v36, v37
    dd 0xcf104142, 0x00430147, 0x1600480e    ; 0363c: v_dual_add_f32 v14, v66, v67 :: v_dual_add_f32 v22, v71, v72
    dd 0xcf145126, 0x00270128, 0x17002915    ; 03648: v_dual_sub_f32 v21, v38, v39 :: v_dual_sub_f32 v23, v40, v41
    dd 0xc90a9549, 0x1818572a    ; 03654: v_dual_add_f32 v24, v73, v74 :: v_dual_sub_f32 v25, v42, v43
    dd 0xc90a994b, 0x1a1a5b2c    ; 0365c: v_dual_add_f32 v26, v75, v76 :: v_dual_sub_f32 v27, v44, v45
    dd 0xc90a9d4d, 0x1c1c5f2e    ; 03664: v_dual_add_f32 v28, v77, v78 :: v_dual_sub_f32 v29, v46, v47
    dd 0xc90aa14f, 0x1e1e6330    ; 0366c: v_dual_add_f32 v30, v79, v80 :: v_dual_sub_f32 v31, v48, v49
    dd 0xc90aa551, 0x20206732    ; 03674: v_dual_add_f32 v32, v81, v82 :: v_dual_sub_f32 v33, v50, v51
    dd 0xc90aa953, 0x22226b34    ; 0367c: v_dual_add_f32 v34, v83, v84 :: v_dual_sub_f32 v35, v52, v53
    dd 0xbf88ef9f    ; 03684: s_wait_alu depctr_va_vdst(14)
    dd 0xd76d0000, 0x02020300    ; 03688: v_cvt_pk_bf16_f32 v0, v0, v1
    dd 0xbf88df9f    ; 03690: s_wait_alu depctr_va_vdst(13)
    dd 0xd76d0001, 0x02020702    ; 03694: v_cvt_pk_bf16_f32 v1, v2, v3
    dd 0xbf88cf9f    ; 0369c: s_wait_alu depctr_va_vdst(12)
    dd 0xd76d0002, 0x02020b04    ; 036a0: v_cvt_pk_bf16_f32 v2, v4, v5
    dd 0xbf88bf9f    ; 036a8: s_wait_alu depctr_va_vdst(11)
    dd 0xd76d0003, 0x02020f06    ; 036ac: v_cvt_pk_bf16_f32 v3, v6, v7
    dd 0xbf88af9f    ; 036b4: s_wait_alu depctr_va_vdst(10)
    dd 0xd76d0004, 0x02021308    ; 036b8: v_cvt_pk_bf16_f32 v4, v8, v9
    dd 0xbf889f9f    ; 036c0: s_wait_alu depctr_va_vdst(9)
    dd 0xd76d0005, 0x0202170a    ; 036c4: v_cvt_pk_bf16_f32 v5, v10, v11
    dd 0xbf888f9f    ; 036cc: s_wait_alu depctr_va_vdst(8)
    dd 0xd76d0006, 0x02021b0c    ; 036d0: v_cvt_pk_bf16_f32 v6, v12, v13
    dd 0xbf887f9f    ; 036d8: s_wait_alu depctr_va_vdst(7)
    dd 0xd76d0007, 0x02021f0e    ; 036dc: v_cvt_pk_bf16_f32 v7, v14, v15
    dd 0xbf886f9f    ; 036e4: s_wait_alu depctr_va_vdst(6)
    dd 0xd76d0008, 0x02022b12    ; 036e8: v_cvt_pk_bf16_f32 v8, v18, v21
    dd 0xd76d0009, 0x02022f16    ; 036f0: v_cvt_pk_bf16_f32 v9, v22, v23
    dd 0xbf885f9f    ; 036f8: s_wait_alu depctr_va_vdst(5)
    dd 0xd76d000a, 0x02023318    ; 036fc: v_cvt_pk_bf16_f32 v10, v24, v25
    dd 0xbf884f9f    ; 03704: s_wait_alu depctr_va_vdst(4)
    dd 0xd76d000b, 0x0202371a    ; 03708: v_cvt_pk_bf16_f32 v11, v26, v27
    dd 0xbf883f9f    ; 03710: s_wait_alu depctr_va_vdst(3)
    dd 0xd76d000c, 0x02023b1c    ; 03714: v_cvt_pk_bf16_f32 v12, v28, v29
    dd 0xbf882f9f    ; 0371c: s_wait_alu depctr_va_vdst(2)
    dd 0xd76d000d, 0x02023f1e    ; 03720: v_cvt_pk_bf16_f32 v13, v30, v31
    dd 0xbf881f9f    ; 03728: s_wait_alu depctr_va_vdst(1)
    dd 0xd76d000e, 0x02024320    ; 0372c: v_cvt_pk_bf16_f32 v14, v32, v33
    dd 0xbf880f9f    ; 03734: s_wait_alu depctr_va_vdst(0)
    dd 0xd76d000f, 0x02024722    ; 03738: v_cvt_pk_bf16_f32 v15, v34, v35
    dd 0x8c7e017e    ; 03740: s_or_b32 exec_lo, exec_lo, s1
    dd 0xbe8000ff, 0x7fff7fff    ; 03744: s_mov_b32 s0, 0x7fff7fff
    dd 0xbf870009    ; 0374c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf452084, 0x00fe0000, 0x15400012    ; 03750: v_dual_lshlrev_b32 v18, 4, v254 :: v_dual_bitop2_b32 v21, s0, v0 bitop3:0x40
    dd 0xbf88ff87    ; 0375c: s_wait_alu depctr_vm_vsrc(1)
    dd 0x362c02ff, 0x7fff7fff    ; 03760: v_and_b32_e32 v22, 0x7fff7fff, v1
    dd 0x363004ff, 0x7fff7fff    ; 03768: v_and_b32_e32 v24, 0x7fff7fff, v2
    dd 0x363206ff, 0x7fff7fff    ; 03770: v_and_b32_e32 v25, 0x7fff7fff, v3
    dd 0x84808838    ; 03778: s_lshl_b64 s[0:1], s[56:57], 8
    dd 0xbf88ff83    ; 0377c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x363408ff, 0x7fff7fff    ; 03780: v_and_b32_e32 v26, 0x7fff7fff, v4
    dd 0xcc0c4015, 0x1a022d15    ; 03788: v_pk_max_u16 v21, v21, v22
    dd 0xa9800002    ; 03790: s_add_nc_u64 s[0:1], s[2:3], s[0:1]
    dd 0x36360aff, 0x7fff7fff    ; 03794: v_and_b32_e32 v27, 0x7fff7fff, v5
    dd 0x502c2400    ; 0379c: v_add_nc_u64_e32 v[22:23], s[0:1], v[18:19]
    dd 0x32248885    ; 037a0: v_lshrrev_b32_e32 v18, 5, v68
    dd 0xcc304015, 0x1c663115    ; 037a4: v_pk_max3_u16 v21, v21, v24, v25
    dd 0x36380cff, 0x7fff7fff    ; 037ac: v_and_b32_e32 v28, 0x7fff7fff, v6
    dd 0x363a0eff, 0x7fff7fff    ; 037b4: v_and_b32_e32 v29, 0x7fff7fff, v7
    dd 0x363c10ff, 0x7fff7fff    ; 037bc: v_and_b32_e32 v30, 0x7fff7fff, v8
    dd 0x502c2516    ; 037c4: v_add_nc_u64_e32 v[22:23], v[22:23], v[18:19]
    dd 0xcc304012, 0x1c6e3515    ; 037c8: v_pk_max3_u16 v18, v21, v26, v27
    dd 0x363e12ff, 0x7fff7fff    ; 037d0: v_and_b32_e32 v31, 0x7fff7fff, v9
    dd 0x364014ff, 0x7fff7fff    ; 037d8: v_and_b32_e32 v32, 0x7fff7fff, v10
    dd 0x364216ff, 0x7fff7fff    ; 037e0: v_and_b32_e32 v33, 0x7fff7fff, v11
    dd 0x364418ff, 0x7fff7fff    ; 037e8: v_and_b32_e32 v34, 0x7fff7fff, v12
    dd 0xcc304012, 0x1c763912    ; 037f0: v_pk_max3_u16 v18, v18, v28, v29
    dd 0x36461aff, 0x7fff7fff    ; 037f8: v_and_b32_e32 v35, 0x7fff7fff, v13
    dd 0x36481cff, 0x7fff7fff    ; 03800: v_and_b32_e32 v36, 0x7fff7fff, v14
    dd 0x364a1eff, 0x7fff7fff    ; 03808: v_and_b32_e32 v37, 0x7fff7fff, v15
    dd 0xbf870094    ; 03810: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcc304012, 0x1c7e3d12    ; 03814: v_pk_max3_u16 v18, v18, v30, v31
    dd 0xcc304012, 0x1c864112    ; 0381c: v_pk_max3_u16 v18, v18, v32, v33
    dd 0xbf870091    ; 03824: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcc304012, 0x1c8e4512    ; 03828: v_pk_max3_u16 v18, v18, v34, v35
    dd 0xcc304012, 0x1c964912    ; 03830: v_pk_max3_u16 v18, v18, v36, v37
    dd 0xbf870091    ; 03838: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd7091012, 0x02022512    ; 0383c: v_max_u16 v18.l, v18.l, v18.h op_sel:[0,1,0]
    dd 0x7e24d712    ; 03844: v_cvt_u32_u16_e32 v18, v18.l
    dd 0xbf870091    ; 03848: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a24249f    ; 0384c: v_add_nc_u32_e32 v18, 31, v18
    dd 0x32242487    ; 03850: v_lshrrev_b32_e32 v18, 7, v18
    dd 0xbf870091    ; 03854: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x282424ff, 0x00000071    ; 03858: v_max_u32_e32 v18, 0x71, v18
    dd 0x4a2424c8    ; 03860: v_add_nc_u32_e32 v18, -8, v18
    dd 0xbf870121    ; 03864: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x30302497    ; 03868: v_lshlrev_b32_e32 v24, 23, v18
    dd 0xd6560019, 0x04511112    ; 0386c: v_lshl_or_b32 v25, v18, 8, v20
    dd 0xd6b40012, 0x02023100    ; 03874: v_cvt_scalef32_pk8_fp8_bf16 v[18:19], v[0:3], v24
    dd 0xd6b40014, 0x02023104    ; 0387c: v_cvt_scalef32_pk8_fp8_bf16 v[20:21], v[4:7], v24
    dd 0xd6b40000, 0x02023108    ; 03884: v_cvt_scalef32_pk8_fp8_bf16 v[0:1], v[8:11], v24
    dd 0xd6b40002, 0x0202310c    ; 0388c: v_cvt_scalef32_pk8_fp8_bf16 v[2:3], v[12:15], v24
    dd 0xbf882f9f    ; 03894: s_wait_alu depctr_va_vdst(2)
    dd 0xee07407c, 0x09000000, 0x00002010    ; 03898: global_store_b128 v[16:17], v[18:21], off offset:32
    dd 0xbf880f9f    ; 038a4: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x00000000, 0x00003010    ; 038a8: global_store_b128 v[16:17], v[0:3], off offset:48
    dd 0xee06407c, 0x0c800000, 0x00000016    ; 038b4: global_store_b16 v[22:23], v25, off
    dd 0xbfb60003    ; 038c0: s_sendmsg sendmsg(MSG_DEALLOC_VGPRS)
    dd 0xbfb00000    ; 038c4: s_endpgm
