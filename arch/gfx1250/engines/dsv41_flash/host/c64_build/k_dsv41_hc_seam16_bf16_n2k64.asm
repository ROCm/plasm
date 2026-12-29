; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT
; Hyper-connection seam for 385..1024 rows, BF16 mix weights, N 2.
; LDS 122368 B, kernarg 216 B, code 30068 B.
bits 64

    db 0x00, 0xde, 0x01, 0x00, 0x00, 0x00, 0x00, 0x00, 0xd8, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00
    db 0x00, 0x01, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00
    db 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0xb0, 0x0e, 0x00, 0x00
    db 0x0c, 0x00, 0x0f, 0xc0, 0x84, 0x00, 0x00, 0x00, 0x08, 0x04, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00
    times (256 - 64) db 0

    dd 0xb9800641, 0x00000001    ; 00000: s_setreg_imm32_b32 hwreg(HW_REG_WAVE_MODE, 25, 1), 1
    dd 0xbec00180    ; 00008: s_mov_b64 s[64:65], 0
    dd 0x7e000000    ; 0000c: v_nop
    dd 0xee174040, 0x00040000, 0x00000000    ; 00010: global_prefetch_b8 v0, s[64:65] scope:SCOPE_SE
    dd 0xb980081a, 0x00000002    ; 0001c: s_setreg_imm32_b32 hwreg(HW_REG_WAVE_SCHED_MODE, 0, 2), 2
    dd 0xbf850003    ; 00024: s_clause 0x3
    dd 0xf4102080, 0xf8000060    ; 00028: s_load_b64 s[2:3], s[0:1], 0x60 nv
    dd 0xf4101200, 0xf80000bc    ; 00030: s_load_b32 s72, s[0:1], 0xbc nv
    dd 0xf4101000, 0xf80000b0    ; 00038: s_load_b32 s64, s[0:1], 0xb0 nv
    dd 0xf4104600, 0xf8000040    ; 00040: s_load_b128 s[24:27], s[0:1], 0x40 nv
    dd 0x8b0f8f72    ; 00048: s_and_b32 s15, ttmp6, 15
    dd 0x9304ff72, 0x0004000c    ; 0004c: s_bfe_u32 s4, ttmp6, 0x4000c
    dd 0xbe940081    ; 00054: s_mov_b32 s20, 1
    dd 0xbe930080    ; 00058: s_mov_b32 s19, 0
    dd 0xb892199c    ; 0005c: s_getreg_b32 s18, hwreg(HW_REG_IB_STS2, 6, 4)
    dd 0xbe9100ff, 0x0000a000    ; 00060: s_mov_b32 s17, 0xa000
    dd 0xbe900098    ; 00068: s_mov_b32 s16, 24
    dd 0xbe8e00ff, 0x00180000    ; 0006c: s_mov_b32 s14, 0x180000
    dd 0xbe8d00ff, 0x00800000    ; 00074: s_mov_b32 s13, 0x800000
    dd 0xbe8c00ff, 0x07100000    ; 0007c: s_mov_b32 s12, 0x7100000
    dd 0xbeae01ff, 0x00ffffff    ; 00084: s_mov_b64 s[46:47], 0xffffff
    dd 0xbe9e01ff, 0x00ffffff    ; 0008c: s_mov_b64 s[30:31], 0xffffff
    dd 0x81048104    ; 00094: s_add_co_i32 s4, s4, 1
    dd 0xf4102f00, 0xf80000d0    ; 00098: s_load_b64 s[60:61], s[0:1], 0xd0 nv
    dd 0x96150475    ; 000a0: s_mul_i32 s21, ttmp9, s4
    dd 0xf4106100, 0xf8000000    ; 000a4: s_load_b256 s[4:11], s[0:1], 0x0 nv
    dd 0x8115150f    ; 000ac: s_add_co_i32 s21, s15, s21
    dd 0xf4102e80, 0xf8000050    ; 000b0: s_load_b64 s[58:59], s[0:1], 0x50 nv
    dd 0xbe8f000d    ; 000b8: s_mov_b32 s15, s13
    dd 0xbeb40014    ; 000bc: s_mov_b32 s52, s20
    dd 0xbea70013    ; 000c0: s_mov_b32 s39, s19
    dd 0xbeab0013    ; 000c4: s_mov_b32 s43, s19
    dd 0xbeb30013    ; 000c8: s_mov_b32 s51, s19
    dd 0x7e2c0500    ; 000cc: v_readfirstlane_b32 s22, v0
    dd 0x36c8009f    ; 000d0: v_and_b32_e32 v100, 31, v0
    dd 0x85478516    ; 000d4: s_lshr_b32 s71, s22, 5
    dd 0xbf068012    ; 000d8: s_cmp_eq_u32 s18, 0
    dd 0x9612ff47, 0x00001b00    ; 000dc: s_mul_i32 s18, s71, 0x1b00
    dd 0x98171575    ; 000e4: s_cselect_b32 s23, ttmp9, s21
    dd 0x85498716    ; 000e8: s_lshr_b32 s73, s22, 7
    dd 0x931cff16, 0x00020005    ; 000ec: s_bfe_u32 s28, s22, 0x20005
    dd 0x841d8116    ; 000f4: s_lshl_b32 s29, s22, 1
    dd 0x85168316    ; 000f8: s_lshr_b32 s22, s22, 3
    dd 0x8115ff12, 0x00010200    ; 000fc: s_add_co_i32 s21, s18, 0x10200
    dd 0x8135ff12, 0x00010f80    ; 00104: s_add_co_i32 s53, s18, 0x10f80
    dd 0x96a1ff17, 0xcccccccd    ; 0010c: s_mul_hi_u32 s33, s23, 0xcccccccd
    dd 0x9612ff1c, 0x00001400    ; 00114: s_mul_i32 s18, s28, 0x1400
    dd 0x8b1cff1d, 0x00000100    ; 0011c: s_and_b32 s28, s29, 0x100
    dd 0x841d8849    ; 00124: s_lshl_b32 s29, s73, 8
    dd 0x8b4a8c16    ; 00128: s_and_b32 s74, s22, 12
    dd 0x85168321    ; 0012c: s_lshr_b32 s22, s33, 3
    dd 0xbfc70000    ; 00130: s_wait_kmcnt 0x0
    dd 0x8141c148    ; 00134: s_add_co_i32 s65, s72, -1
    dd 0x96218a16    ; 00138: s_mul_i32 s33, s22, 10
    dd 0x84458416    ; 0013c: s_lshl_b32 s69, s22, 4
    dd 0x81c62117    ; 00140: s_sub_co_i32 s70, s23, s33
    dd 0x8c21454a    ; 00144: s_or_b32 s33, s74, s69
    dd 0x84178946    ; 00148: s_lshl_b32 s23, s70, 9
    dd 0xbea40006    ; 0014c: s_mov_b32 s36, s6
    dd 0x8c16171c    ; 00150: s_or_b32 s22, s28, s23
    dd 0x8c22171d    ; 00154: s_or_b32 s34, s29, s23
    dd 0x86179f16    ; 00158: s_ashr_i32 s23, s22, 31
    dd 0xbea80008    ; 0015c: s_mov_b32 s40, s8
    dd 0xa9961612    ; 00160: s_add_nc_u64 s[22:23], s[18:19], s[22:23]
    dd 0xbe9200ff, 0x00010000    ; 00164: s_mov_b32 s18, 0x10000
    dd 0x84968116    ; 0016c: s_lshl_b64 s[22:23], s[22:23], 1
    dd 0x309cc884    ; 00170: v_lshlrev_b32_e32 v78, 4, v100
    dd 0xa9b80216    ; 00174: s_add_nc_u64 s[56:57], s[22:23], s[2:3]
    dd 0xbf870009    ; 00178: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b02ff39, 0x01ffffff    ; 0017c: s_and_b32 s2, s57, 0x1ffffff
    dd 0xa9b6ff38, 0x00000080    ; 00184: s_add_nc_u64 s[54:55], s[56:57], 0x80
    dd 0x8c17ff02, 0x80000000    ; 0018c: s_or_b32 s23, s2, 0x80000000
    dd 0x8b02ff37, 0x01ffffff    ; 00194: s_and_b32 s2, s55, 0x1ffffff
    dd 0xbe960038    ; 0019c: s_mov_b32 s22, s56
    dd 0x8c37ff02, 0x80000000    ; 001a0: s_or_b32 s55, s2, 0x80000000
    dd 0xd0710001, 0x7c100000, 0x7c7c0c14    ; 001a8: tensor_load_to_lds s[20:23], s[12:19] th:TH_LOAD_NT
    dd 0x7e000000    ; 001b4: v_nop
    dd 0xbfcb000a    ; 001b8: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c100000, 0x7c7c0c34    ; 001bc: tensor_load_to_lds s[52:55], s[12:19] th:TH_LOAD_NT
    dd 0x7e000000    ; 001c8: v_nop
    dd 0xbf044821    ; 001cc: s_cmp_lt_i32 s33, s72
    dd 0xbe9200ff, 0x00ffffff    ; 001d0: s_mov_b32 s18, 0xffffff
    dd 0x984480c1    ; 001d8: s_cselect_b32 s68, -1, 0
    dd 0x89364121    ; 001dc: s_min_i32 s54, s33, s65
    dd 0x8c0e8121    ; 001e0: s_or_b32 s14, s33, 1
    dd 0x86239f22    ; 001e4: s_ashr_i32 s35, s34, 31
    dd 0x8934410e    ; 001e8: s_min_i32 s52, s14, s65
    dd 0x96024036    ; 001ec: s_mul_i32 s2, s54, s64
    dd 0xbf10803c    ; 001f0: s_cmp_eq_u64 s[60:61], 0
    dd 0x96034034    ; 001f4: s_mul_i32 s3, s52, s64
    dd 0x981480c1    ; 001f8: s_cselect_b32 s20, -1, 0
    dd 0x86379f36    ; 001fc: s_ashr_i32 s55, s54, 31
    dd 0x810f2202    ; 00200: s_add_co_i32 s15, s2, s34
    dd 0x8c1dff05, 0xfe000000    ; 00204: s_or_b32 s29, s5, 0xfe000000
    dd 0x8c25ff07, 0xfe000000    ; 0020c: s_or_b32 s37, s7, 0xfe000000
    dd 0x8c29ff09, 0xfe000000    ; 00214: s_or_b32 s41, s9, 0xfe000000
    dd 0x8cacfe0a, 0x00000000, 0xfe000000    ; 0021c: s_or_b64 s[44:45], s[10:11], 0xfe00000000000000
    dd 0xbe900004    ; 00228: s_mov_b32 s16, s4
    dd 0x86359f34    ; 0022c: s_ashr_i32 s53, s52, 31
    dd 0xbea60012    ; 00230: s_mov_b32 s38, s18
    dd 0x81052203    ; 00234: s_add_co_i32 s5, s3, s34
    dd 0xbeaa0012    ; 00238: s_mov_b32 s42, s18
    dd 0xaa82ff36, 0x00005000    ; 0023c: s_mul_u64 s[2:3], s[54:55], 0x5000
    dd 0xbeb20012    ; 00244: s_mov_b32 s50, s18
    dd 0xaa8cff34, 0x00005000    ; 00248: s_mul_u64 s[12:13], s[52:53], 0x5000
    dd 0xbe91001d    ; 00250: s_mov_b32 s17, s29
    dd 0xbeb0002c    ; 00254: s_mov_b32 s48, s44
    dd 0xa9822202    ; 00258: s_add_nc_u64 s[2:3], s[2:3], s[34:35]
    dd 0xbeb1002d    ; 0025c: s_mov_b32 s49, s45
    dd 0xa996220c    ; 00260: s_add_nc_u64 s[22:23], s[12:13], s[34:35]
    dd 0x848c8102    ; 00264: s_lshl_b64 s[12:13], s[2:3], 1
    dd 0x84be8116    ; 00268: s_lshl_b64 s[62:63], s[22:23], 1
    dd 0xbf034821    ; 0026c: s_cmp_ge_i32 s33, s72
    dd 0xd6460042, 0x0539020f    ; 00270: v_lshl_add_u32 v66, s15, 1, v78
    dd 0xa9820c18    ; 00278: s_add_nc_u64 s[2:3], s[24:25], s[12:13]
    dd 0xd6460001, 0x05390205    ; 0027c: v_lshl_add_u32 v1, s5, 1, v78
    dd 0xbf883f9f    ; 00284: s_wait_alu depctr_va_vdst(3)
    dd 0xbf850001    ; 00288: s_clause 0x1
    dd 0xee05c002, 0x00010026, 0x00000064    ; 0028c: global_load_b128 v[38:41], v100, s[2:3] scale_offset
    dd 0xee05c002, 0x0001002a, 0x00780064    ; 00298: global_load_b128 v[42:45], v100, s[2:3] offset:30720 scale_offset
    dd 0xbf881f9f    ; 002a4: s_wait_alu depctr_va_vdst(1)
    dd 0xc405c07c, 0x408c203e, 0x00000042    ; 002a8: buffer_load_b128 v[62:65], v66, s[16:19], null offen scope:SCOPE_SYS
    dd 0xc405c07c, 0x408c4832, 0x00000042    ; 002b4: buffer_load_b128 v[50:53], v66, s[36:39], null offen scope:SCOPE_SYS
    dd 0xc405c07c, 0x408c502e, 0x00000042    ; 002c0: buffer_load_b128 v[46:49], v66, s[40:43], null offen scope:SCOPE_SYS
    dd 0xc405c07c, 0x408c600a, 0x00000042    ; 002cc: buffer_load_b128 v[10:13], v66, s[48:51], null offen scope:SCOPE_SYS
    dd 0xbf880f9f    ; 002d8: s_wait_alu depctr_va_vdst(0)
    dd 0xc405c07c, 0x408c2022, 0x00000001    ; 002dc: buffer_load_b128 v[34:37], v1, s[16:19], null offen scope:SCOPE_SYS
    dd 0xc405c07c, 0x408c4816, 0x00000001    ; 002e8: buffer_load_b128 v[22:25], v1, s[36:39], null offen scope:SCOPE_SYS
    dd 0xc405c07c, 0x408c5006, 0x00000001    ; 002f4: buffer_load_b128 v[6:9], v1, s[40:43], null offen scope:SCOPE_SYS
    dd 0xc405c07c, 0x408c6002, 0x00000001    ; 00300: buffer_load_b128 v[2:5], v1, s[48:51], null offen scope:SCOPE_SYS
    dd 0xbf850001    ; 0030c: s_clause 0x1
    dd 0xee05c002, 0x0001003a, 0x00280064    ; 00310: global_load_b128 v[58:61], v100, s[2:3] offset:10240 scale_offset
    dd 0xee05c002, 0x00010036, 0x00500064    ; 0031c: global_load_b128 v[54:57], v100, s[2:3] offset:20480 scale_offset
    dd 0xbfc50000    ; 00328: s_wait_xcnt 0x0
    dd 0xa9823e18    ; 0032c: s_add_nc_u64 s[2:3], s[24:25], s[62:63]
    dd 0xbf850003    ; 00330: s_clause 0x3
    dd 0xee05c002, 0x0001000e, 0x00000064    ; 00334: global_load_b128 v[14:17], v100, s[2:3] scale_offset
    dd 0xee05c002, 0x0001001a, 0x00280064    ; 00340: global_load_b128 v[26:29], v100, s[2:3] offset:10240 scale_offset
    dd 0xee05c002, 0x00010012, 0x00500064    ; 0034c: global_load_b128 v[18:21], v100, s[2:3] offset:20480 scale_offset
    dd 0xee05c002, 0x0001001e, 0x00780064    ; 00358: global_load_b128 v[30:33], v100, s[2:3] offset:30720 scale_offset
    dd 0xbfa2000f    ; 00364: s_cbranch_scc1 15
    dd 0xbfc0000c    ; 00368: s_wait_loadcnt 0xc
    dd 0xcc084043, 0x1a02653e    ; 0036c: v_pk_min_i16 v67, v62, v50
    dd 0xbfc0000a    ; 00374: s_wait_loadcnt 0xa
    dd 0xbf870091    ; 00378: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcc314043, 0x1c2a5d43    ; 0037c: v_pk_min3_i16 v67, v67, v46, v10
    dd 0x7c7486ff, 0xffff8000    ; 00384: v_cmp_eq_u16_e32 vcc_lo, 0x8000, v67.l
    dd 0xbf870002    ; 0038c: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd43a1002, 0x020286ff, 0xffff8000    ; 00390: v_cmp_eq_u16_e64 s2, 0x8000, v67.h op_sel:[0,1,0]
    dd 0x8c6a026a    ; 0039c: s_or_b32 vcc_lo, vcc_lo, s2
    dd 0xbfa41b86    ; 003a0: s_cbranch_vccnz 7046
    dd 0xf4102080, 0xf8000080    ; 003a4: s_load_b64 s[2:3], s[0:1], 0x80 nv
    dd 0x7e9e0280    ; 003ac: v_mov_b32_e32 v79, 0
    dd 0x8b057e44    ; 003b0: s_and_b32 s5, s68, exec_lo
    dd 0xbfa1001d    ; 003b4: s_cbranch_scc0 29
    dd 0xbe9c0004    ; 003b8: s_mov_b32 s28, s4
    dd 0xbea40006    ; 003bc: s_mov_b32 s36, s6
    dd 0xbea6001e    ; 003c0: s_mov_b32 s38, s30
    dd 0xbea7001f    ; 003c4: s_mov_b32 s39, s31
    dd 0xbea80008    ; 003c8: s_mov_b32 s40, s8
    dd 0xbeaa001e    ; 003cc: s_mov_b32 s42, s30
    dd 0xbeab001f    ; 003d0: s_mov_b32 s43, s31
    dd 0xbe9000ff, 0x80008000    ; 003d4: s_mov_b32 s16, 0x80008000
    dd 0xbf8704b9    ; 003dc: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xbe910010    ; 003e0: s_mov_b32 s17, s16
    dd 0xbe920010    ; 003e4: s_mov_b32 s18, s16
    dd 0xbe930010    ; 003e8: s_mov_b32 s19, s16
    dd 0x7e8c3a12    ; 003ec: v_mov_b64_e32 v[70:71], s[18:19]
    dd 0xbf88ff83    ; 003f0: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e883a10    ; 003f4: v_mov_b64_e32 v[68:69], s[16:17]
    dd 0xbf880f9f    ; 003f8: s_wait_alu depctr_va_vdst(0)
    dd 0xc407407c, 0x408c3844, 0x00000042    ; 003fc: buffer_store_b128 v[68:71], v66, s[28:31], null offen scope:SCOPE_SYS
    dd 0xc407407c, 0x408c4844, 0x00000042    ; 00408: buffer_store_b128 v[68:71], v66, s[36:39], null offen scope:SCOPE_SYS
    dd 0xc407407c, 0x408c5044, 0x00000042    ; 00414: buffer_store_b128 v[68:71], v66, s[40:43], null offen scope:SCOPE_SYS
    dd 0xc407407c, 0x408c5844, 0x00000042    ; 00420: buffer_store_b128 v[68:71], v66, s[44:47], null offen scope:SCOPE_SYS
    dd 0xbfc0000d    ; 0042c: s_wait_loadcnt 0xd
    dd 0xbfc50000    ; 00430: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 00434: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcc3d1042, 0x1a01e53e    ; 00438: v_fma_mix_f32_bf16 v66, v62, 1.0, 0 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d183e, 0x1a01e53e    ; 00440: v_fma_mix_f32_bf16 v62, v62, 1.0, 0 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xbfc00005    ; 00448: s_wait_loadcnt 0x5
    dd 0x30ae7490    ; 0044c: v_lshlrev_b32_e32 v87, 16, v58
    dd 0x30ac4c90    ; 00450: v_lshlrev_b32_e32 v86, 16, v38
    dd 0x30b25490    ; 00454: v_lshlrev_b32_e32 v89, 16, v42
    dd 0xbfc00004    ; 00458: s_wait_loadcnt 0x4
    dd 0x30b06c90    ; 0045c: v_lshlrev_b32_e32 v88, 16, v54
    dd 0x36b674ff, 0xffff0000    ; 00460: v_and_b32_e32 v91, 0xffff0000, v58
    dd 0x36b44cff, 0xffff0000    ; 00468: v_and_b32_e32 v90, 0xffff0000, v38
    dd 0x36ba54ff, 0xffff0000    ; 00470: v_and_b32_e32 v93, 0xffff0000, v42
    dd 0x36b86cff, 0xffff0000    ; 00478: v_and_b32_e32 v92, 0xffff0000, v54
    dd 0xcc3d1026, 0x1a01e53f    ; 00480: v_fma_mix_f32_bf16 v38, v63, 1.0, 0 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d182a, 0x1a01e53f    ; 00488: v_fma_mix_f32_bf16 v42, v63, 1.0, 0 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0x30be7690    ; 00490: v_lshlrev_b32_e32 v95, 16, v59
    dd 0x30bc4e90    ; 00494: v_lshlrev_b32_e32 v94, 16, v39
    dd 0x30c25690    ; 00498: v_lshlrev_b32_e32 v97, 16, v43
    dd 0x30c06e90    ; 0049c: v_lshlrev_b32_e32 v96, 16, v55
    dd 0x36c676ff, 0xffff0000    ; 004a0: v_and_b32_e32 v99, 0xffff0000, v59
    dd 0x36c44eff, 0xffff0000    ; 004a8: v_and_b32_e32 v98, 0xffff0000, v39
    dd 0x36ce56ff, 0xffff0000    ; 004b0: v_and_b32_e32 v103, 0xffff0000, v43
    dd 0x36cc6eff, 0xffff0000    ; 004b8: v_and_b32_e32 v102, 0xffff0000, v55
    dd 0xcc3d1027, 0x1a01e540    ; 004c0: v_fma_mix_f32_bf16 v39, v64, 1.0, 0 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d182b, 0x1a01e540    ; 004c8: v_fma_mix_f32_bf16 v43, v64, 1.0, 0 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0x30d27890    ; 004d0: v_lshlrev_b32_e32 v105, 16, v60
    dd 0x30d05090    ; 004d4: v_lshlrev_b32_e32 v104, 16, v40
    dd 0x30d65890    ; 004d8: v_lshlrev_b32_e32 v107, 16, v44
    dd 0x30d47090    ; 004dc: v_lshlrev_b32_e32 v106, 16, v56
    dd 0x36da78ff, 0xffff0000    ; 004e0: v_and_b32_e32 v109, 0xffff0000, v60
    dd 0x36d850ff, 0xffff0000    ; 004e8: v_and_b32_e32 v108, 0xffff0000, v40
    dd 0x36de58ff, 0xffff0000    ; 004f0: v_and_b32_e32 v111, 0xffff0000, v44
    dd 0x36dc70ff, 0xffff0000    ; 004f8: v_and_b32_e32 v110, 0xffff0000, v56
    dd 0xcc3d1028, 0x1a01e541    ; 00500: v_fma_mix_f32_bf16 v40, v65, 1.0, 0 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d182c, 0x1a01e541    ; 00508: v_fma_mix_f32_bf16 v44, v65, 1.0, 0 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0x30e27a90    ; 00510: v_lshlrev_b32_e32 v113, 16, v61
    dd 0x30e05290    ; 00514: v_lshlrev_b32_e32 v112, 16, v41
    dd 0x30e65a90    ; 00518: v_lshlrev_b32_e32 v115, 16, v45
    dd 0x30e47290    ; 0051c: v_lshlrev_b32_e32 v114, 16, v57
    dd 0x36ea7aff, 0xffff0000    ; 00520: v_and_b32_e32 v117, 0xffff0000, v61
    dd 0x36e852ff, 0xffff0000    ; 00528: v_and_b32_e32 v116, 0xffff0000, v41
    dd 0x36ee5aff, 0xffff0000    ; 00530: v_and_b32_e32 v119, 0xffff0000, v45
    dd 0x36ec72ff, 0xffff0000    ; 00538: v_and_b32_e32 v118, 0xffff0000, v57
    dd 0xcc3d1029, 0x1d09e532    ; 00540: v_fma_mix_f32_bf16 v41, v50, 1.0, v66 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d182d, 0x1cf9e532    ; 00548: v_fma_mix_f32_bf16 v45, v50, 1.0, v62 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1026, 0x1c99e533    ; 00550: v_fma_mix_f32_bf16 v38, v51, 1.0, v38 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d182a, 0x1ca9e533    ; 00558: v_fma_mix_f32_bf16 v42, v51, 1.0, v42 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1027, 0x1c9de534    ; 00560: v_fma_mix_f32_bf16 v39, v52, 1.0, v39 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d182b, 0x1cade534    ; 00568: v_fma_mix_f32_bf16 v43, v52, 1.0, v43 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1028, 0x1ca1e535    ; 00570: v_fma_mix_f32_bf16 v40, v53, 1.0, v40 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d182c, 0x1cb1e535    ; 00578: v_fma_mix_f32_bf16 v44, v53, 1.0, v44 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1029, 0x1ca5e52e    ; 00580: v_fma_mix_f32_bf16 v41, v46, 1.0, v41 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d182d, 0x1cb5e52e    ; 00588: v_fma_mix_f32_bf16 v45, v46, 1.0, v45 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1026, 0x1c99e52f    ; 00590: v_fma_mix_f32_bf16 v38, v47, 1.0, v38 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d182a, 0x1ca9e52f    ; 00598: v_fma_mix_f32_bf16 v42, v47, 1.0, v42 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1027, 0x1c9de530    ; 005a0: v_fma_mix_f32_bf16 v39, v48, 1.0, v39 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d182b, 0x1cade530    ; 005a8: v_fma_mix_f32_bf16 v43, v48, 1.0, v43 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1028, 0x1ca1e531    ; 005b0: v_fma_mix_f32_bf16 v40, v49, 1.0, v40 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d182c, 0x1cb1e531    ; 005b8: v_fma_mix_f32_bf16 v44, v49, 1.0, v44 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1029, 0x1ca5e50a    ; 005c0: v_fma_mix_f32_bf16 v41, v10, 1.0, v41 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d180a, 0x1cb5e50a    ; 005c8: v_fma_mix_f32_bf16 v10, v10, 1.0, v45 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1026, 0x1c99e50b    ; 005d0: v_fma_mix_f32_bf16 v38, v11, 1.0, v38 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d180b, 0x1ca9e50b    ; 005d8: v_fma_mix_f32_bf16 v11, v11, 1.0, v42 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1027, 0x1c9de50c    ; 005e0: v_fma_mix_f32_bf16 v39, v12, 1.0, v39 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d180c, 0x1cade50c    ; 005e8: v_fma_mix_f32_bf16 v12, v12, 1.0, v43 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1028, 0x1ca1e50d    ; 005f0: v_fma_mix_f32_bf16 v40, v13, 1.0, v40 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d180d, 0x1cb1e50d    ; 005f8: v_fma_mix_f32_bf16 v13, v13, 1.0, v44 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xd76d002a, 0x02021529    ; 00600: v_cvt_pk_bf16_f32 v42, v41, v10
    dd 0xd76d002b, 0x02021726    ; 00608: v_cvt_pk_bf16_f32 v43, v38, v11
    dd 0xd76d002c, 0x02021927    ; 00610: v_cvt_pk_bf16_f32 v44, v39, v12
    dd 0x842e8122    ; 00618: s_lshl_b32 s46, s34, 1
    dd 0xd76d002d, 0x02021b28    ; 0061c: v_cvt_pk_bf16_f32 v45, v40, v13
    dd 0xaa90ff36, 0x00000060    ; 00624: s_mul_u64 s[16:17], s[54:55], 0x60
    dd 0xaaacff36, 0x00002800    ; 0062c: s_mul_u64 s[44:45], s[54:55], 0x2800
    dd 0x862f9f2e    ; 00634: s_ashr_i32 s47, s46, 31
    dd 0x8b057e44    ; 00638: s_and_b32 s5, s68, exec_lo
    dd 0xbfc70000    ; 0063c: s_wait_kmcnt 0x0
    dd 0xa9962e02    ; 00640: s_add_nc_u64 s[22:23], s[2:3], s[46:47]
    dd 0xa982103a    ; 00644: s_add_nc_u64 s[2:3], s[58:59], s[16:17]
    dd 0xbf880f9f    ; 00648: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850005    ; 0064c: s_clause 0x5
    dd 0xee05c002, 0x0000000a, 0x0000004f    ; 00650: global_load_b128 v[10:13], v79, s[2:3]
    dd 0xee05c002, 0x00000026, 0x0000104f    ; 0065c: global_load_b128 v[38:41], v79, s[2:3] offset:16
    dd 0xee05c002, 0x00000030, 0x0000304f    ; 00668: global_load_b128 v[48:51], v79, s[2:3] offset:48
    dd 0xee05c002, 0x00000044, 0x0000204f    ; 00674: global_load_b128 v[68:71], v79, s[2:3] offset:32
    dd 0xee05c002, 0x00000052, 0x0000504f    ; 00680: global_load_b128 v[82:85], v79, s[2:3] offset:80
    dd 0xee05c002, 0x00000048, 0x0000404f    ; 0068c: global_load_b128 v[72:75], v79, s[2:3] offset:64
    dd 0xbfc00004    ; 00698: s_wait_loadcnt 0x4
    dd 0xcc3d0065, 0x8a024d2a    ; 0069c: v_fma_mix_f32_bf16 v101, v42, v38, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d0896, 0x8a024d2a    ; 006a4: v_fma_mix_f32_bf16 v150, v42, v38, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d0097, 0x8a024f2a    ; 006ac: v_fma_mix_f32_bf16 v151, v42, v39, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d0898, 0x8a024f2a    ; 006b4: v_fma_mix_f32_bf16 v152, v42, v39, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d0099, 0x8a02512a    ; 006bc: v_fma_mix_f32_bf16 v153, v42, v40, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d089a, 0x8a02512a    ; 006c4: v_fma_mix_f32_bf16 v154, v42, v40, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d009b, 0x8a02532a    ; 006cc: v_fma_mix_f32_bf16 v155, v42, v41, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d089c, 0x8a02532a    ; 006d4: v_fma_mix_f32_bf16 v156, v42, v41, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d009d, 0x8a024d2b    ; 006dc: v_fma_mix_f32_bf16 v157, v43, v38, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d089e, 0x8a024d2b    ; 006e4: v_fma_mix_f32_bf16 v158, v43, v38, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d009f, 0x8a024f2b    ; 006ec: v_fma_mix_f32_bf16 v159, v43, v39, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d08a0, 0x8a024f2b    ; 006f4: v_fma_mix_f32_bf16 v160, v43, v39, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d00a1, 0x8a02512b    ; 006fc: v_fma_mix_f32_bf16 v161, v43, v40, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d08a2, 0x8a02512b    ; 00704: v_fma_mix_f32_bf16 v162, v43, v40, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d00a3, 0x8a02532b    ; 0070c: v_fma_mix_f32_bf16 v163, v43, v41, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d08a4, 0x8a02532b    ; 00714: v_fma_mix_f32_bf16 v164, v43, v41, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d00a5, 0x8a024d2c    ; 0071c: v_fma_mix_f32_bf16 v165, v44, v38, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d08a6, 0x8a024d2c    ; 00724: v_fma_mix_f32_bf16 v166, v44, v38, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d00a7, 0x8a024f2c    ; 0072c: v_fma_mix_f32_bf16 v167, v44, v39, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d08a8, 0x8a024f2c    ; 00734: v_fma_mix_f32_bf16 v168, v44, v39, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d00a9, 0x8a02512c    ; 0073c: v_fma_mix_f32_bf16 v169, v44, v40, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d08aa, 0x8a02512c    ; 00744: v_fma_mix_f32_bf16 v170, v44, v40, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d00ab, 0x8a02532c    ; 0074c: v_fma_mix_f32_bf16 v171, v44, v41, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d08ac, 0x8a02532c    ; 00754: v_fma_mix_f32_bf16 v172, v44, v41, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d00ad, 0x8a024d2d    ; 0075c: v_fma_mix_f32_bf16 v173, v45, v38, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d08ae, 0x8a024d2d    ; 00764: v_fma_mix_f32_bf16 v174, v45, v38, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d00af, 0x8a024f2d    ; 0076c: v_fma_mix_f32_bf16 v175, v45, v39, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d08b0, 0x8a024f2d    ; 00774: v_fma_mix_f32_bf16 v176, v45, v39, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d00b1, 0x8a02512d    ; 0077c: v_fma_mix_f32_bf16 v177, v45, v40, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d08b2, 0x8a02512d    ; 00784: v_fma_mix_f32_bf16 v178, v45, v40, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d00b3, 0x8a02532d    ; 0078c: v_fma_mix_f32_bf16 v179, v45, v41, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d08b4, 0x8a02532d    ; 00794: v_fma_mix_f32_bf16 v180, v45, v41, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xbfc00000    ; 0079c: s_wait_loadcnt 0x0
    dd 0xca100148, 0x26260152    ; 007a0: v_dual_mov_b32 v38, v72 :: v_dual_mov_b32 v39, v82
    dd 0xca100144, 0x28280130    ; 007a8: v_dual_mov_b32 v40, v68 :: v_dual_mov_b32 v41, v48
    dd 0xcf208149, 0x00000145, 0x30000052    ; 007b0: v_dual_mov_b32 v82, v73 :: v_dual_mov_b32 v48, v69
    dd 0xbf870223    ; 007bc: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0xcc28402a, 0x1a02b126    ; 007c0: v_pk_mul_f32 v[42:43], v[38:39], v[88:89]
    dd 0xcc28402c, 0x1a02b926    ; 007c8: v_pk_mul_f32 v[44:45], v[38:39], v[92:93]
    dd 0xcc28402e, 0x1a02ad28    ; 007d0: v_pk_mul_f32 v[46:47], v[40:41], v[86:87]
    dd 0xbf870004    ; 007d8: s_delay_alu instid0(VALU_DEP_4)
    dd 0xcc284034, 0x1a02b152    ; 007dc: v_pk_mul_f32 v[52:53], v[82:83], v[88:89]
    dd 0xcc284036, 0x1a02ad30    ; 007e4: v_pk_mul_f32 v[54:55], v[48:49], v[86:87]
    dd 0xcc284038, 0x1a02b528    ; 007ec: v_pk_mul_f32 v[56:57], v[40:41], v[90:91]
    dd 0xcc28403a, 0x1a02b952    ; 007f4: v_pk_mul_f32 v[58:59], v[82:83], v[92:93]
    dd 0xcc28403c, 0x1a02b530    ; 007fc: v_pk_mul_f32 v[60:61], v[48:49], v[90:91]
    dd 0xcc28403e, 0x1a02c126    ; 00804: v_pk_mul_f32 v[62:63], v[38:39], v[96:97]
    dd 0xcc284040, 0x1a02bd28    ; 0080c: v_pk_mul_f32 v[64:65], v[40:41], v[94:95]
    dd 0xcc284042, 0x1a02c152    ; 00814: v_pk_mul_f32 v[66:67], v[82:83], v[96:97]
    dd 0xcc284044, 0x1a02bd30    ; 0081c: v_pk_mul_f32 v[68:69], v[48:49], v[94:95]
    dd 0xcc284048, 0x1a02cd26    ; 00824: v_pk_mul_f32 v[72:73], v[38:39], v[102:103]
    dd 0xcc28404c, 0x1a02c528    ; 0082c: v_pk_mul_f32 v[76:77], v[40:41], v[98:99]
    dd 0xcc284050, 0x1a02cd52    ; 00834: v_pk_mul_f32 v[80:81], v[82:83], v[102:103]
    dd 0xcc284078, 0x1a02c530    ; 0083c: v_pk_mul_f32 v[120:121], v[48:49], v[98:99]
    dd 0xcc28407a, 0x1a02d526    ; 00844: v_pk_mul_f32 v[122:123], v[38:39], v[106:107]
    dd 0xcc28407c, 0x1a02d128    ; 0084c: v_pk_mul_f32 v[124:125], v[40:41], v[104:105]
    dd 0xcc28407e, 0x1a02d552    ; 00854: v_pk_mul_f32 v[126:127], v[82:83], v[106:107]
    dd 0xcc284080, 0x1a02d130    ; 0085c: v_pk_mul_f32 v[128:129], v[48:49], v[104:105]
    dd 0xcc284082, 0x1a02dd26    ; 00864: v_pk_mul_f32 v[130:131], v[38:39], v[110:111]
    dd 0xcc284084, 0x1a02d928    ; 0086c: v_pk_mul_f32 v[132:133], v[40:41], v[108:109]
    dd 0xcc284086, 0x1a02dd52    ; 00874: v_pk_mul_f32 v[134:135], v[82:83], v[110:111]
    dd 0xcc284088, 0x1a02d930    ; 0087c: v_pk_mul_f32 v[136:137], v[48:49], v[108:109]
    dd 0xcc28408a, 0x1a02e526    ; 00884: v_pk_mul_f32 v[138:139], v[38:39], v[114:115]
    dd 0xcc28408c, 0x1a02e128    ; 0088c: v_pk_mul_f32 v[140:141], v[40:41], v[112:113]
    dd 0xcc28408e, 0x1a02e552    ; 00894: v_pk_mul_f32 v[142:143], v[82:83], v[114:115]
    dd 0xcc284090, 0x1a02e130    ; 0089c: v_pk_mul_f32 v[144:145], v[48:49], v[112:113]
    dd 0xcc284092, 0x1a02ed26    ; 008a4: v_pk_mul_f32 v[146:147], v[38:39], v[118:119]
    dd 0xcc284094, 0x1a02e928    ; 008ac: v_pk_mul_f32 v[148:149], v[40:41], v[116:117]
    dd 0xcc284052, 0x1a02ed52    ; 008b4: v_pk_mul_f32 v[82:83], v[82:83], v[118:119]
    dd 0xcc284030, 0x1a02e930    ; 008bc: v_pk_mul_f32 v[48:49], v[48:49], v[116:117]
    dd 0x064c5f2e    ; 008c4: v_add_f32_e32 v38, v46, v47
    dd 0xc9086f36, 0x27287338    ; 008c8: v_dual_add_f32 v39, v54, v55 :: v_dual_add_f32 v40, v56, v57
    dd 0x06527b3c    ; 008d0: v_add_f32_e32 v41, v60, v61
    dd 0xbf870193    ; 008d4: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf104140, 0x00410126, 0x26002a2e    ; 008d8: v_dual_add_f32 v46, v64, v65 :: v_dual_add_f32 v38, v38, v42
    dd 0x064e6927    ; 008e4: v_add_f32_e32 v39, v39, v52
    dd 0xbf870193    ; 008e8: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xc9085928, 0x28287529    ; 008ec: v_dual_add_f32 v40, v40, v44 :: v_dual_add_f32 v41, v41, v58
    dd 0x06547d2e    ; 008f4: v_add_f32_e32 v42, v46, v62
    dd 0xbf870193    ; 008f8: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xc9085726, 0x26266b27    ; 008fc: v_dual_add_f32 v38, v38, v43 :: v_dual_add_f32 v39, v39, v53
    dd 0xc9085b28, 0x28287729    ; 00904: v_dual_add_f32 v40, v40, v45 :: v_dual_add_f32 v41, v41, v59
    dd 0xbf870193    ; 0090c: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x06547f2a    ; 00910: v_add_f32_e32 v42, v42, v63
    dd 0xc908cb26, 0x26272f27    ; 00914: v_dual_add_f32 v38, v38, v101 :: v_dual_add_f32 v39, v39, v151
    dd 0xbf870193    ; 0091c: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xc9092d28, 0x28293129    ; 00920: v_dual_add_f32 v40, v40, v150 :: v_dual_add_f32 v41, v41, v152
    dd 0x06573b2a    ; 00928: v_add_f32_e32 v43, v42, v157
    dd 0x06588b44    ; 0092c: v_add_f32_e32 v44, v68, v69
    dd 0x065a9b4c    ; 00930: v_add_f32_e32 v45, v76, v77
    dd 0xbf870234    ; 00934: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_2) | instid1(VALU_DEP_4)
    dd 0xd76d0026, 0x02025126    ; 00938: v_cvt_pk_bf16_f32 v38, v38, v40
    dd 0xd76d002a, 0x02025327    ; 00940: v_cvt_pk_bf16_f32 v42, v39, v41
    dd 0x064ef378    ; 00948: v_add_f32_e32 v39, v120, v121
    dd 0xc908852c, 0x2828912d    ; 0094c: v_dual_add_f32 v40, v44, v66 :: v_dual_add_f32 v41, v45, v72
    dd 0xbf8704b4    ; 00954: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0x36704cff, 0xffff0000    ; 00958: v_and_b32_e32 v56, 0xffff0000, v38
    dd 0xbfc50000    ; 00960: s_wait_xcnt 0x0
    dd 0xbe8200ff, 0xffff0000    ; 00964: s_mov_b32 s2, 0xffff0000
    dd 0xcf452090, 0x002a0002, 0x39402a37    ; 0096c: v_dual_lshlrev_b32 v55, 16, v42 :: v_dual_bitop2_b32 v57, s2, v42 bitop3:0x40
    dd 0xcf444090, 0x00260128, 0x2e004336    ; 00978: v_dual_lshlrev_b32 v54, 16, v38 :: v_dual_add_f32 v46, v40, v67
    dd 0x065e9329    ; 00984: v_add_f32_e32 v47, v41, v73
    dd 0xbf870223    ; 00988: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0xcc284028, 0x1a02710a    ; 0098c: v_pk_mul_f32 v[40:41], v[10:11], v[56:57]
    dd 0x064ea127    ; 00994: v_add_f32_e32 v39, v39, v80
    dd 0xcc28402c, 0x1a026d0a    ; 00998: v_pk_mul_f32 v[44:45], v[10:11], v[54:55]
    dd 0xbf870214    ; 009a0: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xc9093f2e, 0x2e2f3d2f    ; 009a4: v_dual_add_f32 v46, v46, v159 :: v_dual_add_f32 v47, v47, v158
    dd 0x06ca5328    ; 009ac: v_add_f32_e32 v101, v40, v41
    dd 0xbf870214    ; 009b0: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x0650a327    ; 009b4: v_add_f32_e32 v40, v39, v81
    dd 0x072c5b2c    ; 009b8: v_add_f32_e32 v150, v44, v45
    dd 0x0652fb7c    ; 009bc: v_add_f32_e32 v41, v124, v125
    dd 0xd76d0027, 0x02025f2b    ; 009c0: v_cvt_pk_bf16_f32 v39, v43, v47
    dd 0x06590380    ; 009c8: v_add_f32_e32 v44, v128, v129
    dd 0x06514128    ; 009cc: v_add_f32_e32 v40, v40, v160
    dd 0xbf8704a4    ; 009d0: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf104184, 0x00850129, 0x29007a2d    ; 009d4: v_dual_add_f32 v45, v132, v133 :: v_dual_add_f32 v41, v41, v122
    dd 0xbe8200ff, 0xffff0000    ; 009e0: s_mov_b32 s2, 0xffff0000
    dd 0xcf452090, 0x00270002, 0x3c40273a    ; 009e8: v_dual_lshlrev_b32 v58, 16, v39 :: v_dual_bitop2_b32 v60, s2, v39 bitop3:0x40
    dd 0xbf870193    ; 009f4: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd76d002b, 0x0202512e    ; 009f8: v_cvt_pk_bf16_f32 v43, v46, v40
    dd 0xc908fd2c, 0x2828f729    ; 00a00: v_dual_add_f32 v40, v44, v126 :: v_dual_add_f32 v41, v41, v123
    dd 0xcf10412d, 0x00820188, 0x2e00892c    ; 00a08: v_dual_add_f32 v44, v45, v130 :: v_dual_add_f32 v46, v136, v137
    dd 0xbe8200ff, 0xffff0000    ; 00a14: s_mov_b32 s2, 0xffff0000
    dd 0xbf870483    ; 00a1c: s_delay_alu instid0(VALU_DEP_3) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x002b0002, 0x3d402b3b    ; 00a20: v_dual_lshlrev_b32 v59, 16, v43 :: v_dual_bitop2_b32 v61, s2, v43 bitop3:0x40
    dd 0xbf870193    ; 00a2c: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xc9094b29, 0x2f34ff28    ; 00a30: v_dual_add_f32 v47, v41, v165 :: v_dual_add_f32 v52, v40, v127
    dd 0x066b072c    ; 00a38: v_add_f32_e32 v53, v44, v131
    dd 0xbf870213    ; 00a3c: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xcc284028, 0x1a02790a    ; 00a40: v_pk_mul_f32 v[40:41], v[10:11], v[60:61]
    dd 0xcc28402c, 0x1a02750a    ; 00a48: v_pk_mul_f32 v[44:45], v[10:11], v[58:59]
    dd 0xbf870194    ; 00a50: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf10412e, 0x00860134, 0x3400a72e    ; 00a54: v_dual_add_f32 v46, v46, v134 :: v_dual_add_f32 v52, v52, v167
    dd 0xcf104135, 0x00a60128, 0x97002935    ; 00a60: v_dual_add_f32 v53, v53, v166 :: v_dual_add_f32 v151, v40, v41
    dd 0xbf8701a2    ; 00a6c: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xc9085b2c, 0x98290f2e    ; 00a70: v_dual_add_f32 v152, v44, v45 :: v_dual_add_f32 v41, v46, v135
    dd 0x06591b8c    ; 00a78: v_add_f32_e32 v44, v140, v141
    dd 0xd76d0028, 0x02026b2f    ; 00a7c: v_cvt_pk_bf16_f32 v40, v47, v53
    dd 0x065b2390    ; 00a84: v_add_f32_e32 v45, v144, v145
    dd 0xbf870004    ; 00a88: s_delay_alu instid0(VALU_DEP_4)
    dd 0xc9092b94, 0x2e295129    ; 00a8c: v_dual_add_f32 v46, v148, v149 :: v_dual_add_f32 v41, v41, v168
    dd 0xbe8200ff, 0xffff0000    ; 00a94: s_mov_b32 s2, 0xffff0000
    dd 0xbf870483    ; 00a9c: s_delay_alu instid0(VALU_DEP_3) | instid1(SALU_CYCLE_1)
    dd 0xcf11212c, 0x008a0002, 0x4040282f    ; 00aa0: v_dual_add_f32 v47, v44, v138 :: v_dual_bitop2_b32 v64, s2, v40 bitop3:0x40
    dd 0xbf870193    ; 00aac: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xc9231d2d, 0x2d3e5090    ; 00ab0: v_dual_add_f32 v45, v45, v142 :: v_dual_lshlrev_b32 v62, 16, v40
    dd 0xd76d002c, 0x02025334    ; 00ab8: v_cvt_pk_bf16_f32 v44, v52, v41
    dd 0xbf870193    ; 00ac0: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xc909172f, 0x292f252e    ; 00ac4: v_dual_add_f32 v41, v47, v139 :: v_dual_add_f32 v46, v46, v146
    dd 0xc9086330, 0x342d1f2d    ; 00acc: v_dual_add_f32 v52, v48, v49 :: v_dual_add_f32 v45, v45, v143
    dd 0xbe8200ff, 0xffff0000    ; 00ad4: s_mov_b32 s2, 0xffff0000
    dd 0xbf870483    ; 00adc: s_delay_alu instid0(VALU_DEP_3) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x002c0002, 0x41402c3f    ; 00ae0: v_dual_lshlrev_b32 v63, 16, v44 :: v_dual_bitop2_b32 v65, s2, v44 bitop3:0x40
    dd 0xbf870193    ; 00aec: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf104129, 0x00ad012e, 0x35009329    ; 00af0: v_dual_add_f32 v41, v41, v173 :: v_dual_add_f32 v53, v46, v147
    dd 0x065b5f2d    ; 00afc: v_add_f32_e32 v45, v45, v175
    dd 0xbf870213    ; 00b00: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xcc28402e, 0x1a02810a    ; 00b04: v_pk_mul_f32 v[46:47], v[10:11], v[64:65]
    dd 0xcc284030, 0x1a027d0a    ; 00b0c: v_pk_mul_f32 v[48:49], v[10:11], v[62:63]
    dd 0x0684a534    ; 00b14: v_add_f32_e32 v66, v52, v82
    dd 0xc9115d35, 0x3534014a    ; 00b18: v_dual_add_f32 v53, v53, v174 :: v_dual_mov_b32 v52, v74
    dd 0xbf870193    ; 00b20: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xc9085f2e, 0x8a8a6330    ; 00b24: v_dual_add_f32 v138, v46, v47 :: v_dual_add_f32 v139, v48, v49
    dd 0x0660a742    ; 00b2c: v_add_f32_e32 v48, v66, v83
    dd 0xbf8701a3    ; 00b30: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xd76d0029, 0x02026b29    ; 00b34: v_cvt_pk_bf16_f32 v41, v41, v53
    dd 0xca100154, 0x352e0146    ; 00b3c: v_dual_mov_b32 v53, v84 :: v_dual_mov_b32 v46, v70
    dd 0xca080132, 0x2f336130    ; 00b44: v_dual_mov_b32 v47, v50 :: v_dual_add_f32 v50, v48, v176
    dd 0xbf870193    ; 00b4c: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x368452ff, 0xffff0000    ; 00b50: v_and_b32_e32 v66, 0xffff0000, v41
    dd 0xcc284030, 0x1a02b134    ; 00b58: v_pk_mul_f32 v[48:49], v[52:53], v[88:89]
    dd 0xcc284044, 0x1a02b934    ; 00b60: v_pk_mul_f32 v[68:69], v[52:53], v[92:93]
    dd 0xbf870004    ; 00b68: s_delay_alu instid0(VALU_DEP_4)
    dd 0xcc284048, 0x1a02ad2e    ; 00b6c: v_pk_mul_f32 v[72:73], v[46:47], v[86:87]
    dd 0xcc28404c, 0x1a02b52e    ; 00b74: v_pk_mul_f32 v[76:77], v[46:47], v[90:91]
    dd 0xcc284050, 0x1a02c134    ; 00b7c: v_pk_mul_f32 v[80:81], v[52:53], v[96:97]
    dd 0xcc284052, 0x1a02bd2e    ; 00b84: v_pk_mul_f32 v[82:83], v[46:47], v[94:95]
    dd 0xcc284078, 0x1a02cd34    ; 00b8c: v_pk_mul_f32 v[120:121], v[52:53], v[102:103]
    dd 0xcc28407a, 0x1a02c52e    ; 00b94: v_pk_mul_f32 v[122:123], v[46:47], v[98:99]
    dd 0xcc28407c, 0x1a02d534    ; 00b9c: v_pk_mul_f32 v[124:125], v[52:53], v[106:107]
    dd 0xcc28407e, 0x1a02d12e    ; 00ba4: v_pk_mul_f32 v[126:127], v[46:47], v[104:105]
    dd 0xcc284080, 0x1a02dd34    ; 00bac: v_pk_mul_f32 v[128:129], v[52:53], v[110:111]
    dd 0xcc284082, 0x1a02d92e    ; 00bb4: v_pk_mul_f32 v[130:131], v[46:47], v[108:109]
    dd 0xcc284084, 0x1a02e534    ; 00bbc: v_pk_mul_f32 v[132:133], v[52:53], v[114:115]
    dd 0xcc284086, 0x1a02e12e    ; 00bc4: v_pk_mul_f32 v[134:135], v[46:47], v[112:113]
    dd 0xcc284034, 0x1a02ed34    ; 00bcc: v_pk_mul_f32 v[52:53], v[52:53], v[118:119]
    dd 0xcc284088, 0x1a02e92e    ; 00bd4: v_pk_mul_f32 v[136:137], v[46:47], v[116:117]
    dd 0x065c9348    ; 00bdc: v_add_f32_e32 v46, v72, v73
    dd 0xcf10414c, 0x004d0152, 0x4300532f    ; 00be0: v_dual_add_f32 v47, v76, v77 :: v_dual_add_f32 v67, v82, v83
    dd 0x068cf77a    ; 00bec: v_add_f32_e32 v70, v122, v123
    dd 0x0690ff7e    ; 00bf0: v_add_f32_e32 v72, v126, v127
    dd 0xbf870214    ; 00bf4: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x065c612e    ; 00bf8: v_add_f32_e32 v46, v46, v48
    dd 0x065e892f    ; 00bfc: v_add_f32_e32 v47, v47, v68
    dd 0x0660a143    ; 00c00: v_add_f32_e32 v48, v67, v80
    dd 0x0686f146    ; 00c04: v_add_f32_e32 v67, v70, v120
    dd 0xbf870214    ; 00c08: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xcf104148, 0x007c012e, 0x2e003144    ; 00c0c: v_dual_add_f32 v68, v72, v124 :: v_dual_add_f32 v46, v46, v49
    dd 0x065e8b2f    ; 00c18: v_add_f32_e32 v47, v47, v69
    dd 0xbf870214    ; 00c1c: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x0660a330    ; 00c20: v_add_f32_e32 v48, v48, v81
    dd 0x0662f343    ; 00c24: v_add_f32_e32 v49, v67, v121
    dd 0xbf870214    ; 00c28: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x0686fb44    ; 00c2c: v_add_f32_e32 v67, v68, v125
    dd 0xc909332e, 0x2e2f352f    ; 00c30: v_dual_add_f32 v46, v46, v153 :: v_dual_add_f32 v47, v47, v154
    dd 0xbf870193    ; 00c38: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xc9094330, 0x30314531    ; 00c3c: v_dual_add_f32 v48, v48, v161 :: v_dual_add_f32 v49, v49, v162
    dd 0xcf104143, 0x00a90182, 0x43008349    ; 00c44: v_dual_add_f32 v73, v67, v169 :: v_dual_add_f32 v67, v130, v131
    dd 0xbf870223    ; 00c50: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0xd76d002e, 0x02025f2e    ; 00c54: v_cvt_pk_bf16_f32 v46, v46, v47
    dd 0x06890f86    ; 00c5c: v_add_f32_e32 v68, v134, v135
    dd 0xd76d002f, 0x02026330    ; 00c60: v_cvt_pk_bf16_f32 v47, v48, v49
    dd 0xd76d002d, 0x0202652d    ; 00c68: v_cvt_pk_bf16_f32 v45, v45, v50
    dd 0xbe8200ff, 0xffff0000    ; 00c70: s_mov_b32 s2, 0xffff0000
    dd 0xbf8704a9    ; 00c78: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf112143, 0x00800002, 0x4c402e30    ; 00c7c: v_dual_add_f32 v48, v67, v128 :: v_dual_bitop2_b32 v76, s2, v46 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 00c88: s_mov_b32 s2, 0xffff0000
    dd 0xcf452090, 0x002e0002, 0x48402f4a    ; 00c90: v_dual_lshlrev_b32 v74, 16, v46 :: v_dual_bitop2_b32 v72, s2, v47 bitop3:0x40
    dd 0xbf870242    ; 00c9c: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_3) | instid1(VALU_DEP_4)
    dd 0xcf444090, 0x002f0130, 0x30008146    ; 00ca0: v_dual_lshlrev_b32 v70, 16, v47 :: v_dual_add_f32 v48, v48, v129
    dd 0x06630944    ; 00cac: v_add_f32_e32 v49, v68, v132
    dd 0x06651388    ; 00cb0: v_add_f32_e32 v50, v136, v137
    dd 0x36865aff, 0xffff0000    ; 00cb4: v_and_b32_e32 v67, 0xffff0000, v45
    dd 0xc9235530, 0x30445a90    ; 00cbc: v_dual_add_f32 v48, v48, v170 :: v_dual_lshlrev_b32 v69, 16, v45
    dd 0xbf870193    ; 00cc4: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xc9090b31, 0x31326932    ; 00cc8: v_dual_add_f32 v49, v49, v133 :: v_dual_add_f32 v50, v50, v52
    dd 0xcc284050, 0x1a02850a    ; 00cd0: v_pk_mul_f32 v[80:81], v[10:11], v[66:67]
    dd 0x30885290    ; 00cd8: v_lshlrev_b32_e32 v68, 16, v41
    dd 0xbf870214    ; 00cdc: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd76d0030, 0x02026149    ; 00ce0: v_cvt_pk_bf16_f32 v48, v73, v48
    dd 0x06636331    ; 00ce8: v_add_f32_e32 v49, v49, v177
    dd 0x06646b32    ; 00cec: v_add_f32_e32 v50, v50, v53
    dd 0x06f0a350    ; 00cf0: v_add_f32_e32 v120, v80, v81
    dd 0xcc28400a, 0x1a02890a    ; 00cf4: v_pk_mul_f32 v[10:11], v[10:11], v[68:69]
    dd 0xbe8200ff, 0xffff0000    ; 00cfc: s_mov_b32 s2, 0xffff0000
    dd 0xbf8701a9    ; 00d04: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xcf452090, 0x00300002, 0x52403050    ; 00d08: v_dual_lshlrev_b32 v80, 16, v48 :: v_dual_bitop2_b32 v82, s2, v48 bitop3:0x40
    dd 0xcf108132, 0x00b2014b, 0x54000034    ; 00d14: v_dual_add_f32 v52, v50, v178 :: v_dual_mov_b32 v84, v75
    dd 0xc910170a, 0x79320147    ; 00d20: v_dual_add_f32 v121, v10, v11 :: v_dual_mov_b32 v50, v71
    dd 0xbf870192    ; 00d28: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd76d0031, 0x02026931    ; 00d2c: v_cvt_pk_bf16_f32 v49, v49, v52
    dd 0xcc28400a, 0x1a02b154    ; 00d34: v_pk_mul_f32 v[10:11], v[84:85], v[88:89]
    dd 0xcc284034, 0x1a02b954    ; 00d3c: v_pk_mul_f32 v[52:53], v[84:85], v[92:93]
    dd 0xbf870004    ; 00d44: s_delay_alu instid0(VALU_DEP_4)
    dd 0xcc284056, 0x1a02ad32    ; 00d48: v_pk_mul_f32 v[86:87], v[50:51], v[86:87]
    dd 0xcc284058, 0x1a02b532    ; 00d50: v_pk_mul_f32 v[88:89], v[50:51], v[90:91]
    dd 0xcc28405a, 0x1a02c154    ; 00d58: v_pk_mul_f32 v[90:91], v[84:85], v[96:97]
    dd 0xcc28405c, 0x1a02bd32    ; 00d60: v_pk_mul_f32 v[92:93], v[50:51], v[94:95]
    dd 0xcc28405e, 0x1a02cd54    ; 00d68: v_pk_mul_f32 v[94:95], v[84:85], v[102:103]
    dd 0xcc284060, 0x1a02c532    ; 00d70: v_pk_mul_f32 v[96:97], v[50:51], v[98:99]
    dd 0xcc284062, 0x1a02d554    ; 00d78: v_pk_mul_f32 v[98:99], v[84:85], v[106:107]
    dd 0xcc284066, 0x1a02d132    ; 00d80: v_pk_mul_f32 v[102:103], v[50:51], v[104:105]
    dd 0xcc284068, 0x1a02dd54    ; 00d88: v_pk_mul_f32 v[104:105], v[84:85], v[110:111]
    dd 0xcc28406a, 0x1a02d932    ; 00d90: v_pk_mul_f32 v[106:107], v[50:51], v[108:109]
    dd 0xcc28406c, 0x1a02e554    ; 00d98: v_pk_mul_f32 v[108:109], v[84:85], v[114:115]
    dd 0xcc28406e, 0x1a02e132    ; 00da0: v_pk_mul_f32 v[110:111], v[50:51], v[112:113]
    dd 0xcc284054, 0x1a02ed54    ; 00da8: v_pk_mul_f32 v[84:85], v[84:85], v[118:119]
    dd 0xcc284032, 0x1a02e932    ; 00db0: v_pk_mul_f32 v[50:51], v[50:51], v[116:117]
    dd 0xcf104156, 0x00570158, 0x49005947    ; 00db8: v_dual_add_f32 v71, v86, v87 :: v_dual_add_f32 v73, v88, v89
    dd 0x0696bb5c    ; 00dc4: v_add_f32_e32 v75, v92, v93
    dd 0xcf104160, 0x00610166, 0x5100674d    ; 00dc8: v_dual_add_f32 v77, v96, v97 :: v_dual_add_f32 v81, v102, v103
    dd 0x06a6d76a    ; 00dd4: v_add_f32_e32 v83, v106, v107
    dd 0x06acdf6e    ; 00dd8: v_add_f32_e32 v86, v110, v111
    dd 0xcf104132, 0x00330147, 0x0a000a32    ; 00ddc: v_dual_add_f32 v50, v50, v51 :: v_dual_add_f32 v10, v71, v10
    dd 0xc9086949, 0x3334b54b    ; 00de8: v_dual_add_f32 v51, v73, v52 :: v_dual_add_f32 v52, v75, v90
    dd 0x068ebd4d    ; 00df0: v_add_f32_e32 v71, v77, v94
    dd 0xcf104151, 0x00620153, 0x4b006849    ; 00df4: v_dual_add_f32 v73, v81, v98 :: v_dual_add_f32 v75, v83, v104
    dd 0x069ad956    ; 00e00: v_add_f32_e32 v77, v86, v108
    dd 0x0664a932    ; 00e04: v_add_f32_e32 v50, v50, v84
    dd 0xc908170a, 0x0a0a6b33    ; 00e08: v_dual_add_f32 v10, v10, v11 :: v_dual_add_f32 v11, v51, v53
    dd 0x0666b734    ; 00e10: v_add_f32_e32 v51, v52, v91
    dd 0x0668bf47    ; 00e14: v_add_f32_e32 v52, v71, v95
    dd 0xcf104149, 0x0063014b, 0x47006935    ; 00e18: v_dual_add_f32 v53, v73, v99 :: v_dual_add_f32 v71, v75, v105
    dd 0x0692db4d    ; 00e24: v_add_f32_e32 v73, v77, v109
    dd 0x0664ab32    ; 00e28: v_add_f32_e32 v50, v50, v85
    dd 0xc909370a, 0x0a0b390b    ; 00e2c: v_dual_add_f32 v10, v10, v155 :: v_dual_add_f32 v11, v11, v156
    dd 0xc9094733, 0x33354934    ; 00e34: v_dual_add_f32 v51, v51, v163 :: v_dual_add_f32 v52, v52, v164
    dd 0xcf104135, 0x00ab0147, 0x4700ac35    ; 00e3c: v_dual_add_f32 v53, v53, v171 :: v_dual_add_f32 v71, v71, v172
    dd 0xbf870214    ; 00e48: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xcf104149, 0x00b30132, 0x4b00b449    ; 00e4c: v_dual_add_f32 v73, v73, v179 :: v_dual_add_f32 v75, v50, v180
    dd 0xd76d0032, 0x0202170a    ; 00e58: v_cvt_pk_bf16_f32 v50, v10, v11
    dd 0xbf870214    ; 00e60: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd76d0033, 0x02026933    ; 00e64: v_cvt_pk_bf16_f32 v51, v51, v52
    dd 0xd76d0034, 0x02028f35    ; 00e6c: v_cvt_pk_bf16_f32 v52, v53, v71
    dd 0x36a862ff, 0xffff0000    ; 00e74: v_and_b32_e32 v84, 0xffff0000, v49
    dd 0xd76d0035, 0x02029749    ; 00e7c: v_cvt_pk_bf16_f32 v53, v73, v75
    dd 0xbe8200ff, 0xffff0000    ; 00e84: s_mov_b32 s2, 0xffff0000
    dd 0xbf8704a9    ; 00e8c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x00320002, 0x4d40324b    ; 00e90: v_dual_lshlrev_b32 v75, 16, v50 :: v_dual_bitop2_b32 v77, s2, v50 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 00e9c: s_mov_b32 s2, 0xffff0000
    dd 0xcf452090, 0x00330002, 0x49403347    ; 00ea4: v_dual_lshlrev_b32 v71, 16, v51 :: v_dual_bitop2_b32 v73, s2, v51 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 00eb0: s_mov_b32 s2, 0xffff0000
    dd 0xbf8704a9    ; 00eb8: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x00340002, 0x53403451    ; 00ebc: v_dual_lshlrev_b32 v81, 16, v52 :: v_dual_bitop2_b32 v83, s2, v52 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 00ec8: s_mov_b32 s2, 0xffff0000
    dd 0xcf452090, 0x00350002, 0x55403557    ; 00ed0: v_dual_lshlrev_b32 v87, 16, v53 :: v_dual_bitop2_b32 v85, s2, v53 bitop3:0x40
    dd 0x30ac6290    ; 00edc: v_lshlrev_b32_e32 v86, 16, v49
    dd 0xcc28400a, 0x1a02990c    ; 00ee0: v_pk_mul_f32 v[10:11], v[12:13], v[76:77]
    dd 0xcc284058, 0x1a02950c    ; 00ee8: v_pk_mul_f32 v[88:89], v[12:13], v[74:75]
    dd 0xcc28405a, 0x1a02910c    ; 00ef0: v_pk_mul_f32 v[90:91], v[12:13], v[72:73]
    dd 0xcc28405c, 0x1a028d0c    ; 00ef8: v_pk_mul_f32 v[92:93], v[12:13], v[70:71]
    dd 0xcc28405e, 0x1a02a50c    ; 00f00: v_pk_mul_f32 v[94:95], v[12:13], v[82:83]
    dd 0xcc284060, 0x1a02a10c    ; 00f08: v_pk_mul_f32 v[96:97], v[12:13], v[80:81]
    dd 0xcc284062, 0x1a02a90c    ; 00f10: v_pk_mul_f32 v[98:99], v[12:13], v[84:85]
    dd 0xcc28400c, 0x1a02ad0c    ; 00f18: v_pk_mul_f32 v[12:13], v[12:13], v[86:87]
    dd 0xcf104165, 0x000a0196, 0x5800580a    ; 00f20: v_dual_add_f32 v10, v101, v10 :: v_dual_add_f32 v88, v150, v88
    dd 0xcf104197, 0x005a0198, 0x5c005c5a    ; 00f2c: v_dual_add_f32 v90, v151, v90 :: v_dual_add_f32 v92, v152, v92
    dd 0xcf10418a, 0x005e018b, 0x6000605e    ; 00f38: v_dual_add_f32 v94, v138, v94 :: v_dual_add_f32 v96, v139, v96
    dd 0xbf870214    ; 00f44: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xcf104178, 0x00620179, 0x0c000c62    ; 00f48: v_dual_add_f32 v98, v120, v98 :: v_dual_add_f32 v12, v121, v12
    dd 0xc908170a, 0x0a0ab358    ; 00f54: v_dual_add_f32 v10, v10, v11 :: v_dual_add_f32 v11, v88, v89
    dd 0xbf870214    ; 00f5c: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xc908b75a, 0x5858bb5c    ; 00f60: v_dual_add_f32 v88, v90, v91 :: v_dual_add_f32 v89, v92, v93
    dd 0xc908bf5e, 0x5a5ac360    ; 00f68: v_dual_add_f32 v90, v94, v95 :: v_dual_add_f32 v91, v96, v97
    dd 0xbf870214    ; 00f70: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xc908c762, 0x5c0c1b0c    ; 00f74: v_dual_add_f32 v92, v98, v99 :: v_dual_add_f32 v13, v12, v13
    dd 0xd76d000a, 0x0202150b    ; 00f7c: v_cvt_pk_bf16_f32 v10, v11, v10
    dd 0xbf870214    ; 00f84: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd76d000b, 0x0202b159    ; 00f88: v_cvt_pk_bf16_f32 v11, v89, v88
    dd 0xd76d000c, 0x0202b55b    ; 00f90: v_cvt_pk_bf16_f32 v12, v91, v90
    dd 0xbf870004    ; 00f98: s_delay_alu instid0(VALU_DEP_4)
    dd 0xd76d000d, 0x0202b90d    ; 00f9c: v_cvt_pk_bf16_f32 v13, v13, v92
    dd 0xbfa10016    ; 00fa4: s_cbranch_scc0 22
    dd 0xa9820c1a    ; 00fa8: s_add_nc_u64 s[2:3], s[26:27], s[12:13]
    dd 0xa98c2c16    ; 00fac: s_add_nc_u64 s[12:13], s[22:23], s[44:45]
    dd 0x50b09c02    ; 00fb0: v_add_nc_u64_e32 v[88:89], s[2:3], v[78:79]
    dd 0x50b49c0c    ; 00fb4: v_add_nc_u64_e32 v[90:91], s[12:13], v[78:79]
    dd 0xbf881f9f    ; 00fb8: s_wait_alu depctr_va_vdst(1)
    dd 0xbf850003    ; 00fbc: s_clause 0x3
    dd 0xee07407c, 0x13000000, 0x00000058    ; 00fc0: global_store_b128 v[88:89], v[38:41], off
    dd 0xee07407c, 0x15000000, 0x00280058    ; 00fcc: global_store_b128 v[88:89], v[42:45], off offset:10240
    dd 0xee07407c, 0x17000000, 0x00500058    ; 00fd8: global_store_b128 v[88:89], v[46:49], off offset:20480
    dd 0xee07407c, 0x19000000, 0x00780058    ; 00fe4: global_store_b128 v[88:89], v[50:53], off offset:30720
    dd 0xbf880f9f    ; 00ff0: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x05000000, 0x0000005a    ; 00ff4: global_store_b128 v[90:91], v[10:13], off
    dd 0xbfc50001    ; 01000: s_wait_xcnt 0x1
    dd 0xbf88ff87    ; 01004: s_wait_alu depctr_vm_vsrc(1)
    dd 0xd6350058, 0x0539fe4a, 0x00001020    ; 01008: v_mad_u32 v88, s74, 0x1020, v78
    dd 0xbfc50000    ; 01014: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 01018: s_wait_alu depctr_vm_vsrc(0)
    dd 0xc8c67138, 0x595a7339    ; 0101c: v_dual_mul_f32 v89, v56, v56 :: v_dual_mul_f32 v90, v57, v57
    dd 0xc8c6994c, 0x4c4c9b4d    ; 01024: v_dual_mul_f32 v76, v76, v76 :: v_dual_mul_f32 v77, v77, v77
    dd 0xc8c66d36, 0x5b5c6f37    ; 0102c: v_dual_mul_f32 v91, v54, v54 :: v_dual_mul_f32 v92, v55, v55
    dd 0xc8c6954a, 0x4a4a974b    ; 01034: v_dual_mul_f32 v74, v74, v74 :: v_dual_mul_f32 v75, v75, v75
    dd 0xc8c6793c, 0x5d5e7b3d    ; 0103c: v_dual_mul_f32 v93, v60, v60 :: v_dual_mul_f32 v94, v61, v61
    dd 0xc8c69148, 0x48489349    ; 01044: v_dual_mul_f32 v72, v72, v72 :: v_dual_mul_f32 v73, v73, v73
    dd 0xc8c6753a, 0x5f60773b    ; 0104c: v_dual_mul_f32 v95, v58, v58 :: v_dual_mul_f32 v96, v59, v59
    dd 0xc8c68d46, 0x46468f47    ; 01054: v_dual_mul_f32 v70, v70, v70 :: v_dual_mul_f32 v71, v71, v71
    dd 0xc8c68140, 0x40408341    ; 0105c: v_dual_mul_f32 v64, v64, v64 :: v_dual_mul_f32 v65, v65, v65
    dd 0xc8c6a552, 0x5252a753    ; 01064: v_dual_mul_f32 v82, v82, v82 :: v_dual_mul_f32 v83, v83, v83
    dd 0xc8c67d3e, 0x3e3e7f3f    ; 0106c: v_dual_mul_f32 v62, v62, v62 :: v_dual_mul_f32 v63, v63, v63
    dd 0xc8c6a150, 0x5050a351    ; 01074: v_dual_mul_f32 v80, v80, v80 :: v_dual_mul_f32 v81, v81, v81
    dd 0xcf451090, 0x000c0090, 0x36000a37    ; 0107c: v_dual_lshlrev_b32 v55, 16, v12 :: v_dual_lshlrev_b32 v54, 16, v10
    dd 0x367218ff, 0xffff0000    ; 01088: v_and_b32_e32 v57, 0xffff0000, v12
    dd 0x367014ff, 0xffff0000    ; 01090: v_and_b32_e32 v56, 0xffff0000, v10
    dd 0xc8c68542, 0x42428743    ; 01098: v_dual_mul_f32 v66, v66, v66 :: v_dual_mul_f32 v67, v67, v67
    dd 0xc8c6a954, 0x5454ab55    ; 010a0: v_dual_mul_f32 v84, v84, v84 :: v_dual_mul_f32 v85, v85, v85
    dd 0xc8c68944, 0x44448b45    ; 010a8: v_dual_mul_f32 v68, v68, v68 :: v_dual_mul_f32 v69, v69, v69
    dd 0xc8c6ad56, 0x5656af57    ; 010b0: v_dual_mul_f32 v86, v86, v86 :: v_dual_mul_f32 v87, v87, v87
    dd 0xcf451090, 0x000d0090, 0x3a000b3b    ; 010b8: v_dual_lshlrev_b32 v59, 16, v13 :: v_dual_lshlrev_b32 v58, 16, v11
    dd 0x367a1aff, 0xffff0000    ; 010c4: v_and_b32_e32 v61, 0xffff0000, v13
    dd 0x367816ff, 0xffff0000    ; 010cc: v_and_b32_e32 v60, 0xffff0000, v11
    dd 0x06b2b759    ; 010d4: v_add_f32_e32 v89, v89, v91
    dd 0xc908bf5d, 0x5b3e7d40    ; 010d8: v_dual_add_f32 v91, v93, v95 :: v_dual_add_f32 v62, v64, v62
    dd 0xcc284036, 0x1a026d36    ; 010e0: v_pk_mul_f32 v[54:55], v[54:55], v[54:55]
    dd 0xcc284038, 0x1a027138    ; 010e8: v_pk_mul_f32 v[56:57], v[56:57], v[56:57]
    dd 0x06808942    ; 010f0: v_add_f32_e32 v64, v66, v68
    dd 0xcc28403a, 0x1a02753a    ; 010f4: v_pk_mul_f32 v[58:59], v[58:59], v[58:59]
    dd 0xcc28403c, 0x1a02793c    ; 010fc: v_pk_mul_f32 v[60:61], v[60:61], v[60:61]
    dd 0x0684b959    ; 01104: v_add_f32_e32 v66, v89, v92
    dd 0xcc294036, 0x1a027136    ; 01108: v_pk_add_f32 v[54:55], v[54:55], v[56:57]
    dd 0xcf10415b, 0x0060013e, 0x3e003f44    ; 01110: v_dual_add_f32 v68, v91, v96 :: v_dual_add_f32 v62, v62, v63
    dd 0xbf870214    ; 0111c: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xcc294038, 0x1a02793a    ; 01120: v_pk_add_f32 v[56:57], v[58:59], v[60:61]
    dd 0xc908855a, 0x3a3a8b40    ; 01128: v_dual_add_f32 v58, v90, v66 :: v_dual_add_f32 v59, v64, v69
    dd 0xbf8701a3    ; 01130: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xc908895e, 0x3c3c7d41    ; 01134: v_dual_add_f32 v60, v94, v68 :: v_dual_add_f32 v61, v65, v62
    dd 0x7e7c0336    ; 0113c: v_mov_b32_e32 v62, v54
    dd 0xc908953a, 0x3a3a7743    ; 01140: v_dual_add_f32 v58, v58, v74 :: v_dual_add_f32 v59, v67, v59
    dd 0xbf870193    ; 01148: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xc9088d3c, 0x3c3ca13d    ; 0114c: v_dual_add_f32 v60, v60, v70 :: v_dual_add_f32 v61, v61, v80
    dd 0x7e7c02e9, 0x0000003e    ; 01154: v_mov_b32_dpp v62, v62 dpp8:[0,0,0,0,0,0,0,0]
    dd 0xbf870193    ; 0115c: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x0674754c    ; 01160: v_add_f32_e32 v58, v76, v58
    dd 0xc908ad3b, 0x3b3c7948    ; 01164: v_dual_add_f32 v59, v59, v86 :: v_dual_add_f32 v60, v72, v60
    dd 0xbf870193    ; 0116c: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xc9087b52, 0x3d3e7c80    ; 01170: v_dual_add_f32 v61, v82, v61 :: v_dual_add_f32 v62, 0, v62
    dd 0x0674973a    ; 01178: v_add_f32_e32 v58, v58, v75
    dd 0xbf870193    ; 0117c: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x06767754    ; 01180: v_add_f32_e32 v59, v84, v59
    dd 0xc9088f3c, 0x3c3ca33d    ; 01184: v_dual_add_f32 v60, v60, v71 :: v_dual_add_f32 v61, v61, v81
    dd 0xbf870113    ; 0118c: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xca080137, 0x3f3a754d    ; 01190: v_dual_mov_b32 v63, v55 :: v_dual_add_f32 v58, v77, v58
    dd 0xc908af3b, 0x3b3c7949    ; 01198: v_dual_add_f32 v59, v59, v87 :: v_dual_add_f32 v60, v73, v60
    dd 0xbf870193    ; 011a0: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x067a7b53    ; 011a4: v_add_f32_e32 v61, v83, v61
    dd 0x7e7e02e9, 0x0000003f    ; 011a8: v_mov_b32_dpp v63, v63 dpp8:[0,0,0,0,0,0,0,0]
    dd 0xbf8701a3    ; 011b0: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xca080138, 0x403a7755    ; 011b4: v_dual_mov_b32 v64, v56 :: v_dual_add_f32 v59, v85, v59
    dd 0xca100139, 0x41420136    ; 011bc: v_dual_mov_b32 v65, v57 :: v_dual_mov_b32 v66, v54
    dd 0x067c7f3e    ; 011c4: v_add_f32_e32 v62, v62, v63
    dd 0xbf870223    ; 011c8: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0x7e8002e9, 0x00000040    ; 011cc: v_mov_b32_dpp v64, v64 dpp8:[0,0,0,0,0,0,0,0]
    dd 0x7e7e0337    ; 011d4: v_mov_b32_e32 v63, v55
    dd 0x7e8202e9, 0x00000041    ; 011d8: v_mov_b32_dpp v65, v65 dpp8:[0,0,0,0,0,0,0,0]
    dd 0x7e8402e9, 0x24924942    ; 011e0: v_mov_b32_dpp v66, v66 dpp8:[1,1,1,1,1,1,1,1]
    dd 0xbf870214    ; 011e8: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xca080138, 0x43408080    ; 011ec: v_dual_mov_b32 v67, v56 :: v_dual_add_f32 v64, 0, v64
    dd 0x7e7e02e9, 0x2492493f    ; 011f4: v_mov_b32_dpp v63, v63 dpp8:[1,1,1,1,1,1,1,1]
    dd 0xbf870193    ; 011fc: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf204139, 0x0000013e, 0x3e004244    ; 01200: v_dual_mov_b32 v68, v57 :: v_dual_add_f32 v62, v62, v66
    dd 0x7e8602e9, 0x24924943    ; 0120c: v_mov_b32_dpp v67, v67 dpp8:[1,1,1,1,1,1,1,1]
    dd 0xbf870194    ; 01214: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xc9108340, 0x40400136    ; 01218: v_dual_add_f32 v64, v64, v65 :: v_dual_mov_b32 v65, v54
    dd 0x7e8802e9, 0x24924944    ; 01220: v_mov_b32_dpp v68, v68 dpp8:[1,1,1,1,1,1,1,1]
    dd 0xbf870194    ; 01228: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xc9107f3e, 0x3e3e0137    ; 0122c: v_dual_add_f32 v62, v62, v63 :: v_dual_mov_b32 v63, v55
    dd 0x06808740    ; 01234: v_add_f32_e32 v64, v64, v67
    dd 0xbf870224    ; 01238: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0x7e8202e9, 0x49249241    ; 0123c: v_mov_b32_dpp v65, v65 dpp8:[2,2,2,2,2,2,2,2]
    dd 0xca100138, 0x42420139    ; 01244: v_dual_mov_b32 v66, v56 :: v_dual_mov_b32 v67, v57
    dd 0x7e7e02e9, 0x4924923f    ; 0124c: v_mov_b32_dpp v63, v63 dpp8:[2,2,2,2,2,2,2,2]
    dd 0xbf870193    ; 01254: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf104140, 0x0044013e, 0x3e004140    ; 01258: v_dual_add_f32 v64, v64, v68 :: v_dual_add_f32 v62, v62, v65
    dd 0x7e8402e9, 0x49249242    ; 01264: v_mov_b32_dpp v66, v66 dpp8:[2,2,2,2,2,2,2,2]
    dd 0xbf8701a4    ; 0126c: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0x7e8602e9, 0x49249243    ; 01270: v_mov_b32_dpp v67, v67 dpp8:[2,2,2,2,2,2,2,2]
    dd 0xca100136, 0x41440137    ; 01278: v_dual_mov_b32 v65, v54 :: v_dual_mov_b32 v68, v55
    dd 0xc9087f3e, 0x3e3e8540    ; 01280: v_dual_add_f32 v62, v62, v63 :: v_dual_add_f32 v63, v64, v66
    dd 0x7e800338    ; 01288: v_mov_b32_e32 v64, v56
    dd 0xbf870213    ; 0128c: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x7e8202e9, 0x6db6db41    ; 01290: v_mov_b32_dpp v65, v65 dpp8:[3,3,3,3,3,3,3,3]
    dd 0x7e8802e9, 0x6db6db44    ; 01298: v_mov_b32_dpp v68, v68 dpp8:[3,3,3,3,3,3,3,3]
    dd 0xbf870214    ; 012a0: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xca080139, 0x423e873f    ; 012a4: v_dual_mov_b32 v66, v57 :: v_dual_add_f32 v63, v63, v67
    dd 0x7e8002e9, 0x6db6db40    ; 012ac: v_mov_b32_dpp v64, v64 dpp8:[3,3,3,3,3,3,3,3]
    dd 0xbf870224    ; 012b4: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0x067c833e    ; 012b8: v_add_f32_e32 v62, v62, v65
    dd 0x7e820336    ; 012bc: v_mov_b32_e32 v65, v54
    dd 0x7e8402e9, 0x6db6db42    ; 012c0: v_mov_b32_dpp v66, v66 dpp8:[3,3,3,3,3,3,3,3]
    dd 0x7e860337    ; 012c8: v_mov_b32_e32 v67, v55
    dd 0x067e813f    ; 012cc: v_add_f32_e32 v63, v63, v64
    dd 0x067c893e    ; 012d0: v_add_f32_e32 v62, v62, v68
    dd 0x7e8202e9, 0x92492441    ; 012d4: v_mov_b32_dpp v65, v65 dpp8:[4,4,4,4,4,4,4,4]
    dd 0x7e800338    ; 012dc: v_mov_b32_e32 v64, v56
    dd 0x7e8602e9, 0x92492443    ; 012e0: v_mov_b32_dpp v67, v67 dpp8:[4,4,4,4,4,4,4,4]
    dd 0xc910853f, 0x3f420139    ; 012e8: v_dual_add_f32 v63, v63, v66 :: v_dual_mov_b32 v66, v57
    dd 0xbf870214    ; 012f0: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x067c833e    ; 012f4: v_add_f32_e32 v62, v62, v65
    dd 0x7e8002e9, 0x92492440    ; 012f8: v_mov_b32_dpp v64, v64 dpp8:[4,4,4,4,4,4,4,4]
    dd 0xca100136, 0x41440137    ; 01300: v_dual_mov_b32 v65, v54 :: v_dual_mov_b32 v68, v55
    dd 0xbf870194    ; 01308: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x7e8402e9, 0x92492442    ; 0130c: v_mov_b32_dpp v66, v66 dpp8:[4,4,4,4,4,4,4,4]
    dd 0xc908873e, 0x3e3e813f    ; 01314: v_dual_add_f32 v62, v62, v67 :: v_dual_add_f32 v63, v63, v64
    dd 0xbf870213    ; 0131c: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x7e8202e9, 0xb6db6d41    ; 01320: v_mov_b32_dpp v65, v65 dpp8:[5,5,5,5,5,5,5,5]
    dd 0x7e8802e9, 0xb6db6d44    ; 01328: v_mov_b32_dpp v68, v68 dpp8:[5,5,5,5,5,5,5,5]
    dd 0xca100138, 0x40420139    ; 01330: v_dual_mov_b32 v64, v56 :: v_dual_mov_b32 v67, v57
    dd 0xbf870233    ; 01338: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(VALU_DEP_4)
    dd 0xc908853f, 0x3f3e833e    ; 0133c: v_dual_add_f32 v63, v63, v66 :: v_dual_add_f32 v62, v62, v65
    dd 0x7e820336    ; 01344: v_mov_b32_e32 v65, v54
    dd 0x7e6c02e9, 0xffffff36    ; 01348: v_mov_b32_dpp v54, v54 dpp8:[7,7,7,7,7,7,7,7]
    dd 0x7e8002e9, 0xb6db6d40    ; 01350: v_mov_b32_dpp v64, v64 dpp8:[5,5,5,5,5,5,5,5]
    dd 0x7e8602e9, 0xb6db6d43    ; 01358: v_mov_b32_dpp v67, v67 dpp8:[5,5,5,5,5,5,5,5]
    dd 0x067c893e    ; 01360: v_add_f32_e32 v62, v62, v68
    dd 0x7e8202e9, 0xdb6db641    ; 01364: v_mov_b32_dpp v65, v65 dpp8:[6,6,6,6,6,6,6,6]
    dd 0x7e840337    ; 0136c: v_mov_b32_e32 v66, v55
    dd 0x7e6e02e9, 0xffffff37    ; 01370: v_mov_b32_dpp v55, v55 dpp8:[7,7,7,7,7,7,7,7]
    dd 0xc910813f, 0x3f400138    ; 01378: v_dual_add_f32 v63, v63, v64 :: v_dual_mov_b32 v64, v56
    dd 0x7e7002e9, 0xffffff38    ; 01380: v_mov_b32_dpp v56, v56 dpp8:[7,7,7,7,7,7,7,7]
    dd 0xbf870194    ; 01388: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x7e8402e9, 0xdb6db642    ; 0138c: v_mov_b32_dpp v66, v66 dpp8:[6,6,6,6,6,6,6,6]
    dd 0xc908833e, 0x3e3e873f    ; 01394: v_dual_add_f32 v62, v62, v65 :: v_dual_add_f32 v63, v63, v67
    dd 0xbf870234    ; 0139c: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_2) | instid1(VALU_DEP_4)
    dd 0x7e8002e9, 0xdb6db640    ; 013a0: v_mov_b32_dpp v64, v64 dpp8:[6,6,6,6,6,6,6,6]
    dd 0x7e820339    ; 013a8: v_mov_b32_e32 v65, v57
    dd 0x7e7202e9, 0xffffff39    ; 013ac: v_mov_b32_dpp v57, v57 dpp8:[7,7,7,7,7,7,7,7]
    dd 0x067c853e    ; 013b4: v_add_f32_e32 v62, v62, v66
    dd 0xbf870214    ; 013b8: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xca08013a, 0x423e813f    ; 013bc: v_dual_mov_b32 v66, v58 :: v_dual_add_f32 v63, v63, v64
    dd 0x7e8202e9, 0xdb6db641    ; 013c4: v_mov_b32_dpp v65, v65 dpp8:[6,6,6,6,6,6,6,6]
    dd 0xbf870193    ; 013cc: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf20413d, 0x0000013e, 0x36003640    ; 013d0: v_dual_mov_b32 v64, v61 :: v_dual_add_f32 v54, v62, v54
    dd 0x7e8402e9, 0x00000042    ; 013dc: v_mov_b32_dpp v66, v66 dpp8:[0,0,0,0,0,0,0,0]
    dd 0xbf870193    ; 013e4: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xca08013c, 0x3e3e833f    ; 013e8: v_dual_mov_b32 v62, v60 :: v_dual_add_f32 v63, v63, v65
    dd 0x7e8002e9, 0x00000040    ; 013f0: v_mov_b32_dpp v64, v64 dpp8:[0,0,0,0,0,0,0,0]
    dd 0xbf870193    ; 013f8: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xc9086f36, 0x36368480    ; 013fc: v_dual_add_f32 v54, v54, v55 :: v_dual_add_f32 v55, 0, v66
    dd 0x7e7c02e9, 0x0000003e    ; 01404: v_mov_b32_dpp v62, v62 dpp8:[0,0,0,0,0,0,0,0]
    dd 0xbf8701a4    ; 0140c: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0x0670713f    ; 01410: v_add_f32_e32 v56, v63, v56
    dd 0xcf20813b, 0x0000013a, 0x4100003f    ; 01414: v_dual_mov_b32 v63, v59 :: v_dual_mov_b32 v65, v58
    dd 0xc9088137, 0x373e7c80    ; 01420: v_dual_add_f32 v55, v55, v64 :: v_dual_add_f32 v62, 0, v62
    dd 0xbf870193    ; 01428: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x06707338    ; 0142c: v_add_f32_e32 v56, v56, v57
    dd 0x7e7e02e9, 0x0000003f    ; 01430: v_mov_b32_dpp v63, v63 dpp8:[0,0,0,0,0,0,0,0]
    dd 0xbf870224    ; 01438: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0x7e8202e9, 0x24924941    ; 0143c: v_mov_b32_dpp v65, v65 dpp8:[1,1,1,1,1,1,1,1]
    dd 0xca10013d, 0x3940013c    ; 01444: v_dual_mov_b32 v57, v61 :: v_dual_mov_b32 v64, v60
    dd 0x06a27136    ; 0144c: v_add_f32_e32 v81, v54, v56
    dd 0xbf870193    ; 01450: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xc9087f3e, 0x36368337    ; 01454: v_dual_add_f32 v54, v62, v63 :: v_dual_add_f32 v55, v55, v65
    dd 0x7e7202e9, 0x24924939    ; 0145c: v_mov_b32_dpp v57, v57 dpp8:[1,1,1,1,1,1,1,1]
    dd 0xbf8701a4    ; 01464: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0x7e8002e9, 0x24924940    ; 01468: v_mov_b32_dpp v64, v64 dpp8:[1,1,1,1,1,1,1,1]
    dd 0xcf20813b, 0x0000013a, 0x3e000038    ; 01470: v_dual_mov_b32 v56, v59 :: v_dual_mov_b32 v62, v58
    dd 0xcf20413d, 0x00000137, 0x3700393f    ; 0147c: v_dual_mov_b32 v63, v61 :: v_dual_add_f32 v55, v55, v57
    dd 0xbf870193    ; 01488: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x066c8136    ; 0148c: v_add_f32_e32 v54, v54, v64
    dd 0x7e7002e9, 0x24924938    ; 01490: v_mov_b32_dpp v56, v56 dpp8:[1,1,1,1,1,1,1,1]
    dd 0xbf870214    ; 01498: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x7e7c02e9, 0x4924923e    ; 0149c: v_mov_b32_dpp v62, v62 dpp8:[2,2,2,2,2,2,2,2]
    dd 0x7e7e02e9, 0x4924923f    ; 014a4: v_mov_b32_dpp v63, v63 dpp8:[2,2,2,2,2,2,2,2]
    dd 0xca10013c, 0x3940013b    ; 014ac: v_dual_mov_b32 v57, v60 :: v_dual_mov_b32 v64, v59
    dd 0xbf8701a3    ; 014b4: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xc9087136, 0x36367d37    ; 014b8: v_dual_add_f32 v54, v54, v56 :: v_dual_add_f32 v55, v55, v62
    dd 0x7e70033a    ; 014c0: v_mov_b32_e32 v56, v58
    dd 0x7e7202e9, 0x49249239    ; 014c4: v_mov_b32_dpp v57, v57 dpp8:[2,2,2,2,2,2,2,2]
    dd 0xbf870214    ; 014cc: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x7e8002e9, 0x49249240    ; 014d0: v_mov_b32_dpp v64, v64 dpp8:[2,2,2,2,2,2,2,2]
    dd 0xca08013d, 0x3e367f37    ; 014d8: v_dual_mov_b32 v62, v61 :: v_dual_add_f32 v55, v55, v63
    dd 0xbf870214    ; 014e0: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x7e7002e9, 0x6db6db38    ; 014e4: v_mov_b32_dpp v56, v56 dpp8:[3,3,3,3,3,3,3,3]
    dd 0xc9107336, 0x3638013c    ; 014ec: v_dual_add_f32 v54, v54, v57 :: v_dual_mov_b32 v57, v60
    dd 0xbf870223    ; 014f4: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0x7e7c02e9, 0x6db6db3e    ; 014f8: v_mov_b32_dpp v62, v62 dpp8:[3,3,3,3,3,3,3,3]
    dd 0x7e7e033b    ; 01500: v_mov_b32_e32 v63, v59
    dd 0x066e7137    ; 01504: v_add_f32_e32 v55, v55, v56
    dd 0xbf870254    ; 01508: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_4) | instid1(VALU_DEP_4)
    dd 0x066c8136    ; 0150c: v_add_f32_e32 v54, v54, v64
    dd 0x7e7202e9, 0x6db6db39    ; 01510: v_mov_b32_dpp v57, v57 dpp8:[3,3,3,3,3,3,3,3]
    dd 0x7e70033a    ; 01518: v_mov_b32_e32 v56, v58
    dd 0x7e7e02e9, 0x6db6db3f    ; 0151c: v_mov_b32_dpp v63, v63 dpp8:[3,3,3,3,3,3,3,3]
    dd 0xc9107d37, 0x373e013d    ; 01524: v_dual_add_f32 v55, v55, v62 :: v_dual_mov_b32 v62, v61
    dd 0x066c7336    ; 0152c: v_add_f32_e32 v54, v54, v57
    dd 0xbf870224    ; 01530: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0x7e7002e9, 0x92492438    ; 01534: v_mov_b32_dpp v56, v56 dpp8:[4,4,4,4,4,4,4,4]
    dd 0xca10013c, 0x3940013b    ; 0153c: v_dual_mov_b32 v57, v60 :: v_dual_mov_b32 v64, v59
    dd 0x7e7c02e9, 0x9249243e    ; 01544: v_mov_b32_dpp v62, v62 dpp8:[4,4,4,4,4,4,4,4]
    dd 0xbf870193    ; 0154c: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xc9087f36, 0x36367137    ; 01550: v_dual_add_f32 v54, v54, v63 :: v_dual_add_f32 v55, v55, v56
    dd 0x7e7202e9, 0x92492439    ; 01558: v_mov_b32_dpp v57, v57 dpp8:[4,4,4,4,4,4,4,4]
    dd 0xbf8701b4    ; 01560: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_2) | instid1(VALU_DEP_3)
    dd 0x7e8002e9, 0x92492440    ; 01564: v_mov_b32_dpp v64, v64 dpp8:[4,4,4,4,4,4,4,4]
    dd 0x7e70033a    ; 0156c: v_mov_b32_e32 v56, v58
    dd 0xbf04480e    ; 01570: s_cmp_lt_i32 s14, s72
    dd 0xc9087d37, 0x37367336    ; 01574: v_dual_add_f32 v55, v55, v62 :: v_dual_add_f32 v54, v54, v57
    dd 0x7e72033d    ; 0157c: v_mov_b32_e32 v57, v61
    dd 0xbf8701a3    ; 01580: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0x7e7002e9, 0xb6db6d38    ; 01584: v_mov_b32_dpp v56, v56 dpp8:[5,5,5,5,5,5,5,5]
    dd 0x983780c1    ; 0158c: s_cselect_b32 s55, -1, 0
    dd 0xcf20413c, 0x00000136, 0x3600403e    ; 01590: v_dual_mov_b32 v62, v60 :: v_dual_add_f32 v54, v54, v64
    dd 0xbf870193    ; 0159c: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x7e7202e9, 0xb6db6d39    ; 015a0: v_mov_b32_dpp v57, v57 dpp8:[5,5,5,5,5,5,5,5]
    dd 0x066e7137    ; 015a8: v_add_f32_e32 v55, v55, v56
    dd 0x8b028447    ; 015ac: s_and_b32 s2, s71, 4
    dd 0xbf8701d3    ; 015b0: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_4) | instid1(VALU_DEP_3)
    dd 0x7e7c02e9, 0xb6db6d3e    ; 015b4: v_mov_b32_dpp v62, v62 dpp8:[5,5,5,5,5,5,5,5]
    dd 0x7e70033b    ; 015bc: v_mov_b32_e32 v56, v59
    dd 0x84038947    ; 015c0: s_lshl_b32 s3, s71, 9
    dd 0xcf108137, 0x0039013a, 0x39000037    ; 015c4: v_dual_add_f32 v55, v55, v57 :: v_dual_mov_b32 v57, v58
    dd 0x7e7402e9, 0xffffff3a    ; 015d0: v_mov_b32_dpp v58, v58 dpp8:[7,7,7,7,7,7,7,7]
    dd 0x7e7002e9, 0xb6db6d38    ; 015d8: v_mov_b32_dpp v56, v56 dpp8:[5,5,5,5,5,5,5,5]
    dd 0x066c7d36    ; 015e0: v_add_f32_e32 v54, v54, v62
    dd 0x84028902    ; 015e4: s_lshl_b32 s2, s2, 9
    dd 0x7e7202e9, 0xdb6db639    ; 015e8: v_mov_b32_dpp v57, v57 dpp8:[6,6,6,6,6,6,6,6]
    dd 0xca20013d, 0x3e64b002    ; 015f0: v_dual_mov_b32 v62, v61 :: v_dual_add_nc_u32 v101, s2, v88
    dd 0x7e7a02e9, 0xffffff3d    ; 015f8: v_mov_b32_dpp v61, v61 dpp8:[7,7,7,7,7,7,7,7]
    dd 0xbf870003    ; 01600: s_delay_alu instid0(VALU_DEP_3)
    dd 0xc9087136, 0x36367337    ; 01604: v_dual_add_f32 v54, v54, v56 :: v_dual_add_f32 v55, v55, v57
    dd 0xbf882f9f    ; 0160c: s_wait_alu depctr_va_vdst(2)
    dd 0xdb7c0200, 0x00002a65    ; 01610: ds_store_b128 v101, v[42:45] offset:512
    dd 0x7e7c02e9, 0xdb6db63e    ; 01618: v_mov_b32_dpp v62, v62 dpp8:[6,6,6,6,6,6,6,6]
    dd 0xdb7c0400, 0x00002e65    ; 01620: ds_store_b128 v101, v[46:49] offset:1024
    dd 0xdb7c0000, 0x00002665    ; 01628: ds_store_b128 v101, v[38:41]
    dd 0x8c02ff03, 0x00000600    ; 01630: s_or_b32 s2, s3, 0x600
    dd 0xbf88ff83    ; 01638: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e4c033c    ; 0163c: v_mov_b32_e32 v38, v60
    dd 0x7e7802e9, 0xffffff3c    ; 01640: v_mov_b32_dpp v60, v60 dpp8:[7,7,7,7,7,7,7,7]
    dd 0xc9207d37, 0x2766b002    ; 01648: v_dual_add_f32 v39, v55, v62 :: v_dual_add_nc_u32 v102, s2, v88
    dd 0xbf03480e    ; 01650: s_cmp_ge_i32 s14, s72
    dd 0xbf870003    ; 01654: s_delay_alu instid0(VALU_DEP_3)
    dd 0x7e4c02e9, 0xdb6db626    ; 01658: v_mov_b32_dpp v38, v38 dpp8:[6,6,6,6,6,6,6,6]
    dd 0x7e50033b    ; 01660: v_mov_b32_e32 v40, v59
    dd 0x7e7602e9, 0xffffff3b    ; 01664: v_mov_b32_dpp v59, v59 dpp8:[7,7,7,7,7,7,7,7]
    dd 0x064e7527    ; 0166c: v_add_f32_e32 v39, v39, v58
    dd 0xbf884f9f    ; 01670: s_wait_alu depctr_va_vdst(4)
    dd 0xdb7c0000, 0x00003266    ; 01674: ds_store_b128 v102, v[50:53]
    dd 0x064c4d36    ; 0167c: v_add_f32_e32 v38, v54, v38
    dd 0x7e5002e9, 0xdb6db628    ; 01680: v_mov_b32_dpp v40, v40 dpp8:[6,6,6,6,6,6,6,6]
    dd 0xbf870091    ; 01688: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xc9087b27, 0x27265126    ; 0168c: v_dual_add_f32 v39, v39, v61 :: v_dual_add_f32 v38, v38, v40
    dd 0x064c7926    ; 01694: v_add_f32_e32 v38, v38, v60
    dd 0xbf870091    ; 01698: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x064c7726    ; 0169c: v_add_f32_e32 v38, v38, v59
    dd 0x06a04d27    ; 016a0: v_add_f32_e32 v80, v39, v38
    dd 0xbf880f9f    ; 016a4: s_wait_alu depctr_va_vdst(0)
    dd 0xbfa2000d    ; 016a8: s_cbranch_scc1 13
    dd 0xcc084026, 0x1a022d22    ; 016ac: v_pk_min_i16 v38, v34, v22
    dd 0xbf870091    ; 016b4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcc314026, 0x1c0a0d26    ; 016b8: v_pk_min3_i16 v38, v38, v6, v2
    dd 0x7c744cff, 0xffff8000    ; 016c0: v_cmp_eq_u16_e32 vcc_lo, 0x8000, v38.l
    dd 0xbf870002    ; 016c8: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd43a1002, 0x02024cff, 0xffff8000    ; 016cc: v_cmp_eq_u16_e64 s2, 0x8000, v38.h op_sel:[0,1,0]
    dd 0x8c6a026a    ; 016d8: s_or_b32 vcc_lo, vcc_lo, s2
    dd 0xbfa416ef    ; 016dc: s_cbranch_vccnz 5871
    dd 0x8b027e37    ; 016e0: s_and_b32 s2, s55, exec_lo
    dd 0xbfa10025    ; 016e4: s_cbranch_scc0 37
    dd 0xbe9c0004    ; 016e8: s_mov_b32 s28, s4
    dd 0xbea40006    ; 016ec: s_mov_b32 s36, s6
    dd 0xbea80008    ; 016f0: s_mov_b32 s40, s8
    dd 0xbe9f0080    ; 016f4: s_mov_b32 s31, 0
    dd 0xbe9e00ff, 0x00ffffff    ; 016f8: s_mov_b32 s30, 0xffffff
    dd 0xbea7001f    ; 01700: s_mov_b32 s39, s31
    dd 0xbea6001e    ; 01704: s_mov_b32 s38, s30
    dd 0xbeaa001e    ; 01708: s_mov_b32 s42, s30
    dd 0xbeab001f    ; 0170c: s_mov_b32 s43, s31
    dd 0xbe8e001e    ; 01710: s_mov_b32 s14, s30
    dd 0xbe8f001f    ; 01714: s_mov_b32 s15, s31
    dd 0xbe9000ff, 0x80008000    ; 01718: s_mov_b32 s16, 0x80008000
    dd 0x8c8cfe0a, 0x00000000, 0xfe000000    ; 01720: s_or_b64 s[12:13], s[10:11], 0xfe00000000000000
    dd 0xbe910010    ; 0172c: s_mov_b32 s17, s16
    dd 0xbe920010    ; 01730: s_mov_b32 s18, s16
    dd 0xbe930010    ; 01734: s_mov_b32 s19, s16
    dd 0xbf870009    ; 01738: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x7e503a12    ; 0173c: v_mov_b64_e32 v[40:41], s[18:19]
    dd 0xbf88ff83    ; 01740: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e4c3a10    ; 01744: v_mov_b64_e32 v[38:39], s[16:17]
    dd 0xbf880f9f    ; 01748: s_wait_alu depctr_va_vdst(0)
    dd 0xc407407c, 0x408c3826, 0x00000001    ; 0174c: buffer_store_b128 v[38:41], v1, s[28:31], null offen scope:SCOPE_SYS
    dd 0xc407407c, 0x408c4826, 0x00000001    ; 01758: buffer_store_b128 v[38:41], v1, s[36:39], null offen scope:SCOPE_SYS
    dd 0xc407407c, 0x408c5026, 0x00000001    ; 01764: buffer_store_b128 v[38:41], v1, s[40:43], null offen scope:SCOPE_SYS
    dd 0xc407407c, 0x408c1826, 0x00000001    ; 01770: buffer_store_b128 v[38:41], v1, s[12:15], null offen scope:SCOPE_SYS
    dd 0xbfc50000    ; 0177c: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 01780: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e020280    ; 01784: v_mov_b32_e32 v1, 0
    dd 0xcc3d1026, 0x1a01e522    ; 01788: v_fma_mix_f32_bf16 v38, v34, 1.0, 0 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1822, 0x1a01e522    ; 01790: v_fma_mix_f32_bf16 v34, v34, 1.0, 0 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0x30723490    ; 01798: v_lshlrev_b32_e32 v57, 16, v26
    dd 0x30701c90    ; 0179c: v_lshlrev_b32_e32 v56, 16, v14
    dd 0x30763c90    ; 017a0: v_lshlrev_b32_e32 v59, 16, v30
    dd 0x30742490    ; 017a4: v_lshlrev_b32_e32 v58, 16, v18
    dd 0x367a34ff, 0xffff0000    ; 017a8: v_and_b32_e32 v61, 0xffff0000, v26
    dd 0x36781cff, 0xffff0000    ; 017b0: v_and_b32_e32 v60, 0xffff0000, v14
    dd 0x367e3cff, 0xffff0000    ; 017b8: v_and_b32_e32 v63, 0xffff0000, v30
    dd 0x367c24ff, 0xffff0000    ; 017c0: v_and_b32_e32 v62, 0xffff0000, v18
    dd 0xcc3d100e, 0x1a01e523    ; 017c8: v_fma_mix_f32_bf16 v14, v35, 1.0, 0 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1812, 0x1a01e523    ; 017d0: v_fma_mix_f32_bf16 v18, v35, 1.0, 0 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0x30823690    ; 017d8: v_lshlrev_b32_e32 v65, 16, v27
    dd 0x30801e90    ; 017dc: v_lshlrev_b32_e32 v64, 16, v15
    dd 0x30863e90    ; 017e0: v_lshlrev_b32_e32 v67, 16, v31
    dd 0x30842690    ; 017e4: v_lshlrev_b32_e32 v66, 16, v19
    dd 0x368a36ff, 0xffff0000    ; 017e8: v_and_b32_e32 v69, 0xffff0000, v27
    dd 0x36881eff, 0xffff0000    ; 017f0: v_and_b32_e32 v68, 0xffff0000, v15
    dd 0x368e3eff, 0xffff0000    ; 017f8: v_and_b32_e32 v71, 0xffff0000, v31
    dd 0x368c26ff, 0xffff0000    ; 01800: v_and_b32_e32 v70, 0xffff0000, v19
    dd 0xcc3d100f, 0x1a01e524    ; 01808: v_fma_mix_f32_bf16 v15, v36, 1.0, 0 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1813, 0x1a01e524    ; 01810: v_fma_mix_f32_bf16 v19, v36, 1.0, 0 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0x30923890    ; 01818: v_lshlrev_b32_e32 v73, 16, v28
    dd 0x30902090    ; 0181c: v_lshlrev_b32_e32 v72, 16, v16
    dd 0x30964090    ; 01820: v_lshlrev_b32_e32 v75, 16, v32
    dd 0x30942890    ; 01824: v_lshlrev_b32_e32 v74, 16, v20
    dd 0x369a38ff, 0xffff0000    ; 01828: v_and_b32_e32 v77, 0xffff0000, v28
    dd 0x369820ff, 0xffff0000    ; 01830: v_and_b32_e32 v76, 0xffff0000, v16
    dd 0x36a640ff, 0xffff0000    ; 01838: v_and_b32_e32 v83, 0xffff0000, v32
    dd 0x36a428ff, 0xffff0000    ; 01840: v_and_b32_e32 v82, 0xffff0000, v20
    dd 0xcc3d1010, 0x1a01e525    ; 01848: v_fma_mix_f32_bf16 v16, v37, 1.0, 0 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1814, 0x1a01e525    ; 01850: v_fma_mix_f32_bf16 v20, v37, 1.0, 0 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0x30aa3a90    ; 01858: v_lshlrev_b32_e32 v85, 16, v29
    dd 0x30a82290    ; 0185c: v_lshlrev_b32_e32 v84, 16, v17
    dd 0x30ae4290    ; 01860: v_lshlrev_b32_e32 v87, 16, v33
    dd 0x30ac2a90    ; 01864: v_lshlrev_b32_e32 v86, 16, v21
    dd 0x36b23aff, 0xffff0000    ; 01868: v_and_b32_e32 v89, 0xffff0000, v29
    dd 0x36b022ff, 0xffff0000    ; 01870: v_and_b32_e32 v88, 0xffff0000, v17
    dd 0x36b642ff, 0xffff0000    ; 01878: v_and_b32_e32 v91, 0xffff0000, v33
    dd 0x36b42aff, 0xffff0000    ; 01880: v_and_b32_e32 v90, 0xffff0000, v21
    dd 0xcc3d1011, 0x1c99e516    ; 01888: v_fma_mix_f32_bf16 v17, v22, 1.0, v38 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1815, 0x1c89e516    ; 01890: v_fma_mix_f32_bf16 v21, v22, 1.0, v34 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d100e, 0x1c39e517    ; 01898: v_fma_mix_f32_bf16 v14, v23, 1.0, v14 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1812, 0x1c49e517    ; 018a0: v_fma_mix_f32_bf16 v18, v23, 1.0, v18 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d100f, 0x1c3de518    ; 018a8: v_fma_mix_f32_bf16 v15, v24, 1.0, v15 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1813, 0x1c4de518    ; 018b0: v_fma_mix_f32_bf16 v19, v24, 1.0, v19 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1010, 0x1c41e519    ; 018b8: v_fma_mix_f32_bf16 v16, v25, 1.0, v16 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1814, 0x1c51e519    ; 018c0: v_fma_mix_f32_bf16 v20, v25, 1.0, v20 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1011, 0x1c45e506    ; 018c8: v_fma_mix_f32_bf16 v17, v6, 1.0, v17 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1806, 0x1c55e506    ; 018d0: v_fma_mix_f32_bf16 v6, v6, 1.0, v21 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d100e, 0x1c39e507    ; 018d8: v_fma_mix_f32_bf16 v14, v7, 1.0, v14 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1807, 0x1c49e507    ; 018e0: v_fma_mix_f32_bf16 v7, v7, 1.0, v18 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d100f, 0x1c3de508    ; 018e8: v_fma_mix_f32_bf16 v15, v8, 1.0, v15 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1808, 0x1c4de508    ; 018f0: v_fma_mix_f32_bf16 v8, v8, 1.0, v19 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1010, 0x1c41e509    ; 018f8: v_fma_mix_f32_bf16 v16, v9, 1.0, v16 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1809, 0x1c51e509    ; 01900: v_fma_mix_f32_bf16 v9, v9, 1.0, v20 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1011, 0x1c45e502    ; 01908: v_fma_mix_f32_bf16 v17, v2, 1.0, v17 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1802, 0x1c19e502    ; 01910: v_fma_mix_f32_bf16 v2, v2, 1.0, v6 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1006, 0x1c39e503    ; 01918: v_fma_mix_f32_bf16 v6, v3, 1.0, v14 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1803, 0x1c1de503    ; 01920: v_fma_mix_f32_bf16 v3, v3, 1.0, v7 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1007, 0x1c3de504    ; 01928: v_fma_mix_f32_bf16 v7, v4, 1.0, v15 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1804, 0x1c21e504    ; 01930: v_fma_mix_f32_bf16 v4, v4, 1.0, v8 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1008, 0x1c41e505    ; 01938: v_fma_mix_f32_bf16 v8, v5, 1.0, v16 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1805, 0x1c25e505    ; 01940: v_fma_mix_f32_bf16 v5, v5, 1.0, v9 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xd76d0009, 0x02020511    ; 01948: v_cvt_pk_bf16_f32 v9, v17, v2
    dd 0xd76d0006, 0x02020706    ; 01950: v_cvt_pk_bf16_f32 v6, v6, v3
    dd 0xd76d0007, 0x02020907    ; 01958: v_cvt_pk_bf16_f32 v7, v7, v4
    dd 0xaa8cff34, 0x00000060    ; 01960: s_mul_u64 s[12:13], s[52:53], 0x60
    dd 0xd76d0008, 0x02020b08    ; 01968: v_cvt_pk_bf16_f32 v8, v8, v5
    dd 0x8b6a7e37    ; 01970: s_and_b32 vcc_lo, s55, exec_lo
    dd 0xaab0ff34, 0x00002800    ; 01974: s_mul_u64 s[48:49], s[52:53], 0x2800
    dd 0xa98c0c3a    ; 0197c: s_add_nc_u64 s[12:13], s[58:59], s[12:13]
    dd 0xbf883f9f    ; 01980: s_wait_alu depctr_va_vdst(3)
    dd 0xee05c00c, 0x0000000e, 0x00000001    ; 01984: global_load_b128 v[14:17], v1, s[12:13]
    dd 0xbf880f9f    ; 01990: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850004    ; 01994: s_clause 0x4
    dd 0xee05c00c, 0x00000002, 0x00001001    ; 01998: global_load_b128 v[2:5], v1, s[12:13] offset:16
    dd 0xee05c00c, 0x00000014, 0x00003001    ; 019a4: global_load_b128 v[20:23], v1, s[12:13] offset:48
    dd 0xee05c00c, 0x00000028, 0x00002001    ; 019b0: global_load_b128 v[40:43], v1, s[12:13] offset:32
    dd 0xee05c00c, 0x00000034, 0x00005001    ; 019bc: global_load_b128 v[52:55], v1, s[12:13] offset:80
    dd 0xee05c00c, 0x0000002c, 0x00004001    ; 019c8: global_load_b128 v[44:47], v1, s[12:13] offset:64
    dd 0xbfc00004    ; 019d4: s_wait_loadcnt 0x4
    dd 0xcc3d0067, 0x8a020509    ; 019d8: v_fma_mix_f32_bf16 v103, v9, v2, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d087e, 0x8a020509    ; 019e0: v_fma_mix_f32_bf16 v126, v9, v2, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d007f, 0x8a020709    ; 019e8: v_fma_mix_f32_bf16 v127, v9, v3, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d0880, 0x8a020709    ; 019f0: v_fma_mix_f32_bf16 v128, v9, v3, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d0081, 0x8a020909    ; 019f8: v_fma_mix_f32_bf16 v129, v9, v4, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d0882, 0x8a020909    ; 01a00: v_fma_mix_f32_bf16 v130, v9, v4, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d0083, 0x8a020b09    ; 01a08: v_fma_mix_f32_bf16 v131, v9, v5, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d0884, 0x8a020b09    ; 01a10: v_fma_mix_f32_bf16 v132, v9, v5, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d0085, 0x8a020506    ; 01a18: v_fma_mix_f32_bf16 v133, v6, v2, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d0886, 0x8a020506    ; 01a20: v_fma_mix_f32_bf16 v134, v6, v2, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d0087, 0x8a020706    ; 01a28: v_fma_mix_f32_bf16 v135, v6, v3, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d0888, 0x8a020706    ; 01a30: v_fma_mix_f32_bf16 v136, v6, v3, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d0089, 0x8a020906    ; 01a38: v_fma_mix_f32_bf16 v137, v6, v4, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d088a, 0x8a020906    ; 01a40: v_fma_mix_f32_bf16 v138, v6, v4, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d008b, 0x8a020b06    ; 01a48: v_fma_mix_f32_bf16 v139, v6, v5, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d088c, 0x8a020b06    ; 01a50: v_fma_mix_f32_bf16 v140, v6, v5, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d008d, 0x8a020507    ; 01a58: v_fma_mix_f32_bf16 v141, v7, v2, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d088e, 0x8a020507    ; 01a60: v_fma_mix_f32_bf16 v142, v7, v2, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d008f, 0x8a020707    ; 01a68: v_fma_mix_f32_bf16 v143, v7, v3, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d0890, 0x8a020707    ; 01a70: v_fma_mix_f32_bf16 v144, v7, v3, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d0091, 0x8a020907    ; 01a78: v_fma_mix_f32_bf16 v145, v7, v4, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d0892, 0x8a020907    ; 01a80: v_fma_mix_f32_bf16 v146, v7, v4, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d0093, 0x8a020b07    ; 01a88: v_fma_mix_f32_bf16 v147, v7, v5, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d0894, 0x8a020b07    ; 01a90: v_fma_mix_f32_bf16 v148, v7, v5, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d0095, 0x8a020508    ; 01a98: v_fma_mix_f32_bf16 v149, v8, v2, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d0896, 0x8a020508    ; 01aa0: v_fma_mix_f32_bf16 v150, v8, v2, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d0097, 0x8a020708    ; 01aa8: v_fma_mix_f32_bf16 v151, v8, v3, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d0898, 0x8a020708    ; 01ab0: v_fma_mix_f32_bf16 v152, v8, v3, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d0099, 0x8a020908    ; 01ab8: v_fma_mix_f32_bf16 v153, v8, v4, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d089a, 0x8a020908    ; 01ac0: v_fma_mix_f32_bf16 v154, v8, v4, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d009b, 0x8a020b08    ; 01ac8: v_fma_mix_f32_bf16 v155, v8, v5, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d089c, 0x8a020b08    ; 01ad0: v_fma_mix_f32_bf16 v156, v8, v5, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xbfc00000    ; 01ad8: s_wait_loadcnt 0x0
    dd 0xca100134, 0x0302012c    ; 01adc: v_dual_mov_b32 v3, v52 :: v_dual_mov_b32 v2, v44
    dd 0xca100128, 0x04040114    ; 01ae4: v_dual_mov_b32 v4, v40 :: v_dual_mov_b32 v5, v20
    dd 0xcf20812d, 0x00000129, 0x14000034    ; 01aec: v_dual_mov_b32 v52, v45 :: v_dual_mov_b32 v20, v41
    dd 0xbf870223    ; 01af8: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0xcc284006, 0x1a027502    ; 01afc: v_pk_mul_f32 v[6:7], v[2:3], v[58:59]
    dd 0xcc284008, 0x1a027d02    ; 01b04: v_pk_mul_f32 v[8:9], v[2:3], v[62:63]
    dd 0xcc284012, 0x1a027104    ; 01b0c: v_pk_mul_f32 v[18:19], v[4:5], v[56:57]
    dd 0xbf870004    ; 01b14: s_delay_alu instid0(VALU_DEP_4)
    dd 0xcc284018, 0x1a027534    ; 01b18: v_pk_mul_f32 v[24:25], v[52:53], v[58:59]
    dd 0xcc28401a, 0x1a027114    ; 01b20: v_pk_mul_f32 v[26:27], v[20:21], v[56:57]
    dd 0xcc28401c, 0x1a027904    ; 01b28: v_pk_mul_f32 v[28:29], v[4:5], v[60:61]
    dd 0xcc28401e, 0x1a027d34    ; 01b30: v_pk_mul_f32 v[30:31], v[52:53], v[62:63]
    dd 0xcc284020, 0x1a027914    ; 01b38: v_pk_mul_f32 v[32:33], v[20:21], v[60:61]
    dd 0xcc284022, 0x1a028502    ; 01b40: v_pk_mul_f32 v[34:35], v[2:3], v[66:67]
    dd 0xcc284024, 0x1a028104    ; 01b48: v_pk_mul_f32 v[36:37], v[4:5], v[64:65]
    dd 0xcc284026, 0x1a028534    ; 01b50: v_pk_mul_f32 v[38:39], v[52:53], v[66:67]
    dd 0xcc284028, 0x1a028114    ; 01b58: v_pk_mul_f32 v[40:41], v[20:21], v[64:65]
    dd 0xcc28402c, 0x1a028d02    ; 01b60: v_pk_mul_f32 v[44:45], v[2:3], v[70:71]
    dd 0xcc284030, 0x1a028904    ; 01b68: v_pk_mul_f32 v[48:49], v[4:5], v[68:69]
    dd 0xcc284032, 0x1a028d34    ; 01b70: v_pk_mul_f32 v[50:51], v[52:53], v[70:71]
    dd 0xcc28405c, 0x1a028914    ; 01b78: v_pk_mul_f32 v[92:93], v[20:21], v[68:69]
    dd 0xcc28405e, 0x1a029502    ; 01b80: v_pk_mul_f32 v[94:95], v[2:3], v[74:75]
    dd 0xcc284060, 0x1a029104    ; 01b88: v_pk_mul_f32 v[96:97], v[4:5], v[72:73]
    dd 0xcc284062, 0x1a029534    ; 01b90: v_pk_mul_f32 v[98:99], v[52:53], v[74:75]
    dd 0xcc284068, 0x1a029114    ; 01b98: v_pk_mul_f32 v[104:105], v[20:21], v[72:73]
    dd 0xcc28406a, 0x1a02a502    ; 01ba0: v_pk_mul_f32 v[106:107], v[2:3], v[82:83]
    dd 0xcc28406c, 0x1a029904    ; 01ba8: v_pk_mul_f32 v[108:109], v[4:5], v[76:77]
    dd 0xcc28406e, 0x1a02a534    ; 01bb0: v_pk_mul_f32 v[110:111], v[52:53], v[82:83]
    dd 0xcc284070, 0x1a029914    ; 01bb8: v_pk_mul_f32 v[112:113], v[20:21], v[76:77]
    dd 0xcc284072, 0x1a02ad02    ; 01bc0: v_pk_mul_f32 v[114:115], v[2:3], v[86:87]
    dd 0xcc284074, 0x1a02a904    ; 01bc8: v_pk_mul_f32 v[116:117], v[4:5], v[84:85]
    dd 0xcc284076, 0x1a02ad34    ; 01bd0: v_pk_mul_f32 v[118:119], v[52:53], v[86:87]
    dd 0xcc284078, 0x1a02a914    ; 01bd8: v_pk_mul_f32 v[120:121], v[20:21], v[84:85]
    dd 0xcc28407a, 0x1a02b502    ; 01be0: v_pk_mul_f32 v[122:123], v[2:3], v[90:91]
    dd 0xcc28407c, 0x1a02b104    ; 01be8: v_pk_mul_f32 v[124:125], v[4:5], v[88:89]
    dd 0xcc284034, 0x1a02b534    ; 01bf0: v_pk_mul_f32 v[52:53], v[52:53], v[90:91]
    dd 0xcc284014, 0x1a02b114    ; 01bf8: v_pk_mul_f32 v[20:21], v[20:21], v[88:89]
    dd 0x06042712    ; 01c00: v_add_f32_e32 v2, v18, v19
    dd 0xc908371a, 0x03043b1c    ; 01c04: v_dual_add_f32 v3, v26, v27 :: v_dual_add_f32 v4, v28, v29
    dd 0x060a4320    ; 01c0c: v_add_f32_e32 v5, v32, v33
    dd 0xbf870193    ; 01c10: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf104124, 0x00250102, 0x02000612    ; 01c14: v_dual_add_f32 v18, v36, v37 :: v_dual_add_f32 v2, v2, v6
    dd 0x06063103    ; 01c20: v_add_f32_e32 v3, v3, v24
    dd 0xbf870193    ; 01c24: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xc9081104, 0x04043d05    ; 01c28: v_dual_add_f32 v4, v4, v8 :: v_dual_add_f32 v5, v5, v30
    dd 0x060c4512    ; 01c30: v_add_f32_e32 v6, v18, v34
    dd 0xbf870193    ; 01c34: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xc9080f02, 0x02023303    ; 01c38: v_dual_add_f32 v2, v2, v7 :: v_dual_add_f32 v3, v3, v25
    dd 0xc9081304, 0x04043f05    ; 01c40: v_dual_add_f32 v4, v4, v9 :: v_dual_add_f32 v5, v5, v31
    dd 0xbf870193    ; 01c48: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x060c4706    ; 01c4c: v_add_f32_e32 v6, v6, v35
    dd 0x0604cf02    ; 01c50: v_add_f32_e32 v2, v2, v103
    dd 0xbf870193    ; 01c54: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xc908ff03, 0x0304fd04    ; 01c58: v_dual_add_f32 v3, v3, v127 :: v_dual_add_f32 v4, v4, v126
    dd 0xcf104105, 0x00800106, 0x07008505    ; 01c60: v_dual_add_f32 v5, v5, v128 :: v_dual_add_f32 v7, v6, v133
    dd 0x06105328    ; 01c6c: v_add_f32_e32 v8, v40, v41
    dd 0x06126330    ; 01c70: v_add_f32_e32 v9, v48, v49
    dd 0xbf870214    ; 01c74: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd76d0002, 0x02020902    ; 01c78: v_cvt_pk_bf16_f32 v2, v2, v4
    dd 0xd76d0006, 0x02020b03    ; 01c80: v_cvt_pk_bf16_f32 v6, v3, v5
    dd 0x0606bb5c    ; 01c88: v_add_f32_e32 v3, v92, v93
    dd 0xbf870214    ; 01c8c: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xc9084d08, 0x04045909    ; 01c90: v_dual_add_f32 v4, v8, v38 :: v_dual_add_f32 v5, v9, v44
    dd 0x363804ff, 0xffff0000    ; 01c98: v_and_b32_e32 v28, 0xffff0000, v2
    dd 0xbe8200ff, 0xffff0000    ; 01ca0: s_mov_b32 s2, 0xffff0000
    dd 0xbf870199    ; 01ca8: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf452090, 0x00060002, 0x1d40061b    ; 01cac: v_dual_lshlrev_b32 v27, 16, v6 :: v_dual_bitop2_b32 v29, s2, v6 bitop3:0x40
    dd 0xcf444090, 0x00020104, 0x1200271a    ; 01cb8: v_dual_lshlrev_b32 v26, 16, v2 :: v_dual_add_f32 v18, v4, v39
    dd 0x06265b05    ; 01cc4: v_add_f32_e32 v19, v5, v45
    dd 0xbf870223    ; 01cc8: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0xcc284004, 0x1a02390e    ; 01ccc: v_pk_mul_f32 v[4:5], v[14:15], v[28:29]
    dd 0x06066503    ; 01cd4: v_add_f32_e32 v3, v3, v50
    dd 0xcc284008, 0x1a02350e    ; 01cd8: v_pk_mul_f32 v[8:9], v[14:15], v[26:27]
    dd 0xbf870194    ; 01ce0: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xc9090f12, 0x12130d13    ; 01ce4: v_dual_add_f32 v18, v18, v135 :: v_dual_add_f32 v19, v19, v134
    dd 0xc9080b04, 0x67046703    ; 01cec: v_dual_add_f32 v103, v4, v5 :: v_dual_add_f32 v4, v3, v51
    dd 0xbf870223    ; 01cf4: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0x06fc1308    ; 01cf8: v_add_f32_e32 v126, v8, v9
    dd 0x060ac360    ; 01cfc: v_add_f32_e32 v5, v96, v97
    dd 0xd76d0003, 0x02022707    ; 01d00: v_cvt_pk_bf16_f32 v3, v7, v19
    dd 0x0610d368    ; 01d08: v_add_f32_e32 v8, v104, v105
    dd 0x06091104    ; 01d0c: v_add_f32_e32 v4, v4, v136
    dd 0xbf8704a4    ; 01d10: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf10416c, 0x006d0105, 0x05005e09    ; 01d14: v_dual_add_f32 v9, v108, v109 :: v_dual_add_f32 v5, v5, v94
    dd 0xbe8200ff, 0xffff0000    ; 01d20: s_mov_b32 s2, 0xffff0000
    dd 0xcf452090, 0x00030002, 0x2040031e    ; 01d28: v_dual_lshlrev_b32 v30, 16, v3 :: v_dual_bitop2_b32 v32, s2, v3 bitop3:0x40
    dd 0xbf870193    ; 01d34: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd76d0007, 0x02020912    ; 01d38: v_cvt_pk_bf16_f32 v7, v18, v4
    dd 0xc908c508, 0x0404bf05    ; 01d40: v_dual_add_f32 v4, v8, v98 :: v_dual_add_f32 v5, v5, v95
    dd 0xcf104109, 0x006a0170, 0x12007108    ; 01d48: v_dual_add_f32 v8, v9, v106 :: v_dual_add_f32 v18, v112, v113
    dd 0xbe8200ff, 0xffff0000    ; 01d54: s_mov_b32 s2, 0xffff0000
    dd 0xbf870483    ; 01d5c: s_delay_alu instid0(VALU_DEP_3) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x00070002, 0x2140071f    ; 01d60: v_dual_lshlrev_b32 v31, 16, v7 :: v_dual_bitop2_b32 v33, s2, v7 bitop3:0x40
    dd 0xbf870193    ; 01d6c: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xc9091b05, 0x1318c704    ; 01d70: v_dual_add_f32 v19, v5, v141 :: v_dual_add_f32 v24, v4, v99
    dd 0x0632d708    ; 01d78: v_add_f32_e32 v25, v8, v107
    dd 0xbf870213    ; 01d7c: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xcc284004, 0x1a02410e    ; 01d80: v_pk_mul_f32 v[4:5], v[14:15], v[32:33]
    dd 0xcc284008, 0x1a023d0e    ; 01d88: v_pk_mul_f32 v[8:9], v[14:15], v[30:31]
    dd 0xbf870194    ; 01d90: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf104112, 0x006e0118, 0x18008f12    ; 01d94: v_dual_add_f32 v18, v18, v110 :: v_dual_add_f32 v24, v24, v143
    dd 0xcf104119, 0x008e0104, 0x7f000519    ; 01da0: v_dual_add_f32 v25, v25, v142 :: v_dual_add_f32 v127, v4, v5
    dd 0xbf8701a2    ; 01dac: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xc9081308, 0x8004df12    ; 01db0: v_dual_add_f32 v128, v8, v9 :: v_dual_add_f32 v5, v18, v111
    dd 0x0610eb74    ; 01db8: v_add_f32_e32 v8, v116, v117
    dd 0xd76d0004, 0x02023313    ; 01dbc: v_cvt_pk_bf16_f32 v4, v19, v25
    dd 0x0612f378    ; 01dc4: v_add_f32_e32 v9, v120, v121
    dd 0xbf870004    ; 01dc8: s_delay_alu instid0(VALU_DEP_4)
    dd 0xc908fb7c, 0x12052105    ; 01dcc: v_dual_add_f32 v18, v124, v125 :: v_dual_add_f32 v5, v5, v144
    dd 0xbe8200ff, 0xffff0000    ; 01dd4: s_mov_b32 s2, 0xffff0000
    dd 0xbf870483    ; 01ddc: s_delay_alu instid0(VALU_DEP_3) | instid1(SALU_CYCLE_1)
    dd 0xcf112108, 0x00720002, 0x24400413    ; 01de0: v_dual_add_f32 v19, v8, v114 :: v_dual_bitop2_b32 v36, s2, v4 bitop3:0x40
    dd 0xbf870193    ; 01dec: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xc922ed09, 0x09220890    ; 01df0: v_dual_add_f32 v9, v9, v118 :: v_dual_lshlrev_b32 v34, 16, v4
    dd 0xd76d0008, 0x02020b18    ; 01df8: v_cvt_pk_bf16_f32 v8, v24, v5
    dd 0xbf870193    ; 01e00: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xc908e713, 0x0512f512    ; 01e04: v_dual_add_f32 v5, v19, v115 :: v_dual_add_f32 v18, v18, v122
    dd 0xc9082b14, 0x1808ef09    ; 01e0c: v_dual_add_f32 v24, v20, v21 :: v_dual_add_f32 v9, v9, v119
    dd 0xbe8200ff, 0xffff0000    ; 01e14: s_mov_b32 s2, 0xffff0000
    dd 0xbf870483    ; 01e1c: s_delay_alu instid0(VALU_DEP_3) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x00080002, 0x25400823    ; 01e20: v_dual_lshlrev_b32 v35, 16, v8 :: v_dual_bitop2_b32 v37, s2, v8 bitop3:0x40
    dd 0xbf870193    ; 01e2c: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf104105, 0x00950112, 0x19007b05    ; 01e30: v_dual_add_f32 v5, v5, v149 :: v_dual_add_f32 v25, v18, v123
    dd 0x06132f09    ; 01e3c: v_add_f32_e32 v9, v9, v151
    dd 0xbf870213    ; 01e40: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xcc284012, 0x1a02490e    ; 01e44: v_pk_mul_f32 v[18:19], v[14:15], v[36:37]
    dd 0xcc284014, 0x1a02450e    ; 01e4c: v_pk_mul_f32 v[20:21], v[14:15], v[34:35]
    dd 0xbf8701a4    ; 01e54: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xcf104118, 0x00340119, 0x26009618    ; 01e58: v_dual_add_f32 v24, v24, v52 :: v_dual_add_f32 v38, v25, v150
    dd 0x7e320336    ; 01e64: v_mov_b32_e32 v25, v54
    dd 0xc9082712, 0x72722b14    ; 01e68: v_dual_add_f32 v114, v18, v19 :: v_dual_add_f32 v115, v20, v21
    dd 0xbf870213    ; 01e70: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x06286b18    ; 01e74: v_add_f32_e32 v20, v24, v53
    dd 0xd76d0005, 0x02024d05    ; 01e78: v_cvt_pk_bf16_f32 v5, v5, v38
    dd 0xca10012e, 0x18120116    ; 01e80: v_dual_mov_b32 v24, v46 :: v_dual_mov_b32 v19, v22
    dd 0xbf870193    ; 01e88: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf20412a, 0x00000114, 0x16009812    ; 01e8c: v_dual_mov_b32 v18, v42 :: v_dual_add_f32 v22, v20, v152
    dd 0x364c0aff, 0xffff0000    ; 01e98: v_and_b32_e32 v38, 0xffff0000, v5
    dd 0xbf870223    ; 01ea0: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0xcc284014, 0x1a027518    ; 01ea4: v_pk_mul_f32 v[20:21], v[24:25], v[58:59]
    dd 0xcc284028, 0x1a027d18    ; 01eac: v_pk_mul_f32 v[40:41], v[24:25], v[62:63]
    dd 0xcc28402c, 0x1a027112    ; 01eb4: v_pk_mul_f32 v[44:45], v[18:19], v[56:57]
    dd 0xcc284030, 0x1a027912    ; 01ebc: v_pk_mul_f32 v[48:49], v[18:19], v[60:61]
    dd 0xcc284032, 0x1a028518    ; 01ec4: v_pk_mul_f32 v[50:51], v[24:25], v[66:67]
    dd 0xcc284034, 0x1a028112    ; 01ecc: v_pk_mul_f32 v[52:53], v[18:19], v[64:65]
    dd 0xcc28405c, 0x1a028d18    ; 01ed4: v_pk_mul_f32 v[92:93], v[24:25], v[70:71]
    dd 0xcc28405e, 0x1a028912    ; 01edc: v_pk_mul_f32 v[94:95], v[18:19], v[68:69]
    dd 0xcc284060, 0x1a029518    ; 01ee4: v_pk_mul_f32 v[96:97], v[24:25], v[74:75]
    dd 0xcc284062, 0x1a029112    ; 01eec: v_pk_mul_f32 v[98:99], v[18:19], v[72:73]
    dd 0xcc284068, 0x1a02a518    ; 01ef4: v_pk_mul_f32 v[104:105], v[24:25], v[82:83]
    dd 0xcc28406a, 0x1a029912    ; 01efc: v_pk_mul_f32 v[106:107], v[18:19], v[76:77]
    dd 0xcc28406c, 0x1a02ad18    ; 01f04: v_pk_mul_f32 v[108:109], v[24:25], v[86:87]
    dd 0xcc28406e, 0x1a02a912    ; 01f0c: v_pk_mul_f32 v[110:111], v[18:19], v[84:85]
    dd 0xcc284018, 0x1a02b518    ; 01f14: v_pk_mul_f32 v[24:25], v[24:25], v[90:91]
    dd 0xcc284070, 0x1a02b112    ; 01f1c: v_pk_mul_f32 v[112:113], v[18:19], v[88:89]
    dd 0x06245b2c    ; 01f24: v_add_f32_e32 v18, v44, v45
    dd 0x06266330    ; 01f28: v_add_f32_e32 v19, v48, v49
    dd 0xc9086b34, 0x272abf5e    ; 01f2c: v_dual_add_f32 v39, v52, v53 :: v_dual_add_f32 v42, v94, v95
    dd 0x0658c762    ; 01f34: v_add_f32_e32 v44, v98, v99
    dd 0xbf870214    ; 01f38: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x06242912    ; 01f3c: v_add_f32_e32 v18, v18, v20
    dd 0x06265113    ; 01f40: v_add_f32_e32 v19, v19, v40
    dd 0xbf870194    ; 01f44: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xc9086527, 0x1426b92a    ; 01f48: v_dual_add_f32 v20, v39, v50 :: v_dual_add_f32 v39, v42, v92
    dd 0xcf10412c, 0x00600112, 0x12001528    ; 01f50: v_dual_add_f32 v40, v44, v96 :: v_dual_add_f32 v18, v18, v21
    dd 0xbf870192    ; 01f5c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xc9085313, 0x13146714    ; 01f60: v_dual_add_f32 v19, v19, v41 :: v_dual_add_f32 v20, v20, v51
    dd 0x062abb27    ; 01f68: v_add_f32_e32 v21, v39, v93
    dd 0xbf870193    ; 01f6c: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x064ec328    ; 01f70: v_add_f32_e32 v39, v40, v97
    dd 0xc9090312, 0x12130513    ; 01f74: v_dual_add_f32 v18, v18, v129 :: v_dual_add_f32 v19, v19, v130
    dd 0xbf870193    ; 01f7c: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xc9091314, 0x14151515    ; 01f80: v_dual_add_f32 v20, v20, v137 :: v_dual_add_f32 v21, v21, v138
    dd 0xcf104127, 0x0091016a, 0x27006b2d    ; 01f88: v_dual_add_f32 v45, v39, v145 :: v_dual_add_f32 v39, v106, v107
    dd 0xbf870223    ; 01f94: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0xd76d0012, 0x02022712    ; 01f98: v_cvt_pk_bf16_f32 v18, v18, v19
    dd 0x0650df6e    ; 01fa0: v_add_f32_e32 v40, v110, v111
    dd 0xd76d0013, 0x02022b14    ; 01fa4: v_cvt_pk_bf16_f32 v19, v20, v21
    dd 0xd76d0009, 0x02022d09    ; 01fac: v_cvt_pk_bf16_f32 v9, v9, v22
    dd 0xbe8200ff, 0xffff0000    ; 01fb4: s_mov_b32 s2, 0xffff0000
    dd 0xbf8704a9    ; 01fbc: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf112127, 0x00680002, 0x30401214    ; 01fc0: v_dual_add_f32 v20, v39, v104 :: v_dual_bitop2_b32 v48, s2, v18 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 01fcc: s_mov_b32 s2, 0xffff0000
    dd 0xcf452090, 0x00120002, 0x2c40132e    ; 01fd4: v_dual_lshlrev_b32 v46, 16, v18 :: v_dual_bitop2_b32 v44, s2, v19 bitop3:0x40
    dd 0xbf870242    ; 01fe0: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_3) | instid1(VALU_DEP_4)
    dd 0xcf444090, 0x00130114, 0x1400692a    ; 01fe4: v_dual_lshlrev_b32 v42, 16, v19 :: v_dual_add_f32 v20, v20, v105
    dd 0x062ad928    ; 01ff0: v_add_f32_e32 v21, v40, v108
    dd 0x062ce370    ; 01ff4: v_add_f32_e32 v22, v112, v113
    dd 0x364e12ff, 0xffff0000    ; 01ff8: v_and_b32_e32 v39, 0xffff0000, v9
    dd 0xc9232514, 0x14281290    ; 02000: v_dual_add_f32 v20, v20, v146 :: v_dual_lshlrev_b32 v41, 16, v9
    dd 0xbf870193    ; 02008: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xc908db15, 0x15163116    ; 0200c: v_dual_add_f32 v21, v21, v109 :: v_dual_add_f32 v22, v22, v24
    dd 0xcc284032, 0x1a024d0e    ; 02014: v_pk_mul_f32 v[50:51], v[14:15], v[38:39]
    dd 0x30500a90    ; 0201c: v_lshlrev_b32_e32 v40, 16, v5
    dd 0xbf870214    ; 02020: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd76d0014, 0x0202292d    ; 02024: v_cvt_pk_bf16_f32 v20, v45, v20
    dd 0x062b3315    ; 0202c: v_add_f32_e32 v21, v21, v153
    dd 0x062c3316    ; 02030: v_add_f32_e32 v22, v22, v25
    dd 0x06b86732    ; 02034: v_add_f32_e32 v92, v50, v51
    dd 0xcc28400e, 0x1a02510e    ; 02038: v_pk_mul_f32 v[14:15], v[14:15], v[40:41]
    dd 0xbe8200ff, 0xffff0000    ; 02040: s_mov_b32 s2, 0xffff0000
    dd 0xbf8701a9    ; 02048: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xcf452090, 0x00140002, 0x34401432    ; 0204c: v_dual_lshlrev_b32 v50, 16, v20 :: v_dual_bitop2_b32 v52, s2, v20 bitop3:0x40
    dd 0xcf108116, 0x009a012f, 0x36000018    ; 02058: v_dual_add_f32 v24, v22, v154 :: v_dual_mov_b32 v54, v47
    dd 0xc9101f0e, 0x5d16012b    ; 02064: v_dual_add_f32 v93, v14, v15 :: v_dual_mov_b32 v22, v43
    dd 0xbf870192    ; 0206c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd76d0015, 0x02023115    ; 02070: v_cvt_pk_bf16_f32 v21, v21, v24
    dd 0xcc28400e, 0x1a027536    ; 02078: v_pk_mul_f32 v[14:15], v[54:55], v[58:59]
    dd 0xcc284018, 0x1a027d36    ; 02080: v_pk_mul_f32 v[24:25], v[54:55], v[62:63]
    dd 0xbf870004    ; 02088: s_delay_alu instid0(VALU_DEP_4)
    dd 0xcc284038, 0x1a027116    ; 0208c: v_pk_mul_f32 v[56:57], v[22:23], v[56:57]
    dd 0xcc28403a, 0x1a027916    ; 02094: v_pk_mul_f32 v[58:59], v[22:23], v[60:61]
    dd 0xcc28403c, 0x1a028536    ; 0209c: v_pk_mul_f32 v[60:61], v[54:55], v[66:67]
    dd 0xcc28403e, 0x1a028116    ; 020a4: v_pk_mul_f32 v[62:63], v[22:23], v[64:65]
    dd 0xcc284040, 0x1a028d36    ; 020ac: v_pk_mul_f32 v[64:65], v[54:55], v[70:71]
    dd 0xcc284042, 0x1a028916    ; 020b4: v_pk_mul_f32 v[66:67], v[22:23], v[68:69]
    dd 0xcc284044, 0x1a029536    ; 020bc: v_pk_mul_f32 v[68:69], v[54:55], v[74:75]
    dd 0xcc284046, 0x1a029116    ; 020c4: v_pk_mul_f32 v[70:71], v[22:23], v[72:73]
    dd 0xcc284048, 0x1a02a536    ; 020cc: v_pk_mul_f32 v[72:73], v[54:55], v[82:83]
    dd 0xcc28404a, 0x1a029916    ; 020d4: v_pk_mul_f32 v[74:75], v[22:23], v[76:77]
    dd 0xcc28404c, 0x1a02ad36    ; 020dc: v_pk_mul_f32 v[76:77], v[54:55], v[86:87]
    dd 0xcc284052, 0x1a02a916    ; 020e4: v_pk_mul_f32 v[82:83], v[22:23], v[84:85]
    dd 0xcc284036, 0x1a02b536    ; 020ec: v_pk_mul_f32 v[54:55], v[54:55], v[90:91]
    dd 0xcc284016, 0x1a02b116    ; 020f4: v_pk_mul_f32 v[22:23], v[22:23], v[88:89]
    dd 0xcf104138, 0x0039013a, 0x2d003b2b    ; 020fc: v_dual_add_f32 v43, v56, v57 :: v_dual_add_f32 v45, v58, v59
    dd 0x065e7f3e    ; 02108: v_add_f32_e32 v47, v62, v63
    dd 0x06628742    ; 0210c: v_add_f32_e32 v49, v66, v67
    dd 0x06668f46    ; 02110: v_add_f32_e32 v51, v70, v71
    dd 0x066a974a    ; 02114: v_add_f32_e32 v53, v74, v75
    dd 0x0670a752    ; 02118: v_add_f32_e32 v56, v82, v83
    dd 0xcf104116, 0x0017012b, 0x0e000e16    ; 0211c: v_dual_add_f32 v22, v22, v23 :: v_dual_add_f32 v14, v43, v14
    dd 0x062e312d    ; 02128: v_add_f32_e32 v23, v45, v24
    dd 0x0630792f    ; 0212c: v_add_f32_e32 v24, v47, v60
    dd 0x06568131    ; 02130: v_add_f32_e32 v43, v49, v64
    dd 0x065a8933    ; 02134: v_add_f32_e32 v45, v51, v68
    dd 0x065e9135    ; 02138: v_add_f32_e32 v47, v53, v72
    dd 0xc9089938, 0x31166d16    ; 0213c: v_dual_add_f32 v49, v56, v76 :: v_dual_add_f32 v22, v22, v54
    dd 0xc9081f0e, 0x0e0e3317    ; 02144: v_dual_add_f32 v14, v14, v15 :: v_dual_add_f32 v15, v23, v25
    dd 0x062e7b18    ; 0214c: v_add_f32_e32 v23, v24, v61
    dd 0x0630832b    ; 02150: v_add_f32_e32 v24, v43, v65
    dd 0x06328b2d    ; 02154: v_add_f32_e32 v25, v45, v69
    dd 0x0656932f    ; 02158: v_add_f32_e32 v43, v47, v73
    dd 0xc9089b31, 0x2d166f16    ; 0215c: v_dual_add_f32 v45, v49, v77 :: v_dual_add_f32 v22, v22, v55
    dd 0xc909070e, 0x0e0f090f    ; 02164: v_dual_add_f32 v14, v14, v131 :: v_dual_add_f32 v15, v15, v132
    dd 0xc9091717, 0x17191918    ; 0216c: v_dual_add_f32 v23, v23, v139 :: v_dual_add_f32 v24, v24, v140
    dd 0xbf870214    ; 02174: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xcf104119, 0x0093012b, 0x2b009419    ; 02178: v_dual_add_f32 v25, v25, v147 :: v_dual_add_f32 v43, v43, v148
    dd 0xcf10412d, 0x009b0116, 0x2f009c2d    ; 02184: v_dual_add_f32 v45, v45, v155 :: v_dual_add_f32 v47, v22, v156
    dd 0xbf870214    ; 02190: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd76d0016, 0x02021f0e    ; 02194: v_cvt_pk_bf16_f32 v22, v14, v15
    dd 0xd76d0017, 0x02023117    ; 0219c: v_cvt_pk_bf16_f32 v23, v23, v24
    dd 0xbf8704c4    ; 021a4: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_3) | instid1(SALU_CYCLE_1)
    dd 0xd76d0018, 0x02025719    ; 021a8: v_cvt_pk_bf16_f32 v24, v25, v43
    dd 0x366c2aff, 0xffff0000    ; 021b0: v_and_b32_e32 v54, 0xffff0000, v21
    dd 0xd76d0019, 0x02025f2d    ; 021b8: v_cvt_pk_bf16_f32 v25, v45, v47
    dd 0xbe8200ff, 0xffff0000    ; 021c0: s_mov_b32 s2, 0xffff0000
    dd 0xcf452090, 0x00160002, 0x3140162f    ; 021c8: v_dual_lshlrev_b32 v47, 16, v22 :: v_dual_bitop2_b32 v49, s2, v22 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 021d4: s_mov_b32 s2, 0xffff0000
    dd 0xbf8704a9    ; 021dc: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x00170002, 0x2d40172b    ; 021e0: v_dual_lshlrev_b32 v43, 16, v23 :: v_dual_bitop2_b32 v45, s2, v23 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 021ec: s_mov_b32 s2, 0xffff0000
    dd 0xcf452090, 0x00180002, 0x35401833    ; 021f4: v_dual_lshlrev_b32 v51, 16, v24 :: v_dual_bitop2_b32 v53, s2, v24 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 02200: s_mov_b32 s2, 0xffff0000
    dd 0xbf870009    ; 02208: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf452090, 0x00190002, 0x37401939    ; 0220c: v_dual_lshlrev_b32 v57, 16, v25 :: v_dual_bitop2_b32 v55, s2, v25 bitop3:0x40
    dd 0x30702a90    ; 02218: v_lshlrev_b32_e32 v56, 16, v21
    dd 0xcc28400e, 0x1a026110    ; 0221c: v_pk_mul_f32 v[14:15], v[16:17], v[48:49]
    dd 0xcc28403a, 0x1a025d10    ; 02224: v_pk_mul_f32 v[58:59], v[16:17], v[46:47]
    dd 0xcc28403c, 0x1a025910    ; 0222c: v_pk_mul_f32 v[60:61], v[16:17], v[44:45]
    dd 0xcc28403e, 0x1a025510    ; 02234: v_pk_mul_f32 v[62:63], v[16:17], v[42:43]
    dd 0xcc284040, 0x1a026910    ; 0223c: v_pk_mul_f32 v[64:65], v[16:17], v[52:53]
    dd 0xcc284042, 0x1a026510    ; 02244: v_pk_mul_f32 v[66:67], v[16:17], v[50:51]
    dd 0xcc284044, 0x1a026d10    ; 0224c: v_pk_mul_f32 v[68:69], v[16:17], v[54:55]
    dd 0xcc284010, 0x1a027110    ; 02254: v_pk_mul_f32 v[16:17], v[16:17], v[56:57]
    dd 0x061c1d67    ; 0225c: v_add_f32_e32 v14, v103, v14
    dd 0xcf10417e, 0x003a017f, 0x3c003c3a    ; 02260: v_dual_add_f32 v58, v126, v58 :: v_dual_add_f32 v60, v127, v60
    dd 0xcf104180, 0x003e0172, 0x4000403e    ; 0226c: v_dual_add_f32 v62, v128, v62 :: v_dual_add_f32 v64, v114, v64
    dd 0xcf104173, 0x0042015c, 0x44004442    ; 02278: v_dual_add_f32 v66, v115, v66 :: v_dual_add_f32 v68, v92, v68
    dd 0xbf870214    ; 02284: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xcf10415d, 0x0010010e, 0x0e000f10    ; 02288: v_dual_add_f32 v16, v93, v16 :: v_dual_add_f32 v14, v14, v15
    dd 0xc908773a, 0x0f3a7b3c    ; 02294: v_dual_add_f32 v15, v58, v59 :: v_dual_add_f32 v58, v60, v61
    dd 0xbf870214    ; 0229c: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xc9087f3e, 0x3b3c8340    ; 022a0: v_dual_add_f32 v59, v62, v63 :: v_dual_add_f32 v60, v64, v65
    dd 0xc9088742, 0x3d3e8b44    ; 022a8: v_dual_add_f32 v61, v66, v67 :: v_dual_add_f32 v62, v68, v69
    dd 0xbf870214    ; 022b0: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x06222310    ; 022b4: v_add_f32_e32 v17, v16, v17
    dd 0xd76d000e, 0x02021d0f    ; 022b8: v_cvt_pk_bf16_f32 v14, v15, v14
    dd 0xbf870214    ; 022c0: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd76d000f, 0x0202753b    ; 022c4: v_cvt_pk_bf16_f32 v15, v59, v58
    dd 0xd76d0010, 0x0202793d    ; 022cc: v_cvt_pk_bf16_f32 v16, v61, v60
    dd 0xbf870004    ; 022d4: s_delay_alu instid0(VALU_DEP_4)
    dd 0xd76d0011, 0x02027d11    ; 022d8: v_cvt_pk_bf16_f32 v17, v17, v62
    dd 0xbfa30016    ; 022e0: s_cbranch_vccz 22
    dd 0xa98c3e1a    ; 022e4: s_add_nc_u64 s[12:13], s[26:27], s[62:63]
    dd 0xa98e3016    ; 022e8: s_add_nc_u64 s[14:15], s[22:23], s[48:49]
    dd 0x50749c0c    ; 022ec: v_add_nc_u64_e32 v[58:59], s[12:13], v[78:79]
    dd 0x50789c0e    ; 022f0: v_add_nc_u64_e32 v[60:61], s[14:15], v[78:79]
    dd 0xbf881f9f    ; 022f4: s_wait_alu depctr_va_vdst(1)
    dd 0xbf850003    ; 022f8: s_clause 0x3
    dd 0xee07407c, 0x01000000, 0x0000003a    ; 022fc: global_store_b128 v[58:59], v[2:5], off
    dd 0xee07407c, 0x03000000, 0x0028003a    ; 02308: global_store_b128 v[58:59], v[6:9], off offset:10240
    dd 0xee07407c, 0x09000000, 0x0050003a    ; 02314: global_store_b128 v[58:59], v[18:21], off offset:20480
    dd 0xee07407c, 0x0b000000, 0x0078003a    ; 02320: global_store_b128 v[58:59], v[22:25], off offset:30720
    dd 0xbf880f9f    ; 0232c: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x07000000, 0x0000003c    ; 02330: global_store_b128 v[60:61], v[14:17], off
    dd 0xbfc50001    ; 0233c: s_wait_xcnt 0x1
    dd 0xbf88ff83    ; 02340: s_wait_alu depctr_vm_vsrc(0)
    dd 0xc8c6391c, 0x013a3b1d    ; 02344: v_dual_mul_f32 v1, v28, v28 :: v_dual_mul_f32 v58, v29, v29
    dd 0xc8c66130, 0x30306331    ; 0234c: v_dual_mul_f32 v48, v48, v48 :: v_dual_mul_f32 v49, v49, v49
    dd 0xbfc50000    ; 02354: s_wait_xcnt 0x0
    dd 0xc8c6351a, 0x3b3c371b    ; 02358: v_dual_mul_f32 v59, v26, v26 :: v_dual_mul_f32 v60, v27, v27
    dd 0xc8c65d2e, 0x2e2e5f2f    ; 02360: v_dual_mul_f32 v46, v46, v46 :: v_dual_mul_f32 v47, v47, v47
    dd 0xc8c64120, 0x3d3e4321    ; 02368: v_dual_mul_f32 v61, v32, v32 :: v_dual_mul_f32 v62, v33, v33
    dd 0xc8c6592c, 0x2c2c5b2d    ; 02370: v_dual_mul_f32 v44, v44, v44 :: v_dual_mul_f32 v45, v45, v45
    dd 0xc8c63d1e, 0x3f403f1f    ; 02378: v_dual_mul_f32 v63, v30, v30 :: v_dual_mul_f32 v64, v31, v31
    dd 0xc8c6552a, 0x2a2a572b    ; 02380: v_dual_mul_f32 v42, v42, v42 :: v_dual_mul_f32 v43, v43, v43
    dd 0xc8c64924, 0x24244b25    ; 02388: v_dual_mul_f32 v36, v36, v36 :: v_dual_mul_f32 v37, v37, v37
    dd 0xc8c66934, 0x34346b35    ; 02390: v_dual_mul_f32 v52, v52, v52 :: v_dual_mul_f32 v53, v53, v53
    dd 0xc8c64522, 0x22224723    ; 02398: v_dual_mul_f32 v34, v34, v34 :: v_dual_mul_f32 v35, v35, v35
    dd 0xc8c66532, 0x32326733    ; 023a0: v_dual_mul_f32 v50, v50, v50 :: v_dual_mul_f32 v51, v51, v51
    dd 0xcf451090, 0x00100090, 0x1a000e1b    ; 023a8: v_dual_lshlrev_b32 v27, 16, v16 :: v_dual_lshlrev_b32 v26, 16, v14
    dd 0x363a20ff, 0xffff0000    ; 023b4: v_and_b32_e32 v29, 0xffff0000, v16
    dd 0x36381cff, 0xffff0000    ; 023bc: v_and_b32_e32 v28, 0xffff0000, v14
    dd 0xc8c64d26, 0x26264f27    ; 023c4: v_dual_mul_f32 v38, v38, v38 :: v_dual_mul_f32 v39, v39, v39
    dd 0xc8c66d36, 0x36366f37    ; 023cc: v_dual_mul_f32 v54, v54, v54 :: v_dual_mul_f32 v55, v55, v55
    dd 0xc8c65128, 0x28285329    ; 023d4: v_dual_mul_f32 v40, v40, v40 :: v_dual_mul_f32 v41, v41, v41
    dd 0xc8c67138, 0x38387339    ; 023dc: v_dual_mul_f32 v56, v56, v56 :: v_dual_mul_f32 v57, v57, v57
    dd 0xcf451090, 0x00110090, 0x1e000f1f    ; 023e4: v_dual_lshlrev_b32 v31, 16, v17 :: v_dual_lshlrev_b32 v30, 16, v15
    dd 0x364222ff, 0xffff0000    ; 023f0: v_and_b32_e32 v33, 0xffff0000, v17
    dd 0x36401eff, 0xffff0000    ; 023f8: v_and_b32_e32 v32, 0xffff0000, v15
    dd 0x06027701    ; 02400: v_add_f32_e32 v1, v1, v59
    dd 0xc9087f3d, 0x3b224524    ; 02404: v_dual_add_f32 v59, v61, v63 :: v_dual_add_f32 v34, v36, v34
    dd 0xcc28401a, 0x1a02351a    ; 0240c: v_pk_mul_f32 v[26:27], v[26:27], v[26:27]
    dd 0xcc28401c, 0x1a02391c    ; 02414: v_pk_mul_f32 v[28:29], v[28:29], v[28:29]
    dd 0x06485126    ; 0241c: v_add_f32_e32 v36, v38, v40
    dd 0xcc28401e, 0x1a023d1e    ; 02420: v_pk_mul_f32 v[30:31], v[30:31], v[30:31]
    dd 0xcc284020, 0x1a024120    ; 02428: v_pk_mul_f32 v[32:33], v[32:33], v[32:33]
    dd 0x06027901    ; 02430: v_add_f32_e32 v1, v1, v60
    dd 0xcf10413b, 0x00400122, 0x22002326    ; 02434: v_dual_add_f32 v38, v59, v64 :: v_dual_add_f32 v34, v34, v35
    dd 0xcc29401a, 0x1a02391a    ; 02440: v_pk_add_f32 v[26:27], v[26:27], v[28:29]
    dd 0x06465324    ; 02448: v_add_f32_e32 v35, v36, v41
    dd 0xcc29401c, 0x1a02411e    ; 0244c: v_pk_add_f32 v[28:29], v[30:31], v[32:33]
    dd 0x0602033a    ; 02454: v_add_f32_e32 v1, v58, v1
    dd 0x063c4d3e    ; 02458: v_add_f32_e32 v30, v62, v38
    dd 0xbf870194    ; 0245c: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xc9084525, 0x1f204727    ; 02460: v_dual_add_f32 v31, v37, v34 :: v_dual_add_f32 v32, v39, v35
    dd 0xcf20411a, 0x00000101, 0x01002e21    ; 02468: v_dual_mov_b32 v33, v26 :: v_dual_add_f32 v1, v1, v46
    dd 0xbf870193    ; 02474: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x063c551e    ; 02478: v_add_f32_e32 v30, v30, v42
    dd 0xc908651f, 0x1f207120    ; 0247c: v_dual_add_f32 v31, v31, v50 :: v_dual_add_f32 v32, v32, v56
    dd 0xbf870213    ; 02484: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x7e4202e9, 0x00000021    ; 02488: v_mov_b32_dpp v33, v33 dpp8:[0,0,0,0,0,0,0,0]
    dd 0x06020330    ; 02490: v_add_f32_e32 v1, v48, v1
    dd 0xbf870214    ; 02494: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x063c3d2c    ; 02498: v_add_f32_e32 v30, v44, v30
    dd 0xc9083f34, 0x1f204136    ; 0249c: v_dual_add_f32 v31, v52, v31 :: v_dual_add_f32 v32, v54, v32
    dd 0xbf870193    ; 024a4: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf104080, 0x00210101, 0x01002f21    ; 024a8: v_dual_add_f32 v33, 0, v33 :: v_dual_add_f32 v1, v1, v47
    dd 0x063c571e    ; 024b4: v_add_f32_e32 v30, v30, v43
    dd 0xbf870193    ; 024b8: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xc908671f, 0x1f207320    ; 024bc: v_dual_add_f32 v31, v31, v51 :: v_dual_add_f32 v32, v32, v57
    dd 0xca08011b, 0x22220331    ; 024c4: v_dual_mov_b32 v34, v27 :: v_dual_add_f32 v35, v49, v1
    dd 0xbf870193    ; 024cc: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x063c3d2d    ; 024d0: v_add_f32_e32 v30, v45, v30
    dd 0xc9083f35, 0x1f204137    ; 024d4: v_dual_add_f32 v31, v53, v31 :: v_dual_add_f32 v32, v55, v32
    dd 0xbf8701b3    ; 024dc: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(VALU_DEP_3)
    dd 0x7e4402e9, 0x00000022    ; 024e0: v_mov_b32_dpp v34, v34 dpp8:[0,0,0,0,0,0,0,0]
    dd 0xca10011c, 0x0124011d    ; 024e8: v_dual_mov_b32 v1, v28 :: v_dual_mov_b32 v36, v29
    dd 0xca10011a, 0x2526011b    ; 024f0: v_dual_mov_b32 v37, v26 :: v_dual_mov_b32 v38, v27
    dd 0x06424521    ; 024f8: v_add_f32_e32 v33, v33, v34
    dd 0xbf870213    ; 024fc: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x7e0202e9, 0x00000001    ; 02500: v_mov_b32_dpp v1, v1 dpp8:[0,0,0,0,0,0,0,0]
    dd 0x7e4802e9, 0x00000024    ; 02508: v_mov_b32_dpp v36, v36 dpp8:[0,0,0,0,0,0,0,0]
    dd 0xbf870224    ; 02510: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0x7e4a02e9, 0x24924925    ; 02514: v_mov_b32_dpp v37, v37 dpp8:[1,1,1,1,1,1,1,1]
    dd 0x7e4c02e9, 0x24924926    ; 0251c: v_mov_b32_dpp v38, v38 dpp8:[1,1,1,1,1,1,1,1]
    dd 0xca08011c, 0x22000280    ; 02524: v_dual_mov_b32 v34, v28 :: v_dual_add_f32 v1, 0, v1
    dd 0x7e4e031d    ; 0252c: v_mov_b32_e32 v39, v29
    dd 0xbf870194    ; 02530: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf108121, 0x0025011a, 0x25000021    ; 02534: v_dual_add_f32 v33, v33, v37 :: v_dual_mov_b32 v37, v26
    dd 0x7e4402e9, 0x24924922    ; 02540: v_mov_b32_dpp v34, v34 dpp8:[1,1,1,1,1,1,1,1]
    dd 0xbf870214    ; 02548: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x06024901    ; 0254c: v_add_f32_e32 v1, v1, v36
    dd 0x7e4e02e9, 0x24924927    ; 02550: v_mov_b32_dpp v39, v39 dpp8:[1,1,1,1,1,1,1,1]
    dd 0xbf870224    ; 02558: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0x06424d21    ; 0255c: v_add_f32_e32 v33, v33, v38
    dd 0x7e4a02e9, 0x49249225    ; 02560: v_mov_b32_dpp v37, v37 dpp8:[2,2,2,2,2,2,2,2]
    dd 0xca08011b, 0x24004501    ; 02568: v_dual_mov_b32 v36, v27 :: v_dual_add_f32 v1, v1, v34
    dd 0xcf20811c, 0x0000011d, 0x26000022    ; 02570: v_dual_mov_b32 v34, v28 :: v_dual_mov_b32 v38, v29
    dd 0xbf870193    ; 0257c: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x06424b21    ; 02580: v_add_f32_e32 v33, v33, v37
    dd 0x7e4802e9, 0x49249224    ; 02584: v_mov_b32_dpp v36, v36 dpp8:[2,2,2,2,2,2,2,2]
    dd 0xbf870214    ; 0258c: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x06024f01    ; 02590: v_add_f32_e32 v1, v1, v39
    dd 0x7e4402e9, 0x49249222    ; 02594: v_mov_b32_dpp v34, v34 dpp8:[2,2,2,2,2,2,2,2]
    dd 0x7e4c02e9, 0x49249226    ; 0259c: v_mov_b32_dpp v38, v38 dpp8:[2,2,2,2,2,2,2,2]
    dd 0xbf870194    ; 025a4: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf20411a, 0x00000121, 0x21002425    ; 025a8: v_dual_mov_b32 v37, v26 :: v_dual_add_f32 v33, v33, v36
    dd 0xca08011b, 0x24004501    ; 025b4: v_dual_mov_b32 v36, v27 :: v_dual_add_f32 v1, v1, v34
    dd 0x7e44031c    ; 025bc: v_mov_b32_e32 v34, v28
    dd 0xbf870223    ; 025c0: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0x7e4a02e9, 0x6db6db25    ; 025c4: v_mov_b32_dpp v37, v37 dpp8:[3,3,3,3,3,3,3,3]
    dd 0x7e4e031d    ; 025cc: v_mov_b32_e32 v39, v29
    dd 0x7e4802e9, 0x6db6db24    ; 025d0: v_mov_b32_dpp v36, v36 dpp8:[3,3,3,3,3,3,3,3]
    dd 0x06024d01    ; 025d8: v_add_f32_e32 v1, v1, v38
    dd 0x7e4402e9, 0x6db6db22    ; 025dc: v_mov_b32_dpp v34, v34 dpp8:[3,3,3,3,3,3,3,3]
    dd 0x06424b21    ; 025e4: v_add_f32_e32 v33, v33, v37
    dd 0x7e4e02e9, 0x6db6db27    ; 025e8: v_mov_b32_dpp v39, v39 dpp8:[3,3,3,3,3,3,3,3]
    dd 0xca10011a, 0x2526011b    ; 025f0: v_dual_mov_b32 v37, v26 :: v_dual_mov_b32 v38, v27
    dd 0xbf870214    ; 025f8: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x06024501    ; 025fc: v_add_f32_e32 v1, v1, v34
    dd 0xc9104921, 0x2122011c    ; 02600: v_dual_add_f32 v33, v33, v36 :: v_dual_mov_b32 v34, v28
    dd 0xbf870213    ; 02608: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x7e4a02e9, 0x92492425    ; 0260c: v_mov_b32_dpp v37, v37 dpp8:[4,4,4,4,4,4,4,4]
    dd 0x7e4c02e9, 0x92492426    ; 02614: v_mov_b32_dpp v38, v38 dpp8:[4,4,4,4,4,4,4,4]
    dd 0xbf870254    ; 0261c: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_4) | instid1(VALU_DEP_4)
    dd 0x06024f01    ; 02620: v_add_f32_e32 v1, v1, v39
    dd 0x7e48031d    ; 02624: v_mov_b32_e32 v36, v29
    dd 0x7e4402e9, 0x92492422    ; 02628: v_mov_b32_dpp v34, v34 dpp8:[4,4,4,4,4,4,4,4]
    dd 0xcf108121, 0x0025011a, 0x25000021    ; 02630: v_dual_add_f32 v33, v33, v37 :: v_dual_mov_b32 v37, v26
    dd 0x7e4e031b    ; 0263c: v_mov_b32_e32 v39, v27
    dd 0x7e4802e9, 0x92492424    ; 02640: v_mov_b32_dpp v36, v36 dpp8:[4,4,4,4,4,4,4,4]
    dd 0xbf870214    ; 02648: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x06024501    ; 0264c: v_add_f32_e32 v1, v1, v34
    dd 0x06424d21    ; 02650: v_add_f32_e32 v33, v33, v38
    dd 0x7e4a02e9, 0xb6db6d25    ; 02654: v_mov_b32_dpp v37, v37 dpp8:[5,5,5,5,5,5,5,5]
    dd 0x7e4e02e9, 0xb6db6d27    ; 0265c: v_mov_b32_dpp v39, v39 dpp8:[5,5,5,5,5,5,5,5]
    dd 0xbf870224    ; 02664: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0xca08011c, 0x22004901    ; 02668: v_dual_mov_b32 v34, v28 :: v_dual_add_f32 v1, v1, v36
    dd 0x7e48031d    ; 02670: v_mov_b32_e32 v36, v29
    dd 0xcf108121, 0x0025011a, 0x25000021    ; 02674: v_dual_add_f32 v33, v33, v37 :: v_dual_mov_b32 v37, v26
    dd 0x7e3402e9, 0xffffff1a    ; 02680: v_mov_b32_dpp v26, v26 dpp8:[7,7,7,7,7,7,7,7]
    dd 0xbf870214    ; 02688: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x7e4402e9, 0xb6db6d22    ; 0268c: v_mov_b32_dpp v34, v34 dpp8:[5,5,5,5,5,5,5,5]
    dd 0x7e4802e9, 0xb6db6d24    ; 02694: v_mov_b32_dpp v36, v36 dpp8:[5,5,5,5,5,5,5,5]
    dd 0xbf870004    ; 0269c: s_delay_alu instid0(VALU_DEP_4)
    dd 0x06424f21    ; 026a0: v_add_f32_e32 v33, v33, v39
    dd 0x7e4a02e9, 0xdb6db625    ; 026a4: v_mov_b32_dpp v37, v37 dpp8:[6,6,6,6,6,6,6,6]
    dd 0x7e4c031b    ; 026ac: v_mov_b32_e32 v38, v27
    dd 0x7e3602e9, 0xffffff1b    ; 026b0: v_mov_b32_dpp v27, v27 dpp8:[7,7,7,7,7,7,7,7]
    dd 0xc9104501, 0x0122011c    ; 026b8: v_dual_add_f32 v1, v1, v34 :: v_dual_mov_b32 v34, v28
    dd 0x7e3802e9, 0xffffff1c    ; 026c0: v_mov_b32_dpp v28, v28 dpp8:[7,7,7,7,7,7,7,7]
    dd 0xbf870224    ; 026c8: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0x7e4c02e9, 0xdb6db626    ; 026cc: v_mov_b32_dpp v38, v38 dpp8:[6,6,6,6,6,6,6,6]
    dd 0x06424b21    ; 026d4: v_add_f32_e32 v33, v33, v37
    dd 0x06024901    ; 026d8: v_add_f32_e32 v1, v1, v36
    dd 0x7e4402e9, 0xdb6db622    ; 026dc: v_mov_b32_dpp v34, v34 dpp8:[6,6,6,6,6,6,6,6]
    dd 0x7e48031d    ; 026e4: v_mov_b32_e32 v36, v29
    dd 0x7e3a02e9, 0xffffff1d    ; 026e8: v_mov_b32_dpp v29, v29 dpp8:[7,7,7,7,7,7,7,7]
    dd 0xcf108121, 0x00260123, 0x25000021    ; 026f0: v_dual_add_f32 v33, v33, v38 :: v_dual_mov_b32 v37, v35
    dd 0xbf870214    ; 026fc: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x06024501    ; 02700: v_add_f32_e32 v1, v1, v34
    dd 0x7e4802e9, 0xdb6db624    ; 02704: v_mov_b32_dpp v36, v36 dpp8:[6,6,6,6,6,6,6,6]
    dd 0xbf870213    ; 0270c: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xcf20411f, 0x00000121, 0x1a001a22    ; 02710: v_dual_mov_b32 v34, v31 :: v_dual_add_f32 v26, v33, v26
    dd 0x7e4a02e9, 0x00000025    ; 0271c: v_mov_b32_dpp v37, v37 dpp8:[0,0,0,0,0,0,0,0]
    dd 0xbf870193    ; 02724: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf20411e, 0x00000101, 0x01002421    ; 02728: v_dual_mov_b32 v33, v30 :: v_dual_add_f32 v1, v1, v36
    dd 0x7e4402e9, 0x00000022    ; 02734: v_mov_b32_dpp v34, v34 dpp8:[0,0,0,0,0,0,0,0]
    dd 0xbf870193    ; 0273c: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xc908371a, 0x1a1a4a80    ; 02740: v_dual_add_f32 v26, v26, v27 :: v_dual_add_f32 v27, 0, v37
    dd 0x7e4202e9, 0x00000021    ; 02748: v_mov_b32_dpp v33, v33 dpp8:[0,0,0,0,0,0,0,0]
    dd 0xbf8701a4    ; 02750: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xc9103901, 0x011c0120    ; 02754: v_dual_add_f32 v1, v1, v28 :: v_dual_mov_b32 v28, v32
    dd 0x7e480323    ; 0275c: v_mov_b32_e32 v36, v35
    dd 0xcf10411b, 0x00220080, 0x2100211b    ; 02760: v_dual_add_f32 v27, v27, v34 :: v_dual_add_f32 v33, 0, v33
    dd 0xbf870213    ; 0276c: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x06023b01    ; 02770: v_add_f32_e32 v1, v1, v29
    dd 0x7e3802e9, 0x0000001c    ; 02774: v_mov_b32_dpp v28, v28 dpp8:[0,0,0,0,0,0,0,0]
    dd 0xbf8701a4    ; 0277c: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0x7e4802e9, 0x24924924    ; 02780: v_mov_b32_dpp v36, v36 dpp8:[1,1,1,1,1,1,1,1]
    dd 0x8c028221    ; 02788: s_or_b32 s2, s33, 2
    dd 0xcf20411f, 0x0000011a, 0x0100011d    ; 0278c: v_dual_mov_b32 v29, v31 :: v_dual_add_f32 v1, v26, v1
    dd 0xbf870193    ; 02798: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x06343921    ; 0279c: v_add_f32_e32 v26, v33, v28
    dd 0x0636491b    ; 027a0: v_add_f32_e32 v27, v27, v36
    dd 0xbe930080    ; 027a4: s_mov_b32 s19, 0
    dd 0xbf870003    ; 027a8: s_delay_alu instid0(VALU_DEP_3)
    dd 0x7e3a02e9, 0x2492491d    ; 027ac: v_mov_b32_dpp v29, v29 dpp8:[1,1,1,1,1,1,1,1]
    dd 0x7e38031e    ; 027b4: v_mov_b32_e32 v28, v30
    dd 0xbf044802    ; 027b8: s_cmp_lt_i32 s2, s72
    dd 0x7e420320    ; 027bc: v_mov_b32_e32 v33, v32
    dd 0x983580c1    ; 027c0: s_cselect_b32 s53, -1, 0
    dd 0x06363b1b    ; 027c4: v_add_f32_e32 v27, v27, v29
    dd 0x7e3802e9, 0x2492491c    ; 027c8: v_mov_b32_dpp v28, v28 dpp8:[1,1,1,1,1,1,1,1]
    dd 0x7e3a0323    ; 027d0: v_mov_b32_e32 v29, v35
    dd 0x7e4202e9, 0x24924921    ; 027d4: v_mov_b32_dpp v33, v33 dpp8:[1,1,1,1,1,1,1,1]
    dd 0x893e4102    ; 027dc: s_min_i32 s62, s2, s65
    dd 0xbf870193    ; 027e0: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf20411f, 0x0000011a, 0x1a001c22    ; 027e4: v_dual_mov_b32 v34, v31 :: v_dual_add_f32 v26, v26, v28
    dd 0x7e3a02e9, 0x4924921d    ; 027f0: v_mov_b32_dpp v29, v29 dpp8:[2,2,2,2,2,2,2,2]
    dd 0x8c058321    ; 027f8: s_or_b32 s5, s33, 3
    dd 0x7e38031e    ; 027fc: v_mov_b32_e32 v28, v30
    dd 0xbf870003    ; 02800: s_delay_alu instid0(VALU_DEP_3)
    dd 0x7e4402e9, 0x49249222    ; 02804: v_mov_b32_dpp v34, v34 dpp8:[2,2,2,2,2,2,2,2]
    dd 0x0634431a    ; 0280c: v_add_f32_e32 v26, v26, v33
    dd 0x06363b1b    ; 02810: v_add_f32_e32 v27, v27, v29
    dd 0x8c8cfe0a, 0x00000000, 0xfe000000    ; 02814: s_or_b64 s[12:13], s[10:11], 0xfe00000000000000
    dd 0x7e3802e9, 0x4924921c    ; 02820: v_mov_b32_dpp v28, v28 dpp8:[2,2,2,2,2,2,2,2]
    dd 0x7e3a0320    ; 02828: v_mov_b32_e32 v29, v32
    dd 0x89324105    ; 0282c: s_min_i32 s50, s5, s65
    dd 0x0636451b    ; 02830: v_add_f32_e32 v27, v27, v34
    dd 0xbf870193    ; 02834: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xca080123, 0x211a391a    ; 02838: v_dual_mov_b32 v33, v35 :: v_dual_add_f32 v26, v26, v28
    dd 0x7e3a02e9, 0x4924921d    ; 02840: v_mov_b32_dpp v29, v29 dpp8:[2,2,2,2,2,2,2,2]
    dd 0x863f9f3e    ; 02848: s_ashr_i32 s63, s62, 31
    dd 0x7e38031f    ; 0284c: v_mov_b32_e32 v28, v31
    dd 0xbf870003    ; 02850: s_delay_alu instid0(VALU_DEP_3)
    dd 0x7e4202e9, 0x6db6db21    ; 02854: v_mov_b32_dpp v33, v33 dpp8:[3,3,3,3,3,3,3,3]
    dd 0x9607403e    ; 0285c: s_mul_i32 s7, s62, s64
    dd 0x06343b1a    ; 02860: v_add_f32_e32 v26, v26, v29
    dd 0x7e3a031e    ; 02864: v_mov_b32_e32 v29, v30
    dd 0x7e3802e9, 0x6db6db1c    ; 02868: v_mov_b32_dpp v28, v28 dpp8:[3,3,3,3,3,3,3,3]
    dd 0x0636431b    ; 02870: v_add_f32_e32 v27, v27, v33
    dd 0xaa8eff3e, 0x00005000    ; 02874: s_mul_u64 s[14:15], s[62:63], 0x5000
    dd 0x7e420320    ; 0287c: v_mov_b32_e32 v33, v32
    dd 0x7e3a02e9, 0x6db6db1d    ; 02880: v_mov_b32_dpp v29, v29 dpp8:[3,3,3,3,3,3,3,3]
    dd 0x81072207    ; 02888: s_add_co_i32 s7, s7, s34
    dd 0x0636391b    ; 0288c: v_add_f32_e32 v27, v27, v28
    dd 0x7e380323    ; 02890: v_mov_b32_e32 v28, v35
    dd 0x7e4202e9, 0x6db6db21    ; 02894: v_mov_b32_dpp v33, v33 dpp8:[3,3,3,3,3,3,3,3]
    dd 0x06343b1a    ; 0289c: v_add_f32_e32 v26, v26, v29
    dd 0x86339f32    ; 028a0: s_ashr_i32 s51, s50, 31
    dd 0x7e3a031f    ; 028a4: v_mov_b32_e32 v29, v31
    dd 0x7e3802e9, 0x9249241c    ; 028a8: v_mov_b32_dpp v28, v28 dpp8:[4,4,4,4,4,4,4,4]
    dd 0x96094032    ; 028b0: s_mul_i32 s9, s50, s64
    dd 0x0634431a    ; 028b4: v_add_f32_e32 v26, v26, v33
    dd 0x7e42031e    ; 028b8: v_mov_b32_e32 v33, v30
    dd 0x7e3a02e9, 0x9249241d    ; 028bc: v_mov_b32_dpp v29, v29 dpp8:[4,4,4,4,4,4,4,4]
    dd 0x0636391b    ; 028c4: v_add_f32_e32 v27, v27, v28
    dd 0xaa90ff32, 0x00005000    ; 028c8: s_mul_u64 s[16:17], s[50:51], 0x5000
    dd 0x7e380320    ; 028d0: v_mov_b32_e32 v28, v32
    dd 0x7e4202e9, 0x92492421    ; 028d4: v_mov_b32_dpp v33, v33 dpp8:[4,4,4,4,4,4,4,4]
    dd 0x81092209    ; 028dc: s_add_co_i32 s9, s9, s34
    dd 0x06363b1b    ; 028e0: v_add_f32_e32 v27, v27, v29
    dd 0x7e3a0323    ; 028e4: v_mov_b32_e32 v29, v35
    dd 0x7e3802e9, 0x9249241c    ; 028e8: v_mov_b32_dpp v28, v28 dpp8:[4,4,4,4,4,4,4,4]
    dd 0x0634431a    ; 028f0: v_add_f32_e32 v26, v26, v33
    dd 0xa98e220e    ; 028f4: s_add_nc_u64 s[14:15], s[14:15], s[34:35]
    dd 0x7e42031f    ; 028f8: v_mov_b32_e32 v33, v31
    dd 0x7e3a02e9, 0xb6db6d1d    ; 028fc: v_mov_b32_dpp v29, v29 dpp8:[5,5,5,5,5,5,5,5]
    dd 0x84c2810e    ; 02904: s_lshl_b64 s[66:67], s[14:15], 1
    dd 0x0634391a    ; 02908: v_add_f32_e32 v26, v26, v28
    dd 0x7e38031e    ; 0290c: v_mov_b32_e32 v28, v30
    dd 0x7e4202e9, 0xb6db6d21    ; 02910: v_mov_b32_dpp v33, v33 dpp8:[5,5,5,5,5,5,5,5]
    dd 0x06363b1b    ; 02918: v_add_f32_e32 v27, v27, v29
    dd 0xbf88ef9f    ; 0291c: s_wait_alu depctr_va_vdst(14)
    dd 0xdb7c1420, 0x00001265    ; 02920: ds_store_b128 v101, v[18:21] offset:5152
    dd 0xdb7c1220, 0x00000665    ; 02928: ds_store_b128 v101, v[6:9] offset:4640
    dd 0x7e3802e9, 0xb6db6d1c    ; 02930: v_mov_b32_dpp v28, v28 dpp8:[5,5,5,5,5,5,5,5]
    dd 0xdb7c1020, 0x00000265    ; 02938: ds_store_b128 v101, v[2:5] offset:4128
    dd 0xbf88ff83    ; 02940: s_wait_alu depctr_vm_vsrc(0)
    dd 0x0604431b    ; 02944: v_add_f32_e32 v2, v27, v33
    dd 0xdb7c1020, 0x00001666    ; 02948: ds_store_b128 v102, v[22:25] offset:4128
    dd 0xa98e2210    ; 02950: s_add_nc_u64 s[14:15], s[16:17], s[34:35]
    dd 0xc910391a, 0x03040120    ; 02954: v_dual_add_f32 v3, v26, v28 :: v_dual_mov_b32 v4, v32
    dd 0xa9904218    ; 0295c: s_add_nc_u64 s[16:17], s[24:25], s[66:67]
    dd 0x7e0a0323    ; 02960: v_mov_b32_e32 v5, v35
    dd 0x7e4602e9, 0xffffff23    ; 02964: v_mov_b32_dpp v35, v35 dpp8:[7,7,7,7,7,7,7,7]
    dd 0x84c0810e    ; 0296c: s_lshl_b64 s[64:65], s[14:15], 1
    dd 0x7e0802e9, 0xb6db6d04    ; 02970: v_mov_b32_dpp v4, v4 dpp8:[5,5,5,5,5,5,5,5]
    dd 0x7e0c031f    ; 02978: v_mov_b32_e32 v6, v31
    dd 0x7e3e02e9, 0xffffff1f    ; 0297c: v_mov_b32_dpp v31, v31 dpp8:[7,7,7,7,7,7,7,7]
    dd 0x7e0a02e9, 0xdb6db605    ; 02984: v_mov_b32_dpp v5, v5 dpp8:[6,6,6,6,6,6,6,6]
    dd 0xbf034802    ; 0298c: s_cmp_ge_i32 s2, s72
    dd 0x06060903    ; 02990: v_add_f32_e32 v3, v3, v4
    dd 0x7e0c02e9, 0xdb6db606    ; 02994: v_mov_b32_dpp v6, v6 dpp8:[6,6,6,6,6,6,6,6]
    dd 0x7e08031e    ; 0299c: v_mov_b32_e32 v4, v30
    dd 0x7e3c02e9, 0xffffff1e    ; 029a0: v_mov_b32_dpp v30, v30 dpp8:[7,7,7,7,7,7,7,7]
    dd 0x06040b02    ; 029a8: v_add_f32_e32 v2, v2, v5
    dd 0xa98e4018    ; 029ac: s_add_nc_u64 s[14:15], s[24:25], s[64:65]
    dd 0x7e0a0320    ; 029b0: v_mov_b32_e32 v5, v32
    dd 0x7e4002e9, 0xffffff20    ; 029b4: v_mov_b32_dpp v32, v32 dpp8:[7,7,7,7,7,7,7,7]
    dd 0x7e0802e9, 0xdb6db604    ; 029bc: v_mov_b32_dpp v4, v4 dpp8:[6,6,6,6,6,6,6,6]
    dd 0x06040d02    ; 029c4: v_add_f32_e32 v2, v2, v6
    dd 0xbf870114    ; 029c8: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x7e0a02e9, 0xdb6db605    ; 029cc: v_mov_b32_dpp v5, v5 dpp8:[6,6,6,6,6,6,6,6]
    dd 0xc9080903, 0x03024702    ; 029d4: v_dual_add_f32 v3, v3, v4 :: v_dual_add_f32 v2, v2, v35
    dd 0xbf870091    ; 029dc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xc9080b03, 0x03023f02    ; 029e0: v_dual_add_f32 v3, v3, v5 :: v_dual_add_f32 v2, v2, v31
    dd 0x06063d03    ; 029e8: v_add_f32_e32 v3, v3, v30
    dd 0xbf870091    ; 029ec: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06064103    ; 029f0: v_add_f32_e32 v3, v3, v32
    dd 0x06040702    ; 029f4: v_add_f32_e32 v2, v2, v3
    dd 0xbf880f9f    ; 029f8: s_wait_alu depctr_va_vdst(0)
    dd 0x50109c10    ; 029fc: v_add_nc_u64_e32 v[8:9], s[16:17], v[78:79]
    dd 0x50a49c0e    ; 02a00: v_add_nc_u64_e32 v[82:83], s[14:15], v[78:79]
    dd 0xbe900004    ; 02a04: s_mov_b32 s16, s4
    dd 0xbe91001d    ; 02a08: s_mov_b32 s17, s29
    dd 0xbea40006    ; 02a0c: s_mov_b32 s36, s6
    dd 0xbea70013    ; 02a10: s_mov_b32 s39, s19
    dd 0xbf881f9f    ; 02a14: s_wait_alu depctr_va_vdst(1)
    dd 0xbf850003    ; 02a18: s_clause 0x3
    dd 0xee05c07c, 0x00000012, 0x00000008    ; 02a1c: global_load_b128 v[18:21], v[8:9], off
    dd 0xee05c07c, 0x00000036, 0x00280008    ; 02a28: global_load_b128 v[54:57], v[8:9], off offset:10240
    dd 0xee05c07c, 0x00000032, 0x00500008    ; 02a34: global_load_b128 v[50:53], v[8:9], off offset:20480
    dd 0xee05c07c, 0x0000003a, 0x00780008    ; 02a40: global_load_b128 v[58:61], v[8:9], off offset:30720
    dd 0xbf880f9f    ; 02a4c: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850001    ; 02a50: s_clause 0x1
    dd 0xee05c07c, 0x00000004, 0x00000052    ; 02a54: global_load_b128 v[4:7], v[82:83], off
    dd 0xee05c07c, 0x0000001a, 0x00280052    ; 02a60: global_load_b128 v[26:29], v[82:83], off offset:10240
    dd 0xbf88ff83    ; 02a6c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf850001    ; 02a70: s_clause 0x1
    dd 0xee05c07c, 0x00000016, 0x00500052    ; 02a74: global_load_b128 v[22:25], v[82:83], off offset:20480
    dd 0xee05c07c, 0x0000001e, 0x00780052    ; 02a80: global_load_b128 v[30:33], v[82:83], off offset:30720
    dd 0xbea80008    ; 02a8c: s_mov_b32 s40, s8
    dd 0xbeab0013    ; 02a90: s_mov_b32 s43, s19
    dd 0xbecc000c    ; 02a94: s_mov_b32 s76, s12
    dd 0xbecd000d    ; 02a98: s_mov_b32 s77, s13
    dd 0xbecf0013    ; 02a9c: s_mov_b32 s79, s19
    dd 0xbe9200ff, 0x00ffffff    ; 02aa0: s_mov_b32 s18, 0xffffff
    dd 0xbe8e01ff, 0x00ffffff    ; 02aa8: s_mov_b64 s[14:15], 0xffffff
    dd 0xbea60012    ; 02ab0: s_mov_b32 s38, s18
    dd 0xbeaa0012    ; 02ab4: s_mov_b32 s42, s18
    dd 0xbece0012    ; 02ab8: s_mov_b32 s78, s18
    dd 0xd6460003, 0x05390207    ; 02abc: v_lshl_add_u32 v3, s7, 1, v78
    dd 0xd6460067, 0x05390209    ; 02ac4: v_lshl_add_u32 v103, s9, 1, v78
    dd 0xbe9e01ff, 0x00ffffff    ; 02acc: s_mov_b64 s[30:31], 0xffffff
    dd 0xbf881f9f    ; 02ad4: s_wait_alu depctr_va_vdst(1)
    dd 0xc405c07c, 0x408c204a, 0x00000003    ; 02ad8: buffer_load_b128 v[74:77], v3, s[16:19], null offen scope:SCOPE_SYS
    dd 0xc405c07c, 0x408c4846, 0x00000003    ; 02ae4: buffer_load_b128 v[70:73], v3, s[36:39], null offen scope:SCOPE_SYS
    dd 0xc405c07c, 0x408c5042, 0x00000003    ; 02af0: buffer_load_b128 v[66:69], v3, s[40:43], null offen scope:SCOPE_SYS
    dd 0xc405c07c, 0x408c983e, 0x00000003    ; 02afc: buffer_load_b128 v[62:65], v3, s[76:79], null offen scope:SCOPE_SYS
    dd 0xbf880f9f    ; 02b08: s_wait_alu depctr_va_vdst(0)
    dd 0xc405c07c, 0x408c202e, 0x00000067    ; 02b0c: buffer_load_b128 v[46:49], v103, s[16:19], null offen scope:SCOPE_SYS
    dd 0xc405c07c, 0x408c482a, 0x00000067    ; 02b18: buffer_load_b128 v[42:45], v103, s[36:39], null offen scope:SCOPE_SYS
    dd 0xc405c07c, 0x408c5026, 0x00000067    ; 02b24: buffer_load_b128 v[38:41], v103, s[40:43], null offen scope:SCOPE_SYS
    dd 0xc405c07c, 0x408c9822, 0x00000067    ; 02b30: buffer_load_b128 v[34:37], v103, s[76:79], null offen scope:SCOPE_SYS
    dd 0xbfa2000f    ; 02b3c: s_cbranch_scc1 15
    dd 0xbfc00006    ; 02b40: s_wait_loadcnt 0x6
    dd 0xcc084008, 0x1a028d4a    ; 02b44: v_pk_min_i16 v8, v74, v70
    dd 0xbfc00004    ; 02b4c: s_wait_loadcnt 0x4
    dd 0xbf870091    ; 02b50: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcc314008, 0x1cfa8508    ; 02b54: v_pk_min3_i16 v8, v8, v66, v62
    dd 0x7c7410ff, 0xffff8000    ; 02b5c: v_cmp_eq_u16_e32 vcc_lo, 0x8000, v8.l
    dd 0xbf870002    ; 02b64: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd43a1002, 0x020210ff, 0xffff8000    ; 02b68: v_cmp_eq_u16_e64 s2, 0x8000, v8.h op_sel:[0,1,0]
    dd 0x8c6a026a    ; 02b74: s_or_b32 vcc_lo, vcc_lo, s2
    dd 0xbfa41207    ; 02b78: s_cbranch_vccnz 4615
    dd 0x8b027e35    ; 02b7c: s_and_b32 s2, s53, exec_lo
    dd 0xbfa1001d    ; 02b80: s_cbranch_scc0 29
    dd 0xbe9c0004    ; 02b84: s_mov_b32 s28, s4
    dd 0xbea40006    ; 02b88: s_mov_b32 s36, s6
    dd 0xbea6001e    ; 02b8c: s_mov_b32 s38, s30
    dd 0xbea7001f    ; 02b90: s_mov_b32 s39, s31
    dd 0xbea80008    ; 02b94: s_mov_b32 s40, s8
    dd 0xbeaa001e    ; 02b98: s_mov_b32 s42, s30
    dd 0xbeab001f    ; 02b9c: s_mov_b32 s43, s31
    dd 0xbe9000ff, 0x80008000    ; 02ba0: s_mov_b32 s16, 0x80008000
    dd 0xbf8704b9    ; 02ba8: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xbe910010    ; 02bac: s_mov_b32 s17, s16
    dd 0xbe920010    ; 02bb0: s_mov_b32 s18, s16
    dd 0xbe930010    ; 02bb4: s_mov_b32 s19, s16
    dd 0x7ea83a12    ; 02bb8: v_mov_b64_e32 v[84:85], s[18:19]
    dd 0xbf88ff83    ; 02bbc: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7ea43a10    ; 02bc0: v_mov_b64_e32 v[82:83], s[16:17]
    dd 0xbf880f9f    ; 02bc4: s_wait_alu depctr_va_vdst(0)
    dd 0xc407407c, 0x408c3852, 0x00000003    ; 02bc8: buffer_store_b128 v[82:85], v3, s[28:31], null offen scope:SCOPE_SYS
    dd 0xc407407c, 0x408c4852, 0x00000003    ; 02bd4: buffer_store_b128 v[82:85], v3, s[36:39], null offen scope:SCOPE_SYS
    dd 0xc407407c, 0x408c5052, 0x00000003    ; 02be0: buffer_store_b128 v[82:85], v3, s[40:43], null offen scope:SCOPE_SYS
    dd 0xc407407c, 0x408c1852, 0x00000003    ; 02bec: buffer_store_b128 v[82:85], v3, s[12:15], null offen scope:SCOPE_SYS
    dd 0xbfc50000    ; 02bf8: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 02bfc: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e060280    ; 02c00: v_mov_b32_e32 v3, 0
    dd 0xbfc00007    ; 02c04: s_wait_loadcnt 0x7
    dd 0xcc3d1008, 0x1a01e54a    ; 02c08: v_fma_mix_f32_bf16 v8, v74, 1.0, 0 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1809, 0x1a01e54a    ; 02c10: v_fma_mix_f32_bf16 v9, v74, 1.0, 0 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0x30c66c90    ; 02c18: v_lshlrev_b32_e32 v99, 16, v54
    dd 0x30c42490    ; 02c1c: v_lshlrev_b32_e32 v98, 16, v18
    dd 0x30d27490    ; 02c20: v_lshlrev_b32_e32 v105, 16, v58
    dd 0x30d06490    ; 02c24: v_lshlrev_b32_e32 v104, 16, v50
    dd 0x36d66cff, 0xffff0000    ; 02c28: v_and_b32_e32 v107, 0xffff0000, v54
    dd 0x36d424ff, 0xffff0000    ; 02c30: v_and_b32_e32 v106, 0xffff0000, v18
    dd 0x36da74ff, 0xffff0000    ; 02c38: v_and_b32_e32 v109, 0xffff0000, v58
    dd 0x36d864ff, 0xffff0000    ; 02c40: v_and_b32_e32 v108, 0xffff0000, v50
    dd 0xcc3d1012, 0x1a01e54b    ; 02c48: v_fma_mix_f32_bf16 v18, v75, 1.0, 0 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1832, 0x1a01e54b    ; 02c50: v_fma_mix_f32_bf16 v50, v75, 1.0, 0 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0x30de6e90    ; 02c58: v_lshlrev_b32_e32 v111, 16, v55
    dd 0x30dc2690    ; 02c5c: v_lshlrev_b32_e32 v110, 16, v19
    dd 0x30e27690    ; 02c60: v_lshlrev_b32_e32 v113, 16, v59
    dd 0x30e06690    ; 02c64: v_lshlrev_b32_e32 v112, 16, v51
    dd 0x36e66eff, 0xffff0000    ; 02c68: v_and_b32_e32 v115, 0xffff0000, v55
    dd 0x36e426ff, 0xffff0000    ; 02c70: v_and_b32_e32 v114, 0xffff0000, v19
    dd 0x36ea76ff, 0xffff0000    ; 02c78: v_and_b32_e32 v117, 0xffff0000, v59
    dd 0x36e866ff, 0xffff0000    ; 02c80: v_and_b32_e32 v116, 0xffff0000, v51
    dd 0xcc3d1013, 0x1a01e54c    ; 02c88: v_fma_mix_f32_bf16 v19, v76, 1.0, 0 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1833, 0x1a01e54c    ; 02c90: v_fma_mix_f32_bf16 v51, v76, 1.0, 0 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0x30ee7090    ; 02c98: v_lshlrev_b32_e32 v119, 16, v56
    dd 0x30ec2890    ; 02c9c: v_lshlrev_b32_e32 v118, 16, v20
    dd 0x30f27890    ; 02ca0: v_lshlrev_b32_e32 v121, 16, v60
    dd 0x30f06890    ; 02ca4: v_lshlrev_b32_e32 v120, 16, v52
    dd 0x36f670ff, 0xffff0000    ; 02ca8: v_and_b32_e32 v123, 0xffff0000, v56
    dd 0x36f428ff, 0xffff0000    ; 02cb0: v_and_b32_e32 v122, 0xffff0000, v20
    dd 0x36fa78ff, 0xffff0000    ; 02cb8: v_and_b32_e32 v125, 0xffff0000, v60
    dd 0x36f868ff, 0xffff0000    ; 02cc0: v_and_b32_e32 v124, 0xffff0000, v52
    dd 0xcc3d1014, 0x1a01e54d    ; 02cc8: v_fma_mix_f32_bf16 v20, v77, 1.0, 0 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1834, 0x1a01e54d    ; 02cd0: v_fma_mix_f32_bf16 v52, v77, 1.0, 0 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0x30fe7290    ; 02cd8: v_lshlrev_b32_e32 v127, 16, v57
    dd 0x30fc2a90    ; 02cdc: v_lshlrev_b32_e32 v126, 16, v21
    dd 0x31027a90    ; 02ce0: v_lshlrev_b32_e32 v129, 16, v61
    dd 0x31006a90    ; 02ce4: v_lshlrev_b32_e32 v128, 16, v53
    dd 0x370672ff, 0xffff0000    ; 02ce8: v_and_b32_e32 v131, 0xffff0000, v57
    dd 0x37042aff, 0xffff0000    ; 02cf0: v_and_b32_e32 v130, 0xffff0000, v21
    dd 0x370a7aff, 0xffff0000    ; 02cf8: v_and_b32_e32 v133, 0xffff0000, v61
    dd 0x37086aff, 0xffff0000    ; 02d00: v_and_b32_e32 v132, 0xffff0000, v53
    dd 0xbfc00006    ; 02d08: s_wait_loadcnt 0x6
    dd 0xcc3d1008, 0x1c21e546    ; 02d0c: v_fma_mix_f32_bf16 v8, v70, 1.0, v8 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1809, 0x1c25e546    ; 02d14: v_fma_mix_f32_bf16 v9, v70, 1.0, v9 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1012, 0x1c49e547    ; 02d1c: v_fma_mix_f32_bf16 v18, v71, 1.0, v18 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1815, 0x1cc9e547    ; 02d24: v_fma_mix_f32_bf16 v21, v71, 1.0, v50 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1013, 0x1c4de548    ; 02d2c: v_fma_mix_f32_bf16 v19, v72, 1.0, v19 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1832, 0x1ccde548    ; 02d34: v_fma_mix_f32_bf16 v50, v72, 1.0, v51 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1014, 0x1c51e549    ; 02d3c: v_fma_mix_f32_bf16 v20, v73, 1.0, v20 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1833, 0x1cd1e549    ; 02d44: v_fma_mix_f32_bf16 v51, v73, 1.0, v52 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xbfc00005    ; 02d4c: s_wait_loadcnt 0x5
    dd 0xcc3d1008, 0x1c21e542    ; 02d50: v_fma_mix_f32_bf16 v8, v66, 1.0, v8 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1809, 0x1c25e542    ; 02d58: v_fma_mix_f32_bf16 v9, v66, 1.0, v9 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1012, 0x1c49e543    ; 02d60: v_fma_mix_f32_bf16 v18, v67, 1.0, v18 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1815, 0x1c55e543    ; 02d68: v_fma_mix_f32_bf16 v21, v67, 1.0, v21 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1013, 0x1c4de544    ; 02d70: v_fma_mix_f32_bf16 v19, v68, 1.0, v19 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1832, 0x1cc9e544    ; 02d78: v_fma_mix_f32_bf16 v50, v68, 1.0, v50 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1014, 0x1c51e545    ; 02d80: v_fma_mix_f32_bf16 v20, v69, 1.0, v20 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1833, 0x1ccde545    ; 02d88: v_fma_mix_f32_bf16 v51, v69, 1.0, v51 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xbfc00004    ; 02d90: s_wait_loadcnt 0x4
    dd 0xcc3d1008, 0x1c21e53e    ; 02d94: v_fma_mix_f32_bf16 v8, v62, 1.0, v8 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1809, 0x1c25e53e    ; 02d9c: v_fma_mix_f32_bf16 v9, v62, 1.0, v9 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1012, 0x1c49e53f    ; 02da4: v_fma_mix_f32_bf16 v18, v63, 1.0, v18 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1815, 0x1c55e53f    ; 02dac: v_fma_mix_f32_bf16 v21, v63, 1.0, v21 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1013, 0x1c4de540    ; 02db4: v_fma_mix_f32_bf16 v19, v64, 1.0, v19 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1832, 0x1cc9e540    ; 02dbc: v_fma_mix_f32_bf16 v50, v64, 1.0, v50 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1014, 0x1c51e541    ; 02dc4: v_fma_mix_f32_bf16 v20, v65, 1.0, v20 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1833, 0x1ccde541    ; 02dcc: v_fma_mix_f32_bf16 v51, v65, 1.0, v51 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xd76d0008, 0x02021308    ; 02dd4: v_cvt_pk_bf16_f32 v8, v8, v9
    dd 0xd76d0009, 0x02022b12    ; 02ddc: v_cvt_pk_bf16_f32 v9, v18, v21
    dd 0xd76d0036, 0x02026513    ; 02de4: v_cvt_pk_bf16_f32 v54, v19, v50
    dd 0xaa8cff3e, 0x00000060    ; 02dec: s_mul_u64 s[12:13], s[62:63], 0x60
    dd 0xd76d0037, 0x02026714    ; 02df4: v_cvt_pk_bf16_f32 v55, v20, v51
    dd 0x8b6a7e35    ; 02dfc: s_and_b32 vcc_lo, s53, exec_lo
    dd 0xaa90ff3e, 0x00002800    ; 02e00: s_mul_u64 s[16:17], s[62:63], 0x2800
    dd 0xa98c0c3a    ; 02e08: s_add_nc_u64 s[12:13], s[58:59], s[12:13]
    dd 0xbf880f9f    ; 02e0c: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850005    ; 02e10: s_clause 0x5
    dd 0xee05c00c, 0x00000012, 0x00000003    ; 02e14: global_load_b128 v[18:21], v3, s[12:13]
    dd 0xee05c00c, 0x00000032, 0x00001003    ; 02e20: global_load_b128 v[50:53], v3, s[12:13] offset:16
    dd 0xee05c00c, 0x0000003c, 0x00003003    ; 02e2c: global_load_b128 v[60:63], v3, s[12:13] offset:48
    dd 0xee05c00c, 0x00000052, 0x00002003    ; 02e38: global_load_b128 v[82:85], v3, s[12:13] offset:32
    dd 0xee05c00c, 0x0000005e, 0x00005003    ; 02e44: global_load_b128 v[94:97], v3, s[12:13] offset:80
    dd 0xee05c00c, 0x00000056, 0x00004003    ; 02e50: global_load_b128 v[86:89], v3, s[12:13] offset:64
    dd 0xbfc00004    ; 02e5c: s_wait_loadcnt 0x4
    dd 0xcc3d00a4, 0x8a026508    ; 02e60: v_fma_mix_f32_bf16 v164, v8, v50, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d08a5, 0x8a026508    ; 02e68: v_fma_mix_f32_bf16 v165, v8, v50, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d00a6, 0x8a026708    ; 02e70: v_fma_mix_f32_bf16 v166, v8, v51, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d08a7, 0x8a026708    ; 02e78: v_fma_mix_f32_bf16 v167, v8, v51, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d00a8, 0x8a026908    ; 02e80: v_fma_mix_f32_bf16 v168, v8, v52, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d08a9, 0x8a026908    ; 02e88: v_fma_mix_f32_bf16 v169, v8, v52, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d00aa, 0x8a026b08    ; 02e90: v_fma_mix_f32_bf16 v170, v8, v53, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d08ab, 0x8a026b08    ; 02e98: v_fma_mix_f32_bf16 v171, v8, v53, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d00ac, 0x8a026509    ; 02ea0: v_fma_mix_f32_bf16 v172, v9, v50, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d08ad, 0x8a026509    ; 02ea8: v_fma_mix_f32_bf16 v173, v9, v50, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d00ae, 0x8a026709    ; 02eb0: v_fma_mix_f32_bf16 v174, v9, v51, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d08af, 0x8a026709    ; 02eb8: v_fma_mix_f32_bf16 v175, v9, v51, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d00b0, 0x8a026909    ; 02ec0: v_fma_mix_f32_bf16 v176, v9, v52, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d08b1, 0x8a026909    ; 02ec8: v_fma_mix_f32_bf16 v177, v9, v52, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d00b2, 0x8a026b09    ; 02ed0: v_fma_mix_f32_bf16 v178, v9, v53, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d08b3, 0x8a026b09    ; 02ed8: v_fma_mix_f32_bf16 v179, v9, v53, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d00b4, 0x8a026536    ; 02ee0: v_fma_mix_f32_bf16 v180, v54, v50, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d08b5, 0x8a026536    ; 02ee8: v_fma_mix_f32_bf16 v181, v54, v50, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xbfc50000    ; 02ef0: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 02ef4: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcc3d0003, 0x8a026736    ; 02ef8: v_fma_mix_f32_bf16 v3, v54, v51, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d08b6, 0x8a026736    ; 02f00: v_fma_mix_f32_bf16 v182, v54, v51, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d00b7, 0x8a026936    ; 02f08: v_fma_mix_f32_bf16 v183, v54, v52, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d08b8, 0x8a026936    ; 02f10: v_fma_mix_f32_bf16 v184, v54, v52, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d00b9, 0x8a026b36    ; 02f18: v_fma_mix_f32_bf16 v185, v54, v53, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d08ba, 0x8a026b36    ; 02f20: v_fma_mix_f32_bf16 v186, v54, v53, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d00bb, 0x8a026537    ; 02f28: v_fma_mix_f32_bf16 v187, v55, v50, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d08bc, 0x8a026537    ; 02f30: v_fma_mix_f32_bf16 v188, v55, v50, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d00bd, 0x8a026737    ; 02f38: v_fma_mix_f32_bf16 v189, v55, v51, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d08be, 0x8a026737    ; 02f40: v_fma_mix_f32_bf16 v190, v55, v51, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d00bf, 0x8a026937    ; 02f48: v_fma_mix_f32_bf16 v191, v55, v52, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d08c0, 0x8a026937    ; 02f50: v_fma_mix_f32_bf16 v192, v55, v52, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d00c1, 0x8a026b37    ; 02f58: v_fma_mix_f32_bf16 v193, v55, v53, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d08c2, 0x8a026b37    ; 02f60: v_fma_mix_f32_bf16 v194, v55, v53, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xbfc00000    ; 02f68: s_wait_loadcnt 0x0
    dd 0xca10015e, 0x09080156    ; 02f6c: v_dual_mov_b32 v9, v94 :: v_dual_mov_b32 v8, v86
    dd 0xca100152, 0x3232013c    ; 02f74: v_dual_mov_b32 v50, v82 :: v_dual_mov_b32 v51, v60
    dd 0xcf208157, 0x00000153, 0x3c00005e    ; 02f7c: v_dual_mov_b32 v94, v87 :: v_dual_mov_b32 v60, v83
    dd 0xbf870223    ; 02f88: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0xcc284034, 0x1a02d108    ; 02f8c: v_pk_mul_f32 v[52:53], v[8:9], v[104:105]
    dd 0xcc284036, 0x1a02d908    ; 02f94: v_pk_mul_f32 v[54:55], v[8:9], v[108:109]
    dd 0xcc284038, 0x1a02c532    ; 02f9c: v_pk_mul_f32 v[56:57], v[50:51], v[98:99]
    dd 0xbf870004    ; 02fa4: s_delay_alu instid0(VALU_DEP_4)
    dd 0xcc28403a, 0x1a02d15e    ; 02fa8: v_pk_mul_f32 v[58:59], v[94:95], v[104:105]
    dd 0xcc284040, 0x1a02c53c    ; 02fb0: v_pk_mul_f32 v[64:65], v[60:61], v[98:99]
    dd 0xcc284042, 0x1a02d532    ; 02fb8: v_pk_mul_f32 v[66:67], v[50:51], v[106:107]
    dd 0xcc284044, 0x1a02d95e    ; 02fc0: v_pk_mul_f32 v[68:69], v[94:95], v[108:109]
    dd 0xcc284046, 0x1a02d53c    ; 02fc8: v_pk_mul_f32 v[70:71], v[60:61], v[106:107]
    dd 0xcc284048, 0x1a02e108    ; 02fd0: v_pk_mul_f32 v[72:73], v[8:9], v[112:113]
    dd 0xcc28404a, 0x1a02dd32    ; 02fd8: v_pk_mul_f32 v[74:75], v[50:51], v[110:111]
    dd 0xcc28404c, 0x1a02e15e    ; 02fe0: v_pk_mul_f32 v[76:77], v[94:95], v[112:113]
    dd 0xcc284052, 0x1a02dd3c    ; 02fe8: v_pk_mul_f32 v[82:83], v[60:61], v[110:111]
    dd 0xcc284056, 0x1a02e908    ; 02ff0: v_pk_mul_f32 v[86:87], v[8:9], v[116:117]
    dd 0xcc28405a, 0x1a02e532    ; 02ff8: v_pk_mul_f32 v[90:91], v[50:51], v[114:115]
    dd 0xcc28405c, 0x1a02e95e    ; 03000: v_pk_mul_f32 v[92:93], v[94:95], v[116:117]
    dd 0xcc284086, 0x1a02e53c    ; 03008: v_pk_mul_f32 v[134:135], v[60:61], v[114:115]
    dd 0xcc284088, 0x1a02f108    ; 03010: v_pk_mul_f32 v[136:137], v[8:9], v[120:121]
    dd 0xcc28408a, 0x1a02ed32    ; 03018: v_pk_mul_f32 v[138:139], v[50:51], v[118:119]
    dd 0xcc28408c, 0x1a02f15e    ; 03020: v_pk_mul_f32 v[140:141], v[94:95], v[120:121]
    dd 0xcc28408e, 0x1a02ed3c    ; 03028: v_pk_mul_f32 v[142:143], v[60:61], v[118:119]
    dd 0xcc284090, 0x1a02f908    ; 03030: v_pk_mul_f32 v[144:145], v[8:9], v[124:125]
    dd 0xcc284092, 0x1a02f532    ; 03038: v_pk_mul_f32 v[146:147], v[50:51], v[122:123]
    dd 0xcc284094, 0x1a02f95e    ; 03040: v_pk_mul_f32 v[148:149], v[94:95], v[124:125]
    dd 0xcc284096, 0x1a02f53c    ; 03048: v_pk_mul_f32 v[150:151], v[60:61], v[122:123]
    dd 0xcc284098, 0x1a030108    ; 03050: v_pk_mul_f32 v[152:153], v[8:9], v[128:129]
    dd 0xcc28409a, 0x1a02fd32    ; 03058: v_pk_mul_f32 v[154:155], v[50:51], v[126:127]
    dd 0xcc28409c, 0x1a03015e    ; 03060: v_pk_mul_f32 v[156:157], v[94:95], v[128:129]
    dd 0xcc28409e, 0x1a02fd3c    ; 03068: v_pk_mul_f32 v[158:159], v[60:61], v[126:127]
    dd 0xcc2840a0, 0x1a030908    ; 03070: v_pk_mul_f32 v[160:161], v[8:9], v[132:133]
    dd 0xcc2840a2, 0x1a030532    ; 03078: v_pk_mul_f32 v[162:163], v[50:51], v[130:131]
    dd 0xcc28405e, 0x1a03095e    ; 03080: v_pk_mul_f32 v[94:95], v[94:95], v[132:133]
    dd 0xcc28403c, 0x1a03053c    ; 03088: v_pk_mul_f32 v[60:61], v[60:61], v[130:131]
    dd 0x06107338    ; 03090: v_add_f32_e32 v8, v56, v57
    dd 0xc9088340, 0x09328742    ; 03094: v_dual_add_f32 v9, v64, v65 :: v_dual_add_f32 v50, v66, v67
    dd 0x06668f46    ; 0309c: v_add_f32_e32 v51, v70, v71
    dd 0xbf870193    ; 030a0: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf10414a, 0x004b0108, 0x08003438    ; 030a4: v_dual_add_f32 v56, v74, v75 :: v_dual_add_f32 v8, v8, v52
    dd 0x06127509    ; 030b0: v_add_f32_e32 v9, v9, v58
    dd 0xbf870193    ; 030b4: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xc9086d32, 0x32328933    ; 030b8: v_dual_add_f32 v50, v50, v54 :: v_dual_add_f32 v51, v51, v68
    dd 0x06689138    ; 030c0: v_add_f32_e32 v52, v56, v72
    dd 0xbf870193    ; 030c4: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xc9086b08, 0x08087709    ; 030c8: v_dual_add_f32 v8, v8, v53 :: v_dual_add_f32 v9, v9, v59
    dd 0xc9086f32, 0x32328b33    ; 030d0: v_dual_add_f32 v50, v50, v55 :: v_dual_add_f32 v51, v51, v69
    dd 0xbf870193    ; 030d8: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x06689334    ; 030dc: v_add_f32_e32 v52, v52, v73
    dd 0xc9094908, 0x08094d09    ; 030e0: v_dual_add_f32 v8, v8, v164 :: v_dual_add_f32 v9, v9, v166
    dd 0xbf870193    ; 030e8: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xc9094b32, 0x32334f33    ; 030ec: v_dual_add_f32 v50, v50, v165 :: v_dual_add_f32 v51, v51, v167
    dd 0xc9095934, 0x3734a752    ; 030f4: v_dual_add_f32 v55, v52, v172 :: v_dual_add_f32 v52, v82, v83
    dd 0x066ab75a    ; 030fc: v_add_f32_e32 v53, v90, v91
    dd 0xbf870213    ; 03100: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd76d0032, 0x02026508    ; 03104: v_cvt_pk_bf16_f32 v50, v8, v50
    dd 0xd76d0036, 0x02026709    ; 0310c: v_cvt_pk_bf16_f32 v54, v9, v51
    dd 0xbf870214    ; 03114: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xc9090f86, 0x33349934    ; 03118: v_dual_add_f32 v51, v134, v135 :: v_dual_add_f32 v52, v52, v76
    dd 0x066aad35    ; 03120: v_add_f32_e32 v53, v53, v86
    dd 0xbf8704a4    ; 03124: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x368464ff, 0xffff0000    ; 03128: v_and_b32_e32 v66, 0xffff0000, v50
    dd 0xbe8200ff, 0xffff0000    ; 03130: s_mov_b32 s2, 0xffff0000
    dd 0xcf452090, 0x00360002, 0x43403609    ; 03138: v_dual_lshlrev_b32 v9, 16, v54 :: v_dual_bitop2_b32 v67, s2, v54 bitop3:0x40
    dd 0xcf444090, 0x00320134, 0x3a004d08    ; 03144: v_dual_lshlrev_b32 v8, 16, v50 :: v_dual_add_f32 v58, v52, v77
    dd 0x0676af35    ; 03150: v_add_f32_e32 v59, v53, v87
    dd 0xbf870223    ; 03154: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0xcc284034, 0x1a028512    ; 03158: v_pk_mul_f32 v[52:53], v[18:19], v[66:67]
    dd 0x0666b933    ; 03160: v_add_f32_e32 v51, v51, v92
    dd 0xcc284038, 0x1a021112    ; 03164: v_pk_mul_f32 v[56:57], v[18:19], v[8:9]
    dd 0xbf870214    ; 0316c: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xc9095d3a, 0x3a3b5b3b    ; 03170: v_dual_add_f32 v58, v58, v174 :: v_dual_add_f32 v59, v59, v173
    dd 0x07486b34    ; 03178: v_add_f32_e32 v164, v52, v53
    dd 0xbf870214    ; 0317c: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x0668bb33    ; 03180: v_add_f32_e32 v52, v51, v93
    dd 0xcf104138, 0x0039018a, 0x35008ba5    ; 03184: v_dual_add_f32 v165, v56, v57 :: v_dual_add_f32 v53, v138, v139
    dd 0xbf870224    ; 03190: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0xd76d0033, 0x02027737    ; 03194: v_cvt_pk_bf16_f32 v51, v55, v59
    dd 0x06711f8e    ; 0319c: v_add_f32_e32 v56, v142, v143
    dd 0x06695f34    ; 031a0: v_add_f32_e32 v52, v52, v175
    dd 0xbf8704a4    ; 031a4: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf104192, 0x00930135, 0x35008839    ; 031a8: v_dual_add_f32 v57, v146, v147 :: v_dual_add_f32 v53, v53, v136
    dd 0xbe8200ff, 0xffff0000    ; 031b4: s_mov_b32 s2, 0xffff0000
    dd 0xcf452090, 0x00330002, 0x46403344    ; 031bc: v_dual_lshlrev_b32 v68, 16, v51 :: v_dual_bitop2_b32 v70, s2, v51 bitop3:0x40
    dd 0xbf870193    ; 031c8: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd76d0037, 0x0202693a    ; 031cc: v_cvt_pk_bf16_f32 v55, v58, v52
    dd 0xc9091938, 0x34351335    ; 031d4: v_dual_add_f32 v52, v56, v140 :: v_dual_add_f32 v53, v53, v137
    dd 0xcf104139, 0x00900196, 0x3a009738    ; 031dc: v_dual_add_f32 v56, v57, v144 :: v_dual_add_f32 v58, v150, v151
    dd 0xbe8200ff, 0xffff0000    ; 031e8: s_mov_b32 s2, 0xffff0000
    dd 0xbf870483    ; 031f0: s_delay_alu instid0(VALU_DEP_3) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x00370002, 0x47403745    ; 031f4: v_dual_lshlrev_b32 v69, 16, v55 :: v_dual_bitop2_b32 v71, s2, v55 bitop3:0x40
    dd 0xbf870193    ; 03200: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xc9096935, 0x3b411b34    ; 03204: v_dual_add_f32 v59, v53, v180 :: v_dual_add_f32 v64, v52, v141
    dd 0x06832338    ; 0320c: v_add_f32_e32 v65, v56, v145
    dd 0xbf870213    ; 03210: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xcc284034, 0x1a028d12    ; 03214: v_pk_mul_f32 v[52:53], v[18:19], v[70:71]
    dd 0xcc284038, 0x1a028912    ; 0321c: v_pk_mul_f32 v[56:57], v[18:19], v[68:69]
    dd 0xbf870214    ; 03224: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xcf10413a, 0x00940140, 0x4000033a    ; 03228: v_dual_add_f32 v58, v58, v148 :: v_dual_add_f32 v64, v64, v3
    dd 0x06836b41    ; 03234: v_add_f32_e32 v65, v65, v181
    dd 0xbf870214    ; 03238: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x074c6b34    ; 0323c: v_add_f32_e32 v166, v52, v53
    dd 0x074e7338    ; 03240: v_add_f32_e32 v167, v56, v57
    dd 0xbf870244    ; 03244: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_3) | instid1(VALU_DEP_4)
    dd 0x066b2b3a    ; 03248: v_add_f32_e32 v53, v58, v149
    dd 0x0671379a    ; 0324c: v_add_f32_e32 v56, v154, v155
    dd 0xd76d0034, 0x0202833b    ; 03250: v_cvt_pk_bf16_f32 v52, v59, v65
    dd 0x06733f9e    ; 03258: v_add_f32_e32 v57, v158, v159
    dd 0xc90947a2, 0x3a356d35    ; 0325c: v_dual_add_f32 v58, v162, v163 :: v_dual_add_f32 v53, v53, v182
    dd 0xbf8704a4    ; 03264: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x06773138    ; 03268: v_add_f32_e32 v59, v56, v152
    dd 0xbe8200ff, 0xffff0000    ; 0326c: s_mov_b32 s2, 0xffff0000
    dd 0xcf452090, 0x00340002, 0x4a403448    ; 03274: v_dual_lshlrev_b32 v72, 16, v52 :: v_dual_bitop2_b32 v74, s2, v52 bitop3:0x40
    dd 0x06733939    ; 03280: v_add_f32_e32 v57, v57, v156
    dd 0xd76d0038, 0x02026b40    ; 03284: v_cvt_pk_bf16_f32 v56, v64, v53
    dd 0xc909333b, 0x353b413a    ; 0328c: v_dual_add_f32 v53, v59, v153 :: v_dual_add_f32 v58, v58, v160
    dd 0x06807b3c    ; 03294: v_add_f32_e32 v64, v60, v61
    dd 0xbe8200ff, 0xffff0000    ; 03298: s_mov_b32 s2, 0xffff0000
    dd 0xbf870483    ; 032a0: s_delay_alu instid0(VALU_DEP_3) | instid1(SALU_CYCLE_1)
    dd 0xcf112139, 0x009d0002, 0x4b403839    ; 032a4: v_dual_add_f32 v57, v57, v157 :: v_dual_bitop2_b32 v75, s2, v56 bitop3:0x40
    dd 0xbf8701a3    ; 032b0: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xcf444090, 0x00380135, 0x3500bb49    ; 032b4: v_dual_lshlrev_b32 v73, 16, v56 :: v_dual_add_f32 v53, v53, v187
    dd 0x0683433a    ; 032c0: v_add_f32_e32 v65, v58, v161
    dd 0x06737b39    ; 032c4: v_add_f32_e32 v57, v57, v189
    dd 0xbf870214    ; 032c8: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xcc28403a, 0x1a029512    ; 032cc: v_pk_mul_f32 v[58:59], v[18:19], v[74:75]
    dd 0xcc28403c, 0x1a029112    ; 032d4: v_pk_mul_f32 v[60:61], v[18:19], v[72:73]
    dd 0xbf870194    ; 032dc: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf104140, 0x005e0141, 0x4c00bc40    ; 032e0: v_dual_add_f32 v64, v64, v94 :: v_dual_add_f32 v76, v65, v188
    dd 0xca080160, 0x4198773a    ; 032ec: v_dual_mov_b32 v65, v96 :: v_dual_add_f32 v152, v58, v59
    dd 0xbf870193    ; 032f4: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x07327b3c    ; 032f8: v_add_f32_e32 v153, v60, v61
    dd 0x0678bf40    ; 032fc: v_add_f32_e32 v60, v64, v95
    dd 0xbf870004    ; 03300: s_delay_alu instid0(VALU_DEP_4)
    dd 0xd76d0035, 0x02029935    ; 03304: v_cvt_pk_bf16_f32 v53, v53, v76
    dd 0xca100158, 0x403a013e    ; 0330c: v_dual_mov_b32 v64, v88 :: v_dual_mov_b32 v59, v62
    dd 0x7e740354    ; 03314: v_mov_b32_e32 v58, v84
    dd 0xbe8200ff, 0xffff0000    ; 03318: s_mov_b32 s2, 0xffff0000
    dd 0xbf870483    ; 03320: s_delay_alu instid0(VALU_DEP_3) | instid1(SALU_CYCLE_1)
    dd 0xcf11213c, 0x00be0002, 0x4c40353e    ; 03324: v_dual_add_f32 v62, v60, v190 :: v_dual_bitop2_b32 v76, s2, v53 bitop3:0x40
    dd 0xbf870003    ; 03330: s_delay_alu instid0(VALU_DEP_3)
    dd 0xcc28403c, 0x1a02d140    ; 03334: v_pk_mul_f32 v[60:61], v[64:65], v[104:105]
    dd 0xcc284052, 0x1a02d940    ; 0333c: v_pk_mul_f32 v[82:83], v[64:65], v[108:109]
    dd 0xcc284056, 0x1a02c53a    ; 03344: v_pk_mul_f32 v[86:87], v[58:59], v[98:99]
    dd 0xcc28405a, 0x1a02d53a    ; 0334c: v_pk_mul_f32 v[90:91], v[58:59], v[106:107]
    dd 0xcc28405c, 0x1a02e140    ; 03354: v_pk_mul_f32 v[92:93], v[64:65], v[112:113]
    dd 0xcc28405e, 0x1a02dd3a    ; 0335c: v_pk_mul_f32 v[94:95], v[58:59], v[110:111]
    dd 0xcc284086, 0x1a02e940    ; 03364: v_pk_mul_f32 v[134:135], v[64:65], v[116:117]
    dd 0xcc284088, 0x1a02e53a    ; 0336c: v_pk_mul_f32 v[136:137], v[58:59], v[114:115]
    dd 0xcc28408a, 0x1a02f140    ; 03374: v_pk_mul_f32 v[138:139], v[64:65], v[120:121]
    dd 0xcc28408c, 0x1a02ed3a    ; 0337c: v_pk_mul_f32 v[140:141], v[58:59], v[118:119]
    dd 0xcc28408e, 0x1a02f940    ; 03384: v_pk_mul_f32 v[142:143], v[64:65], v[124:125]
    dd 0xcc284090, 0x1a02f53a    ; 0338c: v_pk_mul_f32 v[144:145], v[58:59], v[122:123]
    dd 0xcc284092, 0x1a030140    ; 03394: v_pk_mul_f32 v[146:147], v[64:65], v[128:129]
    dd 0xcc284094, 0x1a02fd3a    ; 0339c: v_pk_mul_f32 v[148:149], v[58:59], v[126:127]
    dd 0xcc284040, 0x1a030940    ; 033a4: v_pk_mul_f32 v[64:65], v[64:65], v[132:133]
    dd 0xcc284096, 0x1a03053a    ; 033ac: v_pk_mul_f32 v[150:151], v[58:59], v[130:131]
    dd 0x0674af56    ; 033b4: v_add_f32_e32 v58, v86, v87
    dd 0x0676b75a    ; 033b8: v_add_f32_e32 v59, v90, v91
    dd 0xc908bf5e, 0x4d551388    ; 033bc: v_dual_add_f32 v77, v94, v95 :: v_dual_add_f32 v84, v136, v137
    dd 0xbf870113    ; 033c4: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcf10418c, 0x008d013a, 0x3a003c56    ; 033c8: v_dual_add_f32 v86, v140, v141 :: v_dual_add_f32 v58, v58, v60
    dd 0xc908a53b, 0x3b3cb94d    ; 033d4: v_dual_add_f32 v59, v59, v82 :: v_dual_add_f32 v60, v77, v92
    dd 0xbf870193    ; 033dc: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x069b0d54    ; 033e0: v_add_f32_e32 v77, v84, v134
    dd 0x06a51556    ; 033e4: v_add_f32_e32 v82, v86, v138
    dd 0xbf870193    ; 033e8: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xc9087b3a, 0x3a3aa73b    ; 033ec: v_dual_add_f32 v58, v58, v61 :: v_dual_add_f32 v59, v59, v83
    dd 0xc908bb3c, 0x3c3d0f4d    ; 033f4: v_dual_add_f32 v60, v60, v93 :: v_dual_add_f32 v61, v77, v135
    dd 0xbf870193    ; 033fc: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x069b1752    ; 03400: v_add_f32_e32 v77, v82, v139
    dd 0xc909513a, 0x3a3b533b    ; 03404: v_dual_add_f32 v58, v58, v168 :: v_dual_add_f32 v59, v59, v169
    dd 0xbf870193    ; 0340c: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xc909613c, 0x3c3d633d    ; 03410: v_dual_add_f32 v60, v60, v176 :: v_dual_add_f32 v61, v61, v177
    dd 0xcf10414d, 0x00b70190, 0x4d009157    ; 03418: v_dual_add_f32 v87, v77, v183 :: v_dual_add_f32 v77, v144, v145
    dd 0xbf870223    ; 03424: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0xd76d003a, 0x0202773a    ; 03428: v_cvt_pk_bf16_f32 v58, v58, v59
    dd 0x06a52b94    ; 03430: v_add_f32_e32 v82, v148, v149
    dd 0xd76d003b, 0x02027b3c    ; 03434: v_cvt_pk_bf16_f32 v59, v60, v61
    dd 0xd76d0039, 0x02027d39    ; 0343c: v_cvt_pk_bf16_f32 v57, v57, v62
    dd 0x06791d4d    ; 03444: v_add_f32_e32 v60, v77, v142
    dd 0xbe8200ff, 0xffff0000    ; 03448: s_mov_b32 s2, 0xffff0000
    dd 0xbf8704a9    ; 03450: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x003a0002, 0x5a403a58    ; 03454: v_dual_lshlrev_b32 v88, 16, v58 :: v_dual_bitop2_b32 v90, s2, v58 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 03460: s_mov_b32 s2, 0xffff0000
    dd 0xcf452090, 0x003b0002, 0x56403b54    ; 03468: v_dual_lshlrev_b32 v84, 16, v59 :: v_dual_bitop2_b32 v86, s2, v59 bitop3:0x40
    dd 0xc9091f3c, 0x3c3d2552    ; 03474: v_dual_add_f32 v60, v60, v143 :: v_dual_add_f32 v61, v82, v146
    dd 0xbe8200ff, 0xffff0000    ; 0347c: s_mov_b32 s2, 0xffff0000
    dd 0xbf870119    ; 03484: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcf112196, 0x00970002, 0x4d40393e    ; 03488: v_dual_add_f32 v62, v150, v151 :: v_dual_bitop2_b32 v77, s2, v57 bitop3:0x40
    dd 0xc923713c, 0x3c527290    ; 03494: v_dual_add_f32 v60, v60, v184 :: v_dual_lshlrev_b32 v83, 16, v57
    dd 0xbf870192    ; 0349c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xc909273d, 0x3d3e813e    ; 034a0: v_dual_add_f32 v61, v61, v147 :: v_dual_add_f32 v62, v62, v64
    dd 0xcc28405c, 0x1a029912    ; 034a8: v_pk_mul_f32 v[92:93], v[18:19], v[76:77]
    dd 0x30a46a90    ; 034b0: v_lshlrev_b32_e32 v82, 16, v53
    dd 0xbf870214    ; 034b4: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd76d003c, 0x02027957    ; 034b8: v_cvt_pk_bf16_f32 v60, v87, v60
    dd 0xc9097f3d, 0x3d3e833e    ; 034c0: v_dual_add_f32 v61, v61, v191 :: v_dual_add_f32 v62, v62, v65
    dd 0xbf870214    ; 034c8: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x070cbb5c    ; 034cc: v_add_f32_e32 v134, v92, v93
    dd 0xcc284012, 0x1a02a512    ; 034d0: v_pk_mul_f32 v[18:19], v[18:19], v[82:83]
    dd 0xbe8200ff, 0xffff0000    ; 034d8: s_mov_b32 s2, 0xffff0000
    dd 0xbf8701a9    ; 034e0: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xcf452090, 0x003c0002, 0x5e403c5c    ; 034e4: v_dual_lshlrev_b32 v92, 16, v60 :: v_dual_bitop2_b32 v94, s2, v60 bitop3:0x40
    dd 0xcf10813e, 0x00c00159, 0x60000040    ; 034f0: v_dual_add_f32 v64, v62, v192 :: v_dual_mov_b32 v96, v89
    dd 0xc9102712, 0x873e0155    ; 034fc: v_dual_add_f32 v135, v18, v19 :: v_dual_mov_b32 v62, v85
    dd 0xbf870192    ; 03504: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd76d003d, 0x0202813d    ; 03508: v_cvt_pk_bf16_f32 v61, v61, v64
    dd 0xcc284012, 0x1a02d160    ; 03510: v_pk_mul_f32 v[18:19], v[96:97], v[104:105]
    dd 0xcc284040, 0x1a02d960    ; 03518: v_pk_mul_f32 v[64:65], v[96:97], v[108:109]
    dd 0xbf870004    ; 03520: s_delay_alu instid0(VALU_DEP_4)
    dd 0xcc284062, 0x1a02c53e    ; 03524: v_pk_mul_f32 v[98:99], v[62:63], v[98:99]
    dd 0xcc284068, 0x1a02d53e    ; 0352c: v_pk_mul_f32 v[104:105], v[62:63], v[106:107]
    dd 0xcc28406a, 0x1a02e160    ; 03534: v_pk_mul_f32 v[106:107], v[96:97], v[112:113]
    dd 0xcc28406c, 0x1a02dd3e    ; 0353c: v_pk_mul_f32 v[108:109], v[62:63], v[110:111]
    dd 0xcc28406e, 0x1a02e960    ; 03544: v_pk_mul_f32 v[110:111], v[96:97], v[116:117]
    dd 0xcc284070, 0x1a02e53e    ; 0354c: v_pk_mul_f32 v[112:113], v[62:63], v[114:115]
    dd 0xcc284072, 0x1a02f160    ; 03554: v_pk_mul_f32 v[114:115], v[96:97], v[120:121]
    dd 0xcc284074, 0x1a02ed3e    ; 0355c: v_pk_mul_f32 v[116:117], v[62:63], v[118:119]
    dd 0xcc284076, 0x1a02f960    ; 03564: v_pk_mul_f32 v[118:119], v[96:97], v[124:125]
    dd 0xcc284078, 0x1a02f53e    ; 0356c: v_pk_mul_f32 v[120:121], v[62:63], v[122:123]
    dd 0xcc28407a, 0x1a030160    ; 03574: v_pk_mul_f32 v[122:123], v[96:97], v[128:129]
    dd 0xcc28407c, 0x1a02fd3e    ; 0357c: v_pk_mul_f32 v[124:125], v[62:63], v[126:127]
    dd 0xcc284060, 0x1a030960    ; 03584: v_pk_mul_f32 v[96:97], v[96:97], v[132:133]
    dd 0xcc28403e, 0x1a03053e    ; 0358c: v_pk_mul_f32 v[62:63], v[62:63], v[130:131]
    dd 0xcf104162, 0x00630168, 0x57006955    ; 03594: v_dual_add_f32 v85, v98, v99 :: v_dual_add_f32 v87, v104, v105
    dd 0x06b2db6c    ; 035a0: v_add_f32_e32 v89, v108, v109
    dd 0x06b6e370    ; 035a4: v_add_f32_e32 v91, v112, v113
    dd 0x06baeb74    ; 035a8: v_add_f32_e32 v93, v116, v117
    dd 0x06bef378    ; 035ac: v_add_f32_e32 v95, v120, v121
    dd 0xcf10417c, 0x007d013e, 0x3e003f62    ; 035b0: v_dual_add_f32 v98, v124, v125 :: v_dual_add_f32 v62, v62, v63
    dd 0xc9082555, 0x123e8157    ; 035bc: v_dual_add_f32 v18, v85, v18 :: v_dual_add_f32 v63, v87, v64
    dd 0x0680d559    ; 035c4: v_add_f32_e32 v64, v89, v106
    dd 0x06aadd5b    ; 035c8: v_add_f32_e32 v85, v91, v110
    dd 0x06aee55d    ; 035cc: v_add_f32_e32 v87, v93, v114
    dd 0x06b2ed5f    ; 035d0: v_add_f32_e32 v89, v95, v118
    dd 0x06b6f562    ; 035d4: v_add_f32_e32 v91, v98, v122
    dd 0x067cc13e    ; 035d8: v_add_f32_e32 v62, v62, v96
    dd 0xc9082712, 0x1212833f    ; 035dc: v_dual_add_f32 v18, v18, v19 :: v_dual_add_f32 v19, v63, v65
    dd 0x067ed740    ; 035e4: v_add_f32_e32 v63, v64, v107
    dd 0x0680df55    ; 035e8: v_add_f32_e32 v64, v85, v111
    dd 0x0682e757    ; 035ec: v_add_f32_e32 v65, v87, v115
    dd 0x06aaef59    ; 035f0: v_add_f32_e32 v85, v89, v119
    dd 0xc908f75b, 0x573ec33e    ; 035f4: v_dual_add_f32 v87, v91, v123 :: v_dual_add_f32 v62, v62, v97
    dd 0xc9095512, 0x12135713    ; 035fc: v_dual_add_f32 v18, v18, v170 :: v_dual_add_f32 v19, v19, v171
    dd 0xc909653f, 0x3f416740    ; 03604: v_dual_add_f32 v63, v63, v178 :: v_dual_add_f32 v64, v64, v179
    dd 0x06837341    ; 0360c: v_add_f32_e32 v65, v65, v185
    dd 0xbf870244    ; 03610: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_3) | instid1(VALU_DEP_4)
    dd 0xcf104155, 0x00ba0157, 0x5700c155    ; 03614: v_dual_add_f32 v85, v85, v186 :: v_dual_add_f32 v87, v87, v193
    dd 0x06b3853e    ; 03620: v_add_f32_e32 v89, v62, v194
    dd 0xd76d003e, 0x02022712    ; 03624: v_cvt_pk_bf16_f32 v62, v18, v19
    dd 0xd76d003f, 0x0202813f    ; 0362c: v_cvt_pk_bf16_f32 v63, v63, v64
    dd 0xd76d0040, 0x0202ab41    ; 03634: v_cvt_pk_bf16_f32 v64, v65, v85
    dd 0x36c07aff, 0xffff0000    ; 0363c: v_and_b32_e32 v96, 0xffff0000, v61
    dd 0xd76d0041, 0x0202b357    ; 03644: v_cvt_pk_bf16_f32 v65, v87, v89
    dd 0xbe8200ff, 0xffff0000    ; 0364c: s_mov_b32 s2, 0xffff0000
    dd 0xbf8704a9    ; 03654: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x003e0002, 0x5b403e59    ; 03658: v_dual_lshlrev_b32 v89, 16, v62 :: v_dual_bitop2_b32 v91, s2, v62 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 03664: s_mov_b32 s2, 0xffff0000
    dd 0xcf452090, 0x003f0002, 0x57403f55    ; 0366c: v_dual_lshlrev_b32 v85, 16, v63 :: v_dual_bitop2_b32 v87, s2, v63 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 03678: s_mov_b32 s2, 0xffff0000
    dd 0xbf8704a9    ; 03680: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x00400002, 0x5f40405d    ; 03684: v_dual_lshlrev_b32 v93, 16, v64 :: v_dual_bitop2_b32 v95, s2, v64 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 03690: s_mov_b32 s2, 0xffff0000
    dd 0xcf452090, 0x00410002, 0x61404163    ; 03698: v_dual_lshlrev_b32 v99, 16, v65 :: v_dual_bitop2_b32 v97, s2, v65 bitop3:0x40
    dd 0x30c47a90    ; 036a4: v_lshlrev_b32_e32 v98, 16, v61
    dd 0xcc284012, 0x1a02b514    ; 036a8: v_pk_mul_f32 v[18:19], v[20:21], v[90:91]
    dd 0xcc284068, 0x1a02b114    ; 036b0: v_pk_mul_f32 v[104:105], v[20:21], v[88:89]
    dd 0xcc28406a, 0x1a02ad14    ; 036b8: v_pk_mul_f32 v[106:107], v[20:21], v[86:87]
    dd 0xcc28406c, 0x1a02a914    ; 036c0: v_pk_mul_f32 v[108:109], v[20:21], v[84:85]
    dd 0xcc28406e, 0x1a02bd14    ; 036c8: v_pk_mul_f32 v[110:111], v[20:21], v[94:95]
    dd 0xcc284070, 0x1a02b914    ; 036d0: v_pk_mul_f32 v[112:113], v[20:21], v[92:93]
    dd 0xcc284072, 0x1a02c114    ; 036d8: v_pk_mul_f32 v[114:115], v[20:21], v[96:97]
    dd 0xcc284014, 0x1a02c514    ; 036e0: v_pk_mul_f32 v[20:21], v[20:21], v[98:99]
    dd 0xcf1041a4, 0x001201a5, 0x68006812    ; 036e8: v_dual_add_f32 v18, v164, v18 :: v_dual_add_f32 v104, v165, v104
    dd 0xcf1041a6, 0x006a01a7, 0x6c006c6a    ; 036f4: v_dual_add_f32 v106, v166, v106 :: v_dual_add_f32 v108, v167, v108
    dd 0xcf104198, 0x006e0199, 0x7000706e    ; 03700: v_dual_add_f32 v110, v152, v110 :: v_dual_add_f32 v112, v153, v112
    dd 0xbf870214    ; 0370c: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xcf104186, 0x00720187, 0x14001472    ; 03710: v_dual_add_f32 v114, v134, v114 :: v_dual_add_f32 v20, v135, v20
    dd 0xc9082712, 0x1212d368    ; 0371c: v_dual_add_f32 v18, v18, v19 :: v_dual_add_f32 v19, v104, v105
    dd 0xbf870214    ; 03724: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xc908d76a, 0x6868db6c    ; 03728: v_dual_add_f32 v104, v106, v107 :: v_dual_add_f32 v105, v108, v109
    dd 0xc908df6e, 0x6a6ae370    ; 03730: v_dual_add_f32 v106, v110, v111 :: v_dual_add_f32 v107, v112, v113
    dd 0xbf870214    ; 03738: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xc908e772, 0x6c142b14    ; 0373c: v_dual_add_f32 v108, v114, v115 :: v_dual_add_f32 v21, v20, v21
    dd 0xd76d0012, 0x02022513    ; 03744: v_cvt_pk_bf16_f32 v18, v19, v18
    dd 0xbf870214    ; 0374c: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd76d0013, 0x0202d169    ; 03750: v_cvt_pk_bf16_f32 v19, v105, v104
    dd 0xd76d0014, 0x0202d56b    ; 03758: v_cvt_pk_bf16_f32 v20, v107, v106
    dd 0xbf870004    ; 03760: s_delay_alu instid0(VALU_DEP_4)
    dd 0xd76d0015, 0x0202d915    ; 03764: v_cvt_pk_bf16_f32 v21, v21, v108
    dd 0xbfa30016    ; 0376c: s_cbranch_vccz 22
    dd 0xa98c421a    ; 03770: s_add_nc_u64 s[12:13], s[26:27], s[66:67]
    dd 0xa98e1016    ; 03774: s_add_nc_u64 s[14:15], s[22:23], s[16:17]
    dd 0x50d09c0c    ; 03778: v_add_nc_u64_e32 v[104:105], s[12:13], v[78:79]
    dd 0x50d49c0e    ; 0377c: v_add_nc_u64_e32 v[106:107], s[14:15], v[78:79]
    dd 0xbf881f9f    ; 03780: s_wait_alu depctr_va_vdst(1)
    dd 0xbf850003    ; 03784: s_clause 0x3
    dd 0xee07407c, 0x19000000, 0x00000068    ; 03788: global_store_b128 v[104:105], v[50:53], off
    dd 0xee07407c, 0x1b000000, 0x00280068    ; 03794: global_store_b128 v[104:105], v[54:57], off offset:10240
    dd 0xee07407c, 0x1d000000, 0x00500068    ; 037a0: global_store_b128 v[104:105], v[58:61], off offset:20480
    dd 0xee07407c, 0x1f000000, 0x00780068    ; 037ac: global_store_b128 v[104:105], v[62:65], off offset:30720
    dd 0xbf880f9f    ; 037b8: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x09000000, 0x0000006a    ; 037bc: global_store_b128 v[106:107], v[18:21], off
    dd 0xbfc50001    ; 037c8: s_wait_xcnt 0x1
    dd 0xbf88ff87    ; 037cc: s_wait_alu depctr_vm_vsrc(1)
    dd 0xc8c68542, 0x03688743    ; 037d0: v_dual_mul_f32 v3, v66, v66 :: v_dual_mul_f32 v104, v67, v67
    dd 0xc8c6b55a, 0x5a5ab75b    ; 037d8: v_dual_mul_f32 v90, v90, v90 :: v_dual_mul_f32 v91, v91, v91
    dd 0xbfc50000    ; 037e0: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 037e4: s_wait_alu depctr_vm_vsrc(0)
    dd 0xc8c61108, 0x696a1309    ; 037e8: v_dual_mul_f32 v105, v8, v8 :: v_dual_mul_f32 v106, v9, v9
    dd 0xc8c6b158, 0x5858b359    ; 037f0: v_dual_mul_f32 v88, v88, v88 :: v_dual_mul_f32 v89, v89, v89
    dd 0xc8c68d46, 0x6b6c8f47    ; 037f8: v_dual_mul_f32 v107, v70, v70 :: v_dual_mul_f32 v108, v71, v71
    dd 0xc8c6ad56, 0x5656af57    ; 03800: v_dual_mul_f32 v86, v86, v86 :: v_dual_mul_f32 v87, v87, v87
    dd 0xc8c68944, 0x6d6e8b45    ; 03808: v_dual_mul_f32 v109, v68, v68 :: v_dual_mul_f32 v110, v69, v69
    dd 0xc8c6a954, 0x5454ab55    ; 03810: v_dual_mul_f32 v84, v84, v84 :: v_dual_mul_f32 v85, v85, v85
    dd 0xc8c6954a, 0x4a4a974b    ; 03818: v_dual_mul_f32 v74, v74, v74 :: v_dual_mul_f32 v75, v75, v75
    dd 0xc8c6bd5e, 0x5e5ebf5f    ; 03820: v_dual_mul_f32 v94, v94, v94 :: v_dual_mul_f32 v95, v95, v95
    dd 0xc8c69148, 0x48489349    ; 03828: v_dual_mul_f32 v72, v72, v72 :: v_dual_mul_f32 v73, v73, v73
    dd 0xc8c6b95c, 0x5c5cbb5d    ; 03830: v_dual_mul_f32 v92, v92, v92 :: v_dual_mul_f32 v93, v93, v93
    dd 0xcf451090, 0x00140090, 0x08001209    ; 03838: v_dual_lshlrev_b32 v9, 16, v20 :: v_dual_lshlrev_b32 v8, 16, v18
    dd 0x368628ff, 0xffff0000    ; 03844: v_and_b32_e32 v67, 0xffff0000, v20
    dd 0xbe8200ff, 0xffff0000    ; 0384c: s_mov_b32 s2, 0xffff0000
    dd 0xbf870009    ; 03854: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf0d214c, 0x004c0002, 0x4240124c    ; 03858: v_dual_mul_f32 v76, v76, v76 :: v_dual_bitop2_b32 v66, s2, v18 bitop3:0x40
    dd 0xc8c69b4d, 0x4d60c160    ; 03864: v_dual_mul_f32 v77, v77, v77 :: v_dual_mul_f32 v96, v96, v96
    dd 0xc8c6c361, 0x6152a552    ; 0386c: v_dual_mul_f32 v97, v97, v97 :: v_dual_mul_f32 v82, v82, v82
    dd 0xc8c6a753, 0x5362c562    ; 03874: v_dual_mul_f32 v83, v83, v83 :: v_dual_mul_f32 v98, v98, v98
    dd 0xcf0d1163, 0x00630090, 0x45001563    ; 0387c: v_dual_mul_f32 v99, v99, v99 :: v_dual_lshlrev_b32 v69, 16, v21
    dd 0xbe8200ff, 0xffff0000    ; 03888: s_mov_b32 s2, 0xffff0000
    dd 0xbf8704a9    ; 03890: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x00130002, 0x47401544    ; 03894: v_dual_lshlrev_b32 v68, 16, v19 :: v_dual_bitop2_b32 v71, s2, v21 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 038a0: s_mov_b32 s2, 0xffff0000
    dd 0xcf112103, 0x00690002, 0x46401303    ; 038a8: v_dual_add_f32 v3, v3, v105 :: v_dual_bitop2_b32 v70, s2, v19 bitop3:0x40
    dd 0xc908db6b, 0x6948914a    ; 038b4: v_dual_add_f32 v105, v107, v109 :: v_dual_add_f32 v72, v74, v72
    dd 0xcc284008, 0x1a021108    ; 038bc: v_pk_mul_f32 v[8:9], v[8:9], v[8:9]
    dd 0xcc284042, 0x1a028542    ; 038c4: v_pk_mul_f32 v[66:67], v[66:67], v[66:67]
    dd 0x0694a54c    ; 038cc: v_add_f32_e32 v74, v76, v82
    dd 0xcc284044, 0x1a028944    ; 038d0: v_pk_mul_f32 v[68:69], v[68:69], v[68:69]
    dd 0xcc284046, 0x1a028d46    ; 038d8: v_pk_mul_f32 v[70:71], v[70:71], v[70:71]
    dd 0x0606d503    ; 038e0: v_add_f32_e32 v3, v3, v106
    dd 0xcf104169, 0x006e0148, 0x4800494c    ; 038e4: v_dual_add_f32 v76, v105, v110 :: v_dual_add_f32 v72, v72, v73
    dd 0xcc294008, 0x1a028508    ; 038f0: v_pk_add_f32 v[8:9], v[8:9], v[66:67]
    dd 0x0692a74a    ; 038f8: v_add_f32_e32 v73, v74, v83
    dd 0xcc294042, 0x1a028d44    ; 038fc: v_pk_add_f32 v[66:67], v[68:69], v[70:71]
    dd 0x06060768    ; 03904: v_add_f32_e32 v3, v104, v3
    dd 0x0688996c    ; 03908: v_add_f32_e32 v68, v108, v76
    dd 0xbf870194    ; 0390c: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xc908914b, 0x4546934d    ; 03910: v_dual_add_f32 v69, v75, v72 :: v_dual_add_f32 v70, v77, v73
    dd 0xcf204108, 0x00000103, 0x03005847    ; 03918: v_dual_mov_b32 v71, v8 :: v_dual_add_f32 v3, v3, v88
    dd 0xbf870193    ; 03924: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x0688a944    ; 03928: v_add_f32_e32 v68, v68, v84
    dd 0xc908b945, 0x4546c546    ; 0392c: v_dual_add_f32 v69, v69, v92 :: v_dual_add_f32 v70, v70, v98
    dd 0xbf870213    ; 03934: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x7e8e02e9, 0x00000047    ; 03938: v_mov_b32_dpp v71, v71 dpp8:[0,0,0,0,0,0,0,0]
    dd 0x0606075a    ; 03940: v_add_f32_e32 v3, v90, v3
    dd 0xbf870214    ; 03944: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x06888956    ; 03948: v_add_f32_e32 v68, v86, v68
    dd 0xc9088b5e, 0x45468d60    ; 0394c: v_dual_add_f32 v69, v94, v69 :: v_dual_add_f32 v70, v96, v70
    dd 0xbf870193    ; 03954: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf104080, 0x00470103, 0x03005947    ; 03958: v_dual_add_f32 v71, 0, v71 :: v_dual_add_f32 v3, v3, v89
    dd 0x0688ab44    ; 03964: v_add_f32_e32 v68, v68, v85
    dd 0xbf870193    ; 03968: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xc908bb45, 0x4546c746    ; 0396c: v_dual_add_f32 v69, v69, v93 :: v_dual_add_f32 v70, v70, v99
    dd 0xca080109, 0x4848075b    ; 03974: v_dual_mov_b32 v72, v9 :: v_dual_add_f32 v73, v91, v3
    dd 0xbf870193    ; 0397c: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x06888957    ; 03980: v_add_f32_e32 v68, v87, v68
    dd 0xc9088b5f, 0x45468d61    ; 03984: v_dual_add_f32 v69, v95, v69 :: v_dual_add_f32 v70, v97, v70
    dd 0xbf8701b3    ; 0398c: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(VALU_DEP_3)
    dd 0x7e9002e9, 0x00000048    ; 03990: v_mov_b32_dpp v72, v72 dpp8:[0,0,0,0,0,0,0,0]
    dd 0xca100142, 0x034a0143    ; 03998: v_dual_mov_b32 v3, v66 :: v_dual_mov_b32 v74, v67
    dd 0xca100108, 0x4b4c0109    ; 039a0: v_dual_mov_b32 v75, v8 :: v_dual_mov_b32 v76, v9
    dd 0x068e9147    ; 039a8: v_add_f32_e32 v71, v71, v72
    dd 0xbf870213    ; 039ac: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x7e0602e9, 0x00000003    ; 039b0: v_mov_b32_dpp v3, v3 dpp8:[0,0,0,0,0,0,0,0]
    dd 0x7e9402e9, 0x0000004a    ; 039b8: v_mov_b32_dpp v74, v74 dpp8:[0,0,0,0,0,0,0,0]
    dd 0xbf870224    ; 039c0: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0x7e9602e9, 0x2492494b    ; 039c4: v_mov_b32_dpp v75, v75 dpp8:[1,1,1,1,1,1,1,1]
    dd 0x7e9802e9, 0x2492494c    ; 039cc: v_mov_b32_dpp v76, v76 dpp8:[1,1,1,1,1,1,1,1]
    dd 0xca080142, 0x48020680    ; 039d4: v_dual_mov_b32 v72, v66 :: v_dual_add_f32 v3, 0, v3
    dd 0x7e9a0343    ; 039dc: v_mov_b32_e32 v77, v67
    dd 0xbf870194    ; 039e0: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf108147, 0x004b0108, 0x4b000047    ; 039e4: v_dual_add_f32 v71, v71, v75 :: v_dual_mov_b32 v75, v8
    dd 0x7e9002e9, 0x24924948    ; 039f0: v_mov_b32_dpp v72, v72 dpp8:[1,1,1,1,1,1,1,1]
    dd 0xbf870214    ; 039f8: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x06069503    ; 039fc: v_add_f32_e32 v3, v3, v74
    dd 0x7e9a02e9, 0x2492494d    ; 03a00: v_mov_b32_dpp v77, v77 dpp8:[1,1,1,1,1,1,1,1]
    dd 0xbf870224    ; 03a08: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0x068e9947    ; 03a0c: v_add_f32_e32 v71, v71, v76
    dd 0x7e9602e9, 0x4924924b    ; 03a10: v_mov_b32_dpp v75, v75 dpp8:[2,2,2,2,2,2,2,2]
    dd 0xca080109, 0x4a029103    ; 03a18: v_dual_mov_b32 v74, v9 :: v_dual_add_f32 v3, v3, v72
    dd 0xcf208142, 0x00000143, 0x4c000048    ; 03a20: v_dual_mov_b32 v72, v66 :: v_dual_mov_b32 v76, v67
    dd 0xbf870193    ; 03a2c: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x068e9747    ; 03a30: v_add_f32_e32 v71, v71, v75
    dd 0x7e9402e9, 0x4924924a    ; 03a34: v_mov_b32_dpp v74, v74 dpp8:[2,2,2,2,2,2,2,2]
    dd 0xbf870214    ; 03a3c: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x06069b03    ; 03a40: v_add_f32_e32 v3, v3, v77
    dd 0x7e9002e9, 0x49249248    ; 03a44: v_mov_b32_dpp v72, v72 dpp8:[2,2,2,2,2,2,2,2]
    dd 0x7e9802e9, 0x4924924c    ; 03a4c: v_mov_b32_dpp v76, v76 dpp8:[2,2,2,2,2,2,2,2]
    dd 0xbf870194    ; 03a54: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf204108, 0x00000147, 0x47004a4b    ; 03a58: v_dual_mov_b32 v75, v8 :: v_dual_add_f32 v71, v71, v74
    dd 0xca080109, 0x4a029103    ; 03a64: v_dual_mov_b32 v74, v9 :: v_dual_add_f32 v3, v3, v72
    dd 0x7e900342    ; 03a6c: v_mov_b32_e32 v72, v66
    dd 0xbf870223    ; 03a70: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0x7e9602e9, 0x6db6db4b    ; 03a74: v_mov_b32_dpp v75, v75 dpp8:[3,3,3,3,3,3,3,3]
    dd 0x7e9a0343    ; 03a7c: v_mov_b32_e32 v77, v67
    dd 0x7e9402e9, 0x6db6db4a    ; 03a80: v_mov_b32_dpp v74, v74 dpp8:[3,3,3,3,3,3,3,3]
    dd 0x06069903    ; 03a88: v_add_f32_e32 v3, v3, v76
    dd 0x7e9002e9, 0x6db6db48    ; 03a8c: v_mov_b32_dpp v72, v72 dpp8:[3,3,3,3,3,3,3,3]
    dd 0x068e9747    ; 03a94: v_add_f32_e32 v71, v71, v75
    dd 0x7e9a02e9, 0x6db6db4d    ; 03a98: v_mov_b32_dpp v77, v77 dpp8:[3,3,3,3,3,3,3,3]
    dd 0xca100108, 0x4b4c0109    ; 03aa0: v_dual_mov_b32 v75, v8 :: v_dual_mov_b32 v76, v9
    dd 0xbf870214    ; 03aa8: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x06069103    ; 03aac: v_add_f32_e32 v3, v3, v72
    dd 0xc9109547, 0x47480142    ; 03ab0: v_dual_add_f32 v71, v71, v74 :: v_dual_mov_b32 v72, v66
    dd 0xbf870213    ; 03ab8: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x7e9602e9, 0x9249244b    ; 03abc: v_mov_b32_dpp v75, v75 dpp8:[4,4,4,4,4,4,4,4]
    dd 0x7e9802e9, 0x9249244c    ; 03ac4: v_mov_b32_dpp v76, v76 dpp8:[4,4,4,4,4,4,4,4]
    dd 0xbf870254    ; 03acc: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_4) | instid1(VALU_DEP_4)
    dd 0x06069b03    ; 03ad0: v_add_f32_e32 v3, v3, v77
    dd 0x7e940343    ; 03ad4: v_mov_b32_e32 v74, v67
    dd 0x7e9002e9, 0x92492448    ; 03ad8: v_mov_b32_dpp v72, v72 dpp8:[4,4,4,4,4,4,4,4]
    dd 0xcf108147, 0x004b0108, 0x4b000047    ; 03ae0: v_dual_add_f32 v71, v71, v75 :: v_dual_mov_b32 v75, v8
    dd 0x7e9a0309    ; 03aec: v_mov_b32_e32 v77, v9
    dd 0x7e9402e9, 0x9249244a    ; 03af0: v_mov_b32_dpp v74, v74 dpp8:[4,4,4,4,4,4,4,4]
    dd 0xbf870214    ; 03af8: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x06069103    ; 03afc: v_add_f32_e32 v3, v3, v72
    dd 0x068e9947    ; 03b00: v_add_f32_e32 v71, v71, v76
    dd 0x7e9602e9, 0xb6db6d4b    ; 03b04: v_mov_b32_dpp v75, v75 dpp8:[5,5,5,5,5,5,5,5]
    dd 0x7e9a02e9, 0xb6db6d4d    ; 03b0c: v_mov_b32_dpp v77, v77 dpp8:[5,5,5,5,5,5,5,5]
    dd 0xbf870224    ; 03b14: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0xca080142, 0x48029503    ; 03b18: v_dual_mov_b32 v72, v66 :: v_dual_add_f32 v3, v3, v74
    dd 0x7e940343    ; 03b20: v_mov_b32_e32 v74, v67
    dd 0xcf108147, 0x004b0108, 0x4b000047    ; 03b24: v_dual_add_f32 v71, v71, v75 :: v_dual_mov_b32 v75, v8
    dd 0x7e1002e9, 0xffffff08    ; 03b30: v_mov_b32_dpp v8, v8 dpp8:[7,7,7,7,7,7,7,7]
    dd 0xbf870214    ; 03b38: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x7e9002e9, 0xb6db6d48    ; 03b3c: v_mov_b32_dpp v72, v72 dpp8:[5,5,5,5,5,5,5,5]
    dd 0x7e9402e9, 0xb6db6d4a    ; 03b44: v_mov_b32_dpp v74, v74 dpp8:[5,5,5,5,5,5,5,5]
    dd 0xbf870004    ; 03b4c: s_delay_alu instid0(VALU_DEP_4)
    dd 0x068e9b47    ; 03b50: v_add_f32_e32 v71, v71, v77
    dd 0x7e9602e9, 0xdb6db64b    ; 03b54: v_mov_b32_dpp v75, v75 dpp8:[6,6,6,6,6,6,6,6]
    dd 0x7e980309    ; 03b5c: v_mov_b32_e32 v76, v9
    dd 0x7e1202e9, 0xffffff09    ; 03b60: v_mov_b32_dpp v9, v9 dpp8:[7,7,7,7,7,7,7,7]
    dd 0xc9109103, 0x03480142    ; 03b68: v_dual_add_f32 v3, v3, v72 :: v_dual_mov_b32 v72, v66
    dd 0x7e8402e9, 0xffffff42    ; 03b70: v_mov_b32_dpp v66, v66 dpp8:[7,7,7,7,7,7,7,7]
    dd 0xbf870224    ; 03b78: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0x7e9802e9, 0xdb6db64c    ; 03b7c: v_mov_b32_dpp v76, v76 dpp8:[6,6,6,6,6,6,6,6]
    dd 0x068e9747    ; 03b84: v_add_f32_e32 v71, v71, v75
    dd 0x06069503    ; 03b88: v_add_f32_e32 v3, v3, v74
    dd 0x7e9002e9, 0xdb6db648    ; 03b8c: v_mov_b32_dpp v72, v72 dpp8:[6,6,6,6,6,6,6,6]
    dd 0x7e940343    ; 03b94: v_mov_b32_e32 v74, v67
    dd 0x7e8602e9, 0xffffff43    ; 03b98: v_mov_b32_dpp v67, v67 dpp8:[7,7,7,7,7,7,7,7]
    dd 0xcf108147, 0x004c0149, 0x4b000047    ; 03ba0: v_dual_add_f32 v71, v71, v76 :: v_dual_mov_b32 v75, v73
    dd 0xbf870214    ; 03bac: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x06069103    ; 03bb0: v_add_f32_e32 v3, v3, v72
    dd 0x7e9402e9, 0xdb6db64a    ; 03bb4: v_mov_b32_dpp v74, v74 dpp8:[6,6,6,6,6,6,6,6]
    dd 0xbf870213    ; 03bbc: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xcf204145, 0x00000147, 0x08000848    ; 03bc0: v_dual_mov_b32 v72, v69 :: v_dual_add_f32 v8, v71, v8
    dd 0x7e9602e9, 0x0000004b    ; 03bcc: v_mov_b32_dpp v75, v75 dpp8:[0,0,0,0,0,0,0,0]
    dd 0xbf870193    ; 03bd4: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf204144, 0x00000103, 0x03004a47    ; 03bd8: v_dual_mov_b32 v71, v68 :: v_dual_add_f32 v3, v3, v74
    dd 0x7e9002e9, 0x00000048    ; 03be4: v_mov_b32_dpp v72, v72 dpp8:[0,0,0,0,0,0,0,0]
    dd 0xbf870193    ; 03bec: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xc9081308, 0x08089680    ; 03bf0: v_dual_add_f32 v8, v8, v9 :: v_dual_add_f32 v9, 0, v75
    dd 0x7e8e02e9, 0x00000047    ; 03bf8: v_mov_b32_dpp v71, v71 dpp8:[0,0,0,0,0,0,0,0]
    dd 0xbf8701a4    ; 03c00: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xc9108503, 0x03420146    ; 03c04: v_dual_add_f32 v3, v3, v66 :: v_dual_mov_b32 v66, v70
    dd 0x7e940349    ; 03c0c: v_mov_b32_e32 v74, v73
    dd 0xcf104109, 0x00480080, 0x47004709    ; 03c10: v_dual_add_f32 v9, v9, v72 :: v_dual_add_f32 v71, 0, v71
    dd 0xbf870213    ; 03c1c: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x06068703    ; 03c20: v_add_f32_e32 v3, v3, v67
    dd 0x7e8402e9, 0x00000042    ; 03c24: v_mov_b32_dpp v66, v66 dpp8:[0,0,0,0,0,0,0,0]
    dd 0xbf8701a4    ; 03c2c: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0x7e9402e9, 0x2492494a    ; 03c30: v_mov_b32_dpp v74, v74 dpp8:[1,1,1,1,1,1,1,1]
    dd 0xca100145, 0x43480144    ; 03c38: v_dual_mov_b32 v67, v69 :: v_dual_mov_b32 v72, v68
    dd 0xc9080708, 0x03088547    ; 03c40: v_dual_add_f32 v3, v8, v3 :: v_dual_add_f32 v8, v71, v66
    dd 0xbf870193    ; 03c48: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x06129509    ; 03c4c: v_add_f32_e32 v9, v9, v74
    dd 0x7e8602e9, 0x24924943    ; 03c50: v_mov_b32_dpp v67, v67 dpp8:[1,1,1,1,1,1,1,1]
    dd 0xbf8701b4    ; 03c58: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_2) | instid1(VALU_DEP_3)
    dd 0x7e9002e9, 0x24924948    ; 03c5c: v_mov_b32_dpp v72, v72 dpp8:[1,1,1,1,1,1,1,1]
    dd 0xca100146, 0x42460149    ; 03c64: v_dual_mov_b32 v66, v70 :: v_dual_mov_b32 v71, v73
    dd 0x7e940345    ; 03c6c: v_mov_b32_e32 v74, v69
    dd 0xc9088709, 0x09089108    ; 03c70: v_dual_add_f32 v9, v9, v67 :: v_dual_add_f32 v8, v8, v72
    dd 0xbf870213    ; 03c78: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x7e8402e9, 0x24924942    ; 03c7c: v_mov_b32_dpp v66, v66 dpp8:[1,1,1,1,1,1,1,1]
    dd 0x7e8e02e9, 0x49249247    ; 03c84: v_mov_b32_dpp v71, v71 dpp8:[2,2,2,2,2,2,2,2]
    dd 0xbf8701a4    ; 03c8c: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0x7e9402e9, 0x4924924a    ; 03c90: v_mov_b32_dpp v74, v74 dpp8:[2,2,2,2,2,2,2,2]
    dd 0xca100144, 0x43480146    ; 03c98: v_dual_mov_b32 v67, v68 :: v_dual_mov_b32 v72, v70
    dd 0xc9088508, 0x08088f09    ; 03ca0: v_dual_add_f32 v8, v8, v66 :: v_dual_add_f32 v9, v9, v71
    dd 0x7e840349    ; 03ca8: v_mov_b32_e32 v66, v73
    dd 0xbf870213    ; 03cac: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x7e8602e9, 0x49249243    ; 03cb0: v_mov_b32_dpp v67, v67 dpp8:[2,2,2,2,2,2,2,2]
    dd 0x7e9002e9, 0x49249248    ; 03cb8: v_mov_b32_dpp v72, v72 dpp8:[2,2,2,2,2,2,2,2]
    dd 0x7e8e0345    ; 03cc0: v_mov_b32_e32 v71, v69
    dd 0x06129509    ; 03cc4: v_add_f32_e32 v9, v9, v74
    dd 0x7e8402e9, 0x6db6db42    ; 03cc8: v_mov_b32_dpp v66, v66 dpp8:[3,3,3,3,3,3,3,3]
    dd 0x06108708    ; 03cd0: v_add_f32_e32 v8, v8, v67
    dd 0x7e860344    ; 03cd4: v_mov_b32_e32 v67, v68
    dd 0x7e8e02e9, 0x6db6db47    ; 03cd8: v_mov_b32_dpp v71, v71 dpp8:[3,3,3,3,3,3,3,3]
    dd 0xbf870214    ; 03ce0: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xca080146, 0x4a088509    ; 03ce4: v_dual_mov_b32 v74, v70 :: v_dual_add_f32 v9, v9, v66
    dd 0x06109108    ; 03cec: v_add_f32_e32 v8, v8, v72
    dd 0xbf870224    ; 03cf0: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0x7e8602e9, 0x6db6db43    ; 03cf4: v_mov_b32_dpp v67, v67 dpp8:[3,3,3,3,3,3,3,3]
    dd 0x7e840349    ; 03cfc: v_mov_b32_e32 v66, v73
    dd 0x7e9402e9, 0x6db6db4a    ; 03d00: v_mov_b32_dpp v74, v74 dpp8:[3,3,3,3,3,3,3,3]
    dd 0x06128f09    ; 03d08: v_add_f32_e32 v9, v9, v71
    dd 0xbf870214    ; 03d0c: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xca080145, 0x47088708    ; 03d10: v_dual_mov_b32 v71, v69 :: v_dual_add_f32 v8, v8, v67
    dd 0x7e8402e9, 0x92492442    ; 03d18: v_mov_b32_dpp v66, v66 dpp8:[4,4,4,4,4,4,4,4]
    dd 0xca100144, 0x43480146    ; 03d20: v_dual_mov_b32 v67, v68 :: v_dual_mov_b32 v72, v70
    dd 0xbf870213    ; 03d28: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x7e8e02e9, 0x92492447    ; 03d2c: v_mov_b32_dpp v71, v71 dpp8:[4,4,4,4,4,4,4,4]
    dd 0x06109508    ; 03d34: v_add_f32_e32 v8, v8, v74
    dd 0xbf870214    ; 03d38: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x06128509    ; 03d3c: v_add_f32_e32 v9, v9, v66
    dd 0x7e8602e9, 0x92492443    ; 03d40: v_mov_b32_dpp v67, v67 dpp8:[4,4,4,4,4,4,4,4]
    dd 0x7e9002e9, 0x92492448    ; 03d48: v_mov_b32_dpp v72, v72 dpp8:[4,4,4,4,4,4,4,4]
    dd 0xcf208149, 0x00000145, 0x4a000042    ; 03d50: v_dual_mov_b32 v66, v73 :: v_dual_mov_b32 v74, v69
    dd 0xbf870214    ; 03d5c: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x06128f09    ; 03d60: v_add_f32_e32 v9, v9, v71
    dd 0x06108708    ; 03d64: v_add_f32_e32 v8, v8, v67
    dd 0x7e860344    ; 03d68: v_mov_b32_e32 v67, v68
    dd 0xbf870004    ; 03d6c: s_delay_alu instid0(VALU_DEP_4)
    dd 0x7e8402e9, 0xb6db6d42    ; 03d70: v_mov_b32_dpp v66, v66 dpp8:[5,5,5,5,5,5,5,5]
    dd 0x7e9402e9, 0xb6db6d4a    ; 03d78: v_mov_b32_dpp v74, v74 dpp8:[5,5,5,5,5,5,5,5]
    dd 0xbf88ef9f    ; 03d80: s_wait_alu depctr_va_vdst(14)
    dd 0xdb7c2440, 0x00003a65    ; 03d84: ds_store_b128 v101, v[58:61] offset:9280
    dd 0x06109108    ; 03d8c: v_add_f32_e32 v8, v8, v72
    dd 0x7e8602e9, 0xb6db6d43    ; 03d90: v_mov_b32_dpp v67, v67 dpp8:[5,5,5,5,5,5,5,5]
    dd 0x06128509    ; 03d98: v_add_f32_e32 v9, v9, v66
    dd 0xdb7c2240, 0x00003665    ; 03d9c: ds_store_b128 v101, v[54:57] offset:8768
    dd 0xdb7c2040, 0x00003265    ; 03da4: ds_store_b128 v101, v[50:53] offset:8256
    dd 0xdb7c2040, 0x00003e66    ; 03dac: ds_store_b128 v102, v[62:65] offset:8256
    dd 0xc9088708, 0x08089509    ; 03db4: v_dual_add_f32 v8, v8, v67 :: v_dual_add_f32 v9, v9, v74
    dd 0xbf88ff87    ; 03dbc: s_wait_alu depctr_vm_vsrc(1)
    dd 0xca100146, 0x32320149    ; 03dc0: v_dual_mov_b32 v50, v70 :: v_dual_mov_b32 v51, v73
    dd 0x7e9202e9, 0xffffff49    ; 03dc8: v_mov_b32_dpp v73, v73 dpp8:[7,7,7,7,7,7,7,7]
    dd 0xbf044805    ; 03dd0: s_cmp_lt_i32 s5, s72
    dd 0x7e680345    ; 03dd4: v_mov_b32_e32 v52, v69
    dd 0x7e8a02e9, 0xffffff45    ; 03dd8: v_mov_b32_dpp v69, v69 dpp8:[7,7,7,7,7,7,7,7]
    dd 0x7e6402e9, 0xb6db6d32    ; 03de0: v_mov_b32_dpp v50, v50 dpp8:[5,5,5,5,5,5,5,5]
    dd 0x7e6602e9, 0xdb6db633    ; 03de8: v_mov_b32_dpp v51, v51 dpp8:[6,6,6,6,6,6,6,6]
    dd 0x981280c1    ; 03df0: s_cselect_b32 s18, -1, 0
    dd 0x7e6802e9, 0xdb6db634    ; 03df4: v_mov_b32_dpp v52, v52 dpp8:[6,6,6,6,6,6,6,6]
    dd 0x7e6a0344    ; 03dfc: v_mov_b32_e32 v53, v68
    dd 0x7e8802e9, 0xffffff44    ; 03e00: v_mov_b32_dpp v68, v68 dpp8:[7,7,7,7,7,7,7,7]
    dd 0xc9086508, 0x08086709    ; 03e08: v_dual_add_f32 v8, v8, v50 :: v_dual_add_f32 v9, v9, v51
    dd 0xbf034805    ; 03e10: s_cmp_ge_i32 s5, s72
    dd 0xbf8701b3    ; 03e14: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(VALU_DEP_3)
    dd 0x7e6a02e9, 0xdb6db635    ; 03e18: v_mov_b32_dpp v53, v53 dpp8:[6,6,6,6,6,6,6,6]
    dd 0x7e640346    ; 03e20: v_mov_b32_e32 v50, v70
    dd 0x7e8c02e9, 0xffffff46    ; 03e24: v_mov_b32_dpp v70, v70 dpp8:[7,7,7,7,7,7,7,7]
    dd 0xc9086909, 0x09086b08    ; 03e2c: v_dual_add_f32 v9, v9, v52 :: v_dual_add_f32 v8, v8, v53
    dd 0xbf870093    ; 03e34: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x7e6402e9, 0xdb6db632    ; 03e38: v_mov_b32_dpp v50, v50 dpp8:[6,6,6,6,6,6,6,6]
    dd 0xc9089309, 0x09086508    ; 03e40: v_dual_add_f32 v9, v9, v73 :: v_dual_add_f32 v8, v8, v50
    dd 0xbf870091    ; 03e48: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xc9088b09, 0x09088908    ; 03e4c: v_dual_add_f32 v9, v9, v69 :: v_dual_add_f32 v8, v8, v68
    dd 0x06108d08    ; 03e54: v_add_f32_e32 v8, v8, v70
    dd 0xbf870001    ; 03e58: s_delay_alu instid0(VALU_DEP_1)
    dd 0x06101109    ; 03e5c: v_add_f32_e32 v8, v9, v8
    dd 0xbf880f9f    ; 03e60: s_wait_alu depctr_va_vdst(0)
    dd 0xbfa2000d    ; 03e64: s_cbranch_scc1 13
    dd 0xcc084009, 0x1a02552e    ; 03e68: v_pk_min_i16 v9, v46, v42
    dd 0xbf870091    ; 03e70: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcc314009, 0x1c8a4d09    ; 03e74: v_pk_min3_i16 v9, v9, v38, v34
    dd 0x7c7412ff, 0xffff8000    ; 03e7c: v_cmp_eq_u16_e32 vcc_lo, 0x8000, v9.l
    dd 0xbf870002    ; 03e84: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd43a1002, 0x020212ff, 0xffff8000    ; 03e88: v_cmp_eq_u16_e64 s2, 0x8000, v9.h op_sel:[0,1,0]
    dd 0x8c6a026a    ; 03e94: s_or_b32 vcc_lo, vcc_lo, s2
    dd 0xbfa40d77    ; 03e98: s_cbranch_vccnz 3447
    dd 0x8b027e12    ; 03e9c: s_and_b32 s2, s18, exec_lo
    dd 0xbfa10024    ; 03ea0: s_cbranch_scc0 36
    dd 0xbe9c0004    ; 03ea4: s_mov_b32 s28, s4
    dd 0xbea40006    ; 03ea8: s_mov_b32 s36, s6
    dd 0xbea80008    ; 03eac: s_mov_b32 s40, s8
    dd 0xbe9f0080    ; 03eb0: s_mov_b32 s31, 0
    dd 0xbe9e00ff, 0x00ffffff    ; 03eb4: s_mov_b32 s30, 0xffffff
    dd 0xbea7001f    ; 03ebc: s_mov_b32 s39, s31
    dd 0xbea6001e    ; 03ec0: s_mov_b32 s38, s30
    dd 0xbeaa001e    ; 03ec4: s_mov_b32 s42, s30
    dd 0xbeab001f    ; 03ec8: s_mov_b32 s43, s31
    dd 0xbe8400ff, 0x80008000    ; 03ecc: s_mov_b32 s4, 0x80008000
    dd 0xbf8704b9    ; 03ed4: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xbe850004    ; 03ed8: s_mov_b32 s5, s4
    dd 0xbe860004    ; 03edc: s_mov_b32 s6, s4
    dd 0xbe870004    ; 03ee0: s_mov_b32 s7, s4
    dd 0x7e683a06    ; 03ee4: v_mov_b64_e32 v[52:53], s[6:7]
    dd 0xbf88ff83    ; 03ee8: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e643a04    ; 03eec: v_mov_b64_e32 v[50:51], s[4:5]
    dd 0xbf880f9f    ; 03ef0: s_wait_alu depctr_va_vdst(0)
    dd 0xc407407c, 0x408c3832, 0x00000067    ; 03ef4: buffer_store_b128 v[50:53], v103, s[28:31], null offen scope:SCOPE_SYS
    dd 0xc407407c, 0x408c4832, 0x00000067    ; 03f00: buffer_store_b128 v[50:53], v103, s[36:39], null offen scope:SCOPE_SYS
    dd 0xc407407c, 0x408c5032, 0x00000067    ; 03f0c: buffer_store_b128 v[50:53], v103, s[40:43], null offen scope:SCOPE_SYS
    dd 0xbfc50002    ; 03f18: s_wait_xcnt 0x2
    dd 0x8c9cfe0a, 0x00000000, 0xfe000000    ; 03f1c: s_or_b64 s[28:29], s[10:11], 0xfe00000000000000
    dd 0xc407407c, 0x408c3832, 0x00000067    ; 03f28: buffer_store_b128 v[50:53], v103, s[28:31], null offen scope:SCOPE_SYS
    dd 0xbf88ff83    ; 03f34: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e120280    ; 03f38: v_mov_b32_e32 v9, 0
    dd 0xbfc50000    ; 03f3c: s_wait_xcnt 0x0
    dd 0xcc3d1032, 0x1a01e52e    ; 03f40: v_fma_mix_f32_bf16 v50, v46, 1.0, 0 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d182e, 0x1a01e52e    ; 03f48: v_fma_mix_f32_bf16 v46, v46, 1.0, 0 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcf451090, 0x001a0090, 0x44000445    ; 03f50: v_dual_lshlrev_b32 v69, 16, v26 :: v_dual_lshlrev_b32 v68, 16, v4
    dd 0x308e3c90    ; 03f5c: v_lshlrev_b32_e32 v71, 16, v30
    dd 0x308c2c90    ; 03f60: v_lshlrev_b32_e32 v70, 16, v22
    dd 0x369234ff, 0xffff0000    ; 03f64: v_and_b32_e32 v73, 0xffff0000, v26
    dd 0x369008ff, 0xffff0000    ; 03f6c: v_and_b32_e32 v72, 0xffff0000, v4
    dd 0x36963cff, 0xffff0000    ; 03f74: v_and_b32_e32 v75, 0xffff0000, v30
    dd 0x36942cff, 0xffff0000    ; 03f7c: v_and_b32_e32 v74, 0xffff0000, v22
    dd 0xcc3d1004, 0x1a01e52f    ; 03f84: v_fma_mix_f32_bf16 v4, v47, 1.0, 0 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1816, 0x1a01e52f    ; 03f8c: v_fma_mix_f32_bf16 v22, v47, 1.0, 0 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcf451090, 0x001b0090, 0x4c00054d    ; 03f94: v_dual_lshlrev_b32 v77, 16, v27 :: v_dual_lshlrev_b32 v76, 16, v5
    dd 0x30a63e90    ; 03fa0: v_lshlrev_b32_e32 v83, 16, v31
    dd 0x30a42e90    ; 03fa4: v_lshlrev_b32_e32 v82, 16, v23
    dd 0x36aa36ff, 0xffff0000    ; 03fa8: v_and_b32_e32 v85, 0xffff0000, v27
    dd 0x36a80aff, 0xffff0000    ; 03fb0: v_and_b32_e32 v84, 0xffff0000, v5
    dd 0x36ae3eff, 0xffff0000    ; 03fb8: v_and_b32_e32 v87, 0xffff0000, v31
    dd 0x36ac2eff, 0xffff0000    ; 03fc0: v_and_b32_e32 v86, 0xffff0000, v23
    dd 0xcc3d1005, 0x1a01e530    ; 03fc8: v_fma_mix_f32_bf16 v5, v48, 1.0, 0 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1817, 0x1a01e530    ; 03fd0: v_fma_mix_f32_bf16 v23, v48, 1.0, 0 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcf451090, 0x001c0090, 0x58000659    ; 03fd8: v_dual_lshlrev_b32 v89, 16, v28 :: v_dual_lshlrev_b32 v88, 16, v6
    dd 0x30b64090    ; 03fe4: v_lshlrev_b32_e32 v91, 16, v32
    dd 0x30b43090    ; 03fe8: v_lshlrev_b32_e32 v90, 16, v24
    dd 0x36ba38ff, 0xffff0000    ; 03fec: v_and_b32_e32 v93, 0xffff0000, v28
    dd 0x36b80cff, 0xffff0000    ; 03ff4: v_and_b32_e32 v92, 0xffff0000, v6
    dd 0x36be40ff, 0xffff0000    ; 03ffc: v_and_b32_e32 v95, 0xffff0000, v32
    dd 0x36bc30ff, 0xffff0000    ; 04004: v_and_b32_e32 v94, 0xffff0000, v24
    dd 0xcc3d1006, 0x1a01e531    ; 0400c: v_fma_mix_f32_bf16 v6, v49, 1.0, 0 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1818, 0x1a01e531    ; 04014: v_fma_mix_f32_bf16 v24, v49, 1.0, 0 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcf451090, 0x001d0090, 0x60000761    ; 0401c: v_dual_lshlrev_b32 v97, 16, v29 :: v_dual_lshlrev_b32 v96, 16, v7
    dd 0x30c64290    ; 04028: v_lshlrev_b32_e32 v99, 16, v33
    dd 0x30c43290    ; 0402c: v_lshlrev_b32_e32 v98, 16, v25
    dd 0x36d23aff, 0xffff0000    ; 04030: v_and_b32_e32 v105, 0xffff0000, v29
    dd 0x36d00eff, 0xffff0000    ; 04038: v_and_b32_e32 v104, 0xffff0000, v7
    dd 0x36d642ff, 0xffff0000    ; 04040: v_and_b32_e32 v107, 0xffff0000, v33
    dd 0x36d432ff, 0xffff0000    ; 04048: v_and_b32_e32 v106, 0xffff0000, v25
    dd 0xcc3d1007, 0x1cc9e52a    ; 04050: v_fma_mix_f32_bf16 v7, v42, 1.0, v50 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1819, 0x1cb9e52a    ; 04058: v_fma_mix_f32_bf16 v25, v42, 1.0, v46 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1004, 0x1c11e52b    ; 04060: v_fma_mix_f32_bf16 v4, v43, 1.0, v4 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1816, 0x1c59e52b    ; 04068: v_fma_mix_f32_bf16 v22, v43, 1.0, v22 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1005, 0x1c15e52c    ; 04070: v_fma_mix_f32_bf16 v5, v44, 1.0, v5 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1817, 0x1c5de52c    ; 04078: v_fma_mix_f32_bf16 v23, v44, 1.0, v23 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1006, 0x1c19e52d    ; 04080: v_fma_mix_f32_bf16 v6, v45, 1.0, v6 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1818, 0x1c61e52d    ; 04088: v_fma_mix_f32_bf16 v24, v45, 1.0, v24 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1007, 0x1c1de526    ; 04090: v_fma_mix_f32_bf16 v7, v38, 1.0, v7 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1819, 0x1c65e526    ; 04098: v_fma_mix_f32_bf16 v25, v38, 1.0, v25 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1004, 0x1c11e527    ; 040a0: v_fma_mix_f32_bf16 v4, v39, 1.0, v4 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1816, 0x1c59e527    ; 040a8: v_fma_mix_f32_bf16 v22, v39, 1.0, v22 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1005, 0x1c15e528    ; 040b0: v_fma_mix_f32_bf16 v5, v40, 1.0, v5 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1817, 0x1c5de528    ; 040b8: v_fma_mix_f32_bf16 v23, v40, 1.0, v23 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1006, 0x1c19e529    ; 040c0: v_fma_mix_f32_bf16 v6, v41, 1.0, v6 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1818, 0x1c61e529    ; 040c8: v_fma_mix_f32_bf16 v24, v41, 1.0, v24 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1007, 0x1c1de522    ; 040d0: v_fma_mix_f32_bf16 v7, v34, 1.0, v7 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1819, 0x1c65e522    ; 040d8: v_fma_mix_f32_bf16 v25, v34, 1.0, v25 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1004, 0x1c11e523    ; 040e0: v_fma_mix_f32_bf16 v4, v35, 1.0, v4 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1816, 0x1c59e523    ; 040e8: v_fma_mix_f32_bf16 v22, v35, 1.0, v22 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1005, 0x1c15e524    ; 040f0: v_fma_mix_f32_bf16 v5, v36, 1.0, v5 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1817, 0x1c5de524    ; 040f8: v_fma_mix_f32_bf16 v23, v36, 1.0, v23 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1006, 0x1c19e525    ; 04100: v_fma_mix_f32_bf16 v6, v37, 1.0, v6 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1818, 0x1c61e525    ; 04108: v_fma_mix_f32_bf16 v24, v37, 1.0, v24 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xd76d001a, 0x02023307    ; 04110: v_cvt_pk_bf16_f32 v26, v7, v25
    dd 0xd76d001b, 0x02022d04    ; 04118: v_cvt_pk_bf16_f32 v27, v4, v22
    dd 0xd76d001c, 0x02022f05    ; 04120: v_cvt_pk_bf16_f32 v28, v5, v23
    dd 0xaa84ff32, 0x00000060    ; 04128: s_mul_u64 s[4:5], s[50:51], 0x60
    dd 0xd76d001d, 0x02023106    ; 04130: v_cvt_pk_bf16_f32 v29, v6, v24
    dd 0x8b6a7e12    ; 04138: s_and_b32 vcc_lo, s18, exec_lo
    dd 0xaa86ff32, 0x00002800    ; 0413c: s_mul_u64 s[6:7], s[50:51], 0x2800
    dd 0xa984043a    ; 04144: s_add_nc_u64 s[4:5], s[58:59], s[4:5]
    dd 0xbf880f9f    ; 04148: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850005    ; 0414c: s_clause 0x5
    dd 0xee05c004, 0x00000016, 0x00000009    ; 04150: global_load_b128 v[22:25], v9, s[4:5]
    dd 0xee05c004, 0x00000004, 0x00001009    ; 0415c: global_load_b128 v[4:7], v9, s[4:5] offset:16
    dd 0xee05c004, 0x00000020, 0x00003009    ; 04168: global_load_b128 v[32:35], v9, s[4:5] offset:48
    dd 0xee05c004, 0x00000034, 0x00002009    ; 04174: global_load_b128 v[52:55], v9, s[4:5] offset:32
    dd 0xee05c004, 0x00000040, 0x00005009    ; 04180: global_load_b128 v[64:67], v9, s[4:5] offset:80
    dd 0xee05c004, 0x00000038, 0x00004009    ; 0418c: global_load_b128 v[56:59], v9, s[4:5] offset:64
    dd 0xbfc00004    ; 04198: s_wait_loadcnt 0x4
    dd 0xcc3d0067, 0x8a02091a    ; 0419c: v_fma_mix_f32_bf16 v103, v26, v4, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d088a, 0x8a02091a    ; 041a4: v_fma_mix_f32_bf16 v138, v26, v4, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d008b, 0x8a020b1a    ; 041ac: v_fma_mix_f32_bf16 v139, v26, v5, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d088c, 0x8a020b1a    ; 041b4: v_fma_mix_f32_bf16 v140, v26, v5, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d008d, 0x8a020d1a    ; 041bc: v_fma_mix_f32_bf16 v141, v26, v6, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d088e, 0x8a020d1a    ; 041c4: v_fma_mix_f32_bf16 v142, v26, v6, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d008f, 0x8a020f1a    ; 041cc: v_fma_mix_f32_bf16 v143, v26, v7, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d0890, 0x8a020f1a    ; 041d4: v_fma_mix_f32_bf16 v144, v26, v7, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d0091, 0x8a02091b    ; 041dc: v_fma_mix_f32_bf16 v145, v27, v4, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d0892, 0x8a02091b    ; 041e4: v_fma_mix_f32_bf16 v146, v27, v4, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d0093, 0x8a020b1b    ; 041ec: v_fma_mix_f32_bf16 v147, v27, v5, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d0894, 0x8a020b1b    ; 041f4: v_fma_mix_f32_bf16 v148, v27, v5, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d0095, 0x8a020d1b    ; 041fc: v_fma_mix_f32_bf16 v149, v27, v6, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d0896, 0x8a020d1b    ; 04204: v_fma_mix_f32_bf16 v150, v27, v6, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d0097, 0x8a020f1b    ; 0420c: v_fma_mix_f32_bf16 v151, v27, v7, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d0898, 0x8a020f1b    ; 04214: v_fma_mix_f32_bf16 v152, v27, v7, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d0099, 0x8a02091c    ; 0421c: v_fma_mix_f32_bf16 v153, v28, v4, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d089a, 0x8a02091c    ; 04224: v_fma_mix_f32_bf16 v154, v28, v4, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d009b, 0x8a020b1c    ; 0422c: v_fma_mix_f32_bf16 v155, v28, v5, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d089c, 0x8a020b1c    ; 04234: v_fma_mix_f32_bf16 v156, v28, v5, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d009d, 0x8a020d1c    ; 0423c: v_fma_mix_f32_bf16 v157, v28, v6, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d089e, 0x8a020d1c    ; 04244: v_fma_mix_f32_bf16 v158, v28, v6, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d009f, 0x8a020f1c    ; 0424c: v_fma_mix_f32_bf16 v159, v28, v7, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d08a0, 0x8a020f1c    ; 04254: v_fma_mix_f32_bf16 v160, v28, v7, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d00a1, 0x8a02091d    ; 0425c: v_fma_mix_f32_bf16 v161, v29, v4, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d08a2, 0x8a02091d    ; 04264: v_fma_mix_f32_bf16 v162, v29, v4, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d00a3, 0x8a020b1d    ; 0426c: v_fma_mix_f32_bf16 v163, v29, v5, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d08a4, 0x8a020b1d    ; 04274: v_fma_mix_f32_bf16 v164, v29, v5, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d00a5, 0x8a020d1d    ; 0427c: v_fma_mix_f32_bf16 v165, v29, v6, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d08a6, 0x8a020d1d    ; 04284: v_fma_mix_f32_bf16 v166, v29, v6, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d00a7, 0x8a020f1d    ; 0428c: v_fma_mix_f32_bf16 v167, v29, v7, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d08a8, 0x8a020f1d    ; 04294: v_fma_mix_f32_bf16 v168, v29, v7, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xbfc00000    ; 0429c: s_wait_loadcnt 0x0
    dd 0xca100140, 0x05040138    ; 042a0: v_dual_mov_b32 v5, v64 :: v_dual_mov_b32 v4, v56
    dd 0xca100134, 0x06060120    ; 042a8: v_dual_mov_b32 v6, v52 :: v_dual_mov_b32 v7, v32
    dd 0xcf208139, 0x00000135, 0x20000040    ; 042b0: v_dual_mov_b32 v64, v57 :: v_dual_mov_b32 v32, v53
    dd 0xbf870223    ; 042bc: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0xcc28401a, 0x1a028d04    ; 042c0: v_pk_mul_f32 v[26:27], v[4:5], v[70:71]
    dd 0xcc28401c, 0x1a029504    ; 042c8: v_pk_mul_f32 v[28:29], v[4:5], v[74:75]
    dd 0xcc28401e, 0x1a028906    ; 042d0: v_pk_mul_f32 v[30:31], v[6:7], v[68:69]
    dd 0xbf870004    ; 042d8: s_delay_alu instid0(VALU_DEP_4)
    dd 0xcc284024, 0x1a028d40    ; 042dc: v_pk_mul_f32 v[36:37], v[64:65], v[70:71]
    dd 0xcc284026, 0x1a028920    ; 042e4: v_pk_mul_f32 v[38:39], v[32:33], v[68:69]
    dd 0xcc284028, 0x1a029106    ; 042ec: v_pk_mul_f32 v[40:41], v[6:7], v[72:73]
    dd 0xcc28402a, 0x1a029540    ; 042f4: v_pk_mul_f32 v[42:43], v[64:65], v[74:75]
    dd 0xcc28402c, 0x1a029120    ; 042fc: v_pk_mul_f32 v[44:45], v[32:33], v[72:73]
    dd 0xcc28402e, 0x1a02a504    ; 04304: v_pk_mul_f32 v[46:47], v[4:5], v[82:83]
    dd 0xcc284030, 0x1a029906    ; 0430c: v_pk_mul_f32 v[48:49], v[6:7], v[76:77]
    dd 0xcc284032, 0x1a02a540    ; 04314: v_pk_mul_f32 v[50:51], v[64:65], v[82:83]
    dd 0xcc284034, 0x1a029920    ; 0431c: v_pk_mul_f32 v[52:53], v[32:33], v[76:77]
    dd 0xcc284038, 0x1a02ad04    ; 04324: v_pk_mul_f32 v[56:57], v[4:5], v[86:87]
    dd 0xcc28403c, 0x1a02a906    ; 0432c: v_pk_mul_f32 v[60:61], v[6:7], v[84:85]
    dd 0xcc28403e, 0x1a02ad40    ; 04334: v_pk_mul_f32 v[62:63], v[64:65], v[86:87]
    dd 0xcc28406c, 0x1a02a920    ; 0433c: v_pk_mul_f32 v[108:109], v[32:33], v[84:85]
    dd 0xcc28406e, 0x1a02b504    ; 04344: v_pk_mul_f32 v[110:111], v[4:5], v[90:91]
    dd 0xcc284070, 0x1a02b106    ; 0434c: v_pk_mul_f32 v[112:113], v[6:7], v[88:89]
    dd 0xcc284072, 0x1a02b540    ; 04354: v_pk_mul_f32 v[114:115], v[64:65], v[90:91]
    dd 0xcc284074, 0x1a02b120    ; 0435c: v_pk_mul_f32 v[116:117], v[32:33], v[88:89]
    dd 0xcc284076, 0x1a02bd04    ; 04364: v_pk_mul_f32 v[118:119], v[4:5], v[94:95]
    dd 0xcc284078, 0x1a02b906    ; 0436c: v_pk_mul_f32 v[120:121], v[6:7], v[92:93]
    dd 0xcc28407a, 0x1a02bd40    ; 04374: v_pk_mul_f32 v[122:123], v[64:65], v[94:95]
    dd 0xcc28407c, 0x1a02b920    ; 0437c: v_pk_mul_f32 v[124:125], v[32:33], v[92:93]
    dd 0xcc28407e, 0x1a02c504    ; 04384: v_pk_mul_f32 v[126:127], v[4:5], v[98:99]
    dd 0xcc284080, 0x1a02c106    ; 0438c: v_pk_mul_f32 v[128:129], v[6:7], v[96:97]
    dd 0xcc284082, 0x1a02c540    ; 04394: v_pk_mul_f32 v[130:131], v[64:65], v[98:99]
    dd 0xcc284084, 0x1a02c120    ; 0439c: v_pk_mul_f32 v[132:133], v[32:33], v[96:97]
    dd 0xcc284086, 0x1a02d504    ; 043a4: v_pk_mul_f32 v[134:135], v[4:5], v[106:107]
    dd 0xcc284088, 0x1a02d106    ; 043ac: v_pk_mul_f32 v[136:137], v[6:7], v[104:105]
    dd 0xcc284040, 0x1a02d540    ; 043b4: v_pk_mul_f32 v[64:65], v[64:65], v[106:107]
    dd 0xcc284020, 0x1a02d120    ; 043bc: v_pk_mul_f32 v[32:33], v[32:33], v[104:105]
    dd 0x06083f1e    ; 043c4: v_add_f32_e32 v4, v30, v31
    dd 0xc9084f26, 0x05065328    ; 043c8: v_dual_add_f32 v5, v38, v39 :: v_dual_add_f32 v6, v40, v41
    dd 0x060e5b2c    ; 043d0: v_add_f32_e32 v7, v44, v45
    dd 0x063c6330    ; 043d4: v_add_f32_e32 v30, v48, v49
    dd 0xbf870193    ; 043d8: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xc9083504, 0x04044905    ; 043dc: v_dual_add_f32 v4, v4, v26 :: v_dual_add_f32 v5, v5, v36
    dd 0xc9083906, 0x06065507    ; 043e4: v_dual_add_f32 v6, v6, v28 :: v_dual_add_f32 v7, v7, v42
    dd 0xbf870192    ; 043ec: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf10411e, 0x002e0104, 0x04001b1a    ; 043f0: v_dual_add_f32 v26, v30, v46 :: v_dual_add_f32 v4, v4, v27
    dd 0x060a4b05    ; 043fc: v_add_f32_e32 v5, v5, v37
    dd 0xbf870193    ; 04400: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xc9083b06, 0x06065707    ; 04404: v_dual_add_f32 v6, v6, v29 :: v_dual_add_f32 v7, v7, v43
    dd 0x06345f1a    ; 0440c: v_add_f32_e32 v26, v26, v47
    dd 0xbf870194    ; 04410: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x0608cf04    ; 04414: v_add_f32_e32 v4, v4, v103
    dd 0xc9091705, 0x05071506    ; 04418: v_dual_add_f32 v5, v5, v139 :: v_dual_add_f32 v6, v6, v138
    dd 0xbf870233    ; 04420: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(VALU_DEP_4)
    dd 0xcf104107, 0x008c011a, 0x1b009107    ; 04424: v_dual_add_f32 v7, v7, v140 :: v_dual_add_f32 v27, v26, v145
    dd 0x06386b34    ; 04430: v_add_f32_e32 v28, v52, v53
    dd 0x063a7b3c    ; 04434: v_add_f32_e32 v29, v60, v61
    dd 0xd76d0004, 0x02020d04    ; 04438: v_cvt_pk_bf16_f32 v4, v4, v6
    dd 0xbf870224    ; 04440: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0xd76d001a, 0x02020f05    ; 04444: v_cvt_pk_bf16_f32 v26, v5, v7
    dd 0x060adb6c    ; 0444c: v_add_f32_e32 v5, v108, v109
    dd 0xc908651c, 0x0606711d    ; 04450: v_dual_add_f32 v6, v28, v50 :: v_dual_add_f32 v7, v29, v56
    dd 0xbf870214    ; 04458: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x365008ff, 0xffff0000    ; 0445c: v_and_b32_e32 v40, 0xffff0000, v4
    dd 0x365234ff, 0xffff0000    ; 04464: v_and_b32_e32 v41, 0xffff0000, v26
    dd 0xcf451090, 0x001a0090, 0x26000427    ; 0446c: v_dual_lshlrev_b32 v39, 16, v26 :: v_dual_lshlrev_b32 v38, 16, v4
    dd 0xbf870194    ; 04478: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xc9086706, 0x1e1e7307    ; 0447c: v_dual_add_f32 v30, v6, v51 :: v_dual_add_f32 v31, v7, v57
    dd 0xcc284006, 0x1a025116    ; 04484: v_pk_mul_f32 v[6:7], v[22:23], v[40:41]
    dd 0x060a7d05    ; 0448c: v_add_f32_e32 v5, v5, v62
    dd 0xbf870214    ; 04490: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xcc28401c, 0x1a024d16    ; 04494: v_pk_mul_f32 v[28:29], v[22:23], v[38:39]
    dd 0xc909271e, 0x1e1f251f    ; 0449c: v_dual_add_f32 v30, v30, v147 :: v_dual_add_f32 v31, v31, v146
    dd 0xbf870194    ; 044a4: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x06ce0f06    ; 044a8: v_add_f32_e32 v103, v6, v7
    dd 0xcf104105, 0x003f011c, 0x8a001d06    ; 044ac: v_dual_add_f32 v6, v5, v63 :: v_dual_add_f32 v138, v28, v29
    dd 0x060ee370    ; 044b8: v_add_f32_e32 v7, v112, v113
    dd 0xbf870194    ; 044bc: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd76d0005, 0x02023f1b    ; 044c0: v_cvt_pk_bf16_f32 v5, v27, v31
    dd 0xcf104174, 0x00750106, 0x0600941c    ; 044c8: v_dual_add_f32 v28, v116, v117 :: v_dual_add_f32 v6, v6, v148
    dd 0xbf870003    ; 044d4: s_delay_alu instid0(VALU_DEP_3)
    dd 0xcf104178, 0x00790107, 0x07006e1d    ; 044d8: v_dual_add_f32 v29, v120, v121 :: v_dual_add_f32 v7, v7, v110
    dd 0xbe8200ff, 0xffff0000    ; 044e4: s_mov_b32 s2, 0xffff0000
    dd 0xbf870483    ; 044ec: s_delay_alu instid0(VALU_DEP_3) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x00050002, 0x2c40052a    ; 044f0: v_dual_lshlrev_b32 v42, 16, v5 :: v_dual_bitop2_b32 v44, s2, v5 bitop3:0x40
    dd 0xbf870193    ; 044fc: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd76d001b, 0x02020d1e    ; 04500: v_cvt_pk_bf16_f32 v27, v30, v6
    dd 0xc908e51c, 0x0606df07    ; 04508: v_dual_add_f32 v6, v28, v114 :: v_dual_add_f32 v7, v7, v111
    dd 0xcf10411d, 0x0076017c, 0x1e007d1c    ; 04510: v_dual_add_f32 v28, v29, v118 :: v_dual_add_f32 v30, v124, v125
    dd 0xbe8200ff, 0xffff0000    ; 0451c: s_mov_b32 s2, 0xffff0000
    dd 0xbf870483    ; 04524: s_delay_alu instid0(VALU_DEP_3) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x001b0002, 0x2d401b2b    ; 04528: v_dual_lshlrev_b32 v43, 16, v27 :: v_dual_bitop2_b32 v45, s2, v27 bitop3:0x40
    dd 0xbf870193    ; 04534: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xc9093307, 0x1f24e706    ; 04538: v_dual_add_f32 v31, v7, v153 :: v_dual_add_f32 v36, v6, v115
    dd 0x064aef1c    ; 04540: v_add_f32_e32 v37, v28, v119
    dd 0xbf870213    ; 04544: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xcc284006, 0x1a025916    ; 04548: v_pk_mul_f32 v[6:7], v[22:23], v[44:45]
    dd 0xcc28401c, 0x1a025516    ; 04550: v_pk_mul_f32 v[28:29], v[22:23], v[42:43]
    dd 0xbf870194    ; 04558: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf10411e, 0x007a0124, 0x24009b1e    ; 0455c: v_dual_add_f32 v30, v30, v122 :: v_dual_add_f32 v36, v36, v155
    dd 0xcf104125, 0x009a0106, 0x8b000725    ; 04568: v_dual_add_f32 v37, v37, v154 :: v_dual_add_f32 v139, v6, v7
    dd 0xbf8701a2    ; 04574: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xc9083b1c, 0x8c06f71e    ; 04578: v_dual_add_f32 v140, v28, v29 :: v_dual_add_f32 v7, v30, v123
    dd 0x06390380    ; 04580: v_add_f32_e32 v28, v128, v129
    dd 0xd76d0006, 0x02024b1f    ; 04584: v_cvt_pk_bf16_f32 v6, v31, v37
    dd 0x063b0b84    ; 0458c: v_add_f32_e32 v29, v132, v133
    dd 0xbf870214    ; 04590: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xc9091388, 0x1e073907    ; 04594: v_dual_add_f32 v30, v136, v137 :: v_dual_add_f32 v7, v7, v156
    dd 0x063efd1c    ; 0459c: v_add_f32_e32 v31, v28, v126
    dd 0xbe8200ff, 0xffff0000    ; 045a0: s_mov_b32 s2, 0xffff0000
    dd 0xbf8701c9    ; 045a8: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_3) | instid1(VALU_DEP_3)
    dd 0xcf452090, 0x00060002, 0x3040062e    ; 045ac: v_dual_lshlrev_b32 v46, 16, v6 :: v_dual_bitop2_b32 v48, s2, v6 bitop3:0x40
    dd 0x063b051d    ; 045b8: v_add_f32_e32 v29, v29, v130
    dd 0xd76d001c, 0x02020f24    ; 045bc: v_cvt_pk_bf16_f32 v28, v36, v7
    dd 0xc908ff1f, 0x071f0d1e    ; 045c4: v_dual_add_f32 v7, v31, v127 :: v_dual_add_f32 v30, v30, v134
    dd 0xc9084320, 0x241d071d    ; 045cc: v_dual_add_f32 v36, v32, v33 :: v_dual_add_f32 v29, v29, v131
    dd 0xbe8200ff, 0xffff0000    ; 045d4: s_mov_b32 s2, 0xffff0000
    dd 0xbf870483    ; 045dc: s_delay_alu instid0(VALU_DEP_3) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x001c0002, 0x31401c2f    ; 045e0: v_dual_lshlrev_b32 v47, 16, v28 :: v_dual_bitop2_b32 v49, s2, v28 bitop3:0x40
    dd 0xbf870193    ; 045ec: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf104107, 0x00a1011e, 0x25008707    ; 045f0: v_dual_add_f32 v7, v7, v161 :: v_dual_add_f32 v37, v30, v135
    dd 0x063b471d    ; 045fc: v_add_f32_e32 v29, v29, v163
    dd 0xbf870213    ; 04600: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xcc28401e, 0x1a026116    ; 04604: v_pk_mul_f32 v[30:31], v[22:23], v[48:49]
    dd 0xcc284020, 0x1a025d16    ; 0460c: v_pk_mul_f32 v[32:33], v[22:23], v[46:47]
    dd 0xbf8701a4    ; 04614: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xcf104124, 0x00400125, 0x3200a224    ; 04618: v_dual_add_f32 v36, v36, v64 :: v_dual_add_f32 v50, v37, v162
    dd 0x7e4a0342    ; 04624: v_mov_b32_e32 v37, v66
    dd 0xc9083f1e, 0x7e7e4320    ; 04628: v_dual_add_f32 v126, v30, v31 :: v_dual_add_f32 v127, v32, v33
    dd 0xbf870213    ; 04630: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x06408324    ; 04634: v_add_f32_e32 v32, v36, v65
    dd 0xd76d0007, 0x02026507    ; 04638: v_cvt_pk_bf16_f32 v7, v7, v50
    dd 0xca10013a, 0x241e0122    ; 04640: v_dual_mov_b32 v36, v58 :: v_dual_mov_b32 v31, v34
    dd 0xbf870193    ; 04648: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf204136, 0x00000120, 0x2200a41e    ; 0464c: v_dual_mov_b32 v30, v54 :: v_dual_add_f32 v34, v32, v164
    dd 0x36640eff, 0xffff0000    ; 04658: v_and_b32_e32 v50, 0xffff0000, v7
    dd 0xbf870223    ; 04660: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0xcc284020, 0x1a028d24    ; 04664: v_pk_mul_f32 v[32:33], v[36:37], v[70:71]
    dd 0xcc284034, 0x1a029524    ; 0466c: v_pk_mul_f32 v[52:53], v[36:37], v[74:75]
    dd 0xcc284038, 0x1a02891e    ; 04674: v_pk_mul_f32 v[56:57], v[30:31], v[68:69]
    dd 0xcc28403c, 0x1a02911e    ; 0467c: v_pk_mul_f32 v[60:61], v[30:31], v[72:73]
    dd 0xcc28403e, 0x1a02a524    ; 04684: v_pk_mul_f32 v[62:63], v[36:37], v[82:83]
    dd 0xcc284040, 0x1a02991e    ; 0468c: v_pk_mul_f32 v[64:65], v[30:31], v[76:77]
    dd 0xcc28406c, 0x1a02ad24    ; 04694: v_pk_mul_f32 v[108:109], v[36:37], v[86:87]
    dd 0xcc28406e, 0x1a02a91e    ; 0469c: v_pk_mul_f32 v[110:111], v[30:31], v[84:85]
    dd 0xcc284070, 0x1a02b524    ; 046a4: v_pk_mul_f32 v[112:113], v[36:37], v[90:91]
    dd 0xcc284072, 0x1a02b11e    ; 046ac: v_pk_mul_f32 v[114:115], v[30:31], v[88:89]
    dd 0xcc284074, 0x1a02bd24    ; 046b4: v_pk_mul_f32 v[116:117], v[36:37], v[94:95]
    dd 0xcc284076, 0x1a02b91e    ; 046bc: v_pk_mul_f32 v[118:119], v[30:31], v[92:93]
    dd 0xcc284078, 0x1a02c524    ; 046c4: v_pk_mul_f32 v[120:121], v[36:37], v[98:99]
    dd 0xcc28407a, 0x1a02c11e    ; 046cc: v_pk_mul_f32 v[122:123], v[30:31], v[96:97]
    dd 0xcc284024, 0x1a02d524    ; 046d4: v_pk_mul_f32 v[36:37], v[36:37], v[106:107]
    dd 0xcc28407c, 0x1a02d11e    ; 046dc: v_pk_mul_f32 v[124:125], v[30:31], v[104:105]
    dd 0x063c7338    ; 046e4: v_add_f32_e32 v30, v56, v57
    dd 0x063e7b3c    ; 046e8: v_add_f32_e32 v31, v60, v61
    dd 0xc9088340, 0x3336df6e    ; 046ec: v_dual_add_f32 v51, v64, v65 :: v_dual_add_f32 v54, v110, v111
    dd 0x0670e772    ; 046f4: v_add_f32_e32 v56, v114, v115
    dd 0xbf870214    ; 046f8: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x063c411e    ; 046fc: v_add_f32_e32 v30, v30, v32
    dd 0x063e691f    ; 04700: v_add_f32_e32 v31, v31, v52
    dd 0xbf870194    ; 04704: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xc9087d33, 0x2032d936    ; 04708: v_dual_add_f32 v32, v51, v62 :: v_dual_add_f32 v51, v54, v108
    dd 0xcf104138, 0x0070011e, 0x1e002134    ; 04710: v_dual_add_f32 v52, v56, v112 :: v_dual_add_f32 v30, v30, v33
    dd 0xbf870192    ; 0471c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xc9086b1f, 0x1f207f20    ; 04720: v_dual_add_f32 v31, v31, v53 :: v_dual_add_f32 v32, v32, v63
    dd 0x0642db33    ; 04728: v_add_f32_e32 v33, v51, v109
    dd 0xbf870193    ; 0472c: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x0666e334    ; 04730: v_add_f32_e32 v51, v52, v113
    dd 0xc9091b1e, 0x1e1f1d1f    ; 04734: v_dual_add_f32 v30, v30, v141 :: v_dual_add_f32 v31, v31, v142
    dd 0xbf870193    ; 0473c: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xc9092b20, 0x20212d21    ; 04740: v_dual_add_f32 v32, v32, v149 :: v_dual_add_f32 v33, v33, v150
    dd 0xcf104133, 0x009d0176, 0x33007739    ; 04748: v_dual_add_f32 v57, v51, v157 :: v_dual_add_f32 v51, v118, v119
    dd 0xbf870223    ; 04754: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0xd76d001e, 0x02023f1e    ; 04758: v_cvt_pk_bf16_f32 v30, v30, v31
    dd 0x0668f77a    ; 04760: v_add_f32_e32 v52, v122, v123
    dd 0xd76d001f, 0x02024320    ; 04764: v_cvt_pk_bf16_f32 v31, v32, v33
    dd 0xd76d001d, 0x0202451d    ; 0476c: v_cvt_pk_bf16_f32 v29, v29, v34
    dd 0xbe8200ff, 0xffff0000    ; 04774: s_mov_b32 s2, 0xffff0000
    dd 0xbf8704a9    ; 0477c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf112133, 0x00740002, 0x3c401e20    ; 04780: v_dual_add_f32 v32, v51, v116 :: v_dual_bitop2_b32 v60, s2, v30 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 0478c: s_mov_b32 s2, 0xffff0000
    dd 0xcf452090, 0x001e0002, 0x38401f3a    ; 04794: v_dual_lshlrev_b32 v58, 16, v30 :: v_dual_bitop2_b32 v56, s2, v31 bitop3:0x40
    dd 0xbf870242    ; 047a0: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_3) | instid1(VALU_DEP_4)
    dd 0xcf444090, 0x001f0120, 0x20007536    ; 047a4: v_dual_lshlrev_b32 v54, 16, v31 :: v_dual_add_f32 v32, v32, v117
    dd 0x0642f134    ; 047b0: v_add_f32_e32 v33, v52, v120
    dd 0x0644fb7c    ; 047b4: v_add_f32_e32 v34, v124, v125
    dd 0x36663aff, 0xffff0000    ; 047b8: v_and_b32_e32 v51, 0xffff0000, v29
    dd 0xc9233d20, 0x20343a90    ; 047c0: v_dual_add_f32 v32, v32, v158 :: v_dual_lshlrev_b32 v53, 16, v29
    dd 0xbf870193    ; 047c8: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xc908f321, 0x21224922    ; 047cc: v_dual_add_f32 v33, v33, v121 :: v_dual_add_f32 v34, v34, v36
    dd 0xcc28403e, 0x1a026516    ; 047d4: v_pk_mul_f32 v[62:63], v[22:23], v[50:51]
    dd 0x30680e90    ; 047dc: v_lshlrev_b32_e32 v52, 16, v7
    dd 0xbf870214    ; 047e0: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd76d0020, 0x02024139    ; 047e4: v_cvt_pk_bf16_f32 v32, v57, v32
    dd 0x06434b21    ; 047ec: v_add_f32_e32 v33, v33, v165
    dd 0x06444b22    ; 047f0: v_add_f32_e32 v34, v34, v37
    dd 0x06d87f3e    ; 047f4: v_add_f32_e32 v108, v62, v63
    dd 0xcc284016, 0x1a026916    ; 047f8: v_pk_mul_f32 v[22:23], v[22:23], v[52:53]
    dd 0xbe8200ff, 0xffff0000    ; 04800: s_mov_b32 s2, 0xffff0000
    dd 0xbf8701a9    ; 04808: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xcf452090, 0x00200002, 0x4040203e    ; 0480c: v_dual_lshlrev_b32 v62, 16, v32 :: v_dual_bitop2_b32 v64, s2, v32 bitop3:0x40
    dd 0xcf108122, 0x00a6013b, 0x42000024    ; 04818: v_dual_add_f32 v36, v34, v166 :: v_dual_mov_b32 v66, v59
    dd 0xc9102f16, 0x6d220137    ; 04824: v_dual_add_f32 v109, v22, v23 :: v_dual_mov_b32 v34, v55
    dd 0xbf870192    ; 0482c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd76d0021, 0x02024921    ; 04830: v_cvt_pk_bf16_f32 v33, v33, v36
    dd 0xcc284016, 0x1a028d42    ; 04838: v_pk_mul_f32 v[22:23], v[66:67], v[70:71]
    dd 0xcc284024, 0x1a029542    ; 04840: v_pk_mul_f32 v[36:37], v[66:67], v[74:75]
    dd 0xbf870004    ; 04848: s_delay_alu instid0(VALU_DEP_4)
    dd 0xcc284044, 0x1a028922    ; 0484c: v_pk_mul_f32 v[68:69], v[34:35], v[68:69]
    dd 0xcc284046, 0x1a029122    ; 04854: v_pk_mul_f32 v[70:71], v[34:35], v[72:73]
    dd 0xcc284048, 0x1a02a542    ; 0485c: v_pk_mul_f32 v[72:73], v[66:67], v[82:83]
    dd 0xcc28404a, 0x1a029922    ; 04864: v_pk_mul_f32 v[74:75], v[34:35], v[76:77]
    dd 0xcc28404c, 0x1a02ad42    ; 0486c: v_pk_mul_f32 v[76:77], v[66:67], v[86:87]
    dd 0xcc284052, 0x1a02a922    ; 04874: v_pk_mul_f32 v[82:83], v[34:35], v[84:85]
    dd 0xcc284054, 0x1a02b542    ; 0487c: v_pk_mul_f32 v[84:85], v[66:67], v[90:91]
    dd 0xcc284056, 0x1a02b122    ; 04884: v_pk_mul_f32 v[86:87], v[34:35], v[88:89]
    dd 0xcc284058, 0x1a02bd42    ; 0488c: v_pk_mul_f32 v[88:89], v[66:67], v[94:95]
    dd 0xcc28405a, 0x1a02b922    ; 04894: v_pk_mul_f32 v[90:91], v[34:35], v[92:93]
    dd 0xcc28405c, 0x1a02c542    ; 0489c: v_pk_mul_f32 v[92:93], v[66:67], v[98:99]
    dd 0xcc28405e, 0x1a02c122    ; 048a4: v_pk_mul_f32 v[94:95], v[34:35], v[96:97]
    dd 0xcc284042, 0x1a02d542    ; 048ac: v_pk_mul_f32 v[66:67], v[66:67], v[106:107]
    dd 0xcc284022, 0x1a02d122    ; 048b4: v_pk_mul_f32 v[34:35], v[34:35], v[104:105]
    dd 0xcf104144, 0x00450146, 0x39004737    ; 048bc: v_dual_add_f32 v55, v68, v69 :: v_dual_add_f32 v57, v70, v71
    dd 0x0676974a    ; 048c8: v_add_f32_e32 v59, v74, v75
    dd 0x067aa752    ; 048cc: v_add_f32_e32 v61, v82, v83
    dd 0x067eaf56    ; 048d0: v_add_f32_e32 v63, v86, v87
    dd 0x0682b75a    ; 048d4: v_add_f32_e32 v65, v90, v91
    dd 0x0688bf5e    ; 048d8: v_add_f32_e32 v68, v94, v95
    dd 0xcf104122, 0x00230137, 0x16001622    ; 048dc: v_dual_add_f32 v34, v34, v35 :: v_dual_add_f32 v22, v55, v22
    dd 0x06464939    ; 048e8: v_add_f32_e32 v35, v57, v36
    dd 0x0648913b    ; 048ec: v_add_f32_e32 v36, v59, v72
    dd 0x066e993d    ; 048f0: v_add_f32_e32 v55, v61, v76
    dd 0x0672a93f    ; 048f4: v_add_f32_e32 v57, v63, v84
    dd 0x0676b141    ; 048f8: v_add_f32_e32 v59, v65, v88
    dd 0xc908b944, 0x3d228522    ; 048fc: v_dual_add_f32 v61, v68, v92 :: v_dual_add_f32 v34, v34, v66
    dd 0xc9082f16, 0x16164b23    ; 04904: v_dual_add_f32 v22, v22, v23 :: v_dual_add_f32 v23, v35, v37
    dd 0x06469324    ; 0490c: v_add_f32_e32 v35, v36, v73
    dd 0x06489b37    ; 04910: v_add_f32_e32 v36, v55, v77
    dd 0x064aab39    ; 04914: v_add_f32_e32 v37, v57, v85
    dd 0x066eb33b    ; 04918: v_add_f32_e32 v55, v59, v89
    dd 0xc908bb3d, 0x39228722    ; 0491c: v_dual_add_f32 v57, v61, v93 :: v_dual_add_f32 v34, v34, v67
    dd 0xc9091f16, 0x16172117    ; 04924: v_dual_add_f32 v22, v22, v143 :: v_dual_add_f32 v23, v23, v144
    dd 0xc9092f23, 0x23253124    ; 0492c: v_dual_add_f32 v35, v35, v151 :: v_dual_add_f32 v36, v36, v152
    dd 0xbf870214    ; 04934: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xcf104125, 0x009f0137, 0x3700a025    ; 04938: v_dual_add_f32 v37, v37, v159 :: v_dual_add_f32 v55, v55, v160
    dd 0xcf104139, 0x00a70122, 0x3b00a839    ; 04944: v_dual_add_f32 v57, v57, v167 :: v_dual_add_f32 v59, v34, v168
    dd 0xbf870214    ; 04950: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd76d0022, 0x02022f16    ; 04954: v_cvt_pk_bf16_f32 v34, v22, v23
    dd 0xd76d0023, 0x02024923    ; 0495c: v_cvt_pk_bf16_f32 v35, v35, v36
    dd 0xbf8704c4    ; 04964: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_3) | instid1(SALU_CYCLE_1)
    dd 0xd76d0024, 0x02026f25    ; 04968: v_cvt_pk_bf16_f32 v36, v37, v55
    dd 0x368442ff, 0xffff0000    ; 04970: v_and_b32_e32 v66, 0xffff0000, v33
    dd 0xd76d0025, 0x02027739    ; 04978: v_cvt_pk_bf16_f32 v37, v57, v59
    dd 0xbe8200ff, 0xffff0000    ; 04980: s_mov_b32 s2, 0xffff0000
    dd 0xcf452090, 0x00220002, 0x3d40223b    ; 04988: v_dual_lshlrev_b32 v59, 16, v34 :: v_dual_bitop2_b32 v61, s2, v34 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 04994: s_mov_b32 s2, 0xffff0000
    dd 0xbf8704a9    ; 0499c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x00230002, 0x39402337    ; 049a0: v_dual_lshlrev_b32 v55, 16, v35 :: v_dual_bitop2_b32 v57, s2, v35 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 049ac: s_mov_b32 s2, 0xffff0000
    dd 0xcf452090, 0x00240002, 0x4140243f    ; 049b4: v_dual_lshlrev_b32 v63, 16, v36 :: v_dual_bitop2_b32 v65, s2, v36 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 049c0: s_mov_b32 s2, 0xffff0000
    dd 0xbf870009    ; 049c8: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf452090, 0x00250002, 0x43402545    ; 049cc: v_dual_lshlrev_b32 v69, 16, v37 :: v_dual_bitop2_b32 v67, s2, v37 bitop3:0x40
    dd 0x30884290    ; 049d8: v_lshlrev_b32_e32 v68, 16, v33
    dd 0xcc284016, 0x1a027918    ; 049dc: v_pk_mul_f32 v[22:23], v[24:25], v[60:61]
    dd 0xcc284046, 0x1a027518    ; 049e4: v_pk_mul_f32 v[70:71], v[24:25], v[58:59]
    dd 0xcc284048, 0x1a027118    ; 049ec: v_pk_mul_f32 v[72:73], v[24:25], v[56:57]
    dd 0xcc28404a, 0x1a026d18    ; 049f4: v_pk_mul_f32 v[74:75], v[24:25], v[54:55]
    dd 0xcc28404c, 0x1a028118    ; 049fc: v_pk_mul_f32 v[76:77], v[24:25], v[64:65]
    dd 0xcc284052, 0x1a027d18    ; 04a04: v_pk_mul_f32 v[82:83], v[24:25], v[62:63]
    dd 0xcc284054, 0x1a028518    ; 04a0c: v_pk_mul_f32 v[84:85], v[24:25], v[66:67]
    dd 0xcc284018, 0x1a028918    ; 04a14: v_pk_mul_f32 v[24:25], v[24:25], v[68:69]
    dd 0x062c2d67    ; 04a1c: v_add_f32_e32 v22, v103, v22
    dd 0xcf10418a, 0x0046018b, 0x48004846    ; 04a20: v_dual_add_f32 v70, v138, v70 :: v_dual_add_f32 v72, v139, v72
    dd 0xcf10418c, 0x004a017e, 0x4c004c4a    ; 04a2c: v_dual_add_f32 v74, v140, v74 :: v_dual_add_f32 v76, v126, v76
    dd 0xcf10417f, 0x0052016c, 0x54005452    ; 04a38: v_dual_add_f32 v82, v127, v82 :: v_dual_add_f32 v84, v108, v84
    dd 0xbf870214    ; 04a44: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xcf10416d, 0x00180116, 0x16001718    ; 04a48: v_dual_add_f32 v24, v109, v24 :: v_dual_add_f32 v22, v22, v23
    dd 0xc9088f46, 0x17469348    ; 04a54: v_dual_add_f32 v23, v70, v71 :: v_dual_add_f32 v70, v72, v73
    dd 0xbf870214    ; 04a5c: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xc908974a, 0x47489b4c    ; 04a60: v_dual_add_f32 v71, v74, v75 :: v_dual_add_f32 v72, v76, v77
    dd 0xc908a752, 0x494aab54    ; 04a68: v_dual_add_f32 v73, v82, v83 :: v_dual_add_f32 v74, v84, v85
    dd 0xbf870214    ; 04a70: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x06323318    ; 04a74: v_add_f32_e32 v25, v24, v25
    dd 0xd76d0016, 0x02022d17    ; 04a78: v_cvt_pk_bf16_f32 v22, v23, v22
    dd 0xbf870214    ; 04a80: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd76d0017, 0x02028d47    ; 04a84: v_cvt_pk_bf16_f32 v23, v71, v70
    dd 0xd76d0018, 0x02029149    ; 04a8c: v_cvt_pk_bf16_f32 v24, v73, v72
    dd 0xbf870004    ; 04a94: s_delay_alu instid0(VALU_DEP_4)
    dd 0xd76d0019, 0x02029519    ; 04a98: v_cvt_pk_bf16_f32 v25, v25, v74
    dd 0xbfa30016    ; 04aa0: s_cbranch_vccz 22
    dd 0xa984401a    ; 04aa4: s_add_nc_u64 s[4:5], s[26:27], s[64:65]
    dd 0xa9880616    ; 04aa8: s_add_nc_u64 s[8:9], s[22:23], s[6:7]
    dd 0x508c9c04    ; 04aac: v_add_nc_u64_e32 v[70:71], s[4:5], v[78:79]
    dd 0x50909c08    ; 04ab0: v_add_nc_u64_e32 v[72:73], s[8:9], v[78:79]
    dd 0xbf881f9f    ; 04ab4: s_wait_alu depctr_va_vdst(1)
    dd 0xbf850003    ; 04ab8: s_clause 0x3
    dd 0xee07407c, 0x02000000, 0x00000046    ; 04abc: global_store_b128 v[70:71], v[4:7], off
    dd 0xee07407c, 0x0d000000, 0x00280046    ; 04ac8: global_store_b128 v[70:71], v[26:29], off offset:10240
    dd 0xee07407c, 0x0f000000, 0x00500046    ; 04ad4: global_store_b128 v[70:71], v[30:33], off offset:20480
    dd 0xee07407c, 0x11000000, 0x00780046    ; 04ae0: global_store_b128 v[70:71], v[34:37], off offset:30720
    dd 0xbf880f9f    ; 04aec: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x0b000000, 0x00000048    ; 04af0: global_store_b128 v[72:73], v[22:25], off
    dd 0xbfc50001    ; 04afc: s_wait_xcnt 0x1
    dd 0xbf88ff83    ; 04b00: s_wait_alu depctr_vm_vsrc(0)
    dd 0xc8c65128, 0x09465329    ; 04b04: v_dual_mul_f32 v9, v40, v40 :: v_dual_mul_f32 v70, v41, v41
    dd 0xc8c6793c, 0x3c3c7b3d    ; 04b0c: v_dual_mul_f32 v60, v60, v60 :: v_dual_mul_f32 v61, v61, v61
    dd 0xbfc50000    ; 04b14: s_wait_xcnt 0x0
    dd 0xc8c64d26, 0x47484f27    ; 04b18: v_dual_mul_f32 v71, v38, v38 :: v_dual_mul_f32 v72, v39, v39
    dd 0xc8c6753a, 0x3a3a773b    ; 04b20: v_dual_mul_f32 v58, v58, v58 :: v_dual_mul_f32 v59, v59, v59
    dd 0xc8c6592c, 0x494a5b2d    ; 04b28: v_dual_mul_f32 v73, v44, v44 :: v_dual_mul_f32 v74, v45, v45
    dd 0xc8c67138, 0x38387339    ; 04b30: v_dual_mul_f32 v56, v56, v56 :: v_dual_mul_f32 v57, v57, v57
    dd 0xc8c6552a, 0x4b4c572b    ; 04b38: v_dual_mul_f32 v75, v42, v42 :: v_dual_mul_f32 v76, v43, v43
    dd 0xc8c66d36, 0x36366f37    ; 04b40: v_dual_mul_f32 v54, v54, v54 :: v_dual_mul_f32 v55, v55, v55
    dd 0xc8c66130, 0x30306331    ; 04b48: v_dual_mul_f32 v48, v48, v48 :: v_dual_mul_f32 v49, v49, v49
    dd 0xc8c68140, 0x40408341    ; 04b50: v_dual_mul_f32 v64, v64, v64 :: v_dual_mul_f32 v65, v65, v65
    dd 0xc8c65d2e, 0x2e2e5f2f    ; 04b58: v_dual_mul_f32 v46, v46, v46 :: v_dual_mul_f32 v47, v47, v47
    dd 0xc8c67d3e, 0x3e3e7f3f    ; 04b60: v_dual_mul_f32 v62, v62, v62 :: v_dual_mul_f32 v63, v63, v63
    dd 0xcf451090, 0x00180090, 0x26001627    ; 04b68: v_dual_lshlrev_b32 v39, 16, v24 :: v_dual_lshlrev_b32 v38, 16, v22
    dd 0x365230ff, 0xffff0000    ; 04b74: v_and_b32_e32 v41, 0xffff0000, v24
    dd 0x36502cff, 0xffff0000    ; 04b7c: v_and_b32_e32 v40, 0xffff0000, v22
    dd 0xc8c66532, 0x32326733    ; 04b84: v_dual_mul_f32 v50, v50, v50 :: v_dual_mul_f32 v51, v51, v51
    dd 0xc8c68542, 0x42428743    ; 04b8c: v_dual_mul_f32 v66, v66, v66 :: v_dual_mul_f32 v67, v67, v67
    dd 0xc8c66934, 0x34346b35    ; 04b94: v_dual_mul_f32 v52, v52, v52 :: v_dual_mul_f32 v53, v53, v53
    dd 0xc8c68944, 0x44448b45    ; 04b9c: v_dual_mul_f32 v68, v68, v68 :: v_dual_mul_f32 v69, v69, v69
    dd 0xcf451090, 0x00190090, 0x2a00172b    ; 04ba4: v_dual_lshlrev_b32 v43, 16, v25 :: v_dual_lshlrev_b32 v42, 16, v23
    dd 0x365a32ff, 0xffff0000    ; 04bb0: v_and_b32_e32 v45, 0xffff0000, v25
    dd 0x36582eff, 0xffff0000    ; 04bb8: v_and_b32_e32 v44, 0xffff0000, v23
    dd 0x06128f09    ; 04bc0: v_add_f32_e32 v9, v9, v71
    dd 0xc9089749, 0x472e5d30    ; 04bc4: v_dual_add_f32 v71, v73, v75 :: v_dual_add_f32 v46, v48, v46
    dd 0xcc284026, 0x1a024d26    ; 04bcc: v_pk_mul_f32 v[38:39], v[38:39], v[38:39]
    dd 0xcc284028, 0x1a025128    ; 04bd4: v_pk_mul_f32 v[40:41], v[40:41], v[40:41]
    dd 0x06606932    ; 04bdc: v_add_f32_e32 v48, v50, v52
    dd 0xcc28402a, 0x1a02552a    ; 04be0: v_pk_mul_f32 v[42:43], v[42:43], v[42:43]
    dd 0xcc28402c, 0x1a02592c    ; 04be8: v_pk_mul_f32 v[44:45], v[44:45], v[44:45]
    dd 0x06129109    ; 04bf0: v_add_f32_e32 v9, v9, v72
    dd 0xcf104147, 0x004c012e, 0x2e002f32    ; 04bf4: v_dual_add_f32 v50, v71, v76 :: v_dual_add_f32 v46, v46, v47
    dd 0xcc294026, 0x1a025126    ; 04c00: v_pk_add_f32 v[38:39], v[38:39], v[40:41]
    dd 0x065e6b30    ; 04c08: v_add_f32_e32 v47, v48, v53
    dd 0xcc294028, 0x1a02592a    ; 04c0c: v_pk_add_f32 v[40:41], v[42:43], v[44:45]
    dd 0x06121346    ; 04c14: v_add_f32_e32 v9, v70, v9
    dd 0x0654654a    ; 04c18: v_add_f32_e32 v42, v74, v50
    dd 0xbf870194    ; 04c1c: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xc9085d31, 0x2b2c5f33    ; 04c20: v_dual_add_f32 v43, v49, v46 :: v_dual_add_f32 v44, v51, v47
    dd 0xcf204126, 0x00000109, 0x09003a2d    ; 04c28: v_dual_mov_b32 v45, v38 :: v_dual_add_f32 v9, v9, v58
    dd 0xbf870193    ; 04c34: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x06546d2a    ; 04c38: v_add_f32_e32 v42, v42, v54
    dd 0xc9087d2b, 0x2b2c892c    ; 04c3c: v_dual_add_f32 v43, v43, v62 :: v_dual_add_f32 v44, v44, v68
    dd 0xbf870213    ; 04c44: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x7e5a02e9, 0x0000002d    ; 04c48: v_mov_b32_dpp v45, v45 dpp8:[0,0,0,0,0,0,0,0]
    dd 0x0612133c    ; 04c50: v_add_f32_e32 v9, v60, v9
    dd 0xbf870214    ; 04c54: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x06545538    ; 04c58: v_add_f32_e32 v42, v56, v42
    dd 0xc9085740, 0x2b2c5942    ; 04c5c: v_dual_add_f32 v43, v64, v43 :: v_dual_add_f32 v44, v66, v44
    dd 0xbf870193    ; 04c64: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf104080, 0x002d0109, 0x09003b2d    ; 04c68: v_dual_add_f32 v45, 0, v45 :: v_dual_add_f32 v9, v9, v59
    dd 0x06546f2a    ; 04c74: v_add_f32_e32 v42, v42, v55
    dd 0xbf870193    ; 04c78: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xc9087f2b, 0x2b2c8b2c    ; 04c7c: v_dual_add_f32 v43, v43, v63 :: v_dual_add_f32 v44, v44, v69
    dd 0xca080127, 0x2e2e133d    ; 04c84: v_dual_mov_b32 v46, v39 :: v_dual_add_f32 v47, v61, v9
    dd 0xbf870193    ; 04c8c: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x06545539    ; 04c90: v_add_f32_e32 v42, v57, v42
    dd 0xc9085741, 0x2b2c5943    ; 04c94: v_dual_add_f32 v43, v65, v43 :: v_dual_add_f32 v44, v67, v44
    dd 0xbf8701b3    ; 04c9c: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(VALU_DEP_3)
    dd 0x7e5c02e9, 0x0000002e    ; 04ca0: v_mov_b32_dpp v46, v46 dpp8:[0,0,0,0,0,0,0,0]
    dd 0xca100128, 0x09300129    ; 04ca8: v_dual_mov_b32 v9, v40 :: v_dual_mov_b32 v48, v41
    dd 0xca100126, 0x31320127    ; 04cb0: v_dual_mov_b32 v49, v38 :: v_dual_mov_b32 v50, v39
    dd 0x065a5d2d    ; 04cb8: v_add_f32_e32 v45, v45, v46
    dd 0xbf870213    ; 04cbc: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x7e1202e9, 0x00000009    ; 04cc0: v_mov_b32_dpp v9, v9 dpp8:[0,0,0,0,0,0,0,0]
    dd 0x7e6002e9, 0x00000030    ; 04cc8: v_mov_b32_dpp v48, v48 dpp8:[0,0,0,0,0,0,0,0]
    dd 0xbf870224    ; 04cd0: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0x7e6202e9, 0x24924931    ; 04cd4: v_mov_b32_dpp v49, v49 dpp8:[1,1,1,1,1,1,1,1]
    dd 0x7e6402e9, 0x24924932    ; 04cdc: v_mov_b32_dpp v50, v50 dpp8:[1,1,1,1,1,1,1,1]
    dd 0xca080128, 0x2e081280    ; 04ce4: v_dual_mov_b32 v46, v40 :: v_dual_add_f32 v9, 0, v9
    dd 0x7e660329    ; 04cec: v_mov_b32_e32 v51, v41
    dd 0xbf870194    ; 04cf0: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf10812d, 0x00310126, 0x3100002d    ; 04cf4: v_dual_add_f32 v45, v45, v49 :: v_dual_mov_b32 v49, v38
    dd 0x7e5c02e9, 0x2492492e    ; 04d00: v_mov_b32_dpp v46, v46 dpp8:[1,1,1,1,1,1,1,1]
    dd 0xbf870214    ; 04d08: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x06126109    ; 04d0c: v_add_f32_e32 v9, v9, v48
    dd 0x7e6602e9, 0x24924933    ; 04d10: v_mov_b32_dpp v51, v51 dpp8:[1,1,1,1,1,1,1,1]
    dd 0xbf870224    ; 04d18: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0x065a652d    ; 04d1c: v_add_f32_e32 v45, v45, v50
    dd 0x7e6202e9, 0x49249231    ; 04d20: v_mov_b32_dpp v49, v49 dpp8:[2,2,2,2,2,2,2,2]
    dd 0xca080127, 0x30085d09    ; 04d28: v_dual_mov_b32 v48, v39 :: v_dual_add_f32 v9, v9, v46
    dd 0xcf208128, 0x00000129, 0x3200002e    ; 04d30: v_dual_mov_b32 v46, v40 :: v_dual_mov_b32 v50, v41
    dd 0xbf870193    ; 04d3c: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x065a632d    ; 04d40: v_add_f32_e32 v45, v45, v49
    dd 0x7e6002e9, 0x49249230    ; 04d44: v_mov_b32_dpp v48, v48 dpp8:[2,2,2,2,2,2,2,2]
    dd 0xbf870214    ; 04d4c: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x06126709    ; 04d50: v_add_f32_e32 v9, v9, v51
    dd 0x7e5c02e9, 0x4924922e    ; 04d54: v_mov_b32_dpp v46, v46 dpp8:[2,2,2,2,2,2,2,2]
    dd 0x7e6402e9, 0x49249232    ; 04d5c: v_mov_b32_dpp v50, v50 dpp8:[2,2,2,2,2,2,2,2]
    dd 0xbf870194    ; 04d64: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf204126, 0x0000012d, 0x2d003031    ; 04d68: v_dual_mov_b32 v49, v38 :: v_dual_add_f32 v45, v45, v48
    dd 0xca080127, 0x30085d09    ; 04d74: v_dual_mov_b32 v48, v39 :: v_dual_add_f32 v9, v9, v46
    dd 0x7e5c0328    ; 04d7c: v_mov_b32_e32 v46, v40
    dd 0xbf870223    ; 04d80: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0x7e6202e9, 0x6db6db31    ; 04d84: v_mov_b32_dpp v49, v49 dpp8:[3,3,3,3,3,3,3,3]
    dd 0x7e660329    ; 04d8c: v_mov_b32_e32 v51, v41
    dd 0x7e6002e9, 0x6db6db30    ; 04d90: v_mov_b32_dpp v48, v48 dpp8:[3,3,3,3,3,3,3,3]
    dd 0x06126509    ; 04d98: v_add_f32_e32 v9, v9, v50
    dd 0x7e5c02e9, 0x6db6db2e    ; 04d9c: v_mov_b32_dpp v46, v46 dpp8:[3,3,3,3,3,3,3,3]
    dd 0x065a632d    ; 04da4: v_add_f32_e32 v45, v45, v49
    dd 0x7e6602e9, 0x6db6db33    ; 04da8: v_mov_b32_dpp v51, v51 dpp8:[3,3,3,3,3,3,3,3]
    dd 0xca100126, 0x31320127    ; 04db0: v_dual_mov_b32 v49, v38 :: v_dual_mov_b32 v50, v39
    dd 0xbf870214    ; 04db8: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x06125d09    ; 04dbc: v_add_f32_e32 v9, v9, v46
    dd 0xc910612d, 0x2d2e0128    ; 04dc0: v_dual_add_f32 v45, v45, v48 :: v_dual_mov_b32 v46, v40
    dd 0xbf870213    ; 04dc8: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x7e6202e9, 0x92492431    ; 04dcc: v_mov_b32_dpp v49, v49 dpp8:[4,4,4,4,4,4,4,4]
    dd 0x7e6402e9, 0x92492432    ; 04dd4: v_mov_b32_dpp v50, v50 dpp8:[4,4,4,4,4,4,4,4]
    dd 0xbf870254    ; 04ddc: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_4) | instid1(VALU_DEP_4)
    dd 0x06126709    ; 04de0: v_add_f32_e32 v9, v9, v51
    dd 0x7e600329    ; 04de4: v_mov_b32_e32 v48, v41
    dd 0x7e5c02e9, 0x9249242e    ; 04de8: v_mov_b32_dpp v46, v46 dpp8:[4,4,4,4,4,4,4,4]
    dd 0xcf10812d, 0x00310126, 0x3100002d    ; 04df0: v_dual_add_f32 v45, v45, v49 :: v_dual_mov_b32 v49, v38
    dd 0x7e660327    ; 04dfc: v_mov_b32_e32 v51, v39
    dd 0x7e6002e9, 0x92492430    ; 04e00: v_mov_b32_dpp v48, v48 dpp8:[4,4,4,4,4,4,4,4]
    dd 0xbf870214    ; 04e08: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x06125d09    ; 04e0c: v_add_f32_e32 v9, v9, v46
    dd 0x065a652d    ; 04e10: v_add_f32_e32 v45, v45, v50
    dd 0x7e6202e9, 0xb6db6d31    ; 04e14: v_mov_b32_dpp v49, v49 dpp8:[5,5,5,5,5,5,5,5]
    dd 0x7e6602e9, 0xb6db6d33    ; 04e1c: v_mov_b32_dpp v51, v51 dpp8:[5,5,5,5,5,5,5,5]
    dd 0xbf870224    ; 04e24: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0xca080128, 0x2e086109    ; 04e28: v_dual_mov_b32 v46, v40 :: v_dual_add_f32 v9, v9, v48
    dd 0x7e600329    ; 04e30: v_mov_b32_e32 v48, v41
    dd 0xcf10812d, 0x00310126, 0x3100002d    ; 04e34: v_dual_add_f32 v45, v45, v49 :: v_dual_mov_b32 v49, v38
    dd 0x7e4c02e9, 0xffffff26    ; 04e40: v_mov_b32_dpp v38, v38 dpp8:[7,7,7,7,7,7,7,7]
    dd 0xbf870214    ; 04e48: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x7e5c02e9, 0xb6db6d2e    ; 04e4c: v_mov_b32_dpp v46, v46 dpp8:[5,5,5,5,5,5,5,5]
    dd 0x7e6002e9, 0xb6db6d30    ; 04e54: v_mov_b32_dpp v48, v48 dpp8:[5,5,5,5,5,5,5,5]
    dd 0xbf870004    ; 04e5c: s_delay_alu instid0(VALU_DEP_4)
    dd 0x065a672d    ; 04e60: v_add_f32_e32 v45, v45, v51
    dd 0x7e6202e9, 0xdb6db631    ; 04e64: v_mov_b32_dpp v49, v49 dpp8:[6,6,6,6,6,6,6,6]
    dd 0x7e640327    ; 04e6c: v_mov_b32_e32 v50, v39
    dd 0x7e4e02e9, 0xffffff27    ; 04e70: v_mov_b32_dpp v39, v39 dpp8:[7,7,7,7,7,7,7,7]
    dd 0xc9105d09, 0x092e0128    ; 04e78: v_dual_add_f32 v9, v9, v46 :: v_dual_mov_b32 v46, v40
    dd 0x7e5002e9, 0xffffff28    ; 04e80: v_mov_b32_dpp v40, v40 dpp8:[7,7,7,7,7,7,7,7]
    dd 0xbf870224    ; 04e88: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0x7e6402e9, 0xdb6db632    ; 04e8c: v_mov_b32_dpp v50, v50 dpp8:[6,6,6,6,6,6,6,6]
    dd 0x065a632d    ; 04e94: v_add_f32_e32 v45, v45, v49
    dd 0x06126109    ; 04e98: v_add_f32_e32 v9, v9, v48
    dd 0x7e5c02e9, 0xdb6db62e    ; 04e9c: v_mov_b32_dpp v46, v46 dpp8:[6,6,6,6,6,6,6,6]
    dd 0x7e600329    ; 04ea4: v_mov_b32_e32 v48, v41
    dd 0x7e5202e9, 0xffffff29    ; 04ea8: v_mov_b32_dpp v41, v41 dpp8:[7,7,7,7,7,7,7,7]
    dd 0xcf10812d, 0x0032012f, 0x3100002d    ; 04eb0: v_dual_add_f32 v45, v45, v50 :: v_dual_mov_b32 v49, v47
    dd 0xbf870214    ; 04ebc: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x06125d09    ; 04ec0: v_add_f32_e32 v9, v9, v46
    dd 0x7e6002e9, 0xdb6db630    ; 04ec4: v_mov_b32_dpp v48, v48 dpp8:[6,6,6,6,6,6,6,6]
    dd 0xbf870213    ; 04ecc: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xcf20412b, 0x0000012d, 0x2600262e    ; 04ed0: v_dual_mov_b32 v46, v43 :: v_dual_add_f32 v38, v45, v38
    dd 0x7e6202e9, 0x00000031    ; 04edc: v_mov_b32_dpp v49, v49 dpp8:[0,0,0,0,0,0,0,0]
    dd 0xbf870193    ; 04ee4: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf20412a, 0x00000109, 0x0900302d    ; 04ee8: v_dual_mov_b32 v45, v42 :: v_dual_add_f32 v9, v9, v48
    dd 0x7e5c02e9, 0x0000002e    ; 04ef4: v_mov_b32_dpp v46, v46 dpp8:[0,0,0,0,0,0,0,0]
    dd 0xbf870193    ; 04efc: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xc9084f26, 0x26266280    ; 04f00: v_dual_add_f32 v38, v38, v39 :: v_dual_add_f32 v39, 0, v49
    dd 0x7e5a02e9, 0x0000002d    ; 04f08: v_mov_b32_dpp v45, v45 dpp8:[0,0,0,0,0,0,0,0]
    dd 0xbf8701a4    ; 04f10: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xc9105109, 0x0928012c    ; 04f14: v_dual_add_f32 v9, v9, v40 :: v_dual_mov_b32 v40, v44
    dd 0x7e60032f    ; 04f1c: v_mov_b32_e32 v48, v47
    dd 0xcf104127, 0x002e0080, 0x2d002d27    ; 04f20: v_dual_add_f32 v39, v39, v46 :: v_dual_add_f32 v45, 0, v45
    dd 0xbf870213    ; 04f2c: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x06125309    ; 04f30: v_add_f32_e32 v9, v9, v41
    dd 0x7e5002e9, 0x00000028    ; 04f34: v_mov_b32_dpp v40, v40 dpp8:[0,0,0,0,0,0,0,0]
    dd 0xbf8701a4    ; 04f3c: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0x7e6002e9, 0x24924930    ; 04f40: v_mov_b32_dpp v48, v48 dpp8:[1,1,1,1,1,1,1,1]
    dd 0xca10012b, 0x292e012a    ; 04f48: v_dual_mov_b32 v41, v43 :: v_dual_mov_b32 v46, v42
    dd 0xc9081326, 0x0926512d    ; 04f50: v_dual_add_f32 v9, v38, v9 :: v_dual_add_f32 v38, v45, v40
    dd 0xbf870193    ; 04f58: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x064e6127    ; 04f5c: v_add_f32_e32 v39, v39, v48
    dd 0x7e5202e9, 0x24924929    ; 04f60: v_mov_b32_dpp v41, v41 dpp8:[1,1,1,1,1,1,1,1]
    dd 0xbf8701b4    ; 04f68: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_2) | instid1(VALU_DEP_3)
    dd 0x7e5c02e9, 0x2492492e    ; 04f6c: v_mov_b32_dpp v46, v46 dpp8:[1,1,1,1,1,1,1,1]
    dd 0xca10012c, 0x282c012f    ; 04f74: v_dual_mov_b32 v40, v44 :: v_dual_mov_b32 v45, v47
    dd 0x7e60032b    ; 04f7c: v_mov_b32_e32 v48, v43
    dd 0xc9085327, 0x27265d26    ; 04f80: v_dual_add_f32 v39, v39, v41 :: v_dual_add_f32 v38, v38, v46
    dd 0xbf870213    ; 04f88: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x7e5002e9, 0x24924928    ; 04f8c: v_mov_b32_dpp v40, v40 dpp8:[1,1,1,1,1,1,1,1]
    dd 0x7e5a02e9, 0x4924922d    ; 04f94: v_mov_b32_dpp v45, v45 dpp8:[2,2,2,2,2,2,2,2]
    dd 0xbf8701a4    ; 04f9c: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0x7e6002e9, 0x49249230    ; 04fa0: v_mov_b32_dpp v48, v48 dpp8:[2,2,2,2,2,2,2,2]
    dd 0xca10012a, 0x292e012c    ; 04fa8: v_dual_mov_b32 v41, v42 :: v_dual_mov_b32 v46, v44
    dd 0xc9085126, 0x26265b27    ; 04fb0: v_dual_add_f32 v38, v38, v40 :: v_dual_add_f32 v39, v39, v45
    dd 0x7e50032f    ; 04fb8: v_mov_b32_e32 v40, v47
    dd 0xbf870213    ; 04fbc: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x7e5202e9, 0x49249229    ; 04fc0: v_mov_b32_dpp v41, v41 dpp8:[2,2,2,2,2,2,2,2]
    dd 0x7e5c02e9, 0x4924922e    ; 04fc8: v_mov_b32_dpp v46, v46 dpp8:[2,2,2,2,2,2,2,2]
    dd 0x7e5a032b    ; 04fd0: v_mov_b32_e32 v45, v43
    dd 0x064e6127    ; 04fd4: v_add_f32_e32 v39, v39, v48
    dd 0x7e5002e9, 0x6db6db28    ; 04fd8: v_mov_b32_dpp v40, v40 dpp8:[3,3,3,3,3,3,3,3]
    dd 0x064c5326    ; 04fe0: v_add_f32_e32 v38, v38, v41
    dd 0x7e52032a    ; 04fe4: v_mov_b32_e32 v41, v42
    dd 0x7e5a02e9, 0x6db6db2d    ; 04fe8: v_mov_b32_dpp v45, v45 dpp8:[3,3,3,3,3,3,3,3]
    dd 0xbf870214    ; 04ff0: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xca08012c, 0x30265127    ; 04ff4: v_dual_mov_b32 v48, v44 :: v_dual_add_f32 v39, v39, v40
    dd 0x064c5d26    ; 04ffc: v_add_f32_e32 v38, v38, v46
    dd 0xbf870224    ; 05000: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0x7e5202e9, 0x6db6db29    ; 05004: v_mov_b32_dpp v41, v41 dpp8:[3,3,3,3,3,3,3,3]
    dd 0x7e50032f    ; 0500c: v_mov_b32_e32 v40, v47
    dd 0x7e6002e9, 0x6db6db30    ; 05010: v_mov_b32_dpp v48, v48 dpp8:[3,3,3,3,3,3,3,3]
    dd 0x064e5b27    ; 05018: v_add_f32_e32 v39, v39, v45
    dd 0xbf870214    ; 0501c: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xca08012b, 0x2d265326    ; 05020: v_dual_mov_b32 v45, v43 :: v_dual_add_f32 v38, v38, v41
    dd 0x7e5002e9, 0x92492428    ; 05028: v_mov_b32_dpp v40, v40 dpp8:[4,4,4,4,4,4,4,4]
    dd 0xca10012a, 0x292e012c    ; 05030: v_dual_mov_b32 v41, v42 :: v_dual_mov_b32 v46, v44
    dd 0xbf870213    ; 05038: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x7e5a02e9, 0x9249242d    ; 0503c: v_mov_b32_dpp v45, v45 dpp8:[4,4,4,4,4,4,4,4]
    dd 0x064c6126    ; 05044: v_add_f32_e32 v38, v38, v48
    dd 0xbf870214    ; 05048: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x064e5127    ; 0504c: v_add_f32_e32 v39, v39, v40
    dd 0x7e5202e9, 0x92492429    ; 05050: v_mov_b32_dpp v41, v41 dpp8:[4,4,4,4,4,4,4,4]
    dd 0x7e5c02e9, 0x9249242e    ; 05058: v_mov_b32_dpp v46, v46 dpp8:[4,4,4,4,4,4,4,4]
    dd 0xcf20812f, 0x0000012b, 0x30000028    ; 05060: v_dual_mov_b32 v40, v47 :: v_dual_mov_b32 v48, v43
    dd 0xbf870214    ; 0506c: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x064e5b27    ; 05070: v_add_f32_e32 v39, v39, v45
    dd 0x064c5326    ; 05074: v_add_f32_e32 v38, v38, v41
    dd 0x7e52032a    ; 05078: v_mov_b32_e32 v41, v42
    dd 0xbf870004    ; 0507c: s_delay_alu instid0(VALU_DEP_4)
    dd 0x7e5002e9, 0xb6db6d28    ; 05080: v_mov_b32_dpp v40, v40 dpp8:[5,5,5,5,5,5,5,5]
    dd 0x7e6002e9, 0xb6db6d30    ; 05088: v_mov_b32_dpp v48, v48 dpp8:[5,5,5,5,5,5,5,5]
    dd 0xbf88ef9f    ; 05090: s_wait_alu depctr_va_vdst(14)
    dd 0xdb7c3460, 0x00001e65    ; 05094: ds_store_b128 v101, v[30:33] offset:13408
    dd 0xbf88ff83    ; 0509c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x063c5d26    ; 050a0: v_add_f32_e32 v30, v38, v46
    dd 0x7e5202e9, 0xb6db6d29    ; 050a4: v_mov_b32_dpp v41, v41 dpp8:[5,5,5,5,5,5,5,5]
    dd 0x063e5127    ; 050ac: v_add_f32_e32 v31, v39, v40
    dd 0xdb7c3260, 0x00001a65    ; 050b0: ds_store_b128 v101, v[26:29] offset:12896
    dd 0xdb7c3060, 0x00000465    ; 050b8: ds_store_b128 v101, v[4:7] offset:12384
    dd 0xdb7c3060, 0x00002266    ; 050c0: ds_store_b128 v102, v[34:37] offset:12384
    dd 0xbf88ff87    ; 050c8: s_wait_alu depctr_vm_vsrc(1)
    dd 0xc908531e, 0x0404611f    ; 050cc: v_dual_add_f32 v4, v30, v41 :: v_dual_add_f32 v5, v31, v48
    dd 0xca10012c, 0x0606012f    ; 050d4: v_dual_mov_b32 v6, v44 :: v_dual_mov_b32 v7, v47
    dd 0x7e5e02e9, 0xffffff2f    ; 050dc: v_mov_b32_dpp v47, v47 dpp8:[7,7,7,7,7,7,7,7]
    dd 0x7e34032b    ; 050e4: v_mov_b32_e32 v26, v43
    dd 0x7e5602e9, 0xffffff2b    ; 050e8: v_mov_b32_dpp v43, v43 dpp8:[7,7,7,7,7,7,7,7]
    dd 0xbf870254    ; 050f0: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_4) | instid1(VALU_DEP_4)
    dd 0x7e0c02e9, 0xb6db6d06    ; 050f4: v_mov_b32_dpp v6, v6 dpp8:[5,5,5,5,5,5,5,5]
    dd 0x7e0e02e9, 0xdb6db607    ; 050fc: v_mov_b32_dpp v7, v7 dpp8:[6,6,6,6,6,6,6,6]
    dd 0x7e36032a    ; 05104: v_mov_b32_e32 v27, v42
    dd 0x7e5402e9, 0xffffff2a    ; 05108: v_mov_b32_dpp v42, v42 dpp8:[7,7,7,7,7,7,7,7]
    dd 0x7e3402e9, 0xdb6db61a    ; 05110: v_mov_b32_dpp v26, v26 dpp8:[6,6,6,6,6,6,6,6]
    dd 0xc9080d04, 0x04040f05    ; 05118: v_dual_add_f32 v4, v4, v6 :: v_dual_add_f32 v5, v5, v7
    dd 0xbf8701b4    ; 05120: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_2) | instid1(VALU_DEP_3)
    dd 0x7e3602e9, 0xdb6db61b    ; 05124: v_mov_b32_dpp v27, v27 dpp8:[6,6,6,6,6,6,6,6]
    dd 0x7e0c032c    ; 0512c: v_mov_b32_e32 v6, v44
    dd 0x7e5802e9, 0xffffff2c    ; 05130: v_mov_b32_dpp v44, v44 dpp8:[7,7,7,7,7,7,7,7]
    dd 0xc9083505, 0x05043704    ; 05138: v_dual_add_f32 v5, v5, v26 :: v_dual_add_f32 v4, v4, v27
    dd 0xbf870093    ; 05140: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x7e0c02e9, 0xdb6db606    ; 05144: v_mov_b32_dpp v6, v6 dpp8:[6,6,6,6,6,6,6,6]
    dd 0xc9085f05, 0x05040d04    ; 0514c: v_dual_add_f32 v5, v5, v47 :: v_dual_add_f32 v4, v4, v6
    dd 0xbf870091    ; 05154: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xc9085705, 0x05045504    ; 05158: v_dual_add_f32 v5, v5, v43 :: v_dual_add_f32 v4, v4, v42
    dd 0x06085904    ; 05160: v_add_f32_e32 v4, v4, v44
    dd 0xbf8700c1    ; 05164: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_1)
    dd 0x06080905    ; 05168: v_add_f32_e32 v4, v5, v4
    dd 0xbf880f9f    ; 0516c: s_wait_alu depctr_va_vdst(0)
    dd 0x36360087    ; 05170: v_and_b32_e32 v27, 7, v0
    dd 0x7c9a3680    ; 05174: v_cmp_ne_u32_e32 vcc_lo, 0, v27
    dd 0xbe84206a    ; 05178: s_and_saveexec_b32 s4, vcc_lo
    dd 0xbfa5000a    ; 0517c: s_cbranch_execz 10
    dd 0xbe85007e    ; 05180: s_mov_b32 s5, exec_lo
    dd 0x7d9a3681    ; 05184: v_cmpx_ne_u32_e32 1, v27
    dd 0xd44a0002, 0x02023682    ; 05188: v_cmp_eq_u32_e64 s2, 2, v27
    dd 0xbf870001    ; 05190: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd5010002, 0x000a1104    ; 05194: v_cndmask_b32_e64 v2, v4, v8, s2
    dd 0x8c7e057e    ; 0519c: s_or_b32 exec_lo, exec_lo, s5
    dd 0xbf870001    ; 051a0: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7ea00302    ; 051a4: v_mov_b32_e32 v80, v2
    dd 0x8c7e047e    ; 051a8: s_or_b32 exec_lo, exec_lo, s4
    dd 0xbe82206a    ; 051ac: s_and_saveexec_b32 s2, vcc_lo
    dd 0xbfa50007    ; 051b0: s_cbranch_execz 7
    dd 0xbe84007e    ; 051b4: s_mov_b32 s4, exec_lo
    dd 0x7d9a3681    ; 051b8: v_cmpx_ne_u32_e32 1, v27
    dd 0x7c943682    ; 051bc: v_cmp_eq_u32_e32 vcc_lo, 2, v27
    dd 0x02020709    ; 051c0: v_cndmask_b32_e32 v1, v9, v3, vcc_lo
    dd 0x8c7e047e    ; 051c4: s_or_b32 exec_lo, exec_lo, s4
    dd 0xbf870001    ; 051c8: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7ea20301    ; 051cc: v_mov_b32_e32 v81, v1
    dd 0x8c7e027e    ; 051d0: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbf870009    ; 051d4: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe82007e    ; 051d8: s_mov_b32 s2, exec_lo
    dd 0x7d983684    ; 051dc: v_cmpx_gt_u32_e32 4, v27
    dd 0xbfa5000f    ; 051e0: s_cbranch_execz 15
    dd 0x84048949    ; 051e4: s_lshl_b32 s4, s73, 9
    dd 0x8405834a    ; 051e8: s_lshl_b32 s5, s74, 3
    dd 0xbf870499    ; 051ec: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8c040504    ; 051f0: s_or_b32 s4, s4, s5
    dd 0x8104ff04, 0x0001da00    ; 051f4: s_add_co_i32 s4, s4, 0x1da00
    dd 0xbf870099    ; 051fc: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6570001, 0x0011ff4e, 0x00000180    ; 05200: v_and_or_b32 v1, v78, 0x180, s4
    dd 0xd6460001, 0x0405071b    ; 0520c: v_lshl_add_u32 v1, v27, 3, v1
    dd 0xbf880f9f    ; 05214: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340000, 0x00005001    ; 05218: ds_store_b64 v1, v[80:81]
    dd 0x8c7e027e    ; 05220: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbfc60000    ; 05224: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 05228: s_barrier_signal -1
    dd 0x363e008f    ; 0522c: v_and_b32_e32 v31, 15, v0
    dd 0x323cc884    ; 05230: v_lshrrev_b32_e32 v30, 4, v100
    dd 0xbf88ff83    ; 05234: s_wait_alu depctr_vm_vsrc(0)
    dd 0x36020090    ; 05238: v_and_b32_e32 v1, 16, v0
    dd 0x160436ff, 0x00000090    ; 0523c: v_mul_u32_u24_e32 v2, 0x90, v27
    dd 0xbe940081    ; 05244: s_mov_b32 s20, 1
    dd 0x16063eff, 0x00001020    ; 05248: v_mul_u32_u24_e32 v3, 0x1020, v31
    dd 0x16083eff, 0x00000090    ; 05250: v_mul_u32_u24_e32 v4, 0x90, v31
    dd 0x30020281    ; 05258: v_lshlrev_b32_e32 v1, 1, v1
    dd 0xbf870191    ; 0525c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd655001a, 0x04060603    ; 05260: v_add3_u32 v26, s3, v3, v1
    dd 0xd655001c, 0x04060815    ; 05268: v_add3_u32 v28, s21, v4, v1
    dd 0xd6550001, 0x04060415    ; 05270: v_add3_u32 v1, s21, v2, v1
    dd 0xbf94ffff    ; 05278: s_barrier_wait 0xffff
    dd 0xbfcb0001    ; 0527c: s_wait_tensorcnt 0x1
    dd 0xbf881f9f    ; 05280: s_wait_alu depctr_va_vdst(1)
    dd 0xdbfc0010, 0x0600001c    ; 05284: ds_load_b128 v[6:9], v28 offset:16
    dd 0xdbfc0000, 0x2000001a    ; 0528c: ds_load_b128 v[32:35], v26
    dd 0xdbfc0010, 0x2400001a    ; 05294: ds_load_b128 v[36:39], v26 offset:16
    dd 0xbf880f9f    ; 0529c: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc0000, 0x0200001c    ; 052a0: ds_load_b128 v[2:5], v28
    dd 0xdbfc0910, 0x2c000001    ; 052a8: ds_load_b128 v[44:47], v1 offset:2320
    dd 0xdbfc0900, 0x28000001    ; 052b0: ds_load_b128 v[40:43], v1 offset:2304
    dd 0xdbfc0040, 0x3000001c    ; 052b8: ds_load_b128 v[48:51], v28 offset:64
    dd 0xdbfc0050, 0x3400001c    ; 052c0: ds_load_b128 v[52:55], v28 offset:80
    dd 0xdbfc0040, 0x3800001a    ; 052c8: ds_load_b128 v[56:59], v26 offset:64
    dd 0xdbfc0050, 0x3c00001a    ; 052d0: ds_load_b128 v[60:63], v26 offset:80
    dd 0xdbfc0950, 0x44000001    ; 052d8: ds_load_b128 v[68:71], v1 offset:2384
    dd 0xdbfc0940, 0x40000001    ; 052e0: ds_load_b128 v[64:67], v1 offset:2368
    dd 0xbfc60008    ; 052e8: s_wait_dscnt 0x8
    dd 0xcc620050, 0x1a020520    ; 052ec: v_wmma_f32_16x16x32_bf16 v[80:87], v[32:39], v[2:9], 0
    dd 0xbfc60006    ; 052f4: s_wait_dscnt 0x6
    dd 0xcc620002, 0x1a025120    ; 052f8: v_wmma_f32_16x16x32_bf16 v[2:9], v[32:39], v[40:47], 0
    dd 0xbfc60002    ; 05300: s_wait_dscnt 0x2
    dd 0xbf870326    ; 05304: s_delay_alu instid0(TRANS32_DEP_2) | instskip(SKIP_1) | instid1(TRANS32_DEP_2)
    dd 0xcc620050, 0x1d426138    ; 05308: v_wmma_f32_16x16x32_bf16 v[80:87], v[56:63], v[48:55], v[80:87]
    dd 0xbfc60000    ; 05310: s_wait_dscnt 0x0
    dd 0xcc620002, 0x1c0a8138    ; 05314: v_wmma_f32_16x16x32_bf16 v[2:9], v[56:63], v[64:71], v[2:9]
    dd 0xa996ff38, 0x00000100    ; 0531c: s_add_nc_u64 s[22:23], s[56:57], 0x100
    dd 0xbe8f0080    ; 05324: s_mov_b32 s15, 0
    dd 0xbfc60000    ; 05328: s_wait_dscnt 0x0
    dd 0xbe8e00ff, 0x00010000    ; 0532c: s_mov_b32 s14, 0x10000
    dd 0xbe8d00ff, 0x0000a000    ; 05334: s_mov_b32 s13, 0xa000
    dd 0xbe8c0098    ; 0533c: s_mov_b32 s12, 24
    dd 0xbe8a00ff, 0x00180000    ; 05340: s_mov_b32 s10, 0x180000
    dd 0xbe8900ff, 0x00800000    ; 05348: s_mov_b32 s9, 0x800000
    dd 0xbe8800ff, 0x07100000    ; 05350: s_mov_b32 s8, 0x7100000
    dd 0xbe8b0009    ; 05358: s_mov_b32 s11, s9
    dd 0x8102ff15, 0x00000d80    ; 0535c: s_add_co_i32 s2, s21, 0xd80
    dd 0x8b03ff17, 0x01ffffff    ; 05364: s_and_b32 s3, s23, 0x1ffffff
    dd 0xbf870499    ; 0536c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8c17ff03, 0x80000000    ; 05370: s_or_b32 s23, s3, 0x80000000
    dd 0xd0710001, 0x7c100000, 0x7c7c0814    ; 05378: tensor_load_to_lds s[20:23], s[8:15] th:TH_LOAD_NT
    dd 0x7e000000    ; 05384: v_nop
    dd 0xbfcb0001    ; 05388: s_wait_tensorcnt 0x1
    dd 0xdbfc0d90, 0x5c00001c    ; 0538c: ds_load_b128 v[92:95], v28 offset:3472
    dd 0xdbfc0080, 0x6600001a    ; 05394: ds_load_b128 v[102:105], v26 offset:128
    dd 0xdbfc0090, 0x6a00001a    ; 0539c: ds_load_b128 v[106:109], v26 offset:144
    dd 0xdbfc0d80, 0x5800001c    ; 053a4: ds_load_b128 v[88:91], v28 offset:3456
    dd 0xbf882f9f    ; 053ac: s_wait_alu depctr_va_vdst(2)
    dd 0xdbfc1690, 0x24000001    ; 053b0: ds_load_b128 v[36:39], v1 offset:5776
    dd 0xdbfc1680, 0x20000001    ; 053b8: ds_load_b128 v[32:35], v1 offset:5760
    dd 0xdbfc0dc0, 0x2800001c    ; 053c0: ds_load_b128 v[40:43], v28 offset:3520
    dd 0xdbfc0dd0, 0x2c00001c    ; 053c8: ds_load_b128 v[44:47], v28 offset:3536
    dd 0xbf881f9f    ; 053d0: s_wait_alu depctr_va_vdst(1)
    dd 0xdbfc00c0, 0x3000001a    ; 053d4: ds_load_b128 v[48:51], v26 offset:192
    dd 0xdbfc00d0, 0x3400001a    ; 053dc: ds_load_b128 v[52:55], v26 offset:208
    dd 0xbf880f9f    ; 053e4: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc16d0, 0x3c000001    ; 053e8: ds_load_b128 v[60:63], v1 offset:5840
    dd 0xdbfc16c0, 0x38000001    ; 053f0: ds_load_b128 v[56:59], v1 offset:5824
    dd 0xbfc60008    ; 053f8: s_wait_dscnt 0x8
    dd 0xcc620050, 0x1d42b166    ; 053fc: v_wmma_f32_16x16x32_bf16 v[80:87], v[102:109], v[88:95], v[80:87]
    dd 0xbfc60006    ; 05404: s_wait_dscnt 0x6
    dd 0xcc620002, 0x1c0a4166    ; 05408: v_wmma_f32_16x16x32_bf16 v[2:9], v[102:109], v[32:39], v[2:9]
    dd 0xbfc60002    ; 05410: s_wait_dscnt 0x2
    dd 0xbf870326    ; 05414: s_delay_alu instid0(TRANS32_DEP_2) | instskip(SKIP_1) | instid1(TRANS32_DEP_2)
    dd 0xcc620050, 0x1d425130    ; 05418: v_wmma_f32_16x16x32_bf16 v[80:87], v[48:55], v[40:47], v[80:87]
    dd 0xbfc60000    ; 05420: s_wait_dscnt 0x0
    dd 0xcc620002, 0x1c0a7130    ; 05424: v_wmma_f32_16x16x32_bf16 v[2:9], v[48:55], v[56:63], v[2:9]
    dd 0xbfc60000    ; 0542c: s_wait_dscnt 0x0
    dd 0xbe980014    ; 05430: s_mov_b32 s24, s20
    dd 0xa99aff38, 0x00000180    ; 05434: s_add_nc_u64 s[26:27], s[56:57], 0x180
    dd 0xbf07c102    ; 0543c: s_cmp_lg_u32 s2, -1
    dd 0x98198002    ; 05440: s_cselect_b32 s25, s2, 0
    dd 0x8b02ff1b, 0x01ffffff    ; 05444: s_and_b32 s2, s27, 0x1ffffff
    dd 0xbf870499    ; 0544c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8c1bff02, 0x80000000    ; 05450: s_or_b32 s27, s2, 0x80000000
    dd 0xd0710001, 0x7c100000, 0x7c7c0818    ; 05458: tensor_load_to_lds s[24:27], s[8:15] th:TH_LOAD_NT
    dd 0x7e000000    ; 05464: v_nop
    dd 0xbfcb0001    ; 05468: s_wait_tensorcnt 0x1
    dd 0xbf882f9f    ; 0546c: s_wait_alu depctr_va_vdst(2)
    dd 0xdbfc0010, 0x2400001c    ; 05470: ds_load_b128 v[36:39], v28 offset:16
    dd 0xbf881f9f    ; 05478: s_wait_alu depctr_va_vdst(1)
    dd 0xdbfc0100, 0x2800001a    ; 0547c: ds_load_b128 v[40:43], v26 offset:256
    dd 0xdbfc0110, 0x2c00001a    ; 05484: ds_load_b128 v[44:47], v26 offset:272
    dd 0xdbfc0000, 0x2000001c    ; 0548c: ds_load_b128 v[32:35], v28
    dd 0xbf880f9f    ; 05494: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc0910, 0x34000001    ; 05498: ds_load_b128 v[52:55], v1 offset:2320
    dd 0xdbfc0900, 0x30000001    ; 054a0: ds_load_b128 v[48:51], v1 offset:2304
    dd 0xdbfc0040, 0x3800001c    ; 054a8: ds_load_b128 v[56:59], v28 offset:64
    dd 0xdbfc0050, 0x3c00001c    ; 054b0: ds_load_b128 v[60:63], v28 offset:80
    dd 0xdbfc0140, 0x4000001a    ; 054b8: ds_load_b128 v[64:67], v26 offset:320
    dd 0xdbfc0150, 0x4400001a    ; 054c0: ds_load_b128 v[68:71], v26 offset:336
    dd 0xdbfc0950, 0x5c000001    ; 054c8: ds_load_b128 v[92:95], v1 offset:2384
    dd 0xdbfc0940, 0x58000001    ; 054d0: ds_load_b128 v[88:91], v1 offset:2368
    dd 0xbfc60008    ; 054d8: s_wait_dscnt 0x8
    dd 0xcc620050, 0x1d424128    ; 054dc: v_wmma_f32_16x16x32_bf16 v[80:87], v[40:47], v[32:39], v[80:87]
    dd 0xbfc60006    ; 054e4: s_wait_dscnt 0x6
    dd 0xcc620002, 0x1c0a6128    ; 054e8: v_wmma_f32_16x16x32_bf16 v[2:9], v[40:47], v[48:55], v[2:9]
    dd 0xbfc60002    ; 054f0: s_wait_dscnt 0x2
    dd 0xbf870326    ; 054f4: s_delay_alu instid0(TRANS32_DEP_2) | instskip(SKIP_1) | instid1(TRANS32_DEP_2)
    dd 0xcc620050, 0x1d427140    ; 054f8: v_wmma_f32_16x16x32_bf16 v[80:87], v[64:71], v[56:63], v[80:87]
    dd 0xbfc60000    ; 05500: s_wait_dscnt 0x0
    dd 0xcc620002, 0x1c0ab140    ; 05504: v_wmma_f32_16x16x32_bf16 v[2:9], v[64:71], v[88:95], v[2:9]
    dd 0xbfc60000    ; 0550c: s_wait_dscnt 0x0
    dd 0xbfcb0000    ; 05510: s_wait_tensorcnt 0x0
    dd 0xbf883f9f    ; 05514: s_wait_alu depctr_va_vdst(3)
    dd 0xdbfc0d90, 0x2400001c    ; 05518: ds_load_b128 v[36:39], v28 offset:3472
    dd 0xbf882f9f    ; 05520: s_wait_alu depctr_va_vdst(2)
    dd 0xdbfc0180, 0x2800001a    ; 05524: ds_load_b128 v[40:43], v26 offset:384
    dd 0xdbfc0190, 0x2c00001a    ; 0552c: ds_load_b128 v[44:47], v26 offset:400
    dd 0xdbfc0d80, 0x2000001c    ; 05534: ds_load_b128 v[32:35], v28 offset:3456
    dd 0xdbfc1690, 0x34000001    ; 0553c: ds_load_b128 v[52:55], v1 offset:5776
    dd 0xdbfc1680, 0x30000001    ; 05544: ds_load_b128 v[48:51], v1 offset:5760
    dd 0xbf881f9f    ; 0554c: s_wait_alu depctr_va_vdst(1)
    dd 0xdbfc0dc0, 0x3800001c    ; 05550: ds_load_b128 v[56:59], v28 offset:3520
    dd 0xdbfc0dd0, 0x3c00001c    ; 05558: ds_load_b128 v[60:63], v28 offset:3536
    dd 0xbf880f9f    ; 05560: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc01c0, 0x4000001a    ; 05564: ds_load_b128 v[64:67], v26 offset:448
    dd 0xdbfc01d0, 0x4400001a    ; 0556c: ds_load_b128 v[68:71], v26 offset:464
    dd 0xdbfc16d0, 0x5c000001    ; 05574: ds_load_b128 v[92:95], v1 offset:5840
    dd 0xdbfc16c0, 0x58000001    ; 0557c: ds_load_b128 v[88:91], v1 offset:5824
    dd 0xbfc60008    ; 05584: s_wait_dscnt 0x8
    dd 0xcc620050, 0x1d424128    ; 05588: v_wmma_f32_16x16x32_bf16 v[80:87], v[40:47], v[32:39], v[80:87]
    dd 0xbfc60006    ; 05590: s_wait_dscnt 0x6
    dd 0xcc620002, 0x1c0a6128    ; 05594: v_wmma_f32_16x16x32_bf16 v[2:9], v[40:47], v[48:55], v[2:9]
    dd 0xbfc60002    ; 0559c: s_wait_dscnt 0x2
    dd 0xbf870326    ; 055a0: s_delay_alu instid0(TRANS32_DEP_2) | instskip(SKIP_1) | instid1(TRANS32_DEP_2)
    dd 0xcc620050, 0x1d427140    ; 055a4: v_wmma_f32_16x16x32_bf16 v[80:87], v[64:71], v[56:63], v[80:87]
    dd 0xbfc60000    ; 055ac: s_wait_dscnt 0x0
    dd 0xcc620002, 0x1c0ab140    ; 055b0: v_wmma_f32_16x16x32_bf16 v[2:9], v[64:71], v[88:95], v[2:9]
    dd 0xbfc60000    ; 055b8: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 055bc: s_wait_alu depctr_vm_vsrc(0)
    dd 0x16023cff, 0x00000300    ; 055c0: v_mul_u32_u24_e32 v1, 0x300, v30
    dd 0x30343e82    ; 055c8: v_lshlrev_b32_e32 v26, 2, v31
    dd 0xd44c0002, 0x02023e88    ; 055cc: v_cmp_gt_u32_e64 s2, 8, v31
    dd 0xbf870002    ; 055d4: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd6550001, 0x046a0215    ; 055d8: v_add3_u32 v1, s21, v1, v26
    dd 0xbf880f9f    ; 055e0: s_wait_alu depctr_va_vdst(0)
    dd 0xd8381800, 0x00515001    ; 055e4: ds_store_2addr_b32 v1, v80, v81 offset1:24
    dd 0xd8384830, 0x00535201    ; 055ec: ds_store_2addr_b32 v1, v82, v83 offset0:48 offset1:72
    dd 0xd8387860, 0x00555401    ; 055f4: ds_store_2addr_b32 v1, v84, v85 offset0:96 offset1:120
    dd 0xd838a890, 0x00575601    ; 055fc: ds_store_2addr_b32 v1, v86, v87 offset0:144 offset1:168
    dd 0xbe832002    ; 05604: s_and_saveexec_b32 s3, s2
    dd 0xbfa50008    ; 05608: s_cbranch_execz 8
    dd 0xd8382810, 0x00030201    ; 0560c: ds_store_2addr_b32 v1, v2, v3 offset0:16 offset1:40
    dd 0xd8385840, 0x00050401    ; 05614: ds_store_2addr_b32 v1, v4, v5 offset0:64 offset1:88
    dd 0xd8388870, 0x00070601    ; 0561c: ds_store_2addr_b32 v1, v6, v7 offset0:112 offset1:136
    dd 0xd838b8a0, 0x00090801    ; 05624: ds_store_2addr_b32 v1, v8, v9 offset0:160 offset1:184
    dd 0x8c7e037e    ; 0562c: s_or_b32 exec_lo, exec_lo, s3
    dd 0xbfc60000    ; 05630: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 05634: s_barrier_signal -1
    dd 0xbf94ffff    ; 05638: s_barrier_wait 0xffff
    dd 0xbe83007e    ; 0563c: s_mov_b32 s3, exec_lo
    dd 0x7d9200ff, 0x0000007f    ; 05640: v_cmpx_lt_u32_e32 0x7f, v0
    dd 0x8d03037e    ; 05648: s_xor_b32 s3, exec_lo, s3
    dd 0xbf870009    ; 0564c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe832203    ; 05650: s_or_saveexec_b32 s3, s3
    dd 0x7e660248    ; 05654: v_mov_b32_e32 v51, s72
    dd 0x8d7e037e    ; 05658: s_xor_b32 exec_lo, exec_lo, s3
    dd 0xbfa500c1    ; 0565c: s_cbranch_execz 193
    dd 0xbf88ff83    ; 05660: s_wait_alu depctr_vm_vsrc(0)
    dd 0xca2a0080, 0x02000083    ; 05664: v_dual_mov_b32 v2, 0 :: v_dual_lshrrev_b32 v1, 3, v0
    dd 0xca100080, 0x03040080    ; 0566c: v_dual_mov_b32 v3, 0 :: v_dual_mov_b32 v4, 0
    dd 0x7e0a0280    ; 05674: v_mov_b32_e32 v5, 0
    dd 0xbe84007e    ; 05678: s_mov_b32 s4, exec_lo
    dd 0x7d883687    ; 0567c: v_cmpx_gt_i32_e32 7, v27
    dd 0xbfa5009d    ; 05680: s_cbranch_execz 157
    dd 0xbe85007e    ; 05684: s_mov_b32 s5, exec_lo
    dd 0x7d9a3680    ; 05688: v_cmpx_ne_u32_e32 0, v27
    dd 0x8d05057e    ; 0568c: s_xor_b32 s5, exec_lo, s5
    dd 0xbfa50049    ; 05690: s_cbranch_execz 73
    dd 0x30043684    ; 05694: v_lshlrev_b32_e32 v2, 4, v27
    dd 0xbf870091    ; 05698: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd60b0002, 0x0409ff01, 0x00000060    ; 0569c: v_mad_u32_u24 v2, v1, 0x60, v2
    dd 0x4a3804ff, 0x00010200    ; 056a8: v_add_nc_u32_e32 v28, 0x10200, v2
    dd 0x4a0c04ff, 0x000101f0    ; 056b0: v_add_nc_u32_e32 v6, 0x101f0, v2
    dd 0xbf880f9f    ; 056b8: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc6bf0, 0x0200001c    ; 056bc: ds_load_b128 v[2:5], v28 offset:27632
    dd 0xdbfc0000, 0x06000006    ; 056c4: ds_load_b128 v[6:9], v6
    dd 0xdbfc1af0, 0x2000001c    ; 056cc: ds_load_b128 v[32:35], v28 offset:6896
    dd 0xdbfc86f0, 0x2400001c    ; 056d4: ds_load_b128 v[36:39], v28 offset:34544
    dd 0xdbfc35f0, 0x2800001c    ; 056dc: ds_load_b128 v[40:43], v28 offset:13808
    dd 0xdbfca1f0, 0x2c00001c    ; 056e4: ds_load_b128 v[44:47], v28 offset:41456
    dd 0xdbfc50f0, 0x3000001c    ; 056ec: ds_load_b128 v[48:51], v28 offset:20720
    dd 0xdbfcbcf0, 0x3400001c    ; 056f4: ds_load_b128 v[52:55], v28 offset:48368
    dd 0xbfc60006    ; 056fc: s_wait_dscnt 0x6
    dd 0xcc294008, 0x0a010108    ; 05700: v_pk_add_f32 v[8:9], v[8:9], 0 op_sel_hi:[1,0]
    dd 0xbf88ff9b    ; 05708: s_wait_alu depctr_vm_vsrc(6)
    dd 0xcc294006, 0x0a010106    ; 0570c: v_pk_add_f32 v[6:7], v[6:7], 0 op_sel_hi:[1,0]
    dd 0xbf870112    ; 05714: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc294004, 0x1a020908    ; 05718: v_pk_add_f32 v[4:5], v[8:9], v[4:5]
    dd 0xcc294002, 0x1a020506    ; 05720: v_pk_add_f32 v[2:3], v[6:7], v[2:3]
    dd 0xbfc60005    ; 05728: s_wait_dscnt 0x5
    dd 0xbf870112    ; 0572c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc294004, 0x1a024504    ; 05730: v_pk_add_f32 v[4:5], v[4:5], v[34:35]
    dd 0xcc294002, 0x1a024102    ; 05738: v_pk_add_f32 v[2:3], v[2:3], v[32:33]
    dd 0xbfc60004    ; 05740: s_wait_dscnt 0x4
    dd 0xbf870112    ; 05744: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc294004, 0x1a024d04    ; 05748: v_pk_add_f32 v[4:5], v[4:5], v[38:39]
    dd 0xcc294002, 0x1a024902    ; 05750: v_pk_add_f32 v[2:3], v[2:3], v[36:37]
    dd 0xbfc60003    ; 05758: s_wait_dscnt 0x3
    dd 0xbf870112    ; 0575c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc294004, 0x1a025504    ; 05760: v_pk_add_f32 v[4:5], v[4:5], v[42:43]
    dd 0xcc294002, 0x1a025102    ; 05768: v_pk_add_f32 v[2:3], v[2:3], v[40:41]
    dd 0xbfc60002    ; 05770: s_wait_dscnt 0x2
    dd 0xbf870112    ; 05774: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc294004, 0x1a025d04    ; 05778: v_pk_add_f32 v[4:5], v[4:5], v[46:47]
    dd 0xcc294002, 0x1a025902    ; 05780: v_pk_add_f32 v[2:3], v[2:3], v[44:45]
    dd 0xbfc60001    ; 05788: s_wait_dscnt 0x1
    dd 0xbf870112    ; 0578c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc294004, 0x1a026504    ; 05790: v_pk_add_f32 v[4:5], v[4:5], v[50:51]
    dd 0xcc294002, 0x1a026102    ; 05798: v_pk_add_f32 v[2:3], v[2:3], v[48:49]
    dd 0xbfc60000    ; 057a0: s_wait_dscnt 0x0
    dd 0xbf870112    ; 057a4: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc294004, 0x1a026d04    ; 057a8: v_pk_add_f32 v[4:5], v[4:5], v[54:55]
    dd 0xcc294002, 0x1a026902    ; 057b0: v_pk_add_f32 v[2:3], v[2:3], v[52:53]
    dd 0xbe853005    ; 057b8: s_and_not1_saveexec_b32 s5, s5
    dd 0xbfa5004d    ; 057bc: s_cbranch_execz 77
    dd 0xca220080, 0x05040283    ; 057c0: v_dual_mov_b32 v5, 0 :: v_dual_lshlrev_b32 v4, 3, v1
    dd 0xbf870001    ; 057c8: s_delay_alu instid0(VALU_DEP_1)
    dd 0x380408ff, 0x0001da00    ; 057cc: v_or_b32_e32 v2, 0x1da00, v4
    dd 0x4a0c08ff, 0x0001da80    ; 057d4: v_add_nc_u32_e32 v6, 0x1da80, v4
    dd 0x381008ff, 0x0001db00    ; 057dc: v_or_b32_e32 v8, 0x1db00, v4
    dd 0xbf88ff83    ; 057e4: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a3808ff, 0x0001db80    ; 057e8: v_add_nc_u32_e32 v28, 0x1db80, v4
    dd 0x384008ff, 0x0001dc00    ; 057f0: v_or_b32_e32 v32, 0x1dc00, v4
    dd 0x4a4408ff, 0x0001dc80    ; 057f8: v_add_nc_u32_e32 v34, 0x1dc80, v4
    dd 0xbf885f9f    ; 05800: s_wait_alu depctr_va_vdst(5)
    dd 0xd9d80000, 0x02000002    ; 05804: ds_load_b64 v[2:3], v2
    dd 0xbf884f9f    ; 0580c: s_wait_alu depctr_va_vdst(4)
    dd 0xd9d80000, 0x06000006    ; 05810: ds_load_b64 v[6:7], v6
    dd 0xbf883f9f    ; 05818: s_wait_alu depctr_va_vdst(3)
    dd 0xd9d80000, 0x08000008    ; 0581c: ds_load_b64 v[8:9], v8
    dd 0xbf882f9f    ; 05824: s_wait_alu depctr_va_vdst(2)
    dd 0xd9d80000, 0x1c00001c    ; 05828: ds_load_b64 v[28:29], v28
    dd 0xbf881f9f    ; 05830: s_wait_alu depctr_va_vdst(1)
    dd 0xd9d80000, 0x20000020    ; 05834: ds_load_b64 v[32:33], v32
    dd 0xbf880f9f    ; 0583c: s_wait_alu depctr_va_vdst(0)
    dd 0xd9d80000, 0x22000022    ; 05840: ds_load_b64 v[34:35], v34
    dd 0x384808ff, 0x0001dd00    ; 05848: v_or_b32_e32 v36, 0x1dd00, v4
    dd 0xbe8800ff, 0x0001dd80    ; 05850: s_mov_b32 s8, 0x1dd80
    dd 0xbf870009    ; 05858: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf408008, 0x00040105, 0x04000026    ; 0585c: v_dual_add_nc_u32 v38, s8, v4 :: v_dual_mov_b32 v4, v5
    dd 0xbf881f9f    ; 05868: s_wait_alu depctr_va_vdst(1)
    dd 0xd9d80000, 0x24000024    ; 0586c: ds_load_b64 v[36:37], v36
    dd 0xbf880f9f    ; 05874: s_wait_alu depctr_va_vdst(0)
    dd 0xd9d80000, 0x26000026    ; 05878: ds_load_b64 v[38:39], v38
    dd 0xbfc60007    ; 05880: s_wait_dscnt 0x7
    dd 0xbf88ff9b    ; 05884: s_wait_alu depctr_vm_vsrc(6)
    dd 0xcc294002, 0x0a010102    ; 05888: v_pk_add_f32 v[2:3], v[2:3], 0 op_sel_hi:[1,0]
    dd 0xbfc60006    ; 05890: s_wait_dscnt 0x6
    dd 0xbf8700a1    ; 05894: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xcc294002, 0x1a020d02    ; 05898: v_pk_add_f32 v[2:3], v[2:3], v[6:7]
    dd 0xbfc60005    ; 058a0: s_wait_dscnt 0x5
    dd 0xcc294002, 0x1a021102    ; 058a4: v_pk_add_f32 v[2:3], v[2:3], v[8:9]
    dd 0xbfc60004    ; 058ac: s_wait_dscnt 0x4
    dd 0xbf8700a1    ; 058b0: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xcc294002, 0x1a023902    ; 058b4: v_pk_add_f32 v[2:3], v[2:3], v[28:29]
    dd 0xbfc60003    ; 058bc: s_wait_dscnt 0x3
    dd 0xcc294002, 0x1a024102    ; 058c0: v_pk_add_f32 v[2:3], v[2:3], v[32:33]
    dd 0xbfc60002    ; 058c8: s_wait_dscnt 0x2
    dd 0xbf8700a1    ; 058cc: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xcc294002, 0x1a024502    ; 058d0: v_pk_add_f32 v[2:3], v[2:3], v[34:35]
    dd 0xbfc60001    ; 058d8: s_wait_dscnt 0x1
    dd 0xcc294002, 0x1a024902    ; 058dc: v_pk_add_f32 v[2:3], v[2:3], v[36:37]
    dd 0xbfc60000    ; 058e4: s_wait_dscnt 0x0
    dd 0xbf870001    ; 058e8: s_delay_alu instid0(VALU_DEP_1)
    dd 0xcc294002, 0x1a024d02    ; 058ec: v_pk_add_f32 v[2:3], v[2:3], v[38:39]
    dd 0x8c7e057e    ; 058f4: s_or_b32 exec_lo, exec_lo, s5
    dd 0xbf8700b9    ; 058f8: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(VALU_DEP_1)
    dd 0x8c7e047e    ; 058fc: s_or_b32 exec_lo, exec_lo, s4
    dd 0x38020245    ; 05900: v_or_b32_e32 v1, s69, v1
    dd 0xbe84007e    ; 05904: s_mov_b32 s4, exec_lo
    dd 0x7d880248    ; 05908: v_cmpx_gt_i32_e32 s72, v1
    dd 0xbfa50012    ; 0590c: s_cbranch_execz 18
    dd 0xf4102200, 0xf80000a8    ; 05910: s_load_b64 s[8:9], s[0:1], 0xa8 nv
    dd 0x300c3684    ; 05918: v_lshlrev_b32_e32 v6, 4, v27
    dd 0x840a8746    ; 0591c: s_lshl_b32 s10, s70, 7
    dd 0x7e0e0280    ; 05920: v_mov_b32_e32 v7, 0
    dd 0xbe8b0080    ; 05924: s_mov_b32 s11, 0
    dd 0xbfc70000    ; 05928: s_wait_kmcnt 0x0
    dd 0xbf88ff97    ; 0592c: s_wait_alu depctr_vm_vsrc(5)
    dd 0xd6fa0008, 0x0021ff01, 0x00002800    ; 05930: v_mad_nc_u64_u32 v[8:9], v1, 0x2800, s[8:9]
    dd 0xbf870091    ; 0593c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x5010100a    ; 05940: v_add_nc_u64_e32 v[8:9], s[10:11], v[8:9]
    dd 0x500c0d08    ; 05944: v_add_nc_u64_e32 v[6:7], v[8:9], v[6:7]
    dd 0xbf880f9f    ; 05948: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x01000000, 0x00000006    ; 0594c: global_store_b128 v[6:7], v[2:5], off
    dd 0xbfc50000    ; 05958: s_wait_xcnt 0x0
    dd 0x8c7e047e    ; 0595c: s_or_b32 exec_lo, exec_lo, s4
    dd 0x7e660248    ; 05960: v_mov_b32_e32 v51, s72
    dd 0x8c7e037e    ; 05964: s_or_b32 exec_lo, exec_lo, s3
    dd 0xbfc10000    ; 05968: s_wait_storecnt 0x0
    dd 0xbf068080    ; 0596c: s_cmp_eq_u32 0, 0
    dd 0xbe804fc1    ; 05970: s_barrier_signal_isfirst -1
    dd 0xbf94ffff    ; 05974: s_barrier_wait 0xffff
    dd 0xbfa10001    ; 05978: s_cbranch_scc0 1
    dd 0xbe804ec3    ; 0597c: s_barrier_signal -3
    dd 0xbf94fffd    ; 05980: s_barrier_wait 0xfffd
    dd 0xee0ac07c, 0x00040000, 0x00000000    ; 05984: global_inv scope:SCOPE_SE
    dd 0xf4102100, 0xf8000078    ; 05990: s_load_b64 s[4:5], s[0:1], 0x78 nv
    dd 0xcf212080, 0x00000083, 0x35400031    ; 05998: v_dual_mov_b32 v49, 0 :: v_dual_bitop2_b32 v53, 3, v0 bitop3:0x40
    dd 0xd6560000, 0x04790247    ; 059a4: v_lshl_or_b32 v0, s71, 1, v30
    dd 0xcf208080, 0x00000080, 0x2a000032    ; 059ac: v_dual_mov_b32 v50, 0 :: v_dual_mov_b32 v42, 0
    dd 0xca100080, 0x2b2c0080    ; 059b8: v_dual_mov_b32 v43, 0 :: v_dual_mov_b32 v44, 0
    dd 0xca100080, 0x2d2e0080    ; 059c0: v_dual_mov_b32 v45, 0 :: v_dual_mov_b32 v46, 0
    dd 0xca100080, 0x2f300080    ; 059c8: v_dual_mov_b32 v47, 0 :: v_dual_mov_b32 v48, 0
    dd 0xbf88ff83    ; 059d0: s_wait_alu depctr_vm_vsrc(0)
    dd 0xca100080, 0x1b200080    ; 059d4: v_dual_mov_b32 v27, 0 :: v_dual_mov_b32 v32, 0
    dd 0xf4102200, 0xf80000a8    ; 059dc: s_load_b64 s[8:9], s[0:1], 0xa8 nv
    dd 0xca100080, 0x21220080    ; 059e4: v_dual_mov_b32 v33, 0 :: v_dual_mov_b32 v34, 0
    dd 0xca100080, 0x23240080    ; 059ec: v_dual_mov_b32 v35, 0 :: v_dual_mov_b32 v36, 0
    dd 0x7e4a0280    ; 059f4: v_mov_b32_e32 v37, 0
    dd 0x848a8122    ; 059f8: s_lshl_b64 s[10:11], s[34:35], 1
    dd 0x7e4c0280    ; 059fc: v_mov_b32_e32 v38, 0
    dd 0x960c9447    ; 05a00: s_mul_i32 s12, s71, 20
    dd 0x7e4e0280    ; 05a04: v_mov_b32_e32 v39, 0
    dd 0x8b037e12    ; 05a08: s_and_b32 s3, s18, exec_lo
    dd 0x7e500280    ; 05a0c: v_mov_b32_e32 v40, 0
    dd 0x98038384    ; 05a10: s_cselect_b32 s3, 4, 3
    dd 0x7e520280    ; 05a14: v_mov_b32_e32 v41, 0
    dd 0x8b0d7e35    ; 05a18: s_and_b32 s13, s53, exec_lo
    dd 0x7e6c0280    ; 05a1c: v_mov_b32_e32 v54, 0
    dd 0x98038203    ; 05a20: s_cselect_b32 s3, s3, 2
    dd 0x7e0e0280    ; 05a24: v_mov_b32_e32 v7, 0
    dd 0x8b0d7e37    ; 05a28: s_and_b32 s13, s55, exec_lo
    dd 0x7e6e0280    ; 05a2c: v_mov_b32_e32 v55, 0
    dd 0x98038103    ; 05a30: s_cselect_b32 s3, s3, 1
    dd 0xd60b0002, 0x01191500    ; 05a34: v_mad_u32_u24 v2, v0, 10, s70
    dd 0x810d460c    ; 05a3c: s_add_co_i32 s13, s12, s70
    dd 0x7c986a03    ; 05a40: v_cmp_gt_u32_e32 vcc_lo, s3, v53
    dd 0xbf0a900d    ; 05a44: s_cmp_lt_u32 s13, 16
    dd 0xbfc70000    ; 05a48: s_wait_kmcnt 0x0
    dd 0xa9840a04    ; 05a4c: s_add_nc_u64 s[4:5], s[4:5], s[10:11]
    dd 0xd44c0003, 0x02020490    ; 05a50: v_cmp_gt_u32_e64 s3, 16, v2
    dd 0x50009c04    ; 05a58: v_add_nc_u64_e32 v[0:1], s[4:5], v[78:79]
    dd 0x4a680445    ; 05a5c: v_add_nc_u32_e32 v52, s69, v2
    dd 0x980580c1    ; 05a60: s_cselect_b32 s5, -1, 0
    dd 0x02086a80    ; 05a64: v_cndmask_b32_e32 v4, 0, v53, vcc_lo
    dd 0x8c044645    ; 05a68: s_or_b32 s4, s69, s70
    dd 0xbf881f9f    ; 05a6c: s_wait_alu depctr_va_vdst(1)
    dd 0xee05c07c, 0x00000000, 0x00000000    ; 05a70: global_load_b128 v[0:3], v[0:1], off
    dd 0x7c826734    ; 05a7c: v_cmp_lt_i32_e32 vcc_lo, v52, v51
    dd 0x81040c04    ; 05a80: s_add_co_i32 s4, s4, s12
    dd 0x4a080836    ; 05a84: v_add_nc_u32_e32 v4, s54, v4
    dd 0xd4410004, 0x02026604    ; 05a88: v_cmp_lt_i32_e64 s4, s4, v51
    dd 0x8b0a6a03    ; 05a90: s_and_b32 s10, s3, vcc_lo
    dd 0xd6fb0004, 0x0021ff04, 0x00002800    ; 05a94: v_mad_nc_i64_i32 v[4:5], v4, 0x2800, s[8:9]
    dd 0x8b0b0405    ; 05aa0: s_and_b32 s11, s5, s4
    dd 0xbf880f9f    ; 05aa4: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850009    ; 05aa8: s_clause 0x9
    dd 0xee05007c, 0x0000001c, 0x00000404    ; 05aac: global_load_b32 v28, v[4:5], off offset:4
    dd 0xee05007c, 0x00000046, 0x00008404    ; 05ab8: global_load_b32 v70, v[4:5], off offset:132
    dd 0xee05007c, 0x00000045, 0x00010404    ; 05ac4: global_load_b32 v69, v[4:5], off offset:260
    dd 0xee05007c, 0x00000008, 0x00018404    ; 05ad0: global_load_b32 v8, v[4:5], off offset:388
    dd 0xee05007c, 0x00000009, 0x00020404    ; 05adc: global_load_b32 v9, v[4:5], off offset:516
    dd 0xee05007c, 0x00000044, 0x00028404    ; 05ae8: global_load_b32 v68, v[4:5], off offset:644
    dd 0xee05007c, 0x00000040, 0x00030404    ; 05af4: global_load_b32 v64, v[4:5], off offset:772
    dd 0xee05007c, 0x00000041, 0x00038404    ; 05b00: global_load_b32 v65, v[4:5], off offset:900
    dd 0xee05007c, 0x00000042, 0x00040404    ; 05b0c: global_load_b32 v66, v[4:5], off offset:1028
    dd 0xee05007c, 0x00000043, 0x00048404    ; 05b18: global_load_b32 v67, v[4:5], off offset:1156
    dd 0xbfc50000    ; 05b24: s_wait_xcnt 0x0
    dd 0xbe83200b    ; 05b28: s_and_saveexec_b32 s3, s11
    dd 0xbfa500b8    ; 05b2c: s_cbranch_execz 184
    dd 0xca100080, 0x31320080    ; 05b30: v_dual_mov_b32 v49, 0 :: v_dual_mov_b32 v50, 0
    dd 0xca100080, 0x2a2a0080    ; 05b38: v_dual_mov_b32 v42, 0 :: v_dual_mov_b32 v43, 0
    dd 0xca100080, 0x2c2c0080    ; 05b40: v_dual_mov_b32 v44, 0 :: v_dual_mov_b32 v45, 0
    dd 0xca100080, 0x2e2e0080    ; 05b48: v_dual_mov_b32 v46, 0 :: v_dual_mov_b32 v47, 0
    dd 0xca100080, 0x301a0080    ; 05b50: v_dual_mov_b32 v48, 0 :: v_dual_mov_b32 v27, 0
    dd 0xca100080, 0x20200080    ; 05b58: v_dual_mov_b32 v32, 0 :: v_dual_mov_b32 v33, 0
    dd 0xca100080, 0x22220080    ; 05b60: v_dual_mov_b32 v34, 0 :: v_dual_mov_b32 v35, 0
    dd 0xca100080, 0x24240080    ; 05b68: v_dual_mov_b32 v36, 0 :: v_dual_mov_b32 v37, 0
    dd 0xca100080, 0x26260080    ; 05b70: v_dual_mov_b32 v38, 0 :: v_dual_mov_b32 v39, 0
    dd 0xca100080, 0x28280080    ; 05b78: v_dual_mov_b32 v40, 0 :: v_dual_mov_b32 v41, 0
    dd 0x7e6e0280    ; 05b80: v_mov_b32_e32 v55, 0
    dd 0xbe84200a    ; 05b84: s_and_saveexec_b32 s4, s10
    dd 0xbfa50090    ; 05b88: s_cbranch_execz 144
    dd 0xbf88ff83    ; 05b8c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd6fa0004, 0x0021ff34, 0x00002800    ; 05b90: v_mad_nc_u64_u32 v[4:5], v52, 0x2800, s[8:9]
    dd 0x7e360280    ; 05b9c: v_mov_b32_e32 v27, 0
    dd 0xbf870191    ; 05ba0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xca10011b, 0x302e011b    ; 05ba4: v_dual_mov_b32 v48, v27 :: v_dual_mov_b32 v47, v27
    dd 0x500c3504    ; 05bac: v_add_nc_u64_e32 v[6:7], v[4:5], v[26:27]
    dd 0xca10011b, 0x2e2c011b    ; 05bb0: v_dual_mov_b32 v46, v27 :: v_dual_mov_b32 v45, v27
    dd 0xca10011b, 0x2c2a011b    ; 05bb8: v_dual_mov_b32 v44, v27 :: v_dual_mov_b32 v43, v27
    dd 0x7e54031b    ; 05bc0: v_mov_b32_e32 v42, v27
    dd 0xbf883f9f    ; 05bc4: s_wait_alu depctr_va_vdst(3)
    dd 0xbf850009    ; 05bc8: s_clause 0x9
    dd 0xee05007c, 0x00000029, 0x00003006    ; 05bcc: global_load_b32 v41, v[6:7], off offset:48
    dd 0xee05007c, 0x00000028, 0x0000b006    ; 05bd8: global_load_b32 v40, v[6:7], off offset:176
    dd 0xee05007c, 0x00000027, 0x00013006    ; 05be4: global_load_b32 v39, v[6:7], off offset:304
    dd 0xee05007c, 0x00000026, 0x0001b006    ; 05bf0: global_load_b32 v38, v[6:7], off offset:432
    dd 0xee05007c, 0x00000025, 0x00023006    ; 05bfc: global_load_b32 v37, v[6:7], off offset:560
    dd 0xee05007c, 0x00000024, 0x0002b006    ; 05c08: global_load_b32 v36, v[6:7], off offset:688
    dd 0xee05007c, 0x00000023, 0x00033006    ; 05c14: global_load_b32 v35, v[6:7], off offset:816
    dd 0xee05007c, 0x00000022, 0x0003b006    ; 05c20: global_load_b32 v34, v[6:7], off offset:944
    dd 0xee05007c, 0x00000021, 0x00043006    ; 05c2c: global_load_b32 v33, v[6:7], off offset:1072
    dd 0xee05007c, 0x00000020, 0x0004b006    ; 05c38: global_load_b32 v32, v[6:7], off offset:1200
    dd 0xca10011b, 0x3230011b    ; 05c44: v_dual_mov_b32 v50, v27 :: v_dual_mov_b32 v49, v27
    dd 0xbfc50000    ; 05c4c: s_wait_xcnt 0x0
    dd 0xbe852002    ; 05c50: s_and_saveexec_b32 s5, s2
    dd 0xbfa50020    ; 05c54: s_cbranch_execz 32
    dd 0xbf880f9f    ; 05c58: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850009    ; 05c5c: s_clause 0x9
    dd 0xee05007c, 0x0000001b, 0x00001006    ; 05c60: global_load_b32 v27, v[6:7], off offset:16
    dd 0xee05007c, 0x00000030, 0x00009006    ; 05c6c: global_load_b32 v48, v[6:7], off offset:144
    dd 0xee05007c, 0x0000002f, 0x00011006    ; 05c78: global_load_b32 v47, v[6:7], off offset:272
    dd 0xee05007c, 0x0000002e, 0x00019006    ; 05c84: global_load_b32 v46, v[6:7], off offset:400
    dd 0xee05007c, 0x0000002d, 0x00021006    ; 05c90: global_load_b32 v45, v[6:7], off offset:528
    dd 0xee05007c, 0x0000002c, 0x00029006    ; 05c9c: global_load_b32 v44, v[6:7], off offset:656
    dd 0xee05007c, 0x0000002b, 0x00031006    ; 05ca8: global_load_b32 v43, v[6:7], off offset:784
    dd 0xee05007c, 0x0000002a, 0x00039006    ; 05cb4: global_load_b32 v42, v[6:7], off offset:912
    dd 0xee05007c, 0x00000032, 0x00041006    ; 05cc0: global_load_b32 v50, v[6:7], off offset:1040
    dd 0xee05007c, 0x00000031, 0x00049006    ; 05ccc: global_load_b32 v49, v[6:7], off offset:1168
    dd 0xbfc50000    ; 05cd8: s_wait_xcnt 0x0
    dd 0x8c7e057e    ; 05cdc: s_or_b32 exec_lo, exec_lo, s5
    dd 0xbf88ff83    ; 05ce0: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf850009    ; 05ce4: s_clause 0x9
    dd 0xee05007c, 0x00000006, 0x00000004    ; 05ce8: global_load_b32 v6, v[4:5], off
    dd 0xee05007c, 0x00000007, 0x00008004    ; 05cf4: global_load_b32 v7, v[4:5], off offset:128
    dd 0xee05007c, 0x0000001d, 0x00010004    ; 05d00: global_load_b32 v29, v[4:5], off offset:256
    dd 0xee05007c, 0x00000036, 0x00018004    ; 05d0c: global_load_b32 v54, v[4:5], off offset:384
    dd 0xee05007c, 0x00000037, 0x00020004    ; 05d18: global_load_b32 v55, v[4:5], off offset:512
    dd 0xee05007c, 0x00000038, 0x00028004    ; 05d24: global_load_b32 v56, v[4:5], off offset:640
    dd 0xee05007c, 0x00000039, 0x00030004    ; 05d30: global_load_b32 v57, v[4:5], off offset:768
    dd 0xee05007c, 0x0000003a, 0x00038004    ; 05d3c: global_load_b32 v58, v[4:5], off offset:896
    dd 0xee05007c, 0x0000003b, 0x00040004    ; 05d48: global_load_b32 v59, v[4:5], off offset:1024
    dd 0xee05007c, 0x0000003c, 0x00048004    ; 05d54: global_load_b32 v60, v[4:5], off offset:1152
    dd 0xbfc00009    ; 05d60: s_wait_loadcnt 0x9
    dd 0x060c0c80    ; 05d64: v_add_f32_e32 v6, 0, v6
    dd 0xbfc00008    ; 05d68: s_wait_loadcnt 0x8
    dd 0xbf8700a1    ; 05d6c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x060c0d07    ; 05d70: v_add_f32_e32 v6, v7, v6
    dd 0xbfc00007    ; 05d74: s_wait_loadcnt 0x7
    dd 0x060c0d1d    ; 05d78: v_add_f32_e32 v6, v29, v6
    dd 0xbfc00006    ; 05d7c: s_wait_loadcnt 0x6
    dd 0xbf8700a1    ; 05d80: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x060c0d36    ; 05d84: v_add_f32_e32 v6, v54, v6
    dd 0xbfc00005    ; 05d88: s_wait_loadcnt 0x5
    dd 0x060c0d37    ; 05d8c: v_add_f32_e32 v6, v55, v6
    dd 0xbfc00004    ; 05d90: s_wait_loadcnt 0x4
    dd 0xbf8700a1    ; 05d94: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x060c0d38    ; 05d98: v_add_f32_e32 v6, v56, v6
    dd 0xbfc00003    ; 05d9c: s_wait_loadcnt 0x3
    dd 0x060c0d39    ; 05da0: v_add_f32_e32 v6, v57, v6
    dd 0xbfc00002    ; 05da4: s_wait_loadcnt 0x2
    dd 0xbf8700a1    ; 05da8: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x060c0d3a    ; 05dac: v_add_f32_e32 v6, v58, v6
    dd 0xbfc00001    ; 05db0: s_wait_loadcnt 0x1
    dd 0x060c0d3b    ; 05db4: v_add_f32_e32 v6, v59, v6
    dd 0xbfc00000    ; 05db8: s_wait_loadcnt 0x0
    dd 0xbf870091    ; 05dbc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x060c0d3c    ; 05dc0: v_add_f32_e32 v6, v60, v6
    dd 0x106e0cff, 0x384ccccd    ; 05dc4: v_mul_f32_e32 v55, 0x384ccccd, v6
    dd 0x8c7e047e    ; 05dcc: s_or_b32 exec_lo, exec_lo, s4
    dd 0xf4104300, 0xf8000068    ; 05dd0: s_load_b128 s[12:15], s[0:1], 0x68 nv
    dd 0x7e3a0280    ; 05dd8: v_mov_b32_e32 v29, 0
    dd 0xbfc70000    ; 05ddc: s_wait_kmcnt 0x0
    dd 0xbf88af9f    ; 05de0: s_wait_alu depctr_va_vdst(10)
    dd 0xee05000c, 0x00010007, 0x0000201f    ; 05de4: global_load_b32 v7, v31, s[12:13] offset:32 scale_offset
    dd 0xbf888f9f    ; 05df0: s_wait_alu depctr_va_vdst(8)
    dd 0xee05000c, 0x00010036, 0x0000001f    ; 05df4: global_load_b32 v54, v31, s[12:13] scale_offset
    dd 0xbf880f8b    ; 05e00: s_wait_alu depctr_va_vdst(0) depctr_vm_vsrc(2)
    dd 0xee05800e, 0x00000004, 0x0000001d    ; 05e04: global_load_b96 v[4:6], v29, s[14:15]
    dd 0xbfc50000    ; 05e10: s_wait_xcnt 0x0
    dd 0x8c7e037e    ; 05e14: s_or_b32 exec_lo, exec_lo, s3
    dd 0xbfc00000    ; 05e18: s_wait_loadcnt 0x0
    dd 0xbf068080    ; 05e1c: s_cmp_eq_u32 0, 0
    dd 0xbe804fc1    ; 05e20: s_barrier_signal_isfirst -1
    dd 0xbf94ffff    ; 05e24: s_barrier_wait 0xffff
    dd 0xbfa10001    ; 05e28: s_cbranch_scc0 1
    dd 0xbe804ec3    ; 05e2c: s_barrier_signal -3
    dd 0xbf94fffd    ; 05e30: s_barrier_wait 0xfffd
    dd 0xbfc00009    ; 05e34: s_wait_loadcnt 0x9
    dd 0x068e3880    ; 05e38: v_add_f32_e32 v71, 0, v28
    dd 0xbf88ff83    ; 05e3c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xca220080, 0x1d1cc883    ; 05e40: v_dual_mov_b32 v29, 0 :: v_dual_lshlrev_b32 v28, 3, v100
    dd 0xbe8300ff, 0xffff0000    ; 05e48: s_mov_b32 s3, 0xffff0000
    dd 0xbf8704a9    ; 05e50: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x00000003, 0x39400038    ; 05e54: v_dual_lshlrev_b32 v56, 16, v0 :: v_dual_bitop2_b32 v57, s3, v0 bitop3:0x40
    dd 0xbe8300ff, 0xffff0000    ; 05e60: s_mov_b32 s3, 0xffff0000
    dd 0xcf452090, 0x00010003, 0x3b40013a    ; 05e68: v_dual_lshlrev_b32 v58, 16, v1 :: v_dual_bitop2_b32 v59, s3, v1 bitop3:0x40
    dd 0xbe8300ff, 0xffff0000    ; 05e74: s_mov_b32 s3, 0xffff0000
    dd 0xbf8704a9    ; 05e7c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x00020003, 0x3d40023c    ; 05e80: v_dual_lshlrev_b32 v60, 16, v2 :: v_dual_bitop2_b32 v61, s3, v2 bitop3:0x40
    dd 0xbe8300ff, 0xffff0000    ; 05e8c: s_mov_b32 s3, 0xffff0000
    dd 0xcf452090, 0x00030003, 0x3f40033e    ; 05e94: v_dual_lshlrev_b32 v62, 16, v3 :: v_dual_bitop2_b32 v63, s3, v3 bitop3:0x40
    dd 0xbfc00008    ; 05ea0: s_wait_loadcnt 0x8
    dd 0x068c8f46    ; 05ea4: v_add_f32_e32 v70, v70, v71
    dd 0xbf850001    ; 05ea8: s_clause 0x1
    dd 0xf4102100, 0xf8000098    ; 05eac: s_load_b64 s[4:5], s[0:1], 0x98 nv
    dd 0xf4100300, 0xf80000c0    ; 05eb4: s_load_b32 s12, s[0:1], 0xc0 nv
    dd 0xa9882e08    ; 05ebc: s_add_nc_u64 s[8:9], s[8:9], s[46:47]
    dd 0xbfc00007    ; 05ec0: s_wait_loadcnt 0x7
    dd 0x068a8d45    ; 05ec4: v_add_f32_e32 v69, v69, v70
    dd 0x8b037e44    ; 05ec8: s_and_b32 s3, s68, exec_lo
    dd 0xbfc00006    ; 05ecc: s_wait_loadcnt 0x6
    dd 0xbf8700a1    ; 05ed0: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x06108b08    ; 05ed4: v_add_f32_e32 v8, v8, v69
    dd 0xbfc00005    ; 05ed8: s_wait_loadcnt 0x5
    dd 0x06101109    ; 05edc: v_add_f32_e32 v8, v9, v8
    dd 0xbfc00004    ; 05ee0: s_wait_loadcnt 0x4
    dd 0xbf8704b1    ; 05ee4: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0x06881144    ; 05ee8: v_add_f32_e32 v68, v68, v8
    dd 0xbfc70000    ; 05eec: s_wait_kmcnt 0x0
    dd 0xa9842204    ; 05ef0: s_add_nc_u64 s[4:5], s[4:5], s[34:35]
    dd 0x50103804    ; 05ef4: v_add_nc_u64_e32 v[8:9], s[4:5], v[28:29]
    dd 0xbfc00003    ; 05ef8: s_wait_loadcnt 0x3
    dd 0x06388940    ; 05efc: v_add_f32_e32 v28, v64, v68
    dd 0xbfc00002    ; 05f00: s_wait_loadcnt 0x2
    dd 0xbf8700a1    ; 05f04: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x06383941    ; 05f08: v_add_f32_e32 v28, v65, v28
    dd 0xbfc00001    ; 05f0c: s_wait_loadcnt 0x1
    dd 0x06383942    ; 05f10: v_add_f32_e32 v28, v66, v28
    dd 0xbfc00000    ; 05f14: s_wait_loadcnt 0x0
    dd 0xbf870091    ; 05f18: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06383943    ; 05f1c: v_add_f32_e32 v28, v67, v28
    dd 0x103838ff, 0x394ccccd    ; 05f20: v_mul_f32_e32 v28, 0x394ccccd, v28
    dd 0xbf870091    ; 05f28: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x0638380c    ; 05f2c: v_add_f32_e32 v28, s12, v28
    dd 0x7c2838ff, 0x0f800000    ; 05f30: v_cmp_gt_f32_e32 vcc_lo, 0xf800000, v28
    dd 0x108038ff, 0x4f800000    ; 05f38: v_mul_f32_e32 v64, 0x4f800000, v28
    dd 0xbf870091    ; 05f40: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x0238811c    ; 05f44: v_cndmask_b32_e32 v28, v28, v64, vcc_lo
    dd 0x7e80671c    ; 05f48: v_sqrt_f32_e32 v64, v28
    dd 0xd47e0003, 0x0201ff1c, 0x00000260    ; 05f4c: v_cmp_class_f32_e64 s3, v28, 0x260
    dd 0xbf870095    ; 05f58: s_delay_alu instid0(TRANS32_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf4100c1, 0x00400081, 0x42004041    ; 05f5c: v_dual_add_nc_u32 v65, -1, v64 :: v_dual_add_nc_u32 v66, 1, v64
    dd 0xcf4d3141, 0x1c401342, 0x441c4043    ; 05f68: v_dual_fma_f32 v67, -v65, v64, v28 :: v_dual_fma_f32 v68, -v66, v64, v28
    dd 0xbf870111    ; 05f74: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd4160004, 0x02028680    ; 05f78: v_cmp_ge_f32_e64 s4, 0, v67
    dd 0xd4110005, 0x02028880    ; 05f80: v_cmp_lt_f32_e64 s5, 0, v68
    dd 0xbf870092    ; 05f88: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010040, 0x00128340    ; 05f8c: v_cndmask_b32_e64 v64, v64, v65, s4
    dd 0xd5010040, 0x00168540    ; 05f94: v_cndmask_b32_e64 v64, v64, v66, s5
    dd 0xbf870091    ; 05f9c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x108280ff, 0x37800000    ; 05fa0: v_mul_f32_e32 v65, 0x37800000, v64
    dd 0x02808340    ; 05fa8: v_cndmask_b32_e32 v64, v64, v65, vcc_lo
    dd 0xbf870091    ; 05fac: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501001c, 0x000e3940    ; 05fb0: v_cndmask_b32_e64 v28, v64, v28, s3
    dd 0xd6fc7c40, 0x03ca391c    ; 05fb8: v_div_scale_f32 v64, null, v28, v28, 1.0
    dd 0xd6fc6a41, 0x03ca38f2    ; 05fc0: v_div_scale_f32 v65, vcc_lo, 1.0, v28, 1.0
    dd 0xbf8702a2    ; 05fc8: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(TRANS32_DEP_1)
    dd 0x7e845540    ; 05fcc: v_rcp_f32_e32 v66, v64
    dd 0x7e000000    ; 05fd0: v_nop
    dd 0xd6130043, 0x23ca8540    ; 05fd4: v_fma_f32 v67, -v64, v66, 1.0
    dd 0xbf870091    ; 05fdc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x56848543    ; 05fe0: v_fmac_f32_e32 v66, v67, v66
    dd 0x10868541    ; 05fe4: v_mul_f32_e32 v67, v65, v66
    dd 0xbf870091    ; 05fe8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6130044, 0x25068740    ; 05fec: v_fma_f32 v68, -v64, v67, v65
    dd 0x56868544    ; 05ff4: v_fmac_f32_e32 v67, v68, v66
    dd 0xbf870091    ; 05ff8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6130040, 0x25068740    ; 05ffc: v_fma_f32 v64, -v64, v67, v65
    dd 0xd6370040, 0x050e8540    ; 06004: v_div_fmas_f32 v64, v64, v66, v67
    dd 0xbf870091    ; 0600c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd627001c, 0x03ca3940    ; 06010: v_div_fixup_f32 v28, v64, v28, 1.0
    dd 0x7e8402fa, 0xff00001c    ; 06018: v_mov_b32_dpp v66, v28 quad_perm:[0,0,0,0] row_mask:0xf bank_mask:0xf
    dd 0x7e8202fa, 0xff00551c    ; 06020: v_mov_b32_dpp v65, v28 quad_perm:[1,1,1,1] row_mask:0xf bank_mask:0xf
    dd 0x7e8002fa, 0xff00aa1c    ; 06028: v_mov_b32_dpp v64, v28 quad_perm:[2,2,2,2] row_mask:0xf bank_mask:0xf
    dd 0x7e3802fa, 0xff00ff1c    ; 06030: v_mov_b32_dpp v28, v28 quad_perm:[3,3,3,3] row_mask:0xf bank_mask:0xf
    dd 0xbf870004    ; 06038: s_delay_alu instid0(VALU_DEP_4)
    dd 0xcc3d0043, 0x8a02850a    ; 0603c: v_fma_mix_f32_bf16 v67, v10, v66, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d080a, 0x8a02850a    ; 06044: v_fma_mix_f32_bf16 v10, v10, v66, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d0044, 0x8a02850b    ; 0604c: v_fma_mix_f32_bf16 v68, v11, v66, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d080b, 0x8a02850b    ; 06054: v_fma_mix_f32_bf16 v11, v11, v66, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d0045, 0x8a02850c    ; 0605c: v_fma_mix_f32_bf16 v69, v12, v66, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d080c, 0x8a02850c    ; 06064: v_fma_mix_f32_bf16 v12, v12, v66, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d0046, 0x8a02850d    ; 0606c: v_fma_mix_f32_bf16 v70, v13, v66, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d080d, 0x8a02850d    ; 06074: v_fma_mix_f32_bf16 v13, v13, v66, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d0042, 0x8a028700    ; 0607c: v_fma_mix_f32_bf16 v66, v0, v67, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d0800, 0x8a021500    ; 06084: v_fma_mix_f32_bf16 v0, v0, v10, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d000a, 0x8a028901    ; 0608c: v_fma_mix_f32_bf16 v10, v1, v68, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d0801, 0x8a021701    ; 06094: v_fma_mix_f32_bf16 v1, v1, v11, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d000b, 0x8a028b02    ; 0609c: v_fma_mix_f32_bf16 v11, v2, v69, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d0802, 0x8a021902    ; 060a4: v_fma_mix_f32_bf16 v2, v2, v12, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d000c, 0x8a028d03    ; 060ac: v_fma_mix_f32_bf16 v12, v3, v70, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d0803, 0x8a021b03    ; 060b4: v_fma_mix_f32_bf16 v3, v3, v13, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xd76d0000, 0x02020142    ; 060bc: v_cvt_pk_bf16_f32 v0, v66, v0
    dd 0xd76d0001, 0x0202030a    ; 060c4: v_cvt_pk_bf16_f32 v1, v10, v1
    dd 0xd76d0002, 0x0202050b    ; 060cc: v_cvt_pk_bf16_f32 v2, v11, v2
    dd 0xbf8704a4    ; 060d4: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xd76d0003, 0x0202070c    ; 060d8: v_cvt_pk_bf16_f32 v3, v12, v3
    dd 0xbe8300ff, 0xffff0000    ; 060e0: s_mov_b32 s3, 0xffff0000
    dd 0xcf452090, 0x00000003, 0x0c40000b    ; 060e8: v_dual_lshlrev_b32 v11, 16, v0 :: v_dual_bitop2_b32 v12, s3, v0 bitop3:0x40
    dd 0xbe8300ff, 0xffff0000    ; 060f4: s_mov_b32 s3, 0xffff0000
    dd 0xbf8704a9    ; 060fc: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x00010003, 0x4240010d    ; 06100: v_dual_lshlrev_b32 v13, 16, v1 :: v_dual_bitop2_b32 v66, s3, v1 bitop3:0x40
    dd 0xbe8300ff, 0xffff0000    ; 0610c: s_mov_b32 s3, 0xffff0000
    dd 0xcf452090, 0x00020003, 0x44400243    ; 06114: v_dual_lshlrev_b32 v67, 16, v2 :: v_dual_bitop2_b32 v68, s3, v2 bitop3:0x40
    dd 0xbe8300ff, 0xffff0000    ; 06120: s_mov_b32 s3, 0xffff0000
    dd 0xbf8700a9    ; 06128: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xcf452090, 0x00030003, 0x45400346    ; 0612c: v_dual_lshlrev_b32 v70, 16, v3 :: v_dual_bitop2_b32 v69, s3, v3 bitop3:0x40
    dd 0xd62a030a, 0x0202190b    ; 06138: v_max3_num_f32 v10, |v11|, |v12|, 0
    dd 0xd62a060a, 0x050a1b0a    ; 06140: v_max3_num_f32 v10, v10, |v13|, |v66|
    dd 0xbf870091    ; 06148: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd62a060a, 0x0512870a    ; 0614c: v_max3_num_f32 v10, v10, |v67|, |v68|
    dd 0xd62a060a, 0x05168d0a    ; 06154: v_max3_num_f32 v10, v10, |v70|, |v69|
    dd 0xbf8700c1    ; 0615c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_1)
    dd 0x7e8e02fa, 0xff00000a    ; 06160: v_mov_b32_dpp v71, v10 quad_perm:[0,0,0,0] row_mask:0xf bank_mask:0xf
    dd 0x7e9002fa, 0xff00550a    ; 06168: v_mov_b32_dpp v72, v10 quad_perm:[1,1,1,1] row_mask:0xf bank_mask:0xf
    dd 0x7e9202fa, 0xff00aa0a    ; 06170: v_mov_b32_dpp v73, v10 quad_perm:[2,2,2,2] row_mask:0xf bank_mask:0xf
    dd 0x7e1402fa, 0xff00ff0a    ; 06178: v_mov_b32_dpp v10, v10 quad_perm:[3,3,3,3] row_mask:0xf bank_mask:0xf
    dd 0xca949147, 0x470a1549    ; 06180: v_dual_max_num_f32 v71, v71, v72 :: v_dual_max_num_f32 v10, v73, v10
    dd 0xbf870091    ; 06188: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd62a000a, 0x03fe1547, 0x38d1b717    ; 0618c: v_max3_num_f32 v10, v71, v10, 0x38d1b717
    dd 0x101414ff, 0x3b124925    ; 06198: v_mul_f32_e32 v10, 0x3b124925, v10
    dd 0xbf870001    ; 061a0: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4a1414ff, 0x007fffff    ; 061a4: v_add_nc_u32_e32 v10, 0x7fffff, v10
    dd 0xbfa10051    ; 061ac: s_cbranch_scc0 81
    dd 0xd6fb0048, 0x0421fe36, 0x00001400    ; 061b0: v_mad_nc_i64_i32 v[72:73], s54, 0x1400, v[8:9]
    dd 0xbf8701b2    ; 061bc: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(VALU_DEP_3)
    dd 0x368e14ff, 0xff800000    ; 061c0: v_and_b32_e32 v71, 0xff800000, v10
    dd 0x7f98399d    ; 061c8: v_mov_b16_e32 v76.h, v29.h
    dd 0x36943aff, 0xffff0000    ; 061cc: v_and_b32_e32 v74, 0xffff0000, v29
    dd 0x4c9a8eff, 0x7f000000    ; 061d4: v_sub_nc_u32_e32 v77, 0x7f000000, v71
    dd 0xbf8700a2    ; 061dc: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x7e3a394a    ; 061e0: v_mov_b16_e32 v29.l, v74.l
    dd 0xbe8300ff, 0xc3e00000    ; 061e4: s_mov_b32 s3, 0xc3e00000
    dd 0xd644004b, 0x03fe951d, 0x07060100    ; 061ec: v_perm_b32 v75, v29, v74, 0x7060100
    dd 0xa9842c08    ; 061f8: s_add_nc_u64 s[4:5], s[8:9], s[44:45]
    dd 0x10a09b46    ; 061fc: v_mul_f32_e32 v80, v70, v77
    dd 0x508c9c04    ; 06200: v_add_nc_u64_e32 v[70:71], s[4:5], v[78:79]
    dd 0xcf0c3145, 0x004d0143, 0x43004d45    ; 06204: v_dual_mul_f32 v69, v69, v77 :: v_dual_mul_f32 v67, v67, v77
    dd 0xc8c69b44, 0x440c9b0d    ; 06210: v_dual_mul_f32 v68, v68, v77 :: v_dual_mul_f32 v13, v13, v77
    dd 0x10849b42    ; 06218: v_mul_f32_e32 v66, v66, v77
    dd 0xbf880f9f    ; 0621c: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x00000000, 0x00000046    ; 06220: global_store_b128 v[70:71], v[0:3], off
    dd 0xc8c69b0b, 0x0b0c9b0c    ; 0622c: v_dual_mul_f32 v11, v11, v77 :: v_dual_mul_f32 v12, v12, v77
    dd 0xd631004d, 0x03fc0750, 0x43e00000    ; 06234: v_med3_num_f32 v77, v80, s3, 0x43e00000
    dd 0xd6310045, 0x03fc0745, 0x43e00000    ; 06240: v_med3_num_f32 v69, v69, s3, 0x43e00000
    dd 0xd6310043, 0x03fc0743, 0x43e00000    ; 0624c: v_med3_num_f32 v67, v67, s3, 0x43e00000
    dd 0xd6310044, 0x03fc0744, 0x43e00000    ; 06258: v_med3_num_f32 v68, v68, s3, 0x43e00000
    dd 0xd631000d, 0x03fc070d, 0x43e00000    ; 06264: v_med3_num_f32 v13, v13, s3, 0x43e00000
    dd 0xd6310042, 0x03fc0742, 0x43e00000    ; 06270: v_med3_num_f32 v66, v66, s3, 0x43e00000
    dd 0xd631000b, 0x03fc070b, 0x43e00000    ; 0627c: v_med3_num_f32 v11, v11, s3, 0x43e00000
    dd 0xd631000c, 0x03fc070c, 0x43e00000    ; 06288: v_med3_num_f32 v12, v12, s3, 0x43e00000
    dd 0xd769001d, 0x02028b4d    ; 06294: v_cvt_pk_fp8_f32 v29.l, v77, v69
    dd 0xd769004b, 0x02028943    ; 0629c: v_cvt_pk_fp8_f32 v75.l, v67, v68
    dd 0x7e98394a    ; 062a4: v_mov_b16_e32 v76.l, v74.l
    dd 0xbf870194    ; 062a8: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd769004a, 0x0202190b    ; 062ac: v_cvt_pk_fp8_f32 v74.l, v11, v12
    dd 0x361696ff, 0x0000ffff    ; 062b4: v_and_b32_e32 v11, 0xffff, v75
    dd 0xbf870193    ; 062bc: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd769004c, 0x0202850d    ; 062c0: v_cvt_pk_fp8_f32 v76.l, v13, v66
    dd 0x361894ff, 0x0000ffff    ; 062c8: v_and_b32_e32 v12, 0xffff, v74
    dd 0xbf870113    ; 062d0: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd656000d, 0x042d211d    ; 062d4: v_lshl_or_b32 v13, v29, 16, v11
    dd 0xd656000c, 0x0431214c    ; 062dc: v_lshl_or_b32 v12, v76, 16, v12
    dd 0xbf880f9f    ; 062e4: s_wait_alu depctr_va_vdst(0)
    dd 0xee06c07c, 0x06000000, 0x00000048    ; 062e8: global_store_b64 v[72:73], v[12:13], off
    dd 0xbfc50001    ; 062f4: s_wait_xcnt 0x1
    dd 0xbf88ff87    ; 062f8: s_wait_alu depctr_vm_vsrc(1)
    dd 0xcc3d0000, 0x8a02830e    ; 062fc: v_fma_mix_f32_bf16 v0, v14, v65, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d0801, 0x8a02830e    ; 06304: v_fma_mix_f32_bf16 v1, v14, v65, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d0002, 0x8a02830f    ; 0630c: v_fma_mix_f32_bf16 v2, v15, v65, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d0803, 0x8a02830f    ; 06314: v_fma_mix_f32_bf16 v3, v15, v65, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d000b, 0x8a028310    ; 0631c: v_fma_mix_f32_bf16 v11, v16, v65, neg(0) op_sel_hi:[1,0,0]
    dd 0xbfc50000    ; 06324: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 06328: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcc3d080c, 0x8a028310    ; 0632c: v_fma_mix_f32_bf16 v12, v16, v65, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d000d, 0x8a028311    ; 06334: v_fma_mix_f32_bf16 v13, v17, v65, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d080e, 0x8a028311    ; 0633c: v_fma_mix_f32_bf16 v14, v17, v65, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xc8c67100, 0x00007301    ; 06344: v_dual_mul_f32 v0, v0, v56 :: v_dual_mul_f32 v1, v1, v57
    dd 0xc8c67502, 0x02027703    ; 0634c: v_dual_mul_f32 v2, v2, v58 :: v_dual_mul_f32 v3, v3, v59
    dd 0xc8c6790b, 0x0b0c7b0c    ; 06354: v_dual_mul_f32 v11, v11, v60 :: v_dual_mul_f32 v12, v12, v61
    dd 0xbf870214    ; 0635c: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xc8c67d0d, 0x0d0e7f0e    ; 06360: v_dual_mul_f32 v13, v13, v62 :: v_dual_mul_f32 v14, v14, v63
    dd 0xd76d0000, 0x02020300    ; 06368: v_cvt_pk_bf16_f32 v0, v0, v1
    dd 0xbf870214    ; 06370: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd76d0001, 0x02020702    ; 06374: v_cvt_pk_bf16_f32 v1, v2, v3
    dd 0xd76d0002, 0x0202190b    ; 0637c: v_cvt_pk_bf16_f32 v2, v11, v12
    dd 0x8b037e37    ; 06384: s_and_b32 s3, s55, exec_lo
    dd 0xd76d0003, 0x02021d0d    ; 06388: v_cvt_pk_bf16_f32 v3, v13, v14
    dd 0xbe8300ff, 0xffff0000    ; 06390: s_mov_b32 s3, 0xffff0000
    dd 0xbf8704a9    ; 06398: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x00000003, 0x0d40000c    ; 0639c: v_dual_lshlrev_b32 v12, 16, v0 :: v_dual_bitop2_b32 v13, s3, v0 bitop3:0x40
    dd 0xbe8300ff, 0xffff0000    ; 063a8: s_mov_b32 s3, 0xffff0000
    dd 0xcf452090, 0x00010003, 0x0f40010e    ; 063b0: v_dual_lshlrev_b32 v14, 16, v1 :: v_dual_bitop2_b32 v15, s3, v1 bitop3:0x40
    dd 0xbe8300ff, 0xffff0000    ; 063bc: s_mov_b32 s3, 0xffff0000
    dd 0xbf8704a9    ; 063c4: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x00020003, 0x11400210    ; 063c8: v_dual_lshlrev_b32 v16, 16, v2 :: v_dual_bitop2_b32 v17, s3, v2 bitop3:0x40
    dd 0xbe8300ff, 0xffff0000    ; 063d4: s_mov_b32 s3, 0xffff0000
    dd 0xcf452090, 0x00030003, 0x4140031d    ; 063dc: v_dual_lshlrev_b32 v29, 16, v3 :: v_dual_bitop2_b32 v65, s3, v3 bitop3:0x40
    dd 0xd62a030b, 0x02021b0c    ; 063e8: v_max3_num_f32 v11, |v12|, |v13|, 0
    dd 0xbf870091    ; 063f0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd62a060b, 0x043e1d0b    ; 063f4: v_max3_num_f32 v11, v11, |v14|, |v15|
    dd 0xd62a060b, 0x0446210b    ; 063fc: v_max3_num_f32 v11, v11, |v16|, |v17|
    dd 0xbf870091    ; 06404: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd62a060b, 0x05063b0b    ; 06408: v_max3_num_f32 v11, v11, |v29|, |v65|
    dd 0x7e8402fa, 0xff00000b    ; 06410: v_mov_b32_dpp v66, v11 quad_perm:[0,0,0,0] row_mask:0xf bank_mask:0xf
    dd 0x7e8602fa, 0xff00550b    ; 06418: v_mov_b32_dpp v67, v11 quad_perm:[1,1,1,1] row_mask:0xf bank_mask:0xf
    dd 0x7e8802fa, 0xff00aa0b    ; 06420: v_mov_b32_dpp v68, v11 quad_perm:[2,2,2,2] row_mask:0xf bank_mask:0xf
    dd 0x7e1602fa, 0xff00ff0b    ; 06428: v_mov_b32_dpp v11, v11 quad_perm:[3,3,3,3] row_mask:0xf bank_mask:0xf
    dd 0xbf870113    ; 06430: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x2c848742    ; 06434: v_max_num_f32_e32 v66, v66, v67
    dd 0x2c161744    ; 06438: v_max_num_f32_e32 v11, v68, v11
    dd 0xbf870091    ; 0643c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd62a000b, 0x03fe1742, 0x38d1b717    ; 06440: v_max3_num_f32 v11, v66, v11, 0x38d1b717
    dd 0x101616ff, 0x3b124925    ; 0644c: v_mul_f32_e32 v11, 0x3b124925, v11
    dd 0xbf870001    ; 06454: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4a1616ff, 0x007fffff    ; 06458: v_add_nc_u32_e32 v11, 0x7fffff, v11
    dd 0xbfa10056    ; 06460: s_cbranch_scc0 86
    dd 0xd6fb0042, 0x0421fe34, 0x00001400    ; 06464: v_mad_nc_i64_i32 v[66:67], s52, 0x1400, v[8:9]
    dd 0xbe8300ff, 0xff800000    ; 06470: s_mov_b32 s3, 0xff800000
    dd 0xbf870482    ; 06478: s_delay_alu instid0(VALU_DEP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf212080, 0x00000003, 0x44400b46    ; 0647c: v_dual_mov_b32 v70, 0 :: v_dual_bitop2_b32 v68, s3, v11 bitop3:0x40
    dd 0x7e8e3880    ; 06488: v_mov_b16_e32 v71.l, 0
    dd 0xbe8300ff, 0xc3e00000    ; 0648c: s_mov_b32 s3, 0xc3e00000
    dd 0xa9843008    ; 06494: s_add_nc_u64 s[4:5], s[8:9], s[48:49]
    dd 0xbf8700b2    ; 06498: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(VALU_DEP_1)
    dd 0x4c9088ff, 0x7f000000    ; 0649c: v_sub_nc_u32_e32 v72, 0x7f000000, v68
    dd 0x50889c04    ; 064a4: v_add_nc_u64_e32 v[68:69], s[4:5], v[78:79]
    dd 0x7e8c3947    ; 064a8: v_mov_b16_e32 v70.l, v71.l
    dd 0xd6440049, 0x03fe8f46, 0x07060100    ; 064ac: v_perm_b32 v73, v70, v71, 0x7060100
    dd 0xbf870004    ; 064b8: s_delay_alu instid0(VALU_DEP_4)
    dd 0x103a911d    ; 064bc: v_mul_f32_e32 v29, v29, v72
    dd 0x10829141    ; 064c0: v_mul_f32_e32 v65, v65, v72
    dd 0xbf880f9f    ; 064c4: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x00000000, 0x00000044    ; 064c8: global_store_b128 v[68:69], v[0:3], off
    dd 0xc8c69110, 0x10109111    ; 064d4: v_dual_mul_f32 v16, v16, v72 :: v_dual_mul_f32 v17, v17, v72
    dd 0xc8c6910e, 0x0e0e910f    ; 064dc: v_dual_mul_f32 v14, v14, v72 :: v_dual_mul_f32 v15, v15, v72
    dd 0xc8c6910c, 0x0c0c910d    ; 064e4: v_dual_mul_f32 v12, v12, v72 :: v_dual_mul_f32 v13, v13, v72
    dd 0xd631001d, 0x03fc071d, 0x43e00000    ; 064ec: v_med3_num_f32 v29, v29, s3, 0x43e00000
    dd 0xd6310041, 0x03fc0741, 0x43e00000    ; 064f8: v_med3_num_f32 v65, v65, s3, 0x43e00000
    dd 0xd6310010, 0x03fc0710, 0x43e00000    ; 06504: v_med3_num_f32 v16, v16, s3, 0x43e00000
    dd 0xd6310011, 0x03fc0711, 0x43e00000    ; 06510: v_med3_num_f32 v17, v17, s3, 0x43e00000
    dd 0xd631000e, 0x03fc070e, 0x43e00000    ; 0651c: v_med3_num_f32 v14, v14, s3, 0x43e00000
    dd 0xd631000f, 0x03fc070f, 0x43e00000    ; 06528: v_med3_num_f32 v15, v15, s3, 0x43e00000
    dd 0xd631000c, 0x03fc070c, 0x43e00000    ; 06534: v_med3_num_f32 v12, v12, s3, 0x43e00000
    dd 0xd631000d, 0x03fc070d, 0x43e00000    ; 06540: v_med3_num_f32 v13, v13, s3, 0x43e00000
    dd 0xd7690046, 0x0202831d    ; 0654c: v_cvt_pk_fp8_f32 v70.l, v29, v65
    dd 0xd7690049, 0x02022310    ; 06554: v_cvt_pk_fp8_f32 v73.l, v16, v17
    dd 0xbf870212    ; 0655c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd6440010, 0x03fe8f46, 0x07060100    ; 06560: v_perm_b32 v16, v70, v71, 0x7060100
    dd 0xd7690047, 0x02021b0c    ; 0656c: v_cvt_pk_fp8_f32 v71.l, v12, v13
    dd 0x7f8e39c6    ; 06574: v_mov_b16_e32 v71.h, v70.h
    dd 0xbf870214    ; 06578: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x361892ff, 0x0000ffff    ; 0657c: v_and_b32_e32 v12, 0xffff, v73
    dd 0xd7690010, 0x02021f0e    ; 06584: v_cvt_pk_fp8_f32 v16.l, v14, v15
    dd 0xbf870193    ; 0658c: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x361c8eff, 0x0000ffff    ; 06590: v_and_b32_e32 v14, 0xffff, v71
    dd 0xd656000d, 0x04312146    ; 06598: v_lshl_or_b32 v13, v70, 16, v12
    dd 0xbf870002    ; 065a0: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd656000c, 0x04392110    ; 065a4: v_lshl_or_b32 v12, v16, 16, v14
    dd 0xbf880f9f    ; 065ac: s_wait_alu depctr_va_vdst(0)
    dd 0xee06c07c, 0x06000000, 0x00000042    ; 065b0: global_store_b64 v[66:67], v[12:13], off
    dd 0xbfc50001    ; 065bc: s_wait_xcnt 0x1
    dd 0xbf88ff87    ; 065c0: s_wait_alu depctr_vm_vsrc(1)
    dd 0xcc3d0000, 0x8a028112    ; 065c4: v_fma_mix_f32_bf16 v0, v18, v64, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d0801, 0x8a028112    ; 065cc: v_fma_mix_f32_bf16 v1, v18, v64, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d0002, 0x8a028113    ; 065d4: v_fma_mix_f32_bf16 v2, v19, v64, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d0803, 0x8a028113    ; 065dc: v_fma_mix_f32_bf16 v3, v19, v64, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xbfc50000    ; 065e4: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 065e8: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcc3d000c, 0x8a028114    ; 065ec: v_fma_mix_f32_bf16 v12, v20, v64, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d080d, 0x8a028114    ; 065f4: v_fma_mix_f32_bf16 v13, v20, v64, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d000e, 0x8a028115    ; 065fc: v_fma_mix_f32_bf16 v14, v21, v64, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d080f, 0x8a028115    ; 06604: v_fma_mix_f32_bf16 v15, v21, v64, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xc8c67100, 0x00007301    ; 0660c: v_dual_mul_f32 v0, v0, v56 :: v_dual_mul_f32 v1, v1, v57
    dd 0xc8c67502, 0x02027703    ; 06614: v_dual_mul_f32 v2, v2, v58 :: v_dual_mul_f32 v3, v3, v59
    dd 0xc8c6790c, 0x0c0c7b0d    ; 0661c: v_dual_mul_f32 v12, v12, v60 :: v_dual_mul_f32 v13, v13, v61
    dd 0xbf870214    ; 06624: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xc8c67d0e, 0x0e0e7f0f    ; 06628: v_dual_mul_f32 v14, v14, v62 :: v_dual_mul_f32 v15, v15, v63
    dd 0xd76d0000, 0x02020300    ; 06630: v_cvt_pk_bf16_f32 v0, v0, v1
    dd 0xbf870214    ; 06638: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd76d0001, 0x02020702    ; 0663c: v_cvt_pk_bf16_f32 v1, v2, v3
    dd 0xd76d0002, 0x02021b0c    ; 06644: v_cvt_pk_bf16_f32 v2, v12, v13
    dd 0x8b037e35    ; 0664c: s_and_b32 s3, s53, exec_lo
    dd 0xd76d0003, 0x02021f0e    ; 06650: v_cvt_pk_bf16_f32 v3, v14, v15
    dd 0xbe8300ff, 0xffff0000    ; 06658: s_mov_b32 s3, 0xffff0000
    dd 0xbf8704a9    ; 06660: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x00000003, 0x0e40000d    ; 06664: v_dual_lshlrev_b32 v13, 16, v0 :: v_dual_bitop2_b32 v14, s3, v0 bitop3:0x40
    dd 0xbe8300ff, 0xffff0000    ; 06670: s_mov_b32 s3, 0xffff0000
    dd 0xcf452090, 0x00010003, 0x1040010f    ; 06678: v_dual_lshlrev_b32 v15, 16, v1 :: v_dual_bitop2_b32 v16, s3, v1 bitop3:0x40
    dd 0xbe8300ff, 0xffff0000    ; 06684: s_mov_b32 s3, 0xffff0000
    dd 0xbf8704a9    ; 0668c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x00020003, 0x12400211    ; 06690: v_dual_lshlrev_b32 v17, 16, v2 :: v_dual_bitop2_b32 v18, s3, v2 bitop3:0x40
    dd 0xbe8300ff, 0xffff0000    ; 0669c: s_mov_b32 s3, 0xffff0000
    dd 0xcf452090, 0x00030003, 0x14400313    ; 066a4: v_dual_lshlrev_b32 v19, 16, v3 :: v_dual_bitop2_b32 v20, s3, v3 bitop3:0x40
    dd 0xd62a030c, 0x02021d0d    ; 066b0: v_max3_num_f32 v12, |v13|, |v14|, 0
    dd 0xbf870091    ; 066b8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd62a060c, 0x04421f0c    ; 066bc: v_max3_num_f32 v12, v12, |v15|, |v16|
    dd 0xd62a060c, 0x044a230c    ; 066c4: v_max3_num_f32 v12, v12, |v17|, |v18|
    dd 0xbf870091    ; 066cc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd62a060c, 0x0452270c    ; 066d0: v_max3_num_f32 v12, v12, |v19|, |v20|
    dd 0x7e2a02fa, 0xff00000c    ; 066d8: v_mov_b32_dpp v21, v12 quad_perm:[0,0,0,0] row_mask:0xf bank_mask:0xf
    dd 0x7e3a02fa, 0xff00550c    ; 066e0: v_mov_b32_dpp v29, v12 quad_perm:[1,1,1,1] row_mask:0xf bank_mask:0xf
    dd 0x7e8002fa, 0xff00aa0c    ; 066e8: v_mov_b32_dpp v64, v12 quad_perm:[2,2,2,2] row_mask:0xf bank_mask:0xf
    dd 0x7e1802fa, 0xff00ff0c    ; 066f0: v_mov_b32_dpp v12, v12 quad_perm:[3,3,3,3] row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 066f8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xca943b15, 0x150c1940    ; 066fc: v_dual_max_num_f32 v21, v21, v29 :: v_dual_max_num_f32 v12, v64, v12
    dd 0xd62a000c, 0x03fe1915, 0x38d1b717    ; 06704: v_max3_num_f32 v12, v21, v12, 0x38d1b717
    dd 0xbf870091    ; 06710: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x101818ff, 0x3b124925    ; 06714: v_mul_f32_e32 v12, 0x3b124925, v12
    dd 0x4a1818ff, 0x007fffff    ; 0671c: v_add_nc_u32_e32 v12, 0x7fffff, v12
    dd 0xbfa10056    ; 06724: s_cbranch_scc0 86
    dd 0xd6fb0040, 0x0421fe3e, 0x00001400    ; 06728: v_mad_nc_i64_i32 v[64:65], s62, 0x1400, v[8:9]
    dd 0xbe8300ff, 0xff800000    ; 06734: s_mov_b32 s3, 0xff800000
    dd 0xbf870482    ; 0673c: s_delay_alu instid0(VALU_DEP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf212080, 0x00000003, 0x15400c1d    ; 06740: v_dual_mov_b32 v29, 0 :: v_dual_bitop2_b32 v21, s3, v12 bitop3:0x40
    dd 0x7e883880    ; 0674c: v_mov_b16_e32 v68.l, 0
    dd 0xbe8300ff, 0xc3e00000    ; 06750: s_mov_b32 s3, 0xc3e00000
    dd 0xa9841008    ; 06758: s_add_nc_u64 s[4:5], s[8:9], s[16:17]
    dd 0xbf8700b2    ; 0675c: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(VALU_DEP_1)
    dd 0x4c2a2aff, 0x7f000000    ; 06760: v_sub_nc_u32_e32 v21, 0x7f000000, v21
    dd 0x50849c04    ; 06768: v_add_nc_u64_e32 v[66:67], s[4:5], v[78:79]
    dd 0x7e3a3944    ; 0676c: v_mov_b16_e32 v29.l, v68.l
    dd 0xd6440045, 0x03fe891d, 0x07060100    ; 06770: v_perm_b32 v69, v29, v68, 0x7060100
    dd 0xbf870004    ; 0677c: s_delay_alu instid0(VALU_DEP_4)
    dd 0xc8c62b13, 0x13142b14    ; 06780: v_dual_mul_f32 v19, v19, v21 :: v_dual_mul_f32 v20, v20, v21
    dd 0xbf880f9f    ; 06788: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x00000000, 0x00000042    ; 0678c: global_store_b128 v[66:67], v[0:3], off
    dd 0xc8c62b11, 0x11122b12    ; 06798: v_dual_mul_f32 v17, v17, v21 :: v_dual_mul_f32 v18, v18, v21
    dd 0xc8c62b0f, 0x0f102b10    ; 067a0: v_dual_mul_f32 v15, v15, v21 :: v_dual_mul_f32 v16, v16, v21
    dd 0xc8c62b0d, 0x0d0e2b0e    ; 067a8: v_dual_mul_f32 v13, v13, v21 :: v_dual_mul_f32 v14, v14, v21
    dd 0xd6310013, 0x03fc0713, 0x43e00000    ; 067b0: v_med3_num_f32 v19, v19, s3, 0x43e00000
    dd 0xd6310014, 0x03fc0714, 0x43e00000    ; 067bc: v_med3_num_f32 v20, v20, s3, 0x43e00000
    dd 0xd6310011, 0x03fc0711, 0x43e00000    ; 067c8: v_med3_num_f32 v17, v17, s3, 0x43e00000
    dd 0xd6310012, 0x03fc0712, 0x43e00000    ; 067d4: v_med3_num_f32 v18, v18, s3, 0x43e00000
    dd 0xd631000f, 0x03fc070f, 0x43e00000    ; 067e0: v_med3_num_f32 v15, v15, s3, 0x43e00000
    dd 0xd6310010, 0x03fc0710, 0x43e00000    ; 067ec: v_med3_num_f32 v16, v16, s3, 0x43e00000
    dd 0xd631000d, 0x03fc070d, 0x43e00000    ; 067f8: v_med3_num_f32 v13, v13, s3, 0x43e00000
    dd 0xd631000e, 0x03fc070e, 0x43e00000    ; 06804: v_med3_num_f32 v14, v14, s3, 0x43e00000
    dd 0xd769001d, 0x02022913    ; 06810: v_cvt_pk_fp8_f32 v29.l, v19, v20
    dd 0xd7690045, 0x02022511    ; 06818: v_cvt_pk_fp8_f32 v69.l, v17, v18
    dd 0xbf870212    ; 06820: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd6440011, 0x03fe891d, 0x07060100    ; 06824: v_perm_b32 v17, v29, v68, 0x7060100
    dd 0xd7690044, 0x02021d0d    ; 06830: v_cvt_pk_fp8_f32 v68.l, v13, v14
    dd 0x7f88399d    ; 06838: v_mov_b16_e32 v68.h, v29.h
    dd 0xbf870214    ; 0683c: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x361a8aff, 0x0000ffff    ; 06840: v_and_b32_e32 v13, 0xffff, v69
    dd 0xd7690011, 0x0202210f    ; 06848: v_cvt_pk_fp8_f32 v17.l, v15, v16
    dd 0xbf870193    ; 06850: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x361c88ff, 0x0000ffff    ; 06854: v_and_b32_e32 v14, 0xffff, v68
    dd 0xd656000f, 0x0435211d    ; 0685c: v_lshl_or_b32 v15, v29, 16, v13
    dd 0xbf870002    ; 06864: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd656000e, 0x04392111    ; 06868: v_lshl_or_b32 v14, v17, 16, v14
    dd 0xbf880f9f    ; 06870: s_wait_alu depctr_va_vdst(0)
    dd 0xee06c07c, 0x07000000, 0x00000040    ; 06874: global_store_b64 v[64:65], v[14:15], off
    dd 0xbfc50001    ; 06880: s_wait_xcnt 0x1
    dd 0xbf88ff87    ; 06884: s_wait_alu depctr_vm_vsrc(1)
    dd 0xcc3d0000, 0x8a023916    ; 06888: v_fma_mix_f32_bf16 v0, v22, v28, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d0801, 0x8a023916    ; 06890: v_fma_mix_f32_bf16 v1, v22, v28, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d0002, 0x8a023917    ; 06898: v_fma_mix_f32_bf16 v2, v23, v28, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d0803, 0x8a023917    ; 068a0: v_fma_mix_f32_bf16 v3, v23, v28, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d000d, 0x8a023918    ; 068a8: v_fma_mix_f32_bf16 v13, v24, v28, neg(0) op_sel_hi:[1,0,0]
    dd 0xbfc50000    ; 068b0: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 068b4: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcc3d080e, 0x8a023918    ; 068b8: v_fma_mix_f32_bf16 v14, v24, v28, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d000f, 0x8a023919    ; 068c0: v_fma_mix_f32_bf16 v15, v25, v28, neg(0) op_sel_hi:[1,0,0]
    dd 0xcc3d0810, 0x8a023919    ; 068c8: v_fma_mix_f32_bf16 v16, v25, v28, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xc8c67100, 0x00007301    ; 068d0: v_dual_mul_f32 v0, v0, v56 :: v_dual_mul_f32 v1, v1, v57
    dd 0xc8c67502, 0x02027703    ; 068d8: v_dual_mul_f32 v2, v2, v58 :: v_dual_mul_f32 v3, v3, v59
    dd 0xc8c6790d, 0x0d0e7b0e    ; 068e0: v_dual_mul_f32 v13, v13, v60 :: v_dual_mul_f32 v14, v14, v61
    dd 0xbf870214    ; 068e8: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xc8c67d0f, 0x0f107f10    ; 068ec: v_dual_mul_f32 v15, v15, v62 :: v_dual_mul_f32 v16, v16, v63
    dd 0xd76d0000, 0x02020300    ; 068f4: v_cvt_pk_bf16_f32 v0, v0, v1
    dd 0xbf870214    ; 068fc: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd76d0001, 0x02020702    ; 06900: v_cvt_pk_bf16_f32 v1, v2, v3
    dd 0xd76d0002, 0x02021d0d    ; 06908: v_cvt_pk_bf16_f32 v2, v13, v14
    dd 0x8b037e12    ; 06910: s_and_b32 s3, s18, exec_lo
    dd 0xd76d0003, 0x0202210f    ; 06914: v_cvt_pk_bf16_f32 v3, v15, v16
    dd 0xbe8300ff, 0xffff0000    ; 0691c: s_mov_b32 s3, 0xffff0000
    dd 0xbf8704a9    ; 06924: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x00000003, 0x0f40000e    ; 06928: v_dual_lshlrev_b32 v14, 16, v0 :: v_dual_bitop2_b32 v15, s3, v0 bitop3:0x40
    dd 0xbe8300ff, 0xffff0000    ; 06934: s_mov_b32 s3, 0xffff0000
    dd 0xcf452090, 0x00010003, 0x11400110    ; 0693c: v_dual_lshlrev_b32 v16, 16, v1 :: v_dual_bitop2_b32 v17, s3, v1 bitop3:0x40
    dd 0xbe8300ff, 0xffff0000    ; 06948: s_mov_b32 s3, 0xffff0000
    dd 0xbf8704a9    ; 06950: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x00020003, 0x13400212    ; 06954: v_dual_lshlrev_b32 v18, 16, v2 :: v_dual_bitop2_b32 v19, s3, v2 bitop3:0x40
    dd 0xbe8300ff, 0xffff0000    ; 06960: s_mov_b32 s3, 0xffff0000
    dd 0xcf452090, 0x00030003, 0x15400314    ; 06968: v_dual_lshlrev_b32 v20, 16, v3 :: v_dual_bitop2_b32 v21, s3, v3 bitop3:0x40
    dd 0xd62a030d, 0x02021f0e    ; 06974: v_max3_num_f32 v13, |v14|, |v15|, 0
    dd 0xbf870091    ; 0697c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd62a060d, 0x0446210d    ; 06980: v_max3_num_f32 v13, v13, |v16|, |v17|
    dd 0xd62a060d, 0x044e250d    ; 06988: v_max3_num_f32 v13, v13, |v18|, |v19|
    dd 0xbf870091    ; 06990: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd62a060d, 0x0456290d    ; 06994: v_max3_num_f32 v13, v13, |v20|, |v21|
    dd 0x7e2c02fa, 0xff00000d    ; 0699c: v_mov_b32_dpp v22, v13 quad_perm:[0,0,0,0] row_mask:0xf bank_mask:0xf
    dd 0x7e2e02fa, 0xff00550d    ; 069a4: v_mov_b32_dpp v23, v13 quad_perm:[1,1,1,1] row_mask:0xf bank_mask:0xf
    dd 0x7e3002fa, 0xff00aa0d    ; 069ac: v_mov_b32_dpp v24, v13 quad_perm:[2,2,2,2] row_mask:0xf bank_mask:0xf
    dd 0x7e1a02fa, 0xff00ff0d    ; 069b4: v_mov_b32_dpp v13, v13 quad_perm:[3,3,3,3] row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 069bc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xca942f16, 0x160c1b18    ; 069c0: v_dual_max_num_f32 v22, v22, v23 :: v_dual_max_num_f32 v13, v24, v13
    dd 0xd62a000d, 0x03fe1b16, 0x38d1b717    ; 069c8: v_max3_num_f32 v13, v22, v13, 0x38d1b717
    dd 0xbf870091    ; 069d4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x101a1aff, 0x3b124925    ; 069d8: v_mul_f32_e32 v13, 0x3b124925, v13
    dd 0x4a1a1aff, 0x007fffff    ; 069e0: v_add_nc_u32_e32 v13, 0x7fffff, v13
    dd 0xbfa10056    ; 069e8: s_cbranch_scc0 86
    dd 0xd6fb0008, 0x0421fe32, 0x00001400    ; 069ec: v_mad_nc_i64_i32 v[8:9], s50, 0x1400, v[8:9]
    dd 0xbe8300ff, 0xff800000    ; 069f8: s_mov_b32 s3, 0xff800000
    dd 0xbf870482    ; 06a00: s_delay_alu instid0(VALU_DEP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf212080, 0x00000003, 0x16400d18    ; 06a04: v_dual_mov_b32 v24, 0 :: v_dual_bitop2_b32 v22, s3, v13 bitop3:0x40
    dd 0x7e323880    ; 06a10: v_mov_b16_e32 v25.l, 0
    dd 0xbe8300ff, 0xc3e00000    ; 06a14: s_mov_b32 s3, 0xc3e00000
    dd 0xa9840608    ; 06a1c: s_add_nc_u64 s[4:5], s[8:9], s[6:7]
    dd 0xbf8700b2    ; 06a20: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(VALU_DEP_1)
    dd 0x4c382cff, 0x7f000000    ; 06a24: v_sub_nc_u32_e32 v28, 0x7f000000, v22
    dd 0x502c9c04    ; 06a2c: v_add_nc_u64_e32 v[22:23], s[4:5], v[78:79]
    dd 0x7e303919    ; 06a30: v_mov_b16_e32 v24.l, v25.l
    dd 0xd644001d, 0x03fe3318, 0x07060100    ; 06a34: v_perm_b32 v29, v24, v25, 0x7060100
    dd 0xbf870004    ; 06a40: s_delay_alu instid0(VALU_DEP_4)
    dd 0xc8c63914, 0x14143915    ; 06a44: v_dual_mul_f32 v20, v20, v28 :: v_dual_mul_f32 v21, v21, v28
    dd 0xbf880f9f    ; 06a4c: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x00000000, 0x00000016    ; 06a50: global_store_b128 v[22:23], v[0:3], off
    dd 0xc8c63912, 0x12123913    ; 06a5c: v_dual_mul_f32 v18, v18, v28 :: v_dual_mul_f32 v19, v19, v28
    dd 0xc8c63910, 0x10103911    ; 06a64: v_dual_mul_f32 v16, v16, v28 :: v_dual_mul_f32 v17, v17, v28
    dd 0xc8c6390e, 0x0e0e390f    ; 06a6c: v_dual_mul_f32 v14, v14, v28 :: v_dual_mul_f32 v15, v15, v28
    dd 0xd6310014, 0x03fc0714, 0x43e00000    ; 06a74: v_med3_num_f32 v20, v20, s3, 0x43e00000
    dd 0xd6310015, 0x03fc0715, 0x43e00000    ; 06a80: v_med3_num_f32 v21, v21, s3, 0x43e00000
    dd 0xd6310012, 0x03fc0712, 0x43e00000    ; 06a8c: v_med3_num_f32 v18, v18, s3, 0x43e00000
    dd 0xd6310013, 0x03fc0713, 0x43e00000    ; 06a98: v_med3_num_f32 v19, v19, s3, 0x43e00000
    dd 0xd6310010, 0x03fc0710, 0x43e00000    ; 06aa4: v_med3_num_f32 v16, v16, s3, 0x43e00000
    dd 0xd6310011, 0x03fc0711, 0x43e00000    ; 06ab0: v_med3_num_f32 v17, v17, s3, 0x43e00000
    dd 0xd631000e, 0x03fc070e, 0x43e00000    ; 06abc: v_med3_num_f32 v14, v14, s3, 0x43e00000
    dd 0xd631000f, 0x03fc070f, 0x43e00000    ; 06ac8: v_med3_num_f32 v15, v15, s3, 0x43e00000
    dd 0xd7690018, 0x02022b14    ; 06ad4: v_cvt_pk_fp8_f32 v24.l, v20, v21
    dd 0xd769001d, 0x02022712    ; 06adc: v_cvt_pk_fp8_f32 v29.l, v18, v19
    dd 0xbf870212    ; 06ae4: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd6440012, 0x03fe3318, 0x07060100    ; 06ae8: v_perm_b32 v18, v24, v25, 0x7060100
    dd 0xd7690019, 0x02021f0e    ; 06af4: v_cvt_pk_fp8_f32 v25.l, v14, v15
    dd 0x7f323998    ; 06afc: v_mov_b16_e32 v25.h, v24.h
    dd 0xbf870214    ; 06b00: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x361c3aff, 0x0000ffff    ; 06b04: v_and_b32_e32 v14, 0xffff, v29
    dd 0xd7690012, 0x02022310    ; 06b0c: v_cvt_pk_fp8_f32 v18.l, v16, v17
    dd 0xbf870193    ; 06b14: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x362032ff, 0x0000ffff    ; 06b18: v_and_b32_e32 v16, 0xffff, v25
    dd 0xd656000f, 0x04392118    ; 06b20: v_lshl_or_b32 v15, v24, 16, v14
    dd 0xbf870002    ; 06b28: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd656000e, 0x04412112    ; 06b2c: v_lshl_or_b32 v14, v18, 16, v16
    dd 0xbf880f9f    ; 06b34: s_wait_alu depctr_va_vdst(0)
    dd 0xee06c07c, 0x07000000, 0x00000008    ; 06b38: global_store_b64 v[8:9], v[14:15], off
    dd 0xbe83007e    ; 06b44: s_mov_b32 s3, exec_lo
    dd 0xbfc50000    ; 06b48: s_wait_xcnt 0x0
    dd 0x7d826a81    ; 06b4c: v_cmpx_lt_i32_e32 1, v53
    dd 0x8d03037e    ; 06b50: s_xor_b32 s3, exec_lo, s3
    dd 0xbfa50007    ; 06b54: s_cbranch_execz 7
    dd 0xbe84007e    ; 06b58: s_mov_b32 s4, exec_lo
    dd 0x7d826a82    ; 06b5c: v_cmpx_lt_i32_e32 2, v53
    dd 0x8d04047e    ; 06b60: s_xor_b32 s4, exec_lo, s4
    dd 0xbf870009    ; 06b64: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe843004    ; 06b68: s_and_not1_saveexec_b32 s4, s4
    dd 0x7e1a030c    ; 06b6c: v_mov_b32_e32 v13, v12
    dd 0x8c7e047e    ; 06b70: s_or_b32 exec_lo, exec_lo, s4
    dd 0xbe833003    ; 06b74: s_and_not1_saveexec_b32 s3, s3
    dd 0xbfa50006    ; 06b78: s_cbranch_execz 6
    dd 0xbe84007e    ; 06b7c: s_mov_b32 s4, exec_lo
    dd 0x7d946a81    ; 06b80: v_cmpx_eq_u32_e32 1, v53
    dd 0x7e14030b    ; 06b84: v_mov_b32_e32 v10, v11
    dd 0x8c7e047e    ; 06b88: s_or_b32 exec_lo, exec_lo, s4
    dd 0xbf870001    ; 06b8c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7e1a030a    ; 06b90: v_mov_b32_e32 v13, v10
    dd 0x8c7e037e    ; 06b94: s_or_b32 exec_lo, exec_lo, s3
    dd 0xbf88ff87    ; 06b98: s_wait_alu depctr_vm_vsrc(1)
    dd 0xbf870241    ; 06b9c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_4)
    dd 0xd6100001, 0x02212f0d    ; 06ba0: v_bfe_u32 v1, v13, 23, 8
    dd 0x38006a21    ; 06ba8: v_or_b32_e32 v0, s33, v53
    dd 0xd4490003, 0x02023e83    ; 06bac: v_cmp_lt_u32_e64 s3, 3, v31
    dd 0x7c983e84    ; 06bb4: v_cmp_gt_u32_e32 vcc_lo, 4, v31
    dd 0x7e040301    ; 06bb8: v_mov_b32_e32 v2, v1
    dd 0xbf870004    ; 06bbc: s_delay_alu instid0(VALU_DEP_4)
    dd 0xd4410004, 0x02026700    ; 06bc0: v_cmp_lt_i32_e64 s4, v0, v51
    dd 0xbf88ff83    ; 06bc8: s_wait_alu depctr_vm_vsrc(0)
    dd 0xca100101, 0x03080101    ; 06bcc: v_dual_mov_b32 v3, v1 :: v_dual_mov_b32 v8, v1
    dd 0xd65b0001, 0x03fdff01, 0xfedcfedc    ; 06bd4: v_permlane16_b32 v1, v1, 0xfedcfedc, 0xfedcfedc
    dd 0xd65b0002, 0x03fdff02, 0x32103210    ; 06be0: v_permlane16_b32 v2, v2, 0x32103210, 0x32103210
    dd 0x8b05046a    ; 06bec: s_and_b32 s5, vcc_lo, s4
    dd 0xbf870003    ; 06bf0: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd65b0003, 0x03fdff03, 0x76547654    ; 06bf4: v_permlane16_b32 v3, v3, 0x76547654, 0x76547654
    dd 0xd65b0008, 0x03fdff08, 0xba98ba98    ; 06c00: v_permlane16_b32 v8, v8, 0xba98ba98, 0xba98ba98
    dd 0xbe842005    ; 06c0c: s_and_saveexec_b32 s4, s5
    dd 0xbfa60007    ; 06c10: s_cbranch_execnz 7
    dd 0x8c7e047e    ; 06c14: s_or_b32 exec_lo, exec_lo, s4
    dd 0x8b040a0b    ; 06c18: s_and_b32 s4, s11, s10
    dd 0xbf870009    ; 06c1c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe852004    ; 06c20: s_and_saveexec_b32 s5, s4
    dd 0xbfa60021    ; 06c24: s_cbranch_execnz 33
    dd 0xbfb60003    ; 06c28: s_sendmsg sendmsg(MSG_DEALLOC_VGPRS)
    dd 0xbfb00000    ; 06c2c: s_endpgm
    dd 0xf4102180, 0xf80000a0    ; 06c30: s_load_b64 s[6:7], s[0:1], 0xa0 nv
    dd 0xd6560009, 0x04091103    ; 06c38: v_lshl_or_b32 v9, v3, 8, v2
    dd 0xcf451090, 0x00080098, 0x01000108    ; 06c40: v_dual_lshlrev_b32 v8, 16, v8 :: v_dual_lshlrev_b32 v1, 24, v1
    dd 0xca220080, 0x03023c82    ; 06c4c: v_dual_mov_b32 v3, 0 :: v_dual_lshlrev_b32 v2, 2, v30
    dd 0x86088522    ; 06c54: s_ashr_i32 s8, s34, 5
    dd 0xbf8700c2    ; 06c58: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_3) | instid1(VALU_DEP_1)
    dd 0xd6580008, 0x04061109    ; 06c5c: v_or3_b32 v8, v9, v8, v1
    dd 0x86099f08    ; 06c64: s_ashr_i32 s9, s8, 31
    dd 0xbfc70000    ; 06c68: s_wait_kmcnt 0x0
    dd 0xd6fa0000, 0x0019ff00, 0x000000a0    ; 06c6c: v_mad_nc_u64_u32 v[0:1], v0, 0xa0, s[6:7]
    dd 0x50000008    ; 06c78: v_add_nc_u64_e32 v[0:1], s[8:9], v[0:1]
    dd 0xbf870001    ; 06c7c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x50000500    ; 06c80: v_add_nc_u64_e32 v[0:1], v[0:1], v[2:3]
    dd 0xbf880f9f    ; 06c84: s_wait_alu depctr_va_vdst(0)
    dd 0xee06807c, 0x04000000, 0x00000000    ; 06c88: global_store_b32 v[0:1], v8, off
    dd 0xbfc50000    ; 06c94: s_wait_xcnt 0x0
    dd 0x8c7e047e    ; 06c98: s_or_b32 exec_lo, exec_lo, s4
    dd 0x8b040a0b    ; 06c9c: s_and_b32 s4, s11, s10
    dd 0xbf870009    ; 06ca0: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe852004    ; 06ca4: s_and_saveexec_b32 s5, s4
    dd 0xbfa5ffdf    ; 06ca8: s_cbranch_execz 65503
    dd 0xf41001c0, 0xf80000c4    ; 06cac: s_load_b32 s7, s[0:1], 0xc4 nv
    dd 0xbf88ff83    ; 06cb4: s_wait_alu depctr_vm_vsrc(0)
    dd 0x06006e0c    ; 06cb8: v_add_f32_e32 v0, s12, v55
    dd 0xf4102200, 0xf8000058    ; 06cbc: s_load_b64 s[8:9], s[0:1], 0x58 nv
    dd 0xbf8700a1    ; 06cc4: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x7c2800ff, 0x0f800000    ; 06cc8: v_cmp_gt_f32_e32 vcc_lo, 0xf800000, v0
    dd 0x100200ff, 0x4f800000    ; 06cd0: v_mul_f32_e32 v1, 0x4f800000, v0
    dd 0x02040300    ; 06cd8: v_cndmask_b32_e32 v2, v0, v1, vcc_lo
    dd 0xbf8702c1    ; 06cdc: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(TRANS32_DEP_1)
    dd 0x7e066702    ; 06ce0: v_sqrt_f32_e32 v3, v2
    dd 0xd47e0004, 0x0201ff02, 0x00000260    ; 06ce4: v_cmp_class_f32_e64 s4, v2, 0x260
    dd 0xbfc70000    ; 06cf0: s_wait_kmcnt 0x0
    dd 0xd6fa0000, 0x0021ff34, 0x00000060    ; 06cf4: v_mad_nc_u64_u32 v[0:1], v52, 0x60, s[8:9]
    dd 0xcf4100c1, 0x00030081, 0x09000308    ; 06d00: v_dual_add_nc_u32 v8, -1, v3 :: v_dual_add_nc_u32 v9, 1, v3
    dd 0xbf870091    ; 06d0c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf4d3108, 0x02031309, 0x0b02030a    ; 06d10: v_dual_fma_f32 v10, -v8, v3, v2 :: v_dual_fma_f32 v11, -v9, v3, v2
    dd 0xd4160005, 0x02021480    ; 06d1c: v_cmp_ge_f32_e64 s5, 0, v10
    dd 0xbf870112    ; 06d24: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd4110006, 0x02021680    ; 06d28: v_cmp_lt_f32_e64 s6, 0, v11
    dd 0xd5010003, 0x00161103    ; 06d30: v_cndmask_b32_e64 v3, v3, v8, s5
    dd 0xbf870091    ; 06d38: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010003, 0x001a1303    ; 06d3c: v_cndmask_b32_e64 v3, v3, v9, s6
    dd 0x101006ff, 0x37800000    ; 06d44: v_mul_f32_e32 v8, 0x37800000, v3
    dd 0xbf870091    ; 06d4c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x02061103    ; 06d50: v_cndmask_b32_e32 v3, v3, v8, vcc_lo
    dd 0xd5010002, 0x00120503    ; 06d54: v_cndmask_b32_e64 v2, v3, v2, s4
    dd 0xbf870121    ; 06d5c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xd6fc7c03, 0x03ca0502    ; 06d60: v_div_scale_f32 v3, null, v2, v2, 1.0
    dd 0xd6fc6a08, 0x03ca04f2    ; 06d68: v_div_scale_f32 v8, vcc_lo, 1.0, v2, 1.0
    dd 0x7e125503    ; 06d70: v_rcp_f32_e32 v9, v3
    dd 0x7e000000    ; 06d74: v_nop
    dd 0xbf870095    ; 06d78: s_delay_alu instid0(TRANS32_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd613000a, 0x23ca1303    ; 06d7c: v_fma_f32 v10, -v3, v9, 1.0
    dd 0x5612130a    ; 06d84: v_fmac_f32_e32 v9, v10, v9
    dd 0xbf870091    ; 06d88: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x10141308    ; 06d8c: v_mul_f32_e32 v10, v8, v9
    dd 0xd613000b, 0x24221503    ; 06d90: v_fma_f32 v11, -v3, v10, v8
    dd 0xbf870091    ; 06d98: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x5614130b    ; 06d9c: v_fmac_f32_e32 v10, v11, v9
    dd 0xd6130003, 0x24221503    ; 06da0: v_fma_f32 v3, -v3, v10, v8
    dd 0xbf870091    ; 06da8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6370003, 0x042a1303    ; 06dac: v_div_fmas_f32 v3, v3, v9, v10
    dd 0xd6270002, 0x03ca0503    ; 06db4: v_div_fixup_f32 v2, v3, v2, 1.0
    dd 0xbe842002    ; 06dbc: s_and_saveexec_b32 s4, s2
    dd 0xbfa50067    ; 06dc0: s_cbranch_execz 103
    dd 0x06063680    ; 06dc4: v_add_f32_e32 v3, 0, v27
    dd 0xbf870091    ; 06dc8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06060730    ; 06dcc: v_add_f32_e32 v3, v48, v3
    dd 0x0606072f    ; 06dd0: v_add_f32_e32 v3, v47, v3
    dd 0xbf870091    ; 06dd4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x0606072e    ; 06dd8: v_add_f32_e32 v3, v46, v3
    dd 0x0606072d    ; 06ddc: v_add_f32_e32 v3, v45, v3
    dd 0xbf870091    ; 06de0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x0606072c    ; 06de4: v_add_f32_e32 v3, v44, v3
    dd 0x0606072b    ; 06de8: v_add_f32_e32 v3, v43, v3
    dd 0xbf870091    ; 06dec: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x0606072a    ; 06df0: v_add_f32_e32 v3, v42, v3
    dd 0x06060732    ; 06df4: v_add_f32_e32 v3, v50, v3
    dd 0xbf870091    ; 06df8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06060731    ; 06dfc: v_add_f32_e32 v3, v49, v3
    dd 0x10060503    ; 06e00: v_mul_f32_e32 v3, v3, v2
    dd 0xbe822003    ; 06e04: s_and_saveexec_b32 s2, s3
    dd 0xbf870009    ; 06e08: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8d03027e    ; 06e0c: s_xor_b32 s3, exec_lo, s2
    dd 0xbfa50025    ; 06e10: s_cbranch_execz 37
    dd 0xbf870091    ; 06e14: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x100a0705    ; 06e18: v_mul_f32_e32 v5, v5, v3
    dd 0x060a0b36    ; 06e1c: v_add_f32_e32 v5, v54, v5
    dd 0xbf8701b1    ; 06e20: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_3)
    dd 0x10100aff, 0xbfb8aa3b    ; 06e24: v_mul_f32_e32 v8, 0xbfb8aa3b, v5
    dd 0x7c3c0aff, 0x42ce8ed0    ; 06e2c: v_cmp_nlt_f32_e32 vcc_lo, 0x42ce8ed0, v5
    dd 0xd41b0002, 0x02020aff, 0xc2b17218    ; 06e34: v_cmp_ngt_f32_e64 s2, 0xc2b17218, v5
    dd 0xd6130009, 0x8421ff05, 0xbfb8aa3b    ; 06e40: v_fma_f32 v9, v5, 0xbfb8aa3b, -v8
    dd 0x7e144708    ; 06e4c: v_rndne_f32_e32 v10, v8
    dd 0xbf870121    ; 06e50: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xc88a1305, 0x05081508, 0xb2a5705f    ; 06e54: v_dual_fmamk_f32 v5, v5, 0xb2a5705f, v9 :: v_dual_sub_f32 v8, v8, v10
    dd 0x7e12110a    ; 06e60: v_cvt_i32_f32_e32 v9, v10
    dd 0x060a0b08    ; 06e64: v_add_f32_e32 v5, v8, v5
    dd 0xbf8702a1    ; 06e68: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(TRANS32_DEP_1)
    dd 0x7e0a4b05    ; 06e6c: v_exp_f32_e32 v5, v5
    dd 0x7e000000    ; 06e70: v_nop
    dd 0xd71c0008, 0x02021305    ; 06e74: v_ldexp_f32 v8, v5, v9
    dd 0xbf870091    ; 06e7c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x020a1080    ; 06e80: v_cndmask_b32_e32 v5, 0, v8, vcc_lo
    dd 0xd5010005, 0x000a0aff, 0x7f800000    ; 06e84: v_cndmask_b32_e64 v5, 0x7f800000, v5, s2
    dd 0xbf870091    ; 06e90: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x060a0af2    ; 06e94: v_add_f32_e32 v5, 1.0, v5
    dd 0x7e0a5505    ; 06e98: v_rcp_f32_e32 v5, v5
    dd 0x7e000000    ; 06e9c: v_nop
    dd 0xbf870005    ; 06ea0: s_delay_alu instid0(TRANS32_DEP_1)
    dd 0x06100b05    ; 06ea4: v_add_f32_e32 v8, v5, v5
    dd 0xbe833003    ; 06ea8: s_and_not1_saveexec_b32 s3, s3
    dd 0xbfa50024    ; 06eac: s_cbranch_execz 36
    dd 0x10060704    ; 06eb0: v_mul_f32_e32 v3, v4, v3
    dd 0xbf870091    ; 06eb4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06060736    ; 06eb8: v_add_f32_e32 v3, v54, v3
    dd 0x100806ff, 0xbfb8aa3b    ; 06ebc: v_mul_f32_e32 v4, 0xbfb8aa3b, v3
    dd 0x7c3c06ff, 0x42ce8ed0    ; 06ec4: v_cmp_nlt_f32_e32 vcc_lo, 0x42ce8ed0, v3
    dd 0xd41b0002, 0x020206ff, 0xc2b17218    ; 06ecc: v_cmp_ngt_f32_e64 s2, 0xc2b17218, v3
    dd 0xbf8700a3    ; 06ed8: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd6130005, 0x8411ff03, 0xbfb8aa3b    ; 06edc: v_fma_f32 v5, v3, 0xbfb8aa3b, -v4
    dd 0x7e104704    ; 06ee8: v_rndne_f32_e32 v8, v4
    dd 0xc88a0b03, 0x03041104, 0xb2a5705f    ; 06eec: v_dual_fmamk_f32 v3, v3, 0xb2a5705f, v5 :: v_dual_sub_f32 v4, v4, v8
    dd 0x7e0a1108    ; 06ef8: v_cvt_i32_f32_e32 v5, v8
    dd 0xbf870092    ; 06efc: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06060704    ; 06f00: v_add_f32_e32 v3, v4, v3
    dd 0x7e064b03    ; 06f04: v_exp_f32_e32 v3, v3
    dd 0x7e000000    ; 06f08: v_nop
    dd 0xbf870095    ; 06f0c: s_delay_alu instid0(TRANS32_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd71c0004, 0x02020b03    ; 06f10: v_ldexp_f32 v4, v3, v5
    dd 0x02060880    ; 06f18: v_cndmask_b32_e32 v3, 0, v4, vcc_lo
    dd 0xbf870091    ; 06f1c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010003, 0x000a06ff, 0x7f800000    ; 06f20: v_cndmask_b32_e64 v3, 0x7f800000, v3, s2
    dd 0x060606f2    ; 06f2c: v_add_f32_e32 v3, 1.0, v3
    dd 0xbf8702a1    ; 06f30: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(TRANS32_DEP_1)
    dd 0x7e065503    ; 06f34: v_rcp_f32_e32 v3, v3
    dd 0x7e000000    ; 06f38: v_nop
    dd 0x06100607    ; 06f3c: v_add_f32_e32 v8, s7, v3
    dd 0x8c7e037e    ; 06f40: s_or_b32 exec_lo, exec_lo, s3
    dd 0x7e360280    ; 06f44: v_mov_b32_e32 v27, 0
    dd 0xbf870001    ; 06f48: s_delay_alu instid0(VALU_DEP_1)
    dd 0x50083500    ; 06f4c: v_add_nc_u64_e32 v[4:5], v[0:1], v[26:27]
    dd 0xbf880f9f    ; 06f50: s_wait_alu depctr_va_vdst(0)
    dd 0xee06807c, 0x04000000, 0x00000004    ; 06f54: global_store_b32 v[4:5], v8, off
    dd 0xbfc50000    ; 06f60: s_wait_xcnt 0x0
    dd 0x8c7e047e    ; 06f64: s_or_b32 exec_lo, exec_lo, s4
    dd 0x06065280    ; 06f68: v_add_f32_e32 v3, 0, v41
    dd 0xf4100040, 0xf80000c8    ; 06f6c: s_load_b32 s1, s[0:1], 0xc8 nv
    dd 0xbe820080    ; 06f74: s_mov_b32 s2, 0
    dd 0xbf870091    ; 06f78: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06060728    ; 06f7c: v_add_f32_e32 v3, v40, v3
    dd 0x06060727    ; 06f80: v_add_f32_e32 v3, v39, v3
    dd 0xbf870091    ; 06f84: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06060726    ; 06f88: v_add_f32_e32 v3, v38, v3
    dd 0x06060725    ; 06f8c: v_add_f32_e32 v3, v37, v3
    dd 0xbfc70000    ; 06f90: s_wait_kmcnt 0x0
    dd 0xbf048101    ; 06f94: s_cmp_lt_i32 s1, 1
    dd 0xbf870091    ; 06f98: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06060724    ; 06f9c: v_add_f32_e32 v3, v36, v3
    dd 0x06060723    ; 06fa0: v_add_f32_e32 v3, v35, v3
    dd 0xbf870091    ; 06fa4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06060722    ; 06fa8: v_add_f32_e32 v3, v34, v3
    dd 0x06060721    ; 06fac: v_add_f32_e32 v3, v33, v3
    dd 0xbf870091    ; 06fb0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06060720    ; 06fb4: v_add_f32_e32 v3, v32, v3
    dd 0x10040503    ; 06fb8: v_mul_f32_e32 v2, v3, v2
    dd 0xbf870091    ; 06fbc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x10040506    ; 06fc0: v_mul_f32_e32 v2, v6, v2
    dd 0x06040507    ; 06fc4: v_add_f32_e32 v2, v7, v2
    dd 0xbf870151    ; 06fc8: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_4) | instid1(VALU_DEP_2)
    dd 0x7e0602fa, 0xff000002    ; 06fcc: v_mov_b32_dpp v3, v2 quad_perm:[0,0,0,0] row_mask:0xf bank_mask:0xf
    dd 0xbf88ff83    ; 06fd4: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e0802fa, 0xff005502    ; 06fd8: v_mov_b32_dpp v4, v2 quad_perm:[1,1,1,1] row_mask:0xf bank_mask:0xf
    dd 0x7e0a02fa, 0xff00aa02    ; 06fe0: v_mov_b32_dpp v5, v2 quad_perm:[2,2,2,2] row_mask:0xf bank_mask:0xf
    dd 0x7e0c02fa, 0xff00ff02    ; 06fe8: v_mov_b32_dpp v6, v2 quad_perm:[3,3,3,3] row_mask:0xf bank_mask:0xf
    dd 0xd62a0003, 0x04160903    ; 06ff0: v_max3_num_f32 v3, v3, v4, v5
    dd 0xbf870091    ; 06ff8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2c060d03    ; 06ffc: v_max_num_f32_e32 v3, v3, v6
    dd 0x08040702    ; 07000: v_sub_f32_e32 v2, v2, v3
    dd 0xbf8701b1    ; 07004: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_3)
    dd 0x100604ff, 0x3fb8aa3b    ; 07008: v_mul_f32_e32 v3, 0x3fb8aa3b, v2
    dd 0x7c3604ff, 0xc2ce8ed0    ; 07010: v_cmp_ngt_f32_e32 vcc_lo, 0xc2ce8ed0, v2
    dd 0xd41e0000, 0x020204ff, 0x42b17218    ; 07018: v_cmp_nlt_f32_e64 s0, 0x42b17218, v2
    dd 0xd6130004, 0x840dff02, 0x3fb8aa3b    ; 07024: v_fma_f32 v4, v2, 0x3fb8aa3b, -v3
    dd 0x7e0a4703    ; 07030: v_rndne_f32_e32 v5, v3
    dd 0xbf870121    ; 07034: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xc88a0902, 0x02020b03, 0x32a5705f    ; 07038: v_dual_fmamk_f32 v2, v2, 0x32a5705f, v4 :: v_dual_sub_f32 v3, v3, v5
    dd 0x7e081105    ; 07044: v_cvt_i32_f32_e32 v4, v5
    dd 0x06040503    ; 07048: v_add_f32_e32 v2, v3, v2
    dd 0xbf8702a1    ; 0704c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(TRANS32_DEP_1)
    dd 0x7e044b02    ; 07050: v_exp_f32_e32 v2, v2
    dd 0x7e000000    ; 07054: v_nop
    dd 0xd71c0003, 0x02020902    ; 07058: v_ldexp_f32 v3, v2, v4
    dd 0xbf870091    ; 07060: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x02040680    ; 07064: v_cndmask_b32_e32 v2, 0, v3, vcc_lo
    dd 0xd5010002, 0x000204ff, 0x7f800000    ; 07068: v_cndmask_b32_e64 v2, 0x7f800000, v2, s0
    dd 0xbf8701c1    ; 07074: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_3)
    dd 0x7e0602fa, 0xff000002    ; 07078: v_mov_b32_dpp v3, v2 quad_perm:[0,0,0,0] row_mask:0xf bank_mask:0xf
    dd 0x7e0802fa, 0xff005502    ; 07080: v_mov_b32_dpp v4, v2 quad_perm:[1,1,1,1] row_mask:0xf bank_mask:0xf
    dd 0x7e0a02fa, 0xff00aa02    ; 07088: v_mov_b32_dpp v5, v2 quad_perm:[2,2,2,2] row_mask:0xf bank_mask:0xf
    dd 0x7e0c02fa, 0xff00ff02    ; 07090: v_mov_b32_dpp v6, v2 quad_perm:[3,3,3,3] row_mask:0xf bank_mask:0xf
    dd 0x06060903    ; 07098: v_add_f32_e32 v3, v3, v4
    dd 0xbf870091    ; 0709c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06060b03    ; 070a0: v_add_f32_e32 v3, v3, v5
    dd 0x06060d03    ; 070a4: v_add_f32_e32 v3, v3, v6
    dd 0xbf8702a1    ; 070a8: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(TRANS32_DEP_1)
    dd 0x7e065503    ; 070ac: v_rcp_f32_e32 v3, v3
    dd 0x7e000000    ; 070b0: v_nop
    dd 0x10040702    ; 070b4: v_mul_f32_e32 v2, v2, v3
    dd 0xbf870001    ; 070b8: s_delay_alu instid0(VALU_DEP_1)
    dd 0x06040407    ; 070bc: v_add_f32_e32 v2, s7, v2
    dd 0xbfa10028    ; 070c0: s_cbranch_scc0 40
    dd 0x7e360280    ; 070c4: v_mov_b32_e32 v27, 0
    dd 0xbf870001    ; 070c8: s_delay_alu instid0(VALU_DEP_1)
    dd 0x50003500    ; 070cc: v_add_nc_u64_e32 v[0:1], v[0:1], v[26:27]
    dd 0xbf880f9f    ; 070d0: s_wait_alu depctr_va_vdst(0)
    dd 0xee06807c, 0x01000000, 0x00002000    ; 070d4: global_store_b32 v[0:1], v2, off offset:32
    dd 0xbfb60003    ; 070e0: s_sendmsg sendmsg(MSG_DEALLOC_VGPRS)
    dd 0xbfb00000    ; 070e4: s_endpgm
    dd 0xbf870141    ; 070e8: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_2)
    dd 0xca100102, 0x03040102    ; 070ec: v_dual_mov_b32 v3, v2 :: v_dual_mov_b32 v4, v2
    dd 0x81028102    ; 070f4: s_add_co_i32 s2, s2, 1
    dd 0x7e0a0302    ; 070f8: v_mov_b32_e32 v5, v2
    dd 0xbf060201    ; 070fc: s_cmp_eq_u32 s1, s2
    dd 0xd65b0003, 0x03fdff03, 0x32103210    ; 07100: v_permlane16_b32 v3, v3, 0x32103210, 0x32103210
    dd 0xd65b0004, 0x03fdff04, 0x76547654    ; 0710c: v_permlane16_b32 v4, v4, 0x76547654, 0x76547654
    dd 0x7e0c0302    ; 07118: v_mov_b32_e32 v6, v2
    dd 0xd65b0005, 0x03fdff05, 0xba98ba98    ; 0711c: v_permlane16_b32 v5, v5, 0xba98ba98, 0xba98ba98
    dd 0xbf870193    ; 07128: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x06060903    ; 0712c: v_add_f32_e32 v3, v3, v4
    dd 0xd65b0006, 0x03fdff06, 0xfedcfedc    ; 07130: v_permlane16_b32 v6, v6, 0xfedcfedc, 0xfedcfedc
    dd 0xbf870092    ; 0713c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06060b03    ; 07140: v_add_f32_e32 v3, v3, v5
    dd 0x06060d03    ; 07144: v_add_f32_e32 v3, v3, v6
    dd 0xbf870091    ; 07148: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06060607    ; 0714c: v_add_f32_e32 v3, s7, v3
    dd 0x7e065503    ; 07150: v_rcp_f32_e32 v3, v3
    dd 0x7e000000    ; 07154: v_nop
    dd 0xbf870005    ; 07158: s_delay_alu instid0(TRANS32_DEP_1)
    dd 0x10040702    ; 0715c: v_mul_f32_e32 v2, v2, v3
    dd 0xbfa2ffd8    ; 07160: s_cbranch_scc1 65496
    dd 0xbf068002    ; 07164: s_cmp_eq_u32 s2, 0
    dd 0xbfa2ffdf    ; 07168: s_cbranch_scc1 65503
    dd 0xbf8701c1    ; 0716c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_3)
    dd 0x7e0602fa, 0xff000002    ; 07170: v_mov_b32_dpp v3, v2 quad_perm:[0,0,0,0] row_mask:0xf bank_mask:0xf
    dd 0x7e0802fa, 0xff005502    ; 07178: v_mov_b32_dpp v4, v2 quad_perm:[1,1,1,1] row_mask:0xf bank_mask:0xf
    dd 0x7e0a02fa, 0xff00aa02    ; 07180: v_mov_b32_dpp v5, v2 quad_perm:[2,2,2,2] row_mask:0xf bank_mask:0xf
    dd 0x7e0c02fa, 0xff00ff02    ; 07188: v_mov_b32_dpp v6, v2 quad_perm:[3,3,3,3] row_mask:0xf bank_mask:0xf
    dd 0x06060903    ; 07190: v_add_f32_e32 v3, v3, v4
    dd 0xbf870091    ; 07194: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06060b03    ; 07198: v_add_f32_e32 v3, v3, v5
    dd 0x06060d03    ; 0719c: v_add_f32_e32 v3, v3, v6
    dd 0xbf870091    ; 071a0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06060607    ; 071a4: v_add_f32_e32 v3, s7, v3
    dd 0x7e065503    ; 071a8: v_rcp_f32_e32 v3, v3
    dd 0x7e000000    ; 071ac: v_nop
    dd 0xbf870005    ; 071b0: s_delay_alu instid0(TRANS32_DEP_1)
    dd 0x10040702    ; 071b4: v_mul_f32_e32 v2, v2, v3
    dd 0xbfa0ffcb    ; 071b8: s_branch 65483
    dd 0xbe9c0004    ; 071bc: s_mov_b32 s28, s4
    dd 0xbea40006    ; 071c0: s_mov_b32 s36, s6
    dd 0xbea6001e    ; 071c4: s_mov_b32 s38, s30
    dd 0xbea7001f    ; 071c8: s_mov_b32 s39, s31
    dd 0xbea80008    ; 071cc: s_mov_b32 s40, s8
    dd 0xbe8500ff, 0x00100001    ; 071d0: s_mov_b32 s5, 0x100001
    dd 0xbeaa001e    ; 071d8: s_mov_b32 s42, s30
    dd 0xbe8300c1    ; 071dc: s_mov_b32 s3, -1
    dd 0xbeab001f    ; 071e0: s_mov_b32 s43, s31
    dd 0xbf883f9f    ; 071e4: s_wait_alu depctr_va_vdst(3)
    dd 0xc405c07c, 0x408c383e, 0x00000042    ; 071e8: buffer_load_b128 v[62:65], v66, s[28:31], null offen scope:SCOPE_SYS
    dd 0xc405c07c, 0x408c4832, 0x00000042    ; 071f4: buffer_load_b128 v[50:53], v66, s[36:39], null offen scope:SCOPE_SYS
    dd 0xbf882f9f    ; 07200: s_wait_alu depctr_va_vdst(2)
    dd 0xc405c07c, 0x408c502e, 0x00000042    ; 07204: buffer_load_b128 v[46:49], v66, s[40:43], null offen scope:SCOPE_SYS
    dd 0xc405c07c, 0x408c580a, 0x00000042    ; 07210: buffer_load_b128 v[10:13], v66, s[44:47], null offen scope:SCOPE_SYS
    dd 0xbfc00002    ; 0721c: s_wait_loadcnt 0x2
    dd 0xcc084043, 0x1a02653e    ; 07220: v_pk_min_i16 v67, v62, v50
    dd 0xbfc00000    ; 07228: s_wait_loadcnt 0x0
    dd 0xbf870091    ; 0722c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcc314043, 0x1c2a5d43    ; 07230: v_pk_min3_i16 v67, v67, v46, v10
    dd 0x7c7486ff, 0xffff8000    ; 07238: v_cmp_eq_u16_e32 vcc_lo, 0x8000, v67.l
    dd 0xbf870002    ; 07240: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd43a1002, 0x020286ff, 0xffff8000    ; 07244: v_cmp_eq_u16_e64 s2, 0x8000, v67.h op_sel:[0,1,0]
    dd 0x8c6a026a    ; 07250: s_or_b32 vcc_lo, vcc_lo, s2
    dd 0xbfa30005    ; 07254: s_cbranch_vccz 5
    dd 0x8105c105    ; 07258: s_add_co_i32 s5, s5, -1
    dd 0xbf870009    ; 0725c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbf068005    ; 07260: s_cmp_eq_u32 s5, 0
    dd 0xbfa1ffdf    ; 07264: s_cbranch_scc0 65503
    dd 0xbe830080    ; 07268: s_mov_b32 s3, 0
    dd 0xbf870009    ; 0726c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b6a037e    ; 07270: s_and_b32 vcc_lo, exec_lo, s3
    dd 0xbfa4e44b    ; 07274: s_cbranch_vccnz 58443
    dd 0x8b6a147e    ; 07278: s_and_b32 vcc_lo, exec_lo, s20
    dd 0xbfa4e449    ; 0727c: s_cbranch_vccnz 58441
    dd 0xca100080, 0x43440081    ; 07280: v_dual_mov_b32 v67, 0 :: v_dual_mov_b32 v68, 1
    dd 0xbf880f9f    ; 07288: s_wait_alu depctr_va_vdst(0)
    dd 0xee06803c, 0x220c0000, 0x00000043    ; 0728c: global_store_b32 v67, v68, s[60:61] scope:SCOPE_SYS
    dd 0xbfa0e442    ; 07298: s_branch 58434
    dd 0xbe9c0004    ; 0729c: s_mov_b32 s28, s4
    dd 0xbe8e01ff, 0x00ffffff    ; 072a0: s_mov_b64 s[14:15], 0xffffff
    dd 0xbea40006    ; 072a8: s_mov_b32 s36, s6
    dd 0xbea80008    ; 072ac: s_mov_b32 s40, s8
    dd 0xbe9e01ff, 0x00ffffff    ; 072b0: s_mov_b64 s[30:31], 0xffffff
    dd 0x8c8cfe0a, 0x00000000, 0xfe000000    ; 072b8: s_or_b64 s[12:13], s[10:11], 0xfe00000000000000
    dd 0xbea6001e    ; 072c4: s_mov_b32 s38, s30
    dd 0xbea7001f    ; 072c8: s_mov_b32 s39, s31
    dd 0xbe8700ff, 0x00100001    ; 072cc: s_mov_b32 s7, 0x100001
    dd 0xbeaa001e    ; 072d4: s_mov_b32 s42, s30
    dd 0xbe8500c1    ; 072d8: s_mov_b32 s5, -1
    dd 0xbeab001f    ; 072dc: s_mov_b32 s43, s31
    dd 0xbf883f9f    ; 072e0: s_wait_alu depctr_va_vdst(3)
    dd 0xc405c07c, 0x408c3822, 0x00000001    ; 072e4: buffer_load_b128 v[34:37], v1, s[28:31], null offen scope:SCOPE_SYS
    dd 0xc405c07c, 0x408c4816, 0x00000001    ; 072f0: buffer_load_b128 v[22:25], v1, s[36:39], null offen scope:SCOPE_SYS
    dd 0xbf882f9f    ; 072fc: s_wait_alu depctr_va_vdst(2)
    dd 0xc405c07c, 0x408c5006, 0x00000001    ; 07300: buffer_load_b128 v[6:9], v1, s[40:43], null offen scope:SCOPE_SYS
    dd 0xc405c07c, 0x408c1802, 0x00000001    ; 0730c: buffer_load_b128 v[2:5], v1, s[12:15], null offen scope:SCOPE_SYS
    dd 0xbfc00002    ; 07318: s_wait_loadcnt 0x2
    dd 0xcc084026, 0x1a022d22    ; 0731c: v_pk_min_i16 v38, v34, v22
    dd 0xbfc00000    ; 07324: s_wait_loadcnt 0x0
    dd 0xbf870091    ; 07328: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcc314026, 0x1c0a0d26    ; 0732c: v_pk_min3_i16 v38, v38, v6, v2
    dd 0x7c744cff, 0xffff8000    ; 07334: v_cmp_eq_u16_e32 vcc_lo, 0x8000, v38.l
    dd 0xbf870002    ; 0733c: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd43a1002, 0x02024cff, 0xffff8000    ; 07340: v_cmp_eq_u16_e64 s2, 0x8000, v38.h op_sel:[0,1,0]
    dd 0x8c6a026a    ; 0734c: s_or_b32 vcc_lo, vcc_lo, s2
    dd 0xbfa30005    ; 07350: s_cbranch_vccz 5
    dd 0x8107c107    ; 07354: s_add_co_i32 s7, s7, -1
    dd 0xbf870009    ; 07358: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbf068007    ; 0735c: s_cmp_eq_u32 s7, 0
    dd 0xbfa1ffdf    ; 07360: s_cbranch_scc0 65503
    dd 0xbe850080    ; 07364: s_mov_b32 s5, 0
    dd 0xbf870009    ; 07368: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b6a057e    ; 0736c: s_and_b32 vcc_lo, exec_lo, s5
    dd 0xbfa4e8db    ; 07370: s_cbranch_vccnz 59611
    dd 0x8b6a147e    ; 07374: s_and_b32 vcc_lo, exec_lo, s20
    dd 0xbfa4e8d9    ; 07378: s_cbranch_vccnz 59609
    dd 0xca100080, 0x26260081    ; 0737c: v_dual_mov_b32 v38, 0 :: v_dual_mov_b32 v39, 1
    dd 0xbf880f9f    ; 07384: s_wait_alu depctr_va_vdst(0)
    dd 0xee06803c, 0x138c0000, 0x00000026    ; 07388: global_store_b32 v38, v39, s[60:61] scope:SCOPE_SYS
    dd 0xbfa0e8d2    ; 07394: s_branch 59602
    dd 0xbe9c0004    ; 07398: s_mov_b32 s28, s4
    dd 0xbea40006    ; 0739c: s_mov_b32 s36, s6
    dd 0xbea6001e    ; 073a0: s_mov_b32 s38, s30
    dd 0xbea7001f    ; 073a4: s_mov_b32 s39, s31
    dd 0xbea80008    ; 073a8: s_mov_b32 s40, s8
    dd 0xbe8900ff, 0x00100001    ; 073ac: s_mov_b32 s9, 0x100001
    dd 0xbeaa001e    ; 073b4: s_mov_b32 s42, s30
    dd 0xbe8700c1    ; 073b8: s_mov_b32 s7, -1
    dd 0xbeab001f    ; 073bc: s_mov_b32 s43, s31
    dd 0xbf883f9f    ; 073c0: s_wait_alu depctr_va_vdst(3)
    dd 0xc405c07c, 0x408c384a, 0x00000003    ; 073c4: buffer_load_b128 v[74:77], v3, s[28:31], null offen scope:SCOPE_SYS
    dd 0xc405c07c, 0x408c4846, 0x00000003    ; 073d0: buffer_load_b128 v[70:73], v3, s[36:39], null offen scope:SCOPE_SYS
    dd 0xbf882f9f    ; 073dc: s_wait_alu depctr_va_vdst(2)
    dd 0xc405c07c, 0x408c5042, 0x00000003    ; 073e0: buffer_load_b128 v[66:69], v3, s[40:43], null offen scope:SCOPE_SYS
    dd 0xc405c07c, 0x408c183e, 0x00000003    ; 073ec: buffer_load_b128 v[62:65], v3, s[12:15], null offen scope:SCOPE_SYS
    dd 0xbfc00002    ; 073f8: s_wait_loadcnt 0x2
    dd 0xcc084008, 0x1a028d4a    ; 073fc: v_pk_min_i16 v8, v74, v70
    dd 0xbfc00000    ; 07404: s_wait_loadcnt 0x0
    dd 0xbf870091    ; 07408: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcc314008, 0x1cfa8508    ; 0740c: v_pk_min3_i16 v8, v8, v66, v62
    dd 0x7c7410ff, 0xffff8000    ; 07414: v_cmp_eq_u16_e32 vcc_lo, 0x8000, v8.l
    dd 0xbf870002    ; 0741c: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd43a1002, 0x020210ff, 0xffff8000    ; 07420: v_cmp_eq_u16_e64 s2, 0x8000, v8.h op_sel:[0,1,0]
    dd 0x8c6a026a    ; 0742c: s_or_b32 vcc_lo, vcc_lo, s2
    dd 0xbfa30005    ; 07430: s_cbranch_vccz 5
    dd 0x8109c109    ; 07434: s_add_co_i32 s9, s9, -1
    dd 0xbf870009    ; 07438: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbf068009    ; 0743c: s_cmp_eq_u32 s9, 0
    dd 0xbfa1ffdf    ; 07440: s_cbranch_scc0 65503
    dd 0xbe870080    ; 07444: s_mov_b32 s7, 0
    dd 0xbf870009    ; 07448: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b6a077e    ; 0744c: s_and_b32 vcc_lo, exec_lo, s7
    dd 0xbfa4edca    ; 07450: s_cbranch_vccnz 60874
    dd 0x8b6a147e    ; 07454: s_and_b32 vcc_lo, exec_lo, s20
    dd 0xbfa4edc8    ; 07458: s_cbranch_vccnz 60872
    dd 0xca100080, 0x08080081    ; 0745c: v_dual_mov_b32 v8, 0 :: v_dual_mov_b32 v9, 1
    dd 0xbf880f9f    ; 07464: s_wait_alu depctr_va_vdst(0)
    dd 0xee06803c, 0x048c0000, 0x00000008    ; 07468: global_store_b32 v8, v9, s[60:61] scope:SCOPE_SYS
    dd 0xbfa0edc1    ; 07474: s_branch 60865
    dd 0xbe9c0004    ; 07478: s_mov_b32 s28, s4
    dd 0xbe8e01ff, 0x00ffffff    ; 0747c: s_mov_b64 s[14:15], 0xffffff
    dd 0xbea40006    ; 07484: s_mov_b32 s36, s6
    dd 0xbea80008    ; 07488: s_mov_b32 s40, s8
    dd 0xbe9e01ff, 0x00ffffff    ; 0748c: s_mov_b64 s[30:31], 0xffffff
    dd 0x8c8cfe0a, 0x00000000, 0xfe000000    ; 07494: s_or_b64 s[12:13], s[10:11], 0xfe00000000000000
    dd 0xbea6001e    ; 074a0: s_mov_b32 s38, s30
    dd 0xbea7001f    ; 074a4: s_mov_b32 s39, s31
    dd 0xbe8700ff, 0x00100001    ; 074a8: s_mov_b32 s7, 0x100001
    dd 0xbeaa001e    ; 074b0: s_mov_b32 s42, s30
    dd 0xbe8500c1    ; 074b4: s_mov_b32 s5, -1
    dd 0xbeab001f    ; 074b8: s_mov_b32 s43, s31
    dd 0xbf883f9f    ; 074bc: s_wait_alu depctr_va_vdst(3)
    dd 0xc405c07c, 0x408c382e, 0x00000067    ; 074c0: buffer_load_b128 v[46:49], v103, s[28:31], null offen scope:SCOPE_SYS
    dd 0xc405c07c, 0x408c482a, 0x00000067    ; 074cc: buffer_load_b128 v[42:45], v103, s[36:39], null offen scope:SCOPE_SYS
    dd 0xbf882f9f    ; 074d8: s_wait_alu depctr_va_vdst(2)
    dd 0xc405c07c, 0x408c5026, 0x00000067    ; 074dc: buffer_load_b128 v[38:41], v103, s[40:43], null offen scope:SCOPE_SYS
    dd 0xc405c07c, 0x408c1822, 0x00000067    ; 074e8: buffer_load_b128 v[34:37], v103, s[12:15], null offen scope:SCOPE_SYS
    dd 0xbfc00002    ; 074f4: s_wait_loadcnt 0x2
    dd 0xcc084009, 0x1a02552e    ; 074f8: v_pk_min_i16 v9, v46, v42
    dd 0xbfc00000    ; 07500: s_wait_loadcnt 0x0
    dd 0xbf870091    ; 07504: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcc314009, 0x1c8a4d09    ; 07508: v_pk_min3_i16 v9, v9, v38, v34
    dd 0x7c7412ff, 0xffff8000    ; 07510: v_cmp_eq_u16_e32 vcc_lo, 0x8000, v9.l
    dd 0xbf870002    ; 07518: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd43a1002, 0x020212ff, 0xffff8000    ; 0751c: v_cmp_eq_u16_e64 s2, 0x8000, v9.h op_sel:[0,1,0]
    dd 0x8c6a026a    ; 07528: s_or_b32 vcc_lo, vcc_lo, s2
    dd 0xbfa30005    ; 0752c: s_cbranch_vccz 5
    dd 0x8107c107    ; 07530: s_add_co_i32 s7, s7, -1
    dd 0xbf870009    ; 07534: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbf068007    ; 07538: s_cmp_eq_u32 s7, 0
    dd 0xbfa1ffdf    ; 0753c: s_cbranch_scc0 65503
    dd 0xbe850080    ; 07540: s_mov_b32 s5, 0
    dd 0xbf870009    ; 07544: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b6a057e    ; 07548: s_and_b32 vcc_lo, exec_lo, s5
    dd 0xbfa4f253    ; 0754c: s_cbranch_vccnz 62035
    dd 0x8b6a147e    ; 07550: s_and_b32 vcc_lo, exec_lo, s20
    dd 0xbfa4f251    ; 07554: s_cbranch_vccnz 62033
    dd 0xca100080, 0x09320081    ; 07558: v_dual_mov_b32 v9, 0 :: v_dual_mov_b32 v50, 1
    dd 0xbf880f9f    ; 07560: s_wait_alu depctr_va_vdst(0)
    dd 0xee06803c, 0x190c0000, 0x00000009    ; 07564: global_store_b32 v9, v50, s[60:61] scope:SCOPE_SYS
    dd 0xbfa0f24a    ; 07570: s_branch 62026
