; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT
; Hyper-connection seam for 385..1024 rows, N 5.
; LDS 305152 B, kernarg 216 B, code 35476 B.
bits 64

    db 0x00, 0xa8, 0x04, 0x00, 0x00, 0x00, 0x00, 0x00, 0xd8, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00
    db 0x00, 0x01, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00
    db 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0xf0, 0x0f, 0x00, 0x00
    db 0x0b, 0x00, 0x0f, 0xc0, 0x84, 0x00, 0x00, 0x00, 0x08, 0x04, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00
    times (256 - 64) db 0

    dd 0xb9800641, 0x00000001    ; 00000: s_setreg_imm32_b32 hwreg(HW_REG_WAVE_MODE, 25, 1), 1
    dd 0xbec00180    ; 00008: s_mov_b64 s[64:65], 0
    dd 0x7e000000    ; 0000c: v_nop
    dd 0xee174040, 0x00040000, 0x00000000    ; 00010: global_prefetch_b8 v0, s[64:65] scope:SCOPE_SE
    dd 0xb980081a, 0x00000002    ; 0001c: s_setreg_imm32_b32 hwreg(HW_REG_WAVE_SCHED_MODE, 0, 2), 2
    dd 0x9302ff72, 0x0004000c    ; 00024: s_bfe_u32 s2, ttmp6, 0x4000c
    dd 0x7e840500    ; 0002c: v_readfirstlane_b32 s66, v0
    dd 0x81058102    ; 00030: s_add_co_i32 s5, s2, 1
    dd 0xbf850001    ; 00034: s_clause 0x1
    dd 0xf4102080, 0xf8000060    ; 00038: s_load_b64 s[2:3], s[0:1], 0x60 nv
    dd 0xf4102e80, 0xf80000d0    ; 00040: s_load_b64 s[58:59], s[0:1], 0xd0 nv
    dd 0x8b048f72    ; 00048: s_and_b32 s4, ttmp6, 15
    dd 0x96050575    ; 0004c: s_mul_i32 s5, ttmp9, s5
    dd 0xb886199c    ; 00050: s_getreg_b32 s6, hwreg(HW_REG_IB_STS2, 6, 4)
    dd 0x81040504    ; 00054: s_add_co_i32 s4, s4, s5
    dd 0x85438542    ; 00058: s_lshr_b32 s67, s66, 5
    dd 0xbf068006    ; 0005c: s_cmp_eq_u32 s6, 0
    dd 0xbf850002    ; 00060: s_clause 0x2
    dd 0xf4101180, 0xf80000bc    ; 00064: s_load_b32 s70, s[0:1], 0xbc nv
    dd 0xf4100700, 0xf80000b0    ; 0006c: s_load_b32 s28, s[0:1], 0xb0 nv
    dd 0xf4102780, 0xf8000040    ; 00074: s_load_b64 s[30:31], s[0:1], 0x40 nv
    dd 0x98470475    ; 0007c: s_cselect_b32 s71, ttmp9, s4
    dd 0x85488742    ; 00080: s_lshr_b32 s72, s66, 7
    dd 0x8b448347    ; 00084: s_and_b32 s68, s71, 3
    dd 0x84048247    ; 00088: s_lshl_b32 s4, s71, 2
    dd 0x96058544    ; 0008c: s_mul_i32 s5, s68, 5
    dd 0x8b45ff04, 0x7ffffff0    ; 00090: s_and_b32 s69, s4, 0x7ffffff0
    dd 0x9304ff42, 0x00020005    ; 00098: s_bfe_u32 s4, s66, 0x20005
    dd 0xbead0080    ; 000a0: s_mov_b32 s45, 0
    dd 0x962cff04, 0x00005000    ; 000a4: s_mul_i32 s44, s4, 0x5000
    dd 0x81210548    ; 000ac: s_add_co_i32 s33, s72, s5
    dd 0xbe85002d    ; 000b0: s_mov_b32 s5, s45
    dd 0xbfc70000    ; 000b4: s_wait_kmcnt 0x0
    dd 0xa9822c02    ; 000b8: s_add_nc_u64 s[2:3], s[2:3], s[44:45]
    dd 0x84048a21    ; 000bc: s_lshl_b32 s4, s33, 10
    dd 0x9606ff43, 0x00001b00    ; 000c0: s_mul_i32 s6, s67, 0x1b00
    dd 0xa9b40402    ; 000c8: s_add_nc_u64 s[52:53], s[2:3], s[4:5]
    dd 0xbe9100ff, 0x00800000    ; 000cc: s_mov_b32 s17, 0x800000
    dd 0x8b02ff35, 0x01ffffff    ; 000d4: s_and_b32 s2, s53, 0x1ffffff
    dd 0xa99aff34, 0x00000080    ; 000dc: s_add_nc_u64 s[26:27], s[52:53], 0x80
    dd 0x8c0fff02, 0x80000000    ; 000e4: s_or_b32 s15, s2, 0x80000000
    dd 0x8b02ff1b, 0x01ffffff    ; 000ec: s_and_b32 s2, s27, 0x1ffffff
    dd 0xbe8c0081    ; 000f4: s_mov_b32 s12, 1
    dd 0x810dff06, 0x00028200    ; 000f8: s_add_co_i32 s13, s6, 0x28200
    dd 0xbe8e0034    ; 00100: s_mov_b32 s14, s52
    dd 0xbe9600ff, 0x00010000    ; 00104: s_mov_b32 s22, 0x10000
    dd 0xbe9500ff, 0x00014000    ; 0010c: s_mov_b32 s21, 0x14000
    dd 0xbe940098    ; 00114: s_mov_b32 s20, 24
    dd 0xbe9200ff, 0x00180000    ; 00118: s_mov_b32 s18, 0x180000
    dd 0xbe9000ff, 0x07100000    ; 00120: s_mov_b32 s16, 0x7100000
    dd 0xbe930011    ; 00128: s_mov_b32 s19, s17
    dd 0xbe97002d    ; 0012c: s_mov_b32 s23, s45
    dd 0x8119ff06, 0x00028f80    ; 00130: s_add_co_i32 s25, s6, 0x28f80
    dd 0x8c1bff02, 0x80000000    ; 00138: s_or_b32 s27, s2, 0x80000000
    dd 0x85028342    ; 00140: s_lshr_b32 s2, s66, 3
    dd 0xf4106100, 0xf8000000    ; 00144: s_load_b256 s[4:11], s[0:1], 0x0 nv
    dd 0xd0710001, 0x7c100000, 0x7c7c100c    ; 0014c: tensor_load_to_lds s[12:15], s[16:23] th:TH_LOAD_NT
    dd 0x7e000000    ; 00158: v_nop
    dd 0xbe98000c    ; 0015c: s_mov_b32 s24, s12
    dd 0x8b0c8c02    ; 00160: s_and_b32 s12, s2, 12
    dd 0x842c8821    ; 00164: s_lshl_b32 s44, s33, 8
    dd 0x8c40450c    ; 00168: s_or_b32 s64, s12, s69
    dd 0x810ec146    ; 0016c: s_add_co_i32 s14, s70, -1
    dd 0xbf044640    ; 00170: s_cmp_lt_i32 s64, s70
    dd 0xbfcb000a    ; 00174: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c100000, 0x7c7c1018    ; 00178: tensor_load_to_lds s[24:27], s[16:23] th:TH_LOAD_NT
    dd 0x7e000000    ; 00184: v_nop
    dd 0x984180c1    ; 00188: s_cselect_b32 s65, -1, 0
    dd 0x892e0e40    ; 0018c: s_min_i32 s46, s64, s14
    dd 0x8c268140    ; 00190: s_or_b32 s38, s64, 1
    dd 0x960f1c2e    ; 00194: s_mul_i32 s15, s46, s28
    dd 0x892a0e26    ; 00198: s_min_i32 s42, s38, s14
    dd 0x810f2c0f    ; 0019c: s_add_co_i32 s15, s15, s44
    dd 0x8c4a8240    ; 001a0: s_or_b32 s74, s64, 2
    dd 0x8414810f    ; 001a4: s_lshl_b32 s20, s15, 1
    dd 0x375c009f    ; 001a8: v_and_b32_e32 v174, 31, v0
    dd 0x89280e4a    ; 001ac: s_min_i32 s40, s74, s14
    dd 0x8c498340    ; 001b0: s_or_b32 s73, s64, 3
    dd 0x862b9f2a    ; 001b4: s_ashr_i32 s43, s42, 31
    dd 0x89220e49    ; 001b8: s_min_i32 s34, s73, s14
    dd 0xaa8eff2a, 0x00005000    ; 001bc: s_mul_u64 s[14:15], s[42:43], 0x5000
    dd 0x86299f28    ; 001c4: s_ashr_i32 s41, s40, 31
    dd 0xca220080, 0x93935c84    ; 001c8: v_dual_mov_b32 v147, 0 :: v_dual_lshlrev_b32 v146, 4, v174
    dd 0xbfc70000    ; 001d0: s_wait_kmcnt 0x0
    dd 0x8c19ff09, 0xfe000000    ; 001d4: s_or_b32 s25, s9, 0xfe000000
    dd 0x96091c28    ; 001dc: s_mul_i32 s9, s40, s28
    dd 0x862f9f2e    ; 001e0: s_ashr_i32 s47, s46, 31
    dd 0x8c1dff07, 0xfe000000    ; 001e4: s_or_b32 s29, s7, 0xfe000000
    dd 0xa98e2c0e    ; 001ec: s_add_nc_u64 s[14:15], s[14:15], s[44:45]
    dd 0xaa92ff28, 0x00005000    ; 001f0: s_mul_u64 s[18:19], s[40:41], 0x5000
    dd 0x96271c2a    ; 001f8: s_mul_i32 s39, s42, s28
    dd 0x86239f22    ; 001fc: s_ashr_i32 s35, s34, 31
    dd 0x96071c22    ; 00200: s_mul_i32 s7, s34, s28
    dd 0x81092c09    ; 00204: s_add_co_i32 s9, s9, s44
    dd 0xaa82ff2e, 0x00005000    ; 00208: s_mul_u64 s[2:3], s[46:47], 0x5000
    dd 0x84bc810e    ; 00210: s_lshl_b64 s[60:61], s[14:15], 1
    dd 0x81272c27    ; 00214: s_add_co_i32 s39, s39, s44
    dd 0xa98e2c12    ; 00218: s_add_nc_u64 s[14:15], s[18:19], s[44:45]
    dd 0xaa92ff22, 0x00005000    ; 0021c: s_mul_u64 s[18:19], s[34:35], 0x5000
    dd 0x81072c07    ; 00224: s_add_co_i32 s7, s7, s44
    dd 0x4a032414    ; 00228: v_add_nc_u32_e32 v1, s20, v146
    dd 0xd6460082, 0x06490209    ; 0022c: v_lshl_add_u32 v130, s9, 1, v146
    dd 0xa9822c02    ; 00234: s_add_nc_u64 s[2:3], s[2:3], s[44:45]
    dd 0x84be810e    ; 00238: s_lshl_b64 s[62:63], s[14:15], 1
    dd 0xa98e2c12    ; 0023c: s_add_nc_u64 s[14:15], s[18:19], s[44:45]
    dd 0xd6460002, 0x06490227    ; 00240: v_lshl_add_u32 v2, s39, 1, v146
    dd 0xd6460083, 0x06490207    ; 00248: v_lshl_add_u32 v131, s7, 1, v146
    dd 0x8c15ff05, 0xfe000000    ; 00250: s_or_b32 s21, s5, 0xfe000000
    dd 0x84a48102    ; 00258: s_lshl_b64 s[36:37], s[2:3], 1
    dd 0x848e810e    ; 0025c: s_lshl_b64 s[14:15], s[14:15], 1
    dd 0xbe9600ff, 0x00ffffff    ; 00260: s_mov_b32 s22, 0xffffff
    dd 0xbe940004    ; 00268: s_mov_b32 s20, s4
    dd 0x8c90fe0a, 0x00000000, 0xfe000000    ; 0026c: s_or_b64 s[16:17], s[10:11], 0xfe00000000000000
    dd 0xa982241e    ; 00278: s_add_nc_u64 s[2:3], s[30:31], s[36:37]
    dd 0xa9b03c1e    ; 0027c: s_add_nc_u64 s[48:49], s[30:31], s[60:61]
    dd 0xa9b23e1e    ; 00280: s_add_nc_u64 s[50:51], s[30:31], s[62:63]
    dd 0xa9b60e1e    ; 00284: s_add_nc_u64 s[54:55], s[30:31], s[14:15]
    dd 0xbe9c0006    ; 00288: s_mov_b32 s28, s6
    dd 0xbe9e0016    ; 0028c: s_mov_b32 s30, s22
    dd 0xbe9f002d    ; 00290: s_mov_b32 s31, s45
    dd 0xbe980008    ; 00294: s_mov_b32 s24, s8
    dd 0xbe9a0016    ; 00298: s_mov_b32 s26, s22
    dd 0xbe9b002d    ; 0029c: s_mov_b32 s27, s45
    dd 0xbe920016    ; 002a0: s_mov_b32 s18, s22
    dd 0xbe93002d    ; 002a4: s_mov_b32 s19, s45
    dd 0xbf883f9f    ; 002a8: s_wait_alu depctr_va_vdst(3)
    dd 0xc405c07c, 0x408c2872, 0x00000001    ; 002ac: buffer_load_b128 v[114:117], v1, s[20:23], null offen scope:SCOPE_SYS
    dd 0xbf881f9f    ; 002b8: s_wait_alu depctr_va_vdst(1)
    dd 0xc405c07c, 0x408c2856, 0x00000002    ; 002bc: buffer_load_b128 v[86:89], v2, s[20:23], null offen scope:SCOPE_SYS
    dd 0xbf850001    ; 002c8: s_clause 0x1
    dd 0xc405c07c, 0x408c3876, 0x00000001    ; 002cc: buffer_load_b128 v[118:121], v1, s[28:31], null offen scope:SCOPE_SYS
    dd 0xc405c07c, 0x408c385a, 0x00000002    ; 002d8: buffer_load_b128 v[90:93], v2, s[28:31], null offen scope:SCOPE_SYS
    dd 0xbf850001    ; 002e4: s_clause 0x1
    dd 0xc405c07c, 0x408c307a, 0x00000001    ; 002e8: buffer_load_b128 v[122:125], v1, s[24:27], null offen scope:SCOPE_SYS
    dd 0xc405c07c, 0x408c305e, 0x00000002    ; 002f4: buffer_load_b128 v[94:97], v2, s[24:27], null offen scope:SCOPE_SYS
    dd 0xbf850001    ; 00300: s_clause 0x1
    dd 0xc405c07c, 0x408c207e, 0x00000001    ; 00304: buffer_load_b128 v[126:129], v1, s[16:19], null offen scope:SCOPE_SYS
    dd 0xc405c07c, 0x408c2062, 0x00000002    ; 00310: buffer_load_b128 v[98:101], v2, s[16:19], null offen scope:SCOPE_SYS
    dd 0xc405c07c, 0x408c283a, 0x00000082    ; 0031c: buffer_load_b128 v[58:61], v130, s[20:23], null offen scope:SCOPE_SYS
    dd 0xbf880f9f    ; 00328: s_wait_alu depctr_va_vdst(0)
    dd 0xc405c07c, 0x408c2826, 0x00000083    ; 0032c: buffer_load_b128 v[38:41], v131, s[20:23], null offen scope:SCOPE_SYS
    dd 0xbf850001    ; 00338: s_clause 0x1
    dd 0xc405c07c, 0x408c383e, 0x00000082    ; 0033c: buffer_load_b128 v[62:65], v130, s[28:31], null offen scope:SCOPE_SYS
    dd 0xc405c07c, 0x408c3822, 0x00000083    ; 00348: buffer_load_b128 v[34:37], v131, s[28:31], null offen scope:SCOPE_SYS
    dd 0xbf850001    ; 00354: s_clause 0x1
    dd 0xc405c07c, 0x408c3042, 0x00000082    ; 00358: buffer_load_b128 v[66:69], v130, s[24:27], null offen scope:SCOPE_SYS
    dd 0xc405c07c, 0x408c300a, 0x00000083    ; 00364: buffer_load_b128 v[10:13], v131, s[24:27], null offen scope:SCOPE_SYS
    dd 0xbf850001    ; 00370: s_clause 0x1
    dd 0xc405c07c, 0x408c2046, 0x00000082    ; 00374: buffer_load_b128 v[70:73], v130, s[16:19], null offen scope:SCOPE_SYS
    dd 0xc405c07c, 0x408c2006, 0x00000083    ; 00380: buffer_load_b128 v[6:9], v131, s[16:19], null offen scope:SCOPE_SYS
    dd 0xbf85000d    ; 0038c: s_clause 0xd
    dd 0xee05c002, 0x00010012, 0x000000ae    ; 00390: global_load_b128 v[18:21], v174, s[2:3] scale_offset
    dd 0xee05c002, 0x0001006a, 0x002800ae    ; 0039c: global_load_b128 v[106:109], v174, s[2:3] offset:10240 scale_offset
    dd 0xee05c002, 0x00010066, 0x005000ae    ; 003a8: global_load_b128 v[102:105], v174, s[2:3] offset:20480 scale_offset
    dd 0xee05c002, 0x0001006e, 0x007800ae    ; 003b4: global_load_b128 v[110:113], v174, s[2:3] offset:30720 scale_offset
    dd 0xee05c030, 0x00010016, 0x000000ae    ; 003c0: global_load_b128 v[22:25], v174, s[48:49] scale_offset
    dd 0xee05c030, 0x0001004e, 0x002800ae    ; 003cc: global_load_b128 v[78:81], v174, s[48:49] offset:10240 scale_offset
    dd 0xee05c030, 0x0001004a, 0x005000ae    ; 003d8: global_load_b128 v[74:77], v174, s[48:49] offset:20480 scale_offset
    dd 0xee05c030, 0x00010052, 0x007800ae    ; 003e4: global_load_b128 v[82:85], v174, s[48:49] offset:30720 scale_offset
    dd 0xee05c032, 0x0001002a, 0x000000ae    ; 003f0: global_load_b128 v[42:45], v174, s[50:51] scale_offset
    dd 0xee05c032, 0x00010032, 0x002800ae    ; 003fc: global_load_b128 v[50:53], v174, s[50:51] offset:10240 scale_offset
    dd 0xee05c032, 0x0001002e, 0x005000ae    ; 00408: global_load_b128 v[46:49], v174, s[50:51] offset:20480 scale_offset
    dd 0xee05c032, 0x00010036, 0x007800ae    ; 00414: global_load_b128 v[54:57], v174, s[50:51] offset:30720 scale_offset
    dd 0xee05c036, 0x0001000e, 0x000000ae    ; 00420: global_load_b128 v[14:17], v174, s[54:55] scale_offset
    dd 0xee05c036, 0x0001001a, 0x002800ae    ; 0042c: global_load_b128 v[26:29], v174, s[54:55] offset:10240 scale_offset
    dd 0xbf88ff83    ; 00438: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf850001    ; 0043c: s_clause 0x1
    dd 0xee05c036, 0x00010002, 0x005000ae    ; 00440: global_load_b128 v[2:5], v174, s[54:55] offset:20480 scale_offset
    dd 0xee05c036, 0x0001001e, 0x007800ae    ; 0044c: global_load_b128 v[30:33], v174, s[54:55] offset:30720 scale_offset
    dd 0xbf10803a    ; 00458: s_cmp_eq_u64 s[58:59], 0
    dd 0x980580c1    ; 0045c: s_cselect_b32 s5, -1, 0
    dd 0xbf034640    ; 00460: s_cmp_ge_i32 s64, s70
    dd 0xbfa20010    ; 00464: s_cbranch_scc1 16
    dd 0xbfc0001d    ; 00468: s_wait_loadcnt 0x1d
    dd 0xcc084082, 0x1a02ed72    ; 0046c: v_pk_min_i16 v130, v114, v118
    dd 0xbfc00019    ; 00474: s_wait_loadcnt 0x19
    dd 0xbf870091    ; 00478: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcc314082, 0x1dfaf582    ; 0047c: v_pk_min3_i16 v130, v130, v122, v126
    dd 0xd43a006a, 0x020304ff, 0xffff8000    ; 00484: v_cmp_eq_u16_e64 vcc_lo, 0x8000, v130.l
    dd 0xbf870002    ; 00490: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd43a1002, 0x020304ff, 0xffff8000    ; 00494: v_cmp_eq_u16_e64 s2, 0x8000, v130.h op_sel:[0,1,0]
    dd 0x8c6a026a    ; 004a0: s_or_b32 vcc_lo, vcc_lo, s2
    dd 0xbfa4207b    ; 004a4: s_cbranch_vccnz 8315
    dd 0xbf850001    ; 004a8: s_clause 0x1
    dd 0xf4104400, 0xf8000048    ; 004ac: s_load_b128 s[16:19], s[0:1], 0x48 nv
    dd 0xf4102080, 0xf8000080    ; 004b4: s_load_b64 s[2:3], s[0:1], 0x80 nv
    dd 0x8b147e41    ; 004bc: s_and_b32 s20, s65, exec_lo
    dd 0xbfa10024    ; 004c0: s_cbranch_scc0 36
    dd 0xbeb000ff, 0x80008000    ; 004c4: s_mov_b32 s48, 0x80008000
    dd 0xbe970080    ; 004cc: s_mov_b32 s23, 0
    dd 0xbeb10030    ; 004d0: s_mov_b32 s49, s48
    dd 0xbeb20030    ; 004d4: s_mov_b32 s50, s48
    dd 0xbeb30030    ; 004d8: s_mov_b32 s51, s48
    dd 0xbf88ff83    ; 004dc: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7f043a30    ; 004e0: v_mov_b64_e32 v[130:131], s[48:49]
    dd 0x7f083a32    ; 004e4: v_mov_b64_e32 v[132:133], s[50:51]
    dd 0xbe9600ff, 0x00ffffff    ; 004e8: s_mov_b32 s22, 0xffffff
    dd 0xbe940004    ; 004f0: s_mov_b32 s20, s4
    dd 0xbe980008    ; 004f4: s_mov_b32 s24, s8
    dd 0xbe9a0016    ; 004f8: s_mov_b32 s26, s22
    dd 0xbe9b0017    ; 004fc: s_mov_b32 s27, s23
    dd 0xbe9c0006    ; 00500: s_mov_b32 s28, s6
    dd 0xbe9e0016    ; 00504: s_mov_b32 s30, s22
    dd 0xbe9f0017    ; 00508: s_mov_b32 s31, s23
    dd 0x8cb0fe0a, 0x00000000, 0xfe000000    ; 0050c: s_or_b64 s[48:49], s[10:11], 0xfe00000000000000
    dd 0xbeb20016    ; 00518: s_mov_b32 s50, s22
    dd 0xbeb30017    ; 0051c: s_mov_b32 s51, s23
    dd 0xbf880f9f    ; 00520: s_wait_alu depctr_va_vdst(0)
    dd 0xc407407c, 0x408c2882, 0x00000001    ; 00524: buffer_store_b128 v[130:133], v1, s[20:23], null offen scope:SCOPE_SYS
    dd 0xc407407c, 0x408c3882, 0x00000001    ; 00530: buffer_store_b128 v[130:133], v1, s[28:31], null offen scope:SCOPE_SYS
    dd 0xc407407c, 0x408c3082, 0x00000001    ; 0053c: buffer_store_b128 v[130:133], v1, s[24:27], null offen scope:SCOPE_SYS
    dd 0xc407407c, 0x408c6082, 0x00000001    ; 00548: buffer_store_b128 v[130:133], v1, s[48:51], null offen scope:SCOPE_SYS
    dd 0xbfc0001f    ; 00554: s_wait_loadcnt 0x1f
    dd 0xbfc50000    ; 00558: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 0055c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcc3d1082, 0x1a01e572    ; 00560: v_fma_mix_f32_bf16 v130, v114, 1.0, 0 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1872, 0x1a01e572    ; 00568: v_fma_mix_f32_bf16 v114, v114, 1.0, 0 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0x84308921    ; 00570: s_lshl_b32 s48, s33, 9
    dd 0xbeb10080    ; 00574: s_mov_b32 s49, 0
    dd 0xbfc0000e    ; 00578: s_wait_loadcnt 0xe
    dd 0xcf211080, 0x00000090, 0x95006a01    ; 0057c: v_dual_mov_b32 v1, 0 :: v_dual_lshlrev_b32 v149, 16, v106
    dd 0xcc3d1082, 0x1e09e576    ; 00588: v_fma_mix_f32_bf16 v130, v118, 1.0, v130 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1872, 0x1dc9e576    ; 00590: v_fma_mix_f32_bf16 v114, v118, 1.0, v114 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xbfc70000    ; 00598: s_wait_kmcnt 0x0
    dd 0xa9b83002    ; 0059c: s_add_nc_u64 s[56:57], s[2:3], s[48:49]
    dd 0xaa82ff2e, 0x00000060    ; 005a0: s_mul_u64 s[2:3], s[46:47], 0x60
    dd 0xaab2ff2e, 0x00002800    ; 005a8: s_mul_u64 s[50:51], s[46:47], 0x2800
    dd 0xcc3d1082, 0x1e09e57a    ; 005b0: v_fma_mix_f32_bf16 v130, v122, 1.0, v130 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1872, 0x1dc9e57a    ; 005b8: v_fma_mix_f32_bf16 v114, v122, 1.0, v114 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xa9820212    ; 005c0: s_add_nc_u64 s[2:3], s[18:19], s[2:3]
    dd 0xbf870112    ; 005c4: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc3d1082, 0x1e09e57e    ; 005c8: v_fma_mix_f32_bf16 v130, v126, 1.0, v130 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1872, 0x1dc9e57e    ; 005d0: v_fma_mix_f32_bf16 v114, v126, 1.0, v114 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xbf870001    ; 005d8: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd76d0072, 0x0202e582    ; 005dc: v_cvt_pk_bf16_f32 v114, v130, v114
    dd 0xbf880f9f    ; 005e4: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850005    ; 005e8: s_clause 0x5
    dd 0xee05c002, 0x00000082, 0x00000001    ; 005ec: global_load_b128 v[130:133], v1, s[2:3]
    dd 0xee05c002, 0x00000086, 0x00001001    ; 005f8: global_load_b128 v[134:137], v1, s[2:3] offset:16
    dd 0xee05c002, 0x0000008a, 0x00003001    ; 00604: global_load_b128 v[138:141], v1, s[2:3] offset:48
    dd 0xee05c002, 0x0000009a, 0x00002001    ; 00610: global_load_b128 v[154:157], v1, s[2:3] offset:32
    dd 0xee05c002, 0x0000008e, 0x00005001    ; 0061c: global_load_b128 v[142:145], v1, s[2:3] offset:80
    dd 0xee05c002, 0x000000a0, 0x00004001    ; 00628: global_load_b128 v[160:163], v1, s[2:3] offset:64
    dd 0x31282490    ; 00634: v_lshlrev_b32_e32 v148, 16, v18
    dd 0xbfc00012    ; 00638: s_wait_loadcnt 0x12
    dd 0x314adc90    ; 0063c: v_lshlrev_b32_e32 v165, 16, v110
    dd 0x3148cc90    ; 00640: v_lshlrev_b32_e32 v164, 16, v102
    dd 0xbfc50000    ; 00644: s_wait_xcnt 0x0
    dd 0x8b027e41    ; 00648: s_and_b32 s2, s65, exec_lo
    dd 0xbfc00004    ; 0064c: s_wait_loadcnt 0x4
    dd 0xcc3d0076, 0x8a030d72    ; 00650: v_fma_mix_f32_bf16 v118, v114, v134, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d007e, 0x8a030f72    ; 00658: v_fma_mix_f32_bf16 v126, v114, v135, neg(0) op_sel_hi:[1,0,0]
    dd 0xbfc00001    ; 00660: s_wait_loadcnt 0x1
    dd 0xca10019a, 0x9896018e    ; 00664: v_dual_mov_b32 v152, v154 :: v_dual_mov_b32 v151, v142
    dd 0xbfc00000    ; 0066c: s_wait_loadcnt 0x0
    dd 0x7f2c03a0    ; 00670: v_mov_b32_e32 v150, v160
    dd 0xcc3d00a9, 0x8a031172    ; 00674: v_fma_mix_f32_bf16 v169, v114, v136, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d087a, 0x8a030d72    ; 0067c: v_fma_mix_f32_bf16 v122, v114, v134, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d08a8, 0x8a030f72    ; 00684: v_fma_mix_f32_bf16 v168, v114, v135, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d08aa, 0x8a031172    ; 0068c: v_fma_mix_f32_bf16 v170, v114, v136, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc28409e, 0x1a034996    ; 00694: v_pk_mul_f32 v[158:159], v[150:151], v[164:165]
    dd 0xca10018a, 0x998e01a1    ; 0069c: v_dual_mov_b32 v153, v138 :: v_dual_mov_b32 v142, v161
    dd 0xca10019c, 0xa0a0018c    ; 006a4: v_dual_mov_b32 v160, v156 :: v_dual_mov_b32 v161, v140
    dd 0xbf870092    ; 006ac: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcc2840a6, 0x1a032998    ; 006b0: v_pk_mul_f32 v[166:167], v[152:153], v[148:149]
    dd 0x07154fa6    ; 006b8: v_add_f32_e32 v138, v166, v167
    dd 0xbf870113    ; 006bc: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc2840a6, 0x1a0329a0    ; 006c0: v_pk_mul_f32 v[166:167], v[160:161], v[148:149]
    dd 0x07153d8a    ; 006c8: v_add_f32_e32 v138, v138, v158
    dd 0xbf870112    ; 006cc: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x07194fa6    ; 006d0: v_add_f32_e32 v140, v166, v167
    dd 0x07153f8a    ; 006d4: v_add_f32_e32 v138, v138, v159
    dd 0xcc28409e, 0x1a03498e    ; 006d8: v_pk_mul_f32 v[158:159], v[142:143], v[164:165]
    dd 0xbf870092    ; 006e0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf10818a, 0x0076019b, 0x8a000076    ; 006e4: v_dual_add_f32 v118, v138, v118 :: v_dual_mov_b32 v138, v155
    dd 0xcc28409a, 0x1a03298a    ; 006f0: v_pk_mul_f32 v[154:155], v[138:139], v[148:149]
    dd 0xbf870091    ; 006f8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x0735379a    ; 006fc: v_add_f32_e32 v154, v154, v155
    dd 0x07353d9a    ; 00700: v_add_f32_e32 v154, v154, v158
    dd 0xbf870121    ; 00704: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xc9113f9a, 0x9a9e0190    ; 00708: v_dual_add_f32 v154, v154, v159 :: v_dual_mov_b32 v159, v144
    dd 0xcf2081a3, 0x000001a2, 0x9e000090    ; 00710: v_dual_mov_b32 v144, v163 :: v_dual_mov_b32 v158, v162
    dd 0x06fcfd9a    ; 0071c: v_add_f32_e32 v126, v154, v126
    dd 0xbf870092    ; 00720: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcc28409a, 0x1a03499e    ; 00724: v_pk_mul_f32 v[154:155], v[158:159], v[164:165]
    dd 0x0719358c    ; 0072c: v_add_f32_e32 v140, v140, v154
    dd 0xbf870121    ; 00730: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x0719378c    ; 00734: v_add_f32_e32 v140, v140, v155
    dd 0xcc28409a, 0x1a034990    ; 00738: v_pk_mul_f32 v[154:155], v[144:145], v[164:165]
    dd 0xcf10818c, 0x00a9019d, 0x8c0000a6    ; 00740: v_dual_add_f32 v166, v140, v169 :: v_dual_mov_b32 v140, v157
    dd 0xbf870001    ; 0074c: s_delay_alu instid0(VALU_DEP_1)
    dd 0xcc284094, 0x1a03298c    ; 00750: v_pk_mul_f32 v[148:149], v[140:141], v[148:149]
    dd 0xbe8200ff, 0xffff0000    ; 00758: s_mov_b32 s2, 0xffff0000
    dd 0xbf870481    ; 00760: s_delay_alu instid0(VALU_DEP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf112194, 0x00950002, 0x95406a94    ; 00764: v_dual_add_f32 v148, v148, v149 :: v_dual_bitop2_b32 v149, s2, v106 bitop3:0x40
    dd 0xbf870001    ; 00770: s_delay_alu instid0(VALU_DEP_1)
    dd 0x07293594    ; 00774: v_add_f32_e32 v148, v148, v154
    dd 0xbe8200ff, 0xffff0000    ; 00778: s_mov_b32 s2, 0xffff0000
    dd 0xbf870481    ; 00780: s_delay_alu instid0(VALU_DEP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf112194, 0x009b0002, 0x9a4066a4    ; 00784: v_dual_add_f32 v164, v148, v155 :: v_dual_bitop2_b32 v154, s2, v102 bitop3:0x40
    dd 0x3736dcff, 0xffff0000    ; 00790: v_and_b32_e32 v155, 0xffff0000, v110
    dd 0xbf8700a1    ; 00798: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xcc28409c, 0x1a033596    ; 0079c: v_pk_mul_f32 v[156:157], v[150:151], v[154:155]
    dd 0x372824ff, 0xffff0000    ; 007a4: v_and_b32_e32 v148, 0xffff0000, v18
    dd 0xcc2840a2, 0x1a032998    ; 007ac: v_pk_mul_f32 v[162:163], v[152:153], v[148:149]
    dd 0xbf870091    ; 007b4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x062547a2    ; 007b8: v_add_f32_e32 v18, v162, v163
    dd 0x06253912    ; 007bc: v_add_f32_e32 v18, v18, v156
    dd 0xcc2840a2, 0x1a03298a    ; 007c0: v_pk_mul_f32 v[162:163], v[138:139], v[148:149]
    dd 0xbf870092    ; 007c8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06253b12    ; 007cc: v_add_f32_e32 v18, v18, v157
    dd 0xcf111112, 0x007a0090, 0x7a006712    ; 007d0: v_dual_add_f32 v18, v18, v122 :: v_dual_lshlrev_b32 v122, 16, v103
    dd 0xbf870211    ; 007dc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd76d0066, 0x02022576    ; 007e0: v_cvt_pk_bf16_f32 v102, v118, v18
    dd 0x062547a2    ; 007e8: v_add_f32_e32 v18, v162, v163
    dd 0xcc28409c, 0x1a03358e    ; 007ec: v_pk_mul_f32 v[156:157], v[142:143], v[154:155]
    dd 0xcc3d0076, 0x8a031372    ; 007f4: v_fma_mix_f32_bf16 v118, v114, v137, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc2840a2, 0x1a0329a0    ; 007fc: v_pk_mul_f32 v[162:163], v[160:161], v[148:149]
    dd 0xcc284094, 0x1a03298c    ; 00804: v_pk_mul_f32 v[148:149], v[140:141], v[148:149]
    dd 0xcc3d0872, 0x8a031372    ; 0080c: v_fma_mix_f32_bf16 v114, v114, v137, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xbf870094    ; 00814: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf104112, 0x009c01a4, 0x76007612    ; 00818: v_dual_add_f32 v18, v18, v156 :: v_dual_add_f32 v118, v164, v118
    dd 0x06253b12    ; 00824: v_add_f32_e32 v18, v18, v157
    dd 0xcc28409c, 0x1a03359e    ; 00828: v_pk_mul_f32 v[156:157], v[158:159], v[154:155]
    dd 0xcc28409a, 0x1a033590    ; 00830: v_pk_mul_f32 v[154:155], v[144:145], v[154:155]
    dd 0xbf870093    ; 00838: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06255112    ; 0083c: v_add_f32_e32 v18, v18, v168
    dd 0xd76d006a, 0x0202257e    ; 00840: v_cvt_pk_bf16_f32 v106, v126, v18
    dd 0x062547a2    ; 00848: v_add_f32_e32 v18, v162, v163
    dd 0xbf870091    ; 0084c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06253912    ; 00850: v_add_f32_e32 v18, v18, v156
    dd 0x06253b12    ; 00854: v_add_f32_e32 v18, v18, v157
    dd 0xbf870091    ; 00858: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06255512    ; 0085c: v_add_f32_e32 v18, v18, v170
    dd 0xd76d006e, 0x020225a6    ; 00860: v_cvt_pk_bf16_f32 v110, v166, v18
    dd 0xbe8200ff, 0xffff0000    ; 00868: s_mov_b32 s2, 0xffff0000
    dd 0xbf870481    ; 00870: s_delay_alu instid0(VALU_DEP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf112194, 0x00950002, 0x94406e12    ; 00874: v_dual_add_f32 v18, v148, v149 :: v_dual_bitop2_b32 v148, s2, v110 bitop3:0x40
    dd 0xbf870001    ; 00880: s_delay_alu instid0(VALU_DEP_1)
    dd 0x06253512    ; 00884: v_add_f32_e32 v18, v18, v154
    dd 0xbe8200ff, 0xffff0000    ; 00888: s_mov_b32 s2, 0xffff0000
    dd 0xbf870481    ; 00890: s_delay_alu instid0(VALU_DEP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf112112, 0x009b0002, 0x9a406612    ; 00894: v_dual_add_f32 v18, v18, v155 :: v_dual_bitop2_b32 v154, s2, v102 bitop3:0x40
    dd 0x3736d4ff, 0xffff0000    ; 008a0: v_and_b32_e32 v155, 0xffff0000, v106
    dd 0xbf870112    ; 008a8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x0624e512    ; 008ac: v_add_f32_e32 v18, v18, v114
    dd 0xcc2840a2, 0x1a033582    ; 008b0: v_pk_mul_f32 v[162:163], v[130:131], v[154:155]
    dd 0xbf870112    ; 008b8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd76d0072, 0x02022576    ; 008bc: v_cvt_pk_bf16_f32 v114, v118, v18
    dd 0xcf1111a2, 0x00a30090, 0xa2006612    ; 008c4: v_dual_add_f32 v18, v162, v163 :: v_dual_lshlrev_b32 v162, 16, v102
    dd 0x3146d490    ; 008d0: v_lshlrev_b32_e32 v163, 16, v106
    dd 0xbf870113    ; 008d4: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x372ae4ff, 0xffff0000    ; 008d8: v_and_b32_e32 v149, 0xffff0000, v114
    dd 0xcc2840a6, 0x1a034582    ; 008e0: v_pk_mul_f32 v[166:167], v[130:131], v[162:163]
    dd 0xbf870112    ; 008e8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc28409c, 0x1a032984    ; 008ec: v_pk_mul_f32 v[156:157], v[132:133], v[148:149]
    dd 0x06ed4fa6    ; 008f4: v_add_f32_e32 v118, v166, v167
    dd 0xbf870092    ; 008f8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf111112, 0x009c0090, 0x9c006e12    ; 008fc: v_dual_add_f32 v18, v18, v156 :: v_dual_lshlrev_b32 v156, 16, v110
    dd 0xc9233b12, 0x129ce490    ; 00908: v_dual_add_f32 v18, v18, v157 :: v_dual_lshlrev_b32 v157, 16, v114
    dd 0xbf870091    ; 00910: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcc2840a4, 0x1a033984    ; 00914: v_pk_mul_f32 v[164:165], v[132:133], v[156:157]
    dd 0x06ed4976    ; 0091c: v_add_f32_e32 v118, v118, v164
    dd 0xbf870091    ; 00920: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06ed4b76    ; 00924: v_add_f32_e32 v118, v118, v165
    dd 0xd76d0012, 0x02022576    ; 00928: v_cvt_pk_bf16_f32 v18, v118, v18
    dd 0xcc3d1076, 0x1a01e573    ; 00930: v_fma_mix_f32_bf16 v118, v115, 1.0, 0 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1873, 0x1a01e573    ; 00938: v_fma_mix_f32_bf16 v115, v115, 1.0, 0 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xbf870112    ; 00940: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc3d1076, 0x1dd9e577    ; 00944: v_fma_mix_f32_bf16 v118, v119, 1.0, v118 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1873, 0x1dcde577    ; 0094c: v_fma_mix_f32_bf16 v115, v119, 1.0, v115 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0x30eed690    ; 00954: v_lshlrev_b32_e32 v119, 16, v107
    dd 0xbf870193    ; 00958: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcc3d1076, 0x1dd9e57b    ; 0095c: v_fma_mix_f32_bf16 v118, v123, 1.0, v118 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1873, 0x1dcde57b    ; 00964: v_fma_mix_f32_bf16 v115, v123, 1.0, v115 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0x30f6de90    ; 0096c: v_lshlrev_b32_e32 v123, 16, v111
    dd 0xbf870193    ; 00970: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcc3d1076, 0x1dd9e57f    ; 00974: v_fma_mix_f32_bf16 v118, v127, 1.0, v118 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1873, 0x1dcde57f    ; 0097c: v_fma_mix_f32_bf16 v115, v127, 1.0, v115 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xbf870113    ; 00984: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc28407e, 0x1a02f596    ; 00988: v_pk_mul_f32 v[126:127], v[150:151], v[122:123]
    dd 0xd76d0073, 0x0202e776    ; 00990: v_cvt_pk_bf16_f32 v115, v118, v115
    dd 0x30ec2690    ; 00998: v_lshlrev_b32_e32 v118, 16, v19
    dd 0xbf870112    ; 0099c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc3d00a6, 0x8a030d73    ; 009a0: v_fma_mix_f32_bf16 v166, v115, v134, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc2840a4, 0x1a02ed98    ; 009a8: v_pk_mul_f32 v[164:165], v[152:153], v[118:119]
    dd 0xcc3d00a8, 0x8a030f73    ; 009b0: v_fma_mix_f32_bf16 v168, v115, v135, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d00aa, 0x8a031173    ; 009b8: v_fma_mix_f32_bf16 v170, v115, v136, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d08a9, 0x8a030f73    ; 009c0: v_fma_mix_f32_bf16 v169, v115, v135, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d08a7, 0x8a030d73    ; 009c8: v_fma_mix_f32_bf16 v167, v115, v134, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0x07494ba4    ; 009d0: v_add_f32_e32 v164, v164, v165
    dd 0xcc3d08ab, 0x8a031173    ; 009d4: v_fma_mix_f32_bf16 v171, v115, v136, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xbf8700a2    ; 009dc: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x06fcfda4    ; 009e0: v_add_f32_e32 v126, v164, v126
    dd 0xcc2840a4, 0x1a02ed8a    ; 009e4: v_pk_mul_f32 v[164:165], v[138:139], v[118:119]
    dd 0xcf10417e, 0x007f01a4, 0xa400a57e    ; 009ec: v_dual_add_f32 v126, v126, v127 :: v_dual_add_f32 v164, v164, v165
    dd 0xbf8700a1    ; 009f8: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x074d4d7e    ; 009fc: v_add_f32_e32 v166, v126, v166
    dd 0xcc28407e, 0x1a02f58e    ; 00a00: v_pk_mul_f32 v[126:127], v[142:143], v[122:123]
    dd 0x06fcfda4    ; 00a08: v_add_f32_e32 v126, v164, v126
    dd 0xcc2840a4, 0x1a02eda0    ; 00a0c: v_pk_mul_f32 v[164:165], v[160:161], v[118:119]
    dd 0xcc284076, 0x1a02ed8c    ; 00a14: v_pk_mul_f32 v[118:119], v[140:141], v[118:119]
    dd 0xbf870112    ; 00a1c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcf10417e, 0x007f01a4, 0xa400a57e    ; 00a20: v_dual_add_f32 v126, v126, v127 :: v_dual_add_f32 v164, v164, v165
    dd 0x06ecef76    ; 00a2c: v_add_f32_e32 v118, v118, v119
    dd 0xbe8200ff, 0xffff0000    ; 00a30: s_mov_b32 s2, 0xffff0000
    dd 0xbf870482    ; 00a38: s_delay_alu instid0(VALU_DEP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf11217e, 0x00a80002, 0x77406ba8    ; 00a3c: v_dual_add_f32 v168, v126, v168 :: v_dual_bitop2_b32 v119, s2, v107 bitop3:0x40
    dd 0xcc28407e, 0x1a02f59e    ; 00a48: v_pk_mul_f32 v[126:127], v[158:159], v[122:123]
    dd 0xcc28407a, 0x1a02f590    ; 00a50: v_pk_mul_f32 v[122:123], v[144:145], v[122:123]
    dd 0xbf870002    ; 00a58: s_delay_alu instid0(VALU_DEP_2)
    dd 0x06fcfda4    ; 00a5c: v_add_f32_e32 v126, v164, v126
    dd 0xbe8200ff, 0xffff0000    ; 00a60: s_mov_b32 s2, 0xffff0000
    dd 0xbf870482    ; 00a68: s_delay_alu instid0(VALU_DEP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf112176, 0x007a0002, 0x7a406776    ; 00a6c: v_dual_add_f32 v118, v118, v122 :: v_dual_bitop2_b32 v122, s2, v103 bitop3:0x40
    dd 0xbf870112    ; 00a78: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x06fcff7e    ; 00a7c: v_add_f32_e32 v126, v126, v127
    dd 0x0758f776    ; 00a80: v_add_f32_e32 v172, v118, v123
    dd 0x36ec26ff, 0xffff0000    ; 00a84: v_and_b32_e32 v118, 0xffff0000, v19
    dd 0xbe8200ff, 0xffff0000    ; 00a8c: s_mov_b32 s2, 0xffff0000
    dd 0xbf870483    ; 00a94: s_delay_alu instid0(VALU_DEP_3) | instid1(SALU_CYCLE_1)
    dd 0xcf11217e, 0x00aa0002, 0x7b406faa    ; 00a98: v_dual_add_f32 v170, v126, v170 :: v_dual_bitop2_b32 v123, s2, v111 bitop3:0x40
    dd 0xbf870112    ; 00aa4: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc2840a4, 0x1a02ed98    ; 00aa8: v_pk_mul_f32 v[164:165], v[152:153], v[118:119]
    dd 0xcc28407e, 0x1a02f596    ; 00ab0: v_pk_mul_f32 v[126:127], v[150:151], v[122:123]
    dd 0xbf870122    ; 00ab8: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x06274ba4    ; 00abc: v_add_f32_e32 v19, v164, v165
    dd 0xcc2840a4, 0x1a02ed8a    ; 00ac0: v_pk_mul_f32 v[164:165], v[138:139], v[118:119]
    dd 0x0626fd13    ; 00ac8: v_add_f32_e32 v19, v19, v126
    dd 0xbf870121    ; 00acc: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x0626ff13    ; 00ad0: v_add_f32_e32 v19, v19, v127
    dd 0xcc28407e, 0x1a02f58e    ; 00ad4: v_pk_mul_f32 v[126:127], v[142:143], v[122:123]
    dd 0x06274f13    ; 00adc: v_add_f32_e32 v19, v19, v167
    dd 0xbf8700a1    ; 00ae0: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd76d0067, 0x020227a6    ; 00ae4: v_cvt_pk_bf16_f32 v103, v166, v19
    dd 0x06274ba4    ; 00aec: v_add_f32_e32 v19, v164, v165
    dd 0x0626fd13    ; 00af0: v_add_f32_e32 v19, v19, v126
    dd 0xcc2840a4, 0x1a02eda0    ; 00af4: v_pk_mul_f32 v[164:165], v[160:161], v[118:119]
    dd 0xcc284076, 0x1a02ed8c    ; 00afc: v_pk_mul_f32 v[118:119], v[140:141], v[118:119]
    dd 0xbf870093    ; 00b04: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x0626ff13    ; 00b08: v_add_f32_e32 v19, v19, v127
    dd 0x06275313    ; 00b0c: v_add_f32_e32 v19, v19, v169
    dd 0xcc28407e, 0x1a02f59e    ; 00b10: v_pk_mul_f32 v[126:127], v[158:159], v[122:123]
    dd 0xcc28407a, 0x1a02f590    ; 00b18: v_pk_mul_f32 v[122:123], v[144:145], v[122:123]
    dd 0xbf870003    ; 00b20: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd76d006b, 0x020227a8    ; 00b24: v_cvt_pk_bf16_f32 v107, v168, v19
    dd 0x06274ba4    ; 00b2c: v_add_f32_e32 v19, v164, v165
    dd 0xbe8200ff, 0xffff0000    ; 00b30: s_mov_b32 s2, 0xffff0000
    dd 0xbf870481    ; 00b38: s_delay_alu instid0(VALU_DEP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf112113, 0x007e0002, 0x7e406713    ; 00b3c: v_dual_add_f32 v19, v19, v126 :: v_dual_bitop2_b32 v126, s2, v103 bitop3:0x40
    dd 0xbf870121    ; 00b48: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x0626ff13    ; 00b4c: v_add_f32_e32 v19, v19, v127
    dd 0x36fed6ff, 0xffff0000    ; 00b50: v_and_b32_e32 v127, 0xffff0000, v107
    dd 0x06275713    ; 00b58: v_add_f32_e32 v19, v19, v171
    dd 0xbf870112    ; 00b5c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc2840a4, 0x1a02fd82    ; 00b60: v_pk_mul_f32 v[164:165], v[130:131], v[126:127]
    dd 0xd76d006f, 0x020227aa    ; 00b68: v_cvt_pk_bf16_f32 v111, v170, v19
    dd 0x0626ef76    ; 00b70: v_add_f32_e32 v19, v118, v119
    dd 0xcc3d0076, 0x8a031373    ; 00b74: v_fma_mix_f32_bf16 v118, v115, v137, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d0873, 0x8a031373    ; 00b7c: v_fma_mix_f32_bf16 v115, v115, v137, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xbf870093    ; 00b84: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x0626f513    ; 00b88: v_add_f32_e32 v19, v19, v122
    dd 0xc908edac, 0x7612f713    ; 00b8c: v_dual_add_f32 v118, v172, v118 :: v_dual_add_f32 v19, v19, v123
    dd 0xbf870091    ; 00b94: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x0626e713    ; 00b98: v_add_f32_e32 v19, v19, v115
    dd 0xd76d0073, 0x02022776    ; 00b9c: v_cvt_pk_bf16_f32 v115, v118, v19
    dd 0x36ecdeff, 0xffff0000    ; 00ba4: v_and_b32_e32 v118, 0xffff0000, v111
    dd 0xcf1111a4, 0x00a50090, 0xa5006b13    ; 00bac: v_dual_add_f32 v19, v164, v165 :: v_dual_lshlrev_b32 v165, 16, v107
    dd 0x3148ce90    ; 00bb8: v_lshlrev_b32_e32 v164, 16, v103
    dd 0xbf870114    ; 00bbc: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x36eee6ff, 0xffff0000    ; 00bc0: v_and_b32_e32 v119, 0xffff0000, v115
    dd 0xcc2840a8, 0x1a034982    ; 00bc8: v_pk_mul_f32 v[168:169], v[130:131], v[164:165]
    dd 0xbf870092    ; 00bd0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcc28407a, 0x1a02ed84    ; 00bd4: v_pk_mul_f32 v[122:123], v[132:133], v[118:119]
    dd 0xc90953a8, 0xa812f513    ; 00bdc: v_dual_add_f32 v168, v168, v169 :: v_dual_add_f32 v19, v19, v122
    dd 0xcf451090, 0x006f0090, 0xa900707a    ; 00be4: v_dual_lshlrev_b32 v122, 16, v111 :: v_dual_lshlrev_b32 v169, 16, v112
    dd 0xbf8700a2    ; 00bf0: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x0626f713    ; 00bf4: v_add_f32_e32 v19, v19, v123
    dd 0x30f6e690    ; 00bf8: v_lshlrev_b32_e32 v123, 16, v115
    dd 0xcc2840a6, 0x1a02f584    ; 00bfc: v_pk_mul_f32 v[166:167], v[132:133], v[122:123]
    dd 0xbf870091    ; 00c04: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf1111a8, 0x00a60090, 0xa80068a6    ; 00c08: v_dual_add_f32 v166, v168, v166 :: v_dual_lshlrev_b32 v168, 16, v104
    dd 0xc9234fa6, 0xa6a6d890    ; 00c14: v_dual_add_f32 v166, v166, v167 :: v_dual_lshlrev_b32 v167, 16, v108
    dd 0xbf870112    ; 00c1c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc2840aa, 0x1a035196    ; 00c20: v_pk_mul_f32 v[170:171], v[150:151], v[168:169]
    dd 0xd76d0013, 0x020227a6    ; 00c28: v_cvt_pk_bf16_f32 v19, v166, v19
    dd 0xcc3d10a6, 0x1a01e574    ; 00c30: v_fma_mix_f32_bf16 v166, v116, 1.0, 0 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1874, 0x1a01e574    ; 00c38: v_fma_mix_f32_bf16 v116, v116, 1.0, 0 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xbf870112    ; 00c40: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc3d10a6, 0x1e99e578    ; 00c44: v_fma_mix_f32_bf16 v166, v120, 1.0, v166 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1874, 0x1dd1e578    ; 00c4c: v_fma_mix_f32_bf16 v116, v120, 1.0, v116 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xbf870112    ; 00c54: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc3d10a6, 0x1e99e57c    ; 00c58: v_fma_mix_f32_bf16 v166, v124, 1.0, v166 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1874, 0x1dd1e57c    ; 00c60: v_fma_mix_f32_bf16 v116, v124, 1.0, v116 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xbf870112    ; 00c68: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc3d10a6, 0x1e99e580    ; 00c6c: v_fma_mix_f32_bf16 v166, v128, 1.0, v166 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1874, 0x1dd1e580    ; 00c74: v_fma_mix_f32_bf16 v116, v128, 1.0, v116 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xbf870121    ; 00c7c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xd76d0074, 0x0202e9a6    ; 00c80: v_cvt_pk_bf16_f32 v116, v166, v116
    dd 0x314c2890    ; 00c88: v_lshlrev_b32_e32 v166, 16, v20
    dd 0xcc3d0078, 0x8a030d74    ; 00c8c: v_fma_mix_f32_bf16 v120, v116, v134, neg(0) op_sel_hi:[1,0,0]
    dd 0xbf870002    ; 00c94: s_delay_alu instid0(VALU_DEP_2)
    dd 0xcc2840ac, 0x1a034d98    ; 00c98: v_pk_mul_f32 v[172:173], v[152:153], v[166:167]
    dd 0xcc3d0080, 0x8a030f74    ; 00ca0: v_fma_mix_f32_bf16 v128, v116, v135, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d00b0, 0x8a031174    ; 00ca8: v_fma_mix_f32_bf16 v176, v116, v136, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d087c, 0x8a030d74    ; 00cb0: v_fma_mix_f32_bf16 v124, v116, v134, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d08af, 0x8a030f74    ; 00cb8: v_fma_mix_f32_bf16 v175, v116, v135, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0x07595bac    ; 00cc0: v_add_f32_e32 v172, v172, v173
    dd 0xcc3d08b1, 0x8a031174    ; 00cc4: v_fma_mix_f32_bf16 v177, v116, v136, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xbf8700a2    ; 00ccc: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x075555ac    ; 00cd0: v_add_f32_e32 v170, v172, v170
    dd 0xcc2840ac, 0x1a034d8a    ; 00cd4: v_pk_mul_f32 v[172:173], v[138:139], v[166:167]
    dd 0xcf1041aa, 0x00ab01ac, 0xac00adaa    ; 00cdc: v_dual_add_f32 v170, v170, v171 :: v_dual_add_f32 v172, v172, v173
    dd 0xbf8700a1    ; 00ce8: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x06f0f1aa    ; 00cec: v_add_f32_e32 v120, v170, v120
    dd 0xcc2840aa, 0x1a03518e    ; 00cf0: v_pk_mul_f32 v[170:171], v[142:143], v[168:169]
    dd 0x075555ac    ; 00cf8: v_add_f32_e32 v170, v172, v170
    dd 0xcc2840ac, 0x1a034da0    ; 00cfc: v_pk_mul_f32 v[172:173], v[160:161], v[166:167]
    dd 0xcc2840a6, 0x1a034d8c    ; 00d04: v_pk_mul_f32 v[166:167], v[140:141], v[166:167]
    dd 0xbf870002    ; 00d0c: s_delay_alu instid0(VALU_DEP_2)
    dd 0xcf1041aa, 0x00ab01ac, 0xac00adaa    ; 00d10: v_dual_add_f32 v170, v170, v171 :: v_dual_add_f32 v172, v172, v173
    dd 0xbe8200ff, 0xffff0000    ; 00d1c: s_mov_b32 s2, 0xffff0000
    dd 0xbf870482    ; 00d24: s_delay_alu instid0(VALU_DEP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf1121a6, 0x00a70002, 0xa7406ca6    ; 00d28: v_dual_add_f32 v166, v166, v167 :: v_dual_bitop2_b32 v167, s2, v108 bitop3:0x40
    dd 0xbf8700b2    ; 00d34: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(VALU_DEP_1)
    dd 0x070101aa    ; 00d38: v_add_f32_e32 v128, v170, v128
    dd 0xcc2840aa, 0x1a03519e    ; 00d3c: v_pk_mul_f32 v[170:171], v[158:159], v[168:169]
    dd 0xcc2840a8, 0x1a035190    ; 00d44: v_pk_mul_f32 v[168:169], v[144:145], v[168:169]
    dd 0xcf1041ac, 0x00aa01a6, 0xa600a8aa    ; 00d4c: v_dual_add_f32 v170, v172, v170 :: v_dual_add_f32 v166, v166, v168
    dd 0xbe8200ff, 0xffff0000    ; 00d58: s_mov_b32 s2, 0xffff0000
    dd 0xbf870481    ; 00d60: s_delay_alu instid0(VALU_DEP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf1121aa, 0x00ab0002, 0xa84068aa    ; 00d64: v_dual_add_f32 v170, v170, v171 :: v_dual_bitop2_b32 v168, s2, v104 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 00d70: s_mov_b32 s2, 0xffff0000
    dd 0xbf870482    ; 00d78: s_delay_alu instid0(VALU_DEP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf1121a6, 0x00a90002, 0xa64014b2    ; 00d7c: v_dual_add_f32 v178, v166, v169 :: v_dual_bitop2_b32 v166, s2, v20 bitop3:0x40
    dd 0x3752e0ff, 0xffff0000    ; 00d88: v_and_b32_e32 v169, 0xffff0000, v112
    dd 0xbf8701a2    ; 00d90: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xcc2840ac, 0x1a034d98    ; 00d94: v_pk_mul_f32 v[172:173], v[152:153], v[166:167]
    dd 0x076161aa    ; 00d9c: v_add_f32_e32 v176, v170, v176
    dd 0xcc2840aa, 0x1a035196    ; 00da0: v_pk_mul_f32 v[170:171], v[150:151], v[168:169]
    dd 0xbf870123    ; 00da8: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x06295bac    ; 00dac: v_add_f32_e32 v20, v172, v173
    dd 0xcc2840ac, 0x1a034d8a    ; 00db0: v_pk_mul_f32 v[172:173], v[138:139], v[166:167]
    dd 0x06295514    ; 00db8: v_add_f32_e32 v20, v20, v170
    dd 0xbf870121    ; 00dbc: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x06295714    ; 00dc0: v_add_f32_e32 v20, v20, v171
    dd 0xcc2840aa, 0x1a03518e    ; 00dc4: v_pk_mul_f32 v[170:171], v[142:143], v[168:169]
    dd 0x0628f914    ; 00dcc: v_add_f32_e32 v20, v20, v124
    dd 0xbf870001    ; 00dd0: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd76d0068, 0x02022978    ; 00dd4: v_cvt_pk_bf16_f32 v104, v120, v20
    dd 0x06295bac    ; 00ddc: v_add_f32_e32 v20, v172, v173
    dd 0xcc2840ac, 0x1a034da0    ; 00de0: v_pk_mul_f32 v[172:173], v[160:161], v[166:167]
    dd 0xcc2840a6, 0x1a034d8c    ; 00de8: v_pk_mul_f32 v[166:167], v[140:141], v[166:167]
    dd 0xcc3d0078, 0x8a031374    ; 00df0: v_fma_mix_f32_bf16 v120, v116, v137, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d0874, 0x8a031374    ; 00df8: v_fma_mix_f32_bf16 v116, v116, v137, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xbf870092    ; 00e00: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf104114, 0x00aa01b2, 0x78007814    ; 00e04: v_dual_add_f32 v20, v20, v170 :: v_dual_add_f32 v120, v178, v120
    dd 0x06295714    ; 00e10: v_add_f32_e32 v20, v20, v171
    dd 0xcc2840aa, 0x1a03519e    ; 00e14: v_pk_mul_f32 v[170:171], v[158:159], v[168:169]
    dd 0xcc2840a8, 0x1a035190    ; 00e1c: v_pk_mul_f32 v[168:169], v[144:145], v[168:169]
    dd 0xbf870093    ; 00e24: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06295f14    ; 00e28: v_add_f32_e32 v20, v20, v175
    dd 0xd76d006c, 0x02022980    ; 00e2c: v_cvt_pk_bf16_f32 v108, v128, v20
    dd 0x06295bac    ; 00e34: v_add_f32_e32 v20, v172, v173
    dd 0xbe8200ff, 0xffff0000    ; 00e38: s_mov_b32 s2, 0xffff0000
    dd 0xbf870481    ; 00e40: s_delay_alu instid0(VALU_DEP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf112114, 0x00aa0002, 0xaa406814    ; 00e44: v_dual_add_f32 v20, v20, v170 :: v_dual_bitop2_b32 v170, s2, v104 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 00e50: s_mov_b32 s2, 0xffff0000
    dd 0xbf870481    ; 00e58: s_delay_alu instid0(VALU_DEP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf112114, 0x00ab0002, 0xab406c14    ; 00e5c: v_dual_add_f32 v20, v20, v171 :: v_dual_bitop2_b32 v171, s2, v108 bitop3:0x40
    dd 0xbf870111    ; 00e68: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x06296314    ; 00e6c: v_add_f32_e32 v20, v20, v177
    dd 0xcc2840ac, 0x1a035582    ; 00e70: v_pk_mul_f32 v[172:173], v[130:131], v[170:171]
    dd 0xbf870002    ; 00e78: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd76d0070, 0x020229b0    ; 00e7c: v_cvt_pk_bf16_f32 v112, v176, v20
    dd 0xbe8200ff, 0xffff0000    ; 00e84: s_mov_b32 s2, 0xffff0000
    dd 0xbf870481    ; 00e8c: s_delay_alu instid0(VALU_DEP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf1121a6, 0x00a70002, 0xa6407014    ; 00e90: v_dual_add_f32 v20, v166, v167 :: v_dual_bitop2_b32 v166, s2, v112 bitop3:0x40
    dd 0xbf870091    ; 00e9c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06295114    ; 00ea0: v_add_f32_e32 v20, v20, v168
    dd 0x06295314    ; 00ea4: v_add_f32_e32 v20, v20, v169
    dd 0xbf870091    ; 00ea8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x0628e914    ; 00eac: v_add_f32_e32 v20, v20, v116
    dd 0xd76d0074, 0x02022978    ; 00eb0: v_cvt_pk_bf16_f32 v116, v120, v20
    dd 0xc9235bac, 0x14acd890    ; 00eb8: v_dual_add_f32 v20, v172, v173 :: v_dual_lshlrev_b32 v173, 16, v108
    dd 0x3158d090    ; 00ec0: v_lshlrev_b32_e32 v172, 16, v104
    dd 0xbf870113    ; 00ec4: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x374ee8ff, 0xffff0000    ; 00ec8: v_and_b32_e32 v167, 0xffff0000, v116
    dd 0xcc2840b2, 0x1a035982    ; 00ed0: v_pk_mul_f32 v[178:179], v[130:131], v[172:173]
    dd 0xbf870092    ; 00ed8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcc2840a8, 0x1a034d84    ; 00edc: v_pk_mul_f32 v[168:169], v[132:133], v[166:167]
    dd 0xcf1041b2, 0x00b30114, 0x1400a878    ; 00ee4: v_dual_add_f32 v120, v178, v179 :: v_dual_add_f32 v20, v20, v168
    dd 0xbf8700a1    ; 00ef0: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xcf444090, 0x00700114, 0x1400a9a8    ; 00ef4: v_dual_lshlrev_b32 v168, 16, v112 :: v_dual_add_f32 v20, v20, v169
    dd 0x3152e890    ; 00f00: v_lshlrev_b32_e32 v169, 16, v116
    dd 0xcc2840b0, 0x1a035184    ; 00f04: v_pk_mul_f32 v[176:177], v[132:133], v[168:169]
    dd 0xbf870091    ; 00f0c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06f16178    ; 00f10: v_add_f32_e32 v120, v120, v176
    dd 0x06f16378    ; 00f14: v_add_f32_e32 v120, v120, v177
    dd 0xbf870131    ; 00f18: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0xd76d0014, 0x02022978    ; 00f1c: v_cvt_pk_bf16_f32 v20, v120, v20
    dd 0xcc3d1078, 0x1a01e575    ; 00f24: v_fma_mix_f32_bf16 v120, v117, 1.0, 0 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1875, 0x1a01e575    ; 00f2c: v_fma_mix_f32_bf16 v117, v117, 1.0, 0 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1078, 0x1de1e579    ; 00f34: v_fma_mix_f32_bf16 v120, v121, 1.0, v120 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xbf8701a2    ; 00f3c: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xcc3d1875, 0x1dd5e579    ; 00f40: v_fma_mix_f32_bf16 v117, v121, 1.0, v117 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0x30f2da90    ; 00f48: v_lshlrev_b32_e32 v121, 16, v109
    dd 0xcc3d1078, 0x1de1e57d    ; 00f4c: v_fma_mix_f32_bf16 v120, v125, 1.0, v120 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xbf8701a3    ; 00f54: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xcc3d1875, 0x1dd5e57d    ; 00f58: v_fma_mix_f32_bf16 v117, v125, 1.0, v117 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0x30fae290    ; 00f60: v_lshlrev_b32_e32 v125, 16, v113
    dd 0xcc3d1078, 0x1de1e581    ; 00f64: v_fma_mix_f32_bf16 v120, v129, 1.0, v120 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xbf870093    ; 00f6c: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcc3d1875, 0x1dd5e581    ; 00f70: v_fma_mix_f32_bf16 v117, v129, 1.0, v117 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xd76d0075, 0x0202eb78    ; 00f78: v_cvt_pk_bf16_f32 v117, v120, v117
    dd 0x30f02a90    ; 00f80: v_lshlrev_b32_e32 v120, 16, v21
    dd 0xbf870002    ; 00f84: s_delay_alu instid0(VALU_DEP_2)
    dd 0xcc3d00af, 0x8a030d75    ; 00f88: v_fma_mix_f32_bf16 v175, v117, v134, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d08b0, 0x8a030d75    ; 00f90: v_fma_mix_f32_bf16 v176, v117, v134, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d00b1, 0x8a030f75    ; 00f98: v_fma_mix_f32_bf16 v177, v117, v135, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d08b2, 0x8a030f75    ; 00fa0: v_fma_mix_f32_bf16 v178, v117, v135, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0x30f8d290    ; 00fa8: v_lshlrev_b32_e32 v124, 16, v105
    dd 0xcc284086, 0x1a02f198    ; 00fac: v_pk_mul_f32 v[134:135], v[152:153], v[120:121]
    dd 0xcc3d00b3, 0x8a031175    ; 00fb4: v_fma_mix_f32_bf16 v179, v117, v136, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d0888, 0x8a031175    ; 00fbc: v_fma_mix_f32_bf16 v136, v117, v136, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xbf870214    ; 00fc4: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xcc284080, 0x1a02f996    ; 00fc8: v_pk_mul_f32 v[128:129], v[150:151], v[124:125]
    dd 0x070d0f86    ; 00fd0: v_add_f32_e32 v134, v134, v135
    dd 0xbf8700a1    ; 00fd4: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x07010186    ; 00fd8: v_add_f32_e32 v128, v134, v128
    dd 0xcc284086, 0x1a02f18a    ; 00fdc: v_pk_mul_f32 v[134:135], v[138:139], v[120:121]
    dd 0xcf104180, 0x00810186, 0x86008780    ; 00fe4: v_dual_add_f32 v128, v128, v129 :: v_dual_add_f32 v134, v134, v135
    dd 0xbf8700a1    ; 00ff0: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x075f5f80    ; 00ff4: v_add_f32_e32 v175, v128, v175
    dd 0xcc284080, 0x1a02f98e    ; 00ff8: v_pk_mul_f32 v[128:129], v[142:143], v[124:125]
    dd 0x07010186    ; 01000: v_add_f32_e32 v128, v134, v128
    dd 0xcc284086, 0x1a02f1a0    ; 01004: v_pk_mul_f32 v[134:135], v[160:161], v[120:121]
    dd 0xcc284078, 0x1a02f18c    ; 0100c: v_pk_mul_f32 v[120:121], v[140:141], v[120:121]
    dd 0xbf870112    ; 01014: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcf104180, 0x00810186, 0x86008780    ; 01018: v_dual_add_f32 v128, v128, v129 :: v_dual_add_f32 v134, v134, v135
    dd 0x06f0f378    ; 01024: v_add_f32_e32 v120, v120, v121
    dd 0x36f2daff, 0xffff0000    ; 01028: v_and_b32_e32 v121, 0xffff0000, v109
    dd 0xbf870133    ; 01030: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0x07636380    ; 01034: v_add_f32_e32 v177, v128, v177
    dd 0xcc284080, 0x1a02f99e    ; 01038: v_pk_mul_f32 v[128:129], v[158:159], v[124:125]
    dd 0xcc28407c, 0x1a02f990    ; 01040: v_pk_mul_f32 v[124:125], v[144:145], v[124:125]
    dd 0x07010186    ; 01048: v_add_f32_e32 v128, v134, v128
    dd 0xbe8200ff, 0xffff0000    ; 0104c: s_mov_b32 s2, 0xffff0000
    dd 0xbf870482    ; 01054: s_delay_alu instid0(VALU_DEP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf112178, 0x007c0002, 0x7c406978    ; 01058: v_dual_add_f32 v120, v120, v124 :: v_dual_bitop2_b32 v124, s2, v105 bitop3:0x40
    dd 0xbf870112    ; 01064: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x07010380    ; 01068: v_add_f32_e32 v128, v128, v129
    dd 0x0768fb78    ; 0106c: v_add_f32_e32 v180, v120, v125
    dd 0x36f02aff, 0xffff0000    ; 01070: v_and_b32_e32 v120, 0xffff0000, v21
    dd 0xbe8200ff, 0xffff0000    ; 01078: s_mov_b32 s2, 0xffff0000
    dd 0xbf870483    ; 01080: s_delay_alu instid0(VALU_DEP_3) | instid1(SALU_CYCLE_1)
    dd 0xcf112180, 0x00b30002, 0x7d4071b3    ; 01084: v_dual_add_f32 v179, v128, v179 :: v_dual_bitop2_b32 v125, s2, v113 bitop3:0x40
    dd 0xbf870112    ; 01090: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc284086, 0x1a02f198    ; 01094: v_pk_mul_f32 v[134:135], v[152:153], v[120:121]
    dd 0xcc284080, 0x1a02f996    ; 0109c: v_pk_mul_f32 v[128:129], v[150:151], v[124:125]
    dd 0xbf870122    ; 010a4: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x062b0f86    ; 010a8: v_add_f32_e32 v21, v134, v135
    dd 0xcc284086, 0x1a02f18a    ; 010ac: v_pk_mul_f32 v[134:135], v[138:139], v[120:121]
    dd 0x062b0115    ; 010b4: v_add_f32_e32 v21, v21, v128
    dd 0xbf870121    ; 010b8: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x062b0315    ; 010bc: v_add_f32_e32 v21, v21, v129
    dd 0xcc284080, 0x1a02f98e    ; 010c0: v_pk_mul_f32 v[128:129], v[142:143], v[124:125]
    dd 0x062b6115    ; 010c8: v_add_f32_e32 v21, v21, v176
    dd 0xbf8701c1    ; 010cc: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_3)
    dd 0xd76d0069, 0x02022baf    ; 010d0: v_cvt_pk_bf16_f32 v105, v175, v21
    dd 0x062b0f86    ; 010d8: v_add_f32_e32 v21, v134, v135
    dd 0xcc284086, 0x1a02f1a0    ; 010dc: v_pk_mul_f32 v[134:135], v[160:161], v[120:121]
    dd 0xcc284078, 0x1a02f18c    ; 010e4: v_pk_mul_f32 v[120:121], v[140:141], v[120:121]
    dd 0x062b0115    ; 010ec: v_add_f32_e32 v21, v21, v128
    dd 0xbf8701b1    ; 010f0: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_3)
    dd 0x062b0315    ; 010f4: v_add_f32_e32 v21, v21, v129
    dd 0xcc284080, 0x1a02f99e    ; 010f8: v_pk_mul_f32 v[128:129], v[158:159], v[124:125]
    dd 0xcc28407c, 0x1a02f990    ; 01100: v_pk_mul_f32 v[124:125], v[144:145], v[124:125]
    dd 0x062b6515    ; 01108: v_add_f32_e32 v21, v21, v178
    dd 0xbf870001    ; 0110c: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd76d006d, 0x02022bb1    ; 01110: v_cvt_pk_bf16_f32 v109, v177, v21
    dd 0x062b0f86    ; 01118: v_add_f32_e32 v21, v134, v135
    dd 0xbe8200ff, 0xffff0000    ; 0111c: s_mov_b32 s2, 0xffff0000
    dd 0xbf870481    ; 01124: s_delay_alu instid0(VALU_DEP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf112115, 0x00800002, 0x80406915    ; 01128: v_dual_add_f32 v21, v21, v128 :: v_dual_bitop2_b32 v128, s2, v105 bitop3:0x40
    dd 0xbf870001    ; 01134: s_delay_alu instid0(VALU_DEP_1)
    dd 0x062b0315    ; 01138: v_add_f32_e32 v21, v21, v129
    dd 0xbe8200ff, 0xffff0000    ; 0113c: s_mov_b32 s2, 0xffff0000
    dd 0xbf870481    ; 01144: s_delay_alu instid0(VALU_DEP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf112115, 0x00880002, 0x81406d15    ; 01148: v_dual_add_f32 v21, v21, v136 :: v_dual_bitop2_b32 v129, s2, v109 bitop3:0x40
    dd 0xbf870111    ; 01154: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc284086, 0x1a030182    ; 01158: v_pk_mul_f32 v[134:135], v[130:131], v[128:129]
    dd 0xd76d0071, 0x02022bb3    ; 01160: v_cvt_pk_bf16_f32 v113, v179, v21
    dd 0x062af378    ; 01168: v_add_f32_e32 v21, v120, v121
    dd 0xcc3d0078, 0x8a031375    ; 0116c: v_fma_mix_f32_bf16 v120, v117, v137, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d0875, 0x8a031375    ; 01174: v_fma_mix_f32_bf16 v117, v117, v137, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xbf870093    ; 0117c: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x062af915    ; 01180: v_add_f32_e32 v21, v21, v124
    dd 0xc908f1b4, 0x7814fb15    ; 01184: v_dual_add_f32 v120, v180, v120 :: v_dual_add_f32 v21, v21, v125
    dd 0xbf870091    ; 0118c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x062aeb15    ; 01190: v_add_f32_e32 v21, v21, v117
    dd 0xd76d0075, 0x02022b78    ; 01194: v_cvt_pk_bf16_f32 v117, v120, v21
    dd 0x36f0e2ff, 0xffff0000    ; 0119c: v_and_b32_e32 v120, 0xffff0000, v113
    dd 0xcf111186, 0x00870090, 0x87006d15    ; 011a4: v_dual_add_f32 v21, v134, v135 :: v_dual_lshlrev_b32 v135, 16, v109
    dd 0x310cd290    ; 011b0: v_lshlrev_b32_e32 v134, 16, v105
    dd 0xbf870114    ; 011b4: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x36f2eaff, 0xffff0000    ; 011b8: v_and_b32_e32 v121, 0xffff0000, v117
    dd 0xcc284082, 0x1a030d82    ; 011c0: v_pk_mul_f32 v[130:131], v[130:131], v[134:135]
    dd 0xbf870092    ; 011c8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcc28407c, 0x1a02f184    ; 011cc: v_pk_mul_f32 v[124:125], v[132:133], v[120:121]
    dd 0xc9090782, 0x8214f915    ; 011d4: v_dual_add_f32 v130, v130, v131 :: v_dual_add_f32 v21, v21, v124
    dd 0x30f8e290    ; 011dc: v_lshlrev_b32_e32 v124, 16, v113
    dd 0xbf8700a2    ; 011e0: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x062afb15    ; 011e4: v_add_f32_e32 v21, v21, v125
    dd 0x30faea90    ; 011e8: v_lshlrev_b32_e32 v125, 16, v117
    dd 0xcc284084, 0x1a02f984    ; 011ec: v_pk_mul_f32 v[132:133], v[132:133], v[124:125]
    dd 0xbf870091    ; 011f4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x07050982    ; 011f8: v_add_f32_e32 v130, v130, v132
    dd 0x07050b82    ; 011fc: v_add_f32_e32 v130, v130, v133
    dd 0xbf870001    ; 01200: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd76d0015, 0x02022b82    ; 01204: v_cvt_pk_bf16_f32 v21, v130, v21
    dd 0xbfa10017    ; 0120c: s_cbranch_scc0 23
    dd 0xa9822410    ; 01210: s_add_nc_u64 s[2:3], s[16:17], s[36:37]
    dd 0xbf8704a9    ; 01214: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x51052402    ; 01218: v_add_nc_u64_e32 v[130:131], s[2:3], v[146:147]
    dd 0xa9823238    ; 0121c: s_add_nc_u64 s[2:3], s[56:57], s[50:51]
    dd 0x51092402    ; 01220: v_add_nc_u64_e32 v[132:133], s[2:3], v[146:147]
    dd 0xbf881f9f    ; 01224: s_wait_alu depctr_va_vdst(1)
    dd 0xbf850003    ; 01228: s_clause 0x3
    dd 0xee07407c, 0x33000000, 0x00000082    ; 0122c: global_store_b128 v[130:131], v[102:105], off
    dd 0xee07407c, 0x35000000, 0x00280082    ; 01238: global_store_b128 v[130:131], v[106:109], off offset:10240
    dd 0xee07407c, 0x37000000, 0x00500082    ; 01244: global_store_b128 v[130:131], v[110:113], off offset:20480
    dd 0xee07407c, 0x39000000, 0x00780082    ; 01250: global_store_b128 v[130:131], v[114:117], off offset:30720
    dd 0xbf880f9f    ; 0125c: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x09000000, 0x00000084    ; 01260: global_store_b128 v[132:133], v[18:21], off
    dd 0xbfc50001    ; 0126c: s_wait_xcnt 0x1
    dd 0xbf88ff83    ; 01270: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf0c319a, 0x009a019b, 0x83009b01    ; 01274: v_dual_mul_f32 v1, v154, v154 :: v_dual_mul_f32 v131, v155, v155
    dd 0xbfc50000    ; 01280: s_wait_xcnt 0x0
    dd 0xcf0c31a2, 0x00a20194, 0x84009482    ; 01284: v_dual_mul_f32 v130, v162, v162 :: v_dual_mul_f32 v132, v148, v148
    dd 0xc8c747a3, 0x8589399c    ; 01290: v_dual_mul_f32 v133, v163, v163 :: v_dual_mul_f32 v136, v156, v156
    dd 0xc8c73b9d, 0x897efd7e    ; 01298: v_dual_mul_f32 v137, v157, v157 :: v_dual_mul_f32 v126, v126, v126
    dd 0xbf8701b3    ; 012a0: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(VALU_DEP_3)
    dd 0x06030501    ; 012a4: v_add_f32_e32 v1, v1, v130
    dd 0xc8c72b95, 0x828b49a4    ; 012a8: v_dual_mul_f32 v130, v149, v149 :: v_dual_mul_f32 v139, v164, v164
    dd 0xc8c6ff7f, 0x7f76ed76    ; 012b0: v_dual_mul_f32 v127, v127, v127 :: v_dual_mul_f32 v118, v118, v118
    dd 0x06030b01    ; 012b8: v_add_f32_e32 v1, v1, v133
    dd 0xcc3d008a, 0x9a022512    ; 012bc: v_fma_mix_f32_bf16 v138, v18, v18, neg(0) op_sel_hi:[1,1,0]
    dd 0xbf870004    ; 012c4: s_delay_alu instid0(VALU_DEP_4)
    dd 0x06fd177e    ; 012c8: v_add_f32_e32 v126, v126, v139
    dd 0x10eeef77    ; 012cc: v_mul_f32_e32 v119, v119, v119
    dd 0xcc3d1885, 0x9a022512    ; 012d0: v_fma_mix_f32_bf16 v133, v18, v18, neg(0) op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0x06020383    ; 012d8: v_add_f32_e32 v1, v131, v1
    dd 0xc8c74ba5, 0x837af57a    ; 012dc: v_dual_mul_f32 v131, v165, v165 :: v_dual_mul_f32 v122, v122, v122
    dd 0x10f6f77b    ; 012e4: v_mul_f32_e32 v123, v123, v123
    dd 0xbf044626    ; 012e8: s_cmp_lt_i32 s38, s70
    dd 0xbf870132    ; 012ec: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0xc9091101, 0x017f077e    ; 012f0: v_dual_add_f32 v1, v1, v136 :: v_dual_add_f32 v126, v126, v131
    dd 0xc8c755aa, 0x83895bad    ; 012f8: v_dual_mul_f32 v131, v170, v170 :: v_dual_mul_f32 v136, v173, v173
    dd 0x982f80c1    ; 01300: s_cselect_b32 s47, -1, 0
    dd 0x06020384    ; 01304: v_add_f32_e32 v1, v132, v1
    dd 0xbf8701a3    ; 01308: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xcf0c41ac, 0x00ac017f, 0x7e007e84    ; 0130c: v_dual_mul_f32 v132, v172, v172 :: v_dual_add_f32 v126, v127, v126
    dd 0xc8c70180, 0x7f810d86    ; 01318: v_dual_mul_f32 v127, v128, v128 :: v_dual_mul_f32 v128, v134, v134
    dd 0x06031301    ; 01320: v_add_f32_e32 v1, v1, v137
    dd 0x070b0b8a    ; 01324: v_add_f32_e32 v133, v138, v133
    dd 0xbf870194    ; 01328: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf10417e, 0x007a0183, 0x7e00847a    ; 0132c: v_dual_add_f32 v122, v126, v122 :: v_dual_add_f32 v126, v131, v132
    dd 0xcf10417f, 0x00800182, 0x0100017f    ; 01338: v_dual_add_f32 v127, v127, v128 :: v_dual_add_f32 v1, v130, v1
    dd 0xbf870192    ; 01344: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf0c4187, 0x00870176, 0x76007a82    ; 01348: v_dual_mul_f32 v130, v135, v135 :: v_dual_add_f32 v118, v118, v122
    dd 0xcf0c41ab, 0x00ab017e, 0x7e00887a    ; 01354: v_dual_mul_f32 v122, v171, v171 :: v_dual_add_f32 v126, v126, v136
    dd 0xbf870192    ; 01360: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xc8c90381, 0x807f057f    ; 01364: v_dual_mul_f32 v128, v129, v129 :: v_dual_add_f32 v127, v127, v130
    dd 0xc906f776, 0x767b51a8    ; 0136c: v_dual_add_f32 v118, v118, v123 :: v_dual_mul_f32 v123, v168, v168
    dd 0xbf870113    ; 01374: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcf10317a, 0x007e017c, 0x7c007c7a    ; 01378: v_dual_add_f32 v122, v122, v126 :: v_dual_mul_f32 v124, v124, v124
    dd 0xcf104180, 0x007f0177, 0x7600767e    ; 01384: v_dual_add_f32 v126, v128, v127 :: v_dual_add_f32 v118, v119, v118
    dd 0x10ef4da6    ; 01390: v_mul_f32_e32 v119, v166, v166
    dd 0xbf870193    ; 01394: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf10317a, 0x007b0178, 0x7800787a    ; 01398: v_dual_add_f32 v122, v122, v123 :: v_dual_mul_f32 v120, v120, v120
    dd 0xc906f97e, 0x7b7f53a9    ; 013a4: v_dual_add_f32 v123, v126, v124 :: v_dual_mul_f32 v126, v169, v169
    dd 0xcc3d007c, 0x9a022713    ; 013ac: v_fma_mix_f32_bf16 v124, v19, v19, neg(0) op_sel_hi:[1,1,0]
    dd 0xbf870193    ; 013b4: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xc906f577, 0x777afb7d    ; 013b8: v_dual_add_f32 v119, v119, v122 :: v_dual_mul_f32 v122, v125, v125
    dd 0x06f0f778    ; 013c0: v_add_f32_e32 v120, v120, v123
    dd 0xcc3d187b, 0x9a022713    ; 013c4: v_fma_mix_f32_bf16 v123, v19, v19, neg(0) op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcf0c31a7, 0x00a70179, 0x7900797d    ; 013cc: v_dual_mul_f32 v125, v167, v167 :: v_dual_mul_f32 v121, v121, v121
    dd 0xbf870214    ; 013d8: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x06eefd77    ; 013dc: v_add_f32_e32 v119, v119, v126
    dd 0x06f0f578    ; 013e0: v_add_f32_e32 v120, v120, v122
    dd 0xbf870234    ; 013e4: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_2) | instid1(VALU_DEP_4)
    dd 0xcf10817c, 0x007b0176, 0x7c00007a    ; 013e8: v_dual_add_f32 v122, v124, v123 :: v_dual_mov_b32 v124, v118
    dd 0x7ef60301    ; 013f4: v_mov_b32_e32 v123, v1
    dd 0xcc3d187f, 0x9a022914    ; 013f8: v_fma_mix_f32_bf16 v127, v20, v20, neg(0) op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0x06f0f179    ; 01400: v_add_f32_e32 v120, v121, v120
    dd 0x06eeef7d    ; 01404: v_add_f32_e32 v119, v125, v119
    dd 0xcc3d0079, 0x9a022914    ; 01408: v_fma_mix_f32_bf16 v121, v20, v20, neg(0) op_sel_hi:[1,1,0]
    dd 0x7ef602e9, 0x0000007b    ; 01410: v_mov_b32_dpp v123, v123 dpp8:[0,0,0,0,0,0,0,0]
    dd 0x7ef802e9, 0x0000007c    ; 01418: v_mov_b32_dpp v124, v124 dpp8:[0,0,0,0,0,0,0,0]
    dd 0xbf870194    ; 01420: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xca100178, 0x7e7c0177    ; 01424: v_dual_mov_b32 v126, v120 :: v_dual_mov_b32 v125, v119
    dd 0xca080101, 0x807af680    ; 0142c: v_dual_mov_b32 v128, v1 :: v_dual_add_f32 v123, 0, v123
    dd 0xbf870193    ; 01434: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x06f8f880    ; 01438: v_add_f32_e32 v124, 0, v124
    dd 0x7efc02e9, 0x0000007e    ; 0143c: v_mov_b32_dpp v126, v126 dpp8:[0,0,0,0,0,0,0,0]
    dd 0xbf8701b4    ; 01444: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_2) | instid1(VALU_DEP_3)
    dd 0x7efa02e9, 0x0000007d    ; 01448: v_mov_b32_dpp v125, v125 dpp8:[0,0,0,0,0,0,0,0]
    dd 0xcf108179, 0x007f0176, 0x7f000079    ; 01450: v_dual_add_f32 v121, v121, v127 :: v_dual_mov_b32 v127, v118
    dd 0x7f0002e9, 0x24924980    ; 0145c: v_mov_b32_dpp v128, v128 dpp8:[1,1,1,1,1,1,1,1]
    dd 0xc908fd7c, 0x7c7afb7b    ; 01464: v_dual_add_f32 v124, v124, v126 :: v_dual_add_f32 v123, v123, v125
    dd 0x7efa0377    ; 0146c: v_mov_b32_e32 v125, v119
    dd 0xbf870004    ; 01470: s_delay_alu instid0(VALU_DEP_4)
    dd 0x7efe02e9, 0x2492497f    ; 01474: v_mov_b32_dpp v127, v127 dpp8:[1,1,1,1,1,1,1,1]
    dd 0x7efc0378    ; 0147c: v_mov_b32_e32 v126, v120
    dd 0xcc3d0081, 0x9a022b15    ; 01480: v_fma_mix_f32_bf16 v129, v21, v21, neg(0) op_sel_hi:[1,1,0]
    dd 0x06f7017b    ; 01488: v_add_f32_e32 v123, v123, v128
    dd 0x7efa02e9, 0x2492497d    ; 0148c: v_mov_b32_dpp v125, v125 dpp8:[1,1,1,1,1,1,1,1]
    dd 0xc910ff7c, 0x7c7e0101    ; 01494: v_dual_add_f32 v124, v124, v127 :: v_dual_mov_b32 v127, v1
    dd 0x7efc02e9, 0x2492497e    ; 0149c: v_mov_b32_dpp v126, v126 dpp8:[1,1,1,1,1,1,1,1]
    dd 0xbf870223    ; 014a4: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0xca080176, 0x827afb7b    ; 014a8: v_dual_mov_b32 v130, v118 :: v_dual_add_f32 v123, v123, v125
    dd 0xcc3d1880, 0x9a022b15    ; 014b0: v_fma_mix_f32_bf16 v128, v21, v21, neg(0) op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0x7efe02e9, 0x4924927f    ; 014b8: v_mov_b32_dpp v127, v127 dpp8:[2,2,2,2,2,2,2,2]
    dd 0xbf870214    ; 014c0: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xc910fd7c, 0x7c7c0177    ; 014c4: v_dual_add_f32 v124, v124, v126 :: v_dual_mov_b32 v125, v119
    dd 0x7f0402e9, 0x49249282    ; 014cc: v_mov_b32_dpp v130, v130 dpp8:[2,2,2,2,2,2,2,2]
    dd 0xbf870214    ; 014d4: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xcf204178, 0x00000181, 0x8000807e    ; 014d8: v_dual_mov_b32 v126, v120 :: v_dual_add_f32 v128, v129, v128
    dd 0x06f6ff7b    ; 014e4: v_add_f32_e32 v123, v123, v127
    dd 0xbf870214    ; 014e8: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x7efa02e9, 0x4924927d    ; 014ec: v_mov_b32_dpp v125, v125 dpp8:[2,2,2,2,2,2,2,2]
    dd 0x06f9057c    ; 014f4: v_add_f32_e32 v124, v124, v130
    dd 0xbf870224    ; 014f8: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0x7efc02e9, 0x4924927e    ; 014fc: v_mov_b32_dpp v126, v126 dpp8:[2,2,2,2,2,2,2,2]
    dd 0xcf208101, 0x00000176, 0x8100007f    ; 01504: v_dual_mov_b32 v127, v1 :: v_dual_mov_b32 v129, v118
    dd 0x06f6fb7b    ; 01510: v_add_f32_e32 v123, v123, v125
    dd 0xbf870193    ; 01514: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xca080177, 0x7d7cfd7c    ; 01518: v_dual_mov_b32 v125, v119 :: v_dual_add_f32 v124, v124, v126
    dd 0x7efe02e9, 0x6db6db7f    ; 01520: v_mov_b32_dpp v127, v127 dpp8:[3,3,3,3,3,3,3,3]
    dd 0xbf870224    ; 01528: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0x7f0202e9, 0x6db6db81    ; 0152c: v_mov_b32_dpp v129, v129 dpp8:[3,3,3,3,3,3,3,3]
    dd 0x7efc0378    ; 01534: v_mov_b32_e32 v126, v120
    dd 0x7efa02e9, 0x6db6db7d    ; 01538: v_mov_b32_dpp v125, v125 dpp8:[3,3,3,3,3,3,3,3]
    dd 0x8b029c43    ; 01540: s_and_b32 s2, s67, 28
    dd 0xbf870193    ; 01544: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xc908ff7b, 0x7b7d037c    ; 01548: v_dual_add_f32 v123, v123, v127 :: v_dual_add_f32 v124, v124, v129
    dd 0x7efc02e9, 0x6db6db7e    ; 01550: v_mov_b32_dpp v126, v126 dpp8:[3,3,3,3,3,3,3,3]
    dd 0xcf208101, 0x00000176, 0x8100007f    ; 01558: v_dual_mov_b32 v127, v1 :: v_dual_mov_b32 v129, v118
    dd 0xbf870193    ; 01564: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x06f6fb7b    ; 01568: v_add_f32_e32 v123, v123, v125
    dd 0xca080177, 0x7d7cfd7c    ; 0156c: v_dual_mov_b32 v125, v119 :: v_dual_add_f32 v124, v124, v126
    dd 0xbf870213    ; 01574: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x7efe02e9, 0x9249247f    ; 01578: v_mov_b32_dpp v127, v127 dpp8:[4,4,4,4,4,4,4,4]
    dd 0x7f0202e9, 0x92492481    ; 01580: v_mov_b32_dpp v129, v129 dpp8:[4,4,4,4,4,4,4,4]
    dd 0x7efc0378    ; 01588: v_mov_b32_e32 v126, v120
    dd 0xbf870214    ; 0158c: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x7efa02e9, 0x9249247d    ; 01590: v_mov_b32_dpp v125, v125 dpp8:[4,4,4,4,4,4,4,4]
    dd 0xca080179, 0x827aff7b    ; 01598: v_dual_mov_b32 v130, v121 :: v_dual_add_f32 v123, v123, v127
    dd 0xbf870214    ; 015a0: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x06f9037c    ; 015a4: v_add_f32_e32 v124, v124, v129
    dd 0x7efc02e9, 0x9249247e    ; 015a8: v_mov_b32_dpp v126, v126 dpp8:[4,4,4,4,4,4,4,4]
    dd 0xcf208101, 0x00000176, 0x8100007f    ; 015b0: v_dual_mov_b32 v127, v1 :: v_dual_mov_b32 v129, v118
    dd 0xbf870194    ; 015bc: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x06f6fb7b    ; 015c0: v_add_f32_e32 v123, v123, v125
    dd 0xca080177, 0x7d7cfd7c    ; 015c4: v_dual_mov_b32 v125, v119 :: v_dual_add_f32 v124, v124, v126
    dd 0xbf870213    ; 015cc: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x7efe02e9, 0xb6db6d7f    ; 015d0: v_mov_b32_dpp v127, v127 dpp8:[5,5,5,5,5,5,5,5]
    dd 0x7f0202e9, 0xb6db6d81    ; 015d8: v_mov_b32_dpp v129, v129 dpp8:[5,5,5,5,5,5,5,5]
    dd 0x7efc0378    ; 015e0: v_mov_b32_e32 v126, v120
    dd 0xbf870224    ; 015e4: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0x7efa02e9, 0xb6db6d7d    ; 015e8: v_mov_b32_dpp v125, v125 dpp8:[5,5,5,5,5,5,5,5]
    dd 0x7f0402e9, 0x00000082    ; 015f0: v_mov_b32_dpp v130, v130 dpp8:[0,0,0,0,0,0,0,0]
    dd 0xc908ff7b, 0x7b7d037c    ; 015f8: v_dual_add_f32 v123, v123, v127 :: v_dual_add_f32 v124, v124, v129
    dd 0xbf8701a4    ; 01600: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0x7efc02e9, 0xb6db6d7e    ; 01604: v_mov_b32_dpp v126, v126 dpp8:[5,5,5,5,5,5,5,5]
    dd 0xca100185, 0x81840185    ; 0160c: v_dual_mov_b32 v129, v133 :: v_dual_mov_b32 v132, v133
    dd 0xcf10817b, 0x007d017a, 0x7d00007b    ; 01614: v_dual_add_f32 v123, v123, v125 :: v_dual_mov_b32 v125, v122
    dd 0xbf870193    ; 01620: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf10817c, 0x007e0101, 0x7e00007c    ; 01624: v_dual_add_f32 v124, v124, v126 :: v_dual_mov_b32 v126, v1
    dd 0x7f0202e9, 0x00000081    ; 01630: v_mov_b32_dpp v129, v129 dpp8:[0,0,0,0,0,0,0,0]
    dd 0x7f060380    ; 01638: v_mov_b32_e32 v131, v128
    dd 0xbf870004    ; 0163c: s_delay_alu instid0(VALU_DEP_4)
    dd 0x7efa02e9, 0x0000007d    ; 01640: v_mov_b32_dpp v125, v125 dpp8:[0,0,0,0,0,0,0,0]
    dd 0x7f0802e9, 0x24924984    ; 01648: v_mov_b32_dpp v132, v132 dpp8:[1,1,1,1,1,1,1,1]
    dd 0x7efc02e9, 0xdb6db67e    ; 01650: v_mov_b32_dpp v126, v126 dpp8:[6,6,6,6,6,6,6,6]
    dd 0x07030280    ; 01658: v_add_f32_e32 v129, 0, v129
    dd 0x7f0602e9, 0x00000083    ; 0165c: v_mov_b32_dpp v131, v131 dpp8:[0,0,0,0,0,0,0,0]
    dd 0xc910fa80, 0x7d860177    ; 01664: v_dual_add_f32 v125, 0, v125 :: v_dual_mov_b32 v134, v119
    dd 0xbf870214    ; 0166c: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xc910fd7b, 0x7b7e017a    ; 01670: v_dual_add_f32 v123, v123, v126 :: v_dual_mov_b32 v126, v122
    dd 0x07030581    ; 01678: v_add_f32_e32 v129, v129, v130
    dd 0xbf870223    ; 0167c: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0x06fb077d    ; 01680: v_add_f32_e32 v125, v125, v131
    dd 0xca100179, 0x82820180    ; 01684: v_dual_mov_b32 v130, v121 :: v_dual_mov_b32 v131, v128
    dd 0x7efc02e9, 0x2492497e    ; 0168c: v_mov_b32_dpp v126, v126 dpp8:[1,1,1,1,1,1,1,1]
    dd 0xbf870224    ; 01694: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0xc9110981, 0x8184017a    ; 01698: v_dual_add_f32 v129, v129, v132 :: v_dual_mov_b32 v132, v122
    dd 0x7f0c02e9, 0xdb6db686    ; 016a0: v_mov_b32_dpp v134, v134 dpp8:[6,6,6,6,6,6,6,6]
    dd 0x7f0602e9, 0x24924983    ; 016a8: v_mov_b32_dpp v131, v131 dpp8:[1,1,1,1,1,1,1,1]
    dd 0xbf870244    ; 016b0: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_3) | instid1(VALU_DEP_4)
    dd 0x06fafd7d    ; 016b4: v_add_f32_e32 v125, v125, v126
    dd 0x7efc0385    ; 016b8: v_mov_b32_e32 v126, v133
    dd 0x7f0402e9, 0x24924982    ; 016bc: v_mov_b32_dpp v130, v130 dpp8:[1,1,1,1,1,1,1,1]
    dd 0x7f0802e9, 0x49249284    ; 016c4: v_mov_b32_dpp v132, v132 dpp8:[2,2,2,2,2,2,2,2]
    dd 0xcf10417b, 0x0086017d, 0x7d00837b    ; 016cc: v_dual_add_f32 v123, v123, v134 :: v_dual_add_f32 v125, v125, v131
    dd 0xbf870214    ; 016d8: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x7efc02e9, 0x4924927e    ; 016dc: v_mov_b32_dpp v126, v126 dpp8:[2,2,2,2,2,2,2,2]
    dd 0x07030581    ; 016e4: v_add_f32_e32 v129, v129, v130
    dd 0xca100179, 0x82820180    ; 016e8: v_dual_mov_b32 v130, v121 :: v_dual_mov_b32 v131, v128
    dd 0xbf870194    ; 016f0: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xc911097d, 0x7d840176    ; 016f4: v_dual_add_f32 v125, v125, v132 :: v_dual_mov_b32 v132, v118
    dd 0xcf108181, 0x007e017a, 0x8600007e    ; 016fc: v_dual_add_f32 v126, v129, v126 :: v_dual_mov_b32 v134, v122
    dd 0xbf870003    ; 01708: s_delay_alu instid0(VALU_DEP_3)
    dd 0x7f0602e9, 0x49249283    ; 0170c: v_mov_b32_dpp v131, v131 dpp8:[2,2,2,2,2,2,2,2]
    dd 0x7f020385    ; 01714: v_mov_b32_e32 v129, v133
    dd 0x7f0402e9, 0x49249282    ; 01718: v_mov_b32_dpp v130, v130 dpp8:[2,2,2,2,2,2,2,2]
    dd 0x7f0802e9, 0xdb6db684    ; 01720: v_mov_b32_dpp v132, v132 dpp8:[6,6,6,6,6,6,6,6]
    dd 0x7f0c02e9, 0x6db6db86    ; 01728: v_mov_b32_dpp v134, v134 dpp8:[3,3,3,3,3,3,3,3]
    dd 0x7e0202e9, 0xffffff01    ; 01730: v_mov_b32_dpp v1, v1 dpp8:[7,7,7,7,7,7,7,7]
    dd 0x7f0202e9, 0x6db6db81    ; 01738: v_mov_b32_dpp v129, v129 dpp8:[3,3,3,3,3,3,3,3]
    dd 0xc909057e, 0x7e7d077d    ; 01740: v_dual_add_f32 v126, v126, v130 :: v_dual_add_f32 v125, v125, v131
    dd 0xca100180, 0x83820179    ; 01748: v_dual_mov_b32 v131, v128 :: v_dual_mov_b32 v130, v121
    dd 0xbf870192    ; 01750: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf10417c, 0x0084017e, 0x7e00817c    ; 01754: v_dual_add_f32 v124, v124, v132 :: v_dual_add_f32 v126, v126, v129
    dd 0x06fb0d7d    ; 01760: v_add_f32_e32 v125, v125, v134
    dd 0xbf870213    ; 01764: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x7f0602e9, 0x6db6db83    ; 01768: v_mov_b32_dpp v131, v131 dpp8:[3,3,3,3,3,3,3,3]
    dd 0x7f0402e9, 0x6db6db82    ; 01770: v_mov_b32_dpp v130, v130 dpp8:[3,3,3,3,3,3,3,3]
    dd 0xca100185, 0x8184017a    ; 01778: v_dual_mov_b32 v129, v133 :: v_dual_mov_b32 v132, v122
    dd 0x7eee02e9, 0xffffff77    ; 01780: v_mov_b32_dpp v119, v119 dpp8:[7,7,7,7,7,7,7,7]
    dd 0xbf870193    ; 01788: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xc909077d, 0x7d7f057e    ; 0178c: v_dual_add_f32 v125, v125, v131 :: v_dual_add_f32 v126, v126, v130
    dd 0x7f0202e9, 0x92492481    ; 01794: v_mov_b32_dpp v129, v129 dpp8:[4,4,4,4,4,4,4,4]
    dd 0xca100179, 0x82820180    ; 0179c: v_dual_mov_b32 v130, v121 :: v_dual_mov_b32 v131, v128
    dd 0x7f0802e9, 0x92492484    ; 017a4: v_mov_b32_dpp v132, v132 dpp8:[4,4,4,4,4,4,4,4]
    dd 0xbf870193    ; 017ac: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf204178, 0x0000017e, 0x7e008186    ; 017b0: v_dual_mov_b32 v134, v120 :: v_dual_add_f32 v126, v126, v129
    dd 0x7f0402e9, 0x92492482    ; 017bc: v_mov_b32_dpp v130, v130 dpp8:[4,4,4,4,4,4,4,4]
    dd 0xbf870214    ; 017c4: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x7f0602e9, 0x92492483    ; 017c8: v_mov_b32_dpp v131, v131 dpp8:[4,4,4,4,4,4,4,4]
    dd 0xc911097d, 0x7d84017a    ; 017d0: v_dual_add_f32 v125, v125, v132 :: v_dual_mov_b32 v132, v122
    dd 0xbf8701a3    ; 017d8: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xca080185, 0x817f057e    ; 017dc: v_dual_mov_b32 v129, v133 :: v_dual_add_f32 v126, v126, v130
    dd 0x7f0c02e9, 0xdb6db686    ; 017e4: v_mov_b32_dpp v134, v134 dpp8:[6,6,6,6,6,6,6,6]
    dd 0xcf10817d, 0x00830180, 0x8300007d    ; 017ec: v_dual_add_f32 v125, v125, v131 :: v_dual_mov_b32 v131, v128
    dd 0xbf870193    ; 017f8: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x7f0202e9, 0xb6db6d81    ; 017fc: v_mov_b32_dpp v129, v129 dpp8:[5,5,5,5,5,5,5,5]
    dd 0xcf204179, 0x0000017c, 0x7c008682    ; 01804: v_dual_mov_b32 v130, v121 :: v_dual_add_f32 v124, v124, v134
    dd 0x7f0802e9, 0xb6db6d84    ; 01810: v_mov_b32_dpp v132, v132 dpp8:[5,5,5,5,5,5,5,5]
    dd 0xbf870214    ; 01818: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x7f0602e9, 0xb6db6d83    ; 0181c: v_mov_b32_dpp v131, v131 dpp8:[5,5,5,5,5,5,5,5]
    dd 0x06fd037e    ; 01824: v_add_f32_e32 v126, v126, v129
    dd 0xbf870244    ; 01828: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_3) | instid1(VALU_DEP_4)
    dd 0x7f0402e9, 0xb6db6d82    ; 0182c: v_mov_b32_dpp v130, v130 dpp8:[5,5,5,5,5,5,5,5]
    dd 0x7f020385    ; 01834: v_mov_b32_e32 v129, v133
    dd 0xc911097d, 0x7d84017a    ; 01838: v_dual_add_f32 v125, v125, v132 :: v_dual_mov_b32 v132, v122
    dd 0x7eec02e9, 0xffffff76    ; 01840: v_mov_b32_dpp v118, v118 dpp8:[7,7,7,7,7,7,7,7]
    dd 0x06fd057e    ; 01848: v_add_f32_e32 v126, v126, v130
    dd 0xbf870214    ; 0184c: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x7f0202e9, 0xdb6db681    ; 01850: v_mov_b32_dpp v129, v129 dpp8:[6,6,6,6,6,6,6,6]
    dd 0x06fb077d    ; 01858: v_add_f32_e32 v125, v125, v131
    dd 0xca100179, 0x82820180    ; 0185c: v_dual_mov_b32 v130, v121 :: v_dual_mov_b32 v131, v128
    dd 0x7f0802e9, 0xdb6db684    ; 01864: v_mov_b32_dpp v132, v132 dpp8:[6,6,6,6,6,6,6,6]
    dd 0x0602037b    ; 0186c: v_add_f32_e32 v1, v123, v1
    dd 0x7f0a02e9, 0xffffff85    ; 01870: v_mov_b32_dpp v133, v133 dpp8:[7,7,7,7,7,7,7,7]
    dd 0xbf870004    ; 01878: s_delay_alu instid0(VALU_DEP_4)
    dd 0x7f0402e9, 0xdb6db682    ; 0187c: v_mov_b32_dpp v130, v130 dpp8:[6,6,6,6,6,6,6,6]
    dd 0x7f0602e9, 0xdb6db683    ; 01884: v_mov_b32_dpp v131, v131 dpp8:[6,6,6,6,6,6,6,6]
    dd 0xcf10417d, 0x0084017e, 0x7b00817d    ; 0188c: v_dual_add_f32 v125, v125, v132 :: v_dual_add_f32 v123, v126, v129
    dd 0x7ef402e9, 0xffffff7a    ; 01898: v_mov_b32_dpp v122, v122 dpp8:[7,7,7,7,7,7,7,7]
    dd 0xd635007f, 0x0649fe0c, 0x00002820    ; 018a0: v_mad_u32 v127, s12, 0x2820, v146
    dd 0x7ef002e9, 0xffffff78    ; 018ac: v_mov_b32_dpp v120, v120 dpp8:[7,7,7,7,7,7,7,7]
    dd 0xbf870244    ; 018b4: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_3) | instid1(VALU_DEP_4)
    dd 0xcf10417d, 0x0083017b, 0x7b00827d    ; 018b8: v_dual_add_f32 v125, v125, v131 :: v_dual_add_f32 v123, v123, v130
    dd 0xc908ef01, 0x0176ed7c    ; 018c4: v_dual_add_f32 v1, v1, v119 :: v_dual_add_f32 v118, v124, v118
    dd 0x7ef202e9, 0xffffff79    ; 018cc: v_mov_b32_dpp v121, v121 dpp8:[7,7,7,7,7,7,7,7]
    dd 0x7f0002e9, 0xffffff80    ; 018d4: v_mov_b32_dpp v128, v128 dpp8:[7,7,7,7,7,7,7,7]
    dd 0xc9090b7b, 0x7b7af57d    ; 018dc: v_dual_add_f32 v123, v123, v133 :: v_dual_add_f32 v122, v125, v122
    dd 0xbf870004    ; 018e4: s_delay_alu instid0(VALU_DEP_4)
    dd 0x06ecf176    ; 018e8: v_add_f32_e32 v118, v118, v120
    dd 0x84038943    ; 018ec: s_lshl_b32 s3, s67, 9
    dd 0x84028902    ; 018f0: s_lshl_b32 s2, s2, 9
    dd 0x8c14ff03, 0x00000600    ; 018f4: s_or_b32 s20, s3, 0x600
    dd 0xc908f37b, 0x7779017a    ; 018fc: v_dual_add_f32 v119, v123, v121 :: v_dual_add_f32 v120, v122, v128
    dd 0xcf410002, 0x007f0014, 0x95007f94    ; 01904: v_dual_add_nc_u32 v148, s2, v127 :: v_dual_add_nc_u32 v149, s20, v127
    dd 0x84368127    ; 01910: s_lshl_b32 s54, s39, 1
    dd 0xbf870002    ; 01914: s_delay_alu instid0(VALU_DEP_2)
    dd 0xc908ed01, 0x7676f177    ; 01918: v_dual_add_f32 v118, v1, v118 :: v_dual_add_f32 v119, v119, v120
    dd 0xbf034626    ; 01920: s_cmp_ge_i32 s38, s70
    dd 0xbf881f9f    ; 01924: s_wait_alu depctr_va_vdst(1)
    dd 0xdb7c0000, 0x00006694    ; 01928: ds_store_b128 v148, v[102:105]
    dd 0xdb7c0200, 0x00006a94    ; 01930: ds_store_b128 v148, v[106:109] offset:512
    dd 0xdb7c0400, 0x00006e94    ; 01938: ds_store_b128 v148, v[110:113] offset:1024
    dd 0xdb7c0000, 0x00007295    ; 01940: ds_store_b128 v149, v[114:117]
    dd 0xbf880f9f    ; 01948: s_wait_alu depctr_va_vdst(0)
    dd 0xbfa2000d    ; 0194c: s_cbranch_scc1 13
    dd 0xcc084001, 0x1a02b556    ; 01950: v_pk_min_i16 v1, v86, v90
    dd 0xbf870091    ; 01958: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcc314001, 0x1d8abd01    ; 0195c: v_pk_min3_i16 v1, v1, v94, v98
    dd 0x7c7402ff, 0xffff8000    ; 01964: v_cmp_eq_u16_e32 vcc_lo, 0x8000, v1.l
    dd 0xbf870002    ; 0196c: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd43a1002, 0x020202ff, 0xffff8000    ; 01970: v_cmp_eq_u16_e64 s2, 0x8000, v1.h op_sel:[0,1,0]
    dd 0x8c6a026a    ; 0197c: s_or_b32 vcc_lo, vcc_lo, s2
    dd 0xbfa41b84    ; 01980: s_cbranch_vccnz 7044
    dd 0x8b027e2f    ; 01984: s_and_b32 s2, s47, exec_lo
    dd 0xbfa10025    ; 01988: s_cbranch_scc0 37
    dd 0xbea400ff, 0x80008000    ; 0198c: s_mov_b32 s36, 0x80008000
    dd 0xbf88ff83    ; 01994: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a032436    ; 01998: v_add_nc_u32_e32 v1, s54, v146
    dd 0xbea50024    ; 0199c: s_mov_b32 s37, s36
    dd 0xbea60024    ; 019a0: s_mov_b32 s38, s36
    dd 0xbea70024    ; 019a4: s_mov_b32 s39, s36
    dd 0x7ecc3a24    ; 019a8: v_mov_b64_e32 v[102:103], s[36:37]
    dd 0x7ed03a26    ; 019ac: v_mov_b64_e32 v[104:105], s[38:39]
    dd 0xbe970080    ; 019b0: s_mov_b32 s23, 0
    dd 0xbe9600ff, 0x00ffffff    ; 019b4: s_mov_b32 s22, 0xffffff
    dd 0xbe940004    ; 019bc: s_mov_b32 s20, s4
    dd 0xbe980008    ; 019c0: s_mov_b32 s24, s8
    dd 0xbe9a0016    ; 019c4: s_mov_b32 s26, s22
    dd 0xbe9b0017    ; 019c8: s_mov_b32 s27, s23
    dd 0xbe9c0006    ; 019cc: s_mov_b32 s28, s6
    dd 0xbe9e0016    ; 019d0: s_mov_b32 s30, s22
    dd 0xbe9f0017    ; 019d4: s_mov_b32 s31, s23
    dd 0x8ca4fe0a, 0x00000000, 0xfe000000    ; 019d8: s_or_b64 s[36:37], s[10:11], 0xfe00000000000000
    dd 0xbea60016    ; 019e4: s_mov_b32 s38, s22
    dd 0xbea70017    ; 019e8: s_mov_b32 s39, s23
    dd 0xbf880f9f    ; 019ec: s_wait_alu depctr_va_vdst(0)
    dd 0xc407407c, 0x408c2866, 0x00000001    ; 019f0: buffer_store_b128 v[102:105], v1, s[20:23], null offen scope:SCOPE_SYS
    dd 0xc407407c, 0x408c3866, 0x00000001    ; 019fc: buffer_store_b128 v[102:105], v1, s[28:31], null offen scope:SCOPE_SYS
    dd 0xc407407c, 0x408c3066, 0x00000001    ; 01a08: buffer_store_b128 v[102:105], v1, s[24:27], null offen scope:SCOPE_SYS
    dd 0xc407407c, 0x408c4866, 0x00000001    ; 01a14: buffer_store_b128 v[102:105], v1, s[36:39], null offen scope:SCOPE_SYS
    dd 0xbfc50000    ; 01a20: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 01a24: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcc3d1066, 0x1a01e556    ; 01a28: v_fma_mix_f32_bf16 v102, v86, 1.0, 0 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1856, 0x1a01e556    ; 01a30: v_fma_mix_f32_bf16 v86, v86, 1.0, 0 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcf211080, 0x00000090, 0x79004e01    ; 01a38: v_dual_mov_b32 v1, 0 :: v_dual_lshlrev_b32 v121, 16, v78
    dd 0xaa96ff2a, 0x00000060    ; 01a44: s_mul_u64 s[22:23], s[42:43], 0x60
    dd 0xbf870193    ; 01a4c: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcc3d1066, 0x1d99e55a    ; 01a50: v_fma_mix_f32_bf16 v102, v90, 1.0, v102 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1856, 0x1d59e55a    ; 01a58: v_fma_mix_f32_bf16 v86, v90, 1.0, v86 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xa9961612    ; 01a60: s_add_nc_u64 s[22:23], s[18:19], s[22:23]
    dd 0x8b6a7e2f    ; 01a64: s_and_b32 vcc_lo, s47, exec_lo
    dd 0xaab6ff2a, 0x00002800    ; 01a68: s_mul_u64 s[54:55], s[42:43], 0x2800
    dd 0xcc3d1066, 0x1d99e55e    ; 01a70: v_fma_mix_f32_bf16 v102, v94, 1.0, v102 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1856, 0x1d59e55e    ; 01a78: v_fma_mix_f32_bf16 v86, v94, 1.0, v86 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xbf870112    ; 01a80: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc3d1066, 0x1d99e562    ; 01a84: v_fma_mix_f32_bf16 v102, v98, 1.0, v102 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1856, 0x1d59e562    ; 01a8c: v_fma_mix_f32_bf16 v86, v98, 1.0, v86 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xbf870001    ; 01a94: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd76d005a, 0x0202ad66    ; 01a98: v_cvt_pk_bf16_f32 v90, v102, v86
    dd 0xbf880f9f    ; 01aa0: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850005    ; 01aa4: s_clause 0x5
    dd 0xee05c016, 0x00000066, 0x00000001    ; 01aa8: global_load_b128 v[102:105], v1, s[22:23]
    dd 0xee05c016, 0x0000006a, 0x00001001    ; 01ab4: global_load_b128 v[106:109], v1, s[22:23] offset:16
    dd 0xee05c016, 0x0000006e, 0x00003001    ; 01ac0: global_load_b128 v[110:113], v1, s[22:23] offset:48
    dd 0xee05c016, 0x0000007e, 0x00002001    ; 01acc: global_load_b128 v[126:129], v1, s[22:23] offset:32
    dd 0xee05c016, 0x00000072, 0x00005001    ; 01ad8: global_load_b128 v[114:117], v1, s[22:23] offset:80
    dd 0xee05c016, 0x00000084, 0x00004001    ; 01ae4: global_load_b128 v[132:135], v1, s[22:23] offset:64
    dd 0x30f02c90    ; 01af0: v_lshlrev_b32_e32 v120, 16, v22
    dd 0x3112a490    ; 01af4: v_lshlrev_b32_e32 v137, 16, v82
    dd 0x31109490    ; 01af8: v_lshlrev_b32_e32 v136, 16, v74
    dd 0xbfc00004    ; 01afc: s_wait_loadcnt 0x4
    dd 0xcc3d0056, 0x8a02d55a    ; 01b00: v_fma_mix_f32_bf16 v86, v90, v106, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d0062, 0x8a02d75a    ; 01b08: v_fma_mix_f32_bf16 v98, v90, v107, neg(0) op_sel_hi:[1,0,0]
    dd 0xbfc00001    ; 01b10: s_wait_loadcnt 0x1
    dd 0xca10017e, 0x7c7a0172    ; 01b14: v_dual_mov_b32 v124, v126 :: v_dual_mov_b32 v123, v114
    dd 0xbfc00000    ; 01b1c: s_wait_loadcnt 0x0
    dd 0x7ef40384    ; 01b20: v_mov_b32_e32 v122, v132
    dd 0xcc3d008d, 0x8a02d95a    ; 01b24: v_fma_mix_f32_bf16 v141, v90, v108, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d085e, 0x8a02d55a    ; 01b2c: v_fma_mix_f32_bf16 v94, v90, v106, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d088c, 0x8a02d75a    ; 01b34: v_fma_mix_f32_bf16 v140, v90, v107, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d088e, 0x8a02d95a    ; 01b3c: v_fma_mix_f32_bf16 v142, v90, v108, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc284082, 0x1a03117a    ; 01b44: v_pk_mul_f32 v[130:131], v[122:123], v[136:137]
    dd 0xca10016e, 0x7d720185    ; 01b4c: v_dual_mov_b32 v125, v110 :: v_dual_mov_b32 v114, v133
    dd 0xca100180, 0x84840170    ; 01b54: v_dual_mov_b32 v132, v128 :: v_dual_mov_b32 v133, v112
    dd 0xbf870092    ; 01b5c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcc28408a, 0x1a02f17c    ; 01b60: v_pk_mul_f32 v[138:139], v[124:125], v[120:121]
    dd 0x06dd178a    ; 01b68: v_add_f32_e32 v110, v138, v139
    dd 0xbf870113    ; 01b6c: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc28408a, 0x1a02f184    ; 01b70: v_pk_mul_f32 v[138:139], v[132:133], v[120:121]
    dd 0x06dd056e    ; 01b78: v_add_f32_e32 v110, v110, v130
    dd 0xbf870112    ; 01b7c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x06e1178a    ; 01b80: v_add_f32_e32 v112, v138, v139
    dd 0x06dd076e    ; 01b84: v_add_f32_e32 v110, v110, v131
    dd 0xcc284082, 0x1a031172    ; 01b88: v_pk_mul_f32 v[130:131], v[114:115], v[136:137]
    dd 0xbf870092    ; 01b90: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf10816e, 0x0056017f, 0x6e000056    ; 01b94: v_dual_add_f32 v86, v110, v86 :: v_dual_mov_b32 v110, v127
    dd 0xcc28407e, 0x1a02f16e    ; 01ba0: v_pk_mul_f32 v[126:127], v[110:111], v[120:121]
    dd 0xbf870091    ; 01ba8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06fcff7e    ; 01bac: v_add_f32_e32 v126, v126, v127
    dd 0x06fd057e    ; 01bb0: v_add_f32_e32 v126, v126, v130
    dd 0xbf870121    ; 01bb4: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xc911077e, 0x7e820174    ; 01bb8: v_dual_add_f32 v126, v126, v131 :: v_dual_mov_b32 v131, v116
    dd 0xcf208187, 0x00000186, 0x82000074    ; 01bc0: v_dual_mov_b32 v116, v135 :: v_dual_mov_b32 v130, v134
    dd 0x06c4c57e    ; 01bcc: v_add_f32_e32 v98, v126, v98
    dd 0xbf870092    ; 01bd0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcc28407e, 0x1a031182    ; 01bd4: v_pk_mul_f32 v[126:127], v[130:131], v[136:137]
    dd 0x06e0fd70    ; 01bdc: v_add_f32_e32 v112, v112, v126
    dd 0xbf870121    ; 01be0: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x06e0ff70    ; 01be4: v_add_f32_e32 v112, v112, v127
    dd 0xcc28407e, 0x1a031174    ; 01be8: v_pk_mul_f32 v[126:127], v[116:117], v[136:137]
    dd 0xcf108170, 0x008d0181, 0x7000008a    ; 01bf0: v_dual_add_f32 v138, v112, v141 :: v_dual_mov_b32 v112, v129
    dd 0xbf870001    ; 01bfc: s_delay_alu instid0(VALU_DEP_1)
    dd 0xcc284078, 0x1a02f170    ; 01c00: v_pk_mul_f32 v[120:121], v[112:113], v[120:121]
    dd 0xbe8200ff, 0xffff0000    ; 01c08: s_mov_b32 s2, 0xffff0000
    dd 0xbf870481    ; 01c10: s_delay_alu instid0(VALU_DEP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf112178, 0x00790002, 0x79404e78    ; 01c14: v_dual_add_f32 v120, v120, v121 :: v_dual_bitop2_b32 v121, s2, v78 bitop3:0x40
    dd 0xbf8704d1    ; 01c20: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_4) | instid1(SALU_CYCLE_1)
    dd 0x06f0fd78    ; 01c24: v_add_f32_e32 v120, v120, v126
    dd 0x36fc94ff, 0xffff0000    ; 01c28: v_and_b32_e32 v126, 0xffff0000, v74
    dd 0xcc3d004a, 0x8a02db5a    ; 01c30: v_fma_mix_f32_bf16 v74, v90, v109, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d085a, 0x8a02db5a    ; 01c38: v_fma_mix_f32_bf16 v90, v90, v109, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xbe8200ff, 0xffff0000    ; 01c40: s_mov_b32 s2, 0xffff0000
    dd 0xcf112178, 0x007f0002, 0x7f405288    ; 01c48: v_dual_add_f32 v136, v120, v127 :: v_dual_bitop2_b32 v127, s2, v82 bitop3:0x40
    dd 0xbf870111    ; 01c54: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x06949588    ; 01c58: v_add_f32_e32 v74, v136, v74
    dd 0xcc284080, 0x1a02fd7a    ; 01c5c: v_pk_mul_f32 v[128:129], v[122:123], v[126:127]
    dd 0x36f02cff, 0xffff0000    ; 01c64: v_and_b32_e32 v120, 0xffff0000, v22
    dd 0xbf870091    ; 01c6c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcc284086, 0x1a02f17c    ; 01c70: v_pk_mul_f32 v[134:135], v[124:125], v[120:121]
    dd 0x062d0f86    ; 01c78: v_add_f32_e32 v22, v134, v135
    dd 0xbf870121    ; 01c7c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x062d0116    ; 01c80: v_add_f32_e32 v22, v22, v128
    dd 0xcc284086, 0x1a02f16e    ; 01c84: v_pk_mul_f32 v[134:135], v[110:111], v[120:121]
    dd 0x062d0316    ; 01c8c: v_add_f32_e32 v22, v22, v129
    dd 0xbf870091    ; 01c90: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf111116, 0x005e0090, 0x5e001716    ; 01c94: v_dual_add_f32 v22, v22, v94 :: v_dual_lshlrev_b32 v94, 16, v23
    dd 0xd76d004e, 0x02022d56    ; 01ca0: v_cvt_pk_bf16_f32 v78, v86, v22
    dd 0xbf8701c4    ; 01ca8: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_3) | instid1(VALU_DEP_3)
    dd 0x062d0f86    ; 01cac: v_add_f32_e32 v22, v134, v135
    dd 0xcc284080, 0x1a02fd72    ; 01cb0: v_pk_mul_f32 v[128:129], v[114:115], v[126:127]
    dd 0xcc284086, 0x1a02f184    ; 01cb8: v_pk_mul_f32 v[134:135], v[132:133], v[120:121]
    dd 0xcc284078, 0x1a02f170    ; 01cc0: v_pk_mul_f32 v[120:121], v[112:113], v[120:121]
    dd 0x062d0116    ; 01cc8: v_add_f32_e32 v22, v22, v128
    dd 0xbf8701b1    ; 01ccc: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_3)
    dd 0x062d0316    ; 01cd0: v_add_f32_e32 v22, v22, v129
    dd 0xcc284080, 0x1a02fd82    ; 01cd4: v_pk_mul_f32 v[128:129], v[130:131], v[126:127]
    dd 0xcc28407e, 0x1a02fd74    ; 01cdc: v_pk_mul_f32 v[126:127], v[116:117], v[126:127]
    dd 0x062d1916    ; 01ce4: v_add_f32_e32 v22, v22, v140
    dd 0xbf8700a1    ; 01ce8: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd76d0052, 0x02022d62    ; 01cec: v_cvt_pk_bf16_f32 v82, v98, v22
    dd 0x062d0f86    ; 01cf4: v_add_f32_e32 v22, v134, v135
    dd 0xcf444090, 0x004b0116, 0x16008062    ; 01cf8: v_dual_lshlrev_b32 v98, 16, v75 :: v_dual_add_f32 v22, v22, v128
    dd 0xbf870091    ; 01d04: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x062d0316    ; 01d08: v_add_f32_e32 v22, v22, v129
    dd 0x062d1d16    ; 01d0c: v_add_f32_e32 v22, v22, v142
    dd 0xbf870001    ; 01d10: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd76d0056, 0x02022d8a    ; 01d14: v_cvt_pk_bf16_f32 v86, v138, v22
    dd 0xbe8200ff, 0xffff0000    ; 01d1c: s_mov_b32 s2, 0xffff0000
    dd 0xbf870481    ; 01d24: s_delay_alu instid0(VALU_DEP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf112178, 0x00790002, 0x78405616    ; 01d28: v_dual_add_f32 v22, v120, v121 :: v_dual_bitop2_b32 v120, s2, v86 bitop3:0x40
    dd 0xbf870001    ; 01d34: s_delay_alu instid0(VALU_DEP_1)
    dd 0x062cfd16    ; 01d38: v_add_f32_e32 v22, v22, v126
    dd 0xbe8200ff, 0xffff0000    ; 01d3c: s_mov_b32 s2, 0xffff0000
    dd 0xbf870481    ; 01d44: s_delay_alu instid0(VALU_DEP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf112116, 0x007f0002, 0x7e404e16    ; 01d48: v_dual_add_f32 v22, v22, v127 :: v_dual_bitop2_b32 v126, s2, v78 bitop3:0x40
    dd 0x36fea4ff, 0xffff0000    ; 01d54: v_and_b32_e32 v127, 0xffff0000, v82
    dd 0xbf870112    ; 01d5c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x062cb516    ; 01d60: v_add_f32_e32 v22, v22, v90
    dd 0xcc284086, 0x1a02fd66    ; 01d64: v_pk_mul_f32 v[134:135], v[102:103], v[126:127]
    dd 0xbf870112    ; 01d6c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd76d005a, 0x02022d4a    ; 01d70: v_cvt_pk_bf16_f32 v90, v74, v22
    dd 0xcf111186, 0x00870090, 0x86004e16    ; 01d78: v_dual_add_f32 v22, v134, v135 :: v_dual_lshlrev_b32 v134, 16, v78
    dd 0x310ea490    ; 01d84: v_lshlrev_b32_e32 v135, 16, v82
    dd 0xbf870113    ; 01d88: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x36f2b4ff, 0xffff0000    ; 01d8c: v_and_b32_e32 v121, 0xffff0000, v90
    dd 0xcc28408a, 0x1a030d66    ; 01d94: v_pk_mul_f32 v[138:139], v[102:103], v[134:135]
    dd 0xbf870112    ; 01d9c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc284080, 0x1a02f168    ; 01da0: v_pk_mul_f32 v[128:129], v[104:105], v[120:121]
    dd 0x0695178a    ; 01da8: v_add_f32_e32 v74, v138, v139
    dd 0xbf870092    ; 01dac: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf111116, 0x00800090, 0x80005616    ; 01db0: v_dual_add_f32 v22, v22, v128 :: v_dual_lshlrev_b32 v128, 16, v86
    dd 0xc9230316, 0x1680b490    ; 01dbc: v_dual_add_f32 v22, v22, v129 :: v_dual_lshlrev_b32 v129, 16, v90
    dd 0xbf870091    ; 01dc4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcc284088, 0x1a030168    ; 01dc8: v_pk_mul_f32 v[136:137], v[104:105], v[128:129]
    dd 0x0695114a    ; 01dd0: v_add_f32_e32 v74, v74, v136
    dd 0xbf870091    ; 01dd4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x0695134a    ; 01dd8: v_add_f32_e32 v74, v74, v137
    dd 0xd76d0016, 0x02022d4a    ; 01ddc: v_cvt_pk_bf16_f32 v22, v74, v22
    dd 0xcc3d104a, 0x1a01e557    ; 01de4: v_fma_mix_f32_bf16 v74, v87, 1.0, 0 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1857, 0x1a01e557    ; 01dec: v_fma_mix_f32_bf16 v87, v87, 1.0, 0 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xbf870112    ; 01df4: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc3d104a, 0x1d29e55b    ; 01df8: v_fma_mix_f32_bf16 v74, v91, 1.0, v74 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1857, 0x1d5de55b    ; 01e00: v_fma_mix_f32_bf16 v87, v91, 1.0, v87 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xbf870112    ; 01e08: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc3d104a, 0x1d29e55f    ; 01e0c: v_fma_mix_f32_bf16 v74, v95, 1.0, v74 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1857, 0x1d5de55f    ; 01e14: v_fma_mix_f32_bf16 v87, v95, 1.0, v87 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0x30be9e90    ; 01e1c: v_lshlrev_b32_e32 v95, 16, v79
    dd 0xbf870193    ; 01e20: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcc3d104a, 0x1d29e563    ; 01e24: v_fma_mix_f32_bf16 v74, v99, 1.0, v74 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1857, 0x1d5de563    ; 01e2c: v_fma_mix_f32_bf16 v87, v99, 1.0, v87 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0x30c6a690    ; 01e34: v_lshlrev_b32_e32 v99, 16, v83
    dd 0xbf870194    ; 01e38: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcc28408a, 0x1a02bd7c    ; 01e3c: v_pk_mul_f32 v[138:139], v[124:125], v[94:95]
    dd 0xd76d005b, 0x0202af4a    ; 01e44: v_cvt_pk_bf16_f32 v91, v74, v87
    dd 0xbf870193    ; 01e4c: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcc284088, 0x1a02c57a    ; 01e50: v_pk_mul_f32 v[136:137], v[122:123], v[98:99]
    dd 0x0715178a    ; 01e58: v_add_f32_e32 v138, v138, v139
    dd 0xbf8701a3    ; 01e5c: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xcc3d004a, 0x8a02d55b    ; 01e60: v_fma_mix_f32_bf16 v74, v91, v106, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d008c, 0x8a02d75b    ; 01e68: v_fma_mix_f32_bf16 v140, v91, v107, neg(0) op_sel_hi:[1,0,0]
    dd 0x0711118a    ; 01e70: v_add_f32_e32 v136, v138, v136
    dd 0xcc28408a, 0x1a02bd6e    ; 01e74: v_pk_mul_f32 v[138:139], v[110:111], v[94:95]
    dd 0xcc3d008e, 0x8a02d95b    ; 01e7c: v_fma_mix_f32_bf16 v142, v91, v108, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d0857, 0x8a02d55b    ; 01e84: v_fma_mix_f32_bf16 v87, v91, v106, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d088d, 0x8a02d75b    ; 01e8c: v_fma_mix_f32_bf16 v141, v91, v107, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0x07111388    ; 01e94: v_add_f32_e32 v136, v136, v137
    dd 0xcc3d088f, 0x8a02d95b    ; 01e98: v_fma_mix_f32_bf16 v143, v91, v108, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xbf8701d2    ; 01ea0: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_4) | instid1(VALU_DEP_3)
    dd 0x07209588    ; 01ea4: v_add_f32_e32 v144, v136, v74
    dd 0xcc284088, 0x1a02c572    ; 01ea8: v_pk_mul_f32 v[136:137], v[114:115], v[98:99]
    dd 0x0695178a    ; 01eb0: v_add_f32_e32 v74, v138, v139
    dd 0xcc28408a, 0x1a02bd84    ; 01eb4: v_pk_mul_f32 v[138:139], v[132:133], v[94:95]
    dd 0xcc28405e, 0x1a02bd70    ; 01ebc: v_pk_mul_f32 v[94:95], v[112:113], v[94:95]
    dd 0x0695114a    ; 01ec4: v_add_f32_e32 v74, v74, v136
    dd 0xbf8701b1    ; 01ec8: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_3)
    dd 0x0695134a    ; 01ecc: v_add_f32_e32 v74, v74, v137
    dd 0xcc284088, 0x1a02c582    ; 01ed0: v_pk_mul_f32 v[136:137], v[130:131], v[98:99]
    dd 0xcc284062, 0x1a02c574    ; 01ed8: v_pk_mul_f32 v[98:99], v[116:117], v[98:99]
    dd 0x0719194a    ; 01ee0: v_add_f32_e32 v140, v74, v140
    dd 0x0695178a    ; 01ee4: v_add_f32_e32 v74, v138, v139
    dd 0xbf870091    ; 01ee8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x0695114a    ; 01eec: v_add_f32_e32 v74, v74, v136
    dd 0x0695134a    ; 01ef0: v_add_f32_e32 v74, v74, v137
    dd 0xbf870001    ; 01ef4: s_delay_alu instid0(VALU_DEP_1)
    dd 0x07151d4a    ; 01ef8: v_add_f32_e32 v138, v74, v142
    dd 0x0694bf5e    ; 01efc: v_add_f32_e32 v74, v94, v95
    dd 0x36be9eff, 0xffff0000    ; 01f00: v_and_b32_e32 v95, 0xffff0000, v79
    dd 0xbe8200ff, 0xffff0000    ; 01f08: s_mov_b32 s2, 0xffff0000
    dd 0xbf870482    ; 01f10: s_delay_alu instid0(VALU_DEP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf11214a, 0x00620002, 0x5e40174a    ; 01f14: v_dual_add_f32 v74, v74, v98 :: v_dual_bitop2_b32 v94, s2, v23 bitop3:0x40
    dd 0x36c496ff, 0xffff0000    ; 01f20: v_and_b32_e32 v98, 0xffff0000, v75
    dd 0xbf870192    ; 01f28: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcc284088, 0x1a02bd7c    ; 01f2c: v_pk_mul_f32 v[136:137], v[124:125], v[94:95]
    dd 0x0716c74a    ; 01f34: v_add_f32_e32 v139, v74, v99
    dd 0xbe8200ff, 0xffff0000    ; 01f38: s_mov_b32 s2, 0xffff0000
    dd 0xbf870482    ; 01f40: s_delay_alu instid0(VALU_DEP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf112188, 0x00890002, 0x63405317    ; 01f44: v_dual_add_f32 v23, v136, v137 :: v_dual_bitop2_b32 v99, s2, v83 bitop3:0x40
    dd 0xcc284088, 0x1a02bd6e    ; 01f50: v_pk_mul_f32 v[136:137], v[110:111], v[94:95]
    dd 0xbf870092    ; 01f58: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcc28404a, 0x1a02c57a    ; 01f5c: v_pk_mul_f32 v[74:75], v[122:123], v[98:99]
    dd 0x062e9517    ; 01f64: v_add_f32_e32 v23, v23, v74
    dd 0xbf870121    ; 01f68: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x062e9717    ; 01f6c: v_add_f32_e32 v23, v23, v75
    dd 0xcc28404a, 0x1a02c572    ; 01f70: v_pk_mul_f32 v[74:75], v[114:115], v[98:99]
    dd 0x062eaf17    ; 01f78: v_add_f32_e32 v23, v23, v87
    dd 0xbf8701c1    ; 01f7c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_3)
    dd 0xd76d004f, 0x02022f90    ; 01f80: v_cvt_pk_bf16_f32 v79, v144, v23
    dd 0x062f1388    ; 01f88: v_add_f32_e32 v23, v136, v137
    dd 0xcc284088, 0x1a02bd84    ; 01f8c: v_pk_mul_f32 v[136:137], v[132:133], v[94:95]
    dd 0xcc28405e, 0x1a02bd70    ; 01f94: v_pk_mul_f32 v[94:95], v[112:113], v[94:95]
    dd 0x062e9517    ; 01f9c: v_add_f32_e32 v23, v23, v74
    dd 0xbf870121    ; 01fa0: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x062e9717    ; 01fa4: v_add_f32_e32 v23, v23, v75
    dd 0xcc28404a, 0x1a02c582    ; 01fa8: v_pk_mul_f32 v[74:75], v[130:131], v[98:99]
    dd 0x062f1b17    ; 01fb0: v_add_f32_e32 v23, v23, v141
    dd 0xbf8700a1    ; 01fb4: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd76d0053, 0x02022f8c    ; 01fb8: v_cvt_pk_bf16_f32 v83, v140, v23
    dd 0x062f1388    ; 01fc0: v_add_f32_e32 v23, v136, v137
    dd 0x062e9517    ; 01fc4: v_add_f32_e32 v23, v23, v74
    dd 0xbf870121    ; 01fc8: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x062e9717    ; 01fcc: v_add_f32_e32 v23, v23, v75
    dd 0xcc28404a, 0x1a02c574    ; 01fd0: v_pk_mul_f32 v[74:75], v[116:117], v[98:99]
    dd 0x062f1f17    ; 01fd8: v_add_f32_e32 v23, v23, v143
    dd 0xbf870001    ; 01fdc: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd76d0057, 0x02022f8a    ; 01fe0: v_cvt_pk_bf16_f32 v87, v138, v23
    dd 0x062ebf5e    ; 01fe8: v_add_f32_e32 v23, v94, v95
    dd 0x36bea6ff, 0xffff0000    ; 01fec: v_and_b32_e32 v95, 0xffff0000, v83
    dd 0xbe8200ff, 0xffff0000    ; 01ff4: s_mov_b32 s2, 0xffff0000
    dd 0xbf870482    ; 01ffc: s_delay_alu instid0(VALU_DEP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf112117, 0x004a0002, 0x5e404f17    ; 02000: v_dual_add_f32 v23, v23, v74 :: v_dual_bitop2_b32 v94, s2, v79 bitop3:0x40
    dd 0xcc3d004a, 0x8a02db5b    ; 0200c: v_fma_mix_f32_bf16 v74, v91, v109, neg(0) op_sel_hi:[1,0,0]
    dd 0xbf870192    ; 02014: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcc284088, 0x1a02bd66    ; 02018: v_pk_mul_f32 v[136:137], v[102:103], v[94:95]
    dd 0x062e9717    ; 02020: v_add_f32_e32 v23, v23, v75
    dd 0xcc3d084b, 0x8a02db5b    ; 02024: v_fma_mix_f32_bf16 v75, v91, v109, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xbf870114    ; 0202c: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x0694958b    ; 02030: v_add_f32_e32 v74, v139, v74
    dd 0x062e9717    ; 02034: v_add_f32_e32 v23, v23, v75
    dd 0xbf870241    ; 02038: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_4)
    dd 0xd76d005b, 0x02022f4a    ; 0203c: v_cvt_pk_bf16_f32 v91, v74, v23
    dd 0x3694aeff, 0xffff0000    ; 02044: v_and_b32_e32 v74, 0xffff0000, v87
    dd 0xcf111188, 0x00890090, 0x89005317    ; 0204c: v_dual_add_f32 v23, v136, v137 :: v_dual_lshlrev_b32 v137, 16, v83
    dd 0x31109e90    ; 02058: v_lshlrev_b32_e32 v136, 16, v79
    dd 0x3696b6ff, 0xffff0000    ; 0205c: v_and_b32_e32 v75, 0xffff0000, v91
    dd 0xbf870112    ; 02064: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc28408c, 0x1a031166    ; 02068: v_pk_mul_f32 v[140:141], v[102:103], v[136:137]
    dd 0xcc284062, 0x1a029568    ; 02070: v_pk_mul_f32 v[98:99], v[104:105], v[74:75]
    dd 0xbf870121    ; 02078: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xc9091b8c, 0x8c16c517    ; 0207c: v_dual_add_f32 v140, v140, v141 :: v_dual_add_f32 v23, v23, v98
    dd 0xcf451090, 0x00570090, 0x8d005462    ; 02084: v_dual_lshlrev_b32 v98, 16, v87 :: v_dual_lshlrev_b32 v141, 16, v84
    dd 0x062ec717    ; 02090: v_add_f32_e32 v23, v23, v99
    dd 0x30c6b690    ; 02094: v_lshlrev_b32_e32 v99, 16, v91
    dd 0xbf870091    ; 02098: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcc28408a, 0x1a02c568    ; 0209c: v_pk_mul_f32 v[138:139], v[104:105], v[98:99]
    dd 0xcf11118c, 0x008a0090, 0x8c004c8a    ; 020a4: v_dual_add_f32 v138, v140, v138 :: v_dual_lshlrev_b32 v140, 16, v76
    dd 0xbf870111    ; 020b0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xc923178a, 0x8a8aa090    ; 020b4: v_dual_add_f32 v138, v138, v139 :: v_dual_lshlrev_b32 v139, 16, v80
    dd 0xcc28408e, 0x1a03197a    ; 020bc: v_pk_mul_f32 v[142:143], v[122:123], v[140:141]
    dd 0xbf870132    ; 020c4: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0xd76d0017, 0x02022f8a    ; 020c8: v_cvt_pk_bf16_f32 v23, v138, v23
    dd 0xcc3d108a, 0x1a01e558    ; 020d0: v_fma_mix_f32_bf16 v138, v88, 1.0, 0 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1858, 0x1a01e558    ; 020d8: v_fma_mix_f32_bf16 v88, v88, 1.0, 0 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d108a, 0x1e29e55c    ; 020e0: v_fma_mix_f32_bf16 v138, v92, 1.0, v138 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xbf870112    ; 020e8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc3d1858, 0x1d61e55c    ; 020ec: v_fma_mix_f32_bf16 v88, v92, 1.0, v88 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d108a, 0x1e29e560    ; 020f4: v_fma_mix_f32_bf16 v138, v96, 1.0, v138 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xbf870112    ; 020fc: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc3d1858, 0x1d61e560    ; 02100: v_fma_mix_f32_bf16 v88, v96, 1.0, v88 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d108a, 0x1e29e564    ; 02108: v_fma_mix_f32_bf16 v138, v100, 1.0, v138 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xbf870092    ; 02110: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcc3d1858, 0x1d61e564    ; 02114: v_fma_mix_f32_bf16 v88, v100, 1.0, v88 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xd76d005c, 0x0202b18a    ; 0211c: v_cvt_pk_bf16_f32 v92, v138, v88
    dd 0x31143090    ; 02124: v_lshlrev_b32_e32 v138, 16, v24
    dd 0xbf870112    ; 02128: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc3d0058, 0x8a02d55c    ; 0212c: v_fma_mix_f32_bf16 v88, v92, v106, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc284090, 0x1a03157c    ; 02134: v_pk_mul_f32 v[144:145], v[124:125], v[138:139]
    dd 0xcc3d0064, 0x8a02d75c    ; 0213c: v_fma_mix_f32_bf16 v100, v92, v107, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d0097, 0x8a02d95c    ; 02144: v_fma_mix_f32_bf16 v151, v92, v108, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d0860, 0x8a02d55c    ; 0214c: v_fma_mix_f32_bf16 v96, v92, v106, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d0896, 0x8a02d75c    ; 02154: v_fma_mix_f32_bf16 v150, v92, v107, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0x07212390    ; 0215c: v_add_f32_e32 v144, v144, v145
    dd 0xcc3d0898, 0x8a02d95c    ; 02160: v_fma_mix_f32_bf16 v152, v92, v108, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xbf8700a2    ; 02168: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x071d1d90    ; 0216c: v_add_f32_e32 v142, v144, v142
    dd 0xcc284090, 0x1a03156e    ; 02170: v_pk_mul_f32 v[144:145], v[110:111], v[138:139]
    dd 0xcf10418e, 0x008f0190, 0x9000918e    ; 02178: v_dual_add_f32 v142, v142, v143 :: v_dual_add_f32 v144, v144, v145
    dd 0xbf8700a1    ; 02184: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x06b0b18e    ; 02188: v_add_f32_e32 v88, v142, v88
    dd 0xcc28408e, 0x1a031972    ; 0218c: v_pk_mul_f32 v[142:143], v[114:115], v[140:141]
    dd 0x071d1d90    ; 02194: v_add_f32_e32 v142, v144, v142
    dd 0xcc284090, 0x1a031584    ; 02198: v_pk_mul_f32 v[144:145], v[132:133], v[138:139]
    dd 0xcc28408a, 0x1a031570    ; 021a0: v_pk_mul_f32 v[138:139], v[112:113], v[138:139]
    dd 0xbf870002    ; 021a8: s_delay_alu instid0(VALU_DEP_2)
    dd 0xcf10418e, 0x008f0190, 0x9000918e    ; 021ac: v_dual_add_f32 v142, v142, v143 :: v_dual_add_f32 v144, v144, v145
    dd 0xbe8200ff, 0xffff0000    ; 021b8: s_mov_b32 s2, 0xffff0000
    dd 0xbf870482    ; 021c0: s_delay_alu instid0(VALU_DEP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf11218a, 0x008b0002, 0x8b40508a    ; 021c4: v_dual_add_f32 v138, v138, v139 :: v_dual_bitop2_b32 v139, s2, v80 bitop3:0x40
    dd 0xbf8700b2    ; 021d0: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(VALU_DEP_1)
    dd 0x06c8c98e    ; 021d4: v_add_f32_e32 v100, v142, v100
    dd 0xcc28408e, 0x1a031982    ; 021d8: v_pk_mul_f32 v[142:143], v[130:131], v[140:141]
    dd 0xcc28408c, 0x1a031974    ; 021e0: v_pk_mul_f32 v[140:141], v[116:117], v[140:141]
    dd 0xcf104190, 0x008e018a, 0x8a008c8e    ; 021e8: v_dual_add_f32 v142, v144, v142 :: v_dual_add_f32 v138, v138, v140
    dd 0x371898ff, 0xffff0000    ; 021f4: v_and_b32_e32 v140, 0xffff0000, v76
    dd 0xcc3d004c, 0x8a02db5c    ; 021fc: v_fma_mix_f32_bf16 v76, v92, v109, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d085c, 0x8a02db5c    ; 02204: v_fma_mix_f32_bf16 v92, v92, v109, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xbf8704a4    ; 0220c: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x071d1f8e    ; 02210: v_add_f32_e32 v142, v142, v143
    dd 0xbe8200ff, 0xffff0000    ; 02214: s_mov_b32 s2, 0xffff0000
    dd 0xcf11218a, 0x008d0002, 0x8a401899    ; 0221c: v_dual_add_f32 v153, v138, v141 :: v_dual_bitop2_b32 v138, s2, v24 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 02228: s_mov_b32 s2, 0xffff0000
    dd 0xbf870482    ; 02230: s_delay_alu instid0(VALU_DEP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf11218e, 0x00970002, 0x8d405497    ; 02234: v_dual_add_f32 v151, v142, v151 :: v_dual_bitop2_b32 v141, s2, v84 bitop3:0x40
    dd 0xbf870112    ; 02240: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc284090, 0x1a03157c    ; 02244: v_pk_mul_f32 v[144:145], v[124:125], v[138:139]
    dd 0xcc28408e, 0x1a03197a    ; 0224c: v_pk_mul_f32 v[142:143], v[122:123], v[140:141]
    dd 0xbf870122    ; 02254: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x06312390    ; 02258: v_add_f32_e32 v24, v144, v145
    dd 0xcc284090, 0x1a03156e    ; 0225c: v_pk_mul_f32 v[144:145], v[110:111], v[138:139]
    dd 0xcf104118, 0x008e0199, 0x4c004c18    ; 02264: v_dual_add_f32 v24, v24, v142 :: v_dual_add_f32 v76, v153, v76
    dd 0xbf870121    ; 02270: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x06311f18    ; 02274: v_add_f32_e32 v24, v24, v143
    dd 0xcc28408e, 0x1a031972    ; 02278: v_pk_mul_f32 v[142:143], v[114:115], v[140:141]
    dd 0xcf111118, 0x00600090, 0x60001918    ; 02280: v_dual_add_f32 v24, v24, v96 :: v_dual_lshlrev_b32 v96, 16, v25
    dd 0xbf8701c1    ; 0228c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_3)
    dd 0xd76d0050, 0x02023158    ; 02290: v_cvt_pk_bf16_f32 v80, v88, v24
    dd 0x06312390    ; 02298: v_add_f32_e32 v24, v144, v145
    dd 0xcc284090, 0x1a031584    ; 0229c: v_pk_mul_f32 v[144:145], v[132:133], v[138:139]
    dd 0xcc28408a, 0x1a031570    ; 022a4: v_pk_mul_f32 v[138:139], v[112:113], v[138:139]
    dd 0x06311d18    ; 022ac: v_add_f32_e32 v24, v24, v142
    dd 0xbf8701b1    ; 022b0: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_3)
    dd 0x06311f18    ; 022b4: v_add_f32_e32 v24, v24, v143
    dd 0xcc28408e, 0x1a031982    ; 022b8: v_pk_mul_f32 v[142:143], v[130:131], v[140:141]
    dd 0xcc28408c, 0x1a031974    ; 022c0: v_pk_mul_f32 v[140:141], v[116:117], v[140:141]
    dd 0x06312d18    ; 022c8: v_add_f32_e32 v24, v24, v150
    dd 0xbf8700a1    ; 022cc: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd76d0054, 0x02023164    ; 022d0: v_cvt_pk_bf16_f32 v84, v100, v24
    dd 0x06312390    ; 022d8: v_add_f32_e32 v24, v144, v145
    dd 0xcf444090, 0x004d0118, 0x18008e64    ; 022dc: v_dual_lshlrev_b32 v100, 16, v77 :: v_dual_add_f32 v24, v24, v142
    dd 0xbe8200ff, 0xffff0000    ; 022e8: s_mov_b32 s2, 0xffff0000
    dd 0xbf870481    ; 022f0: s_delay_alu instid0(VALU_DEP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf112118, 0x008f0002, 0x8e405018    ; 022f4: v_dual_add_f32 v24, v24, v143 :: v_dual_bitop2_b32 v142, s2, v80 bitop3:0x40
    dd 0x371ea8ff, 0xffff0000    ; 02300: v_and_b32_e32 v143, 0xffff0000, v84
    dd 0xbf870112    ; 02308: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x06313118    ; 0230c: v_add_f32_e32 v24, v24, v152
    dd 0xcc284090, 0x1a031d66    ; 02310: v_pk_mul_f32 v[144:145], v[102:103], v[142:143]
    dd 0xbf870002    ; 02318: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd76d0058, 0x02023197    ; 0231c: v_cvt_pk_bf16_f32 v88, v151, v24
    dd 0xbe8200ff, 0xffff0000    ; 02324: s_mov_b32 s2, 0xffff0000
    dd 0xbf870481    ; 0232c: s_delay_alu instid0(VALU_DEP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf11218a, 0x008b0002, 0x8a405818    ; 02330: v_dual_add_f32 v24, v138, v139 :: v_dual_bitop2_b32 v138, s2, v88 bitop3:0x40
    dd 0xbf870091    ; 0233c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06311918    ; 02340: v_add_f32_e32 v24, v24, v140
    dd 0x06311b18    ; 02344: v_add_f32_e32 v24, v24, v141
    dd 0xbf870091    ; 02348: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x0630b918    ; 0234c: v_add_f32_e32 v24, v24, v92
    dd 0xd76d005c, 0x0202314c    ; 02350: v_cvt_pk_bf16_f32 v92, v76, v24
    dd 0xc9232390, 0x1890a890    ; 02358: v_dual_add_f32 v24, v144, v145 :: v_dual_lshlrev_b32 v145, 16, v84
    dd 0x3120a090    ; 02360: v_lshlrev_b32_e32 v144, 16, v80
    dd 0xbf870113    ; 02364: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x3716b8ff, 0xffff0000    ; 02368: v_and_b32_e32 v139, 0xffff0000, v92
    dd 0xcc284098, 0x1a032166    ; 02370: v_pk_mul_f32 v[152:153], v[102:103], v[144:145]
    dd 0xbf870112    ; 02378: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc28408c, 0x1a031568    ; 0237c: v_pk_mul_f32 v[140:141], v[104:105], v[138:139]
    dd 0x06993398    ; 02384: v_add_f32_e32 v76, v152, v153
    dd 0xbf870092    ; 02388: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06311918    ; 0238c: v_add_f32_e32 v24, v24, v140
    dd 0xcf444090, 0x00580118, 0x18008d8c    ; 02390: v_dual_lshlrev_b32 v140, 16, v88 :: v_dual_add_f32 v24, v24, v141
    dd 0x311ab890    ; 0239c: v_lshlrev_b32_e32 v141, 16, v92
    dd 0xbf870091    ; 023a0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcc284096, 0x1a031968    ; 023a4: v_pk_mul_f32 v[150:151], v[104:105], v[140:141]
    dd 0x06992d4c    ; 023ac: v_add_f32_e32 v76, v76, v150
    dd 0xbf870091    ; 023b0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06992f4c    ; 023b4: v_add_f32_e32 v76, v76, v151
    dd 0xd76d0018, 0x0202314c    ; 023b8: v_cvt_pk_bf16_f32 v24, v76, v24
    dd 0xcc3d104c, 0x1a01e559    ; 023c0: v_fma_mix_f32_bf16 v76, v89, 1.0, 0 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1859, 0x1a01e559    ; 023c8: v_fma_mix_f32_bf16 v89, v89, 1.0, 0 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xbf870112    ; 023d0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc3d104c, 0x1d31e55d    ; 023d4: v_fma_mix_f32_bf16 v76, v93, 1.0, v76 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1859, 0x1d65e55d    ; 023dc: v_fma_mix_f32_bf16 v89, v93, 1.0, v89 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xbf870112    ; 023e4: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc3d104c, 0x1d31e561    ; 023e8: v_fma_mix_f32_bf16 v76, v97, 1.0, v76 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1859, 0x1d65e561    ; 023f0: v_fma_mix_f32_bf16 v89, v97, 1.0, v89 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0x30c2a290    ; 023f8: v_lshlrev_b32_e32 v97, 16, v81
    dd 0xbf870193    ; 023fc: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcc3d104c, 0x1d31e565    ; 02400: v_fma_mix_f32_bf16 v76, v101, 1.0, v76 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1859, 0x1d65e565    ; 02408: v_fma_mix_f32_bf16 v89, v101, 1.0, v89 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0x30caaa90    ; 02410: v_lshlrev_b32_e32 v101, 16, v85
    dd 0xbf870194    ; 02414: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcc284096, 0x1a02c17c    ; 02418: v_pk_mul_f32 v[150:151], v[124:125], v[96:97]
    dd 0xd76d005d, 0x0202b34c    ; 02420: v_cvt_pk_bf16_f32 v93, v76, v89
    dd 0xbf870112    ; 02428: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x072d2f96    ; 0242c: v_add_f32_e32 v150, v150, v151
    dd 0xcc3d004c, 0x8a02d55d    ; 02430: v_fma_mix_f32_bf16 v76, v93, v106, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d0859, 0x8a02d55d    ; 02438: v_fma_mix_f32_bf16 v89, v93, v106, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d0098, 0x8a02d75d    ; 02440: v_fma_mix_f32_bf16 v152, v93, v107, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d0899, 0x8a02d75d    ; 02448: v_fma_mix_f32_bf16 v153, v93, v107, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc28406a, 0x1a02c97a    ; 02450: v_pk_mul_f32 v[106:107], v[122:123], v[100:101]
    dd 0xcc3d009a, 0x8a02d95d    ; 02458: v_fma_mix_f32_bf16 v154, v93, v108, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d086c, 0x8a02d95d    ; 02460: v_fma_mix_f32_bf16 v108, v93, v108, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xbf870123    ; 02468: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x06d4d596    ; 0246c: v_add_f32_e32 v106, v150, v106
    dd 0xcc284096, 0x1a02c16e    ; 02470: v_pk_mul_f32 v[150:151], v[110:111], v[96:97]
    dd 0x06d4d76a    ; 02478: v_add_f32_e32 v106, v106, v107
    dd 0xbf870221    ; 0247c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0x0736996a    ; 02480: v_add_f32_e32 v155, v106, v76
    dd 0xcc28406a, 0x1a02c972    ; 02484: v_pk_mul_f32 v[106:107], v[114:115], v[100:101]
    dd 0x06992f96    ; 0248c: v_add_f32_e32 v76, v150, v151
    dd 0xcc284096, 0x1a02c184    ; 02490: v_pk_mul_f32 v[150:151], v[132:133], v[96:97]
    dd 0xcc284060, 0x1a02c170    ; 02498: v_pk_mul_f32 v[96:97], v[112:113], v[96:97]
    dd 0xbf870093    ; 024a0: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x0698d54c    ; 024a4: v_add_f32_e32 v76, v76, v106
    dd 0x0698d74c    ; 024a8: v_add_f32_e32 v76, v76, v107
    dd 0xcc28406a, 0x1a02c982    ; 024ac: v_pk_mul_f32 v[106:107], v[130:131], v[100:101]
    dd 0xcc284064, 0x1a02c974    ; 024b4: v_pk_mul_f32 v[100:101], v[116:117], v[100:101]
    dd 0xbf870093    ; 024bc: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf10414c, 0x00980196, 0x4c009798    ; 024c0: v_dual_add_f32 v152, v76, v152 :: v_dual_add_f32 v76, v150, v151
    dd 0x0698d54c    ; 024cc: v_add_f32_e32 v76, v76, v106
    dd 0xbf870091    ; 024d0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x0698d74c    ; 024d4: v_add_f32_e32 v76, v76, v107
    dd 0x072d354c    ; 024d8: v_add_f32_e32 v150, v76, v154
    dd 0x0698c360    ; 024dc: v_add_f32_e32 v76, v96, v97
    dd 0x36c2a2ff, 0xffff0000    ; 024e0: v_and_b32_e32 v97, 0xffff0000, v81
    dd 0xbe8200ff, 0xffff0000    ; 024e8: s_mov_b32 s2, 0xffff0000
    dd 0xbf870482    ; 024f0: s_delay_alu instid0(VALU_DEP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf11214c, 0x00640002, 0x6040194c    ; 024f4: v_dual_add_f32 v76, v76, v100 :: v_dual_bitop2_b32 v96, s2, v25 bitop3:0x40
    dd 0x36c89aff, 0xffff0000    ; 02500: v_and_b32_e32 v100, 0xffff0000, v77
    dd 0xbf870092    ; 02508: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcc28406a, 0x1a02c17c    ; 0250c: v_pk_mul_f32 v[106:107], v[124:125], v[96:97]
    dd 0xcf10416a, 0x006b014c, 0x97006519    ; 02514: v_dual_add_f32 v25, v106, v107 :: v_dual_add_f32 v151, v76, v101
    dd 0x36caaaff, 0xffff0000    ; 02520: v_and_b32_e32 v101, 0xffff0000, v85
    dd 0xcc28406a, 0x1a02c16e    ; 02528: v_pk_mul_f32 v[106:107], v[110:111], v[96:97]
    dd 0xbf870092    ; 02530: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcc28404c, 0x1a02c97a    ; 02534: v_pk_mul_f32 v[76:77], v[122:123], v[100:101]
    dd 0x06329919    ; 0253c: v_add_f32_e32 v25, v25, v76
    dd 0xbf870121    ; 02540: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x06329b19    ; 02544: v_add_f32_e32 v25, v25, v77
    dd 0xcc28404c, 0x1a02c972    ; 02548: v_pk_mul_f32 v[76:77], v[114:115], v[100:101]
    dd 0x0632b319    ; 02550: v_add_f32_e32 v25, v25, v89
    dd 0xbf8701c1    ; 02554: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_3)
    dd 0xd76d0051, 0x0202339b    ; 02558: v_cvt_pk_bf16_f32 v81, v155, v25
    dd 0x0632d76a    ; 02560: v_add_f32_e32 v25, v106, v107
    dd 0xcc28406a, 0x1a02c184    ; 02564: v_pk_mul_f32 v[106:107], v[132:133], v[96:97]
    dd 0xcc284060, 0x1a02c170    ; 0256c: v_pk_mul_f32 v[96:97], v[112:113], v[96:97]
    dd 0x06329919    ; 02574: v_add_f32_e32 v25, v25, v76
    dd 0xbf870121    ; 02578: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x06329b19    ; 0257c: v_add_f32_e32 v25, v25, v77
    dd 0xcc28404c, 0x1a02c982    ; 02580: v_pk_mul_f32 v[76:77], v[130:131], v[100:101]
    dd 0x06333319    ; 02588: v_add_f32_e32 v25, v25, v153
    dd 0xbf8700a1    ; 0258c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd76d0055, 0x02023398    ; 02590: v_cvt_pk_bf16_f32 v85, v152, v25
    dd 0x0632d76a    ; 02598: v_add_f32_e32 v25, v106, v107
    dd 0x06329919    ; 0259c: v_add_f32_e32 v25, v25, v76
    dd 0xbf870001    ; 025a0: s_delay_alu instid0(VALU_DEP_1)
    dd 0x06329b19    ; 025a4: v_add_f32_e32 v25, v25, v77
    dd 0xcc28404c, 0x1a02c974    ; 025a8: v_pk_mul_f32 v[76:77], v[116:117], v[100:101]
    dd 0x36caaaff, 0xffff0000    ; 025b0: v_and_b32_e32 v101, 0xffff0000, v85
    dd 0xbe8200ff, 0xffff0000    ; 025b8: s_mov_b32 s2, 0xffff0000
    dd 0xbf870483    ; 025c0: s_delay_alu instid0(VALU_DEP_3) | instid1(SALU_CYCLE_1)
    dd 0xcf112119, 0x006c0002, 0x64405119    ; 025c4: v_dual_add_f32 v25, v25, v108 :: v_dual_bitop2_b32 v100, s2, v81 bitop3:0x40
    dd 0xbf870111    ; 025d0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc28406a, 0x1a02c966    ; 025d4: v_pk_mul_f32 v[106:107], v[102:103], v[100:101]
    dd 0xd76d0059, 0x02023396    ; 025dc: v_cvt_pk_bf16_f32 v89, v150, v25
    dd 0x0632c360    ; 025e4: v_add_f32_e32 v25, v96, v97
    dd 0xbf870121    ; 025e8: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x06329919    ; 025ec: v_add_f32_e32 v25, v25, v76
    dd 0xcc3d004c, 0x8a02db5d    ; 025f0: v_fma_mix_f32_bf16 v76, v93, v109, neg(0) op_sel_hi:[1,0,0]
    dd 0x06329b19    ; 025f8: v_add_f32_e32 v25, v25, v77
    dd 0xcc3d084d, 0x8a02db5d    ; 025fc: v_fma_mix_f32_bf16 v77, v93, v109, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xbf870091    ; 02604: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xc9089997, 0x4c189b19    ; 02608: v_dual_add_f32 v76, v151, v76 :: v_dual_add_f32 v25, v25, v77
    dd 0xd76d005d, 0x0202334c    ; 02610: v_cvt_pk_bf16_f32 v93, v76, v25
    dd 0x3698b2ff, 0xffff0000    ; 02618: v_and_b32_e32 v76, 0xffff0000, v89
    dd 0xcf11116a, 0x006b0090, 0x6b005519    ; 02620: v_dual_add_f32 v25, v106, v107 :: v_dual_lshlrev_b32 v107, 16, v85
    dd 0x30d4a290    ; 0262c: v_lshlrev_b32_e32 v106, 16, v81
    dd 0xbf870114    ; 02630: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x369abaff, 0xffff0000    ; 02634: v_and_b32_e32 v77, 0xffff0000, v93
    dd 0xcc284066, 0x1a02d566    ; 0263c: v_pk_mul_f32 v[102:103], v[102:103], v[106:107]
    dd 0xbf870092    ; 02644: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcc284060, 0x1a029968    ; 02648: v_pk_mul_f32 v[96:97], v[104:105], v[76:77]
    dd 0xc908cf66, 0x6618c119    ; 02650: v_dual_add_f32 v102, v102, v103 :: v_dual_add_f32 v25, v25, v96
    dd 0x30c0b290    ; 02658: v_lshlrev_b32_e32 v96, 16, v89
    dd 0xbf8700a2    ; 0265c: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x0632c319    ; 02660: v_add_f32_e32 v25, v25, v97
    dd 0x30c2ba90    ; 02664: v_lshlrev_b32_e32 v97, 16, v93
    dd 0xcc284068, 0x1a02c168    ; 02668: v_pk_mul_f32 v[104:105], v[104:105], v[96:97]
    dd 0xbf870091    ; 02670: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06ccd166    ; 02674: v_add_f32_e32 v102, v102, v104
    dd 0x06ccd366    ; 02678: v_add_f32_e32 v102, v102, v105
    dd 0xbf870001    ; 0267c: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd76d0019, 0x02023366    ; 02680: v_cvt_pk_bf16_f32 v25, v102, v25
    dd 0xbfa30017    ; 02688: s_cbranch_vccz 23
    dd 0xa9963c10    ; 0268c: s_add_nc_u64 s[22:23], s[16:17], s[60:61]
    dd 0xbf8704a9    ; 02690: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x50cd2416    ; 02694: v_add_nc_u64_e32 v[102:103], s[22:23], v[146:147]
    dd 0xa9963638    ; 02698: s_add_nc_u64 s[22:23], s[56:57], s[54:55]
    dd 0x50d12416    ; 0269c: v_add_nc_u64_e32 v[104:105], s[22:23], v[146:147]
    dd 0xbf881f9f    ; 026a0: s_wait_alu depctr_va_vdst(1)
    dd 0xbf850003    ; 026a4: s_clause 0x3
    dd 0xee07407c, 0x27000000, 0x00000066    ; 026a8: global_store_b128 v[102:103], v[78:81], off
    dd 0xee07407c, 0x29000000, 0x00280066    ; 026b4: global_store_b128 v[102:103], v[82:85], off offset:10240
    dd 0xee07407c, 0x2b000000, 0x00500066    ; 026c0: global_store_b128 v[102:103], v[86:89], off offset:20480
    dd 0xee07407c, 0x2d000000, 0x00780066    ; 026cc: global_store_b128 v[102:103], v[90:93], off offset:30720
    dd 0xbf880f9f    ; 026d8: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x0b000000, 0x00000068    ; 026dc: global_store_b128 v[104:105], v[22:25], off
    dd 0xbfc50001    ; 026e8: s_wait_xcnt 0x1
    dd 0xbf88ff83    ; 026ec: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf0c317e, 0x007e017f, 0x67007f01    ; 026f0: v_dual_mul_f32 v1, v126, v126 :: v_dual_mul_f32 v103, v127, v127
    dd 0xbfc50000    ; 026fc: s_wait_xcnt 0x0
    dd 0xcf0c3186, 0x00860178, 0x68007866    ; 02700: v_dual_mul_f32 v102, v134, v134 :: v_dual_mul_f32 v104, v120, v120
    dd 0xc8c70f87, 0x696d0180    ; 0270c: v_dual_mul_f32 v105, v135, v135 :: v_dual_mul_f32 v108, v128, v128
    dd 0xc8c70381, 0x6d5ebd5e    ; 02714: v_dual_mul_f32 v109, v129, v129 :: v_dual_mul_f32 v94, v94, v94
    dd 0xbf8701b3    ; 0271c: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(VALU_DEP_3)
    dd 0x0602cd01    ; 02720: v_add_f32_e32 v1, v1, v102
    dd 0xc8c6f379, 0x665ebf5f    ; 02724: v_dual_mul_f32 v102, v121, v121 :: v_dual_mul_f32 v95, v95, v95
    dd 0xc8c6c763, 0x636f1d8e    ; 0272c: v_dual_mul_f32 v99, v99, v99 :: v_dual_mul_f32 v110, v142, v142
    dd 0xcf103101, 0x00690188, 0x69008801    ; 02734: v_dual_add_f32 v1, v1, v105 :: v_dual_mul_f32 v105, v136, v136
    dd 0xcf0c3164, 0x00640162, 0x62006264    ; 02740: v_dual_mul_f32 v100, v100, v100 :: v_dual_mul_f32 v98, v98, v98
    dd 0xc8c6954a, 0x4a4a974b    ; 0274c: v_dual_mul_f32 v74, v74, v74 :: v_dual_mul_f32 v75, v75, v75
    dd 0xbf870243    ; 02754: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_3) | instid1(VALU_DEP_4)
    dd 0x06020367    ; 02758: v_add_f32_e32 v1, v103, v1
    dd 0xcf0c3189, 0x00890190, 0x6f009067    ; 0275c: v_dual_mul_f32 v103, v137, v137 :: v_dual_mul_f32 v111, v144, v144
    dd 0x06bcd35e    ; 02768: v_add_f32_e32 v94, v94, v105
    dd 0x10d32391    ; 0276c: v_mul_f32_e32 v105, v145, v145
    dd 0xc906d901, 0x016d1f8f    ; 02770: v_dual_add_f32 v1, v1, v108 :: v_dual_mul_f32 v108, v143, v143
    dd 0xbf04464a    ; 02778: s_cmp_lt_i32 s74, s70
    dd 0xbf88ef9f    ; 0277c: s_wait_alu depctr_va_vdst(14)
    dd 0xdb7c2820, 0x00004e94    ; 02780: ds_store_b128 v148, v[78:81] offset:10272
    dd 0xdb7c2a20, 0x00005294    ; 02788: ds_store_b128 v148, v[82:85] offset:10784
    dd 0xdb7c2c20, 0x00005694    ; 02790: ds_store_b128 v148, v[86:89] offset:11296
    dd 0xdb7c2820, 0x00005a95    ; 02798: ds_store_b128 v149, v[90:93] offset:10272
    dd 0x982b80c1    ; 027a0: s_cselect_b32 s43, -1, 0
    dd 0xc9060368, 0x0168d56a    ; 027a4: v_dual_add_f32 v1, v104, v1 :: v_dual_mul_f32 v104, v106, v106
    dd 0x06bccf5e    ; 027ac: v_add_f32_e32 v94, v94, v103
    dd 0xcf10316e, 0x006f0165, 0x65006567    ; 027b0: v_dual_add_f32 v103, v110, v111 :: v_dual_mul_f32 v101, v101, v101
    dd 0xbf870193    ; 027bc: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xc906db01, 0x016ad76b    ; 027c0: v_dual_add_f32 v1, v1, v109 :: v_dual_mul_f32 v106, v107, v107
    dd 0xcf104164, 0x0068015f, 0x5e005e64    ; 027c8: v_dual_add_f32 v100, v100, v104 :: v_dual_add_f32 v94, v95, v94
    dd 0x84098109    ; 027d4: s_lshl_b32 s9, s9, 1
    dd 0xbf870112    ; 027d8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x06020366    ; 027dc: v_add_f32_e32 v1, v102, v1
    dd 0xc908d367, 0x5f64d564    ; 027e0: v_dual_add_f32 v95, v103, v105 :: v_dual_add_f32 v100, v100, v106
    dd 0xbf8701a3    ; 027e8: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xcf10315e, 0x0062018c, 0x62008c5e    ; 027ec: v_dual_add_f32 v94, v94, v98 :: v_dual_mul_f32 v98, v140, v140
    dd 0x10c0c160    ; 027f8: v_mul_f32_e32 v96, v96, v96
    dd 0xc908bf6c, 0x5f64c965    ; 027fc: v_dual_add_f32 v95, v108, v95 :: v_dual_add_f32 v100, v101, v100
    dd 0xbf8701a3    ; 02804: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0x0694bd4a    ; 02808: v_add_f32_e32 v74, v74, v94
    dd 0xcf0c318a, 0x008a014c, 0x4c004c5e    ; 0280c: v_dual_mul_f32 v94, v138, v138 :: v_dual_mul_f32 v76, v76, v76
    dd 0xc908c55f, 0x5f60c164    ; 02818: v_dual_add_f32 v95, v95, v98 :: v_dual_add_f32 v96, v100, v96
    dd 0xbf8701a3    ; 02820: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xcf10314a, 0x0063018d, 0x62008d4a    ; 02824: v_dual_add_f32 v74, v74, v99 :: v_dual_mul_f32 v98, v141, v141
    dd 0xcc3d1863, 0x9a022d16    ; 02830: v_fma_mix_f32_bf16 v99, v22, v22, neg(0) op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xc906bf5e, 0x5e5ec361    ; 02838: v_dual_add_f32 v94, v94, v95 :: v_dual_mul_f32 v95, v97, v97
    dd 0xbf870113    ; 02840: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcf10414c, 0x0060014b, 0x4a004a4c    ; 02844: v_dual_add_f32 v76, v76, v96 :: v_dual_add_f32 v74, v75, v74
    dd 0xc8c9178b, 0x4b5ec55e    ; 02850: v_dual_mul_f32 v75, v139, v139 :: v_dual_add_f32 v94, v94, v98
    dd 0xbf8701a2    ; 02858: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xc8c89b4d, 0x4d4cbf4c    ; 0285c: v_dual_mul_f32 v77, v77, v77 :: v_dual_add_f32 v76, v76, v95
    dd 0xca100101, 0x5f620101    ; 02864: v_dual_mov_b32 v95, v1 :: v_dual_mov_b32 v98, v1
    dd 0xca08014a, 0x644abd4b    ; 0286c: v_dual_mov_b32 v100, v74 :: v_dual_add_f32 v75, v75, v94
    dd 0xbf870193    ; 02874: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf20414a, 0x0000014d, 0x4c004c5e    ; 02878: v_dual_mov_b32 v94, v74 :: v_dual_add_f32 v76, v77, v76
    dd 0x7ebe02e9, 0x0000005f    ; 02884: v_mov_b32_dpp v95, v95 dpp8:[0,0,0,0,0,0,0,0]
    dd 0xcc3d0061, 0x9a022d16    ; 0288c: v_fma_mix_f32_bf16 v97, v22, v22, neg(0) op_sel_hi:[1,1,0]
    dd 0xbf870214    ; 02894: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x7e9a034b    ; 02898: v_mov_b32_e32 v77, v75
    dd 0x7ebc02e9, 0x0000005e    ; 0289c: v_mov_b32_dpp v94, v94 dpp8:[0,0,0,0,0,0,0,0]
    dd 0xbf870224    ; 028a4: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0xca08014c, 0x605ebe80    ; 028a8: v_dual_mov_b32 v96, v76 :: v_dual_add_f32 v95, 0, v95
    dd 0x7ec402e9, 0x24924962    ; 028b0: v_mov_b32_dpp v98, v98 dpp8:[1,1,1,1,1,1,1,1]
    dd 0x7e9a02e9, 0x0000004d    ; 028b8: v_mov_b32_dpp v77, v77 dpp8:[0,0,0,0,0,0,0,0]
    dd 0xbf870214    ; 028c0: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x06bcbc80    ; 028c4: v_add_f32_e32 v94, 0, v94
    dd 0x7ec002e9, 0x00000060    ; 028c8: v_mov_b32_dpp v96, v96 dpp8:[0,0,0,0,0,0,0,0]
    dd 0x7ec802e9, 0x24924964    ; 028d0: v_mov_b32_dpp v100, v100 dpp8:[1,1,1,1,1,1,1,1]
    dd 0xcc3d1865, 0x9a022f17    ; 028d8: v_fma_mix_f32_bf16 v101, v23, v23, neg(0) op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0x069a9b5f    ; 028e0: v_add_f32_e32 v77, v95, v77
    dd 0xbf8701a4    ; 028e4: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xca08014b, 0x5f5ec15e    ; 028e8: v_dual_mov_b32 v95, v75 :: v_dual_add_f32 v94, v94, v96
    dd 0xca08014c, 0x6060c761    ; 028f0: v_dual_mov_b32 v96, v76 :: v_dual_add_f32 v97, v97, v99
    dd 0x069ac54d    ; 028f8: v_add_f32_e32 v77, v77, v98
    dd 0xbf870213    ; 028fc: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x7ebe02e9, 0x2492495f    ; 02900: v_mov_b32_dpp v95, v95 dpp8:[1,1,1,1,1,1,1,1]
    dd 0x06bcc95e    ; 02908: v_add_f32_e32 v94, v94, v100
    dd 0xbf870244    ; 0290c: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_3) | instid1(VALU_DEP_4)
    dd 0x7ec002e9, 0x24924960    ; 02910: v_mov_b32_dpp v96, v96 dpp8:[1,1,1,1,1,1,1,1]
    dd 0xcf208101, 0x0000014a, 0x64000062    ; 02918: v_dual_mov_b32 v98, v1 :: v_dual_mov_b32 v100, v74
    dd 0xcc3d0063, 0x9a022f17    ; 02924: v_fma_mix_f32_bf16 v99, v23, v23, neg(0) op_sel_hi:[1,1,0]
    dd 0xcf10814d, 0x005f014b, 0x5f00004d    ; 0292c: v_dual_add_f32 v77, v77, v95 :: v_dual_mov_b32 v95, v75
    dd 0x06bcc15e    ; 02938: v_add_f32_e32 v94, v94, v96
    dd 0xbf870244    ; 0293c: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_3) | instid1(VALU_DEP_4)
    dd 0x7ec402e9, 0x49249262    ; 02940: v_mov_b32_dpp v98, v98 dpp8:[2,2,2,2,2,2,2,2]
    dd 0x7ec802e9, 0x49249264    ; 02948: v_mov_b32_dpp v100, v100 dpp8:[2,2,2,2,2,2,2,2]
    dd 0x7ec0034c    ; 02950: v_mov_b32_e32 v96, v76
    dd 0x7ebe02e9, 0x4924925f    ; 02954: v_mov_b32_dpp v95, v95 dpp8:[2,2,2,2,2,2,2,2]
    dd 0xcf104163, 0x0065014d, 0x4d006263    ; 0295c: v_dual_add_f32 v99, v99, v101 :: v_dual_add_f32 v77, v77, v98
    dd 0xbf870214    ; 02968: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xcf10815e, 0x00640101, 0x6200005e    ; 0296c: v_dual_add_f32 v94, v94, v100 :: v_dual_mov_b32 v98, v1
    dd 0x7ec002e9, 0x49249260    ; 02978: v_mov_b32_dpp v96, v96 dpp8:[2,2,2,2,2,2,2,2]
    dd 0xbf870223    ; 02980: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0xca08014a, 0x644cbf4d    ; 02984: v_dual_mov_b32 v100, v74 :: v_dual_add_f32 v77, v77, v95
    dd 0x7ebe034b    ; 0298c: v_mov_b32_e32 v95, v75
    dd 0x7ec402e9, 0x6db6db62    ; 02990: v_mov_b32_dpp v98, v98 dpp8:[3,3,3,3,3,3,3,3]
    dd 0xbf870214    ; 02998: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x06bcc15e    ; 0299c: v_add_f32_e32 v94, v94, v96
    dd 0x7ec802e9, 0x6db6db64    ; 029a0: v_mov_b32_dpp v100, v100 dpp8:[3,3,3,3,3,3,3,3]
    dd 0x7ec0034c    ; 029a8: v_mov_b32_e32 v96, v76
    dd 0x7ebe02e9, 0x6db6db5f    ; 029ac: v_mov_b32_dpp v95, v95 dpp8:[3,3,3,3,3,3,3,3]
    dd 0x069ac54d    ; 029b4: v_add_f32_e32 v77, v77, v98
    dd 0xcf208101, 0x0000014a, 0x66000062    ; 029b8: v_dual_mov_b32 v98, v1 :: v_dual_mov_b32 v102, v74
    dd 0x06bcc95e    ; 029c4: v_add_f32_e32 v94, v94, v100
    dd 0x7ec002e9, 0x6db6db60    ; 029c8: v_mov_b32_dpp v96, v96 dpp8:[3,3,3,3,3,3,3,3]
    dd 0xcc3d0065, 0x9a023118    ; 029d0: v_fma_mix_f32_bf16 v101, v24, v24, neg(0) op_sel_hi:[1,1,0]
    dd 0xcc3d1864, 0x9a023118    ; 029d8: v_fma_mix_f32_bf16 v100, v24, v24, neg(0) op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0x069abf4d    ; 029e0: v_add_f32_e32 v77, v77, v95
    dd 0x7ec402e9, 0x92492462    ; 029e4: v_mov_b32_dpp v98, v98 dpp8:[4,4,4,4,4,4,4,4]
    dd 0xc910c15e, 0x5e5e014b    ; 029ec: v_dual_add_f32 v94, v94, v96 :: v_dual_mov_b32 v95, v75
    dd 0x7ec0034c    ; 029f4: v_mov_b32_e32 v96, v76
    dd 0x7ecc02e9, 0x92492466    ; 029f8: v_mov_b32_dpp v102, v102 dpp8:[4,4,4,4,4,4,4,4]
    dd 0x06c8c965    ; 02a00: v_add_f32_e32 v100, v101, v100
    dd 0x069ac54d    ; 02a04: v_add_f32_e32 v77, v77, v98
    dd 0x7ebe02e9, 0x9249245f    ; 02a08: v_mov_b32_dpp v95, v95 dpp8:[4,4,4,4,4,4,4,4]
    dd 0x7ec002e9, 0x92492460    ; 02a10: v_mov_b32_dpp v96, v96 dpp8:[4,4,4,4,4,4,4,4]
    dd 0xcf10815e, 0x00660101, 0x6200005e    ; 02a18: v_dual_add_f32 v94, v94, v102 :: v_dual_mov_b32 v98, v1
    dd 0xbf870113    ; 02a24: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xca08014a, 0x664cbf4d    ; 02a28: v_dual_mov_b32 v102, v74 :: v_dual_add_f32 v77, v77, v95
    dd 0xca08014b, 0x5f5ec15e    ; 02a30: v_dual_mov_b32 v95, v75 :: v_dual_add_f32 v94, v94, v96
    dd 0xbf870193    ; 02a38: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x7ec402e9, 0xb6db6d62    ; 02a3c: v_mov_b32_dpp v98, v98 dpp8:[5,5,5,5,5,5,5,5]
    dd 0x7ecc02e9, 0xb6db6d66    ; 02a44: v_mov_b32_dpp v102, v102 dpp8:[5,5,5,5,5,5,5,5]
    dd 0x7ec0034c    ; 02a4c: v_mov_b32_e32 v96, v76
    dd 0xcc3d0065, 0x9a023319    ; 02a50: v_fma_mix_f32_bf16 v101, v25, v25, neg(0) op_sel_hi:[1,1,0]
    dd 0xcc3d1867, 0x9a023319    ; 02a58: v_fma_mix_f32_bf16 v103, v25, v25, neg(0) op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0x069ac54d    ; 02a60: v_add_f32_e32 v77, v77, v98
    dd 0x7ebe02e9, 0xb6db6d5f    ; 02a64: v_mov_b32_dpp v95, v95 dpp8:[5,5,5,5,5,5,5,5]
    dd 0x06bccd5e    ; 02a6c: v_add_f32_e32 v94, v94, v102
    dd 0x7ec002e9, 0xb6db6d60    ; 02a70: v_mov_b32_dpp v96, v96 dpp8:[5,5,5,5,5,5,5,5]
    dd 0x06c4cf65    ; 02a78: v_add_f32_e32 v98, v101, v103
    dd 0x7eca0361    ; 02a7c: v_mov_b32_e32 v101, v97
    dd 0xcf10814d, 0x005f0163, 0x5f00004d    ; 02a80: v_dual_add_f32 v77, v77, v95 :: v_dual_mov_b32 v95, v99
    dd 0xbf870224    ; 02a8c: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0xcf10815e, 0x00600101, 0x6000005e    ; 02a90: v_dual_add_f32 v94, v94, v96 :: v_dual_mov_b32 v96, v1
    dd 0x7ecc0364    ; 02a9c: v_mov_b32_e32 v102, v100
    dd 0x7eca02e9, 0x00000065    ; 02aa0: v_mov_b32_dpp v101, v101 dpp8:[0,0,0,0,0,0,0,0]
    dd 0xbf870244    ; 02aa8: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_3) | instid1(VALU_DEP_4)
    dd 0x7ebe02e9, 0x0000005f    ; 02aac: v_mov_b32_dpp v95, v95 dpp8:[0,0,0,0,0,0,0,0]
    dd 0x7ece0362    ; 02ab4: v_mov_b32_e32 v103, v98
    dd 0x7ec002e9, 0xdb6db660    ; 02ab8: v_mov_b32_dpp v96, v96 dpp8:[6,6,6,6,6,6,6,6]
    dd 0x7ecc02e9, 0x00000066    ; 02ac0: v_mov_b32_dpp v102, v102 dpp8:[0,0,0,0,0,0,0,0]
    dd 0xcf104080, 0x00650080, 0x5f005f65    ; 02ac8: v_dual_add_f32 v101, 0, v101 :: v_dual_add_f32 v95, 0, v95
    dd 0x7ed00361    ; 02ad4: v_mov_b32_e32 v104, v97
    dd 0x7ece02e9, 0x00000067    ; 02ad8: v_mov_b32_dpp v103, v103 dpp8:[0,0,0,0,0,0,0,0]
    dd 0xc910c14d, 0x4d600163    ; 02ae0: v_dual_add_f32 v77, v77, v96 :: v_dual_mov_b32 v96, v99
    dd 0xbf870214    ; 02ae8: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x06cacd65    ; 02aec: v_add_f32_e32 v101, v101, v102
    dd 0x7ed002e9, 0x24924968    ; 02af0: v_mov_b32_dpp v104, v104 dpp8:[1,1,1,1,1,1,1,1]
    dd 0xbf870234    ; 02af8: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_2) | instid1(VALU_DEP_4)
    dd 0xc910cf5f, 0x5f660164    ; 02afc: v_dual_add_f32 v95, v95, v103 :: v_dual_mov_b32 v102, v100
    dd 0x7ece0362    ; 02b04: v_mov_b32_e32 v103, v98
    dd 0x7ec002e9, 0x24924960    ; 02b08: v_mov_b32_dpp v96, v96 dpp8:[1,1,1,1,1,1,1,1]
    dd 0xcf20414b, 0x00000165, 0x65006869    ; 02b10: v_dual_mov_b32 v105, v75 :: v_dual_add_f32 v101, v101, v104
    dd 0xbf870214    ; 02b1c: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x7ecc02e9, 0x24924966    ; 02b20: v_mov_b32_dpp v102, v102 dpp8:[1,1,1,1,1,1,1,1]
    dd 0x7ece02e9, 0x24924967    ; 02b28: v_mov_b32_dpp v103, v103 dpp8:[1,1,1,1,1,1,1,1]
    dd 0xbf870194    ; 02b30: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xc910c15f, 0x5f600161    ; 02b34: v_dual_add_f32 v95, v95, v96 :: v_dual_mov_b32 v96, v97
    dd 0xca080163, 0x6864cd65    ; 02b3c: v_dual_mov_b32 v104, v99 :: v_dual_add_f32 v101, v101, v102
    dd 0x7ed202e9, 0xdb6db669    ; 02b44: v_mov_b32_dpp v105, v105 dpp8:[6,6,6,6,6,6,6,6]
    dd 0xbf870213    ; 02b4c: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xc910cf5f, 0x5f660164    ; 02b50: v_dual_add_f32 v95, v95, v103 :: v_dual_mov_b32 v102, v100
    dd 0x7ec002e9, 0x49249260    ; 02b58: v_mov_b32_dpp v96, v96 dpp8:[2,2,2,2,2,2,2,2]
    dd 0xbf870214    ; 02b60: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x7ed002e9, 0x49249268    ; 02b64: v_mov_b32_dpp v104, v104 dpp8:[2,2,2,2,2,2,2,2]
    dd 0xcf204162, 0x0000014d, 0x4d006967    ; 02b6c: v_dual_mov_b32 v103, v98 :: v_dual_add_f32 v77, v77, v105
    dd 0xbf870214    ; 02b78: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x7ecc02e9, 0x49249266    ; 02b7c: v_mov_b32_dpp v102, v102 dpp8:[2,2,2,2,2,2,2,2]
    dd 0x06c0c165    ; 02b84: v_add_f32_e32 v96, v101, v96
    dd 0xbf870214    ; 02b88: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xcf10815f, 0x00680161, 0x6500005f    ; 02b8c: v_dual_add_f32 v95, v95, v104 :: v_dual_mov_b32 v101, v97
    dd 0x7ece02e9, 0x49249267    ; 02b98: v_mov_b32_dpp v103, v103 dpp8:[2,2,2,2,2,2,2,2]
    dd 0xca10014a, 0x68680163    ; 02ba0: v_dual_mov_b32 v104, v74 :: v_dual_mov_b32 v105, v99
    dd 0xbf870214    ; 02ba8: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x06c0cd60    ; 02bac: v_add_f32_e32 v96, v96, v102
    dd 0x7eca02e9, 0x6db6db65    ; 02bb0: v_mov_b32_dpp v101, v101 dpp8:[3,3,3,3,3,3,3,3]
    dd 0xbf870214    ; 02bb8: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xc910cf5f, 0x5f660164    ; 02bbc: v_dual_add_f32 v95, v95, v103 :: v_dual_mov_b32 v102, v100
    dd 0x7ed202e9, 0x6db6db69    ; 02bc4: v_mov_b32_dpp v105, v105 dpp8:[3,3,3,3,3,3,3,3]
    dd 0xbf870223    ; 02bcc: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0xca080162, 0x6760cb60    ; 02bd0: v_dual_mov_b32 v103, v98 :: v_dual_add_f32 v96, v96, v101
    dd 0x7ed002e9, 0xdb6db668    ; 02bd8: v_mov_b32_dpp v104, v104 dpp8:[6,6,6,6,6,6,6,6]
    dd 0x7ecc02e9, 0x6db6db66    ; 02be0: v_mov_b32_dpp v102, v102 dpp8:[3,3,3,3,3,3,3,3]
    dd 0xbf870214    ; 02be8: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xcf10815f, 0x00690161, 0x6500005f    ; 02bec: v_dual_add_f32 v95, v95, v105 :: v_dual_mov_b32 v101, v97
    dd 0x7ece02e9, 0x6db6db67    ; 02bf8: v_mov_b32_dpp v103, v103 dpp8:[3,3,3,3,3,3,3,3]
    dd 0xbf870214    ; 02c00: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xcf10815e, 0x00680163, 0x6800005e    ; 02c04: v_dual_add_f32 v94, v94, v104 :: v_dual_mov_b32 v104, v99
    dd 0x06c0cd60    ; 02c10: v_add_f32_e32 v96, v96, v102
    dd 0xbf870214    ; 02c14: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x7eca02e9, 0x92492465    ; 02c18: v_mov_b32_dpp v101, v101 dpp8:[4,4,4,4,4,4,4,4]
    dd 0xc910cf5f, 0x5f660164    ; 02c20: v_dual_add_f32 v95, v95, v103 :: v_dual_mov_b32 v102, v100
    dd 0x7ece0362    ; 02c28: v_mov_b32_e32 v103, v98
    dd 0x7ed002e9, 0x92492468    ; 02c2c: v_mov_b32_dpp v104, v104 dpp8:[4,4,4,4,4,4,4,4]
    dd 0x7ed2034c    ; 02c34: v_mov_b32_e32 v105, v76
    dd 0xc910cb60, 0x60640161    ; 02c38: v_dual_add_f32 v96, v96, v101 :: v_dual_mov_b32 v101, v97
    dd 0x7ecc02e9, 0x92492466    ; 02c40: v_mov_b32_dpp v102, v102 dpp8:[4,4,4,4,4,4,4,4]
    dd 0xbf870004    ; 02c48: s_delay_alu instid0(VALU_DEP_4)
    dd 0x06bed15f    ; 02c4c: v_add_f32_e32 v95, v95, v104
    dd 0x7ece02e9, 0x92492467    ; 02c50: v_mov_b32_dpp v103, v103 dpp8:[4,4,4,4,4,4,4,4]
    dd 0x7ed00363    ; 02c58: v_mov_b32_e32 v104, v99
    dd 0x7ed202e9, 0xdb6db669    ; 02c5c: v_mov_b32_dpp v105, v105 dpp8:[6,6,6,6,6,6,6,6]
    dd 0x06c0cd60    ; 02c64: v_add_f32_e32 v96, v96, v102
    dd 0x7eca02e9, 0xb6db6d65    ; 02c68: v_mov_b32_dpp v101, v101 dpp8:[5,5,5,5,5,5,5,5]
    dd 0xc910cf5f, 0x5f660164    ; 02c70: v_dual_add_f32 v95, v95, v103 :: v_dual_mov_b32 v102, v100
    dd 0x7ed002e9, 0xb6db6d68    ; 02c78: v_mov_b32_dpp v104, v104 dpp8:[5,5,5,5,5,5,5,5]
    dd 0xbf870223    ; 02c80: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0xca080162, 0x6760cb60    ; 02c84: v_dual_mov_b32 v103, v98 :: v_dual_add_f32 v96, v96, v101
    dd 0x06bcd35e    ; 02c8c: v_add_f32_e32 v94, v94, v105
    dd 0x7ecc02e9, 0xb6db6d66    ; 02c90: v_mov_b32_dpp v102, v102 dpp8:[5,5,5,5,5,5,5,5]
    dd 0xbf870214    ; 02c98: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x06bed15f    ; 02c9c: v_add_f32_e32 v95, v95, v104
    dd 0x7ece02e9, 0xb6db6d67    ; 02ca0: v_mov_b32_dpp v103, v103 dpp8:[5,5,5,5,5,5,5,5]
    dd 0xca100161, 0x65680163    ; 02ca8: v_dual_mov_b32 v101, v97 :: v_dual_mov_b32 v104, v99
    dd 0x7e0202e9, 0xffffff01    ; 02cb0: v_mov_b32_dpp v1, v1 dpp8:[7,7,7,7,7,7,7,7]
    dd 0xbf870193    ; 02cb8: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xc908cd60, 0x605ecf5f    ; 02cbc: v_dual_add_f32 v96, v96, v102 :: v_dual_add_f32 v95, v95, v103
    dd 0x7eca02e9, 0xdb6db665    ; 02cc4: v_mov_b32_dpp v101, v101 dpp8:[6,6,6,6,6,6,6,6]
    dd 0xca100164, 0x66660162    ; 02ccc: v_dual_mov_b32 v102, v100 :: v_dual_mov_b32 v103, v98
    dd 0x7ed002e9, 0xdb6db668    ; 02cd4: v_mov_b32_dpp v104, v104 dpp8:[6,6,6,6,6,6,6,6]
    dd 0x0602034d    ; 02cdc: v_add_f32_e32 v1, v77, v1
    dd 0x7e9402e9, 0xffffff4a    ; 02ce0: v_mov_b32_dpp v74, v74 dpp8:[7,7,7,7,7,7,7,7]
    dd 0xbf870004    ; 02ce8: s_delay_alu instid0(VALU_DEP_4)
    dd 0x7ecc02e9, 0xdb6db666    ; 02cec: v_mov_b32_dpp v102, v102 dpp8:[6,6,6,6,6,6,6,6]
    dd 0x7ece02e9, 0xdb6db667    ; 02cf4: v_mov_b32_dpp v103, v103 dpp8:[6,6,6,6,6,6,6,6]
    dd 0xcf10415f, 0x00680160, 0x4d00655f    ; 02cfc: v_dual_add_f32 v95, v95, v104 :: v_dual_add_f32 v77, v96, v101
    dd 0x7ec202e9, 0xffffff61    ; 02d08: v_mov_b32_dpp v97, v97 dpp8:[7,7,7,7,7,7,7,7]
    dd 0x7ec602e9, 0xffffff63    ; 02d10: v_mov_b32_dpp v99, v99 dpp8:[7,7,7,7,7,7,7,7]
    dd 0x7e9602e9, 0xffffff4b    ; 02d18: v_mov_b32_dpp v75, v75 dpp8:[7,7,7,7,7,7,7,7]
    dd 0xbf870244    ; 02d20: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_3) | instid1(VALU_DEP_4)
    dd 0xcf10415f, 0x0067014d, 0x4d00665f    ; 02d24: v_dual_add_f32 v95, v95, v103 :: v_dual_add_f32 v77, v77, v102
    dd 0x0694955e    ; 02d30: v_add_f32_e32 v74, v94, v74
    dd 0x7e9802e9, 0xffffff4c    ; 02d34: v_mov_b32_dpp v76, v76 dpp8:[7,7,7,7,7,7,7,7]
    dd 0x7ec802e9, 0xffffff64    ; 02d3c: v_mov_b32_dpp v100, v100 dpp8:[7,7,7,7,7,7,7,7]
    dd 0xc908c75f, 0x5e4cc34d    ; 02d44: v_dual_add_f32 v94, v95, v99 :: v_dual_add_f32 v77, v77, v97
    dd 0x7ec402e9, 0xffffff62    ; 02d4c: v_mov_b32_dpp v98, v98 dpp8:[7,7,7,7,7,7,7,7]
    dd 0xbf870124    ; 02d54: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xc9089701, 0x014a994a    ; 02d58: v_dual_add_f32 v1, v1, v75 :: v_dual_add_f32 v74, v74, v76
    dd 0xbf03464a    ; 02d60: s_cmp_ge_i32 s74, s70
    dd 0xc908c94d, 0x4b4cc55e    ; 02d64: v_dual_add_f32 v75, v77, v100 :: v_dual_add_f32 v76, v94, v98
    dd 0xbf870001    ; 02d6c: s_delay_alu instid0(VALU_DEP_1)
    dd 0xc9089501, 0x4a00994b    ; 02d70: v_dual_add_f32 v74, v1, v74 :: v_dual_add_f32 v1, v75, v76
    dd 0xbf880f9f    ; 02d78: s_wait_alu depctr_va_vdst(0)
    dd 0xbfa2000d    ; 02d7c: s_cbranch_scc1 13
    dd 0xcc08404b, 0x1a027d3a    ; 02d80: v_pk_min_i16 v75, v58, v62
    dd 0xbf870091    ; 02d88: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcc31404b, 0x1d1a854b    ; 02d8c: v_pk_min3_i16 v75, v75, v66, v70
    dd 0x7c7496ff, 0xffff8000    ; 02d94: v_cmp_eq_u16_e32 vcc_lo, 0x8000, v75.l
    dd 0xbf870002    ; 02d9c: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd43a1002, 0x020296ff, 0xffff8000    ; 02da0: v_cmp_eq_u16_e64 s2, 0x8000, v75.h op_sel:[0,1,0]
    dd 0x8c6a026a    ; 02dac: s_or_b32 vcc_lo, vcc_lo, s2
    dd 0xbfa416b8    ; 02db0: s_cbranch_vccnz 5816
    dd 0x8b027e2b    ; 02db4: s_and_b32 s2, s43, exec_lo
    dd 0xbfa10025    ; 02db8: s_cbranch_scc0 37
    dd 0xbea400ff, 0x80008000    ; 02dbc: s_mov_b32 s36, 0x80008000
    dd 0xbf88ff83    ; 02dc4: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a972409    ; 02dc8: v_add_nc_u32_e32 v75, s9, v146
    dd 0xbea50024    ; 02dcc: s_mov_b32 s37, s36
    dd 0xbea60024    ; 02dd0: s_mov_b32 s38, s36
    dd 0xbea70024    ; 02dd4: s_mov_b32 s39, s36
    dd 0x7e983a24    ; 02dd8: v_mov_b64_e32 v[76:77], s[36:37]
    dd 0x7e9c3a26    ; 02ddc: v_mov_b64_e32 v[78:79], s[38:39]
    dd 0xbe970080    ; 02de0: s_mov_b32 s23, 0
    dd 0xbe9600ff, 0x00ffffff    ; 02de4: s_mov_b32 s22, 0xffffff
    dd 0xbe940004    ; 02dec: s_mov_b32 s20, s4
    dd 0xbe980008    ; 02df0: s_mov_b32 s24, s8
    dd 0xbe9a0016    ; 02df4: s_mov_b32 s26, s22
    dd 0xbe9b0017    ; 02df8: s_mov_b32 s27, s23
    dd 0xbe9c0006    ; 02dfc: s_mov_b32 s28, s6
    dd 0xbe9e0016    ; 02e00: s_mov_b32 s30, s22
    dd 0xbe9f0017    ; 02e04: s_mov_b32 s31, s23
    dd 0x8ca4fe0a, 0x00000000, 0xfe000000    ; 02e08: s_or_b64 s[36:37], s[10:11], 0xfe00000000000000
    dd 0xbea60016    ; 02e14: s_mov_b32 s38, s22
    dd 0xbea70017    ; 02e18: s_mov_b32 s39, s23
    dd 0xbf880f9f    ; 02e1c: s_wait_alu depctr_va_vdst(0)
    dd 0xc407407c, 0x408c284c, 0x0000004b    ; 02e20: buffer_store_b128 v[76:79], v75, s[20:23], null offen scope:SCOPE_SYS
    dd 0xc407407c, 0x408c384c, 0x0000004b    ; 02e2c: buffer_store_b128 v[76:79], v75, s[28:31], null offen scope:SCOPE_SYS
    dd 0xc407407c, 0x408c304c, 0x0000004b    ; 02e38: buffer_store_b128 v[76:79], v75, s[24:27], null offen scope:SCOPE_SYS
    dd 0xc407407c, 0x408c484c, 0x0000004b    ; 02e44: buffer_store_b128 v[76:79], v75, s[36:39], null offen scope:SCOPE_SYS
    dd 0xbfc50000    ; 02e50: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 02e54: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcc3d104c, 0x1a01e53a    ; 02e58: v_fma_mix_f32_bf16 v76, v58, 1.0, 0 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d183a, 0x1a01e53a    ; 02e60: v_fma_mix_f32_bf16 v58, v58, 1.0, 0 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcf211080, 0x00000090, 0x5d00324b    ; 02e68: v_dual_mov_b32 v75, 0 :: v_dual_lshlrev_b32 v93, 16, v50
    dd 0xaa96ff28, 0x00000060    ; 02e74: s_mul_u64 s[22:23], s[40:41], 0x60
    dd 0xbf870193    ; 02e7c: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcc3d104c, 0x1d31e53e    ; 02e80: v_fma_mix_f32_bf16 v76, v62, 1.0, v76 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d183a, 0x1ce9e53e    ; 02e88: v_fma_mix_f32_bf16 v58, v62, 1.0, v58 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xa9961612    ; 02e90: s_add_nc_u64 s[22:23], s[18:19], s[22:23]
    dd 0x8b6a7e2b    ; 02e94: s_and_b32 vcc_lo, s43, exec_lo
    dd 0xaabcff28, 0x00002800    ; 02e98: s_mul_u64 s[60:61], s[40:41], 0x2800
    dd 0xcc3d104c, 0x1d31e542    ; 02ea0: v_fma_mix_f32_bf16 v76, v66, 1.0, v76 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d183a, 0x1ce9e542    ; 02ea8: v_fma_mix_f32_bf16 v58, v66, 1.0, v58 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xbf870112    ; 02eb0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc3d104c, 0x1d31e546    ; 02eb4: v_fma_mix_f32_bf16 v76, v70, 1.0, v76 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d183a, 0x1ce9e546    ; 02ebc: v_fma_mix_f32_bf16 v58, v70, 1.0, v58 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xbf870001    ; 02ec4: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd76d003e, 0x0202754c    ; 02ec8: v_cvt_pk_bf16_f32 v62, v76, v58
    dd 0xbf880f9f    ; 02ed0: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850005    ; 02ed4: s_clause 0x5
    dd 0xee05c016, 0x0000004c, 0x0000004b    ; 02ed8: global_load_b128 v[76:79], v75, s[22:23]
    dd 0xee05c016, 0x00000050, 0x0000104b    ; 02ee4: global_load_b128 v[80:83], v75, s[22:23] offset:16
    dd 0xee05c016, 0x00000054, 0x0000304b    ; 02ef0: global_load_b128 v[84:87], v75, s[22:23] offset:48
    dd 0xee05c016, 0x00000062, 0x0000204b    ; 02efc: global_load_b128 v[98:101], v75, s[22:23] offset:32
    dd 0xee05c016, 0x00000058, 0x0000504b    ; 02f08: global_load_b128 v[88:91], v75, s[22:23] offset:80
    dd 0xee05c016, 0x00000068, 0x0000404b    ; 02f14: global_load_b128 v[104:107], v75, s[22:23] offset:64
    dd 0x30b85490    ; 02f20: v_lshlrev_b32_e32 v92, 16, v42
    dd 0x30d85c90    ; 02f24: v_lshlrev_b32_e32 v108, 16, v46
    dd 0x30da6c90    ; 02f28: v_lshlrev_b32_e32 v109, 16, v54
    dd 0xbfc00004    ; 02f2c: s_wait_loadcnt 0x4
    dd 0xcc3d003a, 0x8a02a13e    ; 02f30: v_fma_mix_f32_bf16 v58, v62, v80, neg(0) op_sel_hi:[1,0,0]
    dd 0xbfc00002    ; 02f38: s_wait_loadcnt 0x2
    dd 0xca100154, 0x61600162    ; 02f3c: v_dual_mov_b32 v97, v84 :: v_dual_mov_b32 v96, v98
    dd 0xbfc00000    ; 02f44: s_wait_loadcnt 0x0
    dd 0xca100158, 0x5f5e0168    ; 02f48: v_dual_mov_b32 v95, v88 :: v_dual_mov_b32 v94, v104
    dd 0xcc3d0046, 0x8a02a33e    ; 02f50: v_fma_mix_f32_bf16 v70, v62, v81, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d0071, 0x8a02a53e    ; 02f58: v_fma_mix_f32_bf16 v113, v62, v82, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc28406e, 0x1a02b960    ; 02f60: v_pk_mul_f32 v[110:111], v[96:97], v[92:93]
    dd 0xcc3d0842, 0x8a02a13e    ; 02f68: v_fma_mix_f32_bf16 v66, v62, v80, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc284066, 0x1a02d95e    ; 02f70: v_pk_mul_f32 v[102:103], v[94:95], v[108:109]
    dd 0xcc3d0870, 0x8a02a33e    ; 02f78: v_fma_mix_f32_bf16 v112, v62, v81, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d0872, 0x8a02a53e    ; 02f80: v_fma_mix_f32_bf16 v114, v62, v82, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcf10816e, 0x006f0169, 0x58000054    ; 02f88: v_dual_add_f32 v84, v110, v111 :: v_dual_mov_b32 v88, v105
    dd 0x7ed00364    ; 02f94: v_mov_b32_e32 v104, v100
    dd 0xbf870092    ; 02f98: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06a8cd54    ; 02f9c: v_add_f32_e32 v84, v84, v102
    dd 0x06a8cf54    ; 02fa0: v_add_f32_e32 v84, v84, v103
    dd 0xbf870114    ; 02fa4: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc284066, 0x1a02d958    ; 02fa8: v_pk_mul_f32 v[102:103], v[88:89], v[108:109]
    dd 0xcf108154, 0x003a0163, 0x5400003a    ; 02fb0: v_dual_add_f32 v58, v84, v58 :: v_dual_mov_b32 v84, v99
    dd 0xbf870091    ; 02fbc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcc284062, 0x1a02b954    ; 02fc0: v_pk_mul_f32 v[98:99], v[84:85], v[92:93]
    dd 0x06c4c762    ; 02fc8: v_add_f32_e32 v98, v98, v99
    dd 0xbf870121    ; 02fcc: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x06c4cd62    ; 02fd0: v_add_f32_e32 v98, v98, v102
    dd 0x7ecc036a    ; 02fd4: v_mov_b32_e32 v102, v106
    dd 0x06c4cf62    ; 02fd8: v_add_f32_e32 v98, v98, v103
    dd 0xca10015a, 0x675a016b    ; 02fdc: v_dual_mov_b32 v103, v90 :: v_dual_mov_b32 v90, v107
    dd 0xbf870112    ; 02fe4: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x068c8d62    ; 02fe8: v_add_f32_e32 v70, v98, v70
    dd 0xcc284062, 0x1a02d966    ; 02fec: v_pk_mul_f32 v[98:99], v[102:103], v[108:109]
    dd 0x7ed20356    ; 02ff4: v_mov_b32_e32 v105, v86
    dd 0xbf870091    ; 02ff8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcc28406e, 0x1a02b968    ; 02ffc: v_pk_mul_f32 v[110:111], v[104:105], v[92:93]
    dd 0x06acdf6e    ; 03004: v_add_f32_e32 v86, v110, v111
    dd 0xbf870091    ; 03008: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06acc556    ; 0300c: v_add_f32_e32 v86, v86, v98
    dd 0x06acc756    ; 03010: v_add_f32_e32 v86, v86, v99
    dd 0xcc284062, 0x1a02d95a    ; 03014: v_pk_mul_f32 v[98:99], v[90:91], v[108:109]
    dd 0xbf870092    ; 0301c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf108156, 0x00710165, 0x5600006e    ; 03020: v_dual_add_f32 v110, v86, v113 :: v_dual_mov_b32 v86, v101
    dd 0xcc28405c, 0x1a02b956    ; 0302c: v_pk_mul_f32 v[92:93], v[86:87], v[92:93]
    dd 0xbe8200ff, 0xffff0000    ; 03034: s_mov_b32 s2, 0xffff0000
    dd 0xbf870481    ; 0303c: s_delay_alu instid0(VALU_DEP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf11215c, 0x005d0002, 0x5d40325c    ; 03040: v_dual_add_f32 v92, v92, v93 :: v_dual_bitop2_b32 v93, s2, v50 bitop3:0x40
    dd 0xbf8704d1    ; 0304c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_4) | instid1(SALU_CYCLE_1)
    dd 0x06b8c55c    ; 03050: v_add_f32_e32 v92, v92, v98
    dd 0x36c45cff, 0xffff0000    ; 03054: v_and_b32_e32 v98, 0xffff0000, v46
    dd 0xcc3d002e, 0x8a02a73e    ; 0305c: v_fma_mix_f32_bf16 v46, v62, v83, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d083e, 0x8a02a73e    ; 03064: v_fma_mix_f32_bf16 v62, v62, v83, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xbe8200ff, 0xffff0000    ; 0306c: s_mov_b32 s2, 0xffff0000
    dd 0xcf11215c, 0x00630002, 0x6340366c    ; 03074: v_dual_add_f32 v108, v92, v99 :: v_dual_bitop2_b32 v99, s2, v54 bitop3:0x40
    dd 0xbf870111    ; 03080: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x065c5d6c    ; 03084: v_add_f32_e32 v46, v108, v46
    dd 0xcc284064, 0x1a02c55e    ; 03088: v_pk_mul_f32 v[100:101], v[94:95], v[98:99]
    dd 0x36b854ff, 0xffff0000    ; 03090: v_and_b32_e32 v92, 0xffff0000, v42
    dd 0xbf870091    ; 03098: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcc28406a, 0x1a02b960    ; 0309c: v_pk_mul_f32 v[106:107], v[96:97], v[92:93]
    dd 0x0654d76a    ; 030a4: v_add_f32_e32 v42, v106, v107
    dd 0xbf870121    ; 030a8: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x0654c92a    ; 030ac: v_add_f32_e32 v42, v42, v100
    dd 0xcc28406a, 0x1a02b954    ; 030b0: v_pk_mul_f32 v[106:107], v[84:85], v[92:93]
    dd 0x0654cb2a    ; 030b8: v_add_f32_e32 v42, v42, v101
    dd 0xbf870091    ; 030bc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf11112a, 0x00420090, 0x42002b2a    ; 030c0: v_dual_add_f32 v42, v42, v66 :: v_dual_lshlrev_b32 v66, 16, v43
    dd 0xd76d0032, 0x0202553a    ; 030cc: v_cvt_pk_bf16_f32 v50, v58, v42
    dd 0xbf8701c4    ; 030d4: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_3) | instid1(VALU_DEP_3)
    dd 0x0654d76a    ; 030d8: v_add_f32_e32 v42, v106, v107
    dd 0xcc284064, 0x1a02c558    ; 030dc: v_pk_mul_f32 v[100:101], v[88:89], v[98:99]
    dd 0xcc28406a, 0x1a02b968    ; 030e4: v_pk_mul_f32 v[106:107], v[104:105], v[92:93]
    dd 0xcc28405c, 0x1a02b956    ; 030ec: v_pk_mul_f32 v[92:93], v[86:87], v[92:93]
    dd 0x0654c92a    ; 030f4: v_add_f32_e32 v42, v42, v100
    dd 0xbf8701b1    ; 030f8: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_3)
    dd 0x0654cb2a    ; 030fc: v_add_f32_e32 v42, v42, v101
    dd 0xcc284064, 0x1a02c566    ; 03100: v_pk_mul_f32 v[100:101], v[102:103], v[98:99]
    dd 0xcc284062, 0x1a02c55a    ; 03108: v_pk_mul_f32 v[98:99], v[90:91], v[98:99]
    dd 0x0654e12a    ; 03110: v_add_f32_e32 v42, v42, v112
    dd 0xbf8700a1    ; 03114: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd76d0036, 0x02025546    ; 03118: v_cvt_pk_bf16_f32 v54, v70, v42
    dd 0x0654d76a    ; 03120: v_add_f32_e32 v42, v106, v107
    dd 0xcf444090, 0x002f012a, 0x2a006446    ; 03124: v_dual_lshlrev_b32 v70, 16, v47 :: v_dual_add_f32 v42, v42, v100
    dd 0xbf870091    ; 03130: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x0654cb2a    ; 03134: v_add_f32_e32 v42, v42, v101
    dd 0x0654e52a    ; 03138: v_add_f32_e32 v42, v42, v114
    dd 0xbf870001    ; 0313c: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd76d003a, 0x0202556e    ; 03140: v_cvt_pk_bf16_f32 v58, v110, v42
    dd 0xbe8200ff, 0xffff0000    ; 03148: s_mov_b32 s2, 0xffff0000
    dd 0xbf870481    ; 03150: s_delay_alu instid0(VALU_DEP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf11215c, 0x005d0002, 0x5c403a2a    ; 03154: v_dual_add_f32 v42, v92, v93 :: v_dual_bitop2_b32 v92, s2, v58 bitop3:0x40
    dd 0xbf870001    ; 03160: s_delay_alu instid0(VALU_DEP_1)
    dd 0x0654c52a    ; 03164: v_add_f32_e32 v42, v42, v98
    dd 0xbe8200ff, 0xffff0000    ; 03168: s_mov_b32 s2, 0xffff0000
    dd 0xbf870481    ; 03170: s_delay_alu instid0(VALU_DEP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf11212a, 0x00630002, 0x6240322a    ; 03174: v_dual_add_f32 v42, v42, v99 :: v_dual_bitop2_b32 v98, s2, v50 bitop3:0x40
    dd 0x36c66cff, 0xffff0000    ; 03180: v_and_b32_e32 v99, 0xffff0000, v54
    dd 0xbf870112    ; 03188: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x06547d2a    ; 0318c: v_add_f32_e32 v42, v42, v62
    dd 0xcc28406a, 0x1a02c54c    ; 03190: v_pk_mul_f32 v[106:107], v[76:77], v[98:99]
    dd 0xbf870112    ; 03198: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd76d003e, 0x0202552e    ; 0319c: v_cvt_pk_bf16_f32 v62, v46, v42
    dd 0xcf11116a, 0x006b0090, 0x6a00322a    ; 031a4: v_dual_add_f32 v42, v106, v107 :: v_dual_lshlrev_b32 v106, 16, v50
    dd 0x30d66c90    ; 031b0: v_lshlrev_b32_e32 v107, 16, v54
    dd 0xbf870113    ; 031b4: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x36ba7cff, 0xffff0000    ; 031b8: v_and_b32_e32 v93, 0xffff0000, v62
    dd 0xcc28406e, 0x1a02d54c    ; 031c0: v_pk_mul_f32 v[110:111], v[76:77], v[106:107]
    dd 0xbf870112    ; 031c8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc284064, 0x1a02b94e    ; 031cc: v_pk_mul_f32 v[100:101], v[78:79], v[92:93]
    dd 0x065cdf6e    ; 031d4: v_add_f32_e32 v46, v110, v111
    dd 0xbf870092    ; 031d8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf11112a, 0x00640090, 0x64003a2a    ; 031dc: v_dual_add_f32 v42, v42, v100 :: v_dual_lshlrev_b32 v100, 16, v58
    dd 0xc922cb2a, 0x2a647c90    ; 031e8: v_dual_add_f32 v42, v42, v101 :: v_dual_lshlrev_b32 v101, 16, v62
    dd 0xbf870091    ; 031f0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcc28406c, 0x1a02c94e    ; 031f4: v_pk_mul_f32 v[108:109], v[78:79], v[100:101]
    dd 0x065cd92e    ; 031fc: v_add_f32_e32 v46, v46, v108
    dd 0xbf870091    ; 03200: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x065cdb2e    ; 03204: v_add_f32_e32 v46, v46, v109
    dd 0xd76d002a, 0x0202552e    ; 03208: v_cvt_pk_bf16_f32 v42, v46, v42
    dd 0xcc3d102e, 0x1a01e53b    ; 03210: v_fma_mix_f32_bf16 v46, v59, 1.0, 0 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d183b, 0x1a01e53b    ; 03218: v_fma_mix_f32_bf16 v59, v59, 1.0, 0 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xbf870112    ; 03220: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc3d102e, 0x1cb9e53f    ; 03224: v_fma_mix_f32_bf16 v46, v63, 1.0, v46 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d183b, 0x1cede53f    ; 0322c: v_fma_mix_f32_bf16 v59, v63, 1.0, v59 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xbf870112    ; 03234: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc3d102e, 0x1cb9e543    ; 03238: v_fma_mix_f32_bf16 v46, v67, 1.0, v46 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d183b, 0x1cede543    ; 03240: v_fma_mix_f32_bf16 v59, v67, 1.0, v59 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0x30866690    ; 03248: v_lshlrev_b32_e32 v67, 16, v51
    dd 0xbf870193    ; 0324c: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcc3d102e, 0x1cb9e547    ; 03250: v_fma_mix_f32_bf16 v46, v71, 1.0, v46 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d183b, 0x1cede547    ; 03258: v_fma_mix_f32_bf16 v59, v71, 1.0, v59 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0x308e6e90    ; 03260: v_lshlrev_b32_e32 v71, 16, v55
    dd 0xbf870194    ; 03264: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcc28406e, 0x1a028560    ; 03268: v_pk_mul_f32 v[110:111], v[96:97], v[66:67]
    dd 0xd76d003f, 0x0202772e    ; 03270: v_cvt_pk_bf16_f32 v63, v46, v59
    dd 0xbf870193    ; 03278: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcc28406c, 0x1a028d5e    ; 0327c: v_pk_mul_f32 v[108:109], v[94:95], v[70:71]
    dd 0x06dcdf6e    ; 03284: v_add_f32_e32 v110, v110, v111
    dd 0xbf8701a3    ; 03288: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xcc3d002e, 0x8a02a13f    ; 0328c: v_fma_mix_f32_bf16 v46, v63, v80, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d0070, 0x8a02a33f    ; 03294: v_fma_mix_f32_bf16 v112, v63, v81, neg(0) op_sel_hi:[1,0,0]
    dd 0x06d8d96e    ; 0329c: v_add_f32_e32 v108, v110, v108
    dd 0xcc28406e, 0x1a028554    ; 032a0: v_pk_mul_f32 v[110:111], v[84:85], v[66:67]
    dd 0xcc3d0072, 0x8a02a53f    ; 032a8: v_fma_mix_f32_bf16 v114, v63, v82, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d083b, 0x8a02a13f    ; 032b0: v_fma_mix_f32_bf16 v59, v63, v80, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d0871, 0x8a02a33f    ; 032b8: v_fma_mix_f32_bf16 v113, v63, v81, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0x06d8db6c    ; 032c0: v_add_f32_e32 v108, v108, v109
    dd 0xcc3d0873, 0x8a02a53f    ; 032c4: v_fma_mix_f32_bf16 v115, v63, v82, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xbf8701d2    ; 032cc: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_4) | instid1(VALU_DEP_3)
    dd 0x06e85d6c    ; 032d0: v_add_f32_e32 v116, v108, v46
    dd 0xcc28406c, 0x1a028d58    ; 032d4: v_pk_mul_f32 v[108:109], v[88:89], v[70:71]
    dd 0x065cdf6e    ; 032dc: v_add_f32_e32 v46, v110, v111
    dd 0xcc28406e, 0x1a028568    ; 032e0: v_pk_mul_f32 v[110:111], v[104:105], v[66:67]
    dd 0xcc284042, 0x1a028556    ; 032e8: v_pk_mul_f32 v[66:67], v[86:87], v[66:67]
    dd 0x065cd92e    ; 032f0: v_add_f32_e32 v46, v46, v108
    dd 0xbf8701b1    ; 032f4: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_3)
    dd 0x065cdb2e    ; 032f8: v_add_f32_e32 v46, v46, v109
    dd 0xcc28406c, 0x1a028d66    ; 032fc: v_pk_mul_f32 v[108:109], v[102:103], v[70:71]
    dd 0xcc284046, 0x1a028d5a    ; 03304: v_pk_mul_f32 v[70:71], v[90:91], v[70:71]
    dd 0x06e0e12e    ; 0330c: v_add_f32_e32 v112, v46, v112
    dd 0x065cdf6e    ; 03310: v_add_f32_e32 v46, v110, v111
    dd 0xbf870091    ; 03314: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x065cd92e    ; 03318: v_add_f32_e32 v46, v46, v108
    dd 0x065cdb2e    ; 0331c: v_add_f32_e32 v46, v46, v109
    dd 0xbf870001    ; 03320: s_delay_alu instid0(VALU_DEP_1)
    dd 0x06dce52e    ; 03324: v_add_f32_e32 v110, v46, v114
    dd 0x065c8742    ; 03328: v_add_f32_e32 v46, v66, v67
    dd 0x368666ff, 0xffff0000    ; 0332c: v_and_b32_e32 v67, 0xffff0000, v51
    dd 0xbe8200ff, 0xffff0000    ; 03334: s_mov_b32 s2, 0xffff0000
    dd 0xbf870482    ; 0333c: s_delay_alu instid0(VALU_DEP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf11212e, 0x00460002, 0x42402b2e    ; 03340: v_dual_add_f32 v46, v46, v70 :: v_dual_bitop2_b32 v66, s2, v43 bitop3:0x40
    dd 0x368c5eff, 0xffff0000    ; 0334c: v_and_b32_e32 v70, 0xffff0000, v47
    dd 0xbf870192    ; 03354: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcc28406c, 0x1a028560    ; 03358: v_pk_mul_f32 v[108:109], v[96:97], v[66:67]
    dd 0x06de8f2e    ; 03360: v_add_f32_e32 v111, v46, v71
    dd 0xbe8200ff, 0xffff0000    ; 03364: s_mov_b32 s2, 0xffff0000
    dd 0xbf870482    ; 0336c: s_delay_alu instid0(VALU_DEP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf11216c, 0x006d0002, 0x4740372b    ; 03370: v_dual_add_f32 v43, v108, v109 :: v_dual_bitop2_b32 v71, s2, v55 bitop3:0x40
    dd 0xcc28406c, 0x1a028554    ; 0337c: v_pk_mul_f32 v[108:109], v[84:85], v[66:67]
    dd 0xbf870092    ; 03384: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcc28402e, 0x1a028d5e    ; 03388: v_pk_mul_f32 v[46:47], v[94:95], v[70:71]
    dd 0x06565d2b    ; 03390: v_add_f32_e32 v43, v43, v46
    dd 0xbf870121    ; 03394: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x06565f2b    ; 03398: v_add_f32_e32 v43, v43, v47
    dd 0xcc28402e, 0x1a028d58    ; 0339c: v_pk_mul_f32 v[46:47], v[88:89], v[70:71]
    dd 0x0656772b    ; 033a4: v_add_f32_e32 v43, v43, v59
    dd 0xbf8701c1    ; 033a8: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_3)
    dd 0xd76d0033, 0x02025774    ; 033ac: v_cvt_pk_bf16_f32 v51, v116, v43
    dd 0x0656db6c    ; 033b4: v_add_f32_e32 v43, v108, v109
    dd 0xcc28406c, 0x1a028568    ; 033b8: v_pk_mul_f32 v[108:109], v[104:105], v[66:67]
    dd 0xcc284042, 0x1a028556    ; 033c0: v_pk_mul_f32 v[66:67], v[86:87], v[66:67]
    dd 0x06565d2b    ; 033c8: v_add_f32_e32 v43, v43, v46
    dd 0xbf870121    ; 033cc: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x06565f2b    ; 033d0: v_add_f32_e32 v43, v43, v47
    dd 0xcc28402e, 0x1a028d66    ; 033d4: v_pk_mul_f32 v[46:47], v[102:103], v[70:71]
    dd 0x0656e32b    ; 033dc: v_add_f32_e32 v43, v43, v113
    dd 0xbf8700a1    ; 033e0: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd76d0037, 0x02025770    ; 033e4: v_cvt_pk_bf16_f32 v55, v112, v43
    dd 0x0656db6c    ; 033ec: v_add_f32_e32 v43, v108, v109
    dd 0x06565d2b    ; 033f0: v_add_f32_e32 v43, v43, v46
    dd 0xbf870121    ; 033f4: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x06565f2b    ; 033f8: v_add_f32_e32 v43, v43, v47
    dd 0xcc28402e, 0x1a028d5a    ; 033fc: v_pk_mul_f32 v[46:47], v[90:91], v[70:71]
    dd 0x0656e72b    ; 03404: v_add_f32_e32 v43, v43, v115
    dd 0xbf870001    ; 03408: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd76d003b, 0x0202576e    ; 0340c: v_cvt_pk_bf16_f32 v59, v110, v43
    dd 0x06568742    ; 03414: v_add_f32_e32 v43, v66, v67
    dd 0x36866eff, 0xffff0000    ; 03418: v_and_b32_e32 v67, 0xffff0000, v55
    dd 0xbe8200ff, 0xffff0000    ; 03420: s_mov_b32 s2, 0xffff0000
    dd 0xbf870482    ; 03428: s_delay_alu instid0(VALU_DEP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf11212b, 0x002e0002, 0x4240332b    ; 0342c: v_dual_add_f32 v43, v43, v46 :: v_dual_bitop2_b32 v66, s2, v51 bitop3:0x40
    dd 0xcc3d002e, 0x8a02a73f    ; 03438: v_fma_mix_f32_bf16 v46, v63, v83, neg(0) op_sel_hi:[1,0,0]
    dd 0xbf870192    ; 03440: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcc28406c, 0x1a02854c    ; 03444: v_pk_mul_f32 v[108:109], v[76:77], v[66:67]
    dd 0x06565f2b    ; 0344c: v_add_f32_e32 v43, v43, v47
    dd 0xcc3d082f, 0x8a02a73f    ; 03450: v_fma_mix_f32_bf16 v47, v63, v83, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xbf870114    ; 03458: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x065c5d6f    ; 0345c: v_add_f32_e32 v46, v111, v46
    dd 0x06565f2b    ; 03460: v_add_f32_e32 v43, v43, v47
    dd 0xbf870241    ; 03464: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_4)
    dd 0xd76d003f, 0x0202572e    ; 03468: v_cvt_pk_bf16_f32 v63, v46, v43
    dd 0x365c76ff, 0xffff0000    ; 03470: v_and_b32_e32 v46, 0xffff0000, v59
    dd 0xcf11116c, 0x006d0090, 0x6d00372b    ; 03478: v_dual_add_f32 v43, v108, v109 :: v_dual_lshlrev_b32 v109, 16, v55
    dd 0x30d86690    ; 03484: v_lshlrev_b32_e32 v108, 16, v51
    dd 0x365e7eff, 0xffff0000    ; 03488: v_and_b32_e32 v47, 0xffff0000, v63
    dd 0xbf870112    ; 03490: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc284070, 0x1a02d94c    ; 03494: v_pk_mul_f32 v[112:113], v[76:77], v[108:109]
    dd 0xcc284046, 0x1a025d4e    ; 0349c: v_pk_mul_f32 v[70:71], v[78:79], v[46:47]
    dd 0xbf870121    ; 034a4: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xc908e370, 0x702a8d2b    ; 034a8: v_dual_add_f32 v112, v112, v113 :: v_dual_add_f32 v43, v43, v70
    dd 0xcf451090, 0x003b0090, 0x71003846    ; 034b0: v_dual_lshlrev_b32 v70, 16, v59 :: v_dual_lshlrev_b32 v113, 16, v56
    dd 0x06568f2b    ; 034bc: v_add_f32_e32 v43, v43, v71
    dd 0x308e7e90    ; 034c0: v_lshlrev_b32_e32 v71, 16, v63
    dd 0xbf870091    ; 034c4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcc28406e, 0x1a028d4e    ; 034c8: v_pk_mul_f32 v[110:111], v[78:79], v[70:71]
    dd 0xcf111170, 0x006e0090, 0x7000306e    ; 034d0: v_dual_add_f32 v110, v112, v110 :: v_dual_lshlrev_b32 v112, 16, v48
    dd 0xbf870111    ; 034dc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xc922df6e, 0x6e6e6890    ; 034e0: v_dual_add_f32 v110, v110, v111 :: v_dual_lshlrev_b32 v111, 16, v52
    dd 0xcc284072, 0x1a02e15e    ; 034e8: v_pk_mul_f32 v[114:115], v[94:95], v[112:113]
    dd 0xbf870132    ; 034f0: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0xd76d002b, 0x0202576e    ; 034f4: v_cvt_pk_bf16_f32 v43, v110, v43
    dd 0xcc3d106e, 0x1a01e53c    ; 034fc: v_fma_mix_f32_bf16 v110, v60, 1.0, 0 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d183c, 0x1a01e53c    ; 03504: v_fma_mix_f32_bf16 v60, v60, 1.0, 0 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d106e, 0x1db9e540    ; 0350c: v_fma_mix_f32_bf16 v110, v64, 1.0, v110 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xbf870112    ; 03514: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc3d183c, 0x1cf1e540    ; 03518: v_fma_mix_f32_bf16 v60, v64, 1.0, v60 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d106e, 0x1db9e544    ; 03520: v_fma_mix_f32_bf16 v110, v68, 1.0, v110 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xbf870112    ; 03528: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc3d183c, 0x1cf1e544    ; 0352c: v_fma_mix_f32_bf16 v60, v68, 1.0, v60 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d106e, 0x1db9e548    ; 03534: v_fma_mix_f32_bf16 v110, v72, 1.0, v110 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xbf870092    ; 0353c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcc3d183c, 0x1cf1e548    ; 03540: v_fma_mix_f32_bf16 v60, v72, 1.0, v60 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xd76d0040, 0x0202796e    ; 03548: v_cvt_pk_bf16_f32 v64, v110, v60
    dd 0x30dc5890    ; 03550: v_lshlrev_b32_e32 v110, 16, v44
    dd 0xbf870112    ; 03554: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc3d003c, 0x8a02a140    ; 03558: v_fma_mix_f32_bf16 v60, v64, v80, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc284074, 0x1a02dd60    ; 03560: v_pk_mul_f32 v[116:117], v[96:97], v[110:111]
    dd 0xcc3d0048, 0x8a02a340    ; 03568: v_fma_mix_f32_bf16 v72, v64, v81, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d0079, 0x8a02a540    ; 03570: v_fma_mix_f32_bf16 v121, v64, v82, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d0844, 0x8a02a140    ; 03578: v_fma_mix_f32_bf16 v68, v64, v80, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d0878, 0x8a02a340    ; 03580: v_fma_mix_f32_bf16 v120, v64, v81, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0x06e8eb74    ; 03588: v_add_f32_e32 v116, v116, v117
    dd 0xcc3d087a, 0x8a02a540    ; 0358c: v_fma_mix_f32_bf16 v122, v64, v82, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xbf8700a2    ; 03594: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x06e4e574    ; 03598: v_add_f32_e32 v114, v116, v114
    dd 0xcc284074, 0x1a02dd54    ; 0359c: v_pk_mul_f32 v[116:117], v[84:85], v[110:111]
    dd 0xcf104172, 0x00730174, 0x74007572    ; 035a4: v_dual_add_f32 v114, v114, v115 :: v_dual_add_f32 v116, v116, v117
    dd 0xbf8700a1    ; 035b0: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x06787972    ; 035b4: v_add_f32_e32 v60, v114, v60
    dd 0xcc284072, 0x1a02e158    ; 035b8: v_pk_mul_f32 v[114:115], v[88:89], v[112:113]
    dd 0x06e4e574    ; 035c0: v_add_f32_e32 v114, v116, v114
    dd 0xcc284074, 0x1a02dd68    ; 035c4: v_pk_mul_f32 v[116:117], v[104:105], v[110:111]
    dd 0xcc28406e, 0x1a02dd56    ; 035cc: v_pk_mul_f32 v[110:111], v[86:87], v[110:111]
    dd 0xbf870002    ; 035d4: s_delay_alu instid0(VALU_DEP_2)
    dd 0xcf104172, 0x00730174, 0x74007572    ; 035d8: v_dual_add_f32 v114, v114, v115 :: v_dual_add_f32 v116, v116, v117
    dd 0xbe8200ff, 0xffff0000    ; 035e4: s_mov_b32 s2, 0xffff0000
    dd 0xbf870482    ; 035ec: s_delay_alu instid0(VALU_DEP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf11216e, 0x006f0002, 0x6f40346e    ; 035f0: v_dual_add_f32 v110, v110, v111 :: v_dual_bitop2_b32 v111, s2, v52 bitop3:0x40
    dd 0xbf8700b2    ; 035fc: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(VALU_DEP_1)
    dd 0x06909172    ; 03600: v_add_f32_e32 v72, v114, v72
    dd 0xcc284072, 0x1a02e166    ; 03604: v_pk_mul_f32 v[114:115], v[102:103], v[112:113]
    dd 0xcc284070, 0x1a02e15a    ; 0360c: v_pk_mul_f32 v[112:113], v[90:91], v[112:113]
    dd 0xcf104174, 0x0072016e, 0x6e007072    ; 03614: v_dual_add_f32 v114, v116, v114 :: v_dual_add_f32 v110, v110, v112
    dd 0x36e060ff, 0xffff0000    ; 03620: v_and_b32_e32 v112, 0xffff0000, v48
    dd 0xcc3d0030, 0x8a02a740    ; 03628: v_fma_mix_f32_bf16 v48, v64, v83, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d0840, 0x8a02a740    ; 03630: v_fma_mix_f32_bf16 v64, v64, v83, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xbf8704a4    ; 03638: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x06e4e772    ; 0363c: v_add_f32_e32 v114, v114, v115
    dd 0xbe8200ff, 0xffff0000    ; 03640: s_mov_b32 s2, 0xffff0000
    dd 0xcf11216e, 0x00710002, 0x6e402c7b    ; 03648: v_dual_add_f32 v123, v110, v113 :: v_dual_bitop2_b32 v110, s2, v44 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 03654: s_mov_b32 s2, 0xffff0000
    dd 0xbf870482    ; 0365c: s_delay_alu instid0(VALU_DEP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf112172, 0x00790002, 0x71403879    ; 03660: v_dual_add_f32 v121, v114, v121 :: v_dual_bitop2_b32 v113, s2, v56 bitop3:0x40
    dd 0xbf870112    ; 0366c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc284074, 0x1a02dd60    ; 03670: v_pk_mul_f32 v[116:117], v[96:97], v[110:111]
    dd 0xcc284072, 0x1a02e15e    ; 03678: v_pk_mul_f32 v[114:115], v[94:95], v[112:113]
    dd 0xbf870122    ; 03680: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x0658eb74    ; 03684: v_add_f32_e32 v44, v116, v117
    dd 0xcc284074, 0x1a02dd54    ; 03688: v_pk_mul_f32 v[116:117], v[84:85], v[110:111]
    dd 0xcf10412c, 0x0072017b, 0x3000302c    ; 03690: v_dual_add_f32 v44, v44, v114 :: v_dual_add_f32 v48, v123, v48
    dd 0xbf870121    ; 0369c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x0658e72c    ; 036a0: v_add_f32_e32 v44, v44, v115
    dd 0xcc284072, 0x1a02e158    ; 036a4: v_pk_mul_f32 v[114:115], v[88:89], v[112:113]
    dd 0xcf11112c, 0x00440090, 0x44002d2c    ; 036ac: v_dual_add_f32 v44, v44, v68 :: v_dual_lshlrev_b32 v68, 16, v45
    dd 0xbf8701c1    ; 036b8: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_3)
    dd 0xd76d0034, 0x0202593c    ; 036bc: v_cvt_pk_bf16_f32 v52, v60, v44
    dd 0x0658eb74    ; 036c4: v_add_f32_e32 v44, v116, v117
    dd 0xcc284074, 0x1a02dd68    ; 036c8: v_pk_mul_f32 v[116:117], v[104:105], v[110:111]
    dd 0xcc28406e, 0x1a02dd56    ; 036d0: v_pk_mul_f32 v[110:111], v[86:87], v[110:111]
    dd 0x0658e52c    ; 036d8: v_add_f32_e32 v44, v44, v114
    dd 0xbf8701b1    ; 036dc: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_3)
    dd 0x0658e72c    ; 036e0: v_add_f32_e32 v44, v44, v115
    dd 0xcc284072, 0x1a02e166    ; 036e4: v_pk_mul_f32 v[114:115], v[102:103], v[112:113]
    dd 0xcc284070, 0x1a02e15a    ; 036ec: v_pk_mul_f32 v[112:113], v[90:91], v[112:113]
    dd 0x0658f12c    ; 036f4: v_add_f32_e32 v44, v44, v120
    dd 0xbf8700a1    ; 036f8: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd76d0038, 0x02025948    ; 036fc: v_cvt_pk_bf16_f32 v56, v72, v44
    dd 0x0658eb74    ; 03704: v_add_f32_e32 v44, v116, v117
    dd 0xcf444090, 0x0031012c, 0x2c007248    ; 03708: v_dual_lshlrev_b32 v72, 16, v49 :: v_dual_add_f32 v44, v44, v114
    dd 0xbe8200ff, 0xffff0000    ; 03714: s_mov_b32 s2, 0xffff0000
    dd 0xbf870481    ; 0371c: s_delay_alu instid0(VALU_DEP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf11212c, 0x00730002, 0x7240342c    ; 03720: v_dual_add_f32 v44, v44, v115 :: v_dual_bitop2_b32 v114, s2, v52 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 0372c: s_mov_b32 s2, 0xffff0000
    dd 0xbf870481    ; 03734: s_delay_alu instid0(VALU_DEP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf11212c, 0x007a0002, 0x7340382c    ; 03738: v_dual_add_f32 v44, v44, v122 :: v_dual_bitop2_b32 v115, s2, v56 bitop3:0x40
    dd 0xbf870111    ; 03744: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc284074, 0x1a02e54c    ; 03748: v_pk_mul_f32 v[116:117], v[76:77], v[114:115]
    dd 0xd76d003c, 0x02025979    ; 03750: v_cvt_pk_bf16_f32 v60, v121, v44
    dd 0xbe8200ff, 0xffff0000    ; 03758: s_mov_b32 s2, 0xffff0000
    dd 0xbf870481    ; 03760: s_delay_alu instid0(VALU_DEP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf11216e, 0x006f0002, 0x6e403c2c    ; 03764: v_dual_add_f32 v44, v110, v111 :: v_dual_bitop2_b32 v110, s2, v60 bitop3:0x40
    dd 0xbf870091    ; 03770: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x0658e12c    ; 03774: v_add_f32_e32 v44, v44, v112
    dd 0x0658e32c    ; 03778: v_add_f32_e32 v44, v44, v113
    dd 0xbf870091    ; 0377c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x0658812c    ; 03780: v_add_f32_e32 v44, v44, v64
    dd 0xd76d0040, 0x02025930    ; 03784: v_cvt_pk_bf16_f32 v64, v48, v44
    dd 0xc922eb74, 0x2c747090    ; 0378c: v_dual_add_f32 v44, v116, v117 :: v_dual_lshlrev_b32 v117, 16, v56
    dd 0x30e86890    ; 03794: v_lshlrev_b32_e32 v116, 16, v52
    dd 0xbf870113    ; 03798: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x36de80ff, 0xffff0000    ; 0379c: v_and_b32_e32 v111, 0xffff0000, v64
    dd 0xcc28407a, 0x1a02e94c    ; 037a4: v_pk_mul_f32 v[122:123], v[76:77], v[116:117]
    dd 0xbf870092    ; 037ac: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcc284070, 0x1a02dd4e    ; 037b0: v_pk_mul_f32 v[112:113], v[78:79], v[110:111]
    dd 0xcf10417a, 0x007b012c, 0x2c007030    ; 037b8: v_dual_add_f32 v48, v122, v123 :: v_dual_add_f32 v44, v44, v112
    dd 0xbf8700a1    ; 037c4: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xcf444090, 0x003c012c, 0x2c007170    ; 037c8: v_dual_lshlrev_b32 v112, 16, v60 :: v_dual_add_f32 v44, v44, v113
    dd 0x30e28090    ; 037d4: v_lshlrev_b32_e32 v113, 16, v64
    dd 0xcc284078, 0x1a02e14e    ; 037d8: v_pk_mul_f32 v[120:121], v[78:79], v[112:113]
    dd 0xbf870091    ; 037e0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x0660f130    ; 037e4: v_add_f32_e32 v48, v48, v120
    dd 0x0660f330    ; 037e8: v_add_f32_e32 v48, v48, v121
    dd 0xbf870131    ; 037ec: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0xd76d002c, 0x02025930    ; 037f0: v_cvt_pk_bf16_f32 v44, v48, v44
    dd 0xcc3d1030, 0x1a01e53d    ; 037f8: v_fma_mix_f32_bf16 v48, v61, 1.0, 0 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d183d, 0x1a01e53d    ; 03800: v_fma_mix_f32_bf16 v61, v61, 1.0, 0 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1030, 0x1cc1e541    ; 03808: v_fma_mix_f32_bf16 v48, v65, 1.0, v48 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xbf870112    ; 03810: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc3d183d, 0x1cf5e541    ; 03814: v_fma_mix_f32_bf16 v61, v65, 1.0, v61 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1030, 0x1cc1e545    ; 0381c: v_fma_mix_f32_bf16 v48, v69, 1.0, v48 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xbf8701a2    ; 03824: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xcc3d183d, 0x1cf5e545    ; 03828: v_fma_mix_f32_bf16 v61, v69, 1.0, v61 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0x308a6a90    ; 03830: v_lshlrev_b32_e32 v69, 16, v53
    dd 0xcc3d1030, 0x1cc1e549    ; 03834: v_fma_mix_f32_bf16 v48, v73, 1.0, v48 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xbf870223    ; 0383c: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0xcc3d183d, 0x1cf5e549    ; 03840: v_fma_mix_f32_bf16 v61, v73, 1.0, v61 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0x30927290    ; 03848: v_lshlrev_b32_e32 v73, 16, v57
    dd 0xcc284078, 0x1a028960    ; 0384c: v_pk_mul_f32 v[120:121], v[96:97], v[68:69]
    dd 0xbf870113    ; 03854: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd76d0041, 0x02027b30    ; 03858: v_cvt_pk_bf16_f32 v65, v48, v61
    dd 0x06f0f378    ; 03860: v_add_f32_e32 v120, v120, v121
    dd 0xbf870002    ; 03864: s_delay_alu instid0(VALU_DEP_2)
    dd 0xcc3d0030, 0x8a02a141    ; 03868: v_fma_mix_f32_bf16 v48, v65, v80, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d083d, 0x8a02a141    ; 03870: v_fma_mix_f32_bf16 v61, v65, v80, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d007a, 0x8a02a341    ; 03878: v_fma_mix_f32_bf16 v122, v65, v81, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d087b, 0x8a02a341    ; 03880: v_fma_mix_f32_bf16 v123, v65, v81, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc284050, 0x1a02915e    ; 03888: v_pk_mul_f32 v[80:81], v[94:95], v[72:73]
    dd 0xcc3d007c, 0x8a02a541    ; 03890: v_fma_mix_f32_bf16 v124, v65, v82, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d0852, 0x8a02a541    ; 03898: v_fma_mix_f32_bf16 v82, v65, v82, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xbf870123    ; 038a0: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x06a0a178    ; 038a4: v_add_f32_e32 v80, v120, v80
    dd 0xcc284078, 0x1a028954    ; 038a8: v_pk_mul_f32 v[120:121], v[84:85], v[68:69]
    dd 0x06a0a350    ; 038b0: v_add_f32_e32 v80, v80, v81
    dd 0xbf870221    ; 038b4: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0x06fa6150    ; 038b8: v_add_f32_e32 v125, v80, v48
    dd 0xcc284050, 0x1a029158    ; 038bc: v_pk_mul_f32 v[80:81], v[88:89], v[72:73]
    dd 0x0660f378    ; 038c4: v_add_f32_e32 v48, v120, v121
    dd 0xcc284078, 0x1a028968    ; 038c8: v_pk_mul_f32 v[120:121], v[104:105], v[68:69]
    dd 0xcc284044, 0x1a028956    ; 038d0: v_pk_mul_f32 v[68:69], v[86:87], v[68:69]
    dd 0xbf870093    ; 038d8: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x0660a130    ; 038dc: v_add_f32_e32 v48, v48, v80
    dd 0x0660a330    ; 038e0: v_add_f32_e32 v48, v48, v81
    dd 0xcc284050, 0x1a029166    ; 038e4: v_pk_mul_f32 v[80:81], v[102:103], v[72:73]
    dd 0xcc284048, 0x1a02915a    ; 038ec: v_pk_mul_f32 v[72:73], v[90:91], v[72:73]
    dd 0xbf8700a3    ; 038f4: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x06f4f530    ; 038f8: v_add_f32_e32 v122, v48, v122
    dd 0x0660f378    ; 038fc: v_add_f32_e32 v48, v120, v121
    dd 0x0660a130    ; 03900: v_add_f32_e32 v48, v48, v80
    dd 0xbf870091    ; 03904: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x0660a330    ; 03908: v_add_f32_e32 v48, v48, v81
    dd 0x06f0f930    ; 0390c: v_add_f32_e32 v120, v48, v124
    dd 0x06608b44    ; 03910: v_add_f32_e32 v48, v68, v69
    dd 0x368a6aff, 0xffff0000    ; 03914: v_and_b32_e32 v69, 0xffff0000, v53
    dd 0xbe8200ff, 0xffff0000    ; 0391c: s_mov_b32 s2, 0xffff0000
    dd 0xbf870482    ; 03924: s_delay_alu instid0(VALU_DEP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf112130, 0x00480002, 0x44402d30    ; 03928: v_dual_add_f32 v48, v48, v72 :: v_dual_bitop2_b32 v68, s2, v45 bitop3:0x40
    dd 0x369062ff, 0xffff0000    ; 03934: v_and_b32_e32 v72, 0xffff0000, v49
    dd 0xbf870192    ; 0393c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcc284050, 0x1a028960    ; 03940: v_pk_mul_f32 v[80:81], v[96:97], v[68:69]
    dd 0x06f29330    ; 03948: v_add_f32_e32 v121, v48, v73
    dd 0x369272ff, 0xffff0000    ; 0394c: v_and_b32_e32 v73, 0xffff0000, v57
    dd 0xbf8701a3    ; 03954: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0x065aa350    ; 03958: v_add_f32_e32 v45, v80, v81
    dd 0xcc284050, 0x1a028954    ; 0395c: v_pk_mul_f32 v[80:81], v[84:85], v[68:69]
    dd 0xcc284030, 0x1a02915e    ; 03964: v_pk_mul_f32 v[48:49], v[94:95], v[72:73]
    dd 0xbf870091    ; 0396c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x065a612d    ; 03970: v_add_f32_e32 v45, v45, v48
    dd 0x065a632d    ; 03974: v_add_f32_e32 v45, v45, v49
    dd 0xcc284030, 0x1a029158    ; 03978: v_pk_mul_f32 v[48:49], v[88:89], v[72:73]
    dd 0xbf870092    ; 03980: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x065a7b2d    ; 03984: v_add_f32_e32 v45, v45, v61
    dd 0xd76d0035, 0x02025b7d    ; 03988: v_cvt_pk_bf16_f32 v53, v125, v45
    dd 0x065aa350    ; 03990: v_add_f32_e32 v45, v80, v81
    dd 0xcc284050, 0x1a028968    ; 03994: v_pk_mul_f32 v[80:81], v[104:105], v[68:69]
    dd 0xcc284044, 0x1a028956    ; 0399c: v_pk_mul_f32 v[68:69], v[86:87], v[68:69]
    dd 0xbf870093    ; 039a4: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x065a612d    ; 039a8: v_add_f32_e32 v45, v45, v48
    dd 0x065a632d    ; 039ac: v_add_f32_e32 v45, v45, v49
    dd 0xcc284030, 0x1a029166    ; 039b0: v_pk_mul_f32 v[48:49], v[102:103], v[72:73]
    dd 0xbf870092    ; 039b8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x065af72d    ; 039bc: v_add_f32_e32 v45, v45, v123
    dd 0xd76d0039, 0x02025b7a    ; 039c0: v_cvt_pk_bf16_f32 v57, v122, v45
    dd 0x065aa350    ; 039c8: v_add_f32_e32 v45, v80, v81
    dd 0xbf870091    ; 039cc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x065a612d    ; 039d0: v_add_f32_e32 v45, v45, v48
    dd 0x065a632d    ; 039d4: v_add_f32_e32 v45, v45, v49
    dd 0xcc284030, 0x1a02915a    ; 039d8: v_pk_mul_f32 v[48:49], v[90:91], v[72:73]
    dd 0x369272ff, 0xffff0000    ; 039e0: v_and_b32_e32 v73, 0xffff0000, v57
    dd 0xbe8200ff, 0xffff0000    ; 039e8: s_mov_b32 s2, 0xffff0000
    dd 0xbf870483    ; 039f0: s_delay_alu instid0(VALU_DEP_3) | instid1(SALU_CYCLE_1)
    dd 0xcf11212d, 0x00520002, 0x4840352d    ; 039f4: v_dual_add_f32 v45, v45, v82 :: v_dual_bitop2_b32 v72, s2, v53 bitop3:0x40
    dd 0xbf870111    ; 03a00: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc284050, 0x1a02914c    ; 03a04: v_pk_mul_f32 v[80:81], v[76:77], v[72:73]
    dd 0xd76d003d, 0x02025b78    ; 03a0c: v_cvt_pk_bf16_f32 v61, v120, v45
    dd 0x065a8b44    ; 03a14: v_add_f32_e32 v45, v68, v69
    dd 0xbf870121    ; 03a18: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x065a612d    ; 03a1c: v_add_f32_e32 v45, v45, v48
    dd 0xcc3d0030, 0x8a02a741    ; 03a20: v_fma_mix_f32_bf16 v48, v65, v83, neg(0) op_sel_hi:[1,0,0]
    dd 0x065a632d    ; 03a28: v_add_f32_e32 v45, v45, v49
    dd 0xcc3d0831, 0x8a02a741    ; 03a2c: v_fma_mix_f32_bf16 v49, v65, v83, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xbf870113    ; 03a34: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x06606179    ; 03a38: v_add_f32_e32 v48, v121, v48
    dd 0x065a632d    ; 03a3c: v_add_f32_e32 v45, v45, v49
    dd 0xbf870001    ; 03a40: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd76d0041, 0x02025b30    ; 03a44: v_cvt_pk_bf16_f32 v65, v48, v45
    dd 0x36607aff, 0xffff0000    ; 03a4c: v_and_b32_e32 v48, 0xffff0000, v61
    dd 0x065aa350    ; 03a54: v_add_f32_e32 v45, v80, v81
    dd 0x30a27290    ; 03a58: v_lshlrev_b32_e32 v81, 16, v57
    dd 0x30a06a90    ; 03a5c: v_lshlrev_b32_e32 v80, 16, v53
    dd 0x366282ff, 0xffff0000    ; 03a60: v_and_b32_e32 v49, 0xffff0000, v65
    dd 0xbf870112    ; 03a68: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc28404c, 0x1a02a14c    ; 03a6c: v_pk_mul_f32 v[76:77], v[76:77], v[80:81]
    dd 0xcc284044, 0x1a02614e    ; 03a74: v_pk_mul_f32 v[68:69], v[78:79], v[48:49]
    dd 0xbf870121    ; 03a7c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xc9089b4c, 0x4c2c892d    ; 03a80: v_dual_add_f32 v76, v76, v77 :: v_dual_add_f32 v45, v45, v68
    dd 0x30887a90    ; 03a88: v_lshlrev_b32_e32 v68, 16, v61
    dd 0x065a8b2d    ; 03a8c: v_add_f32_e32 v45, v45, v69
    dd 0x308a8290    ; 03a90: v_lshlrev_b32_e32 v69, 16, v65
    dd 0xbf870091    ; 03a94: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcc28404e, 0x1a02894e    ; 03a98: v_pk_mul_f32 v[78:79], v[78:79], v[68:69]
    dd 0x06989d4c    ; 03aa0: v_add_f32_e32 v76, v76, v78
    dd 0xbf870091    ; 03aa4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06989f4c    ; 03aa8: v_add_f32_e32 v76, v76, v79
    dd 0xd76d002d, 0x02025b4c    ; 03aac: v_cvt_pk_bf16_f32 v45, v76, v45
    dd 0xbfa30017    ; 03ab4: s_cbranch_vccz 23
    dd 0xa9963e10    ; 03ab8: s_add_nc_u64 s[22:23], s[16:17], s[62:63]
    dd 0xbf8704a9    ; 03abc: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x50992416    ; 03ac0: v_add_nc_u64_e32 v[76:77], s[22:23], v[146:147]
    dd 0xa9963c38    ; 03ac4: s_add_nc_u64 s[22:23], s[56:57], s[60:61]
    dd 0x509d2416    ; 03ac8: v_add_nc_u64_e32 v[78:79], s[22:23], v[146:147]
    dd 0xbf881f9f    ; 03acc: s_wait_alu depctr_va_vdst(1)
    dd 0xbf850003    ; 03ad0: s_clause 0x3
    dd 0xee07407c, 0x19000000, 0x0000004c    ; 03ad4: global_store_b128 v[76:77], v[50:53], off
    dd 0xee07407c, 0x1b000000, 0x0028004c    ; 03ae0: global_store_b128 v[76:77], v[54:57], off offset:10240
    dd 0xee07407c, 0x1d000000, 0x0050004c    ; 03aec: global_store_b128 v[76:77], v[58:61], off offset:20480
    dd 0xee07407c, 0x1f000000, 0x0078004c    ; 03af8: global_store_b128 v[76:77], v[62:65], off offset:30720
    dd 0xbf880f9f    ; 03b04: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x15000000, 0x0000004e    ; 03b08: global_store_b128 v[78:79], v[42:45], off
    dd 0xbfc50001    ; 03b14: s_wait_xcnt 0x1
    dd 0xbf88ff83    ; 03b18: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf0c3162, 0x00620163, 0x4d00634b    ; 03b1c: v_dual_mul_f32 v75, v98, v98 :: v_dual_mul_f32 v77, v99, v99
    dd 0xbfc50000    ; 03b28: s_wait_xcnt 0x0
    dd 0xcf0c316a, 0x006a015c, 0x4e005c4c    ; 03b2c: v_dual_mul_f32 v76, v106, v106 :: v_dual_mul_f32 v78, v92, v92
    dd 0xcf0c316b, 0x006b0165, 0x5300654f    ; 03b38: v_dual_mul_f32 v79, v107, v107 :: v_dual_mul_f32 v83, v101, v101
    dd 0xcf0c3164, 0x00640142, 0x42004252    ; 03b44: v_dual_mul_f32 v82, v100, v100 :: v_dual_mul_f32 v66, v66, v66
    dd 0xbf8701b3    ; 03b50: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(VALU_DEP_3)
    dd 0xc906994b, 0x4b4cbb5d    ; 03b54: v_dual_add_f32 v75, v75, v76 :: v_dual_mul_f32 v76, v93, v93
    dd 0xc8c65d2e, 0x2e428743    ; 03b5c: v_dual_mul_f32 v46, v46, v46 :: v_dual_mul_f32 v67, v67, v67
    dd 0x105e5f2f    ; 03b64: v_mul_f32_e32 v47, v47, v47
    dd 0xcf10314b, 0x004f016c, 0x4f006c4b    ; 03b68: v_dual_add_f32 v75, v75, v79 :: v_dual_mul_f32 v79, v108, v108
    dd 0xc8c68d46, 0x46468f47    ; 03b74: v_dual_mul_f32 v70, v70, v70 :: v_dual_mul_f32 v71, v71, v71
    dd 0xbf870222    ; 03b7c: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0xc8c8e572, 0x544a974d    ; 03b80: v_dual_mul_f32 v84, v114, v114 :: v_dual_add_f32 v75, v77, v75
    dd 0xcf0c316d, 0x006d0174, 0x5500744d    ; 03b88: v_dual_mul_f32 v77, v109, v109 :: v_dual_mul_f32 v85, v116, v116
    dd 0xcf103142, 0x004f0148, 0x48004842    ; 03b94: v_dual_add_f32 v66, v66, v79 :: v_dual_mul_f32 v72, v72, v72
    dd 0xbf870003    ; 03ba0: s_delay_alu instid0(VALU_DEP_3)
    dd 0x0696a54b    ; 03ba4: v_add_f32_e32 v75, v75, v82
    dd 0xc8c6e773, 0x524eeb75    ; 03ba8: v_dual_mul_f32 v82, v115, v115 :: v_dual_mul_f32 v79, v117, v117
    dd 0xbf044649    ; 03bb0: s_cmp_lt_i32 s73, s70
    dd 0xbf88ef9f    ; 03bb4: s_wait_alu depctr_va_vdst(14)
    dd 0xdb7c5040, 0x00003294    ; 03bb8: ds_store_b128 v148, v[50:53] offset:20544
    dd 0xdb7c5240, 0x00003694    ; 03bc0: ds_store_b128 v148, v[54:57] offset:21056
    dd 0xdb7c5440, 0x00003a94    ; 03bc8: ds_store_b128 v148, v[58:61] offset:21568
    dd 0xdb7c5040, 0x00003e95    ; 03bd0: ds_store_b128 v149, v[62:65] offset:20544
    dd 0xc906974e, 0x4b4ea150    ; 03bd8: v_dual_add_f32 v75, v78, v75 :: v_dual_mul_f32 v78, v80, v80
    dd 0x06849b42    ; 03be0: v_add_f32_e32 v66, v66, v77
    dd 0x10a0a351    ; 03be4: v_mul_f32_e32 v80, v81, v81
    dd 0x982980c1    ; 03be8: s_cselect_b32 s41, -1, 0
    dd 0xbf870193    ; 03bec: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf10414b, 0x00530154, 0x4d00554b    ; 03bf0: v_dual_add_f32 v75, v75, v83 :: v_dual_add_f32 v77, v84, v85
    dd 0x06848543    ; 03bfc: v_add_f32_e32 v66, v67, v66
    dd 0xc9069d48, 0x48489349    ; 03c00: v_dual_add_f32 v72, v72, v78 :: v_dual_mul_f32 v73, v73, v73
    dd 0xbf870193    ; 03c08: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x0696974c    ; 03c0c: v_add_f32_e32 v75, v76, v75
    dd 0xc9089f4d, 0x43428d42    ; 03c10: v_dual_add_f32 v67, v77, v79 :: v_dual_add_f32 v66, v66, v70
    dd 0x108ce170    ; 03c18: v_mul_f32_e32 v70, v112, v112
    dd 0xbf870194    ; 03c1c: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x0690a148    ; 03c20: v_add_f32_e32 v72, v72, v80
    dd 0xc8c88944, 0x44428752    ; 03c24: v_dual_mul_f32 v68, v68, v68 :: v_dual_add_f32 v67, v82, v67
    dd 0xbf8701a4    ; 03c2c: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0x065c852e    ; 03c30: v_add_f32_e32 v46, v46, v66
    dd 0xcf0c316e, 0x006e0130, 0x30003042    ; 03c34: v_dual_mul_f32 v66, v110, v110 :: v_dual_mul_f32 v48, v48, v48
    dd 0xc9089149, 0x48428d43    ; 03c40: v_dual_add_f32 v72, v73, v72 :: v_dual_add_f32 v67, v67, v70
    dd 0xbf8701a3    ; 03c48: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xcf10312e, 0x00470171, 0x4600712e    ; 03c4c: v_dual_add_f32 v46, v46, v71 :: v_dual_mul_f32 v70, v113, v113
    dd 0xcc3d1847, 0x9a02552a    ; 03c58: v_fma_mix_f32_bf16 v71, v42, v42, neg(0) op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcf104148, 0x00440142, 0x42004344    ; 03c60: v_dual_add_f32 v68, v72, v68 :: v_dual_add_f32 v66, v66, v67
    dd 0xbf870113    ; 03c6c: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xc8c88b45, 0x432e5d2f    ; 03c70: v_dual_mul_f32 v67, v69, v69 :: v_dual_add_f32 v46, v47, v46
    dd 0xc8c8df6f, 0x2f308930    ; 03c78: v_dual_mul_f32 v47, v111, v111 :: v_dual_add_f32 v48, v48, v68
    dd 0xbf870193    ; 03c80: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xc9068d42, 0x42306331    ; 03c84: v_dual_add_f32 v66, v66, v70 :: v_dual_mul_f32 v49, v49, v49
    dd 0xcf20814b, 0x0000012e, 0x48000046    ; 03c8c: v_dual_mov_b32 v70, v75 :: v_dual_mov_b32 v72, v46
    dd 0xbf870193    ; 03c98: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xc9108730, 0x3042014b    ; 03c9c: v_dual_add_f32 v48, v48, v67 :: v_dual_mov_b32 v67, v75
    dd 0xc910852f, 0x2f42012e    ; 03ca4: v_dual_add_f32 v47, v47, v66 :: v_dual_mov_b32 v66, v46
    dd 0xcc3d0045, 0x9a02552a    ; 03cac: v_fma_mix_f32_bf16 v69, v42, v42, neg(0) op_sel_hi:[1,1,0]
    dd 0xbf870213    ; 03cb4: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x06606131    ; 03cb8: v_add_f32_e32 v48, v49, v48
    dd 0x7e8602e9, 0x00000043    ; 03cbc: v_mov_b32_dpp v67, v67 dpp8:[0,0,0,0,0,0,0,0]
    dd 0xbf870234    ; 03cc4: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_2) | instid1(VALU_DEP_4)
    dd 0x7e62032f    ; 03cc8: v_mov_b32_e32 v49, v47
    dd 0x7e8402e9, 0x00000042    ; 03ccc: v_mov_b32_dpp v66, v66 dpp8:[0,0,0,0,0,0,0,0]
    dd 0x7e8c02e9, 0x24924946    ; 03cd4: v_mov_b32_dpp v70, v70 dpp8:[1,1,1,1,1,1,1,1]
    dd 0xca080130, 0x44428680    ; 03cdc: v_dual_mov_b32 v68, v48 :: v_dual_add_f32 v67, 0, v67
    dd 0xbf870214    ; 03ce4: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x7e6202e9, 0x00000031    ; 03ce8: v_mov_b32_dpp v49, v49 dpp8:[0,0,0,0,0,0,0,0]
    dd 0x06848480    ; 03cf0: v_add_f32_e32 v66, 0, v66
    dd 0x7e9002e9, 0x24924948    ; 03cf4: v_mov_b32_dpp v72, v72 dpp8:[1,1,1,1,1,1,1,1]
    dd 0xbf870004    ; 03cfc: s_delay_alu instid0(VALU_DEP_4)
    dd 0x7e8802e9, 0x00000044    ; 03d00: v_mov_b32_dpp v68, v68 dpp8:[0,0,0,0,0,0,0,0]
    dd 0xcc3d1849, 0x9a02572b    ; 03d08: v_fma_mix_f32_bf16 v73, v43, v43, neg(0) op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0x06626343    ; 03d10: v_add_f32_e32 v49, v67, v49
    dd 0x7e86032f    ; 03d14: v_mov_b32_e32 v67, v47
    dd 0xcc3d184d, 0x9a025b2d    ; 03d18: v_fma_mix_f32_bf16 v77, v45, v45, neg(0) op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcf108142, 0x00440130, 0x44000042    ; 03d20: v_dual_add_f32 v66, v66, v68 :: v_dual_mov_b32 v68, v48
    dd 0x068a8f45    ; 03d2c: v_add_f32_e32 v69, v69, v71
    dd 0xc9108d31, 0x3146014b    ; 03d30: v_dual_add_f32 v49, v49, v70 :: v_dual_mov_b32 v70, v75
    dd 0x7e8602e9, 0x24924943    ; 03d38: v_mov_b32_dpp v67, v67 dpp8:[1,1,1,1,1,1,1,1]
    dd 0xbf870004    ; 03d40: s_delay_alu instid0(VALU_DEP_4)
    dd 0x06849142    ; 03d44: v_add_f32_e32 v66, v66, v72
    dd 0x7e8802e9, 0x24924944    ; 03d48: v_mov_b32_dpp v68, v68 dpp8:[1,1,1,1,1,1,1,1]
    dd 0x7e90032e    ; 03d50: v_mov_b32_e32 v72, v46
    dd 0xcc3d0047, 0x9a02572b    ; 03d54: v_fma_mix_f32_bf16 v71, v43, v43, neg(0) op_sel_hi:[1,1,0]
    dd 0x06628731    ; 03d5c: v_add_f32_e32 v49, v49, v67
    dd 0x7e8c02e9, 0x49249246    ; 03d60: v_mov_b32_dpp v70, v70 dpp8:[2,2,2,2,2,2,2,2]
    dd 0xc9108942, 0x4242012f    ; 03d68: v_dual_add_f32 v66, v66, v68 :: v_dual_mov_b32 v67, v47
    dd 0x7e9002e9, 0x49249248    ; 03d70: v_mov_b32_dpp v72, v72 dpp8:[2,2,2,2,2,2,2,2]
    dd 0xbf870223    ; 03d78: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0xca080130, 0x44308d31    ; 03d7c: v_dual_mov_b32 v68, v48 :: v_dual_add_f32 v49, v49, v70
    dd 0x7e8c034b    ; 03d84: v_mov_b32_e32 v70, v75
    dd 0x7e8602e9, 0x49249243    ; 03d88: v_mov_b32_dpp v67, v67 dpp8:[2,2,2,2,2,2,2,2]
    dd 0xbf870214    ; 03d90: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x06849142    ; 03d94: v_add_f32_e32 v66, v66, v72
    dd 0x7e8802e9, 0x49249244    ; 03d98: v_mov_b32_dpp v68, v68 dpp8:[2,2,2,2,2,2,2,2]
    dd 0xc9109347, 0x4748012e    ; 03da0: v_dual_add_f32 v71, v71, v73 :: v_dual_mov_b32 v72, v46
    dd 0xbf870224    ; 03da8: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0x06628731    ; 03dac: v_add_f32_e32 v49, v49, v67
    dd 0x7e8c02e9, 0x6db6db46    ; 03db0: v_mov_b32_dpp v70, v70 dpp8:[3,3,3,3,3,3,3,3]
    dd 0xc9108942, 0x4242012f    ; 03db8: v_dual_add_f32 v66, v66, v68 :: v_dual_mov_b32 v67, v47
    dd 0x7e880330    ; 03dc0: v_mov_b32_e32 v68, v48
    dd 0x7e9002e9, 0x6db6db48    ; 03dc4: v_mov_b32_dpp v72, v72 dpp8:[3,3,3,3,3,3,3,3]
    dd 0xbf870234    ; 03dcc: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_2) | instid1(VALU_DEP_4)
    dd 0xc9108d31, 0x3146014b    ; 03dd0: v_dual_add_f32 v49, v49, v70 :: v_dual_mov_b32 v70, v75
    dd 0x7e98032e    ; 03dd8: v_mov_b32_e32 v76, v46
    dd 0x7e8602e9, 0x6db6db43    ; 03ddc: v_mov_b32_dpp v67, v67 dpp8:[3,3,3,3,3,3,3,3]
    dd 0x06849142    ; 03de4: v_add_f32_e32 v66, v66, v72
    dd 0x7e8802e9, 0x6db6db44    ; 03de8: v_mov_b32_dpp v68, v68 dpp8:[3,3,3,3,3,3,3,3]
    dd 0xcc3d0049, 0x9a02592c    ; 03df0: v_fma_mix_f32_bf16 v73, v44, v44, neg(0) op_sel_hi:[1,1,0]
    dd 0xcc3d1848, 0x9a02592c    ; 03df8: v_fma_mix_f32_bf16 v72, v44, v44, neg(0) op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0x06628731    ; 03e00: v_add_f32_e32 v49, v49, v67
    dd 0x7e8c02e9, 0x92492446    ; 03e04: v_mov_b32_dpp v70, v70 dpp8:[4,4,4,4,4,4,4,4]
    dd 0xc9108942, 0x4242012f    ; 03e0c: v_dual_add_f32 v66, v66, v68 :: v_dual_mov_b32 v67, v47
    dd 0x7e880330    ; 03e14: v_mov_b32_e32 v68, v48
    dd 0x7e9802e9, 0x9249244c    ; 03e18: v_mov_b32_dpp v76, v76 dpp8:[4,4,4,4,4,4,4,4]
    dd 0x06909149    ; 03e20: v_add_f32_e32 v72, v73, v72
    dd 0x06628d31    ; 03e24: v_add_f32_e32 v49, v49, v70
    dd 0x7e8602e9, 0x92492443    ; 03e28: v_mov_b32_dpp v67, v67 dpp8:[4,4,4,4,4,4,4,4]
    dd 0x7e8802e9, 0x92492444    ; 03e30: v_mov_b32_dpp v68, v68 dpp8:[4,4,4,4,4,4,4,4]
    dd 0xcf108142, 0x004c014b, 0x46000042    ; 03e38: v_dual_add_f32 v66, v66, v76 :: v_dual_mov_b32 v70, v75
    dd 0xbf870113    ; 03e44: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xca08012e, 0x4c308731    ; 03e48: v_dual_mov_b32 v76, v46 :: v_dual_add_f32 v49, v49, v67
    dd 0xca08012f, 0x43428942    ; 03e50: v_dual_mov_b32 v67, v47 :: v_dual_add_f32 v66, v66, v68
    dd 0xbf870193    ; 03e58: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x7e8c02e9, 0xb6db6d46    ; 03e5c: v_mov_b32_dpp v70, v70 dpp8:[5,5,5,5,5,5,5,5]
    dd 0x7e9802e9, 0xb6db6d4c    ; 03e64: v_mov_b32_dpp v76, v76 dpp8:[5,5,5,5,5,5,5,5]
    dd 0x7e880330    ; 03e6c: v_mov_b32_e32 v68, v48
    dd 0xcc3d0049, 0x9a025b2d    ; 03e70: v_fma_mix_f32_bf16 v73, v45, v45, neg(0) op_sel_hi:[1,1,0]
    dd 0x7e8602e9, 0xb6db6d43    ; 03e78: v_mov_b32_dpp v67, v67 dpp8:[5,5,5,5,5,5,5,5]
    dd 0xbf870214    ; 03e80: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xc9088d31, 0x31429942    ; 03e84: v_dual_add_f32 v49, v49, v70 :: v_dual_add_f32 v66, v66, v76
    dd 0x7e8802e9, 0xb6db6d44    ; 03e8c: v_mov_b32_dpp v68, v68 dpp8:[5,5,5,5,5,5,5,5]
    dd 0xbf870224    ; 03e94: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0x068c9b49    ; 03e98: v_add_f32_e32 v70, v73, v77
    dd 0x7e920345    ; 03e9c: v_mov_b32_e32 v73, v69
    dd 0xcf108131, 0x00430147, 0x43000031    ; 03ea0: v_dual_add_f32 v49, v49, v67 :: v_dual_mov_b32 v67, v71
    dd 0xbf870224    ; 03eac: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0xcf108142, 0x0044014b, 0x44000042    ; 03eb0: v_dual_add_f32 v66, v66, v68 :: v_dual_mov_b32 v68, v75
    dd 0x7e980348    ; 03ebc: v_mov_b32_e32 v76, v72
    dd 0x7e9202e9, 0x00000049    ; 03ec0: v_mov_b32_dpp v73, v73 dpp8:[0,0,0,0,0,0,0,0]
    dd 0xbf870244    ; 03ec8: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_3) | instid1(VALU_DEP_4)
    dd 0x7e8602e9, 0x00000043    ; 03ecc: v_mov_b32_dpp v67, v67 dpp8:[0,0,0,0,0,0,0,0]
    dd 0x7e9a0346    ; 03ed4: v_mov_b32_e32 v77, v70
    dd 0x7e8802e9, 0xdb6db644    ; 03ed8: v_mov_b32_dpp v68, v68 dpp8:[6,6,6,6,6,6,6,6]
    dd 0x7e9802e9, 0x0000004c    ; 03ee0: v_mov_b32_dpp v76, v76 dpp8:[0,0,0,0,0,0,0,0]
    dd 0xcf104080, 0x00490080, 0x43004349    ; 03ee8: v_dual_add_f32 v73, 0, v73 :: v_dual_add_f32 v67, 0, v67
    dd 0x7e9c0345    ; 03ef4: v_mov_b32_e32 v78, v69
    dd 0x7e9a02e9, 0x0000004d    ; 03ef8: v_mov_b32_dpp v77, v77 dpp8:[0,0,0,0,0,0,0,0]
    dd 0xc9108931, 0x31440147    ; 03f00: v_dual_add_f32 v49, v49, v68 :: v_dual_mov_b32 v68, v71
    dd 0xbf870214    ; 03f08: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x06929949    ; 03f0c: v_add_f32_e32 v73, v73, v76
    dd 0x7e9c02e9, 0x2492494e    ; 03f10: v_mov_b32_dpp v78, v78 dpp8:[1,1,1,1,1,1,1,1]
    dd 0xbf870234    ; 03f18: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_2) | instid1(VALU_DEP_4)
    dd 0xc9109b43, 0x434c0148    ; 03f1c: v_dual_add_f32 v67, v67, v77 :: v_dual_mov_b32 v76, v72
    dd 0x7e9a0346    ; 03f24: v_mov_b32_e32 v77, v70
    dd 0x7e8802e9, 0x24924944    ; 03f28: v_mov_b32_dpp v68, v68 dpp8:[1,1,1,1,1,1,1,1]
    dd 0xcf20412f, 0x00000149, 0x49004e4f    ; 03f30: v_dual_mov_b32 v79, v47 :: v_dual_add_f32 v73, v73, v78
    dd 0xbf870214    ; 03f3c: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x7e9802e9, 0x2492494c    ; 03f40: v_mov_b32_dpp v76, v76 dpp8:[1,1,1,1,1,1,1,1]
    dd 0x7e9a02e9, 0x2492494d    ; 03f48: v_mov_b32_dpp v77, v77 dpp8:[1,1,1,1,1,1,1,1]
    dd 0xbf870194    ; 03f50: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xc9108943, 0x43440145    ; 03f54: v_dual_add_f32 v67, v67, v68 :: v_dual_mov_b32 v68, v69
    dd 0xca080147, 0x4e489949    ; 03f5c: v_dual_mov_b32 v78, v71 :: v_dual_add_f32 v73, v73, v76
    dd 0x7e9e02e9, 0xdb6db64f    ; 03f64: v_mov_b32_dpp v79, v79 dpp8:[6,6,6,6,6,6,6,6]
    dd 0xbf870213    ; 03f6c: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xc9109b43, 0x434c0148    ; 03f70: v_dual_add_f32 v67, v67, v77 :: v_dual_mov_b32 v76, v72
    dd 0x7e8802e9, 0x49249244    ; 03f78: v_mov_b32_dpp v68, v68 dpp8:[2,2,2,2,2,2,2,2]
    dd 0xbf870214    ; 03f80: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x7e9c02e9, 0x4924924e    ; 03f84: v_mov_b32_dpp v78, v78 dpp8:[2,2,2,2,2,2,2,2]
    dd 0xcf204146, 0x00000131, 0x31004f4d    ; 03f8c: v_dual_mov_b32 v77, v70 :: v_dual_add_f32 v49, v49, v79
    dd 0xbf870194    ; 03f98: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x7e9802e9, 0x4924924c    ; 03f9c: v_mov_b32_dpp v76, v76 dpp8:[2,2,2,2,2,2,2,2]
    dd 0xc9088949, 0x44429d43    ; 03fa4: v_dual_add_f32 v68, v73, v68 :: v_dual_add_f32 v67, v67, v78
    dd 0xbf8701a3    ; 03fac: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0x7e9a02e9, 0x4924924d    ; 03fb0: v_mov_b32_dpp v77, v77 dpp8:[2,2,2,2,2,2,2,2]
    dd 0xca100145, 0x494e012e    ; 03fb8: v_dual_mov_b32 v73, v69 :: v_dual_mov_b32 v78, v46
    dd 0xca080147, 0x4f449944    ; 03fc0: v_dual_mov_b32 v79, v71 :: v_dual_add_f32 v68, v68, v76
    dd 0xbf870193    ; 03fc8: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xc9109b43, 0x434c0148    ; 03fcc: v_dual_add_f32 v67, v67, v77 :: v_dual_mov_b32 v76, v72
    dd 0x7e9202e9, 0x6db6db49    ; 03fd4: v_mov_b32_dpp v73, v73 dpp8:[3,3,3,3,3,3,3,3]
    dd 0xbf870243    ; 03fdc: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_3) | instid1(VALU_DEP_4)
    dd 0x7e9e02e9, 0x6db6db4f    ; 03fe0: v_mov_b32_dpp v79, v79 dpp8:[3,3,3,3,3,3,3,3]
    dd 0x7e9a0346    ; 03fe8: v_mov_b32_e32 v77, v70
    dd 0x7e9c02e9, 0xdb6db64e    ; 03fec: v_mov_b32_dpp v78, v78 dpp8:[6,6,6,6,6,6,6,6]
    dd 0x7e9802e9, 0x6db6db4c    ; 03ff4: v_mov_b32_dpp v76, v76 dpp8:[3,3,3,3,3,3,3,3]
    dd 0xc9089344, 0x44429f43    ; 03ffc: v_dual_add_f32 v68, v68, v73 :: v_dual_add_f32 v67, v67, v79
    dd 0x7e920345    ; 04004: v_mov_b32_e32 v73, v69
    dd 0x7e9a02e9, 0x6db6db4d    ; 04008: v_mov_b32_dpp v77, v77 dpp8:[3,3,3,3,3,3,3,3]
    dd 0xcf108142, 0x004e0147, 0x4e000042    ; 04010: v_dual_add_f32 v66, v66, v78 :: v_dual_mov_b32 v78, v71
    dd 0xbf870214    ; 0401c: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x06889944    ; 04020: v_add_f32_e32 v68, v68, v76
    dd 0x7e9202e9, 0x92492449    ; 04024: v_mov_b32_dpp v73, v73 dpp8:[4,4,4,4,4,4,4,4]
    dd 0xbf870004    ; 0402c: s_delay_alu instid0(VALU_DEP_4)
    dd 0xc9109b43, 0x434c0148    ; 04030: v_dual_add_f32 v67, v67, v77 :: v_dual_mov_b32 v76, v72
    dd 0x7e9a0346    ; 04038: v_mov_b32_e32 v77, v70
    dd 0x7e9c02e9, 0x9249244e    ; 0403c: v_mov_b32_dpp v78, v78 dpp8:[4,4,4,4,4,4,4,4]
    dd 0x7e9e0330    ; 04044: v_mov_b32_e32 v79, v48
    dd 0xc9109344, 0x44480145    ; 04048: v_dual_add_f32 v68, v68, v73 :: v_dual_mov_b32 v73, v69
    dd 0x7e9802e9, 0x9249244c    ; 04050: v_mov_b32_dpp v76, v76 dpp8:[4,4,4,4,4,4,4,4]
    dd 0xbf870004    ; 04058: s_delay_alu instid0(VALU_DEP_4)
    dd 0x06869d43    ; 0405c: v_add_f32_e32 v67, v67, v78
    dd 0x7e9a02e9, 0x9249244d    ; 04060: v_mov_b32_dpp v77, v77 dpp8:[4,4,4,4,4,4,4,4]
    dd 0x7e9c0347    ; 04068: v_mov_b32_e32 v78, v71
    dd 0x7e9e02e9, 0xdb6db64f    ; 0406c: v_mov_b32_dpp v79, v79 dpp8:[6,6,6,6,6,6,6,6]
    dd 0x06889944    ; 04074: v_add_f32_e32 v68, v68, v76
    dd 0x7e9202e9, 0xb6db6d49    ; 04078: v_mov_b32_dpp v73, v73 dpp8:[5,5,5,5,5,5,5,5]
    dd 0xc9109b43, 0x434c0148    ; 04080: v_dual_add_f32 v67, v67, v77 :: v_dual_mov_b32 v76, v72
    dd 0x7e9c02e9, 0xb6db6d4e    ; 04088: v_mov_b32_dpp v78, v78 dpp8:[5,5,5,5,5,5,5,5]
    dd 0xbf870223    ; 04090: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0xca080146, 0x4d449344    ; 04094: v_dual_mov_b32 v77, v70 :: v_dual_add_f32 v68, v68, v73
    dd 0x06849f42    ; 0409c: v_add_f32_e32 v66, v66, v79
    dd 0x7e9802e9, 0xb6db6d4c    ; 040a0: v_mov_b32_dpp v76, v76 dpp8:[5,5,5,5,5,5,5,5]
    dd 0xbf870214    ; 040a8: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x06869d43    ; 040ac: v_add_f32_e32 v67, v67, v78
    dd 0x7e9a02e9, 0xb6db6d4d    ; 040b0: v_mov_b32_dpp v77, v77 dpp8:[5,5,5,5,5,5,5,5]
    dd 0xca100145, 0x494e0147    ; 040b8: v_dual_mov_b32 v73, v69 :: v_dual_mov_b32 v78, v71
    dd 0x7e9602e9, 0xffffff4b    ; 040c0: v_mov_b32_dpp v75, v75 dpp8:[7,7,7,7,7,7,7,7]
    dd 0xbf870193    ; 040c8: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xc9089944, 0x44429b43    ; 040cc: v_dual_add_f32 v68, v68, v76 :: v_dual_add_f32 v67, v67, v77
    dd 0x7e9202e9, 0xdb6db649    ; 040d4: v_mov_b32_dpp v73, v73 dpp8:[6,6,6,6,6,6,6,6]
    dd 0xca100148, 0x4c4c0146    ; 040dc: v_dual_mov_b32 v76, v72 :: v_dual_mov_b32 v77, v70
    dd 0x7e9c02e9, 0xdb6db64e    ; 040e4: v_mov_b32_dpp v78, v78 dpp8:[6,6,6,6,6,6,6,6]
    dd 0xbf870193    ; 040ec: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xc9089731, 0x31449344    ; 040f0: v_dual_add_f32 v49, v49, v75 :: v_dual_add_f32 v68, v68, v73
    dd 0x7e9802e9, 0xdb6db64c    ; 040f8: v_mov_b32_dpp v76, v76 dpp8:[6,6,6,6,6,6,6,6]
    dd 0xbf870214    ; 04100: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x7e9a02e9, 0xdb6db64d    ; 04104: v_mov_b32_dpp v77, v77 dpp8:[6,6,6,6,6,6,6,6]
    dd 0x06869d43    ; 0410c: v_add_f32_e32 v67, v67, v78
    dd 0x7e5c02e9, 0xffffff2e    ; 04110: v_mov_b32_dpp v46, v46 dpp8:[7,7,7,7,7,7,7,7]
    dd 0x7e8a02e9, 0xffffff45    ; 04118: v_mov_b32_dpp v69, v69 dpp8:[7,7,7,7,7,7,7,7]
    dd 0x06889944    ; 04120: v_add_f32_e32 v68, v68, v76
    dd 0x7e8e02e9, 0xffffff47    ; 04124: v_mov_b32_dpp v71, v71 dpp8:[7,7,7,7,7,7,7,7]
    dd 0xbf8701b4    ; 0412c: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_2) | instid1(VALU_DEP_3)
    dd 0xc9089b43, 0x432e5d42    ; 04130: v_dual_add_f32 v67, v67, v77 :: v_dual_add_f32 v46, v66, v46
    dd 0x7e5e02e9, 0xffffff2f    ; 04138: v_mov_b32_dpp v47, v47 dpp8:[7,7,7,7,7,7,7,7]
    dd 0x7e6002e9, 0xffffff30    ; 04140: v_mov_b32_dpp v48, v48 dpp8:[7,7,7,7,7,7,7,7]
    dd 0xc9088b44, 0x42428f43    ; 04148: v_dual_add_f32 v66, v68, v69 :: v_dual_add_f32 v67, v67, v71
    dd 0x7e9002e9, 0xffffff48    ; 04150: v_mov_b32_dpp v72, v72 dpp8:[7,7,7,7,7,7,7,7]
    dd 0x7e8c02e9, 0xffffff46    ; 04158: v_mov_b32_dpp v70, v70 dpp8:[7,7,7,7,7,7,7,7]
    dd 0xbf870124    ; 04160: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xc9085f31, 0x2f2e612e    ; 04164: v_dual_add_f32 v47, v49, v47 :: v_dual_add_f32 v46, v46, v48
    dd 0x84078107    ; 0416c: s_lshl_b32 s7, s7, 1
    dd 0xc9089142, 0x30308d43    ; 04170: v_dual_add_f32 v48, v66, v72 :: v_dual_add_f32 v49, v67, v70
    dd 0xbf034649    ; 04178: s_cmp_ge_i32 s73, s70
    dd 0xbf870001    ; 0417c: s_delay_alu instid0(VALU_DEP_1)
    dd 0xc9085d2f, 0x2f2e6330    ; 04180: v_dual_add_f32 v47, v47, v46 :: v_dual_add_f32 v46, v48, v49
    dd 0xbf880f9f    ; 04188: s_wait_alu depctr_va_vdst(0)
    dd 0xbfa2000d    ; 0418c: s_cbranch_scc1 13
    dd 0xcc084030, 0x1a024526    ; 04190: v_pk_min_i16 v48, v38, v34
    dd 0xbf870091    ; 04198: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcc314030, 0x1c1a1530    ; 0419c: v_pk_min3_i16 v48, v48, v10, v6
    dd 0x7c7460ff, 0xffff8000    ; 041a4: v_cmp_eq_u16_e32 vcc_lo, 0x8000, v48.l
    dd 0xbf870002    ; 041ac: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd43a1002, 0x020260ff, 0xffff8000    ; 041b0: v_cmp_eq_u16_e64 s2, 0x8000, v48.h op_sel:[0,1,0]
    dd 0x8c6a026a    ; 041bc: s_or_b32 vcc_lo, vcc_lo, s2
    dd 0xbfa411f4    ; 041c0: s_cbranch_vccnz 4596
    dd 0x8b027e29    ; 041c4: s_and_b32 s2, s41, exec_lo
    dd 0xbfa10024    ; 041c8: s_cbranch_scc0 36
    dd 0xbea400ff, 0x80008000    ; 041cc: s_mov_b32 s36, 0x80008000
    dd 0xbf88ff83    ; 041d4: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a692407    ; 041d8: v_add_nc_u32_e32 v52, s7, v146
    dd 0xbea50024    ; 041dc: s_mov_b32 s37, s36
    dd 0xbea60024    ; 041e0: s_mov_b32 s38, s36
    dd 0xbea70024    ; 041e4: s_mov_b32 s39, s36
    dd 0x7e603a24    ; 041e8: v_mov_b64_e32 v[48:49], s[36:37]
    dd 0x7e643a26    ; 041ec: v_mov_b64_e32 v[50:51], s[38:39]
    dd 0xbe970080    ; 041f0: s_mov_b32 s23, 0
    dd 0xbe9600ff, 0x00ffffff    ; 041f4: s_mov_b32 s22, 0xffffff
    dd 0xbe940004    ; 041fc: s_mov_b32 s20, s4
    dd 0xbe9c0006    ; 04200: s_mov_b32 s28, s6
    dd 0xbe9e0016    ; 04204: s_mov_b32 s30, s22
    dd 0xbe9f0017    ; 04208: s_mov_b32 s31, s23
    dd 0xbe980008    ; 0420c: s_mov_b32 s24, s8
    dd 0xbe9a0016    ; 04210: s_mov_b32 s26, s22
    dd 0xbe9b0017    ; 04214: s_mov_b32 s27, s23
    dd 0xbf880f9f    ; 04218: s_wait_alu depctr_va_vdst(0)
    dd 0xc407407c, 0x408c2830, 0x00000034    ; 0421c: buffer_store_b128 v[48:51], v52, s[20:23], null offen scope:SCOPE_SYS
    dd 0xc407407c, 0x408c3830, 0x00000034    ; 04228: buffer_store_b128 v[48:51], v52, s[28:31], null offen scope:SCOPE_SYS
    dd 0xbfc50001    ; 04234: s_wait_xcnt 0x1
    dd 0x8c94fe0a, 0x00000000, 0xfe000000    ; 04238: s_or_b64 s[20:21], s[10:11], 0xfe00000000000000
    dd 0xc407407c, 0x408c3030, 0x00000034    ; 04244: buffer_store_b128 v[48:51], v52, s[24:27], null offen scope:SCOPE_SYS
    dd 0xc407407c, 0x408c2830, 0x00000034    ; 04250: buffer_store_b128 v[48:51], v52, s[20:23], null offen scope:SCOPE_SYS
    dd 0xcf211080, 0x00000090, 0x49001a4b    ; 0425c: v_dual_mov_b32 v75, 0 :: v_dual_lshlrev_b32 v73, 16, v26
    dd 0xaa84ff22, 0x00000060    ; 04268: s_mul_u64 s[4:5], s[34:35], 0x60
    dd 0xcc3d105a, 0x1a01e526    ; 04270: v_fma_mix_f32_bf16 v90, v38, 1.0, 0 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xa9840412    ; 04278: s_add_nc_u64 s[4:5], s[18:19], s[4:5]
    dd 0xbf881f83    ; 0427c: s_wait_alu depctr_va_vdst(1) depctr_vm_vsrc(0)
    dd 0xbf850005    ; 04280: s_clause 0x5
    dd 0xee05c004, 0x00000034, 0x0000104b    ; 04284: global_load_b128 v[52:55], v75, s[4:5] offset:16
    dd 0xee05c004, 0x00000038, 0x0000404b    ; 04290: global_load_b128 v[56:59], v75, s[4:5] offset:64
    dd 0xee05c004, 0x0000003c, 0x0000504b    ; 0429c: global_load_b128 v[60:63], v75, s[4:5] offset:80
    dd 0xee05c004, 0x00000040, 0x0000204b    ; 042a8: global_load_b128 v[64:67], v75, s[4:5] offset:32
    dd 0xee05c004, 0x00000044, 0x0000304b    ; 042b4: global_load_b128 v[68:71], v75, s[4:5] offset:48
    dd 0xee05c004, 0x00000030, 0x0000004b    ; 042c0: global_load_b128 v[48:51], v75, s[4:5]
    dd 0xcc3d185b, 0x1a01e526    ; 042cc: v_fma_mix_f32_bf16 v91, v38, 1.0, 0 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xbe8200ff, 0xffff0000    ; 042d4: s_mov_b32 s2, 0xffff0000
    dd 0xbf8704a9    ; 042dc: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x001e0002, 0x51401e4d    ; 042e0: v_dual_lshlrev_b32 v77, 16, v30 :: v_dual_bitop2_b32 v81, s2, v30 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 042ec: s_mov_b32 s2, 0xffff0000
    dd 0xcf452090, 0x00020002, 0x5040024c    ; 042f4: v_dual_lshlrev_b32 v76, 16, v2 :: v_dual_bitop2_b32 v80, s2, v2 bitop3:0x40
    dd 0xcc3d105c, 0x1a01e527    ; 04300: v_fma_mix_f32_bf16 v92, v39, 1.0, 0 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d185d, 0x1a01e527    ; 04308: v_fma_mix_f32_bf16 v93, v39, 1.0, 0 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d105e, 0x1a01e528    ; 04310: v_fma_mix_f32_bf16 v94, v40, 1.0, 0 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d185f, 0x1a01e528    ; 04318: v_fma_mix_f32_bf16 v95, v40, 1.0, 0 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xbe8200ff, 0xffff0000    ; 04320: s_mov_b32 s2, 0xffff0000
    dd 0xbf8704a9    ; 04328: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x00100002, 0x54401002    ; 0432c: v_dual_lshlrev_b32 v2, 16, v16 :: v_dual_bitop2_b32 v84, s2, v16 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 04338: s_mov_b32 s2, 0xffff0000
    dd 0xcf452090, 0x00040002, 0x5640041e    ; 04340: v_dual_lshlrev_b32 v30, 16, v4 :: v_dual_bitop2_b32 v86, s2, v4 bitop3:0x40
    dd 0xcc3d1004, 0x1a01e529    ; 0434c: v_fma_mix_f32_bf16 v4, v41, 1.0, 0 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1810, 0x1a01e529    ; 04354: v_fma_mix_f32_bf16 v16, v41, 1.0, 0 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xbe8200ff, 0xffff0000    ; 0435c: s_mov_b32 s2, 0xffff0000
    dd 0xbf8704a9    ; 04364: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x000e0002, 0x4e400e48    ; 04368: v_dual_lshlrev_b32 v72, 16, v14 :: v_dual_bitop2_b32 v78, s2, v14 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 04374: s_mov_b32 s2, 0xffff0000
    dd 0xcf452090, 0x001b0002, 0x4f401a27    ; 0437c: v_dual_lshlrev_b32 v39, 16, v27 :: v_dual_bitop2_b32 v79, s2, v26 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 04388: s_mov_b32 s2, 0xffff0000
    dd 0xbf8704a9    ; 04390: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x000f0002, 0x1a400f26    ; 04394: v_dual_lshlrev_b32 v38, 16, v15 :: v_dual_bitop2_b32 v26, s2, v15 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 043a0: s_mov_b32 s2, 0xffff0000
    dd 0xcf452090, 0x001f0002, 0x0f401f53    ; 043a8: v_dual_lshlrev_b32 v83, 16, v31 :: v_dual_bitop2_b32 v15, s2, v31 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 043b4: s_mov_b32 s2, 0xffff0000
    dd 0xbf8704a9    ; 043bc: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x00030002, 0x0e400352    ; 043c0: v_dual_lshlrev_b32 v82, 16, v3 :: v_dual_bitop2_b32 v14, s2, v3 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 043cc: s_mov_b32 s2, 0xffff0000
    dd 0xcf452090, 0x001c0002, 0x1b401b03    ; 043d4: v_dual_lshlrev_b32 v3, 16, v28 :: v_dual_bitop2_b32 v27, s2, v27 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 043e0: s_mov_b32 s2, 0xffff0000
    dd 0xbf8704a9    ; 043e8: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x00200002, 0x5740201f    ; 043ec: v_dual_lshlrev_b32 v31, 16, v32 :: v_dual_bitop2_b32 v87, s2, v32 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 043f8: s_mov_b32 s2, 0xffff0000
    dd 0xcf452090, 0x001d0002, 0x55401c29    ; 04400: v_dual_lshlrev_b32 v41, 16, v29 :: v_dual_bitop2_b32 v85, s2, v28 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 0440c: s_mov_b32 s2, 0xffff0000
    dd 0xbf8704a9    ; 04414: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x00110002, 0x1c401128    ; 04418: v_dual_lshlrev_b32 v40, 16, v17 :: v_dual_bitop2_b32 v28, s2, v17 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 04424: s_mov_b32 s2, 0xffff0000
    dd 0xcf452090, 0x00210002, 0x11402159    ; 0442c: v_dual_lshlrev_b32 v89, 16, v33 :: v_dual_bitop2_b32 v17, s2, v33 bitop3:0x40
    dd 0xcc3d1020, 0x1d69e522    ; 04438: v_fma_mix_f32_bf16 v32, v34, 1.0, v90 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1821, 0x1d6de522    ; 04440: v_fma_mix_f32_bf16 v33, v34, 1.0, v91 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1022, 0x1d71e523    ; 04448: v_fma_mix_f32_bf16 v34, v35, 1.0, v92 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1823, 0x1d75e523    ; 04450: v_fma_mix_f32_bf16 v35, v35, 1.0, v93 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d105a, 0x1d79e524    ; 04458: v_fma_mix_f32_bf16 v90, v36, 1.0, v94 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1824, 0x1d7de524    ; 04460: v_fma_mix_f32_bf16 v36, v36, 1.0, v95 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1004, 0x1c11e525    ; 04468: v_fma_mix_f32_bf16 v4, v37, 1.0, v4 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1810, 0x1c41e525    ; 04470: v_fma_mix_f32_bf16 v16, v37, 1.0, v16 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1020, 0x1c81e50a    ; 04478: v_fma_mix_f32_bf16 v32, v10, 1.0, v32 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d180a, 0x1c85e50a    ; 04480: v_fma_mix_f32_bf16 v10, v10, 1.0, v33 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1021, 0x1c89e50b    ; 04488: v_fma_mix_f32_bf16 v33, v11, 1.0, v34 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d180b, 0x1c8de50b    ; 04490: v_fma_mix_f32_bf16 v11, v11, 1.0, v35 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1022, 0x1d69e50c    ; 04498: v_fma_mix_f32_bf16 v34, v12, 1.0, v90 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d180c, 0x1c91e50c    ; 044a0: v_fma_mix_f32_bf16 v12, v12, 1.0, v36 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1004, 0x1c11e50d    ; 044a8: v_fma_mix_f32_bf16 v4, v13, 1.0, v4 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d180d, 0x1c41e50d    ; 044b0: v_fma_mix_f32_bf16 v13, v13, 1.0, v16 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1010, 0x1c81e506    ; 044b8: v_fma_mix_f32_bf16 v16, v6, 1.0, v32 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1806, 0x1c29e506    ; 044c0: v_fma_mix_f32_bf16 v6, v6, 1.0, v10 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d100a, 0x1c85e507    ; 044c8: v_fma_mix_f32_bf16 v10, v7, 1.0, v33 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1807, 0x1c2de507    ; 044d0: v_fma_mix_f32_bf16 v7, v7, 1.0, v11 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d100b, 0x1c89e508    ; 044d8: v_fma_mix_f32_bf16 v11, v8, 1.0, v34 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1808, 0x1c31e508    ; 044e0: v_fma_mix_f32_bf16 v8, v8, 1.0, v12 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1004, 0x1c11e509    ; 044e8: v_fma_mix_f32_bf16 v4, v9, 1.0, v4 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1809, 0x1c35e509    ; 044f0: v_fma_mix_f32_bf16 v9, v9, 1.0, v13 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0x30b00a90    ; 044f8: v_lshlrev_b32_e32 v88, 16, v5
    dd 0xd76d000c, 0x02020d10    ; 044fc: v_cvt_pk_bf16_f32 v12, v16, v6
    dd 0x36200aff, 0xffff0000    ; 04504: v_and_b32_e32 v16, 0xffff0000, v5
    dd 0xd76d000d, 0x02020f0a    ; 0450c: v_cvt_pk_bf16_f32 v13, v10, v7
    dd 0xd76d0020, 0x0202110b    ; 04514: v_cvt_pk_bf16_f32 v32, v11, v8
    dd 0xd76d0021, 0x02021304    ; 0451c: v_cvt_pk_bf16_f32 v33, v4, v9
    dd 0x363a3aff, 0xffff0000    ; 04524: v_and_b32_e32 v29, 0xffff0000, v29
    dd 0x8b6a7e29    ; 0452c: s_and_b32 vcc_lo, s41, exec_lo
    dd 0xaa94ff22, 0x00002800    ; 04530: s_mul_u64 s[20:21], s[34:35], 0x2800
    dd 0xbfc00005    ; 04538: s_wait_loadcnt 0x5
    dd 0xcc3d00b1, 0x8a026920    ; 0453c: v_fma_mix_f32_bf16 v177, v32, v52, neg(0) op_sel_hi:[1,0,0]
    dd 0xbfc00003    ; 04544: s_wait_loadcnt 0x3
    dd 0xca100138, 0x0404013c    ; 04548: v_dual_mov_b32 v4, v56 :: v_dual_mov_b32 v5, v60
    dd 0xbfc00001    ; 04550: s_wait_loadcnt 0x1
    dd 0xca100140, 0x06060144    ; 04554: v_dual_mov_b32 v6, v64 :: v_dual_mov_b32 v7, v68
    dd 0xcf208139, 0x00000141, 0x4400003c    ; 0455c: v_dual_mov_b32 v60, v57 :: v_dual_mov_b32 v68, v65
    dd 0xca10013a, 0x0808013e    ; 04568: v_dual_mov_b32 v8, v58 :: v_dual_mov_b32 v9, v62
    dd 0xca100142, 0x0a0a0146    ; 04570: v_dual_mov_b32 v10, v66 :: v_dual_mov_b32 v11, v70
    dd 0x7e7c033b    ; 04578: v_mov_b32_e32 v62, v59
    dd 0xcc3d08b2, 0x8a026920    ; 0457c: v_fma_mix_f32_bf16 v178, v32, v52, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d00b3, 0x8a026b20    ; 04584: v_fma_mix_f32_bf16 v179, v32, v53, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d08b4, 0x8a026b20    ; 0458c: v_fma_mix_f32_bf16 v180, v32, v53, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d00b5, 0x8a026d20    ; 04594: v_fma_mix_f32_bf16 v181, v32, v54, neg(0) op_sel_hi:[1,0,0]
    dd 0xbfc50000    ; 0459c: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 045a0: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcc3d084b, 0x8a026d20    ; 045a4: v_fma_mix_f32_bf16 v75, v32, v54, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d00b6, 0x8a026f20    ; 045ac: v_fma_mix_f32_bf16 v182, v32, v55, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d08b7, 0x8a026f20    ; 045b4: v_fma_mix_f32_bf16 v183, v32, v55, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d00b8, 0x8a026921    ; 045bc: v_fma_mix_f32_bf16 v184, v33, v52, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d08b9, 0x8a026921    ; 045c4: v_fma_mix_f32_bf16 v185, v33, v52, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d00ba, 0x8a026b21    ; 045cc: v_fma_mix_f32_bf16 v186, v33, v53, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d08bb, 0x8a026b21    ; 045d4: v_fma_mix_f32_bf16 v187, v33, v53, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d00bc, 0x8a026d21    ; 045dc: v_fma_mix_f32_bf16 v188, v33, v54, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d08bd, 0x8a026d21    ; 045e4: v_fma_mix_f32_bf16 v189, v33, v54, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d00be, 0x8a026f21    ; 045ec: v_fma_mix_f32_bf16 v190, v33, v55, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d08bf, 0x8a026f21    ; 045f4: v_fma_mix_f32_bf16 v191, v33, v55, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc284020, 0x1a029106    ; 045fc: v_pk_mul_f32 v[32:33], v[6:7], v[72:73]
    dd 0x7e8c0343    ; 04604: v_mov_b32_e32 v70, v67
    dd 0xcc3d00a0, 0x8a02690c    ; 04608: v_fma_mix_f32_bf16 v160, v12, v52, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d08a1, 0x8a02690c    ; 04610: v_fma_mix_f32_bf16 v161, v12, v52, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d00a2, 0x8a026b0c    ; 04618: v_fma_mix_f32_bf16 v162, v12, v53, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d08a3, 0x8a026b0c    ; 04620: v_fma_mix_f32_bf16 v163, v12, v53, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d00a4, 0x8a026d0c    ; 04628: v_fma_mix_f32_bf16 v164, v12, v54, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d08a5, 0x8a026d0c    ; 04630: v_fma_mix_f32_bf16 v165, v12, v54, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d00a6, 0x8a026f0c    ; 04638: v_fma_mix_f32_bf16 v166, v12, v55, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d08a7, 0x8a026f0c    ; 04640: v_fma_mix_f32_bf16 v167, v12, v55, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d00a8, 0x8a02690d    ; 04648: v_fma_mix_f32_bf16 v168, v13, v52, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d08a9, 0x8a02690d    ; 04650: v_fma_mix_f32_bf16 v169, v13, v52, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d00aa, 0x8a026b0d    ; 04658: v_fma_mix_f32_bf16 v170, v13, v53, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d08ab, 0x8a026b0d    ; 04660: v_fma_mix_f32_bf16 v171, v13, v53, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d00ac, 0x8a026d0d    ; 04668: v_fma_mix_f32_bf16 v172, v13, v54, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d08ad, 0x8a026d0d    ; 04670: v_fma_mix_f32_bf16 v173, v13, v54, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d00af, 0x8a026f0d    ; 04678: v_fma_mix_f32_bf16 v175, v13, v55, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d08b0, 0x8a026f0d    ; 04680: v_fma_mix_f32_bf16 v176, v13, v55, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc28400c, 0x1a029904    ; 04688: v_pk_mul_f32 v[12:13], v[4:5], v[76:77]
    dd 0xcc284022, 0x1a02993c    ; 04690: v_pk_mul_f32 v[34:35], v[60:61], v[76:77]
    dd 0xcc284024, 0x1a029144    ; 04698: v_pk_mul_f32 v[36:37], v[68:69], v[72:73]
    dd 0xcc284034, 0x1a029908    ; 046a0: v_pk_mul_f32 v[52:53], v[8:9], v[76:77]
    dd 0xcc284036, 0x1a02910a    ; 046a8: v_pk_mul_f32 v[54:55], v[10:11], v[72:73]
    dd 0xcc284038, 0x1a02993e    ; 046b0: v_pk_mul_f32 v[56:57], v[62:63], v[76:77]
    dd 0xcc284042, 0x1a029d06    ; 046b8: v_pk_mul_f32 v[66:67], v[6:7], v[78:79]
    dd 0xcc28404c, 0x1a029d44    ; 046c0: v_pk_mul_f32 v[76:77], v[68:69], v[78:79]
    dd 0x06404320    ; 046c8: v_add_f32_e32 v32, v32, v33
    dd 0xcc28403a, 0x1a029146    ; 046cc: v_pk_mul_f32 v[58:59], v[70:71], v[72:73]
    dd 0xcc284040, 0x1a02a104    ; 046d4: v_pk_mul_f32 v[64:65], v[4:5], v[80:81]
    dd 0xcc284048, 0x1a02a13c    ; 046dc: v_pk_mul_f32 v[72:73], v[60:61], v[80:81]
    dd 0xcc28405c, 0x1a029d0a    ; 046e4: v_pk_mul_f32 v[92:93], v[10:11], v[78:79]
    dd 0xcc28404e, 0x1a029d46    ; 046ec: v_pk_mul_f32 v[78:79], v[70:71], v[78:79]
    dd 0xcc284060, 0x1a024d06    ; 046f4: v_pk_mul_f32 v[96:97], v[6:7], v[38:39]
    dd 0xcc284064, 0x1a024d44    ; 046fc: v_pk_mul_f32 v[100:101], v[68:69], v[38:39]
    dd 0xcc284068, 0x1a024d0a    ; 04704: v_pk_mul_f32 v[104:105], v[10:11], v[38:39]
    dd 0xcc284026, 0x1a024d46    ; 0470c: v_pk_mul_f32 v[38:39], v[70:71], v[38:39]
    dd 0xcc28406c, 0x1a023506    ; 04714: v_pk_mul_f32 v[108:109], v[6:7], v[26:27]
    dd 0xcc284070, 0x1a023544    ; 0471c: v_pk_mul_f32 v[112:113], v[68:69], v[26:27]
    dd 0xcc284074, 0x1a02350a    ; 04724: v_pk_mul_f32 v[116:117], v[10:11], v[26:27]
    dd 0xcc28401a, 0x1a023546    ; 0472c: v_pk_mul_f32 v[26:27], v[70:71], v[26:27]
    dd 0xcc28407a, 0x1a020506    ; 04734: v_pk_mul_f32 v[122:123], v[6:7], v[2:3]
    dd 0xcc28407e, 0x1a020544    ; 0473c: v_pk_mul_f32 v[126:127], v[68:69], v[2:3]
    dd 0xcc284082, 0x1a02050a    ; 04744: v_pk_mul_f32 v[130:131], v[10:11], v[2:3]
    dd 0xcc284002, 0x1a020546    ; 0474c: v_pk_mul_f32 v[2:3], v[70:71], v[2:3]
    dd 0xcc284086, 0x1a02a906    ; 04754: v_pk_mul_f32 v[134:135], v[6:7], v[84:85]
    dd 0xcc28408a, 0x1a02a944    ; 0475c: v_pk_mul_f32 v[138:139], v[68:69], v[84:85]
    dd 0xcc28408e, 0x1a02a90a    ; 04764: v_pk_mul_f32 v[142:143], v[10:11], v[84:85]
    dd 0xcc284054, 0x1a02a946    ; 0476c: v_pk_mul_f32 v[84:85], v[70:71], v[84:85]
    dd 0xcc284096, 0x1a025106    ; 04774: v_pk_mul_f32 v[150:151], v[6:7], v[40:41]
    dd 0xcc28409a, 0x1a025144    ; 0477c: v_pk_mul_f32 v[154:155], v[68:69], v[40:41]
    dd 0xcc28409e, 0x1a02510a    ; 04784: v_pk_mul_f32 v[158:159], v[10:11], v[40:41]
    dd 0xcc284028, 0x1a025146    ; 0478c: v_pk_mul_f32 v[40:41], v[70:71], v[40:41]
    dd 0xcc284006, 0x1a023906    ; 04794: v_pk_mul_f32 v[6:7], v[6:7], v[28:29]
    dd 0xcc284044, 0x1a023944    ; 0479c: v_pk_mul_f32 v[68:69], v[68:69], v[28:29]
    dd 0xcc28400a, 0x1a02390a    ; 047a4: v_pk_mul_f32 v[10:11], v[10:11], v[28:29]
    dd 0xcc28401c, 0x1a023946    ; 047ac: v_pk_mul_f32 v[28:29], v[70:71], v[28:29]
    dd 0xc9084b24, 0x21246f36    ; 047b4: v_dual_add_f32 v33, v36, v37 :: v_dual_add_f32 v36, v54, v55
    dd 0xcf10413a, 0x003b014c, 0x37004d25    ; 047bc: v_dual_add_f32 v37, v58, v59 :: v_dual_add_f32 v55, v76, v77
    dd 0xcf104142, 0x0043015c, 0x3a005d36    ; 047c8: v_dual_add_f32 v54, v66, v67 :: v_dual_add_f32 v58, v92, v93
    dd 0xcc28405a, 0x1a02a108    ; 047d4: v_pk_mul_f32 v[90:91], v[8:9], v[80:81]
    dd 0xcc284050, 0x1a02a13e    ; 047dc: v_pk_mul_f32 v[80:81], v[62:63], v[80:81]
    dd 0xcc28405e, 0x1a02a504    ; 047e4: v_pk_mul_f32 v[94:95], v[4:5], v[82:83]
    dd 0xcc284062, 0x1a02a53c    ; 047ec: v_pk_mul_f32 v[98:99], v[60:61], v[82:83]
    dd 0xcc284066, 0x1a02a508    ; 047f4: v_pk_mul_f32 v[102:103], v[8:9], v[82:83]
    dd 0xcc284052, 0x1a02a53e    ; 047fc: v_pk_mul_f32 v[82:83], v[62:63], v[82:83]
    dd 0xcc28406a, 0x1a021d04    ; 04804: v_pk_mul_f32 v[106:107], v[4:5], v[14:15]
    dd 0xcc28406e, 0x1a021d3c    ; 0480c: v_pk_mul_f32 v[110:111], v[60:61], v[14:15]
    dd 0xcc284072, 0x1a021d08    ; 04814: v_pk_mul_f32 v[114:115], v[8:9], v[14:15]
    dd 0xcc28400e, 0x1a021d3e    ; 0481c: v_pk_mul_f32 v[14:15], v[62:63], v[14:15]
    dd 0xcc284078, 0x1a023d04    ; 04824: v_pk_mul_f32 v[120:121], v[4:5], v[30:31]
    dd 0xcc28407c, 0x1a023d3c    ; 0482c: v_pk_mul_f32 v[124:125], v[60:61], v[30:31]
    dd 0xcc284080, 0x1a023d08    ; 04834: v_pk_mul_f32 v[128:129], v[8:9], v[30:31]
    dd 0xcc28401e, 0x1a023d3e    ; 0483c: v_pk_mul_f32 v[30:31], v[62:63], v[30:31]
    dd 0xcc284084, 0x1a02ad04    ; 04844: v_pk_mul_f32 v[132:133], v[4:5], v[86:87]
    dd 0xcc284088, 0x1a02ad3c    ; 0484c: v_pk_mul_f32 v[136:137], v[60:61], v[86:87]
    dd 0xcc28408c, 0x1a02ad08    ; 04854: v_pk_mul_f32 v[140:141], v[8:9], v[86:87]
    dd 0xcc284056, 0x1a02ad3e    ; 0485c: v_pk_mul_f32 v[86:87], v[62:63], v[86:87]
    dd 0xcc284090, 0x1a02b104    ; 04864: v_pk_mul_f32 v[144:145], v[4:5], v[88:89]
    dd 0xcc284098, 0x1a02b13c    ; 0486c: v_pk_mul_f32 v[152:153], v[60:61], v[88:89]
    dd 0xcc28409c, 0x1a02b108    ; 04874: v_pk_mul_f32 v[156:157], v[8:9], v[88:89]
    dd 0xcc284058, 0x1a02b13e    ; 0487c: v_pk_mul_f32 v[88:89], v[62:63], v[88:89]
    dd 0xcc284004, 0x1a022104    ; 04884: v_pk_mul_f32 v[4:5], v[4:5], v[16:17]
    dd 0xcc28403c, 0x1a02213c    ; 0488c: v_pk_mul_f32 v[60:61], v[60:61], v[16:17]
    dd 0xcc284008, 0x1a022108    ; 04894: v_pk_mul_f32 v[8:9], v[8:9], v[16:17]
    dd 0xcc284010, 0x1a02213e    ; 0489c: v_pk_mul_f32 v[16:17], v[62:63], v[16:17]
    dd 0xc9089f4e, 0x3b3ec360    ; 048a4: v_dual_add_f32 v59, v78, v79 :: v_dual_add_f32 v62, v96, v97
    dd 0xc908cb64, 0x3f264f26    ; 048ac: v_dual_add_f32 v63, v100, v101 :: v_dual_add_f32 v38, v38, v39
    dd 0xcf104168, 0x0069011a, 0x1a001b42    ; 048b4: v_dual_add_f32 v66, v104, v105 :: v_dual_add_f32 v26, v26, v27
    dd 0xcf10416c, 0x006d017a, 0x1b007b27    ; 048c0: v_dual_add_f32 v39, v108, v109 :: v_dual_add_f32 v27, v122, v123
    dd 0xcf104170, 0x0071017e, 0x47007f43    ; 048cc: v_dual_add_f32 v67, v112, v113 :: v_dual_add_f32 v71, v126, v127
    dd 0xcf104174, 0x00750182, 0x4c008346    ; 048d8: v_dual_add_f32 v70, v116, v117 :: v_dual_add_f32 v76, v130, v131
    dd 0xc9080702, 0x024eab54    ; 048e4: v_dual_add_f32 v2, v2, v3 :: v_dual_add_f32 v79, v84, v85
    dd 0xc9090f86, 0x03285328    ; 048ec: v_dual_add_f32 v3, v134, v135 :: v_dual_add_f32 v40, v40, v41
    dd 0x069b178a    ; 048f4: v_add_f32_e32 v77, v138, v139
    dd 0x069d1f8e    ; 048f8: v_add_f32_e32 v78, v142, v143
    dd 0xcf104196, 0x00970120, 0x0c000c54    ; 048fc: v_dual_add_f32 v84, v150, v151 :: v_dual_add_f32 v12, v32, v12
    dd 0x06ab379a    ; 04908: v_add_f32_e32 v85, v154, v155
    dd 0x06b93f9e    ; 0490c: v_add_f32_e32 v92, v158, v159
    dd 0xcf104106, 0x00070125, 0x20003806    ; 04910: v_dual_add_f32 v6, v6, v7 :: v_dual_add_f32 v32, v37, v56
    dd 0xc9088b44, 0x070a170a    ; 0491c: v_dual_add_f32 v7, v68, v69 :: v_dual_add_f32 v10, v10, v11
    dd 0xc9083b1c, 0x0b1c4521    ; 04924: v_dual_add_f32 v11, v28, v29 :: v_dual_add_f32 v28, v33, v34
    dd 0x063a6924    ; 0492c: v_add_f32_e32 v29, v36, v52
    dd 0xc9088136, 0x2134c53f    ; 04930: v_dual_add_f32 v33, v54, v64 :: v_dual_add_f32 v52, v63, v98
    dd 0xcf104137, 0x0048013a, 0x24005a22    ; 04938: v_dual_add_f32 v34, v55, v72 :: v_dual_add_f32 v36, v58, v90
    dd 0xcf10413b, 0x0050013e, 0x29005e25    ; 04944: v_dual_add_f32 v37, v59, v80 :: v_dual_add_f32 v41, v62, v94
    dd 0x066ccd42    ; 04950: v_add_f32_e32 v54, v66, v102
    dd 0xcf104126, 0x0052014c, 0x3a008026    ; 04954: v_dual_add_f32 v38, v38, v82 :: v_dual_add_f32 v58, v76, v128
    dd 0x064ed527    ; 04960: v_add_f32_e32 v39, v39, v106
    dd 0xcf104143, 0x006e014e, 0x3b008c37    ; 04964: v_dual_add_f32 v55, v67, v110 :: v_dual_add_f32 v59, v78, v140
    dd 0xc908e546, 0x38030903    ; 04970: v_dual_add_f32 v56, v70, v114 :: v_dual_add_f32 v3, v3, v132
    dd 0xc9081d1a, 0x0e3f2154    ; 04978: v_dual_add_f32 v14, v26, v14 :: v_dual_add_f32 v63, v84, v144
    dd 0xcf10411b, 0x00780102, 0x02001e1a    ; 04980: v_dual_add_f32 v26, v27, v120 :: v_dual_add_f32 v2, v2, v30
    dd 0xcf104155, 0x0098014f, 0x3e005640    ; 0498c: v_dual_add_f32 v64, v85, v152 :: v_dual_add_f32 v62, v79, v86
    dd 0x0685395c    ; 04998: v_add_f32_e32 v66, v92, v156
    dd 0x0650b128    ; 0499c: v_add_f32_e32 v40, v40, v88
    dd 0x06080906    ; 049a0: v_add_f32_e32 v4, v6, v4
    dd 0x060c7907    ; 049a4: v_add_f32_e32 v6, v7, v60
    dd 0x060e110a    ; 049a8: v_add_f32_e32 v7, v10, v8
    dd 0xcf10410b, 0x00100121, 0x10004108    ; 049ac: v_dual_add_f32 v8, v11, v16 :: v_dual_add_f32 v16, v33, v65
    dd 0x06141b0c    ; 049b8: v_add_f32_e32 v10, v12, v13
    dd 0xc908471c, 0x0b0c6b1d    ; 049bc: v_dual_add_f32 v11, v28, v35 :: v_dual_add_f32 v12, v29, v53
    dd 0xc9089322, 0x1c1cb724    ; 049c4: v_dual_add_f32 v28, v34, v73 :: v_dual_add_f32 v29, v36, v91
    dd 0x0636f947    ; 049cc: v_add_f32_e32 v27, v71, v124
    dd 0xc909114d, 0x1e0c7320    ; 049d0: v_dual_add_f32 v30, v77, v136 :: v_dual_add_f32 v13, v32, v57
    dd 0xcf104125, 0x00510134, 0x22006320    ; 049d8: v_dual_add_f32 v32, v37, v81 :: v_dual_add_f32 v34, v52, v99
    dd 0x0642bf29    ; 049e4: v_add_f32_e32 v33, v41, v95
    dd 0x0646cf36    ; 049e8: v_add_f32_e32 v35, v54, v103
    dd 0xc908a726, 0x24030b03    ; 049ec: v_dual_add_f32 v36, v38, v83 :: v_dual_add_f32 v3, v3, v133
    dd 0x064ad727    ; 049f4: v_add_f32_e32 v37, v39, v107
    dd 0xcf104137, 0x006f011e, 0x1e008926    ; 049f8: v_dual_add_f32 v38, v55, v111 :: v_dual_add_f32 v30, v30, v137
    dd 0x064ee738    ; 04a04: v_add_f32_e32 v39, v56, v115
    dd 0xcf10410e, 0x000f013f, 0x3400910e    ; 04a08: v_dual_add_f32 v14, v14, v15 :: v_dual_add_f32 v52, v63, v145
    dd 0x061ef31a    ; 04a14: v_add_f32_e32 v15, v26, v121
    dd 0xc9083f02, 0x02353340    ; 04a18: v_dual_add_f32 v2, v2, v31 :: v_dual_add_f32 v53, v64, v153
    dd 0x063f1b3b    ; 04a20: v_add_f32_e32 v31, v59, v141
    dd 0x066d3b42    ; 04a24: v_add_f32_e32 v54, v66, v157
    dd 0x06080b04    ; 04a28: v_add_f32_e32 v4, v4, v5
    dd 0x060a7b06    ; 04a2c: v_add_f32_e32 v5, v6, v61
    dd 0x060c1307    ; 04a30: v_add_f32_e32 v6, v7, v9
    dd 0xcf104108, 0x0011010d, 0x0d00a607    ; 04a34: v_dual_add_f32 v7, v8, v17 :: v_dual_add_f32 v13, v13, v166
    dd 0xc909410a, 0x0809450b    ; 04a40: v_dual_add_f32 v8, v10, v160 :: v_dual_add_f32 v9, v11, v162
    dd 0x0615490c    ; 04a48: v_add_f32_e32 v10, v12, v164
    dd 0x06174310    ; 04a4c: v_add_f32_e32 v11, v16, v161
    dd 0xcf10411c, 0x00a3011b, 0x1a007d0c    ; 04a50: v_dual_add_f32 v12, v28, v163 :: v_dual_add_f32 v26, v27, v125
    dd 0x0637033a    ; 04a5c: v_add_f32_e32 v27, v58, v129
    dd 0xc908af3e, 0x2928b328    ; 04a60: v_dual_add_f32 v41, v62, v87 :: v_dual_add_f32 v40, v40, v89
    dd 0xc9094b1d, 0x10114f20    ; 04a68: v_dual_add_f32 v16, v29, v165 :: v_dual_add_f32 v17, v32, v167
    dd 0xc9095121, 0x1c1d5522    ; 04a70: v_dual_add_f32 v28, v33, v168 :: v_dual_add_f32 v29, v34, v170
    dd 0xc9095923, 0x20215325    ; 04a78: v_dual_add_f32 v32, v35, v172 :: v_dual_add_f32 v33, v37, v169
    dd 0x06455726    ; 04a80: v_add_f32_e32 v34, v38, v171
    dd 0xcf10411f, 0x004b0102, 0x3700b61f    ; 04a84: v_dual_add_f32 v31, v31, v75 :: v_dual_add_f32 v55, v2, v182
    dd 0xcf104106, 0x00bd0128, 0x2800be3a    ; 04a90: v_dual_add_f32 v58, v6, v189 :: v_dual_add_f32 v40, v40, v190
    dd 0xd76d0002, 0x02021708    ; 04a9c: v_cvt_pk_bf16_f32 v2, v8, v11
    dd 0xd76d0006, 0x02021909    ; 04aa4: v_cvt_pk_bf16_f32 v6, v9, v12
    dd 0xc9095b27, 0x23255f24    ; 04aac: v_dual_add_f32 v35, v39, v173 :: v_dual_add_f32 v36, v36, v175
    dd 0xc909610e, 0x2527630f    ; 04ab4: v_dual_add_f32 v37, v14, v176 :: v_dual_add_f32 v38, v15, v177
    dd 0xc909671a, 0x1a1b6b1b    ; 04abc: v_dual_add_f32 v26, v26, v179 :: v_dual_add_f32 v27, v27, v181
    dd 0xc9096503, 0x271f691e    ; 04ac4: v_dual_add_f32 v39, v3, v178 :: v_dual_add_f32 v30, v30, v180
    dd 0xc9096f29, 0x29357134    ; 04acc: v_dual_add_f32 v41, v41, v183 :: v_dual_add_f32 v52, v52, v184
    dd 0xc9097535, 0x35377936    ; 04ad4: v_dual_add_f32 v53, v53, v186 :: v_dual_add_f32 v54, v54, v188
    dd 0xd76d000a, 0x0202210a    ; 04adc: v_cvt_pk_bf16_f32 v10, v10, v16
    dd 0xd76d000e, 0x0202230d    ; 04ae4: v_cvt_pk_bf16_f32 v14, v13, v17
    dd 0x06777f07    ; 04aec: v_add_f32_e32 v59, v7, v191
    dd 0xd76d0003, 0x0202431c    ; 04af0: v_cvt_pk_bf16_f32 v3, v28, v33
    dd 0xd76d0007, 0x0202451d    ; 04af8: v_cvt_pk_bf16_f32 v7, v29, v34
    dd 0xbe8200ff, 0xffff0000    ; 04b00: s_mov_b32 s2, 0xffff0000
    dd 0xbf8704a9    ; 04b08: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x00060002, 0x43400645    ; 04b0c: v_dual_lshlrev_b32 v69, 16, v6 :: v_dual_bitop2_b32 v67, s2, v6 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 04b18: s_mov_b32 s2, 0xffff0000
    dd 0xcf452090, 0x00020002, 0x42400244    ; 04b20: v_dual_lshlrev_b32 v68, 16, v2 :: v_dual_bitop2_b32 v66, s2, v2 bitop3:0x40
    dd 0xc9097304, 0x38397705    ; 04b2c: v_dual_add_f32 v56, v4, v185 :: v_dual_add_f32 v57, v5, v187
    dd 0xd76d000b, 0x02024720    ; 04b34: v_cvt_pk_bf16_f32 v11, v32, v35
    dd 0xd76d000f, 0x02024b24    ; 04b3c: v_cvt_pk_bf16_f32 v15, v36, v37
    dd 0xd76d0004, 0x02024f26    ; 04b44: v_cvt_pk_bf16_f32 v4, v38, v39
    dd 0xd76d0008, 0x02023d1a    ; 04b4c: v_cvt_pk_bf16_f32 v8, v26, v30
    dd 0xd76d0010, 0x02025337    ; 04b54: v_cvt_pk_bf16_f32 v16, v55, v41
    dd 0xd76d000d, 0x02027536    ; 04b5c: v_cvt_pk_bf16_f32 v13, v54, v58
    dd 0x364e1cff, 0xffff0000    ; 04b64: v_and_b32_e32 v39, 0xffff0000, v14
    dd 0xbe8200ff, 0xffff0000    ; 04b6c: s_mov_b32 s2, 0xffff0000
    dd 0xbf8704a9    ; 04b74: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x000a0002, 0x26400a36    ; 04b78: v_dual_lshlrev_b32 v54, 16, v10 :: v_dual_bitop2_b32 v38, s2, v10 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 04b84: s_mov_b32 s2, 0xffff0000
    dd 0xcf452090, 0x000e0002, 0x41400737    ; 04b8c: v_dual_lshlrev_b32 v55, 16, v14 :: v_dual_bitop2_b32 v65, s2, v7 bitop3:0x40
    dd 0x307a0e90    ; 04b98: v_lshlrev_b32_e32 v61, 16, v7
    dd 0xbe8200ff, 0xffff0000    ; 04b9c: s_mov_b32 s2, 0xffff0000
    dd 0xbf870009    ; 04ba4: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf452090, 0x00030002, 0x4040033c    ; 04ba8: v_dual_lshlrev_b32 v60, 16, v3 :: v_dual_bitop2_b32 v64, s2, v3 bitop3:0x40
    dd 0xbfc00000    ; 04bb4: s_wait_loadcnt 0x0
    dd 0xcc28401c, 0x1a028530    ; 04bb8: v_pk_mul_f32 v[28:29], v[48:49], v[66:67]
    dd 0xcc284048, 0x1a028930    ; 04bc0: v_pk_mul_f32 v[72:73], v[48:49], v[68:69]
    dd 0xd76d000c, 0x02023f1b    ; 04bc8: v_cvt_pk_bf16_f32 v12, v27, v31
    dd 0xd76d0005, 0x02027134    ; 04bd0: v_cvt_pk_bf16_f32 v5, v52, v56
    dd 0xd76d0009, 0x02027335    ; 04bd8: v_cvt_pk_bf16_f32 v9, v53, v57
    dd 0x366a1eff, 0xffff0000    ; 04be0: v_and_b32_e32 v53, 0xffff0000, v15
    dd 0x366816ff, 0xffff0000    ; 04be8: v_and_b32_e32 v52, 0xffff0000, v11
    dd 0xbe8200ff, 0xffff0000    ; 04bf0: s_mov_b32 s2, 0xffff0000
    dd 0xbf8704a9    ; 04bf8: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x00080002, 0x3940083f    ; 04bfc: v_dual_lshlrev_b32 v63, 16, v8 :: v_dual_bitop2_b32 v57, s2, v8 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 04c08: s_mov_b32 s2, 0xffff0000
    dd 0xcf452090, 0x00040002, 0x3840043e    ; 04c10: v_dual_lshlrev_b32 v62, 16, v4 :: v_dual_bitop2_b32 v56, s2, v4 bitop3:0x40
    dd 0xcc28401a, 0x1a024d32    ; 04c1c: v_pk_mul_f32 v[26:27], v[50:51], v[38:39]
    dd 0xcc284046, 0x1a026d32    ; 04c24: v_pk_mul_f32 v[70:71], v[50:51], v[54:55]
    dd 0xcc28404e, 0x1a028130    ; 04c2c: v_pk_mul_f32 v[78:79], v[48:49], v[64:65]
    dd 0x06b49348    ; 04c34: v_add_f32_e32 v90, v72, v73
    dd 0x06963b1c    ; 04c38: v_add_f32_e32 v75, v28, v29
    dd 0xd76d0011, 0x02027728    ; 04c3c: v_cvt_pk_bf16_f32 v17, v40, v59
    dd 0xbe8200ff, 0xffff0000    ; 04c44: s_mov_b32 s2, 0xffff0000
    dd 0xbf8704a9    ; 04c4c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x000f0002, 0x1f401029    ; 04c50: v_dual_lshlrev_b32 v41, 16, v15 :: v_dual_bitop2_b32 v31, s2, v16 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 04c5c: s_mov_b32 s2, 0xffff0000
    dd 0xcf452090, 0x000b0002, 0x20400d28    ; 04c64: v_dual_lshlrev_b32 v40, 16, v11 :: v_dual_bitop2_b32 v32, s2, v13 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 04c70: s_mov_b32 s2, 0xffff0000
    dd 0xbf8704b9    ; 04c78: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf11214e, 0x004f0002, 0x2540094e    ; 04c7c: v_dual_add_f32 v78, v78, v79 :: v_dual_bitop2_b32 v37, s2, v9 bitop3:0x40
    dd 0x30761290    ; 04c88: v_lshlrev_b32_e32 v59, 16, v9
    dd 0xbe8200ff, 0xffff0000    ; 04c8c: s_mov_b32 s2, 0xffff0000
    dd 0xcf452090, 0x00050002, 0x2440053a    ; 04c94: v_dual_lshlrev_b32 v58, 16, v5 :: v_dual_bitop2_b32 v36, s2, v5 bitop3:0x40
    dd 0xcc28404c, 0x1a026932    ; 04ca0: v_pk_mul_f32 v[76:77], v[50:51], v[52:53]
    dd 0xcc284052, 0x1a027930    ; 04ca8: v_pk_mul_f32 v[82:83], v[48:49], v[60:61]
    dd 0xcc284056, 0x1a027130    ; 04cb0: v_pk_mul_f32 v[86:87], v[48:49], v[56:57]
    dd 0x068c8d5a    ; 04cb8: v_add_f32_e32 v70, v90, v70
    dd 0xbe8200ff, 0xffff0000    ; 04cbc: s_mov_b32 s2, 0xffff0000
    dd 0xbf8704b9    ; 04cc4: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf11214b, 0x001a0002, 0x1e400c1a    ; 04cc8: v_dual_add_f32 v26, v75, v26 :: v_dual_bitop2_b32 v30, s2, v12 bitop3:0x40
    dd 0x30441890    ; 04cd4: v_lshlrev_b32_e32 v34, 16, v12
    dd 0xbe8200ff, 0xffff0000    ; 04cd8: s_mov_b32 s2, 0xffff0000
    dd 0xcf452090, 0x00100002, 0x21401123    ; 04ce0: v_dual_lshlrev_b32 v35, 16, v16 :: v_dual_bitop2_b32 v33, s2, v17 bitop3:0x40
    dd 0xcc284050, 0x1a025132    ; 04cec: v_pk_mul_f32 v[80:81], v[50:51], v[40:41]
    dd 0xcc28401c, 0x1a027d30    ; 04cf4: v_pk_mul_f32 v[28:29], v[48:49], v[62:63]
    dd 0xcc284048, 0x1a024930    ; 04cfc: v_pk_mul_f32 v[72:73], v[48:49], v[36:37]
    dd 0x0696994e    ; 04d04: v_add_f32_e32 v75, v78, v76
    dd 0x0698a752    ; 04d08: v_add_f32_e32 v76, v82, v83
    dd 0x069caf56    ; 04d0c: v_add_f32_e32 v78, v86, v87
    dd 0x069e371a    ; 04d10: v_add_f32_e32 v79, v26, v27
    dd 0xcf104146, 0x00470148, 0x48004952    ; 04d14: v_dual_add_f32 v82, v70, v71 :: v_dual_add_f32 v72, v72, v73
    dd 0x308e2290    ; 04d20: v_lshlrev_b32_e32 v71, 16, v17
    dd 0x308c1a90    ; 04d24: v_lshlrev_b32_e32 v70, 16, v13
    dd 0xcc28401a, 0x1a027530    ; 04d28: v_pk_mul_f32 v[26:27], v[48:49], v[58:59]
    dd 0xcc284054, 0x1a023d32    ; 04d30: v_pk_mul_f32 v[84:85], v[50:51], v[30:31]
    dd 0xcc284058, 0x1a024532    ; 04d38: v_pk_mul_f32 v[88:89], v[50:51], v[34:35]
    dd 0x06969b4b    ; 04d40: v_add_f32_e32 v75, v75, v77
    dd 0x069a3b1c    ; 04d44: v_add_f32_e32 v77, v28, v29
    dd 0xcc28401c, 0x1a024132    ; 04d48: v_pk_mul_f32 v[28:29], v[50:51], v[32:33]
    dd 0xcc284030, 0x1a028d32    ; 04d50: v_pk_mul_f32 v[48:49], v[50:51], v[70:71]
    dd 0xc908371a, 0x1a1aa14c    ; 04d58: v_dual_add_f32 v26, v26, v27 :: v_dual_add_f32 v27, v76, v80
    dd 0xbf870231    ; 04d60: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_4)
    dd 0xc908a94e, 0x321aa31b    ; 04d64: v_dual_add_f32 v50, v78, v84 :: v_dual_add_f32 v27, v27, v81
    dd 0x0666b14d    ; 04d6c: v_add_f32_e32 v51, v77, v88
    dd 0x06383948    ; 04d70: v_add_f32_e32 v28, v72, v28
    dd 0x0634611a    ; 04d74: v_add_f32_e32 v26, v26, v48
    dd 0xbf870004    ; 04d78: s_delay_alu instid0(VALU_DEP_4)
    dd 0x0660ab32    ; 04d7c: v_add_f32_e32 v48, v50, v85
    dd 0xd76d001b, 0x0202971b    ; 04d80: v_cvt_pk_bf16_f32 v27, v27, v75
    dd 0x0664b333    ; 04d88: v_add_f32_e32 v50, v51, v89
    dd 0x063a3b1c    ; 04d8c: v_add_f32_e32 v29, v28, v29
    dd 0x0662631a    ; 04d90: v_add_f32_e32 v49, v26, v49
    dd 0xd76d001a, 0x02029f52    ; 04d94: v_cvt_pk_bf16_f32 v26, v82, v79
    dd 0xbf870194    ; 04d9c: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd76d001c, 0x02026132    ; 04da0: v_cvt_pk_bf16_f32 v28, v50, v48
    dd 0xd76d001d, 0x02023b31    ; 04da8: v_cvt_pk_bf16_f32 v29, v49, v29
    dd 0xbfa30017    ; 04db0: s_cbranch_vccz 23
    dd 0xa9840e10    ; 04db4: s_add_nc_u64 s[4:5], s[16:17], s[14:15]
    dd 0xbf8704a9    ; 04db8: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x50612404    ; 04dbc: v_add_nc_u64_e32 v[48:49], s[4:5], v[146:147]
    dd 0xa9841438    ; 04dc0: s_add_nc_u64 s[4:5], s[56:57], s[20:21]
    dd 0x50652404    ; 04dc4: v_add_nc_u64_e32 v[50:51], s[4:5], v[146:147]
    dd 0xbf881f9f    ; 04dc8: s_wait_alu depctr_va_vdst(1)
    dd 0xbf850003    ; 04dcc: s_clause 0x3
    dd 0xee07407c, 0x01000000, 0x00000030    ; 04dd0: global_store_b128 v[48:49], v[2:5], off
    dd 0xee07407c, 0x03000000, 0x00280030    ; 04ddc: global_store_b128 v[48:49], v[6:9], off offset:10240
    dd 0xee07407c, 0x05000000, 0x00500030    ; 04de8: global_store_b128 v[48:49], v[10:13], off offset:20480
    dd 0xee07407c, 0x07000000, 0x00780030    ; 04df4: global_store_b128 v[48:49], v[14:17], off offset:30720
    dd 0xbf880f9f    ; 04e00: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x0d000000, 0x00000032    ; 04e04: global_store_b128 v[50:51], v[26:29], off
    dd 0xbfc50001    ; 04e10: s_wait_xcnt 0x1
    dd 0xbf88ff87    ; 04e14: s_wait_alu depctr_vm_vsrc(1)
    dd 0xc8c68542, 0x30308944    ; 04e18: v_dual_mul_f32 v48, v66, v66 :: v_dual_mul_f32 v49, v68, v68
    dd 0xbfc50000    ; 04e20: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 04e24: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf0c3145, 0x00450127, 0x27002733    ; 04e28: v_dual_mul_f32 v51, v69, v69 :: v_dual_mul_f32 v39, v39, v39
    dd 0xcf0c3143, 0x00430126, 0x26002632    ; 04e34: v_dual_mul_f32 v50, v67, v67 :: v_dual_mul_f32 v38, v38, v38
    dd 0xc9066330, 0x30306d36    ; 04e40: v_dual_add_f32 v48, v48, v49 :: v_dual_mul_f32 v49, v54, v54
    dd 0xc8c66f37, 0x36368140    ; 04e48: v_dual_mul_f32 v54, v55, v55 :: v_dual_mul_f32 v55, v64, v64
    dd 0x1078793c    ; 04e50: v_mul_f32_e32 v60, v60, v60
    dd 0xbf8701b3    ; 04e54: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(VALU_DEP_3)
    dd 0xc9066730, 0x30328341    ; 04e58: v_dual_add_f32 v48, v48, v51 :: v_dual_mul_f32 v51, v65, v65
    dd 0x10505128    ; 04e60: v_mul_f32_e32 v40, v40, v40
    dd 0xc8c67138, 0x38285329    ; 04e64: v_dual_mul_f32 v56, v56, v56 :: v_dual_mul_f32 v41, v41, v41
    dd 0xcf103132, 0x0030013d, 0x32003d30    ; 04e6c: v_dual_add_f32 v48, v50, v48 :: v_dual_mul_f32 v50, v61, v61
    dd 0x10484924    ; 04e78: v_mul_f32_e32 v36, v36, v36
    dd 0xc8c66934, 0x34346b35    ; 04e7c: v_dual_mul_f32 v52, v52, v52 :: v_dual_mul_f32 v53, v53, v53
    dd 0xbf870123    ; 04e84: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xc9086330, 0x30367937    ; 04e88: v_dual_add_f32 v48, v48, v49 :: v_dual_add_f32 v55, v55, v60
    dd 0xcf0c3139, 0x0039013e, 0x39003e31    ; 04e90: v_dual_mul_f32 v49, v57, v57 :: v_dual_mul_f32 v57, v62, v62
    dd 0xcf0c413f, 0x003f0126, 0x2600303c    ; 04e9c: v_dual_mul_f32 v60, v63, v63 :: v_dual_add_f32 v38, v38, v48
    dd 0x1060753a    ; 04ea8: v_mul_f32_e32 v48, v58, v58
    dd 0xbf870193    ; 04eac: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xc9086537, 0x32367338    ; 04eb0: v_dual_add_f32 v50, v55, v50 :: v_dual_add_f32 v55, v56, v57
    dd 0xc8c84b25, 0x25266d26    ; 04eb8: v_dual_mul_f32 v37, v37, v37 :: v_dual_add_f32 v38, v38, v54
    dd 0xbf870193    ; 04ec0: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf0c413b, 0x003b0124, 0x24003036    ; 04ec4: v_dual_mul_f32 v54, v59, v59 :: v_dual_add_f32 v36, v36, v48
    dd 0x06606533    ; 04ed0: v_add_f32_e32 v48, v51, v50
    dd 0xbf870214    ; 04ed4: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x06647937    ; 04ed8: v_add_f32_e32 v50, v55, v60
    dd 0xcf103127, 0x00260120, 0x20002026    ; 04edc: v_dual_add_f32 v38, v39, v38 :: v_dual_mul_f32 v32, v32, v32
    dd 0xbf870214    ; 04ee8: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x06486d24    ; 04eec: v_add_f32_e32 v36, v36, v54
    dd 0xc9065130, 0x27224522    ; 04ef0: v_dual_add_f32 v39, v48, v40 :: v_dual_mul_f32 v34, v34, v34
    dd 0xbf870194    ; 04ef8: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x06506531    ; 04efc: v_add_f32_e32 v40, v49, v50
    dd 0xcf0c4146, 0x00460125, 0x24002430    ; 04f00: v_dual_mul_f32 v48, v70, v70 :: v_dual_add_f32 v36, v37, v36
    dd 0xbf870193    ; 04f0c: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xc9064f34, 0x251e3d1e    ; 04f10: v_dual_add_f32 v37, v52, v39 :: v_dual_mul_f32 v30, v30, v30
    dd 0xc9064528, 0x22224723    ; 04f18: v_dual_add_f32 v34, v40, v34 :: v_dual_mul_f32 v35, v35, v35
    dd 0xbf8701a2    ; 04f20: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xc9086124, 0x24245325    ; 04f24: v_dual_add_f32 v36, v36, v48 :: v_dual_add_f32 v37, v37, v41
    dd 0xcf0c311f, 0x001f0121, 0x2100211f    ; 04f2c: v_dual_mul_f32 v31, v31, v31 :: v_dual_mul_f32 v33, v33, v33
    dd 0xcf10311e, 0x00220147, 0x2200471e    ; 04f38: v_dual_add_f32 v30, v30, v34 :: v_dual_mul_f32 v34, v71, v71
    dd 0xbf8701a3    ; 04f44: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xcf104120, 0x00240135, 0x24002520    ; 04f48: v_dual_add_f32 v32, v32, v36 :: v_dual_add_f32 v36, v53, v37
    dd 0x7e4e0326    ; 04f54: v_mov_b32_e32 v39, v38
    dd 0x063c471e    ; 04f58: v_add_f32_e32 v30, v30, v35
    dd 0xcc3d0025, 0x9a02351a    ; 04f5c: v_fma_mix_f32_bf16 v37, v26, v26, neg(0) op_sel_hi:[1,1,0]
    dd 0xbf870194    ; 04f64: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf108120, 0x00220126, 0x22000020    ; 04f68: v_dual_add_f32 v32, v32, v34 :: v_dual_mov_b32 v34, v38
    dd 0xca080124, 0x291e3d1f    ; 04f74: v_dual_mov_b32 v41, v36 :: v_dual_add_f32 v30, v31, v30
    dd 0xbf870192    ; 04f7c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xca080124, 0x1f204121    ; 04f80: v_dual_mov_b32 v31, v36 :: v_dual_add_f32 v32, v33, v32
    dd 0x7e4402e9, 0x00000022    ; 04f88: v_mov_b32_dpp v34, v34 dpp8:[0,0,0,0,0,0,0,0]
    dd 0xcc3d1828, 0x9a02351a    ; 04f90: v_fma_mix_f32_bf16 v40, v26, v26, neg(0) op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xbf870214    ; 04f98: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x7e42031e    ; 04f9c: v_mov_b32_e32 v33, v30
    dd 0x7e3e02e9, 0x0000001f    ; 04fa0: v_mov_b32_dpp v31, v31 dpp8:[0,0,0,0,0,0,0,0]
    dd 0xbf870224    ; 04fa8: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0xca080120, 0x23224480    ; 04fac: v_dual_mov_b32 v35, v32 :: v_dual_add_f32 v34, 0, v34
    dd 0x7e4e02e9, 0x24924927    ; 04fb4: v_mov_b32_dpp v39, v39 dpp8:[1,1,1,1,1,1,1,1]
    dd 0x7e4202e9, 0x00000021    ; 04fbc: v_mov_b32_dpp v33, v33 dpp8:[0,0,0,0,0,0,0,0]
    dd 0xbf870214    ; 04fc4: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x063e3e80    ; 04fc8: v_add_f32_e32 v31, 0, v31
    dd 0x7e4602e9, 0x00000023    ; 04fcc: v_mov_b32_dpp v35, v35 dpp8:[0,0,0,0,0,0,0,0]
    dd 0x7e5202e9, 0x24924929    ; 04fd4: v_mov_b32_dpp v41, v41 dpp8:[1,1,1,1,1,1,1,1]
    dd 0xcc3d1830, 0x9a02371b    ; 04fdc: v_fma_mix_f32_bf16 v48, v27, v27, neg(0) op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0x06424322    ; 04fe4: v_add_f32_e32 v33, v34, v33
    dd 0xbf8701a4    ; 04fe8: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xca08011e, 0x221e471f    ; 04fec: v_dual_mov_b32 v34, v30 :: v_dual_add_f32 v31, v31, v35
    dd 0xcf204120, 0x00000125, 0x25002823    ; 04ff4: v_dual_mov_b32 v35, v32 :: v_dual_add_f32 v37, v37, v40
    dd 0xcf108121, 0x00270126, 0x27000021    ; 05000: v_dual_add_f32 v33, v33, v39 :: v_dual_mov_b32 v39, v38
    dd 0xbf870213    ; 0500c: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x7e4402e9, 0x24924922    ; 05010: v_mov_b32_dpp v34, v34 dpp8:[1,1,1,1,1,1,1,1]
    dd 0x063e531f    ; 05018: v_add_f32_e32 v31, v31, v41
    dd 0xbf870244    ; 0501c: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_3) | instid1(VALU_DEP_4)
    dd 0x7e4602e9, 0x24924923    ; 05020: v_mov_b32_dpp v35, v35 dpp8:[1,1,1,1,1,1,1,1]
    dd 0x7e520324    ; 05028: v_mov_b32_e32 v41, v36
    dd 0x7e4e02e9, 0x49249227    ; 0502c: v_mov_b32_dpp v39, v39 dpp8:[2,2,2,2,2,2,2,2]
    dd 0xc9104521, 0x2122011e    ; 05034: v_dual_add_f32 v33, v33, v34 :: v_dual_mov_b32 v34, v30
    dd 0x063e471f    ; 0503c: v_add_f32_e32 v31, v31, v35
    dd 0xbf870194    ; 05040: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x7e5202e9, 0x49249229    ; 05044: v_mov_b32_dpp v41, v41 dpp8:[2,2,2,2,2,2,2,2]
    dd 0xcf204120, 0x00000121, 0x21002723    ; 0504c: v_dual_mov_b32 v35, v32 :: v_dual_add_f32 v33, v33, v39
    dd 0xcc3d0028, 0x9a02371b    ; 05058: v_fma_mix_f32_bf16 v40, v27, v27, neg(0) op_sel_hi:[1,1,0]
    dd 0x7e4402e9, 0x49249222    ; 05060: v_mov_b32_dpp v34, v34 dpp8:[2,2,2,2,2,2,2,2]
    dd 0xbf870214    ; 05068: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xcf10811f, 0x00290126, 0x2700001f    ; 0506c: v_dual_add_f32 v31, v31, v41 :: v_dual_mov_b32 v39, v38
    dd 0x7e4602e9, 0x49249223    ; 05078: v_mov_b32_dpp v35, v35 dpp8:[2,2,2,2,2,2,2,2]
    dd 0x7e520324    ; 05080: v_mov_b32_e32 v41, v36
    dd 0xbf870214    ; 05084: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xc9086128, 0x28204521    ; 05088: v_dual_add_f32 v40, v40, v48 :: v_dual_add_f32 v33, v33, v34
    dd 0x7e4e02e9, 0x6db6db27    ; 05090: v_mov_b32_dpp v39, v39 dpp8:[3,3,3,3,3,3,3,3]
    dd 0xbf870234    ; 05098: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_2) | instid1(VALU_DEP_4)
    dd 0xc910471f, 0x1f22011e    ; 0509c: v_dual_add_f32 v31, v31, v35 :: v_dual_mov_b32 v34, v30
    dd 0x7e460320    ; 050a4: v_mov_b32_e32 v35, v32
    dd 0x7e5202e9, 0x6db6db29    ; 050a8: v_mov_b32_dpp v41, v41 dpp8:[3,3,3,3,3,3,3,3]
    dd 0xcf108121, 0x00270126, 0x27000021    ; 050b0: v_dual_add_f32 v33, v33, v39 :: v_dual_mov_b32 v39, v38
    dd 0x7e620324    ; 050bc: v_mov_b32_e32 v49, v36
    dd 0x7e4402e9, 0x6db6db22    ; 050c0: v_mov_b32_dpp v34, v34 dpp8:[3,3,3,3,3,3,3,3]
    dd 0xbf870004    ; 050c8: s_delay_alu instid0(VALU_DEP_4)
    dd 0x063e531f    ; 050cc: v_add_f32_e32 v31, v31, v41
    dd 0x7e4602e9, 0x6db6db23    ; 050d0: v_mov_b32_dpp v35, v35 dpp8:[3,3,3,3,3,3,3,3]
    dd 0xcc3d0030, 0x9a02391c    ; 050d8: v_fma_mix_f32_bf16 v48, v28, v28, neg(0) op_sel_hi:[1,1,0]
    dd 0xcc3d1829, 0x9a02391c    ; 050e0: v_fma_mix_f32_bf16 v41, v28, v28, neg(0) op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0x06424521    ; 050e8: v_add_f32_e32 v33, v33, v34
    dd 0x7e4e02e9, 0x92492427    ; 050ec: v_mov_b32_dpp v39, v39 dpp8:[4,4,4,4,4,4,4,4]
    dd 0xc910471f, 0x1f22011e    ; 050f4: v_dual_add_f32 v31, v31, v35 :: v_dual_mov_b32 v34, v30
    dd 0x7e460320    ; 050fc: v_mov_b32_e32 v35, v32
    dd 0x7e6202e9, 0x92492431    ; 05100: v_mov_b32_dpp v49, v49 dpp8:[4,4,4,4,4,4,4,4]
    dd 0xbf870214    ; 05108: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xcf104130, 0x00290121, 0x21002729    ; 0510c: v_dual_add_f32 v41, v48, v41 :: v_dual_add_f32 v33, v33, v39
    dd 0x7e4402e9, 0x92492422    ; 05118: v_mov_b32_dpp v34, v34 dpp8:[4,4,4,4,4,4,4,4]
    dd 0xbf870214    ; 05120: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x7e4602e9, 0x92492423    ; 05124: v_mov_b32_dpp v35, v35 dpp8:[4,4,4,4,4,4,4,4]
    dd 0xcf10811f, 0x00310126, 0x2700001f    ; 0512c: v_dual_add_f32 v31, v31, v49 :: v_dual_mov_b32 v39, v38
    dd 0xbf870113    ; 05138: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcf204124, 0x00000121, 0x21002231    ; 0513c: v_dual_mov_b32 v49, v36 :: v_dual_add_f32 v33, v33, v34
    dd 0xca08011e, 0x221e471f    ; 05148: v_dual_mov_b32 v34, v30 :: v_dual_add_f32 v31, v31, v35
    dd 0xbf870193    ; 05150: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x7e4e02e9, 0xb6db6d27    ; 05154: v_mov_b32_dpp v39, v39 dpp8:[5,5,5,5,5,5,5,5]
    dd 0x7e6202e9, 0xb6db6d31    ; 0515c: v_mov_b32_dpp v49, v49 dpp8:[5,5,5,5,5,5,5,5]
    dd 0x7e460320    ; 05164: v_mov_b32_e32 v35, v32
    dd 0xcc3d0030, 0x9a023b1d    ; 05168: v_fma_mix_f32_bf16 v48, v29, v29, neg(0) op_sel_hi:[1,1,0]
    dd 0xcc3d1832, 0x9a023b1d    ; 05170: v_fma_mix_f32_bf16 v50, v29, v29, neg(0) op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0x06424f21    ; 05178: v_add_f32_e32 v33, v33, v39
    dd 0x7e4402e9, 0xb6db6d22    ; 0517c: v_mov_b32_dpp v34, v34 dpp8:[5,5,5,5,5,5,5,5]
    dd 0x063e631f    ; 05184: v_add_f32_e32 v31, v31, v49
    dd 0x7e4602e9, 0xb6db6d23    ; 05188: v_mov_b32_dpp v35, v35 dpp8:[5,5,5,5,5,5,5,5]
    dd 0xc9106530, 0x27300125    ; 05190: v_dual_add_f32 v39, v48, v50 :: v_dual_mov_b32 v48, v37
    dd 0xbf870194    ; 05198: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xc9104521, 0x21220128    ; 0519c: v_dual_add_f32 v33, v33, v34 :: v_dual_mov_b32 v34, v40
    dd 0xcf10811f, 0x00230126, 0x2300001f    ; 051a4: v_dual_add_f32 v31, v31, v35 :: v_dual_mov_b32 v35, v38
    dd 0x7e620329    ; 051b0: v_mov_b32_e32 v49, v41
    dd 0xbf870214    ; 051b4: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x7e6002e9, 0x00000030    ; 051b8: v_mov_b32_dpp v48, v48 dpp8:[0,0,0,0,0,0,0,0]
    dd 0x7e4402e9, 0x00000022    ; 051c0: v_mov_b32_dpp v34, v34 dpp8:[0,0,0,0,0,0,0,0]
    dd 0x7e640327    ; 051c8: v_mov_b32_e32 v50, v39
    dd 0x7e4602e9, 0xdb6db623    ; 051cc: v_mov_b32_dpp v35, v35 dpp8:[6,6,6,6,6,6,6,6]
    dd 0x7e6202e9, 0x00000031    ; 051d4: v_mov_b32_dpp v49, v49 dpp8:[0,0,0,0,0,0,0,0]
    dd 0xbf870244    ; 051dc: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_3) | instid1(VALU_DEP_4)
    dd 0xcf104080, 0x00300080, 0x22002230    ; 051e0: v_dual_add_f32 v48, 0, v48 :: v_dual_add_f32 v34, 0, v34
    dd 0x7e660325    ; 051ec: v_mov_b32_e32 v51, v37
    dd 0x7e6402e9, 0x00000032    ; 051f0: v_mov_b32_dpp v50, v50 dpp8:[0,0,0,0,0,0,0,0]
    dd 0xcf108121, 0x00230128, 0x23000021    ; 051f8: v_dual_add_f32 v33, v33, v35 :: v_dual_mov_b32 v35, v40
    dd 0x06606330    ; 05204: v_add_f32_e32 v48, v48, v49
    dd 0xbf870214    ; 05208: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x7e6602e9, 0x24924933    ; 0520c: v_mov_b32_dpp v51, v51 dpp8:[1,1,1,1,1,1,1,1]
    dd 0xc9106522, 0x22300129    ; 05214: v_dual_add_f32 v34, v34, v50 :: v_dual_mov_b32 v49, v41
    dd 0x7e640327    ; 0521c: v_mov_b32_e32 v50, v39
    dd 0x7e4602e9, 0x24924923    ; 05220: v_mov_b32_dpp v35, v35 dpp8:[1,1,1,1,1,1,1,1]
    dd 0xbf870214    ; 05228: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xcf20411e, 0x00000130, 0x30003334    ; 0522c: v_dual_mov_b32 v52, v30 :: v_dual_add_f32 v48, v48, v51
    dd 0x7e6202e9, 0x24924931    ; 05238: v_mov_b32_dpp v49, v49 dpp8:[1,1,1,1,1,1,1,1]
    dd 0xbf870214    ; 05240: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x7e6402e9, 0x24924932    ; 05244: v_mov_b32_dpp v50, v50 dpp8:[1,1,1,1,1,1,1,1]
    dd 0xc9104722, 0x22220125    ; 0524c: v_dual_add_f32 v34, v34, v35 :: v_dual_mov_b32 v35, v37
    dd 0x7e660328    ; 05254: v_mov_b32_e32 v51, v40
    dd 0x7e6802e9, 0xdb6db634    ; 05258: v_mov_b32_dpp v52, v52 dpp8:[6,6,6,6,6,6,6,6]
    dd 0xc9106330, 0x30300129    ; 05260: v_dual_add_f32 v48, v48, v49 :: v_dual_mov_b32 v49, v41
    dd 0xbf870254    ; 05268: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_4) | instid1(VALU_DEP_4)
    dd 0x06446522    ; 0526c: v_add_f32_e32 v34, v34, v50
    dd 0x7e4602e9, 0x49249223    ; 05270: v_mov_b32_dpp v35, v35 dpp8:[2,2,2,2,2,2,2,2]
    dd 0x7e6602e9, 0x49249233    ; 05278: v_mov_b32_dpp v51, v51 dpp8:[2,2,2,2,2,2,2,2]
    dd 0xca080127, 0x32206921    ; 05280: v_dual_mov_b32 v50, v39 :: v_dual_add_f32 v33, v33, v52
    dd 0x7e6202e9, 0x49249231    ; 05288: v_mov_b32_dpp v49, v49 dpp8:[2,2,2,2,2,2,2,2]
    dd 0xc9104730, 0x23300125    ; 05290: v_dual_add_f32 v35, v48, v35 :: v_dual_mov_b32 v48, v37
    dd 0xbf870214    ; 05298: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xc9106722, 0x22320124    ; 0529c: v_dual_add_f32 v34, v34, v51 :: v_dual_mov_b32 v51, v36
    dd 0x7e6402e9, 0x49249232    ; 052a4: v_mov_b32_dpp v50, v50 dpp8:[2,2,2,2,2,2,2,2]
    dd 0xbf870213    ; 052ac: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xca080128, 0x34226323    ; 052b0: v_dual_mov_b32 v52, v40 :: v_dual_add_f32 v35, v35, v49
    dd 0x7e6002e9, 0x6db6db30    ; 052b8: v_mov_b32_dpp v48, v48 dpp8:[3,3,3,3,3,3,3,3]
    dd 0xbf870193    ; 052c0: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xca080129, 0x31226522    ; 052c4: v_dual_mov_b32 v49, v41 :: v_dual_add_f32 v34, v34, v50
    dd 0x7e6802e9, 0x6db6db34    ; 052cc: v_mov_b32_dpp v52, v52 dpp8:[3,3,3,3,3,3,3,3]
    dd 0x7e640327    ; 052d4: v_mov_b32_e32 v50, v39
    dd 0x7e6602e9, 0xdb6db633    ; 052d8: v_mov_b32_dpp v51, v51 dpp8:[6,6,6,6,6,6,6,6]
    dd 0xc9106123, 0x23300125    ; 052e0: v_dual_add_f32 v35, v35, v48 :: v_dual_mov_b32 v48, v37
    dd 0x7e6202e9, 0x6db6db31    ; 052e8: v_mov_b32_dpp v49, v49 dpp8:[3,3,3,3,3,3,3,3]
    dd 0x06446922    ; 052f0: v_add_f32_e32 v34, v34, v52
    dd 0x7e6402e9, 0x6db6db32    ; 052f4: v_mov_b32_dpp v50, v50 dpp8:[3,3,3,3,3,3,3,3]
    dd 0xcf10811f, 0x00330128, 0x3300001f    ; 052fc: v_dual_add_f32 v31, v31, v51 :: v_dual_mov_b32 v51, v40
    dd 0xbf870224    ; 05308: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0x06466323    ; 0530c: v_add_f32_e32 v35, v35, v49
    dd 0x7e6002e9, 0x92492430    ; 05310: v_mov_b32_dpp v48, v48 dpp8:[4,4,4,4,4,4,4,4]
    dd 0xc9106522, 0x22300129    ; 05318: v_dual_add_f32 v34, v34, v50 :: v_dual_mov_b32 v49, v41
    dd 0x7e640327    ; 05320: v_mov_b32_e32 v50, v39
    dd 0x7e6602e9, 0x92492433    ; 05324: v_mov_b32_dpp v51, v51 dpp8:[4,4,4,4,4,4,4,4]
    dd 0xbf870214    ; 0532c: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xca080120, 0x34226123    ; 05330: v_dual_mov_b32 v52, v32 :: v_dual_add_f32 v35, v35, v48
    dd 0x7e6202e9, 0x92492431    ; 05338: v_mov_b32_dpp v49, v49 dpp8:[4,4,4,4,4,4,4,4]
    dd 0xbf870214    ; 05340: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x7e6402e9, 0x92492432    ; 05344: v_mov_b32_dpp v50, v50 dpp8:[4,4,4,4,4,4,4,4]
    dd 0xcf108122, 0x00330125, 0x30000022    ; 0534c: v_dual_add_f32 v34, v34, v51 :: v_dual_mov_b32 v48, v37
    dd 0xbf8701a3    ; 05358: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xcf204128, 0x00000123, 0x23003133    ; 0535c: v_dual_mov_b32 v51, v40 :: v_dual_add_f32 v35, v35, v49
    dd 0x7e6802e9, 0xdb6db634    ; 05368: v_mov_b32_dpp v52, v52 dpp8:[6,6,6,6,6,6,6,6]
    dd 0xc9106522, 0x22300129    ; 05370: v_dual_add_f32 v34, v34, v50 :: v_dual_mov_b32 v49, v41
    dd 0xbf870214    ; 05378: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x7e6002e9, 0xb6db6d30    ; 0537c: v_mov_b32_dpp v48, v48 dpp8:[5,5,5,5,5,5,5,5]
    dd 0x7e6602e9, 0xb6db6d33    ; 05384: v_mov_b32_dpp v51, v51 dpp8:[5,5,5,5,5,5,5,5]
    dd 0x7e640327    ; 0538c: v_mov_b32_e32 v50, v39
    dd 0x063e691f    ; 05390: v_add_f32_e32 v31, v31, v52
    dd 0x7e6202e9, 0xb6db6d31    ; 05394: v_mov_b32_dpp v49, v49 dpp8:[5,5,5,5,5,5,5,5]
    dd 0xbf870214    ; 0539c: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xc9086123, 0x23226722    ; 053a0: v_dual_add_f32 v35, v35, v48 :: v_dual_add_f32 v34, v34, v51
    dd 0x7e6402e9, 0xb6db6d32    ; 053a8: v_mov_b32_dpp v50, v50 dpp8:[5,5,5,5,5,5,5,5]
    dd 0xca100125, 0x30320128    ; 053b0: v_dual_mov_b32 v48, v37 :: v_dual_mov_b32 v51, v40
    dd 0x7e4c02e9, 0xffffff26    ; 053b8: v_mov_b32_dpp v38, v38 dpp8:[7,7,7,7,7,7,7,7]
    dd 0xbf870193    ; 053c0: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xc9086323, 0x23226522    ; 053c4: v_dual_add_f32 v35, v35, v49 :: v_dual_add_f32 v34, v34, v50
    dd 0x7e6002e9, 0xdb6db630    ; 053cc: v_mov_b32_dpp v48, v48 dpp8:[6,6,6,6,6,6,6,6]
    dd 0xca100129, 0x31320127    ; 053d4: v_dual_mov_b32 v49, v41 :: v_dual_mov_b32 v50, v39
    dd 0x7e6602e9, 0xdb6db633    ; 053dc: v_mov_b32_dpp v51, v51 dpp8:[6,6,6,6,6,6,6,6]
    dd 0xbf870193    ; 053e4: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf104121, 0x00260123, 0x23003021    ; 053e8: v_dual_add_f32 v33, v33, v38 :: v_dual_add_f32 v35, v35, v48
    dd 0x7e6202e9, 0xdb6db631    ; 053f4: v_mov_b32_dpp v49, v49 dpp8:[6,6,6,6,6,6,6,6]
    dd 0xbf870214    ; 053fc: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x7e6402e9, 0xdb6db632    ; 05400: v_mov_b32_dpp v50, v50 dpp8:[6,6,6,6,6,6,6,6]
    dd 0x06446722    ; 05408: v_add_f32_e32 v34, v34, v51
    dd 0x7e4802e9, 0xffffff24    ; 0540c: v_mov_b32_dpp v36, v36 dpp8:[7,7,7,7,7,7,7,7]
    dd 0x7e4a02e9, 0xffffff25    ; 05414: v_mov_b32_dpp v37, v37 dpp8:[7,7,7,7,7,7,7,7]
    dd 0x06466323    ; 0541c: v_add_f32_e32 v35, v35, v49
    dd 0x7e5002e9, 0xffffff28    ; 05420: v_mov_b32_dpp v40, v40 dpp8:[7,7,7,7,7,7,7,7]
    dd 0xbf8701b4    ; 05428: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_2) | instid1(VALU_DEP_3)
    dd 0xc9086522, 0x221e491f    ; 0542c: v_dual_add_f32 v34, v34, v50 :: v_dual_add_f32 v31, v31, v36
    dd 0x7e3c02e9, 0xffffff1e    ; 05434: v_mov_b32_dpp v30, v30 dpp8:[7,7,7,7,7,7,7,7]
    dd 0x7e4002e9, 0xffffff20    ; 0543c: v_mov_b32_dpp v32, v32 dpp8:[7,7,7,7,7,7,7,7]
    dd 0xc9084b23, 0x23225122    ; 05444: v_dual_add_f32 v35, v35, v37 :: v_dual_add_f32 v34, v34, v40
    dd 0x7e5202e9, 0xffffff29    ; 0544c: v_mov_b32_dpp v41, v41 dpp8:[7,7,7,7,7,7,7,7]
    dd 0x7e4e02e9, 0xffffff27    ; 05454: v_mov_b32_dpp v39, v39 dpp8:[7,7,7,7,7,7,7,7]
    dd 0xbf870004    ; 0545c: s_delay_alu instid0(VALU_DEP_4)
    dd 0xc9083d21, 0x1e1e411f    ; 05460: v_dual_add_f32 v30, v33, v30 :: v_dual_add_f32 v31, v31, v32
    dd 0xbf88ef9f    ; 05468: s_wait_alu depctr_va_vdst(14)
    dd 0xdb7c7860, 0x00000294    ; 0546c: ds_store_b128 v148, v[2:5] offset:30816
    dd 0xdb7c7a60, 0x00000694    ; 05474: ds_store_b128 v148, v[6:9] offset:31328
    dd 0xdb7c7c60, 0x00000a94    ; 0547c: ds_store_b128 v148, v[10:13] offset:31840
    dd 0xdb7c7860, 0x00000e95    ; 05484: ds_store_b128 v149, v[14:17] offset:30816
    dd 0xc9085323, 0x20204f22    ; 0548c: v_dual_add_f32 v32, v35, v41 :: v_dual_add_f32 v33, v34, v39
    dd 0xbf8700d1    ; 05494: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_4) | instid1(VALU_DEP_1)
    dd 0xc9083f1e, 0x1f1e4320    ; 05498: v_dual_add_f32 v31, v30, v31 :: v_dual_add_f32 v30, v32, v33
    dd 0xbf880f9f    ; 054a0: s_wait_alu depctr_va_vdst(0)
    dd 0xbf88ff8f    ; 054a4: s_wait_alu depctr_vm_vsrc(3)
    dd 0x36040087    ; 054a8: v_and_b32_e32 v2, 7, v0
    dd 0x7c9a0480    ; 054ac: v_cmp_ne_u32_e32 vcc_lo, 0, v2
    dd 0xbe84206a    ; 054b0: s_and_saveexec_b32 s4, vcc_lo
    dd 0xbfa5000a    ; 054b4: s_cbranch_execz 10
    dd 0xbe85007e    ; 054b8: s_mov_b32 s5, exec_lo
    dd 0x7d9a0481    ; 054bc: v_cmpx_ne_u32_e32 1, v2
    dd 0xd44a0002, 0x02020482    ; 054c0: v_cmp_eq_u32_e64 s2, 2, v2
    dd 0xbf870001    ; 054c8: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd501004a, 0x000a5f1f    ; 054cc: v_cndmask_b32_e64 v74, v31, v47, s2
    dd 0x8c7e057e    ; 054d4: s_or_b32 exec_lo, exec_lo, s5
    dd 0xbf870001    ; 054d8: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7eec034a    ; 054dc: v_mov_b32_e32 v118, v74
    dd 0x8c7e047e    ; 054e0: s_or_b32 exec_lo, exec_lo, s4
    dd 0xbe82206a    ; 054e4: s_and_saveexec_b32 s2, vcc_lo
    dd 0xbfa50007    ; 054e8: s_cbranch_execz 7
    dd 0xbe84007e    ; 054ec: s_mov_b32 s4, exec_lo
    dd 0x7d9a0481    ; 054f0: v_cmpx_ne_u32_e32 1, v2
    dd 0x7c940482    ; 054f4: v_cmp_eq_u32_e32 vcc_lo, 2, v2
    dd 0x02025d1e    ; 054f8: v_cndmask_b32_e32 v1, v30, v46, vcc_lo
    dd 0x8c7e047e    ; 054fc: s_or_b32 exec_lo, exec_lo, s4
    dd 0xbf870001    ; 05500: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7eee0301    ; 05504: v_mov_b32_e32 v119, v1
    dd 0x8c7e027e    ; 05508: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbf870009    ; 0550c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe82007e    ; 05510: s_mov_b32 s2, exec_lo
    dd 0x7d980484    ; 05514: v_cmpx_gt_u32_e32 4, v2
    dd 0xbfa5000f    ; 05518: s_cbranch_execz 15
    dd 0x84048948    ; 0551c: s_lshl_b32 s4, s72, 9
    dd 0x8405830c    ; 05520: s_lshl_b32 s5, s12, 3
    dd 0xbf870499    ; 05524: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8c040504    ; 05528: s_or_b32 s4, s4, s5
    dd 0x8104ff04, 0x00049e00    ; 0552c: s_add_co_i32 s4, s4, 0x49e00
    dd 0xbf870099    ; 05534: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6570001, 0x0011ff92, 0x00000180    ; 05538: v_and_or_b32 v1, v146, 0x180, s4
    dd 0xd6460001, 0x04050702    ; 05544: v_lshl_add_u32 v1, v2, 3, v1
    dd 0xbf880f9f    ; 0554c: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340000, 0x00007601    ; 05550: ds_store_b64 v1, v[118:119]
    dd 0x8c7e027e    ; 05558: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbfc60000    ; 0555c: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 05560: s_barrier_signal -1
    dd 0xcf552084, 0x00ae008f, 0x2040001f    ; 05564: v_dual_lshrrev_b32 v31, 4, v174 :: v_dual_bitop2_b32 v32, 15, v0 bitop3:0x40
    dd 0xbf88ff83    ; 05570: s_wait_alu depctr_vm_vsrc(0)
    dd 0x36035c90    ; 05574: v_and_b32_e32 v1, 16, v174
    dd 0x160404ff, 0x00000090    ; 05578: v_mul_u32_u24_e32 v2, 0x90, v2
    dd 0xbf8701b3    ; 05580: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(VALU_DEP_3)
    dd 0x160640ff, 0x00002820    ; 05584: v_mul_u32_u24_e32 v3, 0x2820, v32
    dd 0x300a3e85    ; 0558c: v_lshlrev_b32_e32 v5, 5, v31
    dd 0x160840ff, 0x00000090    ; 05590: v_mul_u32_u24_e32 v4, 0x90, v32
    dd 0xd6550021, 0x04060603    ; 05598: v_add3_u32 v33, s3, v3, v1
    dd 0xbf870193    ; 055a0: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd655001e, 0x0416040d    ; 055a4: v_add3_u32 v30, s13, v2, v5
    dd 0xd6550001, 0x0416080d    ; 055ac: v_add3_u32 v1, s13, v4, v5
    dd 0xbf94ffff    ; 055b4: s_barrier_wait 0xffff
    dd 0xbfcb0001    ; 055b8: s_wait_tensorcnt 0x1
    dd 0xbf882f9f    ; 055bc: s_wait_alu depctr_va_vdst(2)
    dd 0xdbfc0000, 0x22000021    ; 055c0: ds_load_b128 v[34:37], v33
    dd 0xbf880f9f    ; 055c8: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc0000, 0x26000001    ; 055cc: ds_load_b128 v[38:41], v1
    dd 0xdbfc0900, 0x2e00001e    ; 055d4: ds_load_b128 v[46:49], v30 offset:2304
    dd 0xdbfc0020, 0x32000021    ; 055dc: ds_load_b128 v[50:53], v33 offset:32
    dd 0xdbfc0010, 0x36000001    ; 055e4: ds_load_b128 v[54:57], v1 offset:16
    dd 0xdbfc0910, 0x3a00001e    ; 055ec: ds_load_b128 v[58:61], v30 offset:2320
    dd 0xbe8200ff, 0xffff0000    ; 055f4: s_mov_b32 s2, 0xffff0000
    dd 0xbfc60005    ; 055fc: s_wait_dscnt 0x5
    dd 0xcf452090, 0x00220002, 0x3f40223e    ; 05600: v_dual_lshlrev_b32 v62, 16, v34 :: v_dual_bitop2_b32 v63, s2, v34 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 0560c: s_mov_b32 s2, 0xffff0000
    dd 0xbf870129    ; 05614: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xcf452090, 0x00230002, 0x23402322    ; 05618: v_dual_lshlrev_b32 v34, 16, v35 :: v_dual_bitop2_b32 v35, s2, v35 bitop3:0x40
    dd 0xbfc60003    ; 05624: s_wait_dscnt 0x3
    dd 0xcc5d0002, 0x1a025d3e    ; 05628: v_wmma_f32_16x16x4_f32 v[2:9], v[62:63], v[46:47], 0
    dd 0xcc5d000a, 0x1a024d3e    ; 05630: v_wmma_f32_16x16x4_f32 v[10:17], v[62:63], v[38:39], 0
    dd 0xbe8200ff, 0xffff0000    ; 05638: s_mov_b32 s2, 0xffff0000
    dd 0xbf870199    ; 05640: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf452090, 0x00250002, 0x2f40252e    ; 05644: v_dual_lshlrev_b32 v46, 16, v37 :: v_dual_bitop2_b32 v47, s2, v37 bitop3:0x40
    dd 0xcc5d0002, 0x1c0a6122    ; 05650: v_wmma_f32_16x16x4_f32 v[2:9], v[34:35], v[48:49], v[2:9]
    dd 0xbf8704a3    ; 05658: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcc5d000a, 0x1c2a5122    ; 0565c: v_wmma_f32_16x16x4_f32 v[10:17], v[34:35], v[40:41], v[10:17]
    dd 0xbe8200ff, 0xffff0000    ; 05664: s_mov_b32 s2, 0xffff0000
    dd 0xcf452090, 0x00240002, 0x23402422    ; 0566c: v_dual_lshlrev_b32 v34, 16, v36 :: v_dual_bitop2_b32 v35, s2, v36 bitop3:0x40
    dd 0xbfc60000    ; 05678: s_wait_dscnt 0x0
    dd 0xbf870191    ; 0567c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcc5d0002, 0x1c0a7522    ; 05680: v_wmma_f32_16x16x4_f32 v[2:9], v[34:35], v[58:59], v[2:9]
    dd 0xcc5d000a, 0x1c2a6d22    ; 05688: v_wmma_f32_16x16x4_f32 v[10:17], v[34:35], v[54:55], v[10:17]
    dd 0xbf880f9f    ; 05690: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc0040, 0x22000001    ; 05694: ds_load_b128 v[34:37], v1 offset:64
    dd 0xdbfc0940, 0x2600001e    ; 0569c: ds_load_b128 v[38:41], v30 offset:2368
    dd 0xbe8200ff, 0xffff0000    ; 056a4: s_mov_b32 s2, 0xffff0000
    dd 0xbf870009    ; 056ac: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf452090, 0x00320002, 0x3b40323a    ; 056b0: v_dual_lshlrev_b32 v58, 16, v50 :: v_dual_bitop2_b32 v59, s2, v50 bitop3:0x40
    dd 0xcc5d0002, 0x1c0a792e    ; 056bc: v_wmma_f32_16x16x4_f32 v[2:9], v[46:47], v[60:61], v[2:9]
    dd 0xcc5d000a, 0x1c2a712e    ; 056c4: v_wmma_f32_16x16x4_f32 v[10:17], v[46:47], v[56:57], v[10:17]
    dd 0xbf880f9f    ; 056cc: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc0050, 0x2e000001    ; 056d0: ds_load_b128 v[46:49], v1 offset:80
    dd 0xdbfc0950, 0x3600001e    ; 056d8: ds_load_b128 v[54:57], v30 offset:2384
    dd 0xbfc60002    ; 056e0: s_wait_dscnt 0x2
    dd 0xcc5d0002, 0x1c0a4d3a    ; 056e4: v_wmma_f32_16x16x4_f32 v[2:9], v[58:59], v[38:39], v[2:9]
    dd 0xcc5d000a, 0x1c2a453a    ; 056ec: v_wmma_f32_16x16x4_f32 v[10:17], v[58:59], v[34:35], v[10:17]
    dd 0xbe8200ff, 0xffff0000    ; 056f4: s_mov_b32 s2, 0xffff0000
    dd 0xbf870099    ; 056fc: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf452090, 0x00330002, 0x23403322    ; 05700: v_dual_lshlrev_b32 v34, 16, v51 :: v_dual_bitop2_b32 v35, s2, v51 bitop3:0x40
    dd 0xcc5d0002, 0x1c0a5122    ; 0570c: v_wmma_f32_16x16x4_f32 v[2:9], v[34:35], v[40:41], v[2:9]
    dd 0xbf8704a3    ; 05714: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcc5d000a, 0x1c2a4922    ; 05718: v_wmma_f32_16x16x4_f32 v[10:17], v[34:35], v[36:37], v[10:17]
    dd 0xbe8200ff, 0xffff0000    ; 05720: s_mov_b32 s2, 0xffff0000
    dd 0xcf452090, 0x00340002, 0x23403422    ; 05728: v_dual_lshlrev_b32 v34, 16, v52 :: v_dual_bitop2_b32 v35, s2, v52 bitop3:0x40
    dd 0xbfc60000    ; 05734: s_wait_dscnt 0x0
    dd 0xbf870191    ; 05738: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcc5d0002, 0x1c0a6d22    ; 0573c: v_wmma_f32_16x16x4_f32 v[2:9], v[34:35], v[54:55], v[2:9]
    dd 0xcc5d000a, 0x1c2a5d22    ; 05744: v_wmma_f32_16x16x4_f32 v[10:17], v[34:35], v[46:47], v[10:17]
    dd 0xbe8200ff, 0xffff0000    ; 0574c: s_mov_b32 s2, 0xffff0000
    dd 0xbf870099    ; 05754: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf452090, 0x00350002, 0x23403522    ; 05758: v_dual_lshlrev_b32 v34, 16, v53 :: v_dual_bitop2_b32 v35, s2, v53 bitop3:0x40
    dd 0xcc5d0002, 0x1c0a7122    ; 05764: v_wmma_f32_16x16x4_f32 v[2:9], v[34:35], v[56:57], v[2:9]
    dd 0xbf870003    ; 0576c: s_delay_alu instid0(VALU_DEP_3)
    dd 0xcc5d000a, 0x1c2a6122    ; 05770: v_wmma_f32_16x16x4_f32 v[10:17], v[34:35], v[48:49], v[10:17]
    dd 0xa98eff34, 0x00000100    ; 05778: s_add_nc_u64 s[14:15], s[52:53], 0x100
    dd 0xbe8500ff, 0x00800000    ; 05780: s_mov_b32 s5, 0x800000
    dd 0x8b02ff0f, 0x01ffffff    ; 05788: s_and_b32 s2, s15, 0x1ffffff
    dd 0xbe8c0081    ; 05790: s_mov_b32 s12, 1
    dd 0x8c0fff02, 0x80000000    ; 05794: s_or_b32 s15, s2, 0x80000000
    dd 0xbe8b0080    ; 0579c: s_mov_b32 s11, 0
    dd 0xbe8a00ff, 0x00010000    ; 057a0: s_mov_b32 s10, 0x10000
    dd 0xbe8900ff, 0x00014000    ; 057a8: s_mov_b32 s9, 0x14000
    dd 0xbe880098    ; 057b0: s_mov_b32 s8, 24
    dd 0xbe8600ff, 0x00180000    ; 057b4: s_mov_b32 s6, 0x180000
    dd 0xbe8400ff, 0x07100000    ; 057bc: s_mov_b32 s4, 0x7100000
    dd 0xbe870005    ; 057c4: s_mov_b32 s7, s5
    dd 0xbfc60000    ; 057c8: s_wait_dscnt 0x0
    dd 0xd0710001, 0x7c100000, 0x7c7c040c    ; 057cc: tensor_load_to_lds s[12:15], s[4:11] th:TH_LOAD_NT
    dd 0x7e000000    ; 057d8: v_nop
    dd 0xbfcb0001    ; 057dc: s_wait_tensorcnt 0x1
    dd 0xbf880f9f    ; 057e0: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc0040, 0x22000021    ; 057e4: ds_load_b128 v[34:37], v33 offset:64
    dd 0xdbfc0d80, 0x26000001    ; 057ec: ds_load_b128 v[38:41], v1 offset:3456
    dd 0xdbfc1680, 0x2e00001e    ; 057f4: ds_load_b128 v[46:49], v30 offset:5760
    dd 0xdbfc0060, 0x32000021    ; 057fc: ds_load_b128 v[50:53], v33 offset:96
    dd 0xdbfc0d90, 0x36000001    ; 05804: ds_load_b128 v[54:57], v1 offset:3472
    dd 0xdbfc1690, 0x3a00001e    ; 0580c: ds_load_b128 v[58:61], v30 offset:5776
    dd 0x8111ff0d, 0x00000d80    ; 05814: s_add_co_i32 s17, s13, 0xd80
    dd 0xbe8200ff, 0xffff0000    ; 0581c: s_mov_b32 s2, 0xffff0000
    dd 0xbfc60005    ; 05824: s_wait_dscnt 0x5
    dd 0xcf452090, 0x00220002, 0x3f40223e    ; 05828: v_dual_lshlrev_b32 v62, 16, v34 :: v_dual_bitop2_b32 v63, s2, v34 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 05834: s_mov_b32 s2, 0xffff0000
    dd 0xbf870129    ; 0583c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xcf452090, 0x00230002, 0x23402322    ; 05840: v_dual_lshlrev_b32 v34, 16, v35 :: v_dual_bitop2_b32 v35, s2, v35 bitop3:0x40
    dd 0xbfc60003    ; 0584c: s_wait_dscnt 0x3
    dd 0xcc5d0002, 0x1c0a5d3e    ; 05850: v_wmma_f32_16x16x4_f32 v[2:9], v[62:63], v[46:47], v[2:9]
    dd 0xcc5d000a, 0x1c2a4d3e    ; 05858: v_wmma_f32_16x16x4_f32 v[10:17], v[62:63], v[38:39], v[10:17]
    dd 0xbe8200ff, 0xffff0000    ; 05860: s_mov_b32 s2, 0xffff0000
    dd 0xbf870199    ; 05868: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf452090, 0x00250002, 0x2f40252e    ; 0586c: v_dual_lshlrev_b32 v46, 16, v37 :: v_dual_bitop2_b32 v47, s2, v37 bitop3:0x40
    dd 0xcc5d0002, 0x1c0a6122    ; 05878: v_wmma_f32_16x16x4_f32 v[2:9], v[34:35], v[48:49], v[2:9]
    dd 0xbf8704a3    ; 05880: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcc5d000a, 0x1c2a5122    ; 05884: v_wmma_f32_16x16x4_f32 v[10:17], v[34:35], v[40:41], v[10:17]
    dd 0xbe8200ff, 0xffff0000    ; 0588c: s_mov_b32 s2, 0xffff0000
    dd 0xcf452090, 0x00240002, 0x23402422    ; 05894: v_dual_lshlrev_b32 v34, 16, v36 :: v_dual_bitop2_b32 v35, s2, v36 bitop3:0x40
    dd 0xbfc60000    ; 058a0: s_wait_dscnt 0x0
    dd 0xbf870191    ; 058a4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcc5d0002, 0x1c0a7522    ; 058a8: v_wmma_f32_16x16x4_f32 v[2:9], v[34:35], v[58:59], v[2:9]
    dd 0xcc5d000a, 0x1c2a6d22    ; 058b0: v_wmma_f32_16x16x4_f32 v[10:17], v[34:35], v[54:55], v[10:17]
    dd 0xbf880f9f    ; 058b8: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc0dc0, 0x22000001    ; 058bc: ds_load_b128 v[34:37], v1 offset:3520
    dd 0xdbfc16c0, 0x2600001e    ; 058c4: ds_load_b128 v[38:41], v30 offset:5824
    dd 0xbe8200ff, 0xffff0000    ; 058cc: s_mov_b32 s2, 0xffff0000
    dd 0xbf870009    ; 058d4: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf452090, 0x00320002, 0x3b40323a    ; 058d8: v_dual_lshlrev_b32 v58, 16, v50 :: v_dual_bitop2_b32 v59, s2, v50 bitop3:0x40
    dd 0xcc5d0002, 0x1c0a792e    ; 058e4: v_wmma_f32_16x16x4_f32 v[2:9], v[46:47], v[60:61], v[2:9]
    dd 0xcc5d000a, 0x1c2a712e    ; 058ec: v_wmma_f32_16x16x4_f32 v[10:17], v[46:47], v[56:57], v[10:17]
    dd 0xbf880f9f    ; 058f4: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc0dd0, 0x2e000001    ; 058f8: ds_load_b128 v[46:49], v1 offset:3536
    dd 0xdbfc16d0, 0x3600001e    ; 05900: ds_load_b128 v[54:57], v30 offset:5840
    dd 0xbfc60002    ; 05908: s_wait_dscnt 0x2
    dd 0xcc5d0002, 0x1c0a4d3a    ; 0590c: v_wmma_f32_16x16x4_f32 v[2:9], v[58:59], v[38:39], v[2:9]
    dd 0xcc5d000a, 0x1c2a453a    ; 05914: v_wmma_f32_16x16x4_f32 v[10:17], v[58:59], v[34:35], v[10:17]
    dd 0xbe8200ff, 0xffff0000    ; 0591c: s_mov_b32 s2, 0xffff0000
    dd 0xbf870099    ; 05924: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf452090, 0x00330002, 0x23403322    ; 05928: v_dual_lshlrev_b32 v34, 16, v51 :: v_dual_bitop2_b32 v35, s2, v51 bitop3:0x40
    dd 0xcc5d0002, 0x1c0a5122    ; 05934: v_wmma_f32_16x16x4_f32 v[2:9], v[34:35], v[40:41], v[2:9]
    dd 0xbf8704a3    ; 0593c: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcc5d000a, 0x1c2a4922    ; 05940: v_wmma_f32_16x16x4_f32 v[10:17], v[34:35], v[36:37], v[10:17]
    dd 0xbe8200ff, 0xffff0000    ; 05948: s_mov_b32 s2, 0xffff0000
    dd 0xcf452090, 0x00340002, 0x23403422    ; 05950: v_dual_lshlrev_b32 v34, 16, v52 :: v_dual_bitop2_b32 v35, s2, v52 bitop3:0x40
    dd 0xbfc60000    ; 0595c: s_wait_dscnt 0x0
    dd 0xbf870191    ; 05960: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcc5d0002, 0x1c0a6d22    ; 05964: v_wmma_f32_16x16x4_f32 v[2:9], v[34:35], v[54:55], v[2:9]
    dd 0xcc5d000a, 0x1c2a5d22    ; 0596c: v_wmma_f32_16x16x4_f32 v[10:17], v[34:35], v[46:47], v[10:17]
    dd 0xbe8200ff, 0xffff0000    ; 05974: s_mov_b32 s2, 0xffff0000
    dd 0xbf870099    ; 0597c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf452090, 0x00350002, 0x23403522    ; 05980: v_dual_lshlrev_b32 v34, 16, v53 :: v_dual_bitop2_b32 v35, s2, v53 bitop3:0x40
    dd 0xcc5d0002, 0x1c0a7122    ; 0598c: v_wmma_f32_16x16x4_f32 v[2:9], v[34:35], v[56:57], v[2:9]
    dd 0xbf870003    ; 05994: s_delay_alu instid0(VALU_DEP_3)
    dd 0xcc5d000a, 0x1c2a6122    ; 05998: v_wmma_f32_16x16x4_f32 v[10:17], v[34:35], v[48:49], v[10:17]
    dd 0xa992ff34, 0x00000180    ; 059a0: s_add_nc_u64 s[18:19], s[52:53], 0x180
    dd 0xbe90000c    ; 059a8: s_mov_b32 s16, s12
    dd 0x8b02ff13, 0x01ffffff    ; 059ac: s_and_b32 s2, s19, 0x1ffffff
    dd 0xbfc60000    ; 059b4: s_wait_dscnt 0x0
    dd 0x8c13ff02, 0x80000000    ; 059b8: s_or_b32 s19, s2, 0x80000000
    dd 0xbf870009    ; 059c0: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xd0710001, 0x7c100000, 0x7c7c0410    ; 059c4: tensor_load_to_lds s[16:19], s[4:11] th:TH_LOAD_NT
    dd 0x7e000000    ; 059d0: v_nop
    dd 0xbfcb0001    ; 059d4: s_wait_tensorcnt 0x1
    dd 0xbf880f9f    ; 059d8: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc0080, 0x22000021    ; 059dc: ds_load_b128 v[34:37], v33 offset:128
    dd 0xdbfc0000, 0x26000001    ; 059e4: ds_load_b128 v[38:41], v1
    dd 0xdbfc0900, 0x2e00001e    ; 059ec: ds_load_b128 v[46:49], v30 offset:2304
    dd 0xdbfc00a0, 0x32000021    ; 059f4: ds_load_b128 v[50:53], v33 offset:160
    dd 0xdbfc0010, 0x36000001    ; 059fc: ds_load_b128 v[54:57], v1 offset:16
    dd 0xdbfc0910, 0x3a00001e    ; 05a04: ds_load_b128 v[58:61], v30 offset:2320
    dd 0xbe8200ff, 0xffff0000    ; 05a0c: s_mov_b32 s2, 0xffff0000
    dd 0xbfc60005    ; 05a14: s_wait_dscnt 0x5
    dd 0xcf452090, 0x00220002, 0x3f40223e    ; 05a18: v_dual_lshlrev_b32 v62, 16, v34 :: v_dual_bitop2_b32 v63, s2, v34 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 05a24: s_mov_b32 s2, 0xffff0000
    dd 0xbf870129    ; 05a2c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xcf452090, 0x00230002, 0x23402322    ; 05a30: v_dual_lshlrev_b32 v34, 16, v35 :: v_dual_bitop2_b32 v35, s2, v35 bitop3:0x40
    dd 0xbfc60003    ; 05a3c: s_wait_dscnt 0x3
    dd 0xcc5d0002, 0x1c0a5d3e    ; 05a40: v_wmma_f32_16x16x4_f32 v[2:9], v[62:63], v[46:47], v[2:9]
    dd 0xcc5d000a, 0x1c2a4d3e    ; 05a48: v_wmma_f32_16x16x4_f32 v[10:17], v[62:63], v[38:39], v[10:17]
    dd 0xbe8200ff, 0xffff0000    ; 05a50: s_mov_b32 s2, 0xffff0000
    dd 0xbf870199    ; 05a58: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf452090, 0x00250002, 0x2f40252e    ; 05a5c: v_dual_lshlrev_b32 v46, 16, v37 :: v_dual_bitop2_b32 v47, s2, v37 bitop3:0x40
    dd 0xcc5d0002, 0x1c0a6122    ; 05a68: v_wmma_f32_16x16x4_f32 v[2:9], v[34:35], v[48:49], v[2:9]
    dd 0xbf8704a3    ; 05a70: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcc5d000a, 0x1c2a5122    ; 05a74: v_wmma_f32_16x16x4_f32 v[10:17], v[34:35], v[40:41], v[10:17]
    dd 0xbe8200ff, 0xffff0000    ; 05a7c: s_mov_b32 s2, 0xffff0000
    dd 0xcf452090, 0x00240002, 0x23402422    ; 05a84: v_dual_lshlrev_b32 v34, 16, v36 :: v_dual_bitop2_b32 v35, s2, v36 bitop3:0x40
    dd 0xbfc60000    ; 05a90: s_wait_dscnt 0x0
    dd 0xbf870191    ; 05a94: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcc5d0002, 0x1c0a7522    ; 05a98: v_wmma_f32_16x16x4_f32 v[2:9], v[34:35], v[58:59], v[2:9]
    dd 0xcc5d000a, 0x1c2a6d22    ; 05aa0: v_wmma_f32_16x16x4_f32 v[10:17], v[34:35], v[54:55], v[10:17]
    dd 0xbf880f9f    ; 05aa8: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc0040, 0x22000001    ; 05aac: ds_load_b128 v[34:37], v1 offset:64
    dd 0xdbfc0940, 0x2600001e    ; 05ab4: ds_load_b128 v[38:41], v30 offset:2368
    dd 0xbe8200ff, 0xffff0000    ; 05abc: s_mov_b32 s2, 0xffff0000
    dd 0xbf870009    ; 05ac4: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf452090, 0x00320002, 0x3b40323a    ; 05ac8: v_dual_lshlrev_b32 v58, 16, v50 :: v_dual_bitop2_b32 v59, s2, v50 bitop3:0x40
    dd 0xcc5d0002, 0x1c0a792e    ; 05ad4: v_wmma_f32_16x16x4_f32 v[2:9], v[46:47], v[60:61], v[2:9]
    dd 0xcc5d000a, 0x1c2a712e    ; 05adc: v_wmma_f32_16x16x4_f32 v[10:17], v[46:47], v[56:57], v[10:17]
    dd 0xbf880f9f    ; 05ae4: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc0050, 0x2e000001    ; 05ae8: ds_load_b128 v[46:49], v1 offset:80
    dd 0xdbfc0950, 0x3600001e    ; 05af0: ds_load_b128 v[54:57], v30 offset:2384
    dd 0xbfc60002    ; 05af8: s_wait_dscnt 0x2
    dd 0xcc5d0002, 0x1c0a4d3a    ; 05afc: v_wmma_f32_16x16x4_f32 v[2:9], v[58:59], v[38:39], v[2:9]
    dd 0xcc5d000a, 0x1c2a453a    ; 05b04: v_wmma_f32_16x16x4_f32 v[10:17], v[58:59], v[34:35], v[10:17]
    dd 0xbe8200ff, 0xffff0000    ; 05b0c: s_mov_b32 s2, 0xffff0000
    dd 0xbf870099    ; 05b14: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf452090, 0x00330002, 0x23403322    ; 05b18: v_dual_lshlrev_b32 v34, 16, v51 :: v_dual_bitop2_b32 v35, s2, v51 bitop3:0x40
    dd 0xcc5d0002, 0x1c0a5122    ; 05b24: v_wmma_f32_16x16x4_f32 v[2:9], v[34:35], v[40:41], v[2:9]
    dd 0xbf8704a3    ; 05b2c: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcc5d000a, 0x1c2a4922    ; 05b30: v_wmma_f32_16x16x4_f32 v[10:17], v[34:35], v[36:37], v[10:17]
    dd 0xbe8200ff, 0xffff0000    ; 05b38: s_mov_b32 s2, 0xffff0000
    dd 0xcf452090, 0x00340002, 0x23403422    ; 05b40: v_dual_lshlrev_b32 v34, 16, v52 :: v_dual_bitop2_b32 v35, s2, v52 bitop3:0x40
    dd 0xbfc60000    ; 05b4c: s_wait_dscnt 0x0
    dd 0xbf870191    ; 05b50: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcc5d0002, 0x1c0a6d22    ; 05b54: v_wmma_f32_16x16x4_f32 v[2:9], v[34:35], v[54:55], v[2:9]
    dd 0xcc5d000a, 0x1c2a5d22    ; 05b5c: v_wmma_f32_16x16x4_f32 v[10:17], v[34:35], v[46:47], v[10:17]
    dd 0xbe8200ff, 0xffff0000    ; 05b64: s_mov_b32 s2, 0xffff0000
    dd 0xbf870099    ; 05b6c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf452090, 0x00350002, 0x23403522    ; 05b70: v_dual_lshlrev_b32 v34, 16, v53 :: v_dual_bitop2_b32 v35, s2, v53 bitop3:0x40
    dd 0xcc5d0002, 0x1c0a7122    ; 05b7c: v_wmma_f32_16x16x4_f32 v[2:9], v[34:35], v[56:57], v[2:9]
    dd 0xbf8704c3    ; 05b84: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_3) | instid1(SALU_CYCLE_1)
    dd 0xcc5d000a, 0x1c2a6122    ; 05b88: v_wmma_f32_16x16x4_f32 v[10:17], v[34:35], v[48:49], v[10:17]
    dd 0xa98eff34, 0x00000200    ; 05b90: s_add_nc_u64 s[14:15], s[52:53], 0x200
    dd 0xbfc60000    ; 05b98: s_wait_dscnt 0x0
    dd 0x8b02ff0f, 0x01ffffff    ; 05b9c: s_and_b32 s2, s15, 0x1ffffff
    dd 0x8c0fff02, 0x80000000    ; 05ba4: s_or_b32 s15, s2, 0x80000000
    dd 0xbf870009    ; 05bac: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xd0710001, 0x7c100000, 0x7c7c040c    ; 05bb0: tensor_load_to_lds s[12:15], s[4:11] th:TH_LOAD_NT
    dd 0x7e000000    ; 05bbc: v_nop
    dd 0xbfcb0001    ; 05bc0: s_wait_tensorcnt 0x1
    dd 0xbf880f9f    ; 05bc4: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc00c0, 0x22000021    ; 05bc8: ds_load_b128 v[34:37], v33 offset:192
    dd 0xdbfc0d80, 0x26000001    ; 05bd0: ds_load_b128 v[38:41], v1 offset:3456
    dd 0xdbfc1680, 0x2e00001e    ; 05bd8: ds_load_b128 v[46:49], v30 offset:5760
    dd 0xdbfc00e0, 0x32000021    ; 05be0: ds_load_b128 v[50:53], v33 offset:224
    dd 0xdbfc0d90, 0x36000001    ; 05be8: ds_load_b128 v[54:57], v1 offset:3472
    dd 0xdbfc1690, 0x3a00001e    ; 05bf0: ds_load_b128 v[58:61], v30 offset:5776
    dd 0xbe8200ff, 0xffff0000    ; 05bf8: s_mov_b32 s2, 0xffff0000
    dd 0xbfc60005    ; 05c00: s_wait_dscnt 0x5
    dd 0xcf452090, 0x00220002, 0x3f40223e    ; 05c04: v_dual_lshlrev_b32 v62, 16, v34 :: v_dual_bitop2_b32 v63, s2, v34 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 05c10: s_mov_b32 s2, 0xffff0000
    dd 0xbf870129    ; 05c18: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xcf452090, 0x00230002, 0x23402322    ; 05c1c: v_dual_lshlrev_b32 v34, 16, v35 :: v_dual_bitop2_b32 v35, s2, v35 bitop3:0x40
    dd 0xbfc60003    ; 05c28: s_wait_dscnt 0x3
    dd 0xcc5d0002, 0x1c0a5d3e    ; 05c2c: v_wmma_f32_16x16x4_f32 v[2:9], v[62:63], v[46:47], v[2:9]
    dd 0xcc5d000a, 0x1c2a4d3e    ; 05c34: v_wmma_f32_16x16x4_f32 v[10:17], v[62:63], v[38:39], v[10:17]
    dd 0xbe8200ff, 0xffff0000    ; 05c3c: s_mov_b32 s2, 0xffff0000
    dd 0xbf870199    ; 05c44: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf452090, 0x00250002, 0x2f40252e    ; 05c48: v_dual_lshlrev_b32 v46, 16, v37 :: v_dual_bitop2_b32 v47, s2, v37 bitop3:0x40
    dd 0xcc5d0002, 0x1c0a6122    ; 05c54: v_wmma_f32_16x16x4_f32 v[2:9], v[34:35], v[48:49], v[2:9]
    dd 0xbf8704a3    ; 05c5c: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcc5d000a, 0x1c2a5122    ; 05c60: v_wmma_f32_16x16x4_f32 v[10:17], v[34:35], v[40:41], v[10:17]
    dd 0xbe8200ff, 0xffff0000    ; 05c68: s_mov_b32 s2, 0xffff0000
    dd 0xcf452090, 0x00240002, 0x23402422    ; 05c70: v_dual_lshlrev_b32 v34, 16, v36 :: v_dual_bitop2_b32 v35, s2, v36 bitop3:0x40
    dd 0xbfc60000    ; 05c7c: s_wait_dscnt 0x0
    dd 0xbf870191    ; 05c80: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcc5d0002, 0x1c0a7522    ; 05c84: v_wmma_f32_16x16x4_f32 v[2:9], v[34:35], v[58:59], v[2:9]
    dd 0xcc5d000a, 0x1c2a6d22    ; 05c8c: v_wmma_f32_16x16x4_f32 v[10:17], v[34:35], v[54:55], v[10:17]
    dd 0xbf880f9f    ; 05c94: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc0dc0, 0x22000001    ; 05c98: ds_load_b128 v[34:37], v1 offset:3520
    dd 0xdbfc16c0, 0x2600001e    ; 05ca0: ds_load_b128 v[38:41], v30 offset:5824
    dd 0xbe8200ff, 0xffff0000    ; 05ca8: s_mov_b32 s2, 0xffff0000
    dd 0xbf870009    ; 05cb0: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf452090, 0x00320002, 0x3b40323a    ; 05cb4: v_dual_lshlrev_b32 v58, 16, v50 :: v_dual_bitop2_b32 v59, s2, v50 bitop3:0x40
    dd 0xcc5d0002, 0x1c0a792e    ; 05cc0: v_wmma_f32_16x16x4_f32 v[2:9], v[46:47], v[60:61], v[2:9]
    dd 0xcc5d000a, 0x1c2a712e    ; 05cc8: v_wmma_f32_16x16x4_f32 v[10:17], v[46:47], v[56:57], v[10:17]
    dd 0xbf880f9f    ; 05cd0: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc0dd0, 0x2e000001    ; 05cd4: ds_load_b128 v[46:49], v1 offset:3536
    dd 0xdbfc16d0, 0x3600001e    ; 05cdc: ds_load_b128 v[54:57], v30 offset:5840
    dd 0xbfc60002    ; 05ce4: s_wait_dscnt 0x2
    dd 0xcc5d0002, 0x1c0a4d3a    ; 05ce8: v_wmma_f32_16x16x4_f32 v[2:9], v[58:59], v[38:39], v[2:9]
    dd 0xcc5d000a, 0x1c2a453a    ; 05cf0: v_wmma_f32_16x16x4_f32 v[10:17], v[58:59], v[34:35], v[10:17]
    dd 0xbe8200ff, 0xffff0000    ; 05cf8: s_mov_b32 s2, 0xffff0000
    dd 0xbf870099    ; 05d00: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf452090, 0x00330002, 0x23403322    ; 05d04: v_dual_lshlrev_b32 v34, 16, v51 :: v_dual_bitop2_b32 v35, s2, v51 bitop3:0x40
    dd 0xcc5d0002, 0x1c0a5122    ; 05d10: v_wmma_f32_16x16x4_f32 v[2:9], v[34:35], v[40:41], v[2:9]
    dd 0xbf8704a3    ; 05d18: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcc5d000a, 0x1c2a4922    ; 05d1c: v_wmma_f32_16x16x4_f32 v[10:17], v[34:35], v[36:37], v[10:17]
    dd 0xbe8200ff, 0xffff0000    ; 05d24: s_mov_b32 s2, 0xffff0000
    dd 0xcf452090, 0x00340002, 0x23403422    ; 05d2c: v_dual_lshlrev_b32 v34, 16, v52 :: v_dual_bitop2_b32 v35, s2, v52 bitop3:0x40
    dd 0xbfc60000    ; 05d38: s_wait_dscnt 0x0
    dd 0xbf870191    ; 05d3c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcc5d0002, 0x1c0a6d22    ; 05d40: v_wmma_f32_16x16x4_f32 v[2:9], v[34:35], v[54:55], v[2:9]
    dd 0xcc5d000a, 0x1c2a5d22    ; 05d48: v_wmma_f32_16x16x4_f32 v[10:17], v[34:35], v[46:47], v[10:17]
    dd 0xbe8200ff, 0xffff0000    ; 05d50: s_mov_b32 s2, 0xffff0000
    dd 0xbf870099    ; 05d58: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf452090, 0x00350002, 0x23403522    ; 05d5c: v_dual_lshlrev_b32 v34, 16, v53 :: v_dual_bitop2_b32 v35, s2, v53 bitop3:0x40
    dd 0xcc5d0002, 0x1c0a7122    ; 05d68: v_wmma_f32_16x16x4_f32 v[2:9], v[34:35], v[56:57], v[2:9]
    dd 0xbf8704c3    ; 05d70: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_3) | instid1(SALU_CYCLE_1)
    dd 0xcc5d000a, 0x1c2a6122    ; 05d74: v_wmma_f32_16x16x4_f32 v[10:17], v[34:35], v[48:49], v[10:17]
    dd 0xa992ff34, 0x00000280    ; 05d7c: s_add_nc_u64 s[18:19], s[52:53], 0x280
    dd 0xbfc60000    ; 05d84: s_wait_dscnt 0x0
    dd 0x8b02ff13, 0x01ffffff    ; 05d88: s_and_b32 s2, s19, 0x1ffffff
    dd 0x8c13ff02, 0x80000000    ; 05d90: s_or_b32 s19, s2, 0x80000000
    dd 0xbf870009    ; 05d98: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xd0710001, 0x7c100000, 0x7c7c0410    ; 05d9c: tensor_load_to_lds s[16:19], s[4:11] th:TH_LOAD_NT
    dd 0x7e000000    ; 05da8: v_nop
    dd 0xbfcb0001    ; 05dac: s_wait_tensorcnt 0x1
    dd 0xbf880f9f    ; 05db0: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc0100, 0x22000021    ; 05db4: ds_load_b128 v[34:37], v33 offset:256
    dd 0xdbfc0000, 0x26000001    ; 05dbc: ds_load_b128 v[38:41], v1
    dd 0xdbfc0900, 0x2e00001e    ; 05dc4: ds_load_b128 v[46:49], v30 offset:2304
    dd 0xdbfc0120, 0x32000021    ; 05dcc: ds_load_b128 v[50:53], v33 offset:288
    dd 0xdbfc0010, 0x36000001    ; 05dd4: ds_load_b128 v[54:57], v1 offset:16
    dd 0xdbfc0910, 0x3a00001e    ; 05ddc: ds_load_b128 v[58:61], v30 offset:2320
    dd 0xbe8200ff, 0xffff0000    ; 05de4: s_mov_b32 s2, 0xffff0000
    dd 0xbfc60005    ; 05dec: s_wait_dscnt 0x5
    dd 0xcf452090, 0x00220002, 0x3f40223e    ; 05df0: v_dual_lshlrev_b32 v62, 16, v34 :: v_dual_bitop2_b32 v63, s2, v34 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 05dfc: s_mov_b32 s2, 0xffff0000
    dd 0xbf870129    ; 05e04: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xcf452090, 0x00230002, 0x23402322    ; 05e08: v_dual_lshlrev_b32 v34, 16, v35 :: v_dual_bitop2_b32 v35, s2, v35 bitop3:0x40
    dd 0xbfc60003    ; 05e14: s_wait_dscnt 0x3
    dd 0xcc5d0002, 0x1c0a5d3e    ; 05e18: v_wmma_f32_16x16x4_f32 v[2:9], v[62:63], v[46:47], v[2:9]
    dd 0xcc5d000a, 0x1c2a4d3e    ; 05e20: v_wmma_f32_16x16x4_f32 v[10:17], v[62:63], v[38:39], v[10:17]
    dd 0xbe8200ff, 0xffff0000    ; 05e28: s_mov_b32 s2, 0xffff0000
    dd 0xbf870199    ; 05e30: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf452090, 0x00250002, 0x2f40252e    ; 05e34: v_dual_lshlrev_b32 v46, 16, v37 :: v_dual_bitop2_b32 v47, s2, v37 bitop3:0x40
    dd 0xcc5d0002, 0x1c0a6122    ; 05e40: v_wmma_f32_16x16x4_f32 v[2:9], v[34:35], v[48:49], v[2:9]
    dd 0xbf8704a3    ; 05e48: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcc5d000a, 0x1c2a5122    ; 05e4c: v_wmma_f32_16x16x4_f32 v[10:17], v[34:35], v[40:41], v[10:17]
    dd 0xbe8200ff, 0xffff0000    ; 05e54: s_mov_b32 s2, 0xffff0000
    dd 0xcf452090, 0x00240002, 0x23402422    ; 05e5c: v_dual_lshlrev_b32 v34, 16, v36 :: v_dual_bitop2_b32 v35, s2, v36 bitop3:0x40
    dd 0xbfc60000    ; 05e68: s_wait_dscnt 0x0
    dd 0xbf870191    ; 05e6c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcc5d0002, 0x1c0a7522    ; 05e70: v_wmma_f32_16x16x4_f32 v[2:9], v[34:35], v[58:59], v[2:9]
    dd 0xcc5d000a, 0x1c2a6d22    ; 05e78: v_wmma_f32_16x16x4_f32 v[10:17], v[34:35], v[54:55], v[10:17]
    dd 0xbf880f9f    ; 05e80: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc0040, 0x22000001    ; 05e84: ds_load_b128 v[34:37], v1 offset:64
    dd 0xdbfc0940, 0x2600001e    ; 05e8c: ds_load_b128 v[38:41], v30 offset:2368
    dd 0xbe8200ff, 0xffff0000    ; 05e94: s_mov_b32 s2, 0xffff0000
    dd 0xbf870009    ; 05e9c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf452090, 0x00320002, 0x3b40323a    ; 05ea0: v_dual_lshlrev_b32 v58, 16, v50 :: v_dual_bitop2_b32 v59, s2, v50 bitop3:0x40
    dd 0xcc5d0002, 0x1c0a792e    ; 05eac: v_wmma_f32_16x16x4_f32 v[2:9], v[46:47], v[60:61], v[2:9]
    dd 0xcc5d000a, 0x1c2a712e    ; 05eb4: v_wmma_f32_16x16x4_f32 v[10:17], v[46:47], v[56:57], v[10:17]
    dd 0xbf880f9f    ; 05ebc: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc0050, 0x2e000001    ; 05ec0: ds_load_b128 v[46:49], v1 offset:80
    dd 0xdbfc0950, 0x3600001e    ; 05ec8: ds_load_b128 v[54:57], v30 offset:2384
    dd 0xbfc60002    ; 05ed0: s_wait_dscnt 0x2
    dd 0xcc5d0002, 0x1c0a4d3a    ; 05ed4: v_wmma_f32_16x16x4_f32 v[2:9], v[58:59], v[38:39], v[2:9]
    dd 0xcc5d000a, 0x1c2a453a    ; 05edc: v_wmma_f32_16x16x4_f32 v[10:17], v[58:59], v[34:35], v[10:17]
    dd 0xbe8200ff, 0xffff0000    ; 05ee4: s_mov_b32 s2, 0xffff0000
    dd 0xbf870099    ; 05eec: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf452090, 0x00330002, 0x23403322    ; 05ef0: v_dual_lshlrev_b32 v34, 16, v51 :: v_dual_bitop2_b32 v35, s2, v51 bitop3:0x40
    dd 0xcc5d0002, 0x1c0a5122    ; 05efc: v_wmma_f32_16x16x4_f32 v[2:9], v[34:35], v[40:41], v[2:9]
    dd 0xbf8704a3    ; 05f04: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcc5d000a, 0x1c2a4922    ; 05f08: v_wmma_f32_16x16x4_f32 v[10:17], v[34:35], v[36:37], v[10:17]
    dd 0xbe8200ff, 0xffff0000    ; 05f10: s_mov_b32 s2, 0xffff0000
    dd 0xcf452090, 0x00340002, 0x23403422    ; 05f18: v_dual_lshlrev_b32 v34, 16, v52 :: v_dual_bitop2_b32 v35, s2, v52 bitop3:0x40
    dd 0xbfc60000    ; 05f24: s_wait_dscnt 0x0
    dd 0xbf870191    ; 05f28: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcc5d0002, 0x1c0a6d22    ; 05f2c: v_wmma_f32_16x16x4_f32 v[2:9], v[34:35], v[54:55], v[2:9]
    dd 0xcc5d000a, 0x1c2a5d22    ; 05f34: v_wmma_f32_16x16x4_f32 v[10:17], v[34:35], v[46:47], v[10:17]
    dd 0xbe8200ff, 0xffff0000    ; 05f3c: s_mov_b32 s2, 0xffff0000
    dd 0xbf870099    ; 05f44: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf452090, 0x00350002, 0x23403522    ; 05f48: v_dual_lshlrev_b32 v34, 16, v53 :: v_dual_bitop2_b32 v35, s2, v53 bitop3:0x40
    dd 0xcc5d0002, 0x1c0a7122    ; 05f54: v_wmma_f32_16x16x4_f32 v[2:9], v[34:35], v[56:57], v[2:9]
    dd 0xbf8704c3    ; 05f5c: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_3) | instid1(SALU_CYCLE_1)
    dd 0xcc5d000a, 0x1c2a6122    ; 05f60: v_wmma_f32_16x16x4_f32 v[10:17], v[34:35], v[48:49], v[10:17]
    dd 0xa98eff34, 0x00000300    ; 05f68: s_add_nc_u64 s[14:15], s[52:53], 0x300
    dd 0xbfc60000    ; 05f70: s_wait_dscnt 0x0
    dd 0x8b02ff0f, 0x01ffffff    ; 05f74: s_and_b32 s2, s15, 0x1ffffff
    dd 0x8c0fff02, 0x80000000    ; 05f7c: s_or_b32 s15, s2, 0x80000000
    dd 0xbf870009    ; 05f84: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xd0710001, 0x7c100000, 0x7c7c040c    ; 05f88: tensor_load_to_lds s[12:15], s[4:11] th:TH_LOAD_NT
    dd 0x7e000000    ; 05f94: v_nop
    dd 0xbfcb0001    ; 05f98: s_wait_tensorcnt 0x1
    dd 0xbf880f9f    ; 05f9c: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc0140, 0x22000021    ; 05fa0: ds_load_b128 v[34:37], v33 offset:320
    dd 0xdbfc0d80, 0x26000001    ; 05fa8: ds_load_b128 v[38:41], v1 offset:3456
    dd 0xdbfc1680, 0x2e00001e    ; 05fb0: ds_load_b128 v[46:49], v30 offset:5760
    dd 0xdbfc0160, 0x32000021    ; 05fb8: ds_load_b128 v[50:53], v33 offset:352
    dd 0xdbfc0d90, 0x36000001    ; 05fc0: ds_load_b128 v[54:57], v1 offset:3472
    dd 0xdbfc1690, 0x3a00001e    ; 05fc8: ds_load_b128 v[58:61], v30 offset:5776
    dd 0xbe8200ff, 0xffff0000    ; 05fd0: s_mov_b32 s2, 0xffff0000
    dd 0xbfc60005    ; 05fd8: s_wait_dscnt 0x5
    dd 0xcf452090, 0x00220002, 0x3f40223e    ; 05fdc: v_dual_lshlrev_b32 v62, 16, v34 :: v_dual_bitop2_b32 v63, s2, v34 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 05fe8: s_mov_b32 s2, 0xffff0000
    dd 0xbf870129    ; 05ff0: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xcf452090, 0x00230002, 0x23402322    ; 05ff4: v_dual_lshlrev_b32 v34, 16, v35 :: v_dual_bitop2_b32 v35, s2, v35 bitop3:0x40
    dd 0xbfc60003    ; 06000: s_wait_dscnt 0x3
    dd 0xcc5d0002, 0x1c0a5d3e    ; 06004: v_wmma_f32_16x16x4_f32 v[2:9], v[62:63], v[46:47], v[2:9]
    dd 0xcc5d000a, 0x1c2a4d3e    ; 0600c: v_wmma_f32_16x16x4_f32 v[10:17], v[62:63], v[38:39], v[10:17]
    dd 0xbe8200ff, 0xffff0000    ; 06014: s_mov_b32 s2, 0xffff0000
    dd 0xbf870199    ; 0601c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf452090, 0x00250002, 0x2f40252e    ; 06020: v_dual_lshlrev_b32 v46, 16, v37 :: v_dual_bitop2_b32 v47, s2, v37 bitop3:0x40
    dd 0xcc5d0002, 0x1c0a6122    ; 0602c: v_wmma_f32_16x16x4_f32 v[2:9], v[34:35], v[48:49], v[2:9]
    dd 0xbf8704a3    ; 06034: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcc5d000a, 0x1c2a5122    ; 06038: v_wmma_f32_16x16x4_f32 v[10:17], v[34:35], v[40:41], v[10:17]
    dd 0xbe8200ff, 0xffff0000    ; 06040: s_mov_b32 s2, 0xffff0000
    dd 0xcf452090, 0x00240002, 0x23402422    ; 06048: v_dual_lshlrev_b32 v34, 16, v36 :: v_dual_bitop2_b32 v35, s2, v36 bitop3:0x40
    dd 0xbfc60000    ; 06054: s_wait_dscnt 0x0
    dd 0xbf870191    ; 06058: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcc5d0002, 0x1c0a7522    ; 0605c: v_wmma_f32_16x16x4_f32 v[2:9], v[34:35], v[58:59], v[2:9]
    dd 0xcc5d000a, 0x1c2a6d22    ; 06064: v_wmma_f32_16x16x4_f32 v[10:17], v[34:35], v[54:55], v[10:17]
    dd 0xbf880f9f    ; 0606c: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc0dc0, 0x22000001    ; 06070: ds_load_b128 v[34:37], v1 offset:3520
    dd 0xdbfc16c0, 0x2600001e    ; 06078: ds_load_b128 v[38:41], v30 offset:5824
    dd 0xbe8200ff, 0xffff0000    ; 06080: s_mov_b32 s2, 0xffff0000
    dd 0xbf870009    ; 06088: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf452090, 0x00320002, 0x3b40323a    ; 0608c: v_dual_lshlrev_b32 v58, 16, v50 :: v_dual_bitop2_b32 v59, s2, v50 bitop3:0x40
    dd 0xcc5d0002, 0x1c0a792e    ; 06098: v_wmma_f32_16x16x4_f32 v[2:9], v[46:47], v[60:61], v[2:9]
    dd 0xcc5d000a, 0x1c2a712e    ; 060a0: v_wmma_f32_16x16x4_f32 v[10:17], v[46:47], v[56:57], v[10:17]
    dd 0xbf880f9f    ; 060a8: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc0dd0, 0x2e000001    ; 060ac: ds_load_b128 v[46:49], v1 offset:3536
    dd 0xdbfc16d0, 0x3600001e    ; 060b4: ds_load_b128 v[54:57], v30 offset:5840
    dd 0xbfc60002    ; 060bc: s_wait_dscnt 0x2
    dd 0xcc5d0002, 0x1c0a4d3a    ; 060c0: v_wmma_f32_16x16x4_f32 v[2:9], v[58:59], v[38:39], v[2:9]
    dd 0xcc5d000a, 0x1c2a453a    ; 060c8: v_wmma_f32_16x16x4_f32 v[10:17], v[58:59], v[34:35], v[10:17]
    dd 0xbe8200ff, 0xffff0000    ; 060d0: s_mov_b32 s2, 0xffff0000
    dd 0xbf870099    ; 060d8: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf452090, 0x00330002, 0x23403322    ; 060dc: v_dual_lshlrev_b32 v34, 16, v51 :: v_dual_bitop2_b32 v35, s2, v51 bitop3:0x40
    dd 0xcc5d0002, 0x1c0a5122    ; 060e8: v_wmma_f32_16x16x4_f32 v[2:9], v[34:35], v[40:41], v[2:9]
    dd 0xbf8704a3    ; 060f0: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcc5d000a, 0x1c2a4922    ; 060f4: v_wmma_f32_16x16x4_f32 v[10:17], v[34:35], v[36:37], v[10:17]
    dd 0xbe8200ff, 0xffff0000    ; 060fc: s_mov_b32 s2, 0xffff0000
    dd 0xcf452090, 0x00340002, 0x23403422    ; 06104: v_dual_lshlrev_b32 v34, 16, v52 :: v_dual_bitop2_b32 v35, s2, v52 bitop3:0x40
    dd 0xbfc60000    ; 06110: s_wait_dscnt 0x0
    dd 0xbf870191    ; 06114: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcc5d0002, 0x1c0a6d22    ; 06118: v_wmma_f32_16x16x4_f32 v[2:9], v[34:35], v[54:55], v[2:9]
    dd 0xcc5d000a, 0x1c2a5d22    ; 06120: v_wmma_f32_16x16x4_f32 v[10:17], v[34:35], v[46:47], v[10:17]
    dd 0xbe8200ff, 0xffff0000    ; 06128: s_mov_b32 s2, 0xffff0000
    dd 0xbf870099    ; 06130: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf452090, 0x00350002, 0x23403522    ; 06134: v_dual_lshlrev_b32 v34, 16, v53 :: v_dual_bitop2_b32 v35, s2, v53 bitop3:0x40
    dd 0xcc5d0002, 0x1c0a7122    ; 06140: v_wmma_f32_16x16x4_f32 v[2:9], v[34:35], v[56:57], v[2:9]
    dd 0xbf8704c3    ; 06148: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_3) | instid1(SALU_CYCLE_1)
    dd 0xcc5d000a, 0x1c2a6122    ; 0614c: v_wmma_f32_16x16x4_f32 v[10:17], v[34:35], v[48:49], v[10:17]
    dd 0xa992ff34, 0x00000380    ; 06154: s_add_nc_u64 s[18:19], s[52:53], 0x380
    dd 0xbfc60000    ; 0615c: s_wait_dscnt 0x0
    dd 0x8b02ff13, 0x01ffffff    ; 06160: s_and_b32 s2, s19, 0x1ffffff
    dd 0x8c13ff02, 0x80000000    ; 06168: s_or_b32 s19, s2, 0x80000000
    dd 0xbf870009    ; 06170: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xd0710001, 0x7c100000, 0x7c7c0410    ; 06174: tensor_load_to_lds s[16:19], s[4:11] th:TH_LOAD_NT
    dd 0x7e000000    ; 06180: v_nop
    dd 0xbfcb0001    ; 06184: s_wait_tensorcnt 0x1
    dd 0xbf880f9f    ; 06188: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc0180, 0x22000021    ; 0618c: ds_load_b128 v[34:37], v33 offset:384
    dd 0xdbfc0000, 0x26000001    ; 06194: ds_load_b128 v[38:41], v1
    dd 0xdbfc0900, 0x2e00001e    ; 0619c: ds_load_b128 v[46:49], v30 offset:2304
    dd 0xdbfc01a0, 0x32000021    ; 061a4: ds_load_b128 v[50:53], v33 offset:416
    dd 0xdbfc0010, 0x36000001    ; 061ac: ds_load_b128 v[54:57], v1 offset:16
    dd 0xdbfc0910, 0x3a00001e    ; 061b4: ds_load_b128 v[58:61], v30 offset:2320
    dd 0xbe8200ff, 0xffff0000    ; 061bc: s_mov_b32 s2, 0xffff0000
    dd 0xbfc60005    ; 061c4: s_wait_dscnt 0x5
    dd 0xcf452090, 0x00220002, 0x3f40223e    ; 061c8: v_dual_lshlrev_b32 v62, 16, v34 :: v_dual_bitop2_b32 v63, s2, v34 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 061d4: s_mov_b32 s2, 0xffff0000
    dd 0xbf870129    ; 061dc: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xcf452090, 0x00230002, 0x23402322    ; 061e0: v_dual_lshlrev_b32 v34, 16, v35 :: v_dual_bitop2_b32 v35, s2, v35 bitop3:0x40
    dd 0xbfc60003    ; 061ec: s_wait_dscnt 0x3
    dd 0xcc5d0002, 0x1c0a5d3e    ; 061f0: v_wmma_f32_16x16x4_f32 v[2:9], v[62:63], v[46:47], v[2:9]
    dd 0xcc5d000a, 0x1c2a4d3e    ; 061f8: v_wmma_f32_16x16x4_f32 v[10:17], v[62:63], v[38:39], v[10:17]
    dd 0xbe8200ff, 0xffff0000    ; 06200: s_mov_b32 s2, 0xffff0000
    dd 0xbf870199    ; 06208: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf452090, 0x00250002, 0x2f40252e    ; 0620c: v_dual_lshlrev_b32 v46, 16, v37 :: v_dual_bitop2_b32 v47, s2, v37 bitop3:0x40
    dd 0xcc5d0002, 0x1c0a6122    ; 06218: v_wmma_f32_16x16x4_f32 v[2:9], v[34:35], v[48:49], v[2:9]
    dd 0xbf8704a3    ; 06220: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcc5d000a, 0x1c2a5122    ; 06224: v_wmma_f32_16x16x4_f32 v[10:17], v[34:35], v[40:41], v[10:17]
    dd 0xbe8200ff, 0xffff0000    ; 0622c: s_mov_b32 s2, 0xffff0000
    dd 0xcf452090, 0x00240002, 0x23402422    ; 06234: v_dual_lshlrev_b32 v34, 16, v36 :: v_dual_bitop2_b32 v35, s2, v36 bitop3:0x40
    dd 0xbfc60000    ; 06240: s_wait_dscnt 0x0
    dd 0xbf870191    ; 06244: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcc5d0002, 0x1c0a7522    ; 06248: v_wmma_f32_16x16x4_f32 v[2:9], v[34:35], v[58:59], v[2:9]
    dd 0xcc5d000a, 0x1c2a6d22    ; 06250: v_wmma_f32_16x16x4_f32 v[10:17], v[34:35], v[54:55], v[10:17]
    dd 0xbf880f9f    ; 06258: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc0040, 0x22000001    ; 0625c: ds_load_b128 v[34:37], v1 offset:64
    dd 0xdbfc0940, 0x2600001e    ; 06264: ds_load_b128 v[38:41], v30 offset:2368
    dd 0xbe8200ff, 0xffff0000    ; 0626c: s_mov_b32 s2, 0xffff0000
    dd 0xbf870009    ; 06274: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf452090, 0x00320002, 0x3b40323a    ; 06278: v_dual_lshlrev_b32 v58, 16, v50 :: v_dual_bitop2_b32 v59, s2, v50 bitop3:0x40
    dd 0xcc5d0002, 0x1c0a792e    ; 06284: v_wmma_f32_16x16x4_f32 v[2:9], v[46:47], v[60:61], v[2:9]
    dd 0xcc5d000a, 0x1c2a712e    ; 0628c: v_wmma_f32_16x16x4_f32 v[10:17], v[46:47], v[56:57], v[10:17]
    dd 0xbf880f9f    ; 06294: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc0050, 0x2e000001    ; 06298: ds_load_b128 v[46:49], v1 offset:80
    dd 0xdbfc0950, 0x3600001e    ; 062a0: ds_load_b128 v[54:57], v30 offset:2384
    dd 0xbfc60002    ; 062a8: s_wait_dscnt 0x2
    dd 0xcc5d0002, 0x1c0a4d3a    ; 062ac: v_wmma_f32_16x16x4_f32 v[2:9], v[58:59], v[38:39], v[2:9]
    dd 0xcc5d000a, 0x1c2a453a    ; 062b4: v_wmma_f32_16x16x4_f32 v[10:17], v[58:59], v[34:35], v[10:17]
    dd 0xbe8200ff, 0xffff0000    ; 062bc: s_mov_b32 s2, 0xffff0000
    dd 0xbf870099    ; 062c4: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf452090, 0x00330002, 0x23403322    ; 062c8: v_dual_lshlrev_b32 v34, 16, v51 :: v_dual_bitop2_b32 v35, s2, v51 bitop3:0x40
    dd 0xcc5d0002, 0x1c0a5122    ; 062d4: v_wmma_f32_16x16x4_f32 v[2:9], v[34:35], v[40:41], v[2:9]
    dd 0xbf8704a3    ; 062dc: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcc5d000a, 0x1c2a4922    ; 062e0: v_wmma_f32_16x16x4_f32 v[10:17], v[34:35], v[36:37], v[10:17]
    dd 0xbe8200ff, 0xffff0000    ; 062e8: s_mov_b32 s2, 0xffff0000
    dd 0xcf452090, 0x00340002, 0x23403422    ; 062f0: v_dual_lshlrev_b32 v34, 16, v52 :: v_dual_bitop2_b32 v35, s2, v52 bitop3:0x40
    dd 0xbfc60000    ; 062fc: s_wait_dscnt 0x0
    dd 0xbf870191    ; 06300: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcc5d0002, 0x1c0a6d22    ; 06304: v_wmma_f32_16x16x4_f32 v[2:9], v[34:35], v[54:55], v[2:9]
    dd 0xcc5d000a, 0x1c2a5d22    ; 0630c: v_wmma_f32_16x16x4_f32 v[10:17], v[34:35], v[46:47], v[10:17]
    dd 0xbe8200ff, 0xffff0000    ; 06314: s_mov_b32 s2, 0xffff0000
    dd 0xbf870099    ; 0631c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf452090, 0x00350002, 0x23403522    ; 06320: v_dual_lshlrev_b32 v34, 16, v53 :: v_dual_bitop2_b32 v35, s2, v53 bitop3:0x40
    dd 0xcc5d0002, 0x1c0a7122    ; 0632c: v_wmma_f32_16x16x4_f32 v[2:9], v[34:35], v[56:57], v[2:9]
    dd 0xbf870003    ; 06334: s_delay_alu instid0(VALU_DEP_3)
    dd 0xcc5d000a, 0x1c2a6122    ; 06338: v_wmma_f32_16x16x4_f32 v[10:17], v[34:35], v[48:49], v[10:17]
    dd 0xbfc60000    ; 06340: s_wait_dscnt 0x0
    dd 0xbfcb0000    ; 06344: s_wait_tensorcnt 0x0
    dd 0xbf880f9f    ; 06348: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc01c0, 0x22000021    ; 0634c: ds_load_b128 v[34:37], v33 offset:448
    dd 0xdbfc0d80, 0x26000001    ; 06354: ds_load_b128 v[38:41], v1 offset:3456
    dd 0xdbfc1680, 0x2e00001e    ; 0635c: ds_load_b128 v[46:49], v30 offset:5760
    dd 0xdbfc01e0, 0x32000021    ; 06364: ds_load_b128 v[50:53], v33 offset:480
    dd 0xdbfc0d90, 0x36000001    ; 0636c: ds_load_b128 v[54:57], v1 offset:3472
    dd 0xdbfc1690, 0x3a00001e    ; 06374: ds_load_b128 v[58:61], v30 offset:5776
    dd 0xbe8200ff, 0xffff0000    ; 0637c: s_mov_b32 s2, 0xffff0000
    dd 0xbfc60005    ; 06384: s_wait_dscnt 0x5
    dd 0xcf452090, 0x00220002, 0x3f40223e    ; 06388: v_dual_lshlrev_b32 v62, 16, v34 :: v_dual_bitop2_b32 v63, s2, v34 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 06394: s_mov_b32 s2, 0xffff0000
    dd 0xbf870129    ; 0639c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xcf452090, 0x00230002, 0x23402322    ; 063a0: v_dual_lshlrev_b32 v34, 16, v35 :: v_dual_bitop2_b32 v35, s2, v35 bitop3:0x40
    dd 0xbfc60003    ; 063ac: s_wait_dscnt 0x3
    dd 0xcc5d0002, 0x1c0a5d3e    ; 063b0: v_wmma_f32_16x16x4_f32 v[2:9], v[62:63], v[46:47], v[2:9]
    dd 0xcc5d000a, 0x1c2a4d3e    ; 063b8: v_wmma_f32_16x16x4_f32 v[10:17], v[62:63], v[38:39], v[10:17]
    dd 0xbe8200ff, 0xffff0000    ; 063c0: s_mov_b32 s2, 0xffff0000
    dd 0xbf870199    ; 063c8: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf452090, 0x00250002, 0x2f40252e    ; 063cc: v_dual_lshlrev_b32 v46, 16, v37 :: v_dual_bitop2_b32 v47, s2, v37 bitop3:0x40
    dd 0xcc5d0002, 0x1c0a6122    ; 063d8: v_wmma_f32_16x16x4_f32 v[2:9], v[34:35], v[48:49], v[2:9]
    dd 0xbf8704a3    ; 063e0: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcc5d000a, 0x1c2a5122    ; 063e4: v_wmma_f32_16x16x4_f32 v[10:17], v[34:35], v[40:41], v[10:17]
    dd 0xbe8200ff, 0xffff0000    ; 063ec: s_mov_b32 s2, 0xffff0000
    dd 0xcf452090, 0x00240002, 0x23402422    ; 063f4: v_dual_lshlrev_b32 v34, 16, v36 :: v_dual_bitop2_b32 v35, s2, v36 bitop3:0x40
    dd 0xbfc60000    ; 06400: s_wait_dscnt 0x0
    dd 0xbf870191    ; 06404: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcc5d0002, 0x1c0a7522    ; 06408: v_wmma_f32_16x16x4_f32 v[2:9], v[34:35], v[58:59], v[2:9]
    dd 0xcc5d000a, 0x1c2a6d22    ; 06410: v_wmma_f32_16x16x4_f32 v[10:17], v[34:35], v[54:55], v[10:17]
    dd 0xbf880f9f    ; 06418: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc0dc0, 0x22000001    ; 0641c: ds_load_b128 v[34:37], v1 offset:3520
    dd 0xdbfc16c0, 0x2600001e    ; 06424: ds_load_b128 v[38:41], v30 offset:5824
    dd 0xbe8200ff, 0xffff0000    ; 0642c: s_mov_b32 s2, 0xffff0000
    dd 0xbf870009    ; 06434: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf452090, 0x00320002, 0x3b40323a    ; 06438: v_dual_lshlrev_b32 v58, 16, v50 :: v_dual_bitop2_b32 v59, s2, v50 bitop3:0x40
    dd 0xcc5d0002, 0x1c0a792e    ; 06444: v_wmma_f32_16x16x4_f32 v[2:9], v[46:47], v[60:61], v[2:9]
    dd 0xcc5d000a, 0x1c2a712e    ; 0644c: v_wmma_f32_16x16x4_f32 v[10:17], v[46:47], v[56:57], v[10:17]
    dd 0xbf880f9f    ; 06454: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc0dd0, 0x2e000001    ; 06458: ds_load_b128 v[46:49], v1 offset:3536
    dd 0xdbfc16d0, 0x3600001e    ; 06460: ds_load_b128 v[54:57], v30 offset:5840
    dd 0xbfc60002    ; 06468: s_wait_dscnt 0x2
    dd 0xcc5d0002, 0x1c0a4d3a    ; 0646c: v_wmma_f32_16x16x4_f32 v[2:9], v[58:59], v[38:39], v[2:9]
    dd 0xcc5d000a, 0x1c2a453a    ; 06474: v_wmma_f32_16x16x4_f32 v[10:17], v[58:59], v[34:35], v[10:17]
    dd 0xbe8200ff, 0xffff0000    ; 0647c: s_mov_b32 s2, 0xffff0000
    dd 0xbf870099    ; 06484: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf452090, 0x00330002, 0x23403322    ; 06488: v_dual_lshlrev_b32 v34, 16, v51 :: v_dual_bitop2_b32 v35, s2, v51 bitop3:0x40
    dd 0xcc5d0002, 0x1c0a5122    ; 06494: v_wmma_f32_16x16x4_f32 v[2:9], v[34:35], v[40:41], v[2:9]
    dd 0xbf8704a3    ; 0649c: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcc5d000a, 0x1c2a4922    ; 064a0: v_wmma_f32_16x16x4_f32 v[10:17], v[34:35], v[36:37], v[10:17]
    dd 0xbe8200ff, 0xffff0000    ; 064a8: s_mov_b32 s2, 0xffff0000
    dd 0xcf452090, 0x00340002, 0x23403422    ; 064b0: v_dual_lshlrev_b32 v34, 16, v52 :: v_dual_bitop2_b32 v35, s2, v52 bitop3:0x40
    dd 0xbfc60000    ; 064bc: s_wait_dscnt 0x0
    dd 0xbf870191    ; 064c0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcc5d0002, 0x1c0a6d22    ; 064c4: v_wmma_f32_16x16x4_f32 v[2:9], v[34:35], v[54:55], v[2:9]
    dd 0xcc5d000a, 0x1c2a5d22    ; 064cc: v_wmma_f32_16x16x4_f32 v[10:17], v[34:35], v[46:47], v[10:17]
    dd 0xbe8200ff, 0xffff0000    ; 064d4: s_mov_b32 s2, 0xffff0000
    dd 0xbf870099    ; 064dc: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf452090, 0x00350002, 0x23403522    ; 064e0: v_dual_lshlrev_b32 v34, 16, v53 :: v_dual_bitop2_b32 v35, s2, v53 bitop3:0x40
    dd 0xcc5d0002, 0x1c0a7122    ; 064ec: v_wmma_f32_16x16x4_f32 v[2:9], v[34:35], v[56:57], v[2:9]
    dd 0xbf870003    ; 064f4: s_delay_alu instid0(VALU_DEP_3)
    dd 0xcc5d000a, 0x1c2a6122    ; 064f8: v_wmma_f32_16x16x4_f32 v[10:17], v[34:35], v[48:49], v[10:17]
    dd 0xbf88ff87    ; 06500: s_wait_alu depctr_vm_vsrc(1)
    dd 0x16023eff, 0x00000300    ; 06504: v_mul_u32_u24_e32 v1, 0x300, v31
    dd 0xbf88ff83    ; 0650c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x303c4082    ; 06510: v_lshlrev_b32_e32 v30, 2, v32
    dd 0xd44c0002, 0x02024088    ; 06514: v_cmp_gt_u32_e64 s2, 8, v32
    dd 0xbfc60000    ; 0651c: s_wait_dscnt 0x0
    dd 0xbf870002    ; 06520: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd6550001, 0x047a020d    ; 06524: v_add3_u32 v1, s13, v1, v30
    dd 0xbf880f9f    ; 0652c: s_wait_alu depctr_va_vdst(0)
    dd 0xd8381800, 0x000b0a01    ; 06530: ds_store_2addr_b32 v1, v10, v11 offset1:24
    dd 0xd8384830, 0x000d0c01    ; 06538: ds_store_2addr_b32 v1, v12, v13 offset0:48 offset1:72
    dd 0xd8387860, 0x000f0e01    ; 06540: ds_store_2addr_b32 v1, v14, v15 offset0:96 offset1:120
    dd 0xd838a890, 0x00111001    ; 06548: ds_store_2addr_b32 v1, v16, v17 offset0:144 offset1:168
    dd 0xbe832002    ; 06550: s_and_saveexec_b32 s3, s2
    dd 0xbfa50008    ; 06554: s_cbranch_execz 8
    dd 0xd8382810, 0x00030201    ; 06558: ds_store_2addr_b32 v1, v2, v3 offset0:16 offset1:40
    dd 0xd8385840, 0x00050401    ; 06560: ds_store_2addr_b32 v1, v4, v5 offset0:64 offset1:88
    dd 0xd8388870, 0x00070601    ; 06568: ds_store_2addr_b32 v1, v6, v7 offset0:112 offset1:136
    dd 0xd838b8a0, 0x00090801    ; 06570: ds_store_2addr_b32 v1, v8, v9 offset0:160 offset1:184
    dd 0x8c7e037e    ; 06578: s_or_b32 exec_lo, exec_lo, s3
    dd 0xbfc60000    ; 0657c: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 06580: s_barrier_signal -1
    dd 0xbe83007e    ; 06584: s_mov_b32 s3, exec_lo
    dd 0xbf94ffff    ; 06588: s_barrier_wait 0xffff
    dd 0x7d9200ff, 0x0000027f    ; 0658c: v_cmpx_lt_u32_e32 0x27f, v0
    dd 0x8d03037e    ; 06594: s_xor_b32 s3, exec_lo, s3
    dd 0xbf870009    ; 06598: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe832203    ; 0659c: s_or_saveexec_b32 s3, s3
    dd 0x7e680246    ; 065a0: v_mov_b32_e32 v52, s70
    dd 0x8d7e037e    ; 065a4: s_xor_b32 exec_lo, exec_lo, s3
    dd 0xbfa5014e    ; 065a8: s_cbranch_execz 334
    dd 0xbf88ff83    ; 065ac: s_wait_alu depctr_vm_vsrc(0)
    dd 0x160200ff, 0x00000667    ; 065b0: v_mul_u32_u24_e32 v1, 0x667, v0
    dd 0x8b048147    ; 065b8: s_and_b32 s4, s71, 1
    dd 0xbf870499    ; 065bc: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x84058204    ; 065c0: s_lshl_b32 s5, s4, 2
    dd 0x8d068405    ; 065c4: s_xor_b32 s6, s5, 4
    dd 0xbf870091    ; 065c8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x320c0290    ; 065cc: v_lshrrev_b32_e32 v6, 16, v1
    dd 0xd7050001, 0x02015106    ; 065d0: v_mul_lo_u16 v1.l, v6.l, 40
    dd 0xbf870091    ; 065d8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd7040002, 0x02020300    ; 065dc: v_sub_nc_u16 v2.l, v0.l, v1.l
    dd 0x7e02d702    ; 065e4: v_cvt_u32_u16_e32 v1, v2.l
    dd 0x7c720483    ; 065e8: v_cmp_lt_u16_e32 vcc_lo, 3, v2.l
    dd 0xbe85206a    ; 065ec: s_and_saveexec_b32 s5, vcc_lo
    dd 0xbf870009    ; 065f0: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8d05057e    ; 065f4: s_xor_b32 s5, exec_lo, s5
    dd 0xbfa5007f    ; 065f8: s_cbranch_execz 127
    dd 0xd7030002, 0x02018901    ; 065fc: v_add_nc_u16 v2.l, v1.l, -4
    dd 0x16080cff, 0x00000060    ; 06604: v_mul_u32_u24_e32 v4, 0x60, v6
    dd 0xbe87007e    ; 0660c: s_mov_b32 s7, exec_lo
    dd 0xbf870092    ; 06610: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd7624002, 0x0201ff02, 0x000000ff    ; 06614: v_and_b16 v2.h, v2.l, 0xff op_sel:[0,0,1]
    dd 0xd7054802, 0x0201ff02, 0x000000ab    ; 06620: v_mul_lo_u16 v2.h, v2.h, 0xab op_sel:[1,0,1]
    dd 0xbf870091    ; 0662c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd7395002, 0x0202048a    ; 06630: v_lshrrev_b16 v2.h, 10, v2.h op_sel:[0,1,1]
    dd 0xd7050803, 0x02010d02    ; 06638: v_mul_lo_u16 v3.l, v2.h, 6 op_sel:[1,0,0]
    dd 0x7e0ed782    ; 06640: v_cvt_u32_u16_e32 v7, v2.h
    dd 0xbf870092    ; 06644: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd7040002, 0x02020702    ; 06648: v_sub_nc_u16 v2.l, v2.l, v3.l
    dd 0xd7380002, 0x02020482    ; 06650: v_lshlrev_b16 v2.l, 2, v2.l
    dd 0xbe8800ff, 0x000000fc    ; 06658: s_mov_b32 s8, 0xfc
    dd 0xbf870481    ; 06660: s_delay_alu instid0(VALU_DEP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf452081, 0x00070008, 0x02400203    ; 06664: v_dual_lshlrev_b32 v3, 1, v7 :: v_dual_bitop2_b32 v2, s8, v2 bitop3:0x40
    dd 0xbf870111    ; 06670: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd6570003, 0x00110503    ; 06674: v_and_or_b32 v3, v3, 2, s4
    dd 0x30100482    ; 0667c: v_lshlrev_b32_e32 v8, 2, v2
    dd 0xbf870092    ; 06680: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd60b0003, 0x0411ff03, 0x00006c00    ; 06684: v_mad_u32_u24 v3, v3, 0x6c00, v4
    dd 0xd6550009, 0x03fe1103, 0x00028200    ; 06690: v_add3_u32 v9, v3, v8, 0x28200
    dd 0xbf880f9f    ; 0669c: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc0000, 0x02000009    ; 066a0: ds_load_b128 v[2:5], v9
    dd 0xdbfc6c00, 0x0a000009    ; 066a8: ds_load_b128 v[10:13], v9 offset:27648
    dd 0xdbfc1b00, 0x0e000009    ; 066b0: ds_load_b128 v[14:17], v9 offset:6912
    dd 0xdbfc8700, 0x22000009    ; 066b8: ds_load_b128 v[34:37], v9 offset:34560
    dd 0xdbfc3600, 0x26000009    ; 066c0: ds_load_b128 v[38:41], v9 offset:13824
    dd 0xdbfcbd00, 0x2e000009    ; 066c8: ds_load_b128 v[46:49], v9 offset:48384
    dd 0xbfc60005    ; 066d0: s_wait_dscnt 0x5
    dd 0xcc294036, 0x0a010104    ; 066d4: v_pk_add_f32 v[54:55], v[4:5], 0 op_sel_hi:[1,0]
    dd 0xcc294038, 0x0a010102    ; 066dc: v_pk_add_f32 v[56:57], v[2:3], 0 op_sel_hi:[1,0]
    dd 0xbf880f9f    ; 066e4: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfca200, 0x02000009    ; 066e8: ds_load_b128 v[2:5], v9 offset:41472
    dd 0xdbfc5100, 0x32000009    ; 066f0: ds_load_b128 v[50:53], v9 offset:20736
    dd 0xbfc60006    ; 066f8: s_wait_dscnt 0x6
    dd 0xcc29400c, 0x1a021936    ; 066fc: v_pk_add_f32 v[12:13], v[54:55], v[12:13]
    dd 0xcc29400a, 0x1a021538    ; 06704: v_pk_add_f32 v[10:11], v[56:57], v[10:11]
    dd 0xbfc60005    ; 0670c: s_wait_dscnt 0x5
    dd 0xbf870112    ; 06710: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc29400c, 0x1a02210c    ; 06714: v_pk_add_f32 v[12:13], v[12:13], v[16:17]
    dd 0xcc29400a, 0x1a021d0a    ; 0671c: v_pk_add_f32 v[10:11], v[10:11], v[14:15]
    dd 0xbfc60004    ; 06724: s_wait_dscnt 0x4
    dd 0xbf870112    ; 06728: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc29400c, 0x1a02490c    ; 0672c: v_pk_add_f32 v[12:13], v[12:13], v[36:37]
    dd 0xcc29400a, 0x1a02450a    ; 06734: v_pk_add_f32 v[10:11], v[10:11], v[34:35]
    dd 0xbfc60003    ; 0673c: s_wait_dscnt 0x3
    dd 0xbf870112    ; 06740: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc29400c, 0x1a02510c    ; 06744: v_pk_add_f32 v[12:13], v[12:13], v[40:41]
    dd 0xcc29400a, 0x1a024d0a    ; 0674c: v_pk_add_f32 v[10:11], v[10:11], v[38:39]
    dd 0xbfc60001    ; 06754: s_wait_dscnt 0x1
    dd 0xbf870112    ; 06758: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc294004, 0x1a02090c    ; 0675c: v_pk_add_f32 v[4:5], v[12:13], v[4:5]
    dd 0xcc294002, 0x1a02050a    ; 06764: v_pk_add_f32 v[2:3], v[10:11], v[2:3]
    dd 0xbfc60000    ; 0676c: s_wait_dscnt 0x0
    dd 0xbf870112    ; 06770: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc294004, 0x1a026904    ; 06774: v_pk_add_f32 v[4:5], v[4:5], v[52:53]
    dd 0xcc294002, 0x1a026502    ; 0677c: v_pk_add_f32 v[2:3], v[2:3], v[50:51]
    dd 0xbf870112    ; 06784: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc294004, 0x1a026104    ; 06788: v_pk_add_f32 v[4:5], v[4:5], v[48:49]
    dd 0xcc294002, 0x1a025d02    ; 06790: v_pk_add_f32 v[2:3], v[2:3], v[46:47]
    dd 0x7d72028f    ; 06798: v_cmpx_lt_u16_e32 15, v1.l
    dd 0xbfa50015    ; 0679c: s_cbranch_execz 21
    dd 0x9608ff06, 0x00006c00    ; 067a0: s_mul_i32 s8, s6, 0x6c00
    dd 0xbf870499    ; 067a8: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8108ff08, 0x00028200    ; 067ac: s_add_co_i32 s8, s8, 0x28200
    dd 0xd60b0002, 0x0021ff07, 0x00001b00    ; 067b4: v_mad_u32_u24 v2, v7, 0x1b00, s8
    dd 0xbf870091    ; 067c0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd60b0002, 0x0409ff06, 0x00000060    ; 067c4: v_mad_u32_u24 v2, v6, 0x60, v2
    dd 0xd6550004, 0x03fe1102, 0xffffca00    ; 067d0: v_add3_u32 v4, v2, v8, 0xffffca00
    dd 0xbf880f9f    ; 067dc: s_wait_alu depctr_va_vdst(0)
    dd 0xd8dc0100, 0x02000004    ; 067e0: ds_load_2addr_b32 v[2:3], v4 offset1:1
    dd 0xbf88ff83    ; 067e8: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd8dc0302, 0x04000004    ; 067ec: ds_load_2addr_b32 v[4:5], v4 offset0:2 offset1:3
    dd 0x8c7e077e    ; 067f4: s_or_b32 exec_lo, exec_lo, s7
    dd 0xbe853005    ; 067f8: s_and_not1_saveexec_b32 s5, s5
    dd 0xbfa5009b    ; 067fc: s_cbranch_execz 155
    dd 0xbe87007e    ; 06800: s_mov_b32 s7, exec_lo
    dd 0x7d7a0280    ; 06804: v_cmpx_ne_u16_e32 0, v1.l
    dd 0x8d07077e    ; 06808: s_xor_b32 s7, exec_lo, s7
    dd 0xbfa5003e    ; 0680c: s_cbranch_execz 62
    dd 0xbfc60000    ; 06810: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 06814: s_wait_alu depctr_vm_vsrc(0)
    dd 0xca100080, 0x05040080    ; 06818: v_dual_mov_b32 v5, 0 :: v_dual_mov_b32 v4, 0
    dd 0xca100080, 0x03020080    ; 06820: v_dual_mov_b32 v3, 0 :: v_dual_mov_b32 v2, 0
    dd 0xbe88007e    ; 06828: s_mov_b32 s8, exec_lo
    dd 0xbf068004    ; 0682c: s_cmp_eq_u32 s4, 0
    dd 0xbfa1001c    ; 06830: s_cbranch_scc0 28
    dd 0x7d740281    ; 06834: v_cmpx_eq_u16_e32 1, v1.l
    dd 0xbfa50032    ; 06838: s_cbranch_execz 50
    dd 0x30040c83    ; 0683c: v_lshlrev_b32_e32 v2, 3, v6
    dd 0xbf870091    ; 06840: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6560002, 0x04091206    ; 06844: v_lshl_or_b32 v2, s6, 9, v2
    dd 0x4a0e04ff, 0x00049e00    ; 0684c: v_add_nc_u32_e32 v7, 0x49e00, v2
    dd 0xbf880f9f    ; 06854: s_wait_alu depctr_va_vdst(0)
    dd 0xd9dc1000, 0x02000007    ; 06858: ds_load_2addr_b64 v[2:5], v7 offset1:16
    dd 0xd9dc3020, 0x08000007    ; 06860: ds_load_2addr_b64 v[8:11], v7 offset0:32 offset1:48
    dd 0xbfc60001    ; 06868: s_wait_dscnt 0x1
    dd 0xcc294002, 0x0a010102    ; 0686c: v_pk_add_f32 v[2:3], v[2:3], 0 op_sel_hi:[1,0]
    dd 0xbf870131    ; 06874: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0xcc294002, 0x1a020902    ; 06878: v_pk_add_f32 v[2:3], v[2:3], v[4:5]
    dd 0x7e0a0280    ; 06880: v_mov_b32_e32 v5, 0
    dd 0xbfc60000    ; 06884: s_wait_dscnt 0x0
    dd 0xcc294002, 0x1a021102    ; 06888: v_pk_add_f32 v[2:3], v[2:3], v[8:9]
    dd 0xbf870112    ; 06890: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x7e080305    ; 06894: v_mov_b32_e32 v4, v5
    dd 0xcc294002, 0x1a021502    ; 06898: v_pk_add_f32 v[2:3], v[2:3], v[10:11]
    dd 0xbfa00018    ; 068a0: s_branch 24
    dd 0x7d7a0283    ; 068a4: v_cmpx_ne_u16_e32 3, v1.l
    dd 0xbfa50016    ; 068a8: s_cbranch_execz 22
    dd 0x84068906    ; 068ac: s_lshl_b32 s6, s6, 9
    dd 0xbf870499    ; 068b0: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8106ff06, 0x00049e00    ; 068b4: s_add_co_i32 s6, s6, 0x49e00
    dd 0xd6560002, 0x00190706    ; 068bc: v_lshl_or_b32 v2, v6, 3, s6
    dd 0xbf870091    ; 068c4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6460003, 0x04090501    ; 068c8: v_lshl_add_u32 v3, v1, 2, v2
    dd 0x4a0406c4    ; 068d0: v_add_nc_u32_e32 v2, -4, v3
    dd 0xbf881f9f    ; 068d4: s_wait_alu depctr_va_vdst(1)
    dd 0xd8dc3f1f, 0x08000003    ; 068d8: ds_load_2addr_b32 v[8:9], v3 offset0:31 offset1:63
    dd 0xbf880f9f    ; 068e0: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d80000, 0x02000002    ; 068e4: ds_load_b32 v2, v2
    dd 0xd8d8017c, 0x05000003    ; 068ec: ds_load_b32 v5, v3 offset:380
    dd 0xbfc60002    ; 068f4: s_wait_dscnt 0x2
    dd 0xbf88ff83    ; 068f8: s_wait_alu depctr_vm_vsrc(0)
    dd 0xca100109, 0x04020108    ; 068fc: v_dual_mov_b32 v4, v9 :: v_dual_mov_b32 v3, v8
    dd 0x8c7e087e    ; 06904: s_or_b32 exec_lo, exec_lo, s8
    dd 0xbe863007    ; 06908: s_and_not1_saveexec_b32 s6, s7
    dd 0xbfa50056    ; 0690c: s_cbranch_execz 86
    dd 0xbfc60001    ; 06910: s_wait_dscnt 0x1
    dd 0x30040c83    ; 06914: v_lshlrev_b32_e32 v2, 3, v6
    dd 0xbf8700a1    ; 06918: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd6560002, 0x04091204    ; 0691c: v_lshl_or_b32 v2, s4, 9, v2
    dd 0xbf88ff83    ; 06924: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a0e04ff, 0x00049e00    ; 06928: v_add_nc_u32_e32 v7, 0x49e00, v2
    dd 0xbfc60000    ; 06930: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 06934: s_wait_alu depctr_va_vdst(0)
    dd 0xd9dc1000, 0x02000007    ; 06938: ds_load_2addr_b64 v[2:5], v7 offset1:16
    dd 0xd9dc9080, 0x08000007    ; 06940: ds_load_2addr_b64 v[8:11], v7 offset0:128 offset1:144
    dd 0xd9dc3020, 0x0c000007    ; 06948: ds_load_2addr_b64 v[12:15], v7 offset0:32 offset1:48
    dd 0xd9dcb0a0, 0x22000007    ; 06950: ds_load_2addr_b64 v[34:37], v7 offset0:160 offset1:176
    dd 0xd9dc5040, 0x26000007    ; 06958: ds_load_2addr_b64 v[38:41], v7 offset0:64 offset1:80
    dd 0xd9dcd0c0, 0x2e000007    ; 06960: ds_load_2addr_b64 v[46:49], v7 offset0:192 offset1:208
    dd 0xd9dc7060, 0x32000007    ; 06968: ds_load_2addr_b64 v[50:53], v7 offset0:96 offset1:112
    dd 0xbfc60005    ; 06970: s_wait_dscnt 0x5
    dd 0xcf104080, 0x00020080, 0x08000802    ; 06974: v_dual_add_f32 v2, 0, v2 :: v_dual_add_f32 v8, 0, v8
    dd 0xcf104080, 0x00030080, 0x09000903    ; 06980: v_dual_add_f32 v3, 0, v3 :: v_dual_add_f32 v9, 0, v9
    dd 0xbf870112    ; 0698c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcf104102, 0x00040108, 0x08000a10    ; 06990: v_dual_add_f32 v16, v2, v4 :: v_dual_add_f32 v8, v8, v10
    dd 0xc9080b03, 0x0a081709    ; 0699c: v_dual_add_f32 v10, v3, v5 :: v_dual_add_f32 v9, v9, v11
    dd 0xbf880f9f    ; 069a4: s_wait_alu depctr_va_vdst(0)
    dd 0xd9dcf0e0, 0x02000007    ; 069a8: ds_load_2addr_b64 v[2:5], v7 offset0:224 offset1:240
    dd 0xbfc60005    ; 069b0: s_wait_dscnt 0x5
    dd 0xbf88ff83    ; 069b4: s_wait_alu depctr_vm_vsrc(0)
    dd 0x060e1910    ; 069b8: v_add_f32_e32 v7, v16, v12
    dd 0xbfc60004    ; 069bc: s_wait_dscnt 0x4
    dd 0xcf104108, 0x0022010a, 0x0a000d08    ; 069c0: v_dual_add_f32 v8, v8, v34 :: v_dual_add_f32 v10, v10, v13
    dd 0xbf870112    ; 069cc: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcf104109, 0x00230107, 0x07000e09    ; 069d0: v_dual_add_f32 v9, v9, v35 :: v_dual_add_f32 v7, v7, v14
    dd 0xcf104108, 0x0024010a, 0x0a000f08    ; 069dc: v_dual_add_f32 v8, v8, v36 :: v_dual_add_f32 v10, v10, v15
    dd 0xbfc60003    ; 069e8: s_wait_dscnt 0x3
    dd 0xbf870122    ; 069ec: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xcf104109, 0x00250107, 0x07002609    ; 069f0: v_dual_add_f32 v9, v9, v37 :: v_dual_add_f32 v7, v7, v38
    dd 0xbfc60002    ; 069fc: s_wait_dscnt 0x2
    dd 0xcf104108, 0x002e010a, 0x0a002708    ; 06a00: v_dual_add_f32 v8, v8, v46 :: v_dual_add_f32 v10, v10, v39
    dd 0xbf870112    ; 06a0c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcf104109, 0x002f0107, 0x07002809    ; 06a10: v_dual_add_f32 v9, v9, v47 :: v_dual_add_f32 v7, v7, v40
    dd 0xcf104108, 0x0030010a, 0x0a002908    ; 06a1c: v_dual_add_f32 v8, v8, v48 :: v_dual_add_f32 v10, v10, v41
    dd 0xbfc60001    ; 06a28: s_wait_dscnt 0x1
    dd 0xbf870122    ; 06a2c: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xcf104109, 0x00310107, 0x07003209    ; 06a30: v_dual_add_f32 v9, v9, v49 :: v_dual_add_f32 v7, v7, v50
    dd 0xbfc60000    ; 06a3c: s_wait_dscnt 0x0
    dd 0xcf104108, 0x0002010a, 0x0a003308    ; 06a40: v_dual_add_f32 v8, v8, v2 :: v_dual_add_f32 v10, v10, v51
    dd 0xbf870112    ; 06a4c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xc9080709, 0x09026907    ; 06a50: v_dual_add_f32 v9, v9, v3 :: v_dual_add_f32 v2, v7, v52
    dd 0xc9080908, 0x03046b0a    ; 06a58: v_dual_add_f32 v3, v8, v4 :: v_dual_add_f32 v4, v10, v53
    dd 0xbf870002    ; 06a60: s_delay_alu instid0(VALU_DEP_2)
    dd 0x060a0b09    ; 06a64: v_add_f32_e32 v5, v9, v5
    dd 0x8c7e067e    ; 06a68: s_or_b32 exec_lo, exec_lo, s6
    dd 0xbf8700b9    ; 06a6c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(VALU_DEP_1)
    dd 0x8c7e057e    ; 06a70: s_or_b32 exec_lo, exec_lo, s5
    dd 0x4a0c0c45    ; 06a74: v_add_nc_u32_e32 v6, s69, v6
    dd 0xbe84007e    ; 06a78: s_mov_b32 s4, exec_lo
    dd 0x7d880c46    ; 06a7c: v_cmpx_gt_i32_e32 s70, v6
    dd 0xbfa50015    ; 06a80: s_cbranch_execz 21
    dd 0xf4102180, 0xf80000a8    ; 06a84: s_load_b64 s[6:7], s[0:1], 0xa8 nv
    dd 0xbf88ff83    ; 06a8c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xca220080, 0x09080284    ; 06a90: v_dual_mov_b32 v9, 0 :: v_dual_lshlrev_b32 v8, 4, v1
    dd 0xbfc70000    ; 06a98: s_wait_kmcnt 0x0
    dd 0xd6fa0006, 0x0019ff06, 0x00002800    ; 06a9c: v_mad_nc_u64_u32 v[6:7], v6, 0x2800, s[6:7]
    dd 0x9606ff44, 0x00000280    ; 06aa8: s_mul_i32 s6, s68, 0x280
    dd 0xbe870080    ; 06ab0: s_mov_b32 s7, 0
    dd 0xbf870481    ; 06ab4: s_delay_alu instid0(VALU_DEP_1) | instid1(SALU_CYCLE_1)
    dd 0x500c0c06    ; 06ab8: v_add_nc_u64_e32 v[6:7], s[6:7], v[6:7]
    dd 0xbf870001    ; 06abc: s_delay_alu instid0(VALU_DEP_1)
    dd 0x500c1106    ; 06ac0: v_add_nc_u64_e32 v[6:7], v[6:7], v[8:9]
    dd 0xbfc60000    ; 06ac4: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 06ac8: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x01000000, 0x00000006    ; 06acc: global_store_b128 v[6:7], v[2:5], off
    dd 0xbfc50000    ; 06ad8: s_wait_xcnt 0x0
    dd 0x8c7e047e    ; 06adc: s_or_b32 exec_lo, exec_lo, s4
    dd 0x7e680246    ; 06ae0: v_mov_b32_e32 v52, s70
    dd 0x8c7e037e    ; 06ae4: s_or_b32 exec_lo, exec_lo, s3
    dd 0xbf068080    ; 06ae8: s_cmp_eq_u32 0, 0
    dd 0xbfc90000    ; 06aec: s_wait_storecnt_dscnt 0x0
    dd 0xbe804fc1    ; 06af0: s_barrier_signal_isfirst -1
    dd 0xbe8300ff, 0xffff0000    ; 06af4: s_mov_b32 s3, 0xffff0000
    dd 0xbf8704a9    ; 06afc: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x00120003, 0x57401256    ; 06b00: v_dual_lshlrev_b32 v86, 16, v18 :: v_dual_bitop2_b32 v87, s3, v18 bitop3:0x40
    dd 0xbe8300ff, 0xffff0000    ; 06b0c: s_mov_b32 s3, 0xffff0000
    dd 0xcf452090, 0x00130003, 0x59401358    ; 06b14: v_dual_lshlrev_b32 v88, 16, v19 :: v_dual_bitop2_b32 v89, s3, v19 bitop3:0x40
    dd 0xbe8300ff, 0xffff0000    ; 06b20: s_mov_b32 s3, 0xffff0000
    dd 0xbf8704a9    ; 06b28: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x00140003, 0x5b40145a    ; 06b2c: v_dual_lshlrev_b32 v90, 16, v20 :: v_dual_bitop2_b32 v91, s3, v20 bitop3:0x40
    dd 0xbe8300ff, 0xffff0000    ; 06b38: s_mov_b32 s3, 0xffff0000
    dd 0xcf452090, 0x00150003, 0x55401554    ; 06b40: v_dual_lshlrev_b32 v84, 16, v21 :: v_dual_bitop2_b32 v85, s3, v21 bitop3:0x40
    dd 0xbe8300ff, 0xffff0000    ; 06b4c: s_mov_b32 s3, 0xffff0000
    dd 0xbf8704a9    ; 06b54: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x00160003, 0x52401651    ; 06b58: v_dual_lshlrev_b32 v81, 16, v22 :: v_dual_bitop2_b32 v82, s3, v22 bitop3:0x40
    dd 0xbe8300ff, 0xffff0000    ; 06b64: s_mov_b32 s3, 0xffff0000
    dd 0xcf452090, 0x00170003, 0x4d401753    ; 06b6c: v_dual_lshlrev_b32 v83, 16, v23 :: v_dual_bitop2_b32 v77, s3, v23 bitop3:0x40
    dd 0xbe8300ff, 0xffff0000    ; 06b78: s_mov_b32 s3, 0xffff0000
    dd 0xbf8704a9    ; 06b80: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x00180003, 0x4f40184e    ; 06b84: v_dual_lshlrev_b32 v78, 16, v24 :: v_dual_bitop2_b32 v79, s3, v24 bitop3:0x40
    dd 0xbe8300ff, 0xffff0000    ; 06b90: s_mov_b32 s3, 0xffff0000
    dd 0xcf452090, 0x00190003, 0x4c401950    ; 06b98: v_dual_lshlrev_b32 v80, 16, v25 :: v_dual_bitop2_b32 v76, s3, v25 bitop3:0x40
    dd 0xbe8300ff, 0xffff0000    ; 06ba4: s_mov_b32 s3, 0xffff0000
    dd 0xbf8704a9    ; 06bac: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x002a0003, 0x4a402a49    ; 06bb0: v_dual_lshlrev_b32 v73, 16, v42 :: v_dual_bitop2_b32 v74, s3, v42 bitop3:0x40
    dd 0xbe8300ff, 0xffff0000    ; 06bbc: s_mov_b32 s3, 0xffff0000
    dd 0xcf452090, 0x002b0003, 0x45402b4b    ; 06bc4: v_dual_lshlrev_b32 v75, 16, v43 :: v_dual_bitop2_b32 v69, s3, v43 bitop3:0x40
    dd 0xbe8300ff, 0xffff0000    ; 06bd0: s_mov_b32 s3, 0xffff0000
    dd 0xbf8704a9    ; 06bd8: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x002c0003, 0x47402c46    ; 06bdc: v_dual_lshlrev_b32 v70, 16, v44 :: v_dual_bitop2_b32 v71, s3, v44 bitop3:0x40
    dd 0xbe8300ff, 0xffff0000    ; 06be8: s_mov_b32 s3, 0xffff0000
    dd 0xcf452090, 0x002d0003, 0x44402d48    ; 06bf0: v_dual_lshlrev_b32 v72, 16, v45 :: v_dual_bitop2_b32 v68, s3, v45 bitop3:0x40
    dd 0xbe8300ff, 0xffff0000    ; 06bfc: s_mov_b32 s3, 0xffff0000
    dd 0xbf8704a9    ; 06c04: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x001a0003, 0x41401a40    ; 06c08: v_dual_lshlrev_b32 v64, 16, v26 :: v_dual_bitop2_b32 v65, s3, v26 bitop3:0x40
    dd 0xbe8300ff, 0xffff0000    ; 06c14: s_mov_b32 s3, 0xffff0000
    dd 0xcf452090, 0x001b0003, 0x3c401b42    ; 06c1c: v_dual_lshlrev_b32 v66, 16, v27 :: v_dual_bitop2_b32 v60, s3, v27 bitop3:0x40
    dd 0xbe8300ff, 0xffff0000    ; 06c28: s_mov_b32 s3, 0xffff0000
    dd 0xbf8704a9    ; 06c30: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x001c0003, 0x3e401c3d    ; 06c34: v_dual_lshlrev_b32 v61, 16, v28 :: v_dual_bitop2_b32 v62, s3, v28 bitop3:0x40
    dd 0xbe8300ff, 0xffff0000    ; 06c40: s_mov_b32 s3, 0xffff0000
    dd 0xcf452090, 0x001d0003, 0x3b401d3f    ; 06c48: v_dual_lshlrev_b32 v63, 16, v29 :: v_dual_bitop2_b32 v59, s3, v29 bitop3:0x40
    dd 0xbf94ffff    ; 06c54: s_barrier_wait 0xffff
    dd 0xbfa10001    ; 06c58: s_cbranch_scc0 1
    dd 0xbe804ec3    ; 06c5c: s_barrier_signal -3
    dd 0x8404812c    ; 06c60: s_lshl_b32 s4, s44, 1
    dd 0x8b037e29    ; 06c64: s_and_b32 s3, s41, exec_lo
    dd 0x98038384    ; 06c68: s_cselect_b32 s3, 4, 3
    dd 0xbf850001    ; 06c6c: s_clause 0x1
    dd 0xf4102200, 0xf8000078    ; 06c70: s_load_b64 s[8:9], s[0:1], 0x78 nv
    dd 0xf4102180, 0xf80000a8    ; 06c78: s_load_b64 s[6:7], s[0:1], 0xa8 nv
    dd 0x36740083    ; 06c80: v_and_b32_e32 v58, 3, v0
    dd 0x8b057e2b    ; 06c84: s_and_b32 s5, s43, exec_lo
    dd 0x98038203    ; 06c88: s_cselect_b32 s3, s3, 2
    dd 0x8b057e2f    ; 06c8c: s_and_b32 s5, s47, exec_lo
    dd 0x98038103    ; 06c90: s_cselect_b32 s3, s3, 1
    dd 0xbe850080    ; 06c94: s_mov_b32 s5, 0
    dd 0x7c987403    ; 06c98: v_cmp_gt_u32_e32 vcc_lo, s3, v58
    dd 0xbf94fffd    ; 06c9c: s_barrier_wait 0xfffd
    dd 0xee0ac07c, 0x00040000, 0x00000000    ; 06ca0: global_inv scope:SCOPE_SE
    dd 0x84038343    ; 06cac: s_lshl_b32 s3, s67, 3
    dd 0xbf0ac042    ; 06cb0: s_cmp_lt_u32 s66, 64
    dd 0xcf248080, 0x6a3a0080, 0x26000000    ; 06cb4: v_dual_cndmask_b32 v0, 0, v58, vcc_lo :: v_dual_mov_b32 v38, 0
    dd 0xcf208080, 0x00000080, 0x1d000029    ; 06cc0: v_dual_mov_b32 v41, 0 :: v_dual_mov_b32 v29, 0
    dd 0xca100080, 0x21220080    ; 06ccc: v_dual_mov_b32 v33, 0 :: v_dual_mov_b32 v34, 0
    dd 0xbf870003    ; 06cd4: s_delay_alu instid0(VALU_DEP_3)
    dd 0x4a00002e    ; 06cd8: v_add_nc_u32_e32 v0, s46, v0
    dd 0xbfc70000    ; 06cdc: s_wait_kmcnt 0x0
    dd 0xa9840408    ; 06ce0: s_add_nc_u64 s[4:5], s[8:9], s[4:5]
    dd 0xcf208080, 0x00000080, 0x28000024    ; 06ce4: v_dual_mov_b32 v36, 0 :: v_dual_mov_b32 v40, 0
    dd 0x50bd2404    ; 06cf0: v_add_nc_u64_e32 v[94:95], s[4:5], v[146:147]
    dd 0xd6fb001a, 0x0019ff00, 0x00002800    ; 06cf4: v_mad_nc_i64_i32 v[26:27], v0, 0x2800, s[6:7]
    dd 0x980480c1    ; 06d00: s_cselect_b32 s4, -1, 0
    dd 0x8c054445    ; 06d04: s_or_b32 s5, s69, s68
    dd 0xcf208080, 0x00000080, 0x2e00002a    ; 06d08: v_dual_mov_b32 v42, 0 :: v_dual_mov_b32 v46, 0
    dd 0xbf881f83    ; 06d14: s_wait_alu depctr_va_vdst(1) depctr_vm_vsrc(0)
    dd 0xee05c07c, 0x00000000, 0x0000005e    ; 06d18: global_load_b128 v[0:3], v[94:95], off
    dd 0xbf850001    ; 06d24: s_clause 0x1
    dd 0xee05c07c, 0x00000006, 0x0002801a    ; 06d28: global_load_b128 v[6:9], v[26:27], off offset:640
    dd 0xee05c07c, 0x00000012, 0x0002a01a    ; 06d34: global_load_b128 v[18:21], v[26:27], off offset:672
    dd 0xbfc00001    ; 06d40: s_wait_loadcnt 0x1
    dd 0xbf850004    ; 06d44: s_clause 0x4
    dd 0xee05c07c, 0x00000004, 0x0007801a    ; 06d48: global_load_b128 v[4:7], v[26:27], off offset:1920
    dd 0xee05c07c, 0x0000000a, 0x0007a01a    ; 06d54: global_load_b128 v[10:13], v[26:27], off offset:1952
    dd 0xee05c07c, 0x00000016, 0x0000001a    ; 06d60: global_load_b128 v[22:25], v[26:27], off
    dd 0xee05007c, 0x0000005c, 0x0000141a    ; 06d6c: global_load_b32 v92, v[26:27], off offset:20
    dd 0xee05c07c, 0x0000000e, 0x0005001a    ; 06d78: global_load_b128 v[14:17], v[26:27], off offset:1280
    dd 0xbfc00000    ; 06d84: s_wait_loadcnt 0x0
    dd 0xee05007c, 0x0000000f, 0x0005141a    ; 06d88: global_load_b32 v15, v[26:27], off offset:1300
    dd 0x301c3e82    ; 06d94: v_lshlrev_b32_e32 v14, 2, v31
    dd 0x81050305    ; 06d98: s_add_co_i32 s5, s5, s3
    dd 0xbe8800ff, 0x7fc00000    ; 06d9c: s_mov_b32 s8, 0x7fc00000
    dd 0xbf8701d9    ; 06da4: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_4) | instid1(VALU_DEP_3)
    dd 0xcf208008, 0x00000080, 0x2300001f    ; 06da8: v_dual_mov_b32 v31, s8 :: v_dual_mov_b32 v35, 0
    dd 0x7c826805    ; 06db4: v_cmp_lt_i32_e32 vcc_lo, s5, v52
    dd 0xd6580004, 0x04388803    ; 06db8: v_or3_b32 v4, s3, s68, v14
    dd 0xcf208080, 0x00000080, 0x27000025    ; 06dc0: v_dual_mov_b32 v37, 0 :: v_dual_mov_b32 v39, 0
    dd 0xca100080, 0x2c2e0080    ; 06dcc: v_dual_mov_b32 v44, 0 :: v_dual_mov_b32 v47, 0
    dd 0xcf408045, 0x00040080, 0x31000039    ; 06dd4: v_dual_add_nc_u32 v57, s69, v4 :: v_dual_mov_b32 v49, 0
    dd 0xcf208080, 0x00000080, 0x2b000033    ; 06de0: v_dual_mov_b32 v51, 0 :: v_dual_mov_b32 v43, 0
    dd 0x7e5a0280    ; 06dec: v_mov_b32_e32 v45, 0
    dd 0xbf870003    ; 06df0: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd4410003, 0x02026939    ; 06df4: v_cmp_lt_i32_e64 s3, v57, v52
    dd 0xca100080, 0x30340080    ; 06dfc: v_dual_mov_b32 v48, 0 :: v_dual_mov_b32 v53, 0
    dd 0xca100080, 0x37380080    ; 06e04: v_dual_mov_b32 v55, 0 :: v_dual_mov_b32 v56, 0
    dd 0xcf208080, 0x00000080, 0x36000032    ; 06e0c: v_dual_mov_b32 v50, 0 :: v_dual_mov_b32 v54, 0
    dd 0xca100080, 0x17160080    ; 06e18: v_dual_mov_b32 v23, 0 :: v_dual_mov_b32 v22, 0
    dd 0x7e860280    ; 06e20: v_mov_b32_e32 v67, 0
    dd 0x8b086a04    ; 06e24: s_and_b32 s8, s4, vcc_lo
    dd 0xbfc50000    ; 06e28: s_wait_xcnt 0x0
    dd 0xbe842008    ; 06e2c: s_and_saveexec_b32 s4, s8
    dd 0xbfa5014b    ; 06e30: s_cbranch_execz 331
    dd 0xcf208080, 0x00000080, 0x2300001d    ; 06e34: v_dual_mov_b32 v29, 0 :: v_dual_mov_b32 v35, 0
    dd 0xca100080, 0x26280080    ; 06e40: v_dual_mov_b32 v38, 0 :: v_dual_mov_b32 v41, 0
    dd 0xca100080, 0x21220080    ; 06e48: v_dual_mov_b32 v33, 0 :: v_dual_mov_b32 v34, 0
    dd 0xcf208080, 0x00000080, 0x28000024    ; 06e50: v_dual_mov_b32 v36, 0 :: v_dual_mov_b32 v40, 0
    dd 0xcf208080, 0x00000080, 0x2e00002a    ; 06e5c: v_dual_mov_b32 v42, 0 :: v_dual_mov_b32 v46, 0
    dd 0xcf208080, 0x00000080, 0x27000025    ; 06e68: v_dual_mov_b32 v37, 0 :: v_dual_mov_b32 v39, 0
    dd 0xca100080, 0x2c2e0080    ; 06e74: v_dual_mov_b32 v44, 0 :: v_dual_mov_b32 v47, 0
    dd 0xcf208080, 0x00000080, 0x33000031    ; 06e7c: v_dual_mov_b32 v49, 0 :: v_dual_mov_b32 v51, 0
    dd 0xcf208080, 0x00000080, 0x2d00002b    ; 06e88: v_dual_mov_b32 v43, 0 :: v_dual_mov_b32 v45, 0
    dd 0xca100080, 0x30340080    ; 06e94: v_dual_mov_b32 v48, 0 :: v_dual_mov_b32 v53, 0
    dd 0xca100080, 0x37380080    ; 06e9c: v_dual_mov_b32 v55, 0 :: v_dual_mov_b32 v56, 0
    dd 0xcf208080, 0x00000080, 0x36000032    ; 06ea4: v_dual_mov_b32 v50, 0 :: v_dual_mov_b32 v54, 0
    dd 0xbe8500ff, 0x7fc00000    ; 06eb0: s_mov_b32 s5, 0x7fc00000
    dd 0xbf870009    ; 06eb8: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf208005, 0x00000080, 0x4300001f    ; 06ebc: v_dual_mov_b32 v31, s5 :: v_dual_mov_b32 v67, 0
    dd 0xbe852003    ; 06ec8: s_and_saveexec_b32 s5, s3
    dd 0xbfa50113    ; 06ecc: s_cbranch_execz 275
    dd 0xd6fa0004, 0x0019ff39, 0x00002800    ; 06ed0: v_mad_nc_u64_u32 v[4:5], v57, 0x2800, s[6:7]
    dd 0x7e3e0280    ; 06edc: v_mov_b32_e32 v31, 0
    dd 0xbf870001    ; 06ee0: s_delay_alu instid0(VALU_DEP_1)
    dd 0x502c3d04    ; 06ee4: v_add_nc_u64_e32 v[22:23], v[4:5], v[30:31]
    dd 0x7e3e02ff, 0x7fc00000    ; 06ee8: v_mov_b32_e32 v31, 0x7fc00000
    dd 0xbf881f9f    ; 06ef0: s_wait_alu depctr_va_vdst(1)
    dd 0xbf850017    ; 06ef4: s_clause 0x17
    dd 0xee05007c, 0x00000036, 0x00006016    ; 06ef8: global_load_b32 v54, v[22:23], off offset:96
    dd 0xee05007c, 0x00000032, 0x0000c016    ; 06f04: global_load_b32 v50, v[22:23], off offset:192
    dd 0xee05007c, 0x00000038, 0x00012016    ; 06f10: global_load_b32 v56, v[22:23], off offset:288
    dd 0xee05007c, 0x00000037, 0x00018016    ; 06f1c: global_load_b32 v55, v[22:23], off offset:384
    dd 0xee05007c, 0x00000035, 0x0001e016    ; 06f28: global_load_b32 v53, v[22:23], off offset:480
    dd 0xee05007c, 0x00000030, 0x00024016    ; 06f34: global_load_b32 v48, v[22:23], off offset:576
    dd 0xee05007c, 0x0000002d, 0x0002e016    ; 06f40: global_load_b32 v45, v[22:23], off offset:736
    dd 0xee05007c, 0x0000002b, 0x00034016    ; 06f4c: global_load_b32 v43, v[22:23], off offset:832
    dd 0xee05007c, 0x00000033, 0x0003a016    ; 06f58: global_load_b32 v51, v[22:23], off offset:928
    dd 0xee05007c, 0x00000031, 0x00040016    ; 06f64: global_load_b32 v49, v[22:23], off offset:1024
    dd 0xee05007c, 0x0000002f, 0x00046016    ; 06f70: global_load_b32 v47, v[22:23], off offset:1120
    dd 0xee05007c, 0x0000002c, 0x0004c016    ; 06f7c: global_load_b32 v44, v[22:23], off offset:1216
    dd 0xee05007c, 0x00000027, 0x00056016    ; 06f88: global_load_b32 v39, v[22:23], off offset:1376
    dd 0xee05007c, 0x00000025, 0x0005c016    ; 06f94: global_load_b32 v37, v[22:23], off offset:1472
    dd 0xee05007c, 0x0000002e, 0x00062016    ; 06fa0: global_load_b32 v46, v[22:23], off offset:1568
    dd 0xee05007c, 0x0000002a, 0x00068016    ; 06fac: global_load_b32 v42, v[22:23], off offset:1664
    dd 0xee05007c, 0x00000028, 0x0006e016    ; 06fb8: global_load_b32 v40, v[22:23], off offset:1760
    dd 0xee05007c, 0x00000024, 0x00074016    ; 06fc4: global_load_b32 v36, v[22:23], off offset:1856
    dd 0xee05007c, 0x00000022, 0x0007e016    ; 06fd0: global_load_b32 v34, v[22:23], off offset:2016
    dd 0xee05007c, 0x00000021, 0x00084016    ; 06fdc: global_load_b32 v33, v[22:23], off offset:2112
    dd 0xee05007c, 0x00000029, 0x0008a016    ; 06fe8: global_load_b32 v41, v[22:23], off offset:2208
    dd 0xee05007c, 0x00000026, 0x00090016    ; 06ff4: global_load_b32 v38, v[22:23], off offset:2304
    dd 0xee05007c, 0x00000023, 0x00096016    ; 07000: global_load_b32 v35, v[22:23], off offset:2400
    dd 0xee05007c, 0x0000001d, 0x0009c016    ; 0700c: global_load_b32 v29, v[22:23], off offset:2496
    dd 0xbfc50000    ; 07018: s_wait_xcnt 0x0
    dd 0xbe892002    ; 0701c: s_and_saveexec_b32 s9, s2
    dd 0xbfa5007f    ; 07020: s_cbranch_execz 127
    dd 0xbf88ff9b    ; 07024: s_wait_alu depctr_vm_vsrc(6)
    dd 0xbf850002    ; 07028: s_clause 0x2
    dd 0xee05007c, 0x0000001a, 0x00010016    ; 0702c: global_load_b32 v26, v[22:23], off offset:256
    dd 0xee05007c, 0x0000001b, 0x00038016    ; 07038: global_load_b32 v27, v[22:23], off offset:896
    dd 0xee05007c, 0x0000001c, 0x00016016    ; 07044: global_load_b32 v28, v[22:23], off offset:352
    dd 0xbf880f9f    ; 07050: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850013    ; 07054: s_clause 0x13
    dd 0xee05007c, 0x0000001f, 0x0003e016    ; 07058: global_load_b32 v31, v[22:23], off offset:992
    dd 0xee05007c, 0x00000043, 0x0001c016    ; 07064: global_load_b32 v67, v[22:23], off offset:448
    dd 0xee05007c, 0x0000005d, 0x00060016    ; 07070: global_load_b32 v93, v[22:23], off offset:1536
    dd 0xee05007c, 0x0000005e, 0x00044016    ; 0707c: global_load_b32 v94, v[22:23], off offset:1088
    dd 0xee05007c, 0x0000005f, 0x00088016    ; 07088: global_load_b32 v95, v[22:23], off offset:2176
    dd 0xee05007c, 0x00000060, 0x00022016    ; 07094: global_load_b32 v96, v[22:23], off offset:544
    dd 0xee05007c, 0x00000061, 0x00004016    ; 070a0: global_load_b32 v97, v[22:23], off offset:64
    dd 0xee05007c, 0x00000062, 0x00066016    ; 070ac: global_load_b32 v98, v[22:23], off offset:1632
    dd 0xee05007c, 0x00000063, 0x0004a016    ; 070b8: global_load_b32 v99, v[22:23], off offset:1184
    dd 0xee05007c, 0x00000064, 0x0000a016    ; 070c4: global_load_b32 v100, v[22:23], off offset:160
    dd 0xee05007c, 0x00000065, 0x0008e016    ; 070d0: global_load_b32 v101, v[22:23], off offset:2272
    dd 0xee05007c, 0x00000066, 0x0006c016    ; 070dc: global_load_b32 v102, v[22:23], off offset:1728
    dd 0xee05007c, 0x00000067, 0x0002c016    ; 070e8: global_load_b32 v103, v[22:23], off offset:704
    dd 0xee05007c, 0x00000068, 0x00094016    ; 070f4: global_load_b32 v104, v[22:23], off offset:2368
    dd 0xee05007c, 0x00000069, 0x00032016    ; 07100: global_load_b32 v105, v[22:23], off offset:800
    dd 0xee05007c, 0x0000006a, 0x00072016    ; 0710c: global_load_b32 v106, v[22:23], off offset:1824
    dd 0xee05007c, 0x0000006b, 0x00054016    ; 07118: global_load_b32 v107, v[22:23], off offset:1344
    dd 0xee05007c, 0x0000006c, 0x0009a016    ; 07124: global_load_b32 v108, v[22:23], off offset:2464
    dd 0xee05007c, 0x0000006d, 0x0005a016    ; 07130: global_load_b32 v109, v[22:23], off offset:1440
    dd 0xee05007c, 0x0000006e, 0x0007c016    ; 0713c: global_load_b32 v110, v[22:23], off offset:1984
    dd 0xbf88ff83    ; 07148: s_wait_alu depctr_vm_vsrc(0)
    dd 0xee05007c, 0x00000016, 0x00082016    ; 0714c: global_load_b32 v22, v[22:23], off offset:2080
    dd 0xbfc00012    ; 07158: s_wait_loadcnt 0x12
    dd 0xbfc50000    ; 0715c: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 07160: s_wait_alu depctr_vm_vsrc(0)
    dd 0xc9083480, 0x171aba80    ; 07164: v_dual_add_f32 v23, 0, v26 :: v_dual_add_f32 v26, 0, v93
    dd 0xbfc0000e    ; 0716c: s_wait_loadcnt 0xe
    dd 0xbf870111    ; 07170: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcf104117, 0x001b0080, 0x1b006117    ; 07174: v_dual_add_f32 v23, v23, v27 :: v_dual_add_f32 v27, 0, v97
    dd 0x0634bf1a    ; 07180: v_add_f32_e32 v26, v26, v95
    dd 0xbfc0000b    ; 07184: s_wait_loadcnt 0xb
    dd 0xbf870092    ; 07188: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf10411c, 0x0017011b, 0x1b006417    ; 0718c: v_dual_add_f32 v23, v28, v23 :: v_dual_add_f32 v27, v27, v100
    dd 0xc9083562, 0x1a162f1f    ; 07198: v_dual_add_f32 v26, v98, v26 :: v_dual_add_f32 v23, v31, v23
    dd 0xbfc0000a    ; 071a0: s_wait_loadcnt 0xa
    dd 0xbf8700a1    ; 071a4: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xc9083565, 0x1a162f43    ; 071a8: v_dual_add_f32 v26, v101, v26 :: v_dual_add_f32 v23, v67, v23
    dd 0xbfc00009    ; 071b0: s_wait_loadcnt 0x9
    dd 0x06343566    ; 071b4: v_add_f32_e32 v26, v102, v26
    dd 0xbfc00007    ; 071b8: s_wait_loadcnt 0x7
    dd 0xbf8700a1    ; 071bc: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xc9082f5e, 0x171a3568    ; 071c0: v_dual_add_f32 v23, v94, v23 :: v_dual_add_f32 v26, v104, v26
    dd 0xbfc00005    ; 071c8: s_wait_loadcnt 0x5
    dd 0xc9082f60, 0x171a356a    ; 071cc: v_dual_add_f32 v23, v96, v23 :: v_dual_add_f32 v26, v106, v26
    dd 0xbfc00003    ; 071d4: s_wait_loadcnt 0x3
    dd 0xbf870091    ; 071d8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xc9082f63, 0x171a356c    ; 071dc: v_dual_add_f32 v23, v99, v23 :: v_dual_add_f32 v26, v108, v26
    dd 0x062e2f1b    ; 071e4: v_add_f32_e32 v23, v27, v23
    dd 0xbf870091    ; 071e8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x062e2f67    ; 071ec: v_add_f32_e32 v23, v103, v23
    dd 0x062e2f69    ; 071f0: v_add_f32_e32 v23, v105, v23
    dd 0xbf8700a1    ; 071f4: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x062e2f6b    ; 071f8: v_add_f32_e32 v23, v107, v23
    dd 0xbfc00002    ; 071fc: s_wait_loadcnt 0x2
    dd 0x062e2f6d    ; 07200: v_add_f32_e32 v23, v109, v23
    dd 0xbf8700a1    ; 07204: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x062e3517    ; 07208: v_add_f32_e32 v23, v23, v26
    dd 0xbfc00001    ; 0720c: s_wait_loadcnt 0x1
    dd 0x062e2f6e    ; 07210: v_add_f32_e32 v23, v110, v23
    dd 0xbfc00000    ; 07214: s_wait_loadcnt 0x0
    dd 0xbf870001    ; 07218: s_delay_alu instid0(VALU_DEP_1)
    dd 0x063e2f16    ; 0721c: v_add_f32_e32 v31, v22, v23
    dd 0x8c7e097e    ; 07220: s_or_b32 exec_lo, exec_lo, s9
    dd 0xbf889f9b    ; 07224: s_wait_alu depctr_va_vdst(9) depctr_vm_vsrc(6)
    dd 0xee05c07c, 0x0000005e, 0x00029004    ; 07228: global_load_b128 v[94:97], v[4:5], off offset:656
    dd 0xbf880f87    ; 07234: s_wait_alu depctr_va_vdst(0) depctr_vm_vsrc(1)
    dd 0xbf850001    ; 07238: s_clause 0x1
    dd 0xee05007c, 0x00000016, 0x00001004    ; 0723c: global_load_b32 v22, v[4:5], off offset:16
    dd 0xee05c07c, 0x00000062, 0x00000004    ; 07248: global_load_b128 v[98:101], v[4:5], off
    dd 0xbfc00000    ; 07254: s_wait_loadcnt 0x0
    dd 0xee05c07c, 0x00000064, 0x00028004    ; 07258: global_load_b128 v[100:103], v[4:5], off offset:640
    dd 0xbfc00000    ; 07264: s_wait_loadcnt 0x0
    dd 0xbf850002    ; 07268: s_clause 0x2
    dd 0xee05c07c, 0x00000066, 0x00079004    ; 0726c: global_load_b128 v[102:105], v[4:5], off offset:1936
    dd 0xee05007c, 0x00000017, 0x00051004    ; 07278: global_load_b32 v23, v[4:5], off offset:1296
    dd 0xee05c07c, 0x0000006a, 0x00050004    ; 07284: global_load_b128 v[106:109], v[4:5], off offset:1280
    dd 0xbfc00000    ; 07290: s_wait_loadcnt 0x0
    dd 0xee05c07c, 0x0000006c, 0x00078004    ; 07294: global_load_b128 v[108:111], v[4:5], off offset:1920
    dd 0xbfc50000    ; 072a0: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 072a4: s_wait_alu depctr_vm_vsrc(0)
    dd 0x060ac480    ; 072a8: v_add_f32_e32 v5, 0, v98
    dd 0xbf870091    ; 072ac: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xc908bd16, 0x04040b63    ; 072b0: v_dual_add_f32 v4, v22, v94 :: v_dual_add_f32 v5, v99, v5
    dd 0x0608095f    ; 072b8: v_add_f32_e32 v4, v95, v4
    dd 0xbf870091    ; 072bc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06080960    ; 072c0: v_add_f32_e32 v4, v96, v4
    dd 0x06080961    ; 072c4: v_add_f32_e32 v4, v97, v4
    dd 0xbf870091    ; 072c8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xc9080905, 0x0404cd17    ; 072cc: v_dual_add_f32 v4, v5, v4 :: v_dual_add_f32 v5, v23, v102
    dd 0x060a0b67    ; 072d4: v_add_f32_e32 v5, v103, v5
    dd 0xbf870091    ; 072d8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x060a0b68    ; 072dc: v_add_f32_e32 v5, v104, v5
    dd 0xc9080964, 0x04040b69    ; 072e0: v_dual_add_f32 v4, v100, v4 :: v_dual_add_f32 v5, v105, v5
    dd 0xbf870091    ; 072e8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06080965    ; 072ec: v_add_f32_e32 v4, v101, v4
    dd 0x0608096a    ; 072f0: v_add_f32_e32 v4, v106, v4
    dd 0xbf870091    ; 072f4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x0608096b    ; 072f8: v_add_f32_e32 v4, v107, v4
    dd 0x06080905    ; 072fc: v_add_f32_e32 v4, v5, v4
    dd 0xbfc00000    ; 07300: s_wait_loadcnt 0x0
    dd 0xbf870091    ; 07304: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x0608096c    ; 07308: v_add_f32_e32 v4, v108, v4
    dd 0x0608096d    ; 0730c: v_add_f32_e32 v4, v109, v4
    dd 0xbf870001    ; 07310: s_delay_alu instid0(VALU_DEP_1)
    dd 0x108608ff, 0x384ccccd    ; 07314: v_mul_f32_e32 v67, 0x384ccccd, v4
    dd 0x8c7e057e    ; 0731c: s_or_b32 exec_lo, exec_lo, s5
    dd 0xf4104300, 0xf8000068    ; 07320: s_load_b128 s[12:15], s[0:1], 0x68 nv
    dd 0x7e080280    ; 07328: v_mov_b32_e32 v4, 0
    dd 0xbfc70000    ; 0732c: s_wait_kmcnt 0x0
    dd 0xbf88ef9f    ; 07330: s_wait_alu depctr_va_vdst(14)
    dd 0xee05000c, 0x00010016, 0x00002020    ; 07334: global_load_b32 v22, v32, s[12:13] offset:32 scale_offset
    dd 0xbf88bf9f    ; 07340: s_wait_alu depctr_va_vdst(11)
    dd 0xee05000c, 0x00010017, 0x00000020    ; 07344: global_load_b32 v23, v32, s[12:13] scale_offset
    dd 0xbf880f8b    ; 07350: s_wait_alu depctr_va_vdst(0) depctr_vm_vsrc(2)
    dd 0xee05800e, 0x0000001a, 0x00000004    ; 07354: global_load_b96 v[26:28], v4, s[14:15]
    dd 0xbfc50000    ; 07360: s_wait_xcnt 0x0
    dd 0x8c7e047e    ; 07364: s_or_b32 exec_lo, exec_lo, s4
    dd 0xbf068080    ; 07368: s_cmp_eq_u32 0, 0
    dd 0xbfc00000    ; 0736c: s_wait_loadcnt 0x0
    dd 0xbe804fc1    ; 07370: s_barrier_signal_isfirst -1
    dd 0xbf94ffff    ; 07374: s_barrier_wait 0xffff
    dd 0xbfa10001    ; 07378: s_cbranch_scc0 1
    dd 0xbe804ec3    ; 0737c: s_barrier_signal -3
    dd 0xbf88ff83    ; 07380: s_wait_alu depctr_vm_vsrc(0)
    dd 0xc908255c, 0x04043080    ; 07384: v_dual_add_f32 v4, v92, v18 :: v_dual_add_f32 v5, 0, v24
    dd 0xbf850001    ; 0738c: s_clause 0x1
    dd 0xf4100240, 0xf80000c0    ; 07390: s_load_b32 s9, s[0:1], 0xc0 nv
    dd 0xf4102280, 0xf8000098    ; 07398: s_load_b64 s[10:11], s[0:1], 0x98 nv
    dd 0xbf94fffd    ; 073a0: s_barrier_wait 0xfffd
    dd 0xc9080913, 0x04040b19    ; 073a4: v_dual_add_f32 v4, v19, v4 :: v_dual_add_f32 v5, v25, v5
    dd 0x30260090    ; 073ac: v_lshlrev_b32_e32 v19, 16, v0
    dd 0xbe8400ff, 0xffff0000    ; 073b0: s_mov_b32 s4, 0xffff0000
    dd 0xbf870482    ; 073b8: s_delay_alu instid0(VALU_DEP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf112114, 0x00040004, 0x12400204    ; 073bc: v_dual_add_f32 v4, v20, v4 :: v_dual_bitop2_b32 v18, s4, v2 bitop3:0x40
    dd 0x362800ff, 0xffff0000    ; 073c8: v_and_b32_e32 v20, 0xffff0000, v0
    dd 0xbf8700a2    ; 073d0: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x06080915    ; 073d4: v_add_f32_e32 v4, v21, v4
    dd 0xbfc00000    ; 073d8: s_wait_loadcnt 0x0
    dd 0xc9080905, 0x0404150f    ; 073dc: v_dual_add_f32 v4, v5, v4 :: v_dual_add_f32 v5, v15, v10
    dd 0x301e0290    ; 073e4: v_lshlrev_b32_e32 v15, 16, v1
    dd 0xbf870092    ; 073e8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x060a0b0b    ; 073ec: v_add_f32_e32 v5, v11, v5
    dd 0x060a0b0c    ; 073f0: v_add_f32_e32 v5, v12, v5
    dd 0xbf870091    ; 073f4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xc9080908, 0x04040b0d    ; 073f8: v_dual_add_f32 v4, v8, v4 :: v_dual_add_f32 v5, v13, v5
    dd 0x06080909    ; 07400: v_add_f32_e32 v4, v9, v4
    dd 0xbe8400ff, 0xffff0000    ; 07404: s_mov_b32 s4, 0xffff0000
    dd 0xbf870481    ; 0740c: s_delay_alu instid0(VALU_DEP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf112110, 0x00040004, 0x10400104    ; 07410: v_dual_add_f32 v4, v16, v4 :: v_dual_bitop2_b32 v16, s4, v1 bitop3:0x40
    dd 0xbf870091    ; 0741c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xc9220911, 0x04100490    ; 07420: v_dual_add_f32 v4, v17, v4 :: v_dual_lshlrev_b32 v17, 16, v2
    dd 0x06080905    ; 07428: v_add_f32_e32 v4, v5, v4
    dd 0xbf870091    ; 0742c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06080906    ; 07430: v_add_f32_e32 v4, v6, v4
    dd 0x06080907    ; 07434: v_add_f32_e32 v4, v7, v4
    dd 0xbf8700a1    ; 07438: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x100808ff, 0x394ccccd    ; 0743c: v_mul_f32_e32 v4, 0x394ccccd, v4
    dd 0xbfc70000    ; 07444: s_wait_kmcnt 0x0
    dd 0x06080809    ; 07448: v_add_f32_e32 v4, s9, v4
    dd 0xbf870121    ; 0744c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x100a08ff, 0x4f800000    ; 07450: v_mul_f32_e32 v5, 0x4f800000, v4
    dd 0x7c2808ff, 0x0f800000    ; 07458: v_cmp_gt_f32_e32 vcc_lo, 0xf800000, v4
    dd 0x02080b04    ; 07460: v_cndmask_b32_e32 v4, v4, v5, vcc_lo
    dd 0xbf8702a1    ; 07464: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(TRANS32_DEP_1)
    dd 0x7e0a6704    ; 07468: v_sqrt_f32_e32 v5, v4
    dd 0x7e000000    ; 0746c: v_nop
    dd 0xcf4100c1, 0x00050081, 0x07000506    ; 07470: v_dual_add_nc_u32 v6, -1, v5 :: v_dual_add_nc_u32 v7, 1, v5
    dd 0xbf870091    ; 0747c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf4d3106, 0x04051307, 0x09040508    ; 07480: v_dual_fma_f32 v8, -v6, v5, v4 :: v_dual_fma_f32 v9, -v7, v5, v4
    dd 0xd4160004, 0x02021080    ; 0748c: v_cmp_ge_f32_e64 s4, 0, v8
    dd 0xbf870191    ; 07494: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd5010005, 0x00120d05    ; 07498: v_cndmask_b32_e64 v5, v5, v6, s4
    dd 0xd4110004, 0x02021280    ; 074a0: v_cmp_lt_f32_e64 s4, 0, v9
    dd 0xbf8700b1    ; 074a8: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_1)
    dd 0xd5010005, 0x00120f05    ; 074ac: v_cndmask_b32_e64 v5, v5, v7, s4
    dd 0xa9843006    ; 074b4: s_add_nc_u64 s[4:5], s[6:7], s[48:49]
    dd 0xa9862c0a    ; 074b8: s_add_nc_u64 s[6:7], s[10:11], s[44:45]
    dd 0x100c0aff, 0x37800000    ; 074bc: v_mul_f32_e32 v6, 0x37800000, v5
    dd 0xbf870121    ; 074c4: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x020a0d05    ; 074c8: v_cndmask_b32_e32 v5, v5, v6, vcc_lo
    dd 0xd47e006a, 0x0201ff04, 0x00000260    ; 074cc: v_cmp_class_f32_e64 vcc_lo, v4, 0x260
    dd 0x02080905    ; 074d8: v_cndmask_b32_e32 v4, v5, v4, vcc_lo
    dd 0xbf870121    ; 074dc: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xd6fc7c05, 0x03ca0904    ; 074e0: v_div_scale_f32 v5, null, v4, v4, 1.0
    dd 0xd6fc6a08, 0x03ca08f2    ; 074e8: v_div_scale_f32 v8, vcc_lo, 1.0, v4, 1.0
    dd 0x7e0c5505    ; 074f0: v_rcp_f32_e32 v6, v5
    dd 0x7e000000    ; 074f4: v_nop
    dd 0xbf870095    ; 074f8: s_delay_alu instid0(TRANS32_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6130007, 0x23ca0d05    ; 074fc: v_fma_f32 v7, -v5, v6, 1.0
    dd 0x560c0d07    ; 07504: v_fmac_f32_e32 v6, v7, v6
    dd 0xbf870091    ; 07508: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x100e0d08    ; 0750c: v_mul_f32_e32 v7, v8, v6
    dd 0xd6130009, 0x24220f05    ; 07510: v_fma_f32 v9, -v5, v7, v8
    dd 0xbf870091    ; 07518: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x560e0d09    ; 0751c: v_fmac_f32_e32 v7, v9, v6
    dd 0xd6130005, 0x24220f05    ; 07520: v_fma_f32 v5, -v5, v7, v8
    dd 0xbf870091    ; 07528: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6370005, 0x041e0d05    ; 0752c: v_div_fmas_f32 v5, v5, v6, v7
    dd 0xd6270015, 0x03ca0905    ; 07534: v_div_fixup_f32 v21, v5, v4, 1.0
    dd 0xbf870121    ; 0753c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x7e0802fa, 0xff000015    ; 07540: v_mov_b32_dpp v4, v21 quad_perm:[0,0,0,0] row_mask:0xf bank_mask:0xf
    dd 0x7e3002fa, 0xff00aa15    ; 07548: v_mov_b32_dpp v24, v21 quad_perm:[2,2,2,2] row_mask:0xf bank_mask:0xf
    dd 0xc8c6ad04, 0x0506af04    ; 07550: v_dual_mul_f32 v5, v4, v86 :: v_dual_mul_f32 v6, v4, v87
    dd 0xc8c6b104, 0x0708b304    ; 07558: v_dual_mul_f32 v7, v4, v88 :: v_dual_mul_f32 v8, v4, v89
    dd 0xc8c6b504, 0x090ab704    ; 07560: v_dual_mul_f32 v9, v4, v90 :: v_dual_mul_f32 v10, v4, v91
    dd 0xbf870213    ; 07568: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xcc3d0005, 0x8a020b00    ; 0756c: v_fma_mix_f32_bf16 v5, v0, v5, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d0806, 0x8a020d00    ; 07574: v_fma_mix_f32_bf16 v6, v0, v6, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xc8c6a904, 0x0b0cab04    ; 0757c: v_dual_mul_f32 v11, v4, v84 :: v_dual_mul_f32 v12, v4, v85
    dd 0xcc3d0007, 0x8a020f01    ; 07584: v_fma_mix_f32_bf16 v7, v1, v7, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d0808, 0x8a021101    ; 0758c: v_fma_mix_f32_bf16 v8, v1, v8, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xbf870004    ; 07594: s_delay_alu instid0(VALU_DEP_4)
    dd 0xd76d0004, 0x02020d05    ; 07598: v_cvt_pk_bf16_f32 v4, v5, v6
    dd 0xcc3d0006, 0x8a021302    ; 075a0: v_fma_mix_f32_bf16 v6, v2, v9, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d0809, 0x8a021502    ; 075a8: v_fma_mix_f32_bf16 v9, v2, v10, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d000a, 0x8a021703    ; 075b0: v_fma_mix_f32_bf16 v10, v3, v11, neg(0) op_sel_hi:[1,0,0]
    dd 0xd76d0005, 0x02021107    ; 075b8: v_cvt_pk_bf16_f32 v5, v7, v8
    dd 0xbe8a00ff, 0xffff0000    ; 075c0: s_mov_b32 s10, 0xffff0000
    dd 0xbf8704c9    ; 075c8: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_3) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x0004000a, 0x54400419    ; 075cc: v_dual_lshlrev_b32 v25, 16, v4 :: v_dual_bitop2_b32 v84, s10, v4 bitop3:0x40
    dd 0xcc3d0807, 0x8a021903    ; 075d8: v_fma_mix_f32_bf16 v7, v3, v12, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xd76d0006, 0x02021306    ; 075e0: v_cvt_pk_bf16_f32 v6, v6, v9
    dd 0xbe8a00ff, 0xffff0000    ; 075e8: s_mov_b32 s10, 0xffff0000
    dd 0xcf452090, 0x0005000a, 0x56400555    ; 075f0: v_dual_lshlrev_b32 v85, 16, v5 :: v_dual_bitop2_b32 v86, s10, v5 bitop3:0x40
    dd 0xd62a0308, 0x0202a919    ; 075fc: v_max3_num_f32 v8, |v25|, |v84|, 0
    dd 0xd76d0007, 0x02020f0a    ; 07604: v_cvt_pk_bf16_f32 v7, v10, v7
    dd 0xbe8a00ff, 0xffff0000    ; 0760c: s_mov_b32 s10, 0xffff0000
    dd 0xbf8704c9    ; 07614: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_3) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x0006000a, 0x58400657    ; 07618: v_dual_lshlrev_b32 v87, 16, v6 :: v_dual_bitop2_b32 v88, s10, v6 bitop3:0x40
    dd 0xca220080, 0x0b0b5c83    ; 07624: v_dual_mov_b32 v11, 0 :: v_dual_lshlrev_b32 v10, 3, v174
    dd 0xd62a0608, 0x055aab08    ; 0762c: v_max3_num_f32 v8, v8, |v85|, |v86|
    dd 0xbe8a00ff, 0xffff0000    ; 07634: s_mov_b32 s10, 0xffff0000
    dd 0xcf452090, 0x0007000a, 0x5a400759    ; 0763c: v_dual_lshlrev_b32 v89, 16, v7 :: v_dual_bitop2_b32 v90, s10, v7 bitop3:0x40
    dd 0x7e0202fa, 0xff005515    ; 07648: v_mov_b32_dpp v1, v21 quad_perm:[1,1,1,1] row_mask:0xf bank_mask:0xf
    dd 0x7e2a02fa, 0xff00ff15    ; 07650: v_mov_b32_dpp v21, v21 quad_perm:[3,3,3,3] row_mask:0xf bank_mask:0xf
    dd 0xd62a0608, 0x0562af08    ; 07658: v_max3_num_f32 v8, v8, |v87|, |v88|
    dd 0xbf870091    ; 07660: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd62a0608, 0x056ab308    ; 07664: v_max3_num_f32 v8, v8, |v89|, |v90|
    dd 0x7e1202fa, 0xff000008    ; 0766c: v_mov_b32_dpp v9, v8 quad_perm:[0,0,0,0] row_mask:0xf bank_mask:0xf
    dd 0x7e1802fa, 0xff005508    ; 07674: v_mov_b32_dpp v12, v8 quad_perm:[1,1,1,1] row_mask:0xf bank_mask:0xf
    dd 0x7e1a02fa, 0xff00aa08    ; 0767c: v_mov_b32_dpp v13, v8 quad_perm:[2,2,2,2] row_mask:0xf bank_mask:0xf
    dd 0x7e1002fa, 0xff00ff08    ; 07684: v_mov_b32_dpp v8, v8 quad_perm:[3,3,3,3] row_mask:0xf bank_mask:0xf
    dd 0xbe8a00ff, 0xffff0000    ; 0768c: s_mov_b32 s10, 0xffff0000
    dd 0xbf870483    ; 07694: s_delay_alu instid0(VALU_DEP_3) | instid1(SALU_CYCLE_1)
    dd 0xcf292109, 0x000c000a, 0x0c400309    ; 07698: v_dual_max_num_f32 v9, v9, v12 :: v_dual_bitop2_b32 v12, s10, v3 bitop3:0x40
    dd 0xbf870092    ; 076a4: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcaa2110d, 0x080c0690    ; 076a8: v_dual_max_num_f32 v8, v13, v8 :: v_dual_lshlrev_b32 v13, 16, v3
    dd 0xd62a0000, 0x03fe1109, 0x38d1b717    ; 076b0: v_max3_num_f32 v0, v9, v8, 0x38d1b717
    dd 0x50101406    ; 076bc: v_add_nc_u64_e32 v[8:9], s[6:7], v[10:11]
    dd 0x8b067e41    ; 076c0: s_and_b32 s6, s65, exec_lo
    dd 0xbf870092    ; 076c4: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x100000ff, 0x3b124925    ; 076c8: v_mul_f32_e32 v0, 0x3b124925, v0
    dd 0x4a1400ff, 0x007fffff    ; 076d0: v_add_nc_u32_e32 v10, 0x7fffff, v0
    dd 0xbfa10050    ; 076d8: s_cbranch_scc0 80
    dd 0xbf870131    ; 076dc: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0x360014ff, 0xff800000    ; 076e0: v_and_b32_e32 v0, 0xff800000, v10
    dd 0xbe8600ff, 0xc3e00000    ; 076e8: s_mov_b32 s6, 0xc3e00000
    dd 0x360416ff, 0xffff0000    ; 076f0: v_and_b32_e32 v2, 0xffff0000, v11
    dd 0x4c0000ff, 0x7f000000    ; 076f8: v_sub_nc_u32_e32 v0, 0x7f000000, v0
    dd 0xbf8701a2    ; 07700: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xd6440003, 0x03fe050b, 0x07060100    ; 07704: v_perm_b32 v3, v11, v2, 0x7060100
    dd 0x7e163902    ; 07710: v_mov_b16_e32 v11.l, v2.l
    dd 0xc8c60159, 0x595a015a    ; 07714: v_dual_mul_f32 v89, v89, v0 :: v_dual_mul_f32 v90, v90, v0
    dd 0xc8c60157, 0x57580158    ; 0771c: v_dual_mul_f32 v87, v87, v0 :: v_dual_mul_f32 v88, v88, v0
    dd 0xc8c60155, 0x55560156    ; 07724: v_dual_mul_f32 v85, v85, v0 :: v_dual_mul_f32 v86, v86, v0
    dd 0xc8c60119, 0x19000154    ; 0772c: v_dual_mul_f32 v25, v25, v0 :: v_dual_mul_f32 v0, v84, v0
    dd 0xbf870213    ; 07734: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd6310054, 0x03fc0d57, 0x43e00000    ; 07738: v_med3_num_f32 v84, v87, s6, 0x43e00000
    dd 0xd6310057, 0x03fc0d58, 0x43e00000    ; 07744: v_med3_num_f32 v87, v88, s6, 0x43e00000
    dd 0xd6310058, 0x03fc0d59, 0x43e00000    ; 07750: v_med3_num_f32 v88, v89, s6, 0x43e00000
    dd 0xbf870004    ; 0775c: s_delay_alu instid0(VALU_DEP_4)
    dd 0xd6310019, 0x03fc0d19, 0x43e00000    ; 07760: v_med3_num_f32 v25, v25, s6, 0x43e00000
    dd 0xd6310000, 0x03fc0d00, 0x43e00000    ; 0776c: v_med3_num_f32 v0, v0, s6, 0x43e00000
    dd 0xd6310059, 0x03fc0d5a, 0x43e00000    ; 07778: v_med3_num_f32 v89, v90, s6, 0x43e00000
    dd 0xd7690003, 0x0202af54    ; 07784: v_cvt_pk_fp8_f32 v3.l, v84, v87
    dd 0xd6310054, 0x03fc0d55, 0x43e00000    ; 0778c: v_med3_num_f32 v84, v85, s6, 0x43e00000
    dd 0xd6310055, 0x03fc0d56, 0x43e00000    ; 07798: v_med3_num_f32 v85, v86, s6, 0x43e00000
    dd 0xd6440056, 0x03fe050b, 0x07060100    ; 077a4: v_perm_b32 v86, v11, v2, 0x7060100
    dd 0xd7690002, 0x02020119    ; 077b0: v_cvt_pk_fp8_f32 v2.l, v25, v0
    dd 0xd769000b, 0x0202b358    ; 077b8: v_cvt_pk_fp8_f32 v11.l, v88, v89
    dd 0x363206ff, 0x0000ffff    ; 077c0: v_and_b32_e32 v25, 0xffff, v3
    dd 0xbf870214    ; 077c8: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd7690056, 0x0202ab54    ; 077cc: v_cvt_pk_fp8_f32 v86.l, v84, v85
    dd 0x360004ff, 0x0000ffff    ; 077d4: v_and_b32_e32 v0, 0xffff, v2
    dd 0xa9863204    ; 077dc: s_add_nc_u64 s[6:7], s[4:5], s[50:51]
    dd 0xd6fb0002, 0x0421fe2e, 0x00001400    ; 077e0: v_mad_nc_i64_i32 v[2:3], s46, 0x1400, v[8:9]
    dd 0x50a92406    ; 077ec: v_add_nc_u64_e32 v[84:85], s[6:7], v[146:147]
    dd 0xd6560057, 0x0465210b    ; 077f0: v_lshl_or_b32 v87, v11, 16, v25
    dd 0xd6560056, 0x04012156    ; 077f8: v_lshl_or_b32 v86, v86, 16, v0
    dd 0xbf880f9f    ; 07800: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x02000000, 0x00000054    ; 07804: global_store_b128 v[84:85], v[4:7], off
    dd 0xee06c07c, 0x2b000000, 0x00000002    ; 07810: global_store_b64 v[2:3], v[86:87], off
    dd 0xbfc50000    ; 0781c: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 07820: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf0c3101, 0x00510101, 0x02005200    ; 07824: v_dual_mul_f32 v0, v1, v81 :: v_dual_mul_f32 v2, v1, v82
    dd 0xcf0c3101, 0x00530101, 0x05004e03    ; 07830: v_dual_mul_f32 v3, v1, v83 :: v_dual_mul_f32 v5, v1, v78
    dd 0x100c9f01    ; 0783c: v_mul_f32_e32 v6, v1, v79
    dd 0xbf870213    ; 07840: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xcf0c3100, 0x00130101, 0x04004d00    ; 07844: v_dual_mul_f32 v0, v0, v19 :: v_dual_mul_f32 v4, v1, v77
    dd 0x10042902    ; 07850: v_mul_f32_e32 v2, v2, v20
    dd 0x100ea101    ; 07854: v_mul_f32_e32 v7, v1, v80
    dd 0x10329901    ; 07858: v_mul_f32_e32 v25, v1, v76
    dd 0x8b067e2f    ; 0785c: s_and_b32 s6, s47, exec_lo
    dd 0xbf870003    ; 07860: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd76d0000, 0x02020500    ; 07864: v_cvt_pk_bf16_f32 v0, v0, v2
    dd 0xc8c61f03, 0x02022104    ; 0786c: v_dual_mul_f32 v2, v3, v15 :: v_dual_mul_f32 v3, v4, v16
    dd 0xc8c62305, 0x040a2506    ; 07874: v_dual_mul_f32 v4, v5, v17 :: v_dual_mul_f32 v11, v6, v18
    dd 0xbe8600ff, 0xffff0000    ; 0787c: s_mov_b32 s6, 0xffff0000
    dd 0xbf870483    ; 07884: s_delay_alu instid0(VALU_DEP_3) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x00000006, 0x06400005    ; 07888: v_dual_lshlrev_b32 v5, 16, v0 :: v_dual_bitop2_b32 v6, s6, v0 bitop3:0x40
    dd 0xbf870233    ; 07894: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(VALU_DEP_4)
    dd 0xd76d0001, 0x02020702    ; 07898: v_cvt_pk_bf16_f32 v1, v2, v3
    dd 0x10061b07    ; 078a0: v_mul_f32_e32 v3, v7, v13
    dd 0xd76d0002, 0x02021704    ; 078a4: v_cvt_pk_bf16_f32 v2, v4, v11
    dd 0xd62a0304, 0x02020d05    ; 078ac: v_max3_num_f32 v4, |v5|, |v6|, 0
    dd 0xbf870004    ; 078b4: s_delay_alu instid0(VALU_DEP_4)
    dd 0xc8e21919, 0x4c060290    ; 078b8: v_dual_mul_f32 v76, v25, v12 :: v_dual_lshlrev_b32 v7, 16, v1
    dd 0xbe8600ff, 0xffff0000    ; 078c0: s_mov_b32 s6, 0xffff0000
    dd 0xbf870483    ; 078c8: s_delay_alu instid0(VALU_DEP_3) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x00020006, 0x0b400119    ; 078cc: v_dual_lshlrev_b32 v25, 16, v2 :: v_dual_bitop2_b32 v11, s6, v1 bitop3:0x40
    dd 0xbf8701a2    ; 078d8: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xd76d0003, 0x02029903    ; 078dc: v_cvt_pk_bf16_f32 v3, v3, v76
    dd 0x369804ff, 0xffff0000    ; 078e4: v_and_b32_e32 v76, 0xffff0000, v2
    dd 0xd62a0604, 0x042e0f04    ; 078ec: v_max3_num_f32 v4, v4, |v7|, |v11|
    dd 0xbe8600ff, 0xffff0000    ; 078f4: s_mov_b32 s6, 0xffff0000
    dd 0xbf870483    ; 078fc: s_delay_alu instid0(VALU_DEP_3) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x00030006, 0x4e40034d    ; 07900: v_dual_lshlrev_b32 v77, 16, v3 :: v_dual_bitop2_b32 v78, s6, v3 bitop3:0x40
    dd 0xbf870092    ; 0790c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd62a0604, 0x05323304    ; 07910: v_max3_num_f32 v4, v4, |v25|, |v76|
    dd 0xd62a0604, 0x053a9b04    ; 07918: v_max3_num_f32 v4, v4, |v77|, |v78|
    dd 0xbf8701c1    ; 07920: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_3)
    dd 0x7e9e02fa, 0xff000004    ; 07924: v_mov_b32_dpp v79, v4 quad_perm:[0,0,0,0] row_mask:0xf bank_mask:0xf
    dd 0x7ea002fa, 0xff005504    ; 0792c: v_mov_b32_dpp v80, v4 quad_perm:[1,1,1,1] row_mask:0xf bank_mask:0xf
    dd 0x7ea202fa, 0xff00aa04    ; 07934: v_mov_b32_dpp v81, v4 quad_perm:[2,2,2,2] row_mask:0xf bank_mask:0xf
    dd 0x7e0802fa, 0xff00ff04    ; 0793c: v_mov_b32_dpp v4, v4 quad_perm:[3,3,3,3] row_mask:0xf bank_mask:0xf
    dd 0x2c9ea14f    ; 07944: v_max_num_f32_e32 v79, v79, v80
    dd 0xbf870092    ; 07948: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2c080951    ; 0794c: v_max_num_f32_e32 v4, v81, v4
    dd 0xd62a0004, 0x03fe094f, 0x38d1b717    ; 07950: v_max3_num_f32 v4, v79, v4, 0x38d1b717
    dd 0xbf870091    ; 0795c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x100808ff, 0x3b124925    ; 07960: v_mul_f32_e32 v4, 0x3b124925, v4
    dd 0x4a0808ff, 0x007fffff    ; 07968: v_add_nc_u32_e32 v4, 0x7fffff, v4
    dd 0xbfa10057    ; 07970: s_cbranch_scc0 87
    dd 0xbe8600ff, 0xff800000    ; 07974: s_mov_b32 s6, 0xff800000
    dd 0xbf870481    ; 0797c: s_delay_alu instid0(VALU_DEP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf212080, 0x00000006, 0x4f400451    ; 07980: v_dual_mov_b32 v81, 0 :: v_dual_bitop2_b32 v79, s6, v4 bitop3:0x40
    dd 0xbe8600ff, 0xc3e00000    ; 0798c: s_mov_b32 s6, 0xc3e00000
    dd 0xbf870111    ; 07994: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x4c9e9eff, 0x7f000000    ; 07998: v_sub_nc_u32_e32 v79, 0x7f000000, v79
    dd 0x36a0a2ff, 0xffff0000    ; 079a0: v_and_b32_e32 v80, 0xffff0000, v81
    dd 0xbf870091    ; 079a8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x7ea23950    ; 079ac: v_mov_b16_e32 v81.l, v80.l
    dd 0xd6440052, 0x03fea151, 0x07060100    ; 079b0: v_perm_b32 v82, v81, v80, 0x7060100
    dd 0xbf8701b4    ; 079bc: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_2) | instid1(VALU_DEP_3)
    dd 0xc8c69f19, 0x194c9f4c    ; 079c0: v_dual_mul_f32 v25, v25, v79 :: v_dual_mul_f32 v76, v76, v79
    dd 0xc8c69f05, 0x05069f06    ; 079c8: v_dual_mul_f32 v5, v5, v79 :: v_dual_mul_f32 v6, v6, v79
    dd 0xc8c69f4d, 0x4d4e9f4e    ; 079d0: v_dual_mul_f32 v77, v77, v79 :: v_dual_mul_f32 v78, v78, v79
    dd 0xd6310019, 0x03fc0d19, 0x43e00000    ; 079d8: v_med3_num_f32 v25, v25, s6, 0x43e00000
    dd 0xbf870214    ; 079e4: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd631004c, 0x03fc0d4c, 0x43e00000    ; 079e8: v_med3_num_f32 v76, v76, s6, 0x43e00000
    dd 0xd6310005, 0x03fc0d05, 0x43e00000    ; 079f4: v_med3_num_f32 v5, v5, s6, 0x43e00000
    dd 0xd6310006, 0x03fc0d06, 0x43e00000    ; 07a00: v_med3_num_f32 v6, v6, s6, 0x43e00000
    dd 0x10169f0b    ; 07a0c: v_mul_f32_e32 v11, v11, v79
    dd 0xd631004d, 0x03fc0d4d, 0x43e00000    ; 07a10: v_med3_num_f32 v77, v77, s6, 0x43e00000
    dd 0xd7690052, 0x02029919    ; 07a1c: v_cvt_pk_fp8_f32 v82.l, v25, v76
    dd 0xd6440019, 0x03fea151, 0x07060100    ; 07a24: v_perm_b32 v25, v81, v80, 0x7060100
    dd 0xd7690050, 0x02020d05    ; 07a30: v_cvt_pk_fp8_f32 v80.l, v5, v6
    dd 0x100e9f07    ; 07a38: v_mul_f32_e32 v7, v7, v79
    dd 0xd631004e, 0x03fc0d4e, 0x43e00000    ; 07a3c: v_med3_num_f32 v78, v78, s6, 0x43e00000
    dd 0xd631000b, 0x03fc0d0b, 0x43e00000    ; 07a48: v_med3_num_f32 v11, v11, s6, 0x43e00000
    dd 0xbf870214    ; 07a54: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x360aa0ff, 0x0000ffff    ; 07a58: v_and_b32_e32 v5, 0xffff, v80
    dd 0xd6310007, 0x03fc0d07, 0x43e00000    ; 07a60: v_med3_num_f32 v7, v7, s6, 0x43e00000
    dd 0xbf8704a4    ; 07a6c: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xd7690051, 0x02029d4d    ; 07a70: v_cvt_pk_fp8_f32 v81.l, v77, v78
    dd 0xa9863604    ; 07a78: s_add_nc_u64 s[6:7], s[4:5], s[54:55]
    dd 0x50992406    ; 07a7c: v_add_nc_u64_e32 v[76:77], s[6:7], v[146:147]
    dd 0xbf8701b3    ; 07a80: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(VALU_DEP_3)
    dd 0xd7690019, 0x02021707    ; 07a84: v_cvt_pk_fp8_f32 v25.l, v7, v11
    dd 0x3616a4ff, 0x0000ffff    ; 07a8c: v_and_b32_e32 v11, 0xffff, v82
    dd 0xd6fb0006, 0x0421fe2a, 0x00001400    ; 07a94: v_mad_nc_i64_i32 v[6:7], s42, 0x1400, v[8:9]
    dd 0xd656004e, 0x04152119    ; 07aa0: v_lshl_or_b32 v78, v25, 16, v5
    dd 0xbf870003    ; 07aa8: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd656004f, 0x042d2151    ; 07aac: v_lshl_or_b32 v79, v81, 16, v11
    dd 0xbf880f9f    ; 07ab4: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x00000000, 0x0000004c    ; 07ab8: global_store_b128 v[76:77], v[0:3], off
    dd 0xee06c07c, 0x27000000, 0x00000006    ; 07ac4: global_store_b64 v[6:7], v[78:79], off
    dd 0xbfc50001    ; 07ad0: s_wait_xcnt 0x1
    dd 0xbf88ff87    ; 07ad4: s_wait_alu depctr_vm_vsrc(1)
    dd 0xc8c69318, 0x00009518    ; 07ad8: v_dual_mul_f32 v0, v24, v73 :: v_dual_mul_f32 v1, v24, v74
    dd 0xc8c69718, 0x02028b18    ; 07ae0: v_dual_mul_f32 v2, v24, v75 :: v_dual_mul_f32 v3, v24, v69
    dd 0x100a8d18    ; 07ae8: v_mul_f32_e32 v5, v24, v70
    dd 0xbf870003    ; 07aec: s_delay_alu instid0(VALU_DEP_3)
    dd 0xc8c62700, 0x00002901    ; 07af0: v_dual_mul_f32 v0, v0, v19 :: v_dual_mul_f32 v1, v1, v20
    dd 0xbfc50000    ; 07af8: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 07afc: s_wait_alu depctr_vm_vsrc(0)
    dd 0xc8c68f18, 0x060a9118    ; 07b00: v_dual_mul_f32 v6, v24, v71 :: v_dual_mul_f32 v11, v24, v72
    dd 0x8b067e2b    ; 07b08: s_and_b32 s6, s43, exec_lo
    dd 0xd76d0000, 0x02020300    ; 07b0c: v_cvt_pk_bf16_f32 v0, v0, v1
    dd 0xc8c61f02, 0x01022103    ; 07b14: v_dual_mul_f32 v1, v2, v15 :: v_dual_mul_f32 v2, v3, v16
    dd 0xbf870003    ; 07b1c: s_delay_alu instid0(VALU_DEP_3)
    dd 0xcf0c3105, 0x00110106, 0x05001203    ; 07b20: v_dual_mul_f32 v3, v5, v17 :: v_dual_mul_f32 v5, v6, v18
    dd 0xbe8600ff, 0xffff0000    ; 07b2c: s_mov_b32 s6, 0xffff0000
    dd 0xbf870483    ; 07b34: s_delay_alu instid0(VALU_DEP_3) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x00000006, 0x07400006    ; 07b38: v_dual_lshlrev_b32 v6, 16, v0 :: v_dual_bitop2_b32 v7, s6, v0 bitop3:0x40
    dd 0xbf870233    ; 07b44: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(VALU_DEP_4)
    dd 0xd76d0001, 0x02020501    ; 07b48: v_cvt_pk_bf16_f32 v1, v1, v2
    dd 0xcf0c3118, 0x0044010b, 0x44000d18    ; 07b50: v_dual_mul_f32 v24, v24, v68 :: v_dual_mul_f32 v68, v11, v13
    dd 0xd76d0002, 0x02020b03    ; 07b5c: v_cvt_pk_bf16_f32 v2, v3, v5
    dd 0xd62a0305, 0x02020f06    ; 07b64: v_max3_num_f32 v5, |v6|, |v7|, 0
    dd 0xbf870003    ; 07b6c: s_delay_alu instid0(VALU_DEP_3)
    dd 0xcf443090, 0x00010118, 0x03000c0b    ; 07b70: v_dual_lshlrev_b32 v11, 16, v1 :: v_dual_mul_f32 v3, v24, v12
    dd 0xbe8600ff, 0xffff0000    ; 07b7c: s_mov_b32 s6, 0xffff0000
    dd 0xbf870483    ; 07b84: s_delay_alu instid0(VALU_DEP_3) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x00020006, 0x18400119    ; 07b88: v_dual_lshlrev_b32 v25, 16, v2 :: v_dual_bitop2_b32 v24, s6, v1 bitop3:0x40
    dd 0xbf8701a2    ; 07b94: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xd76d0003, 0x02020744    ; 07b98: v_cvt_pk_bf16_f32 v3, v68, v3
    dd 0x368804ff, 0xffff0000    ; 07ba0: v_and_b32_e32 v68, 0xffff0000, v2
    dd 0xd62a0605, 0x04621705    ; 07ba8: v_max3_num_f32 v5, v5, |v11|, |v24|
    dd 0xbe8600ff, 0xffff0000    ; 07bb0: s_mov_b32 s6, 0xffff0000
    dd 0xbf870483    ; 07bb8: s_delay_alu instid0(VALU_DEP_3) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x00030006, 0x46400345    ; 07bbc: v_dual_lshlrev_b32 v69, 16, v3 :: v_dual_bitop2_b32 v70, s6, v3 bitop3:0x40
    dd 0xbf870092    ; 07bc8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd62a0605, 0x05123305    ; 07bcc: v_max3_num_f32 v5, v5, |v25|, |v68|
    dd 0xd62a0605, 0x051a8b05    ; 07bd4: v_max3_num_f32 v5, v5, |v69|, |v70|
    dd 0xbf8700c1    ; 07bdc: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_1)
    dd 0x7e8e02fa, 0xff000005    ; 07be0: v_mov_b32_dpp v71, v5 quad_perm:[0,0,0,0] row_mask:0xf bank_mask:0xf
    dd 0x7e9002fa, 0xff005505    ; 07be8: v_mov_b32_dpp v72, v5 quad_perm:[1,1,1,1] row_mask:0xf bank_mask:0xf
    dd 0x7e9202fa, 0xff00aa05    ; 07bf0: v_mov_b32_dpp v73, v5 quad_perm:[2,2,2,2] row_mask:0xf bank_mask:0xf
    dd 0x7e0a02fa, 0xff00ff05    ; 07bf8: v_mov_b32_dpp v5, v5 quad_perm:[3,3,3,3] row_mask:0xf bank_mask:0xf
    dd 0xcf28a147, 0x00480149, 0x05000547    ; 07c00: v_dual_max_num_f32 v71, v71, v72 :: v_dual_max_num_f32 v5, v73, v5
    dd 0xbf870091    ; 07c0c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd62a0005, 0x03fe0b47, 0x38d1b717    ; 07c10: v_max3_num_f32 v5, v71, v5, 0x38d1b717
    dd 0x100a0aff, 0x3b124925    ; 07c1c: v_mul_f32_e32 v5, 0x3b124925, v5
    dd 0xbf870001    ; 07c24: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4a0a0aff, 0x007fffff    ; 07c28: v_add_nc_u32_e32 v5, 0x7fffff, v5
    dd 0xbfa10054    ; 07c30: s_cbranch_scc0 84
    dd 0xbe8600ff, 0xff800000    ; 07c34: s_mov_b32 s6, 0xff800000
    dd 0xbf870481    ; 07c3c: s_delay_alu instid0(VALU_DEP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf212080, 0x00000006, 0x47400549    ; 07c40: v_dual_mov_b32 v73, 0 :: v_dual_bitop2_b32 v71, s6, v5 bitop3:0x40
    dd 0xbe8600ff, 0xc3e00000    ; 07c4c: s_mov_b32 s6, 0xc3e00000
    dd 0xbf870111    ; 07c54: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x4c8e8eff, 0x7f000000    ; 07c58: v_sub_nc_u32_e32 v71, 0x7f000000, v71
    dd 0x369092ff, 0xffff0000    ; 07c60: v_and_b32_e32 v72, 0xffff0000, v73
    dd 0xbf870091    ; 07c68: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x7e923948    ; 07c6c: v_mov_b16_e32 v73.l, v72.l
    dd 0xd644004a, 0x03fe9149, 0x07060100    ; 07c70: v_perm_b32 v74, v73, v72, 0x7060100
    dd 0xbf8701b4    ; 07c7c: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_2) | instid1(VALU_DEP_3)
    dd 0xc8c68f19, 0x19448f44    ; 07c80: v_dual_mul_f32 v25, v25, v71 :: v_dual_mul_f32 v68, v68, v71
    dd 0xc8c68f06, 0x06068f07    ; 07c88: v_dual_mul_f32 v6, v6, v71 :: v_dual_mul_f32 v7, v7, v71
    dd 0xc8c68f45, 0x45468f46    ; 07c90: v_dual_mul_f32 v69, v69, v71 :: v_dual_mul_f32 v70, v70, v71
    dd 0xd6310019, 0x03fc0d19, 0x43e00000    ; 07c98: v_med3_num_f32 v25, v25, s6, 0x43e00000
    dd 0xbf870004    ; 07ca4: s_delay_alu instid0(VALU_DEP_4)
    dd 0xd6310044, 0x03fc0d44, 0x43e00000    ; 07ca8: v_med3_num_f32 v68, v68, s6, 0x43e00000
    dd 0xc8c68f0b, 0x0b188f18    ; 07cb4: v_dual_mul_f32 v11, v11, v71 :: v_dual_mul_f32 v24, v24, v71
    dd 0xd6310006, 0x03fc0d06, 0x43e00000    ; 07cbc: v_med3_num_f32 v6, v6, s6, 0x43e00000
    dd 0xd6310007, 0x03fc0d07, 0x43e00000    ; 07cc8: v_med3_num_f32 v7, v7, s6, 0x43e00000
    dd 0xd6310045, 0x03fc0d45, 0x43e00000    ; 07cd4: v_med3_num_f32 v69, v69, s6, 0x43e00000
    dd 0xd6310046, 0x03fc0d46, 0x43e00000    ; 07ce0: v_med3_num_f32 v70, v70, s6, 0x43e00000
    dd 0xd769004a, 0x02028919    ; 07cec: v_cvt_pk_fp8_f32 v74.l, v25, v68
    dd 0xd631000b, 0x03fc0d0b, 0x43e00000    ; 07cf4: v_med3_num_f32 v11, v11, s6, 0x43e00000
    dd 0xd6310018, 0x03fc0d18, 0x43e00000    ; 07d00: v_med3_num_f32 v24, v24, s6, 0x43e00000
    dd 0xd6440044, 0x03fe9149, 0x07060100    ; 07d0c: v_perm_b32 v68, v73, v72, 0x7060100
    dd 0xd7690048, 0x02020f06    ; 07d18: v_cvt_pk_fp8_f32 v72.l, v6, v7
    dd 0xd7690049, 0x02028d45    ; 07d20: v_cvt_pk_fp8_f32 v73.l, v69, v70
    dd 0x368a94ff, 0x0000ffff    ; 07d28: v_and_b32_e32 v69, 0xffff, v74
    dd 0xbf870214    ; 07d30: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd7690044, 0x0202310b    ; 07d34: v_cvt_pk_fp8_f32 v68.l, v11, v24
    dd 0x361690ff, 0x0000ffff    ; 07d3c: v_and_b32_e32 v11, 0xffff, v72
    dd 0xa9863c04    ; 07d44: s_add_nc_u64 s[6:7], s[4:5], s[60:61]
    dd 0xd6fb0006, 0x0421fe28, 0x00001400    ; 07d48: v_mad_nc_i64_i32 v[6:7], s40, 0x1400, v[8:9]
    dd 0x50312406    ; 07d54: v_add_nc_u64_e32 v[24:25], s[6:7], v[146:147]
    dd 0xd6560045, 0x05152149    ; 07d58: v_lshl_or_b32 v69, v73, 16, v69
    dd 0xd6560044, 0x042d2144    ; 07d60: v_lshl_or_b32 v68, v68, 16, v11
    dd 0xbf880f9f    ; 07d68: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x00000000, 0x00000018    ; 07d6c: global_store_b128 v[24:25], v[0:3], off
    dd 0xee06c07c, 0x22000000, 0x00000006    ; 07d78: global_store_b64 v[6:7], v[68:69], off
    dd 0xbfc50001    ; 07d84: s_wait_xcnt 0x1
    dd 0xbf88ff87    ; 07d88: s_wait_alu depctr_vm_vsrc(1)
    dd 0xc8c68115, 0x00008315    ; 07d8c: v_dual_mul_f32 v0, v21, v64 :: v_dual_mul_f32 v1, v21, v65
    dd 0xc8c68515, 0x02027915    ; 07d94: v_dual_mul_f32 v2, v21, v66 :: v_dual_mul_f32 v3, v21, v60
    dd 0xbfc50000    ; 07d9c: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 07da0: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870142    ; 07da4: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_3) | instid1(VALU_DEP_2)
    dd 0xcf0c3115, 0x003d0100, 0x00001306    ; 07da8: v_dual_mul_f32 v6, v21, v61 :: v_dual_mul_f32 v0, v0, v19
    dd 0x10022901    ; 07db4: v_mul_f32_e32 v1, v1, v20
    dd 0xcf0c3115, 0x003e0115, 0x13003f07    ; 07db8: v_dual_mul_f32 v7, v21, v62 :: v_dual_mul_f32 v19, v21, v63
    dd 0x8b067e29    ; 07dc4: s_and_b32 s6, s41, exec_lo
    dd 0xd76d0000, 0x02020300    ; 07dc8: v_cvt_pk_bf16_f32 v0, v0, v1
    dd 0xc8c61f02, 0x01022103    ; 07dd0: v_dual_mul_f32 v1, v2, v15 :: v_dual_mul_f32 v2, v3, v16
    dd 0xbf870003    ; 07dd8: s_delay_alu instid0(VALU_DEP_3)
    dd 0xc8c62306, 0x03062507    ; 07ddc: v_dual_mul_f32 v3, v6, v17 :: v_dual_mul_f32 v6, v7, v18
    dd 0xbe8600ff, 0xffff0000    ; 07de4: s_mov_b32 s6, 0xffff0000
    dd 0xbf870483    ; 07dec: s_delay_alu instid0(VALU_DEP_3) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x00000006, 0x0b400007    ; 07df0: v_dual_lshlrev_b32 v7, 16, v0 :: v_dual_bitop2_b32 v11, s6, v0 bitop3:0x40
    dd 0x101e7715    ; 07dfc: v_mul_f32_e32 v15, v21, v59
    dd 0xd76d0001, 0x02020501    ; 07e00: v_cvt_pk_bf16_f32 v1, v1, v2
    dd 0xd76d0002, 0x02020d03    ; 07e08: v_cvt_pk_bf16_f32 v2, v3, v6
    dd 0x10201b13    ; 07e10: v_mul_f32_e32 v16, v19, v13
    dd 0xd62a0306, 0x02021707    ; 07e14: v_max3_num_f32 v6, |v7|, |v11|, 0
    dd 0xbf870214    ; 07e1c: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xc8e2190f, 0x030c0290    ; 07e20: v_dual_mul_f32 v3, v15, v12 :: v_dual_lshlrev_b32 v12, 16, v1
    dd 0x301e0490    ; 07e28: v_lshlrev_b32_e32 v15, 16, v2
    dd 0xbf870002    ; 07e2c: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd76d0003, 0x02020710    ; 07e30: v_cvt_pk_bf16_f32 v3, v16, v3
    dd 0x361a02ff, 0xffff0000    ; 07e38: v_and_b32_e32 v13, 0xffff0000, v1
    dd 0xbe8600ff, 0xffff0000    ; 07e40: s_mov_b32 s6, 0xffff0000
    dd 0xbf870482    ; 07e48: s_delay_alu instid0(VALU_DEP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x00030006, 0x10400211    ; 07e4c: v_dual_lshlrev_b32 v17, 16, v3 :: v_dual_bitop2_b32 v16, s6, v2 bitop3:0x40
    dd 0xbf870122    ; 07e58: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xd62a0606, 0x04361906    ; 07e5c: v_max3_num_f32 v6, v6, |v12|, |v13|
    dd 0x362406ff, 0xffff0000    ; 07e64: v_and_b32_e32 v18, 0xffff0000, v3
    dd 0xd62a0606, 0x04421f06    ; 07e6c: v_max3_num_f32 v6, v6, |v15|, |v16|
    dd 0xbf870091    ; 07e74: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd62a0606, 0x044a2306    ; 07e78: v_max3_num_f32 v6, v6, |v17|, |v18|
    dd 0x7e2602fa, 0xff000006    ; 07e80: v_mov_b32_dpp v19, v6 quad_perm:[0,0,0,0] row_mask:0xf bank_mask:0xf
    dd 0x7e2802fa, 0xff005506    ; 07e88: v_mov_b32_dpp v20, v6 quad_perm:[1,1,1,1] row_mask:0xf bank_mask:0xf
    dd 0x7e2a02fa, 0xff00aa06    ; 07e90: v_mov_b32_dpp v21, v6 quad_perm:[2,2,2,2] row_mask:0xf bank_mask:0xf
    dd 0x7e0c02fa, 0xff00ff06    ; 07e98: v_mov_b32_dpp v6, v6 quad_perm:[3,3,3,3] row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 07ea0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xca942913, 0x13060d15    ; 07ea4: v_dual_max_num_f32 v19, v19, v20 :: v_dual_max_num_f32 v6, v21, v6
    dd 0xd62a0006, 0x03fe0d13, 0x38d1b717    ; 07eac: v_max3_num_f32 v6, v19, v6, 0x38d1b717
    dd 0xbf870091    ; 07eb8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x100c0cff, 0x3b124925    ; 07ebc: v_mul_f32_e32 v6, 0x3b124925, v6
    dd 0x4a0c0cff, 0x007fffff    ; 07ec4: v_add_nc_u32_e32 v6, 0x7fffff, v6
    dd 0xbfa10055    ; 07ecc: s_cbranch_scc0 85
    dd 0xbe8600ff, 0xff800000    ; 07ed0: s_mov_b32 s6, 0xff800000
    dd 0xbf870481    ; 07ed8: s_delay_alu instid0(VALU_DEP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf212080, 0x00000006, 0x13400615    ; 07edc: v_dual_mov_b32 v21, 0 :: v_dual_bitop2_b32 v19, s6, v6 bitop3:0x40
    dd 0xbe8600ff, 0xc3e00000    ; 07ee8: s_mov_b32 s6, 0xc3e00000
    dd 0xa9841404    ; 07ef0: s_add_nc_u64 s[4:5], s[4:5], s[20:21]
    dd 0xbf870111    ; 07ef4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x4c2626ff, 0x7f000000    ; 07ef8: v_sub_nc_u32_e32 v19, 0x7f000000, v19
    dd 0x36282aff, 0xffff0000    ; 07f00: v_and_b32_e32 v20, 0xffff0000, v21
    dd 0xbf870091    ; 07f08: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x7e2a3914    ; 07f0c: v_mov_b16_e32 v21.l, v20.l
    dd 0xd6440018, 0x03fe2915, 0x07060100    ; 07f10: v_perm_b32 v24, v21, v20, 0x7060100
    dd 0xbf870244    ; 07f1c: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_3) | instid1(VALU_DEP_4)
    dd 0xc8c6270f, 0x0f102710    ; 07f20: v_dual_mul_f32 v15, v15, v19 :: v_dual_mul_f32 v16, v16, v19
    dd 0xc8c62707, 0x070c270c    ; 07f28: v_dual_mul_f32 v7, v7, v19 :: v_dual_mul_f32 v12, v12, v19
    dd 0xcf0c310b, 0x0013010d, 0x0d00130b    ; 07f30: v_dual_mul_f32 v11, v11, v19 :: v_dual_mul_f32 v13, v13, v19
    dd 0xc8c62711, 0x11122712    ; 07f3c: v_dual_mul_f32 v17, v17, v19 :: v_dual_mul_f32 v18, v18, v19
    dd 0xd631000f, 0x03fc0d0f, 0x43e00000    ; 07f44: v_med3_num_f32 v15, v15, s6, 0x43e00000
    dd 0xd6310010, 0x03fc0d10, 0x43e00000    ; 07f50: v_med3_num_f32 v16, v16, s6, 0x43e00000
    dd 0xd6310007, 0x03fc0d07, 0x43e00000    ; 07f5c: v_med3_num_f32 v7, v7, s6, 0x43e00000
    dd 0xd631000b, 0x03fc0d0b, 0x43e00000    ; 07f68: v_med3_num_f32 v11, v11, s6, 0x43e00000
    dd 0xd6310011, 0x03fc0d11, 0x43e00000    ; 07f74: v_med3_num_f32 v17, v17, s6, 0x43e00000
    dd 0xd6310012, 0x03fc0d12, 0x43e00000    ; 07f80: v_med3_num_f32 v18, v18, s6, 0x43e00000
    dd 0xd7690018, 0x0202210f    ; 07f8c: v_cvt_pk_fp8_f32 v24.l, v15, v16
    dd 0xd631000c, 0x03fc0d0c, 0x43e00000    ; 07f94: v_med3_num_f32 v12, v12, s6, 0x43e00000
    dd 0xd631000d, 0x03fc0d0d, 0x43e00000    ; 07fa0: v_med3_num_f32 v13, v13, s6, 0x43e00000
    dd 0xd644000f, 0x03fe2915, 0x07060100    ; 07fac: v_perm_b32 v15, v21, v20, 0x7060100
    dd 0xd7690014, 0x02021707    ; 07fb8: v_cvt_pk_fp8_f32 v20.l, v7, v11
    dd 0xd7690015, 0x02022511    ; 07fc0: v_cvt_pk_fp8_f32 v21.l, v17, v18
    dd 0x361630ff, 0x0000ffff    ; 07fc8: v_and_b32_e32 v11, 0xffff, v24
    dd 0xbf870214    ; 07fd0: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd769000f, 0x02021b0c    ; 07fd4: v_cvt_pk_fp8_f32 v15.l, v12, v13
    dd 0x360e28ff, 0x0000ffff    ; 07fdc: v_and_b32_e32 v7, 0xffff, v20
    dd 0xd6fb0008, 0x0421fe22, 0x00001400    ; 07fe4: v_mad_nc_i64_i32 v[8:9], s34, 0x1400, v[8:9]
    dd 0x50192404    ; 07ff0: v_add_nc_u64_e32 v[12:13], s[4:5], v[146:147]
    dd 0xd6560011, 0x042d2115    ; 07ff4: v_lshl_or_b32 v17, v21, 16, v11
    dd 0xbf870004    ; 07ffc: s_delay_alu instid0(VALU_DEP_4)
    dd 0xd6560010, 0x041d210f    ; 08000: v_lshl_or_b32 v16, v15, 16, v7
    dd 0xbf880f9f    ; 08008: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x00000000, 0x0000000c    ; 0800c: global_store_b128 v[12:13], v[0:3], off
    dd 0xee06c07c, 0x08000000, 0x00000008    ; 08018: global_store_b64 v[8:9], v[16:17], off
    dd 0xbe84007e    ; 08024: s_mov_b32 s4, exec_lo
    dd 0xbfc50000    ; 08028: s_wait_xcnt 0x0
    dd 0x7d827481    ; 0802c: v_cmpx_lt_i32_e32 1, v58
    dd 0x8d04047e    ; 08030: s_xor_b32 s4, exec_lo, s4
    dd 0xbfa50007    ; 08034: s_cbranch_execz 7
    dd 0xbe85007e    ; 08038: s_mov_b32 s5, exec_lo
    dd 0x7d827482    ; 0803c: v_cmpx_lt_i32_e32 2, v58
    dd 0x8d05057e    ; 08040: s_xor_b32 s5, exec_lo, s5
    dd 0xbf870009    ; 08044: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe853005    ; 08048: s_and_not1_saveexec_b32 s5, s5
    dd 0x7e0c0305    ; 0804c: v_mov_b32_e32 v6, v5
    dd 0x8c7e057e    ; 08050: s_or_b32 exec_lo, exec_lo, s5
    dd 0xbe843004    ; 08054: s_and_not1_saveexec_b32 s4, s4
    dd 0xbfa50006    ; 08058: s_cbranch_execz 6
    dd 0xbe85007e    ; 0805c: s_mov_b32 s5, exec_lo
    dd 0x7d947481    ; 08060: v_cmpx_eq_u32_e32 1, v58
    dd 0x7e140304    ; 08064: v_mov_b32_e32 v10, v4
    dd 0x8c7e057e    ; 08068: s_or_b32 exec_lo, exec_lo, s5
    dd 0xbf870001    ; 0806c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7e0c030a    ; 08070: v_mov_b32_e32 v6, v10
    dd 0x8c7e047e    ; 08074: s_or_b32 exec_lo, exec_lo, s4
    dd 0xbf88ff87    ; 08078: s_wait_alu depctr_vm_vsrc(1)
    dd 0xbf870241    ; 0807c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_4)
    dd 0xd6100000, 0x02212f06    ; 08080: v_bfe_u32 v0, v6, 23, 8
    dd 0x38047440    ; 08088: v_or_b32_e32 v2, s64, v58
    dd 0x7c984084    ; 0808c: v_cmp_gt_u32_e32 vcc_lo, 4, v32
    dd 0xd4490004, 0x02024083    ; 08090: v_cmp_lt_u32_e64 s4, 3, v32
    dd 0xca100100, 0x03040100    ; 08098: v_dual_mov_b32 v3, v0 :: v_dual_mov_b32 v4, v0
    dd 0x7e020300    ; 080a0: v_mov_b32_e32 v1, v0
    dd 0xd4410005, 0x02026902    ; 080a4: v_cmp_lt_i32_e64 s5, v2, v52
    dd 0xd65b0000, 0x03fdff00, 0xfedcfedc    ; 080ac: v_permlane16_b32 v0, v0, 0xfedcfedc, 0xfedcfedc
    dd 0xbf8704c4    ; 080b8: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_3) | instid1(SALU_CYCLE_1)
    dd 0xd65b0003, 0x03fdff03, 0x32103210    ; 080bc: v_permlane16_b32 v3, v3, 0x32103210, 0x32103210
    dd 0xd65b0004, 0x03fdff04, 0x76547654    ; 080c8: v_permlane16_b32 v4, v4, 0x76547654, 0x76547654
    dd 0xd65b0001, 0x03fdff01, 0xba98ba98    ; 080d4: v_permlane16_b32 v1, v1, 0xba98ba98, 0xba98ba98
    dd 0x8b06056a    ; 080e0: s_and_b32 s6, vcc_lo, s5
    dd 0xbe852006    ; 080e4: s_and_saveexec_b32 s5, s6
    dd 0xbfa50020    ; 080e8: s_cbranch_execz 32
    dd 0xf4102180, 0xf80000a0    ; 080ec: s_load_b64 s[6:7], s[0:1], 0xa0 nv
    dd 0xd6560004, 0x040d1104    ; 080f4: v_lshl_or_b32 v4, v4, 8, v3
    dd 0xcf448090, 0x00010080, 0x0f000005    ; 080fc: v_dual_lshlrev_b32 v5, 16, v1 :: v_dual_mov_b32 v15, 0
    dd 0xbfc70000    ; 08108: s_wait_kmcnt 0x0
    dd 0xd6fa0006, 0x0019ff02, 0x000000a0    ; 0810c: v_mad_nc_u64_u32 v[6:7], v2, 0xa0, s[6:7]
    dd 0x84068321    ; 08118: s_lshl_b32 s6, s33, 3
    dd 0xbe870080    ; 0811c: s_mov_b32 s7, 0
    dd 0xbf870481    ; 08120: s_delay_alu instid0(VALU_DEP_1) | instid1(SALU_CYCLE_1)
    dd 0x50040c06    ; 08124: v_add_nc_u64_e32 v[2:3], s[6:7], v[6:7]
    dd 0x300c0098    ; 08128: v_lshlrev_b32_e32 v6, 24, v0
    dd 0xbf870112    ; 0812c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x50001d02    ; 08130: v_add_nc_u64_e32 v[0:1], v[2:3], v[14:15]
    dd 0xd6580002, 0x041a0b04    ; 08134: v_or3_b32 v2, v4, v5, v6
    dd 0xbf880f9f    ; 0813c: s_wait_alu depctr_va_vdst(0)
    dd 0xee06807c, 0x01000000, 0x00000000    ; 08140: global_store_b32 v[0:1], v2, off
    dd 0xbfc50000    ; 0814c: s_wait_xcnt 0x0
    dd 0x8c7e057e    ; 08150: s_or_b32 exec_lo, exec_lo, s5
    dd 0x8b030308    ; 08154: s_and_b32 s3, s8, s3
    dd 0xbf870009    ; 08158: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe852003    ; 0815c: s_and_saveexec_b32 s5, s3
    dd 0xbfa60007    ; 08160: s_cbranch_execnz 7
    dd 0xbfb60003    ; 08164: s_sendmsg sendmsg(MSG_DEALLOC_VGPRS)
    dd 0xbfb00000    ; 08168: s_endpgm
    dd 0x8c7e057e    ; 0816c: s_or_b32 exec_lo, exec_lo, s5
    dd 0x8b030308    ; 08170: s_and_b32 s3, s8, s3
    dd 0xbf870009    ; 08174: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe852003    ; 08178: s_and_saveexec_b32 s5, s3
    dd 0xbfa5fff9    ; 0817c: s_cbranch_execz 65529
    dd 0xbf88ff83    ; 08180: s_wait_alu depctr_vm_vsrc(0)
    dd 0x06008609    ; 08184: v_add_f32_e32 v0, s9, v67
    dd 0xf4102180, 0xf8000058    ; 08188: s_load_b64 s[6:7], s[0:1], 0x58 nv
    dd 0xbf870121    ; 08190: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x100200ff, 0x4f800000    ; 08194: v_mul_f32_e32 v1, 0x4f800000, v0
    dd 0x7c2800ff, 0x0f800000    ; 0819c: v_cmp_gt_f32_e32 vcc_lo, 0xf800000, v0
    dd 0x02000300    ; 081a4: v_cndmask_b32_e32 v0, v0, v1, vcc_lo
    dd 0xbf8702a1    ; 081a8: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(TRANS32_DEP_1)
    dd 0x7e026700    ; 081ac: v_sqrt_f32_e32 v1, v0
    dd 0x7e000000    ; 081b0: v_nop
    dd 0xcf4100c1, 0x00010081, 0x03000102    ; 081b4: v_dual_add_nc_u32 v2, -1, v1 :: v_dual_add_nc_u32 v3, 1, v1
    dd 0xbf870091    ; 081c0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf4d3102, 0x00011303, 0x05000104    ; 081c4: v_dual_fma_f32 v4, -v2, v1, v0 :: v_dual_fma_f32 v5, -v3, v1, v0
    dd 0xd4160003, 0x02020880    ; 081d0: v_cmp_ge_f32_e64 s3, 0, v4
    dd 0xbf870191    ; 081d8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd5010001, 0x000e0501    ; 081dc: v_cndmask_b32_e64 v1, v1, v2, s3
    dd 0xd4110003, 0x02020a80    ; 081e4: v_cmp_lt_f32_e64 s3, 0, v5
    dd 0xbf8700a1    ; 081ec: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd5010001, 0x000e0701    ; 081f0: v_cndmask_b32_e64 v1, v1, v3, s3
    dd 0xf41000c0, 0xf80000c4    ; 081f8: s_load_b32 s3, s[0:1], 0xc4 nv
    dd 0x100402ff, 0x37800000    ; 08200: v_mul_f32_e32 v2, 0x37800000, v1
    dd 0xbf870121    ; 08208: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x02020501    ; 0820c: v_cndmask_b32_e32 v1, v1, v2, vcc_lo
    dd 0xd47e006a, 0x0201ff00, 0x00000260    ; 08210: v_cmp_class_f32_e64 vcc_lo, v0, 0x260
    dd 0x02040101    ; 0821c: v_cndmask_b32_e32 v2, v1, v0, vcc_lo
    dd 0xbf870091    ; 08220: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6fc7c00, 0x03ca0502    ; 08224: v_div_scale_f32 v0, null, v2, v2, 1.0
    dd 0x7e025500    ; 0822c: v_rcp_f32_e32 v1, v0
    dd 0x7e000000    ; 08230: v_nop
    dd 0xbf870095    ; 08234: s_delay_alu instid0(TRANS32_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6130003, 0x23ca0300    ; 08238: v_fma_f32 v3, -v0, v1, 1.0
    dd 0x56020303    ; 08240: v_fmac_f32_e32 v1, v3, v1
    dd 0xd6fc6a03, 0x03ca04f2    ; 08244: v_div_scale_f32 v3, vcc_lo, 1.0, v2, 1.0
    dd 0xbf870091    ; 0824c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x10080303    ; 08250: v_mul_f32_e32 v4, v3, v1
    dd 0xd6130005, 0x240e0900    ; 08254: v_fma_f32 v5, -v0, v4, v3
    dd 0xbf870091    ; 0825c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x56080305    ; 08260: v_fmac_f32_e32 v4, v5, v1
    dd 0xd6130000, 0x240e0900    ; 08264: v_fma_f32 v0, -v0, v4, v3
    dd 0xbf870131    ; 0826c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0xd6370003, 0x04120300    ; 08270: v_div_fmas_f32 v3, v0, v1, v4
    dd 0xbfc70000    ; 08278: s_wait_kmcnt 0x0
    dd 0xd6fa0000, 0x0019ff39, 0x00000060    ; 0827c: v_mad_nc_u64_u32 v[0:1], v57, 0x60, s[6:7]
    dd 0xd6270002, 0x03ca0503    ; 08288: v_div_fixup_f32 v2, v3, v2, 1.0
    dd 0xbe852002    ; 08290: s_and_saveexec_b32 s5, s2
    dd 0xbfa50054    ; 08294: s_cbranch_execz 84
    dd 0xbf8704a1    ; 08298: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x1008051f    ; 0829c: v_mul_f32_e32 v4, v31, v2
    dd 0xbe822004    ; 082a0: s_and_saveexec_b32 s2, s4
    dd 0x8d02027e    ; 082a4: s_xor_b32 s2, exec_lo, s2
    dd 0xbfa50023    ; 082a8: s_cbranch_execz 35
    dd 0xbf870091    ; 082ac: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x1006091b    ; 082b0: v_mul_f32_e32 v3, v27, v4
    dd 0x06060717    ; 082b4: v_add_f32_e32 v3, v23, v3
    dd 0xbf870091    ; 082b8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x100806ff, 0xbfb8aa3b    ; 082bc: v_mul_f32_e32 v4, 0xbfb8aa3b, v3
    dd 0xd6130005, 0x8411ff03, 0xbfb8aa3b    ; 082c4: v_fma_f32 v5, v3, 0xbfb8aa3b, -v4
    dd 0x7e0c4704    ; 082d0: v_rndne_f32_e32 v6, v4
    dd 0xbf870091    ; 082d4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xc88a0b03, 0x05040d04, 0xb2a5705f    ; 082d8: v_dual_fmamk_f32 v5, v3, 0xb2a5705f, v5 :: v_dual_sub_f32 v4, v4, v6
    dd 0x06080b04    ; 082e4: v_add_f32_e32 v4, v4, v5
    dd 0x7e0a1106    ; 082e8: v_cvt_i32_f32_e32 v5, v6
    dd 0x7c3c06ff, 0x42ce8ed0    ; 082ec: v_cmp_nlt_f32_e32 vcc_lo, 0x42ce8ed0, v3
    dd 0xbf8702a3    ; 082f4: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(TRANS32_DEP_1)
    dd 0x7e084b04    ; 082f8: v_exp_f32_e32 v4, v4
    dd 0x7e000000    ; 082fc: v_nop
    dd 0xd71c0004, 0x02020b04    ; 08300: v_ldexp_f32 v4, v4, v5
    dd 0xbf870121    ; 08308: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x02080880    ; 0830c: v_cndmask_b32_e32 v4, 0, v4, vcc_lo
    dd 0x7c3606ff, 0xc2b17218    ; 08310: v_cmp_ngt_f32_e32 vcc_lo, 0xc2b17218, v3
    dd 0x020608ff, 0x7f800000    ; 08318: v_cndmask_b32_e32 v3, 0x7f800000, v4, vcc_lo
    dd 0xbf870091    ; 08320: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x060606f2    ; 08324: v_add_f32_e32 v3, 1.0, v3
    dd 0x7e065503    ; 08328: v_rcp_f32_e32 v3, v3
    dd 0x7e000000    ; 0832c: v_nop
    dd 0xbf870005    ; 08330: s_delay_alu instid0(TRANS32_DEP_1)
    dd 0x06060703    ; 08334: v_add_f32_e32 v3, v3, v3
    dd 0xbe823002    ; 08338: s_and_not1_saveexec_b32 s2, s2
    dd 0xbfa50022    ; 0833c: s_cbranch_execz 34
    dd 0x1006091a    ; 08340: v_mul_f32_e32 v3, v26, v4
    dd 0xbf870091    ; 08344: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06060717    ; 08348: v_add_f32_e32 v3, v23, v3
    dd 0x100806ff, 0xbfb8aa3b    ; 0834c: v_mul_f32_e32 v4, 0xbfb8aa3b, v3
    dd 0xbf8700a1    ; 08354: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd6130005, 0x8411ff03, 0xbfb8aa3b    ; 08358: v_fma_f32 v5, v3, 0xbfb8aa3b, -v4
    dd 0x7e0c4704    ; 08364: v_rndne_f32_e32 v6, v4
    dd 0xc88a0b03, 0x05040d04, 0xb2a5705f    ; 08368: v_dual_fmamk_f32 v5, v3, 0xb2a5705f, v5 :: v_dual_sub_f32 v4, v4, v6
    dd 0xbf8701b1    ; 08374: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_3)
    dd 0x06080b04    ; 08378: v_add_f32_e32 v4, v4, v5
    dd 0x7e0a1106    ; 0837c: v_cvt_i32_f32_e32 v5, v6
    dd 0x7c3c06ff, 0x42ce8ed0    ; 08380: v_cmp_nlt_f32_e32 vcc_lo, 0x42ce8ed0, v3
    dd 0x7e084b04    ; 08388: v_exp_f32_e32 v4, v4
    dd 0x7e000000    ; 0838c: v_nop
    dd 0xbf870095    ; 08390: s_delay_alu instid0(TRANS32_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd71c0004, 0x02020b04    ; 08394: v_ldexp_f32 v4, v4, v5
    dd 0x02080880    ; 0839c: v_cndmask_b32_e32 v4, 0, v4, vcc_lo
    dd 0x7c3606ff, 0xc2b17218    ; 083a0: v_cmp_ngt_f32_e32 vcc_lo, 0xc2b17218, v3
    dd 0xbf870092    ; 083a8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x020608ff, 0x7f800000    ; 083ac: v_cndmask_b32_e32 v3, 0x7f800000, v4, vcc_lo
    dd 0x060606f2    ; 083b4: v_add_f32_e32 v3, 1.0, v3
    dd 0xbf8702a1    ; 083b8: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(TRANS32_DEP_1)
    dd 0x7e065503    ; 083bc: v_rcp_f32_e32 v3, v3
    dd 0x7e000000    ; 083c0: v_nop
    dd 0x06060603    ; 083c4: v_add_f32_e32 v3, s3, v3
    dd 0x8c7e027e    ; 083c8: s_or_b32 exec_lo, exec_lo, s2
    dd 0x7e3e0280    ; 083cc: v_mov_b32_e32 v31, 0
    dd 0xbf870001    ; 083d0: s_delay_alu instid0(VALU_DEP_1)
    dd 0x50083d00    ; 083d4: v_add_nc_u64_e32 v[4:5], v[0:1], v[30:31]
    dd 0xbf880f9f    ; 083d8: s_wait_alu depctr_va_vdst(0)
    dd 0xee06807c, 0x01800000, 0x00000004    ; 083dc: global_store_b32 v[4:5], v3, off
    dd 0xbfc50000    ; 083e8: s_wait_xcnt 0x0
    dd 0x8c7e057e    ; 083ec: s_or_b32 exec_lo, exec_lo, s5
    dd 0xbf88ff83    ; 083f0: s_wait_alu depctr_vm_vsrc(0)
    dd 0xc9087080, 0x03045c80    ; 083f4: v_dual_add_f32 v3, 0, v56 :: v_dual_add_f32 v4, 0, v46
    dd 0xf4100000, 0xf80000c8    ; 083fc: s_load_b32 s0, s[0:1], 0xc8 nv
    dd 0xbfc50000    ; 08404: s_wait_xcnt 0x0
    dd 0xbe810080    ; 08408: s_mov_b32 s1, 0
    dd 0xbf870091    ; 0840c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf104080, 0x00360133, 0x03000305    ; 08410: v_dual_add_f32 v5, 0, v54 :: v_dual_add_f32 v3, v51, v3
    dd 0xc9080929, 0x04040b32    ; 0841c: v_dual_add_f32 v4, v41, v4 :: v_dual_add_f32 v5, v50, v5
    dd 0xbf870091    ; 08424: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xc9080737, 0x0304092a    ; 08428: v_dual_add_f32 v3, v55, v3 :: v_dual_add_f32 v4, v42, v4
    dd 0xc9080731, 0x03040926    ; 08430: v_dual_add_f32 v3, v49, v3 :: v_dual_add_f32 v4, v38, v4
    dd 0xbf8700b1    ; 08438: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_1)
    dd 0xc9080735, 0x03040928    ; 0843c: v_dual_add_f32 v3, v53, v3 :: v_dual_add_f32 v4, v40, v4
    dd 0xbfc70000    ; 08444: s_wait_kmcnt 0x0
    dd 0xbf048100    ; 08448: s_cmp_lt_i32 s0, 1
    dd 0x0606072f    ; 0844c: v_add_f32_e32 v3, v47, v3
    dd 0xbf870091    ; 08450: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xc9080923, 0x04020730    ; 08454: v_dual_add_f32 v4, v35, v4 :: v_dual_add_f32 v3, v48, v3
    dd 0x06080924    ; 0845c: v_add_f32_e32 v4, v36, v4
    dd 0xbf870091    ; 08460: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xc908072c, 0x0304091d    ; 08464: v_dual_add_f32 v3, v44, v3 :: v_dual_add_f32 v4, v29, v4
    dd 0x06060705    ; 0846c: v_add_f32_e32 v3, v5, v3
    dd 0xbf870091    ; 08470: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x0606072d    ; 08474: v_add_f32_e32 v3, v45, v3
    dd 0x0606072b    ; 08478: v_add_f32_e32 v3, v43, v3
    dd 0xbf870091    ; 0847c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06060727    ; 08480: v_add_f32_e32 v3, v39, v3
    dd 0x06060725    ; 08484: v_add_f32_e32 v3, v37, v3
    dd 0xbf870091    ; 08488: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06060704    ; 0848c: v_add_f32_e32 v3, v4, v3
    dd 0x06060722    ; 08490: v_add_f32_e32 v3, v34, v3
    dd 0xbf870091    ; 08494: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06060721    ; 08498: v_add_f32_e32 v3, v33, v3
    dd 0x10040702    ; 0849c: v_mul_f32_e32 v2, v2, v3
    dd 0xbf870091    ; 084a0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x1004051c    ; 084a4: v_mul_f32_e32 v2, v28, v2
    dd 0x06040516    ; 084a8: v_add_f32_e32 v2, v22, v2
    dd 0xbf870141    ; 084ac: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_2)
    dd 0x7e0602fa, 0xff000002    ; 084b0: v_mov_b32_dpp v3, v2 quad_perm:[0,0,0,0] row_mask:0xf bank_mask:0xf
    dd 0x7e0802fa, 0xff005502    ; 084b8: v_mov_b32_dpp v4, v2 quad_perm:[1,1,1,1] row_mask:0xf bank_mask:0xf
    dd 0x7e0a02fa, 0xff00aa02    ; 084c0: v_mov_b32_dpp v5, v2 quad_perm:[2,2,2,2] row_mask:0xf bank_mask:0xf
    dd 0x7e0c02fa, 0xff00ff02    ; 084c8: v_mov_b32_dpp v6, v2 quad_perm:[3,3,3,3] row_mask:0xf bank_mask:0xf
    dd 0xd62a0003, 0x04160903    ; 084d0: v_max3_num_f32 v3, v3, v4, v5
    dd 0xbf870091    ; 084d8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2c060d03    ; 084dc: v_max_num_f32_e32 v3, v3, v6
    dd 0x08040702    ; 084e0: v_sub_f32_e32 v2, v2, v3
    dd 0xbf870091    ; 084e4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x100604ff, 0x3fb8aa3b    ; 084e8: v_mul_f32_e32 v3, 0x3fb8aa3b, v2
    dd 0xd6130004, 0x840dff02, 0x3fb8aa3b    ; 084f0: v_fma_f32 v4, v2, 0x3fb8aa3b, -v3
    dd 0x7e0a4703    ; 084fc: v_rndne_f32_e32 v5, v3
    dd 0xbf870121    ; 08500: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xc9440b03, 0x03040902, 0x32a5705f    ; 08504: v_dual_sub_f32 v3, v3, v5 :: v_dual_fmamk_f32 v4, v2, 0x32a5705f, v4
    dd 0x7c3604ff, 0xc2ce8ed0    ; 08510: v_cmp_ngt_f32_e32 vcc_lo, 0xc2ce8ed0, v2
    dd 0x06060903    ; 08518: v_add_f32_e32 v3, v3, v4
    dd 0x7e081105    ; 0851c: v_cvt_i32_f32_e32 v4, v5
    dd 0xbf8702a2    ; 08520: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(TRANS32_DEP_1)
    dd 0x7e064b03    ; 08524: v_exp_f32_e32 v3, v3
    dd 0x7e000000    ; 08528: v_nop
    dd 0xd71c0003, 0x02020903    ; 0852c: v_ldexp_f32 v3, v3, v4
    dd 0xbf870121    ; 08534: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x02060680    ; 08538: v_cndmask_b32_e32 v3, 0, v3, vcc_lo
    dd 0x7c3c04ff, 0x42b17218    ; 0853c: v_cmp_nlt_f32_e32 vcc_lo, 0x42b17218, v2
    dd 0x020406ff, 0x7f800000    ; 08544: v_cndmask_b32_e32 v2, 0x7f800000, v3, vcc_lo
    dd 0xbf8700a1    ; 0854c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x7e0602fa, 0xff000002    ; 08550: v_mov_b32_dpp v3, v2 quad_perm:[0,0,0,0] row_mask:0xf bank_mask:0xf
    dd 0x7e0802fa, 0xff005502    ; 08558: v_mov_b32_dpp v4, v2 quad_perm:[1,1,1,1] row_mask:0xf bank_mask:0xf
    dd 0x06060903    ; 08560: v_add_f32_e32 v3, v3, v4
    dd 0x7e0a02fa, 0xff00aa02    ; 08564: v_mov_b32_dpp v5, v2 quad_perm:[2,2,2,2] row_mask:0xf bank_mask:0xf
    dd 0x7e0802fa, 0xff00ff02    ; 0856c: v_mov_b32_dpp v4, v2 quad_perm:[3,3,3,3] row_mask:0xf bank_mask:0xf
    dd 0xbf870092    ; 08574: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06060b03    ; 08578: v_add_f32_e32 v3, v3, v5
    dd 0x06060903    ; 0857c: v_add_f32_e32 v3, v3, v4
    dd 0xbf8702a1    ; 08580: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(TRANS32_DEP_1)
    dd 0x7e065503    ; 08584: v_rcp_f32_e32 v3, v3
    dd 0x7e000000    ; 08588: v_nop
    dd 0x10040702    ; 0858c: v_mul_f32_e32 v2, v2, v3
    dd 0xbf870001    ; 08590: s_delay_alu instid0(VALU_DEP_1)
    dd 0x06040403    ; 08594: v_add_f32_e32 v2, s3, v2
    dd 0xbfa10028    ; 08598: s_cbranch_scc0 40
    dd 0x7e3e0280    ; 0859c: v_mov_b32_e32 v31, 0
    dd 0xbf870001    ; 085a0: s_delay_alu instid0(VALU_DEP_1)
    dd 0x50003d00    ; 085a4: v_add_nc_u64_e32 v[0:1], v[0:1], v[30:31]
    dd 0xbf880f9f    ; 085a8: s_wait_alu depctr_va_vdst(0)
    dd 0xee06807c, 0x01000000, 0x00002000    ; 085ac: global_store_b32 v[0:1], v2, off offset:32
    dd 0xbfb60003    ; 085b8: s_sendmsg sendmsg(MSG_DEALLOC_VGPRS)
    dd 0xbfb00000    ; 085bc: s_endpgm
    dd 0xbf870131    ; 085c0: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0xca100102, 0x03040102    ; 085c4: v_dual_mov_b32 v3, v2 :: v_dual_mov_b32 v4, v2
    dd 0xca100102, 0x05060102    ; 085cc: v_dual_mov_b32 v5, v2 :: v_dual_mov_b32 v6, v2
    dd 0x81018101    ; 085d4: s_add_co_i32 s1, s1, 1
    dd 0xd65b0003, 0x03fdff03, 0x32103210    ; 085d8: v_permlane16_b32 v3, v3, 0x32103210, 0x32103210
    dd 0xbf870193    ; 085e4: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd65b0004, 0x03fdff04, 0x76547654    ; 085e8: v_permlane16_b32 v4, v4, 0x76547654, 0x76547654
    dd 0xd65b0005, 0x03fdff05, 0xba98ba98    ; 085f4: v_permlane16_b32 v5, v5, 0xba98ba98, 0xba98ba98
    dd 0xd65b0006, 0x03fdff06, 0xfedcfedc    ; 08600: v_permlane16_b32 v6, v6, 0xfedcfedc, 0xfedcfedc
    dd 0xbf060100    ; 0860c: s_cmp_eq_u32 s0, s1
    dd 0xbf870093    ; 08610: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06060903    ; 08614: v_add_f32_e32 v3, v3, v4
    dd 0x06060b03    ; 08618: v_add_f32_e32 v3, v3, v5
    dd 0xbf870091    ; 0861c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06060d03    ; 08620: v_add_f32_e32 v3, v3, v6
    dd 0x06060603    ; 08624: v_add_f32_e32 v3, s3, v3
    dd 0xbf8702a1    ; 08628: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(TRANS32_DEP_1)
    dd 0x7e065503    ; 0862c: v_rcp_f32_e32 v3, v3
    dd 0x7e000000    ; 08630: v_nop
    dd 0x10040702    ; 08634: v_mul_f32_e32 v2, v2, v3
    dd 0xbfa2ffd8    ; 08638: s_cbranch_scc1 65496
    dd 0xbf068001    ; 0863c: s_cmp_eq_u32 s1, 0
    dd 0xbfa2ffdf    ; 08640: s_cbranch_scc1 65503
    dd 0xbf870131    ; 08644: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0x7e0602fa, 0xff000002    ; 08648: v_mov_b32_dpp v3, v2 quad_perm:[0,0,0,0] row_mask:0xf bank_mask:0xf
    dd 0x7e0802fa, 0xff005502    ; 08650: v_mov_b32_dpp v4, v2 quad_perm:[1,1,1,1] row_mask:0xf bank_mask:0xf
    dd 0x7e0a02fa, 0xff00aa02    ; 08658: v_mov_b32_dpp v5, v2 quad_perm:[2,2,2,2] row_mask:0xf bank_mask:0xf
    dd 0x06060903    ; 08660: v_add_f32_e32 v3, v3, v4
    dd 0x7e0802fa, 0xff00ff02    ; 08664: v_mov_b32_dpp v4, v2 quad_perm:[3,3,3,3] row_mask:0xf bank_mask:0xf
    dd 0xbf870092    ; 0866c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06060b03    ; 08670: v_add_f32_e32 v3, v3, v5
    dd 0x06060903    ; 08674: v_add_f32_e32 v3, v3, v4
    dd 0xbf870091    ; 08678: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06060603    ; 0867c: v_add_f32_e32 v3, s3, v3
    dd 0x7e065503    ; 08680: v_rcp_f32_e32 v3, v3
    dd 0x7e000000    ; 08684: v_nop
    dd 0xbf870005    ; 08688: s_delay_alu instid0(TRANS32_DEP_1)
    dd 0x10040702    ; 0868c: v_mul_f32_e32 v2, v2, v3
    dd 0xbfa0ffcb    ; 08690: s_branch 65483
    dd 0xbe9601ff, 0x00ffffff    ; 08694: s_mov_b64 s[22:23], 0xffffff
    dd 0xbe9201ff, 0x00ffffff    ; 0869c: s_mov_b64 s[18:19], 0xffffff
    dd 0x8c90fe0a, 0x00000000, 0xfe000000    ; 086a4: s_or_b64 s[16:17], s[10:11], 0xfe00000000000000
    dd 0xbe8300ff, 0x00100001    ; 086b0: s_mov_b32 s3, 0x100001
    dd 0xbe940004    ; 086b8: s_mov_b32 s20, s4
    dd 0xbe9c0006    ; 086bc: s_mov_b32 s28, s6
    dd 0xbe9e0016    ; 086c0: s_mov_b32 s30, s22
    dd 0xbe9f0017    ; 086c4: s_mov_b32 s31, s23
    dd 0xbe980008    ; 086c8: s_mov_b32 s24, s8
    dd 0xbe9a0016    ; 086cc: s_mov_b32 s26, s22
    dd 0xbe9b0017    ; 086d0: s_mov_b32 s27, s23
    dd 0xbeb000c1    ; 086d4: s_mov_b32 s48, -1
    dd 0xbf883f9f    ; 086d8: s_wait_alu depctr_va_vdst(3)
    dd 0xc405c07c, 0x408c2872, 0x00000001    ; 086dc: buffer_load_b128 v[114:117], v1, s[20:23], null offen scope:SCOPE_SYS
    dd 0xc405c07c, 0x408c3876, 0x00000001    ; 086e8: buffer_load_b128 v[118:121], v1, s[28:31], null offen scope:SCOPE_SYS
    dd 0xbf882f9f    ; 086f4: s_wait_alu depctr_va_vdst(2)
    dd 0xc405c07c, 0x408c307a, 0x00000001    ; 086f8: buffer_load_b128 v[122:125], v1, s[24:27], null offen scope:SCOPE_SYS
    dd 0xc405c07c, 0x408c207e, 0x00000001    ; 08704: buffer_load_b128 v[126:129], v1, s[16:19], null offen scope:SCOPE_SYS
    dd 0xbfc00002    ; 08710: s_wait_loadcnt 0x2
    dd 0xcc084082, 0x1a02ed72    ; 08714: v_pk_min_i16 v130, v114, v118
    dd 0xbfc00000    ; 0871c: s_wait_loadcnt 0x0
    dd 0xbf870091    ; 08720: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcc314082, 0x1dfaf582    ; 08724: v_pk_min3_i16 v130, v130, v122, v126
    dd 0xd43a006a, 0x020304ff, 0xffff8000    ; 0872c: v_cmp_eq_u16_e64 vcc_lo, 0x8000, v130.l
    dd 0xbf870002    ; 08738: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd43a1002, 0x020304ff, 0xffff8000    ; 0873c: v_cmp_eq_u16_e64 s2, 0x8000, v130.h op_sel:[0,1,0]
    dd 0x8c6a026a    ; 08748: s_or_b32 vcc_lo, vcc_lo, s2
    dd 0xbfa30005    ; 0874c: s_cbranch_vccz 5
    dd 0x8103c103    ; 08750: s_add_co_i32 s3, s3, -1
    dd 0xbf870009    ; 08754: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbf068003    ; 08758: s_cmp_eq_u32 s3, 0
    dd 0xbfa1ffde    ; 0875c: s_cbranch_scc0 65502
    dd 0xbeb00080    ; 08760: s_mov_b32 s48, 0
    dd 0xbf870009    ; 08764: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b6a307e    ; 08768: s_and_b32 vcc_lo, exec_lo, s48
    dd 0xbfa4df4e    ; 0876c: s_cbranch_vccnz 57166
    dd 0x8b6a057e    ; 08770: s_and_b32 vcc_lo, exec_lo, s5
    dd 0xbfa4df4c    ; 08774: s_cbranch_vccnz 57164
    dd 0xca100080, 0x82820081    ; 08778: v_dual_mov_b32 v130, 0 :: v_dual_mov_b32 v131, 1
    dd 0xbf880f9f    ; 08780: s_wait_alu depctr_va_vdst(0)
    dd 0xee06803a, 0x418c0000, 0x00000082    ; 08784: global_store_b32 v130, v131, s[58:59] scope:SCOPE_SYS
    dd 0xbfa0df45    ; 08790: s_branch 57157
    dd 0x4a032436    ; 08794: v_add_nc_u32_e32 v1, s54, v146
    dd 0xbe9601ff, 0x00ffffff    ; 08798: s_mov_b64 s[22:23], 0xffffff
    dd 0xbea601ff, 0x00ffffff    ; 087a0: s_mov_b64 s[38:39], 0xffffff
    dd 0x8ca4fe0a, 0x00000000, 0xfe000000    ; 087a8: s_or_b64 s[36:37], s[10:11], 0xfe00000000000000
    dd 0xbeb700ff, 0x00100001    ; 087b4: s_mov_b32 s55, 0x100001
    dd 0xbe940004    ; 087bc: s_mov_b32 s20, s4
    dd 0xbe9c0006    ; 087c0: s_mov_b32 s28, s6
    dd 0xbe9e0016    ; 087c4: s_mov_b32 s30, s22
    dd 0xbe9f0017    ; 087c8: s_mov_b32 s31, s23
    dd 0xbe980008    ; 087cc: s_mov_b32 s24, s8
    dd 0xbe9a0016    ; 087d0: s_mov_b32 s26, s22
    dd 0xbe9b0017    ; 087d4: s_mov_b32 s27, s23
    dd 0xbecb00c1    ; 087d8: s_mov_b32 s75, -1
    dd 0xbf880f9f    ; 087dc: s_wait_alu depctr_va_vdst(0)
    dd 0xc405c07c, 0x408c2856, 0x00000001    ; 087e0: buffer_load_b128 v[86:89], v1, s[20:23], null offen scope:SCOPE_SYS
    dd 0xc405c07c, 0x408c385a, 0x00000001    ; 087ec: buffer_load_b128 v[90:93], v1, s[28:31], null offen scope:SCOPE_SYS
    dd 0xc405c07c, 0x408c305e, 0x00000001    ; 087f8: buffer_load_b128 v[94:97], v1, s[24:27], null offen scope:SCOPE_SYS
    dd 0xc405c07c, 0x408c4862, 0x00000001    ; 08804: buffer_load_b128 v[98:101], v1, s[36:39], null offen scope:SCOPE_SYS
    dd 0xbfc00002    ; 08810: s_wait_loadcnt 0x2
    dd 0xbf88ff83    ; 08814: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcc084066, 0x1a02b556    ; 08818: v_pk_min_i16 v102, v86, v90
    dd 0xbfc00000    ; 08820: s_wait_loadcnt 0x0
    dd 0xbf870091    ; 08824: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcc314066, 0x1d8abd66    ; 08828: v_pk_min3_i16 v102, v102, v94, v98
    dd 0x7c74ccff, 0xffff8000    ; 08830: v_cmp_eq_u16_e32 vcc_lo, 0x8000, v102.l
    dd 0xbf870002    ; 08838: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd43a1002, 0x0202ccff, 0xffff8000    ; 0883c: v_cmp_eq_u16_e64 s2, 0x8000, v102.h op_sel:[0,1,0]
    dd 0x8c6a026a    ; 08848: s_or_b32 vcc_lo, vcc_lo, s2
    dd 0xbfa30005    ; 0884c: s_cbranch_vccz 5
    dd 0x8137c137    ; 08850: s_add_co_i32 s55, s55, -1
    dd 0xbf870009    ; 08854: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbf068037    ; 08858: s_cmp_eq_u32 s55, 0
    dd 0xbfa1ffdf    ; 0885c: s_cbranch_scc0 65503
    dd 0xbecb0080    ; 08860: s_mov_b32 s75, 0
    dd 0xbf870009    ; 08864: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b6a4b7e    ; 08868: s_and_b32 vcc_lo, exec_lo, s75
    dd 0xbfa4e445    ; 0886c: s_cbranch_vccnz 58437
    dd 0x8b6a057e    ; 08870: s_and_b32 vcc_lo, exec_lo, s5
    dd 0xbfa4e443    ; 08874: s_cbranch_vccnz 58435
    dd 0xca100080, 0x01660081    ; 08878: v_dual_mov_b32 v1, 0 :: v_dual_mov_b32 v102, 1
    dd 0xbf880f9f    ; 08880: s_wait_alu depctr_va_vdst(0)
    dd 0xee06803a, 0x330c0000, 0x00000001    ; 08884: global_store_b32 v1, v102, s[58:59] scope:SCOPE_SYS
    dd 0xbfa0e43c    ; 08890: s_branch 58428
    dd 0x4a972409    ; 08894: v_add_nc_u32_e32 v75, s9, v146
    dd 0xbe9601ff, 0x00ffffff    ; 08898: s_mov_b64 s[22:23], 0xffffff
    dd 0xbea601ff, 0x00ffffff    ; 088a0: s_mov_b64 s[38:39], 0xffffff
    dd 0x8ca4fe0a, 0x00000000, 0xfe000000    ; 088a8: s_or_b64 s[36:37], s[10:11], 0xfe00000000000000
    dd 0xbebc00ff, 0x00100001    ; 088b4: s_mov_b32 s60, 0x100001
    dd 0xbe940004    ; 088bc: s_mov_b32 s20, s4
    dd 0xbe9c0006    ; 088c0: s_mov_b32 s28, s6
    dd 0xbe9e0016    ; 088c4: s_mov_b32 s30, s22
    dd 0xbe9f0017    ; 088c8: s_mov_b32 s31, s23
    dd 0xbe980008    ; 088cc: s_mov_b32 s24, s8
    dd 0xbe9a0016    ; 088d0: s_mov_b32 s26, s22
    dd 0xbe9b0017    ; 088d4: s_mov_b32 s27, s23
    dd 0xbebd00c1    ; 088d8: s_mov_b32 s61, -1
    dd 0xbf880f9f    ; 088dc: s_wait_alu depctr_va_vdst(0)
    dd 0xc405c07c, 0x408c283a, 0x0000004b    ; 088e0: buffer_load_b128 v[58:61], v75, s[20:23], null offen scope:SCOPE_SYS
    dd 0xc405c07c, 0x408c383e, 0x0000004b    ; 088ec: buffer_load_b128 v[62:65], v75, s[28:31], null offen scope:SCOPE_SYS
    dd 0xc405c07c, 0x408c3042, 0x0000004b    ; 088f8: buffer_load_b128 v[66:69], v75, s[24:27], null offen scope:SCOPE_SYS
    dd 0xc405c07c, 0x408c4846, 0x0000004b    ; 08904: buffer_load_b128 v[70:73], v75, s[36:39], null offen scope:SCOPE_SYS
    dd 0xbfc00002    ; 08910: s_wait_loadcnt 0x2
    dd 0xcc08404c, 0x1a027d3a    ; 08914: v_pk_min_i16 v76, v58, v62
    dd 0xbfc00000    ; 0891c: s_wait_loadcnt 0x0
    dd 0xbf870091    ; 08920: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcc31404c, 0x1d1a854c    ; 08924: v_pk_min3_i16 v76, v76, v66, v70
    dd 0x7c7498ff, 0xffff8000    ; 0892c: v_cmp_eq_u16_e32 vcc_lo, 0x8000, v76.l
    dd 0xbf870002    ; 08934: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd43a1002, 0x020298ff, 0xffff8000    ; 08938: v_cmp_eq_u16_e64 s2, 0x8000, v76.h op_sel:[0,1,0]
    dd 0x8c6a026a    ; 08944: s_or_b32 vcc_lo, vcc_lo, s2
    dd 0xbfa30005    ; 08948: s_cbranch_vccz 5
    dd 0x813cc13c    ; 0894c: s_add_co_i32 s60, s60, -1
    dd 0xbf870009    ; 08950: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbf06803c    ; 08954: s_cmp_eq_u32 s60, 0
    dd 0xbfa1ffe0    ; 08958: s_cbranch_scc0 65504
    dd 0xbebd0080    ; 0895c: s_mov_b32 s61, 0
    dd 0xbf870009    ; 08960: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b6a3d7e    ; 08964: s_and_b32 vcc_lo, exec_lo, s61
    dd 0xbfa4e912    ; 08968: s_cbranch_vccnz 59666
    dd 0x8b6a057e    ; 0896c: s_and_b32 vcc_lo, exec_lo, s5
    dd 0xbfa4e910    ; 08970: s_cbranch_vccnz 59664
    dd 0xbf88ff83    ; 08974: s_wait_alu depctr_vm_vsrc(0)
    dd 0xca100080, 0x4b4c0081    ; 08978: v_dual_mov_b32 v75, 0 :: v_dual_mov_b32 v76, 1
    dd 0xbf880f9f    ; 08980: s_wait_alu depctr_va_vdst(0)
    dd 0xee06803a, 0x260c0000, 0x0000004b    ; 08984: global_store_b32 v75, v76, s[58:59] scope:SCOPE_SYS
    dd 0xbfa0e908    ; 08990: s_branch 59656
    dd 0x4a612407    ; 08994: v_add_nc_u32_e32 v48, s7, v146
    dd 0xbe9601ff, 0x00ffffff    ; 08998: s_mov_b64 s[22:23], 0xffffff
    dd 0xbea601ff, 0x00ffffff    ; 089a0: s_mov_b64 s[38:39], 0xffffff
    dd 0x8ca4fe0a, 0x00000000, 0xfe000000    ; 089a8: s_or_b64 s[36:37], s[10:11], 0xfe00000000000000
    dd 0xbe8900ff, 0x00100001    ; 089b4: s_mov_b32 s9, 0x100001
    dd 0xbe940004    ; 089bc: s_mov_b32 s20, s4
    dd 0xbe9c0006    ; 089c0: s_mov_b32 s28, s6
    dd 0xbe9e0016    ; 089c4: s_mov_b32 s30, s22
    dd 0xbe9f0017    ; 089c8: s_mov_b32 s31, s23
    dd 0xbe980008    ; 089cc: s_mov_b32 s24, s8
    dd 0xbe9a0016    ; 089d0: s_mov_b32 s26, s22
    dd 0xbe9b0017    ; 089d4: s_mov_b32 s27, s23
    dd 0xbebe00c1    ; 089d8: s_mov_b32 s62, -1
    dd 0xbf880f9f    ; 089dc: s_wait_alu depctr_va_vdst(0)
    dd 0xc405c07c, 0x408c2826, 0x00000030    ; 089e0: buffer_load_b128 v[38:41], v48, s[20:23], null offen scope:SCOPE_SYS
    dd 0xc405c07c, 0x408c3822, 0x00000030    ; 089ec: buffer_load_b128 v[34:37], v48, s[28:31], null offen scope:SCOPE_SYS
    dd 0xc405c07c, 0x408c300a, 0x00000030    ; 089f8: buffer_load_b128 v[10:13], v48, s[24:27], null offen scope:SCOPE_SYS
    dd 0xc405c07c, 0x408c4806, 0x00000030    ; 08a04: buffer_load_b128 v[6:9], v48, s[36:39], null offen scope:SCOPE_SYS
    dd 0xbfc00002    ; 08a10: s_wait_loadcnt 0x2
    dd 0xcc084031, 0x1a024526    ; 08a14: v_pk_min_i16 v49, v38, v34
    dd 0xbfc00000    ; 08a1c: s_wait_loadcnt 0x0
    dd 0xbf870091    ; 08a20: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcc314031, 0x1c1a1531    ; 08a24: v_pk_min3_i16 v49, v49, v10, v6
    dd 0x7c7462ff, 0xffff8000    ; 08a2c: v_cmp_eq_u16_e32 vcc_lo, 0x8000, v49.l
    dd 0xbf870002    ; 08a34: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd43a1002, 0x020262ff, 0xffff8000    ; 08a38: v_cmp_eq_u16_e64 s2, 0x8000, v49.h op_sel:[0,1,0]
    dd 0x8c6a026a    ; 08a44: s_or_b32 vcc_lo, vcc_lo, s2
    dd 0xbfa30005    ; 08a48: s_cbranch_vccz 5
    dd 0x8109c109    ; 08a4c: s_add_co_i32 s9, s9, -1
    dd 0xbf870009    ; 08a50: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbf068009    ; 08a54: s_cmp_eq_u32 s9, 0
    dd 0xbfa1ffe0    ; 08a58: s_cbranch_scc0 65504
    dd 0xbebe0080    ; 08a5c: s_mov_b32 s62, 0
    dd 0xbf870009    ; 08a60: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b6a3e7e    ; 08a64: s_and_b32 vcc_lo, exec_lo, s62
    dd 0xbfa4edd6    ; 08a68: s_cbranch_vccnz 60886
    dd 0x8b6a057e    ; 08a6c: s_and_b32 vcc_lo, exec_lo, s5
    dd 0xbfa4edd4    ; 08a70: s_cbranch_vccnz 60884
    dd 0xbf88ff83    ; 08a74: s_wait_alu depctr_vm_vsrc(0)
    dd 0xca100080, 0x30300081    ; 08a78: v_dual_mov_b32 v48, 0 :: v_dual_mov_b32 v49, 1
    dd 0xbf880f9f    ; 08a80: s_wait_alu depctr_va_vdst(0)
    dd 0xee06803a, 0x188c0000, 0x00000030    ; 08a84: global_store_b32 v48, v49, s[58:59] scope:SCOPE_SYS
    dd 0xbfa0edcc    ; 08a90: s_branch 60876
