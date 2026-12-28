; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT
; Hyper-connection seam for 385..1024 rows, BF16 mix weights, N 5.
; LDS 305152 B, kernarg 216 B, code 30984 B.
bits 64

    db 0x00, 0xa8, 0x04, 0x00, 0x00, 0x00, 0x00, 0x00, 0xd8, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00
    db 0x00, 0x01, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00
    db 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x30, 0x0f, 0x00, 0x00
    db 0x0b, 0x00, 0x0f, 0xc0, 0x84, 0x00, 0x00, 0x00, 0x08, 0x04, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00
    times (256 - 64) db 0

    dd 0xb9800641, 0x00000001    ; 00000: s_setreg_imm32_b32 hwreg(HW_REG_WAVE_MODE, 25, 1), 1
    dd 0xbec00180    ; 00008: s_mov_b64 s[64:65], 0
    dd 0x7e000000    ; 0000c: v_nop
    dd 0xee174040, 0x00040000, 0x00000000    ; 00010: global_prefetch_b8 v0, s[64:65] scope:SCOPE_SE
    dd 0xb980081a, 0x00000002    ; 0001c: s_setreg_imm32_b32 hwreg(HW_REG_WAVE_SCHED_MODE, 0, 2), 2
    dd 0xbf850003    ; 00024: s_clause 0x3
    dd 0xf4102f00, 0xf8000060    ; 00028: s_load_b64 s[60:61], s[0:1], 0x60 nv
    dd 0xf4101200, 0xf80000bc    ; 00030: s_load_b32 s72, s[0:1], 0xbc nv
    dd 0xf4101100, 0xf80000b0    ; 00038: s_load_b32 s68, s[0:1], 0xb0 nv
    dd 0xf4104600, 0xf8000040    ; 00040: s_load_b128 s[24:27], s[0:1], 0x40 nv
    dd 0x8b028f72    ; 00048: s_and_b32 s2, ttmp6, 15
    dd 0x9303ff72, 0x0004000c    ; 0004c: s_bfe_u32 s3, ttmp6, 0x4000c
    dd 0xbe940081    ; 00054: s_mov_b32 s20, 1
    dd 0xbebf0080    ; 00058: s_mov_b32 s63, 0
    dd 0xb895199c    ; 0005c: s_getreg_b32 s21, hwreg(HW_REG_IB_STS2, 6, 4)
    dd 0xbe9200ff, 0x00010000    ; 00060: s_mov_b32 s18, 0x10000
    dd 0xbe9100ff, 0x0000a000    ; 00068: s_mov_b32 s17, 0xa000
    dd 0xbe900098    ; 00070: s_mov_b32 s16, 24
    dd 0xbe8e00ff, 0x00180000    ; 00074: s_mov_b32 s14, 0x180000
    dd 0xbe8d00ff, 0x00800000    ; 0007c: s_mov_b32 s13, 0x800000
    dd 0xbe8c00ff, 0x07100000    ; 00084: s_mov_b32 s12, 0x7100000
    dd 0xf4103080, 0xf80000d0    ; 0008c: s_load_b64 s[66:67], s[0:1], 0xd0 nv
    dd 0xbeb200ff, 0x00ffffff    ; 00094: s_mov_b32 s50, 0xffffff
    dd 0xbeae01ff, 0x00ffffff    ; 0009c: s_mov_b64 s[46:47], 0xffffff
    dd 0xbe9e01ff, 0x00ffffff    ; 000a4: s_mov_b64 s[30:31], 0xffffff
    dd 0x81038103    ; 000ac: s_add_co_i32 s3, s3, 1
    dd 0xf4106100, 0xf8000000    ; 000b0: s_load_b256 s[4:11], s[0:1], 0x0 nv
    dd 0x96030375    ; 000b8: s_mul_i32 s3, ttmp9, s3
    dd 0xbe8f000d    ; 000bc: s_mov_b32 s15, s13
    dd 0x81020302    ; 000c0: s_add_co_i32 s2, s2, s3
    dd 0xbe93003f    ; 000c4: s_mov_b32 s19, s63
    dd 0xf4103000, 0xf8000050    ; 000c8: s_load_b64 s[64:65], s[0:1], 0x50 nv
    dd 0xbed00014    ; 000d0: s_mov_b32 s80, s20
    dd 0xbebb003f    ; 000d4: s_mov_b32 s59, s63
    dd 0xbeb3003f    ; 000d8: s_mov_b32 s51, s63
    dd 0xbea60032    ; 000dc: s_mov_b32 s38, s50
    dd 0xbea7003f    ; 000e0: s_mov_b32 s39, s63
    dd 0xbeaa0032    ; 000e4: s_mov_b32 s42, s50
    dd 0xbeab003f    ; 000e8: s_mov_b32 s43, s63
    dd 0xbeb60032    ; 000ec: s_mov_b32 s54, s50
    dd 0xbeb7003f    ; 000f0: s_mov_b32 s55, s63
    dd 0x7e8e0500    ; 000f4: v_readfirstlane_b32 s71, v0
    dd 0x3704009f    ; 000f8: v_and_b32_e32 v130, 31, v0
    dd 0x85498547    ; 000fc: s_lshr_b32 s73, s71, 5
    dd 0xbf068015    ; 00100: s_cmp_eq_u32 s21, 0
    dd 0x9603ff49, 0x00001b00    ; 00104: s_mul_i32 s3, s73, 0x1b00
    dd 0x984c0275    ; 0010c: s_cselect_b32 s76, ttmp9, s2
    dd 0x854d8747    ; 00110: s_lshr_b32 s77, s71, 7
    dd 0x9302ff47, 0x00020005    ; 00114: s_bfe_u32 s2, s71, 0x20005
    dd 0x85168347    ; 0011c: s_lshr_b32 s22, s71, 3
    dd 0x8115ff03, 0x00028200    ; 00120: s_add_co_i32 s21, s3, 0x28200
    dd 0x8151ff03, 0x00028f80    ; 00128: s_add_co_i32 s81, s3, 0x28f80
    dd 0x8b4a834c    ; 00130: s_and_b32 s74, s76, 3
    dd 0x8403824c    ; 00134: s_lshl_b32 s3, s76, 2
    dd 0xb8021400    ; 00138: s_mulk_i32 s2, 0x1400
    dd 0x8b4e8c16    ; 0013c: s_and_b32 s78, s22, 12
    dd 0x9616854a    ; 00140: s_mul_i32 s22, s74, 5
    dd 0x8b4bff03, 0x7ffffff0    ; 00144: s_and_b32 s75, s3, 0x7ffffff0
    dd 0x8121164d    ; 0014c: s_add_co_i32 s33, s77, s22
    dd 0x8c464b4e    ; 00150: s_or_b32 s70, s78, s75
    dd 0x843a8821    ; 00154: s_lshl_b32 s58, s33, 8
    dd 0xbfc70000    ; 00158: s_wait_kmcnt 0x0
    dd 0x8145c148    ; 0015c: s_add_co_i32 s69, s72, -1
    dd 0x81023a02    ; 00160: s_add_co_i32 s2, s2, s58
    dd 0xbeb00004    ; 00164: s_mov_b32 s48, s4
    dd 0x843e8102    ; 00168: s_lshl_b32 s62, s2, 1
    dd 0xbea40006    ; 0016c: s_mov_b32 s36, s6
    dd 0xa9823c3e    ; 00170: s_add_nc_u64 s[2:3], s[62:63], s[60:61]
    dd 0xbea80008    ; 00174: s_mov_b32 s40, s8
    dd 0x8b16ff03, 0x01ffffff    ; 00178: s_and_b32 s22, s3, 0x1ffffff
    dd 0xa9d2ff02, 0x00000080    ; 00180: s_add_nc_u64 s[82:83], s[2:3], 0x80
    dd 0x8c17ff16, 0x80000000    ; 00188: s_or_b32 s23, s22, 0x80000000
    dd 0x8b03ff53, 0x01ffffff    ; 00190: s_and_b32 s3, s83, 0x1ffffff
    dd 0xbe960002    ; 00198: s_mov_b32 s22, s2
    dd 0x8c53ff03, 0x80000000    ; 0019c: s_or_b32 s83, s3, 0x80000000
    dd 0xd0710001, 0x7c100000, 0x7c7c0c14    ; 001a4: tensor_load_to_lds s[20:23], s[12:19] th:TH_LOAD_NT
    dd 0x7e000000    ; 001b0: v_nop
    dd 0xbfcb000a    ; 001b4: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c100000, 0x7c7c0c50    ; 001b8: tensor_load_to_lds s[80:83], s[12:19] th:TH_LOAD_NT
    dd 0x7e000000    ; 001c4: v_nop
    dd 0xbf044846    ; 001c8: s_cmp_lt_i32 s70, s72
    dd 0x309d0484    ; 001cc: v_lshlrev_b32_e32 v78, 4, v130
    dd 0x983f80c1    ; 001d0: s_cselect_b32 s63, -1, 0
    dd 0x89384546    ; 001d4: s_min_i32 s56, s70, s69
    dd 0x8c0e8146    ; 001d8: s_or_b32 s14, s70, 1
    dd 0x96024438    ; 001dc: s_mul_i32 s2, s56, s68
    dd 0x8922450e    ; 001e0: s_min_i32 s34, s14, s69
    dd 0xbf108042    ; 001e4: s_cmp_eq_u64 s[66:67], 0
    dd 0x96034422    ; 001e8: s_mul_i32 s3, s34, s68
    dd 0x981480c1    ; 001ec: s_cselect_b32 s20, -1, 0
    dd 0x86399f38    ; 001f0: s_ashr_i32 s57, s56, 31
    dd 0x810f3a02    ; 001f4: s_add_co_i32 s15, s2, s58
    dd 0x8c1dff05, 0xfe000000    ; 001f8: s_or_b32 s29, s5, 0xfe000000
    dd 0x8c25ff07, 0xfe000000    ; 00200: s_or_b32 s37, s7, 0xfe000000
    dd 0x8c29ff09, 0xfe000000    ; 00208: s_or_b32 s41, s9, 0xfe000000
    dd 0x8cacfe0a, 0x00000000, 0xfe000000    ; 00210: s_or_b64 s[44:45], s[10:11], 0xfe00000000000000
    dd 0x86239f22    ; 0021c: s_ashr_i32 s35, s34, 31
    dd 0x81053a03    ; 00220: s_add_co_i32 s5, s3, s58
    dd 0xaa82ff38, 0x00005000    ; 00224: s_mul_u64 s[2:3], s[56:57], 0x5000
    dd 0xaa8cff22, 0x00005000    ; 0022c: s_mul_u64 s[12:13], s[34:35], 0x5000
    dd 0xbeb1001d    ; 00234: s_mov_b32 s49, s29
    dd 0xbeb4002c    ; 00238: s_mov_b32 s52, s44
    dd 0xbeb5002d    ; 0023c: s_mov_b32 s53, s45
    dd 0xa9823a02    ; 00240: s_add_nc_u64 s[2:3], s[2:3], s[58:59]
    dd 0xa9903a0c    ; 00244: s_add_nc_u64 s[16:17], s[12:13], s[58:59]
    dd 0x848c8102    ; 00248: s_lshl_b64 s[12:13], s[2:3], 1
    dd 0x84908110    ; 0024c: s_lshl_b64 s[16:17], s[16:17], 1
    dd 0xbf034846    ; 00250: s_cmp_ge_i32 s70, s72
    dd 0xd6460042, 0x0539020f    ; 00254: v_lshl_add_u32 v66, s15, 1, v78
    dd 0xa9820c18    ; 0025c: s_add_nc_u64 s[2:3], s[24:25], s[12:13]
    dd 0xd6460001, 0x05390205    ; 00260: v_lshl_add_u32 v1, s5, 1, v78
    dd 0xbf883f9f    ; 00268: s_wait_alu depctr_va_vdst(3)
    dd 0xbf850001    ; 0026c: s_clause 0x1
    dd 0xee05c002, 0x00010026, 0x00000082    ; 00270: global_load_b128 v[38:41], v130, s[2:3] scale_offset
    dd 0xee05c002, 0x0001002a, 0x00780082    ; 0027c: global_load_b128 v[42:45], v130, s[2:3] offset:30720 scale_offset
    dd 0xbf881f9f    ; 00288: s_wait_alu depctr_va_vdst(1)
    dd 0xc405c07c, 0x408c603e, 0x00000042    ; 0028c: buffer_load_b128 v[62:65], v66, s[48:51], null offen scope:SCOPE_SYS
    dd 0xc405c07c, 0x408c4832, 0x00000042    ; 00298: buffer_load_b128 v[50:53], v66, s[36:39], null offen scope:SCOPE_SYS
    dd 0xc405c07c, 0x408c502e, 0x00000042    ; 002a4: buffer_load_b128 v[46:49], v66, s[40:43], null offen scope:SCOPE_SYS
    dd 0xc405c07c, 0x408c680a, 0x00000042    ; 002b0: buffer_load_b128 v[10:13], v66, s[52:55], null offen scope:SCOPE_SYS
    dd 0xbf880f9f    ; 002bc: s_wait_alu depctr_va_vdst(0)
    dd 0xc405c07c, 0x408c6022, 0x00000001    ; 002c0: buffer_load_b128 v[34:37], v1, s[48:51], null offen scope:SCOPE_SYS
    dd 0xc405c07c, 0x408c4816, 0x00000001    ; 002cc: buffer_load_b128 v[22:25], v1, s[36:39], null offen scope:SCOPE_SYS
    dd 0xc405c07c, 0x408c5006, 0x00000001    ; 002d8: buffer_load_b128 v[6:9], v1, s[40:43], null offen scope:SCOPE_SYS
    dd 0xc405c07c, 0x408c6802, 0x00000001    ; 002e4: buffer_load_b128 v[2:5], v1, s[52:55], null offen scope:SCOPE_SYS
    dd 0xbf850001    ; 002f0: s_clause 0x1
    dd 0xee05c002, 0x0001003a, 0x00280082    ; 002f4: global_load_b128 v[58:61], v130, s[2:3] offset:10240 scale_offset
    dd 0xee05c002, 0x00010036, 0x00500082    ; 00300: global_load_b128 v[54:57], v130, s[2:3] offset:20480 scale_offset
    dd 0xbfc50000    ; 0030c: s_wait_xcnt 0x0
    dd 0xa9821018    ; 00310: s_add_nc_u64 s[2:3], s[24:25], s[16:17]
    dd 0xbf850003    ; 00314: s_clause 0x3
    dd 0xee05c002, 0x0001000e, 0x00000082    ; 00318: global_load_b128 v[14:17], v130, s[2:3] scale_offset
    dd 0xee05c002, 0x0001001a, 0x00280082    ; 00324: global_load_b128 v[26:29], v130, s[2:3] offset:10240 scale_offset
    dd 0xee05c002, 0x00010012, 0x00500082    ; 00330: global_load_b128 v[18:21], v130, s[2:3] offset:20480 scale_offset
    dd 0xee05c002, 0x0001001e, 0x00780082    ; 0033c: global_load_b128 v[30:33], v130, s[2:3] offset:30720 scale_offset
    dd 0xbfa2000f    ; 00348: s_cbranch_scc1 15
    dd 0xbfc0000c    ; 0034c: s_wait_loadcnt 0xc
    dd 0xcc084043, 0x1a02653e    ; 00350: v_pk_min_i16 v67, v62, v50
    dd 0xbfc0000a    ; 00358: s_wait_loadcnt 0xa
    dd 0xbf870091    ; 0035c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcc314043, 0x1c2a5d43    ; 00360: v_pk_min3_i16 v67, v67, v46, v10
    dd 0x7c7486ff, 0xffff8000    ; 00368: v_cmp_eq_u16_e32 vcc_lo, 0x8000, v67.l
    dd 0xbf870002    ; 00370: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd43a1002, 0x020286ff, 0xffff8000    ; 00374: v_cmp_eq_u16_e64 s2, 0x8000, v67.h op_sel:[0,1,0]
    dd 0x8c6a026a    ; 00380: s_or_b32 vcc_lo, vcc_lo, s2
    dd 0xbfa41c72    ; 00384: s_cbranch_vccnz 7282
    dd 0xf4102080, 0xf8000080    ; 00388: s_load_b64 s[2:3], s[0:1], 0x80 nv
    dd 0x7e9e0280    ; 00390: v_mov_b32_e32 v79, 0
    dd 0x8b057e3f    ; 00394: s_and_b32 s5, s63, exec_lo
    dd 0xbfa1001d    ; 00398: s_cbranch_scc0 29
    dd 0xbe9c0004    ; 0039c: s_mov_b32 s28, s4
    dd 0xbea40006    ; 003a0: s_mov_b32 s36, s6
    dd 0xbea6001e    ; 003a4: s_mov_b32 s38, s30
    dd 0xbea7001f    ; 003a8: s_mov_b32 s39, s31
    dd 0xbea80008    ; 003ac: s_mov_b32 s40, s8
    dd 0xbeaa001e    ; 003b0: s_mov_b32 s42, s30
    dd 0xbeab001f    ; 003b4: s_mov_b32 s43, s31
    dd 0xbeb000ff, 0x80008000    ; 003b8: s_mov_b32 s48, 0x80008000
    dd 0xbf8704b9    ; 003c0: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xbeb10030    ; 003c4: s_mov_b32 s49, s48
    dd 0xbeb20030    ; 003c8: s_mov_b32 s50, s48
    dd 0xbeb30030    ; 003cc: s_mov_b32 s51, s48
    dd 0x7e8c3a32    ; 003d0: v_mov_b64_e32 v[70:71], s[50:51]
    dd 0xbf88ff83    ; 003d4: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e883a30    ; 003d8: v_mov_b64_e32 v[68:69], s[48:49]
    dd 0xbf880f9f    ; 003dc: s_wait_alu depctr_va_vdst(0)
    dd 0xc407407c, 0x408c3844, 0x00000042    ; 003e0: buffer_store_b128 v[68:71], v66, s[28:31], null offen scope:SCOPE_SYS
    dd 0xc407407c, 0x408c4844, 0x00000042    ; 003ec: buffer_store_b128 v[68:71], v66, s[36:39], null offen scope:SCOPE_SYS
    dd 0xc407407c, 0x408c5044, 0x00000042    ; 003f8: buffer_store_b128 v[68:71], v66, s[40:43], null offen scope:SCOPE_SYS
    dd 0xc407407c, 0x408c5844, 0x00000042    ; 00404: buffer_store_b128 v[68:71], v66, s[44:47], null offen scope:SCOPE_SYS
    dd 0xbfc0000d    ; 00410: s_wait_loadcnt 0xd
    dd 0xcc3d1062, 0x1a01e53e    ; 00414: v_fma_mix_f32_bf16 v98, v62, 1.0, 0 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d183e, 0x1a01e53e    ; 0041c: v_fma_mix_f32_bf16 v62, v62, 1.0, 0 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xbfc00005    ; 00424: s_wait_loadcnt 0x5
    dd 0xbf88ff83    ; 00428: s_wait_alu depctr_vm_vsrc(0)
    dd 0x30867490    ; 0042c: v_lshlrev_b32_e32 v67, 16, v58
    dd 0xbfc50000    ; 00430: s_wait_xcnt 0x0
    dd 0x30844c90    ; 00434: v_lshlrev_b32_e32 v66, 16, v38
    dd 0x308e5490    ; 00438: v_lshlrev_b32_e32 v71, 16, v42
    dd 0xbfc00004    ; 0043c: s_wait_loadcnt 0x4
    dd 0x308c6c90    ; 00440: v_lshlrev_b32_e32 v70, 16, v54
    dd 0x368a74ff, 0xffff0000    ; 00444: v_and_b32_e32 v69, 0xffff0000, v58
    dd 0x36884cff, 0xffff0000    ; 0044c: v_and_b32_e32 v68, 0xffff0000, v38
    dd 0x369254ff, 0xffff0000    ; 00454: v_and_b32_e32 v73, 0xffff0000, v42
    dd 0x36906cff, 0xffff0000    ; 0045c: v_and_b32_e32 v72, 0xffff0000, v54
    dd 0xcc3d1026, 0x1a01e53f    ; 00464: v_fma_mix_f32_bf16 v38, v63, 1.0, 0 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d182a, 0x1a01e53f    ; 0046c: v_fma_mix_f32_bf16 v42, v63, 1.0, 0 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0x30967690    ; 00474: v_lshlrev_b32_e32 v75, 16, v59
    dd 0x30944e90    ; 00478: v_lshlrev_b32_e32 v74, 16, v39
    dd 0x30a25690    ; 0047c: v_lshlrev_b32_e32 v81, 16, v43
    dd 0x30a06e90    ; 00480: v_lshlrev_b32_e32 v80, 16, v55
    dd 0x369a76ff, 0xffff0000    ; 00484: v_and_b32_e32 v77, 0xffff0000, v59
    dd 0x36984eff, 0xffff0000    ; 0048c: v_and_b32_e32 v76, 0xffff0000, v39
    dd 0x36a656ff, 0xffff0000    ; 00494: v_and_b32_e32 v83, 0xffff0000, v43
    dd 0x36a46eff, 0xffff0000    ; 0049c: v_and_b32_e32 v82, 0xffff0000, v55
    dd 0xcc3d1027, 0x1a01e540    ; 004a4: v_fma_mix_f32_bf16 v39, v64, 1.0, 0 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d182b, 0x1a01e540    ; 004ac: v_fma_mix_f32_bf16 v43, v64, 1.0, 0 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0x30aa7890    ; 004b4: v_lshlrev_b32_e32 v85, 16, v60
    dd 0x30a85090    ; 004b8: v_lshlrev_b32_e32 v84, 16, v40
    dd 0x30b25890    ; 004bc: v_lshlrev_b32_e32 v89, 16, v44
    dd 0x30b07090    ; 004c0: v_lshlrev_b32_e32 v88, 16, v56
    dd 0x36ae78ff, 0xffff0000    ; 004c4: v_and_b32_e32 v87, 0xffff0000, v60
    dd 0x36ac50ff, 0xffff0000    ; 004cc: v_and_b32_e32 v86, 0xffff0000, v40
    dd 0x36b658ff, 0xffff0000    ; 004d4: v_and_b32_e32 v91, 0xffff0000, v44
    dd 0x36b470ff, 0xffff0000    ; 004dc: v_and_b32_e32 v90, 0xffff0000, v56
    dd 0xcc3d1028, 0x1a01e541    ; 004e4: v_fma_mix_f32_bf16 v40, v65, 1.0, 0 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d182c, 0x1a01e541    ; 004ec: v_fma_mix_f32_bf16 v44, v65, 1.0, 0 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0x30827a90    ; 004f4: v_lshlrev_b32_e32 v65, 16, v61
    dd 0x30805290    ; 004f8: v_lshlrev_b32_e32 v64, 16, v41
    dd 0x30be5a90    ; 004fc: v_lshlrev_b32_e32 v95, 16, v45
    dd 0x30bc7290    ; 00500: v_lshlrev_b32_e32 v94, 16, v57
    dd 0x36ba7aff, 0xffff0000    ; 00504: v_and_b32_e32 v93, 0xffff0000, v61
    dd 0x36b852ff, 0xffff0000    ; 0050c: v_and_b32_e32 v92, 0xffff0000, v41
    dd 0x36c25aff, 0xffff0000    ; 00514: v_and_b32_e32 v97, 0xffff0000, v45
    dd 0x36c072ff, 0xffff0000    ; 0051c: v_and_b32_e32 v96, 0xffff0000, v57
    dd 0xcc3d1029, 0x1d89e532    ; 00524: v_fma_mix_f32_bf16 v41, v50, 1.0, v98 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d182d, 0x1cf9e532    ; 0052c: v_fma_mix_f32_bf16 v45, v50, 1.0, v62 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1026, 0x1c99e533    ; 00534: v_fma_mix_f32_bf16 v38, v51, 1.0, v38 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d182a, 0x1ca9e533    ; 0053c: v_fma_mix_f32_bf16 v42, v51, 1.0, v42 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1027, 0x1c9de534    ; 00544: v_fma_mix_f32_bf16 v39, v52, 1.0, v39 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d182b, 0x1cade534    ; 0054c: v_fma_mix_f32_bf16 v43, v52, 1.0, v43 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1028, 0x1ca1e535    ; 00554: v_fma_mix_f32_bf16 v40, v53, 1.0, v40 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d182c, 0x1cb1e535    ; 0055c: v_fma_mix_f32_bf16 v44, v53, 1.0, v44 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1029, 0x1ca5e52e    ; 00564: v_fma_mix_f32_bf16 v41, v46, 1.0, v41 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d182d, 0x1cb5e52e    ; 0056c: v_fma_mix_f32_bf16 v45, v46, 1.0, v45 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1026, 0x1c99e52f    ; 00574: v_fma_mix_f32_bf16 v38, v47, 1.0, v38 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d182a, 0x1ca9e52f    ; 0057c: v_fma_mix_f32_bf16 v42, v47, 1.0, v42 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1027, 0x1c9de530    ; 00584: v_fma_mix_f32_bf16 v39, v48, 1.0, v39 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d182b, 0x1cade530    ; 0058c: v_fma_mix_f32_bf16 v43, v48, 1.0, v43 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1028, 0x1ca1e531    ; 00594: v_fma_mix_f32_bf16 v40, v49, 1.0, v40 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d182c, 0x1cb1e531    ; 0059c: v_fma_mix_f32_bf16 v44, v49, 1.0, v44 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1029, 0x1ca5e50a    ; 005a4: v_fma_mix_f32_bf16 v41, v10, 1.0, v41 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d180a, 0x1cb5e50a    ; 005ac: v_fma_mix_f32_bf16 v10, v10, 1.0, v45 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1026, 0x1c99e50b    ; 005b4: v_fma_mix_f32_bf16 v38, v11, 1.0, v38 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d180b, 0x1ca9e50b    ; 005bc: v_fma_mix_f32_bf16 v11, v11, 1.0, v42 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1027, 0x1c9de50c    ; 005c4: v_fma_mix_f32_bf16 v39, v12, 1.0, v39 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d180c, 0x1cade50c    ; 005cc: v_fma_mix_f32_bf16 v12, v12, 1.0, v43 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1028, 0x1ca1e50d    ; 005d4: v_fma_mix_f32_bf16 v40, v13, 1.0, v40 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d180d, 0x1cb1e50d    ; 005dc: v_fma_mix_f32_bf16 v13, v13, 1.0, v44 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xd76d002a, 0x02021529    ; 005e4: v_cvt_pk_bf16_f32 v42, v41, v10
    dd 0xd76d002b, 0x02021726    ; 005ec: v_cvt_pk_bf16_f32 v43, v38, v11
    dd 0xd76d002c, 0x02021927    ; 005f4: v_cvt_pk_bf16_f32 v44, v39, v12
    dd 0x842e8921    ; 005fc: s_lshl_b32 s46, s33, 9
    dd 0xd76d002d, 0x02021b28    ; 00600: v_cvt_pk_bf16_f32 v45, v40, v13
    dd 0xbeaf0080    ; 00608: s_mov_b32 s47, 0
    dd 0xaa92ff38, 0x00000060    ; 0060c: s_mul_u64 s[18:19], s[56:57], 0x60
    dd 0xaaacff38, 0x00002800    ; 00614: s_mul_u64 s[44:45], s[56:57], 0x2800
    dd 0x8b057e3f    ; 0061c: s_and_b32 s5, s63, exec_lo
    dd 0xbfc70000    ; 00620: s_wait_kmcnt 0x0
    dd 0xa9962e02    ; 00624: s_add_nc_u64 s[22:23], s[2:3], s[46:47]
    dd 0xa9821240    ; 00628: s_add_nc_u64 s[2:3], s[64:65], s[18:19]
    dd 0xbf880f9f    ; 0062c: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850005    ; 00630: s_clause 0x5
    dd 0xee05c002, 0x0000000a, 0x0000004f    ; 00634: global_load_b128 v[10:13], v79, s[2:3]
    dd 0xee05c002, 0x00000026, 0x0000104f    ; 00640: global_load_b128 v[38:41], v79, s[2:3] offset:16
    dd 0xee05c002, 0x00000030, 0x0000304f    ; 0064c: global_load_b128 v[48:51], v79, s[2:3] offset:48
    dd 0xee05c002, 0x00000038, 0x0000204f    ; 00658: global_load_b128 v[56:59], v79, s[2:3] offset:32
    dd 0xee05c002, 0x00000034, 0x0000504f    ; 00664: global_load_b128 v[52:55], v79, s[2:3] offset:80
    dd 0xee05c002, 0x0000003c, 0x0000404f    ; 00670: global_load_b128 v[60:63], v79, s[2:3] offset:64
    dd 0xbfc00004    ; 0067c: s_wait_loadcnt 0x4
    dd 0xcc3d0083, 0x8a024d2a    ; 00680: v_fma_mix_f32_bf16 v131, v42, v38, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d0896, 0x8a024d2a    ; 00688: v_fma_mix_f32_bf16 v150, v42, v38, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d0097, 0x8a024f2a    ; 00690: v_fma_mix_f32_bf16 v151, v42, v39, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d0898, 0x8a024f2a    ; 00698: v_fma_mix_f32_bf16 v152, v42, v39, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d0099, 0x8a02512a    ; 006a0: v_fma_mix_f32_bf16 v153, v42, v40, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d089a, 0x8a02512a    ; 006a8: v_fma_mix_f32_bf16 v154, v42, v40, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d009b, 0x8a02532a    ; 006b0: v_fma_mix_f32_bf16 v155, v42, v41, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d089c, 0x8a02532a    ; 006b8: v_fma_mix_f32_bf16 v156, v42, v41, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d009d, 0x8a024d2b    ; 006c0: v_fma_mix_f32_bf16 v157, v43, v38, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d089e, 0x8a024d2b    ; 006c8: v_fma_mix_f32_bf16 v158, v43, v38, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d009f, 0x8a024f2b    ; 006d0: v_fma_mix_f32_bf16 v159, v43, v39, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d08a0, 0x8a024f2b    ; 006d8: v_fma_mix_f32_bf16 v160, v43, v39, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d00a1, 0x8a02512b    ; 006e0: v_fma_mix_f32_bf16 v161, v43, v40, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d08a2, 0x8a02512b    ; 006e8: v_fma_mix_f32_bf16 v162, v43, v40, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d00a3, 0x8a02532b    ; 006f0: v_fma_mix_f32_bf16 v163, v43, v41, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d08a4, 0x8a02532b    ; 006f8: v_fma_mix_f32_bf16 v164, v43, v41, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d00a5, 0x8a024d2c    ; 00700: v_fma_mix_f32_bf16 v165, v44, v38, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d08a6, 0x8a024d2c    ; 00708: v_fma_mix_f32_bf16 v166, v44, v38, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d00a7, 0x8a024f2c    ; 00710: v_fma_mix_f32_bf16 v167, v44, v39, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d08a8, 0x8a024f2c    ; 00718: v_fma_mix_f32_bf16 v168, v44, v39, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d00a9, 0x8a02512c    ; 00720: v_fma_mix_f32_bf16 v169, v44, v40, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d08aa, 0x8a02512c    ; 00728: v_fma_mix_f32_bf16 v170, v44, v40, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d00ab, 0x8a02532c    ; 00730: v_fma_mix_f32_bf16 v171, v44, v41, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d08ac, 0x8a02532c    ; 00738: v_fma_mix_f32_bf16 v172, v44, v41, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d00ad, 0x8a024d2d    ; 00740: v_fma_mix_f32_bf16 v173, v45, v38, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d08ae, 0x8a024d2d    ; 00748: v_fma_mix_f32_bf16 v174, v45, v38, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d00af, 0x8a024f2d    ; 00750: v_fma_mix_f32_bf16 v175, v45, v39, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d08b0, 0x8a024f2d    ; 00758: v_fma_mix_f32_bf16 v176, v45, v39, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d00b1, 0x8a02512d    ; 00760: v_fma_mix_f32_bf16 v177, v45, v40, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d08b2, 0x8a02512d    ; 00768: v_fma_mix_f32_bf16 v178, v45, v40, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d00b3, 0x8a02532d    ; 00770: v_fma_mix_f32_bf16 v179, v45, v41, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d08b4, 0x8a02532d    ; 00778: v_fma_mix_f32_bf16 v180, v45, v41, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xbfc00000    ; 00780: s_wait_loadcnt 0x0
    dd 0xca10013c, 0x26260134    ; 00784: v_dual_mov_b32 v38, v60 :: v_dual_mov_b32 v39, v52
    dd 0xca100138, 0x28280130    ; 0078c: v_dual_mov_b32 v40, v56 :: v_dual_mov_b32 v41, v48
    dd 0xcf20813d, 0x00000139, 0x30000034    ; 00794: v_dual_mov_b32 v52, v61 :: v_dual_mov_b32 v48, v57
    dd 0xbf870223    ; 007a0: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0xcc28402a, 0x1a028d26    ; 007a4: v_pk_mul_f32 v[42:43], v[38:39], v[70:71]
    dd 0xcc28402c, 0x1a029126    ; 007ac: v_pk_mul_f32 v[44:45], v[38:39], v[72:73]
    dd 0xcc28402e, 0x1a028528    ; 007b4: v_pk_mul_f32 v[46:47], v[40:41], v[66:67]
    dd 0xbf870004    ; 007bc: s_delay_alu instid0(VALU_DEP_4)
    dd 0xcc284038, 0x1a028d34    ; 007c0: v_pk_mul_f32 v[56:57], v[52:53], v[70:71]
    dd 0xcc28403c, 0x1a028530    ; 007c8: v_pk_mul_f32 v[60:61], v[48:49], v[66:67]
    dd 0xcc284062, 0x1a028928    ; 007d0: v_pk_mul_f32 v[98:99], v[40:41], v[68:69]
    dd 0xcc284064, 0x1a029134    ; 007d8: v_pk_mul_f32 v[100:101], v[52:53], v[72:73]
    dd 0xcc284066, 0x1a028930    ; 007e0: v_pk_mul_f32 v[102:103], v[48:49], v[68:69]
    dd 0xcc284068, 0x1a02a126    ; 007e8: v_pk_mul_f32 v[104:105], v[38:39], v[80:81]
    dd 0xcc28406a, 0x1a029528    ; 007f0: v_pk_mul_f32 v[106:107], v[40:41], v[74:75]
    dd 0xcc28406c, 0x1a02a134    ; 007f8: v_pk_mul_f32 v[108:109], v[52:53], v[80:81]
    dd 0xcc28406e, 0x1a029530    ; 00800: v_pk_mul_f32 v[110:111], v[48:49], v[74:75]
    dd 0xcc284070, 0x1a02a526    ; 00808: v_pk_mul_f32 v[112:113], v[38:39], v[82:83]
    dd 0xcc284072, 0x1a029928    ; 00810: v_pk_mul_f32 v[114:115], v[40:41], v[76:77]
    dd 0xcc284074, 0x1a02a534    ; 00818: v_pk_mul_f32 v[116:117], v[52:53], v[82:83]
    dd 0xcc284076, 0x1a029930    ; 00820: v_pk_mul_f32 v[118:119], v[48:49], v[76:77]
    dd 0xcc284078, 0x1a02b126    ; 00828: v_pk_mul_f32 v[120:121], v[38:39], v[88:89]
    dd 0xcc28407a, 0x1a02a928    ; 00830: v_pk_mul_f32 v[122:123], v[40:41], v[84:85]
    dd 0xcc28407c, 0x1a02b134    ; 00838: v_pk_mul_f32 v[124:125], v[52:53], v[88:89]
    dd 0xcc28407e, 0x1a02a930    ; 00840: v_pk_mul_f32 v[126:127], v[48:49], v[84:85]
    dd 0xcc284080, 0x1a02b526    ; 00848: v_pk_mul_f32 v[128:129], v[38:39], v[90:91]
    dd 0xcc284084, 0x1a02ad28    ; 00850: v_pk_mul_f32 v[132:133], v[40:41], v[86:87]
    dd 0xcc284086, 0x1a02b534    ; 00858: v_pk_mul_f32 v[134:135], v[52:53], v[90:91]
    dd 0xcc284088, 0x1a02ad30    ; 00860: v_pk_mul_f32 v[136:137], v[48:49], v[86:87]
    dd 0xcc28408a, 0x1a02bd26    ; 00868: v_pk_mul_f32 v[138:139], v[38:39], v[94:95]
    dd 0xcc28408c, 0x1a028128    ; 00870: v_pk_mul_f32 v[140:141], v[40:41], v[64:65]
    dd 0xcc28408e, 0x1a02bd34    ; 00878: v_pk_mul_f32 v[142:143], v[52:53], v[94:95]
    dd 0xcc284090, 0x1a028130    ; 00880: v_pk_mul_f32 v[144:145], v[48:49], v[64:65]
    dd 0xcc284092, 0x1a02c126    ; 00888: v_pk_mul_f32 v[146:147], v[38:39], v[96:97]
    dd 0xcc284094, 0x1a02b928    ; 00890: v_pk_mul_f32 v[148:149], v[40:41], v[92:93]
    dd 0xcc284034, 0x1a02c134    ; 00898: v_pk_mul_f32 v[52:53], v[52:53], v[96:97]
    dd 0xcc284030, 0x1a02b930    ; 008a0: v_pk_mul_f32 v[48:49], v[48:49], v[92:93]
    dd 0xc9085f2e, 0x26267b3c    ; 008a8: v_dual_add_f32 v38, v46, v47 :: v_dual_add_f32 v39, v60, v61
    dd 0x0650c762    ; 008b0: v_add_f32_e32 v40, v98, v99
    dd 0x0652cf66    ; 008b4: v_add_f32_e32 v41, v102, v103
    dd 0x065cd76a    ; 008b8: v_add_f32_e32 v46, v106, v107
    dd 0xbf870214    ; 008bc: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xc9085526, 0x26267127    ; 008c0: v_dual_add_f32 v38, v38, v42 :: v_dual_add_f32 v39, v39, v56
    dd 0x06505928    ; 008c8: v_add_f32_e32 v40, v40, v44
    dd 0xbf870214    ; 008cc: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x0652c929    ; 008d0: v_add_f32_e32 v41, v41, v100
    dd 0x0654d12e    ; 008d4: v_add_f32_e32 v42, v46, v104
    dd 0xbf870214    ; 008d8: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xc9085726, 0x26267327    ; 008dc: v_dual_add_f32 v38, v38, v43 :: v_dual_add_f32 v39, v39, v57
    dd 0x06505b28    ; 008e4: v_add_f32_e32 v40, v40, v45
    dd 0xbf870214    ; 008e8: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x0652cb29    ; 008ec: v_add_f32_e32 v41, v41, v101
    dd 0x0654d32a    ; 008f0: v_add_f32_e32 v42, v42, v105
    dd 0xbf870214    ; 008f4: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x064d0726    ; 008f8: v_add_f32_e32 v38, v38, v131
    dd 0xc9092f27, 0x27292d28    ; 008fc: v_dual_add_f32 v39, v39, v151 :: v_dual_add_f32 v40, v40, v150
    dd 0xbf870233    ; 00904: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(VALU_DEP_4)
    dd 0xcf104129, 0x0098012a, 0x2b009d29    ; 00908: v_dual_add_f32 v41, v41, v152 :: v_dual_add_f32 v43, v42, v157
    dd 0x0658df6e    ; 00914: v_add_f32_e32 v44, v110, v111
    dd 0x065ae772    ; 00918: v_add_f32_e32 v45, v114, v115
    dd 0xd76d0026, 0x02025126    ; 0091c: v_cvt_pk_bf16_f32 v38, v38, v40
    dd 0xbf870214    ; 00924: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd76d002a, 0x02025327    ; 00928: v_cvt_pk_bf16_f32 v42, v39, v41
    dd 0xc908ef76, 0x2728d92c    ; 00930: v_dual_add_f32 v39, v118, v119 :: v_dual_add_f32 v40, v44, v108
    dd 0xbfc50000    ; 00938: s_wait_xcnt 0x0
    dd 0xbe8200ff, 0xffff0000    ; 0093c: s_mov_b32 s2, 0xffff0000
    dd 0xbf8704a9    ; 00944: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf11212d, 0x00700002, 0x3c402629    ; 00948: v_dual_add_f32 v41, v45, v112 :: v_dual_bitop2_b32 v60, s2, v38 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 00954: s_mov_b32 s2, 0xffff0000
    dd 0xcf452090, 0x002a0002, 0x3d402a39    ; 0095c: v_dual_lshlrev_b32 v57, 16, v42 :: v_dual_bitop2_b32 v61, s2, v42 bitop3:0x40
    dd 0xcf444090, 0x00260128, 0x2e006d38    ; 00968: v_dual_lshlrev_b32 v56, 16, v38 :: v_dual_add_f32 v46, v40, v109
    dd 0xbf870193    ; 00974: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x065ee329    ; 00978: v_add_f32_e32 v47, v41, v113
    dd 0xcc284028, 0x1a02790a    ; 0097c: v_pk_mul_f32 v[40:41], v[10:11], v[60:61]
    dd 0x064ee927    ; 00984: v_add_f32_e32 v39, v39, v116
    dd 0xbf870214    ; 00988: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xcc28402c, 0x1a02710a    ; 0098c: v_pk_mul_f32 v[44:45], v[10:11], v[56:57]
    dd 0xc9093f2e, 0x2e2f3d2f    ; 00994: v_dual_add_f32 v46, v46, v159 :: v_dual_add_f32 v47, v47, v158
    dd 0xbf870214    ; 0099c: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x07065328    ; 009a0: v_add_f32_e32 v131, v40, v41
    dd 0x0650eb27    ; 009a4: v_add_f32_e32 v40, v39, v117
    dd 0xbf870214    ; 009a8: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xc9085b2c, 0x9628f77a    ; 009ac: v_dual_add_f32 v150, v44, v45 :: v_dual_add_f32 v41, v122, v123
    dd 0xd76d0027, 0x02025f2b    ; 009b4: v_cvt_pk_bf16_f32 v39, v43, v47
    dd 0xbf870193    ; 009bc: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf10417e, 0x007f0128, 0x2800a02c    ; 009c0: v_dual_add_f32 v44, v126, v127 :: v_dual_add_f32 v40, v40, v160
    dd 0xcf104184, 0x00850129, 0x2900782d    ; 009cc: v_dual_add_f32 v45, v132, v133 :: v_dual_add_f32 v41, v41, v120
    dd 0xbe8200ff, 0xffff0000    ; 009d8: s_mov_b32 s2, 0xffff0000
    dd 0xbf870483    ; 009e0: s_delay_alu instid0(VALU_DEP_3) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x00270002, 0x64402762    ; 009e4: v_dual_lshlrev_b32 v98, 16, v39 :: v_dual_bitop2_b32 v100, s2, v39 bitop3:0x40
    dd 0xbf870193    ; 009f0: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd76d002b, 0x0202512e    ; 009f4: v_cvt_pk_bf16_f32 v43, v46, v40
    dd 0xc908f92c, 0x2828f329    ; 009fc: v_dual_add_f32 v40, v44, v124 :: v_dual_add_f32 v41, v41, v121
    dd 0xcf10412d, 0x00800188, 0x2e00892c    ; 00a04: v_dual_add_f32 v44, v45, v128 :: v_dual_add_f32 v46, v136, v137
    dd 0xbf870193    ; 00a10: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x36ca56ff, 0xffff0000    ; 00a14: v_and_b32_e32 v101, 0xffff0000, v43
    dd 0xcf444090, 0x002b0129, 0x2f00a563    ; 00a1c: v_dual_lshlrev_b32 v99, 16, v43 :: v_dual_add_f32 v47, v41, v165
    dd 0xbf870214    ; 00a28: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x06ccfb28    ; 00a2c: v_add_f32_e32 v102, v40, v125
    dd 0x06cf032c    ; 00a30: v_add_f32_e32 v103, v44, v129
    dd 0xbf870214    ; 00a34: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xcc284028, 0x1a02c90a    ; 00a38: v_pk_mul_f32 v[40:41], v[10:11], v[100:101]
    dd 0xcc28402c, 0x1a02c50a    ; 00a40: v_pk_mul_f32 v[44:45], v[10:11], v[98:99]
    dd 0x065d0d2e    ; 00a48: v_add_f32_e32 v46, v46, v134
    dd 0xbf870214    ; 00a4c: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xc9094f66, 0x69674d67    ; 00a50: v_dual_add_f32 v105, v102, v167 :: v_dual_add_f32 v102, v103, v166
    dd 0x072e5328    ; 00a58: v_add_f32_e32 v151, v40, v41
    dd 0xbf870223    ; 00a5c: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0xc9085b2c, 0x98290f2e    ; 00a60: v_dual_add_f32 v152, v44, v45 :: v_dual_add_f32 v41, v46, v135
    dd 0x06591b8c    ; 00a68: v_add_f32_e32 v44, v140, v141
    dd 0xd76d0028, 0x0202cd2f    ; 00a6c: v_cvt_pk_bf16_f32 v40, v47, v102
    dd 0x065b2390    ; 00a74: v_add_f32_e32 v45, v144, v145
    dd 0xbf870004    ; 00a78: s_delay_alu instid0(VALU_DEP_4)
    dd 0xc9092b94, 0x2e295129    ; 00a7c: v_dual_add_f32 v46, v148, v149 :: v_dual_add_f32 v41, v41, v168
    dd 0xbe8200ff, 0xffff0000    ; 00a84: s_mov_b32 s2, 0xffff0000
    dd 0xbf870483    ; 00a8c: s_delay_alu instid0(VALU_DEP_3) | instid1(SALU_CYCLE_1)
    dd 0xcf11212c, 0x008a0002, 0x6840282f    ; 00a90: v_dual_add_f32 v47, v44, v138 :: v_dual_bitop2_b32 v104, s2, v40 bitop3:0x40
    dd 0xbf870193    ; 00a9c: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xc9231d2d, 0x2d665090    ; 00aa0: v_dual_add_f32 v45, v45, v142 :: v_dual_lshlrev_b32 v102, 16, v40
    dd 0xd76d002c, 0x02025369    ; 00aa8: v_cvt_pk_bf16_f32 v44, v105, v41
    dd 0xbf870193    ; 00ab0: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xc909172f, 0x292f252e    ; 00ab4: v_dual_add_f32 v41, v47, v139 :: v_dual_add_f32 v46, v46, v146
    dd 0xc9086330, 0x6a2d1f2d    ; 00abc: v_dual_add_f32 v106, v48, v49 :: v_dual_add_f32 v45, v45, v143
    dd 0xbe8200ff, 0xffff0000    ; 00ac4: s_mov_b32 s2, 0xffff0000
    dd 0xbf870483    ; 00acc: s_delay_alu instid0(VALU_DEP_3) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x002c0002, 0x69402c67    ; 00ad0: v_dual_lshlrev_b32 v103, 16, v44 :: v_dual_bitop2_b32 v105, s2, v44 bitop3:0x40
    dd 0xbf870193    ; 00adc: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf104129, 0x00ad012e, 0x6b009329    ; 00ae0: v_dual_add_f32 v41, v41, v173 :: v_dual_add_f32 v107, v46, v147
    dd 0x065b5f2d    ; 00aec: v_add_f32_e32 v45, v45, v175
    dd 0xbf870213    ; 00af0: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xcc28402e, 0x1a02d10a    ; 00af4: v_pk_mul_f32 v[46:47], v[10:11], v[104:105]
    dd 0xcc284030, 0x1a02cd0a    ; 00afc: v_pk_mul_f32 v[48:49], v[10:11], v[102:103]
    dd 0xbf8701a4    ; 00b04: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xc908696a, 0x6a6b5d6b    ; 00b08: v_dual_add_f32 v106, v106, v52 :: v_dual_add_f32 v107, v107, v174
    dd 0x7e68033e    ; 00b10: v_mov_b32_e32 v52, v62
    dd 0xc9085f2e, 0x8a8a6330    ; 00b14: v_dual_add_f32 v138, v46, v47 :: v_dual_add_f32 v139, v48, v49
    dd 0xbf870213    ; 00b1c: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x06606b6a    ; 00b20: v_add_f32_e32 v48, v106, v53
    dd 0xd76d0029, 0x0202d729    ; 00b24: v_cvt_pk_bf16_f32 v41, v41, v107
    dd 0xca100136, 0x352e013a    ; 00b2c: v_dual_mov_b32 v53, v54 :: v_dual_mov_b32 v46, v58
    dd 0xbf870193    ; 00b34: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xca080132, 0x2f336130    ; 00b38: v_dual_mov_b32 v47, v50 :: v_dual_add_f32 v50, v48, v176
    dd 0x36d452ff, 0xffff0000    ; 00b40: v_and_b32_e32 v106, 0xffff0000, v41
    dd 0xbf870223    ; 00b48: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0xcc284030, 0x1a028d34    ; 00b4c: v_pk_mul_f32 v[48:49], v[52:53], v[70:71]
    dd 0xcc28406c, 0x1a029134    ; 00b54: v_pk_mul_f32 v[108:109], v[52:53], v[72:73]
    dd 0xcc28406e, 0x1a02852e    ; 00b5c: v_pk_mul_f32 v[110:111], v[46:47], v[66:67]
    dd 0xcc284070, 0x1a02892e    ; 00b64: v_pk_mul_f32 v[112:113], v[46:47], v[68:69]
    dd 0xcc284072, 0x1a02a134    ; 00b6c: v_pk_mul_f32 v[114:115], v[52:53], v[80:81]
    dd 0xcc284074, 0x1a02952e    ; 00b74: v_pk_mul_f32 v[116:117], v[46:47], v[74:75]
    dd 0xcc284076, 0x1a02a534    ; 00b7c: v_pk_mul_f32 v[118:119], v[52:53], v[82:83]
    dd 0xcc284078, 0x1a02992e    ; 00b84: v_pk_mul_f32 v[120:121], v[46:47], v[76:77]
    dd 0xcc28407a, 0x1a02b134    ; 00b8c: v_pk_mul_f32 v[122:123], v[52:53], v[88:89]
    dd 0xcc28407c, 0x1a02a92e    ; 00b94: v_pk_mul_f32 v[124:125], v[46:47], v[84:85]
    dd 0xcc28407e, 0x1a02b534    ; 00b9c: v_pk_mul_f32 v[126:127], v[52:53], v[90:91]
    dd 0xcc284080, 0x1a02ad2e    ; 00ba4: v_pk_mul_f32 v[128:129], v[46:47], v[86:87]
    dd 0xcc284084, 0x1a02bd34    ; 00bac: v_pk_mul_f32 v[132:133], v[52:53], v[94:95]
    dd 0xcc284086, 0x1a02812e    ; 00bb4: v_pk_mul_f32 v[134:135], v[46:47], v[64:65]
    dd 0xcc284034, 0x1a02c134    ; 00bbc: v_pk_mul_f32 v[52:53], v[52:53], v[96:97]
    dd 0xcc284088, 0x1a02b92e    ; 00bc4: v_pk_mul_f32 v[136:137], v[46:47], v[92:93]
    dd 0xc908df6e, 0x2e2ee370    ; 00bcc: v_dual_add_f32 v46, v110, v111 :: v_dual_add_f32 v47, v112, v113
    dd 0x066ceb74    ; 00bd4: v_add_f32_e32 v54, v116, v117
    dd 0x0674f378    ; 00bd8: v_add_f32_e32 v58, v120, v121
    dd 0xbf870193    ; 00bdc: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf10417c, 0x007d012e, 0x2e00303e    ; 00be0: v_dual_add_f32 v62, v124, v125 :: v_dual_add_f32 v46, v46, v48
    dd 0xc908d92f, 0x2f30e536    ; 00bec: v_dual_add_f32 v47, v47, v108 :: v_dual_add_f32 v48, v54, v114
    dd 0xbf870193    ; 00bf4: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x066ced3a    ; 00bf8: v_add_f32_e32 v54, v58, v118
    dd 0x0674f53e    ; 00bfc: v_add_f32_e32 v58, v62, v122
    dd 0xbf870214    ; 00c00: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x065c632e    ; 00c04: v_add_f32_e32 v46, v46, v49
    dd 0xc908db2f, 0x2f30e730    ; 00c08: v_dual_add_f32 v47, v47, v109 :: v_dual_add_f32 v48, v48, v115
    dd 0xbf870214    ; 00c10: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x0662ef36    ; 00c14: v_add_f32_e32 v49, v54, v119
    dd 0x066cf73a    ; 00c18: v_add_f32_e32 v54, v58, v123
    dd 0xbf870193    ; 00c1c: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xc909332e, 0x2e2f352f    ; 00c20: v_dual_add_f32 v46, v46, v153 :: v_dual_add_f32 v47, v47, v154
    dd 0xc9094330, 0x30314531    ; 00c28: v_dual_add_f32 v48, v48, v161 :: v_dual_add_f32 v49, v49, v162
    dd 0xbf870223    ; 00c30: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0x066d5336    ; 00c34: v_add_f32_e32 v54, v54, v169
    dd 0x06750380    ; 00c38: v_add_f32_e32 v58, v128, v129
    dd 0xd76d002e, 0x02025f2e    ; 00c3c: v_cvt_pk_bf16_f32 v46, v46, v47
    dd 0x06d70f86    ; 00c44: v_add_f32_e32 v107, v134, v135
    dd 0xd76d002f, 0x02026330    ; 00c48: v_cvt_pk_bf16_f32 v47, v48, v49
    dd 0xd76d002d, 0x0202652d    ; 00c50: v_cvt_pk_bf16_f32 v45, v45, v50
    dd 0x0660fd3a    ; 00c58: v_add_f32_e32 v48, v58, v126
    dd 0xbe8200ff, 0xffff0000    ; 00c5c: s_mov_b32 s2, 0xffff0000
    dd 0xbf8704a9    ; 00c64: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x002e0002, 0x70402e6e    ; 00c68: v_dual_lshlrev_b32 v110, 16, v46 :: v_dual_bitop2_b32 v112, s2, v46 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 00c74: s_mov_b32 s2, 0xffff0000
    dd 0xcf452090, 0x002f0002, 0x3e402f3a    ; 00c7c: v_dual_lshlrev_b32 v58, 16, v47 :: v_dual_bitop2_b32 v62, s2, v47 bitop3:0x40
    dd 0xc908ff30, 0x3031096b    ; 00c88: v_dual_add_f32 v48, v48, v127 :: v_dual_add_f32 v49, v107, v132
    dd 0x06651388    ; 00c90: v_add_f32_e32 v50, v136, v137
    dd 0x36d65aff, 0xffff0000    ; 00c94: v_and_b32_e32 v107, 0xffff0000, v45
    dd 0xbf870193    ; 00c9c: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xc9235530, 0x306c5a90    ; 00ca0: v_dual_add_f32 v48, v48, v170 :: v_dual_lshlrev_b32 v109, 16, v45
    dd 0xc9090b31, 0x31326932    ; 00ca8: v_dual_add_f32 v49, v49, v133 :: v_dual_add_f32 v50, v50, v52
    dd 0xbf870223    ; 00cb0: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0xcc284072, 0x1a02d50a    ; 00cb4: v_pk_mul_f32 v[114:115], v[10:11], v[106:107]
    dd 0x30d85290    ; 00cbc: v_lshlrev_b32_e32 v108, 16, v41
    dd 0xd76d0030, 0x02026136    ; 00cc0: v_cvt_pk_bf16_f32 v48, v54, v48
    dd 0xbf8704d4    ; 00cc8: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_4) | instid1(SALU_CYCLE_1)
    dd 0x06636331    ; 00ccc: v_add_f32_e32 v49, v49, v177
    dd 0x06646b32    ; 00cd0: v_add_f32_e32 v50, v50, v53
    dd 0x06ece772    ; 00cd4: v_add_f32_e32 v118, v114, v115
    dd 0xcc28400a, 0x1a02d90a    ; 00cd8: v_pk_mul_f32 v[10:11], v[10:11], v[108:109]
    dd 0xbe8200ff, 0xffff0000    ; 00ce0: s_mov_b32 s2, 0xffff0000
    dd 0xcf452090, 0x00300002, 0x74403072    ; 00ce8: v_dual_lshlrev_b32 v114, 16, v48 :: v_dual_bitop2_b32 v116, s2, v48 bitop3:0x40
    dd 0xcf108132, 0x00b2013f, 0x36000034    ; 00cf4: v_dual_add_f32 v52, v50, v178 :: v_dual_mov_b32 v54, v63
    dd 0xbf870113    ; 00d00: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xc910170a, 0x7732013b    ; 00d04: v_dual_add_f32 v119, v10, v11 :: v_dual_mov_b32 v50, v59
    dd 0xd76d0031, 0x02026931    ; 00d0c: v_cvt_pk_bf16_f32 v49, v49, v52
    dd 0xbf870223    ; 00d14: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0xcc28400a, 0x1a028d36    ; 00d18: v_pk_mul_f32 v[10:11], v[54:55], v[70:71]
    dd 0xcc284034, 0x1a029136    ; 00d20: v_pk_mul_f32 v[52:53], v[54:55], v[72:73]
    dd 0xcc284042, 0x1a028532    ; 00d28: v_pk_mul_f32 v[66:67], v[50:51], v[66:67]
    dd 0xcc284044, 0x1a028932    ; 00d30: v_pk_mul_f32 v[68:69], v[50:51], v[68:69]
    dd 0xcc284046, 0x1a02a136    ; 00d38: v_pk_mul_f32 v[70:71], v[54:55], v[80:81]
    dd 0xcc284048, 0x1a029532    ; 00d40: v_pk_mul_f32 v[72:73], v[50:51], v[74:75]
    dd 0xcc28404a, 0x1a02a536    ; 00d48: v_pk_mul_f32 v[74:75], v[54:55], v[82:83]
    dd 0xcc28404c, 0x1a029932    ; 00d50: v_pk_mul_f32 v[76:77], v[50:51], v[76:77]
    dd 0xcc284050, 0x1a02b136    ; 00d58: v_pk_mul_f32 v[80:81], v[54:55], v[88:89]
    dd 0xcc284052, 0x1a02a932    ; 00d60: v_pk_mul_f32 v[82:83], v[50:51], v[84:85]
    dd 0xcc284054, 0x1a02b536    ; 00d68: v_pk_mul_f32 v[84:85], v[54:55], v[90:91]
    dd 0xcc284056, 0x1a02ad32    ; 00d70: v_pk_mul_f32 v[86:87], v[50:51], v[86:87]
    dd 0xcc284058, 0x1a02bd36    ; 00d78: v_pk_mul_f32 v[88:89], v[54:55], v[94:95]
    dd 0xcc284040, 0x1a028132    ; 00d80: v_pk_mul_f32 v[64:65], v[50:51], v[64:65]
    dd 0xcc284036, 0x1a02c136    ; 00d88: v_pk_mul_f32 v[54:55], v[54:55], v[96:97]
    dd 0xcc284032, 0x1a02b932    ; 00d90: v_pk_mul_f32 v[50:51], v[50:51], v[92:93]
    dd 0xcf104142, 0x00430144, 0x3f00453b    ; 00d98: v_dual_add_f32 v59, v66, v67 :: v_dual_add_f32 v63, v68, v69
    dd 0x06849348    ; 00da4: v_add_f32_e32 v66, v72, v73
    dd 0xc9089b4c, 0x4344a752    ; 00da8: v_dual_add_f32 v67, v76, v77 :: v_dual_add_f32 v68, v82, v83
    dd 0xc908af56, 0x45408340    ; 00db0: v_dual_add_f32 v69, v86, v87 :: v_dual_add_f32 v64, v64, v65
    dd 0xbf870214    ; 00db8: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xcf104132, 0x0033013b, 0x0a000a32    ; 00dbc: v_dual_add_f32 v50, v50, v51 :: v_dual_add_f32 v10, v59, v10
    dd 0xc908693f, 0x33348d42    ; 00dc8: v_dual_add_f32 v51, v63, v52 :: v_dual_add_f32 v52, v66, v70
    dd 0xbf870214    ; 00dd0: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xcf104143, 0x004a0144, 0x3f00503b    ; 00dd4: v_dual_add_f32 v59, v67, v74 :: v_dual_add_f32 v63, v68, v80
    dd 0x0682a945    ; 00de0: v_add_f32_e32 v65, v69, v84
    dd 0xbf870214    ; 00de4: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xcf104140, 0x00580132, 0x32003640    ; 00de8: v_dual_add_f32 v64, v64, v88 :: v_dual_add_f32 v50, v50, v54
    dd 0xc908170a, 0x0a0a6b33    ; 00df4: v_dual_add_f32 v10, v10, v11 :: v_dual_add_f32 v11, v51, v53
    dd 0x06668f34    ; 00dfc: v_add_f32_e32 v51, v52, v71
    dd 0x0668973b    ; 00e00: v_add_f32_e32 v52, v59, v75
    dd 0x066aa33f    ; 00e04: v_add_f32_e32 v53, v63, v81
    dd 0x066cab41    ; 00e08: v_add_f32_e32 v54, v65, v85
    dd 0xc908b340, 0x3b326f32    ; 00e0c: v_dual_add_f32 v59, v64, v89 :: v_dual_add_f32 v50, v50, v55
    dd 0xc909370a, 0x0a0b390b    ; 00e14: v_dual_add_f32 v10, v10, v155 :: v_dual_add_f32 v11, v11, v156
    dd 0xc9094733, 0x33354934    ; 00e1c: v_dual_add_f32 v51, v51, v163 :: v_dual_add_f32 v52, v52, v164
    dd 0xbf870214    ; 00e24: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xc9095735, 0x35375936    ; 00e28: v_dual_add_f32 v53, v53, v171 :: v_dual_add_f32 v54, v54, v172
    dd 0xcf10413b, 0x00b30132, 0x3b00b437    ; 00e30: v_dual_add_f32 v55, v59, v179 :: v_dual_add_f32 v59, v50, v180
    dd 0xbf870214    ; 00e3c: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd76d0032, 0x0202170a    ; 00e40: v_cvt_pk_bf16_f32 v50, v10, v11
    dd 0xd76d0033, 0x02026933    ; 00e48: v_cvt_pk_bf16_f32 v51, v51, v52
    dd 0xbf8704c4    ; 00e50: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_3) | instid1(SALU_CYCLE_1)
    dd 0xd76d0034, 0x02026d35    ; 00e54: v_cvt_pk_bf16_f32 v52, v53, v54
    dd 0x366c62ff, 0xffff0000    ; 00e5c: v_and_b32_e32 v54, 0xffff0000, v49
    dd 0xd76d0035, 0x02027737    ; 00e64: v_cvt_pk_bf16_f32 v53, v55, v59
    dd 0xbe8200ff, 0xffff0000    ; 00e6c: s_mov_b32 s2, 0xffff0000
    dd 0xcf452090, 0x00320002, 0x7140326f    ; 00e74: v_dual_lshlrev_b32 v111, 16, v50 :: v_dual_bitop2_b32 v113, s2, v50 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 00e80: s_mov_b32 s2, 0xffff0000
    dd 0xbf8704a9    ; 00e88: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x00330002, 0x3f40333b    ; 00e8c: v_dual_lshlrev_b32 v59, 16, v51 :: v_dual_bitop2_b32 v63, s2, v51 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 00e98: s_mov_b32 s2, 0xffff0000
    dd 0xcf452090, 0x00340002, 0x75403473    ; 00ea0: v_dual_lshlrev_b32 v115, 16, v52 :: v_dual_bitop2_b32 v117, s2, v52 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 00eac: s_mov_b32 s2, 0xffff0000
    dd 0xbf870009    ; 00eb4: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf452090, 0x00350002, 0x37403541    ; 00eb8: v_dual_lshlrev_b32 v65, 16, v53 :: v_dual_bitop2_b32 v55, s2, v53 bitop3:0x40
    dd 0x30806290    ; 00ec4: v_lshlrev_b32_e32 v64, 16, v49
    dd 0xcc28400a, 0x1a02e10c    ; 00ec8: v_pk_mul_f32 v[10:11], v[12:13], v[112:113]
    dd 0xcc284042, 0x1a02dd0c    ; 00ed0: v_pk_mul_f32 v[66:67], v[12:13], v[110:111]
    dd 0xcc284044, 0x1a027d0c    ; 00ed8: v_pk_mul_f32 v[68:69], v[12:13], v[62:63]
    dd 0xcc284046, 0x1a02750c    ; 00ee0: v_pk_mul_f32 v[70:71], v[12:13], v[58:59]
    dd 0xcc284048, 0x1a02e90c    ; 00ee8: v_pk_mul_f32 v[72:73], v[12:13], v[116:117]
    dd 0xcc28404a, 0x1a02e50c    ; 00ef0: v_pk_mul_f32 v[74:75], v[12:13], v[114:115]
    dd 0xcc28404c, 0x1a026d0c    ; 00ef8: v_pk_mul_f32 v[76:77], v[12:13], v[54:55]
    dd 0xcc28400c, 0x1a02810c    ; 00f00: v_pk_mul_f32 v[12:13], v[12:13], v[64:65]
    dd 0x06141583    ; 00f08: v_add_f32_e32 v10, v131, v10
    dd 0xcf104196, 0x00420197, 0x44004442    ; 00f0c: v_dual_add_f32 v66, v150, v66 :: v_dual_add_f32 v68, v151, v68
    dd 0xcf104198, 0x0046018a, 0x48004846    ; 00f18: v_dual_add_f32 v70, v152, v70 :: v_dual_add_f32 v72, v138, v72
    dd 0xcf10418b, 0x004a0176, 0x4c004c4a    ; 00f24: v_dual_add_f32 v74, v139, v74 :: v_dual_add_f32 v76, v118, v76
    dd 0xbf870214    ; 00f30: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xcf104177, 0x000c010a, 0x0a000b0c    ; 00f34: v_dual_add_f32 v12, v119, v12 :: v_dual_add_f32 v10, v10, v11
    dd 0xc9088742, 0x0b428b44    ; 00f40: v_dual_add_f32 v11, v66, v67 :: v_dual_add_f32 v66, v68, v69
    dd 0xbf870214    ; 00f48: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xc9088f46, 0x43449348    ; 00f4c: v_dual_add_f32 v67, v70, v71 :: v_dual_add_f32 v68, v72, v73
    dd 0xc908974a, 0x45469b4c    ; 00f54: v_dual_add_f32 v69, v74, v75 :: v_dual_add_f32 v70, v76, v77
    dd 0xbf870214    ; 00f5c: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x061a1b0c    ; 00f60: v_add_f32_e32 v13, v12, v13
    dd 0xd76d000a, 0x0202150b    ; 00f64: v_cvt_pk_bf16_f32 v10, v11, v10
    dd 0xbf870214    ; 00f6c: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd76d000b, 0x02028543    ; 00f70: v_cvt_pk_bf16_f32 v11, v67, v66
    dd 0xd76d000c, 0x02028945    ; 00f78: v_cvt_pk_bf16_f32 v12, v69, v68
    dd 0xbf870004    ; 00f80: s_delay_alu instid0(VALU_DEP_4)
    dd 0xd76d000d, 0x02028d0d    ; 00f84: v_cvt_pk_bf16_f32 v13, v13, v70
    dd 0xbfa10016    ; 00f8c: s_cbranch_scc0 22
    dd 0xa9820c1a    ; 00f90: s_add_nc_u64 s[2:3], s[26:27], s[12:13]
    dd 0xa98c2c16    ; 00f94: s_add_nc_u64 s[12:13], s[22:23], s[44:45]
    dd 0x50849c02    ; 00f98: v_add_nc_u64_e32 v[66:67], s[2:3], v[78:79]
    dd 0x50889c0c    ; 00f9c: v_add_nc_u64_e32 v[68:69], s[12:13], v[78:79]
    dd 0xbf881f9f    ; 00fa0: s_wait_alu depctr_va_vdst(1)
    dd 0xbf850003    ; 00fa4: s_clause 0x3
    dd 0xee07407c, 0x13000000, 0x00000042    ; 00fa8: global_store_b128 v[66:67], v[38:41], off
    dd 0xee07407c, 0x15000000, 0x00280042    ; 00fb4: global_store_b128 v[66:67], v[42:45], off offset:10240
    dd 0xee07407c, 0x17000000, 0x00500042    ; 00fc0: global_store_b128 v[66:67], v[46:49], off offset:20480
    dd 0xee07407c, 0x19000000, 0x00780042    ; 00fcc: global_store_b128 v[66:67], v[50:53], off offset:30720
    dd 0xbf880f9f    ; 00fd8: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x05000000, 0x00000044    ; 00fdc: global_store_b128 v[68:69], v[10:13], off
    dd 0xbfc50001    ; 00fe8: s_wait_xcnt 0x1
    dd 0xbf88ff87    ; 00fec: s_wait_alu depctr_vm_vsrc(1)
    dd 0xd6350042, 0x0539fe4e, 0x00002820    ; 00ff0: v_mad_u32 v66, s78, 0x2820, v78
    dd 0xbfc50000    ; 00ffc: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 01000: s_wait_alu depctr_vm_vsrc(0)
    dd 0xc8c6793c, 0x43447b3d    ; 01004: v_dual_mul_f32 v67, v60, v60 :: v_dual_mul_f32 v68, v61, v61
    dd 0xc8c6e170, 0x4546e371    ; 0100c: v_dual_mul_f32 v69, v112, v112 :: v_dual_mul_f32 v70, v113, v113
    dd 0xc8c67138, 0x47487339    ; 01014: v_dual_mul_f32 v71, v56, v56 :: v_dual_mul_f32 v72, v57, v57
    dd 0xc8c6dd6e, 0x494adf6f    ; 0101c: v_dual_mul_f32 v73, v110, v110 :: v_dual_mul_f32 v74, v111, v111
    dd 0xc8c6c964, 0x4b4ccb65    ; 01024: v_dual_mul_f32 v75, v100, v100 :: v_dual_mul_f32 v76, v101, v101
    dd 0xc8c67d3e, 0x3e3e7f3f    ; 0102c: v_dual_mul_f32 v62, v62, v62 :: v_dual_mul_f32 v63, v63, v63
    dd 0xc8c6c562, 0x4d50c763    ; 01034: v_dual_mul_f32 v77, v98, v98 :: v_dual_mul_f32 v80, v99, v99
    dd 0xc8c6753a, 0x5152773b    ; 0103c: v_dual_mul_f32 v81, v58, v58 :: v_dual_mul_f32 v82, v59, v59
    dd 0xc8c6d168, 0x5354d369    ; 01044: v_dual_mul_f32 v83, v104, v104 :: v_dual_mul_f32 v84, v105, v105
    dd 0xc8c6e974, 0x5556eb75    ; 0104c: v_dual_mul_f32 v85, v116, v116 :: v_dual_mul_f32 v86, v117, v117
    dd 0xc8c6cd66, 0x5758cf67    ; 01054: v_dual_mul_f32 v87, v102, v102 :: v_dual_mul_f32 v88, v103, v103
    dd 0xc8c6e572, 0x595ae773    ; 0105c: v_dual_mul_f32 v89, v114, v114 :: v_dual_mul_f32 v90, v115, v115
    dd 0xcf451090, 0x000c0090, 0x38000a39    ; 01064: v_dual_lshlrev_b32 v57, 16, v12 :: v_dual_lshlrev_b32 v56, 16, v10
    dd 0x367618ff, 0xffff0000    ; 01070: v_and_b32_e32 v59, 0xffff0000, v12
    dd 0x367414ff, 0xffff0000    ; 01078: v_and_b32_e32 v58, 0xffff0000, v10
    dd 0xc8c6d56a, 0x5b5cd76b    ; 01080: v_dual_mul_f32 v91, v106, v106 :: v_dual_mul_f32 v92, v107, v107
    dd 0xc8c66d36, 0x5d5e6f37    ; 01088: v_dual_mul_f32 v93, v54, v54 :: v_dual_mul_f32 v94, v55, v55
    dd 0xc8c6d96c, 0x5f60db6d    ; 01090: v_dual_mul_f32 v95, v108, v108 :: v_dual_mul_f32 v96, v109, v109
    dd 0xc8c68140, 0x40408341    ; 01098: v_dual_mul_f32 v64, v64, v64 :: v_dual_mul_f32 v65, v65, v65
    dd 0xcf451090, 0x000d0090, 0x36000b37    ; 010a0: v_dual_lshlrev_b32 v55, 16, v13 :: v_dual_lshlrev_b32 v54, 16, v11
    dd 0x367a1aff, 0xffff0000    ; 010ac: v_and_b32_e32 v61, 0xffff0000, v13
    dd 0x367816ff, 0xffff0000    ; 010b4: v_and_b32_e32 v60, 0xffff0000, v11
    dd 0x06868f43    ; 010bc: v_add_f32_e32 v67, v67, v71
    dd 0x068e9b4b    ; 010c0: v_add_f32_e32 v71, v75, v77
    dd 0x0696af53    ; 010c4: v_add_f32_e32 v75, v83, v87
    dd 0xcc284038, 0x1a027138    ; 010c8: v_pk_mul_f32 v[56:57], v[56:57], v[56:57]
    dd 0xcc28403a, 0x1a02753a    ; 010d0: v_pk_mul_f32 v[58:59], v[58:59], v[58:59]
    dd 0x069abf5b    ; 010d8: v_add_f32_e32 v77, v91, v95
    dd 0xcc284036, 0x1a026d36    ; 010dc: v_pk_mul_f32 v[54:55], v[54:55], v[54:55]
    dd 0xcc28403c, 0x1a02793c    ; 010e4: v_pk_mul_f32 v[60:61], v[60:61], v[60:61]
    dd 0x06869143    ; 010ec: v_add_f32_e32 v67, v67, v72
    dd 0xcc294038, 0x1a027538    ; 010f0: v_pk_add_f32 v[56:57], v[56:57], v[58:59]
    dd 0x0674a147    ; 010f8: v_add_f32_e32 v58, v71, v80
    dd 0x0676b14b    ; 010fc: v_add_f32_e32 v59, v75, v88
    dd 0xcc294036, 0x1a027936    ; 01100: v_pk_add_f32 v[54:55], v[54:55], v[60:61]
    dd 0xc9088744, 0x3c3cc14d    ; 01108: v_dual_add_f32 v60, v68, v67 :: v_dual_add_f32 v61, v77, v96
    dd 0xbf870214    ; 01110: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x0674754c    ; 01114: v_add_f32_e32 v58, v76, v58
    dd 0x06767754    ; 01118: v_add_f32_e32 v59, v84, v59
    dd 0x7e860338    ; 0111c: v_mov_b32_e32 v67, v56
    dd 0xbf870004    ; 01120: s_delay_alu instid0(VALU_DEP_4)
    dd 0x0678933c    ; 01124: v_add_f32_e32 v60, v60, v73
    dd 0x067a7b5c    ; 01128: v_add_f32_e32 v61, v92, v61
    dd 0x0674a33a    ; 0112c: v_add_f32_e32 v58, v58, v81
    dd 0x0676b33b    ; 01130: v_add_f32_e32 v59, v59, v89
    dd 0x7e8602e9, 0x00000043    ; 01134: v_mov_b32_dpp v67, v67 dpp8:[0,0,0,0,0,0,0,0]
    dd 0x06787945    ; 0113c: v_add_f32_e32 v60, v69, v60
    dd 0xbf870214    ; 01140: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xc908813d, 0x3d3a753e    ; 01144: v_dual_add_f32 v61, v61, v64 :: v_dual_add_f32 v58, v62, v58
    dd 0x06767755    ; 0114c: v_add_f32_e32 v59, v85, v59
    dd 0xbf870193    ; 01150: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf104080, 0x0043013c, 0x3c004a3e    ; 01154: v_dual_add_f32 v62, 0, v67 :: v_dual_add_f32 v60, v60, v74
    dd 0xc9087b5d, 0x3d3aa53a    ; 01160: v_dual_add_f32 v61, v93, v61 :: v_dual_add_f32 v58, v58, v82
    dd 0xbf870113    ; 01168: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xc910b53b, 0x3b400139    ; 0116c: v_dual_add_f32 v59, v59, v90 :: v_dual_mov_b32 v64, v57
    dd 0xc9087946, 0x3c3c833d    ; 01174: v_dual_add_f32 v60, v70, v60 :: v_dual_add_f32 v61, v61, v65
    dd 0xbf870192    ; 0117c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xc908753f, 0x3a3a7756    ; 01180: v_dual_add_f32 v58, v63, v58 :: v_dual_add_f32 v59, v86, v59
    dd 0x7e8002e9, 0x00000040    ; 01188: v_mov_b32_dpp v64, v64 dpp8:[0,0,0,0,0,0,0,0]
    dd 0x7e7e0336    ; 01190: v_mov_b32_e32 v63, v54
    dd 0xbf870194    ; 01194: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf10815e, 0x003d0137, 0x4100003d    ; 01198: v_dual_add_f32 v61, v94, v61 :: v_dual_mov_b32 v65, v55
    dd 0xca080138, 0x433e813e    ; 011a4: v_dual_mov_b32 v67, v56 :: v_dual_add_f32 v62, v62, v64
    dd 0xbf870223    ; 011ac: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0x7e7e02e9, 0x0000003f    ; 011b0: v_mov_b32_dpp v63, v63 dpp8:[0,0,0,0,0,0,0,0]
    dd 0x7e800339    ; 011b8: v_mov_b32_e32 v64, v57
    dd 0x7e8202e9, 0x00000041    ; 011bc: v_mov_b32_dpp v65, v65 dpp8:[0,0,0,0,0,0,0,0]
    dd 0xbf870214    ; 011c4: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x7e8602e9, 0x24924943    ; 011c8: v_mov_b32_dpp v67, v67 dpp8:[1,1,1,1,1,1,1,1]
    dd 0xca080136, 0x443e7e80    ; 011d0: v_dual_mov_b32 v68, v54 :: v_dual_add_f32 v63, 0, v63
    dd 0xbf870194    ; 011d8: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x7e8002e9, 0x24924940    ; 011dc: v_mov_b32_dpp v64, v64 dpp8:[1,1,1,1,1,1,1,1]
    dd 0xca080137, 0x453e873e    ; 011e4: v_dual_mov_b32 v69, v55 :: v_dual_add_f32 v62, v62, v67
    dd 0xbf870213    ; 011ec: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x7e8802e9, 0x24924944    ; 011f0: v_mov_b32_dpp v68, v68 dpp8:[1,1,1,1,1,1,1,1]
    dd 0xcf10813f, 0x00410138, 0x4100003f    ; 011f8: v_dual_add_f32 v63, v63, v65 :: v_dual_mov_b32 v65, v56
    dd 0xbf870213    ; 01204: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x7e8a02e9, 0x24924945    ; 01208: v_mov_b32_dpp v69, v69 dpp8:[1,1,1,1,1,1,1,1]
    dd 0xcf10813e, 0x00400139, 0x4000003e    ; 01210: v_dual_add_f32 v62, v62, v64 :: v_dual_mov_b32 v64, v57
    dd 0xbf870213    ; 0121c: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x067e893f    ; 01220: v_add_f32_e32 v63, v63, v68
    dd 0x7e8202e9, 0x49249241    ; 01224: v_mov_b32_dpp v65, v65 dpp8:[2,2,2,2,2,2,2,2]
    dd 0xca100136, 0x43440137    ; 0122c: v_dual_mov_b32 v67, v54 :: v_dual_mov_b32 v68, v55
    dd 0xbf870214    ; 01234: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x7e8002e9, 0x49249240    ; 01238: v_mov_b32_dpp v64, v64 dpp8:[2,2,2,2,2,2,2,2]
    dd 0x067e8b3f    ; 01240: v_add_f32_e32 v63, v63, v69
    dd 0xbf870214    ; 01244: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x067c833e    ; 01248: v_add_f32_e32 v62, v62, v65
    dd 0x7e8602e9, 0x49249243    ; 0124c: v_mov_b32_dpp v67, v67 dpp8:[2,2,2,2,2,2,2,2]
    dd 0x7e8802e9, 0x49249244    ; 01254: v_mov_b32_dpp v68, v68 dpp8:[2,2,2,2,2,2,2,2]
    dd 0xcf208138, 0x00000139, 0x45000041    ; 0125c: v_dual_mov_b32 v65, v56 :: v_dual_mov_b32 v69, v57
    dd 0xbf8701a3    ; 01268: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xc908813e, 0x3e3e873f    ; 0126c: v_dual_add_f32 v62, v62, v64 :: v_dual_add_f32 v63, v63, v67
    dd 0x7e800336    ; 01274: v_mov_b32_e32 v64, v54
    dd 0x7e8202e9, 0x6db6db41    ; 01278: v_mov_b32_dpp v65, v65 dpp8:[3,3,3,3,3,3,3,3]
    dd 0xbf870254    ; 01280: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_4) | instid1(VALU_DEP_4)
    dd 0x7e8a02e9, 0x6db6db45    ; 01284: v_mov_b32_dpp v69, v69 dpp8:[3,3,3,3,3,3,3,3]
    dd 0x7e860337    ; 0128c: v_mov_b32_e32 v67, v55
    dd 0x067e893f    ; 01290: v_add_f32_e32 v63, v63, v68
    dd 0x7e8002e9, 0x6db6db40    ; 01294: v_mov_b32_dpp v64, v64 dpp8:[3,3,3,3,3,3,3,3]
    dd 0xc910833e, 0x3e400138    ; 0129c: v_dual_add_f32 v62, v62, v65 :: v_dual_mov_b32 v65, v56
    dd 0x7e8602e9, 0x6db6db43    ; 012a4: v_mov_b32_dpp v67, v67 dpp8:[3,3,3,3,3,3,3,3]
    dd 0xbf870193    ; 012ac: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xca080139, 0x443e813f    ; 012b0: v_dual_mov_b32 v68, v57 :: v_dual_add_f32 v63, v63, v64
    dd 0x067c8b3e    ; 012b8: v_add_f32_e32 v62, v62, v69
    dd 0xbf870224    ; 012bc: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0x7e8202e9, 0x92492441    ; 012c0: v_mov_b32_dpp v65, v65 dpp8:[4,4,4,4,4,4,4,4]
    dd 0x7e800336    ; 012c8: v_mov_b32_e32 v64, v54
    dd 0x7e8802e9, 0x92492444    ; 012cc: v_mov_b32_dpp v68, v68 dpp8:[4,4,4,4,4,4,4,4]
    dd 0x067e873f    ; 012d4: v_add_f32_e32 v63, v63, v67
    dd 0xbf870214    ; 012d8: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xca080137, 0x433e833e    ; 012dc: v_dual_mov_b32 v67, v55 :: v_dual_add_f32 v62, v62, v65
    dd 0x7e8002e9, 0x92492440    ; 012e4: v_mov_b32_dpp v64, v64 dpp8:[4,4,4,4,4,4,4,4]
    dd 0xcf208138, 0x00000139, 0x45000041    ; 012ec: v_dual_mov_b32 v65, v56 :: v_dual_mov_b32 v69, v57
    dd 0xbf870213    ; 012f8: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x7e8602e9, 0x92492443    ; 012fc: v_mov_b32_dpp v67, v67 dpp8:[4,4,4,4,4,4,4,4]
    dd 0x067c893e    ; 01304: v_add_f32_e32 v62, v62, v68
    dd 0xbf870214    ; 01308: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x067e813f    ; 0130c: v_add_f32_e32 v63, v63, v64
    dd 0x7e8202e9, 0xb6db6d41    ; 01310: v_mov_b32_dpp v65, v65 dpp8:[5,5,5,5,5,5,5,5]
    dd 0x7e8a02e9, 0xb6db6d45    ; 01318: v_mov_b32_dpp v69, v69 dpp8:[5,5,5,5,5,5,5,5]
    dd 0xcf208136, 0x00000137, 0x44000040    ; 01320: v_dual_mov_b32 v64, v54 :: v_dual_mov_b32 v68, v55
    dd 0xbf870233    ; 0132c: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(VALU_DEP_4)
    dd 0xc908873f, 0x3f3e833e    ; 01330: v_dual_add_f32 v63, v63, v67 :: v_dual_add_f32 v62, v62, v65
    dd 0x7e820338    ; 01338: v_mov_b32_e32 v65, v56
    dd 0x7e7002e9, 0xffffff38    ; 0133c: v_mov_b32_dpp v56, v56 dpp8:[7,7,7,7,7,7,7,7]
    dd 0x7e8002e9, 0xb6db6d40    ; 01344: v_mov_b32_dpp v64, v64 dpp8:[5,5,5,5,5,5,5,5]
    dd 0x7e8802e9, 0xb6db6d44    ; 0134c: v_mov_b32_dpp v68, v68 dpp8:[5,5,5,5,5,5,5,5]
    dd 0x067c8b3e    ; 01354: v_add_f32_e32 v62, v62, v69
    dd 0x7e8202e9, 0xdb6db641    ; 01358: v_mov_b32_dpp v65, v65 dpp8:[6,6,6,6,6,6,6,6]
    dd 0x7e860339    ; 01360: v_mov_b32_e32 v67, v57
    dd 0x7e7202e9, 0xffffff39    ; 01364: v_mov_b32_dpp v57, v57 dpp8:[7,7,7,7,7,7,7,7]
    dd 0xc910813f, 0x3f400136    ; 0136c: v_dual_add_f32 v63, v63, v64 :: v_dual_mov_b32 v64, v54
    dd 0x7e6c02e9, 0xffffff36    ; 01374: v_mov_b32_dpp v54, v54 dpp8:[7,7,7,7,7,7,7,7]
    dd 0xbf870194    ; 0137c: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x7e8602e9, 0xdb6db643    ; 01380: v_mov_b32_dpp v67, v67 dpp8:[6,6,6,6,6,6,6,6]
    dd 0xc908833e, 0x3e3e893f    ; 01388: v_dual_add_f32 v62, v62, v65 :: v_dual_add_f32 v63, v63, v68
    dd 0xbf870234    ; 01390: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_2) | instid1(VALU_DEP_4)
    dd 0x7e8002e9, 0xdb6db640    ; 01394: v_mov_b32_dpp v64, v64 dpp8:[6,6,6,6,6,6,6,6]
    dd 0x7e820337    ; 0139c: v_mov_b32_e32 v65, v55
    dd 0x7e6e02e9, 0xffffff37    ; 013a0: v_mov_b32_dpp v55, v55 dpp8:[7,7,7,7,7,7,7,7]
    dd 0xc910873e, 0x3e42013c    ; 013a8: v_dual_add_f32 v62, v62, v67 :: v_dual_mov_b32 v67, v60
    dd 0xbf870214    ; 013b0: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x067e813f    ; 013b4: v_add_f32_e32 v63, v63, v64
    dd 0x7e8202e9, 0xdb6db641    ; 013b8: v_mov_b32_dpp v65, v65 dpp8:[6,6,6,6,6,6,6,6]
    dd 0xbf870213    ; 013c0: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xcf20413b, 0x0000013e, 0x38003840    ; 013c4: v_dual_mov_b32 v64, v59 :: v_dual_add_f32 v56, v62, v56
    dd 0x7e8602e9, 0x00000043    ; 013d0: v_mov_b32_dpp v67, v67 dpp8:[0,0,0,0,0,0,0,0]
    dd 0xbf870193    ; 013d8: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xca08013a, 0x3e3e833f    ; 013dc: v_dual_mov_b32 v62, v58 :: v_dual_add_f32 v63, v63, v65
    dd 0x7e8002e9, 0x00000040    ; 013e4: v_mov_b32_dpp v64, v64 dpp8:[0,0,0,0,0,0,0,0]
    dd 0xbf870193    ; 013ec: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xc9087338, 0x38388680    ; 013f0: v_dual_add_f32 v56, v56, v57 :: v_dual_add_f32 v57, 0, v67
    dd 0x7e7c02e9, 0x0000003e    ; 013f8: v_mov_b32_dpp v62, v62 dpp8:[0,0,0,0,0,0,0,0]
    dd 0xbf870194    ; 01400: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xc9106d3f, 0x363e013d    ; 01404: v_dual_add_f32 v54, v63, v54 :: v_dual_mov_b32 v63, v61
    dd 0xcf20413c, 0x00000139, 0x39004041    ; 0140c: v_dual_mov_b32 v65, v60 :: v_dual_add_f32 v57, v57, v64
    dd 0xbf870192    ; 01418: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf104080, 0x003e0136, 0x3600373e    ; 0141c: v_dual_add_f32 v62, 0, v62 :: v_dual_add_f32 v54, v54, v55
    dd 0x7e7e02e9, 0x0000003f    ; 01428: v_mov_b32_dpp v63, v63 dpp8:[0,0,0,0,0,0,0,0]
    dd 0xbf8701a3    ; 01430: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0x7e8202e9, 0x24924941    ; 01434: v_mov_b32_dpp v65, v65 dpp8:[1,1,1,1,1,1,1,1]
    dd 0xca10013b, 0x3740013a    ; 0143c: v_dual_mov_b32 v55, v59 :: v_dual_mov_b32 v64, v58
    dd 0xc9086d38, 0x51367f3e    ; 01444: v_dual_add_f32 v81, v56, v54 :: v_dual_add_f32 v54, v62, v63
    dd 0xbf870193    ; 0144c: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x06708339    ; 01450: v_add_f32_e32 v56, v57, v65
    dd 0x7e6e02e9, 0x24924937    ; 01454: v_mov_b32_dpp v55, v55 dpp8:[1,1,1,1,1,1,1,1]
    dd 0xbf8701a4    ; 0145c: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0x7e8002e9, 0x24924940    ; 01460: v_mov_b32_dpp v64, v64 dpp8:[1,1,1,1,1,1,1,1]
    dd 0xca10013d, 0x393e013c    ; 01468: v_dual_mov_b32 v57, v61 :: v_dual_mov_b32 v62, v60
    dd 0xcf20413b, 0x00000138, 0x3700373f    ; 01470: v_dual_mov_b32 v63, v59 :: v_dual_add_f32 v55, v56, v55
    dd 0xbf870193    ; 0147c: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x066c8136    ; 01480: v_add_f32_e32 v54, v54, v64
    dd 0x7e7202e9, 0x24924939    ; 01484: v_mov_b32_dpp v57, v57 dpp8:[1,1,1,1,1,1,1,1]
    dd 0xbf870214    ; 0148c: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x7e7c02e9, 0x4924923e    ; 01490: v_mov_b32_dpp v62, v62 dpp8:[2,2,2,2,2,2,2,2]
    dd 0x7e7e02e9, 0x4924923f    ; 01498: v_mov_b32_dpp v63, v63 dpp8:[2,2,2,2,2,2,2,2]
    dd 0xcf20813a, 0x0000013d, 0x40000038    ; 014a0: v_dual_mov_b32 v56, v58 :: v_dual_mov_b32 v64, v61
    dd 0xbf8701a3    ; 014ac: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xc9087336, 0x36367d37    ; 014b0: v_dual_add_f32 v54, v54, v57 :: v_dual_add_f32 v55, v55, v62
    dd 0x7e72033c    ; 014b8: v_mov_b32_e32 v57, v60
    dd 0x7e7002e9, 0x49249238    ; 014bc: v_mov_b32_dpp v56, v56 dpp8:[2,2,2,2,2,2,2,2]
    dd 0xbf870004    ; 014c4: s_delay_alu instid0(VALU_DEP_4)
    dd 0x7e8002e9, 0x49249240    ; 014c8: v_mov_b32_dpp v64, v64 dpp8:[2,2,2,2,2,2,2,2]
    dd 0x7e7c033b    ; 014d0: v_mov_b32_e32 v62, v59
    dd 0x066e7f37    ; 014d4: v_add_f32_e32 v55, v55, v63
    dd 0x7e7202e9, 0x6db6db39    ; 014d8: v_mov_b32_dpp v57, v57 dpp8:[3,3,3,3,3,3,3,3]
    dd 0x066c7136    ; 014e0: v_add_f32_e32 v54, v54, v56
    dd 0x7e70033a    ; 014e4: v_mov_b32_e32 v56, v58
    dd 0x7e7c02e9, 0x6db6db3e    ; 014e8: v_mov_b32_dpp v62, v62 dpp8:[3,3,3,3,3,3,3,3]
    dd 0xbf870214    ; 014f0: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xcf20413d, 0x00000137, 0x3700393f    ; 014f4: v_dual_mov_b32 v63, v61 :: v_dual_add_f32 v55, v55, v57
    dd 0x066c8136    ; 01500: v_add_f32_e32 v54, v54, v64
    dd 0xbf870224    ; 01504: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0x7e7002e9, 0x6db6db38    ; 01508: v_mov_b32_dpp v56, v56 dpp8:[3,3,3,3,3,3,3,3]
    dd 0x7e72033c    ; 01510: v_mov_b32_e32 v57, v60
    dd 0x7e7e02e9, 0x6db6db3f    ; 01514: v_mov_b32_dpp v63, v63 dpp8:[3,3,3,3,3,3,3,3]
    dd 0x066e7d37    ; 0151c: v_add_f32_e32 v55, v55, v62
    dd 0xbf870214    ; 01520: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xcf20413b, 0x00000136, 0x3600383e    ; 01524: v_dual_mov_b32 v62, v59 :: v_dual_add_f32 v54, v54, v56
    dd 0x7e7202e9, 0x92492439    ; 01530: v_mov_b32_dpp v57, v57 dpp8:[4,4,4,4,4,4,4,4]
    dd 0xcf20813a, 0x0000013d, 0x40000038    ; 01538: v_dual_mov_b32 v56, v58 :: v_dual_mov_b32 v64, v61
    dd 0xbf870193    ; 01544: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x7e7c02e9, 0x9249243e    ; 01548: v_mov_b32_dpp v62, v62 dpp8:[4,4,4,4,4,4,4,4]
    dd 0xc9087f36, 0x36367337    ; 01550: v_dual_add_f32 v54, v54, v63 :: v_dual_add_f32 v55, v55, v57
    dd 0xbf870213    ; 01558: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x7e7002e9, 0x92492438    ; 0155c: v_mov_b32_dpp v56, v56 dpp8:[4,4,4,4,4,4,4,4]
    dd 0x7e8002e9, 0x92492440    ; 01564: v_mov_b32_dpp v64, v64 dpp8:[4,4,4,4,4,4,4,4]
    dd 0x7e72033c    ; 0156c: v_mov_b32_e32 v57, v60
    dd 0xbf04480e    ; 01570: s_cmp_lt_i32 s14, s72
    dd 0xbf8701a3    ; 01574: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xc9087d37, 0x37367136    ; 01578: v_dual_add_f32 v55, v55, v62 :: v_dual_add_f32 v54, v54, v56
    dd 0x7e70033b    ; 01580: v_mov_b32_e32 v56, v59
    dd 0x7e7202e9, 0xb6db6d39    ; 01584: v_mov_b32_dpp v57, v57 dpp8:[5,5,5,5,5,5,5,5]
    dd 0x980780c1    ; 0158c: s_cselect_b32 s7, -1, 0
    dd 0x7e7c033a    ; 01590: v_mov_b32_e32 v62, v58
    dd 0x066c8136    ; 01594: v_add_f32_e32 v54, v54, v64
    dd 0x7e7002e9, 0xb6db6d38    ; 01598: v_mov_b32_dpp v56, v56 dpp8:[5,5,5,5,5,5,5,5]
    dd 0x066e7337    ; 015a0: v_add_f32_e32 v55, v55, v57
    dd 0x8b029c49    ; 015a4: s_and_b32 s2, s73, 28
    dd 0x7e7c02e9, 0xb6db6d3e    ; 015a8: v_mov_b32_dpp v62, v62 dpp8:[5,5,5,5,5,5,5,5]
    dd 0x7e72033d    ; 015b0: v_mov_b32_e32 v57, v61
    dd 0x84038949    ; 015b4: s_lshl_b32 s3, s73, 9
    dd 0xc9107137, 0x3738013c    ; 015b8: v_dual_add_f32 v55, v55, v56 :: v_dual_mov_b32 v56, v60
    dd 0x7e7802e9, 0xffffff3c    ; 015c0: v_mov_b32_dpp v60, v60 dpp8:[7,7,7,7,7,7,7,7]
    dd 0xbf870003    ; 015c8: s_delay_alu instid0(VALU_DEP_3)
    dd 0x7e7202e9, 0xb6db6d39    ; 015cc: v_mov_b32_dpp v57, v57 dpp8:[5,5,5,5,5,5,5,5]
    dd 0x066c7d36    ; 015d4: v_add_f32_e32 v54, v54, v62
    dd 0x84028902    ; 015d8: s_lshl_b32 s2, s2, 9
    dd 0x7e7002e9, 0xdb6db638    ; 015dc: v_mov_b32_dpp v56, v56 dpp8:[6,6,6,6,6,6,6,6]
    dd 0xca20013b, 0x3e828402    ; 015e4: v_dual_mov_b32 v62, v59 :: v_dual_add_nc_u32 v131, s2, v66
    dd 0x7e7602e9, 0xffffff3b    ; 015ec: v_mov_b32_dpp v59, v59 dpp8:[7,7,7,7,7,7,7,7]
    dd 0xbf870003    ; 015f4: s_delay_alu instid0(VALU_DEP_3)
    dd 0xc9087336, 0x36367137    ; 015f8: v_dual_add_f32 v54, v54, v57 :: v_dual_add_f32 v55, v55, v56
    dd 0xbf882f9f    ; 01600: s_wait_alu depctr_va_vdst(2)
    dd 0xdb7c0200, 0x00002a83    ; 01604: ds_store_b128 v131, v[42:45] offset:512
    dd 0x7e7c02e9, 0xdb6db63e    ; 0160c: v_mov_b32_dpp v62, v62 dpp8:[6,6,6,6,6,6,6,6]
    dd 0xdb7c0400, 0x00002e83    ; 01614: ds_store_b128 v131, v[46:49] offset:1024
    dd 0xdb7c0000, 0x00002683    ; 0161c: ds_store_b128 v131, v[38:41]
    dd 0x8c02ff03, 0x00000600    ; 01624: s_or_b32 s2, s3, 0x600
    dd 0xbf88ff83    ; 0162c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e4c033a    ; 01630: v_mov_b32_e32 v38, v58
    dd 0x7e7402e9, 0xffffff3a    ; 01634: v_mov_b32_dpp v58, v58 dpp8:[7,7,7,7,7,7,7,7]
    dd 0x4b088402    ; 0163c: v_add_nc_u32_e32 v132, s2, v66
    dd 0x064e7d37    ; 01640: v_add_f32_e32 v39, v55, v62
    dd 0xbf03480e    ; 01644: s_cmp_ge_i32 s14, s72
    dd 0x7e4c02e9, 0xdb6db626    ; 01648: v_mov_b32_dpp v38, v38 dpp8:[6,6,6,6,6,6,6,6]
    dd 0x7e50033d    ; 01650: v_mov_b32_e32 v40, v61
    dd 0x7e7a02e9, 0xffffff3d    ; 01654: v_mov_b32_dpp v61, v61 dpp8:[7,7,7,7,7,7,7,7]
    dd 0x064e7927    ; 0165c: v_add_f32_e32 v39, v39, v60
    dd 0xbf885f9f    ; 01660: s_wait_alu depctr_va_vdst(5)
    dd 0xdb7c0000, 0x00003284    ; 01664: ds_store_b128 v132, v[50:53]
    dd 0x064c4d36    ; 0166c: v_add_f32_e32 v38, v54, v38
    dd 0x7e5002e9, 0xdb6db628    ; 01670: v_mov_b32_dpp v40, v40 dpp8:[6,6,6,6,6,6,6,6]
    dd 0xbf870091    ; 01678: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xc9087727, 0x27265126    ; 0167c: v_dual_add_f32 v39, v39, v59 :: v_dual_add_f32 v38, v38, v40
    dd 0x064c7526    ; 01684: v_add_f32_e32 v38, v38, v58
    dd 0xbf870091    ; 01688: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x064c7b26    ; 0168c: v_add_f32_e32 v38, v38, v61
    dd 0x06a04d27    ; 01690: v_add_f32_e32 v80, v39, v38
    dd 0xbf880f9f    ; 01694: s_wait_alu depctr_va_vdst(0)
    dd 0xbfa2000d    ; 01698: s_cbranch_scc1 13
    dd 0xcc084026, 0x1a022d22    ; 0169c: v_pk_min_i16 v38, v34, v22
    dd 0xbf870091    ; 016a4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcc314026, 0x1c0a0d26    ; 016a8: v_pk_min3_i16 v38, v38, v6, v2
    dd 0x7c744cff, 0xffff8000    ; 016b0: v_cmp_eq_u16_e32 vcc_lo, 0x8000, v38.l
    dd 0xbf870002    ; 016b8: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd43a1002, 0x02024cff, 0xffff8000    ; 016bc: v_cmp_eq_u16_e64 s2, 0x8000, v38.h op_sel:[0,1,0]
    dd 0x8c6a026a    ; 016c8: s_or_b32 vcc_lo, vcc_lo, s2
    dd 0xbfa417d8    ; 016cc: s_cbranch_vccnz 6104
    dd 0x8b027e07    ; 016d0: s_and_b32 s2, s7, exec_lo
    dd 0xbfa10024    ; 016d4: s_cbranch_scc0 36
    dd 0xbe9c0004    ; 016d8: s_mov_b32 s28, s4
    dd 0xbea40006    ; 016dc: s_mov_b32 s36, s6
    dd 0xbea80008    ; 016e0: s_mov_b32 s40, s8
    dd 0xbe9f0080    ; 016e4: s_mov_b32 s31, 0
    dd 0xbe9e00ff, 0x00ffffff    ; 016e8: s_mov_b32 s30, 0xffffff
    dd 0xbea7001f    ; 016f0: s_mov_b32 s39, s31
    dd 0xbea6001e    ; 016f4: s_mov_b32 s38, s30
    dd 0xbeaa001e    ; 016f8: s_mov_b32 s42, s30
    dd 0xbeab001f    ; 016fc: s_mov_b32 s43, s31
    dd 0xbe8e001e    ; 01700: s_mov_b32 s14, s30
    dd 0xbe8f001f    ; 01704: s_mov_b32 s15, s31
    dd 0xbeb000ff, 0x80008000    ; 01708: s_mov_b32 s48, 0x80008000
    dd 0x8c8cfe0a, 0x00000000, 0xfe000000    ; 01710: s_or_b64 s[12:13], s[10:11], 0xfe00000000000000
    dd 0xbeb10030    ; 0171c: s_mov_b32 s49, s48
    dd 0xbeb20030    ; 01720: s_mov_b32 s50, s48
    dd 0xbeb30030    ; 01724: s_mov_b32 s51, s48
    dd 0xbf88ff83    ; 01728: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e4c3a30    ; 0172c: v_mov_b64_e32 v[38:39], s[48:49]
    dd 0x7e503a32    ; 01730: v_mov_b64_e32 v[40:41], s[50:51]
    dd 0xbf880f9f    ; 01734: s_wait_alu depctr_va_vdst(0)
    dd 0xc407407c, 0x408c3826, 0x00000001    ; 01738: buffer_store_b128 v[38:41], v1, s[28:31], null offen scope:SCOPE_SYS
    dd 0xc407407c, 0x408c4826, 0x00000001    ; 01744: buffer_store_b128 v[38:41], v1, s[36:39], null offen scope:SCOPE_SYS
    dd 0xc407407c, 0x408c5026, 0x00000001    ; 01750: buffer_store_b128 v[38:41], v1, s[40:43], null offen scope:SCOPE_SYS
    dd 0xc407407c, 0x408c1826, 0x00000001    ; 0175c: buffer_store_b128 v[38:41], v1, s[12:15], null offen scope:SCOPE_SYS
    dd 0xbfc50000    ; 01768: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 0176c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e020280    ; 01770: v_mov_b32_e32 v1, 0
    dd 0xcc3d1044, 0x1a01e522    ; 01774: v_fma_mix_f32_bf16 v68, v34, 1.0, 0 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1822, 0x1a01e522    ; 0177c: v_fma_mix_f32_bf16 v34, v34, 1.0, 0 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0x304e3490    ; 01784: v_lshlrev_b32_e32 v39, 16, v26
    dd 0x304c1c90    ; 01788: v_lshlrev_b32_e32 v38, 16, v14
    dd 0x30563c90    ; 0178c: v_lshlrev_b32_e32 v43, 16, v30
    dd 0x30542490    ; 01790: v_lshlrev_b32_e32 v42, 16, v18
    dd 0x365234ff, 0xffff0000    ; 01794: v_and_b32_e32 v41, 0xffff0000, v26
    dd 0x36501cff, 0xffff0000    ; 0179c: v_and_b32_e32 v40, 0xffff0000, v14
    dd 0x365a3cff, 0xffff0000    ; 017a4: v_and_b32_e32 v45, 0xffff0000, v30
    dd 0x365824ff, 0xffff0000    ; 017ac: v_and_b32_e32 v44, 0xffff0000, v18
    dd 0xcc3d100e, 0x1a01e523    ; 017b4: v_fma_mix_f32_bf16 v14, v35, 1.0, 0 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1812, 0x1a01e523    ; 017bc: v_fma_mix_f32_bf16 v18, v35, 1.0, 0 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0x305e3690    ; 017c4: v_lshlrev_b32_e32 v47, 16, v27
    dd 0x305c1e90    ; 017c8: v_lshlrev_b32_e32 v46, 16, v15
    dd 0x30663e90    ; 017cc: v_lshlrev_b32_e32 v51, 16, v31
    dd 0x30642690    ; 017d0: v_lshlrev_b32_e32 v50, 16, v19
    dd 0x366236ff, 0xffff0000    ; 017d4: v_and_b32_e32 v49, 0xffff0000, v27
    dd 0x36601eff, 0xffff0000    ; 017dc: v_and_b32_e32 v48, 0xffff0000, v15
    dd 0x366a3eff, 0xffff0000    ; 017e4: v_and_b32_e32 v53, 0xffff0000, v31
    dd 0x366826ff, 0xffff0000    ; 017ec: v_and_b32_e32 v52, 0xffff0000, v19
    dd 0xcc3d100f, 0x1a01e524    ; 017f4: v_fma_mix_f32_bf16 v15, v36, 1.0, 0 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1813, 0x1a01e524    ; 017fc: v_fma_mix_f32_bf16 v19, v36, 1.0, 0 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0x306e3890    ; 01804: v_lshlrev_b32_e32 v55, 16, v28
    dd 0x306c2090    ; 01808: v_lshlrev_b32_e32 v54, 16, v16
    dd 0x30764090    ; 0180c: v_lshlrev_b32_e32 v59, 16, v32
    dd 0x30742890    ; 01810: v_lshlrev_b32_e32 v58, 16, v20
    dd 0x367238ff, 0xffff0000    ; 01814: v_and_b32_e32 v57, 0xffff0000, v28
    dd 0x367020ff, 0xffff0000    ; 0181c: v_and_b32_e32 v56, 0xffff0000, v16
    dd 0x367a40ff, 0xffff0000    ; 01824: v_and_b32_e32 v61, 0xffff0000, v32
    dd 0x367828ff, 0xffff0000    ; 0182c: v_and_b32_e32 v60, 0xffff0000, v20
    dd 0xcc3d1010, 0x1a01e525    ; 01834: v_fma_mix_f32_bf16 v16, v37, 1.0, 0 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1814, 0x1a01e525    ; 0183c: v_fma_mix_f32_bf16 v20, v37, 1.0, 0 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0x304a3a90    ; 01844: v_lshlrev_b32_e32 v37, 16, v29
    dd 0x30482290    ; 01848: v_lshlrev_b32_e32 v36, 16, v17
    dd 0x30824290    ; 0184c: v_lshlrev_b32_e32 v65, 16, v33
    dd 0x30802a90    ; 01850: v_lshlrev_b32_e32 v64, 16, v21
    dd 0x367e3aff, 0xffff0000    ; 01854: v_and_b32_e32 v63, 0xffff0000, v29
    dd 0x367c22ff, 0xffff0000    ; 0185c: v_and_b32_e32 v62, 0xffff0000, v17
    dd 0x368642ff, 0xffff0000    ; 01864: v_and_b32_e32 v67, 0xffff0000, v33
    dd 0x36842aff, 0xffff0000    ; 0186c: v_and_b32_e32 v66, 0xffff0000, v21
    dd 0xcc3d1011, 0x1d11e516    ; 01874: v_fma_mix_f32_bf16 v17, v22, 1.0, v68 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1815, 0x1c89e516    ; 0187c: v_fma_mix_f32_bf16 v21, v22, 1.0, v34 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d100e, 0x1c39e517    ; 01884: v_fma_mix_f32_bf16 v14, v23, 1.0, v14 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1812, 0x1c49e517    ; 0188c: v_fma_mix_f32_bf16 v18, v23, 1.0, v18 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d100f, 0x1c3de518    ; 01894: v_fma_mix_f32_bf16 v15, v24, 1.0, v15 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1813, 0x1c4de518    ; 0189c: v_fma_mix_f32_bf16 v19, v24, 1.0, v19 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1010, 0x1c41e519    ; 018a4: v_fma_mix_f32_bf16 v16, v25, 1.0, v16 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1814, 0x1c51e519    ; 018ac: v_fma_mix_f32_bf16 v20, v25, 1.0, v20 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1011, 0x1c45e506    ; 018b4: v_fma_mix_f32_bf16 v17, v6, 1.0, v17 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1806, 0x1c55e506    ; 018bc: v_fma_mix_f32_bf16 v6, v6, 1.0, v21 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d100e, 0x1c39e507    ; 018c4: v_fma_mix_f32_bf16 v14, v7, 1.0, v14 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1807, 0x1c49e507    ; 018cc: v_fma_mix_f32_bf16 v7, v7, 1.0, v18 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d100f, 0x1c3de508    ; 018d4: v_fma_mix_f32_bf16 v15, v8, 1.0, v15 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1808, 0x1c4de508    ; 018dc: v_fma_mix_f32_bf16 v8, v8, 1.0, v19 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1010, 0x1c41e509    ; 018e4: v_fma_mix_f32_bf16 v16, v9, 1.0, v16 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1809, 0x1c51e509    ; 018ec: v_fma_mix_f32_bf16 v9, v9, 1.0, v20 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1011, 0x1c45e502    ; 018f4: v_fma_mix_f32_bf16 v17, v2, 1.0, v17 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1802, 0x1c19e502    ; 018fc: v_fma_mix_f32_bf16 v2, v2, 1.0, v6 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1006, 0x1c39e503    ; 01904: v_fma_mix_f32_bf16 v6, v3, 1.0, v14 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1803, 0x1c1de503    ; 0190c: v_fma_mix_f32_bf16 v3, v3, 1.0, v7 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1007, 0x1c3de504    ; 01914: v_fma_mix_f32_bf16 v7, v4, 1.0, v15 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1804, 0x1c21e504    ; 0191c: v_fma_mix_f32_bf16 v4, v4, 1.0, v8 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1008, 0x1c41e505    ; 01924: v_fma_mix_f32_bf16 v8, v5, 1.0, v16 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1805, 0x1c25e505    ; 0192c: v_fma_mix_f32_bf16 v5, v5, 1.0, v9 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xd76d0009, 0x02020511    ; 01934: v_cvt_pk_bf16_f32 v9, v17, v2
    dd 0xd76d0006, 0x02020706    ; 0193c: v_cvt_pk_bf16_f32 v6, v6, v3
    dd 0xd76d0007, 0x02020907    ; 01944: v_cvt_pk_bf16_f32 v7, v7, v4
    dd 0xaa8cff22, 0x00000060    ; 0194c: s_mul_u64 s[12:13], s[34:35], 0x60
    dd 0xd76d0008, 0x02020b08    ; 01954: v_cvt_pk_bf16_f32 v8, v8, v5
    dd 0x8b6a7e07    ; 0195c: s_and_b32 vcc_lo, s7, exec_lo
    dd 0xaab0ff22, 0x00002800    ; 01960: s_mul_u64 s[48:49], s[34:35], 0x2800
    dd 0xa98c0c40    ; 01968: s_add_nc_u64 s[12:13], s[64:65], s[12:13]
    dd 0xbf883f9f    ; 0196c: s_wait_alu depctr_va_vdst(3)
    dd 0xee05c00c, 0x0000000e, 0x00000001    ; 01970: global_load_b128 v[14:17], v1, s[12:13]
    dd 0xbf880f9f    ; 0197c: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850004    ; 01980: s_clause 0x4
    dd 0xee05c00c, 0x00000002, 0x00001001    ; 01984: global_load_b128 v[2:5], v1, s[12:13] offset:16
    dd 0xee05c00c, 0x00000014, 0x00003001    ; 01990: global_load_b128 v[20:23], v1, s[12:13] offset:48
    dd 0xee05c00c, 0x0000001c, 0x00002001    ; 0199c: global_load_b128 v[28:31], v1, s[12:13] offset:32
    dd 0xee05c00c, 0x00000018, 0x00005001    ; 019a8: global_load_b128 v[24:27], v1, s[12:13] offset:80
    dd 0xee05c00c, 0x00000020, 0x00004001    ; 019b4: global_load_b128 v[32:35], v1, s[12:13] offset:64
    dd 0xbfc00004    ; 019c0: s_wait_loadcnt 0x4
    dd 0xbfc50000    ; 019c4: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 019c8: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcc3d0001, 0x8a020509    ; 019cc: v_fma_mix_f32_bf16 v1, v9, v2, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d087a, 0x8a020509    ; 019d4: v_fma_mix_f32_bf16 v122, v9, v2, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d007b, 0x8a020709    ; 019dc: v_fma_mix_f32_bf16 v123, v9, v3, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d087c, 0x8a020709    ; 019e4: v_fma_mix_f32_bf16 v124, v9, v3, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d007d, 0x8a020909    ; 019ec: v_fma_mix_f32_bf16 v125, v9, v4, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d087e, 0x8a020909    ; 019f4: v_fma_mix_f32_bf16 v126, v9, v4, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d007f, 0x8a020b09    ; 019fc: v_fma_mix_f32_bf16 v127, v9, v5, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d0880, 0x8a020b09    ; 01a04: v_fma_mix_f32_bf16 v128, v9, v5, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d0081, 0x8a020506    ; 01a0c: v_fma_mix_f32_bf16 v129, v6, v2, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d0885, 0x8a020506    ; 01a14: v_fma_mix_f32_bf16 v133, v6, v2, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d0086, 0x8a020706    ; 01a1c: v_fma_mix_f32_bf16 v134, v6, v3, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d0887, 0x8a020706    ; 01a24: v_fma_mix_f32_bf16 v135, v6, v3, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d0088, 0x8a020906    ; 01a2c: v_fma_mix_f32_bf16 v136, v6, v4, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d0889, 0x8a020906    ; 01a34: v_fma_mix_f32_bf16 v137, v6, v4, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d008a, 0x8a020b06    ; 01a3c: v_fma_mix_f32_bf16 v138, v6, v5, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d088b, 0x8a020b06    ; 01a44: v_fma_mix_f32_bf16 v139, v6, v5, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d008c, 0x8a020507    ; 01a4c: v_fma_mix_f32_bf16 v140, v7, v2, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d088d, 0x8a020507    ; 01a54: v_fma_mix_f32_bf16 v141, v7, v2, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d008e, 0x8a020707    ; 01a5c: v_fma_mix_f32_bf16 v142, v7, v3, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d088f, 0x8a020707    ; 01a64: v_fma_mix_f32_bf16 v143, v7, v3, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d0090, 0x8a020907    ; 01a6c: v_fma_mix_f32_bf16 v144, v7, v4, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d0891, 0x8a020907    ; 01a74: v_fma_mix_f32_bf16 v145, v7, v4, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d0092, 0x8a020b07    ; 01a7c: v_fma_mix_f32_bf16 v146, v7, v5, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d0893, 0x8a020b07    ; 01a84: v_fma_mix_f32_bf16 v147, v7, v5, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d0094, 0x8a020508    ; 01a8c: v_fma_mix_f32_bf16 v148, v8, v2, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d0895, 0x8a020508    ; 01a94: v_fma_mix_f32_bf16 v149, v8, v2, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d0096, 0x8a020708    ; 01a9c: v_fma_mix_f32_bf16 v150, v8, v3, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d0897, 0x8a020708    ; 01aa4: v_fma_mix_f32_bf16 v151, v8, v3, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d0098, 0x8a020908    ; 01aac: v_fma_mix_f32_bf16 v152, v8, v4, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d0899, 0x8a020908    ; 01ab4: v_fma_mix_f32_bf16 v153, v8, v4, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d009a, 0x8a020b08    ; 01abc: v_fma_mix_f32_bf16 v154, v8, v5, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d089b, 0x8a020b08    ; 01ac4: v_fma_mix_f32_bf16 v155, v8, v5, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xbfc00000    ; 01acc: s_wait_loadcnt 0x0
    dd 0xca100118, 0x03020120    ; 01ad0: v_dual_mov_b32 v3, v24 :: v_dual_mov_b32 v2, v32
    dd 0xca10011c, 0x04040114    ; 01ad8: v_dual_mov_b32 v4, v28 :: v_dual_mov_b32 v5, v20
    dd 0xcf208121, 0x0000011d, 0x14000018    ; 01ae0: v_dual_mov_b32 v24, v33 :: v_dual_mov_b32 v20, v29
    dd 0xbf870223    ; 01aec: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0xcc284006, 0x1a025502    ; 01af0: v_pk_mul_f32 v[6:7], v[2:3], v[42:43]
    dd 0xcc284008, 0x1a025902    ; 01af8: v_pk_mul_f32 v[8:9], v[2:3], v[44:45]
    dd 0xcc284012, 0x1a024d04    ; 01b00: v_pk_mul_f32 v[18:19], v[4:5], v[38:39]
    dd 0xbf870004    ; 01b08: s_delay_alu instid0(VALU_DEP_4)
    dd 0xcc28401c, 0x1a025518    ; 01b0c: v_pk_mul_f32 v[28:29], v[24:25], v[42:43]
    dd 0xcc284020, 0x1a024d14    ; 01b14: v_pk_mul_f32 v[32:33], v[20:21], v[38:39]
    dd 0xcc284044, 0x1a025104    ; 01b1c: v_pk_mul_f32 v[68:69], v[4:5], v[40:41]
    dd 0xcc284046, 0x1a025918    ; 01b24: v_pk_mul_f32 v[70:71], v[24:25], v[44:45]
    dd 0xcc284048, 0x1a025114    ; 01b2c: v_pk_mul_f32 v[72:73], v[20:21], v[40:41]
    dd 0xcc28404a, 0x1a026502    ; 01b34: v_pk_mul_f32 v[74:75], v[2:3], v[50:51]
    dd 0xcc28404c, 0x1a025d04    ; 01b3c: v_pk_mul_f32 v[76:77], v[4:5], v[46:47]
    dd 0xcc284052, 0x1a026518    ; 01b44: v_pk_mul_f32 v[82:83], v[24:25], v[50:51]
    dd 0xcc284054, 0x1a025d14    ; 01b4c: v_pk_mul_f32 v[84:85], v[20:21], v[46:47]
    dd 0xcc284056, 0x1a026902    ; 01b54: v_pk_mul_f32 v[86:87], v[2:3], v[52:53]
    dd 0xcc284058, 0x1a026104    ; 01b5c: v_pk_mul_f32 v[88:89], v[4:5], v[48:49]
    dd 0xcc28405a, 0x1a026918    ; 01b64: v_pk_mul_f32 v[90:91], v[24:25], v[52:53]
    dd 0xcc28405c, 0x1a026114    ; 01b6c: v_pk_mul_f32 v[92:93], v[20:21], v[48:49]
    dd 0xcc28405e, 0x1a027502    ; 01b74: v_pk_mul_f32 v[94:95], v[2:3], v[58:59]
    dd 0xcc284060, 0x1a026d04    ; 01b7c: v_pk_mul_f32 v[96:97], v[4:5], v[54:55]
    dd 0xcc284062, 0x1a027518    ; 01b84: v_pk_mul_f32 v[98:99], v[24:25], v[58:59]
    dd 0xcc284064, 0x1a026d14    ; 01b8c: v_pk_mul_f32 v[100:101], v[20:21], v[54:55]
    dd 0xcc284066, 0x1a027902    ; 01b94: v_pk_mul_f32 v[102:103], v[2:3], v[60:61]
    dd 0xcc284068, 0x1a027104    ; 01b9c: v_pk_mul_f32 v[104:105], v[4:5], v[56:57]
    dd 0xcc28406a, 0x1a027918    ; 01ba4: v_pk_mul_f32 v[106:107], v[24:25], v[60:61]
    dd 0xcc28406c, 0x1a027114    ; 01bac: v_pk_mul_f32 v[108:109], v[20:21], v[56:57]
    dd 0xcc28406e, 0x1a028102    ; 01bb4: v_pk_mul_f32 v[110:111], v[2:3], v[64:65]
    dd 0xcc284070, 0x1a024904    ; 01bbc: v_pk_mul_f32 v[112:113], v[4:5], v[36:37]
    dd 0xcc284072, 0x1a028118    ; 01bc4: v_pk_mul_f32 v[114:115], v[24:25], v[64:65]
    dd 0xcc284074, 0x1a024914    ; 01bcc: v_pk_mul_f32 v[116:117], v[20:21], v[36:37]
    dd 0xcc284076, 0x1a028502    ; 01bd4: v_pk_mul_f32 v[118:119], v[2:3], v[66:67]
    dd 0xcc284078, 0x1a027d04    ; 01bdc: v_pk_mul_f32 v[120:121], v[4:5], v[62:63]
    dd 0xcc284018, 0x1a028518    ; 01be4: v_pk_mul_f32 v[24:25], v[24:25], v[66:67]
    dd 0xcc284014, 0x1a027d14    ; 01bec: v_pk_mul_f32 v[20:21], v[20:21], v[62:63]
    dd 0xc9082712, 0x02024320    ; 01bf4: v_dual_add_f32 v2, v18, v19 :: v_dual_add_f32 v3, v32, v33
    dd 0x06088b44    ; 01bfc: v_add_f32_e32 v4, v68, v69
    dd 0x060a9348    ; 01c00: v_add_f32_e32 v5, v72, v73
    dd 0xbf870213    ; 01c04: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xcf10414c, 0x004d0102, 0x02000612    ; 01c08: v_dual_add_f32 v18, v76, v77 :: v_dual_add_f32 v2, v2, v6
    dd 0x06063903    ; 01c14: v_add_f32_e32 v3, v3, v28
    dd 0xbf870193    ; 01c18: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xc9081104, 0x04048d05    ; 01c1c: v_dual_add_f32 v4, v4, v8 :: v_dual_add_f32 v5, v5, v70
    dd 0x060c9512    ; 01c24: v_add_f32_e32 v6, v18, v74
    dd 0xbf870193    ; 01c28: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xc9080f02, 0x02023b03    ; 01c2c: v_dual_add_f32 v2, v2, v7 :: v_dual_add_f32 v3, v3, v29
    dd 0xc9081304, 0x04048f05    ; 01c34: v_dual_add_f32 v4, v4, v9 :: v_dual_add_f32 v5, v5, v71
    dd 0xbf870193    ; 01c3c: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x060c9706    ; 01c40: v_add_f32_e32 v6, v6, v75
    dd 0xcf104102, 0x00010103, 0x03007b01    ; 01c44: v_dual_add_f32 v1, v2, v1 :: v_dual_add_f32 v3, v3, v123
    dd 0xbf870193    ; 01c50: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf104104, 0x007a0105, 0x04007c02    ; 01c54: v_dual_add_f32 v2, v4, v122 :: v_dual_add_f32 v4, v5, v124
    dd 0x060f0306    ; 01c60: v_add_f32_e32 v7, v6, v129
    dd 0x060aab54    ; 01c64: v_add_f32_e32 v5, v84, v85
    dd 0x0610b358    ; 01c68: v_add_f32_e32 v8, v88, v89
    dd 0xbf870224    ; 01c6c: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0xd76d0002, 0x02020501    ; 01c70: v_cvt_pk_bf16_f32 v2, v1, v2
    dd 0xd76d0006, 0x02020903    ; 01c78: v_cvt_pk_bf16_f32 v6, v3, v4
    dd 0xcf10415c, 0x005d0105, 0x03005201    ; 01c80: v_dual_add_f32 v1, v92, v93 :: v_dual_add_f32 v3, v5, v82
    dd 0xbf870214    ; 01c8c: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x0608ad08    ; 01c90: v_add_f32_e32 v4, v8, v86
    dd 0x364004ff, 0xffff0000    ; 01c94: v_and_b32_e32 v32, 0xffff0000, v2
    dd 0xbe8200ff, 0xffff0000    ; 01c9c: s_mov_b32 s2, 0xffff0000
    dd 0xbf8701b9    ; 01ca4: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(VALU_DEP_3)
    dd 0xcf452090, 0x00060002, 0x2140061d    ; 01ca8: v_dual_lshlrev_b32 v29, 16, v6 :: v_dual_bitop2_b32 v33, s2, v6 bitop3:0x40
    dd 0xc922a703, 0x031c0490    ; 01cb4: v_dual_add_f32 v3, v3, v83 :: v_dual_lshlrev_b32 v28, 16, v2
    dd 0x0624af04    ; 01cbc: v_add_f32_e32 v18, v4, v87
    dd 0xcc284004, 0x1a02410e    ; 01cc0: v_pk_mul_f32 v[4:5], v[14:15], v[32:33]
    dd 0x0602b501    ; 01cc8: v_add_f32_e32 v1, v1, v90
    dd 0xbf870214    ; 01ccc: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xcc284008, 0x1a02390e    ; 01cd0: v_pk_mul_f32 v[8:9], v[14:15], v[28:29]
    dd 0xcf104103, 0x00860112, 0x03008513    ; 01cd8: v_dual_add_f32 v19, v3, v134 :: v_dual_add_f32 v3, v18, v133
    dd 0xbf870193    ; 01ce4: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xc9080b04, 0x7a00b701    ; 01ce8: v_dual_add_f32 v122, v4, v5 :: v_dual_add_f32 v1, v1, v91
    dd 0x06f61308    ; 01cf0: v_add_f32_e32 v123, v8, v9
    dd 0x0608c360    ; 01cf4: v_add_f32_e32 v4, v96, v97
    dd 0xbf870214    ; 01cf8: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd76d0003, 0x02020707    ; 01cfc: v_cvt_pk_bf16_f32 v3, v7, v3
    dd 0xcf104164, 0x00650101, 0x01008705    ; 01d04: v_dual_add_f32 v5, v100, v101 :: v_dual_add_f32 v1, v1, v135
    dd 0x0610d368    ; 01d10: v_add_f32_e32 v8, v104, v105
    dd 0xbe8200ff, 0xffff0000    ; 01d14: s_mov_b32 s2, 0xffff0000
    dd 0xbf870483    ; 01d1c: s_delay_alu instid0(VALU_DEP_3) | instid1(SALU_CYCLE_1)
    dd 0xcf112104, 0x005e0002, 0x46400304    ; 01d20: v_dual_add_f32 v4, v4, v94 :: v_dual_bitop2_b32 v70, s2, v3 bitop3:0x40
    dd 0x30880690    ; 01d2c: v_lshlrev_b32_e32 v68, 16, v3
    dd 0xd76d0007, 0x02020313    ; 01d30: v_cvt_pk_bf16_f32 v7, v19, v1
    dd 0xbf870003    ; 01d38: s_delay_alu instid0(VALU_DEP_3)
    dd 0xc908c505, 0x0104bf04    ; 01d3c: v_dual_add_f32 v1, v5, v98 :: v_dual_add_f32 v4, v4, v95
    dd 0x060acd08    ; 01d44: v_add_f32_e32 v5, v8, v102
    dd 0xbe8200ff, 0xffff0000    ; 01d48: s_mov_b32 s2, 0xffff0000
    dd 0xbf870483    ; 01d50: s_delay_alu instid0(VALU_DEP_3) | instid1(SALU_CYCLE_1)
    dd 0xcf11216c, 0x006d0002, 0x47400712    ; 01d54: v_dual_add_f32 v18, v108, v109 :: v_dual_bitop2_b32 v71, s2, v7 bitop3:0x40
    dd 0xbf870233    ; 01d60: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(VALU_DEP_4)
    dd 0xcf444090, 0x00070104, 0x13008c45    ; 01d64: v_dual_lshlrev_b32 v69, 16, v7 :: v_dual_add_f32 v19, v4, v140
    dd 0x0602c701    ; 01d70: v_add_f32_e32 v1, v1, v99
    dd 0x0690cf05    ; 01d74: v_add_f32_e32 v72, v5, v103
    dd 0xcc284004, 0x1a028d0e    ; 01d78: v_pk_mul_f32 v[4:5], v[14:15], v[70:71]
    dd 0xbf870224    ; 01d80: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0xcc284008, 0x1a02890e    ; 01d84: v_pk_mul_f32 v[8:9], v[14:15], v[68:69]
    dd 0x0624d512    ; 01d8c: v_add_f32_e32 v18, v18, v106
    dd 0xc9091d01, 0x01491b48    ; 01d90: v_dual_add_f32 v1, v1, v142 :: v_dual_add_f32 v72, v72, v141
    dd 0xbf870194    ; 01d98: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x06f80b04    ; 01d9c: v_add_f32_e32 v124, v4, v5
    dd 0xcf104108, 0x00090112, 0x05006b81    ; 01da0: v_dual_add_f32 v129, v8, v9 :: v_dual_add_f32 v5, v18, v107
    dd 0x0610e370    ; 01dac: v_add_f32_e32 v8, v112, v113
    dd 0xbf870224    ; 01db0: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0xd76d0004, 0x02029113    ; 01db4: v_cvt_pk_bf16_f32 v4, v19, v72
    dd 0x0612eb74    ; 01dbc: v_add_f32_e32 v9, v116, v117
    dd 0xc908f378, 0x12051f05    ; 01dc0: v_dual_add_f32 v18, v120, v121 :: v_dual_add_f32 v5, v5, v143
    dd 0xbe8200ff, 0xffff0000    ; 01dc8: s_mov_b32 s2, 0xffff0000
    dd 0xbf870483    ; 01dd0: s_delay_alu instid0(VALU_DEP_3) | instid1(SALU_CYCLE_1)
    dd 0xcf112108, 0x006e0002, 0x4a400413    ; 01dd4: v_dual_add_f32 v19, v8, v110 :: v_dual_bitop2_b32 v74, s2, v4 bitop3:0x40
    dd 0xbf870193    ; 01de0: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xc922e509, 0x09480890    ; 01de4: v_dual_add_f32 v9, v9, v114 :: v_dual_lshlrev_b32 v72, 16, v4
    dd 0xd76d0008, 0x02020b01    ; 01dec: v_cvt_pk_bf16_f32 v8, v1, v5
    dd 0xbf870193    ; 01df4: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf104113, 0x006f0112, 0x05007601    ; 01df8: v_dual_add_f32 v1, v19, v111 :: v_dual_add_f32 v5, v18, v118
    dd 0xc9082b14, 0x4c08e709    ; 01e04: v_dual_add_f32 v76, v20, v21 :: v_dual_add_f32 v9, v9, v115
    dd 0xbe8200ff, 0xffff0000    ; 01e0c: s_mov_b32 s2, 0xffff0000
    dd 0xbf870483    ; 01e14: s_delay_alu instid0(VALU_DEP_3) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x00080002, 0x4b400849    ; 01e18: v_dual_lshlrev_b32 v73, 16, v8 :: v_dual_bitop2_b32 v75, s2, v8 bitop3:0x40
    dd 0xbf870233    ; 01e24: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(VALU_DEP_4)
    dd 0x06032901    ; 01e28: v_add_f32_e32 v1, v1, v148
    dd 0x060aef05    ; 01e2c: v_add_f32_e32 v5, v5, v119
    dd 0x06132d09    ; 01e30: v_add_f32_e32 v9, v9, v150
    dd 0xcc284012, 0x1a02950e    ; 01e34: v_pk_mul_f32 v[18:19], v[14:15], v[74:75]
    dd 0xcc284014, 0x1a02910e    ; 01e3c: v_pk_mul_f32 v[20:21], v[14:15], v[72:73]
    dd 0xbf8701a4    ; 01e44: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xc908314c, 0x18052b05    ; 01e48: v_dual_add_f32 v24, v76, v24 :: v_dual_add_f32 v5, v5, v149
    dd 0x7ea6031a    ; 01e50: v_mov_b32_e32 v83, v26
    dd 0xc9082712, 0x6e6e2b14    ; 01e54: v_dual_add_f32 v110, v18, v19 :: v_dual_add_f32 v111, v20, v21
    dd 0xbf870213    ; 01e5c: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x06283318    ; 01e60: v_add_f32_e32 v20, v24, v25
    dd 0xd76d0005, 0x02020b01    ; 01e64: v_cvt_pk_bf16_f32 v5, v1, v5
    dd 0xca100122, 0x52120116    ; 01e6c: v_dual_mov_b32 v82, v34 :: v_dual_mov_b32 v19, v22
    dd 0xbf870193    ; 01e74: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xca08011e, 0x12012f14    ; 01e78: v_dual_mov_b32 v18, v30 :: v_dual_add_f32 v1, v20, v151
    dd 0x36980aff, 0xffff0000    ; 01e80: v_and_b32_e32 v76, 0xffff0000, v5
    dd 0xbf870223    ; 01e88: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0xcc284014, 0x1a025552    ; 01e8c: v_pk_mul_f32 v[20:21], v[82:83], v[42:43]
    dd 0xcc284018, 0x1a025952    ; 01e94: v_pk_mul_f32 v[24:25], v[82:83], v[44:45]
    dd 0xcc284054, 0x1a024d12    ; 01e9c: v_pk_mul_f32 v[84:85], v[18:19], v[38:39]
    dd 0xcc284056, 0x1a025112    ; 01ea4: v_pk_mul_f32 v[86:87], v[18:19], v[40:41]
    dd 0xcc284058, 0x1a026552    ; 01eac: v_pk_mul_f32 v[88:89], v[82:83], v[50:51]
    dd 0xcc28405a, 0x1a025d12    ; 01eb4: v_pk_mul_f32 v[90:91], v[18:19], v[46:47]
    dd 0xcc28405c, 0x1a026952    ; 01ebc: v_pk_mul_f32 v[92:93], v[82:83], v[52:53]
    dd 0xcc28405e, 0x1a026112    ; 01ec4: v_pk_mul_f32 v[94:95], v[18:19], v[48:49]
    dd 0xcc284060, 0x1a027552    ; 01ecc: v_pk_mul_f32 v[96:97], v[82:83], v[58:59]
    dd 0xcc284062, 0x1a026d12    ; 01ed4: v_pk_mul_f32 v[98:99], v[18:19], v[54:55]
    dd 0xcc284064, 0x1a027952    ; 01edc: v_pk_mul_f32 v[100:101], v[82:83], v[60:61]
    dd 0xcc284066, 0x1a027112    ; 01ee4: v_pk_mul_f32 v[102:103], v[18:19], v[56:57]
    dd 0xcc284068, 0x1a028152    ; 01eec: v_pk_mul_f32 v[104:105], v[82:83], v[64:65]
    dd 0xcc28406a, 0x1a024912    ; 01ef4: v_pk_mul_f32 v[106:107], v[18:19], v[36:37]
    dd 0xcc28406c, 0x1a028552    ; 01efc: v_pk_mul_f32 v[108:109], v[82:83], v[66:67]
    dd 0xcc284052, 0x1a027d12    ; 01f04: v_pk_mul_f32 v[82:83], v[18:19], v[62:63]
    dd 0xc908ab54, 0x1212af56    ; 01f0c: v_dual_add_f32 v18, v84, v85 :: v_dual_add_f32 v19, v86, v87
    dd 0x062cb75a    ; 01f14: v_add_f32_e32 v22, v90, v91
    dd 0x0634bf5e    ; 01f18: v_add_f32_e32 v26, v94, v95
    dd 0x063cc762    ; 01f1c: v_add_f32_e32 v30, v98, v99
    dd 0xbf870004    ; 01f20: s_delay_alu instid0(VALU_DEP_4)
    dd 0x06242912    ; 01f24: v_add_f32_e32 v18, v18, v20
    dd 0x06263113    ; 01f28: v_add_f32_e32 v19, v19, v24
    dd 0x0628b116    ; 01f2c: v_add_f32_e32 v20, v22, v88
    dd 0x062cb91a    ; 01f30: v_add_f32_e32 v22, v26, v92
    dd 0x0630c11e    ; 01f34: v_add_f32_e32 v24, v30, v96
    dd 0x06242b12    ; 01f38: v_add_f32_e32 v18, v18, v21
    dd 0x06263313    ; 01f3c: v_add_f32_e32 v19, v19, v25
    dd 0x0628b314    ; 01f40: v_add_f32_e32 v20, v20, v89
    dd 0x062abb16    ; 01f44: v_add_f32_e32 v21, v22, v93
    dd 0x062cc318    ; 01f48: v_add_f32_e32 v22, v24, v97
    dd 0xbf870194    ; 01f4c: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xc908fb12, 0x1212fd13    ; 01f50: v_dual_add_f32 v18, v18, v125 :: v_dual_add_f32 v19, v19, v126
    dd 0xc9091114, 0x14151315    ; 01f58: v_dual_add_f32 v20, v20, v136 :: v_dual_add_f32 v21, v21, v137
    dd 0xbf870223    ; 01f60: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0x062d2116    ; 01f64: v_add_f32_e32 v22, v22, v144
    dd 0x0630cf66    ; 01f68: v_add_f32_e32 v24, v102, v103
    dd 0xd76d0012, 0x02022712    ; 01f6c: v_cvt_pk_bf16_f32 v18, v18, v19
    dd 0x0632d76a    ; 01f74: v_add_f32_e32 v25, v106, v107
    dd 0xd76d0013, 0x02022b14    ; 01f78: v_cvt_pk_bf16_f32 v19, v20, v21
    dd 0xd76d0009, 0x02020309    ; 01f80: v_cvt_pk_bf16_f32 v9, v9, v1
    dd 0xbe8200ff, 0xffff0000    ; 01f88: s_mov_b32 s2, 0xffff0000
    dd 0xbf8704a9    ; 01f90: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf112118, 0x00640002, 0x56401201    ; 01f94: v_dual_add_f32 v1, v24, v100 :: v_dual_bitop2_b32 v86, s2, v18 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 01fa0: s_mov_b32 s2, 0xffff0000
    dd 0xcf452090, 0x00120002, 0x22401354    ; 01fa8: v_dual_lshlrev_b32 v84, 16, v18 :: v_dual_bitop2_b32 v34, s2, v19 bitop3:0x40
    dd 0xbf8704b2    ; 01fb4: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xc922cb01, 0x011e2690    ; 01fb8: v_dual_add_f32 v1, v1, v101 :: v_dual_lshlrev_b32 v30, 16, v19
    dd 0xc908d119, 0x1414a752    ; 01fc0: v_dual_add_f32 v20, v25, v104 :: v_dual_add_f32 v21, v82, v83
    dd 0xbe8200ff, 0xffff0000    ; 01fc8: s_mov_b32 s2, 0xffff0000
    dd 0xcf452090, 0x00090002, 0x4d400953    ; 01fd0: v_dual_lshlrev_b32 v83, 16, v9 :: v_dual_bitop2_b32 v77, s2, v9 bitop3:0x40
    dd 0xbf870193    ; 01fdc: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x06032301    ; 01fe0: v_add_f32_e32 v1, v1, v145
    dd 0xc908d314, 0x1a14d915    ; 01fe4: v_dual_add_f32 v26, v20, v105 :: v_dual_add_f32 v21, v21, v108
    dd 0xbf870223    ; 01fec: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0xcc284018, 0x1a02990e    ; 01ff0: v_pk_mul_f32 v[24:25], v[14:15], v[76:77]
    dd 0x30a40a90    ; 01ff8: v_lshlrev_b32_e32 v82, 16, v5
    dd 0xd76d0014, 0x02020316    ; 01ffc: v_cvt_pk_bf16_f32 v20, v22, v1
    dd 0xbf870214    ; 02004: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xcf10411a, 0x00980115, 0x15006d01    ; 02008: v_dual_add_f32 v1, v26, v152 :: v_dual_add_f32 v21, v21, v109
    dd 0x06b83318    ; 02014: v_add_f32_e32 v92, v24, v25
    dd 0xbf8704a4    ; 02018: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcc28400e, 0x1a02a50e    ; 0201c: v_pk_mul_f32 v[14:15], v[14:15], v[82:83]
    dd 0xbe8200ff, 0xffff0000    ; 02024: s_mov_b32 s2, 0xffff0000
    dd 0xcf452090, 0x00140002, 0x5a401458    ; 0202c: v_dual_lshlrev_b32 v88, 16, v20 :: v_dual_bitop2_b32 v90, s2, v20 bitop3:0x40
    dd 0xc9113315, 0x151a0123    ; 02038: v_dual_add_f32 v21, v21, v153 :: v_dual_mov_b32 v26, v35
    dd 0xbf870113    ; 02040: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xc9101f0e, 0x5d16011f    ; 02044: v_dual_add_f32 v93, v14, v15 :: v_dual_mov_b32 v22, v31
    dd 0xd76d0015, 0x02022b01    ; 0204c: v_cvt_pk_bf16_f32 v21, v1, v21
    dd 0xbf870223    ; 02054: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0xcc28400e, 0x1a02551a    ; 02058: v_pk_mul_f32 v[14:15], v[26:27], v[42:43]
    dd 0xcc284018, 0x1a02591a    ; 02060: v_pk_mul_f32 v[24:25], v[26:27], v[44:45]
    dd 0xcc284026, 0x1a024d16    ; 02068: v_pk_mul_f32 v[38:39], v[22:23], v[38:39]
    dd 0xcc284028, 0x1a025116    ; 02070: v_pk_mul_f32 v[40:41], v[22:23], v[40:41]
    dd 0xcc28402a, 0x1a02651a    ; 02078: v_pk_mul_f32 v[42:43], v[26:27], v[50:51]
    dd 0xcc28402c, 0x1a025d16    ; 02080: v_pk_mul_f32 v[44:45], v[22:23], v[46:47]
    dd 0xcc28402e, 0x1a02691a    ; 02088: v_pk_mul_f32 v[46:47], v[26:27], v[52:53]
    dd 0xcc284030, 0x1a026116    ; 02090: v_pk_mul_f32 v[48:49], v[22:23], v[48:49]
    dd 0xcc284032, 0x1a02751a    ; 02098: v_pk_mul_f32 v[50:51], v[26:27], v[58:59]
    dd 0xcc284034, 0x1a026d16    ; 020a0: v_pk_mul_f32 v[52:53], v[22:23], v[54:55]
    dd 0xcc284036, 0x1a02791a    ; 020a8: v_pk_mul_f32 v[54:55], v[26:27], v[60:61]
    dd 0xcc284038, 0x1a027116    ; 020b0: v_pk_mul_f32 v[56:57], v[22:23], v[56:57]
    dd 0xcc28403a, 0x1a02811a    ; 020b8: v_pk_mul_f32 v[58:59], v[26:27], v[64:65]
    dd 0xcc284024, 0x1a024916    ; 020c0: v_pk_mul_f32 v[36:37], v[22:23], v[36:37]
    dd 0xcc28401a, 0x1a02851a    ; 020c8: v_pk_mul_f32 v[26:27], v[26:27], v[66:67]
    dd 0xcc284016, 0x1a027d16    ; 020d0: v_pk_mul_f32 v[22:23], v[22:23], v[62:63]
    dd 0xcf104126, 0x00270128, 0x1f002901    ; 020d8: v_dual_add_f32 v1, v38, v39 :: v_dual_add_f32 v31, v40, v41
    dd 0x06465b2c    ; 020e4: v_add_f32_e32 v35, v44, v45
    dd 0x064c6330    ; 020e8: v_add_f32_e32 v38, v48, v49
    dd 0x064e6b34    ; 020ec: v_add_f32_e32 v39, v52, v53
    dd 0x06507338    ; 020f0: v_add_f32_e32 v40, v56, v57
    dd 0xcf104124, 0x00250116, 0x16001724    ; 020f4: v_dual_add_f32 v36, v36, v37 :: v_dual_add_f32 v22, v22, v23
    dd 0xc9081d01, 0x010e311f    ; 02100: v_dual_add_f32 v1, v1, v14 :: v_dual_add_f32 v14, v31, v24
    dd 0x062e5523    ; 02108: v_add_f32_e32 v23, v35, v42
    dd 0x06305d26    ; 0210c: v_add_f32_e32 v24, v38, v46
    dd 0x063e6527    ; 02110: v_add_f32_e32 v31, v39, v50
    dd 0x06466d28    ; 02114: v_add_f32_e32 v35, v40, v54
    dd 0x06487524    ; 02118: v_add_f32_e32 v36, v36, v58
    dd 0xc9083516, 0x16001f01    ; 0211c: v_dual_add_f32 v22, v22, v26 :: v_dual_add_f32 v1, v1, v15
    dd 0xc908330e, 0x0e0e5717    ; 02124: v_dual_add_f32 v14, v14, v25 :: v_dual_add_f32 v15, v23, v43
    dd 0x062e5f18    ; 0212c: v_add_f32_e32 v23, v24, v47
    dd 0x0630671f    ; 02130: v_add_f32_e32 v24, v31, v51
    dd 0x06326f23    ; 02134: v_add_f32_e32 v25, v35, v55
    dd 0x06347724    ; 02138: v_add_f32_e32 v26, v36, v59
    dd 0x062c3716    ; 0213c: v_add_f32_e32 v22, v22, v27
    dd 0xc908ff01, 0x010f010e    ; 02140: v_dual_add_f32 v1, v1, v127 :: v_dual_add_f32 v14, v14, v128
    dd 0x061f150f    ; 02148: v_add_f32_e32 v15, v15, v138
    dd 0xc9091717, 0x17192518    ; 0214c: v_dual_add_f32 v23, v23, v139 :: v_dual_add_f32 v24, v24, v146
    dd 0xcf104119, 0x0093011a, 0x1b009a19    ; 02154: v_dual_add_f32 v25, v25, v147 :: v_dual_add_f32 v27, v26, v154
    dd 0x063f3716    ; 02160: v_add_f32_e32 v31, v22, v155
    dd 0xd76d0016, 0x02021d01    ; 02164: v_cvt_pk_bf16_f32 v22, v1, v14
    dd 0xbf870214    ; 0216c: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd76d0017, 0x02022f0f    ; 02170: v_cvt_pk_bf16_f32 v23, v15, v23
    dd 0xd76d0018, 0x02023318    ; 02178: v_cvt_pk_bf16_f32 v24, v24, v25
    dd 0x36342aff, 0xffff0000    ; 02180: v_and_b32_e32 v26, 0xffff0000, v21
    dd 0xd76d0019, 0x02023f1b    ; 02188: v_cvt_pk_bf16_f32 v25, v27, v31
    dd 0xbe8200ff, 0xffff0000    ; 02190: s_mov_b32 s2, 0xffff0000
    dd 0xbf8704a9    ; 02198: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x00160002, 0x57401655    ; 0219c: v_dual_lshlrev_b32 v85, 16, v22 :: v_dual_bitop2_b32 v87, s2, v22 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 021a8: s_mov_b32 s2, 0xffff0000
    dd 0xcf452090, 0x00170002, 0x2340171f    ; 021b0: v_dual_lshlrev_b32 v31, 16, v23 :: v_dual_bitop2_b32 v35, s2, v23 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 021bc: s_mov_b32 s2, 0xffff0000
    dd 0xbf8704a9    ; 021c4: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x00180002, 0x5b401859    ; 021c8: v_dual_lshlrev_b32 v89, 16, v24 :: v_dual_bitop2_b32 v91, s2, v24 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 021d4: s_mov_b32 s2, 0xffff0000
    dd 0xcf452090, 0x00190002, 0x1b401925    ; 021dc: v_dual_lshlrev_b32 v37, 16, v25 :: v_dual_bitop2_b32 v27, s2, v25 bitop3:0x40
    dd 0x30482a90    ; 021e8: v_lshlrev_b32_e32 v36, 16, v21
    dd 0xcc28400e, 0x1a02ad10    ; 021ec: v_pk_mul_f32 v[14:15], v[16:17], v[86:87]
    dd 0xcc284026, 0x1a02a910    ; 021f4: v_pk_mul_f32 v[38:39], v[16:17], v[84:85]
    dd 0xcc284028, 0x1a024510    ; 021fc: v_pk_mul_f32 v[40:41], v[16:17], v[34:35]
    dd 0xcc28402a, 0x1a023d10    ; 02204: v_pk_mul_f32 v[42:43], v[16:17], v[30:31]
    dd 0xcc28402c, 0x1a02b510    ; 0220c: v_pk_mul_f32 v[44:45], v[16:17], v[90:91]
    dd 0xcc28402e, 0x1a02b110    ; 02214: v_pk_mul_f32 v[46:47], v[16:17], v[88:89]
    dd 0xcc284030, 0x1a023510    ; 0221c: v_pk_mul_f32 v[48:49], v[16:17], v[26:27]
    dd 0xcc284010, 0x1a024910    ; 02224: v_pk_mul_f32 v[16:17], v[16:17], v[36:37]
    dd 0x06021d7a    ; 0222c: v_add_f32_e32 v1, v122, v14
    dd 0xcf10417b, 0x0026017c, 0x2600280e    ; 02230: v_dual_add_f32 v14, v123, v38 :: v_dual_add_f32 v38, v124, v40
    dd 0xcf104181, 0x002a016e, 0x2a002c28    ; 0223c: v_dual_add_f32 v40, v129, v42 :: v_dual_add_f32 v42, v110, v44
    dd 0xcf10416f, 0x002e015c, 0x2e00302c    ; 02248: v_dual_add_f32 v44, v111, v46 :: v_dual_add_f32 v46, v92, v48
    dd 0x0620215d    ; 02254: v_add_f32_e32 v16, v93, v16
    dd 0x06021f01    ; 02258: v_add_f32_e32 v1, v1, v15
    dd 0x061c4f0e    ; 0225c: v_add_f32_e32 v14, v14, v39
    dd 0xc9085326, 0x0f265728    ; 02260: v_dual_add_f32 v15, v38, v41 :: v_dual_add_f32 v38, v40, v43
    dd 0xc9085b2a, 0x27285f2c    ; 02268: v_dual_add_f32 v39, v42, v45 :: v_dual_add_f32 v40, v44, v47
    dd 0x0652632e    ; 02270: v_add_f32_e32 v41, v46, v49
    dd 0x06222310    ; 02274: v_add_f32_e32 v17, v16, v17
    dd 0xd76d000e, 0x0202030e    ; 02278: v_cvt_pk_bf16_f32 v14, v14, v1
    dd 0xd76d000f, 0x02021f26    ; 02280: v_cvt_pk_bf16_f32 v15, v38, v15
    dd 0xd76d0010, 0x02024f28    ; 02288: v_cvt_pk_bf16_f32 v16, v40, v39
    dd 0xbf870004    ; 02290: s_delay_alu instid0(VALU_DEP_4)
    dd 0xd76d0011, 0x02025311    ; 02294: v_cvt_pk_bf16_f32 v17, v17, v41
    dd 0xbfa30016    ; 0229c: s_cbranch_vccz 22
    dd 0xa98c101a    ; 022a0: s_add_nc_u64 s[12:13], s[26:27], s[16:17]
    dd 0xa98e3016    ; 022a4: s_add_nc_u64 s[14:15], s[22:23], s[48:49]
    dd 0x504c9c0c    ; 022a8: v_add_nc_u64_e32 v[38:39], s[12:13], v[78:79]
    dd 0x50509c0e    ; 022ac: v_add_nc_u64_e32 v[40:41], s[14:15], v[78:79]
    dd 0xbf881f9f    ; 022b0: s_wait_alu depctr_va_vdst(1)
    dd 0xbf850003    ; 022b4: s_clause 0x3
    dd 0xee07407c, 0x01000000, 0x00000026    ; 022b8: global_store_b128 v[38:39], v[2:5], off
    dd 0xee07407c, 0x03000000, 0x00280026    ; 022c4: global_store_b128 v[38:39], v[6:9], off offset:10240
    dd 0xee07407c, 0x09000000, 0x00500026    ; 022d0: global_store_b128 v[38:39], v[18:21], off offset:20480
    dd 0xee07407c, 0x0b000000, 0x00780026    ; 022dc: global_store_b128 v[38:39], v[22:25], off offset:30720
    dd 0xbf880f9f    ; 022e8: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x07000000, 0x00000028    ; 022ec: global_store_b128 v[40:41], v[14:17], off
    dd 0xbfc50001    ; 022f8: s_wait_xcnt 0x1
    dd 0xbf88ff87    ; 022fc: s_wait_alu depctr_vm_vsrc(1)
    dd 0xc8c64120, 0x01264321    ; 02300: v_dual_mul_f32 v1, v32, v32 :: v_dual_mul_f32 v38, v33, v33
    dd 0xbfc50000    ; 02308: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 0230c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xc8c6ad56, 0x2728af57    ; 02310: v_dual_mul_f32 v39, v86, v86 :: v_dual_mul_f32 v40, v87, v87
    dd 0xc8c6391c, 0x292a3b1d    ; 02318: v_dual_mul_f32 v41, v28, v28 :: v_dual_mul_f32 v42, v29, v29
    dd 0xc8c6a954, 0x2b2cab55    ; 02320: v_dual_mul_f32 v43, v84, v84 :: v_dual_mul_f32 v44, v85, v85
    dd 0xc8c68d46, 0x2d2e8f47    ; 02328: v_dual_mul_f32 v45, v70, v70 :: v_dual_mul_f32 v46, v71, v71
    dd 0xc8c64522, 0x22224723    ; 02330: v_dual_mul_f32 v34, v34, v34 :: v_dual_mul_f32 v35, v35, v35
    dd 0xc8c68944, 0x2f308b45    ; 02338: v_dual_mul_f32 v47, v68, v68 :: v_dual_mul_f32 v48, v69, v69
    dd 0xc8c63d1e, 0x31323f1f    ; 02340: v_dual_mul_f32 v49, v30, v30 :: v_dual_mul_f32 v50, v31, v31
    dd 0xc8c6954a, 0x3334974b    ; 02348: v_dual_mul_f32 v51, v74, v74 :: v_dual_mul_f32 v52, v75, v75
    dd 0xc8c6b55a, 0x3536b75b    ; 02350: v_dual_mul_f32 v53, v90, v90 :: v_dual_mul_f32 v54, v91, v91
    dd 0xc8c69148, 0x37389349    ; 02358: v_dual_mul_f32 v55, v72, v72 :: v_dual_mul_f32 v56, v73, v73
    dd 0xc8c6b158, 0x393ab359    ; 02360: v_dual_mul_f32 v57, v88, v88 :: v_dual_mul_f32 v58, v89, v89
    dd 0xcf451090, 0x00100090, 0x1c000e1d    ; 02368: v_dual_lshlrev_b32 v29, 16, v16 :: v_dual_lshlrev_b32 v28, 16, v14
    dd 0x363e20ff, 0xffff0000    ; 02374: v_and_b32_e32 v31, 0xffff0000, v16
    dd 0x363c1cff, 0xffff0000    ; 0237c: v_and_b32_e32 v30, 0xffff0000, v14
    dd 0xc8c6994c, 0x3b3c9b4d    ; 02384: v_dual_mul_f32 v59, v76, v76 :: v_dual_mul_f32 v60, v77, v77
    dd 0xc8c6351a, 0x3d3e371b    ; 0238c: v_dual_mul_f32 v61, v26, v26 :: v_dual_mul_f32 v62, v27, v27
    dd 0xc8c6a552, 0x3f40a753    ; 02394: v_dual_mul_f32 v63, v82, v82 :: v_dual_mul_f32 v64, v83, v83
    dd 0xc8c64924, 0x24244b25    ; 0239c: v_dual_mul_f32 v36, v36, v36 :: v_dual_mul_f32 v37, v37, v37
    dd 0xcf451090, 0x00110090, 0x1a000f1b    ; 023a4: v_dual_lshlrev_b32 v27, 16, v17 :: v_dual_lshlrev_b32 v26, 16, v15
    dd 0x364222ff, 0xffff0000    ; 023b0: v_and_b32_e32 v33, 0xffff0000, v17
    dd 0xbe8200ff, 0xffff0000    ; 023b8: s_mov_b32 s2, 0xffff0000
    dd 0xbf870009    ; 023c0: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf112101, 0x00290002, 0x20400f01    ; 023c4: v_dual_add_f32 v1, v1, v41 :: v_dual_bitop2_b32 v32, s2, v15 bitop3:0x40
    dd 0x06525f2d    ; 023d0: v_add_f32_e32 v41, v45, v47
    dd 0x065a6f33    ; 023d4: v_add_f32_e32 v45, v51, v55
    dd 0xcc28401c, 0x1a02391c    ; 023d8: v_pk_mul_f32 v[28:29], v[28:29], v[28:29]
    dd 0xcc28401e, 0x1a023d1e    ; 023e0: v_pk_mul_f32 v[30:31], v[30:31], v[30:31]
    dd 0x065e7f3b    ; 023e8: v_add_f32_e32 v47, v59, v63
    dd 0xcc28401a, 0x1a02351a    ; 023ec: v_pk_mul_f32 v[26:27], v[26:27], v[26:27]
    dd 0xcc284020, 0x1a024120    ; 023f4: v_pk_mul_f32 v[32:33], v[32:33], v[32:33]
    dd 0x06025501    ; 023fc: v_add_f32_e32 v1, v1, v42
    dd 0x06526129    ; 02400: v_add_f32_e32 v41, v41, v48
    dd 0x0654712d    ; 02404: v_add_f32_e32 v42, v45, v56
    dd 0xcc29401c, 0x1a023d1c    ; 02408: v_pk_add_f32 v[28:29], v[28:29], v[30:31]
    dd 0x063c812f    ; 02410: v_add_f32_e32 v30, v47, v64
    dd 0xcc29401a, 0x1a02411a    ; 02414: v_pk_add_f32 v[26:27], v[26:27], v[32:33]
    dd 0x06020326    ; 0241c: v_add_f32_e32 v1, v38, v1
    dd 0xc908532e, 0x1f205534    ; 02420: v_dual_add_f32 v31, v46, v41 :: v_dual_add_f32 v32, v52, v42
    dd 0xbf870194    ; 02428: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x063c3d3c    ; 0242c: v_add_f32_e32 v30, v60, v30
    dd 0xcf20411c, 0x00000101, 0x01002b21    ; 02430: v_dual_mov_b32 v33, v28 :: v_dual_add_f32 v1, v1, v43
    dd 0xbf870193    ; 0243c: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x063e631f    ; 02440: v_add_f32_e32 v31, v31, v49
    dd 0xcf104120, 0x0039011e, 0x1e002420    ; 02444: v_dual_add_f32 v32, v32, v57 :: v_dual_add_f32 v30, v30, v36
    dd 0xbf870193    ; 02450: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x7e4202e9, 0x00000021    ; 02454: v_mov_b32_dpp v33, v33 dpp8:[0,0,0,0,0,0,0,0]
    dd 0xcf104127, 0x00010122, 0x1f001f01    ; 0245c: v_dual_add_f32 v1, v39, v1 :: v_dual_add_f32 v31, v34, v31
    dd 0xbf870193    ; 02468: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x06404135    ; 0246c: v_add_f32_e32 v32, v53, v32
    dd 0xc9083d3d, 0x1e204280    ; 02470: v_dual_add_f32 v30, v61, v30 :: v_dual_add_f32 v33, 0, v33
    dd 0xbf870113    ; 02478: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcf104101, 0x002c011f, 0x1f003201    ; 0247c: v_dual_add_f32 v1, v1, v44 :: v_dual_add_f32 v31, v31, v50
    dd 0xcf104120, 0x003a011e, 0x1e002520    ; 02488: v_dual_add_f32 v32, v32, v58 :: v_dual_add_f32 v30, v30, v37
    dd 0xbf870112    ; 02494: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcf20411d, 0x00000128, 0x24000122    ; 02498: v_dual_mov_b32 v34, v29 :: v_dual_add_f32 v36, v40, v1
    dd 0xc9083f23, 0x1f204136    ; 024a4: v_dual_add_f32 v31, v35, v31 :: v_dual_add_f32 v32, v54, v32
    dd 0xbf870193    ; 024ac: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x063c3d3e    ; 024b0: v_add_f32_e32 v30, v62, v30
    dd 0x7e4402e9, 0x00000022    ; 024b4: v_mov_b32_dpp v34, v34 dpp8:[0,0,0,0,0,0,0,0]
    dd 0xcf20811a, 0x0000011b, 0x23000001    ; 024bc: v_dual_mov_b32 v1, v26 :: v_dual_mov_b32 v35, v27
    dd 0xca10011c, 0x2526011d    ; 024c8: v_dual_mov_b32 v37, v28 :: v_dual_mov_b32 v38, v29
    dd 0xbf870193    ; 024d0: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x06424521    ; 024d4: v_add_f32_e32 v33, v33, v34
    dd 0x7e0202e9, 0x00000001    ; 024d8: v_mov_b32_dpp v1, v1 dpp8:[0,0,0,0,0,0,0,0]
    dd 0xbf870214    ; 024e0: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x7e4602e9, 0x00000023    ; 024e4: v_mov_b32_dpp v35, v35 dpp8:[0,0,0,0,0,0,0,0]
    dd 0x7e4a02e9, 0x24924925    ; 024ec: v_mov_b32_dpp v37, v37 dpp8:[1,1,1,1,1,1,1,1]
    dd 0x7e4c02e9, 0x24924926    ; 024f4: v_mov_b32_dpp v38, v38 dpp8:[1,1,1,1,1,1,1,1]
    dd 0xbf870194    ; 024fc: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xca08011a, 0x22000280    ; 02500: v_dual_mov_b32 v34, v26 :: v_dual_add_f32 v1, 0, v1
    dd 0xcf20411b, 0x00000121, 0x21002527    ; 02508: v_dual_mov_b32 v39, v27 :: v_dual_add_f32 v33, v33, v37
    dd 0x7e4a031c    ; 02514: v_mov_b32_e32 v37, v28
    dd 0xbf870213    ; 02518: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x7e4402e9, 0x24924922    ; 0251c: v_mov_b32_dpp v34, v34 dpp8:[1,1,1,1,1,1,1,1]
    dd 0x06024701    ; 02524: v_add_f32_e32 v1, v1, v35
    dd 0xbf8701d4    ; 02528: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_4) | instid1(VALU_DEP_3)
    dd 0x7e4e02e9, 0x24924927    ; 0252c: v_mov_b32_dpp v39, v39 dpp8:[1,1,1,1,1,1,1,1]
    dd 0x06424d21    ; 02534: v_add_f32_e32 v33, v33, v38
    dd 0x7e4a02e9, 0x49249225    ; 02538: v_mov_b32_dpp v37, v37 dpp8:[2,2,2,2,2,2,2,2]
    dd 0x7e46031d    ; 02540: v_mov_b32_e32 v35, v29
    dd 0xc9104501, 0x0122011a    ; 02544: v_dual_add_f32 v1, v1, v34 :: v_dual_mov_b32 v34, v26
    dd 0xca08011b, 0x26204b21    ; 0254c: v_dual_mov_b32 v38, v27 :: v_dual_add_f32 v33, v33, v37
    dd 0xbf870193    ; 02554: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x7e4602e9, 0x49249223    ; 02558: v_mov_b32_dpp v35, v35 dpp8:[2,2,2,2,2,2,2,2]
    dd 0x06024f01    ; 02560: v_add_f32_e32 v1, v1, v39
    dd 0xbf870214    ; 02564: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x7e4402e9, 0x49249222    ; 02568: v_mov_b32_dpp v34, v34 dpp8:[2,2,2,2,2,2,2,2]
    dd 0x7e4c02e9, 0x49249226    ; 02570: v_mov_b32_dpp v38, v38 dpp8:[2,2,2,2,2,2,2,2]
    dd 0xbf870224    ; 02578: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0xcf20411c, 0x00000121, 0x21002325    ; 0257c: v_dual_mov_b32 v37, v28 :: v_dual_add_f32 v33, v33, v35
    dd 0x7e46031d    ; 02588: v_mov_b32_e32 v35, v29
    dd 0xc9104501, 0x0122011a    ; 0258c: v_dual_add_f32 v1, v1, v34 :: v_dual_mov_b32 v34, v26
    dd 0xbf870223    ; 02594: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0x7e4a02e9, 0x6db6db25    ; 02598: v_mov_b32_dpp v37, v37 dpp8:[3,3,3,3,3,3,3,3]
    dd 0x7e4e031b    ; 025a0: v_mov_b32_e32 v39, v27
    dd 0x7e4602e9, 0x6db6db23    ; 025a4: v_mov_b32_dpp v35, v35 dpp8:[3,3,3,3,3,3,3,3]
    dd 0xbf870254    ; 025ac: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_4) | instid1(VALU_DEP_4)
    dd 0x06024d01    ; 025b0: v_add_f32_e32 v1, v1, v38
    dd 0x7e4402e9, 0x6db6db22    ; 025b4: v_mov_b32_dpp v34, v34 dpp8:[3,3,3,3,3,3,3,3]
    dd 0x06424b21    ; 025bc: v_add_f32_e32 v33, v33, v37
    dd 0x7e4e02e9, 0x6db6db27    ; 025c0: v_mov_b32_dpp v39, v39 dpp8:[3,3,3,3,3,3,3,3]
    dd 0xca10011c, 0x2526011d    ; 025c8: v_dual_mov_b32 v37, v28 :: v_dual_mov_b32 v38, v29
    dd 0x06024501    ; 025d0: v_add_f32_e32 v1, v1, v34
    dd 0xbf870194    ; 025d4: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xc9104721, 0x2122011a    ; 025d8: v_dual_add_f32 v33, v33, v35 :: v_dual_mov_b32 v34, v26
    dd 0x7e4a02e9, 0x92492425    ; 025e0: v_mov_b32_dpp v37, v37 dpp8:[4,4,4,4,4,4,4,4]
    dd 0xbf870214    ; 025e8: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x7e4c02e9, 0x92492426    ; 025ec: v_mov_b32_dpp v38, v38 dpp8:[4,4,4,4,4,4,4,4]
    dd 0xcf108101, 0x0027011b, 0x23000001    ; 025f4: v_dual_add_f32 v1, v1, v39 :: v_dual_mov_b32 v35, v27
    dd 0xbf870214    ; 02600: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x7e4402e9, 0x92492422    ; 02604: v_mov_b32_dpp v34, v34 dpp8:[4,4,4,4,4,4,4,4]
    dd 0xcf108121, 0x0025011c, 0x25000021    ; 0260c: v_dual_add_f32 v33, v33, v37 :: v_dual_mov_b32 v37, v28
    dd 0x7e4e031d    ; 02618: v_mov_b32_e32 v39, v29
    dd 0xbf870214    ; 0261c: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x7e4602e9, 0x92492423    ; 02620: v_mov_b32_dpp v35, v35 dpp8:[4,4,4,4,4,4,4,4]
    dd 0x06024501    ; 02628: v_add_f32_e32 v1, v1, v34
    dd 0xbf870234    ; 0262c: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_2) | instid1(VALU_DEP_4)
    dd 0x06424d21    ; 02630: v_add_f32_e32 v33, v33, v38
    dd 0x7e4a02e9, 0xb6db6d25    ; 02634: v_mov_b32_dpp v37, v37 dpp8:[5,5,5,5,5,5,5,5]
    dd 0x7e4e02e9, 0xb6db6d27    ; 0263c: v_mov_b32_dpp v39, v39 dpp8:[5,5,5,5,5,5,5,5]
    dd 0xca08011a, 0x22004701    ; 02644: v_dual_mov_b32 v34, v26 :: v_dual_add_f32 v1, v1, v35
    dd 0xbf870233    ; 0264c: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(VALU_DEP_4)
    dd 0xcf20411b, 0x00000121, 0x21002523    ; 02650: v_dual_mov_b32 v35, v27 :: v_dual_add_f32 v33, v33, v37
    dd 0x7e4a031c    ; 0265c: v_mov_b32_e32 v37, v28
    dd 0x7e3802e9, 0xffffff1c    ; 02660: v_mov_b32_dpp v28, v28 dpp8:[7,7,7,7,7,7,7,7]
    dd 0x7e4402e9, 0xb6db6d22    ; 02668: v_mov_b32_dpp v34, v34 dpp8:[5,5,5,5,5,5,5,5]
    dd 0xbf870004    ; 02670: s_delay_alu instid0(VALU_DEP_4)
    dd 0x7e4602e9, 0xb6db6d23    ; 02674: v_mov_b32_dpp v35, v35 dpp8:[5,5,5,5,5,5,5,5]
    dd 0x06424f21    ; 0267c: v_add_f32_e32 v33, v33, v39
    dd 0x7e4a02e9, 0xdb6db625    ; 02680: v_mov_b32_dpp v37, v37 dpp8:[6,6,6,6,6,6,6,6]
    dd 0x7e4c031d    ; 02688: v_mov_b32_e32 v38, v29
    dd 0x7e3a02e9, 0xffffff1d    ; 0268c: v_mov_b32_dpp v29, v29 dpp8:[7,7,7,7,7,7,7,7]
    dd 0xc9104501, 0x0122011a    ; 02694: v_dual_add_f32 v1, v1, v34 :: v_dual_mov_b32 v34, v26
    dd 0x7e3402e9, 0xffffff1a    ; 0269c: v_mov_b32_dpp v26, v26 dpp8:[7,7,7,7,7,7,7,7]
    dd 0xbf870224    ; 026a4: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0x7e4c02e9, 0xdb6db626    ; 026a8: v_mov_b32_dpp v38, v38 dpp8:[6,6,6,6,6,6,6,6]
    dd 0x06424b21    ; 026b0: v_add_f32_e32 v33, v33, v37
    dd 0x06024701    ; 026b4: v_add_f32_e32 v1, v1, v35
    dd 0x7e4402e9, 0xdb6db622    ; 026b8: v_mov_b32_dpp v34, v34 dpp8:[6,6,6,6,6,6,6,6]
    dd 0x7e46031b    ; 026c0: v_mov_b32_e32 v35, v27
    dd 0x7e3602e9, 0xffffff1b    ; 026c4: v_mov_b32_dpp v27, v27 dpp8:[7,7,7,7,7,7,7,7]
    dd 0xcf108121, 0x00260124, 0x25000021    ; 026cc: v_dual_add_f32 v33, v33, v38 :: v_dual_mov_b32 v37, v36
    dd 0xbf870214    ; 026d8: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x06024501    ; 026dc: v_add_f32_e32 v1, v1, v34
    dd 0x7e4602e9, 0xdb6db623    ; 026e0: v_mov_b32_dpp v35, v35 dpp8:[6,6,6,6,6,6,6,6]
    dd 0xbf870213    ; 026e8: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xcf204120, 0x00000121, 0x1c001c22    ; 026ec: v_dual_mov_b32 v34, v32 :: v_dual_add_f32 v28, v33, v28
    dd 0x7e4a02e9, 0x00000025    ; 026f8: v_mov_b32_dpp v37, v37 dpp8:[0,0,0,0,0,0,0,0]
    dd 0xbf870193    ; 02700: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf20411f, 0x00000101, 0x01002321    ; 02704: v_dual_mov_b32 v33, v31 :: v_dual_add_f32 v1, v1, v35
    dd 0x7e4402e9, 0x00000022    ; 02710: v_mov_b32_dpp v34, v34 dpp8:[0,0,0,0,0,0,0,0]
    dd 0xbf870214    ; 02718: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x06383b1c    ; 0271c: v_add_f32_e32 v28, v28, v29
    dd 0x063a4a80    ; 02720: v_add_f32_e32 v29, 0, v37
    dd 0xbf8701a4    ; 02724: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0x7e4202e9, 0x00000021    ; 02728: v_mov_b32_dpp v33, v33 dpp8:[0,0,0,0,0,0,0,0]
    dd 0xc9103501, 0x011a011e    ; 02730: v_dual_add_f32 v1, v1, v26 :: v_dual_mov_b32 v26, v30
    dd 0xcf204124, 0x0000011d, 0x1d002223    ; 02738: v_dual_mov_b32 v35, v36 :: v_dual_add_f32 v29, v29, v34
    dd 0xbf870192    ; 02744: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf104080, 0x00210101, 0x01001b21    ; 02748: v_dual_add_f32 v33, 0, v33 :: v_dual_add_f32 v1, v1, v27
    dd 0x7e3402e9, 0x0000001a    ; 02754: v_mov_b32_dpp v26, v26 dpp8:[0,0,0,0,0,0,0,0]
    dd 0xbf8701b3    ; 0275c: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(VALU_DEP_3)
    dd 0x7e4602e9, 0x24924923    ; 02760: v_mov_b32_dpp v35, v35 dpp8:[1,1,1,1,1,1,1,1]
    dd 0x8c028246    ; 02768: s_or_b32 s2, s70, 2
    dd 0x7e360320    ; 0276c: v_mov_b32_e32 v27, v32
    dd 0xc908031c, 0x011a3521    ; 02770: v_dual_add_f32 v1, v28, v1 :: v_dual_add_f32 v26, v33, v26
    dd 0xbf8701a3    ; 02778: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0x0638471d    ; 0277c: v_add_f32_e32 v28, v29, v35
    dd 0xbe930080    ; 02780: s_mov_b32 s19, 0
    dd 0x7e3602e9, 0x2492491b    ; 02784: v_mov_b32_dpp v27, v27 dpp8:[1,1,1,1,1,1,1,1]
    dd 0x7e3a031f    ; 0278c: v_mov_b32_e32 v29, v31
    dd 0xbf044802    ; 02790: s_cmp_lt_i32 s2, s72
    dd 0x7e42031e    ; 02794: v_mov_b32_e32 v33, v30
    dd 0x982380c1    ; 02798: s_cselect_b32 s35, -1, 0
    dd 0x0636371c    ; 0279c: v_add_f32_e32 v27, v28, v27
    dd 0x7e3a02e9, 0x2492491d    ; 027a0: v_mov_b32_dpp v29, v29 dpp8:[1,1,1,1,1,1,1,1]
    dd 0x7e380324    ; 027a8: v_mov_b32_e32 v28, v36
    dd 0x7e4202e9, 0x24924921    ; 027ac: v_mov_b32_dpp v33, v33 dpp8:[1,1,1,1,1,1,1,1]
    dd 0x89344502    ; 027b4: s_min_i32 s52, s2, s69
    dd 0xbf870193    ; 027b8: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf204120, 0x0000011a, 0x1a001d22    ; 027bc: v_dual_mov_b32 v34, v32 :: v_dual_add_f32 v26, v26, v29
    dd 0x7e3802e9, 0x4924921c    ; 027c8: v_mov_b32_dpp v28, v28 dpp8:[2,2,2,2,2,2,2,2]
    dd 0x8c058346    ; 027d0: s_or_b32 s5, s70, 3
    dd 0x7e3a031f    ; 027d4: v_mov_b32_e32 v29, v31
    dd 0xbf870193    ; 027d8: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x7e4402e9, 0x49249222    ; 027dc: v_mov_b32_dpp v34, v34 dpp8:[2,2,2,2,2,2,2,2]
    dd 0xc908431a, 0x1a1a391b    ; 027e4: v_dual_add_f32 v26, v26, v33 :: v_dual_add_f32 v27, v27, v28
    dd 0x8c8cfe0a, 0x00000000, 0xfe000000    ; 027ec: s_or_b64 s[12:13], s[10:11], 0xfe00000000000000
    dd 0xbf8701c3    ; 027f8: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_3) | instid1(VALU_DEP_3)
    dd 0x7e3a02e9, 0x4924921d    ; 027fc: v_mov_b32_dpp v29, v29 dpp8:[2,2,2,2,2,2,2,2]
    dd 0x7e38031e    ; 02804: v_mov_b32_e32 v28, v30
    dd 0x89324505    ; 02808: s_min_i32 s50, s5, s69
    dd 0xcf10811b, 0x00220124, 0x2100001b    ; 0280c: v_dual_add_f32 v27, v27, v34 :: v_dual_mov_b32 v33, v36
    dd 0x06343b1a    ; 02818: v_add_f32_e32 v26, v26, v29
    dd 0xbf870003    ; 0281c: s_delay_alu instid0(VALU_DEP_3)
    dd 0x7e3802e9, 0x4924921c    ; 02820: v_mov_b32_dpp v28, v28 dpp8:[2,2,2,2,2,2,2,2]
    dd 0x86359f34    ; 02828: s_ashr_i32 s53, s52, 31
    dd 0x7e3a0320    ; 0282c: v_mov_b32_e32 v29, v32
    dd 0x7e4202e9, 0x6db6db21    ; 02830: v_mov_b32_dpp v33, v33 dpp8:[3,3,3,3,3,3,3,3]
    dd 0x96094434    ; 02838: s_mul_i32 s9, s52, s68
    dd 0xcf10811a, 0x001c011f, 0x1c00001a    ; 0283c: v_dual_add_f32 v26, v26, v28 :: v_dual_mov_b32 v28, v31
    dd 0xbf870193    ; 02848: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x7e3a02e9, 0x6db6db1d    ; 0284c: v_mov_b32_dpp v29, v29 dpp8:[3,3,3,3,3,3,3,3]
    dd 0x0636431b    ; 02854: v_add_f32_e32 v27, v27, v33
    dd 0xaa8eff34, 0x00005000    ; 02858: s_mul_u64 s[14:15], s[52:53], 0x5000
    dd 0x7e42031e    ; 02860: v_mov_b32_e32 v33, v30
    dd 0x7e3802e9, 0x6db6db1c    ; 02864: v_mov_b32_dpp v28, v28 dpp8:[3,3,3,3,3,3,3,3]
    dd 0x81093a09    ; 0286c: s_add_co_i32 s9, s9, s58
    dd 0xcf10811b, 0x001d0124, 0x1d00001b    ; 02870: v_dual_add_f32 v27, v27, v29 :: v_dual_mov_b32 v29, v36
    dd 0xbf870193    ; 0287c: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x7e4202e9, 0x6db6db21    ; 02880: v_mov_b32_dpp v33, v33 dpp8:[3,3,3,3,3,3,3,3]
    dd 0x0634391a    ; 02888: v_add_f32_e32 v26, v26, v28
    dd 0x86339f32    ; 0288c: s_ashr_i32 s51, s50, 31
    dd 0x7e380320    ; 02890: v_mov_b32_e32 v28, v32
    dd 0x7e3a02e9, 0x9249241d    ; 02894: v_mov_b32_dpp v29, v29 dpp8:[4,4,4,4,4,4,4,4]
    dd 0x96124432    ; 0289c: s_mul_i32 s18, s50, s68
    dd 0xc910431a, 0x1a20011f    ; 028a0: v_dual_add_f32 v26, v26, v33 :: v_dual_mov_b32 v33, v31
    dd 0xbf870193    ; 028a8: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x7e3802e9, 0x9249241c    ; 028ac: v_mov_b32_dpp v28, v28 dpp8:[4,4,4,4,4,4,4,4]
    dd 0x06363b1b    ; 028b4: v_add_f32_e32 v27, v27, v29
    dd 0xaa90ff32, 0x00005000    ; 028b8: s_mul_u64 s[16:17], s[50:51], 0x5000
    dd 0x7e3a031e    ; 028c0: v_mov_b32_e32 v29, v30
    dd 0x7e4202e9, 0x92492421    ; 028c4: v_mov_b32_dpp v33, v33 dpp8:[4,4,4,4,4,4,4,4]
    dd 0x811c3a12    ; 028cc: s_add_co_i32 s28, s18, s58
    dd 0xc910391b, 0x1b1c0124    ; 028d0: v_dual_add_f32 v27, v27, v28 :: v_dual_mov_b32 v28, v36
    dd 0xbf870193    ; 028d8: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x7e3a02e9, 0x9249241d    ; 028dc: v_mov_b32_dpp v29, v29 dpp8:[4,4,4,4,4,4,4,4]
    dd 0x0634431a    ; 028e4: v_add_f32_e32 v26, v26, v33
    dd 0xa98e3a0e    ; 028e8: s_add_nc_u64 s[14:15], s[14:15], s[58:59]
    dd 0x7e420320    ; 028ec: v_mov_b32_e32 v33, v32
    dd 0x7e3802e9, 0xb6db6d1c    ; 028f0: v_mov_b32_dpp v28, v28 dpp8:[5,5,5,5,5,5,5,5]
    dd 0x84c4810e    ; 028f8: s_lshl_b64 s[68:69], s[14:15], 1
    dd 0xc9103b1a, 0x1a1c011f    ; 028fc: v_dual_add_f32 v26, v26, v29 :: v_dual_mov_b32 v29, v31
    dd 0xbf870193    ; 02904: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x7e4202e9, 0xb6db6d21    ; 02908: v_mov_b32_dpp v33, v33 dpp8:[5,5,5,5,5,5,5,5]
    dd 0x0636391b    ; 02910: v_add_f32_e32 v27, v27, v28
    dd 0xbf88ef9f    ; 02914: s_wait_alu depctr_va_vdst(14)
    dd 0xdb7c2c20, 0x00001283    ; 02918: ds_store_b128 v131, v[18:21] offset:11296
    dd 0xdb7c2a20, 0x00000683    ; 02920: ds_store_b128 v131, v[6:9] offset:10784
    dd 0x7e3a02e9, 0xb6db6d1d    ; 02928: v_mov_b32_dpp v29, v29 dpp8:[5,5,5,5,5,5,5,5]
    dd 0xdb7c2820, 0x00000283    ; 02930: ds_store_b128 v131, v[2:5] offset:10272
    dd 0xbf88ff83    ; 02938: s_wait_alu depctr_vm_vsrc(0)
    dd 0x0604431b    ; 0293c: v_add_f32_e32 v2, v27, v33
    dd 0xdb7c2820, 0x00001684    ; 02940: ds_store_b128 v132, v[22:25] offset:10272
    dd 0xa98e3a10    ; 02948: s_add_nc_u64 s[14:15], s[16:17], s[58:59]
    dd 0x06063b1a    ; 0294c: v_add_f32_e32 v3, v26, v29
    dd 0x7e08031e    ; 02950: v_mov_b32_e32 v4, v30
    dd 0xa9904418    ; 02954: s_add_nc_u64 s[16:17], s[24:25], s[68:69]
    dd 0x7e0a0324    ; 02958: v_mov_b32_e32 v5, v36
    dd 0x7e4802e9, 0xffffff24    ; 0295c: v_mov_b32_dpp v36, v36 dpp8:[7,7,7,7,7,7,7,7]
    dd 0x84b6810e    ; 02964: s_lshl_b64 s[54:55], s[14:15], 1
    dd 0x7e0802e9, 0xb6db6d04    ; 02968: v_mov_b32_dpp v4, v4 dpp8:[5,5,5,5,5,5,5,5]
    dd 0x7e0c0320    ; 02970: v_mov_b32_e32 v6, v32
    dd 0x7e4002e9, 0xffffff20    ; 02974: v_mov_b32_dpp v32, v32 dpp8:[7,7,7,7,7,7,7,7]
    dd 0x7e0a02e9, 0xdb6db605    ; 0297c: v_mov_b32_dpp v5, v5 dpp8:[6,6,6,6,6,6,6,6]
    dd 0xbf034802    ; 02984: s_cmp_ge_i32 s2, s72
    dd 0x06060903    ; 02988: v_add_f32_e32 v3, v3, v4
    dd 0x7e0c02e9, 0xdb6db606    ; 0298c: v_mov_b32_dpp v6, v6 dpp8:[6,6,6,6,6,6,6,6]
    dd 0x7e08031f    ; 02994: v_mov_b32_e32 v4, v31
    dd 0x7e3e02e9, 0xffffff1f    ; 02998: v_mov_b32_dpp v31, v31 dpp8:[7,7,7,7,7,7,7,7]
    dd 0x06040b02    ; 029a0: v_add_f32_e32 v2, v2, v5
    dd 0xa98e3618    ; 029a4: s_add_nc_u64 s[14:15], s[24:25], s[54:55]
    dd 0x7e0a031e    ; 029a8: v_mov_b32_e32 v5, v30
    dd 0x7e3c02e9, 0xffffff1e    ; 029ac: v_mov_b32_dpp v30, v30 dpp8:[7,7,7,7,7,7,7,7]
    dd 0x7e0802e9, 0xdb6db604    ; 029b4: v_mov_b32_dpp v4, v4 dpp8:[6,6,6,6,6,6,6,6]
    dd 0x06040d02    ; 029bc: v_add_f32_e32 v2, v2, v6
    dd 0xbf870194    ; 029c0: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x7e0a02e9, 0xdb6db605    ; 029c4: v_mov_b32_dpp v5, v5 dpp8:[6,6,6,6,6,6,6,6]
    dd 0x06060903    ; 029cc: v_add_f32_e32 v3, v3, v4
    dd 0xbf870091    ; 029d0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xc9084902, 0x02020b03    ; 029d4: v_dual_add_f32 v2, v2, v36 :: v_dual_add_f32 v3, v3, v5
    dd 0xc9084102, 0x02023f03    ; 029dc: v_dual_add_f32 v2, v2, v32 :: v_dual_add_f32 v3, v3, v31
    dd 0xbf870091    ; 029e4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06063d03    ; 029e8: v_add_f32_e32 v3, v3, v30
    dd 0x06040702    ; 029ec: v_add_f32_e32 v2, v2, v3
    dd 0xbf880f9f    ; 029f0: s_wait_alu depctr_va_vdst(0)
    dd 0x50109c10    ; 029f4: v_add_nc_u64_e32 v[8:9], s[16:17], v[78:79]
    dd 0x50a49c0e    ; 029f8: v_add_nc_u64_e32 v[82:83], s[14:15], v[78:79]
    dd 0xbe900004    ; 029fc: s_mov_b32 s16, s4
    dd 0xbe91001d    ; 02a00: s_mov_b32 s17, s29
    dd 0xbea40006    ; 02a04: s_mov_b32 s36, s6
    dd 0xbea70013    ; 02a08: s_mov_b32 s39, s19
    dd 0xbf881f9f    ; 02a0c: s_wait_alu depctr_va_vdst(1)
    dd 0xbf850003    ; 02a10: s_clause 0x3
    dd 0xee05c07c, 0x00000012, 0x00000008    ; 02a14: global_load_b128 v[18:21], v[8:9], off
    dd 0xee05c07c, 0x00000036, 0x00280008    ; 02a20: global_load_b128 v[54:57], v[8:9], off offset:10240
    dd 0xee05c07c, 0x00000032, 0x00500008    ; 02a2c: global_load_b128 v[50:53], v[8:9], off offset:20480
    dd 0xee05c07c, 0x0000003a, 0x00780008    ; 02a38: global_load_b128 v[58:61], v[8:9], off offset:30720
    dd 0xbf880f9f    ; 02a44: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850001    ; 02a48: s_clause 0x1
    dd 0xee05c07c, 0x00000004, 0x00000052    ; 02a4c: global_load_b128 v[4:7], v[82:83], off
    dd 0xee05c07c, 0x0000001a, 0x00280052    ; 02a58: global_load_b128 v[26:29], v[82:83], off offset:10240
    dd 0xbf88ff83    ; 02a64: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf850001    ; 02a68: s_clause 0x1
    dd 0xee05c07c, 0x00000016, 0x00500052    ; 02a6c: global_load_b128 v[22:25], v[82:83], off offset:20480
    dd 0xee05c07c, 0x0000001e, 0x00780052    ; 02a78: global_load_b128 v[30:33], v[82:83], off offset:30720
    dd 0xbea80008    ; 02a84: s_mov_b32 s40, s8
    dd 0xbeab0013    ; 02a88: s_mov_b32 s43, s19
    dd 0xbed0000c    ; 02a8c: s_mov_b32 s80, s12
    dd 0xbed1000d    ; 02a90: s_mov_b32 s81, s13
    dd 0xbed30013    ; 02a94: s_mov_b32 s83, s19
    dd 0xbe9200ff, 0x00ffffff    ; 02a98: s_mov_b32 s18, 0xffffff
    dd 0xbe8e01ff, 0x00ffffff    ; 02aa0: s_mov_b64 s[14:15], 0xffffff
    dd 0xbea60012    ; 02aa8: s_mov_b32 s38, s18
    dd 0xbeaa0012    ; 02aac: s_mov_b32 s42, s18
    dd 0xbed20012    ; 02ab0: s_mov_b32 s82, s18
    dd 0xd6460003, 0x05390209    ; 02ab4: v_lshl_add_u32 v3, s9, 1, v78
    dd 0xd6460085, 0x0539021c    ; 02abc: v_lshl_add_u32 v133, s28, 1, v78
    dd 0xbe9e01ff, 0x00ffffff    ; 02ac4: s_mov_b64 s[30:31], 0xffffff
    dd 0xbf881f9f    ; 02acc: s_wait_alu depctr_va_vdst(1)
    dd 0xc405c07c, 0x408c204a, 0x00000003    ; 02ad0: buffer_load_b128 v[74:77], v3, s[16:19], null offen scope:SCOPE_SYS
    dd 0xc405c07c, 0x408c4846, 0x00000003    ; 02adc: buffer_load_b128 v[70:73], v3, s[36:39], null offen scope:SCOPE_SYS
    dd 0xc405c07c, 0x408c5042, 0x00000003    ; 02ae8: buffer_load_b128 v[66:69], v3, s[40:43], null offen scope:SCOPE_SYS
    dd 0xc405c07c, 0x408ca03e, 0x00000003    ; 02af4: buffer_load_b128 v[62:65], v3, s[80:83], null offen scope:SCOPE_SYS
    dd 0xbf880f9f    ; 02b00: s_wait_alu depctr_va_vdst(0)
    dd 0xc405c07c, 0x408c202e, 0x00000085    ; 02b04: buffer_load_b128 v[46:49], v133, s[16:19], null offen scope:SCOPE_SYS
    dd 0xc405c07c, 0x408c482a, 0x00000085    ; 02b10: buffer_load_b128 v[42:45], v133, s[36:39], null offen scope:SCOPE_SYS
    dd 0xc405c07c, 0x408c5026, 0x00000085    ; 02b1c: buffer_load_b128 v[38:41], v133, s[40:43], null offen scope:SCOPE_SYS
    dd 0xc405c07c, 0x408ca022, 0x00000085    ; 02b28: buffer_load_b128 v[34:37], v133, s[80:83], null offen scope:SCOPE_SYS
    dd 0xbfa2000f    ; 02b34: s_cbranch_scc1 15
    dd 0xbfc00006    ; 02b38: s_wait_loadcnt 0x6
    dd 0xcc084008, 0x1a028d4a    ; 02b3c: v_pk_min_i16 v8, v74, v70
    dd 0xbfc00004    ; 02b44: s_wait_loadcnt 0x4
    dd 0xbf870091    ; 02b48: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcc314008, 0x1cfa8508    ; 02b4c: v_pk_min3_i16 v8, v8, v66, v62
    dd 0x7c7410ff, 0xffff8000    ; 02b54: v_cmp_eq_u16_e32 vcc_lo, 0x8000, v8.l
    dd 0xbf870002    ; 02b5c: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd43a1002, 0x020210ff, 0xffff8000    ; 02b60: v_cmp_eq_u16_e64 s2, 0x8000, v8.h op_sel:[0,1,0]
    dd 0x8c6a026a    ; 02b6c: s_or_b32 vcc_lo, vcc_lo, s2
    dd 0xbfa412ee    ; 02b70: s_cbranch_vccnz 4846
    dd 0x8b027e23    ; 02b74: s_and_b32 s2, s35, exec_lo
    dd 0xbfa1001d    ; 02b78: s_cbranch_scc0 29
    dd 0xbe9c0004    ; 02b7c: s_mov_b32 s28, s4
    dd 0xbea40006    ; 02b80: s_mov_b32 s36, s6
    dd 0xbea6001e    ; 02b84: s_mov_b32 s38, s30
    dd 0xbea7001f    ; 02b88: s_mov_b32 s39, s31
    dd 0xbea80008    ; 02b8c: s_mov_b32 s40, s8
    dd 0xbeaa001e    ; 02b90: s_mov_b32 s42, s30
    dd 0xbeab001f    ; 02b94: s_mov_b32 s43, s31
    dd 0xbe9000ff, 0x80008000    ; 02b98: s_mov_b32 s16, 0x80008000
    dd 0xbf8704b9    ; 02ba0: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xbe910010    ; 02ba4: s_mov_b32 s17, s16
    dd 0xbe920010    ; 02ba8: s_mov_b32 s18, s16
    dd 0xbe930010    ; 02bac: s_mov_b32 s19, s16
    dd 0x7ea83a12    ; 02bb0: v_mov_b64_e32 v[84:85], s[18:19]
    dd 0xbf88ff83    ; 02bb4: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7ea43a10    ; 02bb8: v_mov_b64_e32 v[82:83], s[16:17]
    dd 0xbf880f9f    ; 02bbc: s_wait_alu depctr_va_vdst(0)
    dd 0xc407407c, 0x408c3852, 0x00000003    ; 02bc0: buffer_store_b128 v[82:85], v3, s[28:31], null offen scope:SCOPE_SYS
    dd 0xc407407c, 0x408c4852, 0x00000003    ; 02bcc: buffer_store_b128 v[82:85], v3, s[36:39], null offen scope:SCOPE_SYS
    dd 0xc407407c, 0x408c5052, 0x00000003    ; 02bd8: buffer_store_b128 v[82:85], v3, s[40:43], null offen scope:SCOPE_SYS
    dd 0xc407407c, 0x408c1852, 0x00000003    ; 02be4: buffer_store_b128 v[82:85], v3, s[12:15], null offen scope:SCOPE_SYS
    dd 0xbfc50000    ; 02bf0: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 02bf4: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e060280    ; 02bf8: v_mov_b32_e32 v3, 0
    dd 0xbfc00007    ; 02bfc: s_wait_loadcnt 0x7
    dd 0xcc3d106e, 0x1a01e54a    ; 02c00: v_fma_mix_f32_bf16 v110, v74, 1.0, 0 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d184a, 0x1a01e54a    ; 02c08: v_fma_mix_f32_bf16 v74, v74, 1.0, 0 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0x30126c90    ; 02c10: v_lshlrev_b32_e32 v9, 16, v54
    dd 0x30102490    ; 02c14: v_lshlrev_b32_e32 v8, 16, v18
    dd 0x30aa7490    ; 02c18: v_lshlrev_b32_e32 v85, 16, v58
    dd 0x30a86490    ; 02c1c: v_lshlrev_b32_e32 v84, 16, v50
    dd 0x36a66cff, 0xffff0000    ; 02c20: v_and_b32_e32 v83, 0xffff0000, v54
    dd 0x36a424ff, 0xffff0000    ; 02c28: v_and_b32_e32 v82, 0xffff0000, v18
    dd 0x36ae74ff, 0xffff0000    ; 02c30: v_and_b32_e32 v87, 0xffff0000, v58
    dd 0x36ac64ff, 0xffff0000    ; 02c38: v_and_b32_e32 v86, 0xffff0000, v50
    dd 0xcc3d1012, 0x1a01e54b    ; 02c40: v_fma_mix_f32_bf16 v18, v75, 1.0, 0 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1832, 0x1a01e54b    ; 02c48: v_fma_mix_f32_bf16 v50, v75, 1.0, 0 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0x30b26e90    ; 02c50: v_lshlrev_b32_e32 v89, 16, v55
    dd 0x30b02690    ; 02c54: v_lshlrev_b32_e32 v88, 16, v19
    dd 0x30ba7690    ; 02c58: v_lshlrev_b32_e32 v93, 16, v59
    dd 0x30b86690    ; 02c5c: v_lshlrev_b32_e32 v92, 16, v51
    dd 0x36b66eff, 0xffff0000    ; 02c60: v_and_b32_e32 v91, 0xffff0000, v55
    dd 0x36b426ff, 0xffff0000    ; 02c68: v_and_b32_e32 v90, 0xffff0000, v19
    dd 0x36be76ff, 0xffff0000    ; 02c70: v_and_b32_e32 v95, 0xffff0000, v59
    dd 0x36bc66ff, 0xffff0000    ; 02c78: v_and_b32_e32 v94, 0xffff0000, v51
    dd 0xcc3d1013, 0x1a01e54c    ; 02c80: v_fma_mix_f32_bf16 v19, v76, 1.0, 0 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1833, 0x1a01e54c    ; 02c88: v_fma_mix_f32_bf16 v51, v76, 1.0, 0 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0x30c27090    ; 02c90: v_lshlrev_b32_e32 v97, 16, v56
    dd 0x30c02890    ; 02c94: v_lshlrev_b32_e32 v96, 16, v20
    dd 0x30ca7890    ; 02c98: v_lshlrev_b32_e32 v101, 16, v60
    dd 0x30c86890    ; 02c9c: v_lshlrev_b32_e32 v100, 16, v52
    dd 0x36c670ff, 0xffff0000    ; 02ca0: v_and_b32_e32 v99, 0xffff0000, v56
    dd 0x36c428ff, 0xffff0000    ; 02ca8: v_and_b32_e32 v98, 0xffff0000, v20
    dd 0x36ce78ff, 0xffff0000    ; 02cb0: v_and_b32_e32 v103, 0xffff0000, v60
    dd 0x36cc68ff, 0xffff0000    ; 02cb8: v_and_b32_e32 v102, 0xffff0000, v52
    dd 0xcc3d1014, 0x1a01e54d    ; 02cc0: v_fma_mix_f32_bf16 v20, v77, 1.0, 0 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1834, 0x1a01e54d    ; 02cc8: v_fma_mix_f32_bf16 v52, v77, 1.0, 0 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0x309a7290    ; 02cd0: v_lshlrev_b32_e32 v77, 16, v57
    dd 0x30982a90    ; 02cd4: v_lshlrev_b32_e32 v76, 16, v21
    dd 0x30d67a90    ; 02cd8: v_lshlrev_b32_e32 v107, 16, v61
    dd 0x30d46a90    ; 02cdc: v_lshlrev_b32_e32 v106, 16, v53
    dd 0x36d272ff, 0xffff0000    ; 02ce0: v_and_b32_e32 v105, 0xffff0000, v57
    dd 0x36d02aff, 0xffff0000    ; 02ce8: v_and_b32_e32 v104, 0xffff0000, v21
    dd 0x36da7aff, 0xffff0000    ; 02cf0: v_and_b32_e32 v109, 0xffff0000, v61
    dd 0x36d86aff, 0xffff0000    ; 02cf8: v_and_b32_e32 v108, 0xffff0000, v53
    dd 0xbfc00006    ; 02d00: s_wait_loadcnt 0x6
    dd 0xcc3d1015, 0x1db9e546    ; 02d04: v_fma_mix_f32_bf16 v21, v70, 1.0, v110 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1835, 0x1d29e546    ; 02d0c: v_fma_mix_f32_bf16 v53, v70, 1.0, v74 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1012, 0x1c49e547    ; 02d14: v_fma_mix_f32_bf16 v18, v71, 1.0, v18 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1832, 0x1cc9e547    ; 02d1c: v_fma_mix_f32_bf16 v50, v71, 1.0, v50 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1013, 0x1c4de548    ; 02d24: v_fma_mix_f32_bf16 v19, v72, 1.0, v19 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1833, 0x1ccde548    ; 02d2c: v_fma_mix_f32_bf16 v51, v72, 1.0, v51 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1014, 0x1c51e549    ; 02d34: v_fma_mix_f32_bf16 v20, v73, 1.0, v20 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1834, 0x1cd1e549    ; 02d3c: v_fma_mix_f32_bf16 v52, v73, 1.0, v52 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xbfc00005    ; 02d44: s_wait_loadcnt 0x5
    dd 0xcc3d1015, 0x1c55e542    ; 02d48: v_fma_mix_f32_bf16 v21, v66, 1.0, v21 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1835, 0x1cd5e542    ; 02d50: v_fma_mix_f32_bf16 v53, v66, 1.0, v53 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1012, 0x1c49e543    ; 02d58: v_fma_mix_f32_bf16 v18, v67, 1.0, v18 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1832, 0x1cc9e543    ; 02d60: v_fma_mix_f32_bf16 v50, v67, 1.0, v50 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1013, 0x1c4de544    ; 02d68: v_fma_mix_f32_bf16 v19, v68, 1.0, v19 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1833, 0x1ccde544    ; 02d70: v_fma_mix_f32_bf16 v51, v68, 1.0, v51 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1014, 0x1c51e545    ; 02d78: v_fma_mix_f32_bf16 v20, v69, 1.0, v20 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1834, 0x1cd1e545    ; 02d80: v_fma_mix_f32_bf16 v52, v69, 1.0, v52 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xbfc00004    ; 02d88: s_wait_loadcnt 0x4
    dd 0xcc3d1015, 0x1c55e53e    ; 02d8c: v_fma_mix_f32_bf16 v21, v62, 1.0, v21 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1835, 0x1cd5e53e    ; 02d94: v_fma_mix_f32_bf16 v53, v62, 1.0, v53 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1012, 0x1c49e53f    ; 02d9c: v_fma_mix_f32_bf16 v18, v63, 1.0, v18 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1832, 0x1cc9e53f    ; 02da4: v_fma_mix_f32_bf16 v50, v63, 1.0, v50 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1013, 0x1c4de540    ; 02dac: v_fma_mix_f32_bf16 v19, v64, 1.0, v19 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1833, 0x1ccde540    ; 02db4: v_fma_mix_f32_bf16 v51, v64, 1.0, v51 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1014, 0x1c51e541    ; 02dbc: v_fma_mix_f32_bf16 v20, v65, 1.0, v20 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1834, 0x1cd1e541    ; 02dc4: v_fma_mix_f32_bf16 v52, v65, 1.0, v52 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xd76d0036, 0x02026b15    ; 02dcc: v_cvt_pk_bf16_f32 v54, v21, v53
    dd 0xd76d0037, 0x02026512    ; 02dd4: v_cvt_pk_bf16_f32 v55, v18, v50
    dd 0xd76d0038, 0x02026713    ; 02ddc: v_cvt_pk_bf16_f32 v56, v19, v51
    dd 0xaa8cff34, 0x00000060    ; 02de4: s_mul_u64 s[12:13], s[52:53], 0x60
    dd 0xd76d0039, 0x02026914    ; 02dec: v_cvt_pk_bf16_f32 v57, v20, v52
    dd 0x8b6a7e23    ; 02df4: s_and_b32 vcc_lo, s35, exec_lo
    dd 0xaa90ff34, 0x00002800    ; 02df8: s_mul_u64 s[16:17], s[52:53], 0x2800
    dd 0xa98c0c40    ; 02e00: s_add_nc_u64 s[12:13], s[64:65], s[12:13]
    dd 0xbf880f9f    ; 02e04: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850005    ; 02e08: s_clause 0x5
    dd 0xee05c00c, 0x00000012, 0x00000003    ; 02e0c: global_load_b128 v[18:21], v3, s[12:13]
    dd 0xee05c00c, 0x00000032, 0x00001003    ; 02e18: global_load_b128 v[50:53], v3, s[12:13] offset:16
    dd 0xee05c00c, 0x0000003c, 0x00003003    ; 02e24: global_load_b128 v[60:63], v3, s[12:13] offset:48
    dd 0xee05c00c, 0x00000044, 0x00002003    ; 02e30: global_load_b128 v[68:71], v3, s[12:13] offset:32
    dd 0xee05c00c, 0x00000040, 0x00005003    ; 02e3c: global_load_b128 v[64:67], v3, s[12:13] offset:80
    dd 0xee05c00c, 0x00000048, 0x00004003    ; 02e48: global_load_b128 v[72:75], v3, s[12:13] offset:64
    dd 0xbfc00004    ; 02e54: s_wait_loadcnt 0x4
    dd 0xbfc50000    ; 02e58: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 02e5c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcc3d0003, 0x8a026536    ; 02e60: v_fma_mix_f32_bf16 v3, v54, v50, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d0896, 0x8a026536    ; 02e68: v_fma_mix_f32_bf16 v150, v54, v50, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d0094, 0x8a026736    ; 02e70: v_fma_mix_f32_bf16 v148, v54, v51, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d0897, 0x8a026736    ; 02e78: v_fma_mix_f32_bf16 v151, v54, v51, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d0098, 0x8a026936    ; 02e80: v_fma_mix_f32_bf16 v152, v54, v52, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d0899, 0x8a026936    ; 02e88: v_fma_mix_f32_bf16 v153, v54, v52, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d009a, 0x8a026b36    ; 02e90: v_fma_mix_f32_bf16 v154, v54, v53, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d089b, 0x8a026b36    ; 02e98: v_fma_mix_f32_bf16 v155, v54, v53, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d009c, 0x8a026537    ; 02ea0: v_fma_mix_f32_bf16 v156, v55, v50, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d089d, 0x8a026537    ; 02ea8: v_fma_mix_f32_bf16 v157, v55, v50, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d009e, 0x8a026737    ; 02eb0: v_fma_mix_f32_bf16 v158, v55, v51, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d089f, 0x8a026737    ; 02eb8: v_fma_mix_f32_bf16 v159, v55, v51, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d00a0, 0x8a026937    ; 02ec0: v_fma_mix_f32_bf16 v160, v55, v52, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d08a1, 0x8a026937    ; 02ec8: v_fma_mix_f32_bf16 v161, v55, v52, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d00a2, 0x8a026b37    ; 02ed0: v_fma_mix_f32_bf16 v162, v55, v53, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d08a3, 0x8a026b37    ; 02ed8: v_fma_mix_f32_bf16 v163, v55, v53, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d00a4, 0x8a026538    ; 02ee0: v_fma_mix_f32_bf16 v164, v56, v50, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d08a5, 0x8a026538    ; 02ee8: v_fma_mix_f32_bf16 v165, v56, v50, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d00a6, 0x8a026738    ; 02ef0: v_fma_mix_f32_bf16 v166, v56, v51, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d08a7, 0x8a026738    ; 02ef8: v_fma_mix_f32_bf16 v167, v56, v51, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d00a8, 0x8a026938    ; 02f00: v_fma_mix_f32_bf16 v168, v56, v52, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d08a9, 0x8a026938    ; 02f08: v_fma_mix_f32_bf16 v169, v56, v52, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d00aa, 0x8a026b38    ; 02f10: v_fma_mix_f32_bf16 v170, v56, v53, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d08ab, 0x8a026b38    ; 02f18: v_fma_mix_f32_bf16 v171, v56, v53, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d00ac, 0x8a026539    ; 02f20: v_fma_mix_f32_bf16 v172, v57, v50, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d08ad, 0x8a026539    ; 02f28: v_fma_mix_f32_bf16 v173, v57, v50, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d00ae, 0x8a026739    ; 02f30: v_fma_mix_f32_bf16 v174, v57, v51, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d08af, 0x8a026739    ; 02f38: v_fma_mix_f32_bf16 v175, v57, v51, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d00b0, 0x8a026939    ; 02f40: v_fma_mix_f32_bf16 v176, v57, v52, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d08b1, 0x8a026939    ; 02f48: v_fma_mix_f32_bf16 v177, v57, v52, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d00b2, 0x8a026b39    ; 02f50: v_fma_mix_f32_bf16 v178, v57, v53, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d08b3, 0x8a026b39    ; 02f58: v_fma_mix_f32_bf16 v179, v57, v53, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xbfc00000    ; 02f60: s_wait_loadcnt 0x0
    dd 0xca100140, 0x33320148    ; 02f64: v_dual_mov_b32 v51, v64 :: v_dual_mov_b32 v50, v72
    dd 0xca100144, 0x3434013c    ; 02f6c: v_dual_mov_b32 v52, v68 :: v_dual_mov_b32 v53, v60
    dd 0xcf208149, 0x00000145, 0x3c000040    ; 02f74: v_dual_mov_b32 v64, v73 :: v_dual_mov_b32 v60, v69
    dd 0xbf870223    ; 02f80: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0xcc284036, 0x1a02a932    ; 02f84: v_pk_mul_f32 v[54:55], v[50:51], v[84:85]
    dd 0xcc284038, 0x1a02ad32    ; 02f8c: v_pk_mul_f32 v[56:57], v[50:51], v[86:87]
    dd 0xcc28403a, 0x1a021134    ; 02f94: v_pk_mul_f32 v[58:59], v[52:53], v[8:9]
    dd 0xbf870004    ; 02f9c: s_delay_alu instid0(VALU_DEP_4)
    dd 0xcc284044, 0x1a02a940    ; 02fa0: v_pk_mul_f32 v[68:69], v[64:65], v[84:85]
    dd 0xcc284048, 0x1a02113c    ; 02fa8: v_pk_mul_f32 v[72:73], v[60:61], v[8:9]
    dd 0xcc28406e, 0x1a02a534    ; 02fb0: v_pk_mul_f32 v[110:111], v[52:53], v[82:83]
    dd 0xcc284070, 0x1a02ad40    ; 02fb8: v_pk_mul_f32 v[112:113], v[64:65], v[86:87]
    dd 0xcc284072, 0x1a02a53c    ; 02fc0: v_pk_mul_f32 v[114:115], v[60:61], v[82:83]
    dd 0xcc284074, 0x1a02b932    ; 02fc8: v_pk_mul_f32 v[116:117], v[50:51], v[92:93]
    dd 0xcc284076, 0x1a02b134    ; 02fd0: v_pk_mul_f32 v[118:119], v[52:53], v[88:89]
    dd 0xcc284078, 0x1a02b940    ; 02fd8: v_pk_mul_f32 v[120:121], v[64:65], v[92:93]
    dd 0xcc28407a, 0x1a02b13c    ; 02fe0: v_pk_mul_f32 v[122:123], v[60:61], v[88:89]
    dd 0xcc28407c, 0x1a02bd32    ; 02fe8: v_pk_mul_f32 v[124:125], v[50:51], v[94:95]
    dd 0xcc28407e, 0x1a02b534    ; 02ff0: v_pk_mul_f32 v[126:127], v[52:53], v[90:91]
    dd 0xcc284080, 0x1a02bd40    ; 02ff8: v_pk_mul_f32 v[128:129], v[64:65], v[94:95]
    dd 0xcc284086, 0x1a02b53c    ; 03000: v_pk_mul_f32 v[134:135], v[60:61], v[90:91]
    dd 0xcc284088, 0x1a02c932    ; 03008: v_pk_mul_f32 v[136:137], v[50:51], v[100:101]
    dd 0xcc28408a, 0x1a02c134    ; 03010: v_pk_mul_f32 v[138:139], v[52:53], v[96:97]
    dd 0x0718773a    ; 03018: v_add_f32_e32 v140, v58, v59
    dd 0xcc28403a, 0x1a02c940    ; 0301c: v_pk_mul_f32 v[58:59], v[64:65], v[100:101]
    dd 0xc9089348, 0x4848df6e    ; 03024: v_dual_add_f32 v72, v72, v73 :: v_dual_add_f32 v73, v110, v111
    dd 0xcc28406e, 0x1a02c13c    ; 0302c: v_pk_mul_f32 v[110:111], v[60:61], v[96:97]
    dd 0x071ae772    ; 03034: v_add_f32_e32 v141, v114, v115
    dd 0x071cef76    ; 03038: v_add_f32_e32 v142, v118, v119
    dd 0xcc284072, 0x1a02cd32    ; 0303c: v_pk_mul_f32 v[114:115], v[50:51], v[102:103]
    dd 0x066c6d8c    ; 03044: v_add_f32_e32 v54, v140, v54
    dd 0x06888948    ; 03048: v_add_f32_e32 v68, v72, v68
    dd 0xcc284076, 0x1a02c534    ; 0304c: v_pk_mul_f32 v[118:119], v[52:53], v[98:99]
    dd 0x06707149    ; 03054: v_add_f32_e32 v56, v73, v56
    dd 0x0690e18d    ; 03058: v_add_f32_e32 v72, v141, v112
    dd 0xcc28408c, 0x1a02cd40    ; 0305c: v_pk_mul_f32 v[140:141], v[64:65], v[102:103]
    dd 0x0692e98e    ; 03064: v_add_f32_e32 v73, v142, v116
    dd 0x066c6f36    ; 03068: v_add_f32_e32 v54, v54, v55
    dd 0xcc28408e, 0x1a02c53c    ; 0306c: v_pk_mul_f32 v[142:143], v[60:61], v[98:99]
    dd 0x066e8b44    ; 03074: v_add_f32_e32 v55, v68, v69
    dd 0x06887338    ; 03078: v_add_f32_e32 v68, v56, v57
    dd 0xcc284038, 0x1a02d532    ; 0307c: v_pk_mul_f32 v[56:57], v[50:51], v[106:107]
    dd 0xcc284090, 0x1a02d932    ; 03084: v_pk_mul_f32 v[144:145], v[50:51], v[108:109]
    dd 0x0664e348    ; 0308c: v_add_f32_e32 v50, v72, v113
    dd 0x0666eb49    ; 03090: v_add_f32_e32 v51, v73, v117
    dd 0xcc284074, 0x1a029934    ; 03094: v_pk_mul_f32 v[116:117], v[52:53], v[76:77]
    dd 0xcc284092, 0x1a02d134    ; 0309c: v_pk_mul_f32 v[146:147], v[52:53], v[104:105]
    dd 0xc9080736, 0x03352937    ; 030a4: v_dual_add_f32 v3, v54, v3 :: v_dual_add_f32 v52, v55, v148
    dd 0xcc284094, 0x1a02d540    ; 030ac: v_pk_mul_f32 v[148:149], v[64:65], v[106:107]
    dd 0xcc284040, 0x1a02d940    ; 030b4: v_pk_mul_f32 v[64:65], v[64:65], v[108:109]
    dd 0xc9092d44, 0x35372f32    ; 030bc: v_dual_add_f32 v53, v68, v150 :: v_dual_add_f32 v54, v50, v151
    dd 0xcc284096, 0x1a02993c    ; 030c4: v_pk_mul_f32 v[150:151], v[60:61], v[76:77]
    dd 0xcc28403c, 0x1a02d13c    ; 030cc: v_pk_mul_f32 v[60:61], v[60:61], v[104:105]
    dd 0xcf104133, 0x009c017a, 0x37007b33    ; 030d4: v_dual_add_f32 v51, v51, v156 :: v_dual_add_f32 v55, v122, v123
    dd 0x0688ff7e    ; 030e0: v_add_f32_e32 v68, v126, v127
    dd 0xd76d0032, 0x02026b03    ; 030e4: v_cvt_pk_bf16_f32 v50, v3, v53
    dd 0xd76d0036, 0x02026d34    ; 030ec: v_cvt_pk_bf16_f32 v54, v52, v54
    dd 0xbf870004    ; 030f4: s_delay_alu instid0(VALU_DEP_4)
    dd 0xc9090f86, 0x0334f137    ; 030f8: v_dual_add_f32 v3, v134, v135 :: v_dual_add_f32 v52, v55, v120
    dd 0xbe8200ff, 0xffff0000    ; 03100: s_mov_b32 s2, 0xffff0000
    dd 0xbf870483    ; 03108: s_delay_alu instid0(VALU_DEP_3) | instid1(SALU_CYCLE_1)
    dd 0xcf112144, 0x007c0002, 0x48403235    ; 0310c: v_dual_add_f32 v53, v68, v124 :: v_dual_bitop2_b32 v72, s2, v50 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 03118: s_mov_b32 s2, 0xffff0000
    dd 0xbf8701a9    ; 03120: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xcf452090, 0x00360002, 0x49403645    ; 03124: v_dual_lshlrev_b32 v69, 16, v54 :: v_dual_bitop2_b32 v73, s2, v54 bitop3:0x40
    dd 0xc922f334, 0x37446490    ; 03130: v_dual_add_f32 v55, v52, v121 :: v_dual_lshlrev_b32 v68, 16, v50
    dd 0x06f0fb35    ; 03138: v_add_f32_e32 v120, v53, v125
    dd 0xbf870223    ; 0313c: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0xcc284034, 0x1a029112    ; 03140: v_pk_mul_f32 v[52:53], v[18:19], v[72:73]
    dd 0x06070103    ; 03148: v_add_f32_e32 v3, v3, v128
    dd 0xcc284070, 0x1a028912    ; 0314c: v_pk_mul_f32 v[112:113], v[18:19], v[68:69]
    dd 0xbf870214    ; 03154: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xc9093d37, 0x37793b78    ; 03158: v_dual_add_f32 v55, v55, v158 :: v_dual_add_f32 v120, v120, v157
    dd 0x07386b34    ; 03160: v_add_f32_e32 v156, v52, v53
    dd 0xbf870214    ; 03164: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x06070303    ; 03168: v_add_f32_e32 v3, v3, v129
    dd 0xc908e370, 0x9d35178a    ; 0316c: v_dual_add_f32 v157, v112, v113 :: v_dual_add_f32 v52, v138, v139
    dd 0xbf870224    ; 03174: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0xd76d0033, 0x0202f133    ; 03178: v_cvt_pk_bf16_f32 v51, v51, v120
    dd 0x066adf6e    ; 03180: v_add_f32_e32 v53, v110, v111
    dd 0x06073f03    ; 03184: v_add_f32_e32 v3, v3, v159
    dd 0xbf8704a4    ; 03188: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xc908ef76, 0x6f351134    ; 0318c: v_dual_add_f32 v111, v118, v119 :: v_dual_add_f32 v52, v52, v136
    dd 0xbe8200ff, 0xffff0000    ; 03194: s_mov_b32 s2, 0xffff0000
    dd 0xcf452090, 0x00330002, 0x7040336e    ; 0319c: v_dual_lshlrev_b32 v110, 16, v51 :: v_dual_bitop2_b32 v112, s2, v51 bitop3:0x40
    dd 0xbf870193    ; 031a8: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd76d0037, 0x02020737    ; 031ac: v_cvt_pk_bf16_f32 v55, v55, v3
    dd 0xc9087535, 0x03351334    ; 031b4: v_dual_add_f32 v3, v53, v58 :: v_dual_add_f32 v52, v52, v137
    dd 0xc908e56f, 0x35731f8e    ; 031bc: v_dual_add_f32 v53, v111, v114 :: v_dual_add_f32 v114, v142, v143
    dd 0xbe8200ff, 0xffff0000    ; 031c4: s_mov_b32 s2, 0xffff0000
    dd 0xbf870483    ; 031cc: s_delay_alu instid0(VALU_DEP_3) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x00370002, 0x7140376f    ; 031d0: v_dual_lshlrev_b32 v111, 16, v55 :: v_dual_bitop2_b32 v113, s2, v55 bitop3:0x40
    dd 0xbf870193    ; 031dc: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xc9094934, 0x76027703    ; 031e0: v_dual_add_f32 v118, v52, v164 :: v_dual_add_f32 v3, v3, v59
    dd 0x06e6e735    ; 031e8: v_add_f32_e32 v115, v53, v115
    dd 0xbf870213    ; 031ec: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xcc284034, 0x1a02e112    ; 031f0: v_pk_mul_f32 v[52:53], v[18:19], v[112:113]
    dd 0xcc28403a, 0x1a02dd12    ; 031f8: v_pk_mul_f32 v[58:59], v[18:19], v[110:111]
    dd 0xbf870214    ; 03200: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xc9091972, 0x72034d03    ; 03204: v_dual_add_f32 v114, v114, v140 :: v_dual_add_f32 v3, v3, v166
    dd 0x06e74b73    ; 0320c: v_add_f32_e32 v115, v115, v165
    dd 0xbf870193    ; 03210: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xc9086b34, 0x9e9e773a    ; 03214: v_dual_add_f32 v158, v52, v53 :: v_dual_add_f32 v159, v58, v59
    dd 0x066b1b72    ; 0321c: v_add_f32_e32 v53, v114, v141
    dd 0x0674eb74    ; 03220: v_add_f32_e32 v58, v116, v117
    dd 0xbf870234    ; 03224: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_2) | instid1(VALU_DEP_4)
    dd 0xd76d0034, 0x0202e776    ; 03228: v_cvt_pk_bf16_f32 v52, v118, v115
    dd 0x06772f96    ; 03230: v_add_f32_e32 v59, v150, v151
    dd 0x06e72792    ; 03234: v_add_f32_e32 v115, v146, v147
    dd 0xc9094f35, 0x353a713a    ; 03238: v_dual_add_f32 v53, v53, v167 :: v_dual_add_f32 v58, v58, v56
    dd 0xbe8200ff, 0xffff0000    ; 03240: s_mov_b32 s2, 0xffff0000
    dd 0xbf8701a9    ; 03248: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xcf452090, 0x00340002, 0x74403472    ; 0324c: v_dual_lshlrev_b32 v114, 16, v52 :: v_dual_bitop2_b32 v116, s2, v52 bitop3:0x40
    dd 0x0677293b    ; 03258: v_add_f32_e32 v59, v59, v148
    dd 0xd76d0038, 0x02026b03    ; 0325c: v_cvt_pk_bf16_f32 v56, v3, v53
    dd 0xcf10413a, 0x00390173, 0x35009003    ; 03264: v_dual_add_f32 v3, v58, v57 :: v_dual_add_f32 v53, v115, v144
    dd 0x06727b3c    ; 03270: v_add_f32_e32 v57, v60, v61
    dd 0xbe8200ff, 0xffff0000    ; 03274: s_mov_b32 s2, 0xffff0000
    dd 0xbf870483    ; 0327c: s_delay_alu instid0(VALU_DEP_3) | instid1(SALU_CYCLE_1)
    dd 0xcf11213b, 0x00950002, 0x7540383a    ; 03280: v_dual_add_f32 v58, v59, v149 :: v_dual_bitop2_b32 v117, s2, v56 bitop3:0x40
    dd 0x30e67090    ; 0328c: v_lshlrev_b32_e32 v115, 16, v56
    dd 0xcf104103, 0x00ac0135, 0x35009103    ; 03290: v_dual_add_f32 v3, v3, v172 :: v_dual_add_f32 v53, v53, v145
    dd 0xbf870213    ; 0329c: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x06ef5d3a    ; 032a0: v_add_f32_e32 v119, v58, v174
    dd 0xcc28403a, 0x1a02e912    ; 032a4: v_pk_mul_f32 v[58:59], v[18:19], v[116:117]
    dd 0xbf8701b4    ; 032ac: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_2) | instid1(VALU_DEP_3)
    dd 0xcc28403c, 0x1a02e512    ; 032b0: v_pk_mul_f32 v[60:61], v[18:19], v[114:115]
    dd 0x06728139    ; 032b8: v_add_f32_e32 v57, v57, v64
    dd 0xcf108135, 0x00ad0142, 0x79000035    ; 032bc: v_dual_add_f32 v53, v53, v173 :: v_dual_mov_b32 v121, v66
    dd 0xc908773a, 0xa4a47b3c    ; 032c8: v_dual_add_f32 v164, v58, v59 :: v_dual_add_f32 v165, v60, v61
    dd 0xbf870193    ; 032d0: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x06728339    ; 032d4: v_add_f32_e32 v57, v57, v65
    dd 0xd76d0035, 0x02026b03    ; 032d8: v_cvt_pk_bf16_f32 v53, v3, v53
    dd 0xca10014a, 0x783a013e    ; 032e0: v_dual_mov_b32 v120, v74 :: v_dual_mov_b32 v59, v62
    dd 0xbf870193    ; 032e8: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xca080146, 0x3a035f39    ; 032ec: v_dual_mov_b32 v58, v70 :: v_dual_add_f32 v3, v57, v175
    dd 0x36ec6aff, 0xffff0000    ; 032f4: v_and_b32_e32 v118, 0xffff0000, v53
    dd 0xbf870223    ; 032fc: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0xcc28403c, 0x1a02a978    ; 03300: v_pk_mul_f32 v[60:61], v[120:121], v[84:85]
    dd 0xcc284040, 0x1a02ad78    ; 03308: v_pk_mul_f32 v[64:65], v[120:121], v[86:87]
    dd 0xcc28407a, 0x1a02113a    ; 03310: v_pk_mul_f32 v[122:123], v[58:59], v[8:9]
    dd 0xcc28407c, 0x1a02a53a    ; 03318: v_pk_mul_f32 v[124:125], v[58:59], v[82:83]
    dd 0xcc28407e, 0x1a02b978    ; 03320: v_pk_mul_f32 v[126:127], v[120:121], v[92:93]
    dd 0xcc284080, 0x1a02b13a    ; 03328: v_pk_mul_f32 v[128:129], v[58:59], v[88:89]
    dd 0xcc284086, 0x1a02bd78    ; 03330: v_pk_mul_f32 v[134:135], v[120:121], v[94:95]
    dd 0xcc284088, 0x1a02b53a    ; 03338: v_pk_mul_f32 v[136:137], v[58:59], v[90:91]
    dd 0xcc28408a, 0x1a02c978    ; 03340: v_pk_mul_f32 v[138:139], v[120:121], v[100:101]
    dd 0xcc28408c, 0x1a02c13a    ; 03348: v_pk_mul_f32 v[140:141], v[58:59], v[96:97]
    dd 0xcc28408e, 0x1a02cd78    ; 03350: v_pk_mul_f32 v[142:143], v[120:121], v[102:103]
    dd 0xcc284090, 0x1a02c53a    ; 03358: v_pk_mul_f32 v[144:145], v[58:59], v[98:99]
    dd 0xcc284092, 0x1a02d578    ; 03360: v_pk_mul_f32 v[146:147], v[120:121], v[106:107]
    dd 0xcc284094, 0x1a02993a    ; 03368: v_pk_mul_f32 v[148:149], v[58:59], v[76:77]
    dd 0xcc284096, 0x1a02d978    ; 03370: v_pk_mul_f32 v[150:151], v[120:121], v[108:109]
    dd 0xcc284078, 0x1a02d13a    ; 03378: v_pk_mul_f32 v[120:121], v[58:59], v[104:105]
    dd 0xc908f77a, 0x393afb7c    ; 03380: v_dual_add_f32 v57, v122, v123 :: v_dual_add_f32 v58, v124, v125
    dd 0x06770380    ; 03388: v_add_f32_e32 v59, v128, v129
    dd 0x067d1388    ; 0338c: v_add_f32_e32 v62, v136, v137
    dd 0xbf870193    ; 03390: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xc9091b8c, 0x42387939    ; 03394: v_dual_add_f32 v66, v140, v141 :: v_dual_add_f32 v57, v57, v60
    dd 0xc908813a, 0x3a3afd3b    ; 0339c: v_dual_add_f32 v58, v58, v64 :: v_dual_add_f32 v59, v59, v126
    dd 0xbf870193    ; 033a4: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x06790d3e    ; 033a8: v_add_f32_e32 v60, v62, v134
    dd 0xc9091542, 0x3e387b39    ; 033ac: v_dual_add_f32 v62, v66, v138 :: v_dual_add_f32 v57, v57, v61
    dd 0xbf870193    ; 033b4: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xc908833a, 0x3a3aff3b    ; 033b8: v_dual_add_f32 v58, v58, v65 :: v_dual_add_f32 v59, v59, v127
    dd 0x06790f3c    ; 033c0: v_add_f32_e32 v60, v60, v135
    dd 0xbf870193    ; 033c4: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf10413e, 0x008b0139, 0x3900983d    ; 033c8: v_dual_add_f32 v61, v62, v139 :: v_dual_add_f32 v57, v57, v152
    dd 0xc909333a, 0x3a3b413b    ; 033d4: v_dual_add_f32 v58, v58, v153 :: v_dual_add_f32 v59, v59, v160
    dd 0xbf8701a2    ; 033dc: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xc909433c, 0x3c3d513d    ; 033e0: v_dual_add_f32 v60, v60, v161 :: v_dual_add_f32 v61, v61, v168
    dd 0x067d2390    ; 033e8: v_add_f32_e32 v62, v144, v145
    dd 0xd76d003a, 0x02027539    ; 033ec: v_cvt_pk_bf16_f32 v58, v57, v58
    dd 0x06812b94    ; 033f4: v_add_f32_e32 v64, v148, v149
    dd 0xbf8704c4    ; 033f8: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_3) | instid1(SALU_CYCLE_1)
    dd 0xd76d003b, 0x0202793b    ; 033fc: v_cvt_pk_bf16_f32 v59, v59, v60
    dd 0xd76d0039, 0x02020777    ; 03404: v_cvt_pk_bf16_f32 v57, v119, v3
    dd 0x06071d3e    ; 0340c: v_add_f32_e32 v3, v62, v142
    dd 0xbe8200ff, 0xffff0000    ; 03410: s_mov_b32 s2, 0xffff0000
    dd 0xcf452090, 0x003a0002, 0x7c403a7a    ; 03418: v_dual_lshlrev_b32 v122, 16, v58 :: v_dual_bitop2_b32 v124, s2, v58 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 03424: s_mov_b32 s2, 0xffff0000
    dd 0xbf8704c9    ; 0342c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_3) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x003b0002, 0x4a403b46    ; 03430: v_dual_lshlrev_b32 v70, 16, v59 :: v_dual_bitop2_b32 v74, s2, v59 bitop3:0x40
    dd 0xc9091f03, 0x033d2540    ; 0343c: v_dual_add_f32 v3, v3, v143 :: v_dual_add_f32 v60, v64, v146
    dd 0x067cf378    ; 03444: v_add_f32_e32 v62, v120, v121
    dd 0xbe8200ff, 0xffff0000    ; 03448: s_mov_b32 s2, 0xffff0000
    dd 0xcf452090, 0x00390002, 0x77403979    ; 03450: v_dual_lshlrev_b32 v121, 16, v57 :: v_dual_bitop2_b32 v119, s2, v57 bitop3:0x40
    dd 0xbf870193    ; 0345c: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xc9095303, 0x0343273c    ; 03460: v_dual_add_f32 v3, v3, v169 :: v_dual_add_f32 v66, v60, v147
    dd 0x067d2d3e    ; 03468: v_add_f32_e32 v62, v62, v150
    dd 0xbf870223    ; 0346c: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0xcc284040, 0x1a02ed12    ; 03470: v_pk_mul_f32 v[64:65], v[18:19], v[118:119]
    dd 0x30f06a90    ; 03478: v_lshlrev_b32_e32 v120, 16, v53
    dd 0xd76d003c, 0x0202073d    ; 0347c: v_cvt_pk_bf16_f32 v60, v61, v3
    dd 0x06076142    ; 03484: v_add_f32_e32 v3, v66, v176
    dd 0xbf870214    ; 03488: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xc9092f3e, 0x3d868340    ; 0348c: v_dual_add_f32 v61, v62, v151 :: v_dual_add_f32 v134, v64, v65
    dd 0xcc284012, 0x1a02f112    ; 03494: v_pk_mul_f32 v[18:19], v[18:19], v[120:121]
    dd 0xbe8200ff, 0xffff0000    ; 0349c: s_mov_b32 s2, 0xffff0000
    dd 0xbf870199    ; 034a4: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf452090, 0x003c0002, 0x80403c7e    ; 034a8: v_dual_lshlrev_b32 v126, 16, v60 :: v_dual_bitop2_b32 v128, s2, v60 bitop3:0x40
    dd 0xc911633d, 0x3d42014b    ; 034b4: v_dual_add_f32 v61, v61, v177 :: v_dual_mov_b32 v66, v75
    dd 0xbf870113    ; 034bc: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xc9102712, 0x873e0147    ; 034c0: v_dual_add_f32 v135, v18, v19 :: v_dual_mov_b32 v62, v71
    dd 0xd76d003d, 0x02027b03    ; 034c8: v_cvt_pk_bf16_f32 v61, v3, v61
    dd 0xbf870223    ; 034d0: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0xcc284012, 0x1a02a942    ; 034d4: v_pk_mul_f32 v[18:19], v[66:67], v[84:85]
    dd 0xcc284040, 0x1a02ad42    ; 034dc: v_pk_mul_f32 v[64:65], v[66:67], v[86:87]
    dd 0xcc284008, 0x1a02113e    ; 034e4: v_pk_mul_f32 v[8:9], v[62:63], v[8:9]
    dd 0xcc284052, 0x1a02a53e    ; 034ec: v_pk_mul_f32 v[82:83], v[62:63], v[82:83]
    dd 0xcc284054, 0x1a02b942    ; 034f4: v_pk_mul_f32 v[84:85], v[66:67], v[92:93]
    dd 0xcc284056, 0x1a02b13e    ; 034fc: v_pk_mul_f32 v[86:87], v[62:63], v[88:89]
    dd 0xcc284058, 0x1a02bd42    ; 03504: v_pk_mul_f32 v[88:89], v[66:67], v[94:95]
    dd 0xcc28405a, 0x1a02b53e    ; 0350c: v_pk_mul_f32 v[90:91], v[62:63], v[90:91]
    dd 0xcc28405c, 0x1a02c942    ; 03514: v_pk_mul_f32 v[92:93], v[66:67], v[100:101]
    dd 0xcc28405e, 0x1a02c13e    ; 0351c: v_pk_mul_f32 v[94:95], v[62:63], v[96:97]
    dd 0xcc284060, 0x1a02cd42    ; 03524: v_pk_mul_f32 v[96:97], v[66:67], v[102:103]
    dd 0xcc284062, 0x1a02c53e    ; 0352c: v_pk_mul_f32 v[98:99], v[62:63], v[98:99]
    dd 0xcc284064, 0x1a02d542    ; 03534: v_pk_mul_f32 v[100:101], v[66:67], v[106:107]
    dd 0xcc28404c, 0x1a02993e    ; 0353c: v_pk_mul_f32 v[76:77], v[62:63], v[76:77]
    dd 0xcc284042, 0x1a02d942    ; 03544: v_pk_mul_f32 v[66:67], v[66:67], v[108:109]
    dd 0xcc28403e, 0x1a02d13e    ; 0354c: v_pk_mul_f32 v[62:63], v[62:63], v[104:105]
    dd 0xc9081308, 0x0308a752    ; 03554: v_dual_add_f32 v3, v8, v9 :: v_dual_add_f32 v8, v82, v83
    dd 0x0612af56    ; 0355c: v_add_f32_e32 v9, v86, v87
    dd 0x068eb75a    ; 03560: v_add_f32_e32 v71, v90, v91
    dd 0x0696bf5e    ; 03564: v_add_f32_e32 v75, v94, v95
    dd 0xcf104162, 0x0063014c, 0x4c004d52    ; 03568: v_dual_add_f32 v82, v98, v99 :: v_dual_add_f32 v76, v76, v77
    dd 0xc9087f3e, 0x3e022503    ; 03574: v_dual_add_f32 v62, v62, v63 :: v_dual_add_f32 v3, v3, v18
    dd 0x06108108    ; 0357c: v_add_f32_e32 v8, v8, v64
    dd 0x0612a909    ; 03580: v_add_f32_e32 v9, v9, v84
    dd 0x0624b147    ; 03584: v_add_f32_e32 v18, v71, v88
    dd 0x067eb94b    ; 03588: v_add_f32_e32 v63, v75, v92
    dd 0x0680c152    ; 0358c: v_add_f32_e32 v64, v82, v96
    dd 0xc908c94c, 0x473e853e    ; 03590: v_dual_add_f32 v71, v76, v100 :: v_dual_add_f32 v62, v62, v66
    dd 0xc9082703, 0x03088308    ; 03598: v_dual_add_f32 v3, v3, v19 :: v_dual_add_f32 v8, v8, v65
    dd 0x0612ab09    ; 035a0: v_add_f32_e32 v9, v9, v85
    dd 0x0624b312    ; 035a4: v_add_f32_e32 v18, v18, v89
    dd 0x0626bb3f    ; 035a8: v_add_f32_e32 v19, v63, v93
    dd 0x067ec340    ; 035ac: v_add_f32_e32 v63, v64, v97
    dd 0xcf104147, 0x0065013e, 0x3e004340    ; 035b0: v_dual_add_f32 v64, v71, v101 :: v_dual_add_f32 v62, v62, v67
    dd 0xc9093503, 0x03093708    ; 035bc: v_dual_add_f32 v3, v3, v154 :: v_dual_add_f32 v8, v8, v155
    dd 0xc9094509, 0x09134712    ; 035c4: v_dual_add_f32 v9, v9, v162 :: v_dual_add_f32 v18, v18, v163
    dd 0x06275513    ; 035cc: v_add_f32_e32 v19, v19, v170
    dd 0xbf870244    ; 035d0: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_3) | instid1(VALU_DEP_4)
    dd 0xc909573f, 0x41436540    ; 035d4: v_dual_add_f32 v65, v63, v171 :: v_dual_add_f32 v66, v64, v178
    dd 0x0687673e    ; 035dc: v_add_f32_e32 v67, v62, v179
    dd 0xd76d003e, 0x02021103    ; 035e0: v_cvt_pk_bf16_f32 v62, v3, v8
    dd 0xd76d003f, 0x02022509    ; 035e8: v_cvt_pk_bf16_f32 v63, v9, v18
    dd 0xd76d0040, 0x02028313    ; 035f0: v_cvt_pk_bf16_f32 v64, v19, v65
    dd 0x36107aff, 0xffff0000    ; 035f8: v_and_b32_e32 v8, 0xffff0000, v61
    dd 0xd76d0041, 0x02028742    ; 03600: v_cvt_pk_bf16_f32 v65, v66, v67
    dd 0xbe8200ff, 0xffff0000    ; 03608: s_mov_b32 s2, 0xffff0000
    dd 0xbf8704a9    ; 03610: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x003e0002, 0x7d403e7b    ; 03614: v_dual_lshlrev_b32 v123, 16, v62 :: v_dual_bitop2_b32 v125, s2, v62 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 03620: s_mov_b32 s2, 0xffff0000
    dd 0xcf452090, 0x003f0002, 0x4b403f47    ; 03628: v_dual_lshlrev_b32 v71, 16, v63 :: v_dual_bitop2_b32 v75, s2, v63 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 03634: s_mov_b32 s2, 0xffff0000
    dd 0xbf8704a9    ; 0363c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x00400002, 0x8140407f    ; 03640: v_dual_lshlrev_b32 v127, 16, v64 :: v_dual_bitop2_b32 v129, s2, v64 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 0364c: s_mov_b32 s2, 0xffff0000
    dd 0xcf452090, 0x00410002, 0x09404143    ; 03654: v_dual_lshlrev_b32 v67, 16, v65 :: v_dual_bitop2_b32 v9, s2, v65 bitop3:0x40
    dd 0x30847a90    ; 03660: v_lshlrev_b32_e32 v66, 16, v61
    dd 0xcc284012, 0x1a02f914    ; 03664: v_pk_mul_f32 v[18:19], v[20:21], v[124:125]
    dd 0xcc28404c, 0x1a02f514    ; 0366c: v_pk_mul_f32 v[76:77], v[20:21], v[122:123]
    dd 0xcc284052, 0x1a029514    ; 03674: v_pk_mul_f32 v[82:83], v[20:21], v[74:75]
    dd 0xcc284054, 0x1a028d14    ; 0367c: v_pk_mul_f32 v[84:85], v[20:21], v[70:71]
    dd 0xcc284056, 0x1a030114    ; 03684: v_pk_mul_f32 v[86:87], v[20:21], v[128:129]
    dd 0xcc284058, 0x1a02fd14    ; 0368c: v_pk_mul_f32 v[88:89], v[20:21], v[126:127]
    dd 0xcc28405a, 0x1a021114    ; 03694: v_pk_mul_f32 v[90:91], v[20:21], v[8:9]
    dd 0xcc284014, 0x1a028514    ; 0369c: v_pk_mul_f32 v[20:21], v[20:21], v[66:67]
    dd 0xc908259c, 0x0312999d    ; 036a4: v_dual_add_f32 v3, v156, v18 :: v_dual_add_f32 v18, v157, v76
    dd 0xcf10419e, 0x0052019f, 0x5200544c    ; 036ac: v_dual_add_f32 v76, v158, v82 :: v_dual_add_f32 v82, v159, v84
    dd 0xcf1041a4, 0x005601a5, 0x56005854    ; 036b8: v_dual_add_f32 v84, v164, v86 :: v_dual_add_f32 v86, v165, v88
    dd 0xbf870214    ; 036c4: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xcf104186, 0x005a0187, 0x14001458    ; 036c8: v_dual_add_f32 v88, v134, v90 :: v_dual_add_f32 v20, v135, v20
    dd 0xc9082703, 0x03129b12    ; 036d4: v_dual_add_f32 v3, v3, v19 :: v_dual_add_f32 v18, v18, v77
    dd 0xbf870214    ; 036dc: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xc908a74c, 0x134cab52    ; 036e0: v_dual_add_f32 v19, v76, v83 :: v_dual_add_f32 v76, v82, v85
    dd 0xc908af54, 0x4d52b356    ; 036e8: v_dual_add_f32 v77, v84, v87 :: v_dual_add_f32 v82, v86, v89
    dd 0xbf870254    ; 036f0: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_4) | instid1(VALU_DEP_4)
    dd 0x06a6b758    ; 036f4: v_add_f32_e32 v83, v88, v91
    dd 0x062a2b14    ; 036f8: v_add_f32_e32 v21, v20, v21
    dd 0xd76d0012, 0x02020712    ; 036fc: v_cvt_pk_bf16_f32 v18, v18, v3
    dd 0xd76d0013, 0x0202274c    ; 03704: v_cvt_pk_bf16_f32 v19, v76, v19
    dd 0xd76d0014, 0x02029b52    ; 0370c: v_cvt_pk_bf16_f32 v20, v82, v77
    dd 0xd76d0015, 0x0202a715    ; 03714: v_cvt_pk_bf16_f32 v21, v21, v83
    dd 0xbfa30016    ; 0371c: s_cbranch_vccz 22
    dd 0xa98c441a    ; 03720: s_add_nc_u64 s[12:13], s[26:27], s[68:69]
    dd 0xa98e1016    ; 03724: s_add_nc_u64 s[14:15], s[22:23], s[16:17]
    dd 0x50989c0c    ; 03728: v_add_nc_u64_e32 v[76:77], s[12:13], v[78:79]
    dd 0x50a49c0e    ; 0372c: v_add_nc_u64_e32 v[82:83], s[14:15], v[78:79]
    dd 0xbf881f9f    ; 03730: s_wait_alu depctr_va_vdst(1)
    dd 0xbf850003    ; 03734: s_clause 0x3
    dd 0xee07407c, 0x19000000, 0x0000004c    ; 03738: global_store_b128 v[76:77], v[50:53], off
    dd 0xee07407c, 0x1b000000, 0x0028004c    ; 03744: global_store_b128 v[76:77], v[54:57], off offset:10240
    dd 0xee07407c, 0x1d000000, 0x0050004c    ; 03750: global_store_b128 v[76:77], v[58:61], off offset:20480
    dd 0xee07407c, 0x1f000000, 0x0078004c    ; 0375c: global_store_b128 v[76:77], v[62:65], off offset:30720
    dd 0xbf880f9f    ; 03768: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x09000000, 0x00000052    ; 0376c: global_store_b128 v[82:83], v[18:21], off
    dd 0xc8c69148, 0x03489349    ; 03778: v_dual_mul_f32 v3, v72, v72 :: v_dual_mul_f32 v72, v73, v73
    dd 0xbfc50001    ; 03780: s_wait_xcnt 0x1
    dd 0xbf88ff87    ; 03784: s_wait_alu depctr_vm_vsrc(1)
    dd 0xc8c6f97c, 0x494cfb7d    ; 03788: v_dual_mul_f32 v73, v124, v124 :: v_dual_mul_f32 v76, v125, v125
    dd 0xbfc50000    ; 03790: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 03794: s_wait_alu depctr_vm_vsrc(0)
    dd 0xc8c68944, 0x4d528b45    ; 03798: v_dual_mul_f32 v77, v68, v68 :: v_dual_mul_f32 v82, v69, v69
    dd 0xc8c6f57a, 0x5354f77b    ; 037a0: v_dual_mul_f32 v83, v122, v122 :: v_dual_mul_f32 v84, v123, v123
    dd 0xc8c6e170, 0x5556e371    ; 037a8: v_dual_mul_f32 v85, v112, v112 :: v_dual_mul_f32 v86, v113, v113
    dd 0xc8c6954a, 0x4a4a974b    ; 037b0: v_dual_mul_f32 v74, v74, v74 :: v_dual_mul_f32 v75, v75, v75
    dd 0xc8c6dd6e, 0x5758df6f    ; 037b8: v_dual_mul_f32 v87, v110, v110 :: v_dual_mul_f32 v88, v111, v111
    dd 0xc8c68d46, 0x595a8f47    ; 037c0: v_dual_mul_f32 v89, v70, v70 :: v_dual_mul_f32 v90, v71, v71
    dd 0xc8c6e974, 0x5b5ceb75    ; 037c8: v_dual_mul_f32 v91, v116, v116 :: v_dual_mul_f32 v92, v117, v117
    dd 0xc8c70180, 0x5d5f0381    ; 037d0: v_dual_mul_f32 v93, v128, v128 :: v_dual_mul_f32 v94, v129, v129
    dd 0xc8c6e572, 0x5f60e773    ; 037d8: v_dual_mul_f32 v95, v114, v114 :: v_dual_mul_f32 v96, v115, v115
    dd 0xc8c6fd7e, 0x6162ff7f    ; 037e0: v_dual_mul_f32 v97, v126, v126 :: v_dual_mul_f32 v98, v127, v127
    dd 0xcf451090, 0x00140090, 0x44001245    ; 037e8: v_dual_lshlrev_b32 v69, 16, v20 :: v_dual_lshlrev_b32 v68, 16, v18
    dd 0x368e28ff, 0xffff0000    ; 037f4: v_and_b32_e32 v71, 0xffff0000, v20
    dd 0x368c24ff, 0xffff0000    ; 037fc: v_and_b32_e32 v70, 0xffff0000, v18
    dd 0xc8c6ed76, 0x6364ef77    ; 03804: v_dual_mul_f32 v99, v118, v118 :: v_dual_mul_f32 v100, v119, v119
    dd 0xc8c61108, 0x65661309    ; 0380c: v_dual_mul_f32 v101, v8, v8 :: v_dual_mul_f32 v102, v9, v9
    dd 0xc8c6f178, 0x6768f379    ; 03814: v_dual_mul_f32 v103, v120, v120 :: v_dual_mul_f32 v104, v121, v121
    dd 0xc8c68542, 0x696a8743    ; 0381c: v_dual_mul_f32 v105, v66, v66 :: v_dual_mul_f32 v106, v67, v67
    dd 0xcf451090, 0x00150090, 0x08001309    ; 03824: v_dual_lshlrev_b32 v9, 16, v21 :: v_dual_lshlrev_b32 v8, 16, v19
    dd 0x36862aff, 0xffff0000    ; 03830: v_and_b32_e32 v67, 0xffff0000, v21
    dd 0x368426ff, 0xffff0000    ; 03838: v_and_b32_e32 v66, 0xffff0000, v19
    dd 0xcf104103, 0x004d0155, 0x4d005703    ; 03840: v_dual_add_f32 v3, v3, v77 :: v_dual_add_f32 v77, v85, v87
    dd 0x06aabf5b    ; 0384c: v_add_f32_e32 v85, v91, v95
    dd 0xcc284044, 0x1a028944    ; 03850: v_pk_mul_f32 v[68:69], v[68:69], v[68:69]
    dd 0xcc284046, 0x1a028d46    ; 03858: v_pk_mul_f32 v[70:71], v[70:71], v[70:71]
    dd 0x06aecf63    ; 03860: v_add_f32_e32 v87, v99, v103
    dd 0xcc284008, 0x1a021108    ; 03864: v_pk_mul_f32 v[8:9], v[8:9], v[8:9]
    dd 0xcc284042, 0x1a028542    ; 0386c: v_pk_mul_f32 v[66:67], v[66:67], v[66:67]
    dd 0xcf104103, 0x0052014d, 0x4d005803    ; 03874: v_dual_add_f32 v3, v3, v82 :: v_dual_add_f32 v77, v77, v88
    dd 0x06a4c155    ; 03880: v_add_f32_e32 v82, v85, v96
    dd 0xcc294044, 0x1a028d44    ; 03884: v_pk_add_f32 v[68:69], v[68:69], v[70:71]
    dd 0x068cd157    ; 0388c: v_add_f32_e32 v70, v87, v104
    dd 0xcc294008, 0x1a028508    ; 03890: v_pk_add_f32 v[8:9], v[8:9], v[66:67]
    dd 0xc9080748, 0x03429b56    ; 03898: v_dual_add_f32 v3, v72, v3 :: v_dual_add_f32 v66, v86, v77
    dd 0x0686a55c    ; 038a0: v_add_f32_e32 v67, v92, v82
    dd 0xbf870194    ; 038a4: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x068c8d64    ; 038a8: v_add_f32_e32 v70, v100, v70
    dd 0xcf204144, 0x00000103, 0x03005347    ; 038ac: v_dual_mov_b32 v71, v68 :: v_dual_add_f32 v3, v3, v83
    dd 0xbf870214    ; 038b8: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x0684b342    ; 038bc: v_add_f32_e32 v66, v66, v89
    dd 0x0686c343    ; 038c0: v_add_f32_e32 v67, v67, v97
    dd 0xbf870214    ; 038c4: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x068cd346    ; 038c8: v_add_f32_e32 v70, v70, v105
    dd 0x7e8e02e9, 0x00000047    ; 038cc: v_mov_b32_dpp v71, v71 dpp8:[0,0,0,0,0,0,0,0]
    dd 0xbf870214    ; 038d4: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xc9080749, 0x0342854a    ; 038d8: v_dual_add_f32 v3, v73, v3 :: v_dual_add_f32 v66, v74, v66
    dd 0x0686875d    ; 038e0: v_add_f32_e32 v67, v93, v67
    dd 0xbf870193    ; 038e4: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xc9088d65, 0x46468e80    ; 038e8: v_dual_add_f32 v70, v101, v70 :: v_dual_add_f32 v71, 0, v71
    dd 0xc908a903, 0x0342b542    ; 038f0: v_dual_add_f32 v3, v3, v84 :: v_dual_add_f32 v66, v66, v90
    dd 0xbf870193    ; 038f8: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x0686c543    ; 038fc: v_add_f32_e32 v67, v67, v98
    dd 0xcf108146, 0x006a0145, 0x48000046    ; 03900: v_dual_add_f32 v70, v70, v106 :: v_dual_mov_b32 v72, v69
    dd 0xbf870193    ; 0390c: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xc908074c, 0x4942854b    ; 03910: v_dual_add_f32 v73, v76, v3 :: v_dual_add_f32 v66, v75, v66
    dd 0x0686875e    ; 03918: v_add_f32_e32 v67, v94, v67
    dd 0xbf870213    ; 0391c: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x068c8d66    ; 03920: v_add_f32_e32 v70, v102, v70
    dd 0x7e9002e9, 0x00000048    ; 03924: v_mov_b32_dpp v72, v72 dpp8:[0,0,0,0,0,0,0,0]
    dd 0xca100108, 0x034a0109    ; 0392c: v_dual_mov_b32 v3, v8 :: v_dual_mov_b32 v74, v9
    dd 0xca100144, 0x4b4c0145    ; 03934: v_dual_mov_b32 v75, v68 :: v_dual_mov_b32 v76, v69
    dd 0xbf870193    ; 0393c: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x068e9147    ; 03940: v_add_f32_e32 v71, v71, v72
    dd 0x7e0602e9, 0x00000003    ; 03944: v_mov_b32_dpp v3, v3 dpp8:[0,0,0,0,0,0,0,0]
    dd 0xbf870214    ; 0394c: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x7e9402e9, 0x0000004a    ; 03950: v_mov_b32_dpp v74, v74 dpp8:[0,0,0,0,0,0,0,0]
    dd 0x7e9602e9, 0x2492494b    ; 03958: v_mov_b32_dpp v75, v75 dpp8:[1,1,1,1,1,1,1,1]
    dd 0x7e9802e9, 0x2492494c    ; 03960: v_mov_b32_dpp v76, v76 dpp8:[1,1,1,1,1,1,1,1]
    dd 0xbf870194    ; 03968: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xca080108, 0x48020680    ; 0396c: v_dual_mov_b32 v72, v8 :: v_dual_add_f32 v3, 0, v3
    dd 0xcf204109, 0x00000147, 0x47004b4d    ; 03974: v_dual_mov_b32 v77, v9 :: v_dual_add_f32 v71, v71, v75
    dd 0x7e960344    ; 03980: v_mov_b32_e32 v75, v68
    dd 0xbf870213    ; 03984: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x7e9002e9, 0x24924948    ; 03988: v_mov_b32_dpp v72, v72 dpp8:[1,1,1,1,1,1,1,1]
    dd 0x06069503    ; 03990: v_add_f32_e32 v3, v3, v74
    dd 0xbf870234    ; 03994: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_2) | instid1(VALU_DEP_4)
    dd 0x7e9a02e9, 0x2492494d    ; 03998: v_mov_b32_dpp v77, v77 dpp8:[1,1,1,1,1,1,1,1]
    dd 0x068e9947    ; 039a0: v_add_f32_e32 v71, v71, v76
    dd 0x7e9602e9, 0x4924924b    ; 039a4: v_mov_b32_dpp v75, v75 dpp8:[2,2,2,2,2,2,2,2]
    dd 0xca080145, 0x4a029103    ; 039ac: v_dual_mov_b32 v74, v69 :: v_dual_add_f32 v3, v3, v72
    dd 0xcf208108, 0x00000109, 0x4c000048    ; 039b4: v_dual_mov_b32 v72, v8 :: v_dual_mov_b32 v76, v9
    dd 0xbf870193    ; 039c0: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x068e9747    ; 039c4: v_add_f32_e32 v71, v71, v75
    dd 0x7e9402e9, 0x4924924a    ; 039c8: v_mov_b32_dpp v74, v74 dpp8:[2,2,2,2,2,2,2,2]
    dd 0xbf870214    ; 039d0: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x06069b03    ; 039d4: v_add_f32_e32 v3, v3, v77
    dd 0x7e9002e9, 0x49249248    ; 039d8: v_mov_b32_dpp v72, v72 dpp8:[2,2,2,2,2,2,2,2]
    dd 0x7e9802e9, 0x4924924c    ; 039e0: v_mov_b32_dpp v76, v76 dpp8:[2,2,2,2,2,2,2,2]
    dd 0xbf870194    ; 039e8: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf204144, 0x00000147, 0x47004a4b    ; 039ec: v_dual_mov_b32 v75, v68 :: v_dual_add_f32 v71, v71, v74
    dd 0xca080145, 0x4a029103    ; 039f8: v_dual_mov_b32 v74, v69 :: v_dual_add_f32 v3, v3, v72
    dd 0x7e900308    ; 03a00: v_mov_b32_e32 v72, v8
    dd 0xbf870223    ; 03a04: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0x7e9602e9, 0x6db6db4b    ; 03a08: v_mov_b32_dpp v75, v75 dpp8:[3,3,3,3,3,3,3,3]
    dd 0x7e9a0309    ; 03a10: v_mov_b32_e32 v77, v9
    dd 0x7e9402e9, 0x6db6db4a    ; 03a14: v_mov_b32_dpp v74, v74 dpp8:[3,3,3,3,3,3,3,3]
    dd 0x06069903    ; 03a1c: v_add_f32_e32 v3, v3, v76
    dd 0x7e9002e9, 0x6db6db48    ; 03a20: v_mov_b32_dpp v72, v72 dpp8:[3,3,3,3,3,3,3,3]
    dd 0x068e9747    ; 03a28: v_add_f32_e32 v71, v71, v75
    dd 0x7e9a02e9, 0x6db6db4d    ; 03a2c: v_mov_b32_dpp v77, v77 dpp8:[3,3,3,3,3,3,3,3]
    dd 0xca100144, 0x4b4c0145    ; 03a34: v_dual_mov_b32 v75, v68 :: v_dual_mov_b32 v76, v69
    dd 0xbf870214    ; 03a3c: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x06069103    ; 03a40: v_add_f32_e32 v3, v3, v72
    dd 0xc9109547, 0x47480108    ; 03a44: v_dual_add_f32 v71, v71, v74 :: v_dual_mov_b32 v72, v8
    dd 0xbf870213    ; 03a4c: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x7e9602e9, 0x9249244b    ; 03a50: v_mov_b32_dpp v75, v75 dpp8:[4,4,4,4,4,4,4,4]
    dd 0x7e9802e9, 0x9249244c    ; 03a58: v_mov_b32_dpp v76, v76 dpp8:[4,4,4,4,4,4,4,4]
    dd 0xbf870214    ; 03a60: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xc9109b03, 0x034a0109    ; 03a64: v_dual_add_f32 v3, v3, v77 :: v_dual_mov_b32 v74, v9
    dd 0x7e9002e9, 0x92492448    ; 03a6c: v_mov_b32_dpp v72, v72 dpp8:[4,4,4,4,4,4,4,4]
    dd 0xbf870224    ; 03a74: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0xcf108147, 0x004b0144, 0x4b000047    ; 03a78: v_dual_add_f32 v71, v71, v75 :: v_dual_mov_b32 v75, v68
    dd 0x7e9a0345    ; 03a84: v_mov_b32_e32 v77, v69
    dd 0x7e9402e9, 0x9249244a    ; 03a88: v_mov_b32_dpp v74, v74 dpp8:[4,4,4,4,4,4,4,4]
    dd 0xbf870214    ; 03a90: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x06069103    ; 03a94: v_add_f32_e32 v3, v3, v72
    dd 0x068e9947    ; 03a98: v_add_f32_e32 v71, v71, v76
    dd 0x7e9602e9, 0xb6db6d4b    ; 03a9c: v_mov_b32_dpp v75, v75 dpp8:[5,5,5,5,5,5,5,5]
    dd 0x7e9a02e9, 0xb6db6d4d    ; 03aa4: v_mov_b32_dpp v77, v77 dpp8:[5,5,5,5,5,5,5,5]
    dd 0xbf870194    ; 03aac: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xca080108, 0x48029503    ; 03ab0: v_dual_mov_b32 v72, v8 :: v_dual_add_f32 v3, v3, v74
    dd 0xca080109, 0x4a469747    ; 03ab8: v_dual_mov_b32 v74, v9 :: v_dual_add_f32 v71, v71, v75
    dd 0x7e960344    ; 03ac0: v_mov_b32_e32 v75, v68
    dd 0x7e8802e9, 0xffffff44    ; 03ac4: v_mov_b32_dpp v68, v68 dpp8:[7,7,7,7,7,7,7,7]
    dd 0xbf870214    ; 03acc: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x7e9002e9, 0xb6db6d48    ; 03ad0: v_mov_b32_dpp v72, v72 dpp8:[5,5,5,5,5,5,5,5]
    dd 0x7e9402e9, 0xb6db6d4a    ; 03ad8: v_mov_b32_dpp v74, v74 dpp8:[5,5,5,5,5,5,5,5]
    dd 0x068e9b47    ; 03ae0: v_add_f32_e32 v71, v71, v77
    dd 0x7e9602e9, 0xdb6db64b    ; 03ae4: v_mov_b32_dpp v75, v75 dpp8:[6,6,6,6,6,6,6,6]
    dd 0x7e980345    ; 03aec: v_mov_b32_e32 v76, v69
    dd 0x7e8a02e9, 0xffffff45    ; 03af0: v_mov_b32_dpp v69, v69 dpp8:[7,7,7,7,7,7,7,7]
    dd 0xc9109103, 0x03480108    ; 03af8: v_dual_add_f32 v3, v3, v72 :: v_dual_mov_b32 v72, v8
    dd 0x7e1002e9, 0xffffff08    ; 03b00: v_mov_b32_dpp v8, v8 dpp8:[7,7,7,7,7,7,7,7]
    dd 0xbf870224    ; 03b08: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0x7e9802e9, 0xdb6db64c    ; 03b0c: v_mov_b32_dpp v76, v76 dpp8:[6,6,6,6,6,6,6,6]
    dd 0x068e9747    ; 03b14: v_add_f32_e32 v71, v71, v75
    dd 0x06069503    ; 03b18: v_add_f32_e32 v3, v3, v74
    dd 0x7e9002e9, 0xdb6db648    ; 03b1c: v_mov_b32_dpp v72, v72 dpp8:[6,6,6,6,6,6,6,6]
    dd 0x7e940309    ; 03b24: v_mov_b32_e32 v74, v9
    dd 0x7e1202e9, 0xffffff09    ; 03b28: v_mov_b32_dpp v9, v9 dpp8:[7,7,7,7,7,7,7,7]
    dd 0xcf108147, 0x004c0149, 0x4b000047    ; 03b30: v_dual_add_f32 v71, v71, v76 :: v_dual_mov_b32 v75, v73
    dd 0xbf870214    ; 03b3c: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x06069103    ; 03b40: v_add_f32_e32 v3, v3, v72
    dd 0x7e9402e9, 0xdb6db64a    ; 03b44: v_mov_b32_dpp v74, v74 dpp8:[6,6,6,6,6,6,6,6]
    dd 0x7e900343    ; 03b4c: v_mov_b32_e32 v72, v67
    dd 0xbf870224    ; 03b50: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0x06888947    ; 03b54: v_add_f32_e32 v68, v71, v68
    dd 0x7e9602e9, 0x0000004b    ; 03b58: v_mov_b32_dpp v75, v75 dpp8:[0,0,0,0,0,0,0,0]
    dd 0xcf204142, 0x00000103, 0x03004a47    ; 03b60: v_dual_mov_b32 v71, v66 :: v_dual_add_f32 v3, v3, v74
    dd 0xbf870194    ; 03b6c: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x7e9002e9, 0x00000048    ; 03b70: v_mov_b32_dpp v72, v72 dpp8:[0,0,0,0,0,0,0,0]
    dd 0xc9088b44, 0x44449680    ; 03b78: v_dual_add_f32 v68, v68, v69 :: v_dual_add_f32 v69, 0, v75
    dd 0xbf870213    ; 03b80: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x7e8e02e9, 0x00000047    ; 03b84: v_mov_b32_dpp v71, v71 dpp8:[0,0,0,0,0,0,0,0]
    dd 0xc9101103, 0x03080146    ; 03b8c: v_dual_add_f32 v3, v3, v8 :: v_dual_mov_b32 v8, v70
    dd 0x7e940349    ; 03b94: v_mov_b32_e32 v74, v73
    dd 0xbf870193    ; 03b98: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf104145, 0x00480080, 0x47004745    ; 03b9c: v_dual_add_f32 v69, v69, v72 :: v_dual_add_f32 v71, 0, v71
    dd 0x06061303    ; 03ba8: v_add_f32_e32 v3, v3, v9
    dd 0xbf870214    ; 03bac: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x7e1002e9, 0x00000008    ; 03bb0: v_mov_b32_dpp v8, v8 dpp8:[0,0,0,0,0,0,0,0]
    dd 0x7e9402e9, 0x2492494a    ; 03bb8: v_mov_b32_dpp v74, v74 dpp8:[1,1,1,1,1,1,1,1]
    dd 0xca100143, 0x09480142    ; 03bc0: v_dual_mov_b32 v9, v67 :: v_dual_mov_b32 v72, v66
    dd 0xbf870193    ; 03bc8: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xc9080744, 0x03081147    ; 03bcc: v_dual_add_f32 v3, v68, v3 :: v_dual_add_f32 v8, v71, v8
    dd 0x06889545    ; 03bd4: v_add_f32_e32 v68, v69, v74
    dd 0xbf870213    ; 03bd8: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x7e1202e9, 0x24924909    ; 03bdc: v_mov_b32_dpp v9, v9 dpp8:[1,1,1,1,1,1,1,1]
    dd 0x7e9002e9, 0x24924948    ; 03be4: v_mov_b32_dpp v72, v72 dpp8:[1,1,1,1,1,1,1,1]
    dd 0xcf208146, 0x00000149, 0x47000045    ; 03bec: v_dual_mov_b32 v69, v70 :: v_dual_mov_b32 v71, v73
    dd 0xbf870193    ; 03bf8: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xca080143, 0x4a081344    ; 03bfc: v_dual_mov_b32 v74, v67 :: v_dual_add_f32 v9, v68, v9
    dd 0x06109108    ; 03c04: v_add_f32_e32 v8, v8, v72
    dd 0xbf870213    ; 03c08: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x7e8a02e9, 0x24924945    ; 03c0c: v_mov_b32_dpp v69, v69 dpp8:[1,1,1,1,1,1,1,1]
    dd 0x7e8e02e9, 0x49249247    ; 03c14: v_mov_b32_dpp v71, v71 dpp8:[2,2,2,2,2,2,2,2]
    dd 0xbf8701a4    ; 03c1c: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0x7e9402e9, 0x4924924a    ; 03c20: v_mov_b32_dpp v74, v74 dpp8:[2,2,2,2,2,2,2,2]
    dd 0xcf208142, 0x00000146, 0x48000044    ; 03c28: v_dual_mov_b32 v68, v66 :: v_dual_mov_b32 v72, v70
    dd 0xc9088b08, 0x08088f09    ; 03c34: v_dual_add_f32 v8, v8, v69 :: v_dual_add_f32 v9, v9, v71
    dd 0x7e8a0349    ; 03c3c: v_mov_b32_e32 v69, v73
    dd 0xbf870213    ; 03c40: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x7e8802e9, 0x49249244    ; 03c44: v_mov_b32_dpp v68, v68 dpp8:[2,2,2,2,2,2,2,2]
    dd 0x7e9002e9, 0x49249248    ; 03c4c: v_mov_b32_dpp v72, v72 dpp8:[2,2,2,2,2,2,2,2]
    dd 0xbf870214    ; 03c54: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xcf204143, 0x00000109, 0x09004a47    ; 03c58: v_dual_mov_b32 v71, v67 :: v_dual_add_f32 v9, v9, v74
    dd 0x7e8a02e9, 0x6db6db45    ; 03c64: v_mov_b32_dpp v69, v69 dpp8:[3,3,3,3,3,3,3,3]
    dd 0xbf870194    ; 03c6c: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf108108, 0x00440142, 0x44000008    ; 03c70: v_dual_add_f32 v8, v8, v68 :: v_dual_mov_b32 v68, v66
    dd 0x7e8e02e9, 0x6db6db47    ; 03c7c: v_mov_b32_dpp v71, v71 dpp8:[3,3,3,3,3,3,3,3]
    dd 0xbf870193    ; 03c84: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xca080146, 0x4a088b09    ; 03c88: v_dual_mov_b32 v74, v70 :: v_dual_add_f32 v9, v9, v69
    dd 0x06109108    ; 03c90: v_add_f32_e32 v8, v8, v72
    dd 0xbf870224    ; 03c94: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0x7e8802e9, 0x6db6db44    ; 03c98: v_mov_b32_dpp v68, v68 dpp8:[3,3,3,3,3,3,3,3]
    dd 0x7e8a0349    ; 03ca0: v_mov_b32_e32 v69, v73
    dd 0x7e9402e9, 0x6db6db4a    ; 03ca4: v_mov_b32_dpp v74, v74 dpp8:[3,3,3,3,3,3,3,3]
    dd 0xcf108109, 0x00470143, 0x47000009    ; 03cac: v_dual_add_f32 v9, v9, v71 :: v_dual_mov_b32 v71, v67
    dd 0xbf870214    ; 03cb8: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x06108908    ; 03cbc: v_add_f32_e32 v8, v8, v68
    dd 0x7e8a02e9, 0x92492445    ; 03cc0: v_mov_b32_dpp v69, v69 dpp8:[4,4,4,4,4,4,4,4]
    dd 0xcf208142, 0x00000146, 0x48000044    ; 03cc8: v_dual_mov_b32 v68, v66 :: v_dual_mov_b32 v72, v70
    dd 0xbf870194    ; 03cd4: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x7e8e02e9, 0x92492447    ; 03cd8: v_mov_b32_dpp v71, v71 dpp8:[4,4,4,4,4,4,4,4]
    dd 0xc9089508, 0x08088b09    ; 03ce0: v_dual_add_f32 v8, v8, v74 :: v_dual_add_f32 v9, v9, v69
    dd 0xbf870213    ; 03ce8: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x7e8802e9, 0x92492444    ; 03cec: v_mov_b32_dpp v68, v68 dpp8:[4,4,4,4,4,4,4,4]
    dd 0x7e9002e9, 0x92492448    ; 03cf4: v_mov_b32_dpp v72, v72 dpp8:[4,4,4,4,4,4,4,4]
    dd 0xca100149, 0x454a0143    ; 03cfc: v_dual_mov_b32 v69, v73 :: v_dual_mov_b32 v74, v67
    dd 0xbf8701a3    ; 03d04: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xc9088f09, 0x09088908    ; 03d08: v_dual_add_f32 v9, v9, v71 :: v_dual_add_f32 v8, v8, v68
    dd 0x7e880342    ; 03d10: v_mov_b32_e32 v68, v66
    dd 0x7e8a02e9, 0xb6db6d45    ; 03d14: v_mov_b32_dpp v69, v69 dpp8:[5,5,5,5,5,5,5,5]
    dd 0xbf870004    ; 03d1c: s_delay_alu instid0(VALU_DEP_4)
    dd 0x7e9402e9, 0xb6db6d4a    ; 03d20: v_mov_b32_dpp v74, v74 dpp8:[5,5,5,5,5,5,5,5]
    dd 0xbf88ef9f    ; 03d28: s_wait_alu depctr_va_vdst(14)
    dd 0xdb7c5440, 0x00003a83    ; 03d2c: ds_store_b128 v131, v[58:61] offset:21568
    dd 0x06109108    ; 03d34: v_add_f32_e32 v8, v8, v72
    dd 0x7e8802e9, 0xb6db6d44    ; 03d38: v_mov_b32_dpp v68, v68 dpp8:[5,5,5,5,5,5,5,5]
    dd 0x06128b09    ; 03d40: v_add_f32_e32 v9, v9, v69
    dd 0xdb7c5240, 0x00003683    ; 03d44: ds_store_b128 v131, v[54:57] offset:21056
    dd 0xdb7c5040, 0x00003283    ; 03d4c: ds_store_b128 v131, v[50:53] offset:20544
    dd 0xdb7c5040, 0x00003e84    ; 03d54: ds_store_b128 v132, v[62:65] offset:20544
    dd 0xc9088908, 0x08089509    ; 03d5c: v_dual_add_f32 v8, v8, v68 :: v_dual_add_f32 v9, v9, v74
    dd 0xbf88ff87    ; 03d64: s_wait_alu depctr_vm_vsrc(1)
    dd 0xca100146, 0x32320149    ; 03d68: v_dual_mov_b32 v50, v70 :: v_dual_mov_b32 v51, v73
    dd 0x7e9202e9, 0xffffff49    ; 03d70: v_mov_b32_dpp v73, v73 dpp8:[7,7,7,7,7,7,7,7]
    dd 0xbf044805    ; 03d78: s_cmp_lt_i32 s5, s72
    dd 0x7e680343    ; 03d7c: v_mov_b32_e32 v52, v67
    dd 0x7e8602e9, 0xffffff43    ; 03d80: v_mov_b32_dpp v67, v67 dpp8:[7,7,7,7,7,7,7,7]
    dd 0x7e6402e9, 0xb6db6d32    ; 03d88: v_mov_b32_dpp v50, v50 dpp8:[5,5,5,5,5,5,5,5]
    dd 0x7e6602e9, 0xdb6db633    ; 03d90: v_mov_b32_dpp v51, v51 dpp8:[6,6,6,6,6,6,6,6]
    dd 0x981280c1    ; 03d98: s_cselect_b32 s18, -1, 0
    dd 0x7e6802e9, 0xdb6db634    ; 03d9c: v_mov_b32_dpp v52, v52 dpp8:[6,6,6,6,6,6,6,6]
    dd 0x7e6a0342    ; 03da4: v_mov_b32_e32 v53, v66
    dd 0x7e8402e9, 0xffffff42    ; 03da8: v_mov_b32_dpp v66, v66 dpp8:[7,7,7,7,7,7,7,7]
    dd 0xc9086508, 0x08086709    ; 03db0: v_dual_add_f32 v8, v8, v50 :: v_dual_add_f32 v9, v9, v51
    dd 0xbf034805    ; 03db8: s_cmp_ge_i32 s5, s72
    dd 0xbf8701b3    ; 03dbc: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(VALU_DEP_3)
    dd 0x7e6a02e9, 0xdb6db635    ; 03dc0: v_mov_b32_dpp v53, v53 dpp8:[6,6,6,6,6,6,6,6]
    dd 0x7e640346    ; 03dc8: v_mov_b32_e32 v50, v70
    dd 0x7e8c02e9, 0xffffff46    ; 03dcc: v_mov_b32_dpp v70, v70 dpp8:[7,7,7,7,7,7,7,7]
    dd 0xc9086909, 0x09086b08    ; 03dd4: v_dual_add_f32 v9, v9, v52 :: v_dual_add_f32 v8, v8, v53
    dd 0xbf870093    ; 03ddc: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x7e6402e9, 0xdb6db632    ; 03de0: v_mov_b32_dpp v50, v50 dpp8:[6,6,6,6,6,6,6,6]
    dd 0xc9089309, 0x09086508    ; 03de8: v_dual_add_f32 v9, v9, v73 :: v_dual_add_f32 v8, v8, v50
    dd 0xbf870091    ; 03df0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xc9088709, 0x09088508    ; 03df4: v_dual_add_f32 v9, v9, v67 :: v_dual_add_f32 v8, v8, v66
    dd 0x06108d08    ; 03dfc: v_add_f32_e32 v8, v8, v70
    dd 0xbf870001    ; 03e00: s_delay_alu instid0(VALU_DEP_1)
    dd 0x06101109    ; 03e04: v_add_f32_e32 v8, v9, v8
    dd 0xbf880f9f    ; 03e08: s_wait_alu depctr_va_vdst(0)
    dd 0xbfa2000d    ; 03e0c: s_cbranch_scc1 13
    dd 0xcc084009, 0x1a02552e    ; 03e10: v_pk_min_i16 v9, v46, v42
    dd 0xbf870091    ; 03e18: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcc314009, 0x1c8a4d09    ; 03e1c: v_pk_min3_i16 v9, v9, v38, v34
    dd 0x7c7412ff, 0xffff8000    ; 03e24: v_cmp_eq_u16_e32 vcc_lo, 0x8000, v9.l
    dd 0xbf870002    ; 03e2c: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd43a1002, 0x020212ff, 0xffff8000    ; 03e30: v_cmp_eq_u16_e64 s2, 0x8000, v9.h op_sel:[0,1,0]
    dd 0x8c6a026a    ; 03e3c: s_or_b32 vcc_lo, vcc_lo, s2
    dd 0xbfa40e72    ; 03e40: s_cbranch_vccnz 3698
    dd 0x8b027e12    ; 03e44: s_and_b32 s2, s18, exec_lo
    dd 0xbfa10024    ; 03e48: s_cbranch_scc0 36
    dd 0xbe9c0004    ; 03e4c: s_mov_b32 s28, s4
    dd 0xbea40006    ; 03e50: s_mov_b32 s36, s6
    dd 0xbea80008    ; 03e54: s_mov_b32 s40, s8
    dd 0xbe9f0080    ; 03e58: s_mov_b32 s31, 0
    dd 0xbe9e00ff, 0x00ffffff    ; 03e5c: s_mov_b32 s30, 0xffffff
    dd 0xbea7001f    ; 03e64: s_mov_b32 s39, s31
    dd 0xbea6001e    ; 03e68: s_mov_b32 s38, s30
    dd 0xbeaa001e    ; 03e6c: s_mov_b32 s42, s30
    dd 0xbeab001f    ; 03e70: s_mov_b32 s43, s31
    dd 0xbe8c00ff, 0x80008000    ; 03e74: s_mov_b32 s12, 0x80008000
    dd 0xbf8704b9    ; 03e7c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xbe8d000c    ; 03e80: s_mov_b32 s13, s12
    dd 0xbe8e000c    ; 03e84: s_mov_b32 s14, s12
    dd 0xbe8f000c    ; 03e88: s_mov_b32 s15, s12
    dd 0x7e683a0e    ; 03e8c: v_mov_b64_e32 v[52:53], s[14:15]
    dd 0xbf88ff83    ; 03e90: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e643a0c    ; 03e94: v_mov_b64_e32 v[50:51], s[12:13]
    dd 0xbf880f9f    ; 03e98: s_wait_alu depctr_va_vdst(0)
    dd 0xc407407c, 0x408c3832, 0x00000085    ; 03e9c: buffer_store_b128 v[50:53], v133, s[28:31], null offen scope:SCOPE_SYS
    dd 0xc407407c, 0x408c4832, 0x00000085    ; 03ea8: buffer_store_b128 v[50:53], v133, s[36:39], null offen scope:SCOPE_SYS
    dd 0xc407407c, 0x408c5032, 0x00000085    ; 03eb4: buffer_store_b128 v[50:53], v133, s[40:43], null offen scope:SCOPE_SYS
    dd 0xbfc50002    ; 03ec0: s_wait_xcnt 0x2
    dd 0x8c9cfe0a, 0x00000000, 0xfe000000    ; 03ec4: s_or_b64 s[28:29], s[10:11], 0xfe00000000000000
    dd 0xc407407c, 0x408c3832, 0x00000085    ; 03ed0: buffer_store_b128 v[50:53], v133, s[28:31], null offen scope:SCOPE_SYS
    dd 0xbf88ff83    ; 03edc: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e120280    ; 03ee0: v_mov_b32_e32 v9, 0
    dd 0xcc3d1054, 0x1a01e52e    ; 03ee4: v_fma_mix_f32_bf16 v84, v46, 1.0, 0 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d182e, 0x1a01e52e    ; 03eec: v_fma_mix_f32_bf16 v46, v46, 1.0, 0 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xbfc50000    ; 03ef4: s_wait_xcnt 0x0
    dd 0xcf451090, 0x001a0090, 0x32000433    ; 03ef8: v_dual_lshlrev_b32 v51, 16, v26 :: v_dual_lshlrev_b32 v50, 16, v4
    dd 0x306e3c90    ; 03f04: v_lshlrev_b32_e32 v55, 16, v30
    dd 0x306c2c90    ; 03f08: v_lshlrev_b32_e32 v54, 16, v22
    dd 0x366a34ff, 0xffff0000    ; 03f0c: v_and_b32_e32 v53, 0xffff0000, v26
    dd 0x366808ff, 0xffff0000    ; 03f14: v_and_b32_e32 v52, 0xffff0000, v4
    dd 0x36723cff, 0xffff0000    ; 03f1c: v_and_b32_e32 v57, 0xffff0000, v30
    dd 0x36702cff, 0xffff0000    ; 03f24: v_and_b32_e32 v56, 0xffff0000, v22
    dd 0xcc3d1004, 0x1a01e52f    ; 03f2c: v_fma_mix_f32_bf16 v4, v47, 1.0, 0 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1816, 0x1a01e52f    ; 03f34: v_fma_mix_f32_bf16 v22, v47, 1.0, 0 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcf451090, 0x001b0090, 0x3a00053b    ; 03f3c: v_dual_lshlrev_b32 v59, 16, v27 :: v_dual_lshlrev_b32 v58, 16, v5
    dd 0x307e3e90    ; 03f48: v_lshlrev_b32_e32 v63, 16, v31
    dd 0x307c2e90    ; 03f4c: v_lshlrev_b32_e32 v62, 16, v23
    dd 0x367a36ff, 0xffff0000    ; 03f50: v_and_b32_e32 v61, 0xffff0000, v27
    dd 0x36780aff, 0xffff0000    ; 03f58: v_and_b32_e32 v60, 0xffff0000, v5
    dd 0x36823eff, 0xffff0000    ; 03f60: v_and_b32_e32 v65, 0xffff0000, v31
    dd 0x36802eff, 0xffff0000    ; 03f68: v_and_b32_e32 v64, 0xffff0000, v23
    dd 0xcc3d1005, 0x1a01e530    ; 03f70: v_fma_mix_f32_bf16 v5, v48, 1.0, 0 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1817, 0x1a01e530    ; 03f78: v_fma_mix_f32_bf16 v23, v48, 1.0, 0 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcf451090, 0x001c0090, 0x42000643    ; 03f80: v_dual_lshlrev_b32 v67, 16, v28 :: v_dual_lshlrev_b32 v66, 16, v6
    dd 0x308e4090    ; 03f8c: v_lshlrev_b32_e32 v71, 16, v32
    dd 0x308c3090    ; 03f90: v_lshlrev_b32_e32 v70, 16, v24
    dd 0x368a38ff, 0xffff0000    ; 03f94: v_and_b32_e32 v69, 0xffff0000, v28
    dd 0x36880cff, 0xffff0000    ; 03f9c: v_and_b32_e32 v68, 0xffff0000, v6
    dd 0x369240ff, 0xffff0000    ; 03fa4: v_and_b32_e32 v73, 0xffff0000, v32
    dd 0x369030ff, 0xffff0000    ; 03fac: v_and_b32_e32 v72, 0xffff0000, v24
    dd 0xcc3d1006, 0x1a01e531    ; 03fb4: v_fma_mix_f32_bf16 v6, v49, 1.0, 0 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1818, 0x1a01e531    ; 03fbc: v_fma_mix_f32_bf16 v24, v49, 1.0, 0 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcf451090, 0x001d0090, 0x30000731    ; 03fc4: v_dual_lshlrev_b32 v49, 16, v29 :: v_dual_lshlrev_b32 v48, 16, v7
    dd 0x309a4290    ; 03fd0: v_lshlrev_b32_e32 v77, 16, v33
    dd 0x30983290    ; 03fd4: v_lshlrev_b32_e32 v76, 16, v25
    dd 0x36963aff, 0xffff0000    ; 03fd8: v_and_b32_e32 v75, 0xffff0000, v29
    dd 0x36940eff, 0xffff0000    ; 03fe0: v_and_b32_e32 v74, 0xffff0000, v7
    dd 0x36a642ff, 0xffff0000    ; 03fe8: v_and_b32_e32 v83, 0xffff0000, v33
    dd 0x36a432ff, 0xffff0000    ; 03ff0: v_and_b32_e32 v82, 0xffff0000, v25
    dd 0xcc3d1007, 0x1d51e52a    ; 03ff8: v_fma_mix_f32_bf16 v7, v42, 1.0, v84 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1819, 0x1cb9e52a    ; 04000: v_fma_mix_f32_bf16 v25, v42, 1.0, v46 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1004, 0x1c11e52b    ; 04008: v_fma_mix_f32_bf16 v4, v43, 1.0, v4 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1816, 0x1c59e52b    ; 04010: v_fma_mix_f32_bf16 v22, v43, 1.0, v22 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1005, 0x1c15e52c    ; 04018: v_fma_mix_f32_bf16 v5, v44, 1.0, v5 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1817, 0x1c5de52c    ; 04020: v_fma_mix_f32_bf16 v23, v44, 1.0, v23 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1006, 0x1c19e52d    ; 04028: v_fma_mix_f32_bf16 v6, v45, 1.0, v6 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1818, 0x1c61e52d    ; 04030: v_fma_mix_f32_bf16 v24, v45, 1.0, v24 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1007, 0x1c1de526    ; 04038: v_fma_mix_f32_bf16 v7, v38, 1.0, v7 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1819, 0x1c65e526    ; 04040: v_fma_mix_f32_bf16 v25, v38, 1.0, v25 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1004, 0x1c11e527    ; 04048: v_fma_mix_f32_bf16 v4, v39, 1.0, v4 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1816, 0x1c59e527    ; 04050: v_fma_mix_f32_bf16 v22, v39, 1.0, v22 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1005, 0x1c15e528    ; 04058: v_fma_mix_f32_bf16 v5, v40, 1.0, v5 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1817, 0x1c5de528    ; 04060: v_fma_mix_f32_bf16 v23, v40, 1.0, v23 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1006, 0x1c19e529    ; 04068: v_fma_mix_f32_bf16 v6, v41, 1.0, v6 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1818, 0x1c61e529    ; 04070: v_fma_mix_f32_bf16 v24, v41, 1.0, v24 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1007, 0x1c1de522    ; 04078: v_fma_mix_f32_bf16 v7, v34, 1.0, v7 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1819, 0x1c65e522    ; 04080: v_fma_mix_f32_bf16 v25, v34, 1.0, v25 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1004, 0x1c11e523    ; 04088: v_fma_mix_f32_bf16 v4, v35, 1.0, v4 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1816, 0x1c59e523    ; 04090: v_fma_mix_f32_bf16 v22, v35, 1.0, v22 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1005, 0x1c15e524    ; 04098: v_fma_mix_f32_bf16 v5, v36, 1.0, v5 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1817, 0x1c5de524    ; 040a0: v_fma_mix_f32_bf16 v23, v36, 1.0, v23 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1006, 0x1c19e525    ; 040a8: v_fma_mix_f32_bf16 v6, v37, 1.0, v6 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1818, 0x1c61e525    ; 040b0: v_fma_mix_f32_bf16 v24, v37, 1.0, v24 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xd76d001a, 0x02023307    ; 040b8: v_cvt_pk_bf16_f32 v26, v7, v25
    dd 0xd76d001b, 0x02022d04    ; 040c0: v_cvt_pk_bf16_f32 v27, v4, v22
    dd 0xd76d001c, 0x02022f05    ; 040c8: v_cvt_pk_bf16_f32 v28, v5, v23
    dd 0xaa84ff32, 0x00000060    ; 040d0: s_mul_u64 s[4:5], s[50:51], 0x60
    dd 0xd76d001d, 0x02023106    ; 040d8: v_cvt_pk_bf16_f32 v29, v6, v24
    dd 0x8b6a7e12    ; 040e0: s_and_b32 vcc_lo, s18, exec_lo
    dd 0xaa88ff32, 0x00002800    ; 040e4: s_mul_u64 s[8:9], s[50:51], 0x2800
    dd 0xa9840440    ; 040ec: s_add_nc_u64 s[4:5], s[64:65], s[4:5]
    dd 0xbf880f9f    ; 040f0: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850005    ; 040f4: s_clause 0x5
    dd 0xee05c004, 0x00000016, 0x00000009    ; 040f8: global_load_b128 v[22:25], v9, s[4:5]
    dd 0xee05c004, 0x00000004, 0x00001009    ; 04104: global_load_b128 v[4:7], v9, s[4:5] offset:16
    dd 0xee05c004, 0x00000020, 0x00003009    ; 04110: global_load_b128 v[32:35], v9, s[4:5] offset:48
    dd 0xee05c004, 0x00000028, 0x00002009    ; 0411c: global_load_b128 v[40:43], v9, s[4:5] offset:32
    dd 0xee05c004, 0x00000024, 0x00005009    ; 04128: global_load_b128 v[36:39], v9, s[4:5] offset:80
    dd 0xee05c004, 0x0000002c, 0x00004009    ; 04134: global_load_b128 v[44:47], v9, s[4:5] offset:64
    dd 0xbfc00004    ; 04140: s_wait_loadcnt 0x4
    dd 0xbfc50000    ; 04144: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 04148: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcc3d0009, 0x8a02091a    ; 0414c: v_fma_mix_f32_bf16 v9, v26, v4, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d0885, 0x8a02091a    ; 04154: v_fma_mix_f32_bf16 v133, v26, v4, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d008a, 0x8a020b1a    ; 0415c: v_fma_mix_f32_bf16 v138, v26, v5, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d088b, 0x8a020b1a    ; 04164: v_fma_mix_f32_bf16 v139, v26, v5, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d008c, 0x8a020d1a    ; 0416c: v_fma_mix_f32_bf16 v140, v26, v6, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d088d, 0x8a020d1a    ; 04174: v_fma_mix_f32_bf16 v141, v26, v6, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d008e, 0x8a020f1a    ; 0417c: v_fma_mix_f32_bf16 v142, v26, v7, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d088f, 0x8a020f1a    ; 04184: v_fma_mix_f32_bf16 v143, v26, v7, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d0090, 0x8a02091b    ; 0418c: v_fma_mix_f32_bf16 v144, v27, v4, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d0891, 0x8a02091b    ; 04194: v_fma_mix_f32_bf16 v145, v27, v4, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d0092, 0x8a020b1b    ; 0419c: v_fma_mix_f32_bf16 v146, v27, v5, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d0893, 0x8a020b1b    ; 041a4: v_fma_mix_f32_bf16 v147, v27, v5, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d0094, 0x8a020d1b    ; 041ac: v_fma_mix_f32_bf16 v148, v27, v6, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d0895, 0x8a020d1b    ; 041b4: v_fma_mix_f32_bf16 v149, v27, v6, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d0096, 0x8a020f1b    ; 041bc: v_fma_mix_f32_bf16 v150, v27, v7, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d0897, 0x8a020f1b    ; 041c4: v_fma_mix_f32_bf16 v151, v27, v7, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d0098, 0x8a02091c    ; 041cc: v_fma_mix_f32_bf16 v152, v28, v4, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d0899, 0x8a02091c    ; 041d4: v_fma_mix_f32_bf16 v153, v28, v4, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d009a, 0x8a020b1c    ; 041dc: v_fma_mix_f32_bf16 v154, v28, v5, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d089b, 0x8a020b1c    ; 041e4: v_fma_mix_f32_bf16 v155, v28, v5, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d009c, 0x8a020d1c    ; 041ec: v_fma_mix_f32_bf16 v156, v28, v6, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d089d, 0x8a020d1c    ; 041f4: v_fma_mix_f32_bf16 v157, v28, v6, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d009e, 0x8a020f1c    ; 041fc: v_fma_mix_f32_bf16 v158, v28, v7, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d089f, 0x8a020f1c    ; 04204: v_fma_mix_f32_bf16 v159, v28, v7, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d00a0, 0x8a02091d    ; 0420c: v_fma_mix_f32_bf16 v160, v29, v4, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d08a1, 0x8a02091d    ; 04214: v_fma_mix_f32_bf16 v161, v29, v4, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d00a2, 0x8a020b1d    ; 0421c: v_fma_mix_f32_bf16 v162, v29, v5, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d08a3, 0x8a020b1d    ; 04224: v_fma_mix_f32_bf16 v163, v29, v5, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d00a4, 0x8a020d1d    ; 0422c: v_fma_mix_f32_bf16 v164, v29, v6, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d08a5, 0x8a020d1d    ; 04234: v_fma_mix_f32_bf16 v165, v29, v6, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d00a6, 0x8a020f1d    ; 0423c: v_fma_mix_f32_bf16 v166, v29, v7, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d08a7, 0x8a020f1d    ; 04244: v_fma_mix_f32_bf16 v167, v29, v7, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xbfc00000    ; 0424c: s_wait_loadcnt 0x0
    dd 0xca100124, 0x0504012c    ; 04250: v_dual_mov_b32 v5, v36 :: v_dual_mov_b32 v4, v44
    dd 0xca100128, 0x06060120    ; 04258: v_dual_mov_b32 v6, v40 :: v_dual_mov_b32 v7, v32
    dd 0xcf20812d, 0x00000129, 0x20000024    ; 04260: v_dual_mov_b32 v36, v45 :: v_dual_mov_b32 v32, v41
    dd 0xbf870223    ; 0426c: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0xcc28401a, 0x1a026d04    ; 04270: v_pk_mul_f32 v[26:27], v[4:5], v[54:55]
    dd 0xcc28401c, 0x1a027104    ; 04278: v_pk_mul_f32 v[28:29], v[4:5], v[56:57]
    dd 0xcc28401e, 0x1a026506    ; 04280: v_pk_mul_f32 v[30:31], v[6:7], v[50:51]
    dd 0xbf870004    ; 04288: s_delay_alu instid0(VALU_DEP_4)
    dd 0xcc284028, 0x1a026d24    ; 0428c: v_pk_mul_f32 v[40:41], v[36:37], v[54:55]
    dd 0xcc28402c, 0x1a026520    ; 04294: v_pk_mul_f32 v[44:45], v[32:33], v[50:51]
    dd 0xcc284054, 0x1a026906    ; 0429c: v_pk_mul_f32 v[84:85], v[6:7], v[52:53]
    dd 0xcc284056, 0x1a027124    ; 042a4: v_pk_mul_f32 v[86:87], v[36:37], v[56:57]
    dd 0xcc284058, 0x1a026920    ; 042ac: v_pk_mul_f32 v[88:89], v[32:33], v[52:53]
    dd 0xcc28405a, 0x1a027d04    ; 042b4: v_pk_mul_f32 v[90:91], v[4:5], v[62:63]
    dd 0xcc28405c, 0x1a027506    ; 042bc: v_pk_mul_f32 v[92:93], v[6:7], v[58:59]
    dd 0xcc28405e, 0x1a027d24    ; 042c4: v_pk_mul_f32 v[94:95], v[36:37], v[62:63]
    dd 0xcc284060, 0x1a027520    ; 042cc: v_pk_mul_f32 v[96:97], v[32:33], v[58:59]
    dd 0xcc284062, 0x1a028104    ; 042d4: v_pk_mul_f32 v[98:99], v[4:5], v[64:65]
    dd 0xcc284064, 0x1a027906    ; 042dc: v_pk_mul_f32 v[100:101], v[6:7], v[60:61]
    dd 0xcc284066, 0x1a028124    ; 042e4: v_pk_mul_f32 v[102:103], v[36:37], v[64:65]
    dd 0xcc284068, 0x1a027920    ; 042ec: v_pk_mul_f32 v[104:105], v[32:33], v[60:61]
    dd 0xcc28406a, 0x1a028d04    ; 042f4: v_pk_mul_f32 v[106:107], v[4:5], v[70:71]
    dd 0xcc28406c, 0x1a028506    ; 042fc: v_pk_mul_f32 v[108:109], v[6:7], v[66:67]
    dd 0xcc28406e, 0x1a028d24    ; 04304: v_pk_mul_f32 v[110:111], v[36:37], v[70:71]
    dd 0xcc284070, 0x1a028520    ; 0430c: v_pk_mul_f32 v[112:113], v[32:33], v[66:67]
    dd 0xcc284072, 0x1a029104    ; 04314: v_pk_mul_f32 v[114:115], v[4:5], v[72:73]
    dd 0xcc284074, 0x1a028906    ; 0431c: v_pk_mul_f32 v[116:117], v[6:7], v[68:69]
    dd 0xcc284076, 0x1a029124    ; 04324: v_pk_mul_f32 v[118:119], v[36:37], v[72:73]
    dd 0xcc284078, 0x1a028920    ; 0432c: v_pk_mul_f32 v[120:121], v[32:33], v[68:69]
    dd 0xcc28407a, 0x1a029904    ; 04334: v_pk_mul_f32 v[122:123], v[4:5], v[76:77]
    dd 0xcc28407c, 0x1a026106    ; 0433c: v_pk_mul_f32 v[124:125], v[6:7], v[48:49]
    dd 0xcc28407e, 0x1a029924    ; 04344: v_pk_mul_f32 v[126:127], v[36:37], v[76:77]
    dd 0xcc284080, 0x1a026120    ; 0434c: v_pk_mul_f32 v[128:129], v[32:33], v[48:49]
    dd 0xcc284086, 0x1a02a504    ; 04354: v_pk_mul_f32 v[134:135], v[4:5], v[82:83]
    dd 0xcc284088, 0x1a029506    ; 0435c: v_pk_mul_f32 v[136:137], v[6:7], v[74:75]
    dd 0xcc284024, 0x1a02a524    ; 04364: v_pk_mul_f32 v[36:37], v[36:37], v[82:83]
    dd 0xcc284020, 0x1a029520    ; 0436c: v_pk_mul_f32 v[32:33], v[32:33], v[74:75]
    dd 0xc9083f1e, 0x04045b2c    ; 04374: v_dual_add_f32 v4, v30, v31 :: v_dual_add_f32 v5, v44, v45
    dd 0x060cab54    ; 0437c: v_add_f32_e32 v6, v84, v85
    dd 0x060eb358    ; 04380: v_add_f32_e32 v7, v88, v89
    dd 0x063cbb5c    ; 04384: v_add_f32_e32 v30, v92, v93
    dd 0xbf870194    ; 04388: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xc9083504, 0x04045105    ; 0438c: v_dual_add_f32 v4, v4, v26 :: v_dual_add_f32 v5, v5, v40
    dd 0xc9083906, 0x0606ad07    ; 04394: v_dual_add_f32 v6, v6, v28 :: v_dual_add_f32 v7, v7, v86
    dd 0xbf870192    ; 0439c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf10411e, 0x005a0104, 0x04001b1a    ; 043a0: v_dual_add_f32 v26, v30, v90 :: v_dual_add_f32 v4, v4, v27
    dd 0x060a5305    ; 043ac: v_add_f32_e32 v5, v5, v41
    dd 0xbf870193    ; 043b0: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xc9083b06, 0x0606af07    ; 043b4: v_dual_add_f32 v6, v6, v29 :: v_dual_add_f32 v7, v7, v87
    dd 0xcf10411a, 0x005b0104, 0x0400091a    ; 043bc: v_dual_add_f32 v26, v26, v91 :: v_dual_add_f32 v4, v4, v9
    dd 0xbf870112    ; 043c8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xc9091505, 0x05070b06    ; 043cc: v_dual_add_f32 v5, v5, v138 :: v_dual_add_f32 v6, v6, v133
    dd 0xcf104107, 0x008b011a, 0x09009007    ; 043d4: v_dual_add_f32 v7, v7, v139 :: v_dual_add_f32 v9, v26, v144
    dd 0x0636c360    ; 043e0: v_add_f32_e32 v27, v96, v97
    dd 0x0638cb64    ; 043e4: v_add_f32_e32 v28, v100, v101
    dd 0xbf870214    ; 043e8: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd76d0004, 0x02020d04    ; 043ec: v_cvt_pk_bf16_f32 v4, v4, v6
    dd 0xd76d001a, 0x02020f05    ; 043f4: v_cvt_pk_bf16_f32 v26, v5, v7
    dd 0xbf870004    ; 043fc: s_delay_alu instid0(VALU_DEP_4)
    dd 0xc908d368, 0x0506bd1b    ; 04400: v_dual_add_f32 v5, v104, v105 :: v_dual_add_f32 v6, v27, v94
    dd 0xbe8200ff, 0xffff0000    ; 04408: s_mov_b32 s2, 0xffff0000
    dd 0xbf870483    ; 04410: s_delay_alu instid0(VALU_DEP_3) | instid1(SALU_CYCLE_1)
    dd 0xcf11211c, 0x00620002, 0x2c400407    ; 04414: v_dual_add_f32 v7, v28, v98 :: v_dual_bitop2_b32 v44, s2, v4 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 04420: s_mov_b32 s2, 0xffff0000
    dd 0xbf8701a9    ; 04428: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xcf452090, 0x001a0002, 0x2d401a29    ; 0442c: v_dual_lshlrev_b32 v41, 16, v26 :: v_dual_bitop2_b32 v45, s2, v26 bitop3:0x40
    dd 0xc922bf06, 0x1b280890    ; 04438: v_dual_add_f32 v27, v6, v95 :: v_dual_lshlrev_b32 v40, 16, v4
    dd 0x063cc707    ; 04440: v_add_f32_e32 v30, v7, v99
    dd 0xbf870223    ; 04444: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0xcc284006, 0x1a025916    ; 04448: v_pk_mul_f32 v[6:7], v[22:23], v[44:45]
    dd 0x060acd05    ; 04450: v_add_f32_e32 v5, v5, v102
    dd 0xcc28401c, 0x1a025116    ; 04454: v_pk_mul_f32 v[28:29], v[22:23], v[40:41]
    dd 0xbf870214    ; 0445c: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xc909251b, 0x1b1f231e    ; 04460: v_dual_add_f32 v27, v27, v146 :: v_dual_add_f32 v30, v30, v145
    dd 0x070a0f06    ; 04468: v_add_f32_e32 v133, v6, v7
    dd 0xbf870223    ; 0446c: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0xcf104105, 0x0067011c, 0x8a001d06    ; 04470: v_dual_add_f32 v6, v5, v103 :: v_dual_add_f32 v138, v28, v29
    dd 0x060edb6c    ; 0447c: v_add_f32_e32 v7, v108, v109
    dd 0xd76d0005, 0x02023d09    ; 04480: v_cvt_pk_bf16_f32 v5, v9, v30
    dd 0xbf870193    ; 04488: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xc908e370, 0x09072706    ; 0448c: v_dual_add_f32 v9, v112, v113 :: v_dual_add_f32 v6, v6, v147
    dd 0xc908eb74, 0x1c06d507    ; 04494: v_dual_add_f32 v28, v116, v117 :: v_dual_add_f32 v7, v7, v106
    dd 0xbe8200ff, 0xffff0000    ; 0449c: s_mov_b32 s2, 0xffff0000
    dd 0xbf870483    ; 044a4: s_delay_alu instid0(VALU_DEP_3) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x00050002, 0x56400554    ; 044a8: v_dual_lshlrev_b32 v84, 16, v5 :: v_dual_bitop2_b32 v86, s2, v5 bitop3:0x40
    dd 0xbf870193    ; 044b4: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd76d001b, 0x02020d1b    ; 044b8: v_cvt_pk_bf16_f32 v27, v27, v6
    dd 0xc908dd09, 0x0606d707    ; 044c0: v_dual_add_f32 v6, v9, v110 :: v_dual_add_f32 v7, v7, v107
    dd 0x0612e51c    ; 044c8: v_add_f32_e32 v9, v28, v114
    dd 0xbe8200ff, 0xffff0000    ; 044cc: s_mov_b32 s2, 0xffff0000
    dd 0xbf870483    ; 044d4: s_delay_alu instid0(VALU_DEP_3) | instid1(SALU_CYCLE_1)
    dd 0xcf112178, 0x00790002, 0x57401b1e    ; 044d8: v_dual_add_f32 v30, v120, v121 :: v_dual_bitop2_b32 v87, s2, v27 bitop3:0x40
    dd 0xbf870233    ; 044e4: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(VALU_DEP_4)
    dd 0xcf444090, 0x001b0107, 0x1f009855    ; 044e8: v_dual_lshlrev_b32 v85, 16, v27 :: v_dual_add_f32 v31, v7, v152
    dd 0x06b0df06    ; 044f4: v_add_f32_e32 v88, v6, v111
    dd 0x0612e709    ; 044f8: v_add_f32_e32 v9, v9, v115
    dd 0xcc284006, 0x1a02ad16    ; 044fc: v_pk_mul_f32 v[6:7], v[22:23], v[86:87]
    dd 0xbf870224    ; 04504: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0xcc28401c, 0x1a02a916    ; 04508: v_pk_mul_f32 v[28:29], v[22:23], v[84:85]
    dd 0x063ced1e    ; 04510: v_add_f32_e32 v30, v30, v118
    dd 0xcf104158, 0x009a0109, 0x09009959    ; 04514: v_dual_add_f32 v89, v88, v154 :: v_dual_add_f32 v9, v9, v153
    dd 0xbf870193    ; 04520: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xc9080f06, 0x8b903b1c    ; 04524: v_dual_add_f32 v139, v6, v7 :: v_dual_add_f32 v144, v28, v29
    dd 0xc908ef1e, 0x071cfb7c    ; 0452c: v_dual_add_f32 v7, v30, v119 :: v_dual_add_f32 v28, v124, v125
    dd 0xbf8701a3    ; 04534: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xd76d0006, 0x0202131f    ; 04538: v_cvt_pk_bf16_f32 v6, v31, v9
    dd 0x06130380    ; 04540: v_add_f32_e32 v9, v128, v129
    dd 0xcf104188, 0x00890107, 0x07009b1d    ; 04544: v_dual_add_f32 v29, v136, v137 :: v_dual_add_f32 v7, v7, v155
    dd 0xbf8704a4    ; 04550: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x063cf51c    ; 04554: v_add_f32_e32 v30, v28, v122
    dd 0xbe8200ff, 0xffff0000    ; 04558: s_mov_b32 s2, 0xffff0000
    dd 0xcf452090, 0x00060002, 0x5a400658    ; 04560: v_dual_lshlrev_b32 v88, 16, v6 :: v_dual_bitop2_b32 v90, s2, v6 bitop3:0x40
    dd 0x0612fd09    ; 0456c: v_add_f32_e32 v9, v9, v126
    dd 0xd76d001c, 0x02020f59    ; 04570: v_cvt_pk_bf16_f32 v28, v89, v7
    dd 0xcf10411e, 0x007b011d, 0x1d008607    ; 04578: v_dual_add_f32 v7, v30, v123 :: v_dual_add_f32 v29, v29, v134
    dd 0xbf870003    ; 04584: s_delay_alu instid0(VALU_DEP_3)
    dd 0xc9084320, 0x5c08ff09    ; 04588: v_dual_add_f32 v92, v32, v33 :: v_dual_add_f32 v9, v9, v127
    dd 0xbe8200ff, 0xffff0000    ; 04590: s_mov_b32 s2, 0xffff0000
    dd 0xbf870483    ; 04598: s_delay_alu instid0(VALU_DEP_3) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x001c0002, 0x5b401c59    ; 0459c: v_dual_lshlrev_b32 v89, 16, v28 :: v_dual_bitop2_b32 v91, s2, v28 bitop3:0x40
    dd 0xbf870193    ; 045a8: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf104107, 0x00a0011d, 0x1d008707    ; 045ac: v_dual_add_f32 v7, v7, v160 :: v_dual_add_f32 v29, v29, v135
    dd 0x06134509    ; 045b8: v_add_f32_e32 v9, v9, v162
    dd 0xbf870213    ; 045bc: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xcc28401e, 0x1a02b516    ; 045c0: v_pk_mul_f32 v[30:31], v[22:23], v[90:91]
    dd 0xcc284020, 0x1a02b116    ; 045c8: v_pk_mul_f32 v[32:33], v[22:23], v[88:89]
    dd 0xbf8701a4    ; 045d0: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xc908495c, 0x241d431d    ; 045d4: v_dual_add_f32 v36, v92, v36 :: v_dual_add_f32 v29, v29, v161
    dd 0x7ebe0326    ; 045dc: v_mov_b32_e32 v95, v38
    dd 0xc9083f1e, 0x7a7a4320    ; 045e0: v_dual_add_f32 v122, v30, v31 :: v_dual_add_f32 v123, v32, v33
    dd 0xbf870213    ; 045e8: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x06404b24    ; 045ec: v_add_f32_e32 v32, v36, v37
    dd 0xd76d0007, 0x02023b07    ; 045f0: v_cvt_pk_bf16_f32 v7, v7, v29
    dd 0xca10012e, 0x5e1e0122    ; 045f8: v_dual_mov_b32 v94, v46 :: v_dual_mov_b32 v31, v34
    dd 0xbf870193    ; 04600: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xca08012a, 0x1e1d4720    ; 04604: v_dual_mov_b32 v30, v42 :: v_dual_add_f32 v29, v32, v163
    dd 0x36b80eff, 0xffff0000    ; 0460c: v_and_b32_e32 v92, 0xffff0000, v7
    dd 0xbf870223    ; 04614: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0xcc284020, 0x1a026d5e    ; 04618: v_pk_mul_f32 v[32:33], v[94:95], v[54:55]
    dd 0xcc284024, 0x1a02715e    ; 04620: v_pk_mul_f32 v[36:37], v[94:95], v[56:57]
    dd 0xcc284060, 0x1a02651e    ; 04628: v_pk_mul_f32 v[96:97], v[30:31], v[50:51]
    dd 0xcc284062, 0x1a02691e    ; 04630: v_pk_mul_f32 v[98:99], v[30:31], v[52:53]
    dd 0xcc284064, 0x1a027d5e    ; 04638: v_pk_mul_f32 v[100:101], v[94:95], v[62:63]
    dd 0xcc284066, 0x1a02751e    ; 04640: v_pk_mul_f32 v[102:103], v[30:31], v[58:59]
    dd 0xcc284068, 0x1a02815e    ; 04648: v_pk_mul_f32 v[104:105], v[94:95], v[64:65]
    dd 0xcc28406a, 0x1a02791e    ; 04650: v_pk_mul_f32 v[106:107], v[30:31], v[60:61]
    dd 0xcc28406c, 0x1a028d5e    ; 04658: v_pk_mul_f32 v[108:109], v[94:95], v[70:71]
    dd 0xcc28406e, 0x1a02851e    ; 04660: v_pk_mul_f32 v[110:111], v[30:31], v[66:67]
    dd 0xcc284070, 0x1a02915e    ; 04668: v_pk_mul_f32 v[112:113], v[94:95], v[72:73]
    dd 0xcc284072, 0x1a02891e    ; 04670: v_pk_mul_f32 v[114:115], v[30:31], v[68:69]
    dd 0xcc284074, 0x1a02995e    ; 04678: v_pk_mul_f32 v[116:117], v[94:95], v[76:77]
    dd 0xcc284076, 0x1a02611e    ; 04680: v_pk_mul_f32 v[118:119], v[30:31], v[48:49]
    dd 0xcc284078, 0x1a02a55e    ; 04688: v_pk_mul_f32 v[120:121], v[94:95], v[82:83]
    dd 0xcc28405e, 0x1a02951e    ; 04690: v_pk_mul_f32 v[94:95], v[30:31], v[74:75]
    dd 0xc908c360, 0x1e1ec762    ; 04698: v_dual_add_f32 v30, v96, v97 :: v_dual_add_f32 v31, v98, v99
    dd 0x0644cf66    ; 046a0: v_add_f32_e32 v34, v102, v103
    dd 0x064cd76a    ; 046a4: v_add_f32_e32 v38, v106, v107
    dd 0x0654df6e    ; 046a8: v_add_f32_e32 v42, v110, v111
    dd 0xbf870004    ; 046ac: s_delay_alu instid0(VALU_DEP_4)
    dd 0x063c411e    ; 046b0: v_add_f32_e32 v30, v30, v32
    dd 0x063e491f    ; 046b4: v_add_f32_e32 v31, v31, v36
    dd 0x0640c922    ; 046b8: v_add_f32_e32 v32, v34, v100
    dd 0x0644d126    ; 046bc: v_add_f32_e32 v34, v38, v104
    dd 0x0648d92a    ; 046c0: v_add_f32_e32 v36, v42, v108
    dd 0x063c431e    ; 046c4: v_add_f32_e32 v30, v30, v33
    dd 0x063e4b1f    ; 046c8: v_add_f32_e32 v31, v31, v37
    dd 0x0640cb20    ; 046cc: v_add_f32_e32 v32, v32, v101
    dd 0x0642d322    ; 046d0: v_add_f32_e32 v33, v34, v105
    dd 0xbf870194    ; 046d4: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf104124, 0x006d011e, 0x1e008c22    ; 046d8: v_dual_add_f32 v34, v36, v109 :: v_dual_add_f32 v30, v30, v140
    dd 0xc9091b1f, 0x1f212920    ; 046e4: v_dual_add_f32 v31, v31, v141 :: v_dual_add_f32 v32, v32, v148
    dd 0xbf8701a2    ; 046ec: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xc9092b21, 0x21233922    ; 046f0: v_dual_add_f32 v33, v33, v149 :: v_dual_add_f32 v34, v34, v156
    dd 0x0648e772    ; 046f8: v_add_f32_e32 v36, v114, v115
    dd 0xd76d001e, 0x02023f1e    ; 046fc: v_cvt_pk_bf16_f32 v30, v30, v31
    dd 0x064aef76    ; 04704: v_add_f32_e32 v37, v118, v119
    dd 0xbf8704b4    ; 04708: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xd76d001f, 0x02024320    ; 0470c: v_cvt_pk_bf16_f32 v31, v32, v33
    dd 0xd76d001d, 0x02023b09    ; 04714: v_cvt_pk_bf16_f32 v29, v9, v29
    dd 0xbe8200ff, 0xffff0000    ; 0471c: s_mov_b32 s2, 0xffff0000
    dd 0xcf112124, 0x00700002, 0x62401e09    ; 04724: v_dual_add_f32 v9, v36, v112 :: v_dual_bitop2_b32 v98, s2, v30 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 04730: s_mov_b32 s2, 0xffff0000
    dd 0xbf870119    ; 04738: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcf452090, 0x001e0002, 0x2e401f60    ; 0473c: v_dual_lshlrev_b32 v96, 16, v30 :: v_dual_bitop2_b32 v46, s2, v31 bitop3:0x40
    dd 0xc922e309, 0x092a3e90    ; 04748: v_dual_add_f32 v9, v9, v113 :: v_dual_lshlrev_b32 v42, 16, v31
    dd 0xc908e925, 0x2020bf5e    ; 04750: v_dual_add_f32 v32, v37, v116 :: v_dual_add_f32 v33, v94, v95
    dd 0xbe8200ff, 0xffff0000    ; 04758: s_mov_b32 s2, 0xffff0000
    dd 0xbf870199    ; 04760: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf452090, 0x001d0002, 0x5d401d5f    ; 04764: v_dual_lshlrev_b32 v95, 16, v29 :: v_dual_bitop2_b32 v93, s2, v29 bitop3:0x40
    dd 0x06133b09    ; 04770: v_add_f32_e32 v9, v9, v157
    dd 0xbf870193    ; 04774: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xc908eb20, 0x2620f121    ; 04778: v_dual_add_f32 v38, v32, v117 :: v_dual_add_f32 v33, v33, v120
    dd 0xcc284024, 0x1a02b916    ; 04780: v_pk_mul_f32 v[36:37], v[22:23], v[92:93]
    dd 0x30bc0e90    ; 04788: v_lshlrev_b32_e32 v94, 16, v7
    dd 0xbf870214    ; 0478c: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd76d0020, 0x02021322    ; 04790: v_cvt_pk_bf16_f32 v32, v34, v9
    dd 0xcf104126, 0x00a40121, 0x21007909    ; 04798: v_dual_add_f32 v9, v38, v164 :: v_dual_add_f32 v33, v33, v121
    dd 0xbf870214    ; 047a4: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x06d04b24    ; 047a8: v_add_f32_e32 v104, v36, v37
    dd 0xcc284016, 0x1a02bd16    ; 047ac: v_pk_mul_f32 v[22:23], v[22:23], v[94:95]
    dd 0xbe8200ff, 0xffff0000    ; 047b4: s_mov_b32 s2, 0xffff0000
    dd 0xbf8701a9    ; 047bc: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xcf452090, 0x00200002, 0x66402064    ; 047c0: v_dual_lshlrev_b32 v100, 16, v32 :: v_dual_bitop2_b32 v102, s2, v32 bitop3:0x40
    dd 0xc9114b21, 0x2126012f    ; 047cc: v_dual_add_f32 v33, v33, v165 :: v_dual_mov_b32 v38, v47
    dd 0xc9102f16, 0x6922012b    ; 047d4: v_dual_add_f32 v105, v22, v23 :: v_dual_mov_b32 v34, v43
    dd 0xbf870192    ; 047dc: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd76d0021, 0x02024309    ; 047e0: v_cvt_pk_bf16_f32 v33, v9, v33
    dd 0xcc284016, 0x1a026d26    ; 047e8: v_pk_mul_f32 v[22:23], v[38:39], v[54:55]
    dd 0xcc284024, 0x1a027126    ; 047f0: v_pk_mul_f32 v[36:37], v[38:39], v[56:57]
    dd 0xbf870004    ; 047f8: s_delay_alu instid0(VALU_DEP_4)
    dd 0xcc284032, 0x1a026522    ; 047fc: v_pk_mul_f32 v[50:51], v[34:35], v[50:51]
    dd 0xcc284034, 0x1a026922    ; 04804: v_pk_mul_f32 v[52:53], v[34:35], v[52:53]
    dd 0xcc284036, 0x1a027d26    ; 0480c: v_pk_mul_f32 v[54:55], v[38:39], v[62:63]
    dd 0xcc284038, 0x1a027522    ; 04814: v_pk_mul_f32 v[56:57], v[34:35], v[58:59]
    dd 0xcc28403a, 0x1a028126    ; 0481c: v_pk_mul_f32 v[58:59], v[38:39], v[64:65]
    dd 0xcc28403c, 0x1a027922    ; 04824: v_pk_mul_f32 v[60:61], v[34:35], v[60:61]
    dd 0xcc28403e, 0x1a028d26    ; 0482c: v_pk_mul_f32 v[62:63], v[38:39], v[70:71]
    dd 0xcc284040, 0x1a028522    ; 04834: v_pk_mul_f32 v[64:65], v[34:35], v[66:67]
    dd 0xcc284042, 0x1a029126    ; 0483c: v_pk_mul_f32 v[66:67], v[38:39], v[72:73]
    dd 0xcc284044, 0x1a028922    ; 04844: v_pk_mul_f32 v[68:69], v[34:35], v[68:69]
    dd 0xcc284046, 0x1a029926    ; 0484c: v_pk_mul_f32 v[70:71], v[38:39], v[76:77]
    dd 0xcc284030, 0x1a026122    ; 04854: v_pk_mul_f32 v[48:49], v[34:35], v[48:49]
    dd 0xcc284026, 0x1a02a526    ; 0485c: v_pk_mul_f32 v[38:39], v[38:39], v[82:83]
    dd 0xcc284022, 0x1a029522    ; 04864: v_pk_mul_f32 v[34:35], v[34:35], v[74:75]
    dd 0xcf104132, 0x00330134, 0x2b003509    ; 0486c: v_dual_add_f32 v9, v50, v51 :: v_dual_add_f32 v43, v52, v53
    dd 0x065e7338    ; 04878: v_add_f32_e32 v47, v56, v57
    dd 0x06647b3c    ; 0487c: v_add_f32_e32 v50, v60, v61
    dd 0x06668340    ; 04880: v_add_f32_e32 v51, v64, v65
    dd 0x06688b44    ; 04884: v_add_f32_e32 v52, v68, v69
    dd 0xcf104130, 0x00310122, 0x22002330    ; 04888: v_dual_add_f32 v48, v48, v49 :: v_dual_add_f32 v34, v34, v35
    dd 0xc9082d09, 0x0916492b    ; 04894: v_dual_add_f32 v9, v9, v22 :: v_dual_add_f32 v22, v43, v36
    dd 0x06466d2f    ; 0489c: v_add_f32_e32 v35, v47, v54
    dd 0x06487532    ; 048a0: v_add_f32_e32 v36, v50, v58
    dd 0x06567d33    ; 048a4: v_add_f32_e32 v43, v51, v62
    dd 0x065e8534    ; 048a8: v_add_f32_e32 v47, v52, v66
    dd 0x06608d30    ; 048ac: v_add_f32_e32 v48, v48, v70
    dd 0xc9084d22, 0x22082f09    ; 048b0: v_dual_add_f32 v34, v34, v38 :: v_dual_add_f32 v9, v9, v23
    dd 0xc9084b16, 0x16166f23    ; 048b8: v_dual_add_f32 v22, v22, v37 :: v_dual_add_f32 v23, v35, v55
    dd 0x06467724    ; 048c0: v_add_f32_e32 v35, v36, v59
    dd 0x06487f2b    ; 048c4: v_add_f32_e32 v36, v43, v63
    dd 0x064a872f    ; 048c8: v_add_f32_e32 v37, v47, v67
    dd 0x064c8f30    ; 048cc: v_add_f32_e32 v38, v48, v71
    dd 0xc9084f22, 0x22091d09    ; 048d0: v_dual_add_f32 v34, v34, v39 :: v_dual_add_f32 v9, v9, v142
    dd 0xc9091f16, 0x16172d17    ; 048d8: v_dual_add_f32 v22, v22, v143 :: v_dual_add_f32 v23, v23, v150
    dd 0xc9092f23, 0x23253d24    ; 048e0: v_dual_add_f32 v35, v35, v151 :: v_dual_add_f32 v36, v36, v158
    dd 0xbf870214    ; 048e8: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xcf104125, 0x009f0126, 0x2700a625    ; 048ec: v_dual_add_f32 v37, v37, v159 :: v_dual_add_f32 v39, v38, v166
    dd 0x06574f22    ; 048f8: v_add_f32_e32 v43, v34, v167
    dd 0xbf870214    ; 048fc: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd76d0022, 0x02022d09    ; 04900: v_cvt_pk_bf16_f32 v34, v9, v22
    dd 0xd76d0023, 0x02024717    ; 04908: v_cvt_pk_bf16_f32 v35, v23, v35
    dd 0xbf8704c4    ; 04910: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_3) | instid1(SALU_CYCLE_1)
    dd 0xd76d0024, 0x02024b24    ; 04914: v_cvt_pk_bf16_f32 v36, v36, v37
    dd 0x364c42ff, 0xffff0000    ; 0491c: v_and_b32_e32 v38, 0xffff0000, v33
    dd 0xd76d0025, 0x02025727    ; 04924: v_cvt_pk_bf16_f32 v37, v39, v43
    dd 0xbe8200ff, 0xffff0000    ; 0492c: s_mov_b32 s2, 0xffff0000
    dd 0xcf452090, 0x00220002, 0x63402261    ; 04934: v_dual_lshlrev_b32 v97, 16, v34 :: v_dual_bitop2_b32 v99, s2, v34 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 04940: s_mov_b32 s2, 0xffff0000
    dd 0xbf8704a9    ; 04948: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x00230002, 0x2f40232b    ; 0494c: v_dual_lshlrev_b32 v43, 16, v35 :: v_dual_bitop2_b32 v47, s2, v35 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 04958: s_mov_b32 s2, 0xffff0000
    dd 0xcf452090, 0x00240002, 0x67402465    ; 04960: v_dual_lshlrev_b32 v101, 16, v36 :: v_dual_bitop2_b32 v103, s2, v36 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 0496c: s_mov_b32 s2, 0xffff0000
    dd 0xbf870009    ; 04974: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf452090, 0x00250002, 0x27402531    ; 04978: v_dual_lshlrev_b32 v49, 16, v37 :: v_dual_bitop2_b32 v39, s2, v37 bitop3:0x40
    dd 0x30604290    ; 04984: v_lshlrev_b32_e32 v48, 16, v33
    dd 0xcc284016, 0x1a02c518    ; 04988: v_pk_mul_f32 v[22:23], v[24:25], v[98:99]
    dd 0xcc284032, 0x1a02c118    ; 04990: v_pk_mul_f32 v[50:51], v[24:25], v[96:97]
    dd 0xcc284034, 0x1a025d18    ; 04998: v_pk_mul_f32 v[52:53], v[24:25], v[46:47]
    dd 0xcc284036, 0x1a025518    ; 049a0: v_pk_mul_f32 v[54:55], v[24:25], v[42:43]
    dd 0xcc284038, 0x1a02cd18    ; 049a8: v_pk_mul_f32 v[56:57], v[24:25], v[102:103]
    dd 0xcc28403a, 0x1a02c918    ; 049b0: v_pk_mul_f32 v[58:59], v[24:25], v[100:101]
    dd 0xcc28403c, 0x1a024d18    ; 049b8: v_pk_mul_f32 v[60:61], v[24:25], v[38:39]
    dd 0xcc284018, 0x1a026118    ; 049c0: v_pk_mul_f32 v[24:25], v[24:25], v[48:49]
    dd 0x06122d85    ; 049c8: v_add_f32_e32 v9, v133, v22
    dd 0xcf10418a, 0x0032018b, 0x32003416    ; 049cc: v_dual_add_f32 v22, v138, v50 :: v_dual_add_f32 v50, v139, v52
    dd 0xcf104190, 0x0036017a, 0x36003834    ; 049d8: v_dual_add_f32 v52, v144, v54 :: v_dual_add_f32 v54, v122, v56
    dd 0xcf10417b, 0x003a0168, 0x3a003c38    ; 049e4: v_dual_add_f32 v56, v123, v58 :: v_dual_add_f32 v58, v104, v60
    dd 0x06303169    ; 049f0: v_add_f32_e32 v24, v105, v24
    dd 0x06122f09    ; 049f4: v_add_f32_e32 v9, v9, v23
    dd 0x062c6716    ; 049f8: v_add_f32_e32 v22, v22, v51
    dd 0xc9086b32, 0x17326f34    ; 049fc: v_dual_add_f32 v23, v50, v53 :: v_dual_add_f32 v50, v52, v55
    dd 0xc9087336, 0x33347738    ; 04a04: v_dual_add_f32 v51, v54, v57 :: v_dual_add_f32 v52, v56, v59
    dd 0x066a7b3a    ; 04a0c: v_add_f32_e32 v53, v58, v61
    dd 0x06323318    ; 04a10: v_add_f32_e32 v25, v24, v25
    dd 0xd76d0016, 0x02021316    ; 04a14: v_cvt_pk_bf16_f32 v22, v22, v9
    dd 0xd76d0017, 0x02022f32    ; 04a1c: v_cvt_pk_bf16_f32 v23, v50, v23
    dd 0xd76d0018, 0x02026734    ; 04a24: v_cvt_pk_bf16_f32 v24, v52, v51
    dd 0xbf870004    ; 04a2c: s_delay_alu instid0(VALU_DEP_4)
    dd 0xd76d0019, 0x02026b19    ; 04a30: v_cvt_pk_bf16_f32 v25, v25, v53
    dd 0xbfa30016    ; 04a38: s_cbranch_vccz 22
    dd 0xa984361a    ; 04a3c: s_add_nc_u64 s[4:5], s[26:27], s[54:55]
    dd 0xa98a0816    ; 04a40: s_add_nc_u64 s[10:11], s[22:23], s[8:9]
    dd 0x50649c04    ; 04a44: v_add_nc_u64_e32 v[50:51], s[4:5], v[78:79]
    dd 0x50689c0a    ; 04a48: v_add_nc_u64_e32 v[52:53], s[10:11], v[78:79]
    dd 0xbf881f9f    ; 04a4c: s_wait_alu depctr_va_vdst(1)
    dd 0xbf850003    ; 04a50: s_clause 0x3
    dd 0xee07407c, 0x02000000, 0x00000032    ; 04a54: global_store_b128 v[50:51], v[4:7], off
    dd 0xee07407c, 0x0d000000, 0x00280032    ; 04a60: global_store_b128 v[50:51], v[26:29], off offset:10240
    dd 0xee07407c, 0x0f000000, 0x00500032    ; 04a6c: global_store_b128 v[50:51], v[30:33], off offset:20480
    dd 0xee07407c, 0x11000000, 0x00780032    ; 04a78: global_store_b128 v[50:51], v[34:37], off offset:30720
    dd 0xbf880f9f    ; 04a84: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x0b000000, 0x00000034    ; 04a88: global_store_b128 v[52:53], v[22:25], off
    dd 0xbfc50001    ; 04a94: s_wait_xcnt 0x1
    dd 0xbf88ff87    ; 04a98: s_wait_alu depctr_vm_vsrc(1)
    dd 0xc8c6592c, 0x09325b2d    ; 04a9c: v_dual_mul_f32 v9, v44, v44 :: v_dual_mul_f32 v50, v45, v45
    dd 0xbfc50000    ; 04aa4: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 04aa8: s_wait_alu depctr_vm_vsrc(0)
    dd 0xc8c6c562, 0x3334c763    ; 04aac: v_dual_mul_f32 v51, v98, v98 :: v_dual_mul_f32 v52, v99, v99
    dd 0xc8c65128, 0x35365329    ; 04ab4: v_dual_mul_f32 v53, v40, v40 :: v_dual_mul_f32 v54, v41, v41
    dd 0xc8c6c160, 0x3738c361    ; 04abc: v_dual_mul_f32 v55, v96, v96 :: v_dual_mul_f32 v56, v97, v97
    dd 0xc8c6ad56, 0x393aaf57    ; 04ac4: v_dual_mul_f32 v57, v86, v86 :: v_dual_mul_f32 v58, v87, v87
    dd 0xc8c65d2e, 0x2e2e5f2f    ; 04acc: v_dual_mul_f32 v46, v46, v46 :: v_dual_mul_f32 v47, v47, v47
    dd 0xc8c6a954, 0x3b3cab55    ; 04ad4: v_dual_mul_f32 v59, v84, v84 :: v_dual_mul_f32 v60, v85, v85
    dd 0xc8c6552a, 0x3d3e572b    ; 04adc: v_dual_mul_f32 v61, v42, v42 :: v_dual_mul_f32 v62, v43, v43
    dd 0xc8c6b55a, 0x3f40b75b    ; 04ae4: v_dual_mul_f32 v63, v90, v90 :: v_dual_mul_f32 v64, v91, v91
    dd 0xc8c6cd66, 0x4142cf67    ; 04aec: v_dual_mul_f32 v65, v102, v102 :: v_dual_mul_f32 v66, v103, v103
    dd 0xc8c6b158, 0x4344b359    ; 04af4: v_dual_mul_f32 v67, v88, v88 :: v_dual_mul_f32 v68, v89, v89
    dd 0xc8c6c964, 0x4546cb65    ; 04afc: v_dual_mul_f32 v69, v100, v100 :: v_dual_mul_f32 v70, v101, v101
    dd 0xcf451090, 0x00180090, 0x28001629    ; 04b04: v_dual_lshlrev_b32 v41, 16, v24 :: v_dual_lshlrev_b32 v40, 16, v22
    dd 0x365630ff, 0xffff0000    ; 04b10: v_and_b32_e32 v43, 0xffff0000, v24
    dd 0x36542cff, 0xffff0000    ; 04b18: v_and_b32_e32 v42, 0xffff0000, v22
    dd 0xc8c6b95c, 0x4748bb5d    ; 04b20: v_dual_mul_f32 v71, v92, v92 :: v_dual_mul_f32 v72, v93, v93
    dd 0xc8c64d26, 0x494a4f27    ; 04b28: v_dual_mul_f32 v73, v38, v38 :: v_dual_mul_f32 v74, v39, v39
    dd 0xc8c6bd5e, 0x4b4cbf5f    ; 04b30: v_dual_mul_f32 v75, v94, v94 :: v_dual_mul_f32 v76, v95, v95
    dd 0xc8c66130, 0x30306331    ; 04b38: v_dual_mul_f32 v48, v48, v48 :: v_dual_mul_f32 v49, v49, v49
    dd 0xcf451090, 0x00190090, 0x26001727    ; 04b40: v_dual_lshlrev_b32 v39, 16, v25 :: v_dual_lshlrev_b32 v38, 16, v23
    dd 0x365a32ff, 0xffff0000    ; 04b4c: v_and_b32_e32 v45, 0xffff0000, v25
    dd 0xbe8200ff, 0xffff0000    ; 04b54: s_mov_b32 s2, 0xffff0000
    dd 0xbf870009    ; 04b5c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf112109, 0x00350002, 0x2c401709    ; 04b60: v_dual_add_f32 v9, v9, v53 :: v_dual_bitop2_b32 v44, s2, v23 bitop3:0x40
    dd 0x066a7739    ; 04b6c: v_add_f32_e32 v53, v57, v59
    dd 0x0672873f    ; 04b70: v_add_f32_e32 v57, v63, v67
    dd 0xcc284028, 0x1a025128    ; 04b74: v_pk_mul_f32 v[40:41], v[40:41], v[40:41]
    dd 0xcc28402a, 0x1a02552a    ; 04b7c: v_pk_mul_f32 v[42:43], v[42:43], v[42:43]
    dd 0x06769747    ; 04b84: v_add_f32_e32 v59, v71, v75
    dd 0xcc284026, 0x1a024d26    ; 04b88: v_pk_mul_f32 v[38:39], v[38:39], v[38:39]
    dd 0xcc28402c, 0x1a02592c    ; 04b90: v_pk_mul_f32 v[44:45], v[44:45], v[44:45]
    dd 0x06126d09    ; 04b98: v_add_f32_e32 v9, v9, v54
    dd 0x066a7935    ; 04b9c: v_add_f32_e32 v53, v53, v60
    dd 0x066c8939    ; 04ba0: v_add_f32_e32 v54, v57, v68
    dd 0xcc294028, 0x1a025528    ; 04ba4: v_pk_add_f32 v[40:41], v[40:41], v[42:43]
    dd 0x0654993b    ; 04bac: v_add_f32_e32 v42, v59, v76
    dd 0xcc294026, 0x1a025926    ; 04bb0: v_pk_add_f32 v[38:39], v[38:39], v[44:45]
    dd 0x06121332    ; 04bb8: v_add_f32_e32 v9, v50, v9
    dd 0xc9086b3a, 0x2b2c6d40    ; 04bbc: v_dual_add_f32 v43, v58, v53 :: v_dual_add_f32 v44, v64, v54
    dd 0xbf870194    ; 04bc4: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x06545548    ; 04bc8: v_add_f32_e32 v42, v72, v42
    dd 0xcf204128, 0x00000109, 0x0900372d    ; 04bcc: v_dual_mov_b32 v45, v40 :: v_dual_add_f32 v9, v9, v55
    dd 0xbf870193    ; 04bd8: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x06567b2b    ; 04bdc: v_add_f32_e32 v43, v43, v61
    dd 0xcf10412c, 0x0045012a, 0x2a00302c    ; 04be0: v_dual_add_f32 v44, v44, v69 :: v_dual_add_f32 v42, v42, v48
    dd 0xbf870193    ; 04bec: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x7e5a02e9, 0x0000002d    ; 04bf0: v_mov_b32_dpp v45, v45 dpp8:[0,0,0,0,0,0,0,0]
    dd 0xcf104133, 0x0009012e, 0x2b002b09    ; 04bf8: v_dual_add_f32 v9, v51, v9 :: v_dual_add_f32 v43, v46, v43
    dd 0xbf870193    ; 04c04: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x06585941    ; 04c08: v_add_f32_e32 v44, v65, v44
    dd 0xc9085549, 0x2a2c5a80    ; 04c0c: v_dual_add_f32 v42, v73, v42 :: v_dual_add_f32 v45, 0, v45
    dd 0xbf870113    ; 04c14: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcf104109, 0x0038012b, 0x2b003e09    ; 04c18: v_dual_add_f32 v9, v9, v56 :: v_dual_add_f32 v43, v43, v62
    dd 0xcf10412c, 0x0046012a, 0x2a00312c    ; 04c24: v_dual_add_f32 v44, v44, v70 :: v_dual_add_f32 v42, v42, v49
    dd 0xbf870112    ; 04c30: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcf204129, 0x00000134, 0x3000092e    ; 04c34: v_dual_mov_b32 v46, v41 :: v_dual_add_f32 v48, v52, v9
    dd 0xc908572f, 0x2b2c5942    ; 04c40: v_dual_add_f32 v43, v47, v43 :: v_dual_add_f32 v44, v66, v44
    dd 0xbf870193    ; 04c48: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x0654554a    ; 04c4c: v_add_f32_e32 v42, v74, v42
    dd 0x7e5c02e9, 0x0000002e    ; 04c50: v_mov_b32_dpp v46, v46 dpp8:[0,0,0,0,0,0,0,0]
    dd 0xcf208126, 0x00000127, 0x2f000009    ; 04c58: v_dual_mov_b32 v9, v38 :: v_dual_mov_b32 v47, v39
    dd 0xca100128, 0x31320129    ; 04c64: v_dual_mov_b32 v49, v40 :: v_dual_mov_b32 v50, v41
    dd 0xbf870193    ; 04c6c: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x065a5d2d    ; 04c70: v_add_f32_e32 v45, v45, v46
    dd 0x7e1202e9, 0x00000009    ; 04c74: v_mov_b32_dpp v9, v9 dpp8:[0,0,0,0,0,0,0,0]
    dd 0xbf870214    ; 04c7c: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x7e5e02e9, 0x0000002f    ; 04c80: v_mov_b32_dpp v47, v47 dpp8:[0,0,0,0,0,0,0,0]
    dd 0x7e6202e9, 0x24924931    ; 04c88: v_mov_b32_dpp v49, v49 dpp8:[1,1,1,1,1,1,1,1]
    dd 0x7e6402e9, 0x24924932    ; 04c90: v_mov_b32_dpp v50, v50 dpp8:[1,1,1,1,1,1,1,1]
    dd 0xbf870194    ; 04c98: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xca080126, 0x2e081280    ; 04c9c: v_dual_mov_b32 v46, v38 :: v_dual_add_f32 v9, 0, v9
    dd 0xcf204127, 0x0000012d, 0x2d003133    ; 04ca4: v_dual_mov_b32 v51, v39 :: v_dual_add_f32 v45, v45, v49
    dd 0x7e620328    ; 04cb0: v_mov_b32_e32 v49, v40
    dd 0xbf870213    ; 04cb4: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x7e5c02e9, 0x2492492e    ; 04cb8: v_mov_b32_dpp v46, v46 dpp8:[1,1,1,1,1,1,1,1]
    dd 0x06125f09    ; 04cc0: v_add_f32_e32 v9, v9, v47
    dd 0xbf8701d4    ; 04cc4: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_4) | instid1(VALU_DEP_3)
    dd 0x7e6602e9, 0x24924933    ; 04cc8: v_mov_b32_dpp v51, v51 dpp8:[1,1,1,1,1,1,1,1]
    dd 0x065a652d    ; 04cd0: v_add_f32_e32 v45, v45, v50
    dd 0x7e6202e9, 0x49249231    ; 04cd4: v_mov_b32_dpp v49, v49 dpp8:[2,2,2,2,2,2,2,2]
    dd 0x7e5e0329    ; 04cdc: v_mov_b32_e32 v47, v41
    dd 0xc9105d09, 0x092e0126    ; 04ce0: v_dual_add_f32 v9, v9, v46 :: v_dual_mov_b32 v46, v38
    dd 0xca080127, 0x322c632d    ; 04ce8: v_dual_mov_b32 v50, v39 :: v_dual_add_f32 v45, v45, v49
    dd 0xbf870193    ; 04cf0: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x7e5e02e9, 0x4924922f    ; 04cf4: v_mov_b32_dpp v47, v47 dpp8:[2,2,2,2,2,2,2,2]
    dd 0x06126709    ; 04cfc: v_add_f32_e32 v9, v9, v51
    dd 0xbf870214    ; 04d00: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x7e5c02e9, 0x4924922e    ; 04d04: v_mov_b32_dpp v46, v46 dpp8:[2,2,2,2,2,2,2,2]
    dd 0x7e6402e9, 0x49249232    ; 04d0c: v_mov_b32_dpp v50, v50 dpp8:[2,2,2,2,2,2,2,2]
    dd 0xbf870224    ; 04d14: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0xcf204128, 0x0000012d, 0x2d002f31    ; 04d18: v_dual_mov_b32 v49, v40 :: v_dual_add_f32 v45, v45, v47
    dd 0x7e5e0329    ; 04d24: v_mov_b32_e32 v47, v41
    dd 0xc9105d09, 0x092e0126    ; 04d28: v_dual_add_f32 v9, v9, v46 :: v_dual_mov_b32 v46, v38
    dd 0xbf870223    ; 04d30: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0x7e6202e9, 0x6db6db31    ; 04d34: v_mov_b32_dpp v49, v49 dpp8:[3,3,3,3,3,3,3,3]
    dd 0x7e660327    ; 04d3c: v_mov_b32_e32 v51, v39
    dd 0x7e5e02e9, 0x6db6db2f    ; 04d40: v_mov_b32_dpp v47, v47 dpp8:[3,3,3,3,3,3,3,3]
    dd 0xbf870254    ; 04d48: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_4) | instid1(VALU_DEP_4)
    dd 0x06126509    ; 04d4c: v_add_f32_e32 v9, v9, v50
    dd 0x7e5c02e9, 0x6db6db2e    ; 04d50: v_mov_b32_dpp v46, v46 dpp8:[3,3,3,3,3,3,3,3]
    dd 0x065a632d    ; 04d58: v_add_f32_e32 v45, v45, v49
    dd 0x7e6602e9, 0x6db6db33    ; 04d5c: v_mov_b32_dpp v51, v51 dpp8:[3,3,3,3,3,3,3,3]
    dd 0xca100128, 0x31320129    ; 04d64: v_dual_mov_b32 v49, v40 :: v_dual_mov_b32 v50, v41
    dd 0x06125d09    ; 04d6c: v_add_f32_e32 v9, v9, v46
    dd 0xbf870194    ; 04d70: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xc9105f2d, 0x2d2e0126    ; 04d74: v_dual_add_f32 v45, v45, v47 :: v_dual_mov_b32 v46, v38
    dd 0x7e6202e9, 0x92492431    ; 04d7c: v_mov_b32_dpp v49, v49 dpp8:[4,4,4,4,4,4,4,4]
    dd 0xbf870214    ; 04d84: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x7e6402e9, 0x92492432    ; 04d88: v_mov_b32_dpp v50, v50 dpp8:[4,4,4,4,4,4,4,4]
    dd 0xcf108109, 0x00330127, 0x2f000009    ; 04d90: v_dual_add_f32 v9, v9, v51 :: v_dual_mov_b32 v47, v39
    dd 0xbf870214    ; 04d9c: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x7e5c02e9, 0x9249242e    ; 04da0: v_mov_b32_dpp v46, v46 dpp8:[4,4,4,4,4,4,4,4]
    dd 0xcf10812d, 0x00310128, 0x3100002d    ; 04da8: v_dual_add_f32 v45, v45, v49 :: v_dual_mov_b32 v49, v40
    dd 0x7e660329    ; 04db4: v_mov_b32_e32 v51, v41
    dd 0xbf870214    ; 04db8: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x7e5e02e9, 0x9249242f    ; 04dbc: v_mov_b32_dpp v47, v47 dpp8:[4,4,4,4,4,4,4,4]
    dd 0x06125d09    ; 04dc4: v_add_f32_e32 v9, v9, v46
    dd 0xbf870234    ; 04dc8: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_2) | instid1(VALU_DEP_4)
    dd 0x065a652d    ; 04dcc: v_add_f32_e32 v45, v45, v50
    dd 0x7e6202e9, 0xb6db6d31    ; 04dd0: v_mov_b32_dpp v49, v49 dpp8:[5,5,5,5,5,5,5,5]
    dd 0x7e6602e9, 0xb6db6d33    ; 04dd8: v_mov_b32_dpp v51, v51 dpp8:[5,5,5,5,5,5,5,5]
    dd 0xca080126, 0x2e085f09    ; 04de0: v_dual_mov_b32 v46, v38 :: v_dual_add_f32 v9, v9, v47
    dd 0xbf870233    ; 04de8: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(VALU_DEP_4)
    dd 0xcf204127, 0x0000012d, 0x2d00312f    ; 04dec: v_dual_mov_b32 v47, v39 :: v_dual_add_f32 v45, v45, v49
    dd 0x7e620328    ; 04df8: v_mov_b32_e32 v49, v40
    dd 0x7e5002e9, 0xffffff28    ; 04dfc: v_mov_b32_dpp v40, v40 dpp8:[7,7,7,7,7,7,7,7]
    dd 0x7e5c02e9, 0xb6db6d2e    ; 04e04: v_mov_b32_dpp v46, v46 dpp8:[5,5,5,5,5,5,5,5]
    dd 0xbf870004    ; 04e0c: s_delay_alu instid0(VALU_DEP_4)
    dd 0x7e5e02e9, 0xb6db6d2f    ; 04e10: v_mov_b32_dpp v47, v47 dpp8:[5,5,5,5,5,5,5,5]
    dd 0x065a672d    ; 04e18: v_add_f32_e32 v45, v45, v51
    dd 0x7e6202e9, 0xdb6db631    ; 04e1c: v_mov_b32_dpp v49, v49 dpp8:[6,6,6,6,6,6,6,6]
    dd 0x7e640329    ; 04e24: v_mov_b32_e32 v50, v41
    dd 0x7e5202e9, 0xffffff29    ; 04e28: v_mov_b32_dpp v41, v41 dpp8:[7,7,7,7,7,7,7,7]
    dd 0xc9105d09, 0x092e0126    ; 04e30: v_dual_add_f32 v9, v9, v46 :: v_dual_mov_b32 v46, v38
    dd 0x7e4c02e9, 0xffffff26    ; 04e38: v_mov_b32_dpp v38, v38 dpp8:[7,7,7,7,7,7,7,7]
    dd 0xbf870224    ; 04e40: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0x7e6402e9, 0xdb6db632    ; 04e44: v_mov_b32_dpp v50, v50 dpp8:[6,6,6,6,6,6,6,6]
    dd 0x065a632d    ; 04e4c: v_add_f32_e32 v45, v45, v49
    dd 0x06125f09    ; 04e50: v_add_f32_e32 v9, v9, v47
    dd 0x7e5c02e9, 0xdb6db62e    ; 04e54: v_mov_b32_dpp v46, v46 dpp8:[6,6,6,6,6,6,6,6]
    dd 0x7e5e0327    ; 04e5c: v_mov_b32_e32 v47, v39
    dd 0x7e4e02e9, 0xffffff27    ; 04e60: v_mov_b32_dpp v39, v39 dpp8:[7,7,7,7,7,7,7,7]
    dd 0xcf10812d, 0x00320130, 0x3100002d    ; 04e68: v_dual_add_f32 v45, v45, v50 :: v_dual_mov_b32 v49, v48
    dd 0xbf870214    ; 04e74: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x06125d09    ; 04e78: v_add_f32_e32 v9, v9, v46
    dd 0x7e5e02e9, 0xdb6db62f    ; 04e7c: v_mov_b32_dpp v47, v47 dpp8:[6,6,6,6,6,6,6,6]
    dd 0xbf870213    ; 04e84: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xcf20412c, 0x0000012d, 0x2800282e    ; 04e88: v_dual_mov_b32 v46, v44 :: v_dual_add_f32 v40, v45, v40
    dd 0x7e6202e9, 0x00000031    ; 04e94: v_mov_b32_dpp v49, v49 dpp8:[0,0,0,0,0,0,0,0]
    dd 0xbf870193    ; 04e9c: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf20412b, 0x00000109, 0x09002f2d    ; 04ea0: v_dual_mov_b32 v45, v43 :: v_dual_add_f32 v9, v9, v47
    dd 0x7e5c02e9, 0x0000002e    ; 04eac: v_mov_b32_dpp v46, v46 dpp8:[0,0,0,0,0,0,0,0]
    dd 0xbf870214    ; 04eb4: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x06505328    ; 04eb8: v_add_f32_e32 v40, v40, v41
    dd 0x06526280    ; 04ebc: v_add_f32_e32 v41, 0, v49
    dd 0xbf8701a4    ; 04ec0: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0x7e5a02e9, 0x0000002d    ; 04ec4: v_mov_b32_dpp v45, v45 dpp8:[0,0,0,0,0,0,0,0]
    dd 0xc9104d09, 0x0926012a    ; 04ecc: v_dual_add_f32 v9, v9, v38 :: v_dual_mov_b32 v38, v42
    dd 0xcf204130, 0x00000129, 0x29002e2f    ; 04ed4: v_dual_mov_b32 v47, v48 :: v_dual_add_f32 v41, v41, v46
    dd 0xbf870192    ; 04ee0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf104080, 0x002d0109, 0x0900272d    ; 04ee4: v_dual_add_f32 v45, 0, v45 :: v_dual_add_f32 v9, v9, v39
    dd 0x7e4c02e9, 0x00000026    ; 04ef0: v_mov_b32_dpp v38, v38 dpp8:[0,0,0,0,0,0,0,0]
    dd 0xbf8701a3    ; 04ef8: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0x7e5e02e9, 0x2492492f    ; 04efc: v_mov_b32_dpp v47, v47 dpp8:[1,1,1,1,1,1,1,1]
    dd 0xca10012c, 0x272e012b    ; 04f04: v_dual_mov_b32 v39, v44 :: v_dual_mov_b32 v46, v43
    dd 0xc9081328, 0x09264d2d    ; 04f0c: v_dual_add_f32 v9, v40, v9 :: v_dual_add_f32 v38, v45, v38
    dd 0xbf870193    ; 04f14: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x06505f29    ; 04f18: v_add_f32_e32 v40, v41, v47
    dd 0x7e4e02e9, 0x24924927    ; 04f1c: v_mov_b32_dpp v39, v39 dpp8:[1,1,1,1,1,1,1,1]
    dd 0xbf8701b4    ; 04f24: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_2) | instid1(VALU_DEP_3)
    dd 0x7e5c02e9, 0x2492492e    ; 04f28: v_mov_b32_dpp v46, v46 dpp8:[1,1,1,1,1,1,1,1]
    dd 0xcf20812a, 0x00000130, 0x2d000029    ; 04f30: v_dual_mov_b32 v41, v42 :: v_dual_mov_b32 v45, v48
    dd 0x7e5e032c    ; 04f3c: v_mov_b32_e32 v47, v44
    dd 0xc9084f28, 0x27265d26    ; 04f40: v_dual_add_f32 v39, v40, v39 :: v_dual_add_f32 v38, v38, v46
    dd 0xbf870213    ; 04f48: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x7e5202e9, 0x24924929    ; 04f4c: v_mov_b32_dpp v41, v41 dpp8:[1,1,1,1,1,1,1,1]
    dd 0x7e5a02e9, 0x4924922d    ; 04f54: v_mov_b32_dpp v45, v45 dpp8:[2,2,2,2,2,2,2,2]
    dd 0xbf870224    ; 04f5c: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0x7e5e02e9, 0x4924922f    ; 04f60: v_mov_b32_dpp v47, v47 dpp8:[2,2,2,2,2,2,2,2]
    dd 0xcf20812b, 0x0000012a, 0x2e000028    ; 04f68: v_dual_mov_b32 v40, v43 :: v_dual_mov_b32 v46, v42
    dd 0x064c5326    ; 04f74: v_add_f32_e32 v38, v38, v41
    dd 0xbf870194    ; 04f78: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf108127, 0x002d0130, 0x29000027    ; 04f7c: v_dual_add_f32 v39, v39, v45 :: v_dual_mov_b32 v41, v48
    dd 0x7e5002e9, 0x49249228    ; 04f88: v_mov_b32_dpp v40, v40 dpp8:[2,2,2,2,2,2,2,2]
    dd 0xbf870194    ; 04f90: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x7e5c02e9, 0x4924922e    ; 04f94: v_mov_b32_dpp v46, v46 dpp8:[2,2,2,2,2,2,2,2]
    dd 0xcf20412c, 0x00000127, 0x27002f2d    ; 04f9c: v_dual_mov_b32 v45, v44 :: v_dual_add_f32 v39, v39, v47
    dd 0xbf870214    ; 04fa8: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x7e5202e9, 0x6db6db29    ; 04fac: v_mov_b32_dpp v41, v41 dpp8:[3,3,3,3,3,3,3,3]
    dd 0xcf108126, 0x0028012b, 0x28000026    ; 04fb4: v_dual_add_f32 v38, v38, v40 :: v_dual_mov_b32 v40, v43
    dd 0xbf870193    ; 04fc0: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x7e5a02e9, 0x6db6db2d    ; 04fc4: v_mov_b32_dpp v45, v45 dpp8:[3,3,3,3,3,3,3,3]
    dd 0xcf20412a, 0x00000127, 0x2700292f    ; 04fcc: v_dual_mov_b32 v47, v42 :: v_dual_add_f32 v39, v39, v41
    dd 0xbf870213    ; 04fd8: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x064c5d26    ; 04fdc: v_add_f32_e32 v38, v38, v46
    dd 0x7e5002e9, 0x6db6db28    ; 04fe0: v_mov_b32_dpp v40, v40 dpp8:[3,3,3,3,3,3,3,3]
    dd 0x7e520330    ; 04fe8: v_mov_b32_e32 v41, v48
    dd 0xbf870224    ; 04fec: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0x7e5e02e9, 0x6db6db2f    ; 04ff0: v_mov_b32_dpp v47, v47 dpp8:[3,3,3,3,3,3,3,3]
    dd 0xcf108127, 0x002d012c, 0x2d000027    ; 04ff8: v_dual_add_f32 v39, v39, v45 :: v_dual_mov_b32 v45, v44
    dd 0x064c5126    ; 05004: v_add_f32_e32 v38, v38, v40
    dd 0xbf870224    ; 05008: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0x7e5202e9, 0x92492429    ; 0500c: v_mov_b32_dpp v41, v41 dpp8:[4,4,4,4,4,4,4,4]
    dd 0xcf20812b, 0x0000012a, 0x2e000028    ; 05014: v_dual_mov_b32 v40, v43 :: v_dual_mov_b32 v46, v42
    dd 0x7e5a02e9, 0x9249242d    ; 05020: v_mov_b32_dpp v45, v45 dpp8:[4,4,4,4,4,4,4,4]
    dd 0xbf870193    ; 05028: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xc9085f26, 0x26265327    ; 0502c: v_dual_add_f32 v38, v38, v47 :: v_dual_add_f32 v39, v39, v41
    dd 0x7e5002e9, 0x92492428    ; 05034: v_mov_b32_dpp v40, v40 dpp8:[4,4,4,4,4,4,4,4]
    dd 0xbf8701a4    ; 0503c: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0x7e5c02e9, 0x9249242e    ; 05040: v_mov_b32_dpp v46, v46 dpp8:[4,4,4,4,4,4,4,4]
    dd 0xcf208130, 0x0000012c, 0x2f000029    ; 05048: v_dual_mov_b32 v41, v48 :: v_dual_mov_b32 v47, v44
    dd 0xc9085b27, 0x27265126    ; 05054: v_dual_add_f32 v39, v39, v45 :: v_dual_add_f32 v38, v38, v40
    dd 0x7e50032b    ; 0505c: v_mov_b32_e32 v40, v43
    dd 0xbf870213    ; 05060: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x7e5202e9, 0xb6db6d29    ; 05064: v_mov_b32_dpp v41, v41 dpp8:[5,5,5,5,5,5,5,5]
    dd 0x7e5e02e9, 0xb6db6d2f    ; 0506c: v_mov_b32_dpp v47, v47 dpp8:[5,5,5,5,5,5,5,5]
    dd 0xbf88ef9f    ; 05074: s_wait_alu depctr_va_vdst(14)
    dd 0xdb7c7c60, 0x00001e83    ; 05078: ds_store_b128 v131, v[30:33] offset:31840
    dd 0xbf88ff83    ; 05080: s_wait_alu depctr_vm_vsrc(0)
    dd 0x063c5d26    ; 05084: v_add_f32_e32 v30, v38, v46
    dd 0x7e5002e9, 0xb6db6d28    ; 05088: v_mov_b32_dpp v40, v40 dpp8:[5,5,5,5,5,5,5,5]
    dd 0x063e5327    ; 05090: v_add_f32_e32 v31, v39, v41
    dd 0xdb7c7a60, 0x00001a83    ; 05094: ds_store_b128 v131, v[26:29] offset:31328
    dd 0xdb7c7860, 0x00000483    ; 0509c: ds_store_b128 v131, v[4:7] offset:30816
    dd 0xdb7c7860, 0x00002284    ; 050a4: ds_store_b128 v132, v[34:37] offset:30816
    dd 0xbf88ff87    ; 050ac: s_wait_alu depctr_vm_vsrc(1)
    dd 0xc908511e, 0x04045f1f    ; 050b0: v_dual_add_f32 v4, v30, v40 :: v_dual_add_f32 v5, v31, v47
    dd 0xca10012a, 0x06060130    ; 050b8: v_dual_mov_b32 v6, v42 :: v_dual_mov_b32 v7, v48
    dd 0x7e6002e9, 0xffffff30    ; 050c0: v_mov_b32_dpp v48, v48 dpp8:[7,7,7,7,7,7,7,7]
    dd 0x7e34032c    ; 050c8: v_mov_b32_e32 v26, v44
    dd 0x7e5802e9, 0xffffff2c    ; 050cc: v_mov_b32_dpp v44, v44 dpp8:[7,7,7,7,7,7,7,7]
    dd 0xbf870254    ; 050d4: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_4) | instid1(VALU_DEP_4)
    dd 0x7e0c02e9, 0xb6db6d06    ; 050d8: v_mov_b32_dpp v6, v6 dpp8:[5,5,5,5,5,5,5,5]
    dd 0x7e0e02e9, 0xdb6db607    ; 050e0: v_mov_b32_dpp v7, v7 dpp8:[6,6,6,6,6,6,6,6]
    dd 0x7e36032b    ; 050e8: v_mov_b32_e32 v27, v43
    dd 0x7e5602e9, 0xffffff2b    ; 050ec: v_mov_b32_dpp v43, v43 dpp8:[7,7,7,7,7,7,7,7]
    dd 0x7e3402e9, 0xdb6db61a    ; 050f4: v_mov_b32_dpp v26, v26 dpp8:[6,6,6,6,6,6,6,6]
    dd 0xc9080d04, 0x04040f05    ; 050fc: v_dual_add_f32 v4, v4, v6 :: v_dual_add_f32 v5, v5, v7
    dd 0xbf8701b4    ; 05104: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_2) | instid1(VALU_DEP_3)
    dd 0x7e3602e9, 0xdb6db61b    ; 05108: v_mov_b32_dpp v27, v27 dpp8:[6,6,6,6,6,6,6,6]
    dd 0x7e0c032a    ; 05110: v_mov_b32_e32 v6, v42
    dd 0x7e5402e9, 0xffffff2a    ; 05114: v_mov_b32_dpp v42, v42 dpp8:[7,7,7,7,7,7,7,7]
    dd 0xc9083505, 0x05043704    ; 0511c: v_dual_add_f32 v5, v5, v26 :: v_dual_add_f32 v4, v4, v27
    dd 0xbf870093    ; 05124: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x7e0c02e9, 0xdb6db606    ; 05128: v_mov_b32_dpp v6, v6 dpp8:[6,6,6,6,6,6,6,6]
    dd 0xc9086105, 0x05040d04    ; 05130: v_dual_add_f32 v5, v5, v48 :: v_dual_add_f32 v4, v4, v6
    dd 0xbf870091    ; 05138: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xc9085905, 0x05045704    ; 0513c: v_dual_add_f32 v5, v5, v44 :: v_dual_add_f32 v4, v4, v43
    dd 0x06085504    ; 05144: v_add_f32_e32 v4, v4, v42
    dd 0xbf8700c1    ; 05148: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_1)
    dd 0x06080905    ; 0514c: v_add_f32_e32 v4, v5, v4
    dd 0xbf880f9f    ; 05150: s_wait_alu depctr_va_vdst(0)
    dd 0x360a0087    ; 05154: v_and_b32_e32 v5, 7, v0
    dd 0x7c9a0a80    ; 05158: v_cmp_ne_u32_e32 vcc_lo, 0, v5
    dd 0xbe84206a    ; 0515c: s_and_saveexec_b32 s4, vcc_lo
    dd 0xbfa5000a    ; 05160: s_cbranch_execz 10
    dd 0xbe85007e    ; 05164: s_mov_b32 s5, exec_lo
    dd 0x7d9a0a81    ; 05168: v_cmpx_ne_u32_e32 1, v5
    dd 0xd44a0002, 0x02020a82    ; 0516c: v_cmp_eq_u32_e64 s2, 2, v5
    dd 0xbf870001    ; 05174: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd5010002, 0x000a1104    ; 05178: v_cndmask_b32_e64 v2, v4, v8, s2
    dd 0x8c7e057e    ; 05180: s_or_b32 exec_lo, exec_lo, s5
    dd 0xbf870001    ; 05184: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7ea00302    ; 05188: v_mov_b32_e32 v80, v2
    dd 0x8c7e047e    ; 0518c: s_or_b32 exec_lo, exec_lo, s4
    dd 0xbe82206a    ; 05190: s_and_saveexec_b32 s2, vcc_lo
    dd 0xbfa50007    ; 05194: s_cbranch_execz 7
    dd 0xbe84007e    ; 05198: s_mov_b32 s4, exec_lo
    dd 0x7d9a0a81    ; 0519c: v_cmpx_ne_u32_e32 1, v5
    dd 0x7c940a82    ; 051a0: v_cmp_eq_u32_e32 vcc_lo, 2, v5
    dd 0x02020709    ; 051a4: v_cndmask_b32_e32 v1, v9, v3, vcc_lo
    dd 0x8c7e047e    ; 051a8: s_or_b32 exec_lo, exec_lo, s4
    dd 0xbf870001    ; 051ac: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7ea20301    ; 051b0: v_mov_b32_e32 v81, v1
    dd 0x8c7e027e    ; 051b4: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbf870009    ; 051b8: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe82007e    ; 051bc: s_mov_b32 s2, exec_lo
    dd 0x7d980a84    ; 051c0: v_cmpx_gt_u32_e32 4, v5
    dd 0xbfa5000f    ; 051c4: s_cbranch_execz 15
    dd 0x8404894d    ; 051c8: s_lshl_b32 s4, s77, 9
    dd 0x8405834e    ; 051cc: s_lshl_b32 s5, s78, 3
    dd 0xbf870499    ; 051d0: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8c040504    ; 051d4: s_or_b32 s4, s4, s5
    dd 0x8104ff04, 0x00049e00    ; 051d8: s_add_co_i32 s4, s4, 0x49e00
    dd 0xbf870099    ; 051e0: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6570001, 0x0011ff4e, 0x00000180    ; 051e4: v_and_or_b32 v1, v78, 0x180, s4
    dd 0xd6460001, 0x04050705    ; 051f0: v_lshl_add_u32 v1, v5, 3, v1
    dd 0xbf880f9f    ; 051f8: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340000, 0x00005001    ; 051fc: ds_store_b64 v1, v[80:81]
    dd 0x8c7e027e    ; 05204: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbfc60000    ; 05208: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 0520c: s_barrier_signal -1
    dd 0xbf88ff83    ; 05210: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf552084, 0x0082008f, 0x2b400001    ; 05214: v_dual_lshrrev_b32 v1, 4, v130 :: v_dual_bitop2_b32 v43, 15, v0 bitop3:0x40
    dd 0x36040090    ; 05220: v_and_b32_e32 v2, 16, v0
    dd 0x16060aff, 0x00000090    ; 05224: v_mul_u32_u24_e32 v3, 0x90, v5
    dd 0xbe940081    ; 0522c: s_mov_b32 s20, 1
    dd 0xbf8700b3    ; 05230: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(VALU_DEP_1)
    dd 0x160856ff, 0x00002820    ; 05234: v_mul_u32_u24_e32 v4, 0x2820, v43
    dd 0x160a56ff, 0x00000090    ; 0523c: v_mul_u32_u24_e32 v5, 0x90, v43
    dd 0x30040481    ; 05244: v_lshlrev_b32_e32 v2, 1, v2
    dd 0xd655002a, 0x040a0803    ; 05248: v_add3_u32 v42, s3, v4, v2
    dd 0xbf870003    ; 05250: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd655004c, 0x040a0a15    ; 05254: v_add3_u32 v76, s21, v5, v2
    dd 0xd655004d, 0x040a0615    ; 0525c: v_add3_u32 v77, s21, v3, v2
    dd 0xbf94ffff    ; 05264: s_barrier_wait 0xffff
    dd 0xbfcb0001    ; 05268: s_wait_tensorcnt 0x1
    dd 0xbf881f9f    ; 0526c: s_wait_alu depctr_va_vdst(1)
    dd 0xdbfc0010, 0x0600004c    ; 05270: ds_load_b128 v[6:9], v76 offset:16
    dd 0xdbfc0000, 0x1a00002a    ; 05278: ds_load_b128 v[26:29], v42
    dd 0xdbfc0010, 0x1e00002a    ; 05280: ds_load_b128 v[30:33], v42 offset:16
    dd 0xbf880f9f    ; 05288: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc0000, 0x0200004c    ; 0528c: ds_load_b128 v[2:5], v76
    dd 0xdbfc0910, 0x2600004d    ; 05294: ds_load_b128 v[38:41], v77 offset:2320
    dd 0xdbfc0900, 0x2200004d    ; 0529c: ds_load_b128 v[34:37], v77 offset:2304
    dd 0xdbfc0040, 0x2c00004c    ; 052a4: ds_load_b128 v[44:47], v76 offset:64
    dd 0xdbfc0050, 0x3000004c    ; 052ac: ds_load_b128 v[48:51], v76 offset:80
    dd 0xdbfc0040, 0x3400002a    ; 052b4: ds_load_b128 v[52:55], v42 offset:64
    dd 0xdbfc0050, 0x3800002a    ; 052bc: ds_load_b128 v[56:59], v42 offset:80
    dd 0xdbfc0950, 0x4000004d    ; 052c4: ds_load_b128 v[64:67], v77 offset:2384
    dd 0xdbfc0940, 0x3c00004d    ; 052cc: ds_load_b128 v[60:63], v77 offset:2368
    dd 0xbfc60008    ; 052d4: s_wait_dscnt 0x8
    dd 0xcc620044, 0x1a02051a    ; 052d8: v_wmma_f32_16x16x32_bf16 v[68:75], v[26:33], v[2:9], 0
    dd 0xbfc60006    ; 052e0: s_wait_dscnt 0x6
    dd 0xcc620002, 0x1a02451a    ; 052e4: v_wmma_f32_16x16x32_bf16 v[2:9], v[26:33], v[34:41], 0
    dd 0xbfc60002    ; 052ec: s_wait_dscnt 0x2
    dd 0xbf870326    ; 052f0: s_delay_alu instid0(TRANS32_DEP_2) | instskip(SKIP_1) | instid1(TRANS32_DEP_2)
    dd 0xcc620044, 0x1d125934    ; 052f4: v_wmma_f32_16x16x32_bf16 v[68:75], v[52:59], v[44:51], v[68:75]
    dd 0xbfc60000    ; 052fc: s_wait_dscnt 0x0
    dd 0xcc620002, 0x1c0a7934    ; 05300: v_wmma_f32_16x16x32_bf16 v[2:9], v[52:59], v[60:67], v[2:9]
    dd 0xbe9f0080    ; 05308: s_mov_b32 s31, 0
    dd 0x811eff3e, 0x00000100    ; 0530c: s_add_co_i32 s30, s62, 0x100
    dd 0xbe9d00ff, 0x0000a000    ; 05314: s_mov_b32 s29, 0xa000
    dd 0xbfc60000    ; 0531c: s_wait_dscnt 0x0
    dd 0xbe9c0098    ; 05320: s_mov_b32 s28, 24
    dd 0xbe9a00ff, 0x00180000    ; 05324: s_mov_b32 s26, 0x180000
    dd 0xbe9900ff, 0x00800000    ; 0532c: s_mov_b32 s25, 0x800000
    dd 0xbe9800ff, 0x07100000    ; 05334: s_mov_b32 s24, 0x7100000
    dd 0xbe9b0019    ; 0533c: s_mov_b32 s27, s25
    dd 0x8104ff15, 0x00000d80    ; 05340: s_add_co_i32 s4, s21, 0xd80
    dd 0xa9963c1e    ; 05348: s_add_nc_u64 s[22:23], s[30:31], s[60:61]
    dd 0xbe9e00ff, 0x00010000    ; 0534c: s_mov_b32 s30, 0x10000
    dd 0x8b02ff17, 0x01ffffff    ; 05354: s_and_b32 s2, s23, 0x1ffffff
    dd 0xbf870499    ; 0535c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8c17ff02, 0x80000000    ; 05360: s_or_b32 s23, s2, 0x80000000
    dd 0xd0710001, 0x7c100000, 0x7c7c1814    ; 05368: tensor_load_to_lds s[20:23], s[24:31] th:TH_LOAD_NT
    dd 0x7e000000    ; 05374: v_nop
    dd 0xbfcb0001    ; 05378: s_wait_tensorcnt 0x1
    dd 0xdbfc0d90, 0x5400004c    ; 0537c: ds_load_b128 v[84:87], v76 offset:3472
    dd 0xdbfc0080, 0x5800002a    ; 05384: ds_load_b128 v[88:91], v42 offset:128
    dd 0xdbfc0090, 0x5c00002a    ; 0538c: ds_load_b128 v[92:95], v42 offset:144
    dd 0xdbfc0d80, 0x5000004c    ; 05394: ds_load_b128 v[80:83], v76 offset:3456
    dd 0xdbfc1690, 0x6400004d    ; 0539c: ds_load_b128 v[100:103], v77 offset:5776
    dd 0xdbfc1680, 0x6000004d    ; 053a4: ds_load_b128 v[96:99], v77 offset:5760
    dd 0xdbfc0dc0, 0x6800004c    ; 053ac: ds_load_b128 v[104:107], v76 offset:3520
    dd 0xdbfc0dd0, 0x6c00004c    ; 053b4: ds_load_b128 v[108:111], v76 offset:3536
    dd 0xdbfc00c0, 0x7000002a    ; 053bc: ds_load_b128 v[112:115], v42 offset:192
    dd 0xdbfc00d0, 0x7400002a    ; 053c4: ds_load_b128 v[116:119], v42 offset:208
    dd 0xdbfc16d0, 0x7c00004d    ; 053cc: ds_load_b128 v[124:127], v77 offset:5840
    dd 0xdbfc16c0, 0x7800004d    ; 053d4: ds_load_b128 v[120:123], v77 offset:5824
    dd 0xbfc60008    ; 053dc: s_wait_dscnt 0x8
    dd 0xcc620044, 0x1d12a158    ; 053e0: v_wmma_f32_16x16x32_bf16 v[68:75], v[88:95], v[80:87], v[68:75]
    dd 0xbfc60006    ; 053e8: s_wait_dscnt 0x6
    dd 0xcc620002, 0x1c0ac158    ; 053ec: v_wmma_f32_16x16x32_bf16 v[2:9], v[88:95], v[96:103], v[2:9]
    dd 0xbfc60002    ; 053f4: s_wait_dscnt 0x2
    dd 0xbf870326    ; 053f8: s_delay_alu instid0(TRANS32_DEP_2) | instskip(SKIP_1) | instid1(TRANS32_DEP_2)
    dd 0xcc620044, 0x1d12d170    ; 053fc: v_wmma_f32_16x16x32_bf16 v[68:75], v[112:119], v[104:111], v[68:75]
    dd 0xbfc60000    ; 05404: s_wait_dscnt 0x0
    dd 0xcc620002, 0x1c0af170    ; 05408: v_wmma_f32_16x16x32_bf16 v[2:9], v[112:119], v[120:127], v[2:9]
    dd 0xbfc60000    ; 05410: s_wait_dscnt 0x0
    dd 0xbe83001f    ; 05414: s_mov_b32 s3, s31
    dd 0x8102ff3e, 0x00000180    ; 05418: s_add_co_i32 s2, s62, 0x180
    dd 0xbe8c0014    ; 05420: s_mov_b32 s12, s20
    dd 0xbf07c104    ; 05424: s_cmp_lg_u32 s4, -1
    dd 0xa98e3c02    ; 05428: s_add_nc_u64 s[14:15], s[2:3], s[60:61]
    dd 0x980d8004    ; 0542c: s_cselect_b32 s13, s4, 0
    dd 0x8b02ff0f, 0x01ffffff    ; 05430: s_and_b32 s2, s15, 0x1ffffff
    dd 0xbf870499    ; 05438: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8c0fff02, 0x80000000    ; 0543c: s_or_b32 s15, s2, 0x80000000
    dd 0xd0710001, 0x7c100000, 0x7c7c180c    ; 05444: tensor_load_to_lds s[12:15], s[24:31] th:TH_LOAD_NT
    dd 0x7e000000    ; 05450: v_nop
    dd 0xbfcb0001    ; 05454: s_wait_tensorcnt 0x1
    dd 0xbf886f9f    ; 05458: s_wait_alu depctr_va_vdst(6)
    dd 0xdbfc0010, 0x1e00004c    ; 0545c: ds_load_b128 v[30:33], v76 offset:16
    dd 0xdbfc0100, 0x2200002a    ; 05464: ds_load_b128 v[34:37], v42 offset:256
    dd 0xdbfc0110, 0x2600002a    ; 0546c: ds_load_b128 v[38:41], v42 offset:272
    dd 0xdbfc0000, 0x1a00004c    ; 05474: ds_load_b128 v[26:29], v76
    dd 0xbf885f9f    ; 0547c: s_wait_alu depctr_va_vdst(5)
    dd 0xdbfc0910, 0x3000004d    ; 05480: ds_load_b128 v[48:51], v77 offset:2320
    dd 0xdbfc0900, 0x2c00004d    ; 05488: ds_load_b128 v[44:47], v77 offset:2304
    dd 0xbf884f9f    ; 05490: s_wait_alu depctr_va_vdst(4)
    dd 0xdbfc0040, 0x3400004c    ; 05494: ds_load_b128 v[52:55], v76 offset:64
    dd 0xdbfc0050, 0x3800004c    ; 0549c: ds_load_b128 v[56:59], v76 offset:80
    dd 0xdbfc0140, 0x3c00002a    ; 054a4: ds_load_b128 v[60:63], v42 offset:320
    dd 0xdbfc0150, 0x4000002a    ; 054ac: ds_load_b128 v[64:67], v42 offset:336
    dd 0xbf883f9f    ; 054b4: s_wait_alu depctr_va_vdst(3)
    dd 0xdbfc0950, 0x5400004d    ; 054b8: ds_load_b128 v[84:87], v77 offset:2384
    dd 0xdbfc0940, 0x5000004d    ; 054c0: ds_load_b128 v[80:83], v77 offset:2368
    dd 0xbfc60008    ; 054c8: s_wait_dscnt 0x8
    dd 0xcc620044, 0x1d123522    ; 054cc: v_wmma_f32_16x16x32_bf16 v[68:75], v[34:41], v[26:33], v[68:75]
    dd 0xbfc60006    ; 054d4: s_wait_dscnt 0x6
    dd 0xcc620002, 0x1c0a5922    ; 054d8: v_wmma_f32_16x16x32_bf16 v[2:9], v[34:41], v[44:51], v[2:9]
    dd 0xbfc60002    ; 054e0: s_wait_dscnt 0x2
    dd 0xbf870326    ; 054e4: s_delay_alu instid0(TRANS32_DEP_2) | instskip(SKIP_1) | instid1(TRANS32_DEP_2)
    dd 0xcc620044, 0x1d12693c    ; 054e8: v_wmma_f32_16x16x32_bf16 v[68:75], v[60:67], v[52:59], v[68:75]
    dd 0xbfc60000    ; 054f0: s_wait_dscnt 0x0
    dd 0xcc620002, 0x1c0aa13c    ; 054f4: v_wmma_f32_16x16x32_bf16 v[2:9], v[60:67], v[80:87], v[2:9]
    dd 0xbfc60000    ; 054fc: s_wait_dscnt 0x0
    dd 0xbfcb0000    ; 05500: s_wait_tensorcnt 0x0
    dd 0xbf886f9f    ; 05504: s_wait_alu depctr_va_vdst(6)
    dd 0xdbfc0d90, 0x5c00004c    ; 05508: ds_load_b128 v[92:95], v76 offset:3472
    dd 0xdbfc0180, 0x6000002a    ; 05510: ds_load_b128 v[96:99], v42 offset:384
    dd 0xdbfc0190, 0x6400002a    ; 05518: ds_load_b128 v[100:103], v42 offset:400
    dd 0xdbfc0d80, 0x5800004c    ; 05520: ds_load_b128 v[88:91], v76 offset:3456
    dd 0xbf885f9f    ; 05528: s_wait_alu depctr_va_vdst(5)
    dd 0xdbfc1690, 0x6c00004d    ; 0552c: ds_load_b128 v[108:111], v77 offset:5776
    dd 0xdbfc1680, 0x6800004d    ; 05534: ds_load_b128 v[104:107], v77 offset:5760
    dd 0xbf884f9f    ; 0553c: s_wait_alu depctr_va_vdst(4)
    dd 0xdbfc0dc0, 0x7000004c    ; 05540: ds_load_b128 v[112:115], v76 offset:3520
    dd 0xdbfc0dd0, 0x7400004c    ; 05548: ds_load_b128 v[116:119], v76 offset:3536
    dd 0xdbfc01c0, 0x7800002a    ; 05550: ds_load_b128 v[120:123], v42 offset:448
    dd 0xdbfc01d0, 0x7c00002a    ; 05558: ds_load_b128 v[124:127], v42 offset:464
    dd 0xdbfc16d0, 0x8800004d    ; 05560: ds_load_b128 v[136:139], v77 offset:5840
    dd 0xdbfc16c0, 0x8400004d    ; 05568: ds_load_b128 v[132:135], v77 offset:5824
    dd 0xbfc60008    ; 05570: s_wait_dscnt 0x8
    dd 0xcc620044, 0x1d12b160    ; 05574: v_wmma_f32_16x16x32_bf16 v[68:75], v[96:103], v[88:95], v[68:75]
    dd 0xbfc60006    ; 0557c: s_wait_dscnt 0x6
    dd 0xcc620002, 0x1c0ad160    ; 05580: v_wmma_f32_16x16x32_bf16 v[2:9], v[96:103], v[104:111], v[2:9]
    dd 0xbfc60002    ; 05588: s_wait_dscnt 0x2
    dd 0xbf870326    ; 0558c: s_delay_alu instid0(TRANS32_DEP_2) | instskip(SKIP_1) | instid1(TRANS32_DEP_2)
    dd 0xcc620044, 0x1d12e178    ; 05590: v_wmma_f32_16x16x32_bf16 v[68:75], v[120:127], v[112:119], v[68:75]
    dd 0xbfc60000    ; 05598: s_wait_dscnt 0x0
    dd 0xcc620002, 0x1c0b0978    ; 0559c: v_wmma_f32_16x16x32_bf16 v[2:9], v[120:127], v[132:139], v[2:9]
    dd 0xbfc60000    ; 055a4: s_wait_dscnt 0x0
    dd 0x163402ff, 0x00000300    ; 055a8: v_mul_u32_u24_e32 v26, 0x300, v1
    dd 0x30585682    ; 055b0: v_lshlrev_b32_e32 v44, 2, v43
    dd 0xd44c0002, 0x02025688    ; 055b4: v_cmp_gt_u32_e64 s2, 8, v43
    dd 0xbf870002    ; 055bc: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd655001a, 0x04b23415    ; 055c0: v_add3_u32 v26, s21, v26, v44
    dd 0xbf880f9f    ; 055c8: s_wait_alu depctr_va_vdst(0)
    dd 0xd8381800, 0x0045441a    ; 055cc: ds_store_2addr_b32 v26, v68, v69 offset1:24
    dd 0xd8384830, 0x0047461a    ; 055d4: ds_store_2addr_b32 v26, v70, v71 offset0:48 offset1:72
    dd 0xd8387860, 0x0049481a    ; 055dc: ds_store_2addr_b32 v26, v72, v73 offset0:96 offset1:120
    dd 0xd838a890, 0x004b4a1a    ; 055e4: ds_store_2addr_b32 v26, v74, v75 offset0:144 offset1:168
    dd 0xbe832002    ; 055ec: s_and_saveexec_b32 s3, s2
    dd 0xbfa50008    ; 055f0: s_cbranch_execz 8
    dd 0xd8382810, 0x0003021a    ; 055f4: ds_store_2addr_b32 v26, v2, v3 offset0:16 offset1:40
    dd 0xd8385840, 0x0005041a    ; 055fc: ds_store_2addr_b32 v26, v4, v5 offset0:64 offset1:88
    dd 0xd8388870, 0x0007061a    ; 05604: ds_store_2addr_b32 v26, v6, v7 offset0:112 offset1:136
    dd 0xd838b8a0, 0x0009081a    ; 0560c: ds_store_2addr_b32 v26, v8, v9 offset0:160 offset1:184
    dd 0x8c7e037e    ; 05614: s_or_b32 exec_lo, exec_lo, s3
    dd 0xbfc60000    ; 05618: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 0561c: s_barrier_signal -1
    dd 0xbf94ffff    ; 05620: s_barrier_wait 0xffff
    dd 0xbe83007e    ; 05624: s_mov_b32 s3, exec_lo
    dd 0x7d9200ff, 0x0000027f    ; 05628: v_cmpx_lt_u32_e32 0x27f, v0
    dd 0x8d03037e    ; 05630: s_xor_b32 s3, exec_lo, s3
    dd 0xbf870009    ; 05634: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe832203    ; 05638: s_or_saveexec_b32 s3, s3
    dd 0x7e5e0248    ; 0563c: v_mov_b32_e32 v47, s72
    dd 0x8d7e037e    ; 05640: s_xor_b32 exec_lo, exec_lo, s3
    dd 0xbfa50144    ; 05644: s_cbranch_execz 324
    dd 0xbf88ff8f    ; 05648: s_wait_alu depctr_vm_vsrc(3)
    dd 0x160400ff, 0x00000667    ; 0564c: v_mul_u32_u24_e32 v2, 0x667, v0
    dd 0x8b04814c    ; 05654: s_and_b32 s4, s76, 1
    dd 0xbf8700a9    ; 05658: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x84058204    ; 0565c: s_lshl_b32 s5, s4, 2
    dd 0xbf88ff87    ; 05660: s_wait_alu depctr_vm_vsrc(1)
    dd 0x320e0490    ; 05664: v_lshrrev_b32_e32 v7, 16, v2
    dd 0x8d068405    ; 05668: s_xor_b32 s6, s5, 4
    dd 0xbf870091    ; 0566c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd7050002, 0x02015107    ; 05670: v_mul_lo_u16 v2.l, v7.l, 40
    dd 0xd7040002, 0x02020500    ; 05678: v_sub_nc_u16 v2.l, v0.l, v2.l
    dd 0xbf870001    ; 05680: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7e0cd702    ; 05684: v_cvt_u32_u16_e32 v6, v2.l
    dd 0xbe85007e    ; 05688: s_mov_b32 s5, exec_lo
    dd 0x7d720483    ; 0568c: v_cmpx_lt_u16_e32 3, v2.l
    dd 0x8d05057e    ; 05690: s_xor_b32 s5, exec_lo, s5
    dd 0xbfa5007f    ; 05694: s_cbranch_execz 127
    dd 0xd7030002, 0x02018906    ; 05698: v_add_nc_u16 v2.l, v6.l, -4
    dd 0x16060eff, 0x00000060    ; 056a0: v_mul_u32_u24_e32 v3, 0x60, v7
    dd 0x7c720c8f    ; 056a8: v_cmp_lt_u16_e32 vcc_lo, 15, v6.l
    dd 0xbf870093    ; 056ac: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd7624002, 0x0201ff02, 0x000000ff    ; 056b0: v_and_b16 v2.h, v2.l, 0xff op_sel:[0,0,1]
    dd 0xd7054802, 0x0201ff02, 0x000000ab    ; 056bc: v_mul_lo_u16 v2.h, v2.h, 0xab op_sel:[1,0,1]
    dd 0xbf8700a1    ; 056c8: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd7395002, 0x0202048a    ; 056cc: v_lshrrev_b16 v2.h, 10, v2.h op_sel:[0,1,1]
    dd 0xbf88ff83    ; 056d4: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e10d782    ; 056d8: v_cvt_u32_u16_e32 v8, v2.h
    dd 0xd7054802, 0x02010d02    ; 056dc: v_mul_lo_u16 v2.h, v2.h, 6 op_sel:[1,0,1]
    dd 0xbf870112    ; 056e4: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x30081081    ; 056e8: v_lshlrev_b32_e32 v4, 1, v8
    dd 0xd7041002, 0x02020502    ; 056ec: v_sub_nc_u16 v2.l, v2.l, v2.h op_sel:[0,1,0]
    dd 0xbf870112    ; 056f4: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd6570004, 0x00110504    ; 056f8: v_and_or_b32 v4, v4, 2, s4
    dd 0xd7380002, 0x02020482    ; 05700: v_lshlrev_b16 v2.l, 2, v2.l
    dd 0xbf870112    ; 05708: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd60b0003, 0x040dff04, 0x00006c00    ; 0570c: v_mad_u32_u24 v3, v4, 0x6c00, v3
    dd 0x360404ff, 0x000000fc    ; 05718: v_and_b32_e32 v2, 0xfc, v2
    dd 0xbf870091    ; 05720: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x30120482    ; 05724: v_lshlrev_b32_e32 v9, 2, v2
    dd 0xd655002a, 0x03fe1303, 0x00028200    ; 05728: v_add3_u32 v42, v3, v9, 0x28200
    dd 0xbf880f9f    ; 05734: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc0000, 0x0200002a    ; 05738: ds_load_b128 v[2:5], v42
    dd 0xdbfc6c00, 0x1a00002a    ; 05740: ds_load_b128 v[26:29], v42 offset:27648
    dd 0xdbfc1b00, 0x1e00002a    ; 05748: ds_load_b128 v[30:33], v42 offset:6912
    dd 0xdbfc8700, 0x2200002a    ; 05750: ds_load_b128 v[34:37], v42 offset:34560
    dd 0xdbfc3600, 0x2600002a    ; 05758: ds_load_b128 v[38:41], v42 offset:13824
    dd 0xdbfca200, 0x2e00002a    ; 05760: ds_load_b128 v[46:49], v42 offset:41472
    dd 0xdbfc5100, 0x3200002a    ; 05768: ds_load_b128 v[50:53], v42 offset:20736
    dd 0xdbfcbd00, 0x3600002a    ; 05770: ds_load_b128 v[54:57], v42 offset:48384
    dd 0xbfc60007    ; 05778: s_wait_dscnt 0x7
    dd 0xcc294004, 0x0a010104    ; 0577c: v_pk_add_f32 v[4:5], v[4:5], 0 op_sel_hi:[1,0]
    dd 0xcc294002, 0x0a010102    ; 05784: v_pk_add_f32 v[2:3], v[2:3], 0 op_sel_hi:[1,0]
    dd 0xbfc60006    ; 0578c: s_wait_dscnt 0x6
    dd 0xbf870112    ; 05790: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc294004, 0x1a023904    ; 05794: v_pk_add_f32 v[4:5], v[4:5], v[28:29]
    dd 0xcc294002, 0x1a023502    ; 0579c: v_pk_add_f32 v[2:3], v[2:3], v[26:27]
    dd 0xbfc60005    ; 057a4: s_wait_dscnt 0x5
    dd 0xbf870112    ; 057a8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc294004, 0x1a024104    ; 057ac: v_pk_add_f32 v[4:5], v[4:5], v[32:33]
    dd 0xcc294002, 0x1a023d02    ; 057b4: v_pk_add_f32 v[2:3], v[2:3], v[30:31]
    dd 0xbfc60004    ; 057bc: s_wait_dscnt 0x4
    dd 0xbf870112    ; 057c0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc294004, 0x1a024904    ; 057c4: v_pk_add_f32 v[4:5], v[4:5], v[36:37]
    dd 0xcc294002, 0x1a024502    ; 057cc: v_pk_add_f32 v[2:3], v[2:3], v[34:35]
    dd 0xbfc60003    ; 057d4: s_wait_dscnt 0x3
    dd 0xbf870112    ; 057d8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc294004, 0x1a025104    ; 057dc: v_pk_add_f32 v[4:5], v[4:5], v[40:41]
    dd 0xcc294002, 0x1a024d02    ; 057e4: v_pk_add_f32 v[2:3], v[2:3], v[38:39]
    dd 0xbfc60002    ; 057ec: s_wait_dscnt 0x2
    dd 0xbf870112    ; 057f0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc294004, 0x1a026104    ; 057f4: v_pk_add_f32 v[4:5], v[4:5], v[48:49]
    dd 0xcc294002, 0x1a025d02    ; 057fc: v_pk_add_f32 v[2:3], v[2:3], v[46:47]
    dd 0xbfc60001    ; 05804: s_wait_dscnt 0x1
    dd 0xbf870112    ; 05808: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc294004, 0x1a026904    ; 0580c: v_pk_add_f32 v[4:5], v[4:5], v[52:53]
    dd 0xcc294002, 0x1a026502    ; 05814: v_pk_add_f32 v[2:3], v[2:3], v[50:51]
    dd 0xbfc60000    ; 0581c: s_wait_dscnt 0x0
    dd 0xbf870112    ; 05820: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc294004, 0x1a027104    ; 05824: v_pk_add_f32 v[4:5], v[4:5], v[56:57]
    dd 0xcc294002, 0x1a026d02    ; 0582c: v_pk_add_f32 v[2:3], v[2:3], v[54:55]
    dd 0xbe8a206a    ; 05834: s_and_saveexec_b32 s10, vcc_lo
    dd 0xbfa50015    ; 05838: s_cbranch_execz 21
    dd 0x960bff06, 0x00006c00    ; 0583c: s_mul_i32 s11, s6, 0x6c00
    dd 0xbf870499    ; 05844: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x810bff0b, 0x00028200    ; 05848: s_add_co_i32 s11, s11, 0x28200
    dd 0xd60b0002, 0x002dff08, 0x00001b00    ; 05850: v_mad_u32_u24 v2, v8, 0x1b00, s11
    dd 0xbf870091    ; 0585c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd60b0002, 0x0409ff07, 0x00000060    ; 05860: v_mad_u32_u24 v2, v7, 0x60, v2
    dd 0xd6550004, 0x03fe1302, 0xffffca00    ; 0586c: v_add3_u32 v4, v2, v9, 0xffffca00
    dd 0xbf880f9f    ; 05878: s_wait_alu depctr_va_vdst(0)
    dd 0xd8dc0100, 0x02000004    ; 0587c: ds_load_2addr_b32 v[2:3], v4 offset1:1
    dd 0xbf88ff83    ; 05884: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd8dc0302, 0x04000004    ; 05888: ds_load_2addr_b32 v[4:5], v4 offset0:2 offset1:3
    dd 0x8c7e0a7e    ; 05890: s_or_b32 exec_lo, exec_lo, s10
    dd 0xbe853005    ; 05894: s_and_not1_saveexec_b32 s5, s5
    dd 0xbfa50092    ; 05898: s_cbranch_execz 146
    dd 0xbe8a007e    ; 0589c: s_mov_b32 s10, exec_lo
    dd 0x7d7a0c80    ; 058a0: v_cmpx_ne_u16_e32 0, v6.l
    dd 0x8d0a0a7e    ; 058a4: s_xor_b32 s10, exec_lo, s10
    dd 0xbfa50042    ; 058a8: s_cbranch_execz 66
    dd 0xbfc60000    ; 058ac: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 058b0: s_wait_alu depctr_vm_vsrc(0)
    dd 0xca100080, 0x05040080    ; 058b4: v_dual_mov_b32 v5, 0 :: v_dual_mov_b32 v4, 0
    dd 0xca100080, 0x03020080    ; 058bc: v_dual_mov_b32 v3, 0 :: v_dual_mov_b32 v2, 0
    dd 0xbe8b007e    ; 058c4: s_mov_b32 s11, exec_lo
    dd 0xbf068004    ; 058c8: s_cmp_eq_u32 s4, 0
    dd 0xbfa10020    ; 058cc: s_cbranch_scc0 32
    dd 0x7d740c81    ; 058d0: v_cmpx_eq_u16_e32 1, v6.l
    dd 0xbfa50036    ; 058d4: s_cbranch_execz 54
    dd 0xca220080, 0x05020e83    ; 058d8: v_dual_mov_b32 v5, 0 :: v_dual_lshlrev_b32 v2, 3, v7
    dd 0xbf870001    ; 058e0: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd6560002, 0x04091206    ; 058e4: v_lshl_or_b32 v2, s6, 9, v2
    dd 0xbe8600ff, 0x00049e00    ; 058ec: s_mov_b32 s6, 0x49e00
    dd 0xbf870481    ; 058f4: s_delay_alu instid0(VALU_DEP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf210105, 0x00000006, 0x02000204    ; 058f8: v_dual_mov_b32 v4, v5 :: v_dual_add_nc_u32 v2, s6, v2
    dd 0xbf880f9f    ; 05904: s_wait_alu depctr_va_vdst(0)
    dd 0xd9dc1000, 0x1a000002    ; 05908: ds_load_2addr_b64 v[26:29], v2 offset1:16
    dd 0xd9dc3020, 0x1e000002    ; 05910: ds_load_2addr_b64 v[30:33], v2 offset0:32 offset1:48
    dd 0xbfc60001    ; 05918: s_wait_dscnt 0x1
    dd 0xbf88ff83    ; 0591c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcc294002, 0x0a01011a    ; 05920: v_pk_add_f32 v[2:3], v[26:27], 0 op_sel_hi:[1,0]
    dd 0xbf8700a1    ; 05928: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xcc294002, 0x1a023902    ; 0592c: v_pk_add_f32 v[2:3], v[2:3], v[28:29]
    dd 0xbfc60000    ; 05934: s_wait_dscnt 0x0
    dd 0xcc294002, 0x1a023d02    ; 05938: v_pk_add_f32 v[2:3], v[2:3], v[30:31]
    dd 0xbf870001    ; 05940: s_delay_alu instid0(VALU_DEP_1)
    dd 0xcc294002, 0x1a024102    ; 05944: v_pk_add_f32 v[2:3], v[2:3], v[32:33]
    dd 0xbfa00018    ; 0594c: s_branch 24
    dd 0x7d7a0c83    ; 05950: v_cmpx_ne_u16_e32 3, v6.l
    dd 0xbfa50016    ; 05954: s_cbranch_execz 22
    dd 0x84068906    ; 05958: s_lshl_b32 s6, s6, 9
    dd 0xbf870499    ; 0595c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8106ff06, 0x00049e00    ; 05960: s_add_co_i32 s6, s6, 0x49e00
    dd 0xd6560002, 0x00190707    ; 05968: v_lshl_or_b32 v2, v7, 3, s6
    dd 0xbf870001    ; 05970: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd6460002, 0x04090506    ; 05974: v_lshl_add_u32 v2, v6, 2, v2
    dd 0xbf880f9f    ; 0597c: s_wait_alu depctr_va_vdst(0)
    dd 0xd8dc3f1f, 0x08000002    ; 05980: ds_load_2addr_b32 v[8:9], v2 offset0:31 offset1:63
    dd 0xd8d8017c, 0x05000002    ; 05988: ds_load_b32 v5, v2 offset:380
    dd 0xbf88ff83    ; 05990: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a0404c4    ; 05994: v_add_nc_u32_e32 v2, -4, v2
    dd 0xbf880f9f    ; 05998: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d80000, 0x02000002    ; 0599c: ds_load_b32 v2, v2
    dd 0xbfc60002    ; 059a4: s_wait_dscnt 0x2
    dd 0xca100109, 0x04020108    ; 059a8: v_dual_mov_b32 v4, v9 :: v_dual_mov_b32 v3, v8
    dd 0x8c7e0b7e    ; 059b0: s_or_b32 exec_lo, exec_lo, s11
    dd 0xbe86300a    ; 059b4: s_and_not1_saveexec_b32 s6, s10
    dd 0xbfa50049    ; 059b8: s_cbranch_execz 73
    dd 0xbfc60000    ; 059bc: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 059c0: s_wait_alu depctr_vm_vsrc(0)
    dd 0x30040e83    ; 059c4: v_lshlrev_b32_e32 v2, 3, v7
    dd 0xbf870091    ; 059c8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6560002, 0x04091204    ; 059cc: v_lshl_or_b32 v2, s4, 9, v2
    dd 0x4a1004ff, 0x00049e00    ; 059d4: v_add_nc_u32_e32 v8, 0x49e00, v2
    dd 0xbf880f9f    ; 059dc: s_wait_alu depctr_va_vdst(0)
    dd 0xd9dc1000, 0x02000008    ; 059e0: ds_load_2addr_b64 v[2:5], v8 offset1:16
    dd 0xd9dc9080, 0x1a000008    ; 059e8: ds_load_2addr_b64 v[26:29], v8 offset0:128 offset1:144
    dd 0xd9dc3020, 0x1e000008    ; 059f0: ds_load_2addr_b64 v[30:33], v8 offset0:32 offset1:48
    dd 0xd9dc5040, 0x22000008    ; 059f8: ds_load_2addr_b64 v[34:37], v8 offset0:64 offset1:80
    dd 0xd9dc7060, 0x26000008    ; 05a00: ds_load_2addr_b64 v[38:41], v8 offset0:96 offset1:112
    dd 0xd9dcb0a0, 0x2e000008    ; 05a08: ds_load_2addr_b64 v[46:49], v8 offset0:160 offset1:176
    dd 0xd9dcd0c0, 0x32000008    ; 05a10: ds_load_2addr_b64 v[50:53], v8 offset0:192 offset1:208
    dd 0xd9dcf0e0, 0x36000008    ; 05a18: ds_load_2addr_b64 v[54:57], v8 offset0:224 offset1:240
    dd 0xbfc60007    ; 05a20: s_wait_dscnt 0x7
    dd 0x06040480    ; 05a24: v_add_f32_e32 v2, 0, v2
    dd 0xbfc60006    ; 05a28: s_wait_dscnt 0x6
    dd 0xbf88ff83    ; 05a2c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xc9083480, 0x08020680    ; 05a30: v_dual_add_f32 v8, 0, v26 :: v_dual_add_f32 v3, 0, v3
    dd 0xbf870112    ; 05a38: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xc9083680, 0x09020902    ; 05a3c: v_dual_add_f32 v9, 0, v27 :: v_dual_add_f32 v2, v2, v4
    dd 0xc9083908, 0x04020b03    ; 05a44: v_dual_add_f32 v4, v8, v28 :: v_dual_add_f32 v3, v3, v5
    dd 0xbfc60005    ; 05a4c: s_wait_dscnt 0x5
    dd 0xbf870122    ; 05a50: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xc9083b09, 0x05023d02    ; 05a54: v_dual_add_f32 v5, v9, v29 :: v_dual_add_f32 v2, v2, v30
    dd 0xbfc60002    ; 05a5c: s_wait_dscnt 0x2
    dd 0xc9085d04, 0x04023f03    ; 05a60: v_dual_add_f32 v4, v4, v46 :: v_dual_add_f32 v3, v3, v31
    dd 0xbf870112    ; 05a68: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xc9085f05, 0x05024102    ; 05a6c: v_dual_add_f32 v5, v5, v47 :: v_dual_add_f32 v2, v2, v32
    dd 0xc9086104, 0x04024303    ; 05a74: v_dual_add_f32 v4, v4, v48 :: v_dual_add_f32 v3, v3, v33
    dd 0xbf870122    ; 05a7c: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xc9086305, 0x05024502    ; 05a80: v_dual_add_f32 v5, v5, v49 :: v_dual_add_f32 v2, v2, v34
    dd 0xbfc60001    ; 05a88: s_wait_dscnt 0x1
    dd 0xc9086504, 0x04024703    ; 05a8c: v_dual_add_f32 v4, v4, v50 :: v_dual_add_f32 v3, v3, v35
    dd 0xbf870112    ; 05a94: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xc9086705, 0x05024902    ; 05a98: v_dual_add_f32 v5, v5, v51 :: v_dual_add_f32 v2, v2, v36
    dd 0xc9086904, 0x04024b03    ; 05aa0: v_dual_add_f32 v4, v4, v52 :: v_dual_add_f32 v3, v3, v37
    dd 0xbf870122    ; 05aa8: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xc9086b05, 0x05024d02    ; 05aac: v_dual_add_f32 v5, v5, v53 :: v_dual_add_f32 v2, v2, v38
    dd 0xbfc60000    ; 05ab4: s_wait_dscnt 0x0
    dd 0xcf104104, 0x00360103, 0x08002704    ; 05ab8: v_dual_add_f32 v4, v4, v54 :: v_dual_add_f32 v8, v3, v39
    dd 0xbf870112    ; 05ac4: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xc9086f05, 0x05025102    ; 05ac8: v_dual_add_f32 v5, v5, v55 :: v_dual_add_f32 v2, v2, v40
    dd 0x06067104    ; 05ad0: v_add_f32_e32 v3, v4, v56
    dd 0xbf870193    ; 05ad4: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x06085308    ; 05ad8: v_add_f32_e32 v4, v8, v41
    dd 0x060a7305    ; 05adc: v_add_f32_e32 v5, v5, v57
    dd 0x8c7e067e    ; 05ae0: s_or_b32 exec_lo, exec_lo, s6
    dd 0xbf8700b9    ; 05ae4: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(VALU_DEP_1)
    dd 0x8c7e057e    ; 05ae8: s_or_b32 exec_lo, exec_lo, s5
    dd 0x4a0e0e4b    ; 05aec: v_add_nc_u32_e32 v7, s75, v7
    dd 0xbe84007e    ; 05af0: s_mov_b32 s4, exec_lo
    dd 0x7d880e48    ; 05af4: v_cmpx_gt_i32_e32 s72, v7
    dd 0xbfa50014    ; 05af8: s_cbranch_execz 20
    dd 0xf4102280, 0xf80000a8    ; 05afc: s_load_b64 s[10:11], s[0:1], 0xa8 nv
    dd 0xbf88ff83    ; 05b04: s_wait_alu depctr_vm_vsrc(0)
    dd 0x30100c84    ; 05b08: v_lshlrev_b32_e32 v8, 4, v6
    dd 0x960cff4a, 0x00000280    ; 05b0c: s_mul_i32 s12, s74, 0x280
    dd 0x7e120280    ; 05b14: v_mov_b32_e32 v9, 0
    dd 0xbe8d0080    ; 05b18: s_mov_b32 s13, 0
    dd 0xbfc70000    ; 05b1c: s_wait_kmcnt 0x0
    dd 0xd6fa0006, 0x0029ff07, 0x00002800    ; 05b20: v_mad_nc_u64_u32 v[6:7], v7, 0x2800, s[10:11]
    dd 0xbf870091    ; 05b2c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x500c0c0c    ; 05b30: v_add_nc_u64_e32 v[6:7], s[12:13], v[6:7]
    dd 0x500c1106    ; 05b34: v_add_nc_u64_e32 v[6:7], v[6:7], v[8:9]
    dd 0xbfc60000    ; 05b38: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 05b3c: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x01000000, 0x00000006    ; 05b40: global_store_b128 v[6:7], v[2:5], off
    dd 0xbfc50000    ; 05b4c: s_wait_xcnt 0x0
    dd 0x8c7e047e    ; 05b50: s_or_b32 exec_lo, exec_lo, s4
    dd 0x7e5e0248    ; 05b54: v_mov_b32_e32 v47, s72
    dd 0x8c7e037e    ; 05b58: s_or_b32 exec_lo, exec_lo, s3
    dd 0xbfc90000    ; 05b5c: s_wait_storecnt_dscnt 0x0
    dd 0xbf068080    ; 05b60: s_cmp_eq_u32 0, 0
    dd 0xbe804fc1    ; 05b64: s_barrier_signal_isfirst -1
    dd 0xbf94ffff    ; 05b68: s_barrier_wait 0xffff
    dd 0xbfa10001    ; 05b6c: s_cbranch_scc0 1
    dd 0xbe804ec3    ; 05b70: s_barrier_signal -3
    dd 0xbf94fffd    ; 05b74: s_barrier_wait 0xfffd
    dd 0xee0ac07c, 0x00040000, 0x00000000    ; 05b78: global_inv scope:SCOPE_SE
    dd 0xbf850001    ; 05b84: s_clause 0x1
    dd 0xf4102280, 0xf8000078    ; 05b88: s_load_b64 s[10:11], s[0:1], 0x78 nv
    dd 0xf4102100, 0xf80000a8    ; 05b90: s_load_b64 s[4:5], s[0:1], 0xa8 nv
    dd 0x840c813a    ; 05b98: s_lshl_b32 s12, s58, 1
    dd 0x7e5a0280    ; 05b9c: v_mov_b32_e32 v45, 0
    dd 0xbe8d0080    ; 05ba0: s_mov_b32 s13, 0
    dd 0x36660083    ; 05ba4: v_and_b32_e32 v51, 3, v0
    dd 0x8b037e12    ; 05ba8: s_and_b32 s3, s18, exec_lo
    dd 0x305c0282    ; 05bac: v_lshlrev_b32_e32 v46, 2, v1
    dd 0x98038384    ; 05bb0: s_cselect_b32 s3, 4, 3
    dd 0x7e6202ff, 0x7fc00000    ; 05bb4: v_mov_b32_e32 v49, 0x7fc00000
    dd 0x8b067e23    ; 05bbc: s_and_b32 s6, s35, exec_lo
    dd 0x7e680280    ; 05bc0: v_mov_b32_e32 v52, 0
    dd 0x98038203    ; 05bc4: s_cselect_b32 s3, s3, 2
    dd 0x7e6a0280    ; 05bc8: v_mov_b32_e32 v53, 0
    dd 0x8b067e07    ; 05bcc: s_and_b32 s6, s7, exec_lo
    dd 0x7e6402ff, 0x7fc00000    ; 05bd0: v_mov_b32_e32 v50, 0x7fc00000
    dd 0x98038103    ; 05bd8: s_cselect_b32 s3, s3, 1
    dd 0x84068349    ; 05bdc: s_lshl_b32 s6, s73, 3
    dd 0x7c986603    ; 05be0: v_cmp_gt_u32_e32 vcc_lo, s3, v51
    dd 0xbf88ff83    ; 05be4: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd6580002, 0x04b89406    ; 05be8: v_or3_b32 v2, s6, s74, v46
    dd 0xbf0ac047    ; 05bf0: s_cmp_lt_u32 s71, 64
    dd 0xbfc70000    ; 05bf4: s_wait_kmcnt 0x0
    dd 0xa98a0c0a    ; 05bf8: s_add_nc_u64 s[10:11], s[10:11], s[12:13]
    dd 0x980c80c1    ; 05bfc: s_cselect_b32 s12, -1, 0
    dd 0x50009c0a    ; 05c00: v_add_nc_u64_e32 v[0:1], s[10:11], v[78:79]
    dd 0xcf250080, 0x6a33004b, 0x30000204    ; 05c04: v_dual_cndmask_b32 v4, 0, v51, vcc_lo :: v_dual_add_nc_u32 v48, s75, v2
    dd 0x8c034a4b    ; 05c10: s_or_b32 s3, s75, s74
    dd 0xbf870009    ; 05c14: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x81030603    ; 05c18: s_add_co_i32 s3, s3, s6
    dd 0xbf880f9f    ; 05c1c: s_wait_alu depctr_va_vdst(0)
    dd 0xee05c07c, 0x00000000, 0x00000000    ; 05c20: global_load_b128 v[0:3], v[0:1], off
    dd 0x7c825e03    ; 05c2c: v_cmp_lt_i32_e32 vcc_lo, s3, v47
    dd 0x4a080838    ; 05c30: v_add_nc_u32_e32 v4, s56, v4
    dd 0xd4410003, 0x02025f30    ; 05c34: v_cmp_lt_i32_e64 s3, v48, v47
    dd 0x8b0c6a0c    ; 05c3c: s_and_b32 s12, s12, vcc_lo
    dd 0xd6fb0028, 0x0011ff04, 0x00002800    ; 05c40: v_mad_nc_i64_i32 v[40:41], v4, 0x2800, s[4:5]
    dd 0xbf880f9f    ; 05c4c: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850003    ; 05c50: s_clause 0x3
    dd 0xee05c07c, 0x00000024, 0x00000028    ; 05c54: global_load_b128 v[36:39], v[40:41], off
    dd 0xee05c07c, 0x00000006, 0x00028028    ; 05c60: global_load_b128 v[6:9], v[40:41], off offset:640
    dd 0xee05c07c, 0x0000001e, 0x0002a028    ; 05c6c: global_load_b128 v[30:33], v[40:41], off offset:672
    dd 0xee05c07c, 0x0000001a, 0x00050028    ; 05c78: global_load_b128 v[26:29], v[40:41], off offset:1280
    dd 0xbfc00002    ; 05c84: s_wait_loadcnt 0x2
    dd 0xbf850003    ; 05c88: s_clause 0x3
    dd 0xee05c07c, 0x00000004, 0x00078028    ; 05c8c: global_load_b128 v[4:7], v[40:41], off offset:1920
    dd 0xee05c07c, 0x00000022, 0x0007a028    ; 05c98: global_load_b128 v[34:37], v[40:41], off offset:1952
    dd 0xee05007c, 0x00000036, 0x00001428    ; 05ca4: global_load_b32 v54, v[40:41], off offset:20
    dd 0xee05007c, 0x00000037, 0x00051428    ; 05cb0: global_load_b32 v55, v[40:41], off offset:1300
    dd 0xbfc50000    ; 05cbc: s_wait_xcnt 0x0
    dd 0xbe86200c    ; 05cc0: s_and_saveexec_b32 s6, s12
    dd 0xbfa50155    ; 05cc4: s_cbranch_execz 341
    dd 0xca1000ff, 0x32340080, 0x7fc00000    ; 05cc8: v_dual_mov_b32 v50, 0x7fc00000 :: v_dual_mov_b32 v53, 0
    dd 0x7e6202ff, 0x7fc00000    ; 05cd4: v_mov_b32_e32 v49, 0x7fc00000
    dd 0xbe8a2003    ; 05cdc: s_and_saveexec_b32 s10, s3
    dd 0xbfa5013c    ; 05ce0: s_cbranch_execz 316
    dd 0xbfc00003    ; 05ce4: s_wait_loadcnt 0x3
    dd 0xd6fa0004, 0x0011ff30, 0x00002800    ; 05ce8: v_mad_nc_u64_u32 v[4:5], v48, 0x2800, s[4:5]
    dd 0xbe8b00ff, 0x7fc00000    ; 05cf4: s_mov_b32 s11, 0x7fc00000
    dd 0xbf870099    ; 05cfc: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf208080, 0x0000000b, 0x3100002d    ; 05d00: v_dual_mov_b32 v45, 0 :: v_dual_mov_b32 v49, s11
    dd 0x50345904    ; 05d0c: v_add_nc_u64_e32 v[26:27], v[4:5], v[44:45]
    dd 0xbf880f9f    ; 05d10: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850005    ; 05d14: s_clause 0x5
    dd 0xee05007c, 0x0000003d, 0x0000601a    ; 05d18: global_load_b32 v61, v[26:27], off offset:96
    dd 0xee05007c, 0x0000003a, 0x0000c01a    ; 05d24: global_load_b32 v58, v[26:27], off offset:192
    dd 0xee05007c, 0x0000003f, 0x0001201a    ; 05d30: global_load_b32 v63, v[26:27], off offset:288
    dd 0xee05007c, 0x0000003b, 0x0001801a    ; 05d3c: global_load_b32 v59, v[26:27], off offset:384
    dd 0xee05007c, 0x00000034, 0x0001e01a    ; 05d48: global_load_b32 v52, v[26:27], off offset:480
    dd 0xee05007c, 0x0000002a, 0x0002401a    ; 05d54: global_load_b32 v42, v[26:27], off offset:576
    dd 0xbf88ff9b    ; 05d60: s_wait_alu depctr_vm_vsrc(6)
    dd 0xbf850011    ; 05d64: s_clause 0x11
    dd 0xee05007c, 0x00000028, 0x0002e01a    ; 05d68: global_load_b32 v40, v[26:27], off offset:736
    dd 0xee05007c, 0x00000029, 0x0003401a    ; 05d74: global_load_b32 v41, v[26:27], off offset:832
    dd 0xee05007c, 0x00000041, 0x0003a01a    ; 05d80: global_load_b32 v65, v[26:27], off offset:928
    dd 0xee05007c, 0x0000003e, 0x0004001a    ; 05d8c: global_load_b32 v62, v[26:27], off offset:1024
    dd 0xee05007c, 0x0000003c, 0x0004601a    ; 05d98: global_load_b32 v60, v[26:27], off offset:1120
    dd 0xee05007c, 0x00000039, 0x0004c01a    ; 05da4: global_load_b32 v57, v[26:27], off offset:1216
    dd 0xee05007c, 0x0000002d, 0x0005601a    ; 05db0: global_load_b32 v45, v[26:27], off offset:1376
    dd 0xee05007c, 0x00000032, 0x0005c01a    ; 05dbc: global_load_b32 v50, v[26:27], off offset:1472
    dd 0xee05007c, 0x00000046, 0x0006201a    ; 05dc8: global_load_b32 v70, v[26:27], off offset:1568
    dd 0xee05007c, 0x00000044, 0x0006801a    ; 05dd4: global_load_b32 v68, v[26:27], off offset:1664
    dd 0xee05007c, 0x00000042, 0x0006e01a    ; 05de0: global_load_b32 v66, v[26:27], off offset:1760
    dd 0xee05007c, 0x00000040, 0x0007401a    ; 05dec: global_load_b32 v64, v[26:27], off offset:1856
    dd 0xee05007c, 0x00000035, 0x0007e01a    ; 05df8: global_load_b32 v53, v[26:27], off offset:2016
    dd 0xee05007c, 0x00000038, 0x0008401a    ; 05e04: global_load_b32 v56, v[26:27], off offset:2112
    dd 0xee05007c, 0x00000048, 0x0008a01a    ; 05e10: global_load_b32 v72, v[26:27], off offset:2208
    dd 0xee05007c, 0x00000047, 0x0009001a    ; 05e1c: global_load_b32 v71, v[26:27], off offset:2304
    dd 0xee05007c, 0x00000045, 0x0009601a    ; 05e28: global_load_b32 v69, v[26:27], off offset:2400
    dd 0xee05007c, 0x00000043, 0x0009c01a    ; 05e34: global_load_b32 v67, v[26:27], off offset:2496
    dd 0xbfc50000    ; 05e40: s_wait_xcnt 0x0
    dd 0xbe8b2002    ; 05e44: s_and_saveexec_b32 s11, s2
    dd 0xbfa5007c    ; 05e48: s_cbranch_execz 124
    dd 0xbf850016    ; 05e4c: s_clause 0x16
    dd 0xee05007c, 0x00000031, 0x0000401a    ; 05e50: global_load_b32 v49, v[26:27], off offset:64
    dd 0xee05007c, 0x00000049, 0x0000a01a    ; 05e5c: global_load_b32 v73, v[26:27], off offset:160
    dd 0xee05007c, 0x0000004a, 0x0001001a    ; 05e68: global_load_b32 v74, v[26:27], off offset:256
    dd 0xee05007c, 0x0000004b, 0x0001601a    ; 05e74: global_load_b32 v75, v[26:27], off offset:352
    dd 0xee05007c, 0x0000004c, 0x0001c01a    ; 05e80: global_load_b32 v76, v[26:27], off offset:448
    dd 0xee05007c, 0x0000004d, 0x0002201a    ; 05e8c: global_load_b32 v77, v[26:27], off offset:544
    dd 0xee05007c, 0x00000050, 0x0002c01a    ; 05e98: global_load_b32 v80, v[26:27], off offset:704
    dd 0xee05007c, 0x00000051, 0x0003201a    ; 05ea4: global_load_b32 v81, v[26:27], off offset:800
    dd 0xee05007c, 0x00000052, 0x0003801a    ; 05eb0: global_load_b32 v82, v[26:27], off offset:896
    dd 0xee05007c, 0x00000053, 0x0003e01a    ; 05ebc: global_load_b32 v83, v[26:27], off offset:992
    dd 0xee05007c, 0x00000054, 0x0004401a    ; 05ec8: global_load_b32 v84, v[26:27], off offset:1088
    dd 0xee05007c, 0x00000055, 0x0004a01a    ; 05ed4: global_load_b32 v85, v[26:27], off offset:1184
    dd 0xee05007c, 0x00000056, 0x0005401a    ; 05ee0: global_load_b32 v86, v[26:27], off offset:1344
    dd 0xee05007c, 0x00000057, 0x0005a01a    ; 05eec: global_load_b32 v87, v[26:27], off offset:1440
    dd 0xee05007c, 0x00000058, 0x0006001a    ; 05ef8: global_load_b32 v88, v[26:27], off offset:1536
    dd 0xee05007c, 0x00000059, 0x0006601a    ; 05f04: global_load_b32 v89, v[26:27], off offset:1632
    dd 0xee05007c, 0x0000005a, 0x0006c01a    ; 05f10: global_load_b32 v90, v[26:27], off offset:1728
    dd 0xee05007c, 0x0000005b, 0x0007201a    ; 05f1c: global_load_b32 v91, v[26:27], off offset:1824
    dd 0xee05007c, 0x0000005c, 0x0007c01a    ; 05f28: global_load_b32 v92, v[26:27], off offset:1984
    dd 0xee05007c, 0x0000005d, 0x0008201a    ; 05f34: global_load_b32 v93, v[26:27], off offset:2080
    dd 0xee05007c, 0x0000005e, 0x0008801a    ; 05f40: global_load_b32 v94, v[26:27], off offset:2176
    dd 0xee05007c, 0x0000005f, 0x0008e01a    ; 05f4c: global_load_b32 v95, v[26:27], off offset:2272
    dd 0xee05007c, 0x00000060, 0x0009401a    ; 05f58: global_load_b32 v96, v[26:27], off offset:2368
    dd 0xbf88ff83    ; 05f64: s_wait_alu depctr_vm_vsrc(0)
    dd 0xee05007c, 0x0000001a, 0x0009a01a    ; 05f68: global_load_b32 v26, v[26:27], off offset:2464
    dd 0xbfc00015    ; 05f74: s_wait_loadcnt 0x15
    dd 0xbfc50000    ; 05f78: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 05f7c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf104080, 0x00310080, 0x31004a1b    ; 05f80: v_dual_add_f32 v27, 0, v49 :: v_dual_add_f32 v49, 0, v74
    dd 0xbfc0000f    ; 05f8c: s_wait_loadcnt 0xf
    dd 0xbf8700a1    ; 05f90: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xcf10411b, 0x00490131, 0x3100521b    ; 05f94: v_dual_add_f32 v27, v27, v73 :: v_dual_add_f32 v49, v49, v82
    dd 0xbfc00009    ; 05fa0: s_wait_loadcnt 0x9
    dd 0xcf10414b, 0x00310080, 0x49005831    ; 05fa4: v_dual_add_f32 v49, v75, v49 :: v_dual_add_f32 v73, 0, v88
    dd 0xbfc00003    ; 05fb0: s_wait_loadcnt 0x3
    dd 0xbf870091    ; 05fb4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf104153, 0x00310149, 0x49005e31    ; 05fb8: v_dual_add_f32 v49, v83, v49 :: v_dual_add_f32 v73, v73, v94
    dd 0x0662634c    ; 05fc4: v_add_f32_e32 v49, v76, v49
    dd 0xbf870112    ; 05fc8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x06929359    ; 05fcc: v_add_f32_e32 v73, v89, v73
    dd 0x06626354    ; 05fd0: v_add_f32_e32 v49, v84, v49
    dd 0xbfc00002    ; 05fd4: s_wait_loadcnt 0x2
    dd 0xbf870112    ; 05fd8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x0692935f    ; 05fdc: v_add_f32_e32 v73, v95, v73
    dd 0x0662634d    ; 05fe0: v_add_f32_e32 v49, v77, v49
    dd 0xbf870112    ; 05fe4: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x0692935a    ; 05fe8: v_add_f32_e32 v73, v90, v73
    dd 0x06626355    ; 05fec: v_add_f32_e32 v49, v85, v49
    dd 0xbfc00001    ; 05ff0: s_wait_loadcnt 0x1
    dd 0xbf870112    ; 05ff4: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x06929360    ; 05ff8: v_add_f32_e32 v73, v96, v73
    dd 0x0636631b    ; 05ffc: v_add_f32_e32 v27, v27, v49
    dd 0xbf8700a1    ; 06000: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xcf10415b, 0x00490150, 0x1b001b31    ; 06004: v_dual_add_f32 v49, v91, v73 :: v_dual_add_f32 v27, v80, v27
    dd 0xbfc00000    ; 06010: s_wait_loadcnt 0x0
    dd 0xc908631a, 0x1a1a3751    ; 06014: v_dual_add_f32 v26, v26, v49 :: v_dual_add_f32 v27, v81, v27
    dd 0xbf870091    ; 0601c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06363756    ; 06020: v_add_f32_e32 v27, v86, v27
    dd 0x06363757    ; 06024: v_add_f32_e32 v27, v87, v27
    dd 0xbf870091    ; 06028: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x0634351b    ; 0602c: v_add_f32_e32 v26, v27, v26
    dd 0x0634355c    ; 06030: v_add_f32_e32 v26, v92, v26
    dd 0xbf870001    ; 06034: s_delay_alu instid0(VALU_DEP_1)
    dd 0x0662355d    ; 06038: v_add_f32_e32 v49, v93, v26
    dd 0x8c7e0b7e    ; 0603c: s_or_b32 exec_lo, exec_lo, s11
    dd 0xbf880f83    ; 06040: s_wait_alu depctr_va_vdst(0) depctr_vm_vsrc(0)
    dd 0xbf850002    ; 06044: s_clause 0x2
    dd 0xee05007c, 0x0000001a, 0x00001004    ; 06048: global_load_b32 v26, v[4:5], off offset:16
    dd 0xee05c07c, 0x0000004a, 0x00000004    ; 06054: global_load_b128 v[74:77], v[4:5], off
    dd 0xee05c07c, 0x00000050, 0x00028004    ; 06060: global_load_b128 v[80:83], v[4:5], off offset:640
    dd 0xbfc00000    ; 0606c: s_wait_loadcnt 0x0
    dd 0xbf850002    ; 06070: s_clause 0x2
    dd 0xee05c07c, 0x00000052, 0x00029004    ; 06074: global_load_b128 v[82:85], v[4:5], off offset:656
    dd 0xee05007c, 0x0000001b, 0x00051004    ; 06080: global_load_b32 v27, v[4:5], off offset:1296
    dd 0xee05c07c, 0x00000056, 0x00050004    ; 0608c: global_load_b128 v[86:89], v[4:5], off offset:1280
    dd 0xbfc00000    ; 06098: s_wait_loadcnt 0x0
    dd 0xee05c07c, 0x00000058, 0x00078004    ; 0609c: global_load_b128 v[88:91], v[4:5], off offset:1920
    dd 0xbfc00000    ; 060a8: s_wait_loadcnt 0x0
    dd 0xee05c07c, 0x0000005a, 0x00079004    ; 060ac: global_load_b128 v[90:93], v[4:5], off offset:1936
    dd 0xbfc50000    ; 060b8: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 060bc: s_wait_alu depctr_vm_vsrc(0)
    dd 0xc9087e80, 0x04047a80    ; 060c0: v_dual_add_f32 v4, 0, v63 :: v_dual_add_f32 v5, 0, v61
    dd 0xbf870111    ; 060c8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xc9088c80, 0x3d048304    ; 060cc: v_dual_add_f32 v61, 0, v70 :: v_dual_add_f32 v4, v4, v65
    dd 0x060a7505    ; 060d4: v_add_f32_e32 v5, v5, v58
    dd 0xbf870092    ; 060d8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x0674913d    ; 060dc: v_add_f32_e32 v58, v61, v72
    dd 0xcf10413b, 0x00040144, 0x3a003a04    ; 060e0: v_dual_add_f32 v4, v59, v4 :: v_dual_add_f32 v58, v68, v58
    dd 0xbf870091    ; 060ec: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf10413e, 0x00040147, 0x3a003a04    ; 060f0: v_dual_add_f32 v4, v62, v4 :: v_dual_add_f32 v58, v71, v58
    dd 0xcf104134, 0x00040142, 0x34003a04    ; 060fc: v_dual_add_f32 v4, v52, v4 :: v_dual_add_f32 v52, v66, v58
    dd 0xbf870111    ; 06108: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x0608093c    ; 0610c: v_add_f32_e32 v4, v60, v4
    dd 0x06686945    ; 06110: v_add_f32_e32 v52, v69, v52
    dd 0xbf870112    ; 06114: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x0608092a    ; 06118: v_add_f32_e32 v4, v42, v4
    dd 0x06546940    ; 0611c: v_add_f32_e32 v42, v64, v52
    dd 0xbf870091    ; 06120: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf104139, 0x00040143, 0x2a002a04    ; 06124: v_dual_add_f32 v4, v57, v4 :: v_dual_add_f32 v42, v67, v42
    dd 0x06080905    ; 06130: v_add_f32_e32 v4, v5, v4
    dd 0xbf870091    ; 06134: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06080928    ; 06138: v_add_f32_e32 v4, v40, v4
    dd 0x06080929    ; 0613c: v_add_f32_e32 v4, v41, v4
    dd 0xbf870091    ; 06140: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x0608092d    ; 06144: v_add_f32_e32 v4, v45, v4
    dd 0x06080932    ; 06148: v_add_f32_e32 v4, v50, v4
    dd 0xbf870091    ; 0614c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06085504    ; 06150: v_add_f32_e32 v4, v4, v42
    dd 0x06080935    ; 06154: v_add_f32_e32 v4, v53, v4
    dd 0xbf870091    ; 06158: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf104138, 0x00040080, 0x04004a32    ; 0615c: v_dual_add_f32 v50, v56, v4 :: v_dual_add_f32 v4, 0, v74
    dd 0xc908a51a, 0x0504094b    ; 06168: v_dual_add_f32 v5, v26, v82 :: v_dual_add_f32 v4, v75, v4
    dd 0xbfc00000    ; 06170: s_wait_loadcnt 0x0
    dd 0x0634b51b    ; 06174: v_add_f32_e32 v26, v27, v90
    dd 0xbf870092    ; 06178: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x060a0b53    ; 0617c: v_add_f32_e32 v5, v83, v5
    dd 0xc908355b, 0x1a040b54    ; 06180: v_dual_add_f32 v26, v91, v26 :: v_dual_add_f32 v5, v84, v5
    dd 0xbf870091    ; 06188: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xc908355c, 0x1a040b55    ; 0618c: v_dual_add_f32 v26, v92, v26 :: v_dual_add_f32 v5, v85, v5
    dd 0xcf10415d, 0x001a0104, 0x0400051a    ; 06194: v_dual_add_f32 v26, v93, v26 :: v_dual_add_f32 v4, v4, v5
    dd 0xbf870091    ; 061a0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06080950    ; 061a4: v_add_f32_e32 v4, v80, v4
    dd 0x06080951    ; 061a8: v_add_f32_e32 v4, v81, v4
    dd 0xbf870091    ; 061ac: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06080956    ; 061b0: v_add_f32_e32 v4, v86, v4
    dd 0x06080957    ; 061b4: v_add_f32_e32 v4, v87, v4
    dd 0xbf870091    ; 061b8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x0608091a    ; 061bc: v_add_f32_e32 v4, v26, v4
    dd 0x06080958    ; 061c0: v_add_f32_e32 v4, v88, v4
    dd 0xbf870091    ; 061c4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06080959    ; 061c8: v_add_f32_e32 v4, v89, v4
    dd 0x106a08ff, 0x384ccccd    ; 061cc: v_mul_f32_e32 v53, 0x384ccccd, v4
    dd 0x8c7e0a7e    ; 061d4: s_or_b32 exec_lo, exec_lo, s10
    dd 0xf4104500, 0xf8000068    ; 061d8: s_load_b128 s[20:23], s[0:1], 0x68 nv
    dd 0xbfc00003    ; 061e0: s_wait_loadcnt 0x3
    dd 0x7e080280    ; 061e4: v_mov_b32_e32 v4, 0
    dd 0xbfc70000    ; 061e8: s_wait_kmcnt 0x0
    dd 0xbf88ef9f    ; 061ec: s_wait_alu depctr_va_vdst(14)
    dd 0xbf850001    ; 061f0: s_clause 0x1
    dd 0xee050014, 0x00010034, 0x0000202b    ; 061f4: global_load_b32 v52, v43, s[20:21] offset:32 scale_offset
    dd 0xee050014, 0x0001002d, 0x0000002b    ; 06200: global_load_b32 v45, v43, s[20:21] scale_offset
    dd 0xbf880f8b    ; 0620c: s_wait_alu depctr_va_vdst(0) depctr_vm_vsrc(2)
    dd 0xee058016, 0x00000028, 0x00000004    ; 06210: global_load_b96 v[40:42], v4, s[22:23]
    dd 0xbfc50000    ; 0621c: s_wait_xcnt 0x0
    dd 0x8c7e067e    ; 06220: s_or_b32 exec_lo, exec_lo, s6
    dd 0xbfc00000    ; 06224: s_wait_loadcnt 0x0
    dd 0xbf068080    ; 06228: s_cmp_eq_u32 0, 0
    dd 0xbe804fc1    ; 0622c: s_barrier_signal_isfirst -1
    dd 0xbf94ffff    ; 06230: s_barrier_wait 0xffff
    dd 0xbfa10001    ; 06234: s_cbranch_scc0 1
    dd 0xbe804ec3    ; 06238: s_barrier_signal -3
    dd 0xbf94fffd    ; 0623c: s_barrier_wait 0xfffd
    dd 0xbfc00003    ; 06240: s_wait_loadcnt 0x3
    dd 0xbf88ff83    ; 06244: s_wait_alu depctr_vm_vsrc(0)
    dd 0x06084c80    ; 06248: v_add_f32_e32 v4, 0, v38
    dd 0xbfc00001    ; 0624c: s_wait_loadcnt 0x1
    dd 0x060a3d36    ; 06250: v_add_f32_e32 v5, v54, v30
    dd 0xbfc00000    ; 06254: s_wait_loadcnt 0x0
    dd 0x06764537    ; 06258: v_add_f32_e32 v59, v55, v34
    dd 0xca220080, 0x1b1b0483    ; 0625c: v_dual_mov_b32 v27, 0 :: v_dual_lshlrev_b32 v26, 3, v130
    dd 0xbe8600ff, 0xffff0000    ; 06264: s_mov_b32 s6, 0xffff0000
    dd 0xbf8704a9    ; 0626c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x00000006, 0x2240001e    ; 06270: v_dual_lshlrev_b32 v30, 16, v0 :: v_dual_bitop2_b32 v34, s6, v0 bitop3:0x40
    dd 0xbe8600ff, 0xffff0000    ; 0627c: s_mov_b32 s6, 0xffff0000
    dd 0xcf452090, 0x00010006, 0x36400126    ; 06284: v_dual_lshlrev_b32 v38, 16, v1 :: v_dual_bitop2_b32 v54, s6, v1 bitop3:0x40
    dd 0xbe8600ff, 0xffff0000    ; 06290: s_mov_b32 s6, 0xffff0000
    dd 0xbf8704a9    ; 06298: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x00020006, 0x38400237    ; 0629c: v_dual_lshlrev_b32 v55, 16, v2 :: v_dual_bitop2_b32 v56, s6, v2 bitop3:0x40
    dd 0xbe8600ff, 0xffff0000    ; 062a8: s_mov_b32 s6, 0xffff0000
    dd 0xcf452090, 0x00030006, 0x3a400339    ; 062b0: v_dual_lshlrev_b32 v57, 16, v3 :: v_dual_bitop2_b32 v58, s6, v3 bitop3:0x40
    dd 0x06080927    ; 062bc: v_add_f32_e32 v4, v39, v4
    dd 0x060a0b1f    ; 062c0: v_add_f32_e32 v5, v31, v5
    dd 0x063e7723    ; 062c4: v_add_f32_e32 v31, v35, v59
    dd 0xbf850001    ; 062c8: s_clause 0x1
    dd 0xf4102380, 0xf8000098    ; 062cc: s_load_b64 s[14:15], s[0:1], 0x98 nv
    dd 0xf4100340, 0xf80000c0    ; 062d4: s_load_b32 s13, s[0:1], 0xc0 nv
    dd 0x060a0b20    ; 062dc: v_add_f32_e32 v5, v32, v5
    dd 0x063e3f24    ; 062e0: v_add_f32_e32 v31, v36, v31
    dd 0xa98a2e04    ; 062e4: s_add_nc_u64 s[10:11], s[4:5], s[46:47]
    dd 0x8b047e3f    ; 062e8: s_and_b32 s4, s63, exec_lo
    dd 0xbf870092    ; 062ec: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x060a0b21    ; 062f0: v_add_f32_e32 v5, v33, v5
    dd 0xc9083f25, 0x1f040b04    ; 062f4: v_dual_add_f32 v31, v37, v31 :: v_dual_add_f32 v4, v4, v5
    dd 0xbf8704b1    ; 062fc: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0x06100908    ; 06300: v_add_f32_e32 v8, v8, v4
    dd 0xbfc70000    ; 06304: s_wait_kmcnt 0x0
    dd 0xa9843a0e    ; 06308: s_add_nc_u64 s[4:5], s[14:15], s[58:59]
    dd 0x50083404    ; 0630c: v_add_nc_u64_e32 v[4:5], s[4:5], v[26:27]
    dd 0xbf870092    ; 06310: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06101109    ; 06314: v_add_f32_e32 v8, v9, v8
    dd 0x0610111c    ; 06318: v_add_f32_e32 v8, v28, v8
    dd 0xbf870091    ; 0631c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x0610111d    ; 06320: v_add_f32_e32 v8, v29, v8
    dd 0x0610111f    ; 06324: v_add_f32_e32 v8, v31, v8
    dd 0xbf870091    ; 06328: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x060c1106    ; 0632c: v_add_f32_e32 v6, v6, v8
    dd 0x060c0d07    ; 06330: v_add_f32_e32 v6, v7, v6
    dd 0xbf870091    ; 06334: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x100c0cff, 0x394ccccd    ; 06338: v_mul_f32_e32 v6, 0x394ccccd, v6
    dd 0x060c0c0d    ; 06340: v_add_f32_e32 v6, s13, v6
    dd 0xbf8700a1    ; 06344: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x7c280cff, 0x0f800000    ; 06348: v_cmp_gt_f32_e32 vcc_lo, 0xf800000, v6
    dd 0x100e0cff, 0x4f800000    ; 06350: v_mul_f32_e32 v7, 0x4f800000, v6
    dd 0x020c0f06    ; 06358: v_cndmask_b32_e32 v6, v6, v7, vcc_lo
    dd 0xbf8702a1    ; 0635c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(TRANS32_DEP_1)
    dd 0x7e0e6706    ; 06360: v_sqrt_f32_e32 v7, v6
    dd 0xd47e0004, 0x0201ff06, 0x00000260    ; 06364: v_cmp_class_f32_e64 s4, v6, 0x260
    dd 0xcf4100c1, 0x00070081, 0x09000708    ; 06370: v_dual_add_nc_u32 v8, -1, v7 :: v_dual_add_nc_u32 v9, 1, v7
    dd 0xbf870091    ; 0637c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf4d3108, 0x06071309, 0x1c06071a    ; 06380: v_dual_fma_f32 v26, -v8, v7, v6 :: v_dual_fma_f32 v28, -v9, v7, v6
    dd 0xd4160005, 0x02023480    ; 0638c: v_cmp_ge_f32_e64 s5, 0, v26
    dd 0xbf870112    ; 06394: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd4110006, 0x02023880    ; 06398: v_cmp_lt_f32_e64 s6, 0, v28
    dd 0xd5010007, 0x00161107    ; 063a0: v_cndmask_b32_e64 v7, v7, v8, s5
    dd 0xbf870091    ; 063a8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010007, 0x001a1307    ; 063ac: v_cndmask_b32_e64 v7, v7, v9, s6
    dd 0x10100eff, 0x37800000    ; 063b4: v_mul_f32_e32 v8, 0x37800000, v7
    dd 0xbf870091    ; 063bc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x020e1107    ; 063c0: v_cndmask_b32_e32 v7, v7, v8, vcc_lo
    dd 0xd5010006, 0x00120d07    ; 063c4: v_cndmask_b32_e64 v6, v7, v6, s4
    dd 0xbf870121    ; 063cc: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xd6fc7c07, 0x03ca0d06    ; 063d0: v_div_scale_f32 v7, null, v6, v6, 1.0
    dd 0xd6fc6a08, 0x03ca0cf2    ; 063d8: v_div_scale_f32 v8, vcc_lo, 1.0, v6, 1.0
    dd 0x7e125507    ; 063e0: v_rcp_f32_e32 v9, v7
    dd 0x7e000000    ; 063e4: v_nop
    dd 0xbf870095    ; 063e8: s_delay_alu instid0(TRANS32_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd613001a, 0x23ca1307    ; 063ec: v_fma_f32 v26, -v7, v9, 1.0
    dd 0x5612131a    ; 063f4: v_fmac_f32_e32 v9, v26, v9
    dd 0xbf870091    ; 063f8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x10341308    ; 063fc: v_mul_f32_e32 v26, v8, v9
    dd 0xd613001c, 0x24223507    ; 06400: v_fma_f32 v28, -v7, v26, v8
    dd 0xbf870091    ; 06408: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x5634131c    ; 0640c: v_fmac_f32_e32 v26, v28, v9
    dd 0xd6130007, 0x24223507    ; 06410: v_fma_f32 v7, -v7, v26, v8
    dd 0xbf870091    ; 06418: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6370007, 0x046a1307    ; 0641c: v_div_fmas_f32 v7, v7, v9, v26
    dd 0xd6270006, 0x03ca0d07    ; 06424: v_div_fixup_f32 v6, v7, v6, 1.0
    dd 0xbf870241    ; 0642c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_4)
    dd 0x7e3402fa, 0xff000006    ; 06430: v_mov_b32_dpp v26, v6 quad_perm:[0,0,0,0] row_mask:0xf bank_mask:0xf
    dd 0x7e1002fa, 0xff005506    ; 06438: v_mov_b32_dpp v8, v6 quad_perm:[1,1,1,1] row_mask:0xf bank_mask:0xf
    dd 0x7e1202fa, 0xff00aa06    ; 06440: v_mov_b32_dpp v9, v6 quad_perm:[2,2,2,2] row_mask:0xf bank_mask:0xf
    dd 0x7e0e02fa, 0xff00ff06    ; 06448: v_mov_b32_dpp v7, v6 quad_perm:[3,3,3,3] row_mask:0xf bank_mask:0xf
    dd 0xcc3d0006, 0x8a02350a    ; 06450: v_fma_mix_f32_bf16 v6, v10, v26, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d080a, 0x8a02350a    ; 06458: v_fma_mix_f32_bf16 v10, v10, v26, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d001c, 0x8a02350b    ; 06460: v_fma_mix_f32_bf16 v28, v11, v26, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d080b, 0x8a02350b    ; 06468: v_fma_mix_f32_bf16 v11, v11, v26, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d001d, 0x8a02350c    ; 06470: v_fma_mix_f32_bf16 v29, v12, v26, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d080c, 0x8a02350c    ; 06478: v_fma_mix_f32_bf16 v12, v12, v26, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d001f, 0x8a02350d    ; 06480: v_fma_mix_f32_bf16 v31, v13, v26, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d080d, 0x8a02350d    ; 06488: v_fma_mix_f32_bf16 v13, v13, v26, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d0006, 0x8a020d00    ; 06490: v_fma_mix_f32_bf16 v6, v0, v6, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d0800, 0x8a021500    ; 06498: v_fma_mix_f32_bf16 v0, v0, v10, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d000a, 0x8a023901    ; 064a0: v_fma_mix_f32_bf16 v10, v1, v28, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d0801, 0x8a021701    ; 064a8: v_fma_mix_f32_bf16 v1, v1, v11, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d000b, 0x8a023b02    ; 064b0: v_fma_mix_f32_bf16 v11, v2, v29, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d0802, 0x8a021902    ; 064b8: v_fma_mix_f32_bf16 v2, v2, v12, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d000c, 0x8a023f03    ; 064c0: v_fma_mix_f32_bf16 v12, v3, v31, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d0803, 0x8a021b03    ; 064c8: v_fma_mix_f32_bf16 v3, v3, v13, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xd76d0000, 0x02020106    ; 064d0: v_cvt_pk_bf16_f32 v0, v6, v0
    dd 0xd76d0001, 0x0202030a    ; 064d8: v_cvt_pk_bf16_f32 v1, v10, v1
    dd 0xd76d0002, 0x0202050b    ; 064e0: v_cvt_pk_bf16_f32 v2, v11, v2
    dd 0xbf8704a4    ; 064e8: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xd76d0003, 0x0202070c    ; 064ec: v_cvt_pk_bf16_f32 v3, v12, v3
    dd 0xbe8400ff, 0xffff0000    ; 064f4: s_mov_b32 s4, 0xffff0000
    dd 0xcf452090, 0x00000004, 0x0b40000a    ; 064fc: v_dual_lshlrev_b32 v10, 16, v0 :: v_dual_bitop2_b32 v11, s4, v0 bitop3:0x40
    dd 0xbe8400ff, 0xffff0000    ; 06508: s_mov_b32 s4, 0xffff0000
    dd 0xbf8704a9    ; 06510: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x00010004, 0x0d40010c    ; 06514: v_dual_lshlrev_b32 v12, 16, v1 :: v_dual_bitop2_b32 v13, s4, v1 bitop3:0x40
    dd 0xbe8400ff, 0xffff0000    ; 06520: s_mov_b32 s4, 0xffff0000
    dd 0xcf452090, 0x00020004, 0x1c40021a    ; 06528: v_dual_lshlrev_b32 v26, 16, v2 :: v_dual_bitop2_b32 v28, s4, v2 bitop3:0x40
    dd 0xbe8400ff, 0xffff0000    ; 06534: s_mov_b32 s4, 0xffff0000
    dd 0xbf8700a9    ; 0653c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xcf452090, 0x00030004, 0x1d40031f    ; 06540: v_dual_lshlrev_b32 v31, 16, v3 :: v_dual_bitop2_b32 v29, s4, v3 bitop3:0x40
    dd 0xd62a0306, 0x0202170a    ; 0654c: v_max3_num_f32 v6, |v10|, |v11|, 0
    dd 0xd62a0606, 0x04361906    ; 06554: v_max3_num_f32 v6, v6, |v12|, |v13|
    dd 0xbf870091    ; 0655c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd62a0606, 0x04723506    ; 06560: v_max3_num_f32 v6, v6, |v26|, |v28|
    dd 0xd62a0606, 0x04763f06    ; 06568: v_max3_num_f32 v6, v6, |v31|, |v29|
    dd 0xbf8700c1    ; 06570: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_1)
    dd 0x7e4002fa, 0xff000006    ; 06574: v_mov_b32_dpp v32, v6 quad_perm:[0,0,0,0] row_mask:0xf bank_mask:0xf
    dd 0x7e4202fa, 0xff005506    ; 0657c: v_mov_b32_dpp v33, v6 quad_perm:[1,1,1,1] row_mask:0xf bank_mask:0xf
    dd 0x7e4602fa, 0xff00aa06    ; 06584: v_mov_b32_dpp v35, v6 quad_perm:[2,2,2,2] row_mask:0xf bank_mask:0xf
    dd 0x7e0c02fa, 0xff00ff06    ; 0658c: v_mov_b32_dpp v6, v6 quad_perm:[3,3,3,3] row_mask:0xf bank_mask:0xf
    dd 0xcf28a120, 0x00210123, 0x06000620    ; 06594: v_dual_max_num_f32 v32, v32, v33 :: v_dual_max_num_f32 v6, v35, v6
    dd 0xbf870091    ; 065a0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd62a0006, 0x03fe0d20, 0x38d1b717    ; 065a4: v_max3_num_f32 v6, v32, v6, 0x38d1b717
    dd 0x100c0cff, 0x3b124925    ; 065b0: v_mul_f32_e32 v6, 0x3b124925, v6
    dd 0xbf870001    ; 065b8: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4a0c0cff, 0x007fffff    ; 065bc: v_add_nc_u32_e32 v6, 0x7fffff, v6
    dd 0xbfa10052    ; 065c4: s_cbranch_scc0 82
    dd 0xd6fb0020, 0x0411fe38, 0x00001400    ; 065c8: v_mad_nc_i64_i32 v[32:33], s56, 0x1400, v[4:5]
    dd 0xbf8701b2    ; 065d4: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(VALU_DEP_3)
    dd 0x36460cff, 0xff800000    ; 065d8: v_and_b32_e32 v35, 0xff800000, v6
    dd 0x7f78399b    ; 065e0: v_mov_b16_e32 v60.h, v27.h
    dd 0x364e36ff, 0xffff0000    ; 065e4: v_and_b32_e32 v39, 0xffff0000, v27
    dd 0x4c4646ff, 0x7f000000    ; 065ec: v_sub_nc_u32_e32 v35, 0x7f000000, v35
    dd 0xbf8700a2    ; 065f4: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x7e363927    ; 065f8: v_mov_b16_e32 v27.l, v39.l
    dd 0xbe8600ff, 0xc3e00000    ; 065fc: s_mov_b32 s6, 0xc3e00000
    dd 0xd644003b, 0x03fe4f1b, 0x07060100    ; 06604: v_perm_b32 v59, v27, v39, 0x7060100
    dd 0xa9842c0a    ; 06610: s_add_nc_u64 s[4:5], s[10:11], s[44:45]
    dd 0x103e471f    ; 06614: v_mul_f32_e32 v31, v31, v35
    dd 0x50489c04    ; 06618: v_add_nc_u64_e32 v[36:37], s[4:5], v[78:79]
    dd 0xc8c6471d, 0x1d1a471a    ; 0661c: v_dual_mul_f32 v29, v29, v35 :: v_dual_mul_f32 v26, v26, v35
    dd 0x1038471c    ; 06624: v_mul_f32_e32 v28, v28, v35
    dd 0xc8c6470c, 0x0c0c470d    ; 06628: v_dual_mul_f32 v12, v12, v35 :: v_dual_mul_f32 v13, v13, v35
    dd 0xbf880f9f    ; 06630: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x00000000, 0x00000024    ; 06634: global_store_b128 v[36:37], v[0:3], off
    dd 0xbfc50000    ; 06640: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 06644: s_wait_alu depctr_vm_vsrc(0)
    dd 0xc8c6470a, 0x0000470b    ; 06648: v_dual_mul_f32 v0, v10, v35 :: v_dual_mul_f32 v1, v11, v35
    dd 0xd6310002, 0x03fc0d1f, 0x43e00000    ; 06650: v_med3_num_f32 v2, v31, s6, 0x43e00000
    dd 0xd6310003, 0x03fc0d1d, 0x43e00000    ; 0665c: v_med3_num_f32 v3, v29, s6, 0x43e00000
    dd 0xd631000a, 0x03fc0d1a, 0x43e00000    ; 06668: v_med3_num_f32 v10, v26, s6, 0x43e00000
    dd 0xd631000b, 0x03fc0d1c, 0x43e00000    ; 06674: v_med3_num_f32 v11, v28, s6, 0x43e00000
    dd 0xd631000c, 0x03fc0d0c, 0x43e00000    ; 06680: v_med3_num_f32 v12, v12, s6, 0x43e00000
    dd 0xd631000d, 0x03fc0d0d, 0x43e00000    ; 0668c: v_med3_num_f32 v13, v13, s6, 0x43e00000
    dd 0xd6310000, 0x03fc0d00, 0x43e00000    ; 06698: v_med3_num_f32 v0, v0, s6, 0x43e00000
    dd 0xd6310001, 0x03fc0d01, 0x43e00000    ; 066a4: v_med3_num_f32 v1, v1, s6, 0x43e00000
    dd 0xd769001b, 0x02020702    ; 066b0: v_cvt_pk_fp8_f32 v27.l, v2, v3
    dd 0xd769003b, 0x0202170a    ; 066b8: v_cvt_pk_fp8_f32 v59.l, v10, v11
    dd 0x7e783927    ; 066c0: v_mov_b16_e32 v60.l, v39.l
    dd 0xbf870194    ; 066c4: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd7690027, 0x02020300    ; 066c8: v_cvt_pk_fp8_f32 v39.l, v0, v1
    dd 0x360076ff, 0x0000ffff    ; 066d0: v_and_b32_e32 v0, 0xffff, v59
    dd 0xbf870193    ; 066d8: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd769003c, 0x02021b0c    ; 066dc: v_cvt_pk_fp8_f32 v60.l, v12, v13
    dd 0x36044eff, 0x0000ffff    ; 066e4: v_and_b32_e32 v2, 0xffff, v39
    dd 0xbf870113    ; 066ec: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd6560001, 0x0401211b    ; 066f0: v_lshl_or_b32 v1, v27, 16, v0
    dd 0xd6560000, 0x0409213c    ; 066f8: v_lshl_or_b32 v0, v60, 16, v2
    dd 0xbf880f9f    ; 06700: s_wait_alu depctr_va_vdst(0)
    dd 0xee06c07c, 0x00000000, 0x00000020    ; 06704: global_store_b64 v[32:33], v[0:1], off
    dd 0xbfc50000    ; 06710: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 06714: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcc3d0000, 0x8a02110e    ; 06718: v_fma_mix_f32_bf16 v0, v14, v8, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d0801, 0x8a02110e    ; 06720: v_fma_mix_f32_bf16 v1, v14, v8, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d0002, 0x8a02110f    ; 06728: v_fma_mix_f32_bf16 v2, v15, v8, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d0803, 0x8a02110f    ; 06730: v_fma_mix_f32_bf16 v3, v15, v8, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d000a, 0x8a021110    ; 06738: v_fma_mix_f32_bf16 v10, v16, v8, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d080b, 0x8a021110    ; 06740: v_fma_mix_f32_bf16 v11, v16, v8, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d000c, 0x8a021111    ; 06748: v_fma_mix_f32_bf16 v12, v17, v8, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d0808, 0x8a021111    ; 06750: v_fma_mix_f32_bf16 v8, v17, v8, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0x10003d00    ; 06758: v_mul_f32_e32 v0, v0, v30
    dd 0x10024501    ; 0675c: v_mul_f32_e32 v1, v1, v34
    dd 0x10044d02    ; 06760: v_mul_f32_e32 v2, v2, v38
    dd 0xc8c66d03, 0x030a6f0a    ; 06764: v_dual_mul_f32 v3, v3, v54 :: v_dual_mul_f32 v10, v10, v55
    dd 0xc8c6710b, 0x0b0c730c    ; 0676c: v_dual_mul_f32 v11, v11, v56 :: v_dual_mul_f32 v12, v12, v57
    dd 0x10107508    ; 06774: v_mul_f32_e32 v8, v8, v58
    dd 0xd76d0000, 0x02020300    ; 06778: v_cvt_pk_bf16_f32 v0, v0, v1
    dd 0xbf870214    ; 06780: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd76d0001, 0x02020702    ; 06784: v_cvt_pk_bf16_f32 v1, v2, v3
    dd 0xd76d0002, 0x0202170a    ; 0678c: v_cvt_pk_bf16_f32 v2, v10, v11
    dd 0x8b047e07    ; 06794: s_and_b32 s4, s7, exec_lo
    dd 0xd76d0003, 0x0202110c    ; 06798: v_cvt_pk_bf16_f32 v3, v12, v8
    dd 0xbe8400ff, 0xffff0000    ; 067a0: s_mov_b32 s4, 0xffff0000
    dd 0xbf8704a9    ; 067a8: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x00000004, 0x0b40000a    ; 067ac: v_dual_lshlrev_b32 v10, 16, v0 :: v_dual_bitop2_b32 v11, s4, v0 bitop3:0x40
    dd 0xbe8400ff, 0xffff0000    ; 067b8: s_mov_b32 s4, 0xffff0000
    dd 0xcf452090, 0x00010004, 0x0d40010c    ; 067c0: v_dual_lshlrev_b32 v12, 16, v1 :: v_dual_bitop2_b32 v13, s4, v1 bitop3:0x40
    dd 0xbe8400ff, 0xffff0000    ; 067cc: s_mov_b32 s4, 0xffff0000
    dd 0xbf8704a9    ; 067d4: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x00020004, 0x0f40020e    ; 067d8: v_dual_lshlrev_b32 v14, 16, v2 :: v_dual_bitop2_b32 v15, s4, v2 bitop3:0x40
    dd 0xbe8400ff, 0xffff0000    ; 067e4: s_mov_b32 s4, 0xffff0000
    dd 0xcf452090, 0x00030004, 0x11400310    ; 067ec: v_dual_lshlrev_b32 v16, 16, v3 :: v_dual_bitop2_b32 v17, s4, v3 bitop3:0x40
    dd 0xd62a0308, 0x0202170a    ; 067f8: v_max3_num_f32 v8, |v10|, |v11|, 0
    dd 0xbf870091    ; 06800: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd62a0608, 0x04361908    ; 06804: v_max3_num_f32 v8, v8, |v12|, |v13|
    dd 0xd62a0608, 0x043e1d08    ; 0680c: v_max3_num_f32 v8, v8, |v14|, |v15|
    dd 0xbf870091    ; 06814: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd62a0608, 0x04462108    ; 06818: v_max3_num_f32 v8, v8, |v16|, |v17|
    dd 0x7e3402fa, 0xff000008    ; 06820: v_mov_b32_dpp v26, v8 quad_perm:[0,0,0,0] row_mask:0xf bank_mask:0xf
    dd 0x7e3602fa, 0xff005508    ; 06828: v_mov_b32_dpp v27, v8 quad_perm:[1,1,1,1] row_mask:0xf bank_mask:0xf
    dd 0x7e3802fa, 0xff00aa08    ; 06830: v_mov_b32_dpp v28, v8 quad_perm:[2,2,2,2] row_mask:0xf bank_mask:0xf
    dd 0x7e1002fa, 0xff00ff08    ; 06838: v_mov_b32_dpp v8, v8 quad_perm:[3,3,3,3] row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 06840: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf28a11a, 0x001b011c, 0x0800081a    ; 06844: v_dual_max_num_f32 v26, v26, v27 :: v_dual_max_num_f32 v8, v28, v8
    dd 0xd62a0008, 0x03fe111a, 0x38d1b717    ; 06850: v_max3_num_f32 v8, v26, v8, 0x38d1b717
    dd 0xbf870091    ; 0685c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x101010ff, 0x3b124925    ; 06860: v_mul_f32_e32 v8, 0x3b124925, v8
    dd 0x4a1010ff, 0x007fffff    ; 06868: v_add_nc_u32_e32 v8, 0x7fffff, v8
    dd 0xbfa10058    ; 06870: s_cbranch_scc0 88
    dd 0xd6fb001a, 0x0411fe22, 0x00001400    ; 06874: v_mad_nc_i64_i32 v[26:27], s34, 0x1400, v[4:5]
    dd 0xbe8400ff, 0xff800000    ; 06880: s_mov_b32 s4, 0xff800000
    dd 0xbf870482    ; 06888: s_delay_alu instid0(VALU_DEP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf212080, 0x00000004, 0x1c40081f    ; 0688c: v_dual_mov_b32 v31, 0 :: v_dual_bitop2_b32 v28, s4, v8 bitop3:0x40
    dd 0x7e403880    ; 06898: v_mov_b16_e32 v32.l, 0
    dd 0xbe8600ff, 0xc3e00000    ; 0689c: s_mov_b32 s6, 0xc3e00000
    dd 0xa984300a    ; 068a4: s_add_nc_u64 s[4:5], s[10:11], s[48:49]
    dd 0xbf8700b2    ; 068a8: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(VALU_DEP_1)
    dd 0x4c4238ff, 0x7f000000    ; 068ac: v_sub_nc_u32_e32 v33, 0x7f000000, v28
    dd 0x50389c04    ; 068b4: v_add_nc_u64_e32 v[28:29], s[4:5], v[78:79]
    dd 0x7e3e3920    ; 068b8: v_mov_b16_e32 v31.l, v32.l
    dd 0xd6440023, 0x03fe411f, 0x07060100    ; 068bc: v_perm_b32 v35, v31, v32, 0x7060100
    dd 0xbf870004    ; 068c8: s_delay_alu instid0(VALU_DEP_4)
    dd 0xc8c64310, 0x10104311    ; 068cc: v_dual_mul_f32 v16, v16, v33 :: v_dual_mul_f32 v17, v17, v33
    dd 0xbf880f9f    ; 068d4: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x00000000, 0x0000001c    ; 068d8: global_store_b128 v[28:29], v[0:3], off
    dd 0xbfc50000    ; 068e4: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 068e8: s_wait_alu depctr_vm_vsrc(0)
    dd 0xc8c6430e, 0x0000430f    ; 068ec: v_dual_mul_f32 v0, v14, v33 :: v_dual_mul_f32 v1, v15, v33
    dd 0xc8c6430c, 0x0202430d    ; 068f4: v_dual_mul_f32 v2, v12, v33 :: v_dual_mul_f32 v3, v13, v33
    dd 0xc8c6430a, 0x0a0a430b    ; 068fc: v_dual_mul_f32 v10, v10, v33 :: v_dual_mul_f32 v11, v11, v33
    dd 0xd631000c, 0x03fc0d10, 0x43e00000    ; 06904: v_med3_num_f32 v12, v16, s6, 0x43e00000
    dd 0xd631000d, 0x03fc0d11, 0x43e00000    ; 06910: v_med3_num_f32 v13, v17, s6, 0x43e00000
    dd 0xd6310000, 0x03fc0d00, 0x43e00000    ; 0691c: v_med3_num_f32 v0, v0, s6, 0x43e00000
    dd 0xd6310001, 0x03fc0d01, 0x43e00000    ; 06928: v_med3_num_f32 v1, v1, s6, 0x43e00000
    dd 0xd6310002, 0x03fc0d02, 0x43e00000    ; 06934: v_med3_num_f32 v2, v2, s6, 0x43e00000
    dd 0xd6310003, 0x03fc0d03, 0x43e00000    ; 06940: v_med3_num_f32 v3, v3, s6, 0x43e00000
    dd 0xd631000a, 0x03fc0d0a, 0x43e00000    ; 0694c: v_med3_num_f32 v10, v10, s6, 0x43e00000
    dd 0xd631000b, 0x03fc0d0b, 0x43e00000    ; 06958: v_med3_num_f32 v11, v11, s6, 0x43e00000
    dd 0xd769001f, 0x02021b0c    ; 06964: v_cvt_pk_fp8_f32 v31.l, v12, v13
    dd 0xd7690023, 0x02020300    ; 0696c: v_cvt_pk_fp8_f32 v35.l, v0, v1
    dd 0xbf870212    ; 06974: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd6440000, 0x03fe411f, 0x07060100    ; 06978: v_perm_b32 v0, v31, v32, 0x7060100
    dd 0xd7690020, 0x0202170a    ; 06984: v_cvt_pk_fp8_f32 v32.l, v10, v11
    dd 0x7f40399f    ; 0698c: v_mov_b16_e32 v32.h, v31.h
    dd 0xbf870214    ; 06990: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x360246ff, 0x0000ffff    ; 06994: v_and_b32_e32 v1, 0xffff, v35
    dd 0xd7690000, 0x02020702    ; 0699c: v_cvt_pk_fp8_f32 v0.l, v2, v3
    dd 0xbf870193    ; 069a4: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x360440ff, 0x0000ffff    ; 069a8: v_and_b32_e32 v2, 0xffff, v32
    dd 0xd6560001, 0x0405211f    ; 069b0: v_lshl_or_b32 v1, v31, 16, v1
    dd 0xbf870002    ; 069b8: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd6560000, 0x04092100    ; 069bc: v_lshl_or_b32 v0, v0, 16, v2
    dd 0xbf880f9f    ; 069c4: s_wait_alu depctr_va_vdst(0)
    dd 0xee06c07c, 0x00000000, 0x0000001a    ; 069c8: global_store_b64 v[26:27], v[0:1], off
    dd 0xbfc50000    ; 069d4: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 069d8: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcc3d0000, 0x8a021312    ; 069dc: v_fma_mix_f32_bf16 v0, v18, v9, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d0801, 0x8a021312    ; 069e4: v_fma_mix_f32_bf16 v1, v18, v9, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d0002, 0x8a021313    ; 069ec: v_fma_mix_f32_bf16 v2, v19, v9, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d0803, 0x8a021313    ; 069f4: v_fma_mix_f32_bf16 v3, v19, v9, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d000a, 0x8a021314    ; 069fc: v_fma_mix_f32_bf16 v10, v20, v9, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d080b, 0x8a021314    ; 06a04: v_fma_mix_f32_bf16 v11, v20, v9, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d000c, 0x8a021315    ; 06a0c: v_fma_mix_f32_bf16 v12, v21, v9, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d0809, 0x8a021315    ; 06a14: v_fma_mix_f32_bf16 v9, v21, v9, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0x10003d00    ; 06a1c: v_mul_f32_e32 v0, v0, v30
    dd 0x10024501    ; 06a20: v_mul_f32_e32 v1, v1, v34
    dd 0x10044d02    ; 06a24: v_mul_f32_e32 v2, v2, v38
    dd 0xc8c66d03, 0x030a6f0a    ; 06a28: v_dual_mul_f32 v3, v3, v54 :: v_dual_mul_f32 v10, v10, v55
    dd 0xc8c6710b, 0x0b0c730c    ; 06a30: v_dual_mul_f32 v11, v11, v56 :: v_dual_mul_f32 v12, v12, v57
    dd 0x10127509    ; 06a38: v_mul_f32_e32 v9, v9, v58
    dd 0xd76d0000, 0x02020300    ; 06a3c: v_cvt_pk_bf16_f32 v0, v0, v1
    dd 0xbf870214    ; 06a44: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd76d0001, 0x02020702    ; 06a48: v_cvt_pk_bf16_f32 v1, v2, v3
    dd 0xd76d0002, 0x0202170a    ; 06a50: v_cvt_pk_bf16_f32 v2, v10, v11
    dd 0x8b047e23    ; 06a58: s_and_b32 s4, s35, exec_lo
    dd 0xd76d0003, 0x0202130c    ; 06a5c: v_cvt_pk_bf16_f32 v3, v12, v9
    dd 0xbe8400ff, 0xffff0000    ; 06a64: s_mov_b32 s4, 0xffff0000
    dd 0xbf8704a9    ; 06a6c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x00000004, 0x0b40000a    ; 06a70: v_dual_lshlrev_b32 v10, 16, v0 :: v_dual_bitop2_b32 v11, s4, v0 bitop3:0x40
    dd 0xbe8400ff, 0xffff0000    ; 06a7c: s_mov_b32 s4, 0xffff0000
    dd 0xcf452090, 0x00010004, 0x0d40010c    ; 06a84: v_dual_lshlrev_b32 v12, 16, v1 :: v_dual_bitop2_b32 v13, s4, v1 bitop3:0x40
    dd 0xbe8400ff, 0xffff0000    ; 06a90: s_mov_b32 s4, 0xffff0000
    dd 0xbf8704a9    ; 06a98: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x00020004, 0x0f40020e    ; 06a9c: v_dual_lshlrev_b32 v14, 16, v2 :: v_dual_bitop2_b32 v15, s4, v2 bitop3:0x40
    dd 0xbe8400ff, 0xffff0000    ; 06aa8: s_mov_b32 s4, 0xffff0000
    dd 0xcf452090, 0x00030004, 0x11400310    ; 06ab0: v_dual_lshlrev_b32 v16, 16, v3 :: v_dual_bitop2_b32 v17, s4, v3 bitop3:0x40
    dd 0xd62a0309, 0x0202170a    ; 06abc: v_max3_num_f32 v9, |v10|, |v11|, 0
    dd 0xbf870091    ; 06ac4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd62a0609, 0x04361909    ; 06ac8: v_max3_num_f32 v9, v9, |v12|, |v13|
    dd 0xd62a0609, 0x043e1d09    ; 06ad0: v_max3_num_f32 v9, v9, |v14|, |v15|
    dd 0xbf870091    ; 06ad8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd62a0609, 0x04462109    ; 06adc: v_max3_num_f32 v9, v9, |v16|, |v17|
    dd 0x7e2402fa, 0xff000009    ; 06ae4: v_mov_b32_dpp v18, v9 quad_perm:[0,0,0,0] row_mask:0xf bank_mask:0xf
    dd 0x7e2602fa, 0xff005509    ; 06aec: v_mov_b32_dpp v19, v9 quad_perm:[1,1,1,1] row_mask:0xf bank_mask:0xf
    dd 0x7e2802fa, 0xff00aa09    ; 06af4: v_mov_b32_dpp v20, v9 quad_perm:[2,2,2,2] row_mask:0xf bank_mask:0xf
    dd 0x7e1202fa, 0xff00ff09    ; 06afc: v_mov_b32_dpp v9, v9 quad_perm:[3,3,3,3] row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 06b04: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xca942712, 0x12081314    ; 06b08: v_dual_max_num_f32 v18, v18, v19 :: v_dual_max_num_f32 v9, v20, v9
    dd 0xd62a0009, 0x03fe1312, 0x38d1b717    ; 06b10: v_max3_num_f32 v9, v18, v9, 0x38d1b717
    dd 0xbf870091    ; 06b1c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x101212ff, 0x3b124925    ; 06b20: v_mul_f32_e32 v9, 0x3b124925, v9
    dd 0x4a1212ff, 0x007fffff    ; 06b28: v_add_nc_u32_e32 v9, 0x7fffff, v9
    dd 0xbfa10058    ; 06b30: s_cbranch_scc0 88
    dd 0xd6fb0012, 0x0411fe34, 0x00001400    ; 06b34: v_mad_nc_i64_i32 v[18:19], s52, 0x1400, v[4:5]
    dd 0xbe8400ff, 0xff800000    ; 06b40: s_mov_b32 s4, 0xff800000
    dd 0xbf870482    ; 06b48: s_delay_alu instid0(VALU_DEP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf212080, 0x00000004, 0x1440091a    ; 06b4c: v_dual_mov_b32 v26, 0 :: v_dual_bitop2_b32 v20, s4, v9 bitop3:0x40
    dd 0x7e363880    ; 06b58: v_mov_b16_e32 v27.l, 0
    dd 0xbe8600ff, 0xc3e00000    ; 06b5c: s_mov_b32 s6, 0xc3e00000
    dd 0xa984100a    ; 06b64: s_add_nc_u64 s[4:5], s[10:11], s[16:17]
    dd 0xbf8700b2    ; 06b68: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(VALU_DEP_1)
    dd 0x4c3828ff, 0x7f000000    ; 06b6c: v_sub_nc_u32_e32 v28, 0x7f000000, v20
    dd 0x50289c04    ; 06b74: v_add_nc_u64_e32 v[20:21], s[4:5], v[78:79]
    dd 0x7e34391b    ; 06b78: v_mov_b16_e32 v26.l, v27.l
    dd 0xd644001d, 0x03fe371a, 0x07060100    ; 06b7c: v_perm_b32 v29, v26, v27, 0x7060100
    dd 0xbf870004    ; 06b88: s_delay_alu instid0(VALU_DEP_4)
    dd 0xc8c63910, 0x10103911    ; 06b8c: v_dual_mul_f32 v16, v16, v28 :: v_dual_mul_f32 v17, v17, v28
    dd 0xbf880f9f    ; 06b94: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x00000000, 0x00000014    ; 06b98: global_store_b128 v[20:21], v[0:3], off
    dd 0xbfc50000    ; 06ba4: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 06ba8: s_wait_alu depctr_vm_vsrc(0)
    dd 0xc8c6390e, 0x0000390f    ; 06bac: v_dual_mul_f32 v0, v14, v28 :: v_dual_mul_f32 v1, v15, v28
    dd 0xc8c6390c, 0x0202390d    ; 06bb4: v_dual_mul_f32 v2, v12, v28 :: v_dual_mul_f32 v3, v13, v28
    dd 0xc8c6390a, 0x0a0a390b    ; 06bbc: v_dual_mul_f32 v10, v10, v28 :: v_dual_mul_f32 v11, v11, v28
    dd 0xd631000c, 0x03fc0d10, 0x43e00000    ; 06bc4: v_med3_num_f32 v12, v16, s6, 0x43e00000
    dd 0xd631000d, 0x03fc0d11, 0x43e00000    ; 06bd0: v_med3_num_f32 v13, v17, s6, 0x43e00000
    dd 0xd6310000, 0x03fc0d00, 0x43e00000    ; 06bdc: v_med3_num_f32 v0, v0, s6, 0x43e00000
    dd 0xd6310001, 0x03fc0d01, 0x43e00000    ; 06be8: v_med3_num_f32 v1, v1, s6, 0x43e00000
    dd 0xd6310002, 0x03fc0d02, 0x43e00000    ; 06bf4: v_med3_num_f32 v2, v2, s6, 0x43e00000
    dd 0xd6310003, 0x03fc0d03, 0x43e00000    ; 06c00: v_med3_num_f32 v3, v3, s6, 0x43e00000
    dd 0xd631000a, 0x03fc0d0a, 0x43e00000    ; 06c0c: v_med3_num_f32 v10, v10, s6, 0x43e00000
    dd 0xd631000b, 0x03fc0d0b, 0x43e00000    ; 06c18: v_med3_num_f32 v11, v11, s6, 0x43e00000
    dd 0xd769001a, 0x02021b0c    ; 06c24: v_cvt_pk_fp8_f32 v26.l, v12, v13
    dd 0xd769001d, 0x02020300    ; 06c2c: v_cvt_pk_fp8_f32 v29.l, v0, v1
    dd 0xbf870212    ; 06c34: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd6440000, 0x03fe371a, 0x07060100    ; 06c38: v_perm_b32 v0, v26, v27, 0x7060100
    dd 0xd769001b, 0x0202170a    ; 06c44: v_cvt_pk_fp8_f32 v27.l, v10, v11
    dd 0x7f36399a    ; 06c4c: v_mov_b16_e32 v27.h, v26.h
    dd 0xbf870214    ; 06c50: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x36023aff, 0x0000ffff    ; 06c54: v_and_b32_e32 v1, 0xffff, v29
    dd 0xd7690000, 0x02020702    ; 06c5c: v_cvt_pk_fp8_f32 v0.l, v2, v3
    dd 0xbf870193    ; 06c64: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x360436ff, 0x0000ffff    ; 06c68: v_and_b32_e32 v2, 0xffff, v27
    dd 0xd6560001, 0x0405211a    ; 06c70: v_lshl_or_b32 v1, v26, 16, v1
    dd 0xbf870002    ; 06c78: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd6560000, 0x04092100    ; 06c7c: v_lshl_or_b32 v0, v0, 16, v2
    dd 0xbf880f9f    ; 06c84: s_wait_alu depctr_va_vdst(0)
    dd 0xee06c07c, 0x00000000, 0x00000012    ; 06c88: global_store_b64 v[18:19], v[0:1], off
    dd 0xbfc50000    ; 06c94: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 06c98: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcc3d0000, 0x8a020f16    ; 06c9c: v_fma_mix_f32_bf16 v0, v22, v7, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d0801, 0x8a020f16    ; 06ca4: v_fma_mix_f32_bf16 v1, v22, v7, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d0002, 0x8a020f17    ; 06cac: v_fma_mix_f32_bf16 v2, v23, v7, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d0803, 0x8a020f17    ; 06cb4: v_fma_mix_f32_bf16 v3, v23, v7, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d000a, 0x8a020f18    ; 06cbc: v_fma_mix_f32_bf16 v10, v24, v7, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d080b, 0x8a020f18    ; 06cc4: v_fma_mix_f32_bf16 v11, v24, v7, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d000c, 0x8a020f19    ; 06ccc: v_fma_mix_f32_bf16 v12, v25, v7, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d0807, 0x8a020f19    ; 06cd4: v_fma_mix_f32_bf16 v7, v25, v7, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0x10003d00    ; 06cdc: v_mul_f32_e32 v0, v0, v30
    dd 0x10024501    ; 06ce0: v_mul_f32_e32 v1, v1, v34
    dd 0x10044d02    ; 06ce4: v_mul_f32_e32 v2, v2, v38
    dd 0xc8c66d03, 0x030a6f0a    ; 06ce8: v_dual_mul_f32 v3, v3, v54 :: v_dual_mul_f32 v10, v10, v55
    dd 0xc8c6710b, 0x0b0c730c    ; 06cf0: v_dual_mul_f32 v11, v11, v56 :: v_dual_mul_f32 v12, v12, v57
    dd 0x100e7507    ; 06cf8: v_mul_f32_e32 v7, v7, v58
    dd 0xd76d0000, 0x02020300    ; 06cfc: v_cvt_pk_bf16_f32 v0, v0, v1
    dd 0xbf870214    ; 06d04: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd76d0001, 0x02020702    ; 06d08: v_cvt_pk_bf16_f32 v1, v2, v3
    dd 0xd76d0002, 0x0202170a    ; 06d10: v_cvt_pk_bf16_f32 v2, v10, v11
    dd 0x8b047e12    ; 06d18: s_and_b32 s4, s18, exec_lo
    dd 0xd76d0003, 0x02020f0c    ; 06d1c: v_cvt_pk_bf16_f32 v3, v12, v7
    dd 0xbe8400ff, 0xffff0000    ; 06d24: s_mov_b32 s4, 0xffff0000
    dd 0xbf8704a9    ; 06d2c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x00000004, 0x0b40000a    ; 06d30: v_dual_lshlrev_b32 v10, 16, v0 :: v_dual_bitop2_b32 v11, s4, v0 bitop3:0x40
    dd 0xbe8400ff, 0xffff0000    ; 06d3c: s_mov_b32 s4, 0xffff0000
    dd 0xcf452090, 0x00010004, 0x0d40010c    ; 06d44: v_dual_lshlrev_b32 v12, 16, v1 :: v_dual_bitop2_b32 v13, s4, v1 bitop3:0x40
    dd 0xbe8400ff, 0xffff0000    ; 06d50: s_mov_b32 s4, 0xffff0000
    dd 0xbf8704a9    ; 06d58: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x00020004, 0x0f40020e    ; 06d5c: v_dual_lshlrev_b32 v14, 16, v2 :: v_dual_bitop2_b32 v15, s4, v2 bitop3:0x40
    dd 0xbe8400ff, 0xffff0000    ; 06d68: s_mov_b32 s4, 0xffff0000
    dd 0xcf452090, 0x00030004, 0x11400310    ; 06d70: v_dual_lshlrev_b32 v16, 16, v3 :: v_dual_bitop2_b32 v17, s4, v3 bitop3:0x40
    dd 0xd62a0307, 0x0202170a    ; 06d7c: v_max3_num_f32 v7, |v10|, |v11|, 0
    dd 0xbf870091    ; 06d84: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd62a0607, 0x04361907    ; 06d88: v_max3_num_f32 v7, v7, |v12|, |v13|
    dd 0xd62a0607, 0x043e1d07    ; 06d90: v_max3_num_f32 v7, v7, |v14|, |v15|
    dd 0xbf870091    ; 06d98: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd62a0607, 0x04462107    ; 06d9c: v_max3_num_f32 v7, v7, |v16|, |v17|
    dd 0x7e2402fa, 0xff000007    ; 06da4: v_mov_b32_dpp v18, v7 quad_perm:[0,0,0,0] row_mask:0xf bank_mask:0xf
    dd 0x7e2602fa, 0xff005507    ; 06dac: v_mov_b32_dpp v19, v7 quad_perm:[1,1,1,1] row_mask:0xf bank_mask:0xf
    dd 0x7e2802fa, 0xff00aa07    ; 06db4: v_mov_b32_dpp v20, v7 quad_perm:[2,2,2,2] row_mask:0xf bank_mask:0xf
    dd 0x7e0e02fa, 0xff00ff07    ; 06dbc: v_mov_b32_dpp v7, v7 quad_perm:[3,3,3,3] row_mask:0xf bank_mask:0xf
    dd 0xbf870113    ; 06dc4: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x2c242712    ; 06dc8: v_max_num_f32_e32 v18, v18, v19
    dd 0x2c0e0f14    ; 06dcc: v_max_num_f32_e32 v7, v20, v7
    dd 0xbf870091    ; 06dd0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd62a0007, 0x03fe0f12, 0x38d1b717    ; 06dd4: v_max3_num_f32 v7, v18, v7, 0x38d1b717
    dd 0x100e0eff, 0x3b124925    ; 06de0: v_mul_f32_e32 v7, 0x3b124925, v7
    dd 0xbf870001    ; 06de8: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4a0e0eff, 0x007fffff    ; 06dec: v_add_nc_u32_e32 v7, 0x7fffff, v7
    dd 0xbfa10058    ; 06df4: s_cbranch_scc0 88
    dd 0xd6fb0004, 0x0411fe32, 0x00001400    ; 06df8: v_mad_nc_i64_i32 v[4:5], s50, 0x1400, v[4:5]
    dd 0xbe8400ff, 0xff800000    ; 06e04: s_mov_b32 s4, 0xff800000
    dd 0xbf870482    ; 06e0c: s_delay_alu instid0(VALU_DEP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf212080, 0x00000004, 0x12400714    ; 06e10: v_dual_mov_b32 v20, 0 :: v_dual_bitop2_b32 v18, s4, v7 bitop3:0x40
    dd 0x7e2a3880    ; 06e1c: v_mov_b16_e32 v21.l, 0
    dd 0xbe8600ff, 0xc3e00000    ; 06e20: s_mov_b32 s6, 0xc3e00000
    dd 0xa984080a    ; 06e28: s_add_nc_u64 s[4:5], s[10:11], s[8:9]
    dd 0xbf8700b2    ; 06e2c: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(VALU_DEP_1)
    dd 0x4c2c24ff, 0x7f000000    ; 06e30: v_sub_nc_u32_e32 v22, 0x7f000000, v18
    dd 0x50249c04    ; 06e38: v_add_nc_u64_e32 v[18:19], s[4:5], v[78:79]
    dd 0x7e283915    ; 06e3c: v_mov_b16_e32 v20.l, v21.l
    dd 0xd6440017, 0x03fe2b14, 0x07060100    ; 06e40: v_perm_b32 v23, v20, v21, 0x7060100
    dd 0xbf870004    ; 06e4c: s_delay_alu instid0(VALU_DEP_4)
    dd 0xc8c62d10, 0x10102d11    ; 06e50: v_dual_mul_f32 v16, v16, v22 :: v_dual_mul_f32 v17, v17, v22
    dd 0xbf880f9f    ; 06e58: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x00000000, 0x00000012    ; 06e5c: global_store_b128 v[18:19], v[0:3], off
    dd 0xbfc50000    ; 06e68: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 06e6c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xc8c62d0e, 0x00002d0f    ; 06e70: v_dual_mul_f32 v0, v14, v22 :: v_dual_mul_f32 v1, v15, v22
    dd 0xc8c62d0c, 0x02022d0d    ; 06e78: v_dual_mul_f32 v2, v12, v22 :: v_dual_mul_f32 v3, v13, v22
    dd 0xc8c62d0a, 0x0a0a2d0b    ; 06e80: v_dual_mul_f32 v10, v10, v22 :: v_dual_mul_f32 v11, v11, v22
    dd 0xd631000c, 0x03fc0d10, 0x43e00000    ; 06e88: v_med3_num_f32 v12, v16, s6, 0x43e00000
    dd 0xd631000d, 0x03fc0d11, 0x43e00000    ; 06e94: v_med3_num_f32 v13, v17, s6, 0x43e00000
    dd 0xd6310000, 0x03fc0d00, 0x43e00000    ; 06ea0: v_med3_num_f32 v0, v0, s6, 0x43e00000
    dd 0xd6310001, 0x03fc0d01, 0x43e00000    ; 06eac: v_med3_num_f32 v1, v1, s6, 0x43e00000
    dd 0xd6310002, 0x03fc0d02, 0x43e00000    ; 06eb8: v_med3_num_f32 v2, v2, s6, 0x43e00000
    dd 0xd6310003, 0x03fc0d03, 0x43e00000    ; 06ec4: v_med3_num_f32 v3, v3, s6, 0x43e00000
    dd 0xd631000a, 0x03fc0d0a, 0x43e00000    ; 06ed0: v_med3_num_f32 v10, v10, s6, 0x43e00000
    dd 0xd631000b, 0x03fc0d0b, 0x43e00000    ; 06edc: v_med3_num_f32 v11, v11, s6, 0x43e00000
    dd 0xd7690014, 0x02021b0c    ; 06ee8: v_cvt_pk_fp8_f32 v20.l, v12, v13
    dd 0xd7690017, 0x02020300    ; 06ef0: v_cvt_pk_fp8_f32 v23.l, v0, v1
    dd 0xbf870212    ; 06ef8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd6440000, 0x03fe2b14, 0x07060100    ; 06efc: v_perm_b32 v0, v20, v21, 0x7060100
    dd 0xd7690015, 0x0202170a    ; 06f08: v_cvt_pk_fp8_f32 v21.l, v10, v11
    dd 0x7f2a3994    ; 06f10: v_mov_b16_e32 v21.h, v20.h
    dd 0xbf870214    ; 06f14: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x36022eff, 0x0000ffff    ; 06f18: v_and_b32_e32 v1, 0xffff, v23
    dd 0xd7690000, 0x02020702    ; 06f20: v_cvt_pk_fp8_f32 v0.l, v2, v3
    dd 0xbf870193    ; 06f28: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x36042aff, 0x0000ffff    ; 06f2c: v_and_b32_e32 v2, 0xffff, v21
    dd 0xd6560001, 0x04052114    ; 06f34: v_lshl_or_b32 v1, v20, 16, v1
    dd 0xbf870002    ; 06f3c: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd6560000, 0x04092100    ; 06f40: v_lshl_or_b32 v0, v0, 16, v2
    dd 0xbf880f9f    ; 06f48: s_wait_alu depctr_va_vdst(0)
    dd 0xee06c07c, 0x00000000, 0x00000004    ; 06f4c: global_store_b64 v[4:5], v[0:1], off
    dd 0xbe84007e    ; 06f58: s_mov_b32 s4, exec_lo
    dd 0xbfc50000    ; 06f5c: s_wait_xcnt 0x0
    dd 0x7d826681    ; 06f60: v_cmpx_lt_i32_e32 1, v51
    dd 0x8d04047e    ; 06f64: s_xor_b32 s4, exec_lo, s4
    dd 0xbfa50007    ; 06f68: s_cbranch_execz 7
    dd 0xbe85007e    ; 06f6c: s_mov_b32 s5, exec_lo
    dd 0x7d826682    ; 06f70: v_cmpx_lt_i32_e32 2, v51
    dd 0x8d05057e    ; 06f74: s_xor_b32 s5, exec_lo, s5
    dd 0xbf870009    ; 06f78: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe853005    ; 06f7c: s_and_not1_saveexec_b32 s5, s5
    dd 0x7e0e0309    ; 06f80: v_mov_b32_e32 v7, v9
    dd 0x8c7e057e    ; 06f84: s_or_b32 exec_lo, exec_lo, s5
    dd 0xbe843004    ; 06f88: s_and_not1_saveexec_b32 s4, s4
    dd 0xbfa50006    ; 06f8c: s_cbranch_execz 6
    dd 0xbe85007e    ; 06f90: s_mov_b32 s5, exec_lo
    dd 0x7d946681    ; 06f94: v_cmpx_eq_u32_e32 1, v51
    dd 0x7e0c0308    ; 06f98: v_mov_b32_e32 v6, v8
    dd 0x8c7e057e    ; 06f9c: s_or_b32 exec_lo, exec_lo, s5
    dd 0xbf870001    ; 06fa0: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7e0e0306    ; 06fa4: v_mov_b32_e32 v7, v6
    dd 0x8c7e047e    ; 06fa8: s_or_b32 exec_lo, exec_lo, s4
    dd 0xbf88ff83    ; 06fac: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870241    ; 06fb0: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_4)
    dd 0xd6100001, 0x02212f07    ; 06fb4: v_bfe_u32 v1, v7, 23, 8
    dd 0x38006646    ; 06fbc: v_or_b32_e32 v0, s70, v51
    dd 0xd4490004, 0x02025683    ; 06fc0: v_cmp_lt_u32_e64 s4, 3, v43
    dd 0x7c985684    ; 06fc8: v_cmp_gt_u32_e32 vcc_lo, 4, v43
    dd 0x7e040301    ; 06fcc: v_mov_b32_e32 v2, v1
    dd 0xbf870234    ; 06fd0: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_2) | instid1(VALU_DEP_4)
    dd 0xd4410005, 0x02025f00    ; 06fd4: v_cmp_lt_i32_e64 s5, v0, v47
    dd 0xca100101, 0x03040101    ; 06fdc: v_dual_mov_b32 v3, v1 :: v_dual_mov_b32 v4, v1
    dd 0xd65b0001, 0x03fdff01, 0xfedcfedc    ; 06fe4: v_permlane16_b32 v1, v1, 0xfedcfedc, 0xfedcfedc
    dd 0xd65b0002, 0x03fdff02, 0x32103210    ; 06ff0: v_permlane16_b32 v2, v2, 0x32103210, 0x32103210
    dd 0x8b06056a    ; 06ffc: s_and_b32 s6, vcc_lo, s5
    dd 0xbf870003    ; 07000: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd65b0003, 0x03fdff03, 0x76547654    ; 07004: v_permlane16_b32 v3, v3, 0x76547654, 0x76547654
    dd 0xd65b0004, 0x03fdff04, 0xba98ba98    ; 07010: v_permlane16_b32 v4, v4, 0xba98ba98, 0xba98ba98
    dd 0xbe852006    ; 0701c: s_and_saveexec_b32 s5, s6
    dd 0xbfa50020    ; 07020: s_cbranch_execz 32
    dd 0xf4102180, 0xf80000a0    ; 07024: s_load_b64 s[6:7], s[0:1], 0xa0 nv
    dd 0xd6560002, 0x04091103    ; 0702c: v_lshl_or_b32 v2, v3, 8, v2
    dd 0xcf451090, 0x00040098, 0x01000103    ; 07034: v_dual_lshlrev_b32 v3, 16, v4 :: v_dual_lshlrev_b32 v1, 24, v1
    dd 0x7e5e0280    ; 07040: v_mov_b32_e32 v47, 0
    dd 0x84088321    ; 07044: s_lshl_b32 s8, s33, 3
    dd 0xbe890080    ; 07048: s_mov_b32 s9, 0
    dd 0xbf8700b2    ; 0704c: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(VALU_DEP_1)
    dd 0xd6580002, 0x04060702    ; 07050: v_or3_b32 v2, v2, v3, v1
    dd 0xbfc70000    ; 07058: s_wait_kmcnt 0x0
    dd 0xd6fa0000, 0x0019ff00, 0x000000a0    ; 0705c: v_mad_nc_u64_u32 v[0:1], v0, 0xa0, s[6:7]
    dd 0x50000008    ; 07068: v_add_nc_u64_e32 v[0:1], s[8:9], v[0:1]
    dd 0xbf870001    ; 0706c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x50005d00    ; 07070: v_add_nc_u64_e32 v[0:1], v[0:1], v[46:47]
    dd 0xbf880f9f    ; 07074: s_wait_alu depctr_va_vdst(0)
    dd 0xee06807c, 0x01000000, 0x00000000    ; 07078: global_store_b32 v[0:1], v2, off
    dd 0xbfc50000    ; 07084: s_wait_xcnt 0x0
    dd 0x8c7e057e    ; 07088: s_or_b32 exec_lo, exec_lo, s5
    dd 0x8b03030c    ; 0708c: s_and_b32 s3, s12, s3
    dd 0xbf870009    ; 07090: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe852003    ; 07094: s_and_saveexec_b32 s5, s3
    dd 0xbfa60007    ; 07098: s_cbranch_execnz 7
    dd 0xbfb60003    ; 0709c: s_sendmsg sendmsg(MSG_DEALLOC_VGPRS)
    dd 0xbfb00000    ; 070a0: s_endpgm
    dd 0x8c7e057e    ; 070a4: s_or_b32 exec_lo, exec_lo, s5
    dd 0x8b03030c    ; 070a8: s_and_b32 s3, s12, s3
    dd 0xbf870009    ; 070ac: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe852003    ; 070b0: s_and_saveexec_b32 s5, s3
    dd 0xbfa5fff9    ; 070b4: s_cbranch_execz 65529
    dd 0xf41001c0, 0xf80000c4    ; 070b8: s_load_b32 s7, s[0:1], 0xc4 nv
    dd 0xbf88ff83    ; 070c0: s_wait_alu depctr_vm_vsrc(0)
    dd 0x06006a0d    ; 070c4: v_add_f32_e32 v0, s13, v53
    dd 0xf4102200, 0xf8000058    ; 070c8: s_load_b64 s[8:9], s[0:1], 0x58 nv
    dd 0xbf8700a1    ; 070d0: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x7c2800ff, 0x0f800000    ; 070d4: v_cmp_gt_f32_e32 vcc_lo, 0xf800000, v0
    dd 0x100200ff, 0x4f800000    ; 070dc: v_mul_f32_e32 v1, 0x4f800000, v0
    dd 0x02040300    ; 070e4: v_cndmask_b32_e32 v2, v0, v1, vcc_lo
    dd 0xbf8702c1    ; 070e8: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(TRANS32_DEP_1)
    dd 0x7e066702    ; 070ec: v_sqrt_f32_e32 v3, v2
    dd 0xd47e0003, 0x0201ff02, 0x00000260    ; 070f0: v_cmp_class_f32_e64 s3, v2, 0x260
    dd 0xbfc70000    ; 070fc: s_wait_kmcnt 0x0
    dd 0xd6fa0000, 0x0021ff30, 0x00000060    ; 07100: v_mad_nc_u64_u32 v[0:1], v48, 0x60, s[8:9]
    dd 0xcf4100c1, 0x00030081, 0x05000304    ; 0710c: v_dual_add_nc_u32 v4, -1, v3 :: v_dual_add_nc_u32 v5, 1, v3
    dd 0xbf870091    ; 07118: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf4d3104, 0x02031305, 0x07020306    ; 0711c: v_dual_fma_f32 v6, -v4, v3, v2 :: v_dual_fma_f32 v7, -v5, v3, v2
    dd 0xd4160005, 0x02020c80    ; 07128: v_cmp_ge_f32_e64 s5, 0, v6
    dd 0xbf870112    ; 07130: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd4110006, 0x02020e80    ; 07134: v_cmp_lt_f32_e64 s6, 0, v7
    dd 0xd5010003, 0x00160903    ; 0713c: v_cndmask_b32_e64 v3, v3, v4, s5
    dd 0xbf870091    ; 07144: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010003, 0x001a0b03    ; 07148: v_cndmask_b32_e64 v3, v3, v5, s6
    dd 0x100806ff, 0x37800000    ; 07150: v_mul_f32_e32 v4, 0x37800000, v3
    dd 0xbf870091    ; 07158: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x02060903    ; 0715c: v_cndmask_b32_e32 v3, v3, v4, vcc_lo
    dd 0xd5010002, 0x000e0503    ; 07160: v_cndmask_b32_e64 v2, v3, v2, s3
    dd 0xbf870121    ; 07168: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xd6fc7c03, 0x03ca0502    ; 0716c: v_div_scale_f32 v3, null, v2, v2, 1.0
    dd 0xd6fc6a04, 0x03ca04f2    ; 07174: v_div_scale_f32 v4, vcc_lo, 1.0, v2, 1.0
    dd 0x7e0a5503    ; 0717c: v_rcp_f32_e32 v5, v3
    dd 0x7e000000    ; 07180: v_nop
    dd 0xbf870095    ; 07184: s_delay_alu instid0(TRANS32_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6130006, 0x23ca0b03    ; 07188: v_fma_f32 v6, -v3, v5, 1.0
    dd 0x560a0b06    ; 07190: v_fmac_f32_e32 v5, v6, v5
    dd 0xbf870091    ; 07194: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x100c0b04    ; 07198: v_mul_f32_e32 v6, v4, v5
    dd 0xd6130007, 0x24120d03    ; 0719c: v_fma_f32 v7, -v3, v6, v4
    dd 0xbf870091    ; 071a4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x560c0b07    ; 071a8: v_fmac_f32_e32 v6, v7, v5
    dd 0xd6130003, 0x24120d03    ; 071ac: v_fma_f32 v3, -v3, v6, v4
    dd 0xbf870091    ; 071b4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6370003, 0x041a0b03    ; 071b8: v_div_fmas_f32 v3, v3, v5, v6
    dd 0xd6270002, 0x03ca0503    ; 071c0: v_div_fixup_f32 v2, v3, v2, 1.0
    dd 0xbe832002    ; 071c8: s_and_saveexec_b32 s3, s2
    dd 0xbfa50058    ; 071cc: s_cbranch_execz 88
    dd 0xbf8704a1    ; 071d0: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x10060531    ; 071d4: v_mul_f32_e32 v3, v49, v2
    dd 0xbe822004    ; 071d8: s_and_saveexec_b32 s2, s4
    dd 0x8d04027e    ; 071dc: s_xor_b32 s4, exec_lo, s2
    dd 0xbfa50025    ; 071e0: s_cbranch_execz 37
    dd 0xbf870091    ; 071e4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x10080729    ; 071e8: v_mul_f32_e32 v4, v41, v3
    dd 0x0608092d    ; 071ec: v_add_f32_e32 v4, v45, v4
    dd 0xbf8701b1    ; 071f0: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_3)
    dd 0x100a08ff, 0xbfb8aa3b    ; 071f4: v_mul_f32_e32 v5, 0xbfb8aa3b, v4
    dd 0x7c3c08ff, 0x42ce8ed0    ; 071fc: v_cmp_nlt_f32_e32 vcc_lo, 0x42ce8ed0, v4
    dd 0xd41b0002, 0x020208ff, 0xc2b17218    ; 07204: v_cmp_ngt_f32_e64 s2, 0xc2b17218, v4
    dd 0xd6130006, 0x8415ff04, 0xbfb8aa3b    ; 07210: v_fma_f32 v6, v4, 0xbfb8aa3b, -v5
    dd 0x7e0e4705    ; 0721c: v_rndne_f32_e32 v7, v5
    dd 0xbf870121    ; 07220: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xc88a0d04, 0x04040f05, 0xb2a5705f    ; 07224: v_dual_fmamk_f32 v4, v4, 0xb2a5705f, v6 :: v_dual_sub_f32 v5, v5, v7
    dd 0x7e0c1107    ; 07230: v_cvt_i32_f32_e32 v6, v7
    dd 0x06080905    ; 07234: v_add_f32_e32 v4, v5, v4
    dd 0xbf8702a1    ; 07238: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(TRANS32_DEP_1)
    dd 0x7e084b04    ; 0723c: v_exp_f32_e32 v4, v4
    dd 0x7e000000    ; 07240: v_nop
    dd 0xd71c0004, 0x02020d04    ; 07244: v_ldexp_f32 v4, v4, v6
    dd 0xbf870091    ; 0724c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x02080880    ; 07250: v_cndmask_b32_e32 v4, 0, v4, vcc_lo
    dd 0xd5010004, 0x000a08ff, 0x7f800000    ; 07254: v_cndmask_b32_e64 v4, 0x7f800000, v4, s2
    dd 0xbf870091    ; 07260: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x060808f2    ; 07264: v_add_f32_e32 v4, 1.0, v4
    dd 0x7e085504    ; 07268: v_rcp_f32_e32 v4, v4
    dd 0x7e000000    ; 0726c: v_nop
    dd 0xbf870005    ; 07270: s_delay_alu instid0(TRANS32_DEP_1)
    dd 0x06080904    ; 07274: v_add_f32_e32 v4, v4, v4
    dd 0xbe843004    ; 07278: s_and_not1_saveexec_b32 s4, s4
    dd 0xbfa50024    ; 0727c: s_cbranch_execz 36
    dd 0x10060728    ; 07280: v_mul_f32_e32 v3, v40, v3
    dd 0xbf870091    ; 07284: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x0606072d    ; 07288: v_add_f32_e32 v3, v45, v3
    dd 0x100806ff, 0xbfb8aa3b    ; 0728c: v_mul_f32_e32 v4, 0xbfb8aa3b, v3
    dd 0x7c3c06ff, 0x42ce8ed0    ; 07294: v_cmp_nlt_f32_e32 vcc_lo, 0x42ce8ed0, v3
    dd 0xd41b0002, 0x020206ff, 0xc2b17218    ; 0729c: v_cmp_ngt_f32_e64 s2, 0xc2b17218, v3
    dd 0xbf8700a3    ; 072a8: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd6130005, 0x8411ff03, 0xbfb8aa3b    ; 072ac: v_fma_f32 v5, v3, 0xbfb8aa3b, -v4
    dd 0x7e0c4704    ; 072b8: v_rndne_f32_e32 v6, v4
    dd 0xc88a0b03, 0x03040d04, 0xb2a5705f    ; 072bc: v_dual_fmamk_f32 v3, v3, 0xb2a5705f, v5 :: v_dual_sub_f32 v4, v4, v6
    dd 0x7e0a1106    ; 072c8: v_cvt_i32_f32_e32 v5, v6
    dd 0xbf870092    ; 072cc: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06060704    ; 072d0: v_add_f32_e32 v3, v4, v3
    dd 0x7e064b03    ; 072d4: v_exp_f32_e32 v3, v3
    dd 0x7e000000    ; 072d8: v_nop
    dd 0xbf870095    ; 072dc: s_delay_alu instid0(TRANS32_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd71c0003, 0x02020b03    ; 072e0: v_ldexp_f32 v3, v3, v5
    dd 0x02060680    ; 072e8: v_cndmask_b32_e32 v3, 0, v3, vcc_lo
    dd 0xbf870091    ; 072ec: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010003, 0x000a06ff, 0x7f800000    ; 072f0: v_cndmask_b32_e64 v3, 0x7f800000, v3, s2
    dd 0x060606f2    ; 072fc: v_add_f32_e32 v3, 1.0, v3
    dd 0xbf8702a1    ; 07300: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(TRANS32_DEP_1)
    dd 0x7e065503    ; 07304: v_rcp_f32_e32 v3, v3
    dd 0x7e000000    ; 07308: v_nop
    dd 0x06080607    ; 0730c: v_add_f32_e32 v4, s7, v3
    dd 0x8c7e047e    ; 07310: s_or_b32 exec_lo, exec_lo, s4
    dd 0x7e5a0280    ; 07314: v_mov_b32_e32 v45, 0
    dd 0xbf870001    ; 07318: s_delay_alu instid0(VALU_DEP_1)
    dd 0x500c5900    ; 0731c: v_add_nc_u64_e32 v[6:7], v[0:1], v[44:45]
    dd 0xbf880f9f    ; 07320: s_wait_alu depctr_va_vdst(0)
    dd 0xee06807c, 0x02000000, 0x00000006    ; 07324: global_store_b32 v[6:7], v4, off
    dd 0xbfc50000    ; 07330: s_wait_xcnt 0x0
    dd 0x8c7e037e    ; 07334: s_or_b32 exec_lo, exec_lo, s3
    dd 0x10040532    ; 07338: v_mul_f32_e32 v2, v50, v2
    dd 0xf4100040, 0xf80000c8    ; 0733c: s_load_b32 s1, s[0:1], 0xc8 nv
    dd 0xbe820080    ; 07344: s_mov_b32 s2, 0
    dd 0xbf870091    ; 07348: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x1004052a    ; 0734c: v_mul_f32_e32 v2, v42, v2
    dd 0x06040534    ; 07350: v_add_f32_e32 v2, v52, v2
    dd 0xbf870001    ; 07354: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7e0602fa, 0xff000002    ; 07358: v_mov_b32_dpp v3, v2 quad_perm:[0,0,0,0] row_mask:0xf bank_mask:0xf
    dd 0xbf88ff83    ; 07360: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e0802fa, 0xff005502    ; 07364: v_mov_b32_dpp v4, v2 quad_perm:[1,1,1,1] row_mask:0xf bank_mask:0xf
    dd 0x7e0a02fa, 0xff00aa02    ; 0736c: v_mov_b32_dpp v5, v2 quad_perm:[2,2,2,2] row_mask:0xf bank_mask:0xf
    dd 0x7e0c02fa, 0xff00ff02    ; 07374: v_mov_b32_dpp v6, v2 quad_perm:[3,3,3,3] row_mask:0xf bank_mask:0xf
    dd 0xbfc70000    ; 0737c: s_wait_kmcnt 0x0
    dd 0xbf048101    ; 07380: s_cmp_lt_i32 s1, 1
    dd 0xbf870092    ; 07384: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd62a0003, 0x04160903    ; 07388: v_max3_num_f32 v3, v3, v4, v5
    dd 0x2c060d03    ; 07390: v_max_num_f32_e32 v3, v3, v6
    dd 0xbf870091    ; 07394: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x08040702    ; 07398: v_sub_f32_e32 v2, v2, v3
    dd 0x100604ff, 0x3fb8aa3b    ; 0739c: v_mul_f32_e32 v3, 0x3fb8aa3b, v2
    dd 0x7c3604ff, 0xc2ce8ed0    ; 073a4: v_cmp_ngt_f32_e32 vcc_lo, 0xc2ce8ed0, v2
    dd 0xd41e0000, 0x020204ff, 0x42b17218    ; 073ac: v_cmp_nlt_f32_e64 s0, 0x42b17218, v2
    dd 0xbf8700a3    ; 073b8: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd6130004, 0x840dff02, 0x3fb8aa3b    ; 073bc: v_fma_f32 v4, v2, 0x3fb8aa3b, -v3
    dd 0x7e0a4703    ; 073c8: v_rndne_f32_e32 v5, v3
    dd 0xc88a0902, 0x02020b03, 0x32a5705f    ; 073cc: v_dual_fmamk_f32 v2, v2, 0x32a5705f, v4 :: v_dual_sub_f32 v3, v3, v5
    dd 0x7e081105    ; 073d8: v_cvt_i32_f32_e32 v4, v5
    dd 0xbf870092    ; 073dc: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06040503    ; 073e0: v_add_f32_e32 v2, v3, v2
    dd 0x7e044b02    ; 073e4: v_exp_f32_e32 v2, v2
    dd 0x7e000000    ; 073e8: v_nop
    dd 0xbf870095    ; 073ec: s_delay_alu instid0(TRANS32_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd71c0002, 0x02020902    ; 073f0: v_ldexp_f32 v2, v2, v4
    dd 0x02040480    ; 073f8: v_cndmask_b32_e32 v2, 0, v2, vcc_lo
    dd 0xbf870091    ; 073fc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010002, 0x000204ff, 0x7f800000    ; 07400: v_cndmask_b32_e64 v2, 0x7f800000, v2, s0
    dd 0x7e0602fa, 0xff000002    ; 0740c: v_mov_b32_dpp v3, v2 quad_perm:[0,0,0,0] row_mask:0xf bank_mask:0xf
    dd 0x7e0802fa, 0xff005502    ; 07414: v_mov_b32_dpp v4, v2 quad_perm:[1,1,1,1] row_mask:0xf bank_mask:0xf
    dd 0x7e0a02fa, 0xff00aa02    ; 0741c: v_mov_b32_dpp v5, v2 quad_perm:[2,2,2,2] row_mask:0xf bank_mask:0xf
    dd 0x7e0c02fa, 0xff00ff02    ; 07424: v_mov_b32_dpp v6, v2 quad_perm:[3,3,3,3] row_mask:0xf bank_mask:0xf
    dd 0xbf870093    ; 0742c: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06060903    ; 07430: v_add_f32_e32 v3, v3, v4
    dd 0x06060b03    ; 07434: v_add_f32_e32 v3, v3, v5
    dd 0xbf870091    ; 07438: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06060d03    ; 0743c: v_add_f32_e32 v3, v3, v6
    dd 0x7e065503    ; 07440: v_rcp_f32_e32 v3, v3
    dd 0x7e000000    ; 07444: v_nop
    dd 0xbf870095    ; 07448: s_delay_alu instid0(TRANS32_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x10040702    ; 0744c: v_mul_f32_e32 v2, v2, v3
    dd 0x06040407    ; 07450: v_add_f32_e32 v2, s7, v2
    dd 0xbfa10028    ; 07454: s_cbranch_scc0 40
    dd 0x7e5a0280    ; 07458: v_mov_b32_e32 v45, 0
    dd 0xbf870001    ; 0745c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x50005900    ; 07460: v_add_nc_u64_e32 v[0:1], v[0:1], v[44:45]
    dd 0xbf880f9f    ; 07464: s_wait_alu depctr_va_vdst(0)
    dd 0xee06807c, 0x01000000, 0x00002000    ; 07468: global_store_b32 v[0:1], v2, off offset:32
    dd 0xbfb60003    ; 07474: s_sendmsg sendmsg(MSG_DEALLOC_VGPRS)
    dd 0xbfb00000    ; 07478: s_endpgm
    dd 0xbf870141    ; 0747c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_2)
    dd 0xca100102, 0x03040102    ; 07480: v_dual_mov_b32 v3, v2 :: v_dual_mov_b32 v4, v2
    dd 0x81028102    ; 07488: s_add_co_i32 s2, s2, 1
    dd 0x7e0a0302    ; 0748c: v_mov_b32_e32 v5, v2
    dd 0xbf060201    ; 07490: s_cmp_eq_u32 s1, s2
    dd 0xd65b0003, 0x03fdff03, 0x32103210    ; 07494: v_permlane16_b32 v3, v3, 0x32103210, 0x32103210
    dd 0xd65b0004, 0x03fdff04, 0x76547654    ; 074a0: v_permlane16_b32 v4, v4, 0x76547654, 0x76547654
    dd 0x7e0c0302    ; 074ac: v_mov_b32_e32 v6, v2
    dd 0xd65b0005, 0x03fdff05, 0xba98ba98    ; 074b0: v_permlane16_b32 v5, v5, 0xba98ba98, 0xba98ba98
    dd 0xbf870193    ; 074bc: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x06060903    ; 074c0: v_add_f32_e32 v3, v3, v4
    dd 0xd65b0006, 0x03fdff06, 0xfedcfedc    ; 074c4: v_permlane16_b32 v6, v6, 0xfedcfedc, 0xfedcfedc
    dd 0xbf870092    ; 074d0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06060b03    ; 074d4: v_add_f32_e32 v3, v3, v5
    dd 0x06060d03    ; 074d8: v_add_f32_e32 v3, v3, v6
    dd 0xbf870091    ; 074dc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06060607    ; 074e0: v_add_f32_e32 v3, s7, v3
    dd 0x7e065503    ; 074e4: v_rcp_f32_e32 v3, v3
    dd 0x7e000000    ; 074e8: v_nop
    dd 0xbf870005    ; 074ec: s_delay_alu instid0(TRANS32_DEP_1)
    dd 0x10040702    ; 074f0: v_mul_f32_e32 v2, v2, v3
    dd 0xbfa2ffd8    ; 074f4: s_cbranch_scc1 65496
    dd 0xbf068002    ; 074f8: s_cmp_eq_u32 s2, 0
    dd 0xbfa2ffdf    ; 074fc: s_cbranch_scc1 65503
    dd 0xbf8701c1    ; 07500: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_3)
    dd 0x7e0602fa, 0xff000002    ; 07504: v_mov_b32_dpp v3, v2 quad_perm:[0,0,0,0] row_mask:0xf bank_mask:0xf
    dd 0x7e0802fa, 0xff005502    ; 0750c: v_mov_b32_dpp v4, v2 quad_perm:[1,1,1,1] row_mask:0xf bank_mask:0xf
    dd 0x7e0a02fa, 0xff00aa02    ; 07514: v_mov_b32_dpp v5, v2 quad_perm:[2,2,2,2] row_mask:0xf bank_mask:0xf
    dd 0x7e0c02fa, 0xff00ff02    ; 0751c: v_mov_b32_dpp v6, v2 quad_perm:[3,3,3,3] row_mask:0xf bank_mask:0xf
    dd 0x06060903    ; 07524: v_add_f32_e32 v3, v3, v4
    dd 0xbf870091    ; 07528: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06060b03    ; 0752c: v_add_f32_e32 v3, v3, v5
    dd 0x06060d03    ; 07530: v_add_f32_e32 v3, v3, v6
    dd 0xbf870091    ; 07534: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06060607    ; 07538: v_add_f32_e32 v3, s7, v3
    dd 0x7e065503    ; 0753c: v_rcp_f32_e32 v3, v3
    dd 0x7e000000    ; 07540: v_nop
    dd 0xbf870005    ; 07544: s_delay_alu instid0(TRANS32_DEP_1)
    dd 0x10040702    ; 07548: v_mul_f32_e32 v2, v2, v3
    dd 0xbfa0ffcb    ; 0754c: s_branch 65483
    dd 0xbe9c0004    ; 07550: s_mov_b32 s28, s4
    dd 0xbea40006    ; 07554: s_mov_b32 s36, s6
    dd 0xbea6001e    ; 07558: s_mov_b32 s38, s30
    dd 0xbea7001f    ; 0755c: s_mov_b32 s39, s31
    dd 0xbea80008    ; 07560: s_mov_b32 s40, s8
    dd 0xbe8500ff, 0x00100001    ; 07564: s_mov_b32 s5, 0x100001
    dd 0xbeaa001e    ; 0756c: s_mov_b32 s42, s30
    dd 0xbe8300c1    ; 07570: s_mov_b32 s3, -1
    dd 0xbeab001f    ; 07574: s_mov_b32 s43, s31
    dd 0xbf883f9f    ; 07578: s_wait_alu depctr_va_vdst(3)
    dd 0xc405c07c, 0x408c383e, 0x00000042    ; 0757c: buffer_load_b128 v[62:65], v66, s[28:31], null offen scope:SCOPE_SYS
    dd 0xc405c07c, 0x408c4832, 0x00000042    ; 07588: buffer_load_b128 v[50:53], v66, s[36:39], null offen scope:SCOPE_SYS
    dd 0xbf882f9f    ; 07594: s_wait_alu depctr_va_vdst(2)
    dd 0xc405c07c, 0x408c502e, 0x00000042    ; 07598: buffer_load_b128 v[46:49], v66, s[40:43], null offen scope:SCOPE_SYS
    dd 0xc405c07c, 0x408c580a, 0x00000042    ; 075a4: buffer_load_b128 v[10:13], v66, s[44:47], null offen scope:SCOPE_SYS
    dd 0xbfc00002    ; 075b0: s_wait_loadcnt 0x2
    dd 0xcc084043, 0x1a02653e    ; 075b4: v_pk_min_i16 v67, v62, v50
    dd 0xbfc00000    ; 075bc: s_wait_loadcnt 0x0
    dd 0xbf870091    ; 075c0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcc314043, 0x1c2a5d43    ; 075c4: v_pk_min3_i16 v67, v67, v46, v10
    dd 0x7c7486ff, 0xffff8000    ; 075cc: v_cmp_eq_u16_e32 vcc_lo, 0x8000, v67.l
    dd 0xbf870002    ; 075d4: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd43a1002, 0x020286ff, 0xffff8000    ; 075d8: v_cmp_eq_u16_e64 s2, 0x8000, v67.h op_sel:[0,1,0]
    dd 0x8c6a026a    ; 075e4: s_or_b32 vcc_lo, vcc_lo, s2
    dd 0xbfa30005    ; 075e8: s_cbranch_vccz 5
    dd 0x8105c105    ; 075ec: s_add_co_i32 s5, s5, -1
    dd 0xbf870009    ; 075f0: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbf068005    ; 075f4: s_cmp_eq_u32 s5, 0
    dd 0xbfa1ffdf    ; 075f8: s_cbranch_scc0 65503
    dd 0xbe830080    ; 075fc: s_mov_b32 s3, 0
    dd 0xbf870009    ; 07600: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b6a037e    ; 07604: s_and_b32 vcc_lo, exec_lo, s3
    dd 0xbfa4e35f    ; 07608: s_cbranch_vccnz 58207
    dd 0x8b6a147e    ; 0760c: s_and_b32 vcc_lo, exec_lo, s20
    dd 0xbfa4e35d    ; 07610: s_cbranch_vccnz 58205
    dd 0xca100080, 0x43440081    ; 07614: v_dual_mov_b32 v67, 0 :: v_dual_mov_b32 v68, 1
    dd 0xbf880f9f    ; 0761c: s_wait_alu depctr_va_vdst(0)
    dd 0xee068042, 0x220c0000, 0x00000043    ; 07620: global_store_b32 v67, v68, s[66:67] scope:SCOPE_SYS
    dd 0xbfa0e356    ; 0762c: s_branch 58198
    dd 0xbe9c0004    ; 07630: s_mov_b32 s28, s4
    dd 0xbe8e01ff, 0x00ffffff    ; 07634: s_mov_b64 s[14:15], 0xffffff
    dd 0xbea40006    ; 0763c: s_mov_b32 s36, s6
    dd 0xbea80008    ; 07640: s_mov_b32 s40, s8
    dd 0xbe9e01ff, 0x00ffffff    ; 07644: s_mov_b64 s[30:31], 0xffffff
    dd 0x8c8cfe0a, 0x00000000, 0xfe000000    ; 0764c: s_or_b64 s[12:13], s[10:11], 0xfe00000000000000
    dd 0xbea6001e    ; 07658: s_mov_b32 s38, s30
    dd 0xbea7001f    ; 0765c: s_mov_b32 s39, s31
    dd 0xbe8900ff, 0x00100001    ; 07660: s_mov_b32 s9, 0x100001
    dd 0xbeaa001e    ; 07668: s_mov_b32 s42, s30
    dd 0xbe8500c1    ; 0766c: s_mov_b32 s5, -1
    dd 0xbeab001f    ; 07670: s_mov_b32 s43, s31
    dd 0xbf883f9f    ; 07674: s_wait_alu depctr_va_vdst(3)
    dd 0xc405c07c, 0x408c3822, 0x00000001    ; 07678: buffer_load_b128 v[34:37], v1, s[28:31], null offen scope:SCOPE_SYS
    dd 0xc405c07c, 0x408c4816, 0x00000001    ; 07684: buffer_load_b128 v[22:25], v1, s[36:39], null offen scope:SCOPE_SYS
    dd 0xbf882f9f    ; 07690: s_wait_alu depctr_va_vdst(2)
    dd 0xc405c07c, 0x408c5006, 0x00000001    ; 07694: buffer_load_b128 v[6:9], v1, s[40:43], null offen scope:SCOPE_SYS
    dd 0xc405c07c, 0x408c1802, 0x00000001    ; 076a0: buffer_load_b128 v[2:5], v1, s[12:15], null offen scope:SCOPE_SYS
    dd 0xbfc00002    ; 076ac: s_wait_loadcnt 0x2
    dd 0xcc084026, 0x1a022d22    ; 076b0: v_pk_min_i16 v38, v34, v22
    dd 0xbfc00000    ; 076b8: s_wait_loadcnt 0x0
    dd 0xbf870091    ; 076bc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcc314026, 0x1c0a0d26    ; 076c0: v_pk_min3_i16 v38, v38, v6, v2
    dd 0x7c744cff, 0xffff8000    ; 076c8: v_cmp_eq_u16_e32 vcc_lo, 0x8000, v38.l
    dd 0xbf870002    ; 076d0: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd43a1002, 0x02024cff, 0xffff8000    ; 076d4: v_cmp_eq_u16_e64 s2, 0x8000, v38.h op_sel:[0,1,0]
    dd 0x8c6a026a    ; 076e0: s_or_b32 vcc_lo, vcc_lo, s2
    dd 0xbfa30005    ; 076e4: s_cbranch_vccz 5
    dd 0x8109c109    ; 076e8: s_add_co_i32 s9, s9, -1
    dd 0xbf870009    ; 076ec: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbf068009    ; 076f0: s_cmp_eq_u32 s9, 0
    dd 0xbfa1ffdf    ; 076f4: s_cbranch_scc0 65503
    dd 0xbe850080    ; 076f8: s_mov_b32 s5, 0
    dd 0xbf870009    ; 076fc: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b6a057e    ; 07700: s_and_b32 vcc_lo, exec_lo, s5
    dd 0xbfa4e7f2    ; 07704: s_cbranch_vccnz 59378
    dd 0x8b6a147e    ; 07708: s_and_b32 vcc_lo, exec_lo, s20
    dd 0xbfa4e7f0    ; 0770c: s_cbranch_vccnz 59376
    dd 0xca100080, 0x26260081    ; 07710: v_dual_mov_b32 v38, 0 :: v_dual_mov_b32 v39, 1
    dd 0xbf880f9f    ; 07718: s_wait_alu depctr_va_vdst(0)
    dd 0xee068042, 0x138c0000, 0x00000026    ; 0771c: global_store_b32 v38, v39, s[66:67] scope:SCOPE_SYS
    dd 0xbfa0e7e9    ; 07728: s_branch 59369
    dd 0xbe9c0004    ; 0772c: s_mov_b32 s28, s4
    dd 0xbea40006    ; 07730: s_mov_b32 s36, s6
    dd 0xbea6001e    ; 07734: s_mov_b32 s38, s30
    dd 0xbea7001f    ; 07738: s_mov_b32 s39, s31
    dd 0xbea80008    ; 0773c: s_mov_b32 s40, s8
    dd 0xbe9000ff, 0x00100001    ; 07740: s_mov_b32 s16, 0x100001
    dd 0xbeaa001e    ; 07748: s_mov_b32 s42, s30
    dd 0xbe8900c1    ; 0774c: s_mov_b32 s9, -1
    dd 0xbeab001f    ; 07750: s_mov_b32 s43, s31
    dd 0xbf883f9f    ; 07754: s_wait_alu depctr_va_vdst(3)
    dd 0xc405c07c, 0x408c384a, 0x00000003    ; 07758: buffer_load_b128 v[74:77], v3, s[28:31], null offen scope:SCOPE_SYS
    dd 0xc405c07c, 0x408c4846, 0x00000003    ; 07764: buffer_load_b128 v[70:73], v3, s[36:39], null offen scope:SCOPE_SYS
    dd 0xbf882f9f    ; 07770: s_wait_alu depctr_va_vdst(2)
    dd 0xc405c07c, 0x408c5042, 0x00000003    ; 07774: buffer_load_b128 v[66:69], v3, s[40:43], null offen scope:SCOPE_SYS
    dd 0xc405c07c, 0x408c183e, 0x00000003    ; 07780: buffer_load_b128 v[62:65], v3, s[12:15], null offen scope:SCOPE_SYS
    dd 0xbfc00002    ; 0778c: s_wait_loadcnt 0x2
    dd 0xcc084008, 0x1a028d4a    ; 07790: v_pk_min_i16 v8, v74, v70
    dd 0xbfc00000    ; 07798: s_wait_loadcnt 0x0
    dd 0xbf870091    ; 0779c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcc314008, 0x1cfa8508    ; 077a0: v_pk_min3_i16 v8, v8, v66, v62
    dd 0x7c7410ff, 0xffff8000    ; 077a8: v_cmp_eq_u16_e32 vcc_lo, 0x8000, v8.l
    dd 0xbf870002    ; 077b0: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd43a1002, 0x020210ff, 0xffff8000    ; 077b4: v_cmp_eq_u16_e64 s2, 0x8000, v8.h op_sel:[0,1,0]
    dd 0x8c6a026a    ; 077c0: s_or_b32 vcc_lo, vcc_lo, s2
    dd 0xbfa30005    ; 077c4: s_cbranch_vccz 5
    dd 0x8110c110    ; 077c8: s_add_co_i32 s16, s16, -1
    dd 0xbf870009    ; 077cc: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbf068010    ; 077d0: s_cmp_eq_u32 s16, 0
    dd 0xbfa1ffdf    ; 077d4: s_cbranch_scc0 65503
    dd 0xbe890080    ; 077d8: s_mov_b32 s9, 0
    dd 0xbf870009    ; 077dc: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b6a097e    ; 077e0: s_and_b32 vcc_lo, exec_lo, s9
    dd 0xbfa4ece3    ; 077e4: s_cbranch_vccnz 60643
    dd 0x8b6a147e    ; 077e8: s_and_b32 vcc_lo, exec_lo, s20
    dd 0xbfa4ece1    ; 077ec: s_cbranch_vccnz 60641
    dd 0xca100080, 0x08080081    ; 077f0: v_dual_mov_b32 v8, 0 :: v_dual_mov_b32 v9, 1
    dd 0xbf880f9f    ; 077f8: s_wait_alu depctr_va_vdst(0)
    dd 0xee068042, 0x048c0000, 0x00000008    ; 077fc: global_store_b32 v8, v9, s[66:67] scope:SCOPE_SYS
    dd 0xbfa0ecda    ; 07808: s_branch 60634
    dd 0xbe9c0004    ; 0780c: s_mov_b32 s28, s4
    dd 0xbe8e01ff, 0x00ffffff    ; 07810: s_mov_b64 s[14:15], 0xffffff
    dd 0xbea40006    ; 07818: s_mov_b32 s36, s6
    dd 0xbea80008    ; 0781c: s_mov_b32 s40, s8
    dd 0xbe9e01ff, 0x00ffffff    ; 07820: s_mov_b64 s[30:31], 0xffffff
    dd 0x8c8cfe0a, 0x00000000, 0xfe000000    ; 07828: s_or_b64 s[12:13], s[10:11], 0xfe00000000000000
    dd 0xbea6001e    ; 07834: s_mov_b32 s38, s30
    dd 0xbea7001f    ; 07838: s_mov_b32 s39, s31
    dd 0xbe8900ff, 0x00100001    ; 0783c: s_mov_b32 s9, 0x100001
    dd 0xbeaa001e    ; 07844: s_mov_b32 s42, s30
    dd 0xbe8500c1    ; 07848: s_mov_b32 s5, -1
    dd 0xbeab001f    ; 0784c: s_mov_b32 s43, s31
    dd 0xbf883f9f    ; 07850: s_wait_alu depctr_va_vdst(3)
    dd 0xc405c07c, 0x408c382e, 0x00000085    ; 07854: buffer_load_b128 v[46:49], v133, s[28:31], null offen scope:SCOPE_SYS
    dd 0xc405c07c, 0x408c482a, 0x00000085    ; 07860: buffer_load_b128 v[42:45], v133, s[36:39], null offen scope:SCOPE_SYS
    dd 0xbf882f9f    ; 0786c: s_wait_alu depctr_va_vdst(2)
    dd 0xc405c07c, 0x408c5026, 0x00000085    ; 07870: buffer_load_b128 v[38:41], v133, s[40:43], null offen scope:SCOPE_SYS
    dd 0xc405c07c, 0x408c1822, 0x00000085    ; 0787c: buffer_load_b128 v[34:37], v133, s[12:15], null offen scope:SCOPE_SYS
    dd 0xbfc00002    ; 07888: s_wait_loadcnt 0x2
    dd 0xcc084009, 0x1a02552e    ; 0788c: v_pk_min_i16 v9, v46, v42
    dd 0xbfc00000    ; 07894: s_wait_loadcnt 0x0
    dd 0xbf870091    ; 07898: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcc314009, 0x1c8a4d09    ; 0789c: v_pk_min3_i16 v9, v9, v38, v34
    dd 0x7c7412ff, 0xffff8000    ; 078a4: v_cmp_eq_u16_e32 vcc_lo, 0x8000, v9.l
    dd 0xbf870002    ; 078ac: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd43a1002, 0x020212ff, 0xffff8000    ; 078b0: v_cmp_eq_u16_e64 s2, 0x8000, v9.h op_sel:[0,1,0]
    dd 0x8c6a026a    ; 078bc: s_or_b32 vcc_lo, vcc_lo, s2
    dd 0xbfa30005    ; 078c0: s_cbranch_vccz 5
    dd 0x8109c109    ; 078c4: s_add_co_i32 s9, s9, -1
    dd 0xbf870009    ; 078c8: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbf068009    ; 078cc: s_cmp_eq_u32 s9, 0
    dd 0xbfa1ffdf    ; 078d0: s_cbranch_scc0 65503
    dd 0xbe850080    ; 078d4: s_mov_b32 s5, 0
    dd 0xbf870009    ; 078d8: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b6a057e    ; 078dc: s_and_b32 vcc_lo, exec_lo, s5
    dd 0xbfa4f158    ; 078e0: s_cbranch_vccnz 61784
    dd 0x8b6a147e    ; 078e4: s_and_b32 vcc_lo, exec_lo, s20
    dd 0xbfa4f156    ; 078e8: s_cbranch_vccnz 61782
    dd 0xca100080, 0x09320081    ; 078ec: v_dual_mov_b32 v9, 0 :: v_dual_mov_b32 v50, 1
    dd 0xbf880f9f    ; 078f4: s_wait_alu depctr_va_vdst(0)
    dd 0xee068042, 0x190c0000, 0x00000009    ; 078f8: global_store_b32 v9, v50, s[66:67] scope:SCOPE_SYS
    dd 0xbfa0f14f    ; 07904: s_branch 61775
