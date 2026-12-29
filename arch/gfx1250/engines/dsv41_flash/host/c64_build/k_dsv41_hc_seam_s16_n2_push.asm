; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT
; Hyper-connection seam for 385..1024 rows, N 2.
; LDS 122368 B, kernarg 216 B, code 33348 B.
bits 64

    db 0x00, 0xde, 0x01, 0x00, 0x00, 0x00, 0x00, 0x00, 0xd8, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00
    db 0x00, 0x01, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00
    db 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0xf0, 0x0f, 0x00, 0x00
    db 0x0f, 0x00, 0x0f, 0xc0, 0x84, 0x00, 0x00, 0x00, 0x08, 0x04, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00
    times (256 - 64) db 0

    dd 0xb9800641, 0x00000001    ; 00000: s_setreg_imm32_b32 hwreg(HW_REG_WAVE_MODE, 25, 1), 1
    dd 0xbec00180    ; 00008: s_mov_b64 s[64:65], 0
    dd 0x7e000000    ; 0000c: v_nop
    dd 0xee174040, 0x00040000, 0x00000000    ; 00010: global_prefetch_b8 v0, s[64:65] scope:SCOPE_SE
    dd 0xb980081a, 0x00000002    ; 0001c: s_setreg_imm32_b32 hwreg(HW_REG_WAVE_SCHED_MODE, 0, 2), 2
    dd 0xbf850001    ; 00024: s_clause 0x1
    dd 0xf4102580, 0xf8000060    ; 00028: s_load_b64 s[22:23], s[0:1], 0x60 nv
    dd 0xf4101100, 0xf80000bc    ; 00030: s_load_b32 s68, s[0:1], 0xbc nv
    dd 0x8b078f72    ; 00038: s_and_b32 s7, ttmp6, 15
    dd 0x9302ff72, 0x0004000c    ; 0003c: s_bfe_u32 s2, ttmp6, 0x4000c
    dd 0xbe940081    ; 00044: s_mov_b32 s20, 1
    dd 0xbe8b0080    ; 00048: s_mov_b32 s11, 0
    dd 0xb88a199c    ; 0004c: s_getreg_b32 s10, hwreg(HW_REG_IB_STS2, 6, 4)
    dd 0xbe8900ff, 0x00014000    ; 00050: s_mov_b32 s9, 0x14000
    dd 0xbe880098    ; 00058: s_mov_b32 s8, 24
    dd 0xbe8600ff, 0x00180000    ; 0005c: s_mov_b32 s6, 0x180000
    dd 0xbe8500ff, 0x00800000    ; 00064: s_mov_b32 s5, 0x800000
    dd 0xbe8400ff, 0x07100000    ; 0006c: s_mov_b32 s4, 0x7100000
    dd 0xbe9a00ff, 0x00ffffff    ; 00074: s_mov_b32 s26, 0xffffff
    dd 0x81028102    ; 0007c: s_add_co_i32 s2, s2, 1
    dd 0xf4100c00, 0xf80000b0    ; 00080: s_load_b32 s48, s[0:1], 0xb0 nv
    dd 0x960c0275    ; 00088: s_mul_i32 s12, ttmp9, s2
    dd 0xf4102080, 0xf8000040    ; 0008c: s_load_b64 s[2:3], s[0:1], 0x40 nv
    dd 0x81150c07    ; 00094: s_add_co_i32 s21, s7, s12
    dd 0xbf850001    ; 00098: s_clause 0x1
    dd 0xf4106300, 0xf8000000    ; 0009c: s_load_b256 s[12:19], s[0:1], 0x0 nv
    dd 0xf4102e80, 0xf80000d0    ; 000a4: s_load_b64 s[58:59], s[0:1], 0xd0 nv
    dd 0xbe870005    ; 000ac: s_mov_b32 s7, s5
    dd 0xbeac0014    ; 000b0: s_mov_b32 s44, s20
    dd 0xbe9b000b    ; 000b4: s_mov_b32 s27, s11
    dd 0xbe9e001a    ; 000b8: s_mov_b32 s30, s26
    dd 0xbe9f000b    ; 000bc: s_mov_b32 s31, s11
    dd 0xbea6001a    ; 000c0: s_mov_b32 s38, s26
    dd 0xbea7000b    ; 000c4: s_mov_b32 s39, s11
    dd 0xbeaa001a    ; 000c8: s_mov_b32 s42, s26
    dd 0xbeab000b    ; 000cc: s_mov_b32 s43, s11
    dd 0x7f060280    ; 000d0: v_mov_b32_e32 v131, 0
    dd 0x7e300500    ; 000d4: v_readfirstlane_b32 s24, v0
    dd 0x3730009f    ; 000d8: v_and_b32_e32 v152, 31, v0
    dd 0x85428518    ; 000dc: s_lshr_b32 s66, s24, 5
    dd 0xbf06800a    ; 000e0: s_cmp_eq_u32 s10, 0
    dd 0x960aff42, 0x00001b00    ; 000e4: s_mul_i32 s10, s66, 0x1b00
    dd 0x98191575    ; 000ec: s_cselect_b32 s25, ttmp9, s21
    dd 0x85458718    ; 000f0: s_lshr_b32 s69, s24, 7
    dd 0x931cff18, 0x00020005    ; 000f4: s_bfe_u32 s28, s24, 0x20005
    dd 0x841d8118    ; 000fc: s_lshl_b32 s29, s24, 1
    dd 0x85188318    ; 00100: s_lshr_b32 s24, s24, 3
    dd 0x8115ff0a, 0x00010200    ; 00104: s_add_co_i32 s21, s10, 0x10200
    dd 0x812dff0a, 0x00010f80    ; 0010c: s_add_co_i32 s45, s10, 0x10f80
    dd 0x96a1ff19, 0xcccccccd    ; 00114: s_mul_hi_u32 s33, s25, 0xcccccccd
    dd 0x960aff1c, 0x00005000    ; 0011c: s_mul_i32 s10, s28, 0x5000
    dd 0x8b1cff1d, 0x00000100    ; 00124: s_and_b32 s28, s29, 0x100
    dd 0x841d8845    ; 0012c: s_lshl_b32 s29, s69, 8
    dd 0x8b468c18    ; 00130: s_and_b32 s70, s24, 12
    dd 0x85188321    ; 00134: s_lshr_b32 s24, s33, 3
    dd 0xbfc70000    ; 00138: s_wait_kmcnt 0x0
    dd 0xa9960a16    ; 0013c: s_add_nc_u64 s[22:23], s[22:23], s[10:11]
    dd 0x960a8a18    ; 00140: s_mul_i32 s10, s24, 10
    dd 0x84418418    ; 00144: s_lshl_b32 s65, s24, 4
    dd 0x81c30a19    ; 00148: s_sub_co_i32 s67, s25, s10
    dd 0x8c214146    ; 0014c: s_or_b32 s33, s70, s65
    dd 0x8131c144    ; 00150: s_add_co_i32 s49, s68, -1
    dd 0x84198943    ; 00154: s_lshl_b32 s25, s67, 9
    dd 0xbe98000c    ; 00158: s_mov_b32 s24, s12
    dd 0x8c0a191c    ; 0015c: s_or_b32 s10, s28, s25
    dd 0xbe9c000e    ; 00160: s_mov_b32 s28, s14
    dd 0x84a2820a    ; 00164: s_lshl_b64 s[34:35], s[10:11], 2
    dd 0xbe8a00ff, 0x00010000    ; 00168: s_mov_b32 s10, 0x10000
    dd 0xa9b42216    ; 00170: s_add_nc_u64 s[52:53], s[22:23], s[34:35]
    dd 0xbea40010    ; 00174: s_mov_b32 s36, s16
    dd 0x8b16ff35, 0x01ffffff    ; 00178: s_and_b32 s22, s53, 0x1ffffff
    dd 0xa9aeff34, 0x00000080    ; 00180: s_add_nc_u64 s[46:47], s[52:53], 0x80
    dd 0x8c17ff16, 0x80000000    ; 00188: s_or_b32 s23, s22, 0x80000000
    dd 0x8b22ff2f, 0x01ffffff    ; 00190: s_and_b32 s34, s47, 0x1ffffff
    dd 0xbe960034    ; 00198: s_mov_b32 s22, s52
    dd 0x8c2fff22, 0x80000000    ; 0019c: s_or_b32 s47, s34, 0x80000000
    dd 0xd0710001, 0x7c100000, 0x7c7c0414    ; 001a4: tensor_load_to_lds s[20:23], s[4:11] th:TH_LOAD_NT
    dd 0x7e000000    ; 001b0: v_nop
    dd 0xbfcb000a    ; 001b4: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c100000, 0x7c7c042c    ; 001b8: tensor_load_to_lds s[44:47], s[4:11] th:TH_LOAD_NT
    dd 0x7e000000    ; 001c4: v_nop
    dd 0x8c0a191d    ; 001c8: s_or_b32 s10, s29, s25
    dd 0xbf044421    ; 001cc: s_cmp_lt_i32 s33, s68
    dd 0x31053084    ; 001d0: v_lshlrev_b32_e32 v130, 4, v152
    dd 0x984080c1    ; 001d4: s_cselect_b32 s64, -1, 0
    dd 0x892e3121    ; 001d8: s_min_i32 s46, s33, s49
    dd 0x8c488121    ; 001dc: s_or_b32 s72, s33, 1
    dd 0x8c478221    ; 001e0: s_or_b32 s71, s33, 2
    dd 0x8c148321    ; 001e4: s_or_b32 s20, s33, 3
    dd 0x8c19ff0d, 0xfe000000    ; 001e8: s_or_b32 s25, s13, 0xfe000000
    dd 0x8c1dff0f, 0xfe000000    ; 001f0: s_or_b32 s29, s15, 0xfe000000
    dd 0x8c25ff11, 0xfe000000    ; 001f8: s_or_b32 s37, s17, 0xfe000000
    dd 0x8ca8fe12, 0x00000000, 0xfe000000    ; 00200: s_or_b64 s[40:41], s[18:19], 0xfe00000000000000
    dd 0x892c3148    ; 0020c: s_min_i32 s44, s72, s49
    dd 0x89223147    ; 00210: s_min_i32 s34, s71, s49
    dd 0x89083114    ; 00214: s_min_i32 s8, s20, s49
    dd 0x862f9f2e    ; 00218: s_ashr_i32 s47, s46, 31
    dd 0x9606302e    ; 0021c: s_mul_i32 s6, s46, s48
    dd 0xaa84ff2e, 0x00005000    ; 00220: s_mul_u64 s[4:5], s[46:47], 0x5000
    dd 0x81060a06    ; 00228: s_add_co_i32 s6, s6, s10
    dd 0x862d9f2c    ; 0022c: s_ashr_i32 s45, s44, 31
    dd 0x9649302c    ; 00230: s_mul_i32 s73, s44, s48
    dd 0x86239f22    ; 00234: s_ashr_i32 s35, s34, 31
    dd 0x96113022    ; 00238: s_mul_i32 s17, s34, s48
    dd 0x86099f08    ; 0023c: s_ashr_i32 s9, s8, 31
    dd 0x960f3008    ; 00240: s_mul_i32 s15, s8, s48
    dd 0x840d8106    ; 00244: s_lshl_b32 s13, s6, 1
    dd 0xaa86ff2c, 0x00005000    ; 00248: s_mul_u64 s[6:7], s[44:45], 0x5000
    dd 0x81490a49    ; 00250: s_add_co_i32 s73, s73, s10
    dd 0xaa96ff22, 0x00005000    ; 00254: s_mul_u64 s[22:23], s[34:35], 0x5000
    dd 0x81110a11    ; 0025c: s_add_co_i32 s17, s17, s10
    dd 0xaab0ff08, 0x00005000    ; 00260: s_mul_u64 s[48:49], s[8:9], 0x5000
    dd 0x810f0a0f    ; 00268: s_add_co_i32 s15, s15, s10
    dd 0xa9840a04    ; 0026c: s_add_nc_u64 s[4:5], s[4:5], s[10:11]
    dd 0xa9860a06    ; 00270: s_add_nc_u64 s[6:7], s[6:7], s[10:11]
    dd 0x84b68104    ; 00274: s_lshl_b64 s[54:55], s[4:5], 1
    dd 0xa9840a16    ; 00278: s_add_nc_u64 s[4:5], s[22:23], s[10:11]
    dd 0xa9960a30    ; 0027c: s_add_nc_u64 s[22:23], s[48:49], s[10:11]
    dd 0xa9b03602    ; 00280: s_add_nc_u64 s[48:49], s[2:3], s[54:55]
    dd 0x84bc8106    ; 00284: s_lshl_b64 s[60:61], s[6:7], 1
    dd 0xbf881f9f    ; 00288: s_wait_alu depctr_va_vdst(1)
    dd 0xbf850003    ; 0028c: s_clause 0x3
    dd 0xee05c030, 0x0001000a, 0x00000098    ; 00290: global_load_b128 v[10:13], v152, s[48:49] scale_offset
    dd 0xee05c030, 0x00010066, 0x00780098    ; 0029c: global_load_b128 v[102:105], v152, s[48:49] offset:30720 scale_offset
    dd 0xee05c030, 0x0001006e, 0x00280098    ; 002a8: global_load_b128 v[110:113], v152, s[48:49] offset:10240 scale_offset
    dd 0xee05c030, 0x0001006a, 0x00500098    ; 002b4: global_load_b128 v[106:109], v152, s[48:49] offset:20480 scale_offset
    dd 0x84be8104    ; 002c0: s_lshl_b64 s[62:63], s[4:5], 1
    dd 0x84968116    ; 002c4: s_lshl_b64 s[22:23], s[22:23], 1
    dd 0xbf10803a    ; 002c8: s_cmp_eq_u64 s[58:59], 0
    dd 0xa9843c02    ; 002cc: s_add_nc_u64 s[4:5], s[2:3], s[60:61]
    dd 0x4a03040d    ; 002d0: v_add_nc_u32_e32 v1, s13, v130
    dd 0xbf850003    ; 002d4: s_clause 0x3
    dd 0xee05c004, 0x0001000e, 0x00000098    ; 002d8: global_load_b128 v[14:17], v152, s[4:5] scale_offset
    dd 0xee05c004, 0x0001004e, 0x00780098    ; 002e4: global_load_b128 v[78:81], v152, s[4:5] offset:30720 scale_offset
    dd 0xee05c004, 0x0001004a, 0x00500098    ; 002f0: global_load_b128 v[74:77], v152, s[4:5] offset:20480 scale_offset
    dd 0xee05c004, 0x00010052, 0x00280098    ; 002fc: global_load_b128 v[82:85], v152, s[4:5] offset:10240 scale_offset
    dd 0xbf880f9f    ; 00308: s_wait_alu depctr_va_vdst(0)
    dd 0xc405c07c, 0x408c307e, 0x00000001    ; 0030c: buffer_load_b128 v[126:129], v1, s[24:27], null offen scope:SCOPE_SYS
    dd 0xc405c07c, 0x408c387a, 0x00000001    ; 00318: buffer_load_b128 v[122:125], v1, s[28:31], null offen scope:SCOPE_SYS
    dd 0xc405c07c, 0x408c4876, 0x00000001    ; 00324: buffer_load_b128 v[118:121], v1, s[36:39], null offen scope:SCOPE_SYS
    dd 0xc405c07c, 0x408c5072, 0x00000001    ; 00330: buffer_load_b128 v[114:117], v1, s[40:43], null offen scope:SCOPE_SYS
    dd 0xbfc50004    ; 0033c: s_wait_xcnt 0x4
    dd 0xa9843e02    ; 00340: s_add_nc_u64 s[4:5], s[2:3], s[62:63]
    dd 0xd6460002, 0x06090249    ; 00344: v_lshl_add_u32 v2, s73, 1, v130
    dd 0xbf850003    ; 0034c: s_clause 0x3
    dd 0xee05c004, 0x0001002a, 0x00000098    ; 00350: global_load_b128 v[42:45], v152, s[4:5] scale_offset
    dd 0xee05c004, 0x00010032, 0x00780098    ; 0035c: global_load_b128 v[50:53], v152, s[4:5] offset:30720 scale_offset
    dd 0xee05c004, 0x0001002e, 0x00500098    ; 00368: global_load_b128 v[46:49], v152, s[4:5] offset:20480 scale_offset
    dd 0xee05c004, 0x00010036, 0x00280098    ; 00374: global_load_b128 v[54:57], v152, s[4:5] offset:10240 scale_offset
    dd 0xbf880f9f    ; 00380: s_wait_alu depctr_va_vdst(0)
    dd 0xc405c07c, 0x408c3062, 0x00000002    ; 00384: buffer_load_b128 v[98:101], v2, s[24:27], null offen scope:SCOPE_SYS
    dd 0xc405c07c, 0x408c385e, 0x00000002    ; 00390: buffer_load_b128 v[94:97], v2, s[28:31], null offen scope:SCOPE_SYS
    dd 0xc405c07c, 0x408c485a, 0x00000002    ; 0039c: buffer_load_b128 v[90:93], v2, s[36:39], null offen scope:SCOPE_SYS
    dd 0xc405c07c, 0x408c5056, 0x00000002    ; 003a8: buffer_load_b128 v[86:89], v2, s[40:43], null offen scope:SCOPE_SYS
    dd 0xa9821602    ; 003b4: s_add_nc_u64 s[2:3], s[2:3], s[22:23]
    dd 0xd646001a, 0x06090211    ; 003b8: v_lshl_add_u32 v26, s17, 1, v130
    dd 0xbf88ff83    ; 003c0: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf850003    ; 003c4: s_clause 0x3
    dd 0xee05c002, 0x00010002, 0x00000098    ; 003c8: global_load_b128 v[2:5], v152, s[2:3] scale_offset
    dd 0xee05c002, 0x00010012, 0x00780098    ; 003d4: global_load_b128 v[18:21], v152, s[2:3] offset:30720 scale_offset
    dd 0xee05c002, 0x00010006, 0x00500098    ; 003e0: global_load_b128 v[6:9], v152, s[2:3] offset:20480 scale_offset
    dd 0xee05c002, 0x00010016, 0x00280098    ; 003ec: global_load_b128 v[22:25], v152, s[2:3] offset:10240 scale_offset
    dd 0xbf880f9f    ; 003f8: s_wait_alu depctr_va_vdst(0)
    dd 0xc405c07c, 0x408c3046, 0x0000001a    ; 003fc: buffer_load_b128 v[70:73], v26, s[24:27], null offen scope:SCOPE_SYS
    dd 0xc405c07c, 0x408c3842, 0x0000001a    ; 00408: buffer_load_b128 v[66:69], v26, s[28:31], null offen scope:SCOPE_SYS
    dd 0xc405c07c, 0x408c483e, 0x0000001a    ; 00414: buffer_load_b128 v[62:65], v26, s[36:39], null offen scope:SCOPE_SYS
    dd 0xc405c07c, 0x408c503a, 0x0000001a    ; 00420: buffer_load_b128 v[58:61], v26, s[40:43], null offen scope:SCOPE_SYS
    dd 0x980d80c1    ; 0042c: s_cselect_b32 s13, -1, 0
    dd 0xbfc50000    ; 00430: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 00434: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd646001a, 0x0609020f    ; 00438: v_lshl_add_u32 v26, s15, 1, v130
    dd 0xbf034421    ; 00440: s_cmp_ge_i32 s33, s68
    dd 0xbf880f9f    ; 00444: s_wait_alu depctr_va_vdst(0)
    dd 0xc405c07c, 0x408c3026, 0x0000001a    ; 00448: buffer_load_b128 v[38:41], v26, s[24:27], null offen scope:SCOPE_SYS
    dd 0xc405c07c, 0x408c3822, 0x0000001a    ; 00454: buffer_load_b128 v[34:37], v26, s[28:31], null offen scope:SCOPE_SYS
    dd 0xc405c07c, 0x408c481e, 0x0000001a    ; 00460: buffer_load_b128 v[30:33], v26, s[36:39], null offen scope:SCOPE_SYS
    dd 0xbf88ff83    ; 0046c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xc405c07c, 0x408c501a, 0x0000001a    ; 00470: buffer_load_b128 v[26:29], v26, s[40:43], null offen scope:SCOPE_SYS
    dd 0xbfa20010    ; 0047c: s_cbranch_scc1 16
    dd 0xbfc00016    ; 00480: s_wait_loadcnt 0x16
    dd 0xcc084084, 0x1a02f57e    ; 00484: v_pk_min_i16 v132, v126, v122
    dd 0xbfc00014    ; 0048c: s_wait_loadcnt 0x14
    dd 0xbf870091    ; 00490: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcc314084, 0x1dcaed84    ; 00494: v_pk_min3_i16 v132, v132, v118, v114
    dd 0xd43a006a, 0x020308ff, 0xffff8000    ; 0049c: v_cmp_eq_u16_e64 vcc_lo, 0x8000, v132.l
    dd 0xbf870002    ; 004a8: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd43a1002, 0x020308ff, 0xffff8000    ; 004ac: v_cmp_eq_u16_e64 s2, 0x8000, v132.h op_sel:[0,1,0]
    dd 0x8c6a026a    ; 004b8: s_or_b32 vcc_lo, vcc_lo, s2
    dd 0xbfa41e61    ; 004bc: s_cbranch_vccnz 7777
    dd 0xbf850001    ; 004c0: s_clause 0x1
    dd 0xf4104100, 0xf8000048    ; 004c4: s_load_b128 s[4:7], s[0:1], 0x48 nv
    dd 0xf4102080, 0xf8000080    ; 004cc: s_load_b64 s[2:3], s[0:1], 0x80 nv
    dd 0x8b187e40    ; 004d4: s_and_b32 s24, s64, exec_lo
    dd 0xbfa10025    ; 004d8: s_cbranch_scc0 37
    dd 0xbe98000c    ; 004dc: s_mov_b32 s24, s12
    dd 0xbe9c000e    ; 004e0: s_mov_b32 s28, s14
    dd 0xbea40010    ; 004e4: s_mov_b32 s36, s16
    dd 0xbe9b0080    ; 004e8: s_mov_b32 s27, 0
    dd 0xbe9a00ff, 0x00ffffff    ; 004ec: s_mov_b32 s26, 0xffffff
    dd 0xbe9f001b    ; 004f4: s_mov_b32 s31, s27
    dd 0xbe9e001a    ; 004f8: s_mov_b32 s30, s26
    dd 0xbea6001a    ; 004fc: s_mov_b32 s38, s26
    dd 0xbea7001b    ; 00500: s_mov_b32 s39, s27
    dd 0xbeaa001a    ; 00504: s_mov_b32 s42, s26
    dd 0xbeab001b    ; 00508: s_mov_b32 s43, s27
    dd 0xbeb000ff, 0x80008000    ; 0050c: s_mov_b32 s48, 0x80008000
    dd 0x8ca8fe12, 0x00000000, 0xfe000000    ; 00514: s_or_b64 s[40:41], s[18:19], 0xfe00000000000000
    dd 0xbeb10030    ; 00520: s_mov_b32 s49, s48
    dd 0xbeb20030    ; 00524: s_mov_b32 s50, s48
    dd 0xbeb30030    ; 00528: s_mov_b32 s51, s48
    dd 0xbf870009    ; 0052c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x7f0c3a32    ; 00530: v_mov_b64_e32 v[134:135], s[50:51]
    dd 0xbf88ff83    ; 00534: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7f083a30    ; 00538: v_mov_b64_e32 v[132:133], s[48:49]
    dd 0xbf880f9f    ; 0053c: s_wait_alu depctr_va_vdst(0)
    dd 0xc407407c, 0x408c3084, 0x00000001    ; 00540: buffer_store_b128 v[132:135], v1, s[24:27], null offen scope:SCOPE_SYS
    dd 0xc407407c, 0x408c3884, 0x00000001    ; 0054c: buffer_store_b128 v[132:135], v1, s[28:31], null offen scope:SCOPE_SYS
    dd 0xc407407c, 0x408c4884, 0x00000001    ; 00558: buffer_store_b128 v[132:135], v1, s[36:39], null offen scope:SCOPE_SYS
    dd 0xc407407c, 0x408c5084, 0x00000001    ; 00564: buffer_store_b128 v[132:135], v1, s[40:43], null offen scope:SCOPE_SYS
    dd 0xbfc00017    ; 00570: s_wait_loadcnt 0x17
    dd 0xbfc50000    ; 00574: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 00578: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcc3d1001, 0x1a01e57e    ; 0057c: v_fma_mix_f32_bf16 v1, v126, 1.0, 0 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d187e, 0x1a01e57e    ; 00584: v_fma_mix_f32_bf16 v126, v126, 1.0, 0 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xca220080, 0x8496dc90    ; 0058c: v_dual_mov_b32 v132, 0 :: v_dual_lshlrev_b32 v151, 16, v110
    dd 0x312c1490    ; 00594: v_lshlrev_b32_e32 v150, 16, v10
    dd 0x3136cc90    ; 00598: v_lshlrev_b32_e32 v155, 16, v102
    dd 0x3134d490    ; 0059c: v_lshlrev_b32_e32 v154, 16, v106
    dd 0x373adcff, 0xffff0000    ; 005a0: v_and_b32_e32 v157, 0xffff0000, v110
    dd 0x373814ff, 0xffff0000    ; 005a8: v_and_b32_e32 v156, 0xffff0000, v10
    dd 0x373eccff, 0xffff0000    ; 005b0: v_and_b32_e32 v159, 0xffff0000, v102
    dd 0x373cd4ff, 0xffff0000    ; 005b8: v_and_b32_e32 v158, 0xffff0000, v106
    dd 0xcc3d100a, 0x1a01e57f    ; 005c0: v_fma_mix_f32_bf16 v10, v127, 1.0, 0 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1866, 0x1a01e57f    ; 005c8: v_fma_mix_f32_bf16 v102, v127, 1.0, 0 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0x3142de90    ; 005d0: v_lshlrev_b32_e32 v161, 16, v111
    dd 0x31401690    ; 005d4: v_lshlrev_b32_e32 v160, 16, v11
    dd 0x3146ce90    ; 005d8: v_lshlrev_b32_e32 v163, 16, v103
    dd 0x3144d690    ; 005dc: v_lshlrev_b32_e32 v162, 16, v107
    dd 0x374adeff, 0xffff0000    ; 005e0: v_and_b32_e32 v165, 0xffff0000, v111
    dd 0x374816ff, 0xffff0000    ; 005e8: v_and_b32_e32 v164, 0xffff0000, v11
    dd 0x374eceff, 0xffff0000    ; 005f0: v_and_b32_e32 v167, 0xffff0000, v103
    dd 0x374cd6ff, 0xffff0000    ; 005f8: v_and_b32_e32 v166, 0xffff0000, v107
    dd 0xcc3d100b, 0x1a01e580    ; 00600: v_fma_mix_f32_bf16 v11, v128, 1.0, 0 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1867, 0x1a01e580    ; 00608: v_fma_mix_f32_bf16 v103, v128, 1.0, 0 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0x3152e090    ; 00610: v_lshlrev_b32_e32 v169, 16, v112
    dd 0x31501890    ; 00614: v_lshlrev_b32_e32 v168, 16, v12
    dd 0x3156d090    ; 00618: v_lshlrev_b32_e32 v171, 16, v104
    dd 0x3154d890    ; 0061c: v_lshlrev_b32_e32 v170, 16, v108
    dd 0x375ae0ff, 0xffff0000    ; 00620: v_and_b32_e32 v173, 0xffff0000, v112
    dd 0x375818ff, 0xffff0000    ; 00628: v_and_b32_e32 v172, 0xffff0000, v12
    dd 0x375ed0ff, 0xffff0000    ; 00630: v_and_b32_e32 v175, 0xffff0000, v104
    dd 0x375cd8ff, 0xffff0000    ; 00638: v_and_b32_e32 v174, 0xffff0000, v108
    dd 0xcc3d100c, 0x1a01e581    ; 00640: v_fma_mix_f32_bf16 v12, v129, 1.0, 0 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1868, 0x1a01e581    ; 00648: v_fma_mix_f32_bf16 v104, v129, 1.0, 0 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0x3162e290    ; 00650: v_lshlrev_b32_e32 v177, 16, v113
    dd 0x31601a90    ; 00654: v_lshlrev_b32_e32 v176, 16, v13
    dd 0x3166d290    ; 00658: v_lshlrev_b32_e32 v179, 16, v105
    dd 0x3164da90    ; 0065c: v_lshlrev_b32_e32 v178, 16, v109
    dd 0x376ae2ff, 0xffff0000    ; 00660: v_and_b32_e32 v181, 0xffff0000, v113
    dd 0x37681aff, 0xffff0000    ; 00668: v_and_b32_e32 v180, 0xffff0000, v13
    dd 0x376ed2ff, 0xffff0000    ; 00670: v_and_b32_e32 v183, 0xffff0000, v105
    dd 0x376cdaff, 0xffff0000    ; 00678: v_and_b32_e32 v182, 0xffff0000, v109
    dd 0xbfc00016    ; 00680: s_wait_loadcnt 0x16
    dd 0xcc3d1001, 0x1c05e57a    ; 00684: v_fma_mix_f32_bf16 v1, v122, 1.0, v1 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d180d, 0x1df9e57a    ; 0068c: v_fma_mix_f32_bf16 v13, v122, 1.0, v126 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d100a, 0x1c29e57b    ; 00694: v_fma_mix_f32_bf16 v10, v123, 1.0, v10 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1866, 0x1d99e57b    ; 0069c: v_fma_mix_f32_bf16 v102, v123, 1.0, v102 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d100b, 0x1c2de57c    ; 006a4: v_fma_mix_f32_bf16 v11, v124, 1.0, v11 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1867, 0x1d9de57c    ; 006ac: v_fma_mix_f32_bf16 v103, v124, 1.0, v103 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d100c, 0x1c31e57d    ; 006b4: v_fma_mix_f32_bf16 v12, v125, 1.0, v12 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1868, 0x1da1e57d    ; 006bc: v_fma_mix_f32_bf16 v104, v125, 1.0, v104 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xbfc00015    ; 006c4: s_wait_loadcnt 0x15
    dd 0xcc3d1001, 0x1c05e576    ; 006c8: v_fma_mix_f32_bf16 v1, v118, 1.0, v1 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d180d, 0x1c35e576    ; 006d0: v_fma_mix_f32_bf16 v13, v118, 1.0, v13 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d100a, 0x1c29e577    ; 006d8: v_fma_mix_f32_bf16 v10, v119, 1.0, v10 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1866, 0x1d99e577    ; 006e0: v_fma_mix_f32_bf16 v102, v119, 1.0, v102 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d100b, 0x1c2de578    ; 006e8: v_fma_mix_f32_bf16 v11, v120, 1.0, v11 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1867, 0x1d9de578    ; 006f0: v_fma_mix_f32_bf16 v103, v120, 1.0, v103 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d100c, 0x1c31e579    ; 006f8: v_fma_mix_f32_bf16 v12, v121, 1.0, v12 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1868, 0x1da1e579    ; 00700: v_fma_mix_f32_bf16 v104, v121, 1.0, v104 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xbfc00014    ; 00708: s_wait_loadcnt 0x14
    dd 0xcc3d1001, 0x1c05e572    ; 0070c: v_fma_mix_f32_bf16 v1, v114, 1.0, v1 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d180d, 0x1c35e572    ; 00714: v_fma_mix_f32_bf16 v13, v114, 1.0, v13 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d100a, 0x1c29e573    ; 0071c: v_fma_mix_f32_bf16 v10, v115, 1.0, v10 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1866, 0x1d99e573    ; 00724: v_fma_mix_f32_bf16 v102, v115, 1.0, v102 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d100b, 0x1c2de574    ; 0072c: v_fma_mix_f32_bf16 v11, v116, 1.0, v11 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1867, 0x1d9de574    ; 00734: v_fma_mix_f32_bf16 v103, v116, 1.0, v103 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d100c, 0x1c31e575    ; 0073c: v_fma_mix_f32_bf16 v12, v117, 1.0, v12 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1868, 0x1da1e575    ; 00744: v_fma_mix_f32_bf16 v104, v117, 1.0, v104 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xd76d0001, 0x02021b01    ; 0074c: v_cvt_pk_bf16_f32 v1, v1, v13
    dd 0xd76d006a, 0x0202cd0a    ; 00754: v_cvt_pk_bf16_f32 v106, v10, v102
    dd 0xd76d006b, 0x0202cf0b    ; 0075c: v_cvt_pk_bf16_f32 v107, v11, v103
    dd 0x8432810a    ; 00764: s_lshl_b32 s50, s10, 1
    dd 0xd76d006c, 0x0202d10c    ; 00768: v_cvt_pk_bf16_f32 v108, v12, v104
    dd 0xbeb30080    ; 00770: s_mov_b32 s51, 0
    dd 0xaa9aff2e, 0x00000060    ; 00774: s_mul_u64 s[26:27], s[46:47], 0x60
    dd 0xaab0ff2e, 0x00002800    ; 0077c: s_mul_u64 s[48:49], s[46:47], 0x2800
    dd 0x8b187e40    ; 00784: s_and_b32 s24, s64, exec_lo
    dd 0xbfc70000    ; 00788: s_wait_kmcnt 0x0
    dd 0xa9b83202    ; 0078c: s_add_nc_u64 s[56:57], s[2:3], s[50:51]
    dd 0xa9821a06    ; 00790: s_add_nc_u64 s[2:3], s[6:7], s[26:27]
    dd 0xbf880f9f    ; 00794: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850005    ; 00798: s_clause 0x5
    dd 0xee05c002, 0x0000000a, 0x00000084    ; 0079c: global_load_b128 v[10:13], v132, s[2:3]
    dd 0xee05c002, 0x00000066, 0x00001084    ; 007a8: global_load_b128 v[102:105], v132, s[2:3] offset:16
    dd 0xee05c002, 0x00000070, 0x00003084    ; 007b4: global_load_b128 v[112:115], v132, s[2:3] offset:48
    dd 0xee05c002, 0x00000086, 0x00002084    ; 007c0: global_load_b128 v[134:137], v132, s[2:3] offset:32
    dd 0xee05c002, 0x00000092, 0x00005084    ; 007cc: global_load_b128 v[146:149], v132, s[2:3] offset:80
    dd 0xee05c002, 0x0000008a, 0x00004084    ; 007d8: global_load_b128 v[138:141], v132, s[2:3] offset:64
    dd 0xbfc00004    ; 007e4: s_wait_loadcnt 0x4
    dd 0xcc3d0099, 0x8a02cd01    ; 007e8: v_fma_mix_f32_bf16 v153, v1, v102, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d08d6, 0x8a02cd01    ; 007f0: v_fma_mix_f32_bf16 v214, v1, v102, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d00d7, 0x8a02cf01    ; 007f8: v_fma_mix_f32_bf16 v215, v1, v103, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d08d8, 0x8a02cf01    ; 00800: v_fma_mix_f32_bf16 v216, v1, v103, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d00d9, 0x8a02d101    ; 00808: v_fma_mix_f32_bf16 v217, v1, v104, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d08da, 0x8a02d101    ; 00810: v_fma_mix_f32_bf16 v218, v1, v104, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d00db, 0x8a02d301    ; 00818: v_fma_mix_f32_bf16 v219, v1, v105, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d0801, 0x8a02d301    ; 00820: v_fma_mix_f32_bf16 v1, v1, v105, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d00dc, 0x8a02cd6a    ; 00828: v_fma_mix_f32_bf16 v220, v106, v102, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d08dd, 0x8a02cd6a    ; 00830: v_fma_mix_f32_bf16 v221, v106, v102, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d00de, 0x8a02cf6a    ; 00838: v_fma_mix_f32_bf16 v222, v106, v103, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d08df, 0x8a02cf6a    ; 00840: v_fma_mix_f32_bf16 v223, v106, v103, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d00e0, 0x8a02d16a    ; 00848: v_fma_mix_f32_bf16 v224, v106, v104, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d08e1, 0x8a02d16a    ; 00850: v_fma_mix_f32_bf16 v225, v106, v104, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d00e2, 0x8a02d36a    ; 00858: v_fma_mix_f32_bf16 v226, v106, v105, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d08e3, 0x8a02d36a    ; 00860: v_fma_mix_f32_bf16 v227, v106, v105, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d00e4, 0x8a02cd6b    ; 00868: v_fma_mix_f32_bf16 v228, v107, v102, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d08e5, 0x8a02cd6b    ; 00870: v_fma_mix_f32_bf16 v229, v107, v102, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d00e6, 0x8a02cf6b    ; 00878: v_fma_mix_f32_bf16 v230, v107, v103, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d08e7, 0x8a02cf6b    ; 00880: v_fma_mix_f32_bf16 v231, v107, v103, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d00e8, 0x8a02d16b    ; 00888: v_fma_mix_f32_bf16 v232, v107, v104, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d08e9, 0x8a02d16b    ; 00890: v_fma_mix_f32_bf16 v233, v107, v104, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d00ea, 0x8a02d36b    ; 00898: v_fma_mix_f32_bf16 v234, v107, v105, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d08eb, 0x8a02d36b    ; 008a0: v_fma_mix_f32_bf16 v235, v107, v105, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d00ec, 0x8a02cd6c    ; 008a8: v_fma_mix_f32_bf16 v236, v108, v102, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d08ed, 0x8a02cd6c    ; 008b0: v_fma_mix_f32_bf16 v237, v108, v102, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d00ee, 0x8a02cf6c    ; 008b8: v_fma_mix_f32_bf16 v238, v108, v103, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d08ef, 0x8a02cf6c    ; 008c0: v_fma_mix_f32_bf16 v239, v108, v103, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d00f0, 0x8a02d16c    ; 008c8: v_fma_mix_f32_bf16 v240, v108, v104, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d08f1, 0x8a02d16c    ; 008d0: v_fma_mix_f32_bf16 v241, v108, v104, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d00f2, 0x8a02d36c    ; 008d8: v_fma_mix_f32_bf16 v242, v108, v105, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d08f3, 0x8a02d36c    ; 008e0: v_fma_mix_f32_bf16 v243, v108, v105, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xbfc00000    ; 008e8: s_wait_loadcnt 0x0
    dd 0xca10018a, 0x66660192    ; 008ec: v_dual_mov_b32 v102, v138 :: v_dual_mov_b32 v103, v146
    dd 0xca100186, 0x68680170    ; 008f4: v_dual_mov_b32 v104, v134 :: v_dual_mov_b32 v105, v112
    dd 0xcf20818b, 0x00000187, 0x70000092    ; 008fc: v_dual_mov_b32 v146, v139 :: v_dual_mov_b32 v112, v135
    dd 0xbf870223    ; 00908: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0xcc28406a, 0x1a033566    ; 0090c: v_pk_mul_f32 v[106:107], v[102:103], v[154:155]
    dd 0xcc28406c, 0x1a033d66    ; 00914: v_pk_mul_f32 v[108:109], v[102:103], v[158:159]
    dd 0xcc28406e, 0x1a032d68    ; 0091c: v_pk_mul_f32 v[110:111], v[104:105], v[150:151]
    dd 0xbf870004    ; 00924: s_delay_alu instid0(VALU_DEP_4)
    dd 0xcc284074, 0x1a033592    ; 00928: v_pk_mul_f32 v[116:117], v[146:147], v[154:155]
    dd 0xcc284076, 0x1a032d70    ; 00930: v_pk_mul_f32 v[118:119], v[112:113], v[150:151]
    dd 0xcc284078, 0x1a033968    ; 00938: v_pk_mul_f32 v[120:121], v[104:105], v[156:157]
    dd 0xcc28407a, 0x1a033d92    ; 00940: v_pk_mul_f32 v[122:123], v[146:147], v[158:159]
    dd 0xcc28407c, 0x1a033970    ; 00948: v_pk_mul_f32 v[124:125], v[112:113], v[156:157]
    dd 0xcc28407e, 0x1a034566    ; 00950: v_pk_mul_f32 v[126:127], v[102:103], v[162:163]
    dd 0xcc284080, 0x1a034168    ; 00958: v_pk_mul_f32 v[128:129], v[104:105], v[160:161]
    dd 0xbfc50000    ; 00960: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 00964: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcc284084, 0x1a034592    ; 00968: v_pk_mul_f32 v[132:133], v[146:147], v[162:163]
    dd 0xcc284086, 0x1a034170    ; 00970: v_pk_mul_f32 v[134:135], v[112:113], v[160:161]
    dd 0xcc28408a, 0x1a034d66    ; 00978: v_pk_mul_f32 v[138:139], v[102:103], v[166:167]
    dd 0xcc28408e, 0x1a034968    ; 00980: v_pk_mul_f32 v[142:143], v[104:105], v[164:165]
    dd 0xcc284090, 0x1a034d92    ; 00988: v_pk_mul_f32 v[144:145], v[146:147], v[166:167]
    dd 0xcc2840b8, 0x1a034970    ; 00990: v_pk_mul_f32 v[184:185], v[112:113], v[164:165]
    dd 0xcc2840ba, 0x1a035566    ; 00998: v_pk_mul_f32 v[186:187], v[102:103], v[170:171]
    dd 0xcc2840bc, 0x1a035168    ; 009a0: v_pk_mul_f32 v[188:189], v[104:105], v[168:169]
    dd 0xcc2840be, 0x1a035592    ; 009a8: v_pk_mul_f32 v[190:191], v[146:147], v[170:171]
    dd 0xcc2840c0, 0x1a035170    ; 009b0: v_pk_mul_f32 v[192:193], v[112:113], v[168:169]
    dd 0xcc2840c2, 0x1a035d66    ; 009b8: v_pk_mul_f32 v[194:195], v[102:103], v[174:175]
    dd 0xcc2840c4, 0x1a035968    ; 009c0: v_pk_mul_f32 v[196:197], v[104:105], v[172:173]
    dd 0xcc2840c6, 0x1a035d92    ; 009c8: v_pk_mul_f32 v[198:199], v[146:147], v[174:175]
    dd 0xcc2840c8, 0x1a035970    ; 009d0: v_pk_mul_f32 v[200:201], v[112:113], v[172:173]
    dd 0xcc2840ca, 0x1a036566    ; 009d8: v_pk_mul_f32 v[202:203], v[102:103], v[178:179]
    dd 0xcc2840cc, 0x1a036168    ; 009e0: v_pk_mul_f32 v[204:205], v[104:105], v[176:177]
    dd 0xcc2840ce, 0x1a036592    ; 009e8: v_pk_mul_f32 v[206:207], v[146:147], v[178:179]
    dd 0xcc2840d0, 0x1a036170    ; 009f0: v_pk_mul_f32 v[208:209], v[112:113], v[176:177]
    dd 0xcc2840d2, 0x1a036d66    ; 009f8: v_pk_mul_f32 v[210:211], v[102:103], v[182:183]
    dd 0xcc2840d4, 0x1a036968    ; 00a00: v_pk_mul_f32 v[212:213], v[104:105], v[180:181]
    dd 0xcc284092, 0x1a036d92    ; 00a08: v_pk_mul_f32 v[146:147], v[146:147], v[182:183]
    dd 0xcc284070, 0x1a036970    ; 00a10: v_pk_mul_f32 v[112:113], v[112:113], v[180:181]
    dd 0x06ccdf6e    ; 00a18: v_add_f32_e32 v102, v110, v111
    dd 0xc908ef76, 0x6768f378    ; 00a1c: v_dual_add_f32 v103, v118, v119 :: v_dual_add_f32 v104, v120, v121
    dd 0x06d2fb7c    ; 00a24: v_add_f32_e32 v105, v124, v125
    dd 0xbf870193    ; 00a28: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf104180, 0x00810166, 0x66006a6e    ; 00a2c: v_dual_add_f32 v110, v128, v129 :: v_dual_add_f32 v102, v102, v106
    dd 0x06cee967    ; 00a38: v_add_f32_e32 v103, v103, v116
    dd 0xbf870193    ; 00a3c: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xc908d968, 0x6868f569    ; 00a40: v_dual_add_f32 v104, v104, v108 :: v_dual_add_f32 v105, v105, v122
    dd 0x06d4fd6e    ; 00a48: v_add_f32_e32 v106, v110, v126
    dd 0xbf870193    ; 00a4c: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xc908d766, 0x6666eb67    ; 00a50: v_dual_add_f32 v102, v102, v107 :: v_dual_add_f32 v103, v103, v117
    dd 0xc908db68, 0x6868f769    ; 00a58: v_dual_add_f32 v104, v104, v109 :: v_dual_add_f32 v105, v105, v123
    dd 0xbf870193    ; 00a60: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x06d4ff6a    ; 00a64: v_add_f32_e32 v106, v106, v127
    dd 0xc9093366, 0x6667af67    ; 00a68: v_dual_add_f32 v102, v102, v153 :: v_dual_add_f32 v103, v103, v215
    dd 0xbf870193    ; 00a70: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xc909ad68, 0x6869b169    ; 00a74: v_dual_add_f32 v104, v104, v214 :: v_dual_add_f32 v105, v105, v216
    dd 0x06d7b96a    ; 00a7c: v_add_f32_e32 v107, v106, v220
    dd 0x06d90f86    ; 00a80: v_add_f32_e32 v108, v134, v135
    dd 0x06db1f8e    ; 00a84: v_add_f32_e32 v109, v142, v143
    dd 0xbf870234    ; 00a88: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_2) | instid1(VALU_DEP_4)
    dd 0xd76d0066, 0x0202d166    ; 00a8c: v_cvt_pk_bf16_f32 v102, v102, v104
    dd 0xd76d006a, 0x0202d367    ; 00a94: v_cvt_pk_bf16_f32 v106, v103, v105
    dd 0x06cf73b8    ; 00a9c: v_add_f32_e32 v103, v184, v185
    dd 0xc909096c, 0x6869156d    ; 00aa0: v_dual_add_f32 v104, v108, v132 :: v_dual_add_f32 v105, v109, v138
    dd 0xbf8704a4    ; 00aa8: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x36f0ccff, 0xffff0000    ; 00aac: v_and_b32_e32 v120, 0xffff0000, v102
    dd 0xbe8200ff, 0xffff0000    ; 00ab4: s_mov_b32 s2, 0xffff0000
    dd 0xcf452090, 0x006a0002, 0x79406a77    ; 00abc: v_dual_lshlrev_b32 v119, 16, v106 :: v_dual_bitop2_b32 v121, s2, v106 bitop3:0x40
    dd 0xbf8701a3    ; 00ac8: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xcf444090, 0x00660168, 0x6e008576    ; 00acc: v_dual_lshlrev_b32 v118, 16, v102 :: v_dual_add_f32 v110, v104, v133
    dd 0x06df1769    ; 00ad8: v_add_f32_e32 v111, v105, v139
    dd 0xcc284068, 0x1a02f10a    ; 00adc: v_pk_mul_f32 v[104:105], v[10:11], v[120:121]
    dd 0x06cf2167    ; 00ae4: v_add_f32_e32 v103, v103, v144
    dd 0xbf870214    ; 00ae8: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xcc28406c, 0x1a02ed0a    ; 00aec: v_pk_mul_f32 v[108:109], v[10:11], v[118:119]
    dd 0xc909bd6e, 0x6e6fbb6f    ; 00af4: v_dual_add_f32 v110, v110, v222 :: v_dual_add_f32 v111, v111, v221
    dd 0xbf870214    ; 00afc: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x0732d368    ; 00b00: v_add_f32_e32 v153, v104, v105
    dd 0x06d12367    ; 00b04: v_add_f32_e32 v104, v103, v145
    dd 0xbf870254    ; 00b08: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_4) | instid1(VALU_DEP_4)
    dd 0x07acdb6c    ; 00b0c: v_add_f32_e32 v214, v108, v109
    dd 0x06d37bbc    ; 00b10: v_add_f32_e32 v105, v188, v189
    dd 0xd76d0067, 0x0202df6b    ; 00b14: v_cvt_pk_bf16_f32 v103, v107, v111
    dd 0x06d983c0    ; 00b1c: v_add_f32_e32 v108, v192, v193
    dd 0x06d1bf68    ; 00b20: v_add_f32_e32 v104, v104, v223
    dd 0xcf1041c4, 0x00c50169, 0x6900ba6d    ; 00b24: v_dual_add_f32 v109, v196, v197 :: v_dual_add_f32 v105, v105, v186
    dd 0xbe8200ff, 0xffff0000    ; 00b30: s_mov_b32 s2, 0xffff0000
    dd 0xbf870199    ; 00b38: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf452090, 0x00670002, 0x7c40677a    ; 00b3c: v_dual_lshlrev_b32 v122, 16, v103 :: v_dual_bitop2_b32 v124, s2, v103 bitop3:0x40
    dd 0xd76d006b, 0x0202d16e    ; 00b48: v_cvt_pk_bf16_f32 v107, v110, v104
    dd 0xbf870003    ; 00b50: s_delay_alu instid0(VALU_DEP_3)
    dd 0xc9097d6c, 0x68697769    ; 00b54: v_dual_add_f32 v104, v108, v190 :: v_dual_add_f32 v105, v105, v187
    dd 0xcf10416d, 0x00c201c8, 0x6e00c96c    ; 00b5c: v_dual_add_f32 v108, v109, v194 :: v_dual_add_f32 v110, v200, v201
    dd 0xbe8200ff, 0xffff0000    ; 00b68: s_mov_b32 s2, 0xffff0000
    dd 0xbf870483    ; 00b70: s_delay_alu instid0(VALU_DEP_3) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x006b0002, 0x7d406b7b    ; 00b74: v_dual_lshlrev_b32 v123, 16, v107 :: v_dual_bitop2_b32 v125, s2, v107 bitop3:0x40
    dd 0xbf870193    ; 00b80: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xc909c969, 0x6f757f68    ; 00b84: v_dual_add_f32 v111, v105, v228 :: v_dual_add_f32 v116, v104, v191
    dd 0x06eb876c    ; 00b8c: v_add_f32_e32 v117, v108, v195
    dd 0xbf870213    ; 00b90: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xcc284068, 0x1a02f90a    ; 00b94: v_pk_mul_f32 v[104:105], v[10:11], v[124:125]
    dd 0xcc28406c, 0x1a02f50a    ; 00b9c: v_pk_mul_f32 v[108:109], v[10:11], v[122:123]
    dd 0x06dd8d6e    ; 00ba4: v_add_f32_e32 v110, v110, v198
    dd 0xbf870214    ; 00ba8: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xc909cd74, 0x7475cb75    ; 00bac: v_dual_add_f32 v116, v116, v230 :: v_dual_add_f32 v117, v117, v229
    dd 0x07aed368    ; 00bb4: v_add_f32_e32 v215, v104, v105
    dd 0xbf870223    ; 00bb8: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0xc908db6c, 0xd8698f6e    ; 00bbc: v_dual_add_f32 v216, v108, v109 :: v_dual_add_f32 v105, v110, v199
    dd 0x06d99bcc    ; 00bc4: v_add_f32_e32 v108, v204, v205
    dd 0xd76d0068, 0x0202eb6f    ; 00bc8: v_cvt_pk_bf16_f32 v104, v111, v117
    dd 0x06dba3d0    ; 00bd0: v_add_f32_e32 v109, v208, v209
    dd 0xbf870004    ; 00bd4: s_delay_alu instid0(VALU_DEP_4)
    dd 0xc909abd4, 0x6e69cf69    ; 00bd8: v_dual_add_f32 v110, v212, v213 :: v_dual_add_f32 v105, v105, v231
    dd 0xbe8200ff, 0xffff0000    ; 00be0: s_mov_b32 s2, 0xffff0000
    dd 0xbf870483    ; 00be8: s_delay_alu instid0(VALU_DEP_3) | instid1(SALU_CYCLE_1)
    dd 0xcf11216c, 0x00ca0002, 0x8040686f    ; 00bec: v_dual_add_f32 v111, v108, v202 :: v_dual_bitop2_b32 v128, s2, v104 bitop3:0x40
    dd 0xbf870193    ; 00bf8: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xc9239d6d, 0x6d7ed090    ; 00bfc: v_dual_add_f32 v109, v109, v206 :: v_dual_lshlrev_b32 v126, 16, v104
    dd 0xd76d006c, 0x0202d374    ; 00c04: v_cvt_pk_bf16_f32 v108, v116, v105
    dd 0xbf870193    ; 00c0c: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xc909976f, 0x696fa56e    ; 00c10: v_dual_add_f32 v105, v111, v203 :: v_dual_add_f32 v110, v110, v210
    dd 0xc908e370, 0x746d9f6d    ; 00c18: v_dual_add_f32 v116, v112, v113 :: v_dual_add_f32 v109, v109, v207
    dd 0xbe8200ff, 0xffff0000    ; 00c20: s_mov_b32 s2, 0xffff0000
    dd 0xbf870483    ; 00c28: s_delay_alu instid0(VALU_DEP_3) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x006c0002, 0x81406c7f    ; 00c2c: v_dual_lshlrev_b32 v127, 16, v108 :: v_dual_bitop2_b32 v129, s2, v108 bitop3:0x40
    dd 0xbf870193    ; 00c38: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf104169, 0x00ec016e, 0x7500d369    ; 00c3c: v_dual_add_f32 v105, v105, v236 :: v_dual_add_f32 v117, v110, v211
    dd 0x06dbdd6d    ; 00c48: v_add_f32_e32 v109, v109, v238
    dd 0xbf870213    ; 00c4c: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xcc28406e, 0x1a03010a    ; 00c50: v_pk_mul_f32 v[110:111], v[10:11], v[128:129]
    dd 0xcc284070, 0x1a02fd0a    ; 00c58: v_pk_mul_f32 v[112:113], v[10:11], v[126:127]
    dd 0xbf870194    ; 00c60: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xc9092574, 0x8475db75    ; 00c64: v_dual_add_f32 v132, v116, v146 :: v_dual_add_f32 v117, v117, v237
    dd 0xcf20418c, 0x0000016e, 0xca006f74    ; 00c6c: v_dual_mov_b32 v116, v140 :: v_dual_add_f32 v202, v110, v111
    dd 0xbf870193    ; 00c78: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x0796e370    ; 00c7c: v_add_f32_e32 v203, v112, v113
    dd 0x06e12784    ; 00c80: v_add_f32_e32 v112, v132, v147
    dd 0xbf8701a4    ; 00c84: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xd76d0069, 0x0202eb69    ; 00c88: v_cvt_pk_bf16_f32 v105, v105, v117
    dd 0xca100194, 0x756e0188    ; 00c90: v_dual_mov_b32 v117, v148 :: v_dual_mov_b32 v110, v136
    dd 0xca080172, 0x6f73df70    ; 00c98: v_dual_mov_b32 v111, v114 :: v_dual_add_f32 v114, v112, v239
    dd 0xbf870193    ; 00ca0: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x3708d2ff, 0xffff0000    ; 00ca4: v_and_b32_e32 v132, 0xffff0000, v105
    dd 0xcc284070, 0x1a033574    ; 00cac: v_pk_mul_f32 v[112:113], v[116:117], v[154:155]
    dd 0xcc284086, 0x1a033d74    ; 00cb4: v_pk_mul_f32 v[134:135], v[116:117], v[158:159]
    dd 0xbf870004    ; 00cbc: s_delay_alu instid0(VALU_DEP_4)
    dd 0xcc28408a, 0x1a032d6e    ; 00cc0: v_pk_mul_f32 v[138:139], v[110:111], v[150:151]
    dd 0xcc28408e, 0x1a03396e    ; 00cc8: v_pk_mul_f32 v[142:143], v[110:111], v[156:157]
    dd 0xcc284090, 0x1a034574    ; 00cd0: v_pk_mul_f32 v[144:145], v[116:117], v[162:163]
    dd 0xcc284092, 0x1a03416e    ; 00cd8: v_pk_mul_f32 v[146:147], v[110:111], v[160:161]
    dd 0xcc2840b8, 0x1a034d74    ; 00ce0: v_pk_mul_f32 v[184:185], v[116:117], v[166:167]
    dd 0xcc2840ba, 0x1a03496e    ; 00ce8: v_pk_mul_f32 v[186:187], v[110:111], v[164:165]
    dd 0xcc2840bc, 0x1a035574    ; 00cf0: v_pk_mul_f32 v[188:189], v[116:117], v[170:171]
    dd 0xcc2840be, 0x1a03516e    ; 00cf8: v_pk_mul_f32 v[190:191], v[110:111], v[168:169]
    dd 0xcc2840c0, 0x1a035d74    ; 00d00: v_pk_mul_f32 v[192:193], v[116:117], v[174:175]
    dd 0xcc2840c2, 0x1a03596e    ; 00d08: v_pk_mul_f32 v[194:195], v[110:111], v[172:173]
    dd 0xcc2840c4, 0x1a036574    ; 00d10: v_pk_mul_f32 v[196:197], v[116:117], v[178:179]
    dd 0xcc2840c6, 0x1a03616e    ; 00d18: v_pk_mul_f32 v[198:199], v[110:111], v[176:177]
    dd 0xcc284074, 0x1a036d74    ; 00d20: v_pk_mul_f32 v[116:117], v[116:117], v[182:183]
    dd 0xcc2840c8, 0x1a03696e    ; 00d28: v_pk_mul_f32 v[200:201], v[110:111], v[180:181]
    dd 0x06dd178a    ; 00d30: v_add_f32_e32 v110, v138, v139
    dd 0x06df1f8e    ; 00d34: v_add_f32_e32 v111, v142, v143
    dd 0x070b2792    ; 00d38: v_add_f32_e32 v133, v146, v147
    dd 0x071177ba    ; 00d3c: v_add_f32_e32 v136, v186, v187
    dd 0x07157fbe    ; 00d40: v_add_f32_e32 v138, v190, v191
    dd 0xbf870214    ; 00d44: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xc908e16e, 0x6e6f0d6f    ; 00d48: v_dual_add_f32 v110, v110, v112 :: v_dual_add_f32 v111, v111, v134
    dd 0x06e12185    ; 00d50: v_add_f32_e32 v112, v133, v144
    dd 0xbf870214    ; 00d54: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x070b7188    ; 00d58: v_add_f32_e32 v133, v136, v184
    dd 0x070d798a    ; 00d5c: v_add_f32_e32 v134, v138, v188
    dd 0xbf870214    ; 00d60: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xc908e36e, 0x6e6f0f6f    ; 00d64: v_dual_add_f32 v110, v110, v113 :: v_dual_add_f32 v111, v111, v135
    dd 0x06e12370    ; 00d6c: v_add_f32_e32 v112, v112, v145
    dd 0xbf870214    ; 00d70: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x06e37385    ; 00d74: v_add_f32_e32 v113, v133, v185
    dd 0x070b7b86    ; 00d78: v_add_f32_e32 v133, v134, v189
    dd 0xbf870194    ; 00d7c: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xc909b36e, 0x6e6fb56f    ; 00d80: v_dual_add_f32 v110, v110, v217 :: v_dual_add_f32 v111, v111, v218
    dd 0xc909c170, 0x7071c371    ; 00d88: v_dual_add_f32 v112, v112, v224 :: v_dual_add_f32 v113, v113, v225
    dd 0xbf870193    ; 00d90: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf104185, 0x00e801c2, 0x8500c38b    ; 00d94: v_dual_add_f32 v139, v133, v232 :: v_dual_add_f32 v133, v194, v195
    dd 0xd76d006e, 0x0202df6e    ; 00da0: v_cvt_pk_bf16_f32 v110, v110, v111
    dd 0x070d8fc6    ; 00da8: v_add_f32_e32 v134, v198, v199
    dd 0xbf8704b4    ; 00dac: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xd76d006f, 0x0202e370    ; 00db0: v_cvt_pk_bf16_f32 v111, v112, v113
    dd 0xd76d006d, 0x0202e56d    ; 00db8: v_cvt_pk_bf16_f32 v109, v109, v114
    dd 0xbe8200ff, 0xffff0000    ; 00dc0: s_mov_b32 s2, 0xffff0000
    dd 0xcf112185, 0x00c00002, 0x8e406e70    ; 00dc8: v_dual_add_f32 v112, v133, v192 :: v_dual_bitop2_b32 v142, s2, v110 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 00dd4: s_mov_b32 s2, 0xffff0000
    dd 0xbf870119    ; 00ddc: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcf452090, 0x006e0002, 0x8a406f8c    ; 00de0: v_dual_lshlrev_b32 v140, 16, v110 :: v_dual_bitop2_b32 v138, s2, v111 bitop3:0x40
    dd 0xcf444090, 0x006f0170, 0x7000c188    ; 00dec: v_dual_lshlrev_b32 v136, 16, v111 :: v_dual_add_f32 v112, v112, v193
    dd 0xc9098986, 0x717393c8    ; 00df8: v_dual_add_f32 v113, v134, v196 :: v_dual_add_f32 v114, v200, v201
    dd 0xbe8200ff, 0xffff0000    ; 00e00: s_mov_b32 s2, 0xffff0000
    dd 0xbf870199    ; 00e08: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf452090, 0x006d0002, 0x85406d87    ; 00e0c: v_dual_lshlrev_b32 v135, 16, v109 :: v_dual_bitop2_b32 v133, s2, v109 bitop3:0x40
    dd 0x06e1d370    ; 00e18: v_add_f32_e32 v112, v112, v233
    dd 0xbf870193    ; 00e1c: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xc9098b71, 0x7172e972    ; 00e20: v_dual_add_f32 v113, v113, v197 :: v_dual_add_f32 v114, v114, v116
    dd 0xcc284090, 0x1a03090a    ; 00e28: v_pk_mul_f32 v[144:145], v[10:11], v[132:133]
    dd 0x310cd290    ; 00e30: v_lshlrev_b32_e32 v134, 16, v105
    dd 0xbf870214    ; 00e34: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd76d0070, 0x0202e18b    ; 00e38: v_cvt_pk_bf16_f32 v112, v139, v112
    dd 0xc909e171, 0x7172eb72    ; 00e40: v_dual_add_f32 v113, v113, v240 :: v_dual_add_f32 v114, v114, v117
    dd 0xbf870214    ; 00e48: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x07712390    ; 00e4c: v_add_f32_e32 v184, v144, v145
    dd 0xcc28400a, 0x1a030d0a    ; 00e50: v_pk_mul_f32 v[10:11], v[10:11], v[134:135]
    dd 0xbe8200ff, 0xffff0000    ; 00e58: s_mov_b32 s2, 0xffff0000
    dd 0xbf8701a9    ; 00e60: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xcf452090, 0x00700002, 0x92407090    ; 00e64: v_dual_lshlrev_b32 v144, 16, v112 :: v_dual_bitop2_b32 v146, s2, v112 bitop3:0x40
    dd 0xcf108172, 0x00f1018d, 0x94000074    ; 00e70: v_dual_add_f32 v116, v114, v241 :: v_dual_mov_b32 v148, v141
    dd 0xc910170a, 0xb9720189    ; 00e7c: v_dual_add_f32 v185, v10, v11 :: v_dual_mov_b32 v114, v137
    dd 0xbf870192    ; 00e84: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd76d0071, 0x0202e971    ; 00e88: v_cvt_pk_bf16_f32 v113, v113, v116
    dd 0xcc28400a, 0x1a033594    ; 00e90: v_pk_mul_f32 v[10:11], v[148:149], v[154:155]
    dd 0xcc284074, 0x1a033d94    ; 00e98: v_pk_mul_f32 v[116:117], v[148:149], v[158:159]
    dd 0xbf870004    ; 00ea0: s_delay_alu instid0(VALU_DEP_4)
    dd 0xcc284096, 0x1a032d72    ; 00ea4: v_pk_mul_f32 v[150:151], v[114:115], v[150:151]
    dd 0xcc28409a, 0x1a033972    ; 00eac: v_pk_mul_f32 v[154:155], v[114:115], v[156:157]
    dd 0xcc28409c, 0x1a034594    ; 00eb4: v_pk_mul_f32 v[156:157], v[148:149], v[162:163]
    dd 0xcc28409e, 0x1a034172    ; 00ebc: v_pk_mul_f32 v[158:159], v[114:115], v[160:161]
    dd 0xcc2840a0, 0x1a034d94    ; 00ec4: v_pk_mul_f32 v[160:161], v[148:149], v[166:167]
    dd 0xcc2840a2, 0x1a034972    ; 00ecc: v_pk_mul_f32 v[162:163], v[114:115], v[164:165]
    dd 0xcc2840a4, 0x1a035594    ; 00ed4: v_pk_mul_f32 v[164:165], v[148:149], v[170:171]
    dd 0xcc2840a6, 0x1a035172    ; 00edc: v_pk_mul_f32 v[166:167], v[114:115], v[168:169]
    dd 0xcc2840a8, 0x1a035d94    ; 00ee4: v_pk_mul_f32 v[168:169], v[148:149], v[174:175]
    dd 0xcc2840aa, 0x1a035972    ; 00eec: v_pk_mul_f32 v[170:171], v[114:115], v[172:173]
    dd 0xcc2840ac, 0x1a036594    ; 00ef4: v_pk_mul_f32 v[172:173], v[148:149], v[178:179]
    dd 0xcc2840ae, 0x1a036172    ; 00efc: v_pk_mul_f32 v[174:175], v[114:115], v[176:177]
    dd 0xcc284094, 0x1a036d94    ; 00f04: v_pk_mul_f32 v[148:149], v[148:149], v[182:183]
    dd 0xcc284072, 0x1a036972    ; 00f0c: v_pk_mul_f32 v[114:115], v[114:115], v[180:181]
    dd 0x07132f96    ; 00f14: v_add_f32_e32 v137, v150, v151
    dd 0x0717379a    ; 00f18: v_add_f32_e32 v139, v154, v155
    dd 0x071b3f9e    ; 00f1c: v_add_f32_e32 v141, v158, v159
    dd 0x071f47a2    ; 00f20: v_add_f32_e32 v143, v162, v163
    dd 0x07234fa6    ; 00f24: v_add_f32_e32 v145, v166, v167
    dd 0x072757aa    ; 00f28: v_add_f32_e32 v147, v170, v171
    dd 0x072d5fae    ; 00f2c: v_add_f32_e32 v150, v174, v175
    dd 0xcf104172, 0x00730189, 0x0a000a72    ; 00f30: v_dual_add_f32 v114, v114, v115 :: v_dual_add_f32 v10, v137, v10
    dd 0x06e6e98b    ; 00f3c: v_add_f32_e32 v115, v139, v116
    dd 0x06e9398d    ; 00f40: v_add_f32_e32 v116, v141, v156
    dd 0x0713418f    ; 00f44: v_add_f32_e32 v137, v143, v160
    dd 0x07174991    ; 00f48: v_add_f32_e32 v139, v145, v164
    dd 0x071b5193    ; 00f4c: v_add_f32_e32 v141, v147, v168
    dd 0x071f5996    ; 00f50: v_add_f32_e32 v143, v150, v172
    dd 0x06e52972    ; 00f54: v_add_f32_e32 v114, v114, v148
    dd 0xc908170a, 0x0a0aeb73    ; 00f58: v_dual_add_f32 v10, v10, v11 :: v_dual_add_f32 v11, v115, v117
    dd 0x06e73b74    ; 00f60: v_add_f32_e32 v115, v116, v157
    dd 0x06e94389    ; 00f64: v_add_f32_e32 v116, v137, v161
    dd 0x06eb4b8b    ; 00f68: v_add_f32_e32 v117, v139, v165
    dd 0x0713538d    ; 00f6c: v_add_f32_e32 v137, v141, v169
    dd 0x07175b8f    ; 00f70: v_add_f32_e32 v139, v143, v173
    dd 0x06e52b72    ; 00f74: v_add_f32_e32 v114, v114, v149
    dd 0xc909b70a, 0x0a00030b    ; 00f78: v_dual_add_f32 v10, v10, v219 :: v_dual_add_f32 v1, v11, v1
    dd 0xcf104173, 0x00e20174, 0x7300e30b    ; 00f80: v_dual_add_f32 v11, v115, v226 :: v_dual_add_f32 v115, v116, v227
    dd 0x06e9d575    ; 00f8c: v_add_f32_e32 v116, v117, v234
    dd 0xcf104189, 0x00eb018b, 0x8900f275    ; 00f90: v_dual_add_f32 v117, v137, v235 :: v_dual_add_f32 v137, v139, v242
    dd 0x0717e772    ; 00f9c: v_add_f32_e32 v139, v114, v243
    dd 0xd76d0072, 0x0202030a    ; 00fa0: v_cvt_pk_bf16_f32 v114, v10, v1
    dd 0xd76d0073, 0x0202e70b    ; 00fa8: v_cvt_pk_bf16_f32 v115, v11, v115
    dd 0xbf8704c4    ; 00fb0: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_3) | instid1(SALU_CYCLE_1)
    dd 0xd76d0074, 0x0202eb74    ; 00fb4: v_cvt_pk_bf16_f32 v116, v116, v117
    dd 0x3728e2ff, 0xffff0000    ; 00fbc: v_and_b32_e32 v148, 0xffff0000, v113
    dd 0xd76d0075, 0x02031789    ; 00fc4: v_cvt_pk_bf16_f32 v117, v137, v139
    dd 0xbe8200ff, 0xffff0000    ; 00fcc: s_mov_b32 s2, 0xffff0000
    dd 0xcf452090, 0x00720002, 0x8f40728d    ; 00fd4: v_dual_lshlrev_b32 v141, 16, v114 :: v_dual_bitop2_b32 v143, s2, v114 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 00fe0: s_mov_b32 s2, 0xffff0000
    dd 0xbf8704a9    ; 00fe8: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x00730002, 0x8b407389    ; 00fec: v_dual_lshlrev_b32 v137, 16, v115 :: v_dual_bitop2_b32 v139, s2, v115 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 00ff8: s_mov_b32 s2, 0xffff0000
    dd 0xcf452090, 0x00740002, 0x93407491    ; 01000: v_dual_lshlrev_b32 v145, 16, v116 :: v_dual_bitop2_b32 v147, s2, v116 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 0100c: s_mov_b32 s2, 0xffff0000
    dd 0xbf870009    ; 01014: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf452090, 0x00750002, 0x95407597    ; 01018: v_dual_lshlrev_b32 v151, 16, v117 :: v_dual_bitop2_b32 v149, s2, v117 bitop3:0x40
    dd 0x312ce290    ; 01024: v_lshlrev_b32_e32 v150, 16, v113
    dd 0xcc28400a, 0x1a031d0c    ; 01028: v_pk_mul_f32 v[10:11], v[12:13], v[142:143]
    dd 0xcc28409a, 0x1a03190c    ; 01030: v_pk_mul_f32 v[154:155], v[12:13], v[140:141]
    dd 0xcc28409c, 0x1a03150c    ; 01038: v_pk_mul_f32 v[156:157], v[12:13], v[138:139]
    dd 0xcc28409e, 0x1a03110c    ; 01040: v_pk_mul_f32 v[158:159], v[12:13], v[136:137]
    dd 0xcc2840a0, 0x1a03250c    ; 01048: v_pk_mul_f32 v[160:161], v[12:13], v[146:147]
    dd 0xcc2840a2, 0x1a03210c    ; 01050: v_pk_mul_f32 v[162:163], v[12:13], v[144:145]
    dd 0xcc2840a4, 0x1a03290c    ; 01058: v_pk_mul_f32 v[164:165], v[12:13], v[148:149]
    dd 0xcc28400c, 0x1a032d0c    ; 01060: v_pk_mul_f32 v[12:13], v[12:13], v[150:151]
    dd 0x06021599    ; 01068: v_add_f32_e32 v1, v153, v10
    dd 0xc90935d6, 0x0a9939d7    ; 0106c: v_dual_add_f32 v10, v214, v154 :: v_dual_add_f32 v153, v215, v156
    dd 0xcf1041d8, 0x009e01ca, 0x9c00a09a    ; 01074: v_dual_add_f32 v154, v216, v158 :: v_dual_add_f32 v156, v202, v160
    dd 0xcf1041cb, 0x00a201b8, 0xa000a49e    ; 01080: v_dual_add_f32 v158, v203, v162 :: v_dual_add_f32 v160, v184, v164
    dd 0x061819b9    ; 0108c: v_add_f32_e32 v12, v185, v12
    dd 0x06021701    ; 01090: v_add_f32_e32 v1, v1, v11
    dd 0xc909370a, 0x0a0b3b99    ; 01094: v_dual_add_f32 v10, v10, v155 :: v_dual_add_f32 v11, v153, v157
    dd 0xc9093f9a, 0x999b439c    ; 0109c: v_dual_add_f32 v153, v154, v159 :: v_dual_add_f32 v154, v156, v161
    dd 0xc909479e, 0x9b9d4ba0    ; 010a4: v_dual_add_f32 v155, v158, v163 :: v_dual_add_f32 v156, v160, v165
    dd 0x061a1b0c    ; 010ac: v_add_f32_e32 v13, v12, v13
    dd 0xbf870214    ; 010b0: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd76d000a, 0x0202030a    ; 010b4: v_cvt_pk_bf16_f32 v10, v10, v1
    dd 0xd76d000b, 0x02021799    ; 010bc: v_cvt_pk_bf16_f32 v11, v153, v11
    dd 0xbf870214    ; 010c4: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd76d000c, 0x0203359b    ; 010c8: v_cvt_pk_bf16_f32 v12, v155, v154
    dd 0xd76d000d, 0x0203390d    ; 010d0: v_cvt_pk_bf16_f32 v13, v13, v156
    dd 0xbfa10016    ; 010d8: s_cbranch_scc0 22
    dd 0xa9823604    ; 010dc: s_add_nc_u64 s[2:3], s[4:5], s[54:55]
    dd 0xa99a3038    ; 010e0: s_add_nc_u64 s[26:27], s[56:57], s[48:49]
    dd 0x51350402    ; 010e4: v_add_nc_u64_e32 v[154:155], s[2:3], v[130:131]
    dd 0x5139041a    ; 010e8: v_add_nc_u64_e32 v[156:157], s[26:27], v[130:131]
    dd 0xbf881f9f    ; 010ec: s_wait_alu depctr_va_vdst(1)
    dd 0xbf850003    ; 010f0: s_clause 0x3
    dd 0xee07407c, 0x33000000, 0x0000009a    ; 010f4: global_store_b128 v[154:155], v[102:105], off
    dd 0xee07407c, 0x35000000, 0x0028009a    ; 01100: global_store_b128 v[154:155], v[106:109], off offset:10240
    dd 0xee07407c, 0x37000000, 0x0050009a    ; 0110c: global_store_b128 v[154:155], v[110:113], off offset:20480
    dd 0xee07407c, 0x39000000, 0x0078009a    ; 01118: global_store_b128 v[154:155], v[114:117], off offset:30720
    dd 0xbf880f9f    ; 01124: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x05000000, 0x0000009c    ; 01128: global_store_b128 v[156:157], v[10:13], off
    dd 0xd6350001, 0x0609fe46, 0x00001020    ; 01134: v_mad_u32 v1, s70, 0x1020, v130
    dd 0xbfc50001    ; 01140: s_wait_xcnt 0x1
    dd 0xbf88ff87    ; 01144: s_wait_alu depctr_vm_vsrc(1)
    dd 0xc8c6f178, 0x999af379    ; 01148: v_dual_mul_f32 v153, v120, v120 :: v_dual_mul_f32 v154, v121, v121
    dd 0xc8c71d8e, 0x8e8f1f8f    ; 01150: v_dual_mul_f32 v142, v142, v142 :: v_dual_mul_f32 v143, v143, v143
    dd 0xbfc50000    ; 01158: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 0115c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xc8c6ed76, 0x9b9cef77    ; 01160: v_dual_mul_f32 v155, v118, v118 :: v_dual_mul_f32 v156, v119, v119
    dd 0xc8c7198c, 0x8c8d1b8d    ; 01168: v_dual_mul_f32 v140, v140, v140 :: v_dual_mul_f32 v141, v141, v141
    dd 0xc8c6f97c, 0x9d9efb7d    ; 01170: v_dual_mul_f32 v157, v124, v124 :: v_dual_mul_f32 v158, v125, v125
    dd 0xc8c7158a, 0x8a8b178b    ; 01178: v_dual_mul_f32 v138, v138, v138 :: v_dual_mul_f32 v139, v139, v139
    dd 0xc8c6f57a, 0x9fa0f77b    ; 01180: v_dual_mul_f32 v159, v122, v122 :: v_dual_mul_f32 v160, v123, v123
    dd 0xc8c71188, 0x88891389    ; 01188: v_dual_mul_f32 v136, v136, v136 :: v_dual_mul_f32 v137, v137, v137
    dd 0xc8c70180, 0x80810381    ; 01190: v_dual_mul_f32 v128, v128, v128 :: v_dual_mul_f32 v129, v129, v129
    dd 0xc8c72592, 0x92932793    ; 01198: v_dual_mul_f32 v146, v146, v146 :: v_dual_mul_f32 v147, v147, v147
    dd 0xc8c6fd7e, 0x7e7eff7f    ; 011a0: v_dual_mul_f32 v126, v126, v126 :: v_dual_mul_f32 v127, v127, v127
    dd 0xc8c72190, 0x90912391    ; 011a8: v_dual_mul_f32 v144, v144, v144 :: v_dual_mul_f32 v145, v145, v145
    dd 0xcf451090, 0x000c0090, 0x76000a77    ; 011b0: v_dual_lshlrev_b32 v119, 16, v12 :: v_dual_lshlrev_b32 v118, 16, v10
    dd 0x36f218ff, 0xffff0000    ; 011bc: v_and_b32_e32 v121, 0xffff0000, v12
    dd 0xbe8200ff, 0xffff0000    ; 011c4: s_mov_b32 s2, 0xffff0000
    dd 0xbf870009    ; 011cc: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf0d2184, 0x00840002, 0x78400a84    ; 011d0: v_dual_mul_f32 v132, v132, v132 :: v_dual_bitop2_b32 v120, s2, v10 bitop3:0x40
    dd 0xc8c70b85, 0x85952994    ; 011dc: v_dual_mul_f32 v133, v133, v133 :: v_dual_mul_f32 v148, v148, v148
    dd 0xc8c72b95, 0x95870d86    ; 011e4: v_dual_mul_f32 v149, v149, v149 :: v_dual_mul_f32 v134, v134, v134
    dd 0xc8c70f87, 0x87972d96    ; 011ec: v_dual_mul_f32 v135, v135, v135 :: v_dual_mul_f32 v150, v150, v150
    dd 0xcf0d1197, 0x00970090, 0x7b000d97    ; 011f4: v_dual_mul_f32 v151, v151, v151 :: v_dual_lshlrev_b32 v123, 16, v13
    dd 0xbe8200ff, 0xffff0000    ; 01200: s_mov_b32 s2, 0xffff0000
    dd 0xbf870009    ; 01208: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf452090, 0x000b0002, 0x7d400d7a    ; 0120c: v_dual_lshlrev_b32 v122, 16, v11 :: v_dual_bitop2_b32 v125, s2, v13 bitop3:0x40
    dd 0x36f816ff, 0xffff0000    ; 01218: v_and_b32_e32 v124, 0xffff0000, v11
    dd 0x07333799    ; 01220: v_add_f32_e32 v153, v153, v155
    dd 0xc9093f9d, 0x9b7efd80    ; 01224: v_dual_add_f32 v155, v157, v159 :: v_dual_add_f32 v126, v128, v126
    dd 0xcc284076, 0x1a02ed76    ; 0122c: v_pk_mul_f32 v[118:119], v[118:119], v[118:119]
    dd 0xcc284078, 0x1a02f178    ; 01234: v_pk_mul_f32 v[120:121], v[120:121], v[120:121]
    dd 0x07010d84    ; 0123c: v_add_f32_e32 v128, v132, v134
    dd 0xcc28407a, 0x1a02f57a    ; 01240: v_pk_mul_f32 v[122:123], v[122:123], v[122:123]
    dd 0xcc28407c, 0x1a02f97c    ; 01248: v_pk_mul_f32 v[124:125], v[124:125], v[124:125]
    dd 0x07093999    ; 01250: v_add_f32_e32 v132, v153, v156
    dd 0xcc294076, 0x1a02f176    ; 01254: v_pk_add_f32 v[118:119], v[118:119], v[120:121]
    dd 0xcf10419b, 0x00a0017e, 0x7e007f86    ; 0125c: v_dual_add_f32 v134, v155, v160 :: v_dual_add_f32 v126, v126, v127
    dd 0xbf870214    ; 01268: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xcc294078, 0x1a02f97a    ; 0126c: v_pk_add_f32 v[120:121], v[122:123], v[124:125]
    dd 0xc909099a, 0x7a7b0f80    ; 01274: v_dual_add_f32 v122, v154, v132 :: v_dual_add_f32 v123, v128, v135
    dd 0xbf870213    ; 0127c: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x06f90d9e    ; 01280: v_add_f32_e32 v124, v158, v134
    dd 0xc910fd81, 0x7d7e0176    ; 01284: v_dual_add_f32 v125, v129, v126 :: v_dual_mov_b32 v126, v118
    dd 0xbf870193    ; 0128c: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xc909197a, 0x7a7af785    ; 01290: v_dual_add_f32 v122, v122, v140 :: v_dual_add_f32 v123, v133, v123
    dd 0x06f9117c    ; 01298: v_add_f32_e32 v124, v124, v136
    dd 0xbf870213    ; 0129c: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x06fb217d    ; 012a0: v_add_f32_e32 v125, v125, v144
    dd 0x7efc02e9, 0x0000007e    ; 012a4: v_mov_b32_dpp v126, v126 dpp8:[0,0,0,0,0,0,0,0]
    dd 0xbf870214    ; 012ac: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x06f4f58e    ; 012b0: v_add_f32_e32 v122, v142, v122
    dd 0xc9092d7b, 0x7b7cf98a    ; 012b4: v_dual_add_f32 v123, v123, v150 :: v_dual_add_f32 v124, v138, v124
    dd 0xbf870113    ; 012bc: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xc908fb92, 0x7d7efc80    ; 012c0: v_dual_add_f32 v125, v146, v125 :: v_dual_add_f32 v126, 0, v126
    dd 0xc9091b7a, 0x7a7af794    ; 012c8: v_dual_add_f32 v122, v122, v141 :: v_dual_add_f32 v123, v148, v123
    dd 0xbf870193    ; 012d0: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x06f9137c    ; 012d4: v_add_f32_e32 v124, v124, v137
    dd 0xcf10817d, 0x00910177, 0x7f00007d    ; 012d8: v_dual_add_f32 v125, v125, v145 :: v_dual_mov_b32 v127, v119
    dd 0xbf870213    ; 012e4: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x06f4f58f    ; 012e8: v_add_f32_e32 v122, v143, v122
    dd 0x06f72f7b    ; 012ec: v_add_f32_e32 v123, v123, v151
    dd 0xbf870214    ; 012f0: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x0700f98b    ; 012f4: v_add_f32_e32 v128, v139, v124
    dd 0x0702fb93    ; 012f8: v_add_f32_e32 v129, v147, v125
    dd 0x7efe02e9, 0x0000007f    ; 012fc: v_mov_b32_dpp v127, v127 dpp8:[0,0,0,0,0,0,0,0]
    dd 0xbf8701a4    ; 01304: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xca080178, 0x7c7af795    ; 01308: v_dual_mov_b32 v124, v120 :: v_dual_add_f32 v123, v149, v123
    dd 0xca100179, 0x7d840176    ; 01310: v_dual_mov_b32 v125, v121 :: v_dual_mov_b32 v132, v118
    dd 0x06fcff7e    ; 01318: v_add_f32_e32 v126, v126, v127
    dd 0xbf870223    ; 0131c: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0x7ef802e9, 0x0000007c    ; 01320: v_mov_b32_dpp v124, v124 dpp8:[0,0,0,0,0,0,0,0]
    dd 0x7efe0377    ; 01328: v_mov_b32_e32 v127, v119
    dd 0x7efa02e9, 0x0000007d    ; 0132c: v_mov_b32_dpp v125, v125 dpp8:[0,0,0,0,0,0,0,0]
    dd 0x7f0802e9, 0x24924984    ; 01334: v_mov_b32_dpp v132, v132 dpp8:[1,1,1,1,1,1,1,1]
    dd 0xbf870214    ; 0133c: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xca080178, 0x857cf880    ; 01340: v_dual_mov_b32 v133, v120 :: v_dual_add_f32 v124, 0, v124
    dd 0x7efe02e9, 0x2492497f    ; 01348: v_mov_b32_dpp v127, v127 dpp8:[1,1,1,1,1,1,1,1]
    dd 0xbf870193    ; 01350: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf204179, 0x0000017e, 0x7e008486    ; 01354: v_dual_mov_b32 v134, v121 :: v_dual_add_f32 v126, v126, v132
    dd 0x7f0a02e9, 0x24924985    ; 01360: v_mov_b32_dpp v133, v133 dpp8:[1,1,1,1,1,1,1,1]
    dd 0xbf870194    ; 01368: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xc910fb7c, 0x7c7c0176    ; 0136c: v_dual_add_f32 v124, v124, v125 :: v_dual_mov_b32 v125, v118
    dd 0x7f0c02e9, 0x24924986    ; 01374: v_mov_b32_dpp v134, v134 dpp8:[1,1,1,1,1,1,1,1]
    dd 0xbf870194    ; 0137c: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xc910ff7e, 0x7e7e0177    ; 01380: v_dual_add_f32 v126, v126, v127 :: v_dual_mov_b32 v127, v119
    dd 0x06f90b7c    ; 01388: v_add_f32_e32 v124, v124, v133
    dd 0xbf870224    ; 0138c: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0x7efa02e9, 0x4924927d    ; 01390: v_mov_b32_dpp v125, v125 dpp8:[2,2,2,2,2,2,2,2]
    dd 0xca100178, 0x84840179    ; 01398: v_dual_mov_b32 v132, v120 :: v_dual_mov_b32 v133, v121
    dd 0x7efe02e9, 0x4924927f    ; 013a0: v_mov_b32_dpp v127, v127 dpp8:[2,2,2,2,2,2,2,2]
    dd 0xbf870193    ; 013a8: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xc9090d7c, 0x7c7cfb7e    ; 013ac: v_dual_add_f32 v124, v124, v134 :: v_dual_add_f32 v125, v126, v125
    dd 0x7f0802e9, 0x49249284    ; 013b4: v_mov_b32_dpp v132, v132 dpp8:[2,2,2,2,2,2,2,2]
    dd 0xbf8701a4    ; 013bc: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0x7f0a02e9, 0x49249285    ; 013c0: v_mov_b32_dpp v133, v133 dpp8:[2,2,2,2,2,2,2,2]
    dd 0xcf208176, 0x00000177, 0x8600007e    ; 013c8: v_dual_mov_b32 v126, v118 :: v_dual_mov_b32 v134, v119
    dd 0xc908ff7d, 0x7d7d097c    ; 013d4: v_dual_add_f32 v125, v125, v127 :: v_dual_add_f32 v124, v124, v132
    dd 0x7efe0378    ; 013dc: v_mov_b32_e32 v127, v120
    dd 0xbf870213    ; 013e0: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x7efc02e9, 0x6db6db7e    ; 013e4: v_mov_b32_dpp v126, v126 dpp8:[3,3,3,3,3,3,3,3]
    dd 0x7f0c02e9, 0x6db6db86    ; 013ec: v_mov_b32_dpp v134, v134 dpp8:[3,3,3,3,3,3,3,3]
    dd 0xbf870214    ; 013f4: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xcf204179, 0x0000017c, 0x7c008584    ; 013f8: v_dual_mov_b32 v132, v121 :: v_dual_add_f32 v124, v124, v133
    dd 0x7efe02e9, 0x6db6db7f    ; 01404: v_mov_b32_dpp v127, v127 dpp8:[3,3,3,3,3,3,3,3]
    dd 0xbf870194    ; 0140c: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xc910fd7d, 0x7d7e0176    ; 01410: v_dual_add_f32 v125, v125, v126 :: v_dual_mov_b32 v126, v118
    dd 0x7f0802e9, 0x6db6db84    ; 01418: v_mov_b32_dpp v132, v132 dpp8:[3,3,3,3,3,3,3,3]
    dd 0xbf870193    ; 01420: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xca080177, 0x857cff7c    ; 01424: v_dual_mov_b32 v133, v119 :: v_dual_add_f32 v124, v124, v127
    dd 0x06fb0d7d    ; 0142c: v_add_f32_e32 v125, v125, v134
    dd 0xbf870224    ; 01430: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0x7efc02e9, 0x9249247e    ; 01434: v_mov_b32_dpp v126, v126 dpp8:[4,4,4,4,4,4,4,4]
    dd 0x7efe0378    ; 0143c: v_mov_b32_e32 v127, v120
    dd 0x7f0a02e9, 0x92492485    ; 01440: v_mov_b32_dpp v133, v133 dpp8:[4,4,4,4,4,4,4,4]
    dd 0xcf10817c, 0x00840179, 0x8400007c    ; 01448: v_dual_add_f32 v124, v124, v132 :: v_dual_mov_b32 v132, v121
    dd 0xbf870214    ; 01454: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x06fafd7d    ; 01458: v_add_f32_e32 v125, v125, v126
    dd 0x7efe02e9, 0x9249247f    ; 0145c: v_mov_b32_dpp v127, v127 dpp8:[4,4,4,4,4,4,4,4]
    dd 0xcf208176, 0x00000177, 0x8600007e    ; 01464: v_dual_mov_b32 v126, v118 :: v_dual_mov_b32 v134, v119
    dd 0xbf870194    ; 01470: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x7f0802e9, 0x92492484    ; 01474: v_mov_b32_dpp v132, v132 dpp8:[4,4,4,4,4,4,4,4]
    dd 0xc9090b7d, 0x7d7cff7c    ; 0147c: v_dual_add_f32 v125, v125, v133 :: v_dual_add_f32 v124, v124, v127
    dd 0xbf870213    ; 01484: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x7efc02e9, 0xb6db6d7e    ; 01488: v_mov_b32_dpp v126, v126 dpp8:[5,5,5,5,5,5,5,5]
    dd 0x7f0c02e9, 0xb6db6d86    ; 01490: v_mov_b32_dpp v134, v134 dpp8:[5,5,5,5,5,5,5,5]
    dd 0xcf208178, 0x00000179, 0x8500007f    ; 01498: v_dual_mov_b32 v127, v120 :: v_dual_mov_b32 v133, v121
    dd 0xbf870233    ; 014a4: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(VALU_DEP_4)
    dd 0xc909097c, 0x7c7cfd7d    ; 014a8: v_dual_add_f32 v124, v124, v132 :: v_dual_add_f32 v125, v125, v126
    dd 0x7efc0376    ; 014b0: v_mov_b32_e32 v126, v118
    dd 0x7eec02e9, 0xffffff76    ; 014b4: v_mov_b32_dpp v118, v118 dpp8:[7,7,7,7,7,7,7,7]
    dd 0x7efe02e9, 0xb6db6d7f    ; 014bc: v_mov_b32_dpp v127, v127 dpp8:[5,5,5,5,5,5,5,5]
    dd 0x7f0a02e9, 0xb6db6d85    ; 014c4: v_mov_b32_dpp v133, v133 dpp8:[5,5,5,5,5,5,5,5]
    dd 0x06fb0d7d    ; 014cc: v_add_f32_e32 v125, v125, v134
    dd 0x7efc02e9, 0xdb6db67e    ; 014d0: v_mov_b32_dpp v126, v126 dpp8:[6,6,6,6,6,6,6,6]
    dd 0x7f080377    ; 014d8: v_mov_b32_e32 v132, v119
    dd 0x7eee02e9, 0xffffff77    ; 014dc: v_mov_b32_dpp v119, v119 dpp8:[7,7,7,7,7,7,7,7]
    dd 0x06f8ff7c    ; 014e4: v_add_f32_e32 v124, v124, v127
    dd 0x7efe0378    ; 014e8: v_mov_b32_e32 v127, v120
    dd 0x7ef002e9, 0xffffff78    ; 014ec: v_mov_b32_dpp v120, v120 dpp8:[7,7,7,7,7,7,7,7]
    dd 0x7f0802e9, 0xdb6db684    ; 014f4: v_mov_b32_dpp v132, v132 dpp8:[6,6,6,6,6,6,6,6]
    dd 0xbf870214    ; 014fc: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xc908fd7d, 0x7d7d0b7c    ; 01500: v_dual_add_f32 v125, v125, v126 :: v_dual_add_f32 v124, v124, v133
    dd 0x7efe02e9, 0xdb6db67f    ; 01508: v_mov_b32_dpp v127, v127 dpp8:[6,6,6,6,6,6,6,6]
    dd 0x7efc0379    ; 01510: v_mov_b32_e32 v126, v121
    dd 0x7ef202e9, 0xffffff79    ; 01514: v_mov_b32_dpp v121, v121 dpp8:[7,7,7,7,7,7,7,7]
    dd 0xbf870214    ; 0151c: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xc911097d, 0x7d84017a    ; 01520: v_dual_add_f32 v125, v125, v132 :: v_dual_mov_b32 v132, v122
    dd 0x06f8ff7c    ; 01528: v_add_f32_e32 v124, v124, v127
    dd 0xbf870224    ; 0152c: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0x7efc02e9, 0xdb6db67e    ; 01530: v_mov_b32_dpp v126, v126 dpp8:[6,6,6,6,6,6,6,6]
    dd 0x7efe0381    ; 01538: v_mov_b32_e32 v127, v129
    dd 0x06eced7d    ; 0153c: v_add_f32_e32 v118, v125, v118
    dd 0x7f0802e9, 0x00000084    ; 01540: v_mov_b32_dpp v132, v132 dpp8:[0,0,0,0,0,0,0,0]
    dd 0x7efa0380    ; 01548: v_mov_b32_e32 v125, v128
    dd 0x06f8fd7c    ; 0154c: v_add_f32_e32 v124, v124, v126
    dd 0x7efe02e9, 0x0000007f    ; 01550: v_mov_b32_dpp v127, v127 dpp8:[0,0,0,0,0,0,0,0]
    dd 0xbf870214    ; 01558: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xc908ef76, 0x76770880    ; 0155c: v_dual_add_f32 v118, v118, v119 :: v_dual_add_f32 v119, 0, v132
    dd 0x7efa02e9, 0x0000007d    ; 01564: v_mov_b32_dpp v125, v125 dpp8:[0,0,0,0,0,0,0,0]
    dd 0xbf870194    ; 0156c: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf10817c, 0x0078017b, 0x7c000078    ; 01570: v_dual_add_f32 v120, v124, v120 :: v_dual_mov_b32 v124, v123
    dd 0xca08017a, 0x7e7eff77    ; 0157c: v_dual_mov_b32 v126, v122 :: v_dual_add_f32 v127, v119, v127
    dd 0xbf870193    ; 01584: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x06fafa80    ; 01588: v_add_f32_e32 v125, 0, v125
    dd 0x06eef378    ; 0158c: v_add_f32_e32 v119, v120, v121
    dd 0xbf870214    ; 01590: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x7ef802e9, 0x0000007c    ; 01594: v_mov_b32_dpp v124, v124 dpp8:[0,0,0,0,0,0,0,0]
    dd 0x7efc02e9, 0x2492497e    ; 0159c: v_mov_b32_dpp v126, v126 dpp8:[1,1,1,1,1,1,1,1]
    dd 0xca100181, 0x78780180    ; 015a4: v_dual_mov_b32 v120, v129 :: v_dual_mov_b32 v121, v128
    dd 0xbf870193    ; 015ac: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xc908ef76, 0x7776f97d    ; 015b0: v_dual_add_f32 v119, v118, v119 :: v_dual_add_f32 v118, v125, v124
    dd 0x06f8fd7f    ; 015b8: v_add_f32_e32 v124, v127, v126
    dd 0xbf870213    ; 015bc: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x7ef002e9, 0x24924978    ; 015c0: v_mov_b32_dpp v120, v120 dpp8:[1,1,1,1,1,1,1,1]
    dd 0x7ef202e9, 0x24924979    ; 015c8: v_mov_b32_dpp v121, v121 dpp8:[1,1,1,1,1,1,1,1]
    dd 0xca10017b, 0x7d7e017a    ; 015d0: v_dual_mov_b32 v125, v123 :: v_dual_mov_b32 v126, v122
    dd 0xbf870193    ; 015d8: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xca080181, 0x7f78f17c    ; 015dc: v_dual_mov_b32 v127, v129 :: v_dual_add_f32 v120, v124, v120
    dd 0x06ecf376    ; 015e4: v_add_f32_e32 v118, v118, v121
    dd 0xbf870213    ; 015e8: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x7efa02e9, 0x2492497d    ; 015ec: v_mov_b32_dpp v125, v125 dpp8:[1,1,1,1,1,1,1,1]
    dd 0x7efc02e9, 0x4924927e    ; 015f4: v_mov_b32_dpp v126, v126 dpp8:[2,2,2,2,2,2,2,2]
    dd 0xbf8701a4    ; 015fc: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0x7efe02e9, 0x4924927f    ; 01600: v_mov_b32_dpp v127, v127 dpp8:[2,2,2,2,2,2,2,2]
    dd 0xca100180, 0x797c017b    ; 01608: v_dual_mov_b32 v121, v128 :: v_dual_mov_b32 v124, v123
    dd 0xcf104176, 0x007d0178, 0x78007e76    ; 01610: v_dual_add_f32 v118, v118, v125 :: v_dual_add_f32 v120, v120, v126
    dd 0x7efa037a    ; 0161c: v_mov_b32_e32 v125, v122
    dd 0xbf870213    ; 01620: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x7ef202e9, 0x49249279    ; 01624: v_mov_b32_dpp v121, v121 dpp8:[2,2,2,2,2,2,2,2]
    dd 0x7ef802e9, 0x4924927c    ; 0162c: v_mov_b32_dpp v124, v124 dpp8:[2,2,2,2,2,2,2,2]
    dd 0xbf870214    ; 01634: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xcf204181, 0x00000178, 0x78007f7e    ; 01638: v_dual_mov_b32 v126, v129 :: v_dual_add_f32 v120, v120, v127
    dd 0x7efa02e9, 0x6db6db7d    ; 01644: v_mov_b32_dpp v125, v125 dpp8:[3,3,3,3,3,3,3,3]
    dd 0xbf870194    ; 0164c: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xc910f376, 0x76780180    ; 01650: v_dual_add_f32 v118, v118, v121 :: v_dual_mov_b32 v121, v128
    dd 0x7efc02e9, 0x6db6db7e    ; 01658: v_mov_b32_dpp v126, v126 dpp8:[3,3,3,3,3,3,3,3]
    dd 0xbf870193    ; 01660: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xca08017b, 0x7f78fb78    ; 01664: v_dual_mov_b32 v127, v123 :: v_dual_add_f32 v120, v120, v125
    dd 0x06ecf976    ; 0166c: v_add_f32_e32 v118, v118, v124
    dd 0xbf870224    ; 01670: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0x7ef202e9, 0x6db6db79    ; 01674: v_mov_b32_dpp v121, v121 dpp8:[3,3,3,3,3,3,3,3]
    dd 0x7ef8037a    ; 0167c: v_mov_b32_e32 v124, v122
    dd 0x7efe02e9, 0x6db6db7f    ; 01680: v_mov_b32_dpp v127, v127 dpp8:[3,3,3,3,3,3,3,3]
    dd 0xc910fd78, 0x787c0181    ; 01688: v_dual_add_f32 v120, v120, v126 :: v_dual_mov_b32 v125, v129
    dd 0xbf870214    ; 01690: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x06ecf376    ; 01694: v_add_f32_e32 v118, v118, v121
    dd 0x7ef802e9, 0x9249247c    ; 01698: v_mov_b32_dpp v124, v124 dpp8:[4,4,4,4,4,4,4,4]
    dd 0xca100180, 0x797e017b    ; 016a0: v_dual_mov_b32 v121, v128 :: v_dual_mov_b32 v126, v123
    dd 0xbf870194    ; 016a8: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x7efa02e9, 0x9249247d    ; 016ac: v_mov_b32_dpp v125, v125 dpp8:[4,4,4,4,4,4,4,4]
    dd 0xcf104176, 0x007f0178, 0x78007c76    ; 016b4: v_dual_add_f32 v118, v118, v127 :: v_dual_add_f32 v120, v120, v124
    dd 0xbf870213    ; 016c0: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x7ef202e9, 0x92492479    ; 016c4: v_mov_b32_dpp v121, v121 dpp8:[4,4,4,4,4,4,4,4]
    dd 0x7efc02e9, 0x9249247e    ; 016cc: v_mov_b32_dpp v126, v126 dpp8:[4,4,4,4,4,4,4,4]
    dd 0xbf044448    ; 016d4: s_cmp_lt_i32 s72, s68
    dd 0xbf870193    ; 016d8: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf20417a, 0x00000178, 0x78007d7c    ; 016dc: v_dual_mov_b32 v124, v122 :: v_dual_add_f32 v120, v120, v125
    dd 0x06ecf376    ; 016e8: v_add_f32_e32 v118, v118, v121
    dd 0x982f80c1    ; 016ec: s_cselect_b32 s47, -1, 0
    dd 0x7ef20381    ; 016f0: v_mov_b32_e32 v121, v129
    dd 0xbf8701b3    ; 016f4: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(VALU_DEP_3)
    dd 0x7ef802e9, 0xb6db6d7c    ; 016f8: v_mov_b32_dpp v124, v124 dpp8:[5,5,5,5,5,5,5,5]
    dd 0x8b028442    ; 01700: s_and_b32 s2, s66, 4
    dd 0xc910fd76, 0x767c0180    ; 01704: v_dual_add_f32 v118, v118, v126 :: v_dual_mov_b32 v125, v128
    dd 0x7ef202e9, 0xb6db6d79    ; 0170c: v_mov_b32_dpp v121, v121 dpp8:[5,5,5,5,5,5,5,5]
    dd 0xbf870003    ; 01714: s_delay_alu instid0(VALU_DEP_3)
    dd 0x06f0f978    ; 01718: v_add_f32_e32 v120, v120, v124
    dd 0x84038942    ; 0171c: s_lshl_b32 s3, s66, 9
    dd 0x7efc037b    ; 01720: v_mov_b32_e32 v126, v123
    dd 0x7efa02e9, 0xb6db6d7d    ; 01724: v_mov_b32_dpp v125, v125 dpp8:[5,5,5,5,5,5,5,5]
    dd 0x84368149    ; 0172c: s_lshl_b32 s54, s73, 1
    dd 0xc910f378, 0x7878017a    ; 01730: v_dual_add_f32 v120, v120, v121 :: v_dual_mov_b32 v121, v122
    dd 0x7ef402e9, 0xffffff7a    ; 01738: v_mov_b32_dpp v122, v122 dpp8:[7,7,7,7,7,7,7,7]
    dd 0x7efc02e9, 0xb6db6d7e    ; 01740: v_mov_b32_dpp v126, v126 dpp8:[5,5,5,5,5,5,5,5]
    dd 0x06ecfb76    ; 01748: v_add_f32_e32 v118, v118, v125
    dd 0x84028902    ; 0174c: s_lshl_b32 s2, s2, 9
    dd 0x7ef202e9, 0xdb6db679    ; 01750: v_mov_b32_dpp v121, v121 dpp8:[6,6,6,6,6,6,6,6]
    dd 0xca200181, 0x7f7c0202    ; 01758: v_dual_mov_b32 v127, v129 :: v_dual_add_nc_u32 v124, s2, v1
    dd 0x7f0202e9, 0xffffff81    ; 01760: v_mov_b32_dpp v129, v129 dpp8:[7,7,7,7,7,7,7,7]
    dd 0xbf870003    ; 01768: s_delay_alu instid0(VALU_DEP_3)
    dd 0xcf104176, 0x007e0178, 0x78007976    ; 0176c: v_dual_add_f32 v118, v118, v126 :: v_dual_add_f32 v120, v120, v121
    dd 0xbf882f9f    ; 01778: s_wait_alu depctr_va_vdst(2)
    dd 0xdb7c0200, 0x00006a7c    ; 0177c: ds_store_b128 v124, v[106:109] offset:512
    dd 0x7efe02e9, 0xdb6db67f    ; 01784: v_mov_b32_dpp v127, v127 dpp8:[6,6,6,6,6,6,6,6]
    dd 0xdb7c0400, 0x00006e7c    ; 0178c: ds_store_b128 v124, v[110:113] offset:1024
    dd 0xdb7c0000, 0x0000667c    ; 01794: ds_store_b128 v124, v[102:105]
    dd 0x8c02ff03, 0x00000600    ; 0179c: s_or_b32 s2, s3, 0x600
    dd 0xbf88ff83    ; 017a4: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7ecc0380    ; 017a8: v_mov_b32_e32 v102, v128
    dd 0x7f0002e9, 0xffffff80    ; 017ac: v_mov_b32_dpp v128, v128 dpp8:[7,7,7,7,7,7,7,7]
    dd 0xcf404002, 0x00010178, 0x01007f7d    ; 017b4: v_dual_add_nc_u32 v125, s2, v1 :: v_dual_add_f32 v1, v120, v127
    dd 0xbf034448    ; 017c0: s_cmp_ge_i32 s72, s68
    dd 0xbf870003    ; 017c4: s_delay_alu instid0(VALU_DEP_3)
    dd 0x7ecc02e9, 0xdb6db666    ; 017c8: v_mov_b32_dpp v102, v102 dpp8:[6,6,6,6,6,6,6,6]
    dd 0x7ece037b    ; 017d0: v_mov_b32_e32 v103, v123
    dd 0x7ef602e9, 0xffffff7b    ; 017d4: v_mov_b32_dpp v123, v123 dpp8:[7,7,7,7,7,7,7,7]
    dd 0x0602f501    ; 017dc: v_add_f32_e32 v1, v1, v122
    dd 0xbf884f9f    ; 017e0: s_wait_alu depctr_va_vdst(4)
    dd 0xdb7c0000, 0x0000727d    ; 017e4: ds_store_b128 v125, v[114:117]
    dd 0x06cccd76    ; 017ec: v_add_f32_e32 v102, v118, v102
    dd 0x7ece02e9, 0xdb6db667    ; 017f0: v_mov_b32_dpp v103, v103 dpp8:[6,6,6,6,6,6,6,6]
    dd 0xbf870091    ; 017f8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xc9090301, 0x0166cf66    ; 017fc: v_dual_add_f32 v1, v1, v129 :: v_dual_add_f32 v102, v102, v103
    dd 0x06cd0166    ; 01804: v_add_f32_e32 v102, v102, v128
    dd 0xbf870091    ; 01808: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06ccf766    ; 0180c: v_add_f32_e32 v102, v102, v123
    dd 0x06eccd01    ; 01810: v_add_f32_e32 v118, v1, v102
    dd 0xbf880f9f    ; 01814: s_wait_alu depctr_va_vdst(0)
    dd 0xbfa2000d    ; 01818: s_cbranch_scc1 13
    dd 0xcc084001, 0x1a02bd62    ; 0181c: v_pk_min_i16 v1, v98, v94
    dd 0xbf870091    ; 01824: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcc314001, 0x1d5ab501    ; 01828: v_pk_min3_i16 v1, v1, v90, v86
    dd 0x7c7402ff, 0xffff8000    ; 01830: v_cmp_eq_u16_e32 vcc_lo, 0x8000, v1.l
    dd 0xbf870002    ; 01838: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd43a1002, 0x020202ff, 0xffff8000    ; 0183c: v_cmp_eq_u16_e64 s2, 0x8000, v1.h op_sel:[0,1,0]
    dd 0x8c6a026a    ; 01848: s_or_b32 vcc_lo, vcc_lo, s2
    dd 0xbfa419bd    ; 0184c: s_cbranch_vccnz 6589
    dd 0x8b027e2f    ; 01850: s_and_b32 s2, s47, exec_lo
    dd 0xbfa10025    ; 01854: s_cbranch_scc0 37
    dd 0xbe98000c    ; 01858: s_mov_b32 s24, s12
    dd 0xbe9c000e    ; 0185c: s_mov_b32 s28, s14
    dd 0xbea40010    ; 01860: s_mov_b32 s36, s16
    dd 0xbe9b0080    ; 01864: s_mov_b32 s27, 0
    dd 0xbe9a00ff, 0x00ffffff    ; 01868: s_mov_b32 s26, 0xffffff
    dd 0xbe9f001b    ; 01870: s_mov_b32 s31, s27
    dd 0xbe9e001a    ; 01874: s_mov_b32 s30, s26
    dd 0xbea6001a    ; 01878: s_mov_b32 s38, s26
    dd 0xbea7001b    ; 0187c: s_mov_b32 s39, s27
    dd 0xbeaa001a    ; 01880: s_mov_b32 s42, s26
    dd 0xbeab001b    ; 01884: s_mov_b32 s43, s27
    dd 0xbec800ff, 0x80008000    ; 01888: s_mov_b32 s72, 0x80008000
    dd 0xbf88ff83    ; 01890: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a030436    ; 01894: v_add_nc_u32_e32 v1, s54, v130
    dd 0xbec90048    ; 01898: s_mov_b32 s73, s72
    dd 0xbeca0048    ; 0189c: s_mov_b32 s74, s72
    dd 0xbecb0048    ; 018a0: s_mov_b32 s75, s72
    dd 0x8ca8fe12, 0x00000000, 0xfe000000    ; 018a4: s_or_b64 s[40:41], s[18:19], 0xfe00000000000000
    dd 0x7ed03a4a    ; 018b0: v_mov_b64_e32 v[104:105], s[74:75]
    dd 0x7ecc3a48    ; 018b4: v_mov_b64_e32 v[102:103], s[72:73]
    dd 0xbf880f9f    ; 018b8: s_wait_alu depctr_va_vdst(0)
    dd 0xc407407c, 0x408c3066, 0x00000001    ; 018bc: buffer_store_b128 v[102:105], v1, s[24:27], null offen scope:SCOPE_SYS
    dd 0xc407407c, 0x408c3866, 0x00000001    ; 018c8: buffer_store_b128 v[102:105], v1, s[28:31], null offen scope:SCOPE_SYS
    dd 0xc407407c, 0x408c4866, 0x00000001    ; 018d4: buffer_store_b128 v[102:105], v1, s[36:39], null offen scope:SCOPE_SYS
    dd 0xc407407c, 0x408c5066, 0x00000001    ; 018e0: buffer_store_b128 v[102:105], v1, s[40:43], null offen scope:SCOPE_SYS
    dd 0xbfc50000    ; 018ec: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 018f0: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e020280    ; 018f4: v_mov_b32_e32 v1, 0
    dd 0xcc3d1066, 0x1a01e562    ; 018f8: v_fma_mix_f32_bf16 v102, v98, 1.0, 0 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1862, 0x1a01e562    ; 01900: v_fma_mix_f32_bf16 v98, v98, 1.0, 0 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0x30fea490    ; 01908: v_lshlrev_b32_e32 v127, 16, v82
    dd 0x30fc1c90    ; 0190c: v_lshlrev_b32_e32 v126, 16, v14
    dd 0x31029c90    ; 01910: v_lshlrev_b32_e32 v129, 16, v78
    dd 0x31009490    ; 01914: v_lshlrev_b32_e32 v128, 16, v74
    dd 0x370aa4ff, 0xffff0000    ; 01918: v_and_b32_e32 v133, 0xffff0000, v82
    dd 0x37081cff, 0xffff0000    ; 01920: v_and_b32_e32 v132, 0xffff0000, v14
    dd 0x370e9cff, 0xffff0000    ; 01928: v_and_b32_e32 v135, 0xffff0000, v78
    dd 0x370c94ff, 0xffff0000    ; 01930: v_and_b32_e32 v134, 0xffff0000, v74
    dd 0xcc3d100e, 0x1a01e563    ; 01938: v_fma_mix_f32_bf16 v14, v99, 1.0, 0 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d184a, 0x1a01e563    ; 01940: v_fma_mix_f32_bf16 v74, v99, 1.0, 0 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0x3112a690    ; 01948: v_lshlrev_b32_e32 v137, 16, v83
    dd 0x31101e90    ; 0194c: v_lshlrev_b32_e32 v136, 16, v15
    dd 0x31169e90    ; 01950: v_lshlrev_b32_e32 v139, 16, v79
    dd 0x31149690    ; 01954: v_lshlrev_b32_e32 v138, 16, v75
    dd 0x371aa6ff, 0xffff0000    ; 01958: v_and_b32_e32 v141, 0xffff0000, v83
    dd 0x37181eff, 0xffff0000    ; 01960: v_and_b32_e32 v140, 0xffff0000, v15
    dd 0x371e9eff, 0xffff0000    ; 01968: v_and_b32_e32 v143, 0xffff0000, v79
    dd 0x371c96ff, 0xffff0000    ; 01970: v_and_b32_e32 v142, 0xffff0000, v75
    dd 0xcc3d100f, 0x1a01e564    ; 01978: v_fma_mix_f32_bf16 v15, v100, 1.0, 0 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d184b, 0x1a01e564    ; 01980: v_fma_mix_f32_bf16 v75, v100, 1.0, 0 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0x3122a890    ; 01988: v_lshlrev_b32_e32 v145, 16, v84
    dd 0x31202090    ; 0198c: v_lshlrev_b32_e32 v144, 16, v16
    dd 0x3126a090    ; 01990: v_lshlrev_b32_e32 v147, 16, v80
    dd 0x31249890    ; 01994: v_lshlrev_b32_e32 v146, 16, v76
    dd 0x372aa8ff, 0xffff0000    ; 01998: v_and_b32_e32 v149, 0xffff0000, v84
    dd 0x372820ff, 0xffff0000    ; 019a0: v_and_b32_e32 v148, 0xffff0000, v16
    dd 0x372ea0ff, 0xffff0000    ; 019a8: v_and_b32_e32 v151, 0xffff0000, v80
    dd 0x372c98ff, 0xffff0000    ; 019b0: v_and_b32_e32 v150, 0xffff0000, v76
    dd 0xcc3d1010, 0x1a01e565    ; 019b8: v_fma_mix_f32_bf16 v16, v101, 1.0, 0 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d184c, 0x1a01e565    ; 019c0: v_fma_mix_f32_bf16 v76, v101, 1.0, 0 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0x3136aa90    ; 019c8: v_lshlrev_b32_e32 v155, 16, v85
    dd 0x31342290    ; 019cc: v_lshlrev_b32_e32 v154, 16, v17
    dd 0x313aa290    ; 019d0: v_lshlrev_b32_e32 v157, 16, v81
    dd 0x31389a90    ; 019d4: v_lshlrev_b32_e32 v156, 16, v77
    dd 0x373eaaff, 0xffff0000    ; 019d8: v_and_b32_e32 v159, 0xffff0000, v85
    dd 0x373c22ff, 0xffff0000    ; 019e0: v_and_b32_e32 v158, 0xffff0000, v17
    dd 0x3742a2ff, 0xffff0000    ; 019e8: v_and_b32_e32 v161, 0xffff0000, v81
    dd 0x37409aff, 0xffff0000    ; 019f0: v_and_b32_e32 v160, 0xffff0000, v77
    dd 0xcc3d1011, 0x1d99e55e    ; 019f8: v_fma_mix_f32_bf16 v17, v94, 1.0, v102 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d184d, 0x1d89e55e    ; 01a00: v_fma_mix_f32_bf16 v77, v94, 1.0, v98 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d100e, 0x1c39e55f    ; 01a08: v_fma_mix_f32_bf16 v14, v95, 1.0, v14 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d184a, 0x1d29e55f    ; 01a10: v_fma_mix_f32_bf16 v74, v95, 1.0, v74 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d100f, 0x1c3de560    ; 01a18: v_fma_mix_f32_bf16 v15, v96, 1.0, v15 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d184b, 0x1d2de560    ; 01a20: v_fma_mix_f32_bf16 v75, v96, 1.0, v75 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1010, 0x1c41e561    ; 01a28: v_fma_mix_f32_bf16 v16, v97, 1.0, v16 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d184c, 0x1d31e561    ; 01a30: v_fma_mix_f32_bf16 v76, v97, 1.0, v76 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1011, 0x1c45e55a    ; 01a38: v_fma_mix_f32_bf16 v17, v90, 1.0, v17 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d184d, 0x1d35e55a    ; 01a40: v_fma_mix_f32_bf16 v77, v90, 1.0, v77 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d100e, 0x1c39e55b    ; 01a48: v_fma_mix_f32_bf16 v14, v91, 1.0, v14 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d184a, 0x1d29e55b    ; 01a50: v_fma_mix_f32_bf16 v74, v91, 1.0, v74 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d100f, 0x1c3de55c    ; 01a58: v_fma_mix_f32_bf16 v15, v92, 1.0, v15 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d184b, 0x1d2de55c    ; 01a60: v_fma_mix_f32_bf16 v75, v92, 1.0, v75 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1010, 0x1c41e55d    ; 01a68: v_fma_mix_f32_bf16 v16, v93, 1.0, v16 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d184c, 0x1d31e55d    ; 01a70: v_fma_mix_f32_bf16 v76, v93, 1.0, v76 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1011, 0x1c45e556    ; 01a78: v_fma_mix_f32_bf16 v17, v86, 1.0, v17 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d184d, 0x1d35e556    ; 01a80: v_fma_mix_f32_bf16 v77, v86, 1.0, v77 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d100e, 0x1c39e557    ; 01a88: v_fma_mix_f32_bf16 v14, v87, 1.0, v14 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d184a, 0x1d29e557    ; 01a90: v_fma_mix_f32_bf16 v74, v87, 1.0, v74 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d100f, 0x1c3de558    ; 01a98: v_fma_mix_f32_bf16 v15, v88, 1.0, v15 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d184b, 0x1d2de558    ; 01aa0: v_fma_mix_f32_bf16 v75, v88, 1.0, v75 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1010, 0x1c41e559    ; 01aa8: v_fma_mix_f32_bf16 v16, v89, 1.0, v16 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d184c, 0x1d31e559    ; 01ab0: v_fma_mix_f32_bf16 v76, v89, 1.0, v76 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xd76d004e, 0x02029b11    ; 01ab8: v_cvt_pk_bf16_f32 v78, v17, v77
    dd 0xd76d004f, 0x0202950e    ; 01ac0: v_cvt_pk_bf16_f32 v79, v14, v74
    dd 0xd76d0050, 0x0202970f    ; 01ac8: v_cvt_pk_bf16_f32 v80, v15, v75
    dd 0xaa9aff2c, 0x00000060    ; 01ad0: s_mul_u64 s[26:27], s[44:45], 0x60
    dd 0xd76d0051, 0x02029910    ; 01ad8: v_cvt_pk_bf16_f32 v81, v16, v76
    dd 0x8b6a7e2f    ; 01ae0: s_and_b32 vcc_lo, s47, exec_lo
    dd 0xaab6ff2c, 0x00002800    ; 01ae4: s_mul_u64 s[54:55], s[44:45], 0x2800
    dd 0xa99a1a06    ; 01aec: s_add_nc_u64 s[26:27], s[6:7], s[26:27]
    dd 0xbf880f9f    ; 01af0: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850005    ; 01af4: s_clause 0x5
    dd 0xee05c01a, 0x0000000e, 0x00000001    ; 01af8: global_load_b128 v[14:17], v1, s[26:27]
    dd 0xee05c01a, 0x0000004a, 0x00001001    ; 01b04: global_load_b128 v[74:77], v1, s[26:27] offset:16
    dd 0xee05c01a, 0x00000054, 0x00003001    ; 01b10: global_load_b128 v[84:87], v1, s[26:27] offset:48
    dd 0xee05c01a, 0x00000068, 0x00002001    ; 01b1c: global_load_b128 v[104:107], v1, s[26:27] offset:32
    dd 0xee05c01a, 0x00000078, 0x00005001    ; 01b28: global_load_b128 v[120:123], v1, s[26:27] offset:80
    dd 0xee05c01a, 0x0000006c, 0x00004001    ; 01b34: global_load_b128 v[108:111], v1, s[26:27] offset:64
    dd 0xbfc00004    ; 01b40: s_wait_loadcnt 0x4
    dd 0xbfc50000    ; 01b44: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 01b48: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcc3d0001, 0x8a02954e    ; 01b4c: v_fma_mix_f32_bf16 v1, v78, v74, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d0899, 0x8a02954e    ; 01b54: v_fma_mix_f32_bf16 v153, v78, v74, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d00be, 0x8a02974e    ; 01b5c: v_fma_mix_f32_bf16 v190, v78, v75, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d08bf, 0x8a02974e    ; 01b64: v_fma_mix_f32_bf16 v191, v78, v75, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d00c0, 0x8a02994e    ; 01b6c: v_fma_mix_f32_bf16 v192, v78, v76, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d08c1, 0x8a02994e    ; 01b74: v_fma_mix_f32_bf16 v193, v78, v76, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d00c2, 0x8a029b4e    ; 01b7c: v_fma_mix_f32_bf16 v194, v78, v77, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d08c3, 0x8a029b4e    ; 01b84: v_fma_mix_f32_bf16 v195, v78, v77, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d00c4, 0x8a02954f    ; 01b8c: v_fma_mix_f32_bf16 v196, v79, v74, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d08c5, 0x8a02954f    ; 01b94: v_fma_mix_f32_bf16 v197, v79, v74, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d00c6, 0x8a02974f    ; 01b9c: v_fma_mix_f32_bf16 v198, v79, v75, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d08c7, 0x8a02974f    ; 01ba4: v_fma_mix_f32_bf16 v199, v79, v75, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d00c8, 0x8a02994f    ; 01bac: v_fma_mix_f32_bf16 v200, v79, v76, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d08c9, 0x8a02994f    ; 01bb4: v_fma_mix_f32_bf16 v201, v79, v76, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d00ca, 0x8a029b4f    ; 01bbc: v_fma_mix_f32_bf16 v202, v79, v77, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d08cb, 0x8a029b4f    ; 01bc4: v_fma_mix_f32_bf16 v203, v79, v77, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d00cc, 0x8a029550    ; 01bcc: v_fma_mix_f32_bf16 v204, v80, v74, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d08cd, 0x8a029550    ; 01bd4: v_fma_mix_f32_bf16 v205, v80, v74, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d00ce, 0x8a029750    ; 01bdc: v_fma_mix_f32_bf16 v206, v80, v75, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d08cf, 0x8a029750    ; 01be4: v_fma_mix_f32_bf16 v207, v80, v75, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d00d0, 0x8a029950    ; 01bec: v_fma_mix_f32_bf16 v208, v80, v76, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d08d1, 0x8a029950    ; 01bf4: v_fma_mix_f32_bf16 v209, v80, v76, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d00d2, 0x8a029b50    ; 01bfc: v_fma_mix_f32_bf16 v210, v80, v77, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d08d3, 0x8a029b50    ; 01c04: v_fma_mix_f32_bf16 v211, v80, v77, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d00d4, 0x8a029551    ; 01c0c: v_fma_mix_f32_bf16 v212, v81, v74, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d08d5, 0x8a029551    ; 01c14: v_fma_mix_f32_bf16 v213, v81, v74, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d00d6, 0x8a029751    ; 01c1c: v_fma_mix_f32_bf16 v214, v81, v75, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d08d7, 0x8a029751    ; 01c24: v_fma_mix_f32_bf16 v215, v81, v75, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d00d8, 0x8a029951    ; 01c2c: v_fma_mix_f32_bf16 v216, v81, v76, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d08d9, 0x8a029951    ; 01c34: v_fma_mix_f32_bf16 v217, v81, v76, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d00da, 0x8a029b51    ; 01c3c: v_fma_mix_f32_bf16 v218, v81, v77, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d08db, 0x8a029b51    ; 01c44: v_fma_mix_f32_bf16 v219, v81, v77, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xbfc00000    ; 01c4c: s_wait_loadcnt 0x0
    dd 0xca100178, 0x4b4a016c    ; 01c50: v_dual_mov_b32 v75, v120 :: v_dual_mov_b32 v74, v108
    dd 0xca100168, 0x4c4c0154    ; 01c58: v_dual_mov_b32 v76, v104 :: v_dual_mov_b32 v77, v84
    dd 0xcf20816d, 0x00000169, 0x54000078    ; 01c60: v_dual_mov_b32 v120, v109 :: v_dual_mov_b32 v84, v105
    dd 0xbf870223    ; 01c6c: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0xcc28404e, 0x1a03014a    ; 01c70: v_pk_mul_f32 v[78:79], v[74:75], v[128:129]
    dd 0xcc284050, 0x1a030d4a    ; 01c78: v_pk_mul_f32 v[80:81], v[74:75], v[134:135]
    dd 0xcc284052, 0x1a02fd4c    ; 01c80: v_pk_mul_f32 v[82:83], v[76:77], v[126:127]
    dd 0xbf870004    ; 01c88: s_delay_alu instid0(VALU_DEP_4)
    dd 0xcc284058, 0x1a030178    ; 01c8c: v_pk_mul_f32 v[88:89], v[120:121], v[128:129]
    dd 0xcc28405a, 0x1a02fd54    ; 01c94: v_pk_mul_f32 v[90:91], v[84:85], v[126:127]
    dd 0xcc28405c, 0x1a03094c    ; 01c9c: v_pk_mul_f32 v[92:93], v[76:77], v[132:133]
    dd 0xcc28405e, 0x1a030d78    ; 01ca4: v_pk_mul_f32 v[94:95], v[120:121], v[134:135]
    dd 0xcc284060, 0x1a030954    ; 01cac: v_pk_mul_f32 v[96:97], v[84:85], v[132:133]
    dd 0xcc284062, 0x1a03154a    ; 01cb4: v_pk_mul_f32 v[98:99], v[74:75], v[138:139]
    dd 0xcc284064, 0x1a03114c    ; 01cbc: v_pk_mul_f32 v[100:101], v[76:77], v[136:137]
    dd 0xcc284066, 0x1a031578    ; 01cc4: v_pk_mul_f32 v[102:103], v[120:121], v[138:139]
    dd 0xcc284068, 0x1a031154    ; 01ccc: v_pk_mul_f32 v[104:105], v[84:85], v[136:137]
    dd 0xcc28406c, 0x1a031d4a    ; 01cd4: v_pk_mul_f32 v[108:109], v[74:75], v[142:143]
    dd 0xcc284070, 0x1a03194c    ; 01cdc: v_pk_mul_f32 v[112:113], v[76:77], v[140:141]
    dd 0xcc284072, 0x1a031d78    ; 01ce4: v_pk_mul_f32 v[114:115], v[120:121], v[142:143]
    dd 0xcc284074, 0x1a031954    ; 01cec: v_pk_mul_f32 v[116:117], v[84:85], v[140:141]
    dd 0xcc2840a2, 0x1a03254a    ; 01cf4: v_pk_mul_f32 v[162:163], v[74:75], v[146:147]
    dd 0xcc2840a4, 0x1a03214c    ; 01cfc: v_pk_mul_f32 v[164:165], v[76:77], v[144:145]
    dd 0xcc2840a6, 0x1a032578    ; 01d04: v_pk_mul_f32 v[166:167], v[120:121], v[146:147]
    dd 0xcc2840a8, 0x1a032154    ; 01d0c: v_pk_mul_f32 v[168:169], v[84:85], v[144:145]
    dd 0xcc2840aa, 0x1a032d4a    ; 01d14: v_pk_mul_f32 v[170:171], v[74:75], v[150:151]
    dd 0xcc2840ac, 0x1a03294c    ; 01d1c: v_pk_mul_f32 v[172:173], v[76:77], v[148:149]
    dd 0xcc2840ae, 0x1a032d78    ; 01d24: v_pk_mul_f32 v[174:175], v[120:121], v[150:151]
    dd 0xcc2840b0, 0x1a032954    ; 01d2c: v_pk_mul_f32 v[176:177], v[84:85], v[148:149]
    dd 0xcc2840b2, 0x1a03394a    ; 01d34: v_pk_mul_f32 v[178:179], v[74:75], v[156:157]
    dd 0xcc2840b4, 0x1a03354c    ; 01d3c: v_pk_mul_f32 v[180:181], v[76:77], v[154:155]
    dd 0xcc2840b6, 0x1a033978    ; 01d44: v_pk_mul_f32 v[182:183], v[120:121], v[156:157]
    dd 0xcc2840b8, 0x1a033554    ; 01d4c: v_pk_mul_f32 v[184:185], v[84:85], v[154:155]
    dd 0xcc2840ba, 0x1a03414a    ; 01d54: v_pk_mul_f32 v[186:187], v[74:75], v[160:161]
    dd 0xcc2840bc, 0x1a033d4c    ; 01d5c: v_pk_mul_f32 v[188:189], v[76:77], v[158:159]
    dd 0xcc284078, 0x1a034178    ; 01d64: v_pk_mul_f32 v[120:121], v[120:121], v[160:161]
    dd 0xcc284054, 0x1a033d54    ; 01d6c: v_pk_mul_f32 v[84:85], v[84:85], v[158:159]
    dd 0x0694a752    ; 01d74: v_add_f32_e32 v74, v82, v83
    dd 0xc908b75a, 0x4b4cbb5c    ; 01d78: v_dual_add_f32 v75, v90, v91 :: v_dual_add_f32 v76, v92, v93
    dd 0x069ac360    ; 01d80: v_add_f32_e32 v77, v96, v97
    dd 0xbf870193    ; 01d84: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf104164, 0x0065014a, 0x4a004e52    ; 01d88: v_dual_add_f32 v82, v100, v101 :: v_dual_add_f32 v74, v74, v78
    dd 0x0696b14b    ; 01d94: v_add_f32_e32 v75, v75, v88
    dd 0xbf870193    ; 01d98: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xc908a14c, 0x4c4cbd4d    ; 01d9c: v_dual_add_f32 v76, v76, v80 :: v_dual_add_f32 v77, v77, v94
    dd 0x069cc552    ; 01da4: v_add_f32_e32 v78, v82, v98
    dd 0xbf870193    ; 01da8: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xc9089f4a, 0x4a4ab34b    ; 01dac: v_dual_add_f32 v74, v74, v79 :: v_dual_add_f32 v75, v75, v89
    dd 0xc908a34c, 0x4c4cbf4d    ; 01db4: v_dual_add_f32 v76, v76, v81 :: v_dual_add_f32 v77, v77, v95
    dd 0xbf870193    ; 01dbc: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x069cc74e    ; 01dc0: v_add_f32_e32 v78, v78, v99
    dd 0xcf10414a, 0x0001014b, 0x4b00be01    ; 01dc4: v_dual_add_f32 v1, v74, v1 :: v_dual_add_f32 v75, v75, v190
    dd 0xbf870193    ; 01dd0: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf10414c, 0x0099014d, 0x4c00bf4a    ; 01dd4: v_dual_add_f32 v74, v76, v153 :: v_dual_add_f32 v76, v77, v191
    dd 0xcf10414e, 0x00c40168, 0x4d00694f    ; 01de0: v_dual_add_f32 v79, v78, v196 :: v_dual_add_f32 v77, v104, v105
    dd 0x06a0e370    ; 01dec: v_add_f32_e32 v80, v112, v113
    dd 0xbf870213    ; 01df0: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd76d004a, 0x02029501    ; 01df4: v_cvt_pk_bf16_f32 v74, v1, v74
    dd 0xd76d004e, 0x0202994b    ; 01dfc: v_cvt_pk_bf16_f32 v78, v75, v76
    dd 0xbf870004    ; 01e04: s_delay_alu instid0(VALU_DEP_4)
    dd 0xcf104174, 0x0075014d, 0x4b006601    ; 01e08: v_dual_add_f32 v1, v116, v117 :: v_dual_add_f32 v75, v77, v102
    dd 0xbe8200ff, 0xffff0000    ; 01e14: s_mov_b32 s2, 0xffff0000
    dd 0xbf870483    ; 01e1c: s_delay_alu instid0(VALU_DEP_3) | instid1(SALU_CYCLE_1)
    dd 0xcf112150, 0x006c0002, 0x5c404a4c    ; 01e20: v_dual_add_f32 v76, v80, v108 :: v_dual_bitop2_b32 v92, s2, v74 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 01e2c: s_mov_b32 s2, 0xffff0000
    dd 0xbf8701a9    ; 01e34: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xcf452090, 0x004e0002, 0x5d404e5b    ; 01e38: v_dual_lshlrev_b32 v91, 16, v78 :: v_dual_bitop2_b32 v93, s2, v78 bitop3:0x40
    dd 0xc922cf4b, 0x4b5a9490    ; 01e44: v_dual_add_f32 v75, v75, v103 :: v_dual_lshlrev_b32 v90, 16, v74
    dd 0x06a4db4c    ; 01e4c: v_add_f32_e32 v82, v76, v109
    dd 0xbf870223    ; 01e50: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0xcc28404c, 0x1a02b90e    ; 01e54: v_pk_mul_f32 v[76:77], v[14:15], v[92:93]
    dd 0x0602e501    ; 01e5c: v_add_f32_e32 v1, v1, v114
    dd 0xcc284050, 0x1a02b50e    ; 01e60: v_pk_mul_f32 v[80:81], v[14:15], v[90:91]
    dd 0xbf870194    ; 01e68: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf10414b, 0x00c60152, 0x4b00c553    ; 01e6c: v_dual_add_f32 v83, v75, v198 :: v_dual_add_f32 v75, v82, v197
    dd 0xcf10414c, 0x004d0101, 0x01007399    ; 01e78: v_dual_add_f32 v153, v76, v77 :: v_dual_add_f32 v1, v1, v115
    dd 0xbf870223    ; 01e84: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0x077ca350    ; 01e88: v_add_f32_e32 v190, v80, v81
    dd 0x06994ba4    ; 01e8c: v_add_f32_e32 v76, v164, v165
    dd 0xd76d004b, 0x0202974f    ; 01e90: v_cvt_pk_bf16_f32 v75, v79, v75
    dd 0xbf870004    ; 01e98: s_delay_alu instid0(VALU_DEP_4)
    dd 0xcf1041a8, 0x00a90101, 0x0100c74d    ; 01e9c: v_dual_add_f32 v77, v168, v169 :: v_dual_add_f32 v1, v1, v199
    dd 0x06a15bac    ; 01ea8: v_add_f32_e32 v80, v172, v173
    dd 0xbe8200ff, 0xffff0000    ; 01eac: s_mov_b32 s2, 0xffff0000
    dd 0xbf870483    ; 01eb4: s_delay_alu instid0(VALU_DEP_3) | instid1(SALU_CYCLE_1)
    dd 0xcf11214c, 0x00a20002, 0x60404b4c    ; 01eb8: v_dual_add_f32 v76, v76, v162 :: v_dual_bitop2_b32 v96, s2, v75 bitop3:0x40
    dd 0x30bc9690    ; 01ec4: v_lshlrev_b32_e32 v94, 16, v75
    dd 0xd76d004f, 0x02020353    ; 01ec8: v_cvt_pk_bf16_f32 v79, v83, v1
    dd 0xbf870003    ; 01ed0: s_delay_alu instid0(VALU_DEP_3)
    dd 0xc9094d4d, 0x014d474c    ; 01ed4: v_dual_add_f32 v1, v77, v166 :: v_dual_add_f32 v76, v76, v163
    dd 0x069b5550    ; 01edc: v_add_f32_e32 v77, v80, v170
    dd 0xbe8200ff, 0xffff0000    ; 01ee0: s_mov_b32 s2, 0xffff0000
    dd 0xbf870483    ; 01ee8: s_delay_alu instid0(VALU_DEP_3) | instid1(SALU_CYCLE_1)
    dd 0xcf1121b0, 0x00b10002, 0x61404f52    ; 01eec: v_dual_add_f32 v82, v176, v177 :: v_dual_bitop2_b32 v97, s2, v79 bitop3:0x40
    dd 0xbf870233    ; 01ef8: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(VALU_DEP_4)
    dd 0xcf444090, 0x004f014c, 0x5300cc5f    ; 01efc: v_dual_lshlrev_b32 v95, 16, v79 :: v_dual_add_f32 v83, v76, v204
    dd 0x06034f01    ; 01f08: v_add_f32_e32 v1, v1, v167
    dd 0x06b1574d    ; 01f0c: v_add_f32_e32 v88, v77, v171
    dd 0xcc28404c, 0x1a02c10e    ; 01f10: v_pk_mul_f32 v[76:77], v[14:15], v[96:97]
    dd 0xbf870224    ; 01f18: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0xcc284050, 0x1a02bd0e    ; 01f1c: v_pk_mul_f32 v[80:81], v[14:15], v[94:95]
    dd 0x06a55d52    ; 01f24: v_add_f32_e32 v82, v82, v174
    dd 0xc9099d01, 0x01599b58    ; 01f28: v_dual_add_f32 v1, v1, v206 :: v_dual_add_f32 v88, v88, v205
    dd 0xbf870194    ; 01f30: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x077e9b4c    ; 01f34: v_add_f32_e32 v191, v76, v77
    dd 0xc908a350, 0xc44d5f52    ; 01f38: v_dual_add_f32 v196, v80, v81 :: v_dual_add_f32 v77, v82, v175
    dd 0x06a16bb4    ; 01f40: v_add_f32_e32 v80, v180, v181
    dd 0xbf870224    ; 01f44: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0xd76d004c, 0x0202b153    ; 01f48: v_cvt_pk_bf16_f32 v76, v83, v88
    dd 0x06a373b8    ; 01f50: v_add_f32_e32 v81, v184, v185
    dd 0xc9097bbc, 0x524d9f4d    ; 01f54: v_dual_add_f32 v82, v188, v189 :: v_dual_add_f32 v77, v77, v207
    dd 0xbe8200ff, 0xffff0000    ; 01f5c: s_mov_b32 s2, 0xffff0000
    dd 0xbf870483    ; 01f64: s_delay_alu instid0(VALU_DEP_3) | instid1(SALU_CYCLE_1)
    dd 0xcf112150, 0x00b20002, 0x64404c53    ; 01f68: v_dual_add_f32 v83, v80, v178 :: v_dual_bitop2_b32 v100, s2, v76 bitop3:0x40
    dd 0xbf870193    ; 01f74: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xc9236d51, 0x51629890    ; 01f78: v_dual_add_f32 v81, v81, v182 :: v_dual_lshlrev_b32 v98, 16, v76
    dd 0xd76d0050, 0x02029b01    ; 01f80: v_cvt_pk_bf16_f32 v80, v1, v77
    dd 0xbf870193    ; 01f88: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf104153, 0x00b30152, 0x4d00ba01    ; 01f8c: v_dual_add_f32 v1, v83, v179 :: v_dual_add_f32 v77, v82, v186
    dd 0xc908ab54, 0x58516f51    ; 01f98: v_dual_add_f32 v88, v84, v85 :: v_dual_add_f32 v81, v81, v183
    dd 0xbe8200ff, 0xffff0000    ; 01fa0: s_mov_b32 s2, 0xffff0000
    dd 0xbf870483    ; 01fa8: s_delay_alu instid0(VALU_DEP_3) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x00500002, 0x65405063    ; 01fac: v_dual_lshlrev_b32 v99, 16, v80 :: v_dual_bitop2_b32 v101, s2, v80 bitop3:0x40
    dd 0xbf870233    ; 01fb8: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(VALU_DEP_4)
    dd 0x0603a901    ; 01fbc: v_add_f32_e32 v1, v1, v212
    dd 0x069b774d    ; 01fc0: v_add_f32_e32 v77, v77, v187
    dd 0x06a3ad51    ; 01fc4: v_add_f32_e32 v81, v81, v214
    dd 0xcc284052, 0x1a02c90e    ; 01fc8: v_pk_mul_f32 v[82:83], v[14:15], v[100:101]
    dd 0xcc284054, 0x1a02c50e    ; 01fd0: v_pk_mul_f32 v[84:85], v[14:15], v[98:99]
    dd 0xbf8701a4    ; 01fd8: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xc908f158, 0x584dab4d    ; 01fdc: v_dual_add_f32 v88, v88, v120 :: v_dual_add_f32 v77, v77, v213
    dd 0x7eb2037a    ; 01fe4: v_mov_b32_e32 v89, v122
    dd 0xc908a752, 0xb2b2ab54    ; 01fe8: v_dual_add_f32 v178, v82, v83 :: v_dual_add_f32 v179, v84, v85
    dd 0xbf870213    ; 01ff0: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x06a8f358    ; 01ff4: v_add_f32_e32 v84, v88, v121
    dd 0xd76d004d, 0x02029b01    ; 01ff8: v_cvt_pk_bf16_f32 v77, v1, v77
    dd 0xca10016e, 0x58520156    ; 02000: v_dual_mov_b32 v88, v110 :: v_dual_mov_b32 v83, v86
    dd 0xbf870193    ; 02008: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xca08016a, 0x5201af54    ; 0200c: v_dual_mov_b32 v82, v106 :: v_dual_add_f32 v1, v84, v215
    dd 0x36cc9aff, 0xffff0000    ; 02014: v_and_b32_e32 v102, 0xffff0000, v77
    dd 0xbf870223    ; 0201c: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0xcc284054, 0x1a030158    ; 02020: v_pk_mul_f32 v[84:85], v[88:89], v[128:129]
    dd 0xcc284068, 0x1a030d58    ; 02028: v_pk_mul_f32 v[104:105], v[88:89], v[134:135]
    dd 0xcc28406c, 0x1a02fd52    ; 02030: v_pk_mul_f32 v[108:109], v[82:83], v[126:127]
    dd 0xcc284070, 0x1a030952    ; 02038: v_pk_mul_f32 v[112:113], v[82:83], v[132:133]
    dd 0xcc284072, 0x1a031558    ; 02040: v_pk_mul_f32 v[114:115], v[88:89], v[138:139]
    dd 0xcc284074, 0x1a031152    ; 02048: v_pk_mul_f32 v[116:117], v[82:83], v[136:137]
    dd 0xcc284078, 0x1a031d58    ; 02050: v_pk_mul_f32 v[120:121], v[88:89], v[142:143]
    dd 0xcc2840a2, 0x1a031952    ; 02058: v_pk_mul_f32 v[162:163], v[82:83], v[140:141]
    dd 0xcc2840a4, 0x1a032558    ; 02060: v_pk_mul_f32 v[164:165], v[88:89], v[146:147]
    dd 0xcc2840a6, 0x1a032152    ; 02068: v_pk_mul_f32 v[166:167], v[82:83], v[144:145]
    dd 0xcc2840a8, 0x1a032d58    ; 02070: v_pk_mul_f32 v[168:169], v[88:89], v[150:151]
    dd 0xcc2840aa, 0x1a032952    ; 02078: v_pk_mul_f32 v[170:171], v[82:83], v[148:149]
    dd 0xcc2840ac, 0x1a033958    ; 02080: v_pk_mul_f32 v[172:173], v[88:89], v[156:157]
    dd 0xcc2840ae, 0x1a033552    ; 02088: v_pk_mul_f32 v[174:175], v[82:83], v[154:155]
    dd 0xcc284058, 0x1a034158    ; 02090: v_pk_mul_f32 v[88:89], v[88:89], v[160:161]
    dd 0xcc2840b0, 0x1a033d52    ; 02098: v_pk_mul_f32 v[176:177], v[82:83], v[158:159]
    dd 0x06a4db6c    ; 020a0: v_add_f32_e32 v82, v108, v109
    dd 0x06a6e370    ; 020a4: v_add_f32_e32 v83, v112, v113
    dd 0xc908eb74, 0x566747a2    ; 020a8: v_dual_add_f32 v86, v116, v117 :: v_dual_add_f32 v103, v162, v163
    dd 0x06d54fa6    ; 020b0: v_add_f32_e32 v106, v166, v167
    dd 0xbf870194    ; 020b4: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x06a4a952    ; 020b8: v_add_f32_e32 v82, v82, v84
    dd 0xc908d153, 0x5354e556    ; 020bc: v_dual_add_f32 v83, v83, v104 :: v_dual_add_f32 v84, v86, v114
    dd 0xbf870214    ; 020c4: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x06acf167    ; 020c8: v_add_f32_e32 v86, v103, v120
    dd 0x06cf496a    ; 020cc: v_add_f32_e32 v103, v106, v164
    dd 0xbf870214    ; 020d0: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x06a4ab52    ; 020d4: v_add_f32_e32 v82, v82, v85
    dd 0xc908d353, 0x5354e754    ; 020d8: v_dual_add_f32 v83, v83, v105 :: v_dual_add_f32 v84, v84, v115
    dd 0xbf870194    ; 020e0: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x06aaf356    ; 020e4: v_add_f32_e32 v85, v86, v121
    dd 0xcf104167, 0x00a50152, 0x5200c056    ; 020e8: v_dual_add_f32 v86, v103, v165 :: v_dual_add_f32 v82, v82, v192
    dd 0xbf870113    ; 020f4: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xc9098353, 0x53559154    ; 020f8: v_dual_add_f32 v83, v83, v193 :: v_dual_add_f32 v84, v84, v200
    dd 0xc9099355, 0x5557a156    ; 02100: v_dual_add_f32 v85, v85, v201 :: v_dual_add_f32 v86, v86, v208
    dd 0x06cf57aa    ; 02108: v_add_f32_e32 v103, v170, v171
    dd 0xbf870223    ; 0210c: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0xd76d0052, 0x0202a752    ; 02110: v_cvt_pk_bf16_f32 v82, v82, v83
    dd 0x06d15fae    ; 02118: v_add_f32_e32 v104, v174, v175
    dd 0xd76d0053, 0x0202ab54    ; 0211c: v_cvt_pk_bf16_f32 v83, v84, v85
    dd 0xd76d0051, 0x02020351    ; 02124: v_cvt_pk_bf16_f32 v81, v81, v1
    dd 0xbe8200ff, 0xffff0000    ; 0212c: s_mov_b32 s2, 0xffff0000
    dd 0xbf8704a9    ; 02134: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf112167, 0x00a80002, 0x70405201    ; 02138: v_dual_add_f32 v1, v103, v168 :: v_dual_bitop2_b32 v112, s2, v82 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 02144: s_mov_b32 s2, 0xffff0000
    dd 0xcf452090, 0x00520002, 0x6c40536e    ; 0214c: v_dual_lshlrev_b32 v110, 16, v82 :: v_dual_bitop2_b32 v108, s2, v83 bitop3:0x40
    dd 0xbf8704c2    ; 02158: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_3) | instid1(SALU_CYCLE_1)
    dd 0xc9235301, 0x016aa690    ; 0215c: v_dual_add_f32 v1, v1, v169 :: v_dual_lshlrev_b32 v106, 16, v83
    dd 0x06a95968    ; 02164: v_add_f32_e32 v84, v104, v172
    dd 0x06ab63b0    ; 02168: v_add_f32_e32 v85, v176, v177
    dd 0xbe8200ff, 0xffff0000    ; 0216c: s_mov_b32 s2, 0xffff0000
    dd 0xcf452090, 0x00510002, 0x67405169    ; 02174: v_dual_lshlrev_b32 v105, 16, v81 :: v_dual_bitop2_b32 v103, s2, v81 bitop3:0x40
    dd 0x0603a301    ; 02180: v_add_f32_e32 v1, v1, v209
    dd 0xbf870193    ; 02184: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf104154, 0x00ad0155, 0x5500586d    ; 02188: v_dual_add_f32 v109, v84, v173 :: v_dual_add_f32 v85, v85, v88
    dd 0xcc284072, 0x1a02cd0e    ; 02194: v_pk_mul_f32 v[114:115], v[14:15], v[102:103]
    dd 0x30d09a90    ; 0219c: v_lshlrev_b32_e32 v104, 16, v77
    dd 0xbf870214    ; 021a0: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd76d0054, 0x02020356    ; 021a4: v_cvt_pk_bf16_f32 v84, v86, v1
    dd 0x0603b16d    ; 021ac: v_add_f32_e32 v1, v109, v216
    dd 0xbf870214    ; 021b0: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xc908b355, 0x55a2e772    ; 021b4: v_dual_add_f32 v85, v85, v89 :: v_dual_add_f32 v162, v114, v115
    dd 0xcc28400e, 0x1a02d10e    ; 021bc: v_pk_mul_f32 v[14:15], v[14:15], v[104:105]
    dd 0xbe8200ff, 0xffff0000    ; 021c4: s_mov_b32 s2, 0xffff0000
    dd 0xbf870199    ; 021cc: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf452090, 0x00540002, 0x74405472    ; 021d0: v_dual_lshlrev_b32 v114, 16, v84 :: v_dual_bitop2_b32 v116, s2, v84 bitop3:0x40
    dd 0xc911b355, 0x557a016f    ; 021dc: v_dual_add_f32 v85, v85, v217 :: v_dual_mov_b32 v122, v111
    dd 0xbf870113    ; 021e4: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xc9101f0e, 0xa356016b    ; 021e8: v_dual_add_f32 v163, v14, v15 :: v_dual_mov_b32 v86, v107
    dd 0xd76d0055, 0x0202ab01    ; 021f0: v_cvt_pk_bf16_f32 v85, v1, v85
    dd 0xbf870223    ; 021f8: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0xcc28400e, 0x1a03017a    ; 021fc: v_pk_mul_f32 v[14:15], v[122:123], v[128:129]
    dd 0xcc284058, 0x1a030d7a    ; 02204: v_pk_mul_f32 v[88:89], v[122:123], v[134:135]
    dd 0xcc284078, 0x1a02fd56    ; 0220c: v_pk_mul_f32 v[120:121], v[86:87], v[126:127]
    dd 0xcc28407e, 0x1a030956    ; 02214: v_pk_mul_f32 v[126:127], v[86:87], v[132:133]
    dd 0xcc284080, 0x1a03157a    ; 0221c: v_pk_mul_f32 v[128:129], v[122:123], v[138:139]
    dd 0xcc284084, 0x1a031156    ; 02224: v_pk_mul_f32 v[132:133], v[86:87], v[136:137]
    dd 0xcc284086, 0x1a031d7a    ; 0222c: v_pk_mul_f32 v[134:135], v[122:123], v[142:143]
    dd 0xcc284088, 0x1a031956    ; 02234: v_pk_mul_f32 v[136:137], v[86:87], v[140:141]
    dd 0xcc28408a, 0x1a03257a    ; 0223c: v_pk_mul_f32 v[138:139], v[122:123], v[146:147]
    dd 0xcc28408c, 0x1a032156    ; 02244: v_pk_mul_f32 v[140:141], v[86:87], v[144:145]
    dd 0xcc28408e, 0x1a032d7a    ; 0224c: v_pk_mul_f32 v[142:143], v[122:123], v[150:151]
    dd 0xcc284090, 0x1a032956    ; 02254: v_pk_mul_f32 v[144:145], v[86:87], v[148:149]
    dd 0xcc284092, 0x1a03397a    ; 0225c: v_pk_mul_f32 v[146:147], v[122:123], v[156:157]
    dd 0xcc284094, 0x1a033556    ; 02264: v_pk_mul_f32 v[148:149], v[86:87], v[154:155]
    dd 0xcc28407a, 0x1a03417a    ; 0226c: v_pk_mul_f32 v[122:123], v[122:123], v[160:161]
    dd 0xcc284056, 0x1a033d56    ; 02274: v_pk_mul_f32 v[86:87], v[86:87], v[158:159]
    dd 0xcf104178, 0x0079017e, 0x6b007f01    ; 0227c: v_dual_add_f32 v1, v120, v121 :: v_dual_add_f32 v107, v126, v127
    dd 0x06db0b84    ; 02288: v_add_f32_e32 v109, v132, v133
    dd 0x06df1388    ; 0228c: v_add_f32_e32 v111, v136, v137
    dd 0x06e31b8c    ; 02290: v_add_f32_e32 v113, v140, v141
    dd 0x06e72390    ; 02294: v_add_f32_e32 v115, v144, v145
    dd 0xc9092b94, 0x7556af56    ; 02298: v_dual_add_f32 v117, v148, v149 :: v_dual_add_f32 v86, v86, v87
    dd 0xc9081d01, 0x010eb16b    ; 022a0: v_dual_add_f32 v1, v1, v14 :: v_dual_add_f32 v14, v107, v88
    dd 0xc909016d, 0x57590d6f    ; 022a8: v_dual_add_f32 v87, v109, v128 :: v_dual_add_f32 v88, v111, v134
    dd 0x06d71571    ; 022b0: v_add_f32_e32 v107, v113, v138
    dd 0x06db1d73    ; 022b4: v_add_f32_e32 v109, v115, v142
    dd 0x06df2575    ; 022b8: v_add_f32_e32 v111, v117, v146
    dd 0xc908f556, 0x56001f01    ; 022bc: v_dual_add_f32 v86, v86, v122 :: v_dual_add_f32 v1, v1, v15
    dd 0x061cb30e    ; 022c4: v_add_f32_e32 v14, v14, v89
    dd 0xcf104157, 0x00810158, 0x5700870f    ; 022c8: v_dual_add_f32 v15, v87, v129 :: v_dual_add_f32 v87, v88, v135
    dd 0x06b1176b    ; 022d4: v_add_f32_e32 v88, v107, v139
    dd 0x06b31f6d    ; 022d8: v_add_f32_e32 v89, v109, v143
    dd 0x06d7276f    ; 022dc: v_add_f32_e32 v107, v111, v147
    dd 0xc908f756, 0x56018501    ; 022e0: v_dual_add_f32 v86, v86, v123 :: v_dual_add_f32 v1, v1, v194
    dd 0xc909870e, 0x0e0f950f    ; 022e8: v_dual_add_f32 v14, v14, v195 :: v_dual_add_f32 v15, v15, v202
    dd 0xc9099757, 0x5759a558    ; 022f0: v_dual_add_f32 v87, v87, v203 :: v_dual_add_f32 v88, v88, v210
    dd 0xbf870214    ; 022f8: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xcf104159, 0x00d3016b, 0x6b00da59    ; 022fc: v_dual_add_f32 v89, v89, v211 :: v_dual_add_f32 v107, v107, v218
    dd 0x06dbb756    ; 02308: v_add_f32_e32 v109, v86, v219
    dd 0xbf870214    ; 0230c: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd76d0056, 0x02021d01    ; 02310: v_cvt_pk_bf16_f32 v86, v1, v14
    dd 0xd76d0057, 0x0202af0f    ; 02318: v_cvt_pk_bf16_f32 v87, v15, v87
    dd 0xbf8704c4    ; 02320: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_3) | instid1(SALU_CYCLE_1)
    dd 0xd76d0058, 0x0202b358    ; 02324: v_cvt_pk_bf16_f32 v88, v88, v89
    dd 0x36f0aaff, 0xffff0000    ; 0232c: v_and_b32_e32 v120, 0xffff0000, v85
    dd 0xd76d0059, 0x0202db6b    ; 02334: v_cvt_pk_bf16_f32 v89, v107, v109
    dd 0xbe8200ff, 0xffff0000    ; 0233c: s_mov_b32 s2, 0xffff0000
    dd 0xcf452090, 0x00560002, 0x7140566f    ; 02344: v_dual_lshlrev_b32 v111, 16, v86 :: v_dual_bitop2_b32 v113, s2, v86 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 02350: s_mov_b32 s2, 0xffff0000
    dd 0xbf8704a9    ; 02358: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x00570002, 0x6d40576b    ; 0235c: v_dual_lshlrev_b32 v107, 16, v87 :: v_dual_bitop2_b32 v109, s2, v87 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 02368: s_mov_b32 s2, 0xffff0000
    dd 0xcf452090, 0x00580002, 0x75405873    ; 02370: v_dual_lshlrev_b32 v115, 16, v88 :: v_dual_bitop2_b32 v117, s2, v88 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 0237c: s_mov_b32 s2, 0xffff0000
    dd 0xbf870009    ; 02384: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf452090, 0x00590002, 0x7940597b    ; 02388: v_dual_lshlrev_b32 v123, 16, v89 :: v_dual_bitop2_b32 v121, s2, v89 bitop3:0x40
    dd 0x30f4aa90    ; 02394: v_lshlrev_b32_e32 v122, 16, v85
    dd 0xcc28400e, 0x1a02e110    ; 02398: v_pk_mul_f32 v[14:15], v[16:17], v[112:113]
    dd 0xcc28407e, 0x1a02dd10    ; 023a0: v_pk_mul_f32 v[126:127], v[16:17], v[110:111]
    dd 0xcc284080, 0x1a02d910    ; 023a8: v_pk_mul_f32 v[128:129], v[16:17], v[108:109]
    dd 0xcc284084, 0x1a02d510    ; 023b0: v_pk_mul_f32 v[132:133], v[16:17], v[106:107]
    dd 0xcc284086, 0x1a02e910    ; 023b8: v_pk_mul_f32 v[134:135], v[16:17], v[116:117]
    dd 0xcc284088, 0x1a02e510    ; 023c0: v_pk_mul_f32 v[136:137], v[16:17], v[114:115]
    dd 0xcc28408a, 0x1a02f110    ; 023c8: v_pk_mul_f32 v[138:139], v[16:17], v[120:121]
    dd 0xcc284010, 0x1a02f510    ; 023d0: v_pk_mul_f32 v[16:17], v[16:17], v[122:123]
    dd 0x06021d99    ; 023d8: v_add_f32_e32 v1, v153, v14
    dd 0xcf1041be, 0x007e01bf, 0x7e00800e    ; 023dc: v_dual_add_f32 v14, v190, v126 :: v_dual_add_f32 v126, v191, v128
    dd 0xcf1041c4, 0x008401b2, 0x84008680    ; 023e8: v_dual_add_f32 v128, v196, v132 :: v_dual_add_f32 v132, v178, v134
    dd 0xcf1041b3, 0x008801a2, 0x88008a86    ; 023f4: v_dual_add_f32 v134, v179, v136 :: v_dual_add_f32 v136, v162, v138
    dd 0xbf870214    ; 02400: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xc90821a3, 0x10001f01    ; 02404: v_dual_add_f32 v16, v163, v16 :: v_dual_add_f32 v1, v1, v15
    dd 0x061cff0e    ; 0240c: v_add_f32_e32 v14, v14, v127
    dd 0x061f037e    ; 02410: v_add_f32_e32 v15, v126, v129
    dd 0x06fd0b80    ; 02414: v_add_f32_e32 v126, v128, v133
    dd 0xc9090f84, 0x7f811386    ; 02418: v_dual_add_f32 v127, v132, v135 :: v_dual_add_f32 v128, v134, v137
    dd 0x07031788    ; 02420: v_add_f32_e32 v129, v136, v139
    dd 0x06222310    ; 02424: v_add_f32_e32 v17, v16, v17
    dd 0xd76d000e, 0x0202030e    ; 02428: v_cvt_pk_bf16_f32 v14, v14, v1
    dd 0xd76d000f, 0x02021f7e    ; 02430: v_cvt_pk_bf16_f32 v15, v126, v15
    dd 0xd76d0010, 0x0202ff80    ; 02438: v_cvt_pk_bf16_f32 v16, v128, v127
    dd 0xbf870004    ; 02440: s_delay_alu instid0(VALU_DEP_4)
    dd 0xd76d0011, 0x02030311    ; 02444: v_cvt_pk_bf16_f32 v17, v17, v129
    dd 0xbfa30016    ; 0244c: s_cbranch_vccz 22
    dd 0xa99a3c04    ; 02450: s_add_nc_u64 s[26:27], s[4:5], s[60:61]
    dd 0xa99e3638    ; 02454: s_add_nc_u64 s[30:31], s[56:57], s[54:55]
    dd 0x50fd041a    ; 02458: v_add_nc_u64_e32 v[126:127], s[26:27], v[130:131]
    dd 0x5101041e    ; 0245c: v_add_nc_u64_e32 v[128:129], s[30:31], v[130:131]
    dd 0xbf881f9f    ; 02460: s_wait_alu depctr_va_vdst(1)
    dd 0xbf850003    ; 02464: s_clause 0x3
    dd 0xee07407c, 0x25000000, 0x0000007e    ; 02468: global_store_b128 v[126:127], v[74:77], off
    dd 0xee07407c, 0x27000000, 0x0028007e    ; 02474: global_store_b128 v[126:127], v[78:81], off offset:10240
    dd 0xee07407c, 0x29000000, 0x0050007e    ; 02480: global_store_b128 v[126:127], v[82:85], off offset:20480
    dd 0xee07407c, 0x2b000000, 0x0078007e    ; 0248c: global_store_b128 v[126:127], v[86:89], off offset:30720
    dd 0xbf880f9f    ; 02498: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x07000000, 0x00000080    ; 0249c: global_store_b128 v[128:129], v[14:17], off
    dd 0xbfc50001    ; 024a8: s_wait_xcnt 0x1
    dd 0xbf88ff87    ; 024ac: s_wait_alu depctr_vm_vsrc(1)
    dd 0xc8c6b95c, 0x017ebb5d    ; 024b0: v_dual_mul_f32 v1, v92, v92 :: v_dual_mul_f32 v126, v93, v93
    dd 0xc8c6e170, 0x7070e371    ; 024b8: v_dual_mul_f32 v112, v112, v112 :: v_dual_mul_f32 v113, v113, v113
    dd 0xbfc50000    ; 024c0: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 024c4: s_wait_alu depctr_vm_vsrc(0)
    dd 0xc8c6b55a, 0x7f80b75b    ; 024c8: v_dual_mul_f32 v127, v90, v90 :: v_dual_mul_f32 v128, v91, v91
    dd 0xc8c6dd6e, 0x6e6edf6f    ; 024d0: v_dual_mul_f32 v110, v110, v110 :: v_dual_mul_f32 v111, v111, v111
    dd 0xc8c6c160, 0x8184c361    ; 024d8: v_dual_mul_f32 v129, v96, v96 :: v_dual_mul_f32 v132, v97, v97
    dd 0xc8c6d96c, 0x6c6cdb6d    ; 024e0: v_dual_mul_f32 v108, v108, v108 :: v_dual_mul_f32 v109, v109, v109
    dd 0xc8c6bd5e, 0x8586bf5f    ; 024e8: v_dual_mul_f32 v133, v94, v94 :: v_dual_mul_f32 v134, v95, v95
    dd 0xc8c6d56a, 0x6a6ad76b    ; 024f0: v_dual_mul_f32 v106, v106, v106 :: v_dual_mul_f32 v107, v107, v107
    dd 0xc8c6c964, 0x6464cb65    ; 024f8: v_dual_mul_f32 v100, v100, v100 :: v_dual_mul_f32 v101, v101, v101
    dd 0xc8c6e974, 0x7474eb75    ; 02500: v_dual_mul_f32 v116, v116, v116 :: v_dual_mul_f32 v117, v117, v117
    dd 0xc8c6c562, 0x6262c763    ; 02508: v_dual_mul_f32 v98, v98, v98 :: v_dual_mul_f32 v99, v99, v99
    dd 0xc8c6e572, 0x7272e773    ; 02510: v_dual_mul_f32 v114, v114, v114 :: v_dual_mul_f32 v115, v115, v115
    dd 0xcf451090, 0x00100090, 0x5a000e5b    ; 02518: v_dual_lshlrev_b32 v91, 16, v16 :: v_dual_lshlrev_b32 v90, 16, v14
    dd 0x36ba20ff, 0xffff0000    ; 02524: v_and_b32_e32 v93, 0xffff0000, v16
    dd 0x36b81cff, 0xffff0000    ; 0252c: v_and_b32_e32 v92, 0xffff0000, v14
    dd 0xc8c6cd66, 0x6666cf67    ; 02534: v_dual_mul_f32 v102, v102, v102 :: v_dual_mul_f32 v103, v103, v103
    dd 0xc8c6f178, 0x7878f379    ; 0253c: v_dual_mul_f32 v120, v120, v120 :: v_dual_mul_f32 v121, v121, v121
    dd 0xc8c6d168, 0x6868d369    ; 02544: v_dual_mul_f32 v104, v104, v104 :: v_dual_mul_f32 v105, v105, v105
    dd 0xc8c6f57a, 0x7a7af77b    ; 0254c: v_dual_mul_f32 v122, v122, v122 :: v_dual_mul_f32 v123, v123, v123
    dd 0xcf451090, 0x00110090, 0x5e000f5f    ; 02554: v_dual_lshlrev_b32 v95, 16, v17 :: v_dual_lshlrev_b32 v94, 16, v15
    dd 0x36c222ff, 0xffff0000    ; 02560: v_and_b32_e32 v97, 0xffff0000, v17
    dd 0x36c01eff, 0xffff0000    ; 02568: v_and_b32_e32 v96, 0xffff0000, v15
    dd 0x0602ff01    ; 02570: v_add_f32_e32 v1, v1, v127
    dd 0xc9090b81, 0x7f62c564    ; 02574: v_dual_add_f32 v127, v129, v133 :: v_dual_add_f32 v98, v100, v98
    dd 0xcc28405a, 0x1a02b55a    ; 0257c: v_pk_mul_f32 v[90:91], v[90:91], v[90:91]
    dd 0xcc28405c, 0x1a02b95c    ; 02584: v_pk_mul_f32 v[92:93], v[92:93], v[92:93]
    dd 0x06c8d166    ; 0258c: v_add_f32_e32 v100, v102, v104
    dd 0xcc28405e, 0x1a02bd5e    ; 02590: v_pk_mul_f32 v[94:95], v[94:95], v[94:95]
    dd 0xcc284060, 0x1a02c160    ; 02598: v_pk_mul_f32 v[96:97], v[96:97], v[96:97]
    dd 0xc9090101, 0x01670d7f    ; 025a0: v_dual_add_f32 v1, v1, v128 :: v_dual_add_f32 v102, v127, v134
    dd 0x06c4c762    ; 025a8: v_add_f32_e32 v98, v98, v99
    dd 0xcc29405a, 0x1a02b95a    ; 025ac: v_pk_add_f32 v[90:91], v[90:91], v[92:93]
    dd 0x06c6d364    ; 025b4: v_add_f32_e32 v99, v100, v105
    dd 0xcc29405c, 0x1a02c15e    ; 025b8: v_pk_add_f32 v[92:93], v[94:95], v[96:97]
    dd 0xc908037e, 0x015ecd84    ; 025c0: v_dual_add_f32 v1, v126, v1 :: v_dual_add_f32 v94, v132, v102
    dd 0xbf870113    ; 025c8: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xc908c565, 0x5f60c767    ; 025cc: v_dual_add_f32 v95, v101, v98 :: v_dual_add_f32 v96, v103, v99
    dd 0xcf20415a, 0x00000101, 0x01006e61    ; 025d4: v_dual_mov_b32 v97, v90 :: v_dual_add_f32 v1, v1, v110
    dd 0xbf870193    ; 025e0: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x06bcd55e    ; 025e4: v_add_f32_e32 v94, v94, v106
    dd 0x06bee55f    ; 025e8: v_add_f32_e32 v95, v95, v114
    dd 0xbf870214    ; 025ec: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x06c0f560    ; 025f0: v_add_f32_e32 v96, v96, v122
    dd 0x7ec202e9, 0x00000061    ; 025f4: v_mov_b32_dpp v97, v97 dpp8:[0,0,0,0,0,0,0,0]
    dd 0x06020370    ; 025fc: v_add_f32_e32 v1, v112, v1
    dd 0x06bcbd6c    ; 02600: v_add_f32_e32 v94, v108, v94
    dd 0x06bebf74    ; 02604: v_add_f32_e32 v95, v116, v95
    dd 0xbf870214    ; 02608: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xc908c178, 0x6060c280    ; 0260c: v_dual_add_f32 v96, v120, v96 :: v_dual_add_f32 v97, 0, v97
    dd 0x0602df01    ; 02614: v_add_f32_e32 v1, v1, v111
    dd 0xbf870214    ; 02618: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x06bcd75e    ; 0261c: v_add_f32_e32 v94, v94, v107
    dd 0x06bee75f    ; 02620: v_add_f32_e32 v95, v95, v115
    dd 0xbf870214    ; 02624: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xcf108160, 0x007b015b, 0x62000060    ; 02628: v_dual_add_f32 v96, v96, v123 :: v_dual_mov_b32 v98, v91
    dd 0x06c60371    ; 02634: v_add_f32_e32 v99, v113, v1
    dd 0xbf870214    ; 02638: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x06bcbd6d    ; 0263c: v_add_f32_e32 v94, v109, v94
    dd 0x06bebf75    ; 02640: v_add_f32_e32 v95, v117, v95
    dd 0xbf8701c4    ; 02644: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_3) | instid1(VALU_DEP_3)
    dd 0x06c0c179    ; 02648: v_add_f32_e32 v96, v121, v96
    dd 0x7ec402e9, 0x00000062    ; 0264c: v_mov_b32_dpp v98, v98 dpp8:[0,0,0,0,0,0,0,0]
    dd 0xca10015c, 0x0164015d    ; 02654: v_dual_mov_b32 v1, v92 :: v_dual_mov_b32 v100, v93
    dd 0xca10015a, 0x6566015b    ; 0265c: v_dual_mov_b32 v101, v90 :: v_dual_mov_b32 v102, v91
    dd 0x06c2c561    ; 02664: v_add_f32_e32 v97, v97, v98
    dd 0xbf870213    ; 02668: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x7e0202e9, 0x00000001    ; 0266c: v_mov_b32_dpp v1, v1 dpp8:[0,0,0,0,0,0,0,0]
    dd 0x7ec802e9, 0x00000064    ; 02674: v_mov_b32_dpp v100, v100 dpp8:[0,0,0,0,0,0,0,0]
    dd 0xbf870224    ; 0267c: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0x7eca02e9, 0x24924965    ; 02680: v_mov_b32_dpp v101, v101 dpp8:[1,1,1,1,1,1,1,1]
    dd 0x7ecc02e9, 0x24924966    ; 02688: v_mov_b32_dpp v102, v102 dpp8:[1,1,1,1,1,1,1,1]
    dd 0xca08015c, 0x62000280    ; 02690: v_dual_mov_b32 v98, v92 :: v_dual_add_f32 v1, 0, v1
    dd 0x7ece035d    ; 02698: v_mov_b32_e32 v103, v93
    dd 0xbf870194    ; 0269c: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf108161, 0x0065015a, 0x65000061    ; 026a0: v_dual_add_f32 v97, v97, v101 :: v_dual_mov_b32 v101, v90
    dd 0x7ec402e9, 0x24924962    ; 026ac: v_mov_b32_dpp v98, v98 dpp8:[1,1,1,1,1,1,1,1]
    dd 0xbf870214    ; 026b4: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x0602c901    ; 026b8: v_add_f32_e32 v1, v1, v100
    dd 0x7ece02e9, 0x24924967    ; 026bc: v_mov_b32_dpp v103, v103 dpp8:[1,1,1,1,1,1,1,1]
    dd 0xbf870224    ; 026c4: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0x06c2cd61    ; 026c8: v_add_f32_e32 v97, v97, v102
    dd 0x7eca02e9, 0x49249265    ; 026cc: v_mov_b32_dpp v101, v101 dpp8:[2,2,2,2,2,2,2,2]
    dd 0xca08015b, 0x6400c501    ; 026d4: v_dual_mov_b32 v100, v91 :: v_dual_add_f32 v1, v1, v98
    dd 0xcf20815c, 0x0000015d, 0x66000062    ; 026dc: v_dual_mov_b32 v98, v92 :: v_dual_mov_b32 v102, v93
    dd 0xbf870193    ; 026e8: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x06c2cb61    ; 026ec: v_add_f32_e32 v97, v97, v101
    dd 0x7ec802e9, 0x49249264    ; 026f0: v_mov_b32_dpp v100, v100 dpp8:[2,2,2,2,2,2,2,2]
    dd 0xbf870214    ; 026f8: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x0602cf01    ; 026fc: v_add_f32_e32 v1, v1, v103
    dd 0x7ec402e9, 0x49249262    ; 02700: v_mov_b32_dpp v98, v98 dpp8:[2,2,2,2,2,2,2,2]
    dd 0x7ecc02e9, 0x49249266    ; 02708: v_mov_b32_dpp v102, v102 dpp8:[2,2,2,2,2,2,2,2]
    dd 0xbf870194    ; 02710: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf20415a, 0x00000161, 0x61006465    ; 02714: v_dual_mov_b32 v101, v90 :: v_dual_add_f32 v97, v97, v100
    dd 0xca08015b, 0x6400c501    ; 02720: v_dual_mov_b32 v100, v91 :: v_dual_add_f32 v1, v1, v98
    dd 0x7ec4035c    ; 02728: v_mov_b32_e32 v98, v92
    dd 0xbf870223    ; 0272c: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0x7eca02e9, 0x6db6db65    ; 02730: v_mov_b32_dpp v101, v101 dpp8:[3,3,3,3,3,3,3,3]
    dd 0x7ece035d    ; 02738: v_mov_b32_e32 v103, v93
    dd 0x7ec802e9, 0x6db6db64    ; 0273c: v_mov_b32_dpp v100, v100 dpp8:[3,3,3,3,3,3,3,3]
    dd 0x0602cd01    ; 02744: v_add_f32_e32 v1, v1, v102
    dd 0x7ec402e9, 0x6db6db62    ; 02748: v_mov_b32_dpp v98, v98 dpp8:[3,3,3,3,3,3,3,3]
    dd 0x06c2cb61    ; 02750: v_add_f32_e32 v97, v97, v101
    dd 0x7ece02e9, 0x6db6db67    ; 02754: v_mov_b32_dpp v103, v103 dpp8:[3,3,3,3,3,3,3,3]
    dd 0xca10015a, 0x6566015b    ; 0275c: v_dual_mov_b32 v101, v90 :: v_dual_mov_b32 v102, v91
    dd 0xbf870214    ; 02764: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x0602c501    ; 02768: v_add_f32_e32 v1, v1, v98
    dd 0xc910c961, 0x6162015c    ; 0276c: v_dual_add_f32 v97, v97, v100 :: v_dual_mov_b32 v98, v92
    dd 0xbf870213    ; 02774: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x7eca02e9, 0x92492465    ; 02778: v_mov_b32_dpp v101, v101 dpp8:[4,4,4,4,4,4,4,4]
    dd 0x7ecc02e9, 0x92492466    ; 02780: v_mov_b32_dpp v102, v102 dpp8:[4,4,4,4,4,4,4,4]
    dd 0xbf870254    ; 02788: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_4) | instid1(VALU_DEP_4)
    dd 0x0602cf01    ; 0278c: v_add_f32_e32 v1, v1, v103
    dd 0x7ec8035d    ; 02790: v_mov_b32_e32 v100, v93
    dd 0x7ec402e9, 0x92492462    ; 02794: v_mov_b32_dpp v98, v98 dpp8:[4,4,4,4,4,4,4,4]
    dd 0xcf108161, 0x0065015a, 0x65000061    ; 0279c: v_dual_add_f32 v97, v97, v101 :: v_dual_mov_b32 v101, v90
    dd 0x7ece035b    ; 027a8: v_mov_b32_e32 v103, v91
    dd 0x7ec802e9, 0x92492464    ; 027ac: v_mov_b32_dpp v100, v100 dpp8:[4,4,4,4,4,4,4,4]
    dd 0xbf870214    ; 027b4: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x0602c501    ; 027b8: v_add_f32_e32 v1, v1, v98
    dd 0x06c2cd61    ; 027bc: v_add_f32_e32 v97, v97, v102
    dd 0x7eca02e9, 0xb6db6d65    ; 027c0: v_mov_b32_dpp v101, v101 dpp8:[5,5,5,5,5,5,5,5]
    dd 0x7ece02e9, 0xb6db6d67    ; 027c8: v_mov_b32_dpp v103, v103 dpp8:[5,5,5,5,5,5,5,5]
    dd 0xbf870224    ; 027d0: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0xca08015c, 0x6200c901    ; 027d4: v_dual_mov_b32 v98, v92 :: v_dual_add_f32 v1, v1, v100
    dd 0x7ec8035d    ; 027dc: v_mov_b32_e32 v100, v93
    dd 0xcf108161, 0x0065015a, 0x65000061    ; 027e0: v_dual_add_f32 v97, v97, v101 :: v_dual_mov_b32 v101, v90
    dd 0x7eb402e9, 0xffffff5a    ; 027ec: v_mov_b32_dpp v90, v90 dpp8:[7,7,7,7,7,7,7,7]
    dd 0xbf870214    ; 027f4: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x7ec402e9, 0xb6db6d62    ; 027f8: v_mov_b32_dpp v98, v98 dpp8:[5,5,5,5,5,5,5,5]
    dd 0x7ec802e9, 0xb6db6d64    ; 02800: v_mov_b32_dpp v100, v100 dpp8:[5,5,5,5,5,5,5,5]
    dd 0xbf870004    ; 02808: s_delay_alu instid0(VALU_DEP_4)
    dd 0x06c2cf61    ; 0280c: v_add_f32_e32 v97, v97, v103
    dd 0x7eca02e9, 0xdb6db665    ; 02810: v_mov_b32_dpp v101, v101 dpp8:[6,6,6,6,6,6,6,6]
    dd 0x7ecc035b    ; 02818: v_mov_b32_e32 v102, v91
    dd 0x7eb602e9, 0xffffff5b    ; 0281c: v_mov_b32_dpp v91, v91 dpp8:[7,7,7,7,7,7,7,7]
    dd 0xc910c501, 0x0162015c    ; 02824: v_dual_add_f32 v1, v1, v98 :: v_dual_mov_b32 v98, v92
    dd 0x7eb802e9, 0xffffff5c    ; 0282c: v_mov_b32_dpp v92, v92 dpp8:[7,7,7,7,7,7,7,7]
    dd 0xbf870224    ; 02834: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0x7ecc02e9, 0xdb6db666    ; 02838: v_mov_b32_dpp v102, v102 dpp8:[6,6,6,6,6,6,6,6]
    dd 0x06c2cb61    ; 02840: v_add_f32_e32 v97, v97, v101
    dd 0x0602c901    ; 02844: v_add_f32_e32 v1, v1, v100
    dd 0x7ec402e9, 0xdb6db662    ; 02848: v_mov_b32_dpp v98, v98 dpp8:[6,6,6,6,6,6,6,6]
    dd 0x7ec8035d    ; 02850: v_mov_b32_e32 v100, v93
    dd 0x7eba02e9, 0xffffff5d    ; 02854: v_mov_b32_dpp v93, v93 dpp8:[7,7,7,7,7,7,7,7]
    dd 0xcf108161, 0x00660163, 0x65000061    ; 0285c: v_dual_add_f32 v97, v97, v102 :: v_dual_mov_b32 v101, v99
    dd 0xbf870214    ; 02868: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x0602c501    ; 0286c: v_add_f32_e32 v1, v1, v98
    dd 0x7ec802e9, 0xdb6db664    ; 02870: v_mov_b32_dpp v100, v100 dpp8:[6,6,6,6,6,6,6,6]
    dd 0xbf870213    ; 02878: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xcf20415f, 0x00000161, 0x5a005a62    ; 0287c: v_dual_mov_b32 v98, v95 :: v_dual_add_f32 v90, v97, v90
    dd 0x7eca02e9, 0x00000065    ; 02888: v_mov_b32_dpp v101, v101 dpp8:[0,0,0,0,0,0,0,0]
    dd 0xbf870193    ; 02890: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf20415e, 0x00000101, 0x01006461    ; 02894: v_dual_mov_b32 v97, v94 :: v_dual_add_f32 v1, v1, v100
    dd 0x7ec402e9, 0x00000062    ; 028a0: v_mov_b32_dpp v98, v98 dpp8:[0,0,0,0,0,0,0,0]
    dd 0xbf870193    ; 028a8: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xc908b75a, 0x5a5aca80    ; 028ac: v_dual_add_f32 v90, v90, v91 :: v_dual_add_f32 v91, 0, v101
    dd 0x7ec202e9, 0x00000061    ; 028b4: v_mov_b32_dpp v97, v97 dpp8:[0,0,0,0,0,0,0,0]
    dd 0xbf8701a4    ; 028bc: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xc910b901, 0x015c0160    ; 028c0: v_dual_add_f32 v1, v1, v92 :: v_dual_mov_b32 v92, v96
    dd 0x7ec80363    ; 028c8: v_mov_b32_e32 v100, v99
    dd 0xcf10415b, 0x00620080, 0x6100615b    ; 028cc: v_dual_add_f32 v91, v91, v98 :: v_dual_add_f32 v97, 0, v97
    dd 0xbf870213    ; 028d8: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x0602bb01    ; 028dc: v_add_f32_e32 v1, v1, v93
    dd 0x7eb802e9, 0x0000005c    ; 028e0: v_mov_b32_dpp v92, v92 dpp8:[0,0,0,0,0,0,0,0]
    dd 0xbf8701a4    ; 028e8: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0x7ec802e9, 0x24924964    ; 028ec: v_mov_b32_dpp v100, v100 dpp8:[1,1,1,1,1,1,1,1]
    dd 0xca10015f, 0x5d62015e    ; 028f4: v_dual_mov_b32 v93, v95 :: v_dual_mov_b32 v98, v94
    dd 0xc908035a, 0x015ab961    ; 028fc: v_dual_add_f32 v1, v90, v1 :: v_dual_add_f32 v90, v97, v92
    dd 0xbf870193    ; 02904: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x06b6c95b    ; 02908: v_add_f32_e32 v91, v91, v100
    dd 0x7eba02e9, 0x2492495d    ; 0290c: v_mov_b32_dpp v93, v93 dpp8:[1,1,1,1,1,1,1,1]
    dd 0xbf8701b4    ; 02914: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_2) | instid1(VALU_DEP_3)
    dd 0x7ec402e9, 0x24924962    ; 02918: v_mov_b32_dpp v98, v98 dpp8:[1,1,1,1,1,1,1,1]
    dd 0xca100160, 0x5c600163    ; 02920: v_dual_mov_b32 v92, v96 :: v_dual_mov_b32 v97, v99
    dd 0x7ec8035f    ; 02928: v_mov_b32_e32 v100, v95
    dd 0xc908bb5b, 0x5b5ac55a    ; 0292c: v_dual_add_f32 v91, v91, v93 :: v_dual_add_f32 v90, v90, v98
    dd 0xbf870213    ; 02934: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x7eb802e9, 0x2492495c    ; 02938: v_mov_b32_dpp v92, v92 dpp8:[1,1,1,1,1,1,1,1]
    dd 0x7ec202e9, 0x49249261    ; 02940: v_mov_b32_dpp v97, v97 dpp8:[2,2,2,2,2,2,2,2]
    dd 0xbf8701a4    ; 02948: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0x7ec802e9, 0x49249264    ; 0294c: v_mov_b32_dpp v100, v100 dpp8:[2,2,2,2,2,2,2,2]
    dd 0xca10015e, 0x5d620160    ; 02954: v_dual_mov_b32 v93, v94 :: v_dual_mov_b32 v98, v96
    dd 0xc908b95a, 0x5a5ac35b    ; 0295c: v_dual_add_f32 v90, v90, v92 :: v_dual_add_f32 v91, v91, v97
    dd 0x7eb80363    ; 02964: v_mov_b32_e32 v92, v99
    dd 0xbf870213    ; 02968: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x7eba02e9, 0x4924925d    ; 0296c: v_mov_b32_dpp v93, v93 dpp8:[2,2,2,2,2,2,2,2]
    dd 0x7ec402e9, 0x49249262    ; 02974: v_mov_b32_dpp v98, v98 dpp8:[2,2,2,2,2,2,2,2]
    dd 0x7ec2035f    ; 0297c: v_mov_b32_e32 v97, v95
    dd 0x06b6c95b    ; 02980: v_add_f32_e32 v91, v91, v100
    dd 0x7eb802e9, 0x6db6db5c    ; 02984: v_mov_b32_dpp v92, v92 dpp8:[3,3,3,3,3,3,3,3]
    dd 0x06b4bb5a    ; 0298c: v_add_f32_e32 v90, v90, v93
    dd 0x7eba035e    ; 02990: v_mov_b32_e32 v93, v94
    dd 0x7ec202e9, 0x6db6db61    ; 02994: v_mov_b32_dpp v97, v97 dpp8:[3,3,3,3,3,3,3,3]
    dd 0xbf870214    ; 0299c: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xca080160, 0x645ab95b    ; 029a0: v_dual_mov_b32 v100, v96 :: v_dual_add_f32 v91, v91, v92
    dd 0x06b4c55a    ; 029a8: v_add_f32_e32 v90, v90, v98
    dd 0xbf870224    ; 029ac: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0x7eba02e9, 0x6db6db5d    ; 029b0: v_mov_b32_dpp v93, v93 dpp8:[3,3,3,3,3,3,3,3]
    dd 0x7eb80363    ; 029b8: v_mov_b32_e32 v92, v99
    dd 0x7ec802e9, 0x6db6db64    ; 029bc: v_mov_b32_dpp v100, v100 dpp8:[3,3,3,3,3,3,3,3]
    dd 0x06b6c35b    ; 029c4: v_add_f32_e32 v91, v91, v97
    dd 0xbf870214    ; 029c8: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xca08015f, 0x615abb5a    ; 029cc: v_dual_mov_b32 v97, v95 :: v_dual_add_f32 v90, v90, v93
    dd 0x7eb802e9, 0x9249245c    ; 029d4: v_mov_b32_dpp v92, v92 dpp8:[4,4,4,4,4,4,4,4]
    dd 0xca10015e, 0x5d620160    ; 029dc: v_dual_mov_b32 v93, v94 :: v_dual_mov_b32 v98, v96
    dd 0xbf870213    ; 029e4: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x7ec202e9, 0x92492461    ; 029e8: v_mov_b32_dpp v97, v97 dpp8:[4,4,4,4,4,4,4,4]
    dd 0x06b4c95a    ; 029f0: v_add_f32_e32 v90, v90, v100
    dd 0xbf870214    ; 029f4: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x06b6b95b    ; 029f8: v_add_f32_e32 v91, v91, v92
    dd 0x7eba02e9, 0x9249245d    ; 029fc: v_mov_b32_dpp v93, v93 dpp8:[4,4,4,4,4,4,4,4]
    dd 0x7ec402e9, 0x92492462    ; 02a04: v_mov_b32_dpp v98, v98 dpp8:[4,4,4,4,4,4,4,4]
    dd 0xcf208163, 0x0000015f, 0x6400005c    ; 02a0c: v_dual_mov_b32 v92, v99 :: v_dual_mov_b32 v100, v95
    dd 0xbf870214    ; 02a18: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x06b6c35b    ; 02a1c: v_add_f32_e32 v91, v91, v97
    dd 0x06b4bb5a    ; 02a20: v_add_f32_e32 v90, v90, v93
    dd 0x7eba035e    ; 02a24: v_mov_b32_e32 v93, v94
    dd 0xbf870004    ; 02a28: s_delay_alu instid0(VALU_DEP_4)
    dd 0x7eb802e9, 0xb6db6d5c    ; 02a2c: v_mov_b32_dpp v92, v92 dpp8:[5,5,5,5,5,5,5,5]
    dd 0x7ec802e9, 0xb6db6d64    ; 02a34: v_mov_b32_dpp v100, v100 dpp8:[5,5,5,5,5,5,5,5]
    dd 0xbf88ef9f    ; 02a3c: s_wait_alu depctr_va_vdst(14)
    dd 0xdb7c1420, 0x0000527c    ; 02a40: ds_store_b128 v124, v[82:85] offset:5152
    dd 0xbf88ff83    ; 02a48: s_wait_alu depctr_vm_vsrc(0)
    dd 0x06a4c55a    ; 02a4c: v_add_f32_e32 v82, v90, v98
    dd 0x7eba02e9, 0xb6db6d5d    ; 02a50: v_mov_b32_dpp v93, v93 dpp8:[5,5,5,5,5,5,5,5]
    dd 0x06a6b95b    ; 02a58: v_add_f32_e32 v83, v91, v92
    dd 0xdb7c1220, 0x00004e7c    ; 02a5c: ds_store_b128 v124, v[78:81] offset:4640
    dd 0xdb7c1020, 0x00004a7c    ; 02a64: ds_store_b128 v124, v[74:77] offset:4128
    dd 0xdb7c1020, 0x0000567d    ; 02a6c: ds_store_b128 v125, v[86:89] offset:4128
    dd 0xbf88ff87    ; 02a74: s_wait_alu depctr_vm_vsrc(1)
    dd 0xc908bb52, 0x4a4ac953    ; 02a78: v_dual_add_f32 v74, v82, v93 :: v_dual_add_f32 v75, v83, v100
    dd 0x7e980360    ; 02a80: v_mov_b32_e32 v76, v96
    dd 0xbf044447    ; 02a84: s_cmp_lt_i32 s71, s68
    dd 0x7e9a0363    ; 02a88: v_mov_b32_e32 v77, v99
    dd 0x7ec602e9, 0xffffff63    ; 02a8c: v_mov_b32_dpp v99, v99 dpp8:[7,7,7,7,7,7,7,7]
    dd 0x982d80c1    ; 02a94: s_cselect_b32 s45, -1, 0
    dd 0x7e9802e9, 0xb6db6d4c    ; 02a98: v_mov_b32_dpp v76, v76 dpp8:[5,5,5,5,5,5,5,5]
    dd 0x7e9c035f    ; 02aa0: v_mov_b32_e32 v78, v95
    dd 0x7ebe02e9, 0xffffff5f    ; 02aa4: v_mov_b32_dpp v95, v95 dpp8:[7,7,7,7,7,7,7,7]
    dd 0x7e9a02e9, 0xdb6db64d    ; 02aac: v_mov_b32_dpp v77, v77 dpp8:[6,6,6,6,6,6,6,6]
    dd 0x84118111    ; 02ab4: s_lshl_b32 s17, s17, 1
    dd 0x0694994a    ; 02ab8: v_add_f32_e32 v74, v74, v76
    dd 0x7e9c02e9, 0xdb6db64e    ; 02abc: v_mov_b32_dpp v78, v78 dpp8:[6,6,6,6,6,6,6,6]
    dd 0x7e98035e    ; 02ac4: v_mov_b32_e32 v76, v94
    dd 0x7ebc02e9, 0xffffff5e    ; 02ac8: v_mov_b32_dpp v94, v94 dpp8:[7,7,7,7,7,7,7,7]
    dd 0x06969b4b    ; 02ad0: v_add_f32_e32 v75, v75, v77
    dd 0xbf034447    ; 02ad4: s_cmp_ge_i32 s71, s68
    dd 0x7e9a0360    ; 02ad8: v_mov_b32_e32 v77, v96
    dd 0x7ec002e9, 0xffffff60    ; 02adc: v_mov_b32_dpp v96, v96 dpp8:[7,7,7,7,7,7,7,7]
    dd 0x7e9802e9, 0xdb6db64c    ; 02ae4: v_mov_b32_dpp v76, v76 dpp8:[6,6,6,6,6,6,6,6]
    dd 0x06969d4b    ; 02aec: v_add_f32_e32 v75, v75, v78
    dd 0xbf870114    ; 02af0: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x7e9a02e9, 0xdb6db64d    ; 02af4: v_mov_b32_dpp v77, v77 dpp8:[6,6,6,6,6,6,6,6]
    dd 0xc908994a, 0x4a4ac74b    ; 02afc: v_dual_add_f32 v74, v74, v76 :: v_dual_add_f32 v75, v75, v99
    dd 0xbf870091    ; 02b04: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xc9089b4a, 0x4a4abf4b    ; 02b08: v_dual_add_f32 v74, v74, v77 :: v_dual_add_f32 v75, v75, v95
    dd 0x0694bd4a    ; 02b10: v_add_f32_e32 v74, v74, v94
    dd 0xbf870091    ; 02b14: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x0694c14a    ; 02b18: v_add_f32_e32 v74, v74, v96
    dd 0x0694954b    ; 02b1c: v_add_f32_e32 v74, v75, v74
    dd 0xbf880f9f    ; 02b20: s_wait_alu depctr_va_vdst(0)
    dd 0xbfa2000d    ; 02b24: s_cbranch_scc1 13
    dd 0xcc08404b, 0x1a028546    ; 02b28: v_pk_min_i16 v75, v70, v66
    dd 0xbf870091    ; 02b30: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcc31404b, 0x1cea7d4b    ; 02b34: v_pk_min3_i16 v75, v75, v62, v58
    dd 0x7c7496ff, 0xffff8000    ; 02b3c: v_cmp_eq_u16_e32 vcc_lo, 0x8000, v75.l
    dd 0xbf870002    ; 02b44: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd43a1002, 0x020296ff, 0xffff8000    ; 02b48: v_cmp_eq_u16_e64 s2, 0x8000, v75.h op_sel:[0,1,0]
    dd 0x8c6a026a    ; 02b54: s_or_b32 vcc_lo, vcc_lo, s2
    dd 0xbfa4153a    ; 02b58: s_cbranch_vccnz 5434
    dd 0x8b027e2d    ; 02b5c: s_and_b32 s2, s45, exec_lo
    dd 0xbfa10025    ; 02b60: s_cbranch_scc0 37
    dd 0xbe98000c    ; 02b64: s_mov_b32 s24, s12
    dd 0xbe9c000e    ; 02b68: s_mov_b32 s28, s14
    dd 0xbea40010    ; 02b6c: s_mov_b32 s36, s16
    dd 0xbe9b0080    ; 02b70: s_mov_b32 s27, 0
    dd 0xbe9a00ff, 0x00ffffff    ; 02b74: s_mov_b32 s26, 0xffffff
    dd 0xbe9f001b    ; 02b7c: s_mov_b32 s31, s27
    dd 0xbe9e001a    ; 02b80: s_mov_b32 s30, s26
    dd 0xbea6001a    ; 02b84: s_mov_b32 s38, s26
    dd 0xbea7001b    ; 02b88: s_mov_b32 s39, s27
    dd 0xbeaa001a    ; 02b8c: s_mov_b32 s42, s26
    dd 0xbeab001b    ; 02b90: s_mov_b32 s43, s27
    dd 0xbec800ff, 0x80008000    ; 02b94: s_mov_b32 s72, 0x80008000
    dd 0xbf88ff83    ; 02b9c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a970411    ; 02ba0: v_add_nc_u32_e32 v75, s17, v130
    dd 0xbec90048    ; 02ba4: s_mov_b32 s73, s72
    dd 0xbeca0048    ; 02ba8: s_mov_b32 s74, s72
    dd 0xbecb0048    ; 02bac: s_mov_b32 s75, s72
    dd 0x8ca8fe12, 0x00000000, 0xfe000000    ; 02bb0: s_or_b64 s[40:41], s[18:19], 0xfe00000000000000
    dd 0x7e9c3a4a    ; 02bbc: v_mov_b64_e32 v[78:79], s[74:75]
    dd 0x7e983a48    ; 02bc0: v_mov_b64_e32 v[76:77], s[72:73]
    dd 0xbf880f9f    ; 02bc4: s_wait_alu depctr_va_vdst(0)
    dd 0xc407407c, 0x408c304c, 0x0000004b    ; 02bc8: buffer_store_b128 v[76:79], v75, s[24:27], null offen scope:SCOPE_SYS
    dd 0xc407407c, 0x408c384c, 0x0000004b    ; 02bd4: buffer_store_b128 v[76:79], v75, s[28:31], null offen scope:SCOPE_SYS
    dd 0xc407407c, 0x408c484c, 0x0000004b    ; 02be0: buffer_store_b128 v[76:79], v75, s[36:39], null offen scope:SCOPE_SYS
    dd 0xc407407c, 0x408c504c, 0x0000004b    ; 02bec: buffer_store_b128 v[76:79], v75, s[40:43], null offen scope:SCOPE_SYS
    dd 0xbfc50000    ; 02bf8: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 02bfc: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e960280    ; 02c00: v_mov_b32_e32 v75, 0
    dd 0xcc3d104c, 0x1a01e546    ; 02c04: v_fma_mix_f32_bf16 v76, v70, 1.0, 0 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1846, 0x1a01e546    ; 02c0c: v_fma_mix_f32_bf16 v70, v70, 1.0, 0 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0x30be6c90    ; 02c14: v_lshlrev_b32_e32 v95, 16, v54
    dd 0x30bc5490    ; 02c18: v_lshlrev_b32_e32 v94, 16, v42
    dd 0x30c26490    ; 02c1c: v_lshlrev_b32_e32 v97, 16, v50
    dd 0x30c05c90    ; 02c20: v_lshlrev_b32_e32 v96, 16, v46
    dd 0x36c66cff, 0xffff0000    ; 02c24: v_and_b32_e32 v99, 0xffff0000, v54
    dd 0x36c454ff, 0xffff0000    ; 02c2c: v_and_b32_e32 v98, 0xffff0000, v42
    dd 0x36ca64ff, 0xffff0000    ; 02c34: v_and_b32_e32 v101, 0xffff0000, v50
    dd 0x36c85cff, 0xffff0000    ; 02c3c: v_and_b32_e32 v100, 0xffff0000, v46
    dd 0xcc3d102a, 0x1a01e547    ; 02c44: v_fma_mix_f32_bf16 v42, v71, 1.0, 0 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d182e, 0x1a01e547    ; 02c4c: v_fma_mix_f32_bf16 v46, v71, 1.0, 0 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0x30ce6e90    ; 02c54: v_lshlrev_b32_e32 v103, 16, v55
    dd 0x30cc5690    ; 02c58: v_lshlrev_b32_e32 v102, 16, v43
    dd 0x30d26690    ; 02c5c: v_lshlrev_b32_e32 v105, 16, v51
    dd 0x30d05e90    ; 02c60: v_lshlrev_b32_e32 v104, 16, v47
    dd 0x36d66eff, 0xffff0000    ; 02c64: v_and_b32_e32 v107, 0xffff0000, v55
    dd 0x36d456ff, 0xffff0000    ; 02c6c: v_and_b32_e32 v106, 0xffff0000, v43
    dd 0x36da66ff, 0xffff0000    ; 02c74: v_and_b32_e32 v109, 0xffff0000, v51
    dd 0x36d85eff, 0xffff0000    ; 02c7c: v_and_b32_e32 v108, 0xffff0000, v47
    dd 0xcc3d102b, 0x1a01e548    ; 02c84: v_fma_mix_f32_bf16 v43, v72, 1.0, 0 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d182f, 0x1a01e548    ; 02c8c: v_fma_mix_f32_bf16 v47, v72, 1.0, 0 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0x30de7090    ; 02c94: v_lshlrev_b32_e32 v111, 16, v56
    dd 0x30dc5890    ; 02c98: v_lshlrev_b32_e32 v110, 16, v44
    dd 0x30e26890    ; 02c9c: v_lshlrev_b32_e32 v113, 16, v52
    dd 0x30e06090    ; 02ca0: v_lshlrev_b32_e32 v112, 16, v48
    dd 0x36e670ff, 0xffff0000    ; 02ca4: v_and_b32_e32 v115, 0xffff0000, v56
    dd 0x36e458ff, 0xffff0000    ; 02cac: v_and_b32_e32 v114, 0xffff0000, v44
    dd 0x36ea68ff, 0xffff0000    ; 02cb4: v_and_b32_e32 v117, 0xffff0000, v52
    dd 0x36e860ff, 0xffff0000    ; 02cbc: v_and_b32_e32 v116, 0xffff0000, v48
    dd 0xcc3d102c, 0x1a01e549    ; 02cc4: v_fma_mix_f32_bf16 v44, v73, 1.0, 0 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1830, 0x1a01e549    ; 02ccc: v_fma_mix_f32_bf16 v48, v73, 1.0, 0 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0x30f27290    ; 02cd4: v_lshlrev_b32_e32 v121, 16, v57
    dd 0x30f05a90    ; 02cd8: v_lshlrev_b32_e32 v120, 16, v45
    dd 0x30f66a90    ; 02cdc: v_lshlrev_b32_e32 v123, 16, v53
    dd 0x30f46290    ; 02ce0: v_lshlrev_b32_e32 v122, 16, v49
    dd 0x36fe72ff, 0xffff0000    ; 02ce4: v_and_b32_e32 v127, 0xffff0000, v57
    dd 0x36fc5aff, 0xffff0000    ; 02cec: v_and_b32_e32 v126, 0xffff0000, v45
    dd 0x37026aff, 0xffff0000    ; 02cf4: v_and_b32_e32 v129, 0xffff0000, v53
    dd 0x370062ff, 0xffff0000    ; 02cfc: v_and_b32_e32 v128, 0xffff0000, v49
    dd 0xcc3d102d, 0x1d31e542    ; 02d04: v_fma_mix_f32_bf16 v45, v66, 1.0, v76 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1831, 0x1d19e542    ; 02d0c: v_fma_mix_f32_bf16 v49, v66, 1.0, v70 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d102a, 0x1ca9e543    ; 02d14: v_fma_mix_f32_bf16 v42, v67, 1.0, v42 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d182e, 0x1cb9e543    ; 02d1c: v_fma_mix_f32_bf16 v46, v67, 1.0, v46 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d102b, 0x1cade544    ; 02d24: v_fma_mix_f32_bf16 v43, v68, 1.0, v43 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d182f, 0x1cbde544    ; 02d2c: v_fma_mix_f32_bf16 v47, v68, 1.0, v47 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d102c, 0x1cb1e545    ; 02d34: v_fma_mix_f32_bf16 v44, v69, 1.0, v44 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1830, 0x1cc1e545    ; 02d3c: v_fma_mix_f32_bf16 v48, v69, 1.0, v48 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d102d, 0x1cb5e53e    ; 02d44: v_fma_mix_f32_bf16 v45, v62, 1.0, v45 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1831, 0x1cc5e53e    ; 02d4c: v_fma_mix_f32_bf16 v49, v62, 1.0, v49 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d102a, 0x1ca9e53f    ; 02d54: v_fma_mix_f32_bf16 v42, v63, 1.0, v42 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d182e, 0x1cb9e53f    ; 02d5c: v_fma_mix_f32_bf16 v46, v63, 1.0, v46 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d102b, 0x1cade540    ; 02d64: v_fma_mix_f32_bf16 v43, v64, 1.0, v43 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d182f, 0x1cbde540    ; 02d6c: v_fma_mix_f32_bf16 v47, v64, 1.0, v47 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d102c, 0x1cb1e541    ; 02d74: v_fma_mix_f32_bf16 v44, v65, 1.0, v44 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1830, 0x1cc1e541    ; 02d7c: v_fma_mix_f32_bf16 v48, v65, 1.0, v48 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d102d, 0x1cb5e53a    ; 02d84: v_fma_mix_f32_bf16 v45, v58, 1.0, v45 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1831, 0x1cc5e53a    ; 02d8c: v_fma_mix_f32_bf16 v49, v58, 1.0, v49 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d102a, 0x1ca9e53b    ; 02d94: v_fma_mix_f32_bf16 v42, v59, 1.0, v42 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d182e, 0x1cb9e53b    ; 02d9c: v_fma_mix_f32_bf16 v46, v59, 1.0, v46 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d102b, 0x1cade53c    ; 02da4: v_fma_mix_f32_bf16 v43, v60, 1.0, v43 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d182f, 0x1cbde53c    ; 02dac: v_fma_mix_f32_bf16 v47, v60, 1.0, v47 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d102c, 0x1cb1e53d    ; 02db4: v_fma_mix_f32_bf16 v44, v61, 1.0, v44 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1830, 0x1cc1e53d    ; 02dbc: v_fma_mix_f32_bf16 v48, v61, 1.0, v48 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xd76d0032, 0x0202632d    ; 02dc4: v_cvt_pk_bf16_f32 v50, v45, v49
    dd 0xd76d0033, 0x02025d2a    ; 02dcc: v_cvt_pk_bf16_f32 v51, v42, v46
    dd 0xd76d0034, 0x02025f2b    ; 02dd4: v_cvt_pk_bf16_f32 v52, v43, v47
    dd 0xaa9aff22, 0x00000060    ; 02ddc: s_mul_u64 s[26:27], s[34:35], 0x60
    dd 0xd76d0035, 0x0202612c    ; 02de4: v_cvt_pk_bf16_f32 v53, v44, v48
    dd 0x8b6a7e2d    ; 02dec: s_and_b32 vcc_lo, s45, exec_lo
    dd 0xaabcff22, 0x00002800    ; 02df0: s_mul_u64 s[60:61], s[34:35], 0x2800
    dd 0xa99a1a06    ; 02df8: s_add_nc_u64 s[26:27], s[6:7], s[26:27]
    dd 0xbf880f9f    ; 02dfc: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850005    ; 02e00: s_clause 0x5
    dd 0xee05c01a, 0x0000002a, 0x0000004b    ; 02e04: global_load_b128 v[42:45], v75, s[26:27]
    dd 0xee05c01a, 0x0000002e, 0x0000104b    ; 02e10: global_load_b128 v[46:49], v75, s[26:27] offset:16
    dd 0xee05c01a, 0x0000003a, 0x0000304b    ; 02e1c: global_load_b128 v[58:61], v75, s[26:27] offset:48
    dd 0xee05c01a, 0x0000004e, 0x0000204b    ; 02e28: global_load_b128 v[78:81], v75, s[26:27] offset:32
    dd 0xee05c01a, 0x0000005a, 0x0000504b    ; 02e34: global_load_b128 v[90:93], v75, s[26:27] offset:80
    dd 0xee05c01a, 0x00000052, 0x0000404b    ; 02e40: global_load_b128 v[82:85], v75, s[26:27] offset:64
    dd 0xbfc00004    ; 02e4c: s_wait_loadcnt 0x4
    dd 0xbfc50000    ; 02e50: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 02e54: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcc3d004b, 0x8a025d32    ; 02e58: v_fma_mix_f32_bf16 v75, v50, v46, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d0899, 0x8a025d32    ; 02e60: v_fma_mix_f32_bf16 v153, v50, v46, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d00a4, 0x8a025f32    ; 02e68: v_fma_mix_f32_bf16 v164, v50, v47, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d08a5, 0x8a025f32    ; 02e70: v_fma_mix_f32_bf16 v165, v50, v47, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d00a6, 0x8a026132    ; 02e78: v_fma_mix_f32_bf16 v166, v50, v48, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d08a7, 0x8a026132    ; 02e80: v_fma_mix_f32_bf16 v167, v50, v48, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d00a8, 0x8a026332    ; 02e88: v_fma_mix_f32_bf16 v168, v50, v49, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d08a9, 0x8a026332    ; 02e90: v_fma_mix_f32_bf16 v169, v50, v49, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d00aa, 0x8a025d33    ; 02e98: v_fma_mix_f32_bf16 v170, v51, v46, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d08ab, 0x8a025d33    ; 02ea0: v_fma_mix_f32_bf16 v171, v51, v46, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d00ac, 0x8a025f33    ; 02ea8: v_fma_mix_f32_bf16 v172, v51, v47, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d08ad, 0x8a025f33    ; 02eb0: v_fma_mix_f32_bf16 v173, v51, v47, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d00ae, 0x8a026133    ; 02eb8: v_fma_mix_f32_bf16 v174, v51, v48, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d08af, 0x8a026133    ; 02ec0: v_fma_mix_f32_bf16 v175, v51, v48, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d00b0, 0x8a026333    ; 02ec8: v_fma_mix_f32_bf16 v176, v51, v49, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d08b1, 0x8a026333    ; 02ed0: v_fma_mix_f32_bf16 v177, v51, v49, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d00b2, 0x8a025d34    ; 02ed8: v_fma_mix_f32_bf16 v178, v52, v46, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d08b3, 0x8a025d34    ; 02ee0: v_fma_mix_f32_bf16 v179, v52, v46, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d00b4, 0x8a025f34    ; 02ee8: v_fma_mix_f32_bf16 v180, v52, v47, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d08b5, 0x8a025f34    ; 02ef0: v_fma_mix_f32_bf16 v181, v52, v47, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d00b6, 0x8a026134    ; 02ef8: v_fma_mix_f32_bf16 v182, v52, v48, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d08b7, 0x8a026134    ; 02f00: v_fma_mix_f32_bf16 v183, v52, v48, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d00b8, 0x8a026334    ; 02f08: v_fma_mix_f32_bf16 v184, v52, v49, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d08b9, 0x8a026334    ; 02f10: v_fma_mix_f32_bf16 v185, v52, v49, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d00ba, 0x8a025d35    ; 02f18: v_fma_mix_f32_bf16 v186, v53, v46, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d08bb, 0x8a025d35    ; 02f20: v_fma_mix_f32_bf16 v187, v53, v46, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d00bc, 0x8a025f35    ; 02f28: v_fma_mix_f32_bf16 v188, v53, v47, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d08bd, 0x8a025f35    ; 02f30: v_fma_mix_f32_bf16 v189, v53, v47, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d00be, 0x8a026135    ; 02f38: v_fma_mix_f32_bf16 v190, v53, v48, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d08bf, 0x8a026135    ; 02f40: v_fma_mix_f32_bf16 v191, v53, v48, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d00c0, 0x8a026335    ; 02f48: v_fma_mix_f32_bf16 v192, v53, v49, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d08c1, 0x8a026335    ; 02f50: v_fma_mix_f32_bf16 v193, v53, v49, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xbfc00000    ; 02f58: s_wait_loadcnt 0x0
    dd 0xca10015a, 0x2f2e0152    ; 02f5c: v_dual_mov_b32 v47, v90 :: v_dual_mov_b32 v46, v82
    dd 0xca10014e, 0x3030013a    ; 02f64: v_dual_mov_b32 v48, v78 :: v_dual_mov_b32 v49, v58
    dd 0xcf208153, 0x0000014f, 0x3a00005a    ; 02f6c: v_dual_mov_b32 v90, v83 :: v_dual_mov_b32 v58, v79
    dd 0xbf870223    ; 02f78: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0xcc284032, 0x1a02c12e    ; 02f7c: v_pk_mul_f32 v[50:51], v[46:47], v[96:97]
    dd 0xcc284034, 0x1a02c92e    ; 02f84: v_pk_mul_f32 v[52:53], v[46:47], v[100:101]
    dd 0xcc284036, 0x1a02bd30    ; 02f8c: v_pk_mul_f32 v[54:55], v[48:49], v[94:95]
    dd 0xbf870004    ; 02f94: s_delay_alu instid0(VALU_DEP_4)
    dd 0xcc284038, 0x1a02c15a    ; 02f98: v_pk_mul_f32 v[56:57], v[90:91], v[96:97]
    dd 0xcc28403e, 0x1a02bd3a    ; 02fa0: v_pk_mul_f32 v[62:63], v[58:59], v[94:95]
    dd 0xcc284040, 0x1a02c530    ; 02fa8: v_pk_mul_f32 v[64:65], v[48:49], v[98:99]
    dd 0xcc284042, 0x1a02c95a    ; 02fb0: v_pk_mul_f32 v[66:67], v[90:91], v[100:101]
    dd 0xcc284044, 0x1a02c53a    ; 02fb8: v_pk_mul_f32 v[68:69], v[58:59], v[98:99]
    dd 0xcc284046, 0x1a02d12e    ; 02fc0: v_pk_mul_f32 v[70:71], v[46:47], v[104:105]
    dd 0xcc284048, 0x1a02cd30    ; 02fc8: v_pk_mul_f32 v[72:73], v[48:49], v[102:103]
    dd 0xcc28404c, 0x1a02d15a    ; 02fd0: v_pk_mul_f32 v[76:77], v[90:91], v[104:105]
    dd 0xcc28404e, 0x1a02cd3a    ; 02fd8: v_pk_mul_f32 v[78:79], v[58:59], v[102:103]
    dd 0xcc284052, 0x1a02d92e    ; 02fe0: v_pk_mul_f32 v[82:83], v[46:47], v[108:109]
    dd 0xcc284056, 0x1a02d530    ; 02fe8: v_pk_mul_f32 v[86:87], v[48:49], v[106:107]
    dd 0xcc284058, 0x1a02d95a    ; 02ff0: v_pk_mul_f32 v[88:89], v[90:91], v[108:109]
    dd 0xcc284084, 0x1a02d53a    ; 02ff8: v_pk_mul_f32 v[132:133], v[58:59], v[106:107]
    dd 0xcc284086, 0x1a02e12e    ; 03000: v_pk_mul_f32 v[134:135], v[46:47], v[112:113]
    dd 0xcc284088, 0x1a02dd30    ; 03008: v_pk_mul_f32 v[136:137], v[48:49], v[110:111]
    dd 0xcc28408a, 0x1a02e15a    ; 03010: v_pk_mul_f32 v[138:139], v[90:91], v[112:113]
    dd 0xcc28408c, 0x1a02dd3a    ; 03018: v_pk_mul_f32 v[140:141], v[58:59], v[110:111]
    dd 0xcc28408e, 0x1a02e92e    ; 03020: v_pk_mul_f32 v[142:143], v[46:47], v[116:117]
    dd 0xcc284090, 0x1a02e530    ; 03028: v_pk_mul_f32 v[144:145], v[48:49], v[114:115]
    dd 0xcc284092, 0x1a02e95a    ; 03030: v_pk_mul_f32 v[146:147], v[90:91], v[116:117]
    dd 0xcc284094, 0x1a02e53a    ; 03038: v_pk_mul_f32 v[148:149], v[58:59], v[114:115]
    dd 0xcc284096, 0x1a02f52e    ; 03040: v_pk_mul_f32 v[150:151], v[46:47], v[122:123]
    dd 0xcc28409a, 0x1a02f130    ; 03048: v_pk_mul_f32 v[154:155], v[48:49], v[120:121]
    dd 0xcc28409c, 0x1a02f55a    ; 03050: v_pk_mul_f32 v[156:157], v[90:91], v[122:123]
    dd 0xcc28409e, 0x1a02f13a    ; 03058: v_pk_mul_f32 v[158:159], v[58:59], v[120:121]
    dd 0xcc2840a0, 0x1a03012e    ; 03060: v_pk_mul_f32 v[160:161], v[46:47], v[128:129]
    dd 0xcc2840a2, 0x1a02fd30    ; 03068: v_pk_mul_f32 v[162:163], v[48:49], v[126:127]
    dd 0xcc28405a, 0x1a03015a    ; 03070: v_pk_mul_f32 v[90:91], v[90:91], v[128:129]
    dd 0xcc28403a, 0x1a02fd3a    ; 03078: v_pk_mul_f32 v[58:59], v[58:59], v[126:127]
    dd 0x065c6f36    ; 03080: v_add_f32_e32 v46, v54, v55
    dd 0xc9087f3e, 0x2f308340    ; 03084: v_dual_add_f32 v47, v62, v63 :: v_dual_add_f32 v48, v64, v65
    dd 0x06628b44    ; 0308c: v_add_f32_e32 v49, v68, v69
    dd 0xbf870193    ; 03090: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf104148, 0x0049012e, 0x2e003236    ; 03094: v_dual_add_f32 v54, v72, v73 :: v_dual_add_f32 v46, v46, v50
    dd 0x065e712f    ; 030a0: v_add_f32_e32 v47, v47, v56
    dd 0xbf870193    ; 030a4: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xc9086930, 0x30308531    ; 030a8: v_dual_add_f32 v48, v48, v52 :: v_dual_add_f32 v49, v49, v66
    dd 0x06648d36    ; 030b0: v_add_f32_e32 v50, v54, v70
    dd 0xbf870193    ; 030b4: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xc908672e, 0x2e2e732f    ; 030b8: v_dual_add_f32 v46, v46, v51 :: v_dual_add_f32 v47, v47, v57
    dd 0xc9086b30, 0x30308731    ; 030c0: v_dual_add_f32 v48, v48, v53 :: v_dual_add_f32 v49, v49, v67
    dd 0xbf870193    ; 030c8: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x06648f32    ; 030cc: v_add_f32_e32 v50, v50, v71
    dd 0xc908972e, 0x2e2f492f    ; 030d0: v_dual_add_f32 v46, v46, v75 :: v_dual_add_f32 v47, v47, v164
    dd 0xbf870193    ; 030d8: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x06613330    ; 030dc: v_add_f32_e32 v48, v48, v153
    dd 0xcf104131, 0x00a50132, 0x3500aa31    ; 030e0: v_dual_add_f32 v49, v49, v165 :: v_dual_add_f32 v53, v50, v170
    dd 0x06649f4e    ; 030ec: v_add_f32_e32 v50, v78, v79
    dd 0x0666af56    ; 030f0: v_add_f32_e32 v51, v86, v87
    dd 0xbf870214    ; 030f4: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd76d0030, 0x0202612e    ; 030f8: v_cvt_pk_bf16_f32 v48, v46, v48
    dd 0xd76d0034, 0x0202632f    ; 03100: v_cvt_pk_bf16_f32 v52, v47, v49
    dd 0xbf870004    ; 03108: s_delay_alu instid0(VALU_DEP_4)
    dd 0xc9090b84, 0x31329932    ; 0310c: v_dual_add_f32 v49, v132, v133 :: v_dual_add_f32 v50, v50, v76
    dd 0xbe8200ff, 0xffff0000    ; 03114: s_mov_b32 s2, 0xffff0000
    dd 0xbf870483    ; 0311c: s_delay_alu instid0(VALU_DEP_3) | instid1(SALU_CYCLE_1)
    dd 0xcf112133, 0x00520002, 0x40403033    ; 03120: v_dual_add_f32 v51, v51, v82 :: v_dual_bitop2_b32 v64, s2, v48 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 0312c: s_mov_b32 s2, 0xffff0000
    dd 0xbf8701a9    ; 03134: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xcf452090, 0x00340002, 0x4140342f    ; 03138: v_dual_lshlrev_b32 v47, 16, v52 :: v_dual_bitop2_b32 v65, s2, v52 bitop3:0x40
    dd 0xcf444090, 0x00300132, 0x38004d2e    ; 03144: v_dual_lshlrev_b32 v46, 16, v48 :: v_dual_add_f32 v56, v50, v77
    dd 0x0672a733    ; 03150: v_add_f32_e32 v57, v51, v83
    dd 0xbf870223    ; 03154: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0xcc284032, 0x1a02812a    ; 03158: v_pk_mul_f32 v[50:51], v[42:43], v[64:65]
    dd 0x0662b131    ; 03160: v_add_f32_e32 v49, v49, v88
    dd 0xcc284036, 0x1a025d2a    ; 03164: v_pk_mul_f32 v[54:55], v[42:43], v[46:47]
    dd 0xbf870194    ; 0316c: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xc9095938, 0x38395739    ; 03170: v_dual_add_f32 v56, v56, v172 :: v_dual_add_f32 v57, v57, v171
    dd 0xc9086732, 0x4b32b331    ; 03178: v_dual_add_f32 v75, v50, v51 :: v_dual_add_f32 v50, v49, v89
    dd 0xbf870193    ; 03180: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf104136, 0x00370188, 0x33008999    ; 03184: v_dual_add_f32 v153, v54, v55 :: v_dual_add_f32 v51, v136, v137
    dd 0xd76d0031, 0x02027335    ; 03190: v_cvt_pk_bf16_f32 v49, v53, v57
    dd 0x066d1b8c    ; 03198: v_add_f32_e32 v54, v140, v141
    dd 0xbf870214    ; 0319c: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x06655b32    ; 031a0: v_add_f32_e32 v50, v50, v173
    dd 0xcf104190, 0x00910133, 0x33008637    ; 031a4: v_dual_add_f32 v55, v144, v145 :: v_dual_add_f32 v51, v51, v134
    dd 0xbe8200ff, 0xffff0000    ; 031b0: s_mov_b32 s2, 0xffff0000
    dd 0xbf870199    ; 031b8: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf452090, 0x00310002, 0x44403142    ; 031bc: v_dual_lshlrev_b32 v66, 16, v49 :: v_dual_bitop2_b32 v68, s2, v49 bitop3:0x40
    dd 0xd76d0035, 0x02026538    ; 031c8: v_cvt_pk_bf16_f32 v53, v56, v50
    dd 0xbf870003    ; 031d0: s_delay_alu instid0(VALU_DEP_3)
    dd 0xc9091536, 0x32330f33    ; 031d4: v_dual_add_f32 v50, v54, v138 :: v_dual_add_f32 v51, v51, v135
    dd 0xcf104137, 0x008e0194, 0x38009536    ; 031dc: v_dual_add_f32 v54, v55, v142 :: v_dual_add_f32 v56, v148, v149
    dd 0xbe8200ff, 0xffff0000    ; 031e8: s_mov_b32 s2, 0xffff0000
    dd 0xbf870483    ; 031f0: s_delay_alu instid0(VALU_DEP_3) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x00350002, 0x45403543    ; 031f4: v_dual_lshlrev_b32 v67, 16, v53 :: v_dual_bitop2_b32 v69, s2, v53 bitop3:0x40
    dd 0xbf870193    ; 03200: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xc9096533, 0x393f1732    ; 03204: v_dual_add_f32 v57, v51, v178 :: v_dual_add_f32 v62, v50, v139
    dd 0x067f1f36    ; 0320c: v_add_f32_e32 v63, v54, v143
    dd 0xbf870213    ; 03210: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xcc284032, 0x1a02892a    ; 03214: v_pk_mul_f32 v[50:51], v[42:43], v[68:69]
    dd 0xcc284036, 0x1a02852a    ; 0321c: v_pk_mul_f32 v[54:55], v[42:43], v[66:67]
    dd 0xbf870214    ; 03224: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xcf104138, 0x0092013e, 0x3e00b438    ; 03228: v_dual_add_f32 v56, v56, v146 :: v_dual_add_f32 v62, v62, v180
    dd 0x067f673f    ; 03234: v_add_f32_e32 v63, v63, v179
    dd 0xbf870214    ; 03238: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x07486732    ; 0323c: v_add_f32_e32 v164, v50, v51
    dd 0x074a6f36    ; 03240: v_add_f32_e32 v165, v54, v55
    dd 0xbf870244    ; 03244: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_3) | instid1(VALU_DEP_4)
    dd 0x06672738    ; 03248: v_add_f32_e32 v51, v56, v147
    dd 0x066d379a    ; 0324c: v_add_f32_e32 v54, v154, v155
    dd 0xd76d0032, 0x02027f39    ; 03250: v_cvt_pk_bf16_f32 v50, v57, v63
    dd 0x066f3f9e    ; 03258: v_add_f32_e32 v55, v158, v159
    dd 0xc90947a2, 0x38336b33    ; 0325c: v_dual_add_f32 v56, v162, v163 :: v_dual_add_f32 v51, v51, v181
    dd 0xbf870214    ; 03264: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x06732d36    ; 03268: v_add_f32_e32 v57, v54, v150
    dd 0x369064ff, 0xffff0000    ; 0326c: v_and_b32_e32 v72, 0xffff0000, v50
    dd 0xbf870214    ; 03274: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xc9233937, 0x37466490    ; 03278: v_dual_add_f32 v55, v55, v156 :: v_dual_lshlrev_b32 v70, 16, v50
    dd 0xd76d0036, 0x0202673e    ; 03280: v_cvt_pk_bf16_f32 v54, v62, v51
    dd 0xbf870194    ; 03288: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xc9092f39, 0x33394138    ; 0328c: v_dual_add_f32 v51, v57, v151 :: v_dual_add_f32 v56, v56, v160
    dd 0xc908773a, 0x3e373b37    ; 03294: v_dual_add_f32 v62, v58, v59 :: v_dual_add_f32 v55, v55, v157
    dd 0xbe8200ff, 0xffff0000    ; 0329c: s_mov_b32 s2, 0xffff0000
    dd 0xbf870483    ; 032a4: s_delay_alu instid0(VALU_DEP_3) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x00360002, 0x49403647    ; 032a8: v_dual_lshlrev_b32 v71, 16, v54 :: v_dual_bitop2_b32 v73, s2, v54 bitop3:0x40
    dd 0xbf870193    ; 032b4: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf104133, 0x00ba0138, 0x3f00a133    ; 032b8: v_dual_add_f32 v51, v51, v186 :: v_dual_add_f32 v63, v56, v161
    dd 0x066f7937    ; 032c4: v_add_f32_e32 v55, v55, v188
    dd 0xbf870213    ; 032c8: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xcc284038, 0x1a02912a    ; 032cc: v_pk_mul_f32 v[56:57], v[42:43], v[72:73]
    dd 0xcc28403a, 0x1a028d2a    ; 032d4: v_pk_mul_f32 v[58:59], v[42:43], v[70:71]
    dd 0xbf8701a4    ; 032dc: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xcf10413e, 0x005a013f, 0x4c00bb3e    ; 032e0: v_dual_add_f32 v62, v62, v90 :: v_dual_add_f32 v76, v63, v187
    dd 0x7e7e035c    ; 032ec: v_mov_b32_e32 v63, v92
    dd 0xc9087338, 0x9696773a    ; 032f0: v_dual_add_f32 v150, v56, v57 :: v_dual_add_f32 v151, v58, v59
    dd 0xbf870213    ; 032f8: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x0674b73e    ; 032fc: v_add_f32_e32 v58, v62, v91
    dd 0xd76d0033, 0x02029933    ; 03300: v_cvt_pk_bf16_f32 v51, v51, v76
    dd 0xca100154, 0x3e38013c    ; 03308: v_dual_mov_b32 v62, v84 :: v_dual_mov_b32 v57, v60
    dd 0xbf870193    ; 03310: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf204150, 0x0000013a, 0x3c00bd38    ; 03314: v_dual_mov_b32 v56, v80 :: v_dual_add_f32 v60, v58, v189
    dd 0x369866ff, 0xffff0000    ; 03320: v_and_b32_e32 v76, 0xffff0000, v51
    dd 0xbf870223    ; 03328: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0xcc28403a, 0x1a02c13e    ; 0332c: v_pk_mul_f32 v[58:59], v[62:63], v[96:97]
    dd 0xcc28404e, 0x1a02c93e    ; 03334: v_pk_mul_f32 v[78:79], v[62:63], v[100:101]
    dd 0xcc284052, 0x1a02bd38    ; 0333c: v_pk_mul_f32 v[82:83], v[56:57], v[94:95]
    dd 0xcc284056, 0x1a02c538    ; 03344: v_pk_mul_f32 v[86:87], v[56:57], v[98:99]
    dd 0xcc284058, 0x1a02d13e    ; 0334c: v_pk_mul_f32 v[88:89], v[62:63], v[104:105]
    dd 0xcc28405a, 0x1a02cd38    ; 03354: v_pk_mul_f32 v[90:91], v[56:57], v[102:103]
    dd 0xcc284084, 0x1a02d93e    ; 0335c: v_pk_mul_f32 v[132:133], v[62:63], v[108:109]
    dd 0xcc284086, 0x1a02d538    ; 03364: v_pk_mul_f32 v[134:135], v[56:57], v[106:107]
    dd 0xcc284088, 0x1a02e13e    ; 0336c: v_pk_mul_f32 v[136:137], v[62:63], v[112:113]
    dd 0xcc28408a, 0x1a02dd38    ; 03374: v_pk_mul_f32 v[138:139], v[56:57], v[110:111]
    dd 0xcc28408c, 0x1a02e93e    ; 0337c: v_pk_mul_f32 v[140:141], v[62:63], v[116:117]
    dd 0xcc28408e, 0x1a02e538    ; 03384: v_pk_mul_f32 v[142:143], v[56:57], v[114:115]
    dd 0xcc284090, 0x1a02f53e    ; 0338c: v_pk_mul_f32 v[144:145], v[62:63], v[122:123]
    dd 0xcc284092, 0x1a02f138    ; 03394: v_pk_mul_f32 v[146:147], v[56:57], v[120:121]
    dd 0xcc28403e, 0x1a03013e    ; 0339c: v_pk_mul_f32 v[62:63], v[62:63], v[128:129]
    dd 0xcc284094, 0x1a02fd38    ; 033a4: v_pk_mul_f32 v[148:149], v[56:57], v[126:127]
    dd 0x0670a752    ; 033ac: v_add_f32_e32 v56, v82, v83
    dd 0x0672af56    ; 033b0: v_add_f32_e32 v57, v86, v87
    dd 0x069ab75a    ; 033b4: v_add_f32_e32 v77, v90, v91
    dd 0x06a10f86    ; 033b8: v_add_f32_e32 v80, v134, v135
    dd 0xbf870214    ; 033bc: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xcf10418a, 0x008b0138, 0x38003a52    ; 033c0: v_dual_add_f32 v82, v138, v139 :: v_dual_add_f32 v56, v56, v58
    dd 0x06729d39    ; 033cc: v_add_f32_e32 v57, v57, v78
    dd 0xbf870214    ; 033d0: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x0674b14d    ; 033d4: v_add_f32_e32 v58, v77, v88
    dd 0x069b0950    ; 033d8: v_add_f32_e32 v77, v80, v132
    dd 0xbf870194    ; 033dc: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf104152, 0x00880138, 0x38003b4e    ; 033e0: v_dual_add_f32 v78, v82, v136 :: v_dual_add_f32 v56, v56, v59
    dd 0xc9089f39, 0x393ab33a    ; 033ec: v_dual_add_f32 v57, v57, v79 :: v_dual_add_f32 v58, v58, v89
    dd 0xbf870193    ; 033f4: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x06770b4d    ; 033f8: v_add_f32_e32 v59, v77, v133
    dd 0xc909134e, 0x4d394d38    ; 033fc: v_dual_add_f32 v77, v78, v137 :: v_dual_add_f32 v56, v56, v166
    dd 0xbf870113    ; 03404: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xc9094f39, 0x393b5d3a    ; 03408: v_dual_add_f32 v57, v57, v167 :: v_dual_add_f32 v58, v58, v174
    dd 0xcf10413b, 0x00af014d, 0x5300b63b    ; 03410: v_dual_add_f32 v59, v59, v175 :: v_dual_add_f32 v83, v77, v182
    dd 0x069b1f8e    ; 0341c: v_add_f32_e32 v77, v142, v143
    dd 0xbf870223    ; 03420: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0xd76d0038, 0x02027338    ; 03424: v_cvt_pk_bf16_f32 v56, v56, v57
    dd 0x069d2792    ; 0342c: v_add_f32_e32 v78, v146, v147
    dd 0xd76d0039, 0x0202773a    ; 03430: v_cvt_pk_bf16_f32 v57, v58, v59
    dd 0xd76d0037, 0x02027937    ; 03438: v_cvt_pk_bf16_f32 v55, v55, v60
    dd 0x0675194d    ; 03440: v_add_f32_e32 v58, v77, v140
    dd 0xbe8200ff, 0xffff0000    ; 03444: s_mov_b32 s2, 0xffff0000
    dd 0xbf8704a9    ; 0344c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x00380002, 0x56403854    ; 03450: v_dual_lshlrev_b32 v84, 16, v56 :: v_dual_bitop2_b32 v86, s2, v56 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 0345c: s_mov_b32 s2, 0xffff0000
    dd 0xcf452090, 0x00390002, 0x52403950    ; 03464: v_dual_lshlrev_b32 v80, 16, v57 :: v_dual_bitop2_b32 v82, s2, v57 bitop3:0x40
    dd 0x06751b3a    ; 03470: v_add_f32_e32 v58, v58, v141
    dd 0xc909214e, 0x3b3d2b94    ; 03474: v_dual_add_f32 v59, v78, v144 :: v_dual_add_f32 v60, v148, v149
    dd 0xbe8200ff, 0xffff0000    ; 0347c: s_mov_b32 s2, 0xffff0000
    dd 0xbf870119    ; 03484: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcf452090, 0x00370002, 0x4d40374f    ; 03488: v_dual_lshlrev_b32 v79, 16, v55 :: v_dual_bitop2_b32 v77, s2, v55 bitop3:0x40
    dd 0xc9096f3a, 0x3a3b233b    ; 03494: v_dual_add_f32 v58, v58, v183 :: v_dual_add_f32 v59, v59, v145
    dd 0xbf870193    ; 0349c: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x06787d3c    ; 034a0: v_add_f32_e32 v60, v60, v62
    dd 0xcc284058, 0x1a02992a    ; 034a4: v_pk_mul_f32 v[88:89], v[42:43], v[76:77]
    dd 0x309c6690    ; 034ac: v_lshlrev_b32_e32 v78, 16, v51
    dd 0xbf870214    ; 034b0: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd76d003a, 0x02027553    ; 034b4: v_cvt_pk_bf16_f32 v58, v83, v58
    dd 0xc9097d3b, 0x3b3c7f3c    ; 034bc: v_dual_add_f32 v59, v59, v190 :: v_dual_add_f32 v60, v60, v63
    dd 0xbf870214    ; 034c4: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x0708b358    ; 034c8: v_add_f32_e32 v132, v88, v89
    dd 0xcc28402a, 0x1a029d2a    ; 034cc: v_pk_mul_f32 v[42:43], v[42:43], v[78:79]
    dd 0xbe8200ff, 0xffff0000    ; 034d4: s_mov_b32 s2, 0xffff0000
    dd 0xbf8701a9    ; 034dc: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xcf452090, 0x003a0002, 0x5a403a58    ; 034e0: v_dual_lshlrev_b32 v88, 16, v58 :: v_dual_bitop2_b32 v90, s2, v58 bitop3:0x40
    dd 0xcf10813c, 0x00bf0155, 0x5c00003e    ; 034ec: v_dual_add_f32 v62, v60, v191 :: v_dual_mov_b32 v92, v85
    dd 0xc910572a, 0x853c0151    ; 034f8: v_dual_add_f32 v133, v42, v43 :: v_dual_mov_b32 v60, v81
    dd 0xbf870192    ; 03500: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd76d003b, 0x02027d3b    ; 03504: v_cvt_pk_bf16_f32 v59, v59, v62
    dd 0xcc28402a, 0x1a02c15c    ; 0350c: v_pk_mul_f32 v[42:43], v[92:93], v[96:97]
    dd 0xcc28403e, 0x1a02c95c    ; 03514: v_pk_mul_f32 v[62:63], v[92:93], v[100:101]
    dd 0xbf870004    ; 0351c: s_delay_alu instid0(VALU_DEP_4)
    dd 0xcc28405e, 0x1a02bd3c    ; 03520: v_pk_mul_f32 v[94:95], v[60:61], v[94:95]
    dd 0xcc284060, 0x1a02c53c    ; 03528: v_pk_mul_f32 v[96:97], v[60:61], v[98:99]
    dd 0xcc284062, 0x1a02d15c    ; 03530: v_pk_mul_f32 v[98:99], v[92:93], v[104:105]
    dd 0xcc284064, 0x1a02cd3c    ; 03538: v_pk_mul_f32 v[100:101], v[60:61], v[102:103]
    dd 0xcc284066, 0x1a02d95c    ; 03540: v_pk_mul_f32 v[102:103], v[92:93], v[108:109]
    dd 0xcc284068, 0x1a02d53c    ; 03548: v_pk_mul_f32 v[104:105], v[60:61], v[106:107]
    dd 0xcc28406a, 0x1a02e15c    ; 03550: v_pk_mul_f32 v[106:107], v[92:93], v[112:113]
    dd 0xcc28406c, 0x1a02dd3c    ; 03558: v_pk_mul_f32 v[108:109], v[60:61], v[110:111]
    dd 0xcc28406e, 0x1a02e95c    ; 03560: v_pk_mul_f32 v[110:111], v[92:93], v[116:117]
    dd 0xcc284070, 0x1a02e53c    ; 03568: v_pk_mul_f32 v[112:113], v[60:61], v[114:115]
    dd 0xcc284072, 0x1a02f55c    ; 03570: v_pk_mul_f32 v[114:115], v[92:93], v[122:123]
    dd 0xcc284074, 0x1a02f13c    ; 03578: v_pk_mul_f32 v[116:117], v[60:61], v[120:121]
    dd 0xcc28405c, 0x1a03015c    ; 03580: v_pk_mul_f32 v[92:93], v[92:93], v[128:129]
    dd 0xcc28403c, 0x1a02fd3c    ; 03588: v_pk_mul_f32 v[60:61], v[60:61], v[126:127]
    dd 0xcf10415e, 0x005f0160, 0x53006151    ; 03590: v_dual_add_f32 v81, v94, v95 :: v_dual_add_f32 v83, v96, v97
    dd 0x06aacb64    ; 0359c: v_add_f32_e32 v85, v100, v101
    dd 0x06aed368    ; 035a0: v_add_f32_e32 v87, v104, v105
    dd 0x06b2db6c    ; 035a4: v_add_f32_e32 v89, v108, v109
    dd 0x06b6e370    ; 035a8: v_add_f32_e32 v91, v112, v113
    dd 0x06bceb74    ; 035ac: v_add_f32_e32 v94, v116, v117
    dd 0xcf10413c, 0x003d0151, 0x2a002a3c    ; 035b0: v_dual_add_f32 v60, v60, v61 :: v_dual_add_f32 v42, v81, v42
    dd 0x067a7d53    ; 035bc: v_add_f32_e32 v61, v83, v62
    dd 0x067cc555    ; 035c0: v_add_f32_e32 v62, v85, v98
    dd 0x06a2cd57    ; 035c4: v_add_f32_e32 v81, v87, v102
    dd 0x06a6d559    ; 035c8: v_add_f32_e32 v83, v89, v106
    dd 0x06aadd5b    ; 035cc: v_add_f32_e32 v85, v91, v110
    dd 0xc908e55e, 0x573cb93c    ; 035d0: v_dual_add_f32 v87, v94, v114 :: v_dual_add_f32 v60, v60, v92
    dd 0x0654572a    ; 035d8: v_add_f32_e32 v42, v42, v43
    dd 0x06567f3d    ; 035dc: v_add_f32_e32 v43, v61, v63
    dd 0x067ac73e    ; 035e0: v_add_f32_e32 v61, v62, v99
    dd 0x067ccf51    ; 035e4: v_add_f32_e32 v62, v81, v103
    dd 0x067ed753    ; 035e8: v_add_f32_e32 v63, v83, v107
    dd 0x06a2df55    ; 035ec: v_add_f32_e32 v81, v85, v111
    dd 0xc908e757, 0x533cbb3c    ; 035f0: v_dual_add_f32 v83, v87, v115 :: v_dual_add_f32 v60, v60, v93
    dd 0xc909512a, 0x2a2b532b    ; 035f8: v_dual_add_f32 v42, v42, v168 :: v_dual_add_f32 v43, v43, v169
    dd 0xc909613d, 0x3d3f633e    ; 03600: v_dual_add_f32 v61, v61, v176 :: v_dual_add_f32 v62, v62, v177
    dd 0xbf870214    ; 03608: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xcf10413f, 0x00b80151, 0x5100b93f    ; 0360c: v_dual_add_f32 v63, v63, v184 :: v_dual_add_f32 v81, v81, v185
    dd 0xcf104153, 0x00c0013c, 0x5500c153    ; 03618: v_dual_add_f32 v83, v83, v192 :: v_dual_add_f32 v85, v60, v193
    dd 0xbf870214    ; 03624: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd76d003c, 0x0202572a    ; 03628: v_cvt_pk_bf16_f32 v60, v42, v43
    dd 0xd76d003d, 0x02027d3d    ; 03630: v_cvt_pk_bf16_f32 v61, v61, v62
    dd 0xbf8704c4    ; 03638: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_3) | instid1(SALU_CYCLE_1)
    dd 0xd76d003e, 0x0202a33f    ; 0363c: v_cvt_pk_bf16_f32 v62, v63, v81
    dd 0x36b876ff, 0xffff0000    ; 03644: v_and_b32_e32 v92, 0xffff0000, v59
    dd 0xd76d003f, 0x0202ab53    ; 0364c: v_cvt_pk_bf16_f32 v63, v83, v85
    dd 0xbe8200ff, 0xffff0000    ; 03654: s_mov_b32 s2, 0xffff0000
    dd 0xcf452090, 0x003c0002, 0x57403c55    ; 0365c: v_dual_lshlrev_b32 v85, 16, v60 :: v_dual_bitop2_b32 v87, s2, v60 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 03668: s_mov_b32 s2, 0xffff0000
    dd 0xbf8704a9    ; 03670: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x003d0002, 0x53403d51    ; 03674: v_dual_lshlrev_b32 v81, 16, v61 :: v_dual_bitop2_b32 v83, s2, v61 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 03680: s_mov_b32 s2, 0xffff0000
    dd 0xcf452090, 0x003e0002, 0x5b403e59    ; 03688: v_dual_lshlrev_b32 v89, 16, v62 :: v_dual_bitop2_b32 v91, s2, v62 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 03694: s_mov_b32 s2, 0xffff0000
    dd 0xbf870009    ; 0369c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf452090, 0x003f0002, 0x5d403f5f    ; 036a0: v_dual_lshlrev_b32 v95, 16, v63 :: v_dual_bitop2_b32 v93, s2, v63 bitop3:0x40
    dd 0x30bc7690    ; 036ac: v_lshlrev_b32_e32 v94, 16, v59
    dd 0xcc28402a, 0x1a02ad2c    ; 036b0: v_pk_mul_f32 v[42:43], v[44:45], v[86:87]
    dd 0xcc284060, 0x1a02a92c    ; 036b8: v_pk_mul_f32 v[96:97], v[44:45], v[84:85]
    dd 0xcc284062, 0x1a02a52c    ; 036c0: v_pk_mul_f32 v[98:99], v[44:45], v[82:83]
    dd 0xcc284064, 0x1a02a12c    ; 036c8: v_pk_mul_f32 v[100:101], v[44:45], v[80:81]
    dd 0xcc284066, 0x1a02b52c    ; 036d0: v_pk_mul_f32 v[102:103], v[44:45], v[90:91]
    dd 0xcc284068, 0x1a02b12c    ; 036d8: v_pk_mul_f32 v[104:105], v[44:45], v[88:89]
    dd 0xcc28406a, 0x1a02b92c    ; 036e0: v_pk_mul_f32 v[106:107], v[44:45], v[92:93]
    dd 0xcc28402c, 0x1a02bd2c    ; 036e8: v_pk_mul_f32 v[44:45], v[44:45], v[94:95]
    dd 0xc908554b, 0x2a4ac199    ; 036f0: v_dual_add_f32 v42, v75, v42 :: v_dual_add_f32 v75, v153, v96
    dd 0xcf1041a4, 0x006201a5, 0x62006460    ; 036f8: v_dual_add_f32 v96, v164, v98 :: v_dual_add_f32 v98, v165, v100
    dd 0xcf104196, 0x00660197, 0x66006864    ; 03704: v_dual_add_f32 v100, v150, v102 :: v_dual_add_f32 v102, v151, v104
    dd 0xbf870214    ; 03710: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xcf104184, 0x006a0185, 0x2c002c68    ; 03714: v_dual_add_f32 v104, v132, v106 :: v_dual_add_f32 v44, v133, v44
    dd 0xc908572a, 0x2a2ac34b    ; 03720: v_dual_add_f32 v42, v42, v43 :: v_dual_add_f32 v43, v75, v97
    dd 0xbf870214    ; 03728: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xc908c760, 0x4b60cb62    ; 0372c: v_dual_add_f32 v75, v96, v99 :: v_dual_add_f32 v96, v98, v101
    dd 0xc908cf64, 0x6162d366    ; 03734: v_dual_add_f32 v97, v100, v103 :: v_dual_add_f32 v98, v102, v105
    dd 0xbf870254    ; 0373c: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_4) | instid1(VALU_DEP_4)
    dd 0x06c6d768    ; 03740: v_add_f32_e32 v99, v104, v107
    dd 0x065a5b2c    ; 03744: v_add_f32_e32 v45, v44, v45
    dd 0xd76d002a, 0x0202552b    ; 03748: v_cvt_pk_bf16_f32 v42, v43, v42
    dd 0xd76d002b, 0x02029760    ; 03750: v_cvt_pk_bf16_f32 v43, v96, v75
    dd 0xd76d002c, 0x0202c362    ; 03758: v_cvt_pk_bf16_f32 v44, v98, v97
    dd 0xd76d002d, 0x0202c72d    ; 03760: v_cvt_pk_bf16_f32 v45, v45, v99
    dd 0xbfa30016    ; 03768: s_cbranch_vccz 22
    dd 0xa99a3e04    ; 0376c: s_add_nc_u64 s[26:27], s[4:5], s[62:63]
    dd 0xa99e3c38    ; 03770: s_add_nc_u64 s[30:31], s[56:57], s[60:61]
    dd 0x50c1041a    ; 03774: v_add_nc_u64_e32 v[96:97], s[26:27], v[130:131]
    dd 0x50c5041e    ; 03778: v_add_nc_u64_e32 v[98:99], s[30:31], v[130:131]
    dd 0xbf881f9f    ; 0377c: s_wait_alu depctr_va_vdst(1)
    dd 0xbf850003    ; 03780: s_clause 0x3
    dd 0xee07407c, 0x18000000, 0x00000060    ; 03784: global_store_b128 v[96:97], v[48:51], off
    dd 0xee07407c, 0x1a000000, 0x00280060    ; 03790: global_store_b128 v[96:97], v[52:55], off offset:10240
    dd 0xee07407c, 0x1c000000, 0x00500060    ; 0379c: global_store_b128 v[96:97], v[56:59], off offset:20480
    dd 0xee07407c, 0x1e000000, 0x00780060    ; 037a8: global_store_b128 v[96:97], v[60:63], off offset:30720
    dd 0xbf880f9f    ; 037b4: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x15000000, 0x00000062    ; 037b8: global_store_b128 v[98:99], v[42:45], off
    dd 0xbfc50001    ; 037c4: s_wait_xcnt 0x1
    dd 0xbf88ff87    ; 037c8: s_wait_alu depctr_vm_vsrc(1)
    dd 0xc8c68140, 0x4b608341    ; 037cc: v_dual_mul_f32 v75, v64, v64 :: v_dual_mul_f32 v96, v65, v65
    dd 0xc8c6ad56, 0x5656af57    ; 037d4: v_dual_mul_f32 v86, v86, v86 :: v_dual_mul_f32 v87, v87, v87
    dd 0xbfc50000    ; 037dc: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 037e0: s_wait_alu depctr_vm_vsrc(0)
    dd 0xc8c65d2e, 0x61625f2f    ; 037e4: v_dual_mul_f32 v97, v46, v46 :: v_dual_mul_f32 v98, v47, v47
    dd 0xc8c6a954, 0x5454ab55    ; 037ec: v_dual_mul_f32 v84, v84, v84 :: v_dual_mul_f32 v85, v85, v85
    dd 0xc8c68944, 0x63648b45    ; 037f4: v_dual_mul_f32 v99, v68, v68 :: v_dual_mul_f32 v100, v69, v69
    dd 0xc8c6a552, 0x5252a753    ; 037fc: v_dual_mul_f32 v82, v82, v82 :: v_dual_mul_f32 v83, v83, v83
    dd 0xc8c68542, 0x65668743    ; 03804: v_dual_mul_f32 v101, v66, v66 :: v_dual_mul_f32 v102, v67, v67
    dd 0xc8c6a150, 0x5050a351    ; 0380c: v_dual_mul_f32 v80, v80, v80 :: v_dual_mul_f32 v81, v81, v81
    dd 0xc8c69148, 0x48489349    ; 03814: v_dual_mul_f32 v72, v72, v72 :: v_dual_mul_f32 v73, v73, v73
    dd 0xc8c6b55a, 0x5a5ab75b    ; 0381c: v_dual_mul_f32 v90, v90, v90 :: v_dual_mul_f32 v91, v91, v91
    dd 0xc8c68d46, 0x46468f47    ; 03824: v_dual_mul_f32 v70, v70, v70 :: v_dual_mul_f32 v71, v71, v71
    dd 0xc8c6b158, 0x5858b359    ; 0382c: v_dual_mul_f32 v88, v88, v88 :: v_dual_mul_f32 v89, v89, v89
    dd 0xcf451090, 0x002c0090, 0x2e002a2f    ; 03834: v_dual_lshlrev_b32 v47, 16, v44 :: v_dual_lshlrev_b32 v46, 16, v42
    dd 0x368258ff, 0xffff0000    ; 03840: v_and_b32_e32 v65, 0xffff0000, v44
    dd 0xbe8200ff, 0xffff0000    ; 03848: s_mov_b32 s2, 0xffff0000
    dd 0xbf870009    ; 03850: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf0d214c, 0x004c0002, 0x40402a4c    ; 03854: v_dual_mul_f32 v76, v76, v76 :: v_dual_bitop2_b32 v64, s2, v42 bitop3:0x40
    dd 0xc8c69b4d, 0x4d5cb95c    ; 03860: v_dual_mul_f32 v77, v77, v77 :: v_dual_mul_f32 v92, v92, v92
    dd 0xc8c6bb5d, 0x5d4e9d4e    ; 03868: v_dual_mul_f32 v93, v93, v93 :: v_dual_mul_f32 v78, v78, v78
    dd 0xc8c69f4f, 0x4f5ebd5e    ; 03870: v_dual_mul_f32 v79, v79, v79 :: v_dual_mul_f32 v94, v94, v94
    dd 0xcf0d115f, 0x005f0090, 0x43002d5f    ; 03878: v_dual_mul_f32 v95, v95, v95 :: v_dual_lshlrev_b32 v67, 16, v45
    dd 0xbe8200ff, 0xffff0000    ; 03884: s_mov_b32 s2, 0xffff0000
    dd 0xbf8704a9    ; 0388c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x002b0002, 0x45402d42    ; 03890: v_dual_lshlrev_b32 v66, 16, v43 :: v_dual_bitop2_b32 v69, s2, v45 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 0389c: s_mov_b32 s2, 0xffff0000
    dd 0xcf11214b, 0x00610002, 0x44402b4b    ; 038a4: v_dual_add_f32 v75, v75, v97 :: v_dual_bitop2_b32 v68, s2, v43 bitop3:0x40
    dd 0xc908cb63, 0x61468d48    ; 038b0: v_dual_add_f32 v97, v99, v101 :: v_dual_add_f32 v70, v72, v70
    dd 0xcc28402e, 0x1a025d2e    ; 038b8: v_pk_mul_f32 v[46:47], v[46:47], v[46:47]
    dd 0xcc284040, 0x1a028140    ; 038c0: v_pk_mul_f32 v[64:65], v[64:65], v[64:65]
    dd 0x06909d4c    ; 038c8: v_add_f32_e32 v72, v76, v78
    dd 0xcc284042, 0x1a028542    ; 038cc: v_pk_mul_f32 v[66:67], v[66:67], v[66:67]
    dd 0xcc284044, 0x1a028944    ; 038d4: v_pk_mul_f32 v[68:69], v[68:69], v[68:69]
    dd 0x0696c54b    ; 038dc: v_add_f32_e32 v75, v75, v98
    dd 0xcf104161, 0x00660146, 0x4600474c    ; 038e0: v_dual_add_f32 v76, v97, v102 :: v_dual_add_f32 v70, v70, v71
    dd 0xcc29402e, 0x1a02812e    ; 038ec: v_pk_add_f32 v[46:47], v[46:47], v[64:65]
    dd 0x068e9f48    ; 038f4: v_add_f32_e32 v71, v72, v79
    dd 0xcc294040, 0x1a028942    ; 038f8: v_pk_add_f32 v[64:65], v[66:67], v[68:69]
    dd 0x06849760    ; 03900: v_add_f32_e32 v66, v96, v75
    dd 0xc9089964, 0x43448d49    ; 03904: v_dual_add_f32 v67, v100, v76 :: v_dual_add_f32 v68, v73, v70
    dd 0xbf870194    ; 0390c: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xc9108f4d, 0x4546012e    ; 03910: v_dual_add_f32 v69, v77, v71 :: v_dual_mov_b32 v70, v46
    dd 0x0684a942    ; 03918: v_add_f32_e32 v66, v66, v84
    dd 0xbf870193    ; 0391c: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x0686a143    ; 03920: v_add_f32_e32 v67, v67, v80
    dd 0xc908b144, 0x4444bd45    ; 03924: v_dual_add_f32 v68, v68, v88 :: v_dual_add_f32 v69, v69, v94
    dd 0xbf870214    ; 0392c: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x7e8c02e9, 0x00000046    ; 03930: v_mov_b32_dpp v70, v70 dpp8:[0,0,0,0,0,0,0,0]
    dd 0x06848556    ; 03938: v_add_f32_e32 v66, v86, v66
    dd 0xbf870214    ; 0393c: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x06868752    ; 03940: v_add_f32_e32 v67, v82, v67
    dd 0xc908895a, 0x44448b5c    ; 03944: v_dual_add_f32 v68, v90, v68 :: v_dual_add_f32 v69, v92, v69
    dd 0xbf870193    ; 0394c: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf104080, 0x00460142, 0x42005546    ; 03950: v_dual_add_f32 v70, 0, v70 :: v_dual_add_f32 v66, v66, v85
    dd 0x0686a343    ; 0395c: v_add_f32_e32 v67, v67, v81
    dd 0xbf870223    ; 03960: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0xc908b344, 0x4444bf45    ; 03964: v_dual_add_f32 v68, v68, v89 :: v_dual_add_f32 v69, v69, v95
    dd 0x7e8e032f    ; 0396c: v_mov_b32_e32 v71, v47
    dd 0x06848557    ; 03970: v_add_f32_e32 v66, v87, v66
    dd 0xbf870214    ; 03974: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x06868753    ; 03978: v_add_f32_e32 v67, v83, v67
    dd 0xc908895b, 0x44448b5d    ; 0397c: v_dual_add_f32 v68, v91, v68 :: v_dual_add_f32 v69, v93, v69
    dd 0xbf8701b4    ; 03984: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_2) | instid1(VALU_DEP_3)
    dd 0x7e8e02e9, 0x00000047    ; 03988: v_mov_b32_dpp v71, v71 dpp8:[0,0,0,0,0,0,0,0]
    dd 0xca100140, 0x48480141    ; 03990: v_dual_mov_b32 v72, v64 :: v_dual_mov_b32 v73, v65
    dd 0xca10012e, 0x4b4c012f    ; 03998: v_dual_mov_b32 v75, v46 :: v_dual_mov_b32 v76, v47
    dd 0x068c8f46    ; 039a0: v_add_f32_e32 v70, v70, v71
    dd 0xbf870213    ; 039a4: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x7e9002e9, 0x00000048    ; 039a8: v_mov_b32_dpp v72, v72 dpp8:[0,0,0,0,0,0,0,0]
    dd 0x7e9202e9, 0x00000049    ; 039b0: v_mov_b32_dpp v73, v73 dpp8:[0,0,0,0,0,0,0,0]
    dd 0xbf870224    ; 039b8: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0x7e9602e9, 0x2492494b    ; 039bc: v_mov_b32_dpp v75, v75 dpp8:[1,1,1,1,1,1,1,1]
    dd 0x7e9802e9, 0x2492494c    ; 039c4: v_mov_b32_dpp v76, v76 dpp8:[1,1,1,1,1,1,1,1]
    dd 0xca080140, 0x47489080    ; 039cc: v_dual_mov_b32 v71, v64 :: v_dual_add_f32 v72, 0, v72
    dd 0xbf8701a3    ; 039d4: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xca080141, 0x4d469746    ; 039d8: v_dual_mov_b32 v77, v65 :: v_dual_add_f32 v70, v70, v75
    dd 0x7e96032e    ; 039e0: v_mov_b32_e32 v75, v46
    dd 0x7e8e02e9, 0x24924947    ; 039e4: v_mov_b32_dpp v71, v71 dpp8:[1,1,1,1,1,1,1,1]
    dd 0xbf870214    ; 039ec: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x06909348    ; 039f0: v_add_f32_e32 v72, v72, v73
    dd 0x7e9a02e9, 0x2492494d    ; 039f4: v_mov_b32_dpp v77, v77 dpp8:[1,1,1,1,1,1,1,1]
    dd 0x068c9946    ; 039fc: v_add_f32_e32 v70, v70, v76
    dd 0x7e9602e9, 0x4924924b    ; 03a00: v_mov_b32_dpp v75, v75 dpp8:[2,2,2,2,2,2,2,2]
    dd 0xbf8701a4    ; 03a08: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xcf20412f, 0x00000148, 0x47004749    ; 03a0c: v_dual_mov_b32 v73, v47 :: v_dual_add_f32 v71, v72, v71
    dd 0xcf208140, 0x00000141, 0x4c000048    ; 03a18: v_dual_mov_b32 v72, v64 :: v_dual_mov_b32 v76, v65
    dd 0x068c9746    ; 03a24: v_add_f32_e32 v70, v70, v75
    dd 0xbf870213    ; 03a28: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x7e9202e9, 0x49249249    ; 03a2c: v_mov_b32_dpp v73, v73 dpp8:[2,2,2,2,2,2,2,2]
    dd 0x068e9b47    ; 03a34: v_add_f32_e32 v71, v71, v77
    dd 0xbf870244    ; 03a38: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_3) | instid1(VALU_DEP_4)
    dd 0x7e9002e9, 0x49249248    ; 03a3c: v_mov_b32_dpp v72, v72 dpp8:[2,2,2,2,2,2,2,2]
    dd 0x7e9802e9, 0x4924924c    ; 03a44: v_mov_b32_dpp v76, v76 dpp8:[2,2,2,2,2,2,2,2]
    dd 0x7e96032e    ; 03a4c: v_mov_b32_e32 v75, v46
    dd 0xc9109346, 0x4648012f    ; 03a50: v_dual_add_f32 v70, v70, v73 :: v_dual_mov_b32 v73, v47
    dd 0xc9109147, 0x47480140    ; 03a58: v_dual_add_f32 v71, v71, v72 :: v_dual_mov_b32 v72, v64
    dd 0xbf870223    ; 03a60: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0x7e9602e9, 0x6db6db4b    ; 03a64: v_mov_b32_dpp v75, v75 dpp8:[3,3,3,3,3,3,3,3]
    dd 0x7e9a0341    ; 03a6c: v_mov_b32_e32 v77, v65
    dd 0x7e9202e9, 0x6db6db49    ; 03a70: v_mov_b32_dpp v73, v73 dpp8:[3,3,3,3,3,3,3,3]
    dd 0xbf8701d4    ; 03a78: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_4) | instid1(VALU_DEP_3)
    dd 0x068e9947    ; 03a7c: v_add_f32_e32 v71, v71, v76
    dd 0x7e9002e9, 0x6db6db48    ; 03a80: v_mov_b32_dpp v72, v72 dpp8:[3,3,3,3,3,3,3,3]
    dd 0x068c9746    ; 03a88: v_add_f32_e32 v70, v70, v75
    dd 0x7e9a02e9, 0x6db6db4d    ; 03a8c: v_mov_b32_dpp v77, v77 dpp8:[3,3,3,3,3,3,3,3]
    dd 0xca10012e, 0x4b4c012f    ; 03a94: v_dual_mov_b32 v75, v46 :: v_dual_mov_b32 v76, v47
    dd 0xc9089147, 0x47469346    ; 03a9c: v_dual_add_f32 v71, v71, v72 :: v_dual_add_f32 v70, v70, v73
    dd 0x7e900340    ; 03aa4: v_mov_b32_e32 v72, v64
    dd 0xbf870213    ; 03aa8: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x7e9602e9, 0x9249244b    ; 03aac: v_mov_b32_dpp v75, v75 dpp8:[4,4,4,4,4,4,4,4]
    dd 0x7e9802e9, 0x9249244c    ; 03ab4: v_mov_b32_dpp v76, v76 dpp8:[4,4,4,4,4,4,4,4]
    dd 0xbf870214    ; 03abc: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xcf108147, 0x004d0141, 0x49000047    ; 03ac0: v_dual_add_f32 v71, v71, v77 :: v_dual_mov_b32 v73, v65
    dd 0x7e9002e9, 0x92492448    ; 03acc: v_mov_b32_dpp v72, v72 dpp8:[4,4,4,4,4,4,4,4]
    dd 0xbf870224    ; 03ad4: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0x068c9746    ; 03ad8: v_add_f32_e32 v70, v70, v75
    dd 0xcf20812e, 0x0000012f, 0x4d00004b    ; 03adc: v_dual_mov_b32 v75, v46 :: v_dual_mov_b32 v77, v47
    dd 0x7e9202e9, 0x92492449    ; 03ae8: v_mov_b32_dpp v73, v73 dpp8:[4,4,4,4,4,4,4,4]
    dd 0xbf870214    ; 03af0: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x068e9147    ; 03af4: v_add_f32_e32 v71, v71, v72
    dd 0x068c9946    ; 03af8: v_add_f32_e32 v70, v70, v76
    dd 0xbf870224    ; 03afc: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0x7e9602e9, 0xb6db6d4b    ; 03b00: v_mov_b32_dpp v75, v75 dpp8:[5,5,5,5,5,5,5,5]
    dd 0x7e9a02e9, 0xb6db6d4d    ; 03b08: v_mov_b32_dpp v77, v77 dpp8:[5,5,5,5,5,5,5,5]
    dd 0xca080140, 0x48469347    ; 03b10: v_dual_mov_b32 v72, v64 :: v_dual_add_f32 v71, v71, v73
    dd 0xbf870233    ; 03b18: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(VALU_DEP_4)
    dd 0xca080141, 0x49469746    ; 03b1c: v_dual_mov_b32 v73, v65 :: v_dual_add_f32 v70, v70, v75
    dd 0x7e96032e    ; 03b24: v_mov_b32_e32 v75, v46
    dd 0x7e5c02e9, 0xffffff2e    ; 03b28: v_mov_b32_dpp v46, v46 dpp8:[7,7,7,7,7,7,7,7]
    dd 0x7e9002e9, 0xb6db6d48    ; 03b30: v_mov_b32_dpp v72, v72 dpp8:[5,5,5,5,5,5,5,5]
    dd 0xbf870004    ; 03b38: s_delay_alu instid0(VALU_DEP_4)
    dd 0x7e9202e9, 0xb6db6d49    ; 03b3c: v_mov_b32_dpp v73, v73 dpp8:[5,5,5,5,5,5,5,5]
    dd 0x068c9b46    ; 03b44: v_add_f32_e32 v70, v70, v77
    dd 0x7e9602e9, 0xdb6db64b    ; 03b48: v_mov_b32_dpp v75, v75 dpp8:[6,6,6,6,6,6,6,6]
    dd 0x7e98032f    ; 03b50: v_mov_b32_e32 v76, v47
    dd 0x7e5e02e9, 0xffffff2f    ; 03b54: v_mov_b32_dpp v47, v47 dpp8:[7,7,7,7,7,7,7,7]
    dd 0xc9109147, 0x47480140    ; 03b5c: v_dual_add_f32 v71, v71, v72 :: v_dual_mov_b32 v72, v64
    dd 0x7e8002e9, 0xffffff40    ; 03b64: v_mov_b32_dpp v64, v64 dpp8:[7,7,7,7,7,7,7,7]
    dd 0xbf870194    ; 03b6c: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x7e9802e9, 0xdb6db64c    ; 03b70: v_mov_b32_dpp v76, v76 dpp8:[6,6,6,6,6,6,6,6]
    dd 0xc9089746, 0x46469347    ; 03b78: v_dual_add_f32 v70, v70, v75 :: v_dual_add_f32 v71, v71, v73
    dd 0xbf870234    ; 03b80: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_2) | instid1(VALU_DEP_4)
    dd 0x7e9002e9, 0xdb6db648    ; 03b84: v_mov_b32_dpp v72, v72 dpp8:[6,6,6,6,6,6,6,6]
    dd 0x7e920341    ; 03b8c: v_mov_b32_e32 v73, v65
    dd 0x7e8202e9, 0xffffff41    ; 03b90: v_mov_b32_dpp v65, v65 dpp8:[7,7,7,7,7,7,7,7]
    dd 0x068c9946    ; 03b98: v_add_f32_e32 v70, v70, v76
    dd 0xbf870214    ; 03b9c: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xcf204142, 0x00000147, 0x4700484b    ; 03ba0: v_dual_mov_b32 v75, v66 :: v_dual_add_f32 v71, v71, v72
    dd 0x7e9202e9, 0xdb6db649    ; 03bac: v_mov_b32_dpp v73, v73 dpp8:[6,6,6,6,6,6,6,6]
    dd 0xbf870193    ; 03bb4: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf204144, 0x00000146, 0x2e002e48    ; 03bb8: v_dual_mov_b32 v72, v68 :: v_dual_add_f32 v46, v70, v46
    dd 0x7e9602e9, 0x0000004b    ; 03bc4: v_mov_b32_dpp v75, v75 dpp8:[0,0,0,0,0,0,0,0]
    dd 0x7e8c0343    ; 03bcc: v_mov_b32_e32 v70, v67
    dd 0xbf870214    ; 03bd0: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x068e9347    ; 03bd4: v_add_f32_e32 v71, v71, v73
    dd 0x7e9002e9, 0x00000048    ; 03bd8: v_mov_b32_dpp v72, v72 dpp8:[0,0,0,0,0,0,0,0]
    dd 0x065c5f2e    ; 03be0: v_add_f32_e32 v46, v46, v47
    dd 0x065e9680    ; 03be4: v_add_f32_e32 v47, 0, v75
    dd 0x7e8c02e9, 0x00000046    ; 03be8: v_mov_b32_dpp v70, v70 dpp8:[0,0,0,0,0,0,0,0]
    dd 0xc9108147, 0x40460145    ; 03bf0: v_dual_add_f32 v64, v71, v64 :: v_dual_mov_b32 v71, v69
    dd 0xbf870113    ; 03bf8: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcf204142, 0x0000012f, 0x2f004849    ; 03bfc: v_dual_mov_b32 v73, v66 :: v_dual_add_f32 v47, v47, v72
    dd 0xcf104080, 0x00460140, 0x40004146    ; 03c08: v_dual_add_f32 v70, 0, v70 :: v_dual_add_f32 v64, v64, v65
    dd 0xbf870193    ; 03c14: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x7e8e02e9, 0x00000047    ; 03c18: v_mov_b32_dpp v71, v71 dpp8:[0,0,0,0,0,0,0,0]
    dd 0x7e9202e9, 0x24924949    ; 03c20: v_mov_b32_dpp v73, v73 dpp8:[1,1,1,1,1,1,1,1]
    dd 0xca100144, 0x41480143    ; 03c28: v_dual_mov_b32 v65, v68 :: v_dual_mov_b32 v72, v67
    dd 0xbf870194    ; 03c30: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x065c812e    ; 03c34: v_add_f32_e32 v46, v46, v64
    dd 0xc9088f46, 0x402e932f    ; 03c38: v_dual_add_f32 v64, v70, v71 :: v_dual_add_f32 v47, v47, v73
    dd 0xbf870213    ; 03c40: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x7e8202e9, 0x24924941    ; 03c44: v_mov_b32_dpp v65, v65 dpp8:[1,1,1,1,1,1,1,1]
    dd 0x7e9002e9, 0x24924948    ; 03c4c: v_mov_b32_dpp v72, v72 dpp8:[1,1,1,1,1,1,1,1]
    dd 0xca100145, 0x46460142    ; 03c54: v_dual_mov_b32 v70, v69 :: v_dual_mov_b32 v71, v66
    dd 0xbf870193    ; 03c5c: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf204144, 0x0000012f, 0x2f004149    ; 03c60: v_dual_mov_b32 v73, v68 :: v_dual_add_f32 v47, v47, v65
    dd 0x06809140    ; 03c6c: v_add_f32_e32 v64, v64, v72
    dd 0xbf870213    ; 03c70: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x7e8c02e9, 0x24924946    ; 03c74: v_mov_b32_dpp v70, v70 dpp8:[1,1,1,1,1,1,1,1]
    dd 0x7e8e02e9, 0x49249247    ; 03c7c: v_mov_b32_dpp v71, v71 dpp8:[2,2,2,2,2,2,2,2]
    dd 0xbf8701a4    ; 03c84: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0x7e9202e9, 0x49249249    ; 03c88: v_mov_b32_dpp v73, v73 dpp8:[2,2,2,2,2,2,2,2]
    dd 0xca100143, 0x41480145    ; 03c90: v_dual_mov_b32 v65, v67 :: v_dual_mov_b32 v72, v69
    dd 0xc9088d40, 0x402e8f2f    ; 03c98: v_dual_add_f32 v64, v64, v70 :: v_dual_add_f32 v47, v47, v71
    dd 0x7e8c0342    ; 03ca0: v_mov_b32_e32 v70, v66
    dd 0xbf870213    ; 03ca4: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x7e8202e9, 0x49249241    ; 03ca8: v_mov_b32_dpp v65, v65 dpp8:[2,2,2,2,2,2,2,2]
    dd 0x7e9002e9, 0x49249248    ; 03cb0: v_mov_b32_dpp v72, v72 dpp8:[2,2,2,2,2,2,2,2]
    dd 0xbf870214    ; 03cb8: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xcf204144, 0x0000012f, 0x2f004947    ; 03cbc: v_dual_mov_b32 v71, v68 :: v_dual_add_f32 v47, v47, v73
    dd 0x7e8c02e9, 0x6db6db46    ; 03cc8: v_mov_b32_dpp v70, v70 dpp8:[3,3,3,3,3,3,3,3]
    dd 0xbf870194    ; 03cd0: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xc9108340, 0x40400143    ; 03cd4: v_dual_add_f32 v64, v64, v65 :: v_dual_mov_b32 v65, v67
    dd 0x7e8e02e9, 0x6db6db47    ; 03cdc: v_mov_b32_dpp v71, v71 dpp8:[3,3,3,3,3,3,3,3]
    dd 0xbf870193    ; 03ce4: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf204145, 0x0000012f, 0x2f004649    ; 03ce8: v_dual_mov_b32 v73, v69 :: v_dual_add_f32 v47, v47, v70
    dd 0x06809140    ; 03cf4: v_add_f32_e32 v64, v64, v72
    dd 0xbf870224    ; 03cf8: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0x7e8202e9, 0x6db6db41    ; 03cfc: v_mov_b32_dpp v65, v65 dpp8:[3,3,3,3,3,3,3,3]
    dd 0x7e8c0342    ; 03d04: v_mov_b32_e32 v70, v66
    dd 0x7e9202e9, 0x6db6db49    ; 03d08: v_mov_b32_dpp v73, v73 dpp8:[3,3,3,3,3,3,3,3]
    dd 0xcf10812f, 0x00470144, 0x4700002f    ; 03d10: v_dual_add_f32 v47, v47, v71 :: v_dual_mov_b32 v71, v68
    dd 0xbf870214    ; 03d1c: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x06808340    ; 03d20: v_add_f32_e32 v64, v64, v65
    dd 0x7e8c02e9, 0x92492446    ; 03d24: v_mov_b32_dpp v70, v70 dpp8:[4,4,4,4,4,4,4,4]
    dd 0xca100143, 0x41480145    ; 03d2c: v_dual_mov_b32 v65, v67 :: v_dual_mov_b32 v72, v69
    dd 0xbf870194    ; 03d34: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x7e8e02e9, 0x92492447    ; 03d38: v_mov_b32_dpp v71, v71 dpp8:[4,4,4,4,4,4,4,4]
    dd 0xc9089340, 0x402e8d2f    ; 03d40: v_dual_add_f32 v64, v64, v73 :: v_dual_add_f32 v47, v47, v70
    dd 0xbf870213    ; 03d48: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x7e8202e9, 0x92492441    ; 03d4c: v_mov_b32_dpp v65, v65 dpp8:[4,4,4,4,4,4,4,4]
    dd 0x7e9002e9, 0x92492448    ; 03d54: v_mov_b32_dpp v72, v72 dpp8:[4,4,4,4,4,4,4,4]
    dd 0xca100142, 0x46480144    ; 03d5c: v_dual_mov_b32 v70, v66 :: v_dual_mov_b32 v73, v68
    dd 0xbf8701a3    ; 03d64: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xc9088f2f, 0x2f408340    ; 03d68: v_dual_add_f32 v47, v47, v71 :: v_dual_add_f32 v64, v64, v65
    dd 0x7e820343    ; 03d70: v_mov_b32_e32 v65, v67
    dd 0x7e8c02e9, 0xb6db6d46    ; 03d74: v_mov_b32_dpp v70, v70 dpp8:[5,5,5,5,5,5,5,5]
    dd 0xbf870004    ; 03d7c: s_delay_alu instid0(VALU_DEP_4)
    dd 0x7e9202e9, 0xb6db6d49    ; 03d80: v_mov_b32_dpp v73, v73 dpp8:[5,5,5,5,5,5,5,5]
    dd 0xbf88ef9f    ; 03d88: s_wait_alu depctr_va_vdst(14)
    dd 0xdb7c2440, 0x0000387c    ; 03d8c: ds_store_b128 v124, v[56:59] offset:9280
    dd 0xbf88ff83    ; 03d94: s_wait_alu depctr_vm_vsrc(0)
    dd 0x06709140    ; 03d98: v_add_f32_e32 v56, v64, v72
    dd 0x7e8202e9, 0xb6db6d41    ; 03d9c: v_mov_b32_dpp v65, v65 dpp8:[5,5,5,5,5,5,5,5]
    dd 0x065e8d2f    ; 03da4: v_add_f32_e32 v47, v47, v70
    dd 0xdb7c2240, 0x0000347c    ; 03da8: ds_store_b128 v124, v[52:55] offset:8768
    dd 0xdb7c2040, 0x0000307c    ; 03db0: ds_store_b128 v124, v[48:51] offset:8256
    dd 0xdb7c2040, 0x00003c7d    ; 03db8: ds_store_b128 v125, v[60:63] offset:8256
    dd 0xbf88ff87    ; 03dc0: s_wait_alu depctr_vm_vsrc(1)
    dd 0x06608338    ; 03dc4: v_add_f32_e32 v48, v56, v65
    dd 0xcf10812f, 0x00490145, 0x3100002f    ; 03dc8: v_dual_add_f32 v47, v47, v73 :: v_dual_mov_b32 v49, v69
    dd 0xbf044414    ; 03dd4: s_cmp_lt_i32 s20, s68
    dd 0x7e640342    ; 03dd8: v_mov_b32_e32 v50, v66
    dd 0x7e8402e9, 0xffffff42    ; 03ddc: v_mov_b32_dpp v66, v66 dpp8:[7,7,7,7,7,7,7,7]
    dd 0x982380c1    ; 03de4: s_cselect_b32 s35, -1, 0
    dd 0x7e6202e9, 0xb6db6d31    ; 03de8: v_mov_b32_dpp v49, v49 dpp8:[5,5,5,5,5,5,5,5]
    dd 0x7e660344    ; 03df0: v_mov_b32_e32 v51, v68
    dd 0x7e8802e9, 0xffffff44    ; 03df4: v_mov_b32_dpp v68, v68 dpp8:[7,7,7,7,7,7,7,7]
    dd 0x7e6402e9, 0xdb6db632    ; 03dfc: v_mov_b32_dpp v50, v50 dpp8:[6,6,6,6,6,6,6,6]
    dd 0x840f810f    ; 03e04: s_lshl_b32 s15, s15, 1
    dd 0x06606330    ; 03e08: v_add_f32_e32 v48, v48, v49
    dd 0x7e6602e9, 0xdb6db633    ; 03e0c: v_mov_b32_dpp v51, v51 dpp8:[6,6,6,6,6,6,6,6]
    dd 0x7e620343    ; 03e14: v_mov_b32_e32 v49, v67
    dd 0x7e8602e9, 0xffffff43    ; 03e18: v_mov_b32_dpp v67, v67 dpp8:[7,7,7,7,7,7,7,7]
    dd 0x065e652f    ; 03e20: v_add_f32_e32 v47, v47, v50
    dd 0xbf034414    ; 03e24: s_cmp_ge_i32 s20, s68
    dd 0x7e640345    ; 03e28: v_mov_b32_e32 v50, v69
    dd 0x7e8a02e9, 0xffffff45    ; 03e2c: v_mov_b32_dpp v69, v69 dpp8:[7,7,7,7,7,7,7,7]
    dd 0x7e6202e9, 0xdb6db631    ; 03e34: v_mov_b32_dpp v49, v49 dpp8:[6,6,6,6,6,6,6,6]
    dd 0x065e672f    ; 03e3c: v_add_f32_e32 v47, v47, v51
    dd 0xbf870114    ; 03e40: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x7e6402e9, 0xdb6db632    ; 03e44: v_mov_b32_dpp v50, v50 dpp8:[6,6,6,6,6,6,6,6]
    dd 0xc9086330, 0x302e852f    ; 03e4c: v_dual_add_f32 v48, v48, v49 :: v_dual_add_f32 v47, v47, v66
    dd 0xbf870091    ; 03e54: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xc9086530, 0x302e892f    ; 03e58: v_dual_add_f32 v48, v48, v50 :: v_dual_add_f32 v47, v47, v68
    dd 0x06608730    ; 03e60: v_add_f32_e32 v48, v48, v67
    dd 0xbf870091    ; 03e64: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06608b30    ; 03e68: v_add_f32_e32 v48, v48, v69
    dd 0x065e612f    ; 03e6c: v_add_f32_e32 v47, v47, v48
    dd 0xbf880f9f    ; 03e70: s_wait_alu depctr_va_vdst(0)
    dd 0xbfa2000d    ; 03e74: s_cbranch_scc1 13
    dd 0xcc084030, 0x1a024526    ; 03e78: v_pk_min_i16 v48, v38, v34
    dd 0xbf870091    ; 03e80: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcc314030, 0x1c6a3d30    ; 03e84: v_pk_min3_i16 v48, v48, v30, v26
    dd 0x7c7460ff, 0xffff8000    ; 03e8c: v_cmp_eq_u16_e32 vcc_lo, 0x8000, v48.l
    dd 0xbf870002    ; 03e94: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd43a1002, 0x020260ff, 0xffff8000    ; 03e98: v_cmp_eq_u16_e64 s2, 0x8000, v48.h op_sel:[0,1,0]
    dd 0x8c6a026a    ; 03ea4: s_or_b32 vcc_lo, vcc_lo, s2
    dd 0xbfa410a6    ; 03ea8: s_cbranch_vccnz 4262
    dd 0x8b027e23    ; 03eac: s_and_b32 s2, s35, exec_lo
    dd 0xbfa10025    ; 03eb0: s_cbranch_scc0 37
    dd 0xbe98000c    ; 03eb4: s_mov_b32 s24, s12
    dd 0xbe9c000e    ; 03eb8: s_mov_b32 s28, s14
    dd 0xbea40010    ; 03ebc: s_mov_b32 s36, s16
    dd 0xbe9b0080    ; 03ec0: s_mov_b32 s27, 0
    dd 0xbe9a00ff, 0x00ffffff    ; 03ec4: s_mov_b32 s26, 0xffffff
    dd 0xbe9f001b    ; 03ecc: s_mov_b32 s31, s27
    dd 0xbe9e001a    ; 03ed0: s_mov_b32 s30, s26
    dd 0xbea6001a    ; 03ed4: s_mov_b32 s38, s26
    dd 0xbea7001b    ; 03ed8: s_mov_b32 s39, s27
    dd 0xbe8c00ff, 0x80008000    ; 03edc: s_mov_b32 s12, 0x80008000
    dd 0x4a69040f    ; 03ee4: v_add_nc_u32_e32 v52, s15, v130
    dd 0xbe8d000c    ; 03ee8: s_mov_b32 s13, s12
    dd 0xbe8e000c    ; 03eec: s_mov_b32 s14, s12
    dd 0xbe8f000c    ; 03ef0: s_mov_b32 s15, s12
    dd 0xbf870009    ; 03ef4: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x7e643a0e    ; 03ef8: v_mov_b64_e32 v[50:51], s[14:15]
    dd 0xbf88ff83    ; 03efc: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e603a0c    ; 03f00: v_mov_b64_e32 v[48:49], s[12:13]
    dd 0xbf880f9f    ; 03f04: s_wait_alu depctr_va_vdst(0)
    dd 0xc407407c, 0x408c3030, 0x00000034    ; 03f08: buffer_store_b128 v[48:51], v52, s[24:27], null offen scope:SCOPE_SYS
    dd 0xc407407c, 0x408c3830, 0x00000034    ; 03f14: buffer_store_b128 v[48:51], v52, s[28:31], null offen scope:SCOPE_SYS
    dd 0xc407407c, 0x408c4830, 0x00000034    ; 03f20: buffer_store_b128 v[48:51], v52, s[36:39], null offen scope:SCOPE_SYS
    dd 0xbfc50002    ; 03f2c: s_wait_xcnt 0x2
    dd 0x8c98fe12, 0x00000000, 0xfe000000    ; 03f30: s_or_b64 s[24:25], s[18:19], 0xfe00000000000000
    dd 0xc407407c, 0x408c3030, 0x00000034    ; 03f3c: buffer_store_b128 v[48:51], v52, s[24:27], null offen scope:SCOPE_SYS
    dd 0xbfc50000    ; 03f48: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 03f4c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e600280    ; 03f50: v_mov_b32_e32 v48, 0
    dd 0xcc3d1031, 0x1a01e526    ; 03f54: v_fma_mix_f32_bf16 v49, v38, 1.0, 0 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1826, 0x1a01e526    ; 03f5c: v_fma_mix_f32_bf16 v38, v38, 1.0, 0 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0x30862c90    ; 03f64: v_lshlrev_b32_e32 v67, 16, v22
    dd 0x30840490    ; 03f68: v_lshlrev_b32_e32 v66, 16, v2
    dd 0x308a2490    ; 03f6c: v_lshlrev_b32_e32 v69, 16, v18
    dd 0x30880c90    ; 03f70: v_lshlrev_b32_e32 v68, 16, v6
    dd 0x368e2cff, 0xffff0000    ; 03f74: v_and_b32_e32 v71, 0xffff0000, v22
    dd 0x368c04ff, 0xffff0000    ; 03f7c: v_and_b32_e32 v70, 0xffff0000, v2
    dd 0x369224ff, 0xffff0000    ; 03f84: v_and_b32_e32 v73, 0xffff0000, v18
    dd 0x36900cff, 0xffff0000    ; 03f8c: v_and_b32_e32 v72, 0xffff0000, v6
    dd 0xcc3d1002, 0x1a01e527    ; 03f94: v_fma_mix_f32_bf16 v2, v39, 1.0, 0 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1806, 0x1a01e527    ; 03f9c: v_fma_mix_f32_bf16 v6, v39, 1.0, 0 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0x309a2e90    ; 03fa4: v_lshlrev_b32_e32 v77, 16, v23
    dd 0x30980690    ; 03fa8: v_lshlrev_b32_e32 v76, 16, v3
    dd 0x309e2690    ; 03fac: v_lshlrev_b32_e32 v79, 16, v19
    dd 0x309c0e90    ; 03fb0: v_lshlrev_b32_e32 v78, 16, v7
    dd 0x36a22eff, 0xffff0000    ; 03fb4: v_and_b32_e32 v81, 0xffff0000, v23
    dd 0x36a006ff, 0xffff0000    ; 03fbc: v_and_b32_e32 v80, 0xffff0000, v3
    dd 0x36a626ff, 0xffff0000    ; 03fc4: v_and_b32_e32 v83, 0xffff0000, v19
    dd 0x36a40eff, 0xffff0000    ; 03fcc: v_and_b32_e32 v82, 0xffff0000, v7
    dd 0xcc3d1003, 0x1a01e528    ; 03fd4: v_fma_mix_f32_bf16 v3, v40, 1.0, 0 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1807, 0x1a01e528    ; 03fdc: v_fma_mix_f32_bf16 v7, v40, 1.0, 0 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0x30aa3090    ; 03fe4: v_lshlrev_b32_e32 v85, 16, v24
    dd 0x30a80890    ; 03fe8: v_lshlrev_b32_e32 v84, 16, v4
    dd 0x30ae2890    ; 03fec: v_lshlrev_b32_e32 v87, 16, v20
    dd 0x30ac1090    ; 03ff0: v_lshlrev_b32_e32 v86, 16, v8
    dd 0x36b230ff, 0xffff0000    ; 03ff4: v_and_b32_e32 v89, 0xffff0000, v24
    dd 0x36b008ff, 0xffff0000    ; 03ffc: v_and_b32_e32 v88, 0xffff0000, v4
    dd 0x36b628ff, 0xffff0000    ; 04004: v_and_b32_e32 v91, 0xffff0000, v20
    dd 0x36b410ff, 0xffff0000    ; 0400c: v_and_b32_e32 v90, 0xffff0000, v8
    dd 0xcc3d1004, 0x1a01e529    ; 04014: v_fma_mix_f32_bf16 v4, v41, 1.0, 0 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1808, 0x1a01e529    ; 0401c: v_fma_mix_f32_bf16 v8, v41, 1.0, 0 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0x30ba3290    ; 04024: v_lshlrev_b32_e32 v93, 16, v25
    dd 0x30b80a90    ; 04028: v_lshlrev_b32_e32 v92, 16, v5
    dd 0x30be2a90    ; 0402c: v_lshlrev_b32_e32 v95, 16, v21
    dd 0x30bc1290    ; 04030: v_lshlrev_b32_e32 v94, 16, v9
    dd 0x36c232ff, 0xffff0000    ; 04034: v_and_b32_e32 v97, 0xffff0000, v25
    dd 0x36c00aff, 0xffff0000    ; 0403c: v_and_b32_e32 v96, 0xffff0000, v5
    dd 0x36c62aff, 0xffff0000    ; 04044: v_and_b32_e32 v99, 0xffff0000, v21
    dd 0x36c412ff, 0xffff0000    ; 0404c: v_and_b32_e32 v98, 0xffff0000, v9
    dd 0xcc3d1005, 0x1cc5e522    ; 04054: v_fma_mix_f32_bf16 v5, v34, 1.0, v49 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1809, 0x1c99e522    ; 0405c: v_fma_mix_f32_bf16 v9, v34, 1.0, v38 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1002, 0x1c09e523    ; 04064: v_fma_mix_f32_bf16 v2, v35, 1.0, v2 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1806, 0x1c19e523    ; 0406c: v_fma_mix_f32_bf16 v6, v35, 1.0, v6 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1003, 0x1c0de524    ; 04074: v_fma_mix_f32_bf16 v3, v36, 1.0, v3 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1807, 0x1c1de524    ; 0407c: v_fma_mix_f32_bf16 v7, v36, 1.0, v7 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1004, 0x1c11e525    ; 04084: v_fma_mix_f32_bf16 v4, v37, 1.0, v4 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1808, 0x1c21e525    ; 0408c: v_fma_mix_f32_bf16 v8, v37, 1.0, v8 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1005, 0x1c15e51e    ; 04094: v_fma_mix_f32_bf16 v5, v30, 1.0, v5 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1809, 0x1c25e51e    ; 0409c: v_fma_mix_f32_bf16 v9, v30, 1.0, v9 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1002, 0x1c09e51f    ; 040a4: v_fma_mix_f32_bf16 v2, v31, 1.0, v2 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1806, 0x1c19e51f    ; 040ac: v_fma_mix_f32_bf16 v6, v31, 1.0, v6 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1003, 0x1c0de520    ; 040b4: v_fma_mix_f32_bf16 v3, v32, 1.0, v3 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1807, 0x1c1de520    ; 040bc: v_fma_mix_f32_bf16 v7, v32, 1.0, v7 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1004, 0x1c11e521    ; 040c4: v_fma_mix_f32_bf16 v4, v33, 1.0, v4 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1808, 0x1c21e521    ; 040cc: v_fma_mix_f32_bf16 v8, v33, 1.0, v8 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1005, 0x1c15e51a    ; 040d4: v_fma_mix_f32_bf16 v5, v26, 1.0, v5 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1809, 0x1c25e51a    ; 040dc: v_fma_mix_f32_bf16 v9, v26, 1.0, v9 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1002, 0x1c09e51b    ; 040e4: v_fma_mix_f32_bf16 v2, v27, 1.0, v2 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1806, 0x1c19e51b    ; 040ec: v_fma_mix_f32_bf16 v6, v27, 1.0, v6 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1003, 0x1c0de51c    ; 040f4: v_fma_mix_f32_bf16 v3, v28, 1.0, v3 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1807, 0x1c1de51c    ; 040fc: v_fma_mix_f32_bf16 v7, v28, 1.0, v7 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1004, 0x1c11e51d    ; 04104: v_fma_mix_f32_bf16 v4, v29, 1.0, v4 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1808, 0x1c21e51d    ; 0410c: v_fma_mix_f32_bf16 v8, v29, 1.0, v8 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xd76d0009, 0x02021305    ; 04114: v_cvt_pk_bf16_f32 v9, v5, v9
    dd 0xd76d0006, 0x02020d02    ; 0411c: v_cvt_pk_bf16_f32 v6, v2, v6
    dd 0xd76d0007, 0x02020f03    ; 04124: v_cvt_pk_bf16_f32 v7, v3, v7
    dd 0xaa8cff08, 0x00000060    ; 0412c: s_mul_u64 s[12:13], s[8:9], 0x60
    dd 0xd76d0008, 0x02021104    ; 04134: v_cvt_pk_bf16_f32 v8, v4, v8
    dd 0x8b6a7e23    ; 0413c: s_and_b32 vcc_lo, s35, exec_lo
    dd 0xaa98ff08, 0x00002800    ; 04140: s_mul_u64 s[24:25], s[8:9], 0x2800
    dd 0xa9860c06    ; 04148: s_add_nc_u64 s[6:7], s[6:7], s[12:13]
    dd 0xbf88ef9f    ; 0414c: s_wait_alu depctr_va_vdst(14)
    dd 0xee05c006, 0x00000012, 0x00000030    ; 04150: global_load_b128 v[18:21], v48, s[6:7]
    dd 0xbf880f9f    ; 0415c: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850004    ; 04160: s_clause 0x4
    dd 0xee05c006, 0x00000002, 0x00001030    ; 04164: global_load_b128 v[2:5], v48, s[6:7] offset:16
    dd 0xee05c006, 0x00000018, 0x00003030    ; 04170: global_load_b128 v[24:27], v48, s[6:7] offset:48
    dd 0xee05c006, 0x00000032, 0x00002030    ; 0417c: global_load_b128 v[50:53], v48, s[6:7] offset:32
    dd 0xee05c006, 0x0000003e, 0x00005030    ; 04188: global_load_b128 v[62:65], v48, s[6:7] offset:80
    dd 0xee05c006, 0x00000036, 0x00004030    ; 04194: global_load_b128 v[54:57], v48, s[6:7] offset:64
    dd 0xbfc00004    ; 041a0: s_wait_loadcnt 0x4
    dd 0xcc3d004b, 0x8a020509    ; 041a4: v_fma_mix_f32_bf16 v75, v9, v2, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d0888, 0x8a020509    ; 041ac: v_fma_mix_f32_bf16 v136, v9, v2, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d0089, 0x8a020709    ; 041b4: v_fma_mix_f32_bf16 v137, v9, v3, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d088a, 0x8a020709    ; 041bc: v_fma_mix_f32_bf16 v138, v9, v3, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d008b, 0x8a020909    ; 041c4: v_fma_mix_f32_bf16 v139, v9, v4, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d088c, 0x8a020909    ; 041cc: v_fma_mix_f32_bf16 v140, v9, v4, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d008d, 0x8a020b09    ; 041d4: v_fma_mix_f32_bf16 v141, v9, v5, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d088e, 0x8a020b09    ; 041dc: v_fma_mix_f32_bf16 v142, v9, v5, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d008f, 0x8a020506    ; 041e4: v_fma_mix_f32_bf16 v143, v6, v2, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d0890, 0x8a020506    ; 041ec: v_fma_mix_f32_bf16 v144, v6, v2, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d0091, 0x8a020706    ; 041f4: v_fma_mix_f32_bf16 v145, v6, v3, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d0892, 0x8a020706    ; 041fc: v_fma_mix_f32_bf16 v146, v6, v3, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d0093, 0x8a020906    ; 04204: v_fma_mix_f32_bf16 v147, v6, v4, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d0894, 0x8a020906    ; 0420c: v_fma_mix_f32_bf16 v148, v6, v4, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d0095, 0x8a020b06    ; 04214: v_fma_mix_f32_bf16 v149, v6, v5, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d0896, 0x8a020b06    ; 0421c: v_fma_mix_f32_bf16 v150, v6, v5, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d0097, 0x8a020507    ; 04224: v_fma_mix_f32_bf16 v151, v7, v2, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d0899, 0x8a020507    ; 0422c: v_fma_mix_f32_bf16 v153, v7, v2, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d009a, 0x8a020707    ; 04234: v_fma_mix_f32_bf16 v154, v7, v3, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d089b, 0x8a020707    ; 0423c: v_fma_mix_f32_bf16 v155, v7, v3, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d009c, 0x8a020907    ; 04244: v_fma_mix_f32_bf16 v156, v7, v4, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d089d, 0x8a020907    ; 0424c: v_fma_mix_f32_bf16 v157, v7, v4, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d009e, 0x8a020b07    ; 04254: v_fma_mix_f32_bf16 v158, v7, v5, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d089f, 0x8a020b07    ; 0425c: v_fma_mix_f32_bf16 v159, v7, v5, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d00a0, 0x8a020508    ; 04264: v_fma_mix_f32_bf16 v160, v8, v2, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d08a1, 0x8a020508    ; 0426c: v_fma_mix_f32_bf16 v161, v8, v2, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d00a2, 0x8a020708    ; 04274: v_fma_mix_f32_bf16 v162, v8, v3, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d08a3, 0x8a020708    ; 0427c: v_fma_mix_f32_bf16 v163, v8, v3, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d00a4, 0x8a020908    ; 04284: v_fma_mix_f32_bf16 v164, v8, v4, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d08a5, 0x8a020908    ; 0428c: v_fma_mix_f32_bf16 v165, v8, v4, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d00a6, 0x8a020b08    ; 04294: v_fma_mix_f32_bf16 v166, v8, v5, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d08a7, 0x8a020b08    ; 0429c: v_fma_mix_f32_bf16 v167, v8, v5, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xbfc00000    ; 042a4: s_wait_loadcnt 0x0
    dd 0xca10013e, 0x03020136    ; 042a8: v_dual_mov_b32 v3, v62 :: v_dual_mov_b32 v2, v54
    dd 0xca100132, 0x04040118    ; 042b0: v_dual_mov_b32 v4, v50 :: v_dual_mov_b32 v5, v24
    dd 0xcf208137, 0x00000133, 0x1800003e    ; 042b8: v_dual_mov_b32 v62, v55 :: v_dual_mov_b32 v24, v51
    dd 0xbf870223    ; 042c4: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0xcc284006, 0x1a028902    ; 042c8: v_pk_mul_f32 v[6:7], v[2:3], v[68:69]
    dd 0xcc284008, 0x1a029102    ; 042d0: v_pk_mul_f32 v[8:9], v[2:3], v[72:73]
    dd 0xcc284016, 0x1a028504    ; 042d8: v_pk_mul_f32 v[22:23], v[4:5], v[66:67]
    dd 0xbf870004    ; 042e0: s_delay_alu instid0(VALU_DEP_4)
    dd 0xcc28401c, 0x1a02893e    ; 042e4: v_pk_mul_f32 v[28:29], v[62:63], v[68:69]
    dd 0xcc28401e, 0x1a028518    ; 042ec: v_pk_mul_f32 v[30:31], v[24:25], v[66:67]
    dd 0xcc284020, 0x1a028d04    ; 042f4: v_pk_mul_f32 v[32:33], v[4:5], v[70:71]
    dd 0xcc284022, 0x1a02913e    ; 042fc: v_pk_mul_f32 v[34:35], v[62:63], v[72:73]
    dd 0xcc284024, 0x1a028d18    ; 04304: v_pk_mul_f32 v[36:37], v[24:25], v[70:71]
    dd 0xcc284026, 0x1a029d02    ; 0430c: v_pk_mul_f32 v[38:39], v[2:3], v[78:79]
    dd 0xcc284028, 0x1a029904    ; 04314: v_pk_mul_f32 v[40:41], v[4:5], v[76:77]
    dd 0xbfc50000    ; 0431c: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 04320: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcc284030, 0x1a029d3e    ; 04324: v_pk_mul_f32 v[48:49], v[62:63], v[78:79]
    dd 0xcc284032, 0x1a029918    ; 0432c: v_pk_mul_f32 v[50:51], v[24:25], v[76:77]
    dd 0xcc284036, 0x1a02a502    ; 04334: v_pk_mul_f32 v[54:55], v[2:3], v[82:83]
    dd 0xcc28403a, 0x1a02a104    ; 0433c: v_pk_mul_f32 v[58:59], v[4:5], v[80:81]
    dd 0xcc28403c, 0x1a02a53e    ; 04344: v_pk_mul_f32 v[60:61], v[62:63], v[82:83]
    dd 0xcc284064, 0x1a02a118    ; 0434c: v_pk_mul_f32 v[100:101], v[24:25], v[80:81]
    dd 0xcc284066, 0x1a02ad02    ; 04354: v_pk_mul_f32 v[102:103], v[2:3], v[86:87]
    dd 0xcc284068, 0x1a02a904    ; 0435c: v_pk_mul_f32 v[104:105], v[4:5], v[84:85]
    dd 0xcc28406a, 0x1a02ad3e    ; 04364: v_pk_mul_f32 v[106:107], v[62:63], v[86:87]
    dd 0xcc28406c, 0x1a02a918    ; 0436c: v_pk_mul_f32 v[108:109], v[24:25], v[84:85]
    dd 0xcc28406e, 0x1a02b502    ; 04374: v_pk_mul_f32 v[110:111], v[2:3], v[90:91]
    dd 0xcc284070, 0x1a02b104    ; 0437c: v_pk_mul_f32 v[112:113], v[4:5], v[88:89]
    dd 0xcc284072, 0x1a02b53e    ; 04384: v_pk_mul_f32 v[114:115], v[62:63], v[90:91]
    dd 0xcc284074, 0x1a02b118    ; 0438c: v_pk_mul_f32 v[116:117], v[24:25], v[88:89]
    dd 0xcc284078, 0x1a02bd02    ; 04394: v_pk_mul_f32 v[120:121], v[2:3], v[94:95]
    dd 0xcc28407a, 0x1a02b904    ; 0439c: v_pk_mul_f32 v[122:123], v[4:5], v[92:93]
    dd 0xcc28407e, 0x1a02bd3e    ; 043a4: v_pk_mul_f32 v[126:127], v[62:63], v[94:95]
    dd 0xcc284080, 0x1a02b918    ; 043ac: v_pk_mul_f32 v[128:129], v[24:25], v[92:93]
    dd 0xcc284084, 0x1a02c502    ; 043b4: v_pk_mul_f32 v[132:133], v[2:3], v[98:99]
    dd 0xcc284086, 0x1a02c104    ; 043bc: v_pk_mul_f32 v[134:135], v[4:5], v[96:97]
    dd 0xcc28403e, 0x1a02c53e    ; 043c4: v_pk_mul_f32 v[62:63], v[62:63], v[98:99]
    dd 0xcc284018, 0x1a02c118    ; 043cc: v_pk_mul_f32 v[24:25], v[24:25], v[96:97]
    dd 0x06042f16    ; 043d4: v_add_f32_e32 v2, v22, v23
    dd 0xc9083f1e, 0x03044320    ; 043d8: v_dual_add_f32 v3, v30, v31 :: v_dual_add_f32 v4, v32, v33
    dd 0x060a4b24    ; 043e0: v_add_f32_e32 v5, v36, v37
    dd 0xbf870193    ; 043e4: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf104128, 0x00290102, 0x02000616    ; 043e8: v_dual_add_f32 v22, v40, v41 :: v_dual_add_f32 v2, v2, v6
    dd 0x06063903    ; 043f4: v_add_f32_e32 v3, v3, v28
    dd 0xbf870193    ; 043f8: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xc9081104, 0x04044505    ; 043fc: v_dual_add_f32 v4, v4, v8 :: v_dual_add_f32 v5, v5, v34
    dd 0x060c4d16    ; 04404: v_add_f32_e32 v6, v22, v38
    dd 0xbf870193    ; 04408: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xc9080f02, 0x02023b03    ; 0440c: v_dual_add_f32 v2, v2, v7 :: v_dual_add_f32 v3, v3, v29
    dd 0xc9081304, 0x04044705    ; 04414: v_dual_add_f32 v4, v4, v9 :: v_dual_add_f32 v5, v5, v35
    dd 0xbf870193    ; 0441c: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x060c4f06    ; 04420: v_add_f32_e32 v6, v6, v39
    dd 0xc9089702, 0x02031303    ; 04424: v_dual_add_f32 v2, v2, v75 :: v_dual_add_f32 v3, v3, v137
    dd 0xbf870193    ; 0442c: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xc9091104, 0x04051505    ; 04430: v_dual_add_f32 v4, v4, v136 :: v_dual_add_f32 v5, v5, v138
    dd 0x060f1f06    ; 04438: v_add_f32_e32 v7, v6, v143
    dd 0x06106732    ; 0443c: v_add_f32_e32 v8, v50, v51
    dd 0x0612773a    ; 04440: v_add_f32_e32 v9, v58, v59
    dd 0xbf870234    ; 04444: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_2) | instid1(VALU_DEP_4)
    dd 0xd76d0002, 0x02020902    ; 04448: v_cvt_pk_bf16_f32 v2, v2, v4
    dd 0xd76d0006, 0x02020b03    ; 04450: v_cvt_pk_bf16_f32 v6, v3, v5
    dd 0x0606cb64    ; 04458: v_add_f32_e32 v3, v100, v101
    dd 0xc9086108, 0x04046d09    ; 0445c: v_dual_add_f32 v4, v8, v48 :: v_dual_add_f32 v5, v9, v54
    dd 0xbf8704a4    ; 04464: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x364004ff, 0xffff0000    ; 04468: v_and_b32_e32 v32, 0xffff0000, v2
    dd 0xbe8200ff, 0xffff0000    ; 04470: s_mov_b32 s2, 0xffff0000
    dd 0xcf452090, 0x00060002, 0x2140061f    ; 04478: v_dual_lshlrev_b32 v31, 16, v6 :: v_dual_bitop2_b32 v33, s2, v6 bitop3:0x40
    dd 0xbf8701a3    ; 04484: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xcf444090, 0x00020104, 0x1600311e    ; 04488: v_dual_lshlrev_b32 v30, 16, v2 :: v_dual_add_f32 v22, v4, v49
    dd 0x062e6f05    ; 04494: v_add_f32_e32 v23, v5, v55
    dd 0xcc284004, 0x1a024112    ; 04498: v_pk_mul_f32 v[4:5], v[18:19], v[32:33]
    dd 0x06067903    ; 044a0: v_add_f32_e32 v3, v3, v60
    dd 0xbf870214    ; 044a4: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xcc284008, 0x1a023d12    ; 044a8: v_pk_mul_f32 v[8:9], v[18:19], v[30:31]
    dd 0xc9092316, 0x16172117    ; 044b0: v_dual_add_f32 v22, v22, v145 :: v_dual_add_f32 v23, v23, v144
    dd 0xbf870214    ; 044b8: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x06960b04    ; 044bc: v_add_f32_e32 v75, v4, v5
    dd 0x06087b03    ; 044c0: v_add_f32_e32 v4, v3, v61
    dd 0xbf870254    ; 044c4: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_4) | instid1(VALU_DEP_4)
    dd 0x07101308    ; 044c8: v_add_f32_e32 v136, v8, v9
    dd 0x060ad368    ; 044cc: v_add_f32_e32 v5, v104, v105
    dd 0xd76d0003, 0x02022f07    ; 044d0: v_cvt_pk_bf16_f32 v3, v7, v23
    dd 0x0610db6c    ; 044d8: v_add_f32_e32 v8, v108, v109
    dd 0x06092504    ; 044dc: v_add_f32_e32 v4, v4, v146
    dd 0xcf104170, 0x00710105, 0x05006609    ; 044e0: v_dual_add_f32 v9, v112, v113 :: v_dual_add_f32 v5, v5, v102
    dd 0xbe8200ff, 0xffff0000    ; 044ec: s_mov_b32 s2, 0xffff0000
    dd 0xbf870199    ; 044f4: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf452090, 0x00030002, 0x24400322    ; 044f8: v_dual_lshlrev_b32 v34, 16, v3 :: v_dual_bitop2_b32 v36, s2, v3 bitop3:0x40
    dd 0xd76d0007, 0x02020916    ; 04504: v_cvt_pk_bf16_f32 v7, v22, v4
    dd 0xbf870003    ; 0450c: s_delay_alu instid0(VALU_DEP_3)
    dd 0xc908d508, 0x0404cf05    ; 04510: v_dual_add_f32 v4, v8, v106 :: v_dual_add_f32 v5, v5, v103
    dd 0xcf104109, 0x006e0174, 0x16007508    ; 04518: v_dual_add_f32 v8, v9, v110 :: v_dual_add_f32 v22, v116, v117
    dd 0xbe8200ff, 0xffff0000    ; 04524: s_mov_b32 s2, 0xffff0000
    dd 0xbf870483    ; 0452c: s_delay_alu instid0(VALU_DEP_3) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x00070002, 0x25400723    ; 04530: v_dual_lshlrev_b32 v35, 16, v7 :: v_dual_bitop2_b32 v37, s2, v7 bitop3:0x40
    dd 0xbf870233    ; 0453c: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(VALU_DEP_4)
    dd 0x062f2f05    ; 04540: v_add_f32_e32 v23, v5, v151
    dd 0x0638d704    ; 04544: v_add_f32_e32 v28, v4, v107
    dd 0x063adf08    ; 04548: v_add_f32_e32 v29, v8, v111
    dd 0xcc284004, 0x1a024912    ; 0454c: v_pk_mul_f32 v[4:5], v[18:19], v[36:37]
    dd 0xcc284008, 0x1a024512    ; 04554: v_pk_mul_f32 v[8:9], v[18:19], v[34:35]
    dd 0x062ce516    ; 0455c: v_add_f32_e32 v22, v22, v114
    dd 0xbf870214    ; 04560: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xc909351c, 0x1c1d331d    ; 04564: v_dual_add_f32 v28, v28, v154 :: v_dual_add_f32 v29, v29, v153
    dd 0x07120b04    ; 0456c: v_add_f32_e32 v137, v4, v5
    dd 0xbf870223    ; 04570: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0xc9081308, 0x8a04e716    ; 04574: v_dual_add_f32 v138, v8, v9 :: v_dual_add_f32 v5, v22, v115
    dd 0x0610f77a    ; 0457c: v_add_f32_e32 v8, v122, v123
    dd 0xd76d0004, 0x02023b17    ; 04580: v_cvt_pk_bf16_f32 v4, v23, v29
    dd 0xc9090380, 0x09170f86    ; 04588: v_dual_add_f32 v9, v128, v129 :: v_dual_add_f32 v22, v134, v135
    dd 0xbf870193    ; 04590: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf104105, 0x009b0108, 0x17007805    ; 04594: v_dual_add_f32 v5, v5, v155 :: v_dual_add_f32 v23, v8, v120
    dd 0x365008ff, 0xffff0000    ; 045a0: v_and_b32_e32 v40, 0xffff0000, v4
    dd 0xbf870193    ; 045a8: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xc922fd09, 0x09260890    ; 045ac: v_dual_add_f32 v9, v9, v126 :: v_dual_lshlrev_b32 v38, 16, v4
    dd 0xd76d0008, 0x02020b1c    ; 045b4: v_cvt_pk_bf16_f32 v8, v28, v5
    dd 0xbf870194    ; 045bc: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xc908f317, 0x05170916    ; 045c0: v_dual_add_f32 v5, v23, v121 :: v_dual_add_f32 v22, v22, v132
    dd 0xc9083318, 0x1c08ff09    ; 045c8: v_dual_add_f32 v28, v24, v25 :: v_dual_add_f32 v9, v9, v127
    dd 0xbe8200ff, 0xffff0000    ; 045d0: s_mov_b32 s2, 0xffff0000
    dd 0xbf870483    ; 045d8: s_delay_alu instid0(VALU_DEP_3) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x00080002, 0x29400827    ; 045dc: v_dual_lshlrev_b32 v39, 16, v8 :: v_dual_bitop2_b32 v41, s2, v8 bitop3:0x40
    dd 0xbf870193    ; 045e8: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf104105, 0x00a00116, 0x1d008505    ; 045ec: v_dual_add_f32 v5, v5, v160 :: v_dual_add_f32 v29, v22, v133
    dd 0x06134509    ; 045f8: v_add_f32_e32 v9, v9, v162
    dd 0xbf870213    ; 045fc: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xcc284016, 0x1a025112    ; 04600: v_pk_mul_f32 v[22:23], v[18:19], v[40:41]
    dd 0xcc284018, 0x1a024d12    ; 04608: v_pk_mul_f32 v[24:25], v[18:19], v[38:39]
    dd 0xbf870194    ; 04610: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf10411c, 0x003e011d, 0x3000a11c    ; 04614: v_dual_add_f32 v28, v28, v62 :: v_dual_add_f32 v48, v29, v161
    dd 0xca080140, 0x1d782f16    ; 04620: v_dual_mov_b32 v29, v64 :: v_dual_add_f32 v120, v22, v23
    dd 0xbf870193    ; 04628: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x06f23318    ; 0462c: v_add_f32_e32 v121, v24, v25
    dd 0x06307f1c    ; 04630: v_add_f32_e32 v24, v28, v63
    dd 0xbf870004    ; 04634: s_delay_alu instid0(VALU_DEP_4)
    dd 0xd76d0005, 0x02026105    ; 04638: v_cvt_pk_bf16_f32 v5, v5, v48
    dd 0xca100138, 0x1c16011a    ; 04640: v_dual_mov_b32 v28, v56 :: v_dual_mov_b32 v23, v26
    dd 0x7e2c0334    ; 04648: v_mov_b32_e32 v22, v52
    dd 0xbe8200ff, 0xffff0000    ; 0464c: s_mov_b32 s2, 0xffff0000
    dd 0xbf870483    ; 04654: s_delay_alu instid0(VALU_DEP_3) | instid1(SALU_CYCLE_1)
    dd 0xcf112118, 0x00a30002, 0x3040051a    ; 04658: v_dual_add_f32 v26, v24, v163 :: v_dual_bitop2_b32 v48, s2, v5 bitop3:0x40
    dd 0xbf870003    ; 04664: s_delay_alu instid0(VALU_DEP_3)
    dd 0xcc284018, 0x1a02891c    ; 04668: v_pk_mul_f32 v[24:25], v[28:29], v[68:69]
    dd 0xcc284032, 0x1a02911c    ; 04670: v_pk_mul_f32 v[50:51], v[28:29], v[72:73]
    dd 0xcc284036, 0x1a028516    ; 04678: v_pk_mul_f32 v[54:55], v[22:23], v[66:67]
    dd 0xcc28403a, 0x1a028d16    ; 04680: v_pk_mul_f32 v[58:59], v[22:23], v[70:71]
    dd 0xcc28403c, 0x1a029d1c    ; 04688: v_pk_mul_f32 v[60:61], v[28:29], v[78:79]
    dd 0xcc28403e, 0x1a029916    ; 04690: v_pk_mul_f32 v[62:63], v[22:23], v[76:77]
    dd 0xcc284064, 0x1a02a51c    ; 04698: v_pk_mul_f32 v[100:101], v[28:29], v[82:83]
    dd 0xcc284066, 0x1a02a116    ; 046a0: v_pk_mul_f32 v[102:103], v[22:23], v[80:81]
    dd 0xcc284068, 0x1a02ad1c    ; 046a8: v_pk_mul_f32 v[104:105], v[28:29], v[86:87]
    dd 0xcc28406a, 0x1a02a916    ; 046b0: v_pk_mul_f32 v[106:107], v[22:23], v[84:85]
    dd 0xcc28406c, 0x1a02b51c    ; 046b8: v_pk_mul_f32 v[108:109], v[28:29], v[90:91]
    dd 0xcc28406e, 0x1a02b116    ; 046c0: v_pk_mul_f32 v[110:111], v[22:23], v[88:89]
    dd 0xcc284070, 0x1a02bd1c    ; 046c8: v_pk_mul_f32 v[112:113], v[28:29], v[94:95]
    dd 0xcc284072, 0x1a02b916    ; 046d0: v_pk_mul_f32 v[114:115], v[22:23], v[92:93]
    dd 0xcc28401c, 0x1a02c51c    ; 046d8: v_pk_mul_f32 v[28:29], v[28:29], v[98:99]
    dd 0xcc284074, 0x1a02c116    ; 046e0: v_pk_mul_f32 v[116:117], v[22:23], v[96:97]
    dd 0x062c6f36    ; 046e8: v_add_f32_e32 v22, v54, v55
    dd 0x062e773a    ; 046ec: v_add_f32_e32 v23, v58, v59
    dd 0x06627f3e    ; 046f0: v_add_f32_e32 v49, v62, v63
    dd 0x0668cf66    ; 046f4: v_add_f32_e32 v52, v102, v103
    dd 0x066cd76a    ; 046f8: v_add_f32_e32 v54, v106, v107
    dd 0xbf870214    ; 046fc: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xc9083116, 0x16166517    ; 04700: v_dual_add_f32 v22, v22, v24 :: v_dual_add_f32 v23, v23, v50
    dd 0x06307931    ; 04708: v_add_f32_e32 v24, v49, v60
    dd 0xbf870214    ; 0470c: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x0662c934    ; 04710: v_add_f32_e32 v49, v52, v100
    dd 0x0664d136    ; 04714: v_add_f32_e32 v50, v54, v104
    dd 0xbf870214    ; 04718: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xc9083316, 0x16166717    ; 0471c: v_dual_add_f32 v22, v22, v25 :: v_dual_add_f32 v23, v23, v51
    dd 0x06307b18    ; 04724: v_add_f32_e32 v24, v24, v61
    dd 0xbf870214    ; 04728: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x0632cb31    ; 0472c: v_add_f32_e32 v25, v49, v101
    dd 0x0662d332    ; 04730: v_add_f32_e32 v49, v50, v105
    dd 0xbf870194    ; 04734: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xc9091716, 0x16171917    ; 04738: v_dual_add_f32 v22, v22, v139 :: v_dual_add_f32 v23, v23, v140
    dd 0xc9092718, 0x18192919    ; 04740: v_dual_add_f32 v24, v24, v147 :: v_dual_add_f32 v25, v25, v148
    dd 0xbf870193    ; 04748: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf104131, 0x009c016e, 0x31006f37    ; 0474c: v_dual_add_f32 v55, v49, v156 :: v_dual_add_f32 v49, v110, v111
    dd 0xd76d0016, 0x02022f16    ; 04758: v_cvt_pk_bf16_f32 v22, v22, v23
    dd 0x0664e772    ; 04760: v_add_f32_e32 v50, v114, v115
    dd 0xbf8704b4    ; 04764: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xd76d0017, 0x02023318    ; 04768: v_cvt_pk_bf16_f32 v23, v24, v25
    dd 0xd76d0009, 0x02023509    ; 04770: v_cvt_pk_bf16_f32 v9, v9, v26
    dd 0xbe8200ff, 0xffff0000    ; 04778: s_mov_b32 s2, 0xffff0000
    dd 0xcf112131, 0x006c0002, 0x3a401618    ; 04780: v_dual_add_f32 v24, v49, v108 :: v_dual_bitop2_b32 v58, s2, v22 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 0478c: s_mov_b32 s2, 0xffff0000
    dd 0xbf870119    ; 04794: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcf452090, 0x00160002, 0x36401738    ; 04798: v_dual_lshlrev_b32 v56, 16, v22 :: v_dual_bitop2_b32 v54, s2, v23 bitop3:0x40
    dd 0xcf444090, 0x00170118, 0x18006d34    ; 047a4: v_dual_lshlrev_b32 v52, 16, v23 :: v_dual_add_f32 v24, v24, v109
    dd 0xc908e132, 0x191aeb74    ; 047b0: v_dual_add_f32 v25, v50, v112 :: v_dual_add_f32 v26, v116, v117
    dd 0xbe8200ff, 0xffff0000    ; 047b8: s_mov_b32 s2, 0xffff0000
    dd 0xbf870199    ; 047c0: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf452090, 0x00090002, 0x31400933    ; 047c4: v_dual_lshlrev_b32 v51, 16, v9 :: v_dual_bitop2_b32 v49, s2, v9 bitop3:0x40
    dd 0x06313b18    ; 047d0: v_add_f32_e32 v24, v24, v157
    dd 0xbf870193    ; 047d4: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xc908e319, 0x191a391a    ; 047d8: v_dual_add_f32 v25, v25, v113 :: v_dual_add_f32 v26, v26, v28
    dd 0xcc28403c, 0x1a026112    ; 047e0: v_pk_mul_f32 v[60:61], v[18:19], v[48:49]
    dd 0x30640a90    ; 047e8: v_lshlrev_b32_e32 v50, 16, v5
    dd 0xbf870214    ; 047ec: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd76d0018, 0x02023137    ; 047f0: v_cvt_pk_bf16_f32 v24, v55, v24
    dd 0xc9094919, 0x191a3b1a    ; 047f8: v_dual_add_f32 v25, v25, v164 :: v_dual_add_f32 v26, v26, v29
    dd 0xbf870214    ; 04800: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x06c87b3c    ; 04804: v_add_f32_e32 v100, v60, v61
    dd 0xcc284012, 0x1a026512    ; 04808: v_pk_mul_f32 v[18:19], v[18:19], v[50:51]
    dd 0xbe8200ff, 0xffff0000    ; 04810: s_mov_b32 s2, 0xffff0000
    dd 0xbf8701a9    ; 04818: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xcf452090, 0x00180002, 0x3e40183c    ; 0481c: v_dual_lshlrev_b32 v60, 16, v24 :: v_dual_bitop2_b32 v62, s2, v24 bitop3:0x40
    dd 0xcf10811a, 0x00a50139, 0x4000001c    ; 04828: v_dual_add_f32 v28, v26, v165 :: v_dual_mov_b32 v64, v57
    dd 0xc9102712, 0x651a0135    ; 04834: v_dual_add_f32 v101, v18, v19 :: v_dual_mov_b32 v26, v53
    dd 0xbf870192    ; 0483c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd76d0019, 0x02023919    ; 04840: v_cvt_pk_bf16_f32 v25, v25, v28
    dd 0xcc284012, 0x1a028940    ; 04848: v_pk_mul_f32 v[18:19], v[64:65], v[68:69]
    dd 0xcc28401c, 0x1a029140    ; 04850: v_pk_mul_f32 v[28:29], v[64:65], v[72:73]
    dd 0xbf870004    ; 04858: s_delay_alu instid0(VALU_DEP_4)
    dd 0xcc284042, 0x1a02851a    ; 0485c: v_pk_mul_f32 v[66:67], v[26:27], v[66:67]
    dd 0xcc284044, 0x1a028d1a    ; 04864: v_pk_mul_f32 v[68:69], v[26:27], v[70:71]
    dd 0xcc284046, 0x1a029d40    ; 0486c: v_pk_mul_f32 v[70:71], v[64:65], v[78:79]
    dd 0xcc284048, 0x1a02991a    ; 04874: v_pk_mul_f32 v[72:73], v[26:27], v[76:77]
    dd 0xcc28404c, 0x1a02a540    ; 0487c: v_pk_mul_f32 v[76:77], v[64:65], v[82:83]
    dd 0xcc28404e, 0x1a02a11a    ; 04884: v_pk_mul_f32 v[78:79], v[26:27], v[80:81]
    dd 0xcc284050, 0x1a02ad40    ; 0488c: v_pk_mul_f32 v[80:81], v[64:65], v[86:87]
    dd 0xcc284052, 0x1a02a91a    ; 04894: v_pk_mul_f32 v[82:83], v[26:27], v[84:85]
    dd 0xcc284054, 0x1a02b540    ; 0489c: v_pk_mul_f32 v[84:85], v[64:65], v[90:91]
    dd 0xcc284056, 0x1a02b11a    ; 048a4: v_pk_mul_f32 v[86:87], v[26:27], v[88:89]
    dd 0xcc284058, 0x1a02bd40    ; 048ac: v_pk_mul_f32 v[88:89], v[64:65], v[94:95]
    dd 0xcc28405a, 0x1a02b91a    ; 048b4: v_pk_mul_f32 v[90:91], v[26:27], v[92:93]
    dd 0xcc284040, 0x1a02c540    ; 048bc: v_pk_mul_f32 v[64:65], v[64:65], v[98:99]
    dd 0xcc28401a, 0x1a02c11a    ; 048c4: v_pk_mul_f32 v[26:27], v[26:27], v[96:97]
    dd 0xcf104142, 0x00430144, 0x37004535    ; 048cc: v_dual_add_f32 v53, v66, v67 :: v_dual_add_f32 v55, v68, v69
    dd 0xcf104148, 0x0049014e, 0x3b004f39    ; 048d8: v_dual_add_f32 v57, v72, v73 :: v_dual_add_f32 v59, v78, v79
    dd 0x067aa752    ; 048e4: v_add_f32_e32 v61, v82, v83
    dd 0x067eaf56    ; 048e8: v_add_f32_e32 v63, v86, v87
    dd 0x0684b75a    ; 048ec: v_add_f32_e32 v66, v90, v91
    dd 0xcf10411a, 0x001b0135, 0x1200121a    ; 048f0: v_dual_add_f32 v26, v26, v27 :: v_dual_add_f32 v18, v53, v18
    dd 0xc9083937, 0x1b1c8d39    ; 048fc: v_dual_add_f32 v27, v55, v28 :: v_dual_add_f32 v28, v57, v70
    dd 0x066a993b    ; 04904: v_add_f32_e32 v53, v59, v76
    dd 0x066ea13d    ; 04908: v_add_f32_e32 v55, v61, v80
    dd 0x0672a93f    ; 0490c: v_add_f32_e32 v57, v63, v84
    dd 0x0676b142    ; 04910: v_add_f32_e32 v59, v66, v88
    dd 0x0634811a    ; 04914: v_add_f32_e32 v26, v26, v64
    dd 0xc9082712, 0x12123b1b    ; 04918: v_dual_add_f32 v18, v18, v19 :: v_dual_add_f32 v19, v27, v29
    dd 0xc9088f1c, 0x1b1c9b35    ; 04920: v_dual_add_f32 v27, v28, v71 :: v_dual_add_f32 v28, v53, v77
    dd 0x063aa337    ; 04928: v_add_f32_e32 v29, v55, v81
    dd 0x066aab39    ; 0492c: v_add_f32_e32 v53, v57, v85
    dd 0x066eb33b    ; 04930: v_add_f32_e32 v55, v59, v89
    dd 0x0634831a    ; 04934: v_add_f32_e32 v26, v26, v65
    dd 0xc9091b12, 0x12131d13    ; 04938: v_dual_add_f32 v18, v18, v141 :: v_dual_add_f32 v19, v19, v142
    dd 0xc9092b1b, 0x1b1d2d1c    ; 04940: v_dual_add_f32 v27, v27, v149 :: v_dual_add_f32 v28, v28, v150
    dd 0x063b3d1d    ; 04948: v_add_f32_e32 v29, v29, v158
    dd 0xcf104135, 0x009f0137, 0x3700a635    ; 0494c: v_dual_add_f32 v53, v53, v159 :: v_dual_add_f32 v55, v55, v166
    dd 0x06734f1a    ; 04958: v_add_f32_e32 v57, v26, v167
    dd 0xd76d001a, 0x02022712    ; 0495c: v_cvt_pk_bf16_f32 v26, v18, v19
    dd 0xd76d001b, 0x0202391b    ; 04964: v_cvt_pk_bf16_f32 v27, v27, v28
    dd 0xbf8704c4    ; 0496c: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_3) | instid1(SALU_CYCLE_1)
    dd 0xd76d001c, 0x02026b1d    ; 04970: v_cvt_pk_bf16_f32 v28, v29, v53
    dd 0x368032ff, 0xffff0000    ; 04978: v_and_b32_e32 v64, 0xffff0000, v25
    dd 0xd76d001d, 0x02027337    ; 04980: v_cvt_pk_bf16_f32 v29, v55, v57
    dd 0xbe8200ff, 0xffff0000    ; 04988: s_mov_b32 s2, 0xffff0000
    dd 0xcf452090, 0x001a0002, 0x3b401a39    ; 04990: v_dual_lshlrev_b32 v57, 16, v26 :: v_dual_bitop2_b32 v59, s2, v26 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 0499c: s_mov_b32 s2, 0xffff0000
    dd 0xbf8704a9    ; 049a4: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x001b0002, 0x37401b35    ; 049a8: v_dual_lshlrev_b32 v53, 16, v27 :: v_dual_bitop2_b32 v55, s2, v27 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 049b4: s_mov_b32 s2, 0xffff0000
    dd 0xcf452090, 0x001c0002, 0x3f401c3d    ; 049bc: v_dual_lshlrev_b32 v61, 16, v28 :: v_dual_bitop2_b32 v63, s2, v28 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 049c8: s_mov_b32 s2, 0xffff0000
    dd 0xbf870009    ; 049d0: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf452090, 0x001d0002, 0x41401d43    ; 049d4: v_dual_lshlrev_b32 v67, 16, v29 :: v_dual_bitop2_b32 v65, s2, v29 bitop3:0x40
    dd 0x30843290    ; 049e0: v_lshlrev_b32_e32 v66, 16, v25
    dd 0xcc284012, 0x1a027514    ; 049e4: v_pk_mul_f32 v[18:19], v[20:21], v[58:59]
    dd 0xcc284044, 0x1a027114    ; 049ec: v_pk_mul_f32 v[68:69], v[20:21], v[56:57]
    dd 0xcc284046, 0x1a026d14    ; 049f4: v_pk_mul_f32 v[70:71], v[20:21], v[54:55]
    dd 0xcc284048, 0x1a026914    ; 049fc: v_pk_mul_f32 v[72:73], v[20:21], v[52:53]
    dd 0xcc28404c, 0x1a027d14    ; 04a04: v_pk_mul_f32 v[76:77], v[20:21], v[62:63]
    dd 0xcc28404e, 0x1a027914    ; 04a0c: v_pk_mul_f32 v[78:79], v[20:21], v[60:61]
    dd 0xcc284050, 0x1a028114    ; 04a14: v_pk_mul_f32 v[80:81], v[20:21], v[64:65]
    dd 0xcc284014, 0x1a028514    ; 04a1c: v_pk_mul_f32 v[20:21], v[20:21], v[66:67]
    dd 0xcf10414b, 0x00120188, 0x44004412    ; 04a24: v_dual_add_f32 v18, v75, v18 :: v_dual_add_f32 v68, v136, v68
    dd 0xcf104189, 0x0046018a, 0x48004846    ; 04a30: v_dual_add_f32 v70, v137, v70 :: v_dual_add_f32 v72, v138, v72
    dd 0xc9089978, 0x4b4c9d79    ; 04a3c: v_dual_add_f32 v75, v120, v76 :: v_dual_add_f32 v76, v121, v78
    dd 0x069ca164    ; 04a44: v_add_f32_e32 v78, v100, v80
    dd 0xbf870214    ; 04a48: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xcf104165, 0x00140112, 0x12001314    ; 04a4c: v_dual_add_f32 v20, v101, v20 :: v_dual_add_f32 v18, v18, v19
    dd 0xc9088b44, 0x13448f46    ; 04a58: v_dual_add_f32 v19, v68, v69 :: v_dual_add_f32 v68, v70, v71
    dd 0x068a9348    ; 04a60: v_add_f32_e32 v69, v72, v73
    dd 0xc9089b4b, 0x46469f4c    ; 04a64: v_dual_add_f32 v70, v75, v77 :: v_dual_add_f32 v71, v76, v79
    dd 0x0690a34e    ; 04a6c: v_add_f32_e32 v72, v78, v81
    dd 0x062a2b14    ; 04a70: v_add_f32_e32 v21, v20, v21
    dd 0xd76d0012, 0x02022513    ; 04a74: v_cvt_pk_bf16_f32 v18, v19, v18
    dd 0xd76d0013, 0x02028945    ; 04a7c: v_cvt_pk_bf16_f32 v19, v69, v68
    dd 0xd76d0014, 0x02028d47    ; 04a84: v_cvt_pk_bf16_f32 v20, v71, v70
    dd 0xbf870004    ; 04a8c: s_delay_alu instid0(VALU_DEP_4)
    dd 0xd76d0015, 0x02029115    ; 04a90: v_cvt_pk_bf16_f32 v21, v21, v72
    dd 0xbfa30016    ; 04a98: s_cbranch_vccz 22
    dd 0xa9841604    ; 04a9c: s_add_nc_u64 s[4:5], s[4:5], s[22:23]
    dd 0xa9861838    ; 04aa0: s_add_nc_u64 s[6:7], s[56:57], s[24:25]
    dd 0x50890404    ; 04aa4: v_add_nc_u64_e32 v[68:69], s[4:5], v[130:131]
    dd 0x508d0406    ; 04aa8: v_add_nc_u64_e32 v[70:71], s[6:7], v[130:131]
    dd 0xbf881f9f    ; 04aac: s_wait_alu depctr_va_vdst(1)
    dd 0xbf850003    ; 04ab0: s_clause 0x3
    dd 0xee07407c, 0x01000000, 0x00000044    ; 04ab4: global_store_b128 v[68:69], v[2:5], off
    dd 0xee07407c, 0x03000000, 0x00280044    ; 04ac0: global_store_b128 v[68:69], v[6:9], off offset:10240
    dd 0xee07407c, 0x0b000000, 0x00500044    ; 04acc: global_store_b128 v[68:69], v[22:25], off offset:20480
    dd 0xee07407c, 0x0d000000, 0x00780044    ; 04ad8: global_store_b128 v[68:69], v[26:29], off offset:30720
    dd 0xbf880f9f    ; 04ae4: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x09000000, 0x00000046    ; 04ae8: global_store_b128 v[70:71], v[18:21], off
    dd 0xbfc50001    ; 04af4: s_wait_xcnt 0x1
    dd 0xbf88ff87    ; 04af8: s_wait_alu depctr_vm_vsrc(1)
    dd 0xc8c64120, 0x44444321    ; 04afc: v_dual_mul_f32 v68, v32, v32 :: v_dual_mul_f32 v69, v33, v33
    dd 0xc8c6753a, 0x3a3a773b    ; 04b04: v_dual_mul_f32 v58, v58, v58 :: v_dual_mul_f32 v59, v59, v59
    dd 0xbfc50000    ; 04b0c: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 04b10: s_wait_alu depctr_vm_vsrc(0)
    dd 0xc8c63d1e, 0x46463f1f    ; 04b14: v_dual_mul_f32 v70, v30, v30 :: v_dual_mul_f32 v71, v31, v31
    dd 0xc8c67138, 0x38387339    ; 04b1c: v_dual_mul_f32 v56, v56, v56 :: v_dual_mul_f32 v57, v57, v57
    dd 0xc8c64924, 0x48484b25    ; 04b24: v_dual_mul_f32 v72, v36, v36 :: v_dual_mul_f32 v73, v37, v37
    dd 0xc8c66d36, 0x36366f37    ; 04b2c: v_dual_mul_f32 v54, v54, v54 :: v_dual_mul_f32 v55, v55, v55
    dd 0xc8c64522, 0x4b4c4723    ; 04b34: v_dual_mul_f32 v75, v34, v34 :: v_dual_mul_f32 v76, v35, v35
    dd 0xc8c66934, 0x34346b35    ; 04b3c: v_dual_mul_f32 v52, v52, v52 :: v_dual_mul_f32 v53, v53, v53
    dd 0xc8c65128, 0x28285329    ; 04b44: v_dual_mul_f32 v40, v40, v40 :: v_dual_mul_f32 v41, v41, v41
    dd 0xc8c67d3e, 0x3e3e7f3f    ; 04b4c: v_dual_mul_f32 v62, v62, v62 :: v_dual_mul_f32 v63, v63, v63
    dd 0xc8c64d26, 0x26264f27    ; 04b54: v_dual_mul_f32 v38, v38, v38 :: v_dual_mul_f32 v39, v39, v39
    dd 0xc8c6793c, 0x3c3c7b3d    ; 04b5c: v_dual_mul_f32 v60, v60, v60 :: v_dual_mul_f32 v61, v61, v61
    dd 0xcf451090, 0x00140090, 0x1e00121f    ; 04b64: v_dual_lshlrev_b32 v31, 16, v20 :: v_dual_lshlrev_b32 v30, 16, v18
    dd 0x364228ff, 0xffff0000    ; 04b70: v_and_b32_e32 v33, 0xffff0000, v20
    dd 0xbe8200ff, 0xffff0000    ; 04b78: s_mov_b32 s2, 0xffff0000
    dd 0xbf870009    ; 04b80: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf0d2130, 0x00300002, 0x20401230    ; 04b84: v_dual_mul_f32 v48, v48, v48 :: v_dual_bitop2_b32 v32, s2, v18 bitop3:0x40
    dd 0xc8c66331, 0x31408140    ; 04b90: v_dual_mul_f32 v49, v49, v49 :: v_dual_mul_f32 v64, v64, v64
    dd 0xc8c68341, 0x41326532    ; 04b98: v_dual_mul_f32 v65, v65, v65 :: v_dual_mul_f32 v50, v50, v50
    dd 0xc8c66733, 0x33428542    ; 04ba0: v_dual_mul_f32 v51, v51, v51 :: v_dual_mul_f32 v66, v66, v66
    dd 0xcf0d1143, 0x00430090, 0x23001543    ; 04ba8: v_dual_mul_f32 v67, v67, v67 :: v_dual_lshlrev_b32 v35, 16, v21
    dd 0xbe8200ff, 0xffff0000    ; 04bb4: s_mov_b32 s2, 0xffff0000
    dd 0xbf8704a9    ; 04bbc: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x00130002, 0x25401522    ; 04bc0: v_dual_lshlrev_b32 v34, 16, v19 :: v_dual_bitop2_b32 v37, s2, v21 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 04bcc: s_mov_b32 s2, 0xffff0000
    dd 0xcf112144, 0x00460002, 0x24401344    ; 04bd4: v_dual_add_f32 v68, v68, v70 :: v_dual_bitop2_b32 v36, s2, v19 bitop3:0x40
    dd 0x068c9748    ; 04be0: v_add_f32_e32 v70, v72, v75
    dd 0x064c4d28    ; 04be4: v_add_f32_e32 v38, v40, v38
    dd 0xcc28401e, 0x1a023d1e    ; 04be8: v_pk_mul_f32 v[30:31], v[30:31], v[30:31]
    dd 0xcc284020, 0x1a024120    ; 04bf0: v_pk_mul_f32 v[32:33], v[32:33], v[32:33]
    dd 0x06506530    ; 04bf8: v_add_f32_e32 v40, v48, v50
    dd 0xcc284022, 0x1a024522    ; 04bfc: v_pk_mul_f32 v[34:35], v[34:35], v[34:35]
    dd 0xcc284024, 0x1a024924    ; 04c04: v_pk_mul_f32 v[36:37], v[36:37], v[36:37]
    dd 0xcf104144, 0x00470146, 0x32004c30    ; 04c0c: v_dual_add_f32 v48, v68, v71 :: v_dual_add_f32 v50, v70, v76
    dd 0x064c4f26    ; 04c18: v_add_f32_e32 v38, v38, v39
    dd 0xcc29401e, 0x1a02411e    ; 04c1c: v_pk_add_f32 v[30:31], v[30:31], v[32:33]
    dd 0x064e6728    ; 04c24: v_add_f32_e32 v39, v40, v51
    dd 0xcc294020, 0x1a024922    ; 04c28: v_pk_add_f32 v[32:33], v[34:35], v[36:37]
    dd 0x06446145    ; 04c30: v_add_f32_e32 v34, v69, v48
    dd 0x06466549    ; 04c34: v_add_f32_e32 v35, v73, v50
    dd 0x06484d29    ; 04c38: v_add_f32_e32 v36, v41, v38
    dd 0xc9104f31, 0x2526011e    ; 04c3c: v_dual_add_f32 v37, v49, v39 :: v_dual_mov_b32 v38, v30
    dd 0xbf870214    ; 04c44: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x06447122    ; 04c48: v_add_f32_e32 v34, v34, v56
    dd 0x06466923    ; 04c4c: v_add_f32_e32 v35, v35, v52
    dd 0xbf870213    ; 04c50: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xc9087924, 0x24248525    ; 04c54: v_dual_add_f32 v36, v36, v60 :: v_dual_add_f32 v37, v37, v66
    dd 0x7e4c02e9, 0x00000026    ; 04c5c: v_mov_b32_dpp v38, v38 dpp8:[0,0,0,0,0,0,0,0]
    dd 0xbf870214    ; 04c64: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x0644453a    ; 04c68: v_add_f32_e32 v34, v58, v34
    dd 0x06464736    ; 04c6c: v_add_f32_e32 v35, v54, v35
    dd 0xbf870194    ; 04c70: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xc908493e, 0x24244b40    ; 04c74: v_dual_add_f32 v36, v62, v36 :: v_dual_add_f32 v37, v64, v37
    dd 0xcf104080, 0x00260122, 0x22003926    ; 04c7c: v_dual_add_f32 v38, 0, v38 :: v_dual_add_f32 v34, v34, v57
    dd 0xbf870193    ; 04c88: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x06466b23    ; 04c8c: v_add_f32_e32 v35, v35, v53
    dd 0xc9087b24, 0x24248725    ; 04c90: v_dual_add_f32 v36, v36, v61 :: v_dual_add_f32 v37, v37, v67
    dd 0x7e4e031f    ; 04c98: v_mov_b32_e32 v39, v31
    dd 0xbf870214    ; 04c9c: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x0644453b    ; 04ca0: v_add_f32_e32 v34, v59, v34
    dd 0x06464737    ; 04ca4: v_add_f32_e32 v35, v55, v35
    dd 0xbf870214    ; 04ca8: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xc908493f, 0x24244b41    ; 04cac: v_dual_add_f32 v36, v63, v36 :: v_dual_add_f32 v37, v65, v37
    dd 0x7e4e02e9, 0x00000027    ; 04cb4: v_mov_b32_dpp v39, v39 dpp8:[0,0,0,0,0,0,0,0]
    dd 0xca100120, 0x28280121    ; 04cbc: v_dual_mov_b32 v40, v32 :: v_dual_mov_b32 v41, v33
    dd 0xca10011e, 0x3030011f    ; 04cc4: v_dual_mov_b32 v48, v30 :: v_dual_mov_b32 v49, v31
    dd 0xbf870193    ; 04ccc: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x064c4f26    ; 04cd0: v_add_f32_e32 v38, v38, v39
    dd 0x7e5002e9, 0x00000028    ; 04cd4: v_mov_b32_dpp v40, v40 dpp8:[0,0,0,0,0,0,0,0]
    dd 0xbf870214    ; 04cdc: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x7e5202e9, 0x00000029    ; 04ce0: v_mov_b32_dpp v41, v41 dpp8:[0,0,0,0,0,0,0,0]
    dd 0x7e6002e9, 0x24924930    ; 04ce8: v_mov_b32_dpp v48, v48 dpp8:[1,1,1,1,1,1,1,1]
    dd 0x7e6202e9, 0x24924931    ; 04cf0: v_mov_b32_dpp v49, v49 dpp8:[1,1,1,1,1,1,1,1]
    dd 0xbf870194    ; 04cf8: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xca080120, 0x27285080    ; 04cfc: v_dual_mov_b32 v39, v32 :: v_dual_add_f32 v40, 0, v40
    dd 0xcf204121, 0x00000126, 0x26003032    ; 04d04: v_dual_mov_b32 v50, v33 :: v_dual_add_f32 v38, v38, v48
    dd 0x7e60031e    ; 04d10: v_mov_b32_e32 v48, v30
    dd 0xbf870213    ; 04d14: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x7e4e02e9, 0x24924927    ; 04d18: v_mov_b32_dpp v39, v39 dpp8:[1,1,1,1,1,1,1,1]
    dd 0x06505328    ; 04d20: v_add_f32_e32 v40, v40, v41
    dd 0xbf870234    ; 04d24: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_2) | instid1(VALU_DEP_4)
    dd 0x7e6402e9, 0x24924932    ; 04d28: v_mov_b32_dpp v50, v50 dpp8:[1,1,1,1,1,1,1,1]
    dd 0x064c6326    ; 04d30: v_add_f32_e32 v38, v38, v49
    dd 0x7e6002e9, 0x49249230    ; 04d34: v_mov_b32_dpp v48, v48 dpp8:[2,2,2,2,2,2,2,2]
    dd 0xcf20411f, 0x00000128, 0x27002729    ; 04d3c: v_dual_mov_b32 v41, v31 :: v_dual_add_f32 v39, v40, v39
    dd 0xca100120, 0x28300121    ; 04d48: v_dual_mov_b32 v40, v32 :: v_dual_mov_b32 v49, v33
    dd 0xbf870193    ; 04d50: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x064c6126    ; 04d54: v_add_f32_e32 v38, v38, v48
    dd 0x7e5202e9, 0x49249229    ; 04d58: v_mov_b32_dpp v41, v41 dpp8:[2,2,2,2,2,2,2,2]
    dd 0xbf870214    ; 04d60: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x064e6527    ; 04d64: v_add_f32_e32 v39, v39, v50
    dd 0x7e5002e9, 0x49249228    ; 04d68: v_mov_b32_dpp v40, v40 dpp8:[2,2,2,2,2,2,2,2]
    dd 0x7e6202e9, 0x49249231    ; 04d70: v_mov_b32_dpp v49, v49 dpp8:[2,2,2,2,2,2,2,2]
    dd 0x7e60031e    ; 04d78: v_mov_b32_e32 v48, v30
    dd 0xc9105326, 0x2628011f    ; 04d7c: v_dual_add_f32 v38, v38, v41 :: v_dual_mov_b32 v41, v31
    dd 0xbf870194    ; 04d84: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xc9105127, 0x27280120    ; 04d88: v_dual_add_f32 v39, v39, v40 :: v_dual_mov_b32 v40, v32
    dd 0x7e6002e9, 0x6db6db30    ; 04d90: v_mov_b32_dpp v48, v48 dpp8:[3,3,3,3,3,3,3,3]
    dd 0x7e640321    ; 04d98: v_mov_b32_e32 v50, v33
    dd 0xbf870214    ; 04d9c: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x7e5202e9, 0x6db6db29    ; 04da0: v_mov_b32_dpp v41, v41 dpp8:[3,3,3,3,3,3,3,3]
    dd 0x064e6327    ; 04da8: v_add_f32_e32 v39, v39, v49
    dd 0x7e5002e9, 0x6db6db28    ; 04dac: v_mov_b32_dpp v40, v40 dpp8:[3,3,3,3,3,3,3,3]
    dd 0x064c6126    ; 04db4: v_add_f32_e32 v38, v38, v48
    dd 0x7e6402e9, 0x6db6db32    ; 04db8: v_mov_b32_dpp v50, v50 dpp8:[3,3,3,3,3,3,3,3]
    dd 0xca10011e, 0x3030011f    ; 04dc0: v_dual_mov_b32 v48, v30 :: v_dual_mov_b32 v49, v31
    dd 0xbf8701a3    ; 04dc8: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xc9085127, 0x27265326    ; 04dcc: v_dual_add_f32 v39, v39, v40 :: v_dual_add_f32 v38, v38, v41
    dd 0x7e500320    ; 04dd4: v_mov_b32_e32 v40, v32
    dd 0x7e6002e9, 0x92492430    ; 04dd8: v_mov_b32_dpp v48, v48 dpp8:[4,4,4,4,4,4,4,4]
    dd 0xbf870214    ; 04de0: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x7e6202e9, 0x92492431    ; 04de4: v_mov_b32_dpp v49, v49 dpp8:[4,4,4,4,4,4,4,4]
    dd 0xcf108127, 0x00320121, 0x29000027    ; 04dec: v_dual_add_f32 v39, v39, v50 :: v_dual_mov_b32 v41, v33
    dd 0xbf870214    ; 04df8: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x7e5002e9, 0x92492428    ; 04dfc: v_mov_b32_dpp v40, v40 dpp8:[4,4,4,4,4,4,4,4]
    dd 0x064c6126    ; 04e04: v_add_f32_e32 v38, v38, v48
    dd 0xcf20811e, 0x0000011f, 0x32000030    ; 04e08: v_dual_mov_b32 v48, v30 :: v_dual_mov_b32 v50, v31
    dd 0xbf870194    ; 04e14: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x7e5202e9, 0x92492429    ; 04e18: v_mov_b32_dpp v41, v41 dpp8:[4,4,4,4,4,4,4,4]
    dd 0xc9085127, 0x27266326    ; 04e20: v_dual_add_f32 v39, v39, v40 :: v_dual_add_f32 v38, v38, v49
    dd 0xbf870213    ; 04e28: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x7e6002e9, 0xb6db6d30    ; 04e2c: v_mov_b32_dpp v48, v48 dpp8:[5,5,5,5,5,5,5,5]
    dd 0x7e6402e9, 0xb6db6d32    ; 04e34: v_mov_b32_dpp v50, v50 dpp8:[5,5,5,5,5,5,5,5]
    dd 0xbf870193    ; 04e3c: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xca080120, 0x28265327    ; 04e40: v_dual_mov_b32 v40, v32 :: v_dual_add_f32 v39, v39, v41
    dd 0xca080121, 0x29266126    ; 04e48: v_dual_mov_b32 v41, v33 :: v_dual_add_f32 v38, v38, v48
    dd 0x7e60031e    ; 04e50: v_mov_b32_e32 v48, v30
    dd 0x7e3c02e9, 0xffffff1e    ; 04e54: v_mov_b32_dpp v30, v30 dpp8:[7,7,7,7,7,7,7,7]
    dd 0xbf870214    ; 04e5c: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x7e5002e9, 0xb6db6d28    ; 04e60: v_mov_b32_dpp v40, v40 dpp8:[5,5,5,5,5,5,5,5]
    dd 0x7e5202e9, 0xb6db6d29    ; 04e68: v_mov_b32_dpp v41, v41 dpp8:[5,5,5,5,5,5,5,5]
    dd 0x064c6526    ; 04e70: v_add_f32_e32 v38, v38, v50
    dd 0x7e6002e9, 0xdb6db630    ; 04e74: v_mov_b32_dpp v48, v48 dpp8:[6,6,6,6,6,6,6,6]
    dd 0x7e62031f    ; 04e7c: v_mov_b32_e32 v49, v31
    dd 0x7e3e02e9, 0xffffff1f    ; 04e80: v_mov_b32_dpp v31, v31 dpp8:[7,7,7,7,7,7,7,7]
    dd 0xc9105127, 0x27280120    ; 04e88: v_dual_add_f32 v39, v39, v40 :: v_dual_mov_b32 v40, v32
    dd 0x7e4002e9, 0xffffff20    ; 04e90: v_mov_b32_dpp v32, v32 dpp8:[7,7,7,7,7,7,7,7]
    dd 0xbf870194    ; 04e98: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x7e6202e9, 0xdb6db631    ; 04e9c: v_mov_b32_dpp v49, v49 dpp8:[6,6,6,6,6,6,6,6]
    dd 0xc9086126, 0x26265327    ; 04ea4: v_dual_add_f32 v38, v38, v48 :: v_dual_add_f32 v39, v39, v41
    dd 0xbf870234    ; 04eac: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_2) | instid1(VALU_DEP_4)
    dd 0x7e5002e9, 0xdb6db628    ; 04eb0: v_mov_b32_dpp v40, v40 dpp8:[6,6,6,6,6,6,6,6]
    dd 0x7e520321    ; 04eb8: v_mov_b32_e32 v41, v33
    dd 0x7e4202e9, 0xffffff21    ; 04ebc: v_mov_b32_dpp v33, v33 dpp8:[7,7,7,7,7,7,7,7]
    dd 0x064c6326    ; 04ec4: v_add_f32_e32 v38, v38, v49
    dd 0xbf870214    ; 04ec8: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xca080122, 0x30265127    ; 04ecc: v_dual_mov_b32 v48, v34 :: v_dual_add_f32 v39, v39, v40
    dd 0x7e5202e9, 0xdb6db629    ; 04ed4: v_mov_b32_dpp v41, v41 dpp8:[6,6,6,6,6,6,6,6]
    dd 0xbf870193    ; 04edc: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf204124, 0x00000126, 0x1e001e28    ; 04ee0: v_dual_mov_b32 v40, v36 :: v_dual_add_f32 v30, v38, v30
    dd 0x7e6002e9, 0x00000030    ; 04eec: v_mov_b32_dpp v48, v48 dpp8:[0,0,0,0,0,0,0,0]
    dd 0x7e4c0323    ; 04ef4: v_mov_b32_e32 v38, v35
    dd 0xbf870214    ; 04ef8: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x064e5327    ; 04efc: v_add_f32_e32 v39, v39, v41
    dd 0x7e5002e9, 0x00000028    ; 04f00: v_mov_b32_dpp v40, v40 dpp8:[0,0,0,0,0,0,0,0]
    dd 0xbf870214    ; 04f08: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xc9083f1e, 0x1e1e6080    ; 04f0c: v_dual_add_f32 v30, v30, v31 :: v_dual_add_f32 v31, 0, v48
    dd 0x7e4c02e9, 0x00000026    ; 04f14: v_mov_b32_dpp v38, v38 dpp8:[0,0,0,0,0,0,0,0]
    dd 0xbf870194    ; 04f1c: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xc9104127, 0x20260125    ; 04f20: v_dual_add_f32 v32, v39, v32 :: v_dual_mov_b32 v39, v37
    dd 0xcf204122, 0x0000011f, 0x1f002829    ; 04f28: v_dual_mov_b32 v41, v34 :: v_dual_add_f32 v31, v31, v40
    dd 0xbf870192    ; 04f34: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf104080, 0x00260120, 0x20002126    ; 04f38: v_dual_add_f32 v38, 0, v38 :: v_dual_add_f32 v32, v32, v33
    dd 0x7e4e02e9, 0x00000027    ; 04f44: v_mov_b32_dpp v39, v39 dpp8:[0,0,0,0,0,0,0,0]
    dd 0xbf870223    ; 04f4c: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0x7e5202e9, 0x24924929    ; 04f50: v_mov_b32_dpp v41, v41 dpp8:[1,1,1,1,1,1,1,1]
    dd 0xca100124, 0x21280123    ; 04f58: v_dual_mov_b32 v33, v36 :: v_dual_mov_b32 v40, v35
    dd 0x063c411e    ; 04f60: v_add_f32_e32 v30, v30, v32
    dd 0xbf870193    ; 04f64: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xc9084f26, 0x201e531f    ; 04f68: v_dual_add_f32 v32, v38, v39 :: v_dual_add_f32 v31, v31, v41
    dd 0x7e4202e9, 0x24924921    ; 04f70: v_mov_b32_dpp v33, v33 dpp8:[1,1,1,1,1,1,1,1]
    dd 0xbf8701a4    ; 04f78: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0x7e5002e9, 0x24924928    ; 04f7c: v_mov_b32_dpp v40, v40 dpp8:[1,1,1,1,1,1,1,1]
    dd 0xca100125, 0x26260122    ; 04f84: v_dual_mov_b32 v38, v37 :: v_dual_mov_b32 v39, v34
    dd 0xcf204124, 0x0000011f, 0x1f002129    ; 04f8c: v_dual_mov_b32 v41, v36 :: v_dual_add_f32 v31, v31, v33
    dd 0xbf870193    ; 04f98: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x06405120    ; 04f9c: v_add_f32_e32 v32, v32, v40
    dd 0x7e4c02e9, 0x24924926    ; 04fa0: v_mov_b32_dpp v38, v38 dpp8:[1,1,1,1,1,1,1,1]
    dd 0xbf870214    ; 04fa8: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x7e4e02e9, 0x49249227    ; 04fac: v_mov_b32_dpp v39, v39 dpp8:[2,2,2,2,2,2,2,2]
    dd 0x7e5202e9, 0x49249229    ; 04fb4: v_mov_b32_dpp v41, v41 dpp8:[2,2,2,2,2,2,2,2]
    dd 0xca100123, 0x21280125    ; 04fbc: v_dual_mov_b32 v33, v35 :: v_dual_mov_b32 v40, v37
    dd 0xbf8701a3    ; 04fc4: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xc9084d20, 0x201e4f1f    ; 04fc8: v_dual_add_f32 v32, v32, v38 :: v_dual_add_f32 v31, v31, v39
    dd 0x7e4c0322    ; 04fd0: v_mov_b32_e32 v38, v34
    dd 0x7e4202e9, 0x49249221    ; 04fd4: v_mov_b32_dpp v33, v33 dpp8:[2,2,2,2,2,2,2,2]
    dd 0xbf870214    ; 04fdc: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x7e5002e9, 0x49249228    ; 04fe0: v_mov_b32_dpp v40, v40 dpp8:[2,2,2,2,2,2,2,2]
    dd 0xcf204124, 0x0000011f, 0x1f002927    ; 04fe8: v_dual_mov_b32 v39, v36 :: v_dual_add_f32 v31, v31, v41
    dd 0xbf870214    ; 04ff4: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x7e4c02e9, 0x6db6db26    ; 04ff8: v_mov_b32_dpp v38, v38 dpp8:[3,3,3,3,3,3,3,3]
    dd 0xc9104320, 0x20200123    ; 05000: v_dual_add_f32 v32, v32, v33 :: v_dual_mov_b32 v33, v35
    dd 0xbf870193    ; 05008: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x7e4e02e9, 0x6db6db27    ; 0500c: v_mov_b32_dpp v39, v39 dpp8:[3,3,3,3,3,3,3,3]
    dd 0xcf204125, 0x0000011f, 0x1f002629    ; 05014: v_dual_mov_b32 v41, v37 :: v_dual_add_f32 v31, v31, v38
    dd 0xbf870213    ; 05020: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x06405120    ; 05024: v_add_f32_e32 v32, v32, v40
    dd 0x7e4202e9, 0x6db6db21    ; 05028: v_mov_b32_dpp v33, v33 dpp8:[3,3,3,3,3,3,3,3]
    dd 0x7e4c0322    ; 05030: v_mov_b32_e32 v38, v34
    dd 0xbf870224    ; 05034: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0x7e5202e9, 0x6db6db29    ; 05038: v_mov_b32_dpp v41, v41 dpp8:[3,3,3,3,3,3,3,3]
    dd 0xcf10811f, 0x00270124, 0x2700001f    ; 05040: v_dual_add_f32 v31, v31, v39 :: v_dual_mov_b32 v39, v36
    dd 0x06404320    ; 0504c: v_add_f32_e32 v32, v32, v33
    dd 0xbf870224    ; 05050: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0x7e4c02e9, 0x92492426    ; 05054: v_mov_b32_dpp v38, v38 dpp8:[4,4,4,4,4,4,4,4]
    dd 0xca100123, 0x21280125    ; 0505c: v_dual_mov_b32 v33, v35 :: v_dual_mov_b32 v40, v37
    dd 0x7e4e02e9, 0x92492427    ; 05064: v_mov_b32_dpp v39, v39 dpp8:[4,4,4,4,4,4,4,4]
    dd 0xbf870193    ; 0506c: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xc9085320, 0x201e4d1f    ; 05070: v_dual_add_f32 v32, v32, v41 :: v_dual_add_f32 v31, v31, v38
    dd 0x7e4202e9, 0x92492421    ; 05078: v_mov_b32_dpp v33, v33 dpp8:[4,4,4,4,4,4,4,4]
    dd 0xbf8701a4    ; 05080: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0x7e5002e9, 0x92492428    ; 05084: v_mov_b32_dpp v40, v40 dpp8:[4,4,4,4,4,4,4,4]
    dd 0xca100122, 0x26280124    ; 0508c: v_dual_mov_b32 v38, v34 :: v_dual_mov_b32 v41, v36
    dd 0xc9084f1f, 0x1f204320    ; 05094: v_dual_add_f32 v31, v31, v39 :: v_dual_add_f32 v32, v32, v33
    dd 0x7e420323    ; 0509c: v_mov_b32_e32 v33, v35
    dd 0xbf870213    ; 050a0: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x7e4c02e9, 0xb6db6d26    ; 050a4: v_mov_b32_dpp v38, v38 dpp8:[5,5,5,5,5,5,5,5]
    dd 0x7e5202e9, 0xb6db6d29    ; 050ac: v_mov_b32_dpp v41, v41 dpp8:[5,5,5,5,5,5,5,5]
    dd 0xbf88ef9f    ; 050b4: s_wait_alu depctr_va_vdst(14)
    dd 0xdb7c3460, 0x0000167c    ; 050b8: ds_store_b128 v124, v[22:25] offset:13408
    dd 0xbf88ff83    ; 050c0: s_wait_alu depctr_vm_vsrc(0)
    dd 0x062c5120    ; 050c4: v_add_f32_e32 v22, v32, v40
    dd 0x7e4202e9, 0xb6db6d21    ; 050c8: v_mov_b32_dpp v33, v33 dpp8:[5,5,5,5,5,5,5,5]
    dd 0x062e4d1f    ; 050d0: v_add_f32_e32 v23, v31, v38
    dd 0xdb7c3260, 0x0000067c    ; 050d4: ds_store_b128 v124, v[6:9] offset:12896
    dd 0xdb7c3060, 0x0000027c    ; 050dc: ds_store_b128 v124, v[2:5] offset:12384
    dd 0xdb7c3060, 0x00001a7d    ; 050e4: ds_store_b128 v125, v[26:29] offset:12384
    dd 0xbf88ff87    ; 050ec: s_wait_alu depctr_vm_vsrc(1)
    dd 0x06044316    ; 050f0: v_add_f32_e32 v2, v22, v33
    dd 0xc9105317, 0x03040125    ; 050f4: v_dual_add_f32 v3, v23, v41 :: v_dual_mov_b32 v4, v37
    dd 0x7e0a0322    ; 050fc: v_mov_b32_e32 v5, v34
    dd 0x7e4402e9, 0xffffff22    ; 05100: v_mov_b32_dpp v34, v34 dpp8:[7,7,7,7,7,7,7,7]
    dd 0x7e0c0324    ; 05108: v_mov_b32_e32 v6, v36
    dd 0x7e4802e9, 0xffffff24    ; 0510c: v_mov_b32_dpp v36, v36 dpp8:[7,7,7,7,7,7,7,7]
    dd 0x7e0802e9, 0xb6db6d04    ; 05114: v_mov_b32_dpp v4, v4 dpp8:[5,5,5,5,5,5,5,5]
    dd 0x7e0a02e9, 0xdb6db605    ; 0511c: v_mov_b32_dpp v5, v5 dpp8:[6,6,6,6,6,6,6,6]
    dd 0x7e0e0323    ; 05124: v_mov_b32_e32 v7, v35
    dd 0x7e4602e9, 0xffffff23    ; 05128: v_mov_b32_dpp v35, v35 dpp8:[7,7,7,7,7,7,7,7]
    dd 0x7e0c02e9, 0xdb6db606    ; 05130: v_mov_b32_dpp v6, v6 dpp8:[6,6,6,6,6,6,6,6]
    dd 0xbf870214    ; 05138: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xc9080902, 0x02020b03    ; 0513c: v_dual_add_f32 v2, v2, v4 :: v_dual_add_f32 v3, v3, v5
    dd 0x7e0e02e9, 0xdb6db607    ; 05144: v_mov_b32_dpp v7, v7 dpp8:[6,6,6,6,6,6,6,6]
    dd 0x7e080325    ; 0514c: v_mov_b32_e32 v4, v37
    dd 0x7e4a02e9, 0xffffff25    ; 05150: v_mov_b32_dpp v37, v37 dpp8:[7,7,7,7,7,7,7,7]
    dd 0xbf870193    ; 05158: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xc9080d03, 0x03020f02    ; 0515c: v_dual_add_f32 v3, v3, v6 :: v_dual_add_f32 v2, v2, v7
    dd 0x7e0802e9, 0xdb6db604    ; 05164: v_mov_b32_dpp v4, v4 dpp8:[6,6,6,6,6,6,6,6]
    dd 0xbf870091    ; 0516c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xc9084503, 0x03020902    ; 05170: v_dual_add_f32 v3, v3, v34 :: v_dual_add_f32 v2, v2, v4
    dd 0xc9084903, 0x03024702    ; 05178: v_dual_add_f32 v3, v3, v36 :: v_dual_add_f32 v2, v2, v35
    dd 0xbf870091    ; 05180: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06044b02    ; 05184: v_add_f32_e32 v2, v2, v37
    dd 0x06040503    ; 05188: v_add_f32_e32 v2, v3, v2
    dd 0xbf880f9f    ; 0518c: s_wait_alu depctr_va_vdst(0)
    dd 0x362e0087    ; 05190: v_and_b32_e32 v23, 7, v0
    dd 0xbf870001    ; 05194: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7c9a2e80    ; 05198: v_cmp_ne_u32_e32 vcc_lo, 0, v23
    dd 0xbe84206a    ; 0519c: s_and_saveexec_b32 s4, vcc_lo
    dd 0xbfa5000a    ; 051a0: s_cbranch_execz 10
    dd 0xbe85007e    ; 051a4: s_mov_b32 s5, exec_lo
    dd 0x7d9a2e81    ; 051a8: v_cmpx_ne_u32_e32 1, v23
    dd 0xd44a0002, 0x02022e82    ; 051ac: v_cmp_eq_u32_e64 s2, 2, v23
    dd 0xbf870001    ; 051b4: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd501004a, 0x000a5f02    ; 051b8: v_cndmask_b32_e64 v74, v2, v47, s2
    dd 0x8c7e057e    ; 051c0: s_or_b32 exec_lo, exec_lo, s5
    dd 0xbf870001    ; 051c4: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7eec034a    ; 051c8: v_mov_b32_e32 v118, v74
    dd 0x8c7e047e    ; 051cc: s_or_b32 exec_lo, exec_lo, s4
    dd 0xbe82206a    ; 051d0: s_and_saveexec_b32 s2, vcc_lo
    dd 0xbfa50007    ; 051d4: s_cbranch_execz 7
    dd 0xbe84007e    ; 051d8: s_mov_b32 s4, exec_lo
    dd 0x7d9a2e81    ; 051dc: v_cmpx_ne_u32_e32 1, v23
    dd 0x7c942e82    ; 051e0: v_cmp_eq_u32_e32 vcc_lo, 2, v23
    dd 0x02025d1e    ; 051e4: v_cndmask_b32_e32 v1, v30, v46, vcc_lo
    dd 0x8c7e047e    ; 051e8: s_or_b32 exec_lo, exec_lo, s4
    dd 0xbf870001    ; 051ec: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7eee0301    ; 051f0: v_mov_b32_e32 v119, v1
    dd 0x8c7e027e    ; 051f4: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbf870009    ; 051f8: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe82007e    ; 051fc: s_mov_b32 s2, exec_lo
    dd 0x7d982e84    ; 05200: v_cmpx_gt_u32_e32 4, v23
    dd 0xbfa5000f    ; 05204: s_cbranch_execz 15
    dd 0x84048945    ; 05208: s_lshl_b32 s4, s69, 9
    dd 0x84058346    ; 0520c: s_lshl_b32 s5, s70, 3
    dd 0xbf870499    ; 05210: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8c040504    ; 05214: s_or_b32 s4, s4, s5
    dd 0x8104ff04, 0x0001da00    ; 05218: s_add_co_i32 s4, s4, 0x1da00
    dd 0xbf870099    ; 05220: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6570001, 0x0011ff82, 0x00000180    ; 05224: v_and_or_b32 v1, v130, 0x180, s4
    dd 0xd6460001, 0x04050717    ; 05230: v_lshl_add_u32 v1, v23, 3, v1
    dd 0xbf880f9f    ; 05238: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340000, 0x00007601    ; 0523c: ds_store_b64 v1, v[118:119]
    dd 0x8c7e027e    ; 05244: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbfc60000    ; 05248: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 0524c: s_barrier_signal -1
    dd 0xbf88ff83    ; 05250: s_wait_alu depctr_vm_vsrc(0)
    dd 0x3636008f    ; 05254: v_and_b32_e32 v27, 15, v0
    dd 0xcf552084, 0x00980090, 0x0140981a    ; 05258: v_dual_lshrrev_b32 v26, 4, v152 :: v_dual_bitop2_b32 v1, 16, v152 bitop3:0x40
    dd 0x16042eff, 0x00000090    ; 05264: v_mul_u32_u24_e32 v2, 0x90, v23
    dd 0xbf870223    ; 0526c: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0x160636ff, 0x00001020    ; 05270: v_mul_u32_u24_e32 v3, 0x1020, v27
    dd 0x160836ff, 0x00000090    ; 05278: v_mul_u32_u24_e32 v4, 0x90, v27
    dd 0x300a3485    ; 05280: v_lshlrev_b32_e32 v5, 5, v26
    dd 0xbf870113    ; 05284: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd6550001, 0x04060603    ; 05288: v_add3_u32 v1, s3, v3, v1
    dd 0xd6550016, 0x04160815    ; 05290: v_add3_u32 v22, s21, v4, v5
    dd 0xd6550052, 0x04160415    ; 05298: v_add3_u32 v82, s21, v2, v5
    dd 0xbf94ffff    ; 052a0: s_barrier_wait 0xffff
    dd 0xbfcb0001    ; 052a4: s_wait_tensorcnt 0x1
    dd 0xbf882f9f    ; 052a8: s_wait_alu depctr_va_vdst(2)
    dd 0xdbfc0000, 0x22000001    ; 052ac: ds_load_b128 v[34:37], v1
    dd 0xbf881f9f    ; 052b4: s_wait_alu depctr_va_vdst(1)
    dd 0xdbfc0000, 0x26000016    ; 052b8: ds_load_b128 v[38:41], v22
    dd 0xdbfc0020, 0x2e000001    ; 052c0: ds_load_b128 v[46:49], v1 offset:32
    dd 0xdbfc0010, 0x32000016    ; 052c8: ds_load_b128 v[50:53], v22 offset:16
    dd 0xbf880f9f    ; 052d0: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc0900, 0x36000052    ; 052d4: ds_load_b128 v[54:57], v82 offset:2304
    dd 0xdbfc0910, 0x3a000052    ; 052dc: ds_load_b128 v[58:61], v82 offset:2320
    dd 0xdbfc0050, 0x3e000016    ; 052e4: ds_load_b128 v[62:65], v22 offset:80
    dd 0xdbfc0040, 0x42000016    ; 052ec: ds_load_b128 v[66:69], v22 offset:64
    dd 0xdbfc0950, 0x46000052    ; 052f4: ds_load_b128 v[70:73], v82 offset:2384
    dd 0xdbfc0940, 0x4a000052    ; 052fc: ds_load_b128 v[74:77], v82 offset:2368
    dd 0xbe8200ff, 0xffff0000    ; 05304: s_mov_b32 s2, 0xffff0000
    dd 0xbfc60009    ; 0530c: s_wait_dscnt 0x9
    dd 0xcf452090, 0x00220002, 0x19402218    ; 05310: v_dual_lshlrev_b32 v24, 16, v34 :: v_dual_bitop2_b32 v25, s2, v34 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 0531c: s_mov_b32 s2, 0xffff0000
    dd 0xbf8704a9    ; 05324: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x00230002, 0x4f40234e    ; 05328: v_dual_lshlrev_b32 v78, 16, v35 :: v_dual_bitop2_b32 v79, s2, v35 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 05334: s_mov_b32 s2, 0xffff0000
    dd 0xcf452090, 0x00240002, 0x51402450    ; 0533c: v_dual_lshlrev_b32 v80, 16, v36 :: v_dual_bitop2_b32 v81, s2, v36 bitop3:0x40
    dd 0xbfc60008    ; 05348: s_wait_dscnt 0x8
    dd 0xcc5d001c, 0x1a024d18    ; 0534c: v_wmma_f32_16x16x4_f32 v[28:35], v[24:25], v[38:39], 0
    dd 0xbfc60005    ; 05354: s_wait_dscnt 0x5
    dd 0xcc5d0002, 0x1a026d18    ; 05358: v_wmma_f32_16x16x4_f32 v[2:9], v[24:25], v[54:55], 0
    dd 0xbe8200ff, 0xffff0000    ; 05360: s_mov_b32 s2, 0xffff0000
    dd 0xbf8704a9    ; 05368: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x00250002, 0x19402518    ; 0536c: v_dual_lshlrev_b32 v24, 16, v37 :: v_dual_bitop2_b32 v25, s2, v37 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 05378: s_mov_b32 s2, 0xffff0000
    dd 0xcf452090, 0x002e0002, 0x25402e24    ; 05380: v_dual_lshlrev_b32 v36, 16, v46 :: v_dual_bitop2_b32 v37, s2, v46 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 0538c: s_mov_b32 s2, 0xffff0000
    dd 0xbf8704a9    ; 05394: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x002f0002, 0x27402f26    ; 05398: v_dual_lshlrev_b32 v38, 16, v47 :: v_dual_bitop2_b32 v39, s2, v47 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 053a4: s_mov_b32 s2, 0xffff0000
    dd 0xcf452090, 0x00300002, 0x2f40302e    ; 053ac: v_dual_lshlrev_b32 v46, 16, v48 :: v_dual_bitop2_b32 v47, s2, v48 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 053b8: s_mov_b32 s2, 0xffff0000
    dd 0xbf870139    ; 053c0: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0xcf452090, 0x00310002, 0x31403130    ; 053c4: v_dual_lshlrev_b32 v48, 16, v49 :: v_dual_bitop2_b32 v49, s2, v49 bitop3:0x40
    dd 0xcc5d001c, 0x1c72514e    ; 053d0: v_wmma_f32_16x16x4_f32 v[28:35], v[78:79], v[40:41], v[28:35]
    dd 0xcc5d0002, 0x1c0a714e    ; 053d8: v_wmma_f32_16x16x4_f32 v[2:9], v[78:79], v[56:57], v[2:9]
    dd 0xcc5d001c, 0x1c726550    ; 053e0: v_wmma_f32_16x16x4_f32 v[28:35], v[80:81], v[50:51], v[28:35]
    dd 0xbfc60004    ; 053e8: s_wait_dscnt 0x4
    dd 0xbf870112    ; 053ec: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc5d0002, 0x1c0a7550    ; 053f0: v_wmma_f32_16x16x4_f32 v[2:9], v[80:81], v[58:59], v[2:9]
    dd 0xcc5d001c, 0x1c726918    ; 053f8: v_wmma_f32_16x16x4_f32 v[28:35], v[24:25], v[52:53], v[28:35]
    dd 0xbf870122    ; 05400: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xcc5d0002, 0x1c0a7918    ; 05404: v_wmma_f32_16x16x4_f32 v[2:9], v[24:25], v[60:61], v[2:9]
    dd 0xbfc60002    ; 0540c: s_wait_dscnt 0x2
    dd 0xcc5d001c, 0x1c728524    ; 05410: v_wmma_f32_16x16x4_f32 v[28:35], v[36:37], v[66:67], v[28:35]
    dd 0xbfc60000    ; 05418: s_wait_dscnt 0x0
    dd 0xbf870112    ; 0541c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc5d0002, 0x1c0a9524    ; 05420: v_wmma_f32_16x16x4_f32 v[2:9], v[36:37], v[74:75], v[2:9]
    dd 0xcc5d001c, 0x1c728926    ; 05428: v_wmma_f32_16x16x4_f32 v[28:35], v[38:39], v[68:69], v[28:35]
    dd 0xbf870112    ; 05430: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc5d0002, 0x1c0a9926    ; 05434: v_wmma_f32_16x16x4_f32 v[2:9], v[38:39], v[76:77], v[2:9]
    dd 0xcc5d001c, 0x1c727d2e    ; 0543c: v_wmma_f32_16x16x4_f32 v[28:35], v[46:47], v[62:63], v[28:35]
    dd 0xbf870112    ; 05444: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc5d0002, 0x1c0a8d2e    ; 05448: v_wmma_f32_16x16x4_f32 v[2:9], v[46:47], v[70:71], v[2:9]
    dd 0xcc5d001c, 0x1c728130    ; 05450: v_wmma_f32_16x16x4_f32 v[28:35], v[48:49], v[64:65], v[28:35]
    dd 0xbf870002    ; 05458: s_delay_alu instid0(VALU_DEP_2)
    dd 0xcc5d0002, 0x1c0a9130    ; 0545c: v_wmma_f32_16x16x4_f32 v[2:9], v[48:49], v[72:73], v[2:9]
    dd 0xa996ff34, 0x00000100    ; 05464: s_add_nc_u64 s[22:23], s[52:53], 0x100
    dd 0xbe940081    ; 0546c: s_mov_b32 s20, 1
    dd 0xbe930080    ; 05470: s_mov_b32 s19, 0
    dd 0xbfc60000    ; 05474: s_wait_dscnt 0x0
    dd 0xbe9200ff, 0x00010000    ; 05478: s_mov_b32 s18, 0x10000
    dd 0xbe9100ff, 0x00014000    ; 05480: s_mov_b32 s17, 0x14000
    dd 0xbe900098    ; 05488: s_mov_b32 s16, 24
    dd 0xbe8e00ff, 0x00180000    ; 0548c: s_mov_b32 s14, 0x180000
    dd 0xbe8d00ff, 0x00800000    ; 05494: s_mov_b32 s13, 0x800000
    dd 0xbe8c00ff, 0x07100000    ; 0549c: s_mov_b32 s12, 0x7100000
    dd 0xbe8f000d    ; 054a4: s_mov_b32 s15, s13
    dd 0x8105ff15, 0x00000d80    ; 054a8: s_add_co_i32 s5, s21, 0xd80
    dd 0x8b02ff17, 0x01ffffff    ; 054b0: s_and_b32 s2, s23, 0x1ffffff
    dd 0xbf870499    ; 054b8: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8c17ff02, 0x80000000    ; 054bc: s_or_b32 s23, s2, 0x80000000
    dd 0xd0710001, 0x7c100000, 0x7c7c0c14    ; 054c4: tensor_load_to_lds s[20:23], s[12:19] th:TH_LOAD_NT
    dd 0x7e000000    ; 054d0: v_nop
    dd 0xbfcb0001    ; 054d4: s_wait_tensorcnt 0x1
    dd 0xbf884f9f    ; 054d8: s_wait_alu depctr_va_vdst(4)
    dd 0xdbfc0040, 0x24000001    ; 054dc: ds_load_b128 v[36:39], v1 offset:64
    dd 0xbf880f9f    ; 054e4: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc0d80, 0x2e000016    ; 054e8: ds_load_b128 v[46:49], v22 offset:3456
    dd 0xdbfc0060, 0x32000001    ; 054f0: ds_load_b128 v[50:53], v1 offset:96
    dd 0xdbfc0d90, 0x36000016    ; 054f8: ds_load_b128 v[54:57], v22 offset:3472
    dd 0xdbfc1680, 0x3a000052    ; 05500: ds_load_b128 v[58:61], v82 offset:5760
    dd 0xdbfc1690, 0x3e000052    ; 05508: ds_load_b128 v[62:65], v82 offset:5776
    dd 0xdbfc0dd0, 0x42000016    ; 05510: ds_load_b128 v[66:69], v22 offset:3536
    dd 0xdbfc0dc0, 0x46000016    ; 05518: ds_load_b128 v[70:73], v22 offset:3520
    dd 0xdbfc16d0, 0x4a000052    ; 05520: ds_load_b128 v[74:77], v82 offset:5840
    dd 0xdbfc16c0, 0x4e000052    ; 05528: ds_load_b128 v[78:81], v82 offset:5824
    dd 0xbe8200ff, 0xffff0000    ; 05530: s_mov_b32 s2, 0xffff0000
    dd 0xbfc60009    ; 05538: s_wait_dscnt 0x9
    dd 0xcf452090, 0x00240002, 0x19402418    ; 0553c: v_dual_lshlrev_b32 v24, 16, v36 :: v_dual_bitop2_b32 v25, s2, v36 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 05548: s_mov_b32 s2, 0xffff0000
    dd 0xbf8704a9    ; 05550: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x00250002, 0x25402524    ; 05554: v_dual_lshlrev_b32 v36, 16, v37 :: v_dual_bitop2_b32 v37, s2, v37 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 05560: s_mov_b32 s2, 0xffff0000
    dd 0xcf452090, 0x00260002, 0x29402628    ; 05568: v_dual_lshlrev_b32 v40, 16, v38 :: v_dual_bitop2_b32 v41, s2, v38 bitop3:0x40
    dd 0xbfc60008    ; 05574: s_wait_dscnt 0x8
    dd 0xcc5d001c, 0x1c725d18    ; 05578: v_wmma_f32_16x16x4_f32 v[28:35], v[24:25], v[46:47], v[28:35]
    dd 0xbfc60005    ; 05580: s_wait_dscnt 0x5
    dd 0xcc5d0002, 0x1c0a7518    ; 05584: v_wmma_f32_16x16x4_f32 v[2:9], v[24:25], v[58:59], v[2:9]
    dd 0xbe8200ff, 0xffff0000    ; 0558c: s_mov_b32 s2, 0xffff0000
    dd 0xbf8704a9    ; 05594: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x00270002, 0x19402718    ; 05598: v_dual_lshlrev_b32 v24, 16, v39 :: v_dual_bitop2_b32 v25, s2, v39 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 055a4: s_mov_b32 s2, 0xffff0000
    dd 0xcf452090, 0x00320002, 0x27403226    ; 055ac: v_dual_lshlrev_b32 v38, 16, v50 :: v_dual_bitop2_b32 v39, s2, v50 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 055b8: s_mov_b32 s2, 0xffff0000
    dd 0xbf8704a9    ; 055c0: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x00330002, 0x2f40332e    ; 055c4: v_dual_lshlrev_b32 v46, 16, v51 :: v_dual_bitop2_b32 v47, s2, v51 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 055d0: s_mov_b32 s2, 0xffff0000
    dd 0xcf452090, 0x00340002, 0x33403432    ; 055d8: v_dual_lshlrev_b32 v50, 16, v52 :: v_dual_bitop2_b32 v51, s2, v52 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 055e4: s_mov_b32 s2, 0xffff0000
    dd 0xbf870139    ; 055ec: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0xcf452090, 0x00350002, 0x35403534    ; 055f0: v_dual_lshlrev_b32 v52, 16, v53 :: v_dual_bitop2_b32 v53, s2, v53 bitop3:0x40
    dd 0xcc5d001c, 0x1c726124    ; 055fc: v_wmma_f32_16x16x4_f32 v[28:35], v[36:37], v[48:49], v[28:35]
    dd 0xcc5d0002, 0x1c0a7924    ; 05604: v_wmma_f32_16x16x4_f32 v[2:9], v[36:37], v[60:61], v[2:9]
    dd 0xcc5d001c, 0x1c726d28    ; 0560c: v_wmma_f32_16x16x4_f32 v[28:35], v[40:41], v[54:55], v[28:35]
    dd 0xbfc60004    ; 05614: s_wait_dscnt 0x4
    dd 0xbf870112    ; 05618: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc5d0002, 0x1c0a7d28    ; 0561c: v_wmma_f32_16x16x4_f32 v[2:9], v[40:41], v[62:63], v[2:9]
    dd 0xcc5d001c, 0x1c727118    ; 05624: v_wmma_f32_16x16x4_f32 v[28:35], v[24:25], v[56:57], v[28:35]
    dd 0xbf870122    ; 0562c: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xcc5d0002, 0x1c0a8118    ; 05630: v_wmma_f32_16x16x4_f32 v[2:9], v[24:25], v[64:65], v[2:9]
    dd 0xbfc60002    ; 05638: s_wait_dscnt 0x2
    dd 0xcc5d001c, 0x1c728d26    ; 0563c: v_wmma_f32_16x16x4_f32 v[28:35], v[38:39], v[70:71], v[28:35]
    dd 0xbfc60000    ; 05644: s_wait_dscnt 0x0
    dd 0xbf870112    ; 05648: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc5d0002, 0x1c0a9d26    ; 0564c: v_wmma_f32_16x16x4_f32 v[2:9], v[38:39], v[78:79], v[2:9]
    dd 0xcc5d001c, 0x1c72912e    ; 05654: v_wmma_f32_16x16x4_f32 v[28:35], v[46:47], v[72:73], v[28:35]
    dd 0xbf870112    ; 0565c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc5d0002, 0x1c0aa12e    ; 05660: v_wmma_f32_16x16x4_f32 v[2:9], v[46:47], v[80:81], v[2:9]
    dd 0xcc5d001c, 0x1c728532    ; 05668: v_wmma_f32_16x16x4_f32 v[28:35], v[50:51], v[66:67], v[28:35]
    dd 0xbf870112    ; 05670: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc5d0002, 0x1c0a9532    ; 05674: v_wmma_f32_16x16x4_f32 v[2:9], v[50:51], v[74:75], v[2:9]
    dd 0xcc5d001c, 0x1c728934    ; 0567c: v_wmma_f32_16x16x4_f32 v[28:35], v[52:53], v[68:69], v[28:35]
    dd 0xbf8704c2    ; 05684: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_3) | instid1(SALU_CYCLE_1)
    dd 0xcc5d0002, 0x1c0a9934    ; 05688: v_wmma_f32_16x16x4_f32 v[2:9], v[52:53], v[76:77], v[2:9]
    dd 0xbfc60000    ; 05690: s_wait_dscnt 0x0
    dd 0xbe840014    ; 05694: s_mov_b32 s4, s20
    dd 0xa986ff34, 0x00000180    ; 05698: s_add_nc_u64 s[6:7], s[52:53], 0x180
    dd 0x8b02ff07, 0x01ffffff    ; 056a0: s_and_b32 s2, s7, 0x1ffffff
    dd 0xbf870499    ; 056a8: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8c07ff02, 0x80000000    ; 056ac: s_or_b32 s7, s2, 0x80000000
    dd 0xd0710001, 0x7c100000, 0x7c7c0c04    ; 056b4: tensor_load_to_lds s[4:7], s[12:19] th:TH_LOAD_NT
    dd 0x7e000000    ; 056c0: v_nop
    dd 0xbfcb0001    ; 056c4: s_wait_tensorcnt 0x1
    dd 0xbf886f9f    ; 056c8: s_wait_alu depctr_va_vdst(6)
    dd 0xdbfc0080, 0x24000001    ; 056cc: ds_load_b128 v[36:39], v1 offset:128
    dd 0xbf884f9f    ; 056d4: s_wait_alu depctr_va_vdst(4)
    dd 0xdbfc0000, 0x2e000016    ; 056d8: ds_load_b128 v[46:49], v22
    dd 0xbf880f9f    ; 056e0: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc00a0, 0x32000001    ; 056e4: ds_load_b128 v[50:53], v1 offset:160
    dd 0xdbfc0010, 0x36000016    ; 056ec: ds_load_b128 v[54:57], v22 offset:16
    dd 0xdbfc0900, 0x3a000052    ; 056f4: ds_load_b128 v[58:61], v82 offset:2304
    dd 0xdbfc0910, 0x3e000052    ; 056fc: ds_load_b128 v[62:65], v82 offset:2320
    dd 0xdbfc0050, 0x42000016    ; 05704: ds_load_b128 v[66:69], v22 offset:80
    dd 0xdbfc0040, 0x46000016    ; 0570c: ds_load_b128 v[70:73], v22 offset:64
    dd 0xdbfc0950, 0x4a000052    ; 05714: ds_load_b128 v[74:77], v82 offset:2384
    dd 0xdbfc0940, 0x4e000052    ; 0571c: ds_load_b128 v[78:81], v82 offset:2368
    dd 0xbe8200ff, 0xffff0000    ; 05724: s_mov_b32 s2, 0xffff0000
    dd 0xbfc60009    ; 0572c: s_wait_dscnt 0x9
    dd 0xcf452090, 0x00240002, 0x19402418    ; 05730: v_dual_lshlrev_b32 v24, 16, v36 :: v_dual_bitop2_b32 v25, s2, v36 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 0573c: s_mov_b32 s2, 0xffff0000
    dd 0xbf8704a9    ; 05744: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x00250002, 0x25402524    ; 05748: v_dual_lshlrev_b32 v36, 16, v37 :: v_dual_bitop2_b32 v37, s2, v37 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 05754: s_mov_b32 s2, 0xffff0000
    dd 0xcf452090, 0x00260002, 0x29402628    ; 0575c: v_dual_lshlrev_b32 v40, 16, v38 :: v_dual_bitop2_b32 v41, s2, v38 bitop3:0x40
    dd 0xbfc60008    ; 05768: s_wait_dscnt 0x8
    dd 0xcc5d001c, 0x1c725d18    ; 0576c: v_wmma_f32_16x16x4_f32 v[28:35], v[24:25], v[46:47], v[28:35]
    dd 0xbfc60005    ; 05774: s_wait_dscnt 0x5
    dd 0xcc5d0002, 0x1c0a7518    ; 05778: v_wmma_f32_16x16x4_f32 v[2:9], v[24:25], v[58:59], v[2:9]
    dd 0xbe8200ff, 0xffff0000    ; 05780: s_mov_b32 s2, 0xffff0000
    dd 0xbf8704a9    ; 05788: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x00270002, 0x19402718    ; 0578c: v_dual_lshlrev_b32 v24, 16, v39 :: v_dual_bitop2_b32 v25, s2, v39 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 05798: s_mov_b32 s2, 0xffff0000
    dd 0xcf452090, 0x00320002, 0x27403226    ; 057a0: v_dual_lshlrev_b32 v38, 16, v50 :: v_dual_bitop2_b32 v39, s2, v50 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 057ac: s_mov_b32 s2, 0xffff0000
    dd 0xbf8704a9    ; 057b4: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x00330002, 0x2f40332e    ; 057b8: v_dual_lshlrev_b32 v46, 16, v51 :: v_dual_bitop2_b32 v47, s2, v51 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 057c4: s_mov_b32 s2, 0xffff0000
    dd 0xcf452090, 0x00340002, 0x33403432    ; 057cc: v_dual_lshlrev_b32 v50, 16, v52 :: v_dual_bitop2_b32 v51, s2, v52 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 057d8: s_mov_b32 s2, 0xffff0000
    dd 0xbf870139    ; 057e0: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0xcf452090, 0x00350002, 0x35403534    ; 057e4: v_dual_lshlrev_b32 v52, 16, v53 :: v_dual_bitop2_b32 v53, s2, v53 bitop3:0x40
    dd 0xcc5d001c, 0x1c726124    ; 057f0: v_wmma_f32_16x16x4_f32 v[28:35], v[36:37], v[48:49], v[28:35]
    dd 0xcc5d0002, 0x1c0a7924    ; 057f8: v_wmma_f32_16x16x4_f32 v[2:9], v[36:37], v[60:61], v[2:9]
    dd 0xcc5d001c, 0x1c726d28    ; 05800: v_wmma_f32_16x16x4_f32 v[28:35], v[40:41], v[54:55], v[28:35]
    dd 0xbfc60004    ; 05808: s_wait_dscnt 0x4
    dd 0xbf870112    ; 0580c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc5d0002, 0x1c0a7d28    ; 05810: v_wmma_f32_16x16x4_f32 v[2:9], v[40:41], v[62:63], v[2:9]
    dd 0xcc5d001c, 0x1c727118    ; 05818: v_wmma_f32_16x16x4_f32 v[28:35], v[24:25], v[56:57], v[28:35]
    dd 0xbf870122    ; 05820: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xcc5d0002, 0x1c0a8118    ; 05824: v_wmma_f32_16x16x4_f32 v[2:9], v[24:25], v[64:65], v[2:9]
    dd 0xbfc60002    ; 0582c: s_wait_dscnt 0x2
    dd 0xcc5d001c, 0x1c728d26    ; 05830: v_wmma_f32_16x16x4_f32 v[28:35], v[38:39], v[70:71], v[28:35]
    dd 0xbfc60000    ; 05838: s_wait_dscnt 0x0
    dd 0xbf870112    ; 0583c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc5d0002, 0x1c0a9d26    ; 05840: v_wmma_f32_16x16x4_f32 v[2:9], v[38:39], v[78:79], v[2:9]
    dd 0xcc5d001c, 0x1c72912e    ; 05848: v_wmma_f32_16x16x4_f32 v[28:35], v[46:47], v[72:73], v[28:35]
    dd 0xbf870112    ; 05850: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc5d0002, 0x1c0aa12e    ; 05854: v_wmma_f32_16x16x4_f32 v[2:9], v[46:47], v[80:81], v[2:9]
    dd 0xcc5d001c, 0x1c728532    ; 0585c: v_wmma_f32_16x16x4_f32 v[28:35], v[50:51], v[66:67], v[28:35]
    dd 0xbf870112    ; 05864: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc5d0002, 0x1c0a9532    ; 05868: v_wmma_f32_16x16x4_f32 v[2:9], v[50:51], v[74:75], v[2:9]
    dd 0xcc5d001c, 0x1c728934    ; 05870: v_wmma_f32_16x16x4_f32 v[28:35], v[52:53], v[68:69], v[28:35]
    dd 0xbf8704b2    ; 05878: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xcc5d0002, 0x1c0a9934    ; 0587c: v_wmma_f32_16x16x4_f32 v[2:9], v[52:53], v[76:77], v[2:9]
    dd 0xbfc60000    ; 05884: s_wait_dscnt 0x0
    dd 0xa996ff34, 0x00000200    ; 05888: s_add_nc_u64 s[22:23], s[52:53], 0x200
    dd 0x8b02ff17, 0x01ffffff    ; 05890: s_and_b32 s2, s23, 0x1ffffff
    dd 0xbf870499    ; 05898: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8c17ff02, 0x80000000    ; 0589c: s_or_b32 s23, s2, 0x80000000
    dd 0xd0710001, 0x7c100000, 0x7c7c0c14    ; 058a4: tensor_load_to_lds s[20:23], s[12:19] th:TH_LOAD_NT
    dd 0x7e000000    ; 058b0: v_nop
    dd 0xbfcb0001    ; 058b4: s_wait_tensorcnt 0x1
    dd 0xbf886f9f    ; 058b8: s_wait_alu depctr_va_vdst(6)
    dd 0xdbfc00c0, 0x24000001    ; 058bc: ds_load_b128 v[36:39], v1 offset:192
    dd 0xbf884f9f    ; 058c4: s_wait_alu depctr_va_vdst(4)
    dd 0xdbfc0d80, 0x2e000016    ; 058c8: ds_load_b128 v[46:49], v22 offset:3456
    dd 0xbf880f9f    ; 058d0: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc00e0, 0x32000001    ; 058d4: ds_load_b128 v[50:53], v1 offset:224
    dd 0xdbfc0d90, 0x36000016    ; 058dc: ds_load_b128 v[54:57], v22 offset:3472
    dd 0xdbfc1680, 0x3a000052    ; 058e4: ds_load_b128 v[58:61], v82 offset:5760
    dd 0xdbfc1690, 0x3e000052    ; 058ec: ds_load_b128 v[62:65], v82 offset:5776
    dd 0xdbfc0dd0, 0x42000016    ; 058f4: ds_load_b128 v[66:69], v22 offset:3536
    dd 0xdbfc0dc0, 0x46000016    ; 058fc: ds_load_b128 v[70:73], v22 offset:3520
    dd 0xdbfc16d0, 0x4a000052    ; 05904: ds_load_b128 v[74:77], v82 offset:5840
    dd 0xdbfc16c0, 0x4e000052    ; 0590c: ds_load_b128 v[78:81], v82 offset:5824
    dd 0xbe8200ff, 0xffff0000    ; 05914: s_mov_b32 s2, 0xffff0000
    dd 0xbfc60009    ; 0591c: s_wait_dscnt 0x9
    dd 0xcf452090, 0x00240002, 0x19402418    ; 05920: v_dual_lshlrev_b32 v24, 16, v36 :: v_dual_bitop2_b32 v25, s2, v36 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 0592c: s_mov_b32 s2, 0xffff0000
    dd 0xbf8704a9    ; 05934: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x00250002, 0x25402524    ; 05938: v_dual_lshlrev_b32 v36, 16, v37 :: v_dual_bitop2_b32 v37, s2, v37 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 05944: s_mov_b32 s2, 0xffff0000
    dd 0xcf452090, 0x00260002, 0x29402628    ; 0594c: v_dual_lshlrev_b32 v40, 16, v38 :: v_dual_bitop2_b32 v41, s2, v38 bitop3:0x40
    dd 0xbfc60008    ; 05958: s_wait_dscnt 0x8
    dd 0xcc5d001c, 0x1c725d18    ; 0595c: v_wmma_f32_16x16x4_f32 v[28:35], v[24:25], v[46:47], v[28:35]
    dd 0xbfc60005    ; 05964: s_wait_dscnt 0x5
    dd 0xcc5d0002, 0x1c0a7518    ; 05968: v_wmma_f32_16x16x4_f32 v[2:9], v[24:25], v[58:59], v[2:9]
    dd 0xbe8200ff, 0xffff0000    ; 05970: s_mov_b32 s2, 0xffff0000
    dd 0xbf8704a9    ; 05978: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x00270002, 0x19402718    ; 0597c: v_dual_lshlrev_b32 v24, 16, v39 :: v_dual_bitop2_b32 v25, s2, v39 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 05988: s_mov_b32 s2, 0xffff0000
    dd 0xcf452090, 0x00320002, 0x27403226    ; 05990: v_dual_lshlrev_b32 v38, 16, v50 :: v_dual_bitop2_b32 v39, s2, v50 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 0599c: s_mov_b32 s2, 0xffff0000
    dd 0xbf8704a9    ; 059a4: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x00330002, 0x2f40332e    ; 059a8: v_dual_lshlrev_b32 v46, 16, v51 :: v_dual_bitop2_b32 v47, s2, v51 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 059b4: s_mov_b32 s2, 0xffff0000
    dd 0xcf452090, 0x00340002, 0x33403432    ; 059bc: v_dual_lshlrev_b32 v50, 16, v52 :: v_dual_bitop2_b32 v51, s2, v52 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 059c8: s_mov_b32 s2, 0xffff0000
    dd 0xbf870139    ; 059d0: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0xcf452090, 0x00350002, 0x35403534    ; 059d4: v_dual_lshlrev_b32 v52, 16, v53 :: v_dual_bitop2_b32 v53, s2, v53 bitop3:0x40
    dd 0xcc5d001c, 0x1c726124    ; 059e0: v_wmma_f32_16x16x4_f32 v[28:35], v[36:37], v[48:49], v[28:35]
    dd 0xcc5d0002, 0x1c0a7924    ; 059e8: v_wmma_f32_16x16x4_f32 v[2:9], v[36:37], v[60:61], v[2:9]
    dd 0xcc5d001c, 0x1c726d28    ; 059f0: v_wmma_f32_16x16x4_f32 v[28:35], v[40:41], v[54:55], v[28:35]
    dd 0xbfc60004    ; 059f8: s_wait_dscnt 0x4
    dd 0xbf870112    ; 059fc: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc5d0002, 0x1c0a7d28    ; 05a00: v_wmma_f32_16x16x4_f32 v[2:9], v[40:41], v[62:63], v[2:9]
    dd 0xcc5d001c, 0x1c727118    ; 05a08: v_wmma_f32_16x16x4_f32 v[28:35], v[24:25], v[56:57], v[28:35]
    dd 0xbf870122    ; 05a10: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xcc5d0002, 0x1c0a8118    ; 05a14: v_wmma_f32_16x16x4_f32 v[2:9], v[24:25], v[64:65], v[2:9]
    dd 0xbfc60002    ; 05a1c: s_wait_dscnt 0x2
    dd 0xcc5d001c, 0x1c728d26    ; 05a20: v_wmma_f32_16x16x4_f32 v[28:35], v[38:39], v[70:71], v[28:35]
    dd 0xbfc60000    ; 05a28: s_wait_dscnt 0x0
    dd 0xbf870112    ; 05a2c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc5d0002, 0x1c0a9d26    ; 05a30: v_wmma_f32_16x16x4_f32 v[2:9], v[38:39], v[78:79], v[2:9]
    dd 0xcc5d001c, 0x1c72912e    ; 05a38: v_wmma_f32_16x16x4_f32 v[28:35], v[46:47], v[72:73], v[28:35]
    dd 0xbf870112    ; 05a40: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc5d0002, 0x1c0aa12e    ; 05a44: v_wmma_f32_16x16x4_f32 v[2:9], v[46:47], v[80:81], v[2:9]
    dd 0xcc5d001c, 0x1c728532    ; 05a4c: v_wmma_f32_16x16x4_f32 v[28:35], v[50:51], v[66:67], v[28:35]
    dd 0xbf870112    ; 05a54: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc5d0002, 0x1c0a9532    ; 05a58: v_wmma_f32_16x16x4_f32 v[2:9], v[50:51], v[74:75], v[2:9]
    dd 0xcc5d001c, 0x1c728934    ; 05a60: v_wmma_f32_16x16x4_f32 v[28:35], v[52:53], v[68:69], v[28:35]
    dd 0xbf8704b2    ; 05a68: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xcc5d0002, 0x1c0a9934    ; 05a6c: v_wmma_f32_16x16x4_f32 v[2:9], v[52:53], v[76:77], v[2:9]
    dd 0xbfc60000    ; 05a74: s_wait_dscnt 0x0
    dd 0xa986ff34, 0x00000280    ; 05a78: s_add_nc_u64 s[6:7], s[52:53], 0x280
    dd 0x8b02ff07, 0x01ffffff    ; 05a80: s_and_b32 s2, s7, 0x1ffffff
    dd 0xbf870499    ; 05a88: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8c07ff02, 0x80000000    ; 05a8c: s_or_b32 s7, s2, 0x80000000
    dd 0xd0710001, 0x7c100000, 0x7c7c0c04    ; 05a94: tensor_load_to_lds s[4:7], s[12:19] th:TH_LOAD_NT
    dd 0x7e000000    ; 05aa0: v_nop
    dd 0xbfcb0001    ; 05aa4: s_wait_tensorcnt 0x1
    dd 0xbf886f9f    ; 05aa8: s_wait_alu depctr_va_vdst(6)
    dd 0xdbfc0100, 0x24000001    ; 05aac: ds_load_b128 v[36:39], v1 offset:256
    dd 0xbf884f9f    ; 05ab4: s_wait_alu depctr_va_vdst(4)
    dd 0xdbfc0000, 0x2e000016    ; 05ab8: ds_load_b128 v[46:49], v22
    dd 0xbf880f9f    ; 05ac0: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc0120, 0x32000001    ; 05ac4: ds_load_b128 v[50:53], v1 offset:288
    dd 0xdbfc0010, 0x36000016    ; 05acc: ds_load_b128 v[54:57], v22 offset:16
    dd 0xdbfc0900, 0x3a000052    ; 05ad4: ds_load_b128 v[58:61], v82 offset:2304
    dd 0xdbfc0910, 0x3e000052    ; 05adc: ds_load_b128 v[62:65], v82 offset:2320
    dd 0xdbfc0050, 0x42000016    ; 05ae4: ds_load_b128 v[66:69], v22 offset:80
    dd 0xdbfc0040, 0x46000016    ; 05aec: ds_load_b128 v[70:73], v22 offset:64
    dd 0xdbfc0950, 0x4a000052    ; 05af4: ds_load_b128 v[74:77], v82 offset:2384
    dd 0xdbfc0940, 0x4e000052    ; 05afc: ds_load_b128 v[78:81], v82 offset:2368
    dd 0xbe8200ff, 0xffff0000    ; 05b04: s_mov_b32 s2, 0xffff0000
    dd 0xbfc60009    ; 05b0c: s_wait_dscnt 0x9
    dd 0xcf452090, 0x00240002, 0x19402418    ; 05b10: v_dual_lshlrev_b32 v24, 16, v36 :: v_dual_bitop2_b32 v25, s2, v36 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 05b1c: s_mov_b32 s2, 0xffff0000
    dd 0xbf8704a9    ; 05b24: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x00250002, 0x25402524    ; 05b28: v_dual_lshlrev_b32 v36, 16, v37 :: v_dual_bitop2_b32 v37, s2, v37 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 05b34: s_mov_b32 s2, 0xffff0000
    dd 0xcf452090, 0x00260002, 0x29402628    ; 05b3c: v_dual_lshlrev_b32 v40, 16, v38 :: v_dual_bitop2_b32 v41, s2, v38 bitop3:0x40
    dd 0xbfc60008    ; 05b48: s_wait_dscnt 0x8
    dd 0xcc5d001c, 0x1c725d18    ; 05b4c: v_wmma_f32_16x16x4_f32 v[28:35], v[24:25], v[46:47], v[28:35]
    dd 0xbfc60005    ; 05b54: s_wait_dscnt 0x5
    dd 0xcc5d0002, 0x1c0a7518    ; 05b58: v_wmma_f32_16x16x4_f32 v[2:9], v[24:25], v[58:59], v[2:9]
    dd 0xbe8200ff, 0xffff0000    ; 05b60: s_mov_b32 s2, 0xffff0000
    dd 0xbf8704a9    ; 05b68: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x00270002, 0x19402718    ; 05b6c: v_dual_lshlrev_b32 v24, 16, v39 :: v_dual_bitop2_b32 v25, s2, v39 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 05b78: s_mov_b32 s2, 0xffff0000
    dd 0xcf452090, 0x00320002, 0x27403226    ; 05b80: v_dual_lshlrev_b32 v38, 16, v50 :: v_dual_bitop2_b32 v39, s2, v50 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 05b8c: s_mov_b32 s2, 0xffff0000
    dd 0xbf8704a9    ; 05b94: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x00330002, 0x2f40332e    ; 05b98: v_dual_lshlrev_b32 v46, 16, v51 :: v_dual_bitop2_b32 v47, s2, v51 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 05ba4: s_mov_b32 s2, 0xffff0000
    dd 0xcf452090, 0x00340002, 0x33403432    ; 05bac: v_dual_lshlrev_b32 v50, 16, v52 :: v_dual_bitop2_b32 v51, s2, v52 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 05bb8: s_mov_b32 s2, 0xffff0000
    dd 0xbf870139    ; 05bc0: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0xcf452090, 0x00350002, 0x35403534    ; 05bc4: v_dual_lshlrev_b32 v52, 16, v53 :: v_dual_bitop2_b32 v53, s2, v53 bitop3:0x40
    dd 0xcc5d001c, 0x1c726124    ; 05bd0: v_wmma_f32_16x16x4_f32 v[28:35], v[36:37], v[48:49], v[28:35]
    dd 0xcc5d0002, 0x1c0a7924    ; 05bd8: v_wmma_f32_16x16x4_f32 v[2:9], v[36:37], v[60:61], v[2:9]
    dd 0xcc5d001c, 0x1c726d28    ; 05be0: v_wmma_f32_16x16x4_f32 v[28:35], v[40:41], v[54:55], v[28:35]
    dd 0xbfc60004    ; 05be8: s_wait_dscnt 0x4
    dd 0xbf870112    ; 05bec: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc5d0002, 0x1c0a7d28    ; 05bf0: v_wmma_f32_16x16x4_f32 v[2:9], v[40:41], v[62:63], v[2:9]
    dd 0xcc5d001c, 0x1c727118    ; 05bf8: v_wmma_f32_16x16x4_f32 v[28:35], v[24:25], v[56:57], v[28:35]
    dd 0xbf870122    ; 05c00: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xcc5d0002, 0x1c0a8118    ; 05c04: v_wmma_f32_16x16x4_f32 v[2:9], v[24:25], v[64:65], v[2:9]
    dd 0xbfc60002    ; 05c0c: s_wait_dscnt 0x2
    dd 0xcc5d001c, 0x1c728d26    ; 05c10: v_wmma_f32_16x16x4_f32 v[28:35], v[38:39], v[70:71], v[28:35]
    dd 0xbfc60000    ; 05c18: s_wait_dscnt 0x0
    dd 0xbf870112    ; 05c1c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc5d0002, 0x1c0a9d26    ; 05c20: v_wmma_f32_16x16x4_f32 v[2:9], v[38:39], v[78:79], v[2:9]
    dd 0xcc5d001c, 0x1c72912e    ; 05c28: v_wmma_f32_16x16x4_f32 v[28:35], v[46:47], v[72:73], v[28:35]
    dd 0xbf870112    ; 05c30: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc5d0002, 0x1c0aa12e    ; 05c34: v_wmma_f32_16x16x4_f32 v[2:9], v[46:47], v[80:81], v[2:9]
    dd 0xcc5d001c, 0x1c728532    ; 05c3c: v_wmma_f32_16x16x4_f32 v[28:35], v[50:51], v[66:67], v[28:35]
    dd 0xbf870112    ; 05c44: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc5d0002, 0x1c0a9532    ; 05c48: v_wmma_f32_16x16x4_f32 v[2:9], v[50:51], v[74:75], v[2:9]
    dd 0xcc5d001c, 0x1c728934    ; 05c50: v_wmma_f32_16x16x4_f32 v[28:35], v[52:53], v[68:69], v[28:35]
    dd 0xbf8704b2    ; 05c58: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xcc5d0002, 0x1c0a9934    ; 05c5c: v_wmma_f32_16x16x4_f32 v[2:9], v[52:53], v[76:77], v[2:9]
    dd 0xbfc60000    ; 05c64: s_wait_dscnt 0x0
    dd 0xa996ff34, 0x00000300    ; 05c68: s_add_nc_u64 s[22:23], s[52:53], 0x300
    dd 0x8b02ff17, 0x01ffffff    ; 05c70: s_and_b32 s2, s23, 0x1ffffff
    dd 0xbf870499    ; 05c78: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8c17ff02, 0x80000000    ; 05c7c: s_or_b32 s23, s2, 0x80000000
    dd 0xd0710001, 0x7c100000, 0x7c7c0c14    ; 05c84: tensor_load_to_lds s[20:23], s[12:19] th:TH_LOAD_NT
    dd 0x7e000000    ; 05c90: v_nop
    dd 0xbfcb0001    ; 05c94: s_wait_tensorcnt 0x1
    dd 0xbf886f9f    ; 05c98: s_wait_alu depctr_va_vdst(6)
    dd 0xdbfc0140, 0x24000001    ; 05c9c: ds_load_b128 v[36:39], v1 offset:320
    dd 0xbf884f9f    ; 05ca4: s_wait_alu depctr_va_vdst(4)
    dd 0xdbfc0d80, 0x2e000016    ; 05ca8: ds_load_b128 v[46:49], v22 offset:3456
    dd 0xbf880f9f    ; 05cb0: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc0160, 0x32000001    ; 05cb4: ds_load_b128 v[50:53], v1 offset:352
    dd 0xdbfc0d90, 0x36000016    ; 05cbc: ds_load_b128 v[54:57], v22 offset:3472
    dd 0xdbfc1680, 0x3a000052    ; 05cc4: ds_load_b128 v[58:61], v82 offset:5760
    dd 0xdbfc1690, 0x3e000052    ; 05ccc: ds_load_b128 v[62:65], v82 offset:5776
    dd 0xdbfc0dd0, 0x42000016    ; 05cd4: ds_load_b128 v[66:69], v22 offset:3536
    dd 0xdbfc0dc0, 0x46000016    ; 05cdc: ds_load_b128 v[70:73], v22 offset:3520
    dd 0xdbfc16d0, 0x4a000052    ; 05ce4: ds_load_b128 v[74:77], v82 offset:5840
    dd 0xdbfc16c0, 0x4e000052    ; 05cec: ds_load_b128 v[78:81], v82 offset:5824
    dd 0xbe8200ff, 0xffff0000    ; 05cf4: s_mov_b32 s2, 0xffff0000
    dd 0xbfc60009    ; 05cfc: s_wait_dscnt 0x9
    dd 0xcf452090, 0x00240002, 0x19402418    ; 05d00: v_dual_lshlrev_b32 v24, 16, v36 :: v_dual_bitop2_b32 v25, s2, v36 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 05d0c: s_mov_b32 s2, 0xffff0000
    dd 0xbf8704a9    ; 05d14: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x00250002, 0x25402524    ; 05d18: v_dual_lshlrev_b32 v36, 16, v37 :: v_dual_bitop2_b32 v37, s2, v37 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 05d24: s_mov_b32 s2, 0xffff0000
    dd 0xcf452090, 0x00260002, 0x29402628    ; 05d2c: v_dual_lshlrev_b32 v40, 16, v38 :: v_dual_bitop2_b32 v41, s2, v38 bitop3:0x40
    dd 0xbfc60008    ; 05d38: s_wait_dscnt 0x8
    dd 0xcc5d001c, 0x1c725d18    ; 05d3c: v_wmma_f32_16x16x4_f32 v[28:35], v[24:25], v[46:47], v[28:35]
    dd 0xbfc60005    ; 05d44: s_wait_dscnt 0x5
    dd 0xcc5d0002, 0x1c0a7518    ; 05d48: v_wmma_f32_16x16x4_f32 v[2:9], v[24:25], v[58:59], v[2:9]
    dd 0xbe8200ff, 0xffff0000    ; 05d50: s_mov_b32 s2, 0xffff0000
    dd 0xbf8704a9    ; 05d58: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x00270002, 0x19402718    ; 05d5c: v_dual_lshlrev_b32 v24, 16, v39 :: v_dual_bitop2_b32 v25, s2, v39 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 05d68: s_mov_b32 s2, 0xffff0000
    dd 0xcf452090, 0x00320002, 0x27403226    ; 05d70: v_dual_lshlrev_b32 v38, 16, v50 :: v_dual_bitop2_b32 v39, s2, v50 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 05d7c: s_mov_b32 s2, 0xffff0000
    dd 0xbf8704a9    ; 05d84: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x00330002, 0x2f40332e    ; 05d88: v_dual_lshlrev_b32 v46, 16, v51 :: v_dual_bitop2_b32 v47, s2, v51 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 05d94: s_mov_b32 s2, 0xffff0000
    dd 0xcf452090, 0x00340002, 0x33403432    ; 05d9c: v_dual_lshlrev_b32 v50, 16, v52 :: v_dual_bitop2_b32 v51, s2, v52 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 05da8: s_mov_b32 s2, 0xffff0000
    dd 0xbf870139    ; 05db0: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0xcf452090, 0x00350002, 0x35403534    ; 05db4: v_dual_lshlrev_b32 v52, 16, v53 :: v_dual_bitop2_b32 v53, s2, v53 bitop3:0x40
    dd 0xcc5d001c, 0x1c726124    ; 05dc0: v_wmma_f32_16x16x4_f32 v[28:35], v[36:37], v[48:49], v[28:35]
    dd 0xcc5d0002, 0x1c0a7924    ; 05dc8: v_wmma_f32_16x16x4_f32 v[2:9], v[36:37], v[60:61], v[2:9]
    dd 0xcc5d001c, 0x1c726d28    ; 05dd0: v_wmma_f32_16x16x4_f32 v[28:35], v[40:41], v[54:55], v[28:35]
    dd 0xbfc60004    ; 05dd8: s_wait_dscnt 0x4
    dd 0xbf870112    ; 05ddc: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc5d0002, 0x1c0a7d28    ; 05de0: v_wmma_f32_16x16x4_f32 v[2:9], v[40:41], v[62:63], v[2:9]
    dd 0xcc5d001c, 0x1c727118    ; 05de8: v_wmma_f32_16x16x4_f32 v[28:35], v[24:25], v[56:57], v[28:35]
    dd 0xbf870122    ; 05df0: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xcc5d0002, 0x1c0a8118    ; 05df4: v_wmma_f32_16x16x4_f32 v[2:9], v[24:25], v[64:65], v[2:9]
    dd 0xbfc60002    ; 05dfc: s_wait_dscnt 0x2
    dd 0xcc5d001c, 0x1c728d26    ; 05e00: v_wmma_f32_16x16x4_f32 v[28:35], v[38:39], v[70:71], v[28:35]
    dd 0xbfc60000    ; 05e08: s_wait_dscnt 0x0
    dd 0xbf870112    ; 05e0c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc5d0002, 0x1c0a9d26    ; 05e10: v_wmma_f32_16x16x4_f32 v[2:9], v[38:39], v[78:79], v[2:9]
    dd 0xcc5d001c, 0x1c72912e    ; 05e18: v_wmma_f32_16x16x4_f32 v[28:35], v[46:47], v[72:73], v[28:35]
    dd 0xbf870112    ; 05e20: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc5d0002, 0x1c0aa12e    ; 05e24: v_wmma_f32_16x16x4_f32 v[2:9], v[46:47], v[80:81], v[2:9]
    dd 0xcc5d001c, 0x1c728532    ; 05e2c: v_wmma_f32_16x16x4_f32 v[28:35], v[50:51], v[66:67], v[28:35]
    dd 0xbf870112    ; 05e34: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc5d0002, 0x1c0a9532    ; 05e38: v_wmma_f32_16x16x4_f32 v[2:9], v[50:51], v[74:75], v[2:9]
    dd 0xcc5d001c, 0x1c728934    ; 05e40: v_wmma_f32_16x16x4_f32 v[28:35], v[52:53], v[68:69], v[28:35]
    dd 0xbf8704b2    ; 05e48: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xcc5d0002, 0x1c0a9934    ; 05e4c: v_wmma_f32_16x16x4_f32 v[2:9], v[52:53], v[76:77], v[2:9]
    dd 0xbfc60000    ; 05e54: s_wait_dscnt 0x0
    dd 0xa986ff34, 0x00000380    ; 05e58: s_add_nc_u64 s[6:7], s[52:53], 0x380
    dd 0x8b02ff07, 0x01ffffff    ; 05e60: s_and_b32 s2, s7, 0x1ffffff
    dd 0xbf870499    ; 05e68: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8c07ff02, 0x80000000    ; 05e6c: s_or_b32 s7, s2, 0x80000000
    dd 0xd0710001, 0x7c100000, 0x7c7c0c04    ; 05e74: tensor_load_to_lds s[4:7], s[12:19] th:TH_LOAD_NT
    dd 0x7e000000    ; 05e80: v_nop
    dd 0xbfcb0001    ; 05e84: s_wait_tensorcnt 0x1
    dd 0xbf886f9f    ; 05e88: s_wait_alu depctr_va_vdst(6)
    dd 0xdbfc0180, 0x24000001    ; 05e8c: ds_load_b128 v[36:39], v1 offset:384
    dd 0xbf884f9f    ; 05e94: s_wait_alu depctr_va_vdst(4)
    dd 0xdbfc0000, 0x2e000016    ; 05e98: ds_load_b128 v[46:49], v22
    dd 0xbf880f9f    ; 05ea0: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc01a0, 0x32000001    ; 05ea4: ds_load_b128 v[50:53], v1 offset:416
    dd 0xdbfc0010, 0x36000016    ; 05eac: ds_load_b128 v[54:57], v22 offset:16
    dd 0xdbfc0900, 0x3a000052    ; 05eb4: ds_load_b128 v[58:61], v82 offset:2304
    dd 0xdbfc0910, 0x3e000052    ; 05ebc: ds_load_b128 v[62:65], v82 offset:2320
    dd 0xdbfc0050, 0x42000016    ; 05ec4: ds_load_b128 v[66:69], v22 offset:80
    dd 0xdbfc0040, 0x46000016    ; 05ecc: ds_load_b128 v[70:73], v22 offset:64
    dd 0xdbfc0950, 0x4a000052    ; 05ed4: ds_load_b128 v[74:77], v82 offset:2384
    dd 0xdbfc0940, 0x4e000052    ; 05edc: ds_load_b128 v[78:81], v82 offset:2368
    dd 0xbe8200ff, 0xffff0000    ; 05ee4: s_mov_b32 s2, 0xffff0000
    dd 0xbfc60009    ; 05eec: s_wait_dscnt 0x9
    dd 0xcf452090, 0x00240002, 0x19402418    ; 05ef0: v_dual_lshlrev_b32 v24, 16, v36 :: v_dual_bitop2_b32 v25, s2, v36 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 05efc: s_mov_b32 s2, 0xffff0000
    dd 0xbf8704a9    ; 05f04: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x00250002, 0x25402524    ; 05f08: v_dual_lshlrev_b32 v36, 16, v37 :: v_dual_bitop2_b32 v37, s2, v37 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 05f14: s_mov_b32 s2, 0xffff0000
    dd 0xcf452090, 0x00260002, 0x29402628    ; 05f1c: v_dual_lshlrev_b32 v40, 16, v38 :: v_dual_bitop2_b32 v41, s2, v38 bitop3:0x40
    dd 0xbfc60008    ; 05f28: s_wait_dscnt 0x8
    dd 0xcc5d001c, 0x1c725d18    ; 05f2c: v_wmma_f32_16x16x4_f32 v[28:35], v[24:25], v[46:47], v[28:35]
    dd 0xbfc60005    ; 05f34: s_wait_dscnt 0x5
    dd 0xcc5d0002, 0x1c0a7518    ; 05f38: v_wmma_f32_16x16x4_f32 v[2:9], v[24:25], v[58:59], v[2:9]
    dd 0xbe8200ff, 0xffff0000    ; 05f40: s_mov_b32 s2, 0xffff0000
    dd 0xbf8704a9    ; 05f48: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x00270002, 0x19402718    ; 05f4c: v_dual_lshlrev_b32 v24, 16, v39 :: v_dual_bitop2_b32 v25, s2, v39 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 05f58: s_mov_b32 s2, 0xffff0000
    dd 0xcf452090, 0x00320002, 0x27403226    ; 05f60: v_dual_lshlrev_b32 v38, 16, v50 :: v_dual_bitop2_b32 v39, s2, v50 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 05f6c: s_mov_b32 s2, 0xffff0000
    dd 0xbf8704a9    ; 05f74: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x00330002, 0x2f40332e    ; 05f78: v_dual_lshlrev_b32 v46, 16, v51 :: v_dual_bitop2_b32 v47, s2, v51 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 05f84: s_mov_b32 s2, 0xffff0000
    dd 0xcf452090, 0x00340002, 0x33403432    ; 05f8c: v_dual_lshlrev_b32 v50, 16, v52 :: v_dual_bitop2_b32 v51, s2, v52 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 05f98: s_mov_b32 s2, 0xffff0000
    dd 0xbf870139    ; 05fa0: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0xcf452090, 0x00350002, 0x35403534    ; 05fa4: v_dual_lshlrev_b32 v52, 16, v53 :: v_dual_bitop2_b32 v53, s2, v53 bitop3:0x40
    dd 0xcc5d001c, 0x1c726124    ; 05fb0: v_wmma_f32_16x16x4_f32 v[28:35], v[36:37], v[48:49], v[28:35]
    dd 0xcc5d0002, 0x1c0a7924    ; 05fb8: v_wmma_f32_16x16x4_f32 v[2:9], v[36:37], v[60:61], v[2:9]
    dd 0xcc5d001c, 0x1c726d28    ; 05fc0: v_wmma_f32_16x16x4_f32 v[28:35], v[40:41], v[54:55], v[28:35]
    dd 0xbfc60004    ; 05fc8: s_wait_dscnt 0x4
    dd 0xbf870112    ; 05fcc: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc5d0002, 0x1c0a7d28    ; 05fd0: v_wmma_f32_16x16x4_f32 v[2:9], v[40:41], v[62:63], v[2:9]
    dd 0xcc5d001c, 0x1c727118    ; 05fd8: v_wmma_f32_16x16x4_f32 v[28:35], v[24:25], v[56:57], v[28:35]
    dd 0xbf870122    ; 05fe0: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xcc5d0002, 0x1c0a8118    ; 05fe4: v_wmma_f32_16x16x4_f32 v[2:9], v[24:25], v[64:65], v[2:9]
    dd 0xbfc60002    ; 05fec: s_wait_dscnt 0x2
    dd 0xcc5d001c, 0x1c728d26    ; 05ff0: v_wmma_f32_16x16x4_f32 v[28:35], v[38:39], v[70:71], v[28:35]
    dd 0xbfc60000    ; 05ff8: s_wait_dscnt 0x0
    dd 0xbf870112    ; 05ffc: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc5d0002, 0x1c0a9d26    ; 06000: v_wmma_f32_16x16x4_f32 v[2:9], v[38:39], v[78:79], v[2:9]
    dd 0xcc5d001c, 0x1c72912e    ; 06008: v_wmma_f32_16x16x4_f32 v[28:35], v[46:47], v[72:73], v[28:35]
    dd 0xbf870112    ; 06010: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc5d0002, 0x1c0aa12e    ; 06014: v_wmma_f32_16x16x4_f32 v[2:9], v[46:47], v[80:81], v[2:9]
    dd 0xcc5d001c, 0x1c728532    ; 0601c: v_wmma_f32_16x16x4_f32 v[28:35], v[50:51], v[66:67], v[28:35]
    dd 0xbf870112    ; 06024: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc5d0002, 0x1c0a9532    ; 06028: v_wmma_f32_16x16x4_f32 v[2:9], v[50:51], v[74:75], v[2:9]
    dd 0xcc5d001c, 0x1c728934    ; 06030: v_wmma_f32_16x16x4_f32 v[28:35], v[52:53], v[68:69], v[28:35]
    dd 0xbf870002    ; 06038: s_delay_alu instid0(VALU_DEP_2)
    dd 0xcc5d0002, 0x1c0a9934    ; 0603c: v_wmma_f32_16x16x4_f32 v[2:9], v[52:53], v[76:77], v[2:9]
    dd 0xbfc60000    ; 06044: s_wait_dscnt 0x0
    dd 0xbfcb0000    ; 06048: s_wait_tensorcnt 0x0
    dd 0xbf886f9f    ; 0604c: s_wait_alu depctr_va_vdst(6)
    dd 0xdbfc01c0, 0x24000001    ; 06050: ds_load_b128 v[36:39], v1 offset:448
    dd 0xbf884f9f    ; 06058: s_wait_alu depctr_va_vdst(4)
    dd 0xdbfc0d80, 0x2e000016    ; 0605c: ds_load_b128 v[46:49], v22 offset:3456
    dd 0xbf880f9f    ; 06064: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc01e0, 0x32000001    ; 06068: ds_load_b128 v[50:53], v1 offset:480
    dd 0xdbfc0d90, 0x36000016    ; 06070: ds_load_b128 v[54:57], v22 offset:3472
    dd 0xdbfc1680, 0x3a000052    ; 06078: ds_load_b128 v[58:61], v82 offset:5760
    dd 0xdbfc1690, 0x3e000052    ; 06080: ds_load_b128 v[62:65], v82 offset:5776
    dd 0xdbfc0dd0, 0x42000016    ; 06088: ds_load_b128 v[66:69], v22 offset:3536
    dd 0xdbfc0dc0, 0x46000016    ; 06090: ds_load_b128 v[70:73], v22 offset:3520
    dd 0xdbfc16d0, 0x4a000052    ; 06098: ds_load_b128 v[74:77], v82 offset:5840
    dd 0xdbfc16c0, 0x4e000052    ; 060a0: ds_load_b128 v[78:81], v82 offset:5824
    dd 0xbe8200ff, 0xffff0000    ; 060a8: s_mov_b32 s2, 0xffff0000
    dd 0xbfc60009    ; 060b0: s_wait_dscnt 0x9
    dd 0xcf452090, 0x00240002, 0x19402418    ; 060b4: v_dual_lshlrev_b32 v24, 16, v36 :: v_dual_bitop2_b32 v25, s2, v36 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 060c0: s_mov_b32 s2, 0xffff0000
    dd 0xbf8704a9    ; 060c8: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x00250002, 0x25402524    ; 060cc: v_dual_lshlrev_b32 v36, 16, v37 :: v_dual_bitop2_b32 v37, s2, v37 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 060d8: s_mov_b32 s2, 0xffff0000
    dd 0xcf452090, 0x00260002, 0x29402628    ; 060e0: v_dual_lshlrev_b32 v40, 16, v38 :: v_dual_bitop2_b32 v41, s2, v38 bitop3:0x40
    dd 0xbfc60008    ; 060ec: s_wait_dscnt 0x8
    dd 0xcc5d001c, 0x1c725d18    ; 060f0: v_wmma_f32_16x16x4_f32 v[28:35], v[24:25], v[46:47], v[28:35]
    dd 0xbfc60005    ; 060f8: s_wait_dscnt 0x5
    dd 0xcc5d0002, 0x1c0a7518    ; 060fc: v_wmma_f32_16x16x4_f32 v[2:9], v[24:25], v[58:59], v[2:9]
    dd 0xbe8200ff, 0xffff0000    ; 06104: s_mov_b32 s2, 0xffff0000
    dd 0xbf8704a9    ; 0610c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x00270002, 0x19402718    ; 06110: v_dual_lshlrev_b32 v24, 16, v39 :: v_dual_bitop2_b32 v25, s2, v39 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 0611c: s_mov_b32 s2, 0xffff0000
    dd 0xcf452090, 0x00320002, 0x27403226    ; 06124: v_dual_lshlrev_b32 v38, 16, v50 :: v_dual_bitop2_b32 v39, s2, v50 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 06130: s_mov_b32 s2, 0xffff0000
    dd 0xbf8704a9    ; 06138: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x00330002, 0x2f40332e    ; 0613c: v_dual_lshlrev_b32 v46, 16, v51 :: v_dual_bitop2_b32 v47, s2, v51 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 06148: s_mov_b32 s2, 0xffff0000
    dd 0xcf452090, 0x00340002, 0x33403432    ; 06150: v_dual_lshlrev_b32 v50, 16, v52 :: v_dual_bitop2_b32 v51, s2, v52 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 0615c: s_mov_b32 s2, 0xffff0000
    dd 0xbf870139    ; 06164: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0xcf452090, 0x00350002, 0x35403534    ; 06168: v_dual_lshlrev_b32 v52, 16, v53 :: v_dual_bitop2_b32 v53, s2, v53 bitop3:0x40
    dd 0xcc5d001c, 0x1c726124    ; 06174: v_wmma_f32_16x16x4_f32 v[28:35], v[36:37], v[48:49], v[28:35]
    dd 0xcc5d0002, 0x1c0a7924    ; 0617c: v_wmma_f32_16x16x4_f32 v[2:9], v[36:37], v[60:61], v[2:9]
    dd 0xcc5d001c, 0x1c726d28    ; 06184: v_wmma_f32_16x16x4_f32 v[28:35], v[40:41], v[54:55], v[28:35]
    dd 0xbfc60004    ; 0618c: s_wait_dscnt 0x4
    dd 0xbf870112    ; 06190: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc5d0002, 0x1c0a7d28    ; 06194: v_wmma_f32_16x16x4_f32 v[2:9], v[40:41], v[62:63], v[2:9]
    dd 0xcc5d001c, 0x1c727118    ; 0619c: v_wmma_f32_16x16x4_f32 v[28:35], v[24:25], v[56:57], v[28:35]
    dd 0xbf870122    ; 061a4: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xcc5d0002, 0x1c0a8118    ; 061a8: v_wmma_f32_16x16x4_f32 v[2:9], v[24:25], v[64:65], v[2:9]
    dd 0xbfc60002    ; 061b0: s_wait_dscnt 0x2
    dd 0xcc5d001c, 0x1c728d26    ; 061b4: v_wmma_f32_16x16x4_f32 v[28:35], v[38:39], v[70:71], v[28:35]
    dd 0xbfc60000    ; 061bc: s_wait_dscnt 0x0
    dd 0xbf870112    ; 061c0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc5d0002, 0x1c0a9d26    ; 061c4: v_wmma_f32_16x16x4_f32 v[2:9], v[38:39], v[78:79], v[2:9]
    dd 0xcc5d001c, 0x1c72912e    ; 061cc: v_wmma_f32_16x16x4_f32 v[28:35], v[46:47], v[72:73], v[28:35]
    dd 0xbf870112    ; 061d4: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc5d0002, 0x1c0aa12e    ; 061d8: v_wmma_f32_16x16x4_f32 v[2:9], v[46:47], v[80:81], v[2:9]
    dd 0xcc5d001c, 0x1c728532    ; 061e0: v_wmma_f32_16x16x4_f32 v[28:35], v[50:51], v[66:67], v[28:35]
    dd 0xbf870112    ; 061e8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc5d0002, 0x1c0a9532    ; 061ec: v_wmma_f32_16x16x4_f32 v[2:9], v[50:51], v[74:75], v[2:9]
    dd 0xcc5d001c, 0x1c728934    ; 061f4: v_wmma_f32_16x16x4_f32 v[28:35], v[52:53], v[68:69], v[28:35]
    dd 0xbf870002    ; 061fc: s_delay_alu instid0(VALU_DEP_2)
    dd 0xcc5d0002, 0x1c0a9934    ; 06200: v_wmma_f32_16x16x4_f32 v[2:9], v[52:53], v[76:77], v[2:9]
    dd 0xbfc60000    ; 06208: s_wait_dscnt 0x0
    dd 0xbf88ff9b    ; 0620c: s_wait_alu depctr_vm_vsrc(6)
    dd 0x160234ff, 0x00000300    ; 06210: v_mul_u32_u24_e32 v1, 0x300, v26
    dd 0xbf88ff8b    ; 06218: s_wait_alu depctr_vm_vsrc(2)
    dd 0x302c3682    ; 0621c: v_lshlrev_b32_e32 v22, 2, v27
    dd 0xd44c0002, 0x02023688    ; 06220: v_cmp_gt_u32_e64 s2, 8, v27
    dd 0xbf870002    ; 06228: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd6550001, 0x045a0215    ; 0622c: v_add3_u32 v1, s21, v1, v22
    dd 0xbf880f9f    ; 06234: s_wait_alu depctr_va_vdst(0)
    dd 0xd8381800, 0x001d1c01    ; 06238: ds_store_2addr_b32 v1, v28, v29 offset1:24
    dd 0xd8384830, 0x001f1e01    ; 06240: ds_store_2addr_b32 v1, v30, v31 offset0:48 offset1:72
    dd 0xd8387860, 0x00212001    ; 06248: ds_store_2addr_b32 v1, v32, v33 offset0:96 offset1:120
    dd 0xd838a890, 0x00232201    ; 06250: ds_store_2addr_b32 v1, v34, v35 offset0:144 offset1:168
    dd 0xbe832002    ; 06258: s_and_saveexec_b32 s3, s2
    dd 0xbfa50008    ; 0625c: s_cbranch_execz 8
    dd 0xd8382810, 0x00030201    ; 06260: ds_store_2addr_b32 v1, v2, v3 offset0:16 offset1:40
    dd 0xd8385840, 0x00050401    ; 06268: ds_store_2addr_b32 v1, v4, v5 offset0:64 offset1:88
    dd 0xd8388870, 0x00070601    ; 06270: ds_store_2addr_b32 v1, v6, v7 offset0:112 offset1:136
    dd 0xd838b8a0, 0x00090801    ; 06278: ds_store_2addr_b32 v1, v8, v9 offset0:160 offset1:184
    dd 0x8c7e037e    ; 06280: s_or_b32 exec_lo, exec_lo, s3
    dd 0xbfc60000    ; 06284: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 06288: s_barrier_signal -1
    dd 0xbf94ffff    ; 0628c: s_barrier_wait 0xffff
    dd 0xbe83007e    ; 06290: s_mov_b32 s3, exec_lo
    dd 0x7d9200ff, 0x0000007f    ; 06294: v_cmpx_lt_u32_e32 0x7f, v0
    dd 0x8d03037e    ; 0629c: s_xor_b32 s3, exec_lo, s3
    dd 0xbf870009    ; 062a0: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe832203    ; 062a4: s_or_saveexec_b32 s3, s3
    dd 0x7e660244    ; 062a8: v_mov_b32_e32 v51, s68
    dd 0x8d7e037e    ; 062ac: s_xor_b32 exec_lo, exec_lo, s3
    dd 0xbfa500c7    ; 062b0: s_cbranch_execz 199
    dd 0xbf88ff83    ; 062b4: s_wait_alu depctr_vm_vsrc(0)
    dd 0xca2a0080, 0x02000083    ; 062b8: v_dual_mov_b32 v2, 0 :: v_dual_lshrrev_b32 v1, 3, v0
    dd 0xca100080, 0x03040080    ; 062c0: v_dual_mov_b32 v3, 0 :: v_dual_mov_b32 v4, 0
    dd 0x7e0a0280    ; 062c8: v_mov_b32_e32 v5, 0
    dd 0xbe84007e    ; 062cc: s_mov_b32 s4, exec_lo
    dd 0x7d882e87    ; 062d0: v_cmpx_gt_i32_e32 7, v23
    dd 0xbfa500a3    ; 062d4: s_cbranch_execz 163
    dd 0xbe85007e    ; 062d8: s_mov_b32 s5, exec_lo
    dd 0x7d9a2e80    ; 062dc: v_cmpx_ne_u32_e32 0, v23
    dd 0x8d05057e    ; 062e0: s_xor_b32 s5, exec_lo, s5
    dd 0xbfa50051    ; 062e4: s_cbranch_execz 81
    dd 0x4a042ec1    ; 062e8: v_add_nc_u32_e32 v2, -1, v23
    dd 0x160602ff, 0x00000060    ; 062ec: v_mul_u32_u24_e32 v3, 0x60, v1
    dd 0xbf870092    ; 062f4: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd72d0004, 0x0201ff02, 0xaaaaaaab    ; 062f8: v_mul_hi_u32 v4, v2, 0xaaaaaaab
    dd 0x32080882    ; 06304: v_lshrrev_b32_e32 v4, 2, v4
    dd 0xbf870091    ; 06308: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd72c0004, 0x02010d04    ; 0630c: v_mul_lo_u32 v4, v4, 6
    dd 0x4c040902    ; 06314: v_sub_nc_u32_e32 v2, v2, v4
    dd 0xbf870091    ; 06318: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x30040484    ; 0631c: v_lshlrev_b32_e32 v2, 4, v2
    dd 0xd6550018, 0x03fe0503, 0x00010200    ; 06320: v_add3_u32 v24, v3, v2, 0x10200
    dd 0xbf880f9f    ; 0632c: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc0000, 0x02000018    ; 06330: ds_load_b128 v[2:5], v24
    dd 0xdbfc6c00, 0x06000018    ; 06338: ds_load_b128 v[6:9], v24 offset:27648
    dd 0xdbfc1b00, 0x1c000018    ; 06340: ds_load_b128 v[28:31], v24 offset:6912
    dd 0xdbfc8700, 0x20000018    ; 06348: ds_load_b128 v[32:35], v24 offset:34560
    dd 0xdbfc3600, 0x24000018    ; 06350: ds_load_b128 v[36:39], v24 offset:13824
    dd 0xdbfca200, 0x2e000018    ; 06358: ds_load_b128 v[46:49], v24 offset:41472
    dd 0xdbfc5100, 0x32000018    ; 06360: ds_load_b128 v[50:53], v24 offset:20736
    dd 0xdbfcbd00, 0x36000018    ; 06368: ds_load_b128 v[54:57], v24 offset:48384
    dd 0xbfc60007    ; 06370: s_wait_dscnt 0x7
    dd 0xcc294004, 0x0a010104    ; 06374: v_pk_add_f32 v[4:5], v[4:5], 0 op_sel_hi:[1,0]
    dd 0xcc294002, 0x0a010102    ; 0637c: v_pk_add_f32 v[2:3], v[2:3], 0 op_sel_hi:[1,0]
    dd 0xbfc60006    ; 06384: s_wait_dscnt 0x6
    dd 0xbf870112    ; 06388: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc294004, 0x1a021104    ; 0638c: v_pk_add_f32 v[4:5], v[4:5], v[8:9]
    dd 0xcc294002, 0x1a020d02    ; 06394: v_pk_add_f32 v[2:3], v[2:3], v[6:7]
    dd 0xbfc60005    ; 0639c: s_wait_dscnt 0x5
    dd 0xbf870112    ; 063a0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc294004, 0x1a023d04    ; 063a4: v_pk_add_f32 v[4:5], v[4:5], v[30:31]
    dd 0xcc294002, 0x1a023902    ; 063ac: v_pk_add_f32 v[2:3], v[2:3], v[28:29]
    dd 0xbfc60004    ; 063b4: s_wait_dscnt 0x4
    dd 0xbf870112    ; 063b8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc294004, 0x1a024504    ; 063bc: v_pk_add_f32 v[4:5], v[4:5], v[34:35]
    dd 0xcc294002, 0x1a024102    ; 063c4: v_pk_add_f32 v[2:3], v[2:3], v[32:33]
    dd 0xbfc60003    ; 063cc: s_wait_dscnt 0x3
    dd 0xbf870112    ; 063d0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc294004, 0x1a024d04    ; 063d4: v_pk_add_f32 v[4:5], v[4:5], v[38:39]
    dd 0xcc294002, 0x1a024902    ; 063dc: v_pk_add_f32 v[2:3], v[2:3], v[36:37]
    dd 0xbfc60002    ; 063e4: s_wait_dscnt 0x2
    dd 0xbf870112    ; 063e8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc294004, 0x1a026104    ; 063ec: v_pk_add_f32 v[4:5], v[4:5], v[48:49]
    dd 0xcc294002, 0x1a025d02    ; 063f4: v_pk_add_f32 v[2:3], v[2:3], v[46:47]
    dd 0xbfc60001    ; 063fc: s_wait_dscnt 0x1
    dd 0xbf870112    ; 06400: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc294004, 0x1a026904    ; 06404: v_pk_add_f32 v[4:5], v[4:5], v[52:53]
    dd 0xcc294002, 0x1a026502    ; 0640c: v_pk_add_f32 v[2:3], v[2:3], v[50:51]
    dd 0xbfc60000    ; 06414: s_wait_dscnt 0x0
    dd 0xbf870112    ; 06418: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc294004, 0x1a027104    ; 0641c: v_pk_add_f32 v[4:5], v[4:5], v[56:57]
    dd 0xcc294002, 0x1a026d02    ; 06424: v_pk_add_f32 v[2:3], v[2:3], v[54:55]
    dd 0xbe853005    ; 0642c: s_and_not1_saveexec_b32 s5, s5
    dd 0xbfa5004b    ; 06430: s_cbranch_execz 75
    dd 0xca220080, 0x05200283    ; 06434: v_dual_mov_b32 v5, 0 :: v_dual_lshlrev_b32 v32, 3, v1
    dd 0xbe8600ff, 0x0001da00    ; 0643c: s_mov_b32 s6, 0x1da00
    dd 0xbf870481    ; 06444: s_delay_alu instid0(VALU_DEP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf212080, 0x00000006, 0x02542004    ; 06448: v_dual_mov_b32 v4, 0 :: v_dual_bitop2_b32 v2, s6, v32 bitop3:0x54
    dd 0x4a0c40ff, 0x0001da80    ; 06454: v_add_nc_u32_e32 v6, 0x1da80, v32
    dd 0x381040ff, 0x0001db00    ; 0645c: v_or_b32_e32 v8, 0x1db00, v32
    dd 0xbf88ff83    ; 06464: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a3040ff, 0x0001db80    ; 06468: v_add_nc_u32_e32 v24, 0x1db80, v32
    dd 0x383840ff, 0x0001dc00    ; 06470: v_or_b32_e32 v28, 0x1dc00, v32
    dd 0x4a3c40ff, 0x0001dc80    ; 06478: v_add_nc_u32_e32 v30, 0x1dc80, v32
    dd 0xbf885f9f    ; 06480: s_wait_alu depctr_va_vdst(5)
    dd 0xd9d80000, 0x02000002    ; 06484: ds_load_b64 v[2:3], v2
    dd 0xbf884f9f    ; 0648c: s_wait_alu depctr_va_vdst(4)
    dd 0xd9d80000, 0x06000006    ; 06490: ds_load_b64 v[6:7], v6
    dd 0xbf883f9f    ; 06498: s_wait_alu depctr_va_vdst(3)
    dd 0xd9d80000, 0x08000008    ; 0649c: ds_load_b64 v[8:9], v8
    dd 0xbf882f9f    ; 064a4: s_wait_alu depctr_va_vdst(2)
    dd 0xd9d80000, 0x18000018    ; 064a8: ds_load_b64 v[24:25], v24
    dd 0xbf881f9f    ; 064b0: s_wait_alu depctr_va_vdst(1)
    dd 0xd9d80000, 0x1c00001c    ; 064b4: ds_load_b64 v[28:29], v28
    dd 0xbf880f9f    ; 064bc: s_wait_alu depctr_va_vdst(0)
    dd 0xd9d80000, 0x1e00001e    ; 064c0: ds_load_b64 v[30:31], v30
    dd 0x384240ff, 0x0001dd00    ; 064c8: v_or_b32_e32 v33, 0x1dd00, v32
    dd 0x4a4440ff, 0x0001dd80    ; 064d0: v_add_nc_u32_e32 v34, 0x1dd80, v32
    dd 0xbf880f9f    ; 064d8: s_wait_alu depctr_va_vdst(0)
    dd 0xd9d80000, 0x20000021    ; 064dc: ds_load_b64 v[32:33], v33
    dd 0xd9d80000, 0x22000022    ; 064e4: ds_load_b64 v[34:35], v34
    dd 0xbfc60007    ; 064ec: s_wait_dscnt 0x7
    dd 0xbf88ff9b    ; 064f0: s_wait_alu depctr_vm_vsrc(6)
    dd 0xcc294002, 0x0a010102    ; 064f4: v_pk_add_f32 v[2:3], v[2:3], 0 op_sel_hi:[1,0]
    dd 0xbfc60006    ; 064fc: s_wait_dscnt 0x6
    dd 0xbf8700a1    ; 06500: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xcc294002, 0x1a020d02    ; 06504: v_pk_add_f32 v[2:3], v[2:3], v[6:7]
    dd 0xbfc60005    ; 0650c: s_wait_dscnt 0x5
    dd 0xcc294002, 0x1a021102    ; 06510: v_pk_add_f32 v[2:3], v[2:3], v[8:9]
    dd 0xbfc60004    ; 06518: s_wait_dscnt 0x4
    dd 0xbf8700a1    ; 0651c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xcc294002, 0x1a023102    ; 06520: v_pk_add_f32 v[2:3], v[2:3], v[24:25]
    dd 0xbfc60003    ; 06528: s_wait_dscnt 0x3
    dd 0xcc294002, 0x1a023902    ; 0652c: v_pk_add_f32 v[2:3], v[2:3], v[28:29]
    dd 0xbfc60002    ; 06534: s_wait_dscnt 0x2
    dd 0xbf8700a1    ; 06538: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xcc294002, 0x1a023d02    ; 0653c: v_pk_add_f32 v[2:3], v[2:3], v[30:31]
    dd 0xbfc60001    ; 06544: s_wait_dscnt 0x1
    dd 0xcc294002, 0x1a024102    ; 06548: v_pk_add_f32 v[2:3], v[2:3], v[32:33]
    dd 0xbfc60000    ; 06550: s_wait_dscnt 0x0
    dd 0xbf870001    ; 06554: s_delay_alu instid0(VALU_DEP_1)
    dd 0xcc294002, 0x1a024502    ; 06558: v_pk_add_f32 v[2:3], v[2:3], v[34:35]
    dd 0x8c7e057e    ; 06560: s_or_b32 exec_lo, exec_lo, s5
    dd 0xbf8700b9    ; 06564: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(VALU_DEP_1)
    dd 0x8c7e047e    ; 06568: s_or_b32 exec_lo, exec_lo, s4
    dd 0x38020241    ; 0656c: v_or_b32_e32 v1, s65, v1
    dd 0xbe84007e    ; 06570: s_mov_b32 s4, exec_lo
    dd 0x7d880244    ; 06574: v_cmpx_gt_i32_e32 s68, v1
    dd 0xbfa50012    ; 06578: s_cbranch_execz 18
    dd 0xf4102180, 0xf80000a8    ; 0657c: s_load_b64 s[6:7], s[0:1], 0xa8 nv
    dd 0x300c2e84    ; 06584: v_lshlrev_b32_e32 v6, 4, v23
    dd 0x840c8743    ; 06588: s_lshl_b32 s12, s67, 7
    dd 0x7e0e0280    ; 0658c: v_mov_b32_e32 v7, 0
    dd 0xbe8d0080    ; 06590: s_mov_b32 s13, 0
    dd 0xbfc70000    ; 06594: s_wait_kmcnt 0x0
    dd 0xbf88ff97    ; 06598: s_wait_alu depctr_vm_vsrc(5)
    dd 0xd6fa0008, 0x0019ff01, 0x00002800    ; 0659c: v_mad_nc_u64_u32 v[8:9], v1, 0x2800, s[6:7]
    dd 0xbf870091    ; 065a8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x5010100c    ; 065ac: v_add_nc_u64_e32 v[8:9], s[12:13], v[8:9]
    dd 0x500c0d08    ; 065b0: v_add_nc_u64_e32 v[6:7], v[8:9], v[6:7]
    dd 0xbf880f9f    ; 065b4: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x01000000, 0x00000006    ; 065b8: global_store_b128 v[6:7], v[2:5], off
    dd 0xbfc50000    ; 065c4: s_wait_xcnt 0x0
    dd 0x8c7e047e    ; 065c8: s_or_b32 exec_lo, exec_lo, s4
    dd 0x7e660244    ; 065cc: v_mov_b32_e32 v51, s68
    dd 0x8c7e037e    ; 065d0: s_or_b32 exec_lo, exec_lo, s3
    dd 0xbfc10000    ; 065d4: s_wait_storecnt 0x0
    dd 0xbf068080    ; 065d8: s_cmp_eq_u32 0, 0
    dd 0xbe804fc1    ; 065dc: s_barrier_signal_isfirst -1
    dd 0xbf94ffff    ; 065e0: s_barrier_wait 0xffff
    dd 0xbfa10001    ; 065e4: s_cbranch_scc0 1
    dd 0xbe804ec3    ; 065e8: s_barrier_signal -3
    dd 0xbf94fffd    ; 065ec: s_barrier_wait 0xfffd
    dd 0xee0ac07c, 0x00040000, 0x00000000    ; 065f0: global_inv scope:SCOPE_SE
    dd 0xf4102100, 0xf8000078    ; 065fc: s_load_b64 s[4:5], s[0:1], 0x78 nv
    dd 0xcf212080, 0x00000083, 0x35400031    ; 06604: v_dual_mov_b32 v49, 0 :: v_dual_bitop2_b32 v53, 3, v0 bitop3:0x40
    dd 0xd6560000, 0x04690242    ; 06610: v_lshl_or_b32 v0, s66, 1, v26
    dd 0xcf208080, 0x00000080, 0x26000032    ; 06618: v_dual_mov_b32 v50, 0 :: v_dual_mov_b32 v38, 0
    dd 0xca100080, 0x27280080    ; 06624: v_dual_mov_b32 v39, 0 :: v_dual_mov_b32 v40, 0
    dd 0xca100080, 0x292e0080    ; 0662c: v_dual_mov_b32 v41, 0 :: v_dual_mov_b32 v46, 0
    dd 0xca100080, 0x2f300080    ; 06634: v_dual_mov_b32 v47, 0 :: v_dual_mov_b32 v48, 0
    dd 0xbf88ff83    ; 0663c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xca100080, 0x171c0080    ; 06640: v_dual_mov_b32 v23, 0 :: v_dual_mov_b32 v28, 0
    dd 0xf4102180, 0xf80000a8    ; 06648: s_load_b64 s[6:7], s[0:1], 0xa8 nv
    dd 0xca100080, 0x1d1e0080    ; 06650: v_dual_mov_b32 v29, 0 :: v_dual_mov_b32 v30, 0
    dd 0xca100080, 0x1f200080    ; 06658: v_dual_mov_b32 v31, 0 :: v_dual_mov_b32 v32, 0
    dd 0x7e420280    ; 06660: v_mov_b32_e32 v33, 0
    dd 0xbe8d0080    ; 06664: s_mov_b32 s13, 0
    dd 0x7e440280    ; 06668: v_mov_b32_e32 v34, 0
    dd 0x8b037e23    ; 0666c: s_and_b32 s3, s35, exec_lo
    dd 0x7e460280    ; 06670: v_mov_b32_e32 v35, 0
    dd 0x96099442    ; 06674: s_mul_i32 s9, s66, 20
    dd 0x7e480280    ; 06678: v_mov_b32_e32 v36, 0
    dd 0x98038384    ; 0667c: s_cselect_b32 s3, 4, 3
    dd 0x7e4a0280    ; 06680: v_mov_b32_e32 v37, 0
    dd 0x8b0c7e2d    ; 06684: s_and_b32 s12, s45, exec_lo
    dd 0x7e6c0280    ; 06688: v_mov_b32_e32 v54, 0
    dd 0x98038203    ; 0668c: s_cselect_b32 s3, s3, 2
    dd 0x7e0e0280    ; 06690: v_mov_b32_e32 v7, 0
    dd 0x8b0c7e2f    ; 06694: s_and_b32 s12, s47, exec_lo
    dd 0x7e6e0280    ; 06698: v_mov_b32_e32 v55, 0
    dd 0x98038103    ; 0669c: s_cselect_b32 s3, s3, 1
    dd 0xd60b0000, 0x010d1500    ; 066a0: v_mad_u32_u24 v0, v0, 10, s67
    dd 0x810c4309    ; 066a8: s_add_co_i32 s12, s9, s67
    dd 0x7c986a03    ; 066ac: v_cmp_gt_u32_e32 vcc_lo, s3, v53
    dd 0xbf0a900c    ; 066b0: s_cmp_lt_u32 s12, 16
    dd 0xbe8c0032    ; 066b4: s_mov_b32 s12, s50
    dd 0xd44c0003, 0x02020090    ; 066b8: v_cmp_gt_u32_e64 s3, 16, v0
    dd 0x980e80c1    ; 066c0: s_cselect_b32 s14, -1, 0
    dd 0x4a680041    ; 066c4: v_add_nc_u32_e32 v52, s65, v0
    dd 0x8c0f4341    ; 066c8: s_or_b32 s15, s65, s67
    dd 0x02046a80    ; 066cc: v_cndmask_b32_e32 v2, 0, v53, vcc_lo
    dd 0x810f090f    ; 066d0: s_add_co_i32 s15, s15, s9
    dd 0xbfc70000    ; 066d4: s_wait_kmcnt 0x0
    dd 0xa9840c04    ; 066d8: s_add_nc_u64 s[4:5], s[4:5], s[12:13]
    dd 0x7c82660f    ; 066dc: v_cmp_lt_i32_e32 vcc_lo, s15, v51
    dd 0x50010404    ; 066e0: v_add_nc_u64_e32 v[0:1], s[4:5], v[130:131]
    dd 0xd4410004, 0x02026734    ; 066e4: v_cmp_lt_i32_e64 s4, v52, v51
    dd 0x4a08042e    ; 066ec: v_add_nc_u32_e32 v4, s46, v2
    dd 0x8b096a0e    ; 066f0: s_and_b32 s9, s14, vcc_lo
    dd 0xbf880f9f    ; 066f4: s_wait_alu depctr_va_vdst(0)
    dd 0xee05c07c, 0x00000000, 0x00000000    ; 066f8: global_load_b128 v[0:3], v[0:1], off
    dd 0xd6fb0004, 0x0019ff04, 0x00002800    ; 06704: v_mad_nc_i64_i32 v[4:5], v4, 0x2800, s[6:7]
    dd 0x8b0c0403    ; 06710: s_and_b32 s12, s3, s4
    dd 0xbf880f9f    ; 06714: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850009    ; 06718: s_clause 0x9
    dd 0xee05007c, 0x00000018, 0x00000404    ; 0671c: global_load_b32 v24, v[4:5], off offset:4
    dd 0xee05007c, 0x00000046, 0x00008404    ; 06728: global_load_b32 v70, v[4:5], off offset:132
    dd 0xee05007c, 0x00000045, 0x00010404    ; 06734: global_load_b32 v69, v[4:5], off offset:260
    dd 0xee05007c, 0x00000008, 0x00018404    ; 06740: global_load_b32 v8, v[4:5], off offset:388
    dd 0xee05007c, 0x00000009, 0x00020404    ; 0674c: global_load_b32 v9, v[4:5], off offset:516
    dd 0xee05007c, 0x00000044, 0x00028404    ; 06758: global_load_b32 v68, v[4:5], off offset:644
    dd 0xee05007c, 0x00000040, 0x00030404    ; 06764: global_load_b32 v64, v[4:5], off offset:772
    dd 0xee05007c, 0x00000041, 0x00038404    ; 06770: global_load_b32 v65, v[4:5], off offset:900
    dd 0xee05007c, 0x00000042, 0x00040404    ; 0677c: global_load_b32 v66, v[4:5], off offset:1028
    dd 0xee05007c, 0x00000043, 0x00048404    ; 06788: global_load_b32 v67, v[4:5], off offset:1156
    dd 0xbfc50000    ; 06794: s_wait_xcnt 0x0
    dd 0xbe832009    ; 06798: s_and_saveexec_b32 s3, s9
    dd 0xbfa500ba    ; 0679c: s_cbranch_execz 186
    dd 0xca100080, 0x31320080    ; 067a0: v_dual_mov_b32 v49, 0 :: v_dual_mov_b32 v50, 0
    dd 0xca100080, 0x26260080    ; 067a8: v_dual_mov_b32 v38, 0 :: v_dual_mov_b32 v39, 0
    dd 0xca100080, 0x28280080    ; 067b0: v_dual_mov_b32 v40, 0 :: v_dual_mov_b32 v41, 0
    dd 0xca100080, 0x2e2e0080    ; 067b8: v_dual_mov_b32 v46, 0 :: v_dual_mov_b32 v47, 0
    dd 0xca100080, 0x30160080    ; 067c0: v_dual_mov_b32 v48, 0 :: v_dual_mov_b32 v23, 0
    dd 0xca100080, 0x1c1c0080    ; 067c8: v_dual_mov_b32 v28, 0 :: v_dual_mov_b32 v29, 0
    dd 0xca100080, 0x1e1e0080    ; 067d0: v_dual_mov_b32 v30, 0 :: v_dual_mov_b32 v31, 0
    dd 0xca100080, 0x20200080    ; 067d8: v_dual_mov_b32 v32, 0 :: v_dual_mov_b32 v33, 0
    dd 0xca100080, 0x22220080    ; 067e0: v_dual_mov_b32 v34, 0 :: v_dual_mov_b32 v35, 0
    dd 0xca100080, 0x24240080    ; 067e8: v_dual_mov_b32 v36, 0 :: v_dual_mov_b32 v37, 0
    dd 0x7e6e0280    ; 067f0: v_mov_b32_e32 v55, 0
    dd 0xbe84200c    ; 067f4: s_and_saveexec_b32 s4, s12
    dd 0xbfa50092    ; 067f8: s_cbranch_execz 146
    dd 0xbf88ff83    ; 067fc: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd6fa0004, 0x0019ff34, 0x00002800    ; 06800: v_mad_nc_u64_u32 v[4:5], v52, 0x2800, s[6:7]
    dd 0x7e2e0280    ; 0680c: v_mov_b32_e32 v23, 0
    dd 0xbf870191    ; 06810: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xca100117, 0x302e0117    ; 06814: v_dual_mov_b32 v48, v23 :: v_dual_mov_b32 v47, v23
    dd 0x500c2d04    ; 0681c: v_add_nc_u64_e32 v[6:7], v[4:5], v[22:23]
    dd 0xca100117, 0x2e280117    ; 06820: v_dual_mov_b32 v46, v23 :: v_dual_mov_b32 v41, v23
    dd 0xca100117, 0x28260117    ; 06828: v_dual_mov_b32 v40, v23 :: v_dual_mov_b32 v39, v23
    dd 0x7e4c0317    ; 06830: v_mov_b32_e32 v38, v23
    dd 0xbf883f9f    ; 06834: s_wait_alu depctr_va_vdst(3)
    dd 0xbf850009    ; 06838: s_clause 0x9
    dd 0xee05007c, 0x00000025, 0x00003006    ; 0683c: global_load_b32 v37, v[6:7], off offset:48
    dd 0xee05007c, 0x00000024, 0x0000b006    ; 06848: global_load_b32 v36, v[6:7], off offset:176
    dd 0xee05007c, 0x00000023, 0x00013006    ; 06854: global_load_b32 v35, v[6:7], off offset:304
    dd 0xee05007c, 0x00000022, 0x0001b006    ; 06860: global_load_b32 v34, v[6:7], off offset:432
    dd 0xee05007c, 0x00000021, 0x00023006    ; 0686c: global_load_b32 v33, v[6:7], off offset:560
    dd 0xee05007c, 0x00000020, 0x0002b006    ; 06878: global_load_b32 v32, v[6:7], off offset:688
    dd 0xee05007c, 0x0000001f, 0x00033006    ; 06884: global_load_b32 v31, v[6:7], off offset:816
    dd 0xee05007c, 0x0000001e, 0x0003b006    ; 06890: global_load_b32 v30, v[6:7], off offset:944
    dd 0xee05007c, 0x0000001d, 0x00043006    ; 0689c: global_load_b32 v29, v[6:7], off offset:1072
    dd 0xee05007c, 0x0000001c, 0x0004b006    ; 068a8: global_load_b32 v28, v[6:7], off offset:1200
    dd 0xca100117, 0x32300117    ; 068b4: v_dual_mov_b32 v50, v23 :: v_dual_mov_b32 v49, v23
    dd 0xbfc50000    ; 068bc: s_wait_xcnt 0x0
    dd 0xbe852002    ; 068c0: s_and_saveexec_b32 s5, s2
    dd 0xbfa50020    ; 068c4: s_cbranch_execz 32
    dd 0xbf880f9f    ; 068c8: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850009    ; 068cc: s_clause 0x9
    dd 0xee05007c, 0x00000017, 0x00001006    ; 068d0: global_load_b32 v23, v[6:7], off offset:16
    dd 0xee05007c, 0x00000030, 0x00009006    ; 068dc: global_load_b32 v48, v[6:7], off offset:144
    dd 0xee05007c, 0x0000002f, 0x00011006    ; 068e8: global_load_b32 v47, v[6:7], off offset:272
    dd 0xee05007c, 0x0000002e, 0x00019006    ; 068f4: global_load_b32 v46, v[6:7], off offset:400
    dd 0xee05007c, 0x00000029, 0x00021006    ; 06900: global_load_b32 v41, v[6:7], off offset:528
    dd 0xee05007c, 0x00000028, 0x00029006    ; 0690c: global_load_b32 v40, v[6:7], off offset:656
    dd 0xee05007c, 0x00000027, 0x00031006    ; 06918: global_load_b32 v39, v[6:7], off offset:784
    dd 0xee05007c, 0x00000026, 0x00039006    ; 06924: global_load_b32 v38, v[6:7], off offset:912
    dd 0xee05007c, 0x00000032, 0x00041006    ; 06930: global_load_b32 v50, v[6:7], off offset:1040
    dd 0xee05007c, 0x00000031, 0x00049006    ; 0693c: global_load_b32 v49, v[6:7], off offset:1168
    dd 0xbfc50000    ; 06948: s_wait_xcnt 0x0
    dd 0x8c7e057e    ; 0694c: s_or_b32 exec_lo, exec_lo, s5
    dd 0xbf88ff83    ; 06950: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf850009    ; 06954: s_clause 0x9
    dd 0xee05007c, 0x00000006, 0x00000004    ; 06958: global_load_b32 v6, v[4:5], off
    dd 0xee05007c, 0x00000007, 0x00008004    ; 06964: global_load_b32 v7, v[4:5], off offset:128
    dd 0xee05007c, 0x00000019, 0x00010004    ; 06970: global_load_b32 v25, v[4:5], off offset:256
    dd 0xee05007c, 0x00000036, 0x00018004    ; 0697c: global_load_b32 v54, v[4:5], off offset:384
    dd 0xee05007c, 0x00000037, 0x00020004    ; 06988: global_load_b32 v55, v[4:5], off offset:512
    dd 0xee05007c, 0x00000038, 0x00028004    ; 06994: global_load_b32 v56, v[4:5], off offset:640
    dd 0xee05007c, 0x00000039, 0x00030004    ; 069a0: global_load_b32 v57, v[4:5], off offset:768
    dd 0xee05007c, 0x0000003a, 0x00038004    ; 069ac: global_load_b32 v58, v[4:5], off offset:896
    dd 0xee05007c, 0x0000003b, 0x00040004    ; 069b8: global_load_b32 v59, v[4:5], off offset:1024
    dd 0xee05007c, 0x0000003c, 0x00048004    ; 069c4: global_load_b32 v60, v[4:5], off offset:1152
    dd 0xbfc00009    ; 069d0: s_wait_loadcnt 0x9
    dd 0xbfc50000    ; 069d4: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 069d8: s_wait_alu depctr_vm_vsrc(0)
    dd 0x06080c80    ; 069dc: v_add_f32_e32 v4, 0, v6
    dd 0xbfc00008    ; 069e0: s_wait_loadcnt 0x8
    dd 0xbf8700a1    ; 069e4: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x06080907    ; 069e8: v_add_f32_e32 v4, v7, v4
    dd 0xbfc00007    ; 069ec: s_wait_loadcnt 0x7
    dd 0x06080919    ; 069f0: v_add_f32_e32 v4, v25, v4
    dd 0xbfc00006    ; 069f4: s_wait_loadcnt 0x6
    dd 0xbf8700a1    ; 069f8: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x06080936    ; 069fc: v_add_f32_e32 v4, v54, v4
    dd 0xbfc00005    ; 06a00: s_wait_loadcnt 0x5
    dd 0x06080937    ; 06a04: v_add_f32_e32 v4, v55, v4
    dd 0xbfc00004    ; 06a08: s_wait_loadcnt 0x4
    dd 0xbf8700a1    ; 06a0c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x06080938    ; 06a10: v_add_f32_e32 v4, v56, v4
    dd 0xbfc00003    ; 06a14: s_wait_loadcnt 0x3
    dd 0x06080939    ; 06a18: v_add_f32_e32 v4, v57, v4
    dd 0xbfc00002    ; 06a1c: s_wait_loadcnt 0x2
    dd 0xbf8700a1    ; 06a20: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x0608093a    ; 06a24: v_add_f32_e32 v4, v58, v4
    dd 0xbfc00001    ; 06a28: s_wait_loadcnt 0x1
    dd 0x0608093b    ; 06a2c: v_add_f32_e32 v4, v59, v4
    dd 0xbfc00000    ; 06a30: s_wait_loadcnt 0x0
    dd 0xbf870091    ; 06a34: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x0608093c    ; 06a38: v_add_f32_e32 v4, v60, v4
    dd 0x106e08ff, 0x384ccccd    ; 06a3c: v_mul_f32_e32 v55, 0x384ccccd, v4
    dd 0x8c7e047e    ; 06a44: s_or_b32 exec_lo, exec_lo, s4
    dd 0xf4104400, 0xf8000068    ; 06a48: s_load_b128 s[16:19], s[0:1], 0x68 nv
    dd 0x7e320280    ; 06a50: v_mov_b32_e32 v25, 0
    dd 0xbfc70000    ; 06a54: s_wait_kmcnt 0x0
    dd 0xbf88af9f    ; 06a58: s_wait_alu depctr_va_vdst(10)
    dd 0xee050010, 0x00010007, 0x0000201b    ; 06a5c: global_load_b32 v7, v27, s[16:17] offset:32 scale_offset
    dd 0xbf888f9f    ; 06a68: s_wait_alu depctr_va_vdst(8)
    dd 0xee050010, 0x00010036, 0x0000001b    ; 06a6c: global_load_b32 v54, v27, s[16:17] scale_offset
    dd 0xbf880f8b    ; 06a78: s_wait_alu depctr_va_vdst(0) depctr_vm_vsrc(2)
    dd 0xee058012, 0x00000004, 0x00000019    ; 06a7c: global_load_b96 v[4:6], v25, s[18:19]
    dd 0xbfc50000    ; 06a88: s_wait_xcnt 0x0
    dd 0x8c7e037e    ; 06a8c: s_or_b32 exec_lo, exec_lo, s3
    dd 0xbfc00000    ; 06a90: s_wait_loadcnt 0x0
    dd 0xbf068080    ; 06a94: s_cmp_eq_u32 0, 0
    dd 0xbe804fc1    ; 06a98: s_barrier_signal_isfirst -1
    dd 0xbf94ffff    ; 06a9c: s_barrier_wait 0xffff
    dd 0xbfa10001    ; 06aa0: s_cbranch_scc0 1
    dd 0xbe804ec3    ; 06aa4: s_barrier_signal -3
    dd 0xbf94fffd    ; 06aa8: s_barrier_wait 0xfffd
    dd 0xbfc00009    ; 06aac: s_wait_loadcnt 0x9
    dd 0x068e3080    ; 06ab0: v_add_f32_e32 v71, 0, v24
    dd 0xbf88ff83    ; 06ab4: s_wait_alu depctr_vm_vsrc(0)
    dd 0xca220080, 0x19193083    ; 06ab8: v_dual_mov_b32 v25, 0 :: v_dual_lshlrev_b32 v24, 3, v152
    dd 0xbe8300ff, 0xffff0000    ; 06ac0: s_mov_b32 s3, 0xffff0000
    dd 0xbf8704a9    ; 06ac8: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x00000003, 0x39400038    ; 06acc: v_dual_lshlrev_b32 v56, 16, v0 :: v_dual_bitop2_b32 v57, s3, v0 bitop3:0x40
    dd 0xbe8300ff, 0xffff0000    ; 06ad8: s_mov_b32 s3, 0xffff0000
    dd 0xcf452090, 0x00010003, 0x3b40013a    ; 06ae0: v_dual_lshlrev_b32 v58, 16, v1 :: v_dual_bitop2_b32 v59, s3, v1 bitop3:0x40
    dd 0xbe8300ff, 0xffff0000    ; 06aec: s_mov_b32 s3, 0xffff0000
    dd 0xbf8704a9    ; 06af4: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x00020003, 0x3d40023c    ; 06af8: v_dual_lshlrev_b32 v60, 16, v2 :: v_dual_bitop2_b32 v61, s3, v2 bitop3:0x40
    dd 0xbe8300ff, 0xffff0000    ; 06b04: s_mov_b32 s3, 0xffff0000
    dd 0xcf452090, 0x00030003, 0x3f40033e    ; 06b0c: v_dual_lshlrev_b32 v62, 16, v3 :: v_dual_bitop2_b32 v63, s3, v3 bitop3:0x40
    dd 0xbfc00008    ; 06b18: s_wait_loadcnt 0x8
    dd 0x068c8f46    ; 06b1c: v_add_f32_e32 v70, v70, v71
    dd 0xbf850001    ; 06b20: s_clause 0x1
    dd 0xf4102100, 0xf8000098    ; 06b24: s_load_b64 s[4:5], s[0:1], 0x98 nv
    dd 0xf4100340, 0xf80000c0    ; 06b2c: s_load_b32 s13, s[0:1], 0xc0 nv
    dd 0xa9863206    ; 06b34: s_add_nc_u64 s[6:7], s[6:7], s[50:51]
    dd 0xbfc00007    ; 06b38: s_wait_loadcnt 0x7
    dd 0x068a8d45    ; 06b3c: v_add_f32_e32 v69, v69, v70
    dd 0x8b037e40    ; 06b40: s_and_b32 s3, s64, exec_lo
    dd 0xbfc00006    ; 06b44: s_wait_loadcnt 0x6
    dd 0xbf8700a1    ; 06b48: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x06108b08    ; 06b4c: v_add_f32_e32 v8, v8, v69
    dd 0xbfc00005    ; 06b50: s_wait_loadcnt 0x5
    dd 0x06101109    ; 06b54: v_add_f32_e32 v8, v9, v8
    dd 0xbfc00004    ; 06b58: s_wait_loadcnt 0x4
    dd 0xbf8704b1    ; 06b5c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0x06881144    ; 06b60: v_add_f32_e32 v68, v68, v8
    dd 0xbfc70000    ; 06b64: s_wait_kmcnt 0x0
    dd 0xa9840a04    ; 06b68: s_add_nc_u64 s[4:5], s[4:5], s[10:11]
    dd 0x50103004    ; 06b6c: v_add_nc_u64_e32 v[8:9], s[4:5], v[24:25]
    dd 0xbfc00003    ; 06b70: s_wait_loadcnt 0x3
    dd 0x06308940    ; 06b74: v_add_f32_e32 v24, v64, v68
    dd 0xbfc00002    ; 06b78: s_wait_loadcnt 0x2
    dd 0xbf8700a1    ; 06b7c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x06303141    ; 06b80: v_add_f32_e32 v24, v65, v24
    dd 0xbfc00001    ; 06b84: s_wait_loadcnt 0x1
    dd 0x06303142    ; 06b88: v_add_f32_e32 v24, v66, v24
    dd 0xbfc00000    ; 06b8c: s_wait_loadcnt 0x0
    dd 0xbf870091    ; 06b90: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06303143    ; 06b94: v_add_f32_e32 v24, v67, v24
    dd 0x103030ff, 0x394ccccd    ; 06b98: v_mul_f32_e32 v24, 0x394ccccd, v24
    dd 0xbf870091    ; 06ba0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x0630300d    ; 06ba4: v_add_f32_e32 v24, s13, v24
    dd 0x7c2830ff, 0x0f800000    ; 06ba8: v_cmp_gt_f32_e32 vcc_lo, 0xf800000, v24
    dd 0x108030ff, 0x4f800000    ; 06bb0: v_mul_f32_e32 v64, 0x4f800000, v24
    dd 0xbf870091    ; 06bb8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x02308118    ; 06bbc: v_cndmask_b32_e32 v24, v24, v64, vcc_lo
    dd 0x7e806718    ; 06bc0: v_sqrt_f32_e32 v64, v24
    dd 0xd47e0003, 0x0201ff18, 0x00000260    ; 06bc4: v_cmp_class_f32_e64 s3, v24, 0x260
    dd 0xbf870095    ; 06bd0: s_delay_alu instid0(TRANS32_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf4100c1, 0x00400081, 0x42004041    ; 06bd4: v_dual_add_nc_u32 v65, -1, v64 :: v_dual_add_nc_u32 v66, 1, v64
    dd 0xcf4d3141, 0x18401342, 0x44184043    ; 06be0: v_dual_fma_f32 v67, -v65, v64, v24 :: v_dual_fma_f32 v68, -v66, v64, v24
    dd 0xbf870111    ; 06bec: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd4160004, 0x02028680    ; 06bf0: v_cmp_ge_f32_e64 s4, 0, v67
    dd 0xd4110005, 0x02028880    ; 06bf8: v_cmp_lt_f32_e64 s5, 0, v68
    dd 0xbf870092    ; 06c00: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010040, 0x00128340    ; 06c04: v_cndmask_b32_e64 v64, v64, v65, s4
    dd 0xd5010040, 0x00168540    ; 06c0c: v_cndmask_b32_e64 v64, v64, v66, s5
    dd 0xbf870091    ; 06c14: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x108280ff, 0x37800000    ; 06c18: v_mul_f32_e32 v65, 0x37800000, v64
    dd 0x02808340    ; 06c20: v_cndmask_b32_e32 v64, v64, v65, vcc_lo
    dd 0xbf870091    ; 06c24: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010018, 0x000e3140    ; 06c28: v_cndmask_b32_e64 v24, v64, v24, s3
    dd 0xd6fc7c40, 0x03ca3118    ; 06c30: v_div_scale_f32 v64, null, v24, v24, 1.0
    dd 0xd6fc6a41, 0x03ca30f2    ; 06c38: v_div_scale_f32 v65, vcc_lo, 1.0, v24, 1.0
    dd 0xbf8702a2    ; 06c40: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(TRANS32_DEP_1)
    dd 0x7e845540    ; 06c44: v_rcp_f32_e32 v66, v64
    dd 0x7e000000    ; 06c48: v_nop
    dd 0xd6130043, 0x23ca8540    ; 06c4c: v_fma_f32 v67, -v64, v66, 1.0
    dd 0xbf870091    ; 06c54: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x56848543    ; 06c58: v_fmac_f32_e32 v66, v67, v66
    dd 0x10868541    ; 06c5c: v_mul_f32_e32 v67, v65, v66
    dd 0xbf870091    ; 06c60: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6130044, 0x25068740    ; 06c64: v_fma_f32 v68, -v64, v67, v65
    dd 0x56868544    ; 06c6c: v_fmac_f32_e32 v67, v68, v66
    dd 0xbf870091    ; 06c70: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6130040, 0x25068740    ; 06c74: v_fma_f32 v64, -v64, v67, v65
    dd 0xd6370040, 0x050e8540    ; 06c7c: v_div_fmas_f32 v64, v64, v66, v67
    dd 0xbf870091    ; 06c84: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6270018, 0x03ca3140    ; 06c88: v_div_fixup_f32 v24, v64, v24, 1.0
    dd 0x7e8402fa, 0xff000018    ; 06c90: v_mov_b32_dpp v66, v24 quad_perm:[0,0,0,0] row_mask:0xf bank_mask:0xf
    dd 0x7e8202fa, 0xff005518    ; 06c98: v_mov_b32_dpp v65, v24 quad_perm:[1,1,1,1] row_mask:0xf bank_mask:0xf
    dd 0x7e8002fa, 0xff00aa18    ; 06ca0: v_mov_b32_dpp v64, v24 quad_perm:[2,2,2,2] row_mask:0xf bank_mask:0xf
    dd 0x7e3002fa, 0xff00ff18    ; 06ca8: v_mov_b32_dpp v24, v24 quad_perm:[3,3,3,3] row_mask:0xf bank_mask:0xf
    dd 0xbf870004    ; 06cb0: s_delay_alu instid0(VALU_DEP_4)
    dd 0xcc3d0043, 0x8a02850a    ; 06cb4: v_fma_mix_f32_bf16 v67, v10, v66, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d080a, 0x8a02850a    ; 06cbc: v_fma_mix_f32_bf16 v10, v10, v66, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d0044, 0x8a02850b    ; 06cc4: v_fma_mix_f32_bf16 v68, v11, v66, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d080b, 0x8a02850b    ; 06ccc: v_fma_mix_f32_bf16 v11, v11, v66, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d0045, 0x8a02850c    ; 06cd4: v_fma_mix_f32_bf16 v69, v12, v66, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d080c, 0x8a02850c    ; 06cdc: v_fma_mix_f32_bf16 v12, v12, v66, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d0046, 0x8a02850d    ; 06ce4: v_fma_mix_f32_bf16 v70, v13, v66, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d080d, 0x8a02850d    ; 06cec: v_fma_mix_f32_bf16 v13, v13, v66, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d0042, 0x8a028700    ; 06cf4: v_fma_mix_f32_bf16 v66, v0, v67, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d0800, 0x8a021500    ; 06cfc: v_fma_mix_f32_bf16 v0, v0, v10, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d000a, 0x8a028901    ; 06d04: v_fma_mix_f32_bf16 v10, v1, v68, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d0801, 0x8a021701    ; 06d0c: v_fma_mix_f32_bf16 v1, v1, v11, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d000b, 0x8a028b02    ; 06d14: v_fma_mix_f32_bf16 v11, v2, v69, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d0802, 0x8a021902    ; 06d1c: v_fma_mix_f32_bf16 v2, v2, v12, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d000c, 0x8a028d03    ; 06d24: v_fma_mix_f32_bf16 v12, v3, v70, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d0803, 0x8a021b03    ; 06d2c: v_fma_mix_f32_bf16 v3, v3, v13, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xd76d0000, 0x02020142    ; 06d34: v_cvt_pk_bf16_f32 v0, v66, v0
    dd 0xd76d0001, 0x0202030a    ; 06d3c: v_cvt_pk_bf16_f32 v1, v10, v1
    dd 0xd76d0002, 0x0202050b    ; 06d44: v_cvt_pk_bf16_f32 v2, v11, v2
    dd 0xbf8704a4    ; 06d4c: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xd76d0003, 0x0202070c    ; 06d50: v_cvt_pk_bf16_f32 v3, v12, v3
    dd 0xbe8300ff, 0xffff0000    ; 06d58: s_mov_b32 s3, 0xffff0000
    dd 0xcf452090, 0x00000003, 0x0c40000b    ; 06d60: v_dual_lshlrev_b32 v11, 16, v0 :: v_dual_bitop2_b32 v12, s3, v0 bitop3:0x40
    dd 0xbe8300ff, 0xffff0000    ; 06d6c: s_mov_b32 s3, 0xffff0000
    dd 0xbf8704a9    ; 06d74: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x00010003, 0x4240010d    ; 06d78: v_dual_lshlrev_b32 v13, 16, v1 :: v_dual_bitop2_b32 v66, s3, v1 bitop3:0x40
    dd 0xbe8300ff, 0xffff0000    ; 06d84: s_mov_b32 s3, 0xffff0000
    dd 0xcf452090, 0x00020003, 0x44400243    ; 06d8c: v_dual_lshlrev_b32 v67, 16, v2 :: v_dual_bitop2_b32 v68, s3, v2 bitop3:0x40
    dd 0xbe8300ff, 0xffff0000    ; 06d98: s_mov_b32 s3, 0xffff0000
    dd 0xbf8700a9    ; 06da0: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xcf452090, 0x00030003, 0x45400346    ; 06da4: v_dual_lshlrev_b32 v70, 16, v3 :: v_dual_bitop2_b32 v69, s3, v3 bitop3:0x40
    dd 0xd62a030a, 0x0202190b    ; 06db0: v_max3_num_f32 v10, |v11|, |v12|, 0
    dd 0xd62a060a, 0x050a1b0a    ; 06db8: v_max3_num_f32 v10, v10, |v13|, |v66|
    dd 0xbf870091    ; 06dc0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd62a060a, 0x0512870a    ; 06dc4: v_max3_num_f32 v10, v10, |v67|, |v68|
    dd 0xd62a060a, 0x05168d0a    ; 06dcc: v_max3_num_f32 v10, v10, |v70|, |v69|
    dd 0xbf8700c1    ; 06dd4: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_1)
    dd 0x7e8e02fa, 0xff00000a    ; 06dd8: v_mov_b32_dpp v71, v10 quad_perm:[0,0,0,0] row_mask:0xf bank_mask:0xf
    dd 0x7e9002fa, 0xff00550a    ; 06de0: v_mov_b32_dpp v72, v10 quad_perm:[1,1,1,1] row_mask:0xf bank_mask:0xf
    dd 0x7e9202fa, 0xff00aa0a    ; 06de8: v_mov_b32_dpp v73, v10 quad_perm:[2,2,2,2] row_mask:0xf bank_mask:0xf
    dd 0x7e1402fa, 0xff00ff0a    ; 06df0: v_mov_b32_dpp v10, v10 quad_perm:[3,3,3,3] row_mask:0xf bank_mask:0xf
    dd 0xca949147, 0x470a1549    ; 06df8: v_dual_max_num_f32 v71, v71, v72 :: v_dual_max_num_f32 v10, v73, v10
    dd 0xbf870091    ; 06e00: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd62a000a, 0x03fe1547, 0x38d1b717    ; 06e04: v_max3_num_f32 v10, v71, v10, 0x38d1b717
    dd 0x101414ff, 0x3b124925    ; 06e10: v_mul_f32_e32 v10, 0x3b124925, v10
    dd 0xbf870001    ; 06e18: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4a1414ff, 0x007fffff    ; 06e1c: v_add_nc_u32_e32 v10, 0x7fffff, v10
    dd 0xbfa10053    ; 06e24: s_cbranch_scc0 83
    dd 0xd6fb0048, 0x0421fe2e, 0x00001400    ; 06e28: v_mad_nc_i64_i32 v[72:73], s46, 0x1400, v[8:9]
    dd 0xbf8701b2    ; 06e34: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(VALU_DEP_3)
    dd 0x368e14ff, 0xff800000    ; 06e38: v_and_b32_e32 v71, 0xff800000, v10
    dd 0x7f983999    ; 06e40: v_mov_b16_e32 v76.h, v25.h
    dd 0x369432ff, 0xffff0000    ; 06e44: v_and_b32_e32 v74, 0xffff0000, v25
    dd 0x4c9a8eff, 0x7f000000    ; 06e4c: v_sub_nc_u32_e32 v77, 0x7f000000, v71
    dd 0xbf8700a2    ; 06e54: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x7e32394a    ; 06e58: v_mov_b16_e32 v25.l, v74.l
    dd 0xbe8300ff, 0xc3e00000    ; 06e5c: s_mov_b32 s3, 0xc3e00000
    dd 0xd644004b, 0x03fe9519, 0x07060100    ; 06e64: v_perm_b32 v75, v25, v74, 0x7060100
    dd 0xa9843006    ; 06e70: s_add_nc_u64 s[4:5], s[6:7], s[48:49]
    dd 0x109c9b46    ; 06e74: v_mul_f32_e32 v78, v70, v77
    dd 0x508d0404    ; 06e78: v_add_nc_u64_e32 v[70:71], s[4:5], v[130:131]
    dd 0xcf0c3145, 0x004d0143, 0x43004d45    ; 06e7c: v_dual_mul_f32 v69, v69, v77 :: v_dual_mul_f32 v67, v67, v77
    dd 0xc8c69b44, 0x440c9b0d    ; 06e88: v_dual_mul_f32 v68, v68, v77 :: v_dual_mul_f32 v13, v13, v77
    dd 0x10849b42    ; 06e90: v_mul_f32_e32 v66, v66, v77
    dd 0xbf880f9f    ; 06e94: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x00000000, 0x00000046    ; 06e98: global_store_b128 v[70:71], v[0:3], off
    dd 0xbfc50000    ; 06ea4: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 06ea8: s_wait_alu depctr_vm_vsrc(0)
    dd 0xc8c69b0b, 0x00009b0c    ; 06eac: v_dual_mul_f32 v0, v11, v77 :: v_dual_mul_f32 v1, v12, v77
    dd 0xd6310002, 0x03fc074e, 0x43e00000    ; 06eb4: v_med3_num_f32 v2, v78, s3, 0x43e00000
    dd 0xd6310003, 0x03fc0745, 0x43e00000    ; 06ec0: v_med3_num_f32 v3, v69, s3, 0x43e00000
    dd 0xd631000b, 0x03fc0743, 0x43e00000    ; 06ecc: v_med3_num_f32 v11, v67, s3, 0x43e00000
    dd 0xd631000c, 0x03fc0744, 0x43e00000    ; 06ed8: v_med3_num_f32 v12, v68, s3, 0x43e00000
    dd 0xd631000d, 0x03fc070d, 0x43e00000    ; 06ee4: v_med3_num_f32 v13, v13, s3, 0x43e00000
    dd 0xd6310042, 0x03fc0742, 0x43e00000    ; 06ef0: v_med3_num_f32 v66, v66, s3, 0x43e00000
    dd 0xd6310000, 0x03fc0700, 0x43e00000    ; 06efc: v_med3_num_f32 v0, v0, s3, 0x43e00000
    dd 0xd6310001, 0x03fc0701, 0x43e00000    ; 06f08: v_med3_num_f32 v1, v1, s3, 0x43e00000
    dd 0xd7690019, 0x02020702    ; 06f14: v_cvt_pk_fp8_f32 v25.l, v2, v3
    dd 0xd769004b, 0x0202190b    ; 06f1c: v_cvt_pk_fp8_f32 v75.l, v11, v12
    dd 0x7e98394a    ; 06f24: v_mov_b16_e32 v76.l, v74.l
    dd 0xbf870194    ; 06f28: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd769004a, 0x02020300    ; 06f2c: v_cvt_pk_fp8_f32 v74.l, v0, v1
    dd 0x360096ff, 0x0000ffff    ; 06f34: v_and_b32_e32 v0, 0xffff, v75
    dd 0xbf870193    ; 06f3c: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd769004c, 0x0202850d    ; 06f40: v_cvt_pk_fp8_f32 v76.l, v13, v66
    dd 0x360494ff, 0x0000ffff    ; 06f48: v_and_b32_e32 v2, 0xffff, v74
    dd 0xbf870113    ; 06f50: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd6560001, 0x04012119    ; 06f54: v_lshl_or_b32 v1, v25, 16, v0
    dd 0xd6560000, 0x0409214c    ; 06f5c: v_lshl_or_b32 v0, v76, 16, v2
    dd 0xbf880f9f    ; 06f64: s_wait_alu depctr_va_vdst(0)
    dd 0xee06c07c, 0x00000000, 0x00000048    ; 06f68: global_store_b64 v[72:73], v[0:1], off
    dd 0xbfc50000    ; 06f74: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 06f78: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcc3d0000, 0x8a02830e    ; 06f7c: v_fma_mix_f32_bf16 v0, v14, v65, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d0801, 0x8a02830e    ; 06f84: v_fma_mix_f32_bf16 v1, v14, v65, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d0002, 0x8a02830f    ; 06f8c: v_fma_mix_f32_bf16 v2, v15, v65, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d0803, 0x8a02830f    ; 06f94: v_fma_mix_f32_bf16 v3, v15, v65, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d000b, 0x8a028310    ; 06f9c: v_fma_mix_f32_bf16 v11, v16, v65, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d080c, 0x8a028310    ; 06fa4: v_fma_mix_f32_bf16 v12, v16, v65, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d000d, 0x8a028311    ; 06fac: v_fma_mix_f32_bf16 v13, v17, v65, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d080e, 0x8a028311    ; 06fb4: v_fma_mix_f32_bf16 v14, v17, v65, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xc8c67100, 0x00007301    ; 06fbc: v_dual_mul_f32 v0, v0, v56 :: v_dual_mul_f32 v1, v1, v57
    dd 0xc8c67502, 0x02027703    ; 06fc4: v_dual_mul_f32 v2, v2, v58 :: v_dual_mul_f32 v3, v3, v59
    dd 0xc8c6790b, 0x0b0c7b0c    ; 06fcc: v_dual_mul_f32 v11, v11, v60 :: v_dual_mul_f32 v12, v12, v61
    dd 0xbf870214    ; 06fd4: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xc8c67d0d, 0x0d0e7f0e    ; 06fd8: v_dual_mul_f32 v13, v13, v62 :: v_dual_mul_f32 v14, v14, v63
    dd 0xd76d0000, 0x02020300    ; 06fe0: v_cvt_pk_bf16_f32 v0, v0, v1
    dd 0xbf870214    ; 06fe8: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd76d0001, 0x02020702    ; 06fec: v_cvt_pk_bf16_f32 v1, v2, v3
    dd 0xd76d0002, 0x0202190b    ; 06ff4: v_cvt_pk_bf16_f32 v2, v11, v12
    dd 0x8b037e2f    ; 06ffc: s_and_b32 s3, s47, exec_lo
    dd 0xd76d0003, 0x02021d0d    ; 07000: v_cvt_pk_bf16_f32 v3, v13, v14
    dd 0xbe8300ff, 0xffff0000    ; 07008: s_mov_b32 s3, 0xffff0000
    dd 0xbf8704a9    ; 07010: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x00000003, 0x0d40000c    ; 07014: v_dual_lshlrev_b32 v12, 16, v0 :: v_dual_bitop2_b32 v13, s3, v0 bitop3:0x40
    dd 0xbe8300ff, 0xffff0000    ; 07020: s_mov_b32 s3, 0xffff0000
    dd 0xcf452090, 0x00010003, 0x0f40010e    ; 07028: v_dual_lshlrev_b32 v14, 16, v1 :: v_dual_bitop2_b32 v15, s3, v1 bitop3:0x40
    dd 0xbe8300ff, 0xffff0000    ; 07034: s_mov_b32 s3, 0xffff0000
    dd 0xbf8704a9    ; 0703c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x00020003, 0x11400210    ; 07040: v_dual_lshlrev_b32 v16, 16, v2 :: v_dual_bitop2_b32 v17, s3, v2 bitop3:0x40
    dd 0xbe8300ff, 0xffff0000    ; 0704c: s_mov_b32 s3, 0xffff0000
    dd 0xcf452090, 0x00030003, 0x41400319    ; 07054: v_dual_lshlrev_b32 v25, 16, v3 :: v_dual_bitop2_b32 v65, s3, v3 bitop3:0x40
    dd 0xd62a030b, 0x02021b0c    ; 07060: v_max3_num_f32 v11, |v12|, |v13|, 0
    dd 0xbf870091    ; 07068: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd62a060b, 0x043e1d0b    ; 0706c: v_max3_num_f32 v11, v11, |v14|, |v15|
    dd 0xd62a060b, 0x0446210b    ; 07074: v_max3_num_f32 v11, v11, |v16|, |v17|
    dd 0xbf870091    ; 0707c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd62a060b, 0x0506330b    ; 07080: v_max3_num_f32 v11, v11, |v25|, |v65|
    dd 0x7e8402fa, 0xff00000b    ; 07088: v_mov_b32_dpp v66, v11 quad_perm:[0,0,0,0] row_mask:0xf bank_mask:0xf
    dd 0x7e8602fa, 0xff00550b    ; 07090: v_mov_b32_dpp v67, v11 quad_perm:[1,1,1,1] row_mask:0xf bank_mask:0xf
    dd 0x7e8802fa, 0xff00aa0b    ; 07098: v_mov_b32_dpp v68, v11 quad_perm:[2,2,2,2] row_mask:0xf bank_mask:0xf
    dd 0x7e1602fa, 0xff00ff0b    ; 070a0: v_mov_b32_dpp v11, v11 quad_perm:[3,3,3,3] row_mask:0xf bank_mask:0xf
    dd 0xbf870113    ; 070a8: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x2c848742    ; 070ac: v_max_num_f32_e32 v66, v66, v67
    dd 0x2c161744    ; 070b0: v_max_num_f32_e32 v11, v68, v11
    dd 0xbf870091    ; 070b4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd62a000b, 0x03fe1742, 0x38d1b717    ; 070b8: v_max3_num_f32 v11, v66, v11, 0x38d1b717
    dd 0x101616ff, 0x3b124925    ; 070c4: v_mul_f32_e32 v11, 0x3b124925, v11
    dd 0xbf870001    ; 070cc: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4a1616ff, 0x007fffff    ; 070d0: v_add_nc_u32_e32 v11, 0x7fffff, v11
    dd 0xbfa10058    ; 070d8: s_cbranch_scc0 88
    dd 0xd6fb0042, 0x0421fe2c, 0x00001400    ; 070dc: v_mad_nc_i64_i32 v[66:67], s44, 0x1400, v[8:9]
    dd 0xbe8300ff, 0xff800000    ; 070e8: s_mov_b32 s3, 0xff800000
    dd 0xbf870482    ; 070f0: s_delay_alu instid0(VALU_DEP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf212080, 0x00000003, 0x44400b46    ; 070f4: v_dual_mov_b32 v70, 0 :: v_dual_bitop2_b32 v68, s3, v11 bitop3:0x40
    dd 0x7e8e3880    ; 07100: v_mov_b16_e32 v71.l, 0
    dd 0xbe8300ff, 0xc3e00000    ; 07104: s_mov_b32 s3, 0xc3e00000
    dd 0xa9843606    ; 0710c: s_add_nc_u64 s[4:5], s[6:7], s[54:55]
    dd 0xbf8700b2    ; 07110: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(VALU_DEP_1)
    dd 0x4c9088ff, 0x7f000000    ; 07114: v_sub_nc_u32_e32 v72, 0x7f000000, v68
    dd 0x50890404    ; 0711c: v_add_nc_u64_e32 v[68:69], s[4:5], v[130:131]
    dd 0x7e8c3947    ; 07120: v_mov_b16_e32 v70.l, v71.l
    dd 0xd6440049, 0x03fe8f46, 0x07060100    ; 07124: v_perm_b32 v73, v70, v71, 0x7060100
    dd 0xbf870004    ; 07130: s_delay_alu instid0(VALU_DEP_4)
    dd 0x10329119    ; 07134: v_mul_f32_e32 v25, v25, v72
    dd 0x10829141    ; 07138: v_mul_f32_e32 v65, v65, v72
    dd 0xbf880f9f    ; 0713c: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x00000000, 0x00000044    ; 07140: global_store_b128 v[68:69], v[0:3], off
    dd 0xbfc50000    ; 0714c: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 07150: s_wait_alu depctr_vm_vsrc(0)
    dd 0xc8c69110, 0x00009111    ; 07154: v_dual_mul_f32 v0, v16, v72 :: v_dual_mul_f32 v1, v17, v72
    dd 0xc8c6910e, 0x0202910f    ; 0715c: v_dual_mul_f32 v2, v14, v72 :: v_dual_mul_f32 v3, v15, v72
    dd 0xc8c6910c, 0x0c0c910d    ; 07164: v_dual_mul_f32 v12, v12, v72 :: v_dual_mul_f32 v13, v13, v72
    dd 0xd631000e, 0x03fc0719, 0x43e00000    ; 0716c: v_med3_num_f32 v14, v25, s3, 0x43e00000
    dd 0xd631000f, 0x03fc0741, 0x43e00000    ; 07178: v_med3_num_f32 v15, v65, s3, 0x43e00000
    dd 0xd6310000, 0x03fc0700, 0x43e00000    ; 07184: v_med3_num_f32 v0, v0, s3, 0x43e00000
    dd 0xd6310001, 0x03fc0701, 0x43e00000    ; 07190: v_med3_num_f32 v1, v1, s3, 0x43e00000
    dd 0xd6310002, 0x03fc0702, 0x43e00000    ; 0719c: v_med3_num_f32 v2, v2, s3, 0x43e00000
    dd 0xd6310003, 0x03fc0703, 0x43e00000    ; 071a8: v_med3_num_f32 v3, v3, s3, 0x43e00000
    dd 0xd631000c, 0x03fc070c, 0x43e00000    ; 071b4: v_med3_num_f32 v12, v12, s3, 0x43e00000
    dd 0xd631000d, 0x03fc070d, 0x43e00000    ; 071c0: v_med3_num_f32 v13, v13, s3, 0x43e00000
    dd 0xd7690046, 0x02021f0e    ; 071cc: v_cvt_pk_fp8_f32 v70.l, v14, v15
    dd 0xd7690049, 0x02020300    ; 071d4: v_cvt_pk_fp8_f32 v73.l, v0, v1
    dd 0xbf870212    ; 071dc: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd6440000, 0x03fe8f46, 0x07060100    ; 071e0: v_perm_b32 v0, v70, v71, 0x7060100
    dd 0xd7690047, 0x02021b0c    ; 071ec: v_cvt_pk_fp8_f32 v71.l, v12, v13
    dd 0x7f8e39c6    ; 071f4: v_mov_b16_e32 v71.h, v70.h
    dd 0xbf870214    ; 071f8: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x360292ff, 0x0000ffff    ; 071fc: v_and_b32_e32 v1, 0xffff, v73
    dd 0xd7690000, 0x02020702    ; 07204: v_cvt_pk_fp8_f32 v0.l, v2, v3
    dd 0xbf870193    ; 0720c: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x36048eff, 0x0000ffff    ; 07210: v_and_b32_e32 v2, 0xffff, v71
    dd 0xd6560001, 0x04052146    ; 07218: v_lshl_or_b32 v1, v70, 16, v1
    dd 0xbf870002    ; 07220: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd6560000, 0x04092100    ; 07224: v_lshl_or_b32 v0, v0, 16, v2
    dd 0xbf880f9f    ; 0722c: s_wait_alu depctr_va_vdst(0)
    dd 0xee06c07c, 0x00000000, 0x00000042    ; 07230: global_store_b64 v[66:67], v[0:1], off
    dd 0xbfc50000    ; 0723c: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 07240: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcc3d0000, 0x8a02812a    ; 07244: v_fma_mix_f32_bf16 v0, v42, v64, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d0801, 0x8a02812a    ; 0724c: v_fma_mix_f32_bf16 v1, v42, v64, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d0002, 0x8a02812b    ; 07254: v_fma_mix_f32_bf16 v2, v43, v64, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d0803, 0x8a02812b    ; 0725c: v_fma_mix_f32_bf16 v3, v43, v64, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d000c, 0x8a02812c    ; 07264: v_fma_mix_f32_bf16 v12, v44, v64, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d080d, 0x8a02812c    ; 0726c: v_fma_mix_f32_bf16 v13, v44, v64, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d000e, 0x8a02812d    ; 07274: v_fma_mix_f32_bf16 v14, v45, v64, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d080f, 0x8a02812d    ; 0727c: v_fma_mix_f32_bf16 v15, v45, v64, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xc8c67100, 0x00007301    ; 07284: v_dual_mul_f32 v0, v0, v56 :: v_dual_mul_f32 v1, v1, v57
    dd 0xc8c67502, 0x02027703    ; 0728c: v_dual_mul_f32 v2, v2, v58 :: v_dual_mul_f32 v3, v3, v59
    dd 0xc8c6790c, 0x0c0c7b0d    ; 07294: v_dual_mul_f32 v12, v12, v60 :: v_dual_mul_f32 v13, v13, v61
    dd 0xbf870214    ; 0729c: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xc8c67d0e, 0x0e0e7f0f    ; 072a0: v_dual_mul_f32 v14, v14, v62 :: v_dual_mul_f32 v15, v15, v63
    dd 0xd76d0000, 0x02020300    ; 072a8: v_cvt_pk_bf16_f32 v0, v0, v1
    dd 0xbf870214    ; 072b0: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd76d0001, 0x02020702    ; 072b4: v_cvt_pk_bf16_f32 v1, v2, v3
    dd 0xd76d0002, 0x02021b0c    ; 072bc: v_cvt_pk_bf16_f32 v2, v12, v13
    dd 0x8b037e2d    ; 072c4: s_and_b32 s3, s45, exec_lo
    dd 0xd76d0003, 0x02021f0e    ; 072c8: v_cvt_pk_bf16_f32 v3, v14, v15
    dd 0xbe8300ff, 0xffff0000    ; 072d0: s_mov_b32 s3, 0xffff0000
    dd 0xbf8704a9    ; 072d8: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x00000003, 0x0e40000d    ; 072dc: v_dual_lshlrev_b32 v13, 16, v0 :: v_dual_bitop2_b32 v14, s3, v0 bitop3:0x40
    dd 0xbe8300ff, 0xffff0000    ; 072e8: s_mov_b32 s3, 0xffff0000
    dd 0xcf452090, 0x00010003, 0x1040010f    ; 072f0: v_dual_lshlrev_b32 v15, 16, v1 :: v_dual_bitop2_b32 v16, s3, v1 bitop3:0x40
    dd 0xbe8300ff, 0xffff0000    ; 072fc: s_mov_b32 s3, 0xffff0000
    dd 0xbf8704a9    ; 07304: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x00020003, 0x19400211    ; 07308: v_dual_lshlrev_b32 v17, 16, v2 :: v_dual_bitop2_b32 v25, s3, v2 bitop3:0x40
    dd 0xbe8300ff, 0xffff0000    ; 07314: s_mov_b32 s3, 0xffff0000
    dd 0xcf452090, 0x00030003, 0x2b40032a    ; 0731c: v_dual_lshlrev_b32 v42, 16, v3 :: v_dual_bitop2_b32 v43, s3, v3 bitop3:0x40
    dd 0xd62a030c, 0x02021d0d    ; 07328: v_max3_num_f32 v12, |v13|, |v14|, 0
    dd 0xbf870091    ; 07330: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd62a060c, 0x04421f0c    ; 07334: v_max3_num_f32 v12, v12, |v15|, |v16|
    dd 0xd62a060c, 0x0466230c    ; 0733c: v_max3_num_f32 v12, v12, |v17|, |v25|
    dd 0xbf870091    ; 07344: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd62a060c, 0x04ae550c    ; 07348: v_max3_num_f32 v12, v12, |v42|, |v43|
    dd 0x7e5802fa, 0xff00000c    ; 07350: v_mov_b32_dpp v44, v12 quad_perm:[0,0,0,0] row_mask:0xf bank_mask:0xf
    dd 0x7e5a02fa, 0xff00550c    ; 07358: v_mov_b32_dpp v45, v12 quad_perm:[1,1,1,1] row_mask:0xf bank_mask:0xf
    dd 0x7e8002fa, 0xff00aa0c    ; 07360: v_mov_b32_dpp v64, v12 quad_perm:[2,2,2,2] row_mask:0xf bank_mask:0xf
    dd 0x7e1802fa, 0xff00ff0c    ; 07368: v_mov_b32_dpp v12, v12 quad_perm:[3,3,3,3] row_mask:0xf bank_mask:0xf
    dd 0xbf870113    ; 07370: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x2c585b2c    ; 07374: v_max_num_f32_e32 v44, v44, v45
    dd 0x2c181940    ; 07378: v_max_num_f32_e32 v12, v64, v12
    dd 0xbf870091    ; 0737c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd62a000c, 0x03fe192c, 0x38d1b717    ; 07380: v_max3_num_f32 v12, v44, v12, 0x38d1b717
    dd 0x101818ff, 0x3b124925    ; 0738c: v_mul_f32_e32 v12, 0x3b124925, v12
    dd 0xbf870001    ; 07394: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4a1818ff, 0x007fffff    ; 07398: v_add_nc_u32_e32 v12, 0x7fffff, v12
    dd 0xbfa10059    ; 073a0: s_cbranch_scc0 89
    dd 0xd6fb002c, 0x0421fe22, 0x00001400    ; 073a4: v_mad_nc_i64_i32 v[44:45], s34, 0x1400, v[8:9]
    dd 0xbe8300ff, 0xff800000    ; 073b0: s_mov_b32 s3, 0xff800000
    dd 0xbf870482    ; 073b8: s_delay_alu instid0(VALU_DEP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf212080, 0x00000003, 0x40400c42    ; 073bc: v_dual_mov_b32 v66, 0 :: v_dual_bitop2_b32 v64, s3, v12 bitop3:0x40
    dd 0x7e863880    ; 073c8: v_mov_b16_e32 v67.l, 0
    dd 0xbe8300ff, 0xc3e00000    ; 073cc: s_mov_b32 s3, 0xc3e00000
    dd 0xa9843c06    ; 073d4: s_add_nc_u64 s[4:5], s[6:7], s[60:61]
    dd 0xbf8700b2    ; 073d8: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(VALU_DEP_1)
    dd 0x4c8880ff, 0x7f000000    ; 073dc: v_sub_nc_u32_e32 v68, 0x7f000000, v64
    dd 0x50810404    ; 073e4: v_add_nc_u64_e32 v[64:65], s[4:5], v[130:131]
    dd 0x7e843943    ; 073e8: v_mov_b16_e32 v66.l, v67.l
    dd 0xd6440045, 0x03fe8742, 0x07060100    ; 073ec: v_perm_b32 v69, v66, v67, 0x7060100
    dd 0xbf870004    ; 073f8: s_delay_alu instid0(VALU_DEP_4)
    dd 0xc8c6892a, 0x2a2a892b    ; 073fc: v_dual_mul_f32 v42, v42, v68 :: v_dual_mul_f32 v43, v43, v68
    dd 0xbf880f9f    ; 07404: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x00000000, 0x00000040    ; 07408: global_store_b128 v[64:65], v[0:3], off
    dd 0xbfc50000    ; 07414: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 07418: s_wait_alu depctr_vm_vsrc(0)
    dd 0x10008911    ; 0741c: v_mul_f32_e32 v0, v17, v68
    dd 0xc8c68919, 0x0102890f    ; 07420: v_dual_mul_f32 v1, v25, v68 :: v_dual_mul_f32 v2, v15, v68
    dd 0xcf0c3110, 0x0044010d, 0x0d004403    ; 07428: v_dual_mul_f32 v3, v16, v68 :: v_dual_mul_f32 v13, v13, v68
    dd 0x101c890e    ; 07434: v_mul_f32_e32 v14, v14, v68
    dd 0xd631000f, 0x03fc072a, 0x43e00000    ; 07438: v_med3_num_f32 v15, v42, s3, 0x43e00000
    dd 0xd6310010, 0x03fc072b, 0x43e00000    ; 07444: v_med3_num_f32 v16, v43, s3, 0x43e00000
    dd 0xd6310000, 0x03fc0700, 0x43e00000    ; 07450: v_med3_num_f32 v0, v0, s3, 0x43e00000
    dd 0xd6310001, 0x03fc0701, 0x43e00000    ; 0745c: v_med3_num_f32 v1, v1, s3, 0x43e00000
    dd 0xd6310002, 0x03fc0702, 0x43e00000    ; 07468: v_med3_num_f32 v2, v2, s3, 0x43e00000
    dd 0xd6310003, 0x03fc0703, 0x43e00000    ; 07474: v_med3_num_f32 v3, v3, s3, 0x43e00000
    dd 0xd631000d, 0x03fc070d, 0x43e00000    ; 07480: v_med3_num_f32 v13, v13, s3, 0x43e00000
    dd 0xd631000e, 0x03fc070e, 0x43e00000    ; 0748c: v_med3_num_f32 v14, v14, s3, 0x43e00000
    dd 0xd7690042, 0x0202210f    ; 07498: v_cvt_pk_fp8_f32 v66.l, v15, v16
    dd 0xd7690045, 0x02020300    ; 074a0: v_cvt_pk_fp8_f32 v69.l, v0, v1
    dd 0xbf870212    ; 074a8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd6440000, 0x03fe8742, 0x07060100    ; 074ac: v_perm_b32 v0, v66, v67, 0x7060100
    dd 0xd7690043, 0x02021d0d    ; 074b8: v_cvt_pk_fp8_f32 v67.l, v13, v14
    dd 0x7f8639c2    ; 074c0: v_mov_b16_e32 v67.h, v66.h
    dd 0xbf870214    ; 074c4: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x36028aff, 0x0000ffff    ; 074c8: v_and_b32_e32 v1, 0xffff, v69
    dd 0xd7690000, 0x02020702    ; 074d0: v_cvt_pk_fp8_f32 v0.l, v2, v3
    dd 0xbf870193    ; 074d8: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x360486ff, 0x0000ffff    ; 074dc: v_and_b32_e32 v2, 0xffff, v67
    dd 0xd6560001, 0x04052142    ; 074e4: v_lshl_or_b32 v1, v66, 16, v1
    dd 0xbf870002    ; 074ec: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd6560000, 0x04092100    ; 074f0: v_lshl_or_b32 v0, v0, 16, v2
    dd 0xbf880f9f    ; 074f8: s_wait_alu depctr_va_vdst(0)
    dd 0xee06c07c, 0x00000000, 0x0000002c    ; 074fc: global_store_b64 v[44:45], v[0:1], off
    dd 0xbfc50000    ; 07508: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 0750c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcc3d0000, 0x8a023112    ; 07510: v_fma_mix_f32_bf16 v0, v18, v24, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d0801, 0x8a023112    ; 07518: v_fma_mix_f32_bf16 v1, v18, v24, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d0002, 0x8a023113    ; 07520: v_fma_mix_f32_bf16 v2, v19, v24, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d0803, 0x8a023113    ; 07528: v_fma_mix_f32_bf16 v3, v19, v24, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d000d, 0x8a023114    ; 07530: v_fma_mix_f32_bf16 v13, v20, v24, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d080e, 0x8a023114    ; 07538: v_fma_mix_f32_bf16 v14, v20, v24, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d000f, 0x8a023115    ; 07540: v_fma_mix_f32_bf16 v15, v21, v24, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d0810, 0x8a023115    ; 07548: v_fma_mix_f32_bf16 v16, v21, v24, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xc8c67100, 0x00007301    ; 07550: v_dual_mul_f32 v0, v0, v56 :: v_dual_mul_f32 v1, v1, v57
    dd 0xc8c67502, 0x02027703    ; 07558: v_dual_mul_f32 v2, v2, v58 :: v_dual_mul_f32 v3, v3, v59
    dd 0xc8c6790d, 0x0d0e7b0e    ; 07560: v_dual_mul_f32 v13, v13, v60 :: v_dual_mul_f32 v14, v14, v61
    dd 0xbf870214    ; 07568: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xc8c67d0f, 0x0f107f10    ; 0756c: v_dual_mul_f32 v15, v15, v62 :: v_dual_mul_f32 v16, v16, v63
    dd 0xd76d0000, 0x02020300    ; 07574: v_cvt_pk_bf16_f32 v0, v0, v1
    dd 0xbf870214    ; 0757c: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd76d0001, 0x02020702    ; 07580: v_cvt_pk_bf16_f32 v1, v2, v3
    dd 0xd76d0002, 0x02021d0d    ; 07588: v_cvt_pk_bf16_f32 v2, v13, v14
    dd 0x8b037e23    ; 07590: s_and_b32 s3, s35, exec_lo
    dd 0xd76d0003, 0x0202210f    ; 07594: v_cvt_pk_bf16_f32 v3, v15, v16
    dd 0xbe8300ff, 0xffff0000    ; 0759c: s_mov_b32 s3, 0xffff0000
    dd 0xbf8704a9    ; 075a4: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x00000003, 0x0f40000e    ; 075a8: v_dual_lshlrev_b32 v14, 16, v0 :: v_dual_bitop2_b32 v15, s3, v0 bitop3:0x40
    dd 0xbe8300ff, 0xffff0000    ; 075b4: s_mov_b32 s3, 0xffff0000
    dd 0xcf452090, 0x00010003, 0x11400110    ; 075bc: v_dual_lshlrev_b32 v16, 16, v1 :: v_dual_bitop2_b32 v17, s3, v1 bitop3:0x40
    dd 0xbe8300ff, 0xffff0000    ; 075c8: s_mov_b32 s3, 0xffff0000
    dd 0xbf8704a9    ; 075d0: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x00020003, 0x13400212    ; 075d4: v_dual_lshlrev_b32 v18, 16, v2 :: v_dual_bitop2_b32 v19, s3, v2 bitop3:0x40
    dd 0xbe8300ff, 0xffff0000    ; 075e0: s_mov_b32 s3, 0xffff0000
    dd 0xcf452090, 0x00030003, 0x15400314    ; 075e8: v_dual_lshlrev_b32 v20, 16, v3 :: v_dual_bitop2_b32 v21, s3, v3 bitop3:0x40
    dd 0xd62a030d, 0x02021f0e    ; 075f4: v_max3_num_f32 v13, |v14|, |v15|, 0
    dd 0xbf870091    ; 075fc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd62a060d, 0x0446210d    ; 07600: v_max3_num_f32 v13, v13, |v16|, |v17|
    dd 0xd62a060d, 0x044e250d    ; 07608: v_max3_num_f32 v13, v13, |v18|, |v19|
    dd 0xbf870091    ; 07610: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd62a060d, 0x0456290d    ; 07614: v_max3_num_f32 v13, v13, |v20|, |v21|
    dd 0x7e3002fa, 0xff00000d    ; 0761c: v_mov_b32_dpp v24, v13 quad_perm:[0,0,0,0] row_mask:0xf bank_mask:0xf
    dd 0x7e3202fa, 0xff00550d    ; 07624: v_mov_b32_dpp v25, v13 quad_perm:[1,1,1,1] row_mask:0xf bank_mask:0xf
    dd 0x7e5402fa, 0xff00aa0d    ; 0762c: v_mov_b32_dpp v42, v13 quad_perm:[2,2,2,2] row_mask:0xf bank_mask:0xf
    dd 0x7e1a02fa, 0xff00ff0d    ; 07634: v_mov_b32_dpp v13, v13 quad_perm:[3,3,3,3] row_mask:0xf bank_mask:0xf
    dd 0xbf870113    ; 0763c: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x2c303318    ; 07640: v_max_num_f32_e32 v24, v24, v25
    dd 0x2c1a1b2a    ; 07644: v_max_num_f32_e32 v13, v42, v13
    dd 0xbf870091    ; 07648: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd62a000d, 0x03fe1b18, 0x38d1b717    ; 0764c: v_max3_num_f32 v13, v24, v13, 0x38d1b717
    dd 0x101a1aff, 0x3b124925    ; 07658: v_mul_f32_e32 v13, 0x3b124925, v13
    dd 0xbf870001    ; 07660: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4a1a1aff, 0x007fffff    ; 07664: v_add_nc_u32_e32 v13, 0x7fffff, v13
    dd 0xbfa10058    ; 0766c: s_cbranch_scc0 88
    dd 0xd6fb0008, 0x0421fe08, 0x00001400    ; 07670: v_mad_nc_i64_i32 v[8:9], s8, 0x1400, v[8:9]
    dd 0xbe8300ff, 0xff800000    ; 0767c: s_mov_b32 s3, 0xff800000
    dd 0xbf870482    ; 07684: s_delay_alu instid0(VALU_DEP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf212080, 0x00000003, 0x18400d2a    ; 07688: v_dual_mov_b32 v42, 0 :: v_dual_bitop2_b32 v24, s3, v13 bitop3:0x40
    dd 0x7e563880    ; 07694: v_mov_b16_e32 v43.l, 0
    dd 0xbe8300ff, 0xc3e00000    ; 07698: s_mov_b32 s3, 0xc3e00000
    dd 0xa9841806    ; 076a0: s_add_nc_u64 s[4:5], s[6:7], s[24:25]
    dd 0xbf8700b2    ; 076a4: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(VALU_DEP_1)
    dd 0x4c5830ff, 0x7f000000    ; 076a8: v_sub_nc_u32_e32 v44, 0x7f000000, v24
    dd 0x50310404    ; 076b0: v_add_nc_u64_e32 v[24:25], s[4:5], v[130:131]
    dd 0x7e54392b    ; 076b4: v_mov_b16_e32 v42.l, v43.l
    dd 0xd644002d, 0x03fe572a, 0x07060100    ; 076b8: v_perm_b32 v45, v42, v43, 0x7060100
    dd 0xbf870004    ; 076c4: s_delay_alu instid0(VALU_DEP_4)
    dd 0xc8c65914, 0x14145915    ; 076c8: v_dual_mul_f32 v20, v20, v44 :: v_dual_mul_f32 v21, v21, v44
    dd 0xbf880f9f    ; 076d0: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x00000000, 0x00000018    ; 076d4: global_store_b128 v[24:25], v[0:3], off
    dd 0xbfc50000    ; 076e0: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 076e4: s_wait_alu depctr_vm_vsrc(0)
    dd 0xc8c65912, 0x00005913    ; 076e8: v_dual_mul_f32 v0, v18, v44 :: v_dual_mul_f32 v1, v19, v44
    dd 0xc8c65910, 0x02025911    ; 076f0: v_dual_mul_f32 v2, v16, v44 :: v_dual_mul_f32 v3, v17, v44
    dd 0xc8c6590e, 0x0e0e590f    ; 076f8: v_dual_mul_f32 v14, v14, v44 :: v_dual_mul_f32 v15, v15, v44
    dd 0xd6310010, 0x03fc0714, 0x43e00000    ; 07700: v_med3_num_f32 v16, v20, s3, 0x43e00000
    dd 0xd6310011, 0x03fc0715, 0x43e00000    ; 0770c: v_med3_num_f32 v17, v21, s3, 0x43e00000
    dd 0xd6310000, 0x03fc0700, 0x43e00000    ; 07718: v_med3_num_f32 v0, v0, s3, 0x43e00000
    dd 0xd6310001, 0x03fc0701, 0x43e00000    ; 07724: v_med3_num_f32 v1, v1, s3, 0x43e00000
    dd 0xd6310002, 0x03fc0702, 0x43e00000    ; 07730: v_med3_num_f32 v2, v2, s3, 0x43e00000
    dd 0xd6310003, 0x03fc0703, 0x43e00000    ; 0773c: v_med3_num_f32 v3, v3, s3, 0x43e00000
    dd 0xd631000e, 0x03fc070e, 0x43e00000    ; 07748: v_med3_num_f32 v14, v14, s3, 0x43e00000
    dd 0xd631000f, 0x03fc070f, 0x43e00000    ; 07754: v_med3_num_f32 v15, v15, s3, 0x43e00000
    dd 0xd769002a, 0x02022310    ; 07760: v_cvt_pk_fp8_f32 v42.l, v16, v17
    dd 0xd769002d, 0x02020300    ; 07768: v_cvt_pk_fp8_f32 v45.l, v0, v1
    dd 0xbf870212    ; 07770: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd6440000, 0x03fe572a, 0x07060100    ; 07774: v_perm_b32 v0, v42, v43, 0x7060100
    dd 0xd769002b, 0x02021f0e    ; 07780: v_cvt_pk_fp8_f32 v43.l, v14, v15
    dd 0x7f5639aa    ; 07788: v_mov_b16_e32 v43.h, v42.h
    dd 0xbf870214    ; 0778c: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x36025aff, 0x0000ffff    ; 07790: v_and_b32_e32 v1, 0xffff, v45
    dd 0xd7690000, 0x02020702    ; 07798: v_cvt_pk_fp8_f32 v0.l, v2, v3
    dd 0xbf870193    ; 077a0: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x360456ff, 0x0000ffff    ; 077a4: v_and_b32_e32 v2, 0xffff, v43
    dd 0xd6560001, 0x0405212a    ; 077ac: v_lshl_or_b32 v1, v42, 16, v1
    dd 0xbf870002    ; 077b4: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd6560000, 0x04092100    ; 077b8: v_lshl_or_b32 v0, v0, 16, v2
    dd 0xbf880f9f    ; 077c0: s_wait_alu depctr_va_vdst(0)
    dd 0xee06c07c, 0x00000000, 0x00000008    ; 077c4: global_store_b64 v[8:9], v[0:1], off
    dd 0xbe83007e    ; 077d0: s_mov_b32 s3, exec_lo
    dd 0xbfc50000    ; 077d4: s_wait_xcnt 0x0
    dd 0x7d826a81    ; 077d8: v_cmpx_lt_i32_e32 1, v53
    dd 0x8d03037e    ; 077dc: s_xor_b32 s3, exec_lo, s3
    dd 0xbfa50007    ; 077e0: s_cbranch_execz 7
    dd 0xbe84007e    ; 077e4: s_mov_b32 s4, exec_lo
    dd 0x7d826a82    ; 077e8: v_cmpx_lt_i32_e32 2, v53
    dd 0x8d04047e    ; 077ec: s_xor_b32 s4, exec_lo, s4
    dd 0xbf870009    ; 077f0: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe843004    ; 077f4: s_and_not1_saveexec_b32 s4, s4
    dd 0x7e1a030c    ; 077f8: v_mov_b32_e32 v13, v12
    dd 0x8c7e047e    ; 077fc: s_or_b32 exec_lo, exec_lo, s4
    dd 0xbe833003    ; 07800: s_and_not1_saveexec_b32 s3, s3
    dd 0xbfa50006    ; 07804: s_cbranch_execz 6
    dd 0xbe84007e    ; 07808: s_mov_b32 s4, exec_lo
    dd 0x7d946a81    ; 0780c: v_cmpx_eq_u32_e32 1, v53
    dd 0x7e14030b    ; 07810: v_mov_b32_e32 v10, v11
    dd 0x8c7e047e    ; 07814: s_or_b32 exec_lo, exec_lo, s4
    dd 0xbf870001    ; 07818: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7e1a030a    ; 0781c: v_mov_b32_e32 v13, v10
    dd 0x8c7e037e    ; 07820: s_or_b32 exec_lo, exec_lo, s3
    dd 0xbf88ff83    ; 07824: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870241    ; 07828: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_4)
    dd 0xd6100001, 0x02212f0d    ; 0782c: v_bfe_u32 v1, v13, 23, 8
    dd 0x38006a21    ; 07834: v_or_b32_e32 v0, s33, v53
    dd 0xd4490003, 0x02023683    ; 07838: v_cmp_lt_u32_e64 s3, 3, v27
    dd 0x7c983684    ; 07840: v_cmp_gt_u32_e32 vcc_lo, 4, v27
    dd 0x7e040301    ; 07844: v_mov_b32_e32 v2, v1
    dd 0xbf870234    ; 07848: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_2) | instid1(VALU_DEP_4)
    dd 0xd4410004, 0x02026700    ; 0784c: v_cmp_lt_i32_e64 s4, v0, v51
    dd 0xca100101, 0x03080101    ; 07854: v_dual_mov_b32 v3, v1 :: v_dual_mov_b32 v8, v1
    dd 0xd65b0001, 0x03fdff01, 0xfedcfedc    ; 0785c: v_permlane16_b32 v1, v1, 0xfedcfedc, 0xfedcfedc
    dd 0xd65b0002, 0x03fdff02, 0x32103210    ; 07868: v_permlane16_b32 v2, v2, 0x32103210, 0x32103210
    dd 0x8b05046a    ; 07874: s_and_b32 s5, vcc_lo, s4
    dd 0xbf870003    ; 07878: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd65b0003, 0x03fdff03, 0x76547654    ; 0787c: v_permlane16_b32 v3, v3, 0x76547654, 0x76547654
    dd 0xd65b0008, 0x03fdff08, 0xba98ba98    ; 07888: v_permlane16_b32 v8, v8, 0xba98ba98, 0xba98ba98
    dd 0xbe842005    ; 07894: s_and_saveexec_b32 s4, s5
    dd 0xbfa60007    ; 07898: s_cbranch_execnz 7
    dd 0x8c7e047e    ; 0789c: s_or_b32 exec_lo, exec_lo, s4
    dd 0x8b040c09    ; 078a0: s_and_b32 s4, s9, s12
    dd 0xbf870009    ; 078a4: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe852004    ; 078a8: s_and_saveexec_b32 s5, s4
    dd 0xbfa60021    ; 078ac: s_cbranch_execnz 33
    dd 0xbfb60003    ; 078b0: s_sendmsg sendmsg(MSG_DEALLOC_VGPRS)
    dd 0xbfb00000    ; 078b4: s_endpgm
    dd 0xf4102180, 0xf80000a0    ; 078b8: s_load_b64 s[6:7], s[0:1], 0xa0 nv
    dd 0xd6560009, 0x04091103    ; 078c0: v_lshl_or_b32 v9, v3, 8, v2
    dd 0xcf451090, 0x00080098, 0x01000108    ; 078c8: v_dual_lshlrev_b32 v8, 16, v8 :: v_dual_lshlrev_b32 v1, 24, v1
    dd 0xca220080, 0x03023482    ; 078d4: v_dual_mov_b32 v3, 0 :: v_dual_lshlrev_b32 v2, 2, v26
    dd 0x850a850a    ; 078dc: s_lshr_b32 s10, s10, 5
    dd 0xbe8b0080    ; 078e0: s_mov_b32 s11, 0
    dd 0xbf8700b2    ; 078e4: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(VALU_DEP_1)
    dd 0xd6580008, 0x04061109    ; 078e8: v_or3_b32 v8, v9, v8, v1
    dd 0xbfc70000    ; 078f0: s_wait_kmcnt 0x0
    dd 0xd6fa0000, 0x0019ff00, 0x000000a0    ; 078f4: v_mad_nc_u64_u32 v[0:1], v0, 0xa0, s[6:7]
    dd 0x5000000a    ; 07900: v_add_nc_u64_e32 v[0:1], s[10:11], v[0:1]
    dd 0xbf870001    ; 07904: s_delay_alu instid0(VALU_DEP_1)
    dd 0x50000500    ; 07908: v_add_nc_u64_e32 v[0:1], v[0:1], v[2:3]
    dd 0xbf880f9f    ; 0790c: s_wait_alu depctr_va_vdst(0)
    dd 0xee06807c, 0x04000000, 0x00000000    ; 07910: global_store_b32 v[0:1], v8, off
    dd 0xbfc50000    ; 0791c: s_wait_xcnt 0x0
    dd 0x8c7e047e    ; 07920: s_or_b32 exec_lo, exec_lo, s4
    dd 0x8b040c09    ; 07924: s_and_b32 s4, s9, s12
    dd 0xbf870009    ; 07928: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe852004    ; 0792c: s_and_saveexec_b32 s5, s4
    dd 0xbfa5ffdf    ; 07930: s_cbranch_execz 65503
    dd 0xf41001c0, 0xf80000c4    ; 07934: s_load_b32 s7, s[0:1], 0xc4 nv
    dd 0xbf88ff83    ; 0793c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x06006e0d    ; 07940: v_add_f32_e32 v0, s13, v55
    dd 0xf4102200, 0xf8000058    ; 07944: s_load_b64 s[8:9], s[0:1], 0x58 nv
    dd 0xbf8700a1    ; 0794c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x7c2800ff, 0x0f800000    ; 07950: v_cmp_gt_f32_e32 vcc_lo, 0xf800000, v0
    dd 0x100200ff, 0x4f800000    ; 07958: v_mul_f32_e32 v1, 0x4f800000, v0
    dd 0x02040300    ; 07960: v_cndmask_b32_e32 v2, v0, v1, vcc_lo
    dd 0xbf8702c1    ; 07964: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(TRANS32_DEP_1)
    dd 0x7e066702    ; 07968: v_sqrt_f32_e32 v3, v2
    dd 0xd47e0004, 0x0201ff02, 0x00000260    ; 0796c: v_cmp_class_f32_e64 s4, v2, 0x260
    dd 0xbfc70000    ; 07978: s_wait_kmcnt 0x0
    dd 0xd6fa0000, 0x0021ff34, 0x00000060    ; 0797c: v_mad_nc_u64_u32 v[0:1], v52, 0x60, s[8:9]
    dd 0xcf4100c1, 0x00030081, 0x09000308    ; 07988: v_dual_add_nc_u32 v8, -1, v3 :: v_dual_add_nc_u32 v9, 1, v3
    dd 0xbf870091    ; 07994: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf4d3108, 0x02031309, 0x0b02030a    ; 07998: v_dual_fma_f32 v10, -v8, v3, v2 :: v_dual_fma_f32 v11, -v9, v3, v2
    dd 0xd4160005, 0x02021480    ; 079a4: v_cmp_ge_f32_e64 s5, 0, v10
    dd 0xbf870112    ; 079ac: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd4110006, 0x02021680    ; 079b0: v_cmp_lt_f32_e64 s6, 0, v11
    dd 0xd5010003, 0x00161103    ; 079b8: v_cndmask_b32_e64 v3, v3, v8, s5
    dd 0xbf870091    ; 079c0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010003, 0x001a1303    ; 079c4: v_cndmask_b32_e64 v3, v3, v9, s6
    dd 0x101006ff, 0x37800000    ; 079cc: v_mul_f32_e32 v8, 0x37800000, v3
    dd 0xbf870091    ; 079d4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x02061103    ; 079d8: v_cndmask_b32_e32 v3, v3, v8, vcc_lo
    dd 0xd5010002, 0x00120503    ; 079dc: v_cndmask_b32_e64 v2, v3, v2, s4
    dd 0xbf870121    ; 079e4: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xd6fc7c03, 0x03ca0502    ; 079e8: v_div_scale_f32 v3, null, v2, v2, 1.0
    dd 0xd6fc6a08, 0x03ca04f2    ; 079f0: v_div_scale_f32 v8, vcc_lo, 1.0, v2, 1.0
    dd 0x7e125503    ; 079f8: v_rcp_f32_e32 v9, v3
    dd 0x7e000000    ; 079fc: v_nop
    dd 0xbf870095    ; 07a00: s_delay_alu instid0(TRANS32_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd613000a, 0x23ca1303    ; 07a04: v_fma_f32 v10, -v3, v9, 1.0
    dd 0x5612130a    ; 07a0c: v_fmac_f32_e32 v9, v10, v9
    dd 0xbf870091    ; 07a10: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x10141308    ; 07a14: v_mul_f32_e32 v10, v8, v9
    dd 0xd613000b, 0x24221503    ; 07a18: v_fma_f32 v11, -v3, v10, v8
    dd 0xbf870091    ; 07a20: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x5614130b    ; 07a24: v_fmac_f32_e32 v10, v11, v9
    dd 0xd6130003, 0x24221503    ; 07a28: v_fma_f32 v3, -v3, v10, v8
    dd 0xbf870091    ; 07a30: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6370003, 0x042a1303    ; 07a34: v_div_fmas_f32 v3, v3, v9, v10
    dd 0xd6270002, 0x03ca0503    ; 07a3c: v_div_fixup_f32 v2, v3, v2, 1.0
    dd 0xbe842002    ; 07a44: s_and_saveexec_b32 s4, s2
    dd 0xbfa50067    ; 07a48: s_cbranch_execz 103
    dd 0x06062e80    ; 07a4c: v_add_f32_e32 v3, 0, v23
    dd 0xbf870091    ; 07a50: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06060730    ; 07a54: v_add_f32_e32 v3, v48, v3
    dd 0x0606072f    ; 07a58: v_add_f32_e32 v3, v47, v3
    dd 0xbf870091    ; 07a5c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x0606072e    ; 07a60: v_add_f32_e32 v3, v46, v3
    dd 0x06060729    ; 07a64: v_add_f32_e32 v3, v41, v3
    dd 0xbf870091    ; 07a68: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06060728    ; 07a6c: v_add_f32_e32 v3, v40, v3
    dd 0x06060727    ; 07a70: v_add_f32_e32 v3, v39, v3
    dd 0xbf870091    ; 07a74: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06060726    ; 07a78: v_add_f32_e32 v3, v38, v3
    dd 0x06060732    ; 07a7c: v_add_f32_e32 v3, v50, v3
    dd 0xbf870091    ; 07a80: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06060731    ; 07a84: v_add_f32_e32 v3, v49, v3
    dd 0x10060503    ; 07a88: v_mul_f32_e32 v3, v3, v2
    dd 0xbe822003    ; 07a8c: s_and_saveexec_b32 s2, s3
    dd 0xbf870009    ; 07a90: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8d03027e    ; 07a94: s_xor_b32 s3, exec_lo, s2
    dd 0xbfa50025    ; 07a98: s_cbranch_execz 37
    dd 0xbf870091    ; 07a9c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x100a0705    ; 07aa0: v_mul_f32_e32 v5, v5, v3
    dd 0x060a0b36    ; 07aa4: v_add_f32_e32 v5, v54, v5
    dd 0xbf8701b1    ; 07aa8: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_3)
    dd 0x10100aff, 0xbfb8aa3b    ; 07aac: v_mul_f32_e32 v8, 0xbfb8aa3b, v5
    dd 0x7c3c0aff, 0x42ce8ed0    ; 07ab4: v_cmp_nlt_f32_e32 vcc_lo, 0x42ce8ed0, v5
    dd 0xd41b0002, 0x02020aff, 0xc2b17218    ; 07abc: v_cmp_ngt_f32_e64 s2, 0xc2b17218, v5
    dd 0xd6130009, 0x8421ff05, 0xbfb8aa3b    ; 07ac8: v_fma_f32 v9, v5, 0xbfb8aa3b, -v8
    dd 0x7e144708    ; 07ad4: v_rndne_f32_e32 v10, v8
    dd 0xbf870121    ; 07ad8: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xc88a1305, 0x05081508, 0xb2a5705f    ; 07adc: v_dual_fmamk_f32 v5, v5, 0xb2a5705f, v9 :: v_dual_sub_f32 v8, v8, v10
    dd 0x7e12110a    ; 07ae8: v_cvt_i32_f32_e32 v9, v10
    dd 0x060a0b08    ; 07aec: v_add_f32_e32 v5, v8, v5
    dd 0xbf8702a1    ; 07af0: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(TRANS32_DEP_1)
    dd 0x7e0a4b05    ; 07af4: v_exp_f32_e32 v5, v5
    dd 0x7e000000    ; 07af8: v_nop
    dd 0xd71c0005, 0x02021305    ; 07afc: v_ldexp_f32 v5, v5, v9
    dd 0xbf870091    ; 07b04: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x020a0a80    ; 07b08: v_cndmask_b32_e32 v5, 0, v5, vcc_lo
    dd 0xd5010005, 0x000a0aff, 0x7f800000    ; 07b0c: v_cndmask_b32_e64 v5, 0x7f800000, v5, s2
    dd 0xbf870091    ; 07b18: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x060a0af2    ; 07b1c: v_add_f32_e32 v5, 1.0, v5
    dd 0x7e0a5505    ; 07b20: v_rcp_f32_e32 v5, v5
    dd 0x7e000000    ; 07b24: v_nop
    dd 0xbf870005    ; 07b28: s_delay_alu instid0(TRANS32_DEP_1)
    dd 0x06100b05    ; 07b2c: v_add_f32_e32 v8, v5, v5
    dd 0xbe833003    ; 07b30: s_and_not1_saveexec_b32 s3, s3
    dd 0xbfa50024    ; 07b34: s_cbranch_execz 36
    dd 0x10060704    ; 07b38: v_mul_f32_e32 v3, v4, v3
    dd 0xbf870091    ; 07b3c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06060736    ; 07b40: v_add_f32_e32 v3, v54, v3
    dd 0x100806ff, 0xbfb8aa3b    ; 07b44: v_mul_f32_e32 v4, 0xbfb8aa3b, v3
    dd 0x7c3c06ff, 0x42ce8ed0    ; 07b4c: v_cmp_nlt_f32_e32 vcc_lo, 0x42ce8ed0, v3
    dd 0xd41b0002, 0x020206ff, 0xc2b17218    ; 07b54: v_cmp_ngt_f32_e64 s2, 0xc2b17218, v3
    dd 0xbf8700a3    ; 07b60: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd6130005, 0x8411ff03, 0xbfb8aa3b    ; 07b64: v_fma_f32 v5, v3, 0xbfb8aa3b, -v4
    dd 0x7e104704    ; 07b70: v_rndne_f32_e32 v8, v4
    dd 0xc88a0b03, 0x03041104, 0xb2a5705f    ; 07b74: v_dual_fmamk_f32 v3, v3, 0xb2a5705f, v5 :: v_dual_sub_f32 v4, v4, v8
    dd 0x7e0a1108    ; 07b80: v_cvt_i32_f32_e32 v5, v8
    dd 0xbf870092    ; 07b84: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06060704    ; 07b88: v_add_f32_e32 v3, v4, v3
    dd 0x7e064b03    ; 07b8c: v_exp_f32_e32 v3, v3
    dd 0x7e000000    ; 07b90: v_nop
    dd 0xbf870095    ; 07b94: s_delay_alu instid0(TRANS32_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd71c0003, 0x02020b03    ; 07b98: v_ldexp_f32 v3, v3, v5
    dd 0x02060680    ; 07ba0: v_cndmask_b32_e32 v3, 0, v3, vcc_lo
    dd 0xbf870091    ; 07ba4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010003, 0x000a06ff, 0x7f800000    ; 07ba8: v_cndmask_b32_e64 v3, 0x7f800000, v3, s2
    dd 0x060606f2    ; 07bb4: v_add_f32_e32 v3, 1.0, v3
    dd 0xbf8702a1    ; 07bb8: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(TRANS32_DEP_1)
    dd 0x7e065503    ; 07bbc: v_rcp_f32_e32 v3, v3
    dd 0x7e000000    ; 07bc0: v_nop
    dd 0x06100607    ; 07bc4: v_add_f32_e32 v8, s7, v3
    dd 0x8c7e037e    ; 07bc8: s_or_b32 exec_lo, exec_lo, s3
    dd 0x7e2e0280    ; 07bcc: v_mov_b32_e32 v23, 0
    dd 0xbf870001    ; 07bd0: s_delay_alu instid0(VALU_DEP_1)
    dd 0x50082d00    ; 07bd4: v_add_nc_u64_e32 v[4:5], v[0:1], v[22:23]
    dd 0xbf880f9f    ; 07bd8: s_wait_alu depctr_va_vdst(0)
    dd 0xee06807c, 0x04000000, 0x00000004    ; 07bdc: global_store_b32 v[4:5], v8, off
    dd 0xbfc50000    ; 07be8: s_wait_xcnt 0x0
    dd 0x8c7e047e    ; 07bec: s_or_b32 exec_lo, exec_lo, s4
    dd 0x06064a80    ; 07bf0: v_add_f32_e32 v3, 0, v37
    dd 0xf4100040, 0xf80000c8    ; 07bf4: s_load_b32 s1, s[0:1], 0xc8 nv
    dd 0xbe820080    ; 07bfc: s_mov_b32 s2, 0
    dd 0xbf870091    ; 07c00: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06060724    ; 07c04: v_add_f32_e32 v3, v36, v3
    dd 0x06060723    ; 07c08: v_add_f32_e32 v3, v35, v3
    dd 0xbf870091    ; 07c0c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06060722    ; 07c10: v_add_f32_e32 v3, v34, v3
    dd 0x06060721    ; 07c14: v_add_f32_e32 v3, v33, v3
    dd 0xbfc70000    ; 07c18: s_wait_kmcnt 0x0
    dd 0xbf048101    ; 07c1c: s_cmp_lt_i32 s1, 1
    dd 0xbf870091    ; 07c20: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06060720    ; 07c24: v_add_f32_e32 v3, v32, v3
    dd 0x0606071f    ; 07c28: v_add_f32_e32 v3, v31, v3
    dd 0xbf870091    ; 07c2c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x0606071e    ; 07c30: v_add_f32_e32 v3, v30, v3
    dd 0x0606071d    ; 07c34: v_add_f32_e32 v3, v29, v3
    dd 0xbf870091    ; 07c38: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x0606071c    ; 07c3c: v_add_f32_e32 v3, v28, v3
    dd 0x10040503    ; 07c40: v_mul_f32_e32 v2, v3, v2
    dd 0xbf870091    ; 07c44: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x10040506    ; 07c48: v_mul_f32_e32 v2, v6, v2
    dd 0x06040507    ; 07c4c: v_add_f32_e32 v2, v7, v2
    dd 0xbf870151    ; 07c50: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_4) | instid1(VALU_DEP_2)
    dd 0x7e0602fa, 0xff000002    ; 07c54: v_mov_b32_dpp v3, v2 quad_perm:[0,0,0,0] row_mask:0xf bank_mask:0xf
    dd 0xbf88ff83    ; 07c5c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e0802fa, 0xff005502    ; 07c60: v_mov_b32_dpp v4, v2 quad_perm:[1,1,1,1] row_mask:0xf bank_mask:0xf
    dd 0x7e0a02fa, 0xff00aa02    ; 07c68: v_mov_b32_dpp v5, v2 quad_perm:[2,2,2,2] row_mask:0xf bank_mask:0xf
    dd 0x7e0c02fa, 0xff00ff02    ; 07c70: v_mov_b32_dpp v6, v2 quad_perm:[3,3,3,3] row_mask:0xf bank_mask:0xf
    dd 0xd62a0003, 0x04160903    ; 07c78: v_max3_num_f32 v3, v3, v4, v5
    dd 0xbf870091    ; 07c80: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2c060d03    ; 07c84: v_max_num_f32_e32 v3, v3, v6
    dd 0x08040702    ; 07c88: v_sub_f32_e32 v2, v2, v3
    dd 0xbf8701b1    ; 07c8c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_3)
    dd 0x100604ff, 0x3fb8aa3b    ; 07c90: v_mul_f32_e32 v3, 0x3fb8aa3b, v2
    dd 0x7c3604ff, 0xc2ce8ed0    ; 07c98: v_cmp_ngt_f32_e32 vcc_lo, 0xc2ce8ed0, v2
    dd 0xd41e0000, 0x020204ff, 0x42b17218    ; 07ca0: v_cmp_nlt_f32_e64 s0, 0x42b17218, v2
    dd 0xd6130004, 0x840dff02, 0x3fb8aa3b    ; 07cac: v_fma_f32 v4, v2, 0x3fb8aa3b, -v3
    dd 0x7e0a4703    ; 07cb8: v_rndne_f32_e32 v5, v3
    dd 0xbf870121    ; 07cbc: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xc88a0902, 0x02020b03, 0x32a5705f    ; 07cc0: v_dual_fmamk_f32 v2, v2, 0x32a5705f, v4 :: v_dual_sub_f32 v3, v3, v5
    dd 0x7e081105    ; 07ccc: v_cvt_i32_f32_e32 v4, v5
    dd 0x06040503    ; 07cd0: v_add_f32_e32 v2, v3, v2
    dd 0xbf8702a1    ; 07cd4: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(TRANS32_DEP_1)
    dd 0x7e044b02    ; 07cd8: v_exp_f32_e32 v2, v2
    dd 0x7e000000    ; 07cdc: v_nop
    dd 0xd71c0002, 0x02020902    ; 07ce0: v_ldexp_f32 v2, v2, v4
    dd 0xbf870091    ; 07ce8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x02040480    ; 07cec: v_cndmask_b32_e32 v2, 0, v2, vcc_lo
    dd 0xd5010002, 0x000204ff, 0x7f800000    ; 07cf0: v_cndmask_b32_e64 v2, 0x7f800000, v2, s0
    dd 0xbf8701c1    ; 07cfc: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_3)
    dd 0x7e0602fa, 0xff000002    ; 07d00: v_mov_b32_dpp v3, v2 quad_perm:[0,0,0,0] row_mask:0xf bank_mask:0xf
    dd 0x7e0802fa, 0xff005502    ; 07d08: v_mov_b32_dpp v4, v2 quad_perm:[1,1,1,1] row_mask:0xf bank_mask:0xf
    dd 0x7e0a02fa, 0xff00aa02    ; 07d10: v_mov_b32_dpp v5, v2 quad_perm:[2,2,2,2] row_mask:0xf bank_mask:0xf
    dd 0x7e0c02fa, 0xff00ff02    ; 07d18: v_mov_b32_dpp v6, v2 quad_perm:[3,3,3,3] row_mask:0xf bank_mask:0xf
    dd 0x06060903    ; 07d20: v_add_f32_e32 v3, v3, v4
    dd 0xbf870091    ; 07d24: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06060b03    ; 07d28: v_add_f32_e32 v3, v3, v5
    dd 0x06060d03    ; 07d2c: v_add_f32_e32 v3, v3, v6
    dd 0xbf8702a1    ; 07d30: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(TRANS32_DEP_1)
    dd 0x7e065503    ; 07d34: v_rcp_f32_e32 v3, v3
    dd 0x7e000000    ; 07d38: v_nop
    dd 0x10040702    ; 07d3c: v_mul_f32_e32 v2, v2, v3
    dd 0xbf870001    ; 07d40: s_delay_alu instid0(VALU_DEP_1)
    dd 0x06040407    ; 07d44: v_add_f32_e32 v2, s7, v2
    dd 0xbfa10028    ; 07d48: s_cbranch_scc0 40
    dd 0x7e2e0280    ; 07d4c: v_mov_b32_e32 v23, 0
    dd 0xbf870001    ; 07d50: s_delay_alu instid0(VALU_DEP_1)
    dd 0x50002d00    ; 07d54: v_add_nc_u64_e32 v[0:1], v[0:1], v[22:23]
    dd 0xbf880f9f    ; 07d58: s_wait_alu depctr_va_vdst(0)
    dd 0xee06807c, 0x01000000, 0x00002000    ; 07d5c: global_store_b32 v[0:1], v2, off offset:32
    dd 0xbfb60003    ; 07d68: s_sendmsg sendmsg(MSG_DEALLOC_VGPRS)
    dd 0xbfb00000    ; 07d6c: s_endpgm
    dd 0xbf870141    ; 07d70: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_2)
    dd 0xca100102, 0x03040102    ; 07d74: v_dual_mov_b32 v3, v2 :: v_dual_mov_b32 v4, v2
    dd 0x81028102    ; 07d7c: s_add_co_i32 s2, s2, 1
    dd 0x7e0a0302    ; 07d80: v_mov_b32_e32 v5, v2
    dd 0xbf060201    ; 07d84: s_cmp_eq_u32 s1, s2
    dd 0xd65b0003, 0x03fdff03, 0x32103210    ; 07d88: v_permlane16_b32 v3, v3, 0x32103210, 0x32103210
    dd 0xd65b0004, 0x03fdff04, 0x76547654    ; 07d94: v_permlane16_b32 v4, v4, 0x76547654, 0x76547654
    dd 0x7e0c0302    ; 07da0: v_mov_b32_e32 v6, v2
    dd 0xd65b0005, 0x03fdff05, 0xba98ba98    ; 07da4: v_permlane16_b32 v5, v5, 0xba98ba98, 0xba98ba98
    dd 0xbf870193    ; 07db0: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x06060903    ; 07db4: v_add_f32_e32 v3, v3, v4
    dd 0xd65b0006, 0x03fdff06, 0xfedcfedc    ; 07db8: v_permlane16_b32 v6, v6, 0xfedcfedc, 0xfedcfedc
    dd 0xbf870092    ; 07dc4: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06060b03    ; 07dc8: v_add_f32_e32 v3, v3, v5
    dd 0x06060d03    ; 07dcc: v_add_f32_e32 v3, v3, v6
    dd 0xbf870091    ; 07dd0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06060607    ; 07dd4: v_add_f32_e32 v3, s7, v3
    dd 0x7e065503    ; 07dd8: v_rcp_f32_e32 v3, v3
    dd 0x7e000000    ; 07ddc: v_nop
    dd 0xbf870005    ; 07de0: s_delay_alu instid0(TRANS32_DEP_1)
    dd 0x10040702    ; 07de4: v_mul_f32_e32 v2, v2, v3
    dd 0xbfa2ffd8    ; 07de8: s_cbranch_scc1 65496
    dd 0xbf068002    ; 07dec: s_cmp_eq_u32 s2, 0
    dd 0xbfa2ffdf    ; 07df0: s_cbranch_scc1 65503
    dd 0xbf8701c1    ; 07df4: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_3)
    dd 0x7e0602fa, 0xff000002    ; 07df8: v_mov_b32_dpp v3, v2 quad_perm:[0,0,0,0] row_mask:0xf bank_mask:0xf
    dd 0x7e0802fa, 0xff005502    ; 07e00: v_mov_b32_dpp v4, v2 quad_perm:[1,1,1,1] row_mask:0xf bank_mask:0xf
    dd 0x7e0a02fa, 0xff00aa02    ; 07e08: v_mov_b32_dpp v5, v2 quad_perm:[2,2,2,2] row_mask:0xf bank_mask:0xf
    dd 0x7e0c02fa, 0xff00ff02    ; 07e10: v_mov_b32_dpp v6, v2 quad_perm:[3,3,3,3] row_mask:0xf bank_mask:0xf
    dd 0x06060903    ; 07e18: v_add_f32_e32 v3, v3, v4
    dd 0xbf870091    ; 07e1c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06060b03    ; 07e20: v_add_f32_e32 v3, v3, v5
    dd 0x06060d03    ; 07e24: v_add_f32_e32 v3, v3, v6
    dd 0xbf870091    ; 07e28: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06060607    ; 07e2c: v_add_f32_e32 v3, s7, v3
    dd 0x7e065503    ; 07e30: v_rcp_f32_e32 v3, v3
    dd 0x7e000000    ; 07e34: v_nop
    dd 0xbf870005    ; 07e38: s_delay_alu instid0(TRANS32_DEP_1)
    dd 0x10040702    ; 07e3c: v_mul_f32_e32 v2, v2, v3
    dd 0xbfa0ffcb    ; 07e40: s_branch 65483
    dd 0xbe98000c    ; 07e44: s_mov_b32 s24, s12
    dd 0xbe8601ff, 0x00ffffff    ; 07e48: s_mov_b64 s[6:7], 0xffffff
    dd 0xbe9c000e    ; 07e50: s_mov_b32 s28, s14
    dd 0xbea40010    ; 07e54: s_mov_b32 s36, s16
    dd 0xbe9a01ff, 0x00ffffff    ; 07e58: s_mov_b64 s[26:27], 0xffffff
    dd 0x8c84fe12, 0x00000000, 0xfe000000    ; 07e60: s_or_b64 s[4:5], s[18:19], 0xfe00000000000000
    dd 0xbe9e001a    ; 07e6c: s_mov_b32 s30, s26
    dd 0xbe9f001b    ; 07e70: s_mov_b32 s31, s27
    dd 0xbea800ff, 0x00100001    ; 07e74: s_mov_b32 s40, 0x100001
    dd 0xbea6001a    ; 07e7c: s_mov_b32 s38, s26
    dd 0xbe8300c1    ; 07e80: s_mov_b32 s3, -1
    dd 0xbea7001b    ; 07e84: s_mov_b32 s39, s27
    dd 0xbf883f9f    ; 07e88: s_wait_alu depctr_va_vdst(3)
    dd 0xc405c07c, 0x408c307e, 0x00000001    ; 07e8c: buffer_load_b128 v[126:129], v1, s[24:27], null offen scope:SCOPE_SYS
    dd 0xc405c07c, 0x408c387a, 0x00000001    ; 07e98: buffer_load_b128 v[122:125], v1, s[28:31], null offen scope:SCOPE_SYS
    dd 0xbf882f9f    ; 07ea4: s_wait_alu depctr_va_vdst(2)
    dd 0xc405c07c, 0x408c4876, 0x00000001    ; 07ea8: buffer_load_b128 v[118:121], v1, s[36:39], null offen scope:SCOPE_SYS
    dd 0xc405c07c, 0x408c0872, 0x00000001    ; 07eb4: buffer_load_b128 v[114:117], v1, s[4:7], null offen scope:SCOPE_SYS
    dd 0xbfc00002    ; 07ec0: s_wait_loadcnt 0x2
    dd 0xcc084084, 0x1a02f57e    ; 07ec4: v_pk_min_i16 v132, v126, v122
    dd 0xbfc00000    ; 07ecc: s_wait_loadcnt 0x0
    dd 0xbf870091    ; 07ed0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcc314084, 0x1dcaed84    ; 07ed4: v_pk_min3_i16 v132, v132, v118, v114
    dd 0xd43a006a, 0x020308ff, 0xffff8000    ; 07edc: v_cmp_eq_u16_e64 vcc_lo, 0x8000, v132.l
    dd 0xbf870002    ; 07ee8: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd43a1002, 0x020308ff, 0xffff8000    ; 07eec: v_cmp_eq_u16_e64 s2, 0x8000, v132.h op_sel:[0,1,0]
    dd 0x8c6a026a    ; 07ef8: s_or_b32 vcc_lo, vcc_lo, s2
    dd 0xbfa30005    ; 07efc: s_cbranch_vccz 5
    dd 0x8128c128    ; 07f00: s_add_co_i32 s40, s40, -1
    dd 0xbf870009    ; 07f04: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbf068028    ; 07f08: s_cmp_eq_u32 s40, 0
    dd 0xbfa1ffde    ; 07f0c: s_cbranch_scc0 65502
    dd 0xbe830080    ; 07f10: s_mov_b32 s3, 0
    dd 0xbf870009    ; 07f14: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b6a037e    ; 07f18: s_and_b32 vcc_lo, exec_lo, s3
    dd 0xbfa4e168    ; 07f1c: s_cbranch_vccnz 57704
    dd 0x8b6a0d7e    ; 07f20: s_and_b32 vcc_lo, exec_lo, s13
    dd 0xbfa4e166    ; 07f24: s_cbranch_vccnz 57702
    dd 0xca100080, 0x84840081    ; 07f28: v_dual_mov_b32 v132, 0 :: v_dual_mov_b32 v133, 1
    dd 0xbf880f9f    ; 07f30: s_wait_alu depctr_va_vdst(0)
    dd 0xee06803a, 0x428c0000, 0x00000084    ; 07f34: global_store_b32 v132, v133, s[58:59] scope:SCOPE_SYS
    dd 0xbfa0e15f    ; 07f40: s_branch 57695
    dd 0xbe98000c    ; 07f44: s_mov_b32 s24, s12
    dd 0xbeaa01ff, 0x00ffffff    ; 07f48: s_mov_b64 s[42:43], 0xffffff
    dd 0xbe9c000e    ; 07f50: s_mov_b32 s28, s14
    dd 0xbea40010    ; 07f54: s_mov_b32 s36, s16
    dd 0xbe9a01ff, 0x00ffffff    ; 07f58: s_mov_b64 s[26:27], 0xffffff
    dd 0x8ca8fe12, 0x00000000, 0xfe000000    ; 07f60: s_or_b64 s[40:41], s[18:19], 0xfe00000000000000
    dd 0xbe9e001a    ; 07f6c: s_mov_b32 s30, s26
    dd 0xbe9f001b    ; 07f70: s_mov_b32 s31, s27
    dd 0xbec800ff, 0x00100001    ; 07f74: s_mov_b32 s72, 0x100001
    dd 0xbea6001a    ; 07f7c: s_mov_b32 s38, s26
    dd 0x4a030436    ; 07f80: v_add_nc_u32_e32 v1, s54, v130
    dd 0xbeb700c1    ; 07f84: s_mov_b32 s55, -1
    dd 0xbea7001b    ; 07f88: s_mov_b32 s39, s27
    dd 0xbf880f9f    ; 07f8c: s_wait_alu depctr_va_vdst(0)
    dd 0xc405c07c, 0x408c3062, 0x00000001    ; 07f90: buffer_load_b128 v[98:101], v1, s[24:27], null offen scope:SCOPE_SYS
    dd 0xc405c07c, 0x408c385e, 0x00000001    ; 07f9c: buffer_load_b128 v[94:97], v1, s[28:31], null offen scope:SCOPE_SYS
    dd 0xc405c07c, 0x408c485a, 0x00000001    ; 07fa8: buffer_load_b128 v[90:93], v1, s[36:39], null offen scope:SCOPE_SYS
    dd 0xc405c07c, 0x408c5056, 0x00000001    ; 07fb4: buffer_load_b128 v[86:89], v1, s[40:43], null offen scope:SCOPE_SYS
    dd 0xbfc00002    ; 07fc0: s_wait_loadcnt 0x2
    dd 0xcc084066, 0x1a02bd62    ; 07fc4: v_pk_min_i16 v102, v98, v94
    dd 0xbfc00000    ; 07fcc: s_wait_loadcnt 0x0
    dd 0xbf870091    ; 07fd0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcc314066, 0x1d5ab566    ; 07fd4: v_pk_min3_i16 v102, v102, v90, v86
    dd 0x7c74ccff, 0xffff8000    ; 07fdc: v_cmp_eq_u16_e32 vcc_lo, 0x8000, v102.l
    dd 0xbf870002    ; 07fe4: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd43a1002, 0x0202ccff, 0xffff8000    ; 07fe8: v_cmp_eq_u16_e64 s2, 0x8000, v102.h op_sel:[0,1,0]
    dd 0x8c6a026a    ; 07ff4: s_or_b32 vcc_lo, vcc_lo, s2
    dd 0xbfa30005    ; 07ff8: s_cbranch_vccz 5
    dd 0x8148c148    ; 07ffc: s_add_co_i32 s72, s72, -1
    dd 0xbf870009    ; 08000: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbf068048    ; 08004: s_cmp_eq_u32 s72, 0
    dd 0xbfa1ffe0    ; 08008: s_cbranch_scc0 65504
    dd 0xbeb70080    ; 0800c: s_mov_b32 s55, 0
    dd 0xbf870009    ; 08010: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b6a377e    ; 08014: s_and_b32 vcc_lo, exec_lo, s55
    dd 0xbfa4e60d    ; 08018: s_cbranch_vccnz 58893
    dd 0x8b6a0d7e    ; 0801c: s_and_b32 vcc_lo, exec_lo, s13
    dd 0xbfa4e60b    ; 08020: s_cbranch_vccnz 58891
    dd 0xbf88ff83    ; 08024: s_wait_alu depctr_vm_vsrc(0)
    dd 0xca100080, 0x01660081    ; 08028: v_dual_mov_b32 v1, 0 :: v_dual_mov_b32 v102, 1
    dd 0xbf880f9f    ; 08030: s_wait_alu depctr_va_vdst(0)
    dd 0xee06803a, 0x330c0000, 0x00000001    ; 08034: global_store_b32 v1, v102, s[58:59] scope:SCOPE_SYS
    dd 0xbfa0e603    ; 08040: s_branch 58883
    dd 0xbe98000c    ; 08044: s_mov_b32 s24, s12
    dd 0xbeaa01ff, 0x00ffffff    ; 08048: s_mov_b64 s[42:43], 0xffffff
    dd 0xbe9c000e    ; 08050: s_mov_b32 s28, s14
    dd 0xbea40010    ; 08054: s_mov_b32 s36, s16
    dd 0xbe9a01ff, 0x00ffffff    ; 08058: s_mov_b64 s[26:27], 0xffffff
    dd 0x8ca8fe12, 0x00000000, 0xfe000000    ; 08060: s_or_b64 s[40:41], s[18:19], 0xfe00000000000000
    dd 0xbe9e001a    ; 0806c: s_mov_b32 s30, s26
    dd 0xbe9f001b    ; 08070: s_mov_b32 s31, s27
    dd 0xbebd00ff, 0x00100001    ; 08074: s_mov_b32 s61, 0x100001
    dd 0xbea6001a    ; 0807c: s_mov_b32 s38, s26
    dd 0x4a970411    ; 08080: v_add_nc_u32_e32 v75, s17, v130
    dd 0xbebc00c1    ; 08084: s_mov_b32 s60, -1
    dd 0xbea7001b    ; 08088: s_mov_b32 s39, s27
    dd 0xbf880f9f    ; 0808c: s_wait_alu depctr_va_vdst(0)
    dd 0xc405c07c, 0x408c3046, 0x0000004b    ; 08090: buffer_load_b128 v[70:73], v75, s[24:27], null offen scope:SCOPE_SYS
    dd 0xc405c07c, 0x408c3842, 0x0000004b    ; 0809c: buffer_load_b128 v[66:69], v75, s[28:31], null offen scope:SCOPE_SYS
    dd 0xc405c07c, 0x408c483e, 0x0000004b    ; 080a8: buffer_load_b128 v[62:65], v75, s[36:39], null offen scope:SCOPE_SYS
    dd 0xc405c07c, 0x408c503a, 0x0000004b    ; 080b4: buffer_load_b128 v[58:61], v75, s[40:43], null offen scope:SCOPE_SYS
    dd 0xbfc00002    ; 080c0: s_wait_loadcnt 0x2
    dd 0xcc08404c, 0x1a028546    ; 080c4: v_pk_min_i16 v76, v70, v66
    dd 0xbfc00000    ; 080cc: s_wait_loadcnt 0x0
    dd 0xbf870091    ; 080d0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcc31404c, 0x1cea7d4c    ; 080d4: v_pk_min3_i16 v76, v76, v62, v58
    dd 0x7c7498ff, 0xffff8000    ; 080dc: v_cmp_eq_u16_e32 vcc_lo, 0x8000, v76.l
    dd 0xbf870002    ; 080e4: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd43a1002, 0x020298ff, 0xffff8000    ; 080e8: v_cmp_eq_u16_e64 s2, 0x8000, v76.h op_sel:[0,1,0]
    dd 0x8c6a026a    ; 080f4: s_or_b32 vcc_lo, vcc_lo, s2
    dd 0xbfa30005    ; 080f8: s_cbranch_vccz 5
    dd 0x813dc13d    ; 080fc: s_add_co_i32 s61, s61, -1
    dd 0xbf870009    ; 08100: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbf06803d    ; 08104: s_cmp_eq_u32 s61, 0
    dd 0xbfa1ffe0    ; 08108: s_cbranch_scc0 65504
    dd 0xbebc0080    ; 0810c: s_mov_b32 s60, 0
    dd 0xbf870009    ; 08110: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b6a3c7e    ; 08114: s_and_b32 vcc_lo, exec_lo, s60
    dd 0xbfa4ea90    ; 08118: s_cbranch_vccnz 60048
    dd 0x8b6a0d7e    ; 0811c: s_and_b32 vcc_lo, exec_lo, s13
    dd 0xbfa4ea8e    ; 08120: s_cbranch_vccnz 60046
    dd 0xbf88ff83    ; 08124: s_wait_alu depctr_vm_vsrc(0)
    dd 0xca100080, 0x4b4c0081    ; 08128: v_dual_mov_b32 v75, 0 :: v_dual_mov_b32 v76, 1
    dd 0xbf880f9f    ; 08130: s_wait_alu depctr_va_vdst(0)
    dd 0xee06803a, 0x260c0000, 0x0000004b    ; 08134: global_store_b32 v75, v76, s[58:59] scope:SCOPE_SYS
    dd 0xbfa0ea86    ; 08140: s_branch 60038
    dd 0xbe98000c    ; 08144: s_mov_b32 s24, s12
    dd 0xbeaa01ff, 0x00ffffff    ; 08148: s_mov_b64 s[42:43], 0xffffff
    dd 0xbe9c000e    ; 08150: s_mov_b32 s28, s14
    dd 0xbea40010    ; 08154: s_mov_b32 s36, s16
    dd 0xbe9a01ff, 0x00ffffff    ; 08158: s_mov_b64 s[26:27], 0xffffff
    dd 0x8ca8fe12, 0x00000000, 0xfe000000    ; 08160: s_or_b64 s[40:41], s[18:19], 0xfe00000000000000
    dd 0xbe9e001a    ; 0816c: s_mov_b32 s30, s26
    dd 0xbe9f001b    ; 08170: s_mov_b32 s31, s27
    dd 0xbe9400ff, 0x00100001    ; 08174: s_mov_b32 s20, 0x100001
    dd 0xbea6001a    ; 0817c: s_mov_b32 s38, s26
    dd 0x4a61040f    ; 08180: v_add_nc_u32_e32 v48, s15, v130
    dd 0xbe9100c1    ; 08184: s_mov_b32 s17, -1
    dd 0xbea7001b    ; 08188: s_mov_b32 s39, s27
    dd 0xbf880f9f    ; 0818c: s_wait_alu depctr_va_vdst(0)
    dd 0xc405c07c, 0x408c3026, 0x00000030    ; 08190: buffer_load_b128 v[38:41], v48, s[24:27], null offen scope:SCOPE_SYS
    dd 0xc405c07c, 0x408c3822, 0x00000030    ; 0819c: buffer_load_b128 v[34:37], v48, s[28:31], null offen scope:SCOPE_SYS
    dd 0xc405c07c, 0x408c481e, 0x00000030    ; 081a8: buffer_load_b128 v[30:33], v48, s[36:39], null offen scope:SCOPE_SYS
    dd 0xc405c07c, 0x408c501a, 0x00000030    ; 081b4: buffer_load_b128 v[26:29], v48, s[40:43], null offen scope:SCOPE_SYS
    dd 0xbfc00002    ; 081c0: s_wait_loadcnt 0x2
    dd 0xcc084031, 0x1a024526    ; 081c4: v_pk_min_i16 v49, v38, v34
    dd 0xbfc00000    ; 081cc: s_wait_loadcnt 0x0
    dd 0xbf870091    ; 081d0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcc314031, 0x1c6a3d31    ; 081d4: v_pk_min3_i16 v49, v49, v30, v26
    dd 0x7c7462ff, 0xffff8000    ; 081dc: v_cmp_eq_u16_e32 vcc_lo, 0x8000, v49.l
    dd 0xbf870002    ; 081e4: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd43a1002, 0x020262ff, 0xffff8000    ; 081e8: v_cmp_eq_u16_e64 s2, 0x8000, v49.h op_sel:[0,1,0]
    dd 0x8c6a026a    ; 081f4: s_or_b32 vcc_lo, vcc_lo, s2
    dd 0xbfa30005    ; 081f8: s_cbranch_vccz 5
    dd 0x8114c114    ; 081fc: s_add_co_i32 s20, s20, -1
    dd 0xbf870009    ; 08200: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbf068014    ; 08204: s_cmp_eq_u32 s20, 0
    dd 0xbfa1ffe0    ; 08208: s_cbranch_scc0 65504
    dd 0xbe910080    ; 0820c: s_mov_b32 s17, 0
    dd 0xbf870009    ; 08210: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b6a117e    ; 08214: s_and_b32 vcc_lo, exec_lo, s17
    dd 0xbfa4ef24    ; 08218: s_cbranch_vccnz 61220
    dd 0x8b6a0d7e    ; 0821c: s_and_b32 vcc_lo, exec_lo, s13
    dd 0xbfa4ef22    ; 08220: s_cbranch_vccnz 61218
    dd 0xbf88ff83    ; 08224: s_wait_alu depctr_vm_vsrc(0)
    dd 0xca100080, 0x30300081    ; 08228: v_dual_mov_b32 v48, 0 :: v_dual_mov_b32 v49, 1
    dd 0xbf880f9f    ; 08230: s_wait_alu depctr_va_vdst(0)
    dd 0xee06803a, 0x188c0000, 0x00000030    ; 08234: global_store_b32 v48, v49, s[58:59] scope:SCOPE_SYS
    dd 0xbfa0ef1a    ; 08240: s_branch 61210
