; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT
; BF16 router for 385..1024 rows, 32 x 48 tile.
; LDS 327184 B, kernarg 96 B, code 29236 B.
bits 64

    db 0x10, 0xfe, 0x04, 0x00, 0x00, 0x00, 0x00, 0x00, 0x60, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00
    db 0x00, 0x01, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00
    db 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x50, 0x0e, 0x00, 0x00
    db 0x15, 0x00, 0x0f, 0xc0, 0x84, 0x00, 0x00, 0x00, 0x08, 0x04, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00
    times (256 - 64) db 0

    dd 0xb9800641, 0x00000001    ; 00000: s_setreg_imm32_b32 hwreg(HW_REG_WAVE_MODE, 25, 1), 1
    dd 0xbec00180    ; 00008: s_mov_b64 s[64:65], 0
    dd 0x7e000000    ; 0000c: v_nop
    dd 0xee174040, 0x00040000, 0x00000000    ; 00010: global_prefetch_b8 v0, s[64:65] scope:SCOPE_SE
    dd 0xb980081a, 0x00000002    ; 0001c: s_setreg_imm32_b32 hwreg(HW_REG_WAVE_SCHED_MODE, 0, 2), 2
    dd 0xf4102e00, 0xf8000040    ; 00024: s_load_b64 s[56:57], s[0:1], 0x40 nv
    dd 0x8b028f72    ; 0002c: s_and_b32 s2, ttmp6, 15
    dd 0xf4104d00, 0xf8000048    ; 00030: s_load_b128 s[52:55], s[0:1], 0x48 nv
    dd 0x9303ff72, 0x0004000c    ; 00038: s_bfe_u32 s3, ttmp6, 0x4000c
    dd 0xb884199c    ; 00040: s_getreg_b32 s4, hwreg(HW_REG_IB_STS2, 6, 4)
    dd 0x81058103    ; 00044: s_add_co_i32 s5, s3, 1
    dd 0xbf88ff83    ; 00048: s_wait_alu depctr_vm_vsrc(0)
    dd 0x96050575    ; 0004c: s_mul_i32 s5, ttmp9, s5
    dd 0xbf8704d9    ; 00050: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_4) | instid1(SALU_CYCLE_1)
    dd 0x81020502    ; 00054: s_add_co_i32 s2, s2, s5
    dd 0xbf068004    ; 00058: s_cmp_eq_u32 s4, 0
    dd 0x98020275    ; 0005c: s_cselect_b32 s2, ttmp9, s2
    dd 0xbfc70000    ; 00060: s_wait_kmcnt 0x0
    dd 0x8104ff34, 0xfffffbff    ; 00064: s_add_co_i32 s4, s52, 0xfffffbff
    dd 0xbf0aff04, 0xfffffc60    ; 0006c: s_cmp_lt_u32 s4, 0xfffffc60
    dd 0x980480c1    ; 00074: s_cselect_b32 s4, -1, 0
    dd 0xbf07ff35, 0x00000180    ; 00078: s_cmp_lg_u32 s53, 0x180
    dd 0x980580c1    ; 00080: s_cselect_b32 s5, -1, 0
    dd 0xbf078636    ; 00084: s_cmp_lg_u32 s54, 6
    dd 0x980680c1    ; 00088: s_cselect_b32 s6, -1, 0
    dd 0xbf870499    ; 0008c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8c050605    ; 00090: s_or_b32 s5, s5, s6
    dd 0x8c040405    ; 00094: s_or_b32 s4, s5, s4
    dd 0xbf048137    ; 00098: s_cmp_lt_i32 s55, 1
    dd 0x980580c1    ; 0009c: s_cselect_b32 s5, -1, 0
    dd 0xbf870499    ; 000a0: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8c040504    ; 000a4: s_or_b32 s4, s4, s5
    dd 0x8b047e04    ; 000a8: s_and_b32 s4, s4, exec_lo
    dd 0xbfa21bd5    ; 000ac: s_cbranch_scc1 7125
    dd 0x81049f34    ; 000b0: s_add_co_i32 s4, s52, 31
    dd 0xb885199c    ; 000b4: s_getreg_b32 s5, hwreg(HW_REG_IB_STS2, 6, 4)
    dd 0x85368504    ; 000b8: s_lshr_b32 s54, s4, 5
    dd 0xbf068005    ; 000bc: s_cmp_eq_u32 s5, 0
    dd 0x980480c1    ; 000c0: s_cselect_b32 s4, -1, 0
    dd 0xbf078303    ; 000c4: s_cmp_lg_u32 s3, 3
    dd 0x980380c1    ; 000c8: s_cselect_b32 s3, -1, 0
    dd 0x81058336    ; 000cc: s_add_co_i32 s5, s54, 3
    dd 0x8c210403    ; 000d0: s_or_b32 s33, s3, s4
    dd 0x8b03ff05, 0x000000fc    ; 000d4: s_and_b32 s3, s5, 0xfc
    dd 0x8b6a7e21    ; 000dc: s_and_b32 vcc_lo, s33, exec_lo
    dd 0x98030336    ; 000e0: s_cselect_b32 s3, s54, s3
    dd 0xbf870499    ; 000e4: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x84038303    ; 000e8: s_lshl_b32 s3, s3, 3
    dd 0xbf030302    ; 000ec: s_cmp_ge_i32 s2, s3
    dd 0xbfa21bc2    ; 000f0: s_cbranch_scc1 7106
    dd 0xf4108900, 0xf8000000    ; 000f4: s_load_b512 s[36:51], s[0:1], 0x0 nv
    dd 0x86049f02    ; 000fc: s_ashr_i32 s4, s2, 31
    dd 0xbf870499    ; 00100: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x85039e04    ; 00104: s_lshr_b32 s3, s4, 30
    dd 0x81030302    ; 00108: s_add_co_i32 s3, s2, s3
    dd 0xbf870009    ; 0010c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x86038203    ; 00110: s_ashr_i32 s3, s3, 2
    dd 0xbfa30005    ; 00114: s_cbranch_vccz 5
    dd 0x85049d04    ; 00118: s_lshr_b32 s4, s4, 29
    dd 0xbf870499    ; 0011c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x81040402    ; 00120: s_add_co_i32 s4, s2, s4
    dd 0x86358304    ; 00124: s_ashr_i32 s53, s4, 3
    dd 0xbfa00007    ; 00128: s_branch 7
    dd 0x85049b04    ; 0012c: s_lshr_b32 s4, s4, 27
    dd 0x84058203    ; 00130: s_lshl_b32 s5, s3, 2
    dd 0x81040402    ; 00134: s_add_co_i32 s4, s2, s4
    dd 0x81850502    ; 00138: s_sub_co_i32 s5, s2, s5
    dd 0x86048504    ; 0013c: s_ashr_i32 s4, s4, 5
    dd 0xbf870009    ; 00140: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x87b50504    ; 00144: s_lshl2_add_u32 s53, s4, s5
    dd 0xbe9e01eb    ; 00148: s_mov_b64 s[30:31], src_shared_base
    dd 0x8b6a7e21    ; 0014c: s_and_b32 vcc_lo, s33, exec_lo
    dd 0xbe9000b0    ; 00150: s_mov_b32 s16, 48
    dd 0xbe8b0080    ; 00154: s_mov_b32 s11, 0
    dd 0xbe8800a0    ; 00158: s_mov_b32 s8, 32
    dd 0xbe940081    ; 0015c: s_mov_b32 s20, 1
    dd 0xb0092800    ; 00160: s_movk_i32 s9, 0x2800
    dd 0xbe8500ff, 0x00800000    ; 00164: s_mov_b32 s5, 0x800000
    dd 0xbe8400ff, 0x07100000    ; 0016c: s_mov_b32 s4, 0x7100000
    dd 0x980a0302    ; 00174: s_cselect_b32 s10, s2, s3
    dd 0x8140c136    ; 00178: s_add_co_i32 s64, s54, -1
    dd 0x86029f0a    ; 0017c: s_ashr_i32 s2, s10, 31
    dd 0x89034035    ; 00180: s_min_i32 s3, s53, s64
    dd 0x85069d02    ; 00184: s_lshr_b32 s6, s2, 29
    dd 0x84028503    ; 00188: s_lshl_b32 s2, s3, 5
    dd 0x8106060a    ; 0018c: s_add_co_i32 s6, s10, s6
    dd 0x86039f02    ; 00190: s_ashr_i32 s3, s2, 31
    dd 0x8b0cc806    ; 00194: s_and_b32 s12, s6, -8
    dd 0xaa86ff02, 0x00002800    ; 00198: s_mul_u64 s[6:7], s[2:3], 0x2800
    dd 0x81c10c0a    ; 001a0: s_sub_co_i32 s65, s10, s12
    dd 0x81820234    ; 001a4: s_sub_co_i32 s2, s52, s2
    dd 0x961cb041    ; 001a8: s_mul_i32 s28, s65, 48
    dd 0x890aa002    ; 001ac: s_min_i32 s10, s2, 32
    dd 0x861d9f1c    ; 001b0: s_ashr_i32 s29, s28, 31
    dd 0xbfc70000    ; 001b4: s_wait_kmcnt 0x0
    dd 0xa9920624    ; 001b8: s_add_nc_u64 s[18:19], s[36:37], s[6:7]
    dd 0x8482821c    ; 001bc: s_lshl_b64 s[2:3], s[28:29], 2
    dd 0x8406900a    ; 001c0: s_lshl_b32 s6, s10, 16
    dd 0xa9960228    ; 001c4: s_add_nc_u64 s[22:23], s[40:41], s[2:3]
    dd 0xbe83000b    ; 001c8: s_mov_b32 s3, s11
    dd 0xbe870005    ; 001cc: s_mov_b32 s7, s5
    dd 0x36020087    ; 001d0: v_and_b32_e32 v1, 7, v0
    dd 0xbe8c0004    ; 001d4: s_mov_b32 s12, s4
    dd 0x7e040500    ; 001d8: v_readfirstlane_b32 s2, v0
    dd 0xbf8704a2    ; 001dc: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x16020286    ; 001e0: v_mul_u32_u24_e32 v1, 6, v1
    dd 0x85028502    ; 001e4: s_lshr_b32 s2, s2, 5
    dd 0x9642ff02, 0x00003600    ; 001e8: s_mul_i32 s66, s2, 0x3600
    dd 0xaa8eff02, 0x00000280    ; 001f0: s_mul_u64 s[14:15], s[2:3], 0x280
    dd 0x811eff42, 0x0000c610    ; 001f8: s_add_co_i32 s30, s66, 0xc610
    dd 0x30700282    ; 00200: v_lshlrev_b32_e32 v56, 2, v1
    dd 0xbe95001e    ; 00204: s_mov_b32 s21, s30
    dd 0x840a810e    ; 00208: s_lshl_b32 s10, s14, 1
    dd 0xbf880f9f    ; 0020c: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850001    ; 00210: s_clause 0x1
    dd 0xee054016, 0x00000036, 0x00001038    ; 00214: global_load_b64 v[54:55], v56, s[22:23] offset:16
    dd 0xee05c016, 0x00000032, 0x00000038    ; 00220: global_load_b128 v[50:53], v56, s[22:23]
    dd 0xa9a20a12    ; 0022c: s_add_nc_u64 s[34:35], s[18:19], s[10:11]
    dd 0xbe8a00ff, 0x00010000    ; 00230: s_mov_b32 s10, 0x10000
    dd 0x8b03ff23, 0x01ffffff    ; 00238: s_and_b32 s3, s35, 0x1ffffff
    dd 0xbfc50000    ; 00240: s_wait_xcnt 0x0
    dd 0xbe960022    ; 00244: s_mov_b32 s22, s34
    dd 0x8c17ff03, 0x80000000    ; 00248: s_or_b32 s23, s3, 0x80000000
    dd 0xbf870009    ; 00250: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xd0710001, 0x7c000000, 0x7c7c0414    ; 00254: tensor_load_to_lds s[20:23], s[4:11]
    dd 0x7e000000    ; 00260: v_nop
    dd 0xbfa40008    ; 00264: s_cbranch_vccnz 8
    dd 0xbf068080    ; 00268: s_cmp_eq_u32 0, 0
    dd 0xbe804fc1    ; 0026c: s_barrier_signal_isfirst -1
    dd 0xbf94ffff    ; 00270: s_barrier_wait 0xffff
    dd 0xbfa10001    ; 00274: s_cbranch_scc0 1
    dd 0xbe804ec3    ; 00278: s_barrier_signal -3
    dd 0xbf94fffd    ; 0027c: s_barrier_wait 0xfffd
    dd 0xbe8c00ff, 0x0710000f    ; 00280: s_mov_b32 s12, 0x710000f
    dd 0xbea401eb    ; 00288: s_mov_b64 s[36:37], src_shared_base
    dd 0x9603ff02, 0x00005100    ; 0028c: s_mul_i32 s3, s2, 0x5100
    dd 0xaa92ff1c, 0x00002800    ; 00294: s_mul_u64 s[18:19], s[28:29], 0x2800
    dd 0x8496810e    ; 0029c: s_lshl_b64 s[22:23], s[14:15], 1
    dd 0xbe8e00ff, 0x00300000    ; 002a0: s_mov_b32 s14, 0x300000
    dd 0xa9beff1e, 0x00001200    ; 002a8: s_add_nc_u64 s[62:63], s[30:31], 0x1200
    dd 0xa9baff1e, 0x00002400    ; 002b0: s_add_nc_u64 s[58:59], s[30:31], 0x2400
    dd 0x8124ff03, 0x00027610    ; 002b8: s_add_co_i32 s36, s3, 0x27610
    dd 0xa9921226    ; 002c0: s_add_nc_u64 s[18:19], s[38:39], s[18:19]
    dd 0xbe8d0005    ; 002c4: s_mov_b32 s13, s5
    dd 0xa9a61612    ; 002c8: s_add_nc_u64 s[38:39], s[18:19], s[22:23]
    dd 0xbe8f0005    ; 002cc: s_mov_b32 s15, s5
    dd 0x8b03ff27, 0x01ffffff    ; 002d0: s_and_b32 s3, s39, 0x1ffffff
    dd 0xbe910009    ; 002d8: s_mov_b32 s17, s9
    dd 0x8c17ff03, 0x80000000    ; 002dc: s_or_b32 s23, s3, 0x80000000
    dd 0xbe92000a    ; 002e4: s_mov_b32 s18, s10
    dd 0xbe93000b    ; 002e8: s_mov_b32 s19, s11
    dd 0xbe950024    ; 002ec: s_mov_b32 s21, s36
    dd 0xa9bcff24, 0x00001b00    ; 002f0: s_add_nc_u64 s[60:61], s[36:37], 0x1b00
    dd 0xa9a8ff24, 0x00003600    ; 002f8: s_add_nc_u64 s[40:41], s[36:37], 0x3600
    dd 0xbe960026    ; 00300: s_mov_b32 s22, s38
    dd 0x36040090    ; 00304: v_and_b32_e32 v2, 16, v0
    dd 0xbfcb000a    ; 00308: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c100000, 0x7c7c0c14    ; 0030c: tensor_load_to_lds s[20:23], s[12:19] th:TH_LOAD_NT
    dd 0x7e000000    ; 00318: v_nop
    dd 0xa996ff22, 0x00000080    ; 0031c: s_add_nc_u64 s[22:23], s[34:35], 0x80
    dd 0xbe95003e    ; 00324: s_mov_b32 s21, s62
    dd 0x8b03ff17, 0x01ffffff    ; 00328: s_and_b32 s3, s23, 0x1ffffff
    dd 0x3672008f    ; 00330: v_and_b32_e32 v57, 15, v0
    dd 0x8c17ff03, 0x80000000    ; 00334: s_or_b32 s23, s3, 0x80000000
    dd 0x30040481    ; 0033c: v_lshlrev_b32_e32 v2, 1, v2
    dd 0xbfcb000a    ; 00340: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x7c7c0414    ; 00344: tensor_load_to_lds s[20:23], s[4:11]
    dd 0x7e000000    ; 00350: v_nop
    dd 0xa996ff26, 0x00000080    ; 00354: s_add_nc_u64 s[22:23], s[38:39], 0x80
    dd 0xbe95003c    ; 0035c: s_mov_b32 s21, s60
    dd 0x8b03ff17, 0x01ffffff    ; 00360: s_and_b32 s3, s23, 0x1ffffff
    dd 0x160672ff, 0x00000090    ; 00368: v_mul_u32_u24_e32 v3, 0x90, v57
    dd 0x8c17ff03, 0x80000000    ; 00370: s_or_b32 s23, s3, 0x80000000
    dd 0xbfcb000a    ; 00378: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c100000, 0x7c7c0c14    ; 0037c: tensor_load_to_lds s[20:23], s[12:19] th:TH_LOAD_NT
    dd 0x7e000000    ; 00388: v_nop
    dd 0xbe95003a    ; 0038c: s_mov_b32 s21, s58
    dd 0xa996ff22, 0x00000100    ; 00390: s_add_nc_u64 s[22:23], s[34:35], 0x100
    dd 0xd655003b, 0x040a0642    ; 00398: v_add3_u32 v59, s66, v3, v2
    dd 0x8b03ff17, 0x01ffffff    ; 003a0: s_and_b32 s3, s23, 0x1ffffff
    dd 0xd655003a, 0x040a0624    ; 003a8: v_add3_u32 v58, s36, v3, v2
    dd 0x8c17ff03, 0x80000000    ; 003b0: s_or_b32 s23, s3, 0x80000000
    dd 0xbfcb000a    ; 003b8: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x7c7c0414    ; 003bc: tensor_load_to_lds s[20:23], s[4:11]
    dd 0x7e000000    ; 003c8: v_nop
    dd 0xbe950028    ; 003cc: s_mov_b32 s21, s40
    dd 0xa996ff26, 0x00000100    ; 003d0: s_add_nc_u64 s[22:23], s[38:39], 0x100
    dd 0xbf870499    ; 003d8: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8b03ff17, 0x01ffffff    ; 003dc: s_and_b32 s3, s23, 0x1ffffff
    dd 0x8c17ff03, 0x80000000    ; 003e4: s_or_b32 s23, s3, 0x80000000
    dd 0xbfcb000a    ; 003ec: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c100000, 0x7c7c0c14    ; 003f0: tensor_load_to_lds s[20:23], s[12:19] th:TH_LOAD_NT
    dd 0x7e000000    ; 003fc: v_nop
    dd 0xbfcb0004    ; 00400: s_wait_tensorcnt 0x4
    dd 0xbf880f9f    ; 00404: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc0010, 0x0e00003a    ; 00408: ds_load_b128 v[14:17], v58 offset:16
    dd 0xdbfcc610, 0x1200003b    ; 00410: ds_load_b128 v[18:21], v59 offset:50704
    dd 0xdbfcc620, 0x1600003b    ; 00418: ds_load_b128 v[22:25], v59 offset:50720
    dd 0xdbfc0000, 0x0a00003a    ; 00420: ds_load_b128 v[10:13], v58
    dd 0xdbfccf20, 0x4000003b    ; 00428: ds_load_b128 v[64:67], v59 offset:53024
    dd 0xdbfccf10, 0x3c00003b    ; 00430: ds_load_b128 v[60:63], v59 offset:53008
    dd 0xdbfc0900, 0x2a00003a    ; 00438: ds_load_b128 v[42:45], v58 offset:2304
    dd 0xdbfc0910, 0x2e00003a    ; 00440: ds_load_b128 v[46:49], v58 offset:2320
    dd 0xdbfc1200, 0x4400003a    ; 00448: ds_load_b128 v[68:71], v58 offset:4608
    dd 0xdbfc1210, 0x4800003a    ; 00450: ds_load_b128 v[72:75], v58 offset:4624
    dd 0xdbfc0040, 0x4c00003a    ; 00458: ds_load_b128 v[76:79], v58 offset:64
    dd 0xdbfc0050, 0x5000003a    ; 00460: ds_load_b128 v[80:83], v58 offset:80
    dd 0xdbfcc650, 0x5400003b    ; 00468: ds_load_b128 v[84:87], v59 offset:50768
    dd 0xdbfcc660, 0x5800003b    ; 00470: ds_load_b128 v[88:91], v59 offset:50784
    dd 0xdbfccf60, 0x6000003b    ; 00478: ds_load_b128 v[96:99], v59 offset:53088
    dd 0xdbfccf50, 0x5c00003b    ; 00480: ds_load_b128 v[92:95], v59 offset:53072
    dd 0xdbfc0950, 0x6800003a    ; 00488: ds_load_b128 v[104:107], v58 offset:2384
    dd 0xdbfc0940, 0x6400003a    ; 00490: ds_load_b128 v[100:103], v58 offset:2368
    dd 0xdbfc1250, 0x7000003a    ; 00498: ds_load_b128 v[112:115], v58 offset:4688
    dd 0xbfc6000f    ; 004a0: s_wait_dscnt 0xf
    dd 0xcc62001a, 0x1a02250a    ; 004a4: v_wmma_f32_16x16x32_bf16 v[26:33], v[10:17], v[18:25], 0
    dd 0xdbfc1240, 0x6c00003a    ; 004ac: ds_load_b128 v[108:111], v58 offset:4672
    dd 0xbfc6000e    ; 004b4: s_wait_dscnt 0xe
    dd 0xcc620002, 0x1a02790a    ; 004b8: v_wmma_f32_16x16x32_bf16 v[2:9], v[10:17], v[60:67], 0
    dd 0xbfc6000c    ; 004c0: s_wait_dscnt 0xc
    dd 0xcc620022, 0x1a02252a    ; 004c4: v_wmma_f32_16x16x32_bf16 v[34:41], v[42:49], v[18:25], 0
    dd 0xcc62000a, 0x1a02792a    ; 004cc: v_wmma_f32_16x16x32_bf16 v[10:17], v[42:49], v[60:67], 0
    dd 0xbfc6000a    ; 004d4: s_wait_dscnt 0xa
    dd 0xcc62002a, 0x1a022544    ; 004d8: v_wmma_f32_16x16x32_bf16 v[42:49], v[68:75], v[18:25], 0
    dd 0xcc620012, 0x1a027944    ; 004e0: v_wmma_f32_16x16x32_bf16 v[18:25], v[68:75], v[60:67], 0
    dd 0xbfc60006    ; 004e8: s_wait_dscnt 0x6
    dd 0xcc62001a, 0x1c6aa94c    ; 004ec: v_wmma_f32_16x16x32_bf16 v[26:33], v[76:83], v[84:91], v[26:33]
    dd 0xbfc60004    ; 004f4: s_wait_dscnt 0x4
    dd 0xcc620002, 0x1c0ab94c    ; 004f8: v_wmma_f32_16x16x32_bf16 v[2:9], v[76:83], v[92:99], v[2:9]
    dd 0xbfc60002    ; 00500: s_wait_dscnt 0x2
    dd 0xcc620022, 0x1c8aa964    ; 00504: v_wmma_f32_16x16x32_bf16 v[34:41], v[100:107], v[84:91], v[34:41]
    dd 0xcc62000a, 0x1c2ab964    ; 0050c: v_wmma_f32_16x16x32_bf16 v[10:17], v[100:107], v[92:99], v[10:17]
    dd 0xbfc60000    ; 00514: s_wait_dscnt 0x0
    dd 0xcc62002a, 0x1caaa96c    ; 00518: v_wmma_f32_16x16x32_bf16 v[42:49], v[108:115], v[84:91], v[42:49]
    dd 0xcc620012, 0x1c4ab96c    ; 00520: v_wmma_f32_16x16x32_bf16 v[18:25], v[108:115], v[92:99], v[18:25]
    dd 0xbfc60000    ; 00528: s_wait_dscnt 0x0
    dd 0xa996ff22, 0x00000180    ; 0052c: s_add_nc_u64 s[22:23], s[34:35], 0x180
    dd 0x8b6a7e21    ; 00534: s_and_b32 vcc_lo, s33, exec_lo
    dd 0x8b03ff17, 0x01ffffff    ; 00538: s_and_b32 s3, s23, 0x1ffffff
    dd 0xbe95001e    ; 00540: s_mov_b32 s21, s30
    dd 0x8c17ff03, 0x80000000    ; 00544: s_or_b32 s23, s3, 0x80000000
    dd 0xbf870009    ; 0054c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xd0710001, 0x7c000000, 0x7c7c0414    ; 00550: tensor_load_to_lds s[20:23], s[4:11]
    dd 0x7e000000    ; 0055c: v_nop
    dd 0xbfa40007    ; 00560: s_cbranch_vccnz 7
    dd 0xbf068080    ; 00564: s_cmp_eq_u32 0, 0
    dd 0xbe804fc1    ; 00568: s_barrier_signal_isfirst -1
    dd 0xbf94ffff    ; 0056c: s_barrier_wait 0xffff
    dd 0xbfa10001    ; 00570: s_cbranch_scc0 1
    dd 0xbe804ec3    ; 00574: s_barrier_signal -3
    dd 0xbf94fffd    ; 00578: s_barrier_wait 0xfffd
    dd 0xbe84000c    ; 0057c: s_mov_b32 s4, s12
    dd 0xbe990024    ; 00580: s_mov_b32 s25, s36
    dd 0xbe900004    ; 00584: s_mov_b32 s16, s4
    dd 0xbe92000e    ; 00588: s_mov_b32 s18, s14
    dd 0xa99aff26, 0x00000180    ; 0058c: s_add_nc_u64 s[26:27], s[38:39], 0x180
    dd 0xbe980081    ; 00594: s_mov_b32 s24, 1
    dd 0xbe97000b    ; 00598: s_mov_b32 s23, s11
    dd 0xbe96000a    ; 0059c: s_mov_b32 s22, s10
    dd 0xbe9400b0    ; 005a0: s_mov_b32 s20, 48
    dd 0xbe950009    ; 005a4: s_mov_b32 s21, s9
    dd 0x8b03ff1b, 0x01ffffff    ; 005a8: s_and_b32 s3, s27, 0x1ffffff
    dd 0xbe910005    ; 005b0: s_mov_b32 s17, s5
    dd 0xbe930005    ; 005b4: s_mov_b32 s19, s5
    dd 0x8c1bff03, 0x80000000    ; 005b8: s_or_b32 s27, s3, 0x80000000
    dd 0xbfcb000a    ; 005c0: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c100000, 0x7c7c1018    ; 005c4: tensor_load_to_lds s[24:27], s[16:23] th:TH_LOAD_NT
    dd 0x7e000000    ; 005d0: v_nop
    dd 0xbfcb0004    ; 005d4: s_wait_tensorcnt 0x4
    dd 0xbf886f9f    ; 005d8: s_wait_alu depctr_va_vdst(6)
    dd 0xdbfc1b10, 0x4000003a    ; 005dc: ds_load_b128 v[64:67], v58 offset:6928
    dd 0xdbfcd810, 0x4400003b    ; 005e4: ds_load_b128 v[68:71], v59 offset:55312
    dd 0xdbfcd820, 0x4800003b    ; 005ec: ds_load_b128 v[72:75], v59 offset:55328
    dd 0xdbfc1b00, 0x3c00003a    ; 005f4: ds_load_b128 v[60:63], v58 offset:6912
    dd 0xbf884f9f    ; 005fc: s_wait_alu depctr_va_vdst(4)
    dd 0xdbfce120, 0x5000003b    ; 00600: ds_load_b128 v[80:83], v59 offset:57632
    dd 0xdbfce110, 0x4c00003b    ; 00608: ds_load_b128 v[76:79], v59 offset:57616
    dd 0xbf881f9f    ; 00610: s_wait_alu depctr_va_vdst(1)
    dd 0xdbfc2400, 0x5400003a    ; 00614: ds_load_b128 v[84:87], v58 offset:9216
    dd 0xdbfc2410, 0x5800003a    ; 0061c: ds_load_b128 v[88:91], v58 offset:9232
    dd 0xbf880f9f    ; 00624: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc2d00, 0x5c00003a    ; 00628: ds_load_b128 v[92:95], v58 offset:11520
    dd 0xdbfc2d10, 0x6000003a    ; 00630: ds_load_b128 v[96:99], v58 offset:11536
    dd 0xdbfc1b40, 0x6400003a    ; 00638: ds_load_b128 v[100:103], v58 offset:6976
    dd 0xdbfc1b50, 0x6800003a    ; 00640: ds_load_b128 v[104:107], v58 offset:6992
    dd 0xdbfcd850, 0x6c00003b    ; 00648: ds_load_b128 v[108:111], v59 offset:55376
    dd 0xdbfcd860, 0x7000003b    ; 00650: ds_load_b128 v[112:115], v59 offset:55392
    dd 0xdbfce160, 0x7800003b    ; 00658: ds_load_b128 v[120:123], v59 offset:57696
    dd 0xdbfce150, 0x7400003b    ; 00660: ds_load_b128 v[116:119], v59 offset:57680
    dd 0xdbfc2450, 0x8000003a    ; 00668: ds_load_b128 v[128:131], v58 offset:9296
    dd 0xdbfc2440, 0x7c00003a    ; 00670: ds_load_b128 v[124:127], v58 offset:9280
    dd 0xdbfc2d50, 0x8800003a    ; 00678: ds_load_b128 v[136:139], v58 offset:11600
    dd 0xbfc6000f    ; 00680: s_wait_dscnt 0xf
    dd 0xcc62001a, 0x1c6a893c    ; 00684: v_wmma_f32_16x16x32_bf16 v[26:33], v[60:67], v[68:75], v[26:33]
    dd 0xdbfc2d40, 0x8400003a    ; 0068c: ds_load_b128 v[132:135], v58 offset:11584
    dd 0xbfc6000e    ; 00694: s_wait_dscnt 0xe
    dd 0xcc620002, 0x1c0a993c    ; 00698: v_wmma_f32_16x16x32_bf16 v[2:9], v[60:67], v[76:83], v[2:9]
    dd 0xbfc6000c    ; 006a0: s_wait_dscnt 0xc
    dd 0xcc620022, 0x1c8a8954    ; 006a4: v_wmma_f32_16x16x32_bf16 v[34:41], v[84:91], v[68:75], v[34:41]
    dd 0xcc62000a, 0x1c2a9954    ; 006ac: v_wmma_f32_16x16x32_bf16 v[10:17], v[84:91], v[76:83], v[10:17]
    dd 0xbfc6000a    ; 006b4: s_wait_dscnt 0xa
    dd 0xcc62002a, 0x1caa895c    ; 006b8: v_wmma_f32_16x16x32_bf16 v[42:49], v[92:99], v[68:75], v[42:49]
    dd 0xcc620012, 0x1c4a995c    ; 006c0: v_wmma_f32_16x16x32_bf16 v[18:25], v[92:99], v[76:83], v[18:25]
    dd 0xbfc60006    ; 006c8: s_wait_dscnt 0x6
    dd 0xcc62001a, 0x1c6ad964    ; 006cc: v_wmma_f32_16x16x32_bf16 v[26:33], v[100:107], v[108:115], v[26:33]
    dd 0xbfc60004    ; 006d4: s_wait_dscnt 0x4
    dd 0xcc620002, 0x1c0ae964    ; 006d8: v_wmma_f32_16x16x32_bf16 v[2:9], v[100:107], v[116:123], v[2:9]
    dd 0xbfc60002    ; 006e0: s_wait_dscnt 0x2
    dd 0xcc620022, 0x1c8ad97c    ; 006e4: v_wmma_f32_16x16x32_bf16 v[34:41], v[124:131], v[108:115], v[34:41]
    dd 0xcc62000a, 0x1c2ae97c    ; 006ec: v_wmma_f32_16x16x32_bf16 v[10:17], v[124:131], v[116:123], v[10:17]
    dd 0xbfc60000    ; 006f4: s_wait_dscnt 0x0
    dd 0xcc62002a, 0x1caad984    ; 006f8: v_wmma_f32_16x16x32_bf16 v[42:49], v[132:139], v[108:115], v[42:49]
    dd 0xcc620012, 0x1c4ae984    ; 00700: v_wmma_f32_16x16x32_bf16 v[18:25], v[132:139], v[116:123], v[18:25]
    dd 0xbfc60000    ; 00708: s_wait_dscnt 0x0
    dd 0xa99aff22, 0x00000200    ; 0070c: s_add_nc_u64 s[26:27], s[34:35], 0x200
    dd 0xbe8400ff, 0x07100000    ; 00714: s_mov_b32 s4, 0x7100000
    dd 0xbe99003e    ; 0071c: s_mov_b32 s25, s62
    dd 0x8b6a7e21    ; 00720: s_and_b32 vcc_lo, s33, exec_lo
    dd 0xbe870005    ; 00724: s_mov_b32 s7, s5
    dd 0x8b03ff1b, 0x01ffffff    ; 00728: s_and_b32 s3, s27, 0x1ffffff
    dd 0xbe900004    ; 00730: s_mov_b32 s16, s4
    dd 0x8c1bff03, 0x80000000    ; 00734: s_or_b32 s27, s3, 0x80000000
    dd 0xbf870009    ; 0073c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xd0710001, 0x7c000000, 0x7c7c0418    ; 00740: tensor_load_to_lds s[24:27], s[4:11]
    dd 0x7e000000    ; 0074c: v_nop
    dd 0xbfa40007    ; 00750: s_cbranch_vccnz 7
    dd 0xbf068080    ; 00754: s_cmp_eq_u32 0, 0
    dd 0xbe804fc1    ; 00758: s_barrier_signal_isfirst -1
    dd 0xbf94ffff    ; 0075c: s_barrier_wait 0xffff
    dd 0xbfa10001    ; 00760: s_cbranch_scc0 1
    dd 0xbe804ec3    ; 00764: s_barrier_signal -3
    dd 0xbf94fffd    ; 00768: s_barrier_wait 0xfffd
    dd 0xbe90000c    ; 0076c: s_mov_b32 s16, s12
    dd 0xbe99003c    ; 00770: s_mov_b32 s25, s60
    dd 0xbe910005    ; 00774: s_mov_b32 s17, s5
    dd 0xbe930005    ; 00778: s_mov_b32 s19, s5
    dd 0xbe950009    ; 0077c: s_mov_b32 s21, s9
    dd 0xbe96000a    ; 00780: s_mov_b32 s22, s10
    dd 0xbe97000b    ; 00784: s_mov_b32 s23, s11
    dd 0xa99aff26, 0x00000200    ; 00788: s_add_nc_u64 s[26:27], s[38:39], 0x200
    dd 0xbe9200ff, 0x00300000    ; 00790: s_mov_b32 s18, 0x300000
    dd 0x8b03ff1b, 0x01ffffff    ; 00798: s_and_b32 s3, s27, 0x1ffffff
    dd 0xbf870009    ; 007a0: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8c1bff03, 0x80000000    ; 007a4: s_or_b32 s27, s3, 0x80000000
    dd 0xbfcb000a    ; 007ac: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c100000, 0x7c7c1018    ; 007b0: tensor_load_to_lds s[24:27], s[16:23] th:TH_LOAD_NT
    dd 0x7e000000    ; 007bc: v_nop
    dd 0xbfcb0004    ; 007c0: s_wait_tensorcnt 0x4
    dd 0xbf88af9f    ; 007c4: s_wait_alu depctr_va_vdst(10)
    dd 0xdbfc3610, 0x4000003a    ; 007c8: ds_load_b128 v[64:67], v58 offset:13840
    dd 0xbf887f9f    ; 007d0: s_wait_alu depctr_va_vdst(7)
    dd 0xdbfcea10, 0x4400003b    ; 007d4: ds_load_b128 v[68:71], v59 offset:59920
    dd 0xdbfcea20, 0x4800003b    ; 007dc: ds_load_b128 v[72:75], v59 offset:59936
    dd 0xdbfc3600, 0x3c00003a    ; 007e4: ds_load_b128 v[60:63], v58 offset:13824
    dd 0xbf886f9f    ; 007ec: s_wait_alu depctr_va_vdst(6)
    dd 0xdbfcf320, 0x5000003b    ; 007f0: ds_load_b128 v[80:83], v59 offset:62240
    dd 0xdbfcf310, 0x4c00003b    ; 007f8: ds_load_b128 v[76:79], v59 offset:62224
    dd 0xdbfc3f00, 0x5400003a    ; 00800: ds_load_b128 v[84:87], v58 offset:16128
    dd 0xdbfc3f10, 0x5800003a    ; 00808: ds_load_b128 v[88:91], v58 offset:16144
    dd 0xdbfc4800, 0x5c00003a    ; 00810: ds_load_b128 v[92:95], v58 offset:18432
    dd 0xdbfc4810, 0x6000003a    ; 00818: ds_load_b128 v[96:99], v58 offset:18448
    dd 0xbf884f9f    ; 00820: s_wait_alu depctr_va_vdst(4)
    dd 0xdbfc3640, 0x6400003a    ; 00824: ds_load_b128 v[100:103], v58 offset:13888
    dd 0xdbfc3650, 0x6800003a    ; 0082c: ds_load_b128 v[104:107], v58 offset:13904
    dd 0xbf881f9f    ; 00834: s_wait_alu depctr_va_vdst(1)
    dd 0xdbfcea50, 0x6c00003b    ; 00838: ds_load_b128 v[108:111], v59 offset:59984
    dd 0xdbfcea60, 0x7000003b    ; 00840: ds_load_b128 v[112:115], v59 offset:60000
    dd 0xbf880f9f    ; 00848: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfcf360, 0x7800003b    ; 0084c: ds_load_b128 v[120:123], v59 offset:62304
    dd 0xdbfcf350, 0x7400003b    ; 00854: ds_load_b128 v[116:119], v59 offset:62288
    dd 0xdbfc3f50, 0x8000003a    ; 0085c: ds_load_b128 v[128:131], v58 offset:16208
    dd 0xdbfc3f40, 0x7c00003a    ; 00864: ds_load_b128 v[124:127], v58 offset:16192
    dd 0xdbfc4850, 0x8800003a    ; 0086c: ds_load_b128 v[136:139], v58 offset:18512
    dd 0xbfc6000f    ; 00874: s_wait_dscnt 0xf
    dd 0xcc62001a, 0x1c6a893c    ; 00878: v_wmma_f32_16x16x32_bf16 v[26:33], v[60:67], v[68:75], v[26:33]
    dd 0xdbfc4840, 0x8400003a    ; 00880: ds_load_b128 v[132:135], v58 offset:18496
    dd 0xbfc6000e    ; 00888: s_wait_dscnt 0xe
    dd 0xcc620002, 0x1c0a993c    ; 0088c: v_wmma_f32_16x16x32_bf16 v[2:9], v[60:67], v[76:83], v[2:9]
    dd 0xbfc6000c    ; 00894: s_wait_dscnt 0xc
    dd 0xcc620022, 0x1c8a8954    ; 00898: v_wmma_f32_16x16x32_bf16 v[34:41], v[84:91], v[68:75], v[34:41]
    dd 0xcc62000a, 0x1c2a9954    ; 008a0: v_wmma_f32_16x16x32_bf16 v[10:17], v[84:91], v[76:83], v[10:17]
    dd 0xbfc6000a    ; 008a8: s_wait_dscnt 0xa
    dd 0xcc62002a, 0x1caa895c    ; 008ac: v_wmma_f32_16x16x32_bf16 v[42:49], v[92:99], v[68:75], v[42:49]
    dd 0xcc620012, 0x1c4a995c    ; 008b4: v_wmma_f32_16x16x32_bf16 v[18:25], v[92:99], v[76:83], v[18:25]
    dd 0xbfc60006    ; 008bc: s_wait_dscnt 0x6
    dd 0xcc62001a, 0x1c6ad964    ; 008c0: v_wmma_f32_16x16x32_bf16 v[26:33], v[100:107], v[108:115], v[26:33]
    dd 0xbfc60004    ; 008c8: s_wait_dscnt 0x4
    dd 0xcc620002, 0x1c0ae964    ; 008cc: v_wmma_f32_16x16x32_bf16 v[2:9], v[100:107], v[116:123], v[2:9]
    dd 0xbfc60002    ; 008d4: s_wait_dscnt 0x2
    dd 0xcc620022, 0x1c8ad97c    ; 008d8: v_wmma_f32_16x16x32_bf16 v[34:41], v[124:131], v[108:115], v[34:41]
    dd 0xcc62000a, 0x1c2ae97c    ; 008e0: v_wmma_f32_16x16x32_bf16 v[10:17], v[124:131], v[116:123], v[10:17]
    dd 0xbfc60000    ; 008e8: s_wait_dscnt 0x0
    dd 0xcc62002a, 0x1caad984    ; 008ec: v_wmma_f32_16x16x32_bf16 v[42:49], v[132:139], v[108:115], v[42:49]
    dd 0xcc620012, 0x1c4ae984    ; 008f4: v_wmma_f32_16x16x32_bf16 v[18:25], v[132:139], v[116:123], v[18:25]
    dd 0xbfc60000    ; 008fc: s_wait_dscnt 0x0
    dd 0xa99aff22, 0x00000280    ; 00900: s_add_nc_u64 s[26:27], s[34:35], 0x280
    dd 0x8b6a7e21    ; 00908: s_and_b32 vcc_lo, s33, exec_lo
    dd 0x8b03ff1b, 0x01ffffff    ; 0090c: s_and_b32 s3, s27, 0x1ffffff
    dd 0xbe99003a    ; 00914: s_mov_b32 s25, s58
    dd 0x8c1bff03, 0x80000000    ; 00918: s_or_b32 s27, s3, 0x80000000
    dd 0xbf870009    ; 00920: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xd0710001, 0x7c000000, 0x7c7c0418    ; 00924: tensor_load_to_lds s[24:27], s[4:11]
    dd 0x7e000000    ; 00930: v_nop
    dd 0xbfa40007    ; 00934: s_cbranch_vccnz 7
    dd 0xbf068080    ; 00938: s_cmp_eq_u32 0, 0
    dd 0xbe804fc1    ; 0093c: s_barrier_signal_isfirst -1
    dd 0xbf94ffff    ; 00940: s_barrier_wait 0xffff
    dd 0xbfa10001    ; 00944: s_cbranch_scc0 1
    dd 0xbe804ec3    ; 00948: s_barrier_signal -3
    dd 0xbf94fffd    ; 0094c: s_barrier_wait 0xfffd
    dd 0xbe84000c    ; 00950: s_mov_b32 s4, s12
    dd 0xbe990028    ; 00954: s_mov_b32 s25, s40
    dd 0xbe900004    ; 00958: s_mov_b32 s16, s4
    dd 0xa99aff26, 0x00000280    ; 0095c: s_add_nc_u64 s[26:27], s[38:39], 0x280
    dd 0xbe97000b    ; 00964: s_mov_b32 s23, s11
    dd 0xbe96000a    ; 00968: s_mov_b32 s22, s10
    dd 0xbe950009    ; 0096c: s_mov_b32 s21, s9
    dd 0x8b03ff1b, 0x01ffffff    ; 00970: s_and_b32 s3, s27, 0x1ffffff
    dd 0xbe910005    ; 00978: s_mov_b32 s17, s5
    dd 0xbe930005    ; 0097c: s_mov_b32 s19, s5
    dd 0x8c1bff03, 0x80000000    ; 00980: s_or_b32 s27, s3, 0x80000000
    dd 0xbfcb000a    ; 00988: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c100000, 0x7c7c1018    ; 0098c: tensor_load_to_lds s[24:27], s[16:23] th:TH_LOAD_NT
    dd 0x7e000000    ; 00998: v_nop
    dd 0xbfcb0004    ; 0099c: s_wait_tensorcnt 0x4
    dd 0xbf88af9f    ; 009a0: s_wait_alu depctr_va_vdst(10)
    dd 0xdbfc0010, 0x4000003a    ; 009a4: ds_load_b128 v[64:67], v58 offset:16
    dd 0xbf887f9f    ; 009ac: s_wait_alu depctr_va_vdst(7)
    dd 0xdbfcc610, 0x4400003b    ; 009b0: ds_load_b128 v[68:71], v59 offset:50704
    dd 0xdbfcc620, 0x4800003b    ; 009b8: ds_load_b128 v[72:75], v59 offset:50720
    dd 0xdbfc0000, 0x3c00003a    ; 009c0: ds_load_b128 v[60:63], v58
    dd 0xbf886f9f    ; 009c8: s_wait_alu depctr_va_vdst(6)
    dd 0xdbfccf20, 0x5000003b    ; 009cc: ds_load_b128 v[80:83], v59 offset:53024
    dd 0xdbfccf10, 0x4c00003b    ; 009d4: ds_load_b128 v[76:79], v59 offset:53008
    dd 0xdbfc0900, 0x5400003a    ; 009dc: ds_load_b128 v[84:87], v58 offset:2304
    dd 0xdbfc0910, 0x5800003a    ; 009e4: ds_load_b128 v[88:91], v58 offset:2320
    dd 0xdbfc1200, 0x5c00003a    ; 009ec: ds_load_b128 v[92:95], v58 offset:4608
    dd 0xdbfc1210, 0x6000003a    ; 009f4: ds_load_b128 v[96:99], v58 offset:4624
    dd 0xbf884f9f    ; 009fc: s_wait_alu depctr_va_vdst(4)
    dd 0xdbfc0040, 0x6400003a    ; 00a00: ds_load_b128 v[100:103], v58 offset:64
    dd 0xdbfc0050, 0x6800003a    ; 00a08: ds_load_b128 v[104:107], v58 offset:80
    dd 0xbf881f9f    ; 00a10: s_wait_alu depctr_va_vdst(1)
    dd 0xdbfcc650, 0x6c00003b    ; 00a14: ds_load_b128 v[108:111], v59 offset:50768
    dd 0xdbfcc660, 0x7000003b    ; 00a1c: ds_load_b128 v[112:115], v59 offset:50784
    dd 0xbf880f9f    ; 00a24: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfccf60, 0x7800003b    ; 00a28: ds_load_b128 v[120:123], v59 offset:53088
    dd 0xdbfccf50, 0x7400003b    ; 00a30: ds_load_b128 v[116:119], v59 offset:53072
    dd 0xdbfc0950, 0x8000003a    ; 00a38: ds_load_b128 v[128:131], v58 offset:2384
    dd 0xdbfc0940, 0x7c00003a    ; 00a40: ds_load_b128 v[124:127], v58 offset:2368
    dd 0xdbfc1250, 0x8800003a    ; 00a48: ds_load_b128 v[136:139], v58 offset:4688
    dd 0xbfc6000f    ; 00a50: s_wait_dscnt 0xf
    dd 0xcc62001a, 0x1c6a893c    ; 00a54: v_wmma_f32_16x16x32_bf16 v[26:33], v[60:67], v[68:75], v[26:33]
    dd 0xdbfc1240, 0x8400003a    ; 00a5c: ds_load_b128 v[132:135], v58 offset:4672
    dd 0xbfc6000e    ; 00a64: s_wait_dscnt 0xe
    dd 0xcc620002, 0x1c0a993c    ; 00a68: v_wmma_f32_16x16x32_bf16 v[2:9], v[60:67], v[76:83], v[2:9]
    dd 0xbfc6000c    ; 00a70: s_wait_dscnt 0xc
    dd 0xcc620022, 0x1c8a8954    ; 00a74: v_wmma_f32_16x16x32_bf16 v[34:41], v[84:91], v[68:75], v[34:41]
    dd 0xcc62000a, 0x1c2a9954    ; 00a7c: v_wmma_f32_16x16x32_bf16 v[10:17], v[84:91], v[76:83], v[10:17]
    dd 0xbfc6000a    ; 00a84: s_wait_dscnt 0xa
    dd 0xcc62002a, 0x1caa895c    ; 00a88: v_wmma_f32_16x16x32_bf16 v[42:49], v[92:99], v[68:75], v[42:49]
    dd 0xcc620012, 0x1c4a995c    ; 00a90: v_wmma_f32_16x16x32_bf16 v[18:25], v[92:99], v[76:83], v[18:25]
    dd 0xbfc60006    ; 00a98: s_wait_dscnt 0x6
    dd 0xcc62001a, 0x1c6ad964    ; 00a9c: v_wmma_f32_16x16x32_bf16 v[26:33], v[100:107], v[108:115], v[26:33]
    dd 0xbfc60004    ; 00aa4: s_wait_dscnt 0x4
    dd 0xcc620002, 0x1c0ae964    ; 00aa8: v_wmma_f32_16x16x32_bf16 v[2:9], v[100:107], v[116:123], v[2:9]
    dd 0xbfc60002    ; 00ab0: s_wait_dscnt 0x2
    dd 0xcc620022, 0x1c8ad97c    ; 00ab4: v_wmma_f32_16x16x32_bf16 v[34:41], v[124:131], v[108:115], v[34:41]
    dd 0xcc62000a, 0x1c2ae97c    ; 00abc: v_wmma_f32_16x16x32_bf16 v[10:17], v[124:131], v[116:123], v[10:17]
    dd 0xbfc60000    ; 00ac4: s_wait_dscnt 0x0
    dd 0xcc62002a, 0x1caad984    ; 00ac8: v_wmma_f32_16x16x32_bf16 v[42:49], v[132:139], v[108:115], v[42:49]
    dd 0xcc620012, 0x1c4ae984    ; 00ad0: v_wmma_f32_16x16x32_bf16 v[18:25], v[132:139], v[116:123], v[18:25]
    dd 0xbfc60000    ; 00ad8: s_wait_dscnt 0x0
    dd 0xa99aff22, 0x00000300    ; 00adc: s_add_nc_u64 s[26:27], s[34:35], 0x300
    dd 0xbe8400ff, 0x07100000    ; 00ae4: s_mov_b32 s4, 0x7100000
    dd 0xbe99001e    ; 00aec: s_mov_b32 s25, s30
    dd 0x8b6a7e21    ; 00af0: s_and_b32 vcc_lo, s33, exec_lo
    dd 0xbe870005    ; 00af4: s_mov_b32 s7, s5
    dd 0x8b03ff1b, 0x01ffffff    ; 00af8: s_and_b32 s3, s27, 0x1ffffff
    dd 0xbe900004    ; 00b00: s_mov_b32 s16, s4
    dd 0x8c1bff03, 0x80000000    ; 00b04: s_or_b32 s27, s3, 0x80000000
    dd 0xbf870009    ; 00b0c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xd0710001, 0x7c000000, 0x7c7c0418    ; 00b10: tensor_load_to_lds s[24:27], s[4:11]
    dd 0x7e000000    ; 00b1c: v_nop
    dd 0xbfa40007    ; 00b20: s_cbranch_vccnz 7
    dd 0xbf068080    ; 00b24: s_cmp_eq_u32 0, 0
    dd 0xbe804fc1    ; 00b28: s_barrier_signal_isfirst -1
    dd 0xbf94ffff    ; 00b2c: s_barrier_wait 0xffff
    dd 0xbfa10001    ; 00b30: s_cbranch_scc0 1
    dd 0xbe804ec3    ; 00b34: s_barrier_signal -3
    dd 0xbf94fffd    ; 00b38: s_barrier_wait 0xfffd
    dd 0xbe90000c    ; 00b3c: s_mov_b32 s16, s12
    dd 0xbe990024    ; 00b40: s_mov_b32 s25, s36
    dd 0xbe910005    ; 00b44: s_mov_b32 s17, s5
    dd 0xbe930005    ; 00b48: s_mov_b32 s19, s5
    dd 0xbe950009    ; 00b4c: s_mov_b32 s21, s9
    dd 0xbe96000a    ; 00b50: s_mov_b32 s22, s10
    dd 0xbe97000b    ; 00b54: s_mov_b32 s23, s11
    dd 0xa99aff26, 0x00000300    ; 00b58: s_add_nc_u64 s[26:27], s[38:39], 0x300
    dd 0xbf870499    ; 00b60: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8b03ff1b, 0x01ffffff    ; 00b64: s_and_b32 s3, s27, 0x1ffffff
    dd 0x8c1bff03, 0x80000000    ; 00b6c: s_or_b32 s27, s3, 0x80000000
    dd 0xbfcb000a    ; 00b74: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c100000, 0x7c7c1018    ; 00b78: tensor_load_to_lds s[24:27], s[16:23] th:TH_LOAD_NT
    dd 0x7e000000    ; 00b84: v_nop
    dd 0xbfcb0004    ; 00b88: s_wait_tensorcnt 0x4
    dd 0xbf88af9f    ; 00b8c: s_wait_alu depctr_va_vdst(10)
    dd 0xdbfc1b10, 0x4000003a    ; 00b90: ds_load_b128 v[64:67], v58 offset:6928
    dd 0xbf887f9f    ; 00b98: s_wait_alu depctr_va_vdst(7)
    dd 0xdbfcd810, 0x4400003b    ; 00b9c: ds_load_b128 v[68:71], v59 offset:55312
    dd 0xdbfcd820, 0x4800003b    ; 00ba4: ds_load_b128 v[72:75], v59 offset:55328
    dd 0xdbfc1b00, 0x3c00003a    ; 00bac: ds_load_b128 v[60:63], v58 offset:6912
    dd 0xbf886f9f    ; 00bb4: s_wait_alu depctr_va_vdst(6)
    dd 0xdbfce120, 0x5000003b    ; 00bb8: ds_load_b128 v[80:83], v59 offset:57632
    dd 0xdbfce110, 0x4c00003b    ; 00bc0: ds_load_b128 v[76:79], v59 offset:57616
    dd 0xdbfc2400, 0x5400003a    ; 00bc8: ds_load_b128 v[84:87], v58 offset:9216
    dd 0xdbfc2410, 0x5800003a    ; 00bd0: ds_load_b128 v[88:91], v58 offset:9232
    dd 0xdbfc2d00, 0x5c00003a    ; 00bd8: ds_load_b128 v[92:95], v58 offset:11520
    dd 0xdbfc2d10, 0x6000003a    ; 00be0: ds_load_b128 v[96:99], v58 offset:11536
    dd 0xbf884f9f    ; 00be8: s_wait_alu depctr_va_vdst(4)
    dd 0xdbfc1b40, 0x6400003a    ; 00bec: ds_load_b128 v[100:103], v58 offset:6976
    dd 0xdbfc1b50, 0x6800003a    ; 00bf4: ds_load_b128 v[104:107], v58 offset:6992
    dd 0xbf881f9f    ; 00bfc: s_wait_alu depctr_va_vdst(1)
    dd 0xdbfcd850, 0x6c00003b    ; 00c00: ds_load_b128 v[108:111], v59 offset:55376
    dd 0xdbfcd860, 0x7000003b    ; 00c08: ds_load_b128 v[112:115], v59 offset:55392
    dd 0xbf880f9f    ; 00c10: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfce160, 0x7800003b    ; 00c14: ds_load_b128 v[120:123], v59 offset:57696
    dd 0xdbfce150, 0x7400003b    ; 00c1c: ds_load_b128 v[116:119], v59 offset:57680
    dd 0xdbfc2450, 0x8000003a    ; 00c24: ds_load_b128 v[128:131], v58 offset:9296
    dd 0xdbfc2440, 0x7c00003a    ; 00c2c: ds_load_b128 v[124:127], v58 offset:9280
    dd 0xdbfc2d50, 0x8800003a    ; 00c34: ds_load_b128 v[136:139], v58 offset:11600
    dd 0xbfc6000f    ; 00c3c: s_wait_dscnt 0xf
    dd 0xcc62001a, 0x1c6a893c    ; 00c40: v_wmma_f32_16x16x32_bf16 v[26:33], v[60:67], v[68:75], v[26:33]
    dd 0xdbfc2d40, 0x8400003a    ; 00c48: ds_load_b128 v[132:135], v58 offset:11584
    dd 0xbfc6000e    ; 00c50: s_wait_dscnt 0xe
    dd 0xcc620002, 0x1c0a993c    ; 00c54: v_wmma_f32_16x16x32_bf16 v[2:9], v[60:67], v[76:83], v[2:9]
    dd 0xbfc6000c    ; 00c5c: s_wait_dscnt 0xc
    dd 0xcc620022, 0x1c8a8954    ; 00c60: v_wmma_f32_16x16x32_bf16 v[34:41], v[84:91], v[68:75], v[34:41]
    dd 0xcc62000a, 0x1c2a9954    ; 00c68: v_wmma_f32_16x16x32_bf16 v[10:17], v[84:91], v[76:83], v[10:17]
    dd 0xbfc6000a    ; 00c70: s_wait_dscnt 0xa
    dd 0xcc62002a, 0x1caa895c    ; 00c74: v_wmma_f32_16x16x32_bf16 v[42:49], v[92:99], v[68:75], v[42:49]
    dd 0xcc620012, 0x1c4a995c    ; 00c7c: v_wmma_f32_16x16x32_bf16 v[18:25], v[92:99], v[76:83], v[18:25]
    dd 0xbfc60006    ; 00c84: s_wait_dscnt 0x6
    dd 0xcc62001a, 0x1c6ad964    ; 00c88: v_wmma_f32_16x16x32_bf16 v[26:33], v[100:107], v[108:115], v[26:33]
    dd 0xbfc60004    ; 00c90: s_wait_dscnt 0x4
    dd 0xcc620002, 0x1c0ae964    ; 00c94: v_wmma_f32_16x16x32_bf16 v[2:9], v[100:107], v[116:123], v[2:9]
    dd 0xbfc60002    ; 00c9c: s_wait_dscnt 0x2
    dd 0xcc620022, 0x1c8ad97c    ; 00ca0: v_wmma_f32_16x16x32_bf16 v[34:41], v[124:131], v[108:115], v[34:41]
    dd 0xcc62000a, 0x1c2ae97c    ; 00ca8: v_wmma_f32_16x16x32_bf16 v[10:17], v[124:131], v[116:123], v[10:17]
    dd 0xbfc60000    ; 00cb0: s_wait_dscnt 0x0
    dd 0xcc62002a, 0x1caad984    ; 00cb4: v_wmma_f32_16x16x32_bf16 v[42:49], v[132:139], v[108:115], v[42:49]
    dd 0xcc620012, 0x1c4ae984    ; 00cbc: v_wmma_f32_16x16x32_bf16 v[18:25], v[132:139], v[116:123], v[18:25]
    dd 0xbfc60000    ; 00cc4: s_wait_dscnt 0x0
    dd 0xa99aff22, 0x00000380    ; 00cc8: s_add_nc_u64 s[26:27], s[34:35], 0x380
    dd 0x8b6a7e21    ; 00cd0: s_and_b32 vcc_lo, s33, exec_lo
    dd 0x8b03ff1b, 0x01ffffff    ; 00cd4: s_and_b32 s3, s27, 0x1ffffff
    dd 0xbe99003e    ; 00cdc: s_mov_b32 s25, s62
    dd 0x8c1bff03, 0x80000000    ; 00ce0: s_or_b32 s27, s3, 0x80000000
    dd 0xbf870009    ; 00ce8: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xd0710001, 0x7c000000, 0x7c7c0418    ; 00cec: tensor_load_to_lds s[24:27], s[4:11]
    dd 0x7e000000    ; 00cf8: v_nop
    dd 0xbfa40007    ; 00cfc: s_cbranch_vccnz 7
    dd 0xbf068080    ; 00d00: s_cmp_eq_u32 0, 0
    dd 0xbe804fc1    ; 00d04: s_barrier_signal_isfirst -1
    dd 0xbf94ffff    ; 00d08: s_barrier_wait 0xffff
    dd 0xbfa10001    ; 00d0c: s_cbranch_scc0 1
    dd 0xbe804ec3    ; 00d10: s_barrier_signal -3
    dd 0xbf94fffd    ; 00d14: s_barrier_wait 0xfffd
    dd 0xbe84000c    ; 00d18: s_mov_b32 s4, s12
    dd 0xbe99003c    ; 00d1c: s_mov_b32 s25, s60
    dd 0xbe900004    ; 00d20: s_mov_b32 s16, s4
    dd 0xa99aff26, 0x00000380    ; 00d24: s_add_nc_u64 s[26:27], s[38:39], 0x380
    dd 0xbe97000b    ; 00d2c: s_mov_b32 s23, s11
    dd 0xbe96000a    ; 00d30: s_mov_b32 s22, s10
    dd 0xbe950009    ; 00d34: s_mov_b32 s21, s9
    dd 0x8b03ff1b, 0x01ffffff    ; 00d38: s_and_b32 s3, s27, 0x1ffffff
    dd 0xbe910005    ; 00d40: s_mov_b32 s17, s5
    dd 0xbe930005    ; 00d44: s_mov_b32 s19, s5
    dd 0x8c1bff03, 0x80000000    ; 00d48: s_or_b32 s27, s3, 0x80000000
    dd 0xbfcb000a    ; 00d50: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c100000, 0x7c7c1018    ; 00d54: tensor_load_to_lds s[24:27], s[16:23] th:TH_LOAD_NT
    dd 0x7e000000    ; 00d60: v_nop
    dd 0xbfcb0004    ; 00d64: s_wait_tensorcnt 0x4
    dd 0xbf88af9f    ; 00d68: s_wait_alu depctr_va_vdst(10)
    dd 0xdbfc3610, 0x4000003a    ; 00d6c: ds_load_b128 v[64:67], v58 offset:13840
    dd 0xbf887f9f    ; 00d74: s_wait_alu depctr_va_vdst(7)
    dd 0xdbfcea10, 0x4400003b    ; 00d78: ds_load_b128 v[68:71], v59 offset:59920
    dd 0xdbfcea20, 0x4800003b    ; 00d80: ds_load_b128 v[72:75], v59 offset:59936
    dd 0xdbfc3600, 0x3c00003a    ; 00d88: ds_load_b128 v[60:63], v58 offset:13824
    dd 0xbf886f9f    ; 00d90: s_wait_alu depctr_va_vdst(6)
    dd 0xdbfcf320, 0x5000003b    ; 00d94: ds_load_b128 v[80:83], v59 offset:62240
    dd 0xdbfcf310, 0x4c00003b    ; 00d9c: ds_load_b128 v[76:79], v59 offset:62224
    dd 0xdbfc3f00, 0x5400003a    ; 00da4: ds_load_b128 v[84:87], v58 offset:16128
    dd 0xdbfc3f10, 0x5800003a    ; 00dac: ds_load_b128 v[88:91], v58 offset:16144
    dd 0xdbfc4800, 0x5c00003a    ; 00db4: ds_load_b128 v[92:95], v58 offset:18432
    dd 0xdbfc4810, 0x6000003a    ; 00dbc: ds_load_b128 v[96:99], v58 offset:18448
    dd 0xbf884f9f    ; 00dc4: s_wait_alu depctr_va_vdst(4)
    dd 0xdbfc3640, 0x6400003a    ; 00dc8: ds_load_b128 v[100:103], v58 offset:13888
    dd 0xdbfc3650, 0x6800003a    ; 00dd0: ds_load_b128 v[104:107], v58 offset:13904
    dd 0xbf881f9f    ; 00dd8: s_wait_alu depctr_va_vdst(1)
    dd 0xdbfcea50, 0x6c00003b    ; 00ddc: ds_load_b128 v[108:111], v59 offset:59984
    dd 0xdbfcea60, 0x7000003b    ; 00de4: ds_load_b128 v[112:115], v59 offset:60000
    dd 0xbf880f9f    ; 00dec: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfcf360, 0x7800003b    ; 00df0: ds_load_b128 v[120:123], v59 offset:62304
    dd 0xdbfcf350, 0x7400003b    ; 00df8: ds_load_b128 v[116:119], v59 offset:62288
    dd 0xdbfc3f50, 0x8000003a    ; 00e00: ds_load_b128 v[128:131], v58 offset:16208
    dd 0xdbfc3f40, 0x7c00003a    ; 00e08: ds_load_b128 v[124:127], v58 offset:16192
    dd 0xdbfc4850, 0x8800003a    ; 00e10: ds_load_b128 v[136:139], v58 offset:18512
    dd 0xbfc6000f    ; 00e18: s_wait_dscnt 0xf
    dd 0xcc62001a, 0x1c6a893c    ; 00e1c: v_wmma_f32_16x16x32_bf16 v[26:33], v[60:67], v[68:75], v[26:33]
    dd 0xdbfc4840, 0x8400003a    ; 00e24: ds_load_b128 v[132:135], v58 offset:18496
    dd 0xbfc6000e    ; 00e2c: s_wait_dscnt 0xe
    dd 0xcc620002, 0x1c0a993c    ; 00e30: v_wmma_f32_16x16x32_bf16 v[2:9], v[60:67], v[76:83], v[2:9]
    dd 0xbfc6000c    ; 00e38: s_wait_dscnt 0xc
    dd 0xcc620022, 0x1c8a8954    ; 00e3c: v_wmma_f32_16x16x32_bf16 v[34:41], v[84:91], v[68:75], v[34:41]
    dd 0xcc62000a, 0x1c2a9954    ; 00e44: v_wmma_f32_16x16x32_bf16 v[10:17], v[84:91], v[76:83], v[10:17]
    dd 0xbfc6000a    ; 00e4c: s_wait_dscnt 0xa
    dd 0xcc62002a, 0x1caa895c    ; 00e50: v_wmma_f32_16x16x32_bf16 v[42:49], v[92:99], v[68:75], v[42:49]
    dd 0xcc620012, 0x1c4a995c    ; 00e58: v_wmma_f32_16x16x32_bf16 v[18:25], v[92:99], v[76:83], v[18:25]
    dd 0xbfc60006    ; 00e60: s_wait_dscnt 0x6
    dd 0xcc62001a, 0x1c6ad964    ; 00e64: v_wmma_f32_16x16x32_bf16 v[26:33], v[100:107], v[108:115], v[26:33]
    dd 0xbfc60004    ; 00e6c: s_wait_dscnt 0x4
    dd 0xcc620002, 0x1c0ae964    ; 00e70: v_wmma_f32_16x16x32_bf16 v[2:9], v[100:107], v[116:123], v[2:9]
    dd 0xbfc60002    ; 00e78: s_wait_dscnt 0x2
    dd 0xcc620022, 0x1c8ad97c    ; 00e7c: v_wmma_f32_16x16x32_bf16 v[34:41], v[124:131], v[108:115], v[34:41]
    dd 0xcc62000a, 0x1c2ae97c    ; 00e84: v_wmma_f32_16x16x32_bf16 v[10:17], v[124:131], v[116:123], v[10:17]
    dd 0xbfc60000    ; 00e8c: s_wait_dscnt 0x0
    dd 0xcc62002a, 0x1caad984    ; 00e90: v_wmma_f32_16x16x32_bf16 v[42:49], v[132:139], v[108:115], v[42:49]
    dd 0xcc620012, 0x1c4ae984    ; 00e98: v_wmma_f32_16x16x32_bf16 v[18:25], v[132:139], v[116:123], v[18:25]
    dd 0xbfc60000    ; 00ea0: s_wait_dscnt 0x0
    dd 0xa99aff22, 0x00000400    ; 00ea4: s_add_nc_u64 s[26:27], s[34:35], 0x400
    dd 0xbe8400ff, 0x07100000    ; 00eac: s_mov_b32 s4, 0x7100000
    dd 0xbe99003a    ; 00eb4: s_mov_b32 s25, s58
    dd 0x8b6a7e21    ; 00eb8: s_and_b32 vcc_lo, s33, exec_lo
    dd 0xbe870005    ; 00ebc: s_mov_b32 s7, s5
    dd 0x8b03ff1b, 0x01ffffff    ; 00ec0: s_and_b32 s3, s27, 0x1ffffff
    dd 0xbe900004    ; 00ec8: s_mov_b32 s16, s4
    dd 0x8c1bff03, 0x80000000    ; 00ecc: s_or_b32 s27, s3, 0x80000000
    dd 0xbf870009    ; 00ed4: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xd0710001, 0x7c000000, 0x7c7c0418    ; 00ed8: tensor_load_to_lds s[24:27], s[4:11]
    dd 0x7e000000    ; 00ee4: v_nop
    dd 0xbfa40007    ; 00ee8: s_cbranch_vccnz 7
    dd 0xbf068080    ; 00eec: s_cmp_eq_u32 0, 0
    dd 0xbe804fc1    ; 00ef0: s_barrier_signal_isfirst -1
    dd 0xbf94ffff    ; 00ef4: s_barrier_wait 0xffff
    dd 0xbfa10001    ; 00ef8: s_cbranch_scc0 1
    dd 0xbe804ec3    ; 00efc: s_barrier_signal -3
    dd 0xbf94fffd    ; 00f00: s_barrier_wait 0xfffd
    dd 0xbe90000c    ; 00f04: s_mov_b32 s16, s12
    dd 0xbe990028    ; 00f08: s_mov_b32 s25, s40
    dd 0xbe910005    ; 00f0c: s_mov_b32 s17, s5
    dd 0xbe930005    ; 00f10: s_mov_b32 s19, s5
    dd 0xbe950009    ; 00f14: s_mov_b32 s21, s9
    dd 0xbe96000a    ; 00f18: s_mov_b32 s22, s10
    dd 0xbe97000b    ; 00f1c: s_mov_b32 s23, s11
    dd 0xa99aff26, 0x00000400    ; 00f20: s_add_nc_u64 s[26:27], s[38:39], 0x400
    dd 0xbf870499    ; 00f28: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8b03ff1b, 0x01ffffff    ; 00f2c: s_and_b32 s3, s27, 0x1ffffff
    dd 0x8c1bff03, 0x80000000    ; 00f34: s_or_b32 s27, s3, 0x80000000
    dd 0xbfcb000a    ; 00f3c: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c100000, 0x7c7c1018    ; 00f40: tensor_load_to_lds s[24:27], s[16:23] th:TH_LOAD_NT
    dd 0x7e000000    ; 00f4c: v_nop
    dd 0xbfcb0004    ; 00f50: s_wait_tensorcnt 0x4
    dd 0xbf88af9f    ; 00f54: s_wait_alu depctr_va_vdst(10)
    dd 0xdbfc0010, 0x4000003a    ; 00f58: ds_load_b128 v[64:67], v58 offset:16
    dd 0xbf887f9f    ; 00f60: s_wait_alu depctr_va_vdst(7)
    dd 0xdbfcc610, 0x4400003b    ; 00f64: ds_load_b128 v[68:71], v59 offset:50704
    dd 0xdbfcc620, 0x4800003b    ; 00f6c: ds_load_b128 v[72:75], v59 offset:50720
    dd 0xdbfc0000, 0x3c00003a    ; 00f74: ds_load_b128 v[60:63], v58
    dd 0xbf886f9f    ; 00f7c: s_wait_alu depctr_va_vdst(6)
    dd 0xdbfccf20, 0x5000003b    ; 00f80: ds_load_b128 v[80:83], v59 offset:53024
    dd 0xdbfccf10, 0x4c00003b    ; 00f88: ds_load_b128 v[76:79], v59 offset:53008
    dd 0xdbfc0900, 0x5400003a    ; 00f90: ds_load_b128 v[84:87], v58 offset:2304
    dd 0xdbfc0910, 0x5800003a    ; 00f98: ds_load_b128 v[88:91], v58 offset:2320
    dd 0xdbfc1200, 0x5c00003a    ; 00fa0: ds_load_b128 v[92:95], v58 offset:4608
    dd 0xdbfc1210, 0x6000003a    ; 00fa8: ds_load_b128 v[96:99], v58 offset:4624
    dd 0xbf884f9f    ; 00fb0: s_wait_alu depctr_va_vdst(4)
    dd 0xdbfc0040, 0x6400003a    ; 00fb4: ds_load_b128 v[100:103], v58 offset:64
    dd 0xdbfc0050, 0x6800003a    ; 00fbc: ds_load_b128 v[104:107], v58 offset:80
    dd 0xbf881f9f    ; 00fc4: s_wait_alu depctr_va_vdst(1)
    dd 0xdbfcc650, 0x6c00003b    ; 00fc8: ds_load_b128 v[108:111], v59 offset:50768
    dd 0xdbfcc660, 0x7000003b    ; 00fd0: ds_load_b128 v[112:115], v59 offset:50784
    dd 0xbf880f9f    ; 00fd8: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfccf60, 0x7800003b    ; 00fdc: ds_load_b128 v[120:123], v59 offset:53088
    dd 0xdbfccf50, 0x7400003b    ; 00fe4: ds_load_b128 v[116:119], v59 offset:53072
    dd 0xdbfc0950, 0x8000003a    ; 00fec: ds_load_b128 v[128:131], v58 offset:2384
    dd 0xdbfc0940, 0x7c00003a    ; 00ff4: ds_load_b128 v[124:127], v58 offset:2368
    dd 0xdbfc1250, 0x8800003a    ; 00ffc: ds_load_b128 v[136:139], v58 offset:4688
    dd 0xbfc6000f    ; 01004: s_wait_dscnt 0xf
    dd 0xcc62001a, 0x1c6a893c    ; 01008: v_wmma_f32_16x16x32_bf16 v[26:33], v[60:67], v[68:75], v[26:33]
    dd 0xdbfc1240, 0x8400003a    ; 01010: ds_load_b128 v[132:135], v58 offset:4672
    dd 0xbfc6000e    ; 01018: s_wait_dscnt 0xe
    dd 0xcc620002, 0x1c0a993c    ; 0101c: v_wmma_f32_16x16x32_bf16 v[2:9], v[60:67], v[76:83], v[2:9]
    dd 0xbfc6000c    ; 01024: s_wait_dscnt 0xc
    dd 0xcc620022, 0x1c8a8954    ; 01028: v_wmma_f32_16x16x32_bf16 v[34:41], v[84:91], v[68:75], v[34:41]
    dd 0xcc62000a, 0x1c2a9954    ; 01030: v_wmma_f32_16x16x32_bf16 v[10:17], v[84:91], v[76:83], v[10:17]
    dd 0xbfc6000a    ; 01038: s_wait_dscnt 0xa
    dd 0xcc62002a, 0x1caa895c    ; 0103c: v_wmma_f32_16x16x32_bf16 v[42:49], v[92:99], v[68:75], v[42:49]
    dd 0xcc620012, 0x1c4a995c    ; 01044: v_wmma_f32_16x16x32_bf16 v[18:25], v[92:99], v[76:83], v[18:25]
    dd 0xbfc60006    ; 0104c: s_wait_dscnt 0x6
    dd 0xcc62001a, 0x1c6ad964    ; 01050: v_wmma_f32_16x16x32_bf16 v[26:33], v[100:107], v[108:115], v[26:33]
    dd 0xbfc60004    ; 01058: s_wait_dscnt 0x4
    dd 0xcc620002, 0x1c0ae964    ; 0105c: v_wmma_f32_16x16x32_bf16 v[2:9], v[100:107], v[116:123], v[2:9]
    dd 0xbfc60002    ; 01064: s_wait_dscnt 0x2
    dd 0xcc620022, 0x1c8ad97c    ; 01068: v_wmma_f32_16x16x32_bf16 v[34:41], v[124:131], v[108:115], v[34:41]
    dd 0xcc62000a, 0x1c2ae97c    ; 01070: v_wmma_f32_16x16x32_bf16 v[10:17], v[124:131], v[116:123], v[10:17]
    dd 0xbfc60000    ; 01078: s_wait_dscnt 0x0
    dd 0xcc62002a, 0x1caad984    ; 0107c: v_wmma_f32_16x16x32_bf16 v[42:49], v[132:139], v[108:115], v[42:49]
    dd 0xcc620012, 0x1c4ae984    ; 01084: v_wmma_f32_16x16x32_bf16 v[18:25], v[132:139], v[116:123], v[18:25]
    dd 0xbfc60000    ; 0108c: s_wait_dscnt 0x0
    dd 0xa99aff22, 0x00000480    ; 01090: s_add_nc_u64 s[26:27], s[34:35], 0x480
    dd 0x8b6a7e21    ; 01098: s_and_b32 vcc_lo, s33, exec_lo
    dd 0x8b03ff1b, 0x01ffffff    ; 0109c: s_and_b32 s3, s27, 0x1ffffff
    dd 0xbe99001e    ; 010a4: s_mov_b32 s25, s30
    dd 0x8c1bff03, 0x80000000    ; 010a8: s_or_b32 s27, s3, 0x80000000
    dd 0xbf870009    ; 010b0: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xd0710001, 0x7c000000, 0x7c7c0418    ; 010b4: tensor_load_to_lds s[24:27], s[4:11]
    dd 0x7e000000    ; 010c0: v_nop
    dd 0xbfa40007    ; 010c4: s_cbranch_vccnz 7
    dd 0xbf068080    ; 010c8: s_cmp_eq_u32 0, 0
    dd 0xbe804fc1    ; 010cc: s_barrier_signal_isfirst -1
    dd 0xbf94ffff    ; 010d0: s_barrier_wait 0xffff
    dd 0xbfa10001    ; 010d4: s_cbranch_scc0 1
    dd 0xbe804ec3    ; 010d8: s_barrier_signal -3
    dd 0xbf94fffd    ; 010dc: s_barrier_wait 0xfffd
    dd 0xbe84000c    ; 010e0: s_mov_b32 s4, s12
    dd 0xa98eff26, 0x00000480    ; 010e4: s_add_nc_u64 s[14:15], s[38:39], 0x480
    dd 0xbe8c0081    ; 010ec: s_mov_b32 s12, 1
    dd 0xbe8d0024    ; 010f0: s_mov_b32 s13, s36
    dd 0xbe860012    ; 010f4: s_mov_b32 s6, s18
    dd 0xbe8800b0    ; 010f8: s_mov_b32 s8, 48
    dd 0x8b03ff0f, 0x01ffffff    ; 010fc: s_and_b32 s3, s15, 0x1ffffff
    dd 0xbe870005    ; 01104: s_mov_b32 s7, s5
    dd 0x8c0fff03, 0x80000000    ; 01108: s_or_b32 s15, s3, 0x80000000
    dd 0xbfcb000a    ; 01110: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c100000, 0x7c7c040c    ; 01114: tensor_load_to_lds s[12:15], s[4:11] th:TH_LOAD_NT
    dd 0x7e000000    ; 01120: v_nop
    dd 0xbfcb0004    ; 01124: s_wait_tensorcnt 0x4
    dd 0xbf88af9f    ; 01128: s_wait_alu depctr_va_vdst(10)
    dd 0xdbfc1b10, 0x4000003a    ; 0112c: ds_load_b128 v[64:67], v58 offset:6928
    dd 0xbf887f9f    ; 01134: s_wait_alu depctr_va_vdst(7)
    dd 0xdbfcd810, 0x4400003b    ; 01138: ds_load_b128 v[68:71], v59 offset:55312
    dd 0xdbfcd820, 0x4800003b    ; 01140: ds_load_b128 v[72:75], v59 offset:55328
    dd 0xdbfc1b00, 0x3c00003a    ; 01148: ds_load_b128 v[60:63], v58 offset:6912
    dd 0xbf886f9f    ; 01150: s_wait_alu depctr_va_vdst(6)
    dd 0xdbfce120, 0x5000003b    ; 01154: ds_load_b128 v[80:83], v59 offset:57632
    dd 0xdbfce110, 0x4c00003b    ; 0115c: ds_load_b128 v[76:79], v59 offset:57616
    dd 0xdbfc2400, 0x5400003a    ; 01164: ds_load_b128 v[84:87], v58 offset:9216
    dd 0xdbfc2410, 0x5800003a    ; 0116c: ds_load_b128 v[88:91], v58 offset:9232
    dd 0xdbfc2d00, 0x5c00003a    ; 01174: ds_load_b128 v[92:95], v58 offset:11520
    dd 0xdbfc2d10, 0x6000003a    ; 0117c: ds_load_b128 v[96:99], v58 offset:11536
    dd 0xbf884f9f    ; 01184: s_wait_alu depctr_va_vdst(4)
    dd 0xdbfc1b40, 0x6400003a    ; 01188: ds_load_b128 v[100:103], v58 offset:6976
    dd 0xdbfc1b50, 0x6800003a    ; 01190: ds_load_b128 v[104:107], v58 offset:6992
    dd 0xbf881f9f    ; 01198: s_wait_alu depctr_va_vdst(1)
    dd 0xdbfcd850, 0x6c00003b    ; 0119c: ds_load_b128 v[108:111], v59 offset:55376
    dd 0xdbfcd860, 0x7000003b    ; 011a4: ds_load_b128 v[112:115], v59 offset:55392
    dd 0xbf880f9f    ; 011ac: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfce160, 0x7800003b    ; 011b0: ds_load_b128 v[120:123], v59 offset:57696
    dd 0xdbfce150, 0x7400003b    ; 011b8: ds_load_b128 v[116:119], v59 offset:57680
    dd 0xdbfc2450, 0x8000003a    ; 011c0: ds_load_b128 v[128:131], v58 offset:9296
    dd 0xdbfc2440, 0x7c00003a    ; 011c8: ds_load_b128 v[124:127], v58 offset:9280
    dd 0xdbfc2d50, 0x8800003a    ; 011d0: ds_load_b128 v[136:139], v58 offset:11600
    dd 0xbfc6000f    ; 011d8: s_wait_dscnt 0xf
    dd 0xcc62001a, 0x1c6a893c    ; 011dc: v_wmma_f32_16x16x32_bf16 v[26:33], v[60:67], v[68:75], v[26:33]
    dd 0xdbfc2d40, 0x8400003a    ; 011e4: ds_load_b128 v[132:135], v58 offset:11584
    dd 0xbfc6000e    ; 011ec: s_wait_dscnt 0xe
    dd 0xcc620002, 0x1c0a993c    ; 011f0: v_wmma_f32_16x16x32_bf16 v[2:9], v[60:67], v[76:83], v[2:9]
    dd 0xbfc6000c    ; 011f8: s_wait_dscnt 0xc
    dd 0xcc620022, 0x1c8a8954    ; 011fc: v_wmma_f32_16x16x32_bf16 v[34:41], v[84:91], v[68:75], v[34:41]
    dd 0xcc62000a, 0x1c2a9954    ; 01204: v_wmma_f32_16x16x32_bf16 v[10:17], v[84:91], v[76:83], v[10:17]
    dd 0xbfc6000a    ; 0120c: s_wait_dscnt 0xa
    dd 0xcc62002a, 0x1caa895c    ; 01210: v_wmma_f32_16x16x32_bf16 v[42:49], v[92:99], v[68:75], v[42:49]
    dd 0xcc620012, 0x1c4a995c    ; 01218: v_wmma_f32_16x16x32_bf16 v[18:25], v[92:99], v[76:83], v[18:25]
    dd 0xbfc60006    ; 01220: s_wait_dscnt 0x6
    dd 0xcc62001a, 0x1c6ad964    ; 01224: v_wmma_f32_16x16x32_bf16 v[26:33], v[100:107], v[108:115], v[26:33]
    dd 0xbfc60004    ; 0122c: s_wait_dscnt 0x4
    dd 0xcc620002, 0x1c0ae964    ; 01230: v_wmma_f32_16x16x32_bf16 v[2:9], v[100:107], v[116:123], v[2:9]
    dd 0xbfc60002    ; 01238: s_wait_dscnt 0x2
    dd 0xcc620022, 0x1c8ad97c    ; 0123c: v_wmma_f32_16x16x32_bf16 v[34:41], v[124:131], v[108:115], v[34:41]
    dd 0xcc62000a, 0x1c2ae97c    ; 01244: v_wmma_f32_16x16x32_bf16 v[10:17], v[124:131], v[116:123], v[10:17]
    dd 0xbfc60000    ; 0124c: s_wait_dscnt 0x0
    dd 0xcc62002a, 0x1caad984    ; 01250: v_wmma_f32_16x16x32_bf16 v[42:49], v[132:139], v[108:115], v[42:49]
    dd 0xcc620012, 0x1c4ae984    ; 01258: v_wmma_f32_16x16x32_bf16 v[18:25], v[132:139], v[116:123], v[18:25]
    dd 0xbfcb0002    ; 01260: s_wait_tensorcnt 0x2
    dd 0xbf88af9f    ; 01264: s_wait_alu depctr_va_vdst(10)
    dd 0xdbfc3610, 0x4000003a    ; 01268: ds_load_b128 v[64:67], v58 offset:13840
    dd 0xbf887f9f    ; 01270: s_wait_alu depctr_va_vdst(7)
    dd 0xdbfcea10, 0x4400003b    ; 01274: ds_load_b128 v[68:71], v59 offset:59920
    dd 0xdbfcea20, 0x4800003b    ; 0127c: ds_load_b128 v[72:75], v59 offset:59936
    dd 0xdbfc3600, 0x3c00003a    ; 01284: ds_load_b128 v[60:63], v58 offset:13824
    dd 0xbf886f9f    ; 0128c: s_wait_alu depctr_va_vdst(6)
    dd 0xdbfcf320, 0x5000003b    ; 01290: ds_load_b128 v[80:83], v59 offset:62240
    dd 0xdbfcf310, 0x4c00003b    ; 01298: ds_load_b128 v[76:79], v59 offset:62224
    dd 0xdbfc3f00, 0x5400003a    ; 012a0: ds_load_b128 v[84:87], v58 offset:16128
    dd 0xdbfc3f10, 0x5800003a    ; 012a8: ds_load_b128 v[88:91], v58 offset:16144
    dd 0xdbfc4800, 0x5c00003a    ; 012b0: ds_load_b128 v[92:95], v58 offset:18432
    dd 0xdbfc4810, 0x6000003a    ; 012b8: ds_load_b128 v[96:99], v58 offset:18448
    dd 0xbf884f9f    ; 012c0: s_wait_alu depctr_va_vdst(4)
    dd 0xdbfc3640, 0x6400003a    ; 012c4: ds_load_b128 v[100:103], v58 offset:13888
    dd 0xdbfc3650, 0x6800003a    ; 012cc: ds_load_b128 v[104:107], v58 offset:13904
    dd 0xbf881f9f    ; 012d4: s_wait_alu depctr_va_vdst(1)
    dd 0xdbfcea50, 0x6c00003b    ; 012d8: ds_load_b128 v[108:111], v59 offset:59984
    dd 0xdbfcea60, 0x7000003b    ; 012e0: ds_load_b128 v[112:115], v59 offset:60000
    dd 0xbf880f9f    ; 012e8: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfcf360, 0x7800003b    ; 012ec: ds_load_b128 v[120:123], v59 offset:62304
    dd 0xdbfcf350, 0x7400003b    ; 012f4: ds_load_b128 v[116:119], v59 offset:62288
    dd 0xdbfc3f50, 0x8000003a    ; 012fc: ds_load_b128 v[128:131], v58 offset:16208
    dd 0xdbfc3f40, 0x7c00003a    ; 01304: ds_load_b128 v[124:127], v58 offset:16192
    dd 0xdbfc4850, 0x8800003a    ; 0130c: ds_load_b128 v[136:139], v58 offset:18512
    dd 0xbfc6000f    ; 01314: s_wait_dscnt 0xf
    dd 0xcc62001a, 0x1c6a893c    ; 01318: v_wmma_f32_16x16x32_bf16 v[26:33], v[60:67], v[68:75], v[26:33]
    dd 0xdbfc4840, 0x8400003a    ; 01320: ds_load_b128 v[132:135], v58 offset:18496
    dd 0xbfc6000e    ; 01328: s_wait_dscnt 0xe
    dd 0xcc620002, 0x1c0a993c    ; 0132c: v_wmma_f32_16x16x32_bf16 v[2:9], v[60:67], v[76:83], v[2:9]
    dd 0xbfc6000c    ; 01334: s_wait_dscnt 0xc
    dd 0xcc620022, 0x1c8a8954    ; 01338: v_wmma_f32_16x16x32_bf16 v[34:41], v[84:91], v[68:75], v[34:41]
    dd 0xcc62000a, 0x1c2a9954    ; 01340: v_wmma_f32_16x16x32_bf16 v[10:17], v[84:91], v[76:83], v[10:17]
    dd 0xbfc6000a    ; 01348: s_wait_dscnt 0xa
    dd 0xcc62002a, 0x1caa895c    ; 0134c: v_wmma_f32_16x16x32_bf16 v[42:49], v[92:99], v[68:75], v[42:49]
    dd 0xcc620012, 0x1c4a995c    ; 01354: v_wmma_f32_16x16x32_bf16 v[18:25], v[92:99], v[76:83], v[18:25]
    dd 0xbfc60006    ; 0135c: s_wait_dscnt 0x6
    dd 0xcc62001a, 0x1c6ad964    ; 01360: v_wmma_f32_16x16x32_bf16 v[26:33], v[100:107], v[108:115], v[26:33]
    dd 0xbfc60004    ; 01368: s_wait_dscnt 0x4
    dd 0xcc620002, 0x1c0ae964    ; 0136c: v_wmma_f32_16x16x32_bf16 v[2:9], v[100:107], v[116:123], v[2:9]
    dd 0xbfc60002    ; 01374: s_wait_dscnt 0x2
    dd 0xcc620022, 0x1c8ad97c    ; 01378: v_wmma_f32_16x16x32_bf16 v[34:41], v[124:131], v[108:115], v[34:41]
    dd 0xcc62000a, 0x1c2ae97c    ; 01380: v_wmma_f32_16x16x32_bf16 v[10:17], v[124:131], v[116:123], v[10:17]
    dd 0xbfc60000    ; 01388: s_wait_dscnt 0x0
    dd 0xcc62002a, 0x1caad984    ; 0138c: v_wmma_f32_16x16x32_bf16 v[42:49], v[132:139], v[108:115], v[42:49]
    dd 0xcc620012, 0x1c4ae984    ; 01394: v_wmma_f32_16x16x32_bf16 v[18:25], v[132:139], v[116:123], v[18:25]
    dd 0xbfcb0000    ; 0139c: s_wait_tensorcnt 0x0
    dd 0xbf88af9f    ; 013a0: s_wait_alu depctr_va_vdst(10)
    dd 0xdbfc0010, 0x4000003a    ; 013a4: ds_load_b128 v[64:67], v58 offset:16
    dd 0xbf887f9f    ; 013ac: s_wait_alu depctr_va_vdst(7)
    dd 0xdbfcc610, 0x4400003b    ; 013b0: ds_load_b128 v[68:71], v59 offset:50704
    dd 0xdbfcc620, 0x4800003b    ; 013b8: ds_load_b128 v[72:75], v59 offset:50720
    dd 0xdbfc0000, 0x3c00003a    ; 013c0: ds_load_b128 v[60:63], v58
    dd 0xbf886f9f    ; 013c8: s_wait_alu depctr_va_vdst(6)
    dd 0xdbfccf20, 0x5000003b    ; 013cc: ds_load_b128 v[80:83], v59 offset:53024
    dd 0xdbfccf10, 0x4c00003b    ; 013d4: ds_load_b128 v[76:79], v59 offset:53008
    dd 0xdbfc0900, 0x5400003a    ; 013dc: ds_load_b128 v[84:87], v58 offset:2304
    dd 0xdbfc0910, 0x5800003a    ; 013e4: ds_load_b128 v[88:91], v58 offset:2320
    dd 0xdbfc1200, 0x5c00003a    ; 013ec: ds_load_b128 v[92:95], v58 offset:4608
    dd 0xdbfc1210, 0x6000003a    ; 013f4: ds_load_b128 v[96:99], v58 offset:4624
    dd 0xbf884f9f    ; 013fc: s_wait_alu depctr_va_vdst(4)
    dd 0xdbfc0040, 0x6400003a    ; 01400: ds_load_b128 v[100:103], v58 offset:64
    dd 0xdbfc0050, 0x6800003a    ; 01408: ds_load_b128 v[104:107], v58 offset:80
    dd 0xbf881f9f    ; 01410: s_wait_alu depctr_va_vdst(1)
    dd 0xdbfcc650, 0x6c00003b    ; 01414: ds_load_b128 v[108:111], v59 offset:50768
    dd 0xdbfcc660, 0x7000003b    ; 0141c: ds_load_b128 v[112:115], v59 offset:50784
    dd 0xbf880f9f    ; 01424: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfccf60, 0x7800003b    ; 01428: ds_load_b128 v[120:123], v59 offset:53088
    dd 0xdbfccf50, 0x7400003b    ; 01430: ds_load_b128 v[116:119], v59 offset:53072
    dd 0xdbfc0950, 0x8000003a    ; 01438: ds_load_b128 v[128:131], v58 offset:2384
    dd 0xdbfc0940, 0x7c00003a    ; 01440: ds_load_b128 v[124:127], v58 offset:2368
    dd 0xdbfc1250, 0x8800003a    ; 01448: ds_load_b128 v[136:139], v58 offset:4688
    dd 0xbfc6000f    ; 01450: s_wait_dscnt 0xf
    dd 0xcc62001a, 0x1c6a893c    ; 01454: v_wmma_f32_16x16x32_bf16 v[26:33], v[60:67], v[68:75], v[26:33]
    dd 0xdbfc1240, 0x8400003a    ; 0145c: ds_load_b128 v[132:135], v58 offset:4672
    dd 0xbfc6000e    ; 01464: s_wait_dscnt 0xe
    dd 0xcc620002, 0x1c0a993c    ; 01468: v_wmma_f32_16x16x32_bf16 v[2:9], v[60:67], v[76:83], v[2:9]
    dd 0xbfc6000c    ; 01470: s_wait_dscnt 0xc
    dd 0xcc620022, 0x1c8a8954    ; 01474: v_wmma_f32_16x16x32_bf16 v[34:41], v[84:91], v[68:75], v[34:41]
    dd 0xcc62000a, 0x1c2a9954    ; 0147c: v_wmma_f32_16x16x32_bf16 v[10:17], v[84:91], v[76:83], v[10:17]
    dd 0xbfc6000a    ; 01484: s_wait_dscnt 0xa
    dd 0xcc62002a, 0x1caa895c    ; 01488: v_wmma_f32_16x16x32_bf16 v[42:49], v[92:99], v[68:75], v[42:49]
    dd 0xcc620012, 0x1c4a995c    ; 01490: v_wmma_f32_16x16x32_bf16 v[18:25], v[92:99], v[76:83], v[18:25]
    dd 0xbfc60006    ; 01498: s_wait_dscnt 0x6
    dd 0xcc62001a, 0x1c6ad964    ; 0149c: v_wmma_f32_16x16x32_bf16 v[26:33], v[100:107], v[108:115], v[26:33]
    dd 0xbfc60004    ; 014a4: s_wait_dscnt 0x4
    dd 0xcc620002, 0x1c0ae964    ; 014a8: v_wmma_f32_16x16x32_bf16 v[2:9], v[100:107], v[116:123], v[2:9]
    dd 0xbfc60002    ; 014b0: s_wait_dscnt 0x2
    dd 0xcc620022, 0x1c8ad97c    ; 014b4: v_wmma_f32_16x16x32_bf16 v[34:41], v[124:131], v[108:115], v[34:41]
    dd 0xcc62000a, 0x1c2ae97c    ; 014bc: v_wmma_f32_16x16x32_bf16 v[10:17], v[124:131], v[116:123], v[10:17]
    dd 0xbfc60000    ; 014c4: s_wait_dscnt 0x0
    dd 0xcc62002a, 0x1caad984    ; 014c8: v_wmma_f32_16x16x32_bf16 v[42:49], v[132:139], v[108:115], v[42:49]
    dd 0xcc620012, 0x1c4ae984    ; 014d0: v_wmma_f32_16x16x32_bf16 v[18:25], v[132:139], v[116:123], v[18:25]
    dd 0x167272ff, 0x000000c0    ; 014d8: v_mul_u32_u24_e32 v57, 0xc0, v57
    dd 0xbf88ff83    ; 014e0: s_wait_alu depctr_vm_vsrc(0)
    dd 0x30740081    ; 014e4: v_lshlrev_b32_e32 v58, 1, v0
    dd 0xb802e200    ; 014e8: s_mulk_i32 s2, 0xe200
    dd 0xbf870099    ; 014ec: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x81420242    ; 014f0: s_add_co_i32 s66, s66, s2
    dd 0x367474a0    ; 014f4: v_and_b32_e32 v58, 32, v58
    dd 0xbf870001    ; 014f8: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd6550039, 0x04ea7242    ; 014fc: v_add3_u32 v57, s66, v57, v58
    dd 0xbf880f9f    ; 01504: s_wait_alu depctr_va_vdst(0)
    dd 0xdb7c0000, 0x00001a39    ; 01508: ds_store_b128 v57, v[26:29]
    dd 0xdb7c0010, 0x00001e39    ; 01510: ds_store_b128 v57, v[30:33] offset:16
    dd 0xdb7c0040, 0x00002239    ; 01518: ds_store_b128 v57, v[34:37] offset:64
    dd 0xdb7c0050, 0x00002639    ; 01520: ds_store_b128 v57, v[38:41] offset:80
    dd 0xdb7c0080, 0x00002a39    ; 01528: ds_store_b128 v57, v[42:45] offset:128
    dd 0xdb7c0090, 0x00002e39    ; 01530: ds_store_b128 v57, v[46:49] offset:144
    dd 0xdb7c0c00, 0x00000239    ; 01538: ds_store_b128 v57, v[2:5] offset:3072
    dd 0xdb7c0c10, 0x00000639    ; 01540: ds_store_b128 v57, v[6:9] offset:3088
    dd 0xdb7c0c40, 0x00000a39    ; 01548: ds_store_b128 v57, v[10:13] offset:3136
    dd 0xdb7c0c50, 0x00000e39    ; 01550: ds_store_b128 v57, v[14:17] offset:3152
    dd 0xdb7c0c80, 0x00001239    ; 01558: ds_store_b128 v57, v[18:21] offset:3200
    dd 0xdb7c0c90, 0x00001639    ; 01560: ds_store_b128 v57, v[22:25] offset:3216
    dd 0xbe82007e    ; 01568: s_mov_b32 s2, exec_lo
    dd 0x7d9800ff, 0x00000060    ; 0156c: v_cmpx_gt_u32_e32 0x60, v0
    dd 0xbfa5000b    ; 01574: s_cbranch_execz 11
    dd 0xbf88ff93    ; 01578: s_wait_alu depctr_vm_vsrc(4)
    dd 0xcf448084, 0x00000080, 0x02000006    ; 0157c: v_dual_lshlrev_b32 v6, 4, v0 :: v_dual_mov_b32 v2, 0
    dd 0xbf870001    ; 01588: s_delay_alu instid0(VALU_DEP_1)
    dd 0xca100102, 0x03040102    ; 0158c: v_dual_mov_b32 v3, v2 :: v_dual_mov_b32 v4, v2
    dd 0x7e0a0302    ; 01594: v_mov_b32_e32 v5, v2
    dd 0xbf880f9f    ; 01598: s_wait_alu depctr_va_vdst(0)
    dd 0xdb7cc000, 0x00000206    ; 0159c: ds_store_b128 v6, v[2:5] offset:49152
    dd 0x8c7e027e    ; 015a4: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbfc60000    ; 015a8: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 015ac: s_barrier_signal -1
    dd 0x8b6a217e    ; 015b0: s_and_b32 vcc_lo, exec_lo, s33
    dd 0xbf94ffff    ; 015b4: s_barrier_wait 0xffff
    dd 0xbfa40004    ; 015b8: s_cbranch_vccnz 4
    dd 0x7e040500    ; 015bc: v_readfirstlane_b32 s2, v0
    dd 0xbf089f02    ; 015c0: s_cmp_gt_u32 s2, 31
    dd 0xbfa20001    ; 015c4: s_cbranch_scc1 1
    dd 0xbe804ec3    ; 015c8: s_barrier_signal -3
    dd 0xbf043635    ; 015cc: s_cmp_lt_i32 s53, s54
    dd 0xbfa11699    ; 015d0: s_cbranch_scc0 5785
    dd 0xbf88ff9b    ; 015d4: s_wait_alu depctr_vm_vsrc(6)
    dd 0x32380083    ; 015d8: v_lshrrev_b32_e32 v28, 3, v0
    dd 0xf4102a00, 0xf8000058    ; 015dc: s_load_b64 s[40:41], s[0:1], 0x58 nv
    dd 0xbf88ff83    ; 015e4: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870091    ; 015e8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd60b0002, 0x04e1ff1c, 0x000000c0    ; 015ec: v_mad_u32_u24 v2, v28, 0xc0, v56
    dd 0x4a0c04ff, 0x00001800    ; 015f8: v_add_nc_u32_e32 v6, 0x1800, v2
    dd 0x4a1404ff, 0x00003000    ; 01600: v_add_nc_u32_e32 v10, 0x3000, v2
    dd 0x4a1c04ff, 0x00004800    ; 01608: v_add_nc_u32_e32 v14, 0x4800, v2
    dd 0x4a2404ff, 0x00006000    ; 01610: v_add_nc_u32_e32 v18, 0x6000, v2
    dd 0x4a2c04ff, 0x00007800    ; 01618: v_add_nc_u32_e32 v22, 0x7800, v2
    dd 0x4a3404ff, 0x00009000    ; 01620: v_add_nc_u32_e32 v26, 0x9000, v2
    dd 0xbfc50000    ; 01628: s_wait_xcnt 0x0
    dd 0xbe8000ff, 0x0000a800    ; 0162c: s_mov_b32 s0, 0xa800
    dd 0xbf870009    ; 01634: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf410000, 0x00020090, 0x1d00021b    ; 01638: v_dual_add_nc_u32 v27, s0, v2 :: v_dual_add_nc_u32 v29, 16, v2
    dd 0xbf880f9f    ; 01644: s_wait_alu depctr_va_vdst(0)
    dd 0xd9dc0100, 0x02000002    ; 01648: ds_load_2addr_b64 v[2:5], v2 offset1:1
    dd 0xd9dc0100, 0x06000006    ; 01650: ds_load_2addr_b64 v[6:9], v6 offset1:1
    dd 0xd9dc0100, 0x0a00000a    ; 01658: ds_load_2addr_b64 v[10:13], v10 offset1:1
    dd 0xd9dc0100, 0x0e00000e    ; 01660: ds_load_2addr_b64 v[14:17], v14 offset1:1
    dd 0xd9dc0100, 0x12000012    ; 01668: ds_load_2addr_b64 v[18:21], v18 offset1:1
    dd 0xd9dc0100, 0x16000016    ; 01670: ds_load_2addr_b64 v[22:25], v22 offset1:1
    dd 0xd9dc0100, 0x1e00001a    ; 01678: ds_load_2addr_b64 v[30:33], v26 offset1:1
    dd 0xd9dc0100, 0x2200001b    ; 01680: ds_load_2addr_b64 v[34:37], v27 offset1:1
    dd 0xd9e00c00, 0x2600001d    ; 01688: ds_load_2addr_stride64_b64 v[38:41], v29 offset1:12
    dd 0xd9e02418, 0x2a00001d    ; 01690: ds_load_2addr_stride64_b64 v[42:45], v29 offset0:24 offset1:36
    dd 0xd9e03c30, 0x2e00001d    ; 01698: ds_load_2addr_stride64_b64 v[46:49], v29 offset0:48 offset1:60
    dd 0xd9e05448, 0x3800001d    ; 016a0: ds_load_2addr_stride64_b64 v[56:59], v29 offset0:72 offset1:84
    dd 0xbfc70000    ; 016a8: s_wait_kmcnt 0x0
    dd 0xbf42f228    ; 016ac: s_cmp_eq_f32 s40, 1.0
    dd 0xbfc6000b    ; 016b0: s_wait_dscnt 0xb
    dd 0xbf88ff9b    ; 016b4: s_wait_alu depctr_vm_vsrc(6)
    dd 0xcc294002, 0x0a010102    ; 016b8: v_pk_add_f32 v[2:3], v[2:3], 0 op_sel_hi:[1,0]
    dd 0xcc294004, 0x0a010104    ; 016c0: v_pk_add_f32 v[4:5], v[4:5], 0 op_sel_hi:[1,0]
    dd 0xbfc6000a    ; 016c8: s_wait_dscnt 0xa
    dd 0xbf870112    ; 016cc: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc294002, 0x1a020d02    ; 016d0: v_pk_add_f32 v[2:3], v[2:3], v[6:7]
    dd 0xcc294004, 0x1a021104    ; 016d8: v_pk_add_f32 v[4:5], v[4:5], v[8:9]
    dd 0xbfc60003    ; 016e0: s_wait_dscnt 0x3
    dd 0xcc294006, 0x0a010126    ; 016e4: v_pk_add_f32 v[6:7], v[38:39], 0 op_sel_hi:[1,0]
    dd 0xbf870193    ; 016ec: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcc294002, 0x1a021502    ; 016f0: v_pk_add_f32 v[2:3], v[2:3], v[10:11]
    dd 0xcc294004, 0x1a021904    ; 016f8: v_pk_add_f32 v[4:5], v[4:5], v[12:13]
    dd 0xbf870193    ; 01700: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcc294006, 0x1a025106    ; 01704: v_pk_add_f32 v[6:7], v[6:7], v[40:41]
    dd 0xcc294002, 0x1a021d02    ; 0170c: v_pk_add_f32 v[2:3], v[2:3], v[14:15]
    dd 0xbf8701a3    ; 01714: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xcc294004, 0x1a022104    ; 01718: v_pk_add_f32 v[4:5], v[4:5], v[16:17]
    dd 0xbfc60002    ; 01720: s_wait_dscnt 0x2
    dd 0xcc294006, 0x1a025506    ; 01724: v_pk_add_f32 v[6:7], v[6:7], v[42:43]
    dd 0xbf870193    ; 0172c: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcc294002, 0x1a022502    ; 01730: v_pk_add_f32 v[2:3], v[2:3], v[18:19]
    dd 0xcc294004, 0x1a022904    ; 01738: v_pk_add_f32 v[4:5], v[4:5], v[20:21]
    dd 0xbf870193    ; 01740: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcc294006, 0x1a025906    ; 01744: v_pk_add_f32 v[6:7], v[6:7], v[44:45]
    dd 0xcc294002, 0x1a022d02    ; 0174c: v_pk_add_f32 v[2:3], v[2:3], v[22:23]
    dd 0xbf8701a3    ; 01754: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xcc294004, 0x1a023104    ; 01758: v_pk_add_f32 v[4:5], v[4:5], v[24:25]
    dd 0xbfc60001    ; 01760: s_wait_dscnt 0x1
    dd 0xcc294006, 0x1a025d06    ; 01764: v_pk_add_f32 v[6:7], v[6:7], v[46:47]
    dd 0xbf870193    ; 0176c: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcc294002, 0x1a023d02    ; 01770: v_pk_add_f32 v[2:3], v[2:3], v[30:31]
    dd 0xcc294004, 0x1a024104    ; 01778: v_pk_add_f32 v[4:5], v[4:5], v[32:33]
    dd 0xbf870193    ; 01780: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcc294008, 0x1a026106    ; 01784: v_pk_add_f32 v[8:9], v[6:7], v[48:49]
    dd 0xcc294006, 0x1a024502    ; 0178c: v_pk_add_f32 v[6:7], v[2:3], v[34:35]
    dd 0xbf8701a3    ; 01794: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xcc294002, 0x1a024904    ; 01798: v_pk_add_f32 v[2:3], v[4:5], v[36:37]
    dd 0xbfc60000    ; 017a0: s_wait_dscnt 0x0
    dd 0xcc294004, 0x1a027108    ; 017a4: v_pk_add_f32 v[4:5], v[8:9], v[56:57]
    dd 0xbf870001    ; 017ac: s_delay_alu instid0(VALU_DEP_1)
    dd 0xcc294008, 0x1a027504    ; 017b0: v_pk_add_f32 v[8:9], v[4:5], v[58:59]
    dd 0xbfa11621    ; 017b8: s_cbranch_scc0 5665
    dd 0xbe81007e    ; 017bc: s_mov_b32 s1, exec_lo
    dd 0x7d3c0cff, 0x41a00000    ; 017c0: v_cmpx_nlt_f32_e32 0x41a00000, v6
    dd 0xbfa50050    ; 017c8: s_cbranch_execz 80
    dd 0xd5080104, 0x0201ff06, 0xbfb8aa3b    ; 017cc: v_mul_f32_e64 v4, |v6|, 0xbfb8aa3b
    dd 0xd41b016a, 0x0201ff06, 0x42ce8ed0    ; 017d8: v_cmp_ngt_f32_e64 vcc_lo, |v6|, 0x42ce8ed0
    dd 0xd41e0100, 0x0201ff06, 0xc2b17218    ; 017e4: v_cmp_nlt_f32_e64 s0, |v6|, 0xc2b17218
    dd 0x2c0a0c80    ; 017f0: v_max_num_f32_e32 v5, 0, v6
    dd 0xbf870124    ; 017f4: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x7e144704    ; 017f8: v_rndne_f32_e32 v10, v4
    dd 0xd613010b, 0x8411ff06, 0xbfb8aa3b    ; 017fc: v_fma_f32 v11, |v6|, 0xbfb8aa3b, -v4
    dd 0x08081504    ; 01808: v_sub_f32_e32 v4, v4, v10
    dd 0xbf870122    ; 0180c: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xd6130106, 0x042dff06, 0xb2a5705f    ; 01810: v_fma_f32 v6, |v6|, 0xb2a5705f, v11
    dd 0x7e14110a    ; 0181c: v_cvt_i32_f32_e32 v10, v10
    dd 0x06080d04    ; 01820: v_add_f32_e32 v4, v4, v6
    dd 0xbf8702a1    ; 01824: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(TRANS32_DEP_1)
    dd 0x7e084b04    ; 01828: v_exp_f32_e32 v4, v4
    dd 0x7e000000    ; 0182c: v_nop
    dd 0xd71c0004, 0x02021504    ; 01830: v_ldexp_f32 v4, v4, v10
    dd 0xbf870091    ; 01838: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x02080880    ; 0183c: v_cndmask_b32_e32 v4, 0, v4, vcc_lo
    dd 0xd5010004, 0x000208ff, 0x7f800000    ; 01840: v_cndmask_b32_e64 v4, 0x7f800000, v4, s0
    dd 0xbe8000ff, 0xbeaaaaab    ; 0184c: s_mov_b32 s0, 0xbeaaaaab
    dd 0xbf870481    ; 01854: s_delay_alu instid0(VALU_DEP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf0c4000, 0x000400f2, 0x0a000406    ; 01858: v_dual_mul_f32 v6, s0, v4 :: v_dual_add_f32 v10, 1.0, v4
    dd 0x7c2808ff, 0x3c23d70a    ; 01864: v_cmp_gt_f32_e32 vcc_lo, 0x3c23d70a, v4
    dd 0xbf870192    ; 0186c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x060c0cf0    ; 01870: v_add_f32_e32 v6, 0.5, v6
    dd 0xd4140000, 0x020214ff, 0x00800000    ; 01874: v_cmp_gt_f32_e64 s0, 0x800000, v10
    dd 0xbf870112    ; 01880: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x100c0d04    ; 01884: v_mul_f32_e32 v6, v4, v6
    dd 0xd501000b, 0x00014080    ; 01888: v_cndmask_b32_e64 v11, 0, 32, s0
    dd 0xd501000c, 0x0001fe80, 0x41b17218    ; 01890: v_cndmask_b32_e64 v12, 0, 0x41b17218, s0
    dd 0xbf870193    ; 0189c: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x080c0cf2    ; 018a0: v_sub_f32_e32 v6, 1.0, v6
    dd 0xd71c000a, 0x0202170a    ; 018a4: v_ldexp_f32 v10, v10, v11
    dd 0xbf870112    ; 018ac: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x10080d04    ; 018b0: v_mul_f32_e32 v4, v4, v6
    dd 0x7e0c4f0a    ; 018b4: v_log_f32_e32 v6, v10
    dd 0x7e000000    ; 018b8: v_nop
    dd 0xbf870125    ; 018bc: s_delay_alu instid0(TRANS32_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x10140cff, 0x3f317217    ; 018c0: v_mul_f32_e32 v10, 0x3f317217, v6
    dd 0xd4110100, 0x0201ff06, 0x7f800000    ; 018c8: v_cmp_lt_f32_e64 s0, |v6|, 0x7f800000
    dd 0xd613000b, 0x8429ff06, 0x3f317217    ; 018d4: v_fma_f32 v11, v6, 0x3f317217, -v10
    dd 0xbf870091    ; 018e0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x58161706, 0x3377d1cf    ; 018e4: v_fmamk_f32 v11, v6, 0x3377d1cf, v11
    dd 0x0614170a    ; 018ec: v_add_f32_e32 v10, v10, v11
    dd 0xbf870091    ; 018f0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010006, 0x00021506    ; 018f4: v_cndmask_b32_e64 v6, v6, v10, s0
    dd 0x080c1906    ; 018fc: v_sub_f32_e32 v6, v6, v12
    dd 0xbf870091    ; 01900: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x02080906    ; 01904: v_cndmask_b32_e32 v4, v6, v4, vcc_lo
    dd 0x060c0905    ; 01908: v_add_f32_e32 v6, v5, v4
    dd 0x8c7e017e    ; 0190c: s_or_b32 exec_lo, exec_lo, s1
    dd 0xd508010c, 0x0201ff09, 0xbfb8aa3b    ; 01910: v_mul_f32_e64 v12, |v9|, 0xbfb8aa3b
    dd 0xd41b016a, 0x0201ff09, 0x42ce8ed0    ; 0191c: v_cmp_ngt_f32_e64 vcc_lo, |v9|, 0x42ce8ed0
    dd 0xd41e0100, 0x0201ff09, 0xc2b17218    ; 01928: v_cmp_nlt_f32_e64 s0, |v9|, 0xc2b17218
    dd 0xd4110002, 0x02020eff, 0x41a00000    ; 01934: v_cmp_lt_f32_e64 s2, 0x41a00000, v7
    dd 0xca940480, 0x0b0a0e80    ; 01940: v_dual_max_num_f32 v11, 0, v2 :: v_dual_max_num_f32 v10, 0, v7
    dd 0xd4110003, 0x020204ff, 0x41a00000    ; 01948: v_cmp_lt_f32_e64 s3, 0x41a00000, v2
    dd 0xd508010d, 0x0201ff02, 0xbfb8aa3b    ; 01954: v_mul_f32_e64 v13, |v2|, 0xbfb8aa3b
    dd 0xd41b0101, 0x0201ff02, 0x42ce8ed0    ; 01960: v_cmp_ngt_f32_e64 s1, |v2|, 0x42ce8ed0
    dd 0xd41e0104, 0x0201ff02, 0xc2b17218    ; 0196c: v_cmp_nlt_f32_e64 s4, |v2|, 0xc2b17218
    dd 0xd5080110, 0x0201ff07, 0xbfb8aa3b    ; 01978: v_mul_f32_e64 v16, |v7|, 0xbfb8aa3b
    dd 0xd41b0105, 0x0201ff07, 0x42ce8ed0    ; 01984: v_cmp_ngt_f32_e64 s5, |v7|, 0x42ce8ed0
    dd 0xd41e0106, 0x0201ff07, 0xc2b17218    ; 01990: v_cmp_nlt_f32_e64 s6, |v7|, 0xc2b17218
    dd 0xd4110007, 0x020206ff, 0x41a00000    ; 0199c: v_cmp_lt_f32_e64 s7, 0x41a00000, v3
    dd 0xca941080, 0x0f0e0680    ; 019a8: v_dual_max_num_f32 v15, 0, v8 :: v_dual_max_num_f32 v14, 0, v3
    dd 0xd4110008, 0x020210ff, 0x41a00000    ; 019b0: v_cmp_lt_f32_e64 s8, 0x41a00000, v8
    dd 0xd5080111, 0x0201ff08, 0xbfb8aa3b    ; 019bc: v_mul_f32_e64 v17, |v8|, 0xbfb8aa3b
    dd 0xd41b0109, 0x0201ff08, 0x42ce8ed0    ; 019c8: v_cmp_ngt_f32_e64 s9, |v8|, 0x42ce8ed0
    dd 0xd41e010a, 0x0201ff08, 0xc2b17218    ; 019d4: v_cmp_nlt_f32_e64 s10, |v8|, 0xc2b17218
    dd 0xd5080112, 0x0201ff03, 0xbfb8aa3b    ; 019e0: v_mul_f32_e64 v18, |v3|, 0xbfb8aa3b
    dd 0xd41b010b, 0x0201ff03, 0x42ce8ed0    ; 019ec: v_cmp_ngt_f32_e64 s11, |v3|, 0x42ce8ed0
    dd 0xd41e010c, 0x0201ff03, 0xc2b17218    ; 019f8: v_cmp_nlt_f32_e64 s12, |v3|, 0xc2b17218
    dd 0xd411000d, 0x020212ff, 0x41a00000    ; 01a04: v_cmp_lt_f32_e64 s13, 0x41a00000, v9
    dd 0x2c281280    ; 01a10: v_max_num_f32_e32 v20, 0, v9
    dd 0xd414000e, 0x02020cff, 0x0f800000    ; 01a14: v_cmp_gt_f32_e64 s14, 0xf800000, v6
    dd 0xc8e00cff, 0x0504021c, 0x4f800000    ; 01a20: v_dual_mul_f32 v5, 0x4f800000, v6 :: v_dual_add_nc_u32 v4, s28, v1
    dd 0x7e26470c    ; 01a2c: v_rndne_f32_e32 v19, v12
    dd 0xd6130115, 0x8431ff09, 0xbfb8aa3b    ; 01a30: v_fma_f32 v21, |v9|, 0xbfb8aa3b, -v12
    dd 0x7e2c470d    ; 01a3c: v_rndne_f32_e32 v22, v13
    dd 0xd6130117, 0x8435ff02, 0xbfb8aa3b    ; 01a40: v_fma_f32 v23, |v2|, 0xbfb8aa3b, -v13
    dd 0x7e304710    ; 01a4c: v_rndne_f32_e32 v24, v16
    dd 0xd6130119, 0x8441ff07, 0xbfb8aa3b    ; 01a50: v_fma_f32 v25, |v7|, 0xbfb8aa3b, -v16
    dd 0xbf88ff97    ; 01a5c: s_wait_alu depctr_vm_vsrc(5)
    dd 0x7e344711    ; 01a60: v_rndne_f32_e32 v26, v17
    dd 0xbf88ff93    ; 01a64: s_wait_alu depctr_vm_vsrc(4)
    dd 0xd613011b, 0x8445ff08, 0xbfb8aa3b    ; 01a68: v_fma_f32 v27, |v8|, 0xbfb8aa3b, -v17
    dd 0xbf88ff83    ; 01a74: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e3a4712    ; 01a78: v_rndne_f32_e32 v29, v18
    dd 0xd613011e, 0x8449ff03, 0xbfb8aa3b    ; 01a7c: v_fma_f32 v30, |v3|, 0xbfb8aa3b, -v18
    dd 0xcf245106, 0x0e05010c, 0x06001305    ; 01a88: v_dual_cndmask_b32 v5, v6, v5, s14 :: v_dual_sub_f32 v6, v12, v19
    dd 0xd613010c, 0x0455ff09, 0xb2a5705f    ; 01a94: v_fma_f32 v12, |v9|, 0xb2a5705f, v21
    dd 0x7e261113    ; 01aa0: v_cvt_i32_f32_e32 v19, v19
    dd 0x081a2d0d    ; 01aa4: v_sub_f32_e32 v13, v13, v22
    dd 0xbf870004    ; 01aa8: s_delay_alu instid0(VALU_DEP_4)
    dd 0x7e2a6705    ; 01aac: v_sqrt_f32_e32 v21, v5
    dd 0xd6130117, 0x045dff02, 0xb2a5705f    ; 01ab0: v_fma_f32 v23, |v2|, 0xb2a5705f, v23
    dd 0x060c1906    ; 01abc: v_add_f32_e32 v6, v6, v12
    dd 0x7e181116    ; 01ac0: v_cvt_i32_f32_e32 v12, v22
    dd 0x08203110    ; 01ac4: v_sub_f32_e32 v16, v16, v24
    dd 0xd6130116, 0x0465ff07, 0xb2a5705f    ; 01ac8: v_fma_f32 v22, |v7|, 0xb2a5705f, v25
    dd 0x061a2f0d    ; 01ad4: v_add_f32_e32 v13, v13, v23
    dd 0x7e0c4b06    ; 01ad8: v_exp_f32_e32 v6, v6
    dd 0x7e2e1118    ; 01adc: v_cvt_i32_f32_e32 v23, v24
    dd 0x08223511    ; 01ae0: v_sub_f32_e32 v17, v17, v26
    dd 0x06202d10    ; 01ae4: v_add_f32_e32 v16, v16, v22
    dd 0x7e1a4b0d    ; 01ae8: v_exp_f32_e32 v13, v13
    dd 0xd6130116, 0x046dff08, 0xb2a5705f    ; 01aec: v_fma_f32 v22, |v8|, 0xb2a5705f, v27
    dd 0x7e30111a    ; 01af8: v_cvt_i32_f32_e32 v24, v26
    dd 0x08243b12    ; 01afc: v_sub_f32_e32 v18, v18, v29
    dd 0x7e204b10    ; 01b00: v_exp_f32_e32 v16, v16
    dd 0xd71c0006, 0x02022706    ; 01b04: v_ldexp_f32 v6, v6, v19
    dd 0x06222d11    ; 01b0c: v_add_f32_e32 v17, v17, v22
    dd 0xd6130113, 0x0479ff03, 0xb2a5705f    ; 01b10: v_fma_f32 v19, |v3|, 0xb2a5705f, v30
    dd 0xd71c000c, 0x0202190d    ; 01b1c: v_ldexp_f32 v12, v13, v12
    dd 0x7e1a111d    ; 01b24: v_cvt_i32_f32_e32 v13, v29
    dd 0x020c0c80    ; 01b28: v_cndmask_b32_e32 v6, 0, v6, vcc_lo
    dd 0x7e2c4b11    ; 01b2c: v_exp_f32_e32 v22, v17
    dd 0x7e000000    ; 01b30: v_nop
    dd 0xcf109112, 0x00130080, 0x0c010c11    ; 01b34: v_dual_add_f32 v17, v18, v19 :: v_dual_cndmask_b32 v12, 0, v12, s1
    dd 0xd71c0010, 0x02022f10    ; 01b40: v_ldexp_f32 v16, v16, v23
    dd 0xbe8100ff, 0x7f800000    ; 01b48: s_mov_b32 s1, 0x7f800000
    dd 0xbf870199    ; 01b50: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf250001, 0x000600c1, 0x17001506    ; 01b54: v_dual_cndmask_b32 v6, s1, v6, s0 :: v_dual_add_nc_u32 v23, -1, v21
    dd 0x7e244b11    ; 01b60: v_exp_f32_e32 v18, v17
    dd 0x7e000000    ; 01b64: v_nop
    dd 0xd5010011, 0x001218ff, 0x7f800000    ; 01b68: v_cndmask_b32_e64 v17, 0x7f800000, v12, s4
    dd 0xbf870233    ; 01b74: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(VALU_DEP_4)
    dd 0xcf244080, 0x051000f2, 0x1300060c    ; 01b78: v_dual_cndmask_b32 v12, 0, v16, s5 :: v_dual_add_f32 v19, 1.0, v6
    dd 0x10320cff, 0xbeaaaaab    ; 01b84: v_mul_f32_e32 v25, 0xbeaaaaab, v6
    dd 0xd71c0016, 0x02023116    ; 01b8c: v_ldexp_f32 v22, v22, v24
    dd 0xd4140004, 0x020222ff, 0x3c23d70a    ; 01b94: v_cmp_gt_f32_e64 s4, 0x3c23d70a, v17
    dd 0xbf870224    ; 01ba0: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0xd5010010, 0x001a18ff, 0x7f800000    ; 01ba4: v_cndmask_b32_e64 v16, 0x7f800000, v12, s6
    dd 0x7c2826ff, 0x00800000    ; 01bb0: v_cmp_gt_f32_e32 vcc_lo, 0x800000, v19
    dd 0xcf1090f0, 0x00190080, 0x16091618    ; 01bb8: v_dual_add_f32 v24, 0.5, v25 :: v_dual_cndmask_b32 v22, 0, v22, s9
    dd 0xd71c0012, 0x02021b12    ; 01bc4: v_ldexp_f32 v18, v18, v13
    dd 0xbf870224    ; 01bcc: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0xcc29400c, 0x0a01e510    ; 01bd0: v_pk_add_f32 v[12:13], v[16:17], 1.0 op_sel_hi:[1,0]
    dd 0xd5010019, 0x01a94080    ; 01bd8: v_cndmask_b32_e64 v25, 0, 32, vcc_lo
    dd 0x10303106    ; 01be0: v_mul_f32_e32 v24, v6, v24
    dd 0xd501001a, 0x01a9fe80, 0x41b17218    ; 01be4: v_cndmask_b32_e64 v26, 0, 0x41b17218, vcc_lo
    dd 0xd4140005, 0x020220ff, 0x3c23d70a    ; 01bf0: v_cmp_gt_f32_e64 s5, 0x3c23d70a, v16
    dd 0x7c2818ff, 0x00800000    ; 01bfc: v_cmp_gt_f32_e32 vcc_lo, 0x800000, v12
    dd 0xd71c0019, 0x02023313    ; 01c04: v_ldexp_f32 v25, v19, v25
    dd 0x083030f2    ; 01c0c: v_sub_f32_e32 v24, 1.0, v24
    dd 0xd4140000, 0x02021aff, 0x00800000    ; 01c10: v_cmp_gt_f32_e64 s0, 0x800000, v13
    dd 0xd5010013, 0x002a2cff, 0x7f800000    ; 01c1c: v_cndmask_b32_e64 v19, 0x7f800000, v22, s10
    dd 0xd5010016, 0x01a94080    ; 01c28: v_cndmask_b32_e64 v22, 0, 32, vcc_lo
    dd 0x7e324f19    ; 01c30: v_log_f32_e32 v25, v25
    dd 0x10303106    ; 01c34: v_mul_f32_e32 v24, v6, v24
    dd 0xd501001b, 0x01a9fe80, 0x41b17218    ; 01c38: v_cndmask_b32_e64 v27, 0, 0x41b17218, vcc_lo
    dd 0xd501001d, 0x00014080    ; 01c44: v_cndmask_b32_e64 v29, 0, 32, s0
    dd 0xd71c000c, 0x02022d0c    ; 01c4c: v_ldexp_f32 v12, v12, v22
    dd 0xd5010016, 0x0001fe80, 0x41b17218    ; 01c54: v_cndmask_b32_e64 v22, 0, 0x41b17218, s0
    dd 0xd5010012, 0x002e2480    ; 01c60: v_cndmask_b32_e64 v18, 0, v18, s11
    dd 0xd4140006, 0x020226ff, 0x3c23d70a    ; 01c68: v_cmp_gt_f32_e64 s6, 0x3c23d70a, v19
    dd 0xd71c000d, 0x02023b0d    ; 01c74: v_ldexp_f32 v13, v13, v29
    dd 0x7e3a4f0c    ; 01c7c: v_log_f32_e32 v29, v12
    dd 0x103c32ff, 0x3f317217    ; 01c80: v_mul_f32_e32 v30, 0x3f317217, v25
    dd 0xd5010012, 0x003224ff, 0x7f800000    ; 01c88: v_cndmask_b32_e64 v18, 0x7f800000, v18, s12
    dd 0xd411016a, 0x0201ff19, 0x7f800000    ; 01c94: v_cmp_lt_f32_e64 vcc_lo, |v25|, 0x7f800000
    dd 0x7e3e4f0d    ; 01ca0: v_log_f32_e32 v31, v13
    dd 0xd4140000, 0x02020cff, 0x3c23d70a    ; 01ca4: v_cmp_gt_f32_e64 s0, 0x3c23d70a, v6
    dd 0xd6130006, 0x8479ff19, 0x3f317217    ; 01cb0: v_fma_f32 v6, v25, 0x3f317217, -v30
    dd 0xcc29400c, 0x0a01e512    ; 01cbc: v_pk_add_f32 v[12:13], v[18:19], 1.0 op_sel_hi:[1,0]
    dd 0x10403aff, 0x3f317217    ; 01cc4: v_mul_f32_e32 v32, 0x3f317217, v29
    dd 0xd4110101, 0x0201ff1d, 0x7f800000    ; 01ccc: v_cmp_lt_f32_e64 s1, |v29|, 0x7f800000
    dd 0xd4140009, 0x020224ff, 0x3c23d70a    ; 01cd8: v_cmp_gt_f32_e64 s9, 0x3c23d70a, v18
    dd 0x560c32ff, 0x3377d1cf    ; 01ce4: v_fmac_f32_e32 v6, 0x3377d1cf, v25
    dd 0xd414000a, 0x020218ff, 0x00800000    ; 01cec: v_cmp_gt_f32_e64 s10, 0x800000, v12
    dd 0xd6130021, 0x8481ff1d, 0x3f317217    ; 01cf8: v_fma_f32 v33, v29, 0x3f317217, -v32
    dd 0x10443eff, 0x3f317217    ; 01d04: v_mul_f32_e32 v34, 0x3f317217, v31
    dd 0xd411010b, 0x0201ff1f, 0x7f800000    ; 01d0c: v_cmp_lt_f32_e64 s11, |v31|, 0x7f800000
    dd 0x060c0d1e    ; 01d18: v_add_f32_e32 v6, v30, v6
    dd 0xd501001e, 0x00294080    ; 01d1c: v_cndmask_b32_e64 v30, 0, 32, s10
    dd 0x56423aff, 0x3377d1cf    ; 01d24: v_fmac_f32_e32 v33, 0x3377d1cf, v29
    dd 0xd6130023, 0x8489ff1f, 0x3f317217    ; 01d2c: v_fma_f32 v35, v31, 0x3f317217, -v34
    dd 0xd5010024, 0x0029fe80, 0x41b17218    ; 01d38: v_cndmask_b32_e64 v36, 0, 0x41b17218, s10
    dd 0x020c0d19    ; 01d44: v_cndmask_b32_e32 v6, v25, v6, vcc_lo
    dd 0xd71c000c, 0x02023d0c    ; 01d48: v_ldexp_f32 v12, v12, v30
    dd 0x7c281aff, 0x00800000    ; 01d50: v_cmp_gt_f32_e32 vcc_lo, 0x800000, v13
    dd 0x06324320    ; 01d58: v_add_f32_e32 v25, v32, v33
    dd 0xbf870214    ; 01d5c: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xc80a3eff, 0x23063506, 0x3377d1cf    ; 01d60: v_dual_fmac_f32 v35, 0x3377d1cf, v31 :: v_dual_sub_f32 v6, v6, v26
    dd 0x7e184f0c    ; 01d6c: v_log_f32_e32 v12, v12
    dd 0xd501001a, 0x01a94080    ; 01d70: v_cndmask_b32_e64 v26, 0, 32, vcc_lo
    dd 0xbf870232    ; 01d78: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(VALU_DEP_4)
    dd 0xcf24411d, 0x01190122, 0x1d002319    ; 01d7c: v_dual_cndmask_b32 v25, v29, v25, s1 :: v_dual_add_f32 v29, v34, v35
    dd 0xd501001e, 0x01a9fe80, 0x41b17218    ; 01d88: v_cndmask_b32_e64 v30, 0, 0x41b17218, vcc_lo
    dd 0xd5010006, 0x00023106    ; 01d94: v_cndmask_b32_e64 v6, v6, v24, s0
    dd 0xd71c000d, 0x0202350d    ; 01d9c: v_ldexp_f32 v13, v13, v26
    dd 0xbf870294    ; 01da4: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(TRANS32_DEP_1)
    dd 0xcf149119, 0x001b011f, 0x190b1d18    ; 01da8: v_dual_sub_f32 v24, v25, v27 :: v_dual_cndmask_b32 v25, v31, v29, s11
    dd 0x103418ff, 0x3f317217    ; 01db4: v_mul_f32_e32 v26, 0x3f317217, v12
    dd 0xd4110100, 0x0201ff0c, 0x7f800000    ; 01dbc: v_cmp_lt_f32_e64 s0, |v12|, 0x7f800000
    dd 0xbf870254    ; 01dc8: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_4) | instid1(VALU_DEP_4)
    dd 0x7e1a4f0d    ; 01dcc: v_log_f32_e32 v13, v13
    dd 0x060c0d14    ; 01dd0: v_add_f32_e32 v6, v20, v6
    dd 0x08322d19    ; 01dd4: v_sub_f32_e32 v25, v25, v22
    dd 0xd6130014, 0x8469ff0c, 0x3f317217    ; 01dd8: v_fma_f32 v20, v12, 0x3f317217, -v26
    dd 0xcf4d0117, 0x05150281, 0x1b001516    ; 01de4: v_dual_fma_f32 v22, -v23, v21, v5 :: v_dual_add_nc_u32 v27, 1, v21
    dd 0xd5010006, 0x00361306    ; 01df0: v_cndmask_b32_e64 v6, v6, v9, s13
    dd 0xd47e006a, 0x0201ff05, 0x00000260    ; 01df8: v_cmp_class_f32_e64 vcc_lo, v5, 0x260
    dd 0xbf870244    ; 01e04: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_3) | instid1(VALU_DEP_4)
    dd 0x562818ff, 0x3377d1cf    ; 01e08: v_fmac_f32_e32 v20, 0x3377d1cf, v12
    dd 0x10121aff, 0x3f317217    ; 01e10: v_mul_f32_e32 v9, 0x3f317217, v13
    dd 0xd4110101, 0x0201ff0d, 0x7f800000    ; 01e18: v_cmp_lt_f32_e64 s1, |v13|, 0x7f800000
    dd 0xd416000a, 0x02022c80    ; 01e24: v_cmp_ge_f32_e64 s10, 0, v22
    dd 0xcf4c411b, 0x0515031a, 0x14001416    ; 01e2c: v_dual_fma_f32 v22, -v27, v21, v5 :: v_dual_add_f32 v20, v26, v20
    dd 0xbf870224    ; 01e38: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0xd613001a, 0x8425ff0d, 0x3f317217    ; 01e3c: v_fma_f32 v26, v13, 0x3f317217, -v9
    dd 0xd414000b, 0x02020cff, 0x0f800000    ; 01e48: v_cmp_gt_f32_e64 s11, 0xf800000, v6
    dd 0xd5010015, 0x002a2f15    ; 01e54: v_cndmask_b32_e64 v21, v21, v23, s10
    dd 0xbf8704a4    ; 01e5c: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xd411000a, 0x02022c80    ; 01e60: v_cmp_lt_f32_e64 s10, 0, v22
    dd 0xbe8c00ff, 0x3377d1cf    ; 01e68: s_mov_b32 s12, 0x3377d1cf
    dd 0xcf24010c, 0x0014000c, 0x1a000d0c    ; 01e70: v_dual_cndmask_b32 v12, v12, v20, s0 :: v_dual_fmac_f32 v26, s12, v13
    dd 0x10280cff, 0x4f800000    ; 01e7c: v_mul_f32_e32 v20, 0x4f800000, v6
    dd 0x84148535    ; 01e84: s_lshl_b32 s20, s53, 5
    dd 0xbf870112    ; 01e88: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcf245115, 0x0a1b010c, 0x1d00241b    ; 01e8c: v_dual_cndmask_b32 v27, v21, v27, s10 :: v_dual_sub_f32 v29, v12, v36
    dd 0xcf109109, 0x001a0106, 0x090b140c    ; 01e98: v_dual_add_f32 v12, v9, v26 :: v_dual_cndmask_b32 v9, v6, v20, s11
    dd 0xbe8000ff, 0xbeaaaaab    ; 01ea4: s_mov_b32 s0, 0xbeaaaaab
    dd 0xbf8701c2    ; 01eac: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_3) | instid1(VALU_DEP_3)
    dd 0x100c36ff, 0x37800000    ; 01eb0: v_mul_f32_e32 v6, 0x37800000, v27
    dd 0xcc284014, 0x0a000110    ; 01eb8: v_pk_mul_f32 v[20:21], v[16:17], s[0:1] op_sel_hi:[1,0]
    dd 0xcc284016, 0x0a000112    ; 01ec0: v_pk_mul_f32 v[22:23], v[18:19], s[0:1] op_sel_hi:[1,0]
    dd 0x7e346709    ; 01ec8: v_sqrt_f32_e32 v26, v9
    dd 0xcf24910d, 0x010c011b, 0x0c0e060d    ; 01ecc: v_dual_cndmask_b32 v13, v13, v12, s1 :: v_dual_cndmask_b32 v12, v27, v6, s14
    dd 0xbf870193    ; 01ed8: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcc294014, 0x0a01e114    ; 01edc: v_pk_add_f32 v[20:21], v[20:21], 0.5 op_sel_hi:[1,0]
    dd 0xcc294016, 0x0a01e116    ; 01ee4: v_pk_add_f32 v[22:23], v[22:23], 0.5 op_sel_hi:[1,0]
    dd 0xd47e0000, 0x0201ff09, 0x00000260    ; 01eec: v_cmp_class_f32_e64 s0, v9, 0x260
    dd 0xbf870004    ; 01ef8: s_delay_alu instid0(VALU_DEP_4)
    dd 0x080c3d0d    ; 01efc: v_sub_f32_e32 v6, v13, v30
    dd 0x81811434    ; 01f00: s_sub_co_i32 s1, s52, s20
    dd 0xcc284214, 0x5a022910    ; 01f04: v_pk_mul_f32 v[20:21], v[16:17], v[20:21] neg_lo:[0,1] neg_hi:[0,1]
    dd 0xcc284216, 0x5a022d12    ; 01f0c: v_pk_mul_f32 v[22:23], v[18:19], v[22:23] neg_lo:[0,1] neg_hi:[0,1]
    dd 0xcf4100c1, 0x001a0081, 0x1b001a0d    ; 01f14: v_dual_add_nc_u32 v13, -1, v26 :: v_dual_add_nc_u32 v27, 1, v26
    dd 0x8928a001    ; 01f20: s_min_i32 s40, s1, 32
    dd 0xbf870003    ; 01f24: s_delay_alu instid0(VALU_DEP_3)
    dd 0xcc294014, 0x0a01e514    ; 01f28: v_pk_add_f32 v[20:21], v[20:21], 1.0 op_sel_hi:[1,0]
    dd 0xd4440001, 0x02023828    ; 01f30: v_cmp_gt_i32_e64 s1, s40, v28
    dd 0xd443000a, 0x02023828    ; 01f38: v_cmp_le_i32_e64 s10, s40, v28
    dd 0xcc294016, 0x0a01e516    ; 01f40: v_pk_add_f32 v[22:23], v[22:23], 1.0 op_sel_hi:[1,0]
    dd 0xd613001e, 0x2426350d    ; 01f48: v_fma_f32 v30, -v13, v26, v9
    dd 0xcc284010, 0x1a022910    ; 01f50: v_pk_mul_f32 v[16:17], v[16:17], v[20:21]
    dd 0xd6130014, 0x2426351b    ; 01f58: v_fma_f32 v20, -v27, v26, v9
    dd 0xbf870214    ; 01f60: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xcc284012, 0x1a022d12    ; 01f64: v_pk_mul_f32 v[18:19], v[18:19], v[22:23]
    dd 0xd416000c, 0x02023c80    ; 01f6c: v_cmp_ge_f32_e64 s12, 0, v30
    dd 0xbf870214    ; 01f74: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xcf249119, 0x04110118, 0x10051011    ; 01f78: v_dual_cndmask_b32 v17, v25, v17, s4 :: v_dual_cndmask_b32 v16, v24, v16, s5
    dd 0xd4110004, 0x02022880    ; 01f84: v_cmp_lt_f32_e64 s4, 0, v20
    dd 0xbf870214    ; 01f8c: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xcf249106, 0x0613011d, 0x12091213    ; 01f90: v_dual_cndmask_b32 v19, v6, v19, s6 :: v_dual_cndmask_b32 v18, v29, v18, s9
    dd 0xd5010006, 0x00321b1a    ; 01f9c: v_cndmask_b32_e64 v6, v26, v13, s12
    dd 0xbf870194    ; 01fa4: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcc29400a, 0x1a02210a    ; 01fa8: v_pk_add_f32 v[10:11], v[10:11], v[16:17]
    dd 0xcc29400e, 0x1a02250e    ; 01fb0: v_pk_add_f32 v[14:15], v[14:15], v[18:19]
    dd 0xbf870193    ; 01fb8: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd5010006, 0x00123706    ; 01fbc: v_cndmask_b32_e64 v6, v6, v27, s4
    dd 0xcf24910a, 0x0207010b, 0x02030207    ; 01fc4: v_dual_cndmask_b32 v7, v10, v7, s2 :: v_dual_cndmask_b32 v2, v11, v2, s3
    dd 0xbf870113    ; 01fd0: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcf24910e, 0x0703010f, 0x08080803    ; 01fd4: v_dual_cndmask_b32 v3, v14, v3, s7 :: v_dual_cndmask_b32 v8, v15, v8, s8
    dd 0xd4140002, 0x02020eff, 0x0f800000    ; 01fe0: v_cmp_gt_f32_e64 s2, 0xf800000, v7
    dd 0xbf870223    ; 01fec: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0xd4140003, 0x020204ff, 0x0f800000    ; 01ff0: v_cmp_gt_f32_e64 s3, 0xf800000, v2
    dd 0xc8c604ff, 0x0a0a0eff, 0x4f800000    ; 01ffc: v_dual_mul_f32 v10, 0x4f800000, v2 :: v_dual_mul_f32 v11, 0x4f800000, v7
    dd 0xd4140004, 0x020210ff, 0x0f800000    ; 02008: v_cmp_gt_f32_e64 s4, 0xf800000, v8
    dd 0x101a10ff, 0x4f800000    ; 02014: v_mul_f32_e32 v13, 0x4f800000, v8
    dd 0xd4140005, 0x020206ff, 0x0f800000    ; 0201c: v_cmp_gt_f32_e64 s5, 0xf800000, v3
    dd 0xbe8600ff, 0x4f800000    ; 02028: s_mov_b32 s6, 0x4f800000
    dd 0xbf8701b9    ; 02030: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(VALU_DEP_3)
    dd 0xcf0c9006, 0x00030102, 0x0a030a0e    ; 02034: v_dual_mul_f32 v14, s6, v3 :: v_dual_cndmask_b32 v10, v2, v10, s3
    dd 0xcf249107, 0x020b0108, 0x08040d07    ; 02040: v_dual_cndmask_b32 v7, v7, v11, s2 :: v_dual_cndmask_b32 v8, v8, v13, s4
    dd 0x10040cff, 0x37800000    ; 0204c: v_mul_f32_e32 v2, 0x37800000, v6
    dd 0xd5010003, 0x00161d03    ; 02054: v_cndmask_b32_e64 v3, v3, v14, s5
    dd 0xbf870004    ; 0205c: s_delay_alu instid0(VALU_DEP_4)
    dd 0x7e16670a    ; 02060: v_sqrt_f32_e32 v11, v10
    dd 0xd47e0006, 0x0201ff0a, 0x00000260    ; 02064: v_cmp_class_f32_e64 s6, v10, 0x260
    dd 0x7e1a6707    ; 02070: v_sqrt_f32_e32 v13, v7
    dd 0xd47e0007, 0x0201ff07, 0x00000260    ; 02074: v_cmp_class_f32_e64 s7, v7, 0x260
    dd 0x7e1c6708    ; 02080: v_sqrt_f32_e32 v14, v8
    dd 0xd47e0008, 0x0201ff08, 0x00000260    ; 02084: v_cmp_class_f32_e64 s8, v8, 0x260
    dd 0x7e1e6703    ; 02090: v_sqrt_f32_e32 v15, v3
    dd 0xd47e0009, 0x0201ff03, 0x00000260    ; 02094: v_cmp_class_f32_e64 s9, v3, 0x260
    dd 0xcf4100c1, 0x000b0081, 0x11000b10    ; 020a0: v_dual_add_nc_u32 v16, -1, v11 :: v_dual_add_nc_u32 v17, 1, v11
    dd 0xbf870317    ; 020ac: s_delay_alu instid0(TRANS32_DEP_3) | instskip(NEXT) | instid1(TRANS32_DEP_2)
    dd 0xcf4100c1, 0x000d0081, 0x13000d12    ; 020b0: v_dual_add_nc_u32 v18, -1, v13 :: v_dual_add_nc_u32 v19, 1, v13
    dd 0xcf4100c1, 0x000e0081, 0x15000e14    ; 020bc: v_dual_add_nc_u32 v20, -1, v14 :: v_dual_add_nc_u32 v21, 1, v14
    dd 0xbf870215    ; 020c8: s_delay_alu instid0(TRANS32_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xcf4100c1, 0x000f0081, 0x17000f16    ; 020cc: v_dual_add_nc_u32 v22, -1, v15 :: v_dual_add_nc_u32 v23, 1, v15
    dd 0xcf4d3110, 0x0a0b1311, 0x190a0b18    ; 020d8: v_dual_fma_f32 v24, -v16, v11, v10 :: v_dual_fma_f32 v25, -v17, v11, v10
    dd 0xbf870214    ; 020e4: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xcf4d3112, 0x070d1313, 0x1b070d1a    ; 020e8: v_dual_fma_f32 v26, -v18, v13, v7 :: v_dual_fma_f32 v27, -v19, v13, v7
    dd 0xcf4d3114, 0x080e1315, 0x1e080e1d    ; 020f4: v_dual_fma_f32 v29, -v20, v14, v8 :: v_dual_fma_f32 v30, -v21, v14, v8
    dd 0xbf870214    ; 02100: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xcf4d3116, 0x030f1317, 0x20030f1f    ; 02104: v_dual_fma_f32 v31, -v22, v15, v3 :: v_dual_fma_f32 v32, -v23, v15, v3
    dd 0xd416000c, 0x02023080    ; 02110: v_cmp_ge_f32_e64 s12, 0, v24
    dd 0xd411000d, 0x02023280    ; 02118: v_cmp_lt_f32_e64 s13, 0, v25
    dd 0xd416000e, 0x02023480    ; 02120: v_cmp_ge_f32_e64 s14, 0, v26
    dd 0xd411000f, 0x02023680    ; 02128: v_cmp_lt_f32_e64 s15, 0, v27
    dd 0xd4160010, 0x02023a80    ; 02130: v_cmp_ge_f32_e64 s16, 0, v29
    dd 0xd4110011, 0x02023c80    ; 02138: v_cmp_lt_f32_e64 s17, 0, v30
    dd 0xd4160012, 0x02023e80    ; 02140: v_cmp_ge_f32_e64 s18, 0, v31
    dd 0xd4110013, 0x02024080    ; 02148: v_cmp_lt_f32_e64 s19, 0, v32
    dd 0xcf24910b, 0x0c10010d, 0x0d0e120b    ; 02150: v_dual_cndmask_b32 v11, v11, v16, s12 :: v_dual_cndmask_b32 v13, v13, v18, s14
    dd 0xbf870113    ; 0215c: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcf24910e, 0x1014010f, 0x0f12160e    ; 02160: v_dual_cndmask_b32 v14, v14, v20, s16 :: v_dual_cndmask_b32 v15, v15, v22, s18
    dd 0xcf249106, 0x0b02010b, 0x060d1102    ; 0216c: v_dual_cndmask_b32 v2, v6, v2, s11 :: v_dual_cndmask_b32 v6, v11, v17, s13
    dd 0xbf870192    ; 02178: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf24910d, 0x0f13010e, 0x0d11150b    ; 0217c: v_dual_cndmask_b32 v11, v13, v19, s15 :: v_dual_cndmask_b32 v13, v14, v21, s17
    dd 0xd501000e, 0x004e2f0f    ; 02188: v_cndmask_b32_e64 v14, v15, v23, s19
    dd 0xbf870112    ; 02190: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xc8c60cff, 0x0f1016ff, 0x37800000    ; 02194: v_dual_mul_f32 v15, 0x37800000, v6 :: v_dual_mul_f32 v16, 0x37800000, v11
    dd 0xc8c61aff, 0x11121cff, 0x37800000    ; 021a0: v_dual_mul_f32 v17, 0x37800000, v13 :: v_dual_mul_f32 v18, 0x37800000, v14
    dd 0xbf870112    ; 021ac: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcf249106, 0x030f010b, 0x0f021006    ; 021b0: v_dual_cndmask_b32 v6, v6, v15, s3 :: v_dual_cndmask_b32 v15, v11, v16, s2
    dd 0xcf24910d, 0x0411010e, 0x0e05120d    ; 021bc: v_dual_cndmask_b32 v13, v13, v17, s4 :: v_dual_cndmask_b32 v14, v14, v18, s5
    dd 0xbf870112    ; 021c8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcf249106, 0x060a010f, 0x0a07070b    ; 021cc: v_dual_cndmask_b32 v11, v6, v10, s6 :: v_dual_cndmask_b32 v10, v15, v7, s7
    dd 0xcf24910d, 0x0808010e, 0x06090307    ; 021d8: v_dual_cndmask_b32 v7, v13, v8, s8 :: v_dual_cndmask_b32 v6, v14, v3, s9
    dd 0xbe82200a    ; 021e4: s_and_saveexec_b32 s2, s10
    dd 0xbf870009    ; 021e8: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8d02027e    ; 021ec: s_xor_b32 s2, exec_lo, s2
    dd 0x4a08021c    ; 021f0: v_add_nc_u32_e32 v4, s28, v1
    dd 0xbe822202    ; 021f4: s_or_saveexec_b32 s2, s2
    dd 0x02060b0c    ; 021f8: v_cndmask_b32_e32 v3, v12, v5, vcc_lo
    dd 0xd501000f, 0x00021302    ; 021fc: v_cndmask_b32_e64 v15, v2, v9, s0
    dd 0x8d7e027e    ; 02204: s_xor_b32 exec_lo, exec_lo, s2
    dd 0xbfa5001e    ; 02208: s_cbranch_execz 30
    dd 0xbf870112    ; 0220c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xca100103, 0x0c0c010a    ; 02210: v_dual_mov_b32 v12, v3 :: v_dual_mov_b32 v13, v10
    dd 0xcf20810b, 0x0000010f, 0x0800000e    ; 02218: v_dual_mov_b32 v14, v11 :: v_dual_mov_b32 v8, v15
    dd 0xcf408014, 0x001c0080, 0x11000001    ; 02224: v_dual_add_nc_u32 v1, s20, v28 :: v_dual_mov_b32 v17, 0
    dd 0xbf870091    ; 02230: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6350010, 0x0411ff01, 0x00000180    ; 02234: v_mad_u32 v16, v1, 0x180, v4
    dd 0xd6520010, 0x00a90510    ; 02240: v_lshl_add_u64 v[16:17], v[16:17], 2, s[42:43]
    dd 0xbf870001    ; 02248: s_delay_alu instid0(VALU_DEP_1)
    dd 0x5024208c    ; 0224c: v_add_nc_u64_e32 v[18:19], 12, v[16:17]
    dd 0xbf880f9f    ; 02250: s_wait_alu depctr_va_vdst(0)
    dd 0xbf880f9f    ; 02254: s_wait_alu depctr_va_vdst(0)
    dd 0xee07007c, 0x06080000, 0x00000010    ; 02258: global_store_b96 v[16:17], v[12:14], off scope:SCOPE_DEV
    dd 0xbfc50000    ; 02264: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 02268: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf880f9f    ; 0226c: s_wait_alu depctr_va_vdst(0)
    dd 0xee07007c, 0x03080000, 0x00000012    ; 02270: global_store_b96 v[18:19], v[6:8], off scope:SCOPE_DEV
    dd 0xbfc50000    ; 0227c: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 02280: s_wait_alu depctr_vm_vsrc(0)
    dd 0x8c7e027e    ; 02284: s_or_b32 exec_lo, exec_lo, s2
    dd 0x8b6a217e    ; 02288: s_and_b32 vcc_lo, exec_lo, s33
    dd 0xbfa40001    ; 0228c: s_cbranch_vccnz 1
    dd 0xbf94fffd    ; 02290: s_barrier_wait 0xfffd
    dd 0xbfc00000    ; 02294: s_wait_loadcnt 0x0
    dd 0xcf110132, 0x00030081, 0x18000402    ; 02298: v_dual_add_f32 v2, v50, v3 :: v_dual_add_nc_u32 v24, 1, v4
    dd 0xcf410082, 0x00040083, 0x1400040c    ; 022a4: v_dual_add_nc_u32 v12, 2, v4 :: v_dual_add_nc_u32 v20, 3, v4
    dd 0xcf404084, 0x00040137, 0x0e000f08    ; 022b0: v_dual_add_nc_u32 v8, 4, v4 :: v_dual_add_f32 v14, v55, v15
    dd 0x4a200885    ; 022bc: v_add_nc_u32_e32 v16, 5, v4
    dd 0xcf212080, 0x00000084, 0x01400005    ; 022c0: v_dual_mov_b32 v5, 0 :: v_dual_bitop2_b32 v1, 4, v0 bitop3:0x40
    dd 0x36120082    ; 022cc: v_and_b32_e32 v9, 2, v0
    dd 0x361a0081    ; 022d0: v_and_b32_e32 v13, 1, v0
    dd 0x7c28050e    ; 022d4: v_cmp_gt_f32_e32 vcc_lo, v14, v2
    dd 0xd4160000, 0x02021d02    ; 022d8: v_cmp_ge_f32_e64 s0, v2, v14
    dd 0xd44a0002, 0x02020280    ; 022e0: v_cmp_eq_u32_e64 s2, 0, v1
    dd 0xd4410005, 0x02021cc1    ; 022e8: v_cmp_lt_i32_e64 s5, -1, v14
    dd 0xd41d0006, 0x02021c80    ; 022f0: v_cmp_neq_f32_e64 s6, 0, v14
    dd 0xd44a0003, 0x02021280    ; 022f8: v_cmp_eq_u32_e64 s3, 0, v9
    dd 0xd44a0004, 0x02021a80    ; 02300: v_cmp_eq_u32_e64 s4, 0, v13
    dd 0xd4410007, 0x020204c1    ; 02308: v_cmp_lt_i32_e64 s7, -1, v2
    dd 0xd41d0008, 0x02020480    ; 02310: v_cmp_neq_f32_e64 s8, 0, v2
    dd 0xd5010001, 0x00158281    ; 02318: v_cndmask_b32_e64 v1, 1, -1, s5
    dd 0xca100133, 0x12120134    ; 02320: v_dual_mov_b32 v18, v51 :: v_dual_mov_b32 v19, v52
    dd 0xbf870224    ; 02328: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0xd5010009, 0x001d8281    ; 0232c: v_cndmask_b32_e64 v9, 1, -1, s7
    dd 0x7e2c0335    ; 02334: v_mov_b32_e32 v22, v53
    dd 0xcf408101, 0x000e0136, 0x17000001    ; 02338: v_dual_add_nc_u32 v1, v1, v14 :: v_dual_mov_b32 v23, v54
    dd 0xbf870214    ; 02344: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xcc294012, 0x1a021512    ; 02348: v_pk_add_f32 v[18:19], v[18:19], v[10:11]
    dd 0x4a120509    ; 02350: v_add_nc_u32_e32 v9, v9, v2
    dd 0xbf870003    ; 02354: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd5010019, 0x001a02ff, 0x80000001    ; 02358: v_cndmask_b32_e64 v25, 0x80000001, v1, s6
    dd 0xcc29401a, 0x1a020d16    ; 02364: v_pk_add_f32 v[26:27], v[22:23], v[6:7]
    dd 0xd4140005, 0x02020512    ; 0236c: v_cmp_gt_f32_e64 s5, v18, v2
    dd 0xd4140006, 0x02020513    ; 02374: v_cmp_gt_f32_e64 s6, v19, v2
    dd 0xd4160007, 0x02022502    ; 0237c: v_cmp_ge_f32_e64 s7, v2, v18
    dd 0xd4140009, 0x02022513    ; 02384: v_cmp_gt_f32_e64 s9, v19, v18
    dd 0xd414000a, 0x0202051a    ; 0238c: v_cmp_gt_f32_e64 s10, v26, v2
    dd 0xd414000b, 0x0202051b    ; 02394: v_cmp_gt_f32_e64 s11, v27, v2
    dd 0xd414000c, 0x0202251a    ; 0239c: v_cmp_gt_f32_e64 s12, v26, v18
    dd 0xd414000d, 0x0202251b    ; 023a4: v_cmp_gt_f32_e64 s13, v27, v18
    dd 0xd414000e, 0x0202250e    ; 023ac: v_cmp_gt_f32_e64 s14, v14, v18
    dd 0xd416000f, 0x02022702    ; 023b4: v_cmp_ge_f32_e64 s15, v2, v19
    dd 0xd4160010, 0x02022712    ; 023bc: v_cmp_ge_f32_e64 s16, v18, v19
    dd 0xd4140011, 0x0202271a    ; 023c4: v_cmp_gt_f32_e64 s17, v26, v19
    dd 0xd4140012, 0x0202271b    ; 023cc: v_cmp_gt_f32_e64 s18, v27, v19
    dd 0xd4140013, 0x0202270e    ; 023d4: v_cmp_gt_f32_e64 s19, v14, v19
    dd 0xd4160014, 0x02023502    ; 023dc: v_cmp_ge_f32_e64 s20, v2, v26
    dd 0xd4160015, 0x02023512    ; 023e4: v_cmp_ge_f32_e64 s21, v18, v26
    dd 0xd4160016, 0x02023513    ; 023ec: v_cmp_ge_f32_e64 s22, v19, v26
    dd 0xd4140017, 0x0202351b    ; 023f4: v_cmp_gt_f32_e64 s23, v27, v26
    dd 0xd4140018, 0x0202350e    ; 023fc: v_cmp_gt_f32_e64 s24, v14, v26
    dd 0xd4160019, 0x02023702    ; 02404: v_cmp_ge_f32_e64 s25, v2, v27
    dd 0xd416001a, 0x02023712    ; 0240c: v_cmp_ge_f32_e64 s26, v18, v27
    dd 0xd416001b, 0x02023713    ; 02414: v_cmp_ge_f32_e64 s27, v19, v27
    dd 0xd416001c, 0x0202371a    ; 0241c: v_cmp_ge_f32_e64 s28, v26, v27
    dd 0xd414001d, 0x0202370e    ; 02424: v_cmp_gt_f32_e64 s29, v14, v27
    dd 0xd416001e, 0x02021d12    ; 0242c: v_cmp_ge_f32_e64 s30, v18, v14
    dd 0xd416001f, 0x02021d13    ; 02434: v_cmp_ge_f32_e64 s31, v19, v14
    dd 0xd4160021, 0x02021d1a    ; 0243c: v_cmp_ge_f32_e64 s33, v26, v14
    dd 0xd4160022, 0x02021d1b    ; 02444: v_cmp_ge_f32_e64 s34, v27, v14
    dd 0xd5010001, 0x00150280    ; 0244c: v_cndmask_b32_e64 v1, 0, 1, s5
    dd 0xd501000d, 0x00190280    ; 02454: v_cndmask_b32_e64 v13, 0, 1, s6
    dd 0xd5010011, 0x002d0280    ; 0245c: v_cndmask_b32_e64 v17, 0, 1, s11
    dd 0xd5010015, 0x00250280    ; 02464: v_cndmask_b32_e64 v21, 0, 1, s9
    dd 0xd5010016, 0x00310280    ; 0246c: v_cndmask_b32_e64 v22, 0, 1, s12
    dd 0xd5010017, 0x00390280    ; 02474: v_cndmask_b32_e64 v23, 0, 1, s14
    dd 0xd501001d, 0x00410280    ; 0247c: v_cndmask_b32_e64 v29, 0, 1, s16
    dd 0xd501001e, 0x00450280    ; 02484: v_cndmask_b32_e64 v30, 0, 1, s17
    dd 0xd501001f, 0x004d0280    ; 0248c: v_cndmask_b32_e64 v31, 0, 1, s19
    dd 0xd5010020, 0x00550280    ; 02494: v_cndmask_b32_e64 v32, 0, 1, s21
    dd 0xd5010021, 0x00590280    ; 0249c: v_cndmask_b32_e64 v33, 0, 1, s22
    dd 0xd5010022, 0x00610280    ; 024a4: v_cndmask_b32_e64 v34, 0, 1, s24
    dd 0xd5010023, 0x00690280    ; 024ac: v_cndmask_b32_e64 v35, 0, 1, s26
    dd 0xd5010024, 0x006d0280    ; 024b4: v_cndmask_b32_e64 v36, 0, 1, s27
    dd 0xd5010025, 0x00750280    ; 024bc: v_cndmask_b32_e64 v37, 0, 1, s29
    dd 0xd5010026, 0x00790280    ; 024c4: v_cndmask_b32_e64 v38, 0, 1, s30
    dd 0xd5010027, 0x007d0280    ; 024cc: v_cndmask_b32_e64 v39, 0, 1, s31
    dd 0xd5010028, 0x00890280    ; 024d4: v_cndmask_b32_e64 v40, 0, 1, s34
    dd 0xd5207c01, 0x002a030d    ; 024dc: v_add_co_ci_u32_e64 v1, null, v13, v1, s10
    dd 0xd5207c0d, 0x00362b16    ; 024e4: v_add_co_ci_u32_e64 v13, null, v22, v21, s13
    dd 0xd5207c15, 0x004a3b1e    ; 024ec: v_add_co_ci_u32_e64 v21, null, v30, v29, s18
    dd 0xd5207c16, 0x005e4121    ; 024f4: v_add_co_ci_u32_e64 v22, null, v33, v32, s23
    dd 0xd5207c1d, 0x00724724    ; 024fc: v_add_co_ci_u32_e64 v29, null, v36, v35, s28
    dd 0xd5207c1e, 0x00864d27    ; 02504: v_add_co_ci_u32_e64 v30, null, v39, v38, s33
    dd 0xd5010020, 0x002212ff, 0x80000001    ; 0250c: v_cndmask_b32_e64 v32, 0x80000001, v9, s8
    dd 0xd5207c01, 0x01aa2301    ; 02518: v_add_co_ci_u32_e64 v1, null, v1, v17, vcc_lo
    dd 0xd5207c09, 0x001e2f0d    ; 02520: v_add_co_ci_u32_e64 v9, null, v13, v23, s7
    dd 0xd5207c0d, 0x003e3f15    ; 02528: v_add_co_ci_u32_e64 v13, null, v21, v31, s15
    dd 0xd5207c11, 0x00524516    ; 02530: v_add_co_ci_u32_e64 v17, null, v22, v34, s20
    dd 0xd5207c15, 0x00664b1d    ; 02538: v_add_co_ci_u32_e64 v21, null, v29, v37, s25
    dd 0xd5207c16, 0x0002511e    ; 02540: v_add_co_ci_u32_e64 v22, null, v30, v40, s0
    dd 0xcf249119, 0x020e0119, 0x1d030e17    ; 02548: v_dual_cndmask_b32 v23, v25, v14, s2 :: v_dual_cndmask_b32 v29, v25, v14, s3
    dd 0xd5010019, 0x00121d19    ; 02554: v_cndmask_b32_e64 v25, v25, v14, s4
    dd 0xcf249120, 0x02020120, 0x1f03021e    ; 0255c: v_dual_cndmask_b32 v30, v32, v2, s2 :: v_dual_cndmask_b32 v31, v32, v2, s3
    dd 0xd5010020, 0x00120520    ; 02568: v_cndmask_b32_e64 v32, v32, v2, s4
    dd 0xbebb0080    ; 02570: s_mov_b32 s59, 0
    dd 0xbf880f9f    ; 02574: s_wait_alu depctr_va_vdst(0)
    dd 0x7e4202fa, 0xff016102    ; 02578: v_mov_b32_dpp v33, v2 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0x7e4402fa, 0xff01610e    ; 02580: v_mov_b32_dpp v34, v14 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0x7e4602fa, 0xff01611a    ; 02588: v_mov_b32_dpp v35, v26 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0x7e4802fa, 0xff01611b    ; 02590: v_mov_b32_dpp v36, v27 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0x7e4a02fa, 0xff016112    ; 02598: v_mov_b32_dpp v37, v18 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0x7e4c02fa, 0xff016113    ; 025a0: v_mov_b32_dpp v38, v19 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0x7c8236c1    ; 025a8: v_cmp_lt_i32_e32 vcc_lo, -1, v27
    dd 0xd4410000, 0x020234c1    ; 025ac: v_cmp_lt_i32_e64 s0, -1, v26
    dd 0xd41d0005, 0x02023480    ; 025b4: v_cmp_neq_f32_e64 s5, 0, v26
    dd 0xd41d0006, 0x02023680    ; 025bc: v_cmp_neq_f32_e64 s6, 0, v27
    dd 0xd4410007, 0x020226c1    ; 025c4: v_cmp_lt_i32_e64 s7, -1, v19
    dd 0xd4410008, 0x020224c1    ; 025cc: v_cmp_lt_i32_e64 s8, -1, v18
    dd 0xd41d0009, 0x02022480    ; 025d4: v_cmp_neq_f32_e64 s9, 0, v18
    dd 0xd41d000a, 0x02022680    ; 025dc: v_cmp_neq_f32_e64 s10, 0, v19
    dd 0xd411000b, 0x02024320    ; 025e4: v_cmp_lt_f32_e64 s11, v32, v33
    dd 0xd411000c, 0x02024319    ; 025ec: v_cmp_lt_f32_e64 s12, v25, v33
    dd 0xd411000d, 0x02024520    ; 025f4: v_cmp_lt_f32_e64 s13, v32, v34
    dd 0xd411000e, 0x02024519    ; 025fc: v_cmp_lt_f32_e64 s14, v25, v34
    dd 0xd5010027, 0x00018281    ; 02604: v_cndmask_b32_e64 v39, 1, -1, s0
    dd 0xd5010028, 0x01a98281    ; 0260c: v_cndmask_b32_e64 v40, 1, -1, vcc_lo
    dd 0x7c224720    ; 02614: v_cmp_lt_f32_e32 vcc_lo, v32, v35
    dd 0xd4110000, 0x02024719    ; 02618: v_cmp_lt_f32_e64 s0, v25, v35
    dd 0xd411000f, 0x02024920    ; 02620: v_cmp_lt_f32_e64 s15, v32, v36
    dd 0xd4110010, 0x02024919    ; 02628: v_cmp_lt_f32_e64 s16, v25, v36
    dd 0xd5010029, 0x00218281    ; 02630: v_cndmask_b32_e64 v41, 1, -1, s8
    dd 0xd501002a, 0x001d8281    ; 02638: v_cndmask_b32_e64 v42, 1, -1, s7
    dd 0xd4110007, 0x02024b20    ; 02640: v_cmp_lt_f32_e64 s7, v32, v37
    dd 0xd4110008, 0x02024b19    ; 02648: v_cmp_lt_f32_e64 s8, v25, v37
    dd 0xd4110011, 0x02024d20    ; 02650: v_cmp_lt_f32_e64 s17, v32, v38
    dd 0xd4110012, 0x02024d19    ; 02658: v_cmp_lt_f32_e64 s18, v25, v38
    dd 0xd5010019, 0x002d0280    ; 02660: v_cndmask_b32_e64 v25, 0, 1, s11
    dd 0xd5010020, 0x00310280    ; 02668: v_cndmask_b32_e64 v32, 0, 1, s12
    dd 0xcf410128, 0x001b0127, 0x27001a28    ; 02670: v_dual_add_nc_u32 v40, v40, v27 :: v_dual_add_nc_u32 v39, v39, v26
    dd 0xd501002b, 0x003d0280    ; 0267c: v_cndmask_b32_e64 v43, 0, 1, s15
    dd 0xd501002c, 0x00410280    ; 02684: v_cndmask_b32_e64 v44, 0, 1, s16
    dd 0xcf41012a, 0x00130129, 0x2900122a    ; 0268c: v_dual_add_nc_u32 v42, v42, v19 :: v_dual_add_nc_u32 v41, v41, v18
    dd 0xd501002d, 0x00450280    ; 02698: v_cndmask_b32_e64 v45, 0, 1, s17
    dd 0xd501002e, 0x00490280    ; 026a0: v_cndmask_b32_e64 v46, 0, 1, s18
    dd 0xd5010027, 0x00164eff, 0x80000001    ; 026a8: v_cndmask_b32_e64 v39, 0x80000001, v39, s5
    dd 0xd5010028, 0x001a50ff, 0x80000001    ; 026b4: v_cndmask_b32_e64 v40, 0x80000001, v40, s6
    dd 0xd5010029, 0x002652ff, 0x80000001    ; 026c0: v_cndmask_b32_e64 v41, 0x80000001, v41, s9
    dd 0xd501002a, 0x002a54ff, 0x80000001    ; 026cc: v_cndmask_b32_e64 v42, 0x80000001, v42, s10
    dd 0xd5207c01, 0x001e3301    ; 026d8: v_add_co_ci_u32_e64 v1, null, v1, v25, s7
    dd 0xd5207c16, 0x00224116    ; 026e0: v_add_co_ci_u32_e64 v22, null, v22, v32, s8
    dd 0xcf249128, 0x031b0128, 0x20041b19    ; 026e8: v_dual_cndmask_b32 v25, v40, v27, s3 :: v_dual_cndmask_b32 v32, v40, v27, s4
    dd 0xcf249128, 0x021b0127, 0x2f021a28    ; 026f4: v_dual_cndmask_b32 v40, v40, v27, s2 :: v_dual_cndmask_b32 v47, v39, v26, s2
    dd 0xcf249127, 0x031a0127, 0x27041a30    ; 02700: v_dual_cndmask_b32 v48, v39, v26, s3 :: v_dual_cndmask_b32 v39, v39, v26, s4
    dd 0xcf24912a, 0x0313012a, 0x32041331    ; 0270c: v_dual_cndmask_b32 v49, v42, v19, s3 :: v_dual_cndmask_b32 v50, v42, v19, s4
    dd 0xcf24912a, 0x02130129, 0x3302122a    ; 02718: v_dual_cndmask_b32 v42, v42, v19, s2 :: v_dual_cndmask_b32 v51, v41, v18, s2
    dd 0xcf249129, 0x03120129, 0x29041234    ; 02724: v_dual_cndmask_b32 v52, v41, v18, s3 :: v_dual_cndmask_b32 v41, v41, v18, s4
    dd 0xd5207c01, 0x01aa5b01    ; 02730: v_add_co_ci_u32_e64 v1, null, v1, v45, vcc_lo
    dd 0xd5207c16, 0x00025d16    ; 02738: v_add_co_ci_u32_e64 v22, null, v22, v46, s0
    dd 0x7c224327    ; 02740: v_cmp_lt_f32_e32 vcc_lo, v39, v33
    dd 0xd4110000, 0x02024320    ; 02744: v_cmp_lt_f32_e64 s0, v32, v33
    dd 0xd4110005, 0x02024727    ; 0274c: v_cmp_lt_f32_e64 s5, v39, v35
    dd 0xd4110006, 0x02024720    ; 02754: v_cmp_lt_f32_e64 s6, v32, v35
    dd 0xd4110007, 0x02024927    ; 0275c: v_cmp_lt_f32_e64 s7, v39, v36
    dd 0xd4110008, 0x02024920    ; 02764: v_cmp_lt_f32_e64 s8, v32, v36
    dd 0xd4110009, 0x02024527    ; 0276c: v_cmp_lt_f32_e64 s9, v39, v34
    dd 0xd411000a, 0x02024520    ; 02774: v_cmp_lt_f32_e64 s10, v32, v34
    dd 0xd411000b, 0x02024329    ; 0277c: v_cmp_lt_f32_e64 s11, v41, v33
    dd 0xd411000c, 0x02024332    ; 02784: v_cmp_lt_f32_e64 s12, v50, v33
    dd 0xd411000f, 0x02024b29    ; 0278c: v_cmp_lt_f32_e64 s15, v41, v37
    dd 0xd4110010, 0x02024b32    ; 02794: v_cmp_lt_f32_e64 s16, v50, v37
    dd 0xd4110011, 0x02024d29    ; 0279c: v_cmp_lt_f32_e64 s17, v41, v38
    dd 0xd4110012, 0x02024d32    ; 027a4: v_cmp_lt_f32_e64 s18, v50, v38
    dd 0xd4110013, 0x02024529    ; 027ac: v_cmp_lt_f32_e64 s19, v41, v34
    dd 0xd4110014, 0x02024532    ; 027b4: v_cmp_lt_f32_e64 s20, v50, v34
    dd 0xd4110015, 0x02024b27    ; 027bc: v_cmp_lt_f32_e64 s21, v39, v37
    dd 0xd4110016, 0x02024b20    ; 027c4: v_cmp_lt_f32_e64 s22, v32, v37
    dd 0xd4110017, 0x02024d27    ; 027cc: v_cmp_lt_f32_e64 s23, v39, v38
    dd 0xd4110018, 0x02024d20    ; 027d4: v_cmp_lt_f32_e64 s24, v32, v38
    dd 0xd4110019, 0x02024729    ; 027dc: v_cmp_lt_f32_e64 s25, v41, v35
    dd 0xd411001a, 0x02024732    ; 027e4: v_cmp_lt_f32_e64 s26, v50, v35
    dd 0xd411001b, 0x02024929    ; 027ec: v_cmp_lt_f32_e64 s27, v41, v36
    dd 0xd411001c, 0x02024932    ; 027f4: v_cmp_lt_f32_e64 s28, v50, v36
    dd 0xd5207c01, 0x00365701    ; 027fc: v_add_co_ci_u32_e64 v1, null, v1, v43, s13
    dd 0xd5207c16, 0x003a5916    ; 02804: v_add_co_ci_u32_e64 v22, null, v22, v44, s14
    dd 0xd5010020, 0x01a90280    ; 0280c: v_cndmask_b32_e64 v32, 0, 1, vcc_lo
    dd 0xd5010021, 0x00010280    ; 02814: v_cndmask_b32_e64 v33, 0, 1, s0
    dd 0xd5010022, 0x001d0280    ; 0281c: v_cndmask_b32_e64 v34, 0, 1, s7
    dd 0xd5010023, 0x00210280    ; 02824: v_cndmask_b32_e64 v35, 0, 1, s8
    dd 0xd5010024, 0x002d0280    ; 0282c: v_cndmask_b32_e64 v36, 0, 1, s11
    dd 0xd5010025, 0x00310280    ; 02834: v_cndmask_b32_e64 v37, 0, 1, s12
    dd 0xd5010026, 0x00450280    ; 0283c: v_cndmask_b32_e64 v38, 0, 1, s17
    dd 0xd5010027, 0x00490280    ; 02844: v_cndmask_b32_e64 v39, 0, 1, s18
    dd 0xd5010029, 0x005d0280    ; 0284c: v_cndmask_b32_e64 v41, 0, 1, s23
    dd 0xd501002b, 0x00610280    ; 02854: v_cndmask_b32_e64 v43, 0, 1, s24
    dd 0xd501002c, 0x006d0280    ; 0285c: v_cndmask_b32_e64 v44, 0, 1, s27
    dd 0xd501002d, 0x00710280    ; 02864: v_cndmask_b32_e64 v45, 0, 1, s28
    dd 0xd5207c09, 0x003e4909    ; 0286c: v_add_co_ci_u32_e64 v9, null, v9, v36, s15
    dd 0xd5207c0d, 0x00424b0d    ; 02874: v_add_co_ci_u32_e64 v13, null, v13, v37, s16
    dd 0xd5207c11, 0x00564111    ; 0287c: v_add_co_ci_u32_e64 v17, null, v17, v32, s21
    dd 0xd5207c15, 0x005a4315    ; 02884: v_add_co_ci_u32_e64 v21, null, v21, v33, s22
    dd 0xbf870214    ; 0288c: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd5207c09, 0x00664d09    ; 02890: v_add_co_ci_u32_e64 v9, null, v9, v38, s25
    dd 0xd5207c0d, 0x006a4f0d    ; 02898: v_add_co_ci_u32_e64 v13, null, v13, v39, s26
    dd 0xbf870214    ; 028a0: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd5207c11, 0x00165311    ; 028a4: v_add_co_ci_u32_e64 v17, null, v17, v41, s5
    dd 0xd5207c15, 0x001a5715    ; 028ac: v_add_co_ci_u32_e64 v21, null, v21, v43, s6
    dd 0xbf870214    ; 028b4: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd5207c09, 0x004e5909    ; 028b8: v_add_co_ci_u32_e64 v9, null, v9, v44, s19
    dd 0xd5207c0d, 0x00525b0d    ; 028c0: v_add_co_ci_u32_e64 v13, null, v13, v45, s20
    dd 0xbf870214    ; 028c8: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd5207c11, 0x00264511    ; 028cc: v_add_co_ci_u32_e64 v17, null, v17, v34, s9
    dd 0xd5207c15, 0x002a4715    ; 028d4: v_add_co_ci_u32_e64 v21, null, v21, v35, s10
    dd 0xbf88ef9f    ; 028dc: s_wait_alu depctr_va_vdst(14)
    dd 0xbf883f9f    ; 028e0: s_wait_alu depctr_va_vdst(3)
    dd 0xbf882f9f    ; 028e4: s_wait_alu depctr_va_vdst(2)
    dd 0xbf881f9f    ; 028e8: s_wait_alu depctr_va_vdst(1)
    dd 0xbf880f9f    ; 028ec: s_wait_alu depctr_va_vdst(0)
    dd 0x7e4002fa, 0xff016202    ; 028f0: v_mov_b32_dpp v32, v2 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0x7e4202fa, 0xff016212    ; 028f8: v_mov_b32_dpp v33, v18 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0x7e4402fa, 0xff016213    ; 02900: v_mov_b32_dpp v34, v19 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0x7e4602fa, 0xff01621a    ; 02908: v_mov_b32_dpp v35, v26 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0x7e4802fa, 0xff01621b    ; 02910: v_mov_b32_dpp v36, v27 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0x7e4a02fa, 0xff01620e    ; 02918: v_mov_b32_dpp v37, v14 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0x7c22411f    ; 02920: v_cmp_lt_f32_e32 vcc_lo, v31, v32
    dd 0xd4110000, 0x02024134    ; 02924: v_cmp_lt_f32_e64 s0, v52, v32
    dd 0xd4110005, 0x02024131    ; 0292c: v_cmp_lt_f32_e64 s5, v49, v32
    dd 0xd4110006, 0x02024130    ; 02934: v_cmp_lt_f32_e64 s6, v48, v32
    dd 0xd4110007, 0x02024119    ; 0293c: v_cmp_lt_f32_e64 s7, v25, v32
    dd 0xd4110008, 0x0202411d    ; 02944: v_cmp_lt_f32_e64 s8, v29, v32
    dd 0xd4110009, 0x0202431f    ; 0294c: v_cmp_lt_f32_e64 s9, v31, v33
    dd 0xd411000a, 0x02024334    ; 02954: v_cmp_lt_f32_e64 s10, v52, v33
    dd 0xd411000b, 0x02024331    ; 0295c: v_cmp_lt_f32_e64 s11, v49, v33
    dd 0xd411000c, 0x02024330    ; 02964: v_cmp_lt_f32_e64 s12, v48, v33
    dd 0xd411000d, 0x02024319    ; 0296c: v_cmp_lt_f32_e64 s13, v25, v33
    dd 0xd411000e, 0x0202431d    ; 02974: v_cmp_lt_f32_e64 s14, v29, v33
    dd 0xd411000f, 0x0202451f    ; 0297c: v_cmp_lt_f32_e64 s15, v31, v34
    dd 0xd4110010, 0x02024534    ; 02984: v_cmp_lt_f32_e64 s16, v52, v34
    dd 0xd4110011, 0x02024531    ; 0298c: v_cmp_lt_f32_e64 s17, v49, v34
    dd 0xd4110012, 0x02024530    ; 02994: v_cmp_lt_f32_e64 s18, v48, v34
    dd 0xd4110013, 0x02024519    ; 0299c: v_cmp_lt_f32_e64 s19, v25, v34
    dd 0xd4110014, 0x0202451d    ; 029a4: v_cmp_lt_f32_e64 s20, v29, v34
    dd 0xd4110015, 0x0202471f    ; 029ac: v_cmp_lt_f32_e64 s21, v31, v35
    dd 0xd4110016, 0x02024734    ; 029b4: v_cmp_lt_f32_e64 s22, v52, v35
    dd 0xd4110017, 0x02024731    ; 029bc: v_cmp_lt_f32_e64 s23, v49, v35
    dd 0xd4110018, 0x02024730    ; 029c4: v_cmp_lt_f32_e64 s24, v48, v35
    dd 0xd4110019, 0x02024719    ; 029cc: v_cmp_lt_f32_e64 s25, v25, v35
    dd 0xd411001a, 0x0202471d    ; 029d4: v_cmp_lt_f32_e64 s26, v29, v35
    dd 0xd411001b, 0x0202491f    ; 029dc: v_cmp_lt_f32_e64 s27, v31, v36
    dd 0xd411001c, 0x02024934    ; 029e4: v_cmp_lt_f32_e64 s28, v52, v36
    dd 0xd411001d, 0x02024931    ; 029ec: v_cmp_lt_f32_e64 s29, v49, v36
    dd 0xd411001e, 0x02024930    ; 029f4: v_cmp_lt_f32_e64 s30, v48, v36
    dd 0xd411001f, 0x02024919    ; 029fc: v_cmp_lt_f32_e64 s31, v25, v36
    dd 0xd4110021, 0x0202491d    ; 02a04: v_cmp_lt_f32_e64 s33, v29, v36
    dd 0xd4110022, 0x02024b1f    ; 02a0c: v_cmp_lt_f32_e64 s34, v31, v37
    dd 0xd4110023, 0x02024b34    ; 02a14: v_cmp_lt_f32_e64 s35, v52, v37
    dd 0xd4110024, 0x02024b31    ; 02a1c: v_cmp_lt_f32_e64 s36, v49, v37
    dd 0xd4110025, 0x02024b30    ; 02a24: v_cmp_lt_f32_e64 s37, v48, v37
    dd 0xd4110026, 0x02024b19    ; 02a2c: v_cmp_lt_f32_e64 s38, v25, v37
    dd 0xd4110027, 0x02024b1d    ; 02a34: v_cmp_lt_f32_e64 s39, v29, v37
    dd 0xd5010020, 0x01a90280    ; 02a3c: v_cndmask_b32_e64 v32, 0, 1, vcc_lo
    dd 0xd5010021, 0x00010280    ; 02a44: v_cndmask_b32_e64 v33, 0, 1, s0
    dd 0xd5010022, 0x00150280    ; 02a4c: v_cndmask_b32_e64 v34, 0, 1, s5
    dd 0xd5010023, 0x00190280    ; 02a54: v_cndmask_b32_e64 v35, 0, 1, s6
    dd 0xd5010024, 0x001d0280    ; 02a5c: v_cndmask_b32_e64 v36, 0, 1, s7
    dd 0xd5010025, 0x00210280    ; 02a64: v_cndmask_b32_e64 v37, 0, 1, s8
    dd 0xd5010026, 0x003d0280    ; 02a6c: v_cndmask_b32_e64 v38, 0, 1, s15
    dd 0xd5010027, 0x00410280    ; 02a74: v_cndmask_b32_e64 v39, 0, 1, s16
    dd 0xd5010029, 0x00450280    ; 02a7c: v_cndmask_b32_e64 v41, 0, 1, s17
    dd 0xd501002b, 0x00490280    ; 02a84: v_cndmask_b32_e64 v43, 0, 1, s18
    dd 0xd501002c, 0x004d0280    ; 02a8c: v_cndmask_b32_e64 v44, 0, 1, s19
    dd 0xd501002d, 0x00510280    ; 02a94: v_cndmask_b32_e64 v45, 0, 1, s20
    dd 0xd501002e, 0x006d0280    ; 02a9c: v_cndmask_b32_e64 v46, 0, 1, s27
    dd 0xd5010032, 0x00710280    ; 02aa4: v_cndmask_b32_e64 v50, 0, 1, s28
    dd 0xd5010035, 0x00750280    ; 02aac: v_cndmask_b32_e64 v53, 0, 1, s29
    dd 0xd5010036, 0x00790280    ; 02ab4: v_cndmask_b32_e64 v54, 0, 1, s30
    dd 0xd5010037, 0x007d0280    ; 02abc: v_cndmask_b32_e64 v55, 0, 1, s31
    dd 0xd5010038, 0x00850280    ; 02ac4: v_cndmask_b32_e64 v56, 0, 1, s33
    dd 0xd5207c01, 0x00264101    ; 02acc: v_add_co_ci_u32_e64 v1, null, v1, v32, s9
    dd 0xd5207c09, 0x002a4309    ; 02ad4: v_add_co_ci_u32_e64 v9, null, v9, v33, s10
    dd 0xd5207c0d, 0x002e450d    ; 02adc: v_add_co_ci_u32_e64 v13, null, v13, v34, s11
    dd 0xd5207c11, 0x00324711    ; 02ae4: v_add_co_ci_u32_e64 v17, null, v17, v35, s12
    dd 0xd5207c15, 0x00364915    ; 02aec: v_add_co_ci_u32_e64 v21, null, v21, v36, s13
    dd 0xd5207c16, 0x003a4b16    ; 02af4: v_add_co_ci_u32_e64 v22, null, v22, v37, s14
    dd 0xd5207c01, 0x00564d01    ; 02afc: v_add_co_ci_u32_e64 v1, null, v1, v38, s21
    dd 0xd5207c09, 0x005a4f09    ; 02b04: v_add_co_ci_u32_e64 v9, null, v9, v39, s22
    dd 0xd5207c0d, 0x005e530d    ; 02b0c: v_add_co_ci_u32_e64 v13, null, v13, v41, s23
    dd 0xd5207c11, 0x00625711    ; 02b14: v_add_co_ci_u32_e64 v17, null, v17, v43, s24
    dd 0xd5207c15, 0x00665915    ; 02b1c: v_add_co_ci_u32_e64 v21, null, v21, v44, s25
    dd 0xd5207c16, 0x006a5b16    ; 02b24: v_add_co_ci_u32_e64 v22, null, v22, v45, s26
    dd 0xd5207c01, 0x008a5d01    ; 02b2c: v_add_co_ci_u32_e64 v1, null, v1, v46, s34
    dd 0xd5207c09, 0x008e6509    ; 02b34: v_add_co_ci_u32_e64 v9, null, v9, v50, s35
    dd 0xd5207c0d, 0x00926b0d    ; 02b3c: v_add_co_ci_u32_e64 v13, null, v13, v53, s36
    dd 0xd5207c11, 0x00966d11    ; 02b44: v_add_co_ci_u32_e64 v17, null, v17, v54, s37
    dd 0xd5207c15, 0x009a6f15    ; 02b4c: v_add_co_ci_u32_e64 v21, null, v21, v55, s38
    dd 0xd5207c16, 0x009e7116    ; 02b54: v_add_co_ci_u32_e64 v22, null, v22, v56, s39
    dd 0xbf885f9f    ; 02b5c: s_wait_alu depctr_va_vdst(5)
    dd 0xbf884f9f    ; 02b60: s_wait_alu depctr_va_vdst(4)
    dd 0xbf883f9f    ; 02b64: s_wait_alu depctr_va_vdst(3)
    dd 0xbf882f9f    ; 02b68: s_wait_alu depctr_va_vdst(2)
    dd 0xbf881f9f    ; 02b6c: s_wait_alu depctr_va_vdst(1)
    dd 0xbf880f9f    ; 02b70: s_wait_alu depctr_va_vdst(0)
    dd 0x7e4002fa, 0xff016302    ; 02b74: v_mov_b32_dpp v32, v2 row_xmask:3 row_mask:0xf bank_mask:0xf
    dd 0x7e4202fa, 0xff016312    ; 02b7c: v_mov_b32_dpp v33, v18 row_xmask:3 row_mask:0xf bank_mask:0xf
    dd 0x7e4402fa, 0xff016313    ; 02b84: v_mov_b32_dpp v34, v19 row_xmask:3 row_mask:0xf bank_mask:0xf
    dd 0x7e4602fa, 0xff01631a    ; 02b8c: v_mov_b32_dpp v35, v26 row_xmask:3 row_mask:0xf bank_mask:0xf
    dd 0x7e4802fa, 0xff01631b    ; 02b94: v_mov_b32_dpp v36, v27 row_xmask:3 row_mask:0xf bank_mask:0xf
    dd 0x7e4a02fa, 0xff01630e    ; 02b9c: v_mov_b32_dpp v37, v14 row_xmask:3 row_mask:0xf bank_mask:0xf
    dd 0x7c22411f    ; 02ba4: v_cmp_lt_f32_e32 vcc_lo, v31, v32
    dd 0xd4110000, 0x02024134    ; 02ba8: v_cmp_lt_f32_e64 s0, v52, v32
    dd 0xd4110005, 0x02024131    ; 02bb0: v_cmp_lt_f32_e64 s5, v49, v32
    dd 0xd4110006, 0x02024130    ; 02bb8: v_cmp_lt_f32_e64 s6, v48, v32
    dd 0xd4110007, 0x02024119    ; 02bc0: v_cmp_lt_f32_e64 s7, v25, v32
    dd 0xd4110008, 0x0202411d    ; 02bc8: v_cmp_lt_f32_e64 s8, v29, v32
    dd 0xd4110009, 0x0202431f    ; 02bd0: v_cmp_lt_f32_e64 s9, v31, v33
    dd 0xd411000a, 0x02024334    ; 02bd8: v_cmp_lt_f32_e64 s10, v52, v33
    dd 0xd411000b, 0x02024331    ; 02be0: v_cmp_lt_f32_e64 s11, v49, v33
    dd 0xd411000c, 0x02024330    ; 02be8: v_cmp_lt_f32_e64 s12, v48, v33
    dd 0xd411000d, 0x02024319    ; 02bf0: v_cmp_lt_f32_e64 s13, v25, v33
    dd 0xd411000e, 0x0202431d    ; 02bf8: v_cmp_lt_f32_e64 s14, v29, v33
    dd 0xd411000f, 0x0202451f    ; 02c00: v_cmp_lt_f32_e64 s15, v31, v34
    dd 0xd4110010, 0x02024534    ; 02c08: v_cmp_lt_f32_e64 s16, v52, v34
    dd 0xd4110011, 0x02024531    ; 02c10: v_cmp_lt_f32_e64 s17, v49, v34
    dd 0xd4110012, 0x02024530    ; 02c18: v_cmp_lt_f32_e64 s18, v48, v34
    dd 0xd4110013, 0x02024519    ; 02c20: v_cmp_lt_f32_e64 s19, v25, v34
    dd 0xd4110014, 0x0202451d    ; 02c28: v_cmp_lt_f32_e64 s20, v29, v34
    dd 0xd4110015, 0x0202471f    ; 02c30: v_cmp_lt_f32_e64 s21, v31, v35
    dd 0xd4110016, 0x02024734    ; 02c38: v_cmp_lt_f32_e64 s22, v52, v35
    dd 0xd4110017, 0x02024731    ; 02c40: v_cmp_lt_f32_e64 s23, v49, v35
    dd 0xd4110018, 0x02024730    ; 02c48: v_cmp_lt_f32_e64 s24, v48, v35
    dd 0xd4110019, 0x02024719    ; 02c50: v_cmp_lt_f32_e64 s25, v25, v35
    dd 0xd411001a, 0x0202471d    ; 02c58: v_cmp_lt_f32_e64 s26, v29, v35
    dd 0xd411001b, 0x0202491f    ; 02c60: v_cmp_lt_f32_e64 s27, v31, v36
    dd 0xd411001c, 0x02024934    ; 02c68: v_cmp_lt_f32_e64 s28, v52, v36
    dd 0xd411001d, 0x02024931    ; 02c70: v_cmp_lt_f32_e64 s29, v49, v36
    dd 0xd411001e, 0x02024930    ; 02c78: v_cmp_lt_f32_e64 s30, v48, v36
    dd 0xd411001f, 0x02024919    ; 02c80: v_cmp_lt_f32_e64 s31, v25, v36
    dd 0xd4110021, 0x0202491d    ; 02c88: v_cmp_lt_f32_e64 s33, v29, v36
    dd 0xd4110022, 0x02024b1f    ; 02c90: v_cmp_lt_f32_e64 s34, v31, v37
    dd 0xd4110023, 0x02024b34    ; 02c98: v_cmp_lt_f32_e64 s35, v52, v37
    dd 0xd4110024, 0x02024b31    ; 02ca0: v_cmp_lt_f32_e64 s36, v49, v37
    dd 0xd4110025, 0x02024b30    ; 02ca8: v_cmp_lt_f32_e64 s37, v48, v37
    dd 0xd4110026, 0x02024b19    ; 02cb0: v_cmp_lt_f32_e64 s38, v25, v37
    dd 0xd4110027, 0x02024b1d    ; 02cb8: v_cmp_lt_f32_e64 s39, v29, v37
    dd 0xd5010019, 0x01a90280    ; 02cc0: v_cndmask_b32_e64 v25, 0, 1, vcc_lo
    dd 0xd501001d, 0x00010280    ; 02cc8: v_cndmask_b32_e64 v29, 0, 1, s0
    dd 0xd501001f, 0x00150280    ; 02cd0: v_cndmask_b32_e64 v31, 0, 1, s5
    dd 0xd5010020, 0x00190280    ; 02cd8: v_cndmask_b32_e64 v32, 0, 1, s6
    dd 0xd5010021, 0x001d0280    ; 02ce0: v_cndmask_b32_e64 v33, 0, 1, s7
    dd 0xd5010022, 0x00210280    ; 02ce8: v_cndmask_b32_e64 v34, 0, 1, s8
    dd 0xd5010023, 0x003d0280    ; 02cf0: v_cndmask_b32_e64 v35, 0, 1, s15
    dd 0xd5010024, 0x00410280    ; 02cf8: v_cndmask_b32_e64 v36, 0, 1, s16
    dd 0xd5010025, 0x00450280    ; 02d00: v_cndmask_b32_e64 v37, 0, 1, s17
    dd 0xd5010026, 0x00490280    ; 02d08: v_cndmask_b32_e64 v38, 0, 1, s18
    dd 0xd5010027, 0x004d0280    ; 02d10: v_cndmask_b32_e64 v39, 0, 1, s19
    dd 0xd5010029, 0x00510280    ; 02d18: v_cndmask_b32_e64 v41, 0, 1, s20
    dd 0xd501002b, 0x006d0280    ; 02d20: v_cndmask_b32_e64 v43, 0, 1, s27
    dd 0xd501002c, 0x00710280    ; 02d28: v_cndmask_b32_e64 v44, 0, 1, s28
    dd 0xd501002d, 0x00750280    ; 02d30: v_cndmask_b32_e64 v45, 0, 1, s29
    dd 0xd501002e, 0x00790280    ; 02d38: v_cndmask_b32_e64 v46, 0, 1, s30
    dd 0xd5010030, 0x007d0280    ; 02d40: v_cndmask_b32_e64 v48, 0, 1, s31
    dd 0xd5010031, 0x00850280    ; 02d48: v_cndmask_b32_e64 v49, 0, 1, s33
    dd 0xd5207c01, 0x00263301    ; 02d50: v_add_co_ci_u32_e64 v1, null, v1, v25, s9
    dd 0xd5207c09, 0x002a3b09    ; 02d58: v_add_co_ci_u32_e64 v9, null, v9, v29, s10
    dd 0xd5207c0d, 0x002e3f0d    ; 02d60: v_add_co_ci_u32_e64 v13, null, v13, v31, s11
    dd 0xd5207c11, 0x00324111    ; 02d68: v_add_co_ci_u32_e64 v17, null, v17, v32, s12
    dd 0xd5207c15, 0x00364315    ; 02d70: v_add_co_ci_u32_e64 v21, null, v21, v33, s13
    dd 0xd5207c16, 0x003a4516    ; 02d78: v_add_co_ci_u32_e64 v22, null, v22, v34, s14
    dd 0xd5207c01, 0x00564701    ; 02d80: v_add_co_ci_u32_e64 v1, null, v1, v35, s21
    dd 0xd5207c09, 0x005a4909    ; 02d88: v_add_co_ci_u32_e64 v9, null, v9, v36, s22
    dd 0xd5207c0d, 0x005e4b0d    ; 02d90: v_add_co_ci_u32_e64 v13, null, v13, v37, s23
    dd 0xd5207c11, 0x00624d11    ; 02d98: v_add_co_ci_u32_e64 v17, null, v17, v38, s24
    dd 0xd5207c15, 0x00664f15    ; 02da0: v_add_co_ci_u32_e64 v21, null, v21, v39, s25
    dd 0xd5207c16, 0x006a5316    ; 02da8: v_add_co_ci_u32_e64 v22, null, v22, v41, s26
    dd 0xd5207c01, 0x008a5701    ; 02db0: v_add_co_ci_u32_e64 v1, null, v1, v43, s34
    dd 0xd5207c09, 0x008e5909    ; 02db8: v_add_co_ci_u32_e64 v9, null, v9, v44, s35
    dd 0xd5207c0d, 0x00925b0d    ; 02dc0: v_add_co_ci_u32_e64 v13, null, v13, v45, s36
    dd 0xd5207c11, 0x00965d11    ; 02dc8: v_add_co_ci_u32_e64 v17, null, v17, v46, s37
    dd 0xd5207c15, 0x009a6115    ; 02dd0: v_add_co_ci_u32_e64 v21, null, v21, v48, s38
    dd 0xd5207c16, 0x009e6316    ; 02dd8: v_add_co_ci_u32_e64 v22, null, v22, v49, s39
    dd 0xbf885f9f    ; 02de0: s_wait_alu depctr_va_vdst(5)
    dd 0xbf884f9f    ; 02de4: s_wait_alu depctr_va_vdst(4)
    dd 0xbf883f9f    ; 02de8: s_wait_alu depctr_va_vdst(3)
    dd 0xbf882f9f    ; 02dec: s_wait_alu depctr_va_vdst(2)
    dd 0xbf881f9f    ; 02df0: s_wait_alu depctr_va_vdst(1)
    dd 0xbf880f9f    ; 02df4: s_wait_alu depctr_va_vdst(0)
    dd 0x7e3202fa, 0xff016402    ; 02df8: v_mov_b32_dpp v25, v2 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0x7e3a02fa, 0xff016412    ; 02e00: v_mov_b32_dpp v29, v18 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0x7e3e02fa, 0xff016413    ; 02e08: v_mov_b32_dpp v31, v19 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0x7e4002fa, 0xff01641a    ; 02e10: v_mov_b32_dpp v32, v26 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0x7e4202fa, 0xff01641b    ; 02e18: v_mov_b32_dpp v33, v27 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0x7e4402fa, 0xff01640e    ; 02e20: v_mov_b32_dpp v34, v14 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0x7c22331e    ; 02e28: v_cmp_lt_f32_e32 vcc_lo, v30, v25
    dd 0xd4110000, 0x02023333    ; 02e2c: v_cmp_lt_f32_e64 s0, v51, v25
    dd 0xd4110005, 0x0202332a    ; 02e34: v_cmp_lt_f32_e64 s5, v42, v25
    dd 0xd4110006, 0x0202332f    ; 02e3c: v_cmp_lt_f32_e64 s6, v47, v25
    dd 0xd4110007, 0x02023328    ; 02e44: v_cmp_lt_f32_e64 s7, v40, v25
    dd 0xd4110008, 0x02023317    ; 02e4c: v_cmp_lt_f32_e64 s8, v23, v25
    dd 0xd4110009, 0x02023b1e    ; 02e54: v_cmp_lt_f32_e64 s9, v30, v29
    dd 0xd411000a, 0x02023b33    ; 02e5c: v_cmp_lt_f32_e64 s10, v51, v29
    dd 0xd411000b, 0x02023b2a    ; 02e64: v_cmp_lt_f32_e64 s11, v42, v29
    dd 0xd411000c, 0x02023b2f    ; 02e6c: v_cmp_lt_f32_e64 s12, v47, v29
    dd 0xd411000d, 0x02023b28    ; 02e74: v_cmp_lt_f32_e64 s13, v40, v29
    dd 0xd411000e, 0x02023b17    ; 02e7c: v_cmp_lt_f32_e64 s14, v23, v29
    dd 0xd411000f, 0x02023f1e    ; 02e84: v_cmp_lt_f32_e64 s15, v30, v31
    dd 0xd4110010, 0x02023f33    ; 02e8c: v_cmp_lt_f32_e64 s16, v51, v31
    dd 0xd4110011, 0x02023f2a    ; 02e94: v_cmp_lt_f32_e64 s17, v42, v31
    dd 0xd4110012, 0x02023f2f    ; 02e9c: v_cmp_lt_f32_e64 s18, v47, v31
    dd 0xd4110013, 0x02023f28    ; 02ea4: v_cmp_lt_f32_e64 s19, v40, v31
    dd 0xd4110014, 0x02023f17    ; 02eac: v_cmp_lt_f32_e64 s20, v23, v31
    dd 0xd4110015, 0x0202411e    ; 02eb4: v_cmp_lt_f32_e64 s21, v30, v32
    dd 0xd4110016, 0x02024133    ; 02ebc: v_cmp_lt_f32_e64 s22, v51, v32
    dd 0xd4110017, 0x0202412a    ; 02ec4: v_cmp_lt_f32_e64 s23, v42, v32
    dd 0xd4110018, 0x0202412f    ; 02ecc: v_cmp_lt_f32_e64 s24, v47, v32
    dd 0xd4110019, 0x02024128    ; 02ed4: v_cmp_lt_f32_e64 s25, v40, v32
    dd 0xd411001a, 0x02024117    ; 02edc: v_cmp_lt_f32_e64 s26, v23, v32
    dd 0xd411001b, 0x0202431e    ; 02ee4: v_cmp_lt_f32_e64 s27, v30, v33
    dd 0xd411001c, 0x02024333    ; 02eec: v_cmp_lt_f32_e64 s28, v51, v33
    dd 0xd411001d, 0x0202432a    ; 02ef4: v_cmp_lt_f32_e64 s29, v42, v33
    dd 0xd411001e, 0x0202432f    ; 02efc: v_cmp_lt_f32_e64 s30, v47, v33
    dd 0xd411001f, 0x02024328    ; 02f04: v_cmp_lt_f32_e64 s31, v40, v33
    dd 0xd4110021, 0x02024317    ; 02f0c: v_cmp_lt_f32_e64 s33, v23, v33
    dd 0xd4110022, 0x0202451e    ; 02f14: v_cmp_lt_f32_e64 s34, v30, v34
    dd 0xd4110023, 0x02024533    ; 02f1c: v_cmp_lt_f32_e64 s35, v51, v34
    dd 0xd4110024, 0x0202452a    ; 02f24: v_cmp_lt_f32_e64 s36, v42, v34
    dd 0xd4110025, 0x0202452f    ; 02f2c: v_cmp_lt_f32_e64 s37, v47, v34
    dd 0xd4110026, 0x02024528    ; 02f34: v_cmp_lt_f32_e64 s38, v40, v34
    dd 0xd4110027, 0x02024517    ; 02f3c: v_cmp_lt_f32_e64 s39, v23, v34
    dd 0xd5010019, 0x01a90280    ; 02f44: v_cndmask_b32_e64 v25, 0, 1, vcc_lo
    dd 0xd501001d, 0x00010280    ; 02f4c: v_cndmask_b32_e64 v29, 0, 1, s0
    dd 0xd501001f, 0x00150280    ; 02f54: v_cndmask_b32_e64 v31, 0, 1, s5
    dd 0xd5010020, 0x00190280    ; 02f5c: v_cndmask_b32_e64 v32, 0, 1, s6
    dd 0xd5010021, 0x001d0280    ; 02f64: v_cndmask_b32_e64 v33, 0, 1, s7
    dd 0xd5010022, 0x00210280    ; 02f6c: v_cndmask_b32_e64 v34, 0, 1, s8
    dd 0xd5010023, 0x003d0280    ; 02f74: v_cndmask_b32_e64 v35, 0, 1, s15
    dd 0xd5010024, 0x00410280    ; 02f7c: v_cndmask_b32_e64 v36, 0, 1, s16
    dd 0xd5010025, 0x00450280    ; 02f84: v_cndmask_b32_e64 v37, 0, 1, s17
    dd 0xd5010026, 0x00490280    ; 02f8c: v_cndmask_b32_e64 v38, 0, 1, s18
    dd 0xd5010027, 0x004d0280    ; 02f94: v_cndmask_b32_e64 v39, 0, 1, s19
    dd 0xd5010029, 0x00510280    ; 02f9c: v_cndmask_b32_e64 v41, 0, 1, s20
    dd 0xd501002b, 0x006d0280    ; 02fa4: v_cndmask_b32_e64 v43, 0, 1, s27
    dd 0xd501002c, 0x00710280    ; 02fac: v_cndmask_b32_e64 v44, 0, 1, s28
    dd 0xd501002d, 0x00750280    ; 02fb4: v_cndmask_b32_e64 v45, 0, 1, s29
    dd 0xd501002e, 0x00790280    ; 02fbc: v_cndmask_b32_e64 v46, 0, 1, s30
    dd 0xd5010030, 0x007d0280    ; 02fc4: v_cndmask_b32_e64 v48, 0, 1, s31
    dd 0xd5010031, 0x00850280    ; 02fcc: v_cndmask_b32_e64 v49, 0, 1, s33
    dd 0xd5207c01, 0x00263301    ; 02fd4: v_add_co_ci_u32_e64 v1, null, v1, v25, s9
    dd 0xd5207c09, 0x002a3b09    ; 02fdc: v_add_co_ci_u32_e64 v9, null, v9, v29, s10
    dd 0xd5207c0d, 0x002e3f0d    ; 02fe4: v_add_co_ci_u32_e64 v13, null, v13, v31, s11
    dd 0xd5207c11, 0x00324111    ; 02fec: v_add_co_ci_u32_e64 v17, null, v17, v32, s12
    dd 0xd5207c15, 0x00364315    ; 02ff4: v_add_co_ci_u32_e64 v21, null, v21, v33, s13
    dd 0xd5207c16, 0x003a4516    ; 02ffc: v_add_co_ci_u32_e64 v22, null, v22, v34, s14
    dd 0xd5207c01, 0x00564701    ; 03004: v_add_co_ci_u32_e64 v1, null, v1, v35, s21
    dd 0xd5207c09, 0x005a4909    ; 0300c: v_add_co_ci_u32_e64 v9, null, v9, v36, s22
    dd 0xd5207c0d, 0x005e4b0d    ; 03014: v_add_co_ci_u32_e64 v13, null, v13, v37, s23
    dd 0xd5207c11, 0x00624d11    ; 0301c: v_add_co_ci_u32_e64 v17, null, v17, v38, s24
    dd 0xd5207c15, 0x00664f15    ; 03024: v_add_co_ci_u32_e64 v21, null, v21, v39, s25
    dd 0xd5207c16, 0x006a5316    ; 0302c: v_add_co_ci_u32_e64 v22, null, v22, v41, s26
    dd 0xd5207c01, 0x008a5701    ; 03034: v_add_co_ci_u32_e64 v1, null, v1, v43, s34
    dd 0xd5207c09, 0x008e5909    ; 0303c: v_add_co_ci_u32_e64 v9, null, v9, v44, s35
    dd 0xd5207c0d, 0x00925b0d    ; 03044: v_add_co_ci_u32_e64 v13, null, v13, v45, s36
    dd 0xd5207c11, 0x00965d11    ; 0304c: v_add_co_ci_u32_e64 v17, null, v17, v46, s37
    dd 0xd5207c15, 0x009a6115    ; 03054: v_add_co_ci_u32_e64 v21, null, v21, v48, s38
    dd 0xd5207c16, 0x009e6316    ; 0305c: v_add_co_ci_u32_e64 v22, null, v22, v49, s39
    dd 0xbf885f9f    ; 03064: s_wait_alu depctr_va_vdst(5)
    dd 0xbf884f9f    ; 03068: s_wait_alu depctr_va_vdst(4)
    dd 0xbf883f9f    ; 0306c: s_wait_alu depctr_va_vdst(3)
    dd 0xbf882f9f    ; 03070: s_wait_alu depctr_va_vdst(2)
    dd 0xbf881f9f    ; 03074: s_wait_alu depctr_va_vdst(1)
    dd 0xbf880f9f    ; 03078: s_wait_alu depctr_va_vdst(0)
    dd 0x7e3202fa, 0xff016502    ; 0307c: v_mov_b32_dpp v25, v2 row_xmask:5 row_mask:0xf bank_mask:0xf
    dd 0x7e3a02fa, 0xff016512    ; 03084: v_mov_b32_dpp v29, v18 row_xmask:5 row_mask:0xf bank_mask:0xf
    dd 0x7e3e02fa, 0xff016513    ; 0308c: v_mov_b32_dpp v31, v19 row_xmask:5 row_mask:0xf bank_mask:0xf
    dd 0x7e4002fa, 0xff01651a    ; 03094: v_mov_b32_dpp v32, v26 row_xmask:5 row_mask:0xf bank_mask:0xf
    dd 0x7e4202fa, 0xff01651b    ; 0309c: v_mov_b32_dpp v33, v27 row_xmask:5 row_mask:0xf bank_mask:0xf
    dd 0x7e4402fa, 0xff01650e    ; 030a4: v_mov_b32_dpp v34, v14 row_xmask:5 row_mask:0xf bank_mask:0xf
    dd 0x7c22331e    ; 030ac: v_cmp_lt_f32_e32 vcc_lo, v30, v25
    dd 0xd4110000, 0x02023333    ; 030b0: v_cmp_lt_f32_e64 s0, v51, v25
    dd 0xd4110005, 0x0202332a    ; 030b8: v_cmp_lt_f32_e64 s5, v42, v25
    dd 0xd4110006, 0x0202332f    ; 030c0: v_cmp_lt_f32_e64 s6, v47, v25
    dd 0xd4110007, 0x02023328    ; 030c8: v_cmp_lt_f32_e64 s7, v40, v25
    dd 0xd4110008, 0x02023317    ; 030d0: v_cmp_lt_f32_e64 s8, v23, v25
    dd 0xd4110009, 0x02023b1e    ; 030d8: v_cmp_lt_f32_e64 s9, v30, v29
    dd 0xd411000a, 0x02023b33    ; 030e0: v_cmp_lt_f32_e64 s10, v51, v29
    dd 0xd411000b, 0x02023b2a    ; 030e8: v_cmp_lt_f32_e64 s11, v42, v29
    dd 0xd411000c, 0x02023b2f    ; 030f0: v_cmp_lt_f32_e64 s12, v47, v29
    dd 0xd411000d, 0x02023b28    ; 030f8: v_cmp_lt_f32_e64 s13, v40, v29
    dd 0xd411000e, 0x02023b17    ; 03100: v_cmp_lt_f32_e64 s14, v23, v29
    dd 0xd411000f, 0x02023f1e    ; 03108: v_cmp_lt_f32_e64 s15, v30, v31
    dd 0xd4110010, 0x02023f33    ; 03110: v_cmp_lt_f32_e64 s16, v51, v31
    dd 0xd4110011, 0x02023f2a    ; 03118: v_cmp_lt_f32_e64 s17, v42, v31
    dd 0xd4110012, 0x02023f2f    ; 03120: v_cmp_lt_f32_e64 s18, v47, v31
    dd 0xd4110013, 0x02023f28    ; 03128: v_cmp_lt_f32_e64 s19, v40, v31
    dd 0xd4110014, 0x02023f17    ; 03130: v_cmp_lt_f32_e64 s20, v23, v31
    dd 0xd4110015, 0x0202411e    ; 03138: v_cmp_lt_f32_e64 s21, v30, v32
    dd 0xd4110016, 0x02024133    ; 03140: v_cmp_lt_f32_e64 s22, v51, v32
    dd 0xd4110017, 0x0202412a    ; 03148: v_cmp_lt_f32_e64 s23, v42, v32
    dd 0xd4110018, 0x0202412f    ; 03150: v_cmp_lt_f32_e64 s24, v47, v32
    dd 0xd4110019, 0x02024128    ; 03158: v_cmp_lt_f32_e64 s25, v40, v32
    dd 0xd411001a, 0x02024117    ; 03160: v_cmp_lt_f32_e64 s26, v23, v32
    dd 0xd411001b, 0x0202431e    ; 03168: v_cmp_lt_f32_e64 s27, v30, v33
    dd 0xd411001c, 0x02024333    ; 03170: v_cmp_lt_f32_e64 s28, v51, v33
    dd 0xd411001d, 0x0202432a    ; 03178: v_cmp_lt_f32_e64 s29, v42, v33
    dd 0xd411001e, 0x0202432f    ; 03180: v_cmp_lt_f32_e64 s30, v47, v33
    dd 0xd411001f, 0x02024328    ; 03188: v_cmp_lt_f32_e64 s31, v40, v33
    dd 0xd4110021, 0x02024317    ; 03190: v_cmp_lt_f32_e64 s33, v23, v33
    dd 0xd4110022, 0x0202451e    ; 03198: v_cmp_lt_f32_e64 s34, v30, v34
    dd 0xd4110023, 0x02024533    ; 031a0: v_cmp_lt_f32_e64 s35, v51, v34
    dd 0xd4110024, 0x0202452a    ; 031a8: v_cmp_lt_f32_e64 s36, v42, v34
    dd 0xd4110025, 0x0202452f    ; 031b0: v_cmp_lt_f32_e64 s37, v47, v34
    dd 0xd4110026, 0x02024528    ; 031b8: v_cmp_lt_f32_e64 s38, v40, v34
    dd 0xd4110027, 0x02024517    ; 031c0: v_cmp_lt_f32_e64 s39, v23, v34
    dd 0xd5010019, 0x01a90280    ; 031c8: v_cndmask_b32_e64 v25, 0, 1, vcc_lo
    dd 0xd501001d, 0x00010280    ; 031d0: v_cndmask_b32_e64 v29, 0, 1, s0
    dd 0xd501001f, 0x00150280    ; 031d8: v_cndmask_b32_e64 v31, 0, 1, s5
    dd 0xd5010020, 0x00190280    ; 031e0: v_cndmask_b32_e64 v32, 0, 1, s6
    dd 0xd5010021, 0x001d0280    ; 031e8: v_cndmask_b32_e64 v33, 0, 1, s7
    dd 0xd5010022, 0x00210280    ; 031f0: v_cndmask_b32_e64 v34, 0, 1, s8
    dd 0xd5010023, 0x003d0280    ; 031f8: v_cndmask_b32_e64 v35, 0, 1, s15
    dd 0xd5010024, 0x00410280    ; 03200: v_cndmask_b32_e64 v36, 0, 1, s16
    dd 0xd5010025, 0x00450280    ; 03208: v_cndmask_b32_e64 v37, 0, 1, s17
    dd 0xd5010026, 0x00490280    ; 03210: v_cndmask_b32_e64 v38, 0, 1, s18
    dd 0xd5010027, 0x004d0280    ; 03218: v_cndmask_b32_e64 v39, 0, 1, s19
    dd 0xd5010029, 0x00510280    ; 03220: v_cndmask_b32_e64 v41, 0, 1, s20
    dd 0xd501002b, 0x006d0280    ; 03228: v_cndmask_b32_e64 v43, 0, 1, s27
    dd 0xd501002c, 0x00710280    ; 03230: v_cndmask_b32_e64 v44, 0, 1, s28
    dd 0xd501002d, 0x00750280    ; 03238: v_cndmask_b32_e64 v45, 0, 1, s29
    dd 0xd501002e, 0x00790280    ; 03240: v_cndmask_b32_e64 v46, 0, 1, s30
    dd 0xd5010030, 0x007d0280    ; 03248: v_cndmask_b32_e64 v48, 0, 1, s31
    dd 0xd5010031, 0x00850280    ; 03250: v_cndmask_b32_e64 v49, 0, 1, s33
    dd 0xd5207c01, 0x00263301    ; 03258: v_add_co_ci_u32_e64 v1, null, v1, v25, s9
    dd 0xd5207c09, 0x002a3b09    ; 03260: v_add_co_ci_u32_e64 v9, null, v9, v29, s10
    dd 0xd5207c0d, 0x002e3f0d    ; 03268: v_add_co_ci_u32_e64 v13, null, v13, v31, s11
    dd 0xd5207c11, 0x00324111    ; 03270: v_add_co_ci_u32_e64 v17, null, v17, v32, s12
    dd 0xd5207c15, 0x00364315    ; 03278: v_add_co_ci_u32_e64 v21, null, v21, v33, s13
    dd 0xd5207c16, 0x003a4516    ; 03280: v_add_co_ci_u32_e64 v22, null, v22, v34, s14
    dd 0xd5207c01, 0x00564701    ; 03288: v_add_co_ci_u32_e64 v1, null, v1, v35, s21
    dd 0xd5207c09, 0x005a4909    ; 03290: v_add_co_ci_u32_e64 v9, null, v9, v36, s22
    dd 0xd5207c0d, 0x005e4b0d    ; 03298: v_add_co_ci_u32_e64 v13, null, v13, v37, s23
    dd 0xd5207c11, 0x00624d11    ; 032a0: v_add_co_ci_u32_e64 v17, null, v17, v38, s24
    dd 0xd5207c15, 0x00664f15    ; 032a8: v_add_co_ci_u32_e64 v21, null, v21, v39, s25
    dd 0xd5207c16, 0x006a5316    ; 032b0: v_add_co_ci_u32_e64 v22, null, v22, v41, s26
    dd 0xd5207c01, 0x008a5701    ; 032b8: v_add_co_ci_u32_e64 v1, null, v1, v43, s34
    dd 0xd5207c09, 0x008e5909    ; 032c0: v_add_co_ci_u32_e64 v9, null, v9, v44, s35
    dd 0xd5207c0d, 0x00925b0d    ; 032c8: v_add_co_ci_u32_e64 v13, null, v13, v45, s36
    dd 0xd5207c11, 0x00965d11    ; 032d0: v_add_co_ci_u32_e64 v17, null, v17, v46, s37
    dd 0xd5207c15, 0x009a6115    ; 032d8: v_add_co_ci_u32_e64 v21, null, v21, v48, s38
    dd 0xd5207c16, 0x009e6316    ; 032e0: v_add_co_ci_u32_e64 v22, null, v22, v49, s39
    dd 0xbf885f9f    ; 032e8: s_wait_alu depctr_va_vdst(5)
    dd 0xbf884f9f    ; 032ec: s_wait_alu depctr_va_vdst(4)
    dd 0xbf883f9f    ; 032f0: s_wait_alu depctr_va_vdst(3)
    dd 0xbf882f9f    ; 032f4: s_wait_alu depctr_va_vdst(2)
    dd 0xbf881f9f    ; 032f8: s_wait_alu depctr_va_vdst(1)
    dd 0xbf880f9f    ; 032fc: s_wait_alu depctr_va_vdst(0)
    dd 0x7e3202fa, 0xff016602    ; 03300: v_mov_b32_dpp v25, v2 row_xmask:6 row_mask:0xf bank_mask:0xf
    dd 0x7e3a02fa, 0xff016612    ; 03308: v_mov_b32_dpp v29, v18 row_xmask:6 row_mask:0xf bank_mask:0xf
    dd 0x7e3e02fa, 0xff016613    ; 03310: v_mov_b32_dpp v31, v19 row_xmask:6 row_mask:0xf bank_mask:0xf
    dd 0x7e4002fa, 0xff01661a    ; 03318: v_mov_b32_dpp v32, v26 row_xmask:6 row_mask:0xf bank_mask:0xf
    dd 0x7e4202fa, 0xff01661b    ; 03320: v_mov_b32_dpp v33, v27 row_xmask:6 row_mask:0xf bank_mask:0xf
    dd 0x7e4402fa, 0xff01660e    ; 03328: v_mov_b32_dpp v34, v14 row_xmask:6 row_mask:0xf bank_mask:0xf
    dd 0x7c22331e    ; 03330: v_cmp_lt_f32_e32 vcc_lo, v30, v25
    dd 0xd4110000, 0x02023333    ; 03334: v_cmp_lt_f32_e64 s0, v51, v25
    dd 0xd4110005, 0x0202332a    ; 0333c: v_cmp_lt_f32_e64 s5, v42, v25
    dd 0xd4110006, 0x0202332f    ; 03344: v_cmp_lt_f32_e64 s6, v47, v25
    dd 0xd4110007, 0x02023328    ; 0334c: v_cmp_lt_f32_e64 s7, v40, v25
    dd 0xd4110008, 0x02023317    ; 03354: v_cmp_lt_f32_e64 s8, v23, v25
    dd 0xd4110009, 0x02023b1e    ; 0335c: v_cmp_lt_f32_e64 s9, v30, v29
    dd 0xd411000a, 0x02023b33    ; 03364: v_cmp_lt_f32_e64 s10, v51, v29
    dd 0xd411000b, 0x02023b2a    ; 0336c: v_cmp_lt_f32_e64 s11, v42, v29
    dd 0xd411000c, 0x02023b2f    ; 03374: v_cmp_lt_f32_e64 s12, v47, v29
    dd 0xd411000d, 0x02023b28    ; 0337c: v_cmp_lt_f32_e64 s13, v40, v29
    dd 0xd411000e, 0x02023b17    ; 03384: v_cmp_lt_f32_e64 s14, v23, v29
    dd 0xd411000f, 0x02023f1e    ; 0338c: v_cmp_lt_f32_e64 s15, v30, v31
    dd 0xd4110010, 0x02023f33    ; 03394: v_cmp_lt_f32_e64 s16, v51, v31
    dd 0xd4110011, 0x02023f2a    ; 0339c: v_cmp_lt_f32_e64 s17, v42, v31
    dd 0xd4110012, 0x02023f2f    ; 033a4: v_cmp_lt_f32_e64 s18, v47, v31
    dd 0xd4110013, 0x02023f28    ; 033ac: v_cmp_lt_f32_e64 s19, v40, v31
    dd 0xd4110014, 0x02023f17    ; 033b4: v_cmp_lt_f32_e64 s20, v23, v31
    dd 0xd4110015, 0x0202411e    ; 033bc: v_cmp_lt_f32_e64 s21, v30, v32
    dd 0xd4110016, 0x02024133    ; 033c4: v_cmp_lt_f32_e64 s22, v51, v32
    dd 0xd4110017, 0x0202412a    ; 033cc: v_cmp_lt_f32_e64 s23, v42, v32
    dd 0xd4110018, 0x0202412f    ; 033d4: v_cmp_lt_f32_e64 s24, v47, v32
    dd 0xd4110019, 0x02024128    ; 033dc: v_cmp_lt_f32_e64 s25, v40, v32
    dd 0xd411001a, 0x02024117    ; 033e4: v_cmp_lt_f32_e64 s26, v23, v32
    dd 0xd411001b, 0x0202431e    ; 033ec: v_cmp_lt_f32_e64 s27, v30, v33
    dd 0xd411001c, 0x02024333    ; 033f4: v_cmp_lt_f32_e64 s28, v51, v33
    dd 0xd411001d, 0x0202432a    ; 033fc: v_cmp_lt_f32_e64 s29, v42, v33
    dd 0xd411001e, 0x0202432f    ; 03404: v_cmp_lt_f32_e64 s30, v47, v33
    dd 0xd411001f, 0x02024328    ; 0340c: v_cmp_lt_f32_e64 s31, v40, v33
    dd 0xd4110021, 0x02024317    ; 03414: v_cmp_lt_f32_e64 s33, v23, v33
    dd 0xd4110022, 0x0202451e    ; 0341c: v_cmp_lt_f32_e64 s34, v30, v34
    dd 0xd4110023, 0x02024533    ; 03424: v_cmp_lt_f32_e64 s35, v51, v34
    dd 0xd4110024, 0x0202452a    ; 0342c: v_cmp_lt_f32_e64 s36, v42, v34
    dd 0xd4110025, 0x0202452f    ; 03434: v_cmp_lt_f32_e64 s37, v47, v34
    dd 0xd4110026, 0x02024528    ; 0343c: v_cmp_lt_f32_e64 s38, v40, v34
    dd 0xd4110027, 0x02024517    ; 03444: v_cmp_lt_f32_e64 s39, v23, v34
    dd 0xd5010019, 0x01a90280    ; 0344c: v_cndmask_b32_e64 v25, 0, 1, vcc_lo
    dd 0xd501001d, 0x00010280    ; 03454: v_cndmask_b32_e64 v29, 0, 1, s0
    dd 0xd501001f, 0x00150280    ; 0345c: v_cndmask_b32_e64 v31, 0, 1, s5
    dd 0xd5010020, 0x00190280    ; 03464: v_cndmask_b32_e64 v32, 0, 1, s6
    dd 0xd5010021, 0x001d0280    ; 0346c: v_cndmask_b32_e64 v33, 0, 1, s7
    dd 0xd5010022, 0x00210280    ; 03474: v_cndmask_b32_e64 v34, 0, 1, s8
    dd 0xd5010023, 0x003d0280    ; 0347c: v_cndmask_b32_e64 v35, 0, 1, s15
    dd 0xd5010024, 0x00410280    ; 03484: v_cndmask_b32_e64 v36, 0, 1, s16
    dd 0xd5010025, 0x00450280    ; 0348c: v_cndmask_b32_e64 v37, 0, 1, s17
    dd 0xd5010026, 0x00490280    ; 03494: v_cndmask_b32_e64 v38, 0, 1, s18
    dd 0xd5010027, 0x004d0280    ; 0349c: v_cndmask_b32_e64 v39, 0, 1, s19
    dd 0xd5010029, 0x00510280    ; 034a4: v_cndmask_b32_e64 v41, 0, 1, s20
    dd 0xd501002b, 0x006d0280    ; 034ac: v_cndmask_b32_e64 v43, 0, 1, s27
    dd 0xd501002c, 0x00710280    ; 034b4: v_cndmask_b32_e64 v44, 0, 1, s28
    dd 0xd501002d, 0x00750280    ; 034bc: v_cndmask_b32_e64 v45, 0, 1, s29
    dd 0xd501002e, 0x00790280    ; 034c4: v_cndmask_b32_e64 v46, 0, 1, s30
    dd 0xd5010030, 0x007d0280    ; 034cc: v_cndmask_b32_e64 v48, 0, 1, s31
    dd 0xd5010031, 0x00850280    ; 034d4: v_cndmask_b32_e64 v49, 0, 1, s33
    dd 0xd5207c01, 0x00263301    ; 034dc: v_add_co_ci_u32_e64 v1, null, v1, v25, s9
    dd 0xd5207c09, 0x002a3b09    ; 034e4: v_add_co_ci_u32_e64 v9, null, v9, v29, s10
    dd 0xd5207c0d, 0x002e3f0d    ; 034ec: v_add_co_ci_u32_e64 v13, null, v13, v31, s11
    dd 0xd5207c11, 0x00324111    ; 034f4: v_add_co_ci_u32_e64 v17, null, v17, v32, s12
    dd 0xd5207c15, 0x00364315    ; 034fc: v_add_co_ci_u32_e64 v21, null, v21, v33, s13
    dd 0xd5207c16, 0x003a4516    ; 03504: v_add_co_ci_u32_e64 v22, null, v22, v34, s14
    dd 0xd5207c01, 0x00564701    ; 0350c: v_add_co_ci_u32_e64 v1, null, v1, v35, s21
    dd 0xd5207c09, 0x005a4909    ; 03514: v_add_co_ci_u32_e64 v9, null, v9, v36, s22
    dd 0xd5207c0d, 0x005e4b0d    ; 0351c: v_add_co_ci_u32_e64 v13, null, v13, v37, s23
    dd 0xd5207c11, 0x00624d11    ; 03524: v_add_co_ci_u32_e64 v17, null, v17, v38, s24
    dd 0xd5207c15, 0x00664f15    ; 0352c: v_add_co_ci_u32_e64 v21, null, v21, v39, s25
    dd 0xd5207c16, 0x006a5316    ; 03534: v_add_co_ci_u32_e64 v22, null, v22, v41, s26
    dd 0xd5207c01, 0x008a5701    ; 0353c: v_add_co_ci_u32_e64 v1, null, v1, v43, s34
    dd 0xd5207c09, 0x008e5909    ; 03544: v_add_co_ci_u32_e64 v9, null, v9, v44, s35
    dd 0xd5207c0d, 0x00925b0d    ; 0354c: v_add_co_ci_u32_e64 v13, null, v13, v45, s36
    dd 0xd5207c11, 0x00965d11    ; 03554: v_add_co_ci_u32_e64 v17, null, v17, v46, s37
    dd 0xd5207c15, 0x009a6115    ; 0355c: v_add_co_ci_u32_e64 v21, null, v21, v48, s38
    dd 0xd5207c16, 0x009e6316    ; 03564: v_add_co_ci_u32_e64 v22, null, v22, v49, s39
    dd 0xbf885f9f    ; 0356c: s_wait_alu depctr_va_vdst(5)
    dd 0xbf884f9f    ; 03570: s_wait_alu depctr_va_vdst(4)
    dd 0xbf883f9f    ; 03574: s_wait_alu depctr_va_vdst(3)
    dd 0xbf882f9f    ; 03578: s_wait_alu depctr_va_vdst(2)
    dd 0xbf881f9f    ; 0357c: s_wait_alu depctr_va_vdst(1)
    dd 0xbf880f9f    ; 03580: s_wait_alu depctr_va_vdst(0)
    dd 0x7e3202fa, 0xff016702    ; 03584: v_mov_b32_dpp v25, v2 row_xmask:7 row_mask:0xf bank_mask:0xf
    dd 0x7e3a02fa, 0xff016712    ; 0358c: v_mov_b32_dpp v29, v18 row_xmask:7 row_mask:0xf bank_mask:0xf
    dd 0x7e3e02fa, 0xff016713    ; 03594: v_mov_b32_dpp v31, v19 row_xmask:7 row_mask:0xf bank_mask:0xf
    dd 0x7e4002fa, 0xff01671a    ; 0359c: v_mov_b32_dpp v32, v26 row_xmask:7 row_mask:0xf bank_mask:0xf
    dd 0x7e4202fa, 0xff01671b    ; 035a4: v_mov_b32_dpp v33, v27 row_xmask:7 row_mask:0xf bank_mask:0xf
    dd 0x7e4402fa, 0xff01670e    ; 035ac: v_mov_b32_dpp v34, v14 row_xmask:7 row_mask:0xf bank_mask:0xf
    dd 0x7c22331e    ; 035b4: v_cmp_lt_f32_e32 vcc_lo, v30, v25
    dd 0xd4110000, 0x02023333    ; 035b8: v_cmp_lt_f32_e64 s0, v51, v25
    dd 0xd4110005, 0x0202332a    ; 035c0: v_cmp_lt_f32_e64 s5, v42, v25
    dd 0xd4110006, 0x0202332f    ; 035c8: v_cmp_lt_f32_e64 s6, v47, v25
    dd 0xd4110007, 0x02023328    ; 035d0: v_cmp_lt_f32_e64 s7, v40, v25
    dd 0xd4110008, 0x02023317    ; 035d8: v_cmp_lt_f32_e64 s8, v23, v25
    dd 0xd4110009, 0x02023b1e    ; 035e0: v_cmp_lt_f32_e64 s9, v30, v29
    dd 0xd411000a, 0x02023b33    ; 035e8: v_cmp_lt_f32_e64 s10, v51, v29
    dd 0xd411000b, 0x02023b2a    ; 035f0: v_cmp_lt_f32_e64 s11, v42, v29
    dd 0xd411000c, 0x02023b2f    ; 035f8: v_cmp_lt_f32_e64 s12, v47, v29
    dd 0xd411000d, 0x02023b28    ; 03600: v_cmp_lt_f32_e64 s13, v40, v29
    dd 0xd411000e, 0x02023b17    ; 03608: v_cmp_lt_f32_e64 s14, v23, v29
    dd 0xd411000f, 0x02023f1e    ; 03610: v_cmp_lt_f32_e64 s15, v30, v31
    dd 0xd4110010, 0x02023f33    ; 03618: v_cmp_lt_f32_e64 s16, v51, v31
    dd 0xd4110011, 0x02023f2a    ; 03620: v_cmp_lt_f32_e64 s17, v42, v31
    dd 0xd4110012, 0x02023f2f    ; 03628: v_cmp_lt_f32_e64 s18, v47, v31
    dd 0xd4110013, 0x02023f28    ; 03630: v_cmp_lt_f32_e64 s19, v40, v31
    dd 0xd4110014, 0x02023f17    ; 03638: v_cmp_lt_f32_e64 s20, v23, v31
    dd 0xd4110015, 0x0202411e    ; 03640: v_cmp_lt_f32_e64 s21, v30, v32
    dd 0xd4110016, 0x02024133    ; 03648: v_cmp_lt_f32_e64 s22, v51, v32
    dd 0xd4110017, 0x0202412a    ; 03650: v_cmp_lt_f32_e64 s23, v42, v32
    dd 0xd4110018, 0x0202412f    ; 03658: v_cmp_lt_f32_e64 s24, v47, v32
    dd 0xd4110019, 0x02024128    ; 03660: v_cmp_lt_f32_e64 s25, v40, v32
    dd 0xd411001a, 0x02024117    ; 03668: v_cmp_lt_f32_e64 s26, v23, v32
    dd 0xd411001b, 0x0202431e    ; 03670: v_cmp_lt_f32_e64 s27, v30, v33
    dd 0xd411001c, 0x02024333    ; 03678: v_cmp_lt_f32_e64 s28, v51, v33
    dd 0xd411001d, 0x0202432a    ; 03680: v_cmp_lt_f32_e64 s29, v42, v33
    dd 0xd411001e, 0x0202432f    ; 03688: v_cmp_lt_f32_e64 s30, v47, v33
    dd 0xd411001f, 0x02024328    ; 03690: v_cmp_lt_f32_e64 s31, v40, v33
    dd 0xd4110021, 0x02024317    ; 03698: v_cmp_lt_f32_e64 s33, v23, v33
    dd 0xd4110022, 0x0202451e    ; 036a0: v_cmp_lt_f32_e64 s34, v30, v34
    dd 0xd4110023, 0x0202452a    ; 036a8: v_cmp_lt_f32_e64 s35, v42, v34
    dd 0xd4110024, 0x02024533    ; 036b0: v_cmp_lt_f32_e64 s36, v51, v34
    dd 0xd4110025, 0x02024528    ; 036b8: v_cmp_lt_f32_e64 s37, v40, v34
    dd 0xd4110026, 0x0202452f    ; 036c0: v_cmp_lt_f32_e64 s38, v47, v34
    dd 0xd4110027, 0x02024517    ; 036c8: v_cmp_lt_f32_e64 s39, v23, v34
    dd 0xd5010017, 0x01a90280    ; 036d0: v_cndmask_b32_e64 v23, 0, 1, vcc_lo
    dd 0xd5010019, 0x00010280    ; 036d8: v_cndmask_b32_e64 v25, 0, 1, s0
    dd 0xd501001d, 0x00150280    ; 036e0: v_cndmask_b32_e64 v29, 0, 1, s5
    dd 0xd501001e, 0x00190280    ; 036e8: v_cndmask_b32_e64 v30, 0, 1, s6
    dd 0xd501001f, 0x001d0280    ; 036f0: v_cndmask_b32_e64 v31, 0, 1, s7
    dd 0xd5010020, 0x00210280    ; 036f8: v_cndmask_b32_e64 v32, 0, 1, s8
    dd 0xd5010021, 0x003d0280    ; 03700: v_cndmask_b32_e64 v33, 0, 1, s15
    dd 0xd5010022, 0x00410280    ; 03708: v_cndmask_b32_e64 v34, 0, 1, s16
    dd 0xd5010023, 0x00450280    ; 03710: v_cndmask_b32_e64 v35, 0, 1, s17
    dd 0xd5010024, 0x00490280    ; 03718: v_cndmask_b32_e64 v36, 0, 1, s18
    dd 0xd5010025, 0x004d0280    ; 03720: v_cndmask_b32_e64 v37, 0, 1, s19
    dd 0xd5010026, 0x00510280    ; 03728: v_cndmask_b32_e64 v38, 0, 1, s20
    dd 0xd5010027, 0x006d0280    ; 03730: v_cndmask_b32_e64 v39, 0, 1, s27
    dd 0xd5010028, 0x00710280    ; 03738: v_cndmask_b32_e64 v40, 0, 1, s28
    dd 0xd5010029, 0x00750280    ; 03740: v_cndmask_b32_e64 v41, 0, 1, s29
    dd 0xd501002a, 0x00790280    ; 03748: v_cndmask_b32_e64 v42, 0, 1, s30
    dd 0xd501002b, 0x007d0280    ; 03750: v_cndmask_b32_e64 v43, 0, 1, s31
    dd 0xd501002c, 0x00850280    ; 03758: v_cndmask_b32_e64 v44, 0, 1, s33
    dd 0xd5207c01, 0x00262f01    ; 03760: v_add_co_ci_u32_e64 v1, null, v1, v23, s9
    dd 0xd5207c09, 0x002a3309    ; 03768: v_add_co_ci_u32_e64 v9, null, v9, v25, s10
    dd 0xd5207c0d, 0x002e3b0d    ; 03770: v_add_co_ci_u32_e64 v13, null, v13, v29, s11
    dd 0xd5207c11, 0x00323d11    ; 03778: v_add_co_ci_u32_e64 v17, null, v17, v30, s12
    dd 0xd5207c15, 0x00363f15    ; 03780: v_add_co_ci_u32_e64 v21, null, v21, v31, s13
    dd 0xd5207c16, 0x003a4116    ; 03788: v_add_co_ci_u32_e64 v22, null, v22, v32, s14
    dd 0xd5207c01, 0x00564301    ; 03790: v_add_co_ci_u32_e64 v1, null, v1, v33, s21
    dd 0xd5207c09, 0x005a4509    ; 03798: v_add_co_ci_u32_e64 v9, null, v9, v34, s22
    dd 0xd5207c0d, 0x005e470d    ; 037a0: v_add_co_ci_u32_e64 v13, null, v13, v35, s23
    dd 0xd5207c11, 0x00624911    ; 037a8: v_add_co_ci_u32_e64 v17, null, v17, v36, s24
    dd 0xd5207c15, 0x00664b15    ; 037b0: v_add_co_ci_u32_e64 v21, null, v21, v37, s25
    dd 0xd5207c16, 0x006a4d16    ; 037b8: v_add_co_ci_u32_e64 v22, null, v22, v38, s26
    dd 0xd5207c01, 0x008a4f01    ; 037c0: v_add_co_ci_u32_e64 v1, null, v1, v39, s34
    dd 0xd5207c09, 0x00925109    ; 037c8: v_add_co_ci_u32_e64 v9, null, v9, v40, s36
    dd 0xd5207c0d, 0x008e530d    ; 037d0: v_add_co_ci_u32_e64 v13, null, v13, v41, s35
    dd 0xd5207c11, 0x009a5511    ; 037d8: v_add_co_ci_u32_e64 v17, null, v17, v42, s38
    dd 0xd5207c15, 0x00965715    ; 037e0: v_add_co_ci_u32_e64 v21, null, v21, v43, s37
    dd 0xd5207c16, 0x009e5916    ; 037e8: v_add_co_ci_u32_e64 v22, null, v22, v44, s39
    dd 0xbf885f9f    ; 037f0: s_wait_alu depctr_va_vdst(5)
    dd 0xbf884f9f    ; 037f4: s_wait_alu depctr_va_vdst(4)
    dd 0xbf883f9f    ; 037f8: s_wait_alu depctr_va_vdst(3)
    dd 0xbf882f9f    ; 037fc: s_wait_alu depctr_va_vdst(2)
    dd 0xbf881f9f    ; 03800: s_wait_alu depctr_va_vdst(1)
    dd 0xbf880f9f    ; 03804: s_wait_alu depctr_va_vdst(0)
    dd 0x4a2e00ff, 0x000000c0    ; 03808: v_add_nc_u32_e32 v23, 0xc0, v0
    dd 0x7c980286    ; 03810: v_cmp_gt_u32_e32 vcc_lo, 6, v1
    dd 0xd60b0001, 0x04050d1c    ; 03814: v_mad_u32_u24 v1, v28, 6, v1
    dd 0xd44c0000, 0x02021286    ; 0381c: v_cmp_gt_u32_e64 s0, 6, v9
    dd 0xd60b0009, 0x04250d1c    ; 03824: v_mad_u32_u24 v9, v28, 6, v9
    dd 0x4a3200ff, 0x000001c0    ; 0382c: v_add_nc_u32_e32 v25, 0x1c0, v0
    dd 0xd44c0005, 0x02021a86    ; 03834: v_cmp_gt_u32_e64 s5, 6, v13
    dd 0xd60b000d, 0x04350d1c    ; 0383c: v_mad_u32_u24 v13, v28, 6, v13
    dd 0x4a3a00ff, 0x000002c0    ; 03844: v_add_nc_u32_e32 v29, 0x2c0, v0
    dd 0xd44c0006, 0x02022286    ; 0384c: v_cmp_gt_u32_e64 s6, 6, v17
    dd 0xd60b0011, 0x04450d1c    ; 03854: v_mad_u32_u24 v17, v28, 6, v17
    dd 0x4a3c00ff, 0x000003c0    ; 0385c: v_add_nc_u32_e32 v30, 0x3c0, v0
    dd 0xd44c0007, 0x02022a86    ; 03864: v_cmp_gt_u32_e64 s7, 6, v21
    dd 0xd60b0015, 0x04550d1c    ; 0386c: v_mad_u32_u24 v21, v28, 6, v21
    dd 0x4a3e00ff, 0x000004c0    ; 03874: v_add_nc_u32_e32 v31, 0x4c0, v0
    dd 0xd44c0008, 0x02022c86    ; 0387c: v_cmp_gt_u32_e64 s8, 6, v22
    dd 0xd60b0020, 0x04590d1c    ; 03884: v_mad_u32_u24 v32, v28, 6, v22
    dd 0x4a4200ff, 0x000005c0    ; 0388c: v_add_nc_u32_e32 v33, 0x5c0, v0
    dd 0xd44c0009, 0x020200ff, 0x000000c0    ; 03894: v_cmp_gt_u32_e64 s9, 0xc0, v0
    dd 0x02020317    ; 038a0: v_cndmask_b32_e32 v1, v23, v1, vcc_lo
    dd 0xcf248119, 0x00090112, 0x16000009    ; 038a4: v_dual_cndmask_b32 v9, v25, v9, s0 :: v_dual_mov_b32 v22, v18
    dd 0xcf24811d, 0x050d010a, 0x1700001d    ; 038b0: v_dual_cndmask_b32 v29, v29, v13, s5 :: v_dual_mov_b32 v23, v10
    dd 0xcf24811e, 0x06110105, 0x19000011    ; 038bc: v_dual_cndmask_b32 v17, v30, v17, s6 :: v_dual_mov_b32 v25, v5
    dd 0xd501001e, 0x001e2b1f    ; 038c8: v_cndmask_b32_e64 v30, v31, v21, s7
    dd 0xcf209113, 0x00000121, 0x1f08200a    ; 038d0: v_dual_mov_b32 v10, v19 :: v_dual_cndmask_b32 v31, v33, v32, s8
    dd 0xcf211105, 0x00000084, 0x0100010d    ; 038dc: v_dual_mov_b32 v13, v5 :: v_dual_lshlrev_b32 v1, 4, v1
    dd 0xca22011a, 0x12081284    ; 038e8: v_dual_mov_b32 v18, v26 :: v_dual_lshlrev_b32 v9, 4, v9
    dd 0xca220106, 0x13063a84    ; 038f0: v_dual_mov_b32 v19, v6 :: v_dual_lshlrev_b32 v6, 4, v29
    dd 0xbf882f9f    ; 038f8: s_wait_alu depctr_va_vdst(2)
    dd 0xdb7cc610, 0x00000201    ; 038fc: ds_store_b128 v1, v[2:5] offset:50704
    dd 0x7e2a0305    ; 03904: v_mov_b32_e32 v21, v5
    dd 0xbf882f9f    ; 03908: s_wait_alu depctr_va_vdst(2)
    dd 0xdb7cc610, 0x00001609    ; 0390c: ds_store_b128 v9, v[22:25] offset:50704
    dd 0xbf88ff87    ; 03914: s_wait_alu depctr_vm_vsrc(1)
    dd 0x30022284    ; 03918: v_lshlrev_b32_e32 v1, 4, v17
    dd 0xbf882f9f    ; 0391c: s_wait_alu depctr_va_vdst(2)
    dd 0xdb7cc610, 0x00000a06    ; 03920: ds_store_b128 v6, v[10:13] offset:50704
    dd 0xbf88ff83    ; 03928: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf21111b, 0x00000084, 0x02001e06    ; 0392c: v_dual_mov_b32 v6, v27 :: v_dual_lshlrev_b32 v2, 4, v30
    dd 0x963aff34, 0x00000180    ; 03938: s_mul_i32 s58, s52, 0x180
    dd 0xbf881f9f    ; 03940: s_wait_alu depctr_va_vdst(1)
    dd 0xdb7cc610, 0x00001201    ; 03944: ds_store_b128 v1, v[18:21] offset:50704
    dd 0xbf88ff83    ; 0394c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf211105, 0x00000084, 0x01001f09    ; 03950: v_dual_mov_b32 v9, v5 :: v_dual_lshlrev_b32 v1, 4, v31
    dd 0x9606ff35, 0x00001800    ; 0395c: s_mul_i32 s6, s53, 0x1800
    dd 0x7e220305    ; 03964: v_mov_b32_e32 v17, v5
    dd 0xbf881f9f    ; 03968: s_wait_alu depctr_va_vdst(1)
    dd 0xdb7cc610, 0x00000602    ; 0396c: ds_store_b128 v2, v[6:9] offset:50704
    dd 0xbf880f9f    ; 03974: s_wait_alu depctr_va_vdst(0)
    dd 0xdb7cc610, 0x00000e01    ; 03978: ds_store_b128 v1, v[14:17] offset:50704
    dd 0xbfc60000    ; 03980: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 03984: s_barrier_signal -1
    dd 0xbf94ffff    ; 03988: s_barrier_wait 0xffff
    dd 0xbe802009    ; 0398c: s_and_saveexec_b32 s0, s9
    dd 0xbfa5001b    ; 03990: s_cbranch_execz 27
    dd 0xbe87003b    ; 03994: s_mov_b32 s7, s59
    dd 0x8488823a    ; 03998: s_lshl_b64 s[8:9], s[58:59], 2
    dd 0xb84100c0    ; 0399c: s_mulk_i32 s65, 0xc0
    dd 0xbf88ff83    ; 039a0: s_wait_alu depctr_vm_vsrc(0)
    dd 0x30020084    ; 039a4: v_lshlrev_b32_e32 v1, 4, v0
    dd 0xa988082a    ; 039a8: s_add_nc_u64 s[8:9], s[42:43], s[8:9]
    dd 0xd6470006, 0x020a0041    ; 039ac: v_add_lshl_u32 v6, s65, v0, 2
    dd 0x848a8206    ; 039b4: s_lshl_b64 s[10:11], s[6:7], 2
    dd 0xbf881f9f    ; 039b8: s_wait_alu depctr_va_vdst(1)
    dd 0xdbfcc610, 0x02000001    ; 039bc: ds_load_b128 v[2:5], v1 offset:50704
    dd 0xa9880a08    ; 039c4: s_add_nc_u64 s[8:9], s[8:9], s[10:11]
    dd 0x340e0c9f    ; 039c8: v_ashrrev_i32_e32 v7, 31, v6
    dd 0xbf870091    ; 039cc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6520006, 0x00210506    ; 039d0: v_lshl_add_u64 v[6:7], v[6:7], 2, s[8:9]
    dd 0x500c0cff, 0x00003000    ; 039d8: v_add_nc_u64_e32 v[6:7], 0x3000, v[6:7]
    dd 0xbfc60000    ; 039e0: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 039e4: s_wait_alu depctr_va_vdst(0)
    dd 0xbf880f9f    ; 039e8: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x01080000, 0x00000006    ; 039ec: global_store_b128 v[6:7], v[2:5], off scope:SCOPE_DEV
    dd 0xbfc50000    ; 039f8: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 039fc: s_wait_alu depctr_vm_vsrc(0)
    dd 0x8c7e007e    ; 03a00: s_or_b32 exec_lo, exec_lo, s0
    dd 0xbfc10000    ; 03a04: s_wait_storecnt 0x0
    dd 0xbe804ec1    ; 03a08: s_barrier_signal -1
    dd 0xd44d0005, 0x02020080    ; 03a0c: v_cmp_ne_u32_e64 s5, 0, v0
    dd 0xd44a0000, 0x02020080    ; 03a14: v_cmp_eq_u32_e64 s0, 0, v0
    dd 0xbf94ffff    ; 03a1c: s_barrier_wait 0xffff
    dd 0xbe872000    ; 03a20: s_and_saveexec_b32 s7, s0
    dd 0xbfa50010    ; 03a24: s_cbranch_execz 16
    dd 0xbf88ff83    ; 03a28: s_wait_alu depctr_vm_vsrc(0)
    dd 0xca100087, 0x01020080    ; 03a2c: v_dual_mov_b32 v1, 7 :: v_dual_mov_b32 v2, 0
    dd 0x7e060235    ; 03a34: v_mov_b32_e32 v3, s53
    dd 0xbf880f9f    ; 03a38: s_wait_alu depctr_va_vdst(0)
    dd 0xee0fc02c, 0x00990001, 0x00000403    ; 03a3c: global_atomic_inc_u32 v1, v3, v1, s[44:45] offset:4 scale_offset th:TH_ATOMIC_RETURN scope:SCOPE_DEV
    dd 0xbfc00000    ; 03a48: s_wait_loadcnt 0x0
    dd 0x7c940287    ; 03a4c: v_cmp_eq_u32_e32 vcc_lo, 7, v1
    dd 0xbf88ff83    ; 03a50: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd5010001, 0x01a90280    ; 03a54: v_cndmask_b32_e64 v1, 0, 1, vcc_lo
    dd 0xbf880f9f    ; 03a5c: s_wait_alu depctr_va_vdst(0)
    dd 0xd834c600, 0x00000102    ; 03a60: ds_store_b32 v2, v1 offset:50688
    dd 0x8c7e077e    ; 03a68: s_or_b32 exec_lo, exec_lo, s7
    dd 0xbfc60000    ; 03a6c: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 03a70: s_barrier_signal -1
    dd 0xbf88ff83    ; 03a74: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e020280    ; 03a78: v_mov_b32_e32 v1, 0
    dd 0xbf94ffff    ; 03a7c: s_barrier_wait 0xffff
    dd 0xbf880f9f    ; 03a80: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d8c600, 0x02000001    ; 03a84: ds_load_b32 v2, v1 offset:50688
    dd 0xbfc60000    ; 03a8c: s_wait_dscnt 0x0
    dd 0x7c940480    ; 03a90: v_cmp_eq_u32_e32 vcc_lo, 0, v2
    dd 0xbfa40d59    ; 03a94: s_cbranch_vccnz 3417
    dd 0xee0ac07c, 0x00040000, 0x00000000    ; 03a98: global_inv scope:SCOPE_SE
    dd 0xbfc00000    ; 03aa4: s_wait_loadcnt 0x0
    dd 0x16043886    ; 03aa8: v_mul_u32_u24_e32 v2, 6, v28
    dd 0xca220081, 0x1a020085    ; 03aac: v_dual_mov_b32 v26, 1 :: v_dual_lshlrev_b32 v3, 5, v0
    dd 0xcf208082, 0x00000083, 0x1d00001b    ; 03ab4: v_dual_mov_b32 v27, 2 :: v_dual_mov_b32 v29, 3
    dd 0xca100084, 0x1e1e0085    ; 03ac0: v_dual_mov_b32 v30, 4 :: v_dual_mov_b32 v31, 5
    dd 0xbe8700ff, 0x000000e0    ; 03ac8: s_mov_b32 s7, 0xe0
    dd 0xbf870483    ; 03ad0: s_delay_alu instid0(VALU_DEP_3) | instid1(SALU_CYCLE_1)
    dd 0xcf252080, 0x01020007, 0x03400302    ; 03ad4: v_dual_cndmask_b32 v2, 0, v2, s1 :: v_dual_bitop2_b32 v3, s7, v3 bitop3:0x40
    dd 0x8488823a    ; 03ae0: s_lshl_b64 s[8:9], s[58:59], 2
    dd 0xbe87003b    ; 03ae4: s_mov_b32 s7, s59
    dd 0xa998082a    ; 03ae8: s_add_nc_u64 s[24:25], s[42:43], s[8:9]
    dd 0x84868206    ; 03aec: s_lshl_b64 s[6:7], s[6:7], 2
    dd 0xd60b0020, 0x04090d03    ; 03af0: v_mad_u32_u24 v32, v3, 6, v2
    dd 0xa9860618    ; 03af8: s_add_nc_u64 s[6:7], s[24:25], s[6:7]
    dd 0xbf880f9f    ; 03afc: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850005    ; 03b00: s_clause 0x5
    dd 0xee05c006, 0x0001000a, 0x00303020    ; 03b04: global_load_b128 v[10:13], v32, s[6:7] offset:12336 scale_offset
    dd 0xee05c006, 0x0001000e, 0x00302020    ; 03b10: global_load_b128 v[14:17], v32, s[6:7] offset:12320 scale_offset
    dd 0xee05c006, 0x00010012, 0x00301020    ; 03b1c: global_load_b128 v[18:21], v32, s[6:7] offset:12304 scale_offset
    dd 0xee05c006, 0x00010016, 0x00300020    ; 03b28: global_load_b128 v[22:25], v32, s[6:7] offset:12288 scale_offset
    dd 0xee05c006, 0x00010002, 0x00305020    ; 03b34: global_load_b128 v[2:5], v32, s[6:7] offset:12368 scale_offset
    dd 0xee05c006, 0x00010006, 0x00304020    ; 03b40: global_load_b128 v[6:9], v32, s[6:7] offset:12352 scale_offset
    dd 0xbf88ff83    ; 03b4c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbfc00005    ; 03b50: s_wait_loadcnt 0x5
    dd 0x7c8214c1    ; 03b54: v_cmp_lt_i32_e32 vcc_lo, -1, v10
    dd 0xbfc00004    ; 03b58: s_wait_loadcnt 0x4
    dd 0xbfc50000    ; 03b5c: s_wait_xcnt 0x0
    dd 0xd4410006, 0x02021cc1    ; 03b60: v_cmp_lt_i32_e64 s6, -1, v14
    dd 0xd41d0007, 0x02021c80    ; 03b68: v_cmp_neq_f32_e64 s7, 0, v14
    dd 0xd41d0008, 0x02021480    ; 03b70: v_cmp_neq_f32_e64 s8, 0, v10
    dd 0xbfc00001    ; 03b78: s_wait_loadcnt 0x1
    dd 0xd4410009, 0x020204c1    ; 03b7c: v_cmp_lt_i32_e64 s9, -1, v2
    dd 0xbfc00000    ; 03b84: s_wait_loadcnt 0x0
    dd 0xd441000a, 0x02020cc1    ; 03b88: v_cmp_lt_i32_e64 s10, -1, v6
    dd 0xd41d000b, 0x02020c80    ; 03b90: v_cmp_neq_f32_e64 s11, 0, v6
    dd 0xd41d000c, 0x02020480    ; 03b98: v_cmp_neq_f32_e64 s12, 0, v2
    dd 0xd5010005, 0x00198281    ; 03ba0: v_cndmask_b32_e64 v5, 1, -1, s6
    dd 0xd5010009, 0x01a98281    ; 03ba8: v_cndmask_b32_e64 v9, 1, -1, vcc_lo
    dd 0xd501000d, 0x00298281    ; 03bb0: v_cndmask_b32_e64 v13, 1, -1, s10
    dd 0xd5010011, 0x00258281    ; 03bb8: v_cndmask_b32_e64 v17, 1, -1, s9
    dd 0xbf870214    ; 03bc0: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x4a0a1d05    ; 03bc4: v_add_nc_u32_e32 v5, v5, v14
    dd 0x4a121509    ; 03bc8: v_add_nc_u32_e32 v9, v9, v10
    dd 0xbf870004    ; 03bcc: s_delay_alu instid0(VALU_DEP_4)
    dd 0x4a1a0d0d    ; 03bd0: v_add_nc_u32_e32 v13, v13, v6
    dd 0xbe8600ff, 0x80000001    ; 03bd4: s_mov_b32 s6, 0x80000001
    dd 0xbf870483    ; 03bdc: s_delay_alu instid0(VALU_DEP_3) | instid1(SALU_CYCLE_1)
    dd 0xcf409111, 0x00020006, 0x05070511    ; 03be0: v_dual_add_nc_u32 v17, v17, v2 :: v_dual_cndmask_b32 v5, s6, v5, s7
    dd 0xbf870193    ; 03bec: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd5010009, 0x002212ff, 0x80000001    ; 03bf0: v_cndmask_b32_e64 v9, 0x80000001, v9, s8
    dd 0xd501000d, 0x002e1aff, 0x80000001    ; 03bfc: v_cndmask_b32_e64 v13, 0x80000001, v13, s11
    dd 0xbf870213    ; 03c08: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd5010011, 0x003222ff, 0x80000001    ; 03c0c: v_cndmask_b32_e64 v17, 0x80000001, v17, s12
    dd 0xcf249105, 0x040e0105, 0x19030e15    ; 03c18: v_dual_cndmask_b32 v21, v5, v14, s4 :: v_dual_cndmask_b32 v25, v5, v14, s3
    dd 0xd5010020, 0x000a1d05    ; 03c24: v_cndmask_b32_e64 v32, v5, v14, s2
    dd 0xcf249109, 0x040a0109, 0x21030a05    ; 03c2c: v_dual_cndmask_b32 v5, v9, v10, s4 :: v_dual_cndmask_b32 v33, v9, v10, s3
    dd 0xd5010022, 0x000a1509    ; 03c38: v_cndmask_b32_e64 v34, v9, v10, s2
    dd 0xcf24910d, 0x0406010d, 0x23030609    ; 03c40: v_dual_cndmask_b32 v9, v13, v6, s4 :: v_dual_cndmask_b32 v35, v13, v6, s3
    dd 0xd5010024, 0x000a0d0d    ; 03c4c: v_cndmask_b32_e64 v36, v13, v6, s2
    dd 0xcf249111, 0x04020111, 0x2503020d    ; 03c54: v_dual_cndmask_b32 v13, v17, v2, s4 :: v_dual_cndmask_b32 v37, v17, v2, s3
    dd 0xd5010026, 0x000a0511    ; 03c60: v_cndmask_b32_e64 v38, v17, v2, s2
    dd 0x7e4e02fa, 0xff01610e    ; 03c68: v_mov_b32_dpp v39, v14 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0x7e5002fa, 0xff01610a    ; 03c70: v_mov_b32_dpp v40, v10 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0x7e5202fa, 0xff016106    ; 03c78: v_mov_b32_dpp v41, v6 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0x7e5402fa, 0xff016102    ; 03c80: v_mov_b32_dpp v42, v2 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0x7e5602fa, 0xff016116    ; 03c88: v_mov_b32_dpp v43, v22 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0x7e5802fa, 0xff016112    ; 03c90: v_mov_b32_dpp v44, v18 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0x7c822cc1    ; 03c98: v_cmp_lt_i32_e32 vcc_lo, -1, v22
    dd 0xd4410006, 0x020224c1    ; 03c9c: v_cmp_lt_i32_e64 s6, -1, v18
    dd 0xd41d0007, 0x02022480    ; 03ca4: v_cmp_neq_f32_e64 s7, 0, v18
    dd 0xd41d0008, 0x02022c80    ; 03cac: v_cmp_neq_f32_e64 s8, 0, v22
    dd 0xd4110009, 0x02024f15    ; 03cb4: v_cmp_lt_f32_e64 s9, v21, v39
    dd 0xd411000a, 0x02024f05    ; 03cbc: v_cmp_lt_f32_e64 s10, v5, v39
    dd 0xd411000b, 0x02025115    ; 03cc4: v_cmp_lt_f32_e64 s11, v21, v40
    dd 0xd5010011, 0x00198281    ; 03ccc: v_cndmask_b32_e64 v17, 1, -1, s6
    dd 0xd501002d, 0x01a98281    ; 03cd4: v_cndmask_b32_e64 v45, 1, -1, vcc_lo
    dd 0x7c225715    ; 03cdc: v_cmp_lt_f32_e32 vcc_lo, v21, v43
    dd 0xd4110006, 0x02025705    ; 03ce0: v_cmp_lt_f32_e64 s6, v5, v43
    dd 0xd411000c, 0x02025709    ; 03ce8: v_cmp_lt_f32_e64 s12, v9, v43
    dd 0xd411000d, 0x0202570d    ; 03cf0: v_cmp_lt_f32_e64 s13, v13, v43
    dd 0xd411000e, 0x02025915    ; 03cf8: v_cmp_lt_f32_e64 s14, v21, v44
    dd 0xd411000f, 0x02025905    ; 03d00: v_cmp_lt_f32_e64 s15, v5, v44
    dd 0xd4110010, 0x02025909    ; 03d08: v_cmp_lt_f32_e64 s16, v9, v44
    dd 0xd5010015, 0x00250280    ; 03d10: v_cndmask_b32_e64 v21, 0, 1, s9
    dd 0x4a122d2d    ; 03d18: v_add_nc_u32_e32 v9, v45, v22
    dd 0x4a1a2511    ; 03d1c: v_add_nc_u32_e32 v13, v17, v18
    dd 0xd5010011, 0x01a90280    ; 03d20: v_cndmask_b32_e64 v17, 0, 1, vcc_lo
    dd 0xd5207c1d, 0x001a3a80    ; 03d28: v_add_co_ci_u32_e64 v29, null, 0, v29, s6
    dd 0xd501002d, 0x00310280    ; 03d30: v_cndmask_b32_e64 v45, 0, 1, s12
    dd 0xd5207c05, 0x00363e80    ; 03d38: v_add_co_ci_u32_e64 v5, null, 0, v31, s13
    dd 0xd501001f, 0x003d0280    ; 03d40: v_cndmask_b32_e64 v31, 0, 1, s15
    dd 0xd501002e, 0x001e1aff, 0x80000001    ; 03d48: v_cndmask_b32_e64 v46, 0x80000001, v13, s7
    dd 0xd501002f, 0x002212ff, 0x80000001    ; 03d54: v_cndmask_b32_e64 v47, 0x80000001, v9, s8
    dd 0xd5207c11, 0x003a231b    ; 03d60: v_add_co_ci_u32_e64 v17, null, v27, v17, s14
    dd 0xd5207c09, 0x00425b1e    ; 03d68: v_add_co_ci_u32_e64 v9, null, v30, v45, s16
    dd 0xd5207c0d, 0x002a3f1d    ; 03d70: v_add_co_ci_u32_e64 v13, null, v29, v31, s10
    dd 0xbf870004    ; 03d78: s_delay_alu instid0(VALU_DEP_4)
    dd 0xcf24912f, 0x0416012f, 0x1d03161b    ; 03d7c: v_dual_cndmask_b32 v27, v47, v22, s4 :: v_dual_cndmask_b32 v29, v47, v22, s3
    dd 0xcf24912e, 0x0412012e, 0x1f03121e    ; 03d88: v_dual_cndmask_b32 v30, v46, v18, s4 :: v_dual_cndmask_b32 v31, v46, v18, s3
    dd 0xd501002d, 0x000a252e    ; 03d94: v_cndmask_b32_e64 v45, v46, v18, s2
    dd 0xd501002e, 0x000a2d2f    ; 03d9c: v_cndmask_b32_e64 v46, v47, v22, s2
    dd 0xd5207c11, 0x002e2b11    ; 03da4: v_add_co_ci_u32_e64 v17, null, v17, v21, s11
    dd 0x7c22571b    ; 03dac: v_cmp_lt_f32_e32 vcc_lo, v27, v43
    dd 0xd4110002, 0x0202571e    ; 03db0: v_cmp_lt_f32_e64 s2, v30, v43
    dd 0xd4110003, 0x0202591b    ; 03db8: v_cmp_lt_f32_e64 s3, v27, v44
    dd 0xd4110004, 0x0202591e    ; 03dc0: v_cmp_lt_f32_e64 s4, v30, v44
    dd 0xd4110006, 0x02024f1b    ; 03dc8: v_cmp_lt_f32_e64 s6, v27, v39
    dd 0xd4110007, 0x02024f1e    ; 03dd0: v_cmp_lt_f32_e64 s7, v30, v39
    dd 0xd4110008, 0x0202511b    ; 03dd8: v_cmp_lt_f32_e64 s8, v27, v40
    dd 0xd4110009, 0x0202511e    ; 03de0: v_cmp_lt_f32_e64 s9, v30, v40
    dd 0xd411000a, 0x0202531b    ; 03de8: v_cmp_lt_f32_e64 s10, v27, v41
    dd 0xd411000b, 0x0202531e    ; 03df0: v_cmp_lt_f32_e64 s11, v30, v41
    dd 0xd411000c, 0x0202551b    ; 03df8: v_cmp_lt_f32_e64 s12, v27, v42
    dd 0xd5010015, 0x01a90280    ; 03e00: v_cndmask_b32_e64 v21, 0, 1, vcc_lo
    dd 0xd5207c1a, 0x000a3480    ; 03e08: v_add_co_ci_u32_e64 v26, null, 0, v26, s2
    dd 0xd501001b, 0x00110280    ; 03e10: v_cndmask_b32_e64 v27, 0, 1, s4
    dd 0xd501001e, 0x00190280    ; 03e18: v_cndmask_b32_e64 v30, 0, 1, s6
    dd 0xd5010027, 0x00250280    ; 03e20: v_cndmask_b32_e64 v39, 0, 1, s9
    dd 0xd5010028, 0x00290280    ; 03e28: v_cndmask_b32_e64 v40, 0, 1, s10
    dd 0xd5207c01, 0x000e2b01    ; 03e30: v_add_co_ci_u32_e64 v1, null, v1, v21, s3
    dd 0xd5207c15, 0x001e371a    ; 03e38: v_add_co_ci_u32_e64 v21, null, v26, v27, s7
    dd 0xbf870112    ; 03e40: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5207c1a, 0x00223d01    ; 03e44: v_add_co_ci_u32_e64 v26, null, v1, v30, s8
    dd 0xd5207c01, 0x002e4f15    ; 03e4c: v_add_co_ci_u32_e64 v1, null, v21, v39, s11
    dd 0xbf870002    ; 03e54: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd5207c15, 0x0032511a    ; 03e58: v_add_co_ci_u32_e64 v21, null, v26, v40, s12
    dd 0xbf880f9f    ; 03e60: s_wait_alu depctr_va_vdst(0)
    dd 0x7e3402fa, 0xff016216    ; 03e64: v_mov_b32_dpp v26, v22 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0x7e3602fa, 0xff016212    ; 03e6c: v_mov_b32_dpp v27, v18 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0x7e3c02fa, 0xff01620e    ; 03e74: v_mov_b32_dpp v30, v14 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0x7e4e02fa, 0xff01620a    ; 03e7c: v_mov_b32_dpp v39, v10 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0x7e5002fa, 0xff016206    ; 03e84: v_mov_b32_dpp v40, v6 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0x7e5202fa, 0xff016202    ; 03e8c: v_mov_b32_dpp v41, v2 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0x7c22351d    ; 03e94: v_cmp_lt_f32_e32 vcc_lo, v29, v26
    dd 0xd4110002, 0x0202351f    ; 03e98: v_cmp_lt_f32_e64 s2, v31, v26
    dd 0xd4110003, 0x02023519    ; 03ea0: v_cmp_lt_f32_e64 s3, v25, v26
    dd 0xd4110004, 0x02023521    ; 03ea8: v_cmp_lt_f32_e64 s4, v33, v26
    dd 0xd4110006, 0x02023523    ; 03eb0: v_cmp_lt_f32_e64 s6, v35, v26
    dd 0xd4110007, 0x02023525    ; 03eb8: v_cmp_lt_f32_e64 s7, v37, v26
    dd 0xd4110008, 0x0202371d    ; 03ec0: v_cmp_lt_f32_e64 s8, v29, v27
    dd 0xd4110009, 0x0202371f    ; 03ec8: v_cmp_lt_f32_e64 s9, v31, v27
    dd 0xd411000a, 0x02023719    ; 03ed0: v_cmp_lt_f32_e64 s10, v25, v27
    dd 0xd411000b, 0x02023721    ; 03ed8: v_cmp_lt_f32_e64 s11, v33, v27
    dd 0xd411000c, 0x02023723    ; 03ee0: v_cmp_lt_f32_e64 s12, v35, v27
    dd 0xd411000d, 0x02023d1d    ; 03ee8: v_cmp_lt_f32_e64 s13, v29, v30
    dd 0xd411000e, 0x02023d1f    ; 03ef0: v_cmp_lt_f32_e64 s14, v31, v30
    dd 0xd411000f, 0x02023d19    ; 03ef8: v_cmp_lt_f32_e64 s15, v25, v30
    dd 0xd4110010, 0x02023d21    ; 03f00: v_cmp_lt_f32_e64 s16, v33, v30
    dd 0xd4110011, 0x02024f1d    ; 03f08: v_cmp_lt_f32_e64 s17, v29, v39
    dd 0xd4110012, 0x02024f1f    ; 03f10: v_cmp_lt_f32_e64 s18, v31, v39
    dd 0xd4110013, 0x02024f19    ; 03f18: v_cmp_lt_f32_e64 s19, v25, v39
    dd 0xd4110014, 0x0202511d    ; 03f20: v_cmp_lt_f32_e64 s20, v29, v40
    dd 0xd4110015, 0x0202511f    ; 03f28: v_cmp_lt_f32_e64 s21, v31, v40
    dd 0xd4110016, 0x0202531d    ; 03f30: v_cmp_lt_f32_e64 s22, v29, v41
    dd 0xd501001a, 0x01a90280    ; 03f38: v_cndmask_b32_e64 v26, 0, 1, vcc_lo
    dd 0xd5207c1b, 0x000a0280    ; 03f40: v_add_co_ci_u32_e64 v27, null, 0, v1, s2
    dd 0xd501001e, 0x000d0280    ; 03f48: v_cndmask_b32_e64 v30, 0, 1, s3
    dd 0xd5207c0d, 0x00121a80    ; 03f50: v_add_co_ci_u32_e64 v13, null, 0, v13, s4
    dd 0xd5010027, 0x00190280    ; 03f58: v_cndmask_b32_e64 v39, 0, 1, s6
    dd 0xd5207c01, 0x001e0a80    ; 03f60: v_add_co_ci_u32_e64 v1, null, 0, v5, s7
    dd 0xd5010028, 0x00250280    ; 03f68: v_cndmask_b32_e64 v40, 0, 1, s9
    dd 0xd5010029, 0x002d0280    ; 03f70: v_cndmask_b32_e64 v41, 0, 1, s11
    dd 0xd501002a, 0x00350280    ; 03f78: v_cndmask_b32_e64 v42, 0, 1, s13
    dd 0xd501002b, 0x003d0280    ; 03f80: v_cndmask_b32_e64 v43, 0, 1, s15
    dd 0xd501002c, 0x00490280    ; 03f88: v_cndmask_b32_e64 v44, 0, 1, s18
    dd 0xd501002f, 0x00510280    ; 03f90: v_cndmask_b32_e64 v47, 0, 1, s20
    dd 0xd5207c15, 0x00223515    ; 03f98: v_add_co_ci_u32_e64 v21, null, v21, v26, s8
    dd 0xd5207c11, 0x002a3d11    ; 03fa0: v_add_co_ci_u32_e64 v17, null, v17, v30, s10
    dd 0xd5207c05, 0x00324f09    ; 03fa8: v_add_co_ci_u32_e64 v5, null, v9, v39, s12
    dd 0xd5207c1a, 0x003a511b    ; 03fb0: v_add_co_ci_u32_e64 v26, null, v27, v40, s14
    dd 0xd5207c09, 0x0042530d    ; 03fb8: v_add_co_ci_u32_e64 v9, null, v13, v41, s16
    dd 0xd5207c15, 0x00465515    ; 03fc0: v_add_co_ci_u32_e64 v21, null, v21, v42, s17
    dd 0xd5207c0d, 0x004e5711    ; 03fc8: v_add_co_ci_u32_e64 v13, null, v17, v43, s19
    dd 0xbf870194    ; 03fd0: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd5207c11, 0x0056591a    ; 03fd4: v_add_co_ci_u32_e64 v17, null, v26, v44, s21
    dd 0xd5207c15, 0x005a5f15    ; 03fdc: v_add_co_ci_u32_e64 v21, null, v21, v47, s22
    dd 0xbf880f9f    ; 03fe4: s_wait_alu depctr_va_vdst(0)
    dd 0x7e3402fa, 0xff016316    ; 03fe8: v_mov_b32_dpp v26, v22 row_xmask:3 row_mask:0xf bank_mask:0xf
    dd 0x7e3602fa, 0xff016312    ; 03ff0: v_mov_b32_dpp v27, v18 row_xmask:3 row_mask:0xf bank_mask:0xf
    dd 0x7e3c02fa, 0xff01630e    ; 03ff8: v_mov_b32_dpp v30, v14 row_xmask:3 row_mask:0xf bank_mask:0xf
    dd 0x7e4e02fa, 0xff01630a    ; 04000: v_mov_b32_dpp v39, v10 row_xmask:3 row_mask:0xf bank_mask:0xf
    dd 0x7e5002fa, 0xff016306    ; 04008: v_mov_b32_dpp v40, v6 row_xmask:3 row_mask:0xf bank_mask:0xf
    dd 0x7e5202fa, 0xff016302    ; 04010: v_mov_b32_dpp v41, v2 row_xmask:3 row_mask:0xf bank_mask:0xf
    dd 0x7c22351d    ; 04018: v_cmp_lt_f32_e32 vcc_lo, v29, v26
    dd 0xd4110002, 0x0202351f    ; 0401c: v_cmp_lt_f32_e64 s2, v31, v26
    dd 0xd4110003, 0x02023519    ; 04024: v_cmp_lt_f32_e64 s3, v25, v26
    dd 0xd4110004, 0x02023521    ; 0402c: v_cmp_lt_f32_e64 s4, v33, v26
    dd 0xd4110006, 0x02023523    ; 04034: v_cmp_lt_f32_e64 s6, v35, v26
    dd 0xd4110007, 0x02023525    ; 0403c: v_cmp_lt_f32_e64 s7, v37, v26
    dd 0xd4110008, 0x0202371d    ; 04044: v_cmp_lt_f32_e64 s8, v29, v27
    dd 0xd4110009, 0x0202371f    ; 0404c: v_cmp_lt_f32_e64 s9, v31, v27
    dd 0xd411000a, 0x02023719    ; 04054: v_cmp_lt_f32_e64 s10, v25, v27
    dd 0xd411000b, 0x02023721    ; 0405c: v_cmp_lt_f32_e64 s11, v33, v27
    dd 0xd411000c, 0x02023723    ; 04064: v_cmp_lt_f32_e64 s12, v35, v27
    dd 0xd411000d, 0x02023d1d    ; 0406c: v_cmp_lt_f32_e64 s13, v29, v30
    dd 0xd411000e, 0x02023d1f    ; 04074: v_cmp_lt_f32_e64 s14, v31, v30
    dd 0xd411000f, 0x02023d19    ; 0407c: v_cmp_lt_f32_e64 s15, v25, v30
    dd 0xd4110010, 0x02023d21    ; 04084: v_cmp_lt_f32_e64 s16, v33, v30
    dd 0xd4110011, 0x02024f1d    ; 0408c: v_cmp_lt_f32_e64 s17, v29, v39
    dd 0xd4110012, 0x02024f1f    ; 04094: v_cmp_lt_f32_e64 s18, v31, v39
    dd 0xd4110013, 0x02024f19    ; 0409c: v_cmp_lt_f32_e64 s19, v25, v39
    dd 0xd4110014, 0x0202511d    ; 040a4: v_cmp_lt_f32_e64 s20, v29, v40
    dd 0xd4110015, 0x0202511f    ; 040ac: v_cmp_lt_f32_e64 s21, v31, v40
    dd 0xd4110016, 0x0202531d    ; 040b4: v_cmp_lt_f32_e64 s22, v29, v41
    dd 0xd5010019, 0x01a90280    ; 040bc: v_cndmask_b32_e64 v25, 0, 1, vcc_lo
    dd 0xd5207c11, 0x000a2280    ; 040c4: v_add_co_ci_u32_e64 v17, null, 0, v17, s2
    dd 0xd501001a, 0x000d0280    ; 040cc: v_cndmask_b32_e64 v26, 0, 1, s3
    dd 0xd5207c09, 0x00121280    ; 040d4: v_add_co_ci_u32_e64 v9, null, 0, v9, s4
    dd 0xd501001b, 0x00190280    ; 040dc: v_cndmask_b32_e64 v27, 0, 1, s6
    dd 0xd5207c01, 0x001e0280    ; 040e4: v_add_co_ci_u32_e64 v1, null, 0, v1, s7
    dd 0xd501001d, 0x00250280    ; 040ec: v_cndmask_b32_e64 v29, 0, 1, s9
    dd 0xd501001e, 0x002d0280    ; 040f4: v_cndmask_b32_e64 v30, 0, 1, s11
    dd 0xd501001f, 0x00350280    ; 040fc: v_cndmask_b32_e64 v31, 0, 1, s13
    dd 0xd5010021, 0x003d0280    ; 04104: v_cndmask_b32_e64 v33, 0, 1, s15
    dd 0xd5010023, 0x00490280    ; 0410c: v_cndmask_b32_e64 v35, 0, 1, s18
    dd 0xd5010025, 0x00510280    ; 04114: v_cndmask_b32_e64 v37, 0, 1, s20
    dd 0xd5207c15, 0x00223315    ; 0411c: v_add_co_ci_u32_e64 v21, null, v21, v25, s8
    dd 0xd5207c0d, 0x002a350d    ; 04124: v_add_co_ci_u32_e64 v13, null, v13, v26, s10
    dd 0xd5207c05, 0x00323705    ; 0412c: v_add_co_ci_u32_e64 v5, null, v5, v27, s12
    dd 0xd5207c11, 0x003a3b11    ; 04134: v_add_co_ci_u32_e64 v17, null, v17, v29, s14
    dd 0xd5207c09, 0x00423d09    ; 0413c: v_add_co_ci_u32_e64 v9, null, v9, v30, s16
    dd 0xd5207c15, 0x00463f15    ; 04144: v_add_co_ci_u32_e64 v21, null, v21, v31, s17
    dd 0xd5207c0d, 0x004e430d    ; 0414c: v_add_co_ci_u32_e64 v13, null, v13, v33, s19
    dd 0xbf870194    ; 04154: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd5207c11, 0x00564711    ; 04158: v_add_co_ci_u32_e64 v17, null, v17, v35, s21
    dd 0xd5207c15, 0x005a4b15    ; 04160: v_add_co_ci_u32_e64 v21, null, v21, v37, s22
    dd 0xbf880f9f    ; 04168: s_wait_alu depctr_va_vdst(0)
    dd 0x7e3202fa, 0xff016416    ; 0416c: v_mov_b32_dpp v25, v22 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0x7e3402fa, 0xff016412    ; 04174: v_mov_b32_dpp v26, v18 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0x7e3602fa, 0xff01640e    ; 0417c: v_mov_b32_dpp v27, v14 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0x7e3a02fa, 0xff01640a    ; 04184: v_mov_b32_dpp v29, v10 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0x7e3c02fa, 0xff016406    ; 0418c: v_mov_b32_dpp v30, v6 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0x7e3e02fa, 0xff016402    ; 04194: v_mov_b32_dpp v31, v2 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0x7c22332e    ; 0419c: v_cmp_lt_f32_e32 vcc_lo, v46, v25
    dd 0xd4110002, 0x0202332d    ; 041a0: v_cmp_lt_f32_e64 s2, v45, v25
    dd 0xd4110003, 0x02023320    ; 041a8: v_cmp_lt_f32_e64 s3, v32, v25
    dd 0xd4110004, 0x02023322    ; 041b0: v_cmp_lt_f32_e64 s4, v34, v25
    dd 0xd4110006, 0x02023324    ; 041b8: v_cmp_lt_f32_e64 s6, v36, v25
    dd 0xd4110007, 0x02023326    ; 041c0: v_cmp_lt_f32_e64 s7, v38, v25
    dd 0xd4110008, 0x0202352e    ; 041c8: v_cmp_lt_f32_e64 s8, v46, v26
    dd 0xd4110009, 0x0202352d    ; 041d0: v_cmp_lt_f32_e64 s9, v45, v26
    dd 0xd411000a, 0x02023520    ; 041d8: v_cmp_lt_f32_e64 s10, v32, v26
    dd 0xd411000b, 0x02023522    ; 041e0: v_cmp_lt_f32_e64 s11, v34, v26
    dd 0xd411000c, 0x02023524    ; 041e8: v_cmp_lt_f32_e64 s12, v36, v26
    dd 0xd411000d, 0x0202372e    ; 041f0: v_cmp_lt_f32_e64 s13, v46, v27
    dd 0xd411000e, 0x0202372d    ; 041f8: v_cmp_lt_f32_e64 s14, v45, v27
    dd 0xd411000f, 0x02023720    ; 04200: v_cmp_lt_f32_e64 s15, v32, v27
    dd 0xd4110010, 0x02023722    ; 04208: v_cmp_lt_f32_e64 s16, v34, v27
    dd 0xd4110011, 0x02023b2e    ; 04210: v_cmp_lt_f32_e64 s17, v46, v29
    dd 0xd4110012, 0x02023b2d    ; 04218: v_cmp_lt_f32_e64 s18, v45, v29
    dd 0xd4110013, 0x02023b20    ; 04220: v_cmp_lt_f32_e64 s19, v32, v29
    dd 0xd4110014, 0x02023d2e    ; 04228: v_cmp_lt_f32_e64 s20, v46, v30
    dd 0xd4110015, 0x02023d2d    ; 04230: v_cmp_lt_f32_e64 s21, v45, v30
    dd 0xd4110016, 0x02023f2e    ; 04238: v_cmp_lt_f32_e64 s22, v46, v31
    dd 0xd5010019, 0x01a90280    ; 04240: v_cndmask_b32_e64 v25, 0, 1, vcc_lo
    dd 0xd5207c11, 0x000a2280    ; 04248: v_add_co_ci_u32_e64 v17, null, 0, v17, s2
    dd 0xd501001a, 0x000d0280    ; 04250: v_cndmask_b32_e64 v26, 0, 1, s3
    dd 0xd5207c09, 0x00121280    ; 04258: v_add_co_ci_u32_e64 v9, null, 0, v9, s4
    dd 0xd501001b, 0x00190280    ; 04260: v_cndmask_b32_e64 v27, 0, 1, s6
    dd 0xd5207c01, 0x001e0280    ; 04268: v_add_co_ci_u32_e64 v1, null, 0, v1, s7
    dd 0xd501001d, 0x00250280    ; 04270: v_cndmask_b32_e64 v29, 0, 1, s9
    dd 0xd501001e, 0x002d0280    ; 04278: v_cndmask_b32_e64 v30, 0, 1, s11
    dd 0xd501001f, 0x00350280    ; 04280: v_cndmask_b32_e64 v31, 0, 1, s13
    dd 0xd5010021, 0x003d0280    ; 04288: v_cndmask_b32_e64 v33, 0, 1, s15
    dd 0xd5010023, 0x00490280    ; 04290: v_cndmask_b32_e64 v35, 0, 1, s18
    dd 0xd5010025, 0x00510280    ; 04298: v_cndmask_b32_e64 v37, 0, 1, s20
    dd 0xd5207c15, 0x00223315    ; 042a0: v_add_co_ci_u32_e64 v21, null, v21, v25, s8
    dd 0xd5207c0d, 0x002a350d    ; 042a8: v_add_co_ci_u32_e64 v13, null, v13, v26, s10
    dd 0xd5207c05, 0x00323705    ; 042b0: v_add_co_ci_u32_e64 v5, null, v5, v27, s12
    dd 0xd5207c11, 0x003a3b11    ; 042b8: v_add_co_ci_u32_e64 v17, null, v17, v29, s14
    dd 0xd5207c09, 0x00423d09    ; 042c0: v_add_co_ci_u32_e64 v9, null, v9, v30, s16
    dd 0xd5207c15, 0x00463f15    ; 042c8: v_add_co_ci_u32_e64 v21, null, v21, v31, s17
    dd 0xd5207c0d, 0x004e430d    ; 042d0: v_add_co_ci_u32_e64 v13, null, v13, v33, s19
    dd 0xbf870194    ; 042d8: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd5207c11, 0x00564711    ; 042dc: v_add_co_ci_u32_e64 v17, null, v17, v35, s21
    dd 0xd5207c15, 0x005a4b15    ; 042e4: v_add_co_ci_u32_e64 v21, null, v21, v37, s22
    dd 0xbf880f9f    ; 042ec: s_wait_alu depctr_va_vdst(0)
    dd 0x7e3202fa, 0xff016516    ; 042f0: v_mov_b32_dpp v25, v22 row_xmask:5 row_mask:0xf bank_mask:0xf
    dd 0x7e3402fa, 0xff016512    ; 042f8: v_mov_b32_dpp v26, v18 row_xmask:5 row_mask:0xf bank_mask:0xf
    dd 0x7e3602fa, 0xff01650e    ; 04300: v_mov_b32_dpp v27, v14 row_xmask:5 row_mask:0xf bank_mask:0xf
    dd 0x7e3a02fa, 0xff01650a    ; 04308: v_mov_b32_dpp v29, v10 row_xmask:5 row_mask:0xf bank_mask:0xf
    dd 0x7e3c02fa, 0xff016506    ; 04310: v_mov_b32_dpp v30, v6 row_xmask:5 row_mask:0xf bank_mask:0xf
    dd 0x7e3e02fa, 0xff016502    ; 04318: v_mov_b32_dpp v31, v2 row_xmask:5 row_mask:0xf bank_mask:0xf
    dd 0x7c22332e    ; 04320: v_cmp_lt_f32_e32 vcc_lo, v46, v25
    dd 0xd4110002, 0x0202332d    ; 04324: v_cmp_lt_f32_e64 s2, v45, v25
    dd 0xd4110003, 0x02023320    ; 0432c: v_cmp_lt_f32_e64 s3, v32, v25
    dd 0xd4110004, 0x02023322    ; 04334: v_cmp_lt_f32_e64 s4, v34, v25
    dd 0xd4110006, 0x02023324    ; 0433c: v_cmp_lt_f32_e64 s6, v36, v25
    dd 0xd4110007, 0x02023326    ; 04344: v_cmp_lt_f32_e64 s7, v38, v25
    dd 0xd4110008, 0x0202352e    ; 0434c: v_cmp_lt_f32_e64 s8, v46, v26
    dd 0xd4110009, 0x0202352d    ; 04354: v_cmp_lt_f32_e64 s9, v45, v26
    dd 0xd411000a, 0x02023520    ; 0435c: v_cmp_lt_f32_e64 s10, v32, v26
    dd 0xd411000b, 0x02023522    ; 04364: v_cmp_lt_f32_e64 s11, v34, v26
    dd 0xd411000c, 0x02023524    ; 0436c: v_cmp_lt_f32_e64 s12, v36, v26
    dd 0xd411000d, 0x0202372e    ; 04374: v_cmp_lt_f32_e64 s13, v46, v27
    dd 0xd411000e, 0x0202372d    ; 0437c: v_cmp_lt_f32_e64 s14, v45, v27
    dd 0xd411000f, 0x02023720    ; 04384: v_cmp_lt_f32_e64 s15, v32, v27
    dd 0xd4110010, 0x02023722    ; 0438c: v_cmp_lt_f32_e64 s16, v34, v27
    dd 0xd4110011, 0x02023b2e    ; 04394: v_cmp_lt_f32_e64 s17, v46, v29
    dd 0xd4110012, 0x02023b2d    ; 0439c: v_cmp_lt_f32_e64 s18, v45, v29
    dd 0xd4110013, 0x02023b20    ; 043a4: v_cmp_lt_f32_e64 s19, v32, v29
    dd 0xd4110014, 0x02023d2e    ; 043ac: v_cmp_lt_f32_e64 s20, v46, v30
    dd 0xd4110015, 0x02023d2d    ; 043b4: v_cmp_lt_f32_e64 s21, v45, v30
    dd 0xd4110016, 0x02023f2e    ; 043bc: v_cmp_lt_f32_e64 s22, v46, v31
    dd 0xd5010019, 0x01a90280    ; 043c4: v_cndmask_b32_e64 v25, 0, 1, vcc_lo
    dd 0xd5207c11, 0x000a2280    ; 043cc: v_add_co_ci_u32_e64 v17, null, 0, v17, s2
    dd 0xd501001a, 0x000d0280    ; 043d4: v_cndmask_b32_e64 v26, 0, 1, s3
    dd 0xd5207c09, 0x00121280    ; 043dc: v_add_co_ci_u32_e64 v9, null, 0, v9, s4
    dd 0xd501001b, 0x00190280    ; 043e4: v_cndmask_b32_e64 v27, 0, 1, s6
    dd 0xd5207c01, 0x001e0280    ; 043ec: v_add_co_ci_u32_e64 v1, null, 0, v1, s7
    dd 0xd501001d, 0x00250280    ; 043f4: v_cndmask_b32_e64 v29, 0, 1, s9
    dd 0xd501001e, 0x002d0280    ; 043fc: v_cndmask_b32_e64 v30, 0, 1, s11
    dd 0xd501001f, 0x00350280    ; 04404: v_cndmask_b32_e64 v31, 0, 1, s13
    dd 0xd5010021, 0x003d0280    ; 0440c: v_cndmask_b32_e64 v33, 0, 1, s15
    dd 0xd5010023, 0x00490280    ; 04414: v_cndmask_b32_e64 v35, 0, 1, s18
    dd 0xd5010025, 0x00510280    ; 0441c: v_cndmask_b32_e64 v37, 0, 1, s20
    dd 0xd5207c15, 0x00223315    ; 04424: v_add_co_ci_u32_e64 v21, null, v21, v25, s8
    dd 0xd5207c0d, 0x002a350d    ; 0442c: v_add_co_ci_u32_e64 v13, null, v13, v26, s10
    dd 0xd5207c05, 0x00323705    ; 04434: v_add_co_ci_u32_e64 v5, null, v5, v27, s12
    dd 0xd5207c11, 0x003a3b11    ; 0443c: v_add_co_ci_u32_e64 v17, null, v17, v29, s14
    dd 0xd5207c09, 0x00423d09    ; 04444: v_add_co_ci_u32_e64 v9, null, v9, v30, s16
    dd 0xd5207c15, 0x00463f15    ; 0444c: v_add_co_ci_u32_e64 v21, null, v21, v31, s17
    dd 0xd5207c0d, 0x004e430d    ; 04454: v_add_co_ci_u32_e64 v13, null, v13, v33, s19
    dd 0xbf870194    ; 0445c: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd5207c11, 0x00564711    ; 04460: v_add_co_ci_u32_e64 v17, null, v17, v35, s21
    dd 0xd5207c15, 0x005a4b15    ; 04468: v_add_co_ci_u32_e64 v21, null, v21, v37, s22
    dd 0xbf880f9f    ; 04470: s_wait_alu depctr_va_vdst(0)
    dd 0x7e3202fa, 0xff016616    ; 04474: v_mov_b32_dpp v25, v22 row_xmask:6 row_mask:0xf bank_mask:0xf
    dd 0x7e3402fa, 0xff016612    ; 0447c: v_mov_b32_dpp v26, v18 row_xmask:6 row_mask:0xf bank_mask:0xf
    dd 0x7e3602fa, 0xff01660e    ; 04484: v_mov_b32_dpp v27, v14 row_xmask:6 row_mask:0xf bank_mask:0xf
    dd 0x7e3a02fa, 0xff01660a    ; 0448c: v_mov_b32_dpp v29, v10 row_xmask:6 row_mask:0xf bank_mask:0xf
    dd 0x7e3c02fa, 0xff016606    ; 04494: v_mov_b32_dpp v30, v6 row_xmask:6 row_mask:0xf bank_mask:0xf
    dd 0x7e3e02fa, 0xff016602    ; 0449c: v_mov_b32_dpp v31, v2 row_xmask:6 row_mask:0xf bank_mask:0xf
    dd 0x7c22332e    ; 044a4: v_cmp_lt_f32_e32 vcc_lo, v46, v25
    dd 0xd4110002, 0x0202332d    ; 044a8: v_cmp_lt_f32_e64 s2, v45, v25
    dd 0xd4110003, 0x02023320    ; 044b0: v_cmp_lt_f32_e64 s3, v32, v25
    dd 0xd4110004, 0x02023322    ; 044b8: v_cmp_lt_f32_e64 s4, v34, v25
    dd 0xd4110006, 0x02023324    ; 044c0: v_cmp_lt_f32_e64 s6, v36, v25
    dd 0xd4110007, 0x02023326    ; 044c8: v_cmp_lt_f32_e64 s7, v38, v25
    dd 0xd4110008, 0x0202352e    ; 044d0: v_cmp_lt_f32_e64 s8, v46, v26
    dd 0xd4110009, 0x0202352d    ; 044d8: v_cmp_lt_f32_e64 s9, v45, v26
    dd 0xd411000a, 0x02023520    ; 044e0: v_cmp_lt_f32_e64 s10, v32, v26
    dd 0xd411000b, 0x02023522    ; 044e8: v_cmp_lt_f32_e64 s11, v34, v26
    dd 0xd411000c, 0x02023524    ; 044f0: v_cmp_lt_f32_e64 s12, v36, v26
    dd 0xd411000d, 0x0202372e    ; 044f8: v_cmp_lt_f32_e64 s13, v46, v27
    dd 0xd411000e, 0x0202372d    ; 04500: v_cmp_lt_f32_e64 s14, v45, v27
    dd 0xd411000f, 0x02023720    ; 04508: v_cmp_lt_f32_e64 s15, v32, v27
    dd 0xd4110010, 0x02023722    ; 04510: v_cmp_lt_f32_e64 s16, v34, v27
    dd 0xd4110011, 0x02023b2e    ; 04518: v_cmp_lt_f32_e64 s17, v46, v29
    dd 0xd4110012, 0x02023b2d    ; 04520: v_cmp_lt_f32_e64 s18, v45, v29
    dd 0xd4110013, 0x02023b20    ; 04528: v_cmp_lt_f32_e64 s19, v32, v29
    dd 0xd4110014, 0x02023d2e    ; 04530: v_cmp_lt_f32_e64 s20, v46, v30
    dd 0xd4110015, 0x02023d2d    ; 04538: v_cmp_lt_f32_e64 s21, v45, v30
    dd 0xd4110016, 0x02023f2e    ; 04540: v_cmp_lt_f32_e64 s22, v46, v31
    dd 0xd5010019, 0x01a90280    ; 04548: v_cndmask_b32_e64 v25, 0, 1, vcc_lo
    dd 0xd5207c11, 0x000a2280    ; 04550: v_add_co_ci_u32_e64 v17, null, 0, v17, s2
    dd 0xd501001a, 0x000d0280    ; 04558: v_cndmask_b32_e64 v26, 0, 1, s3
    dd 0xd5207c09, 0x00121280    ; 04560: v_add_co_ci_u32_e64 v9, null, 0, v9, s4
    dd 0xd501001b, 0x00190280    ; 04568: v_cndmask_b32_e64 v27, 0, 1, s6
    dd 0xd5207c01, 0x001e0280    ; 04570: v_add_co_ci_u32_e64 v1, null, 0, v1, s7
    dd 0xd501001d, 0x00250280    ; 04578: v_cndmask_b32_e64 v29, 0, 1, s9
    dd 0xd501001e, 0x002d0280    ; 04580: v_cndmask_b32_e64 v30, 0, 1, s11
    dd 0xd501001f, 0x00350280    ; 04588: v_cndmask_b32_e64 v31, 0, 1, s13
    dd 0xd5010021, 0x003d0280    ; 04590: v_cndmask_b32_e64 v33, 0, 1, s15
    dd 0xd5010023, 0x00490280    ; 04598: v_cndmask_b32_e64 v35, 0, 1, s18
    dd 0xd5010025, 0x00510280    ; 045a0: v_cndmask_b32_e64 v37, 0, 1, s20
    dd 0xd5207c15, 0x00223315    ; 045a8: v_add_co_ci_u32_e64 v21, null, v21, v25, s8
    dd 0xd5207c0d, 0x002a350d    ; 045b0: v_add_co_ci_u32_e64 v13, null, v13, v26, s10
    dd 0xd5207c05, 0x00323705    ; 045b8: v_add_co_ci_u32_e64 v5, null, v5, v27, s12
    dd 0xd5207c11, 0x003a3b11    ; 045c0: v_add_co_ci_u32_e64 v17, null, v17, v29, s14
    dd 0xd5207c09, 0x00423d09    ; 045c8: v_add_co_ci_u32_e64 v9, null, v9, v30, s16
    dd 0xd5207c15, 0x00463f15    ; 045d0: v_add_co_ci_u32_e64 v21, null, v21, v31, s17
    dd 0xd5207c0d, 0x004e430d    ; 045d8: v_add_co_ci_u32_e64 v13, null, v13, v33, s19
    dd 0xbf870194    ; 045e0: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd5207c11, 0x00564711    ; 045e4: v_add_co_ci_u32_e64 v17, null, v17, v35, s21
    dd 0xd5207c15, 0x005a4b15    ; 045ec: v_add_co_ci_u32_e64 v21, null, v21, v37, s22
    dd 0xbf880f9f    ; 045f4: s_wait_alu depctr_va_vdst(0)
    dd 0x7e2c02fa, 0xff016716    ; 045f8: v_mov_b32_dpp v22, v22 row_xmask:7 row_mask:0xf bank_mask:0xf
    dd 0x7e2402fa, 0xff016712    ; 04600: v_mov_b32_dpp v18, v18 row_xmask:7 row_mask:0xf bank_mask:0xf
    dd 0x7e1c02fa, 0xff01670e    ; 04608: v_mov_b32_dpp v14, v14 row_xmask:7 row_mask:0xf bank_mask:0xf
    dd 0x7e1402fa, 0xff01670a    ; 04610: v_mov_b32_dpp v10, v10 row_xmask:7 row_mask:0xf bank_mask:0xf
    dd 0x7e0c02fa, 0xff016706    ; 04618: v_mov_b32_dpp v6, v6 row_xmask:7 row_mask:0xf bank_mask:0xf
    dd 0x7e0402fa, 0xff016702    ; 04620: v_mov_b32_dpp v2, v2 row_xmask:7 row_mask:0xf bank_mask:0xf
    dd 0x7c222d2e    ; 04628: v_cmp_lt_f32_e32 vcc_lo, v46, v22
    dd 0xd4110002, 0x02022d2d    ; 0462c: v_cmp_lt_f32_e64 s2, v45, v22
    dd 0xd4110003, 0x02022d20    ; 04634: v_cmp_lt_f32_e64 s3, v32, v22
    dd 0xd4110004, 0x02022d22    ; 0463c: v_cmp_lt_f32_e64 s4, v34, v22
    dd 0xd4110006, 0x02022d24    ; 04644: v_cmp_lt_f32_e64 s6, v36, v22
    dd 0xd4110007, 0x02022d26    ; 0464c: v_cmp_lt_f32_e64 s7, v38, v22
    dd 0xd4110008, 0x0202252e    ; 04654: v_cmp_lt_f32_e64 s8, v46, v18
    dd 0xd4110009, 0x0202252d    ; 0465c: v_cmp_lt_f32_e64 s9, v45, v18
    dd 0xd411000a, 0x02022520    ; 04664: v_cmp_lt_f32_e64 s10, v32, v18
    dd 0xd411000b, 0x02022522    ; 0466c: v_cmp_lt_f32_e64 s11, v34, v18
    dd 0xd411000c, 0x02022524    ; 04674: v_cmp_lt_f32_e64 s12, v36, v18
    dd 0xd411000d, 0x02021d2e    ; 0467c: v_cmp_lt_f32_e64 s13, v46, v14
    dd 0xd411000e, 0x02021d2d    ; 04684: v_cmp_lt_f32_e64 s14, v45, v14
    dd 0xd411000f, 0x02021d20    ; 0468c: v_cmp_lt_f32_e64 s15, v32, v14
    dd 0xd4110010, 0x02021d22    ; 04694: v_cmp_lt_f32_e64 s16, v34, v14
    dd 0xd4110011, 0x0202152e    ; 0469c: v_cmp_lt_f32_e64 s17, v46, v10
    dd 0xd4110012, 0x0202152d    ; 046a4: v_cmp_lt_f32_e64 s18, v45, v10
    dd 0xd4110013, 0x02021520    ; 046ac: v_cmp_lt_f32_e64 s19, v32, v10
    dd 0xd4110014, 0x02020d2e    ; 046b4: v_cmp_lt_f32_e64 s20, v46, v6
    dd 0xd4110015, 0x0202052e    ; 046bc: v_cmp_lt_f32_e64 s21, v46, v2
    dd 0xd4110016, 0x02020d2d    ; 046c4: v_cmp_lt_f32_e64 s22, v45, v6
    dd 0xd5010002, 0x01a90280    ; 046cc: v_cndmask_b32_e64 v2, 0, 1, vcc_lo
    dd 0xd5207c06, 0x000a2280    ; 046d4: v_add_co_ci_u32_e64 v6, null, 0, v17, s2
    dd 0xd501000a, 0x000d0280    ; 046dc: v_cndmask_b32_e64 v10, 0, 1, s3
    dd 0xd5207c09, 0x00121280    ; 046e4: v_add_co_ci_u32_e64 v9, null, 0, v9, s4
    dd 0xd501000e, 0x00190280    ; 046ec: v_cndmask_b32_e64 v14, 0, 1, s6
    dd 0xd5207c01, 0x001e0280    ; 046f4: v_add_co_ci_u32_e64 v1, null, 0, v1, s7
    dd 0xd5010011, 0x00250280    ; 046fc: v_cndmask_b32_e64 v17, 0, 1, s9
    dd 0xd5010012, 0x002d0280    ; 04704: v_cndmask_b32_e64 v18, 0, 1, s11
    dd 0xd5010016, 0x00350280    ; 0470c: v_cndmask_b32_e64 v22, 0, 1, s13
    dd 0xd5010019, 0x003d0280    ; 04714: v_cndmask_b32_e64 v25, 0, 1, s15
    dd 0xd501001a, 0x00490280    ; 0471c: v_cndmask_b32_e64 v26, 0, 1, s18
    dd 0xd501001b, 0x00510280    ; 04724: v_cndmask_b32_e64 v27, 0, 1, s20
    dd 0xd5207c15, 0x00220515    ; 0472c: v_add_co_ci_u32_e64 v21, null, v21, v2, s8
    dd 0xd5207c0a, 0x002a150d    ; 04734: v_add_co_ci_u32_e64 v10, null, v13, v10, s10
    dd 0xd5207c02, 0x00321d05    ; 0473c: v_add_co_ci_u32_e64 v2, null, v5, v14, s12
    dd 0xd5207c0d, 0x003a2306    ; 04744: v_add_co_ci_u32_e64 v13, null, v6, v17, s14
    dd 0xd5207c05, 0x00422509    ; 0474c: v_add_co_ci_u32_e64 v5, null, v9, v18, s16
    dd 0xd5207c0e, 0x00462d15    ; 04754: v_add_co_ci_u32_e64 v14, null, v21, v22, s17
    dd 0xd5207c06, 0x004e330a    ; 0475c: v_add_co_ci_u32_e64 v6, null, v10, v25, s19
    dd 0xbf870194    ; 04764: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd5207c09, 0x005a350d    ; 04768: v_add_co_ci_u32_e64 v9, null, v13, v26, s22
    dd 0xd5207c0a, 0x0056370e    ; 04770: v_add_co_ci_u32_e64 v10, null, v14, v27, s21
    dd 0xbf880f9f    ; 04778: s_wait_alu depctr_va_vdst(0)
    dd 0xbe822001    ; 0477c: s_and_saveexec_b32 s2, s1
    dd 0xbfa50079    ; 04780: s_cbranch_execz 121
    dd 0xd646000e, 0x03fd0b1c, 0x00013610    ; 04784: v_lshl_add_u32 v14, v28, 5, 0x13610
    dd 0xd518000d, 0x0201031c    ; 04790: v_lshlrev_b32_e64 v13, v28, 1
    dd 0xbe81007e    ; 04798: s_mov_b32 s1, exec_lo
    dd 0x7d981486    ; 0479c: v_cmpx_gt_u32_e32 6, v10
    dd 0xbfa5000e    ; 047a0: s_cbranch_execz 14
    dd 0x30223082    ; 047a4: v_lshlrev_b32_e32 v17, 2, v24
    dd 0xd646000a, 0x0439050a    ; 047a8: v_lshl_add_u32 v10, v10, 2, v14
    dd 0xbf880f9f    ; 047b0: s_wait_alu depctr_va_vdst(0)
    dd 0xd8340000, 0x0000180a    ; 047b4: ds_store_b32 v10, v24
    dd 0xbf88ff83    ; 047bc: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a1414ff, 0xfffffc00    ; 047c0: v_add_nc_u32_e32 v10, 0xfffffc00, v10
    dd 0xbf880f9f    ; 047c8: s_wait_alu depctr_va_vdst(0)
    dd 0xd8340000, 0x0000170a    ; 047cc: ds_store_b32 v10, v23
    dd 0xd828c000, 0x00000d11    ; 047d4: ds_or_b32 v17, v13 offset:49152
    dd 0x8c7e017e    ; 047dc: s_or_b32 exec_lo, exec_lo, s1
    dd 0xbf870009    ; 047e0: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe81007e    ; 047e4: s_mov_b32 s1, exec_lo
    dd 0x7d981286    ; 047e8: v_cmpx_gt_u32_e32 6, v9
    dd 0xbfa5000f    ; 047ec: s_cbranch_execz 15
    dd 0xbf88ff87    ; 047f0: s_wait_alu depctr_vm_vsrc(1)
    dd 0x30142882    ; 047f4: v_lshlrev_b32_e32 v10, 2, v20
    dd 0xd6460009, 0x04390509    ; 047f8: v_lshl_add_u32 v9, v9, 2, v14
    dd 0xbf880f9f    ; 04800: s_wait_alu depctr_va_vdst(0)
    dd 0xd8340000, 0x00001409    ; 04804: ds_store_b32 v9, v20
    dd 0xbf88ff83    ; 0480c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a1212ff, 0xfffffc00    ; 04810: v_add_nc_u32_e32 v9, 0xfffffc00, v9
    dd 0xbf880f9f    ; 04818: s_wait_alu depctr_va_vdst(0)
    dd 0xd8340000, 0x00001309    ; 0481c: ds_store_b32 v9, v19
    dd 0xd828c000, 0x00000d0a    ; 04824: ds_or_b32 v10, v13 offset:49152
    dd 0x8c7e017e    ; 0482c: s_or_b32 exec_lo, exec_lo, s1
    dd 0xbf870009    ; 04830: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe81007e    ; 04834: s_mov_b32 s1, exec_lo
    dd 0x7d980c86    ; 04838: v_cmpx_gt_u32_e32 6, v6
    dd 0xbfa5000f    ; 0483c: s_cbranch_execz 15
    dd 0xbf88ff87    ; 04840: s_wait_alu depctr_vm_vsrc(1)
    dd 0x30122082    ; 04844: v_lshlrev_b32_e32 v9, 2, v16
    dd 0xd6460006, 0x04390506    ; 04848: v_lshl_add_u32 v6, v6, 2, v14
    dd 0xbf880f9f    ; 04850: s_wait_alu depctr_va_vdst(0)
    dd 0xd8340000, 0x00001006    ; 04854: ds_store_b32 v6, v16
    dd 0xbf88ff83    ; 0485c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a0c0cff, 0xfffffc00    ; 04860: v_add_nc_u32_e32 v6, 0xfffffc00, v6
    dd 0xbf880f9f    ; 04868: s_wait_alu depctr_va_vdst(0)
    dd 0xd8340000, 0x00000f06    ; 0486c: ds_store_b32 v6, v15
    dd 0xd828c000, 0x00000d09    ; 04874: ds_or_b32 v9, v13 offset:49152
    dd 0x8c7e017e    ; 0487c: s_or_b32 exec_lo, exec_lo, s1
    dd 0xbf870009    ; 04880: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe81007e    ; 04884: s_mov_b32 s1, exec_lo
    dd 0x7d980a86    ; 04888: v_cmpx_gt_u32_e32 6, v5
    dd 0xbfa5000f    ; 0488c: s_cbranch_execz 15
    dd 0xbf88ff87    ; 04890: s_wait_alu depctr_vm_vsrc(1)
    dd 0x300c1882    ; 04894: v_lshlrev_b32_e32 v6, 2, v12
    dd 0xd6460005, 0x04390505    ; 04898: v_lshl_add_u32 v5, v5, 2, v14
    dd 0xbf880f9f    ; 048a0: s_wait_alu depctr_va_vdst(0)
    dd 0xd8340000, 0x00000c05    ; 048a4: ds_store_b32 v5, v12
    dd 0xbf88ff83    ; 048ac: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a0a0aff, 0xfffffc00    ; 048b0: v_add_nc_u32_e32 v5, 0xfffffc00, v5
    dd 0xbf880f9f    ; 048b8: s_wait_alu depctr_va_vdst(0)
    dd 0xd8340000, 0x00000b05    ; 048bc: ds_store_b32 v5, v11
    dd 0xd828c000, 0x00000d06    ; 048c4: ds_or_b32 v6, v13 offset:49152
    dd 0x8c7e017e    ; 048cc: s_or_b32 exec_lo, exec_lo, s1
    dd 0xbf870009    ; 048d0: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe81007e    ; 048d4: s_mov_b32 s1, exec_lo
    dd 0x7d980486    ; 048d8: v_cmpx_gt_u32_e32 6, v2
    dd 0xbfa5000f    ; 048dc: s_cbranch_execz 15
    dd 0xbf88ff87    ; 048e0: s_wait_alu depctr_vm_vsrc(1)
    dd 0x300a1082    ; 048e4: v_lshlrev_b32_e32 v5, 2, v8
    dd 0xd6460002, 0x04390502    ; 048e8: v_lshl_add_u32 v2, v2, 2, v14
    dd 0xbf880f9f    ; 048f0: s_wait_alu depctr_va_vdst(0)
    dd 0xd8340000, 0x00000802    ; 048f4: ds_store_b32 v2, v8
    dd 0xbf88ff83    ; 048fc: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a0404ff, 0xfffffc00    ; 04900: v_add_nc_u32_e32 v2, 0xfffffc00, v2
    dd 0xbf880f9f    ; 04908: s_wait_alu depctr_va_vdst(0)
    dd 0xd8340000, 0x00000702    ; 0490c: ds_store_b32 v2, v7
    dd 0xd828c000, 0x00000d05    ; 04914: ds_or_b32 v5, v13 offset:49152
    dd 0x8c7e017e    ; 0491c: s_or_b32 exec_lo, exec_lo, s1
    dd 0x7c980286    ; 04920: v_cmp_gt_u32_e32 vcc_lo, 6, v1
    dd 0x8b7e6a7e    ; 04924: s_and_b32 exec_lo, exec_lo, vcc_lo
    dd 0xbfa5000f    ; 04928: s_cbranch_execz 15
    dd 0xbf88ff87    ; 0492c: s_wait_alu depctr_vm_vsrc(1)
    dd 0x30040882    ; 04930: v_lshlrev_b32_e32 v2, 2, v4
    dd 0xd6460001, 0x04390501    ; 04934: v_lshl_add_u32 v1, v1, 2, v14
    dd 0xbf880f9f    ; 0493c: s_wait_alu depctr_va_vdst(0)
    dd 0xd8340000, 0x00000401    ; 04940: ds_store_b32 v1, v4
    dd 0xbf88ff83    ; 04948: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a0202ff, 0xfffffc00    ; 0494c: v_add_nc_u32_e32 v1, 0xfffffc00, v1
    dd 0xbf880f9f    ; 04954: s_wait_alu depctr_va_vdst(0)
    dd 0xd8340000, 0x00000301    ; 04958: ds_store_b32 v1, v3
    dd 0xd828c000, 0x00000d02    ; 04960: ds_or_b32 v2, v13 offset:49152
    dd 0x8c7e027e    ; 04968: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbfc60000    ; 0496c: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 04970: s_barrier_signal -1
    dd 0xbf94ffff    ; 04974: s_barrier_wait 0xffff
    dd 0xbe81007e    ; 04978: s_mov_b32 s1, exec_lo
    dd 0x7d9800ff, 0x00000060    ; 0497c: v_cmpx_gt_u32_e32 0x60, v0
    dd 0xbfa50022    ; 04984: s_cbranch_execz 34
    dd 0xbf88ff87    ; 04988: s_wait_alu depctr_vm_vsrc(1)
    dd 0x30020084    ; 0498c: v_lshlrev_b32_e32 v1, 4, v0
    dd 0x9602ff35, 0x00000060    ; 04990: s_mul_i32 s2, s53, 0x60
    dd 0xbf870499    ; 04998: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x86039f02    ; 0499c: s_ashr_i32 s3, s2, 31
    dd 0x84828202    ; 049a0: s_lshl_b64 s[2:3], s[2:3], 2
    dd 0xbf880f83    ; 049a4: s_wait_alu depctr_va_vdst(0) depctr_vm_vsrc(0)
    dd 0xdbfcc000, 0x02000001    ; 049a8: ds_load_b128 v[2:5], v1 offset:49152
    dd 0xa9820218    ; 049b0: s_add_nc_u64 s[2:3], s[24:25], s[2:3]
    dd 0xbfc60000    ; 049b4: s_wait_dscnt 0x0
    dd 0xd71e0001, 0x02010102    ; 049b8: v_bcnt_u32_b32 v1, v2, 0
    dd 0xd71e0002, 0x02010103    ; 049c0: v_bcnt_u32_b32 v2, v3, 0
    dd 0xd71e0003, 0x02010104    ; 049c8: v_bcnt_u32_b32 v3, v4, 0
    dd 0xd71e0004, 0x02010105    ; 049d0: v_bcnt_u32_b32 v4, v5, 0
    dd 0xbf88ff83    ; 049d8: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870113    ; 049dc: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd6560001, 0x04051102    ; 049e0: v_lshl_or_b32 v1, v2, 8, v1
    dd 0xcf451090, 0x00030098, 0x03000402    ; 049e8: v_dual_lshlrev_b32 v2, 16, v3 :: v_dual_lshlrev_b32 v3, 24, v4
    dd 0xbf870001    ; 049f4: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd6580001, 0x040e0501    ; 049f8: v_or3_b32 v1, v1, v2, v3
    dd 0xbf880f9f    ; 04a00: s_wait_alu depctr_va_vdst(0)
    dd 0xee068002, 0x00890000, 0x00000000    ; 04a04: global_store_b32 v0, v1, s[2:3] scale_offset scope:SCOPE_DEV
    dd 0xbfc50000    ; 04a10: s_wait_xcnt 0x0
    dd 0x8c7e017e    ; 04a14: s_or_b32 exec_lo, exec_lo, s1
    dd 0xbf88ff83    ; 04a18: s_wait_alu depctr_vm_vsrc(0)
    dd 0xca100080, 0x02000080    ; 04a1c: v_dual_mov_b32 v2, 0 :: v_dual_mov_b32 v1, 0
    dd 0x7e1e0280    ; 04a24: v_mov_b32_e32 v15, 0
    dd 0x96288628    ; 04a28: s_mul_i32 s40, s40, 6
    dd 0xbf870009    ; 04a2c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xd4430001, 0x02020028    ; 04a30: v_cmp_le_i32_e64 s1, s40, v0
    dd 0xd4440002, 0x02020028    ; 04a38: v_cmp_gt_i32_e64 s2, s40, v0
    dd 0xbe882002    ; 04a40: s_and_saveexec_b32 s8, s2
    dd 0xbfa50057    ; 04a44: s_cbranch_execz 87
    dd 0x160200ff, 0x000000ab    ; 04a48: v_mul_u32_u24_e32 v1, 0xab, v0
    dd 0xbf870091    ; 04a50: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x3202028a    ; 04a54: v_lshrrev_b32_e32 v1, 10, v1
    dd 0xd60a0002, 0x04018d01    ; 04a58: v_mad_i32_i24 v2, v1, -6, v0
    dd 0xd6460003, 0x03fd0b01, 0x00013210    ; 04a60: v_lshl_add_u32 v3, v1, 5, 0x13210
    dd 0xbf870002    ; 04a6c: s_delay_alu instid0(VALU_DEP_2)
    dd 0x7c940481    ; 04a70: v_cmp_eq_u32_e32 vcc_lo, 1, v2
    dd 0xd44a0003, 0x02020482    ; 04a74: v_cmp_eq_u32_e64 s3, 2, v2
    dd 0xd44a0004, 0x02020483    ; 04a7c: v_cmp_eq_u32_e64 s4, 3, v2
    dd 0xd44a0006, 0x02020484    ; 04a84: v_cmp_eq_u32_e64 s6, 4, v2
    dd 0xd44a0007, 0x02020485    ; 04a8c: v_cmp_eq_u32_e64 s7, 5, v2
    dd 0xd6460002, 0x040d0502    ; 04a94: v_lshl_add_u32 v2, v2, 2, v3
    dd 0xbf886f9f    ; 04a9c: s_wait_alu depctr_va_vdst(6)
    dd 0xdbfc0000, 0x04000003    ; 04aa0: ds_load_b128 v[4:7], v3
    dd 0xdbfc0010, 0x08000003    ; 04aa8: ds_load_b128 v[8:11], v3 offset:16
    dd 0xbf880f9f    ; 04ab0: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d80400, 0x02000002    ; 04ab4: ds_load_b32 v2, v2 offset:1024
    dd 0xbfc60002    ; 04abc: s_wait_dscnt 0x2
    dd 0xbf88ff87    ; 04ac0: s_wait_alu depctr_vm_vsrc(1)
    dd 0xca480b04, 0x03040880    ; 04ac4: v_dual_cndmask_b32 v3, v4, v5 :: v_dual_add_f32 v4, 0, v4
    dd 0xbfc60000    ; 04acc: s_wait_dscnt 0x0
    dd 0x30140482    ; 04ad0: v_lshlrev_b32_e32 v10, 2, v2
    dd 0xbf8700c2    ; 04ad4: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_3) | instid1(VALU_DEP_1)
    dd 0xcf244103, 0x03060105, 0x04000403    ; 04ad8: v_dual_cndmask_b32 v3, v3, v6, s3 :: v_dual_add_f32 v4, v5, v4
    dd 0xbf880f9f    ; 04ae4: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d8c000, 0x0500000a    ; 04ae8: ds_load_b32 v5, v10 offset:49152
    dd 0xcf244103, 0x04070106, 0x04000403    ; 04af0: v_dual_cndmask_b32 v3, v3, v7, s4 :: v_dual_add_f32 v4, v6, v4
    dd 0xd5010003, 0x001a1103    ; 04afc: v_cndmask_b32_e64 v3, v3, v8, s6
    dd 0xbf870092    ; 04b04: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06080907    ; 04b08: v_add_f32_e32 v4, v7, v4
    dd 0xcf244103, 0x07090108, 0x04000403    ; 04b0c: v_dual_cndmask_b32 v3, v3, v9, s7 :: v_dual_add_f32 v4, v8, v4
    dd 0xbf870131    ; 04b18: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0x06080909    ; 04b1c: v_add_f32_e32 v4, v9, v4
    dd 0xbfc60000    ; 04b20: s_wait_dscnt 0x0
    dd 0xd6100001, 0x04050105    ; 04b24: v_bfe_u32 v1, v5, 0, v1
    dd 0x060808ff, 0x1e3ce508    ; 04b2c: v_add_f32_e32 v4, 0x1e3ce508, v4
    dd 0xbf870112    ; 04b34: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd71e0001, 0x02010101    ; 04b38: v_bcnt_u32_b32 v1, v1, 0
    dd 0xd6fc7c05, 0x040e0904    ; 04b40: v_div_scale_f32 v5, null, v4, v4, v3
    dd 0xd6fc6a06, 0x040e0903    ; 04b48: v_div_scale_f32 v6, vcc_lo, v3, v4, v3
    dd 0xbf8702a2    ; 04b50: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(TRANS32_DEP_1)
    dd 0x7e0e5505    ; 04b54: v_rcp_f32_e32 v7, v5
    dd 0x7e000000    ; 04b58: v_nop
    dd 0xd6130008, 0x23ca0f05    ; 04b5c: v_fma_f32 v8, -v5, v7, 1.0
    dd 0xbf870091    ; 04b64: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x560e0f08    ; 04b68: v_fmac_f32_e32 v7, v8, v7
    dd 0x10100f06    ; 04b6c: v_mul_f32_e32 v8, v6, v7
    dd 0xbf870091    ; 04b70: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6130009, 0x241a1105    ; 04b74: v_fma_f32 v9, -v5, v8, v6
    dd 0x56100f09    ; 04b7c: v_fmac_f32_e32 v8, v9, v7
    dd 0xbf870091    ; 04b80: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6130005, 0x241a1105    ; 04b84: v_fma_f32 v5, -v5, v8, v6
    dd 0xd6370005, 0x04220f05    ; 04b8c: v_div_fmas_f32 v5, v5, v7, v8
    dd 0xbf870091    ; 04b94: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6270003, 0x040e0905    ; 04b98: v_div_fixup_f32 v3, v5, v4, v3
    dd 0x101e0629    ; 04ba0: v_mul_f32_e32 v15, s41, v3
    dd 0x8c7e087e    ; 04ba4: s_or_b32 exec_lo, exec_lo, s8
    dd 0xbfc10000    ; 04ba8: s_wait_storecnt 0x0
    dd 0xbe804ec1    ; 04bac: s_barrier_signal -1
    dd 0x7e060500    ; 04bb0: v_readfirstlane_b32 s3, v0
    dd 0xbf089f03    ; 04bb4: s_cmp_gt_u32 s3, 31
    dd 0xbf94ffff    ; 04bb8: s_barrier_wait 0xffff
    dd 0xbfa20844    ; 04bbc: s_cbranch_scc1 2116
    dd 0xbe832005    ; 04bc0: s_and_saveexec_b32 s3, s5
    dd 0xbf870009    ; 04bc4: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8d03037e    ; 04bc8: s_xor_b32 s3, exec_lo, s3
    dd 0xbfa50005    ; 04bcc: s_cbranch_execz 5
    dd 0xbfc10000    ; 04bd0: s_wait_storecnt 0x0
    dd 0xee0ac07c, 0x00040000, 0x00000000    ; 04bd4: global_inv scope:SCOPE_SE
    dd 0xbfc00000    ; 04be0: s_wait_loadcnt 0x0
    dd 0xbe833003    ; 04be4: s_and_not1_saveexec_b32 s3, s3
    dd 0xbfa50028    ; 04be8: s_cbranch_execz 40
    dd 0x7e060280    ; 04bec: v_mov_b32_e32 v3, 0
    dd 0x81043640    ; 04bf0: s_add_co_i32 s4, s64, s54
    dd 0xbf870009    ; 04bf4: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x7e080204    ; 04bf8: v_mov_b32_e32 v4, s4
    dd 0xbf880f9f    ; 04bfc: s_wait_alu depctr_va_vdst(0)
    dd 0xee0fc02c, 0x02180004, 0x00000003    ; 04c00: global_atomic_inc_u32 v4, v3, v4, s[44:45] th:TH_ATOMIC_RETURN scope:SCOPE_DEV
    dd 0xbe85007e    ; 04c0c: s_mov_b32 s5, exec_lo
    dd 0xbfc00000    ; 04c10: s_wait_loadcnt 0x0
    dd 0xbfc50000    ; 04c14: s_wait_xcnt 0x0
    dd 0x7d9a0840    ; 04c18: v_cmpx_ne_u32_e32 s64, v4
    dd 0xbfa50010    ; 04c1c: s_cbranch_execz 16
    dd 0xbf880f83    ; 04c20: s_wait_alu depctr_va_vdst(0) depctr_vm_vsrc(0)
    dd 0xee05002c, 0x00080004, 0x00000003    ; 04c24: global_load_b32 v4, v3, s[44:45] scope:SCOPE_DEV
    dd 0xbfc00000    ; 04c30: s_wait_loadcnt 0x0
    dd 0x7c960836    ; 04c34: v_cmp_le_u32_e32 vcc_lo, s54, v4
    dd 0xbfa40009    ; 04c38: s_cbranch_vccnz 9
    dd 0x7e080280    ; 04c3c: v_mov_b32_e32 v4, 0
    dd 0xbf830000    ; 04c40: s_sleep 0
    dd 0xbf880f9f    ; 04c44: s_wait_alu depctr_va_vdst(0)
    dd 0xee05002c, 0x00080005, 0x00000004    ; 04c48: global_load_b32 v5, v4, s[44:45] scope:SCOPE_DEV
    dd 0xbfc00000    ; 04c54: s_wait_loadcnt 0x0
    dd 0x7c980a36    ; 04c58: v_cmp_gt_u32_e32 vcc_lo, s54, v5
    dd 0xbfa4fff8    ; 04c5c: s_cbranch_vccnz 65528
    dd 0x8c7e057e    ; 04c60: s_or_b32 exec_lo, exec_lo, s5
    dd 0xbfc10000    ; 04c64: s_wait_storecnt 0x0
    dd 0xee0ac07c, 0x00040000, 0x00000000    ; 04c68: global_inv scope:SCOPE_SE
    dd 0xbfc00000    ; 04c74: s_wait_loadcnt 0x0
    dd 0x7e080204    ; 04c78: v_mov_b32_e32 v4, s4
    dd 0xbf880f9f    ; 04c7c: s_wait_alu depctr_va_vdst(0)
    dd 0xee0fc02c, 0x02080000, 0x00000003    ; 04c80: global_atomic_inc_u32 v3, v4, s[44:45] scope:SCOPE_DEV
    dd 0xbfc50000    ; 04c8c: s_wait_xcnt 0x0
    dd 0x8c7e037e    ; 04c90: s_or_b32 exec_lo, exec_lo, s3
    dd 0xbf88ff83    ; 04c94: s_wait_alu depctr_vm_vsrc(0)
    dd 0x16060083    ; 04c98: v_mul_u32_u24_e32 v3, 3, v0
    dd 0xbf08ff34, 0x00000200    ; 04c9c: s_cmp_gt_u32 s52, 0x200
    dd 0xbf870001    ; 04ca4: s_delay_alu instid0(VALU_DEP_1)
    dd 0x308c0682    ; 04ca8: v_lshlrev_b32_e32 v70, 2, v3
    dd 0xbf880f9f    ; 04cac: s_wait_alu depctr_va_vdst(0)
    dd 0xbf85000f    ; 04cb0: s_clause 0xf
    dd 0xee058018, 0x00000040, 0x00000046    ; 04cb4: global_load_b96 v[64:66], v70, s[24:25]
    dd 0xee058018, 0x0000003c, 0x00018046    ; 04cc0: global_load_b96 v[60:62], v70, s[24:25] offset:384
    dd 0xee058018, 0x00000038, 0x00030046    ; 04ccc: global_load_b96 v[56:58], v70, s[24:25] offset:768
    dd 0xee058018, 0x00000034, 0x00048046    ; 04cd8: global_load_b96 v[52:54], v70, s[24:25] offset:1152
    dd 0xee058018, 0x00000030, 0x00060046    ; 04ce4: global_load_b96 v[48:50], v70, s[24:25] offset:1536
    dd 0xee058018, 0x0000002c, 0x00078046    ; 04cf0: global_load_b96 v[44:46], v70, s[24:25] offset:1920
    dd 0xee058018, 0x00000028, 0x00090046    ; 04cfc: global_load_b96 v[40:42], v70, s[24:25] offset:2304
    dd 0xee058018, 0x00000024, 0x000a8046    ; 04d08: global_load_b96 v[36:38], v70, s[24:25] offset:2688
    dd 0xee058018, 0x00000020, 0x000c0046    ; 04d14: global_load_b96 v[32:34], v70, s[24:25] offset:3072
    dd 0xee058018, 0x0000001c, 0x000d8046    ; 04d20: global_load_b96 v[28:30], v70, s[24:25] offset:3456
    dd 0xee058018, 0x00000018, 0x000f0046    ; 04d2c: global_load_b96 v[24:26], v70, s[24:25] offset:3840
    dd 0xee058018, 0x00000014, 0x00108046    ; 04d38: global_load_b96 v[20:22], v70, s[24:25] offset:4224
    dd 0xee058018, 0x00000010, 0x00120046    ; 04d44: global_load_b96 v[16:18], v70, s[24:25] offset:4608
    dd 0xee058018, 0x0000000c, 0x00138046    ; 04d50: global_load_b96 v[12:14], v70, s[24:25] offset:4992
    dd 0xee058018, 0x00000008, 0x00150046    ; 04d5c: global_load_b96 v[8:10], v70, s[24:25] offset:5376
    dd 0xee058018, 0x00000004, 0x00168046    ; 04d68: global_load_b96 v[4:6], v70, s[24:25] offset:5760
    dd 0xbfa104dc    ; 04d74: s_cbranch_scc0 1244
    dd 0x7e8e0280    ; 04d78: v_mov_b32_e32 v71, 0
    dd 0x7c92008f    ; 04d7c: v_cmp_lt_u32_e32 vcc_lo, 15, v0
    dd 0xd6460003, 0x03fd0700, 0x00013a10    ; 04d80: v_lshl_add_u32 v3, v0, 3, 0x13a10
    dd 0x840336c1    ; 04d8c: s_lshl_b32 s3, -1, s54
    dd 0xbe860080    ; 04d90: s_mov_b32 s6, 0
    dd 0x51008c18    ; 04d94: v_add_nc_u64_e32 v[128:129], s[24:25], v[70:71]
    dd 0xbe850080    ; 04d98: s_mov_b32 s5, 0
    dd 0x4a0e06ff, 0x00000800    ; 04d9c: v_add_nc_u32_e32 v7, 0x800, v3
    dd 0xbe841e03    ; 04da4: s_not_b32 s4, s3
    dd 0xbf08ff34, 0x000003e0    ; 04da8: s_cmp_gt_u32 s52, 0x3e0
    dd 0xbf881f9f    ; 04db0: s_wait_alu depctr_va_vdst(1)
    dd 0xbf85000d    ; 04db4: s_clause 0xd
    dd 0xee05807c, 0x00000050, 0x00180080    ; 04db8: global_load_b96 v[80:82], v[128:129], off offset:6144
    dd 0xee05807c, 0x00000054, 0x00198080    ; 04dc4: global_load_b96 v[84:86], v[128:129], off offset:6528
    dd 0xee05807c, 0x00000058, 0x001b0080    ; 04dd0: global_load_b96 v[88:90], v[128:129], off offset:6912
    dd 0xee05807c, 0x0000005c, 0x001c8080    ; 04ddc: global_load_b96 v[92:94], v[128:129], off offset:7296
    dd 0xee05807c, 0x00000060, 0x001e0080    ; 04de8: global_load_b96 v[96:98], v[128:129], off offset:7680
    dd 0xee05807c, 0x00000064, 0x001f8080    ; 04df4: global_load_b96 v[100:102], v[128:129], off offset:8064
    dd 0xee05807c, 0x00000068, 0x00210080    ; 04e00: global_load_b96 v[104:106], v[128:129], off offset:8448
    dd 0xee05807c, 0x0000006c, 0x00228080    ; 04e0c: global_load_b96 v[108:110], v[128:129], off offset:8832
    dd 0xee05807c, 0x00000070, 0x00240080    ; 04e18: global_load_b96 v[112:114], v[128:129], off offset:9216
    dd 0xee05807c, 0x00000074, 0x00258080    ; 04e24: global_load_b96 v[116:118], v[128:129], off offset:9600
    dd 0xee05807c, 0x00000078, 0x00270080    ; 04e30: global_load_b96 v[120:122], v[128:129], off offset:9984
    dd 0xee05807c, 0x0000007c, 0x00288080    ; 04e3c: global_load_b96 v[124:126], v[128:129], off offset:10368
    dd 0xee05807c, 0x0000004c, 0x002a0080    ; 04e48: global_load_b96 v[76:78], v[128:129], off offset:10752
    dd 0xee05807c, 0x00000048, 0x002b8080    ; 04e54: global_load_b96 v[72:74], v[128:129], off offset:11136
    dd 0xbf88ff9b    ; 04e60: s_wait_alu depctr_vm_vsrc(6)
    dd 0xee05807c, 0x00000044, 0x002d0080    ; 04e64: global_load_b96 v[68:70], v[128:129], off offset:11520
    dd 0xbf88ff83    ; 04e70: s_wait_alu depctr_vm_vsrc(0)
    dd 0xee05807c, 0x00000080, 0x002e8080    ; 04e74: global_load_b96 v[128:130], v[128:129], off offset:11904
    dd 0x980380c1    ; 04e80: s_cselect_b32 s3, -1, 0
    dd 0xbf870009    ; 04e84: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b077e03    ; 04e88: s_and_b32 s7, s3, exec_lo
    dd 0x980804c1    ; 04e8c: s_cselect_b32 s8, -1, s4
    dd 0x840735c1    ; 04e90: s_lshl_b32 s7, -1, s53
    dd 0x9384ff08, 0x00010000    ; 04e94: s_bfe_i32 s4, s8, 0x10000
    dd 0xbf0c8007    ; 04e9c: s_bitcmp0_b32 s7, 0
    dd 0xbfc0001f    ; 04ea0: s_wait_loadcnt 0x1f
    dd 0x36168004    ; 04ea4: v_and_b32_e32 v11, s4, v64
    dd 0x36268204    ; 04ea8: v_and_b32_e32 v19, s4, v65
    dd 0x362e8404    ; 04eac: v_and_b32_e32 v23, s4, v66
    dd 0x980480c1    ; 04eb0: s_cselect_b32 s4, -1, 0
    dd 0x9389ff08, 0x00010001    ; 04eb4: s_bfe_i32 s9, s8, 0x10001
    dd 0xd501001b, 0x00128080    ; 04ebc: v_cndmask_b32_e64 v27, 0, v64, s4
    dd 0xbfc0001e    ; 04ec4: s_wait_loadcnt 0x1e
    dd 0xcf252080, 0x04410009, 0x1f403c23    ; 04ec8: v_dual_cndmask_b32 v35, 0, v65, s4 :: v_dual_bitop2_b32 v31, s9, v60 bitop3:0x40
    dd 0xcf252080, 0x04420009, 0x27403d2b    ; 04ed4: v_dual_cndmask_b32 v43, 0, v66, s4 :: v_dual_bitop2_b32 v39, s9, v61 bitop3:0x40
    dd 0xbf870122    ; 04ee0: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xcf41211f, 0x000b0009, 0x2f403e0b    ; 04ee4: v_dual_add_nc_u32 v11, v31, v11 :: v_dual_bitop2_b32 v47, s9, v62 bitop3:0x40
    dd 0xbf0c8107    ; 04ef0: s_bitcmp0_b32 s7, 1
    dd 0x4a262727    ; 04ef4: v_add_nc_u32_e32 v19, v39, v19
    dd 0x980480c1    ; 04ef8: s_cselect_b32 s4, -1, 0
    dd 0xbf870482    ; 04efc: s_delay_alu instid0(VALU_DEP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf40912f, 0x00170080, 0x1f043c17    ; 04f00: v_dual_add_nc_u32 v23, v47, v23 :: v_dual_cndmask_b32 v31, 0, v60, s4
    dd 0xcf249080, 0x043d0080, 0x2f043e27    ; 04f0c: v_dual_cndmask_b32 v39, 0, v61, s4 :: v_dual_cndmask_b32 v47, 0, v62, s4
    dd 0x9384ff08, 0x00010002    ; 04f18: s_bfe_i32 s4, s8, 0x10002
    dd 0xbf0c8207    ; 04f20: s_bitcmp0_b32 s7, 2
    dd 0xbfc0001d    ; 04f24: s_wait_loadcnt 0x1d
    dd 0x36667004    ; 04f28: v_and_b32_e32 v51, s4, v56
    dd 0x366e7204    ; 04f2c: v_and_b32_e32 v55, s4, v57
    dd 0xcf41211f, 0x001b0004, 0x3b403a1b    ; 04f30: v_dual_add_nc_u32 v27, v31, v27 :: v_dual_bitop2_b32 v59, s4, v58 bitop3:0x40
    dd 0x4a3e4727    ; 04f3c: v_add_nc_u32_e32 v31, v39, v35
    dd 0x4a46572f    ; 04f40: v_add_nc_u32_e32 v35, v47, v43
    dd 0x980480c1    ; 04f44: s_cselect_b32 s4, -1, 0
    dd 0x9389ff08, 0x00010003    ; 04f48: s_bfe_i32 s9, s8, 0x10003
    dd 0xd5010027, 0x00127080    ; 04f50: v_cndmask_b32_e64 v39, 0, v56, s4
    dd 0xbfc0001c    ; 04f58: s_wait_loadcnt 0x1c
    dd 0xcf252080, 0x04390009, 0x2b40342f    ; 04f5c: v_dual_cndmask_b32 v47, 0, v57, s4 :: v_dual_bitop2_b32 v43, s9, v52 bitop3:0x40
    dd 0xcf252080, 0x043a0009, 0x3f403543    ; 04f68: v_dual_cndmask_b32 v67, 0, v58, s4 :: v_dual_bitop2_b32 v63, s9, v53 bitop3:0x40
    dd 0x36966c09    ; 04f74: v_and_b32_e32 v75, s9, v54
    dd 0xbf8701a3    ; 04f78: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xd655000b, 0x04ae670b    ; 04f7c: v_add3_u32 v11, v11, v51, v43
    dd 0xbf0c8307    ; 04f84: s_bitcmp0_b32 s7, 3
    dd 0xd6550013, 0x04fe6f13    ; 04f88: v_add3_u32 v19, v19, v55, v63
    dd 0x980480c1    ; 04f90: s_cselect_b32 s4, -1, 0
    dd 0xd6550017, 0x052e7717    ; 04f94: v_add3_u32 v23, v23, v59, v75
    dd 0xcf249080, 0x04340080, 0x3304352b    ; 04f9c: v_dual_cndmask_b32 v43, 0, v52, s4 :: v_dual_cndmask_b32 v51, 0, v53, s4
    dd 0xcf255080, 0x04360088, 0x3b000b37    ; 04fa8: v_dual_cndmask_b32 v55, 0, v54, s4 :: v_dual_lshrrev_b32 v59, 8, v11
    dd 0x361616ff, 0x00ff00ff    ; 04fb4: v_and_b32_e32 v11, 0xff00ff, v11
    dd 0x367e26ff, 0x00ff00ff    ; 04fbc: v_and_b32_e32 v63, 0xff00ff, v19
    dd 0x32262688    ; 04fc4: v_lshrrev_b32_e32 v19, 8, v19
    dd 0x32962e88    ; 04fc8: v_lshrrev_b32_e32 v75, 8, v23
    dd 0x367676ff, 0x00ff00ff    ; 04fcc: v_and_b32_e32 v59, 0xff00ff, v59
    dd 0x362e2eff, 0x00ff00ff    ; 04fd4: v_and_b32_e32 v23, 0xff00ff, v23
    dd 0xd655001b, 0x04ae4f1b    ; 04fdc: v_add3_u32 v27, v27, v39, v43
    dd 0x362626ff, 0x00ff00ff    ; 04fe4: v_and_b32_e32 v19, 0xff00ff, v19
    dd 0x364e96ff, 0x00ff00ff    ; 04fec: v_and_b32_e32 v39, 0xff00ff, v75
    dd 0xd655001f, 0x04ce5f1f    ; 04ff4: v_add3_u32 v31, v31, v47, v51
    dd 0xd6550023, 0x04de8723    ; 04ffc: v_add3_u32 v35, v35, v67, v55
    dd 0xbe8400ff, 0x00ff00ff    ; 05004: s_mov_b32 s4, 0xff00ff
    dd 0xbf870009    ; 0500c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf552088, 0x001b0004, 0x1b401b2b    ; 05010: v_dual_lshrrev_b32 v43, 8, v27 :: v_dual_bitop2_b32 v27, s4, v27 bitop3:0x40
    dd 0x9384ff08, 0x00010004    ; 0501c: s_bfe_i32 s4, s8, 0x10004
    dd 0x365e3eff, 0x00ff00ff    ; 05024: v_and_b32_e32 v47, 0xff00ff, v31
    dd 0xbfc0001b    ; 0502c: s_wait_loadcnt 0x1b
    dd 0x36666004    ; 05030: v_and_b32_e32 v51, s4, v48
    dd 0x366e6204    ; 05034: v_and_b32_e32 v55, s4, v49
    dd 0x36866404    ; 05038: v_and_b32_e32 v67, s4, v50
    dd 0x365656ff, 0x00ff00ff    ; 0503c: v_and_b32_e32 v43, 0xff00ff, v43
    dd 0x323e3e88    ; 05044: v_lshrrev_b32_e32 v31, 8, v31
    dd 0x369646ff, 0x00ff00ff    ; 05048: v_and_b32_e32 v75, 0xff00ff, v35
    dd 0x32464688    ; 05050: v_lshrrev_b32_e32 v35, 8, v35
    dd 0xbf0c8407    ; 05054: s_bitcmp0_b32 s7, 4
    dd 0xbf8704b3    ; 05058: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0x363e3eff, 0x00ff00ff    ; 0505c: v_and_b32_e32 v31, 0xff00ff, v31
    dd 0x980480c1    ; 05064: s_cselect_b32 s4, -1, 0
    dd 0xbe8900ff, 0x00ff00ff    ; 05068: s_mov_b32 s9, 0xff00ff
    dd 0xcf252080, 0x04300009, 0x2340234f    ; 05070: v_dual_cndmask_b32 v79, 0, v48, s4 :: v_dual_bitop2_b32 v35, s9, v35 bitop3:0x40
    dd 0xcf249080, 0x04310080, 0x57043253    ; 0507c: v_dual_cndmask_b32 v83, 0, v49, s4 :: v_dual_cndmask_b32 v87, 0, v50, s4
    dd 0x9384ff08, 0x00010005    ; 05088: s_bfe_i32 s4, s8, 0x10005
    dd 0xbf0c8507    ; 05090: s_bitcmp0_b32 s7, 5
    dd 0xbfc0001a    ; 05094: s_wait_loadcnt 0x1a
    dd 0x36b65804    ; 05098: v_and_b32_e32 v91, s4, v44
    dd 0x36be5a04    ; 0509c: v_and_b32_e32 v95, s4, v45
    dd 0x36c65c04    ; 050a0: v_and_b32_e32 v99, s4, v46
    dd 0x980480c1    ; 050a4: s_cselect_b32 s4, -1, 0
    dd 0x9389ff08, 0x00010006    ; 050a8: s_bfe_i32 s9, s8, 0x10006
    dd 0xd5010067, 0x00125880    ; 050b0: v_cndmask_b32_e64 v103, 0, v44, s4
    dd 0xbfc00019    ; 050b8: s_wait_loadcnt 0x19
    dd 0xcf252080, 0x042d0009, 0x6b40286f    ; 050bc: v_dual_cndmask_b32 v111, 0, v45, s4 :: v_dual_bitop2_b32 v107, s9, v40 bitop3:0x40
    dd 0xcf252080, 0x042e0009, 0x73402977    ; 050c8: v_dual_cndmask_b32 v119, 0, v46, s4 :: v_dual_bitop2_b32 v115, s9, v41 bitop3:0x40
    dd 0xcf41215b, 0x00330009, 0x7b402a33    ; 050d4: v_dual_add_nc_u32 v51, v91, v51 :: v_dual_bitop2_b32 v123, s9, v42 bitop3:0x40
    dd 0x4a6e6f5f    ; 050e0: v_add_nc_u32_e32 v55, v95, v55
    dd 0x4a868763    ; 050e4: v_add_nc_u32_e32 v67, v99, v67
    dd 0x4a9e9f67    ; 050e8: v_add_nc_u32_e32 v79, v103, v79
    dd 0x4aa6a76f    ; 050ec: v_add_nc_u32_e32 v83, v111, v83
    dd 0x4aaeaf77    ; 050f0: v_add_nc_u32_e32 v87, v119, v87
    dd 0xbf0c8607    ; 050f4: s_bitcmp0_b32 s7, 6
    dd 0x980480c1    ; 050f8: s_cselect_b32 s4, -1, 0
    dd 0x9389ff08, 0x00010007    ; 050fc: s_bfe_i32 s9, s8, 0x10007
    dd 0xd501005b, 0x00125080    ; 05104: v_cndmask_b32_e64 v91, 0, v40, s4
    dd 0xbfc00018    ; 0510c: s_wait_loadcnt 0x18
    dd 0xcf252080, 0x04290009, 0x5f402463    ; 05110: v_dual_cndmask_b32 v99, 0, v41, s4 :: v_dual_bitop2_b32 v95, s9, v36 bitop3:0x40
    dd 0xcf252080, 0x042a0009, 0x6740256f    ; 0511c: v_dual_cndmask_b32 v111, 0, v42, s4 :: v_dual_bitop2_b32 v103, s9, v37 bitop3:0x40
    dd 0x36ee4c09    ; 05128: v_and_b32_e32 v119, s9, v38
    dd 0xbf8701a3    ; 0512c: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xd6550033, 0x057ed733    ; 05130: v_add3_u32 v51, v51, v107, v95
    dd 0xbf0c8707    ; 05138: s_bitcmp0_b32 s7, 7
    dd 0xd6550037, 0x059ee737    ; 0513c: v_add3_u32 v55, v55, v115, v103
    dd 0x980480c1    ; 05144: s_cselect_b32 s4, -1, 0
    dd 0xd6550043, 0x05def743    ; 05148: v_add3_u32 v67, v67, v123, v119
    dd 0xcf249080, 0x04240080, 0x6704255f    ; 05150: v_dual_cndmask_b32 v95, 0, v36, s4 :: v_dual_cndmask_b32 v103, 0, v37, s4
    dd 0xcf255080, 0x04260088, 0x7300336b    ; 0515c: v_dual_cndmask_b32 v107, 0, v38, s4 :: v_dual_lshrrev_b32 v115, 8, v51
    dd 0x366666ff, 0x00ff00ff    ; 05168: v_and_b32_e32 v51, 0xff00ff, v51
    dd 0x36ee6eff, 0x00ff00ff    ; 05170: v_and_b32_e32 v119, 0xff00ff, v55
    dd 0x326e6e88    ; 05178: v_lshrrev_b32_e32 v55, 8, v55
    dd 0x36f686ff, 0x00ff00ff    ; 0517c: v_and_b32_e32 v123, 0xff00ff, v67
    dd 0x36e6e6ff, 0x00ff00ff    ; 05184: v_and_b32_e32 v115, 0xff00ff, v115
    dd 0x4a161733    ; 0518c: v_add_nc_u32_e32 v11, v51, v11
    dd 0x4a667f77    ; 05190: v_add_nc_u32_e32 v51, v119, v63
    dd 0x366e6eff, 0x00ff00ff    ; 05194: v_and_b32_e32 v55, 0xff00ff, v55
    dd 0x327e8688    ; 0519c: v_lshrrev_b32_e32 v63, 8, v67
    dd 0x4a767773    ; 051a0: v_add_nc_u32_e32 v59, v115, v59
    dd 0x4a2e2f7b    ; 051a4: v_add_nc_u32_e32 v23, v123, v23
    dd 0xd6550043, 0x057eb74f    ; 051a8: v_add3_u32 v67, v79, v91, v95
    dd 0x4a262737    ; 051b0: v_add_nc_u32_e32 v19, v55, v19
    dd 0x366e7eff, 0x00ff00ff    ; 051b4: v_and_b32_e32 v55, 0xff00ff, v63
    dd 0xd655003f, 0x059ec753    ; 051bc: v_add3_u32 v63, v83, v99, v103
    dd 0xd655004f, 0x05aedf57    ; 051c4: v_add3_u32 v79, v87, v111, v107
    dd 0xbe8400ff, 0x00ff00ff    ; 051cc: s_mov_b32 s4, 0xff00ff
    dd 0xbf870249    ; 051d4: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_3) | instid1(VALU_DEP_4)
    dd 0xcf552088, 0x00430004, 0x43404353    ; 051d8: v_dual_lshrrev_b32 v83, 8, v67 :: v_dual_bitop2_b32 v67, s4, v67 bitop3:0x40
    dd 0x4a4e4f37    ; 051e4: v_add_nc_u32_e32 v39, v55, v39
    dd 0x366e7eff, 0x00ff00ff    ; 051e8: v_and_b32_e32 v55, 0xff00ff, v63
    dd 0x327e7e88    ; 051f0: v_lshrrev_b32_e32 v63, 8, v63
    dd 0x36a6a6ff, 0x00ff00ff    ; 051f4: v_and_b32_e32 v83, 0xff00ff, v83
    dd 0x4a363743    ; 051fc: v_add_nc_u32_e32 v27, v67, v27
    dd 0x36869eff, 0x00ff00ff    ; 05200: v_and_b32_e32 v67, 0xff00ff, v79
    dd 0x4a5e5f37    ; 05208: v_add_nc_u32_e32 v47, v55, v47
    dd 0x366e7eff, 0x00ff00ff    ; 0520c: v_and_b32_e32 v55, 0xff00ff, v63
    dd 0x4a565753    ; 05214: v_add_nc_u32_e32 v43, v83, v43
    dd 0x327e9e88    ; 05218: v_lshrrev_b32_e32 v63, 8, v79
    dd 0x4a869743    ; 0521c: v_add_nc_u32_e32 v67, v67, v75
    dd 0x9384ff08, 0x00010008    ; 05220: s_bfe_i32 s4, s8, 0x10008
    dd 0xbfc00017    ; 05228: s_wait_loadcnt 0x17
    dd 0xcf412137, 0x001f0004, 0x3740201f    ; 0522c: v_dual_add_nc_u32 v31, v55, v31 :: v_dual_bitop2_b32 v55, s4, v32 bitop3:0x40
    dd 0x36964204    ; 05238: v_and_b32_e32 v75, s4, v33
    dd 0x369e4404    ; 0523c: v_and_b32_e32 v79, s4, v34
    dd 0x367e7eff, 0x00ff00ff    ; 05240: v_and_b32_e32 v63, 0xff00ff, v63
    dd 0xbf0c8807    ; 05248: s_bitcmp0_b32 s7, 8
    dd 0x980480c1    ; 0524c: s_cselect_b32 s4, -1, 0
    dd 0x9389ff08, 0x00010009    ; 05250: s_bfe_i32 s9, s8, 0x10009
    dd 0xd5010053, 0x00124080    ; 05258: v_cndmask_b32_e64 v83, 0, v32, s4
    dd 0xbfc00016    ; 05260: s_wait_loadcnt 0x16
    dd 0xcf252080, 0x04210009, 0x57401c5b    ; 05264: v_dual_cndmask_b32 v91, 0, v33, s4 :: v_dual_bitop2_b32 v87, s9, v28 bitop3:0x40
    dd 0xcf252080, 0x04220009, 0x5f401d63    ; 05270: v_dual_cndmask_b32 v99, 0, v34, s4 :: v_dual_bitop2_b32 v95, s9, v29 bitop3:0x40
    dd 0xbf8701a2    ; 0527c: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xcf412157, 0x00370009, 0x67401e37    ; 05280: v_dual_add_nc_u32 v55, v87, v55 :: v_dual_bitop2_b32 v103, s9, v30 bitop3:0x40
    dd 0x4a46473f    ; 0528c: v_add_nc_u32_e32 v35, v63, v35
    dd 0x4a7e975f    ; 05290: v_add_nc_u32_e32 v63, v95, v75
    dd 0xbf0c8907    ; 05294: s_bitcmp0_b32 s7, 9
    dd 0xbf870003    ; 05298: s_delay_alu instid0(VALU_DEP_3)
    dd 0x4a969f67    ; 0529c: v_add_nc_u32_e32 v75, v103, v79
    dd 0x980480c1    ; 052a0: s_cselect_b32 s4, -1, 0
    dd 0x9389ff08, 0x0001000a    ; 052a4: s_bfe_i32 s9, s8, 0x1000a
    dd 0xd501004f, 0x00123880    ; 052ac: v_cndmask_b32_e64 v79, 0, v28, s4
    dd 0xbfc00015    ; 052b4: s_wait_loadcnt 0x15
    dd 0xcf252080, 0x041d0009, 0x5740185f    ; 052b8: v_dual_cndmask_b32 v95, 0, v29, s4 :: v_dual_bitop2_b32 v87, s9, v24 bitop3:0x40
    dd 0xcf252080, 0x041e0009, 0x6740196b    ; 052c4: v_dual_cndmask_b32 v107, 0, v30, s4 :: v_dual_bitop2_b32 v103, s9, v25 bitop3:0x40
    dd 0xbf870193    ; 052d0: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf41214f, 0x00530009, 0x6f401a4f    ; 052d4: v_dual_add_nc_u32 v79, v79, v83 :: v_dual_bitop2_b32 v111, s9, v26 bitop3:0x40
    dd 0x4aa6b75f    ; 052e0: v_add_nc_u32_e32 v83, v95, v91
    dd 0xbf0c8a07    ; 052e4: s_bitcmp0_b32 s7, 10
    dd 0xbf870003    ; 052e8: s_delay_alu instid0(VALU_DEP_3)
    dd 0x4ab6c76b    ; 052ec: v_add_nc_u32_e32 v91, v107, v99
    dd 0x980480c1    ; 052f0: s_cselect_b32 s4, -1, 0
    dd 0x9389ff08, 0x0001000b    ; 052f4: s_bfe_i32 s9, s8, 0x1000b
    dd 0xd501005f, 0x00123080    ; 052fc: v_cndmask_b32_e64 v95, 0, v24, s4
    dd 0xbfc00014    ; 05304: s_wait_loadcnt 0x14
    dd 0xcf252080, 0x04190009, 0x6340146b    ; 05308: v_dual_cndmask_b32 v107, 0, v25, s4 :: v_dual_bitop2_b32 v99, s9, v20 bitop3:0x40
    dd 0xcf252080, 0x041a0009, 0x73401577    ; 05314: v_dual_cndmask_b32 v119, 0, v26, s4 :: v_dual_bitop2_b32 v115, s9, v21 bitop3:0x40
    dd 0x36f62c09    ; 05320: v_and_b32_e32 v123, s9, v22
    dd 0xbf8701a3    ; 05324: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xd6550037, 0x058eaf37    ; 05328: v_add3_u32 v55, v55, v87, v99
    dd 0xbf0c8b07    ; 05330: s_bitcmp0_b32 s7, 11
    dd 0xd655003f, 0x05cecf3f    ; 05334: v_add3_u32 v63, v63, v103, v115
    dd 0x980480c1    ; 0533c: s_cselect_b32 s4, -1, 0
    dd 0xd655004b, 0x05eedf4b    ; 05340: v_add3_u32 v75, v75, v111, v123
    dd 0xcf249080, 0x04140080, 0x63041557    ; 05348: v_dual_cndmask_b32 v87, 0, v20, s4 :: v_dual_cndmask_b32 v99, 0, v21, s4
    dd 0xcf255080, 0x04160088, 0x6f003767    ; 05354: v_dual_cndmask_b32 v103, 0, v22, s4 :: v_dual_lshrrev_b32 v111, 8, v55
    dd 0x366e6eff, 0x00ff00ff    ; 05360: v_and_b32_e32 v55, 0xff00ff, v55
    dd 0x36e67eff, 0x00ff00ff    ; 05368: v_and_b32_e32 v115, 0xff00ff, v63
    dd 0x327e7e88    ; 05370: v_lshrrev_b32_e32 v63, 8, v63
    dd 0x32f69688    ; 05374: v_lshrrev_b32_e32 v123, 8, v75
    dd 0x36dedeff, 0x00ff00ff    ; 05378: v_and_b32_e32 v111, 0xff00ff, v111
    dd 0x369696ff, 0x00ff00ff    ; 05380: v_and_b32_e32 v75, 0xff00ff, v75
    dd 0xd655004f, 0x055ebf4f    ; 05388: v_add3_u32 v79, v79, v95, v87
    dd 0x367e7eff, 0x00ff00ff    ; 05390: v_and_b32_e32 v63, 0xff00ff, v63
    dd 0x36aef6ff, 0x00ff00ff    ; 05398: v_and_b32_e32 v87, 0xff00ff, v123
    dd 0xd6550053, 0x058ed753    ; 053a0: v_add3_u32 v83, v83, v107, v99
    dd 0xd655005b, 0x059eef5b    ; 053a8: v_add3_u32 v91, v91, v119, v103
    dd 0xbe8400ff, 0x00ff00ff    ; 053b0: s_mov_b32 s4, 0xff00ff
    dd 0xbf870009    ; 053b8: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf552088, 0x004f0004, 0x4f404f5f    ; 053bc: v_dual_lshrrev_b32 v95, 8, v79 :: v_dual_bitop2_b32 v79, s4, v79 bitop3:0x40
    dd 0x9384ff08, 0x0001000c    ; 053c8: s_bfe_i32 s4, s8, 0x1000c
    dd 0x36c6a6ff, 0x00ff00ff    ; 053d0: v_and_b32_e32 v99, 0xff00ff, v83
    dd 0xbfc00013    ; 053d8: s_wait_loadcnt 0x13
    dd 0x36ce2004    ; 053dc: v_and_b32_e32 v103, s4, v16
    dd 0x36d62204    ; 053e0: v_and_b32_e32 v107, s4, v17
    dd 0x36ee2404    ; 053e4: v_and_b32_e32 v119, s4, v18
    dd 0x36bebeff, 0x00ff00ff    ; 053e8: v_and_b32_e32 v95, 0xff00ff, v95
    dd 0x32a6a688    ; 053f0: v_lshrrev_b32_e32 v83, 8, v83
    dd 0x36f6b6ff, 0x00ff00ff    ; 053f4: v_and_b32_e32 v123, 0xff00ff, v91
    dd 0x32b6b688    ; 053fc: v_lshrrev_b32_e32 v91, 8, v91
    dd 0xbf0c8c07    ; 05400: s_bitcmp0_b32 s7, 12
    dd 0xbf8704b3    ; 05404: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0x36a6a6ff, 0x00ff00ff    ; 05408: v_and_b32_e32 v83, 0xff00ff, v83
    dd 0x980480c1    ; 05410: s_cselect_b32 s4, -1, 0
    dd 0xbe8900ff, 0x00ff00ff    ; 05414: s_mov_b32 s9, 0xff00ff
    dd 0xcf252080, 0x04100009, 0x5b405b7f    ; 0541c: v_dual_cndmask_b32 v127, 0, v16, s4 :: v_dual_bitop2_b32 v91, s9, v91 bitop3:0x40
    dd 0xcf249080, 0x04110080, 0x84041283    ; 05428: v_dual_cndmask_b32 v131, 0, v17, s4 :: v_dual_cndmask_b32 v132, 0, v18, s4
    dd 0x9384ff08, 0x0001000d    ; 05434: s_bfe_i32 s4, s8, 0x1000d
    dd 0xbf0c8d07    ; 0543c: s_bitcmp0_b32 s7, 13
    dd 0xbfc00012    ; 05440: s_wait_loadcnt 0x12
    dd 0x370a1804    ; 05444: v_and_b32_e32 v133, s4, v12
    dd 0x370c1a04    ; 05448: v_and_b32_e32 v134, s4, v13
    dd 0x370e1c04    ; 0544c: v_and_b32_e32 v135, s4, v14
    dd 0x980480c1    ; 05450: s_cselect_b32 s4, -1, 0
    dd 0x9389ff08, 0x0001000e    ; 05454: s_bfe_i32 s9, s8, 0x1000e
    dd 0xd5010088, 0x00121880    ; 0545c: v_cndmask_b32_e64 v136, 0, v12, s4
    dd 0xbfc00011    ; 05464: s_wait_loadcnt 0x11
    dd 0xcf252080, 0x040d0009, 0x8940088a    ; 05468: v_dual_cndmask_b32 v138, 0, v13, s4 :: v_dual_bitop2_b32 v137, s9, v8 bitop3:0x40
    dd 0xcf252080, 0x040e0009, 0x8b40098c    ; 05474: v_dual_cndmask_b32 v140, 0, v14, s4 :: v_dual_bitop2_b32 v139, s9, v9 bitop3:0x40
    dd 0xcf412185, 0x00670009, 0x8d400a67    ; 05480: v_dual_add_nc_u32 v103, v133, v103 :: v_dual_bitop2_b32 v141, s9, v10 bitop3:0x40
    dd 0x4ad6d786    ; 0548c: v_add_nc_u32_e32 v107, v134, v107
    dd 0x4aeeef87    ; 05490: v_add_nc_u32_e32 v119, v135, v119
    dd 0x4afeff88    ; 05494: v_add_nc_u32_e32 v127, v136, v127
    dd 0xcf41018a, 0x0083018c, 0x84008483    ; 05498: v_dual_add_nc_u32 v131, v138, v131 :: v_dual_add_nc_u32 v132, v140, v132
    dd 0xbf0c8e07    ; 054a4: s_bitcmp0_b32 s7, 14
    dd 0x980480c1    ; 054a8: s_cselect_b32 s4, -1, 0
    dd 0x9389ff08, 0x0001000f    ; 054ac: s_bfe_i32 s9, s8, 0x1000f
    dd 0xd5010085, 0x00121080    ; 054b4: v_cndmask_b32_e64 v133, 0, v8, s4
    dd 0xbfc00010    ; 054bc: s_wait_loadcnt 0x10
    dd 0xcf252080, 0x04090009, 0x86400487    ; 054c0: v_dual_cndmask_b32 v135, 0, v9, s4 :: v_dual_bitop2_b32 v134, s9, v4 bitop3:0x40
    dd 0xcf252080, 0x040a0009, 0x8840058a    ; 054cc: v_dual_cndmask_b32 v138, 0, v10, s4 :: v_dual_bitop2_b32 v136, s9, v5 bitop3:0x40
    dd 0x37180c09    ; 054d8: v_and_b32_e32 v140, s9, v6
    dd 0xbf8701a3    ; 054dc: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xd6550067, 0x061b1367    ; 054e0: v_add3_u32 v103, v103, v137, v134
    dd 0xbf0c8f07    ; 054e8: s_bitcmp0_b32 s7, 15
    dd 0xd655006b, 0x0623176b    ; 054ec: v_add3_u32 v107, v107, v139, v136
    dd 0x980480c1    ; 054f4: s_cselect_b32 s4, -1, 0
    dd 0xd6550077, 0x06331b77    ; 054f8: v_add3_u32 v119, v119, v141, v140
    dd 0xcf249080, 0x04040080, 0x88040586    ; 05500: v_dual_cndmask_b32 v134, 0, v4, s4 :: v_dual_cndmask_b32 v136, 0, v5, s4
    dd 0xcf255080, 0x04060088, 0x8b006789    ; 0550c: v_dual_cndmask_b32 v137, 0, v6, s4 :: v_dual_lshrrev_b32 v139, 8, v103
    dd 0x36ceceff, 0x00ff00ff    ; 05518: v_and_b32_e32 v103, 0xff00ff, v103
    dd 0xbf870213    ; 05520: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd655007f, 0x061b0b7f    ; 05524: v_add3_u32 v127, v127, v133, v134
    dd 0xd6550083, 0x06230f83    ; 0552c: v_add3_u32 v131, v131, v135, v136
    dd 0xbf870004    ; 05534: s_delay_alu instid0(VALU_DEP_4)
    dd 0xd6550084, 0x06271584    ; 05538: v_add3_u32 v132, v132, v138, v137
    dd 0x370ad6ff, 0x00ff00ff    ; 05540: v_and_b32_e32 v133, 0xff00ff, v107
    dd 0x32d6d688    ; 05548: v_lshrrev_b32_e32 v107, 8, v107
    dd 0x370ceeff, 0x00ff00ff    ; 0554c: v_and_b32_e32 v134, 0xff00ff, v119
    dd 0x32eeee88    ; 05554: v_lshrrev_b32_e32 v119, 8, v119
    dd 0x370efeff, 0x00ff00ff    ; 05558: v_and_b32_e32 v135, 0xff00ff, v127
    dd 0x32fefe88    ; 05560: v_lshrrev_b32_e32 v127, 8, v127
    dd 0x371106ff, 0x00ff00ff    ; 05564: v_and_b32_e32 v136, 0xff00ff, v131
    dd 0xbe8400ff, 0x00ff00ff    ; 0556c: s_mov_b32 s4, 0xff00ff
    dd 0xbf870009    ; 05574: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf552088, 0x00830004, 0x89408483    ; 05578: v_dual_lshrrev_b32 v131, 8, v131 :: v_dual_bitop2_b32 v137, s4, v132 bitop3:0x40
    dd 0x33090888    ; 05584: v_lshrrev_b32_e32 v132, 8, v132
    dd 0xd655000b, 0x059e6f0b    ; 05588: v_add3_u32 v11, v11, v55, v103
    dd 0x366f16ff, 0x00ff00ff    ; 05590: v_and_b32_e32 v55, 0xff00ff, v139
    dd 0xd6550033, 0x0616e733    ; 05598: v_add3_u32 v51, v51, v115, v133
    dd 0x36ced6ff, 0x00ff00ff    ; 055a0: v_and_b32_e32 v103, 0xff00ff, v107
    dd 0xd6550017, 0x061a9717    ; 055a8: v_add3_u32 v23, v23, v75, v134
    dd 0x3696eeff, 0x00ff00ff    ; 055b0: v_and_b32_e32 v75, 0xff00ff, v119
    dd 0xd655001b, 0x061e9f1b    ; 055b8: v_add3_u32 v27, v27, v79, v135
    dd 0x369efeff, 0x00ff00ff    ; 055c0: v_and_b32_e32 v79, 0xff00ff, v127
    dd 0xd655002f, 0x0622c72f    ; 055c8: v_add3_u32 v47, v47, v99, v136
    dd 0x36c706ff, 0x00ff00ff    ; 055d0: v_and_b32_e32 v99, 0xff00ff, v131
    dd 0xd6550043, 0x0626f743    ; 055d8: v_add3_u32 v67, v67, v123, v137
    dd 0x36d708ff, 0x00ff00ff    ; 055e0: v_and_b32_e32 v107, 0xff00ff, v132
    dd 0xd6550037, 0x04dedf3b    ; 055e8: v_add3_u32 v55, v59, v111, v55
    dd 0xd6550013, 0x059e7f13    ; 055f0: v_add3_u32 v19, v19, v63, v103
    dd 0xd6550027, 0x052eaf27    ; 055f8: v_add3_u32 v39, v39, v87, v75
    dd 0xd655002b, 0x053ebf2b    ; 05600: v_add3_u32 v43, v43, v95, v79
    dd 0xd655001f, 0x058ea71f    ; 05608: v_add3_u32 v31, v31, v83, v99
    dd 0xd6550023, 0x05aeb723    ; 05610: v_add3_u32 v35, v35, v91, v107
    dd 0x9389ff08, 0x00010010    ; 05618: s_bfe_i32 s9, s8, 0x10010
    dd 0xbf0c9007    ; 05620: s_bitcmp0_b32 s7, 16
    dd 0x980480c1    ; 05624: s_cselect_b32 s4, -1, 0
    dd 0x938aff08, 0x00010011    ; 05628: s_bfe_i32 s10, s8, 0x10011
    dd 0xbf0c9107    ; 05630: s_bitcmp0_b32 s7, 17
    dd 0xbfc0000f    ; 05634: s_wait_loadcnt 0xf
    dd 0xcf252080, 0x04500009, 0x3b40503f    ; 05638: v_dual_cndmask_b32 v63, 0, v80, s4 :: v_dual_bitop2_b32 v59, s9, v80 bitop3:0x40
    dd 0xbfc0000e    ; 05644: s_wait_loadcnt 0xe
    dd 0x3696a80a    ; 05648: v_and_b32_e32 v75, s10, v84
    dd 0xcf252080, 0x04510009, 0x4f405150    ; 0564c: v_dual_cndmask_b32 v80, 0, v81, s4 :: v_dual_bitop2_b32 v79, s9, v81 bitop3:0x40
    dd 0x36a2aa0a    ; 05658: v_and_b32_e32 v81, s10, v85
    dd 0x36a6a409    ; 0565c: v_and_b32_e32 v83, s9, v82
    dd 0xd5010052, 0x0012a480    ; 05660: v_cndmask_b32_e64 v82, 0, v82, s4
    dd 0xcf41214b, 0x003b000a, 0x5740563b    ; 05668: v_dual_add_nc_u32 v59, v75, v59 :: v_dual_bitop2_b32 v87, s10, v86 bitop3:0x40
    dd 0xbf870004    ; 05674: s_delay_alu instid0(VALU_DEP_4)
    dd 0x4a969f51    ; 05678: v_add_nc_u32_e32 v75, v81, v79
    dd 0x980480c1    ; 0567c: s_cselect_b32 s4, -1, 0
    dd 0x9389ff08, 0x00010012    ; 05680: s_bfe_i32 s9, s8, 0x10012
    dd 0xd501004f, 0x0012a880    ; 05688: v_cndmask_b32_e64 v79, 0, v84, s4
    dd 0xbfc0000d    ; 05690: s_wait_loadcnt 0xd
    dd 0x36a2b009    ; 05694: v_and_b32_e32 v81, s9, v88
    dd 0xbfc00000    ; 05698: s_wait_loadcnt 0x0
    dd 0xcf249080, 0x03800080, 0x55045554    ; 0569c: v_dual_cndmask_b32 v84, 0, v128, s3 :: v_dual_cndmask_b32 v85, 0, v85, s4
    dd 0x36b6b209    ; 056a8: v_and_b32_e32 v91, s9, v89
    dd 0xcf249080, 0x03810080, 0x5604565f    ; 056ac: v_dual_cndmask_b32 v95, 0, v129, s3 :: v_dual_cndmask_b32 v86, 0, v86, s4
    dd 0x36c6b409    ; 056b8: v_and_b32_e32 v99, s9, v90
    dd 0xcf250080, 0x03820157, 0x53005367    ; 056bc: v_dual_cndmask_b32 v103, 0, v130, s3 :: v_dual_add_nc_u32 v83, v87, v83
    dd 0xcf41014f, 0x003f0155, 0x4f00503f    ; 056c8: v_dual_add_nc_u32 v63, v79, v63 :: v_dual_add_nc_u32 v79, v85, v80
    dd 0xbf870004    ; 056d4: s_delay_alu instid0(VALU_DEP_4)
    dd 0x4aa0a556    ; 056d8: v_add_nc_u32_e32 v80, v86, v82
    dd 0xbf0c9207    ; 056dc: s_bitcmp0_b32 s7, 18
    dd 0x980380c1    ; 056e0: s_cselect_b32 s3, -1, 0
    dd 0x9384ff08, 0x00010013    ; 056e4: s_bfe_i32 s4, s8, 0x10013
    dd 0xd5010052, 0x000eb080    ; 056ec: v_cndmask_b32_e64 v82, 0, v88, s3
    dd 0xcf252080, 0x03590004, 0x55405c56    ; 056f4: v_dual_cndmask_b32 v86, 0, v89, s3 :: v_dual_bitop2_b32 v85, s4, v92 bitop3:0x40
    dd 0xcf252080, 0x035a0004, 0x57405d58    ; 05700: v_dual_cndmask_b32 v88, 0, v90, s3 :: v_dual_bitop2_b32 v87, s4, v93 bitop3:0x40
    dd 0x36b2bc04    ; 0570c: v_and_b32_e32 v89, s4, v94
    dd 0xbf8701a3    ; 05710: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xd655003b, 0x0556a33b    ; 05714: v_add3_u32 v59, v59, v81, v85
    dd 0xbf0c9307    ; 0571c: s_bitcmp0_b32 s7, 19
    dd 0xd655004b, 0x055eb74b    ; 05720: v_add3_u32 v75, v75, v91, v87
    dd 0x980380c1    ; 05728: s_cselect_b32 s3, -1, 0
    dd 0xd6550051, 0x0566c753    ; 0572c: v_add3_u32 v81, v83, v99, v89
    dd 0xcf249080, 0x035c0080, 0x55035d53    ; 05734: v_dual_cndmask_b32 v83, 0, v92, s3 :: v_dual_cndmask_b32 v85, 0, v93, s3
    dd 0xcf255080, 0x035e0088, 0x59003b57    ; 05740: v_dual_cndmask_b32 v87, 0, v94, s3 :: v_dual_lshrrev_b32 v89, 8, v59
    dd 0x367676ff, 0x00ff00ff    ; 0574c: v_and_b32_e32 v59, 0xff00ff, v59
    dd 0x36b496ff, 0x00ff00ff    ; 05754: v_and_b32_e32 v90, 0xff00ff, v75
    dd 0xcf555088, 0x004b0088, 0x5b00514b    ; 0575c: v_dual_lshrrev_b32 v75, 8, v75 :: v_dual_lshrrev_b32 v91, 8, v81
    dd 0xbf870234    ; 05768: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_2) | instid1(VALU_DEP_4)
    dd 0x36b2b2ff, 0x00ff00ff    ; 0576c: v_and_b32_e32 v89, 0xff00ff, v89
    dd 0x36a2a2ff, 0x00ff00ff    ; 05774: v_and_b32_e32 v81, 0xff00ff, v81
    dd 0xd655003f, 0x054ea53f    ; 0577c: v_add3_u32 v63, v63, v82, v83
    dd 0x369696ff, 0x00ff00ff    ; 05784: v_and_b32_e32 v75, 0xff00ff, v75
    dd 0x36a4b6ff, 0x00ff00ff    ; 0578c: v_and_b32_e32 v82, 0xff00ff, v91
    dd 0xd655004f, 0x0556ad4f    ; 05794: v_add3_u32 v79, v79, v86, v85
    dd 0xd6550050, 0x055eb150    ; 0579c: v_add3_u32 v80, v80, v88, v87
    dd 0xbe8300ff, 0x00ff00ff    ; 057a4: s_mov_b32 s3, 0xff00ff
    dd 0xbf870009    ; 057ac: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf552088, 0x003f0003, 0x3f403f53    ; 057b0: v_dual_lshrrev_b32 v83, 8, v63 :: v_dual_bitop2_b32 v63, s3, v63 bitop3:0x40
    dd 0x9383ff08, 0x00010014    ; 057bc: s_bfe_i32 s3, s8, 0x10014
    dd 0x36aa9eff, 0x00ff00ff    ; 057c4: v_and_b32_e32 v85, 0xff00ff, v79
    dd 0x36acc003    ; 057cc: v_and_b32_e32 v86, s3, v96
    dd 0x36aec203    ; 057d0: v_and_b32_e32 v87, s3, v97
    dd 0x36b0c403    ; 057d4: v_and_b32_e32 v88, s3, v98
    dd 0x36a6a6ff, 0x00ff00ff    ; 057d8: v_and_b32_e32 v83, 0xff00ff, v83
    dd 0xbe8300ff, 0x00ff00ff    ; 057e0: s_mov_b32 s3, 0xff00ff
    dd 0xbf870139    ; 057e8: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0xcf552088, 0x004f0003, 0x5b40504f    ; 057ec: v_dual_lshrrev_b32 v79, 8, v79 :: v_dual_bitop2_b32 v91, s3, v80 bitop3:0x40
    dd 0x32a0a088    ; 057f8: v_lshrrev_b32_e32 v80, 8, v80
    dd 0xbf0c9407    ; 057fc: s_bitcmp0_b32 s7, 20
    dd 0x369e9eff, 0x00ff00ff    ; 05800: v_and_b32_e32 v79, 0xff00ff, v79
    dd 0x980380c1    ; 05808: s_cselect_b32 s3, -1, 0
    dd 0xbf870002    ; 0580c: s_delay_alu instid0(VALU_DEP_2)
    dd 0x36a0a0ff, 0x00ff00ff    ; 05810: v_and_b32_e32 v80, 0xff00ff, v80
    dd 0xcf249080, 0x03600080, 0x5d03615c    ; 05818: v_dual_cndmask_b32 v92, 0, v96, s3 :: v_dual_cndmask_b32 v93, 0, v97, s3
    dd 0xd501005e, 0x000ec480    ; 05824: v_cndmask_b32_e64 v94, 0, v98, s3
    dd 0x9383ff08, 0x00010015    ; 0582c: s_bfe_i32 s3, s8, 0x10015
    dd 0xbf0c9507    ; 05834: s_bitcmp0_b32 s7, 21
    dd 0x36c0c803    ; 05838: v_and_b32_e32 v96, s3, v100
    dd 0x36c2ca03    ; 0583c: v_and_b32_e32 v97, s3, v101
    dd 0x36c4cc03    ; 05840: v_and_b32_e32 v98, s3, v102
    dd 0x980380c1    ; 05844: s_cselect_b32 s3, -1, 0
    dd 0x9384ff08, 0x00010016    ; 05848: s_bfe_i32 s4, s8, 0x10016
    dd 0xd5010063, 0x000ec880    ; 05850: v_cndmask_b32_e64 v99, 0, v100, s3
    dd 0xcf252080, 0x03650004, 0x64406865    ; 05858: v_dual_cndmask_b32 v101, 0, v101, s3 :: v_dual_bitop2_b32 v100, s4, v104 bitop3:0x40
    dd 0xcf252080, 0x03660004, 0x6b406966    ; 05864: v_dual_cndmask_b32 v102, 0, v102, s3 :: v_dual_bitop2_b32 v107, s4, v105 bitop3:0x40
    dd 0x36ded404    ; 05870: v_and_b32_e32 v111, s4, v106
    dd 0xcf410160, 0x00560161, 0x57005756    ; 05874: v_dual_add_nc_u32 v86, v96, v86 :: v_dual_add_nc_u32 v87, v97, v87
    dd 0x4ab0b162    ; 05880: v_add_nc_u32_e32 v88, v98, v88
    dd 0xcf410163, 0x005c0165, 0x5d005d5c    ; 05884: v_dual_add_nc_u32 v92, v99, v92 :: v_dual_add_nc_u32 v93, v101, v93
    dd 0x4abcbd66    ; 05890: v_add_nc_u32_e32 v94, v102, v94
    dd 0xbf0c9607    ; 05894: s_bitcmp0_b32 s7, 22
    dd 0x980380c1    ; 05898: s_cselect_b32 s3, -1, 0
    dd 0x9384ff08, 0x00010017    ; 0589c: s_bfe_i32 s4, s8, 0x10017
    dd 0xd5010060, 0x000ed080    ; 058a4: v_cndmask_b32_e64 v96, 0, v104, s3
    dd 0xcf252080, 0x03690004, 0x61406c62    ; 058ac: v_dual_cndmask_b32 v98, 0, v105, s3 :: v_dual_bitop2_b32 v97, s4, v108 bitop3:0x40
    dd 0xcf252080, 0x036a0004, 0x63406d65    ; 058b8: v_dual_cndmask_b32 v101, 0, v106, s3 :: v_dual_bitop2_b32 v99, s4, v109 bitop3:0x40
    dd 0x36ccdc04    ; 058c4: v_and_b32_e32 v102, s4, v110
    dd 0xbf8701a3    ; 058c8: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xd6550056, 0x0586c956    ; 058cc: v_add3_u32 v86, v86, v100, v97
    dd 0xbf0c9707    ; 058d4: s_bitcmp0_b32 s7, 23
    dd 0xd6550057, 0x058ed757    ; 058d8: v_add3_u32 v87, v87, v107, v99
    dd 0x980380c1    ; 058e0: s_cselect_b32 s3, -1, 0
    dd 0xd6550058, 0x059adf58    ; 058e4: v_add3_u32 v88, v88, v111, v102
    dd 0xcf249080, 0x036c0080, 0x63036d61    ; 058ec: v_dual_cndmask_b32 v97, 0, v108, s3 :: v_dual_cndmask_b32 v99, 0, v109, s3
    dd 0xd5010064, 0x000edc80    ; 058f8: v_cndmask_b32_e64 v100, 0, v110, s3
    dd 0xbe8300ff, 0x00ff00ff    ; 05900: s_mov_b32 s3, 0xff00ff
    dd 0xbf8704b9    ; 05908: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf552088, 0x00560003, 0x56405666    ; 0590c: v_dual_lshrrev_b32 v102, 8, v86 :: v_dual_bitop2_b32 v86, s3, v86 bitop3:0x40
    dd 0x36d0aeff, 0x00ff00ff    ; 05918: v_and_b32_e32 v104, 0xff00ff, v87
    dd 0xbe8300ff, 0x00ff00ff    ; 05920: s_mov_b32 s3, 0xff00ff
    dd 0xcf552088, 0x00570003, 0x69405857    ; 05928: v_dual_lshrrev_b32 v87, 8, v87 :: v_dual_bitop2_b32 v105, s3, v88 bitop3:0x40
    dd 0xbf8704c3    ; 05934: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_3) | instid1(SALU_CYCLE_1)
    dd 0x36ccccff, 0x00ff00ff    ; 05938: v_and_b32_e32 v102, 0xff00ff, v102
    dd 0xd655000b, 0x055a770b    ; 05940: v_add3_u32 v11, v11, v59, v86
    dd 0xd6550033, 0x05a2b533    ; 05948: v_add3_u32 v51, v51, v90, v104
    dd 0xbe8300ff, 0x00ff00ff    ; 05950: s_mov_b32 s3, 0xff00ff
    dd 0xcf552088, 0x00580003, 0x3b405756    ; 05958: v_dual_lshrrev_b32 v86, 8, v88 :: v_dual_bitop2_b32 v59, s3, v87 bitop3:0x40
    dd 0xd6550037, 0x059ab337    ; 05964: v_add3_u32 v55, v55, v89, v102
    dd 0xd6550017, 0x05a6a317    ; 0596c: v_add3_u32 v23, v23, v81, v105
    dd 0xd6550051, 0x0586c15c    ; 05974: v_add3_u32 v81, v92, v96, v97
    dd 0xbf8704d4    ; 0597c: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_4) | instid1(SALU_CYCLE_1)
    dd 0xd6550013, 0x04ee9713    ; 05980: v_add3_u32 v19, v19, v75, v59
    dd 0x3676acff, 0x00ff00ff    ; 05988: v_and_b32_e32 v59, 0xff00ff, v86
    dd 0xd655004b, 0x058ec55d    ; 05990: v_add3_u32 v75, v93, v98, v99
    dd 0xd6550056, 0x0592cb5e    ; 05998: v_add3_u32 v86, v94, v101, v100
    dd 0xbe8300ff, 0x00ff00ff    ; 059a0: s_mov_b32 s3, 0xff00ff
    dd 0xcf552088, 0x00510003, 0x51405157    ; 059a8: v_dual_lshrrev_b32 v87, 8, v81 :: v_dual_bitop2_b32 v81, s3, v81 bitop3:0x40
    dd 0xd6550027, 0x04eea527    ; 059b4: v_add3_u32 v39, v39, v82, v59
    dd 0x367696ff, 0x00ff00ff    ; 059bc: v_and_b32_e32 v59, 0xff00ff, v75
    dd 0x32969688    ; 059c4: v_lshrrev_b32_e32 v75, 8, v75
    dd 0xbf870004    ; 059c8: s_delay_alu instid0(VALU_DEP_4)
    dd 0x36a4aeff, 0x00ff00ff    ; 059cc: v_and_b32_e32 v82, 0xff00ff, v87
    dd 0xd655001b, 0x05467f1b    ; 059d4: v_add3_u32 v27, v27, v63, v81
    dd 0x367eacff, 0x00ff00ff    ; 059dc: v_and_b32_e32 v63, 0xff00ff, v86
    dd 0xd655002f, 0x04eeab2f    ; 059e4: v_add3_u32 v47, v47, v85, v59
    dd 0x367696ff, 0x00ff00ff    ; 059ec: v_and_b32_e32 v59, 0xff00ff, v75
    dd 0xd655002b, 0x054aa72b    ; 059f4: v_add3_u32 v43, v43, v83, v82
    dd 0x3296ac88    ; 059fc: v_lshrrev_b32_e32 v75, 8, v86
    dd 0xd655003f, 0x04feb743    ; 05a00: v_add3_u32 v63, v67, v91, v63
    dd 0x9383ff08, 0x00010018    ; 05a08: s_bfe_i32 s3, s8, 0x10018
    dd 0xd655001f, 0x04ee9f1f    ; 05a10: v_add3_u32 v31, v31, v79, v59
    dd 0x3676e003    ; 05a18: v_and_b32_e32 v59, s3, v112
    dd 0x3686e203    ; 05a1c: v_and_b32_e32 v67, s3, v113
    dd 0x369ee403    ; 05a20: v_and_b32_e32 v79, s3, v114
    dd 0x369696ff, 0x00ff00ff    ; 05a24: v_and_b32_e32 v75, 0xff00ff, v75
    dd 0xbf0c9807    ; 05a2c: s_bitcmp0_b32 s7, 24
    dd 0x980380c1    ; 05a30: s_cselect_b32 s3, -1, 0
    dd 0x9384ff08, 0x00010019    ; 05a34: s_bfe_i32 s4, s8, 0x10019
    dd 0xd5010051, 0x000ee080    ; 05a3c: v_cndmask_b32_e64 v81, 0, v112, s3
    dd 0xcf252080, 0x03710004, 0x52407453    ; 05a44: v_dual_cndmask_b32 v83, 0, v113, s3 :: v_dual_bitop2_b32 v82, s4, v116 bitop3:0x40
    dd 0xcf252080, 0x03720004, 0x55407556    ; 05a50: v_dual_cndmask_b32 v86, 0, v114, s3 :: v_dual_bitop2_b32 v85, s4, v117 bitop3:0x40
    dd 0xbf8701a2    ; 05a5c: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xcf412152, 0x003b0004, 0x5740763b    ; 05a60: v_dual_add_nc_u32 v59, v82, v59 :: v_dual_bitop2_b32 v87, s4, v118 bitop3:0x40
    dd 0xd6550023, 0x052ea123    ; 05a6c: v_add3_u32 v35, v35, v80, v75
    dd 0x4a868755    ; 05a74: v_add_nc_u32_e32 v67, v85, v67
    dd 0xbf0c9907    ; 05a78: s_bitcmp0_b32 s7, 25
    dd 0xbf870003    ; 05a7c: s_delay_alu instid0(VALU_DEP_3)
    dd 0x4a969f57    ; 05a80: v_add_nc_u32_e32 v75, v87, v79
    dd 0x980380c1    ; 05a84: s_cselect_b32 s3, -1, 0
    dd 0x9384ff08, 0x0001001a    ; 05a88: s_bfe_i32 s4, s8, 0x1001a
    dd 0xd501004f, 0x000ee880    ; 05a90: v_cndmask_b32_e64 v79, 0, v116, s3
    dd 0xcf252080, 0x03750004, 0x50407852    ; 05a98: v_dual_cndmask_b32 v82, 0, v117, s3 :: v_dual_bitop2_b32 v80, s4, v120 bitop3:0x40
    dd 0xcf252080, 0x03760004, 0x55407957    ; 05aa4: v_dual_cndmask_b32 v87, 0, v118, s3 :: v_dual_bitop2_b32 v85, s4, v121 bitop3:0x40
    dd 0xbf870193    ; 05ab0: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf41214f, 0x00510004, 0x58407a4f    ; 05ab4: v_dual_add_nc_u32 v79, v79, v81 :: v_dual_bitop2_b32 v88, s4, v122 bitop3:0x40
    dd 0x4aa2a752    ; 05ac0: v_add_nc_u32_e32 v81, v82, v83
    dd 0xbf0c9a07    ; 05ac4: s_bitcmp0_b32 s7, 26
    dd 0xbf870003    ; 05ac8: s_delay_alu instid0(VALU_DEP_3)
    dd 0x4aa4ad57    ; 05acc: v_add_nc_u32_e32 v82, v87, v86
    dd 0x980380c1    ; 05ad0: s_cselect_b32 s3, -1, 0
    dd 0x9384ff08, 0x0001001b    ; 05ad4: s_bfe_i32 s4, s8, 0x1001b
    dd 0xd5010053, 0x000ef080    ; 05adc: v_cndmask_b32_e64 v83, 0, v120, s3
    dd 0xcf252080, 0x03790004, 0x56407c57    ; 05ae4: v_dual_cndmask_b32 v87, 0, v121, s3 :: v_dual_bitop2_b32 v86, s4, v124 bitop3:0x40
    dd 0xcf252080, 0x037a0004, 0x59407d5a    ; 05af0: v_dual_cndmask_b32 v90, 0, v122, s3 :: v_dual_bitop2_b32 v89, s4, v125 bitop3:0x40
    dd 0x36b6fc04    ; 05afc: v_and_b32_e32 v91, s4, v126
    dd 0xbf8701a3    ; 05b00: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xd655003b, 0x055aa13b    ; 05b04: v_add3_u32 v59, v59, v80, v86
    dd 0xbf0c9b07    ; 05b0c: s_bitcmp0_b32 s7, 27
    dd 0xd6550043, 0x0566ab43    ; 05b10: v_add3_u32 v67, v67, v85, v89
    dd 0x980380c1    ; 05b18: s_cselect_b32 s3, -1, 0
    dd 0xd655004b, 0x056eb14b    ; 05b1c: v_add3_u32 v75, v75, v88, v91
    dd 0xcf249080, 0x037c0080, 0x55037d50    ; 05b24: v_dual_cndmask_b32 v80, 0, v124, s3 :: v_dual_cndmask_b32 v85, 0, v125, s3
    dd 0xcf255080, 0x037e0088, 0x58003b56    ; 05b30: v_dual_cndmask_b32 v86, 0, v126, s3 :: v_dual_lshrrev_b32 v88, 8, v59
    dd 0x367676ff, 0x00ff00ff    ; 05b3c: v_and_b32_e32 v59, 0xff00ff, v59
    dd 0x36b286ff, 0x00ff00ff    ; 05b44: v_and_b32_e32 v89, 0xff00ff, v67
    dd 0x32868688    ; 05b4c: v_lshrrev_b32_e32 v67, 8, v67
    dd 0xbe8300ff, 0x00ff00ff    ; 05b50: s_mov_b32 s3, 0xff00ff
    dd 0xbf870249    ; 05b58: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_3) | instid1(VALU_DEP_4)
    dd 0xcf552088, 0x004b0003, 0x5840585b    ; 05b5c: v_dual_lshrrev_b32 v91, 8, v75 :: v_dual_bitop2_b32 v88, s3, v88 bitop3:0x40
    dd 0x369696ff, 0x00ff00ff    ; 05b68: v_and_b32_e32 v75, 0xff00ff, v75
    dd 0xd655004f, 0x0542a74f    ; 05b70: v_add3_u32 v79, v79, v83, v80
    dd 0x368686ff, 0x00ff00ff    ; 05b78: v_and_b32_e32 v67, 0xff00ff, v67
    dd 0x36a0b6ff, 0x00ff00ff    ; 05b80: v_and_b32_e32 v80, 0xff00ff, v91
    dd 0xd6550051, 0x0556af51    ; 05b88: v_add3_u32 v81, v81, v87, v85
    dd 0xd6550052, 0x055ab552    ; 05b90: v_add3_u32 v82, v82, v90, v86
    dd 0xbe8300ff, 0x00ff00ff    ; 05b98: s_mov_b32 s3, 0xff00ff
    dd 0xbf870009    ; 05ba0: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf552088, 0x004f0003, 0x4f404f53    ; 05ba4: v_dual_lshrrev_b32 v83, 8, v79 :: v_dual_bitop2_b32 v79, s3, v79 bitop3:0x40
    dd 0x9383ff08, 0x0001001c    ; 05bb0: s_bfe_i32 s3, s8, 0x1001c
    dd 0x36aaa2ff, 0x00ff00ff    ; 05bb8: v_and_b32_e32 v85, 0xff00ff, v81
    dd 0x36ac9803    ; 05bc0: v_and_b32_e32 v86, s3, v76
    dd 0x36ae9a03    ; 05bc4: v_and_b32_e32 v87, s3, v77
    dd 0x36b49c03    ; 05bc8: v_and_b32_e32 v90, s3, v78
    dd 0xbe8300ff, 0x00ff00ff    ; 05bcc: s_mov_b32 s3, 0xff00ff
    dd 0xbf8701c9    ; 05bd4: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_3) | instid1(VALU_DEP_3)
    dd 0xcf552088, 0x00510003, 0x53405351    ; 05bd8: v_dual_lshrrev_b32 v81, 8, v81 :: v_dual_bitop2_b32 v83, s3, v83 bitop3:0x40
    dd 0x36b6a4ff, 0x00ff00ff    ; 05be4: v_and_b32_e32 v91, 0xff00ff, v82
    dd 0x32a4a488    ; 05bec: v_lshrrev_b32_e32 v82, 8, v82
    dd 0xbf0c9c07    ; 05bf0: s_bitcmp0_b32 s7, 28
    dd 0x36a2a2ff, 0x00ff00ff    ; 05bf4: v_and_b32_e32 v81, 0xff00ff, v81
    dd 0x980380c1    ; 05bfc: s_cselect_b32 s3, -1, 0
    dd 0xbe8400ff, 0x00ff00ff    ; 05c00: s_mov_b32 s4, 0xff00ff
    dd 0xbf870009    ; 05c08: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf252080, 0x034c0004, 0x5240524c    ; 05c0c: v_dual_cndmask_b32 v76, 0, v76, s3 :: v_dual_bitop2_b32 v82, s4, v82 bitop3:0x40
    dd 0xcf249080, 0x034d0080, 0x4e034e4d    ; 05c18: v_dual_cndmask_b32 v77, 0, v77, s3 :: v_dual_cndmask_b32 v78, 0, v78, s3
    dd 0x9383ff08, 0x0001001d    ; 05c24: s_bfe_i32 s3, s8, 0x1001d
    dd 0xbf0c9d07    ; 05c2c: s_bitcmp0_b32 s7, 29
    dd 0x36b89003    ; 05c30: v_and_b32_e32 v92, s3, v72
    dd 0x36ba9203    ; 05c34: v_and_b32_e32 v93, s3, v73
    dd 0x36bc9403    ; 05c38: v_and_b32_e32 v94, s3, v74
    dd 0x980380c1    ; 05c3c: s_cselect_b32 s3, -1, 0
    dd 0x9384ff08, 0x0001001e    ; 05c40: s_bfe_i32 s4, s8, 0x1001e
    dd 0xd5010048, 0x000e9080    ; 05c48: v_cndmask_b32_e64 v72, 0, v72, s3
    dd 0xcf252080, 0x03490004, 0x60404449    ; 05c50: v_dual_cndmask_b32 v73, 0, v73, s3 :: v_dual_bitop2_b32 v96, s4, v68 bitop3:0x40
    dd 0xcf252080, 0x034a0004, 0x6140454a    ; 05c5c: v_dual_cndmask_b32 v74, 0, v74, s3 :: v_dual_bitop2_b32 v97, s4, v69 bitop3:0x40
    dd 0x36c48c04    ; 05c68: v_and_b32_e32 v98, s4, v70
    dd 0xcf41015c, 0x0056015d, 0x57005756    ; 05c6c: v_dual_add_nc_u32 v86, v92, v86 :: v_dual_add_nc_u32 v87, v93, v87
    dd 0x4ab4b55e    ; 05c78: v_add_nc_u32_e32 v90, v94, v90
    dd 0xbf0c9e07    ; 05c7c: s_bitcmp0_b32 s7, 30
    dd 0xbf870192    ; 05c80: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd6550054, 0x0552c156    ; 05c84: v_add3_u32 v84, v86, v96, v84
    dd 0xd6550056, 0x057ec357    ; 05c8c: v_add3_u32 v86, v87, v97, v95
    dd 0xbf8704a3    ; 05c94: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xd6550057, 0x059ec55a    ; 05c98: v_add3_u32 v87, v90, v98, v103
    dd 0x980380c1    ; 05ca0: s_cselect_b32 s3, -1, 0
    dd 0xcf249080, 0x03440080, 0x45034544    ; 05ca4: v_dual_cndmask_b32 v68, 0, v68, s3 :: v_dual_cndmask_b32 v69, 0, v69, s3
    dd 0xcf255080, 0x03460088, 0x5a005446    ; 05cb0: v_dual_cndmask_b32 v70, 0, v70, s3 :: v_dual_lshrrev_b32 v90, 8, v84
    dd 0x36a8a8ff, 0x00ff00ff    ; 05cbc: v_and_b32_e32 v84, 0xff00ff, v84
    dd 0xbf870213    ; 05cc4: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd6550044, 0x05129948    ; 05cc8: v_add3_u32 v68, v72, v76, v68
    dd 0xd6550045, 0x05169b49    ; 05cd0: v_add3_u32 v69, v73, v77, v69
    dd 0xbf8704d4    ; 05cd8: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_4) | instid1(SALU_CYCLE_1)
    dd 0xd6550046, 0x051a9d4a    ; 05cdc: v_add3_u32 v70, v74, v78, v70
    dd 0x3690b4ff, 0x00ff00ff    ; 05ce4: v_and_b32_e32 v72, 0xff00ff, v90
    dd 0xd655000b, 0x0552770b    ; 05cec: v_add3_u32 v11, v11, v59, v84
    dd 0x367688ff, 0x00ff00ff    ; 05cf4: v_and_b32_e32 v59, 0xff00ff, v68
    dd 0xbe8300ff, 0x00ff00ff    ; 05cfc: s_mov_b32 s3, 0xff00ff
    dd 0xcf552088, 0x00440003, 0x49404544    ; 05d04: v_dual_lshrrev_b32 v68, 8, v68 :: v_dual_bitop2_b32 v73, s3, v69 bitop3:0x40
    dd 0xbe8300ff, 0x00ff00ff    ; 05d10: s_mov_b32 s3, 0xff00ff
    dd 0xbf870009    ; 05d18: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf552088, 0x00450003, 0x4a404645    ; 05d1c: v_dual_lshrrev_b32 v69, 8, v69 :: v_dual_bitop2_b32 v74, s3, v70 bitop3:0x40
    dd 0xbe8300ff, 0x00ff00ff    ; 05d28: s_mov_b32 s3, 0xff00ff
    dd 0xbf870482    ; 05d30: s_delay_alu instid0(VALU_DEP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf552088, 0x00460003, 0x44404446    ; 05d34: v_dual_lshrrev_b32 v70, 8, v70 :: v_dual_bitop2_b32 v68, s3, v68 bitop3:0x40
    dd 0xbe8300ff, 0x00ff00ff    ; 05d40: s_mov_b32 s3, 0xff00ff
    dd 0xbf8704b9    ; 05d48: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf552088, 0x00560003, 0x4c40564d    ; 05d4c: v_dual_lshrrev_b32 v77, 8, v86 :: v_dual_bitop2_b32 v76, s3, v86 bitop3:0x40
    dd 0x368a8aff, 0x00ff00ff    ; 05d58: v_and_b32_e32 v69, 0xff00ff, v69
    dd 0xbe8300ff, 0x00ff00ff    ; 05d60: s_mov_b32 s3, 0xff00ff
    dd 0xcf552088, 0x00570003, 0x4e405754    ; 05d68: v_dual_lshrrev_b32 v84, 8, v87 :: v_dual_bitop2_b32 v78, s3, v87 bitop3:0x40
    dd 0x368c8cff, 0x00ff00ff    ; 05d74: v_and_b32_e32 v70, 0xff00ff, v70
    dd 0x369a9aff, 0x00ff00ff    ; 05d7c: v_and_b32_e32 v77, 0xff00ff, v77
    dd 0xd6550037, 0x0522b137    ; 05d84: v_add3_u32 v55, v55, v88, v72
    dd 0x369016ff, 0x0000ffff    ; 05d8c: v_and_b32_e32 v72, 0xffff, v11
    dd 0x36a8a8ff, 0x00ff00ff    ; 05d94: v_and_b32_e32 v84, 0xff00ff, v84
    dd 0xd655001b, 0x04ee9f1b    ; 05d9c: v_add3_u32 v27, v27, v79, v59
    dd 0xd6550033, 0x0532b333    ; 05da4: v_add3_u32 v51, v51, v89, v76
    dd 0xd655002f, 0x0526ab2f    ; 05dac: v_add3_u32 v47, v47, v85, v73
    dd 0xd6550017, 0x053a9717    ; 05db4: v_add3_u32 v23, v23, v75, v78
    dd 0xd655003b, 0x052ab73f    ; 05dbc: v_add3_u32 v59, v63, v91, v74
    dd 0xd655002b, 0x0512a72b    ; 05dc4: v_add3_u32 v43, v43, v83, v68
    dd 0xd6550013, 0x05368713    ; 05dcc: v_add3_u32 v19, v19, v67, v77
    dd 0xd655001f, 0x0516a31f    ; 05dd4: v_add3_u32 v31, v31, v81, v69
    dd 0xd6550027, 0x0552a127    ; 05ddc: v_add3_u32 v39, v39, v80, v84
    dd 0xd6550023, 0x051aa523    ; 05de4: v_add3_u32 v35, v35, v82, v70
    dd 0x327e1690    ; 05dec: v_lshrrev_b32_e32 v63, 16, v11
    dd 0xbe8300ff, 0x0000ffff    ; 05df0: s_mov_b32 s3, 0xffff
    dd 0xbf8704a9    ; 05df8: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf552090, 0x00330003, 0x43403344    ; 05dfc: v_dual_lshrrev_b32 v68, 16, v51 :: v_dual_bitop2_b32 v67, s3, v51 bitop3:0x40
    dd 0xbe8300ff, 0x0000ffff    ; 05e08: s_mov_b32 s3, 0xffff
    dd 0xcf552090, 0x00170003, 0x45401746    ; 05e10: v_dual_lshrrev_b32 v70, 16, v23 :: v_dual_bitop2_b32 v69, s3, v23 bitop3:0x40
    dd 0x369236ff, 0x0000ffff    ; 05e1c: v_and_b32_e32 v73, 0xffff, v27
    dd 0x32363690    ; 05e24: v_lshrrev_b32_e32 v27, 16, v27
    dd 0x36945eff, 0x0000ffff    ; 05e28: v_and_b32_e32 v74, 0xffff, v47
    dd 0x325e5e90    ; 05e30: v_lshrrev_b32_e32 v47, 16, v47
    dd 0x369676ff, 0x0000ffff    ; 05e34: v_and_b32_e32 v75, 0xffff, v59
    dd 0xcf550090, 0x003b008f, 0x4d00483b    ; 05e3c: v_dual_lshrrev_b32 v59, 16, v59 :: v_dual_add_nc_u32 v77, 15, v72
    dd 0x369e6eff, 0x0000ffff    ; 05e48: v_and_b32_e32 v79, 0xffff, v55
    dd 0x4a7e7e8f    ; 05e50: v_add_nc_u32_e32 v63, 15, v63
    dd 0x32a26e90    ; 05e54: v_lshrrev_b32_e32 v81, 16, v55
    dd 0x4a86868f    ; 05e58: v_add_nc_u32_e32 v67, 15, v67
    dd 0xbe8300ff, 0x0000ffff    ; 05e5c: s_mov_b32 s3, 0xffff
    dd 0xbf870009    ; 05e64: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf41208f, 0x00440003, 0x52401353    ; 05e68: v_dual_add_nc_u32 v83, 15, v68 :: v_dual_bitop2_b32 v82, s3, v19 bitop3:0x40
    dd 0xcf550090, 0x0013008f, 0x45004554    ; 05e74: v_dual_lshrrev_b32 v84, 16, v19 :: v_dual_add_nc_u32 v69, 15, v69
    dd 0x36aa4eff, 0x0000ffff    ; 05e80: v_and_b32_e32 v85, 0xffff, v39
    dd 0xcf41508f, 0x00460090, 0x56002746    ; 05e88: v_dual_add_nc_u32 v70, 15, v70 :: v_dual_lshrrev_b32 v86, 16, v39
    dd 0xd6560044, 0x0525210b    ; 05e94: v_lshl_or_b32 v68, v11, 16, v73
    dd 0x369256ff, 0x0000ffff    ; 05e9c: v_and_b32_e32 v73, 0xffff, v43
    dd 0xd6570048, 0x046dff0b, 0xffff0000    ; 05ea4: v_and_or_b32 v72, v11, 0xffff0000, v27
    dd 0x32165690    ; 05eb0: v_lshrrev_b32_e32 v11, 16, v43
    dd 0xd656004a, 0x05292133    ; 05eb4: v_lshl_or_b32 v74, v51, 16, v74
    dd 0x36363eff, 0x0000ffff    ; 05ebc: v_and_b32_e32 v27, 0xffff, v31
    dd 0xd657004c, 0x04bdff33, 0xffff0000    ; 05ec4: v_and_or_b32 v76, v51, 0xffff0000, v47
    dd 0x323e3e90    ; 05ed0: v_lshrrev_b32_e32 v31, 16, v31
    dd 0xd656004e, 0x052d2117    ; 05ed4: v_lshl_or_b32 v78, v23, 16, v75
    dd 0x365646ff, 0x0000ffff    ; 05edc: v_and_b32_e32 v43, 0xffff, v35
    dd 0xd6570050, 0x04edff17, 0xffff0000    ; 05ee4: v_and_or_b32 v80, v23, 0xffff0000, v59
    dd 0xcf555090, 0x00230084, 0x23004d17    ; 05ef0: v_dual_lshrrev_b32 v23, 16, v35 :: v_dual_lshrrev_b32 v35, 4, v77
    dd 0x4a5e9e8f    ; 05efc: v_add_nc_u32_e32 v47, 15, v79
    dd 0xcf550084, 0x003f008f, 0x3b005133    ; 05f00: v_dual_lshrrev_b32 v51, 4, v63 :: v_dual_add_nc_u32 v59, 15, v81
    dd 0xcf550084, 0x0043008f, 0x4300523f    ; 05f0c: v_dual_lshrrev_b32 v63, 4, v67 :: v_dual_add_nc_u32 v67, 15, v82
    dd 0xcf550084, 0x0053008f, 0x4d00544b    ; 05f18: v_dual_lshrrev_b32 v75, 4, v83 :: v_dual_add_nc_u32 v77, 15, v84
    dd 0x328a8a84    ; 05f24: v_lshrrev_b32_e32 v69, 4, v69
    dd 0xcf41508f, 0x00550084, 0x4600464f    ; 05f28: v_dual_add_nc_u32 v79, 15, v85 :: v_dual_lshrrev_b32 v70, 4, v70
    dd 0x4aa2ac8f    ; 05f34: v_add_nc_u32_e32 v81, 15, v86
    dd 0xd6560052, 0x05252137    ; 05f38: v_lshl_or_b32 v82, v55, 16, v73
    dd 0xd6570054, 0x042dff37, 0xffff0000    ; 05f40: v_and_or_b32 v84, v55, 0xffff0000, v11
    dd 0xd6560056, 0x046d2113    ; 05f4c: v_lshl_or_b32 v86, v19, 16, v27
    dd 0xd6570058, 0x047dff13, 0xffff0000    ; 05f54: v_and_or_b32 v88, v19, 0xffff0000, v31
    dd 0xd656005a, 0x04ad2127    ; 05f60: v_lshl_or_b32 v90, v39, 16, v43
    dd 0xd657005c, 0x045dff27, 0xffff0000    ; 05f68: v_and_or_b32 v92, v39, 0xffff0000, v23
    dd 0x32165e84    ; 05f74: v_lshrrev_b32_e32 v11, 4, v47
    dd 0x32267684    ; 05f78: v_lshrrev_b32_e32 v19, 4, v59
    dd 0xcf555084, 0x00430084, 0x1b004d17    ; 05f7c: v_dual_lshrrev_b32 v23, 4, v67 :: v_dual_lshrrev_b32 v27, 4, v77
    dd 0xcf555084, 0x004f0084, 0x2700511f    ; 05f88: v_dual_lshrrev_b32 v31, 4, v79 :: v_dual_lshrrev_b32 v39, 4, v81
    dd 0xbf870094    ; 05f94: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a16470b    ; 05f98: v_add_nc_u32_e32 v11, v11, v35
    dd 0x4a56670b    ; 05f9c: v_add_nc_u32_e32 v43, v11, v51
    dd 0xbf870091    ; 05fa0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a26272b    ; 05fa4: v_add_nc_u32_e32 v19, v43, v19
    dd 0x4a5e7f13    ; 05fa8: v_add_nc_u32_e32 v47, v19, v63
    dd 0xbf870091    ; 05fac: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a2e2f2f    ; 05fb0: v_add_nc_u32_e32 v23, v47, v23
    dd 0x4a669717    ; 05fb4: v_add_nc_u32_e32 v51, v23, v75
    dd 0xbf870091    ; 05fb8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a363733    ; 05fbc: v_add_nc_u32_e32 v27, v51, v27
    dd 0x4a6e8b1b    ; 05fc0: v_add_nc_u32_e32 v55, v27, v69
    dd 0xbf870091    ; 05fc4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a3e3f37    ; 05fc8: v_add_nc_u32_e32 v31, v55, v31
    dd 0xd6550027, 0x049e8d1f    ; 05fcc: v_add3_u32 v39, v31, v70, v39
    dd 0xbf870091    ; 05fd4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a764efa, 0xff091127    ; 05fd8: v_add_nc_u32_dpp v59, v39, v39 row_shr:1 row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0x4a7676fa, 0xff09123b    ; 05fe0: v_add_nc_u32_dpp v59, v59, v59 row_shr:2 row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0xbf870091    ; 05fe8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a7676fa, 0xff09143b    ; 05fec: v_add_nc_u32_dpp v59, v59, v59 row_shr:4 row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0x4a7676fa, 0xff09183b    ; 05ff4: v_add_nc_u32_dpp v59, v59, v59 row_shr:8 row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0xbf870091    ; 05ffc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd7600003, 0x02011f3b    ; 06000: v_readlane_b32 s3, v59, 15
    dd 0xd501003f, 0x01a80680    ; 06008: v_cndmask_b32_e64 v63, 0, s3, vcc_lo
    dd 0xbf870091    ; 06010: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a767f3b    ; 06014: v_add_nc_u32_e32 v59, v59, v63
    dd 0x4c8a4f3b    ; 06018: v_sub_nc_u32_e32 v69, v59, v39
    dd 0xd7600003, 0x02013f3b    ; 0601c: v_readlane_b32 s3, v59, 31
    dd 0xbf870002    ; 06024: s_delay_alu instid0(VALU_DEP_2)
    dd 0x4aa64745    ; 06028: v_add_nc_u32_e32 v83, v69, v35
    dd 0x4a921745    ; 0602c: v_add_nc_u32_e32 v73, v69, v11
    dd 0x4aaa5745    ; 06030: v_add_nc_u32_e32 v85, v69, v43
    dd 0x4a962745    ; 06034: v_add_nc_u32_e32 v75, v69, v19
    dd 0x4aae5f45    ; 06038: v_add_nc_u32_e32 v87, v69, v47
    dd 0xbf884f9f    ; 0603c: s_wait_alu depctr_va_vdst(4)
    dd 0xd9382000, 0x00524403    ; 06040: ds_store_2addr_b64 v3, v[68:69], v[82:83] offset1:32
    dd 0x4a9a2f45    ; 06048: v_add_nc_u32_e32 v77, v69, v23
    dd 0xbf883f9f    ; 0604c: s_wait_alu depctr_va_vdst(3)
    dd 0xd9386040, 0x00544803    ; 06050: ds_store_2addr_b64 v3, v[72:73], v[84:85] offset0:64 offset1:96
    dd 0x4ab26745    ; 06058: v_add_nc_u32_e32 v89, v69, v51
    dd 0xbf882f9f    ; 0605c: s_wait_alu depctr_va_vdst(2)
    dd 0xd938a080, 0x00564a03    ; 06060: ds_store_2addr_b64 v3, v[74:75], v[86:87] offset0:128 offset1:160
    dd 0x4a9e3745    ; 06068: v_add_nc_u32_e32 v79, v69, v27
    dd 0x4ab66f45    ; 0606c: v_add_nc_u32_e32 v91, v69, v55
    dd 0x4aa23f45    ; 06070: v_add_nc_u32_e32 v81, v69, v31
    dd 0xbf883f9f    ; 06074: s_wait_alu depctr_va_vdst(3)
    dd 0xd938e0c0, 0x00584c03    ; 06078: ds_store_2addr_b64 v3, v[76:77], v[88:89] offset0:192 offset1:224
    dd 0xbf881f9f    ; 06080: s_wait_alu depctr_va_vdst(1)
    dd 0xd9382000, 0x005a4e07    ; 06084: ds_store_2addr_b64 v7, v[78:79], v[90:91] offset1:32
    dd 0x4aba8d51    ; 0608c: v_add_nc_u32_e32 v93, v81, v70
    dd 0xbf880f9f    ; 06090: s_wait_alu depctr_va_vdst(0)
    dd 0xd9386040, 0x005c5007    ; 06094: ds_store_2addr_b64 v7, v[80:81], v[92:93] offset0:64 offset1:96
    dd 0xbfc50000    ; 0609c: s_wait_xcnt 0x0
    dd 0xbe842000    ; 060a0: s_and_saveexec_b32 s4, s0
    dd 0xbf870009    ; 060a4: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8d04047e    ; 060a8: s_xor_b32 s4, exec_lo, s4
    dd 0xbfa50009    ; 060ac: s_cbranch_execz 9
    dd 0xbf068035    ; 060b0: s_cmp_eq_u32 s53, 0
    dd 0xbf88ff83    ; 060b4: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e060203    ; 060b8: v_mov_b32_e32 v3, s3
    dd 0x980580c1    ; 060bc: s_cselect_b32 s5, -1, 0
    dd 0xbf870009    ; 060c0: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b057e05    ; 060c4: s_and_b32 s5, s5, exec_lo
    dd 0xbf880f9f    ; 060c8: s_wait_alu depctr_va_vdst(0)
    dd 0xd834c604, 0x00000347    ; 060cc: ds_store_b32 v71, v3 offset:50692
    dd 0x8c7e047e    ; 060d4: s_or_b32 exec_lo, exec_lo, s4
    dd 0xbf870009    ; 060d8: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b6a067e    ; 060dc: s_and_b32 vcc_lo, exec_lo, s6
    dd 0xbfa40003    ; 060e0: s_cbranch_vccnz 3
    dd 0xbfa002ec    ; 060e4: s_branch 748
    dd 0xbe850080    ; 060e8: s_mov_b32 s5, 0
    dd 0xbfa502ea    ; 060ec: s_cbranch_execz 746
    dd 0x7c92008f    ; 060f0: v_cmp_lt_u32_e32 vcc_lo, 15, v0
    dd 0xbf88ff83    ; 060f4: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd6460003, 0x03fd0700, 0x00013a10    ; 060f8: v_lshl_add_u32 v3, v0, 3, 0x13a10
    dd 0x840636c1    ; 06104: s_lshl_b32 s6, -1, s54
    dd 0x840435c1    ; 06108: s_lshl_b32 s4, -1, s53
    dd 0xbf0c8006    ; 0610c: s_bitcmp0_b32 s6, 0
    dd 0xbf870001    ; 06110: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4a3e06ff, 0x00000800    ; 06114: v_add_nc_u32_e32 v31, 0x800, v3
    dd 0x980380c1    ; 0611c: s_cselect_b32 s3, -1, 0
    dd 0xbf0c8004    ; 06120: s_bitcmp0_b32 s4, 0
    dd 0xbfc0000f    ; 06124: s_wait_loadcnt 0xf
    dd 0xcf249080, 0x03400080, 0x0b034107    ; 06128: v_dual_cndmask_b32 v7, 0, v64, s3 :: v_dual_cndmask_b32 v11, 0, v65, s3
    dd 0xd5010013, 0x000e8480    ; 06134: v_cndmask_b32_e64 v19, 0, v66, s3
    dd 0x980380c1    ; 0613c: s_cselect_b32 s3, -1, 0
    dd 0xbf0c8106    ; 06140: s_bitcmp0_b32 s6, 1
    dd 0xcf249080, 0x03400080, 0x1b034117    ; 06144: v_dual_cndmask_b32 v23, 0, v64, s3 :: v_dual_cndmask_b32 v27, 0, v65, s3
    dd 0xd5010023, 0x000e8480    ; 06150: v_cndmask_b32_e64 v35, 0, v66, s3
    dd 0x980380c1    ; 06158: s_cselect_b32 s3, -1, 0
    dd 0xbf0c8104    ; 0615c: s_bitcmp0_b32 s4, 1
    dd 0xbfc0000e    ; 06160: s_wait_loadcnt 0xe
    dd 0xcf249080, 0x033c0080, 0x2b033d27    ; 06164: v_dual_cndmask_b32 v39, 0, v60, s3 :: v_dual_cndmask_b32 v43, 0, v61, s3
    dd 0xd501002f, 0x000e7c80    ; 06170: v_cndmask_b32_e64 v47, 0, v62, s3
    dd 0x980380c1    ; 06178: s_cselect_b32 s3, -1, 0
    dd 0xbf0c8206    ; 0617c: s_bitcmp0_b32 s6, 2
    dd 0xcf249080, 0x033c0080, 0x37033d33    ; 06180: v_dual_cndmask_b32 v51, 0, v60, s3 :: v_dual_cndmask_b32 v55, 0, v61, s3
    dd 0xcf250080, 0x033e0127, 0x0700073b    ; 0618c: v_dual_cndmask_b32 v59, 0, v62, s3 :: v_dual_add_nc_u32 v7, v39, v7
    dd 0x4a16172b    ; 06198: v_add_nc_u32_e32 v11, v43, v11
    dd 0x4a26272f    ; 0619c: v_add_nc_u32_e32 v19, v47, v19
    dd 0xbf870004    ; 061a0: s_delay_alu instid0(VALU_DEP_4)
    dd 0x4a2e2f33    ; 061a4: v_add_nc_u32_e32 v23, v51, v23
    dd 0x4a363737    ; 061a8: v_add_nc_u32_e32 v27, v55, v27
    dd 0x4a46473b    ; 061ac: v_add_nc_u32_e32 v35, v59, v35
    dd 0x980380c1    ; 061b0: s_cselect_b32 s3, -1, 0
    dd 0xbf0c8204    ; 061b4: s_bitcmp0_b32 s4, 2
    dd 0xbfc0000d    ; 061b8: s_wait_loadcnt 0xd
    dd 0xcf249080, 0x03380080, 0x2b033927    ; 061bc: v_dual_cndmask_b32 v39, 0, v56, s3 :: v_dual_cndmask_b32 v43, 0, v57, s3
    dd 0xd501002f, 0x000e7480    ; 061c8: v_cndmask_b32_e64 v47, 0, v58, s3
    dd 0x980380c1    ; 061d0: s_cselect_b32 s3, -1, 0
    dd 0xbf0c8306    ; 061d4: s_bitcmp0_b32 s6, 3
    dd 0xcf249080, 0x03380080, 0x37033933    ; 061d8: v_dual_cndmask_b32 v51, 0, v56, s3 :: v_dual_cndmask_b32 v55, 0, v57, s3
    dd 0xd5010038, 0x000e7480    ; 061e4: v_cndmask_b32_e64 v56, 0, v58, s3
    dd 0x980380c1    ; 061ec: s_cselect_b32 s3, -1, 0
    dd 0xbf0c8304    ; 061f0: s_bitcmp0_b32 s4, 3
    dd 0xbfc0000c    ; 061f4: s_wait_loadcnt 0xc
    dd 0xcf249080, 0x03340080, 0x3a033539    ; 061f8: v_dual_cndmask_b32 v57, 0, v52, s3 :: v_dual_cndmask_b32 v58, 0, v53, s3
    dd 0xd501003b, 0x000e6c80    ; 06204: v_cndmask_b32_e64 v59, 0, v54, s3
    dd 0x980380c1    ; 0620c: s_cselect_b32 s3, -1, 0
    dd 0xbf0c8406    ; 06210: s_bitcmp0_b32 s6, 4
    dd 0xcf249080, 0x03340080, 0x35033534    ; 06214: v_dual_cndmask_b32 v52, 0, v52, s3 :: v_dual_cndmask_b32 v53, 0, v53, s3
    dd 0xd5010036, 0x000e6c80    ; 06220: v_cndmask_b32_e64 v54, 0, v54, s3
    dd 0xd6550007, 0x04e64f07    ; 06228: v_add3_u32 v7, v7, v39, v57
    dd 0xd655000b, 0x04ea570b    ; 06230: v_add3_u32 v11, v11, v43, v58
    dd 0xd6550013, 0x04ee5f13    ; 06238: v_add3_u32 v19, v19, v47, v59
    dd 0xd6550017, 0x04d26717    ; 06240: v_add3_u32 v23, v23, v51, v52
    dd 0xd655001b, 0x04d66f1b    ; 06248: v_add3_u32 v27, v27, v55, v53
    dd 0xbe8300ff, 0x00ff00ff    ; 06250: s_mov_b32 s3, 0xff00ff
    dd 0xbf870249    ; 06258: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_3) | instid1(VALU_DEP_4)
    dd 0xcf552088, 0x00070003, 0x07400727    ; 0625c: v_dual_lshrrev_b32 v39, 8, v7 :: v_dual_bitop2_b32 v7, s3, v7 bitop3:0x40
    dd 0x365616ff, 0x00ff00ff    ; 06268: v_and_b32_e32 v43, 0xff00ff, v11
    dd 0x32161688    ; 06270: v_lshrrev_b32_e32 v11, 8, v11
    dd 0x365e26ff, 0x00ff00ff    ; 06274: v_and_b32_e32 v47, 0xff00ff, v19
    dd 0x364e4eff, 0x00ff00ff    ; 0627c: v_and_b32_e32 v39, 0xff00ff, v39
    dd 0x32262688    ; 06284: v_lshrrev_b32_e32 v19, 8, v19
    dd 0x32662e88    ; 06288: v_lshrrev_b32_e32 v51, 8, v23
    dd 0x361616ff, 0x00ff00ff    ; 0628c: v_and_b32_e32 v11, 0xff00ff, v11
    dd 0x362e2eff, 0x00ff00ff    ; 06294: v_and_b32_e32 v23, 0xff00ff, v23
    dd 0x366836ff, 0x00ff00ff    ; 0629c: v_and_b32_e32 v52, 0xff00ff, v27
    dd 0x362626ff, 0x00ff00ff    ; 062a4: v_and_b32_e32 v19, 0xff00ff, v19
    dd 0x366666ff, 0x00ff00ff    ; 062ac: v_and_b32_e32 v51, 0xff00ff, v51
    dd 0x32363688    ; 062b4: v_lshrrev_b32_e32 v27, 8, v27
    dd 0xd6550023, 0x04da7123    ; 062b8: v_add3_u32 v35, v35, v56, v54
    dd 0x980380c1    ; 062c0: s_cselect_b32 s3, -1, 0
    dd 0xbf0c8404    ; 062c4: s_bitcmp0_b32 s4, 4
    dd 0xbfc0000b    ; 062c8: s_wait_loadcnt 0xb
    dd 0xcf249080, 0x03300080, 0x36033135    ; 062cc: v_dual_cndmask_b32 v53, 0, v48, s3 :: v_dual_cndmask_b32 v54, 0, v49, s3
    dd 0xbe8700ff, 0x00ff00ff    ; 062d8: s_mov_b32 s7, 0xff00ff
    dd 0xbf870009    ; 062e0: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf252080, 0x03320007, 0x1b401b37    ; 062e4: v_dual_cndmask_b32 v55, 0, v50, s3 :: v_dual_bitop2_b32 v27, s7, v27 bitop3:0x40
    dd 0x367046ff, 0x00ff00ff    ; 062f0: v_and_b32_e32 v56, 0xff00ff, v35
    dd 0x32464688    ; 062f8: v_lshrrev_b32_e32 v35, 8, v35
    dd 0x980380c1    ; 062fc: s_cselect_b32 s3, -1, 0
    dd 0xbf0c8506    ; 06300: s_bitcmp0_b32 s6, 5
    dd 0xcf249080, 0x03300080, 0x31033130    ; 06304: v_dual_cndmask_b32 v48, 0, v48, s3 :: v_dual_cndmask_b32 v49, 0, v49, s3
    dd 0xbe8700ff, 0x00ff00ff    ; 06310: s_mov_b32 s7, 0xff00ff
    dd 0xbf870009    ; 06318: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf252080, 0x03320007, 0x23402332    ; 0631c: v_dual_cndmask_b32 v50, 0, v50, s3 :: v_dual_bitop2_b32 v35, s7, v35 bitop3:0x40
    dd 0x980380c1    ; 06328: s_cselect_b32 s3, -1, 0
    dd 0xbf0c8504    ; 0632c: s_bitcmp0_b32 s4, 5
    dd 0xbfc0000a    ; 06330: s_wait_loadcnt 0xa
    dd 0xcf249080, 0x032c0080, 0x3a032d39    ; 06334: v_dual_cndmask_b32 v57, 0, v44, s3 :: v_dual_cndmask_b32 v58, 0, v45, s3
    dd 0xd501003b, 0x000e5c80    ; 06340: v_cndmask_b32_e64 v59, 0, v46, s3
    dd 0x980380c1    ; 06348: s_cselect_b32 s3, -1, 0
    dd 0xbf0c8606    ; 0634c: s_bitcmp0_b32 s6, 6
    dd 0xcf249080, 0x032c0080, 0x2d032d2c    ; 06350: v_dual_cndmask_b32 v44, 0, v44, s3 :: v_dual_cndmask_b32 v45, 0, v45, s3
    dd 0xcf250080, 0x032e0139, 0x3500352e    ; 0635c: v_dual_cndmask_b32 v46, 0, v46, s3 :: v_dual_add_nc_u32 v53, v57, v53
    dd 0xcf41013a, 0x0036013b, 0x37003736    ; 06368: v_dual_add_nc_u32 v54, v58, v54 :: v_dual_add_nc_u32 v55, v59, v55
    dd 0xbf870193    ; 06374: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf41012c, 0x0030012d, 0x2d00312c    ; 06378: v_dual_add_nc_u32 v44, v44, v48 :: v_dual_add_nc_u32 v45, v45, v49
    dd 0x4a5c652e    ; 06384: v_add_nc_u32_e32 v46, v46, v50
    dd 0x980380c1    ; 06388: s_cselect_b32 s3, -1, 0
    dd 0xbf0c8604    ; 0638c: s_bitcmp0_b32 s4, 6
    dd 0xbfc00009    ; 06390: s_wait_loadcnt 0x9
    dd 0xcf249080, 0x03280080, 0x31032930    ; 06394: v_dual_cndmask_b32 v48, 0, v40, s3 :: v_dual_cndmask_b32 v49, 0, v41, s3
    dd 0xd5010032, 0x000e5480    ; 063a0: v_cndmask_b32_e64 v50, 0, v42, s3
    dd 0x980380c1    ; 063a8: s_cselect_b32 s3, -1, 0
    dd 0xbf0c8706    ; 063ac: s_bitcmp0_b32 s6, 7
    dd 0xcf249080, 0x03280080, 0x29032928    ; 063b0: v_dual_cndmask_b32 v40, 0, v40, s3 :: v_dual_cndmask_b32 v41, 0, v41, s3
    dd 0xd501002a, 0x000e5480    ; 063bc: v_cndmask_b32_e64 v42, 0, v42, s3
    dd 0x980380c1    ; 063c4: s_cselect_b32 s3, -1, 0
    dd 0xbf0c8704    ; 063c8: s_bitcmp0_b32 s4, 7
    dd 0xbfc00008    ; 063cc: s_wait_loadcnt 0x8
    dd 0xcf249080, 0x03240080, 0x3a032539    ; 063d0: v_dual_cndmask_b32 v57, 0, v36, s3 :: v_dual_cndmask_b32 v58, 0, v37, s3
    dd 0xd501003b, 0x000e4c80    ; 063dc: v_cndmask_b32_e64 v59, 0, v38, s3
    dd 0x980380c1    ; 063e4: s_cselect_b32 s3, -1, 0
    dd 0xbf0c8806    ; 063e8: s_bitcmp0_b32 s6, 8
    dd 0xcf249080, 0x03240080, 0x25032524    ; 063ec: v_dual_cndmask_b32 v36, 0, v36, s3 :: v_dual_cndmask_b32 v37, 0, v37, s3
    dd 0xd5010026, 0x000e4c80    ; 063f8: v_cndmask_b32_e64 v38, 0, v38, s3
    dd 0xd6550030, 0x04e66135    ; 06400: v_add3_u32 v48, v53, v48, v57
    dd 0xd6550031, 0x04ea6336    ; 06408: v_add3_u32 v49, v54, v49, v58
    dd 0xd6550032, 0x04ee6537    ; 06410: v_add3_u32 v50, v55, v50, v59
    dd 0xd6550024, 0x0492512c    ; 06418: v_add3_u32 v36, v44, v40, v36
    dd 0xd6550025, 0x0496532d    ; 06420: v_add3_u32 v37, v45, v41, v37
    dd 0xbe8300ff, 0x00ff00ff    ; 06428: s_mov_b32 s3, 0xff00ff
    dd 0xbf8704a9    ; 06430: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf552088, 0x00300003, 0x29403028    ; 06434: v_dual_lshrrev_b32 v40, 8, v48 :: v_dual_bitop2_b32 v41, s3, v48 bitop3:0x40
    dd 0xbe8300ff, 0x00ff00ff    ; 06440: s_mov_b32 s3, 0xff00ff
    dd 0xcf552088, 0x00310003, 0x2c40312d    ; 06448: v_dual_lshrrev_b32 v45, 8, v49 :: v_dual_bitop2_b32 v44, s3, v49 bitop3:0x40
    dd 0x366064ff, 0x00ff00ff    ; 06454: v_and_b32_e32 v48, 0xff00ff, v50
    dd 0xbe8300ff, 0x00ff00ff    ; 0645c: s_mov_b32 s3, 0xff00ff
    dd 0xbf8704a9    ; 06464: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf412129, 0x00070003, 0x28402807    ; 06468: v_dual_add_nc_u32 v7, v41, v7 :: v_dual_bitop2_b32 v40, s3, v40 bitop3:0x40
    dd 0xbe8300ff, 0x00ff00ff    ; 06474: s_mov_b32 s3, 0xff00ff
    dd 0xcf41212c, 0x002b0003, 0x2b402d29    ; 0647c: v_dual_add_nc_u32 v41, v44, v43 :: v_dual_bitop2_b32 v43, s3, v45 bitop3:0x40
    dd 0xbf870002    ; 06488: s_delay_alu instid0(VALU_DEP_2)
    dd 0xcf550088, 0x00320128, 0x2700272c    ; 0648c: v_dual_lshrrev_b32 v44, 8, v50 :: v_dual_add_nc_u32 v39, v40, v39
    dd 0xcf415130, 0x002f0088, 0x2d002428    ; 06498: v_dual_add_nc_u32 v40, v48, v47 :: v_dual_lshrrev_b32 v45, 8, v36
    dd 0xbe8300ff, 0x00ff00ff    ; 064a4: s_mov_b32 s3, 0xff00ff
    dd 0xbf870482    ; 064ac: s_delay_alu instid0(VALU_DEP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf41212b, 0x000b0003, 0x2b402c0b    ; 064b0: v_dual_add_nc_u32 v11, v43, v11 :: v_dual_bitop2_b32 v43, s3, v44 bitop3:0x40
    dd 0x364848ff, 0x00ff00ff    ; 064bc: v_and_b32_e32 v36, 0xff00ff, v36
    dd 0x36584aff, 0x00ff00ff    ; 064c4: v_and_b32_e32 v44, 0xff00ff, v37
    dd 0x365a5aff, 0x00ff00ff    ; 064cc: v_and_b32_e32 v45, 0xff00ff, v45
    dd 0xbf870214    ; 064d4: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xcf550088, 0x0025012b, 0x13001325    ; 064d8: v_dual_lshrrev_b32 v37, 8, v37 :: v_dual_add_nc_u32 v19, v43, v19
    dd 0x4a2e2f24    ; 064e4: v_add_nc_u32_e32 v23, v36, v23
    dd 0xbf870193    ; 064e8: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf41012c, 0x0034012d, 0x2b003324    ; 064ec: v_dual_add_nc_u32 v36, v44, v52 :: v_dual_add_nc_u32 v43, v45, v51
    dd 0x364a4aff, 0x00ff00ff    ; 064f8: v_and_b32_e32 v37, 0xff00ff, v37
    dd 0xd6550026, 0x049a552e    ; 06500: v_add3_u32 v38, v46, v42, v38
    dd 0x980380c1    ; 06508: s_cselect_b32 s3, -1, 0
    dd 0xbf0c8804    ; 0650c: s_bitcmp0_b32 s4, 8
    dd 0xbfc00007    ; 06510: s_wait_loadcnt 0x7
    dd 0xcf249080, 0x03200080, 0x2c03212a    ; 06514: v_dual_cndmask_b32 v42, 0, v32, s3 :: v_dual_cndmask_b32 v44, 0, v33, s3
    dd 0xcf250080, 0x03220125, 0x1b001b2d    ; 06520: v_dual_cndmask_b32 v45, 0, v34, s3 :: v_dual_add_nc_u32 v27, v37, v27
    dd 0x364a4cff, 0x00ff00ff    ; 0652c: v_and_b32_e32 v37, 0xff00ff, v38
    dd 0x324c4c88    ; 06534: v_lshrrev_b32_e32 v38, 8, v38
    dd 0x980380c1    ; 06538: s_cselect_b32 s3, -1, 0
    dd 0xbf0c8906    ; 0653c: s_bitcmp0_b32 s6, 9
    dd 0xcf249080, 0x03200080, 0x21032120    ; 06540: v_dual_cndmask_b32 v32, 0, v32, s3 :: v_dual_cndmask_b32 v33, 0, v33, s3
    dd 0xcf250080, 0x03220125, 0x25003822    ; 0654c: v_dual_cndmask_b32 v34, 0, v34, s3 :: v_dual_add_nc_u32 v37, v37, v56
    dd 0x364c4cff, 0x00ff00ff    ; 06558: v_and_b32_e32 v38, 0xff00ff, v38
    dd 0x980380c1    ; 06560: s_cselect_b32 s3, -1, 0
    dd 0xbf0c8904    ; 06564: s_bitcmp0_b32 s4, 9
    dd 0xbfc00006    ; 06568: s_wait_loadcnt 0x6
    dd 0xcf249080, 0x031c0080, 0x2f031d2e    ; 0656c: v_dual_cndmask_b32 v46, 0, v28, s3 :: v_dual_cndmask_b32 v47, 0, v29, s3
    dd 0xcf250080, 0x031e0126, 0x23002330    ; 06578: v_dual_cndmask_b32 v48, 0, v30, s3 :: v_dual_add_nc_u32 v35, v38, v35
    dd 0x980380c1    ; 06584: s_cselect_b32 s3, -1, 0
    dd 0xbf870482    ; 06588: s_delay_alu instid0(VALU_DEP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf40912e, 0x002a0080, 0x1c031c26    ; 0658c: v_dual_add_nc_u32 v38, v46, v42 :: v_dual_cndmask_b32 v28, 0, v28, s3
    dd 0xcf249080, 0x031d0080, 0x1e031e1d    ; 06598: v_dual_cndmask_b32 v29, 0, v29, s3 :: v_dual_cndmask_b32 v30, 0, v30, s3
    dd 0xbf870113    ; 065a4: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcf41012f, 0x002c0130, 0x2c002d2a    ; 065a8: v_dual_add_nc_u32 v42, v47, v44 :: v_dual_add_nc_u32 v44, v48, v45
    dd 0xcf41011c, 0x0020011d, 0x1d00211c    ; 065b4: v_dual_add_nc_u32 v28, v28, v32 :: v_dual_add_nc_u32 v29, v29, v33
    dd 0xbf870003    ; 065c0: s_delay_alu instid0(VALU_DEP_3)
    dd 0x4a3c451e    ; 065c4: v_add_nc_u32_e32 v30, v30, v34
    dd 0xbf0c8a06    ; 065c8: s_bitcmp0_b32 s6, 10
    dd 0x980380c1    ; 065cc: s_cselect_b32 s3, -1, 0
    dd 0xbf0c8a04    ; 065d0: s_bitcmp0_b32 s4, 10
    dd 0xbfc00005    ; 065d4: s_wait_loadcnt 0x5
    dd 0xcf249080, 0x03180080, 0x21031920    ; 065d8: v_dual_cndmask_b32 v32, 0, v24, s3 :: v_dual_cndmask_b32 v33, 0, v25, s3
    dd 0xd5010022, 0x000e3480    ; 065e4: v_cndmask_b32_e64 v34, 0, v26, s3
    dd 0x980380c1    ; 065ec: s_cselect_b32 s3, -1, 0
    dd 0xbf0c8b06    ; 065f0: s_bitcmp0_b32 s6, 11
    dd 0xcf249080, 0x03180080, 0x19031918    ; 065f4: v_dual_cndmask_b32 v24, 0, v24, s3 :: v_dual_cndmask_b32 v25, 0, v25, s3
    dd 0xd501001a, 0x000e3480    ; 06600: v_cndmask_b32_e64 v26, 0, v26, s3
    dd 0x980380c1    ; 06608: s_cselect_b32 s3, -1, 0
    dd 0xbf0c8b04    ; 0660c: s_bitcmp0_b32 s4, 11
    dd 0xbfc00004    ; 06610: s_wait_loadcnt 0x4
    dd 0xcf249080, 0x03140080, 0x2e03152d    ; 06614: v_dual_cndmask_b32 v45, 0, v20, s3 :: v_dual_cndmask_b32 v46, 0, v21, s3
    dd 0xd501002f, 0x000e2c80    ; 06620: v_cndmask_b32_e64 v47, 0, v22, s3
    dd 0x980380c1    ; 06628: s_cselect_b32 s3, -1, 0
    dd 0xbf0c8c06    ; 0662c: s_bitcmp0_b32 s6, 12
    dd 0xcf249080, 0x03140080, 0x15031514    ; 06630: v_dual_cndmask_b32 v20, 0, v20, s3 :: v_dual_cndmask_b32 v21, 0, v21, s3
    dd 0xd5010016, 0x000e2c80    ; 0663c: v_cndmask_b32_e64 v22, 0, v22, s3
    dd 0xd6550020, 0x04b64126    ; 06644: v_add3_u32 v32, v38, v32, v45
    dd 0xd6550021, 0x04ba432a    ; 0664c: v_add3_u32 v33, v42, v33, v46
    dd 0xd6550022, 0x04be452c    ; 06654: v_add3_u32 v34, v44, v34, v47
    dd 0xd6550014, 0x0452311c    ; 0665c: v_add3_u32 v20, v28, v24, v20
    dd 0xd6550015, 0x0456331d    ; 06664: v_add3_u32 v21, v29, v25, v21
    dd 0xbe8300ff, 0x00ff00ff    ; 0666c: s_mov_b32 s3, 0xff00ff
    dd 0xbf8704a9    ; 06674: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf552088, 0x00200003, 0x19402018    ; 06678: v_dual_lshrrev_b32 v24, 8, v32 :: v_dual_bitop2_b32 v25, s3, v32 bitop3:0x40
    dd 0xbe8300ff, 0x00ff00ff    ; 06684: s_mov_b32 s3, 0xff00ff
    dd 0xcf552088, 0x00210003, 0x1c40211d    ; 0668c: v_dual_lshrrev_b32 v29, 8, v33 :: v_dual_bitop2_b32 v28, s3, v33 bitop3:0x40
    dd 0x364044ff, 0x00ff00ff    ; 06698: v_and_b32_e32 v32, 0xff00ff, v34
    dd 0xbe8300ff, 0x00ff00ff    ; 066a0: s_mov_b32 s3, 0xff00ff
    dd 0xbf8704a9    ; 066a8: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf552088, 0x00220003, 0x18401821    ; 066ac: v_dual_lshrrev_b32 v33, 8, v34 :: v_dual_bitop2_b32 v24, s3, v24 bitop3:0x40
    dd 0xbe8300ff, 0x00ff00ff    ; 066b8: s_mov_b32 s3, 0xff00ff
    dd 0xcf552088, 0x00140003, 0x1d401d22    ; 066c0: v_dual_lshrrev_b32 v34, 8, v20 :: v_dual_bitop2_b32 v29, s3, v29 bitop3:0x40
    dd 0x362828ff, 0x00ff00ff    ; 066cc: v_and_b32_e32 v20, 0xff00ff, v20
    dd 0x364c2aff, 0x00ff00ff    ; 066d4: v_and_b32_e32 v38, 0xff00ff, v21
    dd 0x364242ff, 0x00ff00ff    ; 066dc: v_and_b32_e32 v33, 0xff00ff, v33
    dd 0xbe8300ff, 0x00ff00ff    ; 066e4: s_mov_b32 s3, 0xff00ff
    dd 0xbf870009    ; 066ec: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf552088, 0x00150003, 0x22402215    ; 066f0: v_dual_lshrrev_b32 v21, 8, v21 :: v_dual_bitop2_b32 v34, s3, v34 bitop3:0x40
    dd 0xd6550016, 0x045a351e    ; 066fc: v_add3_u32 v22, v30, v26, v22
    dd 0x980380c1    ; 06704: s_cselect_b32 s3, -1, 0
    dd 0xbf0c8c04    ; 06708: s_bitcmp0_b32 s4, 12
    dd 0xbfc00003    ; 0670c: s_wait_loadcnt 0x3
    dd 0xcf249080, 0x03100080, 0x1e03111a    ; 06710: v_dual_cndmask_b32 v26, 0, v16, s3 :: v_dual_cndmask_b32 v30, 0, v17, s3
    dd 0xbe8700ff, 0x00ff00ff    ; 0671c: s_mov_b32 s7, 0xff00ff
    dd 0xbf870009    ; 06724: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf252080, 0x03120007, 0x1540152a    ; 06728: v_dual_cndmask_b32 v42, 0, v18, s3 :: v_dual_bitop2_b32 v21, s7, v21 bitop3:0x40
    dd 0x36582cff, 0x00ff00ff    ; 06734: v_and_b32_e32 v44, 0xff00ff, v22
    dd 0x322c2c88    ; 0673c: v_lshrrev_b32_e32 v22, 8, v22
    dd 0x980380c1    ; 06740: s_cselect_b32 s3, -1, 0
    dd 0xbf0c8d06    ; 06744: s_bitcmp0_b32 s6, 13
    dd 0xcf249080, 0x03100080, 0x11031110    ; 06748: v_dual_cndmask_b32 v16, 0, v16, s3 :: v_dual_cndmask_b32 v17, 0, v17, s3
    dd 0xd5010012, 0x000e2480    ; 06754: v_cndmask_b32_e64 v18, 0, v18, s3
    dd 0x362c2cff, 0x00ff00ff    ; 0675c: v_and_b32_e32 v22, 0xff00ff, v22
    dd 0x980380c1    ; 06764: s_cselect_b32 s3, -1, 0
    dd 0xbf0c8d04    ; 06768: s_bitcmp0_b32 s4, 13
    dd 0xbfc00002    ; 0676c: s_wait_loadcnt 0x2
    dd 0xcf249080, 0x030c0080, 0x2e030d2d    ; 06770: v_dual_cndmask_b32 v45, 0, v12, s3 :: v_dual_cndmask_b32 v46, 0, v13, s3
    dd 0xd501002f, 0x000e1c80    ; 0677c: v_cndmask_b32_e64 v47, 0, v14, s3
    dd 0x980380c1    ; 06784: s_cselect_b32 s3, -1, 0
    dd 0xbf0c8e06    ; 06788: s_bitcmp0_b32 s6, 14
    dd 0xcf249080, 0x030c0080, 0x0d030d0c    ; 0678c: v_dual_cndmask_b32 v12, 0, v12, s3 :: v_dual_cndmask_b32 v13, 0, v13, s3
    dd 0xd501000e, 0x000e1c80    ; 06798: v_cndmask_b32_e64 v14, 0, v14, s3
    dd 0x4a34352d    ; 067a0: v_add_nc_u32_e32 v26, v45, v26
    dd 0x4a3c3d2e    ; 067a4: v_add_nc_u32_e32 v30, v46, v30
    dd 0xbf870214    ; 067a8: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xcf41012f, 0x002a010c, 0x0c00102a    ; 067ac: v_dual_add_nc_u32 v42, v47, v42 :: v_dual_add_nc_u32 v12, v12, v16
    dd 0xcf41010d, 0x0011010e, 0x0e00120d    ; 067b8: v_dual_add_nc_u32 v13, v13, v17 :: v_dual_add_nc_u32 v14, v14, v18
    dd 0x980380c1    ; 067c4: s_cselect_b32 s3, -1, 0
    dd 0xbf0c8e04    ; 067c8: s_bitcmp0_b32 s4, 14
    dd 0xbfc00001    ; 067cc: s_wait_loadcnt 0x1
    dd 0xcf249080, 0x03080080, 0x11030910    ; 067d0: v_dual_cndmask_b32 v16, 0, v8, s3 :: v_dual_cndmask_b32 v17, 0, v9, s3
    dd 0xd5010012, 0x000e1480    ; 067dc: v_cndmask_b32_e64 v18, 0, v10, s3
    dd 0x980380c1    ; 067e4: s_cselect_b32 s3, -1, 0
    dd 0xbf0c8f06    ; 067e8: s_bitcmp0_b32 s6, 15
    dd 0xcf249080, 0x03080080, 0x09030908    ; 067ec: v_dual_cndmask_b32 v8, 0, v8, s3 :: v_dual_cndmask_b32 v9, 0, v9, s3
    dd 0xd501000a, 0x000e1480    ; 067f8: v_cndmask_b32_e64 v10, 0, v10, s3
    dd 0x980380c1    ; 06800: s_cselect_b32 s3, -1, 0
    dd 0xbf0c8f04    ; 06804: s_bitcmp0_b32 s4, 15
    dd 0xbfc00000    ; 06808: s_wait_loadcnt 0x0
    dd 0xcf249080, 0x03040080, 0x2e03052d    ; 0680c: v_dual_cndmask_b32 v45, 0, v4, s3 :: v_dual_cndmask_b32 v46, 0, v5, s3
    dd 0xd501002f, 0x000e0c80    ; 06818: v_cndmask_b32_e64 v47, 0, v6, s3
    dd 0x980380c1    ; 06820: s_cselect_b32 s3, -1, 0
    dd 0xbf870009    ; 06824: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf249080, 0x03040080, 0x05030504    ; 06828: v_dual_cndmask_b32 v4, 0, v4, s3 :: v_dual_cndmask_b32 v5, 0, v5, s3
    dd 0xd5010006, 0x000e0c80    ; 06834: v_cndmask_b32_e64 v6, 0, v6, s3
    dd 0xd6550010, 0x04b6211a    ; 0683c: v_add3_u32 v16, v26, v16, v45
    dd 0xd6550011, 0x04ba231e    ; 06844: v_add3_u32 v17, v30, v17, v46
    dd 0xd6550012, 0x04be252a    ; 0684c: v_add3_u32 v18, v42, v18, v47
    dd 0xd6550004, 0x0412110c    ; 06854: v_add3_u32 v4, v12, v8, v4
    dd 0xd6550005, 0x0416130d    ; 0685c: v_add3_u32 v5, v13, v9, v5
    dd 0xd6550006, 0x041a150e    ; 06864: v_add3_u32 v6, v14, v10, v6
    dd 0xbe8300ff, 0x00ff00ff    ; 0686c: s_mov_b32 s3, 0xff00ff
    dd 0xbf8704a9    ; 06874: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf552088, 0x00100003, 0x08401009    ; 06878: v_dual_lshrrev_b32 v9, 8, v16 :: v_dual_bitop2_b32 v8, s3, v16 bitop3:0x40
    dd 0xbe8300ff, 0x00ff00ff    ; 06884: s_mov_b32 s3, 0xff00ff
    dd 0xcf552088, 0x00110003, 0x0a40110c    ; 0688c: v_dual_lshrrev_b32 v12, 8, v17 :: v_dual_bitop2_b32 v10, s3, v17 bitop3:0x40
    dd 0xbe8300ff, 0x00ff00ff    ; 06898: s_mov_b32 s3, 0xff00ff
    dd 0xbf8704b9    ; 068a0: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf552088, 0x00120003, 0x0d40120e    ; 068a4: v_dual_lshrrev_b32 v14, 8, v18 :: v_dual_bitop2_b32 v13, s3, v18 bitop3:0x40
    dd 0x362008ff, 0x00ff00ff    ; 068b0: v_and_b32_e32 v16, 0xff00ff, v4
    dd 0xbe8300ff, 0x00ff00ff    ; 068b8: s_mov_b32 s3, 0xff00ff
    dd 0xcf552088, 0x00040003, 0x11400504    ; 068c0: v_dual_lshrrev_b32 v4, 8, v4 :: v_dual_bitop2_b32 v17, s3, v5 bitop3:0x40
    dd 0xbe8300ff, 0x00ff00ff    ; 068cc: s_mov_b32 s3, 0xff00ff
    dd 0xbf870009    ; 068d4: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf552088, 0x00050003, 0x12400605    ; 068d8: v_dual_lshrrev_b32 v5, 8, v5 :: v_dual_bitop2_b32 v18, s3, v6 bitop3:0x40
    dd 0x320c0c88    ; 068e4: v_lshrrev_b32_e32 v6, 8, v6
    dd 0xd6550007, 0x04223307    ; 068e8: v_add3_u32 v7, v7, v25, v8
    dd 0x361012ff, 0x00ff00ff    ; 068f0: v_and_b32_e32 v8, 0xff00ff, v9
    dd 0xd6550009, 0x042a3929    ; 068f8: v_add3_u32 v9, v41, v28, v10
    dd 0x361418ff, 0x00ff00ff    ; 06900: v_and_b32_e32 v10, 0xff00ff, v12
    dd 0xd655000d, 0x04364128    ; 06908: v_add3_u32 v13, v40, v32, v13
    dd 0x36181cff, 0x00ff00ff    ; 06910: v_and_b32_e32 v12, 0xff00ff, v14
    dd 0xd655000e, 0x04422917    ; 06918: v_add3_u32 v14, v23, v20, v16
    dd 0x360808ff, 0x00ff00ff    ; 06920: v_and_b32_e32 v4, 0xff00ff, v4
    dd 0xd6550010, 0x04464d24    ; 06928: v_add3_u32 v16, v36, v38, v17
    dd 0x360a0aff, 0x00ff00ff    ; 06930: v_and_b32_e32 v5, 0xff00ff, v5
    dd 0xd6550011, 0x044a5925    ; 06938: v_add3_u32 v17, v37, v44, v18
    dd 0x360c0cff, 0x00ff00ff    ; 06940: v_and_b32_e32 v6, 0xff00ff, v6
    dd 0xd6550014, 0x04223127    ; 06948: v_add3_u32 v20, v39, v24, v8
    dd 0xd655000b, 0x042a3b0b    ; 06950: v_add3_u32 v11, v11, v29, v10
    dd 0xd6550013, 0x04324313    ; 06958: v_add3_u32 v19, v19, v33, v12
    dd 0xbe8300ff, 0x000007ff    ; 06960: s_mov_b32 s3, 0x7ff
    dd 0xbf8704a9    ; 06968: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf552090, 0x00070003, 0x0840070a    ; 0696c: v_dual_lshrrev_b32 v10, 16, v7 :: v_dual_bitop2_b32 v8, s3, v7 bitop3:0x40
    dd 0xbe8300ff, 0x000007ff    ; 06978: s_mov_b32 s3, 0x7ff
    dd 0xcf552090, 0x00090003, 0x0c400912    ; 06980: v_dual_lshrrev_b32 v18, 16, v9 :: v_dual_bitop2_b32 v12, s3, v9 bitop3:0x40
    dd 0xbe8300ff, 0x000007ff    ; 0698c: s_mov_b32 s3, 0x7ff
    dd 0xbf8704d9    ; 06994: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_4) | instid1(SALU_CYCLE_1)
    dd 0xcf552090, 0x000d0003, 0x17400d18    ; 06998: v_dual_lshrrev_b32 v24, 16, v13 :: v_dual_bitop2_b32 v23, s3, v13 bitop3:0x40
    dd 0xd6550019, 0x0412452b    ; 069a4: v_add3_u32 v25, v43, v34, v4
    dd 0xd6550005, 0x04162b1b    ; 069ac: v_add3_u32 v5, v27, v21, v5
    dd 0xd6550015, 0x041a2d23    ; 069b4: v_add3_u32 v21, v35, v22, v6
    dd 0xbe8300ff, 0x000007ff    ; 069bc: s_mov_b32 s3, 0x7ff
    dd 0xcf552090, 0x000e0003, 0x04400e06    ; 069c4: v_dual_lshrrev_b32 v6, 16, v14 :: v_dual_bitop2_b32 v4, s3, v14 bitop3:0x40
    dd 0x361c20ff, 0x000007ff    ; 069d0: v_and_b32_e32 v14, 0x7ff, v16
    dd 0xbe8300ff, 0x000007ff    ; 069d8: s_mov_b32 s3, 0x7ff
    dd 0xbf8704d9    ; 069e0: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_4) | instid1(SALU_CYCLE_1)
    dd 0xcf552090, 0x00100003, 0x16401110    ; 069e4: v_dual_lshrrev_b32 v16, 16, v16 :: v_dual_bitop2_b32 v22, s3, v17 bitop3:0x40
    dd 0xcf550090, 0x0011008f, 0x1a000811    ; 069f0: v_dual_lshrrev_b32 v17, 16, v17 :: v_dual_add_nc_u32 v26, 15, v8
    dd 0x363628ff, 0x000007ff    ; 069fc: v_and_b32_e32 v27, 0x7ff, v20
    dd 0xcf41508f, 0x000a0090, 0x1d00141c    ; 06a04: v_dual_add_nc_u32 v28, 15, v10 :: v_dual_lshrrev_b32 v29, 16, v20
    dd 0xbe8300ff, 0x000007ff    ; 06a10: s_mov_b32 s3, 0x7ff
    dd 0xcf41208f, 0x000c0003, 0x20400b1e    ; 06a18: v_dual_add_nc_u32 v30, 15, v12 :: v_dual_bitop2_b32 v32, s3, v11 bitop3:0x40
    dd 0xcf41508f, 0x00120090, 0x21000b12    ; 06a24: v_dual_add_nc_u32 v18, 15, v18 :: v_dual_lshrrev_b32 v33, 16, v11
    dd 0x4a2e2e8f    ; 06a30: v_add_nc_u32_e32 v23, 15, v23
    dd 0x364426ff, 0x000007ff    ; 06a34: v_and_b32_e32 v34, 0x7ff, v19
    dd 0xcf41508f, 0x00180090, 0x23001318    ; 06a3c: v_dual_add_nc_u32 v24, 15, v24 :: v_dual_lshrrev_b32 v35, 16, v19
    dd 0xd6560004, 0x04112107    ; 06a48: v_lshl_or_b32 v4, v7, 16, v4
    dd 0x364832ff, 0x000007ff    ; 06a50: v_and_b32_e32 v36, 0x7ff, v25
    dd 0xd6570006, 0x0419ff07, 0x07ff0000    ; 06a58: v_and_or_b32 v6, v7, 0x7ff0000, v6
    dd 0x320e3290    ; 06a64: v_lshrrev_b32_e32 v7, 16, v25
    dd 0xd6560008, 0x04392109    ; 06a68: v_lshl_or_b32 v8, v9, 16, v14
    dd 0x361c0aff, 0x000007ff    ; 06a70: v_and_b32_e32 v14, 0x7ff, v5
    dd 0xd657000a, 0x0441ff09, 0x07ff0000    ; 06a78: v_and_or_b32 v10, v9, 0x7ff0000, v16
    dd 0x320a0a90    ; 06a84: v_lshrrev_b32_e32 v5, 16, v5
    dd 0xd656000c, 0x0459210d    ; 06a88: v_lshl_or_b32 v12, v13, 16, v22
    dd 0x36122aff, 0x000007ff    ; 06a90: v_and_b32_e32 v9, 0x7ff, v21
    dd 0xd6570010, 0x0445ff0d, 0x07ff0000    ; 06a98: v_and_or_b32 v16, v13, 0x7ff0000, v17
    dd 0xcf555090, 0x00150084, 0x11001a0d    ; 06aa4: v_dual_lshrrev_b32 v13, 16, v21 :: v_dual_lshrrev_b32 v17, 4, v26
    dd 0xcf41508f, 0x001b0084, 0x19001c15    ; 06ab0: v_dual_add_nc_u32 v21, 15, v27 :: v_dual_lshrrev_b32 v25, 4, v28
    dd 0xcf41508f, 0x001d0084, 0x1d001e1b    ; 06abc: v_dual_add_nc_u32 v27, 15, v29 :: v_dual_lshrrev_b32 v29, 4, v30
    dd 0xcf41508f, 0x00200084, 0x2000121e    ; 06ac8: v_dual_add_nc_u32 v30, 15, v32 :: v_dual_lshrrev_b32 v32, 4, v18
    dd 0xcf41508f, 0x00210084, 0x17001721    ; 06ad4: v_dual_add_nc_u32 v33, 15, v33 :: v_dual_lshrrev_b32 v23, 4, v23
    dd 0xcf41508f, 0x00220084, 0x25001822    ; 06ae0: v_dual_add_nc_u32 v34, 15, v34 :: v_dual_lshrrev_b32 v37, 4, v24
    dd 0x4a46468f    ; 06aec: v_add_nc_u32_e32 v35, 15, v35
    dd 0xd6560012, 0x04912114    ; 06af0: v_lshl_or_b32 v18, v20, 16, v36
    dd 0xd6570014, 0x041dff14, 0x07ff0000    ; 06af8: v_and_or_b32 v20, v20, 0x7ff0000, v7
    dd 0xd6560016, 0x0439210b    ; 06b04: v_lshl_or_b32 v22, v11, 16, v14
    dd 0xd6570018, 0x0415ff0b, 0x07ff0000    ; 06b0c: v_and_or_b32 v24, v11, 0x7ff0000, v5
    dd 0xd656001a, 0x04252113    ; 06b18: v_lshl_or_b32 v26, v19, 16, v9
    dd 0xd657001c, 0x0435ff13, 0x07ff0000    ; 06b20: v_and_or_b32 v28, v19, 0x7ff0000, v13
    dd 0xcf555084, 0x00150084, 0x07001b05    ; 06b2c: v_dual_lshrrev_b32 v5, 4, v21 :: v_dual_lshrrev_b32 v7, 4, v27
    dd 0xcf555084, 0x001e0084, 0x0b002109    ; 06b38: v_dual_lshrrev_b32 v9, 4, v30 :: v_dual_lshrrev_b32 v11, 4, v33
    dd 0xcf555084, 0x00220084, 0x0e00230d    ; 06b44: v_dual_lshrrev_b32 v13, 4, v34 :: v_dual_lshrrev_b32 v14, 4, v35
    dd 0xbf870093    ; 06b50: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a2a2305    ; 06b54: v_add_nc_u32_e32 v21, v5, v17
    dd 0x4a323315    ; 06b58: v_add_nc_u32_e32 v25, v21, v25
    dd 0xbf870091    ; 06b5c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a360f19    ; 06b60: v_add_nc_u32_e32 v27, v25, v7
    dd 0x4a3a3b1b    ; 06b64: v_add_nc_u32_e32 v29, v27, v29
    dd 0xbf870091    ; 06b68: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a3c131d    ; 06b6c: v_add_nc_u32_e32 v30, v29, v9
    dd 0x4a40411e    ; 06b70: v_add_nc_u32_e32 v32, v30, v32
    dd 0xbf870091    ; 06b74: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a421720    ; 06b78: v_add_nc_u32_e32 v33, v32, v11
    dd 0x4a442f21    ; 06b7c: v_add_nc_u32_e32 v34, v33, v23
    dd 0xbf870091    ; 06b80: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a461b22    ; 06b84: v_add_nc_u32_e32 v35, v34, v13
    dd 0xd6550005, 0x043a4b23    ; 06b88: v_add3_u32 v5, v35, v37, v14
    dd 0xbf870091    ; 06b90: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a0e0afa, 0xff091105    ; 06b94: v_add_nc_u32_dpp v7, v5, v5 row_shr:1 row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0x4a0e0efa, 0xff091207    ; 06b9c: v_add_nc_u32_dpp v7, v7, v7 row_shr:2 row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0xbf870091    ; 06ba4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a0e0efa, 0xff091407    ; 06ba8: v_add_nc_u32_dpp v7, v7, v7 row_shr:4 row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0x4a0e0efa, 0xff091807    ; 06bb0: v_add_nc_u32_dpp v7, v7, v7 row_shr:8 row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0xbf870091    ; 06bb8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd7600003, 0x02011f07    ; 06bbc: v_readlane_b32 s3, v7, 15
    dd 0xd5010009, 0x01a80680    ; 06bc4: v_cndmask_b32_e64 v9, 0, s3, vcc_lo
    dd 0xbf870091    ; 06bcc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a0e1307    ; 06bd0: v_add_nc_u32_e32 v7, v7, v9
    dd 0x4c0a0b07    ; 06bd4: v_sub_nc_u32_e32 v5, v7, v5
    dd 0xd7600003, 0x02013f07    ; 06bd8: v_readlane_b32 s3, v7, 31
    dd 0xbf870002    ; 06be0: s_delay_alu instid0(VALU_DEP_2)
    dd 0x4a262305    ; 06be4: v_add_nc_u32_e32 v19, v5, v17
    dd 0x4a0e2b05    ; 06be8: v_add_nc_u32_e32 v7, v5, v21
    dd 0xcf410105, 0x00190105, 0x09001b15    ; 06bec: v_dual_add_nc_u32 v21, v5, v25 :: v_dual_add_nc_u32 v9, v5, v27
    dd 0x4a2e3b05    ; 06bf8: v_add_nc_u32_e32 v23, v5, v29
    dd 0xbf883f9f    ; 06bfc: s_wait_alu depctr_va_vdst(3)
    dd 0xd9382000, 0x00120403    ; 06c00: ds_store_2addr_b64 v3, v[4:5], v[18:19] offset1:32
    dd 0x4a163d05    ; 06c08: v_add_nc_u32_e32 v11, v5, v30
    dd 0xbf882f9f    ; 06c0c: s_wait_alu depctr_va_vdst(2)
    dd 0xd9386040, 0x00140603    ; 06c10: ds_store_2addr_b64 v3, v[6:7], v[20:21] offset0:64 offset1:96
    dd 0x4a324105    ; 06c18: v_add_nc_u32_e32 v25, v5, v32
    dd 0xbf882f9f    ; 06c1c: s_wait_alu depctr_va_vdst(2)
    dd 0xd938a080, 0x00160803    ; 06c20: ds_store_2addr_b64 v3, v[8:9], v[22:23] offset0:128 offset1:160
    dd 0xcf410105, 0x00210105, 0x1b00220d    ; 06c28: v_dual_add_nc_u32 v13, v5, v33 :: v_dual_add_nc_u32 v27, v5, v34
    dd 0x4a224705    ; 06c34: v_add_nc_u32_e32 v17, v5, v35
    dd 0xbf882f9f    ; 06c38: s_wait_alu depctr_va_vdst(2)
    dd 0xd938e0c0, 0x00180a03    ; 06c3c: ds_store_2addr_b64 v3, v[10:11], v[24:25] offset0:192 offset1:224
    dd 0xbf881f9f    ; 06c44: s_wait_alu depctr_va_vdst(1)
    dd 0xd9382000, 0x001a0c1f    ; 06c48: ds_store_2addr_b64 v31, v[12:13], v[26:27] offset1:32
    dd 0x4a3a4b11    ; 06c50: v_add_nc_u32_e32 v29, v17, v37
    dd 0xbf880f9f    ; 06c54: s_wait_alu depctr_va_vdst(0)
    dd 0xd9386040, 0x001c101f    ; 06c58: ds_store_2addr_b64 v31, v[16:17], v[28:29] offset0:64 offset1:96
    dd 0xbe842000    ; 06c60: s_and_saveexec_b32 s4, s0
    dd 0xbfa5000b    ; 06c64: s_cbranch_execz 11
    dd 0xbf068035    ; 06c68: s_cmp_eq_u32 s53, 0
    dd 0xbf88ff8b    ; 06c6c: s_wait_alu depctr_vm_vsrc(2)
    dd 0x7e060280    ; 06c70: v_mov_b32_e32 v3, 0
    dd 0x980080c1    ; 06c74: s_cselect_b32 s0, -1, 0
    dd 0x91057e05    ; 06c78: s_and_not1_b32 s5, s5, exec_lo
    dd 0x8b007e00    ; 06c7c: s_and_b32 s0, s0, exec_lo
    dd 0x7e080203    ; 06c80: v_mov_b32_e32 v4, s3
    dd 0x8c050005    ; 06c84: s_or_b32 s5, s5, s0
    dd 0xbf880f9f    ; 06c88: s_wait_alu depctr_va_vdst(0)
    dd 0xd834c604, 0x00000403    ; 06c8c: ds_store_b32 v3, v4 offset:50692
    dd 0x8c7e047e    ; 06c94: s_or_b32 exec_lo, exec_lo, s4
    dd 0xbe802005    ; 06c98: s_and_saveexec_b32 s0, s5
    dd 0xbfa5000a    ; 06c9c: s_cbranch_execz 10
    dd 0xbf0b3703    ; 06ca0: s_cmp_le_u32 s3, s55
    dd 0xbf88ff83    ; 06ca4: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e060280    ; 06ca8: v_mov_b32_e32 v3, 0
    dd 0x9803c103    ; 06cac: s_cselect_b32 s3, s3, -1
    dd 0xbfc00000    ; 06cb0: s_wait_loadcnt 0x0
    dd 0x7e080203    ; 06cb4: v_mov_b32_e32 v4, s3
    dd 0xbf880f9f    ; 06cb8: s_wait_alu depctr_va_vdst(0)
    dd 0xee068038, 0x02000000, 0x00000003    ; 06cbc: global_store_b32 v3, v4, s[56:57]
    dd 0xbfc50000    ; 06cc8: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 06ccc: s_or_b32 exec_lo, exec_lo, s0
    dd 0xbfc00001    ; 06cd0: s_wait_loadcnt 0x1
    dd 0xbf88ff83    ; 06cd4: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd635000a, 0x0401fe35, 0x000000c0    ; 06cd8: v_mad_u32 v10, s53, 0xc0, v0
    dd 0xbe802002    ; 06ce4: s_and_saveexec_b32 s0, s2
    dd 0xbfa5000d    ; 06ce8: s_cbranch_execz 13
    dd 0x7e160280    ; 06cec: v_mov_b32_e32 v11, 0
    dd 0xbfc00000    ; 06cf0: s_wait_loadcnt 0x0
    dd 0xbf870091    ; 06cf4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x3e081482    ; 06cf8: v_lshlrev_b64_e32 v[4:5], 2, v[10:11]
    dd 0x500c082e    ; 06cfc: v_add_nc_u64_e32 v[6:7], s[46:47], v[4:5]
    dd 0x50080830    ; 06d00: v_add_nc_u64_e32 v[4:5], s[48:49], v[4:5]
    dd 0xbf880f9f    ; 06d04: s_wait_alu depctr_va_vdst(0)
    dd 0xee06807c, 0x01000000, 0x00000006    ; 06d08: global_store_b32 v[6:7], v2, off
    dd 0xee06807c, 0x07800000, 0x00000004    ; 06d14: global_store_b32 v[4:5], v15, off
    dd 0xbfc50000    ; 06d20: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 06d24: s_or_b32 exec_lo, exec_lo, s0
    dd 0xbfc60000    ; 06d28: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 06d2c: s_barrier_signal -1
    dd 0x7e000280    ; 06d30: v_mov_b32_e32 v0, 0
    dd 0xbf94ffff    ; 06d34: s_barrier_wait 0xffff
    dd 0xbf880f9f    ; 06d38: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d8c604, 0x00000000    ; 06d3c: ds_load_b32 v0, v0 offset:50692
    dd 0xbfc60000    ; 06d44: s_wait_dscnt 0x0
    dd 0x7e000500    ; 06d48: v_readfirstlane_b32 s0, v0
    dd 0xbf0b3700    ; 06d4c: s_cmp_le_u32 s0, s55
    dd 0x980080c1    ; 06d50: s_cselect_b32 s0, -1, 0
    dd 0x8d01c101    ; 06d54: s_xor_b32 s1, s1, -1
    dd 0xbf870499    ; 06d58: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8b000001    ; 06d5c: s_and_b32 s0, s1, s0
    dd 0xbe812000    ; 06d60: s_and_saveexec_b32 s1, s0
    dd 0xbfa500a5    ; 06d64: s_cbranch_execz 165
    dd 0xbf88ff83    ; 06d68: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd72c0000, 0x0201ff02, 0x000000ab    ; 06d6c: v_mul_lo_u32 v0, v2, 0xab
    dd 0xd72c0003, 0x0201ff0a, 0x00005556    ; 06d78: v_mul_lo_u32 v3, v10, 0x5556
    dd 0xbfc00000    ; 06d84: s_wait_loadcnt 0x0
    dd 0xbf870091    ; 06d88: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf55508b, 0x00000091, 0x00000304    ; 06d8c: v_dual_lshrrev_b32 v4, 11, v0 :: v_dual_lshrrev_b32 v0, 17, v3
    dd 0x160608ff, 0x00fffff4    ; 06d98: v_mul_u32_u24_e32 v3, 0xfffff4, v4
    dd 0x30080883    ; 06da0: v_lshlrev_b32_e32 v4, 3, v4
    dd 0xbf870092    ; 06da4: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6470003, 0x02220503    ; 06da8: v_add_lshl_u32 v3, v3, v2, 8
    dd 0xd6550003, 0x03fe0903, 0x00013a10    ; 06db0: v_add3_u32 v3, v3, v4, 0x13a10
    dd 0xbf880f9f    ; 06dbc: s_wait_alu depctr_va_vdst(0)
    dd 0xd9d80000, 0x06000003    ; 06dc0: ds_load_b64 v[6:7], v3
    dd 0xbfc60000    ; 06dc8: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 06dcc: s_wait_alu depctr_vm_vsrc(0)
    dd 0x36060cff, 0x0000ffff    ; 06dd0: v_and_b32_e32 v3, 0xffff, v6
    dd 0xbf870091    ; 06dd8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a020303    ; 06ddc: v_add_nc_u32_e32 v1, v3, v1
    dd 0xcf552084, 0x0001008f, 0x0b400103    ; 06de0: v_dual_lshrrev_b32 v3, 4, v1 :: v_dual_bitop2_b32 v11, 15, v1 bitop3:0x40
    dd 0xbf870091    ; 06dec: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a080f03    ; 06df0: v_add_nc_u32_e32 v4, v3, v7
    dd 0xd6fa000c, 0x00c9ff04, 0x000000d0    ; 06df4: v_mad_nc_u64_u32 v[12:13], v4, 0xd0, s[50:51]
    dd 0xbe84007e    ; 06e00: s_mov_b32 s4, exec_lo
    dd 0xbf870003    ; 06e04: s_delay_alu instid0(VALU_DEP_3)
    dd 0x7d941680    ; 06e08: v_cmpx_eq_u32_e32 0, v11
    dd 0xbfa5006a    ; 06e0c: s_cbranch_execz 106
    dd 0xcf548090, 0x00060080, 0x05000003    ; 06e10: v_dual_lshrrev_b32 v3, 16, v6 :: v_dual_mov_b32 v5, 0
    dd 0xbf870091    ; 06e1c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4c100303    ; 06e20: v_sub_nc_u32_e32 v8, v3, v1
    dd 0x7c981090    ; 06e24: v_cmp_gt_u32_e32 vcc_lo, 16, v8
    dd 0x26061090    ; 06e28: v_min_u32_e32 v3, 16, v8
    dd 0xbf880f9f    ; 06e2c: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x01000000, 0x0000000c    ; 06e30: global_store_b128 v[12:13], v[2:5], off
    dd 0xbfc50000    ; 06e3c: s_wait_xcnt 0x0
    dd 0x8b7e6a7e    ; 06e40: s_and_b32 exec_lo, exec_lo, vcc_lo
    dd 0xbfa5005c    ; 06e44: s_cbranch_execz 92
    dd 0x4a020683    ; 06e48: v_add_nc_u32_e32 v1, 3, v3
    dd 0xbf88ff83    ; 06e4c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf8700a1    ; 06e50: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x360a029c    ; 06e54: v_and_b32_e32 v5, 28, v1
    dd 0xbe80007e    ; 06e58: s_mov_b32 s0, exec_lo
    dd 0x7d920b03    ; 06e5c: v_cmpx_lt_u32_e32 v3, v5
    dd 0xbfa50022    ; 06e60: s_cbranch_execz 34
    dd 0x4c020b03    ; 06e64: v_sub_nc_u32_e32 v1, v3, v5
    dd 0x7c981090    ; 06e68: v_cmp_gt_u32_e32 vcc_lo, 16, v8
    dd 0x7e060280    ; 06e6c: v_mov_b32_e32 v3, 0
    dd 0xbe810080    ; 06e70: s_mov_b32 s1, 0
    dd 0x02041090    ; 06e74: v_cndmask_b32_e32 v2, 16, v8, vcc_lo
    dd 0xbf870091    ; 06e78: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x30040482    ; 06e7c: v_lshlrev_b32_e32 v2, 2, v2
    dd 0xd6fa0006, 0x0409ff04, 0x000000d0    ; 06e80: v_mad_nc_u64_u32 v[6:7], v4, 0xd0, v[2:3]
    dd 0xbf870091    ; 06e8c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x500c0c32    ; 06e90: v_add_nc_u64_e32 v[6:7], s[50:51], v[6:7]
    dd 0x500c0cff, 0x00000050    ; 06e94: v_add_nc_u64_e32 v[6:7], 0x50, v[6:7]
    dd 0xbf880f9f    ; 06e9c: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850002    ; 06ea0: s_clause 0x2
    dd 0xee06807c, 0x00000000, 0xffffc006    ; 06ea4: global_store_b32 v[6:7], v0, off offset:-64
    dd 0xee06807c, 0x01800000, 0x00000006    ; 06eb0: global_store_b32 v[6:7], v3, off
    dd 0xee06807c, 0x01800000, 0x00004006    ; 06ebc: global_store_b32 v[6:7], v3, off offset:64
    dd 0xbfc50000    ; 06ec8: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 06ecc: s_wait_alu depctr_vm_vsrc(0)
    dd 0x500c0c84    ; 06ed0: v_add_nc_u64_e32 v[6:7], 4, v[6:7]
    dd 0xd7000201, 0x02010301    ; 06ed4: v_add_co_u32 v1, s2, v1, 1
    dd 0x8c010102    ; 06edc: s_or_b32 s1, s2, s1
    dd 0xbf870009    ; 06ee0: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x917e017e    ; 06ee4: s_and_not1_b32 exec_lo, exec_lo, s1
    dd 0xbfa6ffec    ; 06ee8: s_cbranch_execnz 65516
    dd 0x8c7e007e    ; 06eec: s_or_b32 exec_lo, exec_lo, s0
    dd 0x7c980a90    ; 06ef0: v_cmp_gt_u32_e32 vcc_lo, 16, v5
    dd 0x8b7e6a7e    ; 06ef4: s_and_b32 exec_lo, exec_lo, vcc_lo
    dd 0xbfa5002f    ; 06ef8: s_cbranch_execz 47
    dd 0xca200100, 0x010e0ac4    ; 06efc: v_dual_mov_b32 v1, v0 :: v_dual_add_nc_u32 v14, -4, v5
    dd 0x7e040300    ; 06f04: v_mov_b32_e32 v2, v0
    dd 0x7c981090    ; 06f08: v_cmp_gt_u32_e32 vcc_lo, 16, v8
    dd 0xcf208100, 0x00000080, 0x11000003    ; 06f0c: v_dual_mov_b32 v3, v0 :: v_dual_mov_b32 v17, 0
    dd 0xbe800080    ; 06f18: s_mov_b32 s0, 0
    dd 0xbf8704c9    ; 06f1c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_3) | instid1(SALU_CYCLE_1)
    dd 0xbe810000    ; 06f20: s_mov_b32 s1, s0
    dd 0x020a1090    ; 06f24: v_cndmask_b32_e32 v5, 16, v8, vcc_lo
    dd 0xbe820000    ; 06f28: s_mov_b32 s2, s0
    dd 0xbe830000    ; 06f2c: s_mov_b32 s3, s0
    dd 0x7e103a02    ; 06f30: v_mov_b64_e32 v[8:9], s[2:3]
    dd 0x7e0c3a00    ; 06f34: v_mov_b64_e32 v[6:7], s[0:1]
    dd 0xd6460005, 0x02310505    ; 06f38: v_lshl_add_u32 v5, v5, 2, 12
    dd 0xbf870091    ; 06f40: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x36200aff, 0x000000f0    ; 06f44: v_and_b32_e32 v16, 0xf0, v5
    dd 0xd6fa0004, 0x0441ff04, 0x000000d0    ; 06f4c: v_mad_nc_u64_u32 v[4:5], v4, 0xd0, v[16:17]
    dd 0xbf870091    ; 06f58: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x50080832    ; 06f5c: v_add_nc_u64_e32 v[4:5], s[50:51], v[4:5]
    dd 0x500808ff, 0x00000050    ; 06f60: v_add_nc_u64_e32 v[4:5], 0x50, v[4:5]
    dd 0xbf880f9f    ; 06f68: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850002    ; 06f6c: s_clause 0x2
    dd 0xee07407c, 0x00000000, 0xffffc004    ; 06f70: global_store_b128 v[4:5], v[0:3], off offset:-64
    dd 0xee07407c, 0x03000000, 0x00000004    ; 06f7c: global_store_b128 v[4:5], v[6:9], off
    dd 0xee07407c, 0x03000000, 0x00004004    ; 06f88: global_store_b128 v[4:5], v[6:9], off offset:64
    dd 0xbfc50000    ; 06f94: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 06f98: s_wait_alu depctr_vm_vsrc(0)
    dd 0x50080890    ; 06f9c: v_add_nc_u64_e32 v[4:5], 16, v[4:5]
    dd 0x4a1c1c84    ; 06fa0: v_add_nc_u32_e32 v14, 4, v14
    dd 0xbf8704a1    ; 06fa4: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x7c921c8b    ; 06fa8: v_cmp_lt_u32_e32 vcc_lo, 11, v14
    dd 0x8c00006a    ; 06fac: s_or_b32 s0, vcc_lo, s0
    dd 0x917e007e    ; 06fb0: s_and_not1_b32 exec_lo, exec_lo, s0
    dd 0xbfa6ffec    ; 06fb4: s_cbranch_execnz 65516
    dd 0x8c7e047e    ; 06fb8: s_or_b32 exec_lo, exec_lo, s4
    dd 0xbf88ff83    ; 06fbc: s_wait_alu depctr_vm_vsrc(0)
    dd 0xca220080, 0x03021682    ; 06fc0: v_dual_mov_b32 v3, 0 :: v_dual_lshlrev_b32 v2, 2, v11
    dd 0xbf870001    ; 06fc8: s_delay_alu instid0(VALU_DEP_1)
    dd 0x5004050c    ; 06fcc: v_add_nc_u64_e32 v[2:3], v[12:13], v[2:3]
    dd 0xbf880f9f    ; 06fd0: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850002    ; 06fd4: s_clause 0x2
    dd 0xee06807c, 0x00000000, 0x00001002    ; 06fd8: global_store_b32 v[2:3], v0, off offset:16
    dd 0xee06807c, 0x07800000, 0x00005002    ; 06fe4: global_store_b32 v[2:3], v15, off offset:80
    dd 0xee06807c, 0x05000000, 0x00009002    ; 06ff0: global_store_b32 v[2:3], v10, off offset:144
    dd 0xbfb60003    ; 06ffc: s_sendmsg sendmsg(MSG_DEALLOC_VGPRS)
    dd 0xbfb00000    ; 07000: s_endpgm
    dd 0x38000002    ; 07004: v_or_b32_e32 v0, s2, v0
    dd 0xbe80007e    ; 07008: s_mov_b32 s0, exec_lo
    dd 0xbf870001    ; 0700c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d940080    ; 07010: v_cmpx_eq_u32_e32 0, v0
    dd 0xbfa5fff9    ; 07014: s_cbranch_execz 65529
    dd 0xca100080, 0x000000c1    ; 07018: v_dual_mov_b32 v0, 0 :: v_dual_mov_b32 v1, -1
    dd 0xbf880f9f    ; 07020: s_wait_alu depctr_va_vdst(0)
    dd 0xee068038, 0x00800000, 0x00000000    ; 07024: global_store_b32 v0, v1, s[56:57]
    dd 0xbfb60003    ; 07030: s_sendmsg sendmsg(MSG_DEALLOC_VGPRS)
    dd 0xbfb00000    ; 07034: s_endpgm
    dd 0xbf94fffd    ; 07038: s_barrier_wait 0xfffd
    dd 0xbfb00000    ; 0703c: s_endpgm
    dd 0xd6fc7c04, 0x04185028    ; 07040: v_div_scale_f32 v4, null, s40, s40, v6
    dd 0xd6fc6a05, 0x04185106    ; 07048: v_div_scale_f32 v5, vcc_lo, v6, s40, v6
    dd 0xd6fc7c0a, 0x041c5028    ; 07050: v_div_scale_f32 v10, null, s40, s40, v7
    dd 0xbf870003    ; 07058: s_delay_alu instid0(VALU_DEP_3)
    dd 0x7e165504    ; 0705c: v_rcp_f32_e32 v11, v4
    dd 0xd6fc000c, 0x041c5107    ; 07060: v_div_scale_f32 v12, s0, v7, s40, v7
    dd 0xd6fc7c0d, 0x04085028    ; 07068: v_div_scale_f32 v13, null, s40, s40, v2
    dd 0xd6fc010e, 0x04085102    ; 07070: v_div_scale_f32 v14, s1, v2, s40, v2
    dd 0x7e1e550a    ; 07078: v_rcp_f32_e32 v15, v10
    dd 0xd6fc7c10, 0x040c5028    ; 0707c: v_div_scale_f32 v16, null, s40, s40, v3
    dd 0xd6fc0211, 0x040c5103    ; 07084: v_div_scale_f32 v17, s2, v3, s40, v3
    dd 0x7e24550d    ; 0708c: v_rcp_f32_e32 v18, v13
    dd 0xd6fc7c13, 0x04205028    ; 07090: v_div_scale_f32 v19, null, s40, s40, v8
    dd 0xd6fc0314, 0x04205108    ; 07098: v_div_scale_f32 v20, s3, v8, s40, v8
    dd 0x7e2a5510    ; 070a0: v_rcp_f32_e32 v21, v16
    dd 0xd6fc7c16, 0x04245028    ; 070a4: v_div_scale_f32 v22, null, s40, s40, v9
    dd 0xd6fc0417, 0x04245109    ; 070ac: v_div_scale_f32 v23, s4, v9, s40, v9
    dd 0x7e305513    ; 070b4: v_rcp_f32_e32 v24, v19
    dd 0xd6130019, 0x23ca1704    ; 070b8: v_fma_f32 v25, -v4, v11, 1.0
    dd 0xbf88ff97    ; 070c0: s_wait_alu depctr_vm_vsrc(5)
    dd 0xd613001a, 0x23ca1f0a    ; 070c4: v_fma_f32 v26, -v10, v15, 1.0
    dd 0xbf88ff93    ; 070cc: s_wait_alu depctr_vm_vsrc(4)
    dd 0x7e365516    ; 070d0: v_rcp_f32_e32 v27, v22
    dd 0xbf88ff83    ; 070d4: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd613001d, 0x23ca250d    ; 070d8: v_fma_f32 v29, -v13, v18, 1.0
    dd 0xd613001e, 0x23ca2b10    ; 070e0: v_fma_f32 v30, -v16, v21, 1.0
    dd 0x56161719    ; 070e8: v_fmac_f32_e32 v11, v25, v11
    dd 0x561e1f1a    ; 070ec: v_fmac_f32_e32 v15, v26, v15
    dd 0xd6130019, 0x23ca3113    ; 070f0: v_fma_f32 v25, -v19, v24, 1.0
    dd 0xbf870234    ; 070f8: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_2) | instid1(VALU_DEP_4)
    dd 0xc800251d, 0x12142b1e    ; 070fc: v_dual_fmac_f32 v18, v29, v18 :: v_dual_fmac_f32 v21, v30, v21
    dd 0xd613001a, 0x23ca3716    ; 07104: v_fma_f32 v26, -v22, v27, 1.0
    dd 0x103a1705    ; 0710c: v_mul_f32_e32 v29, v5, v11
    dd 0xc8063119, 0x18181f0c    ; 07110: v_dual_fmac_f32 v24, v25, v24 :: v_dual_mul_f32 v25, v12, v15
    dd 0xbf870214    ; 07118: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x103c250e    ; 0711c: v_mul_f32_e32 v30, v14, v18
    dd 0xc806371a, 0x1b1a2b11    ; 07120: v_dual_fmac_f32 v27, v26, v27 :: v_dual_mul_f32 v26, v17, v21
    dd 0xbf8701a3    ; 07128: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0x103e3114    ; 0712c: v_mul_f32_e32 v31, v20, v24
    dd 0xd6130020, 0x24163b04    ; 07130: v_fma_f32 v32, -v4, v29, v5
    dd 0xcf4c310a, 0x0c190317, 0x22001b21    ; 07138: v_dual_fma_f32 v33, -v10, v25, v12 :: v_dual_mul_f32 v34, v23, v27
    dd 0xd6130023, 0x243a3d0d    ; 07144: v_fma_f32 v35, -v13, v30, v14
    dd 0xbf870194    ; 0714c: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf4d3110, 0x111a1313, 0x25141f24    ; 07150: v_dual_fma_f32 v36, -v16, v26, v17 :: v_dual_fma_f32 v37, -v19, v31, v20
    dd 0xcf013120, 0x000b1116, 0x2017221d    ; 0715c: v_dual_fmac_f32 v29, v32, v11 :: v_dual_fma_f32 v32, -v22, v34, v23
    dd 0xbf870193    ; 07168: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xc8001f21, 0x191e2523    ; 0716c: v_dual_fmac_f32 v25, v33, v15 :: v_dual_fmac_f32 v30, v35, v18
    dd 0xc8002b24, 0x1a1e3125    ; 07174: v_dual_fmac_f32 v26, v36, v21 :: v_dual_fmac_f32 v31, v37, v24
    dd 0xbf870213    ; 0717c: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x56443720    ; 07180: v_fmac_f32_e32 v34, v32, v27
    dd 0xd6130004, 0x24163b04    ; 07184: v_fma_f32 v4, -v4, v29, v5
    dd 0xbf870214    ; 0718c: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xcf4d310a, 0x0c19130d, 0x0a0e1e05    ; 07190: v_dual_fma_f32 v5, -v10, v25, v12 :: v_dual_fma_f32 v10, -v13, v30, v14
    dd 0xcf4d3110, 0x111a1313, 0x0d141f0c    ; 0719c: v_dual_fma_f32 v12, -v16, v26, v17 :: v_dual_fma_f32 v13, -v19, v31, v20
    dd 0xbf870214    ; 071a8: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd613000e, 0x245e4516    ; 071ac: v_fma_f32 v14, -v22, v34, v23
    dd 0xd6370004, 0x04761704    ; 071b4: v_div_fmas_f32 v4, v4, v11, v29
    dd 0xbeea0000    ; 071bc: s_mov_b32 vcc_lo, s0
    dd 0xd6370005, 0x04661f05    ; 071c0: v_div_fmas_f32 v5, v5, v15, v25
    dd 0xbeea0001    ; 071c8: s_mov_b32 vcc_lo, s1
    dd 0xd6270006, 0x04185104    ; 071cc: v_div_fixup_f32 v6, v4, s40, v6
    dd 0xd6370004, 0x047a250a    ; 071d4: v_div_fmas_f32 v4, v10, v18, v30
    dd 0xbeea0002    ; 071dc: s_mov_b32 vcc_lo, s2
    dd 0xd6270007, 0x041c5105    ; 071e0: v_div_fixup_f32 v7, v5, s40, v7
    dd 0xd6370005, 0x046a2b0c    ; 071e8: v_div_fmas_f32 v5, v12, v21, v26
    dd 0xbeea0003    ; 071f0: s_mov_b32 vcc_lo, s3
    dd 0xd6270002, 0x04085104    ; 071f4: v_div_fixup_f32 v2, v4, s40, v2
    dd 0xd6370004, 0x047e310d    ; 071fc: v_div_fmas_f32 v4, v13, v24, v31
    dd 0xbf8701b3    ; 07204: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(VALU_DEP_3)
    dd 0xd6270003, 0x040c5105    ; 07208: v_div_fixup_f32 v3, v5, s40, v3
    dd 0xbeea0004    ; 07210: s_mov_b32 vcc_lo, s4
    dd 0xd6370005, 0x048a370e    ; 07214: v_div_fmas_f32 v5, v14, v27, v34
    dd 0xd6270008, 0x04205104    ; 0721c: v_div_fixup_f32 v8, v4, s40, v8
    dd 0xbf870002    ; 07224: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd6270009, 0x04245105    ; 07228: v_div_fixup_f32 v9, v5, s40, v9
    dd 0xbfa0e962    ; 07230: s_branch 59746
