; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT
; Attention for all rows of a step with the rotation of the output in the same launch, non-temporal loads.
; LDS 152576 B, kernarg 184 B, code 13876 B. Layout: see arch/gfx1250/tools/co2plasm.py.
bits 64

; ---- kernel descriptor ----
    db 0x00, 0x54, 0x02, 0x00, 0x00, 0x00, 0x00, 0x00, 0xb8, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00
    db 0x00, 0x01, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00
    db 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0xd0, 0x06, 0x00, 0x00
    db 0x19, 0x00, 0x0f, 0xc0, 0x84, 0x01, 0x00, 0x00, 0x08, 0x04, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00
    times (256 - 64) db 0

; ---- code ----
    dd 0xb9800641, 0x00000001    ; 00000: s_setreg_imm32_b32 hwreg(HW_REG_WAVE_MODE, 25, 1), 1
    dd 0xbec00180    ; 00008: s_mov_b64 s[64:65], 0
    dd 0x7e000000    ; 0000c: v_nop
    dd 0xee174040, 0x00040000, 0x00000000    ; 00010: global_prefetch_b8 v0, s[64:65] scope:SCOPE_SE
    dd 0xb980081a, 0x00000002    ; 0001c: s_setreg_imm32_b32 hwreg(HW_REG_WAVE_SCHED_MODE, 0, 2), 2
    dd 0xbebe0100    ; 00024: s_mov_b64 s[62:63], s[0:1]
    dd 0xf4108100, 0xf8000000    ; 00028: s_load_b512 s[4:19], s[0:1], 0x0 nv
    dd 0xbfc50000    ; 00030: s_wait_xcnt 0x0
    dd 0x8b008f72    ; 00034: s_and_b32 s0, ttmp6, 15
    dd 0x9302ff72, 0x0004000c    ; 00038: s_bfe_u32 s2, ttmp6, 0x4000c
    dd 0xbeac0081    ; 00040: s_mov_b32 s44, 1
    dd 0x9303ff72, 0x00040010    ; 00044: s_bfe_u32 s3, ttmp6, 0x40010
    dd 0x9315ff72, 0x00040004    ; 0004c: s_bfe_u32 s21, ttmp6, 0x40004
    dd 0xf410691f, 0xf8000040    ; 00054: s_load_b256 s[36:43], s[62:63], 0x40 nv
    dd 0xbe9b0080    ; 0005c: s_mov_b32 s27, 0
    dd 0xb896199c    ; 00060: s_getreg_b32 s22, hwreg(HW_REG_IB_STS2, 6, 4)
    dd 0xbe980084    ; 00064: s_mov_b32 s24, 4
    dd 0xb0010200    ; 00068: s_movk_i32 s1, 0x200
    dd 0xbeb00090    ; 0006c: s_mov_b32 s48, 16
    dd 0xbe9400ff, 0x07900000    ; 00070: s_mov_b32 s20, 0x7900000
    dd 0x81028102    ; 00078: s_add_co_i32 s2, s2, 1
    dd 0x81038103    ; 0007c: s_add_co_i32 s3, s3, 1
    dd 0x96020275    ; 00080: s_mul_i32 s2, ttmp9, s2
    dd 0x96030373    ; 00084: s_mul_i32 s3, ttmp7, s3
    dd 0x81000200    ; 00088: s_add_co_i32 s0, s0, s2
    dd 0x81150315    ; 0008c: s_add_co_i32 s21, s21, s3
    dd 0xbf068016    ; 00090: s_cmp_eq_u32 s22, 0
    dd 0xf410a71f, 0xf8000074    ; 00094: s_load_b96 s[28:30], s[62:63], 0x74 nv
    dd 0x983c0075    ; 0009c: s_cselect_b32 s60, ttmp9, s0
    dd 0x98001573    ; 000a0: s_cselect_b32 s0, ttmp7, s21
    dd 0x863d9f3c    ; 000a4: s_ashr_i32 s61, s60, 31
    dd 0x84028400    ; 000a8: s_lshl_b32 s2, s0, 4
    dd 0xf4104e1f, 0xf8000064    ; 000ac: s_load_b128 s[56:59], s[62:63], 0x64 nv
    dd 0xcf212080, 0x0000009f, 0x014000d2    ; 000b4: v_dual_mov_b32 v210, 0 :: v_dual_bitop2_b32 v1, 31, v0 bitop3:0x40
    dd 0x7e000500    ; 000c0: v_readfirstlane_b32 s0, v0
    dd 0x37fc008f    ; 000c4: v_and_b32_e32 v254, 15, v0
    dd 0xbea2001b    ; 000c8: s_mov_b32 s34, s27
    dd 0x80831b01    ; 000cc: s_sub_co_u32 s3, s1, s27
    dd 0x8a2e8003    ; 000d0: s_max_i32 s46, s3, 0
    dd 0x851f8500    ; 000d4: s_lshr_b32 s31, s0, 5
    dd 0x8415902e    ; 000d8: s_lshl_b32 s21, s46, 16
    dd 0x9600ff1f, 0x00000840    ; 000dc: s_mul_i32 s0, s31, 0x840
    dd 0x8403821f    ; 000e4: s_lshl_b32 s3, s31, 2
    dd 0x812dff00, 0x00023300    ; 000e8: s_add_co_i32 s45, s0, 0x23300
    dd 0x8c1a0203    ; 000f0: s_or_b32 s26, s3, s2
    dd 0x3805fc02    ; 000f4: v_or_b32_e32 v2, s2, v254
    dd 0xbfc70000    ; 000f8: s_wait_kmcnt 0x0
    dd 0x86179f1c    ; 000fc: s_ashr_i32 s23, s28, 31
    dd 0xbe96001c    ; 00100: s_mov_b32 s22, s28
    dd 0xbe99001c    ; 00104: s_mov_b32 s25, s28
    dd 0xaab21a16    ; 00108: s_mul_u64 s[50:51], s[22:23], s[26:27]
    dd 0x300c0482    ; 0010c: v_lshlrev_b32_e32 v6, 2, v2
    dd 0x86359f3b    ; 00110: s_ashr_i32 s53, s59, 31
    dd 0x84008238    ; 00114: s_lshl_b32 s0, s56, 2
    dd 0xbeb4003b    ; 00118: s_mov_b32 s52, s59
    dd 0x80831a38    ; 0011c: s_sub_co_u32 s3, s56, s26
    dd 0xaab43c34    ; 00120: s_mul_u64 s[52:53], s[52:53], s[60:61]
    dd 0x8b1aff17, 0x0000ffff    ; 00124: s_and_b32 s26, s23, 0xffff
    dd 0x8a2f8003    ; 0012c: s_max_i32 s47, s3, 0
    dd 0x8596902e    ; 00130: s_lshr_b64 s[22:23], s[46:47], 16
    dd 0x8503902f    ; 00134: s_lshr_b32 s3, s47, 16
    dd 0xa9843404    ; 00138: s_add_nc_u64 s[4:5], s[4:5], s[52:53]
    dd 0x8c17ff03, 0x02000000    ; 0013c: s_or_b32 s23, s3, 0x2000000
    dd 0xa9ae0432    ; 00144: s_add_nc_u64 s[46:47], s[50:51], s[4:5]
    dd 0xbf870499    ; 00148: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8b03ff2f, 0x01ffffff    ; 0014c: s_and_b32 s3, s47, 0x1ffffff
    dd 0x8c2fff03, 0x80000000    ; 00154: s_or_b32 s47, s3, 0x80000000
    dd 0xbf108010    ; 0015c: s_cmp_eq_u64 s[16:17], 0
    dd 0xd0710001, 0x7c080000, 0x7c7c142c    ; 00160: tensor_load_to_lds s[44:47], s[20:27] scope:SCOPE_DEV
    dd 0x7e000000    ; 0016c: v_nop
    dd 0x984280c1    ; 00170: s_cselect_b32 s66, -1, 0
    dd 0xbf870009    ; 00174: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b037e42    ; 00178: s_and_b32 s3, s66, exec_lo
    dd 0x98000080    ; 0017c: s_cselect_b32 s0, 0, s0
    dd 0x84c0823c    ; 00180: s_lshl_b64 s[64:65], s[60:61], 2
    dd 0x851a8700    ; 00184: s_lshr_b32 s26, s0, 7
    dd 0x84239900    ; 00188: s_lshl_b32 s35, s0, 25
    dd 0xa9844024    ; 0018c: s_add_nc_u64 s[4:5], s[36:37], s[64:65]
    dd 0xa9964028    ; 00190: s_add_nc_u64 s[22:23], s[40:41], s[64:65]
    dd 0xbf880f9f    ; 00194: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850001    ; 00198: s_clause 0x1
    dd 0xee054004, 0x00000002, 0x000000d2    ; 0019c: global_load_b64 v[2:3], v210, s[4:5]
    dd 0xee054016, 0x00000004, 0x000000d2    ; 001a8: global_load_b64 v[4:5], v210, s[22:23]
    dd 0x8c982210    ; 001b4: s_or_b64 s[24:25], s[16:17], s[34:35]
    dd 0xc405007c, 0x408030ff, 0x00000006    ; 001b8: buffer_load_b32 v255, v6, s[24:27], null offen
    dd 0xbfc00002    ; 001c4: s_wait_loadcnt 0x2
    dd 0x7e080502    ; 001c8: v_readfirstlane_b32 s4, v2
    dd 0x7e000503    ; 001cc: v_readfirstlane_b32 s0, v3
    dd 0xbfc00001    ; 001d0: s_wait_loadcnt 0x1
    dd 0x7e200504    ; 001d4: v_readfirstlane_b32 s16, v4
    dd 0x7e060505    ; 001d8: v_readfirstlane_b32 s3, v5
    dd 0x81eb0400    ; 001dc: s_sub_co_i32 vcc_hi, s0, s4
    dd 0x81e81003    ; 001e0: s_sub_co_i32 s104, s3, s16
    dd 0x8134bf6b    ; 001e4: s_add_co_i32 s52, vcc_hi, 63
    dd 0x8100bf68    ; 001e8: s_add_co_i32 s0, s104, 63
    dd 0x86039f34    ; 001ec: s_ashr_i32 s3, s52, 31
    dd 0x86059f00    ; 001f0: s_ashr_i32 s5, s0, 31
    dd 0x85039a03    ; 001f4: s_lshr_b32 s3, s3, 26
    dd 0x85059a05    ; 001f8: s_lshr_b32 s5, s5, 26
    dd 0x81030334    ; 001fc: s_add_co_i32 s3, s52, s3
    dd 0x81000500    ; 00200: s_add_co_i32 s0, s0, s5
    dd 0x86218603    ; 00204: s_ashr_i32 s33, s3, 6
    dd 0x86008600    ; 00208: s_ashr_i32 s0, s0, 6
    dd 0xbf870499    ; 0020c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x81432100    ; 00210: s_add_co_i32 s67, s0, s33
    dd 0xbf048143    ; 00214: s_cmp_lt_i32 s67, 1
    dd 0xbfa200c2    ; 00218: s_cbranch_scc1 194
    dd 0xbf860040    ; 0021c: s_set_vgpr_msb 64
    dd 0xd7610000, 0x0201001f    ; 00220: v_writelane_b32 v0 /*v256*/, s31, 0
    dd 0xbf864000    ; 00228: s_set_vgpr_msb 0x4000
    dd 0xd72c0002, 0x0203fc1e    ; 0022c: v_mul_lo_u32 v2, s30, v254
    dd 0x86179f1d    ; 00234: s_ashr_i32 s23, s29, 31
    dd 0x86039f02    ; 00238: s_ashr_i32 s3, s2, 31
    dd 0x861f9f1e    ; 0023c: s_ashr_i32 s31, s30, 31
    dd 0x81950238    ; 00240: s_sub_co_i32 s21, s56, s2
    dd 0x86119f10    ; 00244: s_ashr_i32 s17, s16, 31
    dd 0x86059f04    ; 00248: s_ashr_i32 s5, s4, 31
    dd 0x84199b6b    ; 0024c: s_lshl_b32 s25, vcc_hi, 27
    dd 0x9300ff6b, 0x00190005    ; 00250: s_bfe_u32 s0, vcc_hi, 0x190005
    dd 0x84239b68    ; 00258: s_lshl_b32 s35, s104, 27
    dd 0x935dff68, 0x00190005    ; 0025c: s_bfe_u32 s93, s104, 0x190005
    dd 0xbee000ff, 0xc0000001    ; 00264: s_mov_b32 s96, 0xc0000001
    dd 0xaa82021e    ; 0026c: s_mul_u64 s[2:3], s[30:31], s[2:3]
    dd 0x9615151e    ; 00270: s_mul_i32 s21, s30, s21
    dd 0x84908210    ; 00274: s_lshl_b64 s[16:17], s[16:17], 2
    dd 0x84848204    ; 00278: s_lshl_b64 s[4:5], s[4:5], 2
    dd 0x841f9915    ; 0027c: s_lshl_b32 s31, s21, 25
    dd 0x851a8715    ; 00280: s_lshr_b32 s26, s21, 7
    dd 0xa9a4102a    ; 00284: s_add_nc_u64 s[36:37], s[42:43], s[16:17]
    dd 0xa9840426    ; 00288: s_add_nc_u64 s[4:5], s[38:39], s[4:5]
    dd 0xf4104a1f, 0xf8000088    ; 0028c: s_load_b128 s[40:43], s[62:63], 0x88 nv
    dd 0xbe96001d    ; 00294: s_mov_b32 s22, s29
    dd 0xbe9e001b    ; 00298: s_mov_b32 s30, s27
    dd 0xaa963c16    ; 0029c: s_mul_u64 s[22:23], s[22:23], s[60:61]
    dd 0xbe98001b    ; 002a0: s_mov_b32 s24, s27
    dd 0xbea2001b    ; 002a4: s_mov_b32 s34, s27
    dd 0x8c901804    ; 002a8: s_or_b64 s[16:17], s[4:5], s[24:25]
    dd 0x8ca22224    ; 002ac: s_or_b64 s[34:35], s[36:37], s[34:35]
    dd 0xa9841606    ; 002b0: s_add_nc_u64 s[4:5], s[6:7], s[22:23]
    dd 0xbed4001b    ; 002b4: s_mov_b32 s84, s27
    dd 0xa9820204    ; 002b8: s_add_nc_u64 s[2:3], s[4:5], s[2:3]
    dd 0xbedb001b    ; 002bc: s_mov_b32 s91, s27
    dd 0x8c981e02    ; 002c0: s_or_b64 s[24:25], s[2:3], s[30:31]
    dd 0xbee40060    ; 002c4: s_mov_b32 s100, s96
    dd 0xbf880f9f    ; 002c8: s_wait_alu depctr_va_vdst(0)
    dd 0xc405c07c, 0x408030fa, 0x00000002    ; 002cc: buffer_load_b128 v[250:253], v2, s[24:27], null offen
    dd 0xbfc50000    ; 002d8: s_wait_xcnt 0x0
    dd 0xbe980088    ; 002dc: s_mov_b32 s24, 8
    dd 0x7e040500    ; 002e0: v_readfirstlane_b32 s2, v0
    dd 0xbed80018    ; 002e4: s_mov_b32 s88, s24
    dd 0x85038502    ; 002e8: s_lshr_b32 s3, s2, 5
    dd 0xbf8704b9    ; 002ec: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0x845e8403    ; 002f0: s_lshl_b32 s94, s3, 4
    dd 0x965fff03, 0x00002100    ; 002f4: s_mul_i32 s95, s3, 0x2100
    dd 0x845c8803    ; 002fc: s_lshl_b32 s92, s3, 8
    dd 0x8c5cff5c, 0x00008400    ; 00300: s_or_b32 s92, s92, 0x8400
    dd 0xbf02bf34    ; 00308: s_cmp_gt_i32 s52, 63
    dd 0x98020d09    ; 0030c: s_cselect_b32 s2, s9, s13
    dd 0x98620c08    ; 00310: s_cselect_b32 s98, s8, s12
    dd 0xbe86003a    ; 00314: s_mov_b32 s6, s58
    dd 0xbf860040    ; 00318: s_set_vgpr_msb 64
    dd 0xd7610000, 0x02010204    ; 0031c: v_writelane_b32 v0 /*v256*/, s4, 1
    dd 0xd7610000, 0x02010405    ; 00324: v_writelane_b32 v0 /*v256*/, s5, 2
    dd 0xd7610000, 0x02010606    ; 0032c: v_writelane_b32 v0 /*v256*/, s6, 3
    dd 0xd7610000, 0x02010807    ; 00334: v_writelane_b32 v0 /*v256*/, s7, 4
    dd 0x981f3a39    ; 0033c: s_cselect_b32 s31, s57, s58
    dd 0x98040f0b    ; 00340: s_cselect_b32 s4, s11, s15
    dd 0x98660e0a    ; 00344: s_cselect_b32 s102, s10, s14
    dd 0x980b8080    ; 00348: s_cselect_b32 s11, 0, 0
    dd 0x980a5d00    ; 0034c: s_cselect_b32 s10, s0, s93
    dd 0x98092311    ; 00350: s_cselect_b32 s9, s17, s35
    dd 0x98082210    ; 00354: s_cselect_b32 s8, s16, s34
    dd 0x9835686b    ; 00358: s_cselect_b32 s53, vcc_hi, s104
    dd 0xbfc70000    ; 0035c: s_wait_kmcnt 0x0
    dd 0x98192a28    ; 00360: s_cselect_b32 s25, s40, s42
    dd 0xbe86012a    ; 00364: s_mov_b64 s[6:7], s[42:43]
    dd 0xd7610000, 0x02010a04    ; 00368: v_writelane_b32 v0 /*v256*/, s4, 5
    dd 0xd7610000, 0x02010c05    ; 00370: v_writelane_b32 v0 /*v256*/, s5, 6
    dd 0xd7610000, 0x02010e06    ; 00378: v_writelane_b32 v0 /*v256*/, s6, 7
    dd 0xd7610000, 0x02011007    ; 00380: v_writelane_b32 v0 /*v256*/, s7, 8
    dd 0x98592b29    ; 00388: s_cselect_b32 s89, s41, s43
    dd 0x8b05ff02, 0x01ffffff    ; 0038c: s_and_b32 s5, s2, 0x1ffffff
    dd 0x8b04ff04, 0x01ffffff    ; 00394: s_and_b32 s4, s4, 0x1ffffff
    dd 0x89068021    ; 0039c: s_min_i32 s6, s33, 0
    dd 0x84028603    ; 003a0: s_lshl_b32 s2, s3, 6
    dd 0x81875e35    ; 003a4: s_sub_co_i32 s7, s53, s94
    dd 0x8c63ff05, 0x80000000    ; 003a8: s_or_b32 s99, s5, 0x80000000
    dd 0x86059f19    ; 003b0: s_ashr_i32 s5, s25, 31
    dd 0x8c67ff04, 0x80000000    ; 003b4: s_or_b32 s103, s4, 0x80000000
    dd 0x86049f59    ; 003bc: s_ashr_i32 s4, s89, 31
    dd 0x84158806    ; 003c0: s_lshl_b32 s21, s6, 8
    dd 0x84368606    ; 003c4: s_lshl_b32 s54, s6, 6
    dd 0x8b1aff05, 0x0000ffff    ; 003c8: s_and_b32 s26, s5, 0xffff
    dd 0x8b5aff04, 0x0000ffff    ; 003d0: s_and_b32 s90, s4, 0xffff
    dd 0x81851502    ; 003d8: s_sub_co_i32 s5, s2, s21
    dd 0x81043607    ; 003dc: s_add_co_i32 s4, s7, s54
    dd 0x80871b1f    ; 003e0: s_sub_co_u32 s7, s31, s27
    dd 0x80811b01    ; 003e4: s_sub_co_u32 s1, s1, s27
    dd 0x809c1b30    ; 003e8: s_sub_co_u32 s28, s48, s27
    dd 0x8a068001    ; 003ec: s_max_i32 s6, s1, 0
    dd 0x84159006    ; 003f0: s_lshl_b32 s21, s6, 16
    dd 0x8a078007    ; 003f4: s_max_i32 s7, s7, 0
    dd 0x85969006    ; 003f8: s_lshr_b64 s[22:23], s[6:7], 16
    dd 0x85019007    ; 003fc: s_lshr_b32 s1, s7, 16
    dd 0x8a06801c    ; 00400: s_max_i32 s6, s28, 0
    dd 0x84559006    ; 00404: s_lshl_b32 s85, s6, 16
    dd 0x85d69006    ; 00408: s_lshr_b64 s[86:87], s[6:7], 16
    dd 0x8c17ff01, 0x02000000    ; 0040c: s_or_b32 s23, s1, 0x2000000
    dd 0x8c57ff01, 0x00100000    ; 00414: s_or_b32 s87, s1, 0x100000
    dd 0xbf028f04    ; 0041c: s_cmp_gt_i32 s4, 15
    dd 0xf4128904, 0x0a000000    ; 00420: s_buffer_load_b512 s[36:51], s[8:11], s5 offset:0x0 nv
    dd 0xbfc70000    ; 00428: s_wait_kmcnt 0x0
    dd 0xbf864000    ; 0042c: s_set_vgpr_msb 0x4000
    dd 0xbfa20082    ; 00430: s_cbranch_scc1 130
    dd 0xbf028004    ; 00434: s_cmp_gt_i32 s4, 0
    dd 0xbee1005f    ; 00438: s_mov_b32 s97, s95
    dd 0x98081f24    ; 0043c: s_cselect_b32 s8, s36, s31
    dd 0xbf028104    ; 00440: s_cmp_gt_i32 s4, 1
    dd 0xbeb80164    ; 00444: s_mov_b64 s[56:57], s[100:101]
    dd 0xbeba0166    ; 00448: s_mov_b64 s[58:59], s[102:103]
    dd 0x98091f25    ; 0044c: s_cselect_b32 s9, s37, s31
    dd 0xbf028204    ; 00450: s_cmp_gt_i32 s4, 2
    dd 0xbeb80060    ; 00454: s_mov_b32 s56, s96
    dd 0x980a1f26    ; 00458: s_cselect_b32 s10, s38, s31
    dd 0xbf028304    ; 0045c: s_cmp_gt_i32 s4, 3
    dd 0xbeb9005c    ; 00460: s_mov_b32 s57, s92
    dd 0x980b1f27    ; 00464: s_cselect_b32 s11, s39, s31
    dd 0xbf028404    ; 00468: s_cmp_gt_i32 s4, 4
    dd 0x98241f28    ; 0046c: s_cselect_b32 s36, s40, s31
    dd 0xbf028504    ; 00470: s_cmp_gt_i32 s4, 5
    dd 0x98251f29    ; 00474: s_cselect_b32 s37, s41, s31
    dd 0xbf028604    ; 00478: s_cmp_gt_i32 s4, 6
    dd 0x98261f2a    ; 0047c: s_cselect_b32 s38, s42, s31
    dd 0xbf028704    ; 00480: s_cmp_gt_i32 s4, 7
    dd 0x98271f2b    ; 00484: s_cselect_b32 s39, s43, s31
    dd 0xbf028804    ; 00488: s_cmp_gt_i32 s4, 8
    dd 0xbfcb000a    ; 0048c: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c100000, 0x24081460    ; 00490: tensor_load_to_lds s[96:99], s[20:27], s[8:11], s[36:39] th:TH_LOAD_NT
    dd 0x7e000000    ; 0049c: v_nop
    dd 0xbfcb000a    ; 004a0: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c100000, 0x24085438    ; 004a4: tensor_load_to_lds s[56:59], s[84:91], s[8:11], s[36:39] th:TH_LOAD_NT
    dd 0x7e000000    ; 004b0: v_nop
    dd 0x98081f2c    ; 004b4: s_cselect_b32 s8, s44, s31
    dd 0xbf028904    ; 004b8: s_cmp_gt_i32 s4, 9
    dd 0x98091f2d    ; 004bc: s_cselect_b32 s9, s45, s31
    dd 0xbf028a04    ; 004c0: s_cmp_gt_i32 s4, 10
    dd 0x980a1f2e    ; 004c4: s_cselect_b32 s10, s46, s31
    dd 0xbf028b04    ; 004c8: s_cmp_gt_i32 s4, 11
    dd 0x980b1f2f    ; 004cc: s_cselect_b32 s11, s47, s31
    dd 0xbf028c04    ; 004d0: s_cmp_gt_i32 s4, 12
    dd 0x981c1f30    ; 004d4: s_cselect_b32 s28, s48, s31
    dd 0xbf028d04    ; 004d8: s_cmp_gt_i32 s4, 13
    dd 0x981d1f31    ; 004dc: s_cselect_b32 s29, s49, s31
    dd 0xbf068f04    ; 004e0: s_cmp_eq_u32 s4, 15
    dd 0x981e1f32    ; 004e4: s_cselect_b32 s30, s50, s31
    dd 0x8161ff5f, 0x00001080    ; 004e8: s_add_co_i32 s97, s95, 0x1080
    dd 0x8139ff5c, 0x00000080    ; 004f0: s_add_co_i32 s57, s92, 0x80
    dd 0xbfcb000a    ; 004f8: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c100000, 0x1c081460    ; 004fc: tensor_load_to_lds s[96:99], s[20:27], s[8:11], s[28:31] th:TH_LOAD_NT
    dd 0x7e000000    ; 00508: v_nop
    dd 0xbfcb000a    ; 0050c: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c100000, 0x1c085438    ; 00510: tensor_load_to_lds s[56:59], s[84:91], s[8:11], s[28:31] th:TH_LOAD_NT
    dd 0x7e000000    ; 0051c: v_nop
    dd 0xbfa00063    ; 00520: s_branch 99
    dd 0xbf860040    ; 00524: s_set_vgpr_msb 64
    dd 0x7ee802ff, 0xff7fffff    ; 00528: v_mov_b32_e32 v116 /*v372*/, 0xff7fffff
    dd 0xbf864000    ; 00530: s_set_vgpr_msb 0x4000
    dd 0xca100080, 0x22220080    ; 00534: v_dual_mov_b32 v34, 0 :: v_dual_mov_b32 v35, 0
    dd 0xca100080, 0x24240080    ; 0053c: v_dual_mov_b32 v36, 0 :: v_dual_mov_b32 v37, 0
    dd 0xca100080, 0x26260080    ; 00544: v_dual_mov_b32 v38, 0 :: v_dual_mov_b32 v39, 0
    dd 0xca100080, 0x28280080    ; 0054c: v_dual_mov_b32 v40, 0 :: v_dual_mov_b32 v41, 0
    dd 0xca100080, 0x2a2a0080    ; 00554: v_dual_mov_b32 v42, 0 :: v_dual_mov_b32 v43, 0
    dd 0xca100080, 0x2c2c0080    ; 0055c: v_dual_mov_b32 v44, 0 :: v_dual_mov_b32 v45, 0
    dd 0xca100080, 0x2e2e0080    ; 00564: v_dual_mov_b32 v46, 0 :: v_dual_mov_b32 v47, 0
    dd 0xca100080, 0x30300080    ; 0056c: v_dual_mov_b32 v48, 0 :: v_dual_mov_b32 v49, 0
    dd 0xca100080, 0x32320080    ; 00574: v_dual_mov_b32 v50, 0 :: v_dual_mov_b32 v51, 0
    dd 0xca100080, 0x34340080    ; 0057c: v_dual_mov_b32 v52, 0 :: v_dual_mov_b32 v53, 0
    dd 0xca100080, 0x36360080    ; 00584: v_dual_mov_b32 v54, 0 :: v_dual_mov_b32 v55, 0
    dd 0xca100080, 0x38380080    ; 0058c: v_dual_mov_b32 v56, 0 :: v_dual_mov_b32 v57, 0
    dd 0xca100080, 0x3a3a0080    ; 00594: v_dual_mov_b32 v58, 0 :: v_dual_mov_b32 v59, 0
    dd 0xca100080, 0x3c3c0080    ; 0059c: v_dual_mov_b32 v60, 0 :: v_dual_mov_b32 v61, 0
    dd 0xca100080, 0x3e3e0080    ; 005a4: v_dual_mov_b32 v62, 0 :: v_dual_mov_b32 v63, 0
    dd 0xca100080, 0x40400080    ; 005ac: v_dual_mov_b32 v64, 0 :: v_dual_mov_b32 v65, 0
    dd 0xca100080, 0x02020080    ; 005b4: v_dual_mov_b32 v2, 0 :: v_dual_mov_b32 v3, 0
    dd 0xca100080, 0x04040080    ; 005bc: v_dual_mov_b32 v4, 0 :: v_dual_mov_b32 v5, 0
    dd 0xbf88ff83    ; 005c4: s_wait_alu depctr_vm_vsrc(0)
    dd 0xca100080, 0x06060080    ; 005c8: v_dual_mov_b32 v6, 0 :: v_dual_mov_b32 v7, 0
    dd 0xca100080, 0x08080080    ; 005d0: v_dual_mov_b32 v8, 0 :: v_dual_mov_b32 v9, 0
    dd 0xca100080, 0x0a0a0080    ; 005d8: v_dual_mov_b32 v10, 0 :: v_dual_mov_b32 v11, 0
    dd 0xca100080, 0x0c0c0080    ; 005e0: v_dual_mov_b32 v12, 0 :: v_dual_mov_b32 v13, 0
    dd 0xca100080, 0x0e0e0080    ; 005e8: v_dual_mov_b32 v14, 0 :: v_dual_mov_b32 v15, 0
    dd 0xca100080, 0x10100080    ; 005f0: v_dual_mov_b32 v16, 0 :: v_dual_mov_b32 v17, 0
    dd 0xca100080, 0x12120080    ; 005f8: v_dual_mov_b32 v18, 0 :: v_dual_mov_b32 v19, 0
    dd 0xca100080, 0x14140080    ; 00600: v_dual_mov_b32 v20, 0 :: v_dual_mov_b32 v21, 0
    dd 0xca100080, 0x16160080    ; 00608: v_dual_mov_b32 v22, 0 :: v_dual_mov_b32 v23, 0
    dd 0xca100080, 0x18180080    ; 00610: v_dual_mov_b32 v24, 0 :: v_dual_mov_b32 v25, 0
    dd 0xca100080, 0x1a1a0080    ; 00618: v_dual_mov_b32 v26, 0 :: v_dual_mov_b32 v27, 0
    dd 0xca100080, 0x1c1c0080    ; 00620: v_dual_mov_b32 v28, 0 :: v_dual_mov_b32 v29, 0
    dd 0xca100080, 0x1e1e0080    ; 00628: v_dual_mov_b32 v30, 0 :: v_dual_mov_b32 v31, 0
    dd 0xca100080, 0x20200080    ; 00630: v_dual_mov_b32 v32, 0 :: v_dual_mov_b32 v33, 0
    dd 0xbfa00461    ; 00638: s_branch 1121
    dd 0xbee1005f    ; 0063c: s_mov_b32 s97, s95
    dd 0xbe840164    ; 00640: s_mov_b64 s[4:5], s[100:101]
    dd 0xbe860166    ; 00644: s_mov_b64 s[6:7], s[102:103]
    dd 0xbfcb000a    ; 00648: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c100000, 0x28241460    ; 0064c: tensor_load_to_lds s[96:99], s[20:27], s[36:39], s[40:43] th:TH_LOAD_NT
    dd 0x7e000000    ; 00658: v_nop
    dd 0x8161ff5f, 0x00001080    ; 0065c: s_add_co_i32 s97, s95, 0x1080
    dd 0xbe840060    ; 00664: s_mov_b32 s4, s96
    dd 0xbe85005c    ; 00668: s_mov_b32 s5, s92
    dd 0xbfcb000a    ; 0066c: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c100000, 0x28245404    ; 00670: tensor_load_to_lds s[4:7], s[84:91], s[36:39], s[40:43] th:TH_LOAD_NT
    dd 0x7e000000    ; 0067c: v_nop
    dd 0xbfcb000a    ; 00680: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c100000, 0x302c1460    ; 00684: tensor_load_to_lds s[96:99], s[20:27], s[44:47], s[48:51] th:TH_LOAD_NT
    dd 0x7e000000    ; 00690: v_nop
    dd 0x8105ff5c, 0x00000080    ; 00694: s_add_co_i32 s5, s92, 0x80
    dd 0xbfcb000a    ; 0069c: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c100000, 0x302c5404    ; 006a0: tensor_load_to_lds s[4:7], s[84:91], s[44:47], s[48:51] th:TH_LOAD_NT
    dd 0x7e000000    ; 006ac: v_nop
    dd 0xf4100e1f, 0xf8000098    ; 006b0: s_load_b32 s56, s[62:63], 0x98 nv
    dd 0x84378821    ; 006b8: s_lshl_b32 s55, s33, 8
    dd 0xbe850090    ; 006bc: s_mov_b32 s5, 16
    dd 0x818437ff, 0x00000100    ; 006c0: s_sub_co_i32 s4, 0x100, s55
    dd 0xbf02ff34, 0x0000007f    ; 006c8: s_cmp_gt_i32 s52, 0x7f
    dd 0x1695fcff, 0x00000210    ; 006d0: v_mul_u32_u24_e32 v74, 0x210, v254
    dd 0x980180c1    ; 006d8: s_cselect_b32 s1, -1, 0
    dd 0x36960090    ; 006dc: v_and_b32_e32 v75, 16, v0
    dd 0x8b067e01    ; 006e0: s_and_b32 s6, s1, exec_lo
    dd 0x980b8080    ; 006e4: s_cselect_b32 s11, 0, 0
    dd 0x980a5d00    ; 006e8: s_cselect_b32 s10, s0, s93
    dd 0x98092311    ; 006ec: s_cselect_b32 s9, s17, s35
    dd 0x98082210    ; 006f0: s_cselect_b32 s8, s16, s34
    dd 0x980404ff, 0x00000100    ; 006f4: s_cselect_b32 s4, 0x100, s4
    dd 0x8106c16b    ; 006fc: s_add_co_i32 s6, vcc_hi, -1
    dd 0x8c040402    ; 00700: s_or_b32 s4, s2, s4
    dd 0xbf88ff83    ; 00704: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd6550002, 0x03fe974a, 0x00023300    ; 00708: v_add3_u32 v2, v74, v75, 0x23300
    dd 0xbf08bf06    ; 00714: s_cmp_gt_u32 s6, 63
    dd 0xf4128904, 0x08000000    ; 00718: s_buffer_load_b512 s[36:51], s[8:11], s4 offset:0x0 nv
    dd 0xbfcb0004    ; 00720: s_wait_tensorcnt 0x4
    dd 0xbe804ec1    ; 00724: s_barrier_signal -1
    dd 0xbf94ffff    ; 00728: s_barrier_wait 0xffff
    dd 0xbf880f9f    ; 0072c: s_wait_alu depctr_va_vdst(0)
    dd 0xbf860040    ; 00730: s_set_vgpr_msb 64
    dd 0xdbfc0000, 0x62000002    ; 00734: ds_load_b128 v[98:101] /*v[354:357]*/, v2
    dd 0xdbfc0020, 0x66000002    ; 0073c: ds_load_b128 v[102:105] /*v[358:361]*/, v2 offset:32
    dd 0xdbfc0040, 0x6a000002    ; 00744: ds_load_b128 v[106:109] /*v[362:365]*/, v2 offset:64
    dd 0xdbfc0060, 0x6e000002    ; 0074c: ds_load_b128 v[110:113] /*v[366:369]*/, v2 offset:96
    dd 0xbf864000    ; 00754: s_set_vgpr_msb 0x4000
    dd 0xdbfc0080, 0x52000002    ; 00758: ds_load_b128 v[82:85], v2 offset:128
    dd 0xdbfc00a0, 0x56000002    ; 00760: ds_load_b128 v[86:89], v2 offset:160
    dd 0xdbfc00c0, 0x5a000002    ; 00768: ds_load_b128 v[90:93], v2 offset:192
    dd 0xdbfc00e0, 0x5e000002    ; 00770: ds_load_b128 v[94:97], v2 offset:224
    dd 0xdbfc0100, 0x62000002    ; 00778: ds_load_b128 v[98:101], v2 offset:256
    dd 0xdbfc0120, 0x66000002    ; 00780: ds_load_b128 v[102:105], v2 offset:288
    dd 0xdbfc0140, 0x6a000002    ; 00788: ds_load_b128 v[106:109], v2 offset:320
    dd 0xdbfc0160, 0x6e000002    ; 00790: ds_load_b128 v[110:113], v2 offset:352
    dd 0xdbfc0180, 0x72000002    ; 00798: ds_load_b128 v[114:117], v2 offset:384
    dd 0xdbfc01a0, 0x76000002    ; 007a0: ds_load_b128 v[118:121], v2 offset:416
    dd 0xdbfc01c0, 0x7a000002    ; 007a8: ds_load_b128 v[122:125], v2 offset:448
    dd 0xdbfc01e0, 0x7e000002    ; 007b0: ds_load_b128 v[126:129], v2 offset:480
    dd 0xbfc70000    ; 007b8: s_wait_kmcnt 0x0
    dd 0xbfa20033    ; 007bc: s_cbranch_scc1 51
    dd 0xbe890080    ; 007c0: s_mov_b32 s9, 0
    dd 0x8b06ff0d, 0x01ffffff    ; 007c4: s_and_b32 s6, s13, 0x1ffffff
    dd 0xbe8400ff, 0xc0000001    ; 007cc: s_mov_b32 s4, 0xc0000001
    dd 0xb0080200    ; 007d4: s_movk_i32 s8, 0x200
    dd 0xf410451f, 0xf8000088    ; 007d8: s_load_b128 s[20:23], s[62:63], 0x88 nv
    dd 0xbfc70000    ; 007e0: s_wait_kmcnt 0x0
    dd 0xbeba0116    ; 007e4: s_mov_b64 s[58:59], s[22:23]
    dd 0xbf870009    ; 007e8: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x860a9f3a    ; 007ec: s_ashr_i32 s10, s58, 31
    dd 0x8b0bff0f, 0x01ffffff    ; 007f0: s_and_b32 s11, s15, 0x1ffffff
    dd 0x86149f3b    ; 007f8: s_ashr_i32 s20, s59, 31
    dd 0x8c07ff06, 0x80000000    ; 007fc: s_or_b32 s7, s6, 0x80000000
    dd 0x8b1aff0a, 0x0000ffff    ; 00804: s_and_b32 s26, s10, 0xffff
    dd 0xbe86000c    ; 0080c: s_mov_b32 s6, s12
    dd 0xbe8b129f    ; 00810: s_bitset1_b32 s11, 31
    dd 0xbe8a000e    ; 00814: s_mov_b32 s10, s14
    dd 0x8b5aff14, 0x0000ffff    ; 00818: s_and_b32 s90, s20, 0xffff
    dd 0xf410451f, 0xf8000064    ; 00820: s_load_b128 s[20:23], s[62:63], 0x64 nv
    dd 0xbfc70000    ; 00828: s_wait_kmcnt 0x0
    dd 0xbe9f0016    ; 0082c: s_mov_b32 s31, s22
    dd 0xbee6000e    ; 00830: s_mov_b32 s102, s14
    dd 0xbed9003b    ; 00834: s_mov_b32 s89, s59
    dd 0xbee2000c    ; 00838: s_mov_b32 s98, s12
    dd 0xbe99003a    ; 0083c: s_mov_b32 s25, s58
    dd 0x80940916    ; 00840: s_sub_co_u32 s20, s22, s9
    dd 0x80950908    ; 00844: s_sub_co_u32 s21, s8, s9
    dd 0xbe880004    ; 00848: s_mov_b32 s8, s4
    dd 0x80850905    ; 0084c: s_sub_co_u32 s5, s5, s9
    dd 0x8a1d8014    ; 00850: s_max_i32 s29, s20, 0
    dd 0x8509901d    ; 00854: s_lshr_b32 s9, s29, 16
    dd 0x8a1c8015    ; 00858: s_max_i32 s28, s21, 0
    dd 0x8415901c    ; 0085c: s_lshl_b32 s21, s28, 16
    dd 0x8596901c    ; 00860: s_lshr_b64 s[22:23], s[28:29], 16
    dd 0x8c17ff09, 0x02000000    ; 00864: s_or_b32 s23, s9, 0x2000000
    dd 0x8a1c8005    ; 0086c: s_max_i32 s28, s5, 0
    dd 0x8455901c    ; 00870: s_lshl_b32 s85, s28, 16
    dd 0x85d6901c    ; 00874: s_lshr_b64 s[86:87], s[28:29], 16
    dd 0xbee7000b    ; 00878: s_mov_b32 s103, s11
    dd 0x8c57ff09, 0x00100000    ; 0087c: s_or_b32 s87, s9, 0x100000
    dd 0xbee30007    ; 00884: s_mov_b32 s99, s7
    dd 0xbfa00004    ; 00888: s_branch 4
    dd 0xbe880164    ; 0088c: s_mov_b64 s[8:9], s[100:101]
    dd 0xbe8a0166    ; 00890: s_mov_b64 s[10:11], s[102:103]
    dd 0xbe840160    ; 00894: s_mov_b64 s[4:5], s[96:97]
    dd 0xbe860162    ; 00898: s_mov_b64 s[6:7], s[98:99]
    dd 0xbe9400ff, 0x07900000    ; 0089c: s_mov_b32 s20, 0x7900000
    dd 0x8b057e01    ; 008a4: s_and_b32 s5, s1, exec_lo
    dd 0x9805686b    ; 008a8: s_cselect_b32 s5, vcc_hi, s104
    dd 0x84098621    ; 008ac: s_lshl_b32 s9, s33, 6
    dd 0xbed80018    ; 008b0: s_mov_b32 s88, s24
    dd 0x8189c009    ; 008b4: s_sub_co_i32 s9, s9, 64
    dd 0x8b017e01    ; 008b8: s_and_b32 s1, s1, exec_lo
    dd 0x980109ff, 0xffffffc0    ; 008bc: s_cselect_b32 s1, 0xffffffc0, s9
    dd 0x81855e05    ; 008c4: s_sub_co_i32 s5, s5, s94
    dd 0xbed4001b    ; 008c8: s_mov_b32 s84, s27
    dd 0x81010105    ; 008cc: s_add_co_i32 s1, s5, s1
    dd 0xbedb001b    ; 008d0: s_mov_b32 s91, s27
    dd 0xbf028f01    ; 008d4: s_cmp_gt_i32 s1, 15
    dd 0xbf860040    ; 008d8: s_set_vgpr_msb 64
    dd 0xd7610000, 0x0201123c    ; 008dc: v_writelane_b32 v0 /*v256*/, s60, 9
    dd 0xd7610000, 0x0201143d    ; 008e4: v_writelane_b32 v0 /*v256*/, s61, 10
    dd 0xd7610000, 0x0201163e    ; 008ec: v_writelane_b32 v0 /*v256*/, s62, 11
    dd 0xd7610000, 0x0201183f    ; 008f4: v_writelane_b32 v0 /*v256*/, s63, 12
    dd 0xd7610000, 0x02011a40    ; 008fc: v_writelane_b32 v0 /*v256*/, s64, 13
    dd 0xd7610000, 0x02011c41    ; 00904: v_writelane_b32 v0 /*v256*/, s65, 14
    dd 0xbee10042    ; 0090c: s_mov_b32 s97, s66
    dd 0xbf864000    ; 00910: s_set_vgpr_msb 0x4000
    dd 0xbfa2003a    ; 00914: s_cbranch_scc1 58
    dd 0xbf028001    ; 00918: s_cmp_gt_i32 s1, 0
    dd 0x98241f24    ; 0091c: s_cselect_b32 s36, s36, s31
    dd 0xbf028101    ; 00920: s_cmp_gt_i32 s1, 1
    dd 0x98251f25    ; 00924: s_cselect_b32 s37, s37, s31
    dd 0xbf028201    ; 00928: s_cmp_gt_i32 s1, 2
    dd 0x98261f26    ; 0092c: s_cselect_b32 s38, s38, s31
    dd 0xbf028301    ; 00930: s_cmp_gt_i32 s1, 3
    dd 0x98271f27    ; 00934: s_cselect_b32 s39, s39, s31
    dd 0xbf028401    ; 00938: s_cmp_gt_i32 s1, 4
    dd 0x98281f28    ; 0093c: s_cselect_b32 s40, s40, s31
    dd 0xbf028501    ; 00940: s_cmp_gt_i32 s1, 5
    dd 0x98291f29    ; 00944: s_cselect_b32 s41, s41, s31
    dd 0xbf028601    ; 00948: s_cmp_gt_i32 s1, 6
    dd 0x982a1f2a    ; 0094c: s_cselect_b32 s42, s42, s31
    dd 0xbf028701    ; 00950: s_cmp_gt_i32 s1, 7
    dd 0x982b1f2b    ; 00954: s_cselect_b32 s43, s43, s31
    dd 0x8105ff5f, 0x00008800    ; 00958: s_add_co_i32 s5, s95, 0x8800
    dd 0x8109ff5c, 0x00008800    ; 00960: s_add_co_i32 s9, s92, 0x8800
    dd 0xd0710001, 0x7c100000, 0x28241404    ; 00968: tensor_load_to_lds s[4:7], s[20:27], s[36:39], s[40:43] th:TH_LOAD_NT
    dd 0x7e000000    ; 00974: v_nop
    dd 0xbfcb000a    ; 00978: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c100000, 0x28245408    ; 0097c: tensor_load_to_lds s[8:11], s[84:91], s[36:39], s[40:43] th:TH_LOAD_NT
    dd 0x7e000000    ; 00988: v_nop
    dd 0xbf028801    ; 0098c: s_cmp_gt_i32 s1, 8
    dd 0x98241f2c    ; 00990: s_cselect_b32 s36, s44, s31
    dd 0xbf028901    ; 00994: s_cmp_gt_i32 s1, 9
    dd 0x98251f2d    ; 00998: s_cselect_b32 s37, s45, s31
    dd 0xbf028a01    ; 0099c: s_cmp_gt_i32 s1, 10
    dd 0x98261f2e    ; 009a0: s_cselect_b32 s38, s46, s31
    dd 0xbf028b01    ; 009a4: s_cmp_gt_i32 s1, 11
    dd 0x98271f2f    ; 009a8: s_cselect_b32 s39, s47, s31
    dd 0xbf028c01    ; 009ac: s_cmp_gt_i32 s1, 12
    dd 0x981c1f30    ; 009b0: s_cselect_b32 s28, s48, s31
    dd 0xbf028d01    ; 009b4: s_cmp_gt_i32 s1, 13
    dd 0x981d1f31    ; 009b8: s_cselect_b32 s29, s49, s31
    dd 0xbf068f01    ; 009bc: s_cmp_eq_u32 s1, 15
    dd 0x981e1f32    ; 009c0: s_cselect_b32 s30, s50, s31
    dd 0x8105ff5f, 0x00009880    ; 009c4: s_add_co_i32 s5, s95, 0x9880
    dd 0x8109ff5c, 0x00008880    ; 009cc: s_add_co_i32 s9, s92, 0x8880
    dd 0xbfcb000a    ; 009d4: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c100000, 0x1c241404    ; 009d8: tensor_load_to_lds s[4:7], s[20:27], s[36:39], s[28:31] th:TH_LOAD_NT
    dd 0x7e000000    ; 009e4: v_nop
    dd 0xbfcb000a    ; 009e8: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c100000, 0x1c245408    ; 009ec: tensor_load_to_lds s[8:11], s[84:91], s[36:39], s[28:31] th:TH_LOAD_NT
    dd 0x7e000000    ; 009f8: v_nop
    dd 0xbfa0001b    ; 009fc: s_branch 27
    dd 0x8105ff5f, 0x00008800    ; 00a00: s_add_co_i32 s5, s95, 0x8800
    dd 0x8109ff5c, 0x00008800    ; 00a08: s_add_co_i32 s9, s92, 0x8800
    dd 0xd0710001, 0x7c100000, 0x28241404    ; 00a10: tensor_load_to_lds s[4:7], s[20:27], s[36:39], s[40:43] th:TH_LOAD_NT
    dd 0x7e000000    ; 00a1c: v_nop
    dd 0xbfcb000a    ; 00a20: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c100000, 0x28245408    ; 00a24: tensor_load_to_lds s[8:11], s[84:91], s[36:39], s[40:43] th:TH_LOAD_NT
    dd 0x7e000000    ; 00a30: v_nop
    dd 0x8105ff5f, 0x00009880    ; 00a34: s_add_co_i32 s5, s95, 0x9880
    dd 0x8109ff5c, 0x00008880    ; 00a3c: s_add_co_i32 s9, s92, 0x8880
    dd 0xbfcb000a    ; 00a44: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c100000, 0x302c1404    ; 00a48: tensor_load_to_lds s[4:7], s[20:27], s[44:47], s[48:51] th:TH_LOAD_NT
    dd 0x7e000000    ; 00a54: v_nop
    dd 0xbfcb000a    ; 00a58: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c100000, 0x302c5408    ; 00a5c: tensor_load_to_lds s[8:11], s[84:91], s[44:47], s[48:51] th:TH_LOAD_NT
    dd 0x7e000000    ; 00a68: v_nop
    dd 0xbf88ff83    ; 00a6c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x3805fc5e    ; 00a70: v_or_b32_e32 v2, s94, v254
    dd 0xbf8700a1    ; 00a74: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x168604ff, 0x00000110    ; 00a78: v_mul_u32_u24_e32 v67, 0x110, v2
    dd 0x30060081    ; 00a80: v_lshlrev_b32_e32 v3, 1, v0
    dd 0x369006a0    ; 00a84: v_and_b32_e32 v72, 32, v3
    dd 0x9601ff03, 0x00004400    ; 00a88: s_mul_i32 s1, s3, 0x4400
    dd 0xcf451084, 0x00010082, 0x0300004c    ; 00a90: v_dual_lshlrev_b32 v76, 4, v1 :: v_dual_lshlrev_b32 v3, 2, v0
    dd 0xbf870001    ; 00a9c: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd6570003, 0x000d7903    ; 00aa0: v_and_or_b32 v3, v3, 60, s3
    dd 0xbe8400ff, 0x000000f0    ; 00aa8: s_mov_b32 s4, 0xf0
    dd 0xbf870481    ; 00ab0: s_delay_alu instid0(VALU_DEP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf452082, 0x00030004, 0x4d404c4e    ; 00ab4: v_dual_lshlrev_b32 v78, 2, v3 :: v_dual_bitop2_b32 v77, s4, v76 bitop3:0x40
    dd 0xcf455084, 0x00020084, 0x4900014f    ; 00ac0: v_dual_lshlrev_b32 v79, 4, v2 :: v_dual_lshrrev_b32 v73, 4, v1
    dd 0x378c0087    ; 00acc: v_and_b32_e32 v198, 7, v0
    dd 0xbfc70000    ; 00ad0: s_wait_kmcnt 0x0
    dd 0xa209ff38, 0x3fb8aa3b    ; 00ad4: s_mul_f32 s9, s56, 0x3fb8aa3b
    dd 0xb00a0200    ; 00adc: s_movk_i32 s10, 0x200
    dd 0x818837ff, 0x00000200    ; 00ae0: s_sub_co_i32 s8, 0x200, s55
    dd 0xbf02ff34, 0x000000bf    ; 00ae8: s_cmp_gt_i32 s52, 0xbf
    dd 0x98078080    ; 00af0: s_cselect_b32 s7, 0, 0
    dd 0x98065d00    ; 00af4: s_cselect_b32 s6, s0, s93
    dd 0x98052311    ; 00af8: s_cselect_b32 s5, s17, s35
    dd 0x98042210    ; 00afc: s_cselect_b32 s4, s16, s34
    dd 0x980808ff, 0x00000200    ; 00b00: s_cselect_b32 s8, 0x200, s8
    dd 0xbf870009    ; 00b08: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x81080802    ; 00b0c: s_add_co_i32 s8, s2, s8
    dd 0xf4129102, 0x10000000    ; 00b10: s_buffer_load_b512 s[68:83], s[4:7], s8 offset:0x0 nv
    dd 0xbf860040    ; 00b18: s_set_vgpr_msb 64
    dd 0xbfcb0004    ; 00b1c: s_wait_tensorcnt 0x4
    dd 0x7e020280    ; 00b20: v_mov_b32_e32 v1 /*v257*/, 0
    dd 0xbf864000    ; 00b24: s_set_vgpr_msb 0x4000
    dd 0xd655000e, 0x052e945f    ; 00b28: v_add3_u32 v14, s95, v74, v75
    dd 0xbf880f9f    ; 00b30: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc0000, 0x3200000e    ; 00b34: ds_load_b128 v[50:53], v14
    dd 0xdbfc0020, 0x3600000e    ; 00b3c: ds_load_b128 v[54:57], v14 offset:32
    dd 0xdbfc0040, 0x3a00000e    ; 00b44: ds_load_b128 v[58:61], v14 offset:64
    dd 0xdbfc0060, 0x3e00000e    ; 00b4c: ds_load_b128 v[62:65], v14 offset:96
    dd 0xdbfc0080, 0x2200000e    ; 00b54: ds_load_b128 v[34:37], v14 offset:128
    dd 0xdbfc00a0, 0x2600000e    ; 00b5c: ds_load_b128 v[38:41], v14 offset:160
    dd 0xdbfc00c0, 0x2a00000e    ; 00b64: ds_load_b128 v[42:45], v14 offset:192
    dd 0xdbfc00e0, 0x2e00000e    ; 00b6c: ds_load_b128 v[46:49], v14 offset:224
    dd 0xdbfc0100, 0x1200000e    ; 00b74: ds_load_b128 v[18:21], v14 offset:256
    dd 0xdbfc0120, 0x1600000e    ; 00b7c: ds_load_b128 v[22:25], v14 offset:288
    dd 0xdbfc0140, 0x1a00000e    ; 00b84: ds_load_b128 v[26:29], v14 offset:320
    dd 0xdbfc0160, 0x1e00000e    ; 00b8c: ds_load_b128 v[30:33], v14 offset:352
    dd 0xdbfc0180, 0x0200000e    ; 00b94: ds_load_b128 v[2:5], v14 offset:384
    dd 0xdbfc01a0, 0x0600000e    ; 00b9c: ds_load_b128 v[6:9], v14 offset:416
    dd 0xdbfc01c0, 0x0a00000e    ; 00ba4: ds_load_b128 v[10:13], v14 offset:448
    dd 0xbf88ff83    ; 00bac: s_wait_alu depctr_vm_vsrc(0)
    dd 0xdbfc01e0, 0x0e00000e    ; 00bb0: ds_load_b128 v[14:17], v14 offset:480
    dd 0xdbfc8400, 0x4400004f    ; 00bb8: ds_load_b128 v[68:71], v79 offset:33792
    dd 0xbf860004    ; 00bc0: s_set_vgpr_msb 4
    dd 0xbfc80000    ; 00bc4: s_wait_loadcnt_dscnt 0x0
    dd 0xcc350000, 0x0203f544, 0xcc330082, 0x0202c532    ; 00bc8: v_wmma_scale_f32_16x16x128_f8f6f4 v[130:137], v[50:65], v[98:113] /*v[354:369]*/, 0, v68, v250
    dd 0xbf860400    ; 00bd8: s_set_vgpr_msb 0x400
    dd 0xbf8700c5    ; 00bdc: s_delay_alu instid0(TRANS32_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_1)
    dd 0xcc350000, 0x0203f745, 0xcc330082, 0x060aa522    ; 00be0: v_wmma_scale_f32_16x16x128_f8f6f4 v[130:137], v[34:49], v[82:97], v[130:137], v69, v251
    dd 0xcc350000, 0x0203f946, 0xcc330082, 0x060ac512    ; 00bf0: v_wmma_scale_f32_16x16x128_f8f6f4 v[130:137], v[18:33], v[98:113], v[130:137], v70, v252
    dd 0xcc350000, 0x0203fb47, 0xcc330082, 0x060ae502    ; 00c00: v_wmma_scale_f32_16x16x128_f8f6f4 v[130:137], v[2:17], v[114:129], v[130:137], v71, v253
    dd 0x32840081    ; 00c10: v_lshrrev_b32_e32 v66, 1, v0
    dd 0x36848488    ; 00c14: v_and_b32_e32 v66, 8, v66
    dd 0xbf870091    ; 00c18: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x38a0845e    ; 00c1c: v_or_b32_e32 v80, s94, v66
    dd 0x4ca0a035    ; 00c20: v_sub_nc_u32_e32 v80, s53, v80
    dd 0xbf870091    ; 00c24: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6550050, 0x05418236    ; 00c28: v_add3_u32 v80, s54, -1, v80
    dd 0x7c82a0c1    ; 00c30: v_cmp_lt_i32_e32 vcc_lo, -1, v80
    dd 0xbf870005    ; 00c34: s_delay_alu instid0(TRANS32_DEP_1)
    dd 0x02a304ff, 0xff800000    ; 00c38: v_cndmask_b32_e32 v81, 0xff800000, v130, vcc_lo
    dd 0xbea40080    ; 00c40: s_mov_b32 s36, 0
    dd 0x7c82a080    ; 00c44: v_cmp_lt_i32_e32 vcc_lo, 0, v80
    dd 0x030506ff, 0xff800000    ; 00c48: v_cndmask_b32_e32 v130, 0xff800000, v131, vcc_lo
    dd 0x7c82a081    ; 00c50: v_cmp_lt_i32_e32 vcc_lo, 1, v80
    dd 0x030708ff, 0xff800000    ; 00c54: v_cndmask_b32_e32 v131, 0xff800000, v132, vcc_lo
    dd 0x7c82a082    ; 00c5c: v_cmp_lt_i32_e32 vcc_lo, 2, v80
    dd 0x03090aff, 0xff800000    ; 00c60: v_cndmask_b32_e32 v132, 0xff800000, v133, vcc_lo
    dd 0xbe8b0083    ; 00c68: s_mov_b32 s11, 3
    dd 0x7c82a083    ; 00c6c: v_cmp_lt_i32_e32 vcc_lo, 3, v80
    dd 0x030b0cff, 0xff800000    ; 00c70: v_cndmask_b32_e32 v133, 0xff800000, v134, vcc_lo
    dd 0x7c82a084    ; 00c78: v_cmp_lt_i32_e32 vcc_lo, 4, v80
    dd 0x030d0eff, 0xff800000    ; 00c7c: v_cndmask_b32_e32 v134, 0xff800000, v135, vcc_lo
    dd 0x7c82a085    ; 00c84: v_cmp_lt_i32_e32 vcc_lo, 5, v80
    dd 0x030f10ff, 0xff800000    ; 00c88: v_cndmask_b32_e32 v135, 0xff800000, v136, vcc_lo
    dd 0x7c82a086    ; 00c90: v_cmp_lt_i32_e32 vcc_lo, 6, v80
    dd 0x02a112ff, 0xff800000    ; 00c94: v_cndmask_b32_e32 v80, 0xff800000, v137, vcc_lo
    dd 0xd62a0088, 0x060f0551    ; 00c9c: v_max3_num_f32 v136, v81, v130, v131
    dd 0xbf8700a1    ; 00ca4: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x2d110988    ; 00ca8: v_max_num_f32_e32 v136, v136, v132
    dd 0xd62a0089, 0x061f0d85    ; 00cac: v_max3_num_f32 v137, v133, v134, v135
    dd 0x2d12a189    ; 00cb4: v_max_num_f32_e32 v137, v137, v80
    dd 0xbf8700a1    ; 00cb8: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd62a0088, 0x03ff1388, 0xff7fffff    ; 00cbc: v_max3_num_f32 v136, v136, v137, 0xff7fffff
    dd 0xbed40090    ; 00cc8: s_mov_b32 s84, 16
    dd 0xd6730089, 0x02812188    ; 00ccc: v_permlane_xor_b32 v137, v136, 16, 32
    dd 0xbf870091    ; 00cd4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2d111388    ; 00cd8: v_max_num_f32_e32 v136, v136, v137
    dd 0xc8c31009, 0x89891009, 0x7f7fffff    ; 00cdc: v_dual_mul_f32 v137, s9, v136 :: v_dual_fmaak_f32 v136, s9, v136, 0x7f7fffff
    dd 0xbf870111    ; 00ce8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x7c2d10ff, 0x41000000    ; 00cec: v_cmp_ge_f32_e32 vcc_lo, 0x41000000, v136
    dd 0x2d1112ff, 0xff7fffff    ; 00cf4: v_max_num_f32_e32 v136, 0xff7fffff, v137
    dd 0xbf077e6a    ; 00cfc: s_cmp_lg_u32 vcc_lo, exec_lo
    dd 0x986a80c1    ; 00d00: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf860040    ; 00d04: s_set_vgpr_msb 64
    dd 0xbf870001    ; 00d08: s_delay_alu instid0(VALU_DEP_1)
    dd 0x02ef10ff, 0xff7fffff    ; 00d0c: v_cndmask_b32_e32 v119 /*v375*/, 0xff7fffff, v136, vcc_lo
    dd 0xbf864010    ; 00d14: s_set_vgpr_msb 0x4010
    dd 0xbf870091    ; 00d18: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6130051, 0x85dc1351    ; 00d1c: v_fma_f32 v81, v81, s9, -v119 /*v375*/
    dd 0x7f8e4b51    ; 00d24: v_exp_f32_e32 v199, v81
    dd 0xd6130082, 0x85dc1382    ; 00d28: v_fma_f32 v130, v130, s9, -v119 /*v375*/
    dd 0xbf8700a1    ; 00d30: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x7f904b82    ; 00d34: v_exp_f32_e32 v200, v130
    dd 0xd6130051, 0x85dc1383    ; 00d38: v_fma_f32 v81, v131, s9, -v119 /*v375*/
    dd 0x7f924b51    ; 00d40: v_exp_f32_e32 v201, v81
    dd 0xd6130082, 0x85dc1384    ; 00d44: v_fma_f32 v130, v132, s9, -v119 /*v375*/
    dd 0xbf8700a1    ; 00d4c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x7f944b82    ; 00d50: v_exp_f32_e32 v202, v130
    dd 0xd6130051, 0x85dc1385    ; 00d54: v_fma_f32 v81, v133, s9, -v119 /*v375*/
    dd 0x7f964b51    ; 00d5c: v_exp_f32_e32 v203, v81
    dd 0xd6130082, 0x85dc1386    ; 00d60: v_fma_f32 v130, v134, s9, -v119 /*v375*/
    dd 0xbf8700a1    ; 00d68: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x7f984b82    ; 00d6c: v_exp_f32_e32 v204, v130
    dd 0xd6130051, 0x85dc1387    ; 00d70: v_fma_f32 v81, v135, s9, -v119 /*v375*/
    dd 0x7f9a4b51    ; 00d78: v_exp_f32_e32 v205, v81
    dd 0xd6130050, 0x85dc1350    ; 00d7c: v_fma_f32 v80, v80, s9, -v119 /*v375*/
    dd 0xbf8700b1    ; 00d84: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_1)
    dd 0x7f9c4b50    ; 00d88: v_exp_f32_e32 v206, v80
    dd 0x7e000000    ; 00d8c: v_nop
    dd 0xc90991c7, 0x515195c9    ; 00d90: v_dual_add_f32 v81, v199, v200 :: v_dual_add_f32 v80, v201, v202
    dd 0x06a0a151    ; 00d98: v_add_f32_e32 v80, v81, v80
    dd 0xbf870095    ; 00d9c: s_delay_alu instid0(TRANS32_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xc90999cb, 0x51839dcd    ; 00da0: v_dual_add_f32 v81, v203, v204 :: v_dual_add_f32 v130, v205, v206
    dd 0x06a30551    ; 00da8: v_add_f32_e32 v81, v81, v130
    dd 0xbf870091    ; 00dac: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06a0a350    ; 00db0: v_add_f32_e32 v80, v80, v81
    dd 0xd6730051, 0x02812150    ; 00db4: v_permlane_xor_b32 v81, v80, 16, 32
    dd 0xbf861040    ; 00dbc: s_set_vgpr_msb 0x1040
    dd 0xbf870001    ; 00dc0: s_delay_alu instid0(VALU_DEP_1)
    dd 0x06e4a350    ; 00dc4: v_add_f32_e32 v114 /*v370*/, v80, v81
    dd 0xbf864000    ; 00dc8: s_set_vgpr_msb 0x4000
    dd 0xd6a90082, 0x02028932    ; 00dcc: v_cvt_scale_pk8_bf16_fp8 v[130:133], v[50:51], v68
    dd 0xd6a90086, 0x02028934    ; 00dd4: v_cvt_scale_pk8_bf16_fp8 v[134:137], v[52:53], v68
    dd 0xd6a92032, 0x02028936    ; 00ddc: v_cvt_scale_pk8_bf16_fp8 v[50:53], v[54:55], v68 scale_sel:4
    dd 0xd6a9208a, 0x02028938    ; 00de4: v_cvt_scale_pk8_bf16_fp8 v[138:141], v[56:57], v68 scale_sel:4
    dd 0xd6a91036, 0x0202893a    ; 00dec: v_cvt_scale_pk8_bf16_fp8 v[54:57], v[58:59], v68 scale_sel:2
    dd 0xd6a9108e, 0x0202893c    ; 00df4: v_cvt_scale_pk8_bf16_fp8 v[142:145], v[60:61], v68 scale_sel:2
    dd 0xd6a9303a, 0x0202893e    ; 00dfc: v_cvt_scale_pk8_bf16_fp8 v[58:61], v[62:63], v68 scale_sel:6
    dd 0xd6a93092, 0x02028940    ; 00e04: v_cvt_scale_pk8_bf16_fp8 v[146:149], v[64:65], v68 scale_sel:6
    dd 0xd6a9003e, 0x02028b22    ; 00e0c: v_cvt_scale_pk8_bf16_fp8 v[62:65], v[34:35], v69
    dd 0xd6a90096, 0x02028b24    ; 00e14: v_cvt_scale_pk8_bf16_fp8 v[150:153], v[36:37], v69
    dd 0xd6a92022, 0x02028b26    ; 00e1c: v_cvt_scale_pk8_bf16_fp8 v[34:37], v[38:39], v69 scale_sel:4
    dd 0xd6a9209a, 0x02028b28    ; 00e24: v_cvt_scale_pk8_bf16_fp8 v[154:157], v[40:41], v69 scale_sel:4
    dd 0xd6a91026, 0x02028b2a    ; 00e2c: v_cvt_scale_pk8_bf16_fp8 v[38:41], v[42:43], v69 scale_sel:2
    dd 0xd6a9109e, 0x02028b2c    ; 00e34: v_cvt_scale_pk8_bf16_fp8 v[158:161], v[44:45], v69 scale_sel:2
    dd 0xd6a9302a, 0x02028b2e    ; 00e3c: v_cvt_scale_pk8_bf16_fp8 v[42:45], v[46:47], v69 scale_sel:6
    dd 0xd6a930a2, 0x02028b30    ; 00e44: v_cvt_scale_pk8_bf16_fp8 v[162:165], v[48:49], v69 scale_sel:6
    dd 0xd6a9002e, 0x02028d12    ; 00e4c: v_cvt_scale_pk8_bf16_fp8 v[46:49], v[18:19], v70
    dd 0xd6a900a6, 0x02028d14    ; 00e54: v_cvt_scale_pk8_bf16_fp8 v[166:169], v[20:21], v70
    dd 0xd6a92012, 0x02028d16    ; 00e5c: v_cvt_scale_pk8_bf16_fp8 v[18:21], v[22:23], v70 scale_sel:4
    dd 0xd6a920aa, 0x02028d18    ; 00e64: v_cvt_scale_pk8_bf16_fp8 v[170:173], v[24:25], v70 scale_sel:4
    dd 0xd6a91016, 0x02028d1a    ; 00e6c: v_cvt_scale_pk8_bf16_fp8 v[22:25], v[26:27], v70 scale_sel:2
    dd 0xd6a910ae, 0x02028d1c    ; 00e74: v_cvt_scale_pk8_bf16_fp8 v[174:177], v[28:29], v70 scale_sel:2
    dd 0xd6a9301a, 0x02028d1e    ; 00e7c: v_cvt_scale_pk8_bf16_fp8 v[26:29], v[30:31], v70 scale_sel:6
    dd 0xd6a930b2, 0x02028d20    ; 00e84: v_cvt_scale_pk8_bf16_fp8 v[178:181], v[32:33], v70 scale_sel:6
    dd 0xd6a9001e, 0x02028f02    ; 00e8c: v_cvt_scale_pk8_bf16_fp8 v[30:33], v[2:3], v71
    dd 0xd6a900b6, 0x02028f04    ; 00e94: v_cvt_scale_pk8_bf16_fp8 v[182:185], v[4:5], v71
    dd 0xd6a92002, 0x02028f06    ; 00e9c: v_cvt_scale_pk8_bf16_fp8 v[2:5], v[6:7], v71 scale_sel:4
    dd 0xd6a920ba, 0x02028f08    ; 00ea4: v_cvt_scale_pk8_bf16_fp8 v[186:189], v[8:9], v71 scale_sel:4
    dd 0xd6a91006, 0x02028f0a    ; 00eac: v_cvt_scale_pk8_bf16_fp8 v[6:9], v[10:11], v71 scale_sel:2
    dd 0xd6a910be, 0x02028f0c    ; 00eb4: v_cvt_scale_pk8_bf16_fp8 v[190:193], v[12:13], v71 scale_sel:2
    dd 0xd6a9300a, 0x02028f0e    ; 00ebc: v_cvt_scale_pk8_bf16_fp8 v[10:13], v[14:15], v71 scale_sel:6
    dd 0xd6a930c2, 0x02028f10    ; 00ec4: v_cvt_scale_pk8_bf16_fp8 v[194:197], v[16:17], v71 scale_sel:6
    dd 0xd6550050, 0x03fe8748, 0x00011000    ; 00ecc: v_add3_u32 v80, v72, v67, 0x11000
    dd 0xbf880f9f    ; 00ed8: s_wait_alu depctr_va_vdst(0)
    dd 0xdb7c0000, 0x00008250    ; 00edc: ds_store_b128 v80, v[130:133]
    dd 0xdb7c0010, 0x00008650    ; 00ee4: ds_store_b128 v80, v[134:137] offset:16
    dd 0xdb7c0040, 0x00003250    ; 00eec: ds_store_b128 v80, v[50:53] offset:64
    dd 0xdb7c0050, 0x00008a50    ; 00ef4: ds_store_b128 v80, v[138:141] offset:80
    dd 0xdb7c0080, 0x00003650    ; 00efc: ds_store_b128 v80, v[54:57] offset:128
    dd 0xdb7c0090, 0x00008e50    ; 00f04: ds_store_b128 v80, v[142:145] offset:144
    dd 0xdb7c00c0, 0x00003a50    ; 00f0c: ds_store_b128 v80, v[58:61] offset:192
    dd 0xdb7c00d0, 0x00009250    ; 00f14: ds_store_b128 v80, v[146:149] offset:208
    dd 0xdb7c4400, 0x00003e50    ; 00f1c: ds_store_b128 v80, v[62:65] offset:17408
    dd 0xdb7c4410, 0x00009650    ; 00f24: ds_store_b128 v80, v[150:153] offset:17424
    dd 0xdb7c4440, 0x00002250    ; 00f2c: ds_store_b128 v80, v[34:37] offset:17472
    dd 0xdb7c4450, 0x00009a50    ; 00f34: ds_store_b128 v80, v[154:157] offset:17488
    dd 0xdb7c4480, 0x00002650    ; 00f3c: ds_store_b128 v80, v[38:41] offset:17536
    dd 0xdb7c4490, 0x00009e50    ; 00f44: ds_store_b128 v80, v[158:161] offset:17552
    dd 0xdb7c44c0, 0x00002a50    ; 00f4c: ds_store_b128 v80, v[42:45] offset:17600
    dd 0xdb7c44d0, 0x0000a250    ; 00f54: ds_store_b128 v80, v[162:165] offset:17616
    dd 0xdb7c8800, 0x00002e50    ; 00f5c: ds_store_b128 v80, v[46:49] offset:34816
    dd 0xdb7c8810, 0x0000a650    ; 00f64: ds_store_b128 v80, v[166:169] offset:34832
    dd 0xdb7c8840, 0x00001250    ; 00f6c: ds_store_b128 v80, v[18:21] offset:34880
    dd 0xdb7c8850, 0x0000aa50    ; 00f74: ds_store_b128 v80, v[170:173] offset:34896
    dd 0xdb7c8880, 0x00001650    ; 00f7c: ds_store_b128 v80, v[22:25] offset:34944
    dd 0xdb7c8890, 0x0000ae50    ; 00f84: ds_store_b128 v80, v[174:177] offset:34960
    dd 0xdb7c88c0, 0x00001a50    ; 00f8c: ds_store_b128 v80, v[26:29] offset:35008
    dd 0xdb7c88d0, 0x0000b250    ; 00f94: ds_store_b128 v80, v[178:181] offset:35024
    dd 0xdb7ccc00, 0x00001e50    ; 00f9c: ds_store_b128 v80, v[30:33] offset:52224
    dd 0xdb7ccc10, 0x0000b650    ; 00fa4: ds_store_b128 v80, v[182:185] offset:52240
    dd 0xdb7ccc40, 0x00000250    ; 00fac: ds_store_b128 v80, v[2:5] offset:52288
    dd 0xdb7ccc50, 0x0000ba50    ; 00fb4: ds_store_b128 v80, v[186:189] offset:52304
    dd 0xdb7ccc80, 0x00000650    ; 00fbc: ds_store_b128 v80, v[6:9] offset:52352
    dd 0xdb7ccc90, 0x0000be50    ; 00fc4: ds_store_b128 v80, v[190:193] offset:52368
    dd 0xdb7cccc0, 0x00000a50    ; 00fcc: ds_store_b128 v80, v[10:13] offset:52416
    dd 0xdb7cccd0, 0x0000c250    ; 00fd4: ds_store_b128 v80, v[194:197] offset:52432
    dd 0xd6560051, 0x05311203    ; 00fdc: v_lshl_or_b32 v81, s3, 9, v76
    dd 0xbf88ff8f    ; 00fe4: s_wait_alu depctr_vm_vsrc(3)
    dd 0xbf870001    ; 00fe8: s_delay_alu instid0(VALU_DEP_1)
    dd 0x380ca2ff, 0x00022000    ; 00fec: v_or_b32_e32 v6, 0x22000, v81
    dd 0x380e9cff, 0x00022800    ; 00ff4: v_or_b32_e32 v7, 0x22800, v78
    dd 0xd76d0005, 0x02039dcd    ; 00ffc: v_cvt_pk_bf16_f32 v5, v205, v206
    dd 0xd76d0004, 0x020399cb    ; 01004: v_cvt_pk_bf16_f32 v4, v203, v204
    dd 0xd76d0003, 0x020395c9    ; 0100c: v_cvt_pk_bf16_f32 v3, v201, v202
    dd 0xd76d0002, 0x020391c7    ; 01014: v_cvt_pk_bf16_f32 v2, v199, v200
    dd 0xbf880f9f    ; 0101c: s_wait_alu depctr_va_vdst(0)
    dd 0xdb7c0000, 0x00000206    ; 01020: ds_store_b128 v6, v[2:5]
    dd 0xbf860004    ; 01028: s_set_vgpr_msb 4
    dd 0xd8340000, 0x00007707    ; 0102c: ds_store_b32 v7, v119 /*v375*/
    dd 0xbfc60000    ; 01034: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 01038: s_barrier_signal -1
    dd 0xbf068143    ; 0103c: s_cmp_eq_u32 s67, 1
    dd 0xbf88ff87    ; 01040: s_wait_alu depctr_vm_vsrc(1)
    dd 0xbf860400    ; 01044: s_set_vgpr_msb 0x400
    dd 0x30040083    ; 01048: v_lshlrev_b32_e32 v2, 3, v0
    dd 0xbf870121    ; 0104c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x360404c0    ; 01050: v_and_b32_e32 v2, 64, v2
    dd 0x160692ff, 0x00000440    ; 01054: v_mul_u32_u24_e32 v3, 0x440, v73
    dd 0xd60b0002, 0x0409ffc6, 0x00000088    ; 0105c: v_mad_u32_u24 v2, v198, 0x88, v2
    dd 0xbf860040    ; 01068: s_set_vgpr_msb 64
    dd 0xbf870001    ; 0106c: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd6470073, 0x02060702    ; 01070: v_add_lshl_u32 v115 /*v371*/, v2, v3, 1
    dd 0xbea50024    ; 01078: s_mov_b32 s37, s36
    dd 0xbea60024    ; 0107c: s_mov_b32 s38, s36
    dd 0xbea70024    ; 01080: s_mov_b32 s39, s36
    dd 0xbea80024    ; 01084: s_mov_b32 s40, s36
    dd 0xbea90024    ; 01088: s_mov_b32 s41, s36
    dd 0xbeaa0024    ; 0108c: s_mov_b32 s42, s36
    dd 0xbeab0024    ; 01090: s_mov_b32 s43, s36
    dd 0xbeac0024    ; 01094: s_mov_b32 s44, s36
    dd 0xbead0024    ; 01098: s_mov_b32 s45, s36
    dd 0xbeae0024    ; 0109c: s_mov_b32 s46, s36
    dd 0xbeaf0024    ; 010a0: s_mov_b32 s47, s36
    dd 0xbeb00024    ; 010a4: s_mov_b32 s48, s36
    dd 0xbeb10024    ; 010a8: s_mov_b32 s49, s36
    dd 0xbeb20024    ; 010ac: s_mov_b32 s50, s36
    dd 0xbeb30024    ; 010b0: s_mov_b32 s51, s36
    dd 0xbeb40024    ; 010b4: s_mov_b32 s52, s36
    dd 0xbeb50024    ; 010b8: s_mov_b32 s53, s36
    dd 0xbeb60024    ; 010bc: s_mov_b32 s54, s36
    dd 0xbeb70024    ; 010c0: s_mov_b32 s55, s36
    dd 0xbeb80024    ; 010c4: s_mov_b32 s56, s36
    dd 0xbeb90024    ; 010c8: s_mov_b32 s57, s36
    dd 0xbeba0024    ; 010cc: s_mov_b32 s58, s36
    dd 0xbebb0024    ; 010d0: s_mov_b32 s59, s36
    dd 0xbebc0024    ; 010d4: s_mov_b32 s60, s36
    dd 0xbebd0024    ; 010d8: s_mov_b32 s61, s36
    dd 0xbebe0024    ; 010dc: s_mov_b32 s62, s36
    dd 0xbebf0024    ; 010e0: s_mov_b32 s63, s36
    dd 0xbec00024    ; 010e4: s_mov_b32 s64, s36
    dd 0xbec10024    ; 010e8: s_mov_b32 s65, s36
    dd 0xbec20024    ; 010ec: s_mov_b32 s66, s36
    dd 0xbe840043    ; 010f0: s_mov_b32 s4, s67
    dd 0xbec30024    ; 010f4: s_mov_b32 s67, s36
    dd 0x7ee802ff, 0xff7fffff    ; 010f8: v_mov_b32_e32 v116 /*v372*/, 0xff7fffff
    dd 0xbf864000    ; 01100: s_set_vgpr_msb 0x4000
    dd 0x7e443a24    ; 01104: v_mov_b64_e32 v[34:35], s[36:37]
    dd 0x7e483a26    ; 01108: v_mov_b64_e32 v[36:37], s[38:39]
    dd 0x7e4c3a28    ; 0110c: v_mov_b64_e32 v[38:39], s[40:41]
    dd 0x7e503a2a    ; 01110: v_mov_b64_e32 v[40:41], s[42:43]
    dd 0x7e543a2c    ; 01114: v_mov_b64_e32 v[42:43], s[44:45]
    dd 0x7e583a2e    ; 01118: v_mov_b64_e32 v[44:45], s[46:47]
    dd 0x7e5c3a30    ; 0111c: v_mov_b64_e32 v[46:47], s[48:49]
    dd 0x7e603a32    ; 01120: v_mov_b64_e32 v[48:49], s[50:51]
    dd 0x7e643a34    ; 01124: v_mov_b64_e32 v[50:51], s[52:53]
    dd 0x7e683a36    ; 01128: v_mov_b64_e32 v[52:53], s[54:55]
    dd 0x7e6c3a38    ; 0112c: v_mov_b64_e32 v[54:55], s[56:57]
    dd 0x7e703a3a    ; 01130: v_mov_b64_e32 v[56:57], s[58:59]
    dd 0x7e743a3c    ; 01134: v_mov_b64_e32 v[58:59], s[60:61]
    dd 0x7e783a3e    ; 01138: v_mov_b64_e32 v[60:61], s[62:63]
    dd 0x7e7c3a40    ; 0113c: v_mov_b64_e32 v[62:63], s[64:65]
    dd 0x7e803a42    ; 01140: v_mov_b64_e32 v[64:65], s[66:67]
    dd 0xbfa10534    ; 01144: s_cbranch_scc0 1332
    dd 0x7e043b22    ; 01148: v_mov_b64_e32 v[2:3], v[34:35]
    dd 0x7e083b24    ; 0114c: v_mov_b64_e32 v[4:5], v[36:37]
    dd 0xbf88ff83    ; 01150: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e0c3b26    ; 01154: v_mov_b64_e32 v[6:7], v[38:39]
    dd 0x7e103b28    ; 01158: v_mov_b64_e32 v[8:9], v[40:41]
    dd 0x7e143b2a    ; 0115c: v_mov_b64_e32 v[10:11], v[42:43]
    dd 0x7e183b2c    ; 01160: v_mov_b64_e32 v[12:13], v[44:45]
    dd 0x7e1c3b2e    ; 01164: v_mov_b64_e32 v[14:15], v[46:47]
    dd 0x7e203b30    ; 01168: v_mov_b64_e32 v[16:17], v[48:49]
    dd 0x7e243b32    ; 0116c: v_mov_b64_e32 v[18:19], v[50:51]
    dd 0x7e283b34    ; 01170: v_mov_b64_e32 v[20:21], v[52:53]
    dd 0x7e2c3b36    ; 01174: v_mov_b64_e32 v[22:23], v[54:55]
    dd 0x7e303b38    ; 01178: v_mov_b64_e32 v[24:25], v[56:57]
    dd 0x7e343b3a    ; 0117c: v_mov_b64_e32 v[26:27], v[58:59]
    dd 0x7e383b3c    ; 01180: v_mov_b64_e32 v[28:29], v[60:61]
    dd 0x7e3c3b3e    ; 01184: v_mov_b64_e32 v[30:31], v[62:63]
    dd 0x7e403b40    ; 01188: v_mov_b64_e32 v[32:33], v[64:65]
    dd 0xbf860001    ; 0118c: s_set_vgpr_msb 1
    dd 0xd760003c, 0x02011300    ; 01190: v_readlane_b32 s60, v0 /*v256*/, 9
    dd 0xd760003d, 0x02011500    ; 01198: v_readlane_b32 s61, v0 /*v256*/, 10
    dd 0xd760003e, 0x02011700    ; 011a0: v_readlane_b32 s62, v0 /*v256*/, 11
    dd 0xd760003f, 0x02011900    ; 011a8: v_readlane_b32 s63, v0 /*v256*/, 12
    dd 0xd7600040, 0x02011b00    ; 011b0: v_readlane_b32 s64, v0 /*v256*/, 13
    dd 0xd7600041, 0x02011d00    ; 011b8: v_readlane_b32 s65, v0 /*v256*/, 14
    dd 0xbec20061    ; 011c0: s_mov_b32 s66, s97
    dd 0xbeb10004    ; 011c4: s_mov_b32 s49, s4
    dd 0xbf860100    ; 011c8: s_set_vgpr_msb 0x100
    dd 0xbf94ffff    ; 011cc: s_barrier_wait 0xffff
    dd 0xbf0d8031    ; 011d0: s_bitcmp1_b32 s49, 0
    dd 0x9800ff80, 0x00000900    ; 011d4: s_cselect_b32 s0, 0, 0x900
    dd 0xbf870099    ; 011dc: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf412000, 0x004c0000, 0x43544d42    ; 011e0: v_dual_add_nc_u32 v66, s0, v76 :: v_dual_bitop2_b32 v67, s0, v77 bitop3:0x54
    dd 0x388884ff, 0x00022000    ; 011ec: v_or_b32_e32 v68, 0x22000, v66
    dd 0xbf870002    ; 011f4: s_delay_alu instid0(VALU_DEP_2)
    dd 0x4a8686ff, 0x00022800    ; 011f8: v_add_nc_u32_e32 v67, 0x22800, v67
    dd 0x4a8a84ff, 0x00022200    ; 01200: v_add_nc_u32_e32 v69, 0x22200, v66
    dd 0x388c84ff, 0x00022400    ; 01208: v_or_b32_e32 v70, 0x22400, v66
    dd 0x4a8e84ff, 0x00022600    ; 01210: v_add_nc_u32_e32 v71, 0x22600, v66
    dd 0xbf884f9f    ; 01218: s_wait_alu depctr_va_vdst(4)
    dd 0xdbfc0000, 0x4a000044    ; 0121c: ds_load_b128 v[74:77], v68
    dd 0xbf883f9f    ; 01224: s_wait_alu depctr_va_vdst(3)
    dd 0xdbfc0000, 0xd2000043    ; 01228: ds_load_b128 v[210:213], v67
    dd 0xbf882f9f    ; 01230: s_wait_alu depctr_va_vdst(2)
    dd 0xdbfc0000, 0x4e000045    ; 01234: ds_load_b128 v[78:81], v69
    dd 0xbf880f83    ; 0123c: s_wait_alu depctr_va_vdst(0) depctr_vm_vsrc(0)
    dd 0xdbfc0000, 0x42000046    ; 01240: ds_load_b128 v[66:69], v70
    dd 0xbf88ff83    ; 01248: s_wait_alu depctr_vm_vsrc(0)
    dd 0xdbfc0000, 0x46000047    ; 0124c: ds_load_b128 v[70:73], v71
    dd 0xbf860004    ; 01254: s_set_vgpr_msb 4
    dd 0xd65500ce, 0x03fee601, 0x00011000    ; 01258: v_add3_u32 v206, s1, v115 /*v371*/, 0x11000
    dd 0xbf860400    ; 01264: s_set_vgpr_msb 0x400
    dd 0xbfc60003    ; 01268: s_wait_dscnt 0x3
    dd 0xd62a0092, 0x0753a7d2    ; 0126c: v_max3_num_f32 v146, v210, v211, v212
    dd 0xbf881f9f    ; 01274: s_wait_alu depctr_va_vdst(1)
    dd 0xdbf00000, 0x6a0000ce    ; 01278: ds_load_tr16_b128 v[106:109], v206
    dd 0xdbf00010, 0x620000ce    ; 01280: ds_load_tr16_b128 v[98:101], v206 offset:16
    dd 0xdbf00020, 0x520000ce    ; 01288: ds_load_tr16_b128 v[82:85], v206 offset:32
    dd 0xdbf00030, 0x5a0000ce    ; 01290: ds_load_tr16_b128 v[90:93], v206 offset:48
    dd 0xdbf01100, 0x6e0000ce    ; 01298: ds_load_tr16_b128 v[110:113], v206 offset:4352
    dd 0xdbf01110, 0x660000ce    ; 012a0: ds_load_tr16_b128 v[102:105], v206 offset:4368
    dd 0xdbf01120, 0x560000ce    ; 012a8: ds_load_tr16_b128 v[86:89], v206 offset:4384
    dd 0xdbf01130, 0x5e0000ce    ; 012b0: ds_load_tr16_b128 v[94:97], v206 offset:4400
    dd 0xdbf00040, 0x720000ce    ; 012b8: ds_load_tr16_b128 v[114:117], v206 offset:64
    dd 0xdbf01140, 0x760000ce    ; 012c0: ds_load_tr16_b128 v[118:121], v206 offset:4416
    dd 0xdbf00050, 0x7a0000ce    ; 012c8: ds_load_tr16_b128 v[122:125], v206 offset:80
    dd 0xdbf01150, 0x7e0000ce    ; 012d0: ds_load_tr16_b128 v[126:129], v206 offset:4432
    dd 0xdbf00060, 0x820000ce    ; 012d8: ds_load_tr16_b128 v[130:133], v206 offset:96
    dd 0xdbf01160, 0x860000ce    ; 012e0: ds_load_tr16_b128 v[134:137], v206 offset:4448
    dd 0xdbf00070, 0x8a0000ce    ; 012e8: ds_load_tr16_b128 v[138:141], v206 offset:112
    dd 0xdbf01170, 0x8e0000ce    ; 012f0: ds_load_tr16_b128 v[142:145], v206 offset:4464
    dd 0x2dadab92    ; 012f8: v_max_num_f32_e32 v214, v146, v213
    dd 0xbf880f9f    ; 012fc: s_wait_alu depctr_va_vdst(0)
    dd 0xdbf02200, 0x920000ce    ; 01300: ds_load_tr16_b128 v[146:149], v206 offset:8704
    dd 0xdbf03300, 0x960000ce    ; 01308: ds_load_tr16_b128 v[150:153], v206 offset:13056
    dd 0xbf860004    ; 01310: s_set_vgpr_msb 4
    dd 0x7c3ae9d6    ; 01314: v_cmp_neq_f32_e32 vcc_lo, v214, v116 /*v372*/
    dd 0xdbf02210, 0x9a0000ce    ; 01318: ds_load_tr16_b128 v[154:157], v206 offset:8720
    dd 0xdbf03310, 0x9e0000ce    ; 01320: ds_load_tr16_b128 v[158:161], v206 offset:13072
    dd 0xdbf02220, 0xa20000ce    ; 01328: ds_load_tr16_b128 v[162:165], v206 offset:8736
    dd 0xdbf03320, 0xa60000ce    ; 01330: ds_load_tr16_b128 v[166:169], v206 offset:13088
    dd 0xdbf02230, 0xaa0000ce    ; 01338: ds_load_tr16_b128 v[170:173], v206 offset:8752
    dd 0xdbf03330, 0xae0000ce    ; 01340: ds_load_tr16_b128 v[174:177], v206 offset:13104
    dd 0xdbf02240, 0xb20000ce    ; 01348: ds_load_tr16_b128 v[178:181], v206 offset:8768
    dd 0xdbf03340, 0xb60000ce    ; 01350: ds_load_tr16_b128 v[182:185], v206 offset:13120
    dd 0xdbf02250, 0xba0000ce    ; 01358: ds_load_tr16_b128 v[186:189], v206 offset:8784
    dd 0xdbf03350, 0xbe0000ce    ; 01360: ds_load_tr16_b128 v[190:193], v206 offset:13136
    dd 0xdbf02260, 0xc20000ce    ; 01368: ds_load_tr16_b128 v[194:197], v206 offset:8800
    dd 0xdbf03360, 0xc60000ce    ; 01370: ds_load_tr16_b128 v[198:201], v206 offset:13152
    dd 0xdbf02270, 0xca0000ce    ; 01378: ds_load_tr16_b128 v[202:205], v206 offset:8816
    dd 0xbf88ff83    ; 01380: s_wait_alu depctr_vm_vsrc(0)
    dd 0xdbf03370, 0xce0000ce    ; 01384: ds_load_tr16_b128 v[206:209], v206 offset:13168
    dd 0xbf860400    ; 0138c: s_set_vgpr_msb 0x400
    dd 0xbfa300e1    ; 01390: s_cbranch_vccz 225
    dd 0xbf860001    ; 01394: s_set_vgpr_msb 1
    dd 0xc94bad74, 0xd7dbad77    ; 01398: v_dual_sub_f32 v215, v116 /*v372*/, v214 :: v_dual_sub_f32 v218, v119 /*v375*/, v214
    dd 0xbe8000ff, 0xffff0000    ; 013a0: s_mov_b32 s0, 0xffff0000
    dd 0xbf860100    ; 013a8: s_set_vgpr_msb 0x100
    dd 0xcf1521d2, 0x00d60000, 0xd9404bd2    ; 013ac: v_dual_sub_f32 v210, v210, v214 :: v_dual_bitop2_b32 v217, s0, v75 bitop3:0x40
    dd 0x31b09690    ; 013b8: v_lshlrev_b32_e32 v216, 16, v75
    dd 0x7e964bd7    ; 013bc: v_exp_f32_e32 v75, v215
    dd 0x37b698ff, 0xffff0000    ; 013c0: v_and_b32_e32 v219, 0xffff0000, v76
    dd 0x7fae4bda    ; 013c8: v_exp_f32_e32 v215, v218
    dd 0x7e000000    ; 013cc: v_nop
    dd 0x31b49890    ; 013d0: v_lshlrev_b32_e32 v218, 16, v76
    dd 0x7e984bd2    ; 013d4: v_exp_f32_e32 v76, v210
    dd 0x37ba9aff, 0xffff0000    ; 013d8: v_and_b32_e32 v221, 0xffff0000, v77
    dd 0xc963add3, 0x4ddc9a90    ; 013e0: v_dual_sub_f32 v77, v211, v214 :: v_dual_lshlrev_b32 v220, 16, v77
    dd 0xbe8000ff, 0xffff0000    ; 013e8: s_mov_b32 s0, 0xffff0000
    dd 0xbfc60022    ; 013f0: s_wait_dscnt 0x22
    dd 0xcf452090, 0x004e0000, 0xd3404ed2    ; 013f4: v_dual_lshlrev_b32 v210, 16, v78 :: v_dual_bitop2_b32 v211, s0, v78 bitop3:0x40
    dd 0xbe8000ff, 0xffff0000    ; 01400: s_mov_b32 s0, 0xffff0000
    dd 0xbf8704b9    ; 01408: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x004f0000, 0xdf404fde    ; 0140c: v_dual_lshlrev_b32 v222, 16, v79 :: v_dual_bitop2_b32 v223, s0, v79 bitop3:0x40
    dd 0x7e9c4b4d    ; 01418: v_exp_f32_e32 v78, v77
    dd 0xbe8000ff, 0xffff0000    ; 0141c: s_mov_b32 s0, 0xffff0000
    dd 0xcf452090, 0x00500000, 0xe14050e0    ; 01424: v_dual_lshlrev_b32 v224, 16, v80 :: v_dual_bitop2_b32 v225, s0, v80 bitop3:0x40
    dd 0x37c6a2ff, 0xffff0000    ; 01430: v_and_b32_e32 v227, 0xffff0000, v81
    dd 0xc963add4, 0x4de2a290    ; 01438: v_dual_sub_f32 v77, v212, v214 :: v_dual_lshlrev_b32 v226, 16, v81
    dd 0xbe8000ff, 0xffff0000    ; 01440: s_mov_b32 s0, 0xffff0000
    dd 0xbfc60021    ; 01448: s_wait_dscnt 0x21
    dd 0xcf452090, 0x00430000, 0x51404350    ; 0144c: v_dual_lshlrev_b32 v80, 16, v67 :: v_dual_bitop2_b32 v81, s0, v67 bitop3:0x40
    dd 0xbe8000ff, 0xffff0000    ; 01458: s_mov_b32 s0, 0xffff0000
    dd 0xbf870009    ; 01460: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf452090, 0x00440000, 0xe54044e4    ; 01464: v_dual_lshlrev_b32 v228, 16, v68 :: v_dual_bitop2_b32 v229, s0, v68 bitop3:0x40
    dd 0x7e884b4d    ; 01470: v_exp_f32_e32 v68, v77
    dd 0x37ce8aff, 0xffff0000    ; 01474: v_and_b32_e32 v231, 0xffff0000, v69
    dd 0xc963add5, 0x43e68a90    ; 0147c: v_dual_sub_f32 v67, v213, v214 :: v_dual_lshlrev_b32 v230, 16, v69
    dd 0xbe8000ff, 0xffff0000    ; 01484: s_mov_b32 s0, 0xffff0000
    dd 0xbfc60020    ; 0148c: s_wait_dscnt 0x20
    dd 0xcf452090, 0x00460000, 0xd54046d4    ; 01490: v_dual_lshlrev_b32 v212, 16, v70 :: v_dual_bitop2_b32 v213, s0, v70 bitop3:0x40
    dd 0xbe8000ff, 0xffff0000    ; 0149c: s_mov_b32 s0, 0xffff0000
    dd 0xbf8704b9    ; 014a4: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x00470000, 0xe94047e8    ; 014a8: v_dual_lshlrev_b32 v232, 16, v71 :: v_dual_bitop2_b32 v233, s0, v71 bitop3:0x40
    dd 0x7e8c4b43    ; 014b4: v_exp_f32_e32 v70, v67
    dd 0xbe8000ff, 0xffff0000    ; 014b8: s_mov_b32 s0, 0xffff0000
    dd 0xcf452090, 0x00480000, 0xeb4048ea    ; 014c0: v_dual_lshlrev_b32 v234, 16, v72 :: v_dual_bitop2_b32 v235, s0, v72 bitop3:0x40
    dd 0xbe8000ff, 0xffff0000    ; 014cc: s_mov_b32 s0, 0xffff0000
    dd 0xbf870009    ; 014d4: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf452090, 0x00490000, 0xed4049ec    ; 014d8: v_dual_lshlrev_b32 v236, 16, v73 :: v_dual_bitop2_b32 v237, s0, v73 bitop3:0x40
    dd 0xc8c69722, 0x22229723    ; 014e4: v_dual_mul_f32 v34, v34, v75 :: v_dual_mul_f32 v35, v35, v75
    dd 0xc8c69724, 0x24249725    ; 014ec: v_dual_mul_f32 v36, v36, v75 :: v_dual_mul_f32 v37, v37, v75
    dd 0xc8c69726, 0x26269727    ; 014f4: v_dual_mul_f32 v38, v38, v75 :: v_dual_mul_f32 v39, v39, v75
    dd 0xc8c69728, 0x28289729    ; 014fc: v_dual_mul_f32 v40, v40, v75 :: v_dual_mul_f32 v41, v41, v75
    dd 0xc8c6972a, 0x2a2a972b    ; 01504: v_dual_mul_f32 v42, v42, v75 :: v_dual_mul_f32 v43, v43, v75
    dd 0xc8c6972c, 0x2c2c972d    ; 0150c: v_dual_mul_f32 v44, v44, v75 :: v_dual_mul_f32 v45, v45, v75
    dd 0xc8c6972e, 0x2e2e972f    ; 01514: v_dual_mul_f32 v46, v46, v75 :: v_dual_mul_f32 v47, v47, v75
    dd 0xc8c69730, 0x30309731    ; 0151c: v_dual_mul_f32 v48, v48, v75 :: v_dual_mul_f32 v49, v49, v75
    dd 0xc8c69732, 0x32329733    ; 01524: v_dual_mul_f32 v50, v50, v75 :: v_dual_mul_f32 v51, v51, v75
    dd 0xc8c69734, 0x34349735    ; 0152c: v_dual_mul_f32 v52, v52, v75 :: v_dual_mul_f32 v53, v53, v75
    dd 0xc8c69736, 0x36369737    ; 01534: v_dual_mul_f32 v54, v54, v75 :: v_dual_mul_f32 v55, v55, v75
    dd 0xc8c69738, 0x38389739    ; 0153c: v_dual_mul_f32 v56, v56, v75 :: v_dual_mul_f32 v57, v57, v75
    dd 0xc8c6973a, 0x3a3a973b    ; 01544: v_dual_mul_f32 v58, v58, v75 :: v_dual_mul_f32 v59, v59, v75
    dd 0xc8c6973c, 0x3c3c973d    ; 0154c: v_dual_mul_f32 v60, v60, v75 :: v_dual_mul_f32 v61, v61, v75
    dd 0xc8c6973e, 0x3e3e973f    ; 01554: v_dual_mul_f32 v62, v62, v75 :: v_dual_mul_f32 v63, v63, v75
    dd 0xc8c69740, 0x40409741    ; 0155c: v_dual_mul_f32 v64, v64, v75 :: v_dual_mul_f32 v65, v65, v75
    dd 0xc8c69702, 0x02029703    ; 01564: v_dual_mul_f32 v2, v2, v75 :: v_dual_mul_f32 v3, v3, v75
    dd 0xc8c69704, 0x04049705    ; 0156c: v_dual_mul_f32 v4, v4, v75 :: v_dual_mul_f32 v5, v5, v75
    dd 0xc8c69706, 0x06069707    ; 01574: v_dual_mul_f32 v6, v6, v75 :: v_dual_mul_f32 v7, v7, v75
    dd 0xc8c69708, 0x08089709    ; 0157c: v_dual_mul_f32 v8, v8, v75 :: v_dual_mul_f32 v9, v9, v75
    dd 0xc8c6970a, 0x0a0a970b    ; 01584: v_dual_mul_f32 v10, v10, v75 :: v_dual_mul_f32 v11, v11, v75
    dd 0xc8c6970c, 0x0c0c970d    ; 0158c: v_dual_mul_f32 v12, v12, v75 :: v_dual_mul_f32 v13, v13, v75
    dd 0xc8c6970e, 0x0e0e970f    ; 01594: v_dual_mul_f32 v14, v14, v75 :: v_dual_mul_f32 v15, v15, v75
    dd 0xc8c69710, 0x10109711    ; 0159c: v_dual_mul_f32 v16, v16, v75 :: v_dual_mul_f32 v17, v17, v75
    dd 0xc8c69712, 0x12129713    ; 015a4: v_dual_mul_f32 v18, v18, v75 :: v_dual_mul_f32 v19, v19, v75
    dd 0xc8c69714, 0x14149715    ; 015ac: v_dual_mul_f32 v20, v20, v75 :: v_dual_mul_f32 v21, v21, v75
    dd 0xc8c69716, 0x16169717    ; 015b4: v_dual_mul_f32 v22, v22, v75 :: v_dual_mul_f32 v23, v23, v75
    dd 0xc8c69718, 0x18189719    ; 015bc: v_dual_mul_f32 v24, v24, v75 :: v_dual_mul_f32 v25, v25, v75
    dd 0xc8c6971a, 0x1a1a971b    ; 015c4: v_dual_mul_f32 v26, v26, v75 :: v_dual_mul_f32 v27, v27, v75
    dd 0xc8c6971c, 0x1c1c971d    ; 015cc: v_dual_mul_f32 v28, v28, v75 :: v_dual_mul_f32 v29, v29, v75
    dd 0xc8c6971e, 0x1e1e971f    ; 015d4: v_dual_mul_f32 v30, v30, v75 :: v_dual_mul_f32 v31, v31, v75
    dd 0xc8c69720, 0x20209721    ; 015dc: v_dual_mul_f32 v32, v32, v75 :: v_dual_mul_f32 v33, v33, v75
    dd 0xbf860041    ; 015e4: s_set_vgpr_msb 0x41
    dd 0x10029701    ; 015e8: v_mul_f32_e32 v1 /*v257*/, v1 /*v257*/, v75
    dd 0xbf864100    ; 015ec: s_set_vgpr_msb 0x4100
    dd 0xcc3d00ee, 0x8a02994a    ; 015f0: v_fma_mix_f32_bf16 v238, v74, v76, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d084a, 0x8a02994a    ; 015f8: v_fma_mix_f32_bf16 v74, v74, v76, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc284048, 0x1203b14c    ; 01600: v_pk_mul_f32 v[72:73], v[76:77], v[216:217] op_sel_hi:[0,1]
    dd 0xcc2840d8, 0x1203b54c    ; 01608: v_pk_mul_f32 v[216:217], v[76:77], v[218:219] op_sel_hi:[0,1]
    dd 0xcc2840da, 0x1203b94c    ; 01610: v_pk_mul_f32 v[218:219], v[76:77], v[220:221] op_sel_hi:[0,1]
    dd 0xcc2840d2, 0x1203a54e    ; 01618: v_pk_mul_f32 v[210:211], v[78:79], v[210:211] op_sel_hi:[0,1]
    dd 0xcc2840dc, 0x1203bd4e    ; 01620: v_pk_mul_f32 v[220:221], v[78:79], v[222:223] op_sel_hi:[0,1]
    dd 0xcc2840de, 0x1203c14e    ; 01628: v_pk_mul_f32 v[222:223], v[78:79], v[224:225] op_sel_hi:[0,1]
    dd 0xcc2840e0, 0x1203c54e    ; 01630: v_pk_mul_f32 v[224:225], v[78:79], v[226:227] op_sel_hi:[0,1]
    dd 0xcc3d00ef, 0x8a028942    ; 01638: v_fma_mix_f32_bf16 v239, v66, v68, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d08f0, 0x8a028942    ; 01640: v_fma_mix_f32_bf16 v240, v66, v68, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc284042, 0x1202a144    ; 01648: v_pk_mul_f32 v[66:67], v[68:69], v[80:81] op_sel_hi:[0,1]
    dd 0xcc2840e2, 0x1203c944    ; 01650: v_pk_mul_f32 v[226:227], v[68:69], v[228:229] op_sel_hi:[0,1]
    dd 0xcc2840e4, 0x1203cd44    ; 01658: v_pk_mul_f32 v[228:229], v[68:69], v[230:231] op_sel_hi:[0,1]
    dd 0xcc2840d4, 0x1203a946    ; 01660: v_pk_mul_f32 v[212:213], v[70:71], v[212:213] op_sel_hi:[0,1]
    dd 0xcc2840e6, 0x1203d146    ; 01668: v_pk_mul_f32 v[230:231], v[70:71], v[232:233] op_sel_hi:[0,1]
    dd 0xcc2840e8, 0x1203d546    ; 01670: v_pk_mul_f32 v[232:233], v[70:71], v[234:235] op_sel_hi:[0,1]
    dd 0xcc2840ea, 0x1203d946    ; 01678: v_pk_mul_f32 v[234:235], v[70:71], v[236:237] op_sel_hi:[0,1]
    dd 0xbf860041    ; 01680: s_set_vgpr_msb 0x41
    dd 0x10e5af72    ; 01684: v_mul_f32_e32 v114 /*v370*/, v114 /*v370*/, v215
    dd 0xbf864100    ; 01688: s_set_vgpr_msb 0x4100
    dd 0xd76d004b, 0x02029348    ; 0168c: v_cvt_pk_bf16_f32 v75, v72, v73
    dd 0xd76d004c, 0x0203b3d8    ; 01694: v_cvt_pk_bf16_f32 v76, v216, v217
    dd 0xd76d004d, 0x0203b7da    ; 0169c: v_cvt_pk_bf16_f32 v77, v218, v219
    dd 0xd76d004e, 0x0203a7d2    ; 016a4: v_cvt_pk_bf16_f32 v78, v210, v211
    dd 0xd76d004f, 0x0203bbdc    ; 016ac: v_cvt_pk_bf16_f32 v79, v220, v221
    dd 0xd76d0050, 0x0203bfde    ; 016b4: v_cvt_pk_bf16_f32 v80, v222, v223
    dd 0xd76d0051, 0x0203c3e0    ; 016bc: v_cvt_pk_bf16_f32 v81, v224, v225
    dd 0xd76d0043, 0x02028742    ; 016c4: v_cvt_pk_bf16_f32 v67, v66, v67
    dd 0xd76d0044, 0x0203c7e2    ; 016cc: v_cvt_pk_bf16_f32 v68, v226, v227
    dd 0xd76d0045, 0x0203cbe4    ; 016d4: v_cvt_pk_bf16_f32 v69, v228, v229
    dd 0xd76d0046, 0x0203abd4    ; 016dc: v_cvt_pk_bf16_f32 v70, v212, v213
    dd 0xd76d0047, 0x0203cfe6    ; 016e4: v_cvt_pk_bf16_f32 v71, v230, v231
    dd 0xd76d0048, 0x0203d3e8    ; 016ec: v_cvt_pk_bf16_f32 v72, v232, v233
    dd 0xd76d0049, 0x0203d7ea    ; 016f4: v_cvt_pk_bf16_f32 v73, v234, v235
    dd 0xd76d004a, 0x020295ee    ; 016fc: v_cvt_pk_bf16_f32 v74, v238, v74
    dd 0xd76d0042, 0x0203e1ef    ; 01704: v_cvt_pk_bf16_f32 v66, v239, v240
    dd 0xbf860040    ; 0170c: s_set_vgpr_msb 64
    dd 0x7ee803d6    ; 01710: v_mov_b32_e32 v116 /*v372*/, v214
    dd 0xbf864000    ; 01714: s_set_vgpr_msb 0x4000
    dd 0xbf860001    ; 01718: s_set_vgpr_msb 1
    dd 0xd760001f, 0x02010100    ; 0171c: v_readlane_b32 s31, v0 /*v256*/, 0
    dd 0xbf860100    ; 01724: s_set_vgpr_msb 0x100
    dd 0xbfc60000    ; 01728: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 0172c: s_barrier_signal -1
    dd 0xcc620022, 0x1c8a956a    ; 01730: v_wmma_f32_16x16x32_bf16 v[34:41], v[106:113], v[74:81], v[34:41]
    dd 0xbf860005    ; 01738: s_set_vgpr_msb 5
    dd 0x07a4e501    ; 0173c: v_add_f32_e32 v210, v1 /*v257*/, v114 /*v370*/
    dd 0xbf860500    ; 01740: s_set_vgpr_msb 0x500
    dd 0xcc62002a, 0x1caa9562    ; 01744: v_wmma_f32_16x16x32_bf16 v[42:49], v[98:105], v[74:81], v[42:49]
    dd 0xbf94ffff    ; 0174c: s_barrier_wait 0xffff
    dd 0xcc620032, 0x1cca9552    ; 01750: v_wmma_f32_16x16x32_bf16 v[50:57], v[82:89], v[74:81], v[50:57]
    dd 0xcc62003a, 0x1cea955a    ; 01758: v_wmma_f32_16x16x32_bf16 v[58:65], v[90:97], v[74:81], v[58:65]
    dd 0xcc620002, 0x1c0a9572    ; 01760: v_wmma_f32_16x16x32_bf16 v[2:9], v[114:121], v[74:81], v[2:9]
    dd 0xcc62000a, 0x1c2a957a    ; 01768: v_wmma_f32_16x16x32_bf16 v[10:17], v[122:129], v[74:81], v[10:17]
    dd 0xcc620012, 0x1c4a9582    ; 01770: v_wmma_f32_16x16x32_bf16 v[18:25], v[130:137], v[74:81], v[18:25]
    dd 0xcc62001a, 0x1c6a958a    ; 01778: v_wmma_f32_16x16x32_bf16 v[26:33], v[138:145], v[74:81], v[26:33]
    dd 0xcc620022, 0x1c8a8592    ; 01780: v_wmma_f32_16x16x32_bf16 v[34:41], v[146:153], v[66:73], v[34:41]
    dd 0xcc62002a, 0x1caa859a    ; 01788: v_wmma_f32_16x16x32_bf16 v[42:49], v[154:161], v[66:73], v[42:49]
    dd 0xcc620032, 0x1cca85a2    ; 01790: v_wmma_f32_16x16x32_bf16 v[50:57], v[162:169], v[66:73], v[50:57]
    dd 0xcc62003a, 0x1cea85aa    ; 01798: v_wmma_f32_16x16x32_bf16 v[58:65], v[170:177], v[66:73], v[58:65]
    dd 0xcc620002, 0x1c0a85b2    ; 017a0: v_wmma_f32_16x16x32_bf16 v[2:9], v[178:185], v[66:73], v[2:9]
    dd 0xcc62000a, 0x1c2a85ba    ; 017a8: v_wmma_f32_16x16x32_bf16 v[10:17], v[186:193], v[66:73], v[10:17]
    dd 0xcc620012, 0x1c4a85c2    ; 017b0: v_wmma_f32_16x16x32_bf16 v[18:25], v[194:201], v[66:73], v[18:25]
    dd 0xcc62001a, 0x1c6a85ca    ; 017b8: v_wmma_f32_16x16x32_bf16 v[26:33], v[202:209], v[66:73], v[26:33]
    dd 0xbfcb0000    ; 017c0: s_wait_tensorcnt 0x0
    dd 0xcf451082, 0x00010084, 0x00000001    ; 017c4: v_dual_lshlrev_b32 v1, 2, v1 :: v_dual_lshlrev_b32 v0, 4, v0
    dd 0xbfc00000    ; 017d0: s_wait_loadcnt 0x0
    dd 0x7e000000    ; 017d4: v_nop
    dd 0x7e000000    ; 017d8: v_nop
    dd 0x7e000000    ; 017dc: v_nop
    dd 0x1087feff, 0x3fb8aa3b    ; 017e0: v_mul_f32_e32 v67, 0x3fb8aa3b, v255
    dd 0xbf850001    ; 017e8: s_clause 0x1
    dd 0xf410411f, 0xf80000a0    ; 017ec: s_load_b128 s[4:7], s[62:63], 0xa0 nv
    dd 0xf410209f, 0xf80000b0    ; 017f4: s_load_b64 s[2:3], s[62:63], 0xb0 nv
    dd 0xd6570044, 0x007d7901    ; 017fc: v_and_or_b32 v68, v1, 60, s31
    dd 0x368402c0    ; 01804: v_and_b32_e32 v66, 64, v1
    dd 0xd5010001, 0x0109ff43, 0xff800000    ; 01808: v_cndmask_b32_e64 v1, v67, 0xff800000, s66
    dd 0xb00000f0    ; 01814: s_movk_i32 s0, 0xf0
    dd 0x8408871f    ; 01818: s_lshl_b32 s8, s31, 7
    dd 0xd6570000, 0x03fc0100, 0x00023200    ; 0181c: v_and_or_b32 v0, v0, s0, 0x23200
    dd 0xd6560043, 0x03fd0544, 0x00023200    ; 01828: v_lshl_or_b32 v67, v68, 2, 0x23200
    dd 0xbf860001    ; 01834: s_set_vgpr_msb 1
    dd 0xcf292174, 0x00010008, 0x44544245    ; 01838: v_dual_max_num_f32 v69, v116 /*v372*/, v1 :: v_dual_bitop2_b32 v68, s8, v66 bitop3:0x54
    dd 0xbf880f9f    ; 01844: s_wait_alu depctr_va_vdst(0)
    dd 0xbf860100    ; 01848: s_set_vgpr_msb 0x100
    dd 0xd8340000, 0x0000d243    ; 0184c: ds_store_b32 v67, v210
    dd 0xbf88ff83    ; 01854: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf860001    ; 01858: s_set_vgpr_msb 1
    dd 0x08868b74    ; 0185c: v_sub_f32_e32 v67, v116 /*v372*/, v69
    dd 0xbf860100    ; 01860: s_set_vgpr_msb 0x100
    dd 0x08028b01    ; 01864: v_sub_f32_e32 v1, v1, v69
    dd 0xd44a0000, 0x020288ff, 0x000001c0    ; 01868: v_cmp_eq_u32_e64 s0, 0x1c0, v68
    dd 0xbf870003    ; 01874: s_delay_alu instid0(VALU_DEP_3)
    dd 0x7e864b43    ; 01878: v_exp_f32_e32 v67, v67
    dd 0xbfc70000    ; 0187c: s_wait_kmcnt 0x0
    dd 0xa9864006    ; 01880: s_add_nc_u64 s[6:7], s[6:7], s[64:65]
    dd 0x7e024b01    ; 01884: v_exp_f32_e32 v1, v1
    dd 0xbfc60000    ; 01888: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 0188c: s_barrier_signal -1
    dd 0xbf94ffff    ; 01890: s_barrier_wait 0xffff
    dd 0xdbfc0000, 0x46000000    ; 01894: ds_load_b128 v[70:73], v0
    dd 0xbfc60000    ; 0189c: s_wait_dscnt 0x0
    dd 0xc9088f46, 0x00449348    ; 018a0: v_dual_add_f32 v0, v70, v71 :: v_dual_add_f32 v69, v72, v73
    dd 0xbf88ff83    ; 018a8: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870091    ; 018ac: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06008b00    ; 018b0: v_add_f32_e32 v0, v0, v69
    dd 0x56020143    ; 018b4: v_fmac_f32_e32 v1, v67, v0
    dd 0xbf870131    ; 018b8: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0xd4110001, 0x02020280    ; 018bc: v_cmp_lt_f32_e64 s1, 0, v1
    dd 0xd6fc7c00, 0x050e0301    ; 018c4: v_div_scale_f32 v0, null, v1, v1, v67
    dd 0xd6fc6a45, 0x050e0343    ; 018cc: v_div_scale_f32 v69, vcc_lo, v67, v1, v67
    dd 0x7e8c5500    ; 018d4: v_rcp_f32_e32 v70, v0
    dd 0x7e000000    ; 018d8: v_nop
    dd 0xbf870095    ; 018dc: s_delay_alu instid0(TRANS32_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6130047, 0x23ca8d00    ; 018e0: v_fma_f32 v71, -v0, v70, 1.0
    dd 0x568c8d47    ; 018e8: v_fmac_f32_e32 v70, v71, v70
    dd 0xbf870091    ; 018ec: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x108e8d45    ; 018f0: v_mul_f32_e32 v71, v69, v70
    dd 0xd6130048, 0x25168f00    ; 018f4: v_fma_f32 v72, -v0, v71, v69
    dd 0xbf870091    ; 018fc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x568e8d48    ; 01900: v_fmac_f32_e32 v71, v72, v70
    dd 0xd6130000, 0x25168f00    ; 01904: v_fma_f32 v0, -v0, v71, v69
    dd 0xbf870091    ; 0190c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6370000, 0x051e8d00    ; 01910: v_div_fmas_f32 v0, v0, v70, v71
    dd 0xd6270000, 0x050e0300    ; 01918: v_div_fixup_f32 v0, v0, v1, v67
    dd 0xbf870091    ; 01920: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010000, 0x00060080    ; 01924: v_cndmask_b32_e64 v0, 0, v0, s1
    dd 0xc8c60122, 0x01220123    ; 0192c: v_dual_mul_f32 v1, v34, v0 :: v_dual_mul_f32 v34, v35, v0
    dd 0xc8c60124, 0x23240125    ; 01934: v_dual_mul_f32 v35, v36, v0 :: v_dual_mul_f32 v36, v37, v0
    dd 0xc8c60126, 0x25260127    ; 0193c: v_dual_mul_f32 v37, v38, v0 :: v_dual_mul_f32 v38, v39, v0
    dd 0xc8c60128, 0x27280129    ; 01944: v_dual_mul_f32 v39, v40, v0 :: v_dual_mul_f32 v40, v41, v0
    dd 0xc8c6012a, 0x292a012b    ; 0194c: v_dual_mul_f32 v41, v42, v0 :: v_dual_mul_f32 v42, v43, v0
    dd 0xc8c6012c, 0x2b2c012d    ; 01954: v_dual_mul_f32 v43, v44, v0 :: v_dual_mul_f32 v44, v45, v0
    dd 0xc8c6012e, 0x2d2e012f    ; 0195c: v_dual_mul_f32 v45, v46, v0 :: v_dual_mul_f32 v46, v47, v0
    dd 0xc8c60130, 0x2f300131    ; 01964: v_dual_mul_f32 v47, v48, v0 :: v_dual_mul_f32 v48, v49, v0
    dd 0xc8c60132, 0x31320133    ; 0196c: v_dual_mul_f32 v49, v50, v0 :: v_dual_mul_f32 v50, v51, v0
    dd 0xc8c60134, 0x33340135    ; 01974: v_dual_mul_f32 v51, v52, v0 :: v_dual_mul_f32 v52, v53, v0
    dd 0xc8c60136, 0x35360137    ; 0197c: v_dual_mul_f32 v53, v54, v0 :: v_dual_mul_f32 v54, v55, v0
    dd 0xc8c60138, 0x37380139    ; 01984: v_dual_mul_f32 v55, v56, v0 :: v_dual_mul_f32 v56, v57, v0
    dd 0xc8c6013a, 0x393a013b    ; 0198c: v_dual_mul_f32 v57, v58, v0 :: v_dual_mul_f32 v58, v59, v0
    dd 0xc8c6013c, 0x3b3c013d    ; 01994: v_dual_mul_f32 v59, v60, v0 :: v_dual_mul_f32 v60, v61, v0
    dd 0xc8c6013e, 0x3d3e013f    ; 0199c: v_dual_mul_f32 v61, v62, v0 :: v_dual_mul_f32 v62, v63, v0
    dd 0xc8c60140, 0x3f400141    ; 019a4: v_dual_mul_f32 v63, v64, v0 :: v_dual_mul_f32 v64, v65, v0
    dd 0xbf880f9f    ; 019ac: s_wait_alu depctr_va_vdst(0)
    dd 0xd76d0022, 0x02024501    ; 019b0: v_cvt_pk_bf16_f32 v34, v1, v34
    dd 0xd76d0023, 0x02024923    ; 019b8: v_cvt_pk_bf16_f32 v35, v35, v36
    dd 0xd76d0024, 0x02024d25    ; 019c0: v_cvt_pk_bf16_f32 v36, v37, v38
    dd 0xd76d0025, 0x02025127    ; 019c8: v_cvt_pk_bf16_f32 v37, v39, v40
    dd 0xd76d0026, 0x02025529    ; 019d0: v_cvt_pk_bf16_f32 v38, v41, v42
    dd 0xd76d0027, 0x0202592b    ; 019d8: v_cvt_pk_bf16_f32 v39, v43, v44
    dd 0xd76d0028, 0x02025d2d    ; 019e0: v_cvt_pk_bf16_f32 v40, v45, v46
    dd 0xd76d0029, 0x0202612f    ; 019e8: v_cvt_pk_bf16_f32 v41, v47, v48
    dd 0xd76d002a, 0x02026531    ; 019f0: v_cvt_pk_bf16_f32 v42, v49, v50
    dd 0xd76d002b, 0x02026933    ; 019f8: v_cvt_pk_bf16_f32 v43, v51, v52
    dd 0xd76d002c, 0x02026d35    ; 01a00: v_cvt_pk_bf16_f32 v44, v53, v54
    dd 0xd76d002d, 0x02027137    ; 01a08: v_cvt_pk_bf16_f32 v45, v55, v56
    dd 0xd76d002e, 0x02027539    ; 01a10: v_cvt_pk_bf16_f32 v46, v57, v58
    dd 0xd76d002f, 0x0202793b    ; 01a18: v_cvt_pk_bf16_f32 v47, v59, v60
    dd 0xd76d0030, 0x02027d3d    ; 01a20: v_cvt_pk_bf16_f32 v48, v61, v62
    dd 0xd76d0031, 0x0202813f    ; 01a28: v_cvt_pk_bf16_f32 v49, v63, v64
    dd 0xbe812000    ; 01a30: s_and_saveexec_b32 s1, s0
    dd 0xbfa500fa    ; 01a34: s_cbranch_execz 250
    dd 0x7eae0280    ; 01a38: v_mov_b32_e32 v87, 0
    dd 0xbf880f9f    ; 01a3c: s_wait_alu depctr_va_vdst(0)
    dd 0xee050006, 0x00000056, 0x00000057    ; 01a40: global_load_b32 v86, v87, s[6:7]
    dd 0xbfc00000    ; 01a4c: s_wait_loadcnt 0x0
    dd 0x3e64ac88    ; 01a50: v_lshlrev_b64_e32 v[50:51], 8, v[86:87]
    dd 0xbf870001    ; 01a54: s_delay_alu instid0(VALU_DEP_1)
    dd 0x50b06404    ; 01a58: v_add_nc_u64_e32 v[88:89], s[4:5], v[50:51]
    dd 0xbf880f9f    ; 01a5c: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850007    ; 01a60: s_clause 0x7
    dd 0xee05c07c, 0x00000032, 0x00000058    ; 01a64: global_load_b128 v[50:53], v[88:89], off
    dd 0xee05c07c, 0x00000036, 0x00001058    ; 01a70: global_load_b128 v[54:57], v[88:89], off offset:16
    dd 0xee05c07c, 0x0000003a, 0x00002058    ; 01a7c: global_load_b128 v[58:61], v[88:89], off offset:32
    dd 0xee05c07c, 0x0000003e, 0x00003058    ; 01a88: global_load_b128 v[62:65], v[88:89], off offset:48
    dd 0xee05c07c, 0x00000046, 0x00004058    ; 01a94: global_load_b128 v[70:73], v[88:89], off offset:64
    dd 0xee05c07c, 0x0000004a, 0x00005058    ; 01aa0: global_load_b128 v[74:77], v[88:89], off offset:80
    dd 0xee05c07c, 0x0000004e, 0x00006058    ; 01aac: global_load_b128 v[78:81], v[88:89], off offset:96
    dd 0xee05c07c, 0x00000052, 0x00007058    ; 01ab8: global_load_b128 v[82:85], v[88:89], off offset:112
    dd 0xbfc00007    ; 01ac4: s_wait_loadcnt 0x7
    dd 0xcc3d0001, 0x8a026522    ; 01ac8: v_fma_mix_f32_bf16 v1, v34, v50, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d0843, 0x8a026722    ; 01ad0: v_fma_mix_f32_bf16 v67, v34, v51, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d0832, 0x8a026522    ; 01ad8: v_fma_mix_f32_bf16 v50, v34, v50, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d0022, 0x8a026722    ; 01ae0: v_fma_mix_f32_bf16 v34, v34, v51, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d0033, 0x8a026923    ; 01ae8: v_fma_mix_f32_bf16 v51, v35, v52, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d0845, 0x8a026b23    ; 01af0: v_fma_mix_f32_bf16 v69, v35, v53, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d0834, 0x8a026923    ; 01af8: v_fma_mix_f32_bf16 v52, v35, v52, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d0035, 0x8a026b23    ; 01b00: v_fma_mix_f32_bf16 v53, v35, v53, neg(0) op_sel_hi:[1,0,0]
    dd 0xbfc00006    ; 01b08: s_wait_loadcnt 0x6
    dd 0xcc3d005a, 0x8a026d24    ; 01b0c: v_fma_mix_f32_bf16 v90, v36, v54, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d085b, 0x8a026f24    ; 01b14: v_fma_mix_f32_bf16 v91, v36, v55, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d0836, 0x8a026d24    ; 01b1c: v_fma_mix_f32_bf16 v54, v36, v54, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d0037, 0x8a026f24    ; 01b24: v_fma_mix_f32_bf16 v55, v36, v55, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d005c, 0x8a027125    ; 01b2c: v_fma_mix_f32_bf16 v92, v37, v56, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d085d, 0x8a027325    ; 01b34: v_fma_mix_f32_bf16 v93, v37, v57, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d0838, 0x8a027125    ; 01b3c: v_fma_mix_f32_bf16 v56, v37, v56, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d0039, 0x8a027325    ; 01b44: v_fma_mix_f32_bf16 v57, v37, v57, neg(0) op_sel_hi:[1,0,0]
    dd 0xbfc00005    ; 01b4c: s_wait_loadcnt 0x5
    dd 0xcc3d005e, 0x8a027526    ; 01b50: v_fma_mix_f32_bf16 v94, v38, v58, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d085f, 0x8a027726    ; 01b58: v_fma_mix_f32_bf16 v95, v38, v59, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d083a, 0x8a027526    ; 01b60: v_fma_mix_f32_bf16 v58, v38, v58, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d003b, 0x8a027726    ; 01b68: v_fma_mix_f32_bf16 v59, v38, v59, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d0060, 0x8a027927    ; 01b70: v_fma_mix_f32_bf16 v96, v39, v60, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d0861, 0x8a027b27    ; 01b78: v_fma_mix_f32_bf16 v97, v39, v61, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d083c, 0x8a027927    ; 01b80: v_fma_mix_f32_bf16 v60, v39, v60, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d003d, 0x8a027b27    ; 01b88: v_fma_mix_f32_bf16 v61, v39, v61, neg(0) op_sel_hi:[1,0,0]
    dd 0xbfc00004    ; 01b90: s_wait_loadcnt 0x4
    dd 0xcc3d0062, 0x8a027d28    ; 01b94: v_fma_mix_f32_bf16 v98, v40, v62, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d0863, 0x8a027f28    ; 01b9c: v_fma_mix_f32_bf16 v99, v40, v63, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d083e, 0x8a027d28    ; 01ba4: v_fma_mix_f32_bf16 v62, v40, v62, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d003f, 0x8a027f28    ; 01bac: v_fma_mix_f32_bf16 v63, v40, v63, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d0064, 0x8a028129    ; 01bb4: v_fma_mix_f32_bf16 v100, v41, v64, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d0865, 0x8a028329    ; 01bbc: v_fma_mix_f32_bf16 v101, v41, v65, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d0840, 0x8a028129    ; 01bc4: v_fma_mix_f32_bf16 v64, v41, v64, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d0041, 0x8a028329    ; 01bcc: v_fma_mix_f32_bf16 v65, v41, v65, neg(0) op_sel_hi:[1,0,0]
    dd 0xbfc00003    ; 01bd4: s_wait_loadcnt 0x3
    dd 0xcc3d0066, 0x8a028d2a    ; 01bd8: v_fma_mix_f32_bf16 v102, v42, v70, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d0867, 0x8a028f2a    ; 01be0: v_fma_mix_f32_bf16 v103, v42, v71, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d0846, 0x8a028d2a    ; 01be8: v_fma_mix_f32_bf16 v70, v42, v70, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d0047, 0x8a028f2a    ; 01bf0: v_fma_mix_f32_bf16 v71, v42, v71, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d0068, 0x8a02912b    ; 01bf8: v_fma_mix_f32_bf16 v104, v43, v72, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d0869, 0x8a02932b    ; 01c00: v_fma_mix_f32_bf16 v105, v43, v73, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d0848, 0x8a02912b    ; 01c08: v_fma_mix_f32_bf16 v72, v43, v72, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d0049, 0x8a02932b    ; 01c10: v_fma_mix_f32_bf16 v73, v43, v73, neg(0) op_sel_hi:[1,0,0]
    dd 0xbfc00002    ; 01c18: s_wait_loadcnt 0x2
    dd 0xcc3d006a, 0x8a02952c    ; 01c1c: v_fma_mix_f32_bf16 v106, v44, v74, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d086b, 0x8a02972c    ; 01c24: v_fma_mix_f32_bf16 v107, v44, v75, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d084a, 0x8a02952c    ; 01c2c: v_fma_mix_f32_bf16 v74, v44, v74, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d004b, 0x8a02972c    ; 01c34: v_fma_mix_f32_bf16 v75, v44, v75, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d006c, 0x8a02992d    ; 01c3c: v_fma_mix_f32_bf16 v108, v45, v76, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d086d, 0x8a029b2d    ; 01c44: v_fma_mix_f32_bf16 v109, v45, v77, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d084c, 0x8a02992d    ; 01c4c: v_fma_mix_f32_bf16 v76, v45, v76, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d004d, 0x8a029b2d    ; 01c54: v_fma_mix_f32_bf16 v77, v45, v77, neg(0) op_sel_hi:[1,0,0]
    dd 0xbfc00001    ; 01c5c: s_wait_loadcnt 0x1
    dd 0xcc3d006e, 0x8a029d2e    ; 01c60: v_fma_mix_f32_bf16 v110, v46, v78, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d086f, 0x8a029f2e    ; 01c68: v_fma_mix_f32_bf16 v111, v46, v79, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d084e, 0x8a029d2e    ; 01c70: v_fma_mix_f32_bf16 v78, v46, v78, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d004f, 0x8a029f2e    ; 01c78: v_fma_mix_f32_bf16 v79, v46, v79, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d0070, 0x8a02a12f    ; 01c80: v_fma_mix_f32_bf16 v112, v47, v80, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d0871, 0x8a02a32f    ; 01c88: v_fma_mix_f32_bf16 v113, v47, v81, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d0850, 0x8a02a12f    ; 01c90: v_fma_mix_f32_bf16 v80, v47, v80, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d0051, 0x8a02a32f    ; 01c98: v_fma_mix_f32_bf16 v81, v47, v81, neg(0) op_sel_hi:[1,0,0]
    dd 0xbfc00000    ; 01ca0: s_wait_loadcnt 0x0
    dd 0xcc3d0072, 0x8a02a530    ; 01ca4: v_fma_mix_f32_bf16 v114, v48, v82, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d0873, 0x8a02a730    ; 01cac: v_fma_mix_f32_bf16 v115, v48, v83, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d0852, 0x8a02a530    ; 01cb4: v_fma_mix_f32_bf16 v82, v48, v82, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d0053, 0x8a02a730    ; 01cbc: v_fma_mix_f32_bf16 v83, v48, v83, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d0074, 0x8a02a931    ; 01cc4: v_fma_mix_f32_bf16 v116, v49, v84, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d0875, 0x8a02ab31    ; 01ccc: v_fma_mix_f32_bf16 v117, v49, v85, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d0854, 0x8a02a931    ; 01cd4: v_fma_mix_f32_bf16 v84, v49, v84, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d0055, 0x8a02ab31    ; 01cdc: v_fma_mix_f32_bf16 v85, v49, v85, neg(0) op_sel_hi:[1,0,0]
    dd 0xc90a8701, 0x01224532    ; 01ce4: v_dual_add_f32 v1, v1, v67 :: v_dual_sub_f32 v34, v50, v34
    dd 0x06468b33    ; 01cec: v_add_f32_e32 v35, v51, v69
    dd 0xc9486b34, 0x2424b75a    ; 01cf0: v_dual_sub_f32 v36, v52, v53 :: v_dual_add_f32 v37, v90, v91
    dd 0xc9486f36, 0x2626bb5c    ; 01cf8: v_dual_sub_f32 v38, v54, v55 :: v_dual_add_f32 v39, v92, v93
    dd 0xc9487338, 0x2828bf5e    ; 01d00: v_dual_sub_f32 v40, v56, v57 :: v_dual_add_f32 v41, v94, v95
    dd 0xc948773a, 0x2a2ac360    ; 01d08: v_dual_sub_f32 v42, v58, v59 :: v_dual_add_f32 v43, v96, v97
    dd 0xc9487b3c, 0x2c2cc762    ; 01d10: v_dual_sub_f32 v44, v60, v61 :: v_dual_add_f32 v45, v98, v99
    dd 0xc9487f3e, 0x2e2ecb64    ; 01d18: v_dual_sub_f32 v46, v62, v63 :: v_dual_add_f32 v47, v100, v101
    dd 0xc9488340, 0x3030cf66    ; 01d20: v_dual_sub_f32 v48, v64, v65 :: v_dual_add_f32 v49, v102, v103
    dd 0xc9488f46, 0x3232d368    ; 01d28: v_dual_sub_f32 v50, v70, v71 :: v_dual_add_f32 v51, v104, v105
    dd 0xc9489348, 0x3434d76a    ; 01d30: v_dual_sub_f32 v52, v72, v73 :: v_dual_add_f32 v53, v106, v107
    dd 0xc948974a, 0x3636db6c    ; 01d38: v_dual_sub_f32 v54, v74, v75 :: v_dual_add_f32 v55, v108, v109
    dd 0xc9489b4c, 0x3838df6e    ; 01d40: v_dual_sub_f32 v56, v76, v77 :: v_dual_add_f32 v57, v110, v111
    dd 0xc9489f4e, 0x3a3ae370    ; 01d48: v_dual_sub_f32 v58, v78, v79 :: v_dual_add_f32 v59, v112, v113
    dd 0xc948a350, 0x3c3ce772    ; 01d50: v_dual_sub_f32 v60, v80, v81 :: v_dual_add_f32 v61, v114, v115
    dd 0xc948a752, 0x3e3eeb74    ; 01d58: v_dual_sub_f32 v62, v82, v83 :: v_dual_add_f32 v63, v116, v117
    dd 0x0880ab54    ; 01d60: v_sub_f32_e32 v64, v84, v85
    dd 0xbf88ef9f    ; 01d64: s_wait_alu depctr_va_vdst(14)
    dd 0xd76d0022, 0x02024501    ; 01d68: v_cvt_pk_bf16_f32 v34, v1, v34
    dd 0xd76d0023, 0x02024923    ; 01d70: v_cvt_pk_bf16_f32 v35, v35, v36
    dd 0xbf88df9f    ; 01d78: s_wait_alu depctr_va_vdst(13)
    dd 0xd76d0024, 0x02024d25    ; 01d7c: v_cvt_pk_bf16_f32 v36, v37, v38
    dd 0xbf88cf9f    ; 01d84: s_wait_alu depctr_va_vdst(12)
    dd 0xd76d0025, 0x02025127    ; 01d88: v_cvt_pk_bf16_f32 v37, v39, v40
    dd 0xbf88bf9f    ; 01d90: s_wait_alu depctr_va_vdst(11)
    dd 0xd76d0026, 0x02025529    ; 01d94: v_cvt_pk_bf16_f32 v38, v41, v42
    dd 0xbf88af9f    ; 01d9c: s_wait_alu depctr_va_vdst(10)
    dd 0xd76d0027, 0x0202592b    ; 01da0: v_cvt_pk_bf16_f32 v39, v43, v44
    dd 0xbf889f9f    ; 01da8: s_wait_alu depctr_va_vdst(9)
    dd 0xd76d0028, 0x02025d2d    ; 01dac: v_cvt_pk_bf16_f32 v40, v45, v46
    dd 0xbf888f9f    ; 01db4: s_wait_alu depctr_va_vdst(8)
    dd 0xd76d0029, 0x0202612f    ; 01db8: v_cvt_pk_bf16_f32 v41, v47, v48
    dd 0xbf887f9f    ; 01dc0: s_wait_alu depctr_va_vdst(7)
    dd 0xd76d002a, 0x02026531    ; 01dc4: v_cvt_pk_bf16_f32 v42, v49, v50
    dd 0xbf886f9f    ; 01dcc: s_wait_alu depctr_va_vdst(6)
    dd 0xd76d002b, 0x02026933    ; 01dd0: v_cvt_pk_bf16_f32 v43, v51, v52
    dd 0xbf885f9f    ; 01dd8: s_wait_alu depctr_va_vdst(5)
    dd 0xd76d002c, 0x02026d35    ; 01ddc: v_cvt_pk_bf16_f32 v44, v53, v54
    dd 0xbf884f9f    ; 01de4: s_wait_alu depctr_va_vdst(4)
    dd 0xd76d002d, 0x02027137    ; 01de8: v_cvt_pk_bf16_f32 v45, v55, v56
    dd 0xbf883f9f    ; 01df0: s_wait_alu depctr_va_vdst(3)
    dd 0xd76d002e, 0x02027539    ; 01df4: v_cvt_pk_bf16_f32 v46, v57, v58
    dd 0xbf882f9f    ; 01dfc: s_wait_alu depctr_va_vdst(2)
    dd 0xd76d002f, 0x0202793b    ; 01e00: v_cvt_pk_bf16_f32 v47, v59, v60
    dd 0xbf881f9f    ; 01e08: s_wait_alu depctr_va_vdst(1)
    dd 0xd76d0030, 0x02027d3d    ; 01e0c: v_cvt_pk_bf16_f32 v48, v61, v62
    dd 0xbf880f9f    ; 01e14: s_wait_alu depctr_va_vdst(0)
    dd 0xd76d0031, 0x0202813f    ; 01e18: v_cvt_pk_bf16_f32 v49, v63, v64
    dd 0x8c7e017e    ; 01e20: s_or_b32 exec_lo, exec_lo, s1
    dd 0xc8c60102, 0x01020103    ; 01e24: v_dual_mul_f32 v1, v2, v0 :: v_dual_mul_f32 v2, v3, v0
    dd 0xc8c60104, 0x03040105    ; 01e2c: v_dual_mul_f32 v3, v4, v0 :: v_dual_mul_f32 v4, v5, v0
    dd 0xc8c60106, 0x05060107    ; 01e34: v_dual_mul_f32 v5, v6, v0 :: v_dual_mul_f32 v6, v7, v0
    dd 0xc8c60108, 0x07080109    ; 01e3c: v_dual_mul_f32 v7, v8, v0 :: v_dual_mul_f32 v8, v9, v0
    dd 0xc8c6010a, 0x090a010b    ; 01e44: v_dual_mul_f32 v9, v10, v0 :: v_dual_mul_f32 v10, v11, v0
    dd 0xc8c6010c, 0x0b0c010d    ; 01e4c: v_dual_mul_f32 v11, v12, v0 :: v_dual_mul_f32 v12, v13, v0
    dd 0xc8c6010e, 0x0d0e010f    ; 01e54: v_dual_mul_f32 v13, v14, v0 :: v_dual_mul_f32 v14, v15, v0
    dd 0xc8c60110, 0x0f320111    ; 01e5c: v_dual_mul_f32 v15, v16, v0 :: v_dual_mul_f32 v50, v17, v0
    dd 0xc8c60112, 0x33340113    ; 01e64: v_dual_mul_f32 v51, v18, v0 :: v_dual_mul_f32 v52, v19, v0
    dd 0xc8c60114, 0x14140115    ; 01e6c: v_dual_mul_f32 v20, v20, v0 :: v_dual_mul_f32 v21, v21, v0
    dd 0xc8c60116, 0x16160117    ; 01e74: v_dual_mul_f32 v22, v22, v0 :: v_dual_mul_f32 v23, v23, v0
    dd 0xc8c60118, 0x18180119    ; 01e7c: v_dual_mul_f32 v24, v24, v0 :: v_dual_mul_f32 v25, v25, v0
    dd 0xc8c6011a, 0x1a1a011b    ; 01e84: v_dual_mul_f32 v26, v26, v0 :: v_dual_mul_f32 v27, v27, v0
    dd 0xc8c6011c, 0x1c1c011d    ; 01e8c: v_dual_mul_f32 v28, v28, v0 :: v_dual_mul_f32 v29, v29, v0
    dd 0xc8c6011e, 0x1e1e011f    ; 01e94: v_dual_mul_f32 v30, v30, v0 :: v_dual_mul_f32 v31, v31, v0
    dd 0xc8c60120, 0x20200121    ; 01e9c: v_dual_mul_f32 v32, v32, v0 :: v_dual_mul_f32 v33, v33, v0
    dd 0xca220080, 0x1111fc89    ; 01ea4: v_dual_mov_b32 v17, 0 :: v_dual_lshlrev_b32 v16, 9, v254
    dd 0x360044ff, 0x7fff7fff    ; 01eac: v_and_b32_e32 v0, 0x7fff7fff, v34
    dd 0x362446ff, 0x7fff7fff    ; 01eb4: v_and_b32_e32 v18, 0x7fff7fff, v35
    dd 0x362648ff, 0x7fff7fff    ; 01ebc: v_and_b32_e32 v19, 0x7fff7fff, v36
    dd 0x366a4aff, 0x7fff7fff    ; 01ec4: v_and_b32_e32 v53, 0x7fff7fff, v37
    dd 0x366c4cff, 0x7fff7fff    ; 01ecc: v_and_b32_e32 v54, 0x7fff7fff, v38
    dd 0x366e4eff, 0x7fff7fff    ; 01ed4: v_and_b32_e32 v55, 0x7fff7fff, v39
    dd 0x367050ff, 0x7fff7fff    ; 01edc: v_and_b32_e32 v56, 0x7fff7fff, v40
    dd 0x367252ff, 0x7fff7fff    ; 01ee4: v_and_b32_e32 v57, 0x7fff7fff, v41
    dd 0x367454ff, 0x7fff7fff    ; 01eec: v_and_b32_e32 v58, 0x7fff7fff, v42
    dd 0x367656ff, 0x7fff7fff    ; 01ef4: v_and_b32_e32 v59, 0x7fff7fff, v43
    dd 0x367858ff, 0x7fff7fff    ; 01efc: v_and_b32_e32 v60, 0x7fff7fff, v44
    dd 0x367a5aff, 0x7fff7fff    ; 01f04: v_and_b32_e32 v61, 0x7fff7fff, v45
    dd 0x367c5cff, 0x7fff7fff    ; 01f0c: v_and_b32_e32 v62, 0x7fff7fff, v46
    dd 0x367e5eff, 0x7fff7fff    ; 01f14: v_and_b32_e32 v63, 0x7fff7fff, v47
    dd 0x368060ff, 0x7fff7fff    ; 01f1c: v_and_b32_e32 v64, 0x7fff7fff, v48
    dd 0x368262ff, 0x7fff7fff    ; 01f24: v_and_b32_e32 v65, 0x7fff7fff, v49
    dd 0xcc0c4000, 0x1a022500    ; 01f2c: v_pk_max_u16 v0, v0, v18
    dd 0x848a8d3c    ; 01f34: s_lshl_b64 s[10:11], s[60:61], 13
    dd 0xbe890080    ; 01f38: s_mov_b32 s9, 0
    dd 0xa98a0a12    ; 01f3c: s_add_nc_u64 s[10:11], s[18:19], s[10:11]
    dd 0x7e860311    ; 01f40: v_mov_b32_e32 v67, v17
    dd 0xcc304035, 0x1cd62700    ; 01f44: v_pk_max3_u16 v53, v0, v19, v53
    dd 0xa988080a    ; 01f4c: s_add_nc_u64 s[8:9], s[10:11], s[8:9]
    dd 0xbf880f9f    ; 01f50: s_wait_alu depctr_va_vdst(0)
    dd 0xd76d0000, 0x02020501    ; 01f54: v_cvt_pk_bf16_f32 v0, v1, v2
    dd 0x50242008    ; 01f5c: v_add_nc_u64_e32 v[18:19], s[8:9], v[16:17]
    dd 0xd76d0001, 0x02020903    ; 01f60: v_cvt_pk_bf16_f32 v1, v3, v4
    dd 0xcc304010, 0x1cde6d35    ; 01f68: v_pk_max3_u16 v16, v53, v54, v55
    dd 0xd76d0002, 0x02020d05    ; 01f70: v_cvt_pk_bf16_f32 v2, v5, v6
    dd 0xd76d0003, 0x02021107    ; 01f78: v_cvt_pk_bf16_f32 v3, v7, v8
    dd 0xd76d0004, 0x02021509    ; 01f80: v_cvt_pk_bf16_f32 v4, v9, v10
    dd 0x50248512    ; 01f88: v_add_nc_u64_e32 v[18:19], v[18:19], v[66:67]
    dd 0xcc304009, 0x1ce67110    ; 01f8c: v_pk_max3_u16 v9, v16, v56, v57
    dd 0xd76d0005, 0x0202190b    ; 01f94: v_cvt_pk_bf16_f32 v5, v11, v12
    dd 0xd76d0006, 0x02021d0d    ; 01f9c: v_cvt_pk_bf16_f32 v6, v13, v14
    dd 0xd76d0007, 0x0202650f    ; 01fa4: v_cvt_pk_bf16_f32 v7, v15, v50
    dd 0xd76d0008, 0x02026933    ; 01fac: v_cvt_pk_bf16_f32 v8, v51, v52
    dd 0xcc30400d, 0x1cee7509    ; 01fb4: v_pk_max3_u16 v13, v9, v58, v59
    dd 0xbf880f9f    ; 01fbc: s_wait_alu depctr_va_vdst(0)
    dd 0xd76d0009, 0x02022b14    ; 01fc0: v_cvt_pk_bf16_f32 v9, v20, v21
    dd 0xd76d000a, 0x02022f16    ; 01fc8: v_cvt_pk_bf16_f32 v10, v22, v23
    dd 0xd76d000b, 0x02023318    ; 01fd0: v_cvt_pk_bf16_f32 v11, v24, v25
    dd 0xd76d000c, 0x0202371a    ; 01fd8: v_cvt_pk_bf16_f32 v12, v26, v27
    dd 0xcc304010, 0x1cf6790d    ; 01fe0: v_pk_max3_u16 v16, v13, v60, v61
    dd 0xbf880f9f    ; 01fe8: s_wait_alu depctr_va_vdst(0)
    dd 0xd76d000d, 0x02023b1c    ; 01fec: v_cvt_pk_bf16_f32 v13, v28, v29
    dd 0xd76d000e, 0x02023f1e    ; 01ff4: v_cvt_pk_bf16_f32 v14, v30, v31
    dd 0xd76d000f, 0x02024320    ; 01ffc: v_cvt_pk_bf16_f32 v15, v32, v33
    dd 0xcc304010, 0x1cfe7d10    ; 02004: v_pk_max3_u16 v16, v16, v62, v63
    dd 0xbf870091    ; 0200c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcc304010, 0x1d068110    ; 02010: v_pk_max3_u16 v16, v16, v64, v65
    dd 0xd7091010, 0x02022110    ; 02018: v_max_u16 v16.l, v16.l, v16.h op_sel:[0,1,0]
    dd 0xbf870091    ; 02020: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x7e20d710    ; 02024: v_cvt_u32_u16_e32 v16, v16.l
    dd 0x4a20209f    ; 02028: v_add_nc_u32_e32 v16, 31, v16
    dd 0xbf870091    ; 0202c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x32202087    ; 02030: v_lshrrev_b32_e32 v16, 7, v16
    dd 0x282020ff, 0x00000071    ; 02034: v_max_u32_e32 v16, 0x71, v16
    dd 0xbf870091    ; 0203c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a2820c8    ; 02040: v_add_nc_u32_e32 v20, -8, v16
    dd 0x30202897    ; 02044: v_lshlrev_b32_e32 v16, 23, v20
    dd 0xbf870001    ; 02048: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd6b40016, 0x02022122    ; 0204c: v_cvt_scalef32_pk8_fp8_bf16 v[22:23], v[34:37], v16
    dd 0xd6b40018, 0x02022126    ; 02054: v_cvt_scalef32_pk8_fp8_bf16 v[24:25], v[38:41], v16
    dd 0xd6b4001a, 0x0202212a    ; 0205c: v_cvt_scalef32_pk8_fp8_bf16 v[26:27], v[42:45], v16
    dd 0xd6b4001c, 0x0202212e    ; 02064: v_cvt_scalef32_pk8_fp8_bf16 v[28:29], v[46:49], v16
    dd 0xbf882f9f    ; 0206c: s_wait_alu depctr_va_vdst(2)
    dd 0xee07407c, 0x0b000000, 0x00000012    ; 02070: global_store_b128 v[18:19], v[22:25], off
    dd 0xbf880f9f    ; 0207c: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x0d000000, 0x00001012    ; 02080: global_store_b128 v[18:19], v[26:29], off offset:16
    dd 0xbfc50000    ; 0208c: s_wait_xcnt 0x0
    dd 0xbe812000    ; 02090: s_and_saveexec_b32 s1, s0
    dd 0xbfa500fa    ; 02094: s_cbranch_execz 250
    dd 0xee050006, 0x00000010, 0x00000011    ; 02098: global_load_b32 v16, v17, s[6:7]
    dd 0xbfc00000    ; 020a4: s_wait_loadcnt 0x0
    dd 0xbf88ff8b    ; 020a8: s_wait_alu depctr_vm_vsrc(2)
    dd 0x3e2c2088    ; 020ac: v_lshlrev_b64_e32 v[22:23], 8, v[16:17]
    dd 0xbf870001    ; 020b0: s_delay_alu instid0(VALU_DEP_1)
    dd 0x506c2c04    ; 020b4: v_add_nc_u64_e32 v[54:55], s[4:5], v[22:23]
    dd 0xbf880f9f    ; 020b8: s_wait_alu depctr_va_vdst(0)
    dd 0xee05c07c, 0x00000016, 0x00008036    ; 020bc: global_load_b128 v[22:25], v[54:55], off offset:128
    dd 0xbf88ff8b    ; 020c8: s_wait_alu depctr_vm_vsrc(2)
    dd 0xbf850006    ; 020cc: s_clause 0x6
    dd 0xee05c07c, 0x0000001a, 0x00009036    ; 020d0: global_load_b128 v[26:29], v[54:55], off offset:144
    dd 0xee05c07c, 0x0000001e, 0x0000a036    ; 020dc: global_load_b128 v[30:33], v[54:55], off offset:160
    dd 0xee05c07c, 0x00000022, 0x0000b036    ; 020e8: global_load_b128 v[34:37], v[54:55], off offset:176
    dd 0xee05c07c, 0x00000026, 0x0000c036    ; 020f4: global_load_b128 v[38:41], v[54:55], off offset:192
    dd 0xee05c07c, 0x0000002a, 0x0000d036    ; 02100: global_load_b128 v[42:45], v[54:55], off offset:208
    dd 0xee05c07c, 0x0000002e, 0x0000e036    ; 0210c: global_load_b128 v[46:49], v[54:55], off offset:224
    dd 0xee05c07c, 0x00000032, 0x0000f036    ; 02118: global_load_b128 v[50:53], v[54:55], off offset:240
    dd 0xbfc00007    ; 02124: s_wait_loadcnt 0x7
    dd 0xcc3d0010, 0x8a022d00    ; 02128: v_fma_mix_f32_bf16 v16, v0, v22, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d0815, 0x8a022f00    ; 02130: v_fma_mix_f32_bf16 v21, v0, v23, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d0816, 0x8a022d00    ; 02138: v_fma_mix_f32_bf16 v22, v0, v22, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d0017, 0x8a022f00    ; 02140: v_fma_mix_f32_bf16 v23, v0, v23, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d0038, 0x8a023101    ; 02148: v_fma_mix_f32_bf16 v56, v1, v24, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d0839, 0x8a023301    ; 02150: v_fma_mix_f32_bf16 v57, v1, v25, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d0818, 0x8a023101    ; 02158: v_fma_mix_f32_bf16 v24, v1, v24, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d0019, 0x8a023301    ; 02160: v_fma_mix_f32_bf16 v25, v1, v25, neg(0) op_sel_hi:[1,0,0]
    dd 0xbfc00006    ; 02168: s_wait_loadcnt 0x6
    dd 0xcc3d003a, 0x8a023502    ; 0216c: v_fma_mix_f32_bf16 v58, v2, v26, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d083b, 0x8a023702    ; 02174: v_fma_mix_f32_bf16 v59, v2, v27, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d081a, 0x8a023502    ; 0217c: v_fma_mix_f32_bf16 v26, v2, v26, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d001b, 0x8a023702    ; 02184: v_fma_mix_f32_bf16 v27, v2, v27, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d003c, 0x8a023903    ; 0218c: v_fma_mix_f32_bf16 v60, v3, v28, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d083d, 0x8a023b03    ; 02194: v_fma_mix_f32_bf16 v61, v3, v29, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d081c, 0x8a023903    ; 0219c: v_fma_mix_f32_bf16 v28, v3, v28, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d001d, 0x8a023b03    ; 021a4: v_fma_mix_f32_bf16 v29, v3, v29, neg(0) op_sel_hi:[1,0,0]
    dd 0xbfc00005    ; 021ac: s_wait_loadcnt 0x5
    dd 0xcc3d003e, 0x8a023d04    ; 021b0: v_fma_mix_f32_bf16 v62, v4, v30, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d083f, 0x8a023f04    ; 021b8: v_fma_mix_f32_bf16 v63, v4, v31, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d081e, 0x8a023d04    ; 021c0: v_fma_mix_f32_bf16 v30, v4, v30, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d001f, 0x8a023f04    ; 021c8: v_fma_mix_f32_bf16 v31, v4, v31, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d0040, 0x8a024105    ; 021d0: v_fma_mix_f32_bf16 v64, v5, v32, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d0841, 0x8a024305    ; 021d8: v_fma_mix_f32_bf16 v65, v5, v33, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d0820, 0x8a024105    ; 021e0: v_fma_mix_f32_bf16 v32, v5, v32, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d0021, 0x8a024305    ; 021e8: v_fma_mix_f32_bf16 v33, v5, v33, neg(0) op_sel_hi:[1,0,0]
    dd 0xbfc00004    ; 021f0: s_wait_loadcnt 0x4
    dd 0xcc3d0042, 0x8a024506    ; 021f4: v_fma_mix_f32_bf16 v66, v6, v34, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d0843, 0x8a024706    ; 021fc: v_fma_mix_f32_bf16 v67, v6, v35, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d0822, 0x8a024506    ; 02204: v_fma_mix_f32_bf16 v34, v6, v34, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d0023, 0x8a024706    ; 0220c: v_fma_mix_f32_bf16 v35, v6, v35, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d0045, 0x8a024907    ; 02214: v_fma_mix_f32_bf16 v69, v7, v36, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d0846, 0x8a024b07    ; 0221c: v_fma_mix_f32_bf16 v70, v7, v37, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d0824, 0x8a024907    ; 02224: v_fma_mix_f32_bf16 v36, v7, v36, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d0025, 0x8a024b07    ; 0222c: v_fma_mix_f32_bf16 v37, v7, v37, neg(0) op_sel_hi:[1,0,0]
    dd 0xbfc00003    ; 02234: s_wait_loadcnt 0x3
    dd 0xcc3d0047, 0x8a024d08    ; 02238: v_fma_mix_f32_bf16 v71, v8, v38, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d0848, 0x8a024f08    ; 02240: v_fma_mix_f32_bf16 v72, v8, v39, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d0826, 0x8a024d08    ; 02248: v_fma_mix_f32_bf16 v38, v8, v38, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d0027, 0x8a024f08    ; 02250: v_fma_mix_f32_bf16 v39, v8, v39, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d0049, 0x8a025109    ; 02258: v_fma_mix_f32_bf16 v73, v9, v40, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d084a, 0x8a025309    ; 02260: v_fma_mix_f32_bf16 v74, v9, v41, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d0828, 0x8a025109    ; 02268: v_fma_mix_f32_bf16 v40, v9, v40, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d0029, 0x8a025309    ; 02270: v_fma_mix_f32_bf16 v41, v9, v41, neg(0) op_sel_hi:[1,0,0]
    dd 0xbfc00002    ; 02278: s_wait_loadcnt 0x2
    dd 0xcc3d004b, 0x8a02550a    ; 0227c: v_fma_mix_f32_bf16 v75, v10, v42, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d084c, 0x8a02570a    ; 02284: v_fma_mix_f32_bf16 v76, v10, v43, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d082a, 0x8a02550a    ; 0228c: v_fma_mix_f32_bf16 v42, v10, v42, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d002b, 0x8a02570a    ; 02294: v_fma_mix_f32_bf16 v43, v10, v43, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d004d, 0x8a02590b    ; 0229c: v_fma_mix_f32_bf16 v77, v11, v44, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d084e, 0x8a025b0b    ; 022a4: v_fma_mix_f32_bf16 v78, v11, v45, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d082c, 0x8a02590b    ; 022ac: v_fma_mix_f32_bf16 v44, v11, v44, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d002d, 0x8a025b0b    ; 022b4: v_fma_mix_f32_bf16 v45, v11, v45, neg(0) op_sel_hi:[1,0,0]
    dd 0xbfc00001    ; 022bc: s_wait_loadcnt 0x1
    dd 0xcc3d004f, 0x8a025d0c    ; 022c0: v_fma_mix_f32_bf16 v79, v12, v46, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d0850, 0x8a025f0c    ; 022c8: v_fma_mix_f32_bf16 v80, v12, v47, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d082e, 0x8a025d0c    ; 022d0: v_fma_mix_f32_bf16 v46, v12, v46, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d002f, 0x8a025f0c    ; 022d8: v_fma_mix_f32_bf16 v47, v12, v47, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d0051, 0x8a02610d    ; 022e0: v_fma_mix_f32_bf16 v81, v13, v48, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d0852, 0x8a02630d    ; 022e8: v_fma_mix_f32_bf16 v82, v13, v49, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d0830, 0x8a02610d    ; 022f0: v_fma_mix_f32_bf16 v48, v13, v48, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d0031, 0x8a02630d    ; 022f8: v_fma_mix_f32_bf16 v49, v13, v49, neg(0) op_sel_hi:[1,0,0]
    dd 0xbfc00000    ; 02300: s_wait_loadcnt 0x0
    dd 0xcc3d0053, 0x8a02650e    ; 02304: v_fma_mix_f32_bf16 v83, v14, v50, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d0854, 0x8a02670e    ; 0230c: v_fma_mix_f32_bf16 v84, v14, v51, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d0832, 0x8a02650e    ; 02314: v_fma_mix_f32_bf16 v50, v14, v50, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d0033, 0x8a02670e    ; 0231c: v_fma_mix_f32_bf16 v51, v14, v51, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d0055, 0x8a02690f    ; 02324: v_fma_mix_f32_bf16 v85, v15, v52, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d0856, 0x8a026b0f    ; 0232c: v_fma_mix_f32_bf16 v86, v15, v53, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d0834, 0x8a02690f    ; 02334: v_fma_mix_f32_bf16 v52, v15, v52, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d0035, 0x8a026b0f    ; 0233c: v_fma_mix_f32_bf16 v53, v15, v53, neg(0) op_sel_hi:[1,0,0]
    dd 0xc90a2b10, 0x00002f16    ; 02344: v_dual_add_f32 v0, v16, v21 :: v_dual_sub_f32 v1, v22, v23
    dd 0x06047338    ; 0234c: v_add_f32_e32 v2, v56, v57
    dd 0xc9483318, 0x0304773a    ; 02350: v_dual_sub_f32 v3, v24, v25 :: v_dual_add_f32 v4, v58, v59
    dd 0xc948371a, 0x05067b3c    ; 02358: v_dual_sub_f32 v5, v26, v27 :: v_dual_add_f32 v6, v60, v61
    dd 0xc9483b1c, 0x07087f3e    ; 02360: v_dual_sub_f32 v7, v28, v29 :: v_dual_add_f32 v8, v62, v63
    dd 0xc9483f1e, 0x090a8340    ; 02368: v_dual_sub_f32 v9, v30, v31 :: v_dual_add_f32 v10, v64, v65
    dd 0xc9484320, 0x0b0c8742    ; 02370: v_dual_sub_f32 v11, v32, v33 :: v_dual_add_f32 v12, v66, v67
    dd 0xc9484722, 0x0d0e8d45    ; 02378: v_dual_sub_f32 v13, v34, v35 :: v_dual_add_f32 v14, v69, v70
    dd 0xc9484b24, 0x0f109147    ; 02380: v_dual_sub_f32 v15, v36, v37 :: v_dual_add_f32 v16, v71, v72
    dd 0xc9484f26, 0x15169549    ; 02388: v_dual_sub_f32 v21, v38, v39 :: v_dual_add_f32 v22, v73, v74
    dd 0xc9485328, 0x1718994b    ; 02390: v_dual_sub_f32 v23, v40, v41 :: v_dual_add_f32 v24, v75, v76
    dd 0xc948572a, 0x191a9d4d    ; 02398: v_dual_sub_f32 v25, v42, v43 :: v_dual_add_f32 v26, v77, v78
    dd 0xc9485b2c, 0x1b1ca14f    ; 023a0: v_dual_sub_f32 v27, v44, v45 :: v_dual_add_f32 v28, v79, v80
    dd 0xc9485f2e, 0x1d1ea551    ; 023a8: v_dual_sub_f32 v29, v46, v47 :: v_dual_add_f32 v30, v81, v82
    dd 0xc9486330, 0x1f20a953    ; 023b0: v_dual_sub_f32 v31, v48, v49 :: v_dual_add_f32 v32, v83, v84
    dd 0xc9486732, 0x2122ad55    ; 023b8: v_dual_sub_f32 v33, v50, v51 :: v_dual_add_f32 v34, v85, v86
    dd 0x08466b34    ; 023c0: v_sub_f32_e32 v35, v52, v53
    dd 0xbf88ef9f    ; 023c4: s_wait_alu depctr_va_vdst(14)
    dd 0xd76d0000, 0x02020300    ; 023c8: v_cvt_pk_bf16_f32 v0, v0, v1
    dd 0xd76d0001, 0x02020702    ; 023d0: v_cvt_pk_bf16_f32 v1, v2, v3
    dd 0xbf88df9f    ; 023d8: s_wait_alu depctr_va_vdst(13)
    dd 0xd76d0002, 0x02020b04    ; 023dc: v_cvt_pk_bf16_f32 v2, v4, v5
    dd 0xbf88cf9f    ; 023e4: s_wait_alu depctr_va_vdst(12)
    dd 0xd76d0003, 0x02020f06    ; 023e8: v_cvt_pk_bf16_f32 v3, v6, v7
    dd 0xbf88bf9f    ; 023f0: s_wait_alu depctr_va_vdst(11)
    dd 0xd76d0004, 0x02021308    ; 023f4: v_cvt_pk_bf16_f32 v4, v8, v9
    dd 0xbf88af9f    ; 023fc: s_wait_alu depctr_va_vdst(10)
    dd 0xd76d0005, 0x0202170a    ; 02400: v_cvt_pk_bf16_f32 v5, v10, v11
    dd 0xbf889f9f    ; 02408: s_wait_alu depctr_va_vdst(9)
    dd 0xd76d0006, 0x02021b0c    ; 0240c: v_cvt_pk_bf16_f32 v6, v12, v13
    dd 0xbf888f9f    ; 02414: s_wait_alu depctr_va_vdst(8)
    dd 0xd76d0007, 0x02021f0e    ; 02418: v_cvt_pk_bf16_f32 v7, v14, v15
    dd 0xbf887f9f    ; 02420: s_wait_alu depctr_va_vdst(7)
    dd 0xd76d0008, 0x02022b10    ; 02424: v_cvt_pk_bf16_f32 v8, v16, v21
    dd 0xbf886f9f    ; 0242c: s_wait_alu depctr_va_vdst(6)
    dd 0xd76d0009, 0x02022f16    ; 02430: v_cvt_pk_bf16_f32 v9, v22, v23
    dd 0xbf885f9f    ; 02438: s_wait_alu depctr_va_vdst(5)
    dd 0xd76d000a, 0x02023318    ; 0243c: v_cvt_pk_bf16_f32 v10, v24, v25
    dd 0xbf884f9f    ; 02444: s_wait_alu depctr_va_vdst(4)
    dd 0xd76d000b, 0x0202371a    ; 02448: v_cvt_pk_bf16_f32 v11, v26, v27
    dd 0xbf883f9f    ; 02450: s_wait_alu depctr_va_vdst(3)
    dd 0xd76d000c, 0x02023b1c    ; 02454: v_cvt_pk_bf16_f32 v12, v28, v29
    dd 0xbf882f9f    ; 0245c: s_wait_alu depctr_va_vdst(2)
    dd 0xd76d000d, 0x02023f1e    ; 02460: v_cvt_pk_bf16_f32 v13, v30, v31
    dd 0xbf881f9f    ; 02468: s_wait_alu depctr_va_vdst(1)
    dd 0xd76d000e, 0x02024320    ; 0246c: v_cvt_pk_bf16_f32 v14, v32, v33
    dd 0xbf880f9f    ; 02474: s_wait_alu depctr_va_vdst(0)
    dd 0xd76d000f, 0x02024722    ; 02478: v_cvt_pk_bf16_f32 v15, v34, v35
    dd 0xbfc50000    ; 02480: s_wait_xcnt 0x0
    dd 0x8c7e017e    ; 02484: s_or_b32 exec_lo, exec_lo, s1
    dd 0x362a00ff, 0x7fff7fff    ; 02488: v_and_b32_e32 v21, 0x7fff7fff, v0
    dd 0xbf88ff87    ; 02490: s_wait_alu depctr_vm_vsrc(1)
    dd 0x362c02ff, 0x7fff7fff    ; 02494: v_and_b32_e32 v22, 0x7fff7fff, v1
    dd 0x363004ff, 0x7fff7fff    ; 0249c: v_and_b32_e32 v24, 0x7fff7fff, v2
    dd 0x363206ff, 0x7fff7fff    ; 024a4: v_and_b32_e32 v25, 0x7fff7fff, v3
    dd 0xbf88ff83    ; 024ac: s_wait_alu depctr_vm_vsrc(0)
    dd 0x363408ff, 0x7fff7fff    ; 024b0: v_and_b32_e32 v26, 0x7fff7fff, v4
    dd 0x36360aff, 0x7fff7fff    ; 024b8: v_and_b32_e32 v27, 0x7fff7fff, v5
    dd 0x36380cff, 0x7fff7fff    ; 024c0: v_and_b32_e32 v28, 0x7fff7fff, v6
    dd 0x363a0eff, 0x7fff7fff    ; 024c8: v_and_b32_e32 v29, 0x7fff7fff, v7
    dd 0x363c10ff, 0x7fff7fff    ; 024d0: v_and_b32_e32 v30, 0x7fff7fff, v8
    dd 0x363e12ff, 0x7fff7fff    ; 024d8: v_and_b32_e32 v31, 0x7fff7fff, v9
    dd 0x364014ff, 0x7fff7fff    ; 024e0: v_and_b32_e32 v32, 0x7fff7fff, v10
    dd 0x364216ff, 0x7fff7fff    ; 024e8: v_and_b32_e32 v33, 0x7fff7fff, v11
    dd 0x364418ff, 0x7fff7fff    ; 024f0: v_and_b32_e32 v34, 0x7fff7fff, v12
    dd 0x36461aff, 0x7fff7fff    ; 024f8: v_and_b32_e32 v35, 0x7fff7fff, v13
    dd 0x36481cff, 0x7fff7fff    ; 02500: v_and_b32_e32 v36, 0x7fff7fff, v14
    dd 0xbe8000ff, 0x7fff7fff    ; 02508: s_mov_b32 s0, 0x7fff7fff
    dd 0xbf8704b9    ; 02510: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf452084, 0x00fe0000, 0x25400f10    ; 02514: v_dual_lshlrev_b32 v16, 4, v254 :: v_dual_bitop2_b32 v37, s0, v15 bitop3:0x40
    dd 0xcc0c4015, 0x1a022d15    ; 02520: v_pk_max_u16 v21, v21, v22
    dd 0x8480883c    ; 02528: s_lshl_b64 s[0:1], s[60:61], 8
    dd 0xa9800002    ; 0252c: s_add_nc_u64 s[0:1], s[2:3], s[0:1]
    dd 0xbf870482    ; 02530: s_delay_alu instid0(VALU_DEP_2) | instid1(SALU_CYCLE_1)
    dd 0x502c2000    ; 02534: v_add_nc_u64_e32 v[22:23], s[0:1], v[16:17]
    dd 0x32208885    ; 02538: v_lshrrev_b32_e32 v16, 5, v68
    dd 0xcc304015, 0x1c663115    ; 0253c: v_pk_max3_u16 v21, v21, v24, v25
    dd 0xbf870112    ; 02544: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x50302116    ; 02548: v_add_nc_u64_e32 v[24:25], v[22:23], v[16:17]
    dd 0xcc304010, 0x1c6e3515    ; 0254c: v_pk_max3_u16 v16, v21, v26, v27
    dd 0xbf870091    ; 02554: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcc304010, 0x1c763910    ; 02558: v_pk_max3_u16 v16, v16, v28, v29
    dd 0xcc304010, 0x1c7e3d10    ; 02560: v_pk_max3_u16 v16, v16, v30, v31
    dd 0xbf870091    ; 02568: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcc304010, 0x1c864110    ; 0256c: v_pk_max3_u16 v16, v16, v32, v33
    dd 0xcc304010, 0x1c8e4510    ; 02574: v_pk_max3_u16 v16, v16, v34, v35
    dd 0xbf870091    ; 0257c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcc304010, 0x1c964910    ; 02580: v_pk_max3_u16 v16, v16, v36, v37
    dd 0xd7091010, 0x02022110    ; 02588: v_max_u16 v16.l, v16.l, v16.h op_sel:[0,1,0]
    dd 0xbf870091    ; 02590: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x7e20d710    ; 02594: v_cvt_u32_u16_e32 v16, v16.l
    dd 0x4a20209f    ; 02598: v_add_nc_u32_e32 v16, 31, v16
    dd 0xbf870091    ; 0259c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x32202087    ; 025a0: v_lshrrev_b32_e32 v16, 7, v16
    dd 0x282020ff, 0x00000071    ; 025a4: v_max_u32_e32 v16, 0x71, v16
    dd 0xbf870091    ; 025ac: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a2020c8    ; 025b0: v_add_nc_u32_e32 v16, -8, v16
    dd 0x30222097    ; 025b4: v_lshlrev_b32_e32 v17, 23, v16
    dd 0xd6560010, 0x04511110    ; 025b8: v_lshl_or_b32 v16, v16, 8, v20
    dd 0xbf870002    ; 025c0: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd6b40014, 0x02022300    ; 025c4: v_cvt_scalef32_pk8_fp8_bf16 v[20:21], v[0:3], v17
    dd 0xd6b40016, 0x02022304    ; 025cc: v_cvt_scalef32_pk8_fp8_bf16 v[22:23], v[4:7], v17
    dd 0xd6b40000, 0x02022308    ; 025d4: v_cvt_scalef32_pk8_fp8_bf16 v[0:1], v[8:11], v17
    dd 0xd6b40002, 0x0202230c    ; 025dc: v_cvt_scalef32_pk8_fp8_bf16 v[2:3], v[12:15], v17
    dd 0xbf882f9f    ; 025e4: s_wait_alu depctr_va_vdst(2)
    dd 0xee07407c, 0x0a000000, 0x00002012    ; 025e8: global_store_b128 v[18:19], v[20:23], off offset:32
    dd 0xbf880f9f    ; 025f4: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x00000000, 0x00003012    ; 025f8: global_store_b128 v[18:19], v[0:3], off offset:48
    dd 0xee06407c, 0x08000000, 0x00000018    ; 02604: global_store_b16 v[24:25], v16, off
    dd 0xbfb60003    ; 02610: s_sendmsg sendmsg(MSG_DEALLOC_VGPRS)
    dd 0xbfb00000    ; 02614: s_endpgm
    dd 0xbea50055    ; 02618: s_mov_b32 s37, s85
    dd 0xbea60056    ; 0261c: s_mov_b32 s38, s86
    dd 0xbea70057    ; 02620: s_mov_b32 s39, s87
    dd 0x8103ff01, 0x00011000    ; 02624: s_add_co_i32 s3, s1, 0x11000
    dd 0xbea80018    ; 0262c: s_mov_b32 s40, s24
    dd 0x8c2cff02, 0x00000300    ; 02630: s_or_b32 s44, s2, 0x300
    dd 0xbea90059    ; 02638: s_mov_b32 s41, s89
    dd 0x4a84845e    ; 0263c: v_add_nc_u32_e32 v66, s94, v66
    dd 0x81ad2182    ; 02640: s_sub_co_i32 s45, 2, s33
    dd 0xbeaa005a    ; 02644: s_mov_b32 s42, s90
    dd 0xbf860044    ; 02648: s_set_vgpr_msb 0x44
    dd 0x7ee802ff, 0xff7fffff    ; 0264c: v_mov_b32_e32 v116 /*v372*/, 0xff7fffff
    dd 0x81ae0480    ; 02654: s_sub_co_i32 s46, 0, s4
    dd 0xbeab0024    ; 02658: s_mov_b32 s43, s36
    dd 0x7e020280    ; 0265c: v_mov_b32_e32 v1 /*v257*/, 0
    dd 0xbe9b0024    ; 02660: s_mov_b32 s27, s36
    dd 0x4aeae603    ; 02664: v_add_nc_u32_e32 v117 /*v373*/, s3, v115 /*v371*/
    dd 0xbee400ff, 0xc0000001    ; 02668: s_mov_b32 s100, 0xc0000001
    dd 0xbf864400    ; 02670: s_set_vgpr_msb 0x4400
    dd 0x7e043b22    ; 02674: v_mov_b64_e32 v[2:3], v[34:35]
    dd 0x7e083b24    ; 02678: v_mov_b64_e32 v[4:5], v[36:37]
    dd 0xbf88ff83    ; 0267c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e0c3b26    ; 02680: v_mov_b64_e32 v[6:7], v[38:39]
    dd 0x7e103b28    ; 02684: v_mov_b64_e32 v[8:9], v[40:41]
    dd 0x7e143b2a    ; 02688: v_mov_b64_e32 v[10:11], v[42:43]
    dd 0x7e183b2c    ; 0268c: v_mov_b64_e32 v[12:13], v[44:45]
    dd 0x7e1c3b2e    ; 02690: v_mov_b64_e32 v[14:15], v[46:47]
    dd 0x7e203b30    ; 02694: v_mov_b64_e32 v[16:17], v[48:49]
    dd 0x7e243b32    ; 02698: v_mov_b64_e32 v[18:19], v[50:51]
    dd 0x7e283b34    ; 0269c: v_mov_b64_e32 v[20:21], v[52:53]
    dd 0x7e2c3b36    ; 026a0: v_mov_b64_e32 v[22:23], v[54:55]
    dd 0x7e303b38    ; 026a4: v_mov_b64_e32 v[24:25], v[56:57]
    dd 0x7e343b3a    ; 026a8: v_mov_b64_e32 v[26:27], v[58:59]
    dd 0x7e383b3c    ; 026ac: v_mov_b64_e32 v[28:29], v[60:61]
    dd 0x7e3c3b3e    ; 026b0: v_mov_b64_e32 v[30:31], v[62:63]
    dd 0x7e403b40    ; 026b4: v_mov_b64_e32 v[32:33], v[64:65]
    dd 0xbf860041    ; 026b8: s_set_vgpr_msb 0x41
    dd 0x4cec84ff, 0xffffffbf    ; 026bc: v_sub_nc_u32_e32 v118 /*v374*/, 0xffffffbf, v66
    dd 0xbeaf00c2    ; 026c4: s_mov_b32 s47, -2
    dd 0xbee00064    ; 026c8: s_mov_b32 s96, s100
    dd 0xd760003c, 0x02011300    ; 026cc: v_readlane_b32 s60, v0 /*v256*/, 9
    dd 0xd760003d, 0x02011500    ; 026d4: v_readlane_b32 s61, v0 /*v256*/, 10
    dd 0xd760003e, 0x02011700    ; 026dc: v_readlane_b32 s62, v0 /*v256*/, 11
    dd 0xd760003f, 0x02011900    ; 026e4: v_readlane_b32 s63, v0 /*v256*/, 12
    dd 0xd7600040, 0x02011b00    ; 026ec: v_readlane_b32 s64, v0 /*v256*/, 13
    dd 0xd7600041, 0x02011d00    ; 026f4: v_readlane_b32 s65, v0 /*v256*/, 14
    dd 0xbec20061    ; 026fc: s_mov_b32 s66, s97
    dd 0xd7600030, 0x02010300    ; 02700: v_readlane_b32 s48, v0 /*v256*/, 1
    dd 0xd7600031, 0x02010500    ; 02708: v_readlane_b32 s49, v0 /*v256*/, 2
    dd 0xd7600032, 0x02010700    ; 02710: v_readlane_b32 s50, v0 /*v256*/, 3
    dd 0xd7600033, 0x02010900    ; 02718: v_readlane_b32 s51, v0 /*v256*/, 4
    dd 0xbeb10004    ; 02720: s_mov_b32 s49, s4
    dd 0xd7600004, 0x02010b00    ; 02724: v_readlane_b32 s4, v0 /*v256*/, 5
    dd 0xd7600005, 0x02010d00    ; 0272c: v_readlane_b32 s5, v0 /*v256*/, 6
    dd 0xd7600006, 0x02010f00    ; 02734: v_readlane_b32 s6, v0 /*v256*/, 7
    dd 0xd7600007, 0x02011100    ; 0273c: v_readlane_b32 s7, v0 /*v256*/, 8
    dd 0xbed60106    ; 02744: s_mov_b64 s[86:87], s[6:7]
    dd 0xbf864100    ; 02748: s_set_vgpr_msb 0x4100
    dd 0xbfa00159    ; 0274c: s_branch 345
    dd 0xbf860001    ; 02750: s_set_vgpr_msb 1
    dd 0xbfc60000    ; 02754: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 02758: s_barrier_signal -1
    dd 0xcc620022, 0x1c8ba55a    ; 0275c: v_wmma_f32_16x16x32_bf16 v[34:41], v[90:97] /*v[346:353]*/, v[210:217], v[34:41]
    dd 0xbf042102    ; 02764: s_cmp_lt_i32 s2, s33
    dd 0xbf860145    ; 02768: s_set_vgpr_msb 0x145
    dd 0x0602e501    ; 0276c: v_add_f32_e32 v1 /*v257*/, v1 /*v257*/, v114 /*v370*/
    dd 0x9802686b    ; 02770: s_cselect_b32 s2, vcc_hi, s104
    dd 0x98032180    ; 02774: s_cselect_b32 s3, 0, s33
    dd 0xbf870009    ; 02778: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x84038603    ; 0277c: s_lshl_b32 s3, s3, 6
    dd 0xbf864501    ; 02780: s_set_vgpr_msb 0x4501
    dd 0xcc62002a, 0x1caba54a    ; 02784: v_wmma_f32_16x16x32_bf16 v[42:49], v[74:81] /*v[330:337]*/, v[210:217], v[42:49]
    dd 0xbf860110    ; 0278c: s_set_vgpr_msb 0x110
    dd 0xd6550046, 0x05d80602    ; 02790: v_add3_u32 v70, s2, s3, v118 /*v374*/
    dd 0xbf870001    ; 02798: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7c828cc1    ; 0279c: v_cmp_lt_i32_e32 vcc_lo, -1, v70
    dd 0xbf861001    ; 027a0: s_set_vgpr_msb 0x1001
    dd 0xcc620032, 0x1ccba532    ; 027a4: v_wmma_f32_16x16x32_bf16 v[50:57], v[50:57] /*v[306:313]*/, v[210:217], v[50:57]
    dd 0xd4410002, 0x02028c80    ; 027ac: v_cmp_lt_i32_e64 s2, 0, v70
    dd 0xd4410003, 0x02028c81    ; 027b4: v_cmp_lt_i32_e64 s3, 1, v70
    dd 0xd4410004, 0x02028c82    ; 027bc: v_cmp_lt_i32_e64 s4, 2, v70
    dd 0xd4410005, 0x02028c83    ; 027c4: v_cmp_lt_i32_e64 s5, 3, v70
    dd 0xcc62003a, 0x1ceba502    ; 027cc: v_wmma_f32_16x16x32_bf16 v[58:65], v[2:9] /*v[258:265]*/, v[210:217], v[58:65]
    dd 0xd4410006, 0x02028c84    ; 027d4: v_cmp_lt_i32_e64 s6, 4, v70
    dd 0xd4410007, 0x02028c85    ; 027dc: v_cmp_lt_i32_e64 s7, 5, v70
    dd 0xd4410008, 0x02028c86    ; 027e4: v_cmp_lt_i32_e64 s8, 6, v70
    dd 0xbf860140    ; 027ec: s_set_vgpr_msb 0x140
    dd 0x026584ff, 0xff800000    ; 027f0: v_cndmask_b32_e32 v50 /*v306*/, 0xff800000, v194, vcc_lo
    dd 0xbf864001    ; 027f8: s_set_vgpr_msb 0x4001
    dd 0xcc620002, 0x1c0ba50a    ; 027fc: v_wmma_f32_16x16x32_bf16 v[2:9], v[10:17] /*v[266:273]*/, v[210:217], v[2:9]
    dd 0xbf860140    ; 02804: s_set_vgpr_msb 0x140
    dd 0xd5010033, 0x000b86ff, 0xff800000    ; 02808: v_cndmask_b32_e64 v51 /*v307*/, 0xff800000, v195, s2
    dd 0xd5010034, 0x000f88ff, 0xff800000    ; 02814: v_cndmask_b32_e64 v52 /*v308*/, 0xff800000, v196, s3
    dd 0xd5010035, 0x00138aff, 0xff800000    ; 02820: v_cndmask_b32_e64 v53 /*v309*/, 0xff800000, v197, s4
    dd 0xd5010036, 0x00178cff, 0xff800000    ; 0282c: v_cndmask_b32_e64 v54 /*v310*/, 0xff800000, v198, s5
    dd 0xbf864000    ; 02838: s_set_vgpr_msb 0x4000
    dd 0xcc62000a, 0x1c2ba5ea    ; 0283c: v_wmma_f32_16x16x32_bf16 v[10:17], v[234:241], v[210:217], v[10:17]
    dd 0xbf860040    ; 02844: s_set_vgpr_msb 64
    dd 0xd501000a, 0x001b8eff, 0xff800000    ; 02848: v_cndmask_b32_e64 v10 /*v266*/, 0xff800000, v199, s6
    dd 0xd501000b, 0x001f90ff, 0xff800000    ; 02854: v_cndmask_b32_e64 v11 /*v267*/, 0xff800000, v200, s7
    dd 0xd501000c, 0x002392ff, 0xff800000    ; 02860: v_cndmask_b32_e64 v12 /*v268*/, 0xff800000, v201, s8
    dd 0xbf864000    ; 0286c: s_set_vgpr_msb 0x4000
    dd 0xcc620012, 0x1c4ba5da    ; 02870: v_wmma_f32_16x16x32_bf16 v[18:25], v[218:225], v[210:217], v[18:25]
    dd 0xcc62001a, 0x1c6ba5e2    ; 02878: v_wmma_f32_16x16x32_bf16 v[26:33], v[226:233], v[210:217], v[26:33]
    dd 0xcc620022, 0x1c8b95f2    ; 02880: v_wmma_f32_16x16x32_bf16 v[34:41], v[242:249], v[202:209], v[34:41]
    dd 0xbf860001    ; 02888: s_set_vgpr_msb 1
    dd 0xcc62002a, 0x1cab9512    ; 0288c: v_wmma_f32_16x16x32_bf16 v[42:49], v[18:25] /*v[274:281]*/, v[202:209], v[42:49]
    dd 0xcc620032, 0x1ccb951a    ; 02894: v_wmma_f32_16x16x32_bf16 v[50:57], v[26:33] /*v[282:289]*/, v[202:209], v[50:57]
    dd 0xcc62003a, 0x1ceb9522    ; 0289c: v_wmma_f32_16x16x32_bf16 v[58:65], v[34:41] /*v[290:297]*/, v[202:209], v[58:65]
    dd 0xcc620002, 0x1c0b952a    ; 028a4: v_wmma_f32_16x16x32_bf16 v[2:9], v[42:49] /*v[298:305]*/, v[202:209], v[2:9]
    dd 0xcc62000a, 0x1c2b953a    ; 028ac: v_wmma_f32_16x16x32_bf16 v[10:17], v[58:65] /*v[314:321]*/, v[202:209], v[10:17]
    dd 0xcc620012, 0x1c4b9542    ; 028b4: v_wmma_f32_16x16x32_bf16 v[18:25], v[66:73] /*v[322:329]*/, v[202:209], v[18:25]
    dd 0xcc62001a, 0x1c6b9552    ; 028bc: v_wmma_f32_16x16x32_bf16 v[26:33], v[82:89] /*v[338:345]*/, v[202:209], v[26:33]
    dd 0xbf860100    ; 028c4: s_set_vgpr_msb 0x100
    dd 0xbf94ffff    ; 028c8: s_barrier_wait 0xffff
    dd 0xd6a90046, 0x020285b2    ; 028cc: v_cvt_scale_pk8_bf16_fp8 v[70:73], v[178:179], v66
    dd 0xd6a900c2, 0x020285b4    ; 028d4: v_cvt_scale_pk8_bf16_fp8 v[194:197], v[180:181], v66
    dd 0xd6a920b2, 0x020285b6    ; 028dc: v_cvt_scale_pk8_bf16_fp8 v[178:181], v[182:183], v66 scale_sel:4
    dd 0xd6a920c6, 0x020285b8    ; 028e4: v_cvt_scale_pk8_bf16_fp8 v[198:201], v[184:185], v66 scale_sel:4
    dd 0xd6a910b6, 0x020285ba    ; 028ec: v_cvt_scale_pk8_bf16_fp8 v[182:185], v[186:187], v66 scale_sel:2
    dd 0xbf88ff9b    ; 028f4: s_wait_alu depctr_vm_vsrc(6)
    dd 0xd6a910ca, 0x020285bc    ; 028f8: v_cvt_scale_pk8_bf16_fp8 v[202:205], v[188:189], v66 scale_sel:2
    dd 0xd6a930ba, 0x020285be    ; 02900: v_cvt_scale_pk8_bf16_fp8 v[186:189], v[190:191], v66 scale_sel:6
    dd 0xd6a930ce, 0x020285c0    ; 02908: v_cvt_scale_pk8_bf16_fp8 v[206:209], v[192:193], v66 scale_sel:6
    dd 0xd6a900be, 0x020287a2    ; 02910: v_cvt_scale_pk8_bf16_fp8 v[190:193], v[162:163], v67
    dd 0xd6a900d2, 0x020287a4    ; 02918: v_cvt_scale_pk8_bf16_fp8 v[210:213], v[164:165], v67
    dd 0xd6a920a2, 0x020287a6    ; 02920: v_cvt_scale_pk8_bf16_fp8 v[162:165], v[166:167], v67 scale_sel:4
    dd 0xd6a920d6, 0x020287a8    ; 02928: v_cvt_scale_pk8_bf16_fp8 v[214:217], v[168:169], v67 scale_sel:4
    dd 0xd6a910a6, 0x020287aa    ; 02930: v_cvt_scale_pk8_bf16_fp8 v[166:169], v[170:171], v67 scale_sel:2
    dd 0xd6a910da, 0x020287ac    ; 02938: v_cvt_scale_pk8_bf16_fp8 v[218:221], v[172:173], v67 scale_sel:2
    dd 0xd6a930aa, 0x020287ae    ; 02940: v_cvt_scale_pk8_bf16_fp8 v[170:173], v[174:175], v67 scale_sel:6
    dd 0xd6a930de, 0x020287b0    ; 02948: v_cvt_scale_pk8_bf16_fp8 v[222:225], v[176:177], v67 scale_sel:6
    dd 0xd6a900ae, 0x02028992    ; 02950: v_cvt_scale_pk8_bf16_fp8 v[174:177], v[146:147], v68
    dd 0xd6a900e2, 0x02028994    ; 02958: v_cvt_scale_pk8_bf16_fp8 v[226:229], v[148:149], v68
    dd 0xd6a92092, 0x02028996    ; 02960: v_cvt_scale_pk8_bf16_fp8 v[146:149], v[150:151], v68 scale_sel:4
    dd 0xd6a920e6, 0x02028998    ; 02968: v_cvt_scale_pk8_bf16_fp8 v[230:233], v[152:153], v68 scale_sel:4
    dd 0xd6a91096, 0x0202899a    ; 02970: v_cvt_scale_pk8_bf16_fp8 v[150:153], v[154:155], v68 scale_sel:2
    dd 0xd6a910ea, 0x0202899c    ; 02978: v_cvt_scale_pk8_bf16_fp8 v[234:237], v[156:157], v68 scale_sel:2
    dd 0xd6a9309a, 0x0202899e    ; 02980: v_cvt_scale_pk8_bf16_fp8 v[154:157], v[158:159], v68 scale_sel:6
    dd 0xd6a930ee, 0x020289a0    ; 02988: v_cvt_scale_pk8_bf16_fp8 v[238:241], v[160:161], v68 scale_sel:6
    dd 0xd6a9009e, 0x02028b82    ; 02990: v_cvt_scale_pk8_bf16_fp8 v[158:161], v[130:131], v69
    dd 0xd6a900f2, 0x02028b84    ; 02998: v_cvt_scale_pk8_bf16_fp8 v[242:245], v[132:133], v69
    dd 0xd6a92082, 0x02028b86    ; 029a0: v_cvt_scale_pk8_bf16_fp8 v[130:133], v[134:135], v69 scale_sel:4
    dd 0xd6a920f6, 0x02028b88    ; 029a8: v_cvt_scale_pk8_bf16_fp8 v[246:249], v[136:137], v69 scale_sel:4
    dd 0xd6a91086, 0x02028b8a    ; 029b0: v_cvt_scale_pk8_bf16_fp8 v[134:137], v[138:139], v69 scale_sel:2
    dd 0xbf860040    ; 029b8: s_set_vgpr_msb 64
    dd 0xd6a91002, 0x02028b8c    ; 029bc: v_cvt_scale_pk8_bf16_fp8 v[2:5] /*v[258:261]*/, v[140:141], v69 scale_sel:2
    dd 0xbf864000    ; 029c4: s_set_vgpr_msb 0x4000
    dd 0xd6a9308a, 0x02028b8e    ; 029c8: v_cvt_scale_pk8_bf16_fp8 v[138:141], v[142:143], v69 scale_sel:6
    dd 0xbf860040    ; 029d0: s_set_vgpr_msb 64
    dd 0xd6a93006, 0x02028b90    ; 029d4: v_cvt_scale_pk8_bf16_fp8 v[6:9] /*v[262:265]*/, v[144:145], v69 scale_sel:6
    dd 0xbf880f9f    ; 029dc: s_wait_alu depctr_va_vdst(0)
    dd 0xdb7c0000, 0x00004650    ; 029e0: ds_store_b128 v80, v[70:73]
    dd 0xdb7c0010, 0x0000c250    ; 029e8: ds_store_b128 v80, v[194:197] offset:16
    dd 0xdb7c0040, 0x0000b250    ; 029f0: ds_store_b128 v80, v[178:181] offset:64
    dd 0xdb7cccc0, 0x00008a50    ; 029f8: ds_store_b128 v80, v[138:141] offset:52416
    dd 0xbf864004    ; 02a00: s_set_vgpr_msb 0x4004
    dd 0xdb7cccd0, 0x00000650    ; 02a04: ds_store_b128 v80, v[6:9] /*v[262:265]*/ offset:52432
    dd 0xbf860400    ; 02a0c: s_set_vgpr_msb 0x400
    dd 0xdb7ccc50, 0x0000f650    ; 02a10: ds_store_b128 v80, v[246:249] offset:52304
    dd 0xdb7ccc40, 0x00008250    ; 02a18: ds_store_b128 v80, v[130:133] offset:52288
    dd 0xdb7ccc10, 0x0000f250    ; 02a20: ds_store_b128 v80, v[242:245] offset:52240
    dd 0xdb7ccc00, 0x00009e50    ; 02a28: ds_store_b128 v80, v[158:161] offset:52224
    dd 0xdb7c88d0, 0x0000ee50    ; 02a30: ds_store_b128 v80, v[238:241] offset:35024
    dd 0xdb7c88c0, 0x00009a50    ; 02a38: ds_store_b128 v80, v[154:157] offset:35008
    dd 0xdb7c8890, 0x0000ea50    ; 02a40: ds_store_b128 v80, v[234:237] offset:34960
    dd 0xdb7c8880, 0x00009650    ; 02a48: ds_store_b128 v80, v[150:153] offset:34944
    dd 0xdb7c8850, 0x0000e650    ; 02a50: ds_store_b128 v80, v[230:233] offset:34896
    dd 0xdb7c8840, 0x00009250    ; 02a58: ds_store_b128 v80, v[146:149] offset:34880
    dd 0xdb7c8810, 0x0000e250    ; 02a60: ds_store_b128 v80, v[226:229] offset:34832
    dd 0xbf860015    ; 02a68: s_set_vgpr_msb 21
    dd 0xd62a0042, 0x04d26732    ; 02a6c: v_max3_num_f32 v66, v50 /*v306*/, v51 /*v307*/, v52 /*v308*/
    dd 0xd62a0043, 0x042e1536    ; 02a74: v_max3_num_f32 v67, v54 /*v310*/, v10 /*v266*/, v11 /*v267*/
    dd 0xbf861544    ; 02a7c: s_set_vgpr_msb 0x1544
    dd 0x4eececc0    ; 02a80: v_subrev_nc_u32_e32 v118 /*v374*/, 64, v118 /*v374*/
    dd 0xbf864400    ; 02a84: s_set_vgpr_msb 0x4400
    dd 0xdb7c44d0, 0x0000de50    ; 02a88: ds_store_b128 v80, v[222:225] offset:17616
    dd 0xbf860004    ; 02a90: s_set_vgpr_msb 4
    dd 0xca946b42, 0x42421943    ; 02a94: v_dual_max_num_f32 v66, v66, v53 /*v309*/ :: v_dual_max_num_f32 v67, v67, v12 /*v268*/
    dd 0xbf860400    ; 02a9c: s_set_vgpr_msb 0x400
    dd 0xdb7c44c0, 0x0000aa50    ; 02aa0: ds_store_b128 v80, v[170:173] offset:17600
    dd 0xdb7c4490, 0x0000da50    ; 02aa8: ds_store_b128 v80, v[218:221] offset:17552
    dd 0xdb7c4450, 0x0000d650    ; 02ab0: ds_store_b128 v80, v[214:217] offset:17488
    dd 0xdb7c4440, 0x0000a250    ; 02ab8: ds_store_b128 v80, v[162:165] offset:17472
    dd 0xd62a0042, 0x03fe8742, 0xff7fffff    ; 02ac0: v_max3_num_f32 v66, v66, v67, 0xff7fffff
    dd 0xdb7c4400, 0x0000be50    ; 02acc: ds_store_b128 v80, v[190:193] offset:17408
    dd 0xdb7c4410, 0x0000d250    ; 02ad4: ds_store_b128 v80, v[210:213] offset:17424
    dd 0xdb7c00d0, 0x0000ce50    ; 02adc: ds_store_b128 v80, v[206:209] offset:208
    dd 0xdb7c00c0, 0x0000ba50    ; 02ae4: ds_store_b128 v80, v[186:189] offset:192
    dd 0xd6730043, 0x02812142    ; 02aec: v_permlane_xor_b32 v67, v66, 16, 32
    dd 0xdb7c0080, 0x0000b650    ; 02af4: ds_store_b128 v80, v[182:185] offset:128
    dd 0xdb7c0090, 0x0000ca50    ; 02afc: ds_store_b128 v80, v[202:205] offset:144
    dd 0xdb7c0050, 0x0000c650    ; 02b04: ds_store_b128 v80, v[198:201] offset:80
    dd 0xbf860004    ; 02b0c: s_set_vgpr_msb 4
    dd 0xdb7ccc90, 0x00000250    ; 02b10: ds_store_b128 v80, v[2:5] /*v[258:261]*/ offset:52368
    dd 0xbf860410    ; 02b18: s_set_vgpr_msb 0x410
    dd 0x2c848742    ; 02b1c: v_max_num_f32_e32 v66, v66, v67
    dd 0xdb7c8800, 0x0000ae50    ; 02b20: ds_store_b128 v80, v[174:177] offset:34816
    dd 0xdb7ccc80, 0x00008650    ; 02b28: ds_store_b128 v80, v[134:137] offset:52352
    dd 0xdb7c4480, 0x0000a650    ; 02b30: ds_store_b128 v80, v[166:169] offset:17536
    dd 0xcf0d3009, 0x00424009, 0x42744243    ; 02b38: v_dual_mul_f32 v67, s9, v66 :: v_dual_fma_f32 v66, s9, v66, -v116 /*v372*/
    dd 0xbf861001    ; 02b44: s_set_vgpr_msb 0x1001
    dd 0xbf870111    ; 02b48: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x2c868774    ; 02b4c: v_max_num_f32_e32 v67, v116 /*v372*/, v67
    dd 0x7c2c84ff, 0x41000000    ; 02b50: v_cmp_ge_f32_e32 vcc_lo, 0x41000000, v66
    dd 0xbf067e6a    ; 02b58: s_cmp_eq_u32 vcc_lo, exec_lo
    dd 0x986a80c1    ; 02b5c: s_cselect_b32 vcc_lo, -1, 0
    dd 0x8b027e30    ; 02b60: s_and_b32 s2, s48, exec_lo
    dd 0xbf860144    ; 02b64: s_set_vgpr_msb 0x144
    dd 0x02eee943    ; 02b68: v_cndmask_b32_e32 v119 /*v375*/, v67, v116 /*v372*/, vcc_lo
    dd 0x980280ff, 0x00000900    ; 02b6c: s_cselect_b32 s2, 0x900, 0
    dd 0xb7ac0100    ; 02b74: s_addk_co_i32 s44, 0x100
    dd 0xbf864411    ; 02b78: s_set_vgpr_msb 0x4411
    dd 0xcf412002, 0x00510002, 0x43544e42    ; 02b7c: v_dual_add_nc_u32 v66, s2, v81 :: v_dual_bitop2_b32 v67, s2, v78 bitop3:0x54
    dd 0xd6130044, 0x85dc1332    ; 02b88: v_fma_f32 v68, v50 /*v306*/, s9, -v119 /*v375*/
    dd 0xd6130045, 0x85dc1333    ; 02b90: v_fma_f32 v69, v51 /*v307*/, s9, -v119 /*v375*/
    dd 0xbf88ff9b    ; 02b98: s_wait_alu depctr_vm_vsrc(6)
    dd 0xd6130046, 0x85dc1334    ; 02b9c: v_fma_f32 v70, v52 /*v308*/, s9, -v119 /*v375*/
    dd 0xd6130047, 0x85dc1335    ; 02ba4: v_fma_f32 v71, v53 /*v309*/, s9, -v119 /*v375*/
    dd 0xd6130048, 0x85dc1336    ; 02bac: v_fma_f32 v72, v54 /*v310*/, s9, -v119 /*v375*/
    dd 0xbf861100    ; 02bb4: s_set_vgpr_msb 0x1100
    dd 0x7e884b44    ; 02bb8: v_exp_f32_e32 v68, v68
    dd 0xbf860011    ; 02bbc: s_set_vgpr_msb 17
    dd 0xd6130049, 0x85dc130a    ; 02bc0: v_fma_f32 v73, v10 /*v266*/, s9, -v119 /*v375*/
    dd 0xbf861100    ; 02bc8: s_set_vgpr_msb 0x1100
    dd 0x7e8a4b45    ; 02bcc: v_exp_f32_e32 v69, v69
    dd 0xbf860011    ; 02bd0: s_set_vgpr_msb 17
    dd 0xd6130082, 0x85dc130b    ; 02bd4: v_fma_f32 v130, v11 /*v267*/, s9, -v119 /*v375*/
    dd 0xbf861100    ; 02bdc: s_set_vgpr_msb 0x1100
    dd 0x7e8c4b46    ; 02be0: v_exp_f32_e32 v70, v70
    dd 0xbf860011    ; 02be4: s_set_vgpr_msb 17
    dd 0xd6130083, 0x85dc130c    ; 02be8: v_fma_f32 v131, v12 /*v268*/, s9, -v119 /*v375*/
    dd 0xbf861100    ; 02bf0: s_set_vgpr_msb 0x1100
    dd 0x7e8e4b47    ; 02bf4: v_exp_f32_e32 v71, v71
    dd 0x390884ff, 0x00022000    ; 02bf8: v_or_b32_e32 v132, 0x22000, v66
    dd 0x7e904b48    ; 02c00: v_exp_f32_e32 v72, v72
    dd 0x4b0a86ff, 0x00022800    ; 02c04: v_add_nc_u32_e32 v133, 0x22800, v67
    dd 0x7e924b49    ; 02c0c: v_exp_f32_e32 v73, v73
    dd 0xbf88ff87    ; 02c10: s_wait_alu depctr_vm_vsrc(1)
    dd 0x070c8b44    ; 02c14: v_add_f32_e32 v134, v68, v69
    dd 0x7f044b82    ; 02c18: v_exp_f32_e32 v130, v130
    dd 0xd76d0042, 0x02028b44    ; 02c1c: v_cvt_pk_bf16_f32 v66, v68, v69
    dd 0x7e8a4b83    ; 02c24: v_exp_f32_e32 v69, v131
    dd 0x070e8f46    ; 02c28: v_add_f32_e32 v135, v70, v71
    dd 0xd76d0043, 0x02028f46    ; 02c2c: v_cvt_pk_bf16_f32 v67, v70, v71
    dd 0x810b810b    ; 02c34: s_add_co_i32 s11, s11, 1
    dd 0x068c9348    ; 02c38: v_add_f32_e32 v70, v72, v73
    dd 0xd76d0044, 0x02029348    ; 02c3c: v_cvt_pk_bf16_f32 v68, v72, v73
    dd 0x068f0f86    ; 02c44: v_add_f32_e32 v71, v134, v135
    dd 0x812fc12f    ; 02c48: s_add_co_i32 s47, s47, -1
    dd 0x06908b82    ; 02c4c: v_add_f32_e32 v72, v130, v69
    dd 0xd76d0045, 0x02028b82    ; 02c50: v_cvt_pk_bf16_f32 v69, v130, v69
    dd 0x81020b2e    ; 02c58: s_add_co_i32 s2, s46, s11
    dd 0xbf870119    ; 02c5c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xbf068202    ; 02c60: s_cmp_eq_u32 s2, 2
    dd 0x068c9146    ; 02c64: v_add_f32_e32 v70, v70, v72
    dd 0xbf880f9f    ; 02c68: s_wait_alu depctr_va_vdst(0)
    dd 0xdb7c0000, 0x00004284    ; 02c6c: ds_store_b128 v132, v[66:69]
    dd 0xbf860004    ; 02c74: s_set_vgpr_msb 4
    dd 0xd8340000, 0x00007785    ; 02c78: ds_store_b32 v133, v119 /*v375*/
    dd 0xbf88ff87    ; 02c80: s_wait_alu depctr_vm_vsrc(1)
    dd 0xbf860400    ; 02c84: s_set_vgpr_msb 0x400
    dd 0x06848d47    ; 02c88: v_add_f32_e32 v66, v71, v70
    dd 0xbf870001    ; 02c8c: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd6730043, 0x02812142    ; 02c90: v_permlane_xor_b32 v67, v66, 16, 32
    dd 0xbf860040    ; 02c98: s_set_vgpr_msb 64
    dd 0xbf870001    ; 02c9c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x06e48742    ; 02ca0: v_add_f32_e32 v114 /*v370*/, v66, v67
    dd 0xbf864000    ; 02ca4: s_set_vgpr_msb 0x4000
    dd 0xbfc60000    ; 02ca8: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 02cac: s_barrier_signal -1
    dd 0xbfa2f946    ; 02cb0: s_cbranch_scc1 63814
    dd 0xbfcb0000    ; 02cb4: s_wait_tensorcnt 0x0
    dd 0x8102c20b    ; 02cb8: s_add_co_i32 s2, s11, -2
    dd 0xbf8704a9    ; 02cbc: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xbf0d8002    ; 02cc0: s_bitcmp1_b32 s2, 0
    dd 0x983080c1    ; 02cc4: s_cselect_b32 s48, -1, 0
    dd 0x8b037e30    ; 02cc8: s_and_b32 s3, s48, exec_lo
    dd 0x980380ff, 0x00008800    ; 02ccc: s_cselect_b32 s3, 0x8800, 0
    dd 0x81040b2d    ; 02cd4: s_add_co_i32 s4, s45, s11
    dd 0x38849e03    ; 02cd8: v_or_b32_e32 v66, s3, v79
    dd 0x81035f03    ; 02cdc: s_add_co_i32 s3, s3, s95
    dd 0xbf078304    ; 02ce0: s_cmp_lg_u32 s4, 3
    dd 0xd6550046, 0x052e9403    ; 02ce4: v_add3_u32 v70, s3, v74, v75
    dd 0xbf881f9f    ; 02cec: s_wait_alu depctr_va_vdst(1)
    dd 0xdbfc8400, 0x42000042    ; 02cf0: ds_load_b128 v[66:69], v66 offset:33792
    dd 0xbf880f9f    ; 02cf8: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc0000, 0xb2000046    ; 02cfc: ds_load_b128 v[178:181], v70
    dd 0xdbfc0020, 0xb6000046    ; 02d04: ds_load_b128 v[182:185], v70 offset:32
    dd 0xdbfc0040, 0xba000046    ; 02d0c: ds_load_b128 v[186:189], v70 offset:64
    dd 0xdbfc0060, 0xbe000046    ; 02d14: ds_load_b128 v[190:193], v70 offset:96
    dd 0xdbfc0080, 0xa2000046    ; 02d1c: ds_load_b128 v[162:165], v70 offset:128
    dd 0xdbfc00a0, 0xa6000046    ; 02d24: ds_load_b128 v[166:169], v70 offset:160
    dd 0xdbfc00c0, 0xaa000046    ; 02d2c: ds_load_b128 v[170:173], v70 offset:192
    dd 0xdbfc00e0, 0xae000046    ; 02d34: ds_load_b128 v[174:177], v70 offset:224
    dd 0xdbfc0100, 0x92000046    ; 02d3c: ds_load_b128 v[146:149], v70 offset:256
    dd 0xdbfc0120, 0x96000046    ; 02d44: ds_load_b128 v[150:153], v70 offset:288
    dd 0xdbfc0140, 0x9a000046    ; 02d4c: ds_load_b128 v[154:157], v70 offset:320
    dd 0xdbfc0160, 0x9e000046    ; 02d54: ds_load_b128 v[158:161], v70 offset:352
    dd 0xbf88ff9b    ; 02d5c: s_wait_alu depctr_vm_vsrc(6)
    dd 0xdbfc0180, 0x82000046    ; 02d60: ds_load_b128 v[130:133], v70 offset:384
    dd 0xdbfc01a0, 0x86000046    ; 02d68: ds_load_b128 v[134:137], v70 offset:416
    dd 0xdbfc01c0, 0x8a000046    ; 02d70: ds_load_b128 v[138:141], v70 offset:448
    dd 0xdbfc01e0, 0x8e000046    ; 02d78: ds_load_b128 v[142:145], v70 offset:480
    dd 0xbfc70000    ; 02d80: s_wait_kmcnt 0x0
    dd 0xbfa2002c    ; 02d84: s_cbranch_scc1 44
    dd 0xbea40080    ; 02d88: s_mov_b32 s36, 0
    dd 0x8b03ff0d, 0x01ffffff    ; 02d8c: s_and_b32 s3, s13, 0x1ffffff
    dd 0x86049f56    ; 02d94: s_ashr_i32 s4, s86, 31
    dd 0x8b05ff0f, 0x01ffffff    ; 02d98: s_and_b32 s5, s15, 0x1ffffff
    dd 0x86069f57    ; 02da0: s_ashr_i32 s6, s87, 31
    dd 0xbe9400ff, 0x07900000    ; 02da4: s_mov_b32 s20, 0x7900000
    dd 0xbea80088    ; 02dac: s_mov_b32 s40, 8
    dd 0xbee400ff, 0xc0000001    ; 02db0: s_mov_b32 s100, 0xc0000001
    dd 0x8c63ff03, 0x80000000    ; 02db8: s_or_b32 s99, s3, 0x80000000
    dd 0x8b1aff04, 0x0000ffff    ; 02dc0: s_and_b32 s26, s4, 0xffff
    dd 0x8c67ff05, 0x80000000    ; 02dc8: s_or_b32 s103, s5, 0x80000000
    dd 0xbe9f0032    ; 02dd0: s_mov_b32 s31, s50
    dd 0x8b2aff06, 0x0000ffff    ; 02dd4: s_and_b32 s42, s6, 0xffff
    dd 0xbee6000e    ; 02ddc: s_mov_b32 s102, s14
    dd 0xbea90057    ; 02de0: s_mov_b32 s41, s87
    dd 0xbee2000c    ; 02de4: s_mov_b32 s98, s12
    dd 0xbe990056    ; 02de8: s_mov_b32 s25, s86
    dd 0x80832432    ; 02dec: s_sub_co_u32 s3, s50, s36
    dd 0x8084240a    ; 02df0: s_sub_co_u32 s4, s10, s36
    dd 0x80862454    ; 02df4: s_sub_co_u32 s6, s84, s36
    dd 0xbeab0024    ; 02df8: s_mov_b32 s43, s36
    dd 0xbee00064    ; 02dfc: s_mov_b32 s96, s100
    dd 0xbe980028    ; 02e00: s_mov_b32 s24, s40
    dd 0xbe9b0024    ; 02e04: s_mov_b32 s27, s36
    dd 0x8a058003    ; 02e08: s_max_i32 s5, s3, 0
    dd 0x85039005    ; 02e0c: s_lshr_b32 s3, s5, 16
    dd 0x8a048004    ; 02e10: s_max_i32 s4, s4, 0
    dd 0x84159004    ; 02e14: s_lshl_b32 s21, s4, 16
    dd 0x85969004    ; 02e18: s_lshr_b64 s[22:23], s[4:5], 16
    dd 0x8c17ff03, 0x02000000    ; 02e1c: s_or_b32 s23, s3, 0x2000000
    dd 0x8a048006    ; 02e24: s_max_i32 s4, s6, 0
    dd 0x84259004    ; 02e28: s_lshl_b32 s37, s4, 16
    dd 0x85a69004    ; 02e2c: s_lshr_b64 s[38:39], s[4:5], 16
    dd 0x8c27ff03, 0x00100000    ; 02e30: s_or_b32 s39, s3, 0x100000
    dd 0x8104c10b    ; 02e38: s_add_co_i32 s4, s11, -1
    dd 0xbf8704a9    ; 02e3c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xbf0d8004    ; 02e40: s_bitcmp1_b32 s4, 0
    dd 0x980380c1    ; 02e44: s_cselect_b32 s3, -1, 0
    dd 0x8b057e03    ; 02e48: s_and_b32 s5, s3, exec_lo
    dd 0x980580ff, 0x00008800    ; 02e4c: s_cselect_b32 s5, 0x8800, 0
    dd 0xbf042104    ; 02e54: s_cmp_lt_i32 s4, s33
    dd 0x9804686b    ; 02e58: s_cselect_b32 s4, vcc_hi, s104
    dd 0x98062180    ; 02e5c: s_cselect_b32 s6, 0, s33
    dd 0x81845e04    ; 02e60: s_sub_co_i32 s4, s4, s94
    dd 0x81062f06    ; 02e64: s_add_co_i32 s6, s6, s47
    dd 0xbf870499    ; 02e68: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x84068606    ; 02e6c: s_lshl_b32 s6, s6, 6
    dd 0x81040406    ; 02e70: s_add_co_i32 s4, s6, s4
    dd 0xbf870009    ; 02e74: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbf028f04    ; 02e78: s_cmp_gt_i32 s4, 15
    dd 0xbfa20036    ; 02e7c: s_cbranch_scc1 54
    dd 0xbf028004    ; 02e80: s_cmp_gt_i32 s4, 0
    dd 0x98341f44    ; 02e84: s_cselect_b32 s52, s68, s31
    dd 0xbf028104    ; 02e88: s_cmp_gt_i32 s4, 1
    dd 0x98351f45    ; 02e8c: s_cselect_b32 s53, s69, s31
    dd 0xbf028204    ; 02e90: s_cmp_gt_i32 s4, 2
    dd 0x98361f46    ; 02e94: s_cselect_b32 s54, s70, s31
    dd 0xbf028304    ; 02e98: s_cmp_gt_i32 s4, 3
    dd 0x98371f47    ; 02e9c: s_cselect_b32 s55, s71, s31
    dd 0xbf028404    ; 02ea0: s_cmp_gt_i32 s4, 4
    dd 0x98381f48    ; 02ea4: s_cselect_b32 s56, s72, s31
    dd 0xbf028504    ; 02ea8: s_cmp_gt_i32 s4, 5
    dd 0x98391f49    ; 02eac: s_cselect_b32 s57, s73, s31
    dd 0xbf028604    ; 02eb0: s_cmp_gt_i32 s4, 6
    dd 0x983a1f4a    ; 02eb4: s_cselect_b32 s58, s74, s31
    dd 0xbf028704    ; 02eb8: s_cmp_gt_i32 s4, 7
    dd 0x983b1f4b    ; 02ebc: s_cselect_b32 s59, s75, s31
    dd 0x81615f05    ; 02ec0: s_add_co_i32 s97, s5, s95
    dd 0x81655c05    ; 02ec4: s_add_co_i32 s101, s5, s92
    dd 0xd0710001, 0x7c100000, 0x38341460    ; 02ec8: tensor_load_to_lds s[96:99], s[20:27], s[52:55], s[56:59] th:TH_LOAD_NT
    dd 0x7e000000    ; 02ed4: v_nop
    dd 0xbfcb000a    ; 02ed8: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c100000, 0x38342464    ; 02edc: tensor_load_to_lds s[100:103], s[36:43], s[52:55], s[56:59] th:TH_LOAD_NT
    dd 0x7e000000    ; 02ee8: v_nop
    dd 0xbf028804    ; 02eec: s_cmp_gt_i32 s4, 8
    dd 0x98341f4c    ; 02ef0: s_cselect_b32 s52, s76, s31
    dd 0xbf028904    ; 02ef4: s_cmp_gt_i32 s4, 9
    dd 0x98351f4d    ; 02ef8: s_cselect_b32 s53, s77, s31
    dd 0xbf028a04    ; 02efc: s_cmp_gt_i32 s4, 10
    dd 0x98361f4e    ; 02f00: s_cselect_b32 s54, s78, s31
    dd 0xbf028b04    ; 02f04: s_cmp_gt_i32 s4, 11
    dd 0x98371f4f    ; 02f08: s_cselect_b32 s55, s79, s31
    dd 0xbf028c04    ; 02f0c: s_cmp_gt_i32 s4, 12
    dd 0x981c1f50    ; 02f10: s_cselect_b32 s28, s80, s31
    dd 0xbf028d04    ; 02f14: s_cmp_gt_i32 s4, 13
    dd 0x981d1f51    ; 02f18: s_cselect_b32 s29, s81, s31
    dd 0xbf068f04    ; 02f1c: s_cmp_eq_u32 s4, 15
    dd 0x981e1f52    ; 02f20: s_cselect_b32 s30, s82, s31
    dd 0xb7e11080    ; 02f24: s_addk_co_i32 s97, 0x1080
    dd 0xb7e50080    ; 02f28: s_addk_co_i32 s101, 0x80
    dd 0xbfcb000a    ; 02f2c: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c100000, 0x1c341460    ; 02f30: tensor_load_to_lds s[96:99], s[20:27], s[52:55], s[28:31] th:TH_LOAD_NT
    dd 0x7e000000    ; 02f3c: v_nop
    dd 0xbfcb000a    ; 02f40: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c100000, 0x1c342464    ; 02f44: tensor_load_to_lds s[100:103], s[36:43], s[52:55], s[28:31] th:TH_LOAD_NT
    dd 0x7e000000    ; 02f50: v_nop
    dd 0xbfa00017    ; 02f54: s_branch 23
    dd 0x81615f05    ; 02f58: s_add_co_i32 s97, s5, s95
    dd 0x81655c05    ; 02f5c: s_add_co_i32 s101, s5, s92
    dd 0xd0710001, 0x7c100000, 0x48441460    ; 02f60: tensor_load_to_lds s[96:99], s[20:27], s[68:71], s[72:75] th:TH_LOAD_NT
    dd 0x7e000000    ; 02f6c: v_nop
    dd 0xbfcb000a    ; 02f70: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c100000, 0x48442464    ; 02f74: tensor_load_to_lds s[100:103], s[36:43], s[68:71], s[72:75] th:TH_LOAD_NT
    dd 0x7e000000    ; 02f80: v_nop
    dd 0xb7e11080    ; 02f84: s_addk_co_i32 s97, 0x1080
    dd 0xb7e50080    ; 02f88: s_addk_co_i32 s101, 0x80
    dd 0xbfcb000a    ; 02f8c: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c100000, 0x504c1460    ; 02f90: tensor_load_to_lds s[96:99], s[20:27], s[76:79], s[80:83] th:TH_LOAD_NT
    dd 0x7e000000    ; 02f9c: v_nop
    dd 0xbfcb000a    ; 02fa0: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c100000, 0x504c2464    ; 02fa4: tensor_load_to_lds s[100:103], s[36:43], s[76:79], s[80:83] th:TH_LOAD_NT
    dd 0x7e000000    ; 02fb0: v_nop
    dd 0xbf860004    ; 02fb4: s_set_vgpr_msb 4
    dd 0xbfc6000c    ; 02fb8: s_wait_dscnt 0xc
    dd 0xcc350000, 0x0203f542, 0xcc3300c2, 0x0202c5b2    ; 02fbc: v_wmma_scale_f32_16x16x128_f8f6f4 v[194:201], v[178:193], v[98:113] /*v[354:369]*/, 0, v66, v250
    dd 0xbf04210b    ; 02fcc: s_cmp_lt_i32 s11, s33
    dd 0x98078080    ; 02fd0: s_cselect_b32 s7, 0, 0
    dd 0x98065d00    ; 02fd4: s_cselect_b32 s6, s0, s93
    dd 0x98052311    ; 02fd8: s_cselect_b32 s5, s17, s35
    dd 0x98042210    ; 02fdc: s_cselect_b32 s4, s16, s34
    dd 0x98082180    ; 02fe0: s_cselect_b32 s8, 0, s33
    dd 0xbf860400    ; 02fe4: s_set_vgpr_msb 0x400
    dd 0xbfc60008    ; 02fe8: s_wait_dscnt 0x8
    dd 0xcc350000, 0x0203f743, 0xcc3300c2, 0x070aa5a2    ; 02fec: v_wmma_scale_f32_16x16x128_f8f6f4 v[194:201], v[162:177], v[82:97], v[194:201], v67, v251
    dd 0x84088808    ; 02ffc: s_lshl_b32 s8, s8, 8
    dd 0xbf8702b9    ; 03000: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(TRANS32_DEP_1)
    dd 0x8188082c    ; 03004: s_sub_co_i32 s8, s44, s8
    dd 0xf4129102, 0x10000000    ; 03008: s_buffer_load_b512 s[68:83], s[4:7], s8 offset:0x0 nv
    dd 0xbfc60004    ; 03010: s_wait_dscnt 0x4
    dd 0xcc350000, 0x0203f944, 0xcc3300c2, 0x070ac592    ; 03014: v_wmma_scale_f32_16x16x128_f8f6f4 v[194:201], v[146:161], v[98:113], v[194:201], v68, v252
    dd 0xbfc60000    ; 03024: s_wait_dscnt 0x0
    dd 0xbf870005    ; 03028: s_delay_alu instid0(TRANS32_DEP_1)
    dd 0xcc350000, 0x0203fb45, 0xcc3300c2, 0x070ae582    ; 0302c: v_wmma_scale_f32_16x16x128_f8f6f4 v[194:201], v[130:145], v[114:129], v[194:201], v69, v253
    dd 0xbf94ffff    ; 0303c: s_barrier_wait 0xffff
    dd 0x8b037e03    ; 03040: s_and_b32 s3, s3, exec_lo
    dd 0x980380ff, 0x00000900    ; 03044: s_cselect_b32 s3, 0x900, 0
    dd 0xbf88ff83    ; 0304c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf412003, 0x004c0003, 0x47544d46    ; 03050: v_dual_add_nc_u32 v70, s3, v76 :: v_dual_bitop2_b32 v71, s3, v77 bitop3:0x54
    dd 0xbf870111    ; 0305c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x38908cff, 0x00022000    ; 03060: v_or_b32_e32 v72, 0x22000, v70
    dd 0x4a8e8eff, 0x00022800    ; 03068: v_add_nc_u32_e32 v71, 0x22800, v71
    dd 0x4b948cff, 0x00022200    ; 03070: v_add_nc_u32_e32 v202, 0x22200, v70
    dd 0x39968cff, 0x00022400    ; 03078: v_or_b32_e32 v203, 0x22400, v70
    dd 0x4b9c8cff, 0x00022600    ; 03080: v_add_nc_u32_e32 v206, 0x22600, v70
    dd 0xbf880f9f    ; 03088: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc0000, 0xd2000048    ; 0308c: ds_load_b128 v[210:213], v72
    dd 0xbf88ff83    ; 03094: s_wait_alu depctr_vm_vsrc(0)
    dd 0xdbfc0000, 0x46000047    ; 03098: ds_load_b128 v[70:73], v71
    dd 0xdbfc0000, 0xd60000ca    ; 030a0: ds_load_b128 v[214:217], v202
    dd 0xbf88ff83    ; 030a8: s_wait_alu depctr_vm_vsrc(0)
    dd 0xdbfc0000, 0xca0000cb    ; 030ac: ds_load_b128 v[202:205], v203
    dd 0xdbfc0000, 0xce0000ce    ; 030b4: ds_load_b128 v[206:209], v206
    dd 0xbf860041    ; 030bc: s_set_vgpr_msb 0x41
    dd 0xdbf00000, 0x5a000075    ; 030c0: ds_load_tr16_b128 v[90:93] /*v[346:349]*/, v117 /*v373*/
    dd 0xdbf00010, 0x4a000075    ; 030c8: ds_load_tr16_b128 v[74:77] /*v[330:333]*/, v117 /*v373*/ offset:16
    dd 0xdbf00020, 0x32000075    ; 030d0: ds_load_tr16_b128 v[50:53] /*v[306:309]*/, v117 /*v373*/ offset:32
    dd 0xdbf00030, 0x02000075    ; 030d8: ds_load_tr16_b128 v[2:5] /*v[258:261]*/, v117 /*v373*/ offset:48
    dd 0xdbf01100, 0x5e000075    ; 030e0: ds_load_tr16_b128 v[94:97] /*v[350:353]*/, v117 /*v373*/ offset:4352
    dd 0xdbf01110, 0x4e000075    ; 030e8: ds_load_tr16_b128 v[78:81] /*v[334:337]*/, v117 /*v373*/ offset:4368
    dd 0xdbf01120, 0x36000075    ; 030f0: ds_load_tr16_b128 v[54:57] /*v[310:313]*/, v117 /*v373*/ offset:4384
    dd 0xdbf01130, 0x06000075    ; 030f8: ds_load_tr16_b128 v[6:9] /*v[262:265]*/, v117 /*v373*/ offset:4400
    dd 0xdbf00040, 0x0a000075    ; 03100: ds_load_tr16_b128 v[10:13] /*v[266:269]*/, v117 /*v373*/ offset:64
    dd 0xdbf01140, 0x0e000075    ; 03108: ds_load_tr16_b128 v[14:17] /*v[270:273]*/, v117 /*v373*/ offset:4416
    dd 0xbf864101    ; 03110: s_set_vgpr_msb 0x4101
    dd 0xdbf00050, 0xea000075    ; 03114: ds_load_tr16_b128 v[234:237], v117 /*v373*/ offset:80
    dd 0xdbf01150, 0xee000075    ; 0311c: ds_load_tr16_b128 v[238:241], v117 /*v373*/ offset:4432
    dd 0xdbf00060, 0xda000075    ; 03124: ds_load_tr16_b128 v[218:221], v117 /*v373*/ offset:96
    dd 0xdbf01160, 0xde000075    ; 0312c: ds_load_tr16_b128 v[222:225], v117 /*v373*/ offset:4448
    dd 0xdbf00070, 0xe2000075    ; 03134: ds_load_tr16_b128 v[226:229], v117 /*v373*/ offset:112
    dd 0xdbf01170, 0xe6000075    ; 0313c: ds_load_tr16_b128 v[230:233], v117 /*v373*/ offset:4464
    dd 0xbf860140    ; 03144: s_set_vgpr_msb 0x140
    dd 0xbfc60013    ; 03148: s_wait_dscnt 0x13
    dd 0xd62a0012, 0x05228f46    ; 0314c: v_max3_num_f32 v18 /*v274*/, v70, v71, v72
    dd 0xbf864001    ; 03154: s_set_vgpr_msb 0x4001
    dd 0xdbf02200, 0xf2000075    ; 03158: ds_load_tr16_b128 v[242:245], v117 /*v373*/ offset:8704
    dd 0xdbf03300, 0xf6000075    ; 03160: ds_load_tr16_b128 v[246:249], v117 /*v373*/ offset:13056
    dd 0xbf860141    ; 03168: s_set_vgpr_msb 0x141
    dd 0x2cf09312    ; 0316c: v_max_num_f32_e32 v120 /*v376*/, v18 /*v274*/, v73
    dd 0xbf880f9f    ; 03170: s_wait_alu depctr_va_vdst(0)
    dd 0xdbf02210, 0x12000075    ; 03174: ds_load_tr16_b128 v[18:21] /*v[274:277]*/, v117 /*v373*/ offset:8720
    dd 0xdbf03310, 0x16000075    ; 0317c: ds_load_tr16_b128 v[22:25] /*v[278:281]*/, v117 /*v373*/ offset:13072
    dd 0xdbf02220, 0x1a000075    ; 03184: ds_load_tr16_b128 v[26:29] /*v[282:285]*/, v117 /*v373*/ offset:8736
    dd 0xdbf03320, 0x1e000075    ; 0318c: ds_load_tr16_b128 v[30:33] /*v[286:289]*/, v117 /*v373*/ offset:13088
    dd 0xdbf02230, 0x22000075    ; 03194: ds_load_tr16_b128 v[34:37] /*v[290:293]*/, v117 /*v373*/ offset:8752
    dd 0xdbf03330, 0x26000075    ; 0319c: ds_load_tr16_b128 v[38:41] /*v[294:297]*/, v117 /*v373*/ offset:13104
    dd 0xdbf02240, 0x2a000075    ; 031a4: ds_load_tr16_b128 v[42:45] /*v[298:301]*/, v117 /*v373*/ offset:8768
    dd 0xdbf03340, 0x2e000075    ; 031ac: ds_load_tr16_b128 v[46:49] /*v[302:305]*/, v117 /*v373*/ offset:13120
    dd 0xdbf02250, 0x3a000075    ; 031b4: ds_load_tr16_b128 v[58:61] /*v[314:317]*/, v117 /*v373*/ offset:8784
    dd 0xdbf03350, 0x3e000075    ; 031bc: ds_load_tr16_b128 v[62:65] /*v[318:321]*/, v117 /*v373*/ offset:13136
    dd 0xdbf02260, 0x42000075    ; 031c4: ds_load_tr16_b128 v[66:69] /*v[322:325]*/, v117 /*v373*/ offset:8800
    dd 0xdbf03360, 0x46000075    ; 031cc: ds_load_tr16_b128 v[70:73] /*v[326:329]*/, v117 /*v373*/ offset:13152
    dd 0xdbf02270, 0x52000075    ; 031d4: ds_load_tr16_b128 v[82:85] /*v[338:341]*/, v117 /*v373*/ offset:8816
    dd 0xdbf03370, 0x56000075    ; 031dc: ds_load_tr16_b128 v[86:89] /*v[342:345]*/, v117 /*v373*/ offset:13168
    dd 0xbf864105    ; 031e4: s_set_vgpr_msb 0x4105
    dd 0x7c3ae978    ; 031e8: v_cmp_neq_f32_e32 vcc_lo, v120 /*v376*/, v116 /*v372*/
    dd 0xbf860500    ; 031ec: s_set_vgpr_msb 0x500
    dd 0xbfa3fd57    ; 031f0: s_cbranch_vccz 64855
    dd 0xbf860045    ; 031f4: s_set_vgpr_msb 0x45
    dd 0xc94af174, 0x7476f177    ; 031f8: v_dual_sub_f32 v116 /*v372*/, v116 /*v372*/, v120 /*v376*/ :: v_dual_sub_f32 v119 /*v375*/, v119 /*v375*/, v120 /*v376*/
    dd 0xbf864504    ; 03200: s_set_vgpr_msb 0x4504
    dd 0x088cf146    ; 03204: v_sub_f32_e32 v70, v70, v120 /*v376*/
    dd 0xbe8300ff, 0xffff0000    ; 03208: s_mov_b32 s3, 0xffff0000
    dd 0xbf860440    ; 03210: s_set_vgpr_msb 0x440
    dd 0xcf452090, 0x00d30003, 0x7b40d37a    ; 03214: v_dual_lshlrev_b32 v122 /*v378*/, 16, v211 :: v_dual_bitop2_b32 v123 /*v379*/, s3, v211 bitop3:0x40
    dd 0xbf864001    ; 03220: s_set_vgpr_msb 0x4001
    dd 0x7fa64b74    ; 03224: v_exp_f32_e32 v211, v116 /*v372*/
    dd 0xbf860141    ; 03228: s_set_vgpr_msb 0x141
    dd 0x36fba8ff, 0xffff0000    ; 0322c: v_and_b32_e32 v125 /*v381*/, 0xffff0000, v212
    dd 0x7ee84b77    ; 03234: v_exp_f32_e32 v116 /*v372*/, v119 /*v375*/
    dd 0x30f9a890    ; 03238: v_lshlrev_b32_e32 v124 /*v380*/, 16, v212
    dd 0xbf864100    ; 0323c: s_set_vgpr_msb 0x4100
    dd 0x7e8c4b46    ; 03240: v_exp_f32_e32 v70, v70
    dd 0xbe8300ff, 0xffff0000    ; 03244: s_mov_b32 s3, 0xffff0000
    dd 0xbf860040    ; 0324c: s_set_vgpr_msb 64
    dd 0xcf452090, 0x00d50003, 0x7f40d57e    ; 03250: v_dual_lshlrev_b32 v126 /*v382*/, 16, v213 :: v_dual_bitop2_b32 v127 /*v383*/, s3, v213 bitop3:0x40
    dd 0xbf864004    ; 0325c: s_set_vgpr_msb 0x4004
    dd 0x088ef147    ; 03260: v_sub_f32_e32 v71, v71, v120 /*v376*/
    dd 0xbe8300ff, 0xffff0000    ; 03264: s_mov_b32 s3, 0xffff0000
    dd 0xbf860400    ; 0326c: s_set_vgpr_msb 0x400
    dd 0xbfc60022    ; 03270: s_wait_dscnt 0x22
    dd 0xcf452090, 0x00d60003, 0xd540d6d4    ; 03274: v_dual_lshlrev_b32 v212, 16, v214 :: v_dual_bitop2_b32 v213, s3, v214 bitop3:0x40
    dd 0xbe8300ff, 0xffff0000    ; 03280: s_mov_b32 s3, 0xffff0000
    dd 0xbf860040    ; 03288: s_set_vgpr_msb 64
    dd 0xcf452090, 0x00d70003, 0x8140d780    ; 0328c: v_dual_lshlrev_b32 v128 /*v384*/, 16, v215 :: v_dual_bitop2_b32 v129 /*v385*/, s3, v215 bitop3:0x40
    dd 0xbf864000    ; 03298: s_set_vgpr_msb 0x4000
    dd 0x7fac4b47    ; 0329c: v_exp_f32_e32 v214, v71
    dd 0xbe8300ff, 0xffff0000    ; 032a0: s_mov_b32 s3, 0xffff0000
    dd 0xbf860040    ; 032a8: s_set_vgpr_msb 64
    dd 0xcf452090, 0x00d80003, 0x8340d882    ; 032ac: v_dual_lshlrev_b32 v130 /*v386*/, 16, v216 :: v_dual_bitop2_b32 v131 /*v387*/, s3, v216 bitop3:0x40
    dd 0xbe8300ff, 0xffff0000    ; 032b8: s_mov_b32 s3, 0xffff0000
    dd 0xbf870009    ; 032c0: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf452090, 0x00d90003, 0x8540d984    ; 032c4: v_dual_lshlrev_b32 v132 /*v388*/, 16, v217 :: v_dual_bitop2_b32 v133 /*v389*/, s3, v217 bitop3:0x40
    dd 0xbf864004    ; 032d0: s_set_vgpr_msb 0x4004
    dd 0x088ef148    ; 032d4: v_sub_f32_e32 v71, v72, v120 /*v376*/
    dd 0xbe8300ff, 0xffff0000    ; 032d8: s_mov_b32 s3, 0xffff0000
    dd 0xbf860400    ; 032e0: s_set_vgpr_msb 0x400
    dd 0xbfc60021    ; 032e4: s_wait_dscnt 0x21
    dd 0xcf452090, 0x00cb0003, 0xd940cbd8    ; 032e8: v_dual_lshlrev_b32 v216, 16, v203 :: v_dual_bitop2_b32 v217, s3, v203 bitop3:0x40
    dd 0xbe8300ff, 0xffff0000    ; 032f4: s_mov_b32 s3, 0xffff0000
    dd 0xbf860040    ; 032fc: s_set_vgpr_msb 64
    dd 0xcf452090, 0x00cc0003, 0x8740cc86    ; 03300: v_dual_lshlrev_b32 v134 /*v390*/, 16, v204 :: v_dual_bitop2_b32 v135 /*v391*/, s3, v204 bitop3:0x40
    dd 0xbf864000    ; 0330c: s_set_vgpr_msb 0x4000
    dd 0x7e904b47    ; 03310: v_exp_f32_e32 v72, v71
    dd 0xbe8300ff, 0xffff0000    ; 03314: s_mov_b32 s3, 0xffff0000
    dd 0xbf860040    ; 0331c: s_set_vgpr_msb 64
    dd 0xcf452090, 0x00cd0003, 0x8940cd88    ; 03320: v_dual_lshlrev_b32 v136 /*v392*/, 16, v205 :: v_dual_bitop2_b32 v137 /*v393*/, s3, v205 bitop3:0x40
    dd 0xbf864004    ; 0332c: s_set_vgpr_msb 0x4004
    dd 0x088ef149    ; 03330: v_sub_f32_e32 v71, v73, v120 /*v376*/
    dd 0xbe8300ff, 0xffff0000    ; 03334: s_mov_b32 s3, 0xffff0000
    dd 0xbf860400    ; 0333c: s_set_vgpr_msb 0x400
    dd 0xbfc60020    ; 03340: s_wait_dscnt 0x20
    dd 0xcf452090, 0x00ce0003, 0xcd40cecc    ; 03344: v_dual_lshlrev_b32 v204, 16, v206 :: v_dual_bitop2_b32 v205, s3, v206 bitop3:0x40
    dd 0xbe8300ff, 0xffff0000    ; 03350: s_mov_b32 s3, 0xffff0000
    dd 0xbf860040    ; 03358: s_set_vgpr_msb 64
    dd 0xcf452090, 0x00cf0003, 0x8b40cf8a    ; 0335c: v_dual_lshlrev_b32 v138 /*v394*/, 16, v207 :: v_dual_bitop2_b32 v139 /*v395*/, s3, v207 bitop3:0x40
    dd 0xbf88ff9b    ; 03368: s_wait_alu depctr_vm_vsrc(6)
    dd 0xbf864000    ; 0336c: s_set_vgpr_msb 0x4000
    dd 0x7f9c4b47    ; 03370: v_exp_f32_e32 v206, v71
    dd 0xbe8300ff, 0xffff0000    ; 03374: s_mov_b32 s3, 0xffff0000
    dd 0xbf860040    ; 0337c: s_set_vgpr_msb 64
    dd 0xcf452090, 0x00d00003, 0x8d40d08c    ; 03380: v_dual_lshlrev_b32 v140 /*v396*/, 16, v208 :: v_dual_bitop2_b32 v141 /*v397*/, s3, v208 bitop3:0x40
    dd 0xbe8300ff, 0xffff0000    ; 0338c: s_mov_b32 s3, 0xffff0000
    dd 0xbf870009    ; 03394: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf452090, 0x00d10003, 0x8f40d18e    ; 03398: v_dual_lshlrev_b32 v142 /*v398*/, 16, v209 :: v_dual_bitop2_b32 v143 /*v399*/, s3, v209 bitop3:0x40
    dd 0xbf864000    ; 033a4: s_set_vgpr_msb 0x4000
    dd 0xc8c7a722, 0x2223a723    ; 033a8: v_dual_mul_f32 v34, v34, v211 :: v_dual_mul_f32 v35, v35, v211
    dd 0xc8c7a724, 0x2425a725    ; 033b0: v_dual_mul_f32 v36, v36, v211 :: v_dual_mul_f32 v37, v37, v211
    dd 0xc8c7a726, 0x2627a727    ; 033b8: v_dual_mul_f32 v38, v38, v211 :: v_dual_mul_f32 v39, v39, v211
    dd 0xc8c7a728, 0x2829a729    ; 033c0: v_dual_mul_f32 v40, v40, v211 :: v_dual_mul_f32 v41, v41, v211
    dd 0xc8c7a72a, 0x2a2ba72b    ; 033c8: v_dual_mul_f32 v42, v42, v211 :: v_dual_mul_f32 v43, v43, v211
    dd 0xc8c7a72c, 0x2c2da72d    ; 033d0: v_dual_mul_f32 v44, v44, v211 :: v_dual_mul_f32 v45, v45, v211
    dd 0xc8c7a72e, 0x2e2fa72f    ; 033d8: v_dual_mul_f32 v46, v46, v211 :: v_dual_mul_f32 v47, v47, v211
    dd 0xc8c7a730, 0x3031a731    ; 033e0: v_dual_mul_f32 v48, v48, v211 :: v_dual_mul_f32 v49, v49, v211
    dd 0xc8c7a732, 0x3233a733    ; 033e8: v_dual_mul_f32 v50, v50, v211 :: v_dual_mul_f32 v51, v51, v211
    dd 0xc8c7a734, 0x3435a735    ; 033f0: v_dual_mul_f32 v52, v52, v211 :: v_dual_mul_f32 v53, v53, v211
    dd 0xc8c7a736, 0x3637a737    ; 033f8: v_dual_mul_f32 v54, v54, v211 :: v_dual_mul_f32 v55, v55, v211
    dd 0xc8c7a738, 0x3839a739    ; 03400: v_dual_mul_f32 v56, v56, v211 :: v_dual_mul_f32 v57, v57, v211
    dd 0xc8c7a73a, 0x3a3ba73b    ; 03408: v_dual_mul_f32 v58, v58, v211 :: v_dual_mul_f32 v59, v59, v211
    dd 0xc8c7a73c, 0x3c3da73d    ; 03410: v_dual_mul_f32 v60, v60, v211 :: v_dual_mul_f32 v61, v61, v211
    dd 0xc8c7a73e, 0x3e3fa73f    ; 03418: v_dual_mul_f32 v62, v62, v211 :: v_dual_mul_f32 v63, v63, v211
    dd 0xc8c7a740, 0x4041a741    ; 03420: v_dual_mul_f32 v64, v64, v211 :: v_dual_mul_f32 v65, v65, v211
    dd 0xc8c7a702, 0x0203a703    ; 03428: v_dual_mul_f32 v2, v2, v211 :: v_dual_mul_f32 v3, v3, v211
    dd 0xc8c7a704, 0x0405a705    ; 03430: v_dual_mul_f32 v4, v4, v211 :: v_dual_mul_f32 v5, v5, v211
    dd 0xc8c7a706, 0x0607a707    ; 03438: v_dual_mul_f32 v6, v6, v211 :: v_dual_mul_f32 v7, v7, v211
    dd 0xc8c7a708, 0x0809a709    ; 03440: v_dual_mul_f32 v8, v8, v211 :: v_dual_mul_f32 v9, v9, v211
    dd 0xc8c7a70a, 0x0a0ba70b    ; 03448: v_dual_mul_f32 v10, v10, v211 :: v_dual_mul_f32 v11, v11, v211
    dd 0xc8c7a70c, 0x0c0da70d    ; 03450: v_dual_mul_f32 v12, v12, v211 :: v_dual_mul_f32 v13, v13, v211
    dd 0xc8c7a70e, 0x0e0fa70f    ; 03458: v_dual_mul_f32 v14, v14, v211 :: v_dual_mul_f32 v15, v15, v211
    dd 0xc8c7a710, 0x1011a711    ; 03460: v_dual_mul_f32 v16, v16, v211 :: v_dual_mul_f32 v17, v17, v211
    dd 0xc8c7a712, 0x1213a713    ; 03468: v_dual_mul_f32 v18, v18, v211 :: v_dual_mul_f32 v19, v19, v211
    dd 0xc8c7a714, 0x1415a715    ; 03470: v_dual_mul_f32 v20, v20, v211 :: v_dual_mul_f32 v21, v21, v211
    dd 0xc8c7a716, 0x1617a717    ; 03478: v_dual_mul_f32 v22, v22, v211 :: v_dual_mul_f32 v23, v23, v211
    dd 0xc8c7a718, 0x1819a719    ; 03480: v_dual_mul_f32 v24, v24, v211 :: v_dual_mul_f32 v25, v25, v211
    dd 0xc8c7a71a, 0x1a1ba71b    ; 03488: v_dual_mul_f32 v26, v26, v211 :: v_dual_mul_f32 v27, v27, v211
    dd 0xc8c7a71c, 0x1c1da71d    ; 03490: v_dual_mul_f32 v28, v28, v211 :: v_dual_mul_f32 v29, v29, v211
    dd 0xc8c7a71e, 0x1e1fa71f    ; 03498: v_dual_mul_f32 v30, v30, v211 :: v_dual_mul_f32 v31, v31, v211
    dd 0xc8c7a720, 0x2021a721    ; 034a0: v_dual_mul_f32 v32, v32, v211 :: v_dual_mul_f32 v33, v33, v211
    dd 0xbf860041    ; 034a8: s_set_vgpr_msb 0x41
    dd 0x1003a701    ; 034ac: v_mul_f32_e32 v1 /*v257*/, v1 /*v257*/, v211
    dd 0xbf864140    ; 034b0: s_set_vgpr_msb 0x4140
    dd 0xcc3d0077, 0x8a028dd2    ; 034b4: v_fma_mix_f32_bf16 v119 /*v375*/, v210, v70, neg(0) op_sel_hi:[1,0,0]
    dd 0xbf864000    ; 034bc: s_set_vgpr_msb 0x4000
    dd 0xcc3d08d2, 0x8a028dd2    ; 034c0: v_fma_mix_f32_bf16 v210, v210, v70, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xbf860004    ; 034c8: s_set_vgpr_msb 4
    dd 0xcc2840d0, 0x1202f546    ; 034cc: v_pk_mul_f32 v[208:209], v[70:71], v[122:123] /*v[378:379]*/ op_sel_hi:[0,1]
    dd 0xbf860444    ; 034d4: s_set_vgpr_msb 0x444
    dd 0xcc28407a, 0x1202f946    ; 034d8: v_pk_mul_f32 v[122:123] /*v[378:379]*/, v[70:71], v[124:125] /*v[380:381]*/ op_sel_hi:[0,1]
    dd 0xbf864404    ; 034e0: s_set_vgpr_msb 0x4404
    dd 0xcc284046, 0x1202fd46    ; 034e4: v_pk_mul_f32 v[70:71], v[70:71], v[126:127] /*v[382:383]*/ op_sel_hi:[0,1]
    dd 0xbf860440    ; 034ec: s_set_vgpr_msb 0x440
    dd 0xcc28407c, 0x1203a9d6    ; 034f0: v_pk_mul_f32 v[124:125] /*v[380:381]*/, v[214:215], v[212:213] op_sel_hi:[0,1]
    dd 0xbf864044    ; 034f8: s_set_vgpr_msb 0x4044
    dd 0xcc28407e, 0x120301d6    ; 034fc: v_pk_mul_f32 v[126:127] /*v[382:383]*/, v[214:215], v[128:129] /*v[384:385]*/ op_sel_hi:[0,1]
    dd 0xcc284080, 0x120305d6    ; 03504: v_pk_mul_f32 v[128:129] /*v[384:385]*/, v[214:215], v[130:131] /*v[386:387]*/ op_sel_hi:[0,1]
    dd 0xcc284082, 0x120309d6    ; 0350c: v_pk_mul_f32 v[130:131] /*v[386:387]*/, v[214:215], v[132:133] /*v[388:389]*/ op_sel_hi:[0,1]
    dd 0xbf864440    ; 03514: s_set_vgpr_msb 0x4440
    dd 0xcc3d0079, 0x8a0291ca    ; 03518: v_fma_mix_f32_bf16 v121 /*v377*/, v202, v72, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d0890, 0x8a0291ca    ; 03520: v_fma_mix_f32_bf16 v144 /*v400*/, v202, v72, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xbf864000    ; 03528: s_set_vgpr_msb 0x4000
    dd 0xcc2840ca, 0x1203b148    ; 0352c: v_pk_mul_f32 v[202:203], v[72:73], v[216:217] op_sel_hi:[0,1]
    dd 0xbf860044    ; 03534: s_set_vgpr_msb 0x44
    dd 0xcc284084, 0x12030d48    ; 03538: v_pk_mul_f32 v[132:133] /*v[388:389]*/, v[72:73], v[134:135] /*v[390:391]*/ op_sel_hi:[0,1]
    dd 0xbf864404    ; 03540: s_set_vgpr_msb 0x4404
    dd 0xcc284048, 0x12031148    ; 03544: v_pk_mul_f32 v[72:73], v[72:73], v[136:137] /*v[392:393]*/ op_sel_hi:[0,1]
    dd 0xbf860440    ; 0354c: s_set_vgpr_msb 0x440
    dd 0xcc284086, 0x120399ce    ; 03550: v_pk_mul_f32 v[134:135] /*v[390:391]*/, v[206:207], v[204:205] op_sel_hi:[0,1]
    dd 0xbf864044    ; 03558: s_set_vgpr_msb 0x4044
    dd 0xcc284088, 0x120315ce    ; 0355c: v_pk_mul_f32 v[136:137] /*v[392:393]*/, v[206:207], v[138:139] /*v[394:395]*/ op_sel_hi:[0,1]
    dd 0xcc28408a, 0x120319ce    ; 03564: v_pk_mul_f32 v[138:139] /*v[394:395]*/, v[206:207], v[140:141] /*v[396:397]*/ op_sel_hi:[0,1]
    dd 0xcc28408c, 0x12031dce    ; 0356c: v_pk_mul_f32 v[140:141] /*v[396:397]*/, v[206:207], v[142:143] /*v[398:399]*/ op_sel_hi:[0,1]
    dd 0xbf864445    ; 03574: s_set_vgpr_msb 0x4445
    dd 0x10e4e972    ; 03578: v_mul_f32_e32 v114 /*v370*/, v114 /*v370*/, v116 /*v372*/
    dd 0xbf864500    ; 0357c: s_set_vgpr_msb 0x4500
    dd 0xd76d00d3, 0x0203a3d0    ; 03580: v_cvt_pk_bf16_f32 v211, v208, v209
    dd 0xbf860005    ; 03588: s_set_vgpr_msb 5
    dd 0xd76d00d4, 0x0202f77a    ; 0358c: v_cvt_pk_bf16_f32 v212, v122 /*v378*/, v123 /*v379*/
    dd 0xbf860500    ; 03594: s_set_vgpr_msb 0x500
    dd 0xd76d00d5, 0x02028f46    ; 03598: v_cvt_pk_bf16_f32 v213, v70, v71
    dd 0xbf860005    ; 035a0: s_set_vgpr_msb 5
    dd 0xd76d00d6, 0x0202fb7c    ; 035a4: v_cvt_pk_bf16_f32 v214, v124 /*v380*/, v125 /*v381*/
    dd 0xd76d00d7, 0x0202ff7e    ; 035ac: v_cvt_pk_bf16_f32 v215, v126 /*v382*/, v127 /*v383*/
    dd 0xd76d00d8, 0x02030380    ; 035b4: v_cvt_pk_bf16_f32 v216, v128 /*v384*/, v129 /*v385*/
    dd 0xd76d00d9, 0x02030782    ; 035bc: v_cvt_pk_bf16_f32 v217, v130 /*v386*/, v131 /*v387*/
    dd 0xbf860500    ; 035c4: s_set_vgpr_msb 0x500
    dd 0xd76d00cb, 0x020397ca    ; 035c8: v_cvt_pk_bf16_f32 v203, v202, v203
    dd 0xbf860005    ; 035d0: s_set_vgpr_msb 5
    dd 0xd76d00cc, 0x02030b84    ; 035d4: v_cvt_pk_bf16_f32 v204, v132 /*v388*/, v133 /*v389*/
    dd 0xbf860500    ; 035dc: s_set_vgpr_msb 0x500
    dd 0xd76d00cd, 0x02029348    ; 035e0: v_cvt_pk_bf16_f32 v205, v72, v73
    dd 0xbf860005    ; 035e8: s_set_vgpr_msb 5
    dd 0xd76d00ce, 0x02030f86    ; 035ec: v_cvt_pk_bf16_f32 v206, v134 /*v390*/, v135 /*v391*/
    dd 0xd76d00cf, 0x02031388    ; 035f4: v_cvt_pk_bf16_f32 v207, v136 /*v392*/, v137 /*v393*/
    dd 0xd76d00d0, 0x0203178a    ; 035fc: v_cvt_pk_bf16_f32 v208, v138 /*v394*/, v139 /*v395*/
    dd 0xd76d00d1, 0x02031b8c    ; 03604: v_cvt_pk_bf16_f32 v209, v140 /*v396*/, v141 /*v397*/
    dd 0xbf860501    ; 0360c: s_set_vgpr_msb 0x501
    dd 0xd76d00d2, 0x0203a577    ; 03610: v_cvt_pk_bf16_f32 v210, v119 /*v375*/, v210
    dd 0xbf860105    ; 03618: s_set_vgpr_msb 0x105
    dd 0xd76d00ca, 0x02032179    ; 0361c: v_cvt_pk_bf16_f32 v202, v121 /*v377*/, v144 /*v400*/
    dd 0xbf860541    ; 03624: s_set_vgpr_msb 0x541
    dd 0x7ee80378    ; 03628: v_mov_b32_e32 v116 /*v372*/, v120 /*v376*/
    dd 0xbf864100    ; 0362c: s_set_vgpr_msb 0x4100
    dd 0xbfa0fc47    ; 03630: s_branch 64583
