; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT
; Attention with the window KV rows in FP4.
; LDS 152576 B, kernarg 160 B, code 21908 B. Layout: see arch/gfx1250/tools/co2plasm.py.
bits 64

; ---- kernel descriptor ----
    db 0x00, 0x54, 0x02, 0x00, 0x00, 0x00, 0x00, 0x00, 0xa0, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00
    db 0x00, 0x01, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00
    db 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0xc0, 0x0a, 0x00, 0x00
    db 0x1a, 0x00, 0x0f, 0xc0, 0x84, 0x01, 0x00, 0x00, 0x08, 0x04, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00
    times (256 - 64) db 0

; ---- code ----
    dd 0xb9800641, 0x00000001    ; 00000: s_setreg_imm32_b32 hwreg(HW_REG_WAVE_MODE, 25, 1), 1
    dd 0xbec00180    ; 00008: s_mov_b64 s[64:65], 0
    dd 0x7e000000    ; 0000c: v_nop
    dd 0xee174040, 0x00040000, 0x00000000    ; 00010: global_prefetch_b8 v0, s[64:65] scope:SCOPE_SE
    dd 0xb980081a, 0x00000002    ; 0001c: s_setreg_imm32_b32 hwreg(HW_REG_WAVE_SCHED_MODE, 0, 2), 2
    dd 0xf4107200, 0xf8000064    ; 00024: s_load_b256 s[72:79], s[0:1], 0x64 nv
    dd 0x9303ff72, 0x0004000c    ; 0002c: s_bfe_u32 s3, ttmp6, 0x4000c
    dd 0xbf850003    ; 00034: s_clause 0x3
    dd 0xf4108900, 0xf8000000    ; 00038: s_load_b512 s[36:51], s[0:1], 0x0 nv
    dd 0xf4106100, 0xf8000040    ; 00040: s_load_b256 s[4:11], s[0:1], 0x40 nv
    dd 0xf4103880, 0xf8000094    ; 00048: s_load_b64 s[98:99], s[0:1], 0x94 nv
    dd 0xf4105600, 0xf8000084    ; 00050: s_load_b128 s[88:91], s[0:1], 0x84 nv
    dd 0x930dff72, 0x00040010    ; 00058: s_bfe_u32 s13, ttmp6, 0x40010
    dd 0x81038103    ; 00060: s_add_co_i32 s3, s3, 1
    dd 0x8b028f72    ; 00064: s_and_b32 s2, ttmp6, 15
    dd 0x810d810d    ; 00068: s_add_co_i32 s13, s13, 1
    dd 0xbfc50000    ; 0006c: s_wait_xcnt 0x0
    dd 0x96010375    ; 00070: s_mul_i32 s1, ttmp9, s3
    dd 0x930eff72, 0x00040004    ; 00074: s_bfe_u32 s14, ttmp6, 0x40004
    dd 0x96030d73    ; 0007c: s_mul_i32 s3, ttmp7, s13
    dd 0x81020102    ; 00080: s_add_co_i32 s2, s2, s1
    dd 0x7e020500    ; 00084: v_readfirstlane_b32 s1, v0
    dd 0xb880199c    ; 00088: s_getreg_b32 s0, hwreg(HW_REG_IB_STS2, 6, 4)
    dd 0x810e030e    ; 0008c: s_add_co_i32 s14, s14, s3
    dd 0xbf068000    ; 00090: s_cmp_eq_u32 s0, 0
    dd 0xbed70080    ; 00094: s_mov_b32 s87, 0
    dd 0x98220275    ; 00098: s_cselect_b32 s34, ttmp9, s2
    dd 0x98000e73    ; 0009c: s_cselect_b32 s0, ttmp7, s14
    dd 0x85168501    ; 000a0: s_lshr_b32 s22, s1, 5
    dd 0x84008400    ; 000a4: s_lshl_b32 s0, s0, 4
    dd 0x84028216    ; 000a8: s_lshl_b32 s2, s22, 2
    dd 0x86239f22    ; 000ac: s_ashr_i32 s35, s34, 31
    dd 0xbfc70000    ; 000b0: s_wait_kmcnt 0x0
    dd 0x86039f4b    ; 000b4: s_ashr_i32 s3, s75, 31
    dd 0xbf860040    ; 000b8: s_set_vgpr_msb 64
    dd 0xd7610000, 0x02010002    ; 000bc: v_writelane_b32 v0 /*v256*/, s2, 0
    dd 0x81460002    ; 000c4: s_add_co_i32 s70, s2, s0
    dd 0xbe82004b    ; 000c8: s_mov_b32 s2, s75
    dd 0xbec70057    ; 000cc: s_mov_b32 s71, s87
    dd 0x860f9f4c    ; 000d0: s_ashr_i32 s15, s76, 31
    dd 0xaa822202    ; 000d4: s_mul_u64 s[2:3], s[2:3], s[34:35]
    dd 0xbe8e004c    ; 000d8: s_mov_b32 s14, s76
    dd 0x8b56ff0f, 0x0000ffff    ; 000dc: s_and_b32 s86, s15, 0xffff
    dd 0x9601ff16, 0x00000840    ; 000e4: s_mul_i32 s1, s22, 0x840
    dd 0xaa8e460e    ; 000ec: s_mul_u64 s[14:15], s[14:15], s[70:71]
    dd 0xa9820224    ; 000f0: s_add_nc_u64 s[2:3], s[36:37], s[2:3]
    dd 0xb0100200    ; 000f4: s_movk_i32 s16, 0x200
    dd 0x810dff01, 0x00023300    ; 000f8: s_add_co_i32 s13, s1, 0x23300
    dd 0x80815710    ; 00100: s_sub_co_u32 s1, s16, s87
    dd 0xa98e020e    ; 00104: s_add_nc_u64 s[14:15], s[14:15], s[2:3]
    dd 0xbf864000    ; 00108: s_set_vgpr_msb 0x4000
    dd 0x3602008f    ; 0010c: v_and_b32_e32 v1, 15, v0
    dd 0x8a148001    ; 00110: s_max_i32 s20, s1, 0
    dd 0x80814648    ; 00114: s_sub_co_u32 s1, s72, s70
    dd 0x8a158001    ; 00118: s_max_i32 s21, s1, 0
    dd 0x85019015    ; 0011c: s_lshr_b32 s1, s21, 16
    dd 0x8b02ff0f, 0x01ffffff    ; 00120: s_and_b32 s2, s15, 0x1ffffff
    dd 0x85d29014    ; 00128: s_lshr_b64 s[82:83], s[20:21], 16
    dd 0x84138248    ; 0012c: s_lshl_b32 s19, s72, 2
    dd 0x84519014    ; 00130: s_lshl_b32 s81, s20, 16
    dd 0x8c53ff01, 0x02000000    ; 00134: s_or_b32 s83, s1, 0x2000000
    dd 0x8c0fff02, 0x80000000    ; 0013c: s_or_b32 s15, s2, 0x80000000
    dd 0xbf108030    ; 00144: s_cmp_eq_u64 s[48:49], 0
    dd 0x38040200    ; 00148: v_or_b32_e32 v2, s0, v1
    dd 0x980180c1    ; 0014c: s_cselect_b32 s1, -1, 0
    dd 0xbe8c0081    ; 00150: s_mov_b32 s12, 1
    dd 0xbf860040    ; 00154: s_set_vgpr_msb 64
    dd 0xd7610000, 0x02010201    ; 00158: v_writelane_b32 v0 /*v256*/, s1, 1
    dd 0x8b017e01    ; 00160: s_and_b32 s1, s1, exec_lo
    dd 0x98011380    ; 00164: s_cselect_b32 s1, 0, s19
    dd 0xbf864000    ; 00168: s_set_vgpr_msb 0x4000
    dd 0x30040482    ; 0016c: v_lshlrev_b32_e32 v2, 2, v2
    dd 0xbed40084    ; 00170: s_mov_b32 s84, 4
    dd 0xbed000ff, 0x07900000    ; 00174: s_mov_b32 s80, 0x7900000
    dd 0xbe920057    ; 0017c: s_mov_b32 s18, s87
    dd 0xbed5004c    ; 00180: s_mov_b32 s85, s76
    dd 0x84139901    ; 00184: s_lshl_b32 s19, s1, 25
    dd 0xd0710001, 0x7c080000, 0x7c7c500c    ; 00188: tensor_load_to_lds s[12:15], s[80:87] scope:SCOPE_DEV
    dd 0x7e000000    ; 00194: v_nop
    dd 0x85568701    ; 00198: s_lshr_b32 s86, s1, 7
    dd 0x8cd41230    ; 0019c: s_or_b64 s[84:85], s[48:49], s[18:19]
    dd 0x84828222    ; 001a0: s_lshl_b64 s[2:3], s[34:35], 2
    dd 0xbf880f9f    ; 001a4: s_wait_alu depctr_va_vdst(0)
    dd 0xbf860040    ; 001a8: s_set_vgpr_msb 64
    dd 0xc405007c, 0x4080a801, 0x00000002    ; 001ac: buffer_load_b32 v1 /*v257*/, v2, s[84:87], null offen
    dd 0xa9840204    ; 001b8: s_add_nc_u64 s[4:5], s[4:5], s[2:3]
    dd 0xa9880208    ; 001bc: s_add_nc_u64 s[8:9], s[8:9], s[2:3]
    dd 0xf4002082, 0xf8000000    ; 001c0: s_load_b64 s[2:3], s[4:5], 0x0
    dd 0xf4003804, 0xf8000000    ; 001c8: s_load_b64 s[96:97], s[8:9], 0x0
    dd 0xbe910090    ; 001d0: s_mov_b32 s17, 16
    dd 0xbfc70000    ; 001d4: s_wait_kmcnt 0x0
    dd 0x81cc0203    ; 001d8: s_sub_co_i32 s76, s3, s2
    dd 0x81eb6061    ; 001dc: s_sub_co_i32 vcc_hi, s97, s96
    dd 0x8101bf4c    ; 001e0: s_add_co_i32 s1, s76, 63
    dd 0x8103bf6b    ; 001e4: s_add_co_i32 s3, vcc_hi, 63
    dd 0x86049f01    ; 001e8: s_ashr_i32 s4, s1, 31
    dd 0x86059f03    ; 001ec: s_ashr_i32 s5, s3, 31
    dd 0x85049a04    ; 001f0: s_lshr_b32 s4, s4, 26
    dd 0x85059a05    ; 001f4: s_lshr_b32 s5, s5, 26
    dd 0x81010401    ; 001f8: s_add_co_i32 s1, s1, s4
    dd 0x81030503    ; 001fc: s_add_co_i32 s3, s3, s5
    dd 0x86688601    ; 00200: s_ashr_i32 s104, s1, 6
    dd 0x86018603    ; 00204: s_ashr_i32 s1, s3, 6
    dd 0xbf870499    ; 00208: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x815c6801    ; 0020c: s_add_co_i32 s92, s1, s104
    dd 0xbf04815c    ; 00210: s_cmp_lt_i32 s92, 1
    dd 0xbf864000    ; 00214: s_set_vgpr_msb 0x4000
    dd 0xbfa20456    ; 00218: s_cbranch_scc1 1110
    dd 0x86039f02    ; 0021c: s_ashr_i32 s3, s2, 31
    dd 0x8b08ff2d, 0x01ffffff    ; 00220: s_and_b32 s8, s45, 0x1ffffff
    dd 0x86099f4d    ; 00228: s_ashr_i32 s9, s77, 31
    dd 0x8b0cff2f, 0x01ffffff    ; 0022c: s_and_b32 s12, s47, 0x1ffffff
    dd 0x84828202    ; 00234: s_lshl_b64 s[2:3], s[2:3], 2
    dd 0x8c5fff08, 0x80000000    ; 00238: s_or_b32 s95, s8, 0x80000000
    dd 0xbe88004d    ; 00240: s_mov_b32 s8, s77
    dd 0xbf88ff83    ; 00244: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd72c0002, 0x0202024e    ; 00248: v_mul_lo_u32 v2, s78, v1
    dd 0x86019f00    ; 00250: s_ashr_i32 s1, s0, 31
    dd 0x860d9f4e    ; 00254: s_ashr_i32 s13, s78, 31
    dd 0x81840048    ; 00258: s_sub_co_i32 s4, s72, s0
    dd 0x8c2fff0c, 0x80000000    ; 0025c: s_or_b32 s47, s12, 0x80000000
    dd 0xa9820206    ; 00264: s_add_nc_u64 s[2:3], s[6:7], s[2:3]
    dd 0xaa862208    ; 00268: s_mul_u64 s[6:7], s[8:9], s[34:35]
    dd 0xbe8c004e    ; 0026c: s_mov_b32 s12, s78
    dd 0x9604044e    ; 00270: s_mul_i32 s4, s78, s4
    dd 0xaa80000c    ; 00274: s_mul_u64 s[0:1], s[12:13], s[0:1]
    dd 0xa9860626    ; 00278: s_add_nc_u64 s[6:7], s[38:39], s[6:7]
    dd 0xbf860040    ; 0027c: s_set_vgpr_msb 64
    dd 0xd7610000, 0x02010416    ; 00280: v_writelane_b32 v0 /*v256*/, s22, 2
    dd 0x84179904    ; 00288: s_lshl_b32 s23, s4, 25
    dd 0xbe960057    ; 0028c: s_mov_b32 s22, s87
    dd 0xa9800006    ; 00290: s_add_nc_u64 s[0:1], s[6:7], s[0:1]
    dd 0x85568704    ; 00294: s_lshr_b32 s86, s4, 7
    dd 0x8cd41600    ; 00298: s_or_b64 s[84:85], s[0:1], s[22:23]
    dd 0x86059f60    ; 0029c: s_ashr_i32 s5, s96, 31
    dd 0xbf881f9f    ; 002a0: s_wait_alu depctr_va_vdst(1)
    dd 0xbf864000    ; 002a4: s_set_vgpr_msb 0x4000
    dd 0xc405c07c, 0x4080a8fa, 0x00000002    ; 002a8: buffer_load_b128 v[250:253], v2, s[84:87], null offen
    dd 0xbe840060    ; 002b4: s_mov_b32 s4, s96
    dd 0x860e9f62    ; 002b8: s_ashr_i32 s14, s98, 31
    dd 0x84848204    ; 002bc: s_lshl_b64 s[4:5], s[4:5], 2
    dd 0x840f9b4c    ; 002c0: s_lshl_b32 s15, s76, 27
    dd 0x84159b6b    ; 002c4: s_lshl_b32 s21, vcc_hi, 27
    dd 0x8b1aff0e, 0x0000ffff    ; 002c8: s_and_b32 s26, s14, 0xffff
    dd 0xa984040a    ; 002d0: s_add_nc_u64 s[4:5], s[10:11], s[4:5]
    dd 0xbe8e0057    ; 002d4: s_mov_b32 s14, s87
    dd 0xbe940057    ; 002d8: s_mov_b32 s20, s87
    dd 0x8080574a    ; 002dc: s_sub_co_u32 s0, s74, s87
    dd 0x8cb00e02    ; 002e0: s_or_b64 s[48:49], s[2:3], s[14:15]
    dd 0x8cc41404    ; 002e4: s_or_b64 s[68:69], s[4:5], s[20:21]
    dd 0xbfc50000    ; 002e8: s_wait_xcnt 0x0
    dd 0xbed40088    ; 002ec: s_mov_b32 s84, 8
    dd 0x80825710    ; 002f0: s_sub_co_u32 s2, s16, s87
    dd 0x8a018000    ; 002f4: s_max_i32 s1, s0, 0
    dd 0x85049001    ; 002f8: s_lshr_b32 s4, s1, 16
    dd 0x8a008002    ; 002fc: s_max_i32 s0, s2, 0
    dd 0x80835711    ; 00300: s_sub_co_u32 s3, s17, s87
    dd 0x84519000    ; 00304: s_lshl_b32 s81, s0, 16
    dd 0x85d29000    ; 00308: s_lshr_b64 s[82:83], s[0:1], 16
    dd 0x8a008003    ; 0030c: s_max_i32 s0, s3, 0
    dd 0x85969000    ; 00310: s_lshr_b64 s[22:23], s[0:1], 16
    dd 0xbe990062    ; 00314: s_mov_b32 s25, s98
    dd 0xbe9b0057    ; 00318: s_mov_b32 s27, s87
    dd 0x84159000    ; 0031c: s_lshl_b32 s21, s0, 16
    dd 0x8c17ff04, 0x00100000    ; 00320: s_or_b32 s23, s4, 0x100000
    dd 0xbe980054    ; 00328: s_mov_b32 s24, s84
    dd 0xbf860040    ; 0032c: s_set_vgpr_msb 64
    dd 0xd7610000, 0x02010614    ; 00330: v_writelane_b32 v0 /*v256*/, s20, 3
    dd 0x7e000500    ; 00338: v_readfirstlane_b32 s0, v0
    dd 0x86139f5b    ; 0033c: s_ashr_i32 s19, s91, 31
    dd 0xbed5005b    ; 00340: s_mov_b32 s85, s91
    dd 0x9347ff4c, 0x00190005    ; 00344: s_bfe_u32 s71, s76, 0x190005
    dd 0xd7610000, 0x02010815    ; 0034c: v_writelane_b32 v0 /*v256*/, s21, 4
    dd 0x855b8500    ; 00354: s_lshr_b32 s91, s0, 5
    dd 0x934bff6b, 0x00190005    ; 00358: s_bfe_u32 s75, vcc_hi, 0x190005
    dd 0x8400885b    ; 00360: s_lshl_b32 s0, s91, 8
    dd 0x8b56ff13, 0x0000ffff    ; 00364: s_and_b32 s86, s19, 0xffff
    dd 0xd7610000, 0x02010a16    ; 0036c: v_writelane_b32 v0 /*v256*/, s22, 5
    dd 0x8c53ff04, 0x02000000    ; 00374: s_or_b32 s83, s4, 0x2000000
    dd 0x844d845b    ; 0037c: s_lshl_b32 s77, s91, 4
    dd 0x844e8d5b    ; 00380: s_lshl_b32 s78, s91, 13
    dd 0x8100ff00, 0x00008400    ; 00384: s_add_co_i32 s0, s0, 0x8400
    dd 0xd7610000, 0x02010c17    ; 0038c: v_writelane_b32 v0 /*v256*/, s23, 6
    dd 0xbf04814c    ; 00394: s_cmp_lt_i32 s76, 1
    dd 0xbe9200c1    ; 00398: s_mov_b32 s18, -1
    dd 0x982180c1    ; 0039c: s_cselect_b32 s33, -1, 0
    dd 0x8462865b    ; 003a0: s_lshl_b32 s98, s91, 6
    dd 0xd7610000, 0x02010e18    ; 003a4: v_writelane_b32 v0 /*v256*/, s24, 7
    dd 0xbf02804c    ; 003ac: s_cmp_gt_i32 s76, 0
    dd 0xbede002c    ; 003b0: s_mov_b32 s94, s44
    dd 0x98016b4c    ; 003b4: s_cselect_b32 s1, s76, vcc_hi
    dd 0x965dff5b, 0x00002100    ; 003b8: s_mul_i32 s93, s91, 0x2100
    dd 0xd7610000, 0x02011019    ; 003c0: v_writelane_b32 v0 /*v256*/, s25, 8
    dd 0xd7610000, 0x0201121a    ; 003c8: v_writelane_b32 v0 /*v256*/, s26, 9
    dd 0xd7610000, 0x0201141b    ; 003d0: v_writelane_b32 v0 /*v256*/, s27, 10
    dd 0x98178080    ; 003d8: s_cselect_b32 s23, 0, 0
    dd 0x98164b47    ; 003dc: s_cselect_b32 s22, s71, s75
    dd 0x98154531    ; 003e0: s_cselect_b32 s21, s49, s69
    dd 0x98144430    ; 003e4: s_cselect_b32 s20, s48, s68
    dd 0xd7610000, 0x02011600    ; 003e8: v_writelane_b32 v0 /*v256*/, s0, 11
    dd 0x98006880    ; 003f0: s_cselect_b32 s0, 0, s104
    dd 0x81b44d01    ; 003f4: s_sub_co_i32 s52, s1, s77
    dd 0x84028800    ; 003f8: s_lshl_b32 s2, s0, 8
    dd 0x84008600    ; 003fc: s_lshl_b32 s0, s0, 6
    dd 0x81900262    ; 00400: s_sub_co_i32 s16, s98, s2
    dd 0x81340034    ; 00404: s_add_co_i32 s52, s52, s0
    dd 0xd7610000, 0x0201185c    ; 00408: v_writelane_b32 v0 /*v256*/, s92, 12
    dd 0xbf028f34    ; 00410: s_cmp_gt_i32 s52, 15
    dd 0xf412800a, 0x20000000    ; 00414: s_buffer_load_b512 s[0:15], s[20:23], s16 offset:0x0 nv
    dd 0x981880c1    ; 0041c: s_cselect_b32 s24, -1, 0
    dd 0x8b6a217e    ; 00420: s_and_b32 vcc_lo, exec_lo, s33
    dd 0xbfc70000    ; 00424: s_wait_kmcnt 0x0
    dd 0xbf864000    ; 00428: s_set_vgpr_msb 0x4000
    dd 0xbfa30092    ; 0042c: s_cbranch_vccz 146
    dd 0xbe9000c1    ; 00430: s_mov_b32 s16, -1
    dd 0x8b6a187e    ; 00434: s_and_b32 vcc_lo, exec_lo, s24
    dd 0xbfa30036    ; 00438: s_cbranch_vccz 54
    dd 0xbf860001    ; 0043c: s_set_vgpr_msb 1
    dd 0xd7600012, 0x02011700    ; 00440: v_readlane_b32 s18, v0 /*v256*/, 11
    dd 0xd7600038, 0x02010700    ; 00448: v_readlane_b32 s56, v0 /*v256*/, 3
    dd 0xd7600039, 0x02010900    ; 00450: v_readlane_b32 s57, v0 /*v256*/, 4
    dd 0xd760003a, 0x02010b00    ; 00458: v_readlane_b32 s58, v0 /*v256*/, 5
    dd 0xd760003b, 0x02010d00    ; 00460: v_readlane_b32 s59, v0 /*v256*/, 6
    dd 0xd760003c, 0x02010f00    ; 00468: v_readlane_b32 s60, v0 /*v256*/, 7
    dd 0xd760003d, 0x02011100    ; 00470: v_readlane_b32 s61, v0 /*v256*/, 8
    dd 0xd760003e, 0x02011300    ; 00478: v_readlane_b32 s62, v0 /*v256*/, 9
    dd 0xd760003f, 0x02011500    ; 00480: v_readlane_b32 s63, v0 /*v256*/, 10
    dd 0xbedc00ff, 0xc0000001    ; 00488: s_mov_b32 s92, 0xc0000001
    dd 0x8111ff5d, 0x00001080    ; 00490: s_add_co_i32 s17, s93, 0x1080
    dd 0xbead0012    ; 00498: s_mov_b32 s45, s18
    dd 0xbeac005c    ; 0049c: s_mov_b32 s44, s92
    dd 0xbe94015c    ; 004a0: s_mov_b64 s[20:21], s[92:93]
    dd 0xbfcb000a    ; 004a4: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x0400505c    ; 004a8: tensor_load_to_lds s[92:95], s[80:87], s[0:3], s[4:7]
    dd 0x7e000000    ; 004b4: v_nop
    dd 0xbe96015e    ; 004b8: s_mov_b64 s[22:23], s[94:95]
    dd 0xbe950011    ; 004bc: s_mov_b32 s21, s17
    dd 0xbfcb000a    ; 004c0: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x0400382c    ; 004c4: tensor_load_to_lds s[44:47], s[56:63], s[0:3], s[4:7]
    dd 0x7e000000    ; 004d0: v_nop
    dd 0x812dff12, 0x00000080    ; 004d4: s_add_co_i32 s45, s18, 0x80
    dd 0xbfcb000a    ; 004dc: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x0c085014    ; 004e0: tensor_load_to_lds s[20:23], s[80:87], s[8:11], s[12:15]
    dd 0x7e000000    ; 004ec: v_nop
    dd 0xbfcb000a    ; 004f0: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x0c08382c    ; 004f4: tensor_load_to_lds s[44:47], s[56:63], s[8:11], s[12:15]
    dd 0x7e000000    ; 00500: v_nop
    dd 0xbe900080    ; 00504: s_mov_b32 s16, 0
    dd 0xd760005c, 0x02011900    ; 00508: v_readlane_b32 s92, v0 /*v256*/, 12
    dd 0xbf860100    ; 00510: s_set_vgpr_msb 0x100
    dd 0x8b107e10    ; 00514: s_and_b32 s16, s16, exec_lo
    dd 0x98108081    ; 00518: s_cselect_b32 s16, 1, 0
    dd 0xbf870009    ; 0051c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbf078110    ; 00520: s_cmp_lg_u32 s16, 1
    dd 0xbfa20053    ; 00524: s_cbranch_scc1 83
    dd 0xbf028034    ; 00528: s_cmp_gt_i32 s52, 0
    dd 0xbf860001    ; 0052c: s_set_vgpr_msb 1
    dd 0xd7600019, 0x02011700    ; 00530: v_readlane_b32 s25, v0 /*v256*/, 11
    dd 0x981c4a00    ; 00538: s_cselect_b32 s28, s0, s74
    dd 0xbf028134    ; 0053c: s_cmp_gt_i32 s52, 1
    dd 0xd7600038, 0x02010700    ; 00540: v_readlane_b32 s56, v0 /*v256*/, 3
    dd 0x981d4a01    ; 00548: s_cselect_b32 s29, s1, s74
    dd 0xbf028234    ; 0054c: s_cmp_gt_i32 s52, 2
    dd 0xd7600039, 0x02010900    ; 00550: v_readlane_b32 s57, v0 /*v256*/, 4
    dd 0x981e4a02    ; 00558: s_cselect_b32 s30, s2, s74
    dd 0xbf028334    ; 0055c: s_cmp_gt_i32 s52, 3
    dd 0xd760003a, 0x02010b00    ; 00560: v_readlane_b32 s58, v0 /*v256*/, 5
    dd 0x981f4a03    ; 00568: s_cselect_b32 s31, s3, s74
    dd 0xbf028434    ; 0056c: s_cmp_gt_i32 s52, 4
    dd 0xd760003b, 0x02010d00    ; 00570: v_readlane_b32 s59, v0 /*v256*/, 6
    dd 0x98244a04    ; 00578: s_cselect_b32 s36, s4, s74
    dd 0xbf028534    ; 0057c: s_cmp_gt_i32 s52, 5
    dd 0xd760003c, 0x02010f00    ; 00580: v_readlane_b32 s60, v0 /*v256*/, 7
    dd 0x98254a05    ; 00588: s_cselect_b32 s37, s5, s74
    dd 0xbf028634    ; 0058c: s_cmp_gt_i32 s52, 6
    dd 0xd760003d, 0x02011100    ; 00590: v_readlane_b32 s61, v0 /*v256*/, 8
    dd 0x98264a06    ; 00598: s_cselect_b32 s38, s6, s74
    dd 0xbf028734    ; 0059c: s_cmp_gt_i32 s52, 7
    dd 0xd760003e, 0x02011300    ; 005a0: v_readlane_b32 s62, v0 /*v256*/, 9
    dd 0xd760003f, 0x02011500    ; 005a8: v_readlane_b32 s63, v0 /*v256*/, 10
    dd 0xbedc00ff, 0xc0000001    ; 005b0: s_mov_b32 s92, 0xc0000001
    dd 0x98274a07    ; 005b8: s_cselect_b32 s39, s7, s74
    dd 0xbead0019    ; 005bc: s_mov_b32 s45, s25
    dd 0xbeac005c    ; 005c0: s_mov_b32 s44, s92
    dd 0xbf028834    ; 005c4: s_cmp_gt_i32 s52, 8
    dd 0xbfcb000a    ; 005c8: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x241c505c    ; 005cc: tensor_load_to_lds s[92:95], s[80:87], s[28:31], s[36:39]
    dd 0x7e000000    ; 005d8: v_nop
    dd 0xbfcb000a    ; 005dc: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x241c382c    ; 005e0: tensor_load_to_lds s[44:47], s[56:63], s[28:31], s[36:39]
    dd 0x7e000000    ; 005ec: v_nop
    dd 0x981c4a08    ; 005f0: s_cselect_b32 s28, s8, s74
    dd 0xbf028934    ; 005f4: s_cmp_gt_i32 s52, 9
    dd 0xbe94015c    ; 005f8: s_mov_b64 s[20:21], s[92:93]
    dd 0x981d4a09    ; 005fc: s_cselect_b32 s29, s9, s74
    dd 0xbf028a34    ; 00600: s_cmp_gt_i32 s52, 10
    dd 0xbe93004a    ; 00604: s_mov_b32 s19, s74
    dd 0x981e4a0a    ; 00608: s_cselect_b32 s30, s10, s74
    dd 0xbf028b34    ; 0060c: s_cmp_gt_i32 s52, 11
    dd 0xbe96015e    ; 00610: s_mov_b64 s[22:23], s[94:95]
    dd 0x981f4a0b    ; 00614: s_cselect_b32 s31, s11, s74
    dd 0xbf028c34    ; 00618: s_cmp_gt_i32 s52, 12
    dd 0xd760005c, 0x02011900    ; 0061c: v_readlane_b32 s92, v0 /*v256*/, 12
    dd 0x98104a0c    ; 00624: s_cselect_b32 s16, s12, s74
    dd 0xbf028d34    ; 00628: s_cmp_gt_i32 s52, 13
    dd 0x98114a0d    ; 0062c: s_cselect_b32 s17, s13, s74
    dd 0xbf068f34    ; 00630: s_cmp_eq_u32 s52, 15
    dd 0x98124a0e    ; 00634: s_cselect_b32 s18, s14, s74
    dd 0x8115ff5d, 0x00001080    ; 00638: s_add_co_i32 s21, s93, 0x1080
    dd 0x812dff19, 0x00000080    ; 00640: s_add_co_i32 s45, s25, 0x80
    dd 0xbfcb000a    ; 00648: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x101c5014    ; 0064c: tensor_load_to_lds s[20:23], s[80:87], s[28:31], s[16:19]
    dd 0x7e000000    ; 00658: v_nop
    dd 0xbfcb000a    ; 0065c: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x101c382c    ; 00660: tensor_load_to_lds s[44:47], s[56:63], s[28:31], s[16:19]
    dd 0x7e000000    ; 0066c: v_nop
    dd 0xbf860100    ; 00670: s_set_vgpr_msb 0x100
    dd 0xbe920080    ; 00674: s_mov_b32 s18, 0
    dd 0x8c11ff4e, 0x00001500    ; 00678: s_or_b32 s17, s78, 0x1500
    dd 0xbf860040    ; 00680: s_set_vgpr_msb 64
    dd 0xd7610000, 0x02011a10    ; 00684: v_writelane_b32 v0 /*v256*/, s16, 13
    dd 0x8c25ff4e, 0x00000400    ; 0068c: s_or_b32 s37, s78, 0x400
    dd 0xd7610000, 0x02011c11    ; 00694: v_writelane_b32 v0 /*v256*/, s17, 14
    dd 0xd7610000, 0x02011e12    ; 0069c: v_writelane_b32 v0 /*v256*/, s18, 15
    dd 0xd7610000, 0x02012013    ; 006a4: v_writelane_b32 v0 /*v256*/, s19, 16
    dd 0x8b107e12    ; 006ac: s_and_b32 s16, s18, exec_lo
    dd 0x98108081    ; 006b0: s_cselect_b32 s16, 1, 0
    dd 0xbf870009    ; 006b4: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbf078110    ; 006b8: s_cmp_lg_u32 s16, 1
    dd 0xbf864000    ; 006bc: s_set_vgpr_msb 0x4000
    dd 0xbfa20106    ; 006c0: s_cbranch_scc1 262
    dd 0xbe9700c1    ; 006c4: s_mov_b32 s23, -1
    dd 0x8b6a187e    ; 006c8: s_and_b32 vcc_lo, exec_lo, s24
    dd 0xbfa3005d    ; 006cc: s_cbranch_vccz 93
    dd 0xbe970080    ; 006d0: s_mov_b32 s23, 0
    dd 0x80901749    ; 006d4: s_sub_co_u32 s16, s73, s23
    dd 0x8a1b8010    ; 006d8: s_max_i32 s27, s16, 0
    dd 0x8b10ff29, 0x01ffffff    ; 006dc: s_and_b32 s16, s41, 0x1ffffff
    dd 0x8b19ff2b, 0x01ffffff    ; 006e4: s_and_b32 s25, s43, 0x1ffffff
    dd 0xbf860041    ; 006ec: s_set_vgpr_msb 0x41
    dd 0xd760003c, 0x02011b00    ; 006f0: v_readlane_b32 s60, v0 /*v256*/, 13
    dd 0x8c27ff10, 0x80000000    ; 006f8: s_or_b32 s39, s16, 0x80000000
    dd 0xb0100100    ; 00700: s_movk_i32 s16, 0x100
    dd 0xd760003f, 0x02012100    ; 00704: v_readlane_b32 s63, v0 /*v256*/, 16
    dd 0x80901710    ; 0070c: s_sub_co_u32 s16, s16, s23
    dd 0x8a1a8010    ; 00710: s_max_i32 s26, s16, 0
    dd 0x8c3fff19, 0x80000000    ; 00714: s_or_b32 s63, s25, 0x80000000
    dd 0xbe9900a0    ; 0071c: s_mov_b32 s25, 32
    dd 0x8411901a    ; 00720: s_lshl_b32 s17, s26, 16
    dd 0x8592901a    ; 00724: s_lshr_b64 s[18:19], s[26:27], 16
    dd 0x8518901b    ; 00728: s_lshr_b32 s24, s27, 16
    dd 0x80991719    ; 0072c: s_sub_co_u32 s25, s25, s23
    dd 0x8a1a8019    ; 00730: s_max_i32 s26, s25, 0
    dd 0x86109f59    ; 00734: s_ashr_i32 s16, s89, 31
    dd 0xd760003d, 0x02011d00    ; 00738: v_readlane_b32 s61, v0 /*v256*/, 14
    dd 0x8419901a    ; 00740: s_lshl_b32 s25, s26, 16
    dd 0x859a901a    ; 00744: s_lshr_b64 s[26:27], s[26:27], 16
    dd 0x8c13ff18, 0x01000000    ; 00748: s_or_b32 s19, s24, 0x1000000
    dd 0xbe940088    ; 00750: s_mov_b32 s20, 8
    dd 0xbea400ff, 0xc0000001    ; 00754: s_mov_b32 s36, 0xc0000001
    dd 0x8c1bff18, 0x00200000    ; 0075c: s_or_b32 s27, s24, 0x200000
    dd 0x86189f5a    ; 00764: s_ashr_i32 s24, s90, 31
    dd 0x8b16ff10, 0x0000ffff    ; 00768: s_and_b32 s22, s16, 0xffff
    dd 0xbe9000ff, 0x07500000    ; 00770: s_mov_b32 s16, 0x7500000
    dd 0xbe950059    ; 00778: s_mov_b32 s21, s89
    dd 0xbea60028    ; 0077c: s_mov_b32 s38, s40
    dd 0xd760003e, 0x02011f00    ; 00780: v_readlane_b32 s62, v0 /*v256*/, 15
    dd 0x8b1eff18, 0x0000ffff    ; 00788: s_and_b32 s30, s24, 0xffff
    dd 0xbe980017    ; 00790: s_mov_b32 s24, s23
    dd 0xbe9c0014    ; 00794: s_mov_b32 s28, s20
    dd 0xbe9d005a    ; 00798: s_mov_b32 s29, s90
    dd 0xbe9f0017    ; 0079c: s_mov_b32 s31, s23
    dd 0xbebc0024    ; 007a0: s_mov_b32 s60, s36
    dd 0xbebe002a    ; 007a4: s_mov_b32 s62, s42
    dd 0xbfcb000a    ; 007a8: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x04001024    ; 007ac: tensor_load_to_lds s[36:39], s[16:23], s[0:3], s[4:7]
    dd 0x7e000000    ; 007b8: v_nop
    dd 0x8139ff25, 0x00000880    ; 007bc: s_add_co_i32 s57, s37, 0x880
    dd 0xbeb80024    ; 007c4: s_mov_b32 s56, s36
    dd 0xbeba0028    ; 007c8: s_mov_b32 s58, s40
    dd 0xbebb0027    ; 007cc: s_mov_b32 s59, s39
    dd 0xbfcb000a    ; 007d0: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x0400183c    ; 007d4: tensor_load_to_lds s[60:63], s[24:31], s[0:3], s[4:7]
    dd 0x7e000000    ; 007e0: v_nop
    dd 0xbfcb000a    ; 007e4: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x0c081038    ; 007e8: tensor_load_to_lds s[56:59], s[16:23], s[8:11], s[12:15]
    dd 0x7e000000    ; 007f4: v_nop
    dd 0x8111ff3d, 0x00000100    ; 007f8: s_add_co_i32 s17, s61, 0x100
    dd 0xbe900024    ; 00800: s_mov_b32 s16, s36
    dd 0xbe92002a    ; 00804: s_mov_b32 s18, s42
    dd 0xd7610000, 0x02011a3c    ; 00808: v_writelane_b32 v0 /*v256*/, s60, 13
    dd 0xbe93003f    ; 00810: s_mov_b32 s19, s63
    dd 0xbfcb000a    ; 00814: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x0c081810    ; 00818: tensor_load_to_lds s[16:19], s[24:31], s[8:11], s[12:15]
    dd 0x7e000000    ; 00824: v_nop
    dd 0xd7610000, 0x02011c3d    ; 00828: v_writelane_b32 v0 /*v256*/, s61, 14
    dd 0xd7610000, 0x02011e3e    ; 00830: v_writelane_b32 v0 /*v256*/, s62, 15
    dd 0xd7610000, 0x0201203f    ; 00838: v_writelane_b32 v0 /*v256*/, s63, 16
    dd 0xbf864100    ; 00840: s_set_vgpr_msb 0x4100
    dd 0x8b0f7e17    ; 00844: s_and_b32 s15, s23, exec_lo
    dd 0x980f8081    ; 00848: s_cselect_b32 s15, 1, 0
    dd 0xbf870009    ; 0084c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbf07810f    ; 00850: s_cmp_lg_u32 s15, 1
    dd 0xbfa200a1    ; 00854: s_cbranch_scc1 161
    dd 0xbf048134    ; 00858: s_cmp_lt_i32 s52, 1
    dd 0xbfa212fb    ; 0085c: s_cbranch_scc1 4859
    dd 0xbf048234    ; 00860: s_cmp_lt_i32 s52, 2
    dd 0xbfa212fc    ; 00864: s_cbranch_scc1 4860
    dd 0xbf048334    ; 00868: s_cmp_lt_i32 s52, 3
    dd 0xbfa212fd    ; 0086c: s_cbranch_scc1 4861
    dd 0xbf048434    ; 00870: s_cmp_lt_i32 s52, 4
    dd 0xbfa212fe    ; 00874: s_cbranch_scc1 4862
    dd 0xbf048534    ; 00878: s_cmp_lt_i32 s52, 5
    dd 0xbfa212ff    ; 0087c: s_cbranch_scc1 4863
    dd 0xbf048634    ; 00880: s_cmp_lt_i32 s52, 6
    dd 0xbfa21300    ; 00884: s_cbranch_scc1 4864
    dd 0xbf048734    ; 00888: s_cmp_lt_i32 s52, 7
    dd 0xbfa21301    ; 0088c: s_cbranch_scc1 4865
    dd 0xbf048834    ; 00890: s_cmp_lt_i32 s52, 8
    dd 0xbfa10001    ; 00894: s_cbranch_scc0 1
    dd 0xbe870049    ; 00898: s_mov_b32 s7, s73
    dd 0x8b0fff29, 0x01ffffff    ; 0089c: s_and_b32 s15, s41, 0x1ffffff
    dd 0xbe970080    ; 008a4: s_mov_b32 s23, 0
    dd 0xb0110100    ; 008a8: s_movk_i32 s17, 0x100
    dd 0x86129f59    ; 008ac: s_ashr_i32 s18, s89, 31
    dd 0x8b13ff2b, 0x01ffffff    ; 008b0: s_and_b32 s19, s43, 0x1ffffff
    dd 0x8c27ff0f, 0x80000000    ; 008b8: s_or_b32 s39, s15, 0x80000000
    dd 0xbf860041    ; 008c0: s_set_vgpr_msb 0x41
    dd 0xd7600038, 0x02011b00    ; 008c4: v_readlane_b32 s56, v0 /*v256*/, 13
    dd 0x808f1749    ; 008cc: s_sub_co_u32 s15, s73, s23
    dd 0x86159f5a    ; 008d0: s_ashr_i32 s21, s90, 31
    dd 0xd7600039, 0x02011d00    ; 008d4: v_readlane_b32 s57, v0 /*v256*/, 14
    dd 0xd760003b, 0x02012100    ; 008dc: v_readlane_b32 s59, v0 /*v256*/, 16
    dd 0x80911711    ; 008e4: s_sub_co_u32 s17, s17, s23
    dd 0x8a1b800f    ; 008e8: s_max_i32 s27, s15, 0
    dd 0x850f901b    ; 008ec: s_lshr_b32 s15, s27, 16
    dd 0x8a1a8011    ; 008f0: s_max_i32 s26, s17, 0
    dd 0xbe940088    ; 008f4: s_mov_b32 s20, 8
    dd 0xbea400ff, 0xc0000001    ; 008f8: s_mov_b32 s36, 0xc0000001
    dd 0xbe9800a0    ; 00900: s_mov_b32 s24, 32
    dd 0x8b16ff12, 0x0000ffff    ; 00904: s_and_b32 s22, s18, 0xffff
    dd 0x8c3bff13, 0x80000000    ; 0090c: s_or_b32 s59, s19, 0x80000000
    dd 0x80991718    ; 00914: s_sub_co_u32 s25, s24, s23
    dd 0x8411901a    ; 00918: s_lshl_b32 s17, s26, 16
    dd 0x8592901a    ; 0091c: s_lshr_b64 s[18:19], s[26:27], 16
    dd 0x8a1a8019    ; 00920: s_max_i32 s26, s25, 0
    dd 0xbe9000ff, 0x07500000    ; 00924: s_mov_b32 s16, 0x7500000
    dd 0xd760003a, 0x02011f00    ; 0092c: v_readlane_b32 s58, v0 /*v256*/, 15
    dd 0x8b1eff15, 0x0000ffff    ; 00934: s_and_b32 s30, s21, 0xffff
    dd 0xbe950059    ; 0093c: s_mov_b32 s21, s89
    dd 0xbea60028    ; 00940: s_mov_b32 s38, s40
    dd 0x8c13ff0f, 0x01000000    ; 00944: s_or_b32 s19, s15, 0x1000000
    dd 0x8419901a    ; 0094c: s_lshl_b32 s25, s26, 16
    dd 0x859a901a    ; 00950: s_lshr_b64 s[26:27], s[26:27], 16
    dd 0xbe9d005a    ; 00954: s_mov_b32 s29, s90
    dd 0xbeba002a    ; 00958: s_mov_b32 s58, s42
    dd 0xbe980017    ; 0095c: s_mov_b32 s24, s23
    dd 0xbe9c0014    ; 00960: s_mov_b32 s28, s20
    dd 0xbe9f0017    ; 00964: s_mov_b32 s31, s23
    dd 0xbeb80024    ; 00968: s_mov_b32 s56, s36
    dd 0x8c1bff0f, 0x00200000    ; 0096c: s_or_b32 s27, s15, 0x200000
    dd 0xbfcb000a    ; 00974: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x04001024    ; 00978: tensor_load_to_lds s[36:39], s[16:23], s[0:3], s[4:7]
    dd 0x7e000000    ; 00984: v_nop
    dd 0xbfcb000a    ; 00988: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x04001838    ; 0098c: tensor_load_to_lds s[56:59], s[24:31], s[0:3], s[4:7]
    dd 0x7e000000    ; 00998: v_nop
    dd 0xbe910039    ; 0099c: s_mov_b32 s17, s57
    dd 0xbe93003b    ; 009a0: s_mov_b32 s19, s59
    dd 0xd7610000, 0x02011a10    ; 009a4: v_writelane_b32 v0 /*v256*/, s16, 13
    dd 0xbf048934    ; 009ac: s_cmp_lt_i32 s52, 9
    dd 0xd7610000, 0x02011c11    ; 009b0: v_writelane_b32 v0 /*v256*/, s17, 14
    dd 0xd7610000, 0x02011e12    ; 009b8: v_writelane_b32 v0 /*v256*/, s18, 15
    dd 0xd7610000, 0x02012013    ; 009c0: v_writelane_b32 v0 /*v256*/, s19, 16
    dd 0xbf864100    ; 009c8: s_set_vgpr_msb 0x4100
    dd 0xbfa212b5    ; 009cc: s_cbranch_scc1 4789
    dd 0xbf048a34    ; 009d0: s_cmp_lt_i32 s52, 10
    dd 0xbfa212b6    ; 009d4: s_cbranch_scc1 4790
    dd 0xbf048b34    ; 009d8: s_cmp_lt_i32 s52, 11
    dd 0xbfa212b7    ; 009dc: s_cbranch_scc1 4791
    dd 0xbf048c34    ; 009e0: s_cmp_lt_i32 s52, 12
    dd 0xbfa212b8    ; 009e4: s_cbranch_scc1 4792
    dd 0xbf048d34    ; 009e8: s_cmp_lt_i32 s52, 13
    dd 0xbfa212b9    ; 009ec: s_cbranch_scc1 4793
    dd 0xbf048e34    ; 009f0: s_cmp_lt_i32 s52, 14
    dd 0xbfa212ba    ; 009f4: s_cbranch_scc1 4794
    dd 0xbf078f34    ; 009f8: s_cmp_lg_u32 s52, 15
    dd 0xbfa10001    ; 009fc: s_cbranch_scc0 1
    dd 0xbe8e0049    ; 00a00: s_mov_b32 s14, s73
    dd 0xb0040100    ; 00a04: s_movk_i32 s4, 0x100
    dd 0xbe8500a0    ; 00a08: s_mov_b32 s5, 32
    dd 0x80861749    ; 00a0c: s_sub_co_u32 s6, s73, s23
    dd 0xbf860001    ; 00a10: s_set_vgpr_msb 1
    dd 0xd7600018, 0x02011b00    ; 00a14: v_readlane_b32 s24, v0 /*v256*/, 13
    dd 0x80841704    ; 00a1c: s_sub_co_u32 s4, s4, s23
    dd 0x80871705    ; 00a20: s_sub_co_u32 s7, s5, s23
    dd 0x8a058006    ; 00a24: s_max_i32 s5, s6, 0
    dd 0x85069005    ; 00a28: s_lshr_b32 s6, s5, 16
    dd 0xd7600019, 0x02011d00    ; 00a2c: v_readlane_b32 s25, v0 /*v256*/, 14
    dd 0xd760001b, 0x02012100    ; 00a34: v_readlane_b32 s27, v0 /*v256*/, 16
    dd 0x8a048004    ; 00a3c: s_max_i32 s4, s4, 0
    dd 0x85929004    ; 00a40: s_lshr_b64 s[18:19], s[4:5], 16
    dd 0xbe9000ff, 0x07500000    ; 00a44: s_mov_b32 s16, 0x7500000
    dd 0x8101ff25, 0x00000880    ; 00a4c: s_add_co_i32 s1, s37, 0x880
    dd 0xbe8000ff, 0xc0000001    ; 00a54: s_mov_b32 s0, 0xc0000001
    dd 0xbe950059    ; 00a5c: s_mov_b32 s21, s89
    dd 0xbe8f0049    ; 00a60: s_mov_b32 s15, s73
    dd 0xbe820028    ; 00a64: s_mov_b32 s2, s40
    dd 0xbe830027    ; 00a68: s_mov_b32 s3, s39
    dd 0x84119004    ; 00a6c: s_lshl_b32 s17, s4, 16
    dd 0x8c13ff06, 0x01000000    ; 00a70: s_or_b32 s19, s6, 0x1000000
    dd 0x8a048007    ; 00a78: s_max_i32 s4, s7, 0
    dd 0xbfcb000a    ; 00a7c: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x0c081000    ; 00a80: tensor_load_to_lds s[0:3], s[16:23], s[8:11], s[12:15]
    dd 0x7e000000    ; 00a8c: v_nop
    dd 0x85929004    ; 00a90: s_lshr_b64 s[18:19], s[4:5], 16
    dd 0xbe900017    ; 00a94: s_mov_b32 s16, s23
    dd 0x84119004    ; 00a98: s_lshl_b32 s17, s4, 16
    dd 0xbe95005a    ; 00a9c: s_mov_b32 s21, s90
    dd 0xbe96001e    ; 00aa0: s_mov_b32 s22, s30
    dd 0xbe83001b    ; 00aa4: s_mov_b32 s3, s27
    dd 0x8101ff19, 0x00000100    ; 00aa8: s_add_co_i32 s1, s25, 0x100
    dd 0xbe82002a    ; 00ab0: s_mov_b32 s2, s42
    dd 0x8c13ff06, 0x00200000    ; 00ab4: s_or_b32 s19, s6, 0x200000
    dd 0xd760001a, 0x02011f00    ; 00abc: v_readlane_b32 s26, v0 /*v256*/, 15
    dd 0xbfcb000a    ; 00ac4: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x0c081000    ; 00ac8: tensor_load_to_lds s[0:3], s[16:23], s[8:11], s[12:15]
    dd 0x7e000000    ; 00ad4: v_nop
    dd 0xbf860100    ; 00ad8: s_set_vgpr_msb 0x100
    dd 0x36b0009f    ; 00adc: v_and_b32_e32 v88, 31, v0
    dd 0xbf02c04c    ; 00ae0: s_cmp_gt_i32 s76, 64
    dd 0x36b20090    ; 00ae4: v_and_b32_e32 v89, 16, v0
    dd 0x98006880    ; 00ae8: s_cselect_b32 s0, 0, s104
    dd 0x98016b4c    ; 00aec: s_cselect_b32 s1, s76, vcc_hi
    dd 0x98178080    ; 00af0: s_cselect_b32 s23, 0, 0
    dd 0x98164b47    ; 00af4: s_cselect_b32 s22, s71, s75
    dd 0x98154531    ; 00af8: s_cselect_b32 s21, s49, s69
    dd 0x98144430    ; 00afc: s_cselect_b32 s20, s48, s68
    dd 0x84028800    ; 00b00: s_lshl_b32 s2, s0, 8
    dd 0x84008600    ; 00b04: s_lshl_b32 s0, s0, 6
    dd 0x81814d01    ; 00b08: s_sub_co_i32 s1, s1, s77
    dd 0xbf88ff83    ; 00b0c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd7016a02, 0x02012158    ; 00b10: v_sub_co_u32 v2, vcc_lo, v88, 16
    dd 0x81820262    ; 00b18: s_sub_co_i32 s2, s98, s2
    dd 0x81000100    ; 00b1c: s_add_co_i32 s0, s0, s1
    dd 0x8111ff02, 0x00000100    ; 00b20: s_add_co_i32 s17, s2, 0x100
    dd 0x81a4c000    ; 00b28: s_sub_co_i32 s36, s0, 64
    dd 0xf412800a, 0x22000000    ; 00b2c: s_buffer_load_b512 s[0:15], s[20:23], s17 offset:0x0 nv
    dd 0xbfcb0004    ; 00b34: s_wait_tensorcnt 0x4
    dd 0xbf860040    ; 00b38: s_set_vgpr_msb 64
    dd 0xbe804ec1    ; 00b3c: s_barrier_signal -1
    dd 0x020cb102    ; 00b40: v_cndmask_b32_e32 v6 /*v262*/, v2, v88, vcc_lo
    dd 0xbf028f24    ; 00b44: s_cmp_gt_i32 s36, 15
    dd 0xbe9000c1    ; 00b48: s_mov_b32 s16, -1
    dd 0x981880c1    ; 00b4c: s_cselect_b32 s24, -1, 0
    dd 0xbf04ff4c, 0x00000041    ; 00b50: s_cmp_lt_i32 s76, 0x41
    dd 0xbf864004    ; 00b58: s_set_vgpr_msb 0x4004
    dd 0x12b60cff, 0x00000210    ; 00b5c: v_mul_i32_i24_e32 v91, 0x210, v6 /*v262*/
    dd 0xbf860400    ; 00b64: s_set_vgpr_msb 0x400
    dd 0xbf870001    ; 00b68: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd6550002, 0x03feb35b, 0x00023300    ; 00b6c: v_add3_u32 v2, v91, v89, 0x23300
    dd 0xbf94ffff    ; 00b78: s_barrier_wait 0xffff
    dd 0xbf880f9f    ; 00b7c: s_wait_alu depctr_va_vdst(0)
    dd 0xbf860040    ; 00b80: s_set_vgpr_msb 64
    dd 0xdbfc0000, 0x62000002    ; 00b84: ds_load_b128 v[98:101] /*v[354:357]*/, v2
    dd 0xdbfc0020, 0x66000002    ; 00b8c: ds_load_b128 v[102:105] /*v[358:361]*/, v2 offset:32
    dd 0xdbfc0040, 0x6a000002    ; 00b94: ds_load_b128 v[106:109] /*v[362:365]*/, v2 offset:64
    dd 0xdbfc0060, 0x6e000002    ; 00b9c: ds_load_b128 v[110:113] /*v[366:369]*/, v2 offset:96
    dd 0xdbfc0080, 0x72000002    ; 00ba4: ds_load_b128 v[114:117] /*v[370:373]*/, v2 offset:128
    dd 0xdbfc00a0, 0x76000002    ; 00bac: ds_load_b128 v[118:121] /*v[374:377]*/, v2 offset:160
    dd 0xdbfc00c0, 0x7a000002    ; 00bb4: ds_load_b128 v[122:125] /*v[378:381]*/, v2 offset:192
    dd 0xdbfc00e0, 0x7e000002    ; 00bbc: ds_load_b128 v[126:129] /*v[382:385]*/, v2 offset:224
    dd 0xbf864000    ; 00bc4: s_set_vgpr_msb 0x4000
    dd 0xdbfc0100, 0x62000002    ; 00bc8: ds_load_b128 v[98:101], v2 offset:256
    dd 0xdbfc0120, 0x66000002    ; 00bd0: ds_load_b128 v[102:105], v2 offset:288
    dd 0xdbfc0140, 0x6a000002    ; 00bd8: ds_load_b128 v[106:109], v2 offset:320
    dd 0xdbfc0160, 0x6e000002    ; 00be0: ds_load_b128 v[110:113], v2 offset:352
    dd 0xdbfc0180, 0x72000002    ; 00be8: ds_load_b128 v[114:117], v2 offset:384
    dd 0xdbfc01a0, 0x76000002    ; 00bf0: ds_load_b128 v[118:121], v2 offset:416
    dd 0xdbfc01c0, 0x7a000002    ; 00bf8: ds_load_b128 v[122:125], v2 offset:448
    dd 0xdbfc01e0, 0x7e000002    ; 00c00: ds_load_b128 v[126:129], v2 offset:480
    dd 0xbfc70000    ; 00c08: s_wait_kmcnt 0x0
    dd 0xbfa100a1    ; 00c0c: s_cbranch_scc0 161
    dd 0x8b6a187e    ; 00c10: s_and_b32 vcc_lo, exec_lo, s24
    dd 0xbfa3003b    ; 00c14: s_cbranch_vccz 59
    dd 0xbf860001    ; 00c18: s_set_vgpr_msb 1
    dd 0xd7600013, 0x02011700    ; 00c1c: v_readlane_b32 s19, v0 /*v256*/, 11
    dd 0xbedc00ff, 0xc0000001    ; 00c24: s_mov_b32 s92, 0xc0000001
    dd 0xd7600034, 0x02010700    ; 00c2c: v_readlane_b32 s52, v0 /*v256*/, 3
    dd 0x8111ff5d, 0x00008800    ; 00c34: s_add_co_i32 s17, s93, 0x8800
    dd 0xd7600035, 0x02010900    ; 00c3c: v_readlane_b32 s53, v0 /*v256*/, 4
    dd 0xd7600036, 0x02010b00    ; 00c44: v_readlane_b32 s54, v0 /*v256*/, 5
    dd 0xd7600037, 0x02010d00    ; 00c4c: v_readlane_b32 s55, v0 /*v256*/, 6
    dd 0xd7600038, 0x02010f00    ; 00c54: v_readlane_b32 s56, v0 /*v256*/, 7
    dd 0xd7600039, 0x02011100    ; 00c5c: v_readlane_b32 s57, v0 /*v256*/, 8
    dd 0xd760003a, 0x02011300    ; 00c64: v_readlane_b32 s58, v0 /*v256*/, 9
    dd 0xd760003b, 0x02011500    ; 00c6c: v_readlane_b32 s59, v0 /*v256*/, 10
    dd 0xbe94015c    ; 00c74: s_mov_b64 s[20:21], s[92:93]
    dd 0xbe96015e    ; 00c78: s_mov_b64 s[22:23], s[94:95]
    dd 0x8112ff5d, 0x00009880    ; 00c7c: s_add_co_i32 s18, s93, 0x9880
    dd 0xbe950011    ; 00c84: s_mov_b32 s21, s17
    dd 0x812dff13, 0x00008800    ; 00c88: s_add_co_i32 s45, s19, 0x8800
    dd 0xbeac005c    ; 00c90: s_mov_b32 s44, s92
    dd 0xbe9c015c    ; 00c94: s_mov_b64 s[28:29], s[92:93]
    dd 0xbe9e015e    ; 00c98: s_mov_b64 s[30:31], s[94:95]
    dd 0xbe9d0012    ; 00c9c: s_mov_b32 s29, s18
    dd 0xd0710001, 0x7c000000, 0x04005014    ; 00ca0: tensor_load_to_lds s[20:23], s[80:87], s[0:3], s[4:7]
    dd 0x7e000000    ; 00cac: v_nop
    dd 0xbfcb000a    ; 00cb0: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x0400342c    ; 00cb4: tensor_load_to_lds s[44:47], s[52:59], s[0:3], s[4:7]
    dd 0x7e000000    ; 00cc0: v_nop
    dd 0x812dff13, 0x00008880    ; 00cc4: s_add_co_i32 s45, s19, 0x8880
    dd 0xbfcb000a    ; 00ccc: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x0c08501c    ; 00cd0: tensor_load_to_lds s[28:31], s[80:87], s[8:11], s[12:15]
    dd 0x7e000000    ; 00cdc: v_nop
    dd 0xbfcb000a    ; 00ce0: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x0c08342c    ; 00ce4: tensor_load_to_lds s[44:47], s[52:59], s[8:11], s[12:15]
    dd 0x7e000000    ; 00cf0: v_nop
    dd 0xd760005c, 0x02011900    ; 00cf4: v_readlane_b32 s92, v0 /*v256*/, 12
    dd 0xbe900080    ; 00cfc: s_mov_b32 s16, 0
    dd 0xbf860100    ; 00d00: s_set_vgpr_msb 0x100
    dd 0x8b107e10    ; 00d04: s_and_b32 s16, s16, exec_lo
    dd 0x98108081    ; 00d08: s_cselect_b32 s16, 1, 0
    dd 0xbf870009    ; 00d0c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbf078110    ; 00d10: s_cmp_lg_u32 s16, 1
    dd 0xbfa2005e    ; 00d14: s_cbranch_scc1 94
    dd 0xbf028024    ; 00d18: s_cmp_gt_i32 s36, 0
    dd 0xbf860001    ; 00d1c: s_set_vgpr_msb 1
    dd 0xd7600019, 0x02011700    ; 00d20: v_readlane_b32 s25, v0 /*v256*/, 11
    dd 0x981c4a00    ; 00d28: s_cselect_b32 s28, s0, s74
    dd 0xbf028124    ; 00d2c: s_cmp_gt_i32 s36, 1
    dd 0xbedc00ff, 0xc0000001    ; 00d30: s_mov_b32 s92, 0xc0000001
    dd 0x981d4a01    ; 00d38: s_cselect_b32 s29, s1, s74
    dd 0xbf028224    ; 00d3c: s_cmp_gt_i32 s36, 2
    dd 0xbeb4015c    ; 00d40: s_mov_b64 s[52:53], s[92:93]
    dd 0x981e4a02    ; 00d44: s_cselect_b32 s30, s2, s74
    dd 0xbf028324    ; 00d48: s_cmp_gt_i32 s36, 3
    dd 0xbe9a0160    ; 00d4c: s_mov_b64 s[26:27], s[96:97]
    dd 0x981f4a03    ; 00d50: s_cselect_b32 s31, s3, s74
    dd 0xbf028424    ; 00d54: s_cmp_gt_i32 s36, 4
    dd 0xbea60062    ; 00d58: s_mov_b32 s38, s98
    dd 0x98384a04    ; 00d5c: s_cselect_b32 s56, s4, s74
    dd 0xbf028524    ; 00d60: s_cmp_gt_i32 s36, 5
    dd 0xbea70063    ; 00d64: s_mov_b32 s39, s99
    dd 0x98394a05    ; 00d68: s_cselect_b32 s57, s5, s74
    dd 0xbf028624    ; 00d6c: s_cmp_gt_i32 s36, 6
    dd 0xd7600060, 0x02010700    ; 00d70: v_readlane_b32 s96, v0 /*v256*/, 3
    dd 0x983a4a06    ; 00d78: s_cselect_b32 s58, s6, s74
    dd 0xbf028724    ; 00d7c: s_cmp_gt_i32 s36, 7
    dd 0xd7600061, 0x02010900    ; 00d80: v_readlane_b32 s97, v0 /*v256*/, 4
    dd 0x983b4a07    ; 00d88: s_cselect_b32 s59, s7, s74
    dd 0x8135ff5d, 0x00008800    ; 00d8c: s_add_co_i32 s53, s93, 0x8800
    dd 0x812dff19, 0x00008800    ; 00d94: s_add_co_i32 s45, s25, 0x8800
    dd 0xbf028824    ; 00d9c: s_cmp_gt_i32 s36, 8
    dd 0xd7600062, 0x02010b00    ; 00da0: v_readlane_b32 s98, v0 /*v256*/, 5
    dd 0x983c4a08    ; 00da8: s_cselect_b32 s60, s8, s74
    dd 0xbf028924    ; 00dac: s_cmp_gt_i32 s36, 9
    dd 0xd7600063, 0x02010d00    ; 00db0: v_readlane_b32 s99, v0 /*v256*/, 6
    dd 0x983d4a09    ; 00db8: s_cselect_b32 s61, s9, s74
    dd 0xbf028a24    ; 00dbc: s_cmp_gt_i32 s36, 10
    dd 0xd7600064, 0x02010f00    ; 00dc0: v_readlane_b32 s100, v0 /*v256*/, 7
    dd 0x983e4a0a    ; 00dc8: s_cselect_b32 s62, s10, s74
    dd 0xbf028b24    ; 00dcc: s_cmp_gt_i32 s36, 11
    dd 0xd7600065, 0x02011100    ; 00dd0: v_readlane_b32 s101, v0 /*v256*/, 8
    dd 0x983f4a0b    ; 00dd8: s_cselect_b32 s63, s11, s74
    dd 0xbf028c24    ; 00ddc: s_cmp_gt_i32 s36, 12
    dd 0xd7600066, 0x02011300    ; 00de0: v_readlane_b32 s102, v0 /*v256*/, 9
    dd 0xd7600067, 0x02011500    ; 00de8: v_readlane_b32 s103, v0 /*v256*/, 10
    dd 0x98104a0c    ; 00df0: s_cselect_b32 s16, s12, s74
    dd 0xbf028d24    ; 00df4: s_cmp_gt_i32 s36, 13
    dd 0xbeb6015e    ; 00df8: s_mov_b64 s[54:55], s[94:95]
    dd 0x98114a0d    ; 00dfc: s_cselect_b32 s17, s13, s74
    dd 0xbf068f24    ; 00e00: s_cmp_eq_u32 s36, 15
    dd 0xbeac005c    ; 00e04: s_mov_b32 s44, s92
    dd 0xbe94015c    ; 00e08: s_mov_b64 s[20:21], s[92:93]
    dd 0xbe93004a    ; 00e0c: s_mov_b32 s19, s74
    dd 0xbe96015e    ; 00e10: s_mov_b64 s[22:23], s[94:95]
    dd 0xbfcb000a    ; 00e14: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x381c5034    ; 00e18: tensor_load_to_lds s[52:55], s[80:87], s[28:31], s[56:59]
    dd 0x7e000000    ; 00e24: v_nop
    dd 0x98124a0e    ; 00e28: s_cselect_b32 s18, s14, s74
    dd 0x8115ff5d, 0x00009880    ; 00e2c: s_add_co_i32 s21, s93, 0x9880
    dd 0xbfcb000a    ; 00e34: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x381c602c    ; 00e38: tensor_load_to_lds s[44:47], s[96:103], s[28:31], s[56:59]
    dd 0x7e000000    ; 00e44: v_nop
    dd 0x812dff19, 0x00008880    ; 00e48: s_add_co_i32 s45, s25, 0x8880
    dd 0xbfcb000a    ; 00e50: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x103c5014    ; 00e54: tensor_load_to_lds s[20:23], s[80:87], s[60:63], s[16:19]
    dd 0x7e000000    ; 00e60: v_nop
    dd 0xbfcb000a    ; 00e64: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x103c602c    ; 00e68: tensor_load_to_lds s[44:47], s[96:103], s[60:63], s[16:19]
    dd 0x7e000000    ; 00e74: v_nop
    dd 0xd760005c, 0x02011900    ; 00e78: v_readlane_b32 s92, v0 /*v256*/, 12
    dd 0xbee30027    ; 00e80: s_mov_b32 s99, s39
    dd 0xbee20026    ; 00e84: s_mov_b32 s98, s38
    dd 0xbee0011a    ; 00e88: s_mov_b64 s[96:97], s[26:27]
    dd 0xbf860100    ; 00e8c: s_set_vgpr_msb 0x100
    dd 0xbe900080    ; 00e90: s_mov_b32 s16, 0
    dd 0xbf8704a9    ; 00e94: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x8b107e10    ; 00e98: s_and_b32 s16, s16, exec_lo
    dd 0x98108081    ; 00e9c: s_cselect_b32 s16, 1, 0
    dd 0xbf078110    ; 00ea0: s_cmp_lg_u32 s16, 1
    dd 0xbfa200f4    ; 00ea4: s_cbranch_scc1 244
    dd 0xbe9700c1    ; 00ea8: s_mov_b32 s23, -1
    dd 0x8b6a187e    ; 00eac: s_and_b32 vcc_lo, exec_lo, s24
    dd 0xbfa30056    ; 00eb0: s_cbranch_vccz 86
    dd 0xbf860001    ; 00eb4: s_set_vgpr_msb 1
    dd 0xd760001c, 0x02011b00    ; 00eb8: v_readlane_b32 s28, v0 /*v256*/, 13
    dd 0x8b11ff29, 0x01ffffff    ; 00ec0: s_and_b32 s17, s41, 0x1ffffff
    dd 0xd760001d, 0x02011d00    ; 00ec8: v_readlane_b32 s29, v0 /*v256*/, 14
    dd 0xb0120100    ; 00ed0: s_movk_i32 s18, 0x100
    dd 0x86139f59    ; 00ed4: s_ashr_i32 s19, s89, 31
    dd 0x86199f5a    ; 00ed8: s_ashr_i32 s25, s90, 31
    dd 0xbe970080    ; 00edc: s_mov_b32 s23, 0
    dd 0x8b15ff2b, 0x01ffffff    ; 00ee0: s_and_b32 s21, s43, 0x1ffffff
    dd 0xd760001e, 0x02011f00    ; 00ee8: v_readlane_b32 s30, v0 /*v256*/, 15
    dd 0x8c37ff11, 0x80000000    ; 00ef0: s_or_b32 s55, s17, 0x80000000
    dd 0x80911749    ; 00ef8: s_sub_co_u32 s17, s73, s23
    dd 0x80921712    ; 00efc: s_sub_co_u32 s18, s18, s23
    dd 0x8a1b8011    ; 00f00: s_max_i32 s27, s17, 0
    dd 0x8526901b    ; 00f04: s_lshr_b32 s38, s27, 16
    dd 0x8a1a8012    ; 00f08: s_max_i32 s26, s18, 0
    dd 0xbe940088    ; 00f0c: s_mov_b32 s20, 8
    dd 0xbeb400ff, 0xc0000001    ; 00f10: s_mov_b32 s52, 0xc0000001
    dd 0xbe9800a0    ; 00f18: s_mov_b32 s24, 32
    dd 0x8b16ff13, 0x0000ffff    ; 00f1c: s_and_b32 s22, s19, 0xffff
    dd 0x8b1eff19, 0x0000ffff    ; 00f24: s_and_b32 s30, s25, 0xffff
    dd 0x80991718    ; 00f2c: s_sub_co_u32 s25, s24, s23
    dd 0x8411901a    ; 00f30: s_lshl_b32 s17, s26, 16
    dd 0x8592901a    ; 00f34: s_lshr_b64 s[18:19], s[26:27], 16
    dd 0x8a1a8019    ; 00f38: s_max_i32 s26, s25, 0
    dd 0xbe9000ff, 0x07500000    ; 00f3c: s_mov_b32 s16, 0x7500000
    dd 0x8135ff25, 0x00008800    ; 00f44: s_add_co_i32 s53, s37, 0x8800
    dd 0xd760001f, 0x02012100    ; 00f4c: v_readlane_b32 s31, v0 /*v256*/, 16
    dd 0x8c3bff15, 0x80000000    ; 00f54: s_or_b32 s59, s21, 0x80000000
    dd 0xbe950059    ; 00f5c: s_mov_b32 s21, s89
    dd 0xbeb60028    ; 00f60: s_mov_b32 s54, s40
    dd 0x8c13ff26, 0x01000000    ; 00f64: s_or_b32 s19, s38, 0x1000000
    dd 0x8419901a    ; 00f6c: s_lshl_b32 s25, s26, 16
    dd 0x859a901a    ; 00f70: s_lshr_b64 s[26:27], s[26:27], 16
    dd 0xbead001d    ; 00f74: s_mov_b32 s45, s29
    dd 0x8139ff1d, 0x00008800    ; 00f78: s_add_co_i32 s57, s29, 0x8800
    dd 0xbe9d005a    ; 00f80: s_mov_b32 s29, s90
    dd 0xbeba002a    ; 00f84: s_mov_b32 s58, s42
    dd 0xbe980017    ; 00f88: s_mov_b32 s24, s23
    dd 0xbe9c0014    ; 00f8c: s_mov_b32 s28, s20
    dd 0xbe9f0017    ; 00f90: s_mov_b32 s31, s23
    dd 0xbeb80034    ; 00f94: s_mov_b32 s56, s52
    dd 0x8c1bff26, 0x00200000    ; 00f98: s_or_b32 s27, s38, 0x200000
    dd 0xbfcb000a    ; 00fa0: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x04001034    ; 00fa4: tensor_load_to_lds s[52:55], s[16:23], s[0:3], s[4:7]
    dd 0x7e000000    ; 00fb0: v_nop
    dd 0x8135ff25, 0x00009080    ; 00fb4: s_add_co_i32 s53, s37, 0x9080
    dd 0xbfcb000a    ; 00fbc: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x04001838    ; 00fc0: tensor_load_to_lds s[56:59], s[24:31], s[0:3], s[4:7]
    dd 0x7e000000    ; 00fcc: v_nop
    dd 0xbfcb000a    ; 00fd0: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x0c081034    ; 00fd4: tensor_load_to_lds s[52:55], s[16:23], s[8:11], s[12:15]
    dd 0x7e000000    ; 00fe0: v_nop
    dd 0xbeb6002a    ; 00fe4: s_mov_b32 s54, s42
    dd 0x8135ff2d, 0x00008900    ; 00fe8: s_add_co_i32 s53, s45, 0x8900
    dd 0xbeb7003b    ; 00ff0: s_mov_b32 s55, s59
    dd 0xbfcb000a    ; 00ff4: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x0c081834    ; 00ff8: tensor_load_to_lds s[52:55], s[24:31], s[8:11], s[12:15]
    dd 0x7e000000    ; 01004: v_nop
    dd 0xbf860100    ; 01008: s_set_vgpr_msb 0x100
    dd 0x8b0f7e17    ; 0100c: s_and_b32 s15, s23, exec_lo
    dd 0x980f8081    ; 01010: s_cselect_b32 s15, 1, 0
    dd 0xbf870009    ; 01014: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbf07810f    ; 01018: s_cmp_lg_u32 s15, 1
    dd 0xbfa20096    ; 0101c: s_cbranch_scc1 150
    dd 0xbf048124    ; 01020: s_cmp_lt_i32 s36, 1
    dd 0xbfa21132    ; 01024: s_cbranch_scc1 4402
    dd 0xbf048224    ; 01028: s_cmp_lt_i32 s36, 2
    dd 0xbfa21133    ; 0102c: s_cbranch_scc1 4403
    dd 0xbf048324    ; 01030: s_cmp_lt_i32 s36, 3
    dd 0xbfa21134    ; 01034: s_cbranch_scc1 4404
    dd 0xbf048424    ; 01038: s_cmp_lt_i32 s36, 4
    dd 0xbfa21135    ; 0103c: s_cbranch_scc1 4405
    dd 0xbf048524    ; 01040: s_cmp_lt_i32 s36, 5
    dd 0xbfa21136    ; 01044: s_cbranch_scc1 4406
    dd 0xbf048624    ; 01048: s_cmp_lt_i32 s36, 6
    dd 0xbfa21137    ; 0104c: s_cbranch_scc1 4407
    dd 0xbf048724    ; 01050: s_cmp_lt_i32 s36, 7
    dd 0xbfa21138    ; 01054: s_cbranch_scc1 4408
    dd 0xbf048824    ; 01058: s_cmp_lt_i32 s36, 8
    dd 0xbfa10001    ; 0105c: s_cbranch_scc0 1
    dd 0xbe870049    ; 01060: s_mov_b32 s7, s73
    dd 0x8b0fff29, 0x01ffffff    ; 01064: s_and_b32 s15, s41, 0x1ffffff
    dd 0xbf860001    ; 0106c: s_set_vgpr_msb 1
    dd 0xd760001c, 0x02011b00    ; 01070: v_readlane_b32 s28, v0 /*v256*/, 13
    dd 0xd760001d, 0x02011d00    ; 01078: v_readlane_b32 s29, v0 /*v256*/, 14
    dd 0xbe970080    ; 01080: s_mov_b32 s23, 0
    dd 0xb0110100    ; 01084: s_movk_i32 s17, 0x100
    dd 0x86129f59    ; 01088: s_ashr_i32 s18, s89, 31
    dd 0x8b13ff2b, 0x01ffffff    ; 0108c: s_and_b32 s19, s43, 0x1ffffff
    dd 0x8c37ff0f, 0x80000000    ; 01094: s_or_b32 s55, s15, 0x80000000
    dd 0x808f1749    ; 0109c: s_sub_co_u32 s15, s73, s23
    dd 0x86159f5a    ; 010a0: s_ashr_i32 s21, s90, 31
    dd 0x80911711    ; 010a4: s_sub_co_u32 s17, s17, s23
    dd 0x8a1b800f    ; 010a8: s_max_i32 s27, s15, 0
    dd 0x850f901b    ; 010ac: s_lshr_b32 s15, s27, 16
    dd 0x8a1a8011    ; 010b0: s_max_i32 s26, s17, 0
    dd 0xbe940088    ; 010b4: s_mov_b32 s20, 8
    dd 0xbeb400ff, 0xc0000001    ; 010b8: s_mov_b32 s52, 0xc0000001
    dd 0xbe9800a0    ; 010c0: s_mov_b32 s24, 32
    dd 0xd760001e, 0x02011f00    ; 010c4: v_readlane_b32 s30, v0 /*v256*/, 15
    dd 0x8b16ff12, 0x0000ffff    ; 010cc: s_and_b32 s22, s18, 0xffff
    dd 0x8c3bff13, 0x80000000    ; 010d4: s_or_b32 s59, s19, 0x80000000
    dd 0x80991718    ; 010dc: s_sub_co_u32 s25, s24, s23
    dd 0x8411901a    ; 010e0: s_lshl_b32 s17, s26, 16
    dd 0x8592901a    ; 010e4: s_lshr_b64 s[18:19], s[26:27], 16
    dd 0x8a1a8019    ; 010e8: s_max_i32 s26, s25, 0
    dd 0xbe9000ff, 0x07500000    ; 010ec: s_mov_b32 s16, 0x7500000
    dd 0x8135ff25, 0x00008800    ; 010f4: s_add_co_i32 s53, s37, 0x8800
    dd 0xd760001f, 0x02012100    ; 010fc: v_readlane_b32 s31, v0 /*v256*/, 16
    dd 0x8b1eff15, 0x0000ffff    ; 01104: s_and_b32 s30, s21, 0xffff
    dd 0xbe950059    ; 0110c: s_mov_b32 s21, s89
    dd 0xbeb60028    ; 01110: s_mov_b32 s54, s40
    dd 0x8c13ff0f, 0x01000000    ; 01114: s_or_b32 s19, s15, 0x1000000
    dd 0x8419901a    ; 0111c: s_lshl_b32 s25, s26, 16
    dd 0x859a901a    ; 01120: s_lshr_b64 s[26:27], s[26:27], 16
    dd 0x8139ff1d, 0x00008800    ; 01124: s_add_co_i32 s57, s29, 0x8800
    dd 0xbe9d005a    ; 0112c: s_mov_b32 s29, s90
    dd 0xbeba002a    ; 01130: s_mov_b32 s58, s42
    dd 0xbe980017    ; 01134: s_mov_b32 s24, s23
    dd 0xbe9c0014    ; 01138: s_mov_b32 s28, s20
    dd 0xbe9f0017    ; 0113c: s_mov_b32 s31, s23
    dd 0xbeb80034    ; 01140: s_mov_b32 s56, s52
    dd 0x8c1bff0f, 0x00200000    ; 01144: s_or_b32 s27, s15, 0x200000
    dd 0xbfcb000a    ; 0114c: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x04001034    ; 01150: tensor_load_to_lds s[52:55], s[16:23], s[0:3], s[4:7]
    dd 0x7e000000    ; 0115c: v_nop
    dd 0xbfcb000a    ; 01160: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x04001838    ; 01164: tensor_load_to_lds s[56:59], s[24:31], s[0:3], s[4:7]
    dd 0x7e000000    ; 01170: v_nop
    dd 0xbf048924    ; 01174: s_cmp_lt_i32 s36, 9
    dd 0xbf860100    ; 01178: s_set_vgpr_msb 0x100
    dd 0xbfa210f2    ; 0117c: s_cbranch_scc1 4338
    dd 0xbf048a24    ; 01180: s_cmp_lt_i32 s36, 10
    dd 0xbfa210f3    ; 01184: s_cbranch_scc1 4339
    dd 0xbf048b24    ; 01188: s_cmp_lt_i32 s36, 11
    dd 0xbfa210f4    ; 0118c: s_cbranch_scc1 4340
    dd 0xbf048c24    ; 01190: s_cmp_lt_i32 s36, 12
    dd 0xbfa210f5    ; 01194: s_cbranch_scc1 4341
    dd 0xbf048d24    ; 01198: s_cmp_lt_i32 s36, 13
    dd 0xbfa210f6    ; 0119c: s_cbranch_scc1 4342
    dd 0xbf048e24    ; 011a0: s_cmp_lt_i32 s36, 14
    dd 0xbfa210f7    ; 011a4: s_cbranch_scc1 4343
    dd 0xbf078f24    ; 011a8: s_cmp_lg_u32 s36, 15
    dd 0xbfa10001    ; 011ac: s_cbranch_scc0 1
    dd 0xbe8e0049    ; 011b0: s_mov_b32 s14, s73
    dd 0xb0000100    ; 011b4: s_movk_i32 s0, 0x100
    dd 0xbe8100a0    ; 011b8: s_mov_b32 s1, 32
    dd 0x80821749    ; 011bc: s_sub_co_u32 s2, s73, s23
    dd 0xbf860001    ; 011c0: s_set_vgpr_msb 1
    dd 0xd7600004, 0x02011b00    ; 011c4: v_readlane_b32 s4, v0 /*v256*/, 13
    dd 0x80801700    ; 011cc: s_sub_co_u32 s0, s0, s23
    dd 0x80831701    ; 011d0: s_sub_co_u32 s3, s1, s23
    dd 0x8a018002    ; 011d4: s_max_i32 s1, s2, 0
    dd 0x85029001    ; 011d8: s_lshr_b32 s2, s1, 16
    dd 0xd7600005, 0x02011d00    ; 011dc: v_readlane_b32 s5, v0 /*v256*/, 14
    dd 0x8a008000    ; 011e4: s_max_i32 s0, s0, 0
    dd 0x85929000    ; 011e8: s_lshr_b64 s[18:19], s[0:1], 16
    dd 0x8135ff25, 0x00009080    ; 011ec: s_add_co_i32 s53, s37, 0x9080
    dd 0xbe950059    ; 011f4: s_mov_b32 s21, s89
    dd 0xbe8f0049    ; 011f8: s_mov_b32 s15, s73
    dd 0xbeb60028    ; 011fc: s_mov_b32 s54, s40
    dd 0x84119000    ; 01200: s_lshl_b32 s17, s0, 16
    dd 0x8c13ff02, 0x01000000    ; 01204: s_or_b32 s19, s2, 0x1000000
    dd 0x8a008003    ; 0120c: s_max_i32 s0, s3, 0
    dd 0xbfcb000a    ; 01210: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x0c081034    ; 01214: tensor_load_to_lds s[52:55], s[16:23], s[8:11], s[12:15]
    dd 0x7e000000    ; 01220: v_nop
    dd 0x85929000    ; 01224: s_lshr_b64 s[18:19], s[0:1], 16
    dd 0xbe900017    ; 01228: s_mov_b32 s16, s23
    dd 0x84119000    ; 0122c: s_lshl_b32 s17, s0, 16
    dd 0xbe95005a    ; 01230: s_mov_b32 s21, s90
    dd 0xbe96001e    ; 01234: s_mov_b32 s22, s30
    dd 0x8135ff05, 0x00008900    ; 01238: s_add_co_i32 s53, s5, 0x8900
    dd 0xbeb6002a    ; 01240: s_mov_b32 s54, s42
    dd 0x8c13ff02, 0x00200000    ; 01244: s_or_b32 s19, s2, 0x200000
    dd 0xbeb7003b    ; 0124c: s_mov_b32 s55, s59
    dd 0xd7600006, 0x02011f00    ; 01250: v_readlane_b32 s6, v0 /*v256*/, 15
    dd 0xbfcb000a    ; 01258: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x0c081034    ; 0125c: tensor_load_to_lds s[52:55], s[16:23], s[8:11], s[12:15]
    dd 0x7e000000    ; 01268: v_nop
    dd 0xd7600007, 0x02012100    ; 0126c: v_readlane_b32 s7, v0 /*v256*/, 16
    dd 0xbf860100    ; 01274: s_set_vgpr_msb 0x100
    dd 0xbf860004    ; 01278: s_set_vgpr_msb 4
    dd 0x4a540c4d    ; 0127c: v_add_nc_u32_e32 v42, s77, v6 /*v262*/
    dd 0x84008868    ; 01280: s_lshl_b32 s0, s104, 8
    dd 0xbf870009    ; 01284: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x818400ff, 0x00000200    ; 01288: s_sub_co_i32 s4, 0x200, s0
    dd 0xbf02ff4c, 0x00000080    ; 01290: s_cmp_gt_i32 s76, 0x80
    dd 0xbf860400    ; 01298: s_set_vgpr_msb 0x400
    dd 0x30bc5484    ; 0129c: v_lshlrev_b32_e32 v94, 4, v42
    dd 0x980404ff, 0x00000200    ; 012a0: s_cselect_b32 s4, 0x200, s4
    dd 0x98038080    ; 012a8: s_cselect_b32 s3, 0, 0
    dd 0x98024b47    ; 012ac: s_cselect_b32 s2, s71, s75
    dd 0x98014531    ; 012b0: s_cselect_b32 s1, s49, s69
    dd 0x98004430    ; 012b4: s_cselect_b32 s0, s48, s68
    dd 0x8b6a217e    ; 012b8: s_and_b32 vcc_lo, exec_lo, s33
    dd 0x81040462    ; 012bc: s_add_co_i32 s4, s98, s4
    dd 0xf4128d00, 0x08000000    ; 012c0: s_buffer_load_b512 s[52:67], s[0:3], s4 offset:0x0 nv
    dd 0xbfcb0004    ; 012c8: s_wait_tensorcnt 0x4
    dd 0xbfa30072    ; 012cc: s_cbranch_vccz 114
    dd 0xd6550022, 0x0566b65d    ; 012d0: v_add3_u32 v34, s93, v91, v89
    dd 0xbf881f9f    ; 012d8: s_wait_alu depctr_va_vdst(1)
    dd 0xdbfc8400, 0x4e00005e    ; 012dc: ds_load_b128 v[78:81], v94 offset:33792
    dd 0xbe800080    ; 012e4: s_mov_b32 s0, 0
    dd 0xbf880f9f    ; 012e8: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc0000, 0x12000022    ; 012ec: ds_load_b128 v[18:21], v34
    dd 0xdbfc0020, 0x16000022    ; 012f4: ds_load_b128 v[22:25], v34 offset:32
    dd 0xdbfc0040, 0x1a000022    ; 012fc: ds_load_b128 v[26:29], v34 offset:64
    dd 0xdbfc0060, 0x1e000022    ; 01304: ds_load_b128 v[30:33], v34 offset:96
    dd 0xbf88ff97    ; 0130c: s_wait_alu depctr_vm_vsrc(5)
    dd 0xdbfc0080, 0x02000022    ; 01310: ds_load_b128 v[2:5], v34 offset:128
    dd 0xdbfc00a0, 0x06000022    ; 01318: ds_load_b128 v[6:9], v34 offset:160
    dd 0xdbfc00c0, 0x0a000022    ; 01320: ds_load_b128 v[10:13], v34 offset:192
    dd 0xdbfc00e0, 0x0e000022    ; 01328: ds_load_b128 v[14:17], v34 offset:224
    dd 0xdbfc0100, 0xa2000022    ; 01330: ds_load_b128 v[162:165], v34 offset:256
    dd 0xdbfc0120, 0xa6000022    ; 01338: ds_load_b128 v[166:169], v34 offset:288
    dd 0xdbfc0140, 0xaa000022    ; 01340: ds_load_b128 v[170:173], v34 offset:320
    dd 0xdbfc0160, 0xae000022    ; 01348: ds_load_b128 v[174:177], v34 offset:352
    dd 0xdbfc0180, 0xb2000022    ; 01350: ds_load_b128 v[178:181], v34 offset:384
    dd 0xdbfc01a0, 0xb6000022    ; 01358: ds_load_b128 v[182:185], v34 offset:416
    dd 0xdbfc01c0, 0xba000022    ; 01360: ds_load_b128 v[186:189], v34 offset:448
    dd 0xdbfc01e0, 0xbe000022    ; 01368: ds_load_b128 v[190:193], v34 offset:480
    dd 0xbfa0004a    ; 01370: s_branch 74
    dd 0x7e820280    ; 01374: v_mov_b32_e32 v65, 0
    dd 0xbf860040    ; 01378: s_set_vgpr_msb 64
    dd 0x7f0c02ff, 0xff7fffff    ; 0137c: v_mov_b32_e32 v134 /*v390*/, 0xff7fffff
    dd 0xbf864000    ; 01384: s_set_vgpr_msb 0x4000
    dd 0xbf870002    ; 01388: s_delay_alu instid0(VALU_DEP_2)
    dd 0xca100141, 0x403e0141    ; 0138c: v_dual_mov_b32 v64, v65 :: v_dual_mov_b32 v63, v65
    dd 0xca100141, 0x3e3c0141    ; 01394: v_dual_mov_b32 v62, v65 :: v_dual_mov_b32 v61, v65
    dd 0xca100141, 0x3c3a0141    ; 0139c: v_dual_mov_b32 v60, v65 :: v_dual_mov_b32 v59, v65
    dd 0xca100141, 0x3a380141    ; 013a4: v_dual_mov_b32 v58, v65 :: v_dual_mov_b32 v57, v65
    dd 0xca100141, 0x38360141    ; 013ac: v_dual_mov_b32 v56, v65 :: v_dual_mov_b32 v55, v65
    dd 0xca100141, 0x36340141    ; 013b4: v_dual_mov_b32 v54, v65 :: v_dual_mov_b32 v53, v65
    dd 0xca100141, 0x34320141    ; 013bc: v_dual_mov_b32 v52, v65 :: v_dual_mov_b32 v51, v65
    dd 0xca100141, 0x32300141    ; 013c4: v_dual_mov_b32 v50, v65 :: v_dual_mov_b32 v49, v65
    dd 0xca100141, 0x302e0141    ; 013cc: v_dual_mov_b32 v48, v65 :: v_dual_mov_b32 v47, v65
    dd 0xca100141, 0x2e2c0141    ; 013d4: v_dual_mov_b32 v46, v65 :: v_dual_mov_b32 v45, v65
    dd 0xca100141, 0x2c2a0141    ; 013dc: v_dual_mov_b32 v44, v65 :: v_dual_mov_b32 v43, v65
    dd 0xca100141, 0x2a280141    ; 013e4: v_dual_mov_b32 v42, v65 :: v_dual_mov_b32 v41, v65
    dd 0xca100141, 0x28260141    ; 013ec: v_dual_mov_b32 v40, v65 :: v_dual_mov_b32 v39, v65
    dd 0xca100141, 0x26240141    ; 013f4: v_dual_mov_b32 v38, v65 :: v_dual_mov_b32 v37, v65
    dd 0xca100141, 0x24220141    ; 013fc: v_dual_mov_b32 v36, v65 :: v_dual_mov_b32 v35, v65
    dd 0xca100141, 0x22200141    ; 01404: v_dual_mov_b32 v34, v65 :: v_dual_mov_b32 v33, v65
    dd 0xca100141, 0x201e0141    ; 0140c: v_dual_mov_b32 v32, v65 :: v_dual_mov_b32 v31, v65
    dd 0xca100141, 0x1e1c0141    ; 01414: v_dual_mov_b32 v30, v65 :: v_dual_mov_b32 v29, v65
    dd 0xca100141, 0x1c1a0141    ; 0141c: v_dual_mov_b32 v28, v65 :: v_dual_mov_b32 v27, v65
    dd 0xca100141, 0x1a180141    ; 01424: v_dual_mov_b32 v26, v65 :: v_dual_mov_b32 v25, v65
    dd 0xca100141, 0x18160141    ; 0142c: v_dual_mov_b32 v24, v65 :: v_dual_mov_b32 v23, v65
    dd 0xca100141, 0x16140141    ; 01434: v_dual_mov_b32 v22, v65 :: v_dual_mov_b32 v21, v65
    dd 0xca100141, 0x14120141    ; 0143c: v_dual_mov_b32 v20, v65 :: v_dual_mov_b32 v19, v65
    dd 0xca100141, 0x12100141    ; 01444: v_dual_mov_b32 v18, v65 :: v_dual_mov_b32 v17, v65
    dd 0xca100141, 0x100e0141    ; 0144c: v_dual_mov_b32 v16, v65 :: v_dual_mov_b32 v15, v65
    dd 0xca100141, 0x0e0c0141    ; 01454: v_dual_mov_b32 v14, v65 :: v_dual_mov_b32 v13, v65
    dd 0xca100141, 0x0c0a0141    ; 0145c: v_dual_mov_b32 v12, v65 :: v_dual_mov_b32 v11, v65
    dd 0xca100141, 0x0a080141    ; 01464: v_dual_mov_b32 v10, v65 :: v_dual_mov_b32 v9, v65
    dd 0xca100141, 0x08060141    ; 0146c: v_dual_mov_b32 v8, v65 :: v_dual_mov_b32 v7, v65
    dd 0xca100141, 0x06040141    ; 01474: v_dual_mov_b32 v6, v65 :: v_dual_mov_b32 v5, v65
    dd 0xca100141, 0x04020141    ; 0147c: v_dual_mov_b32 v4, v65 :: v_dual_mov_b32 v3, v65
    dd 0xbf88ff83    ; 01484: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf208141, 0x00000141, 0xca000002    ; 01488: v_dual_mov_b32 v2, v65 :: v_dual_mov_b32 v202, v65
    dd 0xbfa00ec2    ; 01494: s_branch 3778
    dd 0xbe8000c1    ; 01498: s_mov_b32 s0, -1
    dd 0xbf870009    ; 0149c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b007e00    ; 014a0: s_and_b32 s0, s0, exec_lo
    dd 0xbf860004    ; 014a4: s_set_vgpr_msb 4
    dd 0x12be0cff, 0x00000110    ; 014a8: v_mul_i32_i24_e32 v95, 0x110, v6 /*v262*/
    dd 0x98008081    ; 014b0: s_cselect_b32 s0, 1, 0
    dd 0xbf870009    ; 014b4: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbf078100    ; 014b8: s_cmp_lg_u32 s0, 1
    dd 0xbf860400    ; 014bc: s_set_vgpr_msb 0x400
    dd 0xbfa20028    ; 014c0: s_cbranch_scc1 40
    dd 0xbf860001    ; 014c4: s_set_vgpr_msb 1
    dd 0xd7600000, 0x02011b00    ; 014c8: v_readlane_b32 s0, v0 /*v256*/, 13
    dd 0xbfc60008    ; 014d0: s_wait_dscnt 0x8
    dd 0xd655000e, 0x0566be4e    ; 014d4: v_add3_u32 v14, s78, v95, v89
    dd 0xd7600001, 0x02011d00    ; 014dc: v_readlane_b32 s1, v0 /*v256*/, 14
    dd 0xd7600002, 0x02011f00    ; 014e4: v_readlane_b32 s2, v0 /*v256*/, 15
    dd 0xd7600003, 0x02012100    ; 014ec: v_readlane_b32 s3, v0 /*v256*/, 16
    dd 0xbf88ff83    ; 014f4: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870003    ; 014f8: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd6460022, 0x00050b06    ; 014fc: v_lshl_add_u32 v34, v6 /*v262*/, 5, s1
    dd 0xbf884f9f    ; 01504: s_wait_alu depctr_va_vdst(4)
    dd 0xbf860100    ; 01508: s_set_vgpr_msb 0x100
    dd 0xdbfc0400, 0x1200000e    ; 0150c: ds_load_b128 v[18:21], v14 offset:1024
    dd 0xdbfc0420, 0x1600000e    ; 01514: ds_load_b128 v[22:25], v14 offset:1056
    dd 0xdbfc0440, 0x1a00000e    ; 0151c: ds_load_b128 v[26:29], v14 offset:1088
    dd 0xdbfc0460, 0x1e00000e    ; 01524: ds_load_b128 v[30:33], v14 offset:1120
    dd 0xdbfc0480, 0x0200000e    ; 0152c: ds_load_b128 v[2:5], v14 offset:1152
    dd 0xdbfc04a0, 0x0600000e    ; 01534: ds_load_b128 v[6:9], v14 offset:1184
    dd 0xdbfc04c0, 0x0a00000e    ; 0153c: ds_load_b128 v[10:13], v14 offset:1216
    dd 0xbf88ff83    ; 01544: s_wait_alu depctr_vm_vsrc(0)
    dd 0xdbfc04e0, 0x0e00000e    ; 01548: ds_load_b128 v[14:17], v14 offset:1248
    dd 0xbf880f9f    ; 01550: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc0000, 0x42000022    ; 01554: ds_load_b128 v[66:69], v34
    dd 0xdbfc0010, 0x46000022    ; 0155c: ds_load_b128 v[70:73], v34 offset:16
    dd 0xbfc00000    ; 01564: s_wait_loadcnt 0x0
    dd 0xd64400ff, 0x03fff5fa, 0x03030202    ; 01568: v_perm_b32 v255, v250, v250, 0x3030202
    dd 0xd64400fe, 0x03fff5fa, 0x01010000    ; 01574: v_perm_b32 v254, v250, v250, 0x1010000
    dd 0xd6440053, 0x03fff7fb, 0x03030202    ; 01580: v_perm_b32 v83, v251, v251, 0x3030202
    dd 0xd6440052, 0x03fff7fb, 0x01010000    ; 0158c: v_perm_b32 v82, v251, v251, 0x1010000
    dd 0xd6440055, 0x03fff9fc, 0x03030202    ; 01598: v_perm_b32 v85, v252, v252, 0x3030202
    dd 0xd6440054, 0x03fff9fc, 0x01010000    ; 015a4: v_perm_b32 v84, v252, v252, 0x1010000
    dd 0xd6440057, 0x03fffbfd, 0x03030202    ; 015b0: v_perm_b32 v87, v253, v253, 0x3030202
    dd 0xd6440056, 0x03fffbfd, 0x01010000    ; 015bc: v_perm_b32 v86, v253, v253, 0x1010000
    dd 0xbf860040    ; 015c8: s_set_vgpr_msb 64
    dd 0x320e0081    ; 015cc: v_lshrrev_b32_e32 v7 /*v263*/, 1, v0
    dd 0x8b6a217e    ; 015d0: s_and_b32 vcc_lo, exec_lo, s33
    dd 0xbf864000    ; 015d4: s_set_vgpr_msb 0x4000
    dd 0xbfa3004e    ; 015d8: s_cbranch_vccz 78
    dd 0xbfc60006    ; 015dc: s_wait_dscnt 0x6
    dd 0xbf88ff83    ; 015e0: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf860004    ; 015e4: s_set_vgpr_msb 4
    dd 0xcc350000, 0x0203f54e, 0xcc330022, 0x0202c512    ; 015e8: v_wmma_scale_f32_16x16x128_f8f6f4 v[34:41], v[18:33], v[98:113] /*v[354:369]*/, 0, v78, v250
    dd 0x84008668    ; 015f8: s_lshl_b32 s0, s104, 6
    dd 0xbe870080    ; 015fc: s_mov_b32 s7, 0
    dd 0xd657002b, 0x01360e88    ; 01600: v_and_or_b32 v43, 8, v7 /*v263*/, s77
    dd 0x81006b00    ; 01608: s_add_co_i32 s0, s0, vcc_hi
    dd 0xbf870481    ; 0160c: s_delay_alu instid0(VALU_DEP_1) | instid1(SALU_CYCLE_1)
    dd 0xd645002b, 0x0001832b    ; 01610: v_xad_u32 v43, v43, -1, s0
    dd 0xbfc60002    ; 01618: s_wait_dscnt 0x2
    dd 0xbf870005    ; 0161c: s_delay_alu instid0(TRANS32_DEP_1)
    dd 0xcc350000, 0x0203f74f, 0xcc330022, 0x048ae502    ; 01620: v_wmma_scale_f32_16x16x128_f8f6f4 v[34:41], v[2:17], v[114:129] /*v[370:385]*/, v[34:41], v79, v251
    dd 0xbf860400    ; 01630: s_set_vgpr_msb 0x400
    dd 0xbf8702b1    ; 01634: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(TRANS32_DEP_1)
    dd 0x7c8256c1    ; 01638: v_cmp_lt_i32_e32 vcc_lo, -1, v43
    dd 0xd4410000, 0x02025680    ; 0163c: v_cmp_lt_i32_e64 s0, 0, v43
    dd 0xd4410001, 0x02025681    ; 01644: v_cmp_lt_i32_e64 s1, 1, v43
    dd 0xcc350000, 0x0203f950, 0xcc330022, 0x048ac5a2    ; 0164c: v_wmma_scale_f32_16x16x128_f8f6f4 v[34:41], v[162:177], v[98:113], v[34:41], v80, v252
    dd 0xd4410002, 0x02025682    ; 0165c: v_cmp_lt_i32_e64 s2, 2, v43
    dd 0xd4410003, 0x02025683    ; 01664: v_cmp_lt_i32_e64 s3, 3, v43
    dd 0xd4410004, 0x02025684    ; 0166c: v_cmp_lt_i32_e64 s4, 4, v43
    dd 0xbfc60000    ; 01674: s_wait_dscnt 0x0
    dd 0xbf8702d5    ; 01678: s_delay_alu instid0(TRANS32_DEP_1) | instskip(SKIP_4) | instid1(TRANS32_DEP_1)
    dd 0xcc350000, 0x0203fb51, 0xcc330022, 0x048ae5b2    ; 0167c: v_wmma_scale_f32_16x16x128_f8f6f4 v[34:41], v[178:193], v[114:129], v[34:41], v81, v253
    dd 0xd4410005, 0x02025685    ; 0168c: v_cmp_lt_i32_e64 s5, 5, v43
    dd 0xd4410006, 0x02025686    ; 01694: v_cmp_lt_i32_e64 s6, 6, v43
    dd 0x7e000000    ; 0169c: v_nop
    dd 0x7e000000    ; 016a0: v_nop
    dd 0x024444ff, 0xff800000    ; 016a4: v_cndmask_b32_e32 v34, 0xff800000, v34, vcc_lo
    dd 0xbf870295    ; 016ac: s_delay_alu instid0(TRANS32_DEP_1) | instskip(NEXT) | instid1(TRANS32_DEP_1)
    dd 0xd5010023, 0x000246ff, 0xff800000    ; 016b0: v_cndmask_b32_e64 v35, 0xff800000, v35, s0
    dd 0xd5010024, 0x000648ff, 0xff800000    ; 016bc: v_cndmask_b32_e64 v36, 0xff800000, v36, s1
    dd 0xd5010025, 0x000a4aff, 0xff800000    ; 016c8: v_cndmask_b32_e64 v37, 0xff800000, v37, s2
    dd 0xd5010026, 0x000e4cff, 0xff800000    ; 016d4: v_cndmask_b32_e64 v38, 0xff800000, v38, s3
    dd 0xd5010027, 0x00124eff, 0xff800000    ; 016e0: v_cndmask_b32_e64 v39, 0xff800000, v39, s4
    dd 0xd5010028, 0x001650ff, 0xff800000    ; 016ec: v_cndmask_b32_e64 v40, 0xff800000, v40, s5
    dd 0x8b007e06    ; 016f8: s_and_b32 s0, s6, exec_lo
    dd 0x8b017e07    ; 016fc: s_and_b32 s1, s7, exec_lo
    dd 0x98018081    ; 01700: s_cselect_b32 s1, 1, 0
    dd 0xbf870009    ; 01704: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbf078101    ; 01708: s_cmp_lg_u32 s1, 1
    dd 0xbfa10008    ; 0170c: s_cbranch_scc0 8
    dd 0xbfa0004d    ; 01710: s_branch 77
    dd 0xbe8700c1    ; 01714: s_mov_b32 s7, -1
    dd 0xbe800080    ; 01718: s_mov_b32 s0, 0
    dd 0x8b017e07    ; 0171c: s_and_b32 s1, s7, exec_lo
    dd 0x98018081    ; 01720: s_cselect_b32 s1, 1, 0
    dd 0xbf870009    ; 01724: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbf078101    ; 01728: s_cmp_lg_u32 s1, 1
    dd 0xbfa20046    ; 0172c: s_cbranch_scc1 70
    dd 0xbfc60001    ; 01730: s_wait_dscnt 0x1
    dd 0xbf88ff83    ; 01734: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf860004    ; 01738: s_set_vgpr_msb 4
    dd 0xcc3a0000, 0x4203fd42, 0xcc332022, 0x0202c512    ; 0173c: v_wmma_scale16_f32_16x16x128_f8f6f4 v[34:41], v[18:25], v[98:113] /*v[354:369]*/, 0, v[66:67], v[254:255] matrix_a_fmt:MATRIX_FMT_FP4 matrix_a_scale_fmt:MATRIX_SCALE_FMT_E4M3
    dd 0x91077e00    ; 0174c: s_and_not1_b32 s7, s0, exec_lo
    dd 0xd657002b, 0x01360e88    ; 01750: v_and_or_b32 v43, 8, v7 /*v263*/, s77
    dd 0xbf870291    ; 01758: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(TRANS32_DEP_1)
    dd 0xd645002b, 0x0131832b    ; 0175c: v_xad_u32 v43, v43, -1, s76
    dd 0xcc3a0000, 0x4202a544, 0xcc332022, 0x048ae51a    ; 01764: v_wmma_scale16_f32_16x16x128_f8f6f4 v[34:41], v[26:33], v[114:129] /*v[370:385]*/, v[34:41], v[68:69], v[82:83] matrix_a_fmt:MATRIX_FMT_FP4 matrix_a_scale_fmt:MATRIX_SCALE_FMT_E4M3
    dd 0xbf860400    ; 01774: s_set_vgpr_msb 0x400
    dd 0xbf8702c1    ; 01778: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(TRANS32_DEP_1)
    dd 0x7c8256c1    ; 0177c: v_cmp_lt_i32_e32 vcc_lo, -1, v43
    dd 0xd4410000, 0x02025680    ; 01780: v_cmp_lt_i32_e64 s0, 0, v43
    dd 0xd4410001, 0x02025681    ; 01788: v_cmp_lt_i32_e64 s1, 1, v43
    dd 0xbfc60000    ; 01790: s_wait_dscnt 0x0
    dd 0xcc3a0000, 0x4202a946, 0xcc332022, 0x048ac502    ; 01794: v_wmma_scale16_f32_16x16x128_f8f6f4 v[34:41], v[2:9], v[98:113], v[34:41], v[70:71], v[84:85] matrix_a_fmt:MATRIX_FMT_FP4 matrix_a_scale_fmt:MATRIX_SCALE_FMT_E4M3
    dd 0xd4410002, 0x02025682    ; 017a4: v_cmp_lt_i32_e64 s2, 2, v43
    dd 0xd4410003, 0x02025683    ; 017ac: v_cmp_lt_i32_e64 s3, 3, v43
    dd 0xd4410004, 0x02025684    ; 017b4: v_cmp_lt_i32_e64 s4, 4, v43
    dd 0xbf8702d5    ; 017bc: s_delay_alu instid0(TRANS32_DEP_1) | instskip(SKIP_4) | instid1(TRANS32_DEP_1)
    dd 0xcc3a0000, 0x4202ad48, 0xcc332022, 0x048ae50a    ; 017c0: v_wmma_scale16_f32_16x16x128_f8f6f4 v[34:41], v[10:17], v[114:129], v[34:41], v[72:73], v[86:87] matrix_a_fmt:MATRIX_FMT_FP4 matrix_a_scale_fmt:MATRIX_SCALE_FMT_E4M3
    dd 0xd4410005, 0x02025685    ; 017d0: v_cmp_lt_i32_e64 s5, 5, v43
    dd 0xd4410006, 0x02025686    ; 017d8: v_cmp_lt_i32_e64 s6, 6, v43
    dd 0x7e000000    ; 017e0: v_nop
    dd 0x7e000000    ; 017e4: v_nop
    dd 0x024444ff, 0xff800000    ; 017e8: v_cndmask_b32_e32 v34, 0xff800000, v34, vcc_lo
    dd 0xbf870295    ; 017f0: s_delay_alu instid0(TRANS32_DEP_1) | instskip(NEXT) | instid1(TRANS32_DEP_1)
    dd 0xd5010023, 0x000246ff, 0xff800000    ; 017f4: v_cndmask_b32_e64 v35, 0xff800000, v35, s0
    dd 0xd5010024, 0x000648ff, 0xff800000    ; 01800: v_cndmask_b32_e64 v36, 0xff800000, v36, s1
    dd 0xd5010025, 0x000a4aff, 0xff800000    ; 0180c: v_cndmask_b32_e64 v37, 0xff800000, v37, s2
    dd 0xd5010026, 0x000e4cff, 0xff800000    ; 01818: v_cndmask_b32_e64 v38, 0xff800000, v38, s3
    dd 0xd5010027, 0x00124eff, 0xff800000    ; 01824: v_cndmask_b32_e64 v39, 0xff800000, v39, s4
    dd 0xd5010028, 0x001650ff, 0xff800000    ; 01830: v_cndmask_b32_e64 v40, 0xff800000, v40, s5
    dd 0x8b007e06    ; 0183c: s_and_b32 s0, s6, exec_lo
    dd 0xbf870009    ; 01840: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8c000007    ; 01844: s_or_b32 s0, s7, s0
    dd 0x7e5602ff, 0xff800000    ; 01848: v_mov_b32_e32 v43, 0xff800000
    dd 0xbe812000    ; 01850: s_and_saveexec_b32 s1, s0
    dd 0x7e560329    ; 01854: v_mov_b32_e32 v43, v41
    dd 0x8c7e017e    ; 01858: s_or_b32 exec_lo, exec_lo, s1
    dd 0xd62a0029, 0x04924722    ; 0185c: v_max3_num_f32 v41, v34, v35, v36
    dd 0xd62a002c, 0x04a24f26    ; 01864: v_max3_num_f32 v44, v38, v39, v40
    dd 0xb0010110    ; 0186c: s_movk_i32 s1, 0x110
    dd 0xa224ff63, 0x3fb8aa3b    ; 01870: s_mul_f32 s36, s99, 0x3fb8aa3b
    dd 0xbf860040    ; 01878: s_set_vgpr_msb 64
    dd 0xd635000f, 0x03fc032a, 0x00011000    ; 0187c: v_mad_u32 v15 /*v271*/, v42, s1, 0x11000
    dd 0xbf864000    ; 01888: s_set_vgpr_msb 0x4000
    dd 0xca944b29, 0x292a572c    ; 0188c: v_dual_max_num_f32 v41, v41, v37 :: v_dual_max_num_f32 v42, v44, v43
    dd 0xd4490000, 0x0202b08f    ; 01894: v_cmp_lt_u32_e64 s0, 15, v88
    dd 0xbe830080    ; 0189c: s_mov_b32 s3, 0
    dd 0xbe8200c0    ; 018a0: s_mov_b32 s2, 64
    dd 0xd62a0029, 0x03fe5529, 0xff7fffff    ; 018a4: v_max3_num_f32 v41, v41, v42, 0xff7fffff
    dd 0xd5010061, 0x00014080    ; 018b0: v_cndmask_b32_e64 v97, 0, 32, s0
    dd 0xbf860040    ; 018b8: s_set_vgpr_msb 64
    dd 0xd5010010, 0x00018080    ; 018bc: v_cndmask_b32_e64 v16 /*v272*/, 0, 64, s0
    dd 0xbf864000    ; 018c4: s_set_vgpr_msb 0x4000
    dd 0xd673002a, 0x02812129    ; 018c8: v_permlane_xor_b32 v42, v41, 16, 32
    dd 0xbf870091    ; 018d0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2c525529    ; 018d4: v_max_num_f32_e32 v41, v41, v42
    dd 0x10545224    ; 018d8: v_mul_f32_e32 v42, s36, v41
    dd 0xbf8700a1    ; 018dc: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x2c5454ff, 0xff7fffff    ; 018e0: v_max_num_f32_e32 v42, 0xff7fffff, v42
    dd 0x5a525224, 0x7f7fffff    ; 018e8: v_fmaak_f32 v41, s36, v41, 0x7f7fffff
    dd 0x7c2c52ff, 0x41000000    ; 018f0: v_cmp_ge_f32_e32 vcc_lo, 0x41000000, v41
    dd 0xbf077e6a    ; 018f8: s_cmp_lg_u32 vcc_lo, exec_lo
    dd 0x986a80c1    ; 018fc: s_cselect_b32 vcc_lo, -1, 0
    dd 0x8b01217e    ; 01900: s_and_b32 s1, exec_lo, s33
    dd 0x02c054ff, 0xff7fffff    ; 01904: v_cndmask_b32_e32 v96, 0xff7fffff, v42, vcc_lo
    dd 0xbeea0001    ; 0190c: s_mov_b32 vcc_lo, s1
    dd 0xbf88ff83    ; 01910: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870121    ; 01914: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xd6130022, 0x85804922    ; 01918: v_fma_f32 v34, v34, s36, -v96
    dd 0xd6130023, 0x85804923    ; 01920: v_fma_f32 v35, v35, s36, -v96
    dd 0x7eb44b22    ; 01928: v_exp_f32_e32 v90, v34
    dd 0x7e000000    ; 0192c: v_nop
    dd 0xd6130022, 0x85804927    ; 01930: v_fma_f32 v34, v39, s36, -v96
    dd 0xbf870003    ; 01938: s_delay_alu instid0(VALU_DEP_3)
    dd 0x7eb84b23    ; 0193c: v_exp_f32_e32 v92, v35
    dd 0xbf860040    ; 01940: s_set_vgpr_msb 64
    dd 0xbf870001    ; 01944: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7e144b22    ; 01948: v_exp_f32_e32 v10 /*v266*/, v34
    dd 0x7e000000    ; 0194c: v_nop
    dd 0xbf864000    ; 01950: s_set_vgpr_msb 0x4000
    dd 0xbf870256    ; 01954: s_delay_alu instid0(TRANS32_DEP_2) | instskip(SKIP_4) | instid1(VALU_DEP_4)
    dd 0x0644b95a    ; 01958: v_add_f32_e32 v34, v90, v92
    dd 0xd6130024, 0x85804924    ; 0195c: v_fma_f32 v36, v36, s36, -v96
    dd 0xd6130025, 0x85804925    ; 01964: v_fma_f32 v37, v37, s36, -v96
    dd 0xd6130026, 0x85804926    ; 0196c: v_fma_f32 v38, v38, s36, -v96
    dd 0xd6130023, 0x85804928    ; 01974: v_fma_f32 v35, v40, s36, -v96
    dd 0x7eba4b24    ; 0197c: v_exp_f32_e32 v93, v36
    dd 0x7e000000    ; 01980: v_nop
    dd 0xd6130024, 0x8580492b    ; 01984: v_fma_f32 v36, v43, s36, -v96
    dd 0xbf860040    ; 0198c: s_set_vgpr_msb 64
    dd 0x7e104b25    ; 01990: v_exp_f32_e32 v8 /*v264*/, v37
    dd 0x7e124b26    ; 01994: v_exp_f32_e32 v9 /*v265*/, v38
    dd 0x7e164b23    ; 01998: v_exp_f32_e32 v11 /*v267*/, v35
    dd 0x7e000000    ; 0199c: v_nop
    dd 0xbf864004    ; 019a0: s_set_vgpr_msb 0x4004
    dd 0xbf870007    ; 019a4: s_delay_alu instid0(TRANS32_DEP_3)
    dd 0x0646115d    ; 019a8: v_add_f32_e32 v35, v93, v8 /*v264*/
    dd 0xbf860440    ; 019ac: s_set_vgpr_msb 0x440
    dd 0x7e184b24    ; 019b0: v_exp_f32_e32 v12 /*v268*/, v36
    dd 0x7e000000    ; 019b4: v_nop
    dd 0xbf864005    ; 019b8: s_set_vgpr_msb 0x4005
    dd 0x06481509    ; 019bc: v_add_f32_e32 v36, v9 /*v265*/, v10 /*v266*/
    dd 0xbf860500    ; 019c0: s_set_vgpr_msb 0x500
    dd 0x06444722    ; 019c4: v_add_f32_e32 v34, v34, v35
    dd 0xbf860005    ; 019c8: s_set_vgpr_msb 5
    dd 0xbf870005    ; 019cc: s_delay_alu instid0(TRANS32_DEP_1)
    dd 0x0646190b    ; 019d0: v_add_f32_e32 v35, v11 /*v267*/, v12 /*v268*/
    dd 0xbf860500    ; 019d4: s_set_vgpr_msb 0x500
    dd 0xbf870001    ; 019d8: s_delay_alu instid0(VALU_DEP_1)
    dd 0x06464724    ; 019dc: v_add_f32_e32 v35, v36, v35
    dd 0xbf860040    ; 019e0: s_set_vgpr_msb 64
    dd 0xbf870001    ; 019e4: s_delay_alu instid0(VALU_DEP_1)
    dd 0x061a4722    ; 019e8: v_add_f32_e32 v13 /*v269*/, v34, v35
    dd 0xbf864041    ; 019ec: s_set_vgpr_msb 0x4041
    dd 0xbf870001    ; 019f0: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd673000e, 0x0281210d    ; 019f4: v_permlane_xor_b32 v14 /*v270*/, v13 /*v269*/, 16, 32
    dd 0xbf864100    ; 019fc: s_set_vgpr_msb 0x4100
    dd 0xbfa3004d    ; 01a00: s_cbranch_vccz 77
    dd 0xbfc60009    ; 01a04: s_wait_dscnt 0x9
    dd 0xd6a9002a, 0x02029d12    ; 01a08: v_cvt_scale_pk8_bf16_fp8 v[42:45], v[18:19], v78
    dd 0xd6a9002e, 0x02029d14    ; 01a10: v_cvt_scale_pk8_bf16_fp8 v[46:49], v[20:21], v78
    dd 0xbfc60008    ; 01a18: s_wait_dscnt 0x8
    dd 0xd6a92022, 0x02029d16    ; 01a1c: v_cvt_scale_pk8_bf16_fp8 v[34:37], v[22:23], v78 scale_sel:4
    dd 0xd6a92026, 0x02029d18    ; 01a24: v_cvt_scale_pk8_bf16_fp8 v[38:41], v[24:25], v78 scale_sel:4
    dd 0xbfc60007    ; 01a2c: s_wait_dscnt 0x7
    dd 0xd6a9103a, 0x02029d1a    ; 01a30: v_cvt_scale_pk8_bf16_fp8 v[58:61], v[26:27], v78 scale_sel:2
    dd 0xd6a9103e, 0x02029d1c    ; 01a38: v_cvt_scale_pk8_bf16_fp8 v[62:65], v[28:29], v78 scale_sel:2
    dd 0xbfc60006    ; 01a40: s_wait_dscnt 0x6
    dd 0xd6a93032, 0x02029d1e    ; 01a44: v_cvt_scale_pk8_bf16_fp8 v[50:53], v[30:31], v78 scale_sel:6
    dd 0xd6a93036, 0x02029d20    ; 01a4c: v_cvt_scale_pk8_bf16_fp8 v[54:57], v[32:33], v78 scale_sel:6
    dd 0xbfc60005    ; 01a54: s_wait_dscnt 0x5
    dd 0xd6a9008a, 0x02029f02    ; 01a58: v_cvt_scale_pk8_bf16_fp8 v[138:141], v[2:3], v79
    dd 0xd6a90092, 0x02029f04    ; 01a60: v_cvt_scale_pk8_bf16_fp8 v[146:149], v[4:5], v79
    dd 0xbfc60004    ; 01a68: s_wait_dscnt 0x4
    dd 0xd6a9204a, 0x02029f06    ; 01a6c: v_cvt_scale_pk8_bf16_fp8 v[74:77], v[6:7], v79 scale_sel:4
    dd 0xd6a92082, 0x02029f08    ; 01a74: v_cvt_scale_pk8_bf16_fp8 v[130:133], v[8:9], v79 scale_sel:4
    dd 0xbfc60003    ; 01a7c: s_wait_dscnt 0x3
    dd 0xd6a91096, 0x02029f0a    ; 01a80: v_cvt_scale_pk8_bf16_fp8 v[150:153], v[10:11], v79 scale_sel:2
    dd 0xd6a9109e, 0x02029f0c    ; 01a88: v_cvt_scale_pk8_bf16_fp8 v[158:161], v[12:13], v79 scale_sel:2
    dd 0xbfc60002    ; 01a90: s_wait_dscnt 0x2
    dd 0xd6a93086, 0x02029f0e    ; 01a94: v_cvt_scale_pk8_bf16_fp8 v[134:137], v[14:15], v79 scale_sel:6
    dd 0xd6a9308e, 0x02029f10    ; 01a9c: v_cvt_scale_pk8_bf16_fp8 v[142:145], v[16:17], v79 scale_sel:6
    dd 0xd6a900c6, 0x0202a1a2    ; 01aa4: v_cvt_scale_pk8_bf16_fp8 v[198:201], v[162:163], v80
    dd 0xd6a900ce, 0x0202a1a4    ; 01aac: v_cvt_scale_pk8_bf16_fp8 v[206:209], v[164:165], v80
    dd 0xd6a9209a, 0x0202a1a6    ; 01ab4: v_cvt_scale_pk8_bf16_fp8 v[154:157], v[166:167], v80 scale_sel:4
    dd 0xd6a920c2, 0x0202a1a8    ; 01abc: v_cvt_scale_pk8_bf16_fp8 v[194:197], v[168:169], v80 scale_sel:4
    dd 0xd6a910d6, 0x0202a1aa    ; 01ac4: v_cvt_scale_pk8_bf16_fp8 v[214:217], v[170:171], v80 scale_sel:2
    dd 0xd6a910de, 0x0202a1ac    ; 01acc: v_cvt_scale_pk8_bf16_fp8 v[222:225], v[172:173], v80 scale_sel:2
    dd 0xd6a930ca, 0x0202a1ae    ; 01ad4: v_cvt_scale_pk8_bf16_fp8 v[202:205], v[174:175], v80 scale_sel:6
    dd 0xd6a930d2, 0x0202a1b0    ; 01adc: v_cvt_scale_pk8_bf16_fp8 v[210:213], v[176:177], v80 scale_sel:6
    dd 0xd6a900ea, 0x0202a3b2    ; 01ae4: v_cvt_scale_pk8_bf16_fp8 v[234:237], v[178:179], v81
    dd 0xd6a900f2, 0x0202a3b4    ; 01aec: v_cvt_scale_pk8_bf16_fp8 v[242:245], v[180:181], v81
    dd 0xd6a920da, 0x0202a3b6    ; 01af4: v_cvt_scale_pk8_bf16_fp8 v[218:221], v[182:183], v81 scale_sel:4
    dd 0xd6a920e2, 0x0202a3b8    ; 01afc: v_cvt_scale_pk8_bf16_fp8 v[226:229], v[184:185], v81 scale_sel:4
    dd 0xbfc60001    ; 01b04: s_wait_dscnt 0x1
    dd 0xd6a910f6, 0x0202a3ba    ; 01b08: v_cvt_scale_pk8_bf16_fp8 v[246:249], v[186:187], v81 scale_sel:2
    dd 0xbf860040    ; 01b10: s_set_vgpr_msb 64
    dd 0xd6a91002, 0x0202a3bc    ; 01b14: v_cvt_scale_pk8_bf16_fp8 v[2:5] /*v[258:261]*/, v[188:189], v81 scale_sel:2
    dd 0xbf864000    ; 01b1c: s_set_vgpr_msb 0x4000
    dd 0xbfc60000    ; 01b20: s_wait_dscnt 0x0
    dd 0xd6a930e6, 0x0202a3be    ; 01b24: v_cvt_scale_pk8_bf16_fp8 v[230:233], v[190:191], v81 scale_sel:6
    dd 0xd6a930ee, 0x0202a3c0    ; 01b2c: v_cvt_scale_pk8_bf16_fp8 v[238:241], v[192:193], v81 scale_sel:6
    dd 0xbfa00001    ; 01b34: s_branch 1
    dd 0xbe8300c1    ; 01b38: s_mov_b32 s3, -1
    dd 0xbf870009    ; 01b3c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b017e03    ; 01b40: s_and_b32 s1, s3, exec_lo
    dd 0xbf860001    ; 01b44: s_set_vgpr_msb 1
    dd 0x4ac2c30f    ; 01b48: v_add_nc_u32_e32 v97, v15 /*v271*/, v97
    dd 0xbf860145    ; 01b4c: s_set_vgpr_msb 0x145
    dd 0x4b08210f    ; 01b50: v_add_nc_u32_e32 v132 /*v388*/, v15 /*v271*/, v16 /*v272*/
    dd 0x98018081    ; 01b54: s_cselect_b32 s1, 1, 0
    dd 0xbf870009    ; 01b58: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbf078101    ; 01b5c: s_cmp_lg_u32 s1, 1
    dd 0xbf864500    ; 01b60: s_set_vgpr_msb 0x4500
    dd 0xbfa201e5    ; 01b64: s_cbranch_scc1 485
    dd 0xbfc60001    ; 01b68: s_wait_dscnt 0x1
    dd 0xcf555159, 0x00420159, 0x2b00432a    ; 01b6c: v_dual_lshrrev_b32 v42, v89, v66 :: v_dual_lshrrev_b32 v43, v89, v67
    dd 0xcf555159, 0x00440159, 0x2d00452c    ; 01b78: v_dual_lshrrev_b32 v44, v89, v68 :: v_dual_lshrrev_b32 v45, v89, v69
    dd 0xbfc60000    ; 01b84: s_wait_dscnt 0x0
    dd 0x325c8d59    ; 01b88: v_lshrrev_b32_e32 v46, v89, v70
    dd 0xd6a000ca, 0x0201ff03, 0x7f7f7f7f    ; 01b8c: v_cvt_scale_pk8_bf16_fp4 v[202:205], v3, 0x7f7f7f7f
    dd 0xcf555159, 0x00480159, 0x2f004903    ; 01b98: v_dual_lshrrev_b32 v3, v89, v72 :: v_dual_lshrrev_b32 v47, v89, v73
    dd 0xbf860040    ; 01ba4: s_set_vgpr_msb 64
    dd 0xd6a00010, 0x0201ff10, 0x7f7f7f7f    ; 01ba8: v_cvt_scale_pk8_bf16_fp4 v[16:19] /*v[272:275]*/, v16, 0x7f7f7f7f
    dd 0xd6a00014, 0x0201ff11, 0x7f7f7f7f    ; 01bb4: v_cvt_scale_pk8_bf16_fp4 v[20:23] /*v[276:279]*/, v17, 0x7f7f7f7f
    dd 0xbf864000    ; 01bc0: s_set_vgpr_msb 0x4000
    dd 0x7e20d92a    ; 01bc4: v_cvt_f32_fp8_e32 v16, v42
    dd 0xd5ec1011, 0x0201012a    ; 01bc8: v_cvt_f32_fp8_e64 v17, v42 byte_sel:1
    dd 0x7e54d92b    ; 01bd0: v_cvt_f32_fp8_e32 v42, v43
    dd 0xd5ec102b, 0x0201012b    ; 01bd4: v_cvt_f32_fp8_e64 v43, v43 byte_sel:1
    dd 0x7e60d92c    ; 01bdc: v_cvt_f32_fp8_e32 v48, v44
    dd 0xd5ec102c, 0x0201012c    ; 01be0: v_cvt_f32_fp8_e64 v44, v44 byte_sel:1
    dd 0xd6a00022, 0x0201ff12, 0x7f7f7f7f    ; 01be8: v_cvt_scale_pk8_bf16_fp4 v[34:37], v18, 0x7f7f7f7f
    dd 0xd6a00026, 0x0201ff13, 0x7f7f7f7f    ; 01bf4: v_cvt_scale_pk8_bf16_fp4 v[38:41], v19, 0x7f7f7f7f
    dd 0xd6a00032, 0x0201ff14, 0x7f7f7f7f    ; 01c00: v_cvt_scale_pk8_bf16_fp4 v[50:53], v20, 0x7f7f7f7f
    dd 0xd6a00012, 0x0201ff15, 0x7f7f7f7f    ; 01c0c: v_cvt_scale_pk8_bf16_fp4 v[18:21], v21, 0x7f7f7f7f
    dd 0xd6a000c6, 0x0201ff02, 0x7f7f7f7f    ; 01c18: v_cvt_scale_pk8_bf16_fp4 v[198:201], v2, 0x7f7f7f7f
    dd 0x32048f59    ; 01c24: v_lshrrev_b32_e32 v2, v89, v71
    dd 0x7e62d92d    ; 01c28: v_cvt_f32_fp8_e32 v49, v45
    dd 0xd5ec102d, 0x0201012d    ; 01c2c: v_cvt_f32_fp8_e64 v45, v45 byte_sel:1
    dd 0x7e74d92e    ; 01c34: v_cvt_f32_fp8_e32 v58, v46
    dd 0xd5ec102e, 0x0201012e    ; 01c38: v_cvt_f32_fp8_e64 v46, v46 byte_sel:1
    dd 0x7e7ad92f    ; 01c40: v_cvt_f32_fp8_e32 v61, v47
    dd 0xd5ec102f, 0x0201012f    ; 01c44: v_cvt_f32_fp8_e64 v47, v47 byte_sel:1
    dd 0xd76d0010, 0x02000110    ; 01c4c: v_cvt_pk_bf16_f32 v16, v16, s0
    dd 0xd76d0011, 0x02000111    ; 01c54: v_cvt_pk_bf16_f32 v17, v17, s0
    dd 0xd76d002a, 0x0200012a    ; 01c5c: v_cvt_pk_bf16_f32 v42, v42, s0
    dd 0xd76d008a, 0x0200012b    ; 01c64: v_cvt_pk_bf16_f32 v138, v43, s0
    dd 0xd76d008b, 0x02000130    ; 01c6c: v_cvt_pk_bf16_f32 v139, v48, s0
    dd 0xd76d008c, 0x0200012c    ; 01c74: v_cvt_pk_bf16_f32 v140, v44, s0
    dd 0xd6a00036, 0x0201ff16, 0x7f7f7f7f    ; 01c7c: v_cvt_scale_pk8_bf16_fp4 v[54:57], v22, 0x7f7f7f7f
    dd 0xd6a0003e, 0x0201ff17, 0x7f7f7f7f    ; 01c88: v_cvt_scale_pk8_bf16_fp4 v[62:65], v23, 0x7f7f7f7f
    dd 0xd6a0004a, 0x0201ff18, 0x7f7f7f7f    ; 01c94: v_cvt_scale_pk8_bf16_fp4 v[74:77], v24, 0x7f7f7f7f
    dd 0xd6a00016, 0x0201ff19, 0x7f7f7f7f    ; 01ca0: v_cvt_scale_pk8_bf16_fp4 v[22:25], v25, 0x7f7f7f7f
    dd 0xd6a00082, 0x0201ff1a, 0x7f7f7f7f    ; 01cac: v_cvt_scale_pk8_bf16_fp4 v[130:133], v26, 0x7f7f7f7f
    dd 0xd6a00086, 0x0201ff1b, 0x7f7f7f7f    ; 01cb8: v_cvt_scale_pk8_bf16_fp4 v[134:137], v27, 0x7f7f7f7f
    dd 0xd6a0008e, 0x0201ff1c, 0x7f7f7f7f    ; 01cc4: v_cvt_scale_pk8_bf16_fp4 v[142:145], v28, 0x7f7f7f7f
    dd 0xd6a0001a, 0x0201ff1d, 0x7f7f7f7f    ; 01cd0: v_cvt_scale_pk8_bf16_fp4 v[26:29], v29, 0x7f7f7f7f
    dd 0x7e76d902    ; 01cdc: v_cvt_f32_fp8_e32 v59, v2
    dd 0xd5ec1002, 0x02010102    ; 01ce0: v_cvt_f32_fp8_e64 v2, v2 byte_sel:1
    dd 0x7e78d903    ; 01ce8: v_cvt_f32_fp8_e32 v60, v3
    dd 0xd76d009e, 0x02000131    ; 01cec: v_cvt_pk_bf16_f32 v158, v49, s0
    dd 0xd76d009f, 0x0200012d    ; 01cf4: v_cvt_pk_bf16_f32 v159, v45, s0
    dd 0xd76d00a0, 0x0200013a    ; 01cfc: v_cvt_pk_bf16_f32 v160, v58, s0
    dd 0xd76d00de, 0x0200012e    ; 01d04: v_cvt_pk_bf16_f32 v222, v46, s0
    dd 0xbf860040    ; 01d0c: s_set_vgpr_msb 64
    dd 0xd76d000f, 0x0200012f    ; 01d10: v_cvt_pk_bf16_f32 v15 /*v271*/, v47, s0
    dd 0xbf864000    ; 01d18: s_set_vgpr_msb 0x4000
    dd 0xd59c008d, 0x0201012a    ; 01d1c: v_mov_b16_e64 v141.l, v42.l
    dd 0xcc2a402d, 0x0a022125    ; 01d24: v_pk_mul_bf16 v45, v37, v16 op_sel_hi:[1,0]
    dd 0xcc2a402c, 0x0a022124    ; 01d2c: v_pk_mul_bf16 v44, v36, v16 op_sel_hi:[1,0]
    dd 0xcc2a402b, 0x0a022123    ; 01d34: v_pk_mul_bf16 v43, v35, v16 op_sel_hi:[1,0]
    dd 0xcc2a402a, 0x0a022122    ; 01d3c: v_pk_mul_bf16 v42, v34, v16 op_sel_hi:[1,0]
    dd 0xcc2a4031, 0x0a022129    ; 01d44: v_pk_mul_bf16 v49, v41, v16 op_sel_hi:[1,0]
    dd 0xcc2a4030, 0x0a022128    ; 01d4c: v_pk_mul_bf16 v48, v40, v16 op_sel_hi:[1,0]
    dd 0xcc2a402f, 0x0a022127    ; 01d54: v_pk_mul_bf16 v47, v39, v16 op_sel_hi:[1,0]
    dd 0xcc2a402e, 0x0a022126    ; 01d5c: v_pk_mul_bf16 v46, v38, v16 op_sel_hi:[1,0]
    dd 0xcc2a4025, 0x0a022335    ; 01d64: v_pk_mul_bf16 v37, v53, v17 op_sel_hi:[1,0]
    dd 0xcc2a4024, 0x0a022334    ; 01d6c: v_pk_mul_bf16 v36, v52, v17 op_sel_hi:[1,0]
    dd 0xcc2a4023, 0x0a022333    ; 01d74: v_pk_mul_bf16 v35, v51, v17 op_sel_hi:[1,0]
    dd 0xcc2a4022, 0x0a022332    ; 01d7c: v_pk_mul_bf16 v34, v50, v17 op_sel_hi:[1,0]
    dd 0xcc2a4029, 0x0a022315    ; 01d84: v_pk_mul_bf16 v41, v21, v17 op_sel_hi:[1,0]
    dd 0xcc2a4028, 0x0a022314    ; 01d8c: v_pk_mul_bf16 v40, v20, v17 op_sel_hi:[1,0]
    dd 0xcc2a4027, 0x0a022313    ; 01d94: v_pk_mul_bf16 v39, v19, v17 op_sel_hi:[1,0]
    dd 0xcc2a4026, 0x0a022312    ; 01d9c: v_pk_mul_bf16 v38, v18, v17 op_sel_hi:[1,0]
    dd 0xd59c0010, 0x0201018a    ; 01da4: v_mov_b16_e64 v16.l, v138.l
    dd 0xd59c0011, 0x0201018b    ; 01dac: v_mov_b16_e64 v17.l, v139.l
    dd 0xd59c0012, 0x0201018c    ; 01db4: v_mov_b16_e64 v18.l, v140.l
    dd 0xd6a00096, 0x0201ff1e, 0x7f7f7f7f    ; 01dbc: v_cvt_scale_pk8_bf16_fp4 v[150:153], v30, 0x7f7f7f7f
    dd 0xd6a0009a, 0x0201ff1f, 0x7f7f7f7f    ; 01dc8: v_cvt_scale_pk8_bf16_fp4 v[154:157], v31, 0x7f7f7f7f
    dd 0xd6a000c2, 0x0201ff20, 0x7f7f7f7f    ; 01dd4: v_cvt_scale_pk8_bf16_fp4 v[194:197], v32, 0x7f7f7f7f
    dd 0xd6a0001e, 0x0201ff21, 0x7f7f7f7f    ; 01de0: v_cvt_scale_pk8_bf16_fp4 v[30:33], v33, 0x7f7f7f7f
    dd 0xd5ec1003, 0x02010103    ; 01dec: v_cvt_f32_fp8_e64 v3, v3 byte_sel:1
    dd 0xd76d00df, 0x0200013b    ; 01df4: v_cvt_pk_bf16_f32 v223, v59, s0
    dd 0xd76d00e0, 0x02000102    ; 01dfc: v_cvt_pk_bf16_f32 v224, v2, s0
    dd 0xd76d00f2, 0x0200013c    ; 01e04: v_cvt_pk_bf16_f32 v242, v60, s0
    dd 0xd76d00f3, 0x0200013d    ; 01e0c: v_cvt_pk_bf16_f32 v243, v61, s0
    dd 0xcc2a403d, 0x0a031b39    ; 01e14: v_pk_mul_bf16 v61, v57, v141 op_sel_hi:[1,0]
    dd 0xcc2a403c, 0x0a031b38    ; 01e1c: v_pk_mul_bf16 v60, v56, v141 op_sel_hi:[1,0]
    dd 0xcc2a403b, 0x0a031b37    ; 01e24: v_pk_mul_bf16 v59, v55, v141 op_sel_hi:[1,0]
    dd 0xcc2a403a, 0x0a031b36    ; 01e2c: v_pk_mul_bf16 v58, v54, v141 op_sel_hi:[1,0]
    dd 0xcc2a4041, 0x0a031b41    ; 01e34: v_pk_mul_bf16 v65, v65, v141 op_sel_hi:[1,0]
    dd 0xcc2a4040, 0x0a031b40    ; 01e3c: v_pk_mul_bf16 v64, v64, v141 op_sel_hi:[1,0]
    dd 0xcc2a403f, 0x0a031b3f    ; 01e44: v_pk_mul_bf16 v63, v63, v141 op_sel_hi:[1,0]
    dd 0xcc2a403e, 0x0a031b3e    ; 01e4c: v_pk_mul_bf16 v62, v62, v141 op_sel_hi:[1,0]
    dd 0xcc2a4035, 0x0a02214d    ; 01e54: v_pk_mul_bf16 v53, v77, v16 op_sel_hi:[1,0]
    dd 0xcc2a4034, 0x0a02214c    ; 01e5c: v_pk_mul_bf16 v52, v76, v16 op_sel_hi:[1,0]
    dd 0xcc2a4033, 0x0a02214b    ; 01e64: v_pk_mul_bf16 v51, v75, v16 op_sel_hi:[1,0]
    dd 0xcc2a4032, 0x0a02214a    ; 01e6c: v_pk_mul_bf16 v50, v74, v16 op_sel_hi:[1,0]
    dd 0xcc2a4039, 0x0a022119    ; 01e74: v_pk_mul_bf16 v57, v25, v16 op_sel_hi:[1,0]
    dd 0xcc2a4038, 0x0a022118    ; 01e7c: v_pk_mul_bf16 v56, v24, v16 op_sel_hi:[1,0]
    dd 0xcc2a4037, 0x0a022117    ; 01e84: v_pk_mul_bf16 v55, v23, v16 op_sel_hi:[1,0]
    dd 0xcc2a4036, 0x0a022116    ; 01e8c: v_pk_mul_bf16 v54, v22, v16 op_sel_hi:[1,0]
    dd 0xcc2a408d, 0x0a022385    ; 01e94: v_pk_mul_bf16 v141, v133, v17 op_sel_hi:[1,0]
    dd 0xcc2a408c, 0x0a022384    ; 01e9c: v_pk_mul_bf16 v140, v132, v17 op_sel_hi:[1,0]
    dd 0xcc2a408b, 0x0a022383    ; 01ea4: v_pk_mul_bf16 v139, v131, v17 op_sel_hi:[1,0]
    dd 0xcc2a408a, 0x0a022382    ; 01eac: v_pk_mul_bf16 v138, v130, v17 op_sel_hi:[1,0]
    dd 0xcc2a4095, 0x0a022389    ; 01eb4: v_pk_mul_bf16 v149, v137, v17 op_sel_hi:[1,0]
    dd 0xcc2a4094, 0x0a022388    ; 01ebc: v_pk_mul_bf16 v148, v136, v17 op_sel_hi:[1,0]
    dd 0xcc2a4093, 0x0a022387    ; 01ec4: v_pk_mul_bf16 v147, v135, v17 op_sel_hi:[1,0]
    dd 0xcc2a4092, 0x0a022386    ; 01ecc: v_pk_mul_bf16 v146, v134, v17 op_sel_hi:[1,0]
    dd 0xcc2a404d, 0x0a022591    ; 01ed4: v_pk_mul_bf16 v77, v145, v18 op_sel_hi:[1,0]
    dd 0xcc2a404c, 0x0a022590    ; 01edc: v_pk_mul_bf16 v76, v144, v18 op_sel_hi:[1,0]
    dd 0xcc2a404b, 0x0a02258f    ; 01ee4: v_pk_mul_bf16 v75, v143, v18 op_sel_hi:[1,0]
    dd 0xcc2a404a, 0x0a02258e    ; 01eec: v_pk_mul_bf16 v74, v142, v18 op_sel_hi:[1,0]
    dd 0xcc2a4085, 0x0a02251d    ; 01ef4: v_pk_mul_bf16 v133, v29, v18 op_sel_hi:[1,0]
    dd 0xcc2a4084, 0x0a02251c    ; 01efc: v_pk_mul_bf16 v132, v28, v18 op_sel_hi:[1,0]
    dd 0xcc2a4083, 0x0a02251b    ; 01f04: v_pk_mul_bf16 v131, v27, v18 op_sel_hi:[1,0]
    dd 0xcc2a4082, 0x0a02251a    ; 01f0c: v_pk_mul_bf16 v130, v26, v18 op_sel_hi:[1,0]
    dd 0xd59c0010, 0x0201019e    ; 01f14: v_mov_b16_e64 v16.l, v158.l
    dd 0xd59c0011, 0x0201019f    ; 01f1c: v_mov_b16_e64 v17.l, v159.l
    dd 0xd59c0012, 0x020101a0    ; 01f24: v_mov_b16_e64 v18.l, v160.l
    dd 0xd6a000d2, 0x0201ff04, 0x7f7f7f7f    ; 01f2c: v_cvt_scale_pk8_bf16_fp4 v[210:213], v4, 0x7f7f7f7f
    dd 0xd6a000d6, 0x0201ff05, 0x7f7f7f7f    ; 01f38: v_cvt_scale_pk8_bf16_fp4 v[214:217], v5, 0x7f7f7f7f
    dd 0xd6a000da, 0x0201ff06, 0x7f7f7f7f    ; 01f44: v_cvt_scale_pk8_bf16_fp4 v[218:221], v6, 0x7f7f7f7f
    dd 0xd6a00004, 0x0201ff07, 0x7f7f7f7f    ; 01f50: v_cvt_scale_pk8_bf16_fp4 v[4:7], v7, 0x7f7f7f7f
    dd 0xd6a000e2, 0x0201ff08, 0x7f7f7f7f    ; 01f5c: v_cvt_scale_pk8_bf16_fp4 v[226:229], v8, 0x7f7f7f7f
    dd 0xd6a000ee, 0x0201ff0c, 0x7f7f7f7f    ; 01f68: v_cvt_scale_pk8_bf16_fp4 v[238:241], v12, 0x7f7f7f7f
    dd 0xd6a000f6, 0x0201ff0d, 0x7f7f7f7f    ; 01f74: v_cvt_scale_pk8_bf16_fp4 v[246:249], v13, 0x7f7f7f7f
    dd 0xd76d0003, 0x02000103    ; 01f80: v_cvt_pk_bf16_f32 v3, v3, s0
    dd 0xcc2a4099, 0x0a022199    ; 01f88: v_pk_mul_bf16 v153, v153, v16 op_sel_hi:[1,0]
    dd 0xcc2a4098, 0x0a022198    ; 01f90: v_pk_mul_bf16 v152, v152, v16 op_sel_hi:[1,0]
    dd 0xcc2a4097, 0x0a022197    ; 01f98: v_pk_mul_bf16 v151, v151, v16 op_sel_hi:[1,0]
    dd 0xcc2a4096, 0x0a022196    ; 01fa0: v_pk_mul_bf16 v150, v150, v16 op_sel_hi:[1,0]
    dd 0xcc2a40a1, 0x0a02219d    ; 01fa8: v_pk_mul_bf16 v161, v157, v16 op_sel_hi:[1,0]
    dd 0xcc2a40a0, 0x0a02219c    ; 01fb0: v_pk_mul_bf16 v160, v156, v16 op_sel_hi:[1,0]
    dd 0xcc2a409f, 0x0a02219b    ; 01fb8: v_pk_mul_bf16 v159, v155, v16 op_sel_hi:[1,0]
    dd 0xcc2a409e, 0x0a02219a    ; 01fc0: v_pk_mul_bf16 v158, v154, v16 op_sel_hi:[1,0]
    dd 0xcc2a4089, 0x0a0223c5    ; 01fc8: v_pk_mul_bf16 v137, v197, v17 op_sel_hi:[1,0]
    dd 0xcc2a4088, 0x0a0223c4    ; 01fd0: v_pk_mul_bf16 v136, v196, v17 op_sel_hi:[1,0]
    dd 0xcc2a4087, 0x0a0223c3    ; 01fd8: v_pk_mul_bf16 v135, v195, v17 op_sel_hi:[1,0]
    dd 0xcc2a4086, 0x0a0223c2    ; 01fe0: v_pk_mul_bf16 v134, v194, v17 op_sel_hi:[1,0]
    dd 0xcc2a4091, 0x0a022321    ; 01fe8: v_pk_mul_bf16 v145, v33, v17 op_sel_hi:[1,0]
    dd 0xcc2a4090, 0x0a022320    ; 01ff0: v_pk_mul_bf16 v144, v32, v17 op_sel_hi:[1,0]
    dd 0xcc2a408f, 0x0a02231f    ; 01ff8: v_pk_mul_bf16 v143, v31, v17 op_sel_hi:[1,0]
    dd 0xcc2a408e, 0x0a02231e    ; 02000: v_pk_mul_bf16 v142, v30, v17 op_sel_hi:[1,0]
    dd 0xcc2a40c9, 0x0a0225c9    ; 02008: v_pk_mul_bf16 v201, v201, v18 op_sel_hi:[1,0]
    dd 0xcc2a40c8, 0x0a0225c8    ; 02010: v_pk_mul_bf16 v200, v200, v18 op_sel_hi:[1,0]
    dd 0xcc2a40c7, 0x0a0225c7    ; 02018: v_pk_mul_bf16 v199, v199, v18 op_sel_hi:[1,0]
    dd 0xcc2a40c6, 0x0a0225c6    ; 02020: v_pk_mul_bf16 v198, v198, v18 op_sel_hi:[1,0]
    dd 0xcc2a40d1, 0x0a0225cd    ; 02028: v_pk_mul_bf16 v209, v205, v18 op_sel_hi:[1,0]
    dd 0xcc2a40d0, 0x0a0225cc    ; 02030: v_pk_mul_bf16 v208, v204, v18 op_sel_hi:[1,0]
    dd 0xcc2a40cf, 0x0a0225cb    ; 02038: v_pk_mul_bf16 v207, v203, v18 op_sel_hi:[1,0]
    dd 0xcc2a40ce, 0x0a0225ca    ; 02040: v_pk_mul_bf16 v206, v202, v18 op_sel_hi:[1,0]
    dd 0xd59c0010, 0x020101de    ; 02048: v_mov_b16_e64 v16.l, v222.l
    dd 0xd59c0011, 0x020101df    ; 02050: v_mov_b16_e64 v17.l, v223.l
    dd 0xd59c0012, 0x020101e0    ; 02058: v_mov_b16_e64 v18.l, v224.l
    dd 0xd6a000e6, 0x0201ff09, 0x7f7f7f7f    ; 02060: v_cvt_scale_pk8_bf16_fp4 v[230:233], v9, 0x7f7f7f7f
    dd 0xd6a000ea, 0x0201ff0a, 0x7f7f7f7f    ; 0206c: v_cvt_scale_pk8_bf16_fp4 v[234:237], v10, 0x7f7f7f7f
    dd 0xd6a00008, 0x0201ff0b, 0x7f7f7f7f    ; 02078: v_cvt_scale_pk8_bf16_fp4 v[8:11], v11, 0x7f7f7f7f
    dd 0xbf860040    ; 02084: s_set_vgpr_msb 64
    dd 0xd6a00002, 0x0201ff0e, 0x7f7f7f7f    ; 02088: v_cvt_scale_pk8_bf16_fp4 v[2:5] /*v[258:261]*/, v14, 0x7f7f7f7f
    dd 0xbf864000    ; 02094: s_set_vgpr_msb 0x4000
    dd 0xd6a0000c, 0x0201ff0f, 0x7f7f7f7f    ; 02098: v_cvt_scale_pk8_bf16_fp4 v[12:15], v15, 0x7f7f7f7f
    dd 0xcc2a40c5, 0x0a0221d9    ; 020a4: v_pk_mul_bf16 v197, v217, v16 op_sel_hi:[1,0]
    dd 0xcc2a40c4, 0x0a0221d8    ; 020ac: v_pk_mul_bf16 v196, v216, v16 op_sel_hi:[1,0]
    dd 0xcc2a40c3, 0x0a0221d7    ; 020b4: v_pk_mul_bf16 v195, v215, v16 op_sel_hi:[1,0]
    dd 0xcc2a40c2, 0x0a0221d6    ; 020bc: v_pk_mul_bf16 v194, v214, v16 op_sel_hi:[1,0]
    dd 0xcc2a40d9, 0x0a0223dd    ; 020c4: v_pk_mul_bf16 v217, v221, v17 op_sel_hi:[1,0]
    dd 0xcc2a40d8, 0x0a0223dc    ; 020cc: v_pk_mul_bf16 v216, v220, v17 op_sel_hi:[1,0]
    dd 0xcc2a40d7, 0x0a0223db    ; 020d4: v_pk_mul_bf16 v215, v219, v17 op_sel_hi:[1,0]
    dd 0xcc2a40d6, 0x0a0223da    ; 020dc: v_pk_mul_bf16 v214, v218, v17 op_sel_hi:[1,0]
    dd 0xcc2a40df, 0x0a022305    ; 020e4: v_pk_mul_bf16 v223, v5, v17 op_sel_hi:[1,0]
    dd 0xcc2a40de, 0x0a022304    ; 020ec: v_pk_mul_bf16 v222, v4, v17 op_sel_hi:[1,0]
    dd 0xcc2a40cd, 0x0a0225e5    ; 020f4: v_pk_mul_bf16 v205, v229, v18 op_sel_hi:[1,0]
    dd 0xcc2a40cc, 0x0a0225e4    ; 020fc: v_pk_mul_bf16 v204, v228, v18 op_sel_hi:[1,0]
    dd 0xcc2a40cb, 0x0a0225e3    ; 02104: v_pk_mul_bf16 v203, v227, v18 op_sel_hi:[1,0]
    dd 0xcc2a40ca, 0x0a0225e2    ; 0210c: v_pk_mul_bf16 v202, v226, v18 op_sel_hi:[1,0]
    dd 0xd59c0004, 0x020101f2    ; 02114: v_mov_b16_e64 v4.l, v242.l
    dd 0xd59c0005, 0x020101f3    ; 0211c: v_mov_b16_e64 v5.l, v243.l
    dd 0xcc2a40dd, 0x0a0207f1    ; 02124: v_pk_mul_bf16 v221, v241, v3 op_sel_hi:[1,0]
    dd 0xcc2a40dc, 0x0a0207f0    ; 0212c: v_pk_mul_bf16 v220, v240, v3 op_sel_hi:[1,0]
    dd 0xcc2a40db, 0x0a0207ef    ; 02134: v_pk_mul_bf16 v219, v239, v3 op_sel_hi:[1,0]
    dd 0xcc2a40da, 0x0a0207ee    ; 0213c: v_pk_mul_bf16 v218, v238, v3 op_sel_hi:[1,0]
    dd 0xcc2a40e5, 0x0a0207f9    ; 02144: v_pk_mul_bf16 v229, v249, v3 op_sel_hi:[1,0]
    dd 0xcc2a40e4, 0x0a0207f8    ; 0214c: v_pk_mul_bf16 v228, v248, v3 op_sel_hi:[1,0]
    dd 0xcc2a40e3, 0x0a0207f7    ; 02154: v_pk_mul_bf16 v227, v247, v3 op_sel_hi:[1,0]
    dd 0xcc2a40e2, 0x0a0207f6    ; 0215c: v_pk_mul_bf16 v226, v246, v3 op_sel_hi:[1,0]
    dd 0xbf860001    ; 02164: s_set_vgpr_msb 1
    dd 0xd59c0003, 0x0201010f    ; 02168: v_mov_b16_e64 v3.l, v15.l /*v271.l*/
    dd 0x7e040384    ; 02170: v_mov_b32_e32 v2, v132 /*v388*/
    dd 0xbf860100    ; 02174: s_set_vgpr_msb 0x100
    dd 0xcc2a409d, 0x0a0221d5    ; 02178: v_pk_mul_bf16 v157, v213, v16 op_sel_hi:[1,0]
    dd 0xcc2a409c, 0x0a0221d4    ; 02180: v_pk_mul_bf16 v156, v212, v16 op_sel_hi:[1,0]
    dd 0xcc2a409b, 0x0a0221d3    ; 02188: v_pk_mul_bf16 v155, v211, v16 op_sel_hi:[1,0]
    dd 0xcc2a409a, 0x0a0221d2    ; 02190: v_pk_mul_bf16 v154, v210, v16 op_sel_hi:[1,0]
    dd 0xcc2a40e1, 0x0a022307    ; 02198: v_pk_mul_bf16 v225, v7, v17 op_sel_hi:[1,0]
    dd 0xcc2a40e0, 0x0a022306    ; 021a0: v_pk_mul_bf16 v224, v6, v17 op_sel_hi:[1,0]
    dd 0xcc2a40d5, 0x0a0225e9    ; 021a8: v_pk_mul_bf16 v213, v233, v18 op_sel_hi:[1,0]
    dd 0xcc2a40d4, 0x0a0225e8    ; 021b0: v_pk_mul_bf16 v212, v232, v18 op_sel_hi:[1,0]
    dd 0xcc2a40d3, 0x0a0225e7    ; 021b8: v_pk_mul_bf16 v211, v231, v18 op_sel_hi:[1,0]
    dd 0xcc2a40d2, 0x0a0225e6    ; 021c0: v_pk_mul_bf16 v210, v230, v18 op_sel_hi:[1,0]
    dd 0xcc2a40ed, 0x0a0209ed    ; 021c8: v_pk_mul_bf16 v237, v237, v4 op_sel_hi:[1,0]
    dd 0xcc2a40ec, 0x0a0209ec    ; 021d0: v_pk_mul_bf16 v236, v236, v4 op_sel_hi:[1,0]
    dd 0xcc2a40eb, 0x0a0209eb    ; 021d8: v_pk_mul_bf16 v235, v235, v4 op_sel_hi:[1,0]
    dd 0xcc2a40ea, 0x0a0209ea    ; 021e0: v_pk_mul_bf16 v234, v234, v4 op_sel_hi:[1,0]
    dd 0xcc2a40f5, 0x0a02090b    ; 021e8: v_pk_mul_bf16 v245, v11, v4 op_sel_hi:[1,0]
    dd 0xcc2a40f4, 0x0a02090a    ; 021f0: v_pk_mul_bf16 v244, v10, v4 op_sel_hi:[1,0]
    dd 0xcc2a40f3, 0x0a020909    ; 021f8: v_pk_mul_bf16 v243, v9, v4 op_sel_hi:[1,0]
    dd 0xcc2a40f2, 0x0a020908    ; 02200: v_pk_mul_bf16 v242, v8, v4 op_sel_hi:[1,0]
    dd 0xbf860001    ; 02208: s_set_vgpr_msb 1
    dd 0xcc2a40f9, 0x0a020b05    ; 0220c: v_pk_mul_bf16 v249, v5 /*v261*/, v5 op_sel_hi:[1,0]
    dd 0xcc2a40f8, 0x0a020b04    ; 02214: v_pk_mul_bf16 v248, v4 /*v260*/, v5 op_sel_hi:[1,0]
    dd 0xcc2a40f7, 0x0a020b03    ; 0221c: v_pk_mul_bf16 v247, v3 /*v259*/, v5 op_sel_hi:[1,0]
    dd 0xcc2a40f6, 0x0a020b02    ; 02224: v_pk_mul_bf16 v246, v2 /*v258*/, v5 op_sel_hi:[1,0]
    dd 0xbf860140    ; 0222c: s_set_vgpr_msb 0x140
    dd 0xcc2a4005, 0x0a020b0f    ; 02230: v_pk_mul_bf16 v5 /*v261*/, v15, v5 op_sel_hi:[1,0]
    dd 0xcc2a4004, 0x0a020b0e    ; 02238: v_pk_mul_bf16 v4 /*v260*/, v14, v5 op_sel_hi:[1,0]
    dd 0xcc2a4003, 0x0a020b0d    ; 02240: v_pk_mul_bf16 v3 /*v259*/, v13, v5 op_sel_hi:[1,0]
    dd 0xcc2a4002, 0x0a020b0c    ; 02248: v_pk_mul_bf16 v2 /*v258*/, v12, v5 op_sel_hi:[1,0]
    dd 0xbf864001    ; 02250: s_set_vgpr_msb 0x4001
    dd 0xcc2a40e9, 0x0a020713    ; 02254: v_pk_mul_bf16 v233, v19 /*v275*/, v3 op_sel_hi:[1,0]
    dd 0xcc2a40e8, 0x0a020712    ; 0225c: v_pk_mul_bf16 v232, v18 /*v274*/, v3 op_sel_hi:[1,0]
    dd 0xcc2a40e7, 0x0a020711    ; 02264: v_pk_mul_bf16 v231, v17 /*v273*/, v3 op_sel_hi:[1,0]
    dd 0xcc2a40e6, 0x0a020710    ; 0226c: v_pk_mul_bf16 v230, v16 /*v272*/, v3 op_sel_hi:[1,0]
    dd 0xcc2a40f1, 0x0a020717    ; 02274: v_pk_mul_bf16 v241, v23 /*v279*/, v3 op_sel_hi:[1,0]
    dd 0xcc2a40f0, 0x0a020716    ; 0227c: v_pk_mul_bf16 v240, v22 /*v278*/, v3 op_sel_hi:[1,0]
    dd 0xcc2a40ef, 0x0a020715    ; 02284: v_pk_mul_bf16 v239, v21 /*v277*/, v3 op_sel_hi:[1,0]
    dd 0xcc2a40ee, 0x0a020714    ; 0228c: v_pk_mul_bf16 v238, v20 /*v276*/, v3 op_sel_hi:[1,0]
    dd 0xbe8200a0    ; 02294: s_mov_b32 s2, 32
    dd 0xbe8100b0    ; 02298: s_mov_b32 s1, 48
    dd 0xb00300a0    ; 0229c: s_movk_i32 s3, 0xa0
    dd 0xb00400b0    ; 022a0: s_movk_i32 s4, 0xb0
    dd 0xb0054420    ; 022a4: s_movk_i32 s5, 0x4420
    dd 0xb0064430    ; 022a8: s_movk_i32 s6, 0x4430
    dd 0xb00744a0    ; 022ac: s_movk_i32 s7, 0x44a0
    dd 0xb00844b0    ; 022b0: s_movk_i32 s8, 0x44b0
    dd 0xbe8900ff, 0x00008820    ; 022b4: s_mov_b32 s9, 0x8820
    dd 0xbe8a00ff, 0x00008830    ; 022bc: s_mov_b32 s10, 0x8830
    dd 0xbe8c00ff, 0x000088a0    ; 022c4: s_mov_b32 s12, 0x88a0
    dd 0xbe8b00ff, 0x000088b0    ; 022cc: s_mov_b32 s11, 0x88b0
    dd 0xbe8d00ff, 0x0000cc20    ; 022d4: s_mov_b32 s13, 0xcc20
    dd 0xbe8e00ff, 0x0000cc30    ; 022dc: s_mov_b32 s14, 0xcc30
    dd 0xbe8f00ff, 0x0000cca0    ; 022e4: s_mov_b32 s15, 0xcca0
    dd 0xbe9000ff, 0x0000ccb0    ; 022ec: s_mov_b32 s16, 0xccb0
    dd 0xbf860100    ; 022f4: s_set_vgpr_msb 0x100
    dd 0xbfa00019    ; 022f8: s_branch 25
    dd 0xb0010050    ; 022fc: s_movk_i32 s1, 0x50
    dd 0xb00300c0    ; 02300: s_movk_i32 s3, 0xc0
    dd 0xb00400d0    ; 02304: s_movk_i32 s4, 0xd0
    dd 0xb0054440    ; 02308: s_movk_i32 s5, 0x4440
    dd 0xb0064450    ; 0230c: s_movk_i32 s6, 0x4450
    dd 0xb00744c0    ; 02310: s_movk_i32 s7, 0x44c0
    dd 0xb00844d0    ; 02314: s_movk_i32 s8, 0x44d0
    dd 0xbe8900ff, 0x00008840    ; 02318: s_mov_b32 s9, 0x8840
    dd 0xbe8a00ff, 0x00008850    ; 02320: s_mov_b32 s10, 0x8850
    dd 0xbe8c00ff, 0x000088c0    ; 02328: s_mov_b32 s12, 0x88c0
    dd 0xbe8b00ff, 0x000088d0    ; 02330: s_mov_b32 s11, 0x88d0
    dd 0xbe8d00ff, 0x0000cc40    ; 02338: s_mov_b32 s13, 0xcc40
    dd 0xbe8e00ff, 0x0000cc50    ; 02340: s_mov_b32 s14, 0xcc50
    dd 0xbe8f00ff, 0x0000ccc0    ; 02348: s_mov_b32 s15, 0xccc0
    dd 0xbe9000ff, 0x0000ccd0    ; 02350: s_mov_b32 s16, 0xccd0
    dd 0xbfc60005    ; 02358: s_wait_dscnt 0x5
    dd 0x7e040361    ; 0235c: v_mov_b32_e32 v2, v97
    dd 0xbf870001    ; 02360: s_delay_alu instid0(VALU_DEP_1)
    dd 0xcf410002, 0x00020001, 0x04000203    ; 02364: v_dual_add_nc_u32 v3, s2, v2 :: v_dual_add_nc_u32 v4, s1, v2
    dd 0xbfc60004    ; 02370: s_wait_dscnt 0x4
    dd 0xcf410003, 0x00020004, 0x06000205    ; 02374: v_dual_add_nc_u32 v5, s3, v2 :: v_dual_add_nc_u32 v6, s4, v2
    dd 0xcf410005, 0x00020006, 0x08000207    ; 02380: v_dual_add_nc_u32 v7, s5, v2 :: v_dual_add_nc_u32 v8, s6, v2
    dd 0xbf880f9f    ; 0238c: s_wait_alu depctr_va_vdst(0)
    dd 0xdb7c0000, 0x00002a02    ; 02390: ds_store_b128 v2, v[42:45]
    dd 0xdb7c0010, 0x00002e02    ; 02398: ds_store_b128 v2, v[46:49] offset:16
    dd 0xdb7c0080, 0x00003a02    ; 023a0: ds_store_b128 v2, v[58:61] offset:128
    dd 0xdb7c0090, 0x00003e02    ; 023a8: ds_store_b128 v2, v[62:65] offset:144
    dd 0xdb7c4400, 0x00008a02    ; 023b0: ds_store_b128 v2, v[138:141] offset:17408
    dd 0xdb7c4410, 0x00009202    ; 023b8: ds_store_b128 v2, v[146:149] offset:17424
    dd 0xdb7c4480, 0x00009602    ; 023c0: ds_store_b128 v2, v[150:153] offset:17536
    dd 0xdb7c4490, 0x00009e02    ; 023c8: ds_store_b128 v2, v[158:161] offset:17552
    dd 0xdb7c8800, 0x0000c602    ; 023d0: ds_store_b128 v2, v[198:201] offset:34816
    dd 0xdb7c8810, 0x0000ce02    ; 023d8: ds_store_b128 v2, v[206:209] offset:34832
    dd 0xbf860004    ; 023e0: s_set_vgpr_msb 4
    dd 0xdb7ccc90, 0x00000202    ; 023e4: ds_store_b128 v2, v[2:5] /*v[258:261]*/ offset:52368
    dd 0xbf860400    ; 023ec: s_set_vgpr_msb 0x400
    dd 0xdb7ccc80, 0x0000f602    ; 023f0: ds_store_b128 v2, v[246:249] offset:52352
    dd 0xdb7c8880, 0x0000d602    ; 023f8: ds_store_b128 v2, v[214:217] offset:34944
    dd 0xdb7c8890, 0x0000de02    ; 02400: ds_store_b128 v2, v[222:225] offset:34960
    dd 0xdb7ccc10, 0x0000f202    ; 02408: ds_store_b128 v2, v[242:245] offset:52240
    dd 0xdb7ccc00, 0x0000ea02    ; 02410: ds_store_b128 v2, v[234:237] offset:52224
    dd 0xdb7c0000, 0x00002203    ; 02418: ds_store_b128 v3, v[34:37]
    dd 0xdb7c0000, 0x00003205    ; 02420: ds_store_b128 v5, v[50:53]
    dd 0xdb7c0000, 0x00002604    ; 02428: ds_store_b128 v4, v[38:41]
    dd 0xdb7c0000, 0x00004a07    ; 02430: ds_store_b128 v7, v[74:77]
    dd 0xdb7c0000, 0x00003606    ; 02438: ds_store_b128 v6, v[54:57]
    dd 0xdb7c0000, 0x00008208    ; 02440: ds_store_b128 v8, v[130:133]
    dd 0xbf88ff8f    ; 02448: s_wait_alu depctr_vm_vsrc(3)
    dd 0xcf410007, 0x00020008, 0x04000203    ; 0244c: v_dual_add_nc_u32 v3, s7, v2 :: v_dual_add_nc_u32 v4, s8, v2
    dd 0xbf860040    ; 02458: s_set_vgpr_msb 64
    dd 0x3116b084    ; 0245c: v_lshlrev_b32_e32 v139 /*v395*/, 4, v88
    dd 0xbf88ff87    ; 02460: s_wait_alu depctr_vm_vsrc(1)
    dd 0xbf864000    ; 02464: s_set_vgpr_msb 0x4000
    dd 0xcf410009, 0x0002000a, 0x06000205    ; 02468: v_dual_add_nc_u32 v5, s9, v2 :: v_dual_add_nc_u32 v6, s10, v2
    dd 0x4a0e040c    ; 02474: v_add_nc_u32_e32 v7, s12, v2
    dd 0xbf860045    ; 02478: s_set_vgpr_msb 0x45
    dd 0xcf10810d, 0x000e0080, 0x83000087    ; 0247c: v_dual_add_f32 v135 /*v391*/, v13 /*v269*/, v14 /*v270*/ :: v_dual_mov_b32 v131 /*v387*/, 0
    dd 0x31040c84    ; 02488: v_lshlrev_b32_e32 v130 /*v386*/, 4, v6 /*v262*/
    dd 0xbf885f9f    ; 0248c: s_wait_alu depctr_va_vdst(5)
    dd 0xbf864500    ; 02490: s_set_vgpr_msb 0x4500
    dd 0xdb7c0000, 0x00008603    ; 02494: ds_store_b128 v3, v[134:137]
    dd 0xdb7c0000, 0x00008e04    ; 0249c: ds_store_b128 v4, v[142:145]
    dd 0xbf883f9f    ; 024a4: s_wait_alu depctr_va_vdst(3)
    dd 0xdb7c0000, 0x00009a05    ; 024a8: ds_store_b128 v5, v[154:157]
    dd 0xdb7c0000, 0x0000c206    ; 024b0: ds_store_b128 v6, v[194:197]
    dd 0xbf882f9f    ; 024b8: s_wait_alu depctr_va_vdst(2)
    dd 0xdb7c0000, 0x0000ca07    ; 024bc: ds_store_b128 v7, v[202:205]
    dd 0xbf88ff8f    ; 024c4: s_wait_alu depctr_vm_vsrc(3)
    dd 0xcf41000b, 0x0002000d, 0x04000203    ; 024c8: v_dual_add_nc_u32 v3, s11, v2 :: v_dual_add_nc_u32 v4, s13, v2
    dd 0xbf88ff8b    ; 024d4: s_wait_alu depctr_vm_vsrc(2)
    dd 0x4a0a040e    ; 024d8: v_add_nc_u32_e32 v5, s14, v2
    dd 0xbf860050    ; 024dc: s_set_vgpr_msb 0x50
    dd 0xd656008c, 0x062d125b    ; 024e0: v_lshl_or_b32 v140 /*v396*/, s91, 9, v139 /*v395*/
    dd 0xbf88ff87    ; 024e8: s_wait_alu depctr_vm_vsrc(1)
    dd 0xbf865000    ; 024ec: s_set_vgpr_msb 0x5000
    dd 0xcf41000f, 0x00020010, 0x02000206    ; 024f0: v_dual_add_nc_u32 v6, s15, v2 :: v_dual_add_nc_u32 v2, s16, v2
    dd 0x8466825b    ; 024fc: s_lshl_b32 s102, s91, 2
    dd 0xbee70080    ; 02500: s_mov_b32 s103, 0
    dd 0xbf883f9f    ; 02504: s_wait_alu depctr_va_vdst(3)
    dd 0xdb7c0000, 0x0000d203    ; 02508: ds_store_b128 v3, v[210:213]
    dd 0xdb7c0000, 0x0000da04    ; 02510: ds_store_b128 v4, v[218:221]
    dd 0xbf882f9f    ; 02518: s_wait_alu depctr_va_vdst(2)
    dd 0xdb7c0000, 0x0000e205    ; 0251c: ds_store_b128 v5, v[226:229]
    dd 0xbf880f9f    ; 02524: s_wait_alu depctr_va_vdst(0)
    dd 0xdb7c0000, 0x0000e606    ; 02528: ds_store_b128 v6, v[230:233]
    dd 0xdb7c0000, 0x0000ee02    ; 02530: ds_store_b128 v2, v[238:241]
    dd 0xbf88ff93    ; 02538: s_wait_alu depctr_vm_vsrc(4)
    dd 0xbf860004    ; 0253c: s_set_vgpr_msb 4
    dd 0xd76d0003, 0x0202115d    ; 02540: v_cvt_pk_bf16_f32 v3, v93, v8 /*v264*/
    dd 0xbf88ff83    ; 02548: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf860400    ; 0254c: s_set_vgpr_msb 0x400
    dd 0xd76d0002, 0x0202b95a    ; 02550: v_cvt_pk_bf16_f32 v2, v90, v92
    dd 0xbf860005    ; 02558: s_set_vgpr_msb 5
    dd 0x50b90466    ; 0255c: v_add_nc_u64_e32 v[92:93], s[102:103], v[130:131] /*v[386:387]*/
    dd 0x7c920c87    ; 02560: v_cmp_lt_u32_e32 vcc_lo, 7, v6 /*v262*/
    dd 0xd76d0005, 0x0202190b    ; 02564: v_cvt_pk_bf16_f32 v5, v11 /*v267*/, v12 /*v268*/
    dd 0xd76d0004, 0x02021509    ; 0256c: v_cvt_pk_bf16_f32 v4, v9 /*v265*/, v10 /*v266*/
    dd 0xbe8100ff, 0x00022000    ; 02574: s_mov_b32 s1, 0x22000
    dd 0xbf870009    ; 0257c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf412001, 0x008c0001, 0x58548b06    ; 02580: v_dual_add_nc_u32 v6, s1, v140 /*v396*/ :: v_dual_bitop2_b32 v88, s1, v139 /*v395*/ bitop3:0x54
    dd 0xbf860540    ; 0258c: s_set_vgpr_msb 0x540
    dd 0x37100087    ; 02590: v_and_b32_e32 v136 /*v392*/, 7, v0
    dd 0xd501008a, 0x0001fe80, 0x00000440    ; 02594: v_cndmask_b32_e64 v138 /*v394*/, 0, 0x440, s0
    dd 0xbf864004    ; 025a0: s_set_vgpr_msb 0x4004
    dd 0x4ab504ff, 0x00022800    ; 025a4: v_add_nc_u32_e32 v90, 0x22800, v130 /*v386*/
    dd 0x9600ff5b, 0x00004400    ; 025ac: s_mul_i32 s0, s91, 0x4400
    dd 0xbf860440    ; 025b4: s_set_vgpr_msb 0x440
    dd 0xd5010089, 0x01a98080    ; 025b8: v_cndmask_b32_e64 v137 /*v393*/, 0, 64, vcc_lo
    dd 0xbf884f9f    ; 025c0: s_wait_alu depctr_va_vdst(4)
    dd 0xdb7c0000, 0x00000206    ; 025c4: ds_store_b128 v6, v[2:5]
    dd 0xbf88ff83    ; 025cc: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf864000    ; 025d0: s_set_vgpr_msb 0x4000
    dd 0x4a04b8ff, 0x00022800    ; 025d4: v_add_nc_u32_e32 v2, 0x22800, v92
    dd 0x8126ff00, 0x00011000    ; 025dc: s_add_co_i32 s38, s0, 0x11000
    dd 0xbf07815c    ; 025e4: s_cmp_lg_u32 s92, 1
    dd 0xbf880f9f    ; 025e8: s_wait_alu depctr_va_vdst(0)
    dd 0xd8340000, 0x00006002    ; 025ec: ds_store_b32 v2, v96
    dd 0xbfc60000    ; 025f4: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 025f8: s_barrier_signal -1
    dd 0xbfa1088e    ; 025fc: s_cbranch_scc0 2190
    dd 0x84008668    ; 02600: s_lshl_b32 s0, s104, 6
    dd 0xbf88ff83    ; 02604: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf860015    ; 02608: s_set_vgpr_msb 21
    dd 0x36040e88    ; 0260c: v_and_b32_e32 v2, 8, v7 /*v263*/
    dd 0xd60b0003, 0x0629ff88, 0x00000088    ; 02610: v_mad_u32_u24 v3, v136 /*v392*/, 0x88, v138 /*v394*/
    dd 0x81000061    ; 0261c: s_add_co_i32 s0, s97, s0
    dd 0xbe810067    ; 02620: s_mov_b32 s1, s103
    dd 0x81806000    ; 02624: s_sub_co_i32 s0, s0, s96
    dd 0xbe820067    ; 02628: s_mov_b32 s2, s103
    dd 0xbf861504    ; 0262c: s_set_vgpr_msb 0x1504
    dd 0xd647005d, 0x02071303    ; 02630: v_add_lshl_u32 v93, v3, v137 /*v393*/, 1
    dd 0xbf860400    ; 02638: s_set_vgpr_msb 0x400
    dd 0xcf514000, 0x0002004c, 0x02000203    ; 0263c: v_dual_sub_nc_u32 v3, s0, v2 :: v_dual_sub_nc_u32 v2, s76, v2
    dd 0xbe800067    ; 02648: s_mov_b32 s0, s103
    dd 0xbe830067    ; 0264c: s_mov_b32 s3, s103
    dd 0xbe840067    ; 02650: s_mov_b32 s4, s103
    dd 0xbf870001    ; 02654: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4e06064d    ; 02658: v_subrev_nc_u32_e32 v3, s77, v3
    dd 0x4e04044d    ; 0265c: v_subrev_nc_u32_e32 v2, s77, v2
    dd 0xbe850067    ; 02660: s_mov_b32 s5, s103
    dd 0xbe860067    ; 02664: s_mov_b32 s6, s103
    dd 0xbe870067    ; 02668: s_mov_b32 s7, s103
    dd 0xbe880067    ; 0266c: s_mov_b32 s8, s103
    dd 0xbe890067    ; 02670: s_mov_b32 s9, s103
    dd 0xbe8a0067    ; 02674: s_mov_b32 s10, s103
    dd 0xbe8b0067    ; 02678: s_mov_b32 s11, s103
    dd 0xbe8c0067    ; 0267c: s_mov_b32 s12, s103
    dd 0xbe8d0067    ; 02680: s_mov_b32 s13, s103
    dd 0xbe8e0067    ; 02684: s_mov_b32 s14, s103
    dd 0xbe8f0067    ; 02688: s_mov_b32 s15, s103
    dd 0xbe900067    ; 0268c: s_mov_b32 s16, s103
    dd 0xbe910067    ; 02690: s_mov_b32 s17, s103
    dd 0xbe920067    ; 02694: s_mov_b32 s18, s103
    dd 0xbe930067    ; 02698: s_mov_b32 s19, s103
    dd 0xbe940067    ; 0269c: s_mov_b32 s20, s103
    dd 0xbe950067    ; 026a0: s_mov_b32 s21, s103
    dd 0xbe960067    ; 026a4: s_mov_b32 s22, s103
    dd 0xbe970067    ; 026a8: s_mov_b32 s23, s103
    dd 0xbe980067    ; 026ac: s_mov_b32 s24, s103
    dd 0xbe990067    ; 026b0: s_mov_b32 s25, s103
    dd 0xbe9a0067    ; 026b4: s_mov_b32 s26, s103
    dd 0xbe9b0067    ; 026b8: s_mov_b32 s27, s103
    dd 0xbe9c0067    ; 026bc: s_mov_b32 s28, s103
    dd 0xbe9d0067    ; 026c0: s_mov_b32 s29, s103
    dd 0xbe9e0067    ; 026c4: s_mov_b32 s30, s103
    dd 0xbe9f0067    ; 026c8: s_mov_b32 s31, s103
    dd 0xbea100ff, 0xffffffbf    ; 026cc: s_mov_b32 s33, 0xffffffbf
    dd 0xbf860040    ; 026d4: s_set_vgpr_msb 64
    dd 0xcf410021, 0x00030021, 0x8f00028e    ; 026d8: v_dual_add_nc_u32 v142 /*v398*/, s33, v3 :: v_dual_add_nc_u32 v143 /*v399*/, s33, v2
    dd 0xbf864000    ; 026e4: s_set_vgpr_msb 0x4000
    dd 0x7e403a1e    ; 026e8: v_mov_b64_e32 v[32:33], s[30:31]
    dd 0x7e3c3a1c    ; 026ec: v_mov_b64_e32 v[30:31], s[28:29]
    dd 0x7e383a1a    ; 026f0: v_mov_b64_e32 v[28:29], s[26:27]
    dd 0x7e343a18    ; 026f4: v_mov_b64_e32 v[26:27], s[24:25]
    dd 0x7e303a16    ; 026f8: v_mov_b64_e32 v[24:25], s[22:23]
    dd 0x7e2c3a14    ; 026fc: v_mov_b64_e32 v[22:23], s[20:21]
    dd 0x7e283a12    ; 02700: v_mov_b64_e32 v[20:21], s[18:19]
    dd 0x7e243a10    ; 02704: v_mov_b64_e32 v[18:19], s[16:17]
    dd 0x7e203a0e    ; 02708: v_mov_b64_e32 v[16:17], s[14:15]
    dd 0x7e1c3a0c    ; 0270c: v_mov_b64_e32 v[14:15], s[12:13]
    dd 0x7e183a0a    ; 02710: v_mov_b64_e32 v[12:13], s[10:11]
    dd 0x7e143a08    ; 02714: v_mov_b64_e32 v[10:11], s[8:9]
    dd 0x7e103a06    ; 02718: v_mov_b64_e32 v[8:9], s[6:7]
    dd 0x7e0c3a04    ; 0271c: v_mov_b64_e32 v[6:7], s[4:5]
    dd 0x7e083a02    ; 02720: v_mov_b64_e32 v[4:5], s[2:3]
    dd 0x7e043a00    ; 02724: v_mov_b64_e32 v[2:3], s[0:1]
    dd 0xbf860040    ; 02728: s_set_vgpr_msb 64
    dd 0xd7610000, 0x02012222    ; 0272c: v_writelane_b32 v0 /*v256*/, s34, 17
    dd 0xbf864000    ; 02734: s_set_vgpr_msb 0x4000
    dd 0x7e803b20    ; 02738: v_mov_b64_e32 v[64:65], v[32:33]
    dd 0x7e7c3b1e    ; 0273c: v_mov_b64_e32 v[62:63], v[30:31]
    dd 0x7e783b1c    ; 02740: v_mov_b64_e32 v[60:61], v[28:29]
    dd 0x7e743b1a    ; 02744: v_mov_b64_e32 v[58:59], v[26:27]
    dd 0x7e703b18    ; 02748: v_mov_b64_e32 v[56:57], v[24:25]
    dd 0x7e6c3b16    ; 0274c: v_mov_b64_e32 v[54:55], v[22:23]
    dd 0x7e683b14    ; 02750: v_mov_b64_e32 v[52:53], v[20:21]
    dd 0x7e643b12    ; 02754: v_mov_b64_e32 v[50:51], v[18:19]
    dd 0x7e603b10    ; 02758: v_mov_b64_e32 v[48:49], v[16:17]
    dd 0x7e5c3b0e    ; 0275c: v_mov_b64_e32 v[46:47], v[14:15]
    dd 0x7e583b0c    ; 02760: v_mov_b64_e32 v[44:45], v[12:13]
    dd 0x7e543b0a    ; 02764: v_mov_b64_e32 v[42:43], v[10:11]
    dd 0x7e503b08    ; 02768: v_mov_b64_e32 v[40:41], v[8:9]
    dd 0x7e4c3b06    ; 0276c: v_mov_b64_e32 v[38:39], v[6:7]
    dd 0x7e483b04    ; 02770: v_mov_b64_e32 v[36:37], v[4:5]
    dd 0x7e443b02    ; 02774: v_mov_b64_e32 v[34:35], v[2:3]
    dd 0xbf860044    ; 02778: s_set_vgpr_msb 0x44
    dd 0xd7610000, 0x02012423    ; 0277c: v_writelane_b32 v0 /*v256*/, s35, 18
    dd 0xca2200ff, 0x868c0c85, 0xff7fffff    ; 02784: v_dual_mov_b32 v134 /*v390*/, 0xff7fffff :: v_dual_lshlrev_b32 v141 /*v397*/, 5, v6 /*v262*/
    dd 0x7f200360    ; 02790: v_mov_b32_e32 v144 /*v400*/, v96
    dd 0xbf864441    ; 02794: s_set_vgpr_msb 0x4441
    dd 0x7f0a0387    ; 02798: v_mov_b32_e32 v133 /*v389*/, v135 /*v391*/
    dd 0xbeac00ff, 0xc0000001    ; 0279c: s_mov_b32 s44, 0xc0000001
    dd 0xbee40088    ; 027a4: s_mov_b32 s100, 8
    dd 0xbea70067    ; 027a8: s_mov_b32 s39, s103
    dd 0x8121ff62, 0x00000300    ; 027ac: s_add_co_i32 s33, s98, 0x300
    dd 0x81a25c80    ; 027b4: s_sub_co_i32 s34, 0, s92
    dd 0xbea30083    ; 027b8: s_mov_b32 s35, 3
    dd 0xbedb00c2    ; 027bc: s_mov_b32 s91, -2
    dd 0xb0100100    ; 027c0: s_movk_i32 s16, 0x100
    dd 0xbee000ff, 0x07500000    ; 027c4: s_mov_b32 s96, 0x7500000
    dd 0xbe9100a0    ; 027cc: s_mov_b32 s17, 32
    dd 0xbedc002c    ; 027d0: s_mov_b32 s92, s44
    dd 0xbf864100    ; 027d4: s_set_vgpr_msb 0x4100
    dd 0xbfa002dd    ; 027d8: s_branch 733
    dd 0xcf555159, 0x00420159, 0xa70043a6    ; 027dc: v_dual_lshrrev_b32 v166, v89, v66 :: v_dual_lshrrev_b32 v167, v89, v67
    dd 0xcf555159, 0x00440159, 0xab0045a8    ; 027e8: v_dual_lshrrev_b32 v168, v89, v68 :: v_dual_lshrrev_b32 v171, v89, v69
    dd 0xcf555159, 0x00480159, 0xe70049e6    ; 027f4: v_dual_lshrrev_b32 v230, v89, v72 :: v_dual_lshrrev_b32 v231, v89, v73
    dd 0xbf860040    ; 02800: s_set_vgpr_msb 64
    dd 0xd6a0005c, 0x0201ffe0, 0x7f7f7f7f    ; 02804: v_cvt_scale_pk8_bf16_fp4 v[92:95] /*v[348:351]*/, v224, 0x7f7f7f7f
    dd 0xd6a00092, 0x0201ffe1, 0x7f7f7f7f    ; 02810: v_cvt_scale_pk8_bf16_fp4 v[146:149] /*v[402:405]*/, v225, 0x7f7f7f7f
    dd 0xbf864000    ; 0281c: s_set_vgpr_msb 0x4000
    dd 0x7fc0d9a6    ; 02820: v_cvt_f32_fp8_e32 v224, v166
    dd 0x7fc2d9a7    ; 02824: v_cvt_f32_fp8_e32 v225, v167
    dd 0xd5ec10a7, 0x020101a7    ; 02828: v_cvt_f32_fp8_e64 v167, v167 byte_sel:1
    dd 0xd6a0004e, 0x0201ffc2, 0x7f7f7f7f    ; 02830: v_cvt_scale_pk8_bf16_fp4 v[78:81], v194, 0x7f7f7f7f
    dd 0xd6a000a2, 0x0201ffc3, 0x7f7f7f7f    ; 0283c: v_cvt_scale_pk8_bf16_fp4 v[162:165], v195, 0x7f7f7f7f
    dd 0xcf555159, 0x00460159, 0xc30047c2    ; 02848: v_dual_lshrrev_b32 v194, v89, v70 :: v_dual_lshrrev_b32 v195, v89, v71
    dd 0x7fd0d9a8    ; 02854: v_cvt_f32_fp8_e32 v232, v168
    dd 0xd5ec10a8, 0x020101a8    ; 02858: v_cvt_f32_fp8_e64 v168, v168 byte_sel:1
    dd 0x7fd2d9ab    ; 02860: v_cvt_f32_fp8_e32 v233, v171
    dd 0x7fe8d9e6    ; 02864: v_cvt_f32_fp8_e32 v244, v230
    dd 0xd5ec10e6, 0x020101e6    ; 02868: v_cvt_f32_fp8_e64 v230, v230 byte_sel:1
    dd 0xd76d00e0, 0x020001e0    ; 02870: v_cvt_pk_bf16_f32 v224, v224, s0
    dd 0xd76d00a7, 0x020001a7    ; 02878: v_cvt_pk_bf16_f32 v167, v167, s0
    dd 0xd6a000ac, 0x0201ffc4, 0x7f7f7f7f    ; 02880: v_cvt_scale_pk8_bf16_fp4 v[172:175], v196, 0x7f7f7f7f
    dd 0xd6a000b0, 0x0201ffc5, 0x7f7f7f7f    ; 0288c: v_cvt_scale_pk8_bf16_fp4 v[176:179], v197, 0x7f7f7f7f
    dd 0xd6a000b4, 0x0201ffc6, 0x7f7f7f7f    ; 02898: v_cvt_scale_pk8_bf16_fp4 v[180:183], v198, 0x7f7f7f7f
    dd 0xd6a000b8, 0x0201ffc7, 0x7f7f7f7f    ; 028a4: v_cvt_scale_pk8_bf16_fp4 v[184:187], v199, 0x7f7f7f7f
    dd 0xd6a000bc, 0x0201ffc8, 0x7f7f7f7f    ; 028b0: v_cvt_scale_pk8_bf16_fp4 v[188:191], v200, 0x7f7f7f7f
    dd 0xd6a000c4, 0x0201ffc9, 0x7f7f7f7f    ; 028bc: v_cvt_scale_pk8_bf16_fp4 v[196:199], v201, 0x7f7f7f7f
    dd 0xd5ec10ab, 0x020101ab    ; 028c8: v_cvt_f32_fp8_e64 v171, v171 byte_sel:1
    dd 0x7fe4d9c2    ; 028d0: v_cvt_f32_fp8_e32 v242, v194
    dd 0xd5ec10c2, 0x020101c2    ; 028d4: v_cvt_f32_fp8_e64 v194, v194 byte_sel:1
    dd 0x7fe6d9c3    ; 028dc: v_cvt_f32_fp8_e32 v243, v195
    dd 0x7fead9e7    ; 028e0: v_cvt_f32_fp8_e32 v245, v231
    dd 0xd5ec10e7, 0x020101e7    ; 028e4: v_cvt_f32_fp8_e64 v231, v231 byte_sel:1
    dd 0xd76d00e1, 0x020001e1    ; 028ec: v_cvt_pk_bf16_f32 v225, v225, s0
    dd 0xbf860040    ; 028f4: s_set_vgpr_msb 64
    dd 0xd76d000a, 0x020001e8    ; 028f8: v_cvt_pk_bf16_f32 v10 /*v266*/, v232, s0
    dd 0xbf864000    ; 02900: s_set_vgpr_msb 0x4000
    dd 0xd76d00a8, 0x020001a8    ; 02904: v_cvt_pk_bf16_f32 v168, v168, s0
    dd 0xbf860040    ; 0290c: s_set_vgpr_msb 64
    dd 0xd76d001a, 0x020001e9    ; 02910: v_cvt_pk_bf16_f32 v26 /*v282*/, v233, s0
    dd 0xd76d0061, 0x020001e6    ; 02918: v_cvt_pk_bf16_f32 v97 /*v353*/, v230, s0
    dd 0xbf864000    ; 02920: s_set_vgpr_msb 0x4000
    dd 0xcc2a40e6, 0x0a03c1a2    ; 02924: v_pk_mul_bf16 v230, v162, v224 op_sel_hi:[1,0]
    dd 0xd59c00a2, 0x020101a7    ; 0292c: v_mov_b16_e64 v162.l, v167.l
    dd 0xd6a000e2, 0x0201ffca, 0x7f7f7f7f    ; 02934: v_cvt_scale_pk8_bf16_fp4 v[226:229], v202, 0x7f7f7f7f
    dd 0xd6a000c8, 0x0201ffcb, 0x7f7f7f7f    ; 02940: v_cvt_scale_pk8_bf16_fp4 v[200:203], v203, 0x7f7f7f7f
    dd 0xd6a000ea, 0x0201ffcc, 0x7f7f7f7f    ; 0294c: v_cvt_scale_pk8_bf16_fp4 v[234:237], v204, 0x7f7f7f7f
    dd 0xd6a000ee, 0x0201ffcd, 0x7f7f7f7f    ; 02958: v_cvt_scale_pk8_bf16_fp4 v[238:241], v205, 0x7f7f7f7f
    dd 0xbf860040    ; 02964: s_set_vgpr_msb 64
    dd 0xd6a00002, 0x0201ffce, 0x7f7f7f7f    ; 02968: v_cvt_scale_pk8_bf16_fp4 v[2:5] /*v[258:261]*/, v206, 0x7f7f7f7f
    dd 0xbf864000    ; 02974: s_set_vgpr_msb 0x4000
    dd 0xd6a000cc, 0x0201ffcf, 0x7f7f7f7f    ; 02978: v_cvt_scale_pk8_bf16_fp4 v[204:207], v207, 0x7f7f7f7f
    dd 0xd5ec10c3, 0x020101c3    ; 02984: v_cvt_f32_fp8_e64 v195, v195 byte_sel:1
    dd 0xd76d00ab, 0x020001ab    ; 0298c: v_cvt_pk_bf16_f32 v171, v171, s0
    dd 0xbf860040    ; 02994: s_set_vgpr_msb 64
    dd 0xd76d001b, 0x020001f2    ; 02998: v_cvt_pk_bf16_f32 v27 /*v283*/, v242, s0
    dd 0xd76d003a, 0x020001c2    ; 029a0: v_cvt_pk_bf16_f32 v58 /*v314*/, v194, s0
    dd 0xd76d003b, 0x020001f3    ; 029a8: v_cvt_pk_bf16_f32 v59 /*v315*/, v243, s0
    dd 0xd76d0060, 0x020001f4    ; 029b0: v_cvt_pk_bf16_f32 v96 /*v352*/, v244, s0
    dd 0xd76d0091, 0x020001f5    ; 029b8: v_cvt_pk_bf16_f32 v145 /*v401*/, v245, s0
    dd 0xd76d0096, 0x020001e7    ; 029c0: v_cvt_pk_bf16_f32 v150 /*v406*/, v231, s0
    dd 0xbf864000    ; 029c8: s_set_vgpr_msb 0x4000
    dd 0xcc2a40e8, 0x0a03c1a4    ; 029cc: v_pk_mul_bf16 v232, v164, v224 op_sel_hi:[1,0]
    dd 0xcc2a40e7, 0x0a03c1a3    ; 029d4: v_pk_mul_bf16 v231, v163, v224 op_sel_hi:[1,0]
    dd 0xcc2a40f5, 0x0a03c3b7    ; 029dc: v_pk_mul_bf16 v245, v183, v225 op_sel_hi:[1,0]
    dd 0xcc2a40f4, 0x0a03c3b6    ; 029e4: v_pk_mul_bf16 v244, v182, v225 op_sel_hi:[1,0]
    dd 0xcc2a40f3, 0x0a03c3b5    ; 029ec: v_pk_mul_bf16 v243, v181, v225 op_sel_hi:[1,0]
    dd 0xcc2a40f2, 0x0a03c3b4    ; 029f4: v_pk_mul_bf16 v242, v180, v225 op_sel_hi:[1,0]
    dd 0xcc2a40f9, 0x0a03c3bb    ; 029fc: v_pk_mul_bf16 v249, v187, v225 op_sel_hi:[1,0]
    dd 0xcc2a40f8, 0x0a03c3ba    ; 02a04: v_pk_mul_bf16 v248, v186, v225 op_sel_hi:[1,0]
    dd 0xcc2a40f7, 0x0a03c3b9    ; 02a0c: v_pk_mul_bf16 v247, v185, v225 op_sel_hi:[1,0]
    dd 0xcc2a40f6, 0x0a03c3b8    ; 02a14: v_pk_mul_bf16 v246, v184, v225 op_sel_hi:[1,0]
    dd 0xbf860001    ; 02a1c: s_set_vgpr_msb 1
    dd 0xd59c00a3, 0x0201010a    ; 02a20: v_mov_b16_e64 v163.l, v10.l /*v266.l*/
    dd 0xbf860100    ; 02a28: s_set_vgpr_msb 0x100
    dd 0xd59c00a4, 0x020101a8    ; 02a2c: v_mov_b16_e64 v164.l, v168.l
    dd 0xcc2a40b7, 0x0a0345bf    ; 02a34: v_pk_mul_bf16 v183, v191, v162 op_sel_hi:[1,0]
    dd 0xcc2a40b6, 0x0a0345be    ; 02a3c: v_pk_mul_bf16 v182, v190, v162 op_sel_hi:[1,0]
    dd 0xcc2a40b5, 0x0a0345bd    ; 02a44: v_pk_mul_bf16 v181, v189, v162 op_sel_hi:[1,0]
    dd 0xcc2a40b4, 0x0a0345bc    ; 02a4c: v_pk_mul_bf16 v180, v188, v162 op_sel_hi:[1,0]
    dd 0xcc2a40bb, 0x0a0345c7    ; 02a54: v_pk_mul_bf16 v187, v199, v162 op_sel_hi:[1,0]
    dd 0xcc2a40ba, 0x0a0345c6    ; 02a5c: v_pk_mul_bf16 v186, v198, v162 op_sel_hi:[1,0]
    dd 0xcc2a40b9, 0x0a0345c5    ; 02a64: v_pk_mul_bf16 v185, v197, v162 op_sel_hi:[1,0]
    dd 0xcc2a40b8, 0x0a0345c4    ; 02a6c: v_pk_mul_bf16 v184, v196, v162 op_sel_hi:[1,0]
    dd 0xbf860001    ; 02a74: s_set_vgpr_msb 1
    dd 0xd59c00a2, 0x0201011a    ; 02a78: v_mov_b16_e64 v162.l, v26.l /*v282.l*/
    dd 0xbf860140    ; 02a80: s_set_vgpr_msb 0x140
    dd 0xd6a00006, 0x0201ffd0, 0x7f7f7f7f    ; 02a84: v_cvt_scale_pk8_bf16_fp4 v[6:9] /*v[262:265]*/, v208, 0x7f7f7f7f
    dd 0xd6a0000e, 0x0201ffd1, 0x7f7f7f7f    ; 02a90: v_cvt_scale_pk8_bf16_fp4 v[14:17] /*v[270:273]*/, v209, 0x7f7f7f7f
    dd 0xd6a00012, 0x0201ffd2, 0x7f7f7f7f    ; 02a9c: v_cvt_scale_pk8_bf16_fp4 v[18:21] /*v[274:277]*/, v210, 0x7f7f7f7f
    dd 0xbf864000    ; 02aa8: s_set_vgpr_msb 0x4000
    dd 0xd6a000d0, 0x0201ffd3, 0x7f7f7f7f    ; 02aac: v_cvt_scale_pk8_bf16_fp4 v[208:211], v211, 0x7f7f7f7f
    dd 0xbf860040    ; 02ab8: s_set_vgpr_msb 64
    dd 0xd6a0001e, 0x0201ffd4, 0x7f7f7f7f    ; 02abc: v_cvt_scale_pk8_bf16_fp4 v[30:33] /*v[286:289]*/, v212, 0x7f7f7f7f
    dd 0xd6a00022, 0x0201ffd5, 0x7f7f7f7f    ; 02ac8: v_cvt_scale_pk8_bf16_fp4 v[34:37] /*v[290:293]*/, v213, 0x7f7f7f7f
    dd 0xbf864000    ; 02ad4: s_set_vgpr_msb 0x4000
    dd 0xd76d00c3, 0x020001c3    ; 02ad8: v_cvt_pk_bf16_f32 v195, v195, s0
    dd 0xbf860040    ; 02ae0: s_set_vgpr_msb 64
    dd 0xcc2a400d, 0x0a0347e5    ; 02ae4: v_pk_mul_bf16 v13 /*v269*/, v229, v163 op_sel_hi:[1,0]
    dd 0xcc2a400c, 0x0a0347e4    ; 02aec: v_pk_mul_bf16 v12 /*v268*/, v228, v163 op_sel_hi:[1,0]
    dd 0xcc2a400b, 0x0a0347e3    ; 02af4: v_pk_mul_bf16 v11 /*v267*/, v227, v163 op_sel_hi:[1,0]
    dd 0xcc2a400a, 0x0a0347e2    ; 02afc: v_pk_mul_bf16 v10 /*v266*/, v226, v163 op_sel_hi:[1,0]
    dd 0xcc2a4019, 0x0a0347cb    ; 02b04: v_pk_mul_bf16 v25 /*v281*/, v203, v163 op_sel_hi:[1,0]
    dd 0xcc2a4018, 0x0a0347ca    ; 02b0c: v_pk_mul_bf16 v24 /*v280*/, v202, v163 op_sel_hi:[1,0]
    dd 0xcc2a4017, 0x0a0347c9    ; 02b14: v_pk_mul_bf16 v23 /*v279*/, v201, v163 op_sel_hi:[1,0]
    dd 0xcc2a4016, 0x0a0347c8    ; 02b1c: v_pk_mul_bf16 v22 /*v278*/, v200, v163 op_sel_hi:[1,0]
    dd 0xbf864000    ; 02b24: s_set_vgpr_msb 0x4000
    dd 0xcc2a40bf, 0x0a0349ed    ; 02b28: v_pk_mul_bf16 v191, v237, v164 op_sel_hi:[1,0]
    dd 0xcc2a40be, 0x0a0349ec    ; 02b30: v_pk_mul_bf16 v190, v236, v164 op_sel_hi:[1,0]
    dd 0xcc2a40bd, 0x0a0349eb    ; 02b38: v_pk_mul_bf16 v189, v235, v164 op_sel_hi:[1,0]
    dd 0xcc2a40bc, 0x0a0349ea    ; 02b40: v_pk_mul_bf16 v188, v234, v164 op_sel_hi:[1,0]
    dd 0xcc2a40e5, 0x0a0349f1    ; 02b48: v_pk_mul_bf16 v229, v241, v164 op_sel_hi:[1,0]
    dd 0xcc2a40e4, 0x0a0349f0    ; 02b50: v_pk_mul_bf16 v228, v240, v164 op_sel_hi:[1,0]
    dd 0xcc2a40e3, 0x0a0349ef    ; 02b58: v_pk_mul_bf16 v227, v239, v164 op_sel_hi:[1,0]
    dd 0xcc2a40e2, 0x0a0349ee    ; 02b60: v_pk_mul_bf16 v226, v238, v164 op_sel_hi:[1,0]
    dd 0xd59c00a3, 0x020101ab    ; 02b68: v_mov_b16_e64 v163.l, v171.l
    dd 0xbf860001    ; 02b70: s_set_vgpr_msb 1
    dd 0xd59c00a4, 0x0201011b    ; 02b74: v_mov_b16_e64 v164.l, v27.l /*v283.l*/
    dd 0xbf860141    ; 02b7c: s_set_vgpr_msb 0x141
    dd 0xcc2a401d, 0x0a034505    ; 02b80: v_pk_mul_bf16 v29 /*v285*/, v5 /*v261*/, v162 op_sel_hi:[1,0]
    dd 0xcc2a401c, 0x0a034504    ; 02b88: v_pk_mul_bf16 v28 /*v284*/, v4 /*v260*/, v162 op_sel_hi:[1,0]
    dd 0xcc2a401b, 0x0a034503    ; 02b90: v_pk_mul_bf16 v27 /*v283*/, v3 /*v259*/, v162 op_sel_hi:[1,0]
    dd 0xcc2a401a, 0x0a034502    ; 02b98: v_pk_mul_bf16 v26 /*v282*/, v2 /*v258*/, v162 op_sel_hi:[1,0]
    dd 0xbf864140    ; 02ba0: s_set_vgpr_msb 0x4140
    dd 0xcc2a4029, 0x0a0345cf    ; 02ba4: v_pk_mul_bf16 v41 /*v297*/, v207, v162 op_sel_hi:[1,0]
    dd 0xcc2a4028, 0x0a0345ce    ; 02bac: v_pk_mul_bf16 v40 /*v296*/, v206, v162 op_sel_hi:[1,0]
    dd 0xcc2a4027, 0x0a0345cd    ; 02bb4: v_pk_mul_bf16 v39 /*v295*/, v205, v162 op_sel_hi:[1,0]
    dd 0xbf88ff83    ; 02bbc: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcc2a4026, 0x0a0345cc    ; 02bc0: v_pk_mul_bf16 v38 /*v294*/, v204, v162 op_sel_hi:[1,0]
    dd 0xbf864001    ; 02bc8: s_set_vgpr_msb 0x4001
    dd 0xd59c00a2, 0x0201013a    ; 02bcc: v_mov_b16_e64 v162.l, v58.l /*v314.l*/
    dd 0xbf860140    ; 02bd4: s_set_vgpr_msb 0x140
    dd 0xd6a0002a, 0x0201ffd6, 0x7f7f7f7f    ; 02bd8: v_cvt_scale_pk8_bf16_fp4 v[42:45] /*v[298:301]*/, v214, 0x7f7f7f7f
    dd 0xbf864000    ; 02be4: s_set_vgpr_msb 0x4000
    dd 0xd6a000d4, 0x0201ffd7, 0x7f7f7f7f    ; 02be8: v_cvt_scale_pk8_bf16_fp4 v[212:215], v215, 0x7f7f7f7f
    dd 0xbf860040    ; 02bf4: s_set_vgpr_msb 64
    dd 0xd6a0002e, 0x0201ffd8, 0x7f7f7f7f    ; 02bf8: v_cvt_scale_pk8_bf16_fp4 v[46:49] /*v[302:305]*/, v216, 0x7f7f7f7f
    dd 0xd6a00042, 0x0201ffd9, 0x7f7f7f7f    ; 02c04: v_cvt_scale_pk8_bf16_fp4 v[66:69] /*v[322:325]*/, v217, 0x7f7f7f7f
    dd 0xd6a00046, 0x0201ffda, 0x7f7f7f7f    ; 02c10: v_cvt_scale_pk8_bf16_fp4 v[70:73] /*v[326:329]*/, v218, 0x7f7f7f7f
    dd 0xbf864000    ; 02c1c: s_set_vgpr_msb 0x4000
    dd 0xd6a000d8, 0x0201ffdb, 0x7f7f7f7f    ; 02c20: v_cvt_scale_pk8_bf16_fp4 v[216:219], v219, 0x7f7f7f7f
    dd 0xd5ec10a6, 0x020101a6    ; 02c2c: v_cvt_f32_fp8_e64 v166, v166 byte_sel:1
    dd 0xbf860001    ; 02c34: s_set_vgpr_msb 1
    dd 0xcc2a40ed, 0x0a034709    ; 02c38: v_pk_mul_bf16 v237, v9 /*v265*/, v163 op_sel_hi:[1,0]
    dd 0xcc2a40ec, 0x0a034708    ; 02c40: v_pk_mul_bf16 v236, v8 /*v264*/, v163 op_sel_hi:[1,0]
    dd 0xcc2a40eb, 0x0a034707    ; 02c48: v_pk_mul_bf16 v235, v7 /*v263*/, v163 op_sel_hi:[1,0]
    dd 0xcc2a40ea, 0x0a034706    ; 02c50: v_pk_mul_bf16 v234, v6 /*v262*/, v163 op_sel_hi:[1,0]
    dd 0xcc2a40f1, 0x0a034711    ; 02c58: v_pk_mul_bf16 v241, v17 /*v273*/, v163 op_sel_hi:[1,0]
    dd 0xcc2a40f0, 0x0a034710    ; 02c60: v_pk_mul_bf16 v240, v16 /*v272*/, v163 op_sel_hi:[1,0]
    dd 0xcc2a40ef, 0x0a03470f    ; 02c68: v_pk_mul_bf16 v239, v15 /*v271*/, v163 op_sel_hi:[1,0]
    dd 0xcc2a40ee, 0x0a03470e    ; 02c70: v_pk_mul_bf16 v238, v14 /*v270*/, v163 op_sel_hi:[1,0]
    dd 0xbf860141    ; 02c78: s_set_vgpr_msb 0x141
    dd 0xcc2a4035, 0x0a034915    ; 02c7c: v_pk_mul_bf16 v53 /*v309*/, v21 /*v277*/, v164 op_sel_hi:[1,0]
    dd 0xcc2a4034, 0x0a034914    ; 02c84: v_pk_mul_bf16 v52 /*v308*/, v20 /*v276*/, v164 op_sel_hi:[1,0]
    dd 0xcc2a4033, 0x0a034913    ; 02c8c: v_pk_mul_bf16 v51 /*v307*/, v19 /*v275*/, v164 op_sel_hi:[1,0]
    dd 0xcc2a4032, 0x0a034912    ; 02c94: v_pk_mul_bf16 v50 /*v306*/, v18 /*v274*/, v164 op_sel_hi:[1,0]
    dd 0xbf864140    ; 02c9c: s_set_vgpr_msb 0x4140
    dd 0xcc2a4039, 0x0a0349d3    ; 02ca0: v_pk_mul_bf16 v57 /*v313*/, v211, v164 op_sel_hi:[1,0]
    dd 0xcc2a4038, 0x0a0349d2    ; 02ca8: v_pk_mul_bf16 v56 /*v312*/, v210, v164 op_sel_hi:[1,0]
    dd 0xcc2a4037, 0x0a0349d1    ; 02cb0: v_pk_mul_bf16 v55 /*v311*/, v209, v164 op_sel_hi:[1,0]
    dd 0xcc2a4036, 0x0a0349d0    ; 02cb8: v_pk_mul_bf16 v54 /*v310*/, v208, v164 op_sel_hi:[1,0]
    dd 0xbf864001    ; 02cc0: s_set_vgpr_msb 0x4001
    dd 0xd59c00a3, 0x0201013b    ; 02cc4: v_mov_b16_e64 v163.l, v59.l /*v315.l*/
    dd 0xbf860100    ; 02ccc: s_set_vgpr_msb 0x100
    dd 0xd59c00a4, 0x020101c3    ; 02cd0: v_mov_b16_e64 v164.l, v195.l
    dd 0xbf860041    ; 02cd8: s_set_vgpr_msb 0x41
    dd 0xcc2a4005, 0x0a034521    ; 02cdc: v_pk_mul_bf16 v5 /*v261*/, v33 /*v289*/, v162 op_sel_hi:[1,0]
    dd 0xcc2a4004, 0x0a034520    ; 02ce4: v_pk_mul_bf16 v4 /*v260*/, v32 /*v288*/, v162 op_sel_hi:[1,0]
    dd 0xcc2a4003, 0x0a03451f    ; 02cec: v_pk_mul_bf16 v3 /*v259*/, v31 /*v287*/, v162 op_sel_hi:[1,0]
    dd 0xcc2a4002, 0x0a03451e    ; 02cf4: v_pk_mul_bf16 v2 /*v258*/, v30 /*v286*/, v162 op_sel_hi:[1,0]
    dd 0xcc2a4009, 0x0a034525    ; 02cfc: v_pk_mul_bf16 v9 /*v265*/, v37 /*v293*/, v162 op_sel_hi:[1,0]
    dd 0xcc2a4008, 0x0a034524    ; 02d04: v_pk_mul_bf16 v8 /*v264*/, v36 /*v292*/, v162 op_sel_hi:[1,0]
    dd 0xcc2a4007, 0x0a034523    ; 02d0c: v_pk_mul_bf16 v7 /*v263*/, v35 /*v291*/, v162 op_sel_hi:[1,0]
    dd 0xcc2a4006, 0x0a034522    ; 02d14: v_pk_mul_bf16 v6 /*v262*/, v34 /*v290*/, v162 op_sel_hi:[1,0]
    dd 0xbf864101    ; 02d1c: s_set_vgpr_msb 0x4101
    dd 0xd59c00a2, 0x02010160    ; 02d20: v_mov_b16_e64 v162.l, v96.l /*v352.l*/
    dd 0xbf860140    ; 02d28: s_set_vgpr_msb 0x140
    dd 0xd6a0004a, 0x0201ffdc, 0x7f7f7f7f    ; 02d2c: v_cvt_scale_pk8_bf16_fp4 v[74:77] /*v[330:333]*/, v220, 0x7f7f7f7f
    dd 0xd6a0004e, 0x0201ffdd, 0x7f7f7f7f    ; 02d38: v_cvt_scale_pk8_bf16_fp4 v[78:81] /*v[334:337]*/, v221, 0x7f7f7f7f
    dd 0xd6a00058, 0x0201ffde, 0x7f7f7f7f    ; 02d44: v_cvt_scale_pk8_bf16_fp4 v[88:91] /*v[344:347]*/, v222, 0x7f7f7f7f
    dd 0xbf864000    ; 02d50: s_set_vgpr_msb 0x4000
    dd 0xd6a000dc, 0x0201ffdf, 0x7f7f7f7f    ; 02d54: v_cvt_scale_pk8_bf16_fp4 v[220:223], v223, 0x7f7f7f7f
    dd 0xd76d00a6, 0x020001a6    ; 02d60: v_cvt_pk_bf16_f32 v166, v166, s0
    dd 0xbf860041    ; 02d68: s_set_vgpr_msb 0x41
    dd 0xcc2a403d, 0x0a03472d    ; 02d6c: v_pk_mul_bf16 v61 /*v317*/, v45 /*v301*/, v163 op_sel_hi:[1,0]
    dd 0xcc2a403c, 0x0a03472c    ; 02d74: v_pk_mul_bf16 v60 /*v316*/, v44 /*v300*/, v163 op_sel_hi:[1,0]
    dd 0xcc2a403b, 0x0a03472b    ; 02d7c: v_pk_mul_bf16 v59 /*v315*/, v43 /*v299*/, v163 op_sel_hi:[1,0]
    dd 0xcc2a403a, 0x0a03472a    ; 02d84: v_pk_mul_bf16 v58 /*v314*/, v42 /*v298*/, v163 op_sel_hi:[1,0]
    dd 0xbf864140    ; 02d8c: s_set_vgpr_msb 0x4140
    dd 0xcc2a4041, 0x0a0347d7    ; 02d90: v_pk_mul_bf16 v65 /*v321*/, v215, v163 op_sel_hi:[1,0]
    dd 0xcc2a4040, 0x0a0347d6    ; 02d98: v_pk_mul_bf16 v64 /*v320*/, v214, v163 op_sel_hi:[1,0]
    dd 0xcc2a403f, 0x0a0347d5    ; 02da0: v_pk_mul_bf16 v63 /*v319*/, v213, v163 op_sel_hi:[1,0]
    dd 0xcc2a403e, 0x0a0347d4    ; 02da8: v_pk_mul_bf16 v62 /*v318*/, v212, v163 op_sel_hi:[1,0]
    dd 0xbf864041    ; 02db0: s_set_vgpr_msb 0x4041
    dd 0xcc2a4011, 0x0a034931    ; 02db4: v_pk_mul_bf16 v17 /*v273*/, v49 /*v305*/, v164 op_sel_hi:[1,0]
    dd 0xcc2a4010, 0x0a034930    ; 02dbc: v_pk_mul_bf16 v16 /*v272*/, v48 /*v304*/, v164 op_sel_hi:[1,0]
    dd 0xcc2a400f, 0x0a03492f    ; 02dc4: v_pk_mul_bf16 v15 /*v271*/, v47 /*v303*/, v164 op_sel_hi:[1,0]
    dd 0xcc2a400e, 0x0a03492e    ; 02dcc: v_pk_mul_bf16 v14 /*v270*/, v46 /*v302*/, v164 op_sel_hi:[1,0]
    dd 0xcc2a4015, 0x0a034945    ; 02dd4: v_pk_mul_bf16 v21 /*v277*/, v69 /*v325*/, v164 op_sel_hi:[1,0]
    dd 0xcc2a4014, 0x0a034944    ; 02ddc: v_pk_mul_bf16 v20 /*v276*/, v68 /*v324*/, v164 op_sel_hi:[1,0]
    dd 0xcc2a4013, 0x0a034943    ; 02de4: v_pk_mul_bf16 v19 /*v275*/, v67 /*v323*/, v164 op_sel_hi:[1,0]
    dd 0xcc2a4012, 0x0a034942    ; 02dec: v_pk_mul_bf16 v18 /*v274*/, v66 /*v322*/, v164 op_sel_hi:[1,0]
    dd 0xbf864101    ; 02df4: s_set_vgpr_msb 0x4101
    dd 0xd59c00a3, 0x02010161    ; 02df8: v_mov_b16_e64 v163.l, v97.l /*v353.l*/
    dd 0xd59c00a4, 0x02010191    ; 02e00: v_mov_b16_e64 v164.l, v145.l /*v401.l*/
    dd 0xbf860141    ; 02e08: s_set_vgpr_msb 0x141
    dd 0xcc2a4045, 0x0a034549    ; 02e0c: v_pk_mul_bf16 v69 /*v325*/, v73 /*v329*/, v162 op_sel_hi:[1,0]
    dd 0xcc2a4044, 0x0a034548    ; 02e14: v_pk_mul_bf16 v68 /*v324*/, v72 /*v328*/, v162 op_sel_hi:[1,0]
    dd 0xcc2a4043, 0x0a034547    ; 02e1c: v_pk_mul_bf16 v67 /*v323*/, v71 /*v327*/, v162 op_sel_hi:[1,0]
    dd 0xcc2a4042, 0x0a034546    ; 02e24: v_pk_mul_bf16 v66 /*v322*/, v70 /*v326*/, v162 op_sel_hi:[1,0]
    dd 0xbf864140    ; 02e2c: s_set_vgpr_msb 0x4140
    dd 0xcc2a4049, 0x0a0345db    ; 02e30: v_pk_mul_bf16 v73 /*v329*/, v219, v162 op_sel_hi:[1,0]
    dd 0xcc2a4048, 0x0a0345da    ; 02e38: v_pk_mul_bf16 v72 /*v328*/, v218, v162 op_sel_hi:[1,0]
    dd 0xcc2a4047, 0x0a0345d9    ; 02e40: v_pk_mul_bf16 v71 /*v327*/, v217, v162 op_sel_hi:[1,0]
    dd 0xcc2a4046, 0x0a0345d8    ; 02e48: v_pk_mul_bf16 v70 /*v326*/, v216, v162 op_sel_hi:[1,0]
    dd 0xbf864001    ; 02e50: s_set_vgpr_msb 0x4001
    dd 0xd59c00a2, 0x02010196    ; 02e54: v_mov_b16_e64 v162.l, v150.l /*v406.l*/
    dd 0x7f840384    ; 02e5c: v_mov_b32_e32 v194, v132 /*v388*/
    dd 0xbf860100    ; 02e60: s_set_vgpr_msb 0x100
    dd 0xcc2a4051, 0x0a03c151    ; 02e64: v_pk_mul_bf16 v81, v81, v224 op_sel_hi:[1,0]
    dd 0xcc2a4050, 0x0a03c150    ; 02e6c: v_pk_mul_bf16 v80, v80, v224 op_sel_hi:[1,0]
    dd 0xcc2a404f, 0x0a03c14f    ; 02e74: v_pk_mul_bf16 v79, v79, v224 op_sel_hi:[1,0]
    dd 0xcc2a404e, 0x0a03c14e    ; 02e7c: v_pk_mul_bf16 v78, v78, v224 op_sel_hi:[1,0]
    dd 0xcc2a40e9, 0x0a03c1a5    ; 02e84: v_pk_mul_bf16 v233, v165, v224 op_sel_hi:[1,0]
    dd 0xcc2a40af, 0x0a034daf    ; 02e8c: v_pk_mul_bf16 v175, v175, v166 op_sel_hi:[1,0]
    dd 0xcc2a40ae, 0x0a034dae    ; 02e94: v_pk_mul_bf16 v174, v174, v166 op_sel_hi:[1,0]
    dd 0xcc2a40ad, 0x0a034dad    ; 02e9c: v_pk_mul_bf16 v173, v173, v166 op_sel_hi:[1,0]
    dd 0xcc2a40ac, 0x0a034dac    ; 02ea4: v_pk_mul_bf16 v172, v172, v166 op_sel_hi:[1,0]
    dd 0xcc2a40b3, 0x0a034db3    ; 02eac: v_pk_mul_bf16 v179, v179, v166 op_sel_hi:[1,0]
    dd 0xcc2a40b2, 0x0a034db2    ; 02eb4: v_pk_mul_bf16 v178, v178, v166 op_sel_hi:[1,0]
    dd 0xcc2a40b1, 0x0a034db1    ; 02ebc: v_pk_mul_bf16 v177, v177, v166 op_sel_hi:[1,0]
    dd 0xcc2a40b0, 0x0a034db0    ; 02ec4: v_pk_mul_bf16 v176, v176, v166 op_sel_hi:[1,0]
    dd 0xbf860041    ; 02ecc: s_set_vgpr_msb 0x41
    dd 0xcc2a4021, 0x0a03474d    ; 02ed0: v_pk_mul_bf16 v33 /*v289*/, v77 /*v333*/, v163 op_sel_hi:[1,0]
    dd 0xcc2a4020, 0x0a03474c    ; 02ed8: v_pk_mul_bf16 v32 /*v288*/, v76 /*v332*/, v163 op_sel_hi:[1,0]
    dd 0xcc2a401f, 0x0a03474b    ; 02ee0: v_pk_mul_bf16 v31 /*v287*/, v75 /*v331*/, v163 op_sel_hi:[1,0]
    dd 0xcc2a401e, 0x0a03474a    ; 02ee8: v_pk_mul_bf16 v30 /*v286*/, v74 /*v330*/, v163 op_sel_hi:[1,0]
    dd 0xcc2a4025, 0x0a034751    ; 02ef0: v_pk_mul_bf16 v37 /*v293*/, v81 /*v337*/, v163 op_sel_hi:[1,0]
    dd 0xcc2a4024, 0x0a034750    ; 02ef8: v_pk_mul_bf16 v36 /*v292*/, v80 /*v336*/, v163 op_sel_hi:[1,0]
    dd 0xcc2a4023, 0x0a03474f    ; 02f00: v_pk_mul_bf16 v35 /*v291*/, v79 /*v335*/, v163 op_sel_hi:[1,0]
    dd 0xcc2a4022, 0x0a03474e    ; 02f08: v_pk_mul_bf16 v34 /*v290*/, v78 /*v334*/, v163 op_sel_hi:[1,0]
    dd 0xcc2a404d, 0x0a03495b    ; 02f10: v_pk_mul_bf16 v77 /*v333*/, v91 /*v347*/, v164 op_sel_hi:[1,0]
    dd 0xcc2a404c, 0x0a03495a    ; 02f18: v_pk_mul_bf16 v76 /*v332*/, v90 /*v346*/, v164 op_sel_hi:[1,0]
    dd 0xcc2a404b, 0x0a034959    ; 02f20: v_pk_mul_bf16 v75 /*v331*/, v89 /*v345*/, v164 op_sel_hi:[1,0]
    dd 0xcc2a404a, 0x0a034958    ; 02f28: v_pk_mul_bf16 v74 /*v330*/, v88 /*v344*/, v164 op_sel_hi:[1,0]
    dd 0xbf864140    ; 02f30: s_set_vgpr_msb 0x4140
    dd 0xcc2a4051, 0x0a0349df    ; 02f34: v_pk_mul_bf16 v81 /*v337*/, v223, v164 op_sel_hi:[1,0]
    dd 0xcc2a4050, 0x0a0349de    ; 02f3c: v_pk_mul_bf16 v80 /*v336*/, v222, v164 op_sel_hi:[1,0]
    dd 0xcc2a404f, 0x0a0349dd    ; 02f44: v_pk_mul_bf16 v79 /*v335*/, v221, v164 op_sel_hi:[1,0]
    dd 0xcc2a404e, 0x0a0349dc    ; 02f4c: v_pk_mul_bf16 v78 /*v334*/, v220, v164 op_sel_hi:[1,0]
    dd 0xbf864041    ; 02f54: s_set_vgpr_msb 0x4041
    dd 0xcc2a402d, 0x0a03455f    ; 02f58: v_pk_mul_bf16 v45 /*v301*/, v95 /*v351*/, v162 op_sel_hi:[1,0]
    dd 0xcc2a402c, 0x0a03455e    ; 02f60: v_pk_mul_bf16 v44 /*v300*/, v94 /*v350*/, v162 op_sel_hi:[1,0]
    dd 0xcc2a402b, 0x0a03455d    ; 02f68: v_pk_mul_bf16 v43 /*v299*/, v93 /*v349*/, v162 op_sel_hi:[1,0]
    dd 0xcc2a402a, 0x0a03455c    ; 02f70: v_pk_mul_bf16 v42 /*v298*/, v92 /*v348*/, v162 op_sel_hi:[1,0]
    dd 0xcc2a4031, 0x0a034595    ; 02f78: v_pk_mul_bf16 v49 /*v305*/, v149 /*v405*/, v162 op_sel_hi:[1,0]
    dd 0xcc2a4030, 0x0a034594    ; 02f80: v_pk_mul_bf16 v48 /*v304*/, v148 /*v404*/, v162 op_sel_hi:[1,0]
    dd 0xcc2a402f, 0x0a034593    ; 02f88: v_pk_mul_bf16 v47 /*v303*/, v147 /*v403*/, v162 op_sel_hi:[1,0]
    dd 0xcc2a402e, 0x0a034592    ; 02f90: v_pk_mul_bf16 v46 /*v302*/, v146 /*v402*/, v162 op_sel_hi:[1,0]
    dd 0xbe8000a0    ; 02f98: s_mov_b32 s0, 32
    dd 0xbe8100b0    ; 02f9c: s_mov_b32 s1, 48
    dd 0xb00200a0    ; 02fa0: s_movk_i32 s2, 0xa0
    dd 0xb00300b0    ; 02fa4: s_movk_i32 s3, 0xb0
    dd 0xb0054420    ; 02fa8: s_movk_i32 s5, 0x4420
    dd 0xb0044430    ; 02fac: s_movk_i32 s4, 0x4430
    dd 0xb00644a0    ; 02fb0: s_movk_i32 s6, 0x44a0
    dd 0xb00844b0    ; 02fb4: s_movk_i32 s8, 0x44b0
    dd 0xbe8700ff, 0x00008820    ; 02fb8: s_mov_b32 s7, 0x8820
    dd 0xbe8900ff, 0x00008830    ; 02fc0: s_mov_b32 s9, 0x8830
    dd 0xbe8b00ff, 0x000088a0    ; 02fc8: s_mov_b32 s11, 0x88a0
    dd 0xbe8a00ff, 0x000088b0    ; 02fd0: s_mov_b32 s10, 0x88b0
    dd 0xbe8c00ff, 0x0000cc20    ; 02fd8: s_mov_b32 s12, 0xcc20
    dd 0xbe8e00ff, 0x0000cc30    ; 02fe0: s_mov_b32 s14, 0xcc30
    dd 0xbe8d00ff, 0x0000cca0    ; 02fe8: s_mov_b32 s13, 0xcca0
    dd 0xbe8f00ff, 0x0000ccb0    ; 02ff0: s_mov_b32 s15, 0xccb0
    dd 0xbf864100    ; 02ff8: s_set_vgpr_msb 0x4100
    dd 0xbf94ffff    ; 02ffc: s_barrier_wait 0xffff
    dd 0xbf880f9f    ; 03000: s_wait_alu depctr_va_vdst(0)
    dd 0xbf860004    ; 03004: s_set_vgpr_msb 4
    dd 0xdb7ccc90, 0x00004ec2    ; 03008: ds_store_b128 v194, v[78:81] /*v[334:337]*/ offset:52368
    dd 0xbf860400    ; 03010: s_set_vgpr_msb 0x400
    dd 0xdb7c0000, 0x00004ec2    ; 03014: ds_store_b128 v194, v[78:81]
    dd 0xdb7c0010, 0x0000e6c2    ; 0301c: ds_store_b128 v194, v[230:233] offset:16
    dd 0xdb7c0080, 0x0000f2c2    ; 03024: ds_store_b128 v194, v[242:245] offset:128
    dd 0xdb7c0090, 0x0000f6c2    ; 0302c: ds_store_b128 v194, v[246:249] offset:144
    dd 0xbf860004    ; 03034: s_set_vgpr_msb 4
    dd 0xdb7c4400, 0x00000ac2    ; 03038: ds_store_b128 v194, v[10:13] /*v[266:269]*/ offset:17408
    dd 0xdb7c4410, 0x000016c2    ; 03040: ds_store_b128 v194, v[22:25] /*v[278:281]*/ offset:17424
    dd 0xdb7c4480, 0x00001ac2    ; 03048: ds_store_b128 v194, v[26:29] /*v[282:285]*/ offset:17536
    dd 0xdb7c4490, 0x000026c2    ; 03050: ds_store_b128 v194, v[38:41] /*v[294:297]*/ offset:17552
    dd 0xdb7c8800, 0x000032c2    ; 03058: ds_store_b128 v194, v[50:53] /*v[306:309]*/ offset:34816
    dd 0xdb7c8810, 0x000036c2    ; 03060: ds_store_b128 v194, v[54:57] /*v[310:313]*/ offset:34832
    dd 0xdb7c8880, 0x00003ac2    ; 03068: ds_store_b128 v194, v[58:61] /*v[314:317]*/ offset:34944
    dd 0xdb7c8890, 0x00003ec2    ; 03070: ds_store_b128 v194, v[62:65] /*v[318:321]*/ offset:34960
    dd 0xdb7ccc00, 0x000042c2    ; 03078: ds_store_b128 v194, v[66:69] /*v[322:325]*/ offset:52224
    dd 0xdb7ccc10, 0x000046c2    ; 03080: ds_store_b128 v194, v[70:73] /*v[326:329]*/ offset:52240
    dd 0xdb7ccc80, 0x00004ac2    ; 03088: ds_store_b128 v194, v[74:77] /*v[330:333]*/ offset:52352
    dd 0xbf88ff9b    ; 03090: s_wait_alu depctr_vm_vsrc(6)
    dd 0x7ea03b4c    ; 03094: v_mov_b64_e32 v[80:81], v[76:77]
    dd 0x7e9c3b4a    ; 03098: v_mov_b64_e32 v[78:79], v[74:75]
    dd 0xbf860400    ; 0309c: s_set_vgpr_msb 0x400
    dd 0x4a958400    ; 030a0: v_add_nc_u32_e32 v74, s0, v194
    dd 0xbf860045    ; 030a4: s_set_vgpr_msb 0x45
    dd 0x07070b83    ; 030a8: v_add_f32_e32 v131 /*v387*/, v131 /*v387*/, v133 /*v389*/
    dd 0xbf864540    ; 030ac: s_set_vgpr_msb 0x4540
    dd 0x070b55a9    ; 030b0: v_add_f32_e32 v133 /*v389*/, v169, v170
    dd 0xbf864000    ; 030b4: s_set_vgpr_msb 0x4000
    dd 0xca20019a, 0xaa4b8401    ; 030b8: v_dual_mov_b32 v170, v154 :: v_dual_add_nc_u32 v75, s1, v194
    dd 0xca20019b, 0xab4d8402    ; 030c0: v_dual_mov_b32 v171, v155 :: v_dual_add_nc_u32 v76, s2, v194
    dd 0xbf884f9f    ; 030c8: s_wait_alu depctr_va_vdst(4)
    dd 0xdb7c0000, 0x0000ac4a    ; 030cc: ds_store_b128 v74, v[172:175]
    dd 0xbf88ff83    ; 030d4: s_wait_alu depctr_vm_vsrc(0)
    dd 0xca20019d, 0xad4b8403    ; 030d8: v_dual_mov_b32 v173, v157 :: v_dual_add_nc_u32 v74, s3, v194
    dd 0x7f58039c    ; 030e0: v_mov_b32_e32 v172, v156
    dd 0xbf882f9f    ; 030e4: s_wait_alu depctr_va_vdst(2)
    dd 0xdb7c0000, 0x0000b44c    ; 030e8: ds_store_b128 v76, v[180:183]
    dd 0xdb7c0000, 0x0000b04b    ; 030f0: ds_store_b128 v75, v[176:179]
    dd 0xbf881f9f    ; 030f8: s_wait_alu depctr_va_vdst(1)
    dd 0xdb7c0000, 0x0000b84a    ; 030fc: ds_store_b128 v74, v[184:187]
    dd 0xbf88ff87    ; 03104: s_wait_alu depctr_vm_vsrc(1)
    dd 0xca20019e, 0xae4b8405    ; 03108: v_dual_mov_b32 v174, v158 :: v_dual_add_nc_u32 v75, s5, v194
    dd 0xbf88ff83    ; 03110: s_wait_alu depctr_vm_vsrc(0)
    dd 0xca20019f, 0xaf4b8404    ; 03114: v_dual_mov_b32 v175, v159 :: v_dual_add_nc_u32 v74, s4, v194
    dd 0x7f6003a0    ; 0311c: v_mov_b32_e32 v176, v160
    dd 0xbf882f9f    ; 03120: s_wait_alu depctr_va_vdst(2)
    dd 0xdb7c0000, 0x0000bc4b    ; 03124: ds_store_b128 v75, v[188:191]
    dd 0xbf88ff83    ; 0312c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a978406    ; 03130: v_add_nc_u32_e32 v75, s6, v194
    dd 0xbf882f9f    ; 03134: s_wait_alu depctr_va_vdst(2)
    dd 0xdb7c0000, 0x0000e24a    ; 03138: ds_store_b128 v74, v[226:229]
    dd 0xbf88ff83    ; 03140: s_wait_alu depctr_vm_vsrc(0)
    dd 0xca2001a1, 0xb14b8408    ; 03144: v_dual_mov_b32 v177, v161 :: v_dual_add_nc_u32 v74, s8, v194
    dd 0x7f640382    ; 0314c: v_mov_b32_e32 v178, v130
    dd 0xbf882f9f    ; 03150: s_wait_alu depctr_va_vdst(2)
    dd 0xdb7c0000, 0x0000ea4b    ; 03154: ds_store_b128 v75, v[234:237]
    dd 0xbf88ff83    ; 0315c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a978407    ; 03160: v_add_nc_u32_e32 v75, s7, v194
    dd 0xbf882f9f    ; 03164: s_wait_alu depctr_va_vdst(2)
    dd 0xdb7c0000, 0x0000ee4a    ; 03168: ds_store_b128 v74, v[238:241]
    dd 0xbf88ff83    ; 03170: s_wait_alu depctr_vm_vsrc(0)
    dd 0xca200183, 0xb34b8409    ; 03174: v_dual_mov_b32 v179, v131 :: v_dual_add_nc_u32 v74, s9, v194
    dd 0x7f680384    ; 0317c: v_mov_b32_e32 v180, v132
    dd 0xbf882f9f    ; 03180: s_wait_alu depctr_va_vdst(2)
    dd 0xbf860004    ; 03184: s_set_vgpr_msb 4
    dd 0xdb7c0000, 0x0000024b    ; 03188: ds_store_b128 v75, v[2:5] /*v[258:261]*/
    dd 0xbf88ff83    ; 03190: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf860400    ; 03194: s_set_vgpr_msb 0x400
    dd 0x4a97840b    ; 03198: v_add_nc_u32_e32 v75, s11, v194
    dd 0xbf882f9f    ; 0319c: s_wait_alu depctr_va_vdst(2)
    dd 0xbf860004    ; 031a0: s_set_vgpr_msb 4
    dd 0xdb7c0000, 0x0000064a    ; 031a4: ds_store_b128 v74, v[6:9] /*v[262:265]*/
    dd 0xbf88ff83    ; 031ac: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf860400    ; 031b0: s_set_vgpr_msb 0x400
    dd 0xca200185, 0xb54b840a    ; 031b4: v_dual_mov_b32 v181, v133 :: v_dual_add_nc_u32 v74, s10, v194
    dd 0x7f6c0386    ; 031bc: v_mov_b32_e32 v182, v134
    dd 0xbf882f9f    ; 031c0: s_wait_alu depctr_va_vdst(2)
    dd 0xbf860004    ; 031c4: s_set_vgpr_msb 4
    dd 0xdb7c0000, 0x00000e4b    ; 031c8: ds_store_b128 v75, v[14:17] /*v[270:273]*/
    dd 0xbf88ff83    ; 031d0: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf860400    ; 031d4: s_set_vgpr_msb 0x400
    dd 0x4a97840c    ; 031d8: v_add_nc_u32_e32 v75, s12, v194
    dd 0xbf882f9f    ; 031dc: s_wait_alu depctr_va_vdst(2)
    dd 0xbf860004    ; 031e0: s_set_vgpr_msb 4
    dd 0xdb7c0000, 0x0000124a    ; 031e4: ds_store_b128 v74, v[18:21] /*v[274:277]*/
    dd 0xbf88ff83    ; 031ec: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf860400    ; 031f0: s_set_vgpr_msb 0x400
    dd 0xca200187, 0xb74b840e    ; 031f4: v_dual_mov_b32 v183, v135 :: v_dual_add_nc_u32 v74, s14, v194
    dd 0x7f700388    ; 031fc: v_mov_b32_e32 v184, v136
    dd 0xbf882f9f    ; 03200: s_wait_alu depctr_va_vdst(2)
    dd 0xbf860004    ; 03204: s_set_vgpr_msb 4
    dd 0xdb7c0000, 0x00001e4b    ; 03208: ds_store_b128 v75, v[30:33] /*v[286:289]*/
    dd 0xbf88ff83    ; 03210: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf860400    ; 03214: s_set_vgpr_msb 0x400
    dd 0x4a97840d    ; 03218: v_add_nc_u32_e32 v75, s13, v194
    dd 0xbf882f9f    ; 0321c: s_wait_alu depctr_va_vdst(2)
    dd 0xbf860004    ; 03220: s_set_vgpr_msb 4
    dd 0xdb7c0000, 0x0000224a    ; 03224: ds_store_b128 v74, v[34:37] /*v[290:293]*/
    dd 0xbf88ff83    ; 0322c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf860400    ; 03230: s_set_vgpr_msb 0x400
    dd 0xca200189, 0xb94b840f    ; 03234: v_dual_mov_b32 v185, v137 :: v_dual_add_nc_u32 v74, s15, v194
    dd 0x8b007e12    ; 0323c: s_and_b32 s0, s18, exec_lo
    dd 0x980080ff, 0x00000900    ; 03240: s_cselect_b32 s0, 0x900, 0
    dd 0x81238123    ; 03248: s_add_co_i32 s35, s35, 1
    dd 0xca100192, 0xa2a20193    ; 0324c: v_dual_mov_b32 v162, v146 :: v_dual_mov_b32 v163, v147
    dd 0xca100194, 0xa4a40195    ; 03254: v_dual_mov_b32 v164, v148 :: v_dual_mov_b32 v165, v149
    dd 0xca100196, 0xa6a60197    ; 0325c: v_dual_mov_b32 v166, v150 :: v_dual_mov_b32 v167, v151
    dd 0xca100198, 0xa8a80199    ; 03264: v_dual_mov_b32 v168, v152 :: v_dual_mov_b32 v169, v153
    dd 0xbf885f9f    ; 0326c: s_wait_alu depctr_va_vdst(5)
    dd 0xbf860004    ; 03270: s_set_vgpr_msb 4
    dd 0xdb7c0000, 0x00002a4b    ; 03274: ds_store_b128 v75, v[42:45] /*v[298:301]*/
    dd 0xbf860405    ; 0327c: s_set_vgpr_msb 0x405
    dd 0xd76d004d, 0x0202af56    ; 03280: v_cvt_pk_bf16_f32 v77, v86 /*v342*/, v87 /*v343*/
    dd 0xbf860504    ; 03288: s_set_vgpr_msb 0x504
    dd 0xca10018a, 0xbaba018b    ; 0328c: v_dual_mov_b32 v186, v138 :: v_dual_mov_b32 v187, v139
    dd 0xbf886f9f    ; 03294: s_wait_alu depctr_va_vdst(6)
    dd 0xdb7c0000, 0x00002e4a    ; 03298: ds_store_b128 v74, v[46:49] /*v[302:305]*/
    dd 0xbf860405    ; 032a0: s_set_vgpr_msb 0x405
    dd 0xd76d004c, 0x0202ab54    ; 032a4: v_cvt_pk_bf16_f32 v76, v84 /*v340*/, v85 /*v341*/
    dd 0xbf88ff87    ; 032ac: s_wait_alu depctr_vm_vsrc(1)
    dd 0xd76d004b, 0x0202a752    ; 032b0: v_cvt_pk_bf16_f32 v75, v82 /*v338*/, v83 /*v339*/
    dd 0xbf860500    ; 032b8: s_set_vgpr_msb 0x500
    dd 0xca10018c, 0xbcbc018d    ; 032bc: v_dual_mov_b32 v188, v140 :: v_dual_mov_b32 v189, v141
    dd 0xbf88ff83    ; 032c4: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd76d004a, 0x020383c0    ; 032c8: v_cvt_pk_bf16_f32 v74, v192, v193
    dd 0xbf860044    ; 032d0: s_set_vgpr_msb 0x44
    dd 0x4f1d1cc0    ; 032d4: v_subrev_nc_u32_e32 v142 /*v398*/, 64, v142 /*v398*/
    dd 0xbf864400    ; 032d8: s_set_vgpr_msb 0x4400
    dd 0xca10018e, 0xbebe018f    ; 032dc: v_dual_mov_b32 v190, v142 :: v_dual_mov_b32 v191, v143
    dd 0xbf860044    ; 032e4: s_set_vgpr_msb 0x44
    dd 0x4f1f1ec0    ; 032e8: v_subrev_nc_u32_e32 v143 /*v399*/, 64, v143 /*v399*/
    dd 0xbf864404    ; 032ec: s_set_vgpr_msb 0x4404
    dd 0xd6550082, 0x03ff1800, 0x00022000    ; 032f0: v_add3_u32 v130, s0, v140 /*v396*/, 0x22000
    dd 0xca100190, 0xc0c00191    ; 032fc: v_dual_mov_b32 v192, v144 :: v_dual_mov_b32 v193, v145
    dd 0xd6550083, 0x03fc015c, 0x00022800    ; 03304: v_add3_u32 v131, v92, s0, 0x22800
    dd 0x81012322    ; 03310: s_add_co_i32 s1, s34, s35
    dd 0xb7a10100    ; 03314: s_addk_co_i32 s33, 0x100
    dd 0x815bc15b    ; 03318: s_add_co_i32 s91, s91, -1
    dd 0xbf068201    ; 0331c: s_cmp_eq_u32 s1, 2
    dd 0xbf882f9f    ; 03320: s_wait_alu depctr_va_vdst(2)
    dd 0xbf860400    ; 03324: s_set_vgpr_msb 0x400
    dd 0xdb7c0000, 0x00004a82    ; 03328: ds_store_b128 v130, v[74:77]
    dd 0xbf880f9f    ; 03330: s_wait_alu depctr_va_vdst(0)
    dd 0xbf860004    ; 03334: s_set_vgpr_msb 4
    dd 0xd8340000, 0x00009083    ; 03338: ds_store_b32 v131, v144 /*v400*/
    dd 0xbf860400    ; 03340: s_set_vgpr_msb 0x400
    dd 0xbfc60000    ; 03344: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 03348: s_barrier_signal -1
    dd 0xbfa2053c    ; 0334c: s_cbranch_scc1 1340
    dd 0x8100c223    ; 03350: s_add_co_i32 s0, s35, -2
    dd 0xbe8100c1    ; 03354: s_mov_b32 s1, -1
    dd 0x8b020081    ; 03358: s_and_b32 s2, 1, s0
    dd 0xbf036800    ; 0335c: s_cmp_ge_i32 s0, s104
    dd 0xbfcb0000    ; 03360: s_wait_tensorcnt 0x0
    dd 0x981380c1    ; 03364: s_cselect_b32 s19, -1, 0
    dd 0xbf068102    ; 03368: s_cmp_eq_u32 s2, 1
    dd 0x981280c1    ; 0336c: s_cselect_b32 s18, -1, 0
    dd 0xbf870009    ; 03370: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b007e12    ; 03374: s_and_b32 s0, s18, exec_lo
    dd 0x980080ff, 0x00008800    ; 03378: s_cselect_b32 s0, 0x8800, 0
    dd 0x8b6a137e    ; 03380: s_and_b32 vcc_lo, exec_lo, s19
    dd 0xbfa3002c    ; 03384: s_cbranch_vccz 44
    dd 0x81025d00    ; 03388: s_add_co_i32 s2, s0, s93
    dd 0xbf88ff87    ; 0338c: s_wait_alu depctr_vm_vsrc(1)
    dd 0x4a94bc00    ; 03390: v_add_nc_u32_e32 v74, s0, v94
    dd 0xd655008e, 0x0566b602    ; 03394: v_add3_u32 v142, s2, v91, v89
    dd 0xbe810080    ; 0339c: s_mov_b32 s1, 0
    dd 0xbf881f9f    ; 033a0: s_wait_alu depctr_va_vdst(1)
    dd 0xdbfc8400, 0x4a00004a    ; 033a4: ds_load_b128 v[74:77], v74 offset:33792
    dd 0xbf880f9f    ; 033ac: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc0000, 0xc200008e    ; 033b0: ds_load_b128 v[194:197], v142
    dd 0xdbfc0020, 0xc600008e    ; 033b8: ds_load_b128 v[198:201], v142 offset:32
    dd 0xdbfc0040, 0xca00008e    ; 033c0: ds_load_b128 v[202:205], v142 offset:64
    dd 0xdbfc0060, 0xce00008e    ; 033c8: ds_load_b128 v[206:209], v142 offset:96
    dd 0xdbfc0080, 0xd200008e    ; 033d0: ds_load_b128 v[210:213], v142 offset:128
    dd 0xdbfc00a0, 0xd600008e    ; 033d8: ds_load_b128 v[214:217], v142 offset:160
    dd 0xdbfc00c0, 0xda00008e    ; 033e0: ds_load_b128 v[218:221], v142 offset:192
    dd 0xdbfc00e0, 0xde00008e    ; 033e8: ds_load_b128 v[222:225], v142 offset:224
    dd 0xdbfc0100, 0x9200008e    ; 033f0: ds_load_b128 v[146:149], v142 offset:256
    dd 0xdbfc0120, 0x9600008e    ; 033f8: ds_load_b128 v[150:153], v142 offset:288
    dd 0xdbfc0140, 0x9a00008e    ; 03400: ds_load_b128 v[154:157], v142 offset:320
    dd 0xdbfc0160, 0x9e00008e    ; 03408: ds_load_b128 v[158:161], v142 offset:352
    dd 0xbf88ff9b    ; 03410: s_wait_alu depctr_vm_vsrc(6)
    dd 0xdbfc0180, 0x8200008e    ; 03414: ds_load_b128 v[130:133], v142 offset:384
    dd 0xdbfc01a0, 0x8600008e    ; 0341c: ds_load_b128 v[134:137], v142 offset:416
    dd 0xdbfc01c0, 0x8a00008e    ; 03424: ds_load_b128 v[138:141], v142 offset:448
    dd 0xbf88ff83    ; 0342c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xdbfc01e0, 0x8e00008e    ; 03430: ds_load_b128 v[142:145], v142 offset:480
    dd 0x8b017e01    ; 03438: s_and_b32 s1, s1, exec_lo
    dd 0x98018081    ; 0343c: s_cselect_b32 s1, 1, 0
    dd 0xbf870009    ; 03440: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbf078101    ; 03444: s_cmp_lg_u32 s1, 1
    dd 0xbfa20049    ; 03448: s_cbranch_scc1 73
    dd 0x81004e00    ; 0344c: s_add_co_i32 s0, s0, s78
    dd 0xbfc60010    ; 03450: s_wait_dscnt 0x10
    dd 0xbf88ff87    ; 03454: s_wait_alu depctr_vm_vsrc(1)
    dd 0x7e943b4e    ; 03458: v_mov_b64_e32 v[74:75], v[78:79]
    dd 0xd6550042, 0x0566be00    ; 0345c: v_add3_u32 v66, s0, v95, v89
    dd 0xbf860004    ; 03464: s_set_vgpr_msb 4
    dd 0x4a8d1a00    ; 03468: v_add_nc_u32_e32 v70, s0, v141 /*v397*/
    dd 0x7e983b50    ; 0346c: v_mov_b64_e32 v[76:77], v[80:81]
    dd 0xbfc60007    ; 03470: s_wait_dscnt 0x7
    dd 0xca1001a2, 0x929201a3    ; 03474: v_dual_mov_b32 v146, v162 :: v_dual_mov_b32 v147, v163
    dd 0xbf883f9f    ; 0347c: s_wait_alu depctr_va_vdst(3)
    dd 0xdbfc0400, 0xc2000042    ; 03480: ds_load_b128 v[194:197], v66 offset:1024
    dd 0xdbfc0420, 0xc6000042    ; 03488: ds_load_b128 v[198:201], v66 offset:1056
    dd 0xdbfc0440, 0xca000042    ; 03490: ds_load_b128 v[202:205], v66 offset:1088
    dd 0xdbfc0460, 0xce000042    ; 03498: ds_load_b128 v[206:209], v66 offset:1120
    dd 0xdbfc0480, 0xd2000042    ; 034a0: ds_load_b128 v[210:213], v66 offset:1152
    dd 0xdbfc04a0, 0xd6000042    ; 034a8: ds_load_b128 v[214:217], v66 offset:1184
    dd 0xdbfc04c0, 0xda000042    ; 034b0: ds_load_b128 v[218:221], v66 offset:1216
    dd 0xdbfc04e0, 0xde000042    ; 034b8: ds_load_b128 v[222:225], v66 offset:1248
    dd 0xbf882f83    ; 034c0: s_wait_alu depctr_va_vdst(2) depctr_vm_vsrc(0)
    dd 0xdbfc1500, 0x42000046    ; 034c4: ds_load_b128 v[66:69], v70 offset:5376
    dd 0xbf88ff83    ; 034cc: s_wait_alu depctr_vm_vsrc(0)
    dd 0xdbfc1510, 0x46000046    ; 034d0: ds_load_b128 v[70:73], v70 offset:5392
    dd 0xca1001a4, 0x949401a5    ; 034d8: v_dual_mov_b32 v148, v164 :: v_dual_mov_b32 v149, v165
    dd 0xbfc60010    ; 034e0: s_wait_dscnt 0x10
    dd 0xca1001a6, 0x969601a7    ; 034e4: v_dual_mov_b32 v150, v166 :: v_dual_mov_b32 v151, v167
    dd 0xca1001a8, 0x989801a9    ; 034ec: v_dual_mov_b32 v152, v168 :: v_dual_mov_b32 v153, v169
    dd 0xbfc6000f    ; 034f4: s_wait_dscnt 0xf
    dd 0xca1001aa, 0x9a9a01ab    ; 034f8: v_dual_mov_b32 v154, v170 :: v_dual_mov_b32 v155, v171
    dd 0xca1001ac, 0x9c9c01ad    ; 03500: v_dual_mov_b32 v156, v172 :: v_dual_mov_b32 v157, v173
    dd 0xbfc6000e    ; 03508: s_wait_dscnt 0xe
    dd 0xca1001ae, 0x9e9e01af    ; 0350c: v_dual_mov_b32 v158, v174 :: v_dual_mov_b32 v159, v175
    dd 0xca1001b0, 0xa0a001b1    ; 03514: v_dual_mov_b32 v160, v176 :: v_dual_mov_b32 v161, v177
    dd 0xbfc6000d    ; 0351c: s_wait_dscnt 0xd
    dd 0xca1001b2, 0x828201b3    ; 03520: v_dual_mov_b32 v130, v178 :: v_dual_mov_b32 v131, v179
    dd 0xca1001b4, 0x848401b5    ; 03528: v_dual_mov_b32 v132, v180 :: v_dual_mov_b32 v133, v181
    dd 0xbfc6000c    ; 03530: s_wait_dscnt 0xc
    dd 0xca1001b6, 0x868601b7    ; 03534: v_dual_mov_b32 v134, v182 :: v_dual_mov_b32 v135, v183
    dd 0xca1001b8, 0x888801b9    ; 0353c: v_dual_mov_b32 v136, v184 :: v_dual_mov_b32 v137, v185
    dd 0xbfc6000b    ; 03544: s_wait_dscnt 0xb
    dd 0xca1001ba, 0x8a8a01bb    ; 03548: v_dual_mov_b32 v138, v186 :: v_dual_mov_b32 v139, v187
    dd 0xca1001bc, 0x8c8c01bd    ; 03550: v_dual_mov_b32 v140, v188 :: v_dual_mov_b32 v141, v189
    dd 0xbfc6000a    ; 03558: s_wait_dscnt 0xa
    dd 0xca1001be, 0x8e8e01bf    ; 0355c: v_dual_mov_b32 v142, v190 :: v_dual_mov_b32 v143, v191
    dd 0xca1001c0, 0x909001c1    ; 03564: v_dual_mov_b32 v144, v192 :: v_dual_mov_b32 v145, v193
    dd 0xbf860400    ; 0356c: s_set_vgpr_msb 0x400
    dd 0x8101c123    ; 03570: s_add_co_i32 s1, s35, -1
    dd 0xbe8000c1    ; 03574: s_mov_b32 s0, -1
    dd 0xbf0d8001    ; 03578: s_bitcmp1_b32 s1, 0
    dd 0xbfc70000    ; 0357c: s_wait_kmcnt 0x0
    dd 0x981480c1    ; 03580: s_cselect_b32 s20, -1, 0
    dd 0xbf870009    ; 03584: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b027e14    ; 03588: s_and_b32 s2, s20, exec_lo
    dd 0x980880ff, 0x00008800    ; 0358c: s_cselect_b32 s8, 0x8800, 0
    dd 0xbf046801    ; 03594: s_cmp_lt_i32 s1, s104
    dd 0x98036880    ; 03598: s_cselect_b32 s3, 0, s104
    dd 0x98026b4c    ; 0359c: s_cselect_b32 s2, s76, vcc_hi
    dd 0x81035b03    ; 035a0: s_add_co_i32 s3, s3, s91
    dd 0x81824d02    ; 035a4: s_sub_co_i32 s2, s2, s77
    dd 0x84158603    ; 035a8: s_lshl_b32 s21, s3, 6
    dd 0xbf870499    ; 035ac: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x81150215    ; 035b0: s_add_co_i32 s21, s21, s2
    dd 0xbf028f15    ; 035b4: s_cmp_gt_i32 s21, 15
    dd 0x980980c1    ; 035b8: s_cselect_b32 s9, -1, 0
    dd 0xbf036801    ; 035bc: s_cmp_ge_i32 s1, s104
    dd 0xbfa1008b    ; 035c0: s_cbranch_scc0 139
    dd 0x8b6a097e    ; 035c4: s_and_b32 vcc_lo, exec_lo, s9
    dd 0xbfa30032    ; 035c8: s_cbranch_vccz 50
    dd 0xbf860001    ; 035cc: s_set_vgpr_msb 1
    dd 0xd7600000, 0x02011700    ; 035d0: v_readlane_b32 s0, v0 /*v256*/, 11
    dd 0xd7600018, 0x02010700    ; 035d8: v_readlane_b32 s24, v0 /*v256*/, 3
    dd 0x81015d08    ; 035e0: s_add_co_i32 s1, s8, s93
    dd 0xd7600019, 0x02010900    ; 035e4: v_readlane_b32 s25, v0 /*v256*/, 4
    dd 0xd760001a, 0x02010b00    ; 035ec: v_readlane_b32 s26, v0 /*v256*/, 5
    dd 0xd760001b, 0x02010d00    ; 035f4: v_readlane_b32 s27, v0 /*v256*/, 6
    dd 0xd760001c, 0x02010f00    ; 035fc: v_readlane_b32 s28, v0 /*v256*/, 7
    dd 0xd760001d, 0x02011100    ; 03604: v_readlane_b32 s29, v0 /*v256*/, 8
    dd 0xd760001e, 0x02011300    ; 0360c: v_readlane_b32 s30, v0 /*v256*/, 9
    dd 0xd760001f, 0x02011500    ; 03614: v_readlane_b32 s31, v0 /*v256*/, 10
    dd 0xbe84015c    ; 0361c: s_mov_b64 s[4:5], s[92:93]
    dd 0xbe86015e    ; 03620: s_mov_b64 s[6:7], s[94:95]
    dd 0xbe850001    ; 03624: s_mov_b32 s5, s1
    dd 0x812d0008    ; 03628: s_add_co_i32 s45, s8, s0
    dd 0xbe8c015c    ; 0362c: s_mov_b64 s[12:13], s[92:93]
    dd 0xbe8e015e    ; 03630: s_mov_b64 s[14:15], s[94:95]
    dd 0x810dff01, 0x00001080    ; 03634: s_add_co_i32 s13, s1, 0x1080
    dd 0xd0710001, 0x7c000000, 0x38345004    ; 0363c: tensor_load_to_lds s[4:7], s[80:87], s[52:55], s[56:59]
    dd 0x7e000000    ; 03648: v_nop
    dd 0xbfcb000a    ; 0364c: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x3834182c    ; 03650: tensor_load_to_lds s[44:47], s[24:31], s[52:55], s[56:59]
    dd 0x7e000000    ; 0365c: v_nop
    dd 0xb7ad0080    ; 03660: s_addk_co_i32 s45, 0x80
    dd 0xbfcb000a    ; 03664: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x403c500c    ; 03668: tensor_load_to_lds s[12:15], s[80:87], s[60:63], s[64:67]
    dd 0x7e000000    ; 03674: v_nop
    dd 0xbfcb000a    ; 03678: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x403c182c    ; 0367c: tensor_load_to_lds s[44:47], s[24:31], s[60:63], s[64:67]
    dd 0x7e000000    ; 03688: v_nop
    dd 0xbe800080    ; 0368c: s_mov_b32 s0, 0
    dd 0xbf860100    ; 03690: s_set_vgpr_msb 0x100
    dd 0x8b007e00    ; 03694: s_and_b32 s0, s0, exec_lo
    dd 0x98008081    ; 03698: s_cselect_b32 s0, 1, 0
    dd 0xbf870009    ; 0369c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbf078100    ; 036a0: s_cmp_lg_u32 s0, 1
    dd 0xbfa20051    ; 036a4: s_cbranch_scc1 81
    dd 0xbf028015    ; 036a8: s_cmp_gt_i32 s21, 0
    dd 0xbf860001    ; 036ac: s_set_vgpr_msb 1
    dd 0xd760000b, 0x02011700    ; 036b0: v_readlane_b32 s11, v0 /*v256*/, 11
    dd 0x98004a34    ; 036b8: s_cselect_b32 s0, s52, s74
    dd 0xbf028115    ; 036bc: s_cmp_gt_i32 s21, 1
    dd 0xd7600018, 0x02010700    ; 036c0: v_readlane_b32 s24, v0 /*v256*/, 3
    dd 0x98014a35    ; 036c8: s_cselect_b32 s1, s53, s74
    dd 0xbf028215    ; 036cc: s_cmp_gt_i32 s21, 2
    dd 0xd7600019, 0x02010900    ; 036d0: v_readlane_b32 s25, v0 /*v256*/, 4
    dd 0x98024a36    ; 036d8: s_cselect_b32 s2, s54, s74
    dd 0xbf028315    ; 036dc: s_cmp_gt_i32 s21, 3
    dd 0xd760001a, 0x02010b00    ; 036e0: v_readlane_b32 s26, v0 /*v256*/, 5
    dd 0x98034a37    ; 036e8: s_cselect_b32 s3, s55, s74
    dd 0xbf028415    ; 036ec: s_cmp_gt_i32 s21, 4
    dd 0xd760001b, 0x02010d00    ; 036f0: v_readlane_b32 s27, v0 /*v256*/, 6
    dd 0x98044a38    ; 036f8: s_cselect_b32 s4, s56, s74
    dd 0xbf028515    ; 036fc: s_cmp_gt_i32 s21, 5
    dd 0xd760001c, 0x02010f00    ; 03700: v_readlane_b32 s28, v0 /*v256*/, 7
    dd 0x98054a39    ; 03708: s_cselect_b32 s5, s57, s74
    dd 0xbf028615    ; 0370c: s_cmp_gt_i32 s21, 6
    dd 0xd760001d, 0x02011100    ; 03710: v_readlane_b32 s29, v0 /*v256*/, 8
    dd 0x98064a3a    ; 03718: s_cselect_b32 s6, s58, s74
    dd 0xbf028715    ; 0371c: s_cmp_gt_i32 s21, 7
    dd 0xd760001e, 0x02011300    ; 03720: v_readlane_b32 s30, v0 /*v256*/, 9
    dd 0x98074a3b    ; 03728: s_cselect_b32 s7, s59, s74
    dd 0x810a5d08    ; 0372c: s_add_co_i32 s10, s8, s93
    dd 0xd760001f, 0x02011500    ; 03730: v_readlane_b32 s31, v0 /*v256*/, 10
    dd 0xbe8c015c    ; 03738: s_mov_b64 s[12:13], s[92:93]
    dd 0xbe8e015e    ; 0373c: s_mov_b64 s[14:15], s[94:95]
    dd 0xbe8d000a    ; 03740: s_mov_b32 s13, s10
    dd 0x812d0b08    ; 03744: s_add_co_i32 s45, s8, s11
    dd 0xbf028815    ; 03748: s_cmp_gt_i32 s21, 8
    dd 0xbfcb000a    ; 0374c: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x0400500c    ; 03750: tensor_load_to_lds s[12:15], s[80:87], s[0:3], s[4:7]
    dd 0x7e000000    ; 0375c: v_nop
    dd 0xbfcb000a    ; 03760: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x0400182c    ; 03764: tensor_load_to_lds s[44:47], s[24:31], s[0:3], s[4:7]
    dd 0x7e000000    ; 03770: v_nop
    dd 0x98004a3c    ; 03774: s_cselect_b32 s0, s60, s74
    dd 0xbf028915    ; 03778: s_cmp_gt_i32 s21, 9
    dd 0xbe8c015c    ; 0377c: s_mov_b64 s[12:13], s[92:93]
    dd 0x98014a3d    ; 03780: s_cselect_b32 s1, s61, s74
    dd 0xbf028a15    ; 03784: s_cmp_gt_i32 s21, 10
    dd 0xbe87004a    ; 03788: s_mov_b32 s7, s74
    dd 0x98024a3e    ; 0378c: s_cselect_b32 s2, s62, s74
    dd 0xbf028b15    ; 03790: s_cmp_gt_i32 s21, 11
    dd 0xbe8e015e    ; 03794: s_mov_b64 s[14:15], s[94:95]
    dd 0x98034a3f    ; 03798: s_cselect_b32 s3, s63, s74
    dd 0xbf028c15    ; 0379c: s_cmp_gt_i32 s21, 12
    dd 0x98044a40    ; 037a0: s_cselect_b32 s4, s64, s74
    dd 0xbf028d15    ; 037a4: s_cmp_gt_i32 s21, 13
    dd 0x98054a41    ; 037a8: s_cselect_b32 s5, s65, s74
    dd 0xbf068f15    ; 037ac: s_cmp_eq_u32 s21, 15
    dd 0x98064a42    ; 037b0: s_cselect_b32 s6, s66, s74
    dd 0xb78a1080    ; 037b4: s_addk_co_i32 s10, 0x1080
    dd 0xb7ad0080    ; 037b8: s_addk_co_i32 s45, 0x80
    dd 0xbe8d000a    ; 037bc: s_mov_b32 s13, s10
    dd 0xbfcb000a    ; 037c0: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x0400500c    ; 037c4: tensor_load_to_lds s[12:15], s[80:87], s[0:3], s[4:7]
    dd 0x7e000000    ; 037d0: v_nop
    dd 0xbfcb000a    ; 037d4: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x0400182c    ; 037d8: tensor_load_to_lds s[44:47], s[24:31], s[0:3], s[4:7]
    dd 0x7e000000    ; 037e4: v_nop
    dd 0xbf860100    ; 037e8: s_set_vgpr_msb 0x100
    dd 0xbe800080    ; 037ec: s_mov_b32 s0, 0
    dd 0xbf8704a9    ; 037f0: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x8b007e00    ; 037f4: s_and_b32 s0, s0, exec_lo
    dd 0x98008081    ; 037f8: s_cselect_b32 s0, 1, 0
    dd 0xbf078100    ; 037fc: s_cmp_lg_u32 s0, 1
    dd 0xbfa200d2    ; 03800: s_cbranch_scc1 210
    dd 0xbe8000c1    ; 03804: s_mov_b32 s0, -1
    dd 0x8b6a097e    ; 03808: s_and_b32 vcc_lo, exec_lo, s9
    dd 0xbfa30049    ; 0380c: s_cbranch_vccz 73
    dd 0x80806749    ; 03810: s_sub_co_u32 s0, s73, s103
    dd 0x86019f59    ; 03814: s_ashr_i32 s1, s89, 31
    dd 0x8a038000    ; 03818: s_max_i32 s3, s0, 0
    dd 0x8b00ff29, 0x01ffffff    ; 0381c: s_and_b32 s0, s41, 0x1ffffff
    dd 0x8b66ff01, 0x0000ffff    ; 03824: s_and_b32 s102, s1, 0xffff
    dd 0x8b01ff2b, 0x01ffffff    ; 0382c: s_and_b32 s1, s43, 0x1ffffff
    dd 0xbf860001    ; 03834: s_set_vgpr_msb 1
    dd 0xd760001c, 0x02011b00    ; 03838: v_readlane_b32 s28, v0 /*v256*/, 13
    dd 0x8c0fff00, 0x80000000    ; 03840: s_or_b32 s15, s0, 0x80000000
    dd 0x80806710    ; 03848: s_sub_co_u32 s0, s16, s103
    dd 0x8a028000    ; 0384c: s_max_i32 s2, s0, 0
    dd 0xd760001d, 0x02011d00    ; 03850: v_readlane_b32 s29, v0 /*v256*/, 14
    dd 0x84619002    ; 03858: s_lshl_b32 s97, s2, 16
    dd 0x85e29002    ; 0385c: s_lshr_b64 s[98:99], s[2:3], 16
    dd 0x85009003    ; 03860: s_lshr_b32 s0, s3, 16
    dd 0x8c1bff01, 0x80000000    ; 03864: s_or_b32 s27, s1, 0x80000000
    dd 0x80816711    ; 0386c: s_sub_co_u32 s1, s17, s103
    dd 0x8a028001    ; 03870: s_max_i32 s2, s1, 0
    dd 0x84019002    ; 03874: s_lshl_b32 s1, s2, 16
    dd 0x85829002    ; 03878: s_lshr_b64 s[2:3], s[2:3], 16
    dd 0x8c63ff00, 0x01000000    ; 0387c: s_or_b32 s99, s0, 0x1000000
    dd 0x8c03ff00, 0x00200000    ; 03884: s_or_b32 s3, s0, 0x200000
    dd 0x86009f5a    ; 0388c: s_ashr_i32 s0, s90, 31
    dd 0xbee50059    ; 03890: s_mov_b32 s101, s89
    dd 0x810d2508    ; 03894: s_add_co_i32 s13, s8, s37
    dd 0xbe8c002c    ; 03898: s_mov_b32 s12, s44
    dd 0xbe8e0028    ; 0389c: s_mov_b32 s14, s40
    dd 0x8b06ff00, 0x0000ffff    ; 038a0: s_and_b32 s6, s0, 0xffff
    dd 0xbe800067    ; 038a8: s_mov_b32 s0, s103
    dd 0xbe840064    ; 038ac: s_mov_b32 s4, s100
    dd 0xbe85005a    ; 038b0: s_mov_b32 s5, s90
    dd 0xbe870067    ; 038b4: s_mov_b32 s7, s103
    dd 0x81191d08    ; 038b8: s_add_co_i32 s25, s8, s29
    dd 0xbe98002c    ; 038bc: s_mov_b32 s24, s44
    dd 0xbe9a002a    ; 038c0: s_mov_b32 s26, s42
    dd 0xbfcb000a    ; 038c4: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x3834600c    ; 038c8: tensor_load_to_lds s[12:15], s[96:103], s[52:55], s[56:59]
    dd 0x7e000000    ; 038d4: v_nop
    dd 0xb78d0880    ; 038d8: s_addk_co_i32 s13, 0x880
    dd 0xbfcb000a    ; 038dc: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x38340018    ; 038e0: tensor_load_to_lds s[24:27], s[0:7], s[52:55], s[56:59]
    dd 0x7e000000    ; 038ec: v_nop
    dd 0xb7990100    ; 038f0: s_addk_co_i32 s25, 0x100
    dd 0xbfcb000a    ; 038f4: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x403c600c    ; 038f8: tensor_load_to_lds s[12:15], s[96:103], s[60:63], s[64:67]
    dd 0x7e000000    ; 03904: v_nop
    dd 0xbfcb000a    ; 03908: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x403c0018    ; 0390c: tensor_load_to_lds s[24:27], s[0:7], s[60:63], s[64:67]
    dd 0x7e000000    ; 03918: v_nop
    dd 0xd760001e, 0x02011f00    ; 0391c: v_readlane_b32 s30, v0 /*v256*/, 15
    dd 0xd760001f, 0x02012100    ; 03924: v_readlane_b32 s31, v0 /*v256*/, 16
    dd 0xbe800080    ; 0392c: s_mov_b32 s0, 0
    dd 0xbf860100    ; 03930: s_set_vgpr_msb 0x100
    dd 0x8b007e00    ; 03934: s_and_b32 s0, s0, exec_lo
    dd 0x98008081    ; 03938: s_cselect_b32 s0, 1, 0
    dd 0xbf870009    ; 0393c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbf078100    ; 03940: s_cmp_lg_u32 s0, 1
    dd 0xbfa20081    ; 03944: s_cbranch_scc1 129
    dd 0xbf048115    ; 03948: s_cmp_lt_i32 s21, 1
    dd 0xbfa20391    ; 0394c: s_cbranch_scc1 913
    dd 0xbf048215    ; 03950: s_cmp_lt_i32 s21, 2
    dd 0xbfa20392    ; 03954: s_cbranch_scc1 914
    dd 0xbf048315    ; 03958: s_cmp_lt_i32 s21, 3
    dd 0xbfa20393    ; 0395c: s_cbranch_scc1 915
    dd 0xbf048415    ; 03960: s_cmp_lt_i32 s21, 4
    dd 0xbfa20394    ; 03964: s_cbranch_scc1 916
    dd 0xbf048515    ; 03968: s_cmp_lt_i32 s21, 5
    dd 0xbfa20395    ; 0396c: s_cbranch_scc1 917
    dd 0xbf048615    ; 03970: s_cmp_lt_i32 s21, 6
    dd 0xbfa20396    ; 03974: s_cbranch_scc1 918
    dd 0xbf048715    ; 03978: s_cmp_lt_i32 s21, 7
    dd 0xbfa20397    ; 0397c: s_cbranch_scc1 919
    dd 0xbf048815    ; 03980: s_cmp_lt_i32 s21, 8
    dd 0xbfa10001    ; 03984: s_cbranch_scc0 1
    dd 0xbebb0049    ; 03988: s_mov_b32 s59, s73
    dd 0x80806749    ; 0398c: s_sub_co_u32 s0, s73, s103
    dd 0x86019f59    ; 03990: s_ashr_i32 s1, s89, 31
    dd 0x8a038000    ; 03994: s_max_i32 s3, s0, 0
    dd 0x8b00ff29, 0x01ffffff    ; 03998: s_and_b32 s0, s41, 0x1ffffff
    dd 0x8b66ff01, 0x0000ffff    ; 039a0: s_and_b32 s102, s1, 0xffff
    dd 0x8b01ff2b, 0x01ffffff    ; 039a8: s_and_b32 s1, s43, 0x1ffffff
    dd 0xbf860001    ; 039b0: s_set_vgpr_msb 1
    dd 0xd7600018, 0x02011b00    ; 039b4: v_readlane_b32 s24, v0 /*v256*/, 13
    dd 0x8c0fff00, 0x80000000    ; 039bc: s_or_b32 s15, s0, 0x80000000
    dd 0x80806710    ; 039c4: s_sub_co_u32 s0, s16, s103
    dd 0x8a028000    ; 039c8: s_max_i32 s2, s0, 0
    dd 0xd7600019, 0x02011d00    ; 039cc: v_readlane_b32 s25, v0 /*v256*/, 14
    dd 0x84619002    ; 039d4: s_lshl_b32 s97, s2, 16
    dd 0x85e29002    ; 039d8: s_lshr_b64 s[98:99], s[2:3], 16
    dd 0x85009003    ; 039dc: s_lshr_b32 s0, s3, 16
    dd 0x8c0bff01, 0x80000000    ; 039e0: s_or_b32 s11, s1, 0x80000000
    dd 0x80816711    ; 039e8: s_sub_co_u32 s1, s17, s103
    dd 0x8a028001    ; 039ec: s_max_i32 s2, s1, 0
    dd 0x84019002    ; 039f0: s_lshl_b32 s1, s2, 16
    dd 0x85829002    ; 039f4: s_lshr_b64 s[2:3], s[2:3], 16
    dd 0x8c63ff00, 0x01000000    ; 039f8: s_or_b32 s99, s0, 0x1000000
    dd 0x8c03ff00, 0x00200000    ; 03a00: s_or_b32 s3, s0, 0x200000
    dd 0x86009f5a    ; 03a08: s_ashr_i32 s0, s90, 31
    dd 0xbee50059    ; 03a0c: s_mov_b32 s101, s89
    dd 0x810d2508    ; 03a10: s_add_co_i32 s13, s8, s37
    dd 0xbe8c002c    ; 03a14: s_mov_b32 s12, s44
    dd 0xbe8e0028    ; 03a18: s_mov_b32 s14, s40
    dd 0x8b06ff00, 0x0000ffff    ; 03a1c: s_and_b32 s6, s0, 0xffff
    dd 0xbe800067    ; 03a24: s_mov_b32 s0, s103
    dd 0xbe840064    ; 03a28: s_mov_b32 s4, s100
    dd 0xbe85005a    ; 03a2c: s_mov_b32 s5, s90
    dd 0xbe870067    ; 03a30: s_mov_b32 s7, s103
    dd 0x81091908    ; 03a34: s_add_co_i32 s9, s8, s25
    dd 0xbe88002c    ; 03a38: s_mov_b32 s8, s44
    dd 0xbe8a002a    ; 03a3c: s_mov_b32 s10, s42
    dd 0xbfcb000a    ; 03a40: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x3834600c    ; 03a44: tensor_load_to_lds s[12:15], s[96:103], s[52:55], s[56:59]
    dd 0x7e000000    ; 03a50: v_nop
    dd 0xbfcb000a    ; 03a54: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x38340008    ; 03a58: tensor_load_to_lds s[8:11], s[0:7], s[52:55], s[56:59]
    dd 0x7e000000    ; 03a64: v_nop
    dd 0xbf048915    ; 03a68: s_cmp_lt_i32 s21, 9
    dd 0xd760001a, 0x02011f00    ; 03a6c: v_readlane_b32 s26, v0 /*v256*/, 15
    dd 0xd760001b, 0x02012100    ; 03a74: v_readlane_b32 s27, v0 /*v256*/, 16
    dd 0xbf860100    ; 03a7c: s_set_vgpr_msb 0x100
    dd 0xbfa2035a    ; 03a80: s_cbranch_scc1 858
    dd 0xbf048a15    ; 03a84: s_cmp_lt_i32 s21, 10
    dd 0xbfa2035b    ; 03a88: s_cbranch_scc1 859
    dd 0xbf048b15    ; 03a8c: s_cmp_lt_i32 s21, 11
    dd 0xbfa2035c    ; 03a90: s_cbranch_scc1 860
    dd 0xbf048c15    ; 03a94: s_cmp_lt_i32 s21, 12
    dd 0xbfa2035d    ; 03a98: s_cbranch_scc1 861
    dd 0xbf048d15    ; 03a9c: s_cmp_lt_i32 s21, 13
    dd 0xbfa2035e    ; 03aa0: s_cbranch_scc1 862
    dd 0xbf048e15    ; 03aa4: s_cmp_lt_i32 s21, 14
    dd 0xbfa2035f    ; 03aa8: s_cbranch_scc1 863
    dd 0xbf078f15    ; 03aac: s_cmp_lg_u32 s21, 15
    dd 0xbfa10001    ; 03ab0: s_cbranch_scc0 1
    dd 0xbec20049    ; 03ab4: s_mov_b32 s66, s73
    dd 0x80826710    ; 03ab8: s_sub_co_u32 s2, s16, s103
    dd 0x80816749    ; 03abc: s_sub_co_u32 s1, s73, s103
    dd 0x8a038001    ; 03ac0: s_max_i32 s3, s1, 0
    dd 0x85169003    ; 03ac4: s_lshr_b32 s22, s3, 16
    dd 0x8a028002    ; 03ac8: s_max_i32 s2, s2, 0
    dd 0x80956711    ; 03acc: s_sub_co_u32 s21, s17, s103
    dd 0x84619002    ; 03ad0: s_lshl_b32 s97, s2, 16
    dd 0x85e29002    ; 03ad4: s_lshr_b64 s[98:99], s[2:3], 16
    dd 0x8a028015    ; 03ad8: s_max_i32 s2, s21, 0
    dd 0xbee50059    ; 03adc: s_mov_b32 s101, s89
    dd 0xb78d0880    ; 03ae0: s_addk_co_i32 s13, 0x880
    dd 0xbec30049    ; 03ae4: s_mov_b32 s67, s73
    dd 0xbe8c002c    ; 03ae8: s_mov_b32 s12, s44
    dd 0xbe8e0028    ; 03aec: s_mov_b32 s14, s40
    dd 0x8c63ff16, 0x01000000    ; 03af0: s_or_b32 s99, s22, 0x1000000
    dd 0x84019002    ; 03af8: s_lshl_b32 s1, s2, 16
    dd 0x85829002    ; 03afc: s_lshr_b64 s[2:3], s[2:3], 16
    dd 0xb7890100    ; 03b00: s_addk_co_i32 s9, 0x100
    dd 0xbe800067    ; 03b04: s_mov_b32 s0, s103
    dd 0xbe840064    ; 03b08: s_mov_b32 s4, s100
    dd 0xbe85005a    ; 03b0c: s_mov_b32 s5, s90
    dd 0xbe870067    ; 03b10: s_mov_b32 s7, s103
    dd 0xbe88002c    ; 03b14: s_mov_b32 s8, s44
    dd 0xbe8a002a    ; 03b18: s_mov_b32 s10, s42
    dd 0x8c03ff16, 0x00200000    ; 03b1c: s_or_b32 s3, s22, 0x200000
    dd 0xbfcb000a    ; 03b24: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x403c600c    ; 03b28: tensor_load_to_lds s[12:15], s[96:103], s[60:63], s[64:67]
    dd 0x7e000000    ; 03b34: v_nop
    dd 0xbfcb000a    ; 03b38: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x403c0008    ; 03b3c: tensor_load_to_lds s[8:11], s[0:7], s[60:63], s[64:67]
    dd 0x7e000000    ; 03b48: v_nop
    dd 0xbf046823    ; 03b4c: s_cmp_lt_i32 s35, s104
    dd 0x98046880    ; 03b50: s_cselect_b32 s4, 0, s104
    dd 0x98038080    ; 03b54: s_cselect_b32 s3, 0, 0
    dd 0x98024b47    ; 03b58: s_cselect_b32 s2, s71, s75
    dd 0x98014531    ; 03b5c: s_cselect_b32 s1, s49, s69
    dd 0x98004430    ; 03b60: s_cselect_b32 s0, s48, s68
    dd 0x8b6a137e    ; 03b64: s_and_b32 vcc_lo, exec_lo, s19
    dd 0x84048804    ; 03b68: s_lshl_b32 s4, s4, 8
    dd 0xbf870009    ; 03b6c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x81840421    ; 03b70: s_sub_co_i32 s4, s33, s4
    dd 0xf4128d00, 0x08000000    ; 03b74: s_buffer_load_b512 s[52:67], s[0:3], s4 offset:0x0 nv
    dd 0xbfa3004a    ; 03b7c: s_cbranch_vccz 74
    dd 0xbf860004    ; 03b80: s_set_vgpr_msb 4
    dd 0xbfc60006    ; 03b84: s_wait_dscnt 0x6
    dd 0xcc350000, 0x0203f54a, 0xcc3300a2, 0x0202c5c2    ; 03b88: v_wmma_scale_f32_16x16x128_f8f6f4 v[162:169], v[194:209], v[98:113] /*v[354:369]*/, 0, v74, v250
    dd 0xbe870080    ; 03b98: s_mov_b32 s7, 0
    dd 0x7c831cc1    ; 03b9c: v_cmp_lt_i32_e32 vcc_lo, -1, v142 /*v398*/
    dd 0xd4410000, 0x02031c80    ; 03ba0: v_cmp_lt_i32_e64 s0, 0, v142 /*v398*/
    dd 0xd4410001, 0x02031c81    ; 03ba8: v_cmp_lt_i32_e64 s1, 1, v142 /*v398*/
    dd 0xbfc60002    ; 03bb0: s_wait_dscnt 0x2
    dd 0xbf870005    ; 03bb4: s_delay_alu instid0(TRANS32_DEP_1)
    dd 0xcc350000, 0x0203f74b, 0xcc3300a2, 0x068ae5d2    ; 03bb8: v_wmma_scale_f32_16x16x128_f8f6f4 v[162:169], v[210:225], v[114:129] /*v[370:385]*/, v[162:169], v75, v251
    dd 0xd4410002, 0x02031c82    ; 03bc8: v_cmp_lt_i32_e64 s2, 2, v142 /*v398*/
    dd 0xd4410003, 0x02031c83    ; 03bd0: v_cmp_lt_i32_e64 s3, 3, v142 /*v398*/
    dd 0xd4410004, 0x02031c84    ; 03bd8: v_cmp_lt_i32_e64 s4, 4, v142 /*v398*/
    dd 0xbf860400    ; 03be0: s_set_vgpr_msb 0x400
    dd 0xbf870005    ; 03be4: s_delay_alu instid0(TRANS32_DEP_1)
    dd 0xcc350000, 0x0203f94c, 0xcc3300a2, 0x068ac592    ; 03be8: v_wmma_scale_f32_16x16x128_f8f6f4 v[162:169], v[146:161], v[98:113], v[162:169], v76, v252
    dd 0xbf860004    ; 03bf8: s_set_vgpr_msb 4
    dd 0xd4410005, 0x02031c85    ; 03bfc: v_cmp_lt_i32_e64 s5, 5, v142 /*v398*/
    dd 0xd4410006, 0x02031c86    ; 03c04: v_cmp_lt_i32_e64 s6, 6, v142 /*v398*/
    dd 0x8b067e06    ; 03c0c: s_and_b32 s6, s6, exec_lo
    dd 0xbf860400    ; 03c10: s_set_vgpr_msb 0x400
    dd 0xbfc60000    ; 03c14: s_wait_dscnt 0x0
    dd 0xbf8702d5    ; 03c18: s_delay_alu instid0(TRANS32_DEP_1) | instskip(SKIP_4) | instid1(TRANS32_DEP_1)
    dd 0xcc350000, 0x0203fb4d, 0xcc3300a2, 0x068ae582    ; 03c1c: v_wmma_scale_f32_16x16x128_f8f6f4 v[162:169], v[130:145], v[114:129], v[162:169], v77, v253
    dd 0x7e000000    ; 03c2c: v_nop
    dd 0x7e000000    ; 03c30: v_nop
    dd 0x7e000000    ; 03c34: v_nop
    dd 0x7e000000    ; 03c38: v_nop
    dd 0x034544ff, 0xff800000    ; 03c3c: v_cndmask_b32_e32 v162, 0xff800000, v162, vcc_lo
    dd 0xbf870295    ; 03c44: s_delay_alu instid0(TRANS32_DEP_1) | instskip(NEXT) | instid1(TRANS32_DEP_1)
    dd 0xd50100a3, 0x000346ff, 0xff800000    ; 03c48: v_cndmask_b32_e64 v163, 0xff800000, v163, s0
    dd 0xd50100a4, 0x000748ff, 0xff800000    ; 03c54: v_cndmask_b32_e64 v164, 0xff800000, v164, s1
    dd 0xd50100a5, 0x000b4aff, 0xff800000    ; 03c60: v_cndmask_b32_e64 v165, 0xff800000, v165, s2
    dd 0xd50100a6, 0x000f4cff, 0xff800000    ; 03c6c: v_cndmask_b32_e64 v166, 0xff800000, v166, s3
    dd 0xd50100a7, 0x00134eff, 0xff800000    ; 03c78: v_cndmask_b32_e64 v167, 0xff800000, v167, s4
    dd 0xd50100a8, 0x001750ff, 0xff800000    ; 03c84: v_cndmask_b32_e64 v168, 0xff800000, v168, s5
    dd 0x8b007e07    ; 03c90: s_and_b32 s0, s7, exec_lo
    dd 0x98008081    ; 03c94: s_cselect_b32 s0, 1, 0
    dd 0xbf870009    ; 03c98: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbf078100    ; 03c9c: s_cmp_lg_u32 s0, 1
    dd 0xbfa10008    ; 03ca0: s_cbranch_scc0 8
    dd 0xbfa0004b    ; 03ca4: s_branch 75
    dd 0xbe8700c1    ; 03ca8: s_mov_b32 s7, -1
    dd 0xbe860080    ; 03cac: s_mov_b32 s6, 0
    dd 0x8b007e07    ; 03cb0: s_and_b32 s0, s7, exec_lo
    dd 0x98008081    ; 03cb4: s_cselect_b32 s0, 1, 0
    dd 0xbf870009    ; 03cb8: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbf078100    ; 03cbc: s_cmp_lg_u32 s0, 1
    dd 0xbfa20044    ; 03cc0: s_cbranch_scc1 68
    dd 0xbf860004    ; 03cc4: s_set_vgpr_msb 4
    dd 0xbfc60001    ; 03cc8: s_wait_dscnt 0x1
    dd 0xcc3a0000, 0x4203fd42, 0xcc3320a2, 0x0202c5c2    ; 03ccc: v_wmma_scale16_f32_16x16x128_f8f6f4 v[162:169], v[194:201], v[98:113] /*v[354:369]*/, 0, v[66:67], v[254:255] matrix_a_fmt:MATRIX_FMT_FP4 matrix_a_scale_fmt:MATRIX_SCALE_FMT_E4M3
    dd 0x91077e06    ; 03cdc: s_and_not1_b32 s7, s6, exec_lo
    dd 0x7c831ec1    ; 03ce0: v_cmp_lt_i32_e32 vcc_lo, -1, v143 /*v399*/
    dd 0xd4410000, 0x02031e80    ; 03ce4: v_cmp_lt_i32_e64 s0, 0, v143 /*v399*/
    dd 0xd4410001, 0x02031e81    ; 03cec: v_cmp_lt_i32_e64 s1, 1, v143 /*v399*/
    dd 0xbf870005    ; 03cf4: s_delay_alu instid0(TRANS32_DEP_1)
    dd 0xcc3a0000, 0x4202a544, 0xcc3320a2, 0x068ae5ca    ; 03cf8: v_wmma_scale16_f32_16x16x128_f8f6f4 v[162:169], v[202:209], v[114:129] /*v[370:385]*/, v[162:169], v[68:69], v[82:83] matrix_a_fmt:MATRIX_FMT_FP4 matrix_a_scale_fmt:MATRIX_SCALE_FMT_E4M3
    dd 0xd4410002, 0x02031e82    ; 03d08: v_cmp_lt_i32_e64 s2, 2, v143 /*v399*/
    dd 0xd4410003, 0x02031e83    ; 03d10: v_cmp_lt_i32_e64 s3, 3, v143 /*v399*/
    dd 0xd4410004, 0x02031e84    ; 03d18: v_cmp_lt_i32_e64 s4, 4, v143 /*v399*/
    dd 0xbf860400    ; 03d20: s_set_vgpr_msb 0x400
    dd 0xbfc60000    ; 03d24: s_wait_dscnt 0x0
    dd 0xbf870005    ; 03d28: s_delay_alu instid0(TRANS32_DEP_1)
    dd 0xcc3a0000, 0x4202a946, 0xcc3320a2, 0x068ac5d2    ; 03d2c: v_wmma_scale16_f32_16x16x128_f8f6f4 v[162:169], v[210:217], v[98:113], v[162:169], v[70:71], v[84:85] matrix_a_fmt:MATRIX_FMT_FP4 matrix_a_scale_fmt:MATRIX_SCALE_FMT_E4M3
    dd 0xbf860004    ; 03d3c: s_set_vgpr_msb 4
    dd 0xd4410005, 0x02031e85    ; 03d40: v_cmp_lt_i32_e64 s5, 5, v143 /*v399*/
    dd 0xd4410006, 0x02031e86    ; 03d48: v_cmp_lt_i32_e64 s6, 6, v143 /*v399*/
    dd 0x8b067e06    ; 03d50: s_and_b32 s6, s6, exec_lo
    dd 0xbf860400    ; 03d54: s_set_vgpr_msb 0x400
    dd 0xbf870005    ; 03d58: s_delay_alu instid0(TRANS32_DEP_1)
    dd 0xcc3a0000, 0x4202ad48, 0xcc3320a2, 0x068ae5da    ; 03d5c: v_wmma_scale16_f32_16x16x128_f8f6f4 v[162:169], v[218:225], v[114:129], v[162:169], v[72:73], v[86:87] matrix_a_fmt:MATRIX_FMT_FP4 matrix_a_scale_fmt:MATRIX_SCALE_FMT_E4M3
    dd 0x8c060607    ; 03d6c: s_or_b32 s6, s7, s6
    dd 0x7e000000    ; 03d70: v_nop
    dd 0x7e000000    ; 03d74: v_nop
    dd 0x7e000000    ; 03d78: v_nop
    dd 0x7e000000    ; 03d7c: v_nop
    dd 0xbf870295    ; 03d80: s_delay_alu instid0(TRANS32_DEP_1) | instskip(NEXT) | instid1(TRANS32_DEP_1)
    dd 0x034544ff, 0xff800000    ; 03d84: v_cndmask_b32_e32 v162, 0xff800000, v162, vcc_lo
    dd 0xd50100a3, 0x000346ff, 0xff800000    ; 03d8c: v_cndmask_b32_e64 v163, 0xff800000, v163, s0
    dd 0xd50100a4, 0x000748ff, 0xff800000    ; 03d98: v_cndmask_b32_e64 v164, 0xff800000, v164, s1
    dd 0xd50100a5, 0x000b4aff, 0xff800000    ; 03da4: v_cndmask_b32_e64 v165, 0xff800000, v165, s2
    dd 0xd50100a6, 0x000f4cff, 0xff800000    ; 03db0: v_cndmask_b32_e64 v166, 0xff800000, v166, s3
    dd 0xd50100a7, 0x00134eff, 0xff800000    ; 03dbc: v_cndmask_b32_e64 v167, 0xff800000, v167, s4
    dd 0xd50100a8, 0x001750ff, 0xff800000    ; 03dc8: v_cndmask_b32_e64 v168, 0xff800000, v168, s5
    dd 0xbf860040    ; 03dd4: s_set_vgpr_msb 64
    dd 0x7f2202ff, 0xff800000    ; 03dd8: v_mov_b32_e32 v145 /*v401*/, 0xff800000
    dd 0xbe802006    ; 03de0: s_and_saveexec_b32 s0, s6
    dd 0xbf864000    ; 03de4: s_set_vgpr_msb 0x4000
    dd 0xbf860040    ; 03de8: s_set_vgpr_msb 64
    dd 0x7f2203a9    ; 03dec: v_mov_b32_e32 v145 /*v401*/, v169
    dd 0xbf864000    ; 03df0: s_set_vgpr_msb 0x4000
    dd 0x8c7e007e    ; 03df4: s_or_b32 exec_lo, exec_lo, s0
    dd 0xbf870009    ; 03df8: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b007e14    ; 03dfc: s_and_b32 s0, s20, exec_lo
    dd 0x980080ff, 0x00000900    ; 03e00: s_cselect_b32 s0, 0x900, 0
    dd 0xbf860004    ; 03e08: s_set_vgpr_msb 4
    dd 0xbf94ffff    ; 03e0c: s_barrier_wait 0xffff
    dd 0x4b531600    ; 03e10: v_add_nc_u32_e32 v169, s0, v139 /*v395*/
    dd 0xd655004e, 0x03ff0400, 0x00022800    ; 03e14: v_add3_u32 v78, s0, v130 /*v386*/, 0x22800
    dd 0xbf860400    ; 03e20: s_set_vgpr_msb 0x400
    dd 0xbf870002    ; 03e24: s_delay_alu instid0(VALU_DEP_2)
    dd 0x395552ff, 0x00022000    ; 03e28: v_or_b32_e32 v170, 0x22000, v169
    dd 0x4b5752ff, 0x00022200    ; 03e30: v_add_nc_u32_e32 v171, 0x22200, v169
    dd 0x395952ff, 0x00022400    ; 03e38: v_or_b32_e32 v172, 0x22400, v169
    dd 0x4b5352ff, 0x00022600    ; 03e40: v_add_nc_u32_e32 v169, 0x22600, v169
    dd 0xbf880f9f    ; 03e48: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc0000, 0x4e00004e    ; 03e4c: ds_load_b128 v[78:81], v78
    dd 0xdbfc0000, 0xb20000aa    ; 03e54: ds_load_b128 v[178:181], v170
    dd 0xdbfc0000, 0xb60000ab    ; 03e5c: ds_load_b128 v[182:185], v171
    dd 0xbf88ff83    ; 03e64: s_wait_alu depctr_vm_vsrc(0)
    dd 0xdbfc0000, 0xaa0000ac    ; 03e68: ds_load_b128 v[170:173], v172
    dd 0xdbfc0000, 0xae0000a9    ; 03e70: ds_load_b128 v[174:177], v169
    dd 0xbf860040    ; 03e78: s_set_vgpr_msb 64
    dd 0x4a4cba26    ; 03e7c: v_add_nc_u32_e32 v38 /*v294*/, s38, v93
    dd 0xbfc60004    ; 03e80: s_wait_dscnt 0x4
    dd 0xbf88ff83    ; 03e84: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf864000    ; 03e88: s_set_vgpr_msb 0x4000
    dd 0xd62a00a9, 0x05429f4e    ; 03e8c: v_max3_num_f32 v169, v78, v79, v80
    dd 0xbf881f9f    ; 03e94: s_wait_alu depctr_va_vdst(1)
    dd 0xbf860041    ; 03e98: s_set_vgpr_msb 0x41
    dd 0xdbf00000, 0x5a000026    ; 03e9c: ds_load_tr16_b128 v[90:93] /*v[346:349]*/, v38 /*v294*/
    dd 0xdbf00010, 0x52000026    ; 03ea4: ds_load_tr16_b128 v[82:85] /*v[338:341]*/, v38 /*v294*/ offset:16
    dd 0xdbf00020, 0x4a000026    ; 03eac: ds_load_tr16_b128 v[74:77] /*v[330:333]*/, v38 /*v294*/ offset:32
    dd 0xdbf00030, 0x42000026    ; 03eb4: ds_load_tr16_b128 v[66:69] /*v[322:325]*/, v38 /*v294*/ offset:48
    dd 0xdbf01100, 0x5e000026    ; 03ebc: ds_load_tr16_b128 v[94:97] /*v[350:353]*/, v38 /*v294*/ offset:4352
    dd 0xdbf01110, 0x56000026    ; 03ec4: ds_load_tr16_b128 v[86:89] /*v[342:345]*/, v38 /*v294*/ offset:4368
    dd 0xdbf01120, 0x4e000026    ; 03ecc: ds_load_tr16_b128 v[78:81] /*v[334:337]*/, v38 /*v294*/ offset:4384
    dd 0xdbf01130, 0x46000026    ; 03ed4: ds_load_tr16_b128 v[70:73] /*v[326:329]*/, v38 /*v294*/ offset:4400
    dd 0xdbf00040, 0x3a000026    ; 03edc: ds_load_tr16_b128 v[58:61] /*v[314:317]*/, v38 /*v294*/ offset:64
    dd 0xdbf01140, 0x3e000026    ; 03ee4: ds_load_tr16_b128 v[62:65] /*v[318:321]*/, v38 /*v294*/ offset:4416
    dd 0xdbf00050, 0x32000026    ; 03eec: ds_load_tr16_b128 v[50:53] /*v[306:309]*/, v38 /*v294*/ offset:80
    dd 0xdbf01150, 0x36000026    ; 03ef4: ds_load_tr16_b128 v[54:57] /*v[310:313]*/, v38 /*v294*/ offset:4432
    dd 0xdbf00060, 0x2a000026    ; 03efc: ds_load_tr16_b128 v[42:45] /*v[298:301]*/, v38 /*v294*/ offset:96
    dd 0xdbf01160, 0x2e000026    ; 03f04: ds_load_tr16_b128 v[46:49] /*v[302:305]*/, v38 /*v294*/ offset:4448
    dd 0xbf864101    ; 03f0c: s_set_vgpr_msb 0x4101
    dd 0xdbf00070, 0xba000026    ; 03f10: ds_load_tr16_b128 v[186:189], v38 /*v294*/ offset:112
    dd 0xdbf01170, 0xbe000026    ; 03f18: ds_load_tr16_b128 v[190:193], v38 /*v294*/ offset:4464
    dd 0xdbf02200, 0xe2000026    ; 03f20: ds_load_tr16_b128 v[226:229], v38 /*v294*/ offset:8704
    dd 0xdbf03300, 0xe6000026    ; 03f28: ds_load_tr16_b128 v[230:233], v38 /*v294*/ offset:13056
    dd 0xdbf02210, 0xea000026    ; 03f30: ds_load_tr16_b128 v[234:237], v38 /*v294*/ offset:8720
    dd 0xdbf03310, 0xee000026    ; 03f38: ds_load_tr16_b128 v[238:241], v38 /*v294*/ offset:13072
    dd 0xdbf02220, 0xf2000026    ; 03f40: ds_load_tr16_b128 v[242:245], v38 /*v294*/ offset:8736
    dd 0xdbf03320, 0xf6000026    ; 03f48: ds_load_tr16_b128 v[246:249], v38 /*v294*/ offset:13088
    dd 0xbf860141    ; 03f50: s_set_vgpr_msb 0x141
    dd 0xdbf02230, 0x02000026    ; 03f54: ds_load_tr16_b128 v[2:5] /*v[258:261]*/, v38 /*v294*/ offset:8752
    dd 0xdbf03330, 0x06000026    ; 03f5c: ds_load_tr16_b128 v[6:9] /*v[262:265]*/, v38 /*v294*/ offset:13104
    dd 0xdbf02240, 0x0a000026    ; 03f64: ds_load_tr16_b128 v[10:13] /*v[266:269]*/, v38 /*v294*/ offset:8768
    dd 0xdbf03340, 0x0e000026    ; 03f6c: ds_load_tr16_b128 v[14:17] /*v[270:273]*/, v38 /*v294*/ offset:13120
    dd 0xdbf02250, 0x12000026    ; 03f74: ds_load_tr16_b128 v[18:21] /*v[274:277]*/, v38 /*v294*/ offset:8784
    dd 0xdbf03350, 0x16000026    ; 03f7c: ds_load_tr16_b128 v[22:25] /*v[278:281]*/, v38 /*v294*/ offset:13136
    dd 0xdbf02260, 0x1a000026    ; 03f84: ds_load_tr16_b128 v[26:29] /*v[282:285]*/, v38 /*v294*/ offset:8800
    dd 0xdbf03360, 0x1e000026    ; 03f8c: ds_load_tr16_b128 v[30:33] /*v[286:289]*/, v38 /*v294*/ offset:13152
    dd 0xdbf02270, 0x22000026    ; 03f94: ds_load_tr16_b128 v[34:37] /*v[290:293]*/, v38 /*v294*/ offset:8816
    dd 0xbf88ff83    ; 03f9c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xdbf03370, 0x26000026    ; 03fa0: ds_load_tr16_b128 v[38:41] /*v[294:297]*/, v38 /*v294*/ offset:13168
    dd 0xbf864100    ; 03fa8: s_set_vgpr_msb 0x4100
    dd 0x2d52a3a9    ; 03fac: v_max_num_f32_e32 v169, v169, v81
    dd 0xbf860004    ; 03fb0: s_set_vgpr_msb 4
    dd 0xbf870001    ; 03fb4: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7c3b0da9    ; 03fb8: v_cmp_neq_f32_e32 vcc_lo, v169, v134 /*v390*/
    dd 0xbf860400    ; 03fbc: s_set_vgpr_msb 0x400
    dd 0xbfa3010b    ; 03fc0: s_cbranch_vccz 267
    dd 0xbe8000ff, 0xffff0000    ; 03fc4: s_mov_b32 s0, 0xffff0000
    dd 0xbf860040    ; 03fcc: s_set_vgpr_msb 64
    dd 0xbfc60023    ; 03fd0: s_wait_dscnt 0x23
    dd 0xcf15214e, 0x00a90000, 0x9340b296    ; 03fd4: v_dual_sub_f32 v150 /*v406*/, v78, v169 :: v_dual_bitop2_b32 v147 /*v403*/, s0, v178 bitop3:0x40
    dd 0xbf864000    ; 03fe0: s_set_vgpr_msb 0x4000
    dd 0x089f534f    ; 03fe4: v_sub_f32_e32 v79, v79, v169
    dd 0xbe8000ff, 0xffff0000    ; 03fe8: s_mov_b32 s0, 0xffff0000
    dd 0xbf860040    ; 03ff0: s_set_vgpr_msb 64
    dd 0xcf452090, 0x00b20000, 0x9540b392    ; 03ff4: v_dual_lshlrev_b32 v146 /*v402*/, 16, v178 :: v_dual_bitop2_b32 v149 /*v405*/, s0, v179 bitop3:0x40
    dd 0xbe8000ff, 0xffff0000    ; 04000: s_mov_b32 s0, 0xffff0000
    dd 0xbf870009    ; 04008: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf452090, 0x00b30000, 0x9740b494    ; 0400c: v_dual_lshlrev_b32 v148 /*v404*/, 16, v179 :: v_dual_bitop2_b32 v151 /*v407*/, s0, v180 bitop3:0x40
    dd 0xbf864001    ; 04018: s_set_vgpr_msb 0x4001
    dd 0x7f644b96    ; 0401c: v_exp_f32_e32 v178, v150 /*v406*/
    dd 0xbe8000ff, 0xffff0000    ; 04020: s_mov_b32 s0, 0xffff0000
    dd 0xbf860140    ; 04028: s_set_vgpr_msb 0x140
    dd 0xcf452090, 0x00b40000, 0x9940b596    ; 0402c: v_dual_lshlrev_b32 v150 /*v406*/, 16, v180 :: v_dual_bitop2_b32 v153 /*v409*/, s0, v181 bitop3:0x40
    dd 0xbe8000ff, 0xffff0000    ; 04038: s_mov_b32 s0, 0xffff0000
    dd 0xbfc60022    ; 04040: s_wait_dscnt 0x22
    dd 0xcf452090, 0x00b50000, 0x9b40b798    ; 04044: v_dual_lshlrev_b32 v152 /*v408*/, 16, v181 :: v_dual_bitop2_b32 v155 /*v411*/, s0, v183 bitop3:0x40
    dd 0xbe8000ff, 0xffff0000    ; 04050: s_mov_b32 s0, 0xffff0000
    dd 0xbf864000    ; 04058: s_set_vgpr_msb 0x4000
    dd 0xcf452090, 0x00b60000, 0xb540b6b4    ; 0405c: v_dual_lshlrev_b32 v180, 16, v182 :: v_dual_bitop2_b32 v181, s0, v182 bitop3:0x40
    dd 0x7f6c4b4f    ; 04068: v_exp_f32_e32 v182, v79
    dd 0x7e000000    ; 0406c: v_nop
    dd 0x089f5350    ; 04070: v_sub_f32_e32 v79, v80, v169
    dd 0xbf860041    ; 04074: s_set_vgpr_msb 0x41
    dd 0xcf145186, 0x00a90190, 0x9000a986    ; 04078: v_dual_sub_f32 v134 /*v390*/, v134 /*v390*/, v169 :: v_dual_sub_f32 v144 /*v400*/, v144 /*v400*/, v169
    dd 0xbe8000ff, 0xffff0000    ; 04084: s_mov_b32 s0, 0xffff0000
    dd 0xbf870009    ; 0408c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf452090, 0x00b70000, 0x9d40b89a    ; 04090: v_dual_lshlrev_b32 v154 /*v410*/, 16, v183 :: v_dual_bitop2_b32 v157 /*v413*/, s0, v184 bitop3:0x40
    dd 0xbf864100    ; 0409c: s_set_vgpr_msb 0x4100
    dd 0x7ea04b4f    ; 040a0: v_exp_f32_e32 v80, v79
    dd 0x7e000000    ; 040a4: v_nop
    dd 0x089f5351    ; 040a8: v_sub_f32_e32 v79, v81, v169
    dd 0xbf860001    ; 040ac: s_set_vgpr_msb 1
    dd 0x7e9c4b86    ; 040b0: v_exp_f32_e32 v78, v134 /*v390*/
    dd 0xbe8000ff, 0xffff0000    ; 040b4: s_mov_b32 s0, 0xffff0000
    dd 0xbf860140    ; 040bc: s_set_vgpr_msb 0x140
    dd 0xcf452090, 0x00b80000, 0x9f40b99c    ; 040c0: v_dual_lshlrev_b32 v156 /*v412*/, 16, v184 :: v_dual_bitop2_b32 v159 /*v415*/, s0, v185 bitop3:0x40
    dd 0xbe8000ff, 0xffff0000    ; 040cc: s_mov_b32 s0, 0xffff0000
    dd 0xbfc60021    ; 040d4: s_wait_dscnt 0x21
    dd 0xcf452090, 0x00b90000, 0xa140ab9e    ; 040d8: v_dual_lshlrev_b32 v158 /*v414*/, 16, v185 :: v_dual_bitop2_b32 v161 /*v417*/, s0, v171 bitop3:0x40
    dd 0xbe8000ff, 0xffff0000    ; 040e4: s_mov_b32 s0, 0xffff0000
    dd 0xbf864000    ; 040ec: s_set_vgpr_msb 0x4000
    dd 0xcf452090, 0x00aa0000, 0xb940aab8    ; 040f0: v_dual_lshlrev_b32 v184, 16, v170 :: v_dual_bitop2_b32 v185, s0, v170 bitop3:0x40
    dd 0xbe8000ff, 0xffff0000    ; 040fc: s_mov_b32 s0, 0xffff0000
    dd 0xbf860040    ; 04104: s_set_vgpr_msb 64
    dd 0xcf452090, 0x00ab0000, 0xa340ada0    ; 04108: v_dual_lshlrev_b32 v160 /*v416*/, 16, v171 :: v_dual_bitop2_b32 v163 /*v419*/, s0, v173 bitop3:0x40
    dd 0xbe8000ff, 0xffff0000    ; 04114: s_mov_b32 s0, 0xffff0000
    dd 0xbf864000    ; 0411c: s_set_vgpr_msb 0x4000
    dd 0xcf452090, 0x00ac0000, 0xab40acaa    ; 04120: v_dual_lshlrev_b32 v170, 16, v172 :: v_dual_bitop2_b32 v171, s0, v172 bitop3:0x40
    dd 0xbe8000ff, 0xffff0000    ; 0412c: s_mov_b32 s0, 0xffff0000
    dd 0xbf860040    ; 04134: s_set_vgpr_msb 64
    dd 0xbfc60020    ; 04138: s_wait_dscnt 0x20
    dd 0xcf452090, 0x00ad0000, 0xa540afa2    ; 0413c: v_dual_lshlrev_b32 v162 /*v418*/, 16, v173 :: v_dual_bitop2_b32 v165 /*v421*/, s0, v175 bitop3:0x40
    dd 0xbe8000ff, 0xffff0000    ; 04148: s_mov_b32 s0, 0xffff0000
    dd 0xbf864000    ; 04150: s_set_vgpr_msb 0x4000
    dd 0xcf452090, 0x00ae0000, 0xad40aeac    ; 04154: v_dual_lshlrev_b32 v172, 16, v174 :: v_dual_bitop2_b32 v173, s0, v174 bitop3:0x40
    dd 0x7f5c4b4f    ; 04160: v_exp_f32_e32 v174, v79
    dd 0xbe8000ff, 0xffff0000    ; 04164: s_mov_b32 s0, 0xffff0000
    dd 0xbf860041    ; 0416c: s_set_vgpr_msb 0x41
    dd 0xcf452090, 0x00af0000, 0xa740b0a4    ; 04170: v_dual_lshlrev_b32 v164 /*v420*/, 16, v175 :: v_dual_bitop2_b32 v167 /*v423*/, s0, v176 bitop3:0x40
    dd 0xbe8000ff, 0xffff0000    ; 0417c: s_mov_b32 s0, 0xffff0000
    dd 0xbf870009    ; 04184: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf452090, 0x00b00000, 0xa940b1a6    ; 04188: v_dual_lshlrev_b32 v166 /*v422*/, 16, v176 :: v_dual_bitop2_b32 v169 /*v425*/, s0, v177 bitop3:0x40
    dd 0xc8e29d83, 0x83a96290    ; 04194: v_dual_mul_f32 v131 /*v387*/, v131 /*v387*/, v78 :: v_dual_lshlrev_b32 v168 /*v424*/, 16, v177
    dd 0x7f0c4b90    ; 0419c: v_exp_f32_e32 v134 /*v390*/, v144 /*v400*/
    dd 0xbf864100    ; 041a0: s_set_vgpr_msb 0x4100
    dd 0xcc284040, 0x0a029d40    ; 041a4: v_pk_mul_f32 v[64:65], v[64:65], v[78:79] op_sel_hi:[1,0]
    dd 0xcc28403e, 0x0a029d3e    ; 041ac: v_pk_mul_f32 v[62:63], v[62:63], v[78:79] op_sel_hi:[1,0]
    dd 0xcc28403c, 0x0a029d3c    ; 041b4: v_pk_mul_f32 v[60:61], v[60:61], v[78:79] op_sel_hi:[1,0]
    dd 0xcc28403a, 0x0a029d3a    ; 041bc: v_pk_mul_f32 v[58:59], v[58:59], v[78:79] op_sel_hi:[1,0]
    dd 0xcc284038, 0x0a029d38    ; 041c4: v_pk_mul_f32 v[56:57], v[56:57], v[78:79] op_sel_hi:[1,0]
    dd 0xcc284036, 0x0a029d36    ; 041cc: v_pk_mul_f32 v[54:55], v[54:55], v[78:79] op_sel_hi:[1,0]
    dd 0xcc284034, 0x0a029d34    ; 041d4: v_pk_mul_f32 v[52:53], v[52:53], v[78:79] op_sel_hi:[1,0]
    dd 0xcc284032, 0x0a029d32    ; 041dc: v_pk_mul_f32 v[50:51], v[50:51], v[78:79] op_sel_hi:[1,0]
    dd 0xcc284030, 0x0a029d30    ; 041e4: v_pk_mul_f32 v[48:49], v[48:49], v[78:79] op_sel_hi:[1,0]
    dd 0xcc28402e, 0x0a029d2e    ; 041ec: v_pk_mul_f32 v[46:47], v[46:47], v[78:79] op_sel_hi:[1,0]
    dd 0xcc28402c, 0x0a029d2c    ; 041f4: v_pk_mul_f32 v[44:45], v[44:45], v[78:79] op_sel_hi:[1,0]
    dd 0xcc28402a, 0x0a029d2a    ; 041fc: v_pk_mul_f32 v[42:43], v[42:43], v[78:79] op_sel_hi:[1,0]
    dd 0xcc284028, 0x0a029d28    ; 04204: v_pk_mul_f32 v[40:41], v[40:41], v[78:79] op_sel_hi:[1,0]
    dd 0xcc284026, 0x0a029d26    ; 0420c: v_pk_mul_f32 v[38:39], v[38:39], v[78:79] op_sel_hi:[1,0]
    dd 0xcc284024, 0x0a029d24    ; 04214: v_pk_mul_f32 v[36:37], v[36:37], v[78:79] op_sel_hi:[1,0]
    dd 0xcc284022, 0x0a029d22    ; 0421c: v_pk_mul_f32 v[34:35], v[34:35], v[78:79] op_sel_hi:[1,0]
    dd 0xcc284020, 0x0a029d20    ; 04224: v_pk_mul_f32 v[32:33], v[32:33], v[78:79] op_sel_hi:[1,0]
    dd 0xcc28401e, 0x0a029d1e    ; 0422c: v_pk_mul_f32 v[30:31], v[30:31], v[78:79] op_sel_hi:[1,0]
    dd 0xcc28401c, 0x0a029d1c    ; 04234: v_pk_mul_f32 v[28:29], v[28:29], v[78:79] op_sel_hi:[1,0]
    dd 0xcc28401a, 0x0a029d1a    ; 0423c: v_pk_mul_f32 v[26:27], v[26:27], v[78:79] op_sel_hi:[1,0]
    dd 0xcc284018, 0x0a029d18    ; 04244: v_pk_mul_f32 v[24:25], v[24:25], v[78:79] op_sel_hi:[1,0]
    dd 0xcc284016, 0x0a029d16    ; 0424c: v_pk_mul_f32 v[22:23], v[22:23], v[78:79] op_sel_hi:[1,0]
    dd 0xcc284014, 0x0a029d14    ; 04254: v_pk_mul_f32 v[20:21], v[20:21], v[78:79] op_sel_hi:[1,0]
    dd 0xcc284012, 0x0a029d12    ; 0425c: v_pk_mul_f32 v[18:19], v[18:19], v[78:79] op_sel_hi:[1,0]
    dd 0xcc284010, 0x0a029d10    ; 04264: v_pk_mul_f32 v[16:17], v[16:17], v[78:79] op_sel_hi:[1,0]
    dd 0xcc28400e, 0x0a029d0e    ; 0426c: v_pk_mul_f32 v[14:15], v[14:15], v[78:79] op_sel_hi:[1,0]
    dd 0xcc28400c, 0x0a029d0c    ; 04274: v_pk_mul_f32 v[12:13], v[12:13], v[78:79] op_sel_hi:[1,0]
    dd 0xcc28400a, 0x0a029d0a    ; 0427c: v_pk_mul_f32 v[10:11], v[10:11], v[78:79] op_sel_hi:[1,0]
    dd 0xcc284008, 0x0a029d08    ; 04284: v_pk_mul_f32 v[8:9], v[8:9], v[78:79] op_sel_hi:[1,0]
    dd 0xcc284006, 0x0a029d06    ; 0428c: v_pk_mul_f32 v[6:7], v[6:7], v[78:79] op_sel_hi:[1,0]
    dd 0xcc284004, 0x0a029d04    ; 04294: v_pk_mul_f32 v[4:5], v[4:5], v[78:79] op_sel_hi:[1,0]
    dd 0xcc284002, 0x0a029d02    ; 0429c: v_pk_mul_f32 v[2:3], v[2:3], v[78:79] op_sel_hi:[1,0]
    dd 0xbf860004    ; 042a4: s_set_vgpr_msb 4
    dd 0xcc28404e, 0x120325b2    ; 042a8: v_pk_mul_f32 v[78:79], v[178:179], v[146:147] /*v[402:403]*/ op_sel_hi:[0,1]
    dd 0xcc2840b0, 0x120329b2    ; 042b0: v_pk_mul_f32 v[176:177], v[178:179], v[148:149] /*v[404:405]*/ op_sel_hi:[0,1]
    dd 0xbf860444    ; 042b8: s_set_vgpr_msb 0x444
    dd 0xcc284092, 0x12032db2    ; 042bc: v_pk_mul_f32 v[146:147] /*v[402:403]*/, v[178:179], v[150:151] /*v[406:407]*/ op_sel_hi:[0,1]
    dd 0xcc284094, 0x120331b2    ; 042c4: v_pk_mul_f32 v[148:149] /*v[404:405]*/, v[178:179], v[152:153] /*v[408:409]*/ op_sel_hi:[0,1]
    dd 0xbf864440    ; 042cc: s_set_vgpr_msb 0x4440
    dd 0xcc284096, 0x120369b6    ; 042d0: v_pk_mul_f32 v[150:151] /*v[406:407]*/, v[182:183], v[180:181] op_sel_hi:[0,1]
    dd 0xbf864044    ; 042d8: s_set_vgpr_msb 0x4044
    dd 0xcc284098, 0x120335b6    ; 042dc: v_pk_mul_f32 v[152:153] /*v[408:409]*/, v[182:183], v[154:155] /*v[410:411]*/ op_sel_hi:[0,1]
    dd 0xcc28409a, 0x120339b6    ; 042e4: v_pk_mul_f32 v[154:155] /*v[410:411]*/, v[182:183], v[156:157] /*v[412:413]*/ op_sel_hi:[0,1]
    dd 0xcc28409c, 0x12033db6    ; 042ec: v_pk_mul_f32 v[156:157] /*v[412:413]*/, v[182:183], v[158:159] /*v[414:415]*/ op_sel_hi:[0,1]
    dd 0xbf864440    ; 042f4: s_set_vgpr_msb 0x4440
    dd 0xcc28409e, 0x12037150    ; 042f8: v_pk_mul_f32 v[158:159] /*v[414:415]*/, v[80:81], v[184:185] op_sel_hi:[0,1]
    dd 0xbf864044    ; 04300: s_set_vgpr_msb 0x4044
    dd 0xcc2840a0, 0x12034150    ; 04304: v_pk_mul_f32 v[160:161] /*v[416:417]*/, v[80:81], v[160:161] /*v[416:417]*/ op_sel_hi:[0,1]
    dd 0xbf864440    ; 0430c: s_set_vgpr_msb 0x4440
    dd 0xcc2840aa, 0x12035550    ; 04310: v_pk_mul_f32 v[170:171] /*v[426:427]*/, v[80:81], v[170:171] op_sel_hi:[0,1]
    dd 0xbf864004    ; 04318: s_set_vgpr_msb 0x4004
    dd 0xcc284050, 0x12034550    ; 0431c: v_pk_mul_f32 v[80:81], v[80:81], v[162:163] /*v[418:419]*/ op_sel_hi:[0,1]
    dd 0xbf860440    ; 04324: s_set_vgpr_msb 0x440
    dd 0xcc2840a2, 0x120359ae    ; 04328: v_pk_mul_f32 v[162:163] /*v[418:419]*/, v[174:175], v[172:173] op_sel_hi:[0,1]
    dd 0xbf864044    ; 04330: s_set_vgpr_msb 0x4044
    dd 0xcc2840a4, 0x120349ae    ; 04334: v_pk_mul_f32 v[164:165] /*v[420:421]*/, v[174:175], v[164:165] /*v[420:421]*/ op_sel_hi:[0,1]
    dd 0xcc2840a6, 0x12034dae    ; 0433c: v_pk_mul_f32 v[166:167] /*v[422:423]*/, v[174:175], v[166:167] /*v[422:423]*/ op_sel_hi:[0,1]
    dd 0xcc2840a8, 0x120351ae    ; 04344: v_pk_mul_f32 v[168:169] /*v[424:425]*/, v[174:175], v[168:169] /*v[424:425]*/ op_sel_hi:[0,1]
    dd 0xbf864445    ; 0434c: s_set_vgpr_msb 0x4445
    dd 0x110b0d85    ; 04350: v_mul_f32_e32 v133 /*v389*/, v133 /*v389*/, v134 /*v390*/
    dd 0xbf864500    ; 04354: s_set_vgpr_msb 0x4500
    dd 0xd76d00b2, 0x02029f4e    ; 04358: v_cvt_pk_bf16_f32 v178, v78, v79
    dd 0xd76d00b3, 0x020363b0    ; 04360: v_cvt_pk_bf16_f32 v179, v176, v177
    dd 0xbf860005    ; 04368: s_set_vgpr_msb 5
    dd 0xd76d00b4, 0x02032792    ; 0436c: v_cvt_pk_bf16_f32 v180, v146 /*v402*/, v147 /*v403*/
    dd 0xd76d00b5, 0x02032b94    ; 04374: v_cvt_pk_bf16_f32 v181, v148 /*v404*/, v149 /*v405*/
    dd 0xd76d00b6, 0x02032f96    ; 0437c: v_cvt_pk_bf16_f32 v182, v150 /*v406*/, v151 /*v407*/
    dd 0xd76d00b7, 0x02033398    ; 04384: v_cvt_pk_bf16_f32 v183, v152 /*v408*/, v153 /*v409*/
    dd 0xd76d00b8, 0x0203379a    ; 0438c: v_cvt_pk_bf16_f32 v184, v154 /*v410*/, v155 /*v411*/
    dd 0xd76d00b9, 0x02033b9c    ; 04394: v_cvt_pk_bf16_f32 v185, v156 /*v412*/, v157 /*v413*/
    dd 0xd76d00aa, 0x02033f9e    ; 0439c: v_cvt_pk_bf16_f32 v170, v158 /*v414*/, v159 /*v415*/
    dd 0xd76d00ab, 0x020343a0    ; 043a4: v_cvt_pk_bf16_f32 v171, v160 /*v416*/, v161 /*v417*/
    dd 0xd76d00ac, 0x020357aa    ; 043ac: v_cvt_pk_bf16_f32 v172, v170 /*v426*/, v171 /*v427*/
    dd 0xbf860500    ; 043b4: s_set_vgpr_msb 0x500
    dd 0xd76d00ad, 0x0202a350    ; 043b8: v_cvt_pk_bf16_f32 v173, v80, v81
    dd 0xbf860005    ; 043c0: s_set_vgpr_msb 5
    dd 0xd76d00ae, 0x020347a2    ; 043c4: v_cvt_pk_bf16_f32 v174, v162 /*v418*/, v163 /*v419*/
    dd 0xd76d00af, 0x02034ba4    ; 043cc: v_cvt_pk_bf16_f32 v175, v164 /*v420*/, v165 /*v421*/
    dd 0xd76d00b0, 0x02034fa6    ; 043d4: v_cvt_pk_bf16_f32 v176, v166 /*v422*/, v167 /*v423*/
    dd 0xd76d00b1, 0x020353a8    ; 043dc: v_cvt_pk_bf16_f32 v177, v168 /*v424*/, v169 /*v425*/
    dd 0xbf860540    ; 043e4: s_set_vgpr_msb 0x540
    dd 0x7f0c03a9    ; 043e8: v_mov_b32_e32 v134 /*v390*/, v169
    dd 0xbf864000    ; 043ec: s_set_vgpr_msb 0x4000
    dd 0xbf860001    ; 043f0: s_set_vgpr_msb 1
    dd 0xbfc6001b    ; 043f4: s_wait_dscnt 0x1b
    dd 0xcc620002, 0x1c0b655a    ; 043f8: v_wmma_f32_16x16x32_bf16 v[2:9], v[90:97] /*v[346:353]*/, v[178:185], v[2:9]
    dd 0xbfc60000    ; 04400: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 04404: s_barrier_signal -1
    dd 0xcc62000a, 0x1c2b6552    ; 04408: v_wmma_f32_16x16x32_bf16 v[10:17], v[82:89] /*v[338:345]*/, v[178:185], v[10:17]
    dd 0xcc620012, 0x1c4b654a    ; 04410: v_wmma_f32_16x16x32_bf16 v[18:25], v[74:81] /*v[330:337]*/, v[178:185], v[18:25]
    dd 0xcc62001a, 0x1c6b6542    ; 04418: v_wmma_f32_16x16x32_bf16 v[26:33], v[66:73] /*v[322:329]*/, v[178:185], v[26:33]
    dd 0xcc620022, 0x1c8b653a    ; 04420: v_wmma_f32_16x16x32_bf16 v[34:41], v[58:65] /*v[314:321]*/, v[178:185], v[34:41]
    dd 0xcc62002a, 0x1cab6532    ; 04428: v_wmma_f32_16x16x32_bf16 v[42:49], v[50:57] /*v[306:313]*/, v[178:185], v[42:49]
    dd 0xcc620032, 0x1ccb652a    ; 04430: v_wmma_f32_16x16x32_bf16 v[50:57], v[42:49] /*v[298:305]*/, v[178:185], v[50:57]
    dd 0xbf860100    ; 04438: s_set_vgpr_msb 0x100
    dd 0xcc62003a, 0x1ceb65ba    ; 0443c: v_wmma_f32_16x16x32_bf16 v[58:65], v[186:193], v[178:185], v[58:65]
    dd 0xcc620002, 0x1c0b55e2    ; 04444: v_wmma_f32_16x16x32_bf16 v[2:9], v[226:233], v[170:177], v[2:9]
    dd 0xcc62000a, 0x1c2b55ea    ; 0444c: v_wmma_f32_16x16x32_bf16 v[10:17], v[234:241], v[170:177], v[10:17]
    dd 0xcc620012, 0x1c4b55f2    ; 04454: v_wmma_f32_16x16x32_bf16 v[18:25], v[242:249], v[170:177], v[18:25]
    dd 0xbf860001    ; 0445c: s_set_vgpr_msb 1
    dd 0xcc62001a, 0x1c6b5502    ; 04460: v_wmma_f32_16x16x32_bf16 v[26:33], v[2:9] /*v[258:265]*/, v[170:177], v[26:33]
    dd 0xcc620022, 0x1c8b550a    ; 04468: v_wmma_f32_16x16x32_bf16 v[34:41], v[10:17] /*v[266:273]*/, v[170:177], v[34:41]
    dd 0xcc62002a, 0x1cab5512    ; 04470: v_wmma_f32_16x16x32_bf16 v[42:49], v[18:25] /*v[274:281]*/, v[170:177], v[42:49]
    dd 0xcc620032, 0x1ccb551a    ; 04478: v_wmma_f32_16x16x32_bf16 v[50:57], v[26:33] /*v[282:289]*/, v[170:177], v[50:57]
    dd 0xcc62003a, 0x1ceb5522    ; 04480: v_wmma_f32_16x16x32_bf16 v[58:65], v[34:41] /*v[290:297]*/, v[170:177], v[58:65]
    dd 0xbf860100    ; 04488: s_set_vgpr_msb 0x100
    dd 0xd62a00a9, 0x069347a2    ; 0448c: v_max3_num_f32 v169, v162, v163, v164
    dd 0x7e000000    ; 04494: v_nop
    dd 0x7e000000    ; 04498: v_nop
    dd 0x7e000000    ; 0449c: v_nop
    dd 0xd62a00aa, 0x06a34fa6    ; 044a0: v_max3_num_f32 v170, v166, v167, v168
    dd 0xbe8100c1    ; 044a8: s_mov_b32 s1, -1
    dd 0x2d534ba9    ; 044ac: v_max_num_f32_e32 v169, v169, v165
    dd 0xbf860004    ; 044b0: s_set_vgpr_msb 4
    dd 0xbf870002    ; 044b4: s_delay_alu instid0(VALU_DEP_2)
    dd 0x2d5523aa    ; 044b8: v_max_num_f32_e32 v170, v170, v145 /*v401*/
    dd 0xbf860410    ; 044bc: s_set_vgpr_msb 0x410
    dd 0xbf870091    ; 044c0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd62a00a9, 0x03ff55a9, 0xff7fffff    ; 044c4: v_max3_num_f32 v169, v169, v170, 0xff7fffff
    dd 0xd67300aa, 0x028121a9    ; 044d0: v_permlane_xor_b32 v170, v169, 16, 32
    dd 0xbf870091    ; 044d8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2d5355a9    ; 044dc: v_max_num_f32_e32 v169, v169, v170
    dd 0xcf0d3024, 0x00a94024, 0xa986a9aa    ; 044e0: v_dual_mul_f32 v170, s36, v169 :: v_dual_fma_f32 v169, s36, v169, -v134 /*v390*/
    dd 0xbf861001    ; 044ec: s_set_vgpr_msb 0x1001
    dd 0xbf870111    ; 044f0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x2d555586    ; 044f4: v_max_num_f32_e32 v170, v134 /*v390*/, v170
    dd 0x7c2d52ff, 0x41000000    ; 044f8: v_cmp_ge_f32_e32 vcc_lo, 0x41000000, v169
    dd 0xbf067e6a    ; 04500: s_cmp_eq_u32 vcc_lo, exec_lo
    dd 0x986a80c1    ; 04504: s_cselect_b32 vcc_lo, -1, 0
    dd 0x8b00137e    ; 04508: s_and_b32 s0, exec_lo, s19
    dd 0xbf860144    ; 0450c: s_set_vgpr_msb 0x144
    dd 0x03210daa    ; 04510: v_cndmask_b32_e32 v144 /*v400*/, v170, v134 /*v390*/, vcc_lo
    dd 0xbeea0000    ; 04514: s_mov_b32 vcc_lo, s0
    dd 0xbf864410    ; 04518: s_set_vgpr_msb 0x4410
    dd 0xbf870001    ; 0451c: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd61300a2, 0x864049a2    ; 04520: v_fma_f32 v162, v162, s36, -v144 /*v400*/
    dd 0xd61300a3, 0x864049a3    ; 04528: v_fma_f32 v163, v163, s36, -v144 /*v400*/
    dd 0xd61300a4, 0x864049a4    ; 04530: v_fma_f32 v164, v164, s36, -v144 /*v400*/
    dd 0xd61300a5, 0x864049a5    ; 04538: v_fma_f32 v165, v165, s36, -v144 /*v400*/
    dd 0xd61300a6, 0x864049a6    ; 04540: v_fma_f32 v166, v166, s36, -v144 /*v400*/
    dd 0x7f804ba2    ; 04548: v_exp_f32_e32 v192, v162
    dd 0x7e000000    ; 0454c: v_nop
    dd 0xd61300a2, 0x864049a7    ; 04550: v_fma_f32 v162, v167, s36, -v144 /*v400*/
    dd 0x7f824ba3    ; 04558: v_exp_f32_e32 v193, v163
    dd 0x7e000000    ; 0455c: v_nop
    dd 0xd61300a3, 0x864049a8    ; 04560: v_fma_f32 v163, v168, s36, -v144 /*v400*/
    dd 0xbf861040    ; 04568: s_set_vgpr_msb 0x1040
    dd 0x7ea44ba4    ; 0456c: v_exp_f32_e32 v82 /*v338*/, v164
    dd 0x7e000000    ; 04570: v_nop
    dd 0xbf864011    ; 04574: s_set_vgpr_msb 0x4011
    dd 0xd61300a4, 0x86404991    ; 04578: v_fma_f32 v164, v145 /*v401*/, s36, -v144 /*v400*/
    dd 0xbf861140    ; 04580: s_set_vgpr_msb 0x1140
    dd 0x7ea64ba5    ; 04584: v_exp_f32_e32 v83 /*v339*/, v165
    dd 0x7ea84ba6    ; 04588: v_exp_f32_e32 v84 /*v340*/, v166
    dd 0x7eaa4ba2    ; 0458c: v_exp_f32_e32 v85 /*v341*/, v162
    dd 0x7e000000    ; 04590: v_nop
    dd 0xbf864000    ; 04594: s_set_vgpr_msb 0x4000
    dd 0x074583c0    ; 04598: v_add_f32_e32 v162, v192, v193
    dd 0xbf860040    ; 0459c: s_set_vgpr_msb 64
    dd 0x7eac4ba3    ; 045a0: v_exp_f32_e32 v86 /*v342*/, v163
    dd 0x7e000000    ; 045a4: v_nop
    dd 0xbf864005    ; 045a8: s_set_vgpr_msb 0x4005
    dd 0x0746a752    ; 045ac: v_add_f32_e32 v163, v82 /*v338*/, v83 /*v339*/
    dd 0xbf860540    ; 045b0: s_set_vgpr_msb 0x540
    dd 0x7eae4ba4    ; 045b4: v_exp_f32_e32 v87 /*v343*/, v164
    dd 0x7e000000    ; 045b8: v_nop
    dd 0xbf864005    ; 045bc: s_set_vgpr_msb 0x4005
    dd 0x0748ab54    ; 045c0: v_add_f32_e32 v164, v84 /*v340*/, v85 /*v341*/
    dd 0xbf860500    ; 045c4: s_set_vgpr_msb 0x500
    dd 0x074547a2    ; 045c8: v_add_f32_e32 v162, v162, v163
    dd 0xbf860005    ; 045cc: s_set_vgpr_msb 5
    dd 0xbf870005    ; 045d0: s_delay_alu instid0(TRANS32_DEP_1)
    dd 0x0746af56    ; 045d4: v_add_f32_e32 v163, v86 /*v342*/, v87 /*v343*/
    dd 0xbf860500    ; 045d8: s_set_vgpr_msb 0x500
    dd 0xbf870091    ; 045dc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x074747a4    ; 045e0: v_add_f32_e32 v163, v164, v163
    dd 0x075347a2    ; 045e4: v_add_f32_e32 v169, v162, v163
    dd 0xbf870001    ; 045e8: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd67300aa, 0x028121a9    ; 045ec: v_permlane_xor_b32 v170, v169, 16, 32
    dd 0xbfa30048    ; 045f4: s_cbranch_vccz 72
    dd 0xd6a9004e, 0x020295c2    ; 045f8: v_cvt_scale_pk8_bf16_fp8 v[78:81], v[194:195], v74
    dd 0xd6a900e6, 0x020295c4    ; 04600: v_cvt_scale_pk8_bf16_fp8 v[230:233], v[196:197], v74
    dd 0xd6a920ac, 0x020295c6    ; 04608: v_cvt_scale_pk8_bf16_fp8 v[172:175], v[198:199], v74 scale_sel:4
    dd 0xd6a920b0, 0x020295c8    ; 04610: v_cvt_scale_pk8_bf16_fp8 v[176:179], v[200:201], v74 scale_sel:4
    dd 0xd6a910f2, 0x020295ca    ; 04618: v_cvt_scale_pk8_bf16_fp8 v[242:245], v[202:203], v74 scale_sel:2
    dd 0xd6a910f6, 0x020295cc    ; 04620: v_cvt_scale_pk8_bf16_fp8 v[246:249], v[204:205], v74 scale_sel:2
    dd 0xd6a930b4, 0x020295ce    ; 04628: v_cvt_scale_pk8_bf16_fp8 v[180:183], v[206:207], v74 scale_sel:6
    dd 0xd6a930b8, 0x020295d0    ; 04630: v_cvt_scale_pk8_bf16_fp8 v[184:187], v[208:209], v74 scale_sel:6
    dd 0xbf860040    ; 04638: s_set_vgpr_msb 64
    dd 0xd6a9000a, 0x020297d2    ; 0463c: v_cvt_scale_pk8_bf16_fp8 v[10:13] /*v[266:269]*/, v[210:211], v75
    dd 0xd6a90016, 0x020297d4    ; 04644: v_cvt_scale_pk8_bf16_fp8 v[22:25] /*v[278:281]*/, v[212:213], v75
    dd 0xbf864000    ; 0464c: s_set_vgpr_msb 0x4000
    dd 0xd6a920bc, 0x020297d6    ; 04650: v_cvt_scale_pk8_bf16_fp8 v[188:191], v[214:215], v75 scale_sel:4
    dd 0xd6a920e2, 0x020297d8    ; 04658: v_cvt_scale_pk8_bf16_fp8 v[226:229], v[216:217], v75 scale_sel:4
    dd 0xbf860040    ; 04660: s_set_vgpr_msb 64
    dd 0xd6a9101a, 0x020297da    ; 04664: v_cvt_scale_pk8_bf16_fp8 v[26:29] /*v[282:285]*/, v[218:219], v75 scale_sel:2
    dd 0xbf88ff83    ; 0466c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd6a91026, 0x020297dc    ; 04670: v_cvt_scale_pk8_bf16_fp8 v[38:41] /*v[294:297]*/, v[220:221], v75 scale_sel:2
    dd 0xbf864000    ; 04678: s_set_vgpr_msb 0x4000
    dd 0xd6a930ea, 0x020297de    ; 0467c: v_cvt_scale_pk8_bf16_fp8 v[234:237], v[222:223], v75 scale_sel:6
    dd 0xd6a930ee, 0x020297e0    ; 04684: v_cvt_scale_pk8_bf16_fp8 v[238:241], v[224:225], v75 scale_sel:6
    dd 0xbf860040    ; 0468c: s_set_vgpr_msb 64
    dd 0xd6a90032, 0x02029992    ; 04690: v_cvt_scale_pk8_bf16_fp8 v[50:53] /*v[306:309]*/, v[146:147], v76
    dd 0xd6a90036, 0x02029994    ; 04698: v_cvt_scale_pk8_bf16_fp8 v[54:57] /*v[310:313]*/, v[148:149], v76
    dd 0xd6a92002, 0x02029996    ; 046a0: v_cvt_scale_pk8_bf16_fp8 v[2:5] /*v[258:261]*/, v[150:151], v76 scale_sel:4
    dd 0xd6a92006, 0x02029998    ; 046a8: v_cvt_scale_pk8_bf16_fp8 v[6:9] /*v[262:265]*/, v[152:153], v76 scale_sel:4
    dd 0xd6a9103a, 0x0202999a    ; 046b0: v_cvt_scale_pk8_bf16_fp8 v[58:61] /*v[314:317]*/, v[154:155], v76 scale_sel:2
    dd 0xd6a9103e, 0x0202999c    ; 046b8: v_cvt_scale_pk8_bf16_fp8 v[62:65] /*v[318:321]*/, v[156:157], v76 scale_sel:2
    dd 0xd6a9300e, 0x0202999e    ; 046c0: v_cvt_scale_pk8_bf16_fp8 v[14:17] /*v[270:273]*/, v[158:159], v76 scale_sel:6
    dd 0xd6a93012, 0x020299a0    ; 046c8: v_cvt_scale_pk8_bf16_fp8 v[18:21] /*v[274:277]*/, v[160:161], v76 scale_sel:6
    dd 0xd6a90042, 0x02029b82    ; 046d0: v_cvt_scale_pk8_bf16_fp8 v[66:69] /*v[322:325]*/, v[130:131], v77
    dd 0xd6a90046, 0x02029b84    ; 046d8: v_cvt_scale_pk8_bf16_fp8 v[70:73] /*v[326:329]*/, v[132:133], v77
    dd 0xd6a9201e, 0x02029b86    ; 046e0: v_cvt_scale_pk8_bf16_fp8 v[30:33] /*v[286:289]*/, v[134:135], v77 scale_sel:4
    dd 0xd6a92022, 0x02029b88    ; 046e8: v_cvt_scale_pk8_bf16_fp8 v[34:37] /*v[290:293]*/, v[136:137], v77 scale_sel:4
    dd 0xd6a9104a, 0x02029b8a    ; 046f0: v_cvt_scale_pk8_bf16_fp8 v[74:77] /*v[330:333]*/, v[138:139], v77 scale_sel:2
    dd 0xd6a9104e, 0x02029b8c    ; 046f8: v_cvt_scale_pk8_bf16_fp8 v[78:81] /*v[334:337]*/, v[140:141], v77 scale_sel:2
    dd 0xd6a9302a, 0x02029b8e    ; 04700: v_cvt_scale_pk8_bf16_fp8 v[42:45] /*v[298:301]*/, v[142:143], v77 scale_sel:6
    dd 0xd6a9302e, 0x02029b90    ; 04708: v_cvt_scale_pk8_bf16_fp8 v[46:49] /*v[302:305]*/, v[144:145], v77 scale_sel:6
    dd 0xbe810080    ; 04710: s_mov_b32 s1, 0
    dd 0xbf864000    ; 04714: s_set_vgpr_msb 0x4000
    dd 0x8b007e01    ; 04718: s_and_b32 s0, s1, exec_lo
    dd 0x98008081    ; 0471c: s_cselect_b32 s0, 1, 0
    dd 0xbf870009    ; 04720: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbf078100    ; 04724: s_cmp_lg_u32 s0, 1
    dd 0xbfa1f82c    ; 04728: s_cbranch_scc0 63532
    dd 0xbe8000c0    ; 0472c: s_mov_b32 s0, 64
    dd 0xb0010050    ; 04730: s_movk_i32 s1, 0x50
    dd 0xb00200c0    ; 04734: s_movk_i32 s2, 0xc0
    dd 0xb00300d0    ; 04738: s_movk_i32 s3, 0xd0
    dd 0xb0054440    ; 0473c: s_movk_i32 s5, 0x4440
    dd 0xb0044450    ; 04740: s_movk_i32 s4, 0x4450
    dd 0xb00644c0    ; 04744: s_movk_i32 s6, 0x44c0
    dd 0xb00844d0    ; 04748: s_movk_i32 s8, 0x44d0
    dd 0xbe8700ff, 0x00008840    ; 0474c: s_mov_b32 s7, 0x8840
    dd 0xbe8900ff, 0x00008850    ; 04754: s_mov_b32 s9, 0x8850
    dd 0xbe8b00ff, 0x000088c0    ; 0475c: s_mov_b32 s11, 0x88c0
    dd 0xbe8a00ff, 0x000088d0    ; 04764: s_mov_b32 s10, 0x88d0
    dd 0xbe8c00ff, 0x0000cc40    ; 0476c: s_mov_b32 s12, 0xcc40
    dd 0xbe8e00ff, 0x0000cc50    ; 04774: s_mov_b32 s14, 0xcc50
    dd 0xbe8d00ff, 0x0000ccc0    ; 0477c: s_mov_b32 s13, 0xccc0
    dd 0xbe8f00ff, 0x0000ccd0    ; 04784: s_mov_b32 s15, 0xccd0
    dd 0x7f840361    ; 0478c: v_mov_b32_e32 v194, v97
    dd 0xbfa0fa1a    ; 04790: s_branch 64026
    dd 0xbeb40049    ; 04794: s_mov_b32 s52, s73
    dd 0xbf048215    ; 04798: s_cmp_lt_i32 s21, 2
    dd 0xbfa1fc6e    ; 0479c: s_cbranch_scc0 64622
    dd 0xbeb50049    ; 047a0: s_mov_b32 s53, s73
    dd 0xbf048315    ; 047a4: s_cmp_lt_i32 s21, 3
    dd 0xbfa1fc6d    ; 047a8: s_cbranch_scc0 64621
    dd 0xbeb60049    ; 047ac: s_mov_b32 s54, s73
    dd 0xbf048415    ; 047b0: s_cmp_lt_i32 s21, 4
    dd 0xbfa1fc6c    ; 047b4: s_cbranch_scc0 64620
    dd 0xbeb70049    ; 047b8: s_mov_b32 s55, s73
    dd 0xbf048515    ; 047bc: s_cmp_lt_i32 s21, 5
    dd 0xbfa1fc6b    ; 047c0: s_cbranch_scc0 64619
    dd 0xbeb80049    ; 047c4: s_mov_b32 s56, s73
    dd 0xbf048615    ; 047c8: s_cmp_lt_i32 s21, 6
    dd 0xbfa1fc6a    ; 047cc: s_cbranch_scc0 64618
    dd 0xbeb90049    ; 047d0: s_mov_b32 s57, s73
    dd 0xbf048715    ; 047d4: s_cmp_lt_i32 s21, 7
    dd 0xbfa1fc69    ; 047d8: s_cbranch_scc0 64617
    dd 0xbeba0049    ; 047dc: s_mov_b32 s58, s73
    dd 0xbf048815    ; 047e0: s_cmp_lt_i32 s21, 8
    dd 0xbfa2fc68    ; 047e4: s_cbranch_scc1 64616
    dd 0xbfa0fc68    ; 047e8: s_branch 64616
    dd 0xbebc0049    ; 047ec: s_mov_b32 s60, s73
    dd 0xbf048a15    ; 047f0: s_cmp_lt_i32 s21, 10
    dd 0xbfa1fca5    ; 047f4: s_cbranch_scc0 64677
    dd 0xbebd0049    ; 047f8: s_mov_b32 s61, s73
    dd 0xbf048b15    ; 047fc: s_cmp_lt_i32 s21, 11
    dd 0xbfa1fca4    ; 04800: s_cbranch_scc0 64676
    dd 0xbebe0049    ; 04804: s_mov_b32 s62, s73
    dd 0xbf048c15    ; 04808: s_cmp_lt_i32 s21, 12
    dd 0xbfa1fca3    ; 0480c: s_cbranch_scc0 64675
    dd 0xbebf0049    ; 04810: s_mov_b32 s63, s73
    dd 0xbf048d15    ; 04814: s_cmp_lt_i32 s21, 13
    dd 0xbfa1fca2    ; 04818: s_cbranch_scc0 64674
    dd 0xbec00049    ; 0481c: s_mov_b32 s64, s73
    dd 0xbf048e15    ; 04820: s_cmp_lt_i32 s21, 14
    dd 0xbfa1fca1    ; 04824: s_cbranch_scc0 64673
    dd 0xbec10049    ; 04828: s_mov_b32 s65, s73
    dd 0xbf078f15    ; 0482c: s_cmp_lg_u32 s21, 15
    dd 0xbfa2fca0    ; 04830: s_cbranch_scc1 64672
    dd 0xbfa0fca0    ; 04834: s_branch 64672
    dd 0xbfa6000b    ; 04838: s_cbranch_execnz 11
    dd 0xbfa0005f    ; 0483c: s_branch 95
    dd 0xbf860001    ; 04840: s_set_vgpr_msb 1
    dd 0xd7600022, 0x02012300    ; 04844: v_readlane_b32 s34, v0 /*v256*/, 17
    dd 0x7ea43a26    ; 0484c: v_mov_b64_e32 v[82:83], s[38:39]
    dd 0xd7600023, 0x02012500    ; 04850: v_readlane_b32 s35, v0 /*v256*/, 18
    dd 0xd760005c, 0x02011900    ; 04858: v_readlane_b32 s92, v0 /*v256*/, 12
    dd 0xbf860100    ; 04860: s_set_vgpr_msb 0x100
    dd 0xbfa00055    ; 04864: s_branch 85
    dd 0xbea70080    ; 04868: s_mov_b32 s39, 0
    dd 0xbf860011    ; 0486c: s_set_vgpr_msb 17
    dd 0xd60b0022, 0x0629ff88, 0x00000088    ; 04870: v_mad_u32_u24 v34, v136 /*v392*/, 0x88, v138 /*v394*/
    dd 0xbe800027    ; 0487c: s_mov_b32 s0, s39
    dd 0xbe810027    ; 04880: s_mov_b32 s1, s39
    dd 0xbe820027    ; 04884: s_mov_b32 s2, s39
    dd 0xbe830027    ; 04888: s_mov_b32 s3, s39
    dd 0xbe840027    ; 0488c: s_mov_b32 s4, s39
    dd 0xbe850027    ; 04890: s_mov_b32 s5, s39
    dd 0xbe860027    ; 04894: s_mov_b32 s6, s39
    dd 0xbe870027    ; 04898: s_mov_b32 s7, s39
    dd 0xbe880027    ; 0489c: s_mov_b32 s8, s39
    dd 0xbe890027    ; 048a0: s_mov_b32 s9, s39
    dd 0xbe8a0027    ; 048a4: s_mov_b32 s10, s39
    dd 0xbe8b0027    ; 048a8: s_mov_b32 s11, s39
    dd 0xbe8c0027    ; 048ac: s_mov_b32 s12, s39
    dd 0xbe8d0027    ; 048b0: s_mov_b32 s13, s39
    dd 0xbe8e0027    ; 048b4: s_mov_b32 s14, s39
    dd 0xbe8f0027    ; 048b8: s_mov_b32 s15, s39
    dd 0xbe900027    ; 048bc: s_mov_b32 s16, s39
    dd 0xbe910027    ; 048c0: s_mov_b32 s17, s39
    dd 0xbe920027    ; 048c4: s_mov_b32 s18, s39
    dd 0xbe930027    ; 048c8: s_mov_b32 s19, s39
    dd 0xbe940027    ; 048cc: s_mov_b32 s20, s39
    dd 0xbe950027    ; 048d0: s_mov_b32 s21, s39
    dd 0xbe960027    ; 048d4: s_mov_b32 s22, s39
    dd 0xbe970027    ; 048d8: s_mov_b32 s23, s39
    dd 0xbe980027    ; 048dc: s_mov_b32 s24, s39
    dd 0xbe990027    ; 048e0: s_mov_b32 s25, s39
    dd 0xbe9a0027    ; 048e4: s_mov_b32 s26, s39
    dd 0xbe9b0027    ; 048e8: s_mov_b32 s27, s39
    dd 0xbe9c0027    ; 048ec: s_mov_b32 s28, s39
    dd 0xbe9d0027    ; 048f0: s_mov_b32 s29, s39
    dd 0xbe9e0027    ; 048f4: s_mov_b32 s30, s39
    dd 0xbe9f0027    ; 048f8: s_mov_b32 s31, s39
    dd 0x7e3c3a1c    ; 048fc: v_mov_b64_e32 v[30:31], s[28:29]
    dd 0x7e403a1e    ; 04900: v_mov_b64_e32 v[32:33], s[30:31]
    dd 0x7e383a1a    ; 04904: v_mov_b64_e32 v[28:29], s[26:27]
    dd 0x7e343a18    ; 04908: v_mov_b64_e32 v[26:27], s[24:25]
    dd 0x7e303a16    ; 0490c: v_mov_b64_e32 v[24:25], s[22:23]
    dd 0x7e2c3a14    ; 04910: v_mov_b64_e32 v[22:23], s[20:21]
    dd 0x7e283a12    ; 04914: v_mov_b64_e32 v[20:21], s[18:19]
    dd 0x7e243a10    ; 04918: v_mov_b64_e32 v[18:19], s[16:17]
    dd 0x7e203a0e    ; 0491c: v_mov_b64_e32 v[16:17], s[14:15]
    dd 0x7e1c3a0c    ; 04920: v_mov_b64_e32 v[14:15], s[12:13]
    dd 0x7e183a0a    ; 04924: v_mov_b64_e32 v[12:13], s[10:11]
    dd 0x7e143a08    ; 04928: v_mov_b64_e32 v[10:11], s[8:9]
    dd 0x7e103a06    ; 0492c: v_mov_b64_e32 v[8:9], s[6:7]
    dd 0x7e0c3a04    ; 04930: v_mov_b64_e32 v[6:7], s[4:5]
    dd 0x7e083a02    ; 04934: v_mov_b64_e32 v[4:5], s[2:3]
    dd 0xbf88ff83    ; 04938: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e043a00    ; 0493c: v_mov_b64_e32 v[2:3], s[0:1]
    dd 0x7ea43a26    ; 04940: v_mov_b64_e32 v[82:83], s[38:39]
    dd 0xd647005d, 0x02064589    ; 04944: v_add_lshl_u32 v93, v137 /*v393*/, v34, 1
    dd 0xbf861100    ; 0494c: s_set_vgpr_msb 0x1100
    dd 0x7e803b20    ; 04950: v_mov_b64_e32 v[64:65], v[32:33]
    dd 0x7e7c3b1e    ; 04954: v_mov_b64_e32 v[62:63], v[30:31]
    dd 0x7e783b1c    ; 04958: v_mov_b64_e32 v[60:61], v[28:29]
    dd 0x7e743b1a    ; 0495c: v_mov_b64_e32 v[58:59], v[26:27]
    dd 0x7e703b18    ; 04960: v_mov_b64_e32 v[56:57], v[24:25]
    dd 0x7e6c3b16    ; 04964: v_mov_b64_e32 v[54:55], v[22:23]
    dd 0x7e683b14    ; 04968: v_mov_b64_e32 v[52:53], v[20:21]
    dd 0x7e643b12    ; 0496c: v_mov_b64_e32 v[50:51], v[18:19]
    dd 0x7e603b10    ; 04970: v_mov_b64_e32 v[48:49], v[16:17]
    dd 0x7e5c3b0e    ; 04974: v_mov_b64_e32 v[46:47], v[14:15]
    dd 0x7e583b0c    ; 04978: v_mov_b64_e32 v[44:45], v[12:13]
    dd 0x7e543b0a    ; 0497c: v_mov_b64_e32 v[42:43], v[10:11]
    dd 0x7e503b08    ; 04980: v_mov_b64_e32 v[40:41], v[8:9]
    dd 0x7e4c3b06    ; 04984: v_mov_b64_e32 v[38:39], v[6:7]
    dd 0x7e483b04    ; 04988: v_mov_b64_e32 v[36:37], v[4:5]
    dd 0x7e443b02    ; 0498c: v_mov_b64_e32 v[34:35], v[2:3]
    dd 0xbf860041    ; 04990: s_set_vgpr_msb 0x41
    dd 0xcf208187, 0x00000080, 0x83000085    ; 04994: v_dual_mov_b32 v133 /*v389*/, v135 /*v391*/ :: v_dual_mov_b32 v131 /*v387*/, 0
    dd 0xbe8000ff, 0xff7fffff    ; 049a0: s_mov_b32 s0, 0xff7fffff
    dd 0xbf864140    ; 049a8: s_set_vgpr_msb 0x4140
    dd 0xcf208160, 0x00000000, 0x86000090    ; 049ac: v_dual_mov_b32 v144 /*v400*/, v96 :: v_dual_mov_b32 v134 /*v390*/, s0
    dd 0xbf864000    ; 049b8: s_set_vgpr_msb 0x4000
    dd 0xbf0d805c    ; 049bc: s_bitcmp1_b32 s92, 0
    dd 0xbf94ffff    ; 049c0: s_barrier_wait 0xffff
    dd 0xbfc70000    ; 049c4: s_wait_kmcnt 0x0
    dd 0x9800ff80, 0x00000900    ; 049c8: s_cselect_b32 s0, 0, 0x900
    dd 0xbf870009    ; 049d0: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf410000, 0x00580000, 0x42005a46    ; 049d4: v_dual_add_nc_u32 v70, s0, v88 :: v_dual_add_nc_u32 v66, s0, v90
    dd 0xbf880f87    ; 049e0: s_wait_alu depctr_va_vdst(0) depctr_vm_vsrc(1)
    dd 0xdbfc0000, 0x4a000046    ; 049e4: ds_load_b128 v[74:77], v70
    dd 0xdbfc0000, 0xd2000042    ; 049ec: ds_load_b128 v[210:213], v66
    dd 0xdbfc0200, 0x4e000046    ; 049f4: ds_load_b128 v[78:81], v70 offset:512
    dd 0xbf88ff87    ; 049fc: s_wait_alu depctr_vm_vsrc(1)
    dd 0xdbfc0400, 0x42000046    ; 04a00: ds_load_b128 v[66:69], v70 offset:1024
    dd 0xbf88ff83    ; 04a08: s_wait_alu depctr_vm_vsrc(0)
    dd 0xdbfc0600, 0x46000046    ; 04a0c: ds_load_b128 v[70:73], v70 offset:1536
    dd 0x4b2cbb52    ; 04a14: v_add_nc_u32_e32 v150, v82, v93
    dd 0xbfc60003    ; 04a18: s_wait_dscnt 0x3
    dd 0xd62a005a, 0x0753a7d2    ; 04a1c: v_max3_num_f32 v90, v210, v211, v212
    dd 0xbf881f9f    ; 04a24: s_wait_alu depctr_va_vdst(1)
    dd 0xdbf00000, 0xca000096    ; 04a28: ds_load_tr16_b128 v[202:205], v150
    dd 0xdbf00010, 0xc2000096    ; 04a30: ds_load_tr16_b128 v[194:197], v150 offset:16
    dd 0xdbf00020, 0xba000096    ; 04a38: ds_load_tr16_b128 v[186:189], v150 offset:32
    dd 0xdbf00030, 0xb2000096    ; 04a40: ds_load_tr16_b128 v[178:181], v150 offset:48
    dd 0xdbf01100, 0xce000096    ; 04a48: ds_load_tr16_b128 v[206:209], v150 offset:4352
    dd 0xdbf01110, 0xc6000096    ; 04a50: ds_load_tr16_b128 v[198:201], v150 offset:4368
    dd 0xdbf01120, 0xbe000096    ; 04a58: ds_load_tr16_b128 v[190:193], v150 offset:4384
    dd 0xdbf01130, 0xb6000096    ; 04a60: ds_load_tr16_b128 v[182:185], v150 offset:4400
    dd 0xdbf00040, 0xaa000096    ; 04a68: ds_load_tr16_b128 v[170:173], v150 offset:64
    dd 0xdbf01140, 0xae000096    ; 04a70: ds_load_tr16_b128 v[174:177], v150 offset:4416
    dd 0xdbf00050, 0xa2000096    ; 04a78: ds_load_tr16_b128 v[162:165], v150 offset:80
    dd 0xdbf01150, 0xa6000096    ; 04a80: ds_load_tr16_b128 v[166:169], v150 offset:4432
    dd 0xdbf00060, 0x9a000096    ; 04a88: ds_load_tr16_b128 v[154:157], v150 offset:96
    dd 0xdbf01160, 0x9e000096    ; 04a90: ds_load_tr16_b128 v[158:161], v150 offset:4448
    dd 0xdbf00070, 0x52000096    ; 04a98: ds_load_tr16_b128 v[82:85], v150 offset:112
    dd 0xdbf01170, 0x56000096    ; 04aa0: ds_load_tr16_b128 v[86:89], v150 offset:4464
    dd 0x2dadab5a    ; 04aa8: v_max_num_f32_e32 v214, v90, v213
    dd 0xbf880f9f    ; 04aac: s_wait_alu depctr_va_vdst(0)
    dd 0xdbf02200, 0x5a000096    ; 04ab0: ds_load_tr16_b128 v[90:93], v150 offset:8704
    dd 0xdbf03300, 0x5e000096    ; 04ab8: ds_load_tr16_b128 v[94:97], v150 offset:13056
    dd 0xdbf02210, 0x62000096    ; 04ac0: ds_load_tr16_b128 v[98:101], v150 offset:8720
    dd 0xdbf03310, 0x66000096    ; 04ac8: ds_load_tr16_b128 v[102:105], v150 offset:13072
    dd 0xdbf02220, 0x6a000096    ; 04ad0: ds_load_tr16_b128 v[106:109], v150 offset:8736
    dd 0xdbf03320, 0x6e000096    ; 04ad8: ds_load_tr16_b128 v[110:113], v150 offset:13088
    dd 0xdbf02230, 0x72000096    ; 04ae0: ds_load_tr16_b128 v[114:117], v150 offset:8752
    dd 0xdbf03330, 0x76000096    ; 04ae8: ds_load_tr16_b128 v[118:121], v150 offset:13104
    dd 0xdbf02240, 0x7a000096    ; 04af0: ds_load_tr16_b128 v[122:125], v150 offset:8768
    dd 0xdbf03340, 0x7e000096    ; 04af8: ds_load_tr16_b128 v[126:129], v150 offset:13120
    dd 0xdbf02250, 0x82000096    ; 04b00: ds_load_tr16_b128 v[130:133], v150 offset:8784
    dd 0xdbf03350, 0x86000096    ; 04b08: ds_load_tr16_b128 v[134:137], v150 offset:13136
    dd 0xdbf02260, 0x8a000096    ; 04b10: ds_load_tr16_b128 v[138:141], v150 offset:8800
    dd 0xdbf03360, 0x8e000096    ; 04b18: ds_load_tr16_b128 v[142:145], v150 offset:13152
    dd 0xdbf02270, 0x92000096    ; 04b20: ds_load_tr16_b128 v[146:149], v150 offset:8816
    dd 0xbf88ff83    ; 04b28: s_wait_alu depctr_vm_vsrc(0)
    dd 0xdbf03370, 0x96000096    ; 04b2c: ds_load_tr16_b128 v[150:153], v150 offset:13168
    dd 0xbf860004    ; 04b34: s_set_vgpr_msb 4
    dd 0x7c3b0dd6    ; 04b38: v_cmp_neq_f32_e32 vcc_lo, v214, v134 /*v390*/
    dd 0xbf860400    ; 04b3c: s_set_vgpr_msb 0x400
    dd 0xbfa300ed    ; 04b40: s_cbranch_vccz 237
    dd 0xbf860001    ; 04b44: s_set_vgpr_msb 1
    dd 0xc94bad86, 0xd7dbad90    ; 04b48: v_dual_sub_f32 v215, v134 /*v390*/, v214 :: v_dual_sub_f32 v218, v144 /*v400*/, v214
    dd 0xbe8000ff, 0xffff0000    ; 04b50: s_mov_b32 s0, 0xffff0000
    dd 0xbf860100    ; 04b58: s_set_vgpr_msb 0x100
    dd 0xcf1521d2, 0x00d60000, 0xdb404bd2    ; 04b5c: v_dual_sub_f32 v210, v210, v214 :: v_dual_bitop2_b32 v219, s0, v75 bitop3:0x40
    dd 0xbe8000ff, 0xffff0000    ; 04b68: s_mov_b32 s0, 0xffff0000
    dd 0xbf8704d9    ; 04b70: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_4) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x004a0000, 0xd9404ad8    ; 04b74: v_dual_lshlrev_b32 v216, 16, v74 :: v_dual_bitop2_b32 v217, s0, v74 bitop3:0x40
    dd 0x7e944bd7    ; 04b80: v_exp_f32_e32 v74, v215
    dd 0x31bc9a90    ; 04b84: v_lshlrev_b32_e32 v222, 16, v77
    dd 0x7fae4bda    ; 04b88: v_exp_f32_e32 v215, v218
    dd 0xbe8000ff, 0xffff0000    ; 04b8c: s_mov_b32 s0, 0xffff0000
    dd 0xcf452090, 0x004b0000, 0xdd404cda    ; 04b94: v_dual_lshlrev_b32 v218, 16, v75 :: v_dual_bitop2_b32 v221, s0, v76 bitop3:0x40
    dd 0xc963add3, 0x4bdc9890    ; 04ba0: v_dual_sub_f32 v75, v211, v214 :: v_dual_lshlrev_b32 v220, 16, v76
    dd 0x37be9aff, 0xffff0000    ; 04ba8: v_and_b32_e32 v223, 0xffff0000, v77
    dd 0xbe8000ff, 0xffff0000    ; 04bb0: s_mov_b32 s0, 0xffff0000
    dd 0xbfc60022    ; 04bb8: s_wait_dscnt 0x22
    dd 0xcf452090, 0x004e0000, 0x4d404e4c    ; 04bbc: v_dual_lshlrev_b32 v76, 16, v78 :: v_dual_bitop2_b32 v77, s0, v78 bitop3:0x40
    dd 0x7e9c4b4b    ; 04bc8: v_exp_f32_e32 v78, v75
    dd 0xbe8000ff, 0xffff0000    ; 04bcc: s_mov_b32 s0, 0xffff0000
    dd 0xbfc60021    ; 04bd4: s_wait_dscnt 0x21
    dd 0xcf1521d4, 0x00d60000, 0xe740434b    ; 04bd8: v_dual_sub_f32 v75, v212, v214 :: v_dual_bitop2_b32 v231, s0, v67 bitop3:0x40
    dd 0xbe8000ff, 0xffff0000    ; 04be4: s_mov_b32 s0, 0xffff0000
    dd 0xbf8704c9    ; 04bec: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_3) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x00430000, 0xe94044e6    ; 04bf0: v_dual_lshlrev_b32 v230, 16, v67 :: v_dual_bitop2_b32 v233, s0, v68 bitop3:0x40
    dd 0xc963add5, 0x43ea8a90    ; 04bfc: v_dual_sub_f32 v67, v213, v214 :: v_dual_lshlrev_b32 v234, 16, v69
    dd 0x7fa44bd2    ; 04c04: v_exp_f32_e32 v210, v210
    dd 0xbe8000ff, 0xffff0000    ; 04c08: s_mov_b32 s0, 0xffff0000
    dd 0xcf452090, 0x00500000, 0xe34050e2    ; 04c10: v_dual_lshlrev_b32 v226, 16, v80 :: v_dual_bitop2_b32 v227, s0, v80 bitop3:0x40
    dd 0xbe8000ff, 0xffff0000    ; 04c1c: s_mov_b32 s0, 0xffff0000
    dd 0xbf8704a9    ; 04c24: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x00510000, 0xe54051e4    ; 04c28: v_dual_lshlrev_b32 v228, 16, v81 :: v_dual_bitop2_b32 v229, s0, v81 bitop3:0x40
    dd 0xbe8000ff, 0xffff0000    ; 04c34: s_mov_b32 s0, 0xffff0000
    dd 0xcf452090, 0x00420000, 0x51404250    ; 04c3c: v_dual_lshlrev_b32 v80, 16, v66 :: v_dual_bitop2_b32 v81, s0, v66 bitop3:0x40
    dd 0x7e844b4b    ; 04c48: v_exp_f32_e32 v66, v75
    dd 0xbe8000ff, 0xffff0000    ; 04c4c: s_mov_b32 s0, 0xffff0000
    dd 0xbf870009    ; 04c54: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf452090, 0x00440000, 0xeb4045e8    ; 04c58: v_dual_lshlrev_b32 v232, 16, v68 :: v_dual_bitop2_b32 v235, s0, v69 bitop3:0x40
    dd 0xbe8000ff, 0xffff0000    ; 04c64: s_mov_b32 s0, 0xffff0000
    dd 0xbfc60020    ; 04c6c: s_wait_dscnt 0x20
    dd 0xcf452090, 0x00460000, 0x45404644    ; 04c70: v_dual_lshlrev_b32 v68, 16, v70 :: v_dual_bitop2_b32 v69, s0, v70 bitop3:0x40
    dd 0x7e8c4b43    ; 04c7c: v_exp_f32_e32 v70, v67
    dd 0xbe8000ff, 0xffff0000    ; 04c80: s_mov_b32 s0, 0xffff0000
    dd 0xbf8704a9    ; 04c88: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x004f0000, 0xe1404fe0    ; 04c8c: v_dual_lshlrev_b32 v224, 16, v79 :: v_dual_bitop2_b32 v225, s0, v79 bitop3:0x40
    dd 0xbe8000ff, 0xffff0000    ; 04c98: s_mov_b32 s0, 0xffff0000
    dd 0xcf452090, 0x00470000, 0xd54047d4    ; 04ca0: v_dual_lshlrev_b32 v212, 16, v71 :: v_dual_bitop2_b32 v213, s0, v71 bitop3:0x40
    dd 0xbe8000ff, 0xffff0000    ; 04cac: s_mov_b32 s0, 0xffff0000
    dd 0xbf8704a9    ; 04cb4: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x00480000, 0xed4048ec    ; 04cb8: v_dual_lshlrev_b32 v236, 16, v72 :: v_dual_bitop2_b32 v237, s0, v72 bitop3:0x40
    dd 0xbe8000ff, 0xffff0000    ; 04cc4: s_mov_b32 s0, 0xffff0000
    dd 0xcf452090, 0x00490000, 0xef4049ee    ; 04ccc: v_dual_lshlrev_b32 v238, 16, v73 :: v_dual_bitop2_b32 v239, s0, v73 bitop3:0x40
    dd 0xcc284048, 0x1203b1d2    ; 04cd8: v_pk_mul_f32 v[72:73], v[210:211], v[216:217] op_sel_hi:[0,1]
    dd 0xcc2840d8, 0x1203b5d2    ; 04ce0: v_pk_mul_f32 v[216:217], v[210:211], v[218:219] op_sel_hi:[0,1]
    dd 0xcc2840da, 0x1203b9d2    ; 04ce8: v_pk_mul_f32 v[218:219], v[210:211], v[220:221] op_sel_hi:[0,1]
    dd 0xcc2840d2, 0x1203bdd2    ; 04cf0: v_pk_mul_f32 v[210:211], v[210:211], v[222:223] op_sel_hi:[0,1]
    dd 0xcc2840dc, 0x1202994e    ; 04cf8: v_pk_mul_f32 v[220:221], v[78:79], v[76:77] op_sel_hi:[0,1]
    dd 0xcc2840de, 0x1203c14e    ; 04d00: v_pk_mul_f32 v[222:223], v[78:79], v[224:225] op_sel_hi:[0,1]
    dd 0xcc2840e0, 0x1203c54e    ; 04d08: v_pk_mul_f32 v[224:225], v[78:79], v[226:227] op_sel_hi:[0,1]
    dd 0xcc2840e2, 0x1203c94e    ; 04d10: v_pk_mul_f32 v[226:227], v[78:79], v[228:229] op_sel_hi:[0,1]
    dd 0xcc2840e4, 0x1202a142    ; 04d18: v_pk_mul_f32 v[228:229], v[66:67], v[80:81] op_sel_hi:[0,1]
    dd 0xcc2840e6, 0x1203cd42    ; 04d20: v_pk_mul_f32 v[230:231], v[66:67], v[230:231] op_sel_hi:[0,1]
    dd 0xcc2840e8, 0x1203d142    ; 04d28: v_pk_mul_f32 v[232:233], v[66:67], v[232:233] op_sel_hi:[0,1]
    dd 0xcc2840ea, 0x1203d542    ; 04d30: v_pk_mul_f32 v[234:235], v[66:67], v[234:235] op_sel_hi:[0,1]
    dd 0xcc2840f0, 0x12028946    ; 04d38: v_pk_mul_f32 v[240:241], v[70:71], v[68:69] op_sel_hi:[0,1]
    dd 0xcc2840d4, 0x1203a946    ; 04d40: v_pk_mul_f32 v[212:213], v[70:71], v[212:213] op_sel_hi:[0,1]
    dd 0xcc2840ec, 0x1203d946    ; 04d48: v_pk_mul_f32 v[236:237], v[70:71], v[236:237] op_sel_hi:[0,1]
    dd 0xcc2840ee, 0x1203dd46    ; 04d50: v_pk_mul_f32 v[238:239], v[70:71], v[238:239] op_sel_hi:[0,1]
    dd 0xcc284040, 0x0a029540    ; 04d58: v_pk_mul_f32 v[64:65], v[64:65], v[74:75] op_sel_hi:[1,0]
    dd 0xcc28403e, 0x0a02953e    ; 04d60: v_pk_mul_f32 v[62:63], v[62:63], v[74:75] op_sel_hi:[1,0]
    dd 0xcc28403c, 0x0a02953c    ; 04d68: v_pk_mul_f32 v[60:61], v[60:61], v[74:75] op_sel_hi:[1,0]
    dd 0xcc28403a, 0x0a02953a    ; 04d70: v_pk_mul_f32 v[58:59], v[58:59], v[74:75] op_sel_hi:[1,0]
    dd 0xcc284038, 0x0a029538    ; 04d78: v_pk_mul_f32 v[56:57], v[56:57], v[74:75] op_sel_hi:[1,0]
    dd 0xcc284036, 0x0a029536    ; 04d80: v_pk_mul_f32 v[54:55], v[54:55], v[74:75] op_sel_hi:[1,0]
    dd 0xcc284034, 0x0a029534    ; 04d88: v_pk_mul_f32 v[52:53], v[52:53], v[74:75] op_sel_hi:[1,0]
    dd 0xcc284032, 0x0a029532    ; 04d90: v_pk_mul_f32 v[50:51], v[50:51], v[74:75] op_sel_hi:[1,0]
    dd 0xcc284030, 0x0a029530    ; 04d98: v_pk_mul_f32 v[48:49], v[48:49], v[74:75] op_sel_hi:[1,0]
    dd 0xcc28402e, 0x0a02952e    ; 04da0: v_pk_mul_f32 v[46:47], v[46:47], v[74:75] op_sel_hi:[1,0]
    dd 0xcc28402c, 0x0a02952c    ; 04da8: v_pk_mul_f32 v[44:45], v[44:45], v[74:75] op_sel_hi:[1,0]
    dd 0xcc28402a, 0x0a02952a    ; 04db0: v_pk_mul_f32 v[42:43], v[42:43], v[74:75] op_sel_hi:[1,0]
    dd 0xcc284028, 0x0a029528    ; 04db8: v_pk_mul_f32 v[40:41], v[40:41], v[74:75] op_sel_hi:[1,0]
    dd 0xcc284026, 0x0a029526    ; 04dc0: v_pk_mul_f32 v[38:39], v[38:39], v[74:75] op_sel_hi:[1,0]
    dd 0xcc284024, 0x0a029524    ; 04dc8: v_pk_mul_f32 v[36:37], v[36:37], v[74:75] op_sel_hi:[1,0]
    dd 0xcc284022, 0x0a029522    ; 04dd0: v_pk_mul_f32 v[34:35], v[34:35], v[74:75] op_sel_hi:[1,0]
    dd 0xcc284020, 0x0a029520    ; 04dd8: v_pk_mul_f32 v[32:33], v[32:33], v[74:75] op_sel_hi:[1,0]
    dd 0xcc28401e, 0x0a02951e    ; 04de0: v_pk_mul_f32 v[30:31], v[30:31], v[74:75] op_sel_hi:[1,0]
    dd 0xcc28401c, 0x0a02951c    ; 04de8: v_pk_mul_f32 v[28:29], v[28:29], v[74:75] op_sel_hi:[1,0]
    dd 0xcc28401a, 0x0a02951a    ; 04df0: v_pk_mul_f32 v[26:27], v[26:27], v[74:75] op_sel_hi:[1,0]
    dd 0xcc284018, 0x0a029518    ; 04df8: v_pk_mul_f32 v[24:25], v[24:25], v[74:75] op_sel_hi:[1,0]
    dd 0xcc284016, 0x0a029516    ; 04e00: v_pk_mul_f32 v[22:23], v[22:23], v[74:75] op_sel_hi:[1,0]
    dd 0xcc284014, 0x0a029514    ; 04e08: v_pk_mul_f32 v[20:21], v[20:21], v[74:75] op_sel_hi:[1,0]
    dd 0xcc284012, 0x0a029512    ; 04e10: v_pk_mul_f32 v[18:19], v[18:19], v[74:75] op_sel_hi:[1,0]
    dd 0xcc284010, 0x0a029510    ; 04e18: v_pk_mul_f32 v[16:17], v[16:17], v[74:75] op_sel_hi:[1,0]
    dd 0xcc28400e, 0x0a02950e    ; 04e20: v_pk_mul_f32 v[14:15], v[14:15], v[74:75] op_sel_hi:[1,0]
    dd 0xcc28400c, 0x0a02950c    ; 04e28: v_pk_mul_f32 v[12:13], v[12:13], v[74:75] op_sel_hi:[1,0]
    dd 0xcc28400a, 0x0a02950a    ; 04e30: v_pk_mul_f32 v[10:11], v[10:11], v[74:75] op_sel_hi:[1,0]
    dd 0xcc284008, 0x0a029508    ; 04e38: v_pk_mul_f32 v[8:9], v[8:9], v[74:75] op_sel_hi:[1,0]
    dd 0xcc284006, 0x0a029506    ; 04e40: v_pk_mul_f32 v[6:7], v[6:7], v[74:75] op_sel_hi:[1,0]
    dd 0xcc284004, 0x0a029504    ; 04e48: v_pk_mul_f32 v[4:5], v[4:5], v[74:75] op_sel_hi:[1,0]
    dd 0xcc284002, 0x0a029502    ; 04e50: v_pk_mul_f32 v[2:3], v[2:3], v[74:75] op_sel_hi:[1,0]
    dd 0xbf860041    ; 04e58: s_set_vgpr_msb 0x41
    dd 0xcf0c3183, 0x004a0185, 0x8500d783    ; 04e5c: v_dual_mul_f32 v131 /*v387*/, v131 /*v387*/, v74 :: v_dual_mul_f32 v133 /*v389*/, v133 /*v389*/, v215
    dd 0xbf864100    ; 04e68: s_set_vgpr_msb 0x4100
    dd 0xd76d004a, 0x02029348    ; 04e6c: v_cvt_pk_bf16_f32 v74, v72, v73
    dd 0xd76d004b, 0x0203b3d8    ; 04e74: v_cvt_pk_bf16_f32 v75, v216, v217
    dd 0xd76d004c, 0x0203b7da    ; 04e7c: v_cvt_pk_bf16_f32 v76, v218, v219
    dd 0xd76d004d, 0x0203a7d2    ; 04e84: v_cvt_pk_bf16_f32 v77, v210, v211
    dd 0xd76d004e, 0x0203bbdc    ; 04e8c: v_cvt_pk_bf16_f32 v78, v220, v221
    dd 0xd76d004f, 0x0203bfde    ; 04e94: v_cvt_pk_bf16_f32 v79, v222, v223
    dd 0xd76d0050, 0x0203c3e0    ; 04e9c: v_cvt_pk_bf16_f32 v80, v224, v225
    dd 0xd76d0051, 0x0203c7e2    ; 04ea4: v_cvt_pk_bf16_f32 v81, v226, v227
    dd 0xd76d0042, 0x0203cbe4    ; 04eac: v_cvt_pk_bf16_f32 v66, v228, v229
    dd 0xd76d0043, 0x0203cfe6    ; 04eb4: v_cvt_pk_bf16_f32 v67, v230, v231
    dd 0xd76d0044, 0x0203d3e8    ; 04ebc: v_cvt_pk_bf16_f32 v68, v232, v233
    dd 0xd76d0045, 0x0203d7ea    ; 04ec4: v_cvt_pk_bf16_f32 v69, v234, v235
    dd 0xd76d0046, 0x0203e3f0    ; 04ecc: v_cvt_pk_bf16_f32 v70, v240, v241
    dd 0xd76d0047, 0x0203abd4    ; 04ed4: v_cvt_pk_bf16_f32 v71, v212, v213
    dd 0xd76d0048, 0x0203dbec    ; 04edc: v_cvt_pk_bf16_f32 v72, v236, v237
    dd 0xd76d0049, 0x0203dfee    ; 04ee4: v_cvt_pk_bf16_f32 v73, v238, v239
    dd 0xbf860040    ; 04eec: s_set_vgpr_msb 64
    dd 0x7f0c03d6    ; 04ef0: v_mov_b32_e32 v134 /*v390*/, v214
    dd 0xbf864000    ; 04ef4: s_set_vgpr_msb 0x4000
    dd 0xbfc60000    ; 04ef8: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 04efc: s_barrier_signal -1
    dd 0xcc620002, 0x1c0a95ca    ; 04f00: v_wmma_f32_16x16x32_bf16 v[2:9], v[202:209], v[74:81], v[2:9]
    dd 0xbf94ffff    ; 04f08: s_barrier_wait 0xffff
    dd 0xcc62000a, 0x1c2a95c2    ; 04f0c: v_wmma_f32_16x16x32_bf16 v[10:17], v[194:201], v[74:81], v[10:17]
    dd 0xbf860005    ; 04f14: s_set_vgpr_msb 5
    dd 0xd7600016, 0x02010500    ; 04f18: v_readlane_b32 s22, v0 /*v256*/, 2
    dd 0x7e000000    ; 04f20: v_nop
    dd 0x7e000000    ; 04f24: v_nop
    dd 0x07950b83    ; 04f28: v_add_f32_e32 v202, v131 /*v387*/, v133 /*v389*/
    dd 0xbf860500    ; 04f2c: s_set_vgpr_msb 0x500
    dd 0xcc620012, 0x1c4a95ba    ; 04f30: v_wmma_f32_16x16x32_bf16 v[18:25], v[186:193], v[74:81], v[18:25]
    dd 0xcc62001a, 0x1c6a95b2    ; 04f38: v_wmma_f32_16x16x32_bf16 v[26:33], v[178:185], v[74:81], v[26:33]
    dd 0xcc620022, 0x1c8a95aa    ; 04f40: v_wmma_f32_16x16x32_bf16 v[34:41], v[170:177], v[74:81], v[34:41]
    dd 0xcc62002a, 0x1caa95a2    ; 04f48: v_wmma_f32_16x16x32_bf16 v[42:49], v[162:169], v[74:81], v[42:49]
    dd 0xcc620032, 0x1cca959a    ; 04f50: v_wmma_f32_16x16x32_bf16 v[50:57], v[154:161], v[74:81], v[50:57]
    dd 0xcc62003a, 0x1cea9552    ; 04f58: v_wmma_f32_16x16x32_bf16 v[58:65], v[82:89], v[74:81], v[58:65]
    dd 0xcc620002, 0x1c0a855a    ; 04f60: v_wmma_f32_16x16x32_bf16 v[2:9], v[90:97], v[66:73], v[2:9]
    dd 0xcc62000a, 0x1c2a8562    ; 04f68: v_wmma_f32_16x16x32_bf16 v[10:17], v[98:105], v[66:73], v[10:17]
    dd 0xcc620012, 0x1c4a856a    ; 04f70: v_wmma_f32_16x16x32_bf16 v[18:25], v[106:113], v[66:73], v[18:25]
    dd 0xcc62001a, 0x1c6a8572    ; 04f78: v_wmma_f32_16x16x32_bf16 v[26:33], v[114:121], v[66:73], v[26:33]
    dd 0xcc620022, 0x1c8a857a    ; 04f80: v_wmma_f32_16x16x32_bf16 v[34:41], v[122:129], v[66:73], v[34:41]
    dd 0xcc62002a, 0x1caa8582    ; 04f88: v_wmma_f32_16x16x32_bf16 v[42:49], v[130:137], v[66:73], v[42:49]
    dd 0xcc620032, 0x1cca858a    ; 04f90: v_wmma_f32_16x16x32_bf16 v[50:57], v[138:145], v[66:73], v[50:57]
    dd 0xcc62003a, 0x1cea8592    ; 04f98: v_wmma_f32_16x16x32_bf16 v[58:65], v[146:153], v[66:73], v[58:65]
    dd 0xbfc00000    ; 04fa0: s_wait_loadcnt 0x0
    dd 0x7e000000    ; 04fa4: v_nop
    dd 0x7e000000    ; 04fa8: v_nop
    dd 0x7e000000    ; 04fac: v_nop
    dd 0x7e000000    ; 04fb0: v_nop
    dd 0xbf860005    ; 04fb4: s_set_vgpr_msb 5
    dd 0x108602ff, 0x3fb8aa3b    ; 04fb8: v_mul_f32_e32 v67, 0x3fb8aa3b, v1 /*v257*/
    dd 0xd7600000, 0x02010300    ; 04fc0: v_readlane_b32 s0, v0 /*v256*/, 1
    dd 0xbf860500    ; 04fc8: s_set_vgpr_msb 0x500
    dd 0xcf451084, 0x00000082, 0x00000042    ; 04fcc: v_dual_lshlrev_b32 v66, 4, v0 :: v_dual_lshlrev_b32 v0, 2, v0
    dd 0xbfcb0000    ; 04fd8: s_wait_tensorcnt 0x0
    dd 0x160202ff, 0x00000208    ; 04fdc: v_mul_u32_u24_e32 v1, 0x208, v1
    dd 0xd5010043, 0x0001ff43, 0xff800000    ; 04fe4: v_cndmask_b32_e64 v67, v67, 0xff800000, s0
    dd 0x84008716    ; 04ff0: s_lshl_b32 s0, s22, 7
    dd 0x368484ff, 0x000000f0    ; 04ff4: v_and_b32_e32 v66, 0xf0, v66
    dd 0xd6570000, 0x00018100    ; 04ffc: v_and_or_b32 v0, v0, 64, s0
    dd 0xbf860001    ; 05004: s_set_vgpr_msb 1
    dd 0xd7600000, 0x02010100    ; 05008: v_readlane_b32 s0, v0 /*v256*/, 0
    dd 0x2c8a8786    ; 05010: v_max_num_f32_e32 v69, v134 /*v390*/, v67
    dd 0x86019f4f    ; 05014: s_ashr_i32 s1, s79, 31
    dd 0xbec70080    ; 05018: s_mov_b32 s71, 0
    dd 0xbf860100    ; 0501c: s_set_vgpr_msb 0x100
    dd 0xd6470046, 0x02060300    ; 05020: v_add_lshl_u32 v70, v0, v1, 1
    dd 0xd6550044, 0x03fe8400, 0x00023200    ; 05028: v_add3_u32 v68, s0, v66, 0x23200
    dd 0xbe8000ff, 0x00023200    ; 05034: s_mov_b32 s0, 0x23200
    dd 0xbf860001    ; 0503c: s_set_vgpr_msb 1
    dd 0xcf152186, 0x00450000, 0x42544200    ; 05040: v_dual_sub_f32 v0, v134 /*v390*/, v69 :: v_dual_bitop2_b32 v66, s0, v66 bitop3:0x54
    dd 0xbf860100    ; 0504c: s_set_vgpr_msb 0x100
    dd 0x08028b43    ; 05050: v_sub_f32_e32 v1, v67, v69
    dd 0xbe80004f    ; 05054: s_mov_b32 s0, s79
    dd 0xbf880f9f    ; 05058: s_wait_alu depctr_va_vdst(0)
    dd 0xd8340000, 0x0000ca44    ; 0505c: ds_store_b32 v68, v202
    dd 0xbfc60000    ; 05064: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 05068: s_barrier_signal -1
    dd 0x7e8e4b00    ; 0506c: v_exp_f32_e32 v71, v0
    dd 0x86599f58    ; 05070: s_ashr_i32 s89, s88, 31
    dd 0xaa802200    ; 05074: s_mul_u64 s[0:1], s[0:1], s[34:35]
    dd 0xaa825846    ; 05078: s_mul_u64 s[2:3], s[70:71], s[88:89]
    dd 0x84808100    ; 0507c: s_lshl_b64 s[0:1], s[0:1], 1
    dd 0xb0060200    ; 05080: s_movk_i32 s6, 0x200
    dd 0x84828102    ; 05084: s_lshl_b64 s[2:3], s[2:3], 1
    dd 0x80874648    ; 05088: s_sub_co_u32 s7, s72, s70
    dd 0x80864706    ; 0508c: s_sub_co_u32 s6, s6, s71
    dd 0xa9800032    ; 05090: s_add_nc_u64 s[0:1], s[50:51], s[0:1]
    dd 0x8a078007    ; 05094: s_max_i32 s7, s7, 0
    dd 0x8a068006    ; 05098: s_max_i32 s6, s6, 0
    dd 0x85089007    ; 0509c: s_lshr_b32 s8, s7, 16
    dd 0x84419006    ; 050a0: s_lshl_b32 s65, s6, 16
    dd 0x85c29006    ; 050a4: s_lshr_b64 s[66:67], s[6:7], 16
    dd 0xbf94ffff    ; 050a8: s_barrier_wait 0xffff
    dd 0xbf88ff83    ; 050ac: s_wait_alu depctr_vm_vsrc(0)
    dd 0xdbfc0000, 0x42000042    ; 050b0: ds_load_b128 v[66:69], v66
    dd 0xa9860002    ; 050b8: s_add_nc_u64 s[6:7], s[2:3], s[0:1]
    dd 0xbec40084    ; 050bc: s_mov_b32 s68, 4
    dd 0x8b00ff07, 0x01ffffff    ; 050c0: s_and_b32 s0, s7, 0x1ffffff
    dd 0xbe840081    ; 050c8: s_mov_b32 s4, 1
    dd 0x8c07ff00, 0x80000000    ; 050cc: s_or_b32 s7, s0, 0x80000000
    dd 0x9605ff16, 0x00001040    ; 050d4: s_mul_i32 s5, s22, 0x1040
    dd 0xbec000ff, 0x00010000    ; 050dc: s_mov_b32 s64, 0x10000
    dd 0x8b46ff59, 0x0000ffff    ; 050e4: s_and_b32 s70, s89, 0xffff
    dd 0xbec50058    ; 050ec: s_mov_b32 s69, s88
    dd 0x8c43ff08, 0x02080000    ; 050f0: s_or_b32 s67, s8, 0x2080000
    dd 0xbfc60000    ; 050f8: s_wait_dscnt 0x0
    dd 0x7e000000    ; 050fc: v_nop
    dd 0x7e000343    ; 05100: v_mov_b32_e32 v0, v67
    dd 0x7e904b01    ; 05104: v_exp_f32_e32 v72, v1
    dd 0xcf208144, 0x00000145, 0x43000001    ; 05108: v_dual_mov_b32 v1, v68 :: v_dual_mov_b32 v67, v69
    dd 0xbf870091    ; 05114: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcc294000, 0x1a028500    ; 05118: v_pk_add_f32 v[0:1], v[0:1], v[66:67]
    dd 0x06000300    ; 05120: v_add_f32_e32 v0, v0, v1
    dd 0xbf870085    ; 05124: s_delay_alu instid0(TRANS32_DEP_1) | instid1(VALU_DEP_1)
    dd 0x56900147    ; 05128: v_fmac_f32_e32 v72, v71, v0
    dd 0xbf870131    ; 0512c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0xd6fc7c00, 0x051e9148    ; 05130: v_div_scale_f32 v0, null, v72, v72, v71
    dd 0xd6fc6a01, 0x051e9147    ; 05138: v_div_scale_f32 v1, vcc_lo, v71, v72, v71
    dd 0xbf88ff83    ; 05140: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e845500    ; 05144: v_rcp_f32_e32 v66, v0
    dd 0x7e000000    ; 05148: v_nop
    dd 0xbf870095    ; 0514c: s_delay_alu instid0(TRANS32_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6130043, 0x23ca8500    ; 05150: v_fma_f32 v67, -v0, v66, 1.0
    dd 0x56848543    ; 05158: v_fmac_f32_e32 v66, v67, v66
    dd 0xbf870121    ; 0515c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x10868501    ; 05160: v_mul_f32_e32 v67, v1, v66
    dd 0xd4110000, 0x02029080    ; 05164: v_cmp_lt_f32_e64 s0, 0, v72
    dd 0xd6130044, 0x24068700    ; 0516c: v_fma_f32 v68, -v0, v67, v1
    dd 0xbf870091    ; 05174: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x56868544    ; 05178: v_fmac_f32_e32 v67, v68, v66
    dd 0xd6130000, 0x24068700    ; 0517c: v_fma_f32 v0, -v0, v67, v1
    dd 0xbf870091    ; 05184: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6370000, 0x050e8500    ; 05188: v_div_fmas_f32 v0, v0, v66, v67
    dd 0xd6270000, 0x051e9100    ; 05190: v_div_fixup_f32 v0, v0, v72, v71
    dd 0xbf870091    ; 05198: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010000, 0x00020080    ; 0519c: v_cndmask_b32_e64 v0, 0, v0, s0
    dd 0xc8c60102, 0x01420103    ; 051a4: v_dual_mul_f32 v1, v2, v0 :: v_dual_mul_f32 v66, v3, v0
    dd 0xc8c6010a, 0x4344010b    ; 051ac: v_dual_mul_f32 v67, v10, v0 :: v_dual_mul_f32 v68, v11, v0
    dd 0xcf0c3112, 0x00000113, 0x47000045    ; 051b4: v_dual_mul_f32 v69, v18, v0 :: v_dual_mul_f32 v71, v19, v0
    dd 0xbf870003    ; 051c0: s_delay_alu instid0(VALU_DEP_3)
    dd 0xcc284002, 0x0a020104    ; 051c4: v_pk_mul_f32 v[2:3], v[4:5], v[0:1] op_sel_hi:[1,0]
    dd 0xcc284004, 0x0a020106    ; 051cc: v_pk_mul_f32 v[4:5], v[6:7], v[0:1] op_sel_hi:[1,0]
    dd 0xcc284006, 0x0a020108    ; 051d4: v_pk_mul_f32 v[6:7], v[8:9], v[0:1] op_sel_hi:[1,0]
    dd 0xcc284008, 0x0a02010c    ; 051dc: v_pk_mul_f32 v[8:9], v[12:13], v[0:1] op_sel_hi:[1,0]
    dd 0xcc28400a, 0x0a02010e    ; 051e4: v_pk_mul_f32 v[10:11], v[14:15], v[0:1] op_sel_hi:[1,0]
    dd 0xcc28400c, 0x0a020110    ; 051ec: v_pk_mul_f32 v[12:13], v[16:17], v[0:1] op_sel_hi:[1,0]
    dd 0xcc28400e, 0x0a020114    ; 051f4: v_pk_mul_f32 v[14:15], v[20:21], v[0:1] op_sel_hi:[1,0]
    dd 0xcc284010, 0x0a020116    ; 051fc: v_pk_mul_f32 v[16:17], v[22:23], v[0:1] op_sel_hi:[1,0]
    dd 0xcc284012, 0x0a020118    ; 05204: v_pk_mul_f32 v[18:19], v[24:25], v[0:1] op_sel_hi:[1,0]
    dd 0xc8c6011a, 0x4848011b    ; 0520c: v_dual_mul_f32 v72, v26, v0 :: v_dual_mul_f32 v73, v27, v0
    dd 0xcc284014, 0x0a02011c    ; 05214: v_pk_mul_f32 v[20:21], v[28:29], v[0:1] op_sel_hi:[1,0]
    dd 0xcc284016, 0x0a02011e    ; 0521c: v_pk_mul_f32 v[22:23], v[30:31], v[0:1] op_sel_hi:[1,0]
    dd 0xcc284018, 0x0a020120    ; 05224: v_pk_mul_f32 v[24:25], v[32:33], v[0:1] op_sel_hi:[1,0]
    dd 0xc8c60122, 0x4a4a0123    ; 0522c: v_dual_mul_f32 v74, v34, v0 :: v_dual_mul_f32 v75, v35, v0
    dd 0xcc28401a, 0x0a020124    ; 05234: v_pk_mul_f32 v[26:27], v[36:37], v[0:1] op_sel_hi:[1,0]
    dd 0xcc28401c, 0x0a020126    ; 0523c: v_pk_mul_f32 v[28:29], v[38:39], v[0:1] op_sel_hi:[1,0]
    dd 0xcc28401e, 0x0a020128    ; 05244: v_pk_mul_f32 v[30:31], v[40:41], v[0:1] op_sel_hi:[1,0]
    dd 0xc8c6012a, 0x4c4c012b    ; 0524c: v_dual_mul_f32 v76, v42, v0 :: v_dual_mul_f32 v77, v43, v0
    dd 0xc8c60132, 0x32320133    ; 05254: v_dual_mul_f32 v50, v50, v0 :: v_dual_mul_f32 v51, v51, v0
    dd 0xc8c6013a, 0x3a3a013b    ; 0525c: v_dual_mul_f32 v58, v58, v0 :: v_dual_mul_f32 v59, v59, v0
    dd 0xcc284020, 0x0a02012c    ; 05264: v_pk_mul_f32 v[32:33], v[44:45], v[0:1] op_sel_hi:[1,0]
    dd 0xcc284022, 0x0a02012e    ; 0526c: v_pk_mul_f32 v[34:35], v[46:47], v[0:1] op_sel_hi:[1,0]
    dd 0xcc284024, 0x0a020130    ; 05274: v_pk_mul_f32 v[36:37], v[48:49], v[0:1] op_sel_hi:[1,0]
    dd 0xcc284026, 0x0a020134    ; 0527c: v_pk_mul_f32 v[38:39], v[52:53], v[0:1] op_sel_hi:[1,0]
    dd 0xcc284028, 0x0a020136    ; 05284: v_pk_mul_f32 v[40:41], v[54:55], v[0:1] op_sel_hi:[1,0]
    dd 0xcc28402a, 0x0a020138    ; 0528c: v_pk_mul_f32 v[42:43], v[56:57], v[0:1] op_sel_hi:[1,0]
    dd 0xcc28402c, 0x0a02013c    ; 05294: v_pk_mul_f32 v[44:45], v[60:61], v[0:1] op_sel_hi:[1,0]
    dd 0xcc28402e, 0x0a02013e    ; 0529c: v_pk_mul_f32 v[46:47], v[62:63], v[0:1] op_sel_hi:[1,0]
    dd 0xcc284030, 0x0a020140    ; 052a4: v_pk_mul_f32 v[48:49], v[64:65], v[0:1] op_sel_hi:[1,0]
    dd 0xd76d0000, 0x02028501    ; 052ac: v_cvt_pk_bf16_f32 v0, v1, v66
    dd 0xd76d0001, 0x02020702    ; 052b4: v_cvt_pk_bf16_f32 v1, v2, v3
    dd 0xd76d0002, 0x02020b04    ; 052bc: v_cvt_pk_bf16_f32 v2, v4, v5
    dd 0xd76d0003, 0x02020f06    ; 052c4: v_cvt_pk_bf16_f32 v3, v6, v7
    dd 0xd76d0005, 0x02021308    ; 052cc: v_cvt_pk_bf16_f32 v5, v8, v9
    dd 0xd76d0006, 0x0202170a    ; 052d4: v_cvt_pk_bf16_f32 v6, v10, v11
    dd 0xd76d0008, 0x02028f45    ; 052dc: v_cvt_pk_bf16_f32 v8, v69, v71
    dd 0xd76d0009, 0x02021f0e    ; 052e4: v_cvt_pk_bf16_f32 v9, v14, v15
    dd 0xd76d000a, 0x02022310    ; 052ec: v_cvt_pk_bf16_f32 v10, v16, v17
    dd 0xd76d000b, 0x02022712    ; 052f4: v_cvt_pk_bf16_f32 v11, v18, v19
    dd 0xd76d0004, 0x02028943    ; 052fc: v_cvt_pk_bf16_f32 v4, v67, v68
    dd 0xd76d0007, 0x02021b0c    ; 05304: v_cvt_pk_bf16_f32 v7, v12, v13
    dd 0xd76d000c, 0x02029348    ; 0530c: v_cvt_pk_bf16_f32 v12, v72, v73
    dd 0xd76d000d, 0x02022b14    ; 05314: v_cvt_pk_bf16_f32 v13, v20, v21
    dd 0xd76d000e, 0x02022f16    ; 0531c: v_cvt_pk_bf16_f32 v14, v22, v23
    dd 0xd76d000f, 0x02023318    ; 05324: v_cvt_pk_bf16_f32 v15, v24, v25
    dd 0xd76d0010, 0x0202974a    ; 0532c: v_cvt_pk_bf16_f32 v16, v74, v75
    dd 0xd76d0011, 0x0202371a    ; 05334: v_cvt_pk_bf16_f32 v17, v26, v27
    dd 0xd76d0012, 0x02023b1c    ; 0533c: v_cvt_pk_bf16_f32 v18, v28, v29
    dd 0xd76d0013, 0x02023f1e    ; 05344: v_cvt_pk_bf16_f32 v19, v30, v31
    dd 0xbf880f9f    ; 0534c: s_wait_alu depctr_va_vdst(0)
    dd 0xdb7c0020, 0x00000846    ; 05350: ds_store_b128 v70, v[8:11] offset:32
    dd 0xdb7c0000, 0x00000046    ; 05358: ds_store_b128 v70, v[0:3]
    dd 0xdb7c0010, 0x00000446    ; 05360: ds_store_b128 v70, v[4:7] offset:16
    dd 0xdb7c0030, 0x00000c46    ; 05368: ds_store_b128 v70, v[12:15] offset:48
    dd 0xdb7c0040, 0x00001046    ; 05370: ds_store_b128 v70, v[16:19] offset:64
    dd 0xbf88ff8f    ; 05378: s_wait_alu depctr_vm_vsrc(3)
    dd 0xd76d0000, 0x02029b4c    ; 0537c: v_cvt_pk_bf16_f32 v0, v76, v77
    dd 0xd76d0001, 0x02024320    ; 05384: v_cvt_pk_bf16_f32 v1, v32, v33
    dd 0xd76d0002, 0x02024722    ; 0538c: v_cvt_pk_bf16_f32 v2, v34, v35
    dd 0xd76d0003, 0x02024b24    ; 05394: v_cvt_pk_bf16_f32 v3, v36, v37
    dd 0xbf88ff8b    ; 0539c: s_wait_alu depctr_vm_vsrc(2)
    dd 0xd76d0004, 0x02026732    ; 053a0: v_cvt_pk_bf16_f32 v4, v50, v51
    dd 0xd76d0005, 0x02024f26    ; 053a8: v_cvt_pk_bf16_f32 v5, v38, v39
    dd 0xd76d0006, 0x02025328    ; 053b0: v_cvt_pk_bf16_f32 v6, v40, v41
    dd 0xd76d0007, 0x0202572a    ; 053b8: v_cvt_pk_bf16_f32 v7, v42, v43
    dd 0xbf884f9f    ; 053c0: s_wait_alu depctr_va_vdst(4)
    dd 0xdb7c0050, 0x00000046    ; 053c4: ds_store_b128 v70, v[0:3] offset:80
    dd 0xbf88ff83    ; 053cc: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd76d0000, 0x0202773a    ; 053d0: v_cvt_pk_bf16_f32 v0, v58, v59
    dd 0xd76d0001, 0x02025b2c    ; 053d8: v_cvt_pk_bf16_f32 v1, v44, v45
    dd 0xd76d0002, 0x02025f2e    ; 053e0: v_cvt_pk_bf16_f32 v2, v46, v47
    dd 0xd76d0003, 0x02026330    ; 053e8: v_cvt_pk_bf16_f32 v3, v48, v49
    dd 0xbf884f9f    ; 053f0: s_wait_alu depctr_va_vdst(4)
    dd 0xdb7c0060, 0x00000446    ; 053f4: ds_store_b128 v70, v[4:7] offset:96
    dd 0xbf880f9f    ; 053fc: s_wait_alu depctr_va_vdst(0)
    dd 0xdb7c0070, 0x00000046    ; 05400: ds_store_b128 v70, v[0:3] offset:112
    dd 0xbfc60000    ; 05408: s_wait_dscnt 0x0
    dd 0xbee9007e    ; 0540c: s_mov_b32 s105, exec_lo    ; LDS flush before the tensor store
    dd 0xbefe00bf    ; 05410: s_mov_b32 exec_lo, 63
    dd 0x7ffe0280    ; 05414: v_mov_b32_e32 v255, 0
    dd 0xbf880f9f    ; 05418: s_wait_alu depctr_va_vdst(0)
    dd 0xd8280000, 0x0000ffff    ; 0541c: ds_or_b32 v255, v255
    dd 0xbefe0069    ; 05424: s_mov_b32 exec_lo, s105
    dd 0xbfc60000    ; 05428: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 0542c: s_barrier_signal -1
    dd 0xbf94ffff    ; 05430: s_barrier_wait 0xffff
    dd 0xd0714001, 0x7c080000, 0x7c7c4004    ; 05434: tensor_store_from_lds s[4:7], s[64:71] scope:SCOPE_DEV
    dd 0x7e000000    ; 05440: v_nop
    dd 0xbfcb0000    ; 05444: s_wait_tensorcnt 0x0
    dd 0xbfb00000    ; 05448: s_endpgm
    dd 0xbe800049    ; 0544c: s_mov_b32 s0, s73
    dd 0xbf048234    ; 05450: s_cmp_lt_i32 s52, 2
    dd 0xbfa1ed04    ; 05454: s_cbranch_scc0 60676
    dd 0xbe810049    ; 05458: s_mov_b32 s1, s73
    dd 0xbf048334    ; 0545c: s_cmp_lt_i32 s52, 3
    dd 0xbfa1ed03    ; 05460: s_cbranch_scc0 60675
    dd 0xbe820049    ; 05464: s_mov_b32 s2, s73
    dd 0xbf048434    ; 05468: s_cmp_lt_i32 s52, 4
    dd 0xbfa1ed02    ; 0546c: s_cbranch_scc0 60674
    dd 0xbe830049    ; 05470: s_mov_b32 s3, s73
    dd 0xbf048534    ; 05474: s_cmp_lt_i32 s52, 5
    dd 0xbfa1ed01    ; 05478: s_cbranch_scc0 60673
    dd 0xbe840049    ; 0547c: s_mov_b32 s4, s73
    dd 0xbf048634    ; 05480: s_cmp_lt_i32 s52, 6
    dd 0xbfa1ed00    ; 05484: s_cbranch_scc0 60672
    dd 0xbe850049    ; 05488: s_mov_b32 s5, s73
    dd 0xbf048734    ; 0548c: s_cmp_lt_i32 s52, 7
    dd 0xbfa1ecff    ; 05490: s_cbranch_scc0 60671
    dd 0xbe860049    ; 05494: s_mov_b32 s6, s73
    dd 0xbf048834    ; 05498: s_cmp_lt_i32 s52, 8
    dd 0xbfa2ecfe    ; 0549c: s_cbranch_scc1 60670
    dd 0xbfa0ecfe    ; 054a0: s_branch 60670
    dd 0xbe880049    ; 054a4: s_mov_b32 s8, s73
    dd 0xbf048a34    ; 054a8: s_cmp_lt_i32 s52, 10
    dd 0xbfa1ed4a    ; 054ac: s_cbranch_scc0 60746
    dd 0xbe890049    ; 054b0: s_mov_b32 s9, s73
    dd 0xbf048b34    ; 054b4: s_cmp_lt_i32 s52, 11
    dd 0xbfa1ed49    ; 054b8: s_cbranch_scc0 60745
    dd 0xbe8a0049    ; 054bc: s_mov_b32 s10, s73
    dd 0xbf048c34    ; 054c0: s_cmp_lt_i32 s52, 12
    dd 0xbfa1ed48    ; 054c4: s_cbranch_scc0 60744
    dd 0xbe8b0049    ; 054c8: s_mov_b32 s11, s73
    dd 0xbf048d34    ; 054cc: s_cmp_lt_i32 s52, 13
    dd 0xbfa1ed47    ; 054d0: s_cbranch_scc0 60743
    dd 0xbe8c0049    ; 054d4: s_mov_b32 s12, s73
    dd 0xbf048e34    ; 054d8: s_cmp_lt_i32 s52, 14
    dd 0xbfa1ed46    ; 054dc: s_cbranch_scc0 60742
    dd 0xbe8d0049    ; 054e0: s_mov_b32 s13, s73
    dd 0xbf078f34    ; 054e4: s_cmp_lg_u32 s52, 15
    dd 0xbfa2ed45    ; 054e8: s_cbranch_scc1 60741
    dd 0xbfa0ed45    ; 054ec: s_branch 60741
    dd 0xbe800049    ; 054f0: s_mov_b32 s0, s73
    dd 0xbf048224    ; 054f4: s_cmp_lt_i32 s36, 2
    dd 0xbfa1eecd    ; 054f8: s_cbranch_scc0 61133
    dd 0xbe810049    ; 054fc: s_mov_b32 s1, s73
    dd 0xbf048324    ; 05500: s_cmp_lt_i32 s36, 3
    dd 0xbfa1eecc    ; 05504: s_cbranch_scc0 61132
    dd 0xbe820049    ; 05508: s_mov_b32 s2, s73
    dd 0xbf048424    ; 0550c: s_cmp_lt_i32 s36, 4
    dd 0xbfa1eecb    ; 05510: s_cbranch_scc0 61131
    dd 0xbe830049    ; 05514: s_mov_b32 s3, s73
    dd 0xbf048524    ; 05518: s_cmp_lt_i32 s36, 5
    dd 0xbfa1eeca    ; 0551c: s_cbranch_scc0 61130
    dd 0xbe840049    ; 05520: s_mov_b32 s4, s73
    dd 0xbf048624    ; 05524: s_cmp_lt_i32 s36, 6
    dd 0xbfa1eec9    ; 05528: s_cbranch_scc0 61129
    dd 0xbe850049    ; 0552c: s_mov_b32 s5, s73
    dd 0xbf048724    ; 05530: s_cmp_lt_i32 s36, 7
    dd 0xbfa1eec8    ; 05534: s_cbranch_scc0 61128
    dd 0xbe860049    ; 05538: s_mov_b32 s6, s73
    dd 0xbf048824    ; 0553c: s_cmp_lt_i32 s36, 8
    dd 0xbfa2eec7    ; 05540: s_cbranch_scc1 61127
    dd 0xbfa0eec7    ; 05544: s_branch 61127
    dd 0xbe880049    ; 05548: s_mov_b32 s8, s73
    dd 0xbf048a24    ; 0554c: s_cmp_lt_i32 s36, 10
    dd 0xbfa1ef0d    ; 05550: s_cbranch_scc0 61197
    dd 0xbe890049    ; 05554: s_mov_b32 s9, s73
    dd 0xbf048b24    ; 05558: s_cmp_lt_i32 s36, 11
    dd 0xbfa1ef0c    ; 0555c: s_cbranch_scc0 61196
    dd 0xbe8a0049    ; 05560: s_mov_b32 s10, s73
    dd 0xbf048c24    ; 05564: s_cmp_lt_i32 s36, 12
    dd 0xbfa1ef0b    ; 05568: s_cbranch_scc0 61195
    dd 0xbe8b0049    ; 0556c: s_mov_b32 s11, s73
    dd 0xbf048d24    ; 05570: s_cmp_lt_i32 s36, 13
    dd 0xbfa1ef0a    ; 05574: s_cbranch_scc0 61194
    dd 0xbe8c0049    ; 05578: s_mov_b32 s12, s73
    dd 0xbf048e24    ; 0557c: s_cmp_lt_i32 s36, 14
    dd 0xbfa1ef09    ; 05580: s_cbranch_scc0 61193
    dd 0xbe8d0049    ; 05584: s_mov_b32 s13, s73
    dd 0xbf078f24    ; 05588: s_cmp_lg_u32 s36, 15
    dd 0xbfa2ef08    ; 0558c: s_cbranch_scc1 61192
    dd 0xbfa0ef08    ; 05590: s_branch 61192
