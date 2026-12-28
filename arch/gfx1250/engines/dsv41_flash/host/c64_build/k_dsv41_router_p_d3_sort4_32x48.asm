; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT
; BF16 router for 385..1024 rows, 32 x 48 tile, tasks sorted in four classes.
; LDS 327184 B, kernarg 96 B, code 30576 B.
bits 64

    db 0x10, 0xfe, 0x04, 0x00, 0x00, 0x00, 0x00, 0x00, 0x60, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00
    db 0x00, 0x01, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00
    db 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0xf0, 0x0e, 0x00, 0x00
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
    dd 0xbfa21d24    ; 000ac: s_cbranch_scc1 7460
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
    dd 0xbfa21d11    ; 000f0: s_cbranch_scc1 7441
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
    dd 0xbfa117e8    ; 015d0: s_cbranch_scc0 6120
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
    dd 0xbfa11770    ; 017b8: s_cbranch_scc0 6000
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
    dd 0xbfa40ea8    ; 03a94: s_cbranch_vccnz 3752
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
    dd 0xca100080, 0x1a000080    ; 04a1c: v_dual_mov_b32 v26, 0 :: v_dual_mov_b32 v1, 0
    dd 0x7e3e0280    ; 04a24: v_mov_b32_e32 v31, 0
    dd 0x96288628    ; 04a28: s_mul_i32 s40, s40, 6
    dd 0xbf870009    ; 04a2c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xd4430001, 0x02020028    ; 04a30: v_cmp_le_i32_e64 s1, s40, v0
    dd 0xd4440002, 0x02020028    ; 04a38: v_cmp_gt_i32_e64 s2, s40, v0
    dd 0xbe882002    ; 04a40: s_and_saveexec_b32 s8, s2
    dd 0xbfa50059    ; 04a44: s_cbranch_execz 89
    dd 0x160200ff, 0x000000ab    ; 04a48: v_mul_u32_u24_e32 v1, 0xab, v0
    dd 0xbf870091    ; 04a50: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x3202028a    ; 04a54: v_lshrrev_b32_e32 v1, 10, v1
    dd 0xd60a0002, 0x04018d01    ; 04a58: v_mad_i32_i24 v2, v1, -6, v0
    dd 0xd6460006, 0x03fd0b01, 0x00013210    ; 04a60: v_lshl_add_u32 v6, v1, 5, 0x13210
    dd 0xbf870002    ; 04a6c: s_delay_alu instid0(VALU_DEP_2)
    dd 0x7c940481    ; 04a70: v_cmp_eq_u32_e32 vcc_lo, 1, v2
    dd 0xd44a0003, 0x02020482    ; 04a74: v_cmp_eq_u32_e64 s3, 2, v2
    dd 0xd44a0004, 0x02020483    ; 04a7c: v_cmp_eq_u32_e64 s4, 3, v2
    dd 0xd44a0006, 0x02020484    ; 04a84: v_cmp_eq_u32_e64 s6, 4, v2
    dd 0xd44a0007, 0x02020485    ; 04a8c: v_cmp_eq_u32_e64 s7, 5, v2
    dd 0xd646000a, 0x04190502    ; 04a94: v_lshl_add_u32 v10, v2, 2, v6
    dd 0xbf880f9f    ; 04a9c: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc0000, 0x02000006    ; 04aa0: ds_load_b128 v[2:5], v6
    dd 0xbf88ff83    ; 04aa8: s_wait_alu depctr_vm_vsrc(0)
    dd 0xdbfc0010, 0x06000006    ; 04aac: ds_load_b128 v[6:9], v6 offset:16
    dd 0xd8d80400, 0x1a00000a    ; 04ab4: ds_load_b32 v26, v10 offset:1024
    dd 0xbfc60001    ; 04abc: s_wait_dscnt 0x1
    dd 0xcf244102, 0x6a030080, 0x02000208    ; 04ac0: v_dual_cndmask_b32 v8, v2, v3, vcc_lo :: v_dual_add_f32 v2, 0, v2
    dd 0xbfc60000    ; 04acc: s_wait_dscnt 0x0
    dd 0xbf870111    ; 04ad0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcf449082, 0x001a0108, 0x08030409    ; 04ad4: v_dual_lshlrev_b32 v9, 2, v26 :: v_dual_cndmask_b32 v8, v8, v4, s3
    dd 0x06040503    ; 04ae0: v_add_f32_e32 v2, v3, v2
    dd 0xbf880f9f    ; 04ae4: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d8c000, 0x03000009    ; 04ae8: ds_load_b32 v3, v9 offset:49152
    dd 0xd5010008, 0x00120b08    ; 04af0: v_cndmask_b32_e64 v8, v8, v5, s4
    dd 0x06040504    ; 04af8: v_add_f32_e32 v2, v4, v2
    dd 0xbf870092    ; 04afc: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010004, 0x001a0d08    ; 04b00: v_cndmask_b32_e64 v4, v8, v6, s6
    dd 0xcf109105, 0x00020104, 0x04070702    ; 04b08: v_dual_add_f32 v2, v5, v2 :: v_dual_cndmask_b32 v4, v4, v7, s7
    dd 0xbf870091    ; 04b14: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06040506    ; 04b18: v_add_f32_e32 v2, v6, v2
    dd 0x06040507    ; 04b1c: v_add_f32_e32 v2, v7, v2
    dd 0xbfc60000    ; 04b20: s_wait_dscnt 0x0
    dd 0xd6100001, 0x04050103    ; 04b24: v_bfe_u32 v1, v3, 0, v1
    dd 0xbf870112    ; 04b2c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x060404ff, 0x1e3ce508    ; 04b30: v_add_f32_e32 v2, 0x1e3ce508, v2
    dd 0xd71e0001, 0x02010101    ; 04b38: v_bcnt_u32_b32 v1, v1, 0
    dd 0xbf870132    ; 04b40: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0xd6fc7c03, 0x04120502    ; 04b44: v_div_scale_f32 v3, null, v2, v2, v4
    dd 0xd6fc6a05, 0x04120504    ; 04b4c: v_div_scale_f32 v5, vcc_lo, v4, v2, v4
    dd 0xbf88ff8b    ; 04b54: s_wait_alu depctr_vm_vsrc(2)
    dd 0x7e0c5503    ; 04b58: v_rcp_f32_e32 v6, v3
    dd 0x7e000000    ; 04b5c: v_nop
    dd 0xbf870095    ; 04b60: s_delay_alu instid0(TRANS32_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6130007, 0x23ca0d03    ; 04b64: v_fma_f32 v7, -v3, v6, 1.0
    dd 0x560c0d07    ; 04b6c: v_fmac_f32_e32 v6, v7, v6
    dd 0xbf870091    ; 04b70: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x100e0d05    ; 04b74: v_mul_f32_e32 v7, v5, v6
    dd 0xd6130008, 0x24160f03    ; 04b78: v_fma_f32 v8, -v3, v7, v5
    dd 0xbf870091    ; 04b80: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x560e0d08    ; 04b84: v_fmac_f32_e32 v7, v8, v6
    dd 0xd6130003, 0x24160f03    ; 04b88: v_fma_f32 v3, -v3, v7, v5
    dd 0xbf870091    ; 04b90: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6370003, 0x041e0d03    ; 04b94: v_div_fmas_f32 v3, v3, v6, v7
    dd 0xd6270002, 0x04120503    ; 04b9c: v_div_fixup_f32 v2, v3, v2, v4
    dd 0xbf870001    ; 04ba4: s_delay_alu instid0(VALU_DEP_1)
    dd 0x103e0429    ; 04ba8: v_mul_f32_e32 v31, s41, v2
    dd 0x8c7e087e    ; 04bac: s_or_b32 exec_lo, exec_lo, s8
    dd 0xbfc10000    ; 04bb0: s_wait_storecnt 0x0
    dd 0xbe804ec1    ; 04bb4: s_barrier_signal -1
    dd 0x7e060500    ; 04bb8: v_readfirstlane_b32 s3, v0
    dd 0xbf089f03    ; 04bbc: s_cmp_gt_u32 s3, 31
    dd 0xbf94ffff    ; 04bc0: s_barrier_wait 0xffff
    dd 0xbfa20996    ; 04bc4: s_cbranch_scc1 2454
    dd 0xbe832005    ; 04bc8: s_and_saveexec_b32 s3, s5
    dd 0xbf870009    ; 04bcc: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8d03037e    ; 04bd0: s_xor_b32 s3, exec_lo, s3
    dd 0xbfa50005    ; 04bd4: s_cbranch_execz 5
    dd 0xbfc10000    ; 04bd8: s_wait_storecnt 0x0
    dd 0xee0ac07c, 0x00040000, 0x00000000    ; 04bdc: global_inv scope:SCOPE_SE
    dd 0xbfc00000    ; 04be8: s_wait_loadcnt 0x0
    dd 0xbe833003    ; 04bec: s_and_not1_saveexec_b32 s3, s3
    dd 0xbfa50028    ; 04bf0: s_cbranch_execz 40
    dd 0x7e040280    ; 04bf4: v_mov_b32_e32 v2, 0
    dd 0x81043640    ; 04bf8: s_add_co_i32 s4, s64, s54
    dd 0xbf870009    ; 04bfc: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x7e060204    ; 04c00: v_mov_b32_e32 v3, s4
    dd 0xbf880f9f    ; 04c04: s_wait_alu depctr_va_vdst(0)
    dd 0xee0fc02c, 0x01980003, 0x00000002    ; 04c08: global_atomic_inc_u32 v3, v2, v3, s[44:45] th:TH_ATOMIC_RETURN scope:SCOPE_DEV
    dd 0xbe85007e    ; 04c14: s_mov_b32 s5, exec_lo
    dd 0xbfc00000    ; 04c18: s_wait_loadcnt 0x0
    dd 0xbfc50000    ; 04c1c: s_wait_xcnt 0x0
    dd 0x7d9a0640    ; 04c20: v_cmpx_ne_u32_e32 s64, v3
    dd 0xbfa50010    ; 04c24: s_cbranch_execz 16
    dd 0xbf880f83    ; 04c28: s_wait_alu depctr_va_vdst(0) depctr_vm_vsrc(0)
    dd 0xee05002c, 0x00080003, 0x00000002    ; 04c2c: global_load_b32 v3, v2, s[44:45] scope:SCOPE_DEV
    dd 0xbfc00000    ; 04c38: s_wait_loadcnt 0x0
    dd 0x7c960636    ; 04c3c: v_cmp_le_u32_e32 vcc_lo, s54, v3
    dd 0xbfa40009    ; 04c40: s_cbranch_vccnz 9
    dd 0x7e060280    ; 04c44: v_mov_b32_e32 v3, 0
    dd 0xbf830000    ; 04c48: s_sleep 0
    dd 0xbf880f9f    ; 04c4c: s_wait_alu depctr_va_vdst(0)
    dd 0xee05002c, 0x00080004, 0x00000003    ; 04c50: global_load_b32 v4, v3, s[44:45] scope:SCOPE_DEV
    dd 0xbfc00000    ; 04c5c: s_wait_loadcnt 0x0
    dd 0x7c980836    ; 04c60: v_cmp_gt_u32_e32 vcc_lo, s54, v4
    dd 0xbfa4fff8    ; 04c64: s_cbranch_vccnz 65528
    dd 0x8c7e057e    ; 04c68: s_or_b32 exec_lo, exec_lo, s5
    dd 0xbfc10000    ; 04c6c: s_wait_storecnt 0x0
    dd 0xee0ac07c, 0x00040000, 0x00000000    ; 04c70: global_inv scope:SCOPE_SE
    dd 0xbfc00000    ; 04c7c: s_wait_loadcnt 0x0
    dd 0x7e060204    ; 04c80: v_mov_b32_e32 v3, s4
    dd 0xbf880f9f    ; 04c84: s_wait_alu depctr_va_vdst(0)
    dd 0xee0fc02c, 0x01880000, 0x00000002    ; 04c88: global_atomic_inc_u32 v2, v3, s[44:45] scope:SCOPE_DEV
    dd 0xbfc50000    ; 04c94: s_wait_xcnt 0x0
    dd 0x8c7e037e    ; 04c98: s_or_b32 exec_lo, exec_lo, s3
    dd 0xbf88ff83    ; 04c9c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x16040083    ; 04ca0: v_mul_u32_u24_e32 v2, 3, v0
    dd 0xbf08ff34, 0x00000200    ; 04ca4: s_cmp_gt_u32 s52, 0x200
    dd 0xbf870001    ; 04cac: s_delay_alu instid0(VALU_DEP_1)
    dd 0x30140482    ; 04cb0: v_lshlrev_b32_e32 v10, 2, v2
    dd 0xbf880f9f    ; 04cb4: s_wait_alu depctr_va_vdst(0)
    dd 0xbf85000f    ; 04cb8: s_clause 0xf
    dd 0xee058018, 0x0000004c, 0x0000000a    ; 04cbc: global_load_b96 v[76:78], v10, s[24:25]
    dd 0xee058018, 0x00000048, 0x0001800a    ; 04cc8: global_load_b96 v[72:74], v10, s[24:25] offset:384
    dd 0xee058018, 0x00000044, 0x0003000a    ; 04cd4: global_load_b96 v[68:70], v10, s[24:25] offset:768
    dd 0xee058018, 0x00000040, 0x0004800a    ; 04ce0: global_load_b96 v[64:66], v10, s[24:25] offset:1152
    dd 0xee058018, 0x0000003c, 0x0006000a    ; 04cec: global_load_b96 v[60:62], v10, s[24:25] offset:1536
    dd 0xee058018, 0x00000038, 0x0007800a    ; 04cf8: global_load_b96 v[56:58], v10, s[24:25] offset:1920
    dd 0xee058018, 0x00000034, 0x0009000a    ; 04d04: global_load_b96 v[52:54], v10, s[24:25] offset:2304
    dd 0xee058018, 0x00000030, 0x000a800a    ; 04d10: global_load_b96 v[48:50], v10, s[24:25] offset:2688
    dd 0xee058018, 0x0000002c, 0x000c000a    ; 04d1c: global_load_b96 v[44:46], v10, s[24:25] offset:3072
    dd 0xee058018, 0x00000028, 0x000d800a    ; 04d28: global_load_b96 v[40:42], v10, s[24:25] offset:3456
    dd 0xee058018, 0x00000024, 0x000f000a    ; 04d34: global_load_b96 v[36:38], v10, s[24:25] offset:3840
    dd 0xee058018, 0x00000020, 0x0010800a    ; 04d40: global_load_b96 v[32:34], v10, s[24:25] offset:4224
    dd 0xee058018, 0x0000001c, 0x0012000a    ; 04d4c: global_load_b96 v[28:30], v10, s[24:25] offset:4608
    dd 0xee058018, 0x00000016, 0x0013800a    ; 04d58: global_load_b96 v[22:24], v10, s[24:25] offset:4992
    dd 0xee058018, 0x00000006, 0x0015000a    ; 04d64: global_load_b96 v[6:8], v10, s[24:25] offset:5376
    dd 0xee058018, 0x00000002, 0x0016800a    ; 04d70: global_load_b96 v[2:4], v10, s[24:25] offset:5760
    dd 0xbfa201e6    ; 04d7c: s_cbranch_scc1 486
    dd 0x840436c1    ; 04d80: s_lshl_b32 s4, -1, s54
    dd 0x840335c1    ; 04d84: s_lshl_b32 s3, -1, s53
    dd 0xbf0c8004    ; 04d88: s_bitcmp0_b32 s4, 0
    dd 0x986a80c1    ; 04d8c: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf0c8003    ; 04d90: s_bitcmp0_b32 s3, 0
    dd 0xbfc0000f    ; 04d94: s_wait_loadcnt 0xf
    dd 0xcf249080, 0x6a4c0080, 0x096a4d05    ; 04d98: v_dual_cndmask_b32 v5, 0, v76, vcc_lo :: v_dual_cndmask_b32 v9, 0, v77, vcc_lo
    dd 0xbf88ff83    ; 04da4: s_wait_alu depctr_vm_vsrc(0)
    dd 0x02149c80    ; 04da8: v_cndmask_b32_e32 v10, 0, v78, vcc_lo
    dd 0x986a80c1    ; 04dac: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf0c8104    ; 04db0: s_bitcmp0_b32 s4, 1
    dd 0xca529880, 0x0b0c9a80    ; 04db4: v_dual_cndmask_b32 v11, 0, v76 :: v_dual_cndmask_b32 v12, 0, v77
    dd 0x021a9c80    ; 04dbc: v_cndmask_b32_e32 v13, 0, v78, vcc_lo
    dd 0x986a80c1    ; 04dc0: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf0c8103    ; 04dc4: s_bitcmp0_b32 s3, 1
    dd 0xbfc0000e    ; 04dc8: s_wait_loadcnt 0xe
    dd 0xca529080, 0x0e0e9280    ; 04dcc: v_dual_cndmask_b32 v14, 0, v72 :: v_dual_cndmask_b32 v15, 0, v73
    dd 0x02209480    ; 04dd4: v_cndmask_b32_e32 v16, 0, v74, vcc_lo
    dd 0x986a80c1    ; 04dd8: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf0c8204    ; 04ddc: s_bitcmp0_b32 s4, 2
    dd 0xca529080, 0x11129280    ; 04de0: v_dual_cndmask_b32 v17, 0, v72 :: v_dual_cndmask_b32 v18, 0, v73
    dd 0xcf250080, 0x6a4a010e, 0x05000513    ; 04de8: v_dual_cndmask_b32 v19, 0, v74, vcc_lo :: v_dual_add_nc_u32 v5, v14, v5
    dd 0xbf870192    ; 04df4: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf41010f, 0x00090111, 0x0b000b09    ; 04df8: v_dual_add_nc_u32 v9, v15, v9 :: v_dual_add_nc_u32 v11, v17, v11
    dd 0xcf410112, 0x000c0110, 0x0a000a0c    ; 04e04: v_dual_add_nc_u32 v12, v18, v12 :: v_dual_add_nc_u32 v10, v16, v10
    dd 0xbf870003    ; 04e10: s_delay_alu instid0(VALU_DEP_3)
    dd 0x4a1a1b13    ; 04e14: v_add_nc_u32_e32 v13, v19, v13
    dd 0x986a80c1    ; 04e18: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf0c8203    ; 04e1c: s_bitcmp0_b32 s3, 2
    dd 0xbfc0000d    ; 04e20: s_wait_loadcnt 0xd
    dd 0xca528880, 0x0e0e8a80    ; 04e24: v_dual_cndmask_b32 v14, 0, v68 :: v_dual_cndmask_b32 v15, 0, v69
    dd 0x02208c80    ; 04e2c: v_cndmask_b32_e32 v16, 0, v70, vcc_lo
    dd 0x986a80c1    ; 04e30: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf0c8304    ; 04e34: s_bitcmp0_b32 s4, 3
    dd 0xca528880, 0x11128a80    ; 04e38: v_dual_cndmask_b32 v17, 0, v68 :: v_dual_cndmask_b32 v18, 0, v69
    dd 0x02268c80    ; 04e40: v_cndmask_b32_e32 v19, 0, v70, vcc_lo
    dd 0x986a80c1    ; 04e44: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf0c8303    ; 04e48: s_bitcmp0_b32 s3, 3
    dd 0xbfc0000c    ; 04e4c: s_wait_loadcnt 0xc
    dd 0xca528080, 0x14148280    ; 04e50: v_dual_cndmask_b32 v20, 0, v64 :: v_dual_cndmask_b32 v21, 0, v65
    dd 0x02328480    ; 04e58: v_cndmask_b32_e32 v25, 0, v66, vcc_lo
    dd 0x986a80c1    ; 04e5c: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf0c8404    ; 04e60: s_bitcmp0_b32 s4, 4
    dd 0xcf249080, 0x6a400080, 0x236a411b    ; 04e64: v_dual_cndmask_b32 v27, 0, v64, vcc_lo :: v_dual_cndmask_b32 v35, 0, v65, vcc_lo
    dd 0x024e8480    ; 04e70: v_cndmask_b32_e32 v39, 0, v66, vcc_lo
    dd 0xd6550005, 0x04521d05    ; 04e74: v_add3_u32 v5, v5, v14, v20
    dd 0xd6550009, 0x04561f09    ; 04e7c: v_add3_u32 v9, v9, v15, v21
    dd 0xbf8704d4    ; 04e84: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_4) | instid1(SALU_CYCLE_1)
    dd 0xd655000b, 0x046e230b    ; 04e88: v_add3_u32 v11, v11, v17, v27
    dd 0xd655000c, 0x048e250c    ; 04e90: v_add3_u32 v12, v12, v18, v35
    dd 0xd655000a, 0x0466210a    ; 04e98: v_add3_u32 v10, v10, v16, v25
    dd 0x361c0aff, 0x00ff00ff    ; 04ea0: v_and_b32_e32 v14, 0xff00ff, v5
    dd 0xbe8500ff, 0x00ff00ff    ; 04ea8: s_mov_b32 s5, 0xff00ff
    dd 0xcf552088, 0x00050005, 0x0f400b05    ; 04eb0: v_dual_lshrrev_b32 v5, 8, v5 :: v_dual_bitop2_b32 v15, s5, v11 bitop3:0x40
    dd 0xbe8500ff, 0x00ff00ff    ; 04ebc: s_mov_b32 s5, 0xff00ff
    dd 0xbf8701a9    ; 04ec4: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xcf552088, 0x000b0005, 0x1040090b    ; 04ec8: v_dual_lshrrev_b32 v11, 8, v11 :: v_dual_bitop2_b32 v16, s5, v9 bitop3:0x40
    dd 0x32121288    ; 04ed4: v_lshrrev_b32_e32 v9, 8, v9
    dd 0x360a0aff, 0x00ff00ff    ; 04ed8: v_and_b32_e32 v5, 0xff00ff, v5
    dd 0x362218ff, 0x00ff00ff    ; 04ee0: v_and_b32_e32 v17, 0xff00ff, v12
    dd 0xbe8500ff, 0x00ff00ff    ; 04ee8: s_mov_b32 s5, 0xff00ff
    dd 0xbf8704d9    ; 04ef0: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_4) | instid1(SALU_CYCLE_1)
    dd 0xcf552088, 0x000c0005, 0x0b400b0c    ; 04ef4: v_dual_lshrrev_b32 v12, 8, v12 :: v_dual_bitop2_b32 v11, s5, v11 bitop3:0x40
    dd 0x361212ff, 0x00ff00ff    ; 04f00: v_and_b32_e32 v9, 0xff00ff, v9
    dd 0xd655000d, 0x049e270d    ; 04f08: v_add3_u32 v13, v13, v19, v39
    dd 0x362414ff, 0x00ff00ff    ; 04f10: v_and_b32_e32 v18, 0xff00ff, v10
    dd 0xbe8500ff, 0x00ff00ff    ; 04f18: s_mov_b32 s5, 0xff00ff
    dd 0xcf552088, 0x000a0005, 0x0c400c0a    ; 04f20: v_dual_lshrrev_b32 v10, 8, v10 :: v_dual_bitop2_b32 v12, s5, v12 bitop3:0x40
    dd 0x986a80c1    ; 04f2c: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbe8500ff, 0x00ff00ff    ; 04f30: s_mov_b32 s5, 0xff00ff
    dd 0xbfc0000b    ; 04f38: s_wait_loadcnt 0xb
    dd 0xcf252080, 0x6a3c0005, 0x13400d14    ; 04f3c: v_dual_cndmask_b32 v20, 0, v60, vcc_lo :: v_dual_bitop2_b32 v19, s5, v13 bitop3:0x40
    dd 0xcf249080, 0x6a3d0080, 0x196a3e15    ; 04f48: v_dual_cndmask_b32 v21, 0, v61, vcc_lo :: v_dual_cndmask_b32 v25, 0, v62, vcc_lo
    dd 0xbe8500ff, 0x00ff00ff    ; 04f54: s_mov_b32 s5, 0xff00ff
    dd 0xbf870009    ; 04f5c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf552088, 0x000d0005, 0x0a400a0d    ; 04f60: v_dual_lshrrev_b32 v13, 8, v13 :: v_dual_bitop2_b32 v10, s5, v10 bitop3:0x40
    dd 0xbf0c8403    ; 04f6c: s_bitcmp0_b32 s3, 4
    dd 0x986a80c1    ; 04f70: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf0c8504    ; 04f74: s_bitcmp0_b32 s4, 5
    dd 0xcf249080, 0x6a3c0080, 0x236a3d1b    ; 04f78: v_dual_cndmask_b32 v27, 0, v60, vcc_lo :: v_dual_cndmask_b32 v35, 0, v61, vcc_lo
    dd 0xbe8500ff, 0x00ff00ff    ; 04f84: s_mov_b32 s5, 0xff00ff
    dd 0xbf870009    ; 04f8c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf252080, 0x6a3e0005, 0x0d400d27    ; 04f90: v_dual_cndmask_b32 v39, 0, v62, vcc_lo :: v_dual_bitop2_b32 v13, s5, v13 bitop3:0x40
    dd 0x986a80c1    ; 04f9c: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf0c8503    ; 04fa0: s_bitcmp0_b32 s3, 5
    dd 0xbfc0000a    ; 04fa4: s_wait_loadcnt 0xa
    dd 0xcf249080, 0x6a380080, 0x2f6a392b    ; 04fa8: v_dual_cndmask_b32 v43, 0, v56, vcc_lo :: v_dual_cndmask_b32 v47, 0, v57, vcc_lo
    dd 0x02667480    ; 04fb4: v_cndmask_b32_e32 v51, 0, v58, vcc_lo
    dd 0x986a80c1    ; 04fb8: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf0c8604    ; 04fbc: s_bitcmp0_b32 s4, 6
    dd 0xca527080, 0x37387280    ; 04fc0: v_dual_cndmask_b32 v55, 0, v56 :: v_dual_cndmask_b32 v56, 0, v57
    dd 0xca607480, 0x3914292b    ; 04fc8: v_dual_cndmask_b32 v57, 0, v58 :: v_dual_add_nc_u32 v20, v43, v20
    dd 0x4a2a2b2f    ; 04fd0: v_add_nc_u32_e32 v21, v47, v21
    dd 0xbf870213    ; 04fd4: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x4a363737    ; 04fd8: v_add_nc_u32_e32 v27, v55, v27
    dd 0xcf410138, 0x00230133, 0x19001923    ; 04fdc: v_dual_add_nc_u32 v35, v56, v35 :: v_dual_add_nc_u32 v25, v51, v25
    dd 0xbf870004    ; 04fe8: s_delay_alu instid0(VALU_DEP_4)
    dd 0x4a4e4f39    ; 04fec: v_add_nc_u32_e32 v39, v57, v39
    dd 0x986a80c1    ; 04ff0: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf0c8603    ; 04ff4: s_bitcmp0_b32 s3, 6
    dd 0xbfc00009    ; 04ff8: s_wait_loadcnt 0x9
    dd 0xcf249080, 0x6a340080, 0x2f6a352b    ; 04ffc: v_dual_cndmask_b32 v43, 0, v52, vcc_lo :: v_dual_cndmask_b32 v47, 0, v53, vcc_lo
    dd 0x02666c80    ; 05008: v_cndmask_b32_e32 v51, 0, v54, vcc_lo
    dd 0x986a80c1    ; 0500c: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf0c8704    ; 05010: s_bitcmp0_b32 s4, 7
    dd 0xca526880, 0x34346a80    ; 05014: v_dual_cndmask_b32 v52, 0, v52 :: v_dual_cndmask_b32 v53, 0, v53
    dd 0x026c6c80    ; 0501c: v_cndmask_b32_e32 v54, 0, v54, vcc_lo
    dd 0x986a80c1    ; 05020: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf0c8703    ; 05024: s_bitcmp0_b32 s3, 7
    dd 0xbfc00008    ; 05028: s_wait_loadcnt 0x8
    dd 0xca526080, 0x37386280    ; 0502c: v_dual_cndmask_b32 v55, 0, v48 :: v_dual_cndmask_b32 v56, 0, v49
    dd 0x02726480    ; 05034: v_cndmask_b32_e32 v57, 0, v50, vcc_lo
    dd 0x986a80c1    ; 05038: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf0c8804    ; 0503c: s_bitcmp0_b32 s4, 8
    dd 0xca526080, 0x30306280    ; 05040: v_dual_cndmask_b32 v48, 0, v48 :: v_dual_cndmask_b32 v49, 0, v49
    dd 0x02646480    ; 05048: v_cndmask_b32_e32 v50, 0, v50, vcc_lo
    dd 0xd6550014, 0x04de5714    ; 0504c: v_add3_u32 v20, v20, v43, v55
    dd 0xd6550015, 0x04e25f15    ; 05054: v_add3_u32 v21, v21, v47, v56
    dd 0xbf8704d4    ; 0505c: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_4) | instid1(SALU_CYCLE_1)
    dd 0xd655001b, 0x04c2691b    ; 05060: v_add3_u32 v27, v27, v52, v48
    dd 0xd6550023, 0x04c66b23    ; 05068: v_add3_u32 v35, v35, v53, v49
    dd 0xd6550019, 0x04e66719    ; 05070: v_add3_u32 v25, v25, v51, v57
    dd 0x365628ff, 0x00ff00ff    ; 05078: v_and_b32_e32 v43, 0xff00ff, v20
    dd 0xbe8500ff, 0x00ff00ff    ; 05080: s_mov_b32 s5, 0xff00ff
    dd 0xcf552088, 0x00140005, 0x2f401b14    ; 05088: v_dual_lshrrev_b32 v20, 8, v20 :: v_dual_bitop2_b32 v47, s5, v27 bitop3:0x40
    dd 0xbe8500ff, 0x00ff00ff    ; 05094: s_mov_b32 s5, 0xff00ff
    dd 0xbf870009    ; 0509c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf552088, 0x001b0005, 0x3040151b    ; 050a0: v_dual_lshrrev_b32 v27, 8, v27 :: v_dual_bitop2_b32 v48, s5, v21 bitop3:0x40
    dd 0xbe8500ff, 0x00ff00ff    ; 050ac: s_mov_b32 s5, 0xff00ff
    dd 0xbf870482    ; 050b4: s_delay_alu instid0(VALU_DEP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf41212b, 0x000e0005, 0x1440140e    ; 050b8: v_dual_add_nc_u32 v14, v43, v14 :: v_dual_bitop2_b32 v20, s5, v20 bitop3:0x40
    dd 0x4a1e1f2f    ; 050c4: v_add_nc_u32_e32 v15, v47, v15
    dd 0xbf8704b3    ; 050c8: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0x363636ff, 0x00ff00ff    ; 050cc: v_and_b32_e32 v27, 0xff00ff, v27
    dd 0xcf415130, 0x00100088, 0x15001510    ; 050d4: v_dual_add_nc_u32 v16, v48, v16 :: v_dual_lshrrev_b32 v21, 8, v21
    dd 0xbe8500ff, 0x00ff00ff    ; 050e0: s_mov_b32 s5, 0xff00ff
    dd 0xcf412114, 0x00050005, 0x14402305    ; 050e8: v_dual_add_nc_u32 v5, v20, v5 :: v_dual_bitop2_b32 v20, s5, v35 bitop3:0x40
    dd 0xbf8704a3    ; 050f4: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x4a16171b    ; 050f8: v_add_nc_u32_e32 v11, v27, v11
    dd 0xbe8500ff, 0x00ff00ff    ; 050fc: s_mov_b32 s5, 0xff00ff
    dd 0xcf552088, 0x00230005, 0x1540151b    ; 05104: v_dual_lshrrev_b32 v27, 8, v35 :: v_dual_bitop2_b32 v21, s5, v21 bitop3:0x40
    dd 0xd6550023, 0x04ca6d27    ; 05110: v_add3_u32 v35, v39, v54, v50
    dd 0x4a222314    ; 05118: v_add_nc_u32_e32 v17, v20, v17
    dd 0x362832ff, 0x00ff00ff    ; 0511c: v_and_b32_e32 v20, 0xff00ff, v25
    dd 0xbe8500ff, 0x00ff00ff    ; 05124: s_mov_b32 s5, 0xff00ff
    dd 0xbf8704a9    ; 0512c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf412115, 0x00090005, 0x1b401b09    ; 05130: v_dual_add_nc_u32 v9, v21, v9 :: v_dual_bitop2_b32 v27, s5, v27 bitop3:0x40
    dd 0xbe8500ff, 0x00ff00ff    ; 0513c: s_mov_b32 s5, 0xff00ff
    dd 0xcf552088, 0x00190005, 0x19402315    ; 05144: v_dual_lshrrev_b32 v21, 8, v25 :: v_dual_bitop2_b32 v25, s5, v35 bitop3:0x40
    dd 0xbf870002    ; 05150: s_delay_alu instid0(VALU_DEP_2)
    dd 0xcf550088, 0x0023011b, 0x0c000c23    ; 05154: v_dual_lshrrev_b32 v35, 8, v35 :: v_dual_add_nc_u32 v12, v27, v12
    dd 0x986a80c1    ; 05160: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbe8500ff, 0x00ff00ff    ; 05164: s_mov_b32 s5, 0xff00ff
    dd 0xbfc00007    ; 0516c: s_wait_loadcnt 0x7
    dd 0xcf252080, 0x6a2c0005, 0x1540151b    ; 05170: v_dual_cndmask_b32 v27, 0, v44, vcc_lo :: v_dual_bitop2_b32 v21, s5, v21 bitop3:0x40
    dd 0xcf249080, 0x6a2d0080, 0x2b6a2e27    ; 0517c: v_dual_cndmask_b32 v39, 0, v45, vcc_lo :: v_dual_cndmask_b32 v43, 0, v46, vcc_lo
    dd 0x364646ff, 0x00ff00ff    ; 05188: v_and_b32_e32 v35, 0xff00ff, v35
    dd 0xbf0c8803    ; 05190: s_bitcmp0_b32 s3, 8
    dd 0x986a80c1    ; 05194: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf0c8904    ; 05198: s_bitcmp0_b32 s4, 9
    dd 0xca525880, 0x2c2c5a80    ; 0519c: v_dual_cndmask_b32 v44, 0, v44 :: v_dual_cndmask_b32 v45, 0, v45
    dd 0x025c5c80    ; 051a4: v_cndmask_b32_e32 v46, 0, v46, vcc_lo
    dd 0x986a80c1    ; 051a8: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf0c8903    ; 051ac: s_bitcmp0_b32 s3, 9
    dd 0xbfc00006    ; 051b0: s_wait_loadcnt 0x6
    dd 0xca525080, 0x2f305280    ; 051b4: v_dual_cndmask_b32 v47, 0, v40 :: v_dual_cndmask_b32 v48, 0, v41
    dd 0x02625480    ; 051bc: v_cndmask_b32_e32 v49, 0, v42, vcc_lo
    dd 0x986a80c1    ; 051c0: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf0c8a04    ; 051c4: s_bitcmp0_b32 s4, 10
    dd 0xca525080, 0x28285280    ; 051c8: v_dual_cndmask_b32 v40, 0, v40 :: v_dual_cndmask_b32 v41, 0, v41
    dd 0xca605480, 0x2a1a372f    ; 051d0: v_dual_cndmask_b32 v42, 0, v42 :: v_dual_add_nc_u32 v27, v47, v27
    dd 0x4a4e4f30    ; 051d8: v_add_nc_u32_e32 v39, v48, v39
    dd 0xbf870193    ; 051dc: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf410128, 0x002c0129, 0x29002d28    ; 051e0: v_dual_add_nc_u32 v40, v40, v44 :: v_dual_add_nc_u32 v41, v41, v45
    dd 0xcf410131, 0x002b012a, 0x2a002e2b    ; 051ec: v_dual_add_nc_u32 v43, v49, v43 :: v_dual_add_nc_u32 v42, v42, v46
    dd 0x986a80c1    ; 051f8: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf0c8a03    ; 051fc: s_bitcmp0_b32 s3, 10
    dd 0xbfc00005    ; 05200: s_wait_loadcnt 0x5
    dd 0xca524880, 0x2c2c4a80    ; 05204: v_dual_cndmask_b32 v44, 0, v36 :: v_dual_cndmask_b32 v45, 0, v37
    dd 0x025c4c80    ; 0520c: v_cndmask_b32_e32 v46, 0, v38, vcc_lo
    dd 0x986a80c1    ; 05210: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf0c8b04    ; 05214: s_bitcmp0_b32 s4, 11
    dd 0xca524880, 0x24244a80    ; 05218: v_dual_cndmask_b32 v36, 0, v36 :: v_dual_cndmask_b32 v37, 0, v37
    dd 0x024c4c80    ; 05220: v_cndmask_b32_e32 v38, 0, v38, vcc_lo
    dd 0x986a80c1    ; 05224: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf0c8b03    ; 05228: s_bitcmp0_b32 s3, 11
    dd 0xbfc00004    ; 0522c: s_wait_loadcnt 0x4
    dd 0xca524080, 0x2f304280    ; 05230: v_dual_cndmask_b32 v47, 0, v32 :: v_dual_cndmask_b32 v48, 0, v33
    dd 0x02624480    ; 05238: v_cndmask_b32_e32 v49, 0, v34, vcc_lo
    dd 0x986a80c1    ; 0523c: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf0c8c04    ; 05240: s_bitcmp0_b32 s4, 12
    dd 0xca524080, 0x20204280    ; 05244: v_dual_cndmask_b32 v32, 0, v32 :: v_dual_cndmask_b32 v33, 0, v33
    dd 0x02444480    ; 0524c: v_cndmask_b32_e32 v34, 0, v34, vcc_lo
    dd 0xd655001b, 0x04be591b    ; 05250: v_add3_u32 v27, v27, v44, v47
    dd 0xd6550027, 0x04c25b27    ; 05258: v_add3_u32 v39, v39, v45, v48
    dd 0xbf8704d4    ; 05260: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_4) | instid1(SALU_CYCLE_1)
    dd 0xd6550020, 0x04824928    ; 05264: v_add3_u32 v32, v40, v36, v32
    dd 0xd6550021, 0x04864b29    ; 0526c: v_add3_u32 v33, v41, v37, v33
    dd 0xd6550024, 0x04c65d2b    ; 05274: v_add3_u32 v36, v43, v46, v49
    dd 0x364a36ff, 0x00ff00ff    ; 0527c: v_and_b32_e32 v37, 0xff00ff, v27
    dd 0xbe8500ff, 0x00ff00ff    ; 05284: s_mov_b32 s5, 0xff00ff
    dd 0xcf552088, 0x001b0005, 0x2840201b    ; 0528c: v_dual_lshrrev_b32 v27, 8, v27 :: v_dual_bitop2_b32 v40, s5, v32 bitop3:0x40
    dd 0xbe8500ff, 0x00ff00ff    ; 05298: s_mov_b32 s5, 0xff00ff
    dd 0xbf8701a9    ; 052a0: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xcf552088, 0x00200005, 0x29402720    ; 052a4: v_dual_lshrrev_b32 v32, 8, v32 :: v_dual_bitop2_b32 v41, s5, v39 bitop3:0x40
    dd 0x324e4e88    ; 052b0: v_lshrrev_b32_e32 v39, 8, v39
    dd 0x365636ff, 0x00ff00ff    ; 052b4: v_and_b32_e32 v43, 0xff00ff, v27
    dd 0x365842ff, 0x00ff00ff    ; 052bc: v_and_b32_e32 v44, 0xff00ff, v33
    dd 0xbe8500ff, 0x00ff00ff    ; 052c4: s_mov_b32 s5, 0xff00ff
    dd 0xbf8704c9    ; 052cc: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_3) | instid1(SALU_CYCLE_1)
    dd 0xcf552088, 0x00210005, 0x3040201b    ; 052d0: v_dual_lshrrev_b32 v27, 8, v33 :: v_dual_bitop2_b32 v48, s5, v32 bitop3:0x40
    dd 0x364e4eff, 0x00ff00ff    ; 052dc: v_and_b32_e32 v39, 0xff00ff, v39
    dd 0xd6550020, 0x048a4d2a    ; 052e4: v_add3_u32 v32, v42, v38, v34
    dd 0xbe8500ff, 0x00ff00ff    ; 052ec: s_mov_b32 s5, 0xff00ff
    dd 0xcf552088, 0x00240005, 0x21402422    ; 052f4: v_dual_lshrrev_b32 v34, 8, v36 :: v_dual_bitop2_b32 v33, s5, v36 bitop3:0x40
    dd 0x364836ff, 0x00ff00ff    ; 05300: v_and_b32_e32 v36, 0xff00ff, v27
    dd 0x986a80c1    ; 05308: s_cselect_b32 vcc_lo, -1, 0
    dd 0x363640ff, 0x00ff00ff    ; 0530c: v_and_b32_e32 v27, 0xff00ff, v32
    dd 0xbfc00003    ; 05314: s_wait_loadcnt 0x3
    dd 0xcf249080, 0x6a1c0080, 0x2a6a1d26    ; 05318: v_dual_cndmask_b32 v38, 0, v28, vcc_lo :: v_dual_cndmask_b32 v42, 0, v29, vcc_lo
    dd 0x025e3c80    ; 05324: v_cndmask_b32_e32 v47, 0, v30, vcc_lo
    dd 0xd655002e, 0x04862514    ; 05328: v_add3_u32 v46, v20, v18, v33
    dd 0x362444ff, 0x00ff00ff    ; 05330: v_and_b32_e32 v18, 0xff00ff, v34
    dd 0xd655001b, 0x046e2719    ; 05338: v_add3_u32 v27, v25, v19, v27
    dd 0x32264088    ; 05340: v_lshrrev_b32_e32 v19, 8, v32
    dd 0xbf0c8c03    ; 05344: s_bitcmp0_b32 s3, 12
    dd 0xbf8704b3    ; 05348: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xd655002d, 0x044a1515    ; 0534c: v_add3_u32 v45, v21, v10, v18
    dd 0x986a80c1    ; 05354: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbe8500ff, 0x00ff00ff    ; 05358: s_mov_b32 s5, 0xff00ff
    dd 0xcf252080, 0x6a1c0005, 0x0a401312    ; 05360: v_dual_cndmask_b32 v18, 0, v28, vcc_lo :: v_dual_bitop2_b32 v10, s5, v19 bitop3:0x40
    dd 0xca523a80, 0x13143c80    ; 0536c: v_dual_cndmask_b32 v19, 0, v29 :: v_dual_cndmask_b32 v20, 0, v30
    dd 0xbf0c8d04    ; 05374: s_bitcmp0_b32 s4, 13
    dd 0xbf870002    ; 05378: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd655001c, 0x042a1b23    ; 0537c: v_add3_u32 v28, v35, v13, v10
    dd 0x986a80c1    ; 05384: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf0c8d03    ; 05388: s_bitcmp0_b32 s3, 13
    dd 0xbfc00002    ; 0538c: s_wait_loadcnt 0x2
    dd 0xca522c80, 0x0a0c2e80    ; 05390: v_dual_cndmask_b32 v10, 0, v22 :: v_dual_cndmask_b32 v13, 0, v23
    dd 0x022a3080    ; 05398: v_cndmask_b32_e32 v21, 0, v24, vcc_lo
    dd 0x986a80c1    ; 0539c: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf0c8e04    ; 053a0: s_bitcmp0_b32 s4, 14
    dd 0xca522c80, 0x16162e80    ; 053a4: v_dual_cndmask_b32 v22, 0, v22 :: v_dual_cndmask_b32 v23, 0, v23
    dd 0xcf250080, 0x6a18010a, 0x0a002618    ; 053ac: v_dual_cndmask_b32 v24, 0, v24, vcc_lo :: v_dual_add_nc_u32 v10, v10, v38
    dd 0x4a1a550d    ; 053b8: v_add_nc_u32_e32 v13, v13, v42
    dd 0xbf870193    ; 053bc: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf410116, 0x00120117, 0x13001312    ; 053c0: v_dual_add_nc_u32 v18, v22, v18 :: v_dual_add_nc_u32 v19, v23, v19
    dd 0xcf410115, 0x002f0118, 0x14001415    ; 053cc: v_dual_add_nc_u32 v21, v21, v47 :: v_dual_add_nc_u32 v20, v24, v20
    dd 0x986a80c1    ; 053d8: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf0c8e03    ; 053dc: s_bitcmp0_b32 s3, 14
    dd 0xbfc00001    ; 053e0: s_wait_loadcnt 0x1
    dd 0xca520c80, 0x16160e80    ; 053e4: v_dual_cndmask_b32 v22, 0, v6 :: v_dual_cndmask_b32 v23, 0, v7
    dd 0x02301080    ; 053ec: v_cndmask_b32_e32 v24, 0, v8, vcc_lo
    dd 0x986a80c1    ; 053f0: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf0c8f04    ; 053f4: s_bitcmp0_b32 s4, 15
    dd 0xca520c80, 0x06060e80    ; 053f8: v_dual_cndmask_b32 v6, 0, v6 :: v_dual_cndmask_b32 v7, 0, v7
    dd 0x02101080    ; 05400: v_cndmask_b32_e32 v8, 0, v8, vcc_lo
    dd 0x986a80c1    ; 05404: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf0c8f03    ; 05408: s_bitcmp0_b32 s3, 15
    dd 0xbfc00000    ; 0540c: s_wait_loadcnt 0x0
    dd 0xcf249080, 0x6a020080, 0x1d6a0319    ; 05410: v_dual_cndmask_b32 v25, 0, v2, vcc_lo :: v_dual_cndmask_b32 v29, 0, v3, vcc_lo
    dd 0x023c0880    ; 0541c: v_cndmask_b32_e32 v30, 0, v4, vcc_lo
    dd 0x986a80c1    ; 05420: s_cselect_b32 vcc_lo, -1, 0
    dd 0xca520480, 0x02020680    ; 05424: v_dual_cndmask_b32 v2, 0, v2 :: v_dual_cndmask_b32 v3, 0, v3
    dd 0x02080880    ; 0542c: v_cndmask_b32_e32 v4, 0, v4, vcc_lo
    dd 0xd655000a, 0x04662d0a    ; 05430: v_add3_u32 v10, v10, v22, v25
    dd 0xd655000d, 0x04762f0d    ; 05438: v_add3_u32 v13, v13, v23, v29
    dd 0xd655002f, 0x047a3115    ; 05440: v_add3_u32 v47, v21, v24, v30
    dd 0xd6550002, 0x040a0d12    ; 05448: v_add3_u32 v2, v18, v6, v2
    dd 0xd6550003, 0x040e0f13    ; 05450: v_add3_u32 v3, v19, v7, v3
    dd 0xd6550026, 0x04121114    ; 05458: v_add3_u32 v38, v20, v8, v4
    dd 0xbe8300ff, 0x00ff00ff    ; 05460: s_mov_b32 s3, 0xff00ff
    dd 0xbf8704a9    ; 05468: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf552088, 0x000a0003, 0x04400a06    ; 0546c: v_dual_lshrrev_b32 v6, 8, v10 :: v_dual_bitop2_b32 v4, s3, v10 bitop3:0x40
    dd 0xbe8300ff, 0x00ff00ff    ; 05478: s_mov_b32 s3, 0xff00ff
    dd 0xcf552088, 0x000d0003, 0x07400d08    ; 05480: v_dual_lshrrev_b32 v8, 8, v13 :: v_dual_bitop2_b32 v7, s3, v13 bitop3:0x40
    dd 0x361404ff, 0x00ff00ff    ; 0548c: v_and_b32_e32 v10, 0xff00ff, v2
    dd 0xbe8300ff, 0x00ff00ff    ; 05494: s_mov_b32 s3, 0xff00ff
    dd 0xbf870009    ; 0549c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf552088, 0x00020003, 0x0d400302    ; 054a0: v_dual_lshrrev_b32 v2, 8, v2 :: v_dual_bitop2_b32 v13, s3, v3 bitop3:0x40
    dd 0x32060688    ; 054ac: v_lshrrev_b32_e32 v3, 8, v3
    dd 0xd655001d, 0x04124b0e    ; 054b0: v_add3_u32 v29, v14, v37, v4
    dd 0x36080cff, 0x00ff00ff    ; 054b8: v_and_b32_e32 v4, 0xff00ff, v6
    dd 0xd6550020, 0x041e5310    ; 054c0: v_add3_u32 v32, v16, v41, v7
    dd 0x360c10ff, 0x00ff00ff    ; 054c8: v_and_b32_e32 v6, 0xff00ff, v8
    dd 0xd6550028, 0x042a510f    ; 054d0: v_add3_u32 v40, v15, v40, v10
    dd 0x360404ff, 0x00ff00ff    ; 054d8: v_and_b32_e32 v2, 0xff00ff, v2
    dd 0xd6550025, 0x04365911    ; 054e0: v_add3_u32 v37, v17, v44, v13
    dd 0x360606ff, 0x00ff00ff    ; 054e8: v_and_b32_e32 v3, 0xff00ff, v3
    dd 0xd6550021, 0x04125705    ; 054f0: v_add3_u32 v33, v5, v43, v4
    dd 0xd6550023, 0x041a4f09    ; 054f8: v_add3_u32 v35, v9, v39, v6
    dd 0xd6550029, 0x040a610b    ; 05500: v_add3_u32 v41, v11, v48, v2
    dd 0xbf870004    ; 05508: s_delay_alu instid0(VALU_DEP_4)
    dd 0xd6550027, 0x040e490c    ; 0550c: v_add3_u32 v39, v12, v36, v3
    dd 0xbfa0040f    ; 05514: s_branch 1039
    dd 0x7e160280    ; 05518: v_mov_b32_e32 v11, 0
    dd 0x840336c1    ; 0551c: s_lshl_b32 s3, -1, s54
    dd 0xbf8700a9    ; 05520: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xbe831e03    ; 05524: s_not_b32 s3, s3
    dd 0xbf08ff34, 0x000003e0    ; 05528: s_cmp_gt_u32 s52, 0x3e0
    dd 0x51001418    ; 05530: v_add_nc_u64_e32 v[128:129], s[24:25], v[10:11]
    dd 0x986a80c1    ; 05534: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf870009    ; 05538: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b047e6a    ; 0553c: s_and_b32 s4, vcc_lo, exec_lo
    dd 0x980803c1    ; 05540: s_cselect_b32 s8, -1, s3
    dd 0x840735c1    ; 05544: s_lshl_b32 s7, -1, s53
    dd 0xbf880f9f    ; 05548: s_wait_alu depctr_va_vdst(0)
    dd 0xbf85000d    ; 0554c: s_clause 0xd
    dd 0xee05807c, 0x00000050, 0x00180080    ; 05550: global_load_b96 v[80:82], v[128:129], off offset:6144
    dd 0xee05807c, 0x00000054, 0x00198080    ; 0555c: global_load_b96 v[84:86], v[128:129], off offset:6528
    dd 0xee05807c, 0x00000058, 0x001b0080    ; 05568: global_load_b96 v[88:90], v[128:129], off offset:6912
    dd 0xee05807c, 0x0000005c, 0x001c8080    ; 05574: global_load_b96 v[92:94], v[128:129], off offset:7296
    dd 0xee05807c, 0x00000060, 0x001e0080    ; 05580: global_load_b96 v[96:98], v[128:129], off offset:7680
    dd 0xee05807c, 0x00000064, 0x001f8080    ; 0558c: global_load_b96 v[100:102], v[128:129], off offset:8064
    dd 0xee05807c, 0x00000068, 0x00210080    ; 05598: global_load_b96 v[104:106], v[128:129], off offset:8448
    dd 0xee05807c, 0x0000006c, 0x00228080    ; 055a4: global_load_b96 v[108:110], v[128:129], off offset:8832
    dd 0xee05807c, 0x00000070, 0x00240080    ; 055b0: global_load_b96 v[112:114], v[128:129], off offset:9216
    dd 0xee05807c, 0x00000074, 0x00258080    ; 055bc: global_load_b96 v[116:118], v[128:129], off offset:9600
    dd 0xee05807c, 0x00000078, 0x00270080    ; 055c8: global_load_b96 v[120:122], v[128:129], off offset:9984
    dd 0xee05807c, 0x0000007c, 0x00288080    ; 055d4: global_load_b96 v[124:126], v[128:129], off offset:10368
    dd 0xee05807c, 0x00000012, 0x002a0080    ; 055e0: global_load_b96 v[18:20], v[128:129], off offset:10752
    dd 0xee05807c, 0x0000000e, 0x002b8080    ; 055ec: global_load_b96 v[14:16], v[128:129], off offset:11136
    dd 0xbf88ff9b    ; 055f8: s_wait_alu depctr_vm_vsrc(6)
    dd 0xee05807c, 0x0000000a, 0x002d0080    ; 055fc: global_load_b96 v[10:12], v[128:129], off offset:11520
    dd 0xbf88ff83    ; 05608: s_wait_alu depctr_vm_vsrc(0)
    dd 0xee05807c, 0x00000080, 0x002e8080    ; 0560c: global_load_b96 v[128:130], v[128:129], off offset:11904
    dd 0x9383ff08, 0x00010000    ; 05618: s_bfe_i32 s3, s8, 0x10000
    dd 0xbf0c8007    ; 05620: s_bitcmp0_b32 s7, 0
    dd 0xbfc0001f    ; 05624: s_wait_loadcnt 0x1f
    dd 0x360a9803    ; 05628: v_and_b32_e32 v5, s3, v76
    dd 0x36129a03    ; 0562c: v_and_b32_e32 v9, s3, v77
    dd 0x361a9c03    ; 05630: v_and_b32_e32 v13, s3, v78
    dd 0x980380c1    ; 05634: s_cselect_b32 s3, -1, 0
    dd 0x9384ff08, 0x00010001    ; 05638: s_bfe_i32 s4, s8, 0x10001
    dd 0xd5010011, 0x000e9880    ; 05640: v_cndmask_b32_e64 v17, 0, v76, s3
    dd 0xbfc0001e    ; 05648: s_wait_loadcnt 0x1e
    dd 0xcf252080, 0x034d0004, 0x15404819    ; 0564c: v_dual_cndmask_b32 v25, 0, v77, s3 :: v_dual_bitop2_b32 v21, s4, v72 bitop3:0x40
    dd 0xcf252080, 0x034e0004, 0x1b404923    ; 05658: v_dual_cndmask_b32 v35, 0, v78, s3 :: v_dual_bitop2_b32 v27, s4, v73 bitop3:0x40
    dd 0xbf870122    ; 05664: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xcf412115, 0x00050004, 0x27404a05    ; 05668: v_dual_add_nc_u32 v5, v21, v5 :: v_dual_bitop2_b32 v39, s4, v74 bitop3:0x40
    dd 0xbf0c8107    ; 05674: s_bitcmp0_b32 s7, 1
    dd 0x4a12131b    ; 05678: v_add_nc_u32_e32 v9, v27, v9
    dd 0x980380c1    ; 0567c: s_cselect_b32 s3, -1, 0
    dd 0xbf870482    ; 05680: s_delay_alu instid0(VALU_DEP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf409127, 0x000d0080, 0x1503480d    ; 05684: v_dual_add_nc_u32 v13, v39, v13 :: v_dual_cndmask_b32 v21, 0, v72, s3
    dd 0xcf249080, 0x03490080, 0x27034a1b    ; 05690: v_dual_cndmask_b32 v27, 0, v73, s3 :: v_dual_cndmask_b32 v39, 0, v74, s3
    dd 0x9383ff08, 0x00010002    ; 0569c: s_bfe_i32 s3, s8, 0x10002
    dd 0xbf0c8207    ; 056a4: s_bitcmp0_b32 s7, 2
    dd 0xbfc0001d    ; 056a8: s_wait_loadcnt 0x1d
    dd 0x36568803    ; 056ac: v_and_b32_e32 v43, s3, v68
    dd 0x365e8a03    ; 056b0: v_and_b32_e32 v47, s3, v69
    dd 0xcf412115, 0x00110003, 0x33404611    ; 056b4: v_dual_add_nc_u32 v17, v21, v17 :: v_dual_bitop2_b32 v51, s3, v70 bitop3:0x40
    dd 0x4a2a331b    ; 056c0: v_add_nc_u32_e32 v21, v27, v25
    dd 0x4a324727    ; 056c4: v_add_nc_u32_e32 v25, v39, v35
    dd 0x980380c1    ; 056c8: s_cselect_b32 s3, -1, 0
    dd 0x9384ff08, 0x00010003    ; 056cc: s_bfe_i32 s4, s8, 0x10003
    dd 0xd501001b, 0x000e8880    ; 056d4: v_cndmask_b32_e64 v27, 0, v68, s3
    dd 0xbfc0001c    ; 056dc: s_wait_loadcnt 0x1c
    dd 0xcf252080, 0x03450004, 0x23404027    ; 056e0: v_dual_cndmask_b32 v39, 0, v69, s3 :: v_dual_bitop2_b32 v35, s4, v64 bitop3:0x40
    dd 0xcf252080, 0x03460004, 0x3740413b    ; 056ec: v_dual_cndmask_b32 v59, 0, v70, s3 :: v_dual_bitop2_b32 v55, s4, v65 bitop3:0x40
    dd 0x367e8404    ; 056f8: v_and_b32_e32 v63, s4, v66
    dd 0xbf8701a3    ; 056fc: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xd6550005, 0x048e5705    ; 05700: v_add3_u32 v5, v5, v43, v35
    dd 0xbf0c8307    ; 05708: s_bitcmp0_b32 s7, 3
    dd 0xd6550009, 0x04de5f09    ; 0570c: v_add3_u32 v9, v9, v47, v55
    dd 0x980380c1    ; 05714: s_cselect_b32 s3, -1, 0
    dd 0xd655000d, 0x04fe670d    ; 05718: v_add3_u32 v13, v13, v51, v63
    dd 0xcf249080, 0x03400080, 0x2b034123    ; 05720: v_dual_cndmask_b32 v35, 0, v64, s3 :: v_dual_cndmask_b32 v43, 0, v65, s3
    dd 0xbe8400ff, 0x00ff00ff    ; 0572c: s_mov_b32 s4, 0xff00ff
    dd 0xbf8701a9    ; 05734: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xcf252080, 0x03420004, 0x3340052f    ; 05738: v_dual_cndmask_b32 v47, 0, v66, s3 :: v_dual_bitop2_b32 v51, s4, v5 bitop3:0x40
    dd 0x320a0a88    ; 05744: v_lshrrev_b32_e32 v5, 8, v5
    dd 0xd6550011, 0x048e3711    ; 05748: v_add3_u32 v17, v17, v27, v35
    dd 0xd6550015, 0x04ae4f15    ; 05750: v_add3_u32 v21, v21, v39, v43
    dd 0x363612ff, 0x00ff00ff    ; 05758: v_and_b32_e32 v27, 0xff00ff, v9
    dd 0x32121288    ; 05760: v_lshrrev_b32_e32 v9, 8, v9
    dd 0x360a0aff, 0x00ff00ff    ; 05764: v_and_b32_e32 v5, 0xff00ff, v5
    dd 0x364622ff, 0x00ff00ff    ; 0576c: v_and_b32_e32 v35, 0xff00ff, v17
    dd 0x32222288    ; 05774: v_lshrrev_b32_e32 v17, 8, v17
    dd 0x364e2aff, 0x00ff00ff    ; 05778: v_and_b32_e32 v39, 0xff00ff, v21
    dd 0x361212ff, 0x00ff00ff    ; 05780: v_and_b32_e32 v9, 0xff00ff, v9
    dd 0x322a2a88    ; 05788: v_lshrrev_b32_e32 v21, 8, v21
    dd 0xd6550019, 0x04be7719    ; 0578c: v_add3_u32 v25, v25, v59, v47
    dd 0x362222ff, 0x00ff00ff    ; 05794: v_and_b32_e32 v17, 0xff00ff, v17
    dd 0x36561aff, 0x00ff00ff    ; 0579c: v_and_b32_e32 v43, 0xff00ff, v13
    dd 0x321a1a88    ; 057a4: v_lshrrev_b32_e32 v13, 8, v13
    dd 0x362a2aff, 0x00ff00ff    ; 057a8: v_and_b32_e32 v21, 0xff00ff, v21
    dd 0x365e32ff, 0x00ff00ff    ; 057b0: v_and_b32_e32 v47, 0xff00ff, v25
    dd 0x32323288    ; 057b8: v_lshrrev_b32_e32 v25, 8, v25
    dd 0x9383ff08, 0x00010004    ; 057bc: s_bfe_i32 s3, s8, 0x10004
    dd 0x361a1aff, 0x00ff00ff    ; 057c4: v_and_b32_e32 v13, 0xff00ff, v13
    dd 0xbfc0001b    ; 057cc: s_wait_loadcnt 0x1b
    dd 0x366e7803    ; 057d0: v_and_b32_e32 v55, s3, v60
    dd 0x36767a03    ; 057d4: v_and_b32_e32 v59, s3, v61
    dd 0x367e7c03    ; 057d8: v_and_b32_e32 v63, s3, v62
    dd 0x363232ff, 0x00ff00ff    ; 057dc: v_and_b32_e32 v25, 0xff00ff, v25
    dd 0xbf0c8407    ; 057e4: s_bitcmp0_b32 s7, 4
    dd 0x980380c1    ; 057e8: s_cselect_b32 s3, -1, 0
    dd 0x9384ff08, 0x00010005    ; 057ec: s_bfe_i32 s4, s8, 0x10005
    dd 0xd501003c, 0x000e7880    ; 057f4: v_cndmask_b32_e64 v60, 0, v60, s3
    dd 0xbfc0001a    ; 057fc: s_wait_loadcnt 0x1a
    dd 0xcf252080, 0x033d0004, 0x4040383d    ; 05800: v_dual_cndmask_b32 v61, 0, v61, s3 :: v_dual_bitop2_b32 v64, s4, v56 bitop3:0x40
    dd 0xcf252080, 0x033e0004, 0x4140393e    ; 0580c: v_dual_cndmask_b32 v62, 0, v62, s3 :: v_dual_bitop2_b32 v65, s4, v57 bitop3:0x40
    dd 0xbf870122    ; 05818: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xcf412140, 0x00370004, 0x42403a37    ; 0581c: v_dual_add_nc_u32 v55, v64, v55 :: v_dual_bitop2_b32 v66, s4, v58 bitop3:0x40
    dd 0xbf0c8507    ; 05828: s_bitcmp0_b32 s7, 5
    dd 0x4a767741    ; 0582c: v_add_nc_u32_e32 v59, v65, v59
    dd 0x980380c1    ; 05830: s_cselect_b32 s3, -1, 0
    dd 0xbf870482    ; 05834: s_delay_alu instid0(VALU_DEP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf409142, 0x003f0080, 0x3803383f    ; 05838: v_dual_add_nc_u32 v63, v66, v63 :: v_dual_cndmask_b32 v56, 0, v56, s3
    dd 0xcf249080, 0x03390080, 0x3a033a39    ; 05844: v_dual_cndmask_b32 v57, 0, v57, s3 :: v_dual_cndmask_b32 v58, 0, v58, s3
    dd 0x9383ff08, 0x00010006    ; 05850: s_bfe_i32 s3, s8, 0x10006
    dd 0xbf0c8607    ; 05858: s_bitcmp0_b32 s7, 6
    dd 0xbfc00019    ; 0585c: s_wait_loadcnt 0x19
    dd 0x36806803    ; 05860: v_and_b32_e32 v64, s3, v52
    dd 0x36826a03    ; 05864: v_and_b32_e32 v65, s3, v53
    dd 0xcf412138, 0x003c0003, 0x42403638    ; 05868: v_dual_add_nc_u32 v56, v56, v60 :: v_dual_bitop2_b32 v66, s3, v54 bitop3:0x40
    dd 0xcf410139, 0x003d013a, 0x3a003e39    ; 05874: v_dual_add_nc_u32 v57, v57, v61 :: v_dual_add_nc_u32 v58, v58, v62
    dd 0x980380c1    ; 05880: s_cselect_b32 s3, -1, 0
    dd 0x9384ff08, 0x00010007    ; 05884: s_bfe_i32 s4, s8, 0x10007
    dd 0xd5010034, 0x000e6880    ; 0588c: v_cndmask_b32_e64 v52, 0, v52, s3
    dd 0xbfc00018    ; 05894: s_wait_loadcnt 0x18
    dd 0xcf252080, 0x03350004, 0x3c403035    ; 05898: v_dual_cndmask_b32 v53, 0, v53, s3 :: v_dual_bitop2_b32 v60, s4, v48 bitop3:0x40
    dd 0xcf252080, 0x03360004, 0x3d403136    ; 058a4: v_dual_cndmask_b32 v54, 0, v54, s3 :: v_dual_bitop2_b32 v61, s4, v49 bitop3:0x40
    dd 0x367c6404    ; 058b0: v_and_b32_e32 v62, s4, v50
    dd 0xbf8701a3    ; 058b4: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xd6550037, 0x04f28137    ; 058b8: v_add3_u32 v55, v55, v64, v60
    dd 0xbf0c8707    ; 058c0: s_bitcmp0_b32 s7, 7
    dd 0xd655003b, 0x04f6833b    ; 058c4: v_add3_u32 v59, v59, v65, v61
    dd 0x980380c1    ; 058cc: s_cselect_b32 s3, -1, 0
    dd 0xd655003c, 0x04fa853f    ; 058d0: v_add3_u32 v60, v63, v66, v62
    dd 0xcf249080, 0x03300080, 0x31033130    ; 058d8: v_dual_cndmask_b32 v48, 0, v48, s3 :: v_dual_cndmask_b32 v49, 0, v49, s3
    dd 0xbe8400ff, 0x00ff00ff    ; 058e4: s_mov_b32 s4, 0xff00ff
    dd 0xbf8701a9    ; 058ec: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xcf252080, 0x03320004, 0x3d403732    ; 058f0: v_dual_cndmask_b32 v50, 0, v50, s3 :: v_dual_bitop2_b32 v61, s4, v55 bitop3:0x40
    dd 0x326e6e88    ; 058fc: v_lshrrev_b32_e32 v55, 8, v55
    dd 0xd6550030, 0x04c26938    ; 05900: v_add3_u32 v48, v56, v52, v48
    dd 0xd6550031, 0x04c66b39    ; 05908: v_add3_u32 v49, v57, v53, v49
    dd 0x366876ff, 0x00ff00ff    ; 05910: v_and_b32_e32 v52, 0xff00ff, v59
    dd 0x4a66673d    ; 05918: v_add_nc_u32_e32 v51, v61, v51
    dd 0x366a6eff, 0x00ff00ff    ; 0591c: v_and_b32_e32 v53, 0xff00ff, v55
    dd 0x366e60ff, 0x00ff00ff    ; 05924: v_and_b32_e32 v55, 0xff00ff, v48
    dd 0xbf870194    ; 0592c: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf550088, 0x00300134, 0x1b001b30    ; 05930: v_dual_lshrrev_b32 v48, 8, v48 :: v_dual_add_nc_u32 v27, v52, v27
    dd 0xcf550088, 0x003b0135, 0x05000534    ; 0593c: v_dual_lshrrev_b32 v52, 8, v59 :: v_dual_add_nc_u32 v5, v53, v5
    dd 0xbe8300ff, 0x00ff00ff    ; 05948: s_mov_b32 s3, 0xff00ff
    dd 0xbf870482    ; 05950: s_delay_alu instid0(VALU_DEP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf412137, 0x00230003, 0x30403023    ; 05954: v_dual_add_nc_u32 v35, v55, v35 :: v_dual_bitop2_b32 v48, s3, v48 bitop3:0x40
    dd 0x366a62ff, 0x00ff00ff    ; 05960: v_and_b32_e32 v53, 0xff00ff, v49
    dd 0xbe8300ff, 0x00ff00ff    ; 05968: s_mov_b32 s3, 0xff00ff
    dd 0xbf8701a9    ; 05970: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xcf552088, 0x00310003, 0x34403431    ; 05974: v_dual_lshrrev_b32 v49, 8, v49 :: v_dual_bitop2_b32 v52, s3, v52 bitop3:0x40
    dd 0xd6550032, 0x04ca6d3a    ; 05980: v_add3_u32 v50, v58, v54, v50
    dd 0xcf410130, 0x00110135, 0x27002711    ; 05988: v_dual_add_nc_u32 v17, v48, v17 :: v_dual_add_nc_u32 v39, v53, v39
    dd 0xbf870213    ; 05994: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x4a121334    ; 05998: v_add_nc_u32_e32 v9, v52, v9
    dd 0x366062ff, 0x00ff00ff    ; 0599c: v_and_b32_e32 v48, 0xff00ff, v49
    dd 0xbe8300ff, 0x00ff00ff    ; 059a4: s_mov_b32 s3, 0xff00ff
    dd 0xbf8701a9    ; 059ac: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xcf552088, 0x003c0003, 0x31403c34    ; 059b0: v_dual_lshrrev_b32 v52, 8, v60 :: v_dual_bitop2_b32 v49, s3, v60 bitop3:0x40
    dd 0x366a64ff, 0x00ff00ff    ; 059bc: v_and_b32_e32 v53, 0xff00ff, v50
    dd 0xcf550088, 0x00320130, 0x15001532    ; 059c4: v_dual_lshrrev_b32 v50, 8, v50 :: v_dual_add_nc_u32 v21, v48, v21
    dd 0x9383ff08, 0x00010008    ; 059d0: s_bfe_i32 s3, s8, 0x10008
    dd 0xbf870003    ; 059d8: s_delay_alu instid0(VALU_DEP_3)
    dd 0x366068ff, 0x00ff00ff    ; 059dc: v_and_b32_e32 v48, 0xff00ff, v52
    dd 0xbfc00017    ; 059e4: s_wait_loadcnt 0x17
    dd 0x36685803    ; 059e8: v_and_b32_e32 v52, s3, v44
    dd 0x366c5a03    ; 059ec: v_and_b32_e32 v54, s3, v45
    dd 0x366e5c03    ; 059f0: v_and_b32_e32 v55, s3, v46
    dd 0x366464ff, 0x00ff00ff    ; 059f4: v_and_b32_e32 v50, 0xff00ff, v50
    dd 0xbf0c8807    ; 059fc: s_bitcmp0_b32 s7, 8
    dd 0x980380c1    ; 05a00: s_cselect_b32 s3, -1, 0
    dd 0x9384ff08, 0x00010009    ; 05a04: s_bfe_i32 s4, s8, 0x10009
    dd 0xd501002c, 0x000e5880    ; 05a0c: v_cndmask_b32_e64 v44, 0, v44, s3
    dd 0xbfc00016    ; 05a14: s_wait_loadcnt 0x16
    dd 0xcf252080, 0x032d0004, 0x3840282d    ; 05a18: v_dual_cndmask_b32 v45, 0, v45, s3 :: v_dual_bitop2_b32 v56, s4, v40 bitop3:0x40
    dd 0xcf252080, 0x032e0004, 0x3940292e    ; 05a24: v_dual_cndmask_b32 v46, 0, v46, s3 :: v_dual_bitop2_b32 v57, s4, v41 bitop3:0x40
    dd 0xbf870122    ; 05a30: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xcf412138, 0x00340004, 0x3a402a34    ; 05a34: v_dual_add_nc_u32 v52, v56, v52 :: v_dual_bitop2_b32 v58, s4, v42 bitop3:0x40
    dd 0xbf0c8907    ; 05a40: s_bitcmp0_b32 s7, 9
    dd 0x4a6c6d39    ; 05a44: v_add_nc_u32_e32 v54, v57, v54
    dd 0x980380c1    ; 05a48: s_cselect_b32 s3, -1, 0
    dd 0xbf870482    ; 05a4c: s_delay_alu instid0(VALU_DEP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf40913a, 0x00370080, 0x28032837    ; 05a50: v_dual_add_nc_u32 v55, v58, v55 :: v_dual_cndmask_b32 v40, 0, v40, s3
    dd 0xcf249080, 0x03290080, 0x2a032a29    ; 05a5c: v_dual_cndmask_b32 v41, 0, v41, s3 :: v_dual_cndmask_b32 v42, 0, v42, s3
    dd 0x9383ff08, 0x0001000a    ; 05a68: s_bfe_i32 s3, s8, 0x1000a
    dd 0xbf0c8a07    ; 05a70: s_bitcmp0_b32 s7, 10
    dd 0xbfc00015    ; 05a74: s_wait_loadcnt 0x15
    dd 0x36704803    ; 05a78: v_and_b32_e32 v56, s3, v36
    dd 0x36724a03    ; 05a7c: v_and_b32_e32 v57, s3, v37
    dd 0xcf412128, 0x002c0003, 0x3a402628    ; 05a80: v_dual_add_nc_u32 v40, v40, v44 :: v_dual_bitop2_b32 v58, s3, v38 bitop3:0x40
    dd 0xcf410129, 0x002d012a, 0x2a002e29    ; 05a8c: v_dual_add_nc_u32 v41, v41, v45 :: v_dual_add_nc_u32 v42, v42, v46
    dd 0x980380c1    ; 05a98: s_cselect_b32 s3, -1, 0
    dd 0x9384ff08, 0x0001000b    ; 05a9c: s_bfe_i32 s4, s8, 0x1000b
    dd 0xd5010024, 0x000e4880    ; 05aa4: v_cndmask_b32_e64 v36, 0, v36, s3
    dd 0xbfc00014    ; 05aac: s_wait_loadcnt 0x14
    dd 0xcf252080, 0x03250004, 0x2c402025    ; 05ab0: v_dual_cndmask_b32 v37, 0, v37, s3 :: v_dual_bitop2_b32 v44, s4, v32 bitop3:0x40
    dd 0xcf252080, 0x03260004, 0x2d402126    ; 05abc: v_dual_cndmask_b32 v38, 0, v38, s3 :: v_dual_bitop2_b32 v45, s4, v33 bitop3:0x40
    dd 0x365c4404    ; 05ac8: v_and_b32_e32 v46, s4, v34
    dd 0xbf8701a3    ; 05acc: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xd655002c, 0x04b27134    ; 05ad0: v_add3_u32 v44, v52, v56, v44
    dd 0xbf0c8b07    ; 05ad8: s_bitcmp0_b32 s7, 11
    dd 0xd655002d, 0x04b67336    ; 05adc: v_add3_u32 v45, v54, v57, v45
    dd 0x980380c1    ; 05ae4: s_cselect_b32 s3, -1, 0
    dd 0xd655002e, 0x04ba7537    ; 05ae8: v_add3_u32 v46, v55, v58, v46
    dd 0xcf249080, 0x03200080, 0x21032120    ; 05af0: v_dual_cndmask_b32 v32, 0, v32, s3 :: v_dual_cndmask_b32 v33, 0, v33, s3
    dd 0xbe8400ff, 0x00ff00ff    ; 05afc: s_mov_b32 s4, 0xff00ff
    dd 0xbf8701a9    ; 05b04: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xcf252080, 0x03220004, 0x34402c22    ; 05b08: v_dual_cndmask_b32 v34, 0, v34, s3 :: v_dual_bitop2_b32 v52, s4, v44 bitop3:0x40
    dd 0x32585888    ; 05b14: v_lshrrev_b32_e32 v44, 8, v44
    dd 0xd6550020, 0x04824928    ; 05b18: v_add3_u32 v32, v40, v36, v32
    dd 0xd6550021, 0x04864b29    ; 05b20: v_add3_u32 v33, v41, v37, v33
    dd 0xbe8300ff, 0x00ff00ff    ; 05b28: s_mov_b32 s3, 0xff00ff
    dd 0xbf8704c9    ; 05b30: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_3) | instid1(SALU_CYCLE_1)
    dd 0xcf552088, 0x002d0003, 0x24402d25    ; 05b34: v_dual_lshrrev_b32 v37, 8, v45 :: v_dual_bitop2_b32 v36, s3, v45 bitop3:0x40
    dd 0x365058ff, 0x00ff00ff    ; 05b40: v_and_b32_e32 v40, 0xff00ff, v44
    dd 0x365240ff, 0x00ff00ff    ; 05b48: v_and_b32_e32 v41, 0xff00ff, v32
    dd 0xbe8300ff, 0x00ff00ff    ; 05b50: s_mov_b32 s3, 0xff00ff
    dd 0xcf552088, 0x00200003, 0x2c402120    ; 05b58: v_dual_lshrrev_b32 v32, 8, v32 :: v_dual_bitop2_b32 v44, s3, v33 bitop3:0x40
    dd 0x364a4aff, 0x00ff00ff    ; 05b64: v_and_b32_e32 v37, 0xff00ff, v37
    dd 0x32424288    ; 05b6c: v_lshrrev_b32_e32 v33, 8, v33
    dd 0xd6550022, 0x048a4d2a    ; 05b70: v_add3_u32 v34, v42, v38, v34
    dd 0xbf8704a4    ; 05b78: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x364040ff, 0x00ff00ff    ; 05b7c: v_and_b32_e32 v32, 0xff00ff, v32
    dd 0xbe8300ff, 0x00ff00ff    ; 05b84: s_mov_b32 s3, 0xff00ff
    dd 0xcf552088, 0x002e0003, 0x26402e2a    ; 05b8c: v_dual_lshrrev_b32 v42, 8, v46 :: v_dual_bitop2_b32 v38, s3, v46 bitop3:0x40
    dd 0x364242ff, 0x00ff00ff    ; 05b98: v_and_b32_e32 v33, 0xff00ff, v33
    dd 0x365a44ff, 0x00ff00ff    ; 05ba0: v_and_b32_e32 v45, 0xff00ff, v34
    dd 0x32444488    ; 05ba8: v_lshrrev_b32_e32 v34, 8, v34
    dd 0xbf870004    ; 05bac: s_delay_alu instid0(VALU_DEP_4)
    dd 0xd6550026, 0x049a5731    ; 05bb0: v_add3_u32 v38, v49, v43, v38
    dd 0x365454ff, 0x00ff00ff    ; 05bb8: v_and_b32_e32 v42, 0xff00ff, v42
    dd 0x9383ff08, 0x0001000c    ; 05bc0: s_bfe_i32 s3, s8, 0x1000c
    dd 0xd655002b, 0x04b65f35    ; 05bc8: v_add3_u32 v43, v53, v47, v45
    dd 0xbfc00013    ; 05bd0: s_wait_loadcnt 0x13
    dd 0x365a3803    ; 05bd4: v_and_b32_e32 v45, s3, v28
    dd 0x365c3a03    ; 05bd8: v_and_b32_e32 v46, s3, v29
    dd 0x365e3c03    ; 05bdc: v_and_b32_e32 v47, s3, v30
    dd 0xd655000d, 0x04aa1b30    ; 05be0: v_add3_u32 v13, v48, v13, v42
    dd 0x364444ff, 0x00ff00ff    ; 05be8: v_and_b32_e32 v34, 0xff00ff, v34
    dd 0xbf0c8c07    ; 05bf0: s_bitcmp0_b32 s7, 12
    dd 0x980380c1    ; 05bf4: s_cselect_b32 s3, -1, 0
    dd 0x9384ff08, 0x0001000d    ; 05bf8: s_bfe_i32 s4, s8, 0x1000d
    dd 0xbfc00012    ; 05c00: s_wait_loadcnt 0x12
    dd 0xcf252080, 0x031c0004, 0x2a40161c    ; 05c04: v_dual_cndmask_b32 v28, 0, v28, s3 :: v_dual_bitop2_b32 v42, s4, v22 bitop3:0x40
    dd 0xcf252080, 0x031d0004, 0x3040171d    ; 05c10: v_dual_cndmask_b32 v29, 0, v29, s3 :: v_dual_bitop2_b32 v48, s4, v23 bitop3:0x40
    dd 0xcf252080, 0x031e0004, 0x3140181e    ; 05c1c: v_dual_cndmask_b32 v30, 0, v30, s3 :: v_dual_bitop2_b32 v49, s4, v24 bitop3:0x40
    dd 0xbf870223    ; 05c28: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0x4a545b2a    ; 05c2c: v_add_nc_u32_e32 v42, v42, v45
    dd 0xd6550019, 0x048a3332    ; 05c30: v_add3_u32 v25, v50, v25, v34
    dd 0x4a445d30    ; 05c38: v_add_nc_u32_e32 v34, v48, v46
    dd 0xbf0c8d07    ; 05c3c: s_bitcmp0_b32 s7, 13
    dd 0x4a5a5f31    ; 05c40: v_add_nc_u32_e32 v45, v49, v47
    dd 0x980380c1    ; 05c44: s_cselect_b32 s3, -1, 0
    dd 0x9384ff08, 0x0001000e    ; 05c48: s_bfe_i32 s4, s8, 0x1000e
    dd 0xd5010016, 0x000e2c80    ; 05c50: v_cndmask_b32_e64 v22, 0, v22, s3
    dd 0xbfc00011    ; 05c58: s_wait_loadcnt 0x11
    dd 0xcf252080, 0x03170004, 0x2e400617    ; 05c5c: v_dual_cndmask_b32 v23, 0, v23, s3 :: v_dual_bitop2_b32 v46, s4, v6 bitop3:0x40
    dd 0xcf252080, 0x03180004, 0x2f400718    ; 05c68: v_dual_cndmask_b32 v24, 0, v24, s3 :: v_dual_bitop2_b32 v47, s4, v7 bitop3:0x40
    dd 0x36601004    ; 05c74: v_and_b32_e32 v48, s4, v8
    dd 0xbf8701a3    ; 05c78: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xcf410116, 0x001c0117, 0x17001d16    ; 05c7c: v_dual_add_nc_u32 v22, v22, v28 :: v_dual_add_nc_u32 v23, v23, v29
    dd 0xbf0c8e07    ; 05c88: s_bitcmp0_b32 s7, 14
    dd 0x4a303d18    ; 05c8c: v_add_nc_u32_e32 v24, v24, v30
    dd 0x980380c1    ; 05c90: s_cselect_b32 s3, -1, 0
    dd 0x9384ff08, 0x0001000f    ; 05c94: s_bfe_i32 s4, s8, 0x1000f
    dd 0xd5010006, 0x000e0c80    ; 05c9c: v_cndmask_b32_e64 v6, 0, v6, s3
    dd 0xbfc00010    ; 05ca4: s_wait_loadcnt 0x10
    dd 0xcf252080, 0x03070004, 0x1c400207    ; 05ca8: v_dual_cndmask_b32 v7, 0, v7, s3 :: v_dual_bitop2_b32 v28, s4, v2 bitop3:0x40
    dd 0xcf252080, 0x03080004, 0x1d400308    ; 05cb4: v_dual_cndmask_b32 v8, 0, v8, s3 :: v_dual_bitop2_b32 v29, s4, v3 bitop3:0x40
    dd 0x363c0804    ; 05cc0: v_and_b32_e32 v30, s4, v4
    dd 0xbf8701a3    ; 05cc4: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xd655001c, 0x04725d2a    ; 05cc8: v_add3_u32 v28, v42, v46, v28
    dd 0xbf0c8f07    ; 05cd0: s_bitcmp0_b32 s7, 15
    dd 0xd655001d, 0x04765f22    ; 05cd4: v_add3_u32 v29, v34, v47, v29
    dd 0x980380c1    ; 05cdc: s_cselect_b32 s3, -1, 0
    dd 0xd655001e, 0x047a612d    ; 05ce0: v_add3_u32 v30, v45, v48, v30
    dd 0xcf249080, 0x03020080, 0x03030302    ; 05ce8: v_dual_cndmask_b32 v2, 0, v2, s3 :: v_dual_cndmask_b32 v3, 0, v3, s3
    dd 0xd5010004, 0x000e0880    ; 05cf4: v_cndmask_b32_e64 v4, 0, v4, s3
    dd 0x364438ff, 0x00ff00ff    ; 05cfc: v_and_b32_e32 v34, 0xff00ff, v28
    dd 0x32383888    ; 05d04: v_lshrrev_b32_e32 v28, 8, v28
    dd 0xbf8704c4    ; 05d08: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_3) | instid1(SALU_CYCLE_1)
    dd 0xd6550002, 0x040a0d16    ; 05d0c: v_add3_u32 v2, v22, v6, v2
    dd 0xd6550003, 0x040e0f17    ; 05d14: v_add3_u32 v3, v23, v7, v3
    dd 0xd6550004, 0x04121118    ; 05d1c: v_add3_u32 v4, v24, v8, v4
    dd 0xbe8300ff, 0x00ff00ff    ; 05d24: s_mov_b32 s3, 0xff00ff
    dd 0xcf552088, 0x001d0003, 0x06401d07    ; 05d2c: v_dual_lshrrev_b32 v7, 8, v29 :: v_dual_bitop2_b32 v6, s3, v29 bitop3:0x40
    dd 0xbe8300ff, 0x00ff00ff    ; 05d38: s_mov_b32 s3, 0xff00ff
    dd 0xbf8704b9    ; 05d40: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf552088, 0x001e0003, 0x08401e16    ; 05d44: v_dual_lshrrev_b32 v22, 8, v30 :: v_dual_bitop2_b32 v8, s3, v30 bitop3:0x40
    dd 0x362e04ff, 0x00ff00ff    ; 05d50: v_and_b32_e32 v23, 0xff00ff, v2
    dd 0xbe8300ff, 0x00ff00ff    ; 05d58: s_mov_b32 s3, 0xff00ff
    dd 0xcf552088, 0x00020003, 0x18400302    ; 05d60: v_dual_lshrrev_b32 v2, 8, v2 :: v_dual_bitop2_b32 v24, s3, v3 bitop3:0x40
    dd 0xbe8300ff, 0x00ff00ff    ; 05d6c: s_mov_b32 s3, 0xff00ff
    dd 0xbf870009    ; 05d74: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf552088, 0x00030003, 0x1d400403    ; 05d78: v_dual_lshrrev_b32 v3, 8, v3 :: v_dual_bitop2_b32 v29, s3, v4 bitop3:0x40
    dd 0x32080888    ; 05d84: v_lshrrev_b32_e32 v4, 8, v4
    dd 0xd655001e, 0x048a6933    ; 05d88: v_add3_u32 v30, v51, v52, v34
    dd 0x363838ff, 0x00ff00ff    ; 05d90: v_and_b32_e32 v28, 0xff00ff, v28
    dd 0xd6550006, 0x041a491b    ; 05d98: v_add3_u32 v6, v27, v36, v6
    dd 0x360e0eff, 0x00ff00ff    ; 05da0: v_and_b32_e32 v7, 0xff00ff, v7
    dd 0x362c2cff, 0x00ff00ff    ; 05da8: v_and_b32_e32 v22, 0xff00ff, v22
    dd 0xd6550017, 0x045e5323    ; 05db0: v_add3_u32 v23, v35, v41, v23
    dd 0x360404ff, 0x00ff00ff    ; 05db8: v_and_b32_e32 v2, 0xff00ff, v2
    dd 0xd6550018, 0x04625927    ; 05dc0: v_add3_u32 v24, v39, v44, v24
    dd 0x360606ff, 0x00ff00ff    ; 05dc8: v_and_b32_e32 v3, 0xff00ff, v3
    dd 0x360808ff, 0x00ff00ff    ; 05dd0: v_and_b32_e32 v4, 0xff00ff, v4
    dd 0xd6550005, 0x04725105    ; 05dd8: v_add3_u32 v5, v5, v40, v28
    dd 0xd6550007, 0x041e4b09    ; 05de0: v_add3_u32 v7, v9, v37, v7
    dd 0xd6550002, 0x040a4111    ; 05de8: v_add3_u32 v2, v17, v32, v2
    dd 0xd6550003, 0x040e4315    ; 05df0: v_add3_u32 v3, v21, v33, v3
    dd 0x9389ff08, 0x00010010    ; 05df8: s_bfe_i32 s9, s8, 0x10010
    dd 0xbf0c9007    ; 05e00: s_bitcmp0_b32 s7, 16
    dd 0x980380c1    ; 05e04: s_cselect_b32 s3, -1, 0
    dd 0x938aff08, 0x00010011    ; 05e08: s_bfe_i32 s10, s8, 0x10011
    dd 0xbf0c9107    ; 05e10: s_bitcmp0_b32 s7, 17
    dd 0x980480c1    ; 05e14: s_cselect_b32 s4, -1, 0
    dd 0x938bff08, 0x00010012    ; 05e18: s_bfe_i32 s11, s8, 0x10012
    dd 0xbf0c9207    ; 05e20: s_bitcmp0_b32 s7, 18
    dd 0x980580c1    ; 05e24: s_cselect_b32 s5, -1, 0
    dd 0x938cff08, 0x00010013    ; 05e28: s_bfe_i32 s12, s8, 0x10013
    dd 0xbf0c9307    ; 05e30: s_bitcmp0_b32 s7, 19
    dd 0x980680c1    ; 05e34: s_cselect_b32 s6, -1, 0
    dd 0x938dff08, 0x00010014    ; 05e38: s_bfe_i32 s13, s8, 0x10014
    dd 0xbfc0000f    ; 05e40: s_wait_loadcnt 0xf
    dd 0xcf252080, 0x03500009, 0x09405011    ; 05e44: v_dual_cndmask_b32 v17, 0, v80, s3 :: v_dual_bitop2_b32 v9, s9, v80 bitop3:0x40
    dd 0xbfc0000e    ; 05e50: s_wait_loadcnt 0xe
    dd 0xcf252080, 0x0454000a, 0x1540541b    ; 05e54: v_dual_cndmask_b32 v27, 0, v84, s4 :: v_dual_bitop2_b32 v21, s10, v84 bitop3:0x40
    dd 0xbfc0000d    ; 05e60: s_wait_loadcnt 0xd
    dd 0xcf252080, 0x0558000b, 0x1c405820    ; 05e64: v_dual_cndmask_b32 v32, 0, v88, s5 :: v_dual_bitop2_b32 v28, s11, v88 bitop3:0x40
    dd 0xbfc0000c    ; 05e70: s_wait_loadcnt 0xc
    dd 0xcf252080, 0x065c000c, 0x21405c22    ; 05e74: v_dual_cndmask_b32 v34, 0, v92, s6 :: v_dual_bitop2_b32 v33, s12, v92 bitop3:0x40
    dd 0xbfc0000b    ; 05e80: s_wait_loadcnt 0xb
    dd 0x3646c00d    ; 05e84: v_and_b32_e32 v35, s13, v96
    dd 0xcf252080, 0x03510009, 0x24405125    ; 05e88: v_dual_cndmask_b32 v37, 0, v81, s3 :: v_dual_bitop2_b32 v36, s9, v81 bitop3:0x40
    dd 0xcf252080, 0x0455000a, 0x27405528    ; 05e94: v_dual_cndmask_b32 v40, 0, v85, s4 :: v_dual_bitop2_b32 v39, s10, v85 bitop3:0x40
    dd 0xcf252080, 0x0559000b, 0x2940592a    ; 05ea0: v_dual_cndmask_b32 v42, 0, v89, s5 :: v_dual_bitop2_b32 v41, s11, v89 bitop3:0x40
    dd 0xbfc00000    ; 05eac: s_wait_loadcnt 0x0
    dd 0xcf252080, 0x6a80000c, 0x2d405d2c    ; 05eb0: v_dual_cndmask_b32 v44, 0, v128, vcc_lo :: v_dual_bitop2_b32 v45, s12, v93 bitop3:0x40
    dd 0xd501002e, 0x001aba80    ; 05ebc: v_cndmask_b32_e64 v46, 0, v93, s6
    dd 0x365ec20d    ; 05ec4: v_and_b32_e32 v47, s13, v97
    dd 0xcf252080, 0x6a810009, 0x31405230    ; 05ec8: v_dual_cndmask_b32 v48, 0, v129, vcc_lo :: v_dual_bitop2_b32 v49, s9, v82 bitop3:0x40
    dd 0xd5010032, 0x000ea480    ; 05ed4: v_cndmask_b32_e64 v50, 0, v82, s3
    dd 0xcf252080, 0x0456000a, 0x33405634    ; 05edc: v_dual_cndmask_b32 v52, 0, v86, s4 :: v_dual_bitop2_b32 v51, s10, v86 bitop3:0x40
    dd 0xcf252080, 0x055a000b, 0x35405a36    ; 05ee8: v_dual_cndmask_b32 v54, 0, v90, s5 :: v_dual_bitop2_b32 v53, s11, v90 bitop3:0x40
    dd 0xcf252080, 0x065e000c, 0x37405e38    ; 05ef4: v_dual_cndmask_b32 v56, 0, v94, s6 :: v_dual_bitop2_b32 v55, s12, v94 bitop3:0x40
    dd 0x3672c40d    ; 05f00: v_and_b32_e32 v57, s13, v98
    dd 0xca610480, 0x3a081315    ; 05f04: v_dual_cndmask_b32 v58, 0, v130 :: v_dual_add_nc_u32 v9, v21, v9
    dd 0x4a22231b    ; 05f0c: v_add_nc_u32_e32 v17, v27, v17
    dd 0xcf410127, 0x00240128, 0x1b002515    ; 05f10: v_dual_add_nc_u32 v21, v39, v36 :: v_dual_add_nc_u32 v27, v40, v37
    dd 0x4a486333    ; 05f1c: v_add_nc_u32_e32 v36, v51, v49
    dd 0xbf870214    ; 05f20: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd6550009, 0x04863909    ; 05f24: v_add3_u32 v9, v9, v28, v33
    dd 0xd6550011, 0x048a4111    ; 05f2c: v_add3_u32 v17, v17, v32, v34
    dd 0xbf8704b4    ; 05f34: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xd6550015, 0x04b65315    ; 05f38: v_add3_u32 v21, v21, v41, v45
    dd 0xd655001b, 0x04ba551b    ; 05f40: v_add3_u32 v27, v27, v42, v46
    dd 0xbe8300ff, 0x00ff00ff    ; 05f48: s_mov_b32 s3, 0xff00ff
    dd 0xcf412134, 0x00320003, 0x2040091c    ; 05f50: v_dual_add_nc_u32 v28, v52, v50 :: v_dual_bitop2_b32 v32, s3, v9 bitop3:0x40
    dd 0x32121288    ; 05f5c: v_lshrrev_b32_e32 v9, 8, v9
    dd 0x364222ff, 0x00ff00ff    ; 05f60: v_and_b32_e32 v33, 0xff00ff, v17
    dd 0x32222288    ; 05f68: v_lshrrev_b32_e32 v17, 8, v17
    dd 0x36442aff, 0x00ff00ff    ; 05f6c: v_and_b32_e32 v34, 0xff00ff, v21
    dd 0x322a2a88    ; 05f74: v_lshrrev_b32_e32 v21, 8, v21
    dd 0x361212ff, 0x00ff00ff    ; 05f78: v_and_b32_e32 v9, 0xff00ff, v9
    dd 0x364a36ff, 0x00ff00ff    ; 05f80: v_and_b32_e32 v37, 0xff00ff, v27
    dd 0xbe8300ff, 0x00ff00ff    ; 05f88: s_mov_b32 s3, 0xff00ff
    dd 0xbf870009    ; 05f90: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf552088, 0x001b0003, 0x1140111b    ; 05f94: v_dual_lshrrev_b32 v27, 8, v27 :: v_dual_bitop2_b32 v17, s3, v17 bitop3:0x40
    dd 0x362a2aff, 0x00ff00ff    ; 05fa0: v_and_b32_e32 v21, 0xff00ff, v21
    dd 0xd6550024, 0x04de6b24    ; 05fa8: v_add3_u32 v36, v36, v53, v55
    dd 0xd655001c, 0x04e26d1c    ; 05fb0: v_add3_u32 v28, v28, v54, v56
    dd 0xbf0c9407    ; 05fb8: s_bitcmp0_b32 s7, 20
    dd 0x363636ff, 0x00ff00ff    ; 05fbc: v_and_b32_e32 v27, 0xff00ff, v27
    dd 0x986a80c1    ; 05fc4: s_cselect_b32 vcc_lo, -1, 0
    dd 0x364e48ff, 0x00ff00ff    ; 05fc8: v_and_b32_e32 v39, 0xff00ff, v36
    dd 0xca52c080, 0x2828c280    ; 05fd0: v_dual_cndmask_b32 v40, 0, v96 :: v_dual_cndmask_b32 v41, 0, v97
    dd 0xcf255080, 0x6a620088, 0x2400242a    ; 05fd8: v_dual_cndmask_b32 v42, 0, v98, vcc_lo :: v_dual_lshrrev_b32 v36, 8, v36
    dd 0xbf870003    ; 05fe4: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd6550008, 0x049e1126    ; 05fe8: v_add3_u32 v8, v38, v8, v39
    dd 0x364c38ff, 0x00ff00ff    ; 05ff0: v_and_b32_e32 v38, 0xff00ff, v28
    dd 0x32383888    ; 05ff8: v_lshrrev_b32_e32 v28, 8, v28
    dd 0x9383ff08, 0x00010015    ; 05ffc: s_bfe_i32 s3, s8, 0x10015
    dd 0x364848ff, 0x00ff00ff    ; 06004: v_and_b32_e32 v36, 0xff00ff, v36
    dd 0x364ec803    ; 0600c: v_and_b32_e32 v39, s3, v100
    dd 0x365aca03    ; 06010: v_and_b32_e32 v45, s3, v101
    dd 0x365ccc03    ; 06014: v_and_b32_e32 v46, s3, v102
    dd 0xd655001d, 0x049a3b2b    ; 06018: v_add3_u32 v29, v43, v29, v38
    dd 0xd655000d, 0x04922d0d    ; 06020: v_add3_u32 v13, v13, v22, v36
    dd 0x4a2c4727    ; 06028: v_add_nc_u32_e32 v22, v39, v35
    dd 0xbe8300ff, 0x00ff00ff    ; 0602c: s_mov_b32 s3, 0xff00ff
    dd 0xbf870149    ; 06034: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_3) | instid1(VALU_DEP_2)
    dd 0xcf41212d, 0x002f0003, 0x1c401c23    ; 06038: v_dual_add_nc_u32 v35, v45, v47 :: v_dual_bitop2_b32 v28, s3, v28 bitop3:0x40
    dd 0x4a48732e    ; 06044: v_add_nc_u32_e32 v36, v46, v57
    dd 0xbf0c9507    ; 06048: s_bitcmp0_b32 s7, 21
    dd 0x986a80c1    ; 0604c: s_cselect_b32 vcc_lo, -1, 0
    dd 0xd6550004, 0x04720919    ; 06050: v_add3_u32 v4, v25, v4, v28
    dd 0xca52c880, 0x191cca80    ; 06058: v_dual_cndmask_b32 v25, 0, v100 :: v_dual_cndmask_b32 v28, 0, v101
    dd 0x024ccc80    ; 06060: v_cndmask_b32_e32 v38, 0, v102, vcc_lo
    dd 0x9383ff08, 0x00010016    ; 06064: s_bfe_i32 s3, s8, 0x10016
    dd 0xbf0c9607    ; 0606c: s_bitcmp0_b32 s7, 22
    dd 0x364ed003    ; 06070: v_and_b32_e32 v39, s3, v104
    dd 0x3656d203    ; 06074: v_and_b32_e32 v43, s3, v105
    dd 0xcf412119, 0x00280003, 0x2d406a19    ; 06078: v_dual_add_nc_u32 v25, v25, v40 :: v_dual_bitop2_b32 v45, s3, v106 bitop3:0x40
    dd 0xcf41011c, 0x00290126, 0x26002a1c    ; 06084: v_dual_add_nc_u32 v28, v28, v41 :: v_dual_add_nc_u32 v38, v38, v42
    dd 0x986a80c1    ; 06090: s_cselect_b32 vcc_lo, -1, 0
    dd 0x9383ff08, 0x00010017    ; 06094: s_bfe_i32 s3, s8, 0x10017
    dd 0x0250d080    ; 0609c: v_cndmask_b32_e32 v40, 0, v104, vcc_lo
    dd 0xcf252080, 0x6a690003, 0x29406c2a    ; 060a0: v_dual_cndmask_b32 v42, 0, v105, vcc_lo :: v_dual_bitop2_b32 v41, s3, v108 bitop3:0x40
    dd 0xcf252080, 0x6a6a0003, 0x2e406d2f    ; 060ac: v_dual_cndmask_b32 v47, 0, v106, vcc_lo :: v_dual_bitop2_b32 v46, s3, v109 bitop3:0x40
    dd 0x3662dc03    ; 060b8: v_and_b32_e32 v49, s3, v110
    dd 0xbf8701a3    ; 060bc: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xd6550016, 0x04a64f16    ; 060c0: v_add3_u32 v22, v22, v39, v41
    dd 0xbf0c9707    ; 060c8: s_bitcmp0_b32 s7, 23
    dd 0xd6550023, 0x04ba5723    ; 060cc: v_add3_u32 v35, v35, v43, v46
    dd 0x986a80c1    ; 060d4: s_cselect_b32 vcc_lo, -1, 0
    dd 0xd6550024, 0x04c65b24    ; 060d8: v_add3_u32 v36, v36, v45, v49
    dd 0xcf249080, 0x6a6c0080, 0x296a6d27    ; 060e0: v_dual_cndmask_b32 v39, 0, v108, vcc_lo :: v_dual_cndmask_b32 v41, 0, v109, vcc_lo
    dd 0x0256dc80    ; 060ec: v_cndmask_b32_e32 v43, 0, v110, vcc_lo
    dd 0x365a2cff, 0x00ff00ff    ; 060f0: v_and_b32_e32 v45, 0xff00ff, v22
    dd 0x322c2c88    ; 060f8: v_lshrrev_b32_e32 v22, 8, v22
    dd 0xbf870004    ; 060fc: s_delay_alu instid0(VALU_DEP_4)
    dd 0xd6550019, 0x049e5119    ; 06100: v_add3_u32 v25, v25, v40, v39
    dd 0xd655001c, 0x04a6551c    ; 06108: v_add3_u32 v28, v28, v42, v41
    dd 0x364e46ff, 0x00ff00ff    ; 06110: v_and_b32_e32 v39, 0xff00ff, v35
    dd 0xd655001e, 0x04b6411e    ; 06118: v_add3_u32 v30, v30, v32, v45
    dd 0x362c2cff, 0x00ff00ff    ; 06120: v_and_b32_e32 v22, 0xff00ff, v22
    dd 0x364032ff, 0x00ff00ff    ; 06128: v_and_b32_e32 v32, 0xff00ff, v25
    dd 0x32323288    ; 06130: v_lshrrev_b32_e32 v25, 8, v25
    dd 0xd6550006, 0x049e4506    ; 06134: v_add3_u32 v6, v6, v34, v39
    dd 0x32444688    ; 0613c: v_lshrrev_b32_e32 v34, 8, v35
    dd 0xd6550005, 0x045a1305    ; 06140: v_add3_u32 v5, v5, v9, v22
    dd 0xd6550009, 0x04824317    ; 06148: v_add3_u32 v9, v23, v33, v32
    dd 0x362c32ff, 0x00ff00ff    ; 06150: v_and_b32_e32 v22, 0xff00ff, v25
    dd 0x362e38ff, 0x00ff00ff    ; 06158: v_and_b32_e32 v23, 0xff00ff, v28
    dd 0xbe8300ff, 0x00ff00ff    ; 06160: s_mov_b32 s3, 0xff00ff
    dd 0xbf870249    ; 06168: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_3) | instid1(VALU_DEP_4)
    dd 0xcf552088, 0x001c0003, 0x1940221c    ; 0616c: v_dual_lshrrev_b32 v28, 8, v28 :: v_dual_bitop2_b32 v25, s3, v34 bitop3:0x40
    dd 0xd6550020, 0x04ae5f26    ; 06178: v_add3_u32 v32, v38, v47, v43
    dd 0xd6550002, 0x045a2302    ; 06180: v_add3_u32 v2, v2, v17, v22
    dd 0xd6550011, 0x045e4b18    ; 06188: v_add3_u32 v17, v24, v37, v23
    dd 0xd6550007, 0x04662b07    ; 06190: v_add3_u32 v7, v7, v21, v25
    dd 0x362a38ff, 0x00ff00ff    ; 06198: v_and_b32_e32 v21, 0xff00ff, v28
    dd 0xbe8300ff, 0x00ff00ff    ; 061a0: s_mov_b32 s3, 0xff00ff
    dd 0xbf8704a9    ; 061a8: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf552088, 0x00240003, 0x16402417    ; 061ac: v_dual_lshrrev_b32 v23, 8, v36 :: v_dual_bitop2_b32 v22, s3, v36 bitop3:0x40
    dd 0xbe8300ff, 0x00ff00ff    ; 061b8: s_mov_b32 s3, 0xff00ff
    dd 0xcf552088, 0x00200003, 0x18402019    ; 061c0: v_dual_lshrrev_b32 v25, 8, v32 :: v_dual_bitop2_b32 v24, s3, v32 bitop3:0x40
    dd 0xd6550003, 0x04563703    ; 061cc: v_add3_u32 v3, v3, v27, v21
    dd 0x9383ff08, 0x00010018    ; 061d4: s_bfe_i32 s3, s8, 0x10018
    dd 0x362a2eff, 0x00ff00ff    ; 061dc: v_and_b32_e32 v21, 0xff00ff, v23
    dd 0x362ee003    ; 061e4: v_and_b32_e32 v23, s3, v112
    dd 0x3636e203    ; 061e8: v_and_b32_e32 v27, s3, v113
    dd 0x3638e403    ; 061ec: v_and_b32_e32 v28, s3, v114
    dd 0x363232ff, 0x00ff00ff    ; 061f0: v_and_b32_e32 v25, 0xff00ff, v25
    dd 0xbf0c9807    ; 061f8: s_bitcmp0_b32 s7, 24
    dd 0x986a80c1    ; 061fc: s_cselect_b32 vcc_lo, -1, 0
    dd 0x9383ff08, 0x00010019    ; 06200: s_bfe_i32 s3, s8, 0x10019
    dd 0x0240e080    ; 06208: v_cndmask_b32_e32 v32, 0, v112, vcc_lo
    dd 0xcf252080, 0x6a710003, 0x21407422    ; 0620c: v_dual_cndmask_b32 v34, 0, v113, vcc_lo :: v_dual_bitop2_b32 v33, s3, v116 bitop3:0x40
    dd 0xcf252080, 0x6a720003, 0x23407524    ; 06218: v_dual_cndmask_b32 v36, 0, v114, vcc_lo :: v_dual_bitop2_b32 v35, s3, v117 bitop3:0x40
    dd 0xbf870122    ; 06224: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xcf412121, 0x00170003, 0x25407617    ; 06228: v_dual_add_nc_u32 v23, v33, v23 :: v_dual_bitop2_b32 v37, s3, v118 bitop3:0x40
    dd 0xbf0c9907    ; 06234: s_bitcmp0_b32 s7, 25
    dd 0x4a363723    ; 06238: v_add_nc_u32_e32 v27, v35, v27
    dd 0x986a80c1    ; 0623c: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf870002    ; 06240: s_delay_alu instid0(VALU_DEP_2)
    dd 0x4a383925    ; 06244: v_add_nc_u32_e32 v28, v37, v28
    dd 0xcf249080, 0x6a740080, 0x236a7521    ; 06248: v_dual_cndmask_b32 v33, 0, v116, vcc_lo :: v_dual_cndmask_b32 v35, 0, v117, vcc_lo
    dd 0x024aec80    ; 06254: v_cndmask_b32_e32 v37, 0, v118, vcc_lo
    dd 0x9383ff08, 0x0001001a    ; 06258: s_bfe_i32 s3, s8, 0x1001a
    dd 0xbf0c9a07    ; 06260: s_bitcmp0_b32 s7, 26
    dd 0x364cf003    ; 06264: v_and_b32_e32 v38, s3, v120
    dd 0x364ef203    ; 06268: v_and_b32_e32 v39, s3, v121
    dd 0xcf412121, 0x00200003, 0x28407a20    ; 0626c: v_dual_add_nc_u32 v32, v33, v32 :: v_dual_bitop2_b32 v40, s3, v122 bitop3:0x40
    dd 0xcf410123, 0x00220125, 0x22002421    ; 06278: v_dual_add_nc_u32 v33, v35, v34 :: v_dual_add_nc_u32 v34, v37, v36
    dd 0x986a80c1    ; 06284: s_cselect_b32 vcc_lo, -1, 0
    dd 0x9383ff08, 0x0001001b    ; 06288: s_bfe_i32 s3, s8, 0x1001b
    dd 0x0246f080    ; 06290: v_cndmask_b32_e32 v35, 0, v120, vcc_lo
    dd 0xcf252080, 0x6a790003, 0x24407c25    ; 06294: v_dual_cndmask_b32 v37, 0, v121, vcc_lo :: v_dual_bitop2_b32 v36, s3, v124 bitop3:0x40
    dd 0xcf252080, 0x6a7a0003, 0x29407d2a    ; 062a0: v_dual_cndmask_b32 v42, 0, v122, vcc_lo :: v_dual_bitop2_b32 v41, s3, v125 bitop3:0x40
    dd 0x3656fc03    ; 062ac: v_and_b32_e32 v43, s3, v126
    dd 0xbf8701a3    ; 062b0: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xd6550017, 0x04924d17    ; 062b4: v_add3_u32 v23, v23, v38, v36
    dd 0xbf0c9b07    ; 062bc: s_bitcmp0_b32 s7, 27
    dd 0xd655001b, 0x04a64f1b    ; 062c0: v_add3_u32 v27, v27, v39, v41
    dd 0x986a80c1    ; 062c8: s_cselect_b32 vcc_lo, -1, 0
    dd 0xd655001c, 0x04ae511c    ; 062cc: v_add3_u32 v28, v28, v40, v43
    dd 0xcf249080, 0x6a7c0080, 0x266a7d24    ; 062d4: v_dual_cndmask_b32 v36, 0, v124, vcc_lo :: v_dual_cndmask_b32 v38, 0, v125, vcc_lo
    dd 0xbe8300ff, 0x00ff00ff    ; 062e0: s_mov_b32 s3, 0xff00ff
    dd 0xbf8701a9    ; 062e8: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xcf252080, 0x6a7e0003, 0x28401727    ; 062ec: v_dual_cndmask_b32 v39, 0, v126, vcc_lo :: v_dual_bitop2_b32 v40, s3, v23 bitop3:0x40
    dd 0x322e2e88    ; 062f8: v_lshrrev_b32_e32 v23, 8, v23
    dd 0xd6550020, 0x04924720    ; 062fc: v_add3_u32 v32, v32, v35, v36
    dd 0xd6550021, 0x049a4b21    ; 06304: v_add3_u32 v33, v33, v37, v38
    dd 0x364636ff, 0x00ff00ff    ; 0630c: v_and_b32_e32 v35, 0xff00ff, v27
    dd 0x32363688    ; 06314: v_lshrrev_b32_e32 v27, 8, v27
    dd 0x362e2eff, 0x00ff00ff    ; 06318: v_and_b32_e32 v23, 0xff00ff, v23
    dd 0x364840ff, 0x00ff00ff    ; 06320: v_and_b32_e32 v36, 0xff00ff, v32
    dd 0xbe8300ff, 0x00ff00ff    ; 06328: s_mov_b32 s3, 0xff00ff
    dd 0xbf8704a9    ; 06330: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf552088, 0x00200003, 0x25402120    ; 06334: v_dual_lshrrev_b32 v32, 8, v32 :: v_dual_bitop2_b32 v37, s3, v33 bitop3:0x40
    dd 0xbe8300ff, 0x00ff00ff    ; 06340: s_mov_b32 s3, 0xff00ff
    dd 0xcf552088, 0x00210003, 0x2b401b1b    ; 06348: v_dual_lshrrev_b32 v27, 8, v33 :: v_dual_bitop2_b32 v43, s3, v27 bitop3:0x40
    dd 0xd6550021, 0x049e5522    ; 06354: v_add3_u32 v33, v34, v42, v39
    dd 0xbf8704b3    ; 0635c: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0x364440ff, 0x00ff00ff    ; 06360: v_and_b32_e32 v34, 0xff00ff, v32
    dd 0x364038ff, 0x00ff00ff    ; 06368: v_and_b32_e32 v32, 0xff00ff, v28
    dd 0xbe8300ff, 0x00ff00ff    ; 06370: s_mov_b32 s3, 0xff00ff
    dd 0xcf552088, 0x001c0003, 0x27401b1c    ; 06378: v_dual_lshrrev_b32 v28, 8, v28 :: v_dual_bitop2_b32 v39, s3, v27 bitop3:0x40
    dd 0x363642ff, 0x00ff00ff    ; 06384: v_and_b32_e32 v27, 0xff00ff, v33
    dd 0x32424288    ; 0638c: v_lshrrev_b32_e32 v33, 8, v33
    dd 0xd655002e, 0x04822d08    ; 06390: v_add3_u32 v46, v8, v22, v32
    dd 0xbf870004    ; 06398: s_delay_alu instid0(VALU_DEP_4)
    dd 0x361038ff, 0x00ff00ff    ; 0639c: v_and_b32_e32 v8, 0xff00ff, v28
    dd 0x9383ff08, 0x0001001c    ; 063a4: s_bfe_i32 s3, s8, 0x1001c
    dd 0xd655001b, 0x046e311d    ; 063ac: v_add3_u32 v27, v29, v24, v27
    dd 0x362c2403    ; 063b4: v_and_b32_e32 v22, s3, v18
    dd 0x36302603    ; 063b8: v_and_b32_e32 v24, s3, v19
    dd 0x363a2803    ; 063bc: v_and_b32_e32 v29, s3, v20
    dd 0xd655002d, 0x04222b0d    ; 063c0: v_add3_u32 v45, v13, v21, v8
    dd 0x361042ff, 0x00ff00ff    ; 063c8: v_and_b32_e32 v8, 0xff00ff, v33
    dd 0xbf0c9c07    ; 063d0: s_bitcmp0_b32 s7, 28
    dd 0x986a80c1    ; 063d4: s_cselect_b32 vcc_lo, -1, 0
    dd 0x9383ff08, 0x0001001d    ; 063d8: s_bfe_i32 s3, s8, 0x1001d
    dd 0x021a2480    ; 063e0: v_cndmask_b32_e32 v13, 0, v18, vcc_lo
    dd 0xcf252080, 0x6a130003, 0x12400e13    ; 063e4: v_dual_cndmask_b32 v19, 0, v19, vcc_lo :: v_dual_bitop2_b32 v18, s3, v14 bitop3:0x40
    dd 0xcf252080, 0x6a140003, 0x15400f14    ; 063f0: v_dual_cndmask_b32 v20, 0, v20, vcc_lo :: v_dual_bitop2_b32 v21, s3, v15 bitop3:0x40
    dd 0xbf8701a2    ; 063fc: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xcf412112, 0x00160003, 0x20401012    ; 06400: v_dual_add_nc_u32 v18, v18, v22 :: v_dual_bitop2_b32 v32, s3, v16 bitop3:0x40
    dd 0xd655001c, 0x04223304    ; 0640c: v_add3_u32 v28, v4, v25, v8
    dd 0x4a083115    ; 06414: v_add_nc_u32_e32 v4, v21, v24
    dd 0xbf0c9d07    ; 06418: s_bitcmp0_b32 s7, 29
    dd 0xbf870003    ; 0641c: s_delay_alu instid0(VALU_DEP_3)
    dd 0x4a103b20    ; 06420: v_add_nc_u32_e32 v8, v32, v29
    dd 0x986a80c1    ; 06424: s_cselect_b32 vcc_lo, -1, 0
    dd 0x9383ff08, 0x0001001e    ; 06428: s_bfe_i32 s3, s8, 0x1001e
    dd 0x021c1c80    ; 06430: v_cndmask_b32_e32 v14, 0, v14, vcc_lo
    dd 0xcf252080, 0x6a0f0003, 0x15400a0f    ; 06434: v_dual_cndmask_b32 v15, 0, v15, vcc_lo :: v_dual_bitop2_b32 v21, s3, v10 bitop3:0x40
    dd 0xcf252080, 0x6a100003, 0x16400b10    ; 06440: v_dual_cndmask_b32 v16, 0, v16, vcc_lo :: v_dual_bitop2_b32 v22, s3, v11 bitop3:0x40
    dd 0x36301803    ; 0644c: v_and_b32_e32 v24, s3, v12
    dd 0xbf8701a3    ; 06450: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xd6550012, 0x04b22b12    ; 06454: v_add3_u32 v18, v18, v21, v44
    dd 0xbf0c9e07    ; 0645c: s_bitcmp0_b32 s7, 30
    dd 0xd6550004, 0x04c22d04    ; 06460: v_add3_u32 v4, v4, v22, v48
    dd 0x986a80c1    ; 06468: s_cselect_b32 vcc_lo, -1, 0
    dd 0xd655002f, 0x04ea3108    ; 0646c: v_add3_u32 v47, v8, v24, v58
    dd 0xcf249080, 0x6a0a0080, 0x0a6a0b08    ; 06474: v_dual_cndmask_b32 v8, 0, v10, vcc_lo :: v_dual_cndmask_b32 v10, 0, v11, vcc_lo
    dd 0xbe8300ff, 0x00ff00ff    ; 06480: s_mov_b32 s3, 0xff00ff
    dd 0xbf8701a9    ; 06488: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xcf252080, 0x6a0c0003, 0x0c40120b    ; 0648c: v_dual_cndmask_b32 v11, 0, v12, vcc_lo :: v_dual_bitop2_b32 v12, s3, v18 bitop3:0x40
    dd 0x32242488    ; 06498: v_lshrrev_b32_e32 v18, 8, v18
    dd 0xd6550008, 0x04221b0e    ; 0649c: v_add3_u32 v8, v14, v13, v8
    dd 0xd655000a, 0x042a270f    ; 064a4: v_add3_u32 v10, v15, v19, v10
    dd 0xbf8704d4    ; 064ac: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_4) | instid1(SALU_CYCLE_1)
    dd 0xd6550026, 0x042e2910    ; 064b0: v_add3_u32 v38, v16, v20, v11
    dd 0xd655001d, 0x0432511e    ; 064b8: v_add3_u32 v29, v30, v40, v12
    dd 0x361624ff, 0x00ff00ff    ; 064c0: v_and_b32_e32 v11, 0xff00ff, v18
    dd 0x361810ff, 0x00ff00ff    ; 064c8: v_and_b32_e32 v12, 0xff00ff, v8
    dd 0xbe8300ff, 0x00ff00ff    ; 064d0: s_mov_b32 s3, 0xff00ff
    dd 0xcf552088, 0x00080003, 0x0d400a08    ; 064d8: v_dual_lshrrev_b32 v8, 8, v8 :: v_dual_bitop2_b32 v13, s3, v10 bitop3:0x40
    dd 0xbe8300ff, 0x00ff00ff    ; 064e4: s_mov_b32 s3, 0xff00ff
    dd 0xbf8701a9    ; 064ec: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xcf552088, 0x000a0003, 0x0e40040a    ; 064f0: v_dual_lshrrev_b32 v10, 8, v10 :: v_dual_bitop2_b32 v14, s3, v4 bitop3:0x40
    dd 0x32080888    ; 064fc: v_lshrrev_b32_e32 v4, 8, v4
    dd 0x361010ff, 0x00ff00ff    ; 06500: v_and_b32_e32 v8, 0xff00ff, v8
    dd 0xd6550021, 0x042e2f05    ; 06508: v_add3_u32 v33, v5, v23, v11
    dd 0xbf870004    ; 06510: s_delay_alu instid0(VALU_DEP_4)
    dd 0x360a14ff, 0x00ff00ff    ; 06514: v_and_b32_e32 v5, 0xff00ff, v10
    dd 0xd6550028, 0x04324909    ; 0651c: v_add3_u32 v40, v9, v36, v12
    dd 0x360808ff, 0x00ff00ff    ; 06524: v_and_b32_e32 v4, 0xff00ff, v4
    dd 0xd6550020, 0x043a4706    ; 0652c: v_add3_u32 v32, v6, v35, v14
    dd 0xd6550025, 0x04364b11    ; 06534: v_add3_u32 v37, v17, v37, v13
    dd 0xd6550029, 0x04224502    ; 0653c: v_add3_u32 v41, v2, v34, v8
    dd 0xd6550027, 0x04164f03    ; 06544: v_add3_u32 v39, v3, v39, v5
    dd 0xd6550023, 0x04125707    ; 0654c: v_add3_u32 v35, v7, v43, v4
    dd 0x36483aff, 0x0000ffff    ; 06554: v_and_b32_e32 v36, 0xffff, v29
    dd 0xcf208080, 0x00000080, 0x1e000022    ; 0655c: v_dual_mov_b32 v34, 0 :: v_dual_mov_b32 v30, 0
    dd 0xbf870122    ; 06568: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xca200080, 0x0302488f    ; 0656c: v_dual_mov_b32 v3, 0 :: v_dual_add_nc_u32 v2, 15, v36
    dd 0x7c9248ff, 0x00000070    ; 06574: v_cmp_lt_u32_e32 vcc_lo, 0x70, v36
    dd 0x32040484    ; 0657c: v_lshrrev_b32_e32 v2, 4, v2
    dd 0xbe84007e    ; 06580: s_mov_b32 s4, exec_lo
    dd 0xbfc50000    ; 06584: s_wait_xcnt 0x0
    dd 0x7d9848ff, 0x00000071    ; 06588: v_cmpx_gt_u32_e32 0x71, v36
    dd 0xbfa50011    ; 06590: s_cbranch_execz 17
    dd 0xca100080, 0x031e0080    ; 06594: v_dual_mov_b32 v3, 0 :: v_dual_mov_b32 v30, 0
    dd 0xbe85007e    ; 0659c: s_mov_b32 s5, exec_lo
    dd 0x7d9848b1    ; 065a0: v_cmpx_gt_u32_e32 49, v36
    dd 0xd4490003, 0x02024890    ; 065a4: v_cmp_lt_u32_e64 s3, 16, v36
    dd 0xbf870001    ; 065ac: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd5010003, 0x000d0102    ; 065b0: v_cndmask_b32_e64 v3, v2, 0, s3
    dd 0xcf248080, 0x03020080, 0x0200001e    ; 065b8: v_dual_cndmask_b32 v30, 0, v2, s3 :: v_dual_mov_b32 v2, 0
    dd 0x8c7e057e    ; 065c4: s_or_b32 exec_lo, exec_lo, s5
    dd 0xbf870001    ; 065c8: s_delay_alu instid0(VALU_DEP_1)
    dd 0xcf208102, 0x00000080, 0x02000022    ; 065cc: v_dual_mov_b32 v34, v2 :: v_dual_mov_b32 v2, 0
    dd 0x8c7e047e    ; 065d8: s_or_b32 exec_lo, exec_lo, s4
    dd 0x365442ff, 0x0000ffff    ; 065dc: v_and_b32_e32 v42, 0xffff, v33
    dd 0xbf870121    ; 065e4: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x4a08548f    ; 065e8: v_add_nc_u32_e32 v4, 15, v42
    dd 0xd4490003, 0x020254ff, 0x00000070    ; 065ec: v_cmp_lt_u32_e64 s3, 0x70, v42
    dd 0x32080884    ; 065f8: v_lshrrev_b32_e32 v4, 4, v4
    dd 0xbe85007e    ; 065fc: s_mov_b32 s5, exec_lo
    dd 0x7d9854ff, 0x00000071    ; 06600: v_cmpx_gt_u32_e32 0x71, v42
    dd 0x8d05057e    ; 06608: s_xor_b32 s5, exec_lo, s5
    dd 0xbfa50016    ; 0660c: s_cbranch_execz 22
    dd 0xbe86007e    ; 06610: s_mov_b32 s6, exec_lo
    dd 0x7d9854b1    ; 06614: v_cmpx_gt_u32_e32 49, v42
    dd 0x8d06067e    ; 06618: s_xor_b32 s6, exec_lo, s6
    dd 0xbfa5000d    ; 0661c: s_cbranch_execz 13
    dd 0xd44c0004, 0x02025491    ; 06620: v_cmp_gt_u32_e64 s4, 17, v42
    dd 0xbe872004    ; 06628: s_and_saveexec_b32 s7, s4
    dd 0xbf870009    ; 0662c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8d04077e    ; 06630: s_xor_b32 s4, exec_lo, s7
    dd 0x4a200903    ; 06634: v_add_nc_u32_e32 v16, v3, v4
    dd 0xbe842204    ; 06638: s_or_saveexec_b32 s4, s4
    dd 0x7e1e0303    ; 0663c: v_mov_b32_e32 v15, v3
    dd 0x8d7e047e    ; 06640: s_xor_b32 exec_lo, exec_lo, s4
    dd 0xca10011e, 0x0f100103    ; 06644: v_dual_mov_b32 v15, v30 :: v_dual_mov_b32 v16, v3
    dd 0x4a3c091e    ; 0664c: v_add_nc_u32_e32 v30, v30, v4
    dd 0x8c7e047e    ; 06650: s_or_b32 exec_lo, exec_lo, s4
    dd 0xbe843006    ; 06654: s_and_not1_saveexec_b32 s4, s6
    dd 0xca100122, 0x0f100103    ; 06658: v_dual_mov_b32 v15, v34 :: v_dual_mov_b32 v16, v3
    dd 0x4a440922    ; 06660: v_add_nc_u32_e32 v34, v34, v4
    dd 0x8c7e047e    ; 06664: s_or_b32 exec_lo, exec_lo, s4
    dd 0xbe842205    ; 06668: s_or_saveexec_b32 s4, s5
    dd 0x7e560302    ; 0666c: v_mov_b32_e32 v43, v2
    dd 0x8d7e047e    ; 06670: s_xor_b32 exec_lo, exec_lo, s4
    dd 0xca200103, 0x102a0902    ; 06674: v_dual_mov_b32 v16, v3 :: v_dual_add_nc_u32 v43, v2, v4
    dd 0x7e1e0302    ; 0667c: v_mov_b32_e32 v15, v2
    dd 0x8c7e047e    ; 06680: s_or_b32 exec_lo, exec_lo, s4
    dd 0xca2a0080, 0x0e103a90    ; 06684: v_dual_mov_b32 v14, 0 :: v_dual_lshrrev_b32 v17, 16, v29
    dd 0xd4490004, 0x02023aff, 0x0070ffff    ; 0668c: v_cmp_lt_u32_e64 s4, 0x70ffff, v29
    dd 0xbf870092    ; 06698: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a22228f    ; 0669c: v_add_nc_u32_e32 v17, 15, v17
    dd 0x32602284    ; 066a0: v_lshrrev_b32_e32 v48, 4, v17
    dd 0xbe86007e    ; 066a4: s_mov_b32 s6, exec_lo
    dd 0x7d983aff, 0x00710000    ; 066a8: v_cmpx_gt_u32_e32 0x710000, v29
    dd 0x8d06067e    ; 066b0: s_xor_b32 s6, exec_lo, s6
    dd 0xbfa5002d    ; 066b4: s_cbranch_execz 45
    dd 0xbe87007e    ; 066b8: s_mov_b32 s7, exec_lo
    dd 0x7d983aff, 0x00310000    ; 066bc: v_cmpx_gt_u32_e32 0x310000, v29
    dd 0x8d07077e    ; 066c4: s_xor_b32 s7, exec_lo, s7
    dd 0xbfa5001b    ; 066c8: s_cbranch_execz 27
    dd 0xd44c0005, 0x02023aff, 0x00110000    ; 066cc: v_cmp_gt_u32_e64 s5, 0x110000, v29
    dd 0xbe882005    ; 066d8: s_and_saveexec_b32 s8, s5
    dd 0xbf870009    ; 066dc: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8d05087e    ; 066e0: s_xor_b32 s5, exec_lo, s8
    dd 0xbfa50007    ; 066e4: s_cbranch_execz 7
    dd 0x4a586110    ; 066e8: v_add_nc_u32_e32 v44, v16, v48
    dd 0x7e043b0e    ; 066ec: v_mov_b64_e32 v[2:3], v[14:15]
    dd 0x7e083b10    ; 066f0: v_mov_b64_e32 v[4:5], v[16:17]
    dd 0x7e0c3b12    ; 066f4: v_mov_b64_e32 v[6:7], v[18:19]
    dd 0x7e103b14    ; 066f8: v_mov_b64_e32 v[8:9], v[20:21]
    dd 0x7e143b16    ; 066fc: v_mov_b64_e32 v[10:11], v[22:23]
    dd 0x7e183b18    ; 06700: v_mov_b64_e32 v[12:13], v[24:25]
    dd 0xbe853005    ; 06704: s_and_not1_saveexec_b32 s5, s5
    dd 0xbfa5000a    ; 06708: s_cbranch_execz 10
    dd 0x7e043b0e    ; 0670c: v_mov_b64_e32 v[2:3], v[14:15]
    dd 0x7e083b10    ; 06710: v_mov_b64_e32 v[4:5], v[16:17]
    dd 0x7e0c3b12    ; 06714: v_mov_b64_e32 v[6:7], v[18:19]
    dd 0x7e103b14    ; 06718: v_mov_b64_e32 v[8:9], v[20:21]
    dd 0x7e143b16    ; 0671c: v_mov_b64_e32 v[10:11], v[22:23]
    dd 0x7e183b18    ; 06720: v_mov_b64_e32 v[12:13], v[24:25]
    dd 0xcf208110, 0x0000011e, 0x0400002c    ; 06724: v_dual_mov_b32 v44, v16 :: v_dual_mov_b32 v4, v30
    dd 0x4a3c611e    ; 06730: v_add_nc_u32_e32 v30, v30, v48
    dd 0x8c7e057e    ; 06734: s_or_b32 exec_lo, exec_lo, s5
    dd 0xbe853007    ; 06738: s_and_not1_saveexec_b32 s5, s7
    dd 0xbfa5000a    ; 0673c: s_cbranch_execz 10
    dd 0x7e043b0e    ; 06740: v_mov_b64_e32 v[2:3], v[14:15]
    dd 0x7e083b10    ; 06744: v_mov_b64_e32 v[4:5], v[16:17]
    dd 0x7e0c3b12    ; 06748: v_mov_b64_e32 v[6:7], v[18:19]
    dd 0x7e103b14    ; 0674c: v_mov_b64_e32 v[8:9], v[20:21]
    dd 0x7e143b16    ; 06750: v_mov_b64_e32 v[10:11], v[22:23]
    dd 0x7e183b18    ; 06754: v_mov_b64_e32 v[12:13], v[24:25]
    dd 0xcf208110, 0x00000122, 0x0400002c    ; 06758: v_dual_mov_b32 v44, v16 :: v_dual_mov_b32 v4, v34
    dd 0x4a446122    ; 06764: v_add_nc_u32_e32 v34, v34, v48
    dd 0x8c7e057e    ; 06768: s_or_b32 exec_lo, exec_lo, s5
    dd 0xbe853006    ; 0676c: s_and_not1_saveexec_b32 s5, s6
    dd 0xbfa5000a    ; 06770: s_cbranch_execz 10
    dd 0x7e043b0e    ; 06774: v_mov_b64_e32 v[2:3], v[14:15]
    dd 0x7e083b10    ; 06778: v_mov_b64_e32 v[4:5], v[16:17]
    dd 0x7e0c3b12    ; 0677c: v_mov_b64_e32 v[6:7], v[18:19]
    dd 0x7e103b14    ; 06780: v_mov_b64_e32 v[8:9], v[20:21]
    dd 0x7e143b16    ; 06784: v_mov_b64_e32 v[10:11], v[22:23]
    dd 0x7e183b18    ; 06788: v_mov_b64_e32 v[12:13], v[24:25]
    dd 0xcf208110, 0x0000012b, 0x0400002c    ; 0678c: v_dual_mov_b32 v44, v16 :: v_dual_mov_b32 v4, v43
    dd 0x4a56612b    ; 06798: v_add_nc_u32_e32 v43, v43, v48
    dd 0x8c7e057e    ; 0679c: s_or_b32 exec_lo, exec_lo, s5
    dd 0x321c4290    ; 067a0: v_lshrrev_b32_e32 v14, 16, v33
    dd 0xd4490005, 0x020242ff, 0x0070ffff    ; 067a4: v_cmp_lt_u32_e64 s5, 0x70ffff, v33
    dd 0xbf870092    ; 067b0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a1c1c8f    ; 067b4: v_add_nc_u32_e32 v14, 15, v14
    dd 0x321c1c84    ; 067b8: v_lshrrev_b32_e32 v14, 4, v14
    dd 0xbe87007e    ; 067bc: s_mov_b32 s7, exec_lo
    dd 0x7d9842ff, 0x00710000    ; 067c0: v_cmpx_gt_u32_e32 0x710000, v33
    dd 0x8d07077e    ; 067c8: s_xor_b32 s7, exec_lo, s7
    dd 0xbfa50015    ; 067cc: s_cbranch_execz 21
    dd 0xbe88007e    ; 067d0: s_mov_b32 s8, exec_lo
    dd 0x7d9842ff, 0x00310000    ; 067d4: v_cmpx_gt_u32_e32 0x310000, v33
    dd 0x8d08087e    ; 067dc: s_xor_b32 s8, exec_lo, s8
    dd 0xbfa5000c    ; 067e0: s_cbranch_execz 12
    dd 0xd44c0006, 0x020242ff, 0x00110000    ; 067e4: v_cmp_gt_u32_e64 s6, 0x110000, v33
    dd 0xbe892006    ; 067f0: s_and_saveexec_b32 s9, s6
    dd 0xbf870009    ; 067f4: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8d06097e    ; 067f8: s_xor_b32 s6, exec_lo, s9
    dd 0xca20012c, 0x052c1d2c    ; 067fc: v_dual_mov_b32 v5, v44 :: v_dual_add_nc_u32 v44, v44, v14
    dd 0xbe863006    ; 06804: s_and_not1_saveexec_b32 s6, s6
    dd 0xca20011e, 0x051e1d1e    ; 06808: v_dual_mov_b32 v5, v30 :: v_dual_add_nc_u32 v30, v30, v14
    dd 0x8c7e067e    ; 06810: s_or_b32 exec_lo, exec_lo, s6
    dd 0xbe863008    ; 06814: s_and_not1_saveexec_b32 s6, s8
    dd 0xca200122, 0x05221d22    ; 06818: v_dual_mov_b32 v5, v34 :: v_dual_add_nc_u32 v34, v34, v14
    dd 0x8c7e067e    ; 06820: s_or_b32 exec_lo, exec_lo, s6
    dd 0xbe863007    ; 06824: s_and_not1_saveexec_b32 s6, s7
    dd 0xcf21012b, 0x0000012b, 0x2b000e05    ; 06828: v_dual_mov_b32 v5, v43 :: v_dual_add_nc_u32 v43, v43, v14
    dd 0x8c7e067e    ; 06834: s_or_b32 exec_lo, exec_lo, s6
    dd 0x361c40ff, 0x0000ffff    ; 06838: v_and_b32_e32 v14, 0xffff, v32
    dd 0xbf870121    ; 06840: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x4a1e1c8f    ; 06844: v_add_nc_u32_e32 v15, 15, v14
    dd 0xd4490006, 0x02021cff, 0x00000070    ; 06848: v_cmp_lt_u32_e64 s6, 0x70, v14
    dd 0x321e1e84    ; 06854: v_lshrrev_b32_e32 v15, 4, v15
    dd 0xbe88007e    ; 06858: s_mov_b32 s8, exec_lo
    dd 0x7d981cff, 0x00000071    ; 0685c: v_cmpx_gt_u32_e32 0x71, v14
    dd 0x8d08087e    ; 06864: s_xor_b32 s8, exec_lo, s8
    dd 0xbfa50016    ; 06868: s_cbranch_execz 22
    dd 0xbe89007e    ; 0686c: s_mov_b32 s9, exec_lo
    dd 0x7d981cb1    ; 06870: v_cmpx_gt_u32_e32 49, v14
    dd 0x8d09097e    ; 06874: s_xor_b32 s9, exec_lo, s9
    dd 0xbfa5000d    ; 06878: s_cbranch_execz 13
    dd 0xd44c0007, 0x02021c91    ; 0687c: v_cmp_gt_u32_e64 s7, 17, v14
    dd 0xbe8a2007    ; 06884: s_and_saveexec_b32 s10, s7
    dd 0xbf870009    ; 06888: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8d070a7e    ; 0688c: s_xor_b32 s7, exec_lo, s10
    dd 0xcf21012c, 0x0000012c, 0x2c000f06    ; 06890: v_dual_mov_b32 v6, v44 :: v_dual_add_nc_u32 v44, v44, v15
    dd 0xbe873007    ; 0689c: s_and_not1_saveexec_b32 s7, s7
    dd 0xcf21011e, 0x0000011e, 0x1e000f06    ; 068a0: v_dual_mov_b32 v6, v30 :: v_dual_add_nc_u32 v30, v30, v15
    dd 0x8c7e077e    ; 068ac: s_or_b32 exec_lo, exec_lo, s7
    dd 0xbe873009    ; 068b0: s_and_not1_saveexec_b32 s7, s9
    dd 0xcf210122, 0x00000122, 0x22000f06    ; 068b4: v_dual_mov_b32 v6, v34 :: v_dual_add_nc_u32 v34, v34, v15
    dd 0x8c7e077e    ; 068c0: s_or_b32 exec_lo, exec_lo, s7
    dd 0xbe873008    ; 068c4: s_and_not1_saveexec_b32 s7, s8
    dd 0xca20012b, 0x062a1f2b    ; 068c8: v_dual_mov_b32 v6, v43 :: v_dual_add_nc_u32 v43, v43, v15
    dd 0x8c7e077e    ; 068d0: s_or_b32 exec_lo, exec_lo, s7
    dd 0x361e46ff, 0x0000ffff    ; 068d4: v_and_b32_e32 v15, 0xffff, v35
    dd 0xbf870121    ; 068dc: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x4a201e8f    ; 068e0: v_add_nc_u32_e32 v16, 15, v15
    dd 0xd4490007, 0x02021eff, 0x00000070    ; 068e4: v_cmp_lt_u32_e64 s7, 0x70, v15
    dd 0x32202084    ; 068f0: v_lshrrev_b32_e32 v16, 4, v16
    dd 0xbe89007e    ; 068f4: s_mov_b32 s9, exec_lo
    dd 0x7d981eff, 0x00000071    ; 068f8: v_cmpx_gt_u32_e32 0x71, v15
    dd 0x8d09097e    ; 06900: s_xor_b32 s9, exec_lo, s9
    dd 0xbfa50013    ; 06904: s_cbranch_execz 19
    dd 0xbe8a007e    ; 06908: s_mov_b32 s10, exec_lo
    dd 0x7d981eb1    ; 0690c: v_cmpx_gt_u32_e32 49, v15
    dd 0x8d0a0a7e    ; 06910: s_xor_b32 s10, exec_lo, s10
    dd 0xbfa5000b    ; 06914: s_cbranch_execz 11
    dd 0xd44c0008, 0x02021e91    ; 06918: v_cmp_gt_u32_e64 s8, 17, v15
    dd 0xbe8b2008    ; 06920: s_and_saveexec_b32 s11, s8
    dd 0xbf870009    ; 06924: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8d080b7e    ; 06928: s_xor_b32 s8, exec_lo, s11
    dd 0xca20012c, 0x072c212c    ; 0692c: v_dual_mov_b32 v7, v44 :: v_dual_add_nc_u32 v44, v44, v16
    dd 0xbe883008    ; 06934: s_and_not1_saveexec_b32 s8, s8
    dd 0xca20011e, 0x071e211e    ; 06938: v_dual_mov_b32 v7, v30 :: v_dual_add_nc_u32 v30, v30, v16
    dd 0x8c7e087e    ; 06940: s_or_b32 exec_lo, exec_lo, s8
    dd 0xbe88300a    ; 06944: s_and_not1_saveexec_b32 s8, s10
    dd 0xca200122, 0x07222122    ; 06948: v_dual_mov_b32 v7, v34 :: v_dual_add_nc_u32 v34, v34, v16
    dd 0x8c7e087e    ; 06950: s_or_b32 exec_lo, exec_lo, s8
    dd 0xbe883009    ; 06954: s_and_not1_saveexec_b32 s8, s9
    dd 0xcf21012b, 0x0000012b, 0x2b001007    ; 06958: v_dual_mov_b32 v7, v43 :: v_dual_add_nc_u32 v43, v43, v16
    dd 0x8c7e087e    ; 06964: s_or_b32 exec_lo, exec_lo, s8
    dd 0x32204090    ; 06968: v_lshrrev_b32_e32 v16, 16, v32
    dd 0xd4490008, 0x020240ff, 0x0070ffff    ; 0696c: v_cmp_lt_u32_e64 s8, 0x70ffff, v32
    dd 0xbf870092    ; 06978: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a20208f    ; 0697c: v_add_nc_u32_e32 v16, 15, v16
    dd 0x32202084    ; 06980: v_lshrrev_b32_e32 v16, 4, v16
    dd 0xbe8a007e    ; 06984: s_mov_b32 s10, exec_lo
    dd 0x7d9840ff, 0x00710000    ; 06988: v_cmpx_gt_u32_e32 0x710000, v32
    dd 0x8d0a0a7e    ; 06990: s_xor_b32 s10, exec_lo, s10
    dd 0xbfa50018    ; 06994: s_cbranch_execz 24
    dd 0xbe8b007e    ; 06998: s_mov_b32 s11, exec_lo
    dd 0x7d9840ff, 0x00310000    ; 0699c: v_cmpx_gt_u32_e32 0x310000, v32
    dd 0x8d0b0b7e    ; 069a4: s_xor_b32 s11, exec_lo, s11
    dd 0xbfa5000e    ; 069a8: s_cbranch_execz 14
    dd 0xd44c0009, 0x020240ff, 0x00110000    ; 069ac: v_cmp_gt_u32_e64 s9, 0x110000, v32
    dd 0xbe8c2009    ; 069b8: s_and_saveexec_b32 s12, s9
    dd 0xbf870009    ; 069bc: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8d090c7e    ; 069c0: s_xor_b32 s9, exec_lo, s12
    dd 0xcf21012c, 0x0000012c, 0x2c001008    ; 069c4: v_dual_mov_b32 v8, v44 :: v_dual_add_nc_u32 v44, v44, v16
    dd 0xbe893009    ; 069d0: s_and_not1_saveexec_b32 s9, s9
    dd 0xcf21011e, 0x0000011e, 0x1e001008    ; 069d4: v_dual_mov_b32 v8, v30 :: v_dual_add_nc_u32 v30, v30, v16
    dd 0x8c7e097e    ; 069e0: s_or_b32 exec_lo, exec_lo, s9
    dd 0xbe89300b    ; 069e4: s_and_not1_saveexec_b32 s9, s11
    dd 0xcf210122, 0x00000122, 0x22001008    ; 069e8: v_dual_mov_b32 v8, v34 :: v_dual_add_nc_u32 v34, v34, v16
    dd 0x8c7e097e    ; 069f4: s_or_b32 exec_lo, exec_lo, s9
    dd 0xbe89300a    ; 069f8: s_and_not1_saveexec_b32 s9, s10
    dd 0xca20012b, 0x082a212b    ; 069fc: v_dual_mov_b32 v8, v43 :: v_dual_add_nc_u32 v43, v43, v16
    dd 0x8c7e097e    ; 06a04: s_or_b32 exec_lo, exec_lo, s9
    dd 0x32204690    ; 06a08: v_lshrrev_b32_e32 v16, 16, v35
    dd 0xd4490009, 0x020246ff, 0x0070ffff    ; 06a0c: v_cmp_lt_u32_e64 s9, 0x70ffff, v35
    dd 0xbf870092    ; 06a18: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a20208f    ; 06a1c: v_add_nc_u32_e32 v16, 15, v16
    dd 0x32202084    ; 06a20: v_lshrrev_b32_e32 v16, 4, v16
    dd 0xbe8b007e    ; 06a24: s_mov_b32 s11, exec_lo
    dd 0x7d9846ff, 0x00710000    ; 06a28: v_cmpx_gt_u32_e32 0x710000, v35
    dd 0x8d0b0b7e    ; 06a30: s_xor_b32 s11, exec_lo, s11
    dd 0xbfa50015    ; 06a34: s_cbranch_execz 21
    dd 0xbe8c007e    ; 06a38: s_mov_b32 s12, exec_lo
    dd 0x7d9846ff, 0x00310000    ; 06a3c: v_cmpx_gt_u32_e32 0x310000, v35
    dd 0x8d0c0c7e    ; 06a44: s_xor_b32 s12, exec_lo, s12
    dd 0xbfa5000c    ; 06a48: s_cbranch_execz 12
    dd 0xd44c000a, 0x020246ff, 0x00110000    ; 06a4c: v_cmp_gt_u32_e64 s10, 0x110000, v35
    dd 0xbe8d200a    ; 06a58: s_and_saveexec_b32 s13, s10
    dd 0xbf870009    ; 06a5c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8d0a0d7e    ; 06a60: s_xor_b32 s10, exec_lo, s13
    dd 0xca20012c, 0x092c212c    ; 06a64: v_dual_mov_b32 v9, v44 :: v_dual_add_nc_u32 v44, v44, v16
    dd 0xbe8a300a    ; 06a6c: s_and_not1_saveexec_b32 s10, s10
    dd 0xca20011e, 0x091e211e    ; 06a70: v_dual_mov_b32 v9, v30 :: v_dual_add_nc_u32 v30, v30, v16
    dd 0x8c7e0a7e    ; 06a78: s_or_b32 exec_lo, exec_lo, s10
    dd 0xbe8a300c    ; 06a7c: s_and_not1_saveexec_b32 s10, s12
    dd 0xca200122, 0x09222122    ; 06a80: v_dual_mov_b32 v9, v34 :: v_dual_add_nc_u32 v34, v34, v16
    dd 0x8c7e0a7e    ; 06a88: s_or_b32 exec_lo, exec_lo, s10
    dd 0xbe8a300b    ; 06a8c: s_and_not1_saveexec_b32 s10, s11
    dd 0xcf21012b, 0x0000012b, 0x2b001009    ; 06a90: v_dual_mov_b32 v9, v43 :: v_dual_add_nc_u32 v43, v43, v16
    dd 0x8c7e0a7e    ; 06a9c: s_or_b32 exec_lo, exec_lo, s10
    dd 0x36205eff, 0x00ff00ff    ; 06aa0: v_and_b32_e32 v16, 0xff00ff, v47
    dd 0xbf870091    ; 06aa8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a20212e    ; 06aac: v_add_nc_u32_e32 v16, v46, v16
    dd 0x362220ff, 0x0000ffff    ; 06ab0: v_and_b32_e32 v17, 0xffff, v16
    dd 0xbf870121    ; 06ab8: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x4a24228f    ; 06abc: v_add_nc_u32_e32 v18, 15, v17
    dd 0xd449000a, 0x020222ff, 0x00000070    ; 06ac0: v_cmp_lt_u32_e64 s10, 0x70, v17
    dd 0x32242484    ; 06acc: v_lshrrev_b32_e32 v18, 4, v18
    dd 0xbe8c007e    ; 06ad0: s_mov_b32 s12, exec_lo
    dd 0x7d9822ff, 0x00000071    ; 06ad4: v_cmpx_gt_u32_e32 0x71, v17
    dd 0x8d0c0c7e    ; 06adc: s_xor_b32 s12, exec_lo, s12
    dd 0xbfa50016    ; 06ae0: s_cbranch_execz 22
    dd 0xbe8d007e    ; 06ae4: s_mov_b32 s13, exec_lo
    dd 0x7d9822b1    ; 06ae8: v_cmpx_gt_u32_e32 49, v17
    dd 0x8d0d0d7e    ; 06aec: s_xor_b32 s13, exec_lo, s13
    dd 0xbfa5000d    ; 06af0: s_cbranch_execz 13
    dd 0xd44c000b, 0x02022291    ; 06af4: v_cmp_gt_u32_e64 s11, 17, v17
    dd 0xbe8e200b    ; 06afc: s_and_saveexec_b32 s14, s11
    dd 0xbf870009    ; 06b00: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8d0b0e7e    ; 06b04: s_xor_b32 s11, exec_lo, s14
    dd 0xcf21012c, 0x0000012c, 0x2c00120a    ; 06b08: v_dual_mov_b32 v10, v44 :: v_dual_add_nc_u32 v44, v44, v18
    dd 0xbe8b300b    ; 06b14: s_and_not1_saveexec_b32 s11, s11
    dd 0xcf21011e, 0x0000011e, 0x1e00120a    ; 06b18: v_dual_mov_b32 v10, v30 :: v_dual_add_nc_u32 v30, v30, v18
    dd 0x8c7e0b7e    ; 06b24: s_or_b32 exec_lo, exec_lo, s11
    dd 0xbe8b300d    ; 06b28: s_and_not1_saveexec_b32 s11, s13
    dd 0xcf210122, 0x00000122, 0x2200120a    ; 06b2c: v_dual_mov_b32 v10, v34 :: v_dual_add_nc_u32 v34, v34, v18
    dd 0x8c7e0b7e    ; 06b38: s_or_b32 exec_lo, exec_lo, s11
    dd 0xbe8b300c    ; 06b3c: s_and_not1_saveexec_b32 s11, s12
    dd 0xca20012b, 0x0a2a252b    ; 06b40: v_dual_mov_b32 v10, v43 :: v_dual_add_nc_u32 v43, v43, v18
    dd 0x8c7e0b7e    ; 06b48: s_or_b32 exec_lo, exec_lo, s11
    dd 0x32245e88    ; 06b4c: v_lshrrev_b32_e32 v18, 8, v47
    dd 0xbf870091    ; 06b50: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x362424ff, 0x00ff00ff    ; 06b54: v_and_b32_e32 v18, 0xff00ff, v18
    dd 0x4a24252d    ; 06b5c: v_add_nc_u32_e32 v18, v45, v18
    dd 0xbf870091    ; 06b60: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x362624ff, 0x0000ffff    ; 06b64: v_and_b32_e32 v19, 0xffff, v18
    dd 0x4a28268f    ; 06b6c: v_add_nc_u32_e32 v20, 15, v19
    dd 0xd449000b, 0x020226ff, 0x00000070    ; 06b70: v_cmp_lt_u32_e64 s11, 0x70, v19
    dd 0xbf870002    ; 06b7c: s_delay_alu instid0(VALU_DEP_2)
    dd 0x32282884    ; 06b80: v_lshrrev_b32_e32 v20, 4, v20
    dd 0xbe8d007e    ; 06b84: s_mov_b32 s13, exec_lo
    dd 0x7d9826ff, 0x00000071    ; 06b88: v_cmpx_gt_u32_e32 0x71, v19
    dd 0x8d0d0d7e    ; 06b90: s_xor_b32 s13, exec_lo, s13
    dd 0xbfa50013    ; 06b94: s_cbranch_execz 19
    dd 0xbe8e007e    ; 06b98: s_mov_b32 s14, exec_lo
    dd 0x7d9826b1    ; 06b9c: v_cmpx_gt_u32_e32 49, v19
    dd 0x8d0e0e7e    ; 06ba0: s_xor_b32 s14, exec_lo, s14
    dd 0xbfa5000b    ; 06ba4: s_cbranch_execz 11
    dd 0xd44c000c, 0x02022691    ; 06ba8: v_cmp_gt_u32_e64 s12, 17, v19
    dd 0xbe8f200c    ; 06bb0: s_and_saveexec_b32 s15, s12
    dd 0xbf870009    ; 06bb4: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8d0c0f7e    ; 06bb8: s_xor_b32 s12, exec_lo, s15
    dd 0xca20012c, 0x0b2c292c    ; 06bbc: v_dual_mov_b32 v11, v44 :: v_dual_add_nc_u32 v44, v44, v20
    dd 0xbe8c300c    ; 06bc4: s_and_not1_saveexec_b32 s12, s12
    dd 0xca20011e, 0x0b1e291e    ; 06bc8: v_dual_mov_b32 v11, v30 :: v_dual_add_nc_u32 v30, v30, v20
    dd 0x8c7e0c7e    ; 06bd0: s_or_b32 exec_lo, exec_lo, s12
    dd 0xbe8c300e    ; 06bd4: s_and_not1_saveexec_b32 s12, s14
    dd 0xca200122, 0x0b222922    ; 06bd8: v_dual_mov_b32 v11, v34 :: v_dual_add_nc_u32 v34, v34, v20
    dd 0x8c7e0c7e    ; 06be0: s_or_b32 exec_lo, exec_lo, s12
    dd 0xbe8c300d    ; 06be4: s_and_not1_saveexec_b32 s12, s13
    dd 0xcf21012b, 0x0000012b, 0x2b00140b    ; 06be8: v_dual_mov_b32 v11, v43 :: v_dual_add_nc_u32 v43, v43, v20
    dd 0x8c7e0c7e    ; 06bf4: s_or_b32 exec_lo, exec_lo, s12
    dd 0x32282090    ; 06bf8: v_lshrrev_b32_e32 v20, 16, v16
    dd 0xd449000c, 0x020220ff, 0x0070ffff    ; 06bfc: v_cmp_lt_u32_e64 s12, 0x70ffff, v16
    dd 0xbf870092    ; 06c08: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a28288f    ; 06c0c: v_add_nc_u32_e32 v20, 15, v20
    dd 0x32282884    ; 06c10: v_lshrrev_b32_e32 v20, 4, v20
    dd 0xbe8e007e    ; 06c14: s_mov_b32 s14, exec_lo
    dd 0x7d9820ff, 0x00710000    ; 06c18: v_cmpx_gt_u32_e32 0x710000, v16
    dd 0x8d0e0e7e    ; 06c20: s_xor_b32 s14, exec_lo, s14
    dd 0xbfa50018    ; 06c24: s_cbranch_execz 24
    dd 0xbe8f007e    ; 06c28: s_mov_b32 s15, exec_lo
    dd 0x7d9820ff, 0x00310000    ; 06c2c: v_cmpx_gt_u32_e32 0x310000, v16
    dd 0x8d0f0f7e    ; 06c34: s_xor_b32 s15, exec_lo, s15
    dd 0xbfa5000e    ; 06c38: s_cbranch_execz 14
    dd 0xd44c000d, 0x020220ff, 0x00110000    ; 06c3c: v_cmp_gt_u32_e64 s13, 0x110000, v16
    dd 0xbe90200d    ; 06c48: s_and_saveexec_b32 s16, s13
    dd 0xbf870009    ; 06c4c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8d0d107e    ; 06c50: s_xor_b32 s13, exec_lo, s16
    dd 0xcf21012c, 0x0000012c, 0x2c00140c    ; 06c54: v_dual_mov_b32 v12, v44 :: v_dual_add_nc_u32 v44, v44, v20
    dd 0xbe8d300d    ; 06c60: s_and_not1_saveexec_b32 s13, s13
    dd 0xcf21011e, 0x0000011e, 0x1e00140c    ; 06c64: v_dual_mov_b32 v12, v30 :: v_dual_add_nc_u32 v30, v30, v20
    dd 0x8c7e0d7e    ; 06c70: s_or_b32 exec_lo, exec_lo, s13
    dd 0xbe8d300f    ; 06c74: s_and_not1_saveexec_b32 s13, s15
    dd 0xcf210122, 0x00000122, 0x2200140c    ; 06c78: v_dual_mov_b32 v12, v34 :: v_dual_add_nc_u32 v34, v34, v20
    dd 0x8c7e0d7e    ; 06c84: s_or_b32 exec_lo, exec_lo, s13
    dd 0xbe8d300e    ; 06c88: s_and_not1_saveexec_b32 s13, s14
    dd 0xca20012b, 0x0c2a292b    ; 06c8c: v_dual_mov_b32 v12, v43 :: v_dual_add_nc_u32 v43, v43, v20
    dd 0x8c7e0d7e    ; 06c94: s_or_b32 exec_lo, exec_lo, s13
    dd 0x32282490    ; 06c98: v_lshrrev_b32_e32 v20, 16, v18
    dd 0xd449000d, 0x020224ff, 0x0070ffff    ; 06c9c: v_cmp_lt_u32_e64 s13, 0x70ffff, v18
    dd 0xbf870092    ; 06ca8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a28288f    ; 06cac: v_add_nc_u32_e32 v20, 15, v20
    dd 0x32282884    ; 06cb0: v_lshrrev_b32_e32 v20, 4, v20
    dd 0xbe8f007e    ; 06cb4: s_mov_b32 s15, exec_lo
    dd 0x7d9824ff, 0x00710000    ; 06cb8: v_cmpx_gt_u32_e32 0x710000, v18
    dd 0x8d0f0f7e    ; 06cc0: s_xor_b32 s15, exec_lo, s15
    dd 0xbfa50015    ; 06cc4: s_cbranch_execz 21
    dd 0xbe90007e    ; 06cc8: s_mov_b32 s16, exec_lo
    dd 0x7d9824ff, 0x00310000    ; 06ccc: v_cmpx_gt_u32_e32 0x310000, v18
    dd 0x8d10107e    ; 06cd4: s_xor_b32 s16, exec_lo, s16
    dd 0xbfa5000c    ; 06cd8: s_cbranch_execz 12
    dd 0xd44c000e, 0x020224ff, 0x00110000    ; 06cdc: v_cmp_gt_u32_e64 s14, 0x110000, v18
    dd 0xbe91200e    ; 06ce8: s_and_saveexec_b32 s17, s14
    dd 0xbf870009    ; 06cec: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8d0e117e    ; 06cf0: s_xor_b32 s14, exec_lo, s17
    dd 0xca20012c, 0x0d2c292c    ; 06cf4: v_dual_mov_b32 v13, v44 :: v_dual_add_nc_u32 v44, v44, v20
    dd 0xbe8e300e    ; 06cfc: s_and_not1_saveexec_b32 s14, s14
    dd 0xca20011e, 0x0d1e291e    ; 06d00: v_dual_mov_b32 v13, v30 :: v_dual_add_nc_u32 v30, v30, v20
    dd 0x8c7e0e7e    ; 06d08: s_or_b32 exec_lo, exec_lo, s14
    dd 0xbe8e3010    ; 06d0c: s_and_not1_saveexec_b32 s14, s16
    dd 0xca200122, 0x0d222922    ; 06d10: v_dual_mov_b32 v13, v34 :: v_dual_add_nc_u32 v34, v34, v20
    dd 0x8c7e0e7e    ; 06d18: s_or_b32 exec_lo, exec_lo, s14
    dd 0xbe8e300f    ; 06d1c: s_and_not1_saveexec_b32 s14, s15
    dd 0xcf21012b, 0x0000012b, 0x2b00140d    ; 06d20: v_dual_mov_b32 v13, v43 :: v_dual_add_nc_u32 v43, v43, v20
    dd 0x8c7e0e7e    ; 06d2c: s_or_b32 exec_lo, exec_lo, s14
    dd 0xbf870001    ; 06d30: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4a2856fa, 0xff09112b    ; 06d34: v_add_nc_u32_dpp v20, v43, v43 row_shr:1 row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0x4a2a44fa, 0xff091122    ; 06d3c: v_add_nc_u32_dpp v21, v34, v34 row_shr:1 row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0x4a2c3cfa, 0xff09111e    ; 06d44: v_add_nc_u32_dpp v22, v30, v30 row_shr:1 row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0x4a2e58fa, 0xff09112c    ; 06d4c: v_add_nc_u32_dpp v23, v44, v44 row_shr:1 row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0x36304cff, 0x00ff00ff    ; 06d54: v_and_b32_e32 v24, 0xff00ff, v38
    dd 0x4a2828fa, 0xff091214    ; 06d5c: v_add_nc_u32_dpp v20, v20, v20 row_shr:2 row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0x4a2a2afa, 0xff091215    ; 06d64: v_add_nc_u32_dpp v21, v21, v21 row_shr:2 row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0x4a2c2cfa, 0xff091216    ; 06d6c: v_add_nc_u32_dpp v22, v22, v22 row_shr:2 row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0x4a2e2efa, 0xff091217    ; 06d74: v_add_nc_u32_dpp v23, v23, v23 row_shr:2 row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0x32324c88    ; 06d7c: v_lshrrev_b32_e32 v25, 8, v38
    dd 0x4a4c28fa, 0xff091414    ; 06d80: v_add_nc_u32_dpp v38, v20, v20 row_shr:4 row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0x4a2a2afa, 0xff091415    ; 06d88: v_add_nc_u32_dpp v21, v21, v21 row_shr:4 row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0x4a2c2cfa, 0xff091416    ; 06d90: v_add_nc_u32_dpp v22, v22, v22 row_shr:4 row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0x4a2e2efa, 0xff091417    ; 06d98: v_add_nc_u32_dpp v23, v23, v23 row_shr:4 row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0x7e280280    ; 06da0: v_mov_b32_e32 v20, 0
    dd 0x4a5a4cfa, 0xff091826    ; 06da4: v_add_nc_u32_dpp v45, v38, v38 row_shr:8 row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0x4a2a2afa, 0xff091815    ; 06dac: v_add_nc_u32_dpp v21, v21, v21 row_shr:8 row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0x4a5e2cfa, 0xff091816    ; 06db4: v_add_nc_u32_dpp v47, v22, v22 row_shr:8 row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0x4a2e2efa, 0xff091817    ; 06dbc: v_add_nc_u32_dpp v23, v23, v23 row_shr:8 row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0xd449000e, 0x0202008f    ; 06dc4: v_cmp_lt_u32_e64 s14, 15, v0
    dd 0xd6460030, 0x03fd0700, 0x00013a10    ; 06dcc: v_lshl_add_u32 v48, v0, 3, 0x13a10
    dd 0xd449000f, 0x020248b0    ; 06dd8: v_cmp_lt_u32_e64 s15, 48, v36
    dd 0xd4490010, 0x02024890    ; 06de0: v_cmp_lt_u32_e64 s16, 16, v36
    dd 0x362c50ff, 0x0000ffff    ; 06de8: v_and_b32_e32 v22, 0xffff, v40
    dd 0xd4490011, 0x020254b0    ; 06df0: v_cmp_lt_u32_e64 s17, 48, v42
    dd 0xd4490012, 0x02025490    ; 06df8: v_cmp_lt_u32_e64 s18, 16, v42
    dd 0x364c52ff, 0x0000ffff    ; 06e00: v_and_b32_e32 v38, 0xffff, v41
    dd 0xd4490013, 0x02023aff, 0x0030ffff    ; 06e08: v_cmp_lt_u32_e64 s19, 0x30ffff, v29
    dd 0xd4490014, 0x02023aff, 0x0010ffff    ; 06e14: v_cmp_lt_u32_e64 s20, 0x10ffff, v29
    dd 0x32505090    ; 06e20: v_lshrrev_b32_e32 v40, 16, v40
    dd 0xd4490015, 0x020242ff, 0x0030ffff    ; 06e24: v_cmp_lt_u32_e64 s21, 0x30ffff, v33
    dd 0xd4490016, 0x020242ff, 0x0010ffff    ; 06e30: v_cmp_lt_u32_e64 s22, 0x10ffff, v33
    dd 0x32525290    ; 06e3c: v_lshrrev_b32_e32 v41, 16, v41
    dd 0xd4490017, 0x02021cb0    ; 06e40: v_cmp_lt_u32_e64 s23, 48, v14
    dd 0xd4490018, 0x02021c90    ; 06e48: v_cmp_lt_u32_e64 s24, 16, v14
    dd 0x365c4aff, 0x0000ffff    ; 06e50: v_and_b32_e32 v46, 0xffff, v37
    dd 0xd4490019, 0x02021eb0    ; 06e58: v_cmp_lt_u32_e64 s25, 48, v15
    dd 0xd449001a, 0x02021e90    ; 06e60: v_cmp_lt_u32_e64 s26, 16, v15
    dd 0x36624eff, 0x0000ffff    ; 06e68: v_and_b32_e32 v49, 0xffff, v39
    dd 0xd449001b, 0x020240ff, 0x0030ffff    ; 06e70: v_cmp_lt_u32_e64 s27, 0x30ffff, v32
    dd 0xd449001c, 0x020240ff, 0x0010ffff    ; 06e7c: v_cmp_lt_u32_e64 s28, 0x10ffff, v32
    dd 0x324a4a90    ; 06e88: v_lshrrev_b32_e32 v37, 16, v37
    dd 0xd449001d, 0x020246ff, 0x0030ffff    ; 06e8c: v_cmp_lt_u32_e64 s29, 0x30ffff, v35
    dd 0xd449001e, 0x020246ff, 0x0010ffff    ; 06e98: v_cmp_lt_u32_e64 s30, 0x10ffff, v35
    dd 0x324e4e90    ; 06ea4: v_lshrrev_b32_e32 v39, 16, v39
    dd 0xd449001f, 0x020222b0    ; 06ea8: v_cmp_lt_u32_e64 s31, 48, v17
    dd 0xd4490021, 0x02022290    ; 06eb0: v_cmp_lt_u32_e64 s33, 16, v17
    dd 0xd4490022, 0x020226b0    ; 06eb8: v_cmp_lt_u32_e64 s34, 48, v19
    dd 0xd4490023, 0x02022690    ; 06ec0: v_cmp_lt_u32_e64 s35, 16, v19
    dd 0xd4490024, 0x020220ff, 0x0030ffff    ; 06ec8: v_cmp_lt_u32_e64 s36, 0x30ffff, v16
    dd 0xd4490025, 0x020220ff, 0x0010ffff    ; 06ed4: v_cmp_lt_u32_e64 s37, 0x10ffff, v16
    dd 0xd4490026, 0x020224ff, 0x0030ffff    ; 06ee0: v_cmp_lt_u32_e64 s38, 0x30ffff, v18
    dd 0xd4490027, 0x020224ff, 0x0010ffff    ; 06eec: v_cmp_lt_u32_e64 s39, 0x10ffff, v18
    dd 0xbea800ff, 0x00ff00ff    ; 06ef8: s_mov_b32 s40, 0xff00ff
    dd 0xbf870009    ; 06f00: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf41211b, 0x00180028, 0x1940191b    ; 06f04: v_dual_add_nc_u32 v27, v27, v24 :: v_dual_bitop2_b32 v25, s40, v25 bitop3:0x40
    dd 0xd6560016, 0x04592124    ; 06f10: v_lshl_or_b32 v22, v36, 16, v22
    dd 0xd6560018, 0x0499212a    ; 06f18: v_lshl_or_b32 v24, v42, 16, v38
    dd 0xd6570024, 0x04a1ff1d, 0xffff0000    ; 06f20: v_and_or_b32 v36, v29, 0xffff0000, v40
    dd 0xd6570026, 0x04a5ff21, 0xffff0000    ; 06f2c: v_and_or_b32 v38, v33, 0xffff0000, v41
    dd 0xd656000e, 0x04b9210e    ; 06f38: v_lshl_or_b32 v14, v14, 16, v46
    dd 0xd6560028, 0x04c5210f    ; 06f40: v_lshl_or_b32 v40, v15, 16, v49
    dd 0xd6570020, 0x0495ff20, 0xffff0000    ; 06f48: v_and_or_b32 v32, v32, 0xffff0000, v37
    dd 0xd657002a, 0x049dff23, 0xffff0000    ; 06f54: v_and_or_b32 v42, v35, 0xffff0000, v39
    dd 0xbea800ff, 0x00000800    ; 06f60: s_mov_b32 s40, 0x800
    dd 0xbf870009    ; 06f68: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf410028, 0x0030011c, 0x0f001923    ; 06f6c: v_dual_add_nc_u32 v35, s40, v48 :: v_dual_add_nc_u32 v15, v28, v25
    dd 0x363236ff, 0x0000ffff    ; 06f78: v_and_b32_e32 v25, 0xffff, v27
    dd 0x32363690    ; 06f80: v_lshrrev_b32_e32 v27, 16, v27
    dd 0xd7600028, 0x02011f2d    ; 06f84: v_readlane_b32 s40, v45, 15
    dd 0xd7600029, 0x02011f15    ; 06f8c: v_readlane_b32 s41, v21, 15
    dd 0x363a1eff, 0x0000ffff    ; 06f94: v_and_b32_e32 v29, 0xffff, v15
    dd 0xd656001c, 0x04652111    ; 06f9c: v_lshl_or_b32 v28, v17, 16, v25
    dd 0xd6570010, 0x046dff10, 0xffff0000    ; 06fa4: v_and_or_b32 v16, v16, 0xffff0000, v27
    dd 0x321e1e90    ; 06fb0: v_lshrrev_b32_e32 v15, 16, v15
    dd 0xd760002a, 0x02011f2f    ; 06fb4: v_readlane_b32 s42, v47, 15
    dd 0xd760002b, 0x02011f17    ; 06fbc: v_readlane_b32 s43, v23, 15
    dd 0xd656002e, 0x04752113    ; 06fc4: v_lshl_or_b32 v46, v19, 16, v29
    dd 0xd5010011, 0x00385280    ; 06fcc: v_cndmask_b32_e64 v17, 0, s41, s14
    dd 0xd6570012, 0x043dff12, 0xffff0000    ; 06fd4: v_and_or_b32 v18, v18, 0xffff0000, v15
    dd 0xd501000f, 0x00385080    ; 06fe0: v_cndmask_b32_e64 v15, 0, s40, s14
    dd 0xd5010013, 0x00385480    ; 06fe8: v_cndmask_b32_e64 v19, 0, s42, s14
    dd 0xd5010019, 0x00385680    ; 06ff0: v_cndmask_b32_e64 v25, 0, s43, s14
    dd 0x4a222b11    ; 06ff8: v_add_nc_u32_e32 v17, v17, v21
    dd 0xbf870214    ; 06ffc: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x4a1e5b0f    ; 07000: v_add_nc_u32_e32 v15, v15, v45
    dd 0x4a265f13    ; 07004: v_add_nc_u32_e32 v19, v19, v47
    dd 0xbf870214    ; 07008: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x4a2a2f19    ; 0700c: v_add_nc_u32_e32 v21, v25, v23
    dd 0xd7600028, 0x02013f11    ; 07010: v_readlane_b32 s40, v17, 31
    dd 0xbf870244    ; 07018: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_3) | instid1(VALU_DEP_4)
    dd 0xd7600029, 0x02013f0f    ; 0701c: v_readlane_b32 s41, v15, 31
    dd 0x4c1e570f    ; 07024: v_sub_nc_u32_e32 v15, v15, v43
    dd 0xd760002a, 0x02013f13    ; 07028: v_readlane_b32 s42, v19, 31
    dd 0xd760000e, 0x02013f15    ; 07030: v_readlane_b32 s14, v21, 31
    dd 0x4c2e4429    ; 07038: v_sub_nc_u32_e32 v23, s41, v34
    dd 0x81282928    ; 0703c: s_add_co_i32 s40, s40, s41
    dd 0xbf870009    ; 07040: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x4c323c28    ; 07044: v_sub_nc_u32_e32 v25, s40, v30
    dd 0x8128282a    ; 07048: s_add_co_i32 s40, s42, s40
    dd 0xbf870482    ; 0704c: s_delay_alu instid0(VALU_DEP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf414111, 0x00170028, 0x17002c11    ; 07050: v_dual_add_nc_u32 v17, v17, v23 :: v_dual_sub_nc_u32 v23, s40, v44
    dd 0xbf870091    ; 0705c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf410113, 0x00190115, 0x15001713    ; 07060: v_dual_add_nc_u32 v19, v19, v25 :: v_dual_add_nc_u32 v21, v21, v23
    dd 0xcf249115, 0x10130115, 0x19121317    ; 0706c: v_dual_cndmask_b32 v23, v21, v19, s16 :: v_dual_cndmask_b32 v25, v21, v19, s18
    dd 0xcf249115, 0x14130115, 0x1d16131b    ; 07078: v_dual_cndmask_b32 v27, v21, v19, s20 :: v_dual_cndmask_b32 v29, v21, v19, s22
    dd 0xcf249115, 0x18130115, 0x211a131e    ; 07084: v_dual_cndmask_b32 v30, v21, v19, s24 :: v_dual_cndmask_b32 v33, v21, v19, s26
    dd 0xcf249115, 0x1c130115, 0x251e1322    ; 07090: v_dual_cndmask_b32 v34, v21, v19, s28 :: v_dual_cndmask_b32 v37, v21, v19, s30
    dd 0xcf249115, 0x21130115, 0x29231327    ; 0709c: v_dual_cndmask_b32 v39, v21, v19, s33 :: v_dual_cndmask_b32 v41, v21, v19, s35
    dd 0xcf249115, 0x25130115, 0x1327132b    ; 070a8: v_dual_cndmask_b32 v43, v21, v19, s37 :: v_dual_cndmask_b32 v19, v21, v19, s39
    dd 0xcf249117, 0x0f110119, 0x17111115    ; 070b4: v_dual_cndmask_b32 v21, v23, v17, s15 :: v_dual_cndmask_b32 v23, v25, v17, s17
    dd 0xcf24911b, 0x1311011d, 0x1b151119    ; 070c0: v_dual_cndmask_b32 v25, v27, v17, s19 :: v_dual_cndmask_b32 v27, v29, v17, s21
    dd 0xcf24911e, 0x17110121, 0x1e19111d    ; 070cc: v_dual_cndmask_b32 v29, v30, v17, s23 :: v_dual_cndmask_b32 v30, v33, v17, s25
    dd 0xcf249122, 0x1b110125, 0x221d1121    ; 070d8: v_dual_cndmask_b32 v33, v34, v17, s27 :: v_dual_cndmask_b32 v34, v37, v17, s29
    dd 0xcf249127, 0x1f110129, 0x27221125    ; 070e4: v_dual_cndmask_b32 v37, v39, v17, s31 :: v_dual_cndmask_b32 v39, v41, v17, s34
    dd 0xd5010029, 0x0092232b    ; 070f0: v_cndmask_b32_e64 v41, v43, v17, s36
    dd 0xcf249113, 0x26110115, 0x136a0f11    ; 070f8: v_dual_cndmask_b32 v17, v19, v17, s38 :: v_dual_cndmask_b32 v19, v21, v15, vcc_lo
    dd 0xcf249117, 0x030f0119, 0x2b040f15    ; 07104: v_dual_cndmask_b32 v21, v23, v15, s3 :: v_dual_cndmask_b32 v43, v25, v15, s4
    dd 0xcf24911b, 0x050f011d, 0x1d060f1b    ; 07110: v_dual_cndmask_b32 v27, v27, v15, s5 :: v_dual_cndmask_b32 v29, v29, v15, s6
    dd 0xcf24911e, 0x070f0121, 0x21080f1e    ; 0711c: v_dual_cndmask_b32 v30, v30, v15, s7 :: v_dual_cndmask_b32 v33, v33, v15, s8
    dd 0xcf249122, 0x090f0125, 0x2c0a0f22    ; 07128: v_dual_cndmask_b32 v34, v34, v15, s9 :: v_dual_cndmask_b32 v44, v37, v15, s10
    dd 0xcf249127, 0x0b0f0129, 0x310c0f2d    ; 07134: v_dual_cndmask_b32 v45, v39, v15, s11 :: v_dual_cndmask_b32 v49, v41, v15, s12
    dd 0xcf250111, 0x0d0f0113, 0x17000232    ; 07140: v_dual_cndmask_b32 v50, v17, v15, s13 :: v_dual_add_nc_u32 v23, v19, v2
    dd 0xcf410115, 0x0003012b, 0x25000419    ; 0714c: v_dual_add_nc_u32 v25, v21, v3 :: v_dual_add_nc_u32 v37, v43, v4
    dd 0xcf41011b, 0x0005011d, 0x0f000627    ; 07158: v_dual_add_nc_u32 v39, v27, v5 :: v_dual_add_nc_u32 v15, v29, v6
    dd 0x4a520f1e    ; 07164: v_add_nc_u32_e32 v41, v30, v7
    dd 0xbf882f9f    ; 07168: s_wait_alu depctr_va_vdst(2)
    dd 0xd9382000, 0x00181630    ; 0716c: ds_store_2addr_b64 v48, v[22:23], v[24:25] offset1:32
    dd 0x4a421121    ; 07174: v_add_nc_u32_e32 v33, v33, v8
    dd 0xbf882f9f    ; 07178: s_wait_alu depctr_va_vdst(2)
    dd 0xd9386040, 0x00262430    ; 0717c: ds_store_2addr_b64 v48, v[36:37], v[38:39] offset0:64 offset1:96
    dd 0x4a561322    ; 07184: v_add_nc_u32_e32 v43, v34, v9
    dd 0xbf882f9f    ; 07188: s_wait_alu depctr_va_vdst(2)
    dd 0xd938a080, 0x00280e30    ; 0718c: ds_store_2addr_b64 v48, v[14:15], v[40:41] offset0:128 offset1:160
    dd 0xcf41012c, 0x000a012d, 0x2f000b1d    ; 07194: v_dual_add_nc_u32 v29, v44, v10 :: v_dual_add_nc_u32 v47, v45, v11
    dd 0x4a221931    ; 071a0: v_add_nc_u32_e32 v17, v49, v12
    dd 0xbf882f9f    ; 071a4: s_wait_alu depctr_va_vdst(2)
    dd 0xd938e0c0, 0x002a2030    ; 071a8: ds_store_2addr_b64 v48, v[32:33], v[42:43] offset0:192 offset1:224
    dd 0x4a261b32    ; 071b0: v_add_nc_u32_e32 v19, v50, v13
    dd 0xbf882f9f    ; 071b4: s_wait_alu depctr_va_vdst(2)
    dd 0xd9382000, 0x002e1c23    ; 071b8: ds_store_2addr_b64 v35, v[28:29], v[46:47] offset1:32
    dd 0xbf880f9f    ; 071c0: s_wait_alu depctr_va_vdst(0)
    dd 0xd9386040, 0x00121023    ; 071c4: ds_store_2addr_b64 v35, v[16:17], v[18:19] offset0:64 offset1:96
    dd 0xbe832000    ; 071cc: s_and_saveexec_b32 s3, s0
    dd 0xbfa50011    ; 071d0: s_cbranch_execz 17
    dd 0x8100280e    ; 071d4: s_add_co_i32 s0, s14, s40
    dd 0xbf078035    ; 071d8: s_cmp_lg_u32 s53, 0
    dd 0x7e040200    ; 071dc: v_mov_b32_e32 v2, s0
    dd 0xbf880f9f    ; 071e0: s_wait_alu depctr_va_vdst(0)
    dd 0xd834c604, 0x00000214    ; 071e4: ds_store_b32 v20, v2 offset:50692
    dd 0xbfa2000a    ; 071ec: s_cbranch_scc1 10
    dd 0xbf0b3700    ; 071f0: s_cmp_le_u32 s0, s55
    dd 0xbf88ff83    ; 071f4: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e040280    ; 071f8: v_mov_b32_e32 v2, 0
    dd 0x9800c100    ; 071fc: s_cselect_b32 s0, s0, -1
    dd 0xbf870009    ; 07200: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x7e060200    ; 07204: v_mov_b32_e32 v3, s0
    dd 0xbf880f9f    ; 07208: s_wait_alu depctr_va_vdst(0)
    dd 0xee068038, 0x01800000, 0x00000002    ; 0720c: global_store_b32 v2, v3, s[56:57]
    dd 0xbfc50000    ; 07218: s_wait_xcnt 0x0
    dd 0x8c7e037e    ; 0721c: s_or_b32 exec_lo, exec_lo, s3
    dd 0xd6350008, 0x0401fe35, 0x000000c0    ; 07220: v_mad_u32 v8, s53, 0xc0, v0
    dd 0xbe802002    ; 0722c: s_and_saveexec_b32 s0, s2
    dd 0xbfa5000d    ; 07230: s_cbranch_execz 13
    dd 0xbf88ff83    ; 07234: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e120280    ; 07238: v_mov_b32_e32 v9, 0
    dd 0xbf870091    ; 0723c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x3e041082    ; 07240: v_lshlrev_b64_e32 v[2:3], 2, v[8:9]
    dd 0x5008042e    ; 07244: v_add_nc_u64_e32 v[4:5], s[46:47], v[2:3]
    dd 0x50040430    ; 07248: v_add_nc_u64_e32 v[2:3], s[48:49], v[2:3]
    dd 0xbf880f9f    ; 0724c: s_wait_alu depctr_va_vdst(0)
    dd 0xee06807c, 0x0d000000, 0x00000004    ; 07250: global_store_b32 v[4:5], v26, off
    dd 0xee06807c, 0x0f800000, 0x00000002    ; 0725c: global_store_b32 v[2:3], v31, off
    dd 0xbfc50000    ; 07268: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 0726c: s_or_b32 exec_lo, exec_lo, s0
    dd 0xbfc60000    ; 07270: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 07274: s_barrier_signal -1
    dd 0x7e000280    ; 07278: v_mov_b32_e32 v0, 0
    dd 0xbf94ffff    ; 0727c: s_barrier_wait 0xffff
    dd 0xbf880f9f    ; 07280: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d8c604, 0x00000000    ; 07284: ds_load_b32 v0, v0 offset:50692
    dd 0xbfc60000    ; 0728c: s_wait_dscnt 0x0
    dd 0x7e000500    ; 07290: v_readfirstlane_b32 s0, v0
    dd 0xbf0b3700    ; 07294: s_cmp_le_u32 s0, s55
    dd 0x980080c1    ; 07298: s_cselect_b32 s0, -1, 0
    dd 0x8d01c101    ; 0729c: s_xor_b32 s1, s1, -1
    dd 0xbf870499    ; 072a0: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8b000001    ; 072a4: s_and_b32 s0, s1, s0
    dd 0xbe812000    ; 072a8: s_and_saveexec_b32 s1, s0
    dd 0xbfa500a2    ; 072ac: s_cbranch_execz 162
    dd 0xbf88ff83    ; 072b0: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd72c0000, 0x0201ff1a, 0x000000ab    ; 072b4: v_mul_lo_u32 v0, v26, 0xab
    dd 0xd72c0002, 0x0201ff08, 0x00005556    ; 072c0: v_mul_lo_u32 v2, v8, 0x5556
    dd 0xbf870091    ; 072cc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf55508b, 0x00000091, 0x00000203    ; 072d0: v_dual_lshrrev_b32 v3, 11, v0 :: v_dual_lshrrev_b32 v0, 17, v2
    dd 0x160406ff, 0x00fffff4    ; 072dc: v_mul_u32_u24_e32 v2, 0xfffff4, v3
    dd 0x30060683    ; 072e4: v_lshlrev_b32_e32 v3, 3, v3
    dd 0xbf870092    ; 072e8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6470002, 0x02223502    ; 072ec: v_add_lshl_u32 v2, v2, v26, 8
    dd 0xd6550002, 0x03fe0702, 0x00013a10    ; 072f4: v_add3_u32 v2, v2, v3, 0x13a10
    dd 0xbf880f9f    ; 07300: s_wait_alu depctr_va_vdst(0)
    dd 0xd9d80000, 0x02000002    ; 07304: ds_load_b64 v[2:3], v2
    dd 0xbfc60000    ; 0730c: s_wait_dscnt 0x0
    dd 0x360804ff, 0x0000ffff    ; 07310: v_and_b32_e32 v4, 0xffff, v2
    dd 0xbf870091    ; 07318: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a020304    ; 0731c: v_add_nc_u32_e32 v1, v4, v1
    dd 0xcf552084, 0x0001008f, 0x09400104    ; 07320: v_dual_lshrrev_b32 v4, 4, v1 :: v_dual_bitop2_b32 v9, 15, v1 bitop3:0x40
    dd 0xbf870091    ; 0732c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a380704    ; 07330: v_add_nc_u32_e32 v28, v4, v3
    dd 0xd6fa000a, 0x00c9ff1c, 0x000000d0    ; 07334: v_mad_nc_u64_u32 v[10:11], v28, 0xd0, s[50:51]
    dd 0xbe84007e    ; 07340: s_mov_b32 s4, exec_lo
    dd 0xbf870003    ; 07344: s_delay_alu instid0(VALU_DEP_3)
    dd 0x7d941280    ; 07348: v_cmpx_eq_u32_e32 0, v9
    dd 0xbfa50069    ; 0734c: s_cbranch_execz 105
    dd 0xbf88ff83    ; 07350: s_wait_alu depctr_vm_vsrc(0)
    dd 0xca2a0080, 0x1d020490    ; 07354: v_dual_mov_b32 v29, 0 :: v_dual_lshrrev_b32 v2, 16, v2
    dd 0xbf870091    ; 0735c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4c0c0302    ; 07360: v_sub_nc_u32_e32 v6, v2, v1
    dd 0x7c980c90    ; 07364: v_cmp_gt_u32_e32 vcc_lo, 16, v6
    dd 0x26360c90    ; 07368: v_min_u32_e32 v27, 16, v6
    dd 0xbf880f9f    ; 0736c: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x0d000000, 0x0000000a    ; 07370: global_store_b128 v[10:11], v[26:29], off
    dd 0xbfc50000    ; 0737c: s_wait_xcnt 0x0
    dd 0x8b7e6a7e    ; 07380: s_and_b32 exec_lo, exec_lo, vcc_lo
    dd 0xbfa5005b    ; 07384: s_cbranch_execz 91
    dd 0x4a023683    ; 07388: v_add_nc_u32_e32 v1, 3, v27
    dd 0xbf8700a1    ; 0738c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x360e029c    ; 07390: v_and_b32_e32 v7, 28, v1
    dd 0xbe80007e    ; 07394: s_mov_b32 s0, exec_lo
    dd 0x7d920f1b    ; 07398: v_cmpx_lt_u32_e32 v27, v7
    dd 0xbfa50022    ; 0739c: s_cbranch_execz 34
    dd 0x4c020f1b    ; 073a0: v_sub_nc_u32_e32 v1, v27, v7
    dd 0x7c980c90    ; 073a4: v_cmp_gt_u32_e32 vcc_lo, 16, v6
    dd 0x7e060280    ; 073a8: v_mov_b32_e32 v3, 0
    dd 0xbe810080    ; 073ac: s_mov_b32 s1, 0
    dd 0x02040c90    ; 073b0: v_cndmask_b32_e32 v2, 16, v6, vcc_lo
    dd 0xbf870091    ; 073b4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x30040482    ; 073b8: v_lshlrev_b32_e32 v2, 2, v2
    dd 0xd6fa0004, 0x0409ff1c, 0x000000d0    ; 073bc: v_mad_nc_u64_u32 v[4:5], v28, 0xd0, v[2:3]
    dd 0xbf870091    ; 073c8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x50080832    ; 073cc: v_add_nc_u64_e32 v[4:5], s[50:51], v[4:5]
    dd 0x500808ff, 0x00000050    ; 073d0: v_add_nc_u64_e32 v[4:5], 0x50, v[4:5]
    dd 0xbf880f9f    ; 073d8: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850002    ; 073dc: s_clause 0x2
    dd 0xee06807c, 0x00000000, 0xffffc004    ; 073e0: global_store_b32 v[4:5], v0, off offset:-64
    dd 0xee06807c, 0x01800000, 0x00000004    ; 073ec: global_store_b32 v[4:5], v3, off
    dd 0xee06807c, 0x01800000, 0x00004004    ; 073f8: global_store_b32 v[4:5], v3, off offset:64
    dd 0xbfc50000    ; 07404: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 07408: s_wait_alu depctr_vm_vsrc(0)
    dd 0x50080884    ; 0740c: v_add_nc_u64_e32 v[4:5], 4, v[4:5]
    dd 0xd7000201, 0x02010301    ; 07410: v_add_co_u32 v1, s2, v1, 1
    dd 0x8c010102    ; 07418: s_or_b32 s1, s2, s1
    dd 0xbf870009    ; 0741c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x917e017e    ; 07420: s_and_not1_b32 exec_lo, exec_lo, s1
    dd 0xbfa6ffec    ; 07424: s_cbranch_execnz 65516
    dd 0x8c7e007e    ; 07428: s_or_b32 exec_lo, exec_lo, s0
    dd 0x7c980e90    ; 0742c: v_cmp_gt_u32_e32 vcc_lo, 16, v7
    dd 0x8b7e6a7e    ; 07430: s_and_b32 exec_lo, exec_lo, vcc_lo
    dd 0xbfa5002f    ; 07434: s_cbranch_execz 47
    dd 0xca200100, 0x010e0ec4    ; 07438: v_dual_mov_b32 v1, v0 :: v_dual_add_nc_u32 v14, -4, v7
    dd 0x7e040300    ; 07440: v_mov_b32_e32 v2, v0
    dd 0x7c980c90    ; 07444: v_cmp_gt_u32_e32 vcc_lo, 16, v6
    dd 0xcf208100, 0x00000080, 0x0d000003    ; 07448: v_dual_mov_b32 v3, v0 :: v_dual_mov_b32 v13, 0
    dd 0xbe800080    ; 07454: s_mov_b32 s0, 0
    dd 0xbf8704c9    ; 07458: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_3) | instid1(SALU_CYCLE_1)
    dd 0xbe810000    ; 0745c: s_mov_b32 s1, s0
    dd 0x02180c90    ; 07460: v_cndmask_b32_e32 v12, 16, v6, vcc_lo
    dd 0xbe820000    ; 07464: s_mov_b32 s2, s0
    dd 0xbe830000    ; 07468: s_mov_b32 s3, s0
    dd 0x7e0c3a02    ; 0746c: v_mov_b64_e32 v[6:7], s[2:3]
    dd 0x7e083a00    ; 07470: v_mov_b64_e32 v[4:5], s[0:1]
    dd 0xd646000c, 0x0231050c    ; 07474: v_lshl_add_u32 v12, v12, 2, 12
    dd 0xbf870091    ; 0747c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x361818ff, 0x000000f0    ; 07480: v_and_b32_e32 v12, 0xf0, v12
    dd 0xd6fa000c, 0x0431ff1c, 0x000000d0    ; 07488: v_mad_nc_u64_u32 v[12:13], v28, 0xd0, v[12:13]
    dd 0xbf870091    ; 07494: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x50181832    ; 07498: v_add_nc_u64_e32 v[12:13], s[50:51], v[12:13]
    dd 0x501818ff, 0x00000050    ; 0749c: v_add_nc_u64_e32 v[12:13], 0x50, v[12:13]
    dd 0xbf880f9f    ; 074a4: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850002    ; 074a8: s_clause 0x2
    dd 0xee07407c, 0x00000000, 0xffffc00c    ; 074ac: global_store_b128 v[12:13], v[0:3], off offset:-64
    dd 0xee07407c, 0x02000000, 0x0000000c    ; 074b8: global_store_b128 v[12:13], v[4:7], off
    dd 0xee07407c, 0x02000000, 0x0000400c    ; 074c4: global_store_b128 v[12:13], v[4:7], off offset:64
    dd 0xbfc50000    ; 074d0: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 074d4: s_wait_alu depctr_vm_vsrc(0)
    dd 0x50181890    ; 074d8: v_add_nc_u64_e32 v[12:13], 16, v[12:13]
    dd 0x4a1c1c84    ; 074dc: v_add_nc_u32_e32 v14, 4, v14
    dd 0xbf8704a1    ; 074e0: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x7c921c8b    ; 074e4: v_cmp_lt_u32_e32 vcc_lo, 11, v14
    dd 0x8c00006a    ; 074e8: s_or_b32 s0, vcc_lo, s0
    dd 0x917e007e    ; 074ec: s_and_not1_b32 exec_lo, exec_lo, s0
    dd 0xbfa6ffec    ; 074f0: s_cbranch_execnz 65516
    dd 0x8c7e047e    ; 074f4: s_or_b32 exec_lo, exec_lo, s4
    dd 0xbf88ff83    ; 074f8: s_wait_alu depctr_vm_vsrc(0)
    dd 0xca220080, 0x03021282    ; 074fc: v_dual_mov_b32 v3, 0 :: v_dual_lshlrev_b32 v2, 2, v9
    dd 0xbf870001    ; 07504: s_delay_alu instid0(VALU_DEP_1)
    dd 0x5004050a    ; 07508: v_add_nc_u64_e32 v[2:3], v[10:11], v[2:3]
    dd 0xbf880f9f    ; 0750c: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850002    ; 07510: s_clause 0x2
    dd 0xee06807c, 0x00000000, 0x00001002    ; 07514: global_store_b32 v[2:3], v0, off offset:16
    dd 0xee06807c, 0x0f800000, 0x00005002    ; 07520: global_store_b32 v[2:3], v31, off offset:80
    dd 0xee06807c, 0x04000000, 0x00009002    ; 0752c: global_store_b32 v[2:3], v8, off offset:144
    dd 0xbfb60003    ; 07538: s_sendmsg sendmsg(MSG_DEALLOC_VGPRS)
    dd 0xbfb00000    ; 0753c: s_endpgm
    dd 0x38000002    ; 07540: v_or_b32_e32 v0, s2, v0
    dd 0xbe80007e    ; 07544: s_mov_b32 s0, exec_lo
    dd 0xbf870001    ; 07548: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d940080    ; 0754c: v_cmpx_eq_u32_e32 0, v0
    dd 0xbfa5fff9    ; 07550: s_cbranch_execz 65529
    dd 0xca100080, 0x000000c1    ; 07554: v_dual_mov_b32 v0, 0 :: v_dual_mov_b32 v1, -1
    dd 0xbf880f9f    ; 0755c: s_wait_alu depctr_va_vdst(0)
    dd 0xee068038, 0x00800000, 0x00000000    ; 07560: global_store_b32 v0, v1, s[56:57]
    dd 0xbfb60003    ; 0756c: s_sendmsg sendmsg(MSG_DEALLOC_VGPRS)
    dd 0xbfb00000    ; 07570: s_endpgm
    dd 0xbf94fffd    ; 07574: s_barrier_wait 0xfffd
    dd 0xbfb00000    ; 07578: s_endpgm
    dd 0xd6fc7c04, 0x04185028    ; 0757c: v_div_scale_f32 v4, null, s40, s40, v6
    dd 0xd6fc6a05, 0x04185106    ; 07584: v_div_scale_f32 v5, vcc_lo, v6, s40, v6
    dd 0xd6fc7c0a, 0x041c5028    ; 0758c: v_div_scale_f32 v10, null, s40, s40, v7
    dd 0xbf870003    ; 07594: s_delay_alu instid0(VALU_DEP_3)
    dd 0x7e165504    ; 07598: v_rcp_f32_e32 v11, v4
    dd 0xd6fc000c, 0x041c5107    ; 0759c: v_div_scale_f32 v12, s0, v7, s40, v7
    dd 0xd6fc7c0d, 0x04085028    ; 075a4: v_div_scale_f32 v13, null, s40, s40, v2
    dd 0xd6fc010e, 0x04085102    ; 075ac: v_div_scale_f32 v14, s1, v2, s40, v2
    dd 0x7e1e550a    ; 075b4: v_rcp_f32_e32 v15, v10
    dd 0xd6fc7c10, 0x040c5028    ; 075b8: v_div_scale_f32 v16, null, s40, s40, v3
    dd 0xd6fc0211, 0x040c5103    ; 075c0: v_div_scale_f32 v17, s2, v3, s40, v3
    dd 0x7e24550d    ; 075c8: v_rcp_f32_e32 v18, v13
    dd 0xd6fc7c13, 0x04205028    ; 075cc: v_div_scale_f32 v19, null, s40, s40, v8
    dd 0xd6fc0314, 0x04205108    ; 075d4: v_div_scale_f32 v20, s3, v8, s40, v8
    dd 0x7e2a5510    ; 075dc: v_rcp_f32_e32 v21, v16
    dd 0xd6fc7c16, 0x04245028    ; 075e0: v_div_scale_f32 v22, null, s40, s40, v9
    dd 0xd6fc0417, 0x04245109    ; 075e8: v_div_scale_f32 v23, s4, v9, s40, v9
    dd 0x7e305513    ; 075f0: v_rcp_f32_e32 v24, v19
    dd 0xd6130019, 0x23ca1704    ; 075f4: v_fma_f32 v25, -v4, v11, 1.0
    dd 0xbf88ff97    ; 075fc: s_wait_alu depctr_vm_vsrc(5)
    dd 0xd613001a, 0x23ca1f0a    ; 07600: v_fma_f32 v26, -v10, v15, 1.0
    dd 0xbf88ff93    ; 07608: s_wait_alu depctr_vm_vsrc(4)
    dd 0x7e365516    ; 0760c: v_rcp_f32_e32 v27, v22
    dd 0xbf88ff83    ; 07610: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd613001d, 0x23ca250d    ; 07614: v_fma_f32 v29, -v13, v18, 1.0
    dd 0xd613001e, 0x23ca2b10    ; 0761c: v_fma_f32 v30, -v16, v21, 1.0
    dd 0x56161719    ; 07624: v_fmac_f32_e32 v11, v25, v11
    dd 0x561e1f1a    ; 07628: v_fmac_f32_e32 v15, v26, v15
    dd 0xd6130019, 0x23ca3113    ; 0762c: v_fma_f32 v25, -v19, v24, 1.0
    dd 0xbf870234    ; 07634: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_2) | instid1(VALU_DEP_4)
    dd 0xc800251d, 0x12142b1e    ; 07638: v_dual_fmac_f32 v18, v29, v18 :: v_dual_fmac_f32 v21, v30, v21
    dd 0xd613001a, 0x23ca3716    ; 07640: v_fma_f32 v26, -v22, v27, 1.0
    dd 0x103a1705    ; 07648: v_mul_f32_e32 v29, v5, v11
    dd 0xc8063119, 0x18181f0c    ; 0764c: v_dual_fmac_f32 v24, v25, v24 :: v_dual_mul_f32 v25, v12, v15
    dd 0xbf870214    ; 07654: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x103c250e    ; 07658: v_mul_f32_e32 v30, v14, v18
    dd 0xc806371a, 0x1b1a2b11    ; 0765c: v_dual_fmac_f32 v27, v26, v27 :: v_dual_mul_f32 v26, v17, v21
    dd 0xbf8701a3    ; 07664: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0x103e3114    ; 07668: v_mul_f32_e32 v31, v20, v24
    dd 0xd6130020, 0x24163b04    ; 0766c: v_fma_f32 v32, -v4, v29, v5
    dd 0xcf4c310a, 0x0c190317, 0x22001b21    ; 07674: v_dual_fma_f32 v33, -v10, v25, v12 :: v_dual_mul_f32 v34, v23, v27
    dd 0xd6130023, 0x243a3d0d    ; 07680: v_fma_f32 v35, -v13, v30, v14
    dd 0xbf870194    ; 07688: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf4d3110, 0x111a1313, 0x25141f24    ; 0768c: v_dual_fma_f32 v36, -v16, v26, v17 :: v_dual_fma_f32 v37, -v19, v31, v20
    dd 0xcf013120, 0x000b1116, 0x2017221d    ; 07698: v_dual_fmac_f32 v29, v32, v11 :: v_dual_fma_f32 v32, -v22, v34, v23
    dd 0xbf870193    ; 076a4: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xc8001f21, 0x191e2523    ; 076a8: v_dual_fmac_f32 v25, v33, v15 :: v_dual_fmac_f32 v30, v35, v18
    dd 0xc8002b24, 0x1a1e3125    ; 076b0: v_dual_fmac_f32 v26, v36, v21 :: v_dual_fmac_f32 v31, v37, v24
    dd 0xbf870213    ; 076b8: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x56443720    ; 076bc: v_fmac_f32_e32 v34, v32, v27
    dd 0xd6130004, 0x24163b04    ; 076c0: v_fma_f32 v4, -v4, v29, v5
    dd 0xbf870214    ; 076c8: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xcf4d310a, 0x0c19130d, 0x0a0e1e05    ; 076cc: v_dual_fma_f32 v5, -v10, v25, v12 :: v_dual_fma_f32 v10, -v13, v30, v14
    dd 0xcf4d3110, 0x111a1313, 0x0d141f0c    ; 076d8: v_dual_fma_f32 v12, -v16, v26, v17 :: v_dual_fma_f32 v13, -v19, v31, v20
    dd 0xbf870214    ; 076e4: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd613000e, 0x245e4516    ; 076e8: v_fma_f32 v14, -v22, v34, v23
    dd 0xd6370004, 0x04761704    ; 076f0: v_div_fmas_f32 v4, v4, v11, v29
    dd 0xbeea0000    ; 076f8: s_mov_b32 vcc_lo, s0
    dd 0xd6370005, 0x04661f05    ; 076fc: v_div_fmas_f32 v5, v5, v15, v25
    dd 0xbeea0001    ; 07704: s_mov_b32 vcc_lo, s1
    dd 0xd6270006, 0x04185104    ; 07708: v_div_fixup_f32 v6, v4, s40, v6
    dd 0xd6370004, 0x047a250a    ; 07710: v_div_fmas_f32 v4, v10, v18, v30
    dd 0xbeea0002    ; 07718: s_mov_b32 vcc_lo, s2
    dd 0xd6270007, 0x041c5105    ; 0771c: v_div_fixup_f32 v7, v5, s40, v7
    dd 0xd6370005, 0x046a2b0c    ; 07724: v_div_fmas_f32 v5, v12, v21, v26
    dd 0xbeea0003    ; 0772c: s_mov_b32 vcc_lo, s3
    dd 0xd6270002, 0x04085104    ; 07730: v_div_fixup_f32 v2, v4, s40, v2
    dd 0xd6370004, 0x047e310d    ; 07738: v_div_fmas_f32 v4, v13, v24, v31
    dd 0xbf8701b3    ; 07740: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(VALU_DEP_3)
    dd 0xd6270003, 0x040c5105    ; 07744: v_div_fixup_f32 v3, v5, s40, v3
    dd 0xbeea0004    ; 0774c: s_mov_b32 vcc_lo, s4
    dd 0xd6370005, 0x048a370e    ; 07750: v_div_fmas_f32 v5, v14, v27, v34
    dd 0xd6270008, 0x04205104    ; 07758: v_div_fixup_f32 v8, v4, s40, v8
    dd 0xbf870002    ; 07760: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd6270009, 0x04245105    ; 07764: v_div_fixup_f32 v9, v5, s40, v9
    dd 0xbfa0e813    ; 0776c: s_branch 59411
