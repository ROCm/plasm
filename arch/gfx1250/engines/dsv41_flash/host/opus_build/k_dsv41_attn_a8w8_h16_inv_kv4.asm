; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT
; Attention with the window KV rows in FP4 and the rotation of the output in the same launch.
; LDS 152576 B, kernarg 184 B, code 25212 B. Layout: see arch/gfx1250/tools/co2plasm.py.
bits 64

; ---- kernel descriptor ----
    db 0x00, 0x54, 0x02, 0x00, 0x00, 0x00, 0x00, 0x00, 0xb8, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00
    db 0x00, 0x01, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00
    db 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x50, 0x0c, 0x00, 0x00
    db 0x1a, 0x00, 0x0f, 0xc0, 0x84, 0x01, 0x00, 0x00, 0x08, 0x04, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00
    times (256 - 64) db 0

; ---- code ----
    dd 0xb9800641, 0x00000001    ; 00000: s_setreg_imm32_b32 hwreg(HW_REG_WAVE_MODE, 25, 1), 1
    dd 0xbec00180    ; 00008: s_mov_b64 s[64:65], 0
    dd 0x7e000000    ; 0000c: v_nop
    dd 0xee174040, 0x00040000, 0x00000000    ; 00010: global_prefetch_b8 v0, s[64:65] scope:SCOPE_SE
    dd 0xb980081a, 0x00000002    ; 0001c: s_setreg_imm32_b32 hwreg(HW_REG_WAVE_SCHED_MODE, 0, 2), 2
    dd 0xbf850003    ; 00024: s_clause 0x3
    dd 0xf4105900, 0xf8000064    ; 00028: s_load_b128 s[100:103], s[0:1], 0x64 nv
    dd 0xf4108200, 0xf8000000    ; 00030: s_load_b512 s[8:23], s[0:1], 0x0 nv
    dd 0xf4106900, 0xf8000040    ; 00038: s_load_b256 s[36:43], s[0:1], 0x40 nv
    dd 0xf410a100, 0xf8000074    ; 00040: s_load_b96 s[4:6], s[0:1], 0x74 nv
    dd 0x9303ff72, 0x0004000c    ; 00048: s_bfe_u32 s3, ttmp6, 0x4000c
    dd 0x9307ff72, 0x00040010    ; 00050: s_bfe_u32 s7, ttmp6, 0x40010
    dd 0x81038103    ; 00058: s_add_co_i32 s3, s3, 1
    dd 0x8b028f72    ; 0005c: s_and_b32 s2, ttmp6, 15
    dd 0x81078107    ; 00060: s_add_co_i32 s7, s7, 1
    dd 0x96030375    ; 00064: s_mul_i32 s3, ttmp9, s3
    dd 0x9319ff72, 0x00040004    ; 00068: s_bfe_u32 s25, ttmp6, 0x40004
    dd 0x96070773    ; 00070: s_mul_i32 s7, ttmp7, s7
    dd 0x81020302    ; 00074: s_add_co_i32 s2, s2, s3
    dd 0x7e060500    ; 00078: v_readfirstlane_b32 s3, v0
    dd 0xb89a199c    ; 0007c: s_getreg_b32 s26, hwreg(HW_REG_IB_STS2, 6, 4)
    dd 0x81190719    ; 00080: s_add_co_i32 s25, s25, s7
    dd 0xbf06801a    ; 00084: s_cmp_eq_u32 s26, 0
    dd 0xbe9f0080    ; 00088: s_mov_b32 s31, 0
    dd 0x985e0275    ; 0008c: s_cselect_b32 s94, ttmp9, s2
    dd 0x98021973    ; 00090: s_cselect_b32 s2, ttmp7, s25
    dd 0x85218503    ; 00094: s_lshr_b32 s33, s3, 5
    dd 0x865f9f5e    ; 00098: s_ashr_i32 s95, s94, 31
    dd 0x84028402    ; 0009c: s_lshl_b32 s2, s2, 4
    dd 0xbfc70000    ; 000a0: s_wait_kmcnt 0x0
    dd 0x861b9f67    ; 000a4: s_ashr_i32 s27, s103, 31
    dd 0x84038221    ; 000a8: s_lshl_b32 s3, s33, 2
    dd 0xbe9a0067    ; 000ac: s_mov_b32 s26, s103
    dd 0x86239f04    ; 000b0: s_ashr_i32 s35, s4, 31
    dd 0x811e0203    ; 000b4: s_add_co_i32 s30, s3, s2
    dd 0xaa9a5e1a    ; 000b8: s_mul_u64 s[26:27], s[26:27], s[94:95]
    dd 0xbea20004    ; 000bc: s_mov_b32 s34, s4
    dd 0xa9881a08    ; 000c0: s_add_nc_u64 s[8:9], s[8:9], s[26:27]
    dd 0xbf860040    ; 000c4: s_set_vgpr_msb 64
    dd 0xd7610000, 0x02010003    ; 000c8: v_writelane_b32 v0 /*v256*/, s3, 0
    dd 0x9603ff21, 0x00000840    ; 000d0: s_mul_i32 s3, s33, 0x840
    dd 0xaaae1e22    ; 000d8: s_mul_u64 s[46:47], s[34:35], s[30:31]
    dd 0xb0340200    ; 000dc: s_movk_i32 s52, 0x200
    dd 0x812dff03, 0x00023300    ; 000e0: s_add_co_i32 s45, s3, 0x23300
    dd 0x80831f34    ; 000e8: s_sub_co_u32 s3, s52, s31
    dd 0xa9ae082e    ; 000ec: s_add_nc_u64 s[46:47], s[46:47], s[8:9]
    dd 0x8a328003    ; 000f0: s_max_i32 s50, s3, 0
    dd 0x80831e64    ; 000f4: s_sub_co_u32 s3, s100, s30
    dd 0xbe9d0004    ; 000f8: s_mov_b32 s29, s4
    dd 0x8b04ff2f, 0x01ffffff    ; 000fc: s_and_b32 s4, s47, 0x1ffffff
    dd 0x8a338003    ; 00104: s_max_i32 s51, s3, 0
    dd 0x85039033    ; 00108: s_lshr_b32 s3, s51, 16
    dd 0x859a9032    ; 0010c: s_lshr_b64 s[26:27], s[50:51], 16
    dd 0x84078264    ; 00110: s_lshl_b32 s7, s100, 2
    dd 0x84199032    ; 00114: s_lshl_b32 s25, s50, 16
    dd 0x8b1eff23, 0x0000ffff    ; 00118: s_and_b32 s30, s35, 0xffff
    dd 0x8c2fff04, 0x80000000    ; 00120: s_or_b32 s47, s4, 0x80000000
    dd 0x8c1bff03, 0x02000000    ; 00128: s_or_b32 s27, s3, 0x2000000
    dd 0xbf108014    ; 00130: s_cmp_eq_u64 s[20:21], 0
    dd 0x3602008f    ; 00134: v_and_b32_e32 v1 /*v257*/, 15, v0
    dd 0x980380c1    ; 00138: s_cselect_b32 s3, -1, 0
    dd 0xbeac0081    ; 0013c: s_mov_b32 s44, 1
    dd 0xd7610000, 0x02010203    ; 00140: v_writelane_b32 v0 /*v256*/, s3, 1
    dd 0x8b037e03    ; 00148: s_and_b32 s3, s3, exec_lo
    dd 0xbf864004    ; 0014c: s_set_vgpr_msb 0x4004
    dd 0x38020202    ; 00150: v_or_b32_e32 v1, s2, v1 /*v257*/
    dd 0xbe9c0084    ; 00154: s_mov_b32 s28, 4
    dd 0xbe9800ff, 0x07900000    ; 00158: s_mov_b32 s24, 0x7900000
    dd 0x98030780    ; 00160: s_cselect_b32 s3, 0, s7
    dd 0x8488825e    ; 00164: s_lshl_b64 s[8:9], s[94:95], 2
    dd 0xd0710001, 0x7c080000, 0x7c7c182c    ; 00168: tensor_load_to_lds s[44:47], s[24:31] scope:SCOPE_DEV
    dd 0x7e000000    ; 00174: v_nop
    dd 0xa99a0824    ; 00178: s_add_nc_u64 s[26:27], s[36:37], s[8:9]
    dd 0xbf860440    ; 0017c: s_set_vgpr_msb 0x440
    dd 0xd7610000, 0x02010408    ; 00180: v_writelane_b32 v0 /*v256*/, s8, 2
    dd 0xbf864000    ; 00188: s_set_vgpr_msb 0x4000
    dd 0x30020282    ; 0018c: v_lshlrev_b32_e32 v1, 2, v1
    dd 0xbeb0001f    ; 00190: s_mov_b32 s48, s31
    dd 0x84319903    ; 00194: s_lshl_b32 s49, s3, 25
    dd 0xa99c0828    ; 00198: s_add_nc_u64 s[28:29], s[40:41], s[8:9]
    dd 0x851e8703    ; 0019c: s_lshr_b32 s30, s3, 7
    dd 0xbf860040    ; 001a0: s_set_vgpr_msb 64
    dd 0xd7610000, 0x02010609    ; 001a4: v_writelane_b32 v0 /*v256*/, s9, 3
    dd 0xf400220d, 0xf8000000    ; 001ac: s_load_b64 s[8:9], s[26:27], 0x0
    dd 0xf400370e, 0xf8000000    ; 001b4: s_load_b64 s[92:93], s[28:29], 0x0
    dd 0xbfc50000    ; 001bc: s_wait_xcnt 0x0
    dd 0x8c9c3014    ; 001c0: s_or_b64 s[28:29], s[20:21], s[48:49]
    dd 0xbeb50090    ; 001c4: s_mov_b32 s53, 16
    dd 0xbf881f9f    ; 001c8: s_wait_alu depctr_va_vdst(1)
    dd 0xbf864000    ; 001cc: s_set_vgpr_msb 0x4000
    dd 0xc405007c, 0x40803801, 0x00000001    ; 001d0: buffer_load_b32 v1, v1, s[28:31], null offen
    dd 0xbfc70000    ; 001dc: s_wait_kmcnt 0x0
    dd 0x81e80809    ; 001e0: s_sub_co_i32 s104, s9, s8
    dd 0x81e05c5d    ; 001e4: s_sub_co_i32 s96, s93, s92
    dd 0x8103bf68    ; 001e8: s_add_co_i32 s3, s104, 63
    dd 0x8104bf60    ; 001ec: s_add_co_i32 s4, s96, 63
    dd 0x86079f03    ; 001f0: s_ashr_i32 s7, s3, 31
    dd 0x86099f04    ; 001f4: s_ashr_i32 s9, s4, 31
    dd 0x85079a07    ; 001f8: s_lshr_b32 s7, s7, 26
    dd 0x85099a09    ; 001fc: s_lshr_b32 s9, s9, 26
    dd 0x81030703    ; 00200: s_add_co_i32 s3, s3, s7
    dd 0x81040904    ; 00204: s_add_co_i32 s4, s4, s9
    dd 0x866b8603    ; 00208: s_ashr_i32 vcc_hi, s3, 6
    dd 0x86038604    ; 0020c: s_ashr_i32 s3, s4, 6
    dd 0xbf870499    ; 00210: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x81616b03    ; 00214: s_add_co_i32 s97, s3, vcc_hi
    dd 0xbf048161    ; 00218: s_cmp_lt_i32 s97, 1
    dd 0xbfa204ae    ; 0021c: s_cbranch_scc1 1198
    dd 0x861b9f05    ; 00220: s_ashr_i32 s27, s5, 31
    dd 0xbe9a0005    ; 00224: s_mov_b32 s26, s5
    dd 0xbf860004    ; 00228: s_set_vgpr_msb 4
    dd 0xd72c0002, 0x02020206    ; 0022c: v_mul_lo_u32 v2, s6, v1 /*v257*/
    dd 0x86099f08    ; 00234: s_ashr_i32 s9, s8, 31
    dd 0x86039f02    ; 00238: s_ashr_i32 s3, s2, 31
    dd 0x86079f06    ; 0023c: s_ashr_i32 s7, s6, 31
    dd 0x81940264    ; 00240: s_sub_co_i32 s20, s100, s2
    dd 0xaa9a5e1a    ; 00244: s_mul_u64 s[26:27], s[26:27], s[94:95]
    dd 0x86159f5c    ; 00248: s_ashr_i32 s21, s92, 31
    dd 0x84888208    ; 0024c: s_lshl_b64 s[8:9], s[8:9], 2
    dd 0xaa820206    ; 00250: s_mul_u64 s[2:3], s[6:7], s[2:3]
    dd 0x96061406    ; 00254: s_mul_i32 s6, s6, s20
    dd 0xbe94005c    ; 00258: s_mov_b32 s20, s92
    dd 0xa98a1a0a    ; 0025c: s_add_nc_u64 s[10:11], s[10:11], s[26:27]
    dd 0x841d9b68    ; 00260: s_lshl_b32 s29, s104, 27
    dd 0x84079906    ; 00264: s_lshl_b32 s7, s6, 25
    dd 0x851e8706    ; 00268: s_lshr_b32 s30, s6, 7
    dd 0xa9880826    ; 0026c: s_add_nc_u64 s[8:9], s[38:39], s[8:9]
    dd 0x84948214    ; 00270: s_lshl_b64 s[20:21], s[20:21], 2
    dd 0xbe86001f    ; 00274: s_mov_b32 s6, s31
    dd 0xbe9c001f    ; 00278: s_mov_b32 s28, s31
    dd 0xa982020a    ; 0027c: s_add_nc_u64 s[2:3], s[10:11], s[2:3]
    dd 0xa9a4142a    ; 00280: s_add_nc_u64 s[36:37], s[42:43], s[20:21]
    dd 0x8c941c08    ; 00284: s_or_b64 s[20:21], s[8:9], s[28:29]
    dd 0x8c9c0602    ; 00288: s_or_b64 s[28:29], s[2:3], s[6:7]
    dd 0xbf860440    ; 0028c: s_set_vgpr_msb 0x440
    dd 0xd7610000, 0x02010821    ; 00290: v_writelane_b32 v0 /*v256*/, s33, 4
    dd 0xbf881f9f    ; 00298: s_wait_alu depctr_va_vdst(1)
    dd 0xbf864000    ; 0029c: s_set_vgpr_msb 0x4000
    dd 0xc405c07c, 0x408038fa, 0x00000002    ; 002a0: buffer_load_b128 v[250:253], v2, s[28:31], null offen
    dd 0x80821f66    ; 002ac: s_sub_co_u32 s2, s102, s31
    dd 0xbfc50000    ; 002b0: s_wait_xcnt 0x0
    dd 0xbe9c0088    ; 002b4: s_mov_b32 s28, 8
    dd 0x80831f35    ; 002b8: s_sub_co_u32 s3, s53, s31
    dd 0xbf860040    ; 002bc: s_set_vgpr_msb 64
    dd 0xd7610000, 0x02010a00    ; 002c0: v_writelane_b32 v0 /*v256*/, s0, 5
    dd 0xf4105600, 0xf8000088    ; 002c8: s_load_b128 s[88:91], s[0:1], 0x88 nv
    dd 0xbeac001f    ; 002d0: s_mov_b32 s44, s31
    dd 0xbeb3001f    ; 002d4: s_mov_b32 s51, s31
    dd 0xbeb0001c    ; 002d8: s_mov_b32 s48, s28
    dd 0xd7610000, 0x02010c01    ; 002dc: v_writelane_b32 v0 /*v256*/, s1, 6
    dd 0xbfc50000    ; 002e4: s_wait_xcnt 0x0
    dd 0x80801f34    ; 002e8: s_sub_co_u32 s0, s52, s31
    dd 0x8a008000    ; 002ec: s_max_i32 s0, s0, 0
    dd 0x84199000    ; 002f0: s_lshl_b32 s25, s0, 16
    dd 0x84239b60    ; 002f4: s_lshl_b32 s35, s96, 27
    dd 0x8b11ff11, 0x01ffffff    ; 002f8: s_and_b32 s17, s17, 0x1ffffff
    dd 0xbea2001f    ; 00300: s_mov_b32 s34, s31
    dd 0x9362ff68, 0x00190005    ; 00304: s_bfe_u32 s98, s104, 0x190005
    dd 0x9328ff60, 0x00190005    ; 0030c: s_bfe_u32 s40, s96, 0x190005
    dd 0x8b13ff13, 0x01ffffff    ; 00314: s_and_b32 s19, s19, 0x1ffffff
    dd 0x8c57ff11, 0x80000000    ; 0031c: s_or_b32 s87, s17, 0x80000000
    dd 0x8ca22224    ; 00324: s_or_b64 s[34:35], s[36:37], s[34:35]
    dd 0xbe8400c1    ; 00328: s_mov_b32 s4, -1
    dd 0xbe93129f    ; 0032c: s_bitset1_b32 s19, 31
    dd 0xbed60010    ; 00330: s_mov_b32 s86, s16
    dd 0xbfc70000    ; 00334: s_wait_kmcnt 0x0
    dd 0x86019f5a    ; 00338: s_ashr_i32 s1, s90, 31
    dd 0x86059f5b    ; 0033c: s_ashr_i32 s5, s91, 31
    dd 0x8b1eff01, 0x0000ffff    ; 00340: s_and_b32 s30, s1, 0xffff
    dd 0x8a018002    ; 00348: s_max_i32 s1, s2, 0
    dd 0x85029001    ; 0034c: s_lshr_b32 s2, s1, 16
    dd 0x859a9000    ; 00350: s_lshr_b64 s[26:27], s[0:1], 16
    dd 0x8a008003    ; 00354: s_max_i32 s0, s3, 0
    dd 0x85ae9000    ; 00358: s_lshr_b64 s[46:47], s[0:1], 16
    dd 0x8b32ff05, 0x0000ffff    ; 0035c: s_and_b32 s50, s5, 0xffff
    dd 0x842d9000    ; 00364: s_lshl_b32 s45, s0, 16
    dd 0x8c2fff02, 0x00100000    ; 00368: s_or_b32 s47, s2, 0x100000
    dd 0xbeb1005b    ; 00370: s_mov_b32 s49, s91
    dd 0xd7610000, 0x02010e2c    ; 00374: v_writelane_b32 v0 /*v256*/, s44, 7
    dd 0x7e000500    ; 0037c: v_readfirstlane_b32 s0, v0
    dd 0x8c1bff02, 0x02000000    ; 00380: s_or_b32 s27, s2, 0x2000000
    dd 0xbe9d005a    ; 00388: s_mov_b32 s29, s90
    dd 0xd7610000, 0x0201102d    ; 0038c: v_writelane_b32 v0 /*v256*/, s45, 8
    dd 0x85218500    ; 00394: s_lshr_b32 s33, s0, 5
    dd 0xbf870009    ; 00398: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x84018d21    ; 0039c: s_lshl_b32 s1, s33, 13
    dd 0x84008821    ; 003a0: s_lshl_b32 s0, s33, 8
    dd 0xd7610000, 0x0201122e    ; 003a4: v_writelane_b32 v0 /*v256*/, s46, 9
    dd 0x8100ff00, 0x00008400    ; 003ac: s_add_co_i32 s0, s0, 0x8400
    dd 0x843c8421    ; 003b4: s_lshl_b32 s60, s33, 4
    dd 0xbf048168    ; 003b8: s_cmp_lt_i32 s104, 1
    dd 0x9655ff21, 0x00002100    ; 003bc: s_mul_i32 s85, s33, 0x2100
    dd 0xd7610000, 0x0201142f    ; 003c4: v_writelane_b32 v0 /*v256*/, s47, 10
    dd 0x985a80c1    ; 003cc: s_cselect_b32 s90, -1, 0
    dd 0xd7610000, 0x02011630    ; 003d0: v_writelane_b32 v0 /*v256*/, s48, 11
    dd 0xd7610000, 0x02011831    ; 003d8: v_writelane_b32 v0 /*v256*/, s49, 12
    dd 0xd7610000, 0x02011a32    ; 003e0: v_writelane_b32 v0 /*v256*/, s50, 13
    dd 0xd7610000, 0x02011c33    ; 003e8: v_writelane_b32 v0 /*v256*/, s51, 14
    dd 0xd7610000, 0x02011e01    ; 003f0: v_writelane_b32 v0 /*v256*/, s1, 15
    dd 0xd7610000, 0x02012000    ; 003f8: v_writelane_b32 v0 /*v256*/, s0, 16
    dd 0x84008621    ; 00400: s_lshl_b32 s0, s33, 6
    dd 0xbf028068    ; 00404: s_cmp_gt_i32 s104, 0
    dd 0x98016b80    ; 00408: s_cselect_b32 s1, 0, vcc_hi
    dd 0xd7610000, 0x02012228    ; 0040c: v_writelane_b32 v0 /*v256*/, s40, 17
    dd 0x98026068    ; 00414: s_cselect_b32 s2, s104, s96
    dd 0x980b8080    ; 00418: s_cselect_b32 s11, 0, 0
    dd 0x980a2862    ; 0041c: s_cselect_b32 s10, s98, s40
    dd 0x98092315    ; 00420: s_cselect_b32 s9, s21, s35
    dd 0x98082214    ; 00424: s_cselect_b32 s8, s20, s34
    dd 0x84038801    ; 00428: s_lshl_b32 s3, s1, 8
    dd 0x84018601    ; 0042c: s_lshl_b32 s1, s1, 6
    dd 0x81823c02    ; 00430: s_sub_co_i32 s2, s2, s60
    dd 0x81830300    ; 00434: s_sub_co_i32 s3, s0, s3
    dd 0x81010102    ; 00438: s_add_co_i32 s1, s2, s1
    dd 0xd7610000, 0x0201243c    ; 0043c: v_writelane_b32 v0 /*v256*/, s60, 18
    dd 0xbf028f01    ; 00444: s_cmp_gt_i32 s1, 15
    dd 0xf4128904, 0x06000000    ; 00448: s_buffer_load_b512 s[36:51], s[8:11], s3 offset:0x0 nv
    dd 0x980280c1    ; 00450: s_cselect_b32 s2, -1, 0
    dd 0x8b6a5a7e    ; 00454: s_and_b32 vcc_lo, exec_lo, s90
    dd 0xbfc70000    ; 00458: s_wait_kmcnt 0x0
    dd 0xbf864000    ; 0045c: s_set_vgpr_msb 0x4000
    dd 0xbfa30090    ; 00460: s_cbranch_vccz 144
    dd 0xbe8300c1    ; 00464: s_mov_b32 s3, -1
    dd 0x8b6a027e    ; 00468: s_and_b32 vcc_lo, exec_lo, s2
    dd 0xbfa30034    ; 0046c: s_cbranch_vccz 52
    dd 0xbf860001    ; 00470: s_set_vgpr_msb 1
    dd 0xd7600009, 0x02012100    ; 00474: v_readlane_b32 s9, v0 /*v256*/, 16
    dd 0xd7600034, 0x02010f00    ; 0047c: v_readlane_b32 s52, v0 /*v256*/, 7
    dd 0xd7600035, 0x02011100    ; 00484: v_readlane_b32 s53, v0 /*v256*/, 8
    dd 0xd7600036, 0x02011300    ; 0048c: v_readlane_b32 s54, v0 /*v256*/, 9
    dd 0xd7600037, 0x02011500    ; 00494: v_readlane_b32 s55, v0 /*v256*/, 10
    dd 0xd7600038, 0x02011700    ; 0049c: v_readlane_b32 s56, v0 /*v256*/, 11
    dd 0xd7600039, 0x02011900    ; 004a4: v_readlane_b32 s57, v0 /*v256*/, 12
    dd 0xd760003a, 0x02011b00    ; 004ac: v_readlane_b32 s58, v0 /*v256*/, 13
    dd 0xd760003b, 0x02011d00    ; 004b4: v_readlane_b32 s59, v0 /*v256*/, 14
    dd 0xbed400ff, 0xc0000001    ; 004bc: s_mov_b32 s84, 0xc0000001
    dd 0x8108ff55, 0x00001080    ; 004c4: s_add_co_i32 s8, s85, 0x1080
    dd 0xbe910009    ; 004cc: s_mov_b32 s17, s9
    dd 0xbe900054    ; 004d0: s_mov_b32 s16, s84
    dd 0xbe840154    ; 004d4: s_mov_b64 s[4:5], s[84:85]
    dd 0xbfcb000a    ; 004d8: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x28241854    ; 004dc: tensor_load_to_lds s[84:87], s[24:31], s[36:39], s[40:43]
    dd 0x7e000000    ; 004e8: v_nop
    dd 0xbe860156    ; 004ec: s_mov_b64 s[6:7], s[86:87]
    dd 0xbe850008    ; 004f0: s_mov_b32 s5, s8
    dd 0xbfcb000a    ; 004f4: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x28243410    ; 004f8: tensor_load_to_lds s[16:19], s[52:59], s[36:39], s[40:43]
    dd 0x7e000000    ; 00504: v_nop
    dd 0x8111ff09, 0x00000080    ; 00508: s_add_co_i32 s17, s9, 0x80
    dd 0xbfcb000a    ; 00510: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x302c1804    ; 00514: tensor_load_to_lds s[4:7], s[24:31], s[44:47], s[48:51]
    dd 0x7e000000    ; 00520: v_nop
    dd 0xbfcb000a    ; 00524: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x302c3410    ; 00528: tensor_load_to_lds s[16:19], s[52:59], s[44:47], s[48:51]
    dd 0x7e000000    ; 00534: v_nop
    dd 0xbe830080    ; 00538: s_mov_b32 s3, 0
    dd 0xbf860100    ; 0053c: s_set_vgpr_msb 0x100
    dd 0x8b037e03    ; 00540: s_and_b32 s3, s3, exec_lo
    dd 0x98038081    ; 00544: s_cselect_b32 s3, 1, 0
    dd 0xbf870009    ; 00548: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbf078103    ; 0054c: s_cmp_lg_u32 s3, 1
    dd 0xbfa20053    ; 00550: s_cbranch_scc1 83
    dd 0xbf028001    ; 00554: s_cmp_gt_i32 s1, 0
    dd 0xbf860001    ; 00558: s_set_vgpr_msb 1
    dd 0xd7600044, 0x02012100    ; 0055c: v_readlane_b32 s68, v0 /*v256*/, 16
    dd 0x98346624    ; 00564: s_cselect_b32 s52, s36, s102
    dd 0xbf028101    ; 00568: s_cmp_gt_i32 s1, 1
    dd 0xd760003c, 0x02010f00    ; 0056c: v_readlane_b32 s60, v0 /*v256*/, 7
    dd 0x98356625    ; 00574: s_cselect_b32 s53, s37, s102
    dd 0xbf028201    ; 00578: s_cmp_gt_i32 s1, 2
    dd 0xd760003d, 0x02011100    ; 0057c: v_readlane_b32 s61, v0 /*v256*/, 8
    dd 0x98366626    ; 00584: s_cselect_b32 s54, s38, s102
    dd 0xbf028301    ; 00588: s_cmp_gt_i32 s1, 3
    dd 0xd760003e, 0x02011300    ; 0058c: v_readlane_b32 s62, v0 /*v256*/, 9
    dd 0x98376627    ; 00594: s_cselect_b32 s55, s39, s102
    dd 0xbf028401    ; 00598: s_cmp_gt_i32 s1, 4
    dd 0xd760003f, 0x02011500    ; 0059c: v_readlane_b32 s63, v0 /*v256*/, 10
    dd 0x98386628    ; 005a4: s_cselect_b32 s56, s40, s102
    dd 0xbf028501    ; 005a8: s_cmp_gt_i32 s1, 5
    dd 0xd7600040, 0x02011700    ; 005ac: v_readlane_b32 s64, v0 /*v256*/, 11
    dd 0x98396629    ; 005b4: s_cselect_b32 s57, s41, s102
    dd 0xbf028601    ; 005b8: s_cmp_gt_i32 s1, 6
    dd 0xd7600041, 0x02011900    ; 005bc: v_readlane_b32 s65, v0 /*v256*/, 12
    dd 0x983a662a    ; 005c4: s_cselect_b32 s58, s42, s102
    dd 0xbf028701    ; 005c8: s_cmp_gt_i32 s1, 7
    dd 0xd7600042, 0x02011b00    ; 005cc: v_readlane_b32 s66, v0 /*v256*/, 13
    dd 0xd7600043, 0x02011d00    ; 005d4: v_readlane_b32 s67, v0 /*v256*/, 14
    dd 0xbed400ff, 0xc0000001    ; 005dc: s_mov_b32 s84, 0xc0000001
    dd 0x983b662b    ; 005e4: s_cselect_b32 s59, s43, s102
    dd 0xbe910044    ; 005e8: s_mov_b32 s17, s68
    dd 0xbe900054    ; 005ec: s_mov_b32 s16, s84
    dd 0xbf028801    ; 005f0: s_cmp_gt_i32 s1, 8
    dd 0xbfcb000a    ; 005f4: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x38341854    ; 005f8: tensor_load_to_lds s[84:87], s[24:31], s[52:55], s[56:59]
    dd 0x7e000000    ; 00604: v_nop
    dd 0xbfcb000a    ; 00608: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x38343c10    ; 0060c: tensor_load_to_lds s[16:19], s[60:67], s[52:55], s[56:59]
    dd 0x7e000000    ; 00618: v_nop
    dd 0x9834662c    ; 0061c: s_cselect_b32 s52, s44, s102
    dd 0xbf028901    ; 00620: s_cmp_gt_i32 s1, 9
    dd 0xbe880154    ; 00624: s_mov_b64 s[8:9], s[84:85]
    dd 0x9835662d    ; 00628: s_cselect_b32 s53, s45, s102
    dd 0xbf028a01    ; 0062c: s_cmp_gt_i32 s1, 10
    dd 0xbe870066    ; 00630: s_mov_b32 s7, s102
    dd 0x9836662e    ; 00634: s_cselect_b32 s54, s46, s102
    dd 0xbf028b01    ; 00638: s_cmp_gt_i32 s1, 11
    dd 0xbe8a0156    ; 0063c: s_mov_b64 s[10:11], s[86:87]
    dd 0x9837662f    ; 00640: s_cselect_b32 s55, s47, s102
    dd 0xbf028c01    ; 00644: s_cmp_gt_i32 s1, 12
    dd 0x98046630    ; 00648: s_cselect_b32 s4, s48, s102
    dd 0xbf028d01    ; 0064c: s_cmp_gt_i32 s1, 13
    dd 0x98056631    ; 00650: s_cselect_b32 s5, s49, s102
    dd 0xbf068f01    ; 00654: s_cmp_eq_u32 s1, 15
    dd 0x98066632    ; 00658: s_cselect_b32 s6, s50, s102
    dd 0x8109ff55, 0x00001080    ; 0065c: s_add_co_i32 s9, s85, 0x1080
    dd 0x8111ff44, 0x00000080    ; 00664: s_add_co_i32 s17, s68, 0x80
    dd 0xbfcb000a    ; 0066c: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x04341808    ; 00670: tensor_load_to_lds s[8:11], s[24:31], s[52:55], s[4:7]
    dd 0x7e000000    ; 0067c: v_nop
    dd 0xbfcb000a    ; 00680: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x04343c10    ; 00684: tensor_load_to_lds s[16:19], s[60:67], s[52:55], s[4:7]
    dd 0x7e000000    ; 00690: v_nop
    dd 0xd760003c, 0x02012500    ; 00694: v_readlane_b32 s60, v0 /*v256*/, 18
    dd 0xbf860100    ; 0069c: s_set_vgpr_msb 0x100
    dd 0xbe840080    ; 006a0: s_mov_b32 s4, 0
    dd 0xbf860041    ; 006a4: s_set_vgpr_msb 0x41
    dd 0xd7600003, 0x02011f00    ; 006a8: v_readlane_b32 s3, v0 /*v256*/, 15
    dd 0x8c05ff03, 0x00001500    ; 006b0: s_or_b32 s5, s3, 0x1500
    dd 0xd7610000, 0x02012604    ; 006b8: v_writelane_b32 v0 /*v256*/, s4, 19
    dd 0xd7610000, 0x02012805    ; 006c0: v_writelane_b32 v0 /*v256*/, s5, 20
    dd 0xd7610000, 0x02012a06    ; 006c8: v_writelane_b32 v0 /*v256*/, s6, 21
    dd 0xd7610000, 0x02012c07    ; 006d0: v_writelane_b32 v0 /*v256*/, s7, 22
    dd 0x8c05ff03, 0x00000400    ; 006d8: s_or_b32 s5, s3, 0x400
    dd 0xd7610000, 0x02012e04    ; 006e0: v_writelane_b32 v0 /*v256*/, s4, 23
    dd 0x8b037e04    ; 006e8: s_and_b32 s3, s4, exec_lo
    dd 0x98038081    ; 006ec: s_cselect_b32 s3, 1, 0
    dd 0xbf870009    ; 006f0: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbf078103    ; 006f4: s_cmp_lg_u32 s3, 1
    dd 0xd7610000, 0x02013005    ; 006f8: v_writelane_b32 v0 /*v256*/, s5, 24
    dd 0xd7610000, 0x02013206    ; 00700: v_writelane_b32 v0 /*v256*/, s6, 25
    dd 0xd7610000, 0x02013407    ; 00708: v_writelane_b32 v0 /*v256*/, s7, 26
    dd 0xbf864100    ; 00710: s_set_vgpr_msb 0x4100
    dd 0xbfa20131    ; 00714: s_cbranch_scc1 305
    dd 0xbe8b00c1    ; 00718: s_mov_b32 s11, -1
    dd 0x8b6a027e    ; 0071c: s_and_b32 vcc_lo, exec_lo, s2
    dd 0xbfa30070    ; 00720: s_cbranch_vccz 112
    dd 0x8b02ff0d, 0x01ffffff    ; 00724: s_and_b32 s2, s13, 0x1ffffff
    dd 0x86059f58    ; 0072c: s_ashr_i32 s5, s88, 31
    dd 0xbf860041    ; 00730: s_set_vgpr_msb 0x41
    dd 0xd7600048, 0x02012f00    ; 00734: v_readlane_b32 s72, v0 /*v256*/, 23
    dd 0xb0030100    ; 0073c: s_movk_i32 s3, 0x100
    dd 0xd7600049, 0x02013100    ; 00740: v_readlane_b32 s73, v0 /*v256*/, 24
    dd 0xd760004b, 0x02013500    ; 00748: v_readlane_b32 s75, v0 /*v256*/, 26
    dd 0x8b06ff0f, 0x01ffffff    ; 00750: s_and_b32 s6, s15, 0x1ffffff
    dd 0x86109f59    ; 00758: s_ashr_i32 s16, s89, 31
    dd 0xd7600044, 0x02012700    ; 0075c: v_readlane_b32 s68, v0 /*v256*/, 19
    dd 0xbe8b0080    ; 00764: s_mov_b32 s11, 0
    dd 0xbe8700a0    ; 00768: s_mov_b32 s7, 32
    dd 0xd7600047, 0x02012d00    ; 0076c: v_readlane_b32 s71, v0 /*v256*/, 22
    dd 0x8c4bff02, 0x80000000    ; 00774: s_or_b32 s75, s2, 0x80000000
    dd 0x8b0aff05, 0x0000ffff    ; 0077c: s_and_b32 s10, s5, 0xffff
    dd 0x80820b65    ; 00784: s_sub_co_u32 s2, s101, s11
    dd 0x80850b03    ; 00788: s_sub_co_u32 s5, s3, s11
    dd 0x8a038002    ; 0078c: s_max_i32 s3, s2, 0
    dd 0x85119003    ; 00790: s_lshr_b32 s17, s3, 16
    dd 0xd760004a, 0x02013300    ; 00794: v_readlane_b32 s74, v0 /*v256*/, 25
    dd 0x8c47ff06, 0x80000000    ; 0079c: s_or_b32 s71, s6, 0x80000000
    dd 0x8b3aff10, 0x0000ffff    ; 007a4: s_and_b32 s58, s16, 0xffff
    dd 0x80900b07    ; 007ac: s_sub_co_u32 s16, s7, s11
    dd 0x8a028005    ; 007b0: s_max_i32 s2, s5, 0
    dd 0x85869002    ; 007b4: s_lshr_b64 s[6:7], s[2:3], 16
    dd 0xbe880088    ; 007b8: s_mov_b32 s8, 8
    dd 0xbe8400ff, 0x07500000    ; 007bc: s_mov_b32 s4, 0x7500000
    dd 0xbec800ff, 0xc0000001    ; 007c4: s_mov_b32 s72, 0xc0000001
    dd 0xbe890058    ; 007cc: s_mov_b32 s9, s88
    dd 0xbeca000c    ; 007d0: s_mov_b32 s74, s12
    dd 0x84059002    ; 007d4: s_lshl_b32 s5, s2, 16
    dd 0x8c07ff11, 0x01000000    ; 007d8: s_or_b32 s7, s17, 0x1000000
    dd 0x8141ff49, 0x00000880    ; 007e0: s_add_co_i32 s65, s73, 0x880
    dd 0xd7600045, 0x02012900    ; 007e8: v_readlane_b32 s69, v0 /*v256*/, 20
    dd 0xd7600046, 0x02012b00    ; 007f0: v_readlane_b32 s70, v0 /*v256*/, 21
    dd 0xbec40048    ; 007f8: s_mov_b32 s68, s72
    dd 0xbec00048    ; 007fc: s_mov_b32 s64, s72
    dd 0xbebc0048    ; 00800: s_mov_b32 s60, s72
    dd 0xbfcb000a    ; 00804: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x28240448    ; 00808: tensor_load_to_lds s[72:75], s[4:11], s[36:39], s[40:43]
    dd 0x7e000000    ; 00814: v_nop
    dd 0xd7610000, 0x02012e48    ; 00818: v_writelane_b32 v0 /*v256*/, s72, 23
    dd 0x8a028010    ; 00820: s_max_i32 s2, s16, 0
    dd 0x85b69002    ; 00824: s_lshr_b64 s[54:55], s[2:3], 16
    dd 0xbeb90059    ; 00828: s_mov_b32 s57, s89
    dd 0xbec6000e    ; 0082c: s_mov_b32 s70, s14
    dd 0xd7610000, 0x02013049    ; 00830: v_writelane_b32 v0 /*v256*/, s73, 24
    dd 0xbeb4000b    ; 00838: s_mov_b32 s52, s11
    dd 0xbeb80008    ; 0083c: s_mov_b32 s56, s8
    dd 0xbebb000b    ; 00840: s_mov_b32 s59, s11
    dd 0x84359002    ; 00844: s_lshl_b32 s53, s2, 16
    dd 0xd7610000, 0x0201324a    ; 00848: v_writelane_b32 v0 /*v256*/, s74, 25
    dd 0x8c37ff11, 0x00200000    ; 00850: s_or_b32 s55, s17, 0x200000
    dd 0xbec2000c    ; 00858: s_mov_b32 s66, s12
    dd 0xbec3004b    ; 0085c: s_mov_b32 s67, s75
    dd 0x813dff45, 0x00000100    ; 00860: s_add_co_i32 s61, s69, 0x100
    dd 0xd7610000, 0x0201344b    ; 00868: v_writelane_b32 v0 /*v256*/, s75, 26
    dd 0xbebe000e    ; 00870: s_mov_b32 s62, s14
    dd 0xbfcb000a    ; 00874: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x28243444    ; 00878: tensor_load_to_lds s[68:71], s[52:59], s[36:39], s[40:43]
    dd 0x7e000000    ; 00884: v_nop
    dd 0xbfcb000a    ; 00888: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x302c0440    ; 0088c: tensor_load_to_lds s[64:67], s[4:11], s[44:47], s[48:51]
    dd 0x7e000000    ; 00898: v_nop
    dd 0xd7610000, 0x02012644    ; 0089c: v_writelane_b32 v0 /*v256*/, s68, 19
    dd 0xbebf0047    ; 008a4: s_mov_b32 s63, s71
    dd 0xbfcb000a    ; 008a8: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x302c343c    ; 008ac: tensor_load_to_lds s[60:63], s[52:59], s[44:47], s[48:51]
    dd 0x7e000000    ; 008b8: v_nop
    dd 0xd7610000, 0x02012845    ; 008bc: v_writelane_b32 v0 /*v256*/, s69, 20
    dd 0xd7610000, 0x02012a46    ; 008c4: v_writelane_b32 v0 /*v256*/, s70, 21
    dd 0xd7610000, 0x02012c47    ; 008cc: v_writelane_b32 v0 /*v256*/, s71, 22
    dd 0xbf870001    ; 008d4: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd760003c, 0x02012500    ; 008d8: v_readlane_b32 s60, v0 /*v256*/, 18
    dd 0xbf864100    ; 008e0: s_set_vgpr_msb 0x4100
    dd 0x8b027e0b    ; 008e4: s_and_b32 s2, s11, exec_lo
    dd 0x98028081    ; 008e8: s_cselect_b32 s2, 1, 0
    dd 0xbf870009    ; 008ec: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbf078102    ; 008f0: s_cmp_lg_u32 s2, 1
    dd 0xbfa200b9    ; 008f4: s_cbranch_scc1 185
    dd 0xbf048101    ; 008f8: s_cmp_lt_i32 s1, 1
    dd 0xbfa2160d    ; 008fc: s_cbranch_scc1 5645
    dd 0xbf048201    ; 00900: s_cmp_lt_i32 s1, 2
    dd 0xbfa2160e    ; 00904: s_cbranch_scc1 5646
    dd 0xbf048301    ; 00908: s_cmp_lt_i32 s1, 3
    dd 0xbfa2160f    ; 0090c: s_cbranch_scc1 5647
    dd 0xbf048401    ; 00910: s_cmp_lt_i32 s1, 4
    dd 0xbfa21610    ; 00914: s_cbranch_scc1 5648
    dd 0xbf048501    ; 00918: s_cmp_lt_i32 s1, 5
    dd 0xbfa21611    ; 0091c: s_cbranch_scc1 5649
    dd 0xbf048601    ; 00920: s_cmp_lt_i32 s1, 6
    dd 0xbfa21612    ; 00924: s_cbranch_scc1 5650
    dd 0xbf048701    ; 00928: s_cmp_lt_i32 s1, 7
    dd 0xbfa21613    ; 0092c: s_cbranch_scc1 5651
    dd 0xbf048801    ; 00930: s_cmp_lt_i32 s1, 8
    dd 0xbfa10001    ; 00934: s_cbranch_scc0 1
    dd 0xbeab0065    ; 00938: s_mov_b32 s43, s101
    dd 0xbf860041    ; 0093c: s_set_vgpr_msb 0x41
    dd 0xd7600044, 0x02012f00    ; 00940: v_readlane_b32 s68, v0 /*v256*/, 23
    dd 0xd7600045, 0x02013100    ; 00948: v_readlane_b32 s69, v0 /*v256*/, 24
    dd 0x8b02ff0d, 0x01ffffff    ; 00950: s_and_b32 s2, s13, 0x1ffffff
    dd 0xbe8b0080    ; 00958: s_mov_b32 s11, 0
    dd 0xd7600047, 0x02013500    ; 0095c: v_readlane_b32 s71, v0 /*v256*/, 26
    dd 0x8c47ff02, 0x80000000    ; 00964: s_or_b32 s71, s2, 0x80000000
    dd 0xbeb4000b    ; 0096c: s_mov_b32 s52, s11
    dd 0xd7600040, 0x02012700    ; 00970: v_readlane_b32 s64, v0 /*v256*/, 19
    dd 0xbeb50045    ; 00978: s_mov_b32 s53, s69
    dd 0xbeb70047    ; 0097c: s_mov_b32 s55, s71
    dd 0xd7600046, 0x02013300    ; 00980: v_readlane_b32 s70, v0 /*v256*/, 25
    dd 0xd7600041, 0x02012900    ; 00988: v_readlane_b32 s65, v0 /*v256*/, 20
    dd 0xd7600042, 0x02012b00    ; 00990: v_readlane_b32 s66, v0 /*v256*/, 21
    dd 0xd7600043, 0x02012d00    ; 00998: v_readlane_b32 s67, v0 /*v256*/, 22
    dd 0xd7610000, 0x02012e34    ; 009a0: v_writelane_b32 v0 /*v256*/, s52, 23
    dd 0x86059f58    ; 009a8: s_ashr_i32 s5, s88, 31
    dd 0xb0030100    ; 009ac: s_movk_i32 s3, 0x100
    dd 0x8b06ff0f, 0x01ffffff    ; 009b0: s_and_b32 s6, s15, 0x1ffffff
    dd 0xbe8700a0    ; 009b8: s_mov_b32 s7, 32
    dd 0xd7610000, 0x02013035    ; 009bc: v_writelane_b32 v0 /*v256*/, s53, 24
    dd 0x86099f59    ; 009c4: s_ashr_i32 s9, s89, 31
    dd 0x8b0aff05, 0x0000ffff    ; 009c8: s_and_b32 s10, s5, 0xffff
    dd 0x80820b65    ; 009d0: s_sub_co_u32 s2, s101, s11
    dd 0x80850b03    ; 009d4: s_sub_co_u32 s5, s3, s11
    dd 0xd7610000, 0x02013236    ; 009d8: v_writelane_b32 v0 /*v256*/, s54, 25
    dd 0x8a038002    ; 009e0: s_max_i32 s3, s2, 0
    dd 0x85119003    ; 009e4: s_lshr_b32 s17, s3, 16
    dd 0xbe880088    ; 009e8: s_mov_b32 s8, 8
    dd 0xbec400ff, 0xc0000001    ; 009ec: s_mov_b32 s68, 0xc0000001
    dd 0x8c43ff06, 0x80000000    ; 009f4: s_or_b32 s67, s6, 0x80000000
    dd 0x80900b07    ; 009fc: s_sub_co_u32 s16, s7, s11
    dd 0x8a028005    ; 00a00: s_max_i32 s2, s5, 0
    dd 0x85869002    ; 00a04: s_lshr_b64 s[6:7], s[2:3], 16
    dd 0xbe8400ff, 0x07500000    ; 00a08: s_mov_b32 s4, 0x7500000
    dd 0x8b3aff09, 0x0000ffff    ; 00a10: s_and_b32 s58, s9, 0xffff
    dd 0xbe890058    ; 00a18: s_mov_b32 s9, s88
    dd 0xbec6000c    ; 00a1c: s_mov_b32 s70, s12
    dd 0x84059002    ; 00a20: s_lshl_b32 s5, s2, 16
    dd 0x8c07ff11, 0x01000000    ; 00a24: s_or_b32 s7, s17, 0x1000000
    dd 0x8a028010    ; 00a2c: s_max_i32 s2, s16, 0
    dd 0xd7610000, 0x02013437    ; 00a30: v_writelane_b32 v0 /*v256*/, s55, 26
    dd 0x85b69002    ; 00a38: s_lshr_b64 s[54:55], s[2:3], 16
    dd 0xbeb90059    ; 00a3c: s_mov_b32 s57, s89
    dd 0xbec2000e    ; 00a40: s_mov_b32 s66, s14
    dd 0xbeb80008    ; 00a44: s_mov_b32 s56, s8
    dd 0xbebb000b    ; 00a48: s_mov_b32 s59, s11
    dd 0xbec00044    ; 00a4c: s_mov_b32 s64, s68
    dd 0x84359002    ; 00a50: s_lshl_b32 s53, s2, 16
    dd 0x8c37ff11, 0x00200000    ; 00a54: s_or_b32 s55, s17, 0x200000
    dd 0xbfcb000a    ; 00a5c: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x28240444    ; 00a60: tensor_load_to_lds s[68:71], s[4:11], s[36:39], s[40:43]
    dd 0x7e000000    ; 00a6c: v_nop
    dd 0xbfcb000a    ; 00a70: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x28243440    ; 00a74: tensor_load_to_lds s[64:67], s[52:59], s[36:39], s[40:43]
    dd 0x7e000000    ; 00a80: v_nop
    dd 0xbe850041    ; 00a84: s_mov_b32 s5, s65
    dd 0xbe870043    ; 00a88: s_mov_b32 s7, s67
    dd 0xd7610000, 0x02012604    ; 00a8c: v_writelane_b32 v0 /*v256*/, s4, 19
    dd 0xbf048901    ; 00a94: s_cmp_lt_i32 s1, 9
    dd 0xd7610000, 0x02012805    ; 00a98: v_writelane_b32 v0 /*v256*/, s5, 20
    dd 0xd7610000, 0x02012a06    ; 00aa0: v_writelane_b32 v0 /*v256*/, s6, 21
    dd 0xd7610000, 0x02012c07    ; 00aa8: v_writelane_b32 v0 /*v256*/, s7, 22
    dd 0xbf864100    ; 00ab0: s_set_vgpr_msb 0x4100
    dd 0xbfa215b5    ; 00ab4: s_cbranch_scc1 5557
    dd 0xbf048a01    ; 00ab8: s_cmp_lt_i32 s1, 10
    dd 0xbfa215b6    ; 00abc: s_cbranch_scc1 5558
    dd 0xbf048b01    ; 00ac0: s_cmp_lt_i32 s1, 11
    dd 0xbfa215b7    ; 00ac4: s_cbranch_scc1 5559
    dd 0xbf048c01    ; 00ac8: s_cmp_lt_i32 s1, 12
    dd 0xbfa215b8    ; 00acc: s_cbranch_scc1 5560
    dd 0xbf048d01    ; 00ad0: s_cmp_lt_i32 s1, 13
    dd 0xbfa215b9    ; 00ad4: s_cbranch_scc1 5561
    dd 0xbf048e01    ; 00ad8: s_cmp_lt_i32 s1, 14
    dd 0xbfa215ba    ; 00adc: s_cbranch_scc1 5562
    dd 0xbf078f01    ; 00ae0: s_cmp_lg_u32 s1, 15
    dd 0xbfa10001    ; 00ae4: s_cbranch_scc0 1
    dd 0xbeb20065    ; 00ae8: s_mov_b32 s50, s101
    dd 0xbf860001    ; 00aec: s_set_vgpr_msb 1
    dd 0xd7600024, 0x02012f00    ; 00af0: v_readlane_b32 s36, v0 /*v256*/, 23
    dd 0xd7600025, 0x02013100    ; 00af8: v_readlane_b32 s37, v0 /*v256*/, 24
    dd 0xd7600027, 0x02013500    ; 00b00: v_readlane_b32 s39, v0 /*v256*/, 26
    dd 0x80830b65    ; 00b08: s_sub_co_u32 s3, s101, s11
    dd 0xd7600028, 0x02012700    ; 00b0c: v_readlane_b32 s40, v0 /*v256*/, 19
    dd 0xb0010100    ; 00b14: s_movk_i32 s1, 0x100
    dd 0xbe8200a0    ; 00b18: s_mov_b32 s2, 32
    dd 0x8a038003    ; 00b1c: s_max_i32 s3, s3, 0
    dd 0x85119003    ; 00b20: s_lshr_b32 s17, s3, 16
    dd 0xd7600029, 0x02012900    ; 00b24: v_readlane_b32 s41, v0 /*v256*/, 20
    dd 0xd760002b, 0x02012d00    ; 00b2c: v_readlane_b32 s43, v0 /*v256*/, 22
    dd 0xd7600026, 0x02013300    ; 00b34: v_readlane_b32 s38, v0 /*v256*/, 25
    dd 0x80810b01    ; 00b3c: s_sub_co_u32 s1, s1, s11
    dd 0x80900b02    ; 00b40: s_sub_co_u32 s16, s2, s11
    dd 0x8a028001    ; 00b44: s_max_i32 s2, s1, 0
    dd 0x85869002    ; 00b48: s_lshr_b64 s[6:7], s[2:3], 16
    dd 0xbe8400ff, 0x07500000    ; 00b4c: s_mov_b32 s4, 0x7500000
    dd 0xb7a50880    ; 00b54: s_addk_co_i32 s37, 0x880
    dd 0xbea400ff, 0xc0000001    ; 00b58: s_mov_b32 s36, 0xc0000001
    dd 0xbe890058    ; 00b60: s_mov_b32 s9, s88
    dd 0xbeb30065    ; 00b64: s_mov_b32 s51, s101
    dd 0xbea6000c    ; 00b68: s_mov_b32 s38, s12
    dd 0x84059002    ; 00b6c: s_lshl_b32 s5, s2, 16
    dd 0x8c07ff11, 0x01000000    ; 00b70: s_or_b32 s7, s17, 0x1000000
    dd 0x8a028010    ; 00b78: s_max_i32 s2, s16, 0
    dd 0xbfcb000a    ; 00b7c: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x302c0424    ; 00b80: tensor_load_to_lds s[36:39], s[4:11], s[44:47], s[48:51]
    dd 0x7e000000    ; 00b8c: v_nop
    dd 0x85869002    ; 00b90: s_lshr_b64 s[6:7], s[2:3], 16
    dd 0xbe84000b    ; 00b94: s_mov_b32 s4, s11
    dd 0x84059002    ; 00b98: s_lshl_b32 s5, s2, 16
    dd 0xbe890059    ; 00b9c: s_mov_b32 s9, s89
    dd 0xbe8a003a    ; 00ba0: s_mov_b32 s10, s58
    dd 0xbea7002b    ; 00ba4: s_mov_b32 s39, s43
    dd 0x8125ff29, 0x00000100    ; 00ba8: s_add_co_i32 s37, s41, 0x100
    dd 0xbea6000e    ; 00bb0: s_mov_b32 s38, s14
    dd 0x8c07ff11, 0x00200000    ; 00bb4: s_or_b32 s7, s17, 0x200000
    dd 0xd760002a, 0x02012b00    ; 00bbc: v_readlane_b32 s42, v0 /*v256*/, 21
    dd 0xbfcb000a    ; 00bc4: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x302c0424    ; 00bc8: tensor_load_to_lds s[36:39], s[4:11], s[44:47], s[48:51]
    dd 0x7e000000    ; 00bd4: v_nop
    dd 0xbf860100    ; 00bd8: s_set_vgpr_msb 0x100
    dd 0xbf860001    ; 00bdc: s_set_vgpr_msb 1
    dd 0xbf870001    ; 00be0: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd7600001, 0x02012300    ; 00be4: v_readlane_b32 s1, v0 /*v256*/, 17
    dd 0x36b0009f    ; 00bec: v_and_b32_e32 v88, 31, v0
    dd 0xbf02c068    ; 00bf0: s_cmp_gt_i32 s104, 64
    dd 0x36b20090    ; 00bf4: v_and_b32_e32 v89, 16, v0
    dd 0x98078080    ; 00bf8: s_cselect_b32 s7, 0, 0
    dd 0x98060162    ; 00bfc: s_cselect_b32 s6, s98, s1
    dd 0x98016b80    ; 00c00: s_cselect_b32 s1, 0, vcc_hi
    dd 0x98052315    ; 00c04: s_cselect_b32 s5, s21, s35
    dd 0x98042214    ; 00c08: s_cselect_b32 s4, s20, s34
    dd 0x98026068    ; 00c0c: s_cselect_b32 s2, s104, s96
    dd 0x84088801    ; 00c10: s_lshl_b32 s8, s1, 8
    dd 0xbf88ff83    ; 00c14: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd7026a02, 0x0202b090    ; 00c18: v_subrev_co_u32 v2, vcc_lo, 16, v88
    dd 0x81880800    ; 00c20: s_sub_co_i32 s8, s0, s8
    dd 0x84018601    ; 00c24: s_lshl_b32 s1, s1, 6
    dd 0xb7880100    ; 00c28: s_addk_co_i32 s8, 0x100
    dd 0xf4128902, 0x10000000    ; 00c2c: s_buffer_load_b512 s[36:51], s[4:7], s8 offset:0x0 nv
    dd 0xbfcb0004    ; 00c34: s_wait_tensorcnt 0x4
    dd 0xbf860140    ; 00c38: s_set_vgpr_msb 0x140
    dd 0xbe804ec1    ; 00c3c: s_barrier_signal -1
    dd 0x020cb102    ; 00c40: v_cndmask_b32_e32 v6 /*v262*/, v2, v88, vcc_lo
    dd 0x81823c02    ; 00c44: s_sub_co_i32 s2, s2, s60
    dd 0xbe8300c1    ; 00c48: s_mov_b32 s3, -1
    dd 0x81010201    ; 00c4c: s_add_co_i32 s1, s1, s2
    dd 0xbf864004    ; 00c50: s_set_vgpr_msb 0x4004
    dd 0x12b60cff, 0x00000210    ; 00c54: v_mul_i32_i24_e32 v91, 0x210, v6 /*v262*/
    dd 0x8181c001    ; 00c5c: s_sub_co_i32 s1, s1, 64
    dd 0xbf870009    ; 00c60: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbf028f01    ; 00c64: s_cmp_gt_i32 s1, 15
    dd 0xbf860400    ; 00c68: s_set_vgpr_msb 0x400
    dd 0xbf870001    ; 00c6c: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd6550002, 0x03feb35b, 0x00023300    ; 00c70: v_add3_u32 v2, v91, v89, 0x23300
    dd 0x980280c1    ; 00c7c: s_cselect_b32 s2, -1, 0
    dd 0xbf04ff68, 0x00000041    ; 00c80: s_cmp_lt_i32 s104, 0x41
    dd 0xbf94ffff    ; 00c88: s_barrier_wait 0xffff
    dd 0xbf880f9f    ; 00c8c: s_wait_alu depctr_va_vdst(0)
    dd 0xbf860040    ; 00c90: s_set_vgpr_msb 64
    dd 0xdbfc0000, 0x62000002    ; 00c94: ds_load_b128 v[98:101] /*v[354:357]*/, v2
    dd 0xdbfc0020, 0x66000002    ; 00c9c: ds_load_b128 v[102:105] /*v[358:361]*/, v2 offset:32
    dd 0xdbfc0040, 0x6a000002    ; 00ca4: ds_load_b128 v[106:109] /*v[362:365]*/, v2 offset:64
    dd 0xdbfc0060, 0x6e000002    ; 00cac: ds_load_b128 v[110:113] /*v[366:369]*/, v2 offset:96
    dd 0xdbfc0080, 0x72000002    ; 00cb4: ds_load_b128 v[114:117] /*v[370:373]*/, v2 offset:128
    dd 0xdbfc00a0, 0x76000002    ; 00cbc: ds_load_b128 v[118:121] /*v[374:377]*/, v2 offset:160
    dd 0xdbfc00c0, 0x7a000002    ; 00cc4: ds_load_b128 v[122:125] /*v[378:381]*/, v2 offset:192
    dd 0xdbfc00e0, 0x7e000002    ; 00ccc: ds_load_b128 v[126:129] /*v[382:385]*/, v2 offset:224
    dd 0xbf864000    ; 00cd4: s_set_vgpr_msb 0x4000
    dd 0xdbfc0100, 0x62000002    ; 00cd8: ds_load_b128 v[98:101], v2 offset:256
    dd 0xdbfc0120, 0x66000002    ; 00ce0: ds_load_b128 v[102:105], v2 offset:288
    dd 0xdbfc0140, 0x6a000002    ; 00ce8: ds_load_b128 v[106:109], v2 offset:320
    dd 0xdbfc0160, 0x6e000002    ; 00cf0: ds_load_b128 v[110:113], v2 offset:352
    dd 0xdbfc0180, 0x72000002    ; 00cf8: ds_load_b128 v[114:117], v2 offset:384
    dd 0xdbfc01a0, 0x76000002    ; 00d00: ds_load_b128 v[118:121], v2 offset:416
    dd 0xdbfc01c0, 0x7a000002    ; 00d08: ds_load_b128 v[122:125], v2 offset:448
    dd 0xdbfc01e0, 0x7e000002    ; 00d10: ds_load_b128 v[126:129], v2 offset:480
    dd 0xbfc70000    ; 00d18: s_wait_kmcnt 0x0
    dd 0xbfa1009a    ; 00d1c: s_cbranch_scc0 154
    dd 0x8b6a027e    ; 00d20: s_and_b32 vcc_lo, exec_lo, s2
    dd 0xbfa30039    ; 00d24: s_cbranch_vccz 57
    dd 0xbed400ff, 0xc0000001    ; 00d28: s_mov_b32 s84, 0xc0000001
    dd 0x8134ff55, 0x00008800    ; 00d30: s_add_co_i32 s52, s85, 0x8800
    dd 0x8135ff55, 0x00009880    ; 00d38: s_add_co_i32 s53, s85, 0x9880
    dd 0xbf860001    ; 00d40: s_set_vgpr_msb 1
    dd 0xd760003d, 0x02012100    ; 00d44: v_readlane_b32 s61, v0 /*v256*/, 16
    dd 0xbe840154    ; 00d4c: s_mov_b64 s[4:5], s[84:85]
    dd 0xbe880154    ; 00d50: s_mov_b64 s[8:9], s[84:85]
    dd 0xbe850034    ; 00d54: s_mov_b32 s5, s52
    dd 0xbe890035    ; 00d58: s_mov_b32 s9, s53
    dd 0xd7600034, 0x02010f00    ; 00d5c: v_readlane_b32 s52, v0 /*v256*/, 7
    dd 0xd7600035, 0x02011100    ; 00d64: v_readlane_b32 s53, v0 /*v256*/, 8
    dd 0xd7600036, 0x02011300    ; 00d6c: v_readlane_b32 s54, v0 /*v256*/, 9
    dd 0xd7600037, 0x02011500    ; 00d74: v_readlane_b32 s55, v0 /*v256*/, 10
    dd 0xd7600038, 0x02011700    ; 00d7c: v_readlane_b32 s56, v0 /*v256*/, 11
    dd 0xd7600039, 0x02011900    ; 00d84: v_readlane_b32 s57, v0 /*v256*/, 12
    dd 0xd760003a, 0x02011b00    ; 00d8c: v_readlane_b32 s58, v0 /*v256*/, 13
    dd 0xd760003b, 0x02011d00    ; 00d94: v_readlane_b32 s59, v0 /*v256*/, 14
    dd 0xbe860156    ; 00d9c: s_mov_b64 s[6:7], s[86:87]
    dd 0x8111ff3d, 0x00008800    ; 00da0: s_add_co_i32 s17, s61, 0x8800
    dd 0xbe900054    ; 00da8: s_mov_b32 s16, s84
    dd 0xbe8a0156    ; 00dac: s_mov_b64 s[10:11], s[86:87]
    dd 0xd0710001, 0x7c000000, 0x28241804    ; 00db0: tensor_load_to_lds s[4:7], s[24:31], s[36:39], s[40:43]
    dd 0x7e000000    ; 00dbc: v_nop
    dd 0xbfcb000a    ; 00dc0: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x28243410    ; 00dc4: tensor_load_to_lds s[16:19], s[52:59], s[36:39], s[40:43]
    dd 0x7e000000    ; 00dd0: v_nop
    dd 0x8111ff3d, 0x00008880    ; 00dd4: s_add_co_i32 s17, s61, 0x8880
    dd 0xbfcb000a    ; 00ddc: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x302c1808    ; 00de0: tensor_load_to_lds s[8:11], s[24:31], s[44:47], s[48:51]
    dd 0x7e000000    ; 00dec: v_nop
    dd 0xbfcb000a    ; 00df0: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x302c3410    ; 00df4: tensor_load_to_lds s[16:19], s[52:59], s[44:47], s[48:51]
    dd 0x7e000000    ; 00e00: v_nop
    dd 0xbe830080    ; 00e04: s_mov_b32 s3, 0
    dd 0xbf860100    ; 00e08: s_set_vgpr_msb 0x100
    dd 0x8b037e03    ; 00e0c: s_and_b32 s3, s3, exec_lo
    dd 0x98038081    ; 00e10: s_cselect_b32 s3, 1, 0
    dd 0xbf870009    ; 00e14: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbf078103    ; 00e18: s_cmp_lg_u32 s3, 1
    dd 0xbfa20059    ; 00e1c: s_cbranch_scc1 89
    dd 0xbf028001    ; 00e20: s_cmp_gt_i32 s1, 0
    dd 0xbed400ff, 0xc0000001    ; 00e24: s_mov_b32 s84, 0xc0000001
    dd 0x98346624    ; 00e2c: s_cselect_b32 s52, s36, s102
    dd 0xbf028101    ; 00e30: s_cmp_gt_i32 s1, 1
    dd 0xbe880154    ; 00e34: s_mov_b64 s[8:9], s[84:85]
    dd 0x98356625    ; 00e38: s_cselect_b32 s53, s37, s102
    dd 0xbf028201    ; 00e3c: s_cmp_gt_i32 s1, 2
    dd 0xbf860001    ; 00e40: s_set_vgpr_msb 1
    dd 0xd7600009, 0x02012100    ; 00e44: v_readlane_b32 s9, v0 /*v256*/, 16
    dd 0x98366626    ; 00e4c: s_cselect_b32 s54, s38, s102
    dd 0xbf028301    ; 00e50: s_cmp_gt_i32 s1, 3
    dd 0xbeb80154    ; 00e54: s_mov_b64 s[56:57], s[84:85]
    dd 0x98376627    ; 00e58: s_cselect_b32 s55, s39, s102
    dd 0xbf028401    ; 00e5c: s_cmp_gt_i32 s1, 4
    dd 0xd7600044, 0x02010f00    ; 00e60: v_readlane_b32 s68, v0 /*v256*/, 7
    dd 0x983c6628    ; 00e68: s_cselect_b32 s60, s40, s102
    dd 0xbf028501    ; 00e6c: s_cmp_gt_i32 s1, 5
    dd 0xd7600045, 0x02011100    ; 00e70: v_readlane_b32 s69, v0 /*v256*/, 8
    dd 0x983d6629    ; 00e78: s_cselect_b32 s61, s41, s102
    dd 0xbf028601    ; 00e7c: s_cmp_gt_i32 s1, 6
    dd 0xd7600046, 0x02011300    ; 00e80: v_readlane_b32 s70, v0 /*v256*/, 9
    dd 0x983e662a    ; 00e88: s_cselect_b32 s62, s42, s102
    dd 0xbf028701    ; 00e8c: s_cmp_gt_i32 s1, 7
    dd 0xd7600047, 0x02011500    ; 00e90: v_readlane_b32 s71, v0 /*v256*/, 10
    dd 0x983f662b    ; 00e98: s_cselect_b32 s63, s43, s102
    dd 0x8139ff55, 0x00008800    ; 00e9c: s_add_co_i32 s57, s85, 0x8800
    dd 0x8111ff09, 0x00008800    ; 00ea4: s_add_co_i32 s17, s9, 0x8800
    dd 0xbf028801    ; 00eac: s_cmp_gt_i32 s1, 8
    dd 0xd7600048, 0x02011700    ; 00eb0: v_readlane_b32 s72, v0 /*v256*/, 11
    dd 0x9840662c    ; 00eb8: s_cselect_b32 s64, s44, s102
    dd 0xbf028901    ; 00ebc: s_cmp_gt_i32 s1, 9
    dd 0xd7600049, 0x02011900    ; 00ec0: v_readlane_b32 s73, v0 /*v256*/, 12
    dd 0x9841662d    ; 00ec8: s_cselect_b32 s65, s45, s102
    dd 0xbf028a01    ; 00ecc: s_cmp_gt_i32 s1, 10
    dd 0xd760004a, 0x02011b00    ; 00ed0: v_readlane_b32 s74, v0 /*v256*/, 13
    dd 0x9842662e    ; 00ed8: s_cselect_b32 s66, s46, s102
    dd 0xbf028b01    ; 00edc: s_cmp_gt_i32 s1, 11
    dd 0xd760004b, 0x02011d00    ; 00ee0: v_readlane_b32 s75, v0 /*v256*/, 14
    dd 0x9843662f    ; 00ee8: s_cselect_b32 s67, s47, s102
    dd 0xbf028c01    ; 00eec: s_cmp_gt_i32 s1, 12
    dd 0xbeba0156    ; 00ef0: s_mov_b64 s[58:59], s[86:87]
    dd 0x98046630    ; 00ef4: s_cselect_b32 s4, s48, s102
    dd 0xbf028d01    ; 00ef8: s_cmp_gt_i32 s1, 13
    dd 0xbe900054    ; 00efc: s_mov_b32 s16, s84
    dd 0x98056631    ; 00f00: s_cselect_b32 s5, s49, s102
    dd 0xbf068f01    ; 00f04: s_cmp_eq_u32 s1, 15
    dd 0xbfcb000a    ; 00f08: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x3c341838    ; 00f0c: tensor_load_to_lds s[56:59], s[24:31], s[52:55], s[60:63]
    dd 0x7e000000    ; 00f18: v_nop
    dd 0x98066632    ; 00f1c: s_cselect_b32 s6, s50, s102
    dd 0x8103ff55, 0x00009880    ; 00f20: s_add_co_i32 s3, s85, 0x9880
    dd 0xbe870066    ; 00f28: s_mov_b32 s7, s102
    dd 0xbe8a0156    ; 00f2c: s_mov_b64 s[10:11], s[86:87]
    dd 0xbfcb000a    ; 00f30: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x3c344410    ; 00f34: tensor_load_to_lds s[16:19], s[68:75], s[52:55], s[60:63]
    dd 0x7e000000    ; 00f40: v_nop
    dd 0x8111ff09, 0x00008880    ; 00f44: s_add_co_i32 s17, s9, 0x8880
    dd 0xbe890003    ; 00f4c: s_mov_b32 s9, s3
    dd 0xd760003c, 0x02012500    ; 00f50: v_readlane_b32 s60, v0 /*v256*/, 18
    dd 0xbfcb000a    ; 00f58: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x04401808    ; 00f5c: tensor_load_to_lds s[8:11], s[24:31], s[64:67], s[4:7]
    dd 0x7e000000    ; 00f68: v_nop
    dd 0xbfcb000a    ; 00f6c: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x04404410    ; 00f70: tensor_load_to_lds s[16:19], s[68:75], s[64:67], s[4:7]
    dd 0x7e000000    ; 00f7c: v_nop
    dd 0xbf860100    ; 00f80: s_set_vgpr_msb 0x100
    dd 0xbe830080    ; 00f84: s_mov_b32 s3, 0
    dd 0xbf8704a9    ; 00f88: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x8b037e03    ; 00f8c: s_and_b32 s3, s3, exec_lo
    dd 0x98038081    ; 00f90: s_cselect_b32 s3, 1, 0
    dd 0xbf078103    ; 00f94: s_cmp_lg_u32 s3, 1
    dd 0xbfa2010f    ; 00f98: s_cbranch_scc1 271
    dd 0xbe8b00c1    ; 00f9c: s_mov_b32 s11, -1
    dd 0x8b6a027e    ; 00fa0: s_and_b32 vcc_lo, exec_lo, s2
    dd 0xbfa3005f    ; 00fa4: s_cbranch_vccz 95
    dd 0xbf860001    ; 00fa8: s_set_vgpr_msb 1
    dd 0xd7600048, 0x02012f00    ; 00fac: v_readlane_b32 s72, v0 /*v256*/, 23
    dd 0xd7600049, 0x02013100    ; 00fb4: v_readlane_b32 s73, v0 /*v256*/, 24
    dd 0xd7600044, 0x02012700    ; 00fbc: v_readlane_b32 s68, v0 /*v256*/, 19
    dd 0x8b02ff0d, 0x01ffffff    ; 00fc4: s_and_b32 s2, s13, 0x1ffffff
    dd 0x86059f58    ; 00fcc: s_ashr_i32 s5, s88, 31
    dd 0xd7600045, 0x02012900    ; 00fd0: v_readlane_b32 s69, v0 /*v256*/, 20
    dd 0xb0030100    ; 00fd8: s_movk_i32 s3, 0x100
    dd 0x8b06ff0f, 0x01ffffff    ; 00fdc: s_and_b32 s6, s15, 0x1ffffff
    dd 0x86109f59    ; 00fe4: s_ashr_i32 s16, s89, 31
    dd 0xbe8b0080    ; 00fe8: s_mov_b32 s11, 0
    dd 0xbe8700a0    ; 00fec: s_mov_b32 s7, 32
    dd 0x8c3fff02, 0x80000000    ; 00ff0: s_or_b32 s63, s2, 0x80000000
    dd 0x8b0aff05, 0x0000ffff    ; 00ff8: s_and_b32 s10, s5, 0xffff
    dd 0x80820b65    ; 01000: s_sub_co_u32 s2, s101, s11
    dd 0x80850b03    ; 01004: s_sub_co_u32 s5, s3, s11
    dd 0x8a038002    ; 01008: s_max_i32 s3, s2, 0
    dd 0x85119003    ; 0100c: s_lshr_b32 s17, s3, 16
    dd 0xbe880088    ; 01010: s_mov_b32 s8, 8
    dd 0xbebc00ff, 0xc0000001    ; 01014: s_mov_b32 s60, 0xc0000001
    dd 0x8c43ff06, 0x80000000    ; 0101c: s_or_b32 s67, s6, 0x80000000
    dd 0x8b3aff10, 0x0000ffff    ; 01024: s_and_b32 s58, s16, 0xffff
    dd 0x80900b07    ; 0102c: s_sub_co_u32 s16, s7, s11
    dd 0x8a028005    ; 01030: s_max_i32 s2, s5, 0
    dd 0x85869002    ; 01034: s_lshr_b64 s[6:7], s[2:3], 16
    dd 0xbe8400ff, 0x07500000    ; 01038: s_mov_b32 s4, 0x7500000
    dd 0x813dff49, 0x00008800    ; 01040: s_add_co_i32 s61, s73, 0x8800
    dd 0xbe890058    ; 01048: s_mov_b32 s9, s88
    dd 0xbebe000c    ; 0104c: s_mov_b32 s62, s12
    dd 0x84059002    ; 01050: s_lshl_b32 s5, s2, 16
    dd 0x8c07ff11, 0x01000000    ; 01054: s_or_b32 s7, s17, 0x1000000
    dd 0x8a028010    ; 0105c: s_max_i32 s2, s16, 0
    dd 0x85b69002    ; 01060: s_lshr_b64 s[54:55], s[2:3], 16
    dd 0x8141ff45, 0x00008800    ; 01064: s_add_co_i32 s65, s69, 0x8800
    dd 0xbeb90059    ; 0106c: s_mov_b32 s57, s89
    dd 0xbec2000e    ; 01070: s_mov_b32 s66, s14
    dd 0xbeb4000b    ; 01074: s_mov_b32 s52, s11
    dd 0xbeb80008    ; 01078: s_mov_b32 s56, s8
    dd 0xbebb000b    ; 0107c: s_mov_b32 s59, s11
    dd 0xbec0003c    ; 01080: s_mov_b32 s64, s60
    dd 0x84359002    ; 01084: s_lshl_b32 s53, s2, 16
    dd 0x8c37ff11, 0x00200000    ; 01088: s_or_b32 s55, s17, 0x200000
    dd 0xbfcb000a    ; 01090: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x2824043c    ; 01094: tensor_load_to_lds s[60:63], s[4:11], s[36:39], s[40:43]
    dd 0x7e000000    ; 010a0: v_nop
    dd 0x813dff49, 0x00009080    ; 010a4: s_add_co_i32 s61, s73, 0x9080
    dd 0xbfcb000a    ; 010ac: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x28243440    ; 010b0: tensor_load_to_lds s[64:67], s[52:59], s[36:39], s[40:43]
    dd 0x7e000000    ; 010bc: v_nop
    dd 0xbfcb000a    ; 010c0: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x302c043c    ; 010c4: tensor_load_to_lds s[60:63], s[4:11], s[44:47], s[48:51]
    dd 0x7e000000    ; 010d0: v_nop
    dd 0xbebe000e    ; 010d4: s_mov_b32 s62, s14
    dd 0x813dff45, 0x00008900    ; 010d8: s_add_co_i32 s61, s69, 0x8900
    dd 0xbebf0043    ; 010e0: s_mov_b32 s63, s67
    dd 0xd760004a, 0x02013300    ; 010e4: v_readlane_b32 s74, v0 /*v256*/, 25
    dd 0xbfcb000a    ; 010ec: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x302c343c    ; 010f0: tensor_load_to_lds s[60:63], s[52:59], s[44:47], s[48:51]
    dd 0x7e000000    ; 010fc: v_nop
    dd 0xd760004b, 0x02013500    ; 01100: v_readlane_b32 s75, v0 /*v256*/, 26
    dd 0xd7600046, 0x02012b00    ; 01108: v_readlane_b32 s70, v0 /*v256*/, 21
    dd 0xd7600047, 0x02012d00    ; 01110: v_readlane_b32 s71, v0 /*v256*/, 22
    dd 0xd760003c, 0x02012500    ; 01118: v_readlane_b32 s60, v0 /*v256*/, 18
    dd 0xbf860100    ; 01120: s_set_vgpr_msb 0x100
    dd 0x8b027e0b    ; 01124: s_and_b32 s2, s11, exec_lo
    dd 0x98028081    ; 01128: s_cselect_b32 s2, 1, 0
    dd 0xbf870009    ; 0112c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbf078102    ; 01130: s_cmp_lg_u32 s2, 1
    dd 0xbfa200a8    ; 01134: s_cbranch_scc1 168
    dd 0xbf048101    ; 01138: s_cmp_lt_i32 s1, 1
    dd 0xbfa21426    ; 0113c: s_cbranch_scc1 5158
    dd 0xbf048201    ; 01140: s_cmp_lt_i32 s1, 2
    dd 0xbfa21427    ; 01144: s_cbranch_scc1 5159
    dd 0xbf048301    ; 01148: s_cmp_lt_i32 s1, 3
    dd 0xbfa21428    ; 0114c: s_cbranch_scc1 5160
    dd 0xbf048401    ; 01150: s_cmp_lt_i32 s1, 4
    dd 0xbfa21429    ; 01154: s_cbranch_scc1 5161
    dd 0xbf048501    ; 01158: s_cmp_lt_i32 s1, 5
    dd 0xbfa2142a    ; 0115c: s_cbranch_scc1 5162
    dd 0xbf048601    ; 01160: s_cmp_lt_i32 s1, 6
    dd 0xbfa2142b    ; 01164: s_cbranch_scc1 5163
    dd 0xbf048701    ; 01168: s_cmp_lt_i32 s1, 7
    dd 0xbfa2142c    ; 0116c: s_cbranch_scc1 5164
    dd 0xbf048801    ; 01170: s_cmp_lt_i32 s1, 8
    dd 0xbfa10001    ; 01174: s_cbranch_scc0 1
    dd 0xbeab0065    ; 01178: s_mov_b32 s43, s101
    dd 0xbf860001    ; 0117c: s_set_vgpr_msb 1
    dd 0xd7600034, 0x02012f00    ; 01180: v_readlane_b32 s52, v0 /*v256*/, 23
    dd 0xd7600035, 0x02013100    ; 01188: v_readlane_b32 s53, v0 /*v256*/, 24
    dd 0xd7600036, 0x02013300    ; 01190: v_readlane_b32 s54, v0 /*v256*/, 25
    dd 0xd7600037, 0x02013500    ; 01198: v_readlane_b32 s55, v0 /*v256*/, 26
    dd 0x8b02ff0d, 0x01ffffff    ; 011a0: s_and_b32 s2, s13, 0x1ffffff
    dd 0x86059f58    ; 011a8: s_ashr_i32 s5, s88, 31
    dd 0x813dff35, 0x00008800    ; 011ac: s_add_co_i32 s61, s53, 0x8800
    dd 0xd7600034, 0x02012700    ; 011b4: v_readlane_b32 s52, v0 /*v256*/, 19
    dd 0xd7600035, 0x02012900    ; 011bc: v_readlane_b32 s53, v0 /*v256*/, 20
    dd 0xb0030100    ; 011c4: s_movk_i32 s3, 0x100
    dd 0x8b06ff0f, 0x01ffffff    ; 011c8: s_and_b32 s6, s15, 0x1ffffff
    dd 0xbe8b0080    ; 011d0: s_mov_b32 s11, 0
    dd 0xbe8700a0    ; 011d4: s_mov_b32 s7, 32
    dd 0x86099f59    ; 011d8: s_ashr_i32 s9, s89, 31
    dd 0x8c3fff02, 0x80000000    ; 011dc: s_or_b32 s63, s2, 0x80000000
    dd 0x8b0aff05, 0x0000ffff    ; 011e4: s_and_b32 s10, s5, 0xffff
    dd 0x80820b65    ; 011ec: s_sub_co_u32 s2, s101, s11
    dd 0x80850b03    ; 011f0: s_sub_co_u32 s5, s3, s11
    dd 0x8a038002    ; 011f4: s_max_i32 s3, s2, 0
    dd 0x85119003    ; 011f8: s_lshr_b32 s17, s3, 16
    dd 0xbe880088    ; 011fc: s_mov_b32 s8, 8
    dd 0xbebc00ff, 0xc0000001    ; 01200: s_mov_b32 s60, 0xc0000001
    dd 0xd7600036, 0x02012b00    ; 01208: v_readlane_b32 s54, v0 /*v256*/, 21
    dd 0xd7600037, 0x02012d00    ; 01210: v_readlane_b32 s55, v0 /*v256*/, 22
    dd 0x8c43ff06, 0x80000000    ; 01218: s_or_b32 s67, s6, 0x80000000
    dd 0x80900b07    ; 01220: s_sub_co_u32 s16, s7, s11
    dd 0x8a028005    ; 01224: s_max_i32 s2, s5, 0
    dd 0x85869002    ; 01228: s_lshr_b64 s[6:7], s[2:3], 16
    dd 0xbe8400ff, 0x07500000    ; 0122c: s_mov_b32 s4, 0x7500000
    dd 0x8b3aff09, 0x0000ffff    ; 01234: s_and_b32 s58, s9, 0xffff
    dd 0xbe890058    ; 0123c: s_mov_b32 s9, s88
    dd 0xbebe000c    ; 01240: s_mov_b32 s62, s12
    dd 0x84059002    ; 01244: s_lshl_b32 s5, s2, 16
    dd 0x8c07ff11, 0x01000000    ; 01248: s_or_b32 s7, s17, 0x1000000
    dd 0x8a028010    ; 01250: s_max_i32 s2, s16, 0
    dd 0x85b69002    ; 01254: s_lshr_b64 s[54:55], s[2:3], 16
    dd 0x8141ff35, 0x00008800    ; 01258: s_add_co_i32 s65, s53, 0x8800
    dd 0xbeb90059    ; 01260: s_mov_b32 s57, s89
    dd 0xbec2000e    ; 01264: s_mov_b32 s66, s14
    dd 0xbeb4000b    ; 01268: s_mov_b32 s52, s11
    dd 0xbeb80008    ; 0126c: s_mov_b32 s56, s8
    dd 0xbebb000b    ; 01270: s_mov_b32 s59, s11
    dd 0xbec0003c    ; 01274: s_mov_b32 s64, s60
    dd 0x84359002    ; 01278: s_lshl_b32 s53, s2, 16
    dd 0x8c37ff11, 0x00200000    ; 0127c: s_or_b32 s55, s17, 0x200000
    dd 0xbfcb000a    ; 01284: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x2824043c    ; 01288: tensor_load_to_lds s[60:63], s[4:11], s[36:39], s[40:43]
    dd 0x7e000000    ; 01294: v_nop
    dd 0xbfcb000a    ; 01298: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x28243440    ; 0129c: tensor_load_to_lds s[64:67], s[52:59], s[36:39], s[40:43]
    dd 0x7e000000    ; 012a8: v_nop
    dd 0xbf048901    ; 012ac: s_cmp_lt_i32 s1, 9
    dd 0xbf860100    ; 012b0: s_set_vgpr_msb 0x100
    dd 0xbfa213de    ; 012b4: s_cbranch_scc1 5086
    dd 0xbf048a01    ; 012b8: s_cmp_lt_i32 s1, 10
    dd 0xbfa213df    ; 012bc: s_cbranch_scc1 5087
    dd 0xbf048b01    ; 012c0: s_cmp_lt_i32 s1, 11
    dd 0xbfa213e0    ; 012c4: s_cbranch_scc1 5088
    dd 0xbf048c01    ; 012c8: s_cmp_lt_i32 s1, 12
    dd 0xbfa213e1    ; 012cc: s_cbranch_scc1 5089
    dd 0xbf048d01    ; 012d0: s_cmp_lt_i32 s1, 13
    dd 0xbfa213e2    ; 012d4: s_cbranch_scc1 5090
    dd 0xbf048e01    ; 012d8: s_cmp_lt_i32 s1, 14
    dd 0xbfa213e3    ; 012dc: s_cbranch_scc1 5091
    dd 0xbf078f01    ; 012e0: s_cmp_lg_u32 s1, 15
    dd 0xbfa10001    ; 012e4: s_cbranch_scc0 1
    dd 0xbeb20065    ; 012e8: s_mov_b32 s50, s101
    dd 0xbf860001    ; 012ec: s_set_vgpr_msb 1
    dd 0xd7600024, 0x02012f00    ; 012f0: v_readlane_b32 s36, v0 /*v256*/, 23
    dd 0xd7600025, 0x02013100    ; 012f8: v_readlane_b32 s37, v0 /*v256*/, 24
    dd 0xd7600026, 0x02013300    ; 01300: v_readlane_b32 s38, v0 /*v256*/, 25
    dd 0xd7600027, 0x02013500    ; 01308: v_readlane_b32 s39, v0 /*v256*/, 26
    dd 0x80830b65    ; 01310: s_sub_co_u32 s3, s101, s11
    dd 0xb0010100    ; 01314: s_movk_i32 s1, 0x100
    dd 0x813dff25, 0x00009080    ; 01318: s_add_co_i32 s61, s37, 0x9080
    dd 0xd7600024, 0x02012700    ; 01320: v_readlane_b32 s36, v0 /*v256*/, 19
    dd 0xbe8200a0    ; 01328: s_mov_b32 s2, 32
    dd 0x8a038003    ; 0132c: s_max_i32 s3, s3, 0
    dd 0x85119003    ; 01330: s_lshr_b32 s17, s3, 16
    dd 0xd7600025, 0x02012900    ; 01334: v_readlane_b32 s37, v0 /*v256*/, 20
    dd 0x80810b01    ; 0133c: s_sub_co_u32 s1, s1, s11
    dd 0x80900b02    ; 01340: s_sub_co_u32 s16, s2, s11
    dd 0x8a028001    ; 01344: s_max_i32 s2, s1, 0
    dd 0x85869002    ; 01348: s_lshr_b64 s[6:7], s[2:3], 16
    dd 0xbe890058    ; 0134c: s_mov_b32 s9, s88
    dd 0xbeb30065    ; 01350: s_mov_b32 s51, s101
    dd 0xbebe000c    ; 01354: s_mov_b32 s62, s12
    dd 0x84059002    ; 01358: s_lshl_b32 s5, s2, 16
    dd 0x8c07ff11, 0x01000000    ; 0135c: s_or_b32 s7, s17, 0x1000000
    dd 0x8a028010    ; 01364: s_max_i32 s2, s16, 0
    dd 0xbfcb000a    ; 01368: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x302c043c    ; 0136c: tensor_load_to_lds s[60:63], s[4:11], s[44:47], s[48:51]
    dd 0x7e000000    ; 01378: v_nop
    dd 0x85869002    ; 0137c: s_lshr_b64 s[6:7], s[2:3], 16
    dd 0xbe84000b    ; 01380: s_mov_b32 s4, s11
    dd 0x84059002    ; 01384: s_lshl_b32 s5, s2, 16
    dd 0xbe890059    ; 01388: s_mov_b32 s9, s89
    dd 0xbe8a003a    ; 0138c: s_mov_b32 s10, s58
    dd 0x813dff25, 0x00008900    ; 01390: s_add_co_i32 s61, s37, 0x8900
    dd 0xbebe000e    ; 01398: s_mov_b32 s62, s14
    dd 0x8c07ff11, 0x00200000    ; 0139c: s_or_b32 s7, s17, 0x200000
    dd 0xbebf0043    ; 013a4: s_mov_b32 s63, s67
    dd 0xd7600026, 0x02012b00    ; 013a8: v_readlane_b32 s38, v0 /*v256*/, 21
    dd 0xbfcb000a    ; 013b0: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x302c043c    ; 013b4: tensor_load_to_lds s[60:63], s[4:11], s[44:47], s[48:51]
    dd 0x7e000000    ; 013c0: v_nop
    dd 0xd760003c, 0x02012500    ; 013c4: v_readlane_b32 s60, v0 /*v256*/, 18
    dd 0xd7600027, 0x02012d00    ; 013cc: v_readlane_b32 s39, v0 /*v256*/, 22
    dd 0xbf860100    ; 013d4: s_set_vgpr_msb 0x100
    dd 0xbf860005    ; 013d8: s_set_vgpr_msb 5
    dd 0x4a540c3c    ; 013dc: v_add_nc_u32_e32 v42, s60, v6 /*v262*/
    dd 0x8401886b    ; 013e0: s_lshl_b32 s1, vcc_hi, 8
    dd 0xd7600002, 0x02012300    ; 013e4: v_readlane_b32 s2, v0 /*v256*/, 17
    dd 0x818101ff, 0x00000200    ; 013ec: s_sub_co_i32 s1, 0x200, s1
    dd 0xbf02ff68, 0x00000080    ; 013f4: s_cmp_gt_i32 s104, 0x80
    dd 0xbf860500    ; 013fc: s_set_vgpr_msb 0x500
    dd 0x30bc5484    ; 01400: v_lshlrev_b32_e32 v94, 4, v42
    dd 0x980101ff, 0x00000200    ; 01404: s_cselect_b32 s1, 0x200, s1
    dd 0x98078080    ; 0140c: s_cselect_b32 s7, 0, 0
    dd 0x98060262    ; 01410: s_cselect_b32 s6, s98, s2
    dd 0x98052315    ; 01414: s_cselect_b32 s5, s21, s35
    dd 0x98042214    ; 01418: s_cselect_b32 s4, s20, s34
    dd 0x8b6a5a7e    ; 0141c: s_and_b32 vcc_lo, exec_lo, s90
    dd 0x81010100    ; 01420: s_add_co_i32 s1, s0, s1
    dd 0xf4129102, 0x02000000    ; 01424: s_buffer_load_b512 s[68:83], s[4:7], s1 offset:0x0 nv
    dd 0xbfcb0004    ; 0142c: s_wait_tensorcnt 0x4
    dd 0xbfa30071    ; 01430: s_cbranch_vccz 113
    dd 0xd6550022, 0x0566b655    ; 01434: v_add3_u32 v34, s85, v91, v89
    dd 0xbf881f9f    ; 0143c: s_wait_alu depctr_va_vdst(1)
    dd 0xdbfc8400, 0x4e00005e    ; 01440: ds_load_b128 v[78:81], v94 offset:33792
    dd 0xbe810080    ; 01448: s_mov_b32 s1, 0
    dd 0xbf880f9f    ; 0144c: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc0000, 0x12000022    ; 01450: ds_load_b128 v[18:21], v34
    dd 0xdbfc0020, 0x16000022    ; 01458: ds_load_b128 v[22:25], v34 offset:32
    dd 0xdbfc0040, 0x1a000022    ; 01460: ds_load_b128 v[26:29], v34 offset:64
    dd 0xdbfc0060, 0x1e000022    ; 01468: ds_load_b128 v[30:33], v34 offset:96
    dd 0xbf88ff97    ; 01470: s_wait_alu depctr_vm_vsrc(5)
    dd 0xdbfc0080, 0x02000022    ; 01474: ds_load_b128 v[2:5], v34 offset:128
    dd 0xdbfc00a0, 0x06000022    ; 0147c: ds_load_b128 v[6:9], v34 offset:160
    dd 0xdbfc00c0, 0x0a000022    ; 01484: ds_load_b128 v[10:13], v34 offset:192
    dd 0xdbfc00e0, 0x0e000022    ; 0148c: ds_load_b128 v[14:17], v34 offset:224
    dd 0xdbfc0100, 0xa2000022    ; 01494: ds_load_b128 v[162:165], v34 offset:256
    dd 0xdbfc0120, 0xa6000022    ; 0149c: ds_load_b128 v[166:169], v34 offset:288
    dd 0xdbfc0140, 0xaa000022    ; 014a4: ds_load_b128 v[170:173], v34 offset:320
    dd 0xdbfc0160, 0xae000022    ; 014ac: ds_load_b128 v[174:177], v34 offset:352
    dd 0xdbfc0180, 0xb2000022    ; 014b4: ds_load_b128 v[178:181], v34 offset:384
    dd 0xdbfc01a0, 0xb6000022    ; 014bc: ds_load_b128 v[182:185], v34 offset:416
    dd 0xdbfc01c0, 0xba000022    ; 014c4: ds_load_b128 v[186:189], v34 offset:448
    dd 0xdbfc01e0, 0xbe000022    ; 014cc: ds_load_b128 v[190:193], v34 offset:480
    dd 0xbfa00049    ; 014d4: s_branch 73
    dd 0x7e420280    ; 014d8: v_mov_b32_e32 v33, 0
    dd 0xbf860040    ; 014dc: s_set_vgpr_msb 64
    dd 0x7f0c02ff, 0xff7fffff    ; 014e0: v_mov_b32_e32 v134 /*v390*/, 0xff7fffff
    dd 0xbf864000    ; 014e8: s_set_vgpr_msb 0x4000
    dd 0xbf870002    ; 014ec: s_delay_alu instid0(VALU_DEP_2)
    dd 0xca100121, 0x201e0121    ; 014f0: v_dual_mov_b32 v32, v33 :: v_dual_mov_b32 v31, v33
    dd 0xca100121, 0x1e1c0121    ; 014f8: v_dual_mov_b32 v30, v33 :: v_dual_mov_b32 v29, v33
    dd 0xca100121, 0x1c1a0121    ; 01500: v_dual_mov_b32 v28, v33 :: v_dual_mov_b32 v27, v33
    dd 0xca100121, 0x1a180121    ; 01508: v_dual_mov_b32 v26, v33 :: v_dual_mov_b32 v25, v33
    dd 0xca100121, 0x18160121    ; 01510: v_dual_mov_b32 v24, v33 :: v_dual_mov_b32 v23, v33
    dd 0xca100121, 0x16140121    ; 01518: v_dual_mov_b32 v22, v33 :: v_dual_mov_b32 v21, v33
    dd 0xca100121, 0x14120121    ; 01520: v_dual_mov_b32 v20, v33 :: v_dual_mov_b32 v19, v33
    dd 0xca100121, 0x12100121    ; 01528: v_dual_mov_b32 v18, v33 :: v_dual_mov_b32 v17, v33
    dd 0xca100121, 0x100e0121    ; 01530: v_dual_mov_b32 v16, v33 :: v_dual_mov_b32 v15, v33
    dd 0xca100121, 0x0e0c0121    ; 01538: v_dual_mov_b32 v14, v33 :: v_dual_mov_b32 v13, v33
    dd 0xca100121, 0x0c0a0121    ; 01540: v_dual_mov_b32 v12, v33 :: v_dual_mov_b32 v11, v33
    dd 0xca100121, 0x0a080121    ; 01548: v_dual_mov_b32 v10, v33 :: v_dual_mov_b32 v9, v33
    dd 0xca100121, 0x08060121    ; 01550: v_dual_mov_b32 v8, v33 :: v_dual_mov_b32 v7, v33
    dd 0xca100121, 0x06040121    ; 01558: v_dual_mov_b32 v6, v33 :: v_dual_mov_b32 v5, v33
    dd 0xca100121, 0x04020121    ; 01560: v_dual_mov_b32 v4, v33 :: v_dual_mov_b32 v3, v33
    dd 0xca100121, 0x02400121    ; 01568: v_dual_mov_b32 v2, v33 :: v_dual_mov_b32 v65, v33
    dd 0xca100121, 0x403e0121    ; 01570: v_dual_mov_b32 v64, v33 :: v_dual_mov_b32 v63, v33
    dd 0xca100121, 0x3e3c0121    ; 01578: v_dual_mov_b32 v62, v33 :: v_dual_mov_b32 v61, v33
    dd 0xca100121, 0x3c3a0121    ; 01580: v_dual_mov_b32 v60, v33 :: v_dual_mov_b32 v59, v33
    dd 0xca100121, 0x3a380121    ; 01588: v_dual_mov_b32 v58, v33 :: v_dual_mov_b32 v57, v33
    dd 0xca100121, 0x38360121    ; 01590: v_dual_mov_b32 v56, v33 :: v_dual_mov_b32 v55, v33
    dd 0xca100121, 0x36340121    ; 01598: v_dual_mov_b32 v54, v33 :: v_dual_mov_b32 v53, v33
    dd 0xca100121, 0x34320121    ; 015a0: v_dual_mov_b32 v52, v33 :: v_dual_mov_b32 v51, v33
    dd 0xca100121, 0x32300121    ; 015a8: v_dual_mov_b32 v50, v33 :: v_dual_mov_b32 v49, v33
    dd 0xca100121, 0x302e0121    ; 015b0: v_dual_mov_b32 v48, v33 :: v_dual_mov_b32 v47, v33
    dd 0xca100121, 0x2e2c0121    ; 015b8: v_dual_mov_b32 v46, v33 :: v_dual_mov_b32 v45, v33
    dd 0xca100121, 0x2c2a0121    ; 015c0: v_dual_mov_b32 v44, v33 :: v_dual_mov_b32 v43, v33
    dd 0xca100121, 0x2a280121    ; 015c8: v_dual_mov_b32 v42, v33 :: v_dual_mov_b32 v41, v33
    dd 0xca100121, 0x28260121    ; 015d0: v_dual_mov_b32 v40, v33 :: v_dual_mov_b32 v39, v33
    dd 0xca100121, 0x26240121    ; 015d8: v_dual_mov_b32 v38, v33 :: v_dual_mov_b32 v37, v33
    dd 0xca100121, 0x24220121    ; 015e0: v_dual_mov_b32 v36, v33 :: v_dual_mov_b32 v35, v33
    dd 0xcf208121, 0x00000121, 0xca000022    ; 015e8: v_dual_mov_b32 v34, v33 :: v_dual_mov_b32 v202, v33
    dd 0xbfa00ef7    ; 015f4: s_branch 3831
    dd 0xbe8100c1    ; 015f8: s_mov_b32 s1, -1
    dd 0xbf870009    ; 015fc: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b017e01    ; 01600: s_and_b32 s1, s1, exec_lo
    dd 0xbf860004    ; 01604: s_set_vgpr_msb 4
    dd 0x12be0cff, 0x00000110    ; 01608: v_mul_i32_i24_e32 v95, 0x110, v6 /*v262*/
    dd 0x98018081    ; 01610: s_cselect_b32 s1, 1, 0
    dd 0xbf870009    ; 01614: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbf078101    ; 01618: s_cmp_lg_u32 s1, 1
    dd 0xbf860400    ; 0161c: s_set_vgpr_msb 0x400
    dd 0xbfa20029    ; 01620: s_cbranch_scc1 41
    dd 0xbf860001    ; 01624: s_set_vgpr_msb 1
    dd 0xd7600001, 0x02011f00    ; 01628: v_readlane_b32 s1, v0 /*v256*/, 15
    dd 0xd7600004, 0x02012700    ; 01630: v_readlane_b32 s4, v0 /*v256*/, 19
    dd 0xd7600005, 0x02012900    ; 01638: v_readlane_b32 s5, v0 /*v256*/, 20
    dd 0xd7600006, 0x02012b00    ; 01640: v_readlane_b32 s6, v0 /*v256*/, 21
    dd 0xd7600007, 0x02012d00    ; 01648: v_readlane_b32 s7, v0 /*v256*/, 22
    dd 0xbfc60008    ; 01650: s_wait_dscnt 0x8
    dd 0xd655000e, 0x0566be01    ; 01654: v_add3_u32 v14, s1, v95, v89
    dd 0xbf88ff83    ; 0165c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd6460022, 0x00150b06    ; 01660: v_lshl_add_u32 v34, v6 /*v262*/, 5, s5
    dd 0xbf881f9f    ; 01668: s_wait_alu depctr_va_vdst(1)
    dd 0xbf860100    ; 0166c: s_set_vgpr_msb 0x100
    dd 0xdbfc0400, 0x1200000e    ; 01670: ds_load_b128 v[18:21], v14 offset:1024
    dd 0xdbfc0420, 0x1600000e    ; 01678: ds_load_b128 v[22:25], v14 offset:1056
    dd 0xdbfc0440, 0x1a00000e    ; 01680: ds_load_b128 v[26:29], v14 offset:1088
    dd 0xdbfc0460, 0x1e00000e    ; 01688: ds_load_b128 v[30:33], v14 offset:1120
    dd 0xdbfc0480, 0x0200000e    ; 01690: ds_load_b128 v[2:5], v14 offset:1152
    dd 0xdbfc04a0, 0x0600000e    ; 01698: ds_load_b128 v[6:9], v14 offset:1184
    dd 0xdbfc04c0, 0x0a00000e    ; 016a0: ds_load_b128 v[10:13], v14 offset:1216
    dd 0xbf88ff83    ; 016a8: s_wait_alu depctr_vm_vsrc(0)
    dd 0xdbfc04e0, 0x0e00000e    ; 016ac: ds_load_b128 v[14:17], v14 offset:1248
    dd 0xbf880f9f    ; 016b4: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc0000, 0x42000022    ; 016b8: ds_load_b128 v[66:69], v34
    dd 0xdbfc0010, 0x46000022    ; 016c0: ds_load_b128 v[70:73], v34 offset:16
    dd 0xbfc00000    ; 016c8: s_wait_loadcnt 0x0
    dd 0xd64400ff, 0x03fff5fa, 0x03030202    ; 016cc: v_perm_b32 v255, v250, v250, 0x3030202
    dd 0xd64400fe, 0x03fff5fa, 0x01010000    ; 016d8: v_perm_b32 v254, v250, v250, 0x1010000
    dd 0xd6440053, 0x03fff7fb, 0x03030202    ; 016e4: v_perm_b32 v83, v251, v251, 0x3030202
    dd 0xd6440052, 0x03fff7fb, 0x01010000    ; 016f0: v_perm_b32 v82, v251, v251, 0x1010000
    dd 0xd6440055, 0x03fff9fc, 0x03030202    ; 016fc: v_perm_b32 v85, v252, v252, 0x3030202
    dd 0xd6440054, 0x03fff9fc, 0x01010000    ; 01708: v_perm_b32 v84, v252, v252, 0x1010000
    dd 0xd6440057, 0x03fffbfd, 0x03030202    ; 01714: v_perm_b32 v87, v253, v253, 0x3030202
    dd 0xd6440056, 0x03fffbfd, 0x01010000    ; 01720: v_perm_b32 v86, v253, v253, 0x1010000
    dd 0xbf860040    ; 0172c: s_set_vgpr_msb 64
    dd 0x320e0081    ; 01730: v_lshrrev_b32_e32 v7 /*v263*/, 1, v0
    dd 0x8b6a5a7e    ; 01734: s_and_b32 vcc_lo, exec_lo, s90
    dd 0xbf864000    ; 01738: s_set_vgpr_msb 0x4000
    dd 0xbfa30049    ; 0173c: s_cbranch_vccz 73
    dd 0xbfc60006    ; 01740: s_wait_dscnt 0x6
    dd 0xbf88ff83    ; 01744: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf860004    ; 01748: s_set_vgpr_msb 4
    dd 0xcc350000, 0x0203f54e, 0xcc330022, 0x0202c512    ; 0174c: v_wmma_scale_f32_16x16x128_f8f6f4 v[34:41], v[18:33], v[98:113] /*v[354:369]*/, 0, v78, v250
    dd 0x8401866b    ; 0175c: s_lshl_b32 s1, vcc_hi, 6
    dd 0xbe890080    ; 01760: s_mov_b32 s9, 0
    dd 0xd657002b, 0x00f20e88    ; 01764: v_and_or_b32 v43, 8, v7 /*v263*/, s60
    dd 0x81016001    ; 0176c: s_add_co_i32 s1, s1, s96
    dd 0xbf870481    ; 01770: s_delay_alu instid0(VALU_DEP_1) | instid1(SALU_CYCLE_1)
    dd 0xd645002b, 0x0005832b    ; 01774: v_xad_u32 v43, v43, -1, s1
    dd 0xbfc60002    ; 0177c: s_wait_dscnt 0x2
    dd 0xbf870005    ; 01780: s_delay_alu instid0(TRANS32_DEP_1)
    dd 0xcc350000, 0x0203f74f, 0xcc330022, 0x048ae502    ; 01784: v_wmma_scale_f32_16x16x128_f8f6f4 v[34:41], v[2:17], v[114:129] /*v[370:385]*/, v[34:41], v79, v251
    dd 0xbf860400    ; 01794: s_set_vgpr_msb 0x400
    dd 0xbf8702b1    ; 01798: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(TRANS32_DEP_1)
    dd 0x7c8256c1    ; 0179c: v_cmp_lt_i32_e32 vcc_lo, -1, v43
    dd 0xd4410002, 0x02025680    ; 017a0: v_cmp_lt_i32_e64 s2, 0, v43
    dd 0xd4410003, 0x02025681    ; 017a8: v_cmp_lt_i32_e64 s3, 1, v43
    dd 0xcc350000, 0x0203f950, 0xcc330022, 0x048ac5a2    ; 017b0: v_wmma_scale_f32_16x16x128_f8f6f4 v[34:41], v[162:177], v[98:113], v[34:41], v80, v252
    dd 0xd4410004, 0x02025682    ; 017c0: v_cmp_lt_i32_e64 s4, 2, v43
    dd 0xd4410005, 0x02025683    ; 017c8: v_cmp_lt_i32_e64 s5, 3, v43
    dd 0xd4410006, 0x02025684    ; 017d0: v_cmp_lt_i32_e64 s6, 4, v43
    dd 0xbfc60000    ; 017d8: s_wait_dscnt 0x0
    dd 0xbf8702d5    ; 017dc: s_delay_alu instid0(TRANS32_DEP_1) | instskip(SKIP_4) | instid1(TRANS32_DEP_1)
    dd 0xcc350000, 0x0203fb51, 0xcc330022, 0x048ae5b2    ; 017e0: v_wmma_scale_f32_16x16x128_f8f6f4 v[34:41], v[178:193], v[114:129], v[34:41], v81, v253
    dd 0xd4410007, 0x02025685    ; 017f0: v_cmp_lt_i32_e64 s7, 5, v43
    dd 0xd4410008, 0x02025686    ; 017f8: v_cmp_lt_i32_e64 s8, 6, v43
    dd 0x7e000000    ; 01800: v_nop
    dd 0x7e000000    ; 01804: v_nop
    dd 0x024444ff, 0xff800000    ; 01808: v_cndmask_b32_e32 v34, 0xff800000, v34, vcc_lo
    dd 0xbf870295    ; 01810: s_delay_alu instid0(TRANS32_DEP_1) | instskip(NEXT) | instid1(TRANS32_DEP_1)
    dd 0xd5010023, 0x000a46ff, 0xff800000    ; 01814: v_cndmask_b32_e64 v35, 0xff800000, v35, s2
    dd 0xd5010024, 0x000e48ff, 0xff800000    ; 01820: v_cndmask_b32_e64 v36, 0xff800000, v36, s3
    dd 0xd5010025, 0x00124aff, 0xff800000    ; 0182c: v_cndmask_b32_e64 v37, 0xff800000, v37, s4
    dd 0xd5010026, 0x00164cff, 0xff800000    ; 01838: v_cndmask_b32_e64 v38, 0xff800000, v38, s5
    dd 0xd5010027, 0x001a4eff, 0xff800000    ; 01844: v_cndmask_b32_e64 v39, 0xff800000, v39, s6
    dd 0xd5010028, 0x001e50ff, 0xff800000    ; 01850: v_cndmask_b32_e64 v40, 0xff800000, v40, s7
    dd 0x8b027e08    ; 0185c: s_and_b32 s2, s8, exec_lo
    dd 0xbfa00002    ; 01860: s_branch 2
    dd 0xbe8900c1    ; 01864: s_mov_b32 s9, -1
    dd 0xbe820080    ; 01868: s_mov_b32 s2, 0
    dd 0xbf860001    ; 0186c: s_set_vgpr_msb 1
    dd 0xd7600004, 0x02010b00    ; 01870: v_readlane_b32 s4, v0 /*v256*/, 5
    dd 0xd7600005, 0x02010d00    ; 01878: v_readlane_b32 s5, v0 /*v256*/, 6
    dd 0x8b037e09    ; 01880: s_and_b32 s3, s9, exec_lo
    dd 0x98038081    ; 01884: s_cselect_b32 s3, 1, 0
    dd 0xbf870009    ; 01888: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbf078103    ; 0188c: s_cmp_lg_u32 s3, 1
    dd 0xf4100042, 0xf8000098    ; 01890: s_load_b32 s1, s[4:5], 0x98 nv
    dd 0xbf860100    ; 01898: s_set_vgpr_msb 0x100
    dd 0xbfa20046    ; 0189c: s_cbranch_scc1 70
    dd 0xbfc60001    ; 018a0: s_wait_dscnt 0x1
    dd 0xbf88ff83    ; 018a4: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf860004    ; 018a8: s_set_vgpr_msb 4
    dd 0xcc3a0000, 0x4203fd42, 0xcc332022, 0x0202c512    ; 018ac: v_wmma_scale16_f32_16x16x128_f8f6f4 v[34:41], v[18:25], v[98:113] /*v[354:369]*/, 0, v[66:67], v[254:255] matrix_a_fmt:MATRIX_FMT_FP4 matrix_a_scale_fmt:MATRIX_SCALE_FMT_E4M3
    dd 0x91097e02    ; 018bc: s_and_not1_b32 s9, s2, exec_lo
    dd 0xd657002b, 0x00f20e88    ; 018c0: v_and_or_b32 v43, 8, v7 /*v263*/, s60
    dd 0xbf870291    ; 018c8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(TRANS32_DEP_1)
    dd 0xd645002b, 0x01a1832b    ; 018cc: v_xad_u32 v43, v43, -1, s104
    dd 0xcc3a0000, 0x4202a544, 0xcc332022, 0x048ae51a    ; 018d4: v_wmma_scale16_f32_16x16x128_f8f6f4 v[34:41], v[26:33], v[114:129] /*v[370:385]*/, v[34:41], v[68:69], v[82:83] matrix_a_fmt:MATRIX_FMT_FP4 matrix_a_scale_fmt:MATRIX_SCALE_FMT_E4M3
    dd 0xbf860400    ; 018e4: s_set_vgpr_msb 0x400
    dd 0xbf8702c1    ; 018e8: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(TRANS32_DEP_1)
    dd 0x7c8256c1    ; 018ec: v_cmp_lt_i32_e32 vcc_lo, -1, v43
    dd 0xd4410002, 0x02025680    ; 018f0: v_cmp_lt_i32_e64 s2, 0, v43
    dd 0xd4410003, 0x02025681    ; 018f8: v_cmp_lt_i32_e64 s3, 1, v43
    dd 0xbfc60000    ; 01900: s_wait_dscnt 0x0
    dd 0xcc3a0000, 0x4202a946, 0xcc332022, 0x048ac502    ; 01904: v_wmma_scale16_f32_16x16x128_f8f6f4 v[34:41], v[2:9], v[98:113], v[34:41], v[70:71], v[84:85] matrix_a_fmt:MATRIX_FMT_FP4 matrix_a_scale_fmt:MATRIX_SCALE_FMT_E4M3
    dd 0xd4410004, 0x02025682    ; 01914: v_cmp_lt_i32_e64 s4, 2, v43
    dd 0xd4410005, 0x02025683    ; 0191c: v_cmp_lt_i32_e64 s5, 3, v43
    dd 0xd4410006, 0x02025684    ; 01924: v_cmp_lt_i32_e64 s6, 4, v43
    dd 0xbf8702d5    ; 0192c: s_delay_alu instid0(TRANS32_DEP_1) | instskip(SKIP_4) | instid1(TRANS32_DEP_1)
    dd 0xcc3a0000, 0x4202ad48, 0xcc332022, 0x048ae50a    ; 01930: v_wmma_scale16_f32_16x16x128_f8f6f4 v[34:41], v[10:17], v[114:129], v[34:41], v[72:73], v[86:87] matrix_a_fmt:MATRIX_FMT_FP4 matrix_a_scale_fmt:MATRIX_SCALE_FMT_E4M3
    dd 0xd4410007, 0x02025685    ; 01940: v_cmp_lt_i32_e64 s7, 5, v43
    dd 0xd4410008, 0x02025686    ; 01948: v_cmp_lt_i32_e64 s8, 6, v43
    dd 0x7e000000    ; 01950: v_nop
    dd 0x7e000000    ; 01954: v_nop
    dd 0x024444ff, 0xff800000    ; 01958: v_cndmask_b32_e32 v34, 0xff800000, v34, vcc_lo
    dd 0xbf870295    ; 01960: s_delay_alu instid0(TRANS32_DEP_1) | instskip(NEXT) | instid1(TRANS32_DEP_1)
    dd 0xd5010023, 0x000a46ff, 0xff800000    ; 01964: v_cndmask_b32_e64 v35, 0xff800000, v35, s2
    dd 0xd5010024, 0x000e48ff, 0xff800000    ; 01970: v_cndmask_b32_e64 v36, 0xff800000, v36, s3
    dd 0xd5010025, 0x00124aff, 0xff800000    ; 0197c: v_cndmask_b32_e64 v37, 0xff800000, v37, s4
    dd 0xd5010026, 0x00164cff, 0xff800000    ; 01988: v_cndmask_b32_e64 v38, 0xff800000, v38, s5
    dd 0xd5010027, 0x001a4eff, 0xff800000    ; 01994: v_cndmask_b32_e64 v39, 0xff800000, v39, s6
    dd 0xd5010028, 0x001e50ff, 0xff800000    ; 019a0: v_cndmask_b32_e64 v40, 0xff800000, v40, s7
    dd 0x8b027e08    ; 019ac: s_and_b32 s2, s8, exec_lo
    dd 0xbf870009    ; 019b0: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8c020209    ; 019b4: s_or_b32 s2, s9, s2
    dd 0x7e5602ff, 0xff800000    ; 019b8: v_mov_b32_e32 v43, 0xff800000
    dd 0xbe832002    ; 019c0: s_and_saveexec_b32 s3, s2
    dd 0x7e560329    ; 019c4: v_mov_b32_e32 v43, v41
    dd 0x8c7e037e    ; 019c8: s_or_b32 exec_lo, exec_lo, s3
    dd 0xd62a0029, 0x04924722    ; 019cc: v_max3_num_f32 v41, v34, v35, v36
    dd 0xd62a002c, 0x04a24f26    ; 019d4: v_max3_num_f32 v44, v38, v39, v40
    dd 0xb0030110    ; 019dc: s_movk_i32 s3, 0x110
    dd 0xbfc70000    ; 019e0: s_wait_kmcnt 0x0
    dd 0xa201ff01, 0x3fb8aa3b    ; 019e4: s_mul_f32 s1, s1, 0x3fb8aa3b
    dd 0xbf860040    ; 019ec: s_set_vgpr_msb 64
    dd 0xd635000f, 0x03fc072a, 0x00011000    ; 019f0: v_mad_u32 v15 /*v271*/, v42, s3, 0x11000
    dd 0xbf864000    ; 019fc: s_set_vgpr_msb 0x4000
    dd 0xca944b29, 0x292a572c    ; 01a00: v_dual_max_num_f32 v41, v41, v37 :: v_dual_max_num_f32 v42, v44, v43
    dd 0xd4490002, 0x0202b08f    ; 01a08: v_cmp_lt_u32_e64 s2, 15, v88
    dd 0xbe850080    ; 01a10: s_mov_b32 s5, 0
    dd 0xbe8400c0    ; 01a14: s_mov_b32 s4, 64
    dd 0xd62a0029, 0x03fe5529, 0xff7fffff    ; 01a18: v_max3_num_f32 v41, v41, v42, 0xff7fffff
    dd 0xd5010061, 0x00094080    ; 01a24: v_cndmask_b32_e64 v97, 0, 32, s2
    dd 0xbf860040    ; 01a2c: s_set_vgpr_msb 64
    dd 0xd5010010, 0x00098080    ; 01a30: v_cndmask_b32_e64 v16 /*v272*/, 0, 64, s2
    dd 0xbf864000    ; 01a38: s_set_vgpr_msb 0x4000
    dd 0xd673002a, 0x02812129    ; 01a3c: v_permlane_xor_b32 v42, v41, 16, 32
    dd 0xbf870091    ; 01a44: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2c525529    ; 01a48: v_max_num_f32_e32 v41, v41, v42
    dd 0x10545201    ; 01a4c: v_mul_f32_e32 v42, s1, v41
    dd 0xbf8700a1    ; 01a50: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x2c5454ff, 0xff7fffff    ; 01a54: v_max_num_f32_e32 v42, 0xff7fffff, v42
    dd 0x5a525201, 0x7f7fffff    ; 01a5c: v_fmaak_f32 v41, s1, v41, 0x7f7fffff
    dd 0x7c2c52ff, 0x41000000    ; 01a64: v_cmp_ge_f32_e32 vcc_lo, 0x41000000, v41
    dd 0xbf077e6a    ; 01a6c: s_cmp_lg_u32 vcc_lo, exec_lo
    dd 0x986a80c1    ; 01a70: s_cselect_b32 vcc_lo, -1, 0
    dd 0x8b035a7e    ; 01a74: s_and_b32 s3, exec_lo, s90
    dd 0x02c054ff, 0xff7fffff    ; 01a78: v_cndmask_b32_e32 v96, 0xff7fffff, v42, vcc_lo
    dd 0xbeea0003    ; 01a80: s_mov_b32 vcc_lo, s3
    dd 0xbf88ff83    ; 01a84: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870121    ; 01a88: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xd6130022, 0x85800322    ; 01a8c: v_fma_f32 v34, v34, s1, -v96
    dd 0xd6130023, 0x85800323    ; 01a94: v_fma_f32 v35, v35, s1, -v96
    dd 0x7eb44b22    ; 01a9c: v_exp_f32_e32 v90, v34
    dd 0x7e000000    ; 01aa0: v_nop
    dd 0xd6130022, 0x85800327    ; 01aa4: v_fma_f32 v34, v39, s1, -v96
    dd 0xbf870003    ; 01aac: s_delay_alu instid0(VALU_DEP_3)
    dd 0x7eb84b23    ; 01ab0: v_exp_f32_e32 v92, v35
    dd 0xbf860040    ; 01ab4: s_set_vgpr_msb 64
    dd 0xbf870001    ; 01ab8: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7e144b22    ; 01abc: v_exp_f32_e32 v10 /*v266*/, v34
    dd 0x7e000000    ; 01ac0: v_nop
    dd 0xbf864000    ; 01ac4: s_set_vgpr_msb 0x4000
    dd 0xbf870256    ; 01ac8: s_delay_alu instid0(TRANS32_DEP_2) | instskip(SKIP_4) | instid1(VALU_DEP_4)
    dd 0x0644b95a    ; 01acc: v_add_f32_e32 v34, v90, v92
    dd 0xd6130024, 0x85800324    ; 01ad0: v_fma_f32 v36, v36, s1, -v96
    dd 0xd6130025, 0x85800325    ; 01ad8: v_fma_f32 v37, v37, s1, -v96
    dd 0xd6130026, 0x85800326    ; 01ae0: v_fma_f32 v38, v38, s1, -v96
    dd 0xd6130023, 0x85800328    ; 01ae8: v_fma_f32 v35, v40, s1, -v96
    dd 0x7eba4b24    ; 01af0: v_exp_f32_e32 v93, v36
    dd 0x7e000000    ; 01af4: v_nop
    dd 0xd6130024, 0x8580032b    ; 01af8: v_fma_f32 v36, v43, s1, -v96
    dd 0xbf860040    ; 01b00: s_set_vgpr_msb 64
    dd 0x7e104b25    ; 01b04: v_exp_f32_e32 v8 /*v264*/, v37
    dd 0x7e124b26    ; 01b08: v_exp_f32_e32 v9 /*v265*/, v38
    dd 0x7e164b23    ; 01b0c: v_exp_f32_e32 v11 /*v267*/, v35
    dd 0x7e000000    ; 01b10: v_nop
    dd 0xbf864004    ; 01b14: s_set_vgpr_msb 0x4004
    dd 0xbf870007    ; 01b18: s_delay_alu instid0(TRANS32_DEP_3)
    dd 0x0646115d    ; 01b1c: v_add_f32_e32 v35, v93, v8 /*v264*/
    dd 0xbf860440    ; 01b20: s_set_vgpr_msb 0x440
    dd 0x7e184b24    ; 01b24: v_exp_f32_e32 v12 /*v268*/, v36
    dd 0x7e000000    ; 01b28: v_nop
    dd 0xbf864005    ; 01b2c: s_set_vgpr_msb 0x4005
    dd 0x06481509    ; 01b30: v_add_f32_e32 v36, v9 /*v265*/, v10 /*v266*/
    dd 0xbf860500    ; 01b34: s_set_vgpr_msb 0x500
    dd 0x06444722    ; 01b38: v_add_f32_e32 v34, v34, v35
    dd 0xbf860005    ; 01b3c: s_set_vgpr_msb 5
    dd 0xbf870005    ; 01b40: s_delay_alu instid0(TRANS32_DEP_1)
    dd 0x0646190b    ; 01b44: v_add_f32_e32 v35, v11 /*v267*/, v12 /*v268*/
    dd 0xbf860500    ; 01b48: s_set_vgpr_msb 0x500
    dd 0xbf870001    ; 01b4c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x06464724    ; 01b50: v_add_f32_e32 v35, v36, v35
    dd 0xbf860040    ; 01b54: s_set_vgpr_msb 64
    dd 0xbf870001    ; 01b58: s_delay_alu instid0(VALU_DEP_1)
    dd 0x061a4722    ; 01b5c: v_add_f32_e32 v13 /*v269*/, v34, v35
    dd 0xbf864041    ; 01b60: s_set_vgpr_msb 0x4041
    dd 0xbf870001    ; 01b64: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd673000e, 0x0281210d    ; 01b68: v_permlane_xor_b32 v14 /*v270*/, v13 /*v269*/, 16, 32
    dd 0xbf864100    ; 01b70: s_set_vgpr_msb 0x4100
    dd 0xbfa3004d    ; 01b74: s_cbranch_vccz 77
    dd 0xbfc60009    ; 01b78: s_wait_dscnt 0x9
    dd 0xd6a9002a, 0x02029d12    ; 01b7c: v_cvt_scale_pk8_bf16_fp8 v[42:45], v[18:19], v78
    dd 0xd6a9002e, 0x02029d14    ; 01b84: v_cvt_scale_pk8_bf16_fp8 v[46:49], v[20:21], v78
    dd 0xbfc60008    ; 01b8c: s_wait_dscnt 0x8
    dd 0xd6a92022, 0x02029d16    ; 01b90: v_cvt_scale_pk8_bf16_fp8 v[34:37], v[22:23], v78 scale_sel:4
    dd 0xd6a92026, 0x02029d18    ; 01b98: v_cvt_scale_pk8_bf16_fp8 v[38:41], v[24:25], v78 scale_sel:4
    dd 0xbfc60007    ; 01ba0: s_wait_dscnt 0x7
    dd 0xd6a9103a, 0x02029d1a    ; 01ba4: v_cvt_scale_pk8_bf16_fp8 v[58:61], v[26:27], v78 scale_sel:2
    dd 0xd6a9103e, 0x02029d1c    ; 01bac: v_cvt_scale_pk8_bf16_fp8 v[62:65], v[28:29], v78 scale_sel:2
    dd 0xbfc60006    ; 01bb4: s_wait_dscnt 0x6
    dd 0xd6a93032, 0x02029d1e    ; 01bb8: v_cvt_scale_pk8_bf16_fp8 v[50:53], v[30:31], v78 scale_sel:6
    dd 0xd6a93036, 0x02029d20    ; 01bc0: v_cvt_scale_pk8_bf16_fp8 v[54:57], v[32:33], v78 scale_sel:6
    dd 0xbfc60005    ; 01bc8: s_wait_dscnt 0x5
    dd 0xd6a9008a, 0x02029f02    ; 01bcc: v_cvt_scale_pk8_bf16_fp8 v[138:141], v[2:3], v79
    dd 0xd6a90092, 0x02029f04    ; 01bd4: v_cvt_scale_pk8_bf16_fp8 v[146:149], v[4:5], v79
    dd 0xbfc60004    ; 01bdc: s_wait_dscnt 0x4
    dd 0xd6a9204a, 0x02029f06    ; 01be0: v_cvt_scale_pk8_bf16_fp8 v[74:77], v[6:7], v79 scale_sel:4
    dd 0xd6a92082, 0x02029f08    ; 01be8: v_cvt_scale_pk8_bf16_fp8 v[130:133], v[8:9], v79 scale_sel:4
    dd 0xbfc60003    ; 01bf0: s_wait_dscnt 0x3
    dd 0xd6a91096, 0x02029f0a    ; 01bf4: v_cvt_scale_pk8_bf16_fp8 v[150:153], v[10:11], v79 scale_sel:2
    dd 0xd6a9109e, 0x02029f0c    ; 01bfc: v_cvt_scale_pk8_bf16_fp8 v[158:161], v[12:13], v79 scale_sel:2
    dd 0xbfc60002    ; 01c04: s_wait_dscnt 0x2
    dd 0xd6a93086, 0x02029f0e    ; 01c08: v_cvt_scale_pk8_bf16_fp8 v[134:137], v[14:15], v79 scale_sel:6
    dd 0xd6a9308e, 0x02029f10    ; 01c10: v_cvt_scale_pk8_bf16_fp8 v[142:145], v[16:17], v79 scale_sel:6
    dd 0xd6a900c6, 0x0202a1a2    ; 01c18: v_cvt_scale_pk8_bf16_fp8 v[198:201], v[162:163], v80
    dd 0xd6a900ce, 0x0202a1a4    ; 01c20: v_cvt_scale_pk8_bf16_fp8 v[206:209], v[164:165], v80
    dd 0xd6a9209a, 0x0202a1a6    ; 01c28: v_cvt_scale_pk8_bf16_fp8 v[154:157], v[166:167], v80 scale_sel:4
    dd 0xd6a920c2, 0x0202a1a8    ; 01c30: v_cvt_scale_pk8_bf16_fp8 v[194:197], v[168:169], v80 scale_sel:4
    dd 0xd6a910d6, 0x0202a1aa    ; 01c38: v_cvt_scale_pk8_bf16_fp8 v[214:217], v[170:171], v80 scale_sel:2
    dd 0xd6a910de, 0x0202a1ac    ; 01c40: v_cvt_scale_pk8_bf16_fp8 v[222:225], v[172:173], v80 scale_sel:2
    dd 0xd6a930ca, 0x0202a1ae    ; 01c48: v_cvt_scale_pk8_bf16_fp8 v[202:205], v[174:175], v80 scale_sel:6
    dd 0xd6a930d2, 0x0202a1b0    ; 01c50: v_cvt_scale_pk8_bf16_fp8 v[210:213], v[176:177], v80 scale_sel:6
    dd 0xd6a900ea, 0x0202a3b2    ; 01c58: v_cvt_scale_pk8_bf16_fp8 v[234:237], v[178:179], v81
    dd 0xd6a900f2, 0x0202a3b4    ; 01c60: v_cvt_scale_pk8_bf16_fp8 v[242:245], v[180:181], v81
    dd 0xd6a920da, 0x0202a3b6    ; 01c68: v_cvt_scale_pk8_bf16_fp8 v[218:221], v[182:183], v81 scale_sel:4
    dd 0xd6a920e2, 0x0202a3b8    ; 01c70: v_cvt_scale_pk8_bf16_fp8 v[226:229], v[184:185], v81 scale_sel:4
    dd 0xbfc60001    ; 01c78: s_wait_dscnt 0x1
    dd 0xd6a910f6, 0x0202a3ba    ; 01c7c: v_cvt_scale_pk8_bf16_fp8 v[246:249], v[186:187], v81 scale_sel:2
    dd 0xbf860040    ; 01c84: s_set_vgpr_msb 64
    dd 0xd6a91002, 0x0202a3bc    ; 01c88: v_cvt_scale_pk8_bf16_fp8 v[2:5] /*v[258:261]*/, v[188:189], v81 scale_sel:2
    dd 0xbf864000    ; 01c90: s_set_vgpr_msb 0x4000
    dd 0xbfc60000    ; 01c94: s_wait_dscnt 0x0
    dd 0xd6a930e6, 0x0202a3be    ; 01c98: v_cvt_scale_pk8_bf16_fp8 v[230:233], v[190:191], v81 scale_sel:6
    dd 0xd6a930ee, 0x0202a3c0    ; 01ca0: v_cvt_scale_pk8_bf16_fp8 v[238:241], v[192:193], v81 scale_sel:6
    dd 0xbfa00001    ; 01ca8: s_branch 1
    dd 0xbe8500c1    ; 01cac: s_mov_b32 s5, -1
    dd 0xbf860040    ; 01cb0: s_set_vgpr_msb 64
    dd 0xd7610000, 0x02013660    ; 01cb4: v_writelane_b32 v0 /*v256*/, s96, 27
    dd 0x8b037e05    ; 01cbc: s_and_b32 s3, s5, exec_lo
    dd 0xbf864001    ; 01cc0: s_set_vgpr_msb 0x4001
    dd 0x4ac2c30f    ; 01cc4: v_add_nc_u32_e32 v97, v15 /*v271*/, v97
    dd 0xbf860145    ; 01cc8: s_set_vgpr_msb 0x145
    dd 0x4b08210f    ; 01ccc: v_add_nc_u32_e32 v132 /*v388*/, v15 /*v271*/, v16 /*v272*/
    dd 0x98038081    ; 01cd0: s_cselect_b32 s3, 1, 0
    dd 0xd7610000, 0x02013862    ; 01cd4: v_writelane_b32 v0 /*v256*/, s98, 28
    dd 0xbf078103    ; 01cdc: s_cmp_lg_u32 s3, 1
    dd 0xbf864500    ; 01ce0: s_set_vgpr_msb 0x4500
    dd 0xbfa201e5    ; 01ce4: s_cbranch_scc1 485
    dd 0xbfc60001    ; 01ce8: s_wait_dscnt 0x1
    dd 0xcf555159, 0x00420159, 0x2b00432a    ; 01cec: v_dual_lshrrev_b32 v42, v89, v66 :: v_dual_lshrrev_b32 v43, v89, v67
    dd 0xcf555159, 0x00440159, 0x2d00452c    ; 01cf8: v_dual_lshrrev_b32 v44, v89, v68 :: v_dual_lshrrev_b32 v45, v89, v69
    dd 0xbfc60000    ; 01d04: s_wait_dscnt 0x0
    dd 0x325c8d59    ; 01d08: v_lshrrev_b32_e32 v46, v89, v70
    dd 0xd6a000ca, 0x0201ff03, 0x7f7f7f7f    ; 01d0c: v_cvt_scale_pk8_bf16_fp4 v[202:205], v3, 0x7f7f7f7f
    dd 0xcf555159, 0x00480159, 0x2f004903    ; 01d18: v_dual_lshrrev_b32 v3, v89, v72 :: v_dual_lshrrev_b32 v47, v89, v73
    dd 0xbf860040    ; 01d24: s_set_vgpr_msb 64
    dd 0xd6a00010, 0x0201ff10, 0x7f7f7f7f    ; 01d28: v_cvt_scale_pk8_bf16_fp4 v[16:19] /*v[272:275]*/, v16, 0x7f7f7f7f
    dd 0xd6a00014, 0x0201ff11, 0x7f7f7f7f    ; 01d34: v_cvt_scale_pk8_bf16_fp4 v[20:23] /*v[276:279]*/, v17, 0x7f7f7f7f
    dd 0xbf864000    ; 01d40: s_set_vgpr_msb 0x4000
    dd 0x7e20d92a    ; 01d44: v_cvt_f32_fp8_e32 v16, v42
    dd 0xd5ec1011, 0x0201012a    ; 01d48: v_cvt_f32_fp8_e64 v17, v42 byte_sel:1
    dd 0x7e54d92b    ; 01d50: v_cvt_f32_fp8_e32 v42, v43
    dd 0xd5ec102b, 0x0201012b    ; 01d54: v_cvt_f32_fp8_e64 v43, v43 byte_sel:1
    dd 0x7e60d92c    ; 01d5c: v_cvt_f32_fp8_e32 v48, v44
    dd 0xd5ec102c, 0x0201012c    ; 01d60: v_cvt_f32_fp8_e64 v44, v44 byte_sel:1
    dd 0xd6a00022, 0x0201ff12, 0x7f7f7f7f    ; 01d68: v_cvt_scale_pk8_bf16_fp4 v[34:37], v18, 0x7f7f7f7f
    dd 0xd6a00026, 0x0201ff13, 0x7f7f7f7f    ; 01d74: v_cvt_scale_pk8_bf16_fp4 v[38:41], v19, 0x7f7f7f7f
    dd 0xd6a00032, 0x0201ff14, 0x7f7f7f7f    ; 01d80: v_cvt_scale_pk8_bf16_fp4 v[50:53], v20, 0x7f7f7f7f
    dd 0xd6a00012, 0x0201ff15, 0x7f7f7f7f    ; 01d8c: v_cvt_scale_pk8_bf16_fp4 v[18:21], v21, 0x7f7f7f7f
    dd 0xd6a000c6, 0x0201ff02, 0x7f7f7f7f    ; 01d98: v_cvt_scale_pk8_bf16_fp4 v[198:201], v2, 0x7f7f7f7f
    dd 0x32048f59    ; 01da4: v_lshrrev_b32_e32 v2, v89, v71
    dd 0x7e62d92d    ; 01da8: v_cvt_f32_fp8_e32 v49, v45
    dd 0xd5ec102d, 0x0201012d    ; 01dac: v_cvt_f32_fp8_e64 v45, v45 byte_sel:1
    dd 0x7e74d92e    ; 01db4: v_cvt_f32_fp8_e32 v58, v46
    dd 0xd5ec102e, 0x0201012e    ; 01db8: v_cvt_f32_fp8_e64 v46, v46 byte_sel:1
    dd 0x7e7ad92f    ; 01dc0: v_cvt_f32_fp8_e32 v61, v47
    dd 0xd5ec102f, 0x0201012f    ; 01dc4: v_cvt_f32_fp8_e64 v47, v47 byte_sel:1
    dd 0xd76d0010, 0x02000110    ; 01dcc: v_cvt_pk_bf16_f32 v16, v16, s0
    dd 0xd76d0011, 0x02000111    ; 01dd4: v_cvt_pk_bf16_f32 v17, v17, s0
    dd 0xd76d002a, 0x0200012a    ; 01ddc: v_cvt_pk_bf16_f32 v42, v42, s0
    dd 0xd76d008a, 0x0200012b    ; 01de4: v_cvt_pk_bf16_f32 v138, v43, s0
    dd 0xd76d008b, 0x02000130    ; 01dec: v_cvt_pk_bf16_f32 v139, v48, s0
    dd 0xd76d008c, 0x0200012c    ; 01df4: v_cvt_pk_bf16_f32 v140, v44, s0
    dd 0xd6a00036, 0x0201ff16, 0x7f7f7f7f    ; 01dfc: v_cvt_scale_pk8_bf16_fp4 v[54:57], v22, 0x7f7f7f7f
    dd 0xd6a0003e, 0x0201ff17, 0x7f7f7f7f    ; 01e08: v_cvt_scale_pk8_bf16_fp4 v[62:65], v23, 0x7f7f7f7f
    dd 0xd6a0004a, 0x0201ff18, 0x7f7f7f7f    ; 01e14: v_cvt_scale_pk8_bf16_fp4 v[74:77], v24, 0x7f7f7f7f
    dd 0xd6a00016, 0x0201ff19, 0x7f7f7f7f    ; 01e20: v_cvt_scale_pk8_bf16_fp4 v[22:25], v25, 0x7f7f7f7f
    dd 0xd6a00082, 0x0201ff1a, 0x7f7f7f7f    ; 01e2c: v_cvt_scale_pk8_bf16_fp4 v[130:133], v26, 0x7f7f7f7f
    dd 0xd6a00086, 0x0201ff1b, 0x7f7f7f7f    ; 01e38: v_cvt_scale_pk8_bf16_fp4 v[134:137], v27, 0x7f7f7f7f
    dd 0xd6a0008e, 0x0201ff1c, 0x7f7f7f7f    ; 01e44: v_cvt_scale_pk8_bf16_fp4 v[142:145], v28, 0x7f7f7f7f
    dd 0xd6a0001a, 0x0201ff1d, 0x7f7f7f7f    ; 01e50: v_cvt_scale_pk8_bf16_fp4 v[26:29], v29, 0x7f7f7f7f
    dd 0x7e76d902    ; 01e5c: v_cvt_f32_fp8_e32 v59, v2
    dd 0xd5ec1002, 0x02010102    ; 01e60: v_cvt_f32_fp8_e64 v2, v2 byte_sel:1
    dd 0x7e78d903    ; 01e68: v_cvt_f32_fp8_e32 v60, v3
    dd 0xd76d009e, 0x02000131    ; 01e6c: v_cvt_pk_bf16_f32 v158, v49, s0
    dd 0xd76d009f, 0x0200012d    ; 01e74: v_cvt_pk_bf16_f32 v159, v45, s0
    dd 0xd76d00a0, 0x0200013a    ; 01e7c: v_cvt_pk_bf16_f32 v160, v58, s0
    dd 0xd76d00de, 0x0200012e    ; 01e84: v_cvt_pk_bf16_f32 v222, v46, s0
    dd 0xbf860040    ; 01e8c: s_set_vgpr_msb 64
    dd 0xd76d000f, 0x0200012f    ; 01e90: v_cvt_pk_bf16_f32 v15 /*v271*/, v47, s0
    dd 0xbf864000    ; 01e98: s_set_vgpr_msb 0x4000
    dd 0xd59c008d, 0x0201012a    ; 01e9c: v_mov_b16_e64 v141.l, v42.l
    dd 0xcc2a402d, 0x0a022125    ; 01ea4: v_pk_mul_bf16 v45, v37, v16 op_sel_hi:[1,0]
    dd 0xcc2a402c, 0x0a022124    ; 01eac: v_pk_mul_bf16 v44, v36, v16 op_sel_hi:[1,0]
    dd 0xcc2a402b, 0x0a022123    ; 01eb4: v_pk_mul_bf16 v43, v35, v16 op_sel_hi:[1,0]
    dd 0xcc2a402a, 0x0a022122    ; 01ebc: v_pk_mul_bf16 v42, v34, v16 op_sel_hi:[1,0]
    dd 0xcc2a4031, 0x0a022129    ; 01ec4: v_pk_mul_bf16 v49, v41, v16 op_sel_hi:[1,0]
    dd 0xcc2a4030, 0x0a022128    ; 01ecc: v_pk_mul_bf16 v48, v40, v16 op_sel_hi:[1,0]
    dd 0xcc2a402f, 0x0a022127    ; 01ed4: v_pk_mul_bf16 v47, v39, v16 op_sel_hi:[1,0]
    dd 0xcc2a402e, 0x0a022126    ; 01edc: v_pk_mul_bf16 v46, v38, v16 op_sel_hi:[1,0]
    dd 0xcc2a4025, 0x0a022335    ; 01ee4: v_pk_mul_bf16 v37, v53, v17 op_sel_hi:[1,0]
    dd 0xcc2a4024, 0x0a022334    ; 01eec: v_pk_mul_bf16 v36, v52, v17 op_sel_hi:[1,0]
    dd 0xcc2a4023, 0x0a022333    ; 01ef4: v_pk_mul_bf16 v35, v51, v17 op_sel_hi:[1,0]
    dd 0xcc2a4022, 0x0a022332    ; 01efc: v_pk_mul_bf16 v34, v50, v17 op_sel_hi:[1,0]
    dd 0xcc2a4029, 0x0a022315    ; 01f04: v_pk_mul_bf16 v41, v21, v17 op_sel_hi:[1,0]
    dd 0xcc2a4028, 0x0a022314    ; 01f0c: v_pk_mul_bf16 v40, v20, v17 op_sel_hi:[1,0]
    dd 0xcc2a4027, 0x0a022313    ; 01f14: v_pk_mul_bf16 v39, v19, v17 op_sel_hi:[1,0]
    dd 0xcc2a4026, 0x0a022312    ; 01f1c: v_pk_mul_bf16 v38, v18, v17 op_sel_hi:[1,0]
    dd 0xd59c0010, 0x0201018a    ; 01f24: v_mov_b16_e64 v16.l, v138.l
    dd 0xd59c0011, 0x0201018b    ; 01f2c: v_mov_b16_e64 v17.l, v139.l
    dd 0xd59c0012, 0x0201018c    ; 01f34: v_mov_b16_e64 v18.l, v140.l
    dd 0xd6a00096, 0x0201ff1e, 0x7f7f7f7f    ; 01f3c: v_cvt_scale_pk8_bf16_fp4 v[150:153], v30, 0x7f7f7f7f
    dd 0xd6a0009a, 0x0201ff1f, 0x7f7f7f7f    ; 01f48: v_cvt_scale_pk8_bf16_fp4 v[154:157], v31, 0x7f7f7f7f
    dd 0xd6a000c2, 0x0201ff20, 0x7f7f7f7f    ; 01f54: v_cvt_scale_pk8_bf16_fp4 v[194:197], v32, 0x7f7f7f7f
    dd 0xd6a0001e, 0x0201ff21, 0x7f7f7f7f    ; 01f60: v_cvt_scale_pk8_bf16_fp4 v[30:33], v33, 0x7f7f7f7f
    dd 0xd5ec1003, 0x02010103    ; 01f6c: v_cvt_f32_fp8_e64 v3, v3 byte_sel:1
    dd 0xd76d00df, 0x0200013b    ; 01f74: v_cvt_pk_bf16_f32 v223, v59, s0
    dd 0xd76d00e0, 0x02000102    ; 01f7c: v_cvt_pk_bf16_f32 v224, v2, s0
    dd 0xd76d00f2, 0x0200013c    ; 01f84: v_cvt_pk_bf16_f32 v242, v60, s0
    dd 0xd76d00f3, 0x0200013d    ; 01f8c: v_cvt_pk_bf16_f32 v243, v61, s0
    dd 0xcc2a403d, 0x0a031b39    ; 01f94: v_pk_mul_bf16 v61, v57, v141 op_sel_hi:[1,0]
    dd 0xcc2a403c, 0x0a031b38    ; 01f9c: v_pk_mul_bf16 v60, v56, v141 op_sel_hi:[1,0]
    dd 0xcc2a403b, 0x0a031b37    ; 01fa4: v_pk_mul_bf16 v59, v55, v141 op_sel_hi:[1,0]
    dd 0xcc2a403a, 0x0a031b36    ; 01fac: v_pk_mul_bf16 v58, v54, v141 op_sel_hi:[1,0]
    dd 0xcc2a4041, 0x0a031b41    ; 01fb4: v_pk_mul_bf16 v65, v65, v141 op_sel_hi:[1,0]
    dd 0xcc2a4040, 0x0a031b40    ; 01fbc: v_pk_mul_bf16 v64, v64, v141 op_sel_hi:[1,0]
    dd 0xcc2a403f, 0x0a031b3f    ; 01fc4: v_pk_mul_bf16 v63, v63, v141 op_sel_hi:[1,0]
    dd 0xcc2a403e, 0x0a031b3e    ; 01fcc: v_pk_mul_bf16 v62, v62, v141 op_sel_hi:[1,0]
    dd 0xcc2a4035, 0x0a02214d    ; 01fd4: v_pk_mul_bf16 v53, v77, v16 op_sel_hi:[1,0]
    dd 0xcc2a4034, 0x0a02214c    ; 01fdc: v_pk_mul_bf16 v52, v76, v16 op_sel_hi:[1,0]
    dd 0xcc2a4033, 0x0a02214b    ; 01fe4: v_pk_mul_bf16 v51, v75, v16 op_sel_hi:[1,0]
    dd 0xcc2a4032, 0x0a02214a    ; 01fec: v_pk_mul_bf16 v50, v74, v16 op_sel_hi:[1,0]
    dd 0xcc2a4039, 0x0a022119    ; 01ff4: v_pk_mul_bf16 v57, v25, v16 op_sel_hi:[1,0]
    dd 0xcc2a4038, 0x0a022118    ; 01ffc: v_pk_mul_bf16 v56, v24, v16 op_sel_hi:[1,0]
    dd 0xcc2a4037, 0x0a022117    ; 02004: v_pk_mul_bf16 v55, v23, v16 op_sel_hi:[1,0]
    dd 0xcc2a4036, 0x0a022116    ; 0200c: v_pk_mul_bf16 v54, v22, v16 op_sel_hi:[1,0]
    dd 0xcc2a408d, 0x0a022385    ; 02014: v_pk_mul_bf16 v141, v133, v17 op_sel_hi:[1,0]
    dd 0xcc2a408c, 0x0a022384    ; 0201c: v_pk_mul_bf16 v140, v132, v17 op_sel_hi:[1,0]
    dd 0xcc2a408b, 0x0a022383    ; 02024: v_pk_mul_bf16 v139, v131, v17 op_sel_hi:[1,0]
    dd 0xcc2a408a, 0x0a022382    ; 0202c: v_pk_mul_bf16 v138, v130, v17 op_sel_hi:[1,0]
    dd 0xcc2a4095, 0x0a022389    ; 02034: v_pk_mul_bf16 v149, v137, v17 op_sel_hi:[1,0]
    dd 0xcc2a4094, 0x0a022388    ; 0203c: v_pk_mul_bf16 v148, v136, v17 op_sel_hi:[1,0]
    dd 0xcc2a4093, 0x0a022387    ; 02044: v_pk_mul_bf16 v147, v135, v17 op_sel_hi:[1,0]
    dd 0xcc2a4092, 0x0a022386    ; 0204c: v_pk_mul_bf16 v146, v134, v17 op_sel_hi:[1,0]
    dd 0xcc2a404d, 0x0a022591    ; 02054: v_pk_mul_bf16 v77, v145, v18 op_sel_hi:[1,0]
    dd 0xcc2a404c, 0x0a022590    ; 0205c: v_pk_mul_bf16 v76, v144, v18 op_sel_hi:[1,0]
    dd 0xcc2a404b, 0x0a02258f    ; 02064: v_pk_mul_bf16 v75, v143, v18 op_sel_hi:[1,0]
    dd 0xcc2a404a, 0x0a02258e    ; 0206c: v_pk_mul_bf16 v74, v142, v18 op_sel_hi:[1,0]
    dd 0xcc2a4085, 0x0a02251d    ; 02074: v_pk_mul_bf16 v133, v29, v18 op_sel_hi:[1,0]
    dd 0xcc2a4084, 0x0a02251c    ; 0207c: v_pk_mul_bf16 v132, v28, v18 op_sel_hi:[1,0]
    dd 0xcc2a4083, 0x0a02251b    ; 02084: v_pk_mul_bf16 v131, v27, v18 op_sel_hi:[1,0]
    dd 0xcc2a4082, 0x0a02251a    ; 0208c: v_pk_mul_bf16 v130, v26, v18 op_sel_hi:[1,0]
    dd 0xd59c0010, 0x0201019e    ; 02094: v_mov_b16_e64 v16.l, v158.l
    dd 0xd59c0011, 0x0201019f    ; 0209c: v_mov_b16_e64 v17.l, v159.l
    dd 0xd59c0012, 0x020101a0    ; 020a4: v_mov_b16_e64 v18.l, v160.l
    dd 0xd6a000d2, 0x0201ff04, 0x7f7f7f7f    ; 020ac: v_cvt_scale_pk8_bf16_fp4 v[210:213], v4, 0x7f7f7f7f
    dd 0xd6a000d6, 0x0201ff05, 0x7f7f7f7f    ; 020b8: v_cvt_scale_pk8_bf16_fp4 v[214:217], v5, 0x7f7f7f7f
    dd 0xd6a000da, 0x0201ff06, 0x7f7f7f7f    ; 020c4: v_cvt_scale_pk8_bf16_fp4 v[218:221], v6, 0x7f7f7f7f
    dd 0xd6a00004, 0x0201ff07, 0x7f7f7f7f    ; 020d0: v_cvt_scale_pk8_bf16_fp4 v[4:7], v7, 0x7f7f7f7f
    dd 0xd6a000e2, 0x0201ff08, 0x7f7f7f7f    ; 020dc: v_cvt_scale_pk8_bf16_fp4 v[226:229], v8, 0x7f7f7f7f
    dd 0xd6a000ee, 0x0201ff0c, 0x7f7f7f7f    ; 020e8: v_cvt_scale_pk8_bf16_fp4 v[238:241], v12, 0x7f7f7f7f
    dd 0xd6a000f6, 0x0201ff0d, 0x7f7f7f7f    ; 020f4: v_cvt_scale_pk8_bf16_fp4 v[246:249], v13, 0x7f7f7f7f
    dd 0xd76d0003, 0x02000103    ; 02100: v_cvt_pk_bf16_f32 v3, v3, s0
    dd 0xcc2a4099, 0x0a022199    ; 02108: v_pk_mul_bf16 v153, v153, v16 op_sel_hi:[1,0]
    dd 0xcc2a4098, 0x0a022198    ; 02110: v_pk_mul_bf16 v152, v152, v16 op_sel_hi:[1,0]
    dd 0xcc2a4097, 0x0a022197    ; 02118: v_pk_mul_bf16 v151, v151, v16 op_sel_hi:[1,0]
    dd 0xcc2a4096, 0x0a022196    ; 02120: v_pk_mul_bf16 v150, v150, v16 op_sel_hi:[1,0]
    dd 0xcc2a40a1, 0x0a02219d    ; 02128: v_pk_mul_bf16 v161, v157, v16 op_sel_hi:[1,0]
    dd 0xcc2a40a0, 0x0a02219c    ; 02130: v_pk_mul_bf16 v160, v156, v16 op_sel_hi:[1,0]
    dd 0xcc2a409f, 0x0a02219b    ; 02138: v_pk_mul_bf16 v159, v155, v16 op_sel_hi:[1,0]
    dd 0xcc2a409e, 0x0a02219a    ; 02140: v_pk_mul_bf16 v158, v154, v16 op_sel_hi:[1,0]
    dd 0xcc2a4089, 0x0a0223c5    ; 02148: v_pk_mul_bf16 v137, v197, v17 op_sel_hi:[1,0]
    dd 0xcc2a4088, 0x0a0223c4    ; 02150: v_pk_mul_bf16 v136, v196, v17 op_sel_hi:[1,0]
    dd 0xcc2a4087, 0x0a0223c3    ; 02158: v_pk_mul_bf16 v135, v195, v17 op_sel_hi:[1,0]
    dd 0xcc2a4086, 0x0a0223c2    ; 02160: v_pk_mul_bf16 v134, v194, v17 op_sel_hi:[1,0]
    dd 0xcc2a4091, 0x0a022321    ; 02168: v_pk_mul_bf16 v145, v33, v17 op_sel_hi:[1,0]
    dd 0xcc2a4090, 0x0a022320    ; 02170: v_pk_mul_bf16 v144, v32, v17 op_sel_hi:[1,0]
    dd 0xcc2a408f, 0x0a02231f    ; 02178: v_pk_mul_bf16 v143, v31, v17 op_sel_hi:[1,0]
    dd 0xcc2a408e, 0x0a02231e    ; 02180: v_pk_mul_bf16 v142, v30, v17 op_sel_hi:[1,0]
    dd 0xcc2a40c9, 0x0a0225c9    ; 02188: v_pk_mul_bf16 v201, v201, v18 op_sel_hi:[1,0]
    dd 0xcc2a40c8, 0x0a0225c8    ; 02190: v_pk_mul_bf16 v200, v200, v18 op_sel_hi:[1,0]
    dd 0xcc2a40c7, 0x0a0225c7    ; 02198: v_pk_mul_bf16 v199, v199, v18 op_sel_hi:[1,0]
    dd 0xcc2a40c6, 0x0a0225c6    ; 021a0: v_pk_mul_bf16 v198, v198, v18 op_sel_hi:[1,0]
    dd 0xcc2a40d1, 0x0a0225cd    ; 021a8: v_pk_mul_bf16 v209, v205, v18 op_sel_hi:[1,0]
    dd 0xcc2a40d0, 0x0a0225cc    ; 021b0: v_pk_mul_bf16 v208, v204, v18 op_sel_hi:[1,0]
    dd 0xcc2a40cf, 0x0a0225cb    ; 021b8: v_pk_mul_bf16 v207, v203, v18 op_sel_hi:[1,0]
    dd 0xcc2a40ce, 0x0a0225ca    ; 021c0: v_pk_mul_bf16 v206, v202, v18 op_sel_hi:[1,0]
    dd 0xd59c0010, 0x020101de    ; 021c8: v_mov_b16_e64 v16.l, v222.l
    dd 0xd59c0011, 0x020101df    ; 021d0: v_mov_b16_e64 v17.l, v223.l
    dd 0xd59c0012, 0x020101e0    ; 021d8: v_mov_b16_e64 v18.l, v224.l
    dd 0xd6a000e6, 0x0201ff09, 0x7f7f7f7f    ; 021e0: v_cvt_scale_pk8_bf16_fp4 v[230:233], v9, 0x7f7f7f7f
    dd 0xd6a000ea, 0x0201ff0a, 0x7f7f7f7f    ; 021ec: v_cvt_scale_pk8_bf16_fp4 v[234:237], v10, 0x7f7f7f7f
    dd 0xd6a00008, 0x0201ff0b, 0x7f7f7f7f    ; 021f8: v_cvt_scale_pk8_bf16_fp4 v[8:11], v11, 0x7f7f7f7f
    dd 0xbf860040    ; 02204: s_set_vgpr_msb 64
    dd 0xd6a00002, 0x0201ff0e, 0x7f7f7f7f    ; 02208: v_cvt_scale_pk8_bf16_fp4 v[2:5] /*v[258:261]*/, v14, 0x7f7f7f7f
    dd 0xbf864000    ; 02214: s_set_vgpr_msb 0x4000
    dd 0xd6a0000c, 0x0201ff0f, 0x7f7f7f7f    ; 02218: v_cvt_scale_pk8_bf16_fp4 v[12:15], v15, 0x7f7f7f7f
    dd 0xcc2a40c5, 0x0a0221d9    ; 02224: v_pk_mul_bf16 v197, v217, v16 op_sel_hi:[1,0]
    dd 0xcc2a40c4, 0x0a0221d8    ; 0222c: v_pk_mul_bf16 v196, v216, v16 op_sel_hi:[1,0]
    dd 0xcc2a40c3, 0x0a0221d7    ; 02234: v_pk_mul_bf16 v195, v215, v16 op_sel_hi:[1,0]
    dd 0xcc2a40c2, 0x0a0221d6    ; 0223c: v_pk_mul_bf16 v194, v214, v16 op_sel_hi:[1,0]
    dd 0xcc2a40d9, 0x0a0223dd    ; 02244: v_pk_mul_bf16 v217, v221, v17 op_sel_hi:[1,0]
    dd 0xcc2a40d8, 0x0a0223dc    ; 0224c: v_pk_mul_bf16 v216, v220, v17 op_sel_hi:[1,0]
    dd 0xcc2a40d7, 0x0a0223db    ; 02254: v_pk_mul_bf16 v215, v219, v17 op_sel_hi:[1,0]
    dd 0xcc2a40d6, 0x0a0223da    ; 0225c: v_pk_mul_bf16 v214, v218, v17 op_sel_hi:[1,0]
    dd 0xcc2a40df, 0x0a022305    ; 02264: v_pk_mul_bf16 v223, v5, v17 op_sel_hi:[1,0]
    dd 0xcc2a40de, 0x0a022304    ; 0226c: v_pk_mul_bf16 v222, v4, v17 op_sel_hi:[1,0]
    dd 0xcc2a40cd, 0x0a0225e5    ; 02274: v_pk_mul_bf16 v205, v229, v18 op_sel_hi:[1,0]
    dd 0xcc2a40cc, 0x0a0225e4    ; 0227c: v_pk_mul_bf16 v204, v228, v18 op_sel_hi:[1,0]
    dd 0xcc2a40cb, 0x0a0225e3    ; 02284: v_pk_mul_bf16 v203, v227, v18 op_sel_hi:[1,0]
    dd 0xcc2a40ca, 0x0a0225e2    ; 0228c: v_pk_mul_bf16 v202, v226, v18 op_sel_hi:[1,0]
    dd 0xd59c0004, 0x020101f2    ; 02294: v_mov_b16_e64 v4.l, v242.l
    dd 0xd59c0005, 0x020101f3    ; 0229c: v_mov_b16_e64 v5.l, v243.l
    dd 0xcc2a40dd, 0x0a0207f1    ; 022a4: v_pk_mul_bf16 v221, v241, v3 op_sel_hi:[1,0]
    dd 0xcc2a40dc, 0x0a0207f0    ; 022ac: v_pk_mul_bf16 v220, v240, v3 op_sel_hi:[1,0]
    dd 0xcc2a40db, 0x0a0207ef    ; 022b4: v_pk_mul_bf16 v219, v239, v3 op_sel_hi:[1,0]
    dd 0xcc2a40da, 0x0a0207ee    ; 022bc: v_pk_mul_bf16 v218, v238, v3 op_sel_hi:[1,0]
    dd 0xcc2a40e5, 0x0a0207f9    ; 022c4: v_pk_mul_bf16 v229, v249, v3 op_sel_hi:[1,0]
    dd 0xcc2a40e4, 0x0a0207f8    ; 022cc: v_pk_mul_bf16 v228, v248, v3 op_sel_hi:[1,0]
    dd 0xcc2a40e3, 0x0a0207f7    ; 022d4: v_pk_mul_bf16 v227, v247, v3 op_sel_hi:[1,0]
    dd 0xcc2a40e2, 0x0a0207f6    ; 022dc: v_pk_mul_bf16 v226, v246, v3 op_sel_hi:[1,0]
    dd 0xbf860001    ; 022e4: s_set_vgpr_msb 1
    dd 0xd59c0003, 0x0201010f    ; 022e8: v_mov_b16_e64 v3.l, v15.l /*v271.l*/
    dd 0x7e040384    ; 022f0: v_mov_b32_e32 v2, v132 /*v388*/
    dd 0xbf860100    ; 022f4: s_set_vgpr_msb 0x100
    dd 0xcc2a409d, 0x0a0221d5    ; 022f8: v_pk_mul_bf16 v157, v213, v16 op_sel_hi:[1,0]
    dd 0xcc2a409c, 0x0a0221d4    ; 02300: v_pk_mul_bf16 v156, v212, v16 op_sel_hi:[1,0]
    dd 0xcc2a409b, 0x0a0221d3    ; 02308: v_pk_mul_bf16 v155, v211, v16 op_sel_hi:[1,0]
    dd 0xcc2a409a, 0x0a0221d2    ; 02310: v_pk_mul_bf16 v154, v210, v16 op_sel_hi:[1,0]
    dd 0xcc2a40e1, 0x0a022307    ; 02318: v_pk_mul_bf16 v225, v7, v17 op_sel_hi:[1,0]
    dd 0xcc2a40e0, 0x0a022306    ; 02320: v_pk_mul_bf16 v224, v6, v17 op_sel_hi:[1,0]
    dd 0xcc2a40d5, 0x0a0225e9    ; 02328: v_pk_mul_bf16 v213, v233, v18 op_sel_hi:[1,0]
    dd 0xcc2a40d4, 0x0a0225e8    ; 02330: v_pk_mul_bf16 v212, v232, v18 op_sel_hi:[1,0]
    dd 0xcc2a40d3, 0x0a0225e7    ; 02338: v_pk_mul_bf16 v211, v231, v18 op_sel_hi:[1,0]
    dd 0xcc2a40d2, 0x0a0225e6    ; 02340: v_pk_mul_bf16 v210, v230, v18 op_sel_hi:[1,0]
    dd 0xcc2a40ed, 0x0a0209ed    ; 02348: v_pk_mul_bf16 v237, v237, v4 op_sel_hi:[1,0]
    dd 0xcc2a40ec, 0x0a0209ec    ; 02350: v_pk_mul_bf16 v236, v236, v4 op_sel_hi:[1,0]
    dd 0xcc2a40eb, 0x0a0209eb    ; 02358: v_pk_mul_bf16 v235, v235, v4 op_sel_hi:[1,0]
    dd 0xcc2a40ea, 0x0a0209ea    ; 02360: v_pk_mul_bf16 v234, v234, v4 op_sel_hi:[1,0]
    dd 0xcc2a40f5, 0x0a02090b    ; 02368: v_pk_mul_bf16 v245, v11, v4 op_sel_hi:[1,0]
    dd 0xcc2a40f4, 0x0a02090a    ; 02370: v_pk_mul_bf16 v244, v10, v4 op_sel_hi:[1,0]
    dd 0xcc2a40f3, 0x0a020909    ; 02378: v_pk_mul_bf16 v243, v9, v4 op_sel_hi:[1,0]
    dd 0xcc2a40f2, 0x0a020908    ; 02380: v_pk_mul_bf16 v242, v8, v4 op_sel_hi:[1,0]
    dd 0xbf860001    ; 02388: s_set_vgpr_msb 1
    dd 0xcc2a40f9, 0x0a020b05    ; 0238c: v_pk_mul_bf16 v249, v5 /*v261*/, v5 op_sel_hi:[1,0]
    dd 0xcc2a40f8, 0x0a020b04    ; 02394: v_pk_mul_bf16 v248, v4 /*v260*/, v5 op_sel_hi:[1,0]
    dd 0xcc2a40f7, 0x0a020b03    ; 0239c: v_pk_mul_bf16 v247, v3 /*v259*/, v5 op_sel_hi:[1,0]
    dd 0xcc2a40f6, 0x0a020b02    ; 023a4: v_pk_mul_bf16 v246, v2 /*v258*/, v5 op_sel_hi:[1,0]
    dd 0xbf860140    ; 023ac: s_set_vgpr_msb 0x140
    dd 0xcc2a4005, 0x0a020b0f    ; 023b0: v_pk_mul_bf16 v5 /*v261*/, v15, v5 op_sel_hi:[1,0]
    dd 0xcc2a4004, 0x0a020b0e    ; 023b8: v_pk_mul_bf16 v4 /*v260*/, v14, v5 op_sel_hi:[1,0]
    dd 0xcc2a4003, 0x0a020b0d    ; 023c0: v_pk_mul_bf16 v3 /*v259*/, v13, v5 op_sel_hi:[1,0]
    dd 0xcc2a4002, 0x0a020b0c    ; 023c8: v_pk_mul_bf16 v2 /*v258*/, v12, v5 op_sel_hi:[1,0]
    dd 0xbf864001    ; 023d0: s_set_vgpr_msb 0x4001
    dd 0xcc2a40e9, 0x0a020713    ; 023d4: v_pk_mul_bf16 v233, v19 /*v275*/, v3 op_sel_hi:[1,0]
    dd 0xcc2a40e8, 0x0a020712    ; 023dc: v_pk_mul_bf16 v232, v18 /*v274*/, v3 op_sel_hi:[1,0]
    dd 0xcc2a40e7, 0x0a020711    ; 023e4: v_pk_mul_bf16 v231, v17 /*v273*/, v3 op_sel_hi:[1,0]
    dd 0xcc2a40e6, 0x0a020710    ; 023ec: v_pk_mul_bf16 v230, v16 /*v272*/, v3 op_sel_hi:[1,0]
    dd 0xcc2a40f1, 0x0a020717    ; 023f4: v_pk_mul_bf16 v241, v23 /*v279*/, v3 op_sel_hi:[1,0]
    dd 0xcc2a40f0, 0x0a020716    ; 023fc: v_pk_mul_bf16 v240, v22 /*v278*/, v3 op_sel_hi:[1,0]
    dd 0xcc2a40ef, 0x0a020715    ; 02404: v_pk_mul_bf16 v239, v21 /*v277*/, v3 op_sel_hi:[1,0]
    dd 0xcc2a40ee, 0x0a020714    ; 0240c: v_pk_mul_bf16 v238, v20 /*v276*/, v3 op_sel_hi:[1,0]
    dd 0xbe8400a0    ; 02414: s_mov_b32 s4, 32
    dd 0xbe8300b0    ; 02418: s_mov_b32 s3, 48
    dd 0xb00500a0    ; 0241c: s_movk_i32 s5, 0xa0
    dd 0xb00600b0    ; 02420: s_movk_i32 s6, 0xb0
    dd 0xb0074420    ; 02424: s_movk_i32 s7, 0x4420
    dd 0xb0084430    ; 02428: s_movk_i32 s8, 0x4430
    dd 0xb00944a0    ; 0242c: s_movk_i32 s9, 0x44a0
    dd 0xb00a44b0    ; 02430: s_movk_i32 s10, 0x44b0
    dd 0xbe8b00ff, 0x00008820    ; 02434: s_mov_b32 s11, 0x8820
    dd 0xbe9000ff, 0x00008830    ; 0243c: s_mov_b32 s16, 0x8830
    dd 0xbea400ff, 0x000088a0    ; 02444: s_mov_b32 s36, 0x88a0
    dd 0xbe9100ff, 0x000088b0    ; 0244c: s_mov_b32 s17, 0x88b0
    dd 0xbea500ff, 0x0000cc20    ; 02454: s_mov_b32 s37, 0xcc20
    dd 0xbea600ff, 0x0000cc30    ; 0245c: s_mov_b32 s38, 0xcc30
    dd 0xbea700ff, 0x0000cca0    ; 02464: s_mov_b32 s39, 0xcca0
    dd 0xbea800ff, 0x0000ccb0    ; 0246c: s_mov_b32 s40, 0xccb0
    dd 0xbf860100    ; 02474: s_set_vgpr_msb 0x100
    dd 0xbfa00019    ; 02478: s_branch 25
    dd 0xb0030050    ; 0247c: s_movk_i32 s3, 0x50
    dd 0xb00500c0    ; 02480: s_movk_i32 s5, 0xc0
    dd 0xb00600d0    ; 02484: s_movk_i32 s6, 0xd0
    dd 0xb0074440    ; 02488: s_movk_i32 s7, 0x4440
    dd 0xb0084450    ; 0248c: s_movk_i32 s8, 0x4450
    dd 0xb00944c0    ; 02490: s_movk_i32 s9, 0x44c0
    dd 0xb00a44d0    ; 02494: s_movk_i32 s10, 0x44d0
    dd 0xbe8b00ff, 0x00008840    ; 02498: s_mov_b32 s11, 0x8840
    dd 0xbe9000ff, 0x00008850    ; 024a0: s_mov_b32 s16, 0x8850
    dd 0xbea400ff, 0x000088c0    ; 024a8: s_mov_b32 s36, 0x88c0
    dd 0xbe9100ff, 0x000088d0    ; 024b0: s_mov_b32 s17, 0x88d0
    dd 0xbea500ff, 0x0000cc40    ; 024b8: s_mov_b32 s37, 0xcc40
    dd 0xbea600ff, 0x0000cc50    ; 024c0: s_mov_b32 s38, 0xcc50
    dd 0xbea700ff, 0x0000ccc0    ; 024c8: s_mov_b32 s39, 0xccc0
    dd 0xbea800ff, 0x0000ccd0    ; 024d0: s_mov_b32 s40, 0xccd0
    dd 0xbfc60005    ; 024d8: s_wait_dscnt 0x5
    dd 0x7e040361    ; 024dc: v_mov_b32_e32 v2, v97
    dd 0xbf870001    ; 024e0: s_delay_alu instid0(VALU_DEP_1)
    dd 0xcf410004, 0x00020003, 0x04000203    ; 024e4: v_dual_add_nc_u32 v3, s4, v2 :: v_dual_add_nc_u32 v4, s3, v2
    dd 0xbfc60004    ; 024f0: s_wait_dscnt 0x4
    dd 0xcf410005, 0x00020006, 0x06000205    ; 024f4: v_dual_add_nc_u32 v5, s5, v2 :: v_dual_add_nc_u32 v6, s6, v2
    dd 0xcf410007, 0x00020008, 0x08000207    ; 02500: v_dual_add_nc_u32 v7, s7, v2 :: v_dual_add_nc_u32 v8, s8, v2
    dd 0xbf880f9f    ; 0250c: s_wait_alu depctr_va_vdst(0)
    dd 0xdb7c0000, 0x00002a02    ; 02510: ds_store_b128 v2, v[42:45]
    dd 0xdb7c0010, 0x00002e02    ; 02518: ds_store_b128 v2, v[46:49] offset:16
    dd 0xdb7c0080, 0x00003a02    ; 02520: ds_store_b128 v2, v[58:61] offset:128
    dd 0xdb7c0090, 0x00003e02    ; 02528: ds_store_b128 v2, v[62:65] offset:144
    dd 0xdb7c4400, 0x00008a02    ; 02530: ds_store_b128 v2, v[138:141] offset:17408
    dd 0xdb7c4410, 0x00009202    ; 02538: ds_store_b128 v2, v[146:149] offset:17424
    dd 0xdb7c4480, 0x00009602    ; 02540: ds_store_b128 v2, v[150:153] offset:17536
    dd 0xdb7c4490, 0x00009e02    ; 02548: ds_store_b128 v2, v[158:161] offset:17552
    dd 0xdb7c8800, 0x0000c602    ; 02550: ds_store_b128 v2, v[198:201] offset:34816
    dd 0xdb7c8810, 0x0000ce02    ; 02558: ds_store_b128 v2, v[206:209] offset:34832
    dd 0xbf860004    ; 02560: s_set_vgpr_msb 4
    dd 0xdb7ccc90, 0x00000202    ; 02564: ds_store_b128 v2, v[2:5] /*v[258:261]*/ offset:52368
    dd 0xbf860400    ; 0256c: s_set_vgpr_msb 0x400
    dd 0xdb7ccc80, 0x0000f602    ; 02570: ds_store_b128 v2, v[246:249] offset:52352
    dd 0xdb7c8880, 0x0000d602    ; 02578: ds_store_b128 v2, v[214:217] offset:34944
    dd 0xdb7c8890, 0x0000de02    ; 02580: ds_store_b128 v2, v[222:225] offset:34960
    dd 0xdb7ccc10, 0x0000f202    ; 02588: ds_store_b128 v2, v[242:245] offset:52240
    dd 0xdb7ccc00, 0x0000ea02    ; 02590: ds_store_b128 v2, v[234:237] offset:52224
    dd 0xdb7c0000, 0x00002203    ; 02598: ds_store_b128 v3, v[34:37]
    dd 0xdb7c0000, 0x00003205    ; 025a0: ds_store_b128 v5, v[50:53]
    dd 0xdb7c0000, 0x00002604    ; 025a8: ds_store_b128 v4, v[38:41]
    dd 0xdb7c0000, 0x00004a07    ; 025b0: ds_store_b128 v7, v[74:77]
    dd 0xdb7c0000, 0x00003606    ; 025b8: ds_store_b128 v6, v[54:57]
    dd 0xdb7c0000, 0x00008208    ; 025c0: ds_store_b128 v8, v[130:133]
    dd 0xbf88ff8f    ; 025c8: s_wait_alu depctr_vm_vsrc(3)
    dd 0xcf410009, 0x0002000a, 0x04000203    ; 025cc: v_dual_add_nc_u32 v3, s9, v2 :: v_dual_add_nc_u32 v4, s10, v2
    dd 0xbf860040    ; 025d8: s_set_vgpr_msb 64
    dd 0x3116b084    ; 025dc: v_lshlrev_b32_e32 v139 /*v395*/, 4, v88
    dd 0xbf88ff87    ; 025e0: s_wait_alu depctr_vm_vsrc(1)
    dd 0xbf864000    ; 025e4: s_set_vgpr_msb 0x4000
    dd 0xcf41000b, 0x00020010, 0x06000205    ; 025e8: v_dual_add_nc_u32 v5, s11, v2 :: v_dual_add_nc_u32 v6, s16, v2
    dd 0x4a0e0424    ; 025f4: v_add_nc_u32_e32 v7, s36, v2
    dd 0xbf860045    ; 025f8: s_set_vgpr_msb 0x45
    dd 0xcf10810d, 0x000e0080, 0x83000087    ; 025fc: v_dual_add_f32 v135 /*v391*/, v13 /*v269*/, v14 /*v270*/ :: v_dual_mov_b32 v131 /*v387*/, 0
    dd 0x31040c84    ; 02608: v_lshlrev_b32_e32 v130 /*v386*/, 4, v6 /*v262*/
    dd 0xbf885f9f    ; 0260c: s_wait_alu depctr_va_vdst(5)
    dd 0xbf864500    ; 02610: s_set_vgpr_msb 0x4500
    dd 0xdb7c0000, 0x00008603    ; 02614: ds_store_b128 v3, v[134:137]
    dd 0xdb7c0000, 0x00008e04    ; 0261c: ds_store_b128 v4, v[142:145]
    dd 0xbf883f9f    ; 02624: s_wait_alu depctr_va_vdst(3)
    dd 0xdb7c0000, 0x00009a05    ; 02628: ds_store_b128 v5, v[154:157]
    dd 0xdb7c0000, 0x0000c206    ; 02630: ds_store_b128 v6, v[194:197]
    dd 0xbf882f9f    ; 02638: s_wait_alu depctr_va_vdst(2)
    dd 0xdb7c0000, 0x0000ca07    ; 0263c: ds_store_b128 v7, v[202:205]
    dd 0xbf88ff8f    ; 02644: s_wait_alu depctr_vm_vsrc(3)
    dd 0xcf410011, 0x00020025, 0x04000203    ; 02648: v_dual_add_nc_u32 v3, s17, v2 :: v_dual_add_nc_u32 v4, s37, v2
    dd 0xbf88ff8b    ; 02654: s_wait_alu depctr_vm_vsrc(2)
    dd 0x4a0a0426    ; 02658: v_add_nc_u32_e32 v5, s38, v2
    dd 0xbf860050    ; 0265c: s_set_vgpr_msb 0x50
    dd 0xd656008c, 0x062d1221    ; 02660: v_lshl_or_b32 v140 /*v396*/, s33, 9, v139 /*v395*/
    dd 0xbf88ff87    ; 02668: s_wait_alu depctr_vm_vsrc(1)
    dd 0xbf865000    ; 0266c: s_set_vgpr_msb 0x5000
    dd 0xcf410027, 0x00020028, 0x02000206    ; 02670: v_dual_add_nc_u32 v6, s39, v2 :: v_dual_add_nc_u32 v2, s40, v2
    dd 0x84628221    ; 0267c: s_lshl_b32 s98, s33, 2
    dd 0xbee30080    ; 02680: s_mov_b32 s99, 0
    dd 0xbf883f9f    ; 02684: s_wait_alu depctr_va_vdst(3)
    dd 0xdb7c0000, 0x0000d203    ; 02688: ds_store_b128 v3, v[210:213]
    dd 0xdb7c0000, 0x0000da04    ; 02690: ds_store_b128 v4, v[218:221]
    dd 0xbf882f9f    ; 02698: s_wait_alu depctr_va_vdst(2)
    dd 0xdb7c0000, 0x0000e205    ; 0269c: ds_store_b128 v5, v[226:229]
    dd 0xbf880f9f    ; 026a4: s_wait_alu depctr_va_vdst(0)
    dd 0xdb7c0000, 0x0000e606    ; 026a8: ds_store_b128 v6, v[230:233]
    dd 0xdb7c0000, 0x0000ee02    ; 026b0: ds_store_b128 v2, v[238:241]
    dd 0xbf88ff93    ; 026b8: s_wait_alu depctr_vm_vsrc(4)
    dd 0xbf860004    ; 026bc: s_set_vgpr_msb 4
    dd 0xd76d0003, 0x0202115d    ; 026c0: v_cvt_pk_bf16_f32 v3, v93, v8 /*v264*/
    dd 0xbf88ff83    ; 026c8: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf860400    ; 026cc: s_set_vgpr_msb 0x400
    dd 0xd76d0002, 0x0202b95a    ; 026d0: v_cvt_pk_bf16_f32 v2, v90, v92
    dd 0xbf860005    ; 026d8: s_set_vgpr_msb 5
    dd 0x50b90462    ; 026dc: v_add_nc_u64_e32 v[92:93], s[98:99], v[130:131] /*v[386:387]*/
    dd 0x7c920c87    ; 026e0: v_cmp_lt_u32_e32 vcc_lo, 7, v6 /*v262*/
    dd 0xd76d0005, 0x0202190b    ; 026e4: v_cvt_pk_bf16_f32 v5, v11 /*v267*/, v12 /*v268*/
    dd 0xd76d0004, 0x02021509    ; 026ec: v_cvt_pk_bf16_f32 v4, v9 /*v265*/, v10 /*v266*/
    dd 0xbe8300ff, 0x00022000    ; 026f4: s_mov_b32 s3, 0x22000
    dd 0xbf870009    ; 026fc: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf412003, 0x008c0003, 0x58548b06    ; 02700: v_dual_add_nc_u32 v6, s3, v140 /*v396*/ :: v_dual_bitop2_b32 v88, s3, v139 /*v395*/ bitop3:0x54
    dd 0xbf860540    ; 0270c: s_set_vgpr_msb 0x540
    dd 0x37100087    ; 02710: v_and_b32_e32 v136 /*v392*/, 7, v0
    dd 0xd501008a, 0x0009fe80, 0x00000440    ; 02714: v_cndmask_b32_e64 v138 /*v394*/, 0, 0x440, s2
    dd 0xbf864004    ; 02720: s_set_vgpr_msb 0x4004
    dd 0x4ab504ff, 0x00022800    ; 02724: v_add_nc_u32_e32 v90, 0x22800, v130 /*v386*/
    dd 0x9602ff21, 0x00004400    ; 0272c: s_mul_i32 s2, s33, 0x4400
    dd 0xbf860440    ; 02734: s_set_vgpr_msb 0x440
    dd 0xd5010089, 0x01a98080    ; 02738: v_cndmask_b32_e64 v137 /*v393*/, 0, 64, vcc_lo
    dd 0xbf884f9f    ; 02740: s_wait_alu depctr_va_vdst(4)
    dd 0xdb7c0000, 0x00000206    ; 02744: ds_store_b128 v6, v[2:5]
    dd 0xbf88ff83    ; 0274c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf864000    ; 02750: s_set_vgpr_msb 0x4000
    dd 0x4a04b8ff, 0x00022800    ; 02754: v_add_nc_u32_e32 v2, 0x22800, v92
    dd 0x815aff02, 0x00011000    ; 0275c: s_add_co_i32 s90, s2, 0x11000
    dd 0xbf078161    ; 02764: s_cmp_lg_u32 s97, 1
    dd 0xbf880f9f    ; 02768: s_wait_alu depctr_va_vdst(0)
    dd 0xd8340000, 0x00006002    ; 0276c: ds_store_b32 v2, v96
    dd 0xbfc60000    ; 02774: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 02778: s_barrier_signal -1
    dd 0xbfa108ba    ; 0277c: s_cbranch_scc0 2234
    dd 0x8402866b    ; 02780: s_lshl_b32 s2, vcc_hi, 6
    dd 0xbf88ff83    ; 02784: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf860015    ; 02788: s_set_vgpr_msb 21
    dd 0x36040e88    ; 0278c: v_and_b32_e32 v2, 8, v7 /*v263*/
    dd 0xd60b0003, 0x0629ff88, 0x00000088    ; 02790: v_mad_u32_u24 v3, v136 /*v392*/, 0x88, v138 /*v394*/
    dd 0x8102025d    ; 0279c: s_add_co_i32 s2, s93, s2
    dd 0xbf861540    ; 027a0: s_set_vgpr_msb 0x1540
    dd 0xd7610000, 0x02013a5e    ; 027a4: v_writelane_b32 v0 /*v256*/, s94, 29
    dd 0x81825c02    ; 027ac: s_sub_co_i32 s2, s2, s92
    dd 0xbea40063    ; 027b0: s_mov_b32 s36, s99
    dd 0xbf864004    ; 027b4: s_set_vgpr_msb 0x4004
    dd 0xd647005d, 0x02071303    ; 027b8: v_add_lshl_u32 v93, v3, v137 /*v393*/, 1
    dd 0xbf860400    ; 027c0: s_set_vgpr_msb 0x400
    dd 0xcf514002, 0x00020068, 0x02000203    ; 027c4: v_dual_sub_nc_u32 v3, s2, v2 :: v_dual_sub_nc_u32 v2, s104, v2
    dd 0xbf860040    ; 027d0: s_set_vgpr_msb 64
    dd 0xd7610000, 0x02013c5f    ; 027d4: v_writelane_b32 v0 /*v256*/, s95, 30
    dd 0xbea50063    ; 027dc: s_mov_b32 s37, s99
    dd 0xbea60063    ; 027e0: s_mov_b32 s38, s99
    dd 0xbf864000    ; 027e4: s_set_vgpr_msb 0x4000
    dd 0x4e06063c    ; 027e8: v_subrev_nc_u32_e32 v3, s60, v3
    dd 0x4e04043c    ; 027ec: v_subrev_nc_u32_e32 v2, s60, v2
    dd 0xbea70063    ; 027f0: s_mov_b32 s39, s99
    dd 0xbea80063    ; 027f4: s_mov_b32 s40, s99
    dd 0xbea90063    ; 027f8: s_mov_b32 s41, s99
    dd 0xbeaa0063    ; 027fc: s_mov_b32 s42, s99
    dd 0xbeab0063    ; 02800: s_mov_b32 s43, s99
    dd 0xbeac0063    ; 02804: s_mov_b32 s44, s99
    dd 0xbead0063    ; 02808: s_mov_b32 s45, s99
    dd 0xbeae0063    ; 0280c: s_mov_b32 s46, s99
    dd 0xbeaf0063    ; 02810: s_mov_b32 s47, s99
    dd 0xbeb00063    ; 02814: s_mov_b32 s48, s99
    dd 0xbeb10063    ; 02818: s_mov_b32 s49, s99
    dd 0xbeb20063    ; 0281c: s_mov_b32 s50, s99
    dd 0xbeb30063    ; 02820: s_mov_b32 s51, s99
    dd 0xbeb40063    ; 02824: s_mov_b32 s52, s99
    dd 0xbeb50063    ; 02828: s_mov_b32 s53, s99
    dd 0xbeb60063    ; 0282c: s_mov_b32 s54, s99
    dd 0xbeb70063    ; 02830: s_mov_b32 s55, s99
    dd 0xbeb80063    ; 02834: s_mov_b32 s56, s99
    dd 0xbeb90063    ; 02838: s_mov_b32 s57, s99
    dd 0xbeba0063    ; 0283c: s_mov_b32 s58, s99
    dd 0xbebb0063    ; 02840: s_mov_b32 s59, s99
    dd 0xbebc0063    ; 02844: s_mov_b32 s60, s99
    dd 0xbebd0063    ; 02848: s_mov_b32 s61, s99
    dd 0xbebe0063    ; 0284c: s_mov_b32 s62, s99
    dd 0xbebf0063    ; 02850: s_mov_b32 s63, s99
    dd 0xbec00063    ; 02854: s_mov_b32 s64, s99
    dd 0xbec10063    ; 02858: s_mov_b32 s65, s99
    dd 0xbec20063    ; 0285c: s_mov_b32 s66, s99
    dd 0xbec30063    ; 02860: s_mov_b32 s67, s99
    dd 0x7e443a24    ; 02864: v_mov_b64_e32 v[34:35], s[36:37]
    dd 0x7e483a26    ; 02868: v_mov_b64_e32 v[36:37], s[38:39]
    dd 0x7e4c3a28    ; 0286c: v_mov_b64_e32 v[38:39], s[40:41]
    dd 0x7e503a2a    ; 02870: v_mov_b64_e32 v[40:41], s[42:43]
    dd 0x7e543a2c    ; 02874: v_mov_b64_e32 v[42:43], s[44:45]
    dd 0x7e583a2e    ; 02878: v_mov_b64_e32 v[44:45], s[46:47]
    dd 0x7e5c3a30    ; 0287c: v_mov_b64_e32 v[46:47], s[48:49]
    dd 0x7e603a32    ; 02880: v_mov_b64_e32 v[48:49], s[50:51]
    dd 0x7e643a34    ; 02884: v_mov_b64_e32 v[50:51], s[52:53]
    dd 0x7e683a36    ; 02888: v_mov_b64_e32 v[52:53], s[54:55]
    dd 0x7e6c3a38    ; 0288c: v_mov_b64_e32 v[54:55], s[56:57]
    dd 0x7e703a3a    ; 02890: v_mov_b64_e32 v[56:57], s[58:59]
    dd 0x7e743a3c    ; 02894: v_mov_b64_e32 v[58:59], s[60:61]
    dd 0x7e783a3e    ; 02898: v_mov_b64_e32 v[60:61], s[62:63]
    dd 0x7e7c3a40    ; 0289c: v_mov_b64_e32 v[62:63], s[64:65]
    dd 0x7e803a42    ; 028a0: v_mov_b64_e32 v[64:65], s[66:67]
    dd 0xbf860040    ; 028a4: s_set_vgpr_msb 64
    dd 0xd7610000, 0x02013e61    ; 028a8: v_writelane_b32 v0 /*v256*/, s97, 31
    dd 0xbe8200ff, 0xffffffbf    ; 028b0: s_mov_b32 s2, 0xffffffbf
    dd 0xbf870009    ; 028b8: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf410002, 0x00030002, 0x8f00028e    ; 028bc: v_dual_add_nc_u32 v142 /*v398*/, s2, v3 :: v_dual_add_nc_u32 v143 /*v399*/, s2, v2
    dd 0xbf864000    ; 028c8: s_set_vgpr_msb 0x4000
    dd 0x7e043b22    ; 028cc: v_mov_b64_e32 v[2:3], v[34:35]
    dd 0x7e083b24    ; 028d0: v_mov_b64_e32 v[4:5], v[36:37]
    dd 0x7e0c3b26    ; 028d4: v_mov_b64_e32 v[6:7], v[38:39]
    dd 0x7e103b28    ; 028d8: v_mov_b64_e32 v[8:9], v[40:41]
    dd 0x7e143b2a    ; 028dc: v_mov_b64_e32 v[10:11], v[42:43]
    dd 0x7e183b2c    ; 028e0: v_mov_b64_e32 v[12:13], v[44:45]
    dd 0x7e1c3b2e    ; 028e4: v_mov_b64_e32 v[14:15], v[46:47]
    dd 0x7e203b30    ; 028e8: v_mov_b64_e32 v[16:17], v[48:49]
    dd 0x7e243b32    ; 028ec: v_mov_b64_e32 v[18:19], v[50:51]
    dd 0x7e283b34    ; 028f0: v_mov_b64_e32 v[20:21], v[52:53]
    dd 0x7e2c3b36    ; 028f4: v_mov_b64_e32 v[22:23], v[54:55]
    dd 0x7e303b38    ; 028f8: v_mov_b64_e32 v[24:25], v[56:57]
    dd 0x7e343b3a    ; 028fc: v_mov_b64_e32 v[26:27], v[58:59]
    dd 0x7e383b3c    ; 02900: v_mov_b64_e32 v[28:29], v[60:61]
    dd 0x7e3c3b3e    ; 02904: v_mov_b64_e32 v[30:31], v[62:63]
    dd 0x7e403b40    ; 02908: v_mov_b64_e32 v[32:33], v[64:65]
    dd 0xbf860045    ; 0290c: s_set_vgpr_msb 0x45
    dd 0xca2200ff, 0x868c0c85, 0xff7fffff    ; 02910: v_dual_mov_b32 v134 /*v390*/, 0xff7fffff :: v_dual_lshlrev_b32 v141 /*v397*/, 5, v6 /*v262*/
    dd 0xd7600033, 0x02012500    ; 0291c: v_readlane_b32 s51, v0 /*v256*/, 18
    dd 0xbf864540    ; 02924: s_set_vgpr_msb 0x4540
    dd 0x7f200360    ; 02928: v_mov_b32_e32 v144 /*v400*/, v96
    dd 0xbf864041    ; 0292c: s_set_vgpr_msb 0x4041
    dd 0x7f0a0387    ; 02930: v_mov_b32_e32 v133 /*v389*/, v135 /*v391*/
    dd 0xd7600031, 0x02013700    ; 02934: v_readlane_b32 s49, v0 /*v256*/, 27
    dd 0xd7600032, 0x02013900    ; 0293c: v_readlane_b32 s50, v0 /*v256*/, 28
    dd 0xbe9000ff, 0xc0000001    ; 02944: s_mov_b32 s16, 0xc0000001
    dd 0xbee00088    ; 0294c: s_mov_b32 s96, 8
    dd 0xbedb0063    ; 02950: s_mov_b32 s91, s99
    dd 0xb7800300    ; 02954: s_addk_co_i32 s0, 0x300
    dd 0x81a16180    ; 02958: s_sub_co_i32 s33, 0, s97
    dd 0xbee40083    ; 0295c: s_mov_b32 s100, 3
    dd 0xbee700c2    ; 02960: s_mov_b32 s103, -2
    dd 0xb02c0100    ; 02964: s_movk_i32 s44, 0x100
    dd 0xbedc00ff, 0x07500000    ; 02968: s_mov_b32 s92, 0x7500000
    dd 0xbead00a0    ; 02970: s_mov_b32 s45, 32
    dd 0xbed40010    ; 02974: s_mov_b32 s84, s16
    dd 0xbf864100    ; 02978: s_set_vgpr_msb 0x4100
    dd 0xbfa002dd    ; 0297c: s_branch 733
    dd 0xcf555159, 0x00420159, 0xa70043a6    ; 02980: v_dual_lshrrev_b32 v166, v89, v66 :: v_dual_lshrrev_b32 v167, v89, v67
    dd 0xcf555159, 0x00440159, 0xab0045a8    ; 0298c: v_dual_lshrrev_b32 v168, v89, v68 :: v_dual_lshrrev_b32 v171, v89, v69
    dd 0xcf555159, 0x00480159, 0xe70049e6    ; 02998: v_dual_lshrrev_b32 v230, v89, v72 :: v_dual_lshrrev_b32 v231, v89, v73
    dd 0xbf860040    ; 029a4: s_set_vgpr_msb 64
    dd 0xd6a0005c, 0x0201ffe0, 0x7f7f7f7f    ; 029a8: v_cvt_scale_pk8_bf16_fp4 v[92:95] /*v[348:351]*/, v224, 0x7f7f7f7f
    dd 0xd6a00092, 0x0201ffe1, 0x7f7f7f7f    ; 029b4: v_cvt_scale_pk8_bf16_fp4 v[146:149] /*v[402:405]*/, v225, 0x7f7f7f7f
    dd 0xbf864000    ; 029c0: s_set_vgpr_msb 0x4000
    dd 0x7fc0d9a6    ; 029c4: v_cvt_f32_fp8_e32 v224, v166
    dd 0x7fc2d9a7    ; 029c8: v_cvt_f32_fp8_e32 v225, v167
    dd 0xd5ec10a7, 0x020101a7    ; 029cc: v_cvt_f32_fp8_e64 v167, v167 byte_sel:1
    dd 0xd6a0004e, 0x0201ffc2, 0x7f7f7f7f    ; 029d4: v_cvt_scale_pk8_bf16_fp4 v[78:81], v194, 0x7f7f7f7f
    dd 0xd6a000a2, 0x0201ffc3, 0x7f7f7f7f    ; 029e0: v_cvt_scale_pk8_bf16_fp4 v[162:165], v195, 0x7f7f7f7f
    dd 0xcf555159, 0x00460159, 0xc30047c2    ; 029ec: v_dual_lshrrev_b32 v194, v89, v70 :: v_dual_lshrrev_b32 v195, v89, v71
    dd 0x7fd0d9a8    ; 029f8: v_cvt_f32_fp8_e32 v232, v168
    dd 0xd5ec10a8, 0x020101a8    ; 029fc: v_cvt_f32_fp8_e64 v168, v168 byte_sel:1
    dd 0x7fd2d9ab    ; 02a04: v_cvt_f32_fp8_e32 v233, v171
    dd 0x7fe8d9e6    ; 02a08: v_cvt_f32_fp8_e32 v244, v230
    dd 0xd5ec10e6, 0x020101e6    ; 02a0c: v_cvt_f32_fp8_e64 v230, v230 byte_sel:1
    dd 0xd76d00e0, 0x020001e0    ; 02a14: v_cvt_pk_bf16_f32 v224, v224, s0
    dd 0xd76d00a7, 0x020001a7    ; 02a1c: v_cvt_pk_bf16_f32 v167, v167, s0
    dd 0xd6a000ac, 0x0201ffc4, 0x7f7f7f7f    ; 02a24: v_cvt_scale_pk8_bf16_fp4 v[172:175], v196, 0x7f7f7f7f
    dd 0xd6a000b0, 0x0201ffc5, 0x7f7f7f7f    ; 02a30: v_cvt_scale_pk8_bf16_fp4 v[176:179], v197, 0x7f7f7f7f
    dd 0xd6a000b4, 0x0201ffc6, 0x7f7f7f7f    ; 02a3c: v_cvt_scale_pk8_bf16_fp4 v[180:183], v198, 0x7f7f7f7f
    dd 0xd6a000b8, 0x0201ffc7, 0x7f7f7f7f    ; 02a48: v_cvt_scale_pk8_bf16_fp4 v[184:187], v199, 0x7f7f7f7f
    dd 0xd6a000bc, 0x0201ffc8, 0x7f7f7f7f    ; 02a54: v_cvt_scale_pk8_bf16_fp4 v[188:191], v200, 0x7f7f7f7f
    dd 0xd6a000c4, 0x0201ffc9, 0x7f7f7f7f    ; 02a60: v_cvt_scale_pk8_bf16_fp4 v[196:199], v201, 0x7f7f7f7f
    dd 0xd5ec10ab, 0x020101ab    ; 02a6c: v_cvt_f32_fp8_e64 v171, v171 byte_sel:1
    dd 0x7fe4d9c2    ; 02a74: v_cvt_f32_fp8_e32 v242, v194
    dd 0xd5ec10c2, 0x020101c2    ; 02a78: v_cvt_f32_fp8_e64 v194, v194 byte_sel:1
    dd 0x7fe6d9c3    ; 02a80: v_cvt_f32_fp8_e32 v243, v195
    dd 0x7fead9e7    ; 02a84: v_cvt_f32_fp8_e32 v245, v231
    dd 0xd5ec10e7, 0x020101e7    ; 02a88: v_cvt_f32_fp8_e64 v231, v231 byte_sel:1
    dd 0xd76d00e1, 0x020001e1    ; 02a90: v_cvt_pk_bf16_f32 v225, v225, s0
    dd 0xbf860040    ; 02a98: s_set_vgpr_msb 64
    dd 0xd76d000a, 0x020001e8    ; 02a9c: v_cvt_pk_bf16_f32 v10 /*v266*/, v232, s0
    dd 0xbf864000    ; 02aa4: s_set_vgpr_msb 0x4000
    dd 0xd76d00a8, 0x020001a8    ; 02aa8: v_cvt_pk_bf16_f32 v168, v168, s0
    dd 0xbf860040    ; 02ab0: s_set_vgpr_msb 64
    dd 0xd76d001a, 0x020001e9    ; 02ab4: v_cvt_pk_bf16_f32 v26 /*v282*/, v233, s0
    dd 0xd76d0061, 0x020001e6    ; 02abc: v_cvt_pk_bf16_f32 v97 /*v353*/, v230, s0
    dd 0xbf864000    ; 02ac4: s_set_vgpr_msb 0x4000
    dd 0xcc2a40e6, 0x0a03c1a2    ; 02ac8: v_pk_mul_bf16 v230, v162, v224 op_sel_hi:[1,0]
    dd 0xd59c00a2, 0x020101a7    ; 02ad0: v_mov_b16_e64 v162.l, v167.l
    dd 0xd6a000e2, 0x0201ffca, 0x7f7f7f7f    ; 02ad8: v_cvt_scale_pk8_bf16_fp4 v[226:229], v202, 0x7f7f7f7f
    dd 0xd6a000c8, 0x0201ffcb, 0x7f7f7f7f    ; 02ae4: v_cvt_scale_pk8_bf16_fp4 v[200:203], v203, 0x7f7f7f7f
    dd 0xd6a000ea, 0x0201ffcc, 0x7f7f7f7f    ; 02af0: v_cvt_scale_pk8_bf16_fp4 v[234:237], v204, 0x7f7f7f7f
    dd 0xd6a000ee, 0x0201ffcd, 0x7f7f7f7f    ; 02afc: v_cvt_scale_pk8_bf16_fp4 v[238:241], v205, 0x7f7f7f7f
    dd 0xbf860040    ; 02b08: s_set_vgpr_msb 64
    dd 0xd6a00002, 0x0201ffce, 0x7f7f7f7f    ; 02b0c: v_cvt_scale_pk8_bf16_fp4 v[2:5] /*v[258:261]*/, v206, 0x7f7f7f7f
    dd 0xbf864000    ; 02b18: s_set_vgpr_msb 0x4000
    dd 0xd6a000cc, 0x0201ffcf, 0x7f7f7f7f    ; 02b1c: v_cvt_scale_pk8_bf16_fp4 v[204:207], v207, 0x7f7f7f7f
    dd 0xd5ec10c3, 0x020101c3    ; 02b28: v_cvt_f32_fp8_e64 v195, v195 byte_sel:1
    dd 0xd76d00ab, 0x020001ab    ; 02b30: v_cvt_pk_bf16_f32 v171, v171, s0
    dd 0xbf860040    ; 02b38: s_set_vgpr_msb 64
    dd 0xd76d001b, 0x020001f2    ; 02b3c: v_cvt_pk_bf16_f32 v27 /*v283*/, v242, s0
    dd 0xd76d003a, 0x020001c2    ; 02b44: v_cvt_pk_bf16_f32 v58 /*v314*/, v194, s0
    dd 0xd76d003b, 0x020001f3    ; 02b4c: v_cvt_pk_bf16_f32 v59 /*v315*/, v243, s0
    dd 0xd76d0060, 0x020001f4    ; 02b54: v_cvt_pk_bf16_f32 v96 /*v352*/, v244, s0
    dd 0xd76d0091, 0x020001f5    ; 02b5c: v_cvt_pk_bf16_f32 v145 /*v401*/, v245, s0
    dd 0xd76d0096, 0x020001e7    ; 02b64: v_cvt_pk_bf16_f32 v150 /*v406*/, v231, s0
    dd 0xbf864000    ; 02b6c: s_set_vgpr_msb 0x4000
    dd 0xcc2a40e8, 0x0a03c1a4    ; 02b70: v_pk_mul_bf16 v232, v164, v224 op_sel_hi:[1,0]
    dd 0xcc2a40e7, 0x0a03c1a3    ; 02b78: v_pk_mul_bf16 v231, v163, v224 op_sel_hi:[1,0]
    dd 0xcc2a40f5, 0x0a03c3b7    ; 02b80: v_pk_mul_bf16 v245, v183, v225 op_sel_hi:[1,0]
    dd 0xcc2a40f4, 0x0a03c3b6    ; 02b88: v_pk_mul_bf16 v244, v182, v225 op_sel_hi:[1,0]
    dd 0xcc2a40f3, 0x0a03c3b5    ; 02b90: v_pk_mul_bf16 v243, v181, v225 op_sel_hi:[1,0]
    dd 0xcc2a40f2, 0x0a03c3b4    ; 02b98: v_pk_mul_bf16 v242, v180, v225 op_sel_hi:[1,0]
    dd 0xcc2a40f9, 0x0a03c3bb    ; 02ba0: v_pk_mul_bf16 v249, v187, v225 op_sel_hi:[1,0]
    dd 0xcc2a40f8, 0x0a03c3ba    ; 02ba8: v_pk_mul_bf16 v248, v186, v225 op_sel_hi:[1,0]
    dd 0xcc2a40f7, 0x0a03c3b9    ; 02bb0: v_pk_mul_bf16 v247, v185, v225 op_sel_hi:[1,0]
    dd 0xcc2a40f6, 0x0a03c3b8    ; 02bb8: v_pk_mul_bf16 v246, v184, v225 op_sel_hi:[1,0]
    dd 0xbf860001    ; 02bc0: s_set_vgpr_msb 1
    dd 0xd59c00a3, 0x0201010a    ; 02bc4: v_mov_b16_e64 v163.l, v10.l /*v266.l*/
    dd 0xbf860100    ; 02bcc: s_set_vgpr_msb 0x100
    dd 0xd59c00a4, 0x020101a8    ; 02bd0: v_mov_b16_e64 v164.l, v168.l
    dd 0xcc2a40b7, 0x0a0345bf    ; 02bd8: v_pk_mul_bf16 v183, v191, v162 op_sel_hi:[1,0]
    dd 0xcc2a40b6, 0x0a0345be    ; 02be0: v_pk_mul_bf16 v182, v190, v162 op_sel_hi:[1,0]
    dd 0xcc2a40b5, 0x0a0345bd    ; 02be8: v_pk_mul_bf16 v181, v189, v162 op_sel_hi:[1,0]
    dd 0xcc2a40b4, 0x0a0345bc    ; 02bf0: v_pk_mul_bf16 v180, v188, v162 op_sel_hi:[1,0]
    dd 0xcc2a40bb, 0x0a0345c7    ; 02bf8: v_pk_mul_bf16 v187, v199, v162 op_sel_hi:[1,0]
    dd 0xcc2a40ba, 0x0a0345c6    ; 02c00: v_pk_mul_bf16 v186, v198, v162 op_sel_hi:[1,0]
    dd 0xcc2a40b9, 0x0a0345c5    ; 02c08: v_pk_mul_bf16 v185, v197, v162 op_sel_hi:[1,0]
    dd 0xcc2a40b8, 0x0a0345c4    ; 02c10: v_pk_mul_bf16 v184, v196, v162 op_sel_hi:[1,0]
    dd 0xbf860001    ; 02c18: s_set_vgpr_msb 1
    dd 0xd59c00a2, 0x0201011a    ; 02c1c: v_mov_b16_e64 v162.l, v26.l /*v282.l*/
    dd 0xbf860140    ; 02c24: s_set_vgpr_msb 0x140
    dd 0xd6a00006, 0x0201ffd0, 0x7f7f7f7f    ; 02c28: v_cvt_scale_pk8_bf16_fp4 v[6:9] /*v[262:265]*/, v208, 0x7f7f7f7f
    dd 0xd6a0000e, 0x0201ffd1, 0x7f7f7f7f    ; 02c34: v_cvt_scale_pk8_bf16_fp4 v[14:17] /*v[270:273]*/, v209, 0x7f7f7f7f
    dd 0xd6a00012, 0x0201ffd2, 0x7f7f7f7f    ; 02c40: v_cvt_scale_pk8_bf16_fp4 v[18:21] /*v[274:277]*/, v210, 0x7f7f7f7f
    dd 0xbf864000    ; 02c4c: s_set_vgpr_msb 0x4000
    dd 0xd6a000d0, 0x0201ffd3, 0x7f7f7f7f    ; 02c50: v_cvt_scale_pk8_bf16_fp4 v[208:211], v211, 0x7f7f7f7f
    dd 0xbf860040    ; 02c5c: s_set_vgpr_msb 64
    dd 0xd6a0001e, 0x0201ffd4, 0x7f7f7f7f    ; 02c60: v_cvt_scale_pk8_bf16_fp4 v[30:33] /*v[286:289]*/, v212, 0x7f7f7f7f
    dd 0xd6a00022, 0x0201ffd5, 0x7f7f7f7f    ; 02c6c: v_cvt_scale_pk8_bf16_fp4 v[34:37] /*v[290:293]*/, v213, 0x7f7f7f7f
    dd 0xbf864000    ; 02c78: s_set_vgpr_msb 0x4000
    dd 0xd76d00c3, 0x020001c3    ; 02c7c: v_cvt_pk_bf16_f32 v195, v195, s0
    dd 0xbf860040    ; 02c84: s_set_vgpr_msb 64
    dd 0xcc2a400d, 0x0a0347e5    ; 02c88: v_pk_mul_bf16 v13 /*v269*/, v229, v163 op_sel_hi:[1,0]
    dd 0xcc2a400c, 0x0a0347e4    ; 02c90: v_pk_mul_bf16 v12 /*v268*/, v228, v163 op_sel_hi:[1,0]
    dd 0xcc2a400b, 0x0a0347e3    ; 02c98: v_pk_mul_bf16 v11 /*v267*/, v227, v163 op_sel_hi:[1,0]
    dd 0xcc2a400a, 0x0a0347e2    ; 02ca0: v_pk_mul_bf16 v10 /*v266*/, v226, v163 op_sel_hi:[1,0]
    dd 0xcc2a4019, 0x0a0347cb    ; 02ca8: v_pk_mul_bf16 v25 /*v281*/, v203, v163 op_sel_hi:[1,0]
    dd 0xcc2a4018, 0x0a0347ca    ; 02cb0: v_pk_mul_bf16 v24 /*v280*/, v202, v163 op_sel_hi:[1,0]
    dd 0xcc2a4017, 0x0a0347c9    ; 02cb8: v_pk_mul_bf16 v23 /*v279*/, v201, v163 op_sel_hi:[1,0]
    dd 0xcc2a4016, 0x0a0347c8    ; 02cc0: v_pk_mul_bf16 v22 /*v278*/, v200, v163 op_sel_hi:[1,0]
    dd 0xbf864000    ; 02cc8: s_set_vgpr_msb 0x4000
    dd 0xcc2a40bf, 0x0a0349ed    ; 02ccc: v_pk_mul_bf16 v191, v237, v164 op_sel_hi:[1,0]
    dd 0xcc2a40be, 0x0a0349ec    ; 02cd4: v_pk_mul_bf16 v190, v236, v164 op_sel_hi:[1,0]
    dd 0xcc2a40bd, 0x0a0349eb    ; 02cdc: v_pk_mul_bf16 v189, v235, v164 op_sel_hi:[1,0]
    dd 0xcc2a40bc, 0x0a0349ea    ; 02ce4: v_pk_mul_bf16 v188, v234, v164 op_sel_hi:[1,0]
    dd 0xcc2a40e5, 0x0a0349f1    ; 02cec: v_pk_mul_bf16 v229, v241, v164 op_sel_hi:[1,0]
    dd 0xcc2a40e4, 0x0a0349f0    ; 02cf4: v_pk_mul_bf16 v228, v240, v164 op_sel_hi:[1,0]
    dd 0xcc2a40e3, 0x0a0349ef    ; 02cfc: v_pk_mul_bf16 v227, v239, v164 op_sel_hi:[1,0]
    dd 0xcc2a40e2, 0x0a0349ee    ; 02d04: v_pk_mul_bf16 v226, v238, v164 op_sel_hi:[1,0]
    dd 0xd59c00a3, 0x020101ab    ; 02d0c: v_mov_b16_e64 v163.l, v171.l
    dd 0xbf860001    ; 02d14: s_set_vgpr_msb 1
    dd 0xd59c00a4, 0x0201011b    ; 02d18: v_mov_b16_e64 v164.l, v27.l /*v283.l*/
    dd 0xbf860141    ; 02d20: s_set_vgpr_msb 0x141
    dd 0xcc2a401d, 0x0a034505    ; 02d24: v_pk_mul_bf16 v29 /*v285*/, v5 /*v261*/, v162 op_sel_hi:[1,0]
    dd 0xcc2a401c, 0x0a034504    ; 02d2c: v_pk_mul_bf16 v28 /*v284*/, v4 /*v260*/, v162 op_sel_hi:[1,0]
    dd 0xcc2a401b, 0x0a034503    ; 02d34: v_pk_mul_bf16 v27 /*v283*/, v3 /*v259*/, v162 op_sel_hi:[1,0]
    dd 0xcc2a401a, 0x0a034502    ; 02d3c: v_pk_mul_bf16 v26 /*v282*/, v2 /*v258*/, v162 op_sel_hi:[1,0]
    dd 0xbf864140    ; 02d44: s_set_vgpr_msb 0x4140
    dd 0xcc2a4029, 0x0a0345cf    ; 02d48: v_pk_mul_bf16 v41 /*v297*/, v207, v162 op_sel_hi:[1,0]
    dd 0xcc2a4028, 0x0a0345ce    ; 02d50: v_pk_mul_bf16 v40 /*v296*/, v206, v162 op_sel_hi:[1,0]
    dd 0xcc2a4027, 0x0a0345cd    ; 02d58: v_pk_mul_bf16 v39 /*v295*/, v205, v162 op_sel_hi:[1,0]
    dd 0xbf88ff83    ; 02d60: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcc2a4026, 0x0a0345cc    ; 02d64: v_pk_mul_bf16 v38 /*v294*/, v204, v162 op_sel_hi:[1,0]
    dd 0xbf864001    ; 02d6c: s_set_vgpr_msb 0x4001
    dd 0xd59c00a2, 0x0201013a    ; 02d70: v_mov_b16_e64 v162.l, v58.l /*v314.l*/
    dd 0xbf860140    ; 02d78: s_set_vgpr_msb 0x140
    dd 0xd6a0002a, 0x0201ffd6, 0x7f7f7f7f    ; 02d7c: v_cvt_scale_pk8_bf16_fp4 v[42:45] /*v[298:301]*/, v214, 0x7f7f7f7f
    dd 0xbf864000    ; 02d88: s_set_vgpr_msb 0x4000
    dd 0xd6a000d4, 0x0201ffd7, 0x7f7f7f7f    ; 02d8c: v_cvt_scale_pk8_bf16_fp4 v[212:215], v215, 0x7f7f7f7f
    dd 0xbf860040    ; 02d98: s_set_vgpr_msb 64
    dd 0xd6a0002e, 0x0201ffd8, 0x7f7f7f7f    ; 02d9c: v_cvt_scale_pk8_bf16_fp4 v[46:49] /*v[302:305]*/, v216, 0x7f7f7f7f
    dd 0xd6a00042, 0x0201ffd9, 0x7f7f7f7f    ; 02da8: v_cvt_scale_pk8_bf16_fp4 v[66:69] /*v[322:325]*/, v217, 0x7f7f7f7f
    dd 0xd6a00046, 0x0201ffda, 0x7f7f7f7f    ; 02db4: v_cvt_scale_pk8_bf16_fp4 v[70:73] /*v[326:329]*/, v218, 0x7f7f7f7f
    dd 0xbf864000    ; 02dc0: s_set_vgpr_msb 0x4000
    dd 0xd6a000d8, 0x0201ffdb, 0x7f7f7f7f    ; 02dc4: v_cvt_scale_pk8_bf16_fp4 v[216:219], v219, 0x7f7f7f7f
    dd 0xd5ec10a6, 0x020101a6    ; 02dd0: v_cvt_f32_fp8_e64 v166, v166 byte_sel:1
    dd 0xbf860001    ; 02dd8: s_set_vgpr_msb 1
    dd 0xcc2a40ed, 0x0a034709    ; 02ddc: v_pk_mul_bf16 v237, v9 /*v265*/, v163 op_sel_hi:[1,0]
    dd 0xcc2a40ec, 0x0a034708    ; 02de4: v_pk_mul_bf16 v236, v8 /*v264*/, v163 op_sel_hi:[1,0]
    dd 0xcc2a40eb, 0x0a034707    ; 02dec: v_pk_mul_bf16 v235, v7 /*v263*/, v163 op_sel_hi:[1,0]
    dd 0xcc2a40ea, 0x0a034706    ; 02df4: v_pk_mul_bf16 v234, v6 /*v262*/, v163 op_sel_hi:[1,0]
    dd 0xcc2a40f1, 0x0a034711    ; 02dfc: v_pk_mul_bf16 v241, v17 /*v273*/, v163 op_sel_hi:[1,0]
    dd 0xcc2a40f0, 0x0a034710    ; 02e04: v_pk_mul_bf16 v240, v16 /*v272*/, v163 op_sel_hi:[1,0]
    dd 0xcc2a40ef, 0x0a03470f    ; 02e0c: v_pk_mul_bf16 v239, v15 /*v271*/, v163 op_sel_hi:[1,0]
    dd 0xcc2a40ee, 0x0a03470e    ; 02e14: v_pk_mul_bf16 v238, v14 /*v270*/, v163 op_sel_hi:[1,0]
    dd 0xbf860141    ; 02e1c: s_set_vgpr_msb 0x141
    dd 0xcc2a4035, 0x0a034915    ; 02e20: v_pk_mul_bf16 v53 /*v309*/, v21 /*v277*/, v164 op_sel_hi:[1,0]
    dd 0xcc2a4034, 0x0a034914    ; 02e28: v_pk_mul_bf16 v52 /*v308*/, v20 /*v276*/, v164 op_sel_hi:[1,0]
    dd 0xcc2a4033, 0x0a034913    ; 02e30: v_pk_mul_bf16 v51 /*v307*/, v19 /*v275*/, v164 op_sel_hi:[1,0]
    dd 0xcc2a4032, 0x0a034912    ; 02e38: v_pk_mul_bf16 v50 /*v306*/, v18 /*v274*/, v164 op_sel_hi:[1,0]
    dd 0xbf864140    ; 02e40: s_set_vgpr_msb 0x4140
    dd 0xcc2a4039, 0x0a0349d3    ; 02e44: v_pk_mul_bf16 v57 /*v313*/, v211, v164 op_sel_hi:[1,0]
    dd 0xcc2a4038, 0x0a0349d2    ; 02e4c: v_pk_mul_bf16 v56 /*v312*/, v210, v164 op_sel_hi:[1,0]
    dd 0xcc2a4037, 0x0a0349d1    ; 02e54: v_pk_mul_bf16 v55 /*v311*/, v209, v164 op_sel_hi:[1,0]
    dd 0xcc2a4036, 0x0a0349d0    ; 02e5c: v_pk_mul_bf16 v54 /*v310*/, v208, v164 op_sel_hi:[1,0]
    dd 0xbf864001    ; 02e64: s_set_vgpr_msb 0x4001
    dd 0xd59c00a3, 0x0201013b    ; 02e68: v_mov_b16_e64 v163.l, v59.l /*v315.l*/
    dd 0xbf860100    ; 02e70: s_set_vgpr_msb 0x100
    dd 0xd59c00a4, 0x020101c3    ; 02e74: v_mov_b16_e64 v164.l, v195.l
    dd 0xbf860041    ; 02e7c: s_set_vgpr_msb 0x41
    dd 0xcc2a4005, 0x0a034521    ; 02e80: v_pk_mul_bf16 v5 /*v261*/, v33 /*v289*/, v162 op_sel_hi:[1,0]
    dd 0xcc2a4004, 0x0a034520    ; 02e88: v_pk_mul_bf16 v4 /*v260*/, v32 /*v288*/, v162 op_sel_hi:[1,0]
    dd 0xcc2a4003, 0x0a03451f    ; 02e90: v_pk_mul_bf16 v3 /*v259*/, v31 /*v287*/, v162 op_sel_hi:[1,0]
    dd 0xcc2a4002, 0x0a03451e    ; 02e98: v_pk_mul_bf16 v2 /*v258*/, v30 /*v286*/, v162 op_sel_hi:[1,0]
    dd 0xcc2a4009, 0x0a034525    ; 02ea0: v_pk_mul_bf16 v9 /*v265*/, v37 /*v293*/, v162 op_sel_hi:[1,0]
    dd 0xcc2a4008, 0x0a034524    ; 02ea8: v_pk_mul_bf16 v8 /*v264*/, v36 /*v292*/, v162 op_sel_hi:[1,0]
    dd 0xcc2a4007, 0x0a034523    ; 02eb0: v_pk_mul_bf16 v7 /*v263*/, v35 /*v291*/, v162 op_sel_hi:[1,0]
    dd 0xcc2a4006, 0x0a034522    ; 02eb8: v_pk_mul_bf16 v6 /*v262*/, v34 /*v290*/, v162 op_sel_hi:[1,0]
    dd 0xbf864101    ; 02ec0: s_set_vgpr_msb 0x4101
    dd 0xd59c00a2, 0x02010160    ; 02ec4: v_mov_b16_e64 v162.l, v96.l /*v352.l*/
    dd 0xbf860140    ; 02ecc: s_set_vgpr_msb 0x140
    dd 0xd6a0004a, 0x0201ffdc, 0x7f7f7f7f    ; 02ed0: v_cvt_scale_pk8_bf16_fp4 v[74:77] /*v[330:333]*/, v220, 0x7f7f7f7f
    dd 0xd6a0004e, 0x0201ffdd, 0x7f7f7f7f    ; 02edc: v_cvt_scale_pk8_bf16_fp4 v[78:81] /*v[334:337]*/, v221, 0x7f7f7f7f
    dd 0xd6a00058, 0x0201ffde, 0x7f7f7f7f    ; 02ee8: v_cvt_scale_pk8_bf16_fp4 v[88:91] /*v[344:347]*/, v222, 0x7f7f7f7f
    dd 0xbf864000    ; 02ef4: s_set_vgpr_msb 0x4000
    dd 0xd6a000dc, 0x0201ffdf, 0x7f7f7f7f    ; 02ef8: v_cvt_scale_pk8_bf16_fp4 v[220:223], v223, 0x7f7f7f7f
    dd 0xd76d00a6, 0x020001a6    ; 02f04: v_cvt_pk_bf16_f32 v166, v166, s0
    dd 0xbf860041    ; 02f0c: s_set_vgpr_msb 0x41
    dd 0xcc2a403d, 0x0a03472d    ; 02f10: v_pk_mul_bf16 v61 /*v317*/, v45 /*v301*/, v163 op_sel_hi:[1,0]
    dd 0xcc2a403c, 0x0a03472c    ; 02f18: v_pk_mul_bf16 v60 /*v316*/, v44 /*v300*/, v163 op_sel_hi:[1,0]
    dd 0xcc2a403b, 0x0a03472b    ; 02f20: v_pk_mul_bf16 v59 /*v315*/, v43 /*v299*/, v163 op_sel_hi:[1,0]
    dd 0xcc2a403a, 0x0a03472a    ; 02f28: v_pk_mul_bf16 v58 /*v314*/, v42 /*v298*/, v163 op_sel_hi:[1,0]
    dd 0xbf864140    ; 02f30: s_set_vgpr_msb 0x4140
    dd 0xcc2a4041, 0x0a0347d7    ; 02f34: v_pk_mul_bf16 v65 /*v321*/, v215, v163 op_sel_hi:[1,0]
    dd 0xcc2a4040, 0x0a0347d6    ; 02f3c: v_pk_mul_bf16 v64 /*v320*/, v214, v163 op_sel_hi:[1,0]
    dd 0xcc2a403f, 0x0a0347d5    ; 02f44: v_pk_mul_bf16 v63 /*v319*/, v213, v163 op_sel_hi:[1,0]
    dd 0xcc2a403e, 0x0a0347d4    ; 02f4c: v_pk_mul_bf16 v62 /*v318*/, v212, v163 op_sel_hi:[1,0]
    dd 0xbf864041    ; 02f54: s_set_vgpr_msb 0x4041
    dd 0xcc2a4011, 0x0a034931    ; 02f58: v_pk_mul_bf16 v17 /*v273*/, v49 /*v305*/, v164 op_sel_hi:[1,0]
    dd 0xcc2a4010, 0x0a034930    ; 02f60: v_pk_mul_bf16 v16 /*v272*/, v48 /*v304*/, v164 op_sel_hi:[1,0]
    dd 0xcc2a400f, 0x0a03492f    ; 02f68: v_pk_mul_bf16 v15 /*v271*/, v47 /*v303*/, v164 op_sel_hi:[1,0]
    dd 0xcc2a400e, 0x0a03492e    ; 02f70: v_pk_mul_bf16 v14 /*v270*/, v46 /*v302*/, v164 op_sel_hi:[1,0]
    dd 0xcc2a4015, 0x0a034945    ; 02f78: v_pk_mul_bf16 v21 /*v277*/, v69 /*v325*/, v164 op_sel_hi:[1,0]
    dd 0xcc2a4014, 0x0a034944    ; 02f80: v_pk_mul_bf16 v20 /*v276*/, v68 /*v324*/, v164 op_sel_hi:[1,0]
    dd 0xcc2a4013, 0x0a034943    ; 02f88: v_pk_mul_bf16 v19 /*v275*/, v67 /*v323*/, v164 op_sel_hi:[1,0]
    dd 0xcc2a4012, 0x0a034942    ; 02f90: v_pk_mul_bf16 v18 /*v274*/, v66 /*v322*/, v164 op_sel_hi:[1,0]
    dd 0xbf864101    ; 02f98: s_set_vgpr_msb 0x4101
    dd 0xd59c00a3, 0x02010161    ; 02f9c: v_mov_b16_e64 v163.l, v97.l /*v353.l*/
    dd 0xd59c00a4, 0x02010191    ; 02fa4: v_mov_b16_e64 v164.l, v145.l /*v401.l*/
    dd 0xbf860141    ; 02fac: s_set_vgpr_msb 0x141
    dd 0xcc2a4045, 0x0a034549    ; 02fb0: v_pk_mul_bf16 v69 /*v325*/, v73 /*v329*/, v162 op_sel_hi:[1,0]
    dd 0xcc2a4044, 0x0a034548    ; 02fb8: v_pk_mul_bf16 v68 /*v324*/, v72 /*v328*/, v162 op_sel_hi:[1,0]
    dd 0xcc2a4043, 0x0a034547    ; 02fc0: v_pk_mul_bf16 v67 /*v323*/, v71 /*v327*/, v162 op_sel_hi:[1,0]
    dd 0xcc2a4042, 0x0a034546    ; 02fc8: v_pk_mul_bf16 v66 /*v322*/, v70 /*v326*/, v162 op_sel_hi:[1,0]
    dd 0xbf864140    ; 02fd0: s_set_vgpr_msb 0x4140
    dd 0xcc2a4049, 0x0a0345db    ; 02fd4: v_pk_mul_bf16 v73 /*v329*/, v219, v162 op_sel_hi:[1,0]
    dd 0xcc2a4048, 0x0a0345da    ; 02fdc: v_pk_mul_bf16 v72 /*v328*/, v218, v162 op_sel_hi:[1,0]
    dd 0xcc2a4047, 0x0a0345d9    ; 02fe4: v_pk_mul_bf16 v71 /*v327*/, v217, v162 op_sel_hi:[1,0]
    dd 0xcc2a4046, 0x0a0345d8    ; 02fec: v_pk_mul_bf16 v70 /*v326*/, v216, v162 op_sel_hi:[1,0]
    dd 0xbf864001    ; 02ff4: s_set_vgpr_msb 0x4001
    dd 0xd59c00a2, 0x02010196    ; 02ff8: v_mov_b16_e64 v162.l, v150.l /*v406.l*/
    dd 0x7f840384    ; 03000: v_mov_b32_e32 v194, v132 /*v388*/
    dd 0xbf860100    ; 03004: s_set_vgpr_msb 0x100
    dd 0xcc2a4051, 0x0a03c151    ; 03008: v_pk_mul_bf16 v81, v81, v224 op_sel_hi:[1,0]
    dd 0xcc2a4050, 0x0a03c150    ; 03010: v_pk_mul_bf16 v80, v80, v224 op_sel_hi:[1,0]
    dd 0xcc2a404f, 0x0a03c14f    ; 03018: v_pk_mul_bf16 v79, v79, v224 op_sel_hi:[1,0]
    dd 0xcc2a404e, 0x0a03c14e    ; 03020: v_pk_mul_bf16 v78, v78, v224 op_sel_hi:[1,0]
    dd 0xcc2a40e9, 0x0a03c1a5    ; 03028: v_pk_mul_bf16 v233, v165, v224 op_sel_hi:[1,0]
    dd 0xcc2a40af, 0x0a034daf    ; 03030: v_pk_mul_bf16 v175, v175, v166 op_sel_hi:[1,0]
    dd 0xcc2a40ae, 0x0a034dae    ; 03038: v_pk_mul_bf16 v174, v174, v166 op_sel_hi:[1,0]
    dd 0xcc2a40ad, 0x0a034dad    ; 03040: v_pk_mul_bf16 v173, v173, v166 op_sel_hi:[1,0]
    dd 0xcc2a40ac, 0x0a034dac    ; 03048: v_pk_mul_bf16 v172, v172, v166 op_sel_hi:[1,0]
    dd 0xcc2a40b3, 0x0a034db3    ; 03050: v_pk_mul_bf16 v179, v179, v166 op_sel_hi:[1,0]
    dd 0xcc2a40b2, 0x0a034db2    ; 03058: v_pk_mul_bf16 v178, v178, v166 op_sel_hi:[1,0]
    dd 0xcc2a40b1, 0x0a034db1    ; 03060: v_pk_mul_bf16 v177, v177, v166 op_sel_hi:[1,0]
    dd 0xcc2a40b0, 0x0a034db0    ; 03068: v_pk_mul_bf16 v176, v176, v166 op_sel_hi:[1,0]
    dd 0xbf860041    ; 03070: s_set_vgpr_msb 0x41
    dd 0xcc2a4021, 0x0a03474d    ; 03074: v_pk_mul_bf16 v33 /*v289*/, v77 /*v333*/, v163 op_sel_hi:[1,0]
    dd 0xcc2a4020, 0x0a03474c    ; 0307c: v_pk_mul_bf16 v32 /*v288*/, v76 /*v332*/, v163 op_sel_hi:[1,0]
    dd 0xcc2a401f, 0x0a03474b    ; 03084: v_pk_mul_bf16 v31 /*v287*/, v75 /*v331*/, v163 op_sel_hi:[1,0]
    dd 0xcc2a401e, 0x0a03474a    ; 0308c: v_pk_mul_bf16 v30 /*v286*/, v74 /*v330*/, v163 op_sel_hi:[1,0]
    dd 0xcc2a4025, 0x0a034751    ; 03094: v_pk_mul_bf16 v37 /*v293*/, v81 /*v337*/, v163 op_sel_hi:[1,0]
    dd 0xcc2a4024, 0x0a034750    ; 0309c: v_pk_mul_bf16 v36 /*v292*/, v80 /*v336*/, v163 op_sel_hi:[1,0]
    dd 0xcc2a4023, 0x0a03474f    ; 030a4: v_pk_mul_bf16 v35 /*v291*/, v79 /*v335*/, v163 op_sel_hi:[1,0]
    dd 0xcc2a4022, 0x0a03474e    ; 030ac: v_pk_mul_bf16 v34 /*v290*/, v78 /*v334*/, v163 op_sel_hi:[1,0]
    dd 0xcc2a404d, 0x0a03495b    ; 030b4: v_pk_mul_bf16 v77 /*v333*/, v91 /*v347*/, v164 op_sel_hi:[1,0]
    dd 0xcc2a404c, 0x0a03495a    ; 030bc: v_pk_mul_bf16 v76 /*v332*/, v90 /*v346*/, v164 op_sel_hi:[1,0]
    dd 0xcc2a404b, 0x0a034959    ; 030c4: v_pk_mul_bf16 v75 /*v331*/, v89 /*v345*/, v164 op_sel_hi:[1,0]
    dd 0xcc2a404a, 0x0a034958    ; 030cc: v_pk_mul_bf16 v74 /*v330*/, v88 /*v344*/, v164 op_sel_hi:[1,0]
    dd 0xbf864140    ; 030d4: s_set_vgpr_msb 0x4140
    dd 0xcc2a4051, 0x0a0349df    ; 030d8: v_pk_mul_bf16 v81 /*v337*/, v223, v164 op_sel_hi:[1,0]
    dd 0xcc2a4050, 0x0a0349de    ; 030e0: v_pk_mul_bf16 v80 /*v336*/, v222, v164 op_sel_hi:[1,0]
    dd 0xcc2a404f, 0x0a0349dd    ; 030e8: v_pk_mul_bf16 v79 /*v335*/, v221, v164 op_sel_hi:[1,0]
    dd 0xcc2a404e, 0x0a0349dc    ; 030f0: v_pk_mul_bf16 v78 /*v334*/, v220, v164 op_sel_hi:[1,0]
    dd 0xbf864041    ; 030f8: s_set_vgpr_msb 0x4041
    dd 0xcc2a402d, 0x0a03455f    ; 030fc: v_pk_mul_bf16 v45 /*v301*/, v95 /*v351*/, v162 op_sel_hi:[1,0]
    dd 0xcc2a402c, 0x0a03455e    ; 03104: v_pk_mul_bf16 v44 /*v300*/, v94 /*v350*/, v162 op_sel_hi:[1,0]
    dd 0xcc2a402b, 0x0a03455d    ; 0310c: v_pk_mul_bf16 v43 /*v299*/, v93 /*v349*/, v162 op_sel_hi:[1,0]
    dd 0xcc2a402a, 0x0a03455c    ; 03114: v_pk_mul_bf16 v42 /*v298*/, v92 /*v348*/, v162 op_sel_hi:[1,0]
    dd 0xcc2a4031, 0x0a034595    ; 0311c: v_pk_mul_bf16 v49 /*v305*/, v149 /*v405*/, v162 op_sel_hi:[1,0]
    dd 0xcc2a4030, 0x0a034594    ; 03124: v_pk_mul_bf16 v48 /*v304*/, v148 /*v404*/, v162 op_sel_hi:[1,0]
    dd 0xcc2a402f, 0x0a034593    ; 0312c: v_pk_mul_bf16 v47 /*v303*/, v147 /*v403*/, v162 op_sel_hi:[1,0]
    dd 0xcc2a402e, 0x0a034592    ; 03134: v_pk_mul_bf16 v46 /*v302*/, v146 /*v402*/, v162 op_sel_hi:[1,0]
    dd 0xbe8200a0    ; 0313c: s_mov_b32 s2, 32
    dd 0xbe8300b0    ; 03140: s_mov_b32 s3, 48
    dd 0xb00400a0    ; 03144: s_movk_i32 s4, 0xa0
    dd 0xb00500b0    ; 03148: s_movk_i32 s5, 0xb0
    dd 0xb0074420    ; 0314c: s_movk_i32 s7, 0x4420
    dd 0xb0064430    ; 03150: s_movk_i32 s6, 0x4430
    dd 0xb00844a0    ; 03154: s_movk_i32 s8, 0x44a0
    dd 0xb00a44b0    ; 03158: s_movk_i32 s10, 0x44b0
    dd 0xbe8900ff, 0x00008820    ; 0315c: s_mov_b32 s9, 0x8820
    dd 0xbe8b00ff, 0x00008830    ; 03164: s_mov_b32 s11, 0x8830
    dd 0xbea400ff, 0x000088a0    ; 0316c: s_mov_b32 s36, 0x88a0
    dd 0xbe9100ff, 0x000088b0    ; 03174: s_mov_b32 s17, 0x88b0
    dd 0xbea500ff, 0x0000cc20    ; 0317c: s_mov_b32 s37, 0xcc20
    dd 0xbea700ff, 0x0000cc30    ; 03184: s_mov_b32 s39, 0xcc30
    dd 0xbea600ff, 0x0000cca0    ; 0318c: s_mov_b32 s38, 0xcca0
    dd 0xbea800ff, 0x0000ccb0    ; 03194: s_mov_b32 s40, 0xccb0
    dd 0xbf864100    ; 0319c: s_set_vgpr_msb 0x4100
    dd 0xbf94ffff    ; 031a0: s_barrier_wait 0xffff
    dd 0xbf880f9f    ; 031a4: s_wait_alu depctr_va_vdst(0)
    dd 0xbf860004    ; 031a8: s_set_vgpr_msb 4
    dd 0xdb7ccc90, 0x00004ec2    ; 031ac: ds_store_b128 v194, v[78:81] /*v[334:337]*/ offset:52368
    dd 0xbf860400    ; 031b4: s_set_vgpr_msb 0x400
    dd 0xdb7c0000, 0x00004ec2    ; 031b8: ds_store_b128 v194, v[78:81]
    dd 0xdb7c0010, 0x0000e6c2    ; 031c0: ds_store_b128 v194, v[230:233] offset:16
    dd 0xdb7c0080, 0x0000f2c2    ; 031c8: ds_store_b128 v194, v[242:245] offset:128
    dd 0xdb7c0090, 0x0000f6c2    ; 031d0: ds_store_b128 v194, v[246:249] offset:144
    dd 0xbf860004    ; 031d8: s_set_vgpr_msb 4
    dd 0xdb7c4400, 0x00000ac2    ; 031dc: ds_store_b128 v194, v[10:13] /*v[266:269]*/ offset:17408
    dd 0xdb7c4410, 0x000016c2    ; 031e4: ds_store_b128 v194, v[22:25] /*v[278:281]*/ offset:17424
    dd 0xdb7c4480, 0x00001ac2    ; 031ec: ds_store_b128 v194, v[26:29] /*v[282:285]*/ offset:17536
    dd 0xdb7c4490, 0x000026c2    ; 031f4: ds_store_b128 v194, v[38:41] /*v[294:297]*/ offset:17552
    dd 0xdb7c8800, 0x000032c2    ; 031fc: ds_store_b128 v194, v[50:53] /*v[306:309]*/ offset:34816
    dd 0xdb7c8810, 0x000036c2    ; 03204: ds_store_b128 v194, v[54:57] /*v[310:313]*/ offset:34832
    dd 0xdb7c8880, 0x00003ac2    ; 0320c: ds_store_b128 v194, v[58:61] /*v[314:317]*/ offset:34944
    dd 0xdb7c8890, 0x00003ec2    ; 03214: ds_store_b128 v194, v[62:65] /*v[318:321]*/ offset:34960
    dd 0xdb7ccc00, 0x000042c2    ; 0321c: ds_store_b128 v194, v[66:69] /*v[322:325]*/ offset:52224
    dd 0xdb7ccc10, 0x000046c2    ; 03224: ds_store_b128 v194, v[70:73] /*v[326:329]*/ offset:52240
    dd 0xdb7ccc80, 0x00004ac2    ; 0322c: ds_store_b128 v194, v[74:77] /*v[330:333]*/ offset:52352
    dd 0xbf88ff9b    ; 03234: s_wait_alu depctr_vm_vsrc(6)
    dd 0x7ea03b4c    ; 03238: v_mov_b64_e32 v[80:81], v[76:77]
    dd 0x7e9c3b4a    ; 0323c: v_mov_b64_e32 v[78:79], v[74:75]
    dd 0xbf860400    ; 03240: s_set_vgpr_msb 0x400
    dd 0x4a958402    ; 03244: v_add_nc_u32_e32 v74, s2, v194
    dd 0xbf860045    ; 03248: s_set_vgpr_msb 0x45
    dd 0x07070b83    ; 0324c: v_add_f32_e32 v131 /*v387*/, v131 /*v387*/, v133 /*v389*/
    dd 0xbf864540    ; 03250: s_set_vgpr_msb 0x4540
    dd 0x070b55a9    ; 03254: v_add_f32_e32 v133 /*v389*/, v169, v170
    dd 0xbf864000    ; 03258: s_set_vgpr_msb 0x4000
    dd 0xca20019a, 0xaa4b8403    ; 0325c: v_dual_mov_b32 v170, v154 :: v_dual_add_nc_u32 v75, s3, v194
    dd 0xca20019b, 0xab4d8404    ; 03264: v_dual_mov_b32 v171, v155 :: v_dual_add_nc_u32 v76, s4, v194
    dd 0xbf884f9f    ; 0326c: s_wait_alu depctr_va_vdst(4)
    dd 0xdb7c0000, 0x0000ac4a    ; 03270: ds_store_b128 v74, v[172:175]
    dd 0xbf88ff83    ; 03278: s_wait_alu depctr_vm_vsrc(0)
    dd 0xca20019d, 0xad4b8405    ; 0327c: v_dual_mov_b32 v173, v157 :: v_dual_add_nc_u32 v74, s5, v194
    dd 0x7f58039c    ; 03284: v_mov_b32_e32 v172, v156
    dd 0xbf882f9f    ; 03288: s_wait_alu depctr_va_vdst(2)
    dd 0xdb7c0000, 0x0000b44c    ; 0328c: ds_store_b128 v76, v[180:183]
    dd 0xdb7c0000, 0x0000b04b    ; 03294: ds_store_b128 v75, v[176:179]
    dd 0xbf881f9f    ; 0329c: s_wait_alu depctr_va_vdst(1)
    dd 0xdb7c0000, 0x0000b84a    ; 032a0: ds_store_b128 v74, v[184:187]
    dd 0xbf88ff87    ; 032a8: s_wait_alu depctr_vm_vsrc(1)
    dd 0xca20019e, 0xae4b8407    ; 032ac: v_dual_mov_b32 v174, v158 :: v_dual_add_nc_u32 v75, s7, v194
    dd 0xbf88ff83    ; 032b4: s_wait_alu depctr_vm_vsrc(0)
    dd 0xca20019f, 0xaf4b8406    ; 032b8: v_dual_mov_b32 v175, v159 :: v_dual_add_nc_u32 v74, s6, v194
    dd 0x7f6003a0    ; 032c0: v_mov_b32_e32 v176, v160
    dd 0xbf882f9f    ; 032c4: s_wait_alu depctr_va_vdst(2)
    dd 0xdb7c0000, 0x0000bc4b    ; 032c8: ds_store_b128 v75, v[188:191]
    dd 0xbf88ff83    ; 032d0: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a978408    ; 032d4: v_add_nc_u32_e32 v75, s8, v194
    dd 0xbf882f9f    ; 032d8: s_wait_alu depctr_va_vdst(2)
    dd 0xdb7c0000, 0x0000e24a    ; 032dc: ds_store_b128 v74, v[226:229]
    dd 0xbf88ff83    ; 032e4: s_wait_alu depctr_vm_vsrc(0)
    dd 0xca2001a1, 0xb14b840a    ; 032e8: v_dual_mov_b32 v177, v161 :: v_dual_add_nc_u32 v74, s10, v194
    dd 0x7f640382    ; 032f0: v_mov_b32_e32 v178, v130
    dd 0xbf882f9f    ; 032f4: s_wait_alu depctr_va_vdst(2)
    dd 0xdb7c0000, 0x0000ea4b    ; 032f8: ds_store_b128 v75, v[234:237]
    dd 0xbf88ff83    ; 03300: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a978409    ; 03304: v_add_nc_u32_e32 v75, s9, v194
    dd 0xbf882f9f    ; 03308: s_wait_alu depctr_va_vdst(2)
    dd 0xdb7c0000, 0x0000ee4a    ; 0330c: ds_store_b128 v74, v[238:241]
    dd 0xbf88ff83    ; 03314: s_wait_alu depctr_vm_vsrc(0)
    dd 0xca200183, 0xb34b840b    ; 03318: v_dual_mov_b32 v179, v131 :: v_dual_add_nc_u32 v74, s11, v194
    dd 0x7f680384    ; 03320: v_mov_b32_e32 v180, v132
    dd 0xbf882f9f    ; 03324: s_wait_alu depctr_va_vdst(2)
    dd 0xbf860004    ; 03328: s_set_vgpr_msb 4
    dd 0xdb7c0000, 0x0000024b    ; 0332c: ds_store_b128 v75, v[2:5] /*v[258:261]*/
    dd 0xbf88ff83    ; 03334: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf860400    ; 03338: s_set_vgpr_msb 0x400
    dd 0x4a978424    ; 0333c: v_add_nc_u32_e32 v75, s36, v194
    dd 0xbf882f9f    ; 03340: s_wait_alu depctr_va_vdst(2)
    dd 0xbf860004    ; 03344: s_set_vgpr_msb 4
    dd 0xdb7c0000, 0x0000064a    ; 03348: ds_store_b128 v74, v[6:9] /*v[262:265]*/
    dd 0xbf88ff83    ; 03350: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf860400    ; 03354: s_set_vgpr_msb 0x400
    dd 0xca200185, 0xb54b8411    ; 03358: v_dual_mov_b32 v181, v133 :: v_dual_add_nc_u32 v74, s17, v194
    dd 0x7f6c0386    ; 03360: v_mov_b32_e32 v182, v134
    dd 0xbf882f9f    ; 03364: s_wait_alu depctr_va_vdst(2)
    dd 0xbf860004    ; 03368: s_set_vgpr_msb 4
    dd 0xdb7c0000, 0x00000e4b    ; 0336c: ds_store_b128 v75, v[14:17] /*v[270:273]*/
    dd 0xbf88ff83    ; 03374: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf860400    ; 03378: s_set_vgpr_msb 0x400
    dd 0x4a978425    ; 0337c: v_add_nc_u32_e32 v75, s37, v194
    dd 0xbf882f9f    ; 03380: s_wait_alu depctr_va_vdst(2)
    dd 0xbf860004    ; 03384: s_set_vgpr_msb 4
    dd 0xdb7c0000, 0x0000124a    ; 03388: ds_store_b128 v74, v[18:21] /*v[274:277]*/
    dd 0xbf88ff83    ; 03390: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf860400    ; 03394: s_set_vgpr_msb 0x400
    dd 0xca200187, 0xb74b8427    ; 03398: v_dual_mov_b32 v183, v135 :: v_dual_add_nc_u32 v74, s39, v194
    dd 0x7f700388    ; 033a0: v_mov_b32_e32 v184, v136
    dd 0xbf882f9f    ; 033a4: s_wait_alu depctr_va_vdst(2)
    dd 0xbf860004    ; 033a8: s_set_vgpr_msb 4
    dd 0xdb7c0000, 0x00001e4b    ; 033ac: ds_store_b128 v75, v[30:33] /*v[286:289]*/
    dd 0xbf88ff83    ; 033b4: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf860400    ; 033b8: s_set_vgpr_msb 0x400
    dd 0x4a978426    ; 033bc: v_add_nc_u32_e32 v75, s38, v194
    dd 0xbf882f9f    ; 033c0: s_wait_alu depctr_va_vdst(2)
    dd 0xbf860004    ; 033c4: s_set_vgpr_msb 4
    dd 0xdb7c0000, 0x0000224a    ; 033c8: ds_store_b128 v74, v[34:37] /*v[290:293]*/
    dd 0xbf88ff83    ; 033d0: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf860400    ; 033d4: s_set_vgpr_msb 0x400
    dd 0xca200189, 0xb94b8428    ; 033d8: v_dual_mov_b32 v185, v137 :: v_dual_add_nc_u32 v74, s40, v194
    dd 0x8b027e2e    ; 033e0: s_and_b32 s2, s46, exec_lo
    dd 0x980280ff, 0x00000900    ; 033e4: s_cselect_b32 s2, 0x900, 0
    dd 0x81648164    ; 033ec: s_add_co_i32 s100, s100, 1
    dd 0xca100192, 0xa2a20193    ; 033f0: v_dual_mov_b32 v162, v146 :: v_dual_mov_b32 v163, v147
    dd 0xca100194, 0xa4a40195    ; 033f8: v_dual_mov_b32 v164, v148 :: v_dual_mov_b32 v165, v149
    dd 0xca100196, 0xa6a60197    ; 03400: v_dual_mov_b32 v166, v150 :: v_dual_mov_b32 v167, v151
    dd 0xca100198, 0xa8a80199    ; 03408: v_dual_mov_b32 v168, v152 :: v_dual_mov_b32 v169, v153
    dd 0xbf885f9f    ; 03410: s_wait_alu depctr_va_vdst(5)
    dd 0xbf860004    ; 03414: s_set_vgpr_msb 4
    dd 0xdb7c0000, 0x00002a4b    ; 03418: ds_store_b128 v75, v[42:45] /*v[298:301]*/
    dd 0xbf860405    ; 03420: s_set_vgpr_msb 0x405
    dd 0xd76d004d, 0x0202af56    ; 03424: v_cvt_pk_bf16_f32 v77, v86 /*v342*/, v87 /*v343*/
    dd 0xbf860504    ; 0342c: s_set_vgpr_msb 0x504
    dd 0xca10018a, 0xbaba018b    ; 03430: v_dual_mov_b32 v186, v138 :: v_dual_mov_b32 v187, v139
    dd 0xbf886f9f    ; 03438: s_wait_alu depctr_va_vdst(6)
    dd 0xdb7c0000, 0x00002e4a    ; 0343c: ds_store_b128 v74, v[46:49] /*v[302:305]*/
    dd 0xbf860405    ; 03444: s_set_vgpr_msb 0x405
    dd 0xd76d004c, 0x0202ab54    ; 03448: v_cvt_pk_bf16_f32 v76, v84 /*v340*/, v85 /*v341*/
    dd 0xbf88ff87    ; 03450: s_wait_alu depctr_vm_vsrc(1)
    dd 0xd76d004b, 0x0202a752    ; 03454: v_cvt_pk_bf16_f32 v75, v82 /*v338*/, v83 /*v339*/
    dd 0xbf860500    ; 0345c: s_set_vgpr_msb 0x500
    dd 0xca10018c, 0xbcbc018d    ; 03460: v_dual_mov_b32 v188, v140 :: v_dual_mov_b32 v189, v141
    dd 0xbf88ff83    ; 03468: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd76d004a, 0x020383c0    ; 0346c: v_cvt_pk_bf16_f32 v74, v192, v193
    dd 0xbf860044    ; 03474: s_set_vgpr_msb 0x44
    dd 0x4f1d1cc0    ; 03478: v_subrev_nc_u32_e32 v142 /*v398*/, 64, v142 /*v398*/
    dd 0xbf864400    ; 0347c: s_set_vgpr_msb 0x4400
    dd 0xca10018e, 0xbebe018f    ; 03480: v_dual_mov_b32 v190, v142 :: v_dual_mov_b32 v191, v143
    dd 0xbf860044    ; 03488: s_set_vgpr_msb 0x44
    dd 0x4f1f1ec0    ; 0348c: v_subrev_nc_u32_e32 v143 /*v399*/, 64, v143 /*v399*/
    dd 0xbf864404    ; 03490: s_set_vgpr_msb 0x4404
    dd 0xd6550082, 0x03ff1802, 0x00022000    ; 03494: v_add3_u32 v130, s2, v140 /*v396*/, 0x22000
    dd 0xca100190, 0xc0c00191    ; 034a0: v_dual_mov_b32 v192, v144 :: v_dual_mov_b32 v193, v145
    dd 0xd6550083, 0x03fc055c, 0x00022800    ; 034a8: v_add3_u32 v131, v92, s2, 0x22800
    dd 0x81036421    ; 034b4: s_add_co_i32 s3, s33, s100
    dd 0xb7800100    ; 034b8: s_addk_co_i32 s0, 0x100
    dd 0x8167c167    ; 034bc: s_add_co_i32 s103, s103, -1
    dd 0xbf068203    ; 034c0: s_cmp_eq_u32 s3, 2
    dd 0xbf882f9f    ; 034c4: s_wait_alu depctr_va_vdst(2)
    dd 0xbf860400    ; 034c8: s_set_vgpr_msb 0x400
    dd 0xdb7c0000, 0x00004a82    ; 034cc: ds_store_b128 v130, v[74:77]
    dd 0xbf880f9f    ; 034d4: s_wait_alu depctr_va_vdst(0)
    dd 0xbf860004    ; 034d8: s_set_vgpr_msb 4
    dd 0xd8340000, 0x00009083    ; 034dc: ds_store_b32 v131, v144 /*v400*/
    dd 0xbf860400    ; 034e4: s_set_vgpr_msb 0x400
    dd 0xbfc60000    ; 034e8: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 034ec: s_barrier_signal -1
    dd 0xbfa2055f    ; 034f0: s_cbranch_scc1 1375
    dd 0x8102c264    ; 034f4: s_add_co_i32 s2, s100, -2
    dd 0xbe8300c1    ; 034f8: s_mov_b32 s3, -1
    dd 0x8b040281    ; 034fc: s_and_b32 s4, 1, s2
    dd 0xbf036b02    ; 03500: s_cmp_ge_i32 s2, vcc_hi
    dd 0xbfcb0000    ; 03504: s_wait_tensorcnt 0x0
    dd 0x982f80c1    ; 03508: s_cselect_b32 s47, -1, 0
    dd 0xbf068104    ; 0350c: s_cmp_eq_u32 s4, 1
    dd 0x982e80c1    ; 03510: s_cselect_b32 s46, -1, 0
    dd 0xbf870009    ; 03514: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b027e2e    ; 03518: s_and_b32 s2, s46, exec_lo
    dd 0x980280ff, 0x00008800    ; 0351c: s_cselect_b32 s2, 0x8800, 0
    dd 0x8b6a2f7e    ; 03524: s_and_b32 vcc_lo, exec_lo, s47
    dd 0xbfa3002c    ; 03528: s_cbranch_vccz 44
    dd 0x81045502    ; 0352c: s_add_co_i32 s4, s2, s85
    dd 0xbf88ff87    ; 03530: s_wait_alu depctr_vm_vsrc(1)
    dd 0x4a94bc02    ; 03534: v_add_nc_u32_e32 v74, s2, v94
    dd 0xd655008e, 0x0566b604    ; 03538: v_add3_u32 v142, s4, v91, v89
    dd 0xbe830080    ; 03540: s_mov_b32 s3, 0
    dd 0xbf881f9f    ; 03544: s_wait_alu depctr_va_vdst(1)
    dd 0xdbfc8400, 0x4a00004a    ; 03548: ds_load_b128 v[74:77], v74 offset:33792
    dd 0xbf880f9f    ; 03550: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc0000, 0xc200008e    ; 03554: ds_load_b128 v[194:197], v142
    dd 0xdbfc0020, 0xc600008e    ; 0355c: ds_load_b128 v[198:201], v142 offset:32
    dd 0xdbfc0040, 0xca00008e    ; 03564: ds_load_b128 v[202:205], v142 offset:64
    dd 0xdbfc0060, 0xce00008e    ; 0356c: ds_load_b128 v[206:209], v142 offset:96
    dd 0xdbfc0080, 0xd200008e    ; 03574: ds_load_b128 v[210:213], v142 offset:128
    dd 0xdbfc00a0, 0xd600008e    ; 0357c: ds_load_b128 v[214:217], v142 offset:160
    dd 0xdbfc00c0, 0xda00008e    ; 03584: ds_load_b128 v[218:221], v142 offset:192
    dd 0xdbfc00e0, 0xde00008e    ; 0358c: ds_load_b128 v[222:225], v142 offset:224
    dd 0xdbfc0100, 0x9200008e    ; 03594: ds_load_b128 v[146:149], v142 offset:256
    dd 0xdbfc0120, 0x9600008e    ; 0359c: ds_load_b128 v[150:153], v142 offset:288
    dd 0xdbfc0140, 0x9a00008e    ; 035a4: ds_load_b128 v[154:157], v142 offset:320
    dd 0xdbfc0160, 0x9e00008e    ; 035ac: ds_load_b128 v[158:161], v142 offset:352
    dd 0xbf88ff9b    ; 035b4: s_wait_alu depctr_vm_vsrc(6)
    dd 0xdbfc0180, 0x8200008e    ; 035b8: ds_load_b128 v[130:133], v142 offset:384
    dd 0xdbfc01a0, 0x8600008e    ; 035c0: ds_load_b128 v[134:137], v142 offset:416
    dd 0xdbfc01c0, 0x8a00008e    ; 035c8: ds_load_b128 v[138:141], v142 offset:448
    dd 0xbf88ff83    ; 035d0: s_wait_alu depctr_vm_vsrc(0)
    dd 0xdbfc01e0, 0x8e00008e    ; 035d4: ds_load_b128 v[142:145], v142 offset:480
    dd 0x8b037e03    ; 035dc: s_and_b32 s3, s3, exec_lo
    dd 0x98038081    ; 035e0: s_cselect_b32 s3, 1, 0
    dd 0xbf870009    ; 035e4: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbf078103    ; 035e8: s_cmp_lg_u32 s3, 1
    dd 0xbfa2004e    ; 035ec: s_cbranch_scc1 78
    dd 0xbf860001    ; 035f0: s_set_vgpr_msb 1
    dd 0xd7600003, 0x02011f00    ; 035f4: v_readlane_b32 s3, v0 /*v256*/, 15
    dd 0xbfc60010    ; 035fc: s_wait_dscnt 0x10
    dd 0xbf88ff87    ; 03600: s_wait_alu depctr_vm_vsrc(1)
    dd 0xbf860100    ; 03604: s_set_vgpr_msb 0x100
    dd 0x7e943b4e    ; 03608: v_mov_b64_e32 v[74:75], v[78:79]
    dd 0x7e983b50    ; 0360c: v_mov_b64_e32 v[76:77], v[80:81]
    dd 0xbfc60007    ; 03610: s_wait_dscnt 0x7
    dd 0xca1001a2, 0x929201a3    ; 03614: v_dual_mov_b32 v146, v162 :: v_dual_mov_b32 v147, v163
    dd 0x81020302    ; 0361c: s_add_co_i32 s2, s2, s3
    dd 0xca1001a4, 0x949401a5    ; 03620: v_dual_mov_b32 v148, v164 :: v_dual_mov_b32 v149, v165
    dd 0xd6550042, 0x0566be02    ; 03628: v_add3_u32 v66, s2, v95, v89
    dd 0xbf860004    ; 03630: s_set_vgpr_msb 4
    dd 0xbfc60006    ; 03634: s_wait_dscnt 0x6
    dd 0xcf408002, 0x008d01a6, 0x96000046    ; 03638: v_dual_add_nc_u32 v70, s2, v141 /*v397*/ :: v_dual_mov_b32 v150, v166
    dd 0x7f2e03a7    ; 03644: v_mov_b32_e32 v151, v167
    dd 0xbf882f9f    ; 03648: s_wait_alu depctr_va_vdst(2)
    dd 0xdbfc0400, 0xc2000042    ; 0364c: ds_load_b128 v[194:197], v66 offset:1024
    dd 0xdbfc0420, 0xc6000042    ; 03654: ds_load_b128 v[198:201], v66 offset:1056
    dd 0xdbfc0440, 0xca000042    ; 0365c: ds_load_b128 v[202:205], v66 offset:1088
    dd 0xdbfc0460, 0xce000042    ; 03664: ds_load_b128 v[206:209], v66 offset:1120
    dd 0xdbfc0480, 0xd2000042    ; 0366c: ds_load_b128 v[210:213], v66 offset:1152
    dd 0xdbfc04a0, 0xd6000042    ; 03674: ds_load_b128 v[214:217], v66 offset:1184
    dd 0xdbfc04c0, 0xda000042    ; 0367c: ds_load_b128 v[218:221], v66 offset:1216
    dd 0xdbfc04e0, 0xde000042    ; 03684: ds_load_b128 v[222:225], v66 offset:1248
    dd 0xbf881f83    ; 0368c: s_wait_alu depctr_va_vdst(1) depctr_vm_vsrc(0)
    dd 0xdbfc1500, 0x42000046    ; 03690: ds_load_b128 v[66:69], v70 offset:5376
    dd 0xbf88ff83    ; 03698: s_wait_alu depctr_vm_vsrc(0)
    dd 0xdbfc1510, 0x46000046    ; 0369c: ds_load_b128 v[70:73], v70 offset:5392
    dd 0xca1001a8, 0x989801a9    ; 036a4: v_dual_mov_b32 v152, v168 :: v_dual_mov_b32 v153, v169
    dd 0xbfc6000f    ; 036ac: s_wait_dscnt 0xf
    dd 0xca1001aa, 0x9a9a01ab    ; 036b0: v_dual_mov_b32 v154, v170 :: v_dual_mov_b32 v155, v171
    dd 0xca1001ac, 0x9c9c01ad    ; 036b8: v_dual_mov_b32 v156, v172 :: v_dual_mov_b32 v157, v173
    dd 0xbfc6000e    ; 036c0: s_wait_dscnt 0xe
    dd 0xca1001ae, 0x9e9e01af    ; 036c4: v_dual_mov_b32 v158, v174 :: v_dual_mov_b32 v159, v175
    dd 0xca1001b0, 0xa0a001b1    ; 036cc: v_dual_mov_b32 v160, v176 :: v_dual_mov_b32 v161, v177
    dd 0xbfc6000d    ; 036d4: s_wait_dscnt 0xd
    dd 0xca1001b2, 0x828201b3    ; 036d8: v_dual_mov_b32 v130, v178 :: v_dual_mov_b32 v131, v179
    dd 0xca1001b4, 0x848401b5    ; 036e0: v_dual_mov_b32 v132, v180 :: v_dual_mov_b32 v133, v181
    dd 0xbfc6000c    ; 036e8: s_wait_dscnt 0xc
    dd 0xca1001b6, 0x868601b7    ; 036ec: v_dual_mov_b32 v134, v182 :: v_dual_mov_b32 v135, v183
    dd 0xca1001b8, 0x888801b9    ; 036f4: v_dual_mov_b32 v136, v184 :: v_dual_mov_b32 v137, v185
    dd 0xbfc6000b    ; 036fc: s_wait_dscnt 0xb
    dd 0xca1001ba, 0x8a8a01bb    ; 03700: v_dual_mov_b32 v138, v186 :: v_dual_mov_b32 v139, v187
    dd 0xca1001bc, 0x8c8c01bd    ; 03708: v_dual_mov_b32 v140, v188 :: v_dual_mov_b32 v141, v189
    dd 0xbfc6000a    ; 03710: s_wait_dscnt 0xa
    dd 0xca1001be, 0x8e8e01bf    ; 03714: v_dual_mov_b32 v142, v190 :: v_dual_mov_b32 v143, v191
    dd 0xca1001c0, 0x909001c1    ; 0371c: v_dual_mov_b32 v144, v192 :: v_dual_mov_b32 v145, v193
    dd 0xbf860400    ; 03724: s_set_vgpr_msb 0x400
    dd 0x8105c164    ; 03728: s_add_co_i32 s5, s100, -1
    dd 0xbe8400c1    ; 0372c: s_mov_b32 s4, -1
    dd 0xbf0d8005    ; 03730: s_bitcmp1_b32 s5, 0
    dd 0xbfc70000    ; 03734: s_wait_kmcnt 0x0
    dd 0x983080c1    ; 03738: s_cselect_b32 s48, -1, 0
    dd 0xbf870009    ; 0373c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b027e30    ; 03740: s_and_b32 s2, s48, exec_lo
    dd 0x980380ff, 0x00008800    ; 03744: s_cselect_b32 s3, 0x8800, 0
    dd 0xbf046b05    ; 0374c: s_cmp_lt_i32 s5, vcc_hi
    dd 0x98066b80    ; 03750: s_cselect_b32 s6, 0, vcc_hi
    dd 0x98023168    ; 03754: s_cselect_b32 s2, s104, s49
    dd 0x81066706    ; 03758: s_add_co_i32 s6, s6, s103
    dd 0x81823302    ; 0375c: s_sub_co_i32 s2, s2, s51
    dd 0x84068606    ; 03760: s_lshl_b32 s6, s6, 6
    dd 0xbf870499    ; 03764: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x81020206    ; 03768: s_add_co_i32 s2, s6, s2
    dd 0xbf028f02    ; 0376c: s_cmp_gt_i32 s2, 15
    dd 0x982480c1    ; 03770: s_cselect_b32 s36, -1, 0
    dd 0xbf036b05    ; 03774: s_cmp_ge_i32 s5, vcc_hi
    dd 0xbfa1008b    ; 03778: s_cbranch_scc0 139
    dd 0x8b6a247e    ; 0377c: s_and_b32 vcc_lo, exec_lo, s36
    dd 0xbfa30032    ; 03780: s_cbranch_vccz 50
    dd 0xbf860001    ; 03784: s_set_vgpr_msb 1
    dd 0xd7600004, 0x02012100    ; 03788: v_readlane_b32 s4, v0 /*v256*/, 16
    dd 0xd7600034, 0x02010f00    ; 03790: v_readlane_b32 s52, v0 /*v256*/, 7
    dd 0x81055503    ; 03798: s_add_co_i32 s5, s3, s85
    dd 0xd7600035, 0x02011100    ; 0379c: v_readlane_b32 s53, v0 /*v256*/, 8
    dd 0xd7600036, 0x02011300    ; 037a4: v_readlane_b32 s54, v0 /*v256*/, 9
    dd 0xd7600037, 0x02011500    ; 037ac: v_readlane_b32 s55, v0 /*v256*/, 10
    dd 0xd7600038, 0x02011700    ; 037b4: v_readlane_b32 s56, v0 /*v256*/, 11
    dd 0xd7600039, 0x02011900    ; 037bc: v_readlane_b32 s57, v0 /*v256*/, 12
    dd 0xd760003a, 0x02011b00    ; 037c4: v_readlane_b32 s58, v0 /*v256*/, 13
    dd 0xd760003b, 0x02011d00    ; 037cc: v_readlane_b32 s59, v0 /*v256*/, 14
    dd 0xbe880154    ; 037d4: s_mov_b64 s[8:9], s[84:85]
    dd 0xbe8a0156    ; 037d8: s_mov_b64 s[10:11], s[86:87]
    dd 0xbe890005    ; 037dc: s_mov_b32 s9, s5
    dd 0x81110403    ; 037e0: s_add_co_i32 s17, s3, s4
    dd 0xbea80154    ; 037e4: s_mov_b64 s[40:41], s[84:85]
    dd 0xbeaa0156    ; 037e8: s_mov_b64 s[42:43], s[86:87]
    dd 0x8129ff05, 0x00001080    ; 037ec: s_add_co_i32 s41, s5, 0x1080
    dd 0xd0710001, 0x7c000000, 0x48441808    ; 037f4: tensor_load_to_lds s[8:11], s[24:31], s[68:71], s[72:75]
    dd 0x7e000000    ; 03800: v_nop
    dd 0xbfcb000a    ; 03804: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x48443410    ; 03808: tensor_load_to_lds s[16:19], s[52:59], s[68:71], s[72:75]
    dd 0x7e000000    ; 03814: v_nop
    dd 0xb7910080    ; 03818: s_addk_co_i32 s17, 0x80
    dd 0xbfcb000a    ; 0381c: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x504c1828    ; 03820: tensor_load_to_lds s[40:43], s[24:31], s[76:79], s[80:83]
    dd 0x7e000000    ; 0382c: v_nop
    dd 0xbfcb000a    ; 03830: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x504c3410    ; 03834: tensor_load_to_lds s[16:19], s[52:59], s[76:79], s[80:83]
    dd 0x7e000000    ; 03840: v_nop
    dd 0xbe840080    ; 03844: s_mov_b32 s4, 0
    dd 0xbf860100    ; 03848: s_set_vgpr_msb 0x100
    dd 0x8b047e04    ; 0384c: s_and_b32 s4, s4, exec_lo
    dd 0x98048081    ; 03850: s_cselect_b32 s4, 1, 0
    dd 0xbf870009    ; 03854: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbf078104    ; 03858: s_cmp_lg_u32 s4, 1
    dd 0xbfa20051    ; 0385c: s_cbranch_scc1 81
    dd 0xbf028002    ; 03860: s_cmp_gt_i32 s2, 0
    dd 0xbf860001    ; 03864: s_set_vgpr_msb 1
    dd 0xd7600011, 0x02012100    ; 03868: v_readlane_b32 s17, v0 /*v256*/, 16
    dd 0x98046644    ; 03870: s_cselect_b32 s4, s68, s102
    dd 0xbf028102    ; 03874: s_cmp_gt_i32 s2, 1
    dd 0xd7600034, 0x02010f00    ; 03878: v_readlane_b32 s52, v0 /*v256*/, 7
    dd 0x98056645    ; 03880: s_cselect_b32 s5, s69, s102
    dd 0xbf028202    ; 03884: s_cmp_gt_i32 s2, 2
    dd 0xd7600035, 0x02011100    ; 03888: v_readlane_b32 s53, v0 /*v256*/, 8
    dd 0x98066646    ; 03890: s_cselect_b32 s6, s70, s102
    dd 0xbf028302    ; 03894: s_cmp_gt_i32 s2, 3
    dd 0xd7600036, 0x02011300    ; 03898: v_readlane_b32 s54, v0 /*v256*/, 9
    dd 0x98076647    ; 038a0: s_cselect_b32 s7, s71, s102
    dd 0xbf028402    ; 038a4: s_cmp_gt_i32 s2, 4
    dd 0xd7600037, 0x02011500    ; 038a8: v_readlane_b32 s55, v0 /*v256*/, 10
    dd 0x98086648    ; 038b0: s_cselect_b32 s8, s72, s102
    dd 0xbf028502    ; 038b4: s_cmp_gt_i32 s2, 5
    dd 0xd7600038, 0x02011700    ; 038b8: v_readlane_b32 s56, v0 /*v256*/, 11
    dd 0x98096649    ; 038c0: s_cselect_b32 s9, s73, s102
    dd 0xbf028602    ; 038c4: s_cmp_gt_i32 s2, 6
    dd 0xd7600039, 0x02011900    ; 038c8: v_readlane_b32 s57, v0 /*v256*/, 12
    dd 0x980a664a    ; 038d0: s_cselect_b32 s10, s74, s102
    dd 0xbf028702    ; 038d4: s_cmp_gt_i32 s2, 7
    dd 0xd760003a, 0x02011b00    ; 038d8: v_readlane_b32 s58, v0 /*v256*/, 13
    dd 0x980b664b    ; 038e0: s_cselect_b32 s11, s75, s102
    dd 0x81255503    ; 038e4: s_add_co_i32 s37, s3, s85
    dd 0xd760003b, 0x02011d00    ; 038e8: v_readlane_b32 s59, v0 /*v256*/, 14
    dd 0xbea80154    ; 038f0: s_mov_b64 s[40:41], s[84:85]
    dd 0xbeaa0156    ; 038f4: s_mov_b64 s[42:43], s[86:87]
    dd 0xbea90025    ; 038f8: s_mov_b32 s41, s37
    dd 0x81111103    ; 038fc: s_add_co_i32 s17, s3, s17
    dd 0xbf028802    ; 03900: s_cmp_gt_i32 s2, 8
    dd 0xbfcb000a    ; 03904: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x08041828    ; 03908: tensor_load_to_lds s[40:43], s[24:31], s[4:7], s[8:11]
    dd 0x7e000000    ; 03914: v_nop
    dd 0xbfcb000a    ; 03918: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x08043410    ; 0391c: tensor_load_to_lds s[16:19], s[52:59], s[4:7], s[8:11]
    dd 0x7e000000    ; 03928: v_nop
    dd 0x9804664c    ; 0392c: s_cselect_b32 s4, s76, s102
    dd 0xbf028902    ; 03930: s_cmp_gt_i32 s2, 9
    dd 0xbea80154    ; 03934: s_mov_b64 s[40:41], s[84:85]
    dd 0x9805664d    ; 03938: s_cselect_b32 s5, s77, s102
    dd 0xbf028a02    ; 0393c: s_cmp_gt_i32 s2, 10
    dd 0xbe8b0066    ; 03940: s_mov_b32 s11, s102
    dd 0x9806664e    ; 03944: s_cselect_b32 s6, s78, s102
    dd 0xbf028b02    ; 03948: s_cmp_gt_i32 s2, 11
    dd 0xbeaa0156    ; 0394c: s_mov_b64 s[42:43], s[86:87]
    dd 0x9807664f    ; 03950: s_cselect_b32 s7, s79, s102
    dd 0xbf028c02    ; 03954: s_cmp_gt_i32 s2, 12
    dd 0x98086650    ; 03958: s_cselect_b32 s8, s80, s102
    dd 0xbf028d02    ; 0395c: s_cmp_gt_i32 s2, 13
    dd 0x98096651    ; 03960: s_cselect_b32 s9, s81, s102
    dd 0xbf068f02    ; 03964: s_cmp_eq_u32 s2, 15
    dd 0x980a6652    ; 03968: s_cselect_b32 s10, s82, s102
    dd 0xb7a51080    ; 0396c: s_addk_co_i32 s37, 0x1080
    dd 0xb7910080    ; 03970: s_addk_co_i32 s17, 0x80
    dd 0xbea90025    ; 03974: s_mov_b32 s41, s37
    dd 0xbfcb000a    ; 03978: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x08041828    ; 0397c: tensor_load_to_lds s[40:43], s[24:31], s[4:7], s[8:11]
    dd 0x7e000000    ; 03988: v_nop
    dd 0xbfcb000a    ; 0398c: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x08043410    ; 03990: tensor_load_to_lds s[16:19], s[52:59], s[4:7], s[8:11]
    dd 0x7e000000    ; 0399c: v_nop
    dd 0xbf860100    ; 039a0: s_set_vgpr_msb 0x100
    dd 0xbe840080    ; 039a4: s_mov_b32 s4, 0
    dd 0xbf8704a9    ; 039a8: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x8b047e04    ; 039ac: s_and_b32 s4, s4, exec_lo
    dd 0x98048081    ; 039b0: s_cselect_b32 s4, 1, 0
    dd 0xbf078104    ; 039b4: s_cmp_lg_u32 s4, 1
    dd 0xbfa200ec    ; 039b8: s_cbranch_scc1 236
    dd 0xbe8400c1    ; 039bc: s_mov_b32 s4, -1
    dd 0x8b6a247e    ; 039c0: s_and_b32 vcc_lo, exec_lo, s36
    dd 0xbfa30055    ; 039c4: s_cbranch_vccz 85
    dd 0x80846365    ; 039c8: s_sub_co_u32 s4, s101, s99
    dd 0x86059f58    ; 039cc: s_ashr_i32 s5, s88, 31
    dd 0x8a078004    ; 039d0: s_max_i32 s7, s4, 0
    dd 0x8b04ff0d, 0x01ffffff    ; 039d4: s_and_b32 s4, s13, 0x1ffffff
    dd 0xbf860001    ; 039dc: s_set_vgpr_msb 1
    dd 0xd7600008, 0x02012f00    ; 039e0: v_readlane_b32 s8, v0 /*v256*/, 23
    dd 0x8b62ff05, 0x0000ffff    ; 039e8: s_and_b32 s98, s5, 0xffff
    dd 0xd7600009, 0x02013100    ; 039f0: v_readlane_b32 s9, v0 /*v256*/, 24
    dd 0x8b05ff0f, 0x01ffffff    ; 039f8: s_and_b32 s5, s15, 0x1ffffff
    dd 0xd7600034, 0x02012700    ; 03a00: v_readlane_b32 s52, v0 /*v256*/, 19
    dd 0x8c27ff04, 0x80000000    ; 03a08: s_or_b32 s39, s4, 0x80000000
    dd 0x8084632c    ; 03a10: s_sub_co_u32 s4, s44, s99
    dd 0x8a068004    ; 03a14: s_max_i32 s6, s4, 0
    dd 0xd7600035, 0x02012900    ; 03a18: v_readlane_b32 s53, v0 /*v256*/, 20
    dd 0x845d9006    ; 03a20: s_lshl_b32 s93, s6, 16
    dd 0x85de9006    ; 03a24: s_lshr_b64 s[94:95], s[6:7], 16
    dd 0x85049007    ; 03a28: s_lshr_b32 s4, s7, 16
    dd 0x8c2bff05, 0x80000000    ; 03a2c: s_or_b32 s43, s5, 0x80000000
    dd 0x8085632d    ; 03a34: s_sub_co_u32 s5, s45, s99
    dd 0x8a068005    ; 03a38: s_max_i32 s6, s5, 0
    dd 0x84059006    ; 03a3c: s_lshl_b32 s5, s6, 16
    dd 0x85869006    ; 03a40: s_lshr_b64 s[6:7], s[6:7], 16
    dd 0x8c5fff04, 0x01000000    ; 03a44: s_or_b32 s95, s4, 0x1000000
    dd 0x8c07ff04, 0x00200000    ; 03a4c: s_or_b32 s7, s4, 0x200000
    dd 0x86049f59    ; 03a54: s_ashr_i32 s4, s89, 31
    dd 0xbee10058    ; 03a58: s_mov_b32 s97, s88
    dd 0xd760000a, 0x02013300    ; 03a5c: v_readlane_b32 s10, v0 /*v256*/, 25
    dd 0xd760000b, 0x02013500    ; 03a64: v_readlane_b32 s11, v0 /*v256*/, 26
    dd 0x81250903    ; 03a6c: s_add_co_i32 s37, s3, s9
    dd 0xbea40010    ; 03a70: s_mov_b32 s36, s16
    dd 0xbea6000c    ; 03a74: s_mov_b32 s38, s12
    dd 0x8b0aff04, 0x0000ffff    ; 03a78: s_and_b32 s10, s4, 0xffff
    dd 0xbe840063    ; 03a80: s_mov_b32 s4, s99
    dd 0xbe880060    ; 03a84: s_mov_b32 s8, s96
    dd 0xbe890059    ; 03a88: s_mov_b32 s9, s89
    dd 0xbe8b0063    ; 03a8c: s_mov_b32 s11, s99
    dd 0x81293503    ; 03a90: s_add_co_i32 s41, s3, s53
    dd 0xbea80010    ; 03a94: s_mov_b32 s40, s16
    dd 0xbeaa000e    ; 03a98: s_mov_b32 s42, s14
    dd 0xbfcb000a    ; 03a9c: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x48445c24    ; 03aa0: tensor_load_to_lds s[36:39], s[92:99], s[68:71], s[72:75]
    dd 0x7e000000    ; 03aac: v_nop
    dd 0xb7a50880    ; 03ab0: s_addk_co_i32 s37, 0x880
    dd 0xbfcb000a    ; 03ab4: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x48440428    ; 03ab8: tensor_load_to_lds s[40:43], s[4:11], s[68:71], s[72:75]
    dd 0x7e000000    ; 03ac4: v_nop
    dd 0xb7a90100    ; 03ac8: s_addk_co_i32 s41, 0x100
    dd 0xbfcb000a    ; 03acc: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x504c5c24    ; 03ad0: tensor_load_to_lds s[36:39], s[92:99], s[76:79], s[80:83]
    dd 0x7e000000    ; 03adc: v_nop
    dd 0xbfcb000a    ; 03ae0: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x504c0428    ; 03ae4: tensor_load_to_lds s[40:43], s[4:11], s[76:79], s[80:83]
    dd 0x7e000000    ; 03af0: v_nop
    dd 0xd7600036, 0x02012b00    ; 03af4: v_readlane_b32 s54, v0 /*v256*/, 21
    dd 0xd7600037, 0x02012d00    ; 03afc: v_readlane_b32 s55, v0 /*v256*/, 22
    dd 0xd7600032, 0x02013900    ; 03b04: v_readlane_b32 s50, v0 /*v256*/, 28
    dd 0xd7600031, 0x02013700    ; 03b0c: v_readlane_b32 s49, v0 /*v256*/, 27
    dd 0xbe840080    ; 03b14: s_mov_b32 s4, 0
    dd 0xbf860100    ; 03b18: s_set_vgpr_msb 0x100
    dd 0x8b047e04    ; 03b1c: s_and_b32 s4, s4, exec_lo
    dd 0x98048081    ; 03b20: s_cselect_b32 s4, 1, 0
    dd 0xbf870009    ; 03b24: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbf078104    ; 03b28: s_cmp_lg_u32 s4, 1
    dd 0xbfa2008f    ; 03b2c: s_cbranch_scc1 143
    dd 0xbf048102    ; 03b30: s_cmp_lt_i32 s2, 1
    dd 0xbfa203a3    ; 03b34: s_cbranch_scc1 931
    dd 0xbf048202    ; 03b38: s_cmp_lt_i32 s2, 2
    dd 0xbfa203a4    ; 03b3c: s_cbranch_scc1 932
    dd 0xbf048302    ; 03b40: s_cmp_lt_i32 s2, 3
    dd 0xbfa203a5    ; 03b44: s_cbranch_scc1 933
    dd 0xbf048402    ; 03b48: s_cmp_lt_i32 s2, 4
    dd 0xbfa203a6    ; 03b4c: s_cbranch_scc1 934
    dd 0xbf048502    ; 03b50: s_cmp_lt_i32 s2, 5
    dd 0xbfa203a7    ; 03b54: s_cbranch_scc1 935
    dd 0xbf048602    ; 03b58: s_cmp_lt_i32 s2, 6
    dd 0xbfa203a8    ; 03b5c: s_cbranch_scc1 936
    dd 0xbf048702    ; 03b60: s_cmp_lt_i32 s2, 7
    dd 0xbfa203a9    ; 03b64: s_cbranch_scc1 937
    dd 0xbf048802    ; 03b68: s_cmp_lt_i32 s2, 8
    dd 0xbfa10001    ; 03b6c: s_cbranch_scc0 1
    dd 0xbecb0065    ; 03b70: s_mov_b32 s75, s101
    dd 0x80846365    ; 03b74: s_sub_co_u32 s4, s101, s99
    dd 0x86059f58    ; 03b78: s_ashr_i32 s5, s88, 31
    dd 0x8a078004    ; 03b7c: s_max_i32 s7, s4, 0
    dd 0x8b04ff0d, 0x01ffffff    ; 03b80: s_and_b32 s4, s13, 0x1ffffff
    dd 0xbf860001    ; 03b88: s_set_vgpr_msb 1
    dd 0xd7600008, 0x02012f00    ; 03b8c: v_readlane_b32 s8, v0 /*v256*/, 23
    dd 0x8b62ff05, 0x0000ffff    ; 03b94: s_and_b32 s98, s5, 0xffff
    dd 0xd7600009, 0x02013100    ; 03b9c: v_readlane_b32 s9, v0 /*v256*/, 24
    dd 0x8b05ff0f, 0x01ffffff    ; 03ba4: s_and_b32 s5, s15, 0x1ffffff
    dd 0xd7600034, 0x02012700    ; 03bac: v_readlane_b32 s52, v0 /*v256*/, 19
    dd 0x8c2bff04, 0x80000000    ; 03bb4: s_or_b32 s43, s4, 0x80000000
    dd 0x8084632c    ; 03bbc: s_sub_co_u32 s4, s44, s99
    dd 0x8a068004    ; 03bc0: s_max_i32 s6, s4, 0
    dd 0xd7600035, 0x02012900    ; 03bc4: v_readlane_b32 s53, v0 /*v256*/, 20
    dd 0x845d9006    ; 03bcc: s_lshl_b32 s93, s6, 16
    dd 0x85de9006    ; 03bd0: s_lshr_b64 s[94:95], s[6:7], 16
    dd 0x85049007    ; 03bd4: s_lshr_b32 s4, s7, 16
    dd 0x8c27ff05, 0x80000000    ; 03bd8: s_or_b32 s39, s5, 0x80000000
    dd 0x8085632d    ; 03be0: s_sub_co_u32 s5, s45, s99
    dd 0x8a068005    ; 03be4: s_max_i32 s6, s5, 0
    dd 0x84059006    ; 03be8: s_lshl_b32 s5, s6, 16
    dd 0x85869006    ; 03bec: s_lshr_b64 s[6:7], s[6:7], 16
    dd 0x8c5fff04, 0x01000000    ; 03bf0: s_or_b32 s95, s4, 0x1000000
    dd 0x8c07ff04, 0x00200000    ; 03bf8: s_or_b32 s7, s4, 0x200000
    dd 0x86049f59    ; 03c00: s_ashr_i32 s4, s89, 31
    dd 0xbee10058    ; 03c04: s_mov_b32 s97, s88
    dd 0xd760000a, 0x02013300    ; 03c08: v_readlane_b32 s10, v0 /*v256*/, 25
    dd 0xd760000b, 0x02013500    ; 03c10: v_readlane_b32 s11, v0 /*v256*/, 26
    dd 0x81290903    ; 03c18: s_add_co_i32 s41, s3, s9
    dd 0xbea80010    ; 03c1c: s_mov_b32 s40, s16
    dd 0xbeaa000c    ; 03c20: s_mov_b32 s42, s12
    dd 0x8b0aff04, 0x0000ffff    ; 03c24: s_and_b32 s10, s4, 0xffff
    dd 0xbe840063    ; 03c2c: s_mov_b32 s4, s99
    dd 0xbe880060    ; 03c30: s_mov_b32 s8, s96
    dd 0xbe890059    ; 03c34: s_mov_b32 s9, s89
    dd 0xbe8b0063    ; 03c38: s_mov_b32 s11, s99
    dd 0x81253503    ; 03c3c: s_add_co_i32 s37, s3, s53
    dd 0xbea40010    ; 03c40: s_mov_b32 s36, s16
    dd 0xbea6000e    ; 03c44: s_mov_b32 s38, s14
    dd 0xbfcb000a    ; 03c48: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x48445c28    ; 03c4c: tensor_load_to_lds s[40:43], s[92:99], s[68:71], s[72:75]
    dd 0x7e000000    ; 03c58: v_nop
    dd 0xbfcb000a    ; 03c5c: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x48440424    ; 03c60: tensor_load_to_lds s[36:39], s[4:11], s[68:71], s[72:75]
    dd 0x7e000000    ; 03c6c: v_nop
    dd 0xbf048902    ; 03c70: s_cmp_lt_i32 s2, 9
    dd 0xd7600036, 0x02012b00    ; 03c74: v_readlane_b32 s54, v0 /*v256*/, 21
    dd 0xd7600037, 0x02012d00    ; 03c7c: v_readlane_b32 s55, v0 /*v256*/, 22
    dd 0xbf860100    ; 03c84: s_set_vgpr_msb 0x100
    dd 0xbfa20364    ; 03c88: s_cbranch_scc1 868
    dd 0xbf048a02    ; 03c8c: s_cmp_lt_i32 s2, 10
    dd 0xbfa20365    ; 03c90: s_cbranch_scc1 869
    dd 0xbf048b02    ; 03c94: s_cmp_lt_i32 s2, 11
    dd 0xbfa20366    ; 03c98: s_cbranch_scc1 870
    dd 0xbf048c02    ; 03c9c: s_cmp_lt_i32 s2, 12
    dd 0xbfa20367    ; 03ca0: s_cbranch_scc1 871
    dd 0xbf048d02    ; 03ca4: s_cmp_lt_i32 s2, 13
    dd 0xbfa20368    ; 03ca8: s_cbranch_scc1 872
    dd 0xbf048e02    ; 03cac: s_cmp_lt_i32 s2, 14
    dd 0xbfa20369    ; 03cb0: s_cbranch_scc1 873
    dd 0xbf078f02    ; 03cb4: s_cmp_lg_u32 s2, 15
    dd 0xbfa10001    ; 03cb8: s_cbranch_scc0 1
    dd 0xbed20065    ; 03cbc: s_mov_b32 s82, s101
    dd 0x80826365    ; 03cc0: s_sub_co_u32 s2, s101, s99
    dd 0x8a038002    ; 03cc4: s_max_i32 s3, s2, 0
    dd 0x85119003    ; 03cc8: s_lshr_b32 s17, s3, 16
    dd 0x8085632c    ; 03ccc: s_sub_co_u32 s5, s44, s99
    dd 0x8086632d    ; 03cd0: s_sub_co_u32 s6, s45, s99
    dd 0x8a028005    ; 03cd4: s_max_i32 s2, s5, 0
    dd 0x85de9002    ; 03cd8: s_lshr_b64 s[94:95], s[2:3], 16
    dd 0xbee10058    ; 03cdc: s_mov_b32 s97, s88
    dd 0xb7a90880    ; 03ce0: s_addk_co_i32 s41, 0x880
    dd 0xbed30065    ; 03ce4: s_mov_b32 s83, s101
    dd 0xbea80010    ; 03ce8: s_mov_b32 s40, s16
    dd 0xbeaa000c    ; 03cec: s_mov_b32 s42, s12
    dd 0x845d9002    ; 03cf0: s_lshl_b32 s93, s2, 16
    dd 0x8c5fff11, 0x01000000    ; 03cf4: s_or_b32 s95, s17, 0x1000000
    dd 0x8a028006    ; 03cfc: s_max_i32 s2, s6, 0
    dd 0x85869002    ; 03d00: s_lshr_b64 s[6:7], s[2:3], 16
    dd 0xb7a50100    ; 03d04: s_addk_co_i32 s37, 0x100
    dd 0xbe840063    ; 03d08: s_mov_b32 s4, s99
    dd 0xbe880060    ; 03d0c: s_mov_b32 s8, s96
    dd 0xbe890059    ; 03d10: s_mov_b32 s9, s89
    dd 0xbe8b0063    ; 03d14: s_mov_b32 s11, s99
    dd 0xbea40010    ; 03d18: s_mov_b32 s36, s16
    dd 0xbea6000e    ; 03d1c: s_mov_b32 s38, s14
    dd 0x84059002    ; 03d20: s_lshl_b32 s5, s2, 16
    dd 0x8c07ff11, 0x00200000    ; 03d24: s_or_b32 s7, s17, 0x200000
    dd 0xbfcb000a    ; 03d2c: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x504c5c28    ; 03d30: tensor_load_to_lds s[40:43], s[92:99], s[76:79], s[80:83]
    dd 0x7e000000    ; 03d3c: v_nop
    dd 0xbfcb000a    ; 03d40: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x504c0424    ; 03d44: tensor_load_to_lds s[36:39], s[4:11], s[76:79], s[80:83]
    dd 0x7e000000    ; 03d50: v_nop
    dd 0xbf860001    ; 03d54: s_set_vgpr_msb 1
    dd 0xd7600031, 0x02013700    ; 03d58: v_readlane_b32 s49, v0 /*v256*/, 27
    dd 0xd7600032, 0x02013900    ; 03d60: v_readlane_b32 s50, v0 /*v256*/, 28
    dd 0xbf860100    ; 03d68: s_set_vgpr_msb 0x100
    dd 0xbf860001    ; 03d6c: s_set_vgpr_msb 1
    dd 0xd7600002, 0x02012300    ; 03d70: v_readlane_b32 s2, v0 /*v256*/, 17
    dd 0xbf046b64    ; 03d78: s_cmp_lt_i32 s100, vcc_hi
    dd 0x98078080    ; 03d7c: s_cselect_b32 s7, 0, 0
    dd 0x98052315    ; 03d80: s_cselect_b32 s5, s21, s35
    dd 0x98060232    ; 03d84: s_cselect_b32 s6, s50, s2
    dd 0x98026b80    ; 03d88: s_cselect_b32 s2, 0, vcc_hi
    dd 0x98042214    ; 03d8c: s_cselect_b32 s4, s20, s34
    dd 0x8b6a2f7e    ; 03d90: s_and_b32 vcc_lo, exec_lo, s47
    dd 0x84028802    ; 03d94: s_lshl_b32 s2, s2, 8
    dd 0xbf870009    ; 03d98: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x81820200    ; 03d9c: s_sub_co_i32 s2, s0, s2
    dd 0xf4129102, 0x04000000    ; 03da0: s_buffer_load_b512 s[68:83], s[4:7], s2 offset:0x0 nv
    dd 0xbf860100    ; 03da8: s_set_vgpr_msb 0x100
    dd 0xbfa3004a    ; 03dac: s_cbranch_vccz 74
    dd 0xbf860004    ; 03db0: s_set_vgpr_msb 4
    dd 0xbfc60006    ; 03db4: s_wait_dscnt 0x6
    dd 0xcc350000, 0x0203f54a, 0xcc3300a2, 0x0202c5c2    ; 03db8: v_wmma_scale_f32_16x16x128_f8f6f4 v[162:169], v[194:209], v[98:113] /*v[354:369]*/, 0, v74, v250
    dd 0xbe890080    ; 03dc8: s_mov_b32 s9, 0
    dd 0x7c831cc1    ; 03dcc: v_cmp_lt_i32_e32 vcc_lo, -1, v142 /*v398*/
    dd 0xd4410002, 0x02031c80    ; 03dd0: v_cmp_lt_i32_e64 s2, 0, v142 /*v398*/
    dd 0xd4410003, 0x02031c81    ; 03dd8: v_cmp_lt_i32_e64 s3, 1, v142 /*v398*/
    dd 0xbfc60002    ; 03de0: s_wait_dscnt 0x2
    dd 0xbf870005    ; 03de4: s_delay_alu instid0(TRANS32_DEP_1)
    dd 0xcc350000, 0x0203f74b, 0xcc3300a2, 0x068ae5d2    ; 03de8: v_wmma_scale_f32_16x16x128_f8f6f4 v[162:169], v[210:225], v[114:129] /*v[370:385]*/, v[162:169], v75, v251
    dd 0xd4410004, 0x02031c82    ; 03df8: v_cmp_lt_i32_e64 s4, 2, v142 /*v398*/
    dd 0xd4410005, 0x02031c83    ; 03e00: v_cmp_lt_i32_e64 s5, 3, v142 /*v398*/
    dd 0xd4410006, 0x02031c84    ; 03e08: v_cmp_lt_i32_e64 s6, 4, v142 /*v398*/
    dd 0xbf860400    ; 03e10: s_set_vgpr_msb 0x400
    dd 0xbf870005    ; 03e14: s_delay_alu instid0(TRANS32_DEP_1)
    dd 0xcc350000, 0x0203f94c, 0xcc3300a2, 0x068ac592    ; 03e18: v_wmma_scale_f32_16x16x128_f8f6f4 v[162:169], v[146:161], v[98:113], v[162:169], v76, v252
    dd 0xbf860004    ; 03e28: s_set_vgpr_msb 4
    dd 0xd4410007, 0x02031c85    ; 03e2c: v_cmp_lt_i32_e64 s7, 5, v142 /*v398*/
    dd 0xd4410008, 0x02031c86    ; 03e34: v_cmp_lt_i32_e64 s8, 6, v142 /*v398*/
    dd 0x8b087e08    ; 03e3c: s_and_b32 s8, s8, exec_lo
    dd 0xbf860400    ; 03e40: s_set_vgpr_msb 0x400
    dd 0xbfc60000    ; 03e44: s_wait_dscnt 0x0
    dd 0xbf8702d5    ; 03e48: s_delay_alu instid0(TRANS32_DEP_1) | instskip(SKIP_4) | instid1(TRANS32_DEP_1)
    dd 0xcc350000, 0x0203fb4d, 0xcc3300a2, 0x068ae582    ; 03e4c: v_wmma_scale_f32_16x16x128_f8f6f4 v[162:169], v[130:145], v[114:129], v[162:169], v77, v253
    dd 0x7e000000    ; 03e5c: v_nop
    dd 0x7e000000    ; 03e60: v_nop
    dd 0x7e000000    ; 03e64: v_nop
    dd 0x7e000000    ; 03e68: v_nop
    dd 0x034544ff, 0xff800000    ; 03e6c: v_cndmask_b32_e32 v162, 0xff800000, v162, vcc_lo
    dd 0xbf870295    ; 03e74: s_delay_alu instid0(TRANS32_DEP_1) | instskip(NEXT) | instid1(TRANS32_DEP_1)
    dd 0xd50100a3, 0x000b46ff, 0xff800000    ; 03e78: v_cndmask_b32_e64 v163, 0xff800000, v163, s2
    dd 0xd50100a4, 0x000f48ff, 0xff800000    ; 03e84: v_cndmask_b32_e64 v164, 0xff800000, v164, s3
    dd 0xd50100a5, 0x00134aff, 0xff800000    ; 03e90: v_cndmask_b32_e64 v165, 0xff800000, v165, s4
    dd 0xd50100a6, 0x00174cff, 0xff800000    ; 03e9c: v_cndmask_b32_e64 v166, 0xff800000, v166, s5
    dd 0xd50100a7, 0x001b4eff, 0xff800000    ; 03ea8: v_cndmask_b32_e64 v167, 0xff800000, v167, s6
    dd 0xd50100a8, 0x001f50ff, 0xff800000    ; 03eb4: v_cndmask_b32_e64 v168, 0xff800000, v168, s7
    dd 0x8b027e09    ; 03ec0: s_and_b32 s2, s9, exec_lo
    dd 0x98028081    ; 03ec4: s_cselect_b32 s2, 1, 0
    dd 0xbf870009    ; 03ec8: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbf078102    ; 03ecc: s_cmp_lg_u32 s2, 1
    dd 0xbfa10008    ; 03ed0: s_cbranch_scc0 8
    dd 0xbfa0004b    ; 03ed4: s_branch 75
    dd 0xbe8900c1    ; 03ed8: s_mov_b32 s9, -1
    dd 0xbe880080    ; 03edc: s_mov_b32 s8, 0
    dd 0x8b027e09    ; 03ee0: s_and_b32 s2, s9, exec_lo
    dd 0x98028081    ; 03ee4: s_cselect_b32 s2, 1, 0
    dd 0xbf870009    ; 03ee8: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbf078102    ; 03eec: s_cmp_lg_u32 s2, 1
    dd 0xbfa20044    ; 03ef0: s_cbranch_scc1 68
    dd 0xbf860004    ; 03ef4: s_set_vgpr_msb 4
    dd 0xbfc60001    ; 03ef8: s_wait_dscnt 0x1
    dd 0xcc3a0000, 0x4203fd42, 0xcc3320a2, 0x0202c5c2    ; 03efc: v_wmma_scale16_f32_16x16x128_f8f6f4 v[162:169], v[194:201], v[98:113] /*v[354:369]*/, 0, v[66:67], v[254:255] matrix_a_fmt:MATRIX_FMT_FP4 matrix_a_scale_fmt:MATRIX_SCALE_FMT_E4M3
    dd 0x91097e08    ; 03f0c: s_and_not1_b32 s9, s8, exec_lo
    dd 0x7c831ec1    ; 03f10: v_cmp_lt_i32_e32 vcc_lo, -1, v143 /*v399*/
    dd 0xd4410002, 0x02031e80    ; 03f14: v_cmp_lt_i32_e64 s2, 0, v143 /*v399*/
    dd 0xd4410003, 0x02031e81    ; 03f1c: v_cmp_lt_i32_e64 s3, 1, v143 /*v399*/
    dd 0xbf870005    ; 03f24: s_delay_alu instid0(TRANS32_DEP_1)
    dd 0xcc3a0000, 0x4202a544, 0xcc3320a2, 0x068ae5ca    ; 03f28: v_wmma_scale16_f32_16x16x128_f8f6f4 v[162:169], v[202:209], v[114:129] /*v[370:385]*/, v[162:169], v[68:69], v[82:83] matrix_a_fmt:MATRIX_FMT_FP4 matrix_a_scale_fmt:MATRIX_SCALE_FMT_E4M3
    dd 0xd4410004, 0x02031e82    ; 03f38: v_cmp_lt_i32_e64 s4, 2, v143 /*v399*/
    dd 0xd4410005, 0x02031e83    ; 03f40: v_cmp_lt_i32_e64 s5, 3, v143 /*v399*/
    dd 0xd4410006, 0x02031e84    ; 03f48: v_cmp_lt_i32_e64 s6, 4, v143 /*v399*/
    dd 0xbf860400    ; 03f50: s_set_vgpr_msb 0x400
    dd 0xbfc60000    ; 03f54: s_wait_dscnt 0x0
    dd 0xbf870005    ; 03f58: s_delay_alu instid0(TRANS32_DEP_1)
    dd 0xcc3a0000, 0x4202a946, 0xcc3320a2, 0x068ac5d2    ; 03f5c: v_wmma_scale16_f32_16x16x128_f8f6f4 v[162:169], v[210:217], v[98:113], v[162:169], v[70:71], v[84:85] matrix_a_fmt:MATRIX_FMT_FP4 matrix_a_scale_fmt:MATRIX_SCALE_FMT_E4M3
    dd 0xbf860004    ; 03f6c: s_set_vgpr_msb 4
    dd 0xd4410007, 0x02031e85    ; 03f70: v_cmp_lt_i32_e64 s7, 5, v143 /*v399*/
    dd 0xd4410008, 0x02031e86    ; 03f78: v_cmp_lt_i32_e64 s8, 6, v143 /*v399*/
    dd 0x8b087e08    ; 03f80: s_and_b32 s8, s8, exec_lo
    dd 0xbf860400    ; 03f84: s_set_vgpr_msb 0x400
    dd 0xbf870005    ; 03f88: s_delay_alu instid0(TRANS32_DEP_1)
    dd 0xcc3a0000, 0x4202ad48, 0xcc3320a2, 0x068ae5da    ; 03f8c: v_wmma_scale16_f32_16x16x128_f8f6f4 v[162:169], v[218:225], v[114:129], v[162:169], v[72:73], v[86:87] matrix_a_fmt:MATRIX_FMT_FP4 matrix_a_scale_fmt:MATRIX_SCALE_FMT_E4M3
    dd 0x8c080809    ; 03f9c: s_or_b32 s8, s9, s8
    dd 0x7e000000    ; 03fa0: v_nop
    dd 0x7e000000    ; 03fa4: v_nop
    dd 0x7e000000    ; 03fa8: v_nop
    dd 0x7e000000    ; 03fac: v_nop
    dd 0xbf870295    ; 03fb0: s_delay_alu instid0(TRANS32_DEP_1) | instskip(NEXT) | instid1(TRANS32_DEP_1)
    dd 0x034544ff, 0xff800000    ; 03fb4: v_cndmask_b32_e32 v162, 0xff800000, v162, vcc_lo
    dd 0xd50100a3, 0x000b46ff, 0xff800000    ; 03fbc: v_cndmask_b32_e64 v163, 0xff800000, v163, s2
    dd 0xd50100a4, 0x000f48ff, 0xff800000    ; 03fc8: v_cndmask_b32_e64 v164, 0xff800000, v164, s3
    dd 0xd50100a5, 0x00134aff, 0xff800000    ; 03fd4: v_cndmask_b32_e64 v165, 0xff800000, v165, s4
    dd 0xd50100a6, 0x00174cff, 0xff800000    ; 03fe0: v_cndmask_b32_e64 v166, 0xff800000, v166, s5
    dd 0xd50100a7, 0x001b4eff, 0xff800000    ; 03fec: v_cndmask_b32_e64 v167, 0xff800000, v167, s6
    dd 0xd50100a8, 0x001f50ff, 0xff800000    ; 03ff8: v_cndmask_b32_e64 v168, 0xff800000, v168, s7
    dd 0xbf860040    ; 04004: s_set_vgpr_msb 64
    dd 0x7f2202ff, 0xff800000    ; 04008: v_mov_b32_e32 v145 /*v401*/, 0xff800000
    dd 0xbe822008    ; 04010: s_and_saveexec_b32 s2, s8
    dd 0xbf864000    ; 04014: s_set_vgpr_msb 0x4000
    dd 0xbf860040    ; 04018: s_set_vgpr_msb 64
    dd 0x7f2203a9    ; 0401c: v_mov_b32_e32 v145 /*v401*/, v169
    dd 0xbf864000    ; 04020: s_set_vgpr_msb 0x4000
    dd 0x8c7e027e    ; 04024: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbf870009    ; 04028: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b027e30    ; 0402c: s_and_b32 s2, s48, exec_lo
    dd 0x980280ff, 0x00000900    ; 04030: s_cselect_b32 s2, 0x900, 0
    dd 0xbf860004    ; 04038: s_set_vgpr_msb 4
    dd 0xbf94ffff    ; 0403c: s_barrier_wait 0xffff
    dd 0x4b531602    ; 04040: v_add_nc_u32_e32 v169, s2, v139 /*v395*/
    dd 0xd655004e, 0x03ff0402, 0x00022800    ; 04044: v_add3_u32 v78, s2, v130 /*v386*/, 0x22800
    dd 0xbf860400    ; 04050: s_set_vgpr_msb 0x400
    dd 0xbf870002    ; 04054: s_delay_alu instid0(VALU_DEP_2)
    dd 0x395552ff, 0x00022000    ; 04058: v_or_b32_e32 v170, 0x22000, v169
    dd 0x4b5752ff, 0x00022200    ; 04060: v_add_nc_u32_e32 v171, 0x22200, v169
    dd 0x395952ff, 0x00022400    ; 04068: v_or_b32_e32 v172, 0x22400, v169
    dd 0x4b5352ff, 0x00022600    ; 04070: v_add_nc_u32_e32 v169, 0x22600, v169
    dd 0xbf880f9f    ; 04078: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc0000, 0x4e00004e    ; 0407c: ds_load_b128 v[78:81], v78
    dd 0xdbfc0000, 0xb20000aa    ; 04084: ds_load_b128 v[178:181], v170
    dd 0xdbfc0000, 0xb60000ab    ; 0408c: ds_load_b128 v[182:185], v171
    dd 0xbf88ff83    ; 04094: s_wait_alu depctr_vm_vsrc(0)
    dd 0xdbfc0000, 0xaa0000ac    ; 04098: ds_load_b128 v[170:173], v172
    dd 0xdbfc0000, 0xae0000a9    ; 040a0: ds_load_b128 v[174:177], v169
    dd 0xbf860040    ; 040a8: s_set_vgpr_msb 64
    dd 0x4a4cba5a    ; 040ac: v_add_nc_u32_e32 v38 /*v294*/, s90, v93
    dd 0xbfc60004    ; 040b0: s_wait_dscnt 0x4
    dd 0xbf88ff83    ; 040b4: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf864000    ; 040b8: s_set_vgpr_msb 0x4000
    dd 0xd62a00a9, 0x05429f4e    ; 040bc: v_max3_num_f32 v169, v78, v79, v80
    dd 0xbf881f9f    ; 040c4: s_wait_alu depctr_va_vdst(1)
    dd 0xbf860041    ; 040c8: s_set_vgpr_msb 0x41
    dd 0xdbf00000, 0x5a000026    ; 040cc: ds_load_tr16_b128 v[90:93] /*v[346:349]*/, v38 /*v294*/
    dd 0xdbf00010, 0x52000026    ; 040d4: ds_load_tr16_b128 v[82:85] /*v[338:341]*/, v38 /*v294*/ offset:16
    dd 0xdbf00020, 0x4a000026    ; 040dc: ds_load_tr16_b128 v[74:77] /*v[330:333]*/, v38 /*v294*/ offset:32
    dd 0xdbf00030, 0x42000026    ; 040e4: ds_load_tr16_b128 v[66:69] /*v[322:325]*/, v38 /*v294*/ offset:48
    dd 0xdbf01100, 0x5e000026    ; 040ec: ds_load_tr16_b128 v[94:97] /*v[350:353]*/, v38 /*v294*/ offset:4352
    dd 0xdbf01110, 0x56000026    ; 040f4: ds_load_tr16_b128 v[86:89] /*v[342:345]*/, v38 /*v294*/ offset:4368
    dd 0xdbf01120, 0x4e000026    ; 040fc: ds_load_tr16_b128 v[78:81] /*v[334:337]*/, v38 /*v294*/ offset:4384
    dd 0xdbf01130, 0x46000026    ; 04104: ds_load_tr16_b128 v[70:73] /*v[326:329]*/, v38 /*v294*/ offset:4400
    dd 0xdbf00040, 0x3a000026    ; 0410c: ds_load_tr16_b128 v[58:61] /*v[314:317]*/, v38 /*v294*/ offset:64
    dd 0xdbf01140, 0x3e000026    ; 04114: ds_load_tr16_b128 v[62:65] /*v[318:321]*/, v38 /*v294*/ offset:4416
    dd 0xdbf00050, 0x32000026    ; 0411c: ds_load_tr16_b128 v[50:53] /*v[306:309]*/, v38 /*v294*/ offset:80
    dd 0xdbf01150, 0x36000026    ; 04124: ds_load_tr16_b128 v[54:57] /*v[310:313]*/, v38 /*v294*/ offset:4432
    dd 0xdbf00060, 0x2a000026    ; 0412c: ds_load_tr16_b128 v[42:45] /*v[298:301]*/, v38 /*v294*/ offset:96
    dd 0xdbf01160, 0x2e000026    ; 04134: ds_load_tr16_b128 v[46:49] /*v[302:305]*/, v38 /*v294*/ offset:4448
    dd 0xbf864101    ; 0413c: s_set_vgpr_msb 0x4101
    dd 0xdbf00070, 0xba000026    ; 04140: ds_load_tr16_b128 v[186:189], v38 /*v294*/ offset:112
    dd 0xdbf01170, 0xbe000026    ; 04148: ds_load_tr16_b128 v[190:193], v38 /*v294*/ offset:4464
    dd 0xdbf02200, 0xe2000026    ; 04150: ds_load_tr16_b128 v[226:229], v38 /*v294*/ offset:8704
    dd 0xdbf03300, 0xe6000026    ; 04158: ds_load_tr16_b128 v[230:233], v38 /*v294*/ offset:13056
    dd 0xdbf02210, 0xea000026    ; 04160: ds_load_tr16_b128 v[234:237], v38 /*v294*/ offset:8720
    dd 0xdbf03310, 0xee000026    ; 04168: ds_load_tr16_b128 v[238:241], v38 /*v294*/ offset:13072
    dd 0xdbf02220, 0xf2000026    ; 04170: ds_load_tr16_b128 v[242:245], v38 /*v294*/ offset:8736
    dd 0xdbf03320, 0xf6000026    ; 04178: ds_load_tr16_b128 v[246:249], v38 /*v294*/ offset:13088
    dd 0xbf860141    ; 04180: s_set_vgpr_msb 0x141
    dd 0xdbf02230, 0x02000026    ; 04184: ds_load_tr16_b128 v[2:5] /*v[258:261]*/, v38 /*v294*/ offset:8752
    dd 0xdbf03330, 0x06000026    ; 0418c: ds_load_tr16_b128 v[6:9] /*v[262:265]*/, v38 /*v294*/ offset:13104
    dd 0xdbf02240, 0x0a000026    ; 04194: ds_load_tr16_b128 v[10:13] /*v[266:269]*/, v38 /*v294*/ offset:8768
    dd 0xdbf03340, 0x0e000026    ; 0419c: ds_load_tr16_b128 v[14:17] /*v[270:273]*/, v38 /*v294*/ offset:13120
    dd 0xdbf02250, 0x12000026    ; 041a4: ds_load_tr16_b128 v[18:21] /*v[274:277]*/, v38 /*v294*/ offset:8784
    dd 0xdbf03350, 0x16000026    ; 041ac: ds_load_tr16_b128 v[22:25] /*v[278:281]*/, v38 /*v294*/ offset:13136
    dd 0xdbf02260, 0x1a000026    ; 041b4: ds_load_tr16_b128 v[26:29] /*v[282:285]*/, v38 /*v294*/ offset:8800
    dd 0xdbf03360, 0x1e000026    ; 041bc: ds_load_tr16_b128 v[30:33] /*v[286:289]*/, v38 /*v294*/ offset:13152
    dd 0xdbf02270, 0x22000026    ; 041c4: ds_load_tr16_b128 v[34:37] /*v[290:293]*/, v38 /*v294*/ offset:8816
    dd 0xbf88ff83    ; 041cc: s_wait_alu depctr_vm_vsrc(0)
    dd 0xdbf03370, 0x26000026    ; 041d0: ds_load_tr16_b128 v[38:41] /*v[294:297]*/, v38 /*v294*/ offset:13168
    dd 0xbf864100    ; 041d8: s_set_vgpr_msb 0x4100
    dd 0x2d52a3a9    ; 041dc: v_max_num_f32_e32 v169, v169, v81
    dd 0xbf860004    ; 041e0: s_set_vgpr_msb 4
    dd 0xbf870001    ; 041e4: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7c3b0da9    ; 041e8: v_cmp_neq_f32_e32 vcc_lo, v169, v134 /*v390*/
    dd 0xbf860400    ; 041ec: s_set_vgpr_msb 0x400
    dd 0xbfa3010b    ; 041f0: s_cbranch_vccz 267
    dd 0xbe8200ff, 0xffff0000    ; 041f4: s_mov_b32 s2, 0xffff0000
    dd 0xbf860040    ; 041fc: s_set_vgpr_msb 64
    dd 0xbfc60023    ; 04200: s_wait_dscnt 0x23
    dd 0xcf15214e, 0x00a90002, 0x9340b296    ; 04204: v_dual_sub_f32 v150 /*v406*/, v78, v169 :: v_dual_bitop2_b32 v147 /*v403*/, s2, v178 bitop3:0x40
    dd 0xbf864000    ; 04210: s_set_vgpr_msb 0x4000
    dd 0x089f534f    ; 04214: v_sub_f32_e32 v79, v79, v169
    dd 0xbe8200ff, 0xffff0000    ; 04218: s_mov_b32 s2, 0xffff0000
    dd 0xbf860040    ; 04220: s_set_vgpr_msb 64
    dd 0xcf452090, 0x00b20002, 0x9540b392    ; 04224: v_dual_lshlrev_b32 v146 /*v402*/, 16, v178 :: v_dual_bitop2_b32 v149 /*v405*/, s2, v179 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 04230: s_mov_b32 s2, 0xffff0000
    dd 0xbf870009    ; 04238: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf452090, 0x00b30002, 0x9740b494    ; 0423c: v_dual_lshlrev_b32 v148 /*v404*/, 16, v179 :: v_dual_bitop2_b32 v151 /*v407*/, s2, v180 bitop3:0x40
    dd 0xbf864001    ; 04248: s_set_vgpr_msb 0x4001
    dd 0x7f644b96    ; 0424c: v_exp_f32_e32 v178, v150 /*v406*/
    dd 0xbe8200ff, 0xffff0000    ; 04250: s_mov_b32 s2, 0xffff0000
    dd 0xbf860140    ; 04258: s_set_vgpr_msb 0x140
    dd 0xcf452090, 0x00b40002, 0x9940b596    ; 0425c: v_dual_lshlrev_b32 v150 /*v406*/, 16, v180 :: v_dual_bitop2_b32 v153 /*v409*/, s2, v181 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 04268: s_mov_b32 s2, 0xffff0000
    dd 0xbfc60022    ; 04270: s_wait_dscnt 0x22
    dd 0xcf452090, 0x00b50002, 0x9b40b798    ; 04274: v_dual_lshlrev_b32 v152 /*v408*/, 16, v181 :: v_dual_bitop2_b32 v155 /*v411*/, s2, v183 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 04280: s_mov_b32 s2, 0xffff0000
    dd 0xbf864000    ; 04288: s_set_vgpr_msb 0x4000
    dd 0xcf452090, 0x00b60002, 0xb540b6b4    ; 0428c: v_dual_lshlrev_b32 v180, 16, v182 :: v_dual_bitop2_b32 v181, s2, v182 bitop3:0x40
    dd 0x7f6c4b4f    ; 04298: v_exp_f32_e32 v182, v79
    dd 0x7e000000    ; 0429c: v_nop
    dd 0x089f5350    ; 042a0: v_sub_f32_e32 v79, v80, v169
    dd 0xbf860041    ; 042a4: s_set_vgpr_msb 0x41
    dd 0xcf145186, 0x00a90190, 0x9000a986    ; 042a8: v_dual_sub_f32 v134 /*v390*/, v134 /*v390*/, v169 :: v_dual_sub_f32 v144 /*v400*/, v144 /*v400*/, v169
    dd 0xbe8200ff, 0xffff0000    ; 042b4: s_mov_b32 s2, 0xffff0000
    dd 0xbf870009    ; 042bc: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf452090, 0x00b70002, 0x9d40b89a    ; 042c0: v_dual_lshlrev_b32 v154 /*v410*/, 16, v183 :: v_dual_bitop2_b32 v157 /*v413*/, s2, v184 bitop3:0x40
    dd 0xbf864100    ; 042cc: s_set_vgpr_msb 0x4100
    dd 0x7ea04b4f    ; 042d0: v_exp_f32_e32 v80, v79
    dd 0x7e000000    ; 042d4: v_nop
    dd 0x089f5351    ; 042d8: v_sub_f32_e32 v79, v81, v169
    dd 0xbf860001    ; 042dc: s_set_vgpr_msb 1
    dd 0x7e9c4b86    ; 042e0: v_exp_f32_e32 v78, v134 /*v390*/
    dd 0xbe8200ff, 0xffff0000    ; 042e4: s_mov_b32 s2, 0xffff0000
    dd 0xbf860140    ; 042ec: s_set_vgpr_msb 0x140
    dd 0xcf452090, 0x00b80002, 0x9f40b99c    ; 042f0: v_dual_lshlrev_b32 v156 /*v412*/, 16, v184 :: v_dual_bitop2_b32 v159 /*v415*/, s2, v185 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 042fc: s_mov_b32 s2, 0xffff0000
    dd 0xbfc60021    ; 04304: s_wait_dscnt 0x21
    dd 0xcf452090, 0x00b90002, 0xa140ab9e    ; 04308: v_dual_lshlrev_b32 v158 /*v414*/, 16, v185 :: v_dual_bitop2_b32 v161 /*v417*/, s2, v171 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 04314: s_mov_b32 s2, 0xffff0000
    dd 0xbf864000    ; 0431c: s_set_vgpr_msb 0x4000
    dd 0xcf452090, 0x00aa0002, 0xb940aab8    ; 04320: v_dual_lshlrev_b32 v184, 16, v170 :: v_dual_bitop2_b32 v185, s2, v170 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 0432c: s_mov_b32 s2, 0xffff0000
    dd 0xbf860040    ; 04334: s_set_vgpr_msb 64
    dd 0xcf452090, 0x00ab0002, 0xa340ada0    ; 04338: v_dual_lshlrev_b32 v160 /*v416*/, 16, v171 :: v_dual_bitop2_b32 v163 /*v419*/, s2, v173 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 04344: s_mov_b32 s2, 0xffff0000
    dd 0xbf864000    ; 0434c: s_set_vgpr_msb 0x4000
    dd 0xcf452090, 0x00ac0002, 0xab40acaa    ; 04350: v_dual_lshlrev_b32 v170, 16, v172 :: v_dual_bitop2_b32 v171, s2, v172 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 0435c: s_mov_b32 s2, 0xffff0000
    dd 0xbf860040    ; 04364: s_set_vgpr_msb 64
    dd 0xbfc60020    ; 04368: s_wait_dscnt 0x20
    dd 0xcf452090, 0x00ad0002, 0xa540afa2    ; 0436c: v_dual_lshlrev_b32 v162 /*v418*/, 16, v173 :: v_dual_bitop2_b32 v165 /*v421*/, s2, v175 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 04378: s_mov_b32 s2, 0xffff0000
    dd 0xbf864000    ; 04380: s_set_vgpr_msb 0x4000
    dd 0xcf452090, 0x00ae0002, 0xad40aeac    ; 04384: v_dual_lshlrev_b32 v172, 16, v174 :: v_dual_bitop2_b32 v173, s2, v174 bitop3:0x40
    dd 0x7f5c4b4f    ; 04390: v_exp_f32_e32 v174, v79
    dd 0xbe8200ff, 0xffff0000    ; 04394: s_mov_b32 s2, 0xffff0000
    dd 0xbf860041    ; 0439c: s_set_vgpr_msb 0x41
    dd 0xcf452090, 0x00af0002, 0xa740b0a4    ; 043a0: v_dual_lshlrev_b32 v164 /*v420*/, 16, v175 :: v_dual_bitop2_b32 v167 /*v423*/, s2, v176 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 043ac: s_mov_b32 s2, 0xffff0000
    dd 0xbf870009    ; 043b4: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf452090, 0x00b00002, 0xa940b1a6    ; 043b8: v_dual_lshlrev_b32 v166 /*v422*/, 16, v176 :: v_dual_bitop2_b32 v169 /*v425*/, s2, v177 bitop3:0x40
    dd 0xc8e29d83, 0x83a96290    ; 043c4: v_dual_mul_f32 v131 /*v387*/, v131 /*v387*/, v78 :: v_dual_lshlrev_b32 v168 /*v424*/, 16, v177
    dd 0x7f0c4b90    ; 043cc: v_exp_f32_e32 v134 /*v390*/, v144 /*v400*/
    dd 0xbf864100    ; 043d0: s_set_vgpr_msb 0x4100
    dd 0xcc284020, 0x0a029d20    ; 043d4: v_pk_mul_f32 v[32:33], v[32:33], v[78:79] op_sel_hi:[1,0]
    dd 0xcc28401e, 0x0a029d1e    ; 043dc: v_pk_mul_f32 v[30:31], v[30:31], v[78:79] op_sel_hi:[1,0]
    dd 0xcc28401c, 0x0a029d1c    ; 043e4: v_pk_mul_f32 v[28:29], v[28:29], v[78:79] op_sel_hi:[1,0]
    dd 0xcc28401a, 0x0a029d1a    ; 043ec: v_pk_mul_f32 v[26:27], v[26:27], v[78:79] op_sel_hi:[1,0]
    dd 0xcc284018, 0x0a029d18    ; 043f4: v_pk_mul_f32 v[24:25], v[24:25], v[78:79] op_sel_hi:[1,0]
    dd 0xcc284016, 0x0a029d16    ; 043fc: v_pk_mul_f32 v[22:23], v[22:23], v[78:79] op_sel_hi:[1,0]
    dd 0xcc284014, 0x0a029d14    ; 04404: v_pk_mul_f32 v[20:21], v[20:21], v[78:79] op_sel_hi:[1,0]
    dd 0xcc284012, 0x0a029d12    ; 0440c: v_pk_mul_f32 v[18:19], v[18:19], v[78:79] op_sel_hi:[1,0]
    dd 0xcc284010, 0x0a029d10    ; 04414: v_pk_mul_f32 v[16:17], v[16:17], v[78:79] op_sel_hi:[1,0]
    dd 0xcc28400e, 0x0a029d0e    ; 0441c: v_pk_mul_f32 v[14:15], v[14:15], v[78:79] op_sel_hi:[1,0]
    dd 0xcc28400c, 0x0a029d0c    ; 04424: v_pk_mul_f32 v[12:13], v[12:13], v[78:79] op_sel_hi:[1,0]
    dd 0xcc28400a, 0x0a029d0a    ; 0442c: v_pk_mul_f32 v[10:11], v[10:11], v[78:79] op_sel_hi:[1,0]
    dd 0xcc284008, 0x0a029d08    ; 04434: v_pk_mul_f32 v[8:9], v[8:9], v[78:79] op_sel_hi:[1,0]
    dd 0xcc284006, 0x0a029d06    ; 0443c: v_pk_mul_f32 v[6:7], v[6:7], v[78:79] op_sel_hi:[1,0]
    dd 0xcc284004, 0x0a029d04    ; 04444: v_pk_mul_f32 v[4:5], v[4:5], v[78:79] op_sel_hi:[1,0]
    dd 0xcc284002, 0x0a029d02    ; 0444c: v_pk_mul_f32 v[2:3], v[2:3], v[78:79] op_sel_hi:[1,0]
    dd 0xcc284040, 0x0a029d40    ; 04454: v_pk_mul_f32 v[64:65], v[64:65], v[78:79] op_sel_hi:[1,0]
    dd 0xcc28403e, 0x0a029d3e    ; 0445c: v_pk_mul_f32 v[62:63], v[62:63], v[78:79] op_sel_hi:[1,0]
    dd 0xcc28403c, 0x0a029d3c    ; 04464: v_pk_mul_f32 v[60:61], v[60:61], v[78:79] op_sel_hi:[1,0]
    dd 0xcc28403a, 0x0a029d3a    ; 0446c: v_pk_mul_f32 v[58:59], v[58:59], v[78:79] op_sel_hi:[1,0]
    dd 0xcc284038, 0x0a029d38    ; 04474: v_pk_mul_f32 v[56:57], v[56:57], v[78:79] op_sel_hi:[1,0]
    dd 0xcc284036, 0x0a029d36    ; 0447c: v_pk_mul_f32 v[54:55], v[54:55], v[78:79] op_sel_hi:[1,0]
    dd 0xcc284034, 0x0a029d34    ; 04484: v_pk_mul_f32 v[52:53], v[52:53], v[78:79] op_sel_hi:[1,0]
    dd 0xcc284032, 0x0a029d32    ; 0448c: v_pk_mul_f32 v[50:51], v[50:51], v[78:79] op_sel_hi:[1,0]
    dd 0xcc284030, 0x0a029d30    ; 04494: v_pk_mul_f32 v[48:49], v[48:49], v[78:79] op_sel_hi:[1,0]
    dd 0xcc28402e, 0x0a029d2e    ; 0449c: v_pk_mul_f32 v[46:47], v[46:47], v[78:79] op_sel_hi:[1,0]
    dd 0xcc28402c, 0x0a029d2c    ; 044a4: v_pk_mul_f32 v[44:45], v[44:45], v[78:79] op_sel_hi:[1,0]
    dd 0xcc28402a, 0x0a029d2a    ; 044ac: v_pk_mul_f32 v[42:43], v[42:43], v[78:79] op_sel_hi:[1,0]
    dd 0xcc284028, 0x0a029d28    ; 044b4: v_pk_mul_f32 v[40:41], v[40:41], v[78:79] op_sel_hi:[1,0]
    dd 0xcc284026, 0x0a029d26    ; 044bc: v_pk_mul_f32 v[38:39], v[38:39], v[78:79] op_sel_hi:[1,0]
    dd 0xcc284024, 0x0a029d24    ; 044c4: v_pk_mul_f32 v[36:37], v[36:37], v[78:79] op_sel_hi:[1,0]
    dd 0xcc284022, 0x0a029d22    ; 044cc: v_pk_mul_f32 v[34:35], v[34:35], v[78:79] op_sel_hi:[1,0]
    dd 0xbf860004    ; 044d4: s_set_vgpr_msb 4
    dd 0xcc28404e, 0x120325b2    ; 044d8: v_pk_mul_f32 v[78:79], v[178:179], v[146:147] /*v[402:403]*/ op_sel_hi:[0,1]
    dd 0xcc2840b0, 0x120329b2    ; 044e0: v_pk_mul_f32 v[176:177], v[178:179], v[148:149] /*v[404:405]*/ op_sel_hi:[0,1]
    dd 0xbf860444    ; 044e8: s_set_vgpr_msb 0x444
    dd 0xcc284092, 0x12032db2    ; 044ec: v_pk_mul_f32 v[146:147] /*v[402:403]*/, v[178:179], v[150:151] /*v[406:407]*/ op_sel_hi:[0,1]
    dd 0xcc284094, 0x120331b2    ; 044f4: v_pk_mul_f32 v[148:149] /*v[404:405]*/, v[178:179], v[152:153] /*v[408:409]*/ op_sel_hi:[0,1]
    dd 0xbf864440    ; 044fc: s_set_vgpr_msb 0x4440
    dd 0xcc284096, 0x120369b6    ; 04500: v_pk_mul_f32 v[150:151] /*v[406:407]*/, v[182:183], v[180:181] op_sel_hi:[0,1]
    dd 0xbf864044    ; 04508: s_set_vgpr_msb 0x4044
    dd 0xcc284098, 0x120335b6    ; 0450c: v_pk_mul_f32 v[152:153] /*v[408:409]*/, v[182:183], v[154:155] /*v[410:411]*/ op_sel_hi:[0,1]
    dd 0xcc28409a, 0x120339b6    ; 04514: v_pk_mul_f32 v[154:155] /*v[410:411]*/, v[182:183], v[156:157] /*v[412:413]*/ op_sel_hi:[0,1]
    dd 0xcc28409c, 0x12033db6    ; 0451c: v_pk_mul_f32 v[156:157] /*v[412:413]*/, v[182:183], v[158:159] /*v[414:415]*/ op_sel_hi:[0,1]
    dd 0xbf864440    ; 04524: s_set_vgpr_msb 0x4440
    dd 0xcc28409e, 0x12037150    ; 04528: v_pk_mul_f32 v[158:159] /*v[414:415]*/, v[80:81], v[184:185] op_sel_hi:[0,1]
    dd 0xbf864044    ; 04530: s_set_vgpr_msb 0x4044
    dd 0xcc2840a0, 0x12034150    ; 04534: v_pk_mul_f32 v[160:161] /*v[416:417]*/, v[80:81], v[160:161] /*v[416:417]*/ op_sel_hi:[0,1]
    dd 0xbf864440    ; 0453c: s_set_vgpr_msb 0x4440
    dd 0xcc2840aa, 0x12035550    ; 04540: v_pk_mul_f32 v[170:171] /*v[426:427]*/, v[80:81], v[170:171] op_sel_hi:[0,1]
    dd 0xbf864004    ; 04548: s_set_vgpr_msb 0x4004
    dd 0xcc284050, 0x12034550    ; 0454c: v_pk_mul_f32 v[80:81], v[80:81], v[162:163] /*v[418:419]*/ op_sel_hi:[0,1]
    dd 0xbf860440    ; 04554: s_set_vgpr_msb 0x440
    dd 0xcc2840a2, 0x120359ae    ; 04558: v_pk_mul_f32 v[162:163] /*v[418:419]*/, v[174:175], v[172:173] op_sel_hi:[0,1]
    dd 0xbf864044    ; 04560: s_set_vgpr_msb 0x4044
    dd 0xcc2840a4, 0x120349ae    ; 04564: v_pk_mul_f32 v[164:165] /*v[420:421]*/, v[174:175], v[164:165] /*v[420:421]*/ op_sel_hi:[0,1]
    dd 0xcc2840a6, 0x12034dae    ; 0456c: v_pk_mul_f32 v[166:167] /*v[422:423]*/, v[174:175], v[166:167] /*v[422:423]*/ op_sel_hi:[0,1]
    dd 0xcc2840a8, 0x120351ae    ; 04574: v_pk_mul_f32 v[168:169] /*v[424:425]*/, v[174:175], v[168:169] /*v[424:425]*/ op_sel_hi:[0,1]
    dd 0xbf864445    ; 0457c: s_set_vgpr_msb 0x4445
    dd 0x110b0d85    ; 04580: v_mul_f32_e32 v133 /*v389*/, v133 /*v389*/, v134 /*v390*/
    dd 0xbf864500    ; 04584: s_set_vgpr_msb 0x4500
    dd 0xd76d00b2, 0x02029f4e    ; 04588: v_cvt_pk_bf16_f32 v178, v78, v79
    dd 0xd76d00b3, 0x020363b0    ; 04590: v_cvt_pk_bf16_f32 v179, v176, v177
    dd 0xbf860005    ; 04598: s_set_vgpr_msb 5
    dd 0xd76d00b4, 0x02032792    ; 0459c: v_cvt_pk_bf16_f32 v180, v146 /*v402*/, v147 /*v403*/
    dd 0xd76d00b5, 0x02032b94    ; 045a4: v_cvt_pk_bf16_f32 v181, v148 /*v404*/, v149 /*v405*/
    dd 0xd76d00b6, 0x02032f96    ; 045ac: v_cvt_pk_bf16_f32 v182, v150 /*v406*/, v151 /*v407*/
    dd 0xd76d00b7, 0x02033398    ; 045b4: v_cvt_pk_bf16_f32 v183, v152 /*v408*/, v153 /*v409*/
    dd 0xd76d00b8, 0x0203379a    ; 045bc: v_cvt_pk_bf16_f32 v184, v154 /*v410*/, v155 /*v411*/
    dd 0xd76d00b9, 0x02033b9c    ; 045c4: v_cvt_pk_bf16_f32 v185, v156 /*v412*/, v157 /*v413*/
    dd 0xd76d00aa, 0x02033f9e    ; 045cc: v_cvt_pk_bf16_f32 v170, v158 /*v414*/, v159 /*v415*/
    dd 0xd76d00ab, 0x020343a0    ; 045d4: v_cvt_pk_bf16_f32 v171, v160 /*v416*/, v161 /*v417*/
    dd 0xd76d00ac, 0x020357aa    ; 045dc: v_cvt_pk_bf16_f32 v172, v170 /*v426*/, v171 /*v427*/
    dd 0xbf860500    ; 045e4: s_set_vgpr_msb 0x500
    dd 0xd76d00ad, 0x0202a350    ; 045e8: v_cvt_pk_bf16_f32 v173, v80, v81
    dd 0xbf860005    ; 045f0: s_set_vgpr_msb 5
    dd 0xd76d00ae, 0x020347a2    ; 045f4: v_cvt_pk_bf16_f32 v174, v162 /*v418*/, v163 /*v419*/
    dd 0xd76d00af, 0x02034ba4    ; 045fc: v_cvt_pk_bf16_f32 v175, v164 /*v420*/, v165 /*v421*/
    dd 0xd76d00b0, 0x02034fa6    ; 04604: v_cvt_pk_bf16_f32 v176, v166 /*v422*/, v167 /*v423*/
    dd 0xd76d00b1, 0x020353a8    ; 0460c: v_cvt_pk_bf16_f32 v177, v168 /*v424*/, v169 /*v425*/
    dd 0xbf860540    ; 04614: s_set_vgpr_msb 0x540
    dd 0x7f0c03a9    ; 04618: v_mov_b32_e32 v134 /*v390*/, v169
    dd 0xbf864000    ; 0461c: s_set_vgpr_msb 0x4000
    dd 0xbf860001    ; 04620: s_set_vgpr_msb 1
    dd 0xbfc6001b    ; 04624: s_wait_dscnt 0x1b
    dd 0xcc620022, 0x1c8b655a    ; 04628: v_wmma_f32_16x16x32_bf16 v[34:41], v[90:97] /*v[346:353]*/, v[178:185], v[34:41]
    dd 0xbfc60000    ; 04630: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 04634: s_barrier_signal -1
    dd 0xcc62002a, 0x1cab6552    ; 04638: v_wmma_f32_16x16x32_bf16 v[42:49], v[82:89] /*v[338:345]*/, v[178:185], v[42:49]
    dd 0xcc620032, 0x1ccb654a    ; 04640: v_wmma_f32_16x16x32_bf16 v[50:57], v[74:81] /*v[330:337]*/, v[178:185], v[50:57]
    dd 0xcc62003a, 0x1ceb6542    ; 04648: v_wmma_f32_16x16x32_bf16 v[58:65], v[66:73] /*v[322:329]*/, v[178:185], v[58:65]
    dd 0xcc620002, 0x1c0b653a    ; 04650: v_wmma_f32_16x16x32_bf16 v[2:9], v[58:65] /*v[314:321]*/, v[178:185], v[2:9]
    dd 0xcc62000a, 0x1c2b6532    ; 04658: v_wmma_f32_16x16x32_bf16 v[10:17], v[50:57] /*v[306:313]*/, v[178:185], v[10:17]
    dd 0xcc620012, 0x1c4b652a    ; 04660: v_wmma_f32_16x16x32_bf16 v[18:25], v[42:49] /*v[298:305]*/, v[178:185], v[18:25]
    dd 0xbf860100    ; 04668: s_set_vgpr_msb 0x100
    dd 0xcc62001a, 0x1c6b65ba    ; 0466c: v_wmma_f32_16x16x32_bf16 v[26:33], v[186:193], v[178:185], v[26:33]
    dd 0xcc620022, 0x1c8b55e2    ; 04674: v_wmma_f32_16x16x32_bf16 v[34:41], v[226:233], v[170:177], v[34:41]
    dd 0xcc62002a, 0x1cab55ea    ; 0467c: v_wmma_f32_16x16x32_bf16 v[42:49], v[234:241], v[170:177], v[42:49]
    dd 0xcc620032, 0x1ccb55f2    ; 04684: v_wmma_f32_16x16x32_bf16 v[50:57], v[242:249], v[170:177], v[50:57]
    dd 0xbf860001    ; 0468c: s_set_vgpr_msb 1
    dd 0xcc62003a, 0x1ceb5502    ; 04690: v_wmma_f32_16x16x32_bf16 v[58:65], v[2:9] /*v[258:265]*/, v[170:177], v[58:65]
    dd 0xcc620002, 0x1c0b550a    ; 04698: v_wmma_f32_16x16x32_bf16 v[2:9], v[10:17] /*v[266:273]*/, v[170:177], v[2:9]
    dd 0xcc62000a, 0x1c2b5512    ; 046a0: v_wmma_f32_16x16x32_bf16 v[10:17], v[18:25] /*v[274:281]*/, v[170:177], v[10:17]
    dd 0xcc620012, 0x1c4b551a    ; 046a8: v_wmma_f32_16x16x32_bf16 v[18:25], v[26:33] /*v[282:289]*/, v[170:177], v[18:25]
    dd 0xcc62001a, 0x1c6b5522    ; 046b0: v_wmma_f32_16x16x32_bf16 v[26:33], v[34:41] /*v[290:297]*/, v[170:177], v[26:33]
    dd 0xbf860100    ; 046b8: s_set_vgpr_msb 0x100
    dd 0xd62a00a9, 0x069347a2    ; 046bc: v_max3_num_f32 v169, v162, v163, v164
    dd 0x7e000000    ; 046c4: v_nop
    dd 0x7e000000    ; 046c8: v_nop
    dd 0x7e000000    ; 046cc: v_nop
    dd 0xd62a00aa, 0x06a34fa6    ; 046d0: v_max3_num_f32 v170, v166, v167, v168
    dd 0xbe8300c1    ; 046d8: s_mov_b32 s3, -1
    dd 0x2d534ba9    ; 046dc: v_max_num_f32_e32 v169, v169, v165
    dd 0xbf860004    ; 046e0: s_set_vgpr_msb 4
    dd 0xbf870002    ; 046e4: s_delay_alu instid0(VALU_DEP_2)
    dd 0x2d5523aa    ; 046e8: v_max_num_f32_e32 v170, v170, v145 /*v401*/
    dd 0xbf860410    ; 046ec: s_set_vgpr_msb 0x410
    dd 0xbf870091    ; 046f0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd62a00a9, 0x03ff55a9, 0xff7fffff    ; 046f4: v_max3_num_f32 v169, v169, v170, 0xff7fffff
    dd 0xd67300aa, 0x028121a9    ; 04700: v_permlane_xor_b32 v170, v169, 16, 32
    dd 0xbf870091    ; 04708: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2d5355a9    ; 0470c: v_max_num_f32_e32 v169, v169, v170
    dd 0xcf0d3001, 0x00a94001, 0xa986a9aa    ; 04710: v_dual_mul_f32 v170, s1, v169 :: v_dual_fma_f32 v169, s1, v169, -v134 /*v390*/
    dd 0xbf861001    ; 0471c: s_set_vgpr_msb 0x1001
    dd 0xbf870111    ; 04720: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x2d555586    ; 04724: v_max_num_f32_e32 v170, v134 /*v390*/, v170
    dd 0x7c2d52ff, 0x41000000    ; 04728: v_cmp_ge_f32_e32 vcc_lo, 0x41000000, v169
    dd 0xbf067e6a    ; 04730: s_cmp_eq_u32 vcc_lo, exec_lo
    dd 0x986a80c1    ; 04734: s_cselect_b32 vcc_lo, -1, 0
    dd 0x8b022f7e    ; 04738: s_and_b32 s2, exec_lo, s47
    dd 0xbf860144    ; 0473c: s_set_vgpr_msb 0x144
    dd 0x03210daa    ; 04740: v_cndmask_b32_e32 v144 /*v400*/, v170, v134 /*v390*/, vcc_lo
    dd 0xbeea0002    ; 04744: s_mov_b32 vcc_lo, s2
    dd 0xbf864410    ; 04748: s_set_vgpr_msb 0x4410
    dd 0xbf870001    ; 0474c: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd61300a2, 0x864003a2    ; 04750: v_fma_f32 v162, v162, s1, -v144 /*v400*/
    dd 0xd61300a3, 0x864003a3    ; 04758: v_fma_f32 v163, v163, s1, -v144 /*v400*/
    dd 0xd61300a4, 0x864003a4    ; 04760: v_fma_f32 v164, v164, s1, -v144 /*v400*/
    dd 0xd61300a5, 0x864003a5    ; 04768: v_fma_f32 v165, v165, s1, -v144 /*v400*/
    dd 0xd61300a6, 0x864003a6    ; 04770: v_fma_f32 v166, v166, s1, -v144 /*v400*/
    dd 0x7f804ba2    ; 04778: v_exp_f32_e32 v192, v162
    dd 0x7e000000    ; 0477c: v_nop
    dd 0xd61300a2, 0x864003a7    ; 04780: v_fma_f32 v162, v167, s1, -v144 /*v400*/
    dd 0x7f824ba3    ; 04788: v_exp_f32_e32 v193, v163
    dd 0x7e000000    ; 0478c: v_nop
    dd 0xd61300a3, 0x864003a8    ; 04790: v_fma_f32 v163, v168, s1, -v144 /*v400*/
    dd 0xbf861040    ; 04798: s_set_vgpr_msb 0x1040
    dd 0x7ea44ba4    ; 0479c: v_exp_f32_e32 v82 /*v338*/, v164
    dd 0x7e000000    ; 047a0: v_nop
    dd 0xbf864011    ; 047a4: s_set_vgpr_msb 0x4011
    dd 0xd61300a4, 0x86400391    ; 047a8: v_fma_f32 v164, v145 /*v401*/, s1, -v144 /*v400*/
    dd 0xbf861140    ; 047b0: s_set_vgpr_msb 0x1140
    dd 0x7ea64ba5    ; 047b4: v_exp_f32_e32 v83 /*v339*/, v165
    dd 0x7ea84ba6    ; 047b8: v_exp_f32_e32 v84 /*v340*/, v166
    dd 0x7eaa4ba2    ; 047bc: v_exp_f32_e32 v85 /*v341*/, v162
    dd 0x7e000000    ; 047c0: v_nop
    dd 0xbf864000    ; 047c4: s_set_vgpr_msb 0x4000
    dd 0x074583c0    ; 047c8: v_add_f32_e32 v162, v192, v193
    dd 0xbf860040    ; 047cc: s_set_vgpr_msb 64
    dd 0x7eac4ba3    ; 047d0: v_exp_f32_e32 v86 /*v342*/, v163
    dd 0x7e000000    ; 047d4: v_nop
    dd 0xbf864005    ; 047d8: s_set_vgpr_msb 0x4005
    dd 0x0746a752    ; 047dc: v_add_f32_e32 v163, v82 /*v338*/, v83 /*v339*/
    dd 0xbf860540    ; 047e0: s_set_vgpr_msb 0x540
    dd 0x7eae4ba4    ; 047e4: v_exp_f32_e32 v87 /*v343*/, v164
    dd 0x7e000000    ; 047e8: v_nop
    dd 0xbf864005    ; 047ec: s_set_vgpr_msb 0x4005
    dd 0x0748ab54    ; 047f0: v_add_f32_e32 v164, v84 /*v340*/, v85 /*v341*/
    dd 0xbf860500    ; 047f4: s_set_vgpr_msb 0x500
    dd 0x074547a2    ; 047f8: v_add_f32_e32 v162, v162, v163
    dd 0xbf860005    ; 047fc: s_set_vgpr_msb 5
    dd 0xbf870005    ; 04800: s_delay_alu instid0(TRANS32_DEP_1)
    dd 0x0746af56    ; 04804: v_add_f32_e32 v163, v86 /*v342*/, v87 /*v343*/
    dd 0xbf860500    ; 04808: s_set_vgpr_msb 0x500
    dd 0xbf870091    ; 0480c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x074747a4    ; 04810: v_add_f32_e32 v163, v164, v163
    dd 0x075347a2    ; 04814: v_add_f32_e32 v169, v162, v163
    dd 0xbf870001    ; 04818: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd67300aa, 0x028121a9    ; 0481c: v_permlane_xor_b32 v170, v169, 16, 32
    dd 0xbfa30048    ; 04824: s_cbranch_vccz 72
    dd 0xd6a9004e, 0x020295c2    ; 04828: v_cvt_scale_pk8_bf16_fp8 v[78:81], v[194:195], v74
    dd 0xd6a900e6, 0x020295c4    ; 04830: v_cvt_scale_pk8_bf16_fp8 v[230:233], v[196:197], v74
    dd 0xd6a920ac, 0x020295c6    ; 04838: v_cvt_scale_pk8_bf16_fp8 v[172:175], v[198:199], v74 scale_sel:4
    dd 0xd6a920b0, 0x020295c8    ; 04840: v_cvt_scale_pk8_bf16_fp8 v[176:179], v[200:201], v74 scale_sel:4
    dd 0xd6a910f2, 0x020295ca    ; 04848: v_cvt_scale_pk8_bf16_fp8 v[242:245], v[202:203], v74 scale_sel:2
    dd 0xd6a910f6, 0x020295cc    ; 04850: v_cvt_scale_pk8_bf16_fp8 v[246:249], v[204:205], v74 scale_sel:2
    dd 0xd6a930b4, 0x020295ce    ; 04858: v_cvt_scale_pk8_bf16_fp8 v[180:183], v[206:207], v74 scale_sel:6
    dd 0xd6a930b8, 0x020295d0    ; 04860: v_cvt_scale_pk8_bf16_fp8 v[184:187], v[208:209], v74 scale_sel:6
    dd 0xbf860040    ; 04868: s_set_vgpr_msb 64
    dd 0xd6a9000a, 0x020297d2    ; 0486c: v_cvt_scale_pk8_bf16_fp8 v[10:13] /*v[266:269]*/, v[210:211], v75
    dd 0xd6a90016, 0x020297d4    ; 04874: v_cvt_scale_pk8_bf16_fp8 v[22:25] /*v[278:281]*/, v[212:213], v75
    dd 0xbf864000    ; 0487c: s_set_vgpr_msb 0x4000
    dd 0xd6a920bc, 0x020297d6    ; 04880: v_cvt_scale_pk8_bf16_fp8 v[188:191], v[214:215], v75 scale_sel:4
    dd 0xd6a920e2, 0x020297d8    ; 04888: v_cvt_scale_pk8_bf16_fp8 v[226:229], v[216:217], v75 scale_sel:4
    dd 0xbf860040    ; 04890: s_set_vgpr_msb 64
    dd 0xd6a9101a, 0x020297da    ; 04894: v_cvt_scale_pk8_bf16_fp8 v[26:29] /*v[282:285]*/, v[218:219], v75 scale_sel:2
    dd 0xbf88ff83    ; 0489c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd6a91026, 0x020297dc    ; 048a0: v_cvt_scale_pk8_bf16_fp8 v[38:41] /*v[294:297]*/, v[220:221], v75 scale_sel:2
    dd 0xbf864000    ; 048a8: s_set_vgpr_msb 0x4000
    dd 0xd6a930ea, 0x020297de    ; 048ac: v_cvt_scale_pk8_bf16_fp8 v[234:237], v[222:223], v75 scale_sel:6
    dd 0xd6a930ee, 0x020297e0    ; 048b4: v_cvt_scale_pk8_bf16_fp8 v[238:241], v[224:225], v75 scale_sel:6
    dd 0xbf860040    ; 048bc: s_set_vgpr_msb 64
    dd 0xd6a90032, 0x02029992    ; 048c0: v_cvt_scale_pk8_bf16_fp8 v[50:53] /*v[306:309]*/, v[146:147], v76
    dd 0xd6a90036, 0x02029994    ; 048c8: v_cvt_scale_pk8_bf16_fp8 v[54:57] /*v[310:313]*/, v[148:149], v76
    dd 0xd6a92002, 0x02029996    ; 048d0: v_cvt_scale_pk8_bf16_fp8 v[2:5] /*v[258:261]*/, v[150:151], v76 scale_sel:4
    dd 0xd6a92006, 0x02029998    ; 048d8: v_cvt_scale_pk8_bf16_fp8 v[6:9] /*v[262:265]*/, v[152:153], v76 scale_sel:4
    dd 0xd6a9103a, 0x0202999a    ; 048e0: v_cvt_scale_pk8_bf16_fp8 v[58:61] /*v[314:317]*/, v[154:155], v76 scale_sel:2
    dd 0xd6a9103e, 0x0202999c    ; 048e8: v_cvt_scale_pk8_bf16_fp8 v[62:65] /*v[318:321]*/, v[156:157], v76 scale_sel:2
    dd 0xd6a9300e, 0x0202999e    ; 048f0: v_cvt_scale_pk8_bf16_fp8 v[14:17] /*v[270:273]*/, v[158:159], v76 scale_sel:6
    dd 0xd6a93012, 0x020299a0    ; 048f8: v_cvt_scale_pk8_bf16_fp8 v[18:21] /*v[274:277]*/, v[160:161], v76 scale_sel:6
    dd 0xd6a90042, 0x02029b82    ; 04900: v_cvt_scale_pk8_bf16_fp8 v[66:69] /*v[322:325]*/, v[130:131], v77
    dd 0xd6a90046, 0x02029b84    ; 04908: v_cvt_scale_pk8_bf16_fp8 v[70:73] /*v[326:329]*/, v[132:133], v77
    dd 0xd6a9201e, 0x02029b86    ; 04910: v_cvt_scale_pk8_bf16_fp8 v[30:33] /*v[286:289]*/, v[134:135], v77 scale_sel:4
    dd 0xd6a92022, 0x02029b88    ; 04918: v_cvt_scale_pk8_bf16_fp8 v[34:37] /*v[290:293]*/, v[136:137], v77 scale_sel:4
    dd 0xd6a9104a, 0x02029b8a    ; 04920: v_cvt_scale_pk8_bf16_fp8 v[74:77] /*v[330:333]*/, v[138:139], v77 scale_sel:2
    dd 0xd6a9104e, 0x02029b8c    ; 04928: v_cvt_scale_pk8_bf16_fp8 v[78:81] /*v[334:337]*/, v[140:141], v77 scale_sel:2
    dd 0xd6a9302a, 0x02029b8e    ; 04930: v_cvt_scale_pk8_bf16_fp8 v[42:45] /*v[298:301]*/, v[142:143], v77 scale_sel:6
    dd 0xd6a9302e, 0x02029b90    ; 04938: v_cvt_scale_pk8_bf16_fp8 v[46:49] /*v[302:305]*/, v[144:145], v77 scale_sel:6
    dd 0xbe830080    ; 04940: s_mov_b32 s3, 0
    dd 0xbf864000    ; 04944: s_set_vgpr_msb 0x4000
    dd 0x8b027e03    ; 04948: s_and_b32 s2, s3, exec_lo
    dd 0x98028081    ; 0494c: s_cselect_b32 s2, 1, 0
    dd 0xbf870009    ; 04950: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbf078102    ; 04954: s_cmp_lg_u32 s2, 1
    dd 0xbfa1f809    ; 04958: s_cbranch_scc0 63497
    dd 0xbe8200c0    ; 0495c: s_mov_b32 s2, 64
    dd 0xb0030050    ; 04960: s_movk_i32 s3, 0x50
    dd 0xb00400c0    ; 04964: s_movk_i32 s4, 0xc0
    dd 0xb00500d0    ; 04968: s_movk_i32 s5, 0xd0
    dd 0xb0074440    ; 0496c: s_movk_i32 s7, 0x4440
    dd 0xb0064450    ; 04970: s_movk_i32 s6, 0x4450
    dd 0xb00844c0    ; 04974: s_movk_i32 s8, 0x44c0
    dd 0xb00a44d0    ; 04978: s_movk_i32 s10, 0x44d0
    dd 0xbe8900ff, 0x00008840    ; 0497c: s_mov_b32 s9, 0x8840
    dd 0xbe8b00ff, 0x00008850    ; 04984: s_mov_b32 s11, 0x8850
    dd 0xbea400ff, 0x000088c0    ; 0498c: s_mov_b32 s36, 0x88c0
    dd 0xbe9100ff, 0x000088d0    ; 04994: s_mov_b32 s17, 0x88d0
    dd 0xbea500ff, 0x0000cc40    ; 0499c: s_mov_b32 s37, 0xcc40
    dd 0xbea700ff, 0x0000cc50    ; 049a4: s_mov_b32 s39, 0xcc50
    dd 0xbea600ff, 0x0000ccc0    ; 049ac: s_mov_b32 s38, 0xccc0
    dd 0xbea800ff, 0x0000ccd0    ; 049b4: s_mov_b32 s40, 0xccd0
    dd 0x7f840361    ; 049bc: v_mov_b32_e32 v194, v97
    dd 0xbfa0f9f7    ; 049c0: s_branch 63991
    dd 0xbec40065    ; 049c4: s_mov_b32 s68, s101
    dd 0xbf048202    ; 049c8: s_cmp_lt_i32 s2, 2
    dd 0xbfa1fc5c    ; 049cc: s_cbranch_scc0 64604
    dd 0xbec50065    ; 049d0: s_mov_b32 s69, s101
    dd 0xbf048302    ; 049d4: s_cmp_lt_i32 s2, 3
    dd 0xbfa1fc5b    ; 049d8: s_cbranch_scc0 64603
    dd 0xbec60065    ; 049dc: s_mov_b32 s70, s101
    dd 0xbf048402    ; 049e0: s_cmp_lt_i32 s2, 4
    dd 0xbfa1fc5a    ; 049e4: s_cbranch_scc0 64602
    dd 0xbec70065    ; 049e8: s_mov_b32 s71, s101
    dd 0xbf048502    ; 049ec: s_cmp_lt_i32 s2, 5
    dd 0xbfa1fc59    ; 049f0: s_cbranch_scc0 64601
    dd 0xbec80065    ; 049f4: s_mov_b32 s72, s101
    dd 0xbf048602    ; 049f8: s_cmp_lt_i32 s2, 6
    dd 0xbfa1fc58    ; 049fc: s_cbranch_scc0 64600
    dd 0xbec90065    ; 04a00: s_mov_b32 s73, s101
    dd 0xbf048702    ; 04a04: s_cmp_lt_i32 s2, 7
    dd 0xbfa1fc57    ; 04a08: s_cbranch_scc0 64599
    dd 0xbeca0065    ; 04a0c: s_mov_b32 s74, s101
    dd 0xbf048802    ; 04a10: s_cmp_lt_i32 s2, 8
    dd 0xbfa2fc56    ; 04a14: s_cbranch_scc1 64598
    dd 0xbfa0fc56    ; 04a18: s_branch 64598
    dd 0xbecc0065    ; 04a1c: s_mov_b32 s76, s101
    dd 0xbf048a02    ; 04a20: s_cmp_lt_i32 s2, 10
    dd 0xbfa1fc9b    ; 04a24: s_cbranch_scc0 64667
    dd 0xbecd0065    ; 04a28: s_mov_b32 s77, s101
    dd 0xbf048b02    ; 04a2c: s_cmp_lt_i32 s2, 11
    dd 0xbfa1fc9a    ; 04a30: s_cbranch_scc0 64666
    dd 0xbece0065    ; 04a34: s_mov_b32 s78, s101
    dd 0xbf048c02    ; 04a38: s_cmp_lt_i32 s2, 12
    dd 0xbfa1fc99    ; 04a3c: s_cbranch_scc0 64665
    dd 0xbecf0065    ; 04a40: s_mov_b32 s79, s101
    dd 0xbf048d02    ; 04a44: s_cmp_lt_i32 s2, 13
    dd 0xbfa1fc98    ; 04a48: s_cbranch_scc0 64664
    dd 0xbed00065    ; 04a4c: s_mov_b32 s80, s101
    dd 0xbf048e02    ; 04a50: s_cmp_lt_i32 s2, 14
    dd 0xbfa1fc97    ; 04a54: s_cbranch_scc0 64663
    dd 0xbed10065    ; 04a58: s_mov_b32 s81, s101
    dd 0xbf078f02    ; 04a5c: s_cmp_lg_u32 s2, 15
    dd 0xbfa2fc96    ; 04a60: s_cbranch_scc1 64662
    dd 0xbfa0fc96    ; 04a64: s_branch 64662
    dd 0xbfa6000b    ; 04a68: s_cbranch_execnz 11
    dd 0xbfa0005f    ; 04a6c: s_branch 95
    dd 0xbf860001    ; 04a70: s_set_vgpr_msb 1
    dd 0xd760005e, 0x02013b00    ; 04a74: v_readlane_b32 s94, v0 /*v256*/, 29
    dd 0x7ea43a5a    ; 04a7c: v_mov_b64_e32 v[82:83], s[90:91]
    dd 0xd760005f, 0x02013d00    ; 04a80: v_readlane_b32 s95, v0 /*v256*/, 30
    dd 0xd7600061, 0x02013f00    ; 04a88: v_readlane_b32 s97, v0 /*v256*/, 31
    dd 0xbf860100    ; 04a90: s_set_vgpr_msb 0x100
    dd 0xbfa00055    ; 04a94: s_branch 85
    dd 0xbedb0080    ; 04a98: s_mov_b32 s91, 0
    dd 0xbf88ff83    ; 04a9c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf860011    ; 04aa0: s_set_vgpr_msb 17
    dd 0xd60b0002, 0x0629ff88, 0x00000088    ; 04aa4: v_mad_u32_u24 v2, v136 /*v392*/, 0x88, v138 /*v394*/
    dd 0xbea4005b    ; 04ab0: s_mov_b32 s36, s91
    dd 0xbea5005b    ; 04ab4: s_mov_b32 s37, s91
    dd 0xbea6005b    ; 04ab8: s_mov_b32 s38, s91
    dd 0xbea7005b    ; 04abc: s_mov_b32 s39, s91
    dd 0xbea8005b    ; 04ac0: s_mov_b32 s40, s91
    dd 0xbea9005b    ; 04ac4: s_mov_b32 s41, s91
    dd 0xbeaa005b    ; 04ac8: s_mov_b32 s42, s91
    dd 0xbeab005b    ; 04acc: s_mov_b32 s43, s91
    dd 0xbeac005b    ; 04ad0: s_mov_b32 s44, s91
    dd 0xbead005b    ; 04ad4: s_mov_b32 s45, s91
    dd 0xbeae005b    ; 04ad8: s_mov_b32 s46, s91
    dd 0xbeaf005b    ; 04adc: s_mov_b32 s47, s91
    dd 0xbeb0005b    ; 04ae0: s_mov_b32 s48, s91
    dd 0xbeb1005b    ; 04ae4: s_mov_b32 s49, s91
    dd 0xbeb2005b    ; 04ae8: s_mov_b32 s50, s91
    dd 0xbeb3005b    ; 04aec: s_mov_b32 s51, s91
    dd 0xbeb4005b    ; 04af0: s_mov_b32 s52, s91
    dd 0xbeb5005b    ; 04af4: s_mov_b32 s53, s91
    dd 0xbeb6005b    ; 04af8: s_mov_b32 s54, s91
    dd 0xbeb7005b    ; 04afc: s_mov_b32 s55, s91
    dd 0xbeb8005b    ; 04b00: s_mov_b32 s56, s91
    dd 0xbeb9005b    ; 04b04: s_mov_b32 s57, s91
    dd 0xbeba005b    ; 04b08: s_mov_b32 s58, s91
    dd 0xbebb005b    ; 04b0c: s_mov_b32 s59, s91
    dd 0xbebc005b    ; 04b10: s_mov_b32 s60, s91
    dd 0xbebd005b    ; 04b14: s_mov_b32 s61, s91
    dd 0xbebe005b    ; 04b18: s_mov_b32 s62, s91
    dd 0xbebf005b    ; 04b1c: s_mov_b32 s63, s91
    dd 0xbec0005b    ; 04b20: s_mov_b32 s64, s91
    dd 0xbec1005b    ; 04b24: s_mov_b32 s65, s91
    dd 0xbec2005b    ; 04b28: s_mov_b32 s66, s91
    dd 0xbec3005b    ; 04b2c: s_mov_b32 s67, s91
    dd 0x7e443a24    ; 04b30: v_mov_b64_e32 v[34:35], s[36:37]
    dd 0x7e483a26    ; 04b34: v_mov_b64_e32 v[36:37], s[38:39]
    dd 0x7e4c3a28    ; 04b38: v_mov_b64_e32 v[38:39], s[40:41]
    dd 0x7e503a2a    ; 04b3c: v_mov_b64_e32 v[40:41], s[42:43]
    dd 0x7e543a2c    ; 04b40: v_mov_b64_e32 v[42:43], s[44:45]
    dd 0x7e583a2e    ; 04b44: v_mov_b64_e32 v[44:45], s[46:47]
    dd 0x7e5c3a30    ; 04b48: v_mov_b64_e32 v[46:47], s[48:49]
    dd 0x7e603a32    ; 04b4c: v_mov_b64_e32 v[48:49], s[50:51]
    dd 0x7e643a34    ; 04b50: v_mov_b64_e32 v[50:51], s[52:53]
    dd 0x7e683a36    ; 04b54: v_mov_b64_e32 v[52:53], s[54:55]
    dd 0x7e6c3a38    ; 04b58: v_mov_b64_e32 v[54:55], s[56:57]
    dd 0x7e703a3a    ; 04b5c: v_mov_b64_e32 v[56:57], s[58:59]
    dd 0x7e743a3c    ; 04b60: v_mov_b64_e32 v[58:59], s[60:61]
    dd 0x7e783a3e    ; 04b64: v_mov_b64_e32 v[60:61], s[62:63]
    dd 0x7e7c3a40    ; 04b68: v_mov_b64_e32 v[62:63], s[64:65]
    dd 0x7e803a42    ; 04b6c: v_mov_b64_e32 v[64:65], s[66:67]
    dd 0x7ea43a5a    ; 04b70: v_mov_b64_e32 v[82:83], s[90:91]
    dd 0xd647005d, 0x02060589    ; 04b74: v_add_lshl_u32 v93, v137 /*v393*/, v2, 1
    dd 0xbf861100    ; 04b7c: s_set_vgpr_msb 0x1100
    dd 0x7e043b22    ; 04b80: v_mov_b64_e32 v[2:3], v[34:35]
    dd 0x7e083b24    ; 04b84: v_mov_b64_e32 v[4:5], v[36:37]
    dd 0x7e0c3b26    ; 04b88: v_mov_b64_e32 v[6:7], v[38:39]
    dd 0x7e103b28    ; 04b8c: v_mov_b64_e32 v[8:9], v[40:41]
    dd 0x7e143b2a    ; 04b90: v_mov_b64_e32 v[10:11], v[42:43]
    dd 0x7e183b2c    ; 04b94: v_mov_b64_e32 v[12:13], v[44:45]
    dd 0x7e1c3b2e    ; 04b98: v_mov_b64_e32 v[14:15], v[46:47]
    dd 0x7e203b30    ; 04b9c: v_mov_b64_e32 v[16:17], v[48:49]
    dd 0x7e243b32    ; 04ba0: v_mov_b64_e32 v[18:19], v[50:51]
    dd 0x7e283b34    ; 04ba4: v_mov_b64_e32 v[20:21], v[52:53]
    dd 0x7e2c3b36    ; 04ba8: v_mov_b64_e32 v[22:23], v[54:55]
    dd 0x7e303b38    ; 04bac: v_mov_b64_e32 v[24:25], v[56:57]
    dd 0x7e343b3a    ; 04bb0: v_mov_b64_e32 v[26:27], v[58:59]
    dd 0x7e383b3c    ; 04bb4: v_mov_b64_e32 v[28:29], v[60:61]
    dd 0x7e3c3b3e    ; 04bb8: v_mov_b64_e32 v[30:31], v[62:63]
    dd 0x7e403b40    ; 04bbc: v_mov_b64_e32 v[32:33], v[64:65]
    dd 0xbf860041    ; 04bc0: s_set_vgpr_msb 0x41
    dd 0xcf208187, 0x00000080, 0x83000085    ; 04bc4: v_dual_mov_b32 v133 /*v389*/, v135 /*v391*/ :: v_dual_mov_b32 v131 /*v387*/, 0
    dd 0xbe8000ff, 0xff7fffff    ; 04bd0: s_mov_b32 s0, 0xff7fffff
    dd 0xbf864140    ; 04bd8: s_set_vgpr_msb 0x4140
    dd 0xcf208160, 0x00000000, 0x86000090    ; 04bdc: v_dual_mov_b32 v144 /*v400*/, v96 :: v_dual_mov_b32 v134 /*v390*/, s0
    dd 0xbf864000    ; 04be8: s_set_vgpr_msb 0x4000
    dd 0xbf0d8061    ; 04bec: s_bitcmp1_b32 s97, 0
    dd 0xbf94ffff    ; 04bf0: s_barrier_wait 0xffff
    dd 0x9800ff80, 0x00000900    ; 04bf4: s_cselect_b32 s0, 0, 0x900
    dd 0xbf870009    ; 04bfc: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf410000, 0x00580000, 0x42005a46    ; 04c00: v_dual_add_nc_u32 v70, s0, v88 :: v_dual_add_nc_u32 v66, s0, v90
    dd 0xbf880f87    ; 04c0c: s_wait_alu depctr_va_vdst(0) depctr_vm_vsrc(1)
    dd 0xdbfc0000, 0x4a000046    ; 04c10: ds_load_b128 v[74:77], v70
    dd 0xdbfc0000, 0xd2000042    ; 04c18: ds_load_b128 v[210:213], v66
    dd 0xdbfc0200, 0x4e000046    ; 04c20: ds_load_b128 v[78:81], v70 offset:512
    dd 0xbf88ff87    ; 04c28: s_wait_alu depctr_vm_vsrc(1)
    dd 0xdbfc0400, 0x42000046    ; 04c2c: ds_load_b128 v[66:69], v70 offset:1024
    dd 0xbf88ff83    ; 04c34: s_wait_alu depctr_vm_vsrc(0)
    dd 0xdbfc0600, 0x46000046    ; 04c38: ds_load_b128 v[70:73], v70 offset:1536
    dd 0x4b2cbb52    ; 04c40: v_add_nc_u32_e32 v150, v82, v93
    dd 0xbfc60003    ; 04c44: s_wait_dscnt 0x3
    dd 0xd62a005a, 0x0753a7d2    ; 04c48: v_max3_num_f32 v90, v210, v211, v212
    dd 0xbf881f9f    ; 04c50: s_wait_alu depctr_va_vdst(1)
    dd 0xdbf00000, 0xca000096    ; 04c54: ds_load_tr16_b128 v[202:205], v150
    dd 0xdbf00010, 0xc2000096    ; 04c5c: ds_load_tr16_b128 v[194:197], v150 offset:16
    dd 0xdbf00020, 0xba000096    ; 04c64: ds_load_tr16_b128 v[186:189], v150 offset:32
    dd 0xdbf00030, 0xb2000096    ; 04c6c: ds_load_tr16_b128 v[178:181], v150 offset:48
    dd 0xdbf01100, 0xce000096    ; 04c74: ds_load_tr16_b128 v[206:209], v150 offset:4352
    dd 0xdbf01110, 0xc6000096    ; 04c7c: ds_load_tr16_b128 v[198:201], v150 offset:4368
    dd 0xdbf01120, 0xbe000096    ; 04c84: ds_load_tr16_b128 v[190:193], v150 offset:4384
    dd 0xdbf01130, 0xb6000096    ; 04c8c: ds_load_tr16_b128 v[182:185], v150 offset:4400
    dd 0xdbf00040, 0xaa000096    ; 04c94: ds_load_tr16_b128 v[170:173], v150 offset:64
    dd 0xdbf01140, 0xae000096    ; 04c9c: ds_load_tr16_b128 v[174:177], v150 offset:4416
    dd 0xdbf00050, 0xa2000096    ; 04ca4: ds_load_tr16_b128 v[162:165], v150 offset:80
    dd 0xdbf01150, 0xa6000096    ; 04cac: ds_load_tr16_b128 v[166:169], v150 offset:4432
    dd 0xdbf00060, 0x9a000096    ; 04cb4: ds_load_tr16_b128 v[154:157], v150 offset:96
    dd 0xdbf01160, 0x9e000096    ; 04cbc: ds_load_tr16_b128 v[158:161], v150 offset:4448
    dd 0xdbf00070, 0x52000096    ; 04cc4: ds_load_tr16_b128 v[82:85], v150 offset:112
    dd 0xdbf01170, 0x56000096    ; 04ccc: ds_load_tr16_b128 v[86:89], v150 offset:4464
    dd 0x2dadab5a    ; 04cd4: v_max_num_f32_e32 v214, v90, v213
    dd 0xbf880f9f    ; 04cd8: s_wait_alu depctr_va_vdst(0)
    dd 0xdbf02200, 0x5a000096    ; 04cdc: ds_load_tr16_b128 v[90:93], v150 offset:8704
    dd 0xdbf03300, 0x5e000096    ; 04ce4: ds_load_tr16_b128 v[94:97], v150 offset:13056
    dd 0xdbf02210, 0x62000096    ; 04cec: ds_load_tr16_b128 v[98:101], v150 offset:8720
    dd 0xdbf03310, 0x66000096    ; 04cf4: ds_load_tr16_b128 v[102:105], v150 offset:13072
    dd 0xdbf02220, 0x6a000096    ; 04cfc: ds_load_tr16_b128 v[106:109], v150 offset:8736
    dd 0xdbf03320, 0x6e000096    ; 04d04: ds_load_tr16_b128 v[110:113], v150 offset:13088
    dd 0xdbf02230, 0x72000096    ; 04d0c: ds_load_tr16_b128 v[114:117], v150 offset:8752
    dd 0xdbf03330, 0x76000096    ; 04d14: ds_load_tr16_b128 v[118:121], v150 offset:13104
    dd 0xdbf02240, 0x7a000096    ; 04d1c: ds_load_tr16_b128 v[122:125], v150 offset:8768
    dd 0xdbf03340, 0x7e000096    ; 04d24: ds_load_tr16_b128 v[126:129], v150 offset:13120
    dd 0xdbf02250, 0x82000096    ; 04d2c: ds_load_tr16_b128 v[130:133], v150 offset:8784
    dd 0xdbf03350, 0x86000096    ; 04d34: ds_load_tr16_b128 v[134:137], v150 offset:13136
    dd 0xdbf02260, 0x8a000096    ; 04d3c: ds_load_tr16_b128 v[138:141], v150 offset:8800
    dd 0xdbf03360, 0x8e000096    ; 04d44: ds_load_tr16_b128 v[142:145], v150 offset:13152
    dd 0xdbf02270, 0x92000096    ; 04d4c: ds_load_tr16_b128 v[146:149], v150 offset:8816
    dd 0xbf88ff83    ; 04d54: s_wait_alu depctr_vm_vsrc(0)
    dd 0xdbf03370, 0x96000096    ; 04d58: ds_load_tr16_b128 v[150:153], v150 offset:13168
    dd 0xbf860004    ; 04d60: s_set_vgpr_msb 4
    dd 0x7c3b0dd6    ; 04d64: v_cmp_neq_f32_e32 vcc_lo, v214, v134 /*v390*/
    dd 0xbf860400    ; 04d68: s_set_vgpr_msb 0x400
    dd 0xbfa300ed    ; 04d6c: s_cbranch_vccz 237
    dd 0xbf860001    ; 04d70: s_set_vgpr_msb 1
    dd 0xc94bad86, 0xd7dbad90    ; 04d74: v_dual_sub_f32 v215, v134 /*v390*/, v214 :: v_dual_sub_f32 v218, v144 /*v400*/, v214
    dd 0xbe8000ff, 0xffff0000    ; 04d7c: s_mov_b32 s0, 0xffff0000
    dd 0xbf860100    ; 04d84: s_set_vgpr_msb 0x100
    dd 0xcf1521d2, 0x00d60000, 0xdb404bd2    ; 04d88: v_dual_sub_f32 v210, v210, v214 :: v_dual_bitop2_b32 v219, s0, v75 bitop3:0x40
    dd 0xbe8000ff, 0xffff0000    ; 04d94: s_mov_b32 s0, 0xffff0000
    dd 0xbf8704d9    ; 04d9c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_4) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x004a0000, 0xd9404ad8    ; 04da0: v_dual_lshlrev_b32 v216, 16, v74 :: v_dual_bitop2_b32 v217, s0, v74 bitop3:0x40
    dd 0x7e944bd7    ; 04dac: v_exp_f32_e32 v74, v215
    dd 0x31bc9a90    ; 04db0: v_lshlrev_b32_e32 v222, 16, v77
    dd 0x7fae4bda    ; 04db4: v_exp_f32_e32 v215, v218
    dd 0xbe8000ff, 0xffff0000    ; 04db8: s_mov_b32 s0, 0xffff0000
    dd 0xcf452090, 0x004b0000, 0xdd404cda    ; 04dc0: v_dual_lshlrev_b32 v218, 16, v75 :: v_dual_bitop2_b32 v221, s0, v76 bitop3:0x40
    dd 0xc963add3, 0x4bdc9890    ; 04dcc: v_dual_sub_f32 v75, v211, v214 :: v_dual_lshlrev_b32 v220, 16, v76
    dd 0x37be9aff, 0xffff0000    ; 04dd4: v_and_b32_e32 v223, 0xffff0000, v77
    dd 0xbe8000ff, 0xffff0000    ; 04ddc: s_mov_b32 s0, 0xffff0000
    dd 0xbfc60022    ; 04de4: s_wait_dscnt 0x22
    dd 0xcf452090, 0x004e0000, 0x4d404e4c    ; 04de8: v_dual_lshlrev_b32 v76, 16, v78 :: v_dual_bitop2_b32 v77, s0, v78 bitop3:0x40
    dd 0x7e9c4b4b    ; 04df4: v_exp_f32_e32 v78, v75
    dd 0xbe8000ff, 0xffff0000    ; 04df8: s_mov_b32 s0, 0xffff0000
    dd 0xbfc60021    ; 04e00: s_wait_dscnt 0x21
    dd 0xcf1521d4, 0x00d60000, 0xe740434b    ; 04e04: v_dual_sub_f32 v75, v212, v214 :: v_dual_bitop2_b32 v231, s0, v67 bitop3:0x40
    dd 0xbe8000ff, 0xffff0000    ; 04e10: s_mov_b32 s0, 0xffff0000
    dd 0xbf8704c9    ; 04e18: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_3) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x00430000, 0xe94044e6    ; 04e1c: v_dual_lshlrev_b32 v230, 16, v67 :: v_dual_bitop2_b32 v233, s0, v68 bitop3:0x40
    dd 0xc963add5, 0x43ea8a90    ; 04e28: v_dual_sub_f32 v67, v213, v214 :: v_dual_lshlrev_b32 v234, 16, v69
    dd 0x7fa44bd2    ; 04e30: v_exp_f32_e32 v210, v210
    dd 0xbe8000ff, 0xffff0000    ; 04e34: s_mov_b32 s0, 0xffff0000
    dd 0xcf452090, 0x00500000, 0xe34050e2    ; 04e3c: v_dual_lshlrev_b32 v226, 16, v80 :: v_dual_bitop2_b32 v227, s0, v80 bitop3:0x40
    dd 0xbe8000ff, 0xffff0000    ; 04e48: s_mov_b32 s0, 0xffff0000
    dd 0xbf8704a9    ; 04e50: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x00510000, 0xe54051e4    ; 04e54: v_dual_lshlrev_b32 v228, 16, v81 :: v_dual_bitop2_b32 v229, s0, v81 bitop3:0x40
    dd 0xbe8000ff, 0xffff0000    ; 04e60: s_mov_b32 s0, 0xffff0000
    dd 0xcf452090, 0x00420000, 0x51404250    ; 04e68: v_dual_lshlrev_b32 v80, 16, v66 :: v_dual_bitop2_b32 v81, s0, v66 bitop3:0x40
    dd 0x7e844b4b    ; 04e74: v_exp_f32_e32 v66, v75
    dd 0xbe8000ff, 0xffff0000    ; 04e78: s_mov_b32 s0, 0xffff0000
    dd 0xbf870009    ; 04e80: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf452090, 0x00440000, 0xeb4045e8    ; 04e84: v_dual_lshlrev_b32 v232, 16, v68 :: v_dual_bitop2_b32 v235, s0, v69 bitop3:0x40
    dd 0xbe8000ff, 0xffff0000    ; 04e90: s_mov_b32 s0, 0xffff0000
    dd 0xbfc60020    ; 04e98: s_wait_dscnt 0x20
    dd 0xcf452090, 0x00460000, 0x45404644    ; 04e9c: v_dual_lshlrev_b32 v68, 16, v70 :: v_dual_bitop2_b32 v69, s0, v70 bitop3:0x40
    dd 0x7e8c4b43    ; 04ea8: v_exp_f32_e32 v70, v67
    dd 0xbe8000ff, 0xffff0000    ; 04eac: s_mov_b32 s0, 0xffff0000
    dd 0xbf8704a9    ; 04eb4: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x004f0000, 0xe1404fe0    ; 04eb8: v_dual_lshlrev_b32 v224, 16, v79 :: v_dual_bitop2_b32 v225, s0, v79 bitop3:0x40
    dd 0xbe8000ff, 0xffff0000    ; 04ec4: s_mov_b32 s0, 0xffff0000
    dd 0xcf452090, 0x00470000, 0xd54047d4    ; 04ecc: v_dual_lshlrev_b32 v212, 16, v71 :: v_dual_bitop2_b32 v213, s0, v71 bitop3:0x40
    dd 0xbe8000ff, 0xffff0000    ; 04ed8: s_mov_b32 s0, 0xffff0000
    dd 0xbf8704a9    ; 04ee0: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x00480000, 0xed4048ec    ; 04ee4: v_dual_lshlrev_b32 v236, 16, v72 :: v_dual_bitop2_b32 v237, s0, v72 bitop3:0x40
    dd 0xbe8000ff, 0xffff0000    ; 04ef0: s_mov_b32 s0, 0xffff0000
    dd 0xcf452090, 0x00490000, 0xef4049ee    ; 04ef8: v_dual_lshlrev_b32 v238, 16, v73 :: v_dual_bitop2_b32 v239, s0, v73 bitop3:0x40
    dd 0xcc284048, 0x1203b1d2    ; 04f04: v_pk_mul_f32 v[72:73], v[210:211], v[216:217] op_sel_hi:[0,1]
    dd 0xcc2840d8, 0x1203b5d2    ; 04f0c: v_pk_mul_f32 v[216:217], v[210:211], v[218:219] op_sel_hi:[0,1]
    dd 0xcc2840da, 0x1203b9d2    ; 04f14: v_pk_mul_f32 v[218:219], v[210:211], v[220:221] op_sel_hi:[0,1]
    dd 0xcc2840d2, 0x1203bdd2    ; 04f1c: v_pk_mul_f32 v[210:211], v[210:211], v[222:223] op_sel_hi:[0,1]
    dd 0xcc2840dc, 0x1202994e    ; 04f24: v_pk_mul_f32 v[220:221], v[78:79], v[76:77] op_sel_hi:[0,1]
    dd 0xcc2840de, 0x1203c14e    ; 04f2c: v_pk_mul_f32 v[222:223], v[78:79], v[224:225] op_sel_hi:[0,1]
    dd 0xcc2840e0, 0x1203c54e    ; 04f34: v_pk_mul_f32 v[224:225], v[78:79], v[226:227] op_sel_hi:[0,1]
    dd 0xcc2840e2, 0x1203c94e    ; 04f3c: v_pk_mul_f32 v[226:227], v[78:79], v[228:229] op_sel_hi:[0,1]
    dd 0xcc2840e4, 0x1202a142    ; 04f44: v_pk_mul_f32 v[228:229], v[66:67], v[80:81] op_sel_hi:[0,1]
    dd 0xcc2840e6, 0x1203cd42    ; 04f4c: v_pk_mul_f32 v[230:231], v[66:67], v[230:231] op_sel_hi:[0,1]
    dd 0xcc2840e8, 0x1203d142    ; 04f54: v_pk_mul_f32 v[232:233], v[66:67], v[232:233] op_sel_hi:[0,1]
    dd 0xcc2840ea, 0x1203d542    ; 04f5c: v_pk_mul_f32 v[234:235], v[66:67], v[234:235] op_sel_hi:[0,1]
    dd 0xcc2840f0, 0x12028946    ; 04f64: v_pk_mul_f32 v[240:241], v[70:71], v[68:69] op_sel_hi:[0,1]
    dd 0xcc2840d4, 0x1203a946    ; 04f6c: v_pk_mul_f32 v[212:213], v[70:71], v[212:213] op_sel_hi:[0,1]
    dd 0xcc2840ec, 0x1203d946    ; 04f74: v_pk_mul_f32 v[236:237], v[70:71], v[236:237] op_sel_hi:[0,1]
    dd 0xcc2840ee, 0x1203dd46    ; 04f7c: v_pk_mul_f32 v[238:239], v[70:71], v[238:239] op_sel_hi:[0,1]
    dd 0xcc284020, 0x0a029520    ; 04f84: v_pk_mul_f32 v[32:33], v[32:33], v[74:75] op_sel_hi:[1,0]
    dd 0xcc28401e, 0x0a02951e    ; 04f8c: v_pk_mul_f32 v[30:31], v[30:31], v[74:75] op_sel_hi:[1,0]
    dd 0xcc28401c, 0x0a02951c    ; 04f94: v_pk_mul_f32 v[28:29], v[28:29], v[74:75] op_sel_hi:[1,0]
    dd 0xcc28401a, 0x0a02951a    ; 04f9c: v_pk_mul_f32 v[26:27], v[26:27], v[74:75] op_sel_hi:[1,0]
    dd 0xcc284018, 0x0a029518    ; 04fa4: v_pk_mul_f32 v[24:25], v[24:25], v[74:75] op_sel_hi:[1,0]
    dd 0xcc284016, 0x0a029516    ; 04fac: v_pk_mul_f32 v[22:23], v[22:23], v[74:75] op_sel_hi:[1,0]
    dd 0xcc284014, 0x0a029514    ; 04fb4: v_pk_mul_f32 v[20:21], v[20:21], v[74:75] op_sel_hi:[1,0]
    dd 0xcc284012, 0x0a029512    ; 04fbc: v_pk_mul_f32 v[18:19], v[18:19], v[74:75] op_sel_hi:[1,0]
    dd 0xcc284010, 0x0a029510    ; 04fc4: v_pk_mul_f32 v[16:17], v[16:17], v[74:75] op_sel_hi:[1,0]
    dd 0xcc28400e, 0x0a02950e    ; 04fcc: v_pk_mul_f32 v[14:15], v[14:15], v[74:75] op_sel_hi:[1,0]
    dd 0xcc28400c, 0x0a02950c    ; 04fd4: v_pk_mul_f32 v[12:13], v[12:13], v[74:75] op_sel_hi:[1,0]
    dd 0xcc28400a, 0x0a02950a    ; 04fdc: v_pk_mul_f32 v[10:11], v[10:11], v[74:75] op_sel_hi:[1,0]
    dd 0xcc284008, 0x0a029508    ; 04fe4: v_pk_mul_f32 v[8:9], v[8:9], v[74:75] op_sel_hi:[1,0]
    dd 0xcc284006, 0x0a029506    ; 04fec: v_pk_mul_f32 v[6:7], v[6:7], v[74:75] op_sel_hi:[1,0]
    dd 0xcc284004, 0x0a029504    ; 04ff4: v_pk_mul_f32 v[4:5], v[4:5], v[74:75] op_sel_hi:[1,0]
    dd 0xcc284002, 0x0a029502    ; 04ffc: v_pk_mul_f32 v[2:3], v[2:3], v[74:75] op_sel_hi:[1,0]
    dd 0xcc284040, 0x0a029540    ; 05004: v_pk_mul_f32 v[64:65], v[64:65], v[74:75] op_sel_hi:[1,0]
    dd 0xcc28403e, 0x0a02953e    ; 0500c: v_pk_mul_f32 v[62:63], v[62:63], v[74:75] op_sel_hi:[1,0]
    dd 0xcc28403c, 0x0a02953c    ; 05014: v_pk_mul_f32 v[60:61], v[60:61], v[74:75] op_sel_hi:[1,0]
    dd 0xcc28403a, 0x0a02953a    ; 0501c: v_pk_mul_f32 v[58:59], v[58:59], v[74:75] op_sel_hi:[1,0]
    dd 0xcc284038, 0x0a029538    ; 05024: v_pk_mul_f32 v[56:57], v[56:57], v[74:75] op_sel_hi:[1,0]
    dd 0xcc284036, 0x0a029536    ; 0502c: v_pk_mul_f32 v[54:55], v[54:55], v[74:75] op_sel_hi:[1,0]
    dd 0xcc284034, 0x0a029534    ; 05034: v_pk_mul_f32 v[52:53], v[52:53], v[74:75] op_sel_hi:[1,0]
    dd 0xcc284032, 0x0a029532    ; 0503c: v_pk_mul_f32 v[50:51], v[50:51], v[74:75] op_sel_hi:[1,0]
    dd 0xcc284030, 0x0a029530    ; 05044: v_pk_mul_f32 v[48:49], v[48:49], v[74:75] op_sel_hi:[1,0]
    dd 0xcc28402e, 0x0a02952e    ; 0504c: v_pk_mul_f32 v[46:47], v[46:47], v[74:75] op_sel_hi:[1,0]
    dd 0xcc28402c, 0x0a02952c    ; 05054: v_pk_mul_f32 v[44:45], v[44:45], v[74:75] op_sel_hi:[1,0]
    dd 0xcc28402a, 0x0a02952a    ; 0505c: v_pk_mul_f32 v[42:43], v[42:43], v[74:75] op_sel_hi:[1,0]
    dd 0xcc284028, 0x0a029528    ; 05064: v_pk_mul_f32 v[40:41], v[40:41], v[74:75] op_sel_hi:[1,0]
    dd 0xcc284026, 0x0a029526    ; 0506c: v_pk_mul_f32 v[38:39], v[38:39], v[74:75] op_sel_hi:[1,0]
    dd 0xcc284024, 0x0a029524    ; 05074: v_pk_mul_f32 v[36:37], v[36:37], v[74:75] op_sel_hi:[1,0]
    dd 0xcc284022, 0x0a029522    ; 0507c: v_pk_mul_f32 v[34:35], v[34:35], v[74:75] op_sel_hi:[1,0]
    dd 0xbf860041    ; 05084: s_set_vgpr_msb 0x41
    dd 0xcf0c3183, 0x004a0185, 0x8500d783    ; 05088: v_dual_mul_f32 v131 /*v387*/, v131 /*v387*/, v74 :: v_dual_mul_f32 v133 /*v389*/, v133 /*v389*/, v215
    dd 0xbf864100    ; 05094: s_set_vgpr_msb 0x4100
    dd 0xd76d004a, 0x02029348    ; 05098: v_cvt_pk_bf16_f32 v74, v72, v73
    dd 0xd76d004b, 0x0203b3d8    ; 050a0: v_cvt_pk_bf16_f32 v75, v216, v217
    dd 0xd76d004c, 0x0203b7da    ; 050a8: v_cvt_pk_bf16_f32 v76, v218, v219
    dd 0xd76d004d, 0x0203a7d2    ; 050b0: v_cvt_pk_bf16_f32 v77, v210, v211
    dd 0xd76d004e, 0x0203bbdc    ; 050b8: v_cvt_pk_bf16_f32 v78, v220, v221
    dd 0xd76d004f, 0x0203bfde    ; 050c0: v_cvt_pk_bf16_f32 v79, v222, v223
    dd 0xd76d0050, 0x0203c3e0    ; 050c8: v_cvt_pk_bf16_f32 v80, v224, v225
    dd 0xd76d0051, 0x0203c7e2    ; 050d0: v_cvt_pk_bf16_f32 v81, v226, v227
    dd 0xd76d0042, 0x0203cbe4    ; 050d8: v_cvt_pk_bf16_f32 v66, v228, v229
    dd 0xd76d0043, 0x0203cfe6    ; 050e0: v_cvt_pk_bf16_f32 v67, v230, v231
    dd 0xd76d0044, 0x0203d3e8    ; 050e8: v_cvt_pk_bf16_f32 v68, v232, v233
    dd 0xd76d0045, 0x0203d7ea    ; 050f0: v_cvt_pk_bf16_f32 v69, v234, v235
    dd 0xd76d0046, 0x0203e3f0    ; 050f8: v_cvt_pk_bf16_f32 v70, v240, v241
    dd 0xd76d0047, 0x0203abd4    ; 05100: v_cvt_pk_bf16_f32 v71, v212, v213
    dd 0xd76d0048, 0x0203dbec    ; 05108: v_cvt_pk_bf16_f32 v72, v236, v237
    dd 0xd76d0049, 0x0203dfee    ; 05110: v_cvt_pk_bf16_f32 v73, v238, v239
    dd 0xbf860040    ; 05118: s_set_vgpr_msb 64
    dd 0x7f0c03d6    ; 0511c: v_mov_b32_e32 v134 /*v390*/, v214
    dd 0xbf864000    ; 05120: s_set_vgpr_msb 0x4000
    dd 0xbfc60000    ; 05124: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 05128: s_barrier_signal -1
    dd 0xcc620022, 0x1c8a95ca    ; 0512c: v_wmma_f32_16x16x32_bf16 v[34:41], v[202:209], v[74:81], v[34:41]
    dd 0xbf94ffff    ; 05134: s_barrier_wait 0xffff
    dd 0xcc62002a, 0x1caa95c2    ; 05138: v_wmma_f32_16x16x32_bf16 v[42:49], v[194:201], v[74:81], v[42:49]
    dd 0xbf860005    ; 05140: s_set_vgpr_msb 5
    dd 0xd7600000, 0x02010b00    ; 05144: v_readlane_b32 s0, v0 /*v256*/, 5
    dd 0xd7600021, 0x02010900    ; 0514c: v_readlane_b32 s33, v0 /*v256*/, 4
    dd 0xd7600001, 0x02010d00    ; 05154: v_readlane_b32 s1, v0 /*v256*/, 6
    dd 0x07950b83    ; 0515c: v_add_f32_e32 v202, v131 /*v387*/, v133 /*v389*/
    dd 0xbf860500    ; 05160: s_set_vgpr_msb 0x500
    dd 0xcc620032, 0x1cca95ba    ; 05164: v_wmma_f32_16x16x32_bf16 v[50:57], v[186:193], v[74:81], v[50:57]
    dd 0xcc62003a, 0x1cea95b2    ; 0516c: v_wmma_f32_16x16x32_bf16 v[58:65], v[178:185], v[74:81], v[58:65]
    dd 0xcc620002, 0x1c0a95aa    ; 05174: v_wmma_f32_16x16x32_bf16 v[2:9], v[170:177], v[74:81], v[2:9]
    dd 0xcc62000a, 0x1c2a95a2    ; 0517c: v_wmma_f32_16x16x32_bf16 v[10:17], v[162:169], v[74:81], v[10:17]
    dd 0xcc620012, 0x1c4a959a    ; 05184: v_wmma_f32_16x16x32_bf16 v[18:25], v[154:161], v[74:81], v[18:25]
    dd 0xcc62001a, 0x1c6a9552    ; 0518c: v_wmma_f32_16x16x32_bf16 v[26:33], v[82:89], v[74:81], v[26:33]
    dd 0xcc620022, 0x1c8a855a    ; 05194: v_wmma_f32_16x16x32_bf16 v[34:41], v[90:97], v[66:73], v[34:41]
    dd 0xcc62002a, 0x1caa8562    ; 0519c: v_wmma_f32_16x16x32_bf16 v[42:49], v[98:105], v[66:73], v[42:49]
    dd 0xcc620032, 0x1cca856a    ; 051a4: v_wmma_f32_16x16x32_bf16 v[50:57], v[106:113], v[66:73], v[50:57]
    dd 0xcc62003a, 0x1cea8572    ; 051ac: v_wmma_f32_16x16x32_bf16 v[58:65], v[114:121], v[66:73], v[58:65]
    dd 0xcc620002, 0x1c0a857a    ; 051b4: v_wmma_f32_16x16x32_bf16 v[2:9], v[122:129], v[66:73], v[2:9]
    dd 0xcc62000a, 0x1c2a8582    ; 051bc: v_wmma_f32_16x16x32_bf16 v[10:17], v[130:137], v[66:73], v[10:17]
    dd 0xcc620012, 0x1c4a858a    ; 051c4: v_wmma_f32_16x16x32_bf16 v[18:25], v[138:145], v[66:73], v[18:25]
    dd 0xcc62001a, 0x1c6a8592    ; 051cc: v_wmma_f32_16x16x32_bf16 v[26:33], v[146:153], v[66:73], v[26:33]
    dd 0xbfc00000    ; 051d4: s_wait_loadcnt 0x0
    dd 0x7e000000    ; 051d8: v_nop
    dd 0x7e000000    ; 051dc: v_nop
    dd 0x7e000000    ; 051e0: v_nop
    dd 0x7e000000    ; 051e4: v_nop
    dd 0xc8e202ff, 0x01420084, 0x3fb8aa3b    ; 051e8: v_dual_mul_f32 v1, 0x3fb8aa3b, v1 :: v_dual_lshlrev_b32 v66, 4, v0
    dd 0xbf850001    ; 051f4: s_clause 0x1
    dd 0xf4104200, 0xf80000a0    ; 051f8: s_load_b128 s[8:11], s[0:1], 0xa0 nv
    dd 0xf4102080, 0xf80000b0    ; 05200: s_load_b64 s[2:3], s[0:1], 0xb0 nv
    dd 0xbf860001    ; 05208: s_set_vgpr_msb 1
    dd 0xd7600000, 0x02010300    ; 0520c: v_readlane_b32 s0, v0 /*v256*/, 1
    dd 0xbe8100ff, 0x000000f0    ; 05214: s_mov_b32 s1, 0xf0
    dd 0xbf870009    ; 0521c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf452082, 0x00000001, 0x42404200    ; 05220: v_dual_lshlrev_b32 v0, 2, v0 :: v_dual_bitop2_b32 v66, s1, v66 bitop3:0x40
    dd 0xbfcb0000    ; 0522c: s_wait_tensorcnt 0x0
    dd 0x84068721    ; 05230: s_lshl_b32 s6, s33, 7
    dd 0xbf88ff83    ; 05234: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf860100    ; 05238: s_set_vgpr_msb 0x100
    dd 0xd5010001, 0x0001ff01, 0xff800000    ; 0523c: v_cndmask_b32_e64 v1, v1, 0xff800000, s0
    dd 0xbf860001    ; 05248: s_set_vgpr_msb 1
    dd 0xd7600000, 0x02010100    ; 0524c: v_readlane_b32 s0, v0 /*v256*/, 0
    dd 0x368600c0    ; 05254: v_and_b32_e32 v67, 64, v0
    dd 0xd7600004, 0x02010500    ; 05258: v_readlane_b32 s4, v0 /*v256*/, 2
    dd 0xd7600005, 0x02010700    ; 05260: v_readlane_b32 s5, v0 /*v256*/, 3
    dd 0x2c8a0386    ; 05268: v_max_num_f32_e32 v69, v134 /*v390*/, v1
    dd 0xd6550000, 0x03fe8400, 0x00023200    ; 0526c: v_add3_u32 v0, s0, v66, 0x23200
    dd 0x388884ff, 0x00023200    ; 05278: v_or_b32_e32 v68, 0x23200, v66
    dd 0xbf860100    ; 05280: s_set_vgpr_msb 0x100
    dd 0xbf870003    ; 05284: s_delay_alu instid0(VALU_DEP_3)
    dd 0xcf152101, 0x00450006, 0x42544301    ; 05288: v_dual_sub_f32 v1, v1, v69 :: v_dual_bitop2_b32 v66, s6, v67 bitop3:0x54
    dd 0xbf880f9f    ; 05294: s_wait_alu depctr_va_vdst(0)
    dd 0xd8340000, 0x0000ca00    ; 05298: ds_store_b32 v0, v202
    dd 0xbfc60000    ; 052a0: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 052a4: s_barrier_signal -1
    dd 0xbf88ff83    ; 052a8: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf860001    ; 052ac: s_set_vgpr_msb 1
    dd 0x08008b86    ; 052b0: v_sub_f32_e32 v0, v134 /*v390*/, v69
    dd 0xbf860100    ; 052b4: s_set_vgpr_msb 0x100
    dd 0x7e924b01    ; 052b8: v_exp_f32_e32 v73, v1
    dd 0xd44a0000, 0x020284ff, 0x000001c0    ; 052bc: v_cmp_eq_u32_e64 s0, 0x1c0, v66
    dd 0xbfc70000    ; 052c8: s_wait_kmcnt 0x0
    dd 0xa984040a    ; 052cc: s_add_nc_u64 s[4:5], s[10:11], s[4:5]
    dd 0x7e904b00    ; 052d0: v_exp_f32_e32 v72, v0
    dd 0xbf94ffff    ; 052d4: s_barrier_wait 0xffff
    dd 0xbf880f9f    ; 052d8: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc0000, 0x44000044    ; 052dc: ds_load_b128 v[68:71], v68
    dd 0xbfc60000    ; 052e4: s_wait_dscnt 0x0
    dd 0xca100145, 0x00000146    ; 052e8: v_dual_mov_b32 v0, v69 :: v_dual_mov_b32 v1, v70
    dd 0x7e8a0347    ; 052f0: v_mov_b32_e32 v69, v71
    dd 0xbf870091    ; 052f4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcc294000, 0x1a028900    ; 052f8: v_pk_add_f32 v[0:1], v[0:1], v[68:69]
    dd 0x06000300    ; 05300: v_add_f32_e32 v0, v0, v1
    dd 0xbf870091    ; 05304: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x56920148    ; 05308: v_fmac_f32_e32 v73, v72, v0
    dd 0xd6fc7c00, 0x05229349    ; 0530c: v_div_scale_f32 v0, null, v73, v73, v72
    dd 0xd6fc6a01, 0x05229348    ; 05314: v_div_scale_f32 v1, vcc_lo, v72, v73, v72
    dd 0xd4110001, 0x02029280    ; 0531c: v_cmp_lt_f32_e64 s1, 0, v73
    dd 0xbf88ff83    ; 05324: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf8702a3    ; 05328: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(TRANS32_DEP_1)
    dd 0x7e885500    ; 0532c: v_rcp_f32_e32 v68, v0
    dd 0x7e000000    ; 05330: v_nop
    dd 0xd6130045, 0x23ca8900    ; 05334: v_fma_f32 v69, -v0, v68, 1.0
    dd 0xbf870091    ; 0533c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x56888945    ; 05340: v_fmac_f32_e32 v68, v69, v68
    dd 0x108a8901    ; 05344: v_mul_f32_e32 v69, v1, v68
    dd 0xbf870091    ; 05348: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6130046, 0x24068b00    ; 0534c: v_fma_f32 v70, -v0, v69, v1
    dd 0x568a8946    ; 05354: v_fmac_f32_e32 v69, v70, v68
    dd 0xbf870091    ; 05358: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6130000, 0x24068b00    ; 0535c: v_fma_f32 v0, -v0, v69, v1
    dd 0xd6370000, 0x05168900    ; 05364: v_div_fmas_f32 v0, v0, v68, v69
    dd 0xbf870091    ; 0536c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6270000, 0x05229300    ; 05370: v_div_fixup_f32 v0, v0, v73, v72
    dd 0xd5010000, 0x00060080    ; 05378: v_cndmask_b32_e64 v0, 0, v0, s1
    dd 0xbf870001    ; 05380: s_delay_alu instid0(VALU_DEP_1)
    dd 0xc8c60122, 0x01220123    ; 05384: v_dual_mul_f32 v1, v34, v0 :: v_dual_mul_f32 v34, v35, v0
    dd 0xc8c60124, 0x23240125    ; 0538c: v_dual_mul_f32 v35, v36, v0 :: v_dual_mul_f32 v36, v37, v0
    dd 0xc8c60126, 0x25260127    ; 05394: v_dual_mul_f32 v37, v38, v0 :: v_dual_mul_f32 v38, v39, v0
    dd 0xc8c60128, 0x27280129    ; 0539c: v_dual_mul_f32 v39, v40, v0 :: v_dual_mul_f32 v40, v41, v0
    dd 0xc8c6012a, 0x292a012b    ; 053a4: v_dual_mul_f32 v41, v42, v0 :: v_dual_mul_f32 v42, v43, v0
    dd 0xc8c6012c, 0x2b2c012d    ; 053ac: v_dual_mul_f32 v43, v44, v0 :: v_dual_mul_f32 v44, v45, v0
    dd 0xc8c6012e, 0x2d2e012f    ; 053b4: v_dual_mul_f32 v45, v46, v0 :: v_dual_mul_f32 v46, v47, v0
    dd 0xc8c60130, 0x2f300131    ; 053bc: v_dual_mul_f32 v47, v48, v0 :: v_dual_mul_f32 v48, v49, v0
    dd 0xc8c60132, 0x31320133    ; 053c4: v_dual_mul_f32 v49, v50, v0 :: v_dual_mul_f32 v50, v51, v0
    dd 0xc8c60134, 0x33340135    ; 053cc: v_dual_mul_f32 v51, v52, v0 :: v_dual_mul_f32 v52, v53, v0
    dd 0xc8c60136, 0x35360137    ; 053d4: v_dual_mul_f32 v53, v54, v0 :: v_dual_mul_f32 v54, v55, v0
    dd 0xc8c60138, 0x37380139    ; 053dc: v_dual_mul_f32 v55, v56, v0 :: v_dual_mul_f32 v56, v57, v0
    dd 0xc8c6013a, 0x393a013b    ; 053e4: v_dual_mul_f32 v57, v58, v0 :: v_dual_mul_f32 v58, v59, v0
    dd 0xc8c6013c, 0x3b3c013d    ; 053ec: v_dual_mul_f32 v59, v60, v0 :: v_dual_mul_f32 v60, v61, v0
    dd 0xc8c6013e, 0x3d3e013f    ; 053f4: v_dual_mul_f32 v61, v62, v0 :: v_dual_mul_f32 v62, v63, v0
    dd 0xc8c60140, 0x3f400141    ; 053fc: v_dual_mul_f32 v63, v64, v0 :: v_dual_mul_f32 v64, v65, v0
    dd 0xbf880f9f    ; 05404: s_wait_alu depctr_va_vdst(0)
    dd 0xd76d0022, 0x02024501    ; 05408: v_cvt_pk_bf16_f32 v34, v1, v34
    dd 0xd76d0023, 0x02024923    ; 05410: v_cvt_pk_bf16_f32 v35, v35, v36
    dd 0xd76d0024, 0x02024d25    ; 05418: v_cvt_pk_bf16_f32 v36, v37, v38
    dd 0xd76d0025, 0x02025127    ; 05420: v_cvt_pk_bf16_f32 v37, v39, v40
    dd 0xd76d0026, 0x02025529    ; 05428: v_cvt_pk_bf16_f32 v38, v41, v42
    dd 0xd76d0027, 0x0202592b    ; 05430: v_cvt_pk_bf16_f32 v39, v43, v44
    dd 0xd76d0028, 0x02025d2d    ; 05438: v_cvt_pk_bf16_f32 v40, v45, v46
    dd 0xd76d0029, 0x0202612f    ; 05440: v_cvt_pk_bf16_f32 v41, v47, v48
    dd 0xd76d002a, 0x02026531    ; 05448: v_cvt_pk_bf16_f32 v42, v49, v50
    dd 0xd76d002b, 0x02026933    ; 05450: v_cvt_pk_bf16_f32 v43, v51, v52
    dd 0xd76d002c, 0x02026d35    ; 05458: v_cvt_pk_bf16_f32 v44, v53, v54
    dd 0xd76d002d, 0x02027137    ; 05460: v_cvt_pk_bf16_f32 v45, v55, v56
    dd 0xd76d002e, 0x02027539    ; 05468: v_cvt_pk_bf16_f32 v46, v57, v58
    dd 0xd76d002f, 0x0202793b    ; 05470: v_cvt_pk_bf16_f32 v47, v59, v60
    dd 0xd76d0030, 0x02027d3d    ; 05478: v_cvt_pk_bf16_f32 v48, v61, v62
    dd 0xd76d0031, 0x0202813f    ; 05480: v_cvt_pk_bf16_f32 v49, v63, v64
    dd 0xbe812000    ; 05488: s_and_saveexec_b32 s1, s0
    dd 0xbfa50101    ; 0548c: s_cbranch_execz 257
    dd 0x7e660280    ; 05490: v_mov_b32_e32 v51, 0
    dd 0xbf880f9f    ; 05494: s_wait_alu depctr_va_vdst(0)
    dd 0xee050004, 0x00000032, 0x00000033    ; 05498: global_load_b32 v50, v51, s[4:5]
    dd 0xbfc00000    ; 054a4: s_wait_loadcnt 0x0
    dd 0x3e646488    ; 054a8: v_lshlrev_b64_e32 v[50:51], 8, v[50:51]
    dd 0xbf870001    ; 054ac: s_delay_alu instid0(VALU_DEP_1)
    dd 0x50a86408    ; 054b0: v_add_nc_u64_e32 v[84:85], s[8:9], v[50:51]
    dd 0xbf880f83    ; 054b4: s_wait_alu depctr_va_vdst(0) depctr_vm_vsrc(0)
    dd 0xbf850007    ; 054b8: s_clause 0x7
    dd 0xee05c07c, 0x00000032, 0x00000054    ; 054bc: global_load_b128 v[50:53], v[84:85], off
    dd 0xee05c07c, 0x00000036, 0x00001054    ; 054c8: global_load_b128 v[54:57], v[84:85], off offset:16
    dd 0xee05c07c, 0x0000003a, 0x00002054    ; 054d4: global_load_b128 v[58:61], v[84:85], off offset:32
    dd 0xee05c07c, 0x0000003e, 0x00003054    ; 054e0: global_load_b128 v[62:65], v[84:85], off offset:48
    dd 0xee05c07c, 0x00000044, 0x00004054    ; 054ec: global_load_b128 v[68:71], v[84:85], off offset:64
    dd 0xee05c07c, 0x00000048, 0x00005054    ; 054f8: global_load_b128 v[72:75], v[84:85], off offset:80
    dd 0xee05c07c, 0x0000004c, 0x00006054    ; 05504: global_load_b128 v[76:79], v[84:85], off offset:96
    dd 0xee05c07c, 0x00000050, 0x00007054    ; 05510: global_load_b128 v[80:83], v[84:85], off offset:112
    dd 0xbfc00007    ; 0551c: s_wait_loadcnt 0x7
    dd 0xcc3d0001, 0x8a026522    ; 05520: v_fma_mix_f32_bf16 v1, v34, v50, neg(0) op_sel_hi:[1,0,0]
    dd 0xbfc50000    ; 05528: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 0552c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcc3d0854, 0x8a026722    ; 05530: v_fma_mix_f32_bf16 v84, v34, v51, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d0832, 0x8a026522    ; 05538: v_fma_mix_f32_bf16 v50, v34, v50, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d0022, 0x8a026722    ; 05540: v_fma_mix_f32_bf16 v34, v34, v51, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d0033, 0x8a026923    ; 05548: v_fma_mix_f32_bf16 v51, v35, v52, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d0855, 0x8a026b23    ; 05550: v_fma_mix_f32_bf16 v85, v35, v53, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d0834, 0x8a026923    ; 05558: v_fma_mix_f32_bf16 v52, v35, v52, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d0035, 0x8a026b23    ; 05560: v_fma_mix_f32_bf16 v53, v35, v53, neg(0) op_sel_hi:[1,0,0]
    dd 0xbfc00006    ; 05568: s_wait_loadcnt 0x6
    dd 0xcc3d0056, 0x8a026d24    ; 0556c: v_fma_mix_f32_bf16 v86, v36, v54, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d0857, 0x8a026f24    ; 05574: v_fma_mix_f32_bf16 v87, v36, v55, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d0836, 0x8a026d24    ; 0557c: v_fma_mix_f32_bf16 v54, v36, v54, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d0037, 0x8a026f24    ; 05584: v_fma_mix_f32_bf16 v55, v36, v55, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d0058, 0x8a027125    ; 0558c: v_fma_mix_f32_bf16 v88, v37, v56, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d0859, 0x8a027325    ; 05594: v_fma_mix_f32_bf16 v89, v37, v57, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d0838, 0x8a027125    ; 0559c: v_fma_mix_f32_bf16 v56, v37, v56, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d0039, 0x8a027325    ; 055a4: v_fma_mix_f32_bf16 v57, v37, v57, neg(0) op_sel_hi:[1,0,0]
    dd 0xbfc00005    ; 055ac: s_wait_loadcnt 0x5
    dd 0xcc3d005a, 0x8a027526    ; 055b0: v_fma_mix_f32_bf16 v90, v38, v58, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d085b, 0x8a027726    ; 055b8: v_fma_mix_f32_bf16 v91, v38, v59, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d083a, 0x8a027526    ; 055c0: v_fma_mix_f32_bf16 v58, v38, v58, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d003b, 0x8a027726    ; 055c8: v_fma_mix_f32_bf16 v59, v38, v59, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d005c, 0x8a027927    ; 055d0: v_fma_mix_f32_bf16 v92, v39, v60, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d085d, 0x8a027b27    ; 055d8: v_fma_mix_f32_bf16 v93, v39, v61, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d083c, 0x8a027927    ; 055e0: v_fma_mix_f32_bf16 v60, v39, v60, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d003d, 0x8a027b27    ; 055e8: v_fma_mix_f32_bf16 v61, v39, v61, neg(0) op_sel_hi:[1,0,0]
    dd 0xbfc00004    ; 055f0: s_wait_loadcnt 0x4
    dd 0xcc3d005e, 0x8a027d28    ; 055f4: v_fma_mix_f32_bf16 v94, v40, v62, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d085f, 0x8a027f28    ; 055fc: v_fma_mix_f32_bf16 v95, v40, v63, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d083e, 0x8a027d28    ; 05604: v_fma_mix_f32_bf16 v62, v40, v62, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d003f, 0x8a027f28    ; 0560c: v_fma_mix_f32_bf16 v63, v40, v63, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d0060, 0x8a028129    ; 05614: v_fma_mix_f32_bf16 v96, v41, v64, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d0861, 0x8a028329    ; 0561c: v_fma_mix_f32_bf16 v97, v41, v65, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d0840, 0x8a028129    ; 05624: v_fma_mix_f32_bf16 v64, v41, v64, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d0041, 0x8a028329    ; 0562c: v_fma_mix_f32_bf16 v65, v41, v65, neg(0) op_sel_hi:[1,0,0]
    dd 0xbfc00003    ; 05634: s_wait_loadcnt 0x3
    dd 0xcc3d0062, 0x8a02892a    ; 05638: v_fma_mix_f32_bf16 v98, v42, v68, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d0863, 0x8a028b2a    ; 05640: v_fma_mix_f32_bf16 v99, v42, v69, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d0844, 0x8a02892a    ; 05648: v_fma_mix_f32_bf16 v68, v42, v68, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d0045, 0x8a028b2a    ; 05650: v_fma_mix_f32_bf16 v69, v42, v69, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d0064, 0x8a028d2b    ; 05658: v_fma_mix_f32_bf16 v100, v43, v70, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d0865, 0x8a028f2b    ; 05660: v_fma_mix_f32_bf16 v101, v43, v71, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d0846, 0x8a028d2b    ; 05668: v_fma_mix_f32_bf16 v70, v43, v70, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d0047, 0x8a028f2b    ; 05670: v_fma_mix_f32_bf16 v71, v43, v71, neg(0) op_sel_hi:[1,0,0]
    dd 0xbfc00002    ; 05678: s_wait_loadcnt 0x2
    dd 0xcc3d0066, 0x8a02912c    ; 0567c: v_fma_mix_f32_bf16 v102, v44, v72, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d0867, 0x8a02932c    ; 05684: v_fma_mix_f32_bf16 v103, v44, v73, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d0848, 0x8a02912c    ; 0568c: v_fma_mix_f32_bf16 v72, v44, v72, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d0049, 0x8a02932c    ; 05694: v_fma_mix_f32_bf16 v73, v44, v73, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d0068, 0x8a02952d    ; 0569c: v_fma_mix_f32_bf16 v104, v45, v74, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d0869, 0x8a02972d    ; 056a4: v_fma_mix_f32_bf16 v105, v45, v75, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d084a, 0x8a02952d    ; 056ac: v_fma_mix_f32_bf16 v74, v45, v74, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d004b, 0x8a02972d    ; 056b4: v_fma_mix_f32_bf16 v75, v45, v75, neg(0) op_sel_hi:[1,0,0]
    dd 0xbfc00001    ; 056bc: s_wait_loadcnt 0x1
    dd 0xcc3d006a, 0x8a02992e    ; 056c0: v_fma_mix_f32_bf16 v106, v46, v76, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d086b, 0x8a029b2e    ; 056c8: v_fma_mix_f32_bf16 v107, v46, v77, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d084c, 0x8a02992e    ; 056d0: v_fma_mix_f32_bf16 v76, v46, v76, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d004d, 0x8a029b2e    ; 056d8: v_fma_mix_f32_bf16 v77, v46, v77, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d006c, 0x8a029d2f    ; 056e0: v_fma_mix_f32_bf16 v108, v47, v78, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d086d, 0x8a029f2f    ; 056e8: v_fma_mix_f32_bf16 v109, v47, v79, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d084e, 0x8a029d2f    ; 056f0: v_fma_mix_f32_bf16 v78, v47, v78, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d004f, 0x8a029f2f    ; 056f8: v_fma_mix_f32_bf16 v79, v47, v79, neg(0) op_sel_hi:[1,0,0]
    dd 0xbfc00000    ; 05700: s_wait_loadcnt 0x0
    dd 0xcc3d006e, 0x8a02a130    ; 05704: v_fma_mix_f32_bf16 v110, v48, v80, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d086f, 0x8a02a330    ; 0570c: v_fma_mix_f32_bf16 v111, v48, v81, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d0850, 0x8a02a130    ; 05714: v_fma_mix_f32_bf16 v80, v48, v80, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d0051, 0x8a02a330    ; 0571c: v_fma_mix_f32_bf16 v81, v48, v81, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d0070, 0x8a02a531    ; 05724: v_fma_mix_f32_bf16 v112, v49, v82, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d0871, 0x8a02a731    ; 0572c: v_fma_mix_f32_bf16 v113, v49, v83, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d0852, 0x8a02a531    ; 05734: v_fma_mix_f32_bf16 v82, v49, v82, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d0053, 0x8a02a731    ; 0573c: v_fma_mix_f32_bf16 v83, v49, v83, neg(0) op_sel_hi:[1,0,0]
    dd 0xc90aa901, 0x01224532    ; 05744: v_dual_add_f32 v1, v1, v84 :: v_dual_sub_f32 v34, v50, v34
    dd 0xcf104133, 0x00550156, 0x25005723    ; 0574c: v_dual_add_f32 v35, v51, v85 :: v_dual_add_f32 v37, v86, v87
    dd 0xcf145134, 0x00350136, 0x26003724    ; 05758: v_dual_sub_f32 v36, v52, v53 :: v_dual_sub_f32 v38, v54, v55
    dd 0xcf104158, 0x0059015a, 0x29005b27    ; 05764: v_dual_add_f32 v39, v88, v89 :: v_dual_add_f32 v41, v90, v91
    dd 0xcf145138, 0x0039013a, 0x2a003b28    ; 05770: v_dual_sub_f32 v40, v56, v57 :: v_dual_sub_f32 v42, v58, v59
    dd 0xcf10415c, 0x005d015e, 0x2d005f2b    ; 0577c: v_dual_add_f32 v43, v92, v93 :: v_dual_add_f32 v45, v94, v95
    dd 0xcf14513c, 0x003d013e, 0x2e003f2c    ; 05788: v_dual_sub_f32 v44, v60, v61 :: v_dual_sub_f32 v46, v62, v63
    dd 0xcf104160, 0x00610162, 0x3100632f    ; 05794: v_dual_add_f32 v47, v96, v97 :: v_dual_add_f32 v49, v98, v99
    dd 0xcf145140, 0x00410146, 0x34004730    ; 057a0: v_dual_sub_f32 v48, v64, v65 :: v_dual_sub_f32 v52, v70, v71
    dd 0xc9488b44, 0x3234cf66    ; 057ac: v_dual_sub_f32 v50, v68, v69 :: v_dual_add_f32 v53, v102, v103
    dd 0xc90acb64, 0x3338974a    ; 057b4: v_dual_add_f32 v51, v100, v101 :: v_dual_sub_f32 v56, v74, v75
    dd 0xc9489348, 0x3638d76a    ; 057bc: v_dual_sub_f32 v54, v72, v73 :: v_dual_add_f32 v57, v106, v107
    dd 0xc90ad368, 0x373c9f4e    ; 057c4: v_dual_add_f32 v55, v104, v105 :: v_dual_sub_f32 v60, v78, v79
    dd 0xc9489b4c, 0x3a3cdf6e    ; 057cc: v_dual_sub_f32 v58, v76, v77 :: v_dual_add_f32 v61, v110, v111
    dd 0xc90adb6c, 0x3b40a752    ; 057d4: v_dual_add_f32 v59, v108, v109 :: v_dual_sub_f32 v64, v82, v83
    dd 0x087ca350    ; 057dc: v_sub_f32_e32 v62, v80, v81
    dd 0x067ee370    ; 057e0: v_add_f32_e32 v63, v112, v113
    dd 0xbf88ef9f    ; 057e4: s_wait_alu depctr_va_vdst(14)
    dd 0xd76d0022, 0x02024501    ; 057e8: v_cvt_pk_bf16_f32 v34, v1, v34
    dd 0xd76d0023, 0x02024923    ; 057f0: v_cvt_pk_bf16_f32 v35, v35, v36
    dd 0xd76d0024, 0x02024d25    ; 057f8: v_cvt_pk_bf16_f32 v36, v37, v38
    dd 0xbf88cf9f    ; 05800: s_wait_alu depctr_va_vdst(12)
    dd 0xd76d0025, 0x02025127    ; 05804: v_cvt_pk_bf16_f32 v37, v39, v40
    dd 0xd76d0026, 0x02025529    ; 0580c: v_cvt_pk_bf16_f32 v38, v41, v42
    dd 0xbf88af9f    ; 05814: s_wait_alu depctr_va_vdst(10)
    dd 0xd76d0027, 0x0202592b    ; 05818: v_cvt_pk_bf16_f32 v39, v43, v44
    dd 0xd76d0028, 0x02025d2d    ; 05820: v_cvt_pk_bf16_f32 v40, v45, v46
    dd 0xbf888f9f    ; 05828: s_wait_alu depctr_va_vdst(8)
    dd 0xd76d0029, 0x0202612f    ; 0582c: v_cvt_pk_bf16_f32 v41, v47, v48
    dd 0xbf887f9f    ; 05834: s_wait_alu depctr_va_vdst(7)
    dd 0xd76d002a, 0x02026531    ; 05838: v_cvt_pk_bf16_f32 v42, v49, v50
    dd 0xbf886f9f    ; 05840: s_wait_alu depctr_va_vdst(6)
    dd 0xd76d002b, 0x02026933    ; 05844: v_cvt_pk_bf16_f32 v43, v51, v52
    dd 0xbf885f9f    ; 0584c: s_wait_alu depctr_va_vdst(5)
    dd 0xd76d002c, 0x02026d35    ; 05850: v_cvt_pk_bf16_f32 v44, v53, v54
    dd 0xbf884f9f    ; 05858: s_wait_alu depctr_va_vdst(4)
    dd 0xd76d002d, 0x02027137    ; 0585c: v_cvt_pk_bf16_f32 v45, v55, v56
    dd 0xbf883f9f    ; 05864: s_wait_alu depctr_va_vdst(3)
    dd 0xd76d002e, 0x02027539    ; 05868: v_cvt_pk_bf16_f32 v46, v57, v58
    dd 0xbf882f9f    ; 05870: s_wait_alu depctr_va_vdst(2)
    dd 0xd76d002f, 0x0202793b    ; 05874: v_cvt_pk_bf16_f32 v47, v59, v60
    dd 0xbf881f9f    ; 0587c: s_wait_alu depctr_va_vdst(1)
    dd 0xd76d0030, 0x02027d3d    ; 05880: v_cvt_pk_bf16_f32 v48, v61, v62
    dd 0xbf880f9f    ; 05888: s_wait_alu depctr_va_vdst(0)
    dd 0xd76d0031, 0x0202813f    ; 0588c: v_cvt_pk_bf16_f32 v49, v63, v64
    dd 0x8c7e017e    ; 05894: s_or_b32 exec_lo, exec_lo, s1
    dd 0x9601ff21, 0x00000900    ; 05898: s_mul_i32 s1, s33, 0x900
    dd 0xc8c60102, 0x01020103    ; 058a0: v_dual_mul_f32 v1, v2, v0 :: v_dual_mul_f32 v2, v3, v0
    dd 0xc8c60104, 0x03040105    ; 058a8: v_dual_mul_f32 v3, v4, v0 :: v_dual_mul_f32 v4, v5, v0
    dd 0xc8c60106, 0x05060107    ; 058b0: v_dual_mul_f32 v5, v6, v0 :: v_dual_mul_f32 v6, v7, v0
    dd 0xc8c60108, 0x07080109    ; 058b8: v_dual_mul_f32 v7, v8, v0 :: v_dual_mul_f32 v8, v9, v0
    dd 0xc8c6010a, 0x090a010b    ; 058c0: v_dual_mul_f32 v9, v10, v0 :: v_dual_mul_f32 v10, v11, v0
    dd 0xc8c6010c, 0x0b0c010d    ; 058c8: v_dual_mul_f32 v11, v12, v0 :: v_dual_mul_f32 v12, v13, v0
    dd 0xc8c6010e, 0x0d0e010f    ; 058d0: v_dual_mul_f32 v13, v14, v0 :: v_dual_mul_f32 v14, v15, v0
    dd 0xcf0c3110, 0x00000111, 0x1100000f    ; 058d8: v_dual_mul_f32 v15, v16, v0 :: v_dual_mul_f32 v17, v17, v0
    dd 0xc8c60112, 0x12120113    ; 058e4: v_dual_mul_f32 v18, v18, v0 :: v_dual_mul_f32 v19, v19, v0
    dd 0xc8c60114, 0x14140115    ; 058ec: v_dual_mul_f32 v20, v20, v0 :: v_dual_mul_f32 v21, v21, v0
    dd 0xc8c60116, 0x16160117    ; 058f4: v_dual_mul_f32 v22, v22, v0 :: v_dual_mul_f32 v23, v23, v0
    dd 0xc8c60118, 0x18180119    ; 058fc: v_dual_mul_f32 v24, v24, v0 :: v_dual_mul_f32 v25, v25, v0
    dd 0xc8c6011a, 0x1a1a011b    ; 05904: v_dual_mul_f32 v26, v26, v0 :: v_dual_mul_f32 v27, v27, v0
    dd 0xc8c6011c, 0x1c1c011d    ; 0590c: v_dual_mul_f32 v28, v28, v0 :: v_dual_mul_f32 v29, v29, v0
    dd 0xc8c6011e, 0x1e1e011f    ; 05914: v_dual_mul_f32 v30, v30, v0 :: v_dual_mul_f32 v31, v31, v0
    dd 0xc8c60120, 0x20200121    ; 0591c: v_dual_mul_f32 v32, v32, v0 :: v_dual_mul_f32 v33, v33, v0
    dd 0x362046ff, 0x7fff7fff    ; 05924: v_and_b32_e32 v16, 0x7fff7fff, v35
    dd 0xbf860001    ; 0592c: s_set_vgpr_msb 1
    dd 0xd60b0040, 0x0005ff01, 0x00000090    ; 05930: v_mad_u32_u24 v64, v1 /*v257*/, 0x90, s1
    dd 0x360044ff, 0x7fff7fff    ; 0593c: v_and_b32_e32 v0, 0x7fff7fff, v34
    dd 0x366448ff, 0x7fff7fff    ; 05944: v_and_b32_e32 v50, 0x7fff7fff, v36
    dd 0x36664aff, 0x7fff7fff    ; 0594c: v_and_b32_e32 v51, 0x7fff7fff, v37
    dd 0x36684cff, 0x7fff7fff    ; 05954: v_and_b32_e32 v52, 0x7fff7fff, v38
    dd 0x366a4eff, 0x7fff7fff    ; 0595c: v_and_b32_e32 v53, 0x7fff7fff, v39
    dd 0xbf860100    ; 05964: s_set_vgpr_msb 0x100
    dd 0xcc0c4010, 0x1a022100    ; 05968: v_pk_max_u16 v16, v0, v16
    dd 0x366c50ff, 0x7fff7fff    ; 05970: v_and_b32_e32 v54, 0x7fff7fff, v40
    dd 0x366e52ff, 0x7fff7fff    ; 05978: v_and_b32_e32 v55, 0x7fff7fff, v41
    dd 0xbf882f9f    ; 05980: s_wait_alu depctr_va_vdst(2)
    dd 0xd76d0000, 0x02020501    ; 05984: v_cvt_pk_bf16_f32 v0, v1, v2
    dd 0xd76d0001, 0x02020903    ; 0598c: v_cvt_pk_bf16_f32 v1, v3, v4
    dd 0xcc304032, 0x1cce6510    ; 05994: v_pk_max3_u16 v50, v16, v50, v51
    dd 0xd76d0004, 0x02021509    ; 0599c: v_cvt_pk_bf16_f32 v4, v9, v10
    dd 0x367054ff, 0x7fff7fff    ; 059a4: v_and_b32_e32 v56, 0x7fff7fff, v42
    dd 0x367256ff, 0x7fff7fff    ; 059ac: v_and_b32_e32 v57, 0x7fff7fff, v43
    dd 0xd76d0002, 0x02020d05    ; 059b4: v_cvt_pk_bf16_f32 v2, v5, v6
    dd 0xcc304009, 0x1cd66932    ; 059bc: v_pk_max3_u16 v9, v50, v52, v53
    dd 0xd76d0006, 0x02021d0d    ; 059c4: v_cvt_pk_bf16_f32 v6, v13, v14
    dd 0x367458ff, 0x7fff7fff    ; 059cc: v_and_b32_e32 v58, 0x7fff7fff, v44
    dd 0x36765aff, 0x7fff7fff    ; 059d4: v_and_b32_e32 v59, 0x7fff7fff, v45
    dd 0xd76d0003, 0x02021107    ; 059dc: v_cvt_pk_bf16_f32 v3, v7, v8
    dd 0xcc30400d, 0x1cde6d09    ; 059e4: v_pk_max3_u16 v13, v9, v54, v55
    dd 0xd76d0007, 0x0202230f    ; 059ec: v_cvt_pk_bf16_f32 v7, v15, v17
    dd 0x36785cff, 0x7fff7fff    ; 059f4: v_and_b32_e32 v60, 0x7fff7fff, v46
    dd 0x367a5eff, 0x7fff7fff    ; 059fc: v_and_b32_e32 v61, 0x7fff7fff, v47
    dd 0x367c60ff, 0x7fff7fff    ; 05a04: v_and_b32_e32 v62, 0x7fff7fff, v48
    dd 0xcc304011, 0x1ce6710d    ; 05a0c: v_pk_max3_u16 v17, v13, v56, v57
    dd 0x367e62ff, 0x7fff7fff    ; 05a14: v_and_b32_e32 v63, 0x7fff7fff, v49
    dd 0xd76d0005, 0x0202190b    ; 05a1c: v_cvt_pk_bf16_f32 v5, v11, v12
    dd 0xd76d000c, 0x0202371a    ; 05a24: v_cvt_pk_bf16_f32 v12, v26, v27
    dd 0x4a208740    ; 05a2c: v_add_nc_u32_e32 v16, v64, v67
    dd 0xcc304011, 0x1cee7511    ; 05a30: v_pk_max3_u16 v17, v17, v58, v59
    dd 0xd76d0008, 0x02022712    ; 05a38: v_cvt_pk_bf16_f32 v8, v18, v19
    dd 0xbf887f9f    ; 05a40: s_wait_alu depctr_va_vdst(7)
    dd 0xd76d0009, 0x02022b14    ; 05a44: v_cvt_pk_bf16_f32 v9, v20, v21
    dd 0xd76d000a, 0x02022f16    ; 05a4c: v_cvt_pk_bf16_f32 v10, v22, v23
    dd 0xd76d000b, 0x02023318    ; 05a54: v_cvt_pk_bf16_f32 v11, v24, v25
    dd 0xcc304011, 0x1cf67911    ; 05a5c: v_pk_max3_u16 v17, v17, v60, v61
    dd 0xbf884f9f    ; 05a64: s_wait_alu depctr_va_vdst(4)
    dd 0xd76d000d, 0x02023b1c    ; 05a68: v_cvt_pk_bf16_f32 v13, v28, v29
    dd 0xd76d000e, 0x02023f1e    ; 05a70: v_cvt_pk_bf16_f32 v14, v30, v31
    dd 0xd76d000f, 0x02024320    ; 05a78: v_cvt_pk_bf16_f32 v15, v32, v33
    dd 0xcc304011, 0x1cfe7d11    ; 05a80: v_pk_max3_u16 v17, v17, v62, v63
    dd 0xbf870091    ; 05a88: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd7091011, 0x02022311    ; 05a8c: v_max_u16 v17.l, v17.l, v17.h op_sel:[0,1,0]
    dd 0x7e22d711    ; 05a94: v_cvt_u32_u16_e32 v17, v17.l
    dd 0xbf870091    ; 05a98: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a22229f    ; 05a9c: v_add_nc_u32_e32 v17, 31, v17
    dd 0x32222287    ; 05aa0: v_lshrrev_b32_e32 v17, 7, v17
    dd 0xbf870091    ; 05aa4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x282222ff, 0x00000071    ; 05aa8: v_max_u32_e32 v17, 0x71, v17
    dd 0x4a2222c8    ; 05ab0: v_add_nc_u32_e32 v17, -8, v17
    dd 0xbf870091    ; 05ab4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x30342297    ; 05ab8: v_lshlrev_b32_e32 v26, 23, v17
    dd 0xd6b40012, 0x02023522    ; 05abc: v_cvt_scalef32_pk8_fp8_bf16 v[18:19], v[34:37], v26
    dd 0xd6b40014, 0x02023526    ; 05ac4: v_cvt_scalef32_pk8_fp8_bf16 v[20:21], v[38:41], v26
    dd 0xd6b40016, 0x0202352a    ; 05acc: v_cvt_scalef32_pk8_fp8_bf16 v[22:23], v[42:45], v26
    dd 0xd6b40018, 0x0202352e    ; 05ad4: v_cvt_scalef32_pk8_fp8_bf16 v[24:25], v[46:49], v26
    dd 0xbf882f9f    ; 05adc: s_wait_alu depctr_va_vdst(2)
    dd 0xdb7c0000, 0x00001210    ; 05ae0: ds_store_b128 v16, v[18:21]
    dd 0xbf880f9f    ; 05ae8: s_wait_alu depctr_va_vdst(0)
    dd 0xdb7c0010, 0x00001610    ; 05aec: ds_store_b128 v16, v[22:25] offset:16
    dd 0xbe872000    ; 05af4: s_and_saveexec_b32 s7, s0
    dd 0xbfa50103    ; 05af8: s_cbranch_execz 259
    dd 0xbf88ff87    ; 05afc: s_wait_alu depctr_vm_vsrc(1)
    dd 0x7e260280    ; 05b00: v_mov_b32_e32 v19, 0
    dd 0xbf880f9f    ; 05b04: s_wait_alu depctr_va_vdst(0)
    dd 0xee050004, 0x00000012, 0x00000013    ; 05b08: global_load_b32 v18, v19, s[4:5]
    dd 0xbfc00000    ; 05b14: s_wait_loadcnt 0x0
    dd 0xbf88ff83    ; 05b18: s_wait_alu depctr_vm_vsrc(0)
    dd 0x3e242488    ; 05b1c: v_lshlrev_b64_e32 v[18:19], 8, v[18:19]
    dd 0xbf870001    ; 05b20: s_delay_alu instid0(VALU_DEP_1)
    dd 0x50642408    ; 05b24: v_add_nc_u64_e32 v[50:51], s[8:9], v[18:19]
    dd 0xbf880f9f    ; 05b28: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850007    ; 05b2c: s_clause 0x7
    dd 0xee05c07c, 0x00000012, 0x00008032    ; 05b30: global_load_b128 v[18:21], v[50:51], off offset:128
    dd 0xee05c07c, 0x00000016, 0x00009032    ; 05b3c: global_load_b128 v[22:25], v[50:51], off offset:144
    dd 0xee05c07c, 0x0000001a, 0x0000a032    ; 05b48: global_load_b128 v[26:29], v[50:51], off offset:160
    dd 0xee05c07c, 0x0000001e, 0x0000b032    ; 05b54: global_load_b128 v[30:33], v[50:51], off offset:176
    dd 0xee05c07c, 0x00000022, 0x0000c032    ; 05b60: global_load_b128 v[34:37], v[50:51], off offset:192
    dd 0xee05c07c, 0x00000026, 0x0000d032    ; 05b6c: global_load_b128 v[38:41], v[50:51], off offset:208
    dd 0xee05c07c, 0x0000002a, 0x0000e032    ; 05b78: global_load_b128 v[42:45], v[50:51], off offset:224
    dd 0xee05c07c, 0x0000002e, 0x0000f032    ; 05b84: global_load_b128 v[46:49], v[50:51], off offset:240
    dd 0xbfc00007    ; 05b90: s_wait_loadcnt 0x7
    dd 0xbfc50000    ; 05b94: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 05b98: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcc3d0032, 0x8a022500    ; 05b9c: v_fma_mix_f32_bf16 v50, v0, v18, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d0833, 0x8a022700    ; 05ba4: v_fma_mix_f32_bf16 v51, v0, v19, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d0812, 0x8a022500    ; 05bac: v_fma_mix_f32_bf16 v18, v0, v18, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d0013, 0x8a022700    ; 05bb4: v_fma_mix_f32_bf16 v19, v0, v19, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d0034, 0x8a022901    ; 05bbc: v_fma_mix_f32_bf16 v52, v1, v20, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d0835, 0x8a022b01    ; 05bc4: v_fma_mix_f32_bf16 v53, v1, v21, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d0814, 0x8a022901    ; 05bcc: v_fma_mix_f32_bf16 v20, v1, v20, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d0015, 0x8a022b01    ; 05bd4: v_fma_mix_f32_bf16 v21, v1, v21, neg(0) op_sel_hi:[1,0,0]
    dd 0xbfc00006    ; 05bdc: s_wait_loadcnt 0x6
    dd 0xcc3d0036, 0x8a022d02    ; 05be0: v_fma_mix_f32_bf16 v54, v2, v22, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d0837, 0x8a022f02    ; 05be8: v_fma_mix_f32_bf16 v55, v2, v23, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d0816, 0x8a022d02    ; 05bf0: v_fma_mix_f32_bf16 v22, v2, v22, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d0017, 0x8a022f02    ; 05bf8: v_fma_mix_f32_bf16 v23, v2, v23, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d0038, 0x8a023103    ; 05c00: v_fma_mix_f32_bf16 v56, v3, v24, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d0839, 0x8a023303    ; 05c08: v_fma_mix_f32_bf16 v57, v3, v25, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d0818, 0x8a023103    ; 05c10: v_fma_mix_f32_bf16 v24, v3, v24, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d0019, 0x8a023303    ; 05c18: v_fma_mix_f32_bf16 v25, v3, v25, neg(0) op_sel_hi:[1,0,0]
    dd 0xbfc00005    ; 05c20: s_wait_loadcnt 0x5
    dd 0xcc3d003a, 0x8a023504    ; 05c24: v_fma_mix_f32_bf16 v58, v4, v26, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d083b, 0x8a023704    ; 05c2c: v_fma_mix_f32_bf16 v59, v4, v27, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d081a, 0x8a023504    ; 05c34: v_fma_mix_f32_bf16 v26, v4, v26, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d001b, 0x8a023704    ; 05c3c: v_fma_mix_f32_bf16 v27, v4, v27, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d003c, 0x8a023905    ; 05c44: v_fma_mix_f32_bf16 v60, v5, v28, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d083d, 0x8a023b05    ; 05c4c: v_fma_mix_f32_bf16 v61, v5, v29, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d081c, 0x8a023905    ; 05c54: v_fma_mix_f32_bf16 v28, v5, v28, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d001d, 0x8a023b05    ; 05c5c: v_fma_mix_f32_bf16 v29, v5, v29, neg(0) op_sel_hi:[1,0,0]
    dd 0xbfc00004    ; 05c64: s_wait_loadcnt 0x4
    dd 0xcc3d003e, 0x8a023d06    ; 05c68: v_fma_mix_f32_bf16 v62, v6, v30, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d083f, 0x8a023f06    ; 05c70: v_fma_mix_f32_bf16 v63, v6, v31, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d081e, 0x8a023d06    ; 05c78: v_fma_mix_f32_bf16 v30, v6, v30, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d001f, 0x8a023f06    ; 05c80: v_fma_mix_f32_bf16 v31, v6, v31, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d0040, 0x8a024107    ; 05c88: v_fma_mix_f32_bf16 v64, v7, v32, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d0841, 0x8a024307    ; 05c90: v_fma_mix_f32_bf16 v65, v7, v33, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d0820, 0x8a024107    ; 05c98: v_fma_mix_f32_bf16 v32, v7, v32, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d0021, 0x8a024307    ; 05ca0: v_fma_mix_f32_bf16 v33, v7, v33, neg(0) op_sel_hi:[1,0,0]
    dd 0xbfc00003    ; 05ca8: s_wait_loadcnt 0x3
    dd 0xcc3d0043, 0x8a024508    ; 05cac: v_fma_mix_f32_bf16 v67, v8, v34, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d0844, 0x8a024708    ; 05cb4: v_fma_mix_f32_bf16 v68, v8, v35, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d0822, 0x8a024508    ; 05cbc: v_fma_mix_f32_bf16 v34, v8, v34, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d0023, 0x8a024708    ; 05cc4: v_fma_mix_f32_bf16 v35, v8, v35, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d0045, 0x8a024909    ; 05ccc: v_fma_mix_f32_bf16 v69, v9, v36, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d0846, 0x8a024b09    ; 05cd4: v_fma_mix_f32_bf16 v70, v9, v37, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d0824, 0x8a024909    ; 05cdc: v_fma_mix_f32_bf16 v36, v9, v36, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d0025, 0x8a024b09    ; 05ce4: v_fma_mix_f32_bf16 v37, v9, v37, neg(0) op_sel_hi:[1,0,0]
    dd 0xbfc00002    ; 05cec: s_wait_loadcnt 0x2
    dd 0xcc3d0047, 0x8a024d0a    ; 05cf0: v_fma_mix_f32_bf16 v71, v10, v38, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d0848, 0x8a024f0a    ; 05cf8: v_fma_mix_f32_bf16 v72, v10, v39, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d0826, 0x8a024d0a    ; 05d00: v_fma_mix_f32_bf16 v38, v10, v38, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d0027, 0x8a024f0a    ; 05d08: v_fma_mix_f32_bf16 v39, v10, v39, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d0049, 0x8a02510b    ; 05d10: v_fma_mix_f32_bf16 v73, v11, v40, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d084a, 0x8a02530b    ; 05d18: v_fma_mix_f32_bf16 v74, v11, v41, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d0828, 0x8a02510b    ; 05d20: v_fma_mix_f32_bf16 v40, v11, v40, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d0029, 0x8a02530b    ; 05d28: v_fma_mix_f32_bf16 v41, v11, v41, neg(0) op_sel_hi:[1,0,0]
    dd 0xbfc00001    ; 05d30: s_wait_loadcnt 0x1
    dd 0xcc3d004b, 0x8a02550c    ; 05d34: v_fma_mix_f32_bf16 v75, v12, v42, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d084c, 0x8a02570c    ; 05d3c: v_fma_mix_f32_bf16 v76, v12, v43, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d082a, 0x8a02550c    ; 05d44: v_fma_mix_f32_bf16 v42, v12, v42, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d002b, 0x8a02570c    ; 05d4c: v_fma_mix_f32_bf16 v43, v12, v43, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d004d, 0x8a02590d    ; 05d54: v_fma_mix_f32_bf16 v77, v13, v44, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d084e, 0x8a025b0d    ; 05d5c: v_fma_mix_f32_bf16 v78, v13, v45, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d082c, 0x8a02590d    ; 05d64: v_fma_mix_f32_bf16 v44, v13, v44, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d002d, 0x8a025b0d    ; 05d6c: v_fma_mix_f32_bf16 v45, v13, v45, neg(0) op_sel_hi:[1,0,0]
    dd 0xbfc00000    ; 05d74: s_wait_loadcnt 0x0
    dd 0xcc3d004f, 0x8a025d0e    ; 05d78: v_fma_mix_f32_bf16 v79, v14, v46, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d0850, 0x8a025f0e    ; 05d80: v_fma_mix_f32_bf16 v80, v14, v47, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d082e, 0x8a025d0e    ; 05d88: v_fma_mix_f32_bf16 v46, v14, v46, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d002f, 0x8a025f0e    ; 05d90: v_fma_mix_f32_bf16 v47, v14, v47, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d0051, 0x8a02610f    ; 05d98: v_fma_mix_f32_bf16 v81, v15, v48, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d0852, 0x8a02630f    ; 05da0: v_fma_mix_f32_bf16 v82, v15, v49, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d0830, 0x8a02610f    ; 05da8: v_fma_mix_f32_bf16 v48, v15, v48, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d0031, 0x8a02630f    ; 05db0: v_fma_mix_f32_bf16 v49, v15, v49, neg(0) op_sel_hi:[1,0,0]
    dd 0xcf104132, 0x00330134, 0x02003500    ; 05db8: v_dual_add_f32 v0, v50, v51 :: v_dual_add_f32 v2, v52, v53
    dd 0xcf145112, 0x00130114, 0x03001501    ; 05dc4: v_dual_sub_f32 v1, v18, v19 :: v_dual_sub_f32 v3, v20, v21
    dd 0xcf104136, 0x00370138, 0x06003904    ; 05dd0: v_dual_add_f32 v4, v54, v55 :: v_dual_add_f32 v6, v56, v57
    dd 0xcf145116, 0x00170118, 0x07001905    ; 05ddc: v_dual_sub_f32 v5, v22, v23 :: v_dual_sub_f32 v7, v24, v25
    dd 0xcf10413a, 0x003b013c, 0x0a003d08    ; 05de8: v_dual_add_f32 v8, v58, v59 :: v_dual_add_f32 v10, v60, v61
    dd 0xcf14511a, 0x001b011c, 0x0b001d09    ; 05df4: v_dual_sub_f32 v9, v26, v27 :: v_dual_sub_f32 v11, v28, v29
    dd 0xcf10413e, 0x003f0140, 0x0e00410c    ; 05e00: v_dual_add_f32 v12, v62, v63 :: v_dual_add_f32 v14, v64, v65
    dd 0xcf14511e, 0x001f0120, 0x0f00210d    ; 05e0c: v_dual_sub_f32 v13, v30, v31 :: v_dual_sub_f32 v15, v32, v33
    dd 0xc90a8943, 0x12124722    ; 05e18: v_dual_add_f32 v18, v67, v68 :: v_dual_sub_f32 v19, v34, v35
    dd 0xc90a8d45, 0x14144b24    ; 05e20: v_dual_add_f32 v20, v69, v70 :: v_dual_sub_f32 v21, v36, v37
    dd 0xc90a9147, 0x16164f26    ; 05e28: v_dual_add_f32 v22, v71, v72 :: v_dual_sub_f32 v23, v38, v39
    dd 0xc90a9549, 0x18185328    ; 05e30: v_dual_add_f32 v24, v73, v74 :: v_dual_sub_f32 v25, v40, v41
    dd 0xc90a994b, 0x1a1a572a    ; 05e38: v_dual_add_f32 v26, v75, v76 :: v_dual_sub_f32 v27, v42, v43
    dd 0xc90a9d4d, 0x1c1c5b2c    ; 05e40: v_dual_add_f32 v28, v77, v78 :: v_dual_sub_f32 v29, v44, v45
    dd 0xc90aa14f, 0x1e1e5f2e    ; 05e48: v_dual_add_f32 v30, v79, v80 :: v_dual_sub_f32 v31, v46, v47
    dd 0xc90aa551, 0x20206330    ; 05e50: v_dual_add_f32 v32, v81, v82 :: v_dual_sub_f32 v33, v48, v49
    dd 0xbf88ef9f    ; 05e58: s_wait_alu depctr_va_vdst(14)
    dd 0xd76d0000, 0x02020300    ; 05e5c: v_cvt_pk_bf16_f32 v0, v0, v1
    dd 0xd76d0001, 0x02020702    ; 05e64: v_cvt_pk_bf16_f32 v1, v2, v3
    dd 0xbf88cf9f    ; 05e6c: s_wait_alu depctr_va_vdst(12)
    dd 0xd76d0002, 0x02020b04    ; 05e70: v_cvt_pk_bf16_f32 v2, v4, v5
    dd 0xd76d0003, 0x02020f06    ; 05e78: v_cvt_pk_bf16_f32 v3, v6, v7
    dd 0xbf88af9f    ; 05e80: s_wait_alu depctr_va_vdst(10)
    dd 0xd76d0004, 0x02021308    ; 05e84: v_cvt_pk_bf16_f32 v4, v8, v9
    dd 0xd76d0005, 0x0202170a    ; 05e8c: v_cvt_pk_bf16_f32 v5, v10, v11
    dd 0xbf888f9f    ; 05e94: s_wait_alu depctr_va_vdst(8)
    dd 0xd76d0006, 0x02021b0c    ; 05e98: v_cvt_pk_bf16_f32 v6, v12, v13
    dd 0xd76d0007, 0x02021f0e    ; 05ea0: v_cvt_pk_bf16_f32 v7, v14, v15
    dd 0xbf887f9f    ; 05ea8: s_wait_alu depctr_va_vdst(7)
    dd 0xd76d0008, 0x02022712    ; 05eac: v_cvt_pk_bf16_f32 v8, v18, v19
    dd 0xbf886f9f    ; 05eb4: s_wait_alu depctr_va_vdst(6)
    dd 0xd76d0009, 0x02022b14    ; 05eb8: v_cvt_pk_bf16_f32 v9, v20, v21
    dd 0xbf885f9f    ; 05ec0: s_wait_alu depctr_va_vdst(5)
    dd 0xd76d000a, 0x02022f16    ; 05ec4: v_cvt_pk_bf16_f32 v10, v22, v23
    dd 0xbf884f9f    ; 05ecc: s_wait_alu depctr_va_vdst(4)
    dd 0xd76d000b, 0x02023318    ; 05ed0: v_cvt_pk_bf16_f32 v11, v24, v25
    dd 0xbf883f9f    ; 05ed8: s_wait_alu depctr_va_vdst(3)
    dd 0xd76d000c, 0x0202371a    ; 05edc: v_cvt_pk_bf16_f32 v12, v26, v27
    dd 0xbf882f9f    ; 05ee4: s_wait_alu depctr_va_vdst(2)
    dd 0xd76d000d, 0x02023b1c    ; 05ee8: v_cvt_pk_bf16_f32 v13, v28, v29
    dd 0xbf881f9f    ; 05ef0: s_wait_alu depctr_va_vdst(1)
    dd 0xd76d000e, 0x02023f1e    ; 05ef4: v_cvt_pk_bf16_f32 v14, v30, v31
    dd 0xbf880f9f    ; 05efc: s_wait_alu depctr_va_vdst(0)
    dd 0xd76d000f, 0x02024320    ; 05f00: v_cvt_pk_bf16_f32 v15, v32, v33
    dd 0x8c7e077e    ; 05f08: s_or_b32 exec_lo, exec_lo, s7
    dd 0xbe8000ff, 0x7fff7fff    ; 05f0c: s_mov_b32 s0, 0x7fff7fff
    dd 0xbf88ff87    ; 05f14: s_wait_alu depctr_vm_vsrc(1)
    dd 0xcf212080, 0x00000000, 0x14400013    ; 05f18: v_dual_mov_b32 v19, 0 :: v_dual_bitop2_b32 v20, s0, v0 bitop3:0x40
    dd 0x362a02ff, 0x7fff7fff    ; 05f24: v_and_b32_e32 v21, 0x7fff7fff, v1
    dd 0xbf88ff83    ; 05f2c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x362c04ff, 0x7fff7fff    ; 05f30: v_and_b32_e32 v22, 0x7fff7fff, v2
    dd 0x362e06ff, 0x7fff7fff    ; 05f38: v_and_b32_e32 v23, 0x7fff7fff, v3
    dd 0x363008ff, 0x7fff7fff    ; 05f40: v_and_b32_e32 v24, 0x7fff7fff, v4
    dd 0x36320aff, 0x7fff7fff    ; 05f48: v_and_b32_e32 v25, 0x7fff7fff, v5
    dd 0xcc0c4014, 0x1a022b14    ; 05f50: v_pk_max_u16 v20, v20, v21
    dd 0xbf860004    ; 05f58: s_set_vgpr_msb 4
    dd 0x30240284    ; 05f5c: v_lshlrev_b32_e32 v18, 4, v1 /*v257*/
    dd 0xbf860400    ; 05f60: s_set_vgpr_msb 0x400
    dd 0x36340cff, 0x7fff7fff    ; 05f64: v_and_b32_e32 v26, 0x7fff7fff, v6
    dd 0x36360eff, 0x7fff7fff    ; 05f6c: v_and_b32_e32 v27, 0x7fff7fff, v7
    dd 0x848a885e    ; 05f74: s_lshl_b64 s[10:11], s[94:95], 8
    dd 0xcc304014, 0x1c5e2d14    ; 05f78: v_pk_max3_u16 v20, v20, v22, v23
    dd 0xa9820a02    ; 05f80: s_add_nc_u64 s[2:3], s[2:3], s[10:11]
    dd 0x363810ff, 0x7fff7fff    ; 05f84: v_and_b32_e32 v28, 0x7fff7fff, v8
    dd 0x363a12ff, 0x7fff7fff    ; 05f8c: v_and_b32_e32 v29, 0x7fff7fff, v9
    dd 0x363c14ff, 0x7fff7fff    ; 05f94: v_and_b32_e32 v30, 0x7fff7fff, v10
    dd 0xcc304016, 0x1c663114    ; 05f9c: v_pk_max3_u16 v22, v20, v24, v25
    dd 0x50282402    ; 05fa4: v_add_nc_u64_e32 v[20:21], s[2:3], v[18:19]
    dd 0xbe8000ff, 0x7fff7fff    ; 05fa8: s_mov_b32 s0, 0x7fff7fff
    dd 0xbf870249    ; 05fb0: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_3) | instid1(VALU_DEP_4)
    dd 0xcf552085, 0x00420000, 0x1f400b12    ; 05fb4: v_dual_lshrrev_b32 v18, 5, v66 :: v_dual_bitop2_b32 v31, s0, v11 bitop3:0x40
    dd 0x364018ff, 0x7fff7fff    ; 05fc0: v_and_b32_e32 v32, 0x7fff7fff, v12
    dd 0xcc304018, 0x1c6e3516    ; 05fc8: v_pk_max3_u16 v24, v22, v26, v27
    dd 0x36421aff, 0x7fff7fff    ; 05fd0: v_and_b32_e32 v33, 0x7fff7fff, v13
    dd 0x502c2514    ; 05fd8: v_add_nc_u64_e32 v[22:23], v[20:21], v[18:19]
    dd 0x36441cff, 0x7fff7fff    ; 05fdc: v_and_b32_e32 v34, 0x7fff7fff, v14
    dd 0x36461eff, 0x7fff7fff    ; 05fe4: v_and_b32_e32 v35, 0x7fff7fff, v15
    dd 0xcc304012, 0x1c763918    ; 05fec: v_pk_max3_u16 v18, v24, v28, v29
    dd 0x848c8d5e    ; 05ff4: s_lshl_b64 s[12:13], s[94:95], 13
    dd 0xbe870080    ; 05ff8: s_mov_b32 s7, 0
    dd 0xa9820c16    ; 05ffc: s_add_nc_u64 s[2:3], s[22:23], s[12:13]
    dd 0xbf07c101    ; 06000: s_cmp_lg_u32 s1, -1
    dd 0xcc304012, 0x1c7e3d12    ; 06004: v_pk_max3_u16 v18, v18, v30, v31
    dd 0xa98a0602    ; 0600c: s_add_nc_u64 s[10:11], s[2:3], s[6:7]
    dd 0x98098001    ; 06010: s_cselect_b32 s9, s1, 0
    dd 0x8b01ff0b, 0x01ffffff    ; 06014: s_and_b32 s1, s11, 0x1ffffff
    dd 0xb00e0080    ; 0601c: s_movk_i32 s14, 0x80
    dd 0xcc304012, 0x1c864112    ; 06020: v_pk_max3_u16 v18, v18, v32, v33
    dd 0x8082070e    ; 06028: s_sub_co_u32 s2, s14, s7
    dd 0xbe840090    ; 0602c: s_mov_b32 s4, 16
    dd 0x8c0bff01, 0x80000000    ; 06030: s_or_b32 s11, s1, 0x80000000
    dd 0x80810704    ; 06038: s_sub_co_u32 s1, s4, s7
    dd 0xcc304012, 0x1c8e4512    ; 0603c: v_pk_max3_u16 v18, v18, v34, v35
    dd 0x8a038001    ; 06044: s_max_i32 s3, s1, 0
    dd 0x85069003    ; 06048: s_lshr_b32 s6, s3, 16
    dd 0x8a028002    ; 0604c: s_max_i32 s2, s2, 0
    dd 0x84019002    ; 06050: s_lshl_b32 s1, s2, 16
    dd 0xd7091012, 0x02022512    ; 06054: v_max_u16 v18.l, v18.l, v18.h op_sel:[0,1,0]
    dd 0x85829002    ; 0605c: s_lshr_b64 s[2:3], s[2:3], 16
    dd 0xbe880081    ; 06060: s_mov_b32 s8, 1
    dd 0xb0050200    ; 06064: s_movk_i32 s5, 0x200
    dd 0xbe800007    ; 06068: s_mov_b32 s0, s7
    dd 0x7e24d712    ; 0606c: v_cvt_u32_u16_e32 v18, v18.l
    dd 0x8c03ff06, 0x00900000    ; 06070: s_or_b32 s3, s6, 0x900000
    dd 0xbe860007    ; 06078: s_mov_b32 s6, s7
    dd 0xbf870091    ; 0607c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a24249f    ; 06080: v_add_nc_u32_e32 v18, 31, v18
    dd 0x32242487    ; 06084: v_lshrrev_b32_e32 v18, 7, v18
    dd 0xbf870091    ; 06088: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x282424ff, 0x00000071    ; 0608c: v_max_u32_e32 v18, 0x71, v18
    dd 0x4a2424c8    ; 06094: v_add_nc_u32_e32 v18, -8, v18
    dd 0xbf870121    ; 06098: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x30302497    ; 0609c: v_lshlrev_b32_e32 v24, 23, v18
    dd 0xd6560011, 0x04451112    ; 060a0: v_lshl_or_b32 v17, v18, 8, v17
    dd 0xd6b40012, 0x02023100    ; 060a8: v_cvt_scalef32_pk8_fp8_bf16 v[18:19], v[0:3], v24
    dd 0xd6b40014, 0x02023104    ; 060b0: v_cvt_scalef32_pk8_fp8_bf16 v[20:21], v[4:7], v24
    dd 0xd6b40000, 0x02023108    ; 060b8: v_cvt_scalef32_pk8_fp8_bf16 v[0:1], v[8:11], v24
    dd 0xd6b40002, 0x0202310c    ; 060c0: v_cvt_scalef32_pk8_fp8_bf16 v[2:3], v[12:15], v24
    dd 0xbf884f9f    ; 060c8: s_wait_alu depctr_va_vdst(4)
    dd 0xee06407c, 0x08800000, 0x00000016    ; 060cc: global_store_b16 v[22:23], v17, off
    dd 0xbf882f9f    ; 060d8: s_wait_alu depctr_va_vdst(2)
    dd 0xdb7c0020, 0x00001210    ; 060dc: ds_store_b128 v16, v[18:21] offset:32
    dd 0xbf880f9f    ; 060e4: s_wait_alu depctr_va_vdst(0)
    dd 0xdb7c0030, 0x00000010    ; 060e8: ds_store_b128 v16, v[0:3] offset:48
    dd 0xbfc60000    ; 060f0: s_wait_dscnt 0x0
    dd 0xbfc50000    ; 060f4: s_wait_xcnt 0x0
    dd 0xbee9007e    ; 060f8: s_mov_b32 s105, exec_lo    ; LDS flush before the tensor store
    dd 0xbefe00bf    ; 060fc: s_mov_b32 exec_lo, 63
    dd 0x7ffe0280    ; 06100: v_mov_b32_e32 v255, 0
    dd 0xbf880f9f    ; 06104: s_wait_alu depctr_va_vdst(0)
    dd 0xd8280000, 0x0000ffff    ; 06108: ds_or_b32 v255, v255
    dd 0xbefe0069    ; 06110: s_mov_b32 exec_lo, s105
    dd 0xbfc60000    ; 06114: s_wait_dscnt 0x0
    dd 0xd0714001, 0x7c080000, 0x7c7c0008    ; 06118: tensor_store_from_lds s[8:11], s[0:7] scope:SCOPE_DEV
    dd 0x7e000000    ; 06124: v_nop
    dd 0xbfcb0000    ; 06128: s_wait_tensorcnt 0x0
    dd 0xbfb60003    ; 0612c: s_sendmsg sendmsg(MSG_DEALLOC_VGPRS)
    dd 0xbfb00000    ; 06130: s_endpgm
    dd 0xbea40065    ; 06134: s_mov_b32 s36, s101
    dd 0xbf048201    ; 06138: s_cmp_lt_i32 s1, 2
    dd 0xbfa1e9f2    ; 0613c: s_cbranch_scc0 59890
    dd 0xbea50065    ; 06140: s_mov_b32 s37, s101
    dd 0xbf048301    ; 06144: s_cmp_lt_i32 s1, 3
    dd 0xbfa1e9f1    ; 06148: s_cbranch_scc0 59889
    dd 0xbea60065    ; 0614c: s_mov_b32 s38, s101
    dd 0xbf048401    ; 06150: s_cmp_lt_i32 s1, 4
    dd 0xbfa1e9f0    ; 06154: s_cbranch_scc0 59888
    dd 0xbea70065    ; 06158: s_mov_b32 s39, s101
    dd 0xbf048501    ; 0615c: s_cmp_lt_i32 s1, 5
    dd 0xbfa1e9ef    ; 06160: s_cbranch_scc0 59887
    dd 0xbea80065    ; 06164: s_mov_b32 s40, s101
    dd 0xbf048601    ; 06168: s_cmp_lt_i32 s1, 6
    dd 0xbfa1e9ee    ; 0616c: s_cbranch_scc0 59886
    dd 0xbea90065    ; 06170: s_mov_b32 s41, s101
    dd 0xbf048701    ; 06174: s_cmp_lt_i32 s1, 7
    dd 0xbfa1e9ed    ; 06178: s_cbranch_scc0 59885
    dd 0xbeaa0065    ; 0617c: s_mov_b32 s42, s101
    dd 0xbf048801    ; 06180: s_cmp_lt_i32 s1, 8
    dd 0xbfa2e9ec    ; 06184: s_cbranch_scc1 59884
    dd 0xbfa0e9ec    ; 06188: s_branch 59884
    dd 0xbeac0065    ; 0618c: s_mov_b32 s44, s101
    dd 0xbf048a01    ; 06190: s_cmp_lt_i32 s1, 10
    dd 0xbfa1ea4a    ; 06194: s_cbranch_scc0 59978
    dd 0xbead0065    ; 06198: s_mov_b32 s45, s101
    dd 0xbf048b01    ; 0619c: s_cmp_lt_i32 s1, 11
    dd 0xbfa1ea49    ; 061a0: s_cbranch_scc0 59977
    dd 0xbeae0065    ; 061a4: s_mov_b32 s46, s101
    dd 0xbf048c01    ; 061a8: s_cmp_lt_i32 s1, 12
    dd 0xbfa1ea48    ; 061ac: s_cbranch_scc0 59976
    dd 0xbeaf0065    ; 061b0: s_mov_b32 s47, s101
    dd 0xbf048d01    ; 061b4: s_cmp_lt_i32 s1, 13
    dd 0xbfa1ea47    ; 061b8: s_cbranch_scc0 59975
    dd 0xbeb00065    ; 061bc: s_mov_b32 s48, s101
    dd 0xbf048e01    ; 061c0: s_cmp_lt_i32 s1, 14
    dd 0xbfa1ea46    ; 061c4: s_cbranch_scc0 59974
    dd 0xbeb10065    ; 061c8: s_mov_b32 s49, s101
    dd 0xbf078f01    ; 061cc: s_cmp_lg_u32 s1, 15
    dd 0xbfa2ea45    ; 061d0: s_cbranch_scc1 59973
    dd 0xbfa0ea45    ; 061d4: s_branch 59973
    dd 0xbea40065    ; 061d8: s_mov_b32 s36, s101
    dd 0xbf048201    ; 061dc: s_cmp_lt_i32 s1, 2
    dd 0xbfa1ebd9    ; 061e0: s_cbranch_scc0 60377
    dd 0xbea50065    ; 061e4: s_mov_b32 s37, s101
    dd 0xbf048301    ; 061e8: s_cmp_lt_i32 s1, 3
    dd 0xbfa1ebd8    ; 061ec: s_cbranch_scc0 60376
    dd 0xbea60065    ; 061f0: s_mov_b32 s38, s101
    dd 0xbf048401    ; 061f4: s_cmp_lt_i32 s1, 4
    dd 0xbfa1ebd7    ; 061f8: s_cbranch_scc0 60375
    dd 0xbea70065    ; 061fc: s_mov_b32 s39, s101
    dd 0xbf048501    ; 06200: s_cmp_lt_i32 s1, 5
    dd 0xbfa1ebd6    ; 06204: s_cbranch_scc0 60374
    dd 0xbea80065    ; 06208: s_mov_b32 s40, s101
    dd 0xbf048601    ; 0620c: s_cmp_lt_i32 s1, 6
    dd 0xbfa1ebd5    ; 06210: s_cbranch_scc0 60373
    dd 0xbea90065    ; 06214: s_mov_b32 s41, s101
    dd 0xbf048701    ; 06218: s_cmp_lt_i32 s1, 7
    dd 0xbfa1ebd4    ; 0621c: s_cbranch_scc0 60372
    dd 0xbeaa0065    ; 06220: s_mov_b32 s42, s101
    dd 0xbf048801    ; 06224: s_cmp_lt_i32 s1, 8
    dd 0xbfa2ebd3    ; 06228: s_cbranch_scc1 60371
    dd 0xbfa0ebd3    ; 0622c: s_branch 60371
    dd 0xbeac0065    ; 06230: s_mov_b32 s44, s101
    dd 0xbf048a01    ; 06234: s_cmp_lt_i32 s1, 10
    dd 0xbfa1ec21    ; 06238: s_cbranch_scc0 60449
    dd 0xbead0065    ; 0623c: s_mov_b32 s45, s101
    dd 0xbf048b01    ; 06240: s_cmp_lt_i32 s1, 11
    dd 0xbfa1ec20    ; 06244: s_cbranch_scc0 60448
    dd 0xbeae0065    ; 06248: s_mov_b32 s46, s101
    dd 0xbf048c01    ; 0624c: s_cmp_lt_i32 s1, 12
    dd 0xbfa1ec1f    ; 06250: s_cbranch_scc0 60447
    dd 0xbeaf0065    ; 06254: s_mov_b32 s47, s101
    dd 0xbf048d01    ; 06258: s_cmp_lt_i32 s1, 13
    dd 0xbfa1ec1e    ; 0625c: s_cbranch_scc0 60446
    dd 0xbeb00065    ; 06260: s_mov_b32 s48, s101
    dd 0xbf048e01    ; 06264: s_cmp_lt_i32 s1, 14
    dd 0xbfa1ec1d    ; 06268: s_cbranch_scc0 60445
    dd 0xbeb10065    ; 0626c: s_mov_b32 s49, s101
    dd 0xbf078f01    ; 06270: s_cmp_lg_u32 s1, 15
    dd 0xbfa2ec1c    ; 06274: s_cbranch_scc1 60444
    dd 0xbfa0ec1c    ; 06278: s_branch 60444
